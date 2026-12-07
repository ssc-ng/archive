*! _xtptcointplot_ps 1.0.0  03dec2026
*! Graphs after xtptcoint urt, method(plstar) (Sandberg 2016)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   series     the panel in one frame (as Sandberg Fig. 1)
*   units      t^a_i and the linear ADF t_i by unit, with 5% critical values
*   compare    t_ADF against t^a_i: the four-quadrant reading of Sandberg
*              footnote 2 (rejection by t^a_i only points to structural change)
*   linearity  the three linearity F tests by unit (Table 5, footnote 14)
*   dist       null distribution of Z3: N(0,1) and, if run, the bootstrap
*   all        dashboard

program define _xtptcointplot_ps
    version 14.0
    syntax [anything], UNIT(name) Y(name) Z3(real) TR(integer) T0(real) DELta(real) ///
        TF(string) [BOOT(name) BQ(name) UNITS(string asis) DEPVAR(string)            ///
        NAME(string) EXPort(string) WIDth(integer 3000) noDRAW]

    if ("`anything'" == "") local anything "all"
    local valid "series units compare linearity dist all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after method(plstar): `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "series compare linearity dist"
        local dash 1
    }
    local st "graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_ps_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        if ("`t'" == "series") {
            _xpsp_series, y(`y') units(`units') t0(`t0') delta(`delta') tf(`tf') ///
                depvar(`depvar') st(`st') name(`nm')
        }
        if ("`t'" == "units") _xpsp_units, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "compare") _xpsp_compare, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "linearity") _xpsp_lin, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "dist") {
            local gb ""
            if ("`boot'" != "") local gb "boot(`boot') bq(`bq')"
            _xpsp_dist, z3(`z3') `gb' st(`st') name(`nm')
        }
        local gl "`gl' `nm'"
        if (`dash' == 0) {
            if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
            if (`"`export'"' != "") _xpsp_export `nm' `"`export'"' `width'
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        local ml "PLSTAR, model {&mu}"
        if (`tr') local ml "PLSTART, model {&tau}"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("Sandberg (2016) panel unit-root test (`ml')", size(medsmall)) ///
            xsize(12) ysize(8.5) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xpsp_export `dn' `"`export'"' `width'
    }
end

program define _xpsp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

program define _xpsp_labs
    syntax, n(integer) units(string asis)
    gen str20 lab = ""
    forvalues i = 1/`n' {
        local w : word `i' of `units'
        replace lab = subinstr("`w'", "_", " ", .) in `i'
    }
end

* ---------------------------------------------- series (Sandberg Fig. 1)
program define _xpsp_series
    syntax, y(name) units(string asis) t0(real) delta(real) tf(string) st(string asis) ///
        name(string) [depvar(string)]
    tempname Y
    matrix `Y' = `y'
    local N = colsof(`Y')
    preserve
    quietly {
        clear
        svmat double `Y', name(y)
        gen long k = _n
        gen double time = `t0' + (k - 1) * `delta'
        format time `tf'
        local yt "`depvar'"
        if ("`yt'" == "") local yt "y"
        if (`N' <= 8) {
            local cl "navy maroon forest_green dkorange teal purple gs6 cranberry"
            local lp "solid dash shortdash longdash dash_dot solid dash shortdash"
            local pl ""
            local lo ""
            forvalues i = 1/`N' {
                local c : word `i' of `cl'
                local p : word `i' of `lp'
                local w : word `i' of `units'
                local w = subinstr("`w'", "_", " ", .)
                local pl "`pl' (line y`i' time, lcolor(`c') lpattern(`p') lwidth(medthin))"
                local lo `"`lo' `i' "`w'""'
            }
            local lr = ceil(`N' / 4)
            twoway `pl', `st' ytitle("`yt'") xtitle("") xlabel(#6, labsize(small)) ///
                title("The panel", size(medsmall)) ///
                legend(order(`lo') rows(`lr') size(small) pos(6) region(lcolor(white))) ///
                name(`name', replace) nodraw
        }
        else {
            reshape long y, i(k) j(unit)
            capture label drop _xpspu
            forvalues i = 1/`N' {
                local w : word `i' of `units'
                local w = subinstr("`w'", "_", " ", .)
                label define _xpspu `i' "`w'", add
            }
            label values unit _xpspu
            local nt ""
            if (`N' > 30) {
                keep if unit <= 30
                local nt "First 30 units shown."
            }
            local cols = ceil(sqrt(min(`N', 30)))
            twoway (line y time, lcolor(navy) lwidth(thin)), ///
                by(unit, note("`nt'") graphregion(color(white)) cols(`cols') yrescale ///
                    title("The panel", size(medsmall))) ///
                ytitle("`yt'") xtitle("") ylabel(#3, angle(0) nogrid labsize(vsmall)) ///
                xlabel(#3, labsize(vsmall)) subtitle(, size(small) fcolor(gs15) lcolor(white)) ///
                name(`name', replace) nodraw
        }
    }
    restore
end

* ---------------------------------------------- units
program define _xpsp_units
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xpsp_labs, n(`N') units(`units')
        gen byte r1 = (u4 <= 0.05 & !missing(u4)) | (missing(u4) & u3 <= u5)
        gen byte r2 = u6 <= u13
        gsort -u3
        gen double pos = _n
        gen double p1 = pos - 0.13
        gen double p2 = pos + 0.13
        local ylab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local ylab `"`ylab' `i' "`li'""'
        }
        local ytop = `N' + 0.5
        local ls "small"
        if (`N' > 12) local ls "vsmall"
        if (`N' > 30) local ls "tiny"
        local cvp ""
        local lo `"1 "t{sup:a}{sub:i} (eq. 10/11)" 3 "Linear ADF t{sub:i}""'
        count if !missing(u5)
        if (r(N) > 0) {
            local cvp "(scatter p1 u5, msymbol(pipe) mcolor(navy) msize(large))"
            local lo `"`lo' 5 "5% critical values""'
        }
        twoway (scatter p1 u3 if r1, msymbol(O) mcolor(navy)) ///
               (scatter p1 u3 if !r1, msymbol(Oh) mcolor(navy)) ///
               (scatter p2 u6 if r2, msymbol(D) mcolor(dkorange) msize(small)) ///
               (scatter p2 u6 if !r2, msymbol(Dh) mcolor(dkorange) msize(small)) ///
               `cvp' (scatter p2 u13, msymbol(pipe) mcolor(dkorange) msize(large)), ///
            `st' ytitle("") xtitle("t ratio") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("Individual unit-root statistics", size(medsmall)) ///
            legend(order(`lo') rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Filled: rejects at 5%. Bars: 5% critical values (simulated for t{sup:a}{sub:i}, MacKinnon 2010 for ADF).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- compare (footnote 2)
program define _xpsp_compare
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xpsp_labs, n(`N') units(`units')
        summarize u13, meanonly
        local ca = r(mean)
        summarize u5, meanonly
        local cn = r(mean)
        local hasn = (r(N) > 0)
        if (!`hasn') {
            local cn = .
        }
        local ml ""
        if (`N' <= 20) local ml "mlabel(lab) mlabsize(vsmall) mlabcolor(gs5)"
        summarize u6, meanonly
        local xlo = min(r(min), `ca') - 0.4
        local xhi = max(r(max), `ca') + 0.4
        summarize u3, meanonly
        local ylo = r(min) - 0.4
        local yhi = r(max) + 0.4
        if (`hasn') {
            local ylo = min(`ylo', `cn' - 0.4)
            local yhi = max(`yhi', `cn' + 0.4)
        }
        * room for the quadrant labels above and below the points
        local ylo = `ylo' - 0.14 * (`yhi' - `ylo')
        local yhi = `yhi' + 0.14 * (`yhi' - `ylo')
        _natscale `xlo' `xhi' 6
        local xlo = min(`xlo', r(min))
        local xhi = max(`xhi', r(max))
        local xls "xlabel(`r(min)'(`r(delta)')`r(max)', labsize(small))"
        _natscale `ylo' `yhi' 6
        local yls "ylabel(`r(min)'(`r(delta)')`r(max)', angle(0) nogrid labsize(small))"
        local yl ""
        local tx ""
        if (`hasn') {
            local yl "yline(`cn', lcolor(navy) lpattern(dash))"
            local y1 = `ylo' + 0.04 * (`yhi' - `ylo')
            local y2 = `yhi' - 0.04 * (`yhi' - `ylo')
            local x1 = `xhi' - 0.01 * (`xhi' - `xlo')
            local x2 = `xlo' + 0.01 * (`xhi' - `xlo')
            local tx `"text(`y1' `x1' "Nonlinear only: structural change", place(w) size(vsmall) color(maroon))"'
            local tx `"`tx' text(`y1' `x2' "Both reject", place(e) size(vsmall) color(gs6))"'
            local tx `"`tx' text(`y2' `x1' "Neither rejects", place(w) size(vsmall) color(gs6))"'
            local tx `"`tx' text(`y2' `x2' "Linear only", place(e) size(vsmall) color(gs6))"'
        }
        twoway (scatter u3 u6, msymbol(O) mcolor(navy) `ml'), ///
            xline(`ca', lcolor(dkorange) lpattern(dash)) `yl' `tx' `st' ///
            xscale(range(`xlo' `xhi')) yscale(range(`ylo' `yhi')) `xls' `yls' ///
            xtitle("Linear ADF t{sub:i}") ytitle("t{sup:a}{sub:i}, LSTAR in time") ///
            title("Nonlinear against linear unit-root test", size(medsmall)) legend(off) ///
            note("Dashed: 5% critical values (navy: simulated for t{sup:a}{sub:i}; orange: MacKinnon 2010, mean over units).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- linearity F tests
program define _xpsp_lin
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xpsp_labs, n(`N') units(`units')
        gen double pos = _n
        gen double b1 = pos - 0.25
        gen double b2 = pos
        gen double b3 = pos + 0.25
        * -log10 p-values put the three tests (3 and 6 restrictions) on one scale
        gen double l1 = -log10(max(u8, 1e-12))
        gen double l2 = -log10(max(u10, 1e-12))
        gen double l3 = -log10(max(u12, 1e-12))
        local xlab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local xlab `"`xlab' `i' "`li'""'
        }
        local xa "angle(0)"
        if (`N' > 6) local xa "angle(45)"
        local ls "small"
        if (`N' > 12) local ls "vsmall"
        if (`N' > 30) local ls "tiny"
        local c5 = -log10(0.05)
        local c1 = -log10(0.01)
        local xr = `N' + 0.6
        twoway (bar l1 b1, barwidth(0.24) color(navy%80)) ///
               (bar l2 b2, barwidth(0.24) color(dkorange%80)) ///
               (bar l3 b3, barwidth(0.24) color(gs8)), ///
            yline(`c5', lcolor(maroon) lpattern(dash)) yline(`c1', lcolor(maroon) lpattern(shortdash)) ///
            `st' xlabel(`xlab', `xa' labsize(`ls') nogrid) xscale(range(0.4 `xr')) ///
            ytitle("-log{sub:10}(p-value)") xtitle("") ///
            title("Linearity tests by unit", size(medsmall)) ///
            legend(order(1 "F{sub:Dy}: dynamics" 2 "F{sub:De}: deterministics" 3 "F{sub:AR}: both") ///
                rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Lines: 5% (dashed) and 1% (dotted). Bars above a line reject linearity of that part.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- dist
program define _xpsp_dist
    syntax, z3(real) st(string asis) name(string) [boot(name) bq(name)]
    preserve
    quietly {
        clear
        local of : di %6.3f `z3'
        local of = strtrim("`of'")
        if ("`boot'" != "") {
            tempname B Q
            matrix `B' = `boot'
            matrix `Q' = `bq'
            svmat double `B', name(b)
            local R = _N
            local q5 = `Q'[1, 2]
            summarize b1, meanonly
            local lo = min(r(min), `z3', -4) - 0.3
            local hi = max(r(max), `z3', 4) + 0.3
            _natscale `lo' `hi' 6
            local xl "xscale(range(`lo' `hi')) xlabel(`r(min)'(`r(delta)')`r(max)', labsize(small))"
            twoway (histogram b1, color(navy%25) lcolor(navy%40) bin(30)) ///
                   (kdensity b1, lcolor(navy) lwidth(medthick)) ///
                   (function normalden(x), range(`lo' `hi') lcolor(gs8) lpattern(dash)), ///
                xline(`z3', lcolor(maroon) lwidth(thick)) xline(`q5', lpattern(dash) lcolor(navy)) ///
                `st' `xl' ytitle("Density") xtitle("Z3") ///
                title("Null distribution of Z3", size(medsmall)) ///
                legend(order(2 "Bootstrap (B = `R')" 3 "N(0,1)") rows(1) size(small) pos(6) region(lcolor(white))) ///
                note("Maroon: observed Z3 = `of'. Dashed navy: bootstrap 5% critical value.", size(vsmall)) ///
                name(`name', replace) nodraw
        }
        else {
            set obs 2
            local lo = min(`z3', -4) - 0.3
            local hi = max(`z3', 4) + 0.3
            local q5 = invnormal(0.05)
            twoway (function normalden(x), range(`lo' `hi') lcolor(navy) lwidth(medthick)) ///
                   (function normalden(x), range(`lo' `q5') recast(area) color(navy%25)), ///
                xline(`z3', lcolor(maroon) lwidth(thick)) `st' ytitle("Density") xtitle("Z3") ///
                title("Null distribution of Z3", size(medsmall)) legend(off) ///
                note("Maroon: observed Z3 = `of'. Shaded: 5% rejection region of N(0,1).", size(vsmall)) ///
                name(`name', replace) nodraw
        }
    }
    restore
end
