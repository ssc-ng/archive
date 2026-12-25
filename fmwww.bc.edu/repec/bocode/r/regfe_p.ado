*! regfe_p 2.2.0 24dec2026
*! Prediction adapter for the regfe family (linear index, probabilities, means).
program define regfe_p
    if c(stata_version) >= 19 version 19
    else version 16
    local cmd "`e(cmd)'"
    if !inlist(`"`cmd'"', `"regfe"', `"regfelogit"', `"regfeppml"', `"regfenbreg"', `"regfeiv"') error 301
    syntax newvarname [if] [in] [, XB PR MU NOOFFset]
    local nopt = 0
    if "`xb'" != "" local ++nopt
    if "`pr'" != "" local ++nopt
    if "`mu'" != "" local ++nopt
    if `nopt' > 1 {
        di as error "regfe_p: specify at most one of xb, pr, or mu"
        exit 198
    }
    if "`pr'" != "" & `"`cmd'"' != "regfelogit" {
        di as error "regfe_p: option pr is only available after regfelogit"
        exit 198
    }
    if "`mu'" != "" & !inlist(`"`cmd'"', `"regfeppml"', `"regfenbreg"') {
        di as error "regfe_p: option mu is only available after regfeppml or regfenbreg"
        exit 198
    }
    tempname coefficients
    matrix `coefficients' = e(b)
    quietly matrix score `typlist' `varlist' = `coefficients' `if' `in'
    if "`nooffset'" == "" {
        if "`e(exposure)'" != "" {
            confirm numeric variable `e(exposure)'
            quietly replace `varlist' = `varlist' + ln(`e(exposure)') `if' `in'
        }
        else if "`e(offset)'" != "" {
            confirm numeric variable `e(offset)'
            quietly replace `varlist' = `varlist' + `e(offset)' `if' `in'
        }
    }
    if "`pr'" != "" {
        quietly replace `varlist' = invlogit(`varlist') `if' `in'
    }
    else if "`mu'" != "" {
        quietly replace `varlist' = exp(`varlist') `if' `in'
    }
end
