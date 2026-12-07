*! xtptcoint_urtbc 1.0.0  03dec2026
*! Panel TAR unit-root (convergence) tests of Beyaert and Camacho (2008),
*! Review of Development Economics 12: 668-681; called by
*! xtptcoint urt ..., method(bc)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urtbc, rclass
    version 14.0
    syntax varname(numeric) [if] [in] [, Method(string) CSDemean Lags(integer -1) ///
        MAXLags(integer 4) DMAX(integer 0) TRIM(real 0.15) TRANSition(string)      ///
        Reps(integer 499) SEED(string) NOBOOTstrap NOUNITs Level(real 5)           ///
        GRaph PLot(string) NAME(string) EXPort(string)]

    if (`trim' <= 0 | `trim' >= 0.5) {
        di as err "trim() must lie strictly between 0 and 0.5"
        exit 198
    }
    if (`level' <= 0 | `level' >= 100) {
        di as err "level() must lie strictly between 0 and 100"
        exit 198
    }
    local B `reps'
    if ("`nobootstrap'" != "") local B 0
    if (`B' < 0) {
        di as err "reps() must be non-negative"
        exit 198
    }
    if (`lags' >= 0) local maxlags `lags'
    if (`maxlags' < 0) {
        di as err "maxlags() must be non-negative"
        exit 198
    }
    if (`dmax' < 0) {
        di as err "dmax() must be non-negative"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'
    local csdm = ("`csdemean'" != "")

    // ------------------------------------------------------------------
    // panel structure: balanced and gap free (the bootstrap resamples whole
    // cross-sections, WP eq. 11)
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
        di as err "the panel is unbalanced (T from `nmin' to `nmax'); the bootstrap"
        di as err "resamples complete cross-sections, so a balanced panel is required"
        exit 459
    }
    local n `nmin'
    local N : word count `ids'
    if (`N' < 2) {
        di as err "at least two panel units are required"
        exit 2001
    }

    // transition unit fixed by the user
    local mfix 0
    if ("`transition'" != "") {
        local pos 0
        local k 0
        foreach id of local ids {
            local ++k
            local lab : label (`ivar') `id'
            if ("`id'" == "`transition'" | `"`lab'"' == `"`transition'"') local pos `k'
        }
        if (`pos' == 0) {
            di as err "transition(): unit `transition' not found in `ivar'"
            exit 198
        }
        local mfix `pos'
    }

    // sample size: each regime must hold at least k0 + 2 observations
    local pq = max(`maxlags', `dmax', 1)
    local Teff = `n' - `pq' - 1
    if (floor(`trim' * `Teff') < `maxlags' + 4) {
        di as err "T = `n' is too short for maxlags(`maxlags') with trim(`trim');"
        di as err "each regime needs at least maxlags() + 4 observations"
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

    // ------------------------------------------------------------------
    // engine
    // ------------------------------------------------------------------
    xtptcoint_tarengine _xbc_main("`varlist'", "`one'", `n', `lags', `maxlags', `dmax', `trim', `mfix', `B', `csdm')
    if (_xbc_ok == 0) {
        di as err "the TAR model could not be estimated (no admissible threshold or singular"
        di as err "covariance matrix); reduce maxlags() or trim()"
        exit 498
    }
    tempname S PV TH U PROF MD REG BU BR BF
    matrix `S'    = _xbc_stat
    matrix `PV'   = _xbc_pv
    matrix `TH'   = _xbc_theta
    matrix `U'    = _xbc_unit
    matrix `PROF' = _xbc_prof
    matrix `MD'   = _xbc_md
    matrix `REG'  = _xbc_reg
    if (`B' > 0) {
        matrix `BU' = _xbc_bu
        matrix `BR' = _xbc_br
        matrix `BF' = _xbc_bf
    }
    local nfail = _xbc_nfail
    local Bok = _xbc_B
    local m   = `TH'[1, 1]
    local d   = `TH'[1, 2]
    local lam = `TH'[1, 3]
    local frI = `TH'[1, 4]
    local s2  = `TH'[1, 5]
    local T   = `TH'[1, 6]
    local p   = `TH'[1, 8]
    local dmx = `TH'[1, 9]
    local s   = `TH'[1, 10]
    local mid : word `m' of `ids'
    local mlab : word `m' of `unames'
    // calendar time of the first estimation period
    local tstart = `t0' + (`s' - 1) * `delta'
    matrix `REG'[1, 1] = `REG'[1, 1]
    forvalues r = 1/`=rowsof(`REG')' {
        matrix `REG'[`r', 1] = `t0' + (`REG'[`r', 1] - 1) * `delta'
    }

    local lv = `level' / 100
    local vrd "unit root"
    local vst "stationary"
    if (`csdm') {
        local vrd "divergence"
        local vst "convergence"
    }

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Beyaert-Camacho (2008) panel TAR unit-root test}"
    di as txt "Linear model (Evans-Karras 1996; BC eq. 1), FGLS in SURE form:"
    di as txt "   dg_it = d_i + r_i g_i,t-1 + sum_j f_ij dg_i,t-j + e_it"
    di as txt "TAR model (BC eq. 2): all coefficients switch between regime I"
    di as txt "   (z_t-1 < lambda) and regime II, z_t = g_m,t - g_m,t-d"
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T): " as res `n' ///
        as txt "  (estimation: " as res `T' as txt ")"
    if (`csdm') di as txt "Series         : " as res "g_it = y_it - mean_j y_jt" as txt " (cross-section demeaned)"
    else di as txt "Series         : " as res "`varlist'" as txt " (as given)"
    if (`lags' >= 0) di as txt "Lags (p)       : " as res "`p'" as txt " (fixed)"
    else di as txt "Lags (p)       : " as res "`p'" as txt " (Ljung-Box, max `maxlags')"
    di as txt "Grid           : " as res "m = 1..`N', d = 1..`dmx', lambda in observed z" ///
        as txt " (trim " as res %4.2f `trim' as txt ")"
    if (`mfix' > 0) di as txt "                 transition unit fixed by the user"
    if (`B' > 0) {
        di as txt "Bootstrap      : " as res "`Bok' replications" as txt " (rows of residuals resampled)"
        if (`nfail' > 0) di as txt "                 `nfail' replications dropped (non-finite)"
    }
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // linear model
    // ------------------------------------------------------------------
    di as txt "{bf:1. Linear model} (FGLS SURE)"
    di as txt "{hline 78}"
    di as txt %-31s "Test" %11s "Statistic" %9s "Boot. p" "    " "Null hypothesis"
    di as txt "{hline 78}"
    _xbc_row "Unit root, common rho (t)" `=`S'[1,8]' `=`PV'[1,9]' `lv' "rho_i = 0 (`vrd')"
    _xbc_row "Constants (Phi)" `=`S'[1,9]' `=`PV'[1,10]' `lv' "d_i = 0 (absolute)"
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // TAR model
    // ------------------------------------------------------------------
    di
    di as txt "{bf:2. TAR model} (grid-FGLS)"
    di as txt "{hline 78}"
    local lamf : di %9.4f `lam'
    local frf : di %5.1f 100 * `frI'
    di as txt "Transition unit: " as res "`mlab'" as txt "   delay d = " as res `d' ///
        as txt "   lambda = " as res "`lamf'" as txt "   regime I: " as res "`frf'%"
    di as txt "{hline 78}"
    di as txt %-31s "Linearity test" %11s "Statistic" %9s "Boot. p" "    " "Bootstrap DGP"
    di as txt "{hline 78}"
    _xbc_row "LR = -2 ln(L1/L2)" `=`S'[1,1]' `=`PV'[1,1]' `lv' "linear model (1)"
    _xbc_row "" `=`S'[1,1]' `=`PV'[1,2]' `lv' "linear, unit root (22)"
    local pcons = max(`PV'[1, 1], `PV'[1, 2])
    di as txt "{hline 78}"
    di as txt %-31s "Unit root, H0: r_I = r_II = 0" %11s "Statistic" %9s "Boot. p" "    " "Alternative"
    di as txt "{hline 78}"
    _xbc_row "Regime I (t_I, left tail)" `=`S'[1,2]' `=`PV'[1,3]' `lv' "r_I < 0, r_II = 0"
    _xbc_row "Regime II (t_II, left tail)" `=`S'[1,3]' `=`PV'[1,4]' `lv' "r_I = 0, r_II < 0"
    _xbc_row "Both (R2 = t_I^2 + t_II^2)" `=`S'[1,4]' `=`PV'[1,5]' `lv' "r_I < 0, r_II < 0"
    di as txt "{hline 78}"
    di as txt %-31s "Constants, H0: d = 0" %11s "Statistic" %9s "Boot. p" "    " "Regime"
    di as txt "{hline 78}"
    _xbc_row "Phi_b" `=`S'[1,6]' `=`PV'[1,7]' `lv' "I"
    _xbc_row "Phi_c" `=`S'[1,7]' `=`PV'[1,8]' `lv' "II"
    _xbc_row "Phi_a" `=`S'[1,5]' `=`PV'[1,6]' `lv' "both"
    di as txt "{hline 78}"
    if (`B' > 0) di as txt "*** p<0.01, ** p<0.05, * p<0.10. t: left tail; LR, R2, Phi: right tail."

    // ------------------------------------------------------------------
    // conclusion (BC Sec. 2; WP Sec. 3.3-3.4), at level()
    // ------------------------------------------------------------------
    local concl ""
    local cabs ""
    if (`B' > 0) {
        local lin = (`pcons' > `lv')
        local pcf : di %5.3f `pcons'
        local clin "linearity rejected (conservative p = `pcf')"
        if (`lin') {
            local clin "linearity not rejected (conservative p = `pcf')"
            local concl "linear model:"
            if (`PV'[1, 9] <= `lv') {
                local concl "`concl' `vst'"
                if (`PV'[1, 10] <= `lv') local cabs "conditional (d_i != 0)"
                else local cabs "absolute (d_i = 0)"
            }
            else local concl "`concl' `vrd'"
        }
        else {
            local r1 = (`PV'[1, 3] <= `lv')
            local r2 = (`PV'[1, 4] <= `lv')
            local rb = (`PV'[1, 5] <= `lv')
            if (`r1' & `r2') local concl "TAR model; `vst' in both regimes (full)"
            else if (`r1' & !`r2') local concl "TAR model; `vst' in regime I only (partial)"
            else if (!`r1' & `r2') local concl "TAR model; `vst' in regime II only (partial)"
            else if (`rb') local concl "TAR model; R2 rejects the joint null, neither regime alone"
            else local concl "TAR model; `vrd' in both regimes"
            local fa = (`PV'[1, 6] <= `lv')
            local fb = (`PV'[1, 7] <= `lv')
            local fc = (`PV'[1, 8] <= `lv')
            if (`r1' & `r2') {
                if (`fb' & `fc') local cabs "conditional in both regimes"
                else if (`fb') local cabs "conditional in regime I, absolute in regime II"
                else if (`fc') local cabs "conditional in regime II, absolute in regime I"
                else if (`fa') local cabs "conditional (Phi_a)"
                else local cabs "absolute in both regimes"
            }
            if (`r1' & !`r2') {
                if (`fb') local cabs "conditional in regime I"
                else local cabs "absolute in regime I"
            }
            if (!`r1' & `r2') {
                if (`fc') local cabs "conditional in regime II"
                else local cabs "absolute in regime II"
            }
        }
        di
        di as txt "Conclusion at `level'%: " as res "`clin'"
        di as txt "                 " as res "`concl'"
        if ("`cabs'" != "") di as txt "                 " as res "`cabs'"
    }

    // ------------------------------------------------------------------
    // unit table
    // ------------------------------------------------------------------
    if ("`nounits'" == "") {
        di
        di as txt "{bf:Unit coefficients} (TAR model, grid-FGLS; t ratios in parentheses)"
        di as txt "{hline 79}"
        di as txt %-11s "Unit" %17s "rho_I" %17s "rho_II" %17s "delta_I" %17s "delta_II"
        di as txt "{hline 79}"
        forvalues i = 1/`N' {
            local u : word `i' of `unames'
            local line ""
            foreach c in 1 3 5 7 {
                local c2 = `c' + 1
                local v : di %7.4f `U'[`i', `c']
                local tt : di %6.2f `U'[`i', `c2']
                local line `"`line' `v' (`tt')"'
            }
            local u = abbrev("`u'", 11)
            di as txt %-11s "`u'" as res `"`line'"'
        }
        di as txt "{hline 79}"
        di as txt "Half-life of a deviation in regime j: ln(0.5) / ln(1 + rho_j), rho_j < 0."
    }

    restore

    // ------------------------------------------------------------------
    // result matrices
    // ------------------------------------------------------------------
    matrix colnames `S' = LR tI tII R2 Phia Phib Phic tlin Philin
    matrix colnames `PV' = LR_u LR_r tI tII R2 Phia Phib Phic tlin Philin
    matrix colnames `U' = rhoI t_rhoI rhoII t_rhoII deltaI t_deltaI deltaII t_deltaII rho_lin t_rho_lin delta_lin t_delta_lin
    local rn ""
    foreach id of local ids {
        local rn "`rn' `id'"
    }
    matrix rownames `U' = `rn'
    matrix colnames `PROF' = lambda fracI s2
    matrix colnames `REG' = time z regimeI
    if (`B' > 0) {
        matrix colnames `BU' = LR
        matrix colnames `BR' = LR tI tII R2 tlin
        matrix colnames `BF' = Phia Phib Phic Philin
    }
    local unames : list retokenize unames

    // graphs (before the matrices are moved into r())
    local mlb = cond(`csdm', 1, 0)
    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        local gb ""
        if (`B' > 0) local gb "bu(`BU') br(`BR') bf(`BF')"
        capture noisily _xtptcointplot_bc `types', stat(`S') unit(`U') prof(`PROF') reg(`REG') ///
            `gb' lambda(`lam') d(`d') mlab(`mlab') units(`unames') depvar(`varlist') ivar(`ivar') ///
            tvar(`tvar') csdm(`csdm') name(`name') export(`"`export'"')
    }

    // copy kept for xtptcointplot
    capture matrix drop _xpcL_bcS _xpcL_bcU _xpcL_bcP _xpcL_bcR _xpcL_bcBU _xpcL_bcBR _xpcL_bcBF
    matrix _xpcL_bcS = `S'
    matrix _xpcL_bcU = `U'
    matrix _xpcL_bcP = `PROF'
    matrix _xpcL_bcR = `REG'
    if (`B' > 0) {
        matrix _xpcL_bcBU = `BU'
        matrix _xpcL_bcBR = `BR'
        matrix _xpcL_bcBF = `BF'
    }
    global XPCL_method "bc"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_bclam "`lam'"
    global XPCL_bcd "`d'"
    global XPCL_bcm "`mlab'"
    global XPCL_bccsdm "`csdm'"

    // ------------------------------------------------------------------
    // stored results
    // ------------------------------------------------------------------
    return scalar N = `N'
    return scalar T = `n'
    return scalar T_est = `T'
    return scalar lags = `p'
    return scalar dmax = `dmx'
    return scalar trim = `trim'
    return scalar reps = `Bok'
    return scalar lambda = `lam'
    return scalar delay = `d'
    return scalar transition = `mid'
    return scalar fracI = `frI'
    return scalar s2 = `s2'
    return scalar LR = `S'[1, 1]
    return scalar tI = `S'[1, 2]
    return scalar tII = `S'[1, 3]
    return scalar R2 = `S'[1, 4]
    return scalar Phia = `S'[1, 5]
    return scalar Phib = `S'[1, 6]
    return scalar Phic = `S'[1, 7]
    return scalar tlin = `S'[1, 8]
    return scalar Philin = `S'[1, 9]
    return scalar p_LR_u = `PV'[1, 1]
    return scalar p_LR_r = `PV'[1, 2]
    return scalar p_tI = `PV'[1, 3]
    return scalar p_tII = `PV'[1, 4]
    return scalar p_R2 = `PV'[1, 5]
    return scalar p_Phia = `PV'[1, 6]
    return scalar p_Phib = `PV'[1, 7]
    return scalar p_Phic = `PV'[1, 8]
    return scalar p_tlin = `PV'[1, 9]
    return scalar p_Philin = `PV'[1, 10]
    return local method "bc"
    return local transition_unit "`mlab'"
    return local conclusion "`concl'"
    return local convergence_type "`cabs'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    return local cmd "xtptcoint urt"
    return matrix stats = `S'
    return matrix pvalues = `PV'
    return matrix units = `U'
    return matrix grid = `PROF'
    return matrix grid_md = `MD'
    return matrix regime = `REG'
    if (`B' > 0) {
        return matrix boot_u = `BU'
        return matrix boot_r = `BR'
        return matrix boot_f = `BF'
    }
end

// one table row: label, statistic, p-value with stars, note
program define _xbc_row
    args lab v p lv note
    local st ""
    if (!missing(`p')) {
        if (`p' <= 0.10) local st "*"
        if (`p' <= 0.05) local st "**"
        if (`p' <= 0.01) local st "***"
    }
    local pf : di %9.4f `p'
    if (missing(`p')) local pf ""
    di as txt %-31s `"`lab'"' as res %11.4f `v' %9s "`pf'" as txt " " %-4s "`st'" `"`note'"'
end
