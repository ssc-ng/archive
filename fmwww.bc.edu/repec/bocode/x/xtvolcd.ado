*! xtvolcd 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Cross-sectional dependence and panel ARCH diagnostics for panel GARCH residuals
program define xtvolcd, rclass
    version 15
    syntax [, Lags(integer 1) REPs(integer 0) SEED(string)]
    if "`e(cmd)'" != "xtvol" {
        di as err "xtvolcd requires estimates from xtvol or one of its wrappers"
        exit 301
    }
    if `lags' < 1 {
        di as err "lags() must be at least 1"
        exit 198
    }
    _xtvol_load
    tempvar z gi gt touse
    tempname R
    quietly predict double `z', stdresid
    quietly gen byte `touse' = e(sample) & `z' < .
    quietly egen long `gi' = group(`e(ivar)') if `touse'
    quietly egen long `gt' = group(`e(tvar)') if `touse'
    if "`seed'" != "" set seed `seed'
    mata: xv_cdtests("`z'", "`gi'", "`gt'", "`touse'", `lags', `reps', "`R'")

    di _n as txt "Diagnostics on standardized residuals z(it) = e(it)/sqrt(h(it))"
    di as txt "Model: " as res "`e(title)'" as txt "   N = " as res `xv_N' as txt ", T = " as res `xv_T'
    di _n as txt "A. Cross-sectional dependence" _col(42) "z(it)" _col(64) "z(it)^2 - 1"
    di as txt "{hline 34}{c TT}{hline 21}{c TT}{hline 21}"
    di as txt %33s "Test" " {c |}" %11s "Statistic" %9s "p-value" " {c |}" %11s "Statistic" %9s "p-value"
    di as txt "{hline 34}{c +}{hline 21}{c +}{hline 21}"
    forvalues r = 1/2 {
        local cd`r'   = `R'[`r', 1]
        local lm`r'   = `R'[`r', 2]
        local lms`r'  = `R'[`r', 3]
        local cdw`r'  = `R'[`r', 4]
        local abs`r'  = `R'[`r', 5]
        local np`r'   = `R'[`r', 6]
        local pcd`r'  = 2*normal(-abs(`cd`r''))
        local plm`r'  = chi2tail(`np`r'', `lm`r'')
        local plms`r' = 1 - normal(`lms`r'')
        local pcdw`r' = 2*normal(-abs(`cdw`r''))
    }
    di as txt %33s "CD (Pesaran 2015)" " {c |}" as res %11.3f `cd1' %9.4f `pcd1' ///
        as txt " {c |}" as res %11.3f `cd2' %9.4f `pcd2'
    di as txt %33s "CDw (Juodis and Reese 2022)" " {c |}" as res %11.3f `cdw1' %9.4f `pcdw1' ///
        as txt " {c |}" as res %11.3f `cdw2' %9.4f `pcdw2'
    di as txt %33s "LM (Breusch and Pagan 1980)" " {c |}" as res %11.2f `lm1' %9.4f `plm1' ///
        as txt " {c |}" as res %11.2f `lm2' %9.4f `plm2'
    di as txt %33s "Scaled LM (Pesaran 2004)" " {c |}" as res %11.3f `lms1' %9.4f `plms1' ///
        as txt " {c |}" as res %11.3f `lms2' %9.4f `plms2'
    di as txt %33s "Mean |rho(ij)|" " {c |}" as res %11.3f `abs1' %9s "" ///
        as txt " {c |}" as res %11.3f `abs2'
    di as txt "{hline 34}{c BT}{hline 21}{c BT}{hline 21}"
    di as txt "Columns: CD on z tests common shocks in returns; on z^2-1 tests common volatility shocks."

    di _n as txt "B. Remaining ARCH effects, lags = " as res `lags'
    di as txt "{hline 34}{c TT}{hline 31}"
    local pz  = 1 - normal(`xv_zbar')
    local pzc = 1 - normal(`xv_zbarca')
    di as txt %33s "Panel ARCH-LM Z-bar" " {c |}" as res %11.3f `xv_zbar' %9.4f `pz' ///
        as txt "  N(0,1)"
    if `reps' > 0 {
        di as txt %33s "  CSD-robust bootstrap p-value" " {c |}" as res %11s "" %9.4f `xv_zbarp' ///
            as txt "  (`reps' reps)"
    }
    di as txt %33s "CA-augmented Z-bar" " {c |}" as res %11.3f `xv_zbarca' %9.4f `pzc' ///
        as txt "  N(0,1)"
    di as txt %33s "Units rejecting at 5%" " {c |}" as res %11.0f `xv_lmrej' as txt " of " as res `xv_nlm'
    di as txt "{hline 34}{c BT}{hline 31}"
    di as txt "Z-bar = sqrt(N)[mean(LM_i) - q]/sqrt(2q). The bootstrap resamples whole cross-sections"
    di as txt "over time: this keeps cross-sectional dependence and removes serial (ARCH) dependence."
    di as txt "CA-augmented: each unit's test regression includes the cross-section mean of z^2 and its lags."

    return scalar N        = `xv_N'
    return scalar T        = `xv_T'
    return scalar cd_z     = `cd1'
    return scalar p_cd_z   = `pcd1'
    return scalar cd_z2    = `cd2'
    return scalar p_cd_z2  = `pcd2'
    return scalar cdw_z    = `cdw1'
    return scalar cdw_z2   = `cdw2'
    return scalar lm_z     = `lm1'
    return scalar lm_z2    = `lm2'
    return scalar lms_z    = `lms1'
    return scalar lms_z2   = `lms2'
    return scalar zbar     = `xv_zbar'
    return scalar p_zbar   = `pz'
    return scalar zbar_ca  = `xv_zbarca'
    return scalar p_zbar_ca = `pzc'
    if `reps' > 0 return scalar p_zbar_boot = `xv_zbarp'
    return matrix cd = `R'
end
