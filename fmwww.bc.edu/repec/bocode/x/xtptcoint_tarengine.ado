*! xtptcoint_tarengine 1.0.0  03dec2026
*! Mata engine for the panel TAR unit-root / convergence tests of
*! Beyaert and Camacho (2008), Review of Development Economics 12: 668-681
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Mata functions in an ado-file are private to it, so the commands call them
* through this program:   xtptcoint_tarengine _xbc_main(...)
*
* Step -> equation map (BC = published paper; WP = detailed working paper)
*   _xbc_design   regressors of the Evans-Karras model, BC eq. (1) / WP (1):
*                 dg_nt = delta_n + rho_n g_n,t-1 + sum_i phi_ni dg_n,t-i + e_nt
*   _xbc_ols      equation-by-equation OLS, gives Omega-hat (WP eq. 10, 19)
*   _xbc_gls      FGLS in SURE form with V = Omega x I_T (WP eqs. 6-10, 19),
*                 with linear restrictions beta = R gamma
*   _xbc_tarfit   TAR model BC eq. (2) / WP (13) for a given regime indicator;
*                 the two regimes share Omega and decouple in the GLS
*   _xbc_grid     grid-FGLS over (m, d, lambda): z_t = g_m,t - g_m,t-d,
*                 regime I if z_t-1 < lambda, trimming pi (WP Sec. 3.2)
*   _xbc_stats    LR = -2 ln(L1/L2) (WP 21); t_I, t_II, R2 = t_I^2 + t_II^2
*                 (WP 28-29); Phi_a, Phi_b, Phi_c (WP 32a-c); linear
*                 Evans-Karras t and Phi (WP Sec. 2.2, eq. 12)
*   _xbc_gen      bootstrap recursion from linear FGLS estimates with row
*                 resampling of re-centred residuals (WP eqs. 11, 23-25, 33)

program define xtptcoint_tarengine
    version 14.0
    mata: `0'
end

mata:

// ---------------------------------------------------------------------------
// design: rows t = s, ..., n of the levels matrix Y (n x N)
//   dG   (T x N)       dg_t
//   Zall (T x N*k0)    per-country block [1, g_t-1, dg_t-1, ..., dg_t-p]
// ---------------------------------------------------------------------------
void _xbc_design(real matrix Y, real scalar p, real scalar s,
                 real matrix dG, real matrix Zall)
{
    real scalar n, N, k0, i, j, T, c0
    real matrix D

    n = rows(Y)
    N = cols(Y)
    k0 = 2 + p
    D = J(1, N, .) \ (Y[|2, 1 \ n, N|] - Y[|1, 1 \ n - 1, N|])
    T = n - s + 1
    dG = D[|s, 1 \ n, N|]
    Zall = J(T, N * k0, .)
    for (i = 1; i <= N; i = i + 1) {
        c0 = (i - 1) * k0
        Zall[., c0 + 1] = J(T, 1, 1)
        Zall[., c0 + 2] = Y[|s - 1, i \ n - 1, i|]
        for (j = 1; j <= p; j = j + 1) {
            Zall[., c0 + 2 + j] = D[|s - j, i \ n - j, i|]
        }
    }
}

// rows of country i's block
real colvector _xbc_blk(real scalar i, real scalar k0)
{
    return((((i - 1) * k0 + 1)::(i * k0)))
}

// equation-by-equation OLS from cross-products; returns Bm (N*k0 x N), with
// country i's coefficients in block i of column i (small blocks: invsym by
// country is the fastest route in Mata).
real matrix _xbc_ols(real matrix P, real matrix Q, real scalar N, real scalar k0)
{
    real matrix Bm
    real scalar i, a, z

    Bm = J(N * k0, N, 0)
    for (i = 1; i <= N; i = i + 1) {
        a = (i - 1) * k0 + 1
        z = i * k0
        Bm[|a, i \ z, i|] = invsym(P[|a, a \ z, z|]) * Q[|a, i \ z, i|]
    }
    return(Bm)
}

// residual cross-products E[n, m] = e_n'e_m for coefficients Bm
real matrix _xbc_ecp(real matrix P, real matrix Q, real matrix H, real matrix Bm)
{
    real matrix QB
    QB = Bm' * Q
    return(H - QB - QB' + Bm' * P * Bm)
}

// coefficient vector (N*k0) -> Bm (N*k0 x N), country i's block in column i
real matrix _xbc_tobm(real colvector b, real scalar N, real scalar k0)
{
    return((b # J(1, N, 1)) :* (I(N) # J(k0, 1, 1)))
}

// FGLS in SURE form with beta = R gamma; returns beta and Var(gamma).
//   A[n,m] = omega^nm X_n'X_m ; c_n = sum_m omega^nm X_n'dg_m
void _xbc_gls(real matrix P, real matrix Q, real matrix Oi, real scalar N,
              real scalar k0, real matrix R, real colvector beta, real matrix Vg)
{
    real matrix A
    real colvector c

    A = P :* (Oi # J(k0, k0, 1))
    c = rowsum(Q :* (Oi # J(k0, 1, 1)))
    Vg = invsym(R' * A * R)
    beta = R * (Vg * (R' * c))
}

// unrestricted FGLS coefficients only (grid search): LU solve
real colvector _xbc_glsb(real matrix P, real matrix Q, real matrix Oi,
                         real scalar k0)
{
    real matrix A
    real colvector c, b

    A = P :* (Oi # J(k0, k0, 1))
    c = rowsum(Q :* (Oi # J(k0, 1, 1)))
    b = lusolve(A, c)
    if (hasmissing(b)) b = invsym(A) * c
    return(b)
}

// restriction matrices on one regime's N*k0 coefficients
//   type 0: none ; 1: common rho (rho_n = rho) ; 2: rho_n = 0 ; 3: delta_n = 0
real matrix _xbc_rmat(real scalar N, real scalar k0, real scalar type)
{
    real matrix R
    real scalar i, j, c0, g, col

    if (type == 0) return(I(N * k0))
    if (type == 1) {
        g = N * (k0 - 1) + 1
        R = J(N * k0, g, 0)
        for (i = 1; i <= N; i = i + 1) {
            c0 = (i - 1) * k0
            col = (i - 1) * (k0 - 1)
            R[c0 + 1, col + 1] = 1
            for (j = 1; j <= k0 - 2; j = j + 1) {
                R[c0 + 2 + j, col + 1 + j] = 1
            }
            R[c0 + 2, g] = 1
        }
        return(R)
    }
    // types 2 and 3: drop one column per country
    R = J(N * k0, N * (k0 - 1), 0)
    for (i = 1; i <= N; i = i + 1) {
        c0 = (i - 1) * k0
        col = (i - 1) * (k0 - 1)
        g = 0
        for (j = 1; j <= k0; j = j + 1) {
            if (!((type == 2 & j == 2) | (type == 3 & j == 1))) {
                g = g + 1
                R[c0 + j, col + g] = 1
            }
        }
    }
    return(R)
}

// ---------------------------------------------------------------------------
// linear model (one regime) with restriction R: FGLS, Omega from OLS
//   returns beta, Var(gamma), GLS residual cross-products Eg
// ---------------------------------------------------------------------------
void _xbc_linfit(real matrix P, real matrix Q, real matrix H, real scalar N,
                 real scalar k0, real matrix R, real colvector beta,
                 real matrix Vg, real matrix Eg)
{
    real matrix Bm, E0, Oi, Rr
    real scalar T

    // OLS under the same restriction (equation by equation)
    Bm = _xbc_rols(P, Q, N, k0, R)
    E0 = _xbc_ecp(P, Q, H, Bm)
    T = P[1, 1]
    Oi = invsym(E0 / T)
    _xbc_gls(P, Q, Oi, N, k0, R, beta, Vg)
    Eg = _xbc_ecp(P, Q, H, _xbc_tobm(beta, N, k0))
}

// OLS by equation under exclusion restrictions (types 0, 2, 3); for the
// common-rho restriction (type 1) the unrestricted OLS is used for Omega
real matrix _xbc_rols(real matrix P, real matrix Q, real scalar N,
                      real scalar k0, real matrix R)
{
    real matrix Bm, Ri
    real colvector r, keep
    real scalar i

    if (cols(R) == N * k0 | cols(R) == N * (k0 - 1) + 1) return(_xbc_ols(P, Q, N, k0))
    Bm = J(N * k0, N, 0)
    for (i = 1; i <= N; i = i + 1) {
        r = _xbc_blk(i, k0)
        Ri = R[r, .]
        keep = selectindex(rowsum(Ri) :> 0)
        Bm[r[keep], i] = invsym(P[r[keep], r[keep]]) * Q[r[keep], i]
    }
    return(Bm)
}

// ---------------------------------------------------------------------------
// TAR fit for regime-I indicator w (T x 1). All coefficients switch (WP 13);
// Omega from the unrestricted two-regime OLS (WP eq. 19).
//   s2 = trace(Oi * E_gls) / T  (weighted SSR, WP Sec. 3.2)
// ---------------------------------------------------------------------------
real scalar _xbc_tar_s2(real matrix Zall, real matrix dG, real colvector w,
                        real matrix Pt, real matrix Qt, real matrix Ht,
                        real scalar N, real scalar k0, real matrix RI)
{
    real matrix PI, QI, HI, PII, QII, HII, B1, B2, Oi, V1, V2
    real colvector b1, b2
    real scalar T

    T = rows(dG)
    PI = cross(Zall, w, Zall)
    QI = cross(Zall, w, dG)
    HI = cross(dG, w, dG)
    PII = Pt - PI
    QII = Qt - QI
    HII = Ht - HI
    B1 = _xbc_ols(PI, QI, N, k0)
    B2 = _xbc_ols(PII, QII, N, k0)
    Oi = invsym((_xbc_ecp(PI, QI, HI, B1) + _xbc_ecp(PII, QII, HII, B2)) / T)
    b1 = _xbc_glsb(PI, QI, Oi, k0)
    b2 = _xbc_glsb(PII, QII, Oi, k0)
    return(trace(Oi * (_xbc_ecp(PI, QI, HI, _xbc_tobm(b1, N, k0)) +
                       _xbc_ecp(PII, QII, HII, _xbc_tobm(b2, N, k0)))) / T)
}

// the same criterion from regime-I cross-products (incremental grid search)
real scalar _xbc_tar_s2c(real matrix PI, real matrix QI, real matrix HI,
                         real matrix Pt, real matrix Qt, real matrix Ht,
                         real scalar N, real scalar k0, real scalar T)
{
    real matrix PII, QII, HII, B1, B2, Oi
    real colvector b1, b2

    PII = Pt - PI
    QII = Qt - QI
    HII = Ht - HI
    B1 = _xbc_ols(PI, QI, N, k0)
    B2 = _xbc_ols(PII, QII, N, k0)
    Oi = invsym((_xbc_ecp(PI, QI, HI, B1) + _xbc_ecp(PII, QII, HII, B2)) / T)
    b1 = _xbc_glsb(PI, QI, Oi, k0)
    b2 = _xbc_glsb(PII, QII, Oi, k0)
    return(trace(Oi * (_xbc_ecp(PI, QI, HI, _xbc_tobm(b1, N, k0)) +
                       _xbc_ecp(PII, QII, HII, _xbc_tobm(b2, N, k0)))) / T)
}

// full TAR results at a given w: unrestricted and common-rho GLS
//   out: b1, b2 (unrestricted), V1, V2, Eg (GLS cross-products),
//        tI, tII (common-rho t statistics)
void _xbc_tarfull(real matrix Zall, real matrix dG, real colvector w,
                  real matrix Pt, real matrix Qt, real matrix Ht,
                  real scalar N, real scalar k0,
                  real colvector b1, real colvector b2, real matrix V1,
                  real matrix V2, real matrix Eg, real scalar tI,
                  real scalar tII, real colvector c1, real colvector c2)
{
    real matrix PI, QI, HI, PII, QII, HII, B1, B2, Oi, R0, R1, W1, W2
    real scalar T, g

    T = rows(dG)
    PI = cross(Zall, w, Zall)
    QI = cross(Zall, w, dG)
    HI = cross(dG, w, dG)
    PII = Pt - PI
    QII = Qt - QI
    HII = Ht - HI
    B1 = _xbc_ols(PI, QI, N, k0)
    B2 = _xbc_ols(PII, QII, N, k0)
    Oi = invsym((_xbc_ecp(PI, QI, HI, B1) + _xbc_ecp(PII, QII, HII, B2)) / T)
    R0 = _xbc_rmat(N, k0, 0)
    _xbc_gls(PI, QI, Oi, N, k0, R0, b1, V1)
    _xbc_gls(PII, QII, Oi, N, k0, R0, b2, V2)
    Eg = _xbc_ecp(PI, QI, HI, _xbc_tobm(b1, N, k0)) +
         _xbc_ecp(PII, QII, HII, _xbc_tobm(b2, N, k0))
    // common rho within each regime: t_I and t_II (WP eq. 29)
    R1 = _xbc_rmat(N, k0, 1)
    g = cols(R1)
    _xbc_gls(PI, QI, Oi, N, k0, R1, c1, W1)
    _xbc_gls(PII, QII, Oi, N, k0, R1, c2, W2)
    tI = c1[2] / sqrt(W1[g, g])
    tII = c2[2] / sqrt(W2[g, g])
}

// ---------------------------------------------------------------------------
// grid-FGLS (WP Sec. 3.2). Returns theta = (m, d, lambda, fracI, s2) and the
// full grid in G (rows: m, d, lambda, fracI, s2)
// ---------------------------------------------------------------------------
real rowvector _xbc_grid(real matrix Y, real scalar p, real scalar s,
                         real scalar dmax, real scalar trim, real scalar mfix,
                         real matrix Zall, real matrix dG, real matrix G)
{
    real matrix Pt, Qt, Ht, RI, PI, QI, HI
    real colvector z, zs, o
    real scalar n, N, k0, T, m, d, l, fr, s2, best, m1, m2, ng, j, r
    real rowvector th

    n = rows(Y)
    N = cols(Y)
    k0 = 2 + p
    T = rows(dG)
    Pt = cross(Zall, Zall)
    Qt = cross(Zall, dG)
    Ht = cross(dG, dG)
    RI = _xbc_rmat(N, k0, 0)
    m1 = 1
    m2 = N
    if (mfix >= 1 & mfix <= N) {
        m1 = mfix
        m2 = mfix
    }
    G = J((m2 - m1 + 1) * dmax * T, 5, .)
    ng = 0
    best = .
    th = J(1, 5, .)
    for (m = m1; m <= m2; m = m + 1) {
        for (d = 1; d <= dmax; d = d + 1) {
            // transition variable z_t-1 = g_m,t-1 - g_m,t-1-d, t = s..n
            z = Y[|s - 1, m \ n - 1, m|] - Y[|s - 1 - d, m \ n - 1 - d, m|]
            // regime I = {z < lambda}; moving lambda up the sorted values of
            // z adds the observations equal to the previous value, so the
            // regime-I cross-products are updated instead of recomputed
            o = order(z, 1)
            zs = z[o]
            PI = J(rows(Pt), cols(Pt), 0)
            QI = J(rows(Qt), cols(Qt), 0)
            HI = J(rows(Ht), cols(Ht), 0)
            j = 1
            while (j <= T) {
                // lambda = zs[j]: regime I holds the j - 1 smallest values
                fr = (j - 1) / T
                if (fr >= trim & fr <= 1 - trim) {
                    s2 = _xbc_tar_s2c(PI, QI, HI, Pt, Qt, Ht, N, k0, T)
                    ng = ng + 1
                    G[ng, .] = (m, d, zs[j], fr, s2)
                    if (s2 < best) {
                        best = s2
                        th = (m, d, zs[j], fr, s2)
                    }
                }
                // add every observation tied at zs[j]
                l = j
                while (l <= T) {
                    if (zs[l] != zs[j]) break
                    r = o[l]
                    PI = PI + Zall[r, .]' * Zall[r, .]
                    QI = QI + Zall[r, .]' * dG[r, .]
                    HI = HI + dG[r, .]' * dG[r, .]
                    l = l + 1
                }
                j = l
            }
        }
    }
    if (ng == 0) G = J(0, 5, .)
    else G = G[|1, 1 \ ng, 5|]
    return(th)
}

// ---------------------------------------------------------------------------
// all statistics for a levels matrix Y
//   S = (LR, tI, tII, R2, Phia, Phib, Phic, tlin, Philin)
//   th = (m, d, lambda, fracI, s2)
// ---------------------------------------------------------------------------
real rowvector _xbc_stats(real matrix Y, real scalar p, real scalar s,
                          real scalar dmax, real scalar trim, real scalar mfix,
                          real rowvector th, real matrix G, real matrix U,
                          real colvector wbest)
{
    real matrix Zall, dG, Pt, Qt, Ht, Vl, El, Vr, Er, V1, V2, Eg, R0, R1
    real colvector bl, br, b1, b2, c1, c2, z
    real scalar N, k0, T, LR, tI, tII, tl, g, i, sa, sb, sc, sl, n, phia, phib, phic, phil

    n = rows(Y)
    N = cols(Y)
    k0 = 2 + p
    _xbc_design(Y, p, s, dG, Zall)
    T = rows(dG)
    Pt = cross(Zall, Zall)
    Qt = cross(Zall, dG)
    Ht = cross(dG, dG)
    // linear Evans-Karras model (1): unrestricted and common-rho FGLS
    R0 = _xbc_rmat(N, k0, 0)
    _xbc_linfit(Pt, Qt, Ht, N, k0, R0, bl, Vl, El)
    R1 = _xbc_rmat(N, k0, 1)
    _xbc_linfit(Pt, Qt, Ht, N, k0, R1, br, Vr, Er)
    g = cols(R1)
    tl = br[2] / sqrt(Vr[g, g])
    // TAR model by grid-FGLS
    th = _xbc_grid(Y, p, s, dmax, trim, mfix, Zall, dG, G)
    if (missing(th[1])) return(J(1, 9, .))
    z = Y[|s - 1, th[1] \ n - 1, th[1]|] - Y[|s - 1 - th[2], th[1] \ n - 1 - th[2], th[1]|]
    wbest = (z :< th[3])
    _xbc_tarfull(Zall, dG, wbest, Pt, Qt, Ht, N, k0, b1, b2, V1, V2, Eg, tI, tII, c1, c2)
    // LR = -2 ln(L1/L2) = T (ln|S_lin| - ln|S_tar|), Gaussian SUR likelihood
    LR = T * (ln(det(El / T)) - ln(det(Eg / T)))
    // Phi statistics from the t ratios of the constants (WP 32a-c, 12)
    sa = 0
    sb = 0
    sc = 0
    sl = 0
    U = J(N, 12, .)
    for (i = 1; i <= N; i = i + 1) {
        g = (i - 1) * k0
        sb = sb + (b1[g + 1] / sqrt(V1[g + 1, g + 1]))^2
        sc = sc + (b2[g + 1] / sqrt(V2[g + 1, g + 1]))^2
        sl = sl + (bl[g + 1] / sqrt(Vl[g + 1, g + 1]))^2
        // unit results: rhoI t, rhoII t, deltaI t, deltaII t, rho_lin t, delta_lin t
        U[i, .] = (b1[g + 2], b1[g + 2] / sqrt(V1[g + 2, g + 2]),
                   b2[g + 2], b2[g + 2] / sqrt(V2[g + 2, g + 2]),
                   b1[g + 1], b1[g + 1] / sqrt(V1[g + 1, g + 1]),
                   b2[g + 1], b2[g + 1] / sqrt(V2[g + 1, g + 1]),
                   bl[g + 2], bl[g + 2] / sqrt(Vl[g + 2, g + 2]),
                   bl[g + 1], bl[g + 1] / sqrt(Vl[g + 1, g + 1]))
    }
    phia = (sb + sc) / (2 * N - 1)
    phib = sb / (N - 1)
    phic = sc / (N - 1)
    phil = sl / (N - 1)
    return((LR, tI, tII, tI^2 + tII^2, phia, phib, phic, tl, phil))
}

// ---------------------------------------------------------------------------
// linear FGLS fit used to generate bootstrap data
//   type 0: model (1) unrestricted ; 2: model (22) rho_n = 0 ;
//   3: model (33) delta_n = 0
//   returns coefficient matrix C (k0 x N) and re-centred residuals E (T x N)
// ---------------------------------------------------------------------------
void _xbc_dgp(real matrix Y, real scalar p, real scalar s, real scalar type,
              real matrix C, real matrix E)
{
    real matrix Zall, dG, Pt, Qt, Ht, R, Vg, Eg
    real colvector b, r
    real scalar N, k0, i

    N = cols(Y)
    k0 = 2 + p
    _xbc_design(Y, p, s, dG, Zall)
    Pt = cross(Zall, Zall)
    Qt = cross(Zall, dG)
    Ht = cross(dG, dG)
    R = _xbc_rmat(N, k0, type)
    _xbc_linfit(Pt, Qt, Ht, N, k0, R, b, Vg, Eg)
    C = J(k0, N, .)
    E = J(rows(dG), N, .)
    for (i = 1; i <= N; i = i + 1) {
        r = _xbc_blk(i, k0)
        C[., i] = b[r]
        E[., i] = dG[., i] - Zall[., r] * b[r]
    }
    // footnote 2 of WP: zero-mean residuals country by country
    E = E :- mean(E)
}

// recursion (WP eqs. 24, 25, 33): first s - 1 observations are the data
real matrix _xbc_gen(real matrix Y, real scalar p, real scalar s,
                     real matrix C, real matrix Es)
{
    real matrix Ys, D
    real rowvector dg
    real scalar n, N, t, j

    n = rows(Y)
    N = cols(Y)
    Ys = Y
    D = J(1, N, .) \ (Y[|2, 1 \ n, N|] - Y[|1, 1 \ n - 1, N|])
    for (t = s; t <= n; t = t + 1) {
        dg = C[1, .] + C[2, .] :* Ys[t - 1, .] + Es[t - s + 1, .]
        for (j = 1; j <= p; j = j + 1) {
            dg = dg + C[2 + j, .] :* D[t - j, .]
        }
        D[t, .] = dg
        Ys[t, .] = Ys[t - 1, .] + dg
    }
    return(Ys)
}

// ---------------------------------------------------------------------------
// Ljung-Box lag choice (BC Table 1 note): smallest p in 0..pmax for which the
// residuals of the linear FGLS model are uncorrelated for every unit at 5%,
// Q of order k = min(floor(T/2) - 2, 40) (the default of Stata's wntestq)
// ---------------------------------------------------------------------------
real scalar _xbc_lbsel(real matrix Y, real scalar pmax, real scalar s)
{
    real matrix C, E
    real colvector e
    real scalar p, i, k, T, j, q, ok, r0

    for (p = 0; p <= pmax; p = p + 1) {
        _xbc_dgp(Y, p, s, 0, C, E)
        T = rows(E)
        k = min((floor(T / 2) - 2, 40))
        ok = 1
        for (i = 1; i <= cols(E); i = i + 1) {
            e = E[., i]
            r0 = cross(e, e)
            q = 0
            for (j = 1; j <= k; j = j + 1) {
                q = q + (cross(e[|j + 1 \ T|], e[|1 \ T - j|]) / r0)^2 / (T - j)
            }
            q = T * (T + 2) * q
            if (chi2tail(k, q) <= 0.05) ok = 0
        }
        if (ok) return(p)
    }
    return(pmax)
}

// ---------------------------------------------------------------------------
// driver
//   yv, tv : variable and touse; n periods; p lags (-1: Ljung-Box with pmax);
//   dmax; trim; mfix (0 = search over all units); B replications
// ---------------------------------------------------------------------------
void _xbc_main(string scalar yv, string scalar tv, real scalar n,
               real scalar p, real scalar pmax, real scalar dmax,
               real scalar trim, real scalar mfix, real scalar B,
               real scalar csdm)
{
    real matrix Y, G, U, C, E, Es, Ys, Gb, Ub, BU, BR, BF, Zall, dG, M
    real rowvector S, th, Sb, thb, pv
    real colvector y, w, wb, idx, z
    real scalar N, q, s, T, b, nfail, k, m, d, i

    y = st_data(., yv, tv)
    Y = colshape(y, n)'
    N = cols(Y)
    if (csdm) Y = Y :- mean(Y')'
    if (p < 0) p = _xbc_lbsel(Y, pmax, max((pmax, dmax)) + 2)
    if (dmax < 1) dmax = max((p, 1))
    q = max((p, dmax))
    s = q + 2
    S = _xbc_stats(Y, p, s, dmax, trim, mfix, th, G, U, w)
    T = n - s + 1
    if (missing(S[1])) {
        st_numscalar("_xbc_ok", 0)
        return
    }
    st_numscalar("_xbc_ok", 1)

    // bootstraps (WP Sec. 2.2, 3.3, 3.4)
    BU = J(B, 1, .)
    BR = J(B, 5, .)
    BF = J(B, 4, .)
    nfail = 0
    if (B > 0) {
        // unrestricted linear model (1): linearity test
        _xbc_dgp(Y, p, s, 0, C, E)
        for (b = 1; b <= B; b = b + 1) {
            idx = ceil(runiform(T, 1) :* T)
            Ys = _xbc_gen(Y, p, s, C, E[idx, .])
            Sb = _xbc_stats(Ys, p, s, dmax, trim, mfix, thb, Gb, Ub, wb)
            if (hasmissing(Sb[1])) {
                nfail = nfail + 1
                continue
            }
            BU[b] = Sb[1]
        }
        // restricted model (22): linearity (restricted) and divergence tests
        _xbc_dgp(Y, p, s, 2, C, E)
        for (b = 1; b <= B; b = b + 1) {
            idx = ceil(runiform(T, 1) :* T)
            Ys = _xbc_gen(Y, p, s, C, E[idx, .])
            Sb = _xbc_stats(Ys, p, s, dmax, trim, mfix, thb, Gb, Ub, wb)
            if (hasmissing(Sb[(1, 2, 3, 8)])) {
                nfail = nfail + 1
                continue
            }
            BR[b, .] = Sb[(1, 2, 3, 4, 8)]
        }
        // model (33) without constants: absolute vs conditional convergence
        _xbc_dgp(Y, p, s, 3, C, E)
        for (b = 1; b <= B; b = b + 1) {
            idx = ceil(runiform(T, 1) :* T)
            Ys = _xbc_gen(Y, p, s, C, E[idx, .])
            Sb = _xbc_stats(Ys, p, s, dmax, trim, mfix, thb, Gb, Ub, wb)
            if (hasmissing(Sb[(5, 6, 7, 9)])) {
                nfail = nfail + 1
                continue
            }
            BF[b, .] = Sb[(5, 6, 7, 9)]
        }
        BU = select(BU, BU :< .)
        BR = select(BR, BR[., 1] :< .)
        BF = select(BF, BF[., 1] :< .)
    }
    // p-values: LR, R2, Phi right-tailed; t statistics left-tailed
    pv = J(1, 10, .)
    if (B > 0) {
        pv[1] = mean(BU :>= S[1])
        pv[2] = mean(BR[., 1] :>= S[1])
        pv[3] = mean(BR[., 2] :<= S[2])
        pv[4] = mean(BR[., 3] :<= S[3])
        pv[5] = mean(BR[., 4] :>= S[4])
        pv[6] = mean(BF[., 1] :>= S[5])
        pv[7] = mean(BF[., 2] :>= S[6])
        pv[8] = mean(BF[., 3] :>= S[7])
        pv[9] = mean(BR[., 5] :<= S[8])
        pv[10] = mean(BF[., 4] :>= S[9])
    }

    // profile of the criterion for the selected (m, d), and min by (m, d)
    M = J(N, dmax, .)
    for (i = 1; i <= rows(G); i = i + 1) {
        m = G[i, 1]
        d = G[i, 2]
        if (missing(M[m, d]) | G[i, 5] < M[m, d]) M[m, d] = G[i, 5]
    }
    G = select(G, (G[., 1] :== th[1]) :& (G[., 2] :== th[2]))
    G = sort(G, 3)
    z = Y[|s - 1, th[1] \ n - 1, th[1]|] - Y[|s - 1 - th[2], th[1] \ n - 1 - th[2], th[1]|]

    st_matrix("_xbc_stat", S)
    st_matrix("_xbc_pv", pv)
    st_matrix("_xbc_theta", (th, T, N, p, dmax, s))
    st_matrix("_xbc_unit", U)
    st_matrix("_xbc_prof", G[., (3, 4, 5)])
    st_matrix("_xbc_md", M)
    st_matrix("_xbc_reg", ((s::n), z, w))
    st_matrix("_xbc_bu", BU)
    st_matrix("_xbc_br", BR)
    st_matrix("_xbc_bf", BF)
    st_numscalar("_xbc_nfail", nfail)
    st_numscalar("_xbc_B", rows(BR))
}

end
