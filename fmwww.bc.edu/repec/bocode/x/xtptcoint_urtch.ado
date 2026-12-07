*! xtptcoint_urtch 1.0.0  03dec2026
*! Nonlinear IV unit-root tests in panels with cross-sectional dependency
*! (Chang 2002, Journal of Econometrics 110: 261-292); called by
*! xtptcoint urt ..., method(nliv)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urtch, rclass
    version 14.0
    syntax varname(numeric) [if] [in] [, Method(string) TRend NOConstant      ///
        Lags(integer -1) MAXLags(integer 4) IC(string) K(real 3) NOUNITs     ///
        Level(real 5) GRaph PLot(string) NAME(string) EXPort(string)]

    local det 1
    if ("`trend'" != "") local det 2
    if ("`noconstant'" != "") {
        if ("`trend'" != "") {
            di as err "options {bf:trend} and {bf:noconstant} may not be combined"
            exit 198
        }
        local det 0
    }
    local ic = lower("`ic'")
    if ("`ic'" == "" | "`ic'" == "bic" | "`ic'" == "sic") local icn 1
    else if ("`ic'" == "aic") local icn 2
    else {
        di as err "ic() must be {bf:bic} or {bf:aic}"
        exit 198
    }
    if (`k' <= 0) {
        di as err "k() must be positive"
        exit 198
    }
    if (`maxlags' < 0) {
        di as err "maxlags() must be non-negative"
        exit 198
    }
    if (`level' <= 0 | `level' >= 100) {
        di as err "level() must lie strictly between 0 and 100"
        exit 198
    }

    // ------------------------------------------------------------------
    // panel: gap free, unbalanced allowed (Chang 2002, Sec. 2)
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
        tempvar gap nn tix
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
        gen long `tix' = round((`tvar' - `t0') / `delta') + 1
    }
    if (`ngap' > 0) {
        di as err "`varlist' has gaps in `tvar' within panels; a gap-free panel is required"
        exit 459
    }
    local N : word count `ids'
    if (`N' < 1) {
        di as err "no observations"
        exit 2000
    }
    if (`nmin' < 15) {
        di as err "a unit has only `nmin' observations; at least 15 are required"
        exit 2001
    }
    if (`lags' >= 0 & `nmin' - `lags' - 2 < 10) {
        di as err "lags(`lags') leaves fewer than 10 observations in the shortest unit"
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
    tempvar idn
    quietly egen long `idn' = group(`ivar')
    capture scalar drop _xch_bad
    xtptcoint_chengine _xch_main("`idn' `tix' `varlist'", `det', `lags', `maxlags', `icn', `k')
    if (scalar(_xch_ok) == 0) {
        local bad = scalar(_xch_bad)
        local bu : word `bad' of `unames'
        di as err "the IV estimator could not be computed for unit `bu'"
        di as err "(constant series or singular instrument matrix)"
        capture scalar drop _xch_ok _xch_bad
        exit 498
    }
    tempname U S L
    matrix `U' = _xch_unit
    matrix `S' = _xch_stat
    matrix `L' = _xch_L
    capture matrix drop _xch_unit _xch_stat _xch_L
    capture scalar drop _xch_ok _xch_bad
    restore
    local lv = `level' / 100
    local SN = `S'[1, 1]
    local pSN = `S'[1, 2]

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    local dl "constant, adaptive demeaning (Sec. 5, eq. 25)"
    if (`det' == 2) local dl "linear trend, adaptive detrending (Sec. 5, eq. 29)"
    if (`det' == 0) local dl "none (eq. 8)"
    local lagl "BIC, maximum `maxlags'"
    if (`icn' == 2) local lagl "AIC, maximum `maxlags'"
    if (`lags' >= 0) local lagl "fixed at `lags'"
    local kf : di %4.2f `k'
    local Tl "`nmin'"
    if (`nmin' != `nmax') local Tl "`nmin' to `nmax' (unbalanced)"
    di
    di as txt "{bf:Chang (2002) nonlinear IV unit-root tests, panel with cross-section dependence}"
    di as txt "y_it = alpha_i y_i,t-1 + sum_k alpha_ik dy_i,t-k + e_it              (eq. 8)"
    di as txt "IV with instruments F(y_i,t-1) = y_i,t-1 exp(-c_i|y_i,t-1|), dy_i,t-k (eq. 9)"
    di as txt "H0: alpha_i = 1 for all i;  H1: |alpha_i| < 1 for some i"
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T_i): " as res "`Tl'"
    di as txt "Deterministics : " as res "`dl'"
    di as txt "Lag order p_i  : " as res "`lagl'"
    di as txt "IGF constant   : " as res "K = " strtrim("`kf'") ///
        as txt ", c_i = K / (sqrt(T_i) s(dy_i))  (Sec. 6)"
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // units
    // ------------------------------------------------------------------
    local dfcv = -2.86
    if (`det' == 2) local dfcv = -3.41
    if (`det' == 0) local dfcv = -1.95
    if ("`nounits'" == "") {
        di
        di as txt "{bf:Individual results}"
        di as txt "{hline 78}"
        di as txt %-11s "Unit" %3s "p" %6s "T_i" %9s "alpha_i" %9s "Z_i" "    " ///
            %7s "p" "  " %17s "[95% conf. int.]" "  " %7s "t_ADF"
        di as txt "{hline 78}"
        forvalues i = 1/`N' {
            local u : word `i' of `unames'
            local u = abbrev("`u'", 10)
            _xch_star `=`U'[`i', 7]'
            local s1 "`r(st)'"
            local sa ""
            if (`U'[`i', 10] < `dfcv') local sa "*"
            di as txt %-11s "`u'" as res %3.0f `U'[`i', 1] %6.0f `U'[`i', 2] ///
                %9.4f `U'[`i', 4] %9.3f `U'[`i', 6] as txt " " %-3s "`s1'" ///
                as res %7.3f `U'[`i', 7] "  " %8.4f `U'[`i', 8] " " %8.4f `U'[`i', 9] ///
                "  " %7.3f `U'[`i', 10] as txt "`sa'"
        }
        di as txt "{hline 78}"
        di as txt "Z_i: nonlinear IV t ratio of alpha_i = 1, N(0,1) under H0 (Theorem 3.3),"
        di as txt "left tail, p its p-value; the interval is eq. (20), valid for |alpha_i| <= 1."
        di as txt "t_ADF: OLS ADF t ratio (Dickey-Fuller distribution); * below the asymptotic"
        di as txt "5% value " %5.2f `dfcv' ". T_i: observations in the regression."
    }

    // ------------------------------------------------------------------
    // panel
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Panel statistics}"
    di as txt "{hline 78}"
    di as txt %-24s "Statistic" %10s "Value" %10s "p-value" "      " "Null distribution"
    di as txt "{hline 78}"
    _xch_prow "S_N (eq. 21)" `SN' `pSN' "N(0,1), left tail (Thm 4.3)"
    local tbf : di %10.4f `S'[1, 3]
    di as txt %-24s "t-bar of the ADF t ratios" as res %10s "`tbf'" as txt %10s "" ///
        "      " "reference (IPS type)"
    _xch_prow "CD (IV residuals)" `=`S'[1, 4]' `=`S'[1, 5]' "N(0,1), two-sided"
    di as txt "{hline 78}"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10. The Z_i are asymptotically independent across"
    di as txt "units even under cross-section dependence (Lemma 4.2), so S_N needs no"
    di as txt "bootstrap and no tabulated critical values; N may be small or large."

    local pmf : di %5.3f `pSN'
    local concl ""
    if (`pSN' <= `lv') local concl "unit root rejected (S_N p = `pmf')"
    else local concl "unit root not rejected (S_N p = `pmf')"
    di
    di as txt "Conclusion at `level'%: " as res "`concl'"
    if (`pSN' <= `lv') di as txt "   at least one unit is stationary; see the individual Z_i"

    // ------------------------------------------------------------------
    // results
    // ------------------------------------------------------------------
    matrix colnames `U' = lags T_i c_i alpha se Z p_Z lo95 hi95 t_adf
    local rn ""
    foreach id of local ids {
        local rn "`rn' `id'"
    }
    matrix rownames `U' = `rn'
    matrix colnames `S' = S_N p_S_N tbar_adf CD p_CD N
    matrix colnames `L' = unit tindex y y_adj F

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        capture noisily _xtptcointplot_ch `types', unit(`U') stat(`S') long(`L') ///
            det(`det') k(`k') t0(`t0') delta(`delta') tf(`tf') units(`unames')   ///
            depvar(`varlist') name(`name') export(`"`export'"')
    }

    capture matrix drop _xpcL_chU _xpcL_chS _xpcL_chL
    matrix _xpcL_chU = `U'
    matrix _xpcL_chS = `S'
    matrix _xpcL_chL = `L'
    global XPCL_method "nliv"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_chinfo "`det' `k' `t0' `delta' `tf'"

    return scalar N = `N'
    return scalar Tmin = `nmin'
    return scalar Tmax = `nmax'
    return scalar K = `k'
    return scalar S_N = `SN'
    return scalar p_S_N = `pSN'
    return scalar tbar_adf = `S'[1, 3]
    return scalar CD = `S'[1, 4]
    return scalar p_CD = `S'[1, 5]
    return local method "nliv"
    local dlr "constant"
    if (`det' == 2) local dlr "trend"
    if (`det' == 0) local dlr "none"
    return local det "`dlr'"
    return local conclusion "`concl'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    return local cmd "xtptcoint urt"
    return matrix units = `U'
end

program define _xch_star, rclass
    args p
    local st ""
    if (!missing(`p')) {
        if (`p' <= 0.10) local st "*"
        if (`p' <= 0.05) local st "**"
        if (`p' <= 0.01) local st "***"
    }
    return local st "`st'"
end

program define _xch_prow
    args lab v p dist
    local vf : di %10.4f `v'
    local pf : di %10.4f `p'
    _xch_star `p'
    local st "`r(st)'"
    di as txt %-24s `"`lab'"' as res %10s "`vf'" %10s "`pf'" as txt " " %-3s "`st'" ///
        "  " "`dist'"
end
