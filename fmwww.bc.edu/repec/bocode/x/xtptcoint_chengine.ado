*! xtptcoint_chengine 1.0.0  03dec2026
*! Mata engine of xtptcoint urt, method(nliv): nonlinear IV unit-root tests
*! in panels with cross-sectional dependency (Chang 2002, Journal of
*! Econometrics 110: 261-292)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step-to-equation map
*   _xch_build   adaptive demeaning / detrending (Sec. 5, eqs. 23-30): the
*                level at t and t-1 are both adjusted with the mean (or OLS
*                trend) of y_1, ..., y_t-1, so the instrument stays predictable
*   _xch_unit    augmented autoregression (8)/(10) estimated by IV with the
*                instruments (F(y_t-1), dy_t-1, ..., dy_t-p) (eqs. 9, 11);
*                IGF F(x) = x exp(-c_i |x|), c_i = K / (sqrt(T_i) s(dy_i))
*                (Sec. 6); Z_i = (alpha_i - 1)/s(alpha_i), eqs. (16)-(17);
*                confidence interval eq. (20)
*   _xch_ic      lag order p_i by BIC (Sec. 7) or AIC on the ADF regression
*   _xch_main    S_N = N^-1/2 sum Z_i (eq. 21), N(0,1) (Theorem 4.3);
*                CD test of the IV residuals (Pesaran 2004, unbalanced form)

program define xtptcoint_chengine
    version 14.0
    mata: `0'
end

mata:

// adjusted regression data of one unit for t = t0..T
//   yc = y_t - m_t-1(t), yl = y_t-1 - m_t-1(t-1), X = lagged differences
//   det 0: m = 0; det 1: m = mean(y_1..y_t-1); det 2: OLS trend through y_1..y_t-1
void _xch_build(real colvector y, real scalar det, real scalar p, real scalar t0,
                real colvector yc, real colvector yl, real matrix X)
{
    real scalar T, n, j, k, t, a, b, m, d
    real colvector dy, tt, sy, sty, st, stt
    T = rows(y)
    n = T - t0 + 1
    yc = J(n, 1, .)
    yl = J(n, 1, .)
    X = J(n, p, .)
    dy = J(T, 1, .)
    dy[|2 \ T|] = y[|2 \ T|] - y[|1 \ T - 1|]
    tt = (1::T)
    sy = runningsum(y)
    sty = runningsum(tt :* y)
    st = runningsum(tt)
    stt = runningsum(tt :* tt)
    for (j = 1; j <= n; j = j + 1) {
        t = t0 + j - 1
        a = 0
        b = 0
        m = t - 1
        if (det == 1) {
            a = sy[m] / m
        }
        if (det == 2) {
            d = m * stt[m] - st[m] * st[m]
            if (d > 0) {
                b = (m * sty[m] - st[m] * sy[m]) / d
                a = (sy[m] - b * st[m]) / m
            }
            else {
                a = sy[m] / m
            }
        }
        yc[j] = y[t] - a - b * t
        yl[j] = y[t - 1] - a - b * (t - 1)
        for (k = 1; k <= p; k = k + 1) {
            X[j, k] = dy[t - k] - b
        }
    }
}

// OLS ADF regression dy_t on (y_t-1, dy lags, deterministics), t = t0..T
// returns (t ratio of y_t-1, ssr, n, k)
real rowvector _xch_adf(real colvector y, real scalar det, real scalar p, real scalar t0)
{
    real scalar T, n, k, j, s2
    real colvector dy, Y, b, e
    real matrix R, XX
    T = rows(y)
    n = T - t0 + 1
    dy = J(T, 1, .)
    dy[|2 \ T|] = y[|2 \ T|] - y[|1 \ T - 1|]
    Y = dy[|t0 \ T|]
    R = y[|t0 - 1 \ T - 1|]
    for (j = 1; j <= p; j = j + 1) {
        R = R, dy[|t0 - j \ T - j|]
    }
    if (det >= 1) {
        R = R, J(n, 1, 1)
    }
    if (det == 2) {
        R = R, (t0::T)
    }
    k = cols(R)
    XX = invsym(cross(R, R))
    b = XX * cross(R, Y)
    e = Y - R * b
    s2 = cross(e, e) / (n - k)
    return((b[1] / sqrt(s2 * XX[1, 1]), cross(e, e), n, k))
}

// lag order by information criterion on the common sample (icn 1 = BIC, 2 = AIC)
real scalar _xch_ic(real colvector y, real scalar det, real scalar pmax, real scalar icn)
{
    real scalar p, best, pb, ic, t0
    real rowvector r
    t0 = pmax + 2
    best = .
    pb = 0
    for (p = 0; p <= pmax; p = p + 1) {
        r = _xch_adf(y, det, p, t0)
        if (icn == 2) {
            ic = ln(r[2] / r[3]) + 2 * r[4] / r[3]
        }
        else {
            ic = ln(r[2] / r[3]) + r[4] * ln(r[3]) / r[3]
        }
        if (ic < best) {
            best = ic
            pb = p
        }
    }
    return(pb)
}

// nonlinear IV estimation of one unit; returns
// (p, T_i, c_i, alpha, se, Z, p(Z), lo95, hi95, t_adf) and the residuals e, F
real rowvector _xch_unit(real colvector y, real scalar det, real scalar p,
                         real scalar K, real colvector e, real colvector Fv,
                         real colvector ylv)
{
    real scalar T, t0, n, s, c, s2, se, Z, adf
    real colvector yc, yl, dd, g
    real matrix X, Yr, W, M, V
    real rowvector ra
    T = rows(y)
    t0 = p + 2
    if (det == 2 & t0 < 3) {
        t0 = 3
    }
    _xch_build(y, det, p, t0, yc, yl, X)
    n = rows(yc)
    // scale of the IGF: s(dy_i) over the regression sample
    dd = y[|t0 \ T|] - y[|t0 - 1 \ T - 1|]
    if (det == 2) {
        dd = dd :- mean(dd)
    }
    s = sqrt(mean(dd :* dd))
    if (s <= 0) {
        return(J(1, 10, .))
    }
    c = K / (sqrt(n) * s)
    Fv = yl :* exp(-c :* abs(yl))
    ylv = yl
    Yr = yl, X
    W = Fv, X
    M = luinv(cross(W, Yr))
    if (hasmissing(M)) {
        return(J(1, 10, .))
    }
    g = M * cross(W, yc)
    e = yc - Yr * g
    s2 = cross(e, e) / n
    V = s2 * M * cross(W, W) * M'
    se = sqrt(V[1, 1])
    Z = (g[1] - 1) / se
    ra = _xch_adf(y, det, p, t0)
    adf = ra[1]
    return((p, n, c, g[1], se, Z, normal(Z), g[1] - invnormal(0.975) * se,
            g[1] + invnormal(0.975) * se, adf))
}

void _xch_main(string scalar vars, real scalar det, real scalar pfix,
               real scalar pmax, real scalar icn, real scalar K)
{
    real matrix D, info, U, R, L, Li
    real colvector y, tix, e, Fv, yl, ok
    real scalar N, i, Ti, pm, p, Tall, n, t0, j, cd, np, Tij, rho
    real rowvector r
    real colvector a, b, w
    st_numscalar("_xch_ok", 0)
    D = st_data(., vars)
    info = panelsetup(D[., 1], 1)
    N = rows(info)
    Tall = max(D[., 2])
    U = J(N, 10, .)
    R = J(Tall, N, .)
    L = J(0, 5, .)
    for (i = 1; i <= N; i = i + 1) {
        y = D[|info[i, 1], 3 \ info[i, 2], 3|]
        tix = D[|info[i, 1], 2 \ info[i, 2], 2|]
        Ti = rows(y)
        pm = pmax
        if (pm > floor((Ti - 12) / 2)) {
            pm = floor((Ti - 12) / 2)
        }
        if (pm < 0) {
            pm = 0
        }
        if (pfix >= 0) {
            p = pfix
        }
        else {
            p = _xch_ic(y, det, pm, icn)
        }
        r = _xch_unit(y, det, p, K, e, Fv, yl)
        if (hasmissing(r)) {
            st_numscalar("_xch_bad", i)
            return
        }
        U[i, .] = r
        n = r[2]
        t0 = Ti - n + 1
        R[tix[|t0 \ Ti|], i] = e
        Li = J(Ti, 5, .)
        Li[., 1] = J(Ti, 1, i)
        Li[., 2] = tix
        Li[., 3] = y
        Li[|t0, 4 \ Ti, 4|] = yl
        Li[|t0, 5 \ Ti, 5|] = Fv
        L = L \ Li
    }
    // CD test of the IV residuals on overlapping periods (Pesaran 2004)
    cd = 0
    np = 0
    for (i = 1; i < N; i = i + 1) {
        for (j = i + 1; j <= N; j = j + 1) {
            ok = (R[., i] :< .) :& (R[., j] :< .)
            Tij = sum(ok)
            if (Tij >= 3) {
                a = select(R[., i], ok)
                b = select(R[., j], ok)
                a = a :- mean(a)
                b = b :- mean(b)
                rho = cross(a, b) / sqrt(cross(a, a) * cross(b, b))
                cd = cd + sqrt(Tij) * rho
                np = np + 1
            }
        }
    }
    if (np > 0) {
        cd = sqrt(1 / np) * cd
    }
    else {
        cd = .
    }
    w = U[., 6]
    st_matrix("_xch_unit", U)
    st_matrix("_xch_stat", (sum(w) / sqrt(N), normal(sum(w) / sqrt(N)), mean(U[., 10]),
                            cd, 2 * normal(-abs(cd)), N))
    // long data for the graphs (skipped for very large panels)
    if (rows(L) > 11000) {
        L = J(1, 5, .)
    }
    st_matrix("_xch_L", L)
    st_numscalar("_xch_ok", 1)
}

end
