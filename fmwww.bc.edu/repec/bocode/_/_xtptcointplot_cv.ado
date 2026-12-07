*! _xtptcointplot_cv 1.0.0  03dec2026
*! Graphs after xtptcoint causality (PSTRVEC and regime-wise Granger
*! causality; Omay, Hasanov & Ucar 2014; Tipoy, Breitenbach & Zerihun 2018)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   transition  G(s) against s with every observation, over the histogram of
*               s (OHU 2014, Figure 1)
*   gtime       G(s_it) over time by unit (regime path)
*   coef        coefficients in regime 1 (G = 0) and regime 2 (G = 1) with
*               confidence intervals, one panel per equation
*   causality   regime-wise Granger causality: -log10(p) of the Wald tests
*               (OHU Table 5)
*   linearity   LM_F linearity statistics by candidate transition variable
*               and equation (OHU Table 3)
*   all         dashboard

program define _xtptcointplot_cv
    version 14.0
    syntax [anything] [, NAME(string) EXPort(string) WIDth(integer 3000) noDRAW ///
        LEVel(real -1)]
    if ("`e(cmd)'" != "xtptcoint_causality") {
        di as err "results of {bf:xtptcoint causality} not found; run it first"
        exit 301
    }
    local lev = c(level)
    if (`level' > 0) local lev = `level'
    local model "`e(model)'"
    if ("`anything'" == "") local anything "all"
    local valid "transition gtime coef causality linearity all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after xtptcoint causality: `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local dash 1
        if ("`model'" == "linear") local types "coef causality linearity"
        else local types "transition causality coef linearity"
    }
    if ("`model'" == "linear") {
        foreach t in transition gtime {
            local has : list posof "`t'" in types
            if (`has') {
                di as txt "(`t': linear model, no transition function)"
                local types : list types - t
            }
        }
    }
    local st "graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_cv_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        _xcvp_`t', st(`st') name(`nm') lev(`lev') dash(`dash')
        local gl "`gl' `nm'"
        if (`dash' == 0) {
            if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
            if (`"`export'"' != "") _xcvp_export `nm' `"`export'"' `width'
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        local ng : word count `gl'
        local ys = cond(`ng' <= 2, 4.5, 8.5)
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("PSTRVEC and regime-wise Granger causality (Omay, Hasanov & Ucar 2014)", size(medsmall)) ///
            xsize(12) ysize(`ys') iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xcvp_export `dn' `"`export'"' `width'
    }
end

program define _xcvp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

// ---------------------------------------------------------------------------
program define _xcvp_transition
    syntax, st(string) name(string) lev(real) dash(integer)
    tempname GS C
    matrix `GS' = e(gs)
    matrix `C' = e(c)
    local m = e(m)
    local c1 = `C'[1, 1]
    local xl "xline(`c1', lcolor(maroon) lpattern(dash))"
    if (`m' == 2) local xl "xline(`c1' `=`C'[1, 2]', lcolor(maroon) lpattern(dash))"
    local gs : di %7.3f e(gamma_std)
    local cs : di %7.3f `c1'
    local sh : di %4.1f 100 * e(share2)
    local q "`e(q)'"
    preserve
    quietly {
        clear
        svmat double `GS', name(col)
        sort s
    }
    twoway (histogram s, yaxis(2) color(gs14) lcolor(gs12) bin(30)) ///
        (line G s, lcolor(navy) lwidth(medthick)) ///
        (scatter G s, msymbol(o) msize(vsmall) mcolor(maroon%45)), `xl' ///
        ytitle("G(s; {&gamma}, c)") ytitle("density of s", axis(2)) ///
        yscale(alt) yscale(alt axis(2)) ///
        ylabel(0(0.25)1, angle(0) nogrid labsize(small)) ylabel(, axis(2) angle(0) labsize(vsmall) nogrid) ///
        xtitle("transition variable s = `q'") ///
        legend(order(2 "G(s)" 3 "observations" 1 "distribution of s") rows(1) size(small) ///
        pos(6) region(lcolor(white))) ///
        title("Estimated transition function", size(medium)) ///
        note("{&gamma} (scale free) = `=trim("`gs'")', c = `=trim("`cs'")'; `sh'% of observations in regime 2 (G > 0.5)", size(vsmall)) ///
        graphregion(color(white) margin(l=2 r=2 t=2 b=2)) plotregion(lcolor(gs12)) xlabel(, labsize(small)) ///
        name(`name', replace) nodraw
    restore
end

// ---------------------------------------------------------------------------
program define _xcvp_gtime
    syntax, st(string) name(string) lev(real) dash(integer)
    tempname GS
    matrix `GS' = e(gs)
    local N = e(N_g)
    preserve
    quietly {
        clear
        svmat double `GS', name(col)
    }
    if (`N' <= 20 & `dash' == 0) {
        quietly levelsof id, local(ids)
        foreach i of local ids {
            label define _xcvu `i' "unit `i'", add
        }
        label values id _xcvu
        twoway area G time, color(navy%40) lwidth(none) by(id, ///
            note("G = 1: regime 2; G = 0: regime 1", size(vsmall)) ///
            graphregion(color(white)) title("Transition function over time", size(medium))) ///
            yline(0.5, lcolor(gs10) lpattern(dash)) ytitle("G(s{sub:it})") xtitle("time") ///
            ylabel(0(0.5)1, angle(0) nogrid labsize(vsmall)) xlabel(, labsize(vsmall)) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
    }
    else {
        quietly {
            bysort time: egen double gm = mean(G)
            bysort time: gen byte first = (_n == 1)
        }
        twoway (scatter G time, msymbol(o) msize(vsmall) mcolor(navy%25) jitter(2)) ///
            (line gm time if first, sort lcolor(maroon) lwidth(medthick)), ///
            yline(0.5, lcolor(gs10) lpattern(dash)) ytitle("G(s{sub:it})") xtitle("") ///
            ylabel(0(0.25)1) legend(order(1 "units" 2 "mean over units") rows(1) ///
            size(small) pos(6) region(lcolor(white))) ///
            title("Transition function over time", size(medium)) `st' name(`name', replace) nodraw
    }
    restore
end

// ---------------------------------------------------------------------------
// coefficients by regime, one panel per equation
program define _xcvp_coef
    syntax, st(string) name(string) lev(real) dash(integer)
    tempname B V
    matrix `B' = e(b)
    matrix `V' = e(V)
    local K = e(K)
    local nl = ("`e(model)'" == "pstrvec")
    local q0 = colsof(e(b_lin)) / `K'
    local z = invnormal(1 - (100 - `lev') / 200)
    local xlabs `"`e(xlabels)'"'
    local vars "`e(depvars)'"
    local gl ""
    forvalues l = 1/`K' {
        local v : word `l' of `vars'
        preserve
        quietly {
            clear
            set obs `=`q0' * (1 + `nl')'
            gen double b = .
            gen double lo = .
            gen double hi = .
            gen double pos = .
            gen byte reg = .
            forvalues j = 1/`q0' {
                if (`nl') {
                    local c1 = (`l' - 1) * 2 * `q0' + `j'
                    local c2 = `c1' + `q0'
                    local b1 = `B'[1, `c1']
                    local s1 = sqrt(`V'[`c1', `c1'])
                    local b2 = `b1' + `B'[1, `c2']
                    local s2 = sqrt(`V'[`c1', `c1'] + `V'[`c2', `c2'] + 2 * `V'[`c1', `c2'])
                    replace b = `b1' in `j'
                    replace lo = `b1' - `z' * `s1' in `j'
                    replace hi = `b1' + `z' * `s1' in `j'
                    replace pos = `j' - 0.15 in `j'
                    replace reg = 1 in `j'
                    local r = `q0' + `j'
                    replace b = `b2' in `r'
                    replace lo = `b2' - `z' * `s2' in `r'
                    replace hi = `b2' + `z' * `s2' in `r'
                    replace pos = `j' + 0.15 in `r'
                    replace reg = 2 in `r'
                }
                else {
                    local c1 = (`l' - 1) * `q0' + `j'
                    local b1 = `B'[1, `c1']
                    local s1 = sqrt(`V'[`c1', `c1'])
                    replace b = `b1' in `j'
                    replace lo = `b1' - `z' * `s1' in `j'
                    replace hi = `b1' + `z' * `s1' in `j'
                    replace pos = `j' in `j'
                    replace reg = 1 in `j'
                }
            }
            local yl ""
            forvalues j = 1/`q0' {
                local xl : word `j' of `xlabs'
                local yl `"`yl' `j' "`xl'""'
            }
        }
        local ytop = `q0' + 0.6
        local lg "legend(off)"
        if (`nl') local lg `"legend(order(2 "regime 1 (G = 0)" 4 "regime 2 (G = 1)") rows(1) size(small) pos(6) region(lcolor(white)))"'
        twoway (rcap lo hi pos if reg == 1, horizontal lcolor(navy)) ///
            (scatter pos b if reg == 1, mcolor(navy) msymbol(O)) ///
            (rcap lo hi pos if reg == 2, horizontal lcolor(maroon)) ///
            (scatter pos b if reg == 2, mcolor(maroon) msymbol(D)), ///
            xline(0, lcolor(gs10)) yscale(reverse range(0.4 `ytop')) ///
            ylabel(`yl', angle(0) nogrid labsize(small)) ytitle("") ///
            xtitle("coefficient (`lev'% CI)") title("Equation D.`v'", size(medsmall)) ///
            `lg' graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ///
            xlabel(, labsize(small)) name(`name'_`l', replace) nodraw
        restore
        local gl "`gl' `name'_`l'"
    }
    local ys = cond(`K' <= 2, 4, 6)
    graph combine `gl', cols(`=min(`K', 2)') graphregion(color(white)) ///
        title("Coefficients by regime", size(medium)) name(`name', replace) ///
        xsize(10) ysize(`ys') nodraw
    capture graph drop `gl'
end

// ---------------------------------------------------------------------------
// regime-wise Granger causality: -log10(p)
program define _xcvp_causality
    syntax, st(string) name(string) lev(real) dash(integer)
    tempname C
    matrix `C' = e(causality)
    local R = rowsof(`C')
    local nl = ("`e(model)'" == "pstrvec")
    local K = e(K)
    local vars "`e(depvars)'"
    preserve
    quietly {
        clear
        set obs `R'
        gen double p1 = .
        gen double p2 = .
        gen str60 lab = ""
        gen double pos = _n
        local r 0
        foreach d of local vars {
            local ++r
            local dl = abbrev("D.`d'", 12)
            replace lab = "`dl' {&larr} ECT" in `r'
            foreach v of local vars {
                if ("`v'" == "`d'") continue
                local vl = abbrev("D.`v'", 12)
                local ++r
                replace lab = "`dl' {&larr} `vl' (SR)" in `r'
                local ++r
                replace lab = "`dl' {&larr} ECT, `vl'" in `r'
            }
        }
        forvalues r = 1/`R' {
            replace p1 = `C'[`r', 3] in `r'
            replace p2 = `C'[`r', 6] in `r'
        }
        gen double v1 = min(-log10(max(p1, 1e-12)), 8)
        gen double v2 = min(-log10(max(p2, 1e-12)), 8)
        gen double y1 = pos - 0.18
        gen double y2 = pos + 0.18
        if (!`nl') replace y1 = pos
        local yl ""
        forvalues r = 1/`R' {
            local l = lab[`r']
            local yl `"`yl' `r' "`l'""'
        }
        summarize v1, meanonly
        local mx = max(r(max), 2.2)
        if (`nl') {
            summarize v2, meanonly
            local mx = max(`mx', r(max))
        }
    }
    local c5 = -log10(0.05)
    local c10 = -log10(0.10)
    local c1 = -log10(0.01)
    local ytop = `R' + 0.6
    local p2l ""
    local lg "legend(off)"
    if (`nl') {
        local p2l "(bar v2 y2, horizontal barwidth(0.32) color(maroon%80) lwidth(none))"
        local lg `"legend(order(1 "regime 1 (G = 0)" 2 "regime 2 (G = 1)") rows(1) size(small) pos(6) region(lcolor(white)))"'
    }
    local bw = cond(`nl', 0.32, 0.6)
    twoway (bar v1 y1, horizontal barwidth(`bw') color(navy%80) lwidth(none)) `p2l', ///
        xline(`c10', lcolor(gs10) lpattern(shortdash)) xline(`c5', lcolor(maroon) lpattern(dash)) ///
        xline(`c1', lcolor(gs6) lpattern(longdash)) ///
        yscale(reverse range(0.4 `ytop')) ylabel(`yl', angle(0) nogrid labsize(small)) ytitle("") ///
        xscale(range(0 `mx')) xlabel(#6, labsize(small)) ///
        xtitle("-log{sub:10}(p) of the Wald test (right = stronger evidence)") ///
        title("Regime-wise Granger causality", size(medium)) `lg' ///
        note("Vertical lines: 10% (dotted), 5% (dashed), 1% (long dash). SR: short run (lags of the cause);" "ECT: long run; ECT, x: joint. Bars capped at p = 1e-8.", size(vsmall)) ///
        graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ///
        name(`name', replace) nodraw
    restore
end

// ---------------------------------------------------------------------------
// linearity tests: LM_F (k = 1) by candidate and equation
program define _xcvp_linearity
    syntax, st(string) name(string) lev(real) dash(integer)
    tempname L
    matrix `L' = e(lintest)
    local K = e(K)
    local nc = rowsof(`L') / `K'
    local q0 = colsof(e(b_lin)) / `K'
    local df2 = e(N) - e(N_g) - 2 * `q0'
    local cv = invFtail(`q0', `df2', 0.05)
    local vars "`e(depvars)'"
    local sl `"`e(slabels)'"'
    local sel "`e(q)'"
    preserve
    quietly {
        clear
        set obs `=`nc' * `K''
        gen double F = .
        gen double pos = .
        gen byte eq = .
        gen byte chosen = 0
        local r 0
        local yl ""
        forvalues c = 1/`nc' {
            local s : word `c' of `sl'
            local yl `"`yl' `c' "`s'""'
            forvalues l = 1/`K' {
                local ++r
                replace F = `L'[`r', 1] in `r'
                replace eq = `l' in `r'
                replace pos = `c' + (`l' - (`K' + 1) / 2) * 0.8 / `K' in `r'
                if ("`s'" == "`sel'") replace chosen = 1 in `r'
            }
        }
    }
    local plots ""
    local lo ""
    local cols "navy maroon forest_green dkorange purple teal"
    forvalues l = 1/`K' {
        local co : word `=mod(`l' - 1, 6) + 1' of `cols'
        local v : word `l' of `vars'
        local plots "`plots' (bar F pos if eq == `l', horizontal barwidth(`=0.8 / `K'') color(`co'%80) lwidth(none))"
        local lo `"`lo' `l' "D.`v'""'
    }
    local ytop = `nc' + 0.6
    local cvs : di %5.2f `cv'
    twoway `plots', xline(`cv', lcolor(gs6) lpattern(dash)) ///
        yscale(reverse range(0.4 `ytop')) ylabel(`yl', angle(0) nogrid labsize(small)) ytitle("") ///
        xtitle("LM{sub:F} statistic (Taylor order k = 1)") ///
        title("Linearity tests by transition variable", size(medium)) ///
        legend(order(`lo') rows(1) size(small) pos(6) region(lcolor(white))) ///
        note("Dashed: 5% critical value F(`q0', `df2') = `=trim("`cvs'")'. Selected: `sel' (largest LM{sub:F}).", size(vsmall)) ///
        graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ///
        xlabel(, labsize(small)) name(`name', replace) nodraw
    restore
end
