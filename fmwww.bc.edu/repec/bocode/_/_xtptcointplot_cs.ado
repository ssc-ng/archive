*! _xtptcointplot_cs 1.0.0  03dec2026
*! Graphs after xtptcoint csardl (Chudik, Mohaddes, Pesaran & Raissi 2017)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Types: profile  F_NT(tau) (or sqrt(F) when r = 1) over the grid for each
*                 test, with the 5% bootstrap critical value of the Sup
*                 statistic and tau-hat
*        dist     bootstrap distributions of the Sup statistics with the
*                 observed values
*        regime   share of units above tau-hat at each date
*        lr       unit long-run effects with the mean group estimate
*        all      dashboard (profile, dist, regime, lr)

program define _xtptcointplot_cs
    version 14.0
    syntax [anything] [, NAME(string) EXPort(string) WIDth(integer 3000) noDRAW ///
        LEVel(real -1)]
    if ("`e(cmd)'" != "xtptcoint_csardl") {
        di as err "results of {bf:xtptcoint csardl} not found; run it first"
        exit 301
    }
    local types "`anything'"
    if ("`types'" == "") local types "all"
    local valid "profile dist regime lr all"
    foreach t of local types {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown graph type `t'; valid: `valid'"
            exit 198
        }
    }
    local st "graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local ntypes : word count `types'
    foreach t of local types {
        local nm "xtptcoint_`t'"
        if ("`name'" != "" & `ntypes' == 1) local nm "`name'"
        if ("`t'" == "all") {
            foreach s in profile dist regime lr {
                _xcsp_`s', st(`st') name(_xcs_`s') dash(1)
            }
            graph combine _xcs_profile _xcs_dist _xcs_regime _xcs_lr, cols(2) ///
                graphregion(color(white)) iscale(0.55) xsize(11) ysize(7.5) ///
                title("Panel threshold tests: `e(model)' (Chudik et al. 2017)", size(medium)) ///
                name(`nm', replace) nodraw
            foreach s in profile dist regime lr {
                capture graph drop _xcs_`s'
            }
        }
        else _xcsp_`t', st(`st') name(`nm') dash(0)
        if ("`draw'" == "") graph display `nm'
        if (`"`export'"' != "") {
            graph display `nm'
            if (strpos(lower(`"`export'"'), ".png") | strpos(lower(`"`export'"'), ".tif")) {
                graph export `"`export'"', name(`nm') replace width(`width')
            }
            else graph export `"`export'"', name(`nm') replace
        }
    }
end

// F (or T) profile over the grid
program define _xcsp_profile
    syntax, st(string) name(string) dash(integer)
    tempname G S
    matrix `G' = e(grid)
    matrix `S' = e(stats)
    local tl "`e(tests)'"
    preserve
    quietly {
        clear
        svmat double `G', name(col)
        replace F_g1 = sqrt(F_g1 * (F_g1 > 0))
        replace F_g2 = sqrt(F_g2 * (F_g2 > 0))
    }
    local plots ""
    local lines ""
    local ord ""
    local ymx 0
    local i 0
    local cols "navy maroon forest_green"
    local labs `""g1 and g2: F" "g1: t" "g2: t""'
    local vars "F_joint F_g1 F_g2"
    forvalues j = 1/3 {
        local tn : word `j' of joint g1 g2
        local ok : list tn in tl
        if (!`ok') continue
        local ++i
        local v : word `j' of `vars'
        local c : word `j' of `cols'
        local lb : word `j' of `labs'
        local plots "`plots' (connected `v' tau, sort lcolor(`c') mcolor(`c') msize(small))"
        local cv = `S'[`j', 7]
        quietly summarize `v', meanonly
        local ymx = max(`ymx', r(max))
        if (`cv' < .) local ymx = max(`ymx', `cv')
        if (`cv' < .) local lines "`lines' yline(`cv', lcolor(`c'%60) lpattern(dash))"
        local th = `S'[`j', 5]
        local tv = `G'[`th', 1]
        local lines "`lines' xline(`tv', lcolor(`c'%40) lpattern(shortdash))"
        local ord `"`ord' `i' "`lb'""'
    }
    local xt "tau"
    if ("`e(log)'" != "") local xt "tau (threshold on the level of exp(`e(thvar)'))"
    local ymx = 1.08 * `ymx'
    twoway `plots', `lines' yscale(range(0 `ymx')) ///
        ytitle("F{sub:NT}(tau), or its square root") xtitle("`xt'") ///
        legend(order(`ord') rows(1) size(small) pos(6) region(lcolor(white))) ///
        title("Test statistics over the threshold grid", size(medium)) ///
        note("Dashed: 5% bootstrap critical value of the Sup statistic. Dotted: tau-hat.", size(vsmall)) ///
        `st' name(`name', replace) nodraw
    restore
end

// bootstrap distributions of the Sup statistics
program define _xcsp_dist
    syntax, st(string) name(string) dash(integer)
    capture confirm matrix e(boot)
    if (_rc) {
        di as err "graph dist needs the bootstrap (reps() > 0)"
        exit 198
    }
    tempname B S
    matrix `B' = e(boot)
    matrix `S' = e(stats)
    local tl "`e(tests)'"
    preserve
    quietly {
        clear
        svmat double `B', name(col)
    }
    local graphs ""
    local labs `""SupF (g1 and g2)" "SupT (g1)" "SupT (g2)""'
    local cols "navy maroon forest_green"
    forvalues j = 1/3 {
        local tn : word `j' of joint g1 g2
        local ok : list tn in tl
        if (!`ok') continue
        local v : word `j' of sup_joint sup_g1 sup_g2
        local lb : word `j' of `labs'
        local c : word `j' of `cols'
        local ob = `S'[`j', 1]
        local cv = `S'[`j', 7]
        local pv : di %5.3f `S'[`j', 2]
        quietly summarize `v', meanonly
        local mx = max(r(max), `ob') * 1.05
        twoway (histogram `v', fcolor(`c'%30) lcolor(`c'%60) lwidth(vthin)) ///
            (kdensity `v', lcolor(`c') lwidth(medthick)), ///
            xline(`ob', lcolor(black) lwidth(medthick)) xline(`cv', lcolor(gs8) lpattern(dash)) ///
            xscale(range(0 `mx')) legend(off) ytitle("density") xtitle("`lb'") ///
            title("`lb': p = `pv'", size(medsmall)) `st' name(_xcsd_`j', replace) nodraw
        local graphs "`graphs' _xcsd_`j'"
    }
    local ng : word count `graphs'
    if (`ng' == 1) graph rename `graphs' `name', replace
    else {
        graph combine `graphs', cols(`ng') graphregion(color(white)) iscale(0.8) ///
            title("Bootstrap distributions of the Sup statistics", size(medium)) ///
            note("Solid: observed statistic. Dashed: 5% critical value.", size(vsmall)) ///
            name(`name', replace) nodraw
        foreach g of local graphs {
            capture graph drop `g'
        }
    }
    restore
end

// share of units above tau-hat by date
program define _xcsp_regime
    syntax, st(string) name(string) dash(integer)
    tempname Q S G
    matrix `Q' = e(qdata)
    matrix `S' = e(stats)
    matrix `G' = e(grid)
    local tl "`e(tests)'"
    local j = 1
    local ok : list posof "joint" in tl
    if (!`ok') {
        local ok : list posof "g1" in tl
        if (`ok') local j = 2
        else local j = 3
    }
    local th = `G'[`S'[`j', 5], 1]
    local thq = `th'
    if ("`e(log)'" != "") local thq = ln(`th')
    local thl : di %6.3f `th'
    preserve
    quietly {
        clear
        svmat double `Q', name(col)
        gen byte above = q > `thq'
        collapse (mean) above (count) n = q, by(time)
        replace above = 100 * above
    }
    twoway (bar above time, color(maroon%70) lwidth(none) barwidth(0.8)), ///
        yscale(range(0 100)) ylabel(0(25)100) ytitle("% of units above tau-hat") ///
        xtitle("`e(tvar)'") xlabel(, nogrid) ///
        title("Units in the upper regime (tau-hat = `=strtrim("`thl'")')", size(medium)) ///
        note("Upper regime: `e(thvar)' above the estimated threshold of the first test.", size(vsmall)) ///
        `st' name(`name', replace) nodraw
    restore
end

// unit long-run effects
program define _xcsp_lr
    syntax, st(string) name(string) dash(integer)
    tempname L M
    matrix `L' = e(lr_units)
    matrix `M' = e(lr)
    local x1 : word 1 of `e(indepvars)'
    local mg = `M'[1, 1]
    local se = `M'[1, 2]
    local lo = `mg' - 1.96 * `se'
    local hi = `mg' + 1.96 * `se'
    local mgl : di %7.4f `mg'
    preserve
    quietly {
        clear
        svmat double `L', name(c)
        gen long unit = _n
        sort c1
        gen long rank = _n
    }
    twoway (scatter rank c1, msymbol(O) mcolor(navy) msize(small)) ///
        (scatter rank c2, msymbol(Dh) mcolor(gs8) msize(small)), ///
        xline(`mg', lcolor(maroon) lwidth(medthick)) xline(`lo' `hi', lcolor(maroon%60) lpattern(dash)) ///
        xline(0, lcolor(gs10)) ylabel(none) ytitle("units (sorted)") ///
        xtitle("long-run effect of `x1'") ///
        legend(order(1 "with threshold terms" 2 "linear model") rows(1) size(small) pos(6) region(lcolor(white))) ///
        title("Unit long-run effects", size(medium)) ///
        note("Solid line: mean group estimate (`=strtrim("`mgl'")'); dashed: 95% interval.", size(vsmall)) ///
        `st' name(`name', replace) nodraw
    restore
end
