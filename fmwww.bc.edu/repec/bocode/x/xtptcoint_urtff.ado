*! xtptcoint_urtff 1.0.0  03dec2026
*! Panel unit-root test with heterogeneous fractional Fourier frequencies and
*! sieve bootstrap (Omay and Iren 2021, Computational Economics 61: 233-265);
*! called by xtptcoint urt ..., method(ffips); with cointvars() it is the
*! residual-based panel cointegration test of Appendix B (xtptcoint test)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urtff, rclass
    version 14.0
    syntax varname(numeric) [if] [in] [, Method(string) TRend KMAX(real 5)      ///
        KMIN(real 0.1) KSTEP(real 0.1) Lags(integer -1) MAXLags(integer -1)       ///
        IC(string) Reps(integer 499) SEED(string) NOBOOTstrap FReps(integer 499)  ///
        NOFsim NOUNITs Level(real 5) GRaph PLot(string) NAME(string) EXPort(string) ///
        COINTvars(varlist numeric) NOCONstant]

    local coint = ("`cointvars'" != "")
    local det1 = 1 + ("`trend'" != "")
    if ("`noconstant'" != "") {
        if (!`coint') {
            di as err "option {bf:noconstant} is only allowed with the cointegration test"
            exit 198
        }
        if ("`trend'" != "") {
            di as err "options {bf:trend} and {bf:noconstant} may not be combined"
            exit 198
        }
        local det1 0
    }

    local tr = ("`trend'" != "")
    local ic = lower("`ic'")
    if ("`ic'" == "" | "`ic'" == "sic" | "`ic'" == "bic" | "`ic'" == "sbc") local icn 1
    else if ("`ic'" == "aic") local icn 2
    else {
        di as err "ic() must be {bf:sic} or {bf:aic}"
        exit 198
    }
    if (`kstep' <= 0 | `kmin' <= 0 | `kmax' < `kmin') {
        di as err "the frequency grid needs 0 < kmin() <= kmax() and kstep() > 0"
        exit 198
    }
    local B `reps'
    if ("`nobootstrap'" != "") local B 0
    local R `freps'
    if ("`nofsim'" != "") local R 0
    // the simulated null of the Fourier F test is for observed series, not residuals
    if (`coint') local R 0
    if (`B' < 0 | `R' < 0) {
        di as err "reps() and freps() must be non-negative"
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
    if (`coint') markout `touse' `cointvars'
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
    local n `nmin'
    local N : word count `ids'
    if (`N' < 2) {
        di as err "at least two panel units are required"
        exit 2001
    }
    if (`kmax' >= `n' / 2) {
        di as err "kmax() must be smaller than T/2 = `=`n'/2'"
        exit 198
    }
    local pfix `lags'
    local pmax `maxlags'
    if (`pfix' >= 0) local pmax `pfix'
    if (`pmax' < 0) local pmax = floor(4 * (`n' / 100)^0.25)
    if (`n' - `pmax' - 1 < 2 * `pmax' + 12) {
        di as err "T = `n' is too short for `pmax' lags"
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
    capture matrix drop _xff_bt _xff_fs _xff_beta _xff_ylev
    if (`coint') {
        local nx : word count `cointvars'
        if (`n' < `nx' + 2 * `pmax' + 16) {
            di as err "T = `n' is too short for `nx' regressor(s) and `pmax' lags"
            exit 2001
        }
        xtptcoint_ffengine _xff_main("`varlist'", `n', `tr', `kmin', `kmax', `kstep', ///
            `pfix', `pmax', `icn', `B', `R', "`cointvars'", `det1')
    }
    else {
        xtptcoint_ffengine _xff_main("`varlist'", `n', `tr', `kmin', `kmax', `kstep', ///
            `pfix', `pmax', `icn', `B', `R')
    }
    if (scalar(_xff_ok) == 0) {
        di as err "the test regression could not be estimated for at least one unit"
        exit 498
    }
    tempname U S PV CV YY FT F1 PR KG BT FS BE
    matrix `U'  = _xff_unit
    matrix `S'  = _xff_stat
    matrix `PV' = _xff_pv
    matrix `CV' = _xff_cv
    matrix `YY' = _xff_Y
    matrix `FT' = _xff_fit
    matrix `F1' = _xff_fit1
    matrix `PR' = _xff_prof
    matrix `KG' = _xff_kg
    local hasb 0
    local hasf 0
    capture confirm matrix _xff_bt
    if (!_rc) {
        matrix `BT' = _xff_bt
        local hasb 1
    }
    capture confirm matrix _xff_fs
    if (!_rc) {
        matrix `FS' = _xff_fs
        local hasf 1
    }
    if (`coint') {
        matrix `BE' = _xff_beta
        local bn ""
        if (`det1' >= 1) local bn "_cons"
        if (`det1' == 2) local bn "`bn' trend"
        matrix colnames `BE' = `bn' `cointvars'
    }
    capture matrix drop _xff_unit _xff_stat _xff_pv _xff_cv _xff_Y _xff_fit _xff_fit1 _xff_prof _xff_kg _xff_bt _xff_fs _xff_beta _xff_ylev
    restore
    local tbar  = `S'[1, 1]
    local tbar1 = `S'[1, 2]
    local Te    = `S'[1, 3]
    local nb    = `S'[1, 7]
    local nf    = `S'[1, 8]
    local lv = `level' / 100
    local K = colsof(`KG')

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    local dl "constant"
    if (`tr') local dl "constant and linear trend"
    local lagl "fixed"
    if (`pfix' < 0) {
        local lagl "SIC, 0..`pmax'"
        if (`icn' == 2) local lagl "AIC, 0..`pmax'"
    }
    local kminf : di %4.2f `kmin'
    local kmaxf : di %4.2f `kmax'
    local kstf : di %4.2f `kstep'
    di
    if (`coint') {
        local d1l "a_i + "
        if (`det1' == 0) local d1l ""
        if (`det1' == 2) local d1l "a_i + c_i t + "
        di as txt "{bf:Omay-Iren (2021, App. B) panel cointegration test, Fourier frequencies}"
        di as txt "Stage 1: `varlist'_it = `d1l'b_i'x_it + u_it, OLS unit by unit (eq. 18)"
        di as txt "Stage 2: du_it = a_i + rho_i u_i,t-1 + b1_i sin(2 pi k_i t/T)"
        di as txt "         + b2_i cos(2 pi k_i t/T) + sum_j f_ij du_i,t-j + e_it  (eqs. 19-20)"
        di as txt "H0: rho_i = 0 for all i (no cointegration); H1: rho_i < 0 for some i"
        di as txt "(cointegration around a smooth Fourier trend)"
    }
    else {
        di as txt "{bf:Omay-Iren (2021) panel unit-root test, heterogeneous Fourier frequencies}"
        di as txt "dy_it = a_i + rho_i y_i,t-1 + b1_i sin(2 pi k_i t/T) + b2_i cos(2 pi k_i t/T)"
        di as txt "        + sum_j f_ij dy_i,t-j + e_it   (eq. 3; k_i fractional, unit specific)"
        di as txt "H0: rho_i = 0 for all i;  H1: rho_i < 0 for some i (stationary around a"
        di as txt "smooth Fourier trend)"
    }
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T): " as res `n' ///
        as txt "  (regression: " as res `Te' as txt ")"
    di as txt "Deterministics : " as res "`dl'" as txt " + Fourier terms"
    di as txt "Frequency grid : " as res "k = `kminf'(`kstf')`kmaxf'" as txt " (" as res `K' as txt " values)"
    local lagj ""
    if (`pfix' < 0) local lagj " (chosen jointly with k_i)"
    di as txt "Lags (p_i)     : " as res "`lagl'" as txt "`lagj'"
    if (`coint') di as txt "Regressors     : " as res "`cointvars'"
    if (`B' > 0 & !`coint') di as txt "Bootstrap      : " as res "`nb' sieve replications" ///
        as txt " (k_i re-chosen in each)"
    if (`B' > 0 & `coint') di as txt "Bootstrap      : " as res "`nb' sieve replications" ///
        as txt " (stage 1 re-estimated, k_i re-chosen)"
    di as txt "{hline 78}"

    // first stage summary (cointegration)
    if (`coint') {
        di
        di as txt "{bf:Stage 1: unit slopes b_i} (eq. 18)"
        di as txt "{hline 14}{c TT}{hline 44}"
        di as txt %13s "Regressor" " {c |}" %11s "mean" %11s "s.d." %11s "min" %11s "max"
        di as txt "{hline 14}{c +}{hline 44}"
        local kz = colsof(`BE')
        local j0 = `kz' - `nx' + 1
        forvalues j = `j0'/`kz' {
            local xn : word `=`j' - `j0' + 1' of `cointvars'
            tempname cb
            matrix `cb' = `BE'[1..., `j']
            mata: st_local("bm", strofreal(mean(st_matrix("`cb'")), "%11.4f"))
            mata: st_local("bs", strofreal(sqrt(variance(st_matrix("`cb'"))), "%11.4f"))
            mata: st_local("bl", strofreal(min(st_matrix("`cb'")), "%11.4f"))
            mata: st_local("bh", strofreal(max(st_matrix("`cb'")), "%11.4f"))
            di as txt %13s abbrev("`xn'", 13) " {c |}" as res %11s "`bm'" %11s "`bs'" ///
                %11s "`bl'" %11s "`bh'"
        }
        di as txt "{hline 14}{c BT}{hline 44}"
        di as txt "Unit-by-unit slopes in r(beta)."
    }

    // ------------------------------------------------------------------
    // units
    // ------------------------------------------------------------------
    if ("`nounits'" == "") {
        di
        di as txt "{bf:Individual results}"
        di as txt "{hline 78}"
        di as txt %-12s "" "{c TLC}{hline 21} heterogeneous k_i " "{c TLC}{hline 15} k = 1"
        di as txt %-12s "Unit" %4s "p_i" %6s "k_i" %8s "F_i" "   " %9s "t_i" "    " %7s "p-boot" ///
            "  " %3s "p_i" %8s "t_i" "    " %6s "p-boot"
        di as txt "{hline 78}"
        forvalues i = 1/`N' {
            local u : word `i' of `unames'
            local u = abbrev("`u'", 11)
            local t1 = `U'[`i', 3]
            local p1 = `U'[`i', 6]
            local t2 = `U'[`i', 8]
            local p2 = `U'[`i', 9]
            local Fi = `U'[`i', 4]
            local pF = `U'[`i', 5]
            _xff_star `p1'
            local s1 "`r(st)'"
            _xff_star `p2'
            local s2 "`r(st)'"
            _xff_star `pF'
            local sF "`r(st)'"
            local p1f : di %6.3f `p1'
            local p2f : di %6.3f `p2'
            if (missing(`p1')) local p1f ""
            if (missing(`p2')) local p2f ""
            di as txt %-12s "`u'" as res %4.0f `U'[`i', 1] %6.2f `U'[`i', 2] ///
                %8.2f `Fi' as txt %-3s "`sF'" as res %9.3f `t1' as txt " " %-3s "`s1'" ///
                as res %7s "`p1f'" "  " %3.0f `U'[`i', 7] %8.3f `t2' as txt " " %-3s "`s2'" ///
                as res %6s "`p2f'"
        }
        di as txt "{hline 78}"
        if (`coint') di as txt "Statistics on the stage-1 residuals u_i (eq. 20)."
        di as txt "F_i: F test of b1_i = b2_i = 0 (Fourier terms), sup over the grid;"
        if (`R' > 0) {
            local f95 : di %5.2f `CV'[3, 2]
            local f95 = strtrim("`f95'")
            di as txt "   stars from its simulated null (`nf' draws, 5% critical value `f95')."
        }
        local eqt "5"
        if (`coint') local eqt "20"
        di as txt "t_i: t ratio of rho_i (eq. `eqt'); p-boot: sieve bootstrap p-value."
    }

    // ------------------------------------------------------------------
    // panel
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Panel statistics} (left tail, sieve bootstrap)"
    di as txt "{hline 78}"
    di as txt %-30s "Statistic" %10s "Value" %9s "p-value" "    " %8s "1%" %8s "5%" %8s "10%"
    di as txt "{hline 78}"
    _xff_prow "t-bar, heterogeneous k_i" `tbar' `=`PV'[1,1]' `=`CV'[1,1]' `=`CV'[1,2]' `=`CV'[1,3]'
    _xff_prow "t-bar, homogeneous k = 1" `tbar1' `=`PV'[1,2]' `=`CV'[2,1]' `=`CV'[2,2]' `=`CV'[2,3]'
    di as txt "{hline 78}"
    local eqn "(6)"
    if (`coint') local eqn "(21)"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10. t-bar: Omay-Iren eq. `eqn'. Critical values"
    di as txt "from the bootstrap, which keeps the cross-section dependence (periods"
    di as txt "resampled jointly)."

    local concl ""
    local pmain = `PV'[1, 1]
    if (!missing(`pmain')) {
        local pmf : di %5.3f `pmain'
        local h0 "unit root"
        if (`coint') local h0 "no cointegration"
        if (`pmain' <= `lv') local concl "`h0' rejected (bootstrap p = `pmf')"
        else local concl "`h0' not rejected (bootstrap p = `pmf')"
        di
        di as txt "Conclusion at `level'%: " as res "`concl'"
        if (`pmain' <= `lv' & !`coint') di as txt "   some units are stationary around a smooth Fourier trend"
        if (`pmain' <= `lv' & `coint') di as txt "   some units are cointegrated around a smooth Fourier trend"
    }

    // ------------------------------------------------------------------
    // results
    // ------------------------------------------------------------------
    matrix colnames `U' = lags k t F p_F p_boot lags_k1 t_k1 p_boot_k1
    local rn ""
    foreach id of local ids {
        local rn "`rn' `id'"
    }
    matrix rownames `U' = `rn'
    if (`coint') matrix rownames `BE' = `rn'
    matrix colnames `CV' = c1 c2 c3
    matrix rownames `CV' = tbar_boot tbar_k1_boot F_sim_90_95_99
    matrix colnames `PV' = p_boot p_boot_k1

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        local gb ""
        if (`hasb') local gb "boot(`BT')"
        local co ""
        if (`coint') local co "coint"
        capture noisily _xtptcointplot_ff `types', unit(`U') y(`YY') fit(`FT') fit1(`F1') ///
            prof(`PR') kg(`KG') cv(`CV') `gb' tbar(`tbar') tbar1(`tbar1') t0(`t0')        ///
            delta(`delta') tf(`tf') units(`unames') depvar(`varlist') name(`name')       ///
            export(`"`export'"') `co' 
    }

    capture matrix drop _xpcL_ffU _xpcL_ffY _xpcL_ffF _xpcL_ff1 _xpcL_ffP _xpcL_ffK _xpcL_ffQ _xpcL_ffB
    matrix _xpcL_ffU = `U'
    matrix _xpcL_ffY = `YY'
    matrix _xpcL_ffF = `FT'
    matrix _xpcL_ff1 = `F1'
    matrix _xpcL_ffP = `PR'
    matrix _xpcL_ffK = `KG'
    matrix _xpcL_ffQ = `CV'
    if (`hasb') matrix _xpcL_ffB = `BT'
    global XPCL_method "ffips"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_ffinfo "`tbar' `tbar1' `t0' `delta' `tf'"
    global XPCL_ffcoint "`coint'"

    return scalar N = `N'
    return scalar T = `n'
    return scalar T_est = `Te'
    return scalar maxlags = `pmax'
    return scalar tbar = `tbar'
    return scalar tbar_k1 = `tbar1'
    return scalar p_boot = `PV'[1, 1]
    return scalar p_boot_k1 = `PV'[1, 2]
    return scalar reps = `nb'
    return scalar freps = `nf'
    return scalar kmin = `kmin'
    return scalar kmax = `kmax'
    return scalar kstep = `kstep'
    return local method "ffips"
    local dlr "constant"
    if (`tr') local dlr "trend"
    return local det "`dlr'"
    return local conclusion "`concl'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    if (`coint') {
        return local cmd "xtptcoint test"
        return local indepvars "`cointvars'"
        local dl1 "constant"
        if (`det1' == 0) local dl1 "none"
        if (`det1' == 2) local dl1 "trend"
        return local det1 "`dl1'"
        return matrix beta = `BE'
    }
    else return local cmd "xtptcoint urt"
    return matrix units = `U'
    return matrix cv = `CV'
    return matrix pvalues = `PV'
    return matrix fitted = `FT'
    return matrix fitted_k1 = `F1'
    return matrix ssr_profile = `PR'
    return matrix kgrid = `KG'
    if (`hasb') return matrix boot = `BT'
    if (`hasf') return matrix fsim = `FS'
end

program define _xff_star, rclass
    args p
    local st ""
    if (!missing(`p')) {
        if (`p' <= 0.10) local st "*"
        if (`p' <= 0.05) local st "**"
        if (`p' <= 0.01) local st "***"
    }
    return local st "`st'"
end

program define _xff_prow
    args lab v p q1 q5 q10
    local vf : di %10.4f `v'
    if (missing(`v')) local vf ""
    local pf : di %9.4f `p'
    if (missing(`p')) local pf ""
    _xff_star `p'
    local st "`r(st)'"
    local a : di %8.3f `q1'
    local b : di %8.3f `q5'
    local c : di %8.3f `q10'
    if (missing(`q1')) local a ""
    if (missing(`q5')) local b ""
    if (missing(`q10')) local c ""
    di as txt %-30s `"`lab'"' as res %10s "`vf'" %9s "`pf'" as txt " " %-3s "`st'" ///
        as res %8s "`a'" %8s "`b'" %8s "`c'"
end
