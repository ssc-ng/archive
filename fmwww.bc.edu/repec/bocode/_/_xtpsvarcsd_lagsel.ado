*! _xtpsvarcsd_lagsel 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_lagsel, rclass sortpreserve
    version 14.0
    syntax varlist(numeric ts) [if] [in] [, MAXLag(integer 4) TREND noCONStant UNITs]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = cond("`constant'" != "", 0, cond("`trend'" != "", 2, 1))
    tsrevar `varlist'
    mata: _xpsv_lags_all("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `maxlag', `det')
    tempname L S
    matrix `L' = r(lags)
    local N = rowsof(`L')
    di
    di as txt "{bf:Lag order of the unit-specific VARs}"
    di as txt "Units = " as res `N' as txt ", maximum lag = " as res `maxlag'
    di as txt "{hline 78}"
    di as txt "Number of units choosing" _col(29) "    AIC     BIC      HQ    GTOS"
    di as txt "{hline 78}"
    matrix `S' = J(`maxlag', 4, 0)
    forvalues p = 1/`maxlag' {
        di as txt "  p = `p'" _col(29) _continue
        forvalues c = 1/4 {
            forvalues i = 1/`N' {
                if (`L'[`i', `c' + 2] == `p') matrix `S'[`p', `c'] = `S'[`p', `c'] + 1
            }
            di as res %7.0f `S'[`p', `c'] " " _continue
        }
        di
    }
    di as txt "{hline 78}"
    forvalues c = 1/4 {
        local best 1
        forvalues p = 2/`maxlag' {
            if (`S'[`p', `c'] > `S'[`best', `c']) local best `p'
        }
        local m : word `c' of aic bic hq gtos
        local mode `mode' `best'
        return scalar `m' = `best'
    }
    di as txt "Most frequent choice" _col(29) _continue
    foreach b of local mode {
        di as res %7.0f `b' " " _continue
    }
    di
    di as txt "{hline 78}"
    di as txt "GTOS: general-to-specific likelihood-ratio tests at the 10% level."
    matrix colnames `L' = unit T AIC BIC HQ GTOS
    if ("`units'" != "") matlist `L', names(columns) format(%8.0f)
    matrix colnames `S' = AIC BIC HQ GTOS
    return matrix units = `L'
    return matrix counts = `S'
end
