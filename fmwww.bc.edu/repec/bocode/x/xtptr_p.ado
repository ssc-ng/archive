*! xtptr_p 1.0.0  04dec2026
*! predict after xtptr
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptr_p, sortpreserve
    version 14.0
    if ("`e(cmd)'" != "xtptr") {
        di as err "last estimates not found; run xtptr first"
        exit 301
    }
    syntax newvarname [if] [in] [, XB UE E U REGime]
    local nopt : word count `xb' `ue' `e' `u' `regime'
    if (`nopt' > 1) {
        di as err "only one statistic may be specified"
        exit 198
    }
    if (`nopt' == 0) {
        local xb "xb"
        di as txt "(option xb assumed; fitted values without the fixed effects)"
    }
    marksample touse, novarlist
    tempname b
    matrix `b' = e(b)
    local ivar "`e(ivar)'"

    if ("`regime'" != "") {
        if ("`e(model)'" == "kink") {
            qui gen byte `varlist' = 1 + (`e(kinkvar)' > _b[Threshold:gamma]) if `touse' & `e(kinkvar)' < .
            label variable `varlist' "kink side (1 below, 2 above gamma)"
            exit
        }
        local m = e(nth)
        tempname T
        qui gen byte `varlist' = 1 if `touse' & `e(qx)' < .
        if (`m' > 0) {
            matrix `T' = e(thresholds)
            forvalues j = 1/`m' {
                qui replace `varlist' = `j' + 1 if `touse' & `e(qx)' >= `T'[`j', 1] & `e(qx)' < .
            }
        }
        label variable `varlist' "regime of `e(qx)'"
        exit
    }

    * linear index without the fixed effects
    tempvar xbv
    qui gen double `xbv' = 0 if `touse'
    foreach v in `e(indepvars)' {
        qui replace `xbv' = `xbv' + _b[Common:`v'] * `v' if `touse'
    }
    if ("`e(model)'" == "kink") {
        local k "`e(kinkvar)'"
        local g = _b[Threshold:gamma]
        local bm = _b[Kink:`k'_minus]
        local bp = _b[Kink:`k'_plus]
        qui replace `xbv' = `xbv' + `bm' * min(`k' - `g', 0) + `bp' * max(`k' - `g', 0) if `touse'
    }
    else {
        local m = e(nth)
        tempvar reg
        qui gen byte `reg' = 1 if `touse'
        if (`m' > 0) {
            tempname T
            matrix `T' = e(thresholds)
            forvalues j = 1/`m' {
                qui replace `reg' = `j' + 1 if `touse' & `e(qx)' >= `T'[`j', 1]
            }
        }
        forvalues r = 1/`=`m' + 1' {
            foreach v in `e(rx)' {
                qui replace `xbv' = `xbv' + _b[Regime`r':`v'] * `v' if `touse' & `reg' == `r'
            }
        }
    }
    if ("`xb'" != "") {
        qui gen double `varlist' = `xbv' if `touse'
        label variable `varlist' "linear prediction without fixed effects"
        exit
    }
    tempvar ue0
    qui gen double `ue0' = `e(depvar)' - `xbv' if `touse'
    if ("`ue'" != "") {
        qui gen double `varlist' = `ue0'
        label variable `varlist' "u_i + e_it"
        exit
    }
    if ("`e(absorb)'" != "") {
        di as err "options e and u are not available after absorb(); use ue"
        exit 198
    }
    * fixed effect: unit mean of u_i + e_it over the estimation sample
    tempvar ui
    qui bysort `ivar': egen double `ui' = mean(cond(e(sample), `ue0', .))
    if ("`u'" != "") {
        qui gen double `varlist' = `ui' if `touse'
        label variable `varlist' "fixed effect u_i"
        exit
    }
    qui gen double `varlist' = `ue0' - `ui' if `touse'
    label variable `varlist' "idiosyncratic residual e_it"
end
