*! xtptcoint_urtsh 1.0.0  03dec2026
*! Robust unit-root tests for a panel momentum-TAR model under cross-section
*! dependence (Shin 2011, The Korean Journal of Applied Statistics 24: 11-23);
*! called by xtptcoint urt ..., method(rtar)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urtsh, rclass
    version 14.0
    syntax varname(numeric) [if] [in] [, Method(string) TRend ELL(real 2) M(real 0) ///
        ROTation(string) NOUNITs Level(real 5) GRaph PLot(string) NAME(string)       ///
        EXPort(string)]

    local tr = ("`trend'" != "")
    if (`ell' < 0 | `m' < 0) {
        di as err "ell() and m() must be non-negative"
        exit 198
    }
    local rotation = lower("`rotation'")
    if ("`rotation'" == "" | "`rotation'" == "chol" | "`rotation'" == "cholesky" | "`rotation'" == "lu") local rot 1
    else if inlist("`rotation'", "sym", "symmetric") local rot 2
    else {
        di as err "rotation() must be {bf:chol} or {bf:sym}"
        exit 198
    }
    if (`level' <= 0 | `level' >= 100) {
        di as err "level() must lie strictly between 0 and 100"
        exit 198
    }

    // ------------------------------------------------------------------
    // panel: balanced and gap free
    // ------------------------------------------------------------------
    marksample touse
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
    preserve
    quietly {
        keep if `touse'
        sort `ivar' `tvar'
        tempvar gap nn
        by `ivar': gen double `gap' = `tvar' - `tvar'[_n - 1]
        count if !missing(`gap') & abs(`gap' - `delta') > 1e-8
        local ngap = r(N)
        by `ivar': gen long `nn' = _N
        summarize `nn', meanonly
        local nmin = r(min)
        local nmax = r(max)
        levelsof `ivar', local(ids)
        summarize `tvar', meanonly
        local t0 = r(min)
    }
    if (`ngap' > 0) {
        di as err "`varlist' has gaps in `tvar' within panels; a gap-free panel is required"
        exit 459
    }
    if (`nmin' != `nmax') {
        di as err "the panel is unbalanced (T from `nmin' to `nmax'); a balanced panel is required"
        exit 459
    }
    local T `nmin'
    local N : word count `ids'
    if (`N' < 2) {
        di as err "at least two panel units are required"
        exit 2001
    }
    if (`T' - 2 <= `N') {
        di as err "the covariance matrix of the N = `N' differenced series needs more than"
        di as err "N periods (T - 2 = `=`T'-2'); Shin (2011) uses Sigma_u = T^-1 sum z_t z_t'"
        exit 2001
    }
    if (`T' < 12) {
        di as err "T = `T' is too short"
        exit 2001
    }
    local unames ""
    foreach id of local ids {
        local lab : label (`ivar') `id'
        local lab = subinstr(`"`lab'"', " ", "_", .)
        local lab = abbrev(`"`lab'"', 12)
        local unames `"`unames' `"`lab'"'"'
    }
    local unames : list retokenize unames
    local tf : format `tvar'
    if (substr("`tf'", 1, 2) != "%t") local tf "%9.0g"

    // ------------------------------------------------------------------
    // engine
    // ------------------------------------------------------------------
    xtptcoint_shengine _xsh_main("`varlist'", `T', `tr', `ell', `m', `rot')
    if (scalar(_xsh_ok) == 0) {
        di as err "the test could not be computed: the covariance matrix of the differences"
        di as err "is singular, or a unit has no observation in one regime"
        exit 498
    }
    tempname U S IN YY ZS
    matrix `U'  = _xsh_unit
    matrix `S'  = _xsh_stat
    matrix `IN' = _xsh_info
    matrix `YY' = _xsh_Y
    matrix `ZS' = _xsh_zs
    capture matrix drop _xsh_unit _xsh_stat _xsh_info _xsh_Y _xsh_zs
    capture scalar drop _xsh_ok
    restore
    local Te  = `IN'[1, 1]
    local clp = `IN'[1, 3]
    local qup = `IN'[1, 4]
    local rbar = `IN'[1, 5]
    local lv = `level' / 100

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    local dl "constant (recursive mean)"
    if (`tr') local dl "linear trend (recursive OLS trend)"
    local rl "Cholesky (lower triangular)"
    if (`rot' == 2) local rl "symmetric square root"
    local ellf : di %4.2f `ell'
    local mf : di %4.2f `m'
    local clf : di %4.1f 100 * `clp'
    local quf : di %4.1f 100 * `qup'
    di
    di as txt "{bf:Shin (2011) robust unit-root tests, panel momentum-TAR model}"
    di as txt "dy_it = rho_1i (y_i,t-1 - mu_i,t-1) I(dy_i,t-1 > 0)"
    di as txt "      + rho_2i (y_i,t-1 - mu_i,t-1) I(dy_i,t-1 <= 0) + u_it       (eq. 2.1)"
    di as txt "H0: rho_1i = rho_2i = 0 for all i;  H1: rho_ki <= 0, some rho_ki < 0"
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T): " as res `T' ///
        as txt "  (used: " as res `Te' as txt ")"
    di as txt "Mean function  : " as res "`dl'"
    di as txt "Rotation       : " as res "`rl'" as txt " of Sigma_u = T^-1 sum z_t z_t'"
    local rbf : di %5.3f `rbar'
    di as txt "Dependence     : " as res "average correlation of the differences = " strtrim("`rbf'")
    di as txt "Huber constants: " as res "l = " strtrim("`ellf'") as txt " (errors), " ///
        as res "m = " strtrim("`mf'") as txt " (instruments)"
    if (`ell' > 0) di as txt "Discounted     : " as res strtrim("`clf'") "%" ///
        as txt " of rotated errors beyond +/- l;  up-regime share " as res strtrim("`quf'") "%"
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // units
    // ------------------------------------------------------------------
    if ("`nounits'" == "") {
        di
        di as txt "{bf:Individual results}"
        di as txt "{hline 78}"
        di as txt %-12s "" %6s "share" "  " %12s "up regime  " "  " %12s "down regime" ///
            "  " %8s "unit" %8s ""
        di as txt %-12s "Unit" %6s "up" "  " %8s "tau_1i" "    " "  " %8s "tau_2i" "    " ///
            "  " %8s "W-_i" %8s "p"
        di as txt "{hline 78}"
        forvalues i = 1/`N' {
            local u : word `i' of `unames'
            local u = abbrev("`u'", 11)
            _xsh_star `=`U'[`i', 3]'
            local s1 "`r(st)'"
            _xsh_star `=`U'[`i', 4]'
            local s2 "`r(st)'"
            _xsh_star `=`U'[`i', 8]'
            local s3 "`r(st)'"
            di as txt %-12s "`u'" as res %6.2f `U'[`i', 9] "  " %8.3f `U'[`i', 1] ///
                as txt " " %-3s "`s1'" "  " as res %8.3f `U'[`i', 2] as txt " " %-3s "`s2'" ///
                "  " as res %8.3f `U'[`i', 7] %8.3f `U'[`i', 8] as txt " " %-3s "`s3'"
        }
        di as txt "{hline 78}"
        di as txt "tau_ki: robust IV t ratio of rho_ki, N(0,1) under H0, left tail (stars);"
        di as txt "share up: fraction of periods with dy_i,t-1 > 0. W-_i = sum_k min(tau_ki,0)^2,"
        di as txt "chi-bar-square(2): the joint unit-root test of unit i, with p-value p."
    }

    // ------------------------------------------------------------------
    // panel
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Panel statistics} (Theorem 2.1)"
    di as txt "{hline 78}"
    di as txt %-22s "Statistic" %10s "Value" %10s "p-value" "      " "Null distribution"
    di as txt "{hline 78}"
    local n2 = 2 * `N'
    local n4 = 4 * `N'
    _xsh_prow "tau-bar"  `=`S'[4,1]' `=`S'[4,2]' "N(0,1), left tail"
    _xsh_prow "P (Fisher)" `=`S'[5,1]' `=`S'[5,2]' "chi2(`n4')"
    _xsh_prow "W-"        `=`S'[2,1]' `=`S'[2,2]' "chi-bar-square, 2N = `n2'"
    _xsh_prow "W-bar-"    `=`S'[3,1]' `=`S'[3,2]' "chi-bar-square, 2"
    _xsh_prow "W (Wald, two-sided)" `=`S'[1,1]' `=`S'[1,2]' "chi2(`n2')"
    di as txt "{hline 78}"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10. Rotation by Sigma_u removes the cross-section"
    di as txt "dependence; the sign-type instruments make every tau_ki asymptotically N(0,1)."
    di as txt "Shin's advice: tau-bar under weak dependence, P and W- under strong dependence."

    // conclusion: tau-bar under weak dependence, P under strong dependence
    // (Shin Sec. 3: average correlation above 0.6 in the strong design)
    local ps = `S'[4, 2]
    local src "tau-bar"
    if (`rbar' > 0.5) {
        local ps = `S'[5, 2]
        local src "P"
    }
    local concl ""
    local pmf : di %5.3f `ps'
    if (`ps' <= `lv') local concl "unit root rejected (`src' p = `pmf')"
    else local concl "unit root not rejected (`src' p = `pmf')"
    di
    di as txt "Conclusion at `level'%: " as res "`concl'"
    if (`rbar' > 0.5) di as txt "   (average correlation above 0.5: strong dependence, so P decides)"
    if (`ps' <= `lv') di as txt "   some units revert to their mean with asymmetric (TAR) adjustment"

    // ------------------------------------------------------------------
    // results
    // ------------------------------------------------------------------
    matrix colnames `U' = tau_up tau_down p_up p_down W_i p_W_i Wm_i p_Wm_i share_up n_up
    local rn ""
    foreach id of local ids {
        local rn "`rn' `id'"
    }
    matrix rownames `U' = `rn'
    matrix colnames `S' = stat pvalue df
    matrix rownames `S' = W W_minus Wbar_minus tau_bar P

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        capture noisily _xtptcointplot_sh `types', unit(`U') stat(`S') y(`YY') zs(`ZS') ///
            ell(`ell') t0(`t0') delta(`delta') tf(`tf') units(`unames') depvar(`varlist') ///
            name(`name') export(`"`export'"')
    }

    capture matrix drop _xpcL_shU _xpcL_shS _xpcL_shY _xpcL_shZ
    matrix _xpcL_shU = `U'
    matrix _xpcL_shS = `S'
    matrix _xpcL_shY = `YY'
    matrix _xpcL_shZ = `ZS'
    global XPCL_method "rtar"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_shinfo "`ell' `t0' `delta' `tf'"

    return scalar N = `N'
    return scalar T = `T'
    return scalar T_est = `Te'
    return scalar ell = `ell'
    return scalar m = `m'
    return scalar tau_bar = `S'[4, 1]
    return scalar p_tau_bar = `S'[4, 2]
    return scalar P = `S'[5, 1]
    return scalar p_P = `S'[5, 2]
    return scalar W_minus = `S'[2, 1]
    return scalar p_W_minus = `S'[2, 2]
    return scalar Wbar_minus = `S'[3, 1]
    return scalar p_Wbar_minus = `S'[3, 2]
    return scalar W = `S'[1, 1]
    return scalar p_W = `S'[1, 2]
    return scalar share_up = `qup'
    return scalar rho_bar = `rbar'
    return local method "rtar"
    local dlr "constant"
    if (`tr') local dlr "trend"
    return local det "`dlr'"
    local rr "chol"
    if (`rot' == 2) local rr "sym"
    return local rotation "`rr'"
    return local conclusion "`concl'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    return local cmd "xtptcoint urt"
    return matrix units = `U'
    return matrix stats = `S'
end

program define _xsh_star, rclass
    args p
    local st ""
    if (!missing(`p')) {
        if (`p' <= 0.10) local st "*"
        if (`p' <= 0.05) local st "**"
        if (`p' <= 0.01) local st "***"
    }
    return local st "`st'"
end

program define _xsh_prow
    args lab v p dist
    local vf : di %10.4f `v'
    local pf : di %10.4f `p'
    _xsh_star `p'
    local st "`r(st)'"
    di as txt %-22s `"`lab'"' as res %10s "`vf'" %10s "`pf'" as txt " " %-3s "`st'" ///
        "  " "`dist'"
end
