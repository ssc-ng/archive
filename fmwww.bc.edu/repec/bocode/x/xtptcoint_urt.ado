*! xtptcoint_urt 1.0.0  03dec2026
*! Panel unit-root tests against ESTAR / asymmetric ESTAR alternatives
*!   method(uo): Ucar & Omay (2009), Economics Letters 104, 5-8
*!   method(eo): Emirmahmutoglu & Omay (2014), Economic Modelling 40, 184-190
*!   method(bc): Beyaert & Camacho (2008), Rev. Dev. Economics 12, 668-681
*!               (xtptcoint_urtbc.ado)
*!   method(ncips): Cerrato et al. (2011) (xtptcoint_urtnc.ado)
*!   method(lstt|lsttestar): Omay-Hasanov-Shin (2018), Omay-Ucar (2023)
*!               (xtptcoint_urtlstt.ado)
*!   method(ffips): Omay-Iren (2021) (xtptcoint_urtff.ado)
*!   method(plstar): Sandberg (2016) (xtptcoint_urtps.ado)
*!   method(rtar): Shin (2011) (xtptcoint_urtsh.ado)
*!   method(nliv): Chang (2002) (xtptcoint_urtch.ado)
*!   method(uo) with cointvars(): residual-based panel cointegration test
*!               against ESTAR adjustment, Omay, Hasanov & Ucar (2014),
*!               Applied Econometrics 34(2): 36-55 (called by xtptcoint test)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urt, rclass
    version 14.0
    // method(bc): Beyaert-Camacho (2008) panel TAR tests, own option set
    local zero `"`0'"'
    syntax varname(numeric) [if] [in] [, Method(string) *]
    if inlist(lower("`method'"), "bc", "beyaertcamacho", "tar") {
        xtptcoint_urtbc `zero'
        return add
        exit
    }
    if inlist(lower("`method'"), "ncips", "ncadf", "cdls", "cerrato") {
        xtptcoint_urtnc `zero'
        return add
        exit
    }
    if inlist(lower("`method'"), "ffips", "fourier", "oi2021", "fips") {
        xtptcoint_urtff `zero'
        return add
        exit
    }
    if inlist(lower("`method'"), "nliv", "chang", "chang2002", "igf") {
        xtptcoint_urtch `zero'
        return add
        exit
    }
    if inlist(lower("`method'"), "rtar", "shin", "shin2011", "robusttar", "mtar") {
        xtptcoint_urtsh `zero'
        return add
        exit
    }
    if inlist(lower("`method'"), "plstar", "plstart", "sandberg", "sandberg2016") {
        xtptcoint_urtps `zero'
        return add
        exit
    }
    if inlist(lower("`method'"), "lstt", "ohs", "ohs2018", "lsttestar", "ou2023", "plsttestar") {
        xtptcoint_urtlstt `zero'
        return add
        exit
    }
    local 0 `"`zero'"'
    syntax varname(numeric) [if] [in] [, Method(string) TRend NOConstant ///
        Lags(integer -1) MAXLags(integer -1) IC(string) Reps(integer 1000)  ///
        SEED(string) NOBOOTstrap MOMents(string) MReps(integer 10000)       ///
        CVsim(integer 0) NOTAS SPSM SPSMLevel(real 10) GRaph PLot(string)  ///
        NAME(string) EXPort(string) NOUNITs BOOTDet(string)                ///
        COINTvars(varlist numeric) SLopes(string)]

    // ------------------------------------------------------------------
    // options
    // ------------------------------------------------------------------
    local method = lower("`method'")
    if ("`method'" == "" | "`method'" == "uo" | "`method'" == "ucaromay") {
        local meth 1
    }
    else if ("`method'" == "eo" | "`method'" == "emirmahmutogluomay" | "`method'" == "aestar") {
        local meth 2
    }
    else {
        di as err "method() must be {bf:uo}, {bf:eo}, {bf:bc}, {bf:ncips}, {bf:lstt}, {bf:lsttestar}, {bf:ffips}, {bf:plstar}, {bf:rtar} or {bf:nliv}"
        exit 198
    }
    if ("`trend'" != "" & "`noconstant'" != "") {
        di as err "options trend and noconstant may not be combined"
        exit 198
    }
    local cs 2
    if ("`trend'" != "") local cs 3
    if ("`noconstant'" != "") local cs 1
    local pmax `maxlags'
    if (`pmax' < 0) {
        local pmax 6
        if (`meth' == 2) local pmax 8
    }
    if (`lags' >= 0) local pmax `lags'
    local ic = lower("`ic'")
    if ("`ic'" == "" | "`ic'" == "sic" | "`ic'" == "bic" | "`ic'" == "sbc") local icn 1
    else if ("`ic'" == "aic") local icn 2
    else {
        di as err "ic() must be {bf:sic} or {bf:aic}"
        exit 198
    }
    local B `reps'
    if ("`nobootstrap'" != "") local B 0
    if (`B' < 0) {
        di as err "reps() must be non-negative"
        exit 198
    }
    local moments = lower("`moments'")
    local msrc 1
    if ("`moments'" == "sim" | "`moments'" == "simulate") local msrc 2
    else if !("`moments'" == "" | "`moments'" == "table") {
        di as err "moments() must be {bf:table} or {bf:sim}"
        exit 198
    }
    local tasb 1
    if ("`notas'" != "" | `meth' == 1) local tasb 0
    if ("`spsm'" != "" & `B' == 0) {
        di as err "option spsm requires the bootstrap (reps() > 0)"
        exit 198
    }
    local bootdet = lower("`bootdet'")
    local bdet 0
    if ("`bootdet'" == "paper" | "`bootdet'" == "uo") local bdet 1
    else if !("`bootdet'" == "" | "`bootdet'" == "none" | "`bootdet'" == "eo") {
        di as err "bootdet() must be {bf:none} or {bf:paper}"
        exit 198
    }
    // cointegration mode (Omay, Hasanov & Ucar 2014)
    local coint 0
    if ("`cointvars'" != "") local coint 1
    local slopes = lower("`slopes'")
    local slo 1
    if ("`slopes'" == "unit" | "`slopes'" == "heterogeneous" | "`slopes'" == "het") local slo 2
    else if !("`slopes'" == "" | "`slopes'" == "common" | "`slopes'" == "pooled") {
        di as err "slopes() must be {bf:common} or {bf:unit}"
        exit 198
    }
    if (`coint') {
        if (`meth' != 1) {
            di as err "cointvars() is available with method(uo) only"
            exit 198
        }
        if ("`trend'" != "" | "`noconstant'" != "") {
            di as err "options trend and noconstant are not available with the cointegration test"
            exit 198
        }
        if ("`spsm'" != "") {
            di as err "option spsm is not available with the cointegration test"
            exit 198
        }
        local cvsim 0
    }
    else if ("`slopes'" != "") {
        di as err "option slopes() requires cointvars()"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'

    // ------------------------------------------------------------------
    // panel structure: balanced, no gaps (sieve bootstrap resamples whole
    // cross-section columns, Chang 2004)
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
    }
    if (`ngap' > 0) {
        di as err "`varlist' has gaps in `tvar' within panels; a gap-free panel is required"
        exit 459
    }
    if (`nmin' != `nmax') {
        di as err "the panel is unbalanced (T from `nmin' to `nmax'); the sieve bootstrap"
        di as err "resamples complete cross-sections, so a balanced panel is required"
        exit 459
    }
    local n `nmin'
    local N : word count `ids'
    if (`N' < 2) {
        di as err "at least two panel units are required"
        exit 2001
    }
    // estimable regressions: n - p - 1 rows, p + 1 (UO) or p + 2 (EO) columns,
    // at least two residual degrees of freedom
    if (`n' < 2 * `pmax' + 5 + (`meth' == 2)) {
        di as err "T = `n' is too short for maxlags(`pmax'); reduce maxlags() or lags()"
        exit 2001
    }
    // unit labels
    local unames ""
    foreach id of local ids {
        local lab : label (`ivar') `id'
        local lab = subinstr(`"`lab'"', " ", "_", .)
        local lab = abbrev(`"`lab'"', 14)
        local unames `"`unames' `"`lab'"'"'
    }

    // ------------------------------------------------------------------
    // engine
    // ------------------------------------------------------------------
    local pfix `lags'
    if (`coint') {
        local kx : word count `cointvars'
        if (`slo' == 2 & `n' < `kx' + 8) {
            di as err "T = `n' is too short for unit-specific slopes on `kx' regressors"
            exit 2001
        }
        // time values of the first unit, for the residual graph
        local id1 : word 1 of `ids'
        tempname TV
        mkmat `tvar' if `ivar' == `id1', matrix(`TV')
        xtptcoint_engine _xpc_urt("`varlist'", "`one'", `n', `meth', `cs', `pfix', `pmax', `icn', `B', `msrc', `mreps', `cvsim', `tasb', "", `bdet', "`cointvars'", `slo')
        tempname BETA ULEV
        matrix `BETA' = _xpc_beta
        matrix `ULEV' = _xpc_ylev
        local cdst = _xpc_cd
        // pooled within regression: conventional standard errors, as in the
        // t-ratios printed under eq. (1) of the paper (descriptive only)
        if (`slo' == 1) {
            tempvar ydm
            tempname BSE
            quietly {
                local xdm ""
                foreach v of local cointvars {
                    tempvar d_`v'
                    by `ivar': egen double `d_`v'' = mean(`v')
                    replace `d_`v'' = `v' - `d_`v''
                    local xdm "`xdm' `d_`v''"
                }
                by `ivar': egen double `ydm' = mean(`varlist')
                replace `ydm' = `varlist' - `ydm'
                regress `ydm' `xdm', noconstant
                matrix `BSE' = J(1, `kx', .)
                local dfc = e(df_r) - `N'
                local j 0
                foreach v of local xdm {
                    local ++j
                    matrix `BSE'[1, `j'] = _se[`v'] * sqrt(e(df_r) / `dfc')
                }
            }
        }
    }
    else {
        xtptcoint_engine _xpc_urt("`varlist'", "`one'", `n', `meth', `cs', `pfix', `pmax', `icn', `B', `msrc', `mreps', `cvsim', `tasb', "", `bdet')
    }

    tempname RES UNIT BOOT CV PCV PV BCV EFIT BOOTA NLF
    matrix `RES'  = _xpc_res
    matrix `UNIT' = _xpc_unit
    matrix `NLF'  = _xpc_nlfit
    matrix `BOOT' = _xpc_boot
    matrix `CV'   = _xpc_cv
    matrix `PCV'  = _xpc_pcv
    matrix `PV'   = _xpc_pv
    matrix `BCV'  = _xpc_bcv
    local ptas = _xpc_ptas
    local nfa  = _xpc_nfa
    if (`meth' == 2 & `tasb' == 1 & `B' > 0) {
        matrix `EFIT'  = _xpc_estarfit
        matrix `BOOTA' = _xpc_boota
    }
    forvalues i = 1/`N' {
        local id : word `i' of `ids'
        matrix `UNIT'[`i', 1] = `id'
    }
    local Bok   = `RES'[1, 10]
    local nfail = `RES'[1, 11]
    local maxp  = `RES'[1, 7]
    local C1    = `RES'[1, 8]
    local C2    = `RES'[1, 9]
    local minp = .
    forvalues i = 1/`N' {
        local minp = min(`minp', `UNIT'[`i', 2])
    }

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    local detlab "intercept (y demeaned)"
    if (`cs' == 3) local detlab "intercept and trend (y detrended)"
    if (`cs' == 1) local detlab "none"
    local laglab "fixed at `lags'"
    if (`lags' < 0) {
        local iclab "SIC"
        if (`icn' == 2) local iclab "AIC"
        local laglab "`iclab', max `pmax' (selected `minp' to `maxp')"
    }

    di
    if (`coint') {
        di as txt "{bf:Omay-Hasanov-Ucar (2014) panel cointegration test against ESTAR adjustment}"
        di as txt "Stage 1 (eq. 1):  y_it = a_i + b'x_it + u_it" _c
        if (`slo' == 1) di as txt "   (pooled within, common b)"
        else di as txt "   (unit by unit, b_i)"
        di as txt "Stage 2 (eq. 6):  du_it = delta_i u_i,t-1^3 + sum_j r_ij du_i,t-j + e_it"
        di as txt "H0: delta_i = 0 for all i (no cointegration)"
        di as txt "H1: delta_i < 0 for some i (nonlinear, ESTAR cointegration)"
    }
    else if (`meth' == 1) {
        di as txt "{bf:Ucar-Omay (2009) panel unit-root test against ESTAR nonlinearity}"
        di as txt "H0: delta_i = 0 for all i (linear unit root)"
        di as txt "H1: delta_i < 0 for some i (globally stationary ESTAR)"
        di as txt "Auxiliary regression (UO eqs. 3, 9):"
        di as txt "   dy_it = delta_i y_i,t-1^3 + sum_j b_ij dy_i,t-j + e_it"
    }
    else {
        di as txt "{bf:Emirmahmutoglu-Omay (2014) panel unit-root test against asymmetric ESTAR}"
        di as txt "H0: phi1_i = phi2_i = 0 for all i (linear unit root)"
        di as txt "H1: globally stationary symmetric or asymmetric ESTAR for some i"
        di as txt "Auxiliary regression (EO eq. 2.8):"
        di as txt "   dy_it = phi1_i y_i,t-1^3 + phi2_i y_i,t-1^4 + sum_j d_ij dy_i,t-j + e_it"
    }
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T): " as res `n' as txt "  (balanced)"
    if (`coint') {
        local xl "`cointvars'"
        if (length("`xl'") > 58) local xl = substr("`xl'", 1, 55) + "..."
        di as txt "Regressors     : " as res "`xl'"
        di as txt "Residuals      : " as res "demeaned by the unit intercepts a_i"
    }
    else di as txt "Deterministics : " as res "`detlab'"
    di as txt "Lag order      : " as res "`laglab'"
    if (`meth' == 1) {
        local momlab "UO (2009) Table 1"
        // Table 1 rows (T = n - 1); other T are simulated by the engine
        local tabT "5 10 15 20 25 30 40 50 100 500 1000"
        local tn = `n' - 1
        local intab : list posof "`tn'" in tabT
        if (`msrc' == 2 | `cs' != 2 | `maxp' > 0 | `intab' == 0) local momlab "simulated for (T, p_i), `mreps' replications"
        if (`msrc' == 1 & `cs' == 2 & `minp' == 0 & `maxp' > 0 & `intab' > 0) local momlab "UO Table 1 if p_i = 0, else simulated (`mreps' reps)"
        di as txt "Moments of t_i : " as res "`momlab'"
        di as txt "Truncation     : " as res "C1 = " %6.4f `C1' ", C2 = " %6.4f `C2' as txt " (UO eq. 7, eps = 1e-6)"
    }
    if (`coint') {
        di as txt "CD (Pesaran)   : " as res %8.3f `cdst' as txt "  p = " as res %6.4f ///
            2 * normal(-abs(`cdst')) as txt "  (eq. 9, residuals of eq. 6)"
    }
    if (`B' > 0) {
        di as txt "Bootstrap      : " as res "sieve, `Bok' replications" as txt " (cross-section columns resampled)"
        if (`coint') di as txt "                 stage 1 re-estimated in every replication (x held fixed)"
        if (`meth' == 1 & `bdet' == 1) di as txt "                 d_i kept in the recursion (UO 2009, eq. 12)"
        if (`nfail' > 0) di as txt "                 `nfail' replications dropped (non-finite)"
    }
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // stage-1 coefficients (cointegration mode)
    // ------------------------------------------------------------------
    if (`coint') {
        if (`slo' == 1) {
            di as txt "{bf:Stage 1}: pooled within regression of `varlist' (common slopes)"
            di as txt %-20s "Regressor" %12s "Coef." %12s "Std. err." %10s "t"
            di as txt "{hline 54}"
            local j 0
            foreach v of local cointvars {
                local ++j
                local bj = `BETA'[1, `j']
                local sj = `BSE'[1, `j']
                di as txt %-20s abbrev("`v'", 20) as res %12.4f `bj' %12.4f `sj' %10.3f `bj' / `sj'
            }
            di as txt "{hline 54}"
            di as txt "t-ratios are descriptive (the regression is between I(1) series)."
        }
        else {
            di as txt "{bf:Stage 1}: unit-by-unit regressions of `varlist' (slopes b_i)"
            di as txt %-20s "Regressor" %11s "Mean" %11s "Std. dev." %11s "Min" %11s "Max"
            di as txt "{hline 64}"
            local j 0
            foreach v of local cointvars {
                local ++j
                mata: _xpc_bc = st_matrix("`BETA'")[., `j']
                mata: st_numscalar("_xpc_b1", mean(_xpc_bc))
                mata: st_numscalar("_xpc_b2", sqrt(variance(_xpc_bc)))
                mata: st_numscalar("_xpc_b3", min(_xpc_bc))
                mata: st_numscalar("_xpc_b4", max(_xpc_bc))
                di as txt %-20s abbrev("`v'", 20) as res %11.4f _xpc_b1 %11.4f _xpc_b2 ///
                    %11.4f _xpc_b3 %11.4f _xpc_b4
            }
            di as txt "{hline 64}"
            capture mata: mata drop _xpc_bc
            capture scalar drop _xpc_b1 _xpc_b2 _xpc_b3 _xpc_b4
        }
        di
    }

    // ------------------------------------------------------------------
    // panel table
    // ------------------------------------------------------------------
    di as txt %-20s "Test" %10s "Statistic" %9s "Boot. p" "   " %7s "1%" %7s "5%" %7s "10%" "  Source"
    di as txt "{hline 78}"
    if (`meth' == 1) {
        local zl "Z-bar_NL"
        if (`maxp' > 0) local zl "Z-bar_ANL"
        local rl1 "t-bar_NL"
        local rl2 "t-bar_NL (trunc.)"
        local rl3 "`zl'"
        local rl4 "`zl' (trunc.)"
        forvalues k = 1/4 {
            local v = `RES'[1, `k']
            local p = `PV'[1, `k']
            local w = cond(`k' <= 2, 1, 2)
            local tr = cond(mod(`k', 2) == 0, 1, 0)
            local rowp = `w' + 2 * `tr'
            local c1 = `PCV'[`rowp', 1]
            local c5 = `PCV'[`rowp', 2]
            local c10 = `PCV'[`rowp', 3]
            local src "UO Table `=`w' + 1'"
            if (missing(`c5')) {
                local c1 = `CV'[`k', 1]
                local c5 = `CV'[`k', 2]
                local c10 = `CV'[`k', 3]
                local src "simulated"
            }
            if (missing(`c5') & `B' > 0) {
                local c1 = `BCV'[`k', 1]
                local c5 = `BCV'[`k', 2]
                local c10 = `BCV'[`k', 3]
                local src "bootstrap"
            }
            if (missing(`c5') & `k' >= 3 & !`coint') {
                local c1 = invnormal(0.01)
                local c5 = invnormal(0.05)
                local c10 = invnormal(0.10)
                local src "N(0,1) asy."
            }
            if (missing(`c5')) local src "bootstrap only"
            _xpc_stars `v' `p' `c1' `c5' `c10' lower
            local st "`r(stars)'"
            di as txt %-20s "`rl`k''" as res %10.4f `v' %9.4f `p' as txt %-3s "`st'" ///
                as res %7.3f `c1' %7.3f `c5' %7.3f `c10' as txt "  `src'"
        }
    }
    else {
        local v = `RES'[1, 1]
        local p = `PV'[1, 1]
        local c1 = `CV'[1, 1]
        local c5 = `CV'[1, 2]
        local c10 = `CV'[1, 3]
        local src "simulated"
        if (missing(`c5') & `B' > 0) {
            local c1 = `BCV'[1, 1]
            local c5 = `BCV'[1, 2]
            local c10 = `BCV'[1, 3]
            local src "bootstrap"
        }
        _xpc_stars `v' `p' `c1' `c5' `c10' upper
        di as txt %-20s "F-bar_AE" as res %10.4f `v' %9.4f `p' as txt %-3s "`r(stars)'" ///
            as res %7.3f `c1' %7.3f `c5' %7.3f `c10' as txt "  `src'"
        local v = `RES'[1, 2]
        local p = `ptas'
        _xpc_stars `v' `p' . . . two
        di as txt %-20s "t-bar_as,AE" as res %10.4f `v' %9.4f `p' as txt %-3s "`r(stars)'" ///
            as txt " H0: phi2_i = 0 (symmetric), two-sided"
    }
    di as txt "{hline 78}"
    if (`B' > 0) di as txt "*** p<0.01, ** p<0.05, * p<0.10 (sieve-bootstrap p-values)"
    else di as txt "*** 1%, ** 5%, * 10% (critical values shown)"
    if (`coint') {
        di as txt "Z-bar standardizes t-bar with the unit-root moments of t_i,NL (OHU eq. 8);"
        di as txt "it has no tabulated distribution for residuals, so inference uses the sieve"
        di as txt "bootstrap (OHU Sec. 2.1; UO 2009). Rejection: some units are cointegrated."
        if (`B' > 0) {
            local pz = `PV'[1, 3]
            local cl "not rejected"
            if (`pz' <= 0.05) local cl "rejected"
            di as txt "Conclusion at 5%: no cointegration " as res "`cl'" as txt " (bootstrap p = " ///
                as res %5.3f `pz' as txt ")"
        }
    }
    else if (`meth' == 1) {
        di as txt "Z-bar = sqrt(N)(t-bar - mean E_i)/sqrt(mean Var_i), UO eq. (8): N(0,1) as"
        di as txt "N -> inf under cross-section independence. Bootstrap p-values are robust to"
        di as txt "cross-section dependence (Chang 2004 sieve; UO 2009, Sec. 4)."
    }
    else {
        di as txt "F-bar_AE = mean of the Sollis (2009) F_i,AE (EO eq. 2.9), right-tailed."
        di as txt "t-bar_as,AE is read only after the unit-root null is rejected; its p-value"
        di as txt "comes from the ESTAR-null sieve bootstrap (EO Sec. 3, second algorithm)."
    }

    // ------------------------------------------------------------------
    // unit table
    // ------------------------------------------------------------------
    if ("`nounits'" == "") {
        di
        if (`meth' == 1) {
            mata: st_matrix("_xpc_ksscvm", (-3.48, -2.93, -2.66))
            if (`cs' == 3) mata: st_matrix("_xpc_ksscvm", (-3.93, -3.40, -3.13))
            if (`cs' == 1) mata: st_matrix("_xpc_ksscvm", (-2.82, -2.22, -1.92))
            local k1 = _xpc_ksscvm[1, 1]
            local k5 = _xpc_ksscvm[1, 2]
            local k10 = _xpc_ksscvm[1, 3]
            if (`coint') {
                local k1 .
                local k5 .
                local k10 .
            }
            if (`coint') di as txt "{bf:Individual statistics on the stage-1 residuals} (eq. 7)"
            else di as txt "{bf:Individual KSS statistics} (Kapetanios, Shin & Snell 2003)"
            di as txt "{hline 66}"
            di as txt %-16s "Unit" %6s "Lags" %12s "t_i,NL" %12s "truncated" %10s "Boot. p" "    " %7s "E(t_i)"
            di as txt "{hline 66}"
            forvalues i = 1/`N' {
                local u : word `i' of `unames'
                local pi = `UNIT'[`i', 2]
                local t = `UNIT'[`i', 3]
                local tt = `UNIT'[`i', 4]
                local pbi = `UNIT'[`i', 11]
                local ei = `UNIT'[`i', 7]
                _xpc_stars `t' `pbi' `k1' `k5' `k10' lower
                di as txt %-16s "`u'" as res %6.0f `pi' %12.4f `t' %12.4f `tt' %10.4f `pbi' ///
                    as txt %-4s "`r(stars)'" as res %7.3f `ei'
            }
            di as txt "{hline 66}"
            local srcs "bootstrap p-values"
            if (`B' == 0) local srcs "KSS (2003) asymptotic critical values (`k1', `k5', `k10')"
            if (`B' == 0 & `coint') local srcs "none without the bootstrap (no residual critical values)"
            di as txt "Stars: `srcs'"
        }
        else {
            mata: _xpc_S = (4.009, 4.886, 6.891 \ 4.157, 4.954, 6.883 \ 4.173, 4.971, 6.806 \ 3.725, 4.557, 6.236)
            if (`cs' == 1) mata: _xpc_S = (3.577, 4.464, 6.781 \ 3.527, 4.365, 6.272 \ 3.496, 4.297, 6.066 \ 3.449, 4.246, 6.044)
            if (`cs' == 3) mata: _xpc_S = (5.415, 6.546, 8.799 \ 5.460, 6.463, 8.531 \ 5.590, 6.597, 8.954 \ 5.372, 6.292, 8.344)
            local srow 4
            if (`n' - 1 <= 400) local srow 3
            if (`n' - 1 <= 150) local srow 2
            if (`n' - 1 <= 75) local srow 1
            mata: st_matrix("_xpc_scv", _xpc_S[`srow', .])
            local s10 = _xpc_scv[1, 1]
            local s5 = _xpc_scv[1, 2]
            local s1 = _xpc_scv[1, 3]
            local trow : word `srow' of 50 100 200 asymptotic
            di as txt "{bf:Individual Sollis (2009) statistics}"
            di as txt "{hline 70}"
            di as txt %-16s "Unit" %6s "Lags" %11s "F_i,AE" %10s "Boot. p" "   " %10s "t_as,i" %10s "Boot. p"
            di as txt "{hline 70}"
            forvalues i = 1/`N' {
                local u : word `i' of `unames'
                local pi = `UNIT'[`i', 2]
                local f = `UNIT'[`i', 3]
                local ta = `UNIT'[`i', 4]
                local pbi = `UNIT'[`i', 11]
                local pai = `UNIT'[`i', 12]
                _xpc_stars `f' `pbi' `s1' `s5' `s10' upper
                local sf "`r(stars)'"
                _xpc_stars `ta' `pai' . . . two
                local sa "`r(stars)'"
                di as txt %-16s "`u'" as res %6.0f `pi' %11.4f `f' %10.4f `pbi' as txt %-3s "`sf'" ///
                    as res %10.4f `ta' %10.4f `pai' as txt " `sa'"
            }
            di as txt "{hline 70}"
            if (`B' > 0) di as txt "Stars: sieve-bootstrap p-values"
            else di as txt "Stars on F_i,AE: Sollis (2009) Table 1, T = `trow' (" %5.3f `s10' ", " %5.3f `s5' ", " %5.3f `s1' ")"
            di as txt "t_as,i: Sollis F_as = t_as^2; standard critical values apply only if phi1_i < 0"
        }
    }

    // ------------------------------------------------------------------
    // SPSM (Chortareas & Kapetanios 2009), EO Sec. 5
    // ------------------------------------------------------------------
    tempname SP
    if ("`spsm'" != "") {
        matrix _xpc_keep = J(`N', 1, 1)
        local step 0
        local go 1
        matrix `SP' = J(1, 6, .)
        while (`go') {
            local ++step
            xtptcoint_engine _xpc_urt("`varlist'", "`one'", `n', `meth', `cs', `pfix', `pmax', `icn', `B', `msrc', `mreps', 0, `tasb', "_xpc_keep", `bdet')
            local sv = _xpc_res[1, 1]
            local sp = _xpc_pv[1, 1]
            local sa = _xpc_res[1, 2]
            local spa = _xpc_ptas
            local Nc = _xpc_res[1, 5]
            if (`meth' == 1) local sa = _xpc_res[1, 3]
            if (`meth' == 1) local spa = _xpc_pv[1, 3]
            // unit with the strongest evidence of stationarity
            local best = .
            local bidx = .
            local bval = .
            local rows = rowsof(_xpc_unit)
            forvalues j = 1/`rows' {
                local sj = _xpc_unit[`j', 3]
                local oj = _xpc_unit[`j', 1]
                if (`meth' == 1) {
                    if (`sj' < `best' | missing(`best')) {
                        local best = `sj'
                        local bidx = `oj'
                    }
                }
                else {
                    if (`sj' > `best' | missing(`best')) {
                        local best = `sj'
                        local bidx = `oj'
                    }
                }
            }
            local rej = (`sp' <= `spsmlevel' / 100)
            if (`rej') {
                matrix _xpc_keep[`bidx', 1] = 0
                local bval = `best'
            }
            else {
                local bidx = .
            }
            matrix `SP' = `SP' \ (`Nc', `sv', `sp', `sa', `spa', `bidx')
            if (!`rej' | `Nc' <= 1) local go 0
            local ul_`step' ""
            if (!missing(`bidx')) {
                local ul_`step' : word `bidx' of `unames'
                local uv_`step' = `bval'
            }
        }
        matrix `SP' = `SP'[2..., 1...]
        matrix colnames `SP' = N stat pvalue stat2 pvalue2 removed
        local nsteps = rowsof(`SP')
        di
        di as txt "{bf:Sequential panel selection method} (Chortareas-Kapetanios 2009; EO 2014)"
        di as txt "Stop when the panel test no longer rejects at " as res "`spsmlevel'%"
        di as txt "{hline 78}"
        if (`meth' == 1) di as txt %5s "Step" %5s "N" %12s "t-bar_NL" %9s "Boot. p" %12s "Z-bar" %9s "Boot. p" "   " %-14s "Removed" %8s "t_i,NL"
        else di as txt %5s "Step" %5s "N" %12s "F-bar_AE" %9s "Boot. p" %12s "t-bar_as" %9s "Boot. p" "   " %-14s "Removed" %8s "F_i,AE"
        di as txt "{hline 78}"
        forvalues s = 1/`nsteps' {
            local u "`ul_`s''"
            local uvs ""
            if ("`u'" != "") local uvs : di %8.3f `uv_`s''
            if ("`u'" == "") local u "(stop)"
            di as res %5.0f `s' %5.0f `SP'[`s', 1] %12.4f `SP'[`s', 2] %9.4f `SP'[`s', 3] ///
                %12.4f `SP'[`s', 4] %9.4f `SP'[`s', 5] "   " as txt %-14s "`u'" as res "`uvs'"
        }
        di as txt "{hline 78}"
        di as txt "Units removed before the stop are classified as stationary (nonlinear"
        di as txt "mean reversion); the remaining units are classified as I(1)."
        capture matrix drop _xpc_keep
    }

    restore

    // ------------------------------------------------------------------
    // canonical result matrices
    // ------------------------------------------------------------------
    if (`meth' == 1) {
        matrix `UNIT' = (`UNIT'[1..., 1..5], `UNIT'[1..., 7..11])
        matrix colnames `UNIT' = unit lags t_NL t_trunc delta E_t Var_t E_trunc Var_trunc p_boot
        matrix colnames `NLF' = gamma unused rho unused2 ssr y05 y95
        matrix `NLF' = (`NLF'[1..., 1], `NLF'[1..., 3], `NLF'[1..., 5..7])
        matrix colnames `NLF' = gamma rho ssr y05 y95
    }
    else {
        matrix `UNIT' = (`UNIT'[1..., 1..6], `UNIT'[1..., 11..12])
        matrix colnames `UNIT' = unit lags F_AE t_as phi1 phi2 p_boot_F p_boot_tas
        matrix colnames `NLF' = gamma1 gamma2 rho1 rho2 ssr y05 y95
    }
    local unames : list retokenize unames
    local mlab = cond(`meth' == 1, "uo", "eo")
    local dlab = cond(`cs' == 1, "none", cond(`cs' == 2, "intercept", "trend"))

    // ------------------------------------------------------------------
    // graphs (drawn before the matrices are moved into r())
    // ------------------------------------------------------------------
    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        local gb ""
        if (`B' > 0) local gb "boot(`BOOT')"
        local gs ""
        if ("`spsm'" != "") local gs "spsm(`SP')"
        local gta ""
        if (`meth' == 2 & `tasb' == 1 & `B' > 0) local gta "boota(`BOOTA')"
        local gco ""
        if (`coint') local gco "coint(`ULEV') ctime(`TV')"
        capture noisily _xtptcointplot_run `types', unit(`UNIT') nlfit(`NLF') `gb' `gs' `gta' ///
            method(`mlab') det(`dlab') tlen(`n') obs1(`=`RES'[1, 1]') obs2(`=`RES'[1, 2]') ///
            obs3(`=`RES'[1, 3]') units(`unames') depvar(`varlist') ivar(`ivar') tvar(`tvar') ///
            name(`name') export(`"`export'"') `gco'
    }

    // ------------------------------------------------------------------
    // keep a copy of the last results for xtptcointplot (r() is cleared by
    // most later commands, including graph display)
    // ------------------------------------------------------------------
    capture matrix drop _xpcL_units _xpcL_nlfit _xpcL_boot _xpcL_boota _xpcL_spsm
    matrix _xpcL_units = `UNIT'
    matrix _xpcL_nlfit = `NLF'
    if (`B' > 0) matrix _xpcL_boot = `BOOT'
    if (`meth' == 2 & `tasb' == 1 & `B' > 0) matrix _xpcL_boota = `BOOTA'
    if ("`spsm'" != "") matrix _xpcL_spsm = `SP'
    capture matrix drop _xpcL_uoU _xpcL_uoT
    global XPCL_uocoint ""
    if (`coint') {
        matrix _xpcL_uoU = `ULEV'
        matrix _xpcL_uoT = `TV'
        global XPCL_uocoint "1"
    }
    global XPCL_method "`mlab'"
    global XPCL_det "`dlab'"
    global XPCL_T "`n'"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_obs1 = `RES'[1, 1]
    global XPCL_obs2 = `RES'[1, 2]
    global XPCL_obs3 = cond(`meth' == 1, `RES'[1, 3], 0)
    global XPCL_spsmlevel "`spsmlevel'"

    // ------------------------------------------------------------------
    // stored results
    // ------------------------------------------------------------------
    return scalar N = `N'
    return scalar T = `n'
    return scalar reps = `Bok'
    return scalar maxlag = `pmax'
    return local method "`mlab'"
    return local deterministics "`dlab'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    return local cmd "xtptcoint urt"
    if (`coint') {
        return local cmd "xtptcoint test"
        return local method "estar"
        return local indepvars "`cointvars'"
        return local slopes = cond(`slo' == 1, "common", "unit")
        return scalar cd = `cdst'
        return scalar p_cd = 2 * normal(-abs(`cdst'))
        if (`slo' == 1) {
            matrix colnames `BSE' = `cointvars'
            return matrix se_beta = `BSE'
        }
        matrix colnames `BETA' = `cointvars'
        return matrix beta = `BETA'
        return matrix resid = `ULEV'
    }
    if (`meth' == 1) {
        return scalar tbar = `RES'[1, 1]
        return scalar tbar_trunc = `RES'[1, 2]
        return scalar zbar = `RES'[1, 3]
        return scalar zbar_trunc = `RES'[1, 4]
        return scalar p_tbar = `PV'[1, 1]
        return scalar p_tbar_trunc = `PV'[1, 2]
        return scalar p_zbar = `PV'[1, 3]
        return scalar p_zbar_trunc = `PV'[1, 4]
        return scalar C1 = `C1'
        return scalar C2 = `C2'
        matrix colnames `PCV' = cv1 cv5 cv10
        matrix rownames `PCV' = tbar zbar tbar_trunc zbar_trunc
        return matrix cv_paper = `PCV'
    }
    else {
        return scalar Fbar = `RES'[1, 1]
        return scalar tbar_as = `RES'[1, 2]
        return scalar p_Fbar = `PV'[1, 1]
        return scalar p_tbar_as = `ptas'
        if (`tasb' == 1 & `B' > 0) {
            matrix colnames `EFIT' = gamma rho ar_lags
            return matrix estar_null = `EFIT'
            return matrix boot_tas = `BOOTA'
        }
    }
    matrix colnames `CV' = cv1 cv5 cv10
    return matrix cv_sim = `CV'
    matrix colnames `BCV' = cv1 cv5 cv10
    return matrix cv_boot = `BCV'
    return matrix nlfit = `NLF'
    return matrix units = `UNIT'
    if (`B' > 0) {
        return matrix boot = `BOOT'
    }
    if ("`spsm'" != "") return matrix spsm = `SP'
    capture matrix drop _xpc_res _xpc_unit _xpc_boot _xpc_cv _xpc_pcv _xpc_pv _xpc_bcv
    capture matrix drop _xpc_estarfit _xpc_boota _xpc_ksscvm _xpc_scv _xpc_mom _xpc_nlfit
    capture scalar drop _xpc_ptas _xpc_nfa _xpc_cd
    capture matrix drop _xpc_beta _xpc_ylev
    capture mata: mata drop _xpc_S
end

// significance stars: p-value when available, else critical values
program define _xpc_stars, rclass
    args v p c1 c5 c10 side
    local s ""
    if (!missing(`p')) {
        if (`p' < 0.10) local s "*"
        if (`p' < 0.05) local s "**"
        if (`p' < 0.01) local s "***"
    }
    else if (!missing(`c5') & "`side'" == "lower") {
        if (`v' <= `c10') local s "*"
        if (`v' <= `c5') local s "**"
        if (`v' <= `c1') local s "***"
    }
    else if (!missing(`c5') & "`side'" == "upper") {
        if (`v' >= `c10') local s "*"
        if (`v' >= `c5') local s "**"
        if (`v' >= `c1') local s "***"
    }
    return local stars "`s'"
end
