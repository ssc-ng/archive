*! xtptcoint_ecm 1.0.0  03dec2026
*! Panel smooth transition error-correction model (PSTR-ECM) of Bereau,
*! Lopez-Villavicencio and Mignon (2010), Economic Modelling 27: 404-416;
*! called by xtptcoint ecm
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step-to-equation map
*   step 1   long-run relation y_it = mu_i + b'x_it by panel DOLS (eq. 12);
*            misalignment z_it = y_it - mu_i - b'x_it (eq. 7)
*   step 2   linear ECM dy_it = mu_i + theta z_i,t-1 + beta'dx_it + e_it
*            (eq. 13), within estimator with cluster-robust s.e.
*   step 3   homogeneity (linearity) tests of Gonzalez et al. (eqs. 4-8 of
*            GTvDY 2017), transition variable z_i,t-1 or dy_i,t-1; the order m
*            is the one with the smallest p-value, BIC breaking ties (Sec. 4.3,
*            footnote 23)
*   step 4   PSTR-ECM (eqs. 5-6): dy_it = mu_i + theta z_i,t-1 + beta'dx_it
*            + [theta* z_i,t-1 + beta*'dx_it] g(s_it; gamma, c) + e_it,
*            fitted by xtpstr (NLS after the within transformation)
*   output   theta and theta + theta* with t-statistics, gamma and c
*            (Tables 2-3); half-lives ln(0.5)/ln|1 + theta| per regime

program define xtptcoint_ecm, eclass
    version 14.0
    syntax varlist(min=2 numeric) [if] [in] [, ECT(varname numeric)          ///
        GENerate(name) REPLACE DOLS(string) LEADs(integer 1) LAGs(integer 1) ///
        SR(varlist numeric ts) ARlags(integer 0) THReshold(string)           ///
        Switches(string) ALPha(real 0.05) FORCE TIMEfe Level(cilevel)        ///
        GRaph PLot(string) NAME(string) EXPort(string)]

    capture findfile xtpstr.ado
    if (_rc) {
        di as err "{bf:xtptcoint ecm} fits step 4 with {bf:xtpstr} (PTFrontier);"
        di as err "install it first: {stata ssc install xtpstr}"
        exit 199
    }
    if (`leads' < 0 | `lags' < 0) {
        di as err "leads() and lags() must be non-negative"
        exit 198
    }
    if (`arlags' < 0) {
        di as err "arlags() must be non-negative"
        exit 198
    }
    if (`alpha' <= 0 | `alpha' >= 1) {
        di as err "alpha() must lie in (0, 1)"
        exit 198
    }
    local dols = lower("`dols'")
    local meth 1
    local dlab "pooled (Kao-Chiang, Mark-Sul)"
    if ("`dols'" == "" | "`dols'" == "pooled") local meth 1
    else if ("`dols'" == "groupmean" | "`dols'" == "gm") {
        local meth 2
        local dlab "group mean (Pedroni 2001)"
    }
    else {
        di as err "dols() must be {bf:pooled} or {bf:groupmean}"
        exit 198
    }
    local switches = lower("`switches'")
    local mfix 0
    if ("`switches'" == "" | "`switches'" == "auto") local mfix 0
    else if ("`switches'" == "1") local mfix 1
    else if ("`switches'" == "2") local mfix 2
    else {
        di as err "switches() must be 1, 2 or auto"
        exit 198
    }

    // ------------------------------------------------------------------
    // panel set-up: gap free, unbalanced allowed
    // ------------------------------------------------------------------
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
    marksample touse
    gettoken depvar xvars : varlist
    local xvars = trim("`xvars'")
    local k : word count `xvars'
    tempvar gap idn
    qui bysort `touse' `ivar' (`tvar'): gen byte `gap' = (_n > 1 & ///
        (`tvar' - `tvar'[_n - 1]) != `delta') if `touse'
    qui count if `gap' == 1 & `touse'
    if (r(N) > 0) {
        di as err "gaps in the time variable within panels; step 1 needs consecutive periods"
        exit 459
    }
    qui egen long `idn' = group(`ivar') if `touse'
    sort `ivar' `tvar'

    // misalignment variable
    local zname "_ecm_z"
    if ("`generate'" != "") local zname "`generate'"
    if ("`ect'" == "") {
        capture confirm new variable `zname'
        if (_rc) {
            if ("`zname'" == "_ecm_z" | "`replace'" != "") qui drop `zname'
            else {
                di as err "variable {bf:`zname'} already exists; add {bf:replace}"
                exit 110
            }
        }
    }

    // ------------------------------------------------------------------
    // step 1: panel DOLS (eq. 12) and the misalignment (eq. 7)
    // ------------------------------------------------------------------
    tempname B V U
    if ("`ect'" == "") {
        xtptcoint_ecengine _xec_dols("`idn' `tvar' `depvar' `xvars'", "`touse'", ///
            `k', `leads', `lags', `meth')
        if (scalar(_xec_ok) != 1) {
            local bad = scalar(_xec_bad)
            capture scalar drop _xec_ok _xec_bad
            di as err "unit `bad' is too short for DOLS with `leads' lead(s) and `lags' lag(s)"
            exit 2001
        }
        matrix `B' = _xec_b
        matrix `V' = _xec_V
        matrix `U' = _xec_unit
        capture scalar drop _xec_ok _xec_bad
        capture matrix drop _xec_b _xec_V _xec_unit
        matrix colnames `B' = `xvars'
        matrix colnames `V' = `xvars'
        matrix rownames `V' = `xvars'
        tempvar fit mu
        qui gen double `fit' = `depvar' if `touse'
        forvalues j = 1/`k' {
            local xj : word `j' of `xvars'
            qui replace `fit' = `fit' - `B'[1, `j'] * `xj' if `touse'
        }
        qui bysort `ivar': egen double `mu' = mean(`fit') if `touse'
        qui gen double `zname' = `fit' - `mu' if `touse'
        label variable `zname' "misalignment y - mu_i - b'x (xtptcoint ecm)"
        sort `ivar' `tvar'
    }
    else {
        local zname "`ect'"
    }

    // ------------------------------------------------------------------
    // ECM regressors, transition variable, common sample
    // ------------------------------------------------------------------
    if ("`sr'" == "") {
        foreach v of local xvars {
            local sr "`sr' D.`v'"
        }
        local sr = trim("`sr'")
    }
    local ar ""
    if (`arlags' > 0) local ar "L(1/`arlags')D.`depvar'"
    local thr = lower("`threshold'")
    local thrlab ""
    if ("`thr'" == "" | "`thr'" == "ect" | "`thr'" == "z") {
        local qv "L.`zname'"
        local thrlab "ect"
    }
    else if ("`thr'" == "dy") {
        local qv "LD.`depvar'"
        local thrlab "dy"
    }
    else {
        local qv "`threshold'"
        local thrlab "var"
    }
    local rhs "L.`zname' `sr' `ar'"
    tempvar s2 tq
    qui gen byte `s2' = `touse'
    markout `s2' D.`depvar' L.`zname' `sr' `ar'
    qui gen double `tq' = `qv' if `s2'
    markout `s2' `tq'
    qui count if `s2'
    local nobs = r(N)
    if (`nobs' == 0) error 2000
    local tf ""
    if ("`timefe'" != "") local tf "i.`tvar'"

    // ------------------------------------------------------------------
    // step 2: linear ECM (eq. 13)
    // ------------------------------------------------------------------
    qui xtreg D.`depvar' `rhs' `tf' if `s2', fe vce(cluster `ivar')
    local thl = _b[L.`zname']
    local thl_se = _se[L.`zname']
    local thl_t = `thl' / `thl_se'
    local thl_p = 2 * ttail(e(df_r), abs(`thl_t'))
    local ng = e(N_g)
    local gmin = e(g_min)
    local gmax = e(g_max)
    _xec_hl `thl'
    local hl0 = r(hl)

    // ------------------------------------------------------------------
    // step 3: homogeneity tests, m = 1, 2
    // ------------------------------------------------------------------
    local tfo ""
    if ("`timefe'" != "") local tfo "timefe"
    qui xtpstrtest D.`depvar' `rhs' if `s2', threshold(`qv') maxm(2) `tfo'
    tempname LT
    local qtag = strtoname("`qv'")
    matrix `LT' = r(lin_`qtag')
    local p1 = `LT'[1, 4]
    local p2 = `LT'[2, 4]

    local model "pstr"
    local msel = `mfix'
    local why ""
    if (`mfix' == 0) {
        local rj1 = (`p1' < `alpha')
        local rj2 = (`p2' < `alpha')
        if (!`rj1' & !`rj2' & "`force'" == "") {
            local model "linear"
            local msel 0
        }
        else {
            local c1 = (`rj1' | ("`force'" != "" & !`rj2'))
            local c2 = (`rj2' | ("`force'" != "" & !`rj1'))
            if (`c1' & !`c2') local msel 1
            if (`c2' & !`c1') local msel 2
            if (`c1' & `c2') {
                local pr1 : di %6.4f `p1'
                local pr2 : di %6.4f `p2'
                if ("`pr1'" != "`pr2'") {
                    local msel 1
                    if (`p2' < `p1') local msel 2
                    local why "smallest LM_F p-value"
                }
                else local msel = -1
            }
            else local why "the only order rejecting linearity"
        }
    }
    else local why "set by switches()"

    // ------------------------------------------------------------------
    // step 4: PSTR-ECM (eqs. 5-6)
    // ------------------------------------------------------------------
    local bic1 = .
    local bic2 = .
    if ("`model'" == "pstr") {
        if (`msel' == -1) {
            tempname h1
            _xec_fit D.`depvar' `rhs' if `s2', threshold(`qv') transitions(1) ///
                switches(1) `tfo' notable
            local bic1 = e(bic)
            _estimates hold `h1'
            _xec_fit D.`depvar' `rhs' if `s2', threshold(`qv') transitions(1) ///
                switches(2) `tfo' notable
            local bic2 = e(bic)
            if (`bic1' <= `bic2') {
                _estimates unhold `h1'
                local msel 1
            }
            else {
                _estimates drop `h1'
                local msel 2
            }
            local why "equal p-values, smaller BIC"
        }
        else {
            _xec_fit D.`depvar' `rhs' if `s2', threshold(`qv') transitions(1) ///
                switches(`msel') `tfo' notable
        }
    }

    // ------------------------------------------------------------------
    // display
    // ------------------------------------------------------------------
    local Tl = `gmin'
    local Tu = `gmax'
    di
    di as txt "Panel smooth transition error-correction model (PSTR-ECM)"
    di as txt "Bereau, Lopez-Villavicencio and Mignon (2010), Economic Modelling 27"
    di as txt "Panel: " as res "`ivar'" as txt "   time: " as res "`tvar'" ///
        as txt "   N = " as res `ng' as txt "   T_i = " as res `Tl' as txt "-" ///
        as res `Tu' as txt "   obs = " as res `nobs'
    if ("`ect'" == "") {
        di
        di as txt "Step 1. Long-run relation by panel DOLS (eq. 12), `dlab'"
        di as txt "        leads = " as res `leads' as txt ", lags = " as res `lags' ///
            as txt "; s.e. from unit long-run variances (Bartlett)"
        di as txt "{hline 13}{c TT}{hline 46}"
        di as txt %12s abbrev("`depvar'", 12) " {c |}" ///
            "      Coef.   Std. err.        t    P>|t|"
        di as txt "{hline 13}{c +}{hline 46}"
        forvalues j = 1/`k' {
            local xj : word `j' of `xvars'
            local bj = `B'[1, `j']
            local sj = sqrt(`V'[`j', `j'])
            local tj = `bj' / `sj'
            local pj = 2 * normal(-abs(`tj'))
            _xec_star `pj'
            di as txt %12s abbrev("`xj'", 12) " {c |}" as res %11.4f `bj' %11.4f `sj' ///
                %9.2f `tj' %9.3f `pj' as txt " `r(s)'"
        }
        di as txt "{hline 13}{c BT}{hline 46}"
        di as txt "Misalignment z = y - mu_i - b'x (eq. 7) stored in " as res "`zname'"
    }
    else {
        di
        di as txt "Step 1. Misalignment supplied by the user: " as res "`zname'"
    }
    di
    di as txt "Step 2. Linear ECM (eq. 13), within estimator, cluster-robust s.e."
    _xec_star `thl_p'
    local hls "no reversion"
    if (`hl0' < .) local hls : di %6.2f `hl0'
    di as txt "  theta = " as res %8.4f `thl' as txt "  (t = " as res %6.2f `thl_t' ///
        as txt ", p = " as res %5.3f `thl_p' as txt ") `r(s)'   half-life = " ///
        as res trim("`hls'")
    di
    di as txt "Step 3. Homogeneity tests (Gonzalez et al.), transition variable " ///
        as res "`qv'"
    di as txt "{hline 5}{c TT}{hline 52}"
    di as txt "  m  {c |}   LM_chi2   p-value      LM_F   p-value   HAC p"
    di as txt "{hline 5}{c +}{hline 52}"
    forvalues mm = 1/2 {
        di as txt %3.0f `mm' "  {c |}" as res %10.3f `LT'[`mm', 1] %10.4f `LT'[`mm', 2] ///
            %10.3f `LT'[`mm', 3] %10.4f `LT'[`mm', 4] %8.4f `LT'[`mm', 6]
    }
    di as txt "{hline 5}{c BT}{hline 52}"
    if ("`model'" == "linear") {
        local al : di %4.2f `alpha'
        di as txt "Linearity is not rejected at " as res "`al'" as txt " for m = 1, 2:"
        di as txt "the linear ECM of step 2 is the model (as {it:Linear} in Tables 2-3)."
        di as txt "Add {bf:force} to fit the PSTR-ECM anyway."
    }
    else {
        local mlab "logistic, m = `msel'"
        di as txt "Order: m = " as res `msel' as txt " (`why')"
        di
        di as txt "Step 4. PSTR-ECM (eqs. 5-6), " as res "`mlab'" as txt ", NLS (xtpstr)"
        di as txt "{hline 13}{c TT}{hline 31}{c TT}{hline 31}"
        di as txt "             {c |}  Regime 1: g = 0 (theta)      " ///
            "{c |}  Regime 2: g = 1 (theta+theta*)"
        di as txt %12s "" " {c |}" "     Coef.       t    P>|z|     " ///
            "{c |}     Coef.       t    P>|z|"
        di as txt "{hline 13}{c +}{hline 31}{c +}{hline 31}"
        local vlist "L.`zname' `sr'"
        if (`arlags' > 0) {
            forvalues a = 1/`arlags' {
                local vlist "`vlist' L`a'D.`depvar'"
            }
        }
        tempname RG
        local nv : word count `vlist'
        matrix `RG' = J(`nv', 6, .)
        local i = 0
        foreach v of local vlist {
            local i = `i' + 1
            local b1 = _b[Linear:`v']
            local s1 = _se[Linear:`v']
            qui lincom _b[Linear:`v'] + _b[Nonlinear:`v']
            local b2 = r(estimate)
            local s_2 = r(se)
            local t1 = `b1' / `s1'
            local t2 = `b2' / `s_2'
            local q1 = 2 * normal(-abs(`t1'))
            local q2 = 2 * normal(-abs(`t2'))
            matrix `RG'[`i', 1] = `b1'
            matrix `RG'[`i', 2] = `s1'
            matrix `RG'[`i', 3] = `q1'
            matrix `RG'[`i', 4] = `b2'
            matrix `RG'[`i', 5] = `s_2'
            matrix `RG'[`i', 6] = `q2'
            _xec_star `q1'
            local st1 "`r(s)'"
            _xec_star `q2'
            local st2 "`r(s)'"
            local lab "`v'"
            if (`i' == 1) local lab "ect (z_t-1)"
            di as txt %12s abbrev("`lab'", 12) " {c |}" as res %10.4f `b1' %8.2f `t1' ///
                %8.3f `q1' as txt " " %-3s "`st1'" " {c |}" as res %10.4f `b2' %8.2f `t2' ///
                %8.3f `q2' as txt " `st2'"
            if (`i' == 1) {
                local th1 = `b1'
                local th1_se = `s1'
                local th2 = `b2'
                local th2_se = `s_2'
            }
        }
        di as txt "{hline 13}{c BT}{hline 31}{c BT}{hline 31}"
        matrix rownames `RG' = `vlist'
        matrix colnames `RG' = b_regime1 se_regime1 p_regime1 b_regime2 se_regime2 p_regime2
        local gam = e(gamma)
        local gst = e(gamma_std)
        local cc1 = e(c1)
        local ctxt : di %8.4f `cc1'
        if (`msel' == 2) {
            local cc2 = e(c2)
            local ctxt "`ctxt', `: di %8.4f `cc2''"
        }
        di as txt "gamma = " as res %9.3f `gam' as txt ", gamma x sd(s)^m = " ///
            as res %8.3f `gst' as txt ";  c = " as res trim("`ctxt'")
        if (`gst' >= 999.9 & `gst' < .) {
            di as txt "(gamma at the upper bound of xtpstr: the transition is a sharp threshold)"
        }
        _xec_hl `th1'
        local hl1 = r(hl)
        _xec_hl `th2'
        local hl2 = r(hl)
        local h0 "no reversion"
        local h1s "no reversion"
        local h2s "no reversion"
        if (`hl0' < .) local h0 : di %5.2f `hl0'
        if (`hl1' < .) local h1s : di %5.2f `hl1'
        if (`hl2' < .) local h2s : di %5.2f `hl2'
        di as txt "Half-lives (periods): linear " as res trim("`h0'") as txt ", regime 1 " ///
            as res trim("`h1s'") as txt ", regime 2 " as res trim("`h2s'")
        tempvar gv
        qui predict double `gv' if e(sample), g
        qui sum `gv' if e(sample)
        local gmean = r(mean)
        qui count if `gv' > 0.5 & e(sample)
        local sh2 = r(N) / e(N)
        di as txt "Mean of g = " as res %5.3f `gmean' as txt ";  share of observations with g > 0.5 = " ///
            as res %5.3f `sh2'
        di as txt "*** p<0.01, ** p<0.05, * p<0.10.  Cluster-robust s.e. by panel;" ///
            " type {bf:xtpstr} for the full table."
    }

    // ------------------------------------------------------------------
    // stored results (added to the e() of xtpstr, or of the linear ECM)
    // ------------------------------------------------------------------
    if ("`ect'" == "") {
        ereturn matrix ecm_beta = `B', copy
        ereturn matrix ecm_V = `V', copy
        ereturn matrix ecm_dolsunit = `U', copy
    }
    ereturn matrix ecm_lintest = `LT', copy
    if ("`model'" == "pstr") {
        ereturn matrix ecm_regimes = `RG', copy
        ereturn scalar ecm_theta1 = `th1'
        ereturn scalar ecm_theta1_se = `th1_se'
        ereturn scalar ecm_theta2 = `th2'
        ereturn scalar ecm_theta2_se = `th2_se'
        ereturn scalar ecm_hl1 = `hl1'
        ereturn scalar ecm_hl2 = `hl2'
        ereturn scalar ecm_gmean = `gmean'
        ereturn scalar ecm_share2 = `sh2'
    }
    ereturn scalar ecm_theta_lin = `thl'
    ereturn scalar ecm_theta_lin_se = `thl_se'
    ereturn scalar ecm_hl_lin = `hl0'
    ereturn scalar ecm_p_m1 = `p1'
    ereturn scalar ecm_p_m2 = `p2'
    ereturn scalar ecm_msel = `msel'
    ereturn scalar ecm_leads = `leads'
    ereturn scalar ecm_lags = `lags'
    ereturn scalar ecm_arlags = `arlags'
    ereturn scalar ecm_alpha = `alpha'
    ereturn local ecm_model "`model'"
    ereturn local ecm_dols "`dols'"
    ereturn local ecm_depvar "`depvar'"
    ereturn local ecm_xvars "`xvars'"
    ereturn local ecm_sr "`sr'"
    ereturn local ecm_z "`zname'"
    ereturn local ecm_q "`qv'"
    ereturn local ecm_qtype "`thrlab'"
    ereturn local ecm_ivar "`ivar'"
    ereturn local ecm_tvar "`tvar'"
    ereturn local ecm_cmd "xtptcoint ecm"
    global XPCL_method "ecm"

    if ("`graph'" != "" | "`plot'" != "" | "`export'" != "") {
        local pt "`plot'"
        if ("`pt'" == "") local pt "all"
        local nopt ""
        if ("`name'" != "") local nopt "name(`name')"
        local eopt ""
        if ("`export'" != "") local eopt `"export(`export')"'
        xtptcointplot `pt', `nopt' `eopt'
    }
end

// xtpstr fit with the optimizer's step messages kept off the screen; on
// failure the fit is rerun visibly so that the error is shown
program define _xec_fit, eclass
    capture quietly xtpstr `0'
    if (_rc) {
        local rc = _rc
        di as err "PSTR-ECM fit by xtpstr failed (r(`rc')); rerunning it visibly:"
        xtpstr `0'
        exit `rc'
    }
end

// half-life ln(0.5)/ln|1 + theta| for an adjustment coefficient theta
program define _xec_hl, rclass
    args th
    local a = abs(1 + `th')
    local hl = .
    if (`th' < 0 & `a' < 1) {
        if (`a' == 0) local hl = 0
        else local hl = ln(0.5) / ln(`a')
    }
    return scalar hl = `hl'
end

program define _xec_star, rclass
    args p
    local s ""
    if (`p' < 0.10) local s "*"
    if (`p' < 0.05) local s "**"
    if (`p' < 0.01) local s "***"
    return local s "`s'"
end
