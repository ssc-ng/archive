*! xtptcoint_urtnc 1.0.0  03dec2026
*! Nonlinear cross-sectionally augmented panel unit-root test (NCADF/NCIPS) of
*! Cerrato, de Peretti, Larsson and Sarantis (2011), with the linear CADF/CIPS
*! test of Pesaran (2007) for comparison; called by
*! xtptcoint urt ..., method(ncips)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urtnc, rclass
    version 14.0
    syntax varname(numeric) [if] [in] [, Method(string) TRend NOConstant      ///
        Lags(integer -1) MAXLags(integer -1) IC(string) CSA(string)            ///
        CVReps(integer 2000) SEED(string) NOSIM NOUNITs Level(real 5)          ///
        GRaph PLot(string) NAME(string) EXPort(string)]

    if ("`trend'" != "" & "`noconstant'" != "") {
        di as err "options trend and noconstant may not be combined"
        exit 198
    }
    local cs 2
    if ("`trend'" != "") local cs 3
    if ("`noconstant'" != "") local cs 1
    local ic = lower("`ic'")
    if ("`ic'" == "" | "`ic'" == "sic" | "`ic'" == "bic" | "`ic'" == "sbc") local icn 1
    else if ("`ic'" == "aic") local icn 2
    else {
        di as err "ic() must be {bf:sic} or {bf:aic}"
        exit 198
    }
    local csa = lower("`csa'")
    if ("`csa'" == "" | "`csa'" == "dy") local csan 1
    else if ("`csa'" == "eq16" | "`csa'" == "dy3") local csan 2
    else {
        di as err "csa() must be {bf:dy} or {bf:eq16}"
        exit 198
    }
    local R `cvreps'
    if ("`nosim'" != "") local R 0
    if (`R' < 0) {
        di as err "cvreps() must be non-negative"
        exit 198
    }
    if (`R' > 0 & `R' < 100) {
        di as err "cvreps() must be 0 or at least 100"
        exit 198
    }
    if (`level' <= 0 | `level' >= 100) {
        di as err "level() must lie strictly between 0 and 100"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'

    // ------------------------------------------------------------------
    // panel: balanced and gap free (cross-section averages need every unit
    // in every period)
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
        di as err "the panel is unbalanced (T from `nmin' to `nmax'); the cross-section"
        di as err "averages of CDLS eq. (8) need a balanced panel"
        exit 459
    }
    local n `nmin'
    local N : word count `ids'
    if (`N' < 2) {
        di as err "at least two panel units are required"
        exit 2001
    }

    // lags
    local pfix `lags'
    local pmax `maxlags'
    if (`pfix' >= 0) local pmax `pfix'
    if (`pmax' < 0) local pmax = floor(4 * (`n' / 100)^0.25)
    local kmax = 2 * `pmax' + 4
    if (`n' - `pmax' - 1 <= `kmax' + 2) {
        di as err "T = `n' is too short for `pmax' lags"
        exit 2001
    }

    // unit labels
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
    capture matrix drop _xnc_simP
    xtptcoint_ncengine _xnc_main("`varlist'", "`one'", `n', `cs', `pfix', `pmax', `icn', `csan', `R')
    tempname U S PV Q C CSA SP
    matrix `U'   = _xnc_unit
    matrix `S'   = _xnc_stat
    matrix `PV'  = _xnc_pv
    matrix `Q'   = _xnc_cv
    matrix `C'   = _xnc_paper
    matrix `CSA' = _xnc_csa
    if (`R' > 0) matrix `SP' = _xnc_simP
    matrix drop _xnc_unit _xnc_stat _xnc_pv _xnc_cv _xnc_paper _xnc_csa
    capture matrix drop _xnc_simP
    local ncips = `S'[1, 1]
    local cips  = `S'[1, 2]
    local T     = `S'[1, 3]
    forvalues r = 1/`n' {
        matrix `CSA'[`r', 1] = `t0' + (`r' - 1) * `delta'
    }
    restore

    local lv = `level' / 100
    local detl "intercept (series demeaned)"
    if (`cs' == 1) local detl "none"
    if (`cs' == 3) local detl "intercept (series detrended)"
    local csal "dybar_t-j, j = 0..p (eq. 8 augmented)"
    if (`csan' == 2) local csal "d(y3bar)_t-j, j = 0..p (eq. 16)"
    local lagl "fixed"
    if (`pfix' < 0) {
        local lagl "SIC, 0..`pmax'"
        if (`icn' == 2) local lagl "AIC, 0..`pmax'"
    }
    local pap = !missing(`C'[2, 1])

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Cerrato-de Peretti-Larsson-Sarantis nonlinear panel unit-root test}"
    di as txt "NCADF regression (CDLS eq. 8): dy_it = a_i + b_i y_i,t-1^3 + c_i dybar_t"
    di as txt "   + d_i mean(y^3)_t-1 + e_it;  H0: b_i = 0 for all i (unit root)"
    di as txt "   H1: b_i < 0 for some i (globally stationary ESTAR)"
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T): " as res `n' ///
        as txt "  (estimation: " as res `T' as txt ")"
    di as txt "Deterministics : " as res "`detl'"
    di as txt "Lags (p_i)     : " as res "`lagl'"
    di as txt "CSD proxies    : " as res "mean(y^3)_t-1, `csal'"
    if (`R' > 0) di as txt "Null distr.    : " as res "`R' simulations" ///
        as txt " (CDLS Table 14 design, at this N and T)"
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // individual statistics
    // ------------------------------------------------------------------
    if ("`nounits'" == "") {
        di
        di as txt "{bf:Individual statistics}"
        di as txt "{hline 66}"
        di as txt %-14s "Unit" %4s "p_i" %13s "NCADF t_i" %10s "p-value" ///
            %13s "CADF t_i" %10s "p-value"
        di as txt "{hline 66}"
        forvalues i = 1/`N' {
            local u : word `i' of `unames'
            local u = abbrev("`u'", 13)
            local pi = `U'[`i', 1]
            local t1 = `U'[`i', 2]
            local p1 = `U'[`i', 6]
            local t2 = `U'[`i', 3]
            local p2 = `U'[`i', 7]
            _xnc_star `p1'
            local s1 "`r(st)'"
            _xnc_star `p2'
            local s2 "`r(st)'"
            local p1f : di %8.4f `p1'
            local p2f : di %8.4f `p2'
            if (missing(`p1')) local p1f ""
            if (missing(`p2')) local p2f ""
            di as txt %-14s "`u'" as res %4.0f `pi' %10.4f `t1' as txt %-3s "`s1'" ///
                as res %10s "`p1f'" %10.4f `t2' as txt %-3s "`s2'" as res %10s "`p2f'"
        }
        di as txt "{hline 66}"
        if (`R' > 0) {
            local c1 : di %6.2f `Q'[1, 3]
            local c2 : di %6.2f `Q'[3, 3]
            di as txt "Simulated 5% critical values: NCADF " as res "`c1'" ///
                as txt ", CADF " as res "`c2'" as txt "."
        }
        if (`pap') {
            local c1 : di %5.2f `C'[1, 1]
            local c2 : di %5.2f `C'[1, 3]
            local c3 : di %5.2f `C'[1, 4]
            di as txt "CDLS Table 13 (N = `N', T = `n'): 1% " as res "`c1'" ///
                as txt ", 5% " as res "`c2'" as txt ", 10% " as res "`c3'" as txt "."
        }
    }

    // ------------------------------------------------------------------
    // panel statistics
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Panel statistics} (mean of the individual t ratios; left tail)"
    di as txt "{hline 78}"
    di as txt %-26s "Test" %11s "Statistic" %9s "p-value" "    " ///
        %9s "1%" %9s "5%" %9s "10%"
    di as txt "{hline 78}"
    local ii 0
    foreach w in ncips cips {
        local ++ii
        local st = cond(`ii' == 1, `ncips', `cips')
        local pp = `PV'[1, `ii']
        local rq = cond(`ii' == 1, 2, 4)
        local lab "NCIPS (CDLS eq. 11)"
        if (`ii' == 2) local lab "CIPS (Pesaran 2007)"
        _xnc_star `pp'
        local sx "`r(st)'"
        local ppf : di %9.4f `pp'
        if (missing(`pp')) local ppf ""
        local q1 : di %9.3f `Q'[`rq', 1]
        local q5 : di %9.3f `Q'[`rq', 3]
        local q10 : di %9.3f `Q'[`rq', 4]
        if (`R' == 0) {
            local q1 ""
            local q5 ""
            local q10 ""
        }
        di as txt %-26s "`lab'" as res %11.4f `st' %9s "`ppf'" as txt " " %-3s "`sx'" ///
            as res %9s "`q1'" %9s "`q5'" %9s "`q10'"
    }
    if (`pap') {
        local q1 : di %9.2f `C'[2, 1]
        local q5 : di %9.2f `C'[2, 3]
        local q10 : di %9.2f `C'[2, 4]
        di as txt %-26s "  NCIPS, CDLS Table 14" %11s "" %9s "" "    " ///
            as res %9s "`q1'" %9s "`q5'" %9s "`q10'"
    }
    di as txt "{hline 78}"
    if (`R' > 0) {
        di as txt "p-values and critical values simulated under H0 at this N and T."
        di as txt "*** p<0.01, ** p<0.05, * p<0.10."
    }

    // conclusion
    local concl ""
    if (`R' > 0) {
        local nrej = 0
        forvalues i = 1/`N' {
            if (`U'[`i', 6] <= `lv') local ++nrej
        }
        if (`PV'[1, 1] <= `lv') local concl "NCIPS rejects the unit-root null: some units are stationary ESTAR"
        else local concl "NCIPS does not reject the unit-root null"
        di
        di as txt "Conclusion at `level'%: " as res "`concl'"
        di as txt "                 " as res "`nrej' of `N'" as txt " individual NCADF tests reject"
    }

    // ------------------------------------------------------------------
    // results
    // ------------------------------------------------------------------
    matrix colnames `U' = lags t_ncadf t_cadf b_ncadf b_cadf p_ncadf p_cadf
    local rn ""
    foreach id of local ids {
        local rn "`rn' `id'"
    }
    matrix rownames `U' = `rn'
    matrix colnames `Q' = q1 q2_5 q5 q10
    matrix rownames `Q' = NCADF NCIPS CADF CIPS
    matrix colnames `C' = q1 q2_5 q5 q10
    matrix rownames `C' = NCADF_T13 NCIPS_T14
    matrix colnames `CSA' = time ybar y3bar
    if (`R' > 0) matrix colnames `SP' = NCIPS CIPS

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        local gs ""
        if (`R' > 0) local gs "sim(`SP')"
        capture noisily _xtptcointplot_nc `types', unit(`U') cv(`Q') csa(`CSA') `gs' ///
            ncips(`ncips') cips(`cips') units(`unames') depvar(`varlist') ivar(`ivar') ///
            tvar(`tvar') cs(`cs') name(`name') export(`"`export'"')
    }

    capture matrix drop _xpcL_ncU _xpcL_ncQ _xpcL_ncC _xpcL_ncS
    matrix _xpcL_ncU = `U'
    matrix _xpcL_ncQ = `Q'
    matrix _xpcL_ncC = `CSA'
    if (`R' > 0) matrix _xpcL_ncS = `SP'
    global XPCL_method "ncips"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_ncstat "`ncips' `cips' `cs'"

    return scalar N = `N'
    return scalar T = `n'
    return scalar T_est = `T'
    return scalar maxlags = `pmax'
    return scalar ncips = `ncips'
    return scalar cips = `cips'
    return scalar p_ncips = `PV'[1, 1]
    return scalar p_cips = `PV'[1, 2]
    return scalar cvreps = `R'
    return local method "ncips"
    local csar "dy"
    if (`csan' == 2) local csar "eq16"
    local detr "constant"
    if (`cs' == 1) local detr "none"
    if (`cs' == 3) local detr "trend"
    return local csa "`csar'"
    return local det "`detr'"
    return local conclusion "`concl'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    return local cmd "xtptcoint urt"
    return matrix units = `U'
    return matrix cv = `Q'
    return matrix cv_paper = `C'
    return matrix csa_series = `CSA'
    if (`R' > 0) return matrix sim = `SP'
end

program define _xnc_star, rclass
    args p
    local st ""
    if (!missing(`p')) {
        if (`p' <= 0.10) local st "*"
        if (`p' <= 0.05) local st "**"
        if (`p' <= 0.01) local st "***"
    }
    return local st "`st'"
end
