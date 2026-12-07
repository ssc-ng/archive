*! xtptcoint_shengine 1.0.0  03dec2026
*! Mata engine of xtptcoint urt, method(rtar): robust unit-root tests for a
*! panel momentum-TAR model under cross-section dependence (Shin 2011, The
*! Korean Journal of Applied Statistics 24: 11-23)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step-to-equation map
*   _xsh_rmean   recursive mean / recursive trend adjustment mu_i,t-1
*                (Shin and So 2001; Shin 2011 Sec. 2)
*   _xsh_rot     Sigma_u = T^-1 sum z_t z_t'; rotation z*_t = Gamma z_t with
*                Gamma Sigma_u Gamma' = I (Cholesky, or symmetric root)
*   _xsh_h       Huber discounting h_l(x): -1, x/l, 1 (l = 0: sign)
*   _xsh_main    instruments h_kit = h_m((y_i,t-1 - mu)/sigma_i) I_kit,
*                I_1it = I(z_i,t-1 > 0), z*H = h_l(z*); tau_ki, eq. after
*                (2.2); W, W-, W-bar-, tau-bar, P and their limits
*                (Theorem 2.1)

program define xtptcoint_shengine
    version 14.0
    mata: `0'
end

mata:

// Huber discounting function of Shin (2011): h_c(x) = -1, x/c, 1; c = 0 gives sign(x)
real matrix _xsh_h(real matrix x, real scalar c)
{
    real matrix r
    if (c <= 0) {
        return(sign(x))
    }
    r = x :/ c
    r = (r :* (abs(r) :< 1)) + (r :>= 1) - (r :<= -1)
    return(r)
}

// recursive adjustment: mu_t = mean (or OLS trend fit at s = t) of y_1..y_t
real colvector _xsh_rmean(real colvector y, real scalar tr)
{
    real colvector n, s1, sy, sty, mu, tt, st, stt
    real scalar T, j, d
    T = rows(y)
    tt = (1::T)
    n = tt
    sy = runningsum(y)
    mu = sy :/ n
    if (tr) {
        st = runningsum(tt)
        stt = runningsum(tt :* tt)
        sty = runningsum(tt :* y)
        for (j = 2; j <= T; j = j + 1) {
            d = n[j] * stt[j] - st[j] * st[j]
            if (d > 0) {
                // fitted value at s = j of the regression of y_1..y_j on (1, s)
                mu[j] = ((stt[j] * sy[j] - st[j] * sty[j]) + j * (n[j] * sty[j] - st[j] * sy[j])) / d
            }
        }
    }
    return(mu)
}

// P(X > x) for the chi-bar-square mixture sum_l C(L,l) 2^-L chi2(l), chi2(0) = 0
real scalar _xsh_chibar(real scalar L, real scalar x)
{
    real scalar l, p
    if (x >= .) {
        return(.)
    }
    if (x <= 0) {
        return(1 - 0.5^L)
    }
    p = 0
    for (l = 1; l <= L; l = l + 1) {
        p = p + comb(L, l) * (0.5^L) * chi2tail(l, x)
    }
    return(p)
}

// upper-a critical value of the chi-bar-square mixture with L components (bisection)
real scalar _xsh_chibarcv(real scalar L, real scalar a)
{
    real scalar lo, up, md, k
    lo = 0
    up = 10 * L + 50
    for (k = 1; k <= 80; k = k + 1) {
        md = (lo + up) / 2
        if (_xsh_chibar(L, md) > a) {
            lo = md
        }
        else {
            up = md
        }
    }
    return((lo + up) / 2)
}

void _xsh_main(string scalar yv, real scalar T, real scalar tr, real scalar ell,
               real scalar m, real scalar rot)
{
    real matrix Y, Z, Mu, D, Sig, C, G, Zs, ZH, I1, H1, H2, V, U, Ex
    real rowvector sg, Lv
    real colvector tauv, pv
    real scalar n, Te, i, a, s2, W, Wm, Wb, tb, P, k, sm, q1, rbar
    real matrix R
    st_numscalar("_xsh_ok", 0)
    Y = st_data(., yv)
    n = rows(Y) / T
    Y = colshape(Y, T)'
    // estimation periods t = 3..T: z_t, indicator from z_t-1, level y_t-1
    a = 3
    Te = T - a + 1
    Z = Y[|a, 1 \ T, n|] - Y[|a - 1, 1 \ T - 1, n|]
    D = Y[|a - 1, 1 \ T - 1, n|] - Y[|a - 2, 1 \ T - 2, n|]
    I1 = (D :> 0)
    // recursive mean adjustment of y_t-1
    Mu = J(T, n, .)
    for (i = 1; i <= n; i = i + 1) {
        Mu[., i] = _xsh_rmean(Y[., i], tr)
    }
    Ex = Y[|a - 1, 1 \ T - 1, n|] - Mu[|a - 1, 1 \ T - 1, n|]
    // Sigma_u under H0 (model with a trend: the drift is removed first)
    if (tr) {
        Z = Z :- mean(Z)
    }
    Sig = cross(Z, Z) / Te
    sg = sqrt(diagonal(Sig))'
    if (rot == 2) {
        symeigensystem(Sig, V, Lv)
        if (min(Lv) <= 0) {
            return
        }
        G = V * diag(1 :/ sqrt(Lv)) * V'
    }
    else {
        C = cholesky(Sig)
        if (hasmissing(C)) {
            return
        }
        G = luinv(C)
    }
    // z*_t = G z_t (rows are periods): Zs = Z G'
    Zs = Z * G'
    ZH = _xsh_h(Zs, ell)
    s2 = sum(ZH :* ZH) / (n * Te)
    // instruments
    H1 = _xsh_h(Ex :/ sg, m) :* I1
    H2 = _xsh_h(Ex :/ sg, m) :* (1 :- I1)
    U = J(n, 10, .)
    for (i = 1; i <= n; i = i + 1) {
        sm = cross(H1[., i], H1[., i])
        if (sm > 0) {
            U[i, 1] = cross(H1[., i], ZH[., i]) / (sqrt(s2) * sqrt(sm))
        }
        sm = cross(H2[., i], H2[., i])
        if (sm > 0) {
            U[i, 2] = cross(H2[., i], ZH[., i]) / (sqrt(s2) * sqrt(sm))
        }
    }
    if (hasmissing(U[., 1..2])) {
        return
    }
    // unit columns: tau1 tau2 p1 p2 W_i p(W_i) W-_i p(W-_i) share_up n_up
    U[., 3] = normal(U[., 1])
    U[., 4] = normal(U[., 2])
    U[., 5] = U[., 1] :* U[., 1] + U[., 2] :* U[., 2]
    U[., 7] = (U[., 1] :* (U[., 1] :< 0)) :^ 2 + (U[., 2] :* (U[., 2] :< 0)) :^ 2
    for (i = 1; i <= n; i = i + 1) {
        U[i, 6] = chi2tail(2, U[i, 5])
        U[i, 8] = _xsh_chibar(2, U[i, 7])
    }
    U[., 9] = colsum(I1)' :/ Te
    U[., 10] = colsum(I1)'
    // panel statistics (Theorem 2.1)
    tauv = U[., 1] \ U[., 2]
    W = sum(tauv :* tauv)
    Wm = sum((tauv :* (tauv :< 0)) :^ 2)
    Wb = 0
    for (k = 1; k <= 2; k = k + 1) {
        q1 = sum(U[., k]) / sqrt(n)
        if (q1 < 0) {
            Wb = Wb + q1 * q1
        }
    }
    tb = sum(tauv) / sqrt(2 * n)
    pv = normal(tauv)
    P = -2 * sum(ln(pv))
    st_matrix("_xsh_unit", U)
    // stat rows: value, p-value, df / L
    st_matrix("_xsh_stat", (W, chi2tail(2 * n, W), 2 * n \
        Wm, _xsh_chibar(2 * n, Wm), 2 * n \
        Wb, _xsh_chibar(2, Wb), 2 \
        tb, normal(tb), . \
        P, chi2tail(4 * n, P), 4 * n))
    // average pairwise correlation of the differences (Shin Sec. 4: 0.626)
    R = correlation(Z)
    rbar = (sum(R) - n) / (n * (n - 1))
    st_matrix("_xsh_info", (Te, s2, sum(abs(Zs) :>= ell) / (n * Te), mean(U[., 9]), rbar))
    st_matrix("_xsh_Y", Y)
    st_matrix("_xsh_zs", Zs)
    st_numscalar("_xsh_ok", 1)
}

end
