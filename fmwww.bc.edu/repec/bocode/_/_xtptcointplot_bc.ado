*! _xtptcointplot_bc 1.0.0  03dec2026
*! Graphs after xtptcoint urt, method(bc) (Beyaert and Camacho 2008)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   transition  transition variable z_t-1 over time, threshold lambda and the
*               periods of regime I shaded (BC Figures 1-3, lower panels)
*   grid        grid-FGLS criterion s2(lambda) for the selected (m, d)
*   dist        bootstrap distributions of LR, t_I, t_II, R2, Phi_b, Phi_c
*   units       rho_I and rho_II by unit with 95% intervals
*   series      the series by unit with regime I shaded
*   all         dashboard

program define _xtptcointplot_bc
    version 14.0
    syntax [anything], STAT(name) UNIT(name) PROF(name) REG(name) LAMBDA(real) ///
        D(integer) MLAB(string) CSDM(integer) [BU(name) BR(name) BF(name)      ///
        UNITS(string asis) DEPVAR(string) IVAR(string) TVAR(string)           ///
        NAME(string) EXPort(string) WIDth(integer 3000) noDRAW]

    if ("`anything'" == "") local anything "all"
    local valid "transition grid dist units series all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after method(bc): `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "transition grid units"
        if ("`br'" != "") local types "`types' dist"
        local dash 1
    }
    local st "graphregion(color(white) margin(small)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_bc_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        local made 1
        if ("`t'" == "transition") _xbcp_trans, reg(`reg') lambda(`lambda') d(`d') mlab(`mlab') st(`st') name(`nm')
        if ("`t'" == "grid") _xbcp_grid, prof(`prof') lambda(`lambda') d(`d') mlab(`mlab') st(`st') name(`nm')
        if ("`t'" == "units") _xbcp_units, unit(`unit') units(`units') csdm(`csdm') st(`st') name(`nm')
        if ("`t'" == "dist") {
            if ("`br'" == "") {
                di as txt "(dist: no bootstrap distribution; rerun with reps() > 0)"
                local made 0
            }
            else {
                local one ""
                if (`dash') local one "single"
                _xbcp_dist, stat(`stat') bu(`bu') br(`br') bf(`bf') st(`st') name(`nm') `one'
            }
        }
        if ("`t'" == "series") {
            capture confirm variable `depvar' `ivar' `tvar'
            if (_rc | "`depvar'" == "") {
                di as txt "(series: the data used by xtptcoint urt are not in memory)"
                local made 0
            }
            else _xbcp_series, reg(`reg') depvar(`depvar') ivar(`ivar') tvar(`tvar') csdm(`csdm') st(`st') name(`nm')
        }
        if (`made') {
            local gl "`gl' `nm'"
            if (`dash' == 0) {
                if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
                if (`"`export'"' != "") _xbcp_export `nm' `"`export'"' `width'
            }
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("Beyaert-Camacho (2008) panel TAR unit-root test", size(medsmall)) ///
            xsize(12) ysize(8) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xbcp_export `dn' `"`export'"' `width'
    }
end

program define _xbcp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

* ------------------------------------------------------------ transition
program define _xbcp_trans
    syntax, reg(name) lambda(real) d(integer) mlab(string) st(string asis) name(string)
    tempname R
    matrix `R' = `reg'
    preserve
    quietly {
        clear
        svmat double `R', name(rg)
        rename (rg1 rg2 rg3) (time z regI)
        summarize z, meanonly
        local lo = min(r(min), `lambda')
        local hi = max(r(max), `lambda')
        local pad = 0.05 * (`hi' - `lo' + 1e-8)
        local lo = `lo' - `pad'
        local hi = `hi' + `pad'
        gen double top = `hi' if regI == 1
        local bw = 1
        if (_N > 1) local bw = time[2] - time[1]
        summarize regI, meanonly
        local fr : di %4.1f 100 * r(mean)
        local lf : di %6.3f `lambda'
        local ml = subinstr("`mlab'", "_", " ", .)
        twoway (bar top time, base(`lo') barwidth(`bw') color(navy%12) lwidth(none)) ///
               (line z time, lcolor(navy) lwidth(medthick)) ///
               (scatter z time if regI == 1, msymbol(O) mcolor(navy) msize(small)) ///
               (scatter z time if regI == 0, msymbol(Oh) mcolor(gs7) msize(small)), ///
            yline(`lambda', lcolor(maroon) lpattern(dash) lwidth(medthick)) `st' ///
            yscale(range(`lo' `hi')) ///
            ytitle("z{sub:t-1} = g{sub:m,t-1} - g{sub:m,t-1-d}") xtitle("") ///
            title("Transition variable: `ml', d = `d'", size(medsmall)) ///
            legend(order(1 "regime I (z < {&lambda})" 3 "regime I obs." 4 "regime II obs.") ///
                rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Dashed: threshold {&lambda} = `lf'. Regime I: `fr'% of the periods (BC eq. 2).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ------------------------------------------------------------ grid
program define _xbcp_grid
    syntax, prof(name) lambda(real) d(integer) mlab(string) st(string asis) name(string)
    tempname P
    matrix `P' = `prof'
    preserve
    quietly {
        clear
        svmat double `P', name(pr)
        rename (pr1 pr2 pr3) (lam fr s2)
        summarize s2, meanonly
        local smin = r(min)
        summarize lam, meanonly
        local la = r(min)
        local lb = r(max)
        local lf : di %6.3f `lambda'
        local ml = subinstr("`mlab'", "_", " ", .)
        twoway (line s2 lam, lcolor(navy) lwidth(medthick) connect(J)) ///
               (scatteri `smin' `lambda', msymbol(D) mcolor(maroon) msize(medium)), ///
            xline(`lambda', lcolor(maroon) lpattern(dash)) `st' ///
            ytitle("weighted SSR s{sup:2}({&lambda})") xtitle("threshold {&lambda}") ///
            title("Grid-FGLS criterion (`ml', d = `d')", size(medsmall)) legend(off) ///
            note("Minimum at {&lambda} = `lf'. Admissible range from the trimming: [`: di %5.3f `la'', `: di %5.3f `lb''].", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ------------------------------------------------------------ units
program define _xbcp_units
    syntax, unit(name) units(string asis) csdm(integer) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        gen int id0 = _n
        gen str20 lab = ""
        forvalues i = 1/`N' {
            local w : word `i' of `units'
            replace lab = subinstr("`w'", "_", " ", .) in `i'
        }
        // 95% intervals from the GLS t ratios
        gen double se1 = abs(u1 / u2)
        gen double se2 = abs(u3 / u4)
        gen double l1 = u1 - 1.96 * se1
        gen double h1 = u1 + 1.96 * se1
        gen double l2 = u3 - 1.96 * se2
        gen double h2 = u3 + 1.96 * se2
        gsort -u3
        gen double pos = _n
        gen double p1 = pos - 0.15
        gen double p2 = pos + 0.15
        local ylab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local ylab `"`ylab' `i' "`li'""'
        }
        local ytop = `N' + 0.5
        local ls = cond(`N' > 20, "vsmall", "small")
        local lab0 "rho"
        if (`csdm') local lab0 "speed of convergence rho"
        twoway (rcap l1 h1 p1, horizontal lcolor(navy%60)) ///
               (scatter p1 u1, msymbol(O) mcolor(navy)) ///
               (rcap l2 h2 p2, horizontal lcolor(maroon%60)) ///
               (scatter p2 u3, msymbol(D) mcolor(maroon)), ///
            xline(0, lcolor(gs8) lpattern(dash)) `st' ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            ytitle("") xtitle("`lab0' (dg on g{sub:t-1})") ///
            title("Regime coefficients by unit", size(medsmall)) ///
            legend(order(2 "regime I" 4 "regime II") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("95% intervals from the FGLS standard errors. rho < 0: mean reversion; rho = 0: unit root.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ------------------------------------------------------------ dist
program define _xbcp_dist
    syntax, stat(name) bu(name) br(name) bf(name) st(string asis) name(string) [single]
    tempname S A B C
    matrix `S' = `stat'
    matrix `A' = `bu'
    matrix `B' = `br'
    matrix `C' = `bf'
    local oLR = `S'[1, 1]
    local otI = `S'[1, 2]
    local otII = `S'[1, 3]
    local oR2 = `S'[1, 4]
    local oPb = `S'[1, 6]
    local oPc = `S'[1, 7]
    preserve
    quietly {
        clear
        svmat double `B', name(br)
        local nb = _N
        if ("`single'" != "") {
            // dashboard: R2 only
            local of : di %6.3f `oR2'
            _pctile br4, p(95)
            local q = r(r1)
            _xbcp_xl br4 `oR2'
            local xl "`r(xl)'"
            twoway (histogram br4, color(navy%25) lcolor(navy%40) bin(30)) ///
                   (kdensity br4, lcolor(navy) lwidth(medthick)), ///
                xline(`oR2', lcolor(maroon) lwidth(thick)) xline(`q', lpattern(dash) lcolor(gs6)) ///
                `st' `xl' legend(off) ytitle("Density") ///
                xtitle("R2 = t{sub:I}{sup:2} + t{sub:II}{sup:2}") ///
                title("Bootstrap distribution of R2 (H0: r{sub:I} = r{sub:II} = 0)", size(medsmall)) ///
                note("Maroon: observed (`of'). Dashed: bootstrap 95% quantile. B = `nb'.", size(vsmall)) ///
                name(`name', replace) nodraw
        }
        else {
            local gl ""
            local k 0
            foreach v in 2 3 4 {
                local ++k
                local o = cond(`v' == 2, `otI', cond(`v' == 3, `otII', `oR2'))
                local tl = cond(`v' == 2, "t{sub:I} (regime I)", cond(`v' == 3, "t{sub:II} (regime II)", "R2 (both regimes)"))
                local pp = cond(`v' == 4, 95, 5)
                _pctile br`v', p(`pp')
                local q = r(r1)
                _xbcp_xl br`v' `o'
                local xl "`r(xl)'"
                twoway (histogram br`v', color(navy%25) lcolor(navy%40) bin(25)) ///
                       (kdensity br`v', lcolor(navy) lwidth(medthick)), ///
                    xline(`o', lcolor(maroon) lwidth(thick)) xline(`q', lpattern(dash) lcolor(gs6)) ///
                    `st' `xl' legend(off) ytitle("") xtitle("") ///
                    title("`tl'", size(medsmall)) name(_bcd`k', replace) nodraw
                local gl "`gl' _bcd`k'"
            }
            // linearity: unrestricted and restricted bootstrap
            tempfile f1
            save `f1'
            clear
            svmat double `A', name(bu)
            gen byte src = 1
            rename bu1 lr
            tempfile f2
            save `f2'
            use `f1', clear
            keep br1
            rename br1 lr
            gen byte src = 2
            append using `f2'
            _xbcp_xl lr `oLR'
            local xl "`r(xl)'"
            twoway (kdensity lr if src == 1, lcolor(navy) lwidth(medthick)) ///
                   (kdensity lr if src == 2, lcolor(dkorange) lwidth(medthick) lpattern(dash)), ///
                xline(`oLR', lcolor(maroon) lwidth(thick)) `st' `xl' ///
                ytitle("") xtitle("") title("LR linearity test", size(medsmall)) ///
                legend(order(1 "unrestricted" 2 "restricted") rows(1) size(vsmall) pos(6) region(lcolor(white))) ///
                name(_bcd4, replace) nodraw
            local gl "_bcd4 `gl'"
            // Phi_b and Phi_c
            clear
            svmat double `C', name(bf)
            local k 4
            foreach v in 2 3 {
                local ++k
                local o = cond(`v' == 2, `oPb', `oPc')
                local tl = cond(`v' == 2, "{&Phi}{sub:b} (constants, regime I)", "{&Phi}{sub:c} (constants, regime II)")
                _pctile bf`v', p(95)
                local q = r(r1)
                _xbcp_xl bf`v' `o'
                local xl "`r(xl)'"
                twoway (histogram bf`v', color(navy%25) lcolor(navy%40) bin(25)) ///
                       (kdensity bf`v', lcolor(navy) lwidth(medthick)), ///
                    xline(`o', lcolor(maroon) lwidth(thick)) xline(`q', lpattern(dash) lcolor(gs6)) ///
                    `st' `xl' legend(off) ytitle("") xtitle("") ///
                    title("`tl'", size(medsmall)) name(_bcd`k', replace) nodraw
                local gl "`gl' _bcd`k'"
            }
            graph combine `gl', cols(3) graphregion(color(white)) ///
                title("Bootstrap distributions (B = `nb')", size(medsmall)) ///
                note("Maroon: observed statistic. Dashed: bootstrap critical value at 5% (left tail for t, right tail otherwise).", size(vsmall)) ///
                name(`name', replace) xsize(12) ysize(7) nodraw
            graph drop `gl'
        }
    }
    restore
end

* ------------------------------------------------------------ x axis
* nice x labels over the bootstrap draws and the observed statistic
program define _xbcp_xl, rclass
    args v o
    quietly summarize `v'
    local lo = min(r(min), `o')
    local hi = max(r(max), `o')
    local pad = 0.04 * (`hi' - `lo')
    local lo = `lo' - `pad'
    local hi = `hi' + `pad'
    _natscale `lo' `hi' 5
    return local xl "xscale(range(`lo' `hi')) xlabel(`r(min)'(`r(delta)')`r(max)', labsize(small))"
end

* ------------------------------------------------------------ series
program define _xbcp_series
    syntax, reg(name) depvar(string) ivar(string) tvar(string) csdm(integer) st(string asis) name(string)
    tempname R
    matrix `R' = `reg'
    preserve
    quietly {
        keep `ivar' `tvar' `depvar'
        drop if missing(`depvar')
        tempvar yy
        if (`csdm') {
            bysort `tvar': egen double `yy' = mean(`depvar')
            replace `yy' = `depvar' - `yy'
        }
        else gen double `yy' = `depvar'
        tempfile main
        save `main'
        clear
        svmat double `R', name(rg)
        rename (rg1 rg3) (`tvar' regI)
        keep `tvar' regI
        tempfile rr
        save `rr'
        use `main', clear
        merge m:1 `tvar' using `rr', nogenerate keep(master match)
        summarize `yy', meanonly
        local lo = r(min)
        local hi = r(max)
        gen double top = `hi' if regI == 1
        sort `ivar' `tvar'
        local bw = 1
        by `ivar': gen double _dt = `tvar' - `tvar'[_n - 1]
        summarize _dt, meanonly
        if (r(N) > 0) local bw = r(min)
        local yt "`depvar'"
        if (`csdm') local yt "g{sub:it} = y{sub:it} - mean{sub:j} y{sub:jt}"
        twoway (bar top `tvar', base(`lo') barwidth(`bw') color(navy%12) lwidth(none)) ///
               (line `yy' `tvar', lcolor(navy) lwidth(medthin)), ///
            by(`ivar', note("") graphregion(color(white)) ///
                title("Series by unit, regime I shaded", size(medsmall)) legend(pos(6))) ///
            ytitle("`yt'") xtitle("") ///
            legend(order(1 "regime I" 2 "series") rows(1) size(small) region(lcolor(white))) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
    }
    restore
end
