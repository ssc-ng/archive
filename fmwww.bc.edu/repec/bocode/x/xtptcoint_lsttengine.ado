*! xtptcoint_lsttengine 1.0.0  03dec2026
*! Mata engine of xtptcoint urt ..., method(lstt) and method(lsttestar):
*! panel unit-root tests against stationarity around a logistic smooth
*! transition trend, with an ADF second step (Omay, Hasanov and Shin 2018)
*! or an ESTAR (KSS) second step (Omay and Ucar 2023)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step map (OHS = Omay, Hasanov and Shin 2018; OU = Omay and Ucar 2023)
*   _xls_grid / _xls_nls  step 1: NLS of y_it on the trend of Model A, B or C
*                (OHS eqs. 3a-3c, 4; OU eqs. 4-7): concentrated least squares
*                over a grid of (gamma, tau), then Nelder-Mead from the best
*                grid point; residuals x_it (OHS eqs. 5a-5c; OU eqs. 8-10)
*   _xls_step2   step 2: t ratio on x_i,t-1 (ADF, OHS eqs. 6-7, 9) or on
*                x_i,t-1^3 (KSS, OU eqs. 13-14), intercept (M_T) and p_i lags;
*                CCE form adds the cross-section averages (OHS eq. 16; OU eq. 25)
*   t-bar        mean of the t_i (OHS eqs. 8a-8c; OU eqs. 15, 26)
*   _xls_boot    sieve bootstrap (OHS App. 1; OU steps i-iv), each replicate
*                re-estimates the trend by NLS before step 2
*   _xls_sim     null distribution at the sample's N and T: y_it = y_i,t-1 +
*                e_it, e ~ N(0, 1), 50 start-up periods (OHS Table 1 design)

program define xtptcoint_lsttengine
    version 14.0
    mata: `0'
end

mata:

// ---------------------------------------------------------------- trend
// transition functions for paired (g[k], tau[k]); exponent clipped
real matrix _xls_Sgrid(real scalar T, real rowvector g, real rowvector tau)
{
    real matrix Z
    Z = -(J(T, 1, g) :* ((1::T) * J(1, cols(g), 1) - J(T, 1, tau * T)))
    Z = (Z :> 700) :* 700 + (Z :<= 700) :* Z
    return(1 :/ (1 :+ exp(Z)))
}

// fixed regressors partialled out: 1 (Model A) or (1, t/T) (Models B, C)
real matrix _xls_P(real scalar T, real scalar model)
{
    if (model == 1) {
        return(J(T, 1, 1))
    }
    return((J(T, 1, 1), (1::T) / T))
}

// concentrated SSR for every column of S
real rowvector _xls_gridssr(real colvector y, real scalar model, real matrix S)
{
    real matrix P, Q, MS, TS, MT
    real colvector My
    real rowvector a, b, c, u, v, dt, ssr
    real scalar T, yy

    T = rows(y)
    P = _xls_P(T, model)
    Q = invsym(cross(P, P))
    My = y - P * (Q * cross(P, y))
    MS = S - P * (Q * cross(P, S))
    yy = cross(My, My)
    a = colsum(MS :^ 2)
    u = My' * MS
    if (model <= 2) {
        ssr = yy :- (u :^ 2) :/ a
        ssr = ssr :/ (a :> 1e-10 * T) 
        return(ssr)
    }
    TS = S :* ((1::T) / T)
    MT = TS - P * (Q * cross(P, TS))
    b = colsum(MS :* MT)
    c = colsum(MT :^ 2)
    v = My' * MT
    dt = a :* c - b :^ 2
    ssr = yy :- (c :* (u :^ 2) - 2 * b :* u :* v + a :* (v :^ 2)) :/ dt
    ssr = ssr :/ (dt :> 1e-8 * a :* c)
    return(ssr)
}

// design of the trend regression at one (g, tau)
real matrix _xls_X(real scalar T, real scalar model, real scalar g, real scalar tau)
{
    real colvector S
    S = _xls_Sgrid(T, g, tau)
    if (model == 1) {
        return((J(T, 1, 1), S))
    }
    if (model == 2) {
        return((J(T, 1, 1), (1::T) / T, S))
    }
    return((J(T, 1, 1), (1::T) / T, S, S :* ((1::T) / T)))
}

real scalar _xls_ssr1(real colvector y, real scalar model, real scalar g, real scalar tau)
{
    real matrix X
    real colvector e
    X = _xls_X(rows(y), model, g, tau)
    e = y - X * (invsym(cross(X, X)) * cross(X, y))
    return(cross(e, e))
}

// Nelder-Mead evaluator on p = (ln g, tau)
void _xls_nmev(real scalar todo, real rowvector p, real colvector y, real scalar model,
               real scalar big, val, grad, hess)
{
    real scalar s
    if (p[2] < 0.01 | p[2] > 0.99 | p[1] > 6 | p[1] < -12) {
        val = -big
        return
    }
    s = _xls_ssr1(y, model, exp(p[1]), p[2])
    if (s >= .) s = big
    val = -s
}

// NLS: returns (g, tau, ssr); mode 1 grid only, 2 grid + Nelder-Mead
real rowvector _xls_nls(real colvector y, real scalar model, real matrix S,
                        real rowvector gg, real rowvector tt, real scalar mode)
{
    real rowvector ssr, p, w
    real scalar T, k, s0, s1, big, rc
    transmorphic O

    T = rows(y)
    ssr = _xls_gridssr(y, model, S)
    k = .
    w = .
    minindex(ssr, 1, k, w)
    k = k[1]
    s0 = ssr[k]
    if (s0 >= .) {
        return((., ., .))
    }
    p = (ln(gg[k]), tt[k])
    if (mode == 2) {
        big = 10 * cross(y :- mean(y), y :- mean(y)) + 1
        O = optimize_init()
        optimize_init_evaluator(O, &_xls_nmev())
        optimize_init_evaluatortype(O, "d0")
        optimize_init_technique(O, "nm")
        optimize_init_nmsimplexdeltas(O, (0.5, 0.05))
        optimize_init_argument(O, 1, y)
        optimize_init_argument(O, 2, model)
        optimize_init_argument(O, 3, big)
        optimize_init_params(O, p)
        optimize_init_conv_maxiter(O, 300)
        optimize_init_conv_ptol(O, 1e-6)
        optimize_init_conv_vtol(O, 1e-10)
        optimize_init_tracelevel(O, "none")
        optimize_init_verbose(O, 0)
        optimize_init_conv_warning(O, "off")
        rc = _optimize(O)
        if (rc == 0) {
            s1 = -optimize_result_value(O)
            if (s1 < s0) {
                p = optimize_result_params(O)
                s0 = s1
            }
        }
    }
    return((exp(p[1]), p[2], s0))
}

// residuals and coefficients at (g, tau)
void _xls_fit(real colvector y, real scalar model, real scalar g, real scalar tau,
              real colvector x, real colvector b, real colvector S)
{
    real matrix X
    X = _xls_X(rows(y), model, g, tau)
    b = invsym(cross(X, X)) * cross(X, y)
    x = y - X * b
    S = _xls_Sgrid(rows(y), g, tau)
}

// grid of (g, tau) pairs
void _xls_gridpts(real scalar T, real rowvector gg, real rowvector tt)
{
    real rowvector g1, t1
    real scalar i, j, k
    g1 = exp(ln(1 / T) :+ (0..19) * (ln(10 * T) / 19))
    t1 = 0.02 :+ (0..24) * 0.04
    gg = J(1, 20 * 25, .)
    tt = J(1, 20 * 25, .)
    k = 0
    for (i = 1; i <= 20; i = i + 1) {
        for (j = 1; j <= 25; j = j + 1) {
            k = k + 1
            gg[k] = g1[i]
            tt[k] = t1[j]
        }
    }
}

// detrend all columns; returns residual matrix, parameters in Par (N x 6+)
real matrix _xls_detrend(real matrix Y, real scalar model, real scalar mode,
                         real matrix Par, real matrix Fit, real matrix SS)
{
    real matrix X, S
    real rowvector gg, tt, r
    real colvector x, b, s
    real scalar n, N, i, k

    n = rows(Y)
    N = cols(Y)
    _xls_gridpts(n, gg, tt)
    S = _xls_Sgrid(n, gg, tt)
    X = J(n, N, .)
    Fit = J(n, N, .)
    SS = J(n, N, .)
    k = 2 + (model >= 2) + (model == 3)
    Par = J(N, 3 + 4, .)
    for (i = 1; i <= N; i = i + 1) {
        r = _xls_nls(Y[., i], model, S, gg, tt, mode)
        if (r[1] >= .) {
            continue
        }
        _xls_fit(Y[., i], model, r[1], r[2], x, b, s)
        X[., i] = x
        Fit[., i] = Y[., i] - x
        SS[., i] = s
        Par[i, 1..3] = r
        Par[i, 4..(3 + k)] = b'
    }
    return(X)
}

// ---------------------------------------------------------------- step 2
// regression of unit i on rows a..n; stat 1 ADF, 2 KSS; cce 0/1.
// returns (t, ssr, k, b_rho)
real rowvector _xls_reg(real matrix X, real matrix D, real colvector xb, real colvector x3b,
                        real colvector dxb, real scalar i, real scalar p, real scalar a,
                        real scalar stat, real scalar cce, real colvector phi)
{
    real matrix Z, ZZ
    real colvector y, xl, bb, e
    real scalar n, j, T, s2

    n = rows(X)
    T = n - a + 1
    y = D[|a, i \ n, i|]
    xl = X[|a - 1, i \ n - 1, i|]
    if (stat == 2) xl = xl :^ 3
    Z = xl
    for (j = 1; j <= p; j = j + 1) {
        Z = Z, D[|a - j, i \ n - j, i|]
    }
    if (cce) {
        if (stat == 2) {
            Z = Z, x3b[|a - 1 \ n - 1|]
        }
        else {
            Z = Z, xb[|a - 1 \ n - 1|]
        }
        for (j = 0; j <= p; j = j + 1) {
            Z = Z, dxb[|a - j \ n - j|]
        }
    }
    Z = Z, J(T, 1, 1)
    ZZ = invsym(cross(Z, Z))
    bb = ZZ * cross(Z, y)
    e = y - Z * bb
    s2 = cross(e, e) / (T - cols(Z))
    phi = J(p, 1, 0)
    if (p > 0) phi = bb[|2 \ p + 1|]
    if (ZZ[1, 1] <= 0 | s2 <= 0) {
        return((., cross(e, e), cols(Z), bb[1]))
    }
    return((bb[1] / sqrt(s2 * ZZ[1, 1]), cross(e, e), cols(Z), bb[1]))
}

void _xls_avg(real matrix X, real matrix D, real colvector xb, real colvector x3b,
              real colvector dxb)
{
    real scalar n
    n = rows(X)
    D = J(1, cols(X), .) \ (X[|2, 1 \ n, .|] - X[|1, 1 \ n - 1, .|])
    xb = mean(X')'
    x3b = mean((X :^ 3)')'
    dxb = . \ (xb[|2 \ n|] - xb[|1 \ n - 1|])
}

// t_i (and CCE t_i) for given lags; returns N x 2
real matrix _xls_tstats(real matrix X, real colvector pv, real scalar a, real scalar stat,
                        real scalar docce)
{
    real matrix D, R
    real colvector xb, x3b, dxb, phi
    real rowvector o
    real scalar i, N

    N = cols(X)
    _xls_avg(X, D, xb, x3b, dxb)
    R = J(N, 2, .)
    for (i = 1; i <= N; i = i + 1) {
        o = _xls_reg(X, D, xb, x3b, dxb, i, pv[i], a, stat, 0, phi)
        R[i, 1] = o[1]
        if (docce) {
            o = _xls_reg(X, D, xb, x3b, dxb, i, pv[i], a, stat, 1, phi)
            R[i, 2] = o[1]
        }
    }
    return(R)
}

// lag choice by IC on the common sample (non-CCE regression)
real colvector _xls_lags(real matrix X, real scalar a, real scalar stat, real scalar pfix,
                         real scalar pmax, real scalar icn)
{
    real matrix D
    real colvector xb, x3b, dxb, pv, phi
    real rowvector o
    real scalar i, pp, T, crit, cb, N

    N = cols(X)
    pv = J(N, 1, pfix)
    if (pfix >= 0) {
        return(pv)
    }
    _xls_avg(X, D, xb, x3b, dxb)
    T = rows(X) - a + 1
    for (i = 1; i <= N; i = i + 1) {
        cb = .
        pv[i] = 0
        for (pp = 0; pp <= pmax; pp = pp + 1) {
            o = _xls_reg(X, D, xb, x3b, dxb, i, pp, a, stat, 0, phi)
            crit = ln(o[2] / T) + o[3] * ln(T) / T
            if (icn == 2) crit = ln(o[2] / T) + 2 * o[3] / T
            if (crit < cb) {
                cb = crit
                pv[i] = pp
            }
        }
    }
    return(pv)
}

// ---------------------------------------------------------------- resampling
real colvector _xls_q(real colvector x, real rowvector pr)
{
    real colvector s, q
    real scalar j, k, R
    s = sort(select(x, x :< .), 1)
    R = rows(s)
    q = J(cols(pr), 1, .)
    if (R == 0) {
        return(q)
    }
    for (j = 1; j <= cols(pr); j = j + 1) {
        k = ceil(pr[j] * R)
        if (k < 1) k = 1
        if (k > R) k = R
        q[j] = s[k]
    }
    return(q)
}

// sieve bootstrap; returns B x (1 + N): t-bar and the individual t_i
real matrix _xls_boot(real matrix X, real colvector pv, real scalar a, real scalar stat,
                      real scalar model, real scalar mode, real scalar B)
{
    real matrix D, E, Phi, Es, DX, Ys, Xs, Par, Fit, SS, R, Tt
    real colvector xb, x3b, dxb, phi, idx
    real rowvector o
    real scalar n, N, i, b, t, j, m, burn, Te

    n = rows(X)
    N = cols(X)
    burn = 50
    _xls_avg(X, D, xb, x3b, dxb)
    Te = n - a + 1
    E = J(Te, N, .)
    Phi = J(max((max(pv), 1)), N, 0)
    for (i = 1; i <= N; i = i + 1) {
        o = _xls_reg(X, D, xb, x3b, dxb, i, pv[i], a, stat, 0, phi)
        if (pv[i] > 0) Phi[|1, i \ pv[i], i|] = phi
        E[., i] = D[|a, i \ n, i|]
        for (j = 1; j <= pv[i]; j = j + 1) {
            E[., i] = E[., i] - phi[j] * D[|a - j, i \ n - j, i|]
        }
    }
    // OHS eq. (23): centring
    E = E :- mean(E)
    R = J(B, 1 + N, .)
    m = rows(Phi)
    for (b = 1; b <= B; b = b + 1) {
        idx = ceil(runiform(n + burn, 1) * Te)
        Es = E[idx, .]
        DX = J(n + burn, N, 0)
        for (t = 1; t <= n + burn; t = t + 1) {
            DX[t, .] = Es[t, .]
            for (j = 1; j <= m; j = j + 1) {
                if (t - j >= 1) {
                    DX[t, .] = DX[t, .] + Phi[j, .] :* DX[t - j, .]
                }
            }
        }
        Ys = runningsum(DX[|burn + 1, 1 \ n + burn, 1|])
        for (i = 2; i <= N; i = i + 1) {
            Ys = Ys, runningsum(DX[|burn + 1, i \ n + burn, i|])
        }
        Xs = _xls_detrend(Ys, model, mode, Par, Fit, SS)
        if (hasmissing(Xs)) {
            continue
        }
        Tt = _xls_tstats(Xs, pv, a, stat, 0)
        R[b, 1] = mean(Tt[., 1])
        R[|b, 2 \ b, 1 + N|] = Tt[., 1]'
    }
    return(R)
}

// null simulation (OHS Table 1 design); returns R x (2 + 2N): t-bar,
// CCE t-bar, individual t_i, individual CCE t_i
real matrix _xls_sim(real scalar N, real scalar n, real scalar a, real scalar stat,
                     real scalar model, real scalar mode, real scalar R)
{
    real matrix Y, Xs, Par, Fit, SS, Tt, Out
    real colvector pv
    real scalar r, i, burn

    burn = 50
    pv = J(N, 1, 0)
    Out = J(R, 2 + 2 * N, .)
    for (r = 1; r <= R; r = r + 1) {
        Y = rnormal(n + burn, N, 0, 1)
        Y = runningsum(Y[., 1]), Y[|1, 2 \ n + burn, N|]
        for (i = 2; i <= N; i = i + 1) {
            Y[., i] = runningsum(Y[., i])
        }
        Y = Y[|burn + 1, 1 \ n + burn, N|]
        Xs = _xls_detrend(Y, model, mode, Par, Fit, SS)
        if (hasmissing(Xs)) {
            continue
        }
        Tt = _xls_tstats(Xs, pv, 2, stat, 1)
        Out[r, 1] = mean(Tt[., 1])
        Out[r, 2] = mean(Tt[., 2])
        Out[|r, 3 \ r, 2 + N|] = Tt[., 1]'
        Out[|r, 3 + N \ r, 2 + 2 * N|] = Tt[., 2]'
    }
    return(Out)
}

// ---------------------------------------------------------------- tables
// paper critical values: rows (model - 1) * 12 + (level - 1) * 4 + T index,
// levels 1%, 5%, 10%; T in (30, 50, 70, 100); columns N in (5 10 15 20 25 50 100)
real rowvector _xls_cell(real matrix Tb, real scalar model, real scalar N, real scalar T)
{
    real rowvector gN, gT, r
    real scalar a, b, j
    gN = (5, 10, 15, 20, 25, 50, 100)
    gT = (30, 50, 70, 100)
    a = 0
    b = 0
    for (j = 1; j <= 7; j = j + 1) {
        if (gN[j] == N) a = j
    }
    for (j = 1; j <= 4; j = j + 1) {
        if (gT[j] == T) b = j
    }
    r = J(1, 3, .)
    if (a == 0 | b == 0) {
        return(r)
    }
    for (j = 1; j <= 3; j = j + 1) {
        r[j] = Tb[(model - 1) * 12 + (j - 1) * 4 + b, a]
    }
    return(r)
}

real matrix _xls_okrows(real matrix M)
{
    return(select(M, rowmissing(M) :== 0))
}

// ---------------------------------------------------------------- main
void _xls_main(string scalar yv, string scalar tv, real scalar n, real scalar model,
               real scalar stat, real scalar pfix, real scalar pmax, real scalar icn,
               real scalar mode, real scalar B, real scalar R)
{
    real matrix Y, X, Par, Fit, SS, Tt, U, CV, Bt, Sm, I1, I2, C
    real colvector pv
    real rowvector PV, pr
    real scalar N, a, i, tbar, tcce, nb, ns

    Y = st_data(., yv)
    N = rows(Y) / n
    Y = colshape(Y, n)'
    X = _xls_detrend(Y, model, mode, Par, Fit, SS)
    st_numscalar("_xls_ok", 1)
    if (hasmissing(X)) {
        st_numscalar("_xls_ok", 0)
        return
    }
    a = pmax + 2
    pv = _xls_lags(X, a, stat, pfix, pmax, icn)
    Tt = _xls_tstats(X, pv, a, stat, 1)
    tbar = mean(Tt[., 1])
    tcce = mean(Tt[., 2])
    U = J(N, 6, .)
    U[., 1] = pv
    U[., 2..3] = Tt
    pr = (0.01, 0.05, 0.10)
    CV = J(5, 3, .)
    PV = J(1, 3, .)
    nb = 0
    ns = 0
    if (B > 0) {
        Bt = _xls_okrows(_xls_boot(X, pv, a, stat, model, mode, B))
        nb = rows(Bt)
        if (nb > 0) {
            PV[1] = mean(Bt[., 1] :<= tbar)
            CV[3, .] = _xls_q(Bt[., 1], pr)'
            for (i = 1; i <= N; i = i + 1) {
                U[i, 4] = mean(Bt[., 1 + i] :<= U[i, 2])
            }
            st_matrix("_xls_bt", Bt[., 1])
        }
    }
    if (R > 0) {
        Sm = _xls_okrows(_xls_sim(N, n, 2, stat, model, mode, R))
        ns = rows(Sm)
        if (ns > 0) {
            I1 = vec(Sm[|1, 3 \ ns, 2 + N|])
            I2 = vec(Sm[|1, 3 + N \ ns, 2 + 2 * N|])
            PV[2] = mean(Sm[., 1] :<= tbar)
            PV[3] = mean(Sm[., 2] :<= tcce)
            CV[1, .] = _xls_q(I1, pr)'
            CV[2, .] = _xls_q(Sm[., 1], pr)'
            CV[4, .] = _xls_q(I2, pr)'
            CV[5, .] = _xls_q(Sm[., 2], pr)'
            for (i = 1; i <= N; i = i + 1) {
                U[i, 5] = mean(I1 :<= U[i, 2])
                U[i, 6] = mean(I2 :<= U[i, 3])
            }
            st_matrix("_xls_sm", Sm[., 1..2])
        }
    }
    C = J(2, 3, .)
    if (stat == 1) {
        C[1, .] = _xls_cell(_xls_tab_ohs1(), model, N, n)
        C[2, .] = _xls_cell(_xls_tab_ohs4(), model, N, n)
    }
    else {
        C[1, .] = _xls_cell(_xls_tab_ou1(), model, N, n)
        C[2, .] = _xls_cell(_xls_tab_ou10(), model, N, n)
    }
    st_matrix("_xls_unit", U)
    st_matrix("_xls_par", Par)
    st_matrix("_xls_fit", Fit)
    st_matrix("_xls_Y", Y)
    st_matrix("_xls_S", SS)
    st_matrix("_xls_stat", (tbar, tcce, n - a + 1, N, n, a, nb, ns))
    st_matrix("_xls_pv", PV)
    st_matrix("_xls_cv", CV)
    st_matrix("_xls_paper", C)
}

// replication of the paper tables: 1%, 5%, 10% of t-bar and CCE t-bar
void _xls_cvtab(real scalar N, real scalar n, real scalar stat, real scalar model,
                real scalar mode, real scalar R)
{
    real matrix Sm
    real rowvector pr
    pr = (0.01, 0.05, 0.10)
    Sm = _xls_okrows(_xls_sim(N, n, 2, stat, model, mode, R))
    st_matrix("_xls_cvtab", (_xls_q(Sm[., 1], pr)' \ _xls_q(Sm[., 2], pr)'))
}

real matrix _xls_tab_ohs1()
{
    real matrix A
    A = J(36, 7, .)
    A[1, .] = (-4.098, -3.665, -3.552, -3.484, -3.474, -3.306, -3.222)
    A[2, .] = (-3.869, -3.594, -3.433, -3.383, -3.314, -3.178, -3.095)
    A[3, .] = (-3.812, -3.491, -3.367, -3.282, -3.285, -3.135, -3.047)
    A[4, .] = (-3.668, -3.428, -3.370, -3.268, -3.198, -3.117, -3.018)
    A[5, .] = (-3.723, -3.477, -3.394, -3.334, -3.313, -3.212, -3.141)
    A[6, .] = (-3.603, -3.366, -3.274, -3.231, -3.170, -3.099, -3.035)
    A[7, .] = (-3.480, -3.297, -3.221, -3.172, -3.147, -3.050, -2.991)
    A[8, .] = (-3.451, -3.262, -3.214, -3.151, -3.088, -3.015, -2.962)
    A[9, .] = (-3.572, -3.363, -3.310, -3.252, -3.241, -3.155, -3.101)
    A[10, .] = (-3.419, -3.264, -3.195, -3.159, -3.113, -3.054, -3.003)
    A[11, .] = (-3.337, -3.203, -3.145, -3.093, -3.071, -3.005, -2.959)
    A[12, .] = (-3.303, -3.175, -3.125, -3.068, -3.034, -2.978, -2.932)
    A[13, .] = (-4.678, -4.330, -4.186, -4.128, -4.063, -3.919, -3.824)
    A[14, .] = (-4.356, -4.080, -3.955, -3.895, -3.877, -3.717, -3.637)
    A[15, .] = (-4.219, -3.999, -3.873, -3.805, -3.746, -3.660, -3.558)
    A[16, .] = (-4.207, -3.922, -3.818, -3.715, -3.682, -3.589, -3.487)
    A[17, .] = (-4.349, -4.100, -4.025, -3.961, -3.926, -3.832, -3.758)
    A[18, .] = (-4.078, -3.880, -3.804, -3.755, -3.705, -3.635, -3.576)
    A[19, .] = (-3.996, -3.796, -3.729, -3.664, -3.625, -3.562, -3.500)
    A[20, .] = (-3.897, -3.733, -3.656, -3.598, -3.586, -3.511, -3.436)
    A[21, .] = (-4.166, -3.989, -3.927, -3.872, -3.860, -3.784, -3.726)
    A[22, .] = (-3.939, -3.789, -3.719, -3.682, -3.644, -3.589, -3.552)
    A[23, .] = (-3.847, -3.701, -3.639, -3.600, -3.575, -3.520, -3.470)
    A[24, .] = (-3.766, -3.641, -3.575, -3.537, -3.524, -3.465, -3.411)
    A[25, .] = (-5.142, -4.822, -4.652, -4.592, -4.524, -4.384, -4.273)
    A[26, .] = (-4.797, -4.479, -4.373, -4.279, -4.234, -4.100, -4.024)
    A[27, .] = (-4.568, -4.347, -4.226, -4.135, -4.100, -3.986, -3.918)
    A[28, .] = (-4.483, -4.271, -4.139, -4.066, -4.009, -3.925, -3.829)
    A[29, .] = (-4.817, -4.577, -4.455, -4.408, -4.372, -4.287, -4.198)
    A[30, .] = (-4.507, -4.287, -4.186, -4.148, -4.108, -4.020, -3.961)
    A[31, .] = (-4.317, -4.156, -4.054, -4.024, -3.993, -3.916, -3.858)
    A[32, .] = (-4.221, -4.070, -4.001, -3.932, -3.903, -3.837, -3.778)
    A[33, .] = (-4.637, -4.454, -4.367, -4.337, -4.305, -4.235, -4.161)
    A[34, .] = (-4.355, -4.183, -4.102, -4.061, -4.029, -3.972, -3.927)
    A[35, .] = (-4.189, -4.054, -3.981, -3.963, -3.927, -3.873, -3.832)
    A[36, .] = (-4.105, -3.975, -3.924, -3.873, -3.859, -3.791, -3.753)
    return(A)
}

real matrix _xls_tab_ohs4()
{
    real matrix A
    A = J(36, 7, .)
    A[1, .] = (-3.897, -3.496, -3.399, -3.370, -3.288, -3.160, -3.138)
    A[2, .] = (-3.791, -3.468, -3.360, -3.274, -3.239, -3.150, -3.142)
    A[3, .] = (-3.722, -3.376, -3.327, -3.237, -3.229, -3.147, -3.076)
    A[4, .] = (-3.619, -3.326, -3.301, -3.226, -3.181, -3.116, -3.075)
    A[5, .] = (-3.524, -3.238, -3.163, -3.160, -3.108, -3.034, -3.023)
    A[6, .] = (-3.419, -3.233, -3.180, -3.105, -3.064, -3.012, -2.982)
    A[7, .] = (-3.396, -3.192, -3.110, -3.085, -3.075, -2.998, -2.943)
    A[8, .] = (-3.369, -3.194, -3.096, -3.065, -3.019, -2.983, -2.947)
    A[9, .] = (-3.336, -3.104, -3.050, -3.049, -3.006, -2.939, -2.926)
    A[10, .] = (-3.233, -3.105, -3.050, -3.005, -2.981, -2.928, -2.902)
    A[11, .] = (-3.238, -3.075, -3.013, -2.988, -2.978, -2.923, -2.881)
    A[12, .] = (-3.227, -3.075, -3.009, -2.981, -2.948, -2.914, -2.877)
    A[13, .] = (-4.361, -4.069, -3.913, -3.841, -3.780, -3.690, -3.635)
    A[14, .] = (-4.259, -3.874, -3.772, -3.714, -3.713, -3.595, -3.529)
    A[15, .] = (-4.178, -3.906, -3.735, -3.737, -3.647, -3.538, -3.478)
    A[16, .] = (-4.124, -3.888, -3.731, -3.660, -3.596, -3.507, -3.471)
    A[17, .] = (-4.039, -3.805, -3.730, -3.680, -3.622, -3.573, -3.513)
    A[18, .] = (-3.926, -3.689, -3.612, -3.563, -3.567, -3.472, -3.438)
    A[19, .] = (-3.874, -3.708, -3.563, -3.567, -3.513, -3.447, -3.398)
    A[20, .] = (-3.813, -3.646, -3.558, -3.523, -3.486, -3.411, -3.393)
    A[21, .] = (-3.847, -3.676, -3.620, -3.585, -3.530, -3.509, -3.464)
    A[22, .] = (-3.747, -3.586, -3.524, -3.494, -3.481, -3.428, -3.393)
    A[23, .] = (-3.722, -3.581, -3.489, -3.486, -3.429, -3.393, -3.356)
    A[24, .] = (-3.680, -3.534, -3.468, -3.446, -3.416, -3.363, -3.335)
    A[25, .] = (-4.867, -4.502, -4.339, -4.280, -4.244, -4.122, -4.039)
    A[26, .] = (-4.638, -4.274, -4.155, -4.126, -4.060, -3.960, -3.903)
    A[27, .] = (-4.503, -4.234, -4.076, -4.018, -3.996, -3.900, -3.855)
    A[28, .] = (-4.468, -4.142, -4.023, -3.974, -3.937, -3.869, -3.790)
    A[29, .] = (-4.501, -4.233, -4.145, -4.091, -4.067, -3.986, -3.951)
    A[30, .] = (-4.303, -4.075, -3.978, -3.952, -3.921, -3.859, -3.806)
    A[31, .] = (-4.167, -4.006, -3.936, -3.883, -3.854, -3.786, -3.753)
    A[32, .] = (-4.161, -3.941, -3.875, -3.836, -3.820, -3.747, -3.692)
    A[33, .] = (-4.284, -4.101, -4.038, -3.985, -3.978, -3.913, -3.880)
    A[34, .] = (-4.121, -3.973, -3.900, -3.859, -3.836, -3.785, -3.754)
    A[35, .] = (-4.024, -3.895, -3.854, -3.804, -3.771, -3.729, -3.702)
    A[36, .] = (-4.023, -3.843, -3.784, -3.756, -3.749, -3.692, -3.650)
    return(A)
}

real matrix _xls_tab_ou1()
{
    real matrix A
    A = J(36, 7, .)
    A[1, .] = (-3.537, -3.164, -3.054, -2.948, -2.869, -2.749, -2.678)
    A[2, .] = (-3.334, -3.048, -2.951, -2.880, -2.823, -2.717, -2.626)
    A[3, .] = (-3.287, -3.015, -2.924, -2.839, -2.823, -2.699, -2.623)
    A[4, .] = (-3.325, -3.026, -2.912, -2.866, -2.826, -2.694, -2.595)
    A[5, .] = (-3.137, -2.952, -2.863, -2.788, -2.762, -2.675, -2.619)
    A[6, .] = (-3.059, -2.860, -2.802, -2.746, -2.712, -2.619, -2.565)
    A[7, .] = (-3.058, -2.877, -2.790, -2.734, -2.697, -2.615, -2.551)
    A[8, .] = (-3.066, -2.854, -2.770, -2.734, -2.693, -2.612, -2.549)
    A[9, .] = (-2.976, -2.861, -2.779, -2.718, -2.687, -2.625, -2.583)
    A[10, .] = (-2.909, -2.765, -2.711, -2.675, -2.642, -2.577, -2.536)
    A[11, .] = (-2.929, -2.813, -2.701, -2.651, -2.637, -2.567, -2.525)
    A[12, .] = (-2.902, -2.772, -2.701, -2.662, -2.627, -2.564, -2.515)
    A[13, .] = (-3.972, -3.673, -3.533, -3.453, -3.429, -3.287, -3.225)
    A[14, .] = (-3.807, -3.532, -3.420, -3.356, -3.319, -3.166, -3.082)
    A[15, .] = (-3.722, -3.445, -3.380, -3.309, -3.266, -3.148, -3.041)
    A[16, .] = (-3.720, -3.452, -3.304, -3.298, -3.230, -3.126, -3.059)
    A[17, .] = (-3.669, -3.466, -3.377, -3.310, -3.303, -3.193, -3.138)
    A[18, .] = (-3.525, -3.367, -3.257, -3.213, -3.180, -3.095, -3.032)
    A[19, .] = (-3.479, -3.308, -3.203, -3.183, -3.156, -3.065, -3.012)
    A[20, .] = (-3.455, -3.280, -3.196, -3.154, -3.126, -3.043, -2.992)
    A[21, .] = (-3.514, -3.350, -3.280, -3.245, -3.226, -3.143, -3.109)
    A[22, .] = (-3.396, -3.257, -3.174, -3.130, -3.113, -3.051, -3.008)
    A[23, .] = (-3.329, -3.208, -3.131, -3.111, -3.089, -3.015, -2.982)
    A[24, .] = (-3.314, -3.187, -3.119, -3.089, -3.075, -3.008, -2.961)
    A[25, .] = (-4.299, -3.970, -3.757, -3.702, -3.689, -3.518, -3.442)
    A[26, .] = (-4.032, -3.752, -3.595, -3.550, -3.522, -3.388, -3.275)
    A[27, .] = (-3.967, -3.687, -3.537, -3.494, -3.446, -3.310, -3.235)
    A[28, .] = (-3.888, -3.642, -3.494, -3.470, -3.402, -3.257, -3.207)
    A[29, .] = (-3.947, -3.710, -3.611, -3.559, -3.545, -3.443, -3.355)
    A[30, .] = (-3.755, -3.559, -3.456, -3.406, -3.380, -3.292, -3.222)
    A[31, .] = (-3.693, -3.501, -3.408, -3.360, -3.328, -3.221, -3.188)
    A[32, .] = (-3.599, -3.481, -3.334, -3.323, -3.297, -3.173, -3.153)
    A[33, .] = (-3.758, -3.603, -3.524, -3.488, -3.473, -3.389, -3.327)
    A[34, .] = (-3.593, -3.438, -3.391, -3.335, -3.307, -3.239, -3.194)
    A[35, .] = (-3.536, -3.388, -3.325, -3.294, -3.262, -3.180, -3.162)
    A[36, .] = (-3.493, -3.369, -3.295, -3.253, -3.244, -3.120, -3.129)
    return(A)
}

real matrix _xls_tab_ou10()
{
    real matrix A
    A = J(36, 7, .)
    A[1, .] = (-3.426, -3.071, -2.955, -2.888, -2.843, -2.731, -2.659)
    A[2, .] = (-3.420, -3.051, -2.952, -2.882, -2.829, -2.728, -2.655)
    A[3, .] = (-3.346, -3.042, -2.950, -2.879, -2.817, -2.726, -2.653)
    A[4, .] = (-3.296, -3.028, -2.943, -2.873, -2.812, -2.725, -2.636)
    A[5, .] = (-3.033, -2.854, -2.797, -2.736, -2.709, -2.635, -2.577)
    A[6, .] = (-3.018, -2.848, -2.782, -2.729, -2.699, -2.630, -2.560)
    A[7, .] = (-3.017, -2.844, -2.777, -2.724, -2.694, -2.629, -2.550)
    A[8, .] = (-3.015, -2.839, -2.770, -2.716, -2.689, -2.626, -2.548)
    A[9, .] = (-2.879, -2.751, -2.700, -2.666, -2.650, -2.586, -2.577)
    A[10, .] = (-2.864, -2.743, -2.698, -2.659, -2.635, -2.581, -2.534)
    A[11, .] = (-2.860, -2.712, -2.690, -2.655, -2.627, -2.578, -2.556)
    A[12, .] = (-2.853, -2.703, -2.687, -2.652, -2.621, -2.576, -2.551)
    A[13, .] = (-3.882, -3.577, -3.491, -3.448, -3.369, -3.208, -3.170)
    A[14, .] = (-3.863, -3.496, -3.374, -3.295, -3.251, -3.183, -3.090)
    A[15, .] = (-3.832, -3.416, -3.369, -3.271, -3.212, -3.123, -3.056)
    A[16, .] = (-3.730, -3.447, -3.356, -3.249, -3.248, -3.118, -3.056)
    A[17, .] = (-3.588, -3.366, -3.285, -3.229, -3.214, -3.121, -3.075)
    A[18, .] = (-3.498, -3.301, -3.189, -3.152, -3.134, -3.069, -3.007)
    A[19, .] = (-3.466, -3.249, -3.186, -3.146, -3.119, -3.059, -3.007)
    A[20, .] = (-3.426, -3.242, -3.178, -3.141, -3.118, -3.050, -3.000)
    A[21, .] = (-3.384, -3.260, -3.196, -3.152, -3.139, -3.073, -3.035)
    A[22, .] = (-3.326, -3.186, -3.109, -3.078, -3.076, -3.015, -2.981)
    A[23, .] = (-3.294, -3.158, -3.094, -3.077, -3.058, -3.011, -2.973)
    A[24, .] = (-3.291, -3.136, -3.025, -3.076, -3.058, -3.010, -2.973)
    A[25, .] = (-4.102, -3.852, -3.691, -3.627, -3.556, -3.449, -3.320)
    A[26, .] = (-4.043, -3.745, -3.613, -3.499, -3.458, -3.331, -3.228)
    A[27, .] = (-3.945, -3.636, -3.544, -3.479, -3.424, -3.329, -3.198)
    A[28, .] = (-3.875, -3.612, -3.509, -3.457, -3.399, -3.217, -3.108)
    A[29, .] = (-3.664, -3.592, -3.521, -3.455, -3.416, -3.352, -3.296)
    A[30, .] = (-3.656, -3.493, -3.430, -3.375, -3.336, -3.264, -3.210)
    A[31, .] = (-3.590, -3.434, -3.378, -3.345, -3.302, -3.234, -3.152)
    A[32, .] = (-3.517, -3.426, -3.348, -3.320, -3.281, -3.192, -3.081)
    A[33, .] = (-3.497, -3.479, -3.412, -3.366, -3.342, -3.298, -3.256)
    A[34, .] = (-3.486, -3.378, -3.332, -3.295, -3.266, -3.217, -3.182)
    A[35, .] = (-3.457, -3.323, -3.287, -3.256, -3.237, -3.192, -3.124)
    A[36, .] = (-3.427, -3.316, -3.269, -3.243, -3.215, -3.178, -3.001)
    return(A)
}
end
