*! xtpvarqml 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! Fixed-effects quasi maximum likelihood (FE-QML) estimation of a short panel VAR(1)
*! Binder, Hsiao & Pesaran (2005, Econometric Theory 21:795-837); for one variable this is the
*! transformed likelihood estimator of Hsiao, Pesaran & Tahmiscioglu (2002).
*
*  Step -> equation map (Binder, Hsiao & Pesaran 2005, Section 4)
*   (4.1) Dw_it = Phi Dw_i,t-1 + De_it, t = 2..T          (fixed effects removed by differencing)
*   (4.2) Dw_i1 ~ (0, C), Cov(Dw_i1, De_i2) = -Omega            (assumption F1)
*   Dh_i = (Dw_i1', De_i2', ..., De_iT')' = R Dw_i, |R| = 1
*   (4.3) Var(Dh_i) = block tridiagonal: C in block (1,1), 2 Omega on the other diagonal blocks,
*         -Omega on the first off-diagonal blocks
*   (4.4) loglik = -mNT/2 log(2pi) - N/2 log|S| - 1/2 sum_i Dh_i' S^-1 Dh_i, maximised over
*         (vec Phi, chol Omega, chol C); Prop. 4.1 sandwich H^-1 G H^-1 (vce(robust), default)
*   Remark 4.3: time effects g_t estimated by the cross-section means of Dw_it (timeeffects)

program define xtpvarqml, eclass sortpreserve
    version 15.0
    if replay() {
        if ("`e(cmd)'" != "xtpvarqml") error 301
        syntax [, Level(cilevel)]
        _xtpvq_display, level(`level')
        exit
    }
    syntax varlist(min=1 numeric) [if] [in] [, TIMEeffects VCE(string) IRF(integer 10) ///
        IRFReps(integer 500) SEED(string) Level(cilevel) ITERate(integer 300) NOTABle NOLOG ]

    local m : word count `varlist'
    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "xtpvarqml requires panel data: xtset panelvar timevar"
        exit 459
    }
    local vce = lower(strtrim("`vce'"))
    if ("`vce'" == "" | substr("`vce'", 1, 3) == "rob") local vce "robust"
    if (!inlist("`vce'", "robust", "oim")) {
        di as err "vce() must be robust or oim"
        exit 198
    }
    if (`irf' < 1) local irf = 1

    marksample touse
    sort `ivar' `tvar'
    // ---- balanced, common span: keep units observed at every period of the longest span
    tempvar cnt tmin tmax
    qui bysort `ivar': egen long `cnt' = total(`touse')
    qui bysort `ivar': egen double `tmin' = min(cond(`touse', `tvar', .))
    qui bysort `ivar': egen double `tmax' = max(cond(`touse', `tvar', .))
    sort `ivar' `tvar'
    qui su `cnt' if `touse', meanonly
    local Tp1 = r(max)
    qui count if `touse'
    local Nobs0 = r(N)
    qui replace `touse' = 0 if `cnt' != `Tp1' | (`tmax' - `tmin' + 1) != `Tp1'
    qui su `tmin' if `touse', meanonly
    if (r(min) != r(max)) {
        di as err "xtpvarqml needs a common time span for all units (the likelihood is over t = 0..T)"
        exit 459
    }
    local T = `Tp1' - 1
    if (`T' < 2) {
        di as err "at least three time periods (T >= 2 differences) are required"
        exit 2001
    }
    qui count if `touse'
    local Nobs = r(N)
    local dropped = `Nobs0' - `Nobs'
    tempvar first
    qui su `tmin' if `touse', meanonly
    qui gen byte `first' = `touse' & `tvar' == r(min)
    qui count if `first'
    local N = r(N)

    // ---- first differences t = 1..T
    local dl ""
    foreach v of local varlist {
        tempvar d
        qui gen double `d' = D.`v' if `touse'
        local dl "`dl' `d'"
    }
    tempvar dsel
    qui gen byte `dsel' = `touse' & !`first'

    if ("`seed'" != "") set seed `seed'
    local vcode = ("`vce'" == "robust")
    local te = ("`timeeffects'" != "")
    local qui = ("`nolog'" != "")
    mata: _xtpvq_main("`dl'", "`dsel'", `N', `T', `m', `te', `vcode', `iterate', `irf', `irfreps', `level', `qui')

    // ---- post
    tempname b V Om C eig irfm irflo irfhi oirf oirflo oirfhi
    matrix `b' = r(b)
    matrix `V' = r(V)
    matrix `Om' = r(Omega)
    matrix `C' = r(C)
    matrix `eig' = r(eig)
    matrix `irfm' = r(irf)
    matrix `irflo' = r(irf_lo)
    matrix `irfhi' = r(irf_hi)
    matrix `oirf' = r(oirf)
    matrix `oirflo' = r(oirf_lo)
    matrix `oirfhi' = r(oirf_hi)
    local ll = r(ll)
    local conv = r(converged)
    local iters = r(iterations)
    local names ""
    foreach e of local varlist {
        foreach v of local varlist {
            local names "`names' `e':L.`v'"
        }
    }
    matrix colnames `b' = `names'
    matrix rownames `V' = `names'
    matrix colnames `V' = `names'
    matrix rownames `Om' = `varlist'
    matrix colnames `Om' = `varlist'
    matrix rownames `C' = `varlist'
    matrix colnames `C' = `varlist'
    local inames ""
    foreach r of local varlist {
        foreach s of local varlist {
            local inames "`inames' `r':`s'"
        }
    }
    foreach M in irfm irflo irfhi oirf oirflo oirfhi {
        matrix colnames ``M'' = `inames'
    }
    qui replace `touse' = 0 if `first'
    ereturn post `b' `V', esample(`touse') obs(`Nobs')
    ereturn matrix Omega = `Om'
    ereturn matrix C = `C'
    ereturn matrix eig = `eig'
    ereturn matrix irf = `irfm'
    ereturn matrix irf_lo = `irflo'
    ereturn matrix irf_hi = `irfhi'
    ereturn matrix oirf = `oirf'
    ereturn matrix oirf_lo = `oirflo'
    ereturn matrix oirf_hi = `oirfhi'
    ereturn scalar N_g = `N'
    ereturn scalar T = `T'
    ereturn scalar m = `m'
    ereturn scalar ll = `ll'
    ereturn scalar k = `m' * `m' + `m' * (`m' + 1)
    ereturn scalar converged = `conv'
    ereturn scalar iterations = `iters'
    ereturn scalar dropped = `dropped'
    ereturn scalar irf_h = `irf'
    ereturn scalar irf_reps = `irfreps'
    ereturn scalar level = `level'
    ereturn local depvar "`varlist'"
    ereturn local timeeffects "`timeeffects'"
    ereturn local vce "`vce'"
    ereturn local vcetype = cond("`vce'" == "robust", "Robust", "OIM")
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local title "FE-QML panel VAR(1)"
    ereturn local cmdline "xtpvarqml `0'"
    ereturn local cmd "xtpvarqml"
    if ("`notable'" == "") _xtpvq_display, level(`level')
end

program define _xtpvq_display
    syntax [, Level(cilevel)]
    local lab "FE-QML panel VAR(1)"
    if (e(m) == 1) local lab "FE-QML panel AR(1) (transformed likelihood)"
    di
    di as txt "{bf:`lab'}" _col(52) "Number of obs   = " as res %10.0fc e(N)
    di as txt "Binder, Hsiao & Pesaran (2005), eq. (4.4)" _col(52) "Number of units = " as res %10.0fc e(N_g)
    di as txt "Panel: " as res "`e(ivar)'" as txt "   time: " as res "`e(tvar)'" _col(52) as txt "T (differences) = " as res %10.0f e(T)
    di as txt "Log likelihood = " as res %14.4f e(ll) _col(52) as txt "Parameters      = " as res %10.0f e(k)
    if ("`e(timeeffects)'" != "") di as txt "Time effects removed (Remark 4.3)"
    if (e(converged) != 1) di as err "Warning: the optimizer did not converge"
    if (e(dropped) > 0) di as txt "Note: " as res e(dropped) as txt " observations of incomplete units were dropped (balanced panel needed)."
    local zc = invnormal(1 - (1 - `level' / 100) / 2)
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local m = e(m)
    local vars "`e(depvar)'"
    di as txt "{hline 14}{c TT}{hline 63}"
    di as txt %13s "" " {c |}" %10s "Coef." %10s "`e(vcetype)'" %7s "z" %7s "P>|z|" "  [`level'% conf. interval]"
    di as txt %13s "" " {c |}" %10s "" %10s "Std. err."
    local j = 0
    forvalues r = 1/`m' {
        local e : word `r' of `vars'
        di as txt "{hline 14}{c +}{hline 63}"
        di as res %-13s abbrev("`e'", 13) as txt " {c |}"
        forvalues s = 1/`m' {
            local j = `j' + 1
            local v : word `s' of `vars'
            local bb = `b'[1, `j']
            local se = sqrt(`V'[`j', `j'])
            local z = `bb' / `se'
            local pv = 2 * normal(-abs(`z'))
            local st ""
            if (`pv' < 0.10) local st "*"
            if (`pv' < 0.05) local st "**"
            if (`pv' < 0.01) local st "***"
            di as txt %13s abbrev("L.`v'", 13) " {c |}" as res %10.6f `bb' %10.6f `se' %7.2f `z' %7.3f `pv' %11.6f `bb' - `zc' * `se' %11.6f `bb' + `zc' * `se' as txt " `st'"
        }
    }
    di as txt "{hline 14}{c BT}{hline 63}"
    tempname eig
    matrix `eig' = e(eig)
    local mx = 0
    local el ""
    forvalues r = 1/`m' {
        local md = `eig'[`r', 3]
        if (`md' > `mx') local mx = `md'
        local ef : di %6.3f `md'
        local el "`el' `ef'"
    }
    di as txt "Moduli of the eigenvalues of Phi:" as res "`el'"
    if (`mx' < 1) di as txt "All moduli are below one: the estimated VAR is stable."
    else di as txt "A modulus is at or above one: unit or explosive root (allowed: Remark 4.1)."
    di as txt "Std. errors: " cond("`e(vce)'" == "robust", "sandwich H^-1 G H^-1 (Prop. 4.1)", "inverse Hessian (normal errors)")
    di as txt "*** p<0.01, ** p<0.05, * p<0.10."
end

mata:

real matrix _xtpvq_ltri(real rowvector p, real scalar m)
{
    real matrix L
    real scalar r, c, k
    L = J(m, m, 0)
    k = 0
    for (c = 1; c <= m; c = c + 1) {
        for (r = c; r <= m; r = r + 1) {
            k = k + 1
            L[r, c] = p[k]
        }
    }
    return(L)
}

real rowvector _xtpvq_vechl(real matrix L)
{
    real rowvector p
    real scalar r, c, m
    m = rows(L)
    p = J(1, 0, .)
    for (c = 1; c <= m; c = c + 1) {
        for (r = c; r <= m; r = r + 1) {
            p = p, L[r, c]
        }
    }
    return(p)
}

real matrix _xtpvq_S(real matrix Om, real matrix C, real scalar m, real scalar T)
{
    real matrix S
    real scalar t, a, b
    S = J(m * T, m * T, 0)
    S[|1, 1 \ m, m|] = C
    for (t = 2; t <= T; t = t + 1) {
        a = (t - 1) * m + 1
        b = t * m
        S[|a, a \ b, b|] = 2 * Om
        S[|a - m, a \ b - m, b|] = -Om
        S[|a, a - m \ b, b - m|] = -Om
    }
    return(S)
}

real matrix _xtpvq_DH(real matrix DW, real matrix Phi, real scalar m, real scalar T)
{
    real matrix DH
    real scalar t, a, b
    DH = DW
    for (t = 2; t <= T; t = t + 1) {
        a = (t - 1) * m + 1
        b = t * m
        DH[|1, a \ rows(DW), b|] = DW[|1, a \ rows(DW), b|] - DW[|1, a - m \ rows(DW), b - m|] * Phi'
    }
    return(DH)
}

void _xtpvq_lf(real scalar todo, real rowvector p, real matrix DW, real scalar m, real scalar T,
               real colvector v, real matrix g, real matrix H)
{
    real matrix Phi, Om, C, S, L, Z, DH, LO, LC
    real scalar q2, ld, c0, N
    real rowvector pp
    N = rows(DW)
    q2 = m * (m + 1) / 2
    Phi = rowshape(p[|1 \ m * m|], m)
    pp = p[|m * m + 1 \ m * m + q2|]
    LO = _xtpvq_ltri(pp, m)
    pp = p[|m * m + q2 + 1 \ m * m + 2 * q2|]
    LC = _xtpvq_ltri(pp, m)
    Om = LO * LO'
    C = LC * LC'
    S = _xtpvq_S(Om, C, m, T)
    L = cholesky(S)
    if (hasmissing(L)) {
        v = J(N, 1, .)
        return
    }
    ld = 2 * quadsum(log(diagonal(L)))
    DH = _xtpvq_DH(DW, Phi, m, T)
    Z = solvelower(L, DH')
    c0 = -0.5 * m * T * log(2 * pi()) - 0.5 * ld
    v = J(N, 1, c0) - 0.5 * colsum(Z :* Z)'
}

// column quantiles (type 7, linear interpolation)
real rowvector _xtpvq_q(real matrix D, real scalar q)
{
    real rowvector out
    real colvector c
    real scalar j, n, hpos, lo
    n = rows(D)
    out = J(1, cols(D), .)
    for (j = 1; j <= cols(D); j = j + 1) {
        c = sort(D[., j], 1)
        hpos = (n - 1) * q + 1
        lo = floor(hpos)
        out[j] = c[n]
        if (lo < n) {
            out[j] = c[lo] + (hpos - lo) * (c[lo + 1] - c[lo])
        }
    }
    return(out)
}

void _xtpvq_main(string scalar dl, string scalar sel, real scalar N, real scalar T, real scalar m,
                 real scalar te, real scalar vrob, real scalar maxit, real scalar hz,
                 real scalar reps, real scalar lev, real scalar quiet)
{
    real matrix D, DW, Vk, X, Y, B, E, Om0, C0, Phi, Om, C, V, Vp, P, Ph, ev, IR, OI, LO, LC, R
    real matrix IRlo, IRhi, OIlo, OIhi, Dr, Draws, OIdraws, Bd
    real rowvector p0, p, rr
    real colvector mu
    real scalar k, t, a, b, q2, h, j, cv, rc
    transmorphic S
    complex rowvector lam

    D = st_data(., dl, sel)
    // reshape: unit rows, blocks of m columns per period t = 1..T
    DW = J(N, m * T, .)
    for (k = 1; k <= m; k = k + 1) {
        Vk = colshape(D[., k], T)
        for (t = 1; t <= T; t = t + 1) {
            DW[., (t - 1) * m + k] = Vk[., t]
        }
    }
    if (te) {
        // Remark 4.3: g_t = cross-section mean of Dw_it
        mu = mean(DW)'
        DW = DW - J(N, 1, mu')
    }
    // starting values: pooled least squares of Dw_t on Dw_{t-1}
    X = J(0, m, .)
    Y = J(0, m, .)
    for (t = 2; t <= T; t = t + 1) {
        a = (t - 1) * m + 1
        b = t * m
        Y = Y \ DW[|1, a \ N, b|]
        X = X \ DW[|1, a - m \ N, b - m|]
    }
    B = qrsolve(X, Y)
    Phi = B'
    E = Y - X * B
    Om0 = quadcross(E, E) / rows(E) / 2
    C0 = quadcross(DW[|1, 1 \ N, m|], DW[|1, 1 \ N, m|]) / N
    C0 = C0 + Om0
    q2 = m * (m + 1) / 2
    p0 = rowshape(Phi, 1), _xtpvq_vechl(cholesky(Om0)), _xtpvq_vechl(cholesky(C0))

    S = optimize_init()
    optimize_init_evaluator(S, &_xtpvq_lf())
    optimize_init_evaluatortype(S, "gf0")
    optimize_init_argument(S, 1, DW)
    optimize_init_argument(S, 2, m)
    optimize_init_argument(S, 3, T)
    optimize_init_params(S, p0)
    optimize_init_conv_maxiter(S, maxit)
    optimize_init_technique(S, "nr")
    if (quiet) optimize_init_tracelevel(S, "none")
    optimize_init_conv_warning(S, "off")
    rc = _optimize(S)
    if (rc != 0) {
        errprintf("optimization failed: %s\n", optimize_result_errortext(S))
        exit(error(430))
    }
    p = optimize_result_params(S)
    cv = optimize_result_converged(S)
    V = optimize_result_V_oim(S)
    if (vrob) {
        V = optimize_result_V_robust(S)
    }
    Vp = V[|1, 1 \ m * m, m * m|]
    Phi = rowshape(p[|1 \ m * m|], m)
    LO = _xtpvq_ltri(p[|m * m + 1 \ m * m + q2|], m)
    LC = _xtpvq_ltri(p[|m * m + q2 + 1 \ m * m + 2 * q2|], m)
    Om = LO * LO'
    C = LC * LC'

    // eigenvalues of Phi (moduli)
    lam = eigenvalues(Phi)
    ev = Re(lam)', Im(lam)', abs(lam)'

    // impulse responses: Psi_h = Phi^h, orthogonalised Psi_h P with P = chol(Omega)
    P = cholesky(Om)
    IR = J(hz + 1, m * m, .)
    OI = IR
    Ph = I(m)
    for (h = 0; h <= hz; h = h + 1) {
        IR[h + 1, .] = rowshape(Ph, 1)
        OI[h + 1, .] = rowshape(Ph * P, 1)
        Ph = Ph * Phi
    }
    // pointwise bands: draws of vec(Phi) from N(phi_hat, V_phi), Omega held at its estimate
    IRlo = J(hz + 1, m * m, .)
    IRhi = IRlo
    OIlo = IRlo
    OIhi = IRlo
    if (reps > 1) {
        R = cholesky(Vp)
        if (!hasmissing(R)) {
            Draws = J(reps, (hz + 1) * m * m, .)
            OIdraws = Draws
            for (j = 1; j <= reps; j = j + 1) {
                rr = rowshape(Phi, 1) + (R * rnormal(m * m, 1, 0, 1))'
                Bd = rowshape(rr, m)
                Ph = I(m)
                for (h = 0; h <= hz; h = h + 1) {
                    Draws[|j, h * m * m + 1 \ j, (h + 1) * m * m|] = rowshape(Ph, 1)
                    OIdraws[|j, h * m * m + 1 \ j, (h + 1) * m * m|] = rowshape(Ph * P, 1)
                    Ph = Ph * Bd
                }
            }
            Dr = _xtpvq_q(Draws, (1 - lev / 100) / 2)
            IRlo = rowshape(Dr, hz + 1)
            Dr = _xtpvq_q(Draws, 1 - (1 - lev / 100) / 2)
            IRhi = rowshape(Dr, hz + 1)
            Dr = _xtpvq_q(OIdraws, (1 - lev / 100) / 2)
            OIlo = rowshape(Dr, hz + 1)
            Dr = _xtpvq_q(OIdraws, 1 - (1 - lev / 100) / 2)
            OIhi = rowshape(Dr, hz + 1)
        }
    }

    st_matrix("r(b)", rowshape(Phi, 1))
    st_matrix("r(V)", (Vp + Vp') / 2)
    st_matrix("r(Omega)", Om)
    st_matrix("r(C)", C)
    st_matrix("r(eig)", ev)
    st_matrix("r(irf)", IR)
    st_matrix("r(oirf)", OI)
    st_matrix("r(irf_lo)", IRlo)
    st_matrix("r(irf_hi)", IRhi)
    st_matrix("r(oirf_lo)", OIlo)
    st_matrix("r(oirf_hi)", OIhi)
    st_numscalar("r(ll)", optimize_result_value(S))
    st_numscalar("r(converged)", cv)
    st_numscalar("r(iterations)", optimize_result_iterations(S))
}


end
