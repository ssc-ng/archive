*! nardlkit 1.0.0  23dec2026
*! The nonlinear ARDL (NARDL) family: estimation, bounds tests, symmetry tests, diagnostics
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, https://github.com/merwanroudane
* Methods
*   [SYG]  Shin, Yu & Greenwood-Nimmo (2014)      one-step NARDL, bounds, multipliers
*   [CGS]  Cho, Greenwood-Nimmo & Shin (2026)     two-step NARDL (FM-OLS, then OLS)
*   [CHO]  Cho (2026, Econometric Theory)         OLS with a trend, supplementary Wald tests
*   [GS]   Golitsis & Szamosi (2026)              stationary forcing variable, wild bootstrap
* The equation behind each block is listed in: help nardlkit_methods

program define nardlkit
    version 14.0
    gettoken sub rest : 0, parse(" ,")
    if ("`0'" == "" | "`sub'" == ",") {
        _nk_replay `0'
        exit
    }
    local subs bounds symmetry multipliers innov lp protocol diagnostics compare lags drift cv simulate partial speed decompose robust rolling threshold adjustment causality unitroot regimes
    local hit ""
    local l = length("`sub'")
    if (`l' >= 2) {
        foreach s of local subs {
            if ("`sub'" == substr("`s'", 1, `l') & "`hit'" == "") local hit `s'
        }
    }
    // a variable of that exact name wins over an abbreviated subcommand
    if ("`hit'" != "" & "`hit'" != "`sub'") {
        capture confirm variable `sub', exact
        if (!_rc) local hit ""
    }
    if ("`sub'" == "_predict") local hit _predict
    if ("`hit'" != "") {
        _nk_`hit' `rest'
        exit
    }
    _nk_est `0'
end

// -------------------------------------------------------------------- utilities
program define _nk_star, sclass
    args p
    sreturn clear
    local s ""
    if (`p' < .10) local s "*"
    if (`p' < .05) local s "**"
    if (`p' < .01) local s "***"
    sreturn local star "`s'"
end

program define _nk_line
    args name b se df lev clo chi
    local name : subinstr local name "bn." ".", all
    if (`se' >= . | `se' == 0) {
        di as txt %16s abbrev("`name'", 16) " {c |}" as res %10.5g `b' as txt "   (restricted)"
        exit
    }
    local t = `b' / `se'
    if (`df' < .) {
        local p = 2 * ttail(`df', abs(`t'))
        local c = invttail(`df', (1 - `lev' / 100) / 2)
    }
    else {
        local p = 2 * normal(-abs(`t'))
        local c = invnormal(1 - (1 - `lev' / 100) / 2)
    }
    local lo = `b' - `c' * `se'
    local hi = `b' + `c' * `se'
    // percentile limits when they are supplied
    if ("`chi'" != "") {
        local lo = `clo'
        local hi = `chi'
    }
    _nk_star `p'
    di as txt %16s abbrev("`name'", 16) " {c |}" as res %10.5g `b' %11.5g `se' %8.2f `t' ///
        %7.3f `p' " " as txt %-3s "`s(star)'" as res %10.5g `lo' " " %9.5g `hi'
end

program define _nk_head
    args lev what
    di as txt "{hline 17}{c TT}{hline 60}"
    di as txt %16s "`what'" " {c |}" %10s "Coef." %11s "Std. err." %8s "t" %7s "P>|t|" ///
        _col(61) "[`lev'% conf. int.]"
    di as txt "{hline 17}{c +}{hline 60}"
end

// position of a decomposed variable; default the first
program define _nk_var, sclass
    args v
    if ("`e(cmd)'" != "nardlkit") error 301
    local av "`e(asymvars)'"
    if ("`v'" == "") local v : word 1 of `av'
    local i : list posof "`v'" in av
    if (`i' == 0) {
        di as err "variable() must be one of the decomposed variables: `av'"
        exit 198
    }
    sreturn clear
    sreturn local i `i'
    sreturn local v "`v'"
end

// suboptions of vce(bootstrap, ...)
program define _nk_vceb, sclass
    syntax [, Reps(integer 499) BType(string) BLock(integer 0) SEED(string)]
    if (`reps' < 50) {
        di as err "vce(bootstrap, reps(#)) needs at least 50 replications"
        exit 198
    }
    sreturn clear
    foreach k in reps btype block seed {
        sreturn local `k' "``k''"
    }
end

// rebuild the estimation span and hand the data to Mata; optional overrides
program define _nk_load
    syntax, touse(name) [Case(string) TWostep(string) LR(string) SR(string) P(string) Q(string) ///
        QZ(string) VCE(string) NODrop]
    if ("`e(cmd)'" != "nardlkit") {
        di as err "last nardlkit estimates not found; fit a model with {bf:nardlkit} first"
        exit 301
    }
    qui tsset
    local tv "`r(timevar)'"
    qui replace `touse' = (`tv' >= e(tmin) & `tv' <= e(tmax))
    qui count if `touse'
    if (r(N) != e(N_span)) {
        di as err "the data have changed since the model was fitted"
        exit 459
    }
    local o "`e(opts)'"
    local i = 0
    foreach k in p q qz case twostep fm lr sr vce hl bw pib kf {
        local ++i
        local v : word `i' of `o'
        if ("``k''" != "" & "`k'" != "fm" & "`k'" != "hl" & "`k'" != "bw" & "`k'" != "pib" & "`k'" != "kf") local v ``k''
        local new `new' `v'
    }
    // each factor term on its own as 0/1 data; "bn" stops Stata from picking a new base
    local fv ""
    foreach v in `e(fixedvars)' {
        local w "`v'"
        if (strpos("`v'", ".")) local w = ustrregexra("`v'", "(^|#)([0-9]+)\.", "\$1\$2bn.")
        fvrevar `w'
        local fv `fv' `r(varlist)'
    }
    local dr "`e(drop)'"
    if ("`nodrop'" != "") local dr ""
    mata: nk_put("`e(depvar)'", "`e(asymvars)'", "`e(linvars)'", "`fv' `e(exogvars)'", "`touse'", "`new'", "`e(thr)'", "`dr'")
end

program define _nk_seed
    args seed
    if ("`seed'" != "") set seed `seed'
end

program define _nk_btype, sclass
    args b
    sreturn clear
    if ("`b'" == "") local b iid
    local ok = inlist("`b'", "iid", "wild", "block")
    if (!`ok') {
        di as err "btype() must be iid, wild or block"
        exit 198
    }
    local c = 1
    local n "i.i.d. residual"
    if ("`b'" == "wild") {
        local c = 2
        local n "wild (Rademacher)"
    }
    if ("`b'" == "block") {
        local c = 3
        local n "moving block"
    }
    sreturn local code `c'
    sreturn local name "`n'"
end

// -------------------------------------------------------------------- estimation
program define _nk_est, eclass
    syntax varlist(min=1 numeric) [if] [in], ASYMmetric(varlist numeric) ///
        [LAGs(numlist integer min=1 max=3 >0) MAXLags(numlist integer min=1 max=3 >0) IC(string) ///
         GETS(real 0) CASE(integer 3) TWOstep FIRST(string) LRsymmetric SRsymmetric(string) ///
         EXOG(varlist numeric) FIXed(varlist numeric fv) COMpare THReshold(string) VCE(string) BWidth(integer -1) PIBartlett ///
         GENerate(name) Level(cilevel) noTABle]
    gettoken y lin : varlist
    local lin = strtrim("`lin'")
    local both : list lin & asymmetric
    if ("`both'" != "") {
        di as err "`both' cannot be both decomposed and linear"
        exit 198
    }
    local bad : list y in asymmetric
    if (`bad') {
        di as err "the dependent variable cannot be decomposed"
        exit 198
    }
    if (!inrange(`case', 1, 5)) {
        di as err "case() must be 1, 2, 3, 4 or 5"
        exit 198
    }
    if ("`ic'" == "") local ic aic
    if (!inlist("`ic'", "aic", "bic")) {
        di as err "ic() must be aic or bic"
        exit 198
    }
    if ("`first'" == "") local first fm
    if (!inlist("`first'", "fm", "ols")) {
        di as err "first() must be fm or ols"
        exit 198
    }
    local tw = ("`twostep'" != "")
    if (`tw' & inlist(`case', 1, 2, 4)) {
        di as err "the two-step estimator is defined for case(3) and case(5)"
        exit 198
    }
    local lr = ("`lrsymmetric'" != "")
    local sr = 0
    if ("`srsymmetric'" == "additive") local sr = 1
    else if ("`srsymmetric'" == "pairwise") local sr = 2
    else if ("`srsymmetric'" != "") {
        di as err "srsymmetric() must be additive or pairwise"
        exit 198
    }
    // variance
    gettoken vc hl : vce, parse(" ,")
    if ("`vc'" == "") local vc ols
    local vb = 0
    if ("`vc'" == substr("bootstrap", 1, max(4, length("`vc'")))) {
        _nk_vceb `hl'
        foreach k in reps btype bname block seed {
            local vb`k' "`s(`k')'"
        }
        // subcommands: classical, robust or HAC, whichever fits the resampling
        if ("`vbbtype'" == "") {
            local vbbtype iid
            if (`tw') local vbbtype block
        }
        _nk_btype `vbbtype'
        local vbcode = s(code)
        local vbname "`s(name)'"
        local vb = 1
        local vc ols
        if (`vbcode' == 2) local vc robust
        if (`vbcode' == 3) local vc hac
        local hl ""
    }
    local hl = strtrim("`hl'")
    if ("`hl'" == "") local hl -1
    local vv = -1
    if (inlist("`vc'", "ols", "classical")) local vv = 0
    if (inlist("`vc'", "robust", "r")) local vv = 1
    if (inlist("`vc'", "hac", "nw", "newey")) {
        local vv = 2
        local vc hac
    }
    if (`vv' < 0) {
        di as err "vce() must be ols, robust, hac [#] or bootstrap [, reps(#) btype() seed(#)]"
        exit 198
    }
    if ("`threshold'" == "") local threshold 0
    if ("`threshold'" != "mean") {
        numlist "`threshold'"
        local threshold "`r(numlist)'"
        local nt : word count `threshold'
        local na : word count `asymmetric'
        if (`nt' != 1 & `nt' != `na') {
            di as err "threshold() needs one value, or one per decomposed variable, or mean"
            exit 198
        }
    }
    // sample: one gap-free span
    qui tsset
    if ("`r(panelvar)'" != "") {
        di as err "nardlkit is for a single time series; see {bf:help pnardl} for panels"
        exit 459
    }
    local tv "`r(timevar)'"
    if ("`compare'" != "" & !inlist(`case', 3, 5)) {
        di as err "compare needs case(3) or case(5), where both estimators are defined"
        exit 198
    }
    marksample touse
    if ("`fixed'" != "") {
        qui fvrevar `fixed', list
        local fbase `r(varlist)'
        local both `y' `lin' `asymmetric' `exog'
        local both : list both & fbase
        if ("`both'" != "") {
            di as err "`both' cannot be in fixed() and elsewhere in the model"
            exit 198
        }
    }
    markout `touse' `asymmetric' `exog' `fbase'
    qui count if `touse'
    local N = r(N)
    if (`N' < 20) error 2001
    qui tsreport if `touse'
    if (r(N_gaps) > 0) {
        di as err "the sample has gaps; partial sums need consecutive observations"
        exit 459
    }
    qui summarize `tv' if `touse', meanonly
    local tmin = r(min)
    local tmax = r(max)
    // fixed regressors: levels only, no lags; drop base levels and constants
    local fx ""
    if ("`fixed'" != "") {
        local w1 `lags'
        if ("`w1'" == "") local w1 `maxlags'
        if ("`w1'" == "") local w1 4
        local w1 = subinstr("`w1'", " ", ",", .)
        local w1 = max(`w1', 1)
        tempvar tf
        qui gen byte `tf' = `touse' & `tv' >= `tmin' + `w1' * `: char _dta[_TSdelta]'
        fvexpand `fixed' if `tf'
        local full `r(varlist)'
        local tr0 ""
        if (`case' >= 4) local tr0 `tv'
        qui _rmcoll `tr0' `full' if `tf', expand
        local kept `r(varlist)'
        if ("`tr0'" != "") gettoken junk kept : kept
        foreach v of local kept {
            _ms_parse_parts `v'
            if (!r(omit)) local fx `fx' `v'
        }
        foreach v of local full {
            _ms_parse_parts `v'
            local base = r(omit)
            local in : list v in fx
            if (!`base' & !`in') {
                qui fvrevar `v'
                qui summarize `r(varlist)' if `tf', meanonly
                if (r(min) == r(max)) di as txt "note: `v' is constant in the sample, like the intercept; left out"
                else di as txt "note: `v' is collinear with other fixed terms; left out"
            }
        }
    }
    local kf : word count `fx'
    // each factor term on its own as 0/1 data; "bn" stops Stata from picking a new base
    local fv ""
    foreach v in `fx' {
        local w "`v'"
        if (strpos("`v'", ".")) local w = ustrregexra("`v'", "(^|#)([0-9]+)\.", "\$1\$2bn.")
        fvrevar `w'
        local fv `fv' `r(varlist)'
    }
    // lags
    tempname IC
    local sel ""
    if ("`lags'" != "") {
        local p : word 1 of `lags'
        local q : word 2 of `lags'
        local qz : word 3 of `lags'
        if ("`q'" == "") local q `p'
        if ("`qz'" == "") local qz `q'
    }
    else {
        if ("`maxlags'" == "") local maxlags 4
        local P : word 1 of `maxlags'
        local Q : word 2 of `maxlags'
        local QZ : word 3 of `maxlags'
        if ("`Q'" == "") local Q `P'
        if ("`QZ'" == "") local QZ `Q'
        local bic = ("`ic'" == "bic")
        mata: nk_put("`y'", "`asymmetric'", "`lin'", "`fv' `exog'", "`touse'", "1 1 1 `case' 0 1 `lr' `sr' 0 0 -1 0 `kf'", "`threshold'", "")
        mata: nk_select(`P', `Q', `QZ', `bic', "`IC'")
        matrix colnames `IC' = p q qz AIC BIC
        local sel "`ic'"
    }
    local fm = ("`first'" == "fm")
    local pib = ("`pibartlett'" != "")
    local opts "`p' `q' `qz' `case' `tw' `fm' `lr' `sr' `vv' `hl' `bwidth' `pib' `kf'"
    local drop ""
    mata: nk_put("`y'", "`asymmetric'", "`lin'", "`fv' `exog'", "`touse'", "`opts'", "`threshold'", "")
    if (`gets' > 0) {
        mata: nk_gets(`gets')
        local sel "general-to-specific"
        mata: nk_put("`y'", "`asymmetric'", "`lin'", "`fv' `exog'", "`touse'", "`opts'", "`threshold'", "`drop'")
    }
    mata: nk_estimate("`y'", "`asymmetric'", "`lin'", "`fx' `exog'")
    if (nk_N - nk_k < 5) {
        di as err "too few degrees of freedom: N = " nk_N ", parameters = " nk_k
        exit 2001
    }
    if (`vb') {
        _nk_seed `vbseed'
        mata: nk_do_vceb(`vbreps', `vbcode', `vbblock', `level' / 100)
        if (nk_ok < 20) {
            di as err "fewer than 20 usable bootstrap samples; the error correction is too weak"
            exit 498
        }
    }
    if ("`generate'" != "") {
        foreach v of local asymmetric {
            confirm new variable `generate'`v'_p `generate'`v'_n
            local vp `vp' `generate'`v'_p
            local vn `vn' `generate'`v'_n
        }
        foreach v in `vp' `vn' {
            qui gen double `v' = .
        }
        mata: nk_do_ps("`vp'", "`vn'", "`touse'")
    }
    // post
    tempname b V bl Vl
    matrix `b' = nk_b
    matrix `V' = nk_V
    matrix `bl' = nk_bl
    matrix `Vl' = nk_Vl
    local nob = nk_N
    local dfr = nk_N - nk_k
    local i0 = nk_first
    tempvar es
    qui gen byte `es' = `touse' & `tv' >= `tmin' + (`i0' - 1) * `: char _dta[_TSdelta]'
    ereturn post `b' `V', esample(`es') obs(`nob') dof(`dfr') depname("D.`y'")
    ereturn matrix b_lr = `bl'
    ereturn matrix V_lr = `Vl'
    if ("`sel'" != "" & "`lags'" == "") ereturn matrix ic = `IC'
    ereturn scalar N_span = `N'
    ereturn scalar df_r = `dfr'
    ereturn scalar k_par = nk_k
    ereturn scalar rss = nk_ssr
    ereturn scalar r2 = nk_r2
    ereturn scalar r2_a = nk_r2a
    ereturn scalar ll = nk_ll
    ereturn scalar aic = nk_aic
    ereturn scalar bic = nk_bic
    ereturn scalar rmse = sqrt(nk_ssr / `dfr')
    ereturn scalar p = `p'
    ereturn scalar q = `q'
    ereturn scalar qz = `qz'
    ereturn scalar case = `case'
    ereturn scalar tmin = `tmin'
    ereturn scalar tmax = `tmax'
    if (`vv' == 2) ereturn scalar hac_lag = nk_hl
    if (`tw') ereturn scalar tau2 = nk_tau2
    local meth "one-step OLS"
    if (`tw' & `fm')  local meth "two-step: fully modified OLS, then OLS"
    if (`tw' & !`fm') local meth "two-step: static OLS, then OLS"
    ereturn local opts "`opts'"
    ereturn local thr "`threshold'"
    ereturn local drop "`drop'"
    ereturn local select "`sel'"
    if (`vb') {
        tempname ci cil
        matrix `ci' = nk_ci
        matrix `cil' = nk_cil
        matrix colnames `ci' = lower upper
        matrix colnames `cil' = lower upper
        ereturn matrix ci = `ci'
        ereturn matrix ci_lr = `cil'
        ereturn scalar N_reps = nk_ok
        ereturn scalar level_ci = `level'
        ereturn scalar tail = nk_tail
        ereturn local boot "`vbname', `vbreps' replications"
        local vc bootstrap
    }
    ereturn local vcetype "`vc'"
    ereturn local method "`meth'"
    ereturn local fixedvars "`fx'"
    ereturn local exogvars "`exog'"
    ereturn local linvars "`lin'"
    ereturn local asymvars "`asymmetric'"
    ereturn local depvar "`y'"
    ereturn local predict "nardlkit_p"
    ereturn local estat_cmd "nardlkit_estat"
    ereturn local title "Nonlinear ARDL error-correction model"
    ereturn local cmdline "nardlkit `0'"
    ereturn local cmd "nardlkit"
    _nk_clean
    if ("`table'" == "") _nk_replay, level(`level')
    if ("`compare'" != "") _nk_compare, steps
end

program define _nk_clean
    foreach m in nk_b nk_V nk_bl nk_Vl nk_ci nk_cil {
        capture matrix drop `m'
    }
    foreach s in nk_N nk_k nk_ssr nk_r2 nk_r2a nk_ll nk_aic nk_bic nk_first nk_hl nk_tau2 nk_ok nk_tail {
        capture scalar drop `s'
    }
end

program define _nk_replay
    syntax [, Level(cilevel)]
    if ("`e(cmd)'" != "nardlkit") error 301
    tempname b V bl Vl
    matrix `b' = e(b)
    matrix `V' = e(V)
    matrix `bl' = e(b_lr)
    matrix `Vl' = e(V_lr)
    local cn1 "no intercept, no trend"
    local cn2 "restricted intercept, no trend"
    local cn3 "unrestricted intercept, no trend"
    local cn4 "unrestricted intercept, restricted trend"
    local cn5 "unrestricted intercept, unrestricted trend"
    local c = e(case)
    local sel "`e(select)'"
    if ("`sel'" == "") local sel "fixed"
    local lv "`e(linvars)'"
    if ("`lv'" == "") local lv "none"
    di
    di as txt "`e(title)': " as res "NARDL(" e(p) "," e(q) ")"
    di as txt "Method: " as res "`e(method)'"
    di as txt "Case `c': `cn`c''" 
    di as txt "Dependent variable: " as res "D.`e(depvar)'" as txt _col(56) "Observations" _col(70) "= " as res %7.0f e(N)
    di as txt "Decomposed: " as res "`e(asymvars)'" _col(56) "Adj. R2" _col(70) "= " as res %7.4f e(r2_a)
    di as txt "Linear: " as res "`lv'" as txt _col(56) "AIC" _col(70) "= " as res %7.3f e(aic)
    di as txt "Lag selection: " as res "`sel'" as txt _col(56) "BIC" _col(70) "= " as res %7.3f e(bic)
    if ("`e(fixedvars)'" != "") di as txt "Fixed: " as res "`e(fixedvars)'"
    local vt "`e(vcetype)'"
    if ("`vt'" == "hac") local vt = "Newey-West HAC, " + strofreal(e(hac_lag)) + " lags"
    if ("`vt'" == "bootstrap") {
        local vt "bootstrap, `e(boot)' (`=e(N_reps)' used)"
        local level = e(level_ci)
        tempname ci cil
        matrix `ci' = e(ci)
        matrix `cil' = e(ci_lr)
    }
    if ("`vt'" != "ols") di as txt "Standard errors: " as res "`vt'"
    _nk_head `level' "D.`e(depvar)'"
    local nm : colfullnames `b'
    local k = colsof(`b')
    forvalues j = 1/`k' {
        local n : word `j' of `nm'
        local bj = `b'[1, `j']
        local sj = sqrt(`V'[`j', `j'])
        local pc ""
        if ("`ci'" != "") local pc = strofreal(`ci'[`j', 1], "%18.0g") + " " + strofreal(`ci'[`j', 2], "%18.0g")
        _nk_line "`n'" `bj' `sj' `e(df_r)' `level' `pc'
    }
    di as txt "{hline 17}{c +}{hline 60}"
    di as txt %16s "Long run" " {c |}"
    local nm : colfullnames `bl'
    local k = colsof(`bl')
    forvalues j = 1/`k' {
        local n : word `j' of `nm'
        local bj = `bl'[1, `j']
        local sj = sqrt(`Vl'[`j', `j'])
        local pc ""
        if ("`ci'" != "") local pc = strofreal(`cil'[`j', 1], "%18.0g") + " " + strofreal(`cil'[`j', 2], "%18.0g")
        _nk_line "`n'" `bj' `sj' . `level' `pc'
    }
    di as txt "{hline 17}{c BT}{hline 60}"
    di as txt "* p<0.10, ** p<0.05, *** p<0.01. _p, _n: partial sums of rises and falls."
    local n1 : colfullnames `b'
    local n1 : word 1 of `n1'
    di as txt "The t-ratio of `n1' is nonstandard under no cointegration: {bf:nardlkit bounds}."
    if ("`ci'" != "") di as txt "Intervals: bootstrap percentile limits."
    if ("`ci'" != "" & e(tail) > 1.5 & e(tail) < .) {
        di as txt "The bootstrap long-run estimates have heavy tails: their standard errors are"
        di as txt "inflated by a few draws; read the percentile limits."
    }
    if ("`e(drop)'" != "") di as txt "Lines marked (restricted) were dropped by gets()."
end

// ------------------------------------------------------------------- predictions
program define _nk__predict
    syntax newvarname [if] [in], what(string)
    tempvar t v
    qui gen byte `t' = 0
    qui gen double `v' = .
    _nk_load, touse(`t')
    mata: nk_do_predict("`v'", "`t'", "`what'")
    marksample use, novarlist
    gen `typlist' `varlist' = `v' if `use'
end

program define _nk_partial, rclass
    syntax [, GENerate(name)]
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    if ("`generate'" == "") local generate ps_
    foreach v in `e(asymvars)' {
        confirm new variable `generate'`v'_p `generate'`v'_n
        local vp `vp' `generate'`v'_p
        local vn `vn' `generate'`v'_n
    }
    foreach v in `vp' `vn' {
        qui gen double `v' = .
    }
    mata: nk_do_ps("`vp'", "`vn'", "`t'")
    di as txt "partial sums created: " as res "`vp' `vn'"
    return local pos "`vp'"
    return local neg "`vn'"
end

// ---------------------------------------------------------------- critical values
program define _nk_cv, rclass
    syntax , K(integer) Obs(integer) [CASE(integer 3) Reps(integer 20000) SEED(string)]
    if (!inrange(`case', 1, 5)) {
        di as err "case() must be 1, 2, 3, 4 or 5"
        exit 198
    }
    if (`k' < 1) {
        di as err "k() must be at least 1"
        exit 198
    }
    _nk_seed `seed'
    tempname C
    mata: nk_do_cv(`obs', `k', `case', `reps', "`C'")
    di
    di as txt "Critical values, bounds tests: case `case', k = `k', T = `obs', `reps' draws"
    di as txt "{hline 10}{c TT}{hline 30}{c TT}{hline 30}"
    di as txt %9s " " " {c |}" _col(20) "I(0) lower bound" _col(43) "{c |}" _col(51) "I(1) upper bound"
    di as txt %9s "test" " {c |}" _col(13) %8s "10%" %9s "5%" %9s "1%" _col(43) "{c |}" %8s "10%" %9s "5%" %9s "1%"
    di as txt "{hline 10}{c +}{hline 30}{c +}{hline 30}"
    local i = 0
    foreach s in F t {
        local ++i
        di as txt %9s "`s'" " {c |}" as res _col(13) %8.3f `C'[`i',1] %9.3f `C'[`i',2] %9.3f `C'[`i',3] ///
            as txt _col(43) "{c |}" as res %8.3f `C'[`i',4] %9.3f `C'[`i',5] %9.3f `C'[`i',6]
    }
    di as txt "{hline 10}{c BT}{hline 30}{c BT}{hline 30}"
    matrix `C' = `C'[1..2, 1..6]
    matrix rownames `C' = F t
    matrix colnames `C' = I0_10 I0_5 I0_1 I1_10 I1_5 I1_1
    return matrix cv = `C'
end

// ------------------------------------------------------------------- bounds tests
program define _nk_verd, sclass
    args s l u side
    // 1 rejects, 0 does not, 2 inconclusive
    sreturn clear
    local v = 2
    if (`side' == 1) {
        if (`s' > `u') local v = 1
        if (`s' < `l') local v = 0
    }
    else {
        if (`s' < `u') local v = 1
        if (`s' > `l') local v = 0
    }
    sreturn local v `v'
end

program define _nk_decide, sclass
    args f t
    sreturn clear
    local d "Inconclusive: at least one statistic lies between its bounds."
    local c = 9
    if (`f' == 1 & `t' == 1) {
        local d "Levels relation: F and t both reject."
        local c = 1
    }
    if (`f' == 1 & `t' == 0) {
        local d "Degenerate: lagged y irrelevant. No levels relation."
        local c = 3
    }
    if (`f' == 0) {
        local d "No levels relation; the F test does not reject."
        local c = 4
    }
    sreturn local d "`d'"
    sreturn local c `c'
end

program define _nk_bounds, rclass
    syntax [, Reps(integer 20000) BOOTstrap(integer 0) BType(string) BLock(integer 0) ///
        RESiduals(string) SEED(string)]
    _nk_btype `btype'
    local bt = s(code)
    local bn "`s(name)'"
    if ("`residuals'" == "") local residuals unrestricted
    if (!inlist("`residuals'", "unrestricted", "restricted")) {
        di as err "residuals() must be unrestricted or restricted"
        exit 198
    }
    _nk_seed `seed'
    tempvar t
    qui gen byte `t' = 0
    // the bounds tests always come from the one-step ECM with classical variance
    _nk_load, touse(`t') twostep(0) vce(0)
    local ru = ("`residuals'" == "unrestricted")
    mata: nk_do_bounds(`reps', `bootstrap', `bt', `block', `ru')
    tempname ob c1 c2 kk bp bc
    matrix `ob' = nk_ob
    matrix `c1' = nk_cv1
    matrix `c2' = nk_cv2
    matrix `kk' = nk_kk
    matrix `bp' = nk_bp
    matrix `bc' = nk_bcv
    di
    di as txt "Bounds tests for a levels relation" _col(52) "case " as res e(case) as txt ", N = " as res e(N)
    di as txt "Critical values simulated at this sample size, `reps' replications"
    local np = 1 + (`kk'[1,1] != `kk'[1,2])
    forvalues g = 1/`np' {
        local k = `kk'[1, `g']
        local w "each decomposed variable counted once (conservative)"
        if (`g' == 2) local w "each partial sum counted (liberal)"
        if (`np' == 1) local w "regressors in levels"
        di
        di as txt "k = " as res `k' as txt ", `w'"
        di as txt "{hline 5}{c TT}{hline 9}{c TT}{hline 22}{c TT}{hline 22}{c TT}{hline 15}"
        di as txt %4s " " " {c |}" %8s " " " {c |}" _col(18) "I(0) critical values" _col(39) "{c |}" ///
            " I(1) critical values {c |}" "    p-values"
        di as txt %4s " " " {c |}" %8s "stat" " {c |}" %7s "10%" %7s "5%" %7s "1%" " {c |}" ///
            %7s "10%" %7s "5%" %7s "1%" " {c |}" %7s "I(0)" %7s "I(1)"
        di as txt "{hline 5}{c +}{hline 9}{c +}{hline 22}{c +}{hline 22}{c +}{hline 15}"
        local i = 0
        foreach s in F t {
            local ++i
            local o = `ob'[1, `i']
            di as txt %4s "`s'" " {c |}" as res %8.3f `o' as txt " {c |}" as res ///
                %7.2f `c`g''[`i',1] %7.2f `c`g''[`i',2] %7.2f `c`g''[`i',3] as txt " {c |}" as res ///
                %7.2f `c`g''[`i',4] %7.2f `c`g''[`i',5] %7.2f `c`g''[`i',6] as txt " {c |}" as res ///
                %7.3f `c`g''[`i',7] %7.3f `c`g''[`i',8]
            local side = 1
            if ("`s'" == "t") local side = -1
            _nk_verd `o' `c`g''[`i',2] `c`g''[`i',5] `side'
            local v`i' = s(v)
        }
        di as txt "{hline 5}{c BT}{hline 9}{c BT}{hline 22}{c BT}{hline 22}{c BT}{hline 15}"
        _nk_decide `v1' `v2'
        di as txt "At 5%: " as res "`s(d)'"
        return local decision`g' "`s(d)'"
        return scalar dcode`g' = real("`s(c)'")
    }
    di
    if ("`e(fixedvars)'" != "") {
        di as txt "fixed(): the critical values ignore these terms. That is harmless for one-off"
        di as txt "or seasonal dummies; for a step dummy rely on {bf:bootstrap(#)}."
        di
    }
    di as txt "The tests take `e(depvar)' as I(1); check with {bf:nardlkit unitroot}."
    if (`bootstrap' > 0) {
        di
        di as txt "Bootstrap, `bn', `bootstrap' replications; `residuals' residuals"
        di as txt "{hline 6}{c TT}{hline 10}{c TT}{hline 27}{c TT}{hline 10}"
        di as txt %5s " " " {c |}" %9s "stat" " {c |}" %8s "10%" %9s "5%" %9s "1%" " {c |}" %9s "p"
        di as txt "{hline 6}{c +}{hline 10}{c +}{hline 27}{c +}{hline 10}"
        local i = 0
        foreach s in F t {
            local ++i
            _nk_star `bp'[1,`i']
            di as txt %5s "`s'" " {c |}" as res %9.3f `ob'[1,`i'] as txt " {c |}" as res ///
                %8.3f `bc'[`i',1] %9.3f `bc'[`i',2] %9.3f `bc'[`i',3] as txt " {c |}" as res ///
                %8.3f `bp'[1,`i'] as txt "`s(star)'"
            local v`i' = (`bp'[1, `i'] < .05)
        }
        di as txt "{hline 6}{c BT}{hline 10}{c BT}{hline 27}{c BT}{hline 10}"
        _nk_decide `v1' `v2'
        di as txt "At 5%: " as res "`s(d)'"
        return local decision_boot "`s(d)'"
        return scalar dcode_boot = real("`s(c)'")
        matrix colnames `bp' = F t
        matrix rownames `bc' = F t
        matrix colnames `bc' = cv10 cv5 cv1
        return matrix p_boot = `bp'
        return matrix cv_boot = `bc'
        tempname dr
        matrix `dr' = nk_bdraw
        matrix colnames `dr' = F t
        return matrix draws = `dr'
        matrix drop nk_bdraw
    }
    foreach m in c1 c2 {
        matrix rownames ``m'' = F t
        matrix colnames ``m'' = I0_10 I0_5 I0_1 I1_10 I1_5 I1_1 p_I0 p_I1
    }
    return scalar F = `ob'[1,1]
    return scalar t = `ob'[1,2]
    return scalar k_cons = `kk'[1,1]
    return scalar k_lib = `kk'[1,2]
    return matrix cv_cons = `c1'
    return matrix cv_lib = `c2'
    foreach m in nk_ob nk_cv1 nk_cv2 nk_kk nk_bp nk_bcv {
        capture matrix drop `m'
    }
end

// ----------------------------------------------------------------- symmetry tests
program define _nk_symmetry, rclass
    syntax [, BOOTstrap(integer 0) BType(string) BLock(integer 0) Null(string) ///
        METhod(string) RESiduals(string) SEED(string)]
    // published schemes: syg (2014, Section 9.3), gs (2026, Section 2.4), cho (2026, Section 6)
    if ("`method'" == "") local method gs
    if (!inlist("`method'", "gs", "syg", "cho")) {
        di as err "method() must be gs, syg or cho"
        exit 198
    }
    local rej = ("`method'" == "syg")
    if ("`btype'" == "") {
        local btype wild
        if ("`method'" != "gs") local btype iid
    }
    if ("`null'" == "") {
        local null own
        if ("`method'" == "cho") local null ardl
    }
    if ("`residuals'" == "") {
        local residuals restricted
        if ("`method'" == "syg") local residuals unrestricted
    }
    if (!inlist("`residuals'", "unrestricted", "restricted")) {
        di as err "residuals() must be unrestricted or restricted"
        exit 198
    }
    local ru = ("`residuals'" == "unrestricted")
    _nk_btype `btype'
    local bt = s(code)
    local bn "`s(name)'"
    if ("`null'" == "") local null own
    if (!inlist("`null'", "own", "ardl")) {
        di as err "null() must be own or ardl"
        exit 198
    }
    _nk_seed `seed'
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    local ar = ("`null'" == "ardl")
    mata: nk_do_sym(`bootstrap', `bt', `block', `ar', `ru', `rej')
    tempname S
    matrix `S' = nk_sym
    di
    di as txt "Symmetry tests (Wald); " as res "`e(method)'"
    di as txt "{hline 33}{c TT}{hline 44}"
    di as txt %32s "Null hypothesis" " {c |}" %9s "W" %4s "df" %9s "p chi2" %9s "p F" %9s "p boot"
    di as txt "{hline 33}{c +}{hline 44}"
    local n1 "Long run: b+ = b-"
    local n2 "Short run, sums of lags equal"
    local n3 "Short run, lag by lag"
    local n4 "Impact effect"
    local n5 "Long run and lag-by-lag"
    local n6 "Long run, primitive estimator"
    local n7 "Joint, primitive estimator"
    forvalues j = 1/7 {
        if (`S'[`j', 1] < .) {
            if (`j' == 6) di as txt "{hline 33}{c +}{hline 44}"
            local pc "      -"
            local pf "      -"
            local pb "      -"
            if (`S'[`j', 3] < .) {
                local pc : di %7.4f `S'[`j', 3]
                local pf : di %7.4f `S'[`j', 4]
            }
            local pp = `S'[`j', 3]
            if (`S'[`j', 5] < .) {
                local pb : di %7.4f `S'[`j', 5]
                local pp = `S'[`j', 5]
            }
            _nk_star `pp'
            di as txt %32s "`n`j''" " {c |}" as res %9.3f `S'[`j',1] %4.0f `S'[`j',2] ///
                %9s "`pc'" %9s "`pf'" %9s "`pb'" as txt " `s(star)'"
        }
    }
    di as txt "{hline 33}{c BT}{hline 44}"
    local ka : word count `e(asymvars)'
    if (`ka' > 1) {
        tempname Sv
        matrix `Sv' = nk_symv
        di as txt "The tests above cover all decomposed variables jointly. One at a time:"
        di as txt "{hline 33}{c TT}{hline 44}"
        local c = 0
        local rn ""
        foreach v in `e(asymvars)' {
            foreach w in "long run" "short run, sums" "short run, lag by lag" "impact" {
                local ++c
                // with q = 1 the three short-run tests are one and the same
                local show = (`Sv'[`c', 1] < .)
                if (e(q) == 1 & inlist("`w'", "short run, lag by lag", "impact")) local show = 0
                if (`show') {
                    local pb "      -"
                    local pp = `Sv'[`c', 3]
                    if (`Sv'[`c', 5] < .) {
                        local pb : di %7.4f `Sv'[`c', 5]
                        local pp = `Sv'[`c', 5]
                    }
                    _nk_star `pp'
                    local lb = abbrev("`v'", 9) + ": `w'"
                    di as txt %32s "`lb'" " {c |}" as res %9.3f `Sv'[`c',1] %4.0f `Sv'[`c',2] ///
                        %9.4f `Sv'[`c',3] %9.4f `Sv'[`c',4] %9s "`pb'" as txt " `s(star)'"
                }
            }
            local rn `rn' `v':LR `v':SR_sum `v':SR_pair `v':impact
        }
        di as txt "{hline 33}{c BT}{hline 44}"
        matrix rownames `Sv' = `rn'
        matrix colnames `Sv' = W df p_chi2 p_F p_boot
        return matrix byvar = `Sv'
        matrix drop nk_symv
    }
    tempname eb
    matrix `eb' = e(b)
    if (`bootstrap' > 0) {
        di as txt "Bootstrap: `bn', `bootstrap' replications; null: `null'; `residuals' residuals."
        di as txt "Stars follow the bootstrap p."
        return local boot "`method' `btype' `null' `residuals'"
    }
    else if (e(N) <= 100 | `eb'[1, 1] > -.1) {
        di as txt "Short sample or slow error correction: the Wald tests may over-reject."
        di as txt "Shin, Yu, and Greenwood-Nimmo (2014) suggest a bootstrap here:"
        di as txt "{bf:nardlkit symmetry, bootstrap(999) method(syg)}"
    }
    if (`S'[6, 1] < . & `bootstrap' == 0) {
        di as txt "The primitive statistics have no chi-squared limit;"
        di as txt "add {bf:bootstrap(#)} for a p-value."
    }
    if (`S'[1, 1] < . & e(case) < 4) {
        di as txt "No trend in the model: a drift in y alone can reject long-run symmetry."
        di as txt "Check with {bf:nardlkit drift}."
    }
    matrix rownames `S' = LR SR_sum SR_pair impact joint LR_prim joint_prim
    matrix colnames `S' = W df p_chi2 p_F p_boot
    return scalar W_lr = `S'[1,1]
    return scalar p_lr = `S'[1,3]
    return scalar pb_lr = `S'[1,5]
    return scalar W_sr = `S'[2,1]
    return scalar p_sr = `S'[2,3]
    return scalar pb_sr = `S'[2,5]
    if (`bootstrap' > 0) {
        tempname dr
        matrix `dr' = nk_bdraw
        matrix colnames `dr' = LR SR_sum SR_pair impact joint LR_prim joint_prim
        return matrix draws = `dr'
        matrix drop nk_bdraw
    }
    return matrix tests = `S'
    matrix drop nk_sym
end

// ---------------------------------------------------------------- drift benchmark
program define _nk_drift, rclass
    syntax [, QUIet]
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    mata: nk_do_drift()
    tempname D
    matrix `D' = nk_drift
    if ("`quiet'" == "") {
        di
        di as txt "Drift benchmark for the long-run asymmetry"
        di as txt "{hline 18}{c TT}{hline 56}"
        di as txt %17s " " " {c |}" %13s "b+ - b-" %14s "benchmark" %14s "mean |Dx|/2" %12s "ratio"
        di as txt "{hline 18}{c +}{hline 56}"
        local i = 0
        foreach v in `e(asymvars)' {
            local ++i
            di as txt %17s abbrev("`v'", 17) " {c |}" as res %13.5g `D'[`i',1] %14.5g `D'[`i',2] ///
                %14.5g `D'[`i',3] %12.3f `D'[`i',4]
        }
        di as txt "{hline 18}{c BT}{hline 56}"
        di as txt "Mean growth of y: " as res %9.5g nk_dy as txt "; not explained by the linear regressors: " as res %9.5g nk_dyx
        if (e(case) >= 4) di as txt "The model has a trend, so the drift is not forced onto the two branches."
        else di as txt "A ratio near 1: the asymmetry only reproduces the drift of y. Try case(5)."
    }
    matrix rownames `D' = `e(asymvars)'
    matrix colnames `D' = asymmetry benchmark mu ratio
    return scalar ratio = `D'[1,4]
    return matrix drift = `D'
    matrix drop nk_drift
end

// ------------------------------------------------------------ dynamic multipliers
program define _nk_multipliers, rclass
    syntax [, Horizon(integer 24) BOOTstrap(integer 0) BType(string) BLock(integer 0) ///
        Level(cilevel) SEED(string) METhod(string) NOTable]
    local tw = (strpos("`e(method)'", "two-step") > 0)
    local own `tw'
    if ("`method'" != "") {
        if (!inlist("`method'", "onestep", "twostep")) {
            di as err "method() must be onestep or twostep"
            exit 198
        }
        local tw = ("`method'" == "twostep")
        if (`tw' & !inlist(e(case), 3, 5)) {
            di as err "the two-step estimator is defined for case(3) and case(5)"
            exit 198
        }
    }
    if ("`btype'" == "") {
        local btype iid
        if (`tw') local btype block
    }
    _nk_btype `btype'
    local bt = s(code)
    local bn "`s(name)'"
    _nk_seed `seed'
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t') twostep(`tw')
    mata: nk_do_mult(`horizon', `bootstrap', `bt', `block', `level' / 100)
    tempname M L U
    matrix `M' = nk_M
    matrix `L' = nk_LO
    matrix `U' = nk_HI
    local ka : word count `e(asymvars)'
    local kz : word count `e(linvars)'
    foreach v in `e(asymvars)' {
        local a `a' `v'_p
        local b `b' `v'_n
        local d `d' `v'_diff
    }
    local cn `a' `b' `e(linvars)' `d'
    forvalues h = 0/`horizon' {
        local rn `rn' h`h'
    }
    foreach m in M L U {
        matrix colnames ``m'' = `cn'
        matrix rownames ``m'' = `rn'
    }
    if ("`notable'" == "") {
        di
        di as txt "Cumulative dynamic multipliers: response of `e(depvar)' to a unit change"
        if (`bootstrap' > 0) di as txt "`level'% percentile intervals, `bn' bootstrap, " nk_ok " of `bootstrap' draws kept"
        local shown 0 1 2 4 8 12 16 20 24 36 48 60
        local i = 0
        foreach v in `e(asymvars)' {
            local ++i
            local j2 = `ka' + `i'
            local j3 = 2 * `ka' + `kz' + `i'
            di
            di as txt "{hline 9}{c TT}{hline 66}"
            di as txt %8s "horizon" " {c |}" %11s "`=abbrev("`v'", 9)'+" %11s "`=abbrev("`v'", 9)'-" %12s "difference" _col(48) "[`level'% int., difference]"
            di as txt "{hline 9}{c +}{hline 66}"
            forvalues h = 0/`horizon' {
                local in : list h in shown
                if (`in' | `h' == `horizon') {
                    local r = `h' + 1
                    di as txt %8.0f `h' " {c |}" as res %11.4f `M'[`r',`i'] %11.4f `M'[`r',`j2'] %12.4f `M'[`r',`j3'] _continue
                    if (`bootstrap' > 0) di as res _col(47) %11.4f `L'[`r',`j3'] %12.4f `U'[`r',`j3']
                    else di
                }
            }
            di as txt "{hline 9}{c BT}{hline 66}"
        }
        if (`bootstrap' > 0) {
            tempname C bl
            matrix `C' = nk_blci
            matrix `bl' = `M'[rowsof(`M'), 1...]
            if (`own' == `tw') matrix `bl' = e(b_lr)
            else di as txt "(the value at the last horizon stands for the long run)"
            di
            di as txt "Long-run coefficients, bootstrap `level'% intervals"
            local n : colfullnames `bl'
            forvalues j = 1/`=rowsof(`C')' {
                local w : word `j' of `n'
                di as txt %18s "`w'" as res %12.4f `bl'[1,`j'] "   [" %9.4f `C'[`j',1] "," %9.4f `C'[`j',2] " ]"
            }
            matrix colnames `C' = lower upper
            return matrix lr_ci = `C'
            matrix drop nk_blci
        }
    }
    return scalar horizon = `horizon'
    return scalar kept = nk_ok
    return scalar level = `level'
    return matrix m = `M'
    return matrix lower = `L'
    return matrix upper = `U'
    foreach m in nk_M nk_LO nk_HI {
        capture matrix drop `m'
    }
end

// ----------------------------------------------------------- residual diagnostics
program define _nk_diagnostics, rclass
    syntax [, LAGs(integer 4)]
    tempvar t v
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    mata: nk_do_diag(`lags')
    tempname D C
    matrix `D' = nk_diag
    matrix `C' = nk_cusum
    di
    di as txt "Residual diagnostics"
    di as txt "{hline 44}{c TT}{hline 34}"
    di as txt %43s "Test" " {c |}" %11s "statistic" %6s "df" %11s "p"
    di as txt "{hline 44}{c +}{hline 34}"
    local n1 "Serial correlation, Breusch-Godfrey(1)"
    local n2 "Serial correlation, Breusch-Godfrey(`lags')"
    local n3 "ARCH(`lags')"
    local n4 "Heteroskedasticity, Breusch-Pagan-Godfrey"
    local n5 "Functional form, RESET F"
    local n6 "Normality, Jarque-Bera"
    forvalues j = 1/6 {
        _nk_star `D'[`j',3]
        di as txt %43s "`n`j''" " {c |}" as res %11.3f `D'[`j',1] %6.0f `D'[`j',2] %11.4f `D'[`j',3] as txt " `s(star)'"
    }
    di as txt "{hline 44}{c BT}{hline 34}"
    local w "inside"
    if (`D'[7, 1] > 1) local w "outside"
    di as txt "CUSUM: path stays " as res "`w'" as txt " the 5% lines (largest ratio " as res %5.3f `D'[7,1] as txt ")"
    if (strpos("`e(method)'", "two-step")) {
        qui gen double `v' = .
        mata: nk_do_predict("`v'", "`t'", "ect")
        qui pperron `v' if `t', noconstant
        di as txt "First-step residual, Phillips-Perron Z(t): " as res %7.3f r(Zt)
        return scalar pp_ect = r(Zt)
    }
    matrix `D' = `D'[1..6, 1..3]
    matrix rownames `D' = BG1 BG`lags' ARCH BPG RESET JB
    matrix colnames `D' = stat df p
    matrix colnames `C' = obs cusum cusumsq
    return matrix tests = `D'
    return matrix cusum = `C'
    matrix drop nk_diag nk_cusum
end

// ------------------------------------------------------------ specification table
program define _nk_compare, rclass
    syntax [, NOTwostep STEPs EXPort(string) VARiable(name)]
    _nk_var `variable'
    local iv = s(i)
    local v "`s(v)'"
    if ("`steps'" != "" | `"`export'"' != "") {
        _nk_steps, export(`"`export'"')
        return add
        exit
    }
    tempvar t
    qui gen byte `t' = 0
    tempname R r
    local sets "0 0 0;0 1 0;1 0 0;1 1 0"
    local names `""LR, SR asymmetric" "SR sums equal" "LR symmetric" "LR, SR symmetric""'
    if ("`notwostep'" == "" & inlist(e(case), 3, 5)) {
        local sets "`sets';0 0 1;0 1 1"
        local names `"`names' "2-step asymmetric" "2-step, SR equal""'
    }
    local n : word count `names'
    di
    di as txt "Specifications with the lags of the fitted model, NARDL(" e(p) "," e(q) "), case " e(case)
    di as txt "{hline 18}{c TT}{hline 60}"
    di as txt %17s "Specification" " {c |}" %9s "adjust." %9s "`=abbrev("`v'",7)'+" %9s "`=abbrev("`v'",7)'-" ///
        %7s "adj.R2" %7s "AIC" %7s "BIC" %6s "F" %6s "t"
    di as txt "{hline 18}{c +}{hline 60}"
    tokenize "`sets'", parse(";")
    forvalues i = 1/`n' {
        local a = 2 * `i' - 1
        local s "``a''"
        local lr : word 1 of `s'
        local sr : word 2 of `s'
        local tw : word 3 of `s'
        _nk_load, touse(`t') lr(`lr') sr(`sr') twostep(`tw') nodrop
        mata: nk_do_cmp("`r'", `iv')
        matrix `R' = nullmat(`R') \ `r'
        local nm : word `i' of `names'
        di as txt %17s "`nm'" " {c |}" as res %9.4f `r'[1,1] %9.4f `r'[1,3] %9.4f `r'[1,5] ///
            %7.3f `r'[1,7] %7.3f `r'[1,8] %7.3f `r'[1,9] _continue
        if (`r'[1,10] < .) di as res %6.2f `r'[1,10] %6.2f `r'[1,11]
        else di as txt %6s "-" %6s "-"
        foreach j in 2 4 6 {
            local s`j' : di %6.4f `r'[1,`j']
            local s`j' = "(" + strtrim("`s`j''") + ")"
        }
        di as txt %17s " " " {c |}" %9s "`s2'" %9s "`s4'" %9s "`s6'"
    }
    di as txt "{hline 18}{c BT}{hline 60}"
    di as txt "Standard errors in parentheses. F and t: bounds statistics."
    matrix colnames `R' = rho se_rho b_p se_p b_n se_n r2_a aic bic F t
    return matrix table = `R'
end

// -------------------------------------------------------------------- lag table
program define _nk_lags, rclass
    syntax [, TOP(integer 5)]
    if ("`e(cmd)'" != "nardlkit") error 301
    tempname I J
    capture matrix `I' = e(ic)
    if (_rc | `"`e(select)'"' == "") {
        di as err "the lags were fixed by lags(); refit without lags() to store the criteria"
        exit 301
    }
    if (colsof(`I') < 5) {
        di as err "no lag criteria stored"
        exit 301
    }
    foreach c in 4 5 {
        mata: st_matrix("`J'", sort(st_matrix("`I'"), `c'))
        local w AIC
        if (`c' == 5) local w BIC
        di
        di as txt "Best models by `w' (n ln(rss/n) + penalty)"
        di as txt %6s "p" %6s "q" %6s "qz" %14s "AIC" %14s "BIC"
        forvalues i = 1/`=min(`top', rowsof(`J'))' {
            di as res %6.0f `J'[`i',1] %6.0f `J'[`i',2] %6.0f `J'[`i',3] %14.3f `J'[`i',4] %14.3f `J'[`i',5]
        }
    }
    return matrix ic = `I'
end

// ------------------------------------------------- sign-split innovation models
program define _nk_ivars, sclass
    // variables: from the command line, or from the fitted model
    syntax [anything] [, FORcing(string)]
    sreturn clear
    if ("`anything'" == "") {
        if ("`e(cmd)'" != "nardlkit") {
            di as err "give the dependent variable and forcing(), or fit a model first"
            exit 301
        }
        sreturn local y "`e(depvar)'"
        local x "`forcing'"
        if ("`x'" == "") local x : word 1 of `e(asymvars)'
        sreturn local x "`x'"
        sreturn local z "`e(linvars)'"
        exit
    }
    unab v : `anything'
    gettoken y z : v
    if ("`forcing'" == "") {
        di as err "forcing() is required"
        exit 198
    }
    unab x : `forcing', max(1)
    sreturn local y "`y'"
    sreturn local x "`x'"
    sreturn local z "`z'"
end

program define _nk_innov, rclass
    syntax [anything] [if] [in] [, FORcing(string) MAXLags(numlist integer min=2 max=2 >=0) ///
        LAGs(numlist integer min=2 max=2 >=0) ZLAGs(integer 1) ARMax(integer 12) AR(integer 0) BIC ///
        Horizon(integer 24) BOOTstrap(integer 499) DEPendent HYBrid STATE THReshold(real 0) ///
        Level(cilevel) SEED(string) NOTable]
    _nk_ivars `anything', forcing(`forcing')
    local y "`s(y)'"
    local x "`s(x)'"
    local z "`s(z)'"
    if ("`hybrid'" != "" & "`state'" != "") {
        di as err "hybrid and state cannot be combined"
        exit 198
    }
    marksample touse, novarlist
    if ("`anything'" == "") {
        qui tsset
        qui replace `touse' = 0 if `r(timevar)' < e(tmin) | `r(timevar)' > e(tmax)
    }
    markout `touse' `y' `x' `z'
    qui tsreport if `touse'
    if (r(N_gaps) > 0) {
        di as err "the sample has gaps"
        exit 459
    }
    if ("`maxlags'" == "") local maxlags 12 12
    local P : word 1 of `maxlags'
    local Q : word 2 of `maxlags'
    local pf = -1
    local qf = -1
    if ("`lags'" != "") {
        local pf : word 1 of `lags'
        local qf : word 2 of `lags'
    }
    _nk_seed `seed'
    local h = ("`hybrid'" != "")
    local s = ("`state'" != "")
    local dw = ("`dependent'" != "")
    local bi = ("`bic'" != "")
    mata: nk_do_innov("`y'", "`x'", "`z'", "`touse'", "`P' `Q' `zlags' `armax' `ar' `horizon' `bootstrap' `dw' `=`level'/100' `pf' `qf' `h' `s' `threshold' `bi'")
    tempname M S L U
    matrix `M' = nk_M
    matrix `S' = nk_SE
    matrix `L' = nk_LO
    matrix `U' = nk_HI
    local what "Sign-split innovation distributed lag"
    if (`h') local what "Hybrid ECM with sign-split innovations"
    if (`s') local what "State-dependent distributed lag (level split at `threshold')"
    if ("`notable'" == "") {
        di
        di as txt "`what'" _col(56) "Observations" _col(70) "= " as res %7.0f nk_n
        di as txt "D.`y' on `x': ADL(" as res nk_p as txt "," as res nk_q as txt ")" _col(56) "Adj. R2" _col(70) "= " as res %7.4f nk_r2a
        if (!`s') di as txt "Innovations from AR(" as res nk_m as txt "); one s.d. = " as res %8.5g nk_sig
        else      di as txt "Response to a one-period unit pulse"
        di as txt "{hline 9}{c TT}{hline 68}"
        di as txt %8s "horizon" " {c |}" %9s "m+" %9s "m-" %9s "m+ - m-" %9s "HAC se" %7s "p" _continue
        if (`bootstrap' > 0) di as txt _col(57) "[`level'% boot. interval]"
        else di
        di as txt "{hline 9}{c +}{hline 68}"
        local shown 0 1 3 6 12 18 24 36 48
        forvalues j = 0/`horizon' {
            local in : list j in shown
            if (`in' | `j' == `horizon') {
                local r = `j' + 1
                local p = 2 * normal(-abs(`M'[`r',3] / `S'[`r',3]))
                _nk_star `p'
                di as txt %8.0f `j' " {c |}" as res %9.4f `M'[`r',1] %9.4f `M'[`r',2] %9.4f `M'[`r',3] ///
                    %9.4f `S'[`r',3] %7.3f `p' as txt %-3s "`s(star)'" _continue
                if (`bootstrap' > 0) di as res _col(56) %10.4f `L'[`r',3] %11.4f `U'[`r',3]
                else di
            }
        }
        di as txt "{hline 9}{c BT}{hline 68}"
        di as txt "m+: response to a rise. m-: minus the response to a fall."
        if (`s') di as txt "Cumulative effect: high state " as res %9.4f nk_lr[1,1] as txt ", low state " as res %9.4f nk_lr[1,2]
    }
    foreach m in M S L U {
        matrix colnames ``m'' = pos neg diff
    }
    return scalar N = nk_n
    return scalar p = nk_p
    return scalar q = nk_q
    return scalar ar = nk_m
    return scalar sigma = nk_sig
    return scalar r2_a = nk_r2a
    return scalar horizon = `horizon'
    return local forcing "`x'"
    return local depvar "`y'"
    tempname lr
    matrix `lr' = nk_lr
    matrix colnames `lr' = pos neg
    return matrix cumulative = `lr'
    return matrix m = `M'
    return matrix se = `S'
    return matrix lower = `L'
    return matrix upper = `U'
    foreach m in nk_M nk_SE nk_LO nk_HI nk_ab nk_ib nk_iV nk_lr nk_ics {
        capture matrix drop `m'
    }
end

program define _nk_lp, rclass
    syntax [anything] [if] [in] [, FORcing(string) LAGs(integer 12) AR(integer 0) ARMax(integer 12) ///
        Horizon(integer 24) NOTable]
    _nk_ivars `anything', forcing(`forcing')
    local y "`s(y)'"
    local x "`s(x)'"
    local z "`s(z)'"
    marksample touse, novarlist
    if ("`anything'" == "") {
        qui tsset
        qui replace `touse' = 0 if `r(timevar)' < e(tmin) | `r(timevar)' > e(tmax)
    }
    markout `touse' `y' `x' `z'
    mata: nk_do_lp("`y'", "`x'", "`z'", "`touse'", `ar', `armax', `lags', `horizon')
    tempname M S
    matrix `M' = nk_M
    matrix `S' = nk_SE
    if ("`notable'" == "") {
        di
        di as txt "Local projections of `y' on signed innovations of `x', one s.d. = " as res %8.5g nk_sig
        di as txt "{hline 9}{c TT}{hline 62}"
        di as txt %8s "horizon" " {c |}" %11s "m+" %11s "m-" %11s "m+ - m-" %10s "HAC se" %9s "p"
        di as txt "{hline 9}{c +}{hline 62}"
        local shown 0 1 3 6 12 18 24 36 48
        forvalues j = 0/`horizon' {
            local in : list j in shown
            if (`in' | `j' == `horizon') {
                local r = `j' + 1
                local p = 2 * normal(-abs(`M'[`r',3] / `S'[`r',3]))
                _nk_star `p'
                di as txt %8.0f `j' " {c |}" as res %11.4f `M'[`r',1] %11.4f `M'[`r',2] %11.4f `M'[`r',3] ///
                    %10.4f `S'[`r',3] %9.3f `p' as txt " `s(star)'"
            }
        }
        di as txt "{hline 9}{c BT}{hline 62}"
    }
    foreach m in M S {
        matrix colnames ``m'' = pos neg diff
    }
    return scalar ar = nk_m
    return scalar sigma = nk_sig
    return scalar horizon = `horizon'
    return matrix m = `M'
    return matrix se = `S'
    foreach m in nk_M nk_SE nk_ab {
        capture matrix drop `m'
    }
end

// ------------------------------------------------------------ diagnostic protocol
program define _nk_protocol, rclass
    syntax [, BOOTstrap(integer 999) Reps(integer 10000) GRIDreps(integer 199) MAXLags(integer 8) SEED(string)]
    if ("`e(cmd)'" != "nardlkit") error 301
    _nk_seed `seed'
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    tempname U B D S3 S5
    local vars `e(depvar)' `e(asymvars)' `e(linvars)'
    mata: nk_do_unit("`vars'", "`t'", `maxlags', 0, "`U'")
    di
    di as txt "{bf:Diagnostic protocol for a partial-sum asymmetry}"
    di as txt "Golitsis and Szamosi (2026), Section 2.6"
    di
    di as txt "{bf:(a) Integration} (ADF lags by BIC; KPSS with Bartlett window)"
    di as txt "{hline 16}{c TT}{hline 30}{c TT}{hline 30}"
    di as txt %15s " " " {c |}" %18s "constant" %12s " " "{c |}" %22s "constant and trend"
    di as txt %15s " " " {c |}" %6s "lags" %11s "ADF" %11s "KPSS" "  {c |}" %6s "lags" %11s "ADF" %11s "KPSS"
    di as txt "{hline 16}{c +}{hline 30}{c +}{hline 30}"
    local i = 0
    foreach v of local vars {
        local ++i
        di as txt %15s abbrev("`v'", 15) " {c |}" as res %6.0f `U'[`i',1] %11.3f `U'[`i',2] %11.3f `U'[`i',3] ///
            as txt "  {c |}" as res %6.0f `U'[`i',4] %11.3f `U'[`i',5] %11.3f `U'[`i',6]
    }
    di as txt "{hline 16}{c BT}{hline 30}{c BT}{hline 30}"
    di as txt "Asymptotic 5% values: ADF -2.86 and -3.41; KPSS 0.463 and 0.146."
    mata: nk_do_branch(`maxlags', .95, `gridreps', 25)
    matrix `B' = nk_branch
    di
    di as txt "{bf:(b) The two branches}"
    di as txt "{hline 16}{c TT}{hline 61}"
    di as txt %15s " " " {c |}" %10s "corr(+,-)" %9s "VIF" %9s "EG t" %9s "AR sum" "   95% grid interval"
    di as txt "{hline 16}{c +}{hline 61}"
    local i = 0
    local st = 0
    foreach v in `e(asymvars)' {
        local ++i
        di as txt %15s abbrev("`v'", 15) " {c |}" as res %10.4f `B'[`i',1] %9.1f `B'[`i',2] %9.3f `B'[`i',3] ///
            %9.4f `B'[`i',5] "   [" %6.3f `B'[`i',7] ", " %6.3f `B'[`i',8] "]"
        // stationary: ADF rejects at 5% or the grid interval stays below one
        local a = `U'[`i' + 1, 2]
        if (`a' < -2.86 | (`B'[`i', 8] < 1)) {
            local st = 1
            local sv `sv' `v'
        }
    }
    di as txt "{hline 16}{c BT}{hline 61}"
    di as txt "EG t: Engle-Granger test between the branches (5% value about -3.34)."
    di as txt "Correlation and VIF are descriptive: they do not separate I(0) from I(1)."
    if (`st') di as res "`sv'" as txt ": evidence of stationarity. The branches are then cointegrated by construction."
    else      di as txt "No evidence that a decomposed variable is stationary."
    di
    di as txt "{bf:(c) Deterministic terms}"
    qui _nk_drift, quiet
    matrix `D' = r(drift)
    local c = e(case)
    local names "without trend (case 3)|with trend (case 5)"
    di as txt "{hline 23}{c TT}{hline 54}"
    di as txt %22s " " " {c |}" %11s "b+ - b-" %11s "benchmark" %9s "W" %10s "p HAC" %12s "p bootstrap"
    di as txt "{hline 23}{c +}{hline 54}"
    foreach cs in 3 5 {
        local lb "without trend (case 3)"
        if (`cs' == 5) local lb "with trend (case 5)"
        _nk_load, touse(`t') case(`cs') twostep(0) vce(2) lr(0)
        mata: nk_do_drift()
        mata: nk_do_sym(`bootstrap', 2, 0, 0)
        matrix `S`cs'' = nk_sym
        di as txt %22s "`lb'" " {c |}" as res %11.5g nk_drift[1,1] %11.5g nk_drift[1,2] %9.3f nk_sym[1,1] ///
            %10.4f nk_sym[1,4] %12.4f nk_sym[1,5]
        local pb`cs' = nk_sym[1,5]
        local as`cs' = nk_drift[1,1]
        local bm`cs' = nk_drift[1,2]
    }
    di as txt "{hline 23}{c BT}{hline 54}"
    di as txt "Restricted recursive wild bootstrap, `bootstrap' replications."
    if ("`e(linvars)'" != "") {
        foreach cs in 3 5 {
            _nk_load, touse(`t') case(`cs') twostep(0) vce(0) lr(0) sr(0) nodrop
            mata: nk_do_nox(`reps')
            di as txt "Case `cs' without the decomposed variables: F = " as res %6.2f nk_noxs[1,1] ///
                as txt " (5% I(1) " as res %5.2f nk_nox[1,5] as txt "), t = " as res %6.2f nk_noxs[1,2] ///
                as txt " (" as res %5.2f nk_nox[2,5] as txt ")"
        }
    }
    di
    di as txt "{bf:(d) Is there a levels relation?}"
    _nk_load, touse(`t') twostep(0) vce(0)
    mata: nk_do_bounds(`reps', `bootstrap', 2, 0, 0)
    di as txt "F = " as res %6.3f nk_ob[1,1] as txt " (bootstrap p " as res %5.3f nk_bp[1,1] as txt ")   t = " ///
        as res %6.3f nk_ob[1,2] as txt " (" as res %5.3f nk_bp[1,2] as txt ")"
    return scalar p_F = nk_bp[1,1]
    return scalar p_t = nk_bp[1,2]
    di
    di as txt "{bf:(e) Reading}"
    local rat = `as3' / `bm3'
    local verdict "no long-run asymmetry in either specification"
    if (`pb3' < .05 & `pb5' >= .05) local verdict "the asymmetry vanishes with a trend: it was the drift"
    if (`pb3' < .05 & `pb5' < .05)  local verdict "the asymmetry survives the trend and the bootstrap"
    if (`pb3' >= .05 & `pb5' < .05) local verdict "the asymmetry appears only with a trend"
    di as txt "Long run at 5%: " as res "`verdict'" as txt "."
    di as txt "Estimated asymmetry over drift benchmark, without trend: " as res %6.3f `rat'
    if (`st') di as txt "Stationary forcing variable: also measure asymmetry with {bf:nardlkit innov}."
    return local verdict "`verdict'"
    return scalar pb_case3 = `pb3'
    return scalar pb_case5 = `pb5'
    return scalar ratio = `rat'
    return scalar stationary = `st'
    matrix rownames `U' = `vars'
    matrix colnames `U' = lag_c adf_c kpss_c lag_ct adf_ct kpss_ct
    matrix `B' = `B'[1..., 1..9]
    matrix rownames `B' = `e(asymvars)'
    matrix colnames `B' = corr vif eg_t identity ar_sum ar_lag ar_lo ar_hi mu
    return matrix unitroot = `U'
    return matrix branches = `B'
    foreach m in nk_branch nk_drift nk_sym nk_bdraw nk_nox nk_noxs nk_ob nk_bp nk_bcv nk_cv1 nk_cv2 nk_kk {
        capture matrix drop `m'
    }
end

// ------------------------------------------------------------- published designs
program define _nk_simulate, rclass
    syntax , DESign(string) Obs(integer) [SEED(string) Rho(real -99) BP(real -99) BN(real -99) ///
        PIP(real -99) PIN(real -99) PHI(real 0) OMega(real 0) CLEAR]
    if ("`clear'" == "" & (_N > 0 | c(k) > 0)) {
        di as err "data in memory would be lost; specify {bf:clear}"
        exit 4
    }
    local list syg cgs cho gsa gsb gsc gsd0 gsd1 gse gsf
    local ok : list design in list
    if (!`ok') {
        di as err "design() must be one of: `list'"
        exit 198
    }
    _nk_seed `seed'
    drop _all
    local bu = 200
    local T = `obs' + 1
    qui set obs `=`T' + `bu''
    qui gen double x = .
    qui gen double y = .
    mata: nk_dgp("`design'", `T', `bu', (`rho', `bp', `bn', `pip', `pin', `phi', `omega'))
    qui drop if _n > `T'
    qui gen t = _n - 1
    order t
    qui tsset t
    capture confirm variable z
    if (!_rc) label variable z "Integrated control with drift"
    label variable y "Simulated dependent variable"
    label variable x "Simulated forcing variable"
    di as txt "design `design': " as res `T' as txt " observations (one initial value)"
    return scalar beta_p = nk_tr[1,1]
    return scalar beta_n = nk_tr[1,2]
    return scalar rho = nk_tr[1,3]
    return local design "`design'"
    matrix drop nk_tr
end

// ------------------------------------------------------------ speed of adjustment
program define _nk_speed, rclass
    syntax [, Horizon(integer 200) BOOTstrap(integer 0) BType(string) BLock(integer 0) Level(cilevel) SEED(string)]
    if ("`btype'" == "") {
        local btype iid
        if (strpos("`e(method)'", "two-step")) local btype block
    }
    _nk_btype `btype'
    local bt = s(code)
    local bn "`s(name)'"
    _nk_seed `seed'
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    mata: nk_do_speed(`horizon', `bootstrap', `bt', `block', `level' / 100)
    tempname T
    matrix `T' = nk_speed
    di
    di as txt "Speed of adjustment: periods until the response stays near its long run"
    if (`bootstrap' > 0) di as txt "`level'% percentile intervals, `bn' bootstrap, `bootstrap' replications"
    di as txt "{hline 14}{c TT}{hline 62}"
    di as txt %13s "Share reached" " {c |}" %18s "after a rise" %20s "after a fall" %22s "difference"
    di as txt "{hline 14}{c +}{hline 62}"
    local r = 0
    foreach v in `e(asymvars)' {
        di as txt %13s abbrev("`v'", 13) " {c |}"
        foreach s in 50 90 {
            forvalues c = 1/3 {
                local ++r
                local x`c' "not reached"
                if (`T'[`r', 1] < .) {
                    local x`c' = strofreal(`T'[`r', 1])
                    if (`T'[`r', 2] < .) local x`c' = "`x`c'' [" + strofreal(`T'[`r', 2], "%4.0f") + "," + strofreal(`T'[`r', 3], "%4.0f") + "]"
                }
                else if (`c' == 3) local x3 "-"
                local rn `rn' `v'_`s'_`: word `c' of pos neg diff'
            }
            di as txt %13s "`s'%" " {c |}" as res %18s "`x1'" %20s "`x2'" %22s "`x3'"
        }
    }
    di as txt "{hline 14}{c BT}{hline 62}"
    matrix rownames `T' = `rn'
    matrix colnames `T' = periods lower upper draws
    return matrix speed = `T'
    matrix drop nk_speed
end

// -------------------------------------------------------- long-run contributions
program define _nk_decompose, rclass
    syntax [, GENerate(name)]
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    local vars ""
    if ("`generate'" != "") {
        foreach v in `e(asymvars)' {
            local vars `vars' `generate'`v'_p `generate'`v'_n `generate'`v'_net
        }
        local vars `vars' `generate'linear `generate'fixed `generate'trend `generate'ect
        confirm new variable `vars'
        foreach v of local vars {
            qui gen double `v' = .
        }
    }
    mata: nk_do_decomp("`vars'", "`t'")
    tempname C
    matrix `C' = nk_dec
    di
    di as txt "Long-run contributions to the change in `e(depvar)' over the sample"
    di as txt "{hline 34}{c TT}{hline 16}"
    local j = 0
    foreach v in `e(asymvars)' {
        local w = abbrev("`v'", 16)
        foreach s in rises falls net {
            local ++j
            di as txt %33s "`w', `s'" " {c |}" as res %14.5g `C'[1, `j']
            local cn `cn' `v'_`s'
        }
    }
    foreach s in "Linear regressors" "Fixed regressors" "Trend" "Change in error-correction term" {
        local ++j
        di as txt %33s abbrev("`s'", 33) " {c |}" as res %14.5g `C'[1, `j']
    }
    di as txt "{hline 34}{c +}{hline 16}"
    di as txt %33s "Change in `e(depvar)'" " {c |}" as res %14.5g nk_dyT
    di as txt "{hline 34}{c BT}{hline 16}"
    di as txt "The net lines and the lines below them add up to the total."
    matrix colnames `C' = `cn' linear fixed trend ect
    return scalar change = nk_dyT
    return local vars "`vars'"
    return matrix contributions = `C'
    matrix drop nk_dec
end

// ------------------------------------------------- symmetry over the lag orders
program define _nk_robust, rclass
    syntax [, MAXLags(numlist integer min=1 max=2 >0) VARiable(name)]
    _nk_var `variable'
    local iv = s(i)
    local variable "`s(v)'"
    if ("`maxlags'" == "") local maxlags 4
    local P : word 1 of `maxlags'
    local Q : word 2 of `maxlags'
    if ("`Q'" == "") local Q `P'
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t') lr(0) sr(0) nodrop
    mata: nk_do_robust(`P', `Q', `iv')
    tempname R
    matrix `R' = nk_rob
    local n = `P' * `Q'
    di
    di as txt "Long-run symmetry of `variable' over the lag orders: HAC p-values, common sample"
    foreach c in 3 5 {
        local lb "Case 3, no trend"
        local o = 0
        if (`c' == 5) {
            local lb "Case 5, trend"
            local o = `n'
        }
        local rej = 0
        di
        di as txt "`lb'"
        di as txt %8s "p \ q" _continue
        forvalues q = 1/`Q' {
            di as txt %9.0f `q' _continue
        }
        di
        forvalues p = 1/`P' {
            di as txt %8.0f `p' _continue
            forvalues q = 1/`Q' {
                local r = `o' + (`p' - 1) * `Q' + `q'
                di as res %9.4f `R'[`r', 6] _continue
                if (`R'[`r', 6] < .05) local ++rej
            }
            di
        }
        di as txt "Rejections at 5%: " as res "`rej'" as txt " of `n'"
        return scalar reject`c' = `rej'
    }
    matrix colnames `R' = case p q asymmetry W p_lr p_sr AIC
    return scalar models = `n'
    return matrix table = `R'
    matrix drop nk_rob
end

// ---------------------------------------------------------------- moving window
program define _nk_rolling, rclass
    syntax [, Window(integer 0) STEP(integer 1) VARiable(name)]
    _nk_var `variable'
    local iv = s(i)
    local v "`s(v)'"
    local N = e(N_span)
    if (`window' == 0) local window = max(ceil(.4 * `N'), e(k_par) + 25)
    if (`window' > `N' | `window' < e(k_par) + 10 + max(e(p), e(q))) {
        di as err "window() must lie between `=e(k_par) + 10 + max(e(p), e(q))' and `N'"
        exit 198
    }
    if (`step' < 1) {
        di as err "step() must be positive"
        exit 198
    }
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    mata: nk_do_roll(`window', `step', `iv')
    tempname R
    matrix `R' = nk_roll
    local n = rowsof(`R')
    tempname s
    di
    di as txt "Moving-window estimates: " as res "`n'" as txt " windows of " as res "`window'" as txt " observations"
    di as txt "{hline 22}{c TT}{hline 36}"
    di as txt %21s " " " {c |}" %12s "minimum" %12s "median" %12s "maximum"
    di as txt "{hline 22}{c +}{hline 36}"
    local w = abbrev("`v'", 10)
    foreach k in "2 `w', rises" "4 `w', falls" "6 Adjustment" "9 p, LR symmetry" {
        gettoken c lb : k
        mata: nk_mmm("`R'", `c', "`s'")
        di as txt %21s "`=strtrim("`lb'")'" " {c |}" as res %12.4f `s'[1,1] %12.4f `s'[1,2] %12.4f `s'[1,3]
    }
    di as txt "{hline 22}{c BT}{hline 36}"
    di as txt "Descriptive check of stability; it is not a formal break test."
    matrix colnames `R' = row b_p se_p b_n se_n rho t W p_lr
    return scalar window = `window'
    return scalar windows = `n'
    return matrix rolling = `R'
    matrix drop nk_roll
end

// ------------------------------------------- one step and two steps side by side
// layout of Tables 13 and 14 of Cho, Greenwood-Nimmo and Shin (2026), two columns
program define _nk_steps, rclass
    syntax [, EXPort(string)]
    if (!inlist(e(case), 3, 5)) {
        di as err "the comparison needs case(3) or case(5), where both estimators are defined"
        exit 198
    }
    tempvar t
    qui gen byte `t' = 0
    forvalues s = 1/2 {
        tempname b`s' V`s' l`s' W`s' D`s' S`s'
        _nk_load, touse(`t') twostep(`=`s' - 1')
        mata: nk_estimate("`e(depvar)'", "`e(asymvars)'", "`e(linvars)'", "`e(fixedvars)' `e(exogvars)'")
        matrix `b`s'' = nk_b
        matrix `V`s'' = nk_V
        matrix `l`s'' = nk_bl
        matrix `W`s'' = nk_Vl
        local n`s' = nk_N
        local df`s' = nk_N - nk_k
        local r2`s' = nk_r2a
        local aic`s' = nk_aic
        local bic`s' = nk_bic
        mata: nk_do_diag(4)
        matrix `D`s'' = nk_diag
        mata: nk_do_sym(0, 1, 0, 0)
        matrix `S`s'' = nk_sym
        _nk_clean
        capture matrix drop nk_diag nk_cusum nk_sym
    }
    tempname LR SR ST
    // panel A: long run
    local nl : colfullnames `l2'
    foreach v of local nl {
        forvalues s = 1/2 {
            local b = .
            local e = .
            local j = colnumb(`l`s'', "`v'")
            if (`j' < .) {
                local b = `l`s''[1, `j']
                local e = sqrt(`W`s''[`j', `j'])
            }
            else if ("`v'" == "trend") {
                // slope of the long-run relation, -xi/rho, delta method
                local j = colnumb(`b`s'', "trend")
                local r = `b`s''[1, 1]
                local x = `b`s''[1, `j']
                local b = -(`x') / (`r')
                local e = sqrt(`V`s''[`j', `j'] / (`r')^2 + (`x')^2 * `V`s''[1, 1] / (`r')^4 - 2 * (`x') * `V`s''[1, `j'] / (`r')^3)
            }
            local p = 2 * normal(-abs(`b' / `e'))
            local c`s' "`b', `e', `p'"
        }
        matrix `LR' = nullmat(`LR') \ (`c1', `c2')
    }
    // panel B: short run
    local ns ""
    local nb : colfullnames `b2'
    foreach v of local nb {
        forvalues s = 1/2 {
            local j = colnumb(`b`s'', "`v'")
            if ("`v'" == "L.ect") local j = 1
            local b = `b`s''[1, `j']
            local e = sqrt(`V`s''[`j', `j'])
            local p = 2 * ttail(`df`s'', abs(`b' / `e'))
            local c`s' "`b', `e', `p'"
        }
        matrix `SR' = nullmat(`SR') \ (`c1', `c2')
        if ("`v'" == "L.ect") local ns "Adjustment"
        else local ns `ns' `v'
    }
    // panel C: statistics
    matrix `ST' = (`r21', `r22' \ `aic1', `aic2' \ `bic1', `bic2' \ `S1'[1,3], `S2'[1,3] \ `S1'[4,3], `S2'[4,3] ///
        \ `S1'[2,3], `S2'[2,3] \ `D1'[2,3], `D2'[2,3] \ `D1'[4,3], `D2'[4,3] \ `n1', `n2')
    local s1 "Adjusted R2"
    local s2 "AIC"
    local s3 "BIC"
    local s4 "Long-run symmetry, p"
    local s5 "Impact symmetry, p"
    local s6 "Short-run symmetry, p"
    local s7 "Serial correlation(4), p"
    local s8 "Heteroskedasticity, p"
    local s9 "Observations"
    matrix rownames `LR' = `nl'
    matrix rownames `SR' = `ns'
    foreach m in LR SR {
        matrix colnames ``m'' = b1 se1 p1 b2 se2 p2
    }
    matrix colnames `ST' = onestep twostep
    matrix rownames `ST' = r2_a aic bic p_LR p_impact p_SR p_BG4 p_BPG N
    // screen
    local vc "classical"
    local vv : word 9 of `e(opts)'
    if (`vv' == 1) local vc "robust"
    if (`vv' == 2) local vc "Newey-West HAC"
    di
    di as txt "One-step and two-step NARDL(" e(p) "," e(q) ") for D.`e(depvar)', case " e(case)
    di as txt "{hline 78}"
    di as txt %26s " " _col(32) %20s "(1) One step" _col(58) %20s "(2) Two steps"
    di as txt %26s " " _col(32) "{hline 21}" _col(58) "{hline 21}"
    di as txt %26s " " _col(32) %9s "Estimate" %9s "S.E." _col(58) %9s "Estimate" %9s "S.E."
    di as txt "{hline 78}"
    foreach m in LR SR {
        if ("`m'" == "LR") di as txt "{it:A. Long run}"
        else di as txt "{it:B. Short run}"
        local full : rowfullnames ``m''
        local i = 0
        foreach v of local full {
            local ++i
            local w : subinstr local v "bn." ".", all
            di as txt "  " %-26s abbrev("`w'", 26) _continue
            forvalues s = 1/2 {
                local k = 3 * (`s' - 1)
                local col = cond(`s' == 1, 32, 58)
                if (``m''[`i', `k' + 2] < . & ``m''[`i', `k' + 2] > 0) {
                    local pv = ``m''[`i', `k' + 3]
                    _nk_star `pv'
                    di as res _col(`col') %9.3f ``m''[`i', `k' + 1] %9.3f ``m''[`i', `k' + 2] as txt %-3s "`s(star)'" _continue
                }
                else di as txt _col(`col') %9s "-" %9s "-" _continue
            }
            di
        }
    }
    di as txt "{it:C. Fit and tests}"
    forvalues i = 1/9 {
        di as txt "  " %-26s "`s`i''" _continue
        local f "%9.3f"
        if (`i' == 9) local f "%9.0f"
        forvalues s = 1/2 {
            local col = cond(`s' == 1, 32, 58)
            if (`ST'[`i', `s'] < .) di as res _col(`col') `f' `ST'[`i', `s'] _continue
            else di as txt _col(`col') %9s "-" _continue
        }
        di
    }
    di as txt "{hline 78}"
    local n1 "* p<0.10, ** p<0.05, *** p<0.01. Short-run standard errors: `vc'."
    di as txt "`n1'"
    di as txt "Adjustment: lagged level (1) or lagged first-step error (2)."
    if ("`e(fixedvars)'" == "") di as txt "The intercept in (2) is net of the first-step intercept."
    else di as txt "The intercept and the fixed() terms in (2) are net of the first step."
    if (`"`export'"' != "") {
        _nk_stepsout, lr(`LR') sr(`SR') st(`ST') file(`"`export'"') vc(`vc')
    }
    return matrix stats = `ST'
    return matrix shortrun = `SR'
    return matrix longrun = `LR'
end

// Word or LaTeX copy of the table
program define _nk_stepsout
    syntax, lr(name) sr(name) st(name) file(string) vc(string)
    local low = strlower(`"`file'"')
    local tex = (substr("`low'", -4, 4) == ".tex")
    if (!`tex' & substr("`low'", -5, 5) != ".docx") {
        di as err "export() needs a file name ending in .docx or .tex"
        exit 198
    }
    local s1 "Adjusted R2"
    local s2 "AIC"
    local s3 "BIC"
    local s4 "Long-run symmetry, p-value"
    local s5 "Impact symmetry, p-value"
    local s6 "Short-run symmetry, p-value"
    local s7 "Serial correlation, order 4, p-value"
    local s8 "Heteroskedasticity, p-value"
    local s9 "Observations"
    local ti "One-step and two-step estimates of the NARDL(`e(p)',`e(q)') model for `e(depvar)'"
    local no "Dependent variable: change in `e(depvar)'. Superscripts + and - mark the partial sums of rises and falls. Short-run standard errors: `vc'. * p<0.10, ** p<0.05, *** p<0.01."
    // cells, common to both formats
    local R = 0
    foreach m in lr sr {
        local ++R
        local h`R' = 1
        local c`R'_1 "A. Long run"
        if ("`m'" == "sr") local c`R'_1 "B. Short run"
        local full : rowfullnames ``m''
        local i = 0
        foreach v of local full {
            local ++i
            local ++R
            local h`R' = 0
            _nk_plab "`v'" `tex'
            local c`R'_1 `"`s(lab)'"'
            foreach s in 1 2 {
                local k = 3 * (`s' - 1)
                local a = 2 * `s'
                local b = 2 * `s' + 1
                local c`R'_`a' "-"
                local c`R'_`b' "-"
                if (``m''[`i', `k' + 2] < . & ``m''[`i', `k' + 2] > 0) {
                    local pv = ``m''[`i', `k' + 3]
                    _nk_star `pv'
                    local st0 "`s(star)'"
                    if (`tex' & "`st0'" != "") local st0 = char(36) + "^{`st0'}" + char(36)
                    local c`R'_`a' = strtrim(string(``m''[`i', `k' + 1], "%9.3f")) + "`st0'"
                    local c`R'_`b' = "(" + strtrim(string(``m''[`i', `k' + 2], "%9.3f")) + ")"
                }
            }
        }
    }
    local ++R
    local h`R' = 1
    local c`R'_1 "C. Fit and tests"
    forvalues i = 1/9 {
        local ++R
        local h`R' = 0
        local c`R'_1 "`s`i''"
        local f "%9.3f"
        if (`i' == 9) local f "%9.0f"
        foreach s in 1 2 {
            local a = 2 * `s'
            local c`R'_`a' = strtrim(string(`st'[`i', `s'], "`f'"))
            if (`st'[`i', `s'] >= .) local c`R'_`a' "-"
        }
    }
    if (!`tex') {
        if (c(stata_version) < 15) {
            di as err "Word export needs Stata 15 or later; use a .tex file name"
            exit 198
        }
        capture putdocx clear
        putdocx begin, font("Times New Roman", 11)
        putdocx paragraph, halign(center)
        putdocx text ("`ti'"), bold
        local nr = `R' + 2
        putdocx table T = (`nr', 5), border(all, nil) layout(autofitcontents) halign(center)
        putdocx table T(1, 2) = ("(1) One step"), colspan(2) halign(center)
        putdocx table T(1, 3) = ("(2) Two steps"), colspan(2) halign(center)
        forvalues j = 2/5 {
            local w = cond(mod(`j', 2) == 0, "Estimate", "S.E.")
            putdocx table T(2, `j') = ("`w'"), halign(center)
        }
        forvalues i = 1/`R' {
            local r = `i' + 2
            if (`h`i'') putdocx table T(`r', 1) = ("`c`i'_1'"), italic
            else putdocx table T(`r', 1) = ("`c`i'_1'")
            forvalues j = 2/5 {
                if (`"`c`i'_`j''"' != "") putdocx table T(`r', `j') = ("`c`i'_`j''"), halign(center)
            }
        }
        putdocx table T(1, .), border(top, single)
        putdocx table T(2, .), border(bottom, single)
        putdocx table T(`nr', .), border(bottom, single)
        putdocx paragraph
        putdocx text ("`no'"), font("Times New Roman", 9)
        qui putdocx save `"`file'"', replace
    }
    else {
        tempname fh
        qui file open `fh' using `"`file'"', write replace text
        local ti : subinstr local ti "_" "\_", all
        file write `fh' "\begin{table}[htbp]\centering" _n "\caption{`ti'}" _n
        file write `fh' "\begin{tabular}{lcccc}" _n "\toprule" _n
        file write `fh' " & \multicolumn{2}{c}{(1) One step} & \multicolumn{2}{c}{(2) Two steps} \\" _n
        file write `fh' "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" _n
        file write `fh' " & Estimate & S.E. & Estimate & S.E. \\" _n "\midrule" _n
        forvalues i = 1/`R' {
            local x : copy local c`i'_1
            if (`h`i'') file write `fh' "\multicolumn{5}{l}{\textit{`x'}} \\" _n
            else {
                file write `fh' `"`x'"'
                forvalues j = 2/5 {
                    file write `fh' " & `c`i'_`j''"
                }
                file write `fh' " \\" _n
            }
        }
        local no : subinstr local no "_" "\_", all
        local no : subinstr local no "p<" "\(p\)<", all
        local no : subinstr local no "Superscripts + and -" "Superscripts `=char(36)'+`=char(36)' and `=char(36)'-`=char(36)'"
        file write `fh' "\bottomrule" _n "\end{tabular}" _n "\par\smallskip\footnotesize `no'" _n "\end{table}" _n
        file close `fh'
    }
    di as txt `"saved: `file'"'
end

// D.x_p -> change of x+, as text or as LaTeX
program define _nk_plab, sclass
    args v tex
    local v : subinstr local v "bn." ".", all
    local op ""
    local x "`v'"
    if (ustrregexm("`v'", "^(L[0-9]*D|D)\.(.+)$")) {
        local op = ustrregexs(1)
        local x = ustrregexs(2)
    }
    local lag = 0
    if (substr("`op'", 1, 1) == "L") {
        local lag = 1
        if ("`op'" != "LD") local lag = real(substr("`op'", 2, length("`op'") - 2))
    }
    local sg ""
    foreach a in `e(asymvars)' {
        if ("`x'" == "`a'_p") local sg "+"
        if ("`x'" == "`a'_n") local sg "-"
        if ("`x'" == "`a'_`=cond("`sg'" == "+", "p", "n")'" & "`sg'" != "") local x "`a'"
    }
    if ("`x'" == "_cons") local x "Constant"
    if ("`x'" == "trend") local x "Trend"
    sreturn clear
    if (`tex') {
        local d = char(36)
        local x : subinstr local x "_" "\_", all
        if ("`sg'`op'" == "") sreturn local lab `"`x'"'
        else {
            local z "\mathrm{`x'}"
            if ("`op'" != "") local z "\Delta `z'"
            if ("`sg'" != "") local z "`z'^{`sg'}"
            if (`lag' > 0) local z "`z'_{t-`lag'}"
            sreturn local lab `"`d'`z'`d'"'
        }
    }
    else {
        local z "`x'`sg'"
        if ("`op'" != "") local z = uchar(916) + "`z'"
        if (`lag' > 0) local z "`z' (t-`lag')"
        sreturn local lab `"`z'"'
    }
end
// ------------------------------------------------------ rises and falls in use
program define _nk_regimes, rclass
    syntax
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    mata: nk_do_regimes()
    tempname T
    matrix `T' = nk_reg
    di
    di as txt "Changes above and below the threshold"
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt %12s " " " {c |}" %9s "threshold" %7s "above" %7s "below" %7s "zero" %11s "mean above" ///
        %11s "mean below" %12s "share above"
    di as txt "{hline 13}{c +}{hline 64}"
    local i = 0
    local bad ""
    foreach v in `e(asymvars)' {
        local ++i
        di as txt %12s abbrev("`v'", 12) " {c |}" as res %9.4g `T'[`i',1] %7.0f `T'[`i',2] %7.0f `T'[`i',3] ///
            %7.0f `T'[`i',4] %11.4g `T'[`i',6] %11.4g `T'[`i',7] %12.3f `T'[`i',5]
        if (min(`T'[`i', 5], 1 - `T'[`i', 5]) < .2) local bad `bad' `v'
    }
    di as txt "{hline 13}{c BT}{hline 64}"
    di as txt "Zero changes are counted below the threshold; they add nothing to the sums."
    if ("`bad'" != "") {
        di as txt "Few observations on one side for: " as res "`bad'"
        di as txt "Shin, Yu, and Greenwood-Nimmo (2014, footnote 7) suggest {bf:threshold(mean)} then."
    }
    matrix rownames `T' = `e(asymvars)'
    matrix colnames `T' = threshold above below zero share mean_above mean_below sum_above sum_below
    return local thin "`bad'"
    return matrix regimes = `T'
    matrix drop nk_reg
end

// ------------------------------------------------------ threshold by least squares
program define _nk_threshold, rclass
    syntax [, VARiable(name) TRIM(real .15) GRID(integer 200) BOOTstrap(integer 0) BType(string) ///
        BLock(integer 0) Level(cilevel) SEED(string)]
    local iv = 0
    if ("`variable'" != "") {
        _nk_var `variable'
        local iv = s(i)
    }
    if (`trim' < .05 | `trim' > .4) {
        di as err "trim() must lie between .05 and .4"
        exit 198
    }
    if (`grid' < 10) {
        di as err "grid() must be at least 10"
        exit 198
    }
    _nk_btype `btype'
    local bt = s(code)
    local bn "`s(name)'"
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t') twostep(0) vce(0)
    local lr : word 7 of `e(opts)'
    local sr : word 8 of `e(opts)'
    if (`lr' & `sr') {
        di as err "the fitted model is symmetric; it has no threshold"
        exit 498
    }
    _nk_seed `seed'
    mata: nk_do_thr(`trim', `grid', `iv', `bootstrap', `bt', `block', `level' / 100)
    tempname T P
    matrix `T' = nk_thr
    matrix `P' = nk_prof
    local cr = nk_crit
    di
    di as txt "Threshold between rises and falls, least squares on the one-step equation"
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt %12s " " " {c |}" %10s "threshold" _col(29) "[`level'% conf. set]" %9s "share" %11s "LR at 0" %13s "LR at mean"
    di as txt "{hline 13}{c +}{hline 64}"
    local i = 0
    local th ""
    foreach v in `e(asymvars)' {
        local ++i
        local th `th' `=string(nk_thrv[1, `i'], "%9.0g")'
        if (`T'[`i', 1] < .) {
            local a0 " "
            local am " "
            if (`T'[`i', 4] > `cr') local a0 "*"
            if (`T'[`i', 6] > `cr') local am "*"
            di as txt %12s abbrev("`v'", 12) " {c |}" as res %10.4g `T'[`i',1] "  [" %8.4g `T'[`i',2] ", " %8.4g `T'[`i',3] "]" ///
                %8.3f `T'[`i',7] %10.3f `T'[`i',4] as txt "`a0'" as res %12.3f `T'[`i',6] as txt "`am'"
        }
    }
    di as txt "{hline 13}{c BT}{hline 64}"
    di as txt "LR: Hansen (2000); * outside the `level'% set (critical value " as res %5.2f `cr' as txt ")."
    di as txt "Share: changes above the threshold. Zero is the usual split; mean: mean change."
    di
    di as txt "Symmetry in the long and short run against a split at an unknown threshold"
    di as txt "{hline 13}{c TT}{hline 40}"
    di as txt %12s " " " {c |}" %12s "sup F" %14s "5% bootstrap" %12s "p"
    di as txt "{hline 13}{c +}{hline 40}"
    local i = 0
    foreach v in `e(asymvars)' {
        local ++i
        if (`T'[`i', 8] < .) {
            if (`bootstrap' > 0) {
                _nk_star `T'[`i',9]
                di as txt %12s abbrev("`v'", 12) " {c |}" as res %12.3f `T'[`i',8] %14.3f `T'[`i',10] %12.4f `T'[`i',9] as txt " `s(star)'"
            }
            else di as txt %12s abbrev("`v'", 12) " {c |}" as res %12.3f `T'[`i',8] as txt %14s "-" %12s "-"
        }
    }
    di as txt "{hline 13}{c BT}{hline 40}"
    if (`bootstrap' > 0) di as txt "Bootstrap: `bn', `bootstrap' replications; the search is repeated in each."
    else di as txt "sup F has no standard table: add {bf:bootstrap(#)}."
    di as txt "To use the estimate: refit with {bf:threshold(`th')}."
    di as txt "Hansen's theory is for stationary data; here it is a guide."
    matrix rownames `T' = `e(asymvars)'
    matrix colnames `T' = threshold lower upper LR_0 mean LR_mean share supF p cv5 grid
    matrix colnames `P' = variable threshold LR
    return scalar crit = `cr'
    return local threshold "`th'"
    return matrix profile = `P'
    return matrix table = `T'
    matrix drop nk_thr nk_prof nk_thrv
end

// ---------------------------------------------- regime-dependent error correction
program define _nk_adjustment, rclass
    syntax [, MOMentum BOOTstrap(integer 0) BType(string) BLock(integer 0) SEED(string)]
    if ("`btype'" == "") {
        local btype iid
        if (strpos("`e(method)'", "two-step")) local btype block
    }
    _nk_btype `btype'
    local bt = s(code)
    local bn "`s(name)'"
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    _nk_seed `seed'
    local mo = ("`momentum'" != "")
    mata: nk_do_adj(`mo', `bootstrap', `bt', `block')
    tempname A B D
    matrix `A' = nk_adj
    matrix `B' = nk_adjt
    matrix `D' = nk_adjd
    local r1 "above the long run"
    local r2 "below the long run"
    if (`mo') {
        local r1 "gap rising"
        local r2 "gap falling"
    }
    di
    di as txt "Error correction by the sign of the deviation from the long run"
    di as txt "{hline 24}{c TT}{hline 50}"
    di as txt %23s "`e(depvar)' last period" " {c |}" %10s "rho" %10s "Std. err." %9s "t" %7s "obs" %12s "half-life"
    di as txt "{hline 24}{c +}{hline 50}"
    forvalues i = 1/2 {
        local hl "-"
        if (`A'[`i', 1] < 0 & `A'[`i', 1] > -1) local hl = strofreal(ln(.5) / ln(1 + `A'[`i', 1]), "%6.1f")
        di as txt %23s "`r`i''" " {c |}" as res %10.4f `A'[`i',1] %10.4f `A'[`i',2] %9.2f `A'[`i',1] / `A'[`i',2] ///
            %7.0f `A'[`i',3] %12s "`hl'"
    }
    di as txt "{hline 24}{c BT}{hline 50}"
    di as txt "Equal adjustment: F(1, " `B'[1,4] ") = " as res %7.3f `B'[1,1] as txt ", p = " as res %6.4f `B'[1,2] _continue
    if (`bootstrap' > 0) di as txt ", bootstrap p = " as res %6.4f `B'[1,3]
    else di
    if (`bootstrap' > 0) di as txt "Bootstrap: `bn', `bootstrap' replications, equal adjustment imposed."
    di as txt "Meaningful only with a levels relation: see {bf:nardlkit bounds}."
    matrix rownames `A' = above below
    matrix colnames `A' = rho se obs
    matrix colnames `D' = deviation partial fit above
    return scalar F = `B'[1,1]
    return scalar p = `B'[1,2]
    return scalar p_boot = `B'[1,3]
    return matrix data = `D'
    return matrix adjustment = `A'
    matrix drop nk_adj nk_adjt nk_adjd
end

// ------------------------------------------- drivers of y and feedback from y
program define _nk_causality, rclass
    syntax [, LAGs(integer 0)]
    tempvar t
    qui gen byte `t' = 0
    _nk_load, touse(`t')
    mata: nk_do_caus(`lags')
    tempname A B
    matrix `A' = nk_ca
    matrix `B' = nk_cb
    local P = nk_P
    di
    di as txt "{bf:(A) What moves `e(depvar)'?} Wald tests in the fitted equation"
    di as txt "{hline 24}{c TT}{hline 25}{c TT}{hline 25}"
    di as txt %23s " " " {c |}" %18s "short run" _col(51) "{c |}" %17s "long run"
    di as txt %23s " " " {c |}" %10s "W" %4s "df" %8s "p" _col(51) "{c |}" %10s "W" %4s "df" %8s "p"
    di as txt "{hline 24}{c +}{hline 25}{c +}{hline 25}"
    local r = 0
    local rn ""
    foreach v in `e(asymvars)' {
        foreach w in rises falls both {
            local ++r
            local l`r' = abbrev("`v'", 14) + ", `w'"
            local rn `rn' `v':`w'
        }
    }
    foreach v in `e(linvars)' {
        local ++r
        local l`r' = abbrev("`v'", 22)
        local rn `rn' `v':all
    }
    forvalues i = 1/`r' {
        di as txt %23s "`l`i''" " {c |}" _continue
        foreach o in 0 3 {
            local s ""
            if (`A'[`i', `o' + 1] < .) {
                local pv = `A'[`i', `o' + 3]
                _nk_star `pv'
                local s "`s(star)'"
                di as res %10.3f `A'[`i', `o' + 1] %4.0f `A'[`i', `o' + 2] %8.4f `pv' as txt %-3s "`s'" _continue
            }
            else di as txt %10s "-" %4s "-" %8s "-" "   " _continue
            if (`o' == 0) di as txt "{c |}" _continue
        }
        di
    }
    di as txt "{hline 24}{c BT}{hline 25}{c BT}{hline 25}"
    di as txt "Short run: current and lagged changes. Long run: valid only with a levels"
    di as txt "relation ({bf:nardlkit bounds})."
    di
    di as txt "{bf:(B) Does `e(depvar)' feed back?} Equations for each regressor, `P' lags"
    di as txt "{hline 14}{c TT}{hline 27}{c TT}{hline 17}{c TT}{hline 17}"
    di as txt %13s " " " {c |}" "  lagged deviation (weak    {c |}" " lagged D.`=abbrev("`e(depvar)'", 6)'" _col(61) "{c |}" "      both"
    di as txt %13s "equation" " {c |}" "  exogeneity): coef, t, p  {c |}" %9s "W" %8s "p" "{c |}" %9s "W" %8s "p"
    di as txt "{hline 14}{c +}{hline 27}{c +}{hline 17}{c +}{hline 17}"
    local i = 0
    foreach v in `e(asymvars)' `e(linvars)' {
        local ++i
        local w = "D." + abbrev("`v'", 11)
        di as txt %13s "`w'" " {c |}" as res %10.4f `B'[`i',1] %8.2f `B'[`i',2] %8.4f `B'[`i',3] as txt " {c |}" ///
            as res %9.3f `B'[`i',4] %8.4f `B'[`i',6] as txt "{c |}" as res %9.3f `B'[`i',7] %8.4f `B'[`i',9]
    }
    di as txt "{hline 14}{c BT}{hline 27}{c BT}{hline 17}{c BT}{hline 17}"
    di as txt "A small p for the lagged deviation: the regressor also adjusts to the long run,"
    di as txt "so it is not weakly exogenous and the one-equation model is incomplete."
    matrix rownames `A' = `rn'
    matrix colnames `A' = W_sr df_sr p_sr W_lr df_lr p_lr
    matrix rownames `B' = `e(asymvars)' `e(linvars)'
    matrix colnames `B' = coef t p_weak W_sr df_sr p_sr W_joint df_joint p_joint
    return scalar lags = `P'
    return matrix drivers = `A'
    return matrix feedback = `B'
    matrix drop nk_ca nk_cb
end

// ------------------------------------------------------------ integration orders
program define _nk_unitroot, rclass
    syntax [varlist(default=none numeric)] [if] [in] [, MAXLags(integer 8)]
    marksample touse, novarlist
    if ("`varlist'" == "") {
        if ("`e(cmd)'" != "nardlkit") {
            di as err "give a variable list, or fit a model first"
            exit 301
        }
        local varlist `e(depvar)' `e(asymvars)' `e(linvars)'
        qui tsset
        qui replace `touse' = 0 if `r(timevar)' < e(tmin) | `r(timevar)' > e(tmax)
    }
    markout `touse' `varlist'
    qui tsreport if `touse'
    if (r(N_gaps) > 0) {
        di as err "the sample has gaps"
        exit 459
    }
    qui count if `touse'
    local N = r(N)
    if (`N' < 25 + `maxlags') error 2001
    tempname U Z R r
    local k = 0
    foreach v of local varlist {
        local ++k
        local w`k' "`v'"
        tempvar d`k' td
        qui gen double `d`k'' = D.`v' if `touse'
        qui gen byte `td' = `touse' & `d`k'' < .
        foreach s in 0 1 {
            local x `v'
            local tt `touse'
            if (`s') {
                local x `d`k''
                local tt `td'
            }
            mata: nk_do_unit("`x'", "`tt'", `maxlags', 0, "`U'")
            qui pperron `x' if `tt'
            local pc = r(Zt)
            qui pperron `x' if `tt', trend
            local pt = r(Zt)
            matrix `r' = `U'[1,2], `pc', `U'[1,3], `U'[1,5], `pt', `U'[1,6]
            if (!`s') {
                mata: nk_do_za("`v'", "`touse'", `maxlags', "`Z'")
                matrix `r' = `r', `Z'[1,1], `Z'[1,3], `Z'[1,2], `Z'[1,4]
            }
            else matrix `r' = `r', ., ., ., .
            matrix `R' = nullmat(`R') \ `r'
        }
        drop `td'
    }
    di
    di as txt "Order of integration, `N' observations"
    foreach s in 0 1 {
        local h "Levels"
        if (`s') local h "1st differences"
        di
        di as txt "`h'" _col(17) "{c |}" "        constant            {c |}" "     constant and trend" _continue
        if (!`s') di as txt _col(75) "Order"
        else di
        di as txt "{hline 16}{c +}{hline 28}{c +}{hline 33}"
        di as txt %15s " " " {c |}" %9s "ADF" %9s "PP" %9s "KPSS" " {c |}" %9s "ADF" %9s "PP" %9s "KPSS"
        forvalues i = 1/`k' {
            local a = 2 * `i' - 1
            local b = 2 * `i'
            local row = `a' + `s'
            di as txt %15s abbrev("`w`i''", 15) " {c |}" _continue
            forvalues j = 1/6 {
                local c : word `j' of -2.86 -2.86 .463 -3.41 -3.41 .146
                local x = `R'[`row', `j']
                local m " "
                if (inlist(`j', 3, 6)) {
                    if (`x' > `c') local m "*"
                }
                else if (`x' < `c') local m "*"
                di as res %8.3f `x' as txt "`m'" _continue
                if (`j' == 3) di as txt " {c |}" _continue
            }
            if (!`s') {
                // I(0): a unit root is rejected twice and stationarity is not
                local o "unclear"
                local lc = (`R'[`a',1] < -2.86) + (`R'[`a',2] < -2.86) + (`R'[`a',3] < .463)
                local lt = (`R'[`a',4] < -3.41) + (`R'[`a',5] < -3.41) + (`R'[`a',6] < .146)
                local dc = (`R'[`b',1] < -2.86) + (`R'[`b',2] < -2.86)
                if (`lc' == 3 | `lt' == 3) local o "I(0)"
                else if (`dc' == 2 & `lc' < 2 & `lt' < 2) local o "I(1)"
                else if (`dc' == 2) local o "mixed"
                else if (`dc' == 0) local o "I(2)?"
                local o`i' "`o'"
                di as txt %6s "`o'"
                if ("`o'" == "I(2)?") local two `two' `w`i''
            }
            else di
        }
    }
    di as txt "{hline 16}{c BT}{hline 28}{c BT}{hline 33}"
    di as txt "* rejects at 5% (asymptotic values). ADF, PP: unit root; KPSS: stationarity."
    di as txt "mixed: the level tests disagree on I(0) or I(1); the bounds tests allow either."
    di
    di as txt "Zivot-Andrews, unit root against one break at an unknown date"
    di as txt "{hline 16}{c TT}{hline 28}{c TT}{hline 28}"
    di as txt %15s " " " {c |}" %27s "break in intercept" " {c |}" %27s "intercept and trend"
    di as txt "{hline 16}{c +}{hline 28}{c +}{hline 28}"
    qui tsset
    local tv "`r(timevar)'"
    local fmt : format `tv'
    qui summarize `tv' if `touse', meanonly
    local t0 = r(min)
    local dl : char _dta[_TSdelta]
    if ("`dl'" == "") local dl 1
    forvalues i = 1/`k' {
        local a = 2 * `i' - 1
        di as txt %15s abbrev("`w`i''", 15) " {c |}" _continue
        foreach j in 7 8 {
            local c = -4.80
            if (`j' == 8) local c = -5.08
            local m " "
            if (`R'[`a', `j'] < `c') local m "*"
            local when = `t0' + (`R'[`a', `j' + 2] - 1) * `dl'
            local when : di `fmt' `when'
            local when = strtrim("`when'")
            di as res %12.3f `R'[`a', `j'] as txt "`m'" as res %14s "`when'" as txt " {c |}" _continue
        }
        di
    }
    di as txt "{hline 16}{c BT}{hline 28}{c BT}{hline 28}"
    di as txt "5% values: -4.80 and -5.08. Date: last period before the break."
    if ("`two'" != "") {
        di as err "`two': no stationarity after one difference; NARDL and the bounds tests"
        di as err "need variables that are at most I(1)"
    }
    forvalues i = 1/`k' {
        local rn `rn' `w`i'' D.`w`i''
        local ord "`ord' `o`i''"
    }
    matrix rownames `R' = `rn'
    matrix colnames `R' = adf_c pp_c kpss_c adf_ct pp_ct kpss_ct za_c za_ct row_c row_ct
    return local order = strtrim("`ord'")
    return local vars "`varlist'"
    return matrix tests = `R'
end

// ==========================================================================
//  MATA ENGINE
// ==========================================================================
version 14.0
mata:

struct nkm {
    real scalar    N, first, p, q, qz, ka, kz, ke, kf, cs, tw, fm, lr, sr, vce, hl, bw, pib
    real scalar    K, n, iy, ic, it
    real rowvector ip, in, iz, iphi, idp, idn, idz, ie, thr
    real colvector y, tau, dY
    real matrix    X, Z, E, XP, XN, D, R
}

struct nkf {
    real colvector b, e
    real matrix    V, XXi
    real scalar    ssr, n, k
}

struct nkl {
    real colvector b, u, d
    real matrix    V
    real scalar    a, xi, tau2
}

// index range helper: a, a+1, ..., a+len-1 (empty when len==0)
real rowvector nk_rng(real scalar a, real scalar len)
{
    if (len <= 0) return(J(1, 0, .))
    return((a..(a + len - 1)))
}

// partial sums, eq. (9.3) of SYG; dx*1(dx>thr) keeps x = x0 + x+ + x-
void nk_ps(real matrix X, real rowvector thr, real matrix XP, real matrix XN)
{
    real matrix dX, P
    real scalar j, N
    N  = rows(X)
    XP = J(N, cols(X), 0)
    XN = J(N, cols(X), 0)
    if (cols(X) == 0) return
    dX = J(1, cols(X), 0) \ (X[|2,1 \ N,cols(X)|] - X[|1,1 \ N-1,cols(X)|])
    P  = (dX :> thr)
    P[1,.] = J(1, cols(X), 0)
    for (j = 1; j <= cols(X); j++) {
        XP[.,j] = runningsum(dX[.,j] :* P[.,j])
        XN[.,j] = runningsum(dX[.,j] :* (1 :- P[.,j]))
    }
}

real matrix nk_diff(real matrix A)
{
    if (cols(A) == 0) return(J(rows(A), 0, .))
    return(J(1, cols(A), 0) \ (A[|2,1 \ rows(A),cols(A)|] - A[|1,1 \ rows(A)-1,cols(A)|]))
}

// rows first-lag .. N-lag
real matrix nk_lag(real matrix A, real scalar first, real scalar lag)
{
    if (cols(A) == 0) return(J(rows(A) - first + 1, 0, .))
    return(A[|first - lag, 1 \ rows(A) - lag, cols(A)|])
}

// basis of the null space of R (R b = 0  <=>  b = H g)
real matrix nk_null(real matrix R, real scalar K)
{
    real matrix U
    real colvector s
    real scalar r
    if (rows(R) == 0) return(I(K))
    // eigenvectors of R'R with zero eigenvalue
    symeigensystem(quadcross(R, R), U, s)
    s = s'
    r = sum(s :> 1e-10 * max(s))
    if (r >= K) return(J(K, 0, .))
    return(U[|1, r + 1 \ K, K|])
}

// unit rows selecting columns idx
real matrix nk_sel(real rowvector idx, real scalar K)
{
    real matrix I
    if (cols(idx) == 0) return(J(0, K, .))
    I = I(K)
    return(I[idx', .])
}

// fill the y-dependent columns
void nk_yfill(struct nkm scalar m, real colvector y)
{
    real colvector dy
    real scalar j
    m.y = y
    dy  = nk_diff(y)
    m.dY = nk_lag(dy, m.first, 0)
    m.D[., 1] = nk_lag(y, m.first, 1)
    for (j = 1; j < m.p; j++) m.D[., m.iphi[j]] = nk_lag(dy, m.first, j)
}

// model restrictions (long- and short-run symmetry)
real matrix nk_Rlr(struct nkm scalar m)
{
    return(nk_sel(m.ip, m.K) - nk_sel(m.in, m.K))
}
real matrix nk_Rpair(struct nkm scalar m)
{
    return(nk_sel(m.idp, m.K) - nk_sel(m.idn, m.K))
}
real matrix nk_Radd(struct nkm scalar m)
{
    real matrix R
    real scalar i, j
    R = J(m.ka, m.K, 0)
    for (i = 1; i <= m.ka; i++) {
        for (j = 0; j < m.q; j++) {
            R[i, m.idp[j * m.ka + i]] = 1
            R[i, m.idn[j * m.ka + i]] = -1
        }
    }
    return(R)
}
real matrix nk_Rimp(struct nkm scalar m)
{
    return(nk_sel(m.idp[|1 \ m.ka|], m.K) - nk_sel(m.idn[|1 \ m.ka|], m.K))
}

// design of the conditional ECM, eq. (9.10)/(9.18) of SYG, eq. (2) of Cho
void nk_design(struct nkm scalar m, real scalar first)
{
    real scalar c, j, n
    real matrix dP, dN, dZ
    m.first = first
    m.n = m.N - first + 1
    n   = m.n
    c   = 1
    m.iy = 1
    c    = 2
    m.ip = nk_rng(c, m.ka)
    c    = c + m.ka
    m.in = nk_rng(c, m.ka)
    c    = c + m.ka
    m.iz = nk_rng(c, m.kz)
    c    = c + m.kz
    m.ic = 0
    m.it = 0
    if (m.cs >= 2) {
        m.ic = c
        c = c + 1
    }
    if (m.cs >= 4) {
        m.it = c
        c = c + 1
    }
    m.iphi = nk_rng(c, m.p - 1)
    c      = c + m.p - 1
    m.idp  = nk_rng(c, m.q * m.ka)
    c      = c + m.q * m.ka
    m.idn  = nk_rng(c, m.q * m.ka)
    c      = c + m.q * m.ka
    m.idz  = nk_rng(c, m.qz * m.kz)
    c      = c + m.qz * m.kz
    m.ie   = nk_rng(c, m.ke)
    c      = c + m.ke
    m.K    = c - 1
    m.D    = J(n, m.K, 0)
    // time index of the lagged observation: 0 at the first observation
    m.tau  = (first - 2) :+ (0::(n - 1))
    dP = nk_diff(m.XP)
    dN = nk_diff(m.XN)
    dZ = nk_diff(m.Z)
    if (m.ka > 0) {
        m.D[., m.ip] = nk_lag(m.XP, first, 1)
        m.D[., m.in] = nk_lag(m.XN, first, 1)
    }
    if (m.kz > 0) m.D[., m.iz] = nk_lag(m.Z, first, 1)
    if (m.ic > 0) m.D[., m.ic] = J(n, 1, 1)
    if (m.it > 0) m.D[., m.it] = m.tau
    for (j = 0; j < m.q; j++) {
        if (m.ka > 0) {
            m.D[., m.idp[|j * m.ka + 1 \ (j + 1) * m.ka|]] = nk_lag(dP, first, j)
            m.D[., m.idn[|j * m.ka + 1 \ (j + 1) * m.ka|]] = nk_lag(dN, first, j)
        }
    }
    if (m.kz > 0) {
        for (j = 0; j < m.qz; j++) {
            m.D[., m.idz[|j * m.kz + 1 \ (j + 1) * m.kz|]] = nk_lag(dZ, first, j)
        }
    }
    if (m.ke > 0) m.D[., m.ie] = nk_lag(m.E, first, 0)
    nk_yfill(m, m.y)
    m.R = J(0, m.K, .)
    if (m.lr == 1) m.R = m.R \ nk_Rlr(m)
    if (m.sr == 1) m.R = m.R \ nk_Radd(m)
    if (m.sr == 2) m.R = m.R \ nk_Rpair(m)
}

// Bartlett HAC meat
real matrix nk_meat(real matrix S, real scalar L)
{
    real matrix M, G
    real scalar j, n
    n = rows(S)
    M = quadcross(S, S)
    for (j = 1; j <= L; j++) {
        if (j < n) {
            G = quadcross(S[|j + 1, 1 \ n, cols(S)|], S[|1, 1 \ n - j, cols(S)|])
            M = M + (1 - j / (L + 1)) * (G + G')
        }
    }
    return(M)
}

// OLS subject to R b = 0; vce 0 = classical, 1 = White, 2 = Bartlett HAC
struct nkf scalar nk_fit(real matrix D, real colvector dY, real matrix R,
                         real scalar vce, real scalar hl)
{
    struct nkf scalar f
    real matrix H, DH, A
    real colvector g
    real scalar L
    f.n = rows(D)
    H   = nk_null(R, cols(D))
    DH  = D * H
    A   = invsym(quadcross(DH, DH))
    g   = A * quadcross(DH, dY)
    f.b = H * g
    f.e = dY - DH * g
    f.ssr = quadcross(f.e, f.e)
    f.k = sum(diagonal(A) :!= 0)
    f.XXi = H * A * H'
    if (vce == 0) {
        f.V = f.XXi * f.ssr / (f.n - f.k)
    }
    else {
        L = 0
        if (vce == 2) L = hl
        f.V = H * (A * nk_meat(DH :* f.e, L) * A) * H' * (f.n / (f.n - f.k))
    }
    f.V = (f.V + f.V') / 2
    return(f)
}

// Wald statistic; returns (W, df)
real rowvector nk_wald(real matrix R, real colvector b, real matrix V)
{
    real matrix A
    real colvector d
    real scalar r
    if (rows(R) == 0) return((., .))
    d = R * b
    A = invsym(makesymmetric(R * V * R'))
    r = sum(diagonal(A) :!= 0)
    if (r == 0) return((., .))
    return((d' * A * d, r))
}

// Newey-West long-run covariance and one-sided covariance, 2SNARDL Section 3.1.1
void nk_lrcov(real matrix G, real scalar L, real scalar pib, real matrix S, real matrix P)
{
    real scalar T, k, w
    real matrix C
    T = rows(G)
    S = quadcross(G, G) / T
    P = S
    for (k = 1; k <= L; k++) {
        C = quadcross(G[|1, 1 \ T - k, cols(G)|], G[|k + 1, 1 \ T, cols(G)|]) / T
        w = 1 - k / (1 + L)
        S = S + w * (C + C')
        if (pib == 1) P = P + w * C
        else          P = P + C
    }
}

// First step of 2SNARDL: FM-OLS (k=1) or transformed FM (k>1, or trend in model)
struct nkl scalar nk_first(struct nkm scalar m)
{
    struct nkl scalar l
    real matrix Q, W, dW, S, P, A, XP, X, M, J0, G
    real colvector y, t, b, u, yt, s12, ups
    real rowvector mu
    real scalar T, c0, cf, kw, L, tr, j, ka, kz
    T  = m.N - 1
    ka = m.ka
    kz = m.kz
    y  = m.y[|2 \ m.N|]
    XP = m.XP[|2, 1 \ m.N, ka|]
    X  = XP + m.XN[|2, 1 \ m.N, ka|]
    t  = (1::T)
    // transformed regression when k>1 or when the model has a trend
    tr = (ka > 1 | m.cs >= 4)
    mu = J(1, ka, 0)
    if (m.lr == 1) {
        // long-run symmetry imposed: lambda = 0
        W  = X
        Q  = J(T, 1, 1)
        if (m.cs >= 4) Q = Q, t
        dW = nk_diff(m.XP + m.XN)
    }
    else if (tr) {
        mu = quadcross(t, XP) / quadcross(t, t)
        W  = (XP - t * mu), X
        Q  = J(T, 1, 1), t
        dW = (nk_diff(m.XP) :- mu), nk_diff(m.XP + m.XN)
    }
    else {
        W  = X
        Q  = J(T, 1, 1), XP
        dW = nk_diff(m.XP + m.XN)
    }
    if (kz > 0) {
        W  = W, m.Z[|2, 1 \ m.N, kz|]
        dW = dW, nk_diff(m.Z)
    }
    dW = dW[|2, 1 \ m.N, cols(dW)|]
    // fixed regressors are deterministic: they join the constant, without correction
    cf = cols(Q)
    if (m.kf > 0) Q = Q, m.E[|2, 1 \ m.N, m.kf|]
    c0 = cols(Q)
    kw = cols(W)
    Q  = Q, W
    A  = invsym(quadcross(Q, Q))
    b  = A * quadcross(Q, y)
    u  = y - Q * b
    L  = m.bw
    if (L < 0) L = floor(T^0.25)
    G  = dW, u
    nk_lrcov(G, L, m.pib, S, P)
    s12 = S[|1, kw + 1 \ kw, kw + 1|]
    M   = invsym(S[|1, 1 \ kw, kw|])
    if (m.fm == 1) {
        yt  = y - dW * (M * s12)
        ups = P[|1, kw + 1 \ kw, kw + 1|] - P[|1, 1 \ kw, kw|] * M * s12
        b   = A * (quadcross(Q, yt) - T * (J(c0, 1, 0) \ ups))
        u   = y - Q * b
        l.tau2 = S[kw + 1, kw + 1] - s12' * M * s12
    }
    else {
        l.tau2 = quadcross(u, u) / T
    }
    // map to (beta+, beta-, gamma, [trend])
    J0 = J(2 * ka + kz + (m.cs >= 4), cols(Q), 0)
    if (m.lr == 1) {
        for (j = 1; j <= ka; j++) {
            J0[j, c0 + j] = 1
            J0[ka + j, c0 + j] = 1
        }
        for (j = 1; j <= kz; j++) J0[2 * ka + j, c0 + ka + j] = 1
        if (m.cs >= 4) J0[2 * ka + kz + 1, 2] = 1
    }
    else if (tr) {
        for (j = 1; j <= ka; j++) {
            J0[j, c0 + j] = 1
            J0[j, c0 + ka + j] = 1
            J0[ka + j, c0 + ka + j] = 1
            if (m.cs >= 4) J0[2 * ka + kz + 1, c0 + j] = -mu[j]
        }
        for (j = 1; j <= kz; j++) J0[2 * ka + j, c0 + 2 * ka + j] = 1
        if (m.cs >= 4) J0[2 * ka + kz + 1, 2] = 1
    }
    else {
        J0[1, 2] = 1
        J0[1, c0 + 1] = 1
        J0[2, c0 + 1] = 1
        for (j = 1; j <= kz; j++) J0[2 + j, c0 + 1 + j] = 1
    }
    l.b  = J0 * b
    l.V  = makesymmetric(l.tau2 * J0 * A * J0')
    // error-correction term at every date, t = 0 at the first observation;
    // l.xi is the net trend slope once x+ and x- enter in levels
    l.a  = b[1]
    l.xi = 0
    if (m.lr == 1) {
        if (m.cs >= 4) l.xi = b[2]
    }
    else if (tr) l.xi = b[2] - mu * b[|c0 + 1 \ c0 + ka|]
    u = m.y :- l.a
    u = u - l.xi * (0::(m.N - 1))
    l.d = J(0, 1, 0)
    if (m.kf > 0) {
        l.d = b[|cf + 1 \ cf + m.kf|]
        u   = u - m.E[|1, 1 \ m.N, m.kf|] * l.d
    }
    u = u - m.XP * l.b[|1 \ ka|] - m.XN * l.b[|ka + 1 \ 2 * ka|]
    if (kz > 0) u = u - m.Z * l.b[|2 * ka + 1 \ 2 * ka + kz|]
    l.u  = u
    return(l)
}

// restrictions that turn the ECM design into the second-step design
real matrix nk_R2(struct nkm scalar m)
{
    real rowvector idx
    idx = m.ip, m.in, m.iz
    if (m.it > 0) idx = idx, m.it
    return(nk_sel(idx, m.K))
}

// fitted model, one-step or two-step
struct nkf scalar nk_model(struct nkm scalar m, struct nkl scalar l)
{
    real matrix D2, R
    if (m.tw == 0) return(nk_fit(m.D, m.dY, m.R, m.vce, m.hl))
    l  = nk_first(m)
    D2 = m.D
    D2[., 1] = nk_lag(l.u, m.first, 1)
    R = m.R
    if (m.lr == 1) R = R[|m.ka + 1, 1 \ rows(R), cols(R)|]
    R = R \ nk_R2(m)
    return(nk_fit(D2, m.dY, R, m.vce, m.hl))
}

// coefficients of the equivalent one-step ECM (theta = -rho*beta in the two-step case)
real colvector nk_full(struct nkm scalar m, struct nkf scalar f, struct nkl scalar l)
{
    real colvector b
    b = f.b
    if (m.tw == 1) {
        b[m.ip'] = -b[1] * l.b[|1 \ m.ka|]
        b[m.in'] = -b[1] * l.b[|m.ka + 1 \ 2 * m.ka|]
        if (m.kz > 0) b[m.iz'] = -b[1] * l.b[|2 * m.ka + 1 \ 2 * m.ka + m.kz|]
    }
    return(b)
}

// deterministic part of -rho*u(t-1) that the full coefficient vector leaves out
real colvector nk_shift(struct nkm scalar m, struct nkf scalar f, struct nkl scalar l)
{
    real colvector s
    if (m.tw == 0) return(J(m.n, 1, 0))
    s = l.a :+ l.xi * m.tau
    if (m.kf > 0) s = s + nk_lag(m.E[|1, 1 \ m.N, m.kf|], m.first, 1) * l.d
    return(-f.b[1] * s)
}

// long-run coefficients with delta-method variance (one-step)
void nk_long1(struct nkm scalar m, struct nkf scalar f, real colvector bl, real matrix Vl)
{
    real rowvector idx
    real matrix J0
    real scalar j
    idx = m.ip, m.in, m.iz
    if (m.cs == 4) idx = idx, m.it
    if (m.cs == 2) idx = idx, m.ic
    bl = -f.b[idx'] / f.b[1]
    J0 = J(cols(idx), m.K, 0)
    for (j = 1; j <= cols(idx); j++) {
        J0[j, 1] = f.b[idx[j]] / (f.b[1] * f.b[1])
        J0[j, idx[j]] = -1 / f.b[1]
    }
    Vl = makesymmetric(J0 * f.V * J0')
}

// recursive simulation of y from ECM coefficients b (full design) and errors e
real colvector nk_ysim(struct nkm scalar m, real colvector b, real colvector e)
{
    real colvector y, c, c0
    real scalar i, j, s, d, rho
    c0 = b
    c0[1] = 0
    if (m.p > 1) c0[m.iphi'] = J(m.p - 1, 1, 0)
    c   = m.D * c0 + e
    y   = m.y
    rho = b[1]
    for (i = 1; i <= m.n; i++) {
        s = m.first + i - 1
        d = c[i] + rho * y[s - 1]
        for (j = 1; j < m.p; j++) {
            d = d + b[m.iphi[j]] * (y[s - j] - y[s - j - 1])
        }
        y[s] = y[s - 1] + d
    }
    return(y)
}

// resampled errors: 1 iid residual, 2 wild (Rademacher), 3 moving block
real colvector nk_draw(real colvector e, real scalar type, real scalar bl)
{
    real scalar n, nb, i, a
    real colvector r, ix
    n = rows(e)
    if (type == 2) return(e :* (2 * (runiform(n, 1) :< 0.5) :- 1))
    r = e :- mean(e)
    if (type == 1) return(r[ceil(n * runiform(n, 1))])
    nb = ceil(n / bl)
    ix = J(0, 1, .)
    for (i = 1; i <= nb; i++) {
        a  = ceil((n - bl + 1) * runiform(1, 1))
        ix = ix \ (a::(a + bl - 1))
    }
    return(r[ix[|1 \ n|]])
}

// cumulative dynamic multipliers, eq. (9.13); response to a unit permanent rise
real colvector nk_mult1(real scalar rho, real scalar th, real colvector phi,
                        real colvector pi, real scalar H)
{
    real colvector y, d
    real scalar h, j
    y = J(H + 1, 1, 0)
    d = J(H + 1, 1, 0)
    for (h = 0; h <= H; h++) {
        if (h < rows(pi)) d[h + 1] = pi[h + 1]
        if (h > 0) {
            d[h + 1] = d[h + 1] + rho * y[h] + th
            for (j = 1; j <= rows(phi); j++) {
                if (h - j >= 0) d[h + 1] = d[h + 1] + phi[j] * d[h - j + 1]
            }
            y[h + 1] = y[h] + d[h + 1]
        }
        else y[1] = d[1]
    }
    return(y)
}

// all multipliers: columns m+_1..m+_ka, m-_1..m-_ka, z_1..z_kz
real matrix nk_mult(struct nkm scalar m, real colvector b, real scalar H)
{
    real matrix M
    real colvector phi
    real scalar i
    phi = J(0, 1, .)
    if (m.p > 1) phi = b[m.iphi']
    M = J(H + 1, 2 * m.ka + m.kz, .)
    for (i = 1; i <= m.ka; i++) {
        M[., i]        = nk_mult1(b[1], b[m.ip[i]], phi, nk_pick(b, m.idp, i, m.ka, m.q), H)
        M[., m.ka + i] = nk_mult1(b[1], b[m.in[i]], phi, nk_pick(b, m.idn, i, m.ka, m.q), H)
    }
    for (i = 1; i <= m.kz; i++) {
        M[., 2 * m.ka + i] = nk_mult1(b[1], b[m.iz[i]], phi, nk_pick(b, m.idz, i, m.kz, m.qz), H)
    }
    return(M)
}
real colvector nk_pick(real colvector b, real rowvector idx, real scalar i,
                       real scalar k, real scalar q)
{
    real colvector r
    real scalar j
    r = J(q, 1, 0)
    for (j = 1; j <= q; j++) r[j] = b[idx[(j - 1) * k + i]]
    return(r)
}

// ---------------------------------------------------------------- data access
struct nkm scalar nk_get()
{
    external real matrix NK_y, NK_X, NK_Z, NK_E, NK_o, NK_thr, NK_drop
    struct nkm scalar m
    m.y = NK_y
    m.X = NK_X
    m.Z = NK_Z
    m.E = NK_E
    m.N = rows(NK_y)
    m.ka = cols(NK_X)
    m.kz = cols(NK_Z)
    m.ke = cols(NK_E)
    m.p   = NK_o[1]
    m.q   = NK_o[2]
    m.qz  = NK_o[3]
    m.cs  = NK_o[4]
    m.tw  = NK_o[5]
    m.fm  = NK_o[6]
    m.lr  = NK_o[7]
    m.sr  = NK_o[8]
    m.vce = NK_o[9]
    m.hl  = NK_o[10]
    m.bw  = NK_o[11]
    m.pib = NK_o[12]
    m.kf  = 0
    if (cols(NK_o) > 12) m.kf = NK_o[13]
    m.thr = NK_thr
    nk_ps(m.X, m.thr, m.XP, m.XN)
    nk_design(m, max((m.p, m.q, m.qz * (m.kz > 0))) + 1)
    if (cols(NK_drop) > 0) m.R = m.R \ nk_sel(NK_drop, m.K)
    if (m.hl < 0) m.hl = ceil(4 * (m.n / 100)^(2 / 9))
    return(m)
}

void nk_put(string scalar y, string scalar X, string scalar Z, string scalar E,
            string scalar touse, string scalar opts, string scalar thr, string scalar drop)
{
    external real matrix NK_y, NK_X, NK_Z, NK_E, NK_o, NK_thr, NK_drop
    real matrix dX
    string rowvector tk
    real scalar N
    NK_y = st_data(., y, touse)
    N    = rows(NK_y)
    NK_X = st_data(., tokens(X), touse)
    NK_Z = J(N, 0, .)
    NK_E = J(N, 0, .)
    if (strtrim(Z) != "") NK_Z = st_data(., tokens(Z), touse)
    if (strtrim(E) != "") NK_E = st_data(., tokens(E), touse)
    NK_o = strtoreal(tokens(opts))
    dX   = NK_X[|2, 1 \ N, cols(NK_X)|] - NK_X[|1, 1 \ N - 1, cols(NK_X)|]
    if (thr == "mean") NK_thr = mean(dX)
    else {
        tk = tokens(thr)
        if (cols(tk) == 1) NK_thr = J(1, cols(NK_X), strtoreal(tk[1]))
        else               NK_thr = strtoreal(tk)
    }
    NK_drop = J(1, 0, .)
    if (strtrim(drop) != "") NK_drop = strtoreal(tokens(drop))
}

// names of the design columns
string rowvector nk_names(struct nkm scalar m, string scalar yn, string rowvector xn,
                          string rowvector zn, string rowvector en)
{
    string rowvector s
    string scalar op
    real scalar i, j
    s = J(1, m.K, "")
    s[1] = "L." + yn
    if (m.tw == 1) s[1] = "L.ect"
    for (i = 1; i <= m.ka; i++) {
        s[m.ip[i]] = "L." + xn[i] + "_p"
        s[m.in[i]] = "L." + xn[i] + "_n"
    }
    for (i = 1; i <= m.kz; i++) s[m.iz[i]] = "L." + zn[i]
    if (m.ic > 0) s[m.ic] = "_cons"
    if (m.it > 0) s[m.it] = "trend"
    for (j = 1; j < m.p; j++) s[m.iphi[j]] = nk_op(j) + yn
    for (j = 0; j < m.q; j++) {
        op = nk_op(j)
        for (i = 1; i <= m.ka; i++) {
            s[m.idp[j * m.ka + i]] = op + xn[i] + "_p"
            s[m.idn[j * m.ka + i]] = op + xn[i] + "_n"
        }
    }
    for (j = 0; j < m.qz; j++) {
        for (i = 1; i <= m.kz; i++) s[m.idz[j * m.kz + i]] = nk_op(j) + zn[i]
    }
    for (i = 1; i <= m.ke; i++) s[m.ie[i]] = en[i]
    return(s)
}
string scalar nk_op(real scalar j)
{
    if (j == 0) return("D.")
    if (j == 1) return("LD.")
    return("L" + strofreal(j) + "D.")
}

// ---------------------------------------------------------------- lag selection
// common sample; aic/bic = n ln(ssr/n) + pen*k
void nk_select(real scalar P, real scalar Q, real scalar QZ, real scalar bic, string scalar out)
{
    struct nkm scalar m
    struct nkf scalar f
    real scalar p, q, qz, first, pen, ic, best
    real rowvector bb
    real matrix tab
    m = nk_get()
    first = max((P, Q, QZ * (m.kz > 0))) + 1
    best = .
    bb   = (1, 1, 1)
    tab  = J(0, 5, .)
    for (p = 1; p <= P; p++) {
        for (q = 1; q <= Q; q++) {
            for (qz = 1; qz <= max((1, QZ * (m.kz > 0))); qz++) {
                m.p  = p
                m.q  = q
                m.qz = qz
                nk_design(m, first)
                f = nk_fit(m.D, m.dY, m.R, 0, 0)
                pen = 2
                if (bic == 1) pen = ln(f.n)
                ic  = f.n * ln(f.ssr / f.n) + pen * f.k
                tab = tab \ (p, q, qz, f.n * ln(f.ssr / f.n) + 2 * f.k, f.n * ln(f.ssr / f.n) + ln(f.n) * f.k)
                if (ic < best) {
                    best = ic
                    bb   = (p, q, qz)
                }
            }
        }
    }
    st_matrix(out, tab)
    st_local("p", strofreal(bb[1]))
    st_local("q", strofreal(bb[2]))
    st_local("qz", strofreal(bb[3]))
}

// general-to-specific: drop insignificant short-run terms one at a time
void nk_gets(real scalar alpha)
{
    external real matrix NK_drop
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real rowvector cand, pv
    real scalar go, j, w, mx
    go = 1
    while (go) {
        m = nk_get()
        f = nk_model(m, l)
        cand = m.iphi, m.idp, m.idn, m.idz
        go = 0
        mx = alpha
        w  = 0
        for (j = 1; j <= cols(cand); j++) {
            if (f.V[cand[j], cand[j]] > 0 & !anyof(NK_drop, cand[j])) {
                pv = 2 * ttail(f.n - f.k, abs(f.b[cand[j]]) / sqrt(f.V[cand[j], cand[j]]))
                if (pv > mx) {
                    mx = pv
                    w  = cand[j]
                }
            }
        }
        if (w > 0) {
            NK_drop = NK_drop, w
            go = 1
        }
    }
    st_local("drop", invtokens(strofreal(NK_drop)))
}

// ---------------------------------------------------------------- estimation
void nk_estimate(string scalar yn, string scalar xn, string scalar zn, string scalar en)
{
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real colvector bl, dep
    real matrix Vl
    string rowvector nm, ln
    real rowvector sel
    real scalar tss, i
    m  = nk_get()
    f  = nk_model(m, l)
    nm = nk_names(m, yn, tokens(xn), tokens(zn), tokens(en))
    sel = (1..m.K)
    if (m.tw == 1) {
        sel = 1
        for (i = 2; i <= m.K; i++) {
            if (!anyof((m.ip, m.in, m.iz, m.it), i)) sel = sel, i
        }
        bl = l.b
        Vl = l.V
    }
    else nk_long1(m, f, bl, Vl)
    st_matrix("nk_b", f.b[sel']')
    st_matrix("nk_V", f.V[sel', sel])
    st_matrixcolstripe("nk_b", (J(cols(sel), 1, ""), nm[sel]'))
    st_matrixcolstripe("nk_V", (J(cols(sel), 1, ""), nm[sel]'))
    st_matrixrowstripe("nk_V", (J(cols(sel), 1, ""), nm[sel]'))
    ln = J(1, 0, "")
    for (i = 1; i <= m.ka; i++) ln = ln, tokens(xn)[i] + "_p"
    for (i = 1; i <= m.ka; i++) ln = ln, tokens(xn)[i] + "_n"
    for (i = 1; i <= m.kz; i++) ln = ln, tokens(zn)[i]
    if (rows(bl) > cols(ln)) {
        if (m.cs >= 4) ln = ln, "trend"
        else           ln = ln, "_cons"
    }
    st_matrix("nk_bl", bl')
    st_matrix("nk_Vl", Vl)
    st_matrixcolstripe("nk_bl", (J(cols(ln), 1, ""), ln'))
    st_matrixcolstripe("nk_Vl", (J(cols(ln), 1, ""), ln'))
    st_matrixrowstripe("nk_Vl", (J(cols(ln), 1, ""), ln'))
    dep = m.dY :- mean(m.dY)
    tss = quadcross(dep, dep)
    st_numscalar("nk_N", f.n)
    st_numscalar("nk_k", f.k)
    st_numscalar("nk_ssr", f.ssr)
    st_numscalar("nk_r2", 1 - f.ssr / tss)
    st_numscalar("nk_r2a", 1 - (f.ssr / (f.n - f.k)) / (tss / (f.n - 1)))
    st_numscalar("nk_ll", -0.5 * f.n * (ln(2 * pi()) + ln(f.ssr / f.n) + 1))
    st_numscalar("nk_aic", ln(f.ssr / f.n) + 2 * f.k / f.n)
    st_numscalar("nk_bic", ln(f.ssr / f.n) + ln(f.n) * f.k / f.n)
    st_numscalar("nk_first", m.first)
    st_numscalar("nk_hl", m.hl)
    if (m.tw == 1) st_numscalar("nk_tau2", l.tau2)
    else           st_numscalar("nk_tau2", .)
}
end
mata:

// ==========================================================================
//  Bounds tests: F (all lagged levels) and t (lagged y)
// ==========================================================================
real rowvector nk_ixr(struct nkm scalar m)
{
    real rowvector ix
    ix = m.ip
    if (m.lr != 1) ix = ix, m.in
    if (m.kz > 0) ix = ix, m.iz
    if (m.cs == 2) ix = ix, m.ic
    if (m.cs == 4) ix = ix, m.it
    return(ix)
}

// returns (F, t); always the classical OLS covariance of the one-step ECM
real rowvector nk_bounds(struct nkm scalar m)
{
    struct nkf scalar f
    real rowvector ix, w
    f  = nk_fit(m.D, m.dY, m.R, 0, 0)
    ix = nk_ixr(m)
    w  = nk_wald(nk_sel((1, ix), m.K), f.b, f.V)
    return((w[1] / w[2], f.b[1] / sqrt(f.V[1, 1])))
}

// restrictions of the no-levels null, eq. (9.24) of SYG
real matrix nk_Rnolev(struct nkm scalar m)
{
    real rowvector ix
    ix = 1, m.ip, m.in, m.iz
    if (m.cs == 2) ix = ix, m.ic
    if (m.cs == 4) ix = ix, m.it
    return(nk_sel(ix, m.K))
}

// ==========================================================================
//  Symmetry tests
//  columns: 1 LR, 2 SR additive, 3 SR pairwise, 4 impact, 5 joint (LR+pairwise),
//           6 primitive LR (Cho), 7 primitive joint (Cho);  rows: W, df
// ==========================================================================
real matrix nk_sym(struct nkm scalar m)
{
    struct nkf scalar f
    struct nkl scalar l
    real matrix S, Rl, A, Rg, W
    real rowvector w
    real colvector b, u, ylag
    real scalar s2, c
    S = J(2, 7, .)
    f = nk_model(m, l)
    if (m.tw == 0) {
        if (m.lr != 1) S[., 1] = nk_wald(nk_Rlr(m), f.b, f.V)'
    }
    else if (m.lr != 1) {
        Rl = I(m.ka), -I(m.ka), J(m.ka, rows(l.b) - 2 * m.ka, 0)
        S[., 1] = nk_wald(Rl, l.b, l.V)'
    }
    if (m.sr == 0) {
        S[., 2] = nk_wald(nk_Radd(m), f.b, f.V)'
        S[., 3] = nk_wald(nk_Rpair(m), f.b, f.V)'
        S[., 4] = nk_wald(nk_Rimp(m), f.b, f.V)'
        if (m.lr != 1) {
            if (m.tw == 0) S[., 5] = nk_wald(nk_Rlr(m) \ nk_Rpair(m), f.b, f.V)'
            else           S[., 5] = S[., 1] + S[., 3]
        }
    }
    // supplementary tests, Section 5.2 of Cho (2026): static regression with trend
    if (m.cs >= 4 & m.lr != 1 & m.tw == 0) {
        W    = m.D[., m.ip], m.D[., m.in]
        if (m.kz > 0) W = W, m.D[., m.iz]
        W    = W, m.tau, J(m.n, 1, 1)
        if (m.kf > 0) W = W, nk_lag(m.E[|1, 1 \ m.N, m.kf|], m.first, 1)
        ylag = m.D[., 1]
        A    = invsym(quadcross(W, W))
        b    = A * quadcross(W, ylag)
        u    = ylag - W * b
        s2   = quadcross(u, u) / m.n
        c    = cols(W)
        Rg   = I(m.ka), -I(m.ka), J(m.ka, c - 2 * m.ka, 0)
        w    = nk_wald(Rg, b, s2 * A)
        S[., 6] = w'
        if (m.sr == 0) S[., 7] = S[., 6] + S[., 3]
    }
    return(S)
}

// ==========================================================================
//  Recursive bootstrap of any statistic under R0*b = 0
//  what: 1 bounds, 2 symmetry, 3 symmetry variable by variable
//  resu = 1: residuals of the unrestricted model (SYG 2014, Section 9.3)
//  rej  = 1: draws with rho > -1e-4 are replaced (SYG 2014, footnote 17)
// ==========================================================================
real matrix nk_boot(struct nkm scalar m, real matrix R0, real scalar resu,
                    real scalar B, real scalar type, real scalar bl, real scalar what,
                    | real scalar rej)
{
    struct nkm scalar ms, mb
    struct nkf scalar f0, fu
    struct nkf scalar fr
    struct nkl scalar lr
    real matrix out, S
    real colvector e, y
    real scalar b, w, tries
    if (args() < 8) rej = 0
    ms = m
    ms.tw = 0
    mb = m
    if (what == 1) mb.tw = 0
    f0 = nk_fit(ms.D, ms.dY, ms.R \ R0, 0, 0)
    e  = f0.e
    if (resu == 1) {
        fu = nk_fit(ms.D, ms.dY, ms.R, 0, 0)
        e  = fu.e
    }
    w = 7
    if (what == 1) w = 2
    if (what == 3) w = 4 * m.ka
    out = J(B, w, .)
    tries = 0
    for (b = 1; b <= B; b++) {
        y = nk_ysim(ms, f0.b, nk_draw(e, type, bl))
        nk_yfill(mb, y)
        if (rej == 1) {
            tries = tries + 1
            fr = nk_model(mb, lr)
            if (fr.b[1] > -1e-4 & tries < 20 * B) {
                b = b - 1
                continue
            }
        }
        if (what == 1) out[b, .] = nk_bounds(mb)
        else if (what == 3) {
            S = nk_symv(mb)
            out[b, .] = vec(S[., (1, 3, 5, 7)]')'
        }
        else {
            S = nk_sym(mb)
            out[b, .] = S[1, .]
        }
    }
    return(out)
}

real scalar nk_q(real colvector x, real scalar p)
{
    real colvector s
    real scalar n, h, lo
    s = sort(select(x, x :< .), 1)
    n = rows(s)
    if (n == 0) return(.)
    h  = (n - 1) * p + 1
    lo = floor(h)
    if (lo >= n) return(s[n])
    return(s[lo] + (h - lo) * (s[lo + 1] - s[lo]))
}

// share of draws at least as extreme; side=1 right tail, -1 left tail
real scalar nk_pv(real colvector x, real scalar s, real scalar side)
{
    real colvector z
    if (s >= .) return(.)
    z = select(x, x :< .)
    if (rows(z) == 0) return(.)
    if (side == 1) return(mean(z :>= s))
    return(mean(z :<= s))
}

real scalar nk_block(struct nkm scalar m, real scalar bl)
{
    if (bl > 0) return(min((bl, m.n)))
    return(max((1, floor(m.n^(1 / 3)))))
}

// ==========================================================================
//  Simulated critical values (Pesaran, Shin, Smith 2001): I(0) and I(1) regressors
// ==========================================================================
real scalar nk_ssr(real matrix M, real rowvector ix)
{
    real scalar c
    real colvector v
    c = cols(M)
    if (cols(ix) == 0) return(M[c, c])
    v = M[ix', c]
    return(M[c, c] - v' * invsym(M[ix', ix]) * v)
}

real matrix nk_cvsim(real scalar T, real scalar k, real scalar cs, real scalar i1, real scalar reps)
{
    real matrix out, x, W, M
    real colvector y, ey
    real rowvector ia, ir
    real scalar r, su, s0, st, df, nd, j, dfF
    out = J(reps, 2, .)
    nd  = 0
    if (cs >= 2) nd = 1
    if (cs >= 4) nd = 2
    // columns: 1 y, 2..k+1 x, then const, trend, last = dy
    ia  = (1..(1 + k + nd))
    ir  = J(1, 0, .)
    if (cs == 3 | cs == 4) ir = k + 2
    if (cs == 5) ir = (k + 2, k + 3)
    df  = T - cols(ia)
    dfF = cols(ia) - cols(ir)
    for (r = 1; r <= reps; r++) {
        ey = rnormal(T, 1, 0, 1)
        y  = 0 \ runningsum(ey)
        x  = rnormal(T, k, 0, 1)
        if (i1 == 1) {
            for (j = 1; j <= k; j++) x[., j] = runningsum(x[., j])
        }
        W = y[|1 \ T|], x
        if (i1 == 1) W = y[|1 \ T|], (J(1, k, 0) \ x[|1, 1 \ T - 1, k|])
        if (cs >= 2) W = W, J(T, 1, 1)
        if (cs >= 4) W = W, (1::T)
        M  = quadcross((W, ey), (W, ey))
        su = nk_ssr(M, ia)
        s0 = nk_ssr(M, ir)
        st = nk_ssr(M, (2..cols(ia)))
        out[r, 1] = ((s0 - su) / dfF) / (su / df)
        // t has the sign of the coefficient on lagged y
        out[r, 2] = nk_tsign(M, ia) * sqrt(max((0, (st - su) / (su / df))))
    }
    return(out)
}
real scalar nk_tsign(real matrix M, real rowvector ia)
{
    real colvector b
    b = invsym(M[ia', ia]) * M[ia', cols(M)]
    return(sign(b[1]))
}

// rows: F, t; columns: I(0) 10 5 1, I(1) 10 5 1, p0, p1
real matrix nk_cvtab(real matrix s0, real matrix s1, real rowvector ob)
{
    real matrix C
    real scalar j, sd, a
    real rowvector al
    al = (0.10, 0.05, 0.01)
    C  = J(2, 8, .)
    for (j = 1; j <= 2; j++) {
        sd = 1
        if (j == 2) sd = -1
        for (a = 1; a <= 3; a++) {
            if (sd == 1) {
                C[j, a]     = nk_q(s0[., j], 1 - al[a])
                C[j, 3 + a] = nk_q(s1[., j], 1 - al[a])
            }
            else {
                C[j, a]     = nk_q(s0[., j], al[a])
                C[j, 3 + a] = nk_q(s1[., j], al[a])
            }
        }
        C[j, 7] = nk_pv(s0[., j], ob[j], sd)
        C[j, 8] = nk_pv(s1[., j], ob[j], sd)
    }
    return(C)
}

void nk_do_cv(real scalar T, real scalar k, real scalar cs, real scalar reps, string scalar out)
{
    real matrix s0, s1
    s0 = nk_cvsim(T, k, cs, 0, reps)
    s1 = nk_cvsim(T, k, cs, 1, reps)
    st_matrix(out, nk_cvtab(s0, s1, (., .)))
}

// ---------------------------------------------------------------- drivers
void nk_do_bounds(real scalar reps, real scalar B, real scalar type, real scalar bl,
                  real scalar resu)
{
    struct nkm scalar m
    real rowvector ob, bp, k
    real matrix s0, s1, Z
    real scalar T
    m  = nk_get()
    ob = nk_bounds(m)
    T  = m.n
    st_matrix("nk_ob", ob)
    // conservative: decomposed variables counted once; liberal: every partial sum
    k = (m.ka + m.kz, 2 * m.ka + m.kz)
    if (m.lr == 1) k[2] = k[1]
    st_matrix("nk_kk", k)
    s0 = nk_cvsim(T, k[1], m.cs, 0, reps)
    s1 = nk_cvsim(T, k[1], m.cs, 1, reps)
    st_matrix("nk_cv1", nk_cvtab(s0, s1, ob))
    if (k[2] != k[1]) {
        s0 = nk_cvsim(T, k[2], m.cs, 0, reps)
        s1 = nk_cvsim(T, k[2], m.cs, 1, reps)
    }
    st_matrix("nk_cv2", nk_cvtab(s0, s1, ob))
    bp = J(1, 2, .)
    st_matrix("nk_bcv", J(2, 3, .))
    if (B > 0) {
        Z = nk_boot(m, nk_Rnolev(m), resu, B, type, nk_block(m, bl), 1)
        bp = nk_pv(Z[., 1], ob[1], 1), nk_pv(Z[., 2], ob[2], -1)
        st_matrix("nk_bcv", (nk_q(Z[., 1], .90), nk_q(Z[., 1], .95), nk_q(Z[., 1], .99) \
                             nk_q(Z[., 2], .10), nk_q(Z[., 2], .05), nk_q(Z[., 2], .01)))
        st_matrix("nk_bdraw", Z)
    }
    st_matrix("nk_bp", bp)
}

// ECM without the decomposed variables: do the other levels cointegrate with y?
void nk_do_nox(real scalar reps)
{
    struct nkm scalar m
    real rowvector ob
    real scalar k
    m    = nk_get()
    m.X  = J(m.N, 0, .)
    m.XP = m.X
    m.XN = m.X
    m.ka = 0
    m.lr = 0
    m.sr = 0
    k    = m.first
    nk_design(m, k)
    m.R  = J(0, m.K, .)
    ob = nk_bounds(m)
    st_matrix("nk_nox", nk_cvtab(nk_cvsim(m.n, m.kz, m.cs, 0, reps), nk_cvsim(m.n, m.kz, m.cs, 1, reps), ob))
    st_matrix("nk_noxs", ob)
}

// one row of the specification table
void nk_do_cmp(string scalar out, | real scalar i)
{
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real colvector bl, d
    real matrix Vl
    real rowvector r, ob
    if (args() < 2) i = 1
    m = nk_get()
    f = nk_model(m, l)
    if (m.tw == 1) {
        bl = l.b
        Vl = l.V
    }
    else nk_long1(m, f, bl, Vl)
    d = m.dY :- mean(m.dY)
    r = f.b[1], sqrt(f.V[1, 1]), bl[i], sqrt(Vl[i, i]), bl[m.ka + i], sqrt(Vl[m.ka + i, m.ka + i])
    r = r, 1 - (f.ssr / (f.n - f.k)) / (quadcross(d, d) / (f.n - 1))
    r = r, ln(f.ssr / f.n) + 2 * f.k / f.n, ln(f.ssr / f.n) + ln(f.n) * f.k / f.n
    ob = (., .)
    if (m.tw == 0) ob = nk_bounds(m)
    st_matrix(out, (r, ob))
}

void nk_do_sym(real scalar B, real scalar type, real scalar bl, real scalar ardl,
               | real scalar resu, real scalar rej)
{
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real matrix S, Z, R, T, D, Sv, Tv
    real scalar j, a, i, c
    if (args() < 5) resu = 0
    if (args() < 6) rej = 0
    m = nk_get()
    S = nk_sym(m)
    f = nk_model(m, l)
    T = J(7, 5, .)
    T[., 1] = S[1, .]'
    T[., 2] = S[2, .]'
    for (j = 1; j <= 7; j++) {
        if (S[1, j] < .) {
            // the primitive long-run statistic has no chi-squared limit (Theorem 2)
            if (j <= 5) {
                T[j, 3] = chi2tail(S[2, j], S[1, j])
                T[j, 4] = Ftail(S[2, j], f.n - f.k, S[1, j] / S[2, j])
            }
        }
    }
    if (B > 0) {
        D = J(B, 7, .)
        a = nk_block(m, bl)
        if (ardl == 1) D = nk_boot(m, nk_Rlr(m) \ nk_Rpair(m), resu, B, type, a, 2, rej)
        else {
            for (j = 1; j <= 5; j++) {
                if (S[1, j] < .) {
                    if (j == 1) R = nk_Rlr(m)
                    if (j == 2) R = nk_Radd(m)
                    if (j == 3) R = nk_Rpair(m)
                    if (j == 4) R = nk_Rimp(m)
                    if (j == 5) R = nk_Rlr(m) \ nk_Rpair(m)
                    Z = nk_boot(m, R, resu, B, type, a, 2, rej)
                    D[., j] = Z[., j]
                    if (j == 1) D[., 6] = Z[., 6]
                    if (j == 5) D[., 7] = Z[., 7]
                }
            }
        }
        for (j = 1; j <= 7; j++) T[j, 5] = nk_pv(D[., j], S[1, j], 1)
        st_matrix("nk_bdraw", D)
    }
    st_matrix("nk_sym", T)
    // several decomposed variables: the same tests one variable at a time
    if (m.ka > 1) {
        Sv = nk_symv(m)
        Tv = J(4 * m.ka, 5, .)
        if (B > 0 & ardl == 1) D = nk_boot(m, nk_Rlr(m) \ nk_Rpair(m), resu, B, type, a, 3, rej)
        for (i = 1; i <= m.ka; i++) {
            for (j = 1; j <= 4; j++) {
                c = 4 * (i - 1) + j
                if (Sv[i, 2 * j - 1] < .) {
                    Tv[c, 1] = Sv[i, 2 * j - 1]
                    Tv[c, 2] = Sv[i, 2 * j]
                    Tv[c, 3] = chi2tail(Tv[c, 2], Tv[c, 1])
                    Tv[c, 4] = Ftail(Tv[c, 2], f.n - f.k, Tv[c, 1] / Tv[c, 2])
                    if (B > 0) {
                        if (ardl == 0) D = nk_boot(m, nk_Rvar(m, i, j), resu, B, type, a, 3, rej)
                        Tv[c, 5] = nk_pv(D[., c], Tv[c, 1], 1)
                    }
                }
            }
        }
        st_matrix("nk_symv", Tv)
    }
}

// drift benchmark, eq. (7) of Golitsis and Szamosi: one row per decomposed variable
// columns: beta+ - beta-, benchmark, mu, share; also the drift accounting
void nk_do_drift()
{
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real colvector bl, mp, mn, mz, mu
    real matrix Vl, T
    real scalar dy, i, o, j, tr
    m = nk_get()
    f = nk_model(m, l)
    if (m.tw == 1) bl = l.b
    else nk_long1(m, f, bl, Vl)
    dy = mean(m.dY)
    mp = mean(nk_lag(nk_diff(m.XP), m.first, 0))'
    mn = mean(nk_lag(nk_diff(m.XN), m.first, 0))'
    mu = (mp - mn) / 2
    o  = dy
    if (m.kz > 0) {
        mz = mean(nk_lag(nk_diff(m.Z), m.first, 0))'
        o  = o - mz' * bl[|2 * m.ka + 1 \ 2 * m.ka + m.kz|]
    }
    T = J(m.ka, 4, .)
    for (i = 1; i <= m.ka; i++) {
        tr = o
        for (j = 1; j <= m.ka; j++) {
            if (j != i) tr = tr - bl[j] * mp[j] - bl[m.ka + j] * mn[j]
        }
        T[i, 1] = bl[i] - bl[m.ka + i]
        T[i, 2] = tr / mu[i]
        T[i, 3] = mu[i]
        T[i, 4] = T[i, 1] / T[i, 2]
    }
    st_matrix("nk_drift", T)
    st_numscalar("nk_dy", dy)
    st_numscalar("nk_dyx", o)
}

// ==========================================================================
//  Cumulative dynamic multipliers with bootstrap intervals
// ==========================================================================
void nk_do_mult(real scalar H, real scalar B, real scalar type, real scalar bl, real scalar lev)
{
    struct nkm scalar m, mb
    struct nkf scalar f, fb
    struct nkl scalar l, lb
    real matrix M, Md, Out, LO, HI, M1, Bl, Vl
    real colvector b, bb, e, sh, y, blr
    real scalar i, r, nc, a, ok, c, h
    m  = nk_get()
    f  = nk_model(m, l)
    b  = nk_full(m, f, l)
    M  = nk_mult(m, b, H)
    nc = cols(M)
    Md = M, (M[|1, 1 \ H + 1, m.ka|] - M[|1, m.ka + 1 \ H + 1, 2 * m.ka|])
    st_matrix("nk_M", Md)
    LO = J(H + 1, cols(Md), .)
    HI = LO
    ok = 0
    if (B > 0) {
        a   = nk_block(m, bl)
        sh  = nk_shift(m, f, l)
        e   = f.e
        Out = J(B, (H + 1) * cols(Md), .)
        Bl  = J(B, 2 * m.ka + m.kz, .)
        mb  = m
        for (r = 1; r <= B; r++) {
            y = nk_ysim(m, b, sh + nk_draw(e, type, a))
            nk_yfill(mb, y)
            fb = nk_model(mb, lb)
            // a draw with no error correction has no long run and is discarded
            if (fb.b[1] < -1e-4 & fb.b[1] > -2) {
                bb = nk_full(mb, fb, lb)
                M1 = nk_mult(mb, bb, H)
                M1 = M1, (M1[|1, 1 \ H + 1, m.ka|] - M1[|1, m.ka + 1 \ H + 1, 2 * m.ka|])
                Out[r, .] = vec(M1)'
                if (m.tw == 1) blr = lb.b
                else nk_long1(mb, fb, blr, Vl)
                Bl[r, .] = blr[|1 \ 2 * m.ka + m.kz|]'
                ok = ok + 1
            }
        }
        for (c = 1; c <= cols(Md); c++) {
            for (h = 1; h <= H + 1; h++) {
                i = (c - 1) * (H + 1) + h
                LO[h, c] = nk_q(Out[., i], (1 - lev) / 2)
                HI[h, c] = nk_q(Out[., i], (1 + lev) / 2)
            }
        }
        M1 = J(cols(Bl), 2, .)
        for (c = 1; c <= cols(Bl); c++) {
            M1[c, 1] = nk_q(Bl[., c], (1 - lev) / 2)
            M1[c, 2] = nk_q(Bl[., c], (1 + lev) / 2)
        }
        st_matrix("nk_blci", M1)
    }
    st_matrix("nk_LO", LO)
    st_matrix("nk_HI", HI)
    st_numscalar("nk_ok", ok)
}

// ==========================================================================
//  Fitted values, residuals, error-correction term -> Stata variables
// ==========================================================================
void nk_do_predict(string scalar v, string scalar touse, string scalar what)
{
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real colvector r, bl
    real matrix Vl
    m = nk_get()
    f = nk_model(m, l)
    r = J(m.N, 1, .)
    if (what == "residuals") r[|m.first \ m.N|] = f.e
    if (what == "xb")        r[|m.first \ m.N|] = m.dY - f.e
    if (what == "level")     r[|m.first \ m.N|] = nk_lag(m.y, m.first, 1) + m.dY - f.e
    if (what == "ect") {
        if (m.tw == 1) r = l.u
        else {
            nk_long1(m, f, bl, Vl)
            r = m.y - m.XP * bl[|1 \ m.ka|] - m.XN * bl[|m.ka + 1 \ 2 * m.ka|]
            if (m.kz > 0) r = r - m.Z * bl[|2 * m.ka + 1 \ 2 * m.ka + m.kz|]
            if (m.cs == 4) r = r - bl[rows(bl)] * (0::(m.N - 1))
            if (m.cs == 5) r = r + (f.b[m.it] / f.b[1]) * (0::(m.N - 1))
            if (m.cs == 2) r = r :- bl[rows(bl)]
            if (m.cs >= 3) r = r :+ f.b[m.ic] / f.b[1]
            if (m.kf > 0) r = r + m.E[|1, 1 \ m.N, m.kf|] * f.b[m.ie[|1 \ m.kf|]'] / f.b[1]
        }
    }
    st_store(., v, touse, r)
}

void nk_do_ps(string scalar vp, string scalar vn, string scalar touse)
{
    struct nkm scalar m
    m = nk_get()
    st_store(., tokens(vp), touse, m.XP)
    st_store(., tokens(vn), touse, m.XN)
}
end
mata:
// ==========================================================================
//  Sign-split innovation models, Section 2.5 of Golitsis and Szamosi (2026)
// ==========================================================================
struct nki {
    real scalar    N, p, q, r, mm, first, n, kz, hyb, sta, tau, vL, H, sig, K
    real rowvector iphi, ia, ib, iz, ilev
    real colvector y, x, dy, a, eta, b, u
    real matrix    Z, dZ, D, XXi, V
}

// AR(m) with constant; residuals placed at rows m+1..N
void nk_ar(real colvector x, real scalar m, real scalar first,
           real colvector a, real colvector eta, real scalar ssr)
{
    real matrix W
    real colvector v, e
    real scalar j, N
    N = rows(x)
    v = x[|first \ N|]
    W = J(rows(v), 1, 1)
    for (j = 1; j <= m; j++) W = W, x[|first - j \ N - j|]
    a   = invsym(quadcross(W, W)) * quadcross(W, v)
    e   = v - W * a
    ssr = quadcross(e, e)
    eta = J(N, 1, 0)
    eta[|first \ N|] = e
}

real scalar nk_arsel(real colvector x, real scalar mmax, real scalar aic)
{
    real scalar m, best, bm, ssr, ic, n, pen
    real colvector a, e
    n    = rows(x) - mmax
    pen  = ln(n)
    if (aic == 1) pen = 2
    best = .
    bm   = 1
    for (m = 1; m <= mmax; m++) {
        nk_ar(x, m, mmax + 1, a, e, ssr)
        ic = n * ln(ssr / n) + pen * (m + 1)
        if (ic < best) {
            best = ic
            bm   = m
        }
    }
    return(bm)
}

// split regressors: innovations by sign, or the level around tau (state = 1)
void nk_isplit(struct nki scalar s, real colvector A, real colvector B)
{
    real colvector v
    v = s.eta
    if (s.sta == 1) v = s.x :- s.tau
    A = v :* (v :> 0)
    B = v :* (v :<= 0)
}

void nk_iest(struct nki scalar s, real scalar first)
{
    real colvector A, B
    real matrix W
    real scalar j, c
    nk_isplit(s, A, B)
    s.first = first
    s.n     = s.N - first + 1
    W = J(s.n, 1, 1)
    c = 2
    s.iphi = nk_rng(c, s.p)
    c = c + s.p
    s.ia = nk_rng(c, s.q + 1)
    c = c + s.q + 1
    s.ib = nk_rng(c, s.q + 1)
    c = c + s.q + 1
    s.iz = nk_rng(c, s.kz * (s.r + 1))
    c = c + s.kz * (s.r + 1)
    s.ilev = nk_rng(c, s.hyb * (1 + s.kz))
    for (j = 1; j <= s.p; j++) W = W, nk_lag(s.dy, first, j)
    for (j = 0; j <= s.q; j++) W = W, nk_lag(A, first, j)
    for (j = 0; j <= s.q; j++) W = W, nk_lag(B, first, j)
    if (s.kz > 0) {
        for (j = 0; j <= s.r; j++) W = W, nk_lag(s.dZ, first, j)
    }
    if (s.hyb == 1) W = W, nk_lag((s.y, s.Z), first, 1)
    s.D   = W
    s.K   = cols(W)
    s.XXi = invsym(quadcross(W, W))
    s.b   = s.XXi * quadcross(W, nk_lag(s.dy, first, 0))
    s.u   = nk_lag(s.dy, first, 0) - W * s.b
}

// cumulative response, eq. (9); the hybrid ECM adds rho * y(h-1)
real colvector nk_iresp(struct nki scalar s, real colvector b, real rowvector ix, real scalar H)
{
    real colvector c, psi
    real scalar h, j, rho
    psi = J(H + 1, 1, 0)
    c   = J(H + 1, 1, 0)
    rho = 0
    if (s.hyb == 1) rho = b[s.ilev[1]]
    for (h = 0; h <= H; h++) {
        if (h <= s.q) psi[h + 1] = b[ix[h + 1]]
        for (j = 1; j <= s.p; j++) {
            if (h - j >= 0) psi[h + 1] = psi[h + 1] + b[s.iphi[j]] * psi[h - j + 1]
        }
        if (h > 0) {
            psi[h + 1] = psi[h + 1] + rho * c[h]
            c[h + 1]   = c[h] + psi[h + 1]
        }
        else c[1] = psi[1]
    }
    return(s.sig * c)
}

// m+, m-, m+ - m- at horizons 0..H
real matrix nk_iall(struct nki scalar s, real colvector b, real scalar H)
{
    real matrix M
    M = nk_iresp(s, b, s.ia, H), nk_iresp(s, b, s.ib, H)
    return((M, M[., 1] - M[., 2]))
}

real scalar nk_hacL(real scalar n)
{
    return(ceil(4 * (n / 100)^(2 / 9)))
}

real scalar nk_ifirst(real scalar p, real scalar q, real scalar r, real scalar m)
{
    return(max((p + 2, m + 1 + q, r + 2, 2)))
}

void nk_do_innov(string scalar yv, string scalar xv, string scalar zv, string scalar touse,
                 string scalar opts)
{
    struct nki scalar s, t
    real rowvector o
    real matrix M, Out, LO, HI, G, SE, ics
    real colvector a, b, ys, xs, w, d, uu, ee, dys, As, Bs, z0
    real scalar P, Q, H, B, dw, lev, p, q, first, best, ic, ssr, i, h, L, st, j
    real scalar bp, bq, pen, c, v, z
    o    = strtoreal(tokens(opts))
    // P Q r mmax mfix H B dw lev pfix qfix hyb sta tau bic
    P = o[1]
    Q = o[2]
    H = o[6]
    B = o[7]
    dw = o[8]
    lev = o[9]
    s.y  = st_data(., yv, touse)
    s.x  = st_data(., xv, touse)
    s.N  = rows(s.y)
    s.Z  = J(s.N, 0, .)
    if (strtrim(zv) != "") s.Z = st_data(., tokens(zv), touse)
    s.kz  = cols(s.Z)
    s.dy  = nk_diff(s.y)
    s.dZ  = nk_diff(s.Z)
    s.r   = o[3]
    s.hyb = o[12]
    s.sta = o[13]
    s.tau = o[14]
    s.mm  = o[5]
    if (s.mm <= 0) s.mm = nk_arsel(s.x, o[4], 0)
    nk_ar(s.x, s.mm, s.mm + 1, a, b, ssr)
    s.a   = a
    s.eta = b
    s.sig = sqrt(ssr / (s.N - s.mm - s.mm - 1))
    if (s.sta == 1) s.sig = 1
    // lag orders on a common sample
    bp = o[10]
    bq = o[11]
    ics = J(0, 4, .)
    if (bp < 0 | bq < 0) {
        first = nk_ifirst(P, Q, s.r, s.mm)
        best  = .
        for (p = 0; p <= P; p++) {
            for (q = 0; q <= Q; q++) {
                s.p = p
                s.q = q
                nk_iest(s, first)
                ssr = quadcross(s.u, s.u)
                pen = 2
                if (o[15] == 1) pen = ln(s.n)
                ic  = s.n * ln(ssr / s.n) + pen * s.K
                ics = ics \ (p, q, s.n * ln(ssr / s.n) + 2 * s.K, s.n * ln(ssr / s.n) + ln(s.n) * s.K)
                if (ic < best) {
                    best = ic
                    bp   = p
                    bq   = q
                }
            }
        }
    }
    s.p = bp
    s.q = bq
    first = nk_ifirst(bp, bq, s.r, s.mm)
    nk_iest(s, first)
    M  = nk_iall(s, s.b, H)
    // delta-method standard errors with the Bartlett HAC covariance
    L   = nk_hacL(s.n)
    s.V = s.XXi * nk_meat(s.D :* s.u, L) * s.XXi * (s.n / (s.n - s.K))
    SE  = J(H + 1, 3, .)
    G   = J(3 * (H + 1), s.K, 0)
    for (i = 2; i <= s.K; i++) {
        st = 1e-5 * max((abs(s.b[i]), 1e-3))
        b  = s.b
        b[i] = b[i] + st
        d  = vec(nk_iall(s, b, H))
        b[i] = b[i] - 2 * st
        G[., i] = (d - vec(nk_iall(s, b, H))) / (2 * st)
    }
    SE = colshape(sqrt(rowsum((G * s.V) :* G)), H + 1)'
    LO = J(H + 1, 3, .)
    HI = LO
    // recursive-design system wild bootstrap: common multipliers for both equations
    if (B > 0) {
        Out = J(B, 3 * (H + 1), .)
        t   = s
        for (i = 1; i <= B; i++) {
            if (dw == 1) w = nk_dwm(s.N, L)
            else         w = 2 * (runiform(s.N, 1) :< 0.5) :- 1
            ee = s.eta :* w
            uu = J(s.N, 1, 0)
            uu[|first \ s.N|] = s.u :* w[|first \ s.N|]
            xs = s.x
            for (j = s.mm + 1; j <= s.N; j++) {
                v = s.a[1] + ee[j]
                for (c = 1; c <= s.mm; c++) v = v + s.a[c + 1] * xs[j - c]
                xs[j] = v
            }
            t.x   = xs
            t.eta = ee
            nk_isplit(t, As, Bs)
            dys = s.dy
            ys  = s.y
            // exogenous part, then the recursion in dy (and y for the hybrid ECM)
            z0 = J(s.n, 1, s.b[1])
            for (j = 0; j <= s.q; j++) {
                z0 = z0 + s.b[s.ia[j + 1]] * nk_lag(As, first, j) + s.b[s.ib[j + 1]] * nk_lag(Bs, first, j)
            }
            if (s.kz > 0) z0 = z0 + s.D[., s.iz] * s.b[s.iz']
            if (s.hyb == 1 & s.kz > 0) {
                z0 = z0 + s.D[., s.ilev[|2 \ 1 + s.kz|]] * s.b[s.ilev[|2 \ 1 + s.kz|]']
            }
            for (j = first; j <= s.N; j++) {
                v = z0[j - first + 1] + uu[j]
                for (c = 1; c <= s.p; c++) v = v + s.b[s.iphi[c]] * dys[j - c]
                if (s.hyb == 1) v = v + s.b[s.ilev[1]] * ys[j - 1]
                dys[j] = v
                ys[j]  = ys[j - 1] + v
            }
            t.y  = ys
            t.dy = dys
            if (s.sta == 0) {
                nk_ar(xs, s.mm, s.mm + 1, a, b, ssr)
                t.eta = b
                t.sig = sqrt(ssr / (s.N - s.mm - s.mm - 1))
            }
            nk_iest(t, first)
            Out[i, .] = vec(nk_iall(t, t.b, H))'
        }
        for (c = 1; c <= 3; c++) {
            for (h = 1; h <= H + 1; h++) {
                LO[h, c] = nk_q(Out[., (c - 1) * (H + 1) + h], (1 - lev) / 2)
                HI[h, c] = nk_q(Out[., (c - 1) * (H + 1) + h], (1 + lev) / 2)
            }
        }
    }
    st_matrix("nk_M", M)
    st_matrix("nk_SE", SE)
    st_matrix("nk_LO", LO)
    st_matrix("nk_HI", HI)
    if (rows(ics) > 0) st_matrix("nk_ics", ics)
    st_matrix("nk_ab", s.a')
    st_matrix("nk_ib", s.b')
    st_matrix("nk_iV", s.V)
    d = nk_lag(s.dy, first, 0)
    d = d :- mean(d)
    st_numscalar("nk_n", s.n)
    st_numscalar("nk_p", s.p)
    st_numscalar("nk_q", s.q)
    st_numscalar("nk_m", s.mm)
    st_numscalar("nk_sig", s.sig)
    st_numscalar("nk_r2a", 1 - (quadcross(s.u, s.u) / (s.n - s.K)) / (quadcross(d, d) / (s.n - 1)))
    z = 0
    for (j = 1; j <= s.p; j++) z = z + s.b[s.iphi[j]]
    // eq. (10): cumulative effect of a one-period unit pulse
    st_matrix("nk_lr", (sum(s.b[s.ia']), sum(s.b[s.ib'])) / (1 - z))
}

// dependent wild multipliers with Bartlett autocovariance (Shao 2010)
real colvector nk_dwm(real scalar n, real scalar L)
{
    real colvector e, w
    real scalar j
    e = rnormal(n + L - 1, 1, 0, 1)
    w = J(n, 1, 0)
    for (j = 0; j < L; j++) w = w + e[|1 + j \ n + j|]
    return(w / sqrt(L))
}

// local projections on the signed innovations
void nk_do_lp(string scalar yv, string scalar xv, string scalar zv, string scalar touse,
              real scalar mfix, real scalar mmax, real scalar nl, real scalar H)
{
    real colvector y, x, a, eta, ep, en, dy, dep, b, u, g
    real matrix Z, dZ, W, V, M, SE, XXi
    real scalar N, m, ssr, first, h, j, sig, last, n, L
    y  = st_data(., yv, touse)
    x  = st_data(., xv, touse)
    N  = rows(y)
    Z  = J(N, 0, .)
    if (strtrim(zv) != "") Z = st_data(., tokens(zv), touse)
    dy = nk_diff(y)
    dZ = nk_diff(Z)
    m  = mfix
    if (m <= 0) m = nk_arsel(x, mmax, 0)
    nk_ar(x, m, m + 1, a, eta, ssr)
    sig = sqrt(ssr / (N - 2 * m - 1))
    ep = eta :* (eta :> 0)
    en = eta :* (eta :<= 0)
    first = max((nl + 2, m + 1 + nl))
    M  = J(H + 1, 3, .)
    SE = J(H + 1, 3, .)
    g  = (1 \ -1)
    for (h = 0; h <= H; h++) {
        last = N - h
        n    = last - first + 1
        W = ep[|first \ last|], en[|first \ last|], J(n, 1, 1)
        for (j = 1; j <= nl; j++) {
            W = W, dy[|first - j \ last - j|], ep[|first - j \ last - j|], en[|first - j \ last - j|]
        }
        if (cols(Z) > 0) {
            for (j = 1; j <= nl; j++) W = W, dZ[|first - j, 1 \ last - j, cols(Z)|]
        }
        if (n > cols(W) + 5) {
            dep = y[|first + h \ last + h|] - y[|first - 1 \ last - 1|]
            XXi = invsym(quadcross(W, W))
            b   = XXi * quadcross(W, dep)
            u   = dep - W * b
            L   = max((nk_hacL(n), h + 1))
            V   = XXi * nk_meat(W :* u, L) * XXi * (n / (n - cols(W)))
            M[h + 1, .]  = sig * (b[1], b[2], b[1] - b[2])
            SE[h + 1, .] = sig * (sqrt(V[1, 1]), sqrt(V[2, 2]), sqrt(g' * V[|1, 1 \ 2, 2|] * g))
        }
    }
    st_matrix("nk_M", M)
    st_matrix("nk_SE", SE)
    st_matrix("nk_ab", a')
    st_numscalar("nk_m", m)
    st_numscalar("nk_sig", sig)
    st_numscalar("nk_n", N - first + 1)
}

// ==========================================================================
//  Integration checks for the forcing variable
// ==========================================================================
// ADF regression; returns t, sum of AR coefficients, se
real rowvector nk_adf(real colvector x, real scalar L, real scalar det, real scalar first)
{
    real colvector dx, b, u, dep
    real matrix W, A
    real scalar n, j
    dx  = nk_diff(x)
    n   = rows(x) - first + 1
    dep = nk_lag(dx, first, 0)
    W   = nk_lag(x, first, 1)
    for (j = 1; j <= L; j++) W = W, nk_lag(dx, first, j)
    if (det >= 1) W = W, J(n, 1, 1)
    if (det >= 2) W = W, (1::n)
    A = invsym(quadcross(W, W))
    b = A * quadcross(W, dep)
    u = dep - W * b
    A = A * quadcross(u, u) / (n - cols(W))
    return((b[1] / sqrt(A[1, 1]), 1 + b[1], sqrt(A[1, 1]), quadcross(u, u), n, cols(W)))
}

real scalar nk_adfsel(real colvector x, real scalar Lmax, real scalar det, real scalar aic)
{
    real scalar L, best, bl, ic, pen
    real rowvector r
    best = .
    bl   = 0
    for (L = 0; L <= Lmax; L++) {
        r   = nk_adf(x, L, det, Lmax + 2)
        pen = ln(r[5])
        if (aic == 1) pen = 2
        ic  = r[5] * ln(r[4] / r[5]) + pen * r[6]
        if (ic < best) {
            best = ic
            bl   = L
        }
    }
    return(bl)
}

real scalar nk_kpss(real colvector x, real scalar det)
{
    real colvector e
    real matrix W
    real scalar n, L
    n = rows(x)
    W = J(n, 1, 1)
    if (det == 2) W = W, (1::n)
    e = x - W * (invsym(quadcross(W, W)) * quadcross(W, x))
    L = nk_hacL(n)
    return(sum(runningsum(e):^2) / (n * n) / (nk_meat(e, L) / n))
}

// Hansen (1999) grid bootstrap interval for the sum of the AR coefficients
real rowvector nk_gridci(real colvector x, real scalar L, real scalar lev,
                         real scalar reps, real scalar ng)
{
    real rowvector r, rs, g, lo, hi, t
    real colvector dx, dep, b, u, xs, dxs, e
    real matrix W
    real scalar first, i, j, n, k, s, a, d
    real colvector z
    first = L + 2
    n  = rows(x) - first + 1
    r  = nk_adf(x, L, 1, first)
    g  = J(1, ng, .)
    lo = g
    hi = g
    t  = g
    dx = nk_diff(x)
    for (i = 1; i <= ng; i++) {
        a    = r[2] + (-3 + 8 * (i - 1) / (ng - 1)) * r[3]
        g[i] = a
        // restricted fit with the sum of coefficients fixed at a
        dep = nk_lag(x, first, 0) - a * nk_lag(x, first, 1)
        W   = J(n, 1, 1)
        for (j = 1; j <= L; j++) W = W, nk_lag(dx, first, j)
        b = invsym(quadcross(W, W)) * quadcross(W, dep)
        u = dep - W * b
        z = J(reps, 1, .)
        for (k = 1; k <= reps; k++) {
            e   = nk_draw(u, 1, 1)
            xs  = x
            dxs = dx
            for (s = first; s <= rows(x); s++) {
                d = b[1] + a * xs[s - 1] + e[s - first + 1]
                for (j = 1; j <= L; j++) d = d + b[j + 1] * dxs[s - j]
                xs[s]  = d
                dxs[s] = d - xs[s - 1]
            }
            rs   = nk_adf(xs, L, 1, first)
            z[k] = (rs[2] - a) / rs[3]
        }
        t[i]  = (r[2] - a) / r[3]
        lo[i] = nk_q(z, (1 - lev) / 2)
        hi[i] = nk_q(z, (1 + lev) / 2)
    }
    // the interval holds every a with lo <= t <= hi; ends by linear interpolation
    return((r[2], nk_cross(g, t - hi), nk_cross(g, t - lo)))
}
real scalar nk_cross(real rowvector g, real rowvector d)
{
    real scalar i
    for (i = 2; i <= cols(g); i++) {
        if (d[i - 1] > 0 & d[i] <= 0) {
            return(g[i - 1] + (g[i] - g[i - 1]) * d[i - 1] / (d[i - 1] - d[i]))
        }
    }
    return(.)
}

// integration table: rows = series; columns = lag, ADF c, KPSS c, ADF ct, KPSS ct
void nk_do_unit(string scalar vars, string scalar touse, real scalar Lmax, real scalar aic,
                string scalar out)
{
    real matrix X, T
    real colvector x
    real rowvector r
    real scalar j, L
    X = st_data(., tokens(vars), touse)
    T = J(cols(X), 6, .)
    for (j = 1; j <= cols(X); j++) {
        x = X[., j]
        L = nk_adfsel(x, Lmax, 1, aic)
        r = nk_adf(x, L, 1, L + 2)
        T[j, 1] = L
        T[j, 2] = r[1]
        T[j, 3] = nk_kpss(x, 1)
        L = nk_adfsel(x, Lmax, 2, aic)
        r = nk_adf(x, L, 2, L + 2)
        T[j, 4] = L
        T[j, 5] = r[1]
        T[j, 6] = nk_kpss(x, 2)
    }
    st_matrix(out, T)
}

// the two branches: correlation, VIF, Engle-Granger t, grid-bootstrap interval of x
void nk_do_branch(real scalar Lmax, real scalar lev, real scalar reps, real scalar ng)
{
    struct nkm scalar m
    real matrix T, W
    real colvector u, p, q
    real rowvector r, g
    real scalar i, L, c
    m = nk_get()
    T = J(m.ka, 9, .)
    for (i = 1; i <= m.ka; i++) {
        p = m.XP[., i]
        q = m.XN[., i]
        W = correlation((p, -q))
        c = W[1, 2]
        T[i, 1] = c
        T[i, 2] = 1 / (1 - c * c)
        W = q, J(m.N, 1, 1)
        u = p - W * (invsym(quadcross(W, W)) * quadcross(W, p))
        L = nk_adfsel(u, Lmax, 0, 0)
        r = nk_adf(u, L, 0, L + 2)
        T[i, 3] = r[1]
        T[i, 4] = max(abs(m.XP[., i] + m.XN[., i] - (m.X[., i] :- m.X[1, i])))
        L = nk_adfsel(m.X[., i], Lmax, 1, 0)
        r = nk_adf(m.X[., i], L, 1, L + 2)
        T[i, 5] = r[2]
        T[i, 6] = L
        if (reps > 0) {
            g = nk_gridci(m.X[., i], L, lev, reps, ng)
            T[i, 7] = g[2]
            T[i, 8] = g[3]
        }
        u = nk_diff(m.X[., i])
        T[i, 9] = mean(abs(u[|2 \ m.N|])) / 2
    }
    st_matrix("nk_branch", T)
}

// ==========================================================================
//  Residual diagnostics of the fitted ECM
// ==========================================================================
real matrix nk_xeff(struct nkm scalar m, struct nkf scalar f, struct nkl scalar l)
{
    real matrix D2, R, X
    f = nk_model(m, l)
    if (m.tw == 0) X = m.D * nk_null(m.R, m.K)
    else {
        D2 = m.D
        D2[., 1] = nk_lag(l.u, m.first, 1)
        R = m.R
        if (m.lr == 1) R = R[|m.ka + 1, 1 \ rows(R), cols(R)|]
        X = D2 * nk_null(R \ nk_R2(m), m.K)
    }
    return(select(X, colsum(abs(X)) :> 1e-12))
}

real scalar nk_nr2(real colvector v, real matrix W)
{
    real colvector r, d
    r = v - W * (invsym(quadcross(W, W)) * quadcross(W, v))
    d = v :- mean(v)
    return(rows(v) * (1 - quadcross(r, r) / quadcross(d, d)))
}

void nk_do_diag(real scalar nlag)
{
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real matrix X, W, T, E
    real colvector e, e2, s, yh, w, cs, cq
    real matrix A
    real colvector b, x
    real scalar n, j, k, sk, ku, v, s1, s2, ff
    m = nk_get()
    X = nk_xeff(m, f, l)
    e = f.e
    n = f.n
    k = cols(X)
    T = J(7, 3, .)
    // Breusch-Godfrey, zeros for the pre-sample residuals
    E = J(n, nlag, 0)
    for (j = 1; j <= nlag; j++) E[|j + 1, j \ n, j|] = e[|1 \ n - j|]
    s1 = nk_nr2(e, (X, E[., 1]))
    T[1, .] = (s1, 1, chi2tail(1, s1))
    s1 = nk_nr2(e, (X, E))
    T[2, .] = (s1, nlag, chi2tail(nlag, s1))
    // ARCH LM
    e2 = e:^2
    W  = J(n - nlag, 1, 1)
    for (j = 1; j <= nlag; j++) W = W, e2[|nlag + 1 - j \ n - j|]
    s1 = nk_nr2(e2[|nlag + 1 \ n|], W)
    T[3, .] = (s1, nlag, chi2tail(nlag, s1))
    // Breusch-Pagan-Godfrey (Koenker form)
    j  = k - 1
    if (m.cs == 1) {
        W = X, J(n, 1, 1)
        j = k
    }
    else W = X
    s1 = nk_nr2(e2, W)
    T[4, .] = (s1, j, chi2tail(j, s1))
    // RESET on the fitted level of y, squares and cubes
    yh = m.dY - e + m.D[., 1]
    yh = (yh :- mean(yh)) / sqrt(variance(yh))
    W  = X, yh:^2, yh:^3
    w  = m.dY - W * (invsym(quadcross(W, W)) * quadcross(W, m.dY))
    s2 = quadcross(w, w)
    ff = ((f.ssr - s2) / 2) / (s2 / (n - k - 2))
    T[5, .] = (ff, 2, Ftail(2, n - k - 2, ff))
    // Jarque-Bera
    s  = e :- mean(e)
    v  = mean(s:^2)
    sk = mean(s:^3) / v^1.5
    ku = mean(s:^4) / (v * v)
    s1 = n * (sk * sk / 6 + (ku - 3)^2 / 24)
    T[6, .] = (s1, 2, chi2tail(2, s1))
    // CUSUM and CUSUM of squares from recursive residuals
    w = J(n - k, 1, .)
    A = invsym(quadcross(X[|1, 1 \ k + 2, k|], X[|1, 1 \ k + 2, k|]))
    w = J(0, 1, .)
    for (j = k + 3; j <= n; j++) {
        A  = invsym(quadcross(X[|1, 1 \ j - 1, k|], X[|1, 1 \ j - 1, k|]))
        b  = A * quadcross(X[|1, 1 \ j - 1, k|], m.dY[|1 \ j - 1|])
        x  = X[j, .]'
        w  = w \ (m.dY[j] - x' * b) / sqrt(1 + x' * A * x)
    }
    s1 = rows(w)
    cs = runningsum(w) / sqrt(quadcross(w, w) / s1)
    cq = runningsum(w:^2) / quadcross(w, w)
    st_matrix("nk_cusum", ((k + 3::n) :+ (m.first - 1), cs, cq))
    // largest ratio of |CUSUM| to the 5% line a*sqrt(T)*(1 + 2 t/T), a = 0.948
    v = max(abs(cs) :/ (0.948 * sqrt(s1) * (1 :+ 2 * (1::s1) / s1)))
    T[7, .] = (v, ., .)
    st_matrix("nk_diag", T)
}
end
mata:
// ==========================================================================
//  Simulation designs of the papers.  o = (rho, b+, b-, pi+, pi-, phi, omega); -99 = default
// ==========================================================================
real scalar nk_dflt(real scalar v, real scalar d)
{
    if (v == -99) return(d)
    return(v)
}

real colvector nk_ar1(real colvector e, real scalar a, real scalar c)
{
    real colvector x
    real scalar i
    x = e
    for (i = 2; i <= rows(e); i++) x[i] = c + a * x[i - 1] + e[i]
    return(x)
}

real matrix nk_dgpm(string scalar d, real scalar T, real scalar bu, real rowvector o, real rowvector tr)
{
    real colvector y, x, z, u, e, v, dx, dp, dn, xp, xn, h
    real scalar i, rho, bp, bn, pp, pn, phi, om, dy, dy1, N, del
    N   = T + bu
    phi = o[6]
    om  = o[7]
    z   = J(0, 1, .)
    tr  = (., ., .)
    if (d == "syg" | d == "cgs" | d == "cho") {
        if (d == "syg") {
            rho = nk_dflt(o[1], -0.2)
            bp  = nk_dflt(o[2], 0.5)
            bn  = nk_dflt(o[3], 1)
            pp  = nk_dflt(o[4], 0.5)
            pn  = nk_dflt(o[5], 1)
            v   = rnormal(T, 1, 0, 1)
            e   = om * v + sqrt(1 - om * om) * rnormal(T, 1, 0, 1)
            dx  = v
        }
        if (d == "cgs") {
            rho = nk_dflt(o[1], -2 / 3)
            bp  = nk_dflt(o[2], 2)
            bn  = nk_dflt(o[3], 1)
            pp  = nk_dflt(o[4], 1)
            pn  = nk_dflt(o[5], 0.5)
            e   = rnormal(T, 1, 0, 1)
            dx  = nk_ar1(rnormal(N, 1, 0, 1) * sqrt(.75), .5, 0)
            dx  = dx[|bu + 1 \ N|]
        }
        if (d == "cho") {
            rho = nk_dflt(o[1], -0.5)
            bp  = nk_dflt(o[2], 1)
            bn  = nk_dflt(o[3], 1)
            pp  = nk_dflt(o[4], 0.5)
            pn  = nk_dflt(o[5], 0.5)
            e   = rnormal(T, 1, 0, 1)
            dx  = nk_ar1(rnormal(N, 1, 0, 1), .5, .25)
            dx  = dx[|bu + 1 \ N|]
        }
        dx[1] = 0
        dp = dx :* (dx :> 0)
        dn = dx :* (dx :<= 0)
        xp = runningsum(dp)
        xn = runningsum(dn)
        x  = runningsum(dx)
        y  = J(T, 1, 0)
        dy1 = 0
        for (i = 2; i <= T; i++) {
            dy   = rho * (y[i - 1] - bp * xp[i - 1] - bn * xn[i - 1]) + phi * dy1
            dy   = dy + pp * dp[i] + pn * dn[i] + e[i]
            y[i] = y[i - 1] + dy
            dy1  = dy
        }
        tr = (bp, bn, rho)
    }
    else {
        // Golitsis and Szamosi, Section 2.4: monthly freight calibration
        del = 0.00396
        x   = nk_ar1(rnormal(N, 1, 0, 1) * .377, .926, 0)
        x   = x[|bu + 1 \ N|]
        u   = nk_ar1(rnormal(N, 1, 0, 1) * .008, .9, 0)
        u   = u[|bu + 1 \ N|]
        z   = 0 \ runningsum(del :+ .010 * rnormal(T - 1, 1, 0, 1))
        e   = .01501 * rnormal(T, 1, 0, 1)
        h   = (0::(T - 1))
        if (d == "gsa") y = 0 \ runningsum(del :+ .003 * x[|2 \ T|] + e[|2 \ T|])
        if (d == "gsb") y = 0 \ runningsum(del :+ e[|2 \ T|])
        if (d == "gsc") {
            x  = 0 \ runningsum(.377 * rnormal(T - 1, 1, 0, 1))
            y  = .02 * x + u
            tr = (.02, .02, .)
        }
        if (d == "gsd0") {
            y  = z + u
            tr = (0, 0, .)
        }
        if (d == "gsd1") {
            y  = z + .02 * x + u
            tr = (.02, .02, .)
        }
        if (d == "gse") {
            z  = 0 \ runningsum((del / 2) :+ .010 * rnormal(T - 1, 1, 0, 1))
            y  = z + (del / 2) * h + u
            tr = (0, 0, .)
        }
        if (d == "gsf") {
            y  = z + .01 * runningsum(abs(nk_diff(x))) + u
            tr = (.01, -.01, .)
        }
        if (d == "gsa" | d == "gsb" | d == "gsc") z = J(0, 1, .)
    }
    if (rows(z) == T) return((y, x, z))
    return((y, x))
}

void nk_dgp(string scalar d, real scalar T, real scalar bu, real rowvector o)
{
    real matrix A
    real rowvector tr
    A = nk_dgpm(d, T, bu, o, tr)
    st_store((1, T), "y", A[., 1])
    st_store((1, T), "x", A[., 2])
    if (cols(A) == 3) {
        (void) st_addvar("double", "z")
        st_store((1, T), "z", A[., 3])
    }
    st_matrix("nk_tr", tr)
}
end
mata:
// ==========================================================================
//  Analyses derived from the fitted model (no new estimator)
// ==========================================================================

// first horizon after which the response stays within (1-s) of its long-run value
real scalar nk_reach(real colvector m, real scalar b, real scalar s)
{
    real scalar h
    if (b >= . | b == 0) return(.)
    for (h = rows(m); h >= 1; h--) {
        if (abs(m[h] - b) > (1 - s) * abs(b)) {
            if (h == rows(m)) return(.)
            return(h)
        }
    }
    return(0)
}

// columns per decomposed variable: h+ 50%, h- 50%, difference, h+ 90%, h- 90%, difference
real rowvector nk_speed1(struct nkm scalar m, real colvector b, real colvector bl, real scalar H)
{
    real matrix M
    real rowvector r
    real scalar i, a, c, s
    M = nk_mult(m, b, H)
    r = J(1, 0, .)
    for (i = 1; i <= m.ka; i++) {
        for (s = .5; s < 1; s = s + .4) {
            a = nk_reach(M[., i], bl[i], s)
            c = nk_reach(M[., m.ka + i], bl[m.ka + i], s)
            r = r, a, c, a - c
        }
    }
    return(r)
}

void nk_do_speed(real scalar H, real scalar B, real scalar type, real scalar bl, real scalar lev)
{
    struct nkm scalar m, mb
    struct nkf scalar f, fb
    struct nkl scalar l, lb
    real matrix T, Out, Vl
    real colvector b, sh, y, br
    real rowvector r
    real scalar i, c, a
    m = nk_get()
    f = nk_model(m, l)
    if (m.tw == 1) br = l.b
    else nk_long1(m, f, br, Vl)
    b = nk_full(m, f, l)
    r = nk_speed1(m, b, br, H)
    T = r', J(cols(r), 3, .)
    if (B > 0) {
        a   = nk_block(m, bl)
        sh  = nk_shift(m, f, l)
        Out = J(B, cols(r), .)
        mb  = m
        for (i = 1; i <= B; i++) {
            y = nk_ysim(m, b, sh + nk_draw(f.e, type, a))
            nk_yfill(mb, y)
            fb = nk_model(mb, lb)
            if (fb.b[1] < -1e-4 & fb.b[1] > -2) {
                if (m.tw == 1) br = lb.b
                else nk_long1(mb, fb, br, Vl)
                Out[i, .] = nk_speed1(mb, nk_full(mb, fb, lb), br, H)
            }
        }
        for (c = 1; c <= cols(r); c++) {
            T[c, 2] = nk_q(Out[., c], (1 - lev) / 2)
            T[c, 3] = nk_q(Out[., c], (1 + lev) / 2)
            T[c, 4] = sum(Out[., c] :< .)
        }
    }
    st_matrix("nk_speed", T)
}

// y(t) - y(0) = sum of long-run contributions + change in the error-correction term
void nk_do_decomp(string scalar vars, string scalar touse)
{
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real colvector br, z, tr, fx
    real matrix Vl, C
    real scalar i, t
    m = nk_get()
    f = nk_model(m, l)
    if (m.tw == 1) br = l.b
    else nk_long1(m, f, br, Vl)
    C = J(m.N, 0, .)
    for (i = 1; i <= m.ka; i++) {
        C = C, br[i] * m.XP[., i], br[m.ka + i] * m.XN[., i]
        C = C, C[., cols(C) - 1] + C[., cols(C)]
    }
    z = J(m.N, 1, 0)
    if (m.kz > 0) z = (m.Z :- m.Z[1, .]) * br[|2 * m.ka + 1 \ 2 * m.ka + m.kz|]
    // slope of the trend inside the long-run relation
    t = 0
    if (m.tw == 1) t = l.xi
    else if (m.cs >= 4) t = -f.b[m.it] / f.b[1]
    tr = t * (0::(m.N - 1))
    // fixed regressors, relative to the first observation
    fx = J(m.N, 1, 0)
    if (m.kf > 0) {
        if (m.tw == 1) fx = m.E[|1, 1 \ m.N, m.kf|] * l.d
        else           fx = -m.E[|1, 1 \ m.N, m.kf|] * f.b[m.ie[|1 \ m.kf|]'] / f.b[1]
        fx = fx :- fx[1]
    }
    C = C, z, fx, tr
    t = m.y[1]
    z = m.y :- t
    for (i = 1; i <= m.ka; i++) z = z - C[., 3 * i]
    z = z - C[., cols(C) - 2] - C[., cols(C) - 1] - C[., cols(C)]
    C = C, z
    st_matrix("nk_dec", C[m.N, .])
    st_numscalar("nk_dyT", m.y[m.N] - m.y[1])
    if (vars != "") st_store(., tokens(vars), touse, C)
}

// long-run symmetry of variable i over all lag orders, cases 3 and 5, common sample
void nk_do_robust(real scalar P, real scalar Q, real scalar i)
{
    struct nkm scalar m
    struct nkf scalar f
    real matrix S, T, Vl
    real colvector bl
    real scalar p, q, c, first
    m = nk_get()
    m.tw  = 0
    m.vce = 2
    first = max((P, Q)) + 1
    T = J(0, 8, .)
    for (c = 3; c <= 5; c = c + 2) {
        for (p = 1; p <= P; p++) {
            for (q = 1; q <= Q; q++) {
                m.cs = c
                m.p  = p
                m.q  = q
                m.qz = q
                nk_design(m, first)
                m.hl = nk_hacL(m.n)
                S = nk_symv(m)
                S = S[i, .]
                f = nk_fit(m.D, m.dY, m.R, 0, 0)
                nk_long1(m, f, bl, Vl)
                T = T \ (c, p, q, bl[i] - bl[m.ka + i], S[1], Ftail(S[2], f.n - f.k, S[1] / S[2]),
                         Ftail(S[4], f.n - f.k, S[3] / S[4]), f.n * ln(f.ssr / f.n) + 2 * f.k)
            }
        }
    }
    st_matrix("nk_rob", T)
}

// moving window: end row, b+, se, b-, se, rho, t, W, p
void nk_do_roll(real scalar w, real scalar step, real scalar i)
{
    external real matrix NK_y, NK_X, NK_Z, NK_E
    struct nkm scalar m
    struct nkf scalar f
    struct nkl scalar l
    real matrix y, X, Z, E, T, Vl, S
    real colvector bl
    real scalar e, a, N
    y = NK_y
    X = NK_X
    Z = NK_Z
    E = NK_E
    N = rows(y)
    T = J(0, 9, .)
    for (e = w; e <= N; e = e + step) {
        a    = e - w + 1
        NK_y = y[|a \ e|]
        NK_X = X[|a, 1 \ e, cols(X)|]
        NK_Z = J(w, 0, .)
        if (cols(Z) > 0) NK_Z = Z[|a, 1 \ e, cols(Z)|]
        NK_E = J(w, 0, .)
        if (cols(E) > 0) NK_E = E[|a, 1 \ e, cols(E)|]
        m = nk_get()
        f = nk_model(m, l)
        if (m.tw == 1) {
            bl = l.b
            Vl = l.V
        }
        else nk_long1(m, f, bl, Vl)
        S = nk_symv(m)
        T = T \ (e, bl[i], sqrt(Vl[i, i]), bl[m.ka + i], sqrt(Vl[m.ka + i, m.ka + i]),
                 f.b[1], f.b[1] / sqrt(f.V[1, 1]), S[i, 1], chi2tail(S[i, 2], S[i, 1]))
    }
    NK_y = y
    NK_X = X
    NK_Z = Z
    NK_E = E
    st_matrix("nk_roll", T)
}
void nk_mmm(string scalar R, real scalar c, string scalar out)
{
    real matrix A
    A = st_matrix(R)
    st_matrix(out, (min(A[., c]), nk_q(A[., c], .5), max(A[., c])))
}
end
mata:
// ==========================================================================
//  Bootstrap covariance, threshold search, regime-dependent adjustment,
//  feedback tests, integration table
// ==========================================================================

// design columns that are reported (all of them after one step)
real rowvector nk_keep(struct nkm scalar m)
{
    real rowvector sel
    real scalar i
    if (m.tw == 0) return((1..m.K))
    sel = 1
    for (i = 2; i <= m.K; i++) {
        if (!anyof((m.ip, m.in, m.iz, m.it), i)) sel = sel, i
    }
    return(sel)
}

// recursive bootstrap of all coefficients: covariance and percentile limits
void nk_do_vceb(real scalar B, real scalar type, real scalar bl, real scalar lev)
{
    struct nkm scalar m, mb
    struct nkf scalar f, fb
    struct nkl scalar l, lb
    real matrix O, V, C, Vl
    real colvector b, br, sh, k, s
    real rowvector sel
    real scalar i, j, a, c, K1, w, q
    m   = nk_get()
    f   = nk_model(m, l)
    b   = nk_full(m, f, l)
    sh  = nk_shift(m, f, l)
    a   = nk_block(m, bl)
    sel = nk_keep(m)
    if (m.tw == 1) br = l.b
    else nk_long1(m, f, br, Vl)
    K1  = cols(sel)
    O   = J(B, K1 + rows(br), .)
    mb  = m
    for (i = 1; i <= B; i++) {
        nk_yfill(mb, nk_ysim(m, b, sh + nk_draw(f.e, type, a)))
        fb = nk_model(mb, lb)
        // no error correction: no long run (SYG 2014, footnote 17)
        if (fb.b[1] < -1e-4 & fb.b[1] > -2) {
            if (m.tw == 1) br = lb.b
            else nk_long1(mb, fb, br, Vl)
            O[i, .] = fb.b[sel']', br'
        }
    }
    k = selectindex(O[., 1] :< .)
    st_numscalar("nk_ok", rows(k))
    if (rows(k) < 20) return
    O = O[k, .]
    V = makesymmetric(variance(O))
    c = cols(O)
    C = J(c, 2, .)
    w = 0
    for (j = 1; j <= c; j++) {
        s = O[., j]
        C[j, 1] = nk_q(s, (1 - lev) / 2)
        C[j, 2] = nk_q(s, (1 + lev) / 2)
        q = (nk_q(s, .75) - nk_q(s, .25)) / 1.349
        if (j > K1 & q > 0) w = max((w, sqrt(V[j, j]) / q))
    }
    st_numscalar("nk_tail", w)
    nk_swap("nk_V", V[|1, 1 \ K1, K1|])
    nk_swap("nk_Vl", V[|K1 + 1, K1 + 1 \ c, c|])
    st_matrix("nk_ci", C[|1, 1 \ K1, 2|])
    st_matrixrowstripe("nk_ci", st_matrixcolstripe("nk_V"))
    st_matrix("nk_cil", C[|K1 + 1, 1 \ c, 2|])
    st_matrixrowstripe("nk_cil", st_matrixcolstripe("nk_Vl"))
}
// new values, same names
void nk_swap(string scalar n, real matrix V)
{
    string matrix s
    s = st_matrixcolstripe(n)
    st_matrix(n, V)
    st_matrixcolstripe(n, s)
    st_matrixrowstripe(n, s)
}

// ==========================================================================
//  Symmetry tests one variable at a time
//  columns: W and df of LR, SR sums, SR lag by lag, impact
// ==========================================================================
real matrix nk_Rvar(struct nkm scalar m, real scalar i, real scalar w)
{
    real matrix R
    real scalar j
    real colvector ix
    if (w == 1) {
        R = nk_Rlr(m)
        return(R[i, .])
    }
    if (w == 2) {
        R = nk_Radd(m)
        return(R[i, .])
    }
    if (w == 4) {
        R = nk_Rimp(m)
        return(R[i, .])
    }
    R  = nk_Rpair(m)
    ix = J(m.q, 1, .)
    for (j = 1; j <= m.q; j++) ix[j] = (j - 1) * m.ka + i
    return(R[ix, .])
}
real matrix nk_symv(struct nkm scalar m)
{
    struct nkf scalar f
    struct nkl scalar l
    real matrix S, Rl
    real scalar i, w
    S = J(m.ka, 8, .)
    f = nk_model(m, l)
    for (i = 1; i <= m.ka; i++) {
        if (m.lr != 1) {
            if (m.tw == 0) S[|i, 1 \ i, 2|] = nk_wald(nk_Rvar(m, i, 1), f.b, f.V)
            else {
                Rl = J(1, rows(l.b), 0)
                Rl[i] = 1
                Rl[m.ka + i] = -1
                S[|i, 1 \ i, 2|] = nk_wald(Rl, l.b, l.V)
            }
        }
        if (m.sr == 0) {
            for (w = 2; w <= 4; w++) S[|i, 2 * w - 1 \ i, 2 * w|] = nk_wald(nk_Rvar(m, i, w), f.b, f.V)
        }
    }
    return(S)
}

// ==========================================================================
//  Threshold of the partial sums: least squares over a grid
//  Hansen (2000) likelihood ratio; symmetry test with an unknown threshold
// ==========================================================================
void nk_setthr(struct nkm scalar m, real rowvector thr)
{
    external real matrix NK_drop
    m.thr = thr
    nk_ps(m.X, m.thr, m.XP, m.XN)
    nk_design(m, m.first)
    if (cols(NK_drop) > 0) m.R = m.R \ nk_sel(NK_drop, m.K)
}
real scalar nk_s2(struct nkm scalar m)
{
    struct nkf scalar f
    real colvector c
    if (rows(m.R) == 0) {
        c = quadcross(m.D, m.dY)
        return(quadcross(m.dY, m.dY) - c' * invsym(quadcross(m.D, m.D)) * c)
    }
    f = nk_fit(m.D, m.dY, m.R, 0, 0)
    return(f.ssr)
}
real colvector nk_grid(real colvector x, real scalar trim, real scalar G)
{
    real colvector d, g
    real scalar n
    d = sort(x[|2 \ rows(x)|] - x[|1 \ rows(x) - 1|], 1)
    n = rows(d)
    g = uniqrows(d[|ceil(trim * n) \ floor((1 - trim) * n)|])
    if (rows(g) > G) g = uniqrows(g[round(1 :+ (0::(G - 1)) * (rows(g) - 1) / (G - 1))])
    return(g)
}
// symmetric in variable i: any threshold gives the same model
real matrix nk_Rsym1(struct nkm scalar m, real scalar i)
{
    return(m.R \ nk_Rvar(m, i, 1) \ nk_Rvar(m, i, 3))
}

void nk_do_thr(real scalar trim, real scalar G, real scalar iv, real scalar B,
               real scalar type, real scalar bl, real scalar lev)
{
    struct nkm scalar m, mb
    struct nkm vector M
    struct nkf scalar f0, fb
    real rowvector thr, old, vv
    real matrix T, P, R0
    real colvector g, s, y, F, k, sb
    real scalar i, j, r, u, best, crit, smin, s0, obs, a
    m    = nk_get()
    m.tw = 0
    if (iv > 0) vv = iv
    else        vv = (1..m.ka)
    thr = m.thr
    // several variables: one at a time until nothing moves
    for (r = 1; r <= 20; r++) {
        old = thr
        for (u = 1; u <= cols(vv); u++) {
            i = vv[u]
            g = nk_grid(m.X[., i], trim, G)
            best = .
            for (j = 1; j <= rows(g); j++) {
                thr[i] = g[j]
                nk_setthr(m, thr)
                smin = nk_s2(m)
                if (smin < best) {
                    best = smin
                    a    = g[j]
                }
            }
            thr[i] = a
        }
        if (thr == old) break
    }
    crit = -2 * ln(1 - sqrt(lev))
    T = J(m.ka, 11, .)
    P = J(0, 3, .)
    for (u = 1; u <= cols(vv); u++) {
        i  = vv[u]
        g  = nk_grid(m.X[., i], trim, G)
        M  = nkm(rows(g))
        s  = J(rows(g), 1, .)
        for (j = 1; j <= rows(g); j++) {
            old    = thr
            old[i] = g[j]
            M[j]   = m
            nk_setthr(M[j], old)
            s[j] = nk_s2(M[j])
        }
        smin = min(s)
        P = P \ (J(rows(g), 1, i), g, m.n * (s :- smin) / smin)
        k = selectindex(m.n * (s :- smin) / smin :<= crit)
        y = nk_diff(m.X[., i])
        y = y[|2 \ m.N|]
        T[i, 1] = thr[i]
        T[i, 2] = g[k[1]]
        T[i, 3] = g[k[rows(k)]]
        old = thr
        old[i] = 0
        nk_setthr(m, old)
        T[i, 4] = m.n * (nk_s2(m) - smin) / smin
        T[i, 5] = mean(y)
        old[i] = mean(y)
        nk_setthr(m, old)
        T[i, 6] = m.n * (nk_s2(m) - smin) / smin
        T[i, 7] = mean(y :> thr[i])
        nk_setthr(m, thr)
        R0  = nk_Rsym1(m, i)
        f0  = nk_fit(m.D, m.dY, R0, 0, 0)
        obs = m.n * (f0.ssr - smin) / smin
        T[i, 8] = obs
        if (B > 0) {
            // the null model is simulated and the whole search is repeated
            F  = J(B, 1, .)
            a  = nk_block(m, bl)
            mb = m
            for (r = 1; r <= B; r++) {
                y  = nk_ysim(m, f0.b, nk_draw(f0.e, type, a))
                nk_yfill(mb, y)
                fb = nk_fit(mb.D, mb.dY, R0, 0, 0)
                s0 = fb.ssr
                sb = J(rows(g), 1, .)
                for (j = 1; j <= rows(g); j++) {
                    nk_yfill(M[j], y)
                    sb[j] = nk_s2(M[j])
                }
                F[r] = m.n * (s0 - min(sb)) / min(sb)
            }
            T[i, 9] = nk_pv(F, obs, 1)
            T[i, 10] = nk_q(F, .95)
        }
        T[i, 11] = rows(g)
    }
    st_matrix("nk_thr", T)
    st_matrix("nk_thrv", thr)
    st_matrix("nk_prof", P)
    st_numscalar("nk_crit", crit)
}

// ==========================================================================
//  Error correction that differs above and below the long run
// ==========================================================================
// deviation from the long run, net of the deterministic terms of the model
real colvector nk_dev(struct nkm scalar m, struct nkf scalar f, struct nkl scalar l)
{
    real colvector bl, u
    real matrix Vl, Q
    // the first-step residual already carries its own constant and trend
    if (m.tw == 1) return(l.u :- mean(l.u))
    nk_long1(m, f, bl, Vl)
    u = m.y - m.XP * bl[|1 \ m.ka|] - m.XN * bl[|m.ka + 1 \ 2 * m.ka|]
    if (m.kz > 0) u = u - m.Z * bl[|2 * m.ka + 1 \ 2 * m.ka + m.kz|]
    if (m.cs == 1) return(u)
    Q = J(m.N, 1, 1)
    if (m.cs >= 4) Q = Q, (1::m.N)
    if (m.kf > 0)  Q = Q, m.E[|1, 1 \ m.N, m.kf|]
    return(u - Q * (invsym(quadcross(Q, Q)) * quadcross(Q, u)))
}
// returns fit; columns 1 and 2: deviation above, below (or rising, falling)
struct nkf scalar nk_adj1(struct nkm scalar m, real scalar mom, real matrix D2)
{
    struct nkf scalar f
    struct nkl scalar l
    real colvector u, v, I0
    real matrix R
    real rowvector o
    real scalar j
    f = nk_model(m, l)
    u = nk_dev(m, f, l)
    v = nk_lag(u, m.first, 1)
    I0 = (v :> 0)
    if (mom == 1) I0 = (nk_lag(nk_diff(u), m.first, 1) :> 0)
    o = J(1, 0, .)
    for (j = 2; j <= m.K; j++) {
        if (!anyof((m.ip, m.in, m.iz), j) & !(m.tw == 1 & j == m.it)) o = o, j
    }
    D2 = v :* I0, v :* (1 :- I0), m.D[., o]
    R  = J(0, cols(D2), .)
    for (j = 1; j <= rows(m.R); j++) {
        if (any(m.R[j, o])) R = R \ (0, 0, m.R[j, o])
    }
    return(nk_fit(D2, m.dY, R, m.vce, m.hl))
}

void nk_do_adj(real scalar mom, real scalar B, real scalar type, real scalar bl)
{
    struct nkm scalar m, mb
    struct nkf scalar f, g, h
    struct nkl scalar l
    real matrix D2, Db, Ra
    real colvector b, sh, W, e1
    real rowvector w, w1
    real scalar i, a, p
    m  = nk_get()
    f  = nk_model(m, l)
    g  = nk_adj1(m, mom, D2)
    Ra = J(1, cols(D2), 0)
    Ra[1] = 1
    Ra[2] = -1
    w  = nk_wald(Ra, g.b, g.V)
    p  = .
    if (B > 0) {
        b  = nk_full(m, f, l)
        sh = nk_shift(m, f, l)
        a  = nk_block(m, bl)
        W  = J(B, 1, .)
        mb = m
        for (i = 1; i <= B; i++) {
            nk_yfill(mb, nk_ysim(m, b, sh + nk_draw(f.e, type, a)))
            h = nk_adj1(mb, mom, Db)
            w1 = nk_wald(Ra, h.b, h.V)
            W[i] = w1[1]
        }
        p = nk_pv(W, w[1], 1)
    }
    st_matrix("nk_adj", (g.b[1], sqrt(g.V[1, 1]), sum(D2[., 1] :!= 0) \
                         g.b[2], sqrt(g.V[2, 2]), sum(D2[., 2] :!= 0)))
    st_matrix("nk_adjt", (w[1], Ftail(1, g.n - g.k, w[1]), p, g.n - g.k))
    // partial residuals for the graph
    e1 = g.e + D2[|1, 1 \ g.n, 2|] * g.b[|1 \ 2|]
    st_matrix("nk_adjd", (rowsum(D2[|1, 1 \ g.n, 2|]), e1, D2[|1, 1 \ g.n, 2|] * g.b[|1 \ 2|], (D2[., 1] :!= 0)))
}

// ==========================================================================
//  What moves y, and does y feed back?
// ==========================================================================
real rowvector nk_wp(real matrix R, struct nkf scalar f)
{
    real rowvector w
    w = nk_wald(R, f.b, f.V)
    if (w[1] >= .) return((., ., .))
    return((w[1], w[2], Ftail(w[2], f.n - f.k, w[1] / w[2])))
}
void nk_do_caus(real scalar P)
{
    struct nkm scalar m
    struct nkf scalar f, g
    struct nkl scalar l
    real matrix A, C, W, dP, dN, dZ, V, Rl
    real colvector u, ec, dy
    real rowvector ps, ng, w
    real scalar i, j, n, first, c, L
    m = nk_get()
    f = nk_model(m, l)
    // (A) rows: rises, falls, both for each decomposed variable; then the linear ones
    A = J(0, 6, .)
    for (i = 1; i <= m.ka; i++) {
        ps = J(1, m.q, .)
        ng = ps
        for (j = 1; j <= m.q; j++) {
            ps[j] = m.idp[(j - 1) * m.ka + i]
            ng[j] = m.idn[(j - 1) * m.ka + i]
        }
        A = A \ (nk_wp(nk_sel(ps, m.K), f), nk_lrp(m, f, l, i))
        A = A \ (nk_wp(nk_sel(ng, m.K), f), nk_lrp(m, f, l, m.ka + i))
        A = A \ (nk_wp(nk_sel((ps, ng), m.K), f), nk_lrp(m, f, l, (i, m.ka + i)))
    }
    for (i = 1; i <= m.kz; i++) {
        ps = J(1, m.qz, .)
        for (j = 1; j <= m.qz; j++) ps[j] = m.idz[(j - 1) * m.kz + i]
        A = A \ (nk_wp(nk_sel(ps, m.K), f), nk_lrp(m, f, l, 2 * m.ka + i))
    }
    st_matrix("nk_ca", A)
    // (B) reduced form of each regressor
    u  = nk_dev(m, f, l)
    if (P <= 0) P = max((m.p - 1, m.q - 1, 1))
    first = P + 2
    n  = m.N - first + 1
    dy = nk_diff(m.y)
    dP = nk_diff(m.XP)
    dN = nk_diff(m.XN)
    dZ = nk_diff(m.Z)
    W  = nk_lag(u, first, 1)
    for (j = 1; j <= P; j++) W = W, nk_lag(dy, first, j)
    for (j = 1; j <= P; j++) W = W, nk_lag(dP, first, j), nk_lag(dN, first, j), nk_lag(dZ, first, j)
    W = W, J(n, 1, 1)
    if (m.cs >= 4) W = W, (1::n)
    if (m.kf > 0)  W = W, nk_lag(m.E[|1, 1 \ m.N, m.kf|], first, 0)
    c = cols(W)
    V = nk_diff(m.X)
    if (m.kz > 0) V = V, dZ
    C = J(0, 9, .)
    L = m.hl
    for (i = 1; i <= cols(V); i++) {
        g = nk_fit(W, nk_lag(V[., i], first, 0), J(0, c, .), m.vce, L)
        C = C \ (g.b[1], g.b[1] / sqrt(g.V[1, 1]), 2 * ttail(g.n - g.k, abs(g.b[1]) / sqrt(g.V[1, 1])),
                 nk_wp(nk_sel(nk_rng(2, P), c), g), nk_wp(nk_sel(nk_rng(1, P + 1), c), g))
    }
    st_matrix("nk_cb", C)
    st_numscalar("nk_P", P)
}
// long-run coefficients idx jointly zero: W, df, p
real rowvector nk_lrp(struct nkm scalar m, struct nkf scalar f, struct nkl scalar l, real rowvector idx)
{
    real rowvector w, a
    if (m.tw == 0) {
        a = m.ip, m.in, m.iz
        return(nk_wp(nk_sel(a[idx], m.K), f))
    }
    w = nk_wald(nk_sel(idx, rows(l.b)), l.b, l.V)
    return((w[1], w[2], chi2tail(w[2], w[1])))
}

// rises and falls around the threshold in use
void nk_do_regimes()
{
    struct nkm scalar m
    real matrix T
    real colvector d, p, q
    real scalar i
    m = nk_get()
    T = J(m.ka, 9, .)
    for (i = 1; i <= m.ka; i++) {
        d = nk_diff(m.X[., i])
        d = d[|2 \ m.N|]
        p = select(d, d :> m.thr[i])
        q = select(d, d :<= m.thr[i])
        T[i, 1] = m.thr[i]
        T[i, 2] = rows(p)
        T[i, 3] = rows(q)
        T[i, 4] = sum(d :== 0)
        T[i, 5] = rows(p) / rows(d)
        if (rows(p) > 0) T[i, 6] = mean(p)
        if (rows(q) > 0) T[i, 7] = mean(q)
        T[i, 8] = sum(p)
        T[i, 9] = sum(q)
    }
    st_matrix("nk_reg", T)
}

// ==========================================================================
//  Zivot-Andrews t: smallest ADF t over one break date
//  model 1 = break in the intercept, 2 = break in intercept and trend
// ==========================================================================
real rowvector nk_za(real colvector x, real scalar L, real scalar model, real scalar trim)
{
    real matrix W, Wb, A
    real colvector dx, dep, b, u, tt
    real scalar j, n, first, tb, t, best, at
    first = L + 2
    n   = rows(x) - first + 1
    dx  = nk_diff(x)
    dep = nk_lag(dx, first, 0)
    W   = nk_lag(x, first, 1)
    for (j = 1; j <= L; j++) W = W, nk_lag(dx, first, j)
    tt  = (first::rows(x))
    W   = W, J(n, 1, 1), tt
    best = .
    at   = .
    for (tb = ceil(trim * rows(x)); tb <= floor((1 - trim) * rows(x)); tb++) {
        Wb = W, (tt :> tb)
        if (model == 2) Wb = Wb, (tt :> tb) :* (tt :- tb)
        A = invsym(quadcross(Wb, Wb))
        b = A * quadcross(Wb, dep)
        u = dep - Wb * b
        t = b[1] / sqrt(A[1, 1] * quadcross(u, u) / (n - cols(Wb)))
        if (t < best) {
            best = t
            at   = tb
        }
    }
    return((best, at))
}
void nk_do_za(string scalar v, string scalar touse, real scalar Lmax, string scalar out)
{
    real colvector x
    real scalar L
    x = st_data(., v, touse)
    L = nk_adfsel(x, Lmax, 2, 0)
    st_matrix(out, (nk_za(x, L, 1, .15), nk_za(x, L, 2, .15), L))
}
end
