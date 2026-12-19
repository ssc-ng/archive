*! mardl_p 1.0.1  17dec2026
*! predict after mardl
*! Author: Merwan Roudane  merwanroudane920@gmail.com  github.com/merwanroudane
program define mardl_p
    version 17.0
    if ("`e(cmd)'" != "mardl") error 301
    syntax newvarname [if] [in] [, XB DY Residuals EC WEIghts ]
    local opt `xb' `dy' `residuals' `ec' `weights'
    if (`: word count `opt'' > 1) {
        di as err "only one statistic may be specified"
        exit 198
    }
    if ("`opt'" == "") {
        local opt xb
        di as txt "(option {bf:xb} assumed; fitted conditional mode of `e(depvar)')"
    }
    marksample touse, novarlist
    local y "`e(depvar)'"
    tempname b h
    tempvar f g
    matrix `b' = e(b_lev)
    qui matrix score double `f' = `b' if `touse'
    if ("`opt'" == "xb") {
        gen `typlist' `varlist' = `f' if `touse'
        label variable `varlist' "Modal fit of `y'"
    }
    if ("`opt'" == "dy") {
        gen `typlist' `varlist' = `f' - L.`y' if `touse'
        label variable `varlist' "Modal fit of D.`y'"
    }
    if ("`opt'" == "residuals") {
        gen `typlist' `varlist' = `y' - `f' if `touse'
        label variable `varlist' "Modal residuals"
    }
    if ("`opt'" == "ec") {
        matrix `b' = e(beta)
        qui matrix score double `g' = `b' if `touse'
        gen `typlist' `varlist' = `y' - `g' if `touse'
        label variable `varlist' "Deviation from long run: `y' - x'beta"
    }
    if ("`opt'" == "weights") {
        scalar `h' = e(h)
        gen `typlist' `varlist' = exp(-0.5*((`y' - `f')/`h')^2) if `touse'
        label variable `varlist' "Modal EM weight relative to its maximum"
    }
end
