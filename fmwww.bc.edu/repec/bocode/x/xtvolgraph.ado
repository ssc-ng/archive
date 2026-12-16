*! xtvolgraph 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Graphs after panel volatility models
program define xtvolgraph
    version 15
    syntax [anything(name=gtype)] [, UNITs(numlist integer) RANGE(real 4) NGRID(integer 101) ///
        Lags(integer 20) PARam(string) HORizon(integer 50) VAR(varname numeric)                ///
        RETurn(varname numeric) Level(cilevel) NAME(passthru) SAVing(passthru) * ]
    local gtype = lower(trim("`gtype'"))
    if "`gtype'" == "" local gtype volatility
    local types volatility nic qq hist acf acf2 coef decay var
    local ok : list posof "`gtype'" in types
    if !`ok' {
        di as err "graph type must be one of: `types'"
        exit 198
    }
    if "`gtype'" != "var" & "`e(cmd)'" != "xtvol" {
        di as err "xtvolgraph `gtype' requires estimates from xtvol or one of its wrappers"
        exit 301
    }
    _xtvol_load
    if "`gtype'" == "var" {
        _xt, trequired
        local ivar `r(ivar)'
        local tvar `r(tvar)'
    }
    else {
        local ivar `e(ivar)'
        local tvar `e(tvar)'
    }
    local ucond "1"
    if "`units'" != "" {
        local ucond "0"
        foreach u of local units {
            local ucond "`ucond' | `ivar' == `u'"
        }
    }
    local zc = invnormal(1 - (100 - `level')/200)
    local cth ""
    if "`gtype'" != "var" {
        if e(cthreshold) < . local cth "cthreshold(`=e(cthreshold)')"
    }

    /* ------------------------------------------------ conditional s.d. */
    if "`gtype'" == "volatility" {
        tempvar sd
        quietly predict double `sd', sd
        label variable `sd' "Conditional s.d."
        xtline `sd' if e(sample) & (`ucond'), ytitle("Conditional standard deviation") ///
            `name' `saving' `options'
        exit
    }

    /* ------------------------------------------- news impact curve */
    if "`gtype'" == "nic" {
        if "`e(mg)'" == "1" {
            di as err "the news impact curve is drawn for pooled estimates; refit without mg"
            exit 198
        }
        tempname b V R
        tempvar s
        matrix `b' = e(b)
        matrix `V' = e(V)
        quietly gen byte `s' = e(sample)
        quietly xtvol `e(xvvars)' if `s', `e(xvopts)' `cth' nicb(`b') nicv(`V') nicr(`R') ///
            nicgrid(`ngrid') nicrange(`range')
        local mt "`e(title)'"
        preserve
        quietly {
            clear
            svmat double `R', names(col)
            gen double lb = h - `zc'*se
            gen double ub = h + `zc'*se
        }
        twoway (rarea lb ub zshock, color(gs13)) (line h zshock, lcolor(navy) lwidth(medthick)), ///
            xtitle("Lagged shock e(t-1), in units of the average conditional s.d.")            ///
            ytitle("Conditional variance h(t)")                                                 ///
            legend(order(2 "News impact curve" 1 "`level'% confidence band") rows(1))           ///
            title("News impact curve") subtitle("`mt'") `name' `saving' `options'
        restore
        exit
    }

    /* ------------------------------------------- residual distribution */
    if inlist("`gtype'", "qq", "hist") {
        tempvar z
        quietly predict double `z', stdresid
        label variable `z' "Standardized residual"
        if "`gtype'" == "hist" {
            histogram `z' if e(sample) & (`ucond'), normal `name' `saving' `options'
            exit
        }
        local tdist = ("`e(dist)'" == "Student t" & "`e(mg)'" != "1")
        if `tdist' local df = _b[Dist:df]
        preserve
        quietly {
            keep if e(sample) & `z' < . & (`ucond')
            sort `z'
            gen double p__ = (_n - 0.5)/_N
            if `tdist' gen double q__ = invt(`df', p__)*sqrt((`df' - 2)/`df')
            else gen double q__ = invnormal(p__)
        }
        local xt = cond(`tdist', "Standardized Student t quantiles", "Normal quantiles")
        twoway (scatter `z' q__, msize(vsmall) mcolor(navy%50)) (line q__ q__, lcolor(maroon)), ///
            xtitle("`xt'") ytitle("Standardized residuals") legend(off) title("Q-Q plot")      ///
            `name' `saving' `options'
        restore
        exit
    }

    /* ------------------------------------------------- pooled ACF */
    if inlist("`gtype'", "acf", "acf2") {
        tempvar z gi gt touse
        tempname R
        quietly predict double `z', stdresid
        quietly gen byte `touse' = e(sample) & `z' < . & (`ucond')
        quietly egen long `gi' = group(`ivar') if `touse'
        quietly egen long `gt' = group(`tvar') if `touse'
        local pw = cond("`gtype'" == "acf2", 2, 1)
        mata: xv_acf("`z'", "`gi'", "`gt'", "`touse'", `lags', `pw', "`R'")
        local yt = cond(`pw' == 2, "Average ACF of z^2", "Average ACF of z")
        preserve
        quietly {
            clear
            svmat double `R', names(col)
            gen double nb = -band
        }
        twoway (bar acf lag, barwidth(.6) color(navy)) (line band lag, lpattern(dash) lcolor(maroon)) ///
            (line nb lag, lpattern(dash) lcolor(maroon)), yline(0) xtitle("Lag") ytitle("`yt'")      ///
            legend(off) title("`yt'") note("Unit autocorrelations averaged over panels; bands 1.96/sqrt(NT).") ///
            `name' `saving' `options'
        restore
        exit
    }

    /* ------------------------------------- unit estimates after mg */
    if "`gtype'" == "coef" {
        if "`e(mg)'" != "1" {
            di as err "xtvolgraph coef is available after mean-group estimation (mg or xtvolmg)"
            exit 198
        }
        tempname B ids
        matrix `B' = e(B_i)
        matrix `ids' = e(ids)
        if "`param'" == "" {
            local param "Variance:beta1"
            if colnumb(`B', "`param'") >= . local param "Variance:beta"
        }
        local j = colnumb(`B', "`param'")
        if `j' >= . {
            di as err "parameter `param' not found; use the full name, e.g. Variance:alpha1"
            exit 111
        }
        local mg = _b[`param']
        local se = _se[`param']
        local lo = `mg' - `zc'*`se'
        local hi = `mg' + `zc'*`se'
        preserve
        quietly {
            clear
            local n = rowsof(`B')
            set obs `n'
            gen double est = .
            gen double id = .
            forvalues i = 1/`n' {
                replace est = `B'[`i', `j'] in `i'
                replace id  = `ids'[`i', 1] in `i'
            }
            drop if est >= .
            sort est
            gen rank = _n
        }
        twoway (scatter est rank, mcolor(navy) mlabel(id) mlabsize(vsmall)),                     ///
            yline(`mg', lcolor(maroon)) yline(`lo' `hi', lcolor(maroon) lpattern(dash))          ///
            xtitle("Panels, ordered by estimate") ytitle("`param'") legend(off)                  ///
            title("Unit estimates and mean-group estimate") note("Solid: MG estimate; dashed: `level'% CI.") ///
            `name' `saving' `options'
        restore
        exit
    }

    /* --------------------------------------------- shock decay */
    if "`gtype'" == "decay" {
        if "`e(mg)'" == "1" {
            di as err "decay is drawn for pooled estimates; refit without mg"
            exit 198
        }
        tempname b R
        tempvar s
        matrix `b' = e(b)
        quietly gen byte `s' = e(sample)
        quietly xtvol `e(xvvars)' if `s', `e(xvopts)' `cth' decayb(`b') decayk(`horizon') decayr(`R')
        local hl = e(halflife)
        local xl ""
        if `hl' < . & `hl' <= `horizon' local xl "xline(`=1 + `hl'', lpattern(dash) lcolor(gs8))"
        preserve
        quietly {
            clear
            svmat double `R', names(col)
        }
        twoway (line response h, lcolor(navy) lwidth(medthick)), yline(.5, lpattern(dot)) `xl' ///
            xtitle("Periods after the shock") ytitle("Share of the initial variance response")   ///
            title("Decay of a volatility shock") legend(off) `name' `saving' `options'
        restore
        exit
    }

    /* ------------------------------------------------ VaR exceedances */
    if "`gtype'" == "var" {
        if "`var'" == "" | "`return'" == "" {
            di as err "xtvolgraph var requires var() and return()"
            exit 198
        }
        if "`units'" == "" {
            quietly summarize `ivar' if `var' < ., meanonly
            local ucond "`ivar' == `r(min)'"
        }
        twoway (line `return' `tvar', lcolor(gs10)) (line `var' `tvar', lcolor(maroon))           ///
            (scatter `return' `tvar' if `return' < `var', mcolor(red) msize(small))             ///
            if `var' < . & (`ucond'), by(`ivar', note("")) legend(order(1 "Return" 2 "VaR" 3 "Exceedance") rows(1)) ///
            `name' `saving' `options'
        exit
    }
end
