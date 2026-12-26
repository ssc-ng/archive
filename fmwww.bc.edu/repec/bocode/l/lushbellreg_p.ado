*! version 1.0.0  24dec2026
*! predict after lushbellreg
program lushbellreg_p
    version 17
    if "`e(cmd)'" != "lushbellreg" {
        error 301
    }
    syntax [anything] [if] [in] [, SCores *]
    if "`scores'" != "" {
        ml score `anything' `if' `in', `options'
        exit
    }

    syntax newvarname [if] [in] [, N PR(string) PZERO PZEQ THeta VARiance ///
        XB XBZ STDP noOFFset]
    local type "`n' `pzero' `pzeq' `theta' `variance' `xb' `xbz' `stdp'"
    if `"`pr'"' != "" {
        local type "`type' pr"
    }
    if `: word count `type'' > 1 {
        display as error "only one statistic may be specified"
        exit 198
    }
    local type = strtrim("`type'")
    if "`type'" == "" {
        display as text "(option {bf:n} assumed; predicted mean count)"
        local type "n"
    }
    local model "`e(model)'"
    if "`model'" == "bell" & inlist("`type'", "pzeq", "xbz") {
        display as error "option `type' requires inflate() or hurdle()"
        exit 198
    }

    marksample touse, novarlist

    if inlist("`type'", "xb", "stdp") {
        _predict `typlist' `varlist' if `touse', `type' eq(#1) `offset'
        exit
    }
    if "`type'" == "xbz" {
        _predict `typlist' `varlist' if `touse', xb eq(#2)
        exit
    }

    tempvar xb u zg mu p0 w res
    quietly _predict double `xb' if `touse', xb eq(#1) `offset'
    lushbellreg_w `u' `xb'
    quietly generate double `mu' = exp(`xb')
    quietly generate double `p0' = exp(1 - exp(exp(`u')))

    // w multiplies the Bell pmf for positive counts
    quietly generate double `w' = 1
    if "`model'" != "bell" {
        quietly _predict double `zg' if `touse', xb eq(#2)
    }
    if "`model'" == "zibell" {
        quietly replace `w' = invlogit(-`zg')
    }
    if "`model'" == "hbell" {
        quietly replace `w' = invlogit(`zg')/(1 - `p0')
    }

    if "`type'" == "n" {
        quietly generate double `res' = `w'*`mu'
        local lab "Predicted mean of `e(depvar)'"
    }
    if "`type'" == "variance" {
        quietly generate double `res' = `w'*(`mu'*(1 + exp(`u')) + `mu'^2) - (`w'*`mu')^2
        local lab "Predicted variance of `e(depvar)'"
    }
    if "`type'" == "theta" {
        quietly generate double `res' = exp(`u')
        local lab "Bell parameter theta"
    }
    if "`type'" == "pzero" {
        quietly generate double `res' = 1 - `w'*(1 - `p0')
        local lab "Pr(`e(depvar)'=0)"
    }
    if "`type'" == "pzeq" {
        quietly generate double `res' = invlogit(`zg')
        local lab "Probability from equation `e(zeroeq)'"
    }
    if "`type'" == "pr" {
        gettoken a rest : pr, parse(",")
        gettoken comma b : rest, parse(",")
        local a = strtrim("`a'")
        local b = strtrim("`b'")
        if "`comma'" == "" {
            local b "`a'"
        }
        capture confirm integer number `a'
        if _rc {
            display as error "pr() must contain nonnegative integers: pr(a) or pr(a,b)"
            exit 198
        }
        local upper = ("`b'" == ".")
        if !`upper' {
            capture confirm integer number `b'
            if _rc {
                display as error "pr() must contain nonnegative integers: pr(a) or pr(a,b)"
                exit 198
            }
        }
        local lo = `a'
        local hi = `a'
        if `upper' {
            // Pr(y>=a) = 1 - Pr(y<=a-1)
            local lo = 0
            local hi = `a' - 1
        }
        else {
            local hi = `b'
        }
        if `a' < 0 | (!`upper' & `hi' < `lo') {
            display as error "invalid range in pr()"
            exit 198
        }
        quietly generate double `res' = 0 if !missing(`u', `w')
        forvalues j = `lo'/`hi' {
            if `j' == 0 {
                quietly replace `res' = `res' + 1 - `w'*(1 - `p0')
            }
            else {
                lushbellreg_lnb, n(`j')
                quietly replace `res' = `res' + `w'*exp(`j'*`u' - exp(exp(`u')) + 1 + r(lnbell) - lngamma(`j' + 1))
            }
        }
        if `upper' {
            quietly replace `res' = 1 - `res'
        }
        local lab "Pr(`e(depvar)' in `pr')"
        if "`comma'" == "" {
            local lab "Pr(`e(depvar)'=`a')"
        }
    }

    generate `typlist' `varlist' = `res' if `touse'
    label variable `varlist' "`lab'"
end
