*! lpavg 1.0.0  15dec2026
*! Estimator averaging of LP and VAR impulse responses (Chen, Pesavento & Vonnak 2026)
*! Author: Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map (Chen, Pesavento & Vonnak 2026, arXiv:2605.05456)
*   LP estimator           y_{t+h} = c_h + theta_h x_t + gamma_h' z_t + u               eq.(2.1)
*   VAR estimator          theta_VAR,h = g_h(A_1..A_p, M_0), Cholesky or proxy (IV)      eq.(2.2)
*   averaged IRF           theta_h(w) = w theta_LP + (1-w) theta_VAR                     eq.(2.3)
*   oracle weight          w* = (d-f)/(a+d-2f) clipped to [0,1]                          eq.(2.5)-(2.6)
*   feasible weight        AR-sieve bootstrap, BIC order, iid residual draws            Algorithm 1
*   bias terms             sieve pseudo-truth (finite-sample refinement; nobias = off)   Alg.1 l.13
*   plug-in variance       V_h(w, Omega) = w^2 O11 + (1-w)^2 O22 + 2w(1-w) O12          eq.(3.7), Thm 3
*   R2 model averaging     w_M = R2_LP,h / (R2_LP,h + R2_VAR)                           eq.(2.10)
*   TLP weight             v_h = max{1-(V_LP-C)/(theta_LP-theta_VAR)^2, 0}  (Nemtyrev & Boldea 2026, eq.20)
*   nested CI (optional)   wild Rademacher VAR-sieve bootstrap, symmetric interval       eq.(3.9)

program define lpavg, eclass
    version 15.0
    syntax varlist(numeric ts min=1) [if] [in], Response(varname numeric) ///
        Impulse(varname numeric) [ Horizon(integer 12) Lags(integer -1)        ///
        MAXLags(integer 8) SIEVEmax(integer -1) Reps(integer 500)              ///
        CIReps(integer 0) BURNin(integer 200) IV(varname numeric) NOBIAS        ///
        RULE(string) Seed(integer -1) Level(cilevel) GRaph NAME(string)      ///
        TItle(string) ]

    local rule = lower("`rule'")
    if ("`rule'" == "" | "`rule'" == "ea") local rule "mse"
    if ("`rule'" == "model" | "`rule'" == "ma") local rule "r2"
    local wcode = 0
    if ("`rule'" == "mse") local wcode = 1
    if ("`rule'" == "r2")  local wcode = 2
    if ("`rule'" == "tlp") local wcode = 3
    if (`wcode' == 0) {
        di as err "rule() must be mse, r2 or tlp"
        exit 198
    }

    qui tsset
    local tvar "`r(timevar)'"
    if ("`r(panelvar)'" != "") {
        di as err "lpavg is a time-series command; the data are xtset as a panel"
        exit 459
    }
    marksample touse
    if ("`iv'" != "") markout `touse' `iv'
    local sys `varlist'
    local inr : list response in sys
    local ini : list impulse in sys
    if (!`inr' | !`ini') {
        di as err "response() and impulse() must both be system variables"
        exit 198
    }
    local K : word count `sys'
    local r = 0
    local s = 0
    forvalues j = 1/`K' {
        local v : word `j' of `sys'
        if ("`v'" == "`response'") local r = `j'
        if ("`v'" == "`impulse'")  local s = `j'
    }
    qui count if `touse'
    local T = r(N)
    tempvar tt
    qui gen double `tt' = `tvar' if `touse'
    qui summ `tt'
    if (r(max) - r(min) + 1 != `T') {
        di as err "the estimation sample must be a contiguous block of periods (no gaps)"
        exit 459
    }
    if (`reps' < 50) {
        di as err "reps() must be at least 50 (the weights are bootstrap moments)"
        exit 198
    }
    if (`sievemax' < 0) local sievemax = max(2, floor(12 * (`T' / 100)^0.25))
    local aic = 0
    if (`lags' < 0) {
        local aic = 1
        mata: st_local("lags", strofreal(_lpavg_ic(st_data(., "`sys'", "`touse'"), `maxlags', 0)))
    }
    if (`lags' < 1) local lags = 1
    if (`seed' >= 0) set seed `seed'
    local useiv = ("`iv'" != "")
    local bias = ("`nobias'" == "")

    tempname IRF
    local psieve = .
    mata: _lpavg_main("`sys'", "`iv'", "`touse'", `r', `s', `horizon', `lags', ///
        `sievemax', `reps', `cireps', `burnin', `useiv', `bias', `level', `wcode', "`IRF'")

    // columns of the chosen rule: weight, estimate, s.e.
    local cw = 4
    local cb = 5
    local cs = 6
    if (`wcode' == 2) {
        local cw = 9
        local cb = 10
        local cs = 11
    }
    if (`wcode' == 3) {
        local cw = 19
        local cb = 20
        local cs = 21
    }
    tempname b V
    local H1 = `horizon' + 1
    matrix `b' = `IRF'[1..., `cb']'
    matrix `V' = J(`H1', `H1', 0)
    forvalues h = 1/`H1' {
        matrix `V'[`h', `h'] = `IRF'[`h', `cs']^2
    }
    local cn
    forvalues h = 0/`horizon' {
        local cn `cn' h`h'
    }
    matrix colnames `b' = `cn'
    matrix colnames `V' = `cn'
    matrix rownames `V' = `cn'
    ereturn post `b' `V', esample(`touse') obs(`T')
    ereturn local cmd "lpavg"
    ereturn local title "LP-VAR estimator averaging (Chen, Pesavento & Vonnak 2026)"
    ereturn local response "`response'"
    ereturn local impulse "`impulse'"
    ereturn local sysvars "`sys'"
    ereturn local iv "`iv'"
    local idn "recursive (Cholesky, order of varlist)"
    if (`useiv') local idn "external instrument `iv' (IV-LP / proxy-SVAR)"
    ereturn local ident "`idn'"
    ereturn local rule "`rule'"
    ereturn scalar H = `horizon'
    ereturn scalar p = `lags'
    ereturn scalar psieve = `psieve'
    ereturn scalar col_w = `cw'
    ereturn scalar col_b = `cb'
    ereturn scalar col_se = `cs'
    ereturn scalar reps = `reps'
    ereturn scalar cireps = `cireps'
    ereturn scalar bias = `bias'
    ereturn scalar level = `level'
    ereturn scalar lagaic = `aic'
    ereturn matrix irf = `IRF'

    _lpavg_display

    if ("`graph'" != "") {
        lpfrontierplot, name(`name') title(`title')
    }
end

program define _lpavg_display
    tempname M
    matrix `M' = e(irf)
    local H = e(H)
    local lev = e(level)
    di
    di as txt "{bf:LP-VAR estimator averaging} (Chen, Pesavento & Vonnak 2026)" _col(62) "T = " as res %6.0f e(N)
    di as txt "Response: " as res "`e(response)'" as txt "   Impulse: " as res "`e(impulse)'" ///
        _col(62) as txt "p = " as res e(p) as txt "  sieve = " as res e(psieve)
    di as txt "Identification: `e(ident)'"
    local bt "with sieve bias terms"
    if (!e(bias)) local bt "variance-only (no bias terms)"
    di as txt "Bootstrap: AR-sieve, B = " as res e(reps) as txt ", `bt'"
    local rl "MSE-optimal estimator averaging (CPV eq. 2.5)"
    if ("`e(rule)'" == "r2")  local rl "R2 model averaging (CPV eq. 2.10)"
    if ("`e(rule)'" == "tlp") local rl "targeted LP (Nemtyrev-Boldea eq. 20)"
    di as txt "Weight rule: `rl'"
    local cw = e(col_w)
    local cb = e(col_b)
    local cs = e(col_se)
    local z = invnormal(1 - (1 - `lev' / 100) / 2)
    local cil "`lev'% CI, plug-in"
    if (e(cireps) > 0) local cil "`lev'% CI, bootstrap"
    di as txt "{hline 78}"
    di as txt "    h {c |}" _col(13) "LP" _col(23) "VAR" _col(29) "w(LP)" ///
        _col(37) "Averaged" _col(51) "s.e." _col(58) "`cil'"
    di as txt "{hline 6}{c +}{hline 71}"
    forvalues i = 1/`=`H'+1' {
        local lo = `M'[`i', `cb'] - `z' * `M'[`i', `cs']
        local hi = `M'[`i', `cb'] + `z' * `M'[`i', `cs']
        if (e(cireps) > 0) {
            local lo = `M'[`i', 17]
            local hi = `M'[`i', 18]
        }
        di as txt %5.0f `M'[`i', 1] " {c |}" as res %9.4f `M'[`i', 2] " " %9.4f `M'[`i', 3] ///
            "  " %5.3f `M'[`i', `cw'] "  " %9.4f `M'[`i', `cb'] "  " %9.4f `M'[`i', `cs'] ///
            "  " %8.4f `lo' " " %8.4f `hi'
    }
    di as txt "{hline 78}"
    di
    di as txt "Weight on LP and averaged IRF under each rule"
    di as txt "{hline 66}"
    di as txt "    h {c |}" _col(10) "w_MSE" _col(18) "w_R2" _col(25) "w_TLP" ///
        _col(33) "{c |}" _col(37) "theta_MSE" _col(48) "theta_R2" _col(58) "theta_TLP"
    di as txt "{hline 6}{c +}{hline 25}{c +}{hline 33}"
    forvalues i = 1/`=`H'+1' {
        di as txt %5.0f `M'[`i', 1] " {c |}" as res "  " %5.3f `M'[`i', 4] "  " %5.3f `M'[`i', 9] ///
            "  " %5.3f `M'[`i', 19] as txt "   {c |}" as res " " %9.4f `M'[`i', 5] ///
            "  " %9.4f `M'[`i', 10] "  " %9.4f `M'[`i', 20]
    }
    di as txt "{hline 66}"
    di as txt "w = weight on LP; 1-w on VAR. s.e. = sqrt(V(w,Omega)), Omega from the"
    di as txt "bootstrap (CPV eq. 3.7). All columns are stored in e(irf)."
end

mata:

// ---------------------------------------------------------------- utilities
real matrix _lpavg_lagmat(real matrix Y, real scalar p)
{
    real scalar T, K, j
    real matrix L
    T = rows(Y)
    K = cols(Y)
    L = J(T, K * p, .)
    for (j = 1; j <= p; j = j + 1) {
        L[(j + 1)::T, ((j - 1) * K + 1)::(j * K)] = Y[1::(T - j), .]
    }
    return(L)
}

real scalar _lpavg_ic(real matrix Y, real scalar pmax, real scalar bic)
{
    // AIC (bic=0) or BIC (bic=1) VAR order on a common sample
    real scalar T, K, n, i, best, ic, pp
    real matrix L, X, B, U
    real colvector idx
    T = rows(Y)
    K = cols(Y)
    L = _lpavg_lagmat(Y, pmax)
    idx = ((pmax + 1)::T)
    n = rows(idx)
    best = .
    pp = 1
    for (i = 1; i <= pmax; i = i + 1) {
        X = J(n, 1, 1), L[idx, 1::(K * i)]
        B = invsym(quadcross(X, X)) * quadcross(X, Y[idx, .])
        U = Y[idx, .] - X * B
        ic = ln(det(quadcross(U, U) / n))
        if (bic) ic = ic + ln(n) * i * K * K / n
        else ic = ic + 2 * i * K * K / n
        if (ic < best) {
            best = ic
            pp = i
        }
    }
    return(pp)
}

void _lpavg_varols(real matrix Y, real scalar p, real colvector c, real matrix B, real matrix U)
{
    real colvector idx
    real matrix L, X, BB
    L = _lpavg_lagmat(Y, p)
    idx = ((p + 1)::rows(Y))
    X = J(rows(idx), 1, 1), L[idx, .]
    BB = invsym(quadcross(X, X)) * quadcross(X, Y[idx, .])
    c = BB[1, .]'
    B = BB[2::rows(BB), .]
    U = Y[idx, .] - X * BB
}

real rowvector _lpavg_irfpath(real matrix B, real scalar K, real scalar p, real colvector bvec,
    real scalar r, real scalar H)
{
    // theta_h = e_r' Psi_h bvec, h = 0..H, from VAR slope block B ((K p) x K)
    real matrix A, Ah
    real rowvector th
    real scalar h
    A = J(K * p, K * p, 0)
    A[1::K, .] = B'
    if (p > 1) A[(K + 1)::(K * p), 1::(K * (p - 1))] = I(K * (p - 1))
    th = J(1, H + 1, .)
    Ah = I(K * p)
    for (h = 0; h <= H; h = h + 1) {
        th[h + 1] = (Ah[r, 1::K] * bvec)
        Ah = Ah * A
    }
    return(th)
}

// ---------------------------------------------------------------- LP and VAR on one data set
// Y: T x K system; zv: T x 1 instrument (or J(0,1,.)); out: thL, thV (1 x H+1), R2L (1 x H+1), R2V
void _lpavg_fit(real matrix Y, real colvector zv, real scalar r, real scalar s, real scalar p,
    real scalar H, real scalar useiv, real rowvector thL, real rowvector thV,
    real rowvector R2L, real scalar R2V)
{
    real scalar T, K, h, n, ssr, tss
    real colvector idx, yl, ee, bb, zz
    real matrix L, X, Z, B, U, Sg, P, XZ, iZZ
    real colvector c, bvec
    T = rows(Y)
    K = cols(Y)
    L = _lpavg_lagmat(Y, p)
    // ---- VAR(p) by OLS
    _lpavg_varols(Y, p, c, B, U)
    n = rows(U)
    yl = Y[((p + 1)::T), r]
    tss = quadcross(yl :- mean(yl), yl :- mean(yl))
    R2V = 1 - quadcross(U[., r], U[., r]) / tss
    if (useiv) {
        zz = zv[((p + 1)::T)]
        zz = zz :- mean(zz)
        bvec = quadcross(U, zz) / quadcross(U[., s], zz)
    }
    else {
        Sg = quadcross(U, U) / n
        P = cholesky(Sg)
        bvec = P[., s] / P[s, s]
    }
    thV = _lpavg_irfpath(B, K, p, bvec, r, H)
    // ---- LP by OLS (recursive: controls = contemporaneous vars ordered before impulse + lags)
    thL = J(1, H + 1, .)
    R2L = J(1, H + 1, .)
    for (h = 0; h <= H; h = h + 1) {
        idx = ((p + 1)::(T - h))
        yl = Y[idx :+ h, r]
        if (useiv) {
            X = J(rows(idx), 1, 1), Y[idx, s], L[idx, .]
            Z = J(rows(idx), 1, 1), zv[idx], L[idx, .]
            iZZ = invsym(quadcross(Z, Z))
            XZ = quadcross(X, Z)
            bb = invsym(XZ * iZZ * XZ') * (XZ * iZZ * quadcross(Z, yl))
            thL[h + 1] = bb[2]
        }
        else {
            X = J(rows(idx), 1, 1), Y[idx, s]
            if (s > 1) X = X, Y[idx, 1::(s - 1)]
            X = X, L[idx, .]
            bb = invsym(quadcross(X, X)) * quadcross(X, yl)
            thL[h + 1] = bb[2]
        }
        ee = yl - X * bb
        ssr = quadcross(ee, ee)
        tss = quadcross(yl :- mean(yl), yl :- mean(yl))
        R2L[h + 1] = 1 - ssr / tss
    }
}

// ---------------------------------------------------------------- AR-sieve bootstrap moments
// returns weight w (1 x H+1) and bootstrap moments VL, VV, C, bL, bV
void _lpavg_weights(real matrix Y, real colvector zv, real scalar r, real scalar s, real scalar p,
    real scalar H, real scalar useiv, real scalar psv, real scalar reps, real scalar burn,
    real scalar bias, real rowvector w, real rowvector VL, real rowvector VV, real rowvector C,
    real rowvector bL, real rowvector bV)
{
    real matrix Ysys, Bs, U, Ys, DL, DV, Sg, P
    real colvector cs, bvec, zs
    real rowvector thT, tL, tV, R2L, mL, mV, a, d, f, den
    real scalar T, K, Ks, b, t, j, R2V, h, n
    T = rows(Y)
    K = cols(Y)
    Ysys = Y
    if (useiv) Ysys = Y, zv
    Ks = cols(Ysys)
    _lpavg_varols(Ysys, psv, cs, Bs, U)
    U = U :- mean(U)
    n = rows(U)
    // sieve pseudo-truth with the same identification and normalisation
    if (useiv) {
        bvec = quadcross(U, U[., Ks]) / quadcross(U[., s], U[., Ks])
    }
    else {
        Sg = quadcross(U, U) / n
        P = cholesky(Sg)
        bvec = P[., s] / P[s, s]
    }
    thT = _lpavg_irfpath(Bs, Ks, psv, bvec, r, H)
    DL = J(reps, H + 1, .)
    DV = J(reps, H + 1, .)
    for (b = 1; b <= reps; b = b + 1) {
        Ys = J(T + burn, Ks, 0)
        for (t = 1; t <= psv; t = t + 1) {
            Ys[t, .] = mean(Ysys)
        }
        for (t = psv + 1; t <= T + burn; t = t + 1) {
            Ys[t, .] = cs' + U[ceil(n * runiform(1, 1)), .]
            for (j = 1; j <= psv; j = j + 1) {
                Ys[t, .] = Ys[t, .] + Ys[t - j, .] * Bs[((j - 1) * Ks + 1)::(j * Ks), .]
            }
        }
        Ys = Ys[(burn + 1)::(T + burn), .]
        zs = J(0, 1, .)
        if (useiv) zs = Ys[., Ks]
        _lpavg_fit(Ys[., 1::K], zs, r, s, p, H, useiv, tL, tV, R2L, R2V)
        DL[b, .] = tL
        DV[b, .] = tV
    }
    mL = mean(DL)
    mV = mean(DV)
    VL = mean((DL :- mL):^2)
    VV = mean((DV :- mV):^2)
    C = mean((DL :- mL) :* (DV :- mV))
    bL = mL - thT
    bV = mV - thT
    if (!bias) {
        bL = J(1, H + 1, 0)
        bV = J(1, H + 1, 0)
    }
    a = VL + bL:^2
    d = VV + bV:^2
    f = C + bL :* bV
    den = a + d - 2 * f
    w = J(1, H + 1, .5)
    for (h = 1; h <= H + 1; h = h + 1) {
        // safeguard: degenerate moments (e.g. h = 0, where LP = VAR by construction) -> w = .5
        if (a[h] + d[h] <= 1e-20) continue
        if (den[h] > 1e-12 * (a[h] + d[h]) & den[h] > 0) {
            w[h] = (d[h] - f[h]) / den[h]
            if (w[h] < 0) w[h] = 0
            if (w[h] > 1) w[h] = 1
        }
    }
}

real scalar _lpavg_quant(real colvector x, real scalar a)
{
    real colvector y
    real scalar n, k
    y = sort(select(x, x :< .), 1)
    n = rows(y)
    if (n == 0) return(.)
    k = ceil(a * n)
    if (k < 1) k = 1
    if (k > n) k = n
    return(y[k])
}

// ---------------------------------------------------------------- driver
void _lpavg_main(string scalar vars, string scalar ivv, string scalar tous, real scalar r,
    real scalar s, real scalar H, real scalar p, real scalar smax, real scalar reps,
    real scalar cireps, real scalar burn, real scalar useiv, real scalar bias,
    real scalar lev, real scalar wcode, string scalar outname)
{
    real matrix Y, M, Ysys, Bw, Uw, Yb, D
    real colvector zv, cw, eta, zb
    real rowvector thL, thV, R2L, w, VL, VV, C, bL, bV, wM, thE, thM, se, seM
    real rowvector wb, VLb, VVb, Cb, bLb, bVb, tLb, tVb, R2Lb, wT, thT, seT, wsel, thsel, wx
    real scalar T, K, R2V, zc, psv, b, t, j, Ks, R2Vb, h, dl
    Y = st_data(., vars, tous)
    T = rows(Y)
    K = cols(Y)
    zv = J(0, 1, .)
    if (useiv) zv = st_data(., ivv, tous)
    Ysys = Y
    if (useiv) Ysys = Y, zv
    psv = _lpavg_ic(Ysys, smax, 1)
    st_local("psieve", strofreal(psv))
    _lpavg_fit(Y, zv, r, s, p, H, useiv, thL, thV, R2L, R2V)
    _lpavg_weights(Y, zv, r, s, p, H, useiv, psv, reps, burn, bias, w, VL, VV, C, bL, bV)
    thE = w :* thL + (1 :- w) :* thV
    se = _lpavg_se(w, VL, VV, C)
    wM = _lpavg_wr2(R2L, R2V)
    thM = wM :* thL + (1 :- wM) :* thV
    seM = _lpavg_se(wM, VL, VV, C)
    wT = _lpavg_wtlp(thL, thV, VL, C)
    thT = wT :* thL + (1 :- wT) :* thV
    seT = _lpavg_se(wT, VL, VV, C)
    wsel = w
    if (wcode == 2) wsel = wM
    if (wcode == 3) wsel = wT
    thsel = wsel :* thL + (1 :- wsel) :* thV
    zc = invnormal(1 - (1 - lev / 100) / 2)
    M = J(H + 1, 21, .)
    M[., 1] = (0::H)
    M[., 2] = thL'
    M[., 3] = thV'
    M[., 4] = w'
    M[., 5] = thE'
    M[., 6] = se'
    M[., 7] = (thE - zc * se)'
    M[., 8] = (thE + zc * se)'
    M[., 9] = wM'
    M[., 10] = thM'
    M[., 11] = seM'
    M[., 12] = sqrt(VL)'
    M[., 13] = sqrt(VV)'
    M[., 14] = bL'
    M[., 15] = bV'
    M[., 16] = R2L'
    M[., 19] = wT'
    M[., 20] = thT'
    M[., 21] = seT'
    if (cireps > 0) {
        // nested wild (Rademacher) VAR-sieve bootstrap, eq. (3.9)
        Ks = cols(Ysys)
        _lpavg_varols(Ysys, psv, cw, Bw, Uw)
        D = J(cireps, H + 1, .)
        for (b = 1; b <= cireps; b = b + 1) {
            eta = 2 * (runiform(rows(Uw), 1) :> .5) :- 1
            Yb = Ysys
            for (t = psv + 1; t <= T; t = t + 1) {
                Yb[t, .] = cw' + eta[t - psv] * Uw[t - psv, .]
                for (j = 1; j <= psv; j = j + 1) {
                    Yb[t, .] = Yb[t, .] + Yb[t - j, .] * Bw[((j - 1) * Ks + 1)::(j * Ks), .]
                }
            }
            zb = J(0, 1, .)
            if (useiv) zb = Yb[., Ks]
            _lpavg_fit(Yb[., 1::K], zb, r, s, p, H, useiv, tLb, tVb, R2Lb, R2Vb)
            _lpavg_weights(Yb[., 1::K], zb, r, s, p, H, useiv, psv, reps, burn, bias, wb, VLb, VVb, Cb, bLb, bVb)
            // recompute the chosen rule on the pseudo-sample (whole statistic replicated)
            wx = wb
            if (wcode == 2) wx = _lpavg_wr2(R2Lb, R2Vb)
            if (wcode == 3) wx = _lpavg_wtlp(tLb, tVb, VLb, Cb)
            D[b, .] = abs(wx :* tLb + (1 :- wx) :* tVb - thsel)
        }
        for (h = 1; h <= H + 1; h = h + 1) {
            dl = _lpavg_quant(D[., h], lev / 100)
            M[h, 17] = thsel[h] - dl
            M[h, 18] = thsel[h] + dl
        }
    }
    st_matrix(outname, M)
    st_matrixcolstripe(outname, (J(21, 1, ""), ("h" \ "b_lp" \ "b_var" \ "w_mse" \ "b_mse" \
        "se_mse" \ "lo_mse" \ "hi_mse" \ "w_r2" \ "b_r2" \ "se_r2" \ "se_lp" \ "se_var" \
        "bias_lp" \ "bias_var" \ "r2_lp" \ "blo" \ "bhi" \ "w_tlp" \ "b_tlp" \ "se_tlp")))
    st_matrixrowstripe(outname, (J(H + 1, 1, ""), strofreal((0::H))))
}

real rowvector _lpavg_se(real rowvector w, real rowvector VL, real rowvector VV, real rowvector C)
{
    // plug-in standard error sqrt(V_h(w, Omega)), CPV eq. (3.7)
    real rowvector v
    v = (w:^2) :* VL + ((1 :- w):^2) :* VV + (2 * w :* (1 :- w)) :* C
    v = v :* (v :> 0)
    return(sqrt(v))
}

real rowvector _lpavg_wr2(real rowvector R2L, real scalar R2V)
{
    // R2-based model-averaging weight on LP, CPV eq. (2.10), clipped to [0,1]
    real rowvector wM
    real scalar h
    wM = R2L :/ (R2L :+ R2V)
    for (h = 1; h <= cols(wM); h = h + 1) {
        if (wM[h] >= .) wM[h] = .5
        if (wM[h] < 0) wM[h] = 0
        if (wM[h] > 1) wM[h] = 1
    }
    return(wM)
}

real rowvector _lpavg_wtlp(real rowvector thL, real rowvector thV, real rowvector VL, real rowvector C)
{
    // targeted-LP weight on LP, Nemtyrev & Boldea (2026) Theorem 4 eq. (20):
    // v_h = max{1 - (Sigma_LP - Sigma_COV)/(T (b_LP - b_VAR)^2), 0}; the T's cancel
    // with bootstrap (finite-sample) moments. v is a ridge weight, so it is capped at 1.
    real rowvector v
    real scalar h, dd
    v = J(1, cols(thL), 0)
    for (h = 1; h <= cols(thL); h = h + 1) {
        dd = (thL[h] - thV[h]) * (thL[h] - thV[h])
        // LP = VAR (e.g. h = 0): criterion (19) is increasing in v, so v = 0
        if (dd > 1e-14 * (thL[h] * thL[h] + thV[h] * thV[h] + 1e-300)) {
            v[h] = 1 - (VL[h] - C[h]) / dd
            if (v[h] < 0) v[h] = 0
            if (v[h] > 1) v[h] = 1
        }
    }
    return(v)
}
end
