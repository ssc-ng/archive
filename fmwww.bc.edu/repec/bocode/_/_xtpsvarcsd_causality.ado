*! _xtpsvarcsd_causality 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_causality, rclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=2) [if] [in] [, Method(string) TREND Lags(integer 0) MAXLag(integer 4) ///
        LAGCrit(string) DMAX(integer 1) DVAR(varname numeric) FACtors(string) KMAX(integer 5) MLE UNITs]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    marksample novar, novarlist
    qui replace `touse' = `novar'
    local method = lower("`method'")
    if ("`method'" == "") local method panic
    local mm none panic panicca
    local me : list posof "`method'" in mm
    if (`me' == 0) {
        di as err "method() must be panic, panicca or none"
        exit 198
    }
    local --me
    if (`dmax' < 0 | `maxlag' < 1 | `lags' < 0) {
        di as err "dmax(), maxlag() and lags() must be nonnegative"
        exit 198
    }
    if ("`lagcrit'" == "") local lagcrit bic
    _xtpsvarcsd_tools lc `lagcrit'
    local lc = r(lc)
    if ("`factors'" == "") local factors ic2
    _xtpsvarcsd_tools kf `factors'
    local kf = r(kf)
    local det = cond("`trend'" != "", 2, 1)
    tempname D
    local dn
    if ("`dvar'" != "") {
        mata: _xpsv_umeans("`dvar'", "`iv'", "`touse'", "`D'", "")
        local dn `D'
    }
    tsrevar `varlist'
    mata: _xpsv_causal_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `me', `det', `kf', `kmax', `lags', `maxlag', `lc', `dmax', "`dn'", `="`mle'" != ""')
    tempname R U C I K
    matrix `R' = r(table)
    matrix `U' = r(units)
    matrix `C' = r(cd)
    local n_g = r(N_g)
    local T = r(T)
    local k = r(k)
    if (`me' == 1) {
        matrix `I' = r(ic)
        matrix `K' = r(khat)
    }
    _xtpsvarcsd_tools names `varlist'
    local eqs "`r(eqs)'"
    local mt : word `=`me' + 1' of "none (cross-sectional independence assumed)" "PANIC, principal components" "PANICCA, cross-section averages"
    local lt = cond(`lags' > 0, "`lags'", "`lagcrit', max `maxlag'")
    local dt = cond("`dvar'" != "", "`dvar'", "`dmax'")
    _xtpsvarcsd_tools head, title("Panel Granger non-causality under cross-sectional dependence") cite("Nazlioglu and Karul (2024)") ///
        sub("Factor removal: `mt'") ///
        left("Units=`n_g'" "Periods=`T'" "Deterministics=`=cond(`det' == 2, "constant and trend", "constant")'") ///
        right("Common factors=`k'" "Lags=`lt'" "Integration order=`dt'")
    local w 78
    di as txt "Null hypothesis" _col(38) "        P   p-value        Pm   p-value"
    di as txt "{hline `w'}"
    local n = rowsof(`R')
    forvalues r = 1/`n' {
        local c : word `=`R'[`r', 1]' of `eqs'
        local e : word `=`R'[`r', 2]' of `eqs'
        local p = `R'[`r', 4]
        local s = cond(`p' < .01, "***", cond(`p' < .05, "**", cond(`p' < .1, "*", "")))
        di as txt abbrev("`c'", 14) " does not cause " abbrev("`e'", 14) ///
            _col(38) as res %9.3f `R'[`r', 3] " " %8.4f `R'[`r', 4] as txt %-3s "`s'" as res %8.3f `R'[`r', 5] "  " %8.4f `R'[`r', 6]
        local rn `rn' `c':`e'
    }
    di as txt "{hline `w'}"
    _xtpsvarcsd_tools note P: Fisher statistic, chi-squared with 2N degrees of freedom. Pm: its standardised version, normal, for large N. Wald tests from a VAR(k+d) in levels, unit by unit.
    di as txt "* p<0.10, ** p<0.05, *** p<0.01"
    _xtpsvarcsd_tools cdtab `C', eqs(`eqs') title("Pesaran CD test on the first differences of the variables")
    if (`me' == 0) {
        local rej 0
        forvalues j = 1/`=rowsof(`C')' {
            if (`C'[`j', 2] < .05) local rej 1
        }
        if (`rej') di as txt "Independence is rejected: use {bf:method(panic)} or {bf:method(panicca)}."
    }
    if ("`units'" != "") {
        di
        di as txt "{bf:Unit results: Wald statistic W and p-value p of each null hypothesis}"
        local cn unit lags d
        forvalues r = 1/`n' {
            local cn `cn' W`r' p`r'
        }
        matrix colnames `U' = `cn'
        matlist `U', names(columns) format(%8.3f)
    }
    matrix colnames `R' = cause effect P pP Pm pPm units share05
    matrix rownames `R' = `rn'
    matrix colnames `C' = cd p rho absrho
    matrix rownames `C' = `eqs'
    return matrix table = `R'
    return matrix units = `U'
    return matrix cd = `C'
    if (`me' == 1) {
        return matrix ic = `I'
        return matrix khat = `K'
    }
    return scalar N_g = `n_g'
    return scalar T = `T'
    return scalar k_factors = `k'
    return local method "`method'"
end
