*! xtptqrtest 1.0.0  04dec2026
*! Tests for kink and threshold effects in (panel) quantile regression:
*!   kink    sup-score test of no kink (Zhong et al. 2022; Wan et al. 2023;
*!           Zhang, Xie and Xiao 2025: several quantiles jointly)
*!   jump    CUSUM sup-score test (Zhang, Wang and Zhu 2014) or sup-Wald over
*!           (tau, gamma) (Galvao, Kato, Montes-Rojas and Olmo 2014)
*!   common  LR-type test of a common kink across quantiles (Zhang, Xie and Xiao 2025)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptqrtest, rclass
    version 15.0
    _xtptqrtest_run `0'
    local g "`r(graph)'"
    local go `"`r(gopt)'"'
    local rc 0
    if ("`g'" != "") {
        tempname hold
        _return hold `hold'
        _return restore `hold', hold
        capture noisily xtptqrplot test, `go'
        local rc = _rc
        _return restore `hold'
    }
    return add
    if (`rc') exit `rc'
end

program define _xtptqrtest_run, rclass sortpreserve
    version 15.0
    gettoken sub 0 : 0, parse(" ,")
    local sub = lower("`sub'")
    if (!inlist("`sub'", "kink", "jump", "common")) {
        di as err "subcommand must be kink, jump or common"
        exit 198
    }
    * after xtptqr with no varlist: reuse its model
    if (substr(trim(`"`0'"'), 1, 1) == "," | trim(`"`0'"') == "") {
        if ("`e(cmd)'" != "xtptqr") {
            di as err "specify depvar [indepvars], threshold(), or run xtptqr first"
            exit 301
        }
        gettoken comma rest : 0, parse(",")
        * options typed now replace the stored ones
        local hasq = regexm(`" `rest'"', "[ ,]q(u(a(n(t(i(l(e(s)?)?)?)?)?)?)?)?[(]")
        local hasf = regexm(`" `rest'"', "[ ,]fe[(]")
        local eo ""
        if (!`hasf') local eo "fe(`e(fe)')"
        if (!`hasq') local eo "`eo' quantiles(`e(quantiles)')"
        local 0 `"`e(depvar)' `e(indepvars)' if e(sample), threshold(`e(threshold)') `eo' `rest'"'
    }
    syntax varlist(min=1 numeric ts) [if] [in], THReshold(varname numeric ts) ///
        [ Quantiles(numlist >0 <1 sort) FE(string) REPS(integer 0)           ///
          SEED(string) NPoints(integer 0) TRIM(real 0.10) DENsity(string)     ///
          MULTiplier(string) BW(string) METhod(string) REGime(varlist numeric ts) ///
          LRtype(string) Level(cilevel) noLOG GRAPH NAME(string) EXPort(string) ]

    gettoken depvar indepvars : varlist
    if ("`quantiles'" == "") local quantiles 0.5
    local nq : word count `quantiles'

    local ivar ""
    local tvar ""
    capture xtset
    if (!_rc) {
        local ivar "`r(panelvar)'"
        local tvar "`r(timevar)'"
    }
    local fe = lower("`fe'")
    if ("`fe'" == "") local fe "none"
    if ("`fe'" == "kgm" | "`fe'" == "koenker") local fe "dummies"
    if (!inlist("`fe'", "none", "dummies", "canay", "canaymod", "cre")) {
        di as err "fe() must be none, dummies, canay, canaymod or cre"
        exit 198
    }
    local method = lower("`method'")
    if ("`sub'" == "jump") {
        if ("`method'" == "") local method "cusum"
        if ("`method'" == "wald" | "`method'" == "galvao") local method "supwald"
        if (!inlist("`method'", "cusum", "supwald")) {
            di as err "method() must be cusum or supwald"
            exit 198
        }
    }
    else if ("`method'" != "") {
        di as err "method() is an option of xtptqrtest jump"
        exit 198
    }
    local type = cond("`sub'" == "jump", "`method'", "`sub'")
    if ("`type'" == "supwald" | "`type'" == "common") {
        if ("`fe'" == "dummies") {
            di as err "`=cond("`type'" == "common", "xtptqrtest common", "method(supwald)")' does not support fe(dummies); use fe(canay) or fe(cre)"
            exit 198
        }
    }
    local lrtype = lower("`lrtype'")
    if ("`lrtype'" == "") local lrtype "profile"
    if (!inlist("`lrtype'", "profile", "fixed")) {
        di as err "lrtype() must be profile or fixed"
        exit 198
    }
    if ("`type'" == "common" & `nq' < 2) {
        di as err "xtptqrtest common needs at least two quantiles in quantiles()"
        exit 198
    }
    if (`trim' <= 0 | `trim' >= 0.5) {
        di as err "trim() must lie in (0, 0.5)"
        exit 198
    }
    if (`reps' == 0) local reps = cond("`type'" == "common", 199, 500)
    if (`reps' < 20) {
        di as err "reps() must be >= 20"
        exit 198
    }
    if (`npoints' == 0) {
        if ("`type'" == "supwald") local npoints 9
        else if ("`type'" == "common") local npoints 50
        else local npoints 100
    }
    if (`npoints' < 3) {
        di as err "npoints() must be >= 3"
        exit 198
    }
    local density = lower("`density'")
    if ("`density'" == "") local density = cond("`type'" == "cusum", "gauss", "hk")
    if ("`density'" == "nid") local density "hk"
    if ("`density'" == "kernel") local density "gauss"
    if (!inlist("`density'", "hk", "powell", "gauss", "iid")) {
        di as err "density() must be hk, powell, gauss or iid"
        exit 198
    }
    local bw = lower("`bw'")
    if ("`bw'" == "") local bw "hs"
    if (!inlist("`bw'", "hs", "bofinger", "chamberlain")) {
        di as err "bw() must be hs, bofinger or chamberlain"
        exit 198
    }
    if ("`seed'" != "") {
        capture confirm integer number `seed'
        if (_rc) {
            di as err "seed() must be an integer"
            exit 198
        }
        set seed `seed'
    }
    if ("`regime'" != "" & "`type'" != "cusum" & "`type'" != "supwald") {
        di as err "regime() is an option of xtptqrtest jump"
        exit 198
    }

    * ---------------------------------------------------------------- sample
    marksample touse
    markout `touse' `threshold' `regime'
    if ("`ivar'" != "") markout `touse' `ivar'
    tsrevar `depvar'
    local yv "`r(varlist)'"
    tsrevar `threshold'
    local xv "`r(varlist)'"
    local zv ""
    if ("`indepvars'" != "") {
        local both : list indepvars & threshold
        if ("`both'" != "" & "`type'" == "kink") {
            di as err "`threshold' is the kink variable; do not list it among indepvars"
            exit 198
        }
        tsrevar `indepvars'
        local zv "`r(varlist)'"
    }
    local rv ""
    if ("`regime'" != "") {
        tsrevar `regime'
        local rv "`r(varlist)'"
    }
    markout `touse' `yv' `xv' `zv' `rv'
    tempvar gidv nobs
    if ("`ivar'" != "") qui gen double `gidv' = `ivar' if `touse'
    else qui gen double `gidv' = _n if `touse'
    if ("`fe'" != "none") {
        if ("`ivar'" == "") {
            di as err "fe(`fe') needs panel data: xtset panelvar [timevar]"
            exit 459
        }
        qui bysort `touse' `gidv': gen long `nobs' = _N if `touse'
        qui replace `touse' = 0 if `nobs' < 2
    }
    qui count if `touse'
    if (r(N) == 0) error 2000
    local N = r(N)
    qui tab `gidv' if `touse'
    local Ng = r(r)
    local panel = (`Ng' < `N')
    if ("`type'" == "cusum" & "`fe'" == "dummies" & "`zv'`rv'" == "") {
        di as err "with fe(dummies) the CUSUM test needs regime() or indepvars"
        exit 198
    }
    local mult = lower("`multiplier'")
    if ("`mult'" == "") local mult = cond(`panel', "unit", "sim")
    if (!inlist("`mult'", "sim", "unit", "obs")) {
        di as err "multiplier() must be sim, unit or obs"
        exit 198
    }
    if ("`mult'" == "unit" & !`panel') local mult "sim"

    * ---------------------------------------------------------------- engine
    sort `gidv' `tvar'
    local logn = ("`log'" == "")
    matrix __pq_topt = (`reps', `npoints', `trim', `logn')
    matrix __pq_tau = J(1, `nq', .)
    forvalues j = 1/`nq' {
        local q : word `j' of `quantiles'
        matrix __pq_tau[1, `j'] = `q'
    }
    if (`logn' & "`type'" == "common") di as txt "Random-weighting bootstrap (`reps' reps) " _c
    capture noisily xtptqr_engine _pq_tmain("`type'", "`yv'", "`xv'", "`zv'", "`rv'", ///
        "`gidv'", "`touse'", "`fe'", "`density'", "`bw'", "`mult'", "`lrtype'")
    local rc = _rc
    if (`logn' & "`type'" == "common") di
    capture matrix drop __pq_topt __pq_tau
    if (`rc') {
        _xtptqrtest_clean
        exit `rc'
    }
    tempname ST TB P WS E MP LB
    matrix `ST' = __pq_tST
    matrix `TB' = __pq_tTB
    local T = __pq_tT
    local pval = __pq_tp
    if ("`type'" == "kink" | "`type'" == "cusum") matrix `P' = __pq_tP
    if ("`type'" == "supwald") matrix `WS' = __pq_tWS
    if ("`type'" == "common") {
        matrix `MP' = __pq_tMP
        local gh = __pq_tgh
    }
    _xtptqrtest_clean

    * critical values of the joint statistic
    local cv90 .
    local cv95 .
    local cv99 .
    preserve
    qui {
        clear
        local nc = colsof(`TB')
        svmat double `TB', names(tb)
        _pctile tb`nc', p(90 95 99)
        local cv90 = r(r1)
        local cv95 = r(r2)
        local cv99 = r(r3)
    }
    restore

    * ---------------------------------------------------------------- display
    local fel "none"
    if ("`fe'" == "dummies") local fel "unit dummies"
    if ("`fe'" == "canay") local fel "Canay (2011) two-step"
    if ("`fe'" == "canaymod") local fel "Canay (2011), alpha_i as regressor"
    if ("`fe'" == "cre") local fel "correlated random effects"
    local ml "Rademacher x simulated psi"
    if ("`mult'" == "unit") local ml "N(0,1) per unit x psi(e)"
    if ("`mult'" == "obs") local ml "N(0,1) per obs. x psi(e)"
    di
    if ("`type'" == "kink") {
        di as txt "Sup-score test for kink effects in quantile regression"
        di as txt "H0: no kink in `threshold' at the quantile(s) tested"
    }
    else if ("`type'" == "cusum") {
        di as txt "CUSUM sup-score test for a threshold (Zhang, Wang and Zhu 2014)"
        di as txt "H0: no change in the coefficients at any value of `threshold'"
    }
    else if ("`type'" == "supwald") {
        di as txt "Sup-Wald test over (tau, gamma) (Galvao et al. 2014)"
        di as txt "H0: linear quantile regression for every tau tested"
    }
    else {
        di as txt "LR-type test of a common kink across quantiles (Zhang, Xie and Xiao 2025)"
        di as txt "H0: the kink location in `threshold' is the same at every quantile"
    }
    di as txt "{hline 78}"
    di as txt "Number of obs = " as res %9.0fc `N' as txt _col(40) "Number of units = " as res %9.0fc `Ng'
    di as txt "Unit effects: " as res "`fel'" as txt _col(40) "Replications = " as res %9.0f `reps'
    if ("`type'" == "kink" | "`type'" == "cusum") {
        di as txt "Grid: " as res `npoints' as txt " points, " as res %4.2f `trim' as txt "-" as res %4.2f 1-`trim' ///
            as txt " quantiles of `threshold'"
        di as txt "Density: " as res "`density'" as txt _col(40) "Multipliers: " as res "`ml'"
    }
    if ("`type'" == "supwald") {
        di as txt "Grid of gamma: " as res rowsof(`WS')/`nq' as txt " quantiles of `threshold'" ///
            _col(40) "Kernel: " as res "Powell, bw(`bw')"
        if (`panel') di as txt "Note: the simulation assumes independence across observations (Remark 1)."
    }
    if ("`type'" == "common") {
        di as txt "Grid: " as res `npoints' as txt " points" _col(40) "Weights: " as res "Exp(1)" ///
            as txt cond(`panel', " per unit", " per obs.")
        di as txt "LR form: " as res "`lrtype'"
    }
    di as txt "{hline 13}{c TT}{hline 64}"
    if ("`type'" != "common") {
        local sl = cond("`type'" == "supwald", "sup-Wald", "T_n")
        di as txt _col(6) "tau" _col(14) "{c |}" _col(20) "`sl'" _col(32) "p-value"
        di as txt "{hline 13}{c +}{hline 64}"
        forvalues j = 1/`nq' {
            local p = `ST'[`j', 3]
            di as txt %11.3f `ST'[`j', 1] "  {c |}" as res _col(16) %10.4f `ST'[`j', 2] ///
                _col(31) %7.4f `p' as txt " `=cond(`p' < .01, "***", cond(`p' < .05, "**", cond(`p' < .10, "*", "")))'"
        }
        if (`nq' > 1) {
            di as txt "{hline 13}{c +}{hline 64}"
            di as txt %11s "joint" "  {c |}" as res _col(16) %10.4f `T' _col(31) %7.4f `pval' ///
                as txt " `=cond(`pval' < .01, "***", cond(`pval' < .05, "**", cond(`pval' < .10, "*", "")))'"
        }
        di as txt "{hline 13}{c BT}{hline 64}"
        di as txt "Critical values (`=cond(`nq' > 1, "joint", "bootstrap")'): 10% " as res %8.4f `cv90' ///
            as txt "   5% " as res %8.4f `cv95' as txt "   1% " as res %8.4f `cv99'
    }
    else {
        di as txt _col(6) "tau" _col(14) "{c |}" _col(17) "gamma(tau)" _col(32) "M at gamma(tau)" _col(51) "M at common gamma"
        di as txt "{hline 13}{c +}{hline 64}"
        forvalues j = 1/`nq' {
            di as txt %11.3f `ST'[`j', 1] "  {c |}" as res _col(17) %10.4f `ST'[`j', 2] ///
                _col(33) %12.6f `ST'[`j', 3] _col(53) %12.6f `ST'[`j', 4]
        }
        di as txt "{hline 13}{c BT}{hline 64}"
        di as txt "Common kink estimate gamma-hat = " as res %10.4f `gh'
        di as txt "LR_n = " as res %10.6f `T' as txt "   p-value = " as res %6.4f `pval' ///
            as txt " `=cond(`pval' < .01, "***", cond(`pval' < .05, "**", cond(`pval' < .10, "*", "")))'" as txt "   (5% critical value " as res %9.6f `cv95' as txt ")"
    }
    if ("`type'" == "kink" & `nq' > 1) di as txt "Joint statistic: max over quantiles (Zhang, Xie and Xiao 2025, Sec. 3.2)."
    if ("`type'" == "cusum" & `nq' > 1) di as txt "Joint statistic: sup over quantiles (Zhang, Wang and Zhu 2014, Sec. 3)."

    * ---------------------------------------------------------------- returns
    return scalar N = `N'
    return scalar N_g = `Ng'
    return scalar reps = `reps'
    return scalar stat = `T'
    return scalar p = `pval'
    return scalar cv90 = `cv90'
    return scalar cv95 = `cv95'
    return scalar cv99 = `cv99'
    if ("`type'" == "common") {
        return scalar gamma = `gh'
        return local lrtype "`lrtype'"
    }
    return local test "`type'"
    return local threshold "`threshold'"
    return local quantiles "`quantiles'"
    return local fe "`fe'"
    return local density "`density'"
    return local multiplier "`mult'"
    if ("`type'" == "common") {
        matrix colnames `ST' = tau gamma_tau M_own M_common
        return matrix est = `ST'
        return matrix profile = `MP'
    }
    else {
        matrix colnames `ST' = tau stat p
        return matrix stats = `ST'
    }
    if ("`type'" == "kink" | "`type'" == "cusum") return matrix process = `P'
    if ("`type'" == "supwald") {
        matrix colnames `WS' = tau gamma wald
        return matrix wald = `WS'
    }
    return matrix boot = `TB'
    return local cmd "xtptqrtest"
    if ("`graph'" != "") {
        local gopt ""
        if ("`name'" != "") local gopt `"`gopt' name(`name')"'
        if (`"`export'"' != "") local gopt `"`gopt' export(`export')"'
        return local graph "graph"
        return local gopt `"`gopt'"'
    }
end

program define _xtptqrtest_clean
    foreach m in __pq_tST __pq_tTB __pq_tP __pq_tWS __pq_tE __pq_tMP __pq_tLB __pq_topt __pq_tau __pq_tmu {
        capture matrix drop `m'
    }
    foreach s in __pq_tT __pq_tp __pq_tgh __pq_tN __pq_tNg __pq_N __pq_Ng __pq_Kmu __pq_pol {
        capture scalar drop `s'
    }
end

