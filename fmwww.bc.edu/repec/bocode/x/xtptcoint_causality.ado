*! xtptcoint_causality 1.0.0  03dec2026
*! Panel smooth transition vector error-correction model (PSTRVEC) and
*! regime-wise Granger causality tests; called by xtptcoint causality
*!   Omay, Hasanov & Ucar (2014), Applied Econometrics 34(2): 36-55, Sec. 2.2-2.3
*!   Tipoy, Breitenbach & Zerihun (2018), Studies in Nonlinear Dynamics &
*!     Econometrics 22(2), doi:10.1515/snde-2016-0117, Sec. 3.2-3.3
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map (OHU = Omay, Hasanov & Ucar 2014)
*   1. error-correction term ec_it from the long-run regression (1):
*      y_it = a_i + b'x_it + u_it, pooled within (common b); or ect()
*   2. linear PVECM (Sec. 3): dz_lit = mu_li + beta_l ec_i,t-1
*      + sum_j theta_lj' dz_i,t-j + e_lit, estimated as a system by
*      iterated GLS with errors correlated across equations and units
*   3. linearity tests equation by equation, eq. (12)-(13), for every
*      candidate transition variable and Taylor order k = 1..3 (Table 3);
*      s = the candidate with the largest LM_F (smallest p-value);
*      Terasvirta sequence F3, F2, F1 chooses m (Table 4: m = 2 if F2 has
*      the smallest p-value, else m = 1)
*   4. PSTRVEC eq. (10)-(11): common transition G(s_i,t; gamma, c) in all
*      equations; grid over (gamma, c) then iterated nonlinear GLS = ML
*      (Sec. 2.3, fn. 8)
*   5. regime-wise Granger causality (Li 2006; OHU Sec. 2.3, Table 5):
*      Wald tests on the short-run lags, the ECT (long run) and both
*      (joint), in regime 1 (G = 0) and regime 2 (G = 1)

program define xtptcoint_causality, eclass
    version 14.0
    syntax varlist(min=2 numeric) [if] [in] [, ECT(varname numeric)        ///
        GENerate(name) REPLACE LAGs(integer 1) THReshold(string)             ///
        DELay(integer 1) SWitches(string) COV(string) R2test(string)         ///
        TAYlor(integer 3) ALPha(real 0.05) FORCE GRIDG(integer 12)           ///
        GRIDC(integer 19) ITERate(integer 200) TOLerance(real 1e-9)          ///
        Level(cilevel) GRaph PLot(string) NAME(string) EXPort(string)]

    // ------------------------------------------------------------------
    // options
    // ------------------------------------------------------------------
    local K : word count `varlist'
    gettoken yv xvars : varlist
    if (`lags' < 1) {
        di as err "lags() must be at least 1"
        exit 198
    }
    if (`delay' < 1) {
        di as err "delay() must be at least 1"
        exit 198
    }
    if (`taylor' < 1 | `taylor' > 3) {
        di as err "taylor() must be 1, 2 or 3"
        exit 198
    }
    local sw = lower("`switches'")
    local mfix 0
    if ("`sw'" == "1") local mfix 1
    else if ("`sw'" == "2") local mfix 2
    else if !("`sw'" == "" | "`sw'" == "auto") {
        di as err "switches() must be {bf:auto}, {bf:1} or {bf:2}"
        exit 198
    }
    if (`mfix' == 0 & `taylor' < 3) {
        di as err "the choice of m (Terasvirta sequence) needs taylor(3); or set switches()"
        exit 198
    }
    local cov = lower("`cov'")
    local covn 1
    if ("`cov'" == "sur" | "`cov'" == "equation") local covn 2
    else if !("`cov'" == "" | "`cov'" == "full" | "`cov'" == "gls") {
        di as err "cov() must be {bf:full} or {bf:sur}"
        exit 198
    }
    local r2 = lower("`r2test'")
    if ("`r2'" == "") local r2 "joint"
    if !inlist("`r2'", "joint", "sum") {
        di as err "r2test() must be {bf:joint} or {bf:sum}"
        exit 198
    }
    if ("`generate'" != "" & "`ect'" != "") {
        di as err "options ect() and generate() may not be combined"
        exit 198
    }

    // ------------------------------------------------------------------
    // panel: balanced, with the same dates for every unit (Sigma is
    // estimated across units at each date). Lags come from time-series
    // operators, so a period excluded by if/in or a gap in the data only
    // removes the observations whose lags are missing.
    // ------------------------------------------------------------------
    marksample touse
    if ("`ect'" != "") markout `touse' `ect'
    capture xtset
    if (_rc) {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    local delta = r(tdelta)
    if ("`ivar'" == "" | "`tvar'" == "" | "`ivar'" == ".") {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    if (missing(`delta')) local delta 1
    quietly {
        tempvar nn
        sort `ivar' `tvar'
        by `ivar': egen long `nn' = total(`touse')
        summarize `nn' if `touse', meanonly
        local nmin = r(min)
        local nmax = r(max)
    }
    if (`nmin' != `nmax') {
        di as err "the panel is unbalanced (T from `nmin' to `nmax'); the system"
        di as err "estimator needs every unit at every date"
        exit 459
    }

    // ------------------------------------------------------------------
    // step 1: error-correction term, OHU eq. (1)
    // ------------------------------------------------------------------
    tempname LRB
    local ectlab "`ect'"
    if ("`ect'" == "") {
        local ecv "_pvec_ec"
        if ("`generate'" != "") local ecv "`generate'"
        if ("`generate'" != "" & "`replace'" == "") confirm new variable `ecv'
        capture drop `ecv'
        quietly {
            tempvar ydm
            local xdm ""
            foreach v of local xvars {
                tempvar d_`v'
                by `ivar': egen double `d_`v'' = mean(`v') if `touse'
                replace `d_`v'' = `v' - `d_`v''
                local xdm "`xdm' `d_`v''"
            }
            by `ivar': egen double `ydm' = mean(`yv') if `touse'
            replace `ydm' = `yv' - `ydm'
            regress `ydm' `xdm' if `touse', noconstant
            matrix `LRB' = e(b)
            matrix colnames `LRB' = `xvars'
            tempvar fit
            gen double `ecv' = `ydm' if `touse'
            local j 0
            foreach v of local xdm {
                local ++j
                replace `ecv' = `ecv' - `LRB'[1, `j'] * `v'
            }
            label variable `ecv' "error-correction term (xtptcoint causality)"
        }
        local ectlab "`ecv'"
        local ect "`ecv'"
    }

    // ------------------------------------------------------------------
    // regressors: dz_l (dependent), ec_t-1, dz_t-j (j = 1..p);
    // candidate transition variables
    // ------------------------------------------------------------------
    local ylist ""
    local zlab ""
    local k 0
    foreach v of local varlist {
        local ++k
        tempvar dz`k'
        quietly gen double `dz`k'' = D.`v' if `touse'
        local ylist "`ylist' `dz`k''"
    }
    tempvar lec
    quietly gen double `lec' = L.`ect' if `touse'
    local xlist "`lec'"
    local xnames "ect"
    local xlabs `""ect(t-1)""'
    forvalues j = 1/`lags' {
        local k 0
        foreach v of local varlist {
            local ++k
            tempvar l`j'_`k'
            quietly gen double `l`j'_`k'' = L`j'.D.`v' if `touse'
            local xlist "`xlist' `l`j'_`k''"
            local nm = substr("L`j'D_`v'", 1, 30)
            local xnames "`xnames' `nm'"
            local xlabs `"`xlabs' "D.`v'(t-`j')""'
        }
    }
    local thr = trim("`threshold'")
    local slist ""
    local slabs ""
    local sexp ""
    local nc 0
    if ("`thr'" == "" | lower("`thr'") == "auto") {
        foreach v of local varlist {
            local ++nc
            tempvar s`nc'
            quietly gen double `s`nc'' = L`delay'.D.`v' if `touse'
            local slist "`slist' `s`nc''"
            local slabs `"`slabs' "D.`v'(t-`delay')""'
            local sexp `"`sexp' "L`delay'.D.`v'""'
        }
        local ++nc
        tempvar s`nc'
        quietly gen double `s`nc'' = L`delay'.`ect' if `touse'
        local slist "`slist' `s`nc''"
        local slabs `"`slabs' "ect(t-`delay')""'
        local sexp `"`sexp' "L`delay'.`ect'""'
        local ++nc
        tempvar s`nc'
        quietly gen double `s`nc'' = `tvar' if `touse'
        local slist "`slist' `s`nc''"
        local slabs `"`slabs' "trend""'
        local sexp `"`sexp' "`tvar'""'
        local auto 1
    }
    else {
        local auto 0
        local nc 1
        tempvar s1
        local inz : list thr in varlist
        if (lower("`thr'") == "ect") {
            quietly gen double `s1' = L`delay'.`ect' if `touse'
            local slabs `""ect(t-`delay')""'
            local sexp `""L`delay'.`ect'""'
        }
        else if (lower("`thr'") == "trend") {
            quietly gen double `s1' = `tvar' if `touse'
            local slabs `""trend""'
            local sexp `""`tvar'""'
        }
        else if (`inz') {
            quietly gen double `s1' = L`delay'.D.`thr' if `touse'
            local slabs `""D.`thr'(t-`delay')""'
            local sexp `""L`delay'.D.`thr'""'
        }
        else {
            capture quietly gen double `s1' = `thr' if `touse'
            if (_rc) {
                di as err "threshold(`thr') is not a variable or expression"
                exit 198
            }
            local slabs `""`thr'""'
            local sexp `""`thr'""'
        }
        local slist "`s1'"
    }
    markout `touse' `ylist' `xlist' `slist'
    quietly {
        drop `nn'
        by `ivar': egen long `nn' = total(`touse')
        summarize `nn' if `touse', meanonly
        local n = r(min)
        local nmx = r(max)
        tempvar first
        by `ivar': gen byte `first' = `touse' & sum(`touse') == 1
        count if `first'
        local N = r(N)
        tempvar nt
        bysort `tvar': egen long `nt' = total(`touse')
        count if `touse' & `nt' != `N'
        local nbad = r(N)
        sort `ivar' `tvar'
    }
    if (`n' != `nmx' | `nbad' > 0) {
        di as err "the estimation sample is unbalanced: every unit must be observed"
        di as err "at the same dates (the system is estimated date by date); check"
        di as err "missing values and if/in"
        exit 459
    }
    local q0 : word count `xlist'
    if (`n' < 2 * `q0' + 5) {
        di as err "T = `n' after lags is too short for `q0' regressors per regime"
        exit 2001
    }
    if (`covn' == 1 & `n' < `K' * `N' + 2) {
        di as txt "(cov(full) needs T > K x N = `=`K' * `N''; Sigma restricted to"
        di as txt " cross-equation correlation, cov(sur))"
        local covn 2
    }
    local covlab = cond(`covn' == 1, "full", "sur")
    local unames ""
    quietly levelsof `ivar' if `touse', local(ids)

    // ------------------------------------------------------------------
    // step 3: linearity tests (OHU Tables 3-4)
    // ------------------------------------------------------------------
    sort `ivar' `tvar'
    tempname LIN TER
    xtptcoint_cvengine _xcv_lintests("`ylist'", "`xlist'", "`slist'", "`touse'", `n', `taylor')
    matrix `LIN' = _xcv_lin
    matrix `TER' = _xcv_ter
    capture matrix drop _xcv_lin _xcv_ter

    // choice of s: largest LM_F at k = 1 over equations and candidates
    local best = -1
    local ci 1
    local cl 1
    forvalues c = 1/`nc' {
        forvalues l = 1/`K' {
            local f = `LIN'[(`c' - 1) * `K' + `l', 1]
            if (`f' > `best' & !missing(`f')) {
                local best = `f'
                local ci `c'
                local cl `l'
            }
        }
    }
    local plin = `LIN'[(`ci' - 1) * `K' + `cl', 2]
    local slab : word `ci' of `slabs'
    local sx : word `ci' of `sexp'
    local svar : word `ci' of `slist'
    // choice of m: Terasvirta sequence on the deciding equation
    local m `mfix'
    local tr = (`ci' - 1) * `K' + `cl'
    if (`m' == 0) {
        local p1 = `TER'[`tr', 2]
        local p2 = `TER'[`tr', 4]
        local p3 = `TER'[`tr', 6]
        local m 1
        if (`p2' < `p1' & `p2' < `p3') local m 2
    }
    local nonlin = (`plin' <= `alpha') | ("`force'" != "")

    // ------------------------------------------------------------------
    // step 2 and 4: linear PVECM and PSTRVEC
    // ------------------------------------------------------------------
    tempname BL VL SL BN VN SN INF GV GRID INFL
    xtptcoint_cvengine _xcv_fit("`ylist'", "`xlist'", "", "`touse'", `n', 0, `covn', 0, 0, `iterate', `tolerance')
    matrix `BL' = _xcv_b
    matrix `VL' = _xcv_V
    matrix `SL' = _xcv_Sig
    matrix `INFL' = _xcv_info
    if (`nonlin') {
        xtptcoint_cvengine _xcv_fit("`ylist'", "`xlist'", "`svar'", "`touse'", `n', `m', `covn', `gridg', `gridc', `iterate', `tolerance')
        matrix `BN' = _xcv_b
        matrix `VN' = _xcv_V
        matrix `SN' = _xcv_Sig
        matrix `INF' = _xcv_info
        matrix `GV' = _xcv_G
        matrix `GRID' = _xcv_grid
    }
    capture matrix drop _xcv_b _xcv_V _xcv_Sig _xcv_info _xcv_G _xcv_grid

    // ------------------------------------------------------------------
    // names
    // ------------------------------------------------------------------
    local eqn ""
    foreach v of local varlist {
        local e = substr("D_`v'", 1, 30)
        local eqn "`eqn' `e'"
    }
    local cn ""
    local cnl ""
    foreach e of local eqn {
        foreach x of local xnames {
            local cnl "`cnl' `e':`x'"
        }
    }
    if (`nonlin') {
        foreach e of local eqn {
            foreach x of local xnames {
                local cn "`cn' `e':`x'"
            }
            foreach x of local xnames {
                local cn "`cn' `e':G_`x'"
            }
        }
        local cn "`cn' Transition:gamma Transition:c1"
        if (`m' == 2) local cn "`cn' Transition:c2"
        matrix colnames `BN' = `cn'
        matrix colnames `VN' = `cn'
        matrix rownames `VN' = `cn'
    }
    matrix colnames `BL' = `cnl'
    matrix colnames `VL' = `cnl'
    matrix rownames `VL' = `cnl'

    // ------------------------------------------------------------------
    // post
    // ------------------------------------------------------------------
    tempname bpost Vpost
    if (`nonlin') {
        matrix `bpost' = `BN'
        matrix `Vpost' = `VN'
    }
    else {
        matrix `bpost' = `BL'
        matrix `Vpost' = `VL'
    }
    local NT = `n' * `N'
    tempvar es
    quietly gen byte `es' = `touse'
    ereturn post `bpost' `Vpost', esample(`es') obs(`NT')
    local KN = `K' * `N'
    if (`nonlin') local obj = `INF'[1, 1]
    else local obj = `INFL'[1, 1]
    ereturn scalar ll = -`n' / 2 * (`KN' * ln(2 * c(pi)) + `obj' + `KN')
    ereturn scalar ll_lin = -`n' / 2 * (`KN' * ln(2 * c(pi)) + `INFL'[1, 1] + `KN')
    ereturn scalar N_g = `N'
    ereturn scalar T = `n'
    ereturn scalar K = `K'
    ereturn scalar lags = `lags'
    ereturn scalar delay = `delay'
    ereturn scalar alpha = `alpha'
    ereturn scalar p_lin = `plin'
    ereturn scalar m = cond(`nonlin', `m', 0)

    // ------------------------------------------------------------------
    // step 5: regime-wise Granger causality (Wald), OHU Table 5
    // ------------------------------------------------------------------
    tempname CAU
    local nr = `K' * (2 * (`K' - 1) + 1)
    matrix `CAU' = J(`nr', 6, .)
    local rn ""
    local r 0
    local l 0
    foreach e of local eqn {
        local ++l
        local depv : word `l' of `varlist'
        // long run: ECT
        local ++r
        local rn "`rn' `e':ECT"
        local h1 "([`e']ect = 0)"
        local h2 "`h1' ([`e']G_ect = 0)"
        if ("`r2'" == "sum") local h2 "([`e']ect + [`e']G_ect = 0)"
        _xcv_wald `CAU' `r' 1 `"`h1'"'
        if (`nonlin') _xcv_wald `CAU' `r' 2 `"`h2'"'
        local k 0
        foreach v of local varlist {
            local ++k
            if ("`v'" == "`depv'") continue
            local h1 ""
            local h2 ""
            local hs ""
            forvalues j = 1/`lags' {
                local nm = substr("L`j'D_`v'", 1, 30)
                local h1 "`h1' ([`e']`nm' = 0)"
                local h2 "`h2' ([`e']`nm' = 0) ([`e']G_`nm' = 0)"
                local hs "`hs' ([`e']`nm' + [`e']G_`nm' = 0)"
            }
            if ("`r2'" == "sum") local h2 "`hs'"
            local vv = substr("`v'", 1, 26)
            local ++r
            local rn "`rn' `e':SR_`vv'"
            _xcv_wald `CAU' `r' 1 `"`h1'"'
            if (`nonlin') _xcv_wald `CAU' `r' 2 `"`h2'"'
            local ++r
            local rn "`rn' `e':JT_`vv'"
            local j1 "`h1' ([`e']ect = 0)"
            local j2 "`h2' ([`e']ect = 0) ([`e']G_ect = 0)"
            if ("`r2'" == "sum") local j2 "`hs' ([`e']ect + [`e']G_ect = 0)"
            _xcv_wald `CAU' `r' 1 `"`j1'"'
            if (`nonlin') _xcv_wald `CAU' `r' 2 `"`j2'"'
        }
    }
    matrix rownames `CAU' = `rn'
    matrix colnames `CAU' = chi2_r1 df_r1 p_r1 chi2_r2 df_r2 p_r2

    // ------------------------------------------------------------------
    // display
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Panel smooth transition vector error-correction model (PSTRVEC)}"
    di as txt "Omay, Hasanov & Ucar (2014); Tipoy, Breitenbach & Zerihun (2018)"
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods used (T): " as res `n' ///
        as txt "   Obs: " as res `NT'
    di as txt "Equations      : " as res "`K'" as txt " (" as res "`varlist'" as txt ")"
    di as txt "Lags of dz     : " as res "`lags'"
    if ("`ectlab'" == "_pvec_ec" | "`generate'" != "") {
        di as txt "ECT            : " as res "`ectlab'" as txt " = `yv' - a_i - b'x (pooled within, eq. 1)"
    }
    else di as txt "ECT            : " as res "`ectlab'" as txt " (user supplied)"
    local cvl "full KN x KN (units and equations), iterated GLS = ML"
    if (`covn' == 2) local cvl "K x K across equations (Sigma_K x I_N), iterated GLS"
    di as txt "Error cov.     : " as res "`cvl'"
    di as txt "{hline 78}"
    if ("`ectlab'" == "_pvec_ec" | "`generate'" != "") {
        di as txt "Long-run relation (eq. 1): `yv' = a_i" _c
        local j 0
        foreach v of local xvars {
            local ++j
            local bj = `LRB'[1, `j']
            local sg = cond(`bj' < 0, "-", "+")
            di as txt " `sg' " as res %6.4f abs(`bj') as txt " `v'" _c
        }
        di
    }

    // linearity tests
    di
    di as txt "{bf:Linearity tests} against PSTR, equation by equation (LM_F, OHU eq. 12-13)"
    local hd "{hline 78}"
    di as txt "`hd'"
    di as txt %-14s "Equation" %-14s "Transition" _c
    forvalues k = 1/`taylor' {
        di as txt %16s "k = `k'" _c
    }
    di
    di as txt "`hd'"
    forvalues c = 1/`nc' {
        local sl : word `c' of `slabs'
        local l 0
        foreach v of local varlist {
            local ++l
            local row = (`c' - 1) * `K' + `l'
            local el = abbrev("D.`v'", 13)
            local sll = abbrev("`sl'", 13)
            if (`l' > 1) local sll ""
            di as txt %-14s "`el'" %-14s "`sll'" _c
            forvalues k = 1/`taylor' {
                local f = `LIN'[`row', 2 * `k' - 1]
                local p = `LIN'[`row', 2 * `k']
                local fs : di %8.3f `f'
                local ps : di %5.3f `p'
                di as res %16s "`fs' (`ps')" _c
            }
            if (`c' == `ci' & `l' == `cl') di as txt " <"
            else di
        }
    }
    di as txt "`hd'"
    di as txt "p-values in parentheses. k: order of the Taylor expansion. < : largest LM_F"
    di as txt "(selected transition variable). LM chi2 and pseudo-LRT in e(lintest)."
    if (`taylor' >= 3) {
        di
        di as txt "{bf:Choice of the transition function} (Terasvirta 1994; OHU Table 4), s = " ///
            as res "`slab'"
        di as txt "{hline 62}"
        di as txt %-14s "Equation" %16s "F1" %16s "F2" %16s "F3"
        di as txt "{hline 62}"
        local l 0
        foreach v of local varlist {
            local ++l
            local row = (`ci' - 1) * `K' + `l'
            local el = abbrev("D.`v'", 13)
            di as txt %-14s "`el'" _c
            forvalues k = 1/3 {
                local fs : di %8.3f `TER'[`row', 2 * `k' - 1]
                local ps : di %5.3f `TER'[`row', 2 * `k']
                di as res %16s "`fs' (`ps')" _c
            }
            di
        }
        di as txt "{hline 62}"
        local mtxt "m = 1 (F2 does not have the smallest p-value)"
        if (`m' == 2 & `mfix' == 0) local mtxt "m = 2 (F2 has the smallest p-value)"
        if (`mfix' > 0) local mtxt "m = `mfix' (set by switches())"
        di as txt "Selecting equation: `mtxt'"
    }
    if (!`nonlin') {
        di
        di as txt "Linearity is not rejected at " as res `alpha' as txt " (p = " as res %5.3f `plin' ///
            as txt "): the linear PVECM is reported"
        di as txt "(use {bf:force} to estimate the PSTRVEC anyway)."
    }

    // coefficient tables
    if (!`nonlin') {
        _xcv_lintab `BL' `VL' "`eqn'" "`varlist'" `"`xlabs'"' `q0'
    }
    else {
        local g = `INF'[1, 2]
        local graw = `INF'[1, 3]
        local sd = `INF'[1, 4]
        local conv = `INF'[1, 6]
        local P = colsof(`BN')
        local sg = sqrt(`VN'[`K' * 2 * `q0' + 1, `K' * 2 * `q0' + 1])
        if (`sg' == 0) local sg = .
        di
        di as txt "{bf:PSTRVEC} (OHU eq. 10-11), transition s = " as res "`slab'" ///
            as txt ", m = " as res "`m'"
        if (`m' == 1) di as txt "Regime 1: G = 0 (low s); regime 2: G = 1 (high s)"
        else di as txt "Regime 1: G = 0 (s between c1 and c2); regime 2: G = 1 (outer regime)"
        _xcv_nltab `BN' `VN' "`eqn'" "`varlist'" `"`xlabs'"' `q0'
        di as txt "{bf:Transition function}"
        di as txt "{hline 62}"
        di as txt %-24s "Parameter" %12s "Estimate" %12s "Std. err." %12s "z"
        di as txt "{hline 62}"
        di as txt %-24s "gamma (scale free)" as res %12.4f `g' %12.4f `sg' %12.2f `g' / `sg'
        di as txt %-24s "gamma / sd(s)^m" as res %12.4f `graw' %12.4f `sg' / `sd'^`m'
        forvalues j = 1/`m' {
            local cj = `BN'[1, `K' * 2 * `q0' + 1 + `j']
            local scj = sqrt(`VN'[`K' * 2 * `q0' + 1 + `j', `K' * 2 * `q0' + 1 + `j'])
            di as txt %-24s "c`j'" as res %12.4f `cj' %12.4f `scj' %12.2f `cj' / `scj'
        }
        di as txt "{hline 62}"
        if (`g' >= 999.9) {
            di as txt "gamma at its bound (1000): the transition is a sharp threshold. Its"
            di as txt "std. err. is not defined; the other std. errors are conditional on gamma."
        }
        if (!`conv') di as txt "(Nelder-Mead stopped before convergence; best point kept)"
        tempname GG
        matrix `GG' = `GV'
        mata: _xcv_Gv = st_matrix("`GG'")
        mata: st_numscalar("_xcv_gm", mean(_xcv_Gv))
        mata: st_numscalar("_xcv_gs", mean(_xcv_Gv :> 0.5))
        local gmean = _xcv_gm
        local gshare = _xcv_gs
        capture mata: mata drop _xcv_Gv
        capture scalar drop _xcv_gm _xcv_gs
        di as txt "Mean G = " as res %5.3f `gmean' as txt "; share of observations with G > 0.5 = " ///
            as res %5.3f `gshare'
        ereturn scalar gamma_std = `g'
        ereturn scalar gamma = `graw'
        ereturn scalar gamma_se = `sg'
        ereturn scalar sd_s = `sd'
        ereturn scalar gmean = `gmean'
        ereturn scalar share2 = `gshare'
        ereturn scalar converged = `conv'
        tempname CC
        matrix `CC' = `BN'[1, (`K' * 2 * `q0' + 2)...]
        ereturn matrix c = `CC'
    }

    // causality table
    di
    if (`nonlin') {
        di as txt "{bf:Regime-wise Granger causality} (Wald chi2; Li 2006; OHU Table 5)"
        local r2l "joint b = b~ = 0 (OHU)"
        if ("`r2'" == "sum") local r2l "b + b~ = 0"
        di as txt "Regime 1: G = 0, H0 on b.  Regime 2: G = 1, H0 `r2l'."
    }
    else di as txt "{bf:Granger causality} in the linear PVECM (Wald chi2)"
    di as txt "{hline 78}"
    if (`nonlin') di as txt %-10s "Dependent" %-21s "Cause (test)" %19s "Regime 1" %4s "" %19s "Regime 2"
    else di as txt %-10s "Dependent" %-21s "Cause (test)" %19s "Linear"
    di as txt %-31s "" %11s "chi2 (df)" %8s "p" %4s "" _c
    if (`nonlin') di as txt %11s "chi2 (df)" %8s "p"
    else di
    di as txt "{hline 78}"
    local r 0
    local l 0
    foreach v0 of local varlist {
        local ++l
        local depl = abbrev("D.`v0'", 9)
        local ++r
        _xcv_crow `CAU' `r' "`depl'" "ECT (long run)" `nonlin'
        foreach v of local varlist {
            if ("`v'" == "`v0'") continue
            local ++r
            local vl = abbrev("D.`v'", 12)
            _xcv_crow `CAU' `r' "" "`vl' (short)" `nonlin'
            local ++r
            local vj = abbrev("D.`v'", 8)
            _xcv_crow `CAU' `r' "" "ECT, `vj' (joint)" `nonlin'
        }
        if (`l' < `K') di as txt "{hline 78}"
    }
    di as txt "{hline 78}"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10. Short run: lags of the cause; long run: the"
    di as txt "ECT; joint: both (the stronger form of Granger causality)."

    // ------------------------------------------------------------------
    // stored results
    // ------------------------------------------------------------------
    ereturn matrix causality = `CAU'
    local lcn ""
    forvalues k = 1/`taylor' {
        local lcn "`lcn' F_k`k' p_k`k'"
    }
    matrix colnames `LIN' = `lcn' LM_k1 p_LM LRT_k1 p_LRT
    local lr ""
    forvalues c = 1/`nc' {
        forvalues l = 1/`K' {
            local lr "`lr' s`c':eq`l'"
        }
    }
    matrix rownames `LIN' = `lr'
    matrix rownames `TER' = `lr'
    matrix colnames `TER' = F1 p1 F2 p2 F3 p3
    ereturn matrix lintest = `LIN'
    ereturn matrix teras = `TER'
    ereturn matrix b_lin = `BL'
    ereturn matrix V_lin = `VL'
    if (`nonlin') {
        ereturn matrix Sigma = `SN'
        // graph data: unit, time, s, G
        tempname GS
        quietly {
            tempvar gi
            gen double `gi' = .
            mata: _xcv_tmp = st_matrix("`GV'")
            mata: st_store(selectindex(st_data(., "`touse'")), "`gi'", _xcv_tmp)
            capture mata: mata drop _xcv_tmp
            mkmat `ivar' `tvar' `svar' `gi' if `touse', matrix(`GS')
        }
        matrix colnames `GS' = id time s G
        ereturn matrix gs = `GS'
        ereturn matrix grid = `GRID'
    }
    else ereturn matrix Sigma = `SL'
    if ("`ectlab'" == "_pvec_ec" | "`generate'" != "") ereturn matrix lr_b = `LRB'
    ereturn local slabels `"`slabs'"'
    ereturn local q "`slab'"
    ereturn local qexp "`sx'"
    ereturn local r2test "`r2'"
    ereturn local cov "`covlab'"
    ereturn local model = cond(`nonlin', "pstrvec", "linear")
    ereturn local ect "`ectlab'"
    ereturn local depvars "`varlist'"
    ereturn local eqnames "`eqn'"
    ereturn local xlabels `"`xlabs'"'
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local title "PSTRVEC and regime-wise Granger causality"
    ereturn local cmdline `"xtptcoint causality `0'"'
    ereturn local estat_cmd "xtptcoint_estat"
    ereturn local cmd "xtptcoint_causality"
    global XPCL_method "causality"

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        capture noisily _xtptcointplot_cv `types', name(`name') export(`"`export'"')
    }
end

// Wald test into row r, regime column block cb of matrix M
program define _xcv_wald
    args M r cb hyp
    quietly test `hyp'
    local c0 = 3 * (`cb' - 1)
    matrix `M'[`r', `c0' + 1] = r(chi2)
    matrix `M'[`r', `c0' + 2] = r(df)
    matrix `M'[`r', `c0' + 3] = r(p)
end

// one row of the causality table
program define _xcv_crow
    args M r dep lab nonlin
    di as txt %-10s "`dep'" %-21s "`lab'" _c
    local nb = cond(`nonlin', 2, 1)
    forvalues b = 1/`nb' {
        local c0 = 3 * (`b' - 1)
        local x = `M'[`r', `c0' + 1]
        local d = `M'[`r', `c0' + 2]
        local p = `M'[`r', `c0' + 3]
        local st ""
        if (`p' < 0.10) local st "*"
        if (`p' < 0.05) local st "**"
        if (`p' < 0.01) local st "***"
        local xs : di %7.2f `x'
        local ds : di %1.0f `d'
        di as res %11s "`xs' (`ds')" %8.4f `p' as txt " " %-3s "`st'" _c
    }
    di
end

// linear PVECM table
program define _xcv_lintab
    args B V eqn vars xlabs q0
    di
    di as txt "{bf:Linear PVECM} (iterated GLS)"
    local l 0
    foreach e of local eqn {
        local ++l
        local v : word `l' of `vars'
        di as txt "{hline 62}"
        di as txt %-24s "D.`v'" %12s "Coef." %12s "Std. err." %10s "z" %4s ""
        di as txt "{hline 62}"
        forvalues j = 1/`q0' {
            local c = (`l' - 1) * `q0' + `j'
            local b = `B'[1, `c']
            local s = sqrt(`V'[`c', `c'])
            local xl : word `j' of `xlabs'
            _xcv_star `b' `s'
            di as txt %-24s abbrev("`xl'", 24) as res %12.4f `b' %12.4f `s' %10.2f `b' / `s' ///
                as txt " `r(st)'"
        }
    }
    di as txt "{hline 62}"
end

// PSTRVEC table: regime 1 (b), G-part (b~), regime 2 (b + b~)
program define _xcv_nltab
    args B V eqn vars xlabs q0
    local l 0
    foreach e of local eqn {
        local ++l
        local v : word `l' of `vars'
        di as txt "{hline 78}"
        di as txt %-18s "D.`v'" %20s "Regime 1 (b)" %20s "G-part (b~)" %20s "Regime 2 (b + b~)"
        di as txt %-18s "" %10s "coef" %10s "z" %10s "coef" %10s "z" %10s "coef" %10s "z"
        di as txt "{hline 78}"
        forvalues j = 1/`q0' {
            local c1 = (`l' - 1) * 2 * `q0' + `j'
            local c2 = `c1' + `q0'
            local b1 = `B'[1, `c1']
            local b2 = `B'[1, `c2']
            local s1 = sqrt(`V'[`c1', `c1'])
            local s2 = sqrt(`V'[`c2', `c2'])
            local b3 = `b1' + `b2'
            local s3 = sqrt(`V'[`c1', `c1'] + `V'[`c2', `c2'] + 2 * `V'[`c1', `c2'])
            local xl : word `j' of `xlabs'
            local out ""
            foreach k in 1 2 3 {
                _xcv_star `b`k'' `s`k''
                local zs : di %7.2f `b`k'' / `s`k''
                local bs : di %10.4f `b`k''
                local out `"`out'`bs'`zs'`r(st)'"'
                local pad = 3 - length("`r(st)'")
                local out `"`out'`=substr("   ", 1, `pad')'"'
            }
            di as txt %-18s abbrev("`xl'", 18) as res `"`out'"'
        }
    }
    di as txt "{hline 78}"
    di as txt "z: coefficient / standard error from the GLS information matrix."
    di as txt "*** p<0.01, ** p<0.05, * p<0.10 (normal)."
end

program define _xcv_star, rclass
    args b s
    local p = 2 * normal(-abs(`b' / `s'))
    local st ""
    if (`p' < 0.10) local st "*"
    if (`p' < 0.05) local st "**"
    if (`p' < 0.01) local st "***"
    return local st "`st'"
end
