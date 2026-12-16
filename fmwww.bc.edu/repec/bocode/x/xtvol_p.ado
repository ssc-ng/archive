*! xtvol_p 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
program define xtvol_p
    version 15
    if "`e(cmd)'" != "xtvol" {
        di as err "last estimates not found"
        exit 301
    }
    syntax newvarname [if] [in] [, Variance SD Residuals STDresid XB ALL]
    local nopt : word count `variance' `sd' `residuals' `stdresid' `xb'
    if `nopt' > 1 {
        di as err "only one statistic may be specified"
        exit 198
    }
    local type variance
    local lab "Conditional variance"
    if "`sd'" != "" {
        local type sd
        local lab "Conditional standard deviation"
    }
    if "`residuals'" != "" {
        local type residuals
        local lab "Residuals"
    }
    if "`stdresid'" != "" {
        local type stdresid
        local lab "Standardized residuals"
    }
    if "`xb'" != "" {
        local type xb
        local lab "Fitted conditional mean"
    }
    marksample touse, novarlist
    if "`all'" == "" quietly replace `touse' = 0 if !e(sample)
    tempname b Bi
    matrix `b' = e(b)
    if "`e(mg)'" == "1" matrix `Bi' = e(B_i)
    local cth ""
    if e(cthreshold) < . local cth "cthreshold(`=e(cthreshold)')"
    quietly xtvol `e(xvvars)' if `touse', `e(xvopts)' `cth' ///
        predict(`varlist' `type') predb(`b') predbi(`Bi')
    label variable `varlist' "`lab'"
end
