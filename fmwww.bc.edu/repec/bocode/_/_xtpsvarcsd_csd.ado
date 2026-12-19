*! _xtpsvarcsd_csd 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_csd, rclass sortpreserve
    version 14.0
    syntax varlist(numeric ts) [if] [in] [, Lags(integer 1) TREND noCONStant KMAX(integer 5) noFACtors]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = cond("`constant'" != "", 0, cond("`trend'" != "", 2, 1))
    if (`lags' < 0) {
        di as err "lags() must be nonnegative"
        exit 198
    }
    tsrevar `varlist'
    mata: _xpsv_csd_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `det', `kmax')
    tempname C I K
    matrix `C' = r(cd)
    local N = r(N_g)
    local T = r(T)
    capture matrix `I' = r(ic)
    local hasic = _rc == 0
    if (`hasic') matrix `K' = r(khat)
    _xtpsvarcsd_tools names `varlist'
    local eqs "`r(eqs)'"
    di
    di as txt "{bf:Cross-sectional dependence in the variables and in the VAR residuals}"
    di as txt "Units = " as res `N' as txt ", periods = " as res `T' as txt ", VAR residuals from " as res "`lags'" as txt " lag(s) per unit"
    di as txt "{hline 78}"
    di as txt _col(19) "Variable" _col(43) "VAR residuals"
    di as txt "Variable" _col(15) "     CD   p-value  |corr|" _col(41) "     CD   p-value   LMadj   p-value"
    di as txt "{hline 78}"
    local i 0
    foreach e of local eqs {
        local ++i
        di as txt abbrev("`e'", 13) _col(15) as res %7.2f `C'[`i', 1] "  " %7.4f `C'[`i', 2] "  " %6.3f `C'[`i', 4] ///
            _col(41) %7.2f `C'[`i', 5] "  " %7.4f `C'[`i', 6] "  " %7.2f `C'[`i', 9] "  " %7.4f `C'[`i', 10]
    }
    di as txt "{hline 78}"
    _xtpsvarcsd_tools note H0: cross-sectional independence. CD: Pesaran. LMadj: Pesaran, Ullah and Yamagata (2008), which keeps power when positive and negative correlations offset each other.
    if (`hasic' & "`factors'" == "") _xtpsvarcsd_tools ictab `I' `K'
    matrix rownames `C' = `eqs'
    matrix colnames `C' = cd_x p_x rho_x absrho_x cd_u p_u rho_u absrho_u lmadj_u plm_u
    return matrix cd = `C'
    if (`hasic') {
        matrix colnames `I' = k PCp1 PCp2 PCp3 ICp1 ICp2 ICp3
        matrix colnames `K' = PCp1 PCp2 PCp3 ICp1 ICp2 ICp3
        return matrix ic = `I'
        return matrix khat = `K'
    }
    return scalar N_g = `N'
    return scalar T = `T'
end
