*! xtptcoint_ncengine 1.0.0  03dec2026
*! Mata engine of xtptcoint urt ..., method(ncips): nonlinear cross-sectionally
*! augmented panel unit-root test of Cerrato, de Peretti, Larsson and Sarantis
*! (2011), with the linear CADF/CIPS test of Pesaran (2007) for comparison
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step map (CDLS = Cerrato, de Peretti, Larsson and Sarantis, May 2011 version)
*   _xnc_prep    deterministics: raw data and no intercept (case 1); demeaned
*                data and intercept (case 2, CDLS footnotes 9-10); detrended
*                data and intercept (case 3, CDLS footnote 10)
*   _xnc_reg     NCADF regression, CDLS eq. (8) for p = 0 and its augmented form
*                (eq. 16 or the Pesaran-type form, see csa); t ratio on y^3_i,t-1
*                is t_i(N,T), CDLS eqs. (9)-(10). CADF: Pesaran (2007) eq. (54)
*   _xnc_lag     lag order by AIC or SIC on the common sample
*   _xnc_sim     null distribution under the design of CDLS Table 14:
*                y_it = y_i,t-1 + g_i f_t + e_it, g_i ~ U[0, 0.2],
*                e_it ~ N(0, s_i^2), s_i^2 ~ U[0.5, 1.5], 51 burn-in periods
*   NCIPS        mean of t_i (CDLS eq. 11); CIPS the same for CADF

program define xtptcoint_ncengine
    version 14.0
    mata: `0'
end

mata:

// ---------------------------------------------------------------- data
// columns: units; rows: time. case 1 raw, 2 demeaned, 3 detrended
real matrix _xnc_prep(real matrix Y0, real scalar cs)
{
    real matrix Y, X
    real scalar n
    n = rows(Y0)
    Y = Y0
    if (cs == 2) {
        Y = Y0 :- mean(Y0)
    }
    if (cs == 3) {
        X = J(n, 1, 1), (1::n)
        Y = Y0 - X * (invsym(cross(X, X)) * cross(X, Y0))
    }
    return(Y)
}

// lag j of a column vector over rows a..b of the original index
real colvector _xnc_lg(real colvector v, real scalar a, real scalar b, real scalar j)
{
    return(v[|a - j \ b - j|])
}

// design of unit i: rows t = a..n (a = pmax + 2); returns X with the tested
// regressor in column 1; lin = 1 for CADF, 0 for NCADF
real matrix _xnc_design(real matrix Y, real matrix D, real colvector yb,
                        real colvector y3b, real colvector dyb, real colvector dy3b,
                        real scalar i, real scalar p, real scalar a, real scalar cs,
                        real scalar csa, real scalar lin)
{
    real matrix X
    real colvector yl
    real scalar n, j

    n = rows(Y)
    yl = Y[|a - 1, i \ n - 1, i|]
    if (lin) {
        X = yl, yb[|a - 1 \ n - 1|]
        for (j = 0; j <= p; j = j + 1) {
            X = X, _xnc_lg(dyb, a, n, j)
        }
    }
    else {
        X = yl :^ 3, y3b[|a - 1 \ n - 1|]
        for (j = 0; j <= p; j = j + 1) {
            if (csa == 2) {
                X = X, _xnc_lg(dy3b, a, n, j)
            }
            else {
                X = X, _xnc_lg(dyb, a, n, j)
            }
        }
    }
    for (j = 1; j <= p; j = j + 1) {
        X = X, _xnc_lg(D[., i], a, n, j)
    }
    if (cs >= 2) {
        X = X, J(n - a + 1, 1, 1)
    }
    return(X)
}

// OLS t ratio on column 1; returns (b, t, ssr, k)
real rowvector _xnc_ols(real matrix X, real colvector y)
{
    real matrix XX
    real colvector b, e
    real scalar T, k, s2

    T = rows(X)
    k = cols(X)
    XX = invsym(cross(X, X))
    b = XX * cross(X, y)
    e = y - X * b
    s2 = cross(e, e) / (T - k)
    if (XX[1, 1] <= 0 | s2 <= 0) {
        return((b[1], ., cross(e, e), k))
    }
    return((b[1], b[1] / sqrt(s2 * XX[1, 1]), cross(e, e), k))
}

// cross-section averages; D[t, .] = Y[t, .] - Y[t-1, .] (row 1 missing)
void _xnc_csa(real matrix Y, real matrix D, real colvector yb, real colvector y3b,
              real colvector dyb, real colvector dy3b)
{
    real scalar n
    n = rows(Y)
    D = J(1, cols(Y), .) \ (Y[|2, 1 \ n, .|] - Y[|1, 1 \ n - 1, .|])
    yb = mean(Y')'
    y3b = mean((Y :^ 3)')'
    dyb = . \ (yb[|2 \ n|] - yb[|1 \ n - 1|])
    dy3b = . \ (y3b[|2 \ n|] - y3b[|1 \ n - 1|])
}

// fast p = 0 statistics for all units at once (Frisch-Waugh); used by the
// simulation. Returns 2 x N: NCADF and CADF t ratios
real matrix _xnc_fast(real matrix Y, real scalar cs, real scalar csa)
{
    real matrix D, W, Mx, My, Z
    real colvector yb, y3b, dyb, dy3b
    real rowvector num, den, yy, b, ssr, tn, tl
    real scalar n, a, T, k

    n = rows(Y)
    _xnc_csa(Y, D, yb, y3b, dyb, dy3b)
    a = 2
    T = n - 1
    My = D[|2, 1 \ n, .|]
    // NCADF
    if (csa == 2) {
        W = y3b[|1 \ n - 1|], dy3b[|2 \ n|]
    }
    else {
        W = y3b[|1 \ n - 1|], dyb[|2 \ n|]
    }
    if (cs >= 2) {
        W = W, J(T, 1, 1)
    }
    k = cols(W) + 1
    Z = invsym(cross(W, W))
    Mx = Y[|1, 1 \ n - 1, .|] :^ 3
    Mx = Mx - W * (Z * cross(W, Mx))
    num = colsum(Mx :* (My - W * (Z * cross(W, My))))
    den = colsum(Mx :* Mx)
    yy = colsum((My - W * (Z * cross(W, My))) :^ 2)
    b = num :/ den
    ssr = yy - (b :^ 2) :* den
    tn = b :/ sqrt((ssr / (T - k)) :/ den)
    // CADF
    W = yb[|1 \ n - 1|], dyb[|2 \ n|]
    if (cs >= 2) {
        W = W, J(T, 1, 1)
    }
    k = cols(W) + 1
    Z = invsym(cross(W, W))
    Mx = Y[|1, 1 \ n - 1, .|]
    Mx = Mx - W * (Z * cross(W, Mx))
    My = My - W * (Z * cross(W, My))
    num = colsum(Mx :* My)
    den = colsum(Mx :* Mx)
    yy = colsum(My :^ 2)
    b = num :/ den
    ssr = yy - (b :^ 2) :* den
    tl = b :/ sqrt((ssr / (T - k)) :/ den)
    return(tn \ tl)
}

// null distribution, CDLS Table 14 design; returns R x 2 panel means and
// (R*N) x 2 individual statistics
void _xnc_sim(real scalar N, real scalar n, real scalar cs, real scalar csa,
              real scalar R, real matrix P, real matrix I)
{
    real matrix E, Y, S
    real rowvector g, s
    real colvector f
    real scalar r, burn, m

    burn = 51
    P = J(R, 2, .)
    I = J(R * N, 2, .)
    m = 0
    for (r = 1; r <= R; r = r + 1) {
        g = runiform(1, N) * 0.2
        s = sqrt(0.5 :+ runiform(1, N))
        f = rnormal(n + burn, 1, 0, 1)
        E = (f * g) + rnormal(n + burn, N, 0, 1) :* s
        Y = J(n + burn, N, .)
        Y[1, .] = E[1, .]
        for (m = 2; m <= n + burn; m = m + 1) {
            Y[m, .] = Y[m - 1, .] + E[m, .]
        }
        Y = _xnc_prep(Y[|burn + 1, 1 \ n + burn, .|], cs)
        S = _xnc_fast(Y, cs, csa)
        P[r, .] = (mean(S[1, .]'), mean(S[2, .]'))
        I[|(r - 1) * N + 1, 1 \ r * N, 2|] = S'
    }
}

// lower-tail quantiles
real rowvector _xnc_q(real colvector x, real rowvector pr)
{
    real colvector s
    real rowvector q
    real scalar j, k, R

    s = sort(select(x, x :< .), 1)
    R = rows(s)
    q = J(1, cols(pr), .)
    for (j = 1; j <= cols(pr); j = j + 1) {
        k = ceil(pr[j] * R)
        if (k < 1) k = 1
        if (k > R) k = R
        q[j] = s[k]
    }
    return(q)
}

// paper tables (case 2): rows N in (10 15 20 30 50 70 100 200), within each
// N rows T in (10 15 20 30 50 70 100 200); columns 1%, 2.5%, 5%, 10%
real matrix _xnc_tab13()
{
    real matrix A
    A = J(64, 4, .)
    A[1, .] = (-5.18, -4.17, -3.50, -2.87)
    A[2, .] = (-4.19, -3.60, -3.16, -2.69)
    A[3, .] = (-3.93, -3.44, -3.07, -2.67)
    A[4, .] = (-3.79, -3.38, -3.05, -2.70)
    A[5, .] = (-3.81, -3.41, -3.11, -2.78)
    A[6, .] = (-3.67, -3.39, -3.12, -2.80)
    A[7, .] = (-3.71, -3.39, -3.12, -2.80)
    A[8, .] = (-3.73, -3.40, -3.12, -2.82)
    A[9, .] = (-5.35, -4.22, -3.52, -2.92)
    A[10, .] = (-4.21, -3.64, -3.15, -2.67)
    A[11, .] = (-3.96, -3.42, -3.06, -2.68)
    A[12, .] = (-3.81, -3.36, -3.06, -2.69)
    A[13, .] = (-3.69, -3.32, -3.06, -2.75)
    A[14, .] = (-3.75, -3.41, -3.11, -2.78)
    A[15, .] = (-3.70, -3.38, -3.13, -2.76)
    A[16, .] = (-3.67, -3.37, -3.09, -2.78)
    A[17, .] = (-5.05, -4.20, -3.47, -2.89)
    A[18, .] = (-4.27, -3.63, -3.13, -2.73)
    A[19, .] = (-3.94, -3.39, -3.04, -2.67)
    A[20, .] = (-3.71, -3.39, -3.09, -2.74)
    A[21, .] = (-3.70, -3.28, -3.04, -2.73)
    A[22, .] = (-3.66, -3.35, -3.07, -2.75)
    A[23, .] = (-3.74, -3.38, -3.09, -2.80)
    A[24, .] = (-3.77, -3.40, -3.14, -2.84)
    A[25, .] = (-5.62, -4.37, -3.55, -2.95)
    A[26, .] = (-4.22, -3.62, -3.14, -2.68)
    A[27, .] = (-3.87, -3.42, -3.09, -2.70)
    A[28, .] = (-3.86, -3.42, -3.14, -2.73)
    A[29, .] = (-3.69, -3.37, -3.06, -2.75)
    A[30, .] = (-3.71, -3.32, -3.07, -2.75)
    A[31, .] = (-3.77, -3.32, -3.10, -2.79)
    A[32, .] = (-3.68, -3.37, -3.11, -2.84)
    A[33, .] = (-5.16, -4.17, -3.52, -2.91)
    A[34, .] = (-4.21, -3.57, -3.15, -2.68)
    A[35, .] = (-4.10, -3.47, -3.11, -2.69)
    A[36, .] = (-3.75, -3.33, -3.00, -2.69)
    A[37, .] = (-3.68, -3.35, -3.04, -2.76)
    A[38, .] = (-3.70, -3.36, -3.07, -2.75)
    A[39, .] = (-3.59, -3.31, -3.09, -2.79)
    A[40, .] = (-3.72, -3.36, -3.10, -2.81)
    A[41, .] = (-5.17, -4.23, -3.52, -2.92)
    A[42, .] = (-4.32, -3.64, -3.22, -2.74)
    A[43, .] = (-3.97, -3.47, -3.10, -2.65)
    A[44, .] = (-3.79, -3.41, -3.06, -2.71)
    A[45, .] = (-3.73, -3.41, -3.11, -2.76)
    A[46, .] = (-3.68, -3.37, -3.05, -2.76)
    A[47, .] = (-3.71, -3.40, -3.10, -2.81)
    A[48, .] = (-3.62, -3.34, -3.11, -2.83)
    A[49, .] = (-4.89, -3.99, -3.39, -2.81)
    A[50, .] = (-4.04, -3.53, -3.16, -2.75)
    A[51, .] = (-3.91, -3.45, -3.05, -2.66)
    A[52, .] = (-3.76, -3.36, -3.06, -2.70)
    A[53, .] = (-3.63, -3.33, -3.04, -2.75)
    A[54, .] = (-3.64, -3.31, -3.01, -2.74)
    A[55, .] = (-3.74, -3.35, -3.10, -2.79)
    A[56, .] = (-3.69, -3.40, -3.11, -2.82)
    A[57, .] = (-5.21, -4.17, -3.42, -2.84)
    A[58, .] = (-4.30, -3.67, -3.21, -2.78)
    A[59, .] = (-3.91, -3.44, -3.11, -2.70)
    A[60, .] = (-3.69, -3.34, -3.04, -2.73)
    A[61, .] = (-3.77, -3.40, -3.10, -2.77)
    A[62, .] = (-3.66, -3.28, -3.08, -2.75)
    A[63, .] = (-3.70, -3.38, -3.11, -2.79)
    A[64, .] = (-3.64, -3.38, -3.14, -2.81)
    return(A)
}

real matrix _xnc_tab14()
{
    real matrix A
    A = J(64, 4, .)
    A[1, .] = (-2.53, -2.34, -2.17, -1.98)
    A[2, .] = (-2.34, -2.19, -2.08, -1.94)
    A[3, .] = (-2.32, -2.20, -2.09, -1.97)
    A[4, .] = (-2.31, -2.20, -2.12, -2.01)
    A[5, .] = (-2.36, -2.26, -2.16, -2.05)
    A[6, .] = (-2.39, -2.27, -2.19, -2.10)
    A[7, .] = (-2.42, -2.31, -2.22, -2.11)
    A[8, .] = (-2.50, -2.40, -2.33, -2.25)
    A[9, .] = (-2.34, -2.18, -2.04, -1.90)
    A[10, .] = (-2.19, -2.08, -1.98, -1.88)
    A[11, .] = (-2.17, -2.09, -2.00, -1.90)
    A[12, .] = (-2.20, -2.11, -2.03, -1.95)
    A[13, .] = (-2.24, -2.16, -2.08, -2.00)
    A[14, .] = (-2.26, -2.19, -2.13, -2.04)
    A[15, .] = (-2.30, -2.22, -2.14, -2.06)
    A[16, .] = (-2.33, -2.25, -2.18, -2.09)
    A[17, .] = (-2.22, -2.09, -1.97, -1.84)
    A[18, .] = (-2.10, -2.00, -1.93, -1.84)
    A[19, .] = (-2.11, -2.03, -1.95, -1.86)
    A[20, .] = (-2.14, -2.07, -2.00, -1.92)
    A[21, .] = (-2.18, -2.11, -2.05, -1.98)
    A[22, .] = (-2.20, -2.13, -2.08, -2.00)
    A[23, .] = (-2.24, -2.16, -2.11, -2.03)
    A[24, .] = (-2.26, -2.19, -2.13, -2.06)
    A[25, .] = (-2.13, -2.00, -1.90, -1.80)
    A[26, .] = (-2.02, -1.94, -1.87, -1.79)
    A[27, .] = (-2.02, -1.95, -1.90, -1.83)
    A[28, .] = (-2.07, -2.00, -1.95, -1.88)
    A[29, .] = (-2.11, -2.05, -2.00, -1.94)
    A[30, .] = (-2.15, -2.09, -2.03, -1.97)
    A[31, .] = (-2.18, -2.11, -2.06, -2.00)
    A[32, .] = (-2.20, -2.14, -2.09, -2.02)
    A[33, .] = (-2.01, -1.91, -1.83, -1.75)
    A[34, .] = (-1.95, -1.88, -1.82, -1.75)
    A[35, .] = (-1.96, -1.90, -1.85, -1.79)
    A[36, .] = (-2.00, -1.95, -1.90, -1.84)
    A[37, .] = (-2.05, -2.00, -1.96, -1.91)
    A[38, .] = (-2.08, -2.03, -1.99, -1.94)
    A[39, .] = (-2.10, -2.05, -2.01, -1.96)
    A[40, .] = (-2.14, -2.09, -2.04, -1.99)
    A[41, .] = (-1.95, -1.88, -1.80, -1.72)
    A[42, .] = (-1.91, -1.84, -1.80, -1.73)
    A[43, .] = (-1.92, -1.87, -1.83, -1.77)
    A[44, .] = (-1.96, -1.91, -1.87, -1.83)
    A[45, .] = (-2.02, -1.98, -1.94, -1.89)
    A[46, .] = (-2.05, -2.00, -1.97, -1.92)
    A[47, .] = (-2.07, -2.03, -1.99, -1.95)
    A[48, .] = (-2.11, -2.06, -2.02, -1.98)
    A[49, .] = (-1.92, -1.85, -1.78, -1.70)
    A[50, .] = (-1.87, -1.82, -1.77, -1.72)
    A[51, .] = (-1.89, -1.84, -1.81, -1.76)
    A[52, .] = (-1.94, -1.89, -1.86, -1.81)
    A[53, .] = (-1.99, -1.95, -1.92, -1.88)
    A[54, .] = (-2.02, -1.99, -1.95, -1.91)
    A[55, .] = (-2.05, -2.01, -1.97, -1.93)
    A[56, .] = (-2.08, -2.04, -2.01, -1.97)
    A[57, .] = (-1.87, -1.80, -1.75, -1.68)
    A[58, .] = (-1.82, -1.78, -1.74, -1.69)
    A[59, .] = (-1.86, -1.81, -1.78, -1.73)
    A[60, .] = (-1.90, -1.87, -1.84, -1.80)
    A[61, .] = (-1.96, -1.93, -1.90, -1.86)
    A[62, .] = (-2.00, -1.96, -1.93, -1.89)
    A[63, .] = (-2.01, -1.98, -1.96, -1.92)
    A[64, .] = (-2.05, -2.01, -1.99, -1.95)
    return(A)
}

// row of a paper table for (N, T), or empty when the cell is not tabulated
real rowvector _xnc_cell(real matrix Tb, real scalar N, real scalar T)
{
    real rowvector gN
    real scalar a, b, j
    gN = (10, 15, 20, 30, 50, 70, 100, 200)
    a = 0
    b = 0
    for (j = 1; j <= 8; j = j + 1) {
        if (gN[j] == N) a = j
        if (gN[j] == T) b = j
    }
    if (a == 0 | b == 0) {
        return(J(1, 4, .))
    }
    return(Tb[(a - 1) * 8 + b, .])
}

// ---------------------------------------------------------------- main
void _xnc_main(string scalar yv, string scalar tv, real scalar n,
               real scalar cs, real scalar pfix, real scalar pmax, real scalar icn,
               real scalar csa, real scalar R)
{
    real matrix Y0, Y, D, X, U, P, I, Q, C
    real colvector yb, y3b, dyb, dy3b, y, pv
    real rowvector o, best, pr
    real scalar N, a, i, p, pp, T, crit, cbest, ncips, cips, k

    Y0 = st_data(., yv, tv)
    N = rows(Y0) / n
    Y0 = colshape(Y0', n)'
    Y = _xnc_prep(Y0, cs)
    _xnc_csa(Y, D, yb, y3b, dyb, dy3b)
    a = pmax + 2
    T = n - a + 1
    y = .
    U = J(N, 7, .)
    for (i = 1; i <= N; i = i + 1) {
        y = D[|a, i \ n, i|]
        p = pfix
        if (pfix < 0) {
            cbest = .
            p = 0
            for (pp = 0; pp <= pmax; pp = pp + 1) {
                X = _xnc_design(Y, D, yb, y3b, dyb, dy3b, i, pp, a, cs, csa, 0)
                o = _xnc_ols(X, y)
                k = o[4]
                crit = ln(o[3] / T) + 2 * k / T
                if (icn == 1) crit = ln(o[3] / T) + k * ln(T) / T
                if (crit < cbest) {
                    cbest = crit
                    p = pp
                }
            }
        }
        X = _xnc_design(Y, D, yb, y3b, dyb, dy3b, i, p, a, cs, csa, 0)
        o = _xnc_ols(X, y)
        U[i, 1] = p
        U[i, 2] = o[2]
        U[i, 4] = o[1]
        X = _xnc_design(Y, D, yb, y3b, dyb, dy3b, i, p, a, cs, csa, 1)
        o = _xnc_ols(X, y)
        U[i, 3] = o[2]
        U[i, 5] = o[1]
    }
    ncips = mean(U[., 2])
    cips = mean(U[., 3])

    // null distribution (CDLS Table 14 design) at the sample's (N, T)
    pr = (0.01, 0.025, 0.05, 0.10)
    Q = J(4, 4, .)
    pv = J(2, 1, .)
    if (R > 0) {
        _xnc_sim(N, n, cs, csa, R, P, I)
        Q[1, .] = _xnc_q(I[., 1], pr)
        Q[2, .] = _xnc_q(P[., 1], pr)
        Q[3, .] = _xnc_q(I[., 2], pr)
        Q[4, .] = _xnc_q(P[., 2], pr)
        pv[1] = mean(P[., 1] :<= ncips)
        pv[2] = mean(P[., 2] :<= cips)
        for (i = 1; i <= N; i = i + 1) {
            U[i, 6] = mean(I[., 1] :<= U[i, 2])
            U[i, 7] = mean(I[., 2] :<= U[i, 3])
        }
        st_matrix("_xnc_simP", P)
    }
    // paper tables (case 2 only)
    C = J(2, 4, .)
    if (cs == 2) {
        C[1, .] = _xnc_cell(_xnc_tab13(), N, n)
        C[2, .] = _xnc_cell(_xnc_tab14(), N, n)
    }
    st_matrix("_xnc_unit", U)
    st_matrix("_xnc_stat", (ncips, cips, T, N, n, a))
    st_matrix("_xnc_pv", pv')
    st_matrix("_xnc_cv", Q)
    st_matrix("_xnc_paper", C)
    st_matrix("_xnc_csa", ((1::n), yb, y3b))
}

// replication of CDLS Tables 13-14 (individual and panel critical values)
void _xnc_cvtab(real scalar N, real scalar n, real scalar cs, real scalar csa,
                real scalar R)
{
    real matrix P, I
    real rowvector pr
    pr = (0.01, 0.025, 0.05, 0.10)
    _xnc_sim(N, n, cs, csa, R, P, I)
    st_matrix("_xnc_cvtab", (_xnc_q(I[., 1], pr) \ _xnc_q(P[., 1], pr) \
        _xnc_q(I[., 2], pr) \ _xnc_q(P[., 2], pr)))
}

end
