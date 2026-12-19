*! _xtpsvarcsd_tvp 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_tvp, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=1) [if] [in] [, Lags(integer 1) noCONStant Method(string) HYPer(numlist min=9 max=9) ///
        OPTimize MAXITer(integer 500) ARCH(numlist min=2 max=2 >=0) PRIORmean(real 1) DRaws(integer 2000) BUrn(integer 1000) ///
        THIN(integer 2) STep(integer 10) SHOCKUnit(string) FOREcast(integer 0) HOLDout(integer 0) Level(real 68) ///
        SEED(string) IRFtable noTABle noDOTS IRFSAVing(string asis)]
    _xtpsvarcsd_tools load tvp
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = "`constant'" == ""
    local method = lower("`method'")
    if ("`method'" == "") local method gibbs
    if (!inlist("`method'", "gibbs", "eb")) {
        di as err "method() must be gibbs or eb"
        exit 198
    }
    if ("`hyper'" == "") local hyper .2 .05 .2 1 .5 10 .95 .1 .9
    tempname hy
    mata: st_matrix("`hy'", strtoreal(tokens("`hyper'")))
    forvalues j = 1/9 {
        if (`hy'[1, `j'] < 0 | (inlist(`j', 1, 2, 3, 5, 6, 8) & `hy'[1, `j'] == 0)) {
            di as err "hyper() values must be positive"
            exit 198
        }
    }
    if (`hy'[1, 7] > 1) {
        di as err "the seventh element of hyper(), the autoregressive coefficient, cannot exceed 1"
        exit 198
    }
    if ("`optimize'" != "" & "`method'" != "eb") {
        di as err "optimize requires method(eb)"
        exit 198
    }
    if ("`arch'" == "") local arch 0 `=`hy'[1, 8]'
    tokenize `arch'
    if (`1' > 1) {
        di as err "the first element of arch() cannot exceed 1"
        exit 198
    }
    if (`1' == 0 & `2' == 0) {
        di as err "arch() cannot be 0 0"
        exit 198
    }
    if (`draws' < 10 | `burn' < 0 | `thin' < 1 | floor(`draws' / `thin') < 10) {
        di as err "draws()/thin() must leave at least 10 draws"
        exit 198
    }
    if (`holdout' > 0 & `forecast' == 0) local forecast `holdout'
    _xtpsvarcsd_tools shk "`shockunit'" `iv' `touse'
    local shk = r(shk)
    if ("`seed'" != "") set seed `seed'
    sum `tv' if `touse', meanonly
    local tmax = r(max)
    if ("`dots'" == "") {
        if ("`method'" == "gibbs") di as txt "Gibbs sampler (" as res `burn' as txt " + " as res `draws' as txt " draws)"
        else di as txt "Empirical Bayes" _continue
        if ("`method'" == "eb") di as txt cond("`optimize'" != "", ": searching for the hyperparameters", "")
    }
    tsrevar `varlist'
    mata: _xpsv_tvp_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `det', `="`method'" == "eb"', st_matrix("`hy'"), `="`optimize'" != ""', `maxiter', (`1', `2'), `priormean', `draws', `burn', `thin', `step', `forecast', `level', `shk', `="`dots'" == ""', `holdout')
    tempname TH HY BB BU SU SN HH ids IRF TP AC FC
    matrix `TH' = r(theta)
    matrix `HY' = r(hyper)
    matrix `BB' = r(bbar)
    matrix `BU' = r(bunits)
    matrix `SU' = r(sdunits)
    matrix `SN' = r(SigmaN)
    matrix `HH' = r(H)
    matrix `ids' = r(ids)
    foreach s in N_g T k kept irfdraws {
        local `s' = r(`s')
    }
    local lpd .
    if ("`method'" == "eb") local lpd = r(lpd)
    local conv .
    if ("`optimize'" != "") local conv = r(converged)
    if (`forecast' > 0) {
        matrix `TP' = r(turning)
        if (`holdout' > 0) matrix `AC' = r(accuracy)
        mata: _xpsb_ftomat("`FC'")
    }
    _xtpsvarcsd_tools names `varlist'
    local eqs "`r(eqs)'"
    local G : word count `varlist'
    _xtpsvarcsd_tools unames `varlist', ids(`ids') ivar(`iv')
    local nm `"`r(names)'"'
    local units `"`r(units)'"'
    local mt = cond("`method'" == "gibbs", "hierarchical, Gibbs sampler", "empirical Bayes")
    local l1 = cond(`lpd' < ., strtrim(string(`lpd', "%12.2f")), "-")
    _xtpsvarcsd_tools head, title("Bayesian panel VAR with time-varying coefficients") cite("Canova and Ciccarelli (2004)") ///
        sub("Estimation: `mt'") ///
        left("Units=`N_g'" "Periods used=`T'" "Variables per unit=`G'" "Lags=`lags'") ///
        right("Coefs. per equation=`k'" "Log pred. density=`l1'" "Draws kept=`kept'" "Credible level=`level'%")
    if (`conv' == 0) di as txt "Note: the search for the hyperparameters stopped at maxiter()."
    if ("`table'" == "") {
        * average unit, own lags: the first G rows of each lag block
        tempname B S P
        local xn
        forvalues h = 1/`lags' {
            foreach e of local eqs {
                local L = cond(`h' == 1, "L", "L`h'")
                local xn `xn' `L'.`e'
            }
        }
        mata: _xpsb_owntab("`BB'", `k', `G', `N_g', `lags', "`B'", "`S'", "`P'")
        di
        di as txt "{bf:Coefficients of the average unit on its own lags, end of the sample}"
        mata: _xpsv_eqtab("`B'", "`S'", "`P'", "`eqs'", "`xn'", "Regressor", 4)
        di as txt "Equations in columns, posterior standard deviations in parentheses."
        di
        di as txt "{bf:Prior values}"
        di as txt "{hline 78}"
        local h1 "Tightness, unit part"
        local h2 "Tightness, time part"
        local h3 "Tightness, mean"
        local h4 "Lag decay"
        local h5 "Lags of other units"
        local h6 "Exogenous terms"
        local h7 "AR of the time part"
        local h8 "Time variation"
        local h9 "Share, unit part"
        forvalues i = 1(2)9 {
            di as txt "`h`i''" _col(26) as res %9.4f `HY'[1, `i'] _continue
            if (`i' < 9) di as txt _col(43) "`h`=`i' + 1''" _col(70) as res %9.4f `HY'[1, `i' + 1] _continue
            di
        }
        di as txt "{hline 78}"
    }
    if (`forecast' > 0) _xtpsvarcsd_tools fctab `FC' `TP' `"`units'"' "`eqs'" `forecast'
    if (`holdout' > 0) _xtpsvarcsd_tools actab `AC' "`eqs'"
    _xtpsvarcsd_tools bigirf `IRF', names(`nm') step(`step') level(`level') `irftable' saving(`irfsaving') ivar(`iv')
    local kept_irf = r(kept)
    matrix colnames `TH' = index time mean sd median lo hi
    matrix colnames `BB' = mean sd median lo hi
    matrix colnames `HY' = t_alpha t_theta t_mean decay others exog rho timevar firstlag
    capture matrix rownames `HH' = `eqs'
    capture matrix colnames `HH' = `eqs'
    capture matrix rownames `SN' = `units'
    capture matrix colnames `SN' = `units'
    ereturn post, esample(`touse')
    if (`kept_irf') ereturn matrix irf = `IRF'
    ereturn matrix theta = `TH'
    ereturn matrix hyper = `HY'
    ereturn matrix b_average = `BB'
    ereturn matrix b_units = `BU'
    ereturn matrix sd_units = `SU'
    ereturn matrix Sigma_units = `SN'
    ereturn matrix H = `HH'
    ereturn matrix ids = `ids'
    if (`forecast' > 0) {
        matrix colnames `FC' = unit variable step mean sd median lo hi actual
        matrix colnames `TP' = unit variable step p_down p_up
        ereturn matrix forecast = `FC'
        ereturn matrix turning = `TP'
        if (`holdout' > 0) {
            matrix colnames `AC' = variable step rmse mad theilu
            ereturn matrix accuracy = `AC'
        }
    }
    foreach e of local eqs {
        local tn `tn' L.`e':`e'
    }
    ereturn scalar N_g = `N_g'
    ereturn scalar T = `T'
    if (`lpd' < .) ereturn scalar lpd = `lpd'
    ereturn scalar lags = `lags'
    ereturn scalar step = `step'
    ereturn scalar level = `level'
    ereturn scalar draws = `kept'
    ereturn scalar shk = `shk'
    ereturn scalar horizon = `forecast'
    ereturn scalar holdout = `holdout'
    ereturn scalar delta = `dl'
    ereturn scalar origin = `tmax' - `holdout' * `dl'
    ereturn local varnames "`eqs'"
    ereturn local method "`method'"
    ereturn local indexnames `"`tn'"'
    ereturn local shocknames `"`nm'"'
    ereturn local respnames `"`nm'"'
    ereturn local units `"`units'"'
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local title "Panel VAR with time-varying coefficients (Canova and Ciccarelli 2004)"
    ereturn local subcmd "tvp"
    ereturn local cmd "xtpsvarcsd"
end
