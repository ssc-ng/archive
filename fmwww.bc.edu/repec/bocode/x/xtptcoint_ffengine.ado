*! xtptcoint_ffengine 1.0.0  03dec2026
*! Mata engine of xtptcoint urt, method(ffips): panel unit-root test with
*! heterogeneous fractional Fourier frequencies (Omay and Iren 2021,
*! Computational Economics 61: 233-265) and sieve bootstrap (Chang 2004)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step-to-equation map
*   _xff_prof    SSR of eq. (3) over the frequency grid 0.1 <= k <= kmax
*                (Davies 1987 grid search, Omay-Iren Sec. 3)
*   _xff_select  joint choice of (k_i, p_i) by the information criterion,
*                t ratio of rho_i (eq. 5) and F statistic of beta1 = beta2 = 0
*   _xff_null    restricted model under H0 (bootstrap step i, eq. 7)
*   _xff_boot    steps ii-iv (eqs. 8-10) and the bootstrap statistic (eq. 11)
*   _xff_fsim    null distribution of the F statistic (random walks)
*   cointegration (xtptcoint test, Omay-Iren Appendix B): first stage
*                y_it = a_i + b_i'x_it + u_it unit by unit (eq. 18); the test of
*                eqs. (19)-(21) on the residuals; in the bootstrap the pseudo
*                residuals are generated under H0 (no cointegration) and the first
*                stage is re-estimated (projection on (1, x_i)) in every replication

program define xtptcoint_ffengine
    version 14.0
    mata: `0'
end

mata:

// sin and cos regressors for times tv and frequencies kg: (rows(tv) x K) each
void _xff_trig(real colvector tv, real scalar n, real rowvector kg,
               real matrix S, real matrix C)
{
    real matrix A
    A = (2 * pi() / n) :* (tv * kg)
    S = sin(A)
    C = cos(A)
}

// regressors other than the trig terms, rows a..n
real matrix _xff_W(real colvector y, real scalar a, real scalar p, real scalar tr,
                   real scalar ylag)
{
    real colvector tt
    real matrix W
    real scalar j, n
    n = rows(y)
    tt = (a::n)
    W = J(n - a + 1, 0, .)
    if (ylag) {
        W = y[tt :- 1]
    }
    for (j = 1; j <= p; j = j + 1) {
        W = W, (y[tt :- j] - y[tt :- (j + 1)])
    }
    W = W, J(n - a + 1, 1, 1)
    if (tr) {
        W = W, tt
    }
    return(W)
}

// SSR of dy on (W, sin_k, cos_k) for every k of the grid
real rowvector _xff_prof(real colvector dy, real matrix W, real matrix S, real matrix C,
                         real scalar s0)
{
    real matrix iWW, MS, MC
    real colvector e
    real rowvector A, B, D, u, v, red, out
    iWW = invsym(cross(W, W))
    e = dy - W * (iWW * cross(W, dy))
    s0 = cross(e, e)
    MS = S - W * (iWW * cross(W, S))
    MC = C - W * (iWW * cross(W, C))
    A = colsum(MS :* MS)
    B = colsum(MS :* MC)
    D = colsum(MC :* MC)
    u = cross(e, MS)
    v = cross(e, MC)
    red = ((D :* u :* u) - (2 :* B :* u :* v) + (A :* v :* v)) :/ ((A :* D) - (B :* B))
    out = s0 :- red
    // degenerate frequencies (collinear with the constant or the trend): missing
    out = out :/ (((A :* D) - (B :* B)) :> (1e-10 :* (A :* D)))
    return(out)
}

// OLS t ratio on the first column and SSR
real rowvector _xff_t(real colvector dy, real matrix X)
{
    real matrix iXX
    real colvector b, e
    real scalar ssr, s2
    iXX = invsym(cross(X, X))
    b = iXX * cross(X, dy)
    e = dy - X * b
    ssr = cross(e, e)
    s2 = ssr / (rows(X) - cols(X))
    return((b[1] / sqrt(s2 * iXX[1, 1]), ssr))
}

// joint choice of (k, p); returns (k, p, t, F, ssr, kidx) and the SSR profile
real rowvector _xff_select(real colvector y, real scalar a, real rowvector kg,
                           real scalar pfix, real scalar pmax, real scalar icn,
                           real scalar tr, real matrix S, real matrix C,
                           real rowvector prof)
{
    real colvector tt, dy
    real matrix W
    real rowvector s, ic, r
    real scalar p, p0, p1, Te, q, best, bp, bk, j, s0, sw, F, kk
    tt = (a::rows(y))
    dy = y[tt] - y[tt :- 1]
    Te = rows(dy)
    p0 = 0
    p1 = pmax
    if (pfix >= 0) {
        p0 = pfix
        p1 = pfix
    }
    best = .
    bp = .
    bk = .
    for (p = p0; p <= p1; p = p + 1) {
        W = _xff_W(y, a, p, tr, 1)
        s = _xff_prof(dy, W, S, C, s0)
        q = cols(W) + 2
        if (icn == 2) {
            ic = ln(s :/ Te) :+ (2 * q / Te)
        }
        else {
            ic = ln(s :/ Te) :+ (q * ln(Te) / Te)
        }
        for (j = 1; j <= cols(kg); j = j + 1) {
            if (ic[j] < best) {
                best = ic[j]
                bp = p
                bk = j
            }
        }
    }
    if (bk >= .) {
        prof = J(1, cols(kg), .)
        return(J(1, 6, .))
    }
    W = _xff_W(y, a, bp, tr, 1)
    prof = _xff_prof(dy, W, S, C, sw)
    r = _xff_t(dy, (W, S[., bk], C[., bk]))
    kk = cols(W) + 2
    F = ((sw - r[2]) / 2) / (r[2] / (Te - kk))
    return((kg[bk], bp, r[1], F, r[2], bk))
}

// statistic for a given p (bootstrap): k re-chosen by the SSR, returns t
real scalar _xff_tfix(real colvector y, real scalar a, real scalar p, real scalar tr,
                      real matrix S, real matrix C)
{
    real colvector tt, dy, idx
    real matrix W, w
    real rowvector s, r
    real scalar s0, j
    tt = (a::rows(y))
    dy = y[tt] - y[tt :- 1]
    W = _xff_W(y, a, p, tr, 1)
    s = _xff_prof(dy, W, S, C, s0)
    j = 1
    if (cols(s) > 1) {
        minindex(s, 1, idx, w)
        j = idx[1]
    }
    r = _xff_t(dy, (W, S[., j], C[., j]))
    return(r[1])
}

// restricted model under H0 (eq. 7): returns coefficients
// (delta_1..delta_p, c0, [c1], cs, cc) and the residuals e
real colvector _xff_null(real colvector y, real scalar a, real scalar p, real scalar tr,
                         real colvector sk, real colvector ck, real colvector e)
{
    real colvector tt, dy, b
    real matrix X
    tt = (a::rows(y))
    dy = y[tt] - y[tt :- 1]
    X = _xff_W(y, a, p, tr, 0), sk, ck
    b = invsym(cross(X, X)) * cross(X, dy)
    e = dy - X * b
    return(b)
}

// sieve bootstrap: B x (1 + N) for the statistic with frequencies kg
// (kg = 1 gives the homogeneous k = 1 version)
real matrix _xff_boot(real matrix Y, real rowvector kv, real colvector pv, real scalar a,
                      real scalar tr, real rowvector kg, real scalar B, real colvector U,
                      | real matrix Zs, real scalar kz)
{
    real matrix E, Bc, Dt, Es, Dy, Ys, S, C, Out, Lc, St, Ct, Zi
    real scalar proj
    real colvector tv, b, e, idx, sk, ck, tg
    real scalar n, N, M, i, rep, s, j, Te, pm, nk, kidx
    n = rows(Y)
    N = cols(Y)
    M = 50
    Te = n - a + 1
    tg = (a::n)
    pm = max(pv)
    _xff_trig(tg, n, kg, S, C)
    E = J(Te, N, .)
    Lc = J(max((pm, 1)), N, 0)
    tv = ((1 - M)::n)
    Dt = J(n + M, N, 0)
    for (i = 1; i <= N; i = i + 1) {
        _xff_trig(tg, n, kv[i], St, Ct)
        b = _xff_null(Y[., i], a, pv[i], tr, St, Ct, e)
        E[., i] = e :- mean(e)
        if (pv[i] > 0) {
            Lc[1..pv[i], i] = b[1..pv[i]]
        }
        // deterministic part d_i(t) of eq. (7), on t = 1-M, ..., n
        _xff_trig(tv, n, kv[i], St, Ct)
        j = pv[i] + 1
        Dt[., i] = J(n + M, 1, b[j])
        if (tr) {
            j = j + 1
            Dt[., i] = Dt[., i] + b[j] :* tv
        }
        Dt[., i] = Dt[., i] + (b[j + 1] :* St) + (b[j + 2] :* Ct)
    }
    proj = (args() >= 10)
    Out = J(B, 1 + N, .)
    for (rep = 1; rep <= B; rep = rep + 1) {
        idx = U[|(rep - 1) * (n + M) + 1 \ rep * (n + M)|]
        Es = E[idx, .]
        Dy = J(n + M, N, 0)
        for (s = 1; s <= n + M; s = s + 1) {
            Dy[s, .] = Dt[s, .] + Es[s, .]
            for (j = 1; j <= pm; j = j + 1) {
                if (s - j >= 1) {
                    Dy[s, .] = Dy[s, .] + Lc[j, .] :* Dy[s - j, .]
                }
            }
        }
        Ys = Dy[|M + 1, 1 \ n + M, N|]
        for (s = 2; s <= n; s = s + 1) {
            Ys[s, .] = Ys[s - 1, .] + Ys[s, .]
        }
        for (i = 1; i <= N; i = i + 1) {
            if (proj) {
                // re-impose the first stage: residual of the pseudo series on (1, x_i)
                Zi = Zs[|1, (i - 1) * kz + 1 \ n, i * kz|]
                Ys[., i] = Ys[., i] - Zi * (invsym(cross(Zi, Zi)) * cross(Zi, Ys[., i]))
            }
            Out[rep, 1 + i] = _xff_tfix(Ys[., i], a, pv[i], tr, S, C)
        }
        Out[rep, 1] = mean(Out[rep, 2..(N + 1)]')
    }
    return(Out)
}

// null distribution of the F statistic (sup over the grid), random walks, p = 0
real colvector _xff_fsim(real scalar n, real scalar a, real scalar tr, real rowvector kg,
                         real scalar R)
{
    real matrix S, C, W
    real colvector y, tt, dy, F
    real rowvector s
    real scalar r, s0, q, Te, m
    tt = (a::n)
    _xff_trig(tt, n, kg, S, C)
    Te = n - a + 1
    F = J(R, 1, .)
    for (r = 1; r <= R; r = r + 1) {
        y = runningsum(rnormal(n, 1, 0, 1))
        dy = y[tt] - y[tt :- 1]
        W = _xff_W(y, a, 0, tr, 1)
        s = _xff_prof(dy, W, S, C, s0)
        q = cols(W) + 2
        m = min(s)
        F[r] = ((s0 - m) / 2) / (m / (Te - q))
    }
    return(F)
}

// level fit of y on (1, [t], sin, cos) at frequency k (for the graphs; as Table 1)
real colvector _xff_lfit(real colvector y, real scalar k, real scalar tr)
{
    real colvector tv
    real matrix X, S, C
    real scalar n
    n = rows(y)
    tv = (1::n)
    _xff_trig(tv, n, k, S, C)
    X = J(n, 1, 1)
    if (tr) {
        X = X, tv
    }
    X = X, S, C
    return(X * (invsym(cross(X, X)) * cross(X, y)))
}

real rowvector _xff_q(real colvector x, real rowvector pr)
{
    real colvector s
    real rowvector q
    real scalar j, m, h
    s = sort(select(x, x :< .), 1)
    m = rows(s)
    q = J(1, cols(pr), .)
    if (m < 2) {
        return(q)
    }
    for (j = 1; j <= cols(pr); j = j + 1) {
        h = 1 + (m - 1) * pr[j]
        q[j] = s[floor(h)] + (h - floor(h)) * (s[ceil(h)] - s[floor(h)])
    }
    return(q)
}

void _xff_main(string scalar yv, real scalar n, real scalar tr, real scalar kmin,
               real scalar kmax, real scalar kstep, real scalar pfix, real scalar pmax,
               real scalar icn, real scalar B, real scalar R, | string scalar xv,
               real scalar det1)
{
    real matrix Y, S, C, U1, Prof, Fit, Fit1, Bt, Bt1, CV, S1, C1, X, Zs, Zi, Bm
    real colvector Fs, tg, U, bi
    real rowvector kg, r, r1, prof, pd, pr, PV
    real scalar N, a, i, K, tbar, tbar1, nb, nf, coint, m, kz

    Y = st_data(., yv)
    N = rows(Y) / n
    Y = colshape(Y, n)'
    coint = 0
    if (args() >= 12) {
        coint = (xv != "")
    }
    if (coint) {
        // first stage (eq. 18), unit by unit: Z_i = ([1], [t], x_i)
        X = st_data(., xv)
        m = cols(X)
        kz = m + (det1 >= 1) + (det1 == 2)
        Zs = J(n, N * kz, .)
        Bm = J(N, kz, .)
        st_matrix("_xff_ylev", Y)
        for (i = 1; i <= N; i = i + 1) {
            Zi = X[|(i - 1) * n + 1, 1 \ i * n, m|]
            if (det1 == 2) {
                Zi = (1::n), Zi
            }
            if (det1 >= 1) {
                Zi = J(n, 1, 1), Zi
            }
            bi = invsym(cross(Zi, Zi)) * cross(Zi, Y[., i])
            Y[., i] = Y[., i] - Zi * bi
            Zs[|1, (i - 1) * kz + 1 \ n, i * kz|] = Zi
            Bm[i, .] = bi'
        }
        st_matrix("_xff_beta", Bm)
    }
    a = pmax + 2
    kg = (round(kmin / kstep)::round(kmax / kstep))' :* kstep
    K = cols(kg)
    tg = (a::n)
    _xff_trig(tg, n, kg, S, C)
    _xff_trig(tg, n, 1, S1, C1)
    U1 = J(N, 9, .)
    Prof = J(K, N, .)
    Fit = J(n, N, .)
    Fit1 = J(n, N, .)
    for (i = 1; i <= N; i = i + 1) {
        r1 = _xff_select(Y[., i], a, 1, pfix, pmax, icn, tr, S1, C1, pd)
        r = _xff_select(Y[., i], a, kg, pfix, pmax, icn, tr, S, C, prof)
        Prof[., i] = (prof :/ min(prof))'
        U1[i, 1] = r[2]
        U1[i, 2] = r[1]
        U1[i, 3] = r[3]
        U1[i, 4] = r[4]
        U1[i, 7] = r1[2]
        U1[i, 8] = r1[3]
        Fit[., i] = _xff_lfit(Y[., i], r[1], tr)
        Fit1[., i] = _xff_lfit(Y[., i], 1, tr)
    }
    st_numscalar("_xff_ok", !hasmissing(U1[., (1, 2, 3, 7, 8)]))
    if (hasmissing(U1[., (1, 2, 3, 7, 8)])) {
        return
    }
    tbar = mean(U1[., 3])
    tbar1 = mean(U1[., 8])
    pr = (0.01, 0.05, 0.10)
    CV = J(3, 3, .)
    PV = J(1, 2, .)
    nb = 0
    nf = 0
    if (B > 0) {
        // common time indices for both statistics (common random numbers)
        U = ceil((n - a + 1) :* runiform(B * (n + 50), 1))
        if (coint) {
            Bt = _xff_boot(Y, U1[., 2]', U1[., 1], a, tr, kg, B, U, Zs, kz)
            Bt1 = _xff_boot(Y, J(1, N, 1), U1[., 7], a, tr, 1, B, U, Zs, kz)
        }
        else {
            Bt = _xff_boot(Y, U1[., 2]', U1[., 1], a, tr, kg, B, U)
            Bt1 = _xff_boot(Y, J(1, N, 1), U1[., 7], a, tr, 1, B, U)
        }
        nb = B
        PV[1] = mean(Bt[., 1] :<= tbar)
        PV[2] = mean(Bt1[., 1] :<= tbar1)
        CV[1, .] = _xff_q(Bt[., 1], pr)
        CV[2, .] = _xff_q(Bt1[., 1], pr)
        for (i = 1; i <= N; i = i + 1) {
            U1[i, 6] = mean(Bt[., 1 + i] :<= U1[i, 3])
            U1[i, 9] = mean(Bt1[., 1 + i] :<= U1[i, 8])
        }
        st_matrix("_xff_bt", (Bt[., 1], Bt1[., 1]))
    }
    if (R > 0) {
        Fs = _xff_fsim(n, a, tr, kg, R)
        nf = R
        CV[3, .] = _xff_q(Fs, (0.90, 0.95, 0.99))
        for (i = 1; i <= N; i = i + 1) {
            U1[i, 5] = mean(Fs :>= U1[i, 4])
        }
        st_matrix("_xff_fs", Fs)
    }
    st_matrix("_xff_unit", U1)
    st_matrix("_xff_Y", Y)
    st_matrix("_xff_fit", Fit)
    st_matrix("_xff_fit1", Fit1)
    st_matrix("_xff_prof", Prof)
    st_matrix("_xff_kg", kg)
    st_matrix("_xff_stat", (tbar, tbar1, n - a + 1, N, n, a, nb, nf))
    st_matrix("_xff_pv", PV)
    st_matrix("_xff_cv", CV)
}

end
