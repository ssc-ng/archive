*! xtpqvarplot 1.3.0  20dec2026
*! Graphs after xtpqvar: quantile impulse responses, unit responses,
*! coefficients across quantiles, forecast fan charts, heterogeneity
*! Author : Dr Merwan Roudane (merwanroudane920@gmail.com)
*! GitHub : https://github.com/merwanroudane

program define xtpqvarplot
    version 15.1
    syntax [anything] [, Response(string) EQuation(string) COEF(string) ///
        noDISPersion noBANDs NAME(string) EXPort(string) TItle(string) ///
        SCHeme(string) * ]
    if ("`e(cmd)'" != "xtpqvar") {
        di as err "run {bf:xtpqvar estimate} first"
        exit 301
    }
    local types = lower("`anything'")
    if ("`types'" == "") {
        capture confirm matrix e(irf)
        if (_rc) local types "coef"
        else local types "irf"
    }
    if ("`types'" == "all") {
        local types "coef"
        capture confirm matrix e(irf)
        if (!_rc & !inlist("`e(estimator)'", "fe", "twfe", "ife")) local types "irf units coef"
        else if (!_rc) local types "irf coef"
        capture confirm matrix e(fc)
        if (!_rc) local types "`types' fan"
        capture confirm matrix e(het_b)
        if (!_rc) local types "`types' heterog"
    }
    if ("`name'" == "") local name "xtpqvar"
    local i 0
    foreach t of local types {
        local i = `i' + 1
        local gname "`name'_`t'"
        if ("`t'" == "irf") {
            _xpqp_irf, response(`response') name(`gname') `dispersion' `bands' title(`title')
        }
        else if ("`t'" == "units" | "`t'" == "unit") {
            _xpqp_units, response(`response') name(`gname') title(`title')
        }
        else if ("`t'" == "coef" | "`t'" == "coefs") {
            _xpqp_coef, equation(`equation') coef(`coef') name(`gname') title(`title')
        }
        else if ("`t'" == "fan" | "`t'" == "forecast") {
            local t "fan"
            local gname "`name'_fan"
            _xpqp_fan, response(`response') name(`gname') `bands' title(`title')
        }
        else if ("`t'" == "heterog" | "`t'" == "het") {
            local t "heterog"
            local gname "`name'_heterog"
            _xpqp_heterog, name(`gname') title(`title')
        }
        else {
            di as err "unknown plot type {bf:`t'}; use irf, units, coef, fan, heterog or all"
            exit 198
        }
        if ("`export'" != "") {
            local ext = substr("`export'", strrpos("`export'", ".") + 1, .)
            local stem = substr("`export'", 1, strrpos("`export'", ".") - 1)
            if ("`ext'" == "" | strpos("`export'", ".") == 0) {
                local ext "png"
                local stem "`export'"
            }
            qui graph display `gname'
            qui graph export "`stem'_`t'.`ext'", name(`gname') replace
            di as text "(graph saved: `stem'_`t'.`ext')"
        }
    }
end

* --------------------------------------------------------------------
* group (or single-unit / pooled) QIRF with confidence and dispersion bands
* --------------------------------------------------------------------
program define _xpqp_irf
    syntax , NAME(string) [ Response(string) noDISPersion noBANDs TItle(string) ]
    capture confirm matrix e(irf)
    if (_rc) {
        di as err "run {bf:xtpqvar irf} first"
        exit 301
    }
    local vars "`e(depvars)'"
    if ("`response'" == "") local response "`vars'"
    local K : word count `vars'
    local H = e(irf_H)
    tempname G L U DL DH
    matrix `G' = e(irf)
    matrix `L' = e(irf_lo)
    matrix `U' = e(irf_hi)
    matrix `DL' = e(irf_dlo)
    matrix `DH' = e(irf_dhi)
    local showdisp = ("`dispersion'" == "" & e(N_g) > 1 & !inlist("`e(estimator)'", "fe", "twfe", "ife"))
    local showband = ("`bands'" == "" & e(irf_bands) == 1)
    local agl "Mean group"
    if ("`e(irf_aggregate)'" == "median") local agl "Median group"
    if (e(N_g) == 1) local agl "QIRF"
    if ("`e(estimator)'" == "fe") local agl "Pooled FE"
    if ("`e(estimator)'" == "twfe") local agl "Two-way FE"
    if ("`e(estimator)'" == "ife") local agl "Interactive effects"
    if ("`e(estimator)'" == "cce") local agl "CCE mean group"
    local glist ""
    preserve
    qui {
        clear
        set obs `=`H'+1'
        gen h = _n - 1
        local k 0
        foreach v of local vars {
            local k = `k' + 1
            gen g`k' = `G'[_n, `k']
            gen lo`k' = `L'[_n, `k']
            gen hi`k' = `U'[_n, `k']
            gen dl`k' = `DL'[_n, `k']
            gen dh`k' = `DH'[_n, `k']
        }
    }
    local k 0
    foreach v of local vars {
        local k = `k' + 1
        local inr : list v in response
        if (!`inr') continue
        local layers ""
        local leg ""
        local li 0
        if (`showdisp') {
            local layers "`layers' (rarea dl`k' dh`k' h, color(gs13%60) lwidth(none))"
            local li = `li' + 1
            local leg `"`leg' `li' "{&plusmn}1 s.d. across units""'
        }
        if (`showband') {
            local layers "`layers' (rarea lo`k' hi`k' h, color(navy%30) lwidth(none))"
            local li = `li' + 1
            local leg `"`leg' `li' "`e(irf_level)'% band""'
        }
        local layers "`layers' (line g`k' h, lcolor(navy) lwidth(medthick))"
        local li = `li' + 1
        local leg `"`leg' `li' "`agl'""'
        local gk "`name'_`k'"
        local tt "Response of `v'"
        twoway `layers', yline(0, lcolor(cranberry) lpattern(dash) lwidth(thin)) ///
            title("`tt'", size(medsmall) color(black)) xtitle("Horizon") ytitle("") ///
            legend(order(`leg') rows(1) size(small) position(6) region(lcolor(white))) ///
            graphregion(color(white)) plotregion(lcolor(gs10)) ///
            xlabel(0(`=max(1, ceil(`H'/8))')`H', labsize(small)) ylabel(, labsize(small) angle(0)) ///
            name(`gk', replace) nodraw
        local glist "`glist' `gk'"
    }
    restore
    local nt "Shock: `e(irf_impulse)'.  Quantile path (`vars'): `e(irf_theta)'.  Identification: `e(irf_ident)'."
    if (e(irf_lp) == 1) local nt "Shock: `e(irf_impulse)'.  Local projections, quantile of each variable (`vars'): `e(irf_theta)'.  Identification: `e(irf_ident)'."
    if ("`title'" == "") local title "Quantile impulse responses"
    local ng : word count `glist'
    if (`ng' == 1) {
        graph combine `glist', title("`title'", size(medium) color(black)) note("`nt'", size(vsmall)) ///
            graphregion(color(white)) name(`name', replace)
    }
    else {
        graph combine `glist', cols(`=min(`ng', 3)') title("`title'", size(medium) color(black)) ///
            note("`nt'", size(vsmall)) graphregion(color(white)) name(`name', replace)
    }
end

* --------------------------------------------------------------------
* unit-by-unit QIRFs (heterogeneity across units)
* --------------------------------------------------------------------
program define _xpqp_units
    syntax , NAME(string) [ Response(string) TItle(string) ]
    capture confirm matrix e(irf_unit)
    if (_rc) {
        di as err "run {bf:xtpqvar irf} first"
        exit 301
    }
    if (e(N_g) < 2) {
        di as err "plot type {bf:units} needs at least two units"
        exit 198
    }
    if (inlist("`e(estimator)'", "fe", "twfe", "ife")) {
        di as err "plot type {bf:units} needs unit-by-unit fits (estimator mg or mdg)"
        exit 198
    }
    local vars "`e(depvars)'"
    if ("`response'" == "") local response "`vars'"
    local H = e(irf_H)
    local N = e(N_g)
    tempname U G
    matrix `U' = e(irf_unit)
    matrix `G' = e(irf)
    local glist ""
    preserve
    qui {
        clear
        set obs `=`H'+1'
        gen h = _n - 1
    }
    local k 0
    foreach v of local vars {
        local k = `k' + 1
        local inr : list v in response
        if (!`inr') continue
        local layers ""
        forvalues i = 1/`N' {
            qui gen u`k'_`i' = `U'[`i', (`k'-1)*(`H'+1) + _n]
            local layers "`layers' (line u`k'_`i' h, lcolor(gs11%70) lwidth(thin))"
        }
        qui gen g`k' = `G'[_n, `k']
        local layers "`layers' (line g`k' h, lcolor(navy) lwidth(thick))"
        local agl "Mean group"
        if ("`e(irf_aggregate)'" == "median") local agl "Median group"
        local gk "`name'_`k'"
        twoway `layers', yline(0, lcolor(cranberry) lpattern(dash) lwidth(thin)) ///
            title("Response of `v'", size(medsmall) color(black)) xtitle("Horizon") ytitle("") ///
            legend(order(1 "Units" `=`N'+1' "`agl'") rows(1) size(small) position(6) region(lcolor(white))) ///
            graphregion(color(white)) plotregion(lcolor(gs10)) ///
            xlabel(0(`=max(1, ceil(`H'/8))')`H', labsize(small)) ylabel(, labsize(small) angle(0)) ///
            name(`gk', replace) nodraw
        local glist "`glist' `gk'"
    }
    restore
    if ("`title'" == "") local title "Unit-level quantile impulse responses"
    local nt "Shock: `e(irf_impulse)'.  `N' units.  Quantile path: `e(irf_theta)'."
    if (e(irf_lp) == 1) local nt "Shock: `e(irf_impulse)'.  `N' units.  Local projections, quantiles: `e(irf_theta)'."
    local ng : word count `glist'
    graph combine `glist', cols(`=min(`ng', 3)') title("`title'", size(medium) color(black)) ///
        note("`nt'", size(vsmall)) graphregion(color(white)) name(`name', replace)
end

* --------------------------------------------------------------------
* coefficients across quantiles, one panel per regressor
* --------------------------------------------------------------------
program define _xpqp_coef
    syntax , NAME(string) [ EQuation(string) COEF(string) TItle(string) ]
    local vars "`e(depvars)'"
    if ("`equation'" == "") local equation : word 1 of `vars'
    local ok : list equation in vars
    if (!`ok') {
        di as err "equation() must be one of: `vars'"
        exit 198
    }
    local vn = subinstr("`equation'", ".", "_", .)
    local qs "`e(quantiles)'"
    local nq : word count `qs'
    if (`nq' < 2) {
        di as err "plot type {bf:coef} needs at least two estimated quantiles"
        exit 198
    }
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local eqs : coleq `b'
    local P = colsof(`b')
    local q1 : word 1 of `qs'
    local l1 = subinstr(string(round(100*`q1', 0.1)), ".", "_", .)
    local rlist ""
    forvalues j = 1/`P' {
        local ej : word `j' of `eqs'
        if ("`ej'" == "`vn'_q`l1'") {
            local nj : word `j' of `names'
            local rlist "`rlist' `nj'"
        }
    }
    if ("`coef'" != "") local rlist "`coef'"
    local z = invnormal(1 - (1 - e(level)/100)/2)
    local glist ""
    local r 0
    preserve
    qui {
        clear
        set obs `nq'
        gen tau = .
        forvalues g = 1/`nq' {
            local q : word `g' of `qs'
            replace tau = `q' in `g'
        }
    }
    foreach rn of local rlist {
        local r = `r' + 1
        qui gen c`r' = .
        qui gen lo`r' = .
        qui gen hi`r' = .
        forvalues g = 1/`nq' {
            local q : word `g' of `qs'
            local ql = subinstr(string(round(100*`q', 0.1)), ".", "_", .)
            local ix = colnumb(`b', "`vn'_q`ql':`rn'")
            if (`ix' >= .) {
                di as err "coefficient `rn' not found in equation `equation'"
                exit 111
            }
            qui replace c`r' = `b'[1, `ix'] in `g'
            qui replace lo`r' = `b'[1, `ix'] - `z'*sqrt(`V'[`ix', `ix']) in `g'
            qui replace hi`r' = `b'[1, `ix'] + `z'*sqrt(`V'[`ix', `ix']) in `g'
        }
        local gk "`name'_`r'"
        twoway (rarea lo`r' hi`r' tau, color(navy%25) lwidth(none)) ///
               (connected c`r' tau, lcolor(navy) mcolor(navy) msymbol(circle) msize(small)), ///
            yline(0, lcolor(cranberry) lpattern(dash) lwidth(thin)) ///
            title("`rn'", size(medsmall) color(black)) xtitle("Quantile {&tau}") ytitle("") ///
            legend(off) graphregion(color(white)) plotregion(lcolor(gs10)) ///
            xlabel(, labsize(small)) ylabel(, labsize(small) angle(0)) name(`gk', replace) nodraw
        local glist "`glist' `gk'"
    }
    restore
    if ("`title'" == "") local title "Equation `equation': coefficients across quantiles"
    local ng : word count `glist'
    graph combine `glist', cols(`=min(`ng', 3)') title("`title'", size(medium) color(black)) ///
        note("Shaded: `e(level)'% confidence band.", size(vsmall)) graphregion(color(white)) ///
        name(`name', replace)
end

* --------------------------------------------------------------------
* forecast fan chart: density percentiles (random quantile paths), the
* scenario / quantile path and its delta-method band (C-M 2024, Fig. 6-7)
* --------------------------------------------------------------------
program define _xpqp_fan
    syntax , NAME(string) [ Response(string) noBANDs TItle(string) ]
    capture confirm matrix e(fc)
    if (_rc) {
        di as err "run {bf:xtpqvar forecast} first"
        exit 301
    }
    local vars "`e(depvars)'"
    if ("`response'" == "") local response "`vars'"
    local H = e(fc_H)
    local dens = e(fc_density)
    local showband = ("`bands'" == "" & e(fc_bands) == 1)
    tempname F L U P
    matrix `F' = e(fc)
    matrix `L' = e(fc_lo)
    matrix `U' = e(fc_hi)
    if (`dens') matrix `P' = e(fc_pct)
    local plab "Median path"
    if (e(fc_nscen) > 0) local plab "Scenario path"
    else if ("`e(fc_theta)'" != "0.5 0.5" & "`e(fc_theta)'" != ".5 .5") local plab "Quantile path"
    local glist ""
    preserve
    qui {
        clear
        set obs `=`H'+1'
        gen h = _n - 1
        local k 0
        foreach v of local vars {
            local k = `k' + 1
            gen f`k' = `F'[_n, `k']
            gen lo`k' = `L'[_n, `k']
            gen hi`k' = `U'[_n, `k']
            replace lo`k' = f`k' in 1
            replace hi`k' = f`k' in 1
            if (`dens') {
                local j 0
                foreach q in 5 10 25 50 75 90 95 {
                    local j = `j' + 1
                    gen p`q'_`k' = `P'[_n, (`k'-1)*7 + `j']
                    replace p`q'_`k' = f`k' in 1
                }
            }
        }
    }
    local k 0
    foreach v of local vars {
        local k = `k' + 1
        local inr : list v in response
        if (!`inr') continue
        local layers ""
        local leg ""
        local li 0
        if (`dens') {
            local layers "`layers' (rarea p5_`k' p95_`k' h, color(navy%12) lwidth(none))"
            local layers "`layers' (rarea p10_`k' p90_`k' h, color(navy%20) lwidth(none))"
            local layers "`layers' (rarea p25_`k' p75_`k' h, color(navy%32) lwidth(none))"
            local layers "`layers' (line p50_`k' h, lcolor(navy) lpattern(shortdash) lwidth(medium))"
            local leg `"`leg' 1 "5-95%" 2 "10-90%" 3 "25-75%" 4 "Density median""'
            local li 4
        }
        if (`showband') {
            local layers "`layers' (rline lo`k' hi`k' h, lcolor(cranberry) lpattern(dash) lwidth(thin))"
            local li = `li' + 1
            local leg `"`leg' `li' "`e(fc_level)'% band""'
        }
        local layers "`layers' (connected f`k' h, lcolor(cranberry) mcolor(cranberry) msize(small) lwidth(medthick))"
        local li = `li' + 1
        local leg `"`leg' `li' "`plab'""'
        local gk "`name'_`k'"
        twoway `layers', yline(0, lcolor(gs9) lpattern(dot) lwidth(thin)) ///
            title("`v'", size(medsmall) color(black)) xtitle("Horizon") ytitle("") ///
            legend(order(`leg') rows(2) size(vsmall) position(6) region(lcolor(white))) ///
            graphregion(color(white)) plotregion(lcolor(gs10)) ///
            xlabel(0(`=max(1, ceil(`H'/8))')`H', labsize(small)) ylabel(, labsize(small) angle(0)) ///
            name(`gk', replace) nodraw
        local glist "`glist' `gk'"
    }
    restore
    local nt "Unit `e(fc_unitid)', origin `e(tvar)' = `=e(fc_origin)'.  Quantile path (`vars'): `e(fc_theta)'."
    if (e(fc_nscen) > 0) local nt "`nt'  Stress scenario on horizons 1-`=e(fc_nscen)'."
    if ("`title'" == "") local title "Quantile VAR forecast"
    local ng : word count `glist'
    if (`ng' == 1) {
        graph combine `glist', title("`title'", size(medium) color(black)) note("`nt'", size(vsmall)) ///
            graphregion(color(white)) name(`name', replace)
    }
    else {
        graph combine `glist', cols(`=min(`ng', 3)') title("`title'", size(medium) color(black)) ///
            note("`nt'", size(vsmall)) graphregion(color(white)) name(`name', replace)
    }
end

* --------------------------------------------------------------------
* heterogeneity: second-stage coefficients with 95% intervals, and the
* unit cumulative QIRFs ranked (Beutel et al. 2025, Sec. 2.2 and Table 1)
* --------------------------------------------------------------------
program define _xpqp_heterog
    syntax , NAME(string) [ TItle(string) ]
    capture confirm matrix e(het_b)
    if (_rc) {
        di as err "run {bf:xtpqvar heterog} first"
        exit 301
    }
    tempname b V C
    matrix `b' = e(het_b)
    matrix `V' = e(het_V)
    matrix `C' = e(het_cum)
    local names : colnames `b'
    local P = colsof(`b')
    local N = rowsof(`C')
    // same critical value as the second-stage regression: t(N - k - 1)
    local z = invnormal(0.975)
    if (e(het_df_r) < . & e(het_df_r) > 0) local z = invttail(e(het_df_r), 0.025)
    preserve
    qui {
        clear
        set obs `P'
        gen pos = .
        gen coef = .
        gen lo = .
        gen hi = .
        gen str32 lab = ""
        local r 0
        forvalues j = 1/`P' {
            local nj : word `j' of `names'
            if ("`nj'" == "_cons") continue
            local r = `r' + 1
            replace pos = `r' in `r'
            replace coef = `b'[1, `j'] in `r'
            replace lo = `b'[1, `j'] - `z'*sqrt(`V'[`j', `j']) in `r'
            replace hi = `b'[1, `j'] + `z'*sqrt(`V'[`j', `j']) in `r'
            replace lab = "`nj'" in `r'
        }
        keep in 1/`r'
        local ylab ""
        forvalues j = 1/`r' {
            local lj = lab[`j']
            local ylab `"`ylab' `j' "`lj'""'
        }
    }
    local r2s : di %4.2f e(het_r2)
    twoway (bar coef pos, horizontal barwidth(0.6) color(navy%70)) ///
           (rcap lo hi pos, horizontal lcolor(black)), ///
        xline(0, lcolor(cranberry) lpattern(dash) lwidth(thin)) ///
        ylabel(`ylab', angle(0) labsize(small) noticks) yscale(reverse range(0.4 `=`r'+0.6')) ///
        ytitle("") xtitle("Effect on the cumulative QIRF") ///
        title("Second stage (R{superscript:2} = `=strtrim("`r2s'")')", size(medsmall) color(black)) ///
        legend(order(1 "Coefficient" 2 "95% interval") rows(1) size(small) position(6) region(lcolor(white))) ///
        graphregion(color(white)) plotregion(lcolor(gs10)) name(`name'_1, replace) nodraw
    qui {
        clear
        svmat double `C', name(c)
        rename c1 unit
        rename c2 cum
        sort cum
        gen rank = _n
        local ylab ""
        forvalues j = 1/`N' {
            local uj = unit[`j']
            local ylab `"`ylab' `j' "`uj'""'
        }
        summarize cum, meanonly
        local mc = r(mean)
    }
    local lsz "vsmall"
    if (`N' > 40) local lsz "tiny"
    twoway (bar cum rank, horizontal barwidth(0.7) color(gs9)), ///
        xline(0, lcolor(cranberry) lpattern(dash) lwidth(thin)) ///
        xline(`mc', lcolor(navy) lwidth(medthick)) ///
        ylabel(`ylab', angle(0) labsize(`lsz') noticks) ytitle("Unit") ///
        xtitle("Cumulative QIRF, h = 0..`e(het_h)'") ///
        title("Unit responses (line: mean)", size(medsmall) color(black)) ///
        legend(off) graphregion(color(white)) plotregion(lcolor(gs10)) name(`name'_2, replace) nodraw
    restore
    if ("`title'" == "") local title "What explains the cross-unit differences in the response of `e(het_response)'?"
    local nt "Shock: `e(irf_impulse)'.  Quantile path: `e(irf_theta)'.  `e(het_N)' units; robust 95% intervals."
    graph combine `name'_1 `name'_2, cols(2) title("`title'", size(medium) color(black)) ///
        note("`nt'", size(vsmall)) graphregion(color(white)) name(`name', replace)
end
