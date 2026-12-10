*! xtpstr_p 1.1.0  02dec2026
*! predict after xtpstr
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtpstr_p, sortpreserve
    version 14.0
    syntax newvarname [if] [in] [, XB XBU G Residuals U COef(varname numeric ts) ///
        TRANSition(integer 1)]
    local nopt : word count `xb' `xbu' `g' `residuals' `u' `coef'
    if (`nopt' > 1) {
        di as err "only one statistic may be specified"
        exit 198
    }
    local r = e(r)
    if (`r' == .) local r 1
    if (`transition' < 1 | `transition' > `r') {
        di as err "transition() must be between 1 and `r'"
        exit 198
    }
    marksample touse, novarlist
    tempvar xb0 mu
    * transition functions g_1, ..., g_r
    forvalues j = 1/`r' {
        tempvar g`j'
        _xtpstr_gexp `j'
        qui gen double `g`j'' = `r(exp)' if `touse'
        local q`j' "`r(q)'"
    }
    if ("`g'" != "") {
        gen double `varlist' = `g`transition'' if `touse'
        local lab "Transition function g(`q`transition'')"
        if (`r' > 1) local lab "Transition function g`transition'(`q`transition'')"
        label variable `varlist' "`lab'"
        exit
    }
    if ("`coef'" != "") {
        capture local chk = _b[Nonlinear:`coef']
        if (_rc) {
            di as err "`coef' is not a regime-dependent regressor"
            exit 111
        }
        local b0 = 0
        capture local b0 = _b[Linear:`coef']
        tempvar ef
        qui gen double `ef' = `b0' if `touse'
        forvalues j = 1/`r' {
            local sfx ""
            if (`j' > 1) local sfx "`j'"
            qui replace `ef' = `ef' + _b[Nonlinear`sfx':`coef'] * `g`j'' if `touse'
        }
        gen double `varlist' = `ef' if `touse'
        label variable `varlist' "Effective coefficient on `coef'"
        exit
    }
    * linear index without the fixed effects
    local zvars "`e(zvars)'"
    if ("`zvars'" == "") local zvars "`e(regime)'"
    qui gen double `xb0' = 0 if `touse'
    foreach v in `e(indepvars)' {
        qui replace `xb0' = `xb0' + _b[Linear:`v'] * (`v') if `touse'
    }
    forvalues j = 1/`r' {
        local sfx ""
        if (`j' > 1) local sfx "`j'"
        foreach v of local zvars {
            if ("`v'" == "_cons") {
                qui replace `xb0' = `xb0' + _b[Nonlinear`sfx':_cons] * `g`j'' if `touse'
            }
            else {
                qui replace `xb0' = `xb0' + _b[Nonlinear`sfx':`v'] * (`v') * `g`j'' if `touse'
            }
        }
    }
    if ("`e(timefe)'" != "") {
        local tv "`e(tvar)'"
        foreach d in `e(timeeffects)' {
            local lev = substr("`d'", length("`tv'") + 2, .)
            local lev : subinstr local lev "m" "-"
            qui replace `xb0' = `xb0' + _b[Linear:`d'] * (`tv' == `lev') if `touse'
        }
    }
    if ("`xbu'" != "") {
        gen double `varlist' = `xb0' if `touse'
        label variable `varlist' "Linear prediction excluding the fixed effects"
        exit
    }
    * fixed effects estimated on the estimation sample
    tempvar rr
    qui gen double `rr' = (`e(depvar)') - `xb0' if e(sample)
    qui bysort `e(ivar)': egen double `mu' = mean(`rr')
    if ("`residuals'" != "" | "`u'" != "") {
        gen double `varlist' = (`e(depvar)') - `xb0' - `mu' if `touse'
        label variable `varlist' "PSTR residuals"
        exit
    }
    gen double `varlist' = `xb0' + `mu' if `touse'
    label variable `varlist' "PSTR fitted values (with fixed effects)"
end
