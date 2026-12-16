*! xtfdls 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! First-difference least squares (FDLS), first-difference GMM (FDGMM) and double-difference
*! least squares (DDLS) for dynamic panels with fixed effects or incidental trends,
*! with the panel unit-root tests of Han & Phillips (2010, Econometric Theory 26:119-151).
*
*  Step -> equation map (Han & Phillips 2010)
*   (3)   2 Dy_t + Dy_{t-1} = rho Dy_{t-1} + eta_t     FDLS = pooled OLS of (3), t = 2..T
*   (6)   se(rho) = sqrt( sum_i (sum_t Dy_{t-1} e_t)^2 ) / sum Dy_{t-1}^2     (robust, fixed T)
*   Thm 2 large-T variance 2(1+rho)/(n T1)                                   vce(asymptotic)
*   S.2.2 FDGMM: IV of (3) with instrument h_t Dy_{t-1}, h = Omega^-1 D (two step),
*         Var = (n D' Omega^-1 D)^-1                                           option gmm
*   (14)-(16) exogenous x: iterate rho = FDLS on z = y - x'b, and b = within regression of
*         y_t - rho y_{t-1} on x_t - rho x_{t-1}                               indepvars
*   (19)  2 D2y_t + D2y_{t-1} = theta D2y_{t-1} + e,  theta = -(1-rho)^2/(3-rho)   option trend
*         theta censored to [-1, 0]; rho = [2 + theta - sqrt(theta^2 - 8 theta)]/2
*   (20)  se(theta) robust; lim W_ols,T (Section 4) for vce(asymptotic)
*   S.5   rho0 = sqrt(n T1)(rho - 1)/2, heteroskedastic version (22), robust (6);
*         rho1 = theta / se(theta); all left-tailed N(0,1)

program define xtfdls, eclass sortpreserve
    version 15.0
    if replay() {
        if ("`e(cmd)'" != "xtfdls") error 301
        syntax [, Level(cilevel)]
        _xtfdls_display, level(`level')
        exit
    }
    syntax varlist(min=1 numeric) [if] [in] [, TRend GMM VCE(string) TDEMean ///
        ITERate(integer 500) TOLerance(real 1e-10) Level(cilevel) NOTABle ]

    gettoken dep xvars : varlist
    local K : word count `xvars'
    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "xtfdls requires panel data: xtset panelvar timevar"
        exit 459
    }
    if ("`trend'" != "" & `K' > 0) {
        di as err "trend cannot be combined with exogenous regressors (Han and Phillips 2010 do not cover that case)"
        exit 198
    }
    if ("`gmm'" != "" & ("`trend'" != "" | `K' > 0)) {
        di as err "gmm is available for the pure AR(1) model only"
        exit 198
    }
    local vce = lower(strtrim("`vce'"))
    if ("`vce'" == "") local vce "robust"
    if (substr("`vce'", 1, 3) == "rob") local vce "robust"
    if (substr("`vce'", 1, 3) == "asy" | "`vce'" == "larget") local vce "asymptotic"
    if (!inlist("`vce'", "robust", "asymptotic")) {
        di as err "vce() must be robust or asymptotic"
        exit 198
    }
    if ("`gmm'" != "" & "`vce'" == "asymptotic") {
        di as err "vce(asymptotic) is not available with gmm"
        exit 198
    }
    local model "fdls"
    if ("`trend'" != "") local model "ddls"
    if ("`gmm'" != "") local model "fdgmm"
    if (`K' > 0) local model "fdlsx"

    marksample touse
    sort `ivar' `tvar'

    // ---- working copies (missing outside the sample, so lags never reach outside it)
    local wl ""
    foreach v in `dep' `xvars' {
        tempvar c
        if ("`tdemean'" != "") {
            tempvar mu
            qui bysort `tvar': egen double `mu' = mean(cond(`touse', `v', .))
            qui gen double `c' = `v' - `mu' if `touse'
            drop `mu'
        }
        else qui gen double `c' = `v' if `touse'
        local wl "`wl' `c'"
    }
    sort `ivar' `tvar'
    gettoken yc xc : wl

    tempvar rows gid x w
    if ("`model'" == "fdls" | "`model'" == "fdgmm") {
        qui gen double `x' = L.D.`yc'
        qui gen double `w' = 2 * D.`yc' + L.D.`yc'
    }
    if ("`model'" == "ddls") {
        qui gen double `x' = L.D2.`yc'
        qui gen double `w' = 2 * D2.`yc' + L.D2.`yc'
    }
    if ("`model'" == "fdlsx") {
        // set A: y_t, y_{t-1}, x_t, x_{t-1} observed (eq. 16); set B adds t-2 (eq. 15)
        local ml "`yc' L.`yc' L2.`yc'"
        foreach c of local xc {
            local ml "`ml' `c' L.`c' L2.`c'"
        }
        local mA "`yc' L.`yc'"
        foreach c of local xc {
            local mA "`mA' `c' L.`c'"
        }
        qui gen byte `rows' = `touse'
        markout `rows' `mA'
        tempvar inB
        qui gen byte `inB' = `rows' & !missing(L2.`yc')
        foreach c of local xc {
            qui replace `inB' = 0 if missing(L2.`c')
        }
        local cols ""
        local k = 0
        foreach v in `yc' `xc' {
            local k = `k' + 1
            forvalues l = 0/2 {
                tempvar v`k'_`l'
                qui gen double `v`k'_`l'' = L`l'.`v' if `rows'
                local cols "`cols' `v`k'_`l''"
            }
        }
    }
    else {
        qui gen byte `rows' = `touse' & !missing(`x', `w')
    }
    qui count if `rows'
    if (r(N) < 3) {
        di as err "too few usable observations: the model needs y_{t-2} (y_{t-3} with trend)"
        exit 2001
    }
    qui egen long `gid' = group(`ivar') if `rows'
    tempvar tix
    qui egen long `tix' = group(`tvar') if `rows'

    // ---- estimation in Mata
    local vcode = ("`vce'" == "asymptotic")
    if ("`model'" == "fdlsx") {
        mata: _xtfdls_exog("`cols'", "`rows'", "`inB'", "`gid'", `K', `iterate', `tolerance', `vcode')
    }
    else {
        local mcode = 1
        if ("`model'" == "fdgmm") local mcode = 2
        if ("`model'" == "ddls") local mcode = 3
        mata: _xtfdls_ar("`x'", "`w'", "`rows'", "`gid'", "`tix'", `mcode', `vcode')
    }

    // ---- post
    tempname b V
    matrix `b' = r(b)
    matrix `V' = r(V)
    if ("`model'" == "ddls") local names "theta"
    else {
        local names "L.`dep'"
        foreach v of local xvars {
            local names "`names' `v'"
        }
    }
    matrix colnames `b' = `names'
    matrix rownames `V' = `names'
    matrix colnames `V' = `names'
    matrix rownames `b' = `dep'
    foreach s in N N_g N_A Tmin Tmax rho se_rho theta se_theta rho0 rho0_het rho0_rob p0 p0_het p0_rob rho1 rho1_asy p1 p1_asy iter converged censored {
        tempname s_`s'
        scalar `s_`s'' = r(`s')
    }
    qui replace `touse' = 0 if !`rows'
    ereturn post `b' `V', esample(`touse') depname(`dep')
    foreach s in N N_g Tmin Tmax rho se_rho {
        ereturn scalar `s' = `s_`s''
    }
    if ("`model'" == "fdlsx") {
        ereturn scalar N_within = `s_N_A'
        ereturn scalar iterations = `s_iter'
        ereturn scalar converged = `s_converged'
    }
    if ("`model'" == "fdls" | "`model'" == "fdgmm") {
        foreach s in rho0 rho0_het rho0_rob p0 p0_het p0_rob {
            ereturn scalar `s' = `s_`s''
        }
    }
    if ("`model'" == "ddls") {
        foreach s in theta se_theta rho1 rho1_asy p1 p1_asy censored {
            ereturn scalar `s' = `s_`s''
        }
    }
    ereturn scalar K = `K'
    ereturn scalar level = `level'
    ereturn local model "`model'"
    ereturn local vce "`vce'"
    ereturn local tdemean "`tdemean'"
    ereturn local xvars "`xvars'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local depvar "`dep'"
    ereturn local title "Han-Phillips first-difference estimators"
    ereturn local cmdline "xtfdls `0'"
    ereturn local cmd "xtfdls"
    if ("`notable'" == "") _xtfdls_display, level(`level')
end

program define _xtfdls_display
    syntax [, Level(cilevel)]
    local m "`e(model)'"
    local lab "First-difference least squares (FDLS)"
    local eq "eq. (3), pooled OLS"
    if ("`m'" == "fdgmm") {
        local lab "First-difference GMM (FDGMM), two-step"
        local eq "Section 2.2, h = Omega^-1 D"
    }
    if ("`m'" == "ddls") {
        local lab "Double-difference least squares (DDLS)"
        local eq "incidental trends, eq. (19)"
    }
    if ("`m'" == "fdlsx") {
        local lab "FDLS with exogenous regressors"
        local eq "method of moments, eqs. (15)-(16)"
    }
    di
    di as txt "{bf:`lab'}" _col(52) "Number of obs   = " as res %10.0fc e(N)
    di as txt "Han & Phillips (2010), `eq'" _col(52) "Number of units = " as res %10.0fc e(N_g)
    di as txt "Panel: " as res "`e(ivar)'" as txt "   time: " as res "`e(tvar)'" _col(52) as txt "Rows/unit (min,max) = " as res %3.0f e(Tmin) as txt "," as res %4.0f e(Tmax)
    if ("`m'" == "fdlsx") di as txt "Iterations: " as res e(iterations) as txt cond(e(converged) == 1, " (converged)", " (NOT converged)") _col(52) "Within rows     = " as res %10.0fc e(N_within)
    if ("`e(tdemean)'" != "") di as txt "Time effects removed by cross-sectional demeaning (extension)"
    local zc = invnormal(1 - (1 - `level' / 100) / 2)
    di as txt "{hline 14}{c TT}{hline 63}"
    di as txt %13s abbrev("`e(depvar)'", 13) " {c |}" %10s "Coef." %10s "Std. err." %7s "z" %7s "P>|z|" "  [`level'% conf. interval]"
    di as txt "{hline 14}{c +}{hline 63}"
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local j = 0
    foreach nm of local names {
        local j = `j' + 1
        local bb = `b'[1, `j']
        local se = sqrt(`V'[`j', `j'])
        local z = `bb' / `se'
        local pv = 2 * normal(-abs(`z'))
        local st ""
        if (`pv' < 0.10) local st "*"
        if (`pv' < 0.05) local st "**"
        if (`pv' < 0.01) local st "***"
        local shown "`nm'"
        if ("`m'" == "ddls") local shown "theta"
        di as txt %13s abbrev("`shown'", 13) " {c |}" as res %10.6f `bb' %10.6f `se' %7.2f `z' %7.3f `pv' %11.6f `bb' - `zc' * `se' %11.6f `bb' + `zc' * `se' as txt " `st'"
    }
    if ("`m'" == "ddls") {
        local r = e(rho)
        local sr = e(se_rho)
        di as txt %13s "rho (implied)" " {c |}" as res %10.6f `r' _c
        if (`sr' < .) di as res %10.6f `sr' as txt "  (delta method; theta = -(1-rho)^2/(3-rho))"
        else di as txt "         .  (theta censored at 0: rho = 1)"
    }
    di as txt "{hline 14}{c +}{hline 63}"
    if ("`m'" == "fdls" | "`m'" == "fdgmm") {
        di as txt %13s "Unit root" " {c |}" "  H0: rho = 1 for all i, left-tailed N(0,1)" _col(68) "p-value"
        di as txt %13s "rho0" " {c |}" as res %10.3f e(rho0) as txt "   homoskedastic, sqrt(nT1)(rho - 1)/2" _col(66) as res %9.4f e(p0)
        di as txt %13s "rho0 (22)" " {c |}" as res %10.3f e(rho0_het) as txt "   cross-sectional heteroskedasticity" _col(66) as res %9.4f e(p0_het)
        di as txt %13s "rho0 (6)" " {c |}" as res %10.3f e(rho0_rob) as txt "   robust s.e. of eq. (6)" _col(66) as res %9.4f e(p0_rob)
    }
    if ("`m'" == "ddls") {
        di as txt %13s "Unit root" " {c |}" "  H0: rho = 1 (theta = 0), left-tailed N(0,1)" _col(68) "p-value"
        di as txt %13s "rho1 (20)" " {c |}" as res %10.3f e(rho1) as txt "   theta / se(theta), se of eq. (20)" _col(66) as res %9.4f e(p1)
        di as txt %13s "rho1 large T" " {c |}" as res %10.3f e(rho1_asy) as txt "   theta / sqrt(2/(nT2))" _col(66) as res %9.4f e(p1_asy)
    }
    di as txt "{hline 14}{c BT}{hline 63}"
    local vn "robust, eq. (6): clustered by unit, valid for fixed T"
    if ("`m'" == "ddls") local vn "robust, eq. (20): clustered by unit, valid for fixed T"
    if ("`e(vce)'" == "asymptotic") local vn "large-T formula 2(1+rho)/(nT1)"
    if ("`e(vce)'" == "asymptotic" & "`m'" == "ddls") local vn "large-T formula lim W_ols,T (Section 4)"
    if ("`m'" == "fdgmm") local vn "two-step GMM, (n D'Omega^-1 D)^-1"
    if ("`m'" == "fdlsx") local vn "rho: eq. (6) on z = y - x'b; b: within, clustered"
    if ("`m'" == "fdlsx" & "`e(vce)'" == "asymptotic") local vn "rho: 2(1+rho)/(nT1); b: within, conventional"
    di as txt "Std. errors: `vn'"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10."
    if ("`m'" == "ddls" & e(censored) == 1) di as txt "Note: theta-hat was outside [-1, 0] and has been censored (Section 4)."
end

mata:

// ---- pure AR(1): FDLS (1), FDGMM (2), DDLS (3)
void _xtfdls_ar(string scalar xv, string scalar wv, string scalar sel, string scalar gidv,
                string scalar tixv, real scalar mcode, real scalar vasy)
{
    real colvector x, w, g, tix, e, s, cnt, s2, e2, h, hx, d, ui
    real matrix info, Xm, Em, Om, W
    real scalar n, N, sxx, r, rf, se, j, Tn, rg, vg, th, thc, rho, dr, Vt, cen, k, ph, Wl, sr, q
    real rowvector bk

    st_view(x = ., ., xv, sel)
    st_view(w = ., ., wv, sel)
    st_view(g = ., ., gidv, sel)
    st_view(tix = ., ., tixv, sel)
    info = panelsetup(g, 1)
    n = rows(info)
    N = rows(x)
    cnt = info[., 2] - info[., 1] :+ 1
    sxx = quadcross(x, x)
    r = quadcross(x, w) / sxx
    e = w - r * x
    s = panelsum(x :* e, info)
    se = sqrt(quadcross(s, s)) / sxx
    rf = r

    st_numscalar("r(N)", N)
    st_numscalar("r(N_g)", n)
    st_numscalar("r(Tmin)", min(cnt))
    st_numscalar("r(Tmax)", max(cnt))

    if (mcode == 1 | mcode == 2) {
        // unit-root statistics (Section 5.1)
        st_numscalar("r(rho0)", sqrt(N) * (rf - 1) / 2)
        st_numscalar("r(p0)", normal(sqrt(N) * (rf - 1) / 2))
        // (22): sigma_i^2 from the first differences Dy_t = (w - x)/2 under the null
        s2 = panelsum(((w - x) / 2) :^ 2, info) :/ cnt
        q = 2 * sqrt(quadcolsum(cnt :* s2 :^ 2)) / quadcolsum(cnt :* s2)
        st_numscalar("r(rho0_het)", (rf - 1) / q)
        st_numscalar("r(p0_het)", normal((rf - 1) / q))
        // robust: eq. (6) evaluated at the estimate
        s = panelsum(x :* (w - rf * x), info)
        sr = sqrt(quadcross(s, s)) / sxx
        st_numscalar("r(rho0_rob)", (rf - 1) / sr)
        st_numscalar("r(p0_rob)", normal((rf - 1) / sr))
        if (mcode == 2) {
            // two-step FDGMM (Section 2.2): moments indexed by time position
            Tn = max(tix)
            Xm = J(n, Tn, 0)
            Em = J(n, Tn, 0)
            ui = g
            for (j = 1; j <= N; j = j + 1) {
                Xm[ui[j], tix[j]] = x[j]
                Em[ui[j], tix[j]] = e[j]
            }
            d = colsum(Xm :* Xm)' / n
            W = Xm :* Em
            Om = quadcross(W, W) / n
            h = qrsolve(Om, d)
            hx = h[tix] :* x
            rg = quadcross(hx, w) / quadcross(hx, x)
            e2 = w - rg * x
            for (j = 1; j <= N; j = j + 1) {
                Em[ui[j], tix[j]] = e2[j]
            }
            W = Xm :* Em
            Om = quadcross(W, W) / n
            vg = 1 / (n * (d' * qrsolve(Om, d)))
            r = rg
            se = sqrt(vg)
            e = e2
        } else if (vasy) {
            se = sqrt(2 * (1 + r) / N)
        }
        st_matrix("r(b)", r)
        st_matrix("r(V)", se * se)
        st_numscalar("r(rho)", r)
        st_numscalar("r(se_rho)", se)
        return
    }

    // DDLS (Section 4)
    th = r
    cen = 0
    thc = th
    if (thc > 0) {
        thc = 0
        cen = 1
    }
    if (thc < -1) {
        thc = -1
        cen = 1
    }
    rho = (2 + thc - sqrt(thc * thc - 8 * thc)) / 2
    Vt = se * se
    if (vasy) {
        k = rho
        ph = (4 - k) * (1 + k) / (3 - k)
        bk = J(1, 2, .)
        bk[1] = 2 * (3 - k) + (1 - k)^2 - ((2 - k) + 2 * (1 - k)^2 / (1 + k)) * ph
        bk[2] = -(2 - k) * (1 + (1 - k)^2) + (1 - k)^3 * ph / (1 + k)
        Wl = quadsum(bk :^ 2)
        if (k < 1) {
            Wl = Wl + ((1 - k)^3 * ((1 - k) + k * ph / (1 + k)))^2 / (1 - k * k)
        }
        Wl = (1 + k)^2 * (3 - k)^(-2) * Wl
        Vt = Wl / N
    }
    dr = .
    if (thc < 0) {
        // d rho / d theta = [1 - (theta - 4)/sqrt(theta^2 - 8 theta)]/2
        dr = (1 - (thc - 4) / sqrt(thc * thc - 8 * thc)) / 2
    }
    st_matrix("r(b)", th)
    st_matrix("r(V)", Vt)
    st_numscalar("r(theta)", th)
    st_numscalar("r(se_theta)", sqrt(Vt))
    st_numscalar("r(rho)", rho)
    st_numscalar("r(se_rho)", abs(dr) * sqrt(Vt))
    st_numscalar("r(censored)", cen)
    st_numscalar("r(rho1)", th / se)
    st_numscalar("r(p1)", normal(th / se))
    st_numscalar("r(rho1_asy)", th / sqrt(2 / N))
    st_numscalar("r(p1_asy)", normal(th / sqrt(2 / N)))
}

// ---- exogenous regressors: eqs. (15)-(16), iterated
void _xtfdls_exog(string scalar cols, string scalar selA, string scalar inBv, string scalar gidv,
                  real scalar K, real scalar maxit, real scalar tol, real scalar vasy)
{
    real matrix M, X0, X1, X2, qX, qXd, XX, Sk, V, mX
    real colvector my
    real colvector y0, y1, y2, inB, g, b, bold, z0, z1, z2, xr, wr, qy, qyd, u, s, cnt, eB
    real matrix info, infoB, mB
    real scalar n, NA, NB, it, rho, rold, conv, sxx, se, k, s2u
    real colvector idx, gB

    st_view(M = ., ., cols, selA)
    st_view(inB = ., ., inBv, selA)
    st_view(g = ., ., gidv, selA)
    y0 = M[., 1]
    y1 = M[., 2]
    y2 = M[., 3]
    X0 = J(rows(M), K, .)
    X1 = X0
    X2 = X0
    for (k = 1; k <= K; k = k + 1) {
        X0[., k] = M[., 3 * k + 1]
        X1[., k] = M[., 3 * k + 2]
        X2[., k] = M[., 3 * k + 3]
    }
    info = panelsetup(g, 1)
    n = rows(info)
    NA = rows(y0)
    cnt = info[., 2] - info[., 1] :+ 1
    idx = selectindex(inB :== 1)
    NB = rows(idx)
    gB = g[idx]
    infoB = panelsetup(gB, 1)

    // starting value: within regression of y on x
    mX = panelsum(X0, info) :/ cnt
    my = panelsum(y0, info) :/ cnt
    qXd = X0 - mX[g, .]
    qyd = y0 - my[g]
    b = qrsolve(qXd, qyd)
    rho = 0
    conv = 0
    for (it = 1; it <= maxit; it = it + 1) {
        bold = b
        rold = rho
        z0 = y0[idx] - X0[idx, .] * b
        z1 = y1[idx] - X1[idx, .] * b
        z2 = y2[idx] - X2[idx, .] * b
        xr = z1 - z2
        wr = 2 * (z0 - z1) + xr
        rho = quadcross(xr, wr) / quadcross(xr, xr)
        qX = X0 - rho * X1
        qy = y0 - rho * y1
        mX = panelsum(qX, info) :/ cnt
        my = panelsum(qy, info) :/ cnt
        qXd = qX - mX[g, .]
        qyd = qy - my[g]
        b = qrsolve(qXd, qyd)
        if (max(abs((b - bold) \ (rho - rold))) < tol) {
            conv = 1
            break
        }
    }
    if (it > maxit) it = maxit
    // final quantities at the converged values
    z0 = y0[idx] - X0[idx, .] * b
    z1 = y1[idx] - X1[idx, .] * b
    z2 = y2[idx] - X2[idx, .] * b
    xr = z1 - z2
    wr = 2 * (z0 - z1) + xr
    sxx = quadcross(xr, xr)
    eB = wr - rho * xr
    s = panelsum(xr :* eB, infoB)
    se = sqrt(quadcross(s, s)) / sxx
    if (vasy) se = sqrt(2 * (1 + rho) / NB)
    u = qyd - qXd * b
    XX = invsym(quadcross(qXd, qXd))
    if (vasy) {
        s2u = quadcross(u, u) / (NA - n - K)
        V = s2u * XX
    } else {
        Sk = panelsum(qXd :* u, info)
        V = XX * quadcross(Sk, Sk) * XX
    }
    mB = J(1 + K, 1 + K, 0)
    mB[1, 1] = se * se
    mB[|2, 2 \ 1 + K, 1 + K|] = V
    st_matrix("r(b)", (rho, b'))
    st_matrix("r(V)", mB)
    st_numscalar("r(N)", NB)
    st_numscalar("r(N_A)", NA)
    st_numscalar("r(N_g)", n)
    st_numscalar("r(Tmin)", min(cnt))
    st_numscalar("r(Tmax)", max(cnt))
    st_numscalar("r(rho)", rho)
    st_numscalar("r(se_rho)", se)
    st_numscalar("r(iter)", it)
    st_numscalar("r(converged)", conv)
}

end
