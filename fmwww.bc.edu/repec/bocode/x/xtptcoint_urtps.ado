*! xtptcoint_urtps 1.0.0  03dec2026
*! Unit-root tests in heterogeneous panel LSTAR / LSTART models with time as
*! transition variable (Sandberg 2016, Empirical Economics 51: 1053-1083);
*! called by xtptcoint urt ..., method(plstar)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_urtps, rclass
    version 14.0
    syntax varname(numeric) [if] [in] [, Method(string) TRend Lags(integer -1)   ///
        MAXLags(integer -1) IC(string) TABLET(integer 0) Reps(integer 499)          ///
        BTYPE(string) SEED(string) NOBOOTstrap CVReps(integer 999) NOSIM NOUNITs    ///
        Level(real 5) GRaph PLot(string) NAME(string) EXPort(string)]

    local tr = ("`trend'" != "")
    local ic = lower("`ic'")
    if ("`ic'" == "" | "`ic'" == "maic") local icn 1
    else if ("`ic'" == "aic") local icn 2
    else if inlist("`ic'", "bic", "sic", "sbc") local icn 3
    else {
        di as err "ic() must be {bf:maic}, {bf:aic} or {bf:bic}"
        exit 198
    }
    local btype = lower("`btype'")
    if ("`btype'" == "" | "`btype'" == "mvn" | "`btype'" == "normal") local bst 1
    else if inlist("`btype'", "iid", "resample", "periods") local bst 2
    else {
        di as err "btype() must be {bf:mvn} or {bf:iid}"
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
    if (`tablet' != 0 & `tablet' < 15) {
        di as err "tablet() must be at least 15 (first row of Sandberg's Table 6)"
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
    local pfix `lags'
    local pmax `maxlags'
    local pcap 0
    if (`pfix' >= 0) local pmax `pfix'
    if (`pmax' < 0) {
        local pmax = floor(12 * (`n' / 100)^0.25)
        local pm2 = floor((`n' - 21) / 2)
        if (`pm2' < `pmax') {
            local pmax = max(`pm2', 0)
            local pcap 1
        }
    }
    // Sandberg Sec. 4: T_i = T - p_i - 1 >= 15 (Table 6); auxiliary
    // regression with 9 + p_i (model tau) regressors
    if (`n' - `pmax' - 1 < 15 | `n' - 2 * `pmax' - 1 - 9 - `tr' < 5) {
        di as err "T = `n' is too short for `pmax' lags: the test needs T - p - 1 >= 15"
        di as err "and enough degrees of freedom in eq. (10)/(11); set a smaller maxlags()"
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
    capture matrix drop _xps_bt _xps_bq
    xtptcoint_psengine _xps_main("`varlist'", `n', `tr', `pfix', `pmax', `icn', `B', `R', `tablet', `bst')
    if (scalar(_xps_ok) == 0) {
        di as err "the auxiliary regression could not be estimated for at least one unit"
        exit 498
    }
    tempname U S YY BT BQ
    matrix `U'  = _xps_unit
    matrix `S'  = _xps_stat
    matrix `YY' = _xps_Y
    local hasb 0
    capture confirm matrix _xps_bt
    if (!_rc) {
        matrix `BT' = _xps_bt
        matrix `BQ' = _xps_bq
        local hasb 1
    }
    capture matrix drop _xps_unit _xps_stat _xps_Y _xps_bt _xps_bq
    capture scalar drop _xps_ok
    restore
    local Z3   = `S'[1, 1]
    local pZ3  = `S'[1, 2]
    local Z2   = `S'[1, 3]
    local pZ2  = `S'[1, 4]
    local tba  = `S'[1, 5]
    local tbd  = `S'[1, 6]
    local cd   = `S'[1, 7]
    local pcd  = `S'[1, 8]
    local lm   = `S'[1, 9]
    local dlm  = `S'[1, 10]
    local plm  = `S'[1, 11]
    local xi3  = `S'[1, 12]
    local s23  = `S'[1, 13]
    local pb   = `S'[1, 14]
    local nb   = `S'[1, 15]
    local Tcd  = `S'[1, 16]
    local Za   = `S'[1, 17]
    local pZa  = `S'[1, 18]
    local lv = `level' / 100

    // MacKinnon (2010, Table 2) response surfaces for the linear ADF t (N = 1)
    if (`tr' == 0) {
        local m1 "-3.43035 -6.5393 -16.786"
        local m5 "-2.86154 -2.8903 -4.234"
        local m10 "-2.56677 -1.5384 -2.809"
    }
    else {
        local m1 "-3.95877 -9.0531 -28.428"
        local m5 "-3.41049 -4.3904 -9.036"
        local m10 "-3.12705 -2.5856 -3.925"
    }
    tempname MK
    matrix `MK' = J(`N', 3, .)
    forvalues i = 1/`N' {
        local Ti = `U'[`i', 2]
        local k 0
        foreach lvl in m1 m5 m10 {
            local k = `k' + 1
            local b0 : word 1 of ``lvl''
            local b1 : word 2 of ``lvl''
            local b2 : word 3 of ``lvl''
            matrix `MK'[`i', `k'] = `b0' + `b1' / `Ti' + `b2' / (`Ti' * `Ti')
        }
    }

    // ------------------------------------------------------------------
    // header
    // ------------------------------------------------------------------
    local mdl "mu (PLSTAR, eq. 10)"
    if (`tr') local mdl "tau (PLSTART, eq. 11)"
    local lagl "fixed at `pfix'"
    if (`pfix' < 0) {
        local lagl "MAIC (Ng-Perron 2001), 0..`pmax', under H0"
        if (`icn' == 2) local lagl "AIC, 0..`pmax', under H0"
        if (`icn' == 3) local lagl "BIC, 0..`pmax', under H0"
    }
    local moml "Table 6 at T_i = T - p_i - 1 (interpolated in 1/T)"
    if (`tablet' > 0) local moml "Table 6 at T = `tablet'"
    di
    di as txt "{bf:Sandberg (2016) panel unit-root test, LSTAR models in time}"
    if (`tr' == 0) {
        di as txt "y_it = d_t'l_i + rho_i y_i,t-1 + (y_i,t-1 x (t, t^2, t^3))'phi_i"
        di as txt "       + sum_j z_ij dy_i,t-j + e_it,   d_t = (1, t, t^2, t^3)'   (eq. 10)"
    }
    else {
        di as txt "y_it = d*_t'l_i + rho_i y_i,t-1 + (y_i,t-1 x (t, t^2, t^3))'phi_i"
        di as txt "       + sum_j z_ij dy_i,t-j + e_it,   d*_t = (1, t, ..., t^4)'  (eq. 11)"
    }
    di as txt "H0: rho_i = 1 for all i (unit root);  H1: stationary LSTAR(T) for some i"
    di as txt "{hline 78}"
    di as txt "Panel variable : " as res "`ivar'" as txt "   Time variable: " as res "`tvar'"
    di as txt "Units (N)      : " as res %-6.0f `N' as txt "   Periods (T): " as res `n'
    di as txt "Model          : " as res "`mdl'"
    di as txt "Lags (p_i)     : " as res "`lagl'"
    if (`pcap') di as txt "                 (p_max capped so that eq. 10/11 keeps 5 degrees of freedom)"
    di as txt "Moments of Z3  : " as res "`moml'"
    if (`B' > 0) {
        local btl "multivariate normal"
        if (`bst' == 2) local btl "resampled periods"
        di as txt "Bootstrap      : " as res "`nb' replications" as txt " (`btl' errors, Sec. 5.4)"
    }
    di as txt "{hline 78}"

    // ------------------------------------------------------------------
    // units
    // ------------------------------------------------------------------
    if ("`nounits'" == "") {
        di
        di as txt "{bf:Individual results}"
        di as txt "{hline 78}"
        di as txt %-14s "" "{c TLC}{hline 5} LSTAR {hline 5}" "  {c TLC} linear" ///
            "   {c TLC}{hline 8} linearity F {hline 8}"
        di as txt %-11s "Unit" %3s "p_i" %8s "t^a_i" "    " %6s "p-sim" "  " %7s "t_ADF" ///
            "    " %6s "F_Dy" "    " %6s "F_De" "    " %6s "F_AR"
        di as txt "{hline 78}"
        forvalues i = 1/`N' {
            local u : word `i' of `unames'
            local u = abbrev("`u'", 10)
            local ta = `U'[`i', 3]
            local ps = `U'[`i', 4]
            local td = `U'[`i', 6]
            _xps_star `ps'
            local s1 "`r(st)'"
            local sd ""
            if (`td' <= `MK'[`i', 3]) local sd "*"
            if (`td' <= `MK'[`i', 2]) local sd "**"
            if (`td' <= `MK'[`i', 1]) local sd "***"
            _xps_star `=`U'[`i', 8]'
            local f1 "`r(st)'"
            _xps_star `=`U'[`i', 10]'
            local f2 "`r(st)'"
            _xps_star `=`U'[`i', 12]'
            local f3 "`r(st)'"
            local psf : di %6.3f `ps'
            if (missing(`ps')) local psf ""
            di as txt %-11s "`u'" as res %3.0f `U'[`i', 1] %8.3f `ta' as txt " " %-3s "`s1'" ///
                as res %6s "`psf'" "  " %7.3f `td' as txt " " %-3s "`sd'" ///
                as res %6.2f `U'[`i', 7] as txt " " %-3s "`f1'" ///
                as res %6.2f `U'[`i', 9] as txt " " %-3s "`f2'" ///
                as res %6.2f `U'[`i', 11] as txt " " %-3s "`f3'"
        }
        di as txt "{hline 78}"
        if (`R' > 0) di as txt "t^a_i: t ratio of rho_i - 1 in eq. (10)/(11); p-sim from its simulated null"
        else di as txt "t^a_i: t ratio of rho_i - 1 in eq. (10)/(11)"
        if (`R' > 0) di as txt "   at the unit's own p_i (`R' random walks; Lemma 1: free of y_i0, sigma_i)."
        di as txt "t_ADF: linear ADF(p_i) t ratio; stars from MacKinnon (2010) critical values."
        di as txt "F_Dy: phi_i = 0 (linear dynamics); F_De: nonlinear trend terms = 0;"
        di as txt "F_AR: both (linear AR); standard F p-values (Sandberg Table 5, fn. 14)."
    }

    // ------------------------------------------------------------------
    // panel
    // ------------------------------------------------------------------
    di
    di as txt "{bf:Panel statistics} (left tail)"
    di as txt "{hline 78}"
    di as txt %-40s "Statistic" %10s "Value" %10s "p-value"
    di as txt "{hline 78}"
    _xps_prow "Z3 (eq. 17), N(0,1)" `Z3' `pZ3'
    _xps_prow "Z2 (eq. 16), asymptotic moments" `Z2' `pZ2'
    if (`hasb') _xps_prow "Z3, bootstrap (Sec. 5.4)" `Z3' `pb'
    if (`R' > 0) _xps_prow "Z3-adj, own (T_i, p_i) moments [added]" `Za' `pZa'
    _xps_prow "t-bar of t^a_i" `tba' .
    _xps_prow "t-bar of ADF t_i (IPS, unstandardised)" `tbd' .
    di as txt "{hline 78}"
    local xif : di %6.3f `xi3'
    local s2f : di %5.3f `s23'
    di as txt "Z3 = sqrt(N)(t-bar - xi)/sigma with xi = " as res strtrim("`xif'") ///
        as txt ", sigma^2 = " as res strtrim("`s2f'") as txt " (Table 6)."
    if (`hasb') {
        local q1 : di %6.3f `BQ'[1, 1]
        local q5 : di %6.3f `BQ'[1, 2]
        local q10 : di %6.3f `BQ'[1, 3]
        di as txt "Bootstrap critical values of Z3: 1% " as res strtrim("`q1'") ///
            as txt ", 5% " as res strtrim("`q5'") as txt ", 10% " as res strtrim("`q10'") as txt "."
    }
    di as txt "*** p<0.01, ** p<0.05, * p<0.10."
    di
    di as txt "{bf:Cross-section dependence} (residuals of the linear ADF(p_i) regressions)"
    di as txt "{hline 78}"
    di as txt %-40s "Statistic" %10s "Value" %10s "p-value"
    di as txt "{hline 78}"
    _xps_prow "CD (Pesaran 2004), N(0,1), two-sided" `cd' `pcd'
    _xps_prow "LM (Breusch-Pagan 1980), chi2(`dlm')" `lm' `plm'
    di as txt "{hline 78}"
    di as txt "Z2 and Z3 assume cross-section independence; under dependence use the"
    di as txt "bootstrap p-value, which keeps the cross-covariance of the errors."

    local concl ""
    // decision: bootstrap (keeps lag selection and cross-section dependence),
    // else Z3-adj (lag-adjusted moments), else the paper's Z3
    local pmain = `pZ3'
    local src "Z3"
    if (!missing(`pZa')) {
        local pmain = `pZa'
        local src "Z3-adj"
    }
    if (`hasb') {
        local pmain = `pb'
        local src "bootstrap Z3"
    }
    if (!missing(`pmain')) {
        local pmf : di %5.3f `pmain'
        if (`pmain' <= `lv') local concl "unit root rejected (`src' p = `pmf')"
        else local concl "unit root not rejected (`src' p = `pmf')"
        di
        di as txt "Conclusion at `level'%: " as res "`concl'"
        if (`pmain' <= `lv') di as txt "   some units are stationary LSTAR(T) processes (smooth structural change)"
        if (!`hasb' & `pcd' < 0.05) di as txt "   CD rejects independence: rerun with reps() for the bootstrap p-value"
    }

    // ------------------------------------------------------------------
    // results
    // ------------------------------------------------------------------
    matrix `U' = `U', `MK'[1..., 2]
    matrix colnames `U' = lags T_i t_a p_sim cv5_sim t_adf F_Dy p_Dy F_De p_De F_AR p_AR cv5_adf
    local rn ""
    foreach id of local ids {
        local rn "`rn' `id'"
    }
    matrix rownames `U' = `rn'
    if (`hasb') {
        matrix colnames `BQ' = q01 q05 q10
        matrix colnames `BT' = Z3_boot
    }

    if ("`graph'" != "" | "`plot'" != "") {
        local types "`plot'"
        if ("`types'" == "") local types "all"
        local gb ""
        if (`hasb') local gb "boot(`BT') bq(`BQ')"
        capture noisily _xtptcointplot_ps `types', unit(`U') y(`YY') `gb' z3(`Z3') ///
            tr(`tr') t0(`t0') delta(`delta') tf(`tf') units(`unames') depvar(`varlist') ///
            name(`name') export(`"`export'"')
    }

    capture matrix drop _xpcL_psU _xpcL_psY _xpcL_psB _xpcL_psQ
    matrix _xpcL_psU = `U'
    matrix _xpcL_psY = `YY'
    if (`hasb') {
        matrix _xpcL_psB = `BT'
        matrix _xpcL_psQ = `BQ'
    }
    global XPCL_method "plstar"
    global XPCL_units `"`unames'"'
    global XPCL_depvar "`varlist'"
    global XPCL_ivar "`ivar'"
    global XPCL_tvar "`tvar'"
    global XPCL_psinfo "`Z3' `tr' `t0' `delta' `tf'"

    return scalar N = `N'
    return scalar T = `n'
    return scalar maxlags = `pmax'
    return scalar Z3 = `Z3'
    return scalar p_Z3 = `pZ3'
    return scalar Z2 = `Z2'
    return scalar p_Z2 = `pZ2'
    return scalar p_boot = `pb'
    return scalar Z3_adj = `Za'
    return scalar p_Z3_adj = `pZa'
    return scalar reps = `nb'
    return scalar tbar = `tba'
    return scalar tbar_adf = `tbd'
    return scalar xi = `xi3'
    return scalar sigma2 = `s23'
    return scalar CD = `cd'
    return scalar p_CD = `pcd'
    return scalar LM = `lm'
    return scalar df_LM = `dlm'
    return scalar p_LM = `plm'
    return local method "plstar"
    local dlr "mu"
    if (`tr') local dlr "tau"
    return local model "`dlr'"
    return local conclusion "`concl'"
    return local unitnames `"`unames'"'
    return local ivar "`ivar'"
    return local tvar "`tvar'"
    return local depvar "`varlist'"
    return local cmd "xtptcoint urt"
    return matrix units = `U'
    if (`hasb') {
        return matrix cv = `BQ'
        return matrix boot = `BT'
    }
end

program define _xps_star, rclass
    args p
    local st ""
    if (!missing(`p')) {
        if (`p' <= 0.10) local st "*"
        if (`p' <= 0.05) local st "**"
        if (`p' <= 0.01) local st "***"
    }
    return local st "`st'"
end

program define _xps_prow
    args lab v p
    local vf : di %10.4f `v'
    if (missing(`v')) local vf ""
    local pf : di %10.4f `p'
    if (missing(`p')) local pf ""
    _xps_star `p'
    local st "`r(st)'"
    di as txt %-40s `"`lab'"' as res %10s "`vf'" %10s "`pf'" as txt " " %-3s "`st'"
end
