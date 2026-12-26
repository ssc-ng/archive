*! ardl3 1.0.0  23dec2026
*! ARDL bounds testing with three tests, for a dependent variable that is I(0) or I(1)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, https://github.com/merwanroudane
* Method: Stewart (2025), Econometrics 13(4), 39. The equation behind each block: help ardl3_methods

program define ardl3
    version 14.0
    gettoken sub rest : 0, parse(" ,")
    if ("`0'" == "" | "`sub'" == ",") {
        _a3_replay `0'
        exit
    }
    local subs bounds cases lrtest screen order power cv diagnostics multipliers simulate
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
        _a3_`hit' `rest'
        exit
    }
    _a3_est `0'
end

// -------------------------------------------------------------------- utilities
program define _a3_star, sclass
    args p
    sreturn clear
    local s ""
    if (`p' < .10) local s "*"
    if (`p' < .05) local s "**"
    if (`p' < .01) local s "***"
    sreturn local star "`s'"
end

program define _a3_line
    args name b se df lev
    local name = subinstr("`name'", "bn.", ".", .)
    if (`se' >= . | `se' == 0) {
        di as txt %16s abbrev("`name'", 16) " {c |}" as res %10.5g `b' as txt "   (omitted)"
        exit
    }
    local t = `b' / `se'
    local p = 2 * ttail(`df', abs(`t'))
    local c = invttail(`df', (1 - `lev' / 100) / 2)
    _a3_star `p'
    di as txt %16s abbrev("`name'", 16) " {c |}" as res %10.5g `b' %11.5g `se' %8.2f `t' ///
        %7.3f `p' " " as txt %-3s "`s(star)'" as res %10.5g (`b' - `c' * `se') " " %9.5g (`b' + `c' * `se')
end

program define _a3_seed
    args seed
    if ("`seed'" != "") set seed `seed'
end

program define _a3_btype, sclass
    args b
    sreturn clear
    if ("`b'" == "") local b iid
    if (!inlist("`b'", "iid", "wild", "block")) {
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

program define _a3_casename, sclass
    args c
    sreturn clear
    if (`c' == 1) sreturn local n "no intercept, no trend"
    if (`c' == 2) sreturn local n "restricted intercept, no trend"
    if (`c' == 3) sreturn local n "unrestricted intercept, no trend"
    if (`c' == 4) sreturn local n "unrestricted intercept, restricted trend"
    if (`c' == 5) sreturn local n "unrestricted intercept, unrestricted trend"
end

program define _a3_check
    if ("`e(cmd)'" != "ardl3") {
        di as err "last ardl3 estimates not found; fit a model with {bf:ardl3} first"
        exit 301
    }
end

program define _a3_clean
    foreach m in a3_b a3_V a3_bl a3_Vl a3_diag a3_cus a3_bt a3_bd a3_null a3_mu a3_ml a3_mh a3_pb {
        capture matrix drop `m'
    }
    foreach s in a3_N a3_k a3_ssr a3_r2 a3_r2a a3_ll a3_first a3_hl a3_s0 a3_s1 a3_half a3_hlo a3_hhi {
        capture scalar drop `s'
    }
end

// rebuild the estimation span and hand the data to Mata; case() overrides
program define _a3_load
    syntax, touse(name) [Case(string)]
    _a3_check
    qui tsset
    local tv "`r(timevar)'"
    qui replace `touse' = (`tv' >= e(tmin) & `tv' <= e(tmax))
    qui count if `touse'
    if (r(N) != e(N_span)) {
        di as err "the data have changed since the model was fitted"
        exit 459
    }
    if ("`case'" == "") local case = e(case)
    // factor terms as 0/1 data; "bn" stops Stata from picking a new base. The
    // variables made by fvrevar live only as long as the program that calls it
    local fv ""
    foreach v in `e(fixedvars)' {
        local w "`v'"
        if (strpos("`v'", ".")) local w = ustrregexra("`v'", "(^|#)([0-9]+)\.", "\$1\$2bn.")
        fvrevar `w'
        local fv `fv' `r(varlist)'
    }
    mata: a3_put("`e(depvar)'", "`e(indepvars)'", "`fv'", "`touse'", "`case' `e(vcenum)' `e(lags)'")
end

// fit the equation held by Mata; results in the matrices a3_b a3_V a3_bl a3_Vl
program define _a3_fit
    syntax, y(name) x(string) touse(name) arch(integer) [fx(string)]
    if (`arch' == 0) {
        mata: a3_do_fit("`y'", "`x'", "`fx'")
        exit
    }
    tempname h b V
    tempvar dy es
    mata: a3_do_fit("`y'", "`x'", "`fx'")
    local k = colsof(a3_b)
    forvalues j = 1/`k' {
        tempvar d`j'
        qui gen double `d`j'' = .
        local dv `dv' `d`j''
    }
    qui gen double `dy' = .
    mata: a3_do_write("`dy'", "`dv'", "`touse'")
    capture _estimates hold `h', restore nullok
    capture noisily qui arch `dy' `dv' if `touse' & `dy' < ., noconstant arch(1/`arch') vce(robust) nolog iterate(200)
    if (_rc) {
        di as err "the ARCH model did not converge"
        exit 430
    }
    if (!e(converged)) di as txt "note: the ARCH likelihood did not converge"
    matrix `b' = e(b)
    matrix `V' = e(V)
    local ll = e(ll)
    local kk = e(k)
    // coefficients of the variance equation
    tempname g
    local c1 = colnumb(`b', "ARCH:L1.arch")
    matrix `g' = `b'[1, `c1'..colsof(`b')]
    mata: a3_do_take("`b'", "`V'", "`y'", "`x'", "`fx'")
    capture _estimates unhold `h'
    matrix a3_arch = `g'
    scalar a3_ll = `ll'
end

// ------------------------------------------------------------------ estimation
program define _a3_est, eclass
    syntax varlist(min=2 numeric) [if] [in] [, LAGs(numlist integer min=1 >=0) ///
        MAXLags(numlist integer min=1 >=0) IC(string) SCReen ALPha(real .05) DLags(integer 4) ///
        CASE(integer 3) FIXed(varlist numeric fv) VCE(string) ARCH(integer 0) Level(cilevel) noTABle BOUnds]
    gettoken y x : varlist
    local x = strtrim("`x'")
    local K : word count `x'
    if (!inrange(`case', 1, 5)) {
        di as err "case() must be 1, 2, 3, 4 or 5"
        exit 198
    }
    if ("`ic'" == "") local ic aic
    if (!inlist("`ic'", "aic", "bic")) {
        di as err "ic() must be aic or bic"
        exit 198
    }
    if (`arch' < 0) {
        di as err "arch() must be a positive number of lags"
        exit 198
    }
    if (!inrange(`alpha', .0001, .5)) {
        di as err "alpha() must lie between .0001 and .5"
        exit 198
    }
    // variance
    gettoken vc hl : vce, parse(" ,")
    if ("`vc'" == "") local vc ols
    local hl = strtrim("`hl'")
    if ("`hl'" == "") local hl -1
    local vv = -1
    if (inlist("`vc'", "ols", "classical")) local vv = 0
    if (inlist("`vc'", "robust", "r", "white")) local vv = 1
    if (inlist("`vc'", "hac", "nw", "newey")) {
        local vv = 2
        local vc hac
        confirm integer number `hl'
    }
    if (`vv' < 0) {
        di as err "vce() must be ols, robust or hac [#]"
        exit 198
    }
    if (`arch' > 0 & "`vce'" != "") {
        di as err "arch() uses the Bollerslev-Wooldridge covariance; leave out vce()"
        exit 198
    }
    // sample: one gap-free span
    qui tsset
    if ("`r(panelvar)'" != "") {
        di as err "ardl3 is for a single time series"
        exit 459
    }
    local tv "`r(timevar)'"
    marksample touse
    if ("`fixed'" != "") {
        qui fvrevar `fixed', list
        local fbase `r(varlist)'
        local both : list varlist & fbase
        if ("`both'" != "") {
            di as err "`both' cannot be in fixed() and elsewhere in the model"
            exit 198
        }
    }
    markout `touse' `fbase'
    qui count if `touse'
    local N = r(N)
    if (`N' < 20) error 2001
    qui tsreport if `touse'
    if (r(N_gaps) > 0) {
        di as err "the sample has gaps"
        exit 459
    }
    qui summarize `tv' if `touse', meanonly
    local tmin = r(min)
    local tmax = r(max)
    local dl : char _dta[_TSdelta]
    if ("`dl'" == "") local dl 1
    // lag orders: p, then one q per regressor (the last one repeats)
    local w `lags'
    if ("`w'" == "") local w `maxlags'
    if ("`w'" == "") local w 4
    local nw : word count `w'
    if (`nw' > `K' + 1) {
        di as err "too many lag orders: give p, then at most one q per regressor"
        exit 198
    }
    local p : word 1 of `w'
    if (`p' < 1) {
        di as err "the dependent variable needs at least one lag"
        exit 198
    }
    local q ""
    local qm = 0
    forvalues k = 1/`K' {
        local a : word `=min(`k' + 1, `nw')' of `w'
        local q `q' `a'
        local qm = max(`qm', `a')
    }
    // fixed regressors: levels only, no lags; drop base levels and constants
    local fx ""
    if ("`fixed'" != "") {
        tempvar tf
        qui gen byte `tf' = `touse' & `tv' >= `tmin' + max(`p', `qm') * `dl'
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
    // factor terms as 0/1 data; "bn" stops Stata from picking a new base. The
    // variables made by fvrevar live only as long as the program that calls it
    local fv ""
    foreach v in `fx' {
        local w "`v'"
        if (strpos("`v'", ".")) local w = ustrregexra("`v'", "(^|#)([0-9]+)\.", "\$1\$2bn.")
        fvrevar `w'
        local fv `fv' `r(varlist)'
    }
    tempname IC
    local sel ""
    local scr = ("`screen'" != "")
    if ("`lags'" != "") {
        if (`scr') {
            di as err "screen chooses the lags; leave out lags()"
            exit 198
        }
    }
    else {
        local grid = `p'
        foreach a of local q {
            local grid = `grid' * (`a' + 1)
        }
        if (`grid' > 20000) {
            di as err "`grid' lag combinations; lower maxlags() or set lags()"
            exit 198
        }
        mata: a3_put("`y'", "`x'", "`fv'", "`touse'", "`case' 0 0 `p' `q'")
        mata: a3_do_select(`p', "`q'", `scr', `dlags', `alpha', "`IC'")
        capture confirm matrix `IC'
        if (_rc) error 2001
        mata: a3_do_sortsel("`IC'", `K', `scr', `=("`ic'" == "bic")')
        local p = `IC'[1, 1]
        local q ""
        local cn p
        forvalues k = 1/`K' {
            local q `q' `=`IC'[1, `k' + 1]'
            local cn `cn' q`k'
        }
        matrix colnames `IC' = `cn' AIC BIC failures autocorr nonlin normal hetero arch stability
        local sel "`ic'"
        if (`scr') local sel "screened, `ic'"
        local ncomb = rowsof(`IC')
    }
    if (`arch' > 0) local vv = 0
    mata: a3_put("`y'", "`x'", "`fv'", "`touse'", "`case' `vv' `hl' `p' `q'")
    _a3_fit, y(`y') x(`x') touse(`touse') arch(`arch') fx(`fx')
    if (a3_N - a3_k < 5) {
        di as err "too few degrees of freedom: N = " a3_N ", parameters = " a3_k
        exit 2001
    }
    if (a3_b[1, 1] >= 0) di as txt "note: the coefficient on L.`y' is not negative; there is no error correction"
    // post
    tempname b V bl Vl
    matrix `b' = a3_b
    matrix `V' = a3_V
    matrix `bl' = a3_bl
    matrix `Vl' = a3_Vl
    local nob = a3_N
    local dfr = a3_N - a3_k
    local i0 = a3_first
    tempvar es
    qui gen byte `es' = `touse' & `tv' >= `tmin' + (`i0' - 1) * `dl'
    ereturn post `b' `V', esample(`es') obs(`nob') dof(`dfr') depname("D.`y'")
    ereturn matrix b_lr = `bl'
    ereturn matrix V_lr = `Vl'
    if ("`sel'" != "") {
        ereturn matrix ic = `IC'
        ereturn scalar N_models = `ncomb'
    }
    if (`arch' > 0) {
        tempname ga
        matrix `ga' = a3_arch
        ereturn matrix b_arch = `ga'
        matrix drop a3_arch
    }
    ereturn scalar N_span = `N'
    ereturn scalar df_r = `dfr'
    ereturn scalar k_par = a3_k
    ereturn scalar K = `K'
    ereturn scalar rss = a3_ssr
    ereturn scalar r2 = a3_r2
    ereturn scalar r2_a = a3_r2a
    ereturn scalar ll = a3_ll
    local kk = a3_k
    if (`arch' > 0) local kk = `kk' + `arch' + 1
    ereturn scalar aic = (-2 * a3_ll + 2 * `kk') / a3_N
    ereturn scalar bic = (-2 * a3_ll + ln(a3_N) * `kk') / a3_N
    ereturn scalar rmse = sqrt(a3_ssr / `dfr')
    ereturn scalar p = `p'
    ereturn scalar case = `case'
    ereturn scalar arch = `arch'
    ereturn scalar tmin = `tmin'
    ereturn scalar tmax = `tmax'
    ereturn scalar alpha = `alpha'
    ereturn scalar dlags = `dlags'
    if (`vv' == 2) ereturn scalar hac_lag = a3_hl
    ereturn local lags "`p' `q'"
    ereturn local vcenum "`vv' `hl'"
    ereturn local select "`sel'"
    if (`arch' > 0) local vc "Bollerslev-Wooldridge"
    ereturn local vcetype "`vc'"
    ereturn local fixedvars "`fx'"
    ereturn local indepvars "`x'"
    ereturn local depvar "`y'"
    ereturn local predict "ardl3_p"
    ereturn local estat_cmd "ardl3_estat"
    ereturn local title "ARDL error-correction model"
    ereturn local cmdline "ardl3 `0'"
    ereturn local cmd "ardl3"
    _a3_clean
    if ("`table'" == "") _a3_replay, level(`level')
    if ("`bounds'" != "") _a3_bounds
end

program define _a3_replay
    syntax [, Level(cilevel)]
    _a3_check
    tempname b V bl Vl
    matrix `b' = e(b)
    matrix `V' = e(V)
    matrix `bl' = e(b_lr)
    matrix `Vl' = e(V_lr)
    local c = e(case)
    local sel "`e(select)'"
    if ("`sel'" == "") local sel "fixed"
    else local sel "`sel' (`=e(N_models)' models)"
    local lg = subinstr("`e(lags)'", " ", ",", .)
    _a3_casename `c'
    local cn "`s(n)'"
    di
    di as txt "`e(title)': " as res "ARDL(`lg')"
    di as txt "Case `c': `cn'"
    di as txt "Dependent variable: " as res "D.`e(depvar)'" as txt _col(56) "Observations" _col(70) "= " as res %7.0f e(N)
    di as txt "Lag selection: " as res "`sel'" as txt _col(56) "Adj. R2" _col(70) "= " as res %7.4f e(r2_a)
    local vt "`e(vcetype)'"
    if ("`vt'" == "ols") local vt "classical"
    if ("`vt'" == "hac") local vt = "Newey-West HAC, " + strofreal(e(hac_lag)) + " lags"
    di as txt "Standard errors: " as res "`vt'" as txt _col(56) "AIC" _col(70) "= " as res %7.3f e(aic)
    local er "white noise"
    if (e(arch) > 0) local er "ARCH(`=e(arch)')"
    di as txt "Errors: " as res "`er'" as txt _col(56) "BIC" _col(70) "= " as res %7.3f e(bic)
    if ("`e(fixedvars)'" != "") di as txt "Fixed: " as res "`e(fixedvars)'"
    di as txt "{hline 17}{c TT}{hline 60}"
    di as txt %16s abbrev("D.`e(depvar)'", 16) " {c |}" %10s "Coef." %11s "Std. err." %8s "t" %7s "P>|t|" _col(61) "[`level'% conf. int.]"
    di as txt "{hline 17}{c +}{hline 60}"
    local nm : colfullnames `b'
    forvalues j = 1/`=colsof(`b')' {
        local n : word `j' of `nm'
        _a3_line "`n'" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `e(df_r)' `level'
    }
    di as txt "{hline 17}{c +}{hline 60}"
    di as txt %16s "Long run" " {c |}"
    local nm : colfullnames `bl'
    forvalues j = 1/`=colsof(`bl')' {
        local n : word `j' of `nm'
        _a3_line "`n'" `=`bl'[1, `j']' `=sqrt(`Vl'[`j', `j'])' `e(df_r)' `level'
    }
    di as txt "{hline 17}{c BT}{hline 60}"
    di as txt "* p<0.10, ** p<0.05, *** p<0.01."
    di as txt "The t-ratios of the lagged levels are nonstandard: {bf:ardl3 bounds}."
    if ("`e(select)'" != "" & strpos("`e(select)'", "screened")) {
        tempname I
        matrix `I' = e(ic)
        local f = `I'[1, e(K) + 4]
        di as txt "Misspecification tests failed at `=100 * e(alpha)'%: " as res "`f'" as txt " of 6 ({bf:ardl3 screen})."
    }
end

// ------------------------------------------------------------------- predictions
program define _a3__predict
    syntax newvarname [if] [in], what(string)
    tempvar t v
    tempname b
    qui gen byte `t' = 0
    qui gen double `v' = .
    _a3_load, touse(`t')
    matrix `b' = e(b)
    mata: a3_do_predict("`v'", "`t'", "`what'", "`b'")
    marksample use, novarlist
    gen `typlist' `varlist' = `v' if `use'
end

// ------------------------------------------------------------- reading the tests
// verdict of one bounds test: 1 rejects, 0 does not, 2 between the bounds
program define _a3_verd, sclass
    args s l u side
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

// Table 1 of Stewart (2025).  f, t, x: 1 0 2; pth: p-value of F_theta
program define _a3_decide, sclass
    args f t x pth
    sreturn clear
    local c = 9
    local d "Undecided: a statistic lies between its bounds."
    if (`f' == 1 & `t' == 1) {
        if (`x' == 1) {
            local c = 1
            local d "Equilibrium: all three tests reject (rows 1 and 3 of Table 1)."
        }
        if (`x' == 0) {
            local c = 2
            local d "No equilibrium: Fx does not reject; y behaves as I(0) (row 2)."
        }
        if (`x' == 2 & `pth' < .05) {
            local c = 5
            local d "Equilibrium by F-theta; Fx itself lies between its bounds."
        }
        if (`x' == 2 & `pth' >= .05 & `pth' < .) {
            local c = 6
            local d "No equilibrium by F-theta; Fx itself lies between its bounds."
        }
    }
    if (`f' == 0 & `t' == 0) {
        local c = 4
        local d "No equilibrium: F and t do not reject; y behaves as I(1) (row 4)."
    }
    if (`f' == 1 & `t' == 0) {
        local c = 3
        local d "No equilibrium: lagged y is irrelevant (degenerate case)."
    }
    if (`f' == 0 & `t' == 1) {
        local c = 7
        local d "Conflict: t rejects but F does not; no pattern of Table 1."
    }
    sreturn local d "`d'"
    sreturn local c `c'
end

program define _a3_word, sclass
    args v
    sreturn clear
    local w "between"
    if (`v' == 1) local w "rejects"
    if (`v' == 0) local w "no"
    sreturn local w "`w'"
end

program define _a3_bounds, rclass
    syntax [, Reps(integer 20000) BOOTstrap(integer 0) BType(string) BLock(integer 0) ///
        FXNull(string) RESiduals(string) SEED(string) KEEP]
    _a3_btype `btype'
    local bt = s(code)
    local bn "`s(name)'"
    if ("`fxnull'" == "") local fxnull common
    if (!inlist("`fxnull'", "common", "own")) {
        di as err "fxnull() must be common or own"
        exit 198
    }
    if ("`residuals'" == "") local residuals restricted
    if (!inlist("`residuals'", "restricted", "unrestricted")) {
        di as err "residuals() must be restricted or unrestricted"
        exit 198
    }
    if (`reps' < 200) {
        di as err "reps() must be at least 200"
        exit 198
    }
    _a3_check
    if (`bootstrap' > 0 & e(arch) > 0) {
        di as err "the bootstrap is not available with arch(); use vce(robust) with btype(wild)"
        exit 198
    }
    tempvar t
    tempname S C B b V D
    qui gen byte `t' = 0
    _a3_load, touse(`t')
    matrix `b' = e(b)
    matrix `V' = e(V)
    mata: a3_do_three("`b'", "`V'", "`S'")
    _a3_seed `seed'
    local lg "`e(lags)'"
    gettoken p q : lg
    local K = e(K)
    local n = e(N)
    local cs = e(case)
    mata: a3_do_cv(`n', `K', `p', "`q'", `cs', `reps', "`S'", "`C'", `=("`keep'" != "")')
    local s0 = a3_s0
    local s1 = a3_s1
    if (`bootstrap' > 0) {
        mata: a3_do_boot(`bootstrap', `bt', `block', `=("`fxnull'" == "own")', `=("`residuals'" == "unrestricted")', "`S'")
        matrix `B' = a3_bt
        matrix `D' = a3_bd
    }
    local lgc = subinstr("`lg'", " ", ",", .)
    di
    di as txt "Three bounds tests for a long-run levels relation"
    _a3_casename `cs'
    di as txt "ARDL(`lgc'), case `cs': `s(n)', N = `n'"
    di as txt "Critical values simulated for this N, K = `K' and these lags, `reps' draws"
    di as txt "{hline 7}{c TT}{hline 10}{c TT}{hline 23}{c TT}{hline 23}{c TT}{hline 10}"
    di as txt _col(8) "{c |}" _col(19) "{c |}   x I(0): lower bound {c |}   x I(1): upper bound {c |}"
    di as txt %6s "test" " {c |}" %9s "stat" " {c |}" %7s "10%" %7s "5%" %7s "1%" "  {c |}" %7s "10%" %7s "5%" %7s "1%" "  {c |}" %9s "at 5%"
    di as txt "{hline 7}{c +}{hline 10}{c +}{hline 23}{c +}{hline 23}{c +}{hline 10}"
    local i = 0
    foreach s in Fxy ty Fx {
        local ++i
        local side = cond(`i' == 2, -1, 1)
        _a3_verd `=`S'[1,`i']' `=`C'[`i',2]' `=`C'[`i',6]' `side'
        local v`i' = s(v)
        _a3_word `v`i''
        di as txt %6s "`s'" " {c |}" as res %9.3f `S'[1,`i'] as txt " {c |}" as res %7.2f `C'[`i',1] %7.2f `C'[`i',2] %7.2f `C'[`i',4] ///
            as txt "  {c |}" as res %7.2f `C'[`i',5] %7.2f `C'[`i',6] %7.2f `C'[`i',8] as txt "  {c |}" as res %9s "`s(w)'"
    }
    di as txt "{hline 7}{c BT}{hline 10}{c BT}{hline 23}{c BT}{hline 23}{c BT}{hline 10}"
    di as txt "Fxy: all lagged levels; ty: lagged `e(depvar)'; Fx: lagged regressors" _continue
    if (`cs' == 2) di as txt " and intercept."
    else if (`cs' == 4) di as txt " and trend."
    else di as txt "."
    if (`s0' < .) di as txt "Fx, 5% bounds of Stewart (2025) without short-run terms: " as res %5.3f `s0' as txt " and " as res %5.3f `s1'
    local pth = `S'[1, 6]
    local psl = `S'[1, 9]
    di
    di as txt "Tests on the long-run coefficients (delta method, no bounds; read them only"
    di as txt "when Fxy and ty reject)"
    local wh "all regressors"
    if (`cs' == 2) local wh "regressors and intercept"
    if (`cs' == 4) local wh "regressors and trend"
    di as txt %34s "F-theta, `wh'" ": F(" `S'[1,5] ", " `S'[1,10] ") = " as res %9.3f `S'[1,4] as txt "   p = " as res %6.4f `pth'
    if (inlist(`cs', 2, 4)) {
        di as txt %34s "regressors alone" ": F(" `S'[1,8] ", " `S'[1,10] ") = " as res %9.3f `S'[1,7] as txt "   p = " as res %6.4f `psl'
    }
    _a3_decide `v1' `v2' `v3' `pth'
    local dc = s(c)
    local dt "`s(d)'"
    di
    di as txt "Decision at 5%: " as res "`dt'"
    if (`dc' == 2 & `psl' < .05) {
        di as txt "Note: F-theta for the regressors rejects although Fx does not; the evidence is mixed."
    }
    if (inlist(`dc', 1, 5)) {
        if (inlist(`cs', 2, 4) & `psl' >= .05) {
            local w "intercept"
            if (`cs' == 4) local w "trend"
            di as txt "Caution: the regressors alone are not significant in the long run. The result"
            di as txt "comes from the `w': `e(depvar)' looks stationary around it, with no relation to x."
        }
        else {
            di as txt "This holds for `e(depvar)' I(0) or I(1); only I(1) means cointegration. Use {bf:ardl3 order}."
        }
    }
    if (`bootstrap' > 0) {
        di
        di as txt "Bootstrap: `bn', `bootstrap' replications, `residuals' residuals; x fixed"
        di as txt "{hline 7}{c TT}{hline 10}{c TT}{hline 28}{c TT}{hline 10}"
        di as txt %6s "test" " {c |}" %9s "stat" " {c |}" %9s "10%" %9s "5%" %9s "1%" " {c |}" %9s "p"
        di as txt "{hline 7}{c +}{hline 10}{c +}{hline 28}{c +}{hline 10}"
        local i = 0
        foreach s in Fxy ty Fx {
            local ++i
            local b`i' = (`B'[`i', 4] < .05)
            di as txt %6s "`s'" " {c |}" as res %9.3f `S'[1,`i'] as txt " {c |}" as res %9.3f `B'[`i',1] %9.3f `B'[`i',2] %9.3f `B'[`i',3] ///
                as txt " {c |}" as res %9.4f `B'[`i',4]
        }
        di as txt "{hline 7}{c BT}{hline 10}{c BT}{hline 28}{c BT}{hline 10}"
        if ("`fxnull'" == "own") di as txt "Null of Fx: lagged x irrelevant, pi_y as estimated."
        else di as txt "Null of all three: no levels in the equation (y has a unit root)."
        _a3_decide `b1' `b2' `b3' .
        di as txt "Decision at 5%: " as res "`s(d)'"
        return scalar dcode_boot = real("`s(c)'")
        matrix rownames `B' = Fxy ty Fx
        matrix colnames `B' = cv10 cv5 cv1 p
        matrix colnames `D' = Fxy ty Fx
        return matrix boot = `B'
        return matrix draws = `D'
    }
    if ("`keep'" != "") {
        tempname N0
        matrix `N0' = a3_null
        matrix colnames `N0' = Fxy0 ty0 Fx0 Fxy1 ty1 Fx1
        return matrix null = `N0'
    }
    matrix rownames `C' = Fxy ty Fx
    matrix colnames `C' = L10 L5 L2_5 L1 U10 U5 U2_5 U1 p_L p_U
    return local decision "`dt'"
    return scalar dcode = `dc'
    return scalar p_slopes = `psl'
    return scalar F_slopes = `S'[1, 7]
    return scalar p_theta = `pth'
    return scalar F_theta = `S'[1, 4]
    return scalar Fx = `S'[1, 3]
    return scalar ty = `S'[1, 2]
    return scalar Fxy = `S'[1, 1]
    return matrix cv = `C'
    _a3_clean
end

// ---------------------------------------------------- tests on the long-run relation
program define _a3_lrtest, rclass
    _a3_check
    // tokens: name = value [name = value ...]
    local z : subinstr local 0 "=" " = ", all
    local x "`e(indepvars)'"
    if (e(case) == 2) local x `x' _cons
    if (e(case) == 4) local x `x' _trend
    local k : word count `x'
    tempname R r one bl Vl
    local n : word count `z'
    if (`n' == 0 | mod(`n', 3) != 0) {
        di as err "write the hypothesis as: ardl3 lrtest {it:varname} = {it:#} [{it:varname} = {it:#} ...]"
        exit 198
    }
    forvalues i = 1(3)`n' {
        local v : word `i' of `z'
        local s : word `=`i' + 1' of `z'
        local a : word `=`i' + 2' of `z'
        local j : list posof "`v'" in x
        if (`j' == 0 | "`s'" != "=") {
            di as err "`v' is not a long-run coefficient; use: `x'"
            exit 198
        }
        confirm number `a'
        matrix `one' = J(1, `k', 0)
        matrix `one'[1, `j'] = 1
        matrix `R' = nullmat(`R') \ `one'
        matrix `r' = nullmat(`r') \ (`a')
        local h "`h', `v' = `a'"
    }
    local h = substr("`h'", 3, .)
    matrix `bl' = e(b_lr)
    matrix `Vl' = e(V_lr)
    tempname W
    mata: st_matrix("`W'", a3_wald(st_matrix("`R'"), st_matrix("`bl'")', st_matrix("`Vl'"), st_matrix("`r'")))
    local F = `W'[1, 1] / `W'[1, 2]
    local d = `W'[1, 2]
    local p = Ftail(`d', e(df_r), `F')
    di
    di as txt "Long-run coefficients, H0: " as res "`h'"
    di as txt "F(`d', `e(df_r)') = " as res %9.3f `F' as txt "   p = " as res %6.4f `p'
    if (`d' == 1) di as txt "t = " as res %8.3f (`bl'[1, `j'] - `a') / sqrt(`Vl'[`j', `j'])
    di as txt "Valid only if there is an equilibrium: {bf:ardl3 bounds}."
    return scalar F = `F'
    return scalar df = `d'
    return scalar df_r = e(df_r)
    return scalar p = `p'
    return local hypothesis "`h'"
end

// ------------------------------------------- the tests and the equilibrium by case
program define _a3_cases, rclass
    syntax [, Cases(numlist integer min=1 max=5 >=1 <=5) Reps(integer 20000) SEED(string) ///
        VALue(real 1) noPROportion EXPort(string)]
    _a3_check
    if ("`cases'" == "") local cases 2 3 4
    if (`reps' < 200) {
        di as err "reps() must be at least 200"
        exit 198
    }
    if (`"`export'"' != "") {
        local low = strlower(`"`export'"')
        if (substr("`low'", -4, 4) != ".tex" & substr("`low'", -5, 5) != ".docx") {
            di as err "export() needs a file name ending in .docx or .tex"
            exit 198
        }
    }
    tempvar t
    tempname S C b V bl Vl R L one W
    qui gen byte `t' = 0
    local lg "`e(lags)'"
    gettoken p q : lg
    local K = e(K)
    local x "`e(indepvars)'"
    local ar = e(arch)
    _a3_seed `seed'
    local nc : word count `cases'
    foreach c of local cases {
        _a3_load, touse(`t') case(`c')
        _a3_fit, y(`e(depvar)') x(`x') touse(`t') arch(`ar') fx(`e(fixedvars)')
        local n = a3_N
        local df = a3_N - a3_k
        matrix `b' = a3_b
        matrix `V' = a3_V
        matrix `bl' = a3_bl
        matrix `Vl' = a3_Vl
        mata: a3_do_three("`b'", "`V'", "`S'")
        mata: a3_do_cv(`n', `K', `p', "`q'", `c', `reps', "`S'", "`C'", 0)
        forvalues i = 1/3 {
            _a3_verd `=`S'[1,`i']' `=`C'[`i',2]' `=`C'[`i',6]' `=cond(`i' == 2, -1, 1)'
            local v`i' = s(v)
        }
        _a3_decide `v1' `v2' `v3' `=`S'[1,6]'
        local d`c' = s(c)
        // stat, lower, upper, verdict for each test; F-theta, p; slopes, p; decision
        matrix `one' = `S'[1,1], `C'[1,2], `C'[1,6], `v1', `S'[1,2], `C'[2,2], `C'[2,6], `v2', ///
            `S'[1,3], `C'[3,2], `C'[3,6], `v3', `S'[1,4], `S'[1,6], `S'[1,7], `S'[1,9], `d`c''
        matrix `R' = nullmat(`R') \ `one'
        // adjustment, intercept, trend, slopes: coefficient and t; proportionality p
        matrix `one' = J(1, 7 + 2 * `K', .)
        matrix `one'[1, 1] = `b'[1, 1]
        matrix `one'[1, 2] = `b'[1, 1] / sqrt(`V'[1, 1])
        forvalues k = 1/`=colsof(`bl')' {
            local j = 6 + 2 * `k'
            if (`k' > `K' & `c' == 2) local j = 3
            if (`k' > `K' & `c' == 4) local j = 5
            matrix `one'[1, `j'] = `bl'[1, `k']
            matrix `one'[1, `j' + 1] = `bl'[1, `k'] / sqrt(`Vl'[`k', `k'])
        }
        if (`K' == 1) {
            local tt = (`bl'[1, 1] - `value') / sqrt(`Vl'[1, 1])
            matrix `one'[1, 7] = 2 * ttail(`df', abs(`tt'))
        }
        matrix `L' = nullmat(`L') \ `one'
        local rn `rn' case`c'
        local dfs `dfs' `df'
        _a3_clean
        capture matrix drop a3_arch
    }
    local lgc = subinstr("`lg'", " ", ",", .)
    di
    di as txt "Bounds tests by deterministic case, " as res "ARDL(`lgc')" as txt ", N = " as res "`n'"
    di as txt "5% critical values in braces, simulated for this sample size and these lags"
    di as txt "{hline 18}{c TT}{hline `=20 * `nc''}"
    di as txt %17s "Test" " {c |}" _continue
    foreach c of local cases {
        di as txt %20s "Case `c'" _continue
    }
    di
    di as txt "{hline 18}{c +}{hline `=20 * `nc''}"
    local l1 "Fxy"
    local l2 "ty"
    local l3 "Fx"
    forvalues i = 1/3 {
        di as txt %17s "`l`i''" " {c |}" _continue
        forvalues c = 1/`nc' {
            local s : di %9.3f `R'[`c', 4 * `i' - 3]
            local s = strtrim("`s'")
            if (`R'[`c', 4 * `i'] == 1) local s "`s'*"
            if (`R'[`c', 4 * `i'] == 2) local s "`s'?"
            di as res %20s "`s'" _continue
        }
        di
        di as txt %17s " " " {c |}" _continue
        forvalues c = 1/`nc' {
            local a : di %6.3f `R'[`c', 4 * `i' - 2]
            local u : di %6.3f `R'[`c', 4 * `i' - 1]
            local s = "{" + strtrim("`a'") + ", " + strtrim("`u'") + "}"
            // braces are SMCL characters
            local g = 20 - length("`s'")
            local a = strtrim("`a'")
            local u = strtrim("`u'")
            di as txt _dup(`g') " " "{c -(}`a', `u'{c )-}" _continue
        }
        di
    }
    foreach i in 1 2 {
        local nm "F-theta"
        if (`i' == 2) local nm "regressors alone"
        di as txt %17s "`nm'" " {c |}" _continue
        forvalues c = 1/`nc' {
            local s : di %9.3f `R'[`c', 11 + 2 * `i']
            local s = strtrim("`s'")
            local pv = `R'[`c', 12 + 2 * `i']
            if (`pv' < .05) local s "`s'*"
            local pp : di %5.3f `pv'
            local s = "`s' [" + strtrim("`pp'") + "]"
            di as res %20s "`s'" _continue
        }
        di
    }
    di as txt "{hline 18}{c +}{hline `=20 * `nc''}"
    di as txt %17s "Equilibrium" " {c |}" _continue
    forvalues c = 1/`nc' {
        local dd = `R'[`c', 17]
        local w "undecided"
        if (inlist(`dd', 1, 5)) local w "yes"
        if (inlist(`dd', 2, 3, 4, 6)) local w "no"
        if (`dd' == 5) local w "yes, by F-theta"
        if (`dd' == 6) local w "no, by F-theta"
        if (inlist(`dd', 1, 5) & `R'[`c', 16] >= .05) local w "not with x"
        local eq`c' "`w'"
        di as res %20s "`w'" _continue
    }
    di
    di as txt "{hline 18}{c BT}{hline `=20 * `nc''}"
    di as txt "* rejects at 5%; ? between the bounds; [ ] p-value of the F distribution."
    di as txt "not with x: only the intercept or trend is significant in the long run."
    di
    di as txt "Long-run relation, t-ratios in parentheses"
    di as txt "{hline 18}{c TT}{hline `=20 * `nc''}"
    local rows "1 3 5"
    local n1 "Adjustment"
    local n3 "Intercept"
    local n5 "Trend"
    forvalues k = 1/`K' {
        local j = 6 + 2 * `k'
        local rows `rows' `j'
        local n`j' : word `k' of `x'
    }
    foreach j of local rows {
        local any = 0
        forvalues c = 1/`nc' {
            if (`L'[`c', `j'] < .) local any = 1
        }
        if (!`any') continue
        di as txt %17s abbrev("`n`j''", 17) " {c |}" _continue
        forvalues c = 1/`nc' {
            local s ""
            if (`L'[`c', `j'] < .) {
                local a : di %9.4g `L'[`c', `j']
                local u : di %6.2f `L'[`c', `j' + 1]
                local s = strtrim("`a'") + " (" + strtrim("`u'") + ")"
            }
            di as res %20s "`s'" _continue
        }
        di
    }
    if (`K' == 1 & "`proportion'" == "") {
        di as txt %17s "coefficient = `value'" " {c |}" _continue
        forvalues c = 1/`nc' {
            local pp : di %5.3f `L'[`c', 7]
            di as res %20s "[`pp']" _continue
        }
        di
    }
    di as txt "{hline 18}{c BT}{hline `=20 * `nc''}"
    di as txt "The coefficients describe an equilibrium only where one is found above."
    local cn ""
    foreach s in Fxy ty Fx {
        local cn `cn' `s' `s'_L `s'_U `s'_v
    }
    matrix rownames `R' = `rn'
    matrix colnames `R' = `cn' F_theta p_theta F_slopes p_slopes decision
    local cn adj t_adj cons t_cons trend t_trend p_value
    foreach v of local x {
        local cn `cn' `v' t_`v'
    }
    matrix rownames `L' = `rn'
    capture matrix colnames `L' = `cn'
    if (`"`export'"' != "") {
        _a3_casesout, r(`R') l(`L') file(`"`export'"') cases(`cases') value(`value') k(`K') n(`n') lg(`lgc') `proportion'
    }
    return local cases "`cases'"
    return matrix tests = `R'
    return matrix longrun = `L'
end

program define _a3_casesout
    syntax, r(name) l(name) file(string) cases(string) value(real) k(integer) n(integer) lg(string) [noPROportion]
    local tex = (substr(strlower(`"`file'"'), -4, 4) == ".tex")
    local nc : word count `cases'
    local x "`e(indepvars)'"
    // cells c`row'_`column'; h = 1 marks a heading
    local T = 0
    local ++T
    local h`T' = 1
    local c`T'_0 "A. Bounds tests"
    local l1 "Fxy"
    local l2 "ty"
    local l3 "Fx"
    forvalues i = 1/3 {
        local ++T
        local h`T' = 0
        local c`T'_0 "`l`i''"
        forvalues c = 1/`nc' {
            local s = strtrim(string(`r'[`c', 4 * `i' - 3], "%9.3f"))
            if (`r'[`c', 4 * `i'] == 1) local s "`s'*"
            local c`T'_`c' "`s'"
        }
        local ++T
        local h`T' = 0
        local c`T'_0 ""
        forvalues c = 1/`nc' {
            local c`T'_`c' = "[" + strtrim(string(`r'[`c', 4 * `i' - 2], "%6.3f")) + ", " + strtrim(string(`r'[`c', 4 * `i' - 1], "%6.3f")) + "]"
        }
    }
    foreach i in 1 2 {
        local ++T
        local h`T' = 0
        local c`T'_0 "F-theta"
        if (`i' == 2) local c`T'_0 "Regressors alone"
        local U = `T' + 1
        local h`U' = 0
        local c`U'_0 "p-value"
        forvalues c = 1/`nc' {
            local s = strtrim(string(`r'[`c', 11 + 2 * `i'], "%9.3f"))
            if (`r'[`c', 12 + 2 * `i'] < .05) local s "`s'*"
            local c`T'_`c' "`s'"
            local c`U'_`c' = strtrim(string(`r'[`c', 12 + 2 * `i'], "%5.3f"))
        }
        local T = `U'
    }
    local ++T
    local h`T' = 1
    local c`T'_0 "B. Long-run relation"
    local rows 1 3 5
    local n1 "Adjustment"
    local n3 "Intercept"
    local n5 "Trend"
    forvalues i = 1/`k' {
        local j = 6 + 2 * `i'
        local rows `rows' `j'
        local n`j' : word `i' of `x'
    }
    foreach j of local rows {
        local any = 0
        forvalues c = 1/`nc' {
            if (`l'[`c', `j'] < .) local any = 1
        }
        if (!`any') continue
        local ++T
        local h`T' = 0
        local c`T'_0 "`n`j''"
        local U = `T' + 1
        local h`U' = 0
        local c`U'_0 ""
        forvalues c = 1/`nc' {
            local c`T'_`c' "-"
            local c`U'_`c' ""
            if (`l'[`c', `j'] < .) {
                local c`T'_`c' = strtrim(string(`l'[`c', `j'], "%9.4g"))
                local c`U'_`c' = "(" + strtrim(string(`l'[`c', `j' + 1], "%6.2f")) + ")"
            }
        }
        local T = `U'
    }
    if (`k' == 1 & "`proportion'" == "") {
        local ++T
        local h`T' = 0
        local c`T'_0 "Coefficient = `value', p-value"
        forvalues c = 1/`nc' {
            local c`T'_`c' = strtrim(string(`l'[`c', 7], "%5.3f"))
        }
    }
    local ti "Bounds tests and long-run relation for `e(depvar)', ARDL(`lg')"
    local no "N = `n'. Fxy: all lagged levels; ty: lagged dependent variable; Fx: lagged regressors, with the intercept in case 2 and the trend in case 4. Brackets: 5% lower and upper critical values, simulated for this sample size and these lags. F-theta: the same restrictions on the long-run coefficients. t-ratios in parentheses. * rejects at 5%."
    if (!`tex') {
        if (c(stata_version) < 15) {
            di as err "Word export needs Stata 15 or later; use a .tex file name"
            exit 198
        }
        capture putdocx clear
        putdocx begin, font("Times New Roman", 11)
        putdocx paragraph, halign(center)
        putdocx text ("`ti'"), bold
        local nr = `T' + 1
        local nk = `nc' + 1
        putdocx table T = (`nr', `nk'), border(all, nil) layout(autofitcontents) halign(center)
        forvalues c = 1/`nc' {
            local w : word `c' of `cases'
            putdocx table T(1, `=`c' + 1') = ("Case `w'"), halign(center)
        }
        forvalues i = 1/`T' {
            local a = `i' + 1
            if (`h`i'') putdocx table T(`a', 1) = ("`c`i'_0'"), italic
            else {
                putdocx table T(`a', 1) = ("`c`i'_0'")
                forvalues c = 1/`nc' {
                    putdocx table T(`a', `=`c' + 1') = ("`c`i'_`c''"), halign(center)
                }
            }
        }
        putdocx table T(1, .), border(top, single)
        putdocx table T(1, .), border(bottom, single)
        putdocx table T(`nr', .), border(bottom, single)
        putdocx paragraph
        putdocx text ("`no'"), font("Times New Roman", 9)
        qui putdocx save `"`file'"', replace
    }
    else {
        tempname fh
        qui file open `fh' using `"`file'"', write replace text
        local ti : subinstr local ti "_" "\_", all
        local no : subinstr local no "%" "\%", all
        file write `fh' "\begin{table}[htbp]\centering" _n "\caption{`ti'}" _n
        file write `fh' "\begin{tabular}{l*{`nc'}{c}}" _n "\toprule" _n
        forvalues c = 1/`nc' {
            local w : word `c' of `cases'
            file write `fh' " & Case `w'"
        }
        file write `fh' " \\" _n "\midrule" _n
        forvalues i = 1/`T' {
            local z : subinstr local c`i'_0 "_" "\_", all
            if (`h`i'') file write `fh' "\multicolumn{`=`nc' + 1'}{l}{\textit{`z'}} \\" _n
            else {
                file write `fh' "`z'"
                forvalues c = 1/`nc' {
                    file write `fh' " & {`c`i'_`c''}"
                }
                file write `fh' " \\" _n
            }
        }
        file write `fh' "\bottomrule" _n "\end{tabular}" _n "\par\smallskip\footnotesize `no'" _n "\end{table}" _n
        file close `fh'
    }
    di as txt `"saved: `file'"'
end

// ------------------------------------------------------- screening of the lag orders
program define _a3_screen, rclass
    syntax [, TOP(integer 10)]
    _a3_check
    if ("`e(select)'" == "") {
        di as err "the lags were fixed by lags(); refit without lags(), with option screen"
        exit 301
    }
    tempname I
    matrix `I' = e(ic)
    local K = e(K)
    local n = rowsof(`I')
    local scr = (`I'[1, `K' + 4] < .)
    di
    di as txt "Lag orders, best of `n' ARDL models on a common sample (`e(select)')"
    local w = max(10, 3 * (`K' + 1) + 2)
    di as txt "{hline `w'}{c TT}{hline 18}" _continue
    if (`scr') di as txt "{c TT}{hline 48}"
    else di
    di as txt %`=`w' - 1's "p,q" " {c |}" %8s "AIC" %9s "BIC" " " _continue
    if (`scr') di as txt "{c |}" %5s "fail" %7s "auto" %7s "nonl" %7s "norm" %7s "het" %7s "arch" %7s "stab"
    else di
    di as txt "{hline `w'}{c +}{hline 18}" _continue
    if (`scr') di as txt "{c +}{hline 48}"
    else di
    forvalues i = 1/`=min(`top', `n')' {
        local s = `I'[`i', 1]
        forvalues k = 1/`K' {
            local s "`s',`=`I'[`i', `k' + 1]'"
        }
        di as res %`=`w' - 1's "`s'" as txt " {c |}" as res %8.3f `I'[`i', `K' + 2] %9.3f `I'[`i', `K' + 3] " " _continue
        if (`scr') {
            di as txt "{c |}" as res %5.0f `I'[`i', `K' + 4] _continue
            forvalues j = 5/10 {
                local m " "
                if (`I'[`i', `K' + `j'] < e(alpha)) local m "*"
                di as res %6.3f `I'[`i', `K' + `j'] as txt "`m'" _continue
            }
        }
        di
    }
    di as txt "{hline `w'}{c BT}{hline 18}" _continue
    if (`scr') {
        di as txt "{c BT}{hline 48}"
        qui count
        di as txt "p-values; * fails at `=100 * e(alpha)'%. The model with the fewest failures, then the lowest"
        di as txt "criterion, is chosen. auto: Breusch-Godfrey(`=e(dlags)'); nonl: RESET; norm: Jarque-Bera;"
        di as txt "het: Breusch-Pagan-Godfrey; arch: ARCH(`=e(dlags)'); stab: OLS-based CUSUM."
    }
    else {
        di
        di as txt "Option {bf:screen} of {bf:ardl3} adds six misspecification tests to the choice."
    }
    return matrix table = `I'
end

// ------------------------------------------------------------- misspecification tests
program define _a3_diagnostics, rclass
    syntax [, LAGs(integer 4)]
    _a3_check
    if (!inrange(`lags', 1, 24)) {
        di as err "lags() must lie between 1 and 24"
        exit 198
    }
    tempvar t
    tempname D C
    qui gen byte `t' = 0
    _a3_load, touse(`t')
    mata: a3_do_diag(`lags')
    matrix `D' = a3_diag
    matrix `C' = a3_cus
    di
    di as txt "Six misspecification tests"
    di as txt "{hline 46}{c TT}{hline 31}"
    di as txt %45s "Test" " {c |}" %11s "statistic" %6s "df" %11s "p"
    di as txt "{hline 46}{c +}{hline 31}"
    local n1 "Autocorrelation, Breusch-Godfrey(`lags')"
    local n2 "Nonlinearity, RESET F"
    local n3 "Non-normality, Jarque-Bera"
    local n4 "Heteroskedasticity, Breusch-Pagan-Godfrey"
    local n5 "ARCH(`lags')"
    local n6 "Structural instability, OLS-based CUSUM"
    local f = 0
    forvalues j = 1/6 {
        _a3_star `=`D'[`j', 3]'
        if (`D'[`j', 3] < .05) local ++f
        local d : di %6.0f `D'[`j', 2]
        if (`D'[`j', 2] >= .) local d "      "
        di as txt %45s "`n`j''" " {c |}" as res %11.3f `D'[`j', 1] "`d'" %11.4f `D'[`j', 3] as txt " `s(star)'"
    }
    di as txt "{hline 46}{c BT}{hline 31}"
    di as txt "Failed at 5%: " as res `f' as txt " of 6."
    if (e(arch) > 0) di as txt "Computed from least-squares residuals, before the ARCH errors are modelled."
    matrix rownames `D' = autocorr nonlin normal hetero arch stability
    matrix colnames `D' = stat df p
    matrix colnames `C' = obs cusum cusumsq
    return scalar failures = `f'
    return matrix tests = `D'
    return matrix cusum = `C'
    _a3_clean
end

// ---------------------------------------------------------------- order of integration
program define _a3_order, rclass
    syntax [varlist(default=none numeric ts)] [if] [in] [, MAXLags(integer -1) TRend]
    marksample touse, novarlist
    if ("`varlist'" == "") {
        _a3_check
        local varlist `e(depvar)' `e(indepvars)'
        qui tsset
        qui replace `touse' = 0 if `r(timevar)' < e(tmin) | `r(timevar)' > e(tmax)
    }
    markout `touse' `varlist'
    qui tsset
    if ("`r(panelvar)'" != "") {
        di as err "ardl3 is for a single time series"
        exit 459
    }
    qui tsreport if `touse'
    if (r(N_gaps) > 0) {
        di as err "the sample has gaps"
        exit 459
    }
    qui count if `touse'
    local N = r(N)
    if (`maxlags' < 0) local maxlags = min(floor(12 * (`N' / 100)^.25), floor(`N' / 5))
    if (`N' < 20 + 2 * `maxlags') error 2001
    local det = 1 + ("`trend'" != "")
    local tr ""
    local ck = .463
    local ca "-2.86"
    local dn "constant"
    if (`det' == 2) {
        local tr trend
        local ck = .146
        local ca "-3.41"
        local dn "constant and trend"
    }
    tempname R U r
    local i = 0
    di
    di as txt "Order of integration, `N' observations, `dn'"
    di as txt "{hline 16}{c TT}{hline 30}{c TT}{hline 32}"
    di as txt %15s " " " {c |}" %29s "levels: I(1) against I(0)" " {c |}" %31s "differences: I(2) against I(1)"
    di as txt %15s "Variable" " {c |}" %7s "ADF" %7s "PP" %8s "DF-GLS" %7s "KPSS" " {c |}" %7s "ADF" %7s "PP" %8s "DF-GLS" %7s "KPSS" 
    di as txt "{hline 16}{c +}{hline 30}{c +}{hline 32}"
    foreach v of local varlist {
        local ++i
        tempvar d td
        qui gen double `d' = D.`v' if `touse'
        qui gen byte `td' = `touse' & `d' < .
        local nr = 0
        foreach s in 0 1 {
            local x `v'
            local tt `touse'
            if (`s') {
                local x `d'
                local tt `td'
            }
            if (strpos("`x'", ".")) {
                tempvar xx
                qui gen double `xx' = `x' if `tt'
                local x `xx'
            }
            mata: a3_do_order("`x'", "`tt'", `maxlags', `det', "`U'")
            qui pperron `x' if `tt', `tr'
            matrix `r' = `U'[1,1], r(Zt), `U'[1,2], `U'[1,3], `U'[1,4], `U'[1,5], `U'[1,6]
            matrix `R' = nullmat(`R') \ `r'
            if (!`s') di as txt %15s abbrev("`v'", 15) " {c |}" _continue
            local rej = 0
            forvalues j = 1/4 {
                local m " "
                if (`j' <= 2 & `r'[1, `j'] < `ca') local m "*"
                if (`j' == 3 & `r'[1, 3] < `r'[1, 7]) local m "*"
                if (`j' == 4 & `r'[1, 4] > `ck') local m "*"
                if (`j' <= 3) local rej = `rej' + ("`m'" == "*")
                else local rej = `rej' + ("`m'" == " ")
                local w = cond(`j' == 3, 7, 6)
                di as res %`w'.2f `r'[1, `j'] as txt "`m'" _continue
            }
            di as txt cond(`s', "", " {c |}") _continue
            local rj`s' = `rej'
        }
        di
        // number of tests in favor of I(0) in levels and of I(1) or below in differences
        local o`i' "I(0) by `rj0' of 4 tests"
        if (`rj1' <= 1) {
            local o`i' "I(2)? stationary differences by `rj1' of 4 tests"
            local two `two' `v'
        }
        local v`i' "`v'"
        local rn `rn' `v' D.`v'
        local vt `vt' `rj0'
        drop `td' `d'
    }
    di as txt "{hline 16}{c BT}{hline 30}{c BT}{hline 32}"
    di as txt "* rejects at 5%. ADF, PP, DF-GLS: null of the higher order; KPSS: null of the"
    di as txt "lower order. Lags of ADF and DF-GLS by the modified AIC, up to `maxlags'; Bartlett"
    di as txt "window of KPSS: 4(T/100)^(2/9)."
    di
    forvalues j = 1/`i' {
        di as txt %15s abbrev("`v`j''", 15) ": " as res "`o`j''"
    }
    di as txt "The three bounds tests do not need this answer, only that no variable is I(2);"
    di as txt "it tells whether an equilibrium is a cointegrating relation (y I(1)) or not."
    if ("`two'" != "") di as err "`two': possibly I(2); the bounds tests do not apply"
    capture matrix rownames `R' = `rn'
    matrix colnames `R' = ADF PP DFGLS KPSS lag_ADF lag_GLS cv_GLS
    return local votes "`vt'"
    return local vars "`varlist'"
    return matrix tests = `R'
end

// ------------------------------------------------------------------- critical values
program define _a3_cv, rclass
    syntax , K(integer) Obs(integer) [CASE(integer 3) LAGs(numlist integer min=2 >=0) Reps(integer 20000) ///
        SEED(string) PUBlished]
    if (!inrange(`case', 1, 5)) {
        di as err "case() must be 1, 2, 3, 4 or 5"
        exit 198
    }
    if (!inrange(`k', 1, 30)) {
        di as err "k() must lie between 1 and 30"
        exit 198
    }
    tempname C P
    if ("`published'" != "") {
        if (!inlist(`case', 2, 4) | `k' > 12) {
            di as err "the article gives Fx values for case(2) and case(4) with k() up to 12"
            exit 198
        }
        mata: a3_do_pub(`case', `k', "`P'")
        di
        di as txt "Stewart (2025), Fx test at 5%, case `case', K = `k'"
        di as txt "{hline 10}{c TT}{hline 24}"
        di as txt %9s "T" " {c |}" %12s "lower" %12s "upper"
        di as txt "{hline 10}{c +}{hline 24}"
        forvalues i = 1/12 {
            di as res %9.0f `P'[`i', 1] as txt " {c |}" as res %12.3f `P'[`i', 2] %12.3f `P'[`i', 3]
        }
        di as txt "{hline 10}{c BT}{hline 24}"
        matrix colnames `P' = T lower upper
        return matrix published = `P'
        exit
    }
    if (`reps' < 200) {
        di as err "reps() must be at least 200"
        exit 198
    }
    if (`obs' < `k' + 10) error 2001
    local p = 1
    forvalues j = 1/`k' {
        local q `q' -1
    }
    local what "no short-run terms, eq. (12) of Stewart (2025)"
    if ("`lags'" != "") {
        local nw : word count `lags'
        if (`nw' > `k' + 1) {
            di as err "too many lag orders"
            exit 198
        }
        local p : word 1 of `lags'
        if (`p' < 1) {
            di as err "the dependent variable needs at least one lag"
            exit 198
        }
        local q ""
        forvalues j = 1/`k' {
            local a : word `=min(`j' + 1, `nw')' of `lags'
            local q `q' `a'
        }
        local s = subinstr("`p' `q'", " ", ",", .)
        local what "ARDL(`s')"
    }
    _a3_seed `seed'
    mata: a3_do_cv(`obs', `k', `p', "`q'", `case', `reps', "", "`C'", 0)
    local s0 = a3_s0
    local s1 = a3_s1
    _a3_casename `case'
    di
    di as txt "Critical values, case `case': `s(n)'"
    di as txt "K = `k', T = `obs', `what', `reps' draws"
    di as txt "{hline 7}{c TT}{hline 33}{c TT}{hline 33}"
    di as txt _col(8) "{c |}" %32s "lower bound, x I(0)" " {c |}" %32s "upper bound, x I(1)"
    di as txt %6s "test" " {c |}" %8s "10%" %8s "5%" %8s "2.5%" %8s "1%" " {c |}" %8s "10%" %8s "5%" %8s "2.5%" %8s "1%"
    di as txt "{hline 7}{c +}{hline 33}{c +}{hline 33}"
    local i = 0
    foreach s in Fxy ty Fx {
        local ++i
        di as txt %6s "`s'" " {c |}" as res %8.3f `C'[`i',1] %8.3f `C'[`i',2] %8.3f `C'[`i',3] %8.3f `C'[`i',4] as txt " {c |}" ///
            as res %8.3f `C'[`i',5] %8.3f `C'[`i',6] %8.3f `C'[`i',7] %8.3f `C'[`i',8]
    }
    di as txt "{hline 7}{c BT}{hline 33}{c BT}{hline 33}"
    if (`s0' < .) di as txt "Stewart (2025), Fx at 5%: " as res %5.3f `s0' as txt " and " as res %5.3f `s1'
    matrix `C' = `C'[1..3, 1..8]
    matrix rownames `C' = Fxy ty Fx
    matrix colnames `C' = L10 L5 L2_5 L1 U10 U5 U2_5 U1
    return matrix cv = `C'
    _a3_clean
end

// ------------------------------------------------------------------------- power
program define _a3_power, rclass
    syntax [, Obs(numlist integer min=1 >=20 sort) ADJustment(numlist <0 >-2) Reps(integer 1000) CVReps(integer 5000) ///
        NOEQuilibrium XProcess(string) DESign(integer -1) CASE(integer 2) K(integer 1) PUBlished SEED(string)]
    if (`reps' < 50 | `cvreps' < 200) {
        di as err "reps() must be at least 50 and cvreps() at least 200"
        exit 198
    }
    if ("`xprocess'" == "") local xprocess auto
    local mode = -1
    if ("`xprocess'" == "levels") local mode = 0
    if ("`xprocess'" == "differences") local mode = 1
    if ("`xprocess'" == "auto") local mode = 2
    if (`mode' < 0) {
        di as err "xprocess() must be auto, levels or differences"
        exit 198
    }
    _a3_seed `seed'
    tempname O
    if (`design' < 0) {
        _a3_check
        if (e(p) < 1) exit 198
        if ("`obs'" == "") {
            local n = e(N)
            local obs `n' `=2 * `n'' `=4 * `n''
        }
        tempvar t
        qui gen byte `t' = 0
        _a3_load, touse(`t')
        matrix a3_pb = e(b)
        if (a3_pb[1, 1] >= 0) {
            di as err "the estimated adjustment is not negative"
            exit 498
        }
        local case = e(case)
        local ti "Rejection rates in data simulated from the fitted model, case `case'"
        if ("`noequilibrium'" != "") local ti "Rejection rates with y I(0) and no relation to x, case `case'"
    }
    else {
        if (!inrange(`design', 0, 12)) {
            di as err "design() must lie between 0 and 12"
            exit 198
        }
        if (!inrange(`case', 1, 5)) {
            di as err "case() must be 1, 2, 3, 4 or 5"
            exit 198
        }
        if ("`noequilibrium'`adjustment'" != "") {
            di as err "design() cannot be combined with noequilibrium or adjustment()"
            exit 198
        }
        if (`design' > 0 & `k' != 1) {
            di as err "designs 1 to 12 have one regressor"
            exit 198
        }
        if ("`obs'" == "") local obs 50 100 200
        local ti "Rejection rates, design `design' of Stewart (2025), case `case'"
        if (`design' == 0) local ti "Rejection rates, independent I(0) variables, K = `k', case `case'"
    }
    mata: a3_do_power("`obs'", "`adjustment'", `reps', `cvreps', `=("`noequilibrium'" != "")', `mode', `design', `k', `case', `=("`published'" != "")', "`O'")
    di
    di as txt "`ti'"
    di as txt "`reps' samples, tests at 5%, critical values from `cvreps' draws"
    di as txt "{hline 6}{c TT}{hline 8}{c TT}{hline 33}{c TT}{hline 9}{c TT}{hline 18}"
    di as txt %5s "T" " {c |}" %7s "pi_y" " {c |}" %8s "Fxy" %8s "ty" %8s "Fx low" %8s "Fx up" " {c |}" %8s "3 tests" " {c |}" %8s "F-theta" %9s "with F,t"
    di as txt "{hline 6}{c +}{hline 8}{c +}{hline 33}{c +}{hline 9}{c +}{hline 18}"
    forvalues i = 1/`=rowsof(`O')' {
        di as res %5.0f `O'[`i',1] as txt " {c |}" as res %7.3f `O'[`i',2] as txt " {c |}" as res %8.3f `O'[`i',3] %8.3f `O'[`i',4] ///
            %8.3f `O'[`i',5] %8.3f `O'[`i',6] as txt " {c |}" as res %8.3f `O'[`i',7] as txt " {c |}" as res %8.3f `O'[`i',8] %9.3f `O'[`i',9]
    }
    di as txt "{hline 6}{c BT}{hline 8}{c BT}{hline 33}{c BT}{hline 9}{c BT}{hline 18}"
    di as txt "Fxy, ty, 3 tests: upper bounds. Fx low, Fx up: lower and upper bound."
    di as txt "with F,t: F-theta rejects and so do Fxy and ty."
    matrix colnames `O' = T adj Fxy ty Fx_L Fx_U three F_theta Ft_theta
    return matrix rates = `O'
    _a3_clean
end

// ------------------------------------------------------------------- multipliers
program define _a3_multipliers, rclass
    syntax [, Horizon(integer 24) DRAws(integer 1000) Level(cilevel) SEED(string) noTABle]
    _a3_check
    if (!inrange(`horizon', 1, 400)) {
        di as err "horizon() must lie between 1 and 400"
        exit 198
    }
    if (`draws' != 0 & `draws' < 50) {
        di as err "draws() must be 0 or at least 50"
        exit 198
    }
    tempvar t
    tempname b V M L U
    qui gen byte `t' = 0
    _a3_load, touse(`t')
    matrix `b' = e(b)
    matrix `V' = e(V)
    _a3_seed `seed'
    mata: a3_do_mult(`horizon', `draws', `level' / 100, "`b'", "`V'")
    matrix `M' = a3_mu
    matrix `L' = a3_ml
    matrix `U' = a3_mh
    local hv = a3_half
    local x "`e(indepvars)'"
    if ("`table'" == "") {
        di
        di as txt "Cumulative response of `e(depvar)' to a permanent unit change"
        local k = 0
        foreach v of local x {
            local ++k
            di
            di as txt "{hline 9}{c TT}{hline 42}"
            di as txt %8s "horizon" " {c |}" %12s abbrev("`v'", 12) %28s "[`level'% interval]"
            di as txt "{hline 9}{c +}{hline 42}"
            foreach h of numlist 0/`horizon' {
                if (`h' > 4 & mod(`h', 4) & `h' != `horizon') continue
                di as txt %8.0f `h' " {c |}" as res %12.4f `M'[`h' + 1, `k'] _continue
                if (`draws' > 0) di as res %14.4f `L'[`h' + 1, `k'] %12.4f `U'[`h' + 1, `k']
                else di
            }
            di as txt "{hline 9}{c +}{hline 42}"
            local j : list posof "`v'" in x
            tempname bl
            matrix `bl' = e(b_lr)
            di as txt %8s "long run" " {c |}" as res %12.4f `bl'[1, `j']
            di as txt "{hline 9}{c BT}{hline 42}"
        }
        di as txt "Half-life of a deviation from the long run: " as res %6.2f `hv' as txt " periods" _continue
        if (`draws' > 0) di as txt "  [" as res strtrim(string(a3_hlo, "%8.2f")) as txt ", " as res strtrim(string(a3_hhi, "%8.2f")) as txt "]"
        else di
        if (`draws' > 0) di as txt "Intervals: `draws' draws from the estimated distribution of the coefficients."
    }
    foreach m in M L U {
        matrix colnames ``m'' = `x'
    }
    return scalar halflife = `hv'
    if (`draws' > 0) {
        return scalar hl_lower = a3_hlo
        return scalar hl_upper = a3_hhi
        return matrix lower = `L'
        return matrix upper = `U'
    }
    return matrix m = `M'
    _a3_clean
end

// ------------------------------------------------------------- data of the designs
program define _a3_simulate, rclass
    syntax , DESign(integer) Obs(integer) [K(integer 1) CASE(integer 2) SEED(string) CLEAR]
    if (!inrange(`design', 0, 12)) {
        di as err "design() must lie between 0 and 12"
        exit 198
    }
    if (`design' > 0 & `k' != 1) {
        di as err "designs 1 to 12 have one regressor"
        exit 198
    }
    if (!inlist(`case', 2, 4)) {
        di as err "case() must be 2 (no trend) or 4 (trend)"
        exit 198
    }
    if (`obs' < 20 | `k' < 1) error 2001
    if ("`clear'" == "" & (_N > 0 | c(k) > 0)) {
        di as err "data in memory would be lost; specify {bf:clear}"
        exit 4
    }
    _a3_seed `seed'
    drop _all
    qui set obs `obs'
    qui gen t = _n
    qui gen double y = .
    local vs y
    if (`k' == 1) {
        qui gen double x = .
        local vs y x
    }
    else {
        forvalues j = 1/`k' {
            qui gen double x`j' = .
            local vs `vs' x`j'
        }
    }
    mata: a3_do_simulate(`design', `obs', `k', `case', "`vs'")
    qui tsset t
    if (`design' == 0) di as txt "`obs' observations, independent I(0) variables, no equilibrium"
    else {
        local r : word `=mod(`design' - 1, 3) + 1' of -.10 -.25 -.50
        di as txt "design `design': `obs' observations, y and x I(0), adjustment `r', long-run coefficient 1"
        return scalar adj = `r'
        return scalar theta = 1
    }
    return scalar design = `design'
end

// ==========================================================================
//  Mata engine.  Equation (2) of Stewart (2025):
//  Dy = c0 + c1 t + pi_y y(-1) + pi_x x(-1) + sum psi Dy(-i) + sum omega Dx(-i) + u
// ==========================================================================
mata:
struct a3m {
    real colvector y, dY, ty
    real matrix    X, E, D
    real rowvector q, ix, ir, iphi, io, iom, ie, start
    real scalar    N, K, p, kf, cs, vce, hl, first, n, k, ic, it
}
struct a3f {
    real colvector b, e
    real matrix    V, A
    real scalar    n, k, ssr
}

real rowvector a3_rng(real scalar a, real scalar len)
{
    if (len <= 0) return(J(1, 0, .))
    return(a..(a + len - 1))
}

real matrix a3_diff(real matrix A)
{
    real matrix B
    B = J(rows(A), cols(A), .)
    if (rows(A) > 1) B[|2, 1 \ rows(A), cols(A)|] = A[|2, 1 \ rows(A), cols(A)|] - A[|1, 1 \ rows(A) - 1, cols(A)|]
    return(B)
}

// rows first..N of A lagged j periods
real matrix a3_lag(real matrix A, real scalar first, real scalar j)
{
    return(A[|first - j, 1 \ rows(A) - j, cols(A)|])
}

real scalar a3_hacL(real scalar n)
{
    return(ceil(4 * (n / 100)^(2 / 9)))
}

// first usable row for given lags
real scalar a3_f0(real scalar p, real rowvector q)
{
    real scalar a
    a = max((p, 1))
    if (cols(q) > 0) a = max((a, max(q)))
    return(a + 1)
}

// columns: L.y | levels of x | lagged Dy | Dx blocks | exogenous | constant | trend
void a3_design(struct a3m scalar m, real scalar first)
{
    real matrix D, dX
    real colvector dy
    real scalar j, k, c
    m.first = first
    m.n  = m.N - first + 1
    dy   = a3_diff(m.y)
    dX   = a3_diff(m.X)
    m.dY = a3_lag(dy, first, 0)
    D    = a3_lag(m.y, first, 1)
    // q = 0: the level enters contemporaneously and there is no difference
    for (k = 1; k <= m.K; k++) D = D, a3_lag(m.X[., k], first, m.q[k] != 0)
    m.ix   = a3_rng(2, m.K)
    c      = m.K + 1
    m.iphi = a3_rng(c + 1, m.p - 1)
    for (j = 1; j < m.p; j++) D = D, a3_lag(dy, first, j)
    c      = c + max((0, m.p - 1))
    m.start = J(1, m.K, 0)
    m.iom  = J(1, 0, .)
    for (k = 1; k <= m.K; k++) {
        m.start[k] = c + 1
        for (j = 0; j < m.q[k]; j++) {
            D = D, a3_lag(dX[., k], first, j)
            c = c + 1
            m.iom = m.iom, c
        }
    }
    m.ie = a3_rng(c + 1, m.kf)
    if (m.kf > 0) D = D, a3_lag(m.E, first, 0)
    c    = c + m.kf
    m.ic = 0
    m.it = 0
    if (m.cs >= 2) {
        D = D, J(m.n, 1, 1)
        c = c + 1
        m.ic = c
    }
    if (m.cs >= 4) {
        D = D, (1::m.n)
        c = c + 1
        m.it = c
    }
    // restrictions of the third test, eq. (5)
    m.ir = m.ix
    if (m.cs == 2) m.ir = m.ix, m.ic
    if (m.cs == 4) m.ir = m.ix, m.it
    m.D = D
    m.k = c
}

// refill the columns that depend on y
void a3_yfill(struct a3m scalar m, real colvector y)
{
    real colvector dy
    real scalar j
    m.y  = y
    dy   = a3_diff(y)
    m.dY = a3_lag(dy, m.first, 0)
    m.D[., 1] = a3_lag(y, m.first, 1)
    for (j = 1; j < m.p; j++) m.D[., m.iphi[j]] = a3_lag(dy, m.first, j)
}

real matrix a3_meat(real matrix S, real scalar L)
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

// OLS; vce 0 = classical, 1 = White, 2 = Bartlett HAC
struct a3f scalar a3_fit(real matrix D, real colvector dY, real scalar vce, real scalar hl)
{
    struct a3f scalar f
    real scalar L
    f.n = rows(D)
    f.A = invsym(quadcross(D, D))
    f.b = f.A * quadcross(D, dY)
    f.e = dY - D * f.b
    f.ssr = quadcross(f.e, f.e)
    f.k = sum(diagonal(f.A) :!= 0)
    if (vce == 0) f.V = f.A * f.ssr / (f.n - f.k)
    else {
        L = 0
        if (vce == 2) L = hl
        f.V = f.A * a3_meat(D :* f.e, L) * f.A * (f.n / (f.n - f.k))
        f.V = (f.V + f.V') / 2
    }
    return(f)
}

// Wald statistic of R b = r; returns (W, df)
real rowvector a3_wald(real matrix R, real colvector b, real matrix V, | real colvector r)
{
    real matrix A
    real colvector d
    real scalar g
    d = R * b
    if (args() == 4) d = d - r
    A = invsym(makesymmetric(R * V * R'))
    g = sum(diagonal(A) :!= 0)
    if (g == 0) return((., .))
    return((d' * A * d, g))
}

real matrix a3_sel(real rowvector ix, real scalar K)
{
    real matrix R
    real scalar j
    R = J(cols(ix), K, 0)
    for (j = 1; j <= cols(ix); j++) R[j, ix[j]] = 1
    return(R)
}

// the three statistics: F (all levels), t (lagged y), Fx (lagged regressors)
real rowvector a3_three(struct a3m scalar m, real colvector b, real matrix V)
{
    real rowvector w1, w2
    w1 = a3_wald(a3_sel((1, m.ir), m.k), b, V)
    w2 = a3_wald(a3_sel(m.ir, m.k), b, V)
    return((w1[1] / w1[2], b[1] / sqrt(V[1, 1]), w2[1] / w2[2]))
}

// long-run coefficients and delta-method covariance, eq. (3)
void a3_long(struct a3m scalar m, real colvector b, real matrix V, real colvector bl, real matrix Vl)
{
    real matrix G
    real scalar j, r
    r  = cols(m.ir)
    bl = -b[m.ir'] / b[1]
    G  = J(r, rows(b), 0)
    for (j = 1; j <= r; j++) {
        G[j, m.ir[j]] = -1 / b[1]
        G[j, 1]       = b[m.ir[j]] / b[1]^2
    }
    Vl = G * V * G'
    Vl = (Vl + Vl') / 2
}

// residual draws: 1 i.i.d., 2 Rademacher, 3 moving block
real colvector a3_draw(real colvector e, real scalar type, real scalar bl)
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

// y generated from the equation, given the observed x and the first rows of y
real colvector a3_ysim(struct a3m scalar m, real colvector b, real colvector e)
{
    real colvector y, c, ph, dy
    real scalar i, t, j, d, r
    y  = m.y
    c  = m.D[|1, 2 \ m.n, m.k|] * b[|2 \ m.k|]
    if (m.p > 1) {
        ph = b[m.iphi']
        c  = c - m.D[., m.iphi] * ph
    }
    c  = c + e
    r  = b[1]
    dy = a3_diff(m.y)
    for (i = 1; i <= m.n; i++) {
        t = m.first + i - 1
        d = c[i] + r * y[t - 1]
        for (j = 1; j < m.p; j++) d = d + ph[j] * dy[t - j]
        dy[t] = d
        y[t]  = y[t - 1] + d
    }
    return(y)
}

real scalar a3_q(real colvector x, real scalar p)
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

real scalar a3_pv(real colvector x, real scalar s, real scalar side)
{
    real colvector z
    if (s >= .) return(.)
    z = select(x, x :< .)
    if (rows(z) == 0) return(.)
    if (side == 1) return(mean(z :>= s))
    return(mean(z :<= s))
}

// ------------------------------------------------------------ data in and out
void a3_put(string scalar y, string scalar X, string scalar E, string scalar touse, string scalar opts)
{
    external struct a3m scalar a3_M
    real rowvector o
    struct a3m scalar m
    o     = strtoreal(tokens(opts))
    // case vce hl p q1..qK
    m.y   = st_data(., y, touse)
    m.X   = st_data(., tokens(X), touse)
    m.N   = rows(m.y)
    m.K   = cols(m.X)
    m.kf  = 0
    m.E   = J(m.N, 0, .)
    if (cols(tokens(E)) > 0) {
        m.E  = st_data(., tokens(E), touse)
        m.kf = cols(m.E)
    }
    m.cs  = o[1]
    m.vce = o[2]
    m.hl  = o[3]
    m.p   = o[4]
    m.q   = o[|5 \ 4 + m.K|]
    a3_M  = m
}

struct a3m scalar a3_get()
{
    external struct a3m scalar a3_M
    struct a3m scalar m
    m = a3_M
    a3_design(m, a3_f0(m.p, m.q))
    if (m.vce == 2 & m.hl < 0) m.hl = a3_hacL(m.n)
    return(m)
}

string scalar a3_op(string scalar o, real scalar j)
{
    if (j == 0) return("")
    if (j == 1) return(o)
    return(o + strofreal(j))
}

string rowvector a3_names(struct a3m scalar m, string scalar y, string rowvector x, string rowvector e)
{
    string rowvector s
    string scalar pre
    real scalar j, k
    s = "L." + y
    for (k = 1; k <= m.K; k++) {
        pre = ""
        if (m.q[k] > 0) pre = "L."
        s = s, (pre + x[k])
    }
    for (j = 1; j < m.p; j++) s = s, (a3_op("L", j) + "D." + y)
    for (k = 1; k <= m.K; k++) {
        for (j = 0; j < m.q[k]; j++) s = s, (a3_op("L", j) + "D." + x[k])
    }
    if (m.kf > 0) s = s, e
    if (m.cs >= 2) s = s, "_cons"
    if (m.cs >= 4) s = s, "_trend"
    return(s)
}

void a3_stats(struct a3m scalar m, real colvector e, real scalar k)
{
    real colvector d
    real scalar s, n, s0
    n  = m.n
    s  = quadcross(e, e)
    d  = m.dY
    if (m.cs >= 2) d = d :- mean(d)
    s0 = quadcross(d, d)
    st_numscalar("a3_N", n)
    st_numscalar("a3_k", k)
    st_numscalar("a3_ssr", s)
    st_numscalar("a3_r2", 1 - s / s0)
    st_numscalar("a3_r2a", 1 - (s / (n - k)) / (s0 / (n - (m.cs >= 2))))
    st_numscalar("a3_ll", -n / 2 * (1 + ln(2 * pi()) + ln(s / n)))
    st_numscalar("a3_first", m.first)
    st_numscalar("a3_hl", m.hl)
}

void a3_post(struct a3m scalar m, real colvector b, real matrix V, string scalar yn, string scalar xn, string scalar en)
{
    string rowvector s
    s = a3_names(m, yn, tokens(xn), tokens(en))
    st_matrix("a3_b", b')
    st_matrix("a3_V", V)
    st_matrixcolstripe("a3_b", (J(m.k, 1, ""), s'))
    st_matrixcolstripe("a3_V", (J(m.k, 1, ""), s'))
    st_matrixrowstripe("a3_V", (J(m.k, 1, ""), s'))
}

void a3_postlong(struct a3m scalar m, real colvector b, real matrix V, string scalar xn)
{
    real colvector bl
    real matrix Vl
    string rowvector s
    a3_long(m, b, V, bl, Vl)
    s = tokens(xn)
    if (m.cs == 2) s = s, "_cons"
    if (m.cs == 4) s = s, "_trend"
    st_matrix("a3_bl", bl')
    st_matrix("a3_Vl", Vl)
    st_matrixcolstripe("a3_bl", (J(rows(bl), 1, ""), s'))
    st_matrixcolstripe("a3_Vl", (J(rows(bl), 1, ""), s'))
    st_matrixrowstripe("a3_Vl", (J(rows(bl), 1, ""), s'))
}

void a3_do_fit(string scalar yn, string scalar xn, string scalar en)
{
    struct a3m scalar m
    struct a3f scalar f
    m = a3_get()
    f = a3_fit(m.D, m.dY, m.vce, m.hl)
    a3_stats(m, f.e, f.k)
    a3_post(m, f.b, f.V, yn, xn, en)
    a3_postlong(m, f.b, f.V, xn)
}

// write the design to variables, for estimators run by Stata (ARCH errors)
void a3_do_write(string scalar dy, string scalar vars, string scalar touse)
{
    struct a3m scalar m
    real matrix Z
    m = a3_get()
    st_view(Z = ., ., tokens(dy + " " + vars), touse)
    Z[|m.first, 1 \ m.N, cols(Z)|] = m.dY, m.D
}

// mean-equation results computed elsewhere
void a3_do_take(string scalar bn, string scalar Vn, string scalar yn, string scalar xn, string scalar en)
{
    struct a3m scalar m
    real colvector b
    real matrix V
    m = a3_get()
    V = st_matrix(bn)
    b = V[|1, 1 \ 1, m.k|]'
    V = st_matrix(Vn)
    V = V[|1, 1 \ m.k, m.k|]
    a3_stats(m, m.dY - m.D * b, m.k)
    a3_post(m, b, V, yn, xn, en)
    a3_postlong(m, b, V, xn)
}

// the three tests and the tests on the long-run coefficients, eq. (8)
void a3_do_three(string scalar bn, string scalar Vn, string scalar out)
{
    struct a3m scalar m
    real colvector b, bl
    real matrix V, Vl
    real rowvector s, w, z
    m = a3_get()
    b = st_matrix(bn)'
    V = st_matrix(Vn)
    s = a3_three(m, b, V)
    a3_long(m, b, V, bl, Vl)
    w = a3_wald(I(rows(bl)), bl, Vl)
    z = a3_wald(a3_sel(a3_rng(1, m.K), rows(bl)), bl, Vl)
    st_matrix(out, (s, w[1] / w[2], w[2], Ftail(w[2], m.n - m.k, w[1] / w[2]),
                    z[1] / z[2], z[2], Ftail(z[2], m.n - m.k, z[1] / z[2]), m.n - m.k))
}

// ------------------------------------------------------------- misspecification
real scalar a3_nr2(real colvector v, real matrix W)
{
    real colvector r, d
    r = v - W * (invsym(quadcross(W, W)) * quadcross(W, v))
    d = v :- mean(v)
    return(rows(v) * (1 - quadcross(r, r) / quadcross(d, d)))
}

// distribution of the supremum of a Brownian bridge
real scalar a3_ks(real scalar x)
{
    real scalar j, s
    if (x >= .) return(.)
    if (x < .2) return(1)
    s = 0
    for (j = 1; j <= 100; j++) s = s + 2 * (-1)^(j + 1) * exp(-2 * j * j * x * x)
    return(min((1, max((0, s)))))
}

// rows: autocorrelation, nonlinearity, normality, heteroskedasticity, ARCH, stability
real matrix a3_diag(struct a3m scalar m, struct a3f scalar f, real scalar nlag)
{
    real matrix T, E, W, X
    real colvector e, e2, yh, w, s
    real scalar n, k, j, a, v, sk, ku, s2, ff
    X = m.D
    e = f.e
    n = f.n
    k = f.k
    T = J(6, 3, .)
    E = J(n, nlag, 0)
    for (j = 1; j <= nlag; j++) E[|j + 1, j \ n, j|] = e[|1 \ n - j|]
    a = a3_nr2(e, (X, E))
    T[1, .] = (a, nlag, chi2tail(nlag, a))
    yh = m.dY - e + m.D[., 1]
    yh = (yh :- mean(yh)) / sqrt(variance(yh))
    W  = X, yh:^2, yh:^3
    w  = m.dY - W * (invsym(quadcross(W, W)) * quadcross(W, m.dY))
    s2 = quadcross(w, w)
    ff = ((f.ssr - s2) / 2) / (s2 / (n - k - 2))
    T[2, .] = (ff, 2, Ftail(2, n - k - 2, ff))
    s  = e :- mean(e)
    v  = mean(s:^2)
    sk = mean(s:^3) / v^1.5
    ku = mean(s:^4) / (v * v)
    a  = n * (sk * sk / 6 + (ku - 3)^2 / 24)
    T[3, .] = (a, 2, chi2tail(2, a))
    e2 = e:^2
    j  = k - 1
    if (m.cs == 1) {
        W = X, J(n, 1, 1)
        j = k
    }
    else W = X
    a = a3_nr2(e2, W)
    T[4, .] = (a, j, chi2tail(j, a))
    W = J(n - nlag, 1, 1)
    for (j = 1; j <= nlag; j++) W = W, e2[|nlag + 1 - j \ n - j|]
    a = a3_nr2(e2[|nlag + 1 \ n|], W)
    T[5, .] = (a, nlag, chi2tail(nlag, a))
    a = max(abs(runningsum(e))) / sqrt(n * f.ssr / (n - k))
    T[6, .] = (a, ., a3_ks(a))
    return(T)
}

// OLS-based CUSUM process, on the scale of the test, and share of the sum of squares
real matrix a3_cusum(struct a3m scalar m)
{
    struct a3f scalar f
    f = a3_fit(m.D, m.dY, 0, 0)
    return(((1::m.n) :+ (m.first - 1), runningsum(f.e) / sqrt(m.n * f.ssr / (m.n - m.k)), runningsum(f.e:^2) / f.ssr))
}

void a3_do_diag(real scalar nlag)
{
    struct a3m scalar m
    m = a3_get()
    st_matrix("a3_diag", a3_diag(m, a3_fit(m.D, m.dY, 0, 0), nlag))
    st_matrix("a3_cus", a3_cusum(m))
}

// -------------------------------------------------------------- choice of lags
//  every combination on one sample; columns: p, q1..qK, AIC, BIC, failures, six p-values
void a3_do_select(real scalar P, string scalar Qs, real scalar scr, real scalar nlag, real scalar alpha, string scalar out)
{
    external struct a3m scalar a3_M
    struct a3m scalar m
    struct a3f scalar f
    real matrix R, T
    real rowvector Q, q, r
    real scalar i, tot, c, k, first, p, a
    m = a3_M
    Q = strtoreal(tokens(Qs))
    first = a3_f0(P, Q)
    tot = 1
    for (k = 1; k <= m.K; k++) tot = tot * (Q[k] + 1)
    R = J(P * tot, m.K + 10, .)
    i = 0
    for (p = 1; p <= P; p++) {
        for (c = 0; c < tot; c++) {
            q = J(1, m.K, 0)
            a = c
            for (k = m.K; k >= 1; k--) {
                q[k] = mod(a, Q[k] + 1)
                a    = floor(a / (Q[k] + 1))
            }
            m.p = p
            m.q = q
            a3_design(m, first)
            i = i + 1
            if (m.n - m.k < 5) continue
            f = a3_fit(m.D, m.dY, 0, 0)
            a = ln(f.ssr / f.n) + 1 + ln(2 * pi())
            r = p, q, a + 2 * f.k / f.n, a + ln(f.n) * f.k / f.n
            if (scr == 1) {
                T = a3_diag(m, f, nlag)
                r = r, sum(T[., 3] :< alpha), T[., 3]'
            }
            else r = r, J(1, 7, .)
            R[i, .] = r
        }
    }
    R = select(R, R[., 1] :< .)
    st_matrix(out, R)
}

void a3_do_sortsel(string scalar in, real scalar K, real scalar scr, real scalar bic)
{
    real matrix R
    real scalar c
    R = st_matrix(in)
    c = K + 2 + bic
    if (scr == 1) R = sort(R, (K + 4, c))
    else          R = sort(R, c)
    st_matrix(in, R)
}
end

mata:
// ==========================================================================
//  Stewart (2025, Tables 2 and 3): 5% critical values of Fx, cases 2 and 4
// ==========================================================================
real matrix a3_stewart(real scalar cs, real scalar up)
{
    real matrix A
    if (cs == 2 & up == 0) {
        A = (5.332, 5.187, 5.093, 5.049, 5.001, 4.973, 4.984, 4.963, 4.883, 4.824, 4.836, 4.810)
        A = A \ (4.195, 4.049, 3.993, 3.942, 3.914, 3.890, 3.875, 3.845, 3.792, 3.741, 3.749, 3.722)
        A = A \ (3.655, 3.488, 3.409, 3.376, 3.357, 3.332, 3.307, 3.288, 3.243, 3.185, 3.197, 3.161)
        A = A \ (3.317, 3.165, 3.083, 3.031, 3.003, 2.981, 2.961, 2.936, 2.897, 2.853, 2.846, 2.828)
        A = A \ (3.098, 2.923, 2.844, 2.800, 2.773, 2.739, 2.720, 2.698, 2.653, 2.614, 2.603, 2.593)
        A = A \ (2.949, 2.761, 2.691, 2.638, 2.603, 2.571, 2.561, 2.530, 2.477, 2.446, 2.436, 2.416)
        A = A \ (2.844, 2.648, 2.565, 2.504, 2.470, 2.437, 2.424, 2.400, 2.349, 2.313, 2.301, 2.287)
        A = A \ (2.787, 2.557, 2.453, 2.403, 2.367, 2.345, 2.321, 2.299, 2.249, 2.212, 2.202, 2.190)
        A = A \ (2.740, 2.488, 2.376, 2.323, 2.293, 2.259, 2.239, 2.213, 2.161, 2.128, 2.113, 2.103)
        A = A \ (2.699, 2.427, 2.318, 2.258, 2.223, 2.198, 2.175, 2.144, 2.086, 2.055, 2.049, 2.033)
        A = A \ (2.677, 2.389, 2.266, 2.205, 2.169, 2.140, 2.119, 2.095, 2.030, 1.996, 1.986, 1.973)
        A = A \ (2.676, 2.355, 2.223, 2.162, 2.128, 2.092, 2.071, 2.046, 1.981, 1.944, 1.936, 1.920)
        return(A)
    }
    if (cs == 2 & up == 1) {
        A = (6.329, 6.098, 6.015, 5.948, 5.884, 5.863, 5.836, 5.811, 5.726, 5.667, 5.641, 5.619)
        A = A \ (5.457, 5.230, 5.130, 5.072, 4.998, 4.951, 4.946, 4.926, 4.836, 4.784, 4.775, 4.727)
        A = A \ (5.003, 4.767, 4.649, 4.582, 4.528, 4.498, 4.452, 4.436, 4.374, 4.306, 4.303, 4.247)
        A = A \ (4.738, 4.490, 4.367, 4.276, 4.221, 4.195, 4.163, 4.156, 4.050, 4.008, 4.015, 3.959)
        A = A \ (4.583, 4.313, 4.165, 4.077, 4.024, 3.983, 3.956, 3.948, 3.832, 3.788, 3.801, 3.750)
        A = A \ (4.470, 4.174, 4.025, 3.951, 3.879, 3.850, 3.814, 3.797, 3.683, 3.624, 3.625, 3.594)
        A = A \ (4.416, 4.091, 3.926, 3.833, 3.776, 3.733, 3.703, 3.684, 3.555, 3.499, 3.493, 3.468)
        A = A \ (4.369, 4.011, 3.842, 3.748, 3.685, 3.639, 3.602, 3.589, 3.459, 3.399, 3.384, 3.374)
        A = A \ (4.356, 3.963, 3.779, 3.679, 3.607, 3.559, 3.526, 3.506, 3.377, 3.309, 3.299, 3.285)
        A = A \ (4.379, 3.925, 3.729, 3.612, 3.547, 3.501, 3.458, 3.441, 3.315, 3.237, 3.226, 3.209)
        A = A \ (4.397, 3.900, 3.682, 3.572, 3.495, 3.443, 3.404, 3.381, 3.255, 3.176, 3.168, 3.146)
        A = A \ (4.432, 3.901, 3.670, 3.536, 3.457, 3.411, 3.371, 3.347, 3.202, 3.125, 3.113, 3.092)
        return(A)
    }
    if (cs == 4 & up == 0) {
        A = (6.108, 5.979, 5.904, 5.834, 5.768, 5.771, 5.721, 5.709, 5.646, 5.596, 5.570, 5.579)
        A = A \ (4.732, 4.585, 4.502, 4.423, 4.379, 4.367, 4.331, 4.326, 4.265, 4.217, 4.182, 4.212)
        A = A \ (4.051, 3.851, 3.787, 3.723, 3.681, 3.674, 3.644, 3.641, 3.567, 3.512, 3.504, 3.510)
        A = A \ (3.621, 3.433, 3.364, 3.294, 3.261, 3.242, 3.208, 3.204, 3.137, 3.097, 3.086, 3.087)
        A = A \ (3.366, 3.157, 3.073, 3.026, 2.983, 2.947, 2.918, 2.914, 2.846, 2.810, 2.795, 2.795)
        A = A \ (3.177, 2.965, 2.882, 2.825, 2.782, 2.755, 2.721, 2.718, 2.646, 2.611, 2.596, 2.592)
        A = A \ (3.042, 2.820, 2.732, 2.665, 2.628, 2.595, 2.565, 2.565, 2.487, 2.460, 2.441, 2.441)
        A = A \ (2.949, 2.709, 2.608, 2.548, 2.504, 2.477, 2.440, 2.437, 2.370, 2.328, 2.317, 2.311)
        A = A \ (2.873, 2.628, 2.519, 2.451, 2.406, 2.381, 2.345, 2.335, 2.271, 2.230, 2.216, 2.213)
        A = A \ (2.841, 2.563, 2.443, 2.366, 2.327, 2.300, 2.263, 2.251, 2.193, 2.145, 2.130, 2.130)
        A = A \ (2.815, 2.515, 2.378, 2.303, 2.258, 2.232, 2.201, 2.186, 2.128, 2.080, 2.065, 2.062)
        A = A \ (2.811, 2.470, 2.324, 2.249, 2.205, 2.176, 2.146, 2.129, 2.066, 2.022, 2.006, 2.002)
        return(A)
    }
    if (cs == 4 & up == 1) {
        A = (7.030, 6.848, 6.745, 6.671, 6.608, 6.547, 6.559, 6.535, 6.428, 6.376, 6.332, 6.373)
        A = A \ (5.889, 5.667, 5.561, 5.497, 5.442, 5.414, 5.368, 5.369, 5.276, 5.223, 5.187, 5.220)
        A = A \ (5.292, 5.113, 4.963, 4.890, 4.836, 4.801, 4.786, 4.772, 4.669, 4.600, 4.577, 4.593)
        A = A \ (4.971, 4.717, 4.600, 4.532, 4.479, 4.425, 4.401, 4.381, 4.305, 4.220, 4.187, 4.216)
        A = A \ (4.738, 4.463, 4.342, 4.265, 4.207, 4.166, 4.149, 4.136, 4.040, 3.954, 3.931, 3.941)
        A = A \ (4.616, 4.306, 4.169, 4.076, 4.024, 3.984, 3.954, 3.930, 3.840, 3.762, 3.750, 3.747)
        A = A \ (4.518, 4.192, 4.040, 3.951, 3.877, 3.841, 3.808, 3.795, 3.694, 3.619, 3.588, 3.595)
        A = A \ (4.457, 4.102, 3.939, 3.838, 3.761, 3.719, 3.697, 3.679, 3.568, 3.497, 3.476, 3.475)
        A = A \ (4.446, 4.051, 3.867, 3.753, 3.669, 3.634, 3.604, 3.586, 3.475, 3.408, 3.379, 3.371)
        A = A \ (4.437, 4.003, 3.809, 3.684, 3.610, 3.551, 3.528, 3.507, 3.392, 3.324, 3.299, 3.290)
        A = A \ (4.486, 3.971, 3.761, 3.629, 3.552, 3.493, 3.459, 3.434, 3.324, 3.255, 3.228, 3.226)
        A = A \ (4.547, 3.942, 3.727, 3.594, 3.502, 3.445, 3.405, 3.378, 3.264, 3.203, 3.170, 3.166)
        return(A)
    }
    return(J(0, 12, .))
}

// linear interpolation in 1/T between the published sample sizes
real scalar a3_stewcv(real scalar cs, real scalar up, real scalar k, real scalar T)
{
    real matrix A
    real rowvector g
    real scalar j, w
    A = a3_stewart(cs, up)
    if (rows(A) == 0 | k > 12 | k < 1) return(.)
    g = (30, 40, 50, 60, 70, 80, 90, 100, 200, 500, 1000, 10000)
    if (T < 30) return(.)
    if (T >= 10000) return(A[k, 12])
    j = 1
    while (g[j + 1] <= T) j = j + 1
    w = (1 / g[j] - 1 / T) / (1 / g[j] - 1 / g[j + 1])
    return((1 - w) * A[k, j] + w * A[k, j + 1])
}
end

mata:
// ==========================================================================
//  Critical values: y a random walk, x I(0) or I(1), all independent, eqs. (10)-(12)
//  q = -1: x(-1) without differences, the equation behind Tables 2 and 3
// ==========================================================================
real scalar a3_ssr(real matrix M, real rowvector ix)
{
    real scalar c
    real colvector v
    c = cols(M)
    if (cols(ix) == 0) return(M[c, c])
    v = M[ix', c]
    return(M[c, c] - v' * invsym(M[ix', ix]) * v)
}

// columns not in ix
real rowvector a3_not(real rowvector ix, real scalar K)
{
    real rowvector s
    real scalar j
    s = J(1, K, 1)
    for (j = 1; j <= cols(ix); j++) s[ix[j]] = 0
    if (sum(s) == 0) return(J(1, 0, .))
    return(select((1..K), s))
}

struct a3m scalar a3_blank(real scalar K, real scalar p, real rowvector q, real scalar cs)
{
    struct a3m scalar m
    m.K   = K
    m.p   = p
    m.q   = q
    m.cs  = cs
    m.kf  = 0
    m.vce = 0
    m.hl  = 0
    return(m)
}

// (F, t, Fx) with the classical covariance, from cross products
real rowvector a3_fast(struct a3m scalar m)
{
    real matrix M, A
    real colvector b, v
    real scalar su, s2, k
    real rowvector i1, i2
    k  = m.k
    M  = quadcross((m.D, m.dY), (m.D, m.dY))
    A  = invsym(M[|1, 1 \ k, k|])
    v  = M[|1, k + 1 \ k, k + 1|]
    b  = A * v
    su = M[k + 1, k + 1] - v' * b
    s2 = su / (m.n - k)
    i1 = a3_not((1, m.ir), k)
    i2 = a3_not(m.ir, k)
    return(((a3_ssr(M, i1) - su) / (1 + cols(m.ir)) / s2, b[1] / sqrt(s2 * A[1, 1]), (a3_ssr(M, i2) - su) / cols(m.ir) / s2))
}

real matrix a3_cvsim(real scalar T, real scalar K, real scalar p, real rowvector q,
                     real scalar cs, real scalar i1, real scalar reps)
{
    struct a3m scalar m
    real matrix out
    real scalar r, j, first
    m     = a3_blank(K, p, q, cs)
    first = a3_f0(p, q)
    m.N   = T + first - 1
    m.E   = J(m.N, 0, .)
    out   = J(reps, 3, .)
    for (r = 1; r <= reps; r++) {
        m.y = 0 \ runningsum(rnormal(m.N - 1, 1, 0, 1))
        if (i1 == 1) {
            m.X = J(1, K, 0) \ rnormal(m.N - 1, K, 0, 1)
            for (j = 1; j <= K; j++) m.X[., j] = runningsum(m.X[., j])
        }
        else m.X = rnormal(m.N, K, 0, 1)
        a3_design(m, first)
        out[r, .] = a3_fast(m)
    }
    return(out)
}

// rows F, t, Fx; columns: I(0) 10 5 2.5 1 %, I(1) 10 5 2.5 1 %, p-values
real matrix a3_cvtab(real matrix s0, real matrix s1, real rowvector ob)
{
    real matrix C
    real rowvector al
    real scalar j, a, sd
    al = (.10, .05, .025, .01)
    C  = J(3, 10, .)
    for (j = 1; j <= 3; j++) {
        sd = 1
        if (j == 2) sd = -1
        for (a = 1; a <= 4; a++) {
            if (sd == 1) {
                C[j, a]     = a3_q(s0[., j], 1 - al[a])
                C[j, 4 + a] = a3_q(s1[., j], 1 - al[a])
            }
            else {
                C[j, a]     = a3_q(s0[., j], al[a])
                C[j, 4 + a] = a3_q(s1[., j], al[a])
            }
        }
        C[j, 9]  = a3_pv(s0[., j], ob[j], sd)
        C[j, 10] = a3_pv(s1[., j], ob[j], sd)
    }
    return(C)
}

void a3_do_cv(real scalar T, real scalar K, real scalar p, string scalar qs, real scalar cs,
              real scalar reps, string scalar obs, string scalar out, real scalar keep)
{
    real matrix s0, s1
    real rowvector q, ob
    q  = strtoreal(tokens(qs))
    s0 = a3_cvsim(T, K, p, q, cs, 0, reps)
    s1 = a3_cvsim(T, K, p, q, cs, 1, reps)
    ob = (., ., .)
    if (obs != "") {
        ob = st_matrix(obs)
        ob = ob[|1 \ 3|]
    }
    st_matrix(out, a3_cvtab(s0, s1, ob))
    st_numscalar("a3_s0", a3_stewcv(cs, 0, K, T))
    st_numscalar("a3_s1", a3_stewcv(cs, 1, K, T))
    if (keep == 1) st_matrix("a3_null", (s0, s1))
}

void a3_do_pub(real scalar cs, real scalar K, string scalar out)
{
    real matrix L, U
    L = a3_stewart(cs, 0)
    U = a3_stewart(cs, 1)
    st_matrix(out, ((30, 40, 50, 60, 70, 80, 90, 100, 200, 500, 1000, 10000)', L[K, .]', U[K, .]'))
}

// ==========================================================================
//  Recursive bootstrap of the three tests, x held at its observed values
//  own = 1: the null of Fx leaves pi_y free
// ==========================================================================
real matrix a3_boot(struct a3m scalar m, real rowvector drop, real scalar resu, real scalar B,
                    real scalar type, real scalar bl)
{
    struct a3m scalar mb
    struct a3f scalar f0, f
    real rowvector ke
    real colvector b0, e
    real matrix out
    real scalar r
    ke = a3_not(drop, m.k)
    b0 = J(m.k, 1, 0)
    if (cols(ke) > 0) {
        f0     = a3_fit(m.D[., ke], m.dY, 0, 0)
        b0[ke'] = f0.b
        e      = f0.e
    }
    else e = m.dY
    if (resu == 1) {
        f = a3_fit(m.D, m.dY, 0, 0)
        e = f.e
    }
    mb  = m
    out = J(B, 3, .)
    for (r = 1; r <= B; r++) {
        a3_yfill(mb, a3_ysim(m, b0, a3_draw(e, type, bl)))
        if (m.vce == 0) out[r, .] = a3_fast(mb)
        else {
            f = a3_fit(mb.D, mb.dY, m.vce, m.hl)
            out[r, .] = a3_three(mb, f.b, f.V)
        }
    }
    return(out)
}

void a3_do_boot(real scalar B, real scalar type, real scalar bl, real scalar own, real scalar resu, string scalar obs)
{
    struct a3m scalar m
    real matrix Z, Z2, C
    real rowvector ob
    real scalar a, j
    m = a3_get()
    a = bl
    if (a <= 0) a = max((1, floor(m.n^(1 / 3))))
    a = min((a, m.n))
    ob = st_matrix(obs)
    ob = ob[|1 \ 3|]
    Z  = a3_boot(m, (1, m.ir), resu, B, type, a)
    if (own == 1) {
        Z2 = a3_boot(m, m.ir, resu, B, type, a)
        Z[., 3] = Z2[., 3]
    }
    C = J(3, 4, .)
    for (j = 1; j <= 3; j++) {
        if (j == 2) C[j, .] = (a3_q(Z[., 2], .10), a3_q(Z[., 2], .05), a3_q(Z[., 2], .01), a3_pv(Z[., 2], ob[2], -1))
        else        C[j, .] = (a3_q(Z[., j], .90), a3_q(Z[., j], .95), a3_q(Z[., j], .99), a3_pv(Z[., j], ob[j], 1))
    }
    st_matrix("a3_bt", C)
    st_matrix("a3_bd", Z)
}

// ==========================================================================
//  Data designs of the article: 1-12 with an equilibrium (Table 5), 0 without (Table 4)
// ==========================================================================
void a3_design5(real scalar d, real scalar T, real scalar K, real scalar cs, real colvector y, real matrix X)
{
    real matrix P
    real rowvector g
    real colvector x, w, e
    real scalar i, n, c1, tr
    n = T + 100
    if (d == 0) {
        y = rnormal(T, 1, 0, 1)
        X = rnormal(T, K, 0, 1)
        return
    }
    P = (.07, .90, .03) \ (.20, .75, .05) \ (.30, .50, .20) \ (.15, .90, -.05) \ (.30, .75, -.05) \ (1, .50, -.50)
    g = P[mod(d - 1, 6) + 1, .]
    x = rnormal(n, 1, 0, 1)
    if (d > 6) {
        w = rnormal(n + 1, 1, 0, 1)
        x = .5 * w[|1 \ n|] + sqrt(.75) * w[|2 \ n + 1|]
    }
    c1 = 0
    if (cs >= 4) c1 = .01
    e = rnormal(n, 1, 0, 1)
    y = J(n, 1, 0)
    for (i = 2; i <= n; i++) {
        tr   = i - 100
        y[i] = 1 + c1 * tr + g[1] * x[i] + g[2] * y[i - 1] + g[3] * x[i - 1] + e[i]
    }
    y = y[|101 \ n|]
    X = x[|101 \ n|]
}

void a3_do_simulate(real scalar d, real scalar T, real scalar K, real scalar cs, string scalar vars)
{
    real colvector y
    real matrix X, V
    a3_design5(d, T, K, cs, y, X)
    st_view(V = ., ., tokens(vars))
    V[., .] = y, X
}

// ------------------------------------------------------------- process of x
struct a3x {
    real scalar    diff, r, tr, n
    real colvector a, e, lev
}

struct a3x scalar a3_xfit(real colvector x0, real scalar tr, real scalar mode)
{
    struct a3x scalar s
    real colvector x, y, b, e
    real rowvector ad
    real matrix W
    real scalar r, j, n, best, ic
    s.diff = mode
    s.tr   = tr
    if (mode == 2) {
        // levels when ADF rejects at 5%, differences otherwise
        r = a3_adfsel(x0, 4, 1 + tr, 1)
        ad = a3_adf(x0, r, 1 + tr, r + 2)
        s.diff = !(ad[1] < (-2.86 - .55 * tr))
    }
    x = x0
    if (s.diff == 1) {
        x = a3_diff(x0)
        x = x[|2 \ rows(x0)|]
    }
    best = .
    for (r = 0; r <= 4; r++) {
        n = rows(x) - 4
        y = x[|5 \ rows(x)|]
        W = J(n, 1, 1)
        if (tr == 1 & s.diff == 0) W = W, (5::rows(x))
        for (j = 1; j <= r; j++) W = W, x[|5 - j \ rows(x) - j|]
        b  = invsym(quadcross(W, W)) * quadcross(W, y)
        e  = y - W * b
        ic = n * ln(quadcross(e, e) / n) + ln(n) * cols(W)
        if (ic < best) {
            best = ic
            s.r  = r
            s.a  = b
            s.e  = e * sqrt(n / (n - cols(W)))
        }
    }
    s.n   = rows(x0)
    s.lev = x0
    return(s)
}

// one path of length n; the innovations are rows ix of the residuals
real colvector a3_xsim(struct a3x scalar s, real scalar n, real colvector ix)
{
    real colvector x, c, ph
    real scalar i, j, d, o
    o  = 1 + (s.tr == 1 & s.diff == 0)
    c  = s.a[1] :+ J(n, 1, 0)
    if (o == 2) c = c + s.a[2] * ((1::n) :- 100)
    c  = c + s.e[ix]
    x  = J(n, 1, mean(s.lev) * (1 - s.diff))
    if (s.r > 0) ph = s.a[|o + 1 \ o + s.r|]
    for (i = 1; i <= n; i++) {
        d = c[i]
        for (j = 1; j <= s.r; j++) {
            if (i > j) d = d + ph[j] * x[i - j]
            else       d = d + ph[j] * x[1]
        }
        x[i] = d
    }
    if (s.diff == 1) {
        x = runningsum(x)
        if (n > 100) x = x :- x[100]
        x = x :+ s.lev[1]
    }
    return(x)
}

// ==========================================================================
//  Rejection rates.  Rows: one per speed and sample size.
//  columns: T, pi_y, F, t, Fx lower, Fx upper, three tests, F_theta, F & t & F_theta
// ==========================================================================
void a3_do_power(string scalar Ts, string scalar rhos, real scalar reps, real scalar cvreps, real scalar noeq,
                 real scalar mode, real scalar d, real scalar K0, real scalar cs0, real scalar pub, string scalar out)
{
    struct a3m scalar m, g
    struct a3f scalar f
    struct a3x rowvector S
    real rowvector T, R, s, sw, w, q
    real matrix O, C0, C1, cv, X, Vl
    real colvector y, b, b1, bl, u, ix, ph, lin, tt, eq
    real scalar a, i, r, k, n, t, j, first, p, K, cs, v, dy, burn, L, U, lim
    T = strtoreal(tokens(Ts))
    O = J(0, 9, .)
    burn = 100
    if (d < 0) {
        m  = a3_get()
        K  = m.K
        p  = m.p
        q  = m.q
        cs = m.cs
        b  = st_matrix("a3_pb")'
        // regressors outside the model are held at their means, in the constant
        u  = m.dY - m.D * b
        u  = (u :- mean(u)) * sqrt(m.n / (m.n - m.k))
        if (m.kf > 0) {
            if (m.ic > 0) b[m.ic] = b[m.ic] + mean(m.D[., m.ie]) * b[m.ie']
            b = b[a3_not(m.ie, m.k)']
        }
        S = a3x(K)
        for (k = 1; k <= K; k++) S[k] = a3_xfit(m.X[., k], cs >= 4, mode)
        R = strtoreal(tokens(rhos))
        if (cols(R) == 0) R = b[1]
        L = rows(S[1].e)
        for (k = 2; k <= K; k++) L = min((L, rows(S[k].e)))
    }
    else {
        K  = 1
        if (d == 0) K = K0
        p  = 1
        q  = J(1, K, 1)
        cs = cs0
        R  = (.)
        if (d > 0) {
            R = (-.10, -.25, -.50)
            R = R[mod(d - 1, 3) + 1]
        }
        if (d == 0) R = -1
    }
    first = a3_f0(p, q)
    for (i = 1; i <= cols(T); i++) {
        t  = T[i]
        // eq. (12) for the designs of the article, the lags of the model otherwise
        if (d >= 0) {
            C0 = a3_cvsim(t, K, 1, J(1, K, -1), cs, 0, cvreps)
            C1 = a3_cvsim(t, K, 1, J(1, K, -1), cs, 1, cvreps)
        }
        else {
            C0 = a3_cvsim(t, K, p, q, cs, 0, cvreps)
            C1 = a3_cvsim(t, K, p, q, cs, 1, cvreps)
        }
        cv = a3_cvtab(C0, C1, (., ., .))
        if (pub == 1 & a3_stewcv(cs, 0, K, t) < .) {
            cv[3, 2] = a3_stewcv(cs, 0, K, t)
            cv[3, 6] = a3_stewcv(cs, 1, K, t)
        }
        for (a = 1; a <= cols(R); a++) {
            g   = a3_blank(K, p, q, cs)
            n   = t + first - 1
            g.N = n
            g.E = J(n, 0, .)
            // a3_design numbers the columns as in the fitted model
            if (d < 0) {
                g.y = J(n, 1, 0)
                g.X = J(n, K, 0)
                a3_design(g, first)
                v  = R[a] / b[1]
                b1 = b
                b1[1] = R[a]
                b1[g.ix'] = b1[g.ix'] * v
                if (g.ic > 0 & rows(b) >= g.ic) b1[g.ic] = b1[g.ic] * v
                if (g.it > 0) b1[g.it] = b1[g.it] * v
                if (noeq == 1) {
                    b1[g.ix'] = J(K, 1, 0)
                    // case 2: the restricted intercept belongs to the null of Fx
                    if (g.ic > 0) b1[g.ic] = (cs != 2) * -R[a] * mean(m.y)
                    if (g.it > 0) b1[g.it] = 0
                    if (cols(g.iom) > 0) b1[g.iom'] = J(cols(g.iom), 1, 0)
                }
                ph = J(0, 1, .)
                if (p > 1) ph = b1[g.iphi']
            }
            w = J(1, 7, 0)
            for (r = 1; r <= reps; r++) {
                if (d >= 0) {
                    a3_design5(d, n, K, cs, y, X)
                    g.y = y
                    g.X = X
                }
                else {
                    j  = n + burn
                    ix = ceil(L * runiform(j, 1))
                    X  = J(j, K, .)
                    for (k = 1; k <= K; k++) X[., k] = a3_xsim(S[k], j, ix)
                    tt  = (1::j) :- burn :- (first - 1)
                    lin = u[ceil(rows(u) * runiform(j, 1))]
                    if (g.ic > 0) lin = lin :+ b1[g.ic]
                    if (g.it > 0) lin = lin + b1[g.it] * tt
                    eq = X * b1[g.ix']
                    for (k = 1; k <= K; k++) {
                        if (q[k] == 0) lin = lin + X[., k] * b1[g.ix[k]]
                        else {
                            lin[|2 \ j|] = lin[|2 \ j|] + X[|1, k \ j - 1, k|] * b1[g.ix[k]]
                            for (v = 0; v < q[k]; v++) {
                                lin[|v + 2 \ j|] = lin[|v + 2 \ j|] + b1[g.start[k] + v] * (X[|2, k \ j - v, k|] - X[|1, k \ j - v - 1, k|])
                            }
                        }
                    }
                    // start on the long-run level
                    y = J(j, 1, 0)
                    y[1] = -eq[1] / R[a]
                    if (g.ic > 0) y[1] = y[1] - b1[g.ic] / R[a]
                    if (g.it > 0) y[1] = y[1] - b1[g.it] * tt[1] / R[a]
                    for (k = 2; k <= j; k++) {
                        dy = lin[k] + R[a] * y[k - 1]
                        lim = min((p - 1, k - 2))
                        for (v = 1; v <= lim; v++) dy = dy + ph[v] * (y[k - v] - y[k - v - 1])
                        y[k] = y[k - 1] + dy
                    }
                    g.y = y[|burn + 1 \ j|]
                    g.X = X[|burn + 1, 1 \ j, K|]
                }
                a3_design(g, first)
                f = a3_fit(g.D, g.dY, 0, 0)
                s = a3_three(g, f.b, f.V)
                a3_long(g, f.b, f.V, bl, Vl)
                sw = a3_wald(I(rows(bl)), bl, Vl)
                k = sw[1] / rows(bl)
                v = (Ftail(rows(bl), g.n - g.k, k) < .05)
                U = (s[1] > cv[1, 6]) & (s[2] < cv[2, 6])
                w = w + (s[1] > cv[1, 6], s[2] < cv[2, 6], s[3] > cv[3, 2], s[3] > cv[3, 6], U & (s[3] > cv[3, 6]), v, U & v)
            }
            O = O \ (t, R[a], w / reps)
        }
    }
    st_matrix(out, O)
}

// ==========================================================================
//  Response of y to a permanent unit change in x_k
// ==========================================================================
real colvector a3_mult1(struct a3m scalar m, real colvector b, real scalar k, real scalar H)
{
    real colvector y, d
    real scalar h, j, v, l
    y = J(H + 1, 1, 0)
    d = J(H + 1, 1, 0)
    for (h = 0; h <= H; h++) {
        v = 0
        if (h > 0) v = b[1] * y[h]
        l = 1
        if (m.q[k] != 0 & h == 0) l = 0
        v = v + b[m.ix[k]] * l
        for (j = 1; j < m.p; j++) {
            if (h - j >= 0) v = v + b[m.iphi[j]] * d[h - j + 1]
        }
        if (h < m.q[k]) v = v + b[m.start[k] + h]
        d[h + 1] = v
        if (h > 0) y[h + 1] = y[h] + v
        else       y[h + 1] = v
    }
    return(y)
}

// periods until half of a deviation from the long run is gone
real scalar a3_half(struct a3m scalar m, real colvector b)
{
    real colvector y, d
    real scalar h, j, v
    y = J(501, 1, 0)
    d = y
    y[1] = 1
    d[1] = 1
    for (h = 2; h <= 501; h++) {
        v = b[1] * y[h - 1]
        for (j = 1; j < m.p; j++) {
            if (h - j >= 1) v = v + b[m.iphi[j]] * d[h - j]
        }
        d[h] = v
        y[h] = y[h - 1] + v
    }
    // last crossing of one half, linear interpolation
    for (h = 501; h >= 2; h--) {
        if (abs(y[h - 1]) > .5 & abs(y[h]) <= .5) return(h - 2 + (abs(y[h - 1]) - .5) / (abs(y[h - 1]) - abs(y[h])))
    }
    return(.)
}

void a3_do_mult(real scalar H, real scalar B, real scalar lev, string scalar bn, string scalar Vn)
{
    struct a3m scalar m
    real colvector b, d, hl
    real matrix M, LO, HI, Z, C, V
    real scalar k, r, h, c
    m = a3_get()
    b = st_matrix(bn)'
    V = st_matrix(Vn)
    M = J(H + 1, m.K, .)
    for (k = 1; k <= m.K; k++) M[., k] = a3_mult1(m, b, k, H)
    st_matrix("a3_mu", M)
    st_numscalar("a3_half", a3_half(m, b))
    LO = J(H + 1, m.K, .)
    HI = LO
    hl = J(0, 1, .)
    if (B > 0) {
        // draws from the estimated normal distribution of the coefficients
        C = cholesky(makesymmetric(V))
        if (hasmissing(C)) C = cholesky(makesymmetric(V) + 1e-10 * trace(V) / rows(V) * I(rows(V)))
        Z = J(B, (H + 1) * m.K, .)
        for (r = 1; r <= B; r++) {
            d = b + C * rnormal(rows(b), 1, 0, 1)
            if (d[1] < 0) {
                for (k = 1; k <= m.K; k++) Z[|r, (k - 1) * (H + 1) + 1 \ r, k * (H + 1)|] = a3_mult1(m, d, k, H)'
                hl = hl \ a3_half(m, d)
            }
        }
        for (k = 1; k <= m.K; k++) {
            for (h = 1; h <= H + 1; h++) {
                c = (k - 1) * (H + 1) + h
                LO[h, k] = a3_q(Z[., c], (1 - lev) / 2)
                HI[h, k] = a3_q(Z[., c], (1 + lev) / 2)
            }
        }
        st_numscalar("a3_hlo", a3_q(hl, (1 - lev) / 2))
        st_numscalar("a3_hhi", a3_q(hl, (1 + lev) / 2))
    }
    st_matrix("a3_ml", LO)
    st_matrix("a3_mh", HI)
}
end

mata:
// ==========================================================================
//  Order of integration (Table 7): ADF, DF-GLS, KPSS; PP comes from pperron
// ==========================================================================
real rowvector a3_adf(real colvector x, real scalar L, real scalar det, real scalar first)
{
    real colvector dx, b, u, dep
    real matrix W, A
    real scalar n, j
    dx  = a3_diff(x)
    n   = rows(x) - first + 1
    dep = a3_lag(dx, first, 0)
    W   = a3_lag(x, first, 1)
    for (j = 1; j <= L; j++) W = W, a3_lag(dx, first, j)
    if (det >= 1) W = W, J(n, 1, 1)
    if (det >= 2) W = W, (1::n)
    A = invsym(quadcross(W, W))
    b = A * quadcross(W, dep)
    u = dep - W * b
    A = A * quadcross(u, u) / (n - cols(W))
    return((b[1] / sqrt(A[1, 1]), b[1], quadcross(u, u), n, cols(W)))
}

// residuals from a constant (det = 1) or constant and trend (det = 2)
real colvector a3_detr(real colvector x, real scalar det)
{
    real matrix W
    W = J(rows(x), 1, 1)
    if (det == 2) W = W, (1::rows(x))
    return(x - W * (invsym(quadcross(W, W)) * quadcross(W, x)))
}

// GLS detrending of Elliott, Rothenberg, and Stock (1996)
real colvector a3_gls(real colvector x, real scalar det)
{
    real matrix W, Wq
    real colvector xq, b
    real scalar a, n
    n = rows(x)
    a = 1 - 7 / n
    if (det == 2) a = 1 - 13.5 / n
    W = J(n, 1, 1)
    if (det == 2) W = W, (1::n)
    xq = x[1] \ (x[|2 \ n|] - a * x[|1 \ n - 1|])
    Wq = W[1, .] \ (W[|2, 1 \ n, cols(W)|] - a * W[|1, 1 \ n - 1, cols(W)|])
    b  = invsym(quadcross(Wq, Wq)) * quadcross(Wq, xq)
    return(x - W * b)
}

// lag choice; crit 1 = AIC, 2 = modified AIC of Ng and Perron (2001); z: detrended series for the penalty
real scalar a3_adfsel(real colvector x, real scalar Lmax, real scalar det, real scalar crit, | real colvector z0)
{
    real colvector z
    real scalar L, best, bl, ic, s2, tau
    real rowvector r
    z = x
    if (args() == 5) z = z0
    best = .
    bl   = 0
    for (L = 0; L <= Lmax; L++) {
        r  = a3_adf(x, L, det, Lmax + 2)
        s2 = r[3] / r[4]
        ic = ln(s2) + 2 * r[5] / r[4]
        if (crit == 2) {
            tau = r[2]^2 * quadcross(a3_lag(z, Lmax + 2, 1), a3_lag(z, Lmax + 2, 1)) / s2
            ic  = ln(s2) + 2 * (tau + L) / r[4]
        }
        if (ic < best) {
            best = ic
            bl   = L
        }
    }
    return(bl)
}

real scalar a3_kpss(real colvector x, real scalar det)
{
    real colvector e
    real scalar n
    n = rows(x)
    e = a3_detr(x, det)
    return(sum(runningsum(e):^2) / (n * n) / (a3_meat(e, a3_hacL(n)) / n))
}

// finite-sample 5% values of the DF-GLS test
real scalar a3_glscv(real scalar n, real scalar det)
{
    real rowvector g, c
    real scalar j, w
    // constant: Dickey-Fuller without constant (MacKinnon 1996 response surface)
    if (det == 1) return(-1.94100 - .2686 / n - 3.365 / n^2 + 31.223 / n^3)
    // trend: Elliott, Rothenberg, and Stock (1996, Table I), linear in 1/T
    g = (50, 100, 200, 1e8)
    c = (-3.19, -3.03, -2.93, -2.89)
    if (n <= 50) return(c[1])
    j = 1
    while (g[j + 1] <= n) j = j + 1
    w = (1 / g[j] - 1 / n) / (1 / g[j] - 1 / g[j + 1])
    return((1 - w) * c[j] + w * c[j + 1])
}

void a3_do_order(string scalar v, string scalar touse, real scalar Lmax, real scalar det, string scalar out)
{
    real colvector x, z
    real rowvector r, g
    real scalar L, G
    x = st_data(., v, touse)
    L = a3_adfsel(x, Lmax, det, 2, a3_detr(x, det))
    r = a3_adf(x, L, det, L + 2)
    z = a3_gls(x, det)
    G = a3_adfsel(z, Lmax, 0, 2)
    g = a3_adf(z, G, 0, G + 2)
    st_matrix(out, (r[1], g[1], a3_kpss(x, det), L, G, a3_glscv(rows(x), det)))
}

// ------------------------------------------------------------------ predictions
void a3_do_predict(string scalar v, string scalar touse, string scalar what, string scalar bn)
{
    struct a3m scalar m
    real colvector b, r
    real matrix Z
    m = a3_get()
    b = st_matrix(bn)'
    r = m.D * b
    if (what == "residuals") r = m.dY - r
    if (what == "level")     r = r + a3_lag(m.y, m.first, 1)
    if (what == "equilibrium" | what == "ect") {
        r = -a3_lag(m.X, m.first, 0) * b[m.ix'] / b[1]
        if (m.cs == 2 & m.ic > 0) r = r :- b[m.ic] / b[1]
        if (m.cs == 4) r = r - b[m.it] * m.D[., m.it] / b[1]
        if (m.cs != 2 & m.cs != 1) {
            // the intercept is not part of the relation: match the mean of y
            r = r :+ mean(a3_lag(m.y, m.first, 0) - r)
        }
        if (what == "ect") r = a3_lag(m.y, m.first, 0) - r
    }
    st_view(Z = ., ., v, touse)
    Z[|m.first, 1 \ m.N, 1|] = r
}
end
