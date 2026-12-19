*! _xtpsvarcsd_factors 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_factors, rclass sortpreserve
    version 14.0
    syntax varlist(numeric ts) [if] [in] [, Lags(integer 1) KMAX(integer 5) TREND noCONStant]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = cond("`constant'" != "", 0, cond("`trend'" != "", 2, 1))
    tsrevar `varlist'
    mata: _xpsv_huang_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `det', "parzen", 5, 1, -5, `kmax', 1)
    tempname I K E
    matrix `I' = r(ic)
    matrix `K' = r(khat)
    matrix `E' = r(evshare)
    local N = r(N_g)
    local T = r(Teff)
    di
    di as txt "{bf:Common factors in the panel VAR errors (Huang 2008, steps 1-2)}"
    di as txt "Units = " as res `N' as txt ", residual periods = " as res `T' as txt ", VAR lags = " as res `lags'
    _xtpsvarcsd_tools ictab `I' `K'
    di as txt "Share of the residual variance explained by the first components:"
    local s 0
    forvalues j = 1/`=min(colsof(`E'), 8)' {
        local s = `s' + `E'[1, `j']
        di as txt "  `j': " as res %6.3f `E'[1, `j'] as txt "  cumulative " as res %6.3f `s'
    }
    _xtpsvarcsd_tools note Huang (2008) recommends the IC criteria: the PCp criteria choose too many factors in small panels.
    matrix colnames `I' = k PCp1 PCp2 PCp3 ICp1 ICp2 ICp3
    matrix colnames `K' = PCp1 PCp2 PCp3 ICp1 ICp2 ICp3
    return matrix ic = `I'
    return matrix khat = `K'
    return matrix evshare = `E'
end
