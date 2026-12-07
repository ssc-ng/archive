*! xtptcoint_cvengine 1.0.0  03dec2026
*! Mata engine for xtptcoint causality: panel smooth transition vector
*! error-correction model (PSTRVEC) and regime-wise Granger causality
*! (Omay, Hasanov & Ucar 2014; Tipoy, Breitenbach & Zerihun 2018)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Mata functions defined in an ado-file are private to that file; the
* command calls them through this program:
*     xtptcoint_cvengine _xcv_lintests(...)
*
* Step -> equation map (OHU 2014 = Omay, Hasanov & Ucar 2014)
*   _xcv_lintests  linearity tests of each equation of the linear PVECM
*                  against PSTR, OHU eq. (12)-(13) / TBZ eq. (20)-(21):
*                  LM_F, LM (chi2) and pseudo-LRT for Taylor orders
*                  k = 1..kmax (OHU Table 3); Terasvirta (1994) sequence
*                  F3, F2, F1 for the choice of m (OHU Table 4)
*   _xcv_gls       iterated feasible GLS of the system for given (gamma, c):
*                  unit fixed effects removed by the within transformation
*                  (exact in a balanced panel), errors correlated across the
*                  K equations and the N units, Sigma (KN x KN) re-estimated
*                  until convergence = Gaussian ML (OHU Sec. 2.3, fn. 8)
*   _xcv_fit       PSTRVEC, OHU eq. (10) with transition (11): grid over
*                  (gamma, c) then Nelder-Mead on the concentrated likelihood
*                  -n/2 log|Sigma(gamma, c)| (OHU Sec. 2.3); covariance of
*                  all parameters from the GLS information J' Sigma^-1 J
*   G(s) = 1 / (1 + exp(-g prod_j (s - c_j) / sd(s)^m)): gamma is reported
*   both as g (scale free, GTvDY 2017) and as g / sd(s)^m

program xtptcoint_cvengine
    version 14.0
    if (`"`0'"' != "") {
        mata: `0'
    }
end

version 14.0
mata:

struct _xcvdat {
    real matrix Yd, Xd, X
    real colvector s
    real scalar n, N, K, q, m, cov, sd, maxit, tol
}

// within transformation, unit blocks of n rows
real matrix _xcv_dm(real matrix M, real scalar n, real scalar N)
{
    real matrix R
    real scalar i

    R = M
    for (i = 1; i <= N; i = i + 1) {
        R[|(i - 1) * n + 1, 1 \ i * n, cols(M)|] =
            M[|(i - 1) * n + 1, 1 \ i * n, cols(M)|] :-
            mean(M[|(i - 1) * n + 1, 1 \ i * n, cols(M)|])
    }
    return(R)
}

// h(s) = prod_j (s - c_j) / sd^m ; G = invlogit(g h)
real colvector _xcv_h(real colvector s, real colvector c, real scalar sd)
{
    real colvector h
    real scalar j

    h = J(rows(s), 1, 1)
    for (j = 1; j <= rows(c); j = j + 1) {
        h = h :* (s :- c[j])
    }
    return(h / sd^rows(c))
}

real scalar _xcv_logdet(real matrix S)
{
    real matrix L

    L = cholesky(S)
    if (hasmissing(L)) return(.)
    return(2 * sum(ln(diagonal(L))))
}

// ---------------------------------------------------------------------------
// iterated FGLS of the system Yd = Wd B + E for one design Wd (same
// regressors in every equation, coefficients common to the N units).
// cov 1: Sigma unrestricted KN x KN (OHU); 2: Sigma_K (x) I_N (cross-
// equation only).  Returns the objective log|Sigma| (cov 1) or
// N log|Sigma_K| (cov 2); b (Kq x 1, equation blocks), S, Om = S^-1 and
// the GLS information A = sum_t Z_t' Om Z_t.
// ---------------------------------------------------------------------------
real scalar _xcv_gls(struct _xcvdat scalar D, real matrix Wd, real colvector b,
                     real matrix S, real matrix Om, real matrix A)
{
    real scalar n, N, K, q, it, t, l, mm
    real colvector idx, bo, r
    real matrix Wt, Yt, OW, E, Em, SK, B

    n = D.n
    N = D.N
    K = D.K
    q = cols(Wd)
    Om = I(K * N)
    b = J(K * q, 1, 0)
    for (it = 1; it <= D.maxit; it = it + 1) {
        A = J(K * q, K * q, 0)
        r = J(K * q, 1, 0)
        for (t = 1; t <= n; t = t + 1) {
            idx = (0::N - 1) :* n :+ t
            Wt = Wd[idx, .]
            Yt = D.Yd[idx, .]
            for (l = 1; l <= K; l = l + 1) {
                for (mm = 1; mm <= K; mm = mm + 1) {
                    OW = Om[|(l - 1) * N + 1, (mm - 1) * N + 1 \ l * N, mm * N|] * Wt
                    A[|(l - 1) * q + 1, (mm - 1) * q + 1 \ l * q, mm * q|] =
                        A[|(l - 1) * q + 1, (mm - 1) * q + 1 \ l * q, mm * q|] + cross(Wt, OW)
                    // block l of Z_t' Om y_t = sum_m W_t' Om_lm y_mt
                    r[|(l - 1) * q + 1 \ l * q|] = r[|(l - 1) * q + 1 \ l * q|] +
                        cross(Wt, Om[|(l - 1) * N + 1, (mm - 1) * N + 1 \ l * N, mm * N|] * Yt[., mm])
                }
            }
        }
        bo = b
        b = invsym(A) * r
        B = colshape(b, q)'
        E = D.Yd - Wd * B
        if (D.cov == 1) {
            Em = J(n, K * N, .)
            for (l = 1; l <= K; l = l + 1) {
                Em[|1, (l - 1) * N + 1 \ n, l * N|] = colshape(E[., l], n)'
            }
            S = cross(Em, Em) / n
        }
        else {
            SK = cross(E, E) / (n * N)
            S = SK # I(N)
        }
        Om = invsym(S)
        if (it > 1) {
            if (mreldif(b, bo) < D.tol) break
        }
    }
    if (D.cov == 1) return(_xcv_logdet(S))
    return(N * _xcv_logdet(SK))
}

// concentrated objective for (g, c)
real scalar _xcv_prof(struct _xcvdat scalar D, real scalar g, real colvector c)
{
    real colvector G, b
    real matrix Wd, S, Om, A

    G = invlogit(g :* _xcv_h(D.s, c, D.sd))
    Wd = _xcv_dm((D.X, G :* D.X), D.n, D.N)
    return(_xcv_gls(D, Wd, b, S, Om, A))
}

void _xcv_ev(real scalar todo, real rowvector p, struct _xcvdat scalar D,
             real scalar v, real rowvector gr, real matrix H)
{
    real scalar g
    real colvector c

    g = exp(p[1])
    if (g > 1000) g = 1000
    c = sort(p[|2 \ cols(p)|]', 1)
    v = -_xcv_prof(D, g, c)
}

// ---------------------------------------------------------------------------
// linearity tests.  yv: K differenced variables; xv: q0 regressors of the
// linear PVECM; sv: candidate transition variables.  Equation by equation,
// pooled within OLS (OHU Sec. 3: "for each equation separately").
// _xcv_lin rows (cand, eq): F_k, p_k for k = 1..kmax, LM_1, p, LRT_1, p
// _xcv_ter rows (cand, eq): F1, p1, F2, p2, F3, p3 (Terasvirta sequence)
// ---------------------------------------------------------------------------
void _xcv_lintests(string scalar yv, string scalar xv, string scalar sv,
                   string scalar tv, real scalar n, real scalar kmax)
{
    real matrix Y, X, Sc, Xd, Z, Zd, L, T, Wk
    real colvector y, s, e0, e
    real scalar N, K, q0, nc, ci, l, k, nN, SSR0, SSR1, df1, df2, F, LM, LR
    real rowvector SSR, row, trow
    real scalar Fa, d1, d2

    Y = st_data(., yv, tv)
    X = st_data(., xv, tv)
    Sc = st_data(., sv, tv)
    nN = rows(Y)
    N = nN / n
    K = cols(Y)
    q0 = cols(X)
    nc = cols(Sc)
    Xd = _xcv_dm(X, n, N)
    L = J(nc * K, 2 * kmax + 4, .)
    T = J(nc * K, 6, .)
    for (ci = 1; ci <= nc; ci = ci + 1) {
        // affine transformations of s leave the tests unchanged
        s = Sc[., ci]
        s = (s :- mean(s)) / sqrt(variance(s))
        for (l = 1; l <= K; l = l + 1) {
            y = _xcv_dm(Y[., l], n, N)
            SSR = J(1, kmax + 1, .)
            e0 = y - Xd * invsym(cross(Xd, Xd)) * cross(Xd, y)
            SSR[1] = cross(e0, e0)
            Z = X
            for (k = 1; k <= kmax; k = k + 1) {
                Z = Z, (s:^k) :* X
                Zd = _xcv_dm(Z, n, N)
                e = y - Zd * invsym(cross(Zd, Zd)) * cross(Zd, y)
                SSR[k + 1] = cross(e, e)
            }
            row = J(1, 2 * kmax + 4, .)
            SSR0 = SSR[1]
            for (k = 1; k <= kmax; k = k + 1) {
                SSR1 = SSR[k + 1]
                df1 = k * q0
                df2 = nN - N - q0 - df1
                F = ((SSR0 - SSR1) / df1) / (SSR0 / df2)
                row[2 * k - 1] = F
                row[2 * k] = Ftail(df1, df2, F)
            }
            // k = 1: LM (chi2) and pseudo-LRT (Colletaz-Hurlin 2006)
            LM = nN * (SSR0 - SSR[2]) / SSR0
            LR = -nN * ln(SSR[2] / SSR0)
            row[2 * kmax + 1] = LM
            row[2 * kmax + 2] = chi2tail(q0, LM)
            row[2 * kmax + 3] = LR
            row[2 * kmax + 4] = chi2tail(q0, LR)
            L[(ci - 1) * K + l, .] = row
            // Terasvirta (1994) sequence on the k = 3 regression (ordinary F)
            trow = J(1, 6, .)
            if (kmax >= 3) {
                for (k = 1; k <= 3; k = k + 1) {
                    d1 = q0
                    d2 = nN - N - q0 - k * q0
                    Fa = ((SSR[k] - SSR[k + 1]) / d1) / (SSR[k + 1] / d2)
                    trow[2 * k - 1] = Fa
                    trow[2 * k] = Ftail(d1, d2, Fa)
                }
            }
            T[(ci - 1) * K + l, .] = trow
        }
    }
    st_matrix("_xcv_lin", L)
    st_matrix("_xcv_ter", T)
}

// ---------------------------------------------------------------------------
// estimation.  m = 0: linear PVECM; m = 1, 2: PSTRVEC.  Results:
//   _xcv_b, _xcv_V    coefficients (equation blocks: linear part, then
//                     G-part), then g, c (m >= 1)
//   _xcv_Sig          Sigma at the optimum
//   _xcv_info         (obj, g, g_raw, sd(s), iterations of the optimizer,
//                      converged)
//   _xcv_G            G(s_it) in the sample order
//   _xcv_grid         profile over the grid (g, c1, c2, obj)
// ---------------------------------------------------------------------------
void _xcv_fit(string scalar yv, string scalar xv, string scalar sv,
              string scalar tv, real scalar n, real scalar m, real scalar cov,
              real scalar ng, real scalar ncg, real scalar maxit,
              real scalar tol)
{
    struct _xcvdat scalar D
    real colvector b, gg, qs, c, G, h, dG, c0, bb, Gx, cc
    real matrix Wd, S, Om, A, V, Grid, J1, Jl, Info, OJ, B, Bt, Pr
    real rowvector ix
    real scalar N, K, q, obj, i, j, k, best, gbest, t, l, mm, P, conv, it
    real scalar lo, hi, g
    real rowvector p0, p
    transmorphic O

    D.Yd = st_data(., yv, tv)
    D.X = st_data(., xv, tv)
    D.n = n
    D.N = rows(D.Yd) / n
    D.K = cols(D.Yd)
    D.q = cols(D.X)
    D.m = m
    D.cov = cov
    D.maxit = maxit
    D.tol = tol
    D.Yd = _xcv_dm(D.Yd, n, D.N)
    N = D.N
    K = D.K
    if (m == 0) {
        Wd = _xcv_dm(D.X, n, N)
        obj = _xcv_gls(D, Wd, b, S, Om, A)
        st_matrix("_xcv_b", b')
        st_matrix("_xcv_V", invsym(A))
        st_matrix("_xcv_Sig", S)
        st_matrix("_xcv_info", (obj, ., ., ., 0, 1))
        return
    }
    D.s = st_data(., sv, tv)
    D.sd = sqrt(variance(D.s))
    // grid (OHU Sec. 2.3): g on a log scale, c on quantiles of s
    gg = exp(rangen(ln(0.1), ln(100), ng))
    qs = mm_quantile_xcv(D.s, rangen(0.05, 0.95, ncg))
    Grid = J(0, 4, .)
    best = .
    p0 = J(1, 1 + m, .)
    for (i = 1; i <= rows(gg); i = i + 1) {
        for (j = 1; j <= rows(qs); j = j + 1) {
            if (m == 1) {
                obj = _xcv_prof(D, gg[i], qs[j])
                Grid = Grid \ (gg[i], qs[j], ., obj)
                if (obj < best) {
                    best = obj
                    p0 = (ln(gg[i]), qs[j])
                }
            }
            else {
                for (k = j + 1; k <= rows(qs); k = k + 1) {
                    obj = _xcv_prof(D, gg[i], (qs[j] \ qs[k]))
                    Grid = Grid \ (gg[i], qs[j], qs[k], obj)
                    if (obj < best) {
                        best = obj
                        p0 = (ln(gg[i]), qs[j], qs[k])
                    }
                }
            }
        }
    }
    // Nelder-Mead from the best grid point
    O = optimize_init()
    optimize_init_evaluator(O, &_xcv_ev())
    optimize_init_evaluatortype(O, "d0")
    optimize_init_technique(O, "nm")
    optimize_init_nmsimplexdeltas(O, (0.5, J(1, m, 0.25 * D.sd)))
    optimize_init_argument(O, 1, D)
    optimize_init_params(O, p0)
    optimize_init_conv_ptol(O, 1e-9)
    optimize_init_conv_vtol(O, 1e-11)
    optimize_init_conv_maxiter(O, 2000)
    optimize_init_tracelevel(O, "none")
    conv = 1
    if (_optimize(O) != 0) conv = 0
    p = optimize_result_params(O)
    it = optimize_result_iterations(O)
    if (-optimize_result_value(O) > best) p = p0
    g = exp(p[1])
    if (g > 1000) g = 1000
    c = sort(p[|2 \ cols(p)|]', 1)
    // keep c inside the observed range of s
    lo = min(D.s)
    hi = max(D.s)
    for (j = 1; j <= rows(c); j = j + 1) {
        if (c[j] < lo) c[j] = lo
        if (c[j] > hi) c[j] = hi
    }
    h = _xcv_h(D.s, c, D.sd)
    G = invlogit(g :* h)
    Wd = _xcv_dm((D.X, G :* D.X), n, N)
    obj = _xcv_gls(D, Wd, b, S, Om, A)
    // covariance of (b, g, c): information J' Om J, J_t rows (l, i)
    q = 2 * D.q
    P = K * q + 1 + m
    B = colshape(b, q)'
    Bt = B[|D.q + 1, 1 \ q, K|]
    dG = G :* (1 :- G)
    Pr = _xcv_dcols(D, dG, h, g, c, Bt)
    Info = J(P, P, 0)
    for (t = 1; t <= n; t = t + 1) {
        bb = (0::N - 1) :* n :+ t
        J1 = J(K * N, P, 0)
        for (l = 1; l <= K; l = l + 1) {
            J1[|(l - 1) * N + 1, (l - 1) * q + 1 \ l * N, l * q|] = Wd[bb, .]
            J1[|(l - 1) * N + 1, K * q + 1 \ l * N, P|] =
                Pr[bb, ((l - 1) * (1 + m) + 1)..(l * (1 + m))]
        }
        OJ = Om * J1
        Info = Info + cross(J1, OJ)
    }
    // gamma at its bound: the information for gamma is degenerate (sharp
    // threshold); the covariance of the other parameters is computed
    // conditional on gamma, whose row and column are set to zero
    if (g >= 999.9) {
        ix = (1..(K * q)), ((K * q + 2)..P)
        V = J(P, P, 0)
        V[ix, ix] = invsym(Info[ix, ix])
    }
    else V = invsym(Info)
    st_matrix("_xcv_b", (b', g, c'))
    st_matrix("_xcv_V", V)
    st_matrix("_xcv_Sig", S)
    st_matrix("_xcv_info", (obj, g, g / D.sd^m, D.sd, it, conv))
    st_matrix("_xcv_G", G)
    st_matrix("_xcv_grid", Grid)
}

// derivative series for g and c, demeaned within units: nN x K(1 + m),
// equation l in columns (l - 1)(1 + m) + 1 .. l(1 + m)
real matrix _xcv_dcols(struct _xcvdat scalar D, real colvector dG,
                       real colvector h, real scalar g, real colvector c,
                       real matrix Bt)
{
    real scalar K, m, l, j, k
    real colvector xb, hj
    real matrix R

    K = D.K
    m = rows(c)
    R = J(rows(h), K * (1 + m), .)
    for (l = 1; l <= K; l = l + 1) {
        xb = D.X * Bt[., l]
        R[., (l - 1) * (1 + m) + 1] = _xcv_dm(dG :* h :* xb, D.n, D.N)
        for (j = 1; j <= m; j = j + 1) {
            hj = J(rows(h), 1, -1 / D.sd^m)
            for (k = 1; k <= m; k = k + 1) {
                if (k != j) hj = hj :* (D.s :- c[k])
            }
            R[., (l - 1) * (1 + m) + 1 + j] = _xcv_dm(dG :* g :* hj :* xb, D.n, D.N)
        }
    }
    return(R)
}

// quantiles (type 7) without moremata
real colvector mm_quantile_xcv(real colvector x, real colvector p)
{
    real colvector s, r
    real scalar n, i, hh, lo

    s = sort(x, 1)
    n = rows(s)
    r = J(rows(p), 1, .)
    for (i = 1; i <= rows(p); i = i + 1) {
        hh = (n - 1) * p[i] + 1
        lo = floor(hh)
        r[i] = s[n]
        if (lo < n) r[i] = s[lo] + (hh - lo) * (s[lo + 1] - s[lo])
    }
    return(r)
}

end
