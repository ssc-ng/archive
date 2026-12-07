*! xtptqr_estat 1.0.0  04dec2026
*! estat after xtptqr: ic | kinks | slopes | summarize
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptqr_estat, rclass
    version 15.0
    if ("`e(cmd)'" != "xtptqr") error 301
    gettoken sub rest : 0, parse(" ,")
    local sub = lower("`sub'")
    if ("`sub'" == "ic") _xtptqr_estat_ic `rest'
    else if (substr("`sub'", 1, 4) == "kink") _xtptqr_estat_kinks `rest'
    else if (substr("`sub'", 1, 4) == "slop") _xtptqr_estat_slopes `rest'
    else if (substr("`sub'", 1, 2) == "su") estat_summ `rest'
    else {
        di as err "estat `sub' not allowed after xtptqr; use ic, kinks or slopes"
        exit 321
    }
    return add
end

* number-of-kinks criterion table, one block per quantile
program define _xtptqr_estat_ic, rclass
    syntax
    local nq = e(n_q)
    tempname st m
    matrix `st' = e(stats)
    di
    di as txt "Selection of the number of kinks"
    di as txt "SIC(k) = ln(S_n(k)/n) + (2 + p + 2k) ln(n) C_n / (2n)" ///
        "   (Zhong, Wan and Zhang 2022, eq. 9)"
    di as txt "C_n rule: " as res "`e(cnrule)'" as txt " (= " as res %6.3f e(cn) as txt ")" ///
        as txt "   kinks(): " as res "`e(kspec)'"
    forvalues j = 1/`nq' {
        local eq : word `j' of `e(eqnames)'
        local q : word `j' of `e(quantiles)'
        matrix `m' = e(ic_`eq')
        local kh = `st'[`j', 2]
        di
        di as txt "{hline 10}{c TT}{hline 44}"
        di as txt %9s "tau = `q'" " {c |}" _col(15) "S_n(k)/n" _col(31) "SIC(k)" _col(43) "Converged"
        di as txt "{hline 10}{c +}{hline 44}"
        forvalues r = 1/`=rowsof(`m')' {
            local k = `m'[`r', 1]
            local mk = cond(`k' == `kh', "  <- selected", "")
            di as txt %9s "k = `k'" " {c |}" as res _col(13) %10.5f `m'[`r', 2] ///
                _col(27) %10.5f `m'[`r', 3] _col(46) as txt cond(`m'[`r', 4] == 1, "yes", "no") ///
                as res "`mk'"
        }
        di as txt "{hline 10}{c BT}{hline 44}"
        return matrix ic_`eq' = `m', copy
    }
    if ("`e(kspec)'" != "auto") di as txt "Number of kinks was fixed by kinks(`e(kspec)'); the table is informative only."
    return matrix stats = `st', copy
end

* kink locations with the stored intervals, across quantiles
program define _xtptqr_estat_kinks, rclass
    syntax [, Level(cilevel)]
    local nq = e(n_q)
    tempname st kc out
    matrix `st' = e(stats)
    local z = invnormal(1 - (1 - `level'/100)/2)
    local cl "Wald"
    if ("`e(ci)'" == "srs") local cl "smoothed rank-score inversion"
    if ("`e(ci)'" == "boot") local cl "percentile bootstrap"
    di
    di as txt "Kink locations of `e(threshold)'" _col(50) "intervals: " as res "`cl'"
    di as txt "{hline 10}{c TT}{hline 59}"
    di as txt %9s "Quantile" " {c |}" _col(13) "Kink" _col(22) "Estimate" _col(34) "Std. err." ///
        _col(47) "Lower" _col(59) "Upper"
    di as txt "{hline 10}{c +}{hline 59}"
    local nr 0
    forvalues j = 1/`nq' {
        local nr = `nr' + max(`st'[`j', 2], 0)
    }
    matrix `out' = J(max(`nr', 1), 6, .)
    local r 0
    forvalues j = 1/`nq' {
        local eq : word `j' of `e(eqnames)'
        local q : word `j' of `e(quantiles)'
        local K = `st'[`j', 2]
        if (`K' == 0) {
            di as txt %9s "`q'" " {c |}" _col(13) as res "none (K = 0)"
            continue
        }
        matrix `kc' = e(kci_`eq')
        forvalues k = 1/`K' {
            local ++r
            local t = _b[`eq':kink`k']
            local s = _se[`eq':kink`k']
            local lo = `kc'[`k', 1]
            local hi = `kc'[`k', 2]
            if ("`e(ci)'" == "wald" & `level' != e(level)) {
                local lo = `t' - `z'*`s'
                local hi = `t' + `z'*`s'
            }
            di as txt %9s cond(`k' == 1, "`q'", "") " {c |}" as res _col(13) "t`k'" ///
                _col(19) %10.0g `t' _col(32) %10.0g `s' _col(44) %10.0g `lo' _col(56) %10.0g `hi'
            matrix `out'[`r', 1] = `q'
            matrix `out'[`r', 2] = `k'
            matrix `out'[`r', 3] = `t'
            matrix `out'[`r', 4] = `s'
            matrix `out'[`r', 5] = `lo'
            matrix `out'[`r', 6] = `hi'
        }
    }
    di as txt "{hline 10}{c BT}{hline 59}"
    if ("`e(ci)'" != "wald" & `level' != e(level)) ///
        di as txt "(intervals were computed at level(" e(level) ") during estimation)"
    matrix colnames `out' = tau k kink se lower upper
    return matrix kinks = `out'
end

* regime slopes beta_0 + ... + beta_k with standard errors
program define _xtptqr_estat_slopes, rclass
    syntax [, Level(cilevel)]
    local nq = e(n_q)
    local z = invnormal(1 - (1 - `level'/100)/2)
    tempname st sl out
    matrix `st' = e(stats)
    local nr 0
    forvalues j = 1/`nq' {
        local nr = `nr' + `st'[`j', 2] + 1
    }
    matrix `out' = J(`nr', 6, .)
    di
    di as txt "Regime slopes dQ_tau(y | x)/dx of `e(threshold)'"
    di as txt "{hline 10}{c TT}{hline 66}"
    di as txt %9s "Quantile" " {c |}" _col(13) "Regime" _col(31) "Slope" _col(41) "Std. err." ///
        _col(54) "z" _col(60) "[`level'% conf. interval]"
    di as txt "{hline 10}{c +}{hline 66}"
    local r 0
    forvalues j = 1/`nq' {
        local eq : word `j' of `e(eqnames)'
        local q : word `j' of `e(quantiles)'
        local K = `st'[`j', 2]
        matrix `sl' = e(slopes_`eq')
        forvalues k = 0/`K' {
            local ++r
            if (`K' == 0) local rl "all x"
            else if (`k' == 0) local rl "x < t1"
            else if (`k' == `K') local rl "x >= t`K'"
            else local rl "t`k' <= x < t`=`k'+1'"
            local s = `sl'[`k'+1, 1]
            local se = `sl'[`k'+1, 2]
            di as txt %9s cond(`k' == 0, "`q'", "") " {c |}" _col(13) "`rl'" as res ///
                _col(27) %9.0g `s' _col(39) %9.0g `se' _col(50) %6.2f `s'/`se' ///
                _col(59) %9.0g `s' - `z'*`se' _col(70) %9.0g `s' + `z'*`se'
            matrix `out'[`r', 1] = `q'
            matrix `out'[`r', 2] = `k'
            matrix `out'[`r', 3] = `s'
            matrix `out'[`r', 4] = `se'
            matrix `out'[`r', 5] = `s' - `z'*`se'
            matrix `out'[`r', 6] = `s' + `z'*`se'
        }
        if (`j' < `nq') di as txt "{hline 10}{c +}{hline 66}"
    }
    di as txt "{hline 10}{c BT}{hline 66}"
    matrix colnames `out' = tau regime slope se lower upper
    return matrix slopes = `out'
end
