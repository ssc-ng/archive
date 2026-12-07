*! xtptcoint_urtlstt 1.0.0  03dec2026
*! Panel unit-root tests against stationarity around a logistic smooth
*! transition trend: method(lstt), ADF second step (Omay, Hasanov and Shin
*! 2018, Computational Economics 52: 167-193); method(lsttestar), ESTAR (KSS)
*! second step (Omay and Ucar 2023, Symmetry 15: 747); called by
*! xtptcoint urt ..., method(lstt|lsttestar)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urtlstt, rclass
    version 14.0
    syntax varname(numeric) [if] [in] [, Method(string) MODel(string)       ///
        Lags(integer -1) MAXLags(integer -1) IC(string) Reps(integer 499)    ///
        SEED(string) NOBOOTstrap CVReps(integer 499) NOSIM NLS(string)       ///
        NOUNITs Level(real 5) GRaph PLot(string) NAME(string) EXPort(string)]

    local method = lower("`method'")
    local stat 1
    if inlist("`method'", "lsttestar", "ou2023", "plsttestar") local stat 2
    local model = upper("`model'")
    if ("`model'" == "") local model "C"
    if !inlist("`model'", "A", "B", "C") {
        di as err "model() must be {bf:A}, {bf:B} or {bf:C}"
        exit 198
    }
    local mn = cond("`model'" == "A", 1, cond("`model'" == "B", 2, 3))
    local ic = lower("`ic'")
    if ("`ic'" == "" | "`ic'" == "sic" | "`ic'" == "bic" | "`ic'" == "sbc") local icn 1
    else if ("`ic'" == "aic") local icn 2
    else {
        di as err "ic() must be {bf:sic} or {bf:aic}"
        exit 198
    }
    local nls = lower("`nls'")
    if ("`nls'" == "" | "`nls'" == "full") local mode 2
    else if ("`nls'" == "grid") local mode 1
    else {
        di as err "nls() must be {bf:full} or {bf:grid}"
        exit 198
    }
    local B `reps'
    if ("`nobootstrap'" != "") local B 0
    local R `cvreps'
    if ("`nosim'" != "") local R 0
    if (`B' < 0 | `R' < 0) {
        di as err "reps() and cvreps() must be non-negative"
        exit 198
    }
    if (`level' <= 0 | `level' >= 100) {
        di as err "level() must lie strictly between 0 and 100"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'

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
        tempvar gap nn one
        by `ivar': gen double `gap' = `tvar' - `tvar'[_n - 1]
        count if !missing(`gap') & abs(`gap' - `delta') > 1e-8
        local ngap = r(N)
        by `ivar': gen long `nn' = _N
        summarize `nn', meanonly
        local nmin = r(min)
        local nmax = r(max)
        gen byte `one' = 1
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
    local n `nmin'
    local N : word count `ids'
    if (`N' < 2) {
        di as err "at least two panel units are required"
        exit 2001
    }
    local pfix `lags'
    local pmax `maxlags'
    if (`pfix' >= 0) local pmax `pfix'
    if (`pmax' < 0) local pmax = floor(4 * (`n' / 100)^0.25)
    if (`n' < 20 | `n' - `pmax' - 1 < 2 * `pmax' + 12) {
        di as err "T = `n' is too short for the trend model with `pmax' lags"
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

    // ------------------------------------------------------------------
    // engine
    // ------------------------------------------------------------------
    capture matrix drop _xls_bt _xls_sm
    xtptcoint_lsttengine _xls_main("`varlist'", "`one'", `n', `mn', `stat', `pfix', `pmax', `icn', `mode', `B', `R')
    if (scalar(_xls_ok) == 0) {
        di as err "the trend model could not be estimated for at least one unit"
        exit 498
    }
    tempname U PAR FIT SS S PV CV C BT SM YY
    matrix `YY'  = _xls_Y
    matrix `U'   = _xls_unit
    matrix `PAR' = _xls_par
    matrix `FIT' = _xls_fit
    matrix `SS'  = _xls_S
    matrix `S'   = _xls_stat
    matrix `PV'  = _xls_pv
    matrix `CV'  = _xls_cv
    matrix `C'   = _xls_paper
    local hasb 0
    local hass 0
    capture confirm matrix _xls_bt
    if (!_rc) {
        matrix `BT' = _xls_bt
        local hasb 1
    }
    capture confirm matrix _xls_sm
    if (!_rc) {
        matrix `SM' = _xls_sm
        local hass 1
    }
    capture matrix drop _xls_Y _xls_unit _xls_par _xls_fit _xls_S _xls_stat _xls_pv _xls_cv _xls_paper _xls_bt _xls_sm
    local tbar = `S'[1, 1]
    local tcce = `S'[1, 2]
    local Te   = `S'[1, 3]
    local nb   = `S'[1, 7]
    local ns   = `S'[1, 8]

    // time of the transition midpoint: tau * T periods after the start
    tempname BD
    matrix `BD' = J(`N', 1, .)
    forvalues i = 1/`N' {
        matrix `BD'[`i', 1] = `t0' + round(`PAR'[`i', 2] * `n' - 1) * `delta'
    }
    local tf : format `tvar'
    if (substr("`tf'", 1, 3) != "%td" & substr("`tf'", 1, 2) != "%t") local tf "%9.0f"
    restore

    local lv = `level' / 100
    if (`stat' == 1) {
        local ttl "Omay-Hasanov-Shin (2018) panel unit-root test with smooth breaks"
        local st2 "dx_it = a_i + r_i x_i,t-1 + sum_j f_ij dx_i,t-j + e_it"
        local sl2 "Step 2 (OHS eq. 9), ADF t on x_i,t-1:"
        local eqs "t-bar: OHS eq. 8; CCE t-bar: OHS eq. 16."
        local tsrc "OHS Table"
    }
    else {
        local ttl "Omay-Ucar (2023) panel ESTAR unit-root test with smooth breaks"
        local st2 "dx_it = a_i + d_i x_i,t-1^3 + sum_j f_ij dx_i,t-j + e_it"
        local sl2 "Step 2 (OU eq. 13), KSS t on x_i,t-1^3:"
        local eqs "t-bar: OU eq. 15; CCE t-bar: OU eq. 26."
        local tsrc "OU Table"
    }
    local trd "a1_i + a2_i S_it"
    if (`mn' == 2) local trd "a1_i + b1_i t + a2_i S_it"
    if (`mn' == 3) local trd "a1_i + b1_i t + a2_i S_it + b2_i t S_it"
    local lagl "fixed"
    if (`pfix' < 0) {
        local lagl "SIC, 0..`pmax'"
        if (`icn' == 2) local lagl "AIC, 0..`pmax'"
    }

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    di
    di as txt "{bf:`ttl'}"
    di as txt "Step 1 (NLS), Model `model': y_it = `trd' + x_it,"
    di as txt "   S_it = 1/(1 + exp(-g_i (t - tau_i T)))  (logistic smooth transition)"
    di as txt "`sl2'"
    di as txt "   `st2'"
    di as txt "H0: unit root in every x_it;  H1: some x_it stationary around the trend"
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T): " as res `n' ///
        as txt "  (step 2: " as res `Te' as txt ")"
    di as txt "Lags (p_i)     : " as res "`lagl'"
    local nlsl "grid of (gamma, tau), then Nelder-Mead"
    if (`mode' == 1) local nlsl "grid of (gamma, tau)"
    di as txt "NLS            : " as res "`nlsl'"
    if (`B' > 0) di as txt "Bootstrap      : " as res "`nb' sieve replications" ///
        as txt " (trend re-estimated in each)"
    if (`R' > 0) di as txt "Null simulation: " as res "`ns' replications" as txt " at this N and T"
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // units
    // ------------------------------------------------------------------
    if ("`nounits'" == "") {
        di
        di as txt "{bf:Individual results}"
        di as txt "{hline 78}"
        di as txt %-12s "Unit" %4s "p_i" %9s "gamma" %10s "midpoint" %10s "t_i" ///
            %9s "p-boot" %11s "CCE t_i" %9s "p-sim"
        di as txt "{hline 78}"
        forvalues i = 1/`N' {
            local u : word `i' of `unames'
            local u = abbrev("`u'", 11)
            local g = `PAR'[`i', 1]
            local bd = `BD'[`i', 1]
            local t1 = `U'[`i', 2]
            local p1 = `U'[`i', 4]
            local t2 = `U'[`i', 3]
            local p2 = `U'[`i', 6]
            _xls_star `p1'
            local s1 "`r(st)'"
            _xls_star `p2'
            local s2 "`r(st)'"
            local p1f : di %7.3f `p1'
            local p2f : di %7.3f `p2'
            if (missing(`p1')) local p1f ""
            if (missing(`p2')) local p2f ""
            local bdf : di `tf' `bd'
            local bdf = strtrim("`bdf'")
            di as txt %-12s "`u'" as res %4.0f `U'[`i', 1] %9.3f `g' %10s "`bdf'" ///
                %10.3f `t1' as txt %-3s "`s1'" as res %6s "`p1f'" %11.3f `t2' ///
                as txt %-3s "`s2'" as res %6s "`p2f'"
        }
        di as txt "{hline 78}"
        di as txt "gamma: speed of transition; midpoint: date at which S_it = 0.5."
        di as txt "p-boot: sieve bootstrap; p-sim: simulated under H0 without dependence."
    }

    // ------------------------------------------------------------------
    // panel statistics
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Panel statistics} (left tail)"
    di as txt "{hline 78}"
    di as txt %-28s "Statistic" %10s "Value" %9s "p-value" "    " %8s "1%" %8s "5%" %8s "10%"
    di as txt "{hline 78}"
    _xls_prow "t-bar, sieve bootstrap" `tbar' `=`PV'[1,1]' `=`CV'[3,1]' `=`CV'[3,2]' `=`CV'[3,3]'
    _xls_prow "t-bar, simulated (no CSD)" `tbar' `=`PV'[1,2]' `=`CV'[2,1]' `=`CV'[2,2]' `=`CV'[2,3]'
    if (!missing(`C'[1, 1])) {
        _xls_prow "  `tsrc' (no CSD)" . . `=`C'[1,1]' `=`C'[1,2]' `=`C'[1,3]'
    }
    _xls_prow "CCE t-bar, simulated" `tcce' `=`PV'[1,3]' `=`CV'[5,1]' `=`CV'[5,2]' `=`CV'[5,3]'
    if (!missing(`C'[2, 1])) {
        _xls_prow "  `tsrc' (CCE)" . . `=`C'[2,1]' `=`C'[2,2]' `=`C'[2,3]'
    }
    di as txt "{hline 78}"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10. `eqs'"
    di as txt "The bootstrap row is robust to cross-section dependence (OHS App. 1;"
    di as txt "OU Sec. 3). Paper rows: the published table at the nearest N and T."

    // conclusion
    local concl ""
    local pmain = `PV'[1, 1]
    local wmain "bootstrap"
    if (missing(`pmain')) {
        local pmain = `PV'[1, 3]
        local wmain "CCE"
    }
    if (!missing(`pmain')) {
        local pmf : di %5.3f `pmain'
        if (`pmain' <= `lv') local concl "unit root rejected (`wmain' p = `pmf')"
        else local concl "unit root not rejected (`wmain' p = `pmf')"
        di
        di as txt "Conclusion at `level'%: " as res "`concl'"
        if (`pmain' <= `lv') di as txt "   some units are stationary around a logistic smooth transition trend"
    }

    // ------------------------------------------------------------------
    // results
    // ------------------------------------------------------------------
    matrix colnames `U' = lags t t_cce p_boot p_sim p_sim_cce
    local rn ""
    foreach id of local ids {
        local rn "`rn' `id'"
    }
    matrix rownames `U' = `rn'
    local k = 2 + (`mn' >= 2) + (`mn' == 3)
    if (`mn' == 1) matrix colnames `PAR' = gamma tau ssr a1 a2 c6 c7
    if (`mn' == 2) matrix colnames `PAR' = gamma tau ssr a1 b1 a2 c7
    if (`mn' == 3) matrix colnames `PAR' = gamma tau ssr a1 b1 a2 b2
    matrix `PAR' = `PAR'[1..., 1..(3 + `k')], `BD'
    local cn : colnames `PAR'
    local cn : list retokenize cn
    local w : word count `cn'
    local cn : subinstr local cn "c`w'" "midpoint", word
    matrix colnames `PAR' = `cn'
    matrix rownames `PAR' = `rn'
    matrix colnames `CV' = q1 q5 q10
    matrix rownames `CV' = t_i_sim tbar_sim tbar_boot tcce_i_sim tcce_sim
    matrix colnames `C' = q1 q5 q10
    matrix rownames `C' = paper_noCSD paper_CCE
    matrix colnames `PV' = p_boot p_sim p_cce

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        local gb ""
        if (`hasb') local gb "boot(`BT')"
        if (`hass') local gb "`gb' sim(`SM')"
        capture noisily _xtptcointplot_ls `types', unit(`U') par(`PAR') y(`YY') fit(`FIT') sfun(`SS') ///
            cv(`CV') `gb' tbar(`tbar') tcce(`tcce') stat(`stat') model(`model')          ///
            units(`unames') depvar(`varlist') ivar(`ivar') tvar(`tvar') t0(`t0')          ///
            delta(`delta') name(`name') export(`"`export'"')
    }

    capture matrix drop _xpcL_lsU _xpcL_lsP _xpcL_lsY _xpcL_lsF _xpcL_lsS _xpcL_lsQ _xpcL_lsB _xpcL_lsM
    matrix _xpcL_lsY = `YY'
    matrix _xpcL_lsU = `U'
    matrix _xpcL_lsP = `PAR'
    matrix _xpcL_lsF = `FIT'
    matrix _xpcL_lsS = `SS'
    matrix _xpcL_lsQ = `CV'
    if (`hasb') matrix _xpcL_lsB = `BT'
    if (`hass') matrix _xpcL_lsM = `SM'
    global XPCL_method "lstt"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_lsinfo "`tbar' `tcce' `stat' `model' `t0' `delta'"

    return scalar N = `N'
    return scalar T = `n'
    return scalar T_est = `Te'
    return scalar maxlags = `pmax'
    return scalar tbar = `tbar'
    return scalar tbar_cce = `tcce'
    return scalar p_boot = `PV'[1, 1]
    return scalar p_sim = `PV'[1, 2]
    return scalar p_cce = `PV'[1, 3]
    return scalar reps = `nb'
    return scalar cvreps = `ns'
    local mret "lstt"
    if (`stat' == 2) local mret "lsttestar"
    return local method "`mret'"
    return local model "`model'"
    return local conclusion "`concl'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    return local cmd "xtptcoint urt"
    return matrix units = `U'
    return matrix trend = `PAR'
    return matrix cv = `CV'
    return matrix cv_paper = `C'
    return matrix pvalues = `PV'
    return matrix fitted = `FIT'
    return matrix transition = `SS'
    if (`hasb') return matrix boot = `BT'
    if (`hass') return matrix sim = `SM'
end

program define _xls_star, rclass
    args p
    local st ""
    if (!missing(`p')) {
        if (`p' <= 0.10) local st "*"
        if (`p' <= 0.05) local st "**"
        if (`p' <= 0.01) local st "***"
    }
    return local st "`st'"
end

program define _xls_prow
    args lab v p q1 q5 q10
    local vf : di %10.4f `v'
    if (missing(`v')) local vf ""
    local pf : di %9.4f `p'
    if (missing(`p')) local pf ""
    _xls_star `p'
    local st "`r(st)'"
    local a : di %8.3f `q1'
    local b : di %8.3f `q5'
    local c : di %8.3f `q10'
    if (missing(`q1')) local a ""
    if (missing(`q5')) local b ""
    if (missing(`q10')) local c ""
    di as txt %-28s `"`lab'"' as res %10s "`vf'" %9s "`pf'" as txt " " %-3s "`st'" ///
        as res %8s "`a'" %8s "`b'" %8s "`c'"
end
