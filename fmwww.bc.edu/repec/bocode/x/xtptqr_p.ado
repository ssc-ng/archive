*! xtptqr_p 1.0.0  04dec2026
*! predict after xtptqr
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptqr_p, sortpreserve
    version 15.0
    if ("`e(cmd)'" != "xtptqr") error 301
    syntax newvarname [if] [in] [, XB INDex Residuals REGime SLope U Quantile(real -1) EQuation(string)]
    local nopt = ("`xb'" != "") + ("`index'" != "") + ("`residuals'" != "") + ///
        ("`regime'" != "") + ("`slope'" != "") + ("`u'" != "")
    if (`nopt' > 1) {
        di as err "specify only one of xb, index, residuals, regime, slope or u"
        exit 198
    }
    if (`nopt' == 0) {
        local xb "xb"
        di as txt "(option xb assumed; fitted conditional quantile)"
    }
    * equation
    local eqs "`e(eqnames)'"
    local qs "`e(quantiles)'"
    local j 1
    if ("`equation'" != "") {
        local j : list posof "`equation'" in eqs
        if (`j' == 0) {
            di as err "equation `equation' not found; equations are: `eqs'"
            exit 198
        }
    }
    else if (`quantile' != -1) {
        local j 0
        local i 0
        foreach q of local qs {
            local ++i
            if (abs(`q' - `quantile') < 1e-8) local j `i'
        }
        if (`j' == 0) {
            di as err "quantile `quantile' was not estimated; quantiles are: `qs'"
            exit 198
        }
    }
    local eq : word `j' of `eqs'
    local tau : word `j' of `qs'
    tempname K
    matrix `K' = e(K)
    local Kj = `K'[1, `j']
    local x "`e(threshold)'"
    local xn = subinstr("`x'", ".", "_", .)

    marksample touse, novarlist
    * index: beta0 x + sum beta_k (x - t_k)+ + z'gamma (+ _cons, CRE means, ahat)
    tempvar idx reg sl uu q
    qui gen double `idx' = _b[`eq':`xn'] * `x' if `touse'
    qui gen double `reg' = 1 if `touse'
    qui gen double `sl' = _b[`eq':`xn'] if `touse'
    forvalues k = 1/`Kj' {
        local tk = _b[`eq':kink`k']
        qui replace `idx' = `idx' + _b[`eq':dslope`k'] * max(`x' - `tk', 0) if `touse'
        qui replace `reg' = `reg' + (`x' > `tk') if `touse'
        qui replace `sl' = `sl' + _b[`eq':dslope`k'] * (`x' > `tk') if `touse'
    }
    local zl "`e(indepvars)'"
    foreach v of local zl {
        local vn = subinstr("`v'", ".", "_", .)
        qui replace `idx' = `idx' + _b[`eq':`vn'] * `v' if `touse'
    }
    if ("`e(fe)'" != "dummies") qui replace `idx' = `idx' + _b[`eq':_cons] if `touse'
    local ivar "`e(ivar)'"
    if ("`e(fe)'" == "cre") {
        foreach v in `x' `e(indepvars)' {
            local vn = subinstr("`v'", ".", "_", .)
            tempvar mv
            qui bysort `ivar': egen double `mv' = mean(cond(e(sample), `v', .))
            qui replace `idx' = `idx' + _b[`eq':m_`vn'] * `mv' if `touse'
        }
    }
    * unit effect
    qui gen double `uu' = 0 if `touse'
    if ("`e(fe)'" == "canay" | "`e(fe)'" == "canaymod") {
        tempname AH
        matrix `AH' = e(ahat)
        tempvar av
        qui gen double `av' = .
        forvalues r = 1/`=rowsof(`AH')' {
            qui replace `av' = `AH'[`r', 2] if `ivar' == `AH'[`r', 1]
        }
        if ("`e(fe)'" == "canay") qui replace `uu' = `av' if `touse'
        else qui replace `idx' = `idx' + _b[`eq':ahat] * `av' if `touse'
    }
    if ("`e(fe)'" == "dummies") {
        * alpha_i(tau): within-unit tau-quantile of y - index (the dummy
        * coefficients of the quantile regression, Koenker 2004)
        tempvar r0 rr
        qui gen double `r0' = `e(depvar)' - `idx' if e(sample)
        qui bysort `ivar': egen double `rr' = pctile(`r0'), p(`=100*`tau'')
        qui replace `uu' = `rr' if `touse'
    }
    if ("`xb'" != "") {
        qui gen double `varlist' = `idx' + `uu' if `touse'
        label variable `varlist' "Fitted `tau' quantile"
    }
    else if ("`index'" != "") {
        qui gen double `varlist' = `idx' if `touse'
        label variable `varlist' "Kink index at tau = `tau' (no unit effect)"
    }
    else if ("`residuals'" != "") {
        qui gen double `varlist' = `e(depvar)' - `idx' - `uu' if `touse'
        label variable `varlist' "Residual at tau = `tau'"
    }
    else if ("`regime'" != "") {
        qui gen double `varlist' = `reg' if `touse'
        label variable `varlist' "Regime of `x' at tau = `tau'"
    }
    else if ("`slope'" != "") {
        qui gen double `varlist' = `sl' if `touse'
        label variable `varlist' "Slope dQ/d`x' at tau = `tau'"
    }
    else {
        qui gen double `varlist' = `uu' if `touse'
        label variable `varlist' "Unit effect at tau = `tau'"
    }
end
