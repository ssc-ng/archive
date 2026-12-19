*! mardlplot 1.0.1  17dec2026
*! Graphs after mardl
*! Author: Merwan Roudane  merwanroudane920@gmail.com  github.com/merwanroudane
program define mardlplot
    version 17.0
    if ("`e(cmd)'" != "mardl") error 301
    syntax [anything(name=types)] [, Window(integer 0) STEP(integer 1)      ///
        MULT(numlist >0 sort) VARiable(name) Level(cilevel)                 ///
        NAME(string) EXPort(string) WIDth(integer 2000) ]
    local known fit density weights coef ecm compare bandwidth roll
    if ("`types'" == "") local types fit
    local dash 0
    if ("`types'" == "all") {
        local types fit density weights coef ecm compare
        local dash 1
    }
    foreach t of local types {
        local isok : list t in known
        if (!`isok') {
            di as err "unknown plot type: `t'"
            di as err "choose from: `known' all"
            exit 198
        }
    }
    local nt : word count `types'
    local xl "`e(indepvars)'"
    if ("`variable'" == "") local variable : word 1 of `xl'
    local vpos : list posof "`variable'" in xl
    if (`vpos' == 0) {
        di as err "variable() must be one of: `xl'"
        exit 198
    }
    local hasroll : list posof "roll" in types
    if (`hasroll' & `window' == 0) {
        di as err "mardlplot roll needs window(#)"
        exit 198
    }
    local ext
    if ("`export'" != "") {
        local dot = strrpos("`export'", ".")
        if (`dot' > 0) local ext = lower(substr("`export'", `dot', .))
        if (!inlist("`ext'", ".png", ".pdf", ".eps", ".svg", ".tif")) {
            di as err "export() needs a file name ending in .png, .pdf, .eps, .svg or .tif"
            exit 198
        }
        local stub = substr("`export'", 1, `dot'-1)
    }
    if ("`name'" == "") local name mardl
    local draw
    if (`dash') local draw nodraw
    local made
    foreach t of local types {
        local g `name'_`t'
        if (`nt' == 1) local g `name'
        if ("`t'" == "fit")       _mardlg_fit, name(`g') `draw'
        if ("`t'" == "density")   _mardlg_density, name(`g') `draw'
        if ("`t'" == "weights")   _mardlg_weights, name(`g') `draw'
        if ("`t'" == "coef")      _mardlg_coef, name(`g') level(`level') `draw'
        if ("`t'" == "ecm")       _mardlg_ecm, name(`g') `draw'
        if ("`t'" == "compare")   _mardlg_compare, name(`g') `draw'
        if ("`t'" == "bandwidth") _mardlg_bw, name(`g') mult(`mult') vpos(`vpos') vname(`variable') level(`level')
        if ("`t'" == "roll")      _mardlg_roll, name(`g') window(`window') step(`step') vpos(`vpos') vname(`variable') level(`level')
        local made `made' `g'
    }
    if (`dash') {
        graph combine `made', cols(2) name(`name', replace) ysize(9) xsize(9)  ///
            graphregion(color(white)) imargin(small) iscale(.42)
        foreach g of local made {
            capture graph drop `g'
        }
        local made `name'
    }
    if ("`export'" != "") {
        local nm : word count `made'
        local i 0
        foreach g of local made {
            local i = `i' + 1
            local fn "`stub'`ext'"
            if (`nm' > 1) {
                local ty : word `i' of `types'
                local fn "`stub'_`ty'`ext'"
            }
            graph display `g'
            local w
            if (inlist("`ext'", ".png", ".tif")) local w width(`width')
            graph export "`fn'", name(`g') replace `w'
        }
    }
end

* time-axis labels: month and year for daily dates, the variable's format otherwise
program define _mardlg_xlab, sclass
    version 17.0
    local f : format `e(timevar)'
    if (substr("`f'",1,3) == "%td") local f "%tdMon_CCYY"
    sreturn local xlb "xlabel(#4, labsize(small) format(`f'))"
end

program define _mardlg_fit
    version 17.0
    syntax , name(string) [ nodraw ]
    tempvar f
    qui predict double `f' if e(sample), xb
    local y "`e(depvar)'"
    local tv "`e(timevar)'"
    _mardlg_xlab
    local xlb `"`s(xlb)'"'
    twoway (line `y' `tv' if e(sample), lcolor(gs10) lwidth(medthin))          ///
        (line `f' `tv' if e(sample), lcolor(navy) lwidth(medium)),             ///
        legend(order(1 "Actual" 2 "MARDL fitted") rows(1) position(6) region(lstyle(none)) size(small)) ///
        title("Actual and modal fitted values", size(medium) color(black))     ///
        ytitle("`y'", margin(r=2)) xtitle("") `xlb' ylabel(#5, angle(0) labsize(small) glcolor(gs15))            ///
        graphregion(color(white) margin(r=6)) plotregion(color(white)) name(`name', replace) `draw'
end

program define _mardlg_density
    version 17.0
    syntax , name(string) [ nodraw ]
    tempvar u x d
    qui predict double `u' if e(sample), residuals
    local hp = e(hpilot)
    local mn = e(umean)
    local md = e(umedian)
    preserve
    if (_N < 400) qui set obs 400
    qui su `u'
    local lo = r(min) - 2*`hp'
    local hi = r(max) + 2*`hp'
    qui gen double `x' = `lo' + (_n-1)*(`hi'-`lo')/399 in 1/400
    qui kdensity `u', at(`x') generate(`d') kernel(gaussian) bwidth(`hp') nograph
    qui su `d', meanonly
    local top = 1.05*r(max)
    twoway (area `d' `x', sort color(navy*.25) lcolor(navy))                   ///
        (scatteri 0 0 `top' 0, recast(line) lcolor(cranberry) lwidth(medthick)) ///
        (scatteri 0 `md' `top' `md', recast(line) lcolor(gs6) lpattern(dash))  ///
        (scatteri 0 `mn' `top' `mn', recast(line) lcolor(gs6) lpattern(dot) lwidth(thick)), ///
        legend(order(2 "Mode (0)" 3 "Median" 4 "Mean") rows(1) position(6) region(lstyle(none)) size(small)) ///
        title("Density of the modal residuals", size(medium) color(black))     ///
        ytitle("Density", margin(r=2)) xtitle("Residual", size(small)) xlabel(#6, labsize(small)) ylabel(#5, angle(0) labsize(small) glcolor(gs15)) ///
        graphregion(color(white) margin(r=6)) plotregion(color(white)) name(`name', replace) `draw'
    restore
end

program define _mardlg_weights
    version 17.0
    syntax , name(string) [ nodraw ]
    tempvar w z
    qui predict double `w' if e(sample), weights
    qui gen byte `z' = 0
    local tv "`e(timevar)'"
    _mardlg_xlab
    local xlb `"`s(xlb)'"'
    twoway (rspike `z' `w' `tv' if e(sample) & `w' >= .05, lcolor(navy*.6) lwidth(vthin)) ///
        (scatter `w' `tv' if e(sample) & `w' < .05, msymbol(o) msize(vsmall) mcolor(cranberry)), ///
        legend(order(1 "Weight" 2 "Weight < 0.05") rows(1) position(6) region(lstyle(none)) size(small)) ///
        title("Modal EM weights", size(medium) color(black))                   ///
        ytitle("Relative weight", margin(r=2)) xtitle("") `xlb' ylabel(0(.25)1, angle(0) labsize(small) glcolor(gs15)) ///
        graphregion(color(white) margin(r=6)) plotregion(color(white)) name(`name', replace) `draw'
end

program define _mardlg_ecm
    version 17.0
    syntax , name(string) [ nodraw ]
    tempvar e
    qui predict double `e' if e(sample), ec
    qui su `e', meanonly
    local m = r(mean)
    local tv "`e(timevar)'"
    _mardlg_xlab
    local xlb `"`s(xlb)'"'
    twoway (line `e' `tv' if e(sample), lcolor(navy) lwidth(medthin)),         ///
        yline(`m', lcolor(cranberry) lpattern(dash)) legend(off)               ///
        title("Deviation from the long-run relation", size(medium) color(black)) ///
        ytitle("y - x'{&beta}") xtitle("") `xlb' ylabel(#5, angle(0) labsize(small) glcolor(gs15))  ///
        graphregion(color(white) margin(r=6)) plotregion(color(white)) name(`name', replace) `draw'
end

program define _mardlg_coef
    version 17.0
    syntax , name(string) [ level(cilevel) nodraw ]
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local c = colsof(`b') - 1
    local nm : colnames `b'
    local eq : coleq `b'
    local z = invnormal((100+`level')/200)
    local lab
    local ymax = `c' + .5
    preserve
    clear
    qui set obs `c'
    qui gen double b = .
    qui gen double lo = .
    qui gen double hi = .
    qui gen y = `c' + 1 - _n
    qui gen byte grp = 1
    forvalues i = 1/`c' {
        qui replace b  = `b'[1,`i'] in `i'
        qui replace lo = b - `z'*sqrt(`V'[`i',`i']) in `i'
        qui replace hi = b + `z'*sqrt(`V'[`i',`i']) in `i'
        local e : word `i' of `eq'
        if ("`e'" == "LR") qui replace grp = 2 in `i'
        if ("`e'" == "SR") qui replace grp = 3 in `i'
        local a : word `i' of `nm'
        local yy = `c' + 1 - `i'
        local lab `"`lab' `yy' "`a'""'
    }
    twoway (rcap lo hi y if grp==1, horizontal lcolor(cranberry))              ///
        (rcap lo hi y if grp==2, horizontal lcolor(navy))                      ///
        (rcap lo hi y if grp==3, horizontal lcolor(gs7))                       ///
        (scatter y b if grp==1, mcolor(cranberry) msymbol(O))                  ///
        (scatter y b if grp==2, mcolor(navy) msymbol(D))                       ///
        (scatter y b if grp==3, mcolor(gs7) msymbol(S)),                       ///
        xline(0, lcolor(gs10) lpattern(dash))                                  ///
        ylabel(`lab', angle(0) labsize(small) glcolor(gs15)) yscale(range(.5 `ymax')) ///
        legend(order(4 "Adjustment" 5 "Long run" 6 "Short run") rows(1) position(6) region(lstyle(none)) size(small)) ///
        title("Estimates and `level'% confidence intervals", size(medium) color(black)) ///
        ytitle("") xtitle("") xlabel(#6, labsize(small))                       ///
        graphregion(color(white) margin(r=6)) plotregion(color(white))         ///
        name(`name', replace) `draw'
    restore
end

program define _mardlg_compare
    version 17.0
    syntax , name(string) [ nodraw ]
    local y "`e(depvar)'"
    local tv "`e(timevar)'"
    tempname s
    preserve
    qui estat compare, generate(`s')
    _mardlg_xlab
    local xlb `"`s(xlb)'"'
    twoway (line `y' `tv' if e(sample), lcolor(gs11) lwidth(medthick))         ///
        (line `s'_ardl `tv' if e(sample), lcolor(dkgreen) lpattern(shortdash)) ///
        (line `s'_qardl `tv' if e(sample), lcolor(orange) lpattern(dash))      ///
        (line `s'_mardl `tv' if e(sample), lcolor(navy)),                      ///
        legend(order(1 "Actual" 2 "ARDL" 3 "QARDL(0.5)" 4 "MARDL") rows(1) position(6) region(lstyle(none)) size(small)) ///
        title("Mean, median and mode fits", size(medium) color(black))         ///
        ytitle("`y'", margin(r=2)) xtitle("") `xlb' ylabel(#5, angle(0) labsize(small) glcolor(gs15))            ///
        graphregion(color(white) margin(r=6)) plotregion(color(white)) name(`name', replace) `draw'
    restore
end

* one panel with a confidence band, from variables in memory
program define _mardlg_band
    version 17.0
    syntax , b(string) se(string) x(string) title(string) name(string) ///
        level(string) [ xtitle(string) xline(string) fmt(string) ]
    local z = invnormal((100+`level')/200)
    tempvar lo hi
    qui gen double `lo' = `b' - `z'*`se'
    qui gen double `hi' = `b' + `z'*`se'
    local xl
    if ("`xline'" != "") local xl xline(`xline', lcolor(cranberry) lpattern(dash))
    local xlb xlabel(#5, labsize(small))
    if ("`fmt'" != "") local xlb xlabel(#4, labsize(small) format(`fmt'))
    twoway (rarea `lo' `hi' `x', sort color(navy*.2) lwidth(none))             ///
        (line `b' `x', sort lcolor(navy) lwidth(medthick)),                    ///
        legend(off) `xl' `xlb' title("`title'", size(medium) color(black))     ///
        ytitle("") xtitle("`xtitle'", size(small)) ylabel(#5, angle(0) labsize(small) glcolor(gs15)) ///
        graphregion(color(white) margin(r=6)) plotregion(color(white)) name(`name', replace) nodraw
end

* four panels: adjustment, long run, sum of lagged D.y, sum of D.x (Figure 3)
program define _mardlg_four
    version 17.0
    syntax , vpos(integer) vname(string) name(string) level(string) x(string)  ///
        title(string) [ xtitle(string) xline(string) fmt(string) ]
    local y "`e(depvar)'"
    local k = e(k)
    local c1 5
    local c2 = 5 + `vpos'
    local c3 = 6 + `k'
    local c4 = 6 + `k' + `vpos'
    local off = 2 + 2*`k'
    local t1 "Adjustment, L.`y'"
    local t2 "Long run, `vname'"
    local t3 "Sum of lagged D.`y'"
    local t4 "Sum of D.`vname'"
    local gl
    forvalues i = 1/4 {
        if (`i' == 3 & e(p) == 1) continue
        local s = `c`i'' + `off'
        _mardlg_band, b(v`c`i'') se(v`s') x(`x') title("`t`i''") name(_mardl_g`i') ///
            level(`level') xtitle("`xtitle'") xline(`xline') fmt(`fmt')
        local gl `gl' _mardl_g`i'
    }
    graph combine `gl', cols(2) name(`name', replace) graphregion(color(white)) ///
        title("`title'", size(medium) color(black)) imargin(small)
    graph drop `gl'
end

program define _mardlg_bw
    version 17.0
    syntax , name(string) vpos(integer) vname(string) level(string) [ mult(string) ]
    if ("`mult'" == "") qui numlist "0.8(0.1)3"
    else                qui numlist "`mult'"
    local mult `r(numlist)'
    tempname R
    qui estat bandwidth, mult(`mult')
    matrix `R' = r(table)
    preserve
    clear
    qui svmat double `R', name(v)
    _mardlg_four, vpos(`vpos') vname(`vname') name(`name') level(`level') x(v1) ///
        title("Bandwidth sensitivity") xtitle("bandwidth constant c") xline(1.6)
    restore
end

program define _mardlg_roll
    version 17.0
    syntax , name(string) window(integer) step(integer) vpos(integer) vname(string) level(string)
    tempname R
    qui estat roll, window(`window') step(`step')
    matrix `R' = r(table)
    local fmt : format `e(timevar)'
    if (substr("`fmt'",1,3) == "%td") local fmt "%tdMon_CCYY"
    preserve
    clear
    qui svmat double `R', name(v)
    format v3 `fmt'
    _mardlg_four, vpos(`vpos') vname(`vname') name(`name') level(`level') x(v3) ///
        title("Rolling MARDL estimates, window = `window'") xtitle("end of window") fmt(`fmt')
    restore
end
