*! xtptcoint_psengine 1.0.0  03dec2026
*! Mata engine of xtptcoint urt, method(plstar): unit-root tests in panel
*! LSTAR / LSTART models with time as transition variable (Sandberg 2016,
*! Empirical Economics 51: 1053-1083)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step-to-equation map
*   _xps_aux     augmented auxiliary regressions (10) [model mu] and (11)
*                [model tau]: the third-order Taylor expansion of the logistic
*                transition in t (eq. 2) around gamma_i = 0; t ratio
*                t^a_i = (rho_i - 1)/se(rho_i); linearity F tests of
*                footnote 14 (dynamics, deterministics, both)
*   _xps_ic      lag order p_i under the null (eq. 14/15): MAIC of Ng and
*                Perron (2001) with p_max = int(12 (T/100)^(1/4)) (Sec. 5.1)
*   _xps_mom     moments xi(T), sigma^2(T) of t_i(T) from Table 6 (App. B)
*   _xps_panel   Z3 of eq. (17) (unbalanced form of Sec. 4.1 when T_i differ)
*   _xps_boot    bootstrap of Sec. 5.4, steps I-VI (Smith et al. 2004)
*   _xps_tsim    null distribution of t_i(T) (random walk, Lemma 1)
*   _xps_tsimp   null distribution of t^a_i at the unit's own (T_i, p_i);
*                gives the unit p-values and the lag-adjusted moments of the
*                added statistic Z3-adj (Im, Pesaran and Shin 2003, W_tbar)

program define xtptcoint_psengine
    version 14.0
    mata: `0'
end

mata:

// OLS with column equilibration; returns 0 when X'X is singular
real scalar _xps_ols(real colvector y, real matrix X, real colvector b,
                     real colvector se, real scalar ssr)
{
    real rowvector sc
    real matrix Xs, iXX
    real colvector e
    real scalar k, df
    k = cols(X)
    df = rows(X) - k
    if (df < 1) {
        return(0)
    }
    sc = sqrt(colsum(X :* X))
    if (hasmissing(sc)) {
        return(0)
    }
    if (min(sc) <= 0) {
        return(0)
    }
    Xs = X :/ sc
    iXX = invsym(cross(Xs, Xs))
    if (diag0cnt(iXX) > 0) {
        return(0)
    }
    b = iXX * cross(Xs, y)
    e = y - Xs * b
    ssr = cross(e, e)
    se = sqrt(diagonal(iXX) :* (ssr / df))
    b = b :/ sc'
    se = se :/ sc'
    return(1)
}

real scalar _xps_ssr(real colvector y, real matrix X)
{
    real colvector b, se
    real scalar ssr, ok
    ok = _xps_ols(y, X, b, se, ssr)
    if (!ok) {
        return(.)
    }
    return(ssr)
}

// eq. (10)/(11): y_t on [y_t-1, d_t, y_t-1 x (t, t^2, t^3), dy lags], t = 1..T_i
// returns t^a_i; Fv = (F_Dy, p_Dy, F_De, p_De, F_AR, p_AR)
real scalar _xps_aux(real colvector y, real scalar p, real scalar tr,
                     real rowvector Fv)
{
    real scalar n, a, T, j, ok, k, ssru, ssr0, kd, df
    real colvector rr, s, yl, yy, b, se
    real matrix D, X, L
    real rowvector m
    n = rows(y)
    a = p + 2
    T = n - a + 1
    Fv = J(1, 6, .)
    rr = (a::n)
    s = (1::T) :/ T
    yl = y[rr :- 1]
    yy = y[rr]
    D = J(T, 1, 1), s, (s :^ 2), (s :^ 3)
    if (tr) {
        D = D, (s :^ 4)
    }
    kd = cols(D)
    L = J(T, 0, .)
    for (j = 1; j <= p; j = j + 1) {
        L = L, (y[rr :- j] - y[rr :- (j + 1)])
    }
    X = yl, D, (yl :* s), (yl :* (s :^ 2)), (yl :* (s :^ 3)), L
    ok = _xps_ols(yy, X, b, se, ssru)
    if (!ok) {
        return(.)
    }
    k = cols(X)
    df = T - k
    // F_Dy: interactions y_t-1 x t^j (phi_i1..phi_i3 = 0)
    m = J(1, k, 1)
    m[(2 + kd)..(4 + kd)] = J(1, 3, 0)
    ssr0 = _xps_ssr(yy, select(X, m))
    Fv[1] = ((ssr0 - ssru) / 3) / (ssru / df)
    Fv[2] = Ftail(3, df, Fv[1])
    // F_De: nonlinear deterministics (mu: t, t^2, t^3; tau: t^2, t^3, t^4)
    m = J(1, k, 1)
    m[(3 + tr)..(5 + tr)] = J(1, 3, 0)
    ssr0 = _xps_ssr(yy, select(X, m))
    Fv[3] = ((ssr0 - ssru) / 3) / (ssru / df)
    Fv[4] = Ftail(3, df, Fv[3])
    // F_AR: both sets
    m[(2 + kd)..(4 + kd)] = J(1, 3, 0)
    ssr0 = _xps_ssr(yy, select(X, m))
    Fv[5] = ((ssr0 - ssru) / 6) / (ssru / df)
    Fv[6] = Ftail(6, df, Fv[5])
    return((b[1] - 1) / se[1])
}

// t ratio only (bootstrap and simulation)
real scalar _xps_tonly(real colvector y, real scalar p, real scalar tr)
{
    real scalar n, a, T, j, ok, ssru
    real colvector rr, s, yl, b, se
    real matrix X
    n = rows(y)
    a = p + 2
    T = n - a + 1
    rr = (a::n)
    s = (1::T) :/ T
    yl = y[rr :- 1]
    X = yl, J(T, 1, 1), s, (s :^ 2), (s :^ 3)
    if (tr) {
        X = X, (s :^ 4)
    }
    X = X, (yl :* s), (yl :* (s :^ 2)), (yl :* (s :^ 3))
    for (j = 1; j <= p; j = j + 1) {
        X = X, (y[rr :- j] - y[rr :- (j + 1)])
    }
    ok = _xps_ols(y[rr], X, b, se, ssru)
    if (!ok) {
        return(.)
    }
    return((b[1] - 1) / se[1])
}

// linear ADF(p) t ratio on rows a..n; e = residuals
real scalar _xps_adf(real colvector y, real scalar p, real scalar tr, real scalar a,
                     real colvector e)
{
    real scalar n, T, j, ok, ssr
    real colvector rr, dy, b, se
    real matrix X
    n = rows(y)
    T = n - a + 1
    rr = (a::n)
    dy = y[rr] - y[rr :- 1]
    X = y[rr :- 1], J(T, 1, 1)
    if (tr) {
        X = X, rr
    }
    for (j = 1; j <= p; j = j + 1) {
        X = X, (y[rr :- j] - y[rr :- (j + 1)])
    }
    ok = _xps_ols(dy, X, b, se, ssr)
    if (!ok) {
        e = J(T, 1, .)
        return(.)
    }
    e = dy - X * b
    return(b[1] / se[1])
}

// lag order: 1 = MAIC (Ng-Perron 2001, OLS-detrended data), 2 = AIC, 3 = BIC
real scalar _xps_ic(real colvector y, real scalar tr, real scalar pmax, real scalar icn)
{
    real scalar n, a, Ne, p, j, ok, ssr, s2, crit, best, pb, syl
    real colvector tt, yd, rr, dy, yl, b, se
    real matrix Dd, X
    n = rows(y)
    tt = (1::n)
    Dd = J(n, 1, 1)
    if (tr) {
        Dd = Dd, tt
    }
    yd = y - Dd * (invsym(cross(Dd, Dd)) * cross(Dd, y))
    a = pmax + 2
    Ne = n - a + 1
    rr = (a::n)
    dy = yd[rr] - yd[rr :- 1]
    yl = yd[rr :- 1]
    syl = cross(yl, yl)
    best = .
    pb = 0
    for (p = 0; p <= pmax; p = p + 1) {
        X = yl
        for (j = 1; j <= p; j = j + 1) {
            X = X, (yd[rr :- j] - yd[rr :- (j + 1)])
        }
        ok = _xps_ols(dy, X, b, se, ssr)
        if (!ok) {
            continue
        }
        s2 = ssr / Ne
        crit = ln(s2) + p * ln(Ne) / Ne
        if (icn == 1) {
            crit = ln(s2) + 2 * ((b[1] * b[1]) * syl / s2 + p) / Ne
        }
        if (icn == 2) {
            crit = ln(s2) + 2 * p / Ne
        }
        if (crit < best) {
            best = crit
            pb = p
        }
    }
    return(pb)
}

// Table 6 moments (E, V) of t_i(T), linear interpolation in 1/T; T = . gives T = oo
real rowvector _xps_mom(real scalar T, real scalar tr)
{
    real colvector x, E, V
    real scalar j, w, xt
    x = (1/15 \ 1/25 \ 1/50 \ 1/100 \ 1/250 \ 1/500 \ 1/1000 \ 0)
    E = (-.362 \ -.652 \ -.900 \ -1.030 \ -1.112 \ -1.137 \ -1.149 \ -1.151)
    V = (1.921 \ 1.579 \ 1.481 \ 1.463 \ 1.452 \ 1.446 \ 1.441 \ 1.440)
    if (tr) {
        E = (-.190 \ -.520 \ -.815 \ -.972 \ -1.068 \ -1.101 \ -1.114 \ -1.120)
        V = (1.885 \ 1.443 \ 1.354 \ 1.338 \ 1.331 \ 1.328 \ 1.326 \ 1.324)
    }
    if (T >= .) {
        return((E[8], V[8]))
    }
    xt = 1 / T
    if (xt >= x[1]) {
        return((E[1], V[1]))
    }
    for (j = 1; j <= 7; j = j + 1) {
        if (xt <= x[j]) {
            if (xt >= x[j + 1]) {
                w = (x[j] - xt) / (x[j] - x[j + 1])
                return(((1 - w) * E[j] + w * E[j + 1], (1 - w) * V[j] + w * V[j + 1]))
            }
        }
    }
    return((E[8], V[8]))
}

// Z3 of eq. (17); fills P (lags), Tv (T_i), tv (t^a_i)
real scalar _xps_panel(real matrix Y, real scalar tr, real scalar pfix, real scalar pmax,
                       real scalar icn, real scalar Tfix, real colvector P,
                       real colvector Tv, real colvector tv)
{
    real scalar n, N, i, xi, s2, Tm
    real rowvector mo
    n = rows(Y)
    N = cols(Y)
    P = J(N, 1, .)
    Tv = J(N, 1, .)
    tv = J(N, 1, .)
    xi = 0
    s2 = 0
    for (i = 1; i <= N; i = i + 1) {
        P[i] = pfix
        if (pfix < 0) {
            P[i] = _xps_ic(Y[., i], tr, pmax, icn)
        }
        Tv[i] = n - P[i] - 1
        tv[i] = _xps_tonly(Y[., i], P[i], tr)
        Tm = Tv[i]
        if (Tfix > 0) {
            Tm = Tfix
        }
        mo = _xps_mom(Tm, tr)
        xi = xi + mo[1]
        s2 = s2 + mo[2]
    }
    if (hasmissing(tv)) {
        return(.)
    }
    xi = xi / N
    s2 = s2 / N
    return(sqrt(N) * (mean(tv) - xi) / sqrt(s2))
}

// null distribution of t_i(T): random walks with T + 1 observations, p = 0
real colvector _xps_tsim(real scalar T, real scalar tr, real scalar R)
{
    real colvector out, y
    real scalar r
    out = J(R, 1, .)
    for (r = 1; r <= R; r = r + 1) {
        y = runningsum(rnormal(T + 1, 1, 0, 1))
        out[r] = _xps_tonly(y, 0, tr)
    }
    return(select(out, out :< .))
}

// null distribution of t^a with p lags: iid random walks of length n
real colvector _xps_tsimp(real scalar n, real scalar p, real scalar tr, real scalar R)
{
    real colvector out
    real scalar r
    out = J(R, 1, .)
    for (r = 1; r <= R; r = r + 1) {
        out[r] = _xps_tonly(runningsum(rnormal(n, 1, 0, 1)), p, tr)
    }
    return(select(out, out :< .))
}

real scalar _xps_q(real colvector v, real scalar p)
{
    real colvector s
    real scalar k
    s = sort(select(v, v :< .), 1)
    if (rows(s) == 0) {
        return(.)
    }
    k = ceil(p * rows(s))
    if (k < 1) {
        k = 1
    }
    return(s[k])
}

// Sec. 5.4 steps I-VI; bst = 1 multivariate normal (paper), 2 = resample periods
real colvector _xps_boot(real matrix Y, real colvector pv, real scalar tr,
                         real scalar pfix, real scalar pmax, real scalar icn,
                         real scalar Tfix, real scalar B, real scalar bst)
{
    real matrix E, Zc, X, Sig, A, Vv, Es, Dy, Ys
    real colvector rr, dy, b, se, e, Out, Pb, Tb, tb, idx
    real rowvector Lv
    real scalar n, N, ps, a, Te, i, j, ok, ssr, rep, s
    n = rows(Y)
    N = cols(Y)
    ps = max(pv)
    a = ps + 2
    Te = n - a + 1
    rr = (a::n)
    E = J(Te, N, .)
    Zc = J(max((ps, 1)), N, 0)
    // step I: null model (14)/(15) with the selected p_i
    for (i = 1; i <= N; i = i + 1) {
        dy = Y[rr, i] - Y[rr :- 1, i]
        X = J(Te, 0, .)
        for (j = 1; j <= pv[i]; j = j + 1) {
            X = X, (Y[rr :- j, i] - Y[rr :- (j + 1), i])
        }
        if (tr) {
            X = X, J(Te, 1, 1)
        }
        e = dy
        if (cols(X) > 0) {
            ok = _xps_ols(dy, X, b, se, ssr)
            if (ok) {
                e = dy - X * b
                if (pv[i] > 0) {
                    Zc[1..pv[i], i] = b[1..pv[i]]
                }
            }
        }
        // step II: recentre
        E[., i] = e :- mean(e)
    }
    // step III: covariance of the recentred residuals
    Sig = cross(E, E) / Te
    A = cholesky(Sig)
    if (hasmissing(A)) {
        symeigensystem(Sig, Vv, Lv)
        Lv = Lv :* (Lv :> 0)
        A = Vv :* sqrt(Lv)
    }
    Out = J(B, 1, .)
    for (rep = 1; rep <= B; rep = rep + 1) {
        if (bst == 2) {
            idx = ceil(runiform(n - 1, 1) :* Te)
            Es = E[idx, .]
        }
        else {
            Es = rnormal(n - 1, N, 0, 1) * A'
        }
        // step IV: unit-root samples, zero initial values
        Dy = J(n, N, 0)
        for (s = 2; s <= n; s = s + 1) {
            Dy[s, .] = Es[s - 1, .]
            for (j = 1; j <= ps; j = j + 1) {
                if (s - j >= 2) {
                    Dy[s, .] = Dy[s, .] + Zc[j, .] :* Dy[s - j, .]
                }
            }
        }
        Ys = Dy
        for (s = 2; s <= n; s = s + 1) {
            Ys[s, .] = Ys[s - 1, .] + Dy[s, .]
        }
        // step V: the whole statistic, lags re-chosen
        Out[rep] = _xps_panel(Ys, tr, pfix, pmax, icn, Tfix, Pb, Tb, tb)
    }
    return(Out)
}

void _xps_main(string scalar yv, real scalar n, real scalar tr, real scalar pfix,
               real scalar pmax, real scalar icn, real scalar B, real scalar R,
               real scalar Tfix, real scalar bst)
{
    real matrix Y, U, Ecd, Rho
    real colvector P, Tv, tv, e, sims, Pu, Bt
    real rowvector Fv, mo
    real scalar N, i, j, k, Z3, Z2, a, cd, lm, Te, tadf, nb, pb, xi3, s3, Tm, npair
    real scalar xia, sa, Za
    st_numscalar("_xps_ok", 0)
    Y = st_data(., yv)
    N = rows(Y) / n
    Y = colshape(Y, n)'
    Z3 = _xps_panel(Y, tr, pfix, pmax, icn, Tfix, P, Tv, tv)
    if (Z3 >= .) {
        return
    }
    // unit table: p, T_i, t_a, p_sim, cv5_sim, t_adf, F_Dy, p, F_De, p, F_AR, p
    U = J(N, 12, .)
    for (i = 1; i <= N; i = i + 1) {
        U[i, 3] = _xps_aux(Y[., i], P[i], tr, Fv)
        U[i, 1] = P[i]
        U[i, 2] = Tv[i]
        U[i, 7..12] = Fv
        U[i, 6] = _xps_adf(Y[., i], P[i], tr, P[i] + 2, e)
    }
    // unit null at the unit's own lag order; lag-adjusted moments
    Za = .
    if (R > 0) {
        xia = 0
        sa = 0
        Pu = uniqrows(P)
        for (k = 1; k <= rows(Pu); k = k + 1) {
            sims = _xps_tsimp(n, Pu[k], tr, R)
            for (i = 1; i <= N; i = i + 1) {
                if (P[i] == Pu[k]) {
                    U[i, 4] = mean(sims :<= U[i, 3])
                    U[i, 5] = _xps_q(sims, .05)
                    xia = xia + mean(sims) / N
                    sa = sa + variance(sims) / N
                }
            }
        }
        Za = sqrt(N) * (mean(tv) - xia) / sqrt(sa)
    }
    // moments used by Z3
    xi3 = 0
    s3 = 0
    for (i = 1; i <= N; i = i + 1) {
        Tm = Tv[i]
        if (Tfix > 0) {
            Tm = Tfix
        }
        mo = _xps_mom(Tm, tr)
        xi3 = xi3 + mo[1] / N
        s3 = s3 + mo[2] / N
    }
    mo = _xps_mom(., tr)
    Z2 = sqrt(N) * (mean(tv) - mo[1]) / sqrt(mo[2])
    // cross-section dependence: residuals of linear ADF(p_i) on common periods
    a = max(P) + 2
    Te = n - a + 1
    Ecd = J(Te, N, .)
    for (i = 1; i <= N; i = i + 1) {
        tadf = _xps_adf(Y[., i], P[i], tr, a, e)
        Ecd[., i] = e
    }
    Rho = correlation(Ecd)
    cd = 0
    lm = 0
    for (i = 1; i <= N - 1; i = i + 1) {
        for (j = i + 1; j <= N; j = j + 1) {
            cd = cd + Rho[i, j]
            lm = lm + Rho[i, j] * Rho[i, j]
        }
    }
    npair = N * (N - 1) / 2
    cd = sqrt(Te / npair) * cd
    lm = Te * lm
    // bootstrap
    nb = 0
    pb = .
    Bt = J(0, 1, .)
    if (B > 0) {
        Bt = _xps_boot(Y, P, tr, pfix, pmax, icn, Tfix, B, bst)
        Bt = select(Bt, Bt :< .)
        nb = rows(Bt)
        if (nb > 0) {
            pb = mean(Bt :< Z3)
            st_matrix("_xps_bt", Bt)
            st_matrix("_xps_bq", (_xps_q(Bt, .01), _xps_q(Bt, .05), _xps_q(Bt, .10)))
        }
    }
    st_matrix("_xps_unit", U)
    // stat: Z3 p Z2 p tbar_a tbar_adf CD p LM df p xi3 s2_3 p_boot nb Te_cd
    st_matrix("_xps_stat", (Z3, normal(Z3), Z2, normal(Z2), mean(tv), mean(U[., 6]),
        cd, 2 * normal(-abs(cd)), lm, npair, chi2tail(npair, lm), xi3, s3, pb, nb, Te,
        Za, normal(Za)))
    st_matrix("_xps_Y", Y)
    st_numscalar("_xps_ok", 1)
}

// Table 6 check: moments of t_i(T) under the null
void _xps_tabcheck(real scalar T, real scalar tr, real scalar R)
{
    real colvector s
    real rowvector mo
    string scalar md
    s = _xps_tsim(T, tr, R)
    mo = _xps_mom(T, tr)
    md = "mu "
    if (tr) {
        md = "tau"
    }
    printf("T = %4.0f  model %s  reps %f:  E = %8.4f  V = %8.4f   Table 6: E = %8.4f  V = %8.4f\n",
        T, md, rows(s), mean(s), variance(s), mo[1], mo[2])
}

end
