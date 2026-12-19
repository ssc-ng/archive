*! mardl_estat 1.0.1  17dec2026
*! estat subcommands after mardl: wald, compare, bandwidth, roll, residuals
*! Author: Merwan Roudane  merwanroudane920@gmail.com  github.com/merwanroudane
program define mardl_estat, rclass
    version 17.0
    if ("`e(cmd)'" != "mardl") error 301
    gettoken sub 0 : 0, parse(" ,")
    local l = length("`sub'")
    if (`l' == 0) {
        di as err "subcommand required: wald, compare, bandwidth, roll or residuals"
        exit 321
    }
    if ("`sub'" == substr("wald",1,max(2,`l'))) {
        _mardl_wald `0'
    }
    else if ("`sub'" == substr("compare",1,max(4,`l'))) {
        _mardl_compare `0'
    }
    else if ("`sub'" == substr("bandwidth",1,max(2,`l'))) {
        _mardl_bw `0'
    }
    else if ("`sub'" == "roll") {
        _mardl_rollw `0'
    }
    else if ("`sub'" == substr("residuals",1,max(3,`l'))) {
        _mardl_resid `0'
    }
    else {
        estat_default `sub' `0'
    }
    return add
end

* rebuild the regressor lists used by the engine
program define _mardl_lists, sclass
    version 17.0
    sreturn clear
    local y "`e(depvar)'"
    local p = e(p)
    local yl
    forvalues i = 1/`p' {
        local yl `yl' L`i'.`y'
    }
    local w
    local j 0
    foreach x in `e(indepvars)' {
        local j = `j' + 1
        local qj : word `j' of `e(qlags)'
        local qj1 = `qj' - 1
        forvalues i = 0/`qj1' {
            if (`i' == 0) local w `w' D.`x'
            else          local w `w' L`i'D.`x'
        }
    }
    sreturn local ylags "`yl'"
    sreturn local w "`w'"
end

* ---------------------------------------------------------------------------
* Wald tests, Section 2.2
* ---------------------------------------------------------------------------
program define _mardl_wald, rclass
    version 17.0
    gettoken par 0 : 0, parse(" ,")
    syntax [, VALues(numlist) RMATrix(name) QMATrix(name) ]
    local known beta phi gamma varphi psi
    local isok : list par in known
    if (!`isok') {
        di as err "estat wald needs one of: beta phi gamma varphi psi"
        exit 198
    }
    local p = e(p)
    local k = e(k)
    local kq 0
    foreach v in `e(qlags)' {
        local kq = `kq' + `v'
    }
    tempname th V R q d W rk
    if ("`par'" == "phi") {
        matrix `th' = e(phi)
        matrix `V'  = e(Pi)/(e(N)*e(h)^3)
        local cor "Corollary 2"
    }
    else if ("`par'" == "gamma") {
        matrix `th' = e(gamma)
        matrix `V'  = e(omega)*e(XXinv)/e(h)^3
        local cor "Corollary 3"
    }
    else {
        if ("`par'" == "beta") {
            local a 2
            local z = 1 + `k'
            local cor "Corollary 1"
        }
        if ("`par'" == "varphi") {
            if (`p' < 2) {
                di as err "varphi does not exist when p = 1"
                exit 198
            }
            local a = 2 + `k'
            local z = `k' + `p'
            local cor "Corollary 4"
        }
        if ("`par'" == "psi") {
            local a = 1 + `k' + `p'
            local z = `k' + `p' + `kq'
            local cor "Corollary 5"
        }
        matrix `th' = e(b)
        matrix `V'  = e(V)
        matrix `th' = `th'[1,`a'..`z']
        matrix `V'  = `V'[`a'..`z',`a'..`z']
    }
    local m = colsof(`th')
    local nm : colnames `th'
    if ("`rmatrix'" == "") matrix `R' = I(`m')
    else {
        confirm matrix `rmatrix'
        matrix `R' = `rmatrix'
    }
    if (colsof(`R') != `m') {
        di as err "rmatrix() must have `m' column(s): `nm'"
        exit 503
    }
    local r = rowsof(`R')
    matrix `q' = J(`r', 1, 0)
    if ("`values'" != "" & "`qmatrix'" != "") {
        di as err "specify values() or qmatrix(), not both"
        exit 198
    }
    if ("`values'" != "") {
        local nv : word count `values'
        if (`nv' != `r') {
            di as err "values() must have `r' number(s), one per restriction"
            exit 198
        }
        local i 0
        foreach v of local values {
            local i = `i' + 1
            matrix `q'[`i',1] = `v'
        }
    }
    if ("`qmatrix'" != "") {
        confirm matrix `qmatrix'
        matrix `q' = `qmatrix'
        if (rowsof(`q') != `r' | colsof(`q') != 1) {
            di as err "qmatrix() must be `r' x 1"
            exit 503
        }
    }
    mata: st_numscalar("`rk'", rank(st_matrix("`R'")))
    if (`rk' < `r') {
        di as err "the restrictions are linearly dependent"
        exit 198
    }
    matrix `d' = `R'*`th'' - `q'
    matrix `W' = `R'*`V'*`R''
    matrix `W' = `d''*invsym(`W')*`d'
    local stat = `W'[1,1]
    local pv = chi2tail(`r', `stat')
    di
    di as txt "Wald test on " as res "`par'" as txt " (`cor' of Jing and Cho 2026)"
    if ("`rmatrix'" == "") {
        di as txt "{hline 14}{c TT}{hline 32}"
        di as txt %13s "Parameter" " {c |}" %14s "Estimate" %14s "H0 value"
        di as txt "{hline 14}{c +}{hline 32}"
        forvalues i = 1/`m' {
            local a : word `i' of `nm'
            local a = abbrev("`a'", 13)
            di as txt %13s "`a'" " {c |}" as res "     " %9.0g `th'[1,`i'] "     " %9.0g `q'[`i',1]
        }
        di as txt "{hline 14}{c BT}{hline 32}"
    }
    if ("`par'" != "gamma") {
        di as txt "  chi2(" as res `r' as txt ") = " as res %9.3f `stat' ///
            as txt "     Prob > chi2 = " as res %6.4f `pv'
        return scalar chi2 = `stat'
        return scalar df = `r'
        return scalar p = `pv'
        exit
    }
    * gamma: two statistics with different validity regions
    tempname B VB QB P one s2 T
    matrix `B' = e(beta)
    matrix `VB' = e(V)
    local z = 1 + `k'
    matrix `VB' = `VB'[2..`z',2..`z']
    matrix `QB' = `R'*`B''
    matrix `P' = `R'*`VB'*`R''
    matrix `P' = `QB''*invsym(`P')*`QB'
    local ps = `P'[1,1]
    local pp = chi2tail(`r', `ps')
    matrix `one' = J(1, `p', 1)
    matrix `s2' = `one'*e(Pi)*`one''
    di as txt "  Pretest Q*beta = 0:  chi2(" as res `r' as txt ") = " as res %9.3f `ps' ///
        as txt "   Prob > chi2 = " as res %6.4f `pp'
    di
    di as txt "  W(0), valid if Q*beta = 0 (joint):"
    di as txt "    chi2(" as res `r' as txt ") = " as res %9.3f `stat' ///
        as txt "     Prob > chi2 = " as res %6.4f `pv'
    di as txt "  W(1), valid if q'beta != 0 (one restriction at a time):"
    matrix `T' = J(`r', 2, .)
    forvalues i = 1/`r' {
        local den = `s2'[1,1]*`QB'[`i',1]^2/(e(N)*e(h)^3)
        local w1 = `d'[`i',1]^2/`den'
        local p1 = chi2tail(1, `w1')
        matrix `T'[`i',1] = `w1'
        matrix `T'[`i',2] = `p1'
        di as txt "    restriction `i': chi2(" as res 1 as txt ") = " as res %9.3f `w1' ///
            as txt "     Prob > chi2 = " as res %6.4f `p1'
    }
    local use 0
    if (`pp' < .05) local use 1
    di as txt "  The pretest at 5% points to W(" as res `use' as txt ")."
    matrix colnames `T' = chi2 p
    return scalar chi2_0 = `stat'
    return scalar p_0 = `pv'
    return scalar df = `r'
    return scalar chi2_pre = `ps'
    return scalar p_pre = `pp'
    return scalar use = `use'
    return matrix W1 = `T'
end

* ---------------------------------------------------------------------------
* ARDL / QARDL(0.5) / MARDL comparison, as Table 5
* ---------------------------------------------------------------------------
program define _mardl_compare, rclass
    version 17.0
    syntax [, GENerate(name) ]
    local y "`e(depvar)'"
    local p = e(p)
    local xl "`e(indepvars)'"
    local k = e(k)
    local qs "`e(qlags)'"
    tempname bl R b _h g gj
    tempvar touse f e
    qui gen byte `touse' = e(sample)
    matrix `bl' = e(b_lev)
    local rhs : colnames `bl'
    local uc _cons
    local rhs : list rhs - uc
    qui tsrevar `rhs'
    local trhs `r(varlist)'
    if ("`generate'" != "") {
        confirm new variable `generate'_ardl `generate'_qardl `generate'_mardl
    }
    matrix `R' = J(3, 4+`k', .)
    _estimates hold `_h', copy restore
    local i 0
    foreach s in ardl qardl mardl {
        local i = `i' + 1
        local rc 0
        if ("`s'" == "ardl") {
            capture regress `y' `trhs' if `touse'
            local rc = _rc
        }
        if ("`s'" == "qardl") {
            capture qreg `y' `trhs' if `touse', quantile(.5)
            local rc = _rc
        }
        if (`rc') {
            di as err "the `s' regression failed (rc = `rc'); its row is missing"
            continue
        }
        if ("`s'" == "mardl") matrix `b' = `bl'
        else {
            matrix `b' = e(b)
            matrix colnames `b' = `rhs' _cons
            matrix coleq `b' = _:
        }
        capture drop `f'
        capture drop `e'
        qui matrix score double `f' = `b' if `touse'
        qui gen double `e' = abs(`y' - `f') if `touse'
        qui su `e' if `touse', detail
        matrix `R'[`i',1] = sqrt(r(Var)*(r(N)-1)/r(N) + r(mean)^2)
        matrix `R'[`i',2] = r(mean)
        matrix `R'[`i',3] = r(p50)
        scalar `g' = 0
        forvalues j = 1/`p' {
            scalar `g' = `g' + `b'[1,`j']
        }
        matrix `R'[`i',4] = `g' - 1
        local pos = `p'
        forvalues j = 1/`k' {
            local qj : word `j' of `qs'
            scalar `gj' = 0
            local qj1 = `qj' + 1
            forvalues a = 1/`qj1' {
                scalar `gj' = `gj' + `b'[1,`pos'+`a']
            }
            local pos = `pos' + `qj' + 1
            matrix `R'[`i',4+`j'] = `gj'/(1-`g')
        }
        if ("`generate'" != "") {
            qui gen double `generate'_`s' = `f' if `touse'
            label variable `generate'_`s' "Fitted `y', `s'"
        }
    }
    _estimates unhold `_h'
    local cn RMSE MAE CQF adjust
    foreach x of local xl {
        local a = abbrev("LR_`x'", 32)
        local cn `cn' `a'
    }
    matrix rownames `R' = ARDL QARDL50 MARDL
    matrix colnames `R' = `cn'
    di
    di as txt "In-sample comparison at the lag orders of the MARDL fit"
    matlist `R', format(%9.0g) border(rows) rowtitle(Model)
    di as txt "CQF: median absolute in-sample error. QARDL50: quantile level 0.5."
    di as txt "adjust: sum of AR coefficients minus 1. LR_: long-run coefficient."
    return matrix table = `R'
end

* ---------------------------------------------------------------------------
* shared: call the engine again on the estimation sample of e()
* ---------------------------------------------------------------------------
program define _mardl_again, rclass
    version 17.0
    syntax , [ MULT(numlist >0) ROLL(integer 0) STEP(integer 1) ]
    tempvar touse
    qui gen byte `touse' = e(sample)
    _mardl_lists
    local yl "`s(ylags)'"
    local w  "`s(w)'"
    qui tsrevar `yl'
    local tyl `r(varlist)'
    qui tsrevar `w'
    local tw `r(varlist)'
    local tex
    if ("`e(exog)'" != "") {
        qui tsrevar `e(exog)'
        local tex `r(varlist)'
    }
    if (e(bwconst) >= .) {
        local v = e(h)
        local hh h(`v')
    }
    else {
        local v = e(bwconst)
        local hh hconst(`v')
    }
    if ("`mult'" != "") local job mult(`mult')
    else                local job roll(`roll') step(`step')
    * use the restarts of the original fit, with the same seed
    local ns = e(starts)
    if (`ns' > 0 & "`e(seed)'" != "") set seed `e(seed)'
    _mardl_engine `e(depvar)' if `touse', x(`e(indepvars)') ylags(`tyl') w(`tw') ///
        exog(`tex') q(`e(qlags)') `hh' `e(uncentered)' `job' starts(`ns')
    return add
end

program define _mardl_sumnames, sclass
    version 17.0
    local a adjust
    local s se_adjust
    local xl "`e(indepvars)'"
    foreach x of local xl {
        local x1 = substr("`x'", 1, 22)
        local a `a' LR_`x1'
        local s `s' se_LR_`x1'
    }
    local a `a' sumLD_y
    local s `s' se_sumLD_y
    foreach x of local xl {
        local x1 = substr("`x'", 1, 22)
        local a `a' sumD_`x1'
        local s `s' se_sumD_`x1'
    }
    sreturn local names "`a' `s'"
    sreturn local main "`a'"
end

program define _mardl_bw, rclass
    version 17.0
    syntax [, MULT(numlist >0 sort) ]
    if ("`mult'" == "") local mult 0.8 1.0 1.2 1.4 1.6 1.8 2.0 2.4 3.0
    tempname R S
    _mardl_again, mult(`mult')
    matrix `R' = r(mult)
    _mardl_sumnames
    matrix colnames `R' = const h CQF converged `s(names)'
    local c = 5 + e(k)
    matrix `S' = `R'[1...,1..3], `R'[1...,5..`c']
    mata: st_local("nc", strofreal(sum(st_matrix("`R'")[.,4]:!=1)))
    di
    di as txt "Bandwidth sensitivity:  h = const * n^(-1/7) * MAD"
    matlist `S', format(%9.0g) border(rows) names(columns)
    di as txt "Default const = 1.6. Short-run sums and standard errors are in r(table)."
    if (`nc' > 0) di as err "warning: `nc' fit(s) did not converge; see column converged of r(table)"
    return matrix table = `R'
end

program define _mardl_rollw, rclass
    version 17.0
    syntax , Window(integer) [ STEP(integer 1) SAVing(string asis) noTABle ]
    local m = e(p)
    foreach v in `e(qlags)' {
        local m = max(`m', `v')
    }
    local eff = `window' - `m'
    tempname R mn mx
    matrix `R' = e(b)
    local npar = colsof(`R')
    if (`eff' <= `npar' + 5) {
        di as err "window() is too short for `npar' parameters"
        exit 2001
    }
    if (`eff' > e(N)) {
        di as err "window() exceeds the estimation sample"
        exit 2001
    }
    if (`step' < 1) {
        di as err "step() must be a positive integer"
        exit 198
    }
    _mardl_again, roll(`eff') step(`step')
    matrix `R' = r(roll)
    _mardl_sumnames
    local main "`s(main)'"
    matrix colnames `R' = window first last h `s(names)'
    local nw = rowsof(`R')
    local tv "`e(timevar)'"
    * translate positions into dates; a window starts m periods before its
    * first usable observation
    local t0 = e(tmin)
    qui tsset
    local del = r(tdelta)
    if (`del' >= .) local del 1
    forvalues i = 1/`nw' {
        matrix `R'[`i',2] = `t0' + (`R'[`i',2] - 1 - `m')*`del'
        matrix `R'[`i',3] = `t0' + (`R'[`i',3] - 1)*`del'
    }
    if ("`table'" == "") {
        di
        di as txt "Rolling MARDL: " as res `nw' as txt " windows of " as res `window' ///
            as txt " observations (" as res `eff' as txt " after lags), step " as res `step'
        di as txt "{hline 14}{c TT}{hline 50}"
        di as txt %13s "Parameter" " {c |}" %12s "First" %12s "Last" %12s "Minimum" %12s "Maximum"
        di as txt "{hline 14}{c +}{hline 50}"
        local c 4
        foreach a of local main {
            local c = `c' + 1
            if ("`a'" == "sumLD_y" & e(p) == 1) continue
            mata: st_numscalar("`mn'", min(st_matrix("`R'")[.,`c']))
            mata: st_numscalar("`mx'", max(st_matrix("`R'")[.,`c']))
            local a1 = abbrev("`a'", 13)
            di as txt %13s "`a1'" " {c |}" as res "   " %9.0g `R'[1,`c'] "   " ///
                %9.0g `R'[`nw',`c'] "   " %9.0g `mn' "   " %9.0g `mx'
        }
        di as txt "{hline 14}{c BT}{hline 50}"
    }
    if (`"`saving'"' != "") {
        local fmt : format `tv'
        preserve
        clear
        qui svmat double `R', names(col)
        format first last `fmt'
        save `saving'
        restore
    }
    return scalar windows = `nw'
    return matrix table = `R'
end

* ---------------------------------------------------------------------------
* residual checks: standard descriptive tools, not part of the paper
* ---------------------------------------------------------------------------
program define _mardl_resid, rclass
    version 17.0
    syntax [, LAGS(integer 0) ]
    tempvar u u2 w
    qui predict double `u' if e(sample), residuals
    qui gen double `u2' = `u'^2
    qui predict double `w' if e(sample), weights
    if (`lags' <= 0) local lags = max(1, min(10, floor(e(N)/5)))
    qui su `u', detail
    local sk = r(skewness)
    local ku = r(kurtosis)
    local md = r(p50)
    local mn = r(mean)
    qui wntestq `u' if e(sample), lags(`lags')
    local q1 = r(stat)
    local p1 = r(p)
    qui wntestq `u2' if e(sample), lags(`lags')
    local q2 = r(stat)
    local p2 = r(p)
    qui count if `w' < .05 & e(sample)
    local no = r(N)
    di
    di as txt "Modal residuals (descriptive checks of Assumption 1(i.b): u_t is IID)"
    di as txt "{hline 66}"
    di as txt "Mean (the mode is set at 0)" _col(34) as res %10.0g `mn'
    di as txt "Median" _col(34) as res %10.0g `md'
    di as txt "Skewness" _col(34) as res %10.4f `sk'
    di as txt "Kurtosis" _col(34) as res %10.4f `ku'
    di as txt "Portmanteau Q(`lags'), u" _col(34) as res %10.3f `q1' as txt "   p = " as res %6.4f `p1'
    di as txt "Portmanteau Q(`lags'), u^2" _col(34) as res %10.3f `q2' as txt "   p = " as res %6.4f `p2'
    di as txt "Observations with weight < 0.05" _col(34) as res %10.0f `no' ///
        as txt "   (" as res %4.1f 100*`no'/e(N) as txt "%)"
    di as txt "{hline 66}"
    di as txt "Q uses chi2(`lags') without a correction for estimated parameters."
    return scalar skewness = `sk'
    return scalar kurtosis = `ku'
    return scalar Q = `q1'
    return scalar p_Q = `p1'
    return scalar Q2 = `q2'
    return scalar p_Q2 = `p2'
    return scalar n_down = `no'
end
