*===================================================================================*
* Ado-file:     regfeppml - Poisson pseudo-maximum likelihood with high-dimensional
*               fixed effects, backed by the regfe Rust IRLS engine.
* Author:       Weiwei Zheng
* Version:      2.2.0
* Date:         2026-12-24
* E-mail:       vivid_zheng@126.com
* Homepage:     http://weiweizheng.eu.org
* Copyright:    ETASeminar Since 2026
* Description:  PPML (Poisson pseudo-maximum likelihood) with any number of
*               high-dimensional fixed effects, estimated by IRLS. Each IRLS
*               iteration absorbs the fixed effects with the same Rust-native
*               engine as regfe, which is an order of magnitude faster than
*               reghdfe on large panels. Supports exposure()/offset(),
*               robust and (multiway) cluster inference.
*===================================================================================*

program define regfeppml, eclass
    if c(stata_version) >= 19 version 19
    else version 16
    syntax [anything(name=vlist)] [if] [in] [aw fw pw iw], ///
        [ABSorb(string asis) CLUSter(string) VCE(string) Level(integer 95) ///
         EXPOsure(varname) OFFSET(varname) RESIDuals(name) ///
         TOLerance(real 1e-8) ITERate(integer 100) *]

    // ---- replay ---------------------------------------------------------
    if trim("`vlist'") == "" {
        if `"`e(cmd)'"' != "regfeppml" error 301
        _regfeppml_header
        _regfeppml_display, level(`level')
        exit
    }

    // ---- split depvar / regressors -------------------------------------
    gettoken depvar vlist : vlist
    confirm variable `depvar'
    local indepvars `vlist'

    if `"`options'"' != "" {
        di as error `"regfeppml: option `options' not supported"'
        exit 198
    }

    // ---- cluster / vce --------------------------------------------------
    local clustervars "`cluster'"
    local vce_code 0
    local vce_text = lower(trim("`vce'"))
    if "`clustervars'" == "" & strpos("`vce_text'", "cluster") == 1 {
        local clustervars = trim(substr("`vce_text'", 8, .))
        local vce_text "cluster"
    }
    if "`clustervars'" != "" {
        local vce_code 2
    }
    else if inlist("`vce_text'", "robust", "hc1") {
        local vce_code 1
    }
    else if inlist("`vce_text'", "unadjusted", "ols", "iid", "") {
        local vce_code 0
        if "`weight'" == "pweight" & "`vce_text'" == "" local vce_code 1
    }
    else {
        di as error "regfeppml: vce() must be unadjusted, robust, or cluster clustervars"
        exit 198
    }

    // ---- base sample ----------------------------------------------------
    if `iterate' < 1 | `iterate' >= . | `tolerance' <= 0 | `tolerance' >= . {
        di as error "iterate() and tolerance() must be positive and finite"
        exit 198
    }
    tempvar touse
    mark `touse' `if' `in'

    // ---- expand factor variables ----------------------------------------
    local indepvars `vlist'
    local fv_plugin "`indepvars'"
    if trim("`indepvars'") != "" {
        quietly fvexpand `indepvars' if `touse'
        local fvterms `"`r(varlist)'"'
        local indepvars ""
        local fv_plugin ""
        foreach v of local fvterms {
            tempvar fvtmp
            quietly generate double `fvtmp' = `v' if `touse'
            quietly count if !missing(`fvtmp') & `fvtmp' != 0
            if r(N) > 0 {
                local indepvars "`indepvars' `v'"
                local fv_plugin "`fv_plugin' `fvtmp'"
            }
        }
    }

    // ---- encode fixed effects -------------------------------------------
    local feterms `absorb'
    local fe_names ""
    local d = 0
    foreach term of local feterms {
        local ++d
        local t = trim("`term'")
        local eqpos = strpos("`t'", "=")
        if `eqpos' > 0 local t = substr("`t'", `eqpos' + 1, .)
        local t_clean = subinstr("`t'", "i.", "", .)
        if strpos("`t'", "#c.") {
            di as error "regfeppml: absorbed slopes (g#c.z) are not supported in PPML"
            exit 198
        }
        local t_clean = subinstr("`t_clean'", "c.", "", .)
        if strpos("`t_clean'", "#") {
            local parts : subinstr local t_clean "#" " ", all
            foreach p of local parts {
                capture confirm variable `p'
                if _rc {
                    di as error "regfeppml: variable `p' in absorbed term `term' not found"
                    exit 111
                }
                capture confirm numeric variable `p'
                if _rc {
                    di as error "regfeppml: absorbed interaction `term' must use numeric variables"
                    exit 198
                }
            }
            tempvar fe_`d'
            quietly egen long `fe_`d'' = group(`parts')
            local fe_names "`fe_names' `fe_`d''"
        }
        else {
            capture confirm variable `t_clean'
            if _rc {
                di as error "regfeppml: variable `t_clean' in absorb() not found"
                exit 111
            }
            capture confirm numeric variable `t_clean'
            if _rc {
                tempvar fe_`d'
                quietly egen long `fe_`d'' = group(`t_clean')
                local fe_names "`fe_names' `fe_`d''"
            }
            else {
                local fe_names "`fe_names' `t_clean'"
            }
        }
    }
    local nfe : word count `fe_names'

    // ---- weights --------------------------------------------------------
    local plugin_weight ""
    if "`weight'" != "" {
        local wvar = trim(subinstr("`exp'", "=", "", 1))
        capture confirm numeric variable `wvar'
        if _rc {
            tempvar wcol
            quietly generate double `wcol' = `wvar'
            local wvar `wcol'
        }
        local plugin_weight "`wvar'"
    }

    // ---- exposure / offset ----------------------------------------------
    if "`offset'" != "" & "`exposure'" != "" {
        di as error "specify only one of offset() and exposure()"
        exit 198
    }
    local offset_p ""
    if "`exposure'" != "" {
        capture confirm numeric variable `exposure'
        if _rc {
            di as error "regfeppml: exposure() must be a numeric variable"
            exit 198
        }
        quietly count if `touse' & `exposure' <= 0
        if r(N) {
            di as error "exposure() must be positive"
            exit 459
        }
        tempvar offcol
        quietly gen double `offcol' = ln(`exposure')
        local offset_p "`offcol'"
    }
    if "`offset'" != "" {
        capture confirm numeric variable `offset'
        if _rc {
            di as error "regfeppml: offset() must be a numeric variable"
            exit 198
        }
        local offset_p "`offset'"
    }

    // ---- encode string cluster variables --------------------------------
    local cl_names ""
    if "`clustervars'" != "" {
        local cd = 0
        foreach cv of local clustervars {
            local ++cd
            capture confirm numeric variable `cv'
            if _rc {
                tempvar cl_`cd'
                quietly egen long `cl_`cd'' = group(`cv')
                local cl_names "`cl_names' `cl_`cd''"
            }
            else {
                local cl_names "`cl_names' `cv'"
            }
        }
    }

    // ---- complete the estimation sample --------------------------------
    quietly markout `touse' `depvar' `fv_plugin' `fe_names' `cl_names' `plugin_weight' `offset_p', strok
    if "`plugin_weight'" != "" {
        quietly count if `touse' & (`plugin_weight' < 0 | ("`weight'" == "fweight" & `plugin_weight' != floor(`plugin_weight')))
        if r(N) {
            di as error "weights must be nonnegative and frequency weights must be integers"
            exit 401
        }
        quietly replace `touse' = 0 if `plugin_weight' == 0
    }
    quietly count if `touse' & `depvar' < 0
    if r(N) {
        di as error "negative outcomes are invalid"
        exit 459
    }
    quietly count if `touse'
    local n_used = r(N)
    if `n_used' == 0 {
        di as error "regfeppml: no observations"
        exit 2000
    }
    local k : word count `indepvars'
    local ncl : word count `cl_names'
    if "`ncl'" == "" local ncl = 0

    // ---- plugin varlist -------------------------------------------------
    local plugin_varlist "`depvar' `fv_plugin' `fe_names' `cl_names' `plugin_weight' `offset_p'"
    local has_weight = cond("`plugin_weight'" == "", 0, 1)
    local has_offset = cond("`offset_p'" == "", 0, 1)
    local want_resid = cond("`residuals'" == "", 0, 1)
    if `want_resid' {
        confirm new variable `residuals'
        tempvar residout
        quietly generate double `residout' = .
        local plugin_varlist "`plugin_varlist' `residout'"
    }
    local plugin_varlist "`plugin_varlist' `touse'"
    local touse_pos = 2 + `k' + `nfe' + `ncl' + `has_weight' + `has_offset' + `want_resid'

    // ---- load and call the plugin --------------------------------------
    capture program list regfe_plugin
    if _rc {
        regfe_load
        local plugin_path `"`r(plugin_path)'"'
        if `"`plugin_path'"' == "" {
            di as error "regfeppml: could not locate the native plugin"
            exit 601
        }
        capture program drop regfe_plugin
        capture program regfe_plugin, plugin using(`"`plugin_path'"')
        if _rc & _rc != 110 {
            di as error "regfeppml: failed to load native plugin"
            exit 601
        }
    }

    scalar regfe_n = `n_used'
    scalar regfe_k = `k'
    scalar regfe_nfe = `nfe'
    scalar regfe_ncl = `ncl'
    scalar regfe_tol = `tolerance'
    scalar regfe_maxiter = `iterate'
    scalar regfe_vce = `vce_code'
    scalar regfe_has_weight = `has_weight'
    scalar regfe_has_offset = `has_offset'
    scalar regfe_want_resid = `want_resid'
    scalar regfe_touse_pos = `touse_pos'

    matrix regfe_b = J(1, `k', 0)
    scalar regfe_freq = ("`weight'" == "fweight")
    matrix regfe_Vcons = J(1, `k', 0)
    matrix regfe_V = J(`k', `k', 0)

    global regfe_op "ppml"
    global regfe_plugin_rc ""
    plugin call regfe_plugin `plugin_varlist' if `touse', ppml
    if "$regfe_plugin_rc" != "0" {
        di as error "regfeppml: native plugin failed (rc=$regfe_plugin_rc)"
        exit 2001
    }

    if scalar(regfe_converged) != 1 {
        di as error "regfeppml: convergence not achieved"
        exit 430
    }
    local n_final = regfe_n_final
    if `n_final' < 1 local n_final = `n_used'

    // ---- post results ---------------------------------------------------
    _regfeppml_post, depvar(`depvar') indepvars(`indepvars') n(`n_final') k(`k') ///
        vce_code(`vce_code') clustervars(`clustervars') feterms(`feterms') ///
        touse(`touse') level(`level')

    ereturn repost, esample(`touse')
    ereturn scalar converged = 1
    ereturn local offset "`offset'"
    ereturn local exposure "`exposure'"
    if `want_resid' {
        quietly rename `residout' `residuals'
        quietly label variable `residuals' "residuals"
    }

    _regfeppml_header
    _regfeppml_display, level(`level')
end


*===================================================================================*
* Post a regfeppml-compatible e() set.
*===================================================================================*
program define _regfeppml_post, eclass
    if c(stata_version) >= 19 version 19
    else version 16
    syntax , DEPvar(name) INDEPvars(string) N(integer) K(integer) ///
        VCE_code(integer) [CLUSTervars(string) FETERMS(string) ///
        TOUse(name) Level(integer 95)]

    local coefnames "`indepvars'"
    tempname b V
    matrix `b' = regfe_b
    matrix `V' = regfe_V
    * Add the intercept when there are no fixed effects to absorb it.
    local nfe = wordcount("`feterms'")
    if `nfe' == 0 {
        local coefnames "`coefnames' _cons"
        matrix `b' = (`b', regfe_cons)
        matrix `V' = (`V' \ regfe_Vcons), (regfe_Vcons' \ regfe_cons_se^2)
    }
    matrix colnames `b' = `coefnames'
    matrix colnames `V' = `coefnames'
    matrix rownames `V' = `coefnames'

    local nobs = `n'
    ereturn post `b' `V', depname(`depvar') obs(`nobs')

    ereturn scalar N = `nobs'
    ereturn scalar df_m = `k'
    * Wald chi2 for the slope coefficients (b' V^-1 b).
    tempname wb wv wi ww
    matrix `wb' = e(b)
    matrix `wv' = e(V)
    capt matrix `wi' = invsym(`wv'[1..`k', 1..`k'])
    if _rc == 0 & `k' > 0 {
        matrix `ww' = `wb'[1, 1..`k'] * `wi' * `wb'[1, 1..`k']'
        ereturn scalar chi2 = `ww'[1,1]
        ereturn scalar p = chi2tail(`k', `ww'[1,1])
    }
    ereturn scalar ll = regfe_loglik
    ereturn scalar deviance = regfe_deviance
    ereturn scalar regfe_iters = regfe_iters
    ereturn scalar regfe_converged = regfe_converged

    ereturn local cmd "regfeppml"
    ereturn local regfe_version "2.2.0"
    ereturn local depvar "`depvar'"
    ereturn local indepvars "`indepvars'"
    ereturn local model "ppml"
    ereturn local title "HDFE PPML regression"
    ereturn local predict "regfe_p"
    ereturn local regfe_method "poisson"

    if `vce_code' == 2 ereturn local vce "cluster"
    else if `vce_code' == 1 ereturn local vce "robust"
    else ereturn local vce "unadjusted"
    if `vce_code' == 1 | `vce_code' == 2 {
        ereturn local vcetype "Robust"
        ereturn local title3 "Statistics robust to heteroskedasticity"
    }

    local absvars_clean = subinstr("`feterms'", "i.", "", .)
    ereturn local absvars "`absvars_clean'"
    ereturn scalar N_hdfe = wordcount("`feterms'")

    if `vce_code' == 2 {
        local counter = 0
        local minc .
        foreach cv of local clustervars {
            local ++counter
            quietly levelsof `cv' if `touse', local(lv)
            local ng : word count `lv'
            ereturn scalar N_clust`counter' = `ng'
            ereturn local clustvar`counter' "`cv'"
            if `ng' < `minc' local minc = `ng'
        }
        ereturn scalar N_clustervars = `counter'
        ereturn scalar N_clust = `minc'
        ereturn local clustvar "`clustervars'"
    }
end


*===================================================================================*
* Print the estimation header.
*===================================================================================*
program define _regfeppml_header
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit
    local acc "failed"
    if e(regfe_converged) == 1 local acc "passed"
    di as txt "IRLS solver: " as res "`e(regfe_method)'" ///
        as txt "   Accuracy check: " as res "`acc'"
    di as txt "(IRLS converged in " as res e(regfe_iters) as txt " iterations)"
    di
    local title "`e(title)'"
    local title3 "`e(title3)'"
    local nh = e(N_hdfe)
    if `nh' == 0 local nh = 1
    local gword "groups"
    if `nh' == 1 local gword "group"
    local ncl = 0
    capture local ncl = e(N_clustervars)
    if `ncl' == . local ncl = 0
    local first = 5 - `ncl'
    if `first' < 3 local first = 3
    di as txt "`title'" _col(51) as txt "Number of obs" ///
        _col(67) as txt "= " as res %10.0fc e(N)
    di as txt "Absorbing `nh' HDFE `gword'" _col(51) as txt "Wald chi2(" ///
        as res %4.0f e(df_m) as txt ")" _col(67) as txt "= " as res %10.2f e(chi2)
    di as txt "`title3'" _col(51) as txt "Prob > chi2" ///
        _col(67) as txt "= " as res %10.4f e(p)
    forvalues r = 3/5 {
        local rlab ""
        local rval .
        if `r' == 3 {
            local rlab "Log-likelihood"
            local rval = e(ll)
        }
        if `r' == 4 {
            local rlab "Deviance"
            local rval = e(deviance)
        }
        if `r' == 5 {
            local rlab "AIC"
            local rval = -2*e(ll) + 2*e(df_m)
        }
        local ci = `r' - `first' + 1
        if `ncl' > 0 & `ci' >= 1 & `ci' <= `ncl' {
            local cv "`e(clustvar`ci')'"
            local num = e(N_clust`ci')
            di as txt "Number of clusters (" as res "`cv'" as txt ")" ///
                _col(30) as txt "= " as res %10.0fc `num' ///
                _col(51) as txt "`rlab'" _col(67) as txt "= " as res %10.4f `rval'
        }
        else {
            di _col(51) as txt "`rlab'" _col(67) as txt "= " as res %10.4f `rval'
        }
    }
    di
end


program define _regfeppml_display
    if c(stata_version) >= 19 version 19
    else version 16
    syntax [, Level(integer 95)]
    ereturn display, level(`level')
end
