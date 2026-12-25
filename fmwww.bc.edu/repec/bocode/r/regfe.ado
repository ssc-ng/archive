*===================================================================================*
* Ado-file:     regfe - Independent high-dimensional fixed-effects estimator
* Author:       Weiwei Zheng
* Version:      2.2.0
* Date:         2026-12-24
* E-mail:       vivid_zheng@126.com
* Homepage:     http://weiweizheng.eu.org
* Copyright:    ETASeminar Since 2026
* Description:  OLS with any number of high-dimensional fixed effects, backed by an
*               independent Rust native plugin (regfe_rust). No run-time dependency on
*               reghdfe, fereg or xhdfe: the numerical engine is written from scratch and
*               integrates their strengths:
*                 - reghdfe: alternating-projections absorption, DoF/singleton/multiway
*                   cluster conventions, reghdfe-compatible e() contract;
*                 - xhdfe:   parallel Gauss-Seidel sweeps with Irons-Tuck acceleration;
*                 - fereg:   Krylov escalation (preconditioned CG on the FE normal
*                   equations) for hard, high-degree graphs where MAP stalls.
*===================================================================================*

program define regfe, eclass
    if c(stata_version) >= 19 version 19
    else version 16
    syntax [anything(name=vlist)] [if] [in] [aw fw pw iw], ///
        [ABSorb(string asis) CLUSter(string) VCE(string) Level(integer 95) ///
         KEEPsingletons NOCONstant RESIDuals(name) ///
         TOLerance(real 1e-8) ITERate(integer 16000) ///
         TIMEvar(varname) WILD(integer 0) SEED(integer 20260101) ///
         WILDTEST(string) WILDCI(string) LATitude(varname) LONGitude(varname) ///
         UNIT(string) PANELvar(varname) ///
         TIMEBand(real -1) ///
         TIMEIT ///
         NOOMITTED *]

    // ---- replay ---------------------------------------------------------
    if trim("`vlist'") == "" {
        if `"`e(cmd)'"' != "regfe" error 301
        _regfe_header
        _regfe_display, level(`level')
        _regfe_footnote
        exit
    }

    // ---- split depvar / regressors -------------------------------------
    capture scalar drop regfe_elapsed_time
    gettoken depvar vlist : vlist
    confirm variable `depvar'
    local indepvars `vlist'

    // ---- unsupported features (clear errors) ---------------------------
    if `"`options'"' != "" {
        di as error `"regfe: option `options' not supported"'
        exit 198
    }

    // ---- cluster / vce (parsed early so `touse' can be built) -----------
    local clustervars "`cluster'"
    local vce_code 0
    local vce_lag -1
    local panel_hac 0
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
        // pweights default to robust VCE (reghdfe convention)
        if "`weight'" == "pweight" & "`vce_text'" == "" local vce_code 1
    }
    else if strpos("`vce_text'", "hac") == 1 | strpos("`vce_text'", "nw") == 1 ///
        | strpos("`vce_text'", "newey") == 1 {
        local vce_code 3
        local rest = "`vce_text'"
        if strpos("`rest'", "panel") {
            local panel_hac 1
            local rest = subinstr("`rest'", "panel", " ", .)
            if "`panelvar'" == "" {
                di as error "regfe: vce(hac panel) requires panelvar()"
                exit 198
            }
        }
        foreach tok in hac nw newey-west newey bartlett {
            local rest = subinstr("`rest'", "`tok'", " ", .)
        }
        local rest = trim(itrim("`rest'"))
        if "`rest'" != "" {
            capture confirm number `rest'
            if _rc {
                di as error "regfe: vce(hac) accepts at most one lag length"
                exit 198
            }
            local vce_lag = `rest'
        }
    }
    else if strpos("`vce_text'", "dk") == 1 | strpos("`vce_text'", "driscoll") == 1 {
        local vce_code 4
        local rest = "`vce_text'"
        foreach tok in driscoll-kraay driscoll kraay dk {
            local rest = subinstr("`rest'", "`tok'", " ", .)
        }
        local rest = trim(itrim("`rest'"))
        if "`rest'" != "" {
            capture confirm number `rest'
            if _rc {
                di as error "regfe: vce(dk) accepts at most one lag length"
                exit 198
            }
            local vce_lag = `rest'
        }
    }
    else if strpos("`vce_text'", "conley") == 1 {
        local vce_code 5
        local rest = "`vce_text'"
        local rest = subinstr("`rest'", "conley", " ", .)
        local rest = trim(itrim("`rest'"))
        if "`rest'" != "" {
            capture confirm number `rest'
            if _rc {
                di as error "regfe: vce(conley) accepts at most one bandwidth"
                exit 198
            }
            local vce_lag = `rest'
        }
        if "`latitude'" == "" | "`longitude'" == "" {
            di as error "regfe: vce(conley) requires latitude() and longitude()"
            exit 198
        }
        capture confirm numeric variable `latitude'
        if _rc {
            di as error "regfe: latitude() must be a numeric variable"
            exit 198
        }
        capture confirm numeric variable `longitude'
        if _rc {
            di as error "regfe: longitude() must be a numeric variable"
            exit 198
        }
        if "`unit'" == "" local unit "km"
        if !inlist("`unit'", "km", "miles") {
            di as error "regfe: unit() must be km or miles"
            exit 198
        }
        if `timeband' > 0 {
            if "`timevar'" == "" {
                di as error "regfe: timeband() requires time() for space-time Conley SE"
                exit 198
            }
            local spacetime 1
        }
    }
    else {
        di as error "regfe: vce() must be unadjusted, robust, cluster clustervars, hac, dk, or conley"
        exit 198
    }
    if inlist(`vce_code', 3, 4) & "`timevar'" == "" {
        di as error "regfe: vce(hac) and vce(dk) require the time() option"
        exit 198
    }
    local ncl : word count `clustervars'
    if `wild' > 0 & `vce_code' != 2 {
        di as error "regfe: wild() requires cluster-robust inference"
        exit 198
    }
    if "`wildtest'" != "" & `wild' == 0 {
        di as error "regfe: wildtest() requires wild(#)"
        exit 198
    }
    if "`wildtest'" != "" & `vce_code' != 2 {
        di as error "regfe: wildtest() requires cluster-robust inference"
        exit 198
    }
    // wildci(): parse [level] [bisect_iterations]; requires wild(#).
    local wild_ci 0
    local wild_ci_level = `level'/100
    local wild_ci_bisect 24
    if "`wildci'" != "" {
        if `wild' == 0 {
            di as error "regfe: wildci() requires wild(#)"
            exit 198
        }
        if `vce_code' != 2 {
            di as error "regfe: wildci() requires cluster-robust inference"
            exit 198
        }
        local nwci : word count `wildci'
        if `nwci' >= 1 {
            local lvl : word 1 of `wildci'
            capture confirm number `lvl'
            if !_rc {
                if `lvl' > 1 & `lvl' < 100 local wild_ci_level = `lvl'/100
                else if `lvl' > 0 & `lvl' <= 1 local wild_ci_level = `lvl'
                else {
                    di as error "regfe: wildci() level must be between 0 and 100"
                    exit 198
                }
            }
            else {
                di as error "regfe: wildci() level must be numeric"
                exit 198
            }
        }
        if `nwci' >= 2 {
            local bi : word 2 of `wildci'
            capture confirm integer number `bi'
            if _rc | `bi' < 8 | `bi' > 80 {
                di as error "regfe: wildci() bisection iterations must be 8..80"
                exit 198
            }
            local wild_ci_bisect `bi'
        }
        local wild_ci 1
    }

    // ---- base sample ----------------------------------------------------
    if `iterate' < 1 | `iterate' >= . | `tolerance' <= 0 | `tolerance' >= . {
        di as error "iterate() and tolerance() must be positive and finite"
        exit 198
    }
    tempvar touse
    mark `touse' `if' `in'

    // ---- expand factor variables into concrete columns ------------------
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

    // ---- positions of the coefficients tested jointly (wildtest) --------
    local wald_idx ""
    if "`wildtest'" != "" {
        quietly fvexpand `wildtest' if `touse'
        local wtvars `"`r(varlist)'"'
        local pos = 0
        foreach v of local indepvars {
            local ++pos
            foreach w of local wtvars {
                if "`v'" == "`w'" local wald_idx "`wald_idx' `pos'"
            }
        }
        local nfound : word count `wald_idx'
        local nwt : word count `wtvars'
        if `nfound' == 0 | `nfound' != `nwt' {
            di as error "regfe: wildtest() variables must all be regressors"
            exit 111
        }
    }

    local feterms `absorb'

    // ---- encode fixed effects into numeric columns ---------------------
    // Categorical effects become one group column each. Continuous
    // interactions (g#c.z) become a (group, z) pair and absorb a
    // group-specific slope on z.
    tempname fecols
    local fe_names ""
    local slope_group_names ""
    local slope_z_names ""
    local nsd = 0
    local d = 0
    foreach term of local feterms {
        local ++d
        local t = trim("`term'")
        // Accept and ignore an optional "name=" saved-effect prefix.
        local eqpos = strpos("`t'", "=")
        if `eqpos' > 0 local t = substr("`t'", `eqpos' + 1, .)
        local t_clean = subinstr("`t'", "i.", "", .)
        // --- absorbed slope: categorical part #c.continuous variable ---
        if strpos("`t'", "#c.") {
            local ++nsd
            local sc : subinstr local t "#c." " ", all
            local sc : subinstr local sc "c." "", all
            local sc = trim("`sc'")
            local nparts : word count `sc'
            if `nparts' != 2 {
                di as error "regfe: absorbed slope `term' must have the form group#c.var"
                exit 198
            }
            local sg : word 1 of `sc'
            local sz : word 2 of `sc'
            capture confirm variable `sg'
            if _rc {
                di as error "regfe: variable `sg' in absorbed term `term' not found"
                exit 111
            }
            capture confirm variable `sz'
            if _rc {
                di as error "regfe: variable `sz' in absorbed term `term' not found"
                exit 111
            }
            capture confirm numeric variable `sz'
            if _rc {
                di as error "regfe: absorbed slope variable `sz' must be numeric"
                exit 198
            }
            tempvar sgrp_`nsd'
            if `"`sg'"' != "1" {
                capture confirm numeric variable `sg'
                if _rc {
                    quietly egen long `sgrp_`nsd'' = group(`sg')
                }
                else {
                    quietly gen long `sgrp_`nsd'' = `sg'
                }
            }
            else {
                quietly gen long `sgrp_`nsd'' = 1
            }
            local slope_group_names "`slope_group_names' `sgrp_`nsd''"
            local slope_z_names "`slope_z_names' `sz'"
            continue
        }
        local t_clean = subinstr("`t_clean'", "c.", "", .)
        if strpos("`t_clean'", "#") {
            local parts : subinstr local t_clean "#" " ", all
            foreach p of local parts {
                capture confirm variable `p'
                if _rc {
                    di as error "regfe: variable `p' in absorbed term `term' not found"
                    exit 111
                }
                capture confirm numeric variable `p'
                if _rc {
                    di as error "regfe: absorbed interaction `term' must use numeric variables"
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
                di as error "regfe: variable `t_clean' in absorb() not found"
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
    local weight_norm = 0
    if "`weight'" != "" {
        local wvar = trim(subinstr("`exp'", "=", "", 1))
        capture confirm numeric variable `wvar'
        if _rc {
            tempvar wcol
            quietly generate double `wcol' = `wvar'
            local wvar `wcol'
        }
        // Analytic, probability and importance weights are normalized to sum
        // to the number of observations (Stata/reghdfe convention).
        if inlist("`weight'", "aweight", "pweight", "iweight") local weight_norm = 1
        local plugin_weight "`wvar'"
    }

    // ---- encode string cluster variables into numeric columns ----------
    // (reghdfe encodes string cluster vars; the plugin needs numeric ids.)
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

    // ---- time variable (for HAC / Driscoll-Kraay inference) -------------
    local tvar_p ""
    if "`timevar'" != "" {
        capture confirm numeric variable `timevar'
        if _rc {
            di as error "regfe: time() must be a numeric variable (use egen to encode it)"
            exit 198
        }
        local tvar_p "`timevar'"
    }

    // ---- spatial coordinates (for Conley inference) --------------------
    local lat_p ""
    local lon_p ""
    if `vce_code' == 5 {
        local lat_p "`latitude'"
        local lon_p "`longitude'"
    }

    // ---- panel id (for panel-specific HAC) -----------------------------
    local panel_p ""
    if `panel_hac' {
        capture confirm numeric variable `panelvar'
        if _rc {
            di as error "regfe: panelvar() must be a numeric variable"
            exit 198
        }
        local panel_p "`panelvar'"
    }

    // ---- complete the estimation sample --------------------------------
    quietly markout `touse' `depvar' `indepvars' `fe_names' `slope_group_names' `slope_z_names' `cl_names' `plugin_weight' `tvar_p' `lat_p' `lon_p' `panel_p', strok
    if "`plugin_weight'" != "" {
        quietly count if `touse' & (`plugin_weight' < 0 | ("`weight'" == "fweight" & `plugin_weight' != floor(`plugin_weight')))
        if r(N) {
            di as error "weights must be nonnegative and frequency weights must be integers"
            exit 401
        }
        quietly replace `touse' = 0 if `plugin_weight' == 0
    }

    quietly count if `touse'
    local n_used = r(N)
    if `n_used' == 0 {
        di as error "regfe: no observations"
        exit 2000
    }

    local k : word count `indepvars'
    local nfe_cat : word count `fe_names'
    local has_constant = cond("`noconstant'" == "", 1, 0)
    // A pure absorbed-slope specification (no categorical FE) absorbs the
    // intercept into the slope dimensions, so no constant is estimable.
    if `nsd' > 0 & `nfe_cat' == 0 local has_constant = 0
    local tol_p = `tolerance'
    local iter_p = `iterate'

    // ---- hand the data to the plugin via the plugin varlist ------------
    // Varlist layout: y x1..xk fe1..feD sg1 z1 ... sgS zS cl1..clC [t] [w]
    //                 [resid_var] touse
    // Singleton dropping now happens inside the Rust plugin (much faster than
    // a Stata bysort/egen loop); the plugin writes the final sample back to
    // the touse variable.
    local fe_vars "`fe_names'"
    local cl_vars "`cl_names'"
    local indep "`fv_plugin'"
    local wvar_p "`plugin_weight'"
    local has_time = cond("`tvar_p'" == "", 0, 1)
    local has_spatial = cond("`lat_p'" == "", 0, 1)
    local has_panel = cond("`panel_p'" == "", 0, 1)
    local slope_pairs ""
    local sg_list "`slope_group_names'"
    local sz_list "`slope_z_names'"
    forvalues si = 1/`nsd' {
        local sg_i : word `si' of `sg_list'
        local sz_i : word `si' of `sz_list'
        local slope_pairs "`slope_pairs' `sg_i' `sz_i'"
    }
    local plugin_varlist "`depvar' `indep' `fe_vars' `slope_pairs' `cl_vars' `tvar_p' `wvar_p' `lat_p' `lon_p' `panel_p'"
    local has_weight = cond("`wvar_p'" == "", 0, 1)
    local want_resid = cond("`residuals'" == "", 0, 1)
    if `want_resid' {
        confirm new variable `residuals'
        tempvar residout
        quietly generate double `residout' = .
        local plugin_varlist "`plugin_varlist' `residout'"
    }
    local plugin_varlist "`plugin_varlist' `touse'"
    local touse_pos = 2 + `k' + `nfe' + 2*`nsd' + `ncl' + `has_time' + `has_weight' + 2*`has_spatial' + `has_panel' + `want_resid'
    local drop_sing = cond("`keepsingletons'" == "" & (`nfe' > 0 | `nsd' > 0), 1, 0)

    // ---- load and call the plugin --------------------------------------
    // Define the plugin program once per Stata session.
    capture program list regfe_plugin
    if _rc {
        regfe_load
        local plugin_path `"`r(plugin_path)'"'
        if `"`plugin_path'"' == "" {
            di as error "regfe: could not locate the native plugin"
            exit 601
        }
        capture program drop regfe_plugin
        capture program regfe_plugin, plugin using(`"`plugin_path'"')
        if _rc & _rc != 110 {
            di as error "regfe: failed to load native plugin"
            exit 601
        }
    }

    scalar regfe_n = `n_used'
    scalar regfe_k = `k'
    scalar regfe_nfe = `nfe'
    scalar regfe_nsd = `nsd'
    scalar regfe_ncl = `ncl'
    scalar regfe_tol = `tol_p'
    scalar regfe_maxiter = `iter_p'
    scalar regfe_has_constant = `has_constant'
    scalar regfe_vce = `vce_code'
    scalar regfe_has_weight = `has_weight'
    scalar regfe_weight_norm = `weight_norm'
    scalar regfe_want_resid = `want_resid'
    scalar regfe_drop_singletons = `drop_sing'
    scalar regfe_touse_pos = `touse_pos'
    scalar regfe_has_time = `has_time'
    scalar regfe_has_spatial = `has_spatial'
    scalar regfe_has_panel = `has_panel'
    scalar regfe_lag = `vce_lag'
    scalar regfe_timeband = `timeband'
    scalar regfe_spatial_unit = cond("`unit'"=="miles", 1.609344, 1)
    scalar regfe_wild = `wild'
    scalar regfe_seed = `seed'
    scalar regfe_wild_ci = `wild_ci'
    scalar regfe_wild_ci_level = `wild_ci_level'
    scalar regfe_wild_ci_bisect = `wild_ci_bisect'
    global regfe_wald_idx "`wald_idx'"

    // Pre-create the output matrices (plugins cannot create matrices).
    local kfull = `k' + `has_constant'
    matrix regfe_b = J(1, `kfull', 0)
    matrix regfe_V = J(`kfull', `kfull', 0)
    local ndof = `nfe' + `nsd'
    if `ndof' > 0 matrix regfe_dof = J(`ndof', 5, 0)
    if `wild' > 0 & `k' > 0 matrix regfe_wb = J(1, `k', 0)
    if `wild_ci' & `k' > 0 matrix regfe_wb_ci = J(`k', 2, 0)

    if "`timeit'" != "" {
        capture timer clear 1
        timer on 1
    }
    global regfe_op "estimate"
    global regfe_plugin_rc ""
    plugin call regfe_plugin `plugin_varlist' if `touse', estimate
    // Stata's `plugin call` does not reset _rc on success, so we rely on the
    // explicit return macro the plugin sets (`regfe_plugin_rc` == "0").
    if "$regfe_plugin_rc" != "0" {
        di as error "regfe: native plugin failed (rc=$regfe_plugin_rc)"
        exit 2001
    }
    if "`timeit'" != "" {
        timer off 1
        quietly timer list
        scalar regfe_elapsed_time = r(t1)
    }

    // The plugin drops singletons and reports the final sample size.
    if scalar(regfe_converged) != 1 {
        di as error "regfe: convergence not achieved"
        exit 430
    }
    local n_final = regfe_n_final
    if `n_final' < 1 {
        local n_final = `n_used'
    }

    // ---- post results ---------------------------------------------------
    local post_nocons "`noconstant'"
    if `nsd' > 0 & `nfe_cat' == 0 local post_nocons "noconstant"
    _regfe_post, depvar(`depvar') indepvars(`indepvars') n(`n_final') k(`k') ///
        vce_code(`vce_code') clustervars(`clustervars') feterms(`feterms') ///
        touse(`touse') level(`level') nsd(`nsd') `post_nocons'

    ereturn repost, esample(`touse')
    ereturn scalar converged = 1
    if `want_resid' {
        quietly rename `residout' `residuals'
        quietly label variable `residuals' "residuals"
    }

    // ---- display results ------------------------------------------------
    _regfe_header
    _regfe_display, level(`level')
    _regfe_footnote

    if "`timeit'" != "" {
        di as txt "Time = " as result %9.3f e(regfe_time) as txt " seconds" ///
            as txt "; absorption = " as result "`e(regfe_method)'" ///
            as txt "; iterations = " as result e(regfe_iters) ///
            as txt "; escalated = " as result e(regfe_escalated)
    }
end


*===================================================================================*
* Drop singleton observations iteratively.
*===================================================================================*
program define _regfe_drop_singletons
    if c(stata_version) >= 19 version 19
    else version 16
    args touse
    macro shift
    local fevars `*'
    local guard 0
    while `guard' < 500 {
        local ++guard
        quietly count if `touse'
        local n_before = r(N)
        foreach v of local fevars {
            quietly bysort `v': egen byte _rgs_ = total(`touse')
            quietly replace `touse' = 0 if `touse' == 1 & _rgs_ == 1
            quietly capture drop _rgs_
        }
        quietly count if `touse'
        if r(N) == `n_before' continue, break
    }
end


*===================================================================================*
* Post a reghdfe-compatible e() set.
*===================================================================================*
program define _regfe_post, eclass
    if c(stata_version) >= 19 version 19
    else version 16
    syntax , DEPvar(name) INDEPvars(string) N(integer) K(integer) ///
        VCE_code(integer) [CLUSTervars(string) FETERMS(string) ///
        NSD(integer 0) NOCONstant TOUse(name) Level(integer 95)]

    local coefnames "`indepvars'"
    if "`noconstant'" == "" local coefnames "`coefnames' _cons"

    tempname b V
    matrix `b' = regfe_b
    matrix `V' = regfe_V
    matrix colnames `b' = `coefnames'
    matrix colnames `V' = `coefnames'
    matrix rownames `V' = `coefnames'

    local nobs = `n'
    local df_r = regfe_df_r
    ereturn post `b' `V', depname(`depvar') obs(`nobs') dof(`df_r')

    ereturn scalar N = `nobs'
    ereturn scalar r2 = regfe_r2
    ereturn scalar r2_a = regfe_r2_a
    ereturn scalar r2_within = regfe_r2_within
    ereturn scalar r2_a_within = regfe_r2_a_within 
    ereturn scalar rss = regfe_rss
    ereturn scalar tss = regfe_tss
    ereturn scalar rmse = regfe_rmse
    ereturn scalar df_m = regfe_df_m
    ereturn scalar df_r = regfe_df_r
    ereturn scalar df_a = regfe_df_a
    ereturn scalar regfe_iters = regfe_iters
    ereturn scalar regfe_converged = regfe_converged
    ereturn scalar regfe_escalated = regfe_escalated
    capture confirm scalar regfe_elapsed_time
    if _rc == 0 ereturn scalar regfe_time = scalar(regfe_elapsed_time)
    ereturn scalar regfe_tol = scalar(regfe_tol)
    ereturn scalar regfe_n_singletons = scalar(regfe_n_singletons)

    ereturn local cmd "regfe"
    ereturn local regfe_version "2.2.0"
    ereturn local regfe_method "$regfe_method"
    ereturn local depvar "`depvar'"
    ereturn local indepvars "`indepvars'"
    ereturn local model "regfe"
    ereturn local method "$regfe_method"
    ereturn local title "HDFE Linear regression"
    ereturn local predict "regfe_p"

    // ---- Wald F for the slopes (reghdfe convention) ---------------------
    local kslopes : word count `indepvars'
    if `kslopes' > 0 {
        tempname bsl Vsl Vinv W
        matrix `bsl' = e(b)
        matrix `Vsl' = e(V)
        matrix `bsl' = `bsl'[1, 1..`kslopes']
        matrix `Vsl' = `Vsl'[1..`kslopes', 1..`kslopes']
        matrix `Vinv' = invsym(`Vsl')
        matrix `W' = `bsl' * `Vinv' * `bsl''
        local dfm = e(df_m)
        local F = `W'[1,1] / `dfm'
        if `F' < . & `df_r' > 0 {
            ereturn scalar F = `F'
            ereturn scalar p = Ftail(`dfm', `df_r', `F')
        }
    }

    if `vce_code' == 2 ereturn local vce "cluster"
    else if `vce_code' == 1 ereturn local vce "robust"
    else if `vce_code' == 3 ereturn local vce "hac"
    else if `vce_code' == 4 ereturn local vce "dk"
    else if `vce_code' == 5 ereturn local vce "conley"
    else ereturn local vce "unadjusted"
    if `vce_code' == 3 | `vce_code' == 4 {
        local nlag = scalar(regfe_lag)
        ereturn scalar regfe_lag = `nlag'
        if `vce_code' == 3 {
            ereturn local vcetype "Newey-West"
            ereturn local title3 "Newey-West standard errors"
        }
        else {
            ereturn local vcetype "Driscoll-Kraay"
            ereturn local title3 "Driscoll-Kraay standard errors"
        }
    }
    if `vce_code' == 5 {
        local bw = scalar(regfe_lag)
        local tband = scalar(regfe_timeband)
        ereturn scalar regfe_bandwidth = `bw'
        if `tband' > 0 {
            ereturn scalar regfe_timeband = `tband'
            ereturn local vcetype "Conley"
            ereturn local title3 "Conley space-time HAC standard errors"
        }
        else {
            ereturn local vcetype "Conley"
            ereturn local title3 "Conley spatial HAC standard errors"
        }
    }
    if `vce_code' == 1 | `vce_code' == 2 {
        ereturn local vcetype "Robust"
        ereturn local title3 "Statistics robust to heteroskedasticity"
    }

    local absvars_clean = subinstr("`feterms'", "i.", "", .)
    // Keep "c." in absorbed slopes (e.g. year#c.ttl_exp), matching reghdfe.
    ereturn local absvars "`absvars_clean'"
    ereturn local extended_absvars "`absvars_clean'"
    ereturn scalar N_hdfe = wordcount("`feterms'")

    local nfe = wordcount("`feterms'")
    if `nfe' > 0 {
        capture {
            local dofnames ""
            foreach nm of local absvars_clean {
                local dofnames `dofnames' "`nm'"
            }
            matrix rownames regfe_dof = `dofnames'
            matrix colnames regfe_dof = categories redundant num_coefs exact nested
            ereturn matrix dof_table = regfe_dof
        }
    }

    if `vce_code' == 2 {
        local counter = 0
        foreach cv of local clustervars {
            local ++counter
            local idx = `counter' - 1
            local ng = scalar(regfe_n_clust_`idx')
            if `ng' >= 1 {
                ereturn scalar N_clust`counter' = `ng'
            }
            else {
                quietly levelsof `cv' if `touse', local(lv)
                local ng : word count `lv'
                ereturn scalar N_clust`counter' = `ng'
            }
            ereturn local clustvar`counter' "`cv'"
        }
        ereturn scalar N_clustervars = `counter'
        ereturn local clustvar "`clustervars'"
        // e(N_clust) is the minimum cluster count (reghdfe convention), used
        // for the df_r cap; the plugin reports it as regfe_n_clust.
        local nclust_min = scalar(regfe_n_clust)
        if `nclust_min' >= 1 {
            ereturn scalar N_clust = `nclust_min'
        }
    }

    // ---- wild cluster bootstrap p-values --------------------------------
    if `vce_code' == 2 & scalar(regfe_wild_reps) > 0 {
        local ksl : word count `indepvars'
        capture confirm matrix regfe_wb
        if _rc == 0 & `ksl' > 0 {
            capture {
                matrix regfe_wb = regfe_wb[1, 1..`ksl']
                matrix colnames regfe_wb = `indepvars'
                matrix rownames regfe_wb = pvalue
                ereturn matrix wb_p = regfe_wb
                ereturn scalar wildboot_reps = scalar(regfe_wild_reps)
            }
        }
        capture {
            local wq = scalar(regfe_wald_q)
            local wf = scalar(regfe_wald_f)
            local wp = scalar(regfe_wald_p)
            if `wq' >= 1 & `wf' < . & `wp' < . {
                ereturn scalar wb_wald_F = `wf'
                ereturn scalar wb_wald_p = `wp'
                ereturn scalar wb_wald_df = `wq'
            }
        }
        capture confirm matrix regfe_wb_ci
        if _rc == 0 {
            matrix regfe_wb_ci = regfe_wb_ci[1..`ksl', 1..2]
            matrix colnames regfe_wb_ci = lower upper
            matrix rownames regfe_wb_ci = `indepvars'
            ereturn matrix wb_ci = regfe_wb_ci
            ereturn scalar wb_ci_level = scalar(regfe_wild_ci_level)
        }
    }
end


*===================================================================================*
* Print the estimation header (shown above the coefficient table).
*===================================================================================*
program define _regfe_header
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit

    // Solver summary line
    local acc "failed"
    if e(regfe_converged) == 1 local acc "passed"
    local tolstr ""
    capture local tolstr = trim(string(e(regfe_tol), "%9.1e"))
    local tolstr = subinstr("`tolstr'", ".0e", "e", .)
    di as txt "Fixed-effect solver: " as res "`e(regfe_method)'" ///
        as txt "   Accuracy check: " as res "`acc'" ///
        as txt " (tolerance " as res "`tolstr'" as txt ")"

    local nsing = 0
    capture local nsing = e(regfe_n_singletons)
    if `nsing' > 0 {
        di as txt "(dropped " as res "`nsing'" as txt " singleton observations)"
    }
    local niter = e(regfe_iters)
    if `niter' < 1 local niter = 1
    if e(regfe_converged) == 1 {
        di as txt "(MWFE estimator converged in " as res `niter' as txt " iterations)"
    }
    else {
        di as txt "(MWFE estimator did not converge)"
    }
    di

    local title  "`e(title)'"
    local title3 "`e(title3)'"
    local nh = e(N_hdfe)
    if `nh' == 0 local nh = 1
    local gword "groups"
    if `nh' == 1 local gword "group"
    local dfm = e(df_m)
    local dfr = e(df_r)
    local ncl = 0
    capture local ncl = e(N_clustervars)
    if `ncl' == . local ncl = 0
    // First row that carries a "Number of clusters" line (rows 4..7).
    local first = 8 - `ncl'
    if `first' < 4 local first = 4

    di as txt "`title'" _col(51) as txt "Number of obs" ///
        _col(67) as txt "= " as res %10.0fc e(N)
    if !missing(e(F)) {
        di as txt "Absorbing `nh' HDFE `gword'" _col(51) ///
            as txt "F(" as res %4.0f `dfm' as txt "," as res %7.0f `dfr' as txt ")" ///
            _col(67) as txt "= " as res %10.2f e(F)
        di as txt "`title3'" _col(51) as txt "Prob > F" ///
            _col(67) as txt "= " as res %10.4f e(p)
    }
    else {
        di as txt "Absorbing `nh' HDFE `gword'"
        if "`title3'" != "" di as txt "`title3'"
    }

    forvalues r = 4/7 {
        local rlab ""
        local rval .
        if `r' == 4 {
            local rlab "R-squared"
            local rval = e(r2)
        }
        if `r' == 5 {
            local rlab "Adj R-squared"
            local rval = e(r2_a)
        }
        if `r' == 6 {
            local rlab "Within R-sq."
            local rval = e(r2_within)
        }
        if `r' == 7 {
            local rlab "Root MSE"
            local rval = e(rmse)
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
    if "`e(vce)'" == "hac" | "`e(vce)'" == "dk" {
        di as txt "(Std. err. adjusted with a Bartlett kernel, " as res "`e(regfe_lag)'" as txt " lags)"
    }
    if "`e(vce)'" == "conley" {
        if e(regfe_timeband) > 0 {
            di as txt "(Std. err. adjusted with product Bartlett kernel, " ///
                as res "`e(regfe_bandwidth)'" as txt " km spatial, " ///
                as res "`e(regfe_timeband)'" as txt " periods temporal)"
        }
        else {
            di as txt "(Std. err. adjusted with a Bartlett kernel, " as res "`e(regfe_bandwidth)'" as txt " km)"
        }
    }
    di
end


program define _regfe_display
    if c(stata_version) >= 19 version 19
    else version 16
    syntax [, Level(integer 95)]
    ereturn display, level(`level')
end


*===================================================================================*
* Print the "Absorbed degrees of freedom" footnote (reghdfe layout).
*===================================================================================*
program define _regfe_footnote
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit

    capture confirm matrix e(dof_table)
    if _rc == 0 {
        tempname T
        matrix `T' = e(dof_table)
        local rows = rowsof(`T')
        if `rows' >= 1 {
            // Use e(absvars) rather than the matrix stripe: Stata parses '#'
            // in matrix row names as a factor interaction.
            local names "`e(absvars)'"
            if wordcount("`names'") != `rows' {
                local names : rownames `T'
            }

            local w = 12
            foreach nm of local names {
                local l = strlen("`nm'")
                if `l' > `w' local w = `l'
            }
            local tot = `w' + 3 + 9 + 12 + 12 + 5 + 1
            local dash "--------------------------------------------------------------------------------------------------------------------"
            local rule1 = substr("`dash'", 1, `tot' - 1) + "+"
            local rule2 = substr("`dash'", 1, `w' + 1) + "+" + substr("`dash'", 1, `tot' - `w' - 3) + "|"

            local explain_exact 0
            local explain_nested 0

            di as txt _n "Absorbed degrees of freedom:"
            di as txt "`rule1'"
            di as txt %`w's "Absorbed FE" " | Categories  - Redundant  = Num. Coefs |"
            di as txt "`rule2'"
            forvalues i = 1/`rows' {
                local nm : word `i' of `names'
                local cats = `T'[`i', 1]
                local red  = `T'[`i', 2]
                local num  = `T'[`i', 3]
                local note " "
                if `T'[`i', 4] == 1 {
                    local note "?"
                    local explain_exact 1
                }
                if `T'[`i', 5] == 1 {
                    local note "*"
                    local explain_nested 1
                }
                di as txt %`w's "`nm'" " | " %9.0f `cats' %12.0f `red' ///
                    as res %12.0f `num' as txt "    `note'|"
            }
            di as txt "`rule1'"
            if `explain_exact' di as txt "? = number of redundant parameters may be higher"
            if `explain_nested' di as txt "* = FE nested within cluster; treated as redundant for DoF computation"
        }
    }

    // Wild cluster bootstrap p-values, when requested with wild().
    // The coefficient table above is left unchanged (conventional
    // cluster-robust inference); the wild bootstrap p-values are a separate
    // test-inversion procedure and are reported side by side below.
    capture confirm matrix e(wb_p)
    if _rc == 0 {
        tempname WB b V
        matrix `WB' = e(wb_p)
        local wbn : colnames `WB'
        local reps = e(wildboot_reps)
        local dfr = e(df_r)
        matrix `b' = e(b)
        matrix `V' = e(V)
        local bnames : colnames `b'
        di as txt _n "Wild cluster bootstrap p-values (WCR, Webb weights, " ///
            as res "`reps'" as txt " replications):"
        di as txt "    " %-20s "Coefficient" _col(25) %10s "Cluster p" ///
            _col(38) %10s "Wild p"
        local kk = colsof(`WB')
        forvalues j = 1/`kk' {
            local nm : word `j' of `wbn'
            local bi = 0
            local idx = 0
            foreach bn of local bnames {
                local ++idx
                if "`bn'" == "`nm'" local bi = `idx'
            }
            local pcl = .
            if `bi' > 0 & `dfr' > 0 {
                local bval = `b'[1, `bi']
                local sval = sqrt(`V'[`bi', `bi'])
                if `sval' > 0 {
                    local pcl = 2*ttail(`dfr', abs(`bval'/`sval'))
                }
            }
            di as txt "    " as res %-20s "`nm'" _col(25) %10.4f `pcl' ///
                _col(38) %10.4f `WB'[1, `j']
        }
    }

    // Null-imposed wild bootstrap confidence sets (test inversion).
    capture confirm matrix e(wb_ci)
    if _rc == 0 {
        tempname CI
        matrix `CI' = e(wb_ci)
        local lvl = 100*e(wb_ci_level)
        local cin : rownames `CI'
        local nci = rowsof(`CI')
        di as txt _n "Wild cluster bootstrap confidence sets (" %6.1f `lvl' ///
            as txt "% level, test inversion):"
        di as txt "    " %-20s "Coefficient" _col(25) %12s "Lower" ///
            _col(40) %12s "Upper"
        forvalues j = 1/`nci' {
            local nm : word `j' of `cin'
            di as txt "    " as res %-20s "`nm'" _col(25) %12.6f `CI'[`j',1] ///
                _col(40) %12.6f `CI'[`j',2]
        }
    }

    // Wild cluster bootstrap joint (Wald) test, when wildtest() was given.
    capture confirm scalar e(wb_wald_F)
    if _rc == 0 {
        local wf = e(wb_wald_F)
        local wp = e(wb_wald_p)
        local wq = e(wb_wald_df)
        local dfr = e(df_r)
        local pan = .
        if `wq' > 0 & `dfr' > 0 local pan = Ftail(`wq', `dfr', `wf')
        di as txt _n "Wild cluster bootstrap Wald test (H0: tested coefficients = 0 jointly):"
        di as txt "    F(" as res "`wq'" as txt "," as res "`dfr'" as txt ") = " ///
            as res %10.2f `wf' as txt "   Cluster p = " as res %8.4f `pan' ///
            as txt "   Wild p = " as res %8.4f `wp'
    }
end
