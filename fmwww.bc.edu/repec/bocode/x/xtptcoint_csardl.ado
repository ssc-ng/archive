*! xtptcoint_csardl 1.0.0  03dec2026
*! Panel threshold tests in ARDL, DL, CS-ARDL and CS-DL models
*! (Chudik, Mohaddes, Pesaran & Raissi 2017)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Model (CMPR eqs. 22-25), y = depvar, x = indepvars, q = threshold():
*   ARDL   y_it = c_i + phi'g(q_it, tau) + sum_{l=1..p} lambda_il y_i,t-l
*                 + sum_{l=0..p} beta_il x_i,t-l + v_it
*   DL     y_it = c_i + phi'g(q_it, tau) + phi_i x_it
*                 + sum_{l=0..p} alpha_il D.x_i,t-l + v_it
*   cs     adds cross-section averages: ARDL ybar, xbar at lags 0..p; DL
*          ybar_t and xbar at lags 0..p; both the averages of g_t(tau)
*   g1 = 1[q > tau], g2 = 1[q > tau] x max(0, D.q)   (CMPR eq. 8)
* Tests: SupF, AveF (g1 and g2), SupT, AveT (g1 or g2) over a grid of tau,
* with fixed-regressor wild-bootstrap p-values (Hansen 1996, 2000).

program define xtptcoint_csardl, eclass
    version 14.0
    syntax varlist(min=2 numeric ts) [if] [in], THReshold(varname numeric) ///
        [MODel(string) Lags(integer 1) CS LOG GRID(numlist >0 sort) ///
        NGRID(integer 20) TRIM(real 0.10) INTERaction(varname numeric) ///
        TESTs(string) Reps(integer 499) SEED(string) WILD(string) ///
        NOUNITs GRaph PLot(string) NAME(string) EXPort(string)]

    // ------------------------------------------------------------------
    // options
    // ------------------------------------------------------------------
    if ("`model'" == "") local model "ardl"
    local model = lower("`model'")
    if (!inlist("`model'", "ardl", "dl")) {
        di as err "model() must be ardl or dl"
        exit 198
    }
    local mnum = cond("`model'" == "ardl", 1, 2)
    if (`mnum' == 1 & `lags' < 1) {
        di as err "lags() must be at least 1 for the ARDL model"
        exit 198
    }
    if (`lags' < 0) {
        di as err "lags() must be nonnegative"
        exit 198
    }
    if ("`tests'" == "") local tests "joint g1 g2"
    local pj = 0
    local p1 = 0
    local p2 = 0
    foreach t of local tests {
        if ("`t'" == "joint") local pj 1
        else if ("`t'" == "g1") local p1 1
        else if ("`t'" == "g2") local p2 1
        else {
            di as err "tests() may contain joint, g1 and g2"
            exit 198
        }
    }
    if ("`wild'" == "") local wild "iid"
    if (!inlist("`wild'", "iid", "time")) {
        di as err "wild() must be iid or time"
        exit 198
    }
    local wnum = cond("`wild'" == "iid", 1, 2)
    if (`reps' < 0) {
        di as err "reps() must be nonnegative"
        exit 198
    }
    if (`trim' <= 0 | `trim' >= 0.5) {
        di as err "trim() must lie in (0, 0.5)"
        exit 198
    }
    if (`ngrid' < 2) {
        di as err "ngrid() must be at least 2"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'

    capture xtset
    if (_rc) {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`tvar'" == "" | "`ivar'" == ".") {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }

    marksample touse0, novarlist
    gettoken yv xvs : varlist
    local ylab "`yv'"
    local xlabs "`xvs'"
    local p = `lags'

    quietly {
        // materialize the variables (time-series operators allowed)
        tsrevar `yv'
        local y "`r(varlist)'"
        local xs ""
        foreach v of local xvs {
            tsrevar `v'
            local xs "`xs' `r(varlist)'"
        }
        local nx : word count `xs'
        tempvar q iv
        gen double `q' = `threshold'
        if ("`interaction'" != "") gen double `iv' = `interaction'
        else gen double `iv' = cond(missing(D.`threshold'), ., max(0, D.`threshold'))

        // unit regressors and long-run index matrix
        local base ""
        tempname LRI
        matrix `LRI' = J(`nx', 4, 0)
        if (`mnum' == 1) {
            tsrevar L(1/`p').`y'
            local base "`r(varlist)'"
            local pos = `p'
            local j 0
            foreach x of local xs {
                local ++j
                tsrevar L(0/`p').`x'
                local base "`base' `r(varlist)'"
                matrix `LRI'[`j', 1] = `pos' + 1
                matrix `LRI'[`j', 2] = `pos' + `p' + 1
                matrix `LRI'[`j', 3] = 1
                matrix `LRI'[`j', 4] = `p'
                local pos = `pos' + `p' + 1
            }
        }
        else {
            local pos 0
            local j 0
            foreach x of local xs {
                local ++j
                tsrevar L(0/`p').D.`x'
                local base "`base' `x' `r(varlist)'"
                matrix `LRI'[`j', 1] = `pos' + 1
                matrix `LRI'[`j', 2] = `pos' + 1
                local pos = `pos' + `p' + 2
            }
        }

        // cross-section averages over all available observations
        local csv ""
        if ("`cs'" != "") {
            tempvar ybar
            bysort `tvar': egen double `ybar' = mean(cond(`touse0', `y', .))
            local xbars ""
            foreach x of local xs {
                tempvar xb
                bysort `tvar': egen double `xb' = mean(cond(`touse0', `x', .))
                local xbars "`xbars' `xb'"
            }
            sort `ivar' `tvar'
            if (`mnum' == 1) {
                tsrevar L(0/`p').`ybar'
                local csv "`r(varlist)'"
            }
            else local csv "`ybar'"
            foreach xb of local xbars {
                tsrevar L(0/`p').`xb'
                local csv "`csv' `r(varlist)'"
            }
        }
        sort `ivar' `tvar'

        // samples: estimation (touse) and averages of g (ctouse)
        tempvar touse ctouse gid tid nn
        gen byte `touse' = `touse0'
        markout `touse' `y' `base' `csv' `q' `iv'
        gen byte `ctouse' = `touse0' & !missing(`q', `iv')
        local hq : word count `base' `csv'
        local hmin = `hq' + 1 + 2 * ("`cs'" != "") + 2 + 3
        by `ivar': egen long `nn' = total(`touse')
        count if `touse' & `nn' < `hmin'
        local ndrop = r(N)
        if (`ndrop' > 0) {
            levelsof `ivar' if `touse' & `nn' < `hmin', local(dropped)
            replace `touse' = 0 if `nn' < `hmin'
        }
        count if `touse'
        local nobs = r(N)
        egen long `gid' = group(`ivar') if `touse'
        summarize `gid', meanonly
        local N = r(max)
        summarize `tvar' if `touse0', meanonly
        local tmin0 = r(min)
        gen long `tid' = `tvar' - `tmin0' + 1
        summarize `nn' if `touse', meanonly
        local Tmin = r(min)
        local Tmax = r(max)
    }
    if (`ndrop' > 0) {
        di as txt "(units with fewer than `hmin' usable observations dropped: `dropped')"
    }
    if (missing(`N') | `N' < 2) {
        di as err "at least two units with enough observations are required"
        exit 2001
    }

    // grid of thresholds (q scale) and its reported scale (tau)
    tempname GR TAU
    if ("`grid'" != "") {
        local K : word count `grid'
        matrix `TAU' = J(1, `K', .)
        local k 0
        foreach g of local grid {
            local ++k
            matrix `TAU'[1, `k'] = `g'
        }
    }
    else {
        local K = `ngrid'
        matrix `TAU' = J(1, `K', .)
        forvalues k = 1/`K' {
            local pc = 100 * (`trim' + (1 - 2 * `trim') * (`k' - 1) / (`K' - 1))
            quietly _pctile `q' if `touse', percentiles(`pc')
            local v = r(r1)
            if ("`log'" != "") local v = exp(`v')
            matrix `TAU'[1, `k'] = `v'
        }
    }
    matrix `GR' = `TAU'
    forvalues k = 1/`K' {
        if ("`log'" != "") matrix `GR'[1, `k'] = ln(`TAU'[1, `k'])
    }
    // share above each grid point; drop points with < 1% on either side
    tempname KEEP
    matrix `KEEP' = J(1, `K', 1)
    local kk 0
    forvalues k = 1/`K' {
        quietly count if `touse' & `q' > `GR'[1, `k']
        local sh = r(N) / `nobs'
        if (`sh' < 0.01 | `sh' > 0.99) matrix `KEEP'[1, `k'] = 0
        else local ++kk
    }
    if (`kk' < `K') {
        if (`kk' < 2) {
            di as err "fewer than two grid values leave observations on both sides"
            exit 198
        }
        tempname G2 T2
        matrix `G2' = J(1, `kk', .)
        matrix `T2' = J(1, `kk', .)
        local j 0
        forvalues k = 1/`K' {
            if (`KEEP'[1, `k']) {
                local ++j
                matrix `G2'[1, `j'] = `GR'[1, `k']
                matrix `T2'[1, `j'] = `TAU'[1, `k']
            }
        }
        di as txt "(`=`K' - `kk'' grid values with less than 1% of observations on one side dropped)"
        matrix `GR' = `G2'
        matrix `TAU' = `T2'
        local K = `kk'
    }

    // ------------------------------------------------------------------
    // engine
    // ------------------------------------------------------------------
    tempname PNL
    matrix `PNL' = (`pj', `p1', `p2')
    local csn = ("`cs'" != "")
    quietly sort `gid' `tid'
    xtptcoint_csengine _xcs_run("`gid'", "`tid'", "`y'", "`base' `csv'", "`q'", "`iv'", "`touse'", "`ctouse'", "`GR'", `csn', "`PNL'", `reps', `wnum', "`LRI'", `mnum', `p')
    quietly sort `ivar' `tvar'

    tempname F RS NS TS BOOT PHI VPHI CD LRi LR
    matrix `F' = _xcs_F
    matrix `RS' = _xcs_RS
    matrix `NS' = _xcs_NS
    matrix `TS' = _xcs_tests
    matrix `BOOT' = _xcs_boot
    matrix `PHI' = _xcs_phi
    matrix `VPHI' = _xcs_Vphi
    matrix `CD' = _xcs_CD
    matrix `LRi' = _xcs_LRi
    matrix `LR' = _xcs_LR
    capture matrix drop _xcs_F _xcs_RS _xcs_NS _xcs_tests _xcs_boot _xcs_phi
    capture matrix drop _xcs_Vphi _xcs_CD _xcs_LRi _xcs_LR
    capture scalar drop _xcs_N _xcs_n

    // ------------------------------------------------------------------
    // display
    // ------------------------------------------------------------------
    local mlab = upper("`model'")
    if (`csn') local mlab "CS-`mlab'"
    local lagl "(`p',`p')"
    if (`csn' & `mnum' == 1) local lagl "(`p',`p',`p')"
    if (`mnum' == 2) local lagl " (p = `p')"
    local wl "iid"
    if (`wnum' == 2) local wl "by date"
    local qd "`threshold'"
    if ("`log'" != "") local qd "`threshold' > ln(tau)"
    else local qd "`threshold' > tau"
    local tlo : di %9.3g `TAU'[1, 1]
    local thi : di %9.3g `TAU'[1, `K']
    local tlo = strtrim("`tlo'")
    local thi = strtrim("`thi'")
    local hd "{hline 78}"
    di
    di as txt "{bf:Panel threshold tests} (Chudik, Mohaddes, Pesaran and Raissi 2017)"
    di as txt "`hd'"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res "`N'" as txt "   Obs: " as res "`nobs'" ///
        as txt "   T_i from " as res "`Tmin'" as txt " to " as res "`Tmax'"
    di as txt "Model          : " as res "`mlab'`lagl'" as txt ", eq. " ///
        as res cond(`mnum' == 1, cond(`csn', "(24)", "(22)"), cond(`csn', "(25)", "(23)"))
    di as txt "Dependent      : " as res "`ylab'" as txt "   regressors: " as res "`xlabs'"
    di as txt "Threshold terms: g1 = 1[`qd']; g2 = g1 x " ///
        cond("`interaction'" == "", "max(0, D.`threshold')", "`interaction'")
    di as txt "Grid           : " as res "`K'" as txt " values of tau from " ///
        as res "`tlo'" as txt " to " as res "`thi'"
    if (`reps' > 0) di as txt "p-values       : fixed-regressor wild bootstrap, " ///
        as res "`reps'" as txt " replications (`wl')"
    di as txt "`hd'"
    di as txt %-14s "Terms" %-6s "Test" %12s "Statistic" %8s "p" %8s "10%" ///
        %8s "5%" %8s "1%" %9s "tau-hat"
    di as txt "`hd'"
    local labs `""(a) g1 and g2" "(b) g1" "(c) g2""'
    forvalues j = 1/3 {
        if (`PNL'[1, `j'] == 0) continue
        local lab : word `j' of `labs'
        local sn "Sup"
        if (`j' == 1) local s1 "SupF"
        else local s1 "SupT"
        if (`j' == 1) local s2 "AveF"
        else local s2 "AveT"
        local kh = `TS'[`j', 5]
        local th = `TAU'[1, `kh']
        forvalues w = 1/2 {
            local st = `TS'[`j', 2 * `w' - 1]
            local pv = `TS'[`j', 2 * `w']
            local c0 = 5 + 3 * (`w' - 1)
            local stars ""
            if (`pv' < 0.10) local stars "*"
            if (`pv' < 0.05) local stars "**"
            if (`pv' < 0.01) local stars "***"
            local sl "`s1'"
            if (`w' == 2) local sl "`s2'"
            local l1 "`lab'"
            if (`w' == 2) local l1 ""
            di as txt %-14s "`l1'" %-6s "`sl'" as res %9.3f `st' as txt %-3s "`stars'" ///
                as res %8.3f `pv' %8.3f `TS'[`j', `c0' + 1] %8.3f `TS'[`j', `c0' + 2] ///
                %8.3f `TS'[`j', `c0' + 3] _c
            if (`w' == 1) di as res %9.3f `th'
            else di
        }
    }
    di as txt "`hd'"
    di as txt "Bootstrap p-values and critical values. *** p<0.01, ** p<0.05, * p<0.10."
    di as txt "tau-hat minimizes the residual sum of squares over the grid."

    // threshold coefficients at tau-hat and CD
    di
    di as txt "{bf:Threshold coefficients at tau-hat} (filtered pooled estimator)"
    di as txt "{hline 70}"
    di as txt %-14s "Terms" %-8s "Coef." %12s "Estimate" %12s "Std. err." %10s "t" ///
        %8s "tau" %6s "CD"
    di as txt "{hline 70}"
    local cn `""g1" "g2" "g1" "g2""'
    local pn `""(a) g1 and g2" "" "(b) g1" "(c) g2""'
    forvalues c = 1/4 {
        local j = cond(`c' <= 2, 1, `c' - 1)
        if (`PNL'[1, `j'] == 0) continue
        local b = `PHI'[1, `c']
        local s = sqrt(`VPHI'[`c', `c'])
        local nm : word `c' of `cn'
        local pl : word `c' of `pn'
        local kh = `TS'[`j', 5]
        if (`c' != 2) {
            di as txt %-14s "`pl'" %-8s "`nm'" as res %12.4f `b' %12.4f `s' %10.2f `b' / `s' ///
                %8.3f `TAU'[1, `kh'] %6.2f `CD'[`j', 1]
        }
        else {
            di as txt %-14s "`pl'" %-8s "`nm'" as res %12.4f `b' %12.4f `s' %10.2f `b' / `s'
        }
    }
    di as txt "{hline 70}"
    di as txt "Std. errors conditional on tau-hat. CD: Pesaran (2015) statistic of the"
    di as txt "residuals (N(0,1) under weak dependence); linear model: " ///
        as res %5.2f `CD'[4, 1]

    // long-run effects
    di
    di as txt "{bf:Mean group long-run effects} (CMPR Table 8; Pesaran and Smith 1995)"
    di as txt "{hline 70}"
    di as txt %-20s "Regressor" %25s "With threshold terms" %25s "Without"
    di as txt %-20s "" %12s "MG" %13s "Std. err." %12s "MG" %13s "Std. err."
    di as txt "{hline 70}"
    local j 0
    foreach v of local xlabs {
        local ++j
        local b1 = `LR'[`j', 1]
        local s1 = `LR'[`j', 2]
        local b2 = `LR'[`j', 4]
        local s2 = `LR'[`j', 5]
        di as txt %-20s abbrev("`v'", 20) as res %12.4f `b1' %13.4f `s1' %12.4f `b2' %13.4f `s2'
    }
    di as txt "{hline 70}"
    if (`mnum' == 1) di as txt "ARDL: theta_i = sum(beta_il) / (1 - sum(lambda_il)) for each unit."
    else di as txt "DL: theta_i is the coefficient of the regressor in each unit."
    di as txt "Std. err. = sd(theta_i)/sqrt(N). With threshold terms: model of the first test."

    // ------------------------------------------------------------------
    // stored results
    // ------------------------------------------------------------------
    tempname bb VV
    local cnames ""
    local idx ""
    if (`pj') {
        local cnames "joint:g1 joint:g2"
        local idx "1 2"
    }
    if (`p1') {
        local cnames "`cnames' g1:g1"
        local idx "`idx' 3"
    }
    if (`p2') {
        local cnames "`cnames' g2:g2"
        local idx "`idx' 4"
    }
    local nb : word count `idx'
    matrix `bb' = J(1, `nb', .)
    matrix `VV' = J(`nb', `nb', 0)
    local r 0
    foreach i of local idx {
        local ++r
        matrix `bb'[1, `r'] = `PHI'[1, `i']
        local c 0
        foreach k of local idx {
            local ++c
            matrix `VV'[`r', `c'] = `VPHI'[`i', `k']
        }
    }
    matrix colnames `bb' = `cnames'
    matrix colnames `VV' = `cnames'
    matrix rownames `VV' = `cnames'

    // grid results: tau, F for the three tests, RSS_u
    tempname FG
    matrix `FG' = (`TAU'', `F', `RS')
    matrix colnames `FG' = tau F_joint F_g1 F_g2 RSS_joint RSS_g1 RSS_g2
    matrix colnames `TS' = sup p_sup ave p_ave k_hat cv10_sup cv5_sup cv1_sup ///
        cv10_ave cv5_ave cv1_ave cd
    matrix rownames `TS' = joint g1 g2
    matrix colnames `BOOT' = sup_joint ave_joint sup_g1 ave_g1 sup_g2 ave_g2
    matrix rownames `LR' = `xlabs'
    matrix colnames `LR' = mg_thr se_thr N_thr mg_lin se_lin N_lin
    matrix colnames `CD' = CD p
    matrix rownames `CD' = joint g1 g2 linear

    // data for the regime graph: unit, time, q
    tempname QD
    quietly {
        preserve
        keep if `touse'
        mkmat `gid' `tvar' `q', matrix(`QD')
        restore
    }
    matrix colnames `QD' = unit time q

    ereturn post `bb' `VV', esample(`touse') obs(`nobs')
    ereturn scalar N_g = `N'
    ereturn scalar Tmin = `Tmin'
    ereturn scalar Tmax = `Tmax'
    ereturn scalar lags = `p'
    ereturn scalar reps = `reps'
    ereturn scalar n_grid = `K'
    ereturn scalar cs = `csn'
    forvalues j = 1/3 {
        local tn : word `j' of joint g1 g2
        if (`PNL'[1, `j'] == 0) continue
        local kh = `TS'[`j', 5]
        ereturn scalar tau_`tn' = `TAU'[1, `kh']
        ereturn scalar sup_`tn' = `TS'[`j', 1]
        ereturn scalar p_sup_`tn' = `TS'[`j', 2]
        ereturn scalar ave_`tn' = `TS'[`j', 3]
        ereturn scalar p_ave_`tn' = `TS'[`j', 4]
        ereturn scalar cd_`tn' = `CD'[`j', 1]
    }
    ereturn scalar cd_lin = `CD'[4, 1]
    ereturn matrix stats = `TS'
    ereturn matrix grid = `FG'
    if (`reps' > 0) ereturn matrix boot = `BOOT'
    ereturn matrix lr = `LR'
    ereturn matrix lr_units = `LRi'
    ereturn matrix cd = `CD'
    ereturn matrix qdata = `QD'
    ereturn local model "`mlab'"
    ereturn local depvar "`ylab'"
    ereturn local indepvars "`xlabs'"
    ereturn local thvar "`threshold'"
    ereturn local log "`log'"
    ereturn local tests "`tests'"
    ereturn local wild "`wild'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local title "Panel threshold tests in `mlab' models"
    ereturn local cmdline "xtptcoint csardl `0'"
    ereturn local estat_cmd "xtptcoint_estat"
    ereturn local cmd "xtptcoint_csardl"
    global XPCL_method "csardl"

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        _xtptcointplot_cs `types', name(`name') export(`"`export'"')
    }
end
