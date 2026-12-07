*! xtptr_estat 1.0.0  04dec2026
*! Postestimation statistics after xtptr: continuity, ic, regimes
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptr_estat, rclass
    version 14.0
    if ("`e(cmd)'" != "xtptr") {
        di as err "last estimates not found; run xtptr first"
        exit 301
    }
    gettoken sub rest : 0, parse(" ,")
    local lsub = length("`sub'")
    if ("`sub'" == substr("continuity", 1, max(4, `lsub'))) {
        _xtptr_estat_cont `rest'
    }
    else if ("`sub'" == "ic") {
        _xtptr_estat_ic `rest'
    }
    else if ("`sub'" == substr("regimes", 1, max(3, `lsub'))) {
        _xtptr_estat_reg `rest'
    }
    else {
        estat_default `0'
    }
    return add
end

* ---------------------------------------------------------------- continuity
program define _xtptr_estat_cont, rclass sortpreserve
    syntax [, REPS(integer 499) BOOTstrap(string) BWeight(string) SEED(string)]
    if ("`e(model)'" != "kink") {
        di as err "estat continuity is available after xtptr ..., kink()"
        exit 321
    }
    if (`reps' < 19) {
        di as err "reps() must be at least 19"
        exit 198
    }
    local bs = lower("`bootstrap'")
    if ("`bs'" == "") local bs "`e(bootstrap)'"
    if ("`bs'" == "wild") local bsn 2
    else if ("`bs'" == "wildcluster" | "`bs'" == "wcb") local bsn 3
    else {
        di as err "bootstrap() must be wild or wildcluster"
        exit 198
    }
    local ws = lower("`bweight'")
    if ("`ws'" == "") local ws "`e(bweight)'"
    local wlist "rademacher mammen webb normal gamma"
    local wsn : list posof "`ws'" in wlist
    if (`wsn' == 0) {
        di as err "bweight() must be rademacher, mammen, webb, normal or gamma"
        exit 198
    }
    local seedn = .
    if ("`seed'" != "") {
        capture confirm integer number `seed'
        if (_rc) {
            di as err "seed() must be an integer"
            exit 198
        }
        local seedn = `seed'
    }

    local ivar "`e(ivar)'"
    local tvar "`e(tvar)'"
    tempvar touse
    qui gen byte `touse' = e(sample)
    tsrevar `e(depvar)'
    local yv "`r(varlist)'"
    local xv ""
    if ("`e(indepvars)'" != "") {
        tsrevar `e(indepvars)'
        local xv "`r(varlist)'"
    }
    tsrevar `e(kinkvar)'
    local qv "`r(varlist)'"
    local absg ""
    foreach a in `e(absorb)' {
        tempvar g
        qui egen long `g' = group(`a') if `touse'
        local absg "`absg' `g'"
    }
    local clg ""
    if ("`e(clustvar)'" != "") {
        tempvar cg
        qui egen long `cg' = group(`e(clustvar)') if `touse'
        local clg "`cg'"
    }
    sort `ivar' `tvar'
    tempname grid
    matrix `grid' = e(tgrid)
    matrix __ptr_cgrid = `grid'
    matrix __ptr_copt = (`reps', `bsn', `wsn', `seedn')
    capture noisily xtptr_engine _ptr_contin("`yv'", "`xv'", "`qv'", "`ivar'", "`tvar'", "`touse'", "`absg'", "`clg'")
    local rc = _rc
    capture matrix drop __ptr_cgrid __ptr_copt
    if (`rc') {
        _xtptr_estat_cdrop
        exit `rc'
    }
    local lr = __ptr_c_lr
    local p = __ptr_c_p
    local st ""
    if (`p' < 0.10) local st "*"
    if (`p' < 0.05) local st "**"
    if (`p' < 0.01) local st "***"
    di
    di as txt "Continuity test: kink (continuous) against jump (discontinuous) threshold in " as res "`e(kinkvar)'"
    di as txt "H0: the regression function is continuous at the threshold (kink model)"
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt _col(14) "{c |}" _col(17) "sup-LR" _col(28) "p-value" _col(43) "10%" _col(54) "5%" _col(65) "1%" _col(72) "Reps"
    di as txt "{hline 13}{c +}{hline 64}"
    di as txt %12s "kink vs jump" " {c |}" as res _col(14) %9.3f `lr' _col(27) %6.3f `p' as txt " `st'" ///
        as res _col(38) %8.3f __ptr_c_cv90 _col(49) %8.3f __ptr_c_cv95 _col(60) %8.3f __ptr_c_cv99 _col(70) %6.0f `reps'
    di as txt "{hline 13}{c BT}{hline 64}"
    di as txt "Kink fit: gamma = " as res %9.0g __ptr_c_gk as txt ", SSR = " as res %12.0g __ptr_c_sk
    di as txt "Jump fit: gamma = " as res %9.0g __ptr_c_gj as txt ", SSR = " as res %12.0g __ptr_c_sj
    di as txt "Bootstrap: `bs', `ws' weights, data generated under the fitted kink model."
    di as txt "Research extension of Hidalgo, Lee and Seo (2019) to the fixed-effects"
    di as txt "panel; see {help xtptr_methods##continuity:xtptr_methods}."

    tempname B P
    matrix `B' = __ptr_c_boot
    matrix `P' = __ptr_c_prof
    matrix colnames `P' = gamma ssr_kink ssr_jump
    return scalar supLR = `lr'
    return scalar p = `p'
    return scalar cv90 = __ptr_c_cv90
    return scalar cv95 = __ptr_c_cv95
    return scalar cv99 = __ptr_c_cv99
    return scalar gamma_kink = __ptr_c_gk
    return scalar gamma_jump = __ptr_c_gj
    return scalar ssr_kink = __ptr_c_sk
    return scalar ssr_jump = __ptr_c_sj
    return scalar reps = `reps'
    return local bootstrap "`bs'"
    return local bweight "`ws'"
    return matrix profile = `P'
    return matrix bootLR = `B'
    _xtptr_estat_cdrop
end

program define _xtptr_estat_cdrop
    foreach s in lr p cv90 cv95 cv99 gk gj sk sj {
        capture scalar drop __ptr_c_`s'
    }
    capture matrix drop __ptr_c_boot __ptr_c_prof __ptr_cgrid __ptr_copt
end

* ---------------------------------------------------------------- ic
program define _xtptr_estat_ic, rclass
    syntax
    capture confirm matrix e(IC)
    if (_rc) {
        di as err "information criteria are stored by the threshold (jump) model only"
        exit 321
    }
    tempname IC
    matrix `IC' = e(IC)
    local r = rowsof(`IC')
    local best = 1
    local crit = cond("`e(select)'" == "" | "`e(select)'" == "seq", "bic", "`e(select)'")
    local col = colnumb(`IC', "`crit'")
    forvalues j = 2/`r' {
        if (`IC'[`j', `col'] < `IC'[`best', `col']) local best = `j'
    }
    di
    di as txt "Information criteria for the number of thresholds (Gonzalo-Pitarakis 2002)"
    di as txt "{hline 5}{c TT}{hline 72}"
    di as txt _col(3) "m" _col(6) "{c |}" _col(11) "SSR" _col(20) "log s2" _col(33) "BIC" ///
        _col(43) "AIC" _col(54) "HQ" _col(62) "BIC2" _col(72) "BIC3"
    di as txt "{hline 5}{c +}{hline 72}"
    forvalues j = 1/`r' {
        local mk ""
        if (`j' == `best') local mk "<"
        di as res %4.0f `IC'[`j', 1] as txt _col(6) "{c |}" as res _col(7) %9.4f `IC'[`j', 2] ///
            _col(17) %9.5f `IC'[`j', 3] _col(27) %9.5f `IC'[`j', 4] _col(37) %9.5f `IC'[`j', 5] ///
            _col(47) %9.5f `IC'[`j', 6] _col(57) %9.5f `IC'[`j', 7] _col(67) %9.5f `IC'[`j', 8] as txt " `mk'"
    }
    di as txt "{hline 5}{c BT}{hline 72}"
    di as txt "IC(m) = log(SSR_m/N_eff) + lambda*kr*(m+1)/N_eff; < marks the minimum of " upper("`crit'") "."
    return scalar m_`crit' = `IC'[`best', 1]
    return matrix IC = `IC'
end

* ---------------------------------------------------------------- regimes
program define _xtptr_estat_reg, rclass
    syntax
    if ("`e(model)'" == "kink") {
        di as err "estat regimes is for the threshold (jump) model"
        exit 321
    }
    if (e(nth) == 0) {
        di as txt "no threshold in the fitted model: one regime"
        exit
    }
    tempname R
    matrix `R' = e(regshare)
    local m = e(nth)
    di
    di as txt "Share of units in each regime by period (`e(qx)' against the estimated thresholds)"
    matlist `R', format(%9.3f) names(columns) lines(oneline)
    return matrix regshare = `R'
end
