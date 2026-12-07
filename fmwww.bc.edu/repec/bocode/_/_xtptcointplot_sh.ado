*! _xtptcointplot_sh 1.0.0  03dec2026
*! Graphs after xtptcoint urt, method(rtar) (Shin 2011)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   series   levels and first differences of the panel (Shin Figs. 4.1, 4.2)
*   units    tau_1i (up regime) and tau_2i (down regime) by unit
*   asym     tau_1i against tau_2i: where the mean reversion comes from
*   huber    rotated errors z* with the Huber bounds +/- l (what is discounted)
*   dist     limiting null distributions of tau-bar, P and W- with the
*            observed statistics
*   all      dashboard

program define _xtptcointplot_sh
    version 14.0
    syntax [anything], UNIT(name) STAT(name) Y(name) ZS(name) ELL(real) T0(real) ///
        DELta(real) TF(string) [UNITS(string asis) DEPVAR(string) NAME(string)       ///
        EXPort(string) WIDth(integer 3000) noDRAW]

    if ("`anything'" == "") local anything "all"
    local valid "series units asym huber dist all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after method(rtar): `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "series asym huber dist"
        local dash 1
    }
    local st "graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_sh_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        if ("`t'" == "series") {
            local one ""
            if (`dash') local one "single"
            _xshp_series, y(`y') units(`units') t0(`t0') delta(`delta') tf(`tf') ///
                depvar(`depvar') st(`st') name(`nm') `one'
        }
        if ("`t'" == "units") _xshp_units, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "asym") _xshp_asym, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "huber") _xshp_huber, zs(`zs') ell(`ell') st(`st') name(`nm')
        if ("`t'" == "dist") {
            local one ""
            if (`dash') local one "single"
            _xshp_dist, stat(`stat') n(`=rowsof(`unit')') st(`st') name(`nm') `one'
        }
        local gl "`gl' `nm'"
        if (`dash' == 0) {
            if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
            if (`"`export'"' != "") _xshp_export `nm' `"`export'"' `width'
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("Shin (2011) robust panel TAR unit-root tests", size(medsmall)) ///
            xsize(12) ysize(8.5) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xshp_export `dn' `"`export'"' `width'
    }
end

program define _xshp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

program define _xshp_labs
    syntax, n(integer) units(string asis)
    gen str20 lab = ""
    forvalues i = 1/`n' {
        local w : word `i' of `units'
        replace lab = subinstr("`w'", "_", " ", .) in `i'
    }
end

* ---------------------------------------------- series (Figs. 4.1 and 4.2)
program define _xshp_series
    syntax, y(name) units(string asis) t0(real) delta(real) tf(string) st(string asis) ///
        name(string) [depvar(string) single]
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
        forvalues i = 1/`N' {
            gen double d`i' = y`i' - y`i'[_n - 1]
        }
        local yt "`depvar'"
        if ("`yt'" == "") local yt "y"
        local pl ""
        local pd ""
        forvalues i = 1/`N' {
            local c = mod(`i' - 1, 6)
            local cl : word `=`c' + 1' of navy maroon forest_green dkorange teal purple
            local pl "`pl' (line y`i' time, lcolor(`cl'%70) lwidth(thin))"
            local pd "`pd' (line d`i' time, lcolor(`cl'%70) lwidth(thin))"
        }
        local lo ""
        local lg "legend(off)"
        if (`N' <= 10) {
            forvalues i = 1/`N' {
                local w : word `i' of `units'
                local w = subinstr("`w'", "_", " ", .)
                local lo `"`lo' `i' "`w'""'
            }
            local lg `"legend(order(`lo') rows(2) size(vsmall) pos(6) region(lcolor(white)) symxsize(4))"'
        }
        twoway `pl', `st' ytitle("`yt'") xtitle("") xlabel(#5, labsize(small)) ///
            title("Levels", size(medsmall)) `lg' name(_xshs1, replace) nodraw
        twoway `pd', `st' ytitle("{&Delta}`yt'") xtitle("") xlabel(#5, labsize(small)) ///
            yline(0, lcolor(gs10)) title("First differences (regime indicator)", size(medsmall)) ///
            legend(off) name(_xshs2, replace) nodraw
        if ("`single'" != "") {
            graph combine _xshs1 _xshs2, cols(1) graphregion(color(white)) ///
                title("The panel", size(medsmall)) name(`name', replace) nodraw
        }
        else {
            graph combine _xshs1 _xshs2, cols(2) graphregion(color(white)) ///
                title("The panel: levels and changes", size(medsmall)) ///
                note("Up regime at t: {&Delta}y{sub:i,t-1} > 0; down regime otherwise.", size(vsmall)) ///
                xsize(12) ysize(5) name(`name', replace) nodraw
        }
        graph drop _xshs1 _xshs2
    }
    restore
end

* ---------------------------------------------- units
program define _xshp_units
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xshp_labs, n(`N') units(`units')
        gen double mn = min(u1, u2)
        gsort -mn
        gen double pos = _n
        gen double p1 = pos - 0.13
        gen double p2 = pos + 0.13
        gen byte r1 = u3 <= 0.05
        gen byte r2 = u4 <= 0.05
        local ylab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local ylab `"`ylab' `i' "`li'""'
        }
        local ytop = `N' + 0.5
        local ls "small"
        if (`N' > 12) local ls "vsmall"
        if (`N' > 30) local ls "tiny"
        local cv = invnormal(0.05)
        twoway (scatter p1 u1 if r1, msymbol(T) mcolor(maroon)) ///
               (scatter p1 u1 if !r1, msymbol(Th) mcolor(maroon)) ///
               (scatter p2 u2 if r2, msymbol(O) mcolor(navy)) ///
               (scatter p2 u2 if !r2, msymbol(Oh) mcolor(navy)), ///
            xline(`cv', lcolor(gs6) lpattern(dash)) xline(0, lcolor(gs12)) `st' ///
            ytitle("") xtitle("{&tau}{sub:ki}") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("Unit statistics by regime", size(medsmall)) ///
            legend(order(1 "{&tau}{sub:1i}: up regime" 3 "{&tau}{sub:2i}: down regime") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Filled: rejects at 5% (N(0,1), left tail; dashed line -1.645).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- asymmetry map
program define _xshp_asym
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xshp_labs, n(`N') units(`units')
        local cv = invnormal(0.05)
        summarize u1, meanonly
        local lo = min(r(min), `cv')
        local hi = max(r(max), 0)
        summarize u2, meanonly
        local lo = min(`lo', r(min)) - 0.5
        local hi = max(`hi', r(max)) + 0.5
        _natscale `lo' `hi' 6
        local ax "xlabel(`r(min)'(`r(delta)')`r(max)', labsize(small)) ylabel(`r(min)'(`r(delta)')`r(max)', angle(0) nogrid labsize(small))"
        local lo = min(`lo', r(min))
        local hi = max(`hi', r(max))
        local ml ""
        if (`N' <= 20) local ml "mlabel(lab) mlabsize(vsmall) mlabcolor(gs5)"
        local y1 = `lo' + 0.04 * (`hi' - `lo')
        local y2 = `hi' - 0.04 * (`hi' - `lo')
        local x1 = `hi' - 0.01 * (`hi' - `lo')
        local x2 = `lo' + 0.01 * (`hi' - `lo')
        twoway (function x, range(`lo' `hi') lcolor(gs12) lpattern(solid)) ///
               (scatter u2 u1, msymbol(O) mcolor(navy) `ml'), ///
            xline(`cv', lcolor(maroon) lpattern(dash)) yline(`cv', lcolor(maroon) lpattern(dash)) ///
            text(`y1' `x1' "Reverts in down regime only", place(w) size(vsmall) color(maroon)) ///
            text(`y2' `x2' "Reverts in up regime only", place(e) size(vsmall) color(maroon)) ///
            text(`y1' `x2' "Both regimes", place(e) size(vsmall) color(gs6)) ///
            `st' `ax' xscale(range(`lo' `hi')) yscale(range(`lo' `hi')) aspectratio(1) ///
            xtitle("{&tau}{sub:1i} (up regime)") ytitle("{&tau}{sub:2i} (down regime)") ///
            title("Asymmetry map", size(medsmall)) legend(off) ///
            note("Dashed: 5% critical value -1.645. Grey: 45-degree line (symmetric adjustment).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- Huber discounting
program define _xshp_huber
    syntax, zs(name) ell(real) st(string asis) name(string)
    tempname Z
    matrix `Z' = `zs'
    preserve
    quietly {
        clear
        svmat double `Z', name(z)
        gen long k = _n
        reshape long z, i(k) j(unit)
        summarize z
        local lo = min(r(min), -4)
        local hi = max(r(max), 4)
        count if abs(z) >= `ell' & `ell' > 0
        local pc : di %4.1f 100 * r(N) / _N
        local pc = strtrim("`pc'")
        local xl ""
        local nt "Huber constant l = 0: only the sign of z* is used (sign test)."
        if (`ell' > 0) {
            local xl "xline(-`ell' `ell', lcolor(maroon) lpattern(dash))"
            local nt "Dashed: +/- l. The `pc'% of errors beyond are discounted to +/- 1 (Huber 1981)."
        }
        twoway (histogram z, color(navy%25) lcolor(navy%40) bin(40)) ///
               (function normalden(x), range(`lo' `hi') lcolor(gs6) lpattern(dash)), ///
            `xl' `st' ytitle("Density") xtitle("Rotated error z*{sub:it}") ///
            title("Rotated errors and Huber discounting", size(medsmall)) ///
            legend(order(1 "z* (all units)" 2 "N(0,1)") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("`nt'", size(vsmall)) name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- null distributions
program define _xshp_dist
    syntax, stat(name) n(integer) st(string asis) name(string) [single]
    tempname S
    matrix `S' = `stat'
    local tb = `S'[4, 1]
    local P = `S'[5, 1]
    local Wm = `S'[2, 1]
    local tf : di %6.3f `tb'
    local Pf : di %7.2f `P'
    local Wf : di %7.2f `Wm'
    local tf = strtrim("`tf'")
    local Pf = strtrim("`Pf'")
    local Wf = strtrim("`Wf'")
    local d4 = 4 * `n'
    local d2 = 2 * `n'
    local lo = min(`tb', -4) - 0.3
    local hi = max(`tb', 4) + 0.3
    local c5 = invnormal(0.05)
    twoway (function normalden(x), range(`lo' `hi') lcolor(navy) lwidth(medthick)) ///
           (function normalden(x), range(`lo' `c5') recast(area) color(navy%25)), ///
        xline(`tb', lcolor(maroon) lwidth(thick)) `st' ytitle("Density") xtitle("") ///
        title("{&tau}-bar ~ N(0,1)", size(medsmall)) legend(off) ///
        note("Observed `tf'.", size(vsmall)) name(_xshd1, replace) nodraw
    local pc = invchi2tail(`d4', 0.05)
    local phi = max(`P', invchi2tail(`d4', 0.001)) * 1.05
    twoway (function chi2den(`d4', x), range(0 `phi') lcolor(navy) lwidth(medthick)) ///
           (function chi2den(`d4', x), range(`pc' `phi') recast(area) color(navy%25)), ///
        xline(`P', lcolor(maroon) lwidth(thick)) `st' ytitle("Density") xtitle("") ///
        title("P ~ {&chi}{sup:2}(`d4')", size(medsmall)) legend(off) ///
        note("Observed `Pf'.", size(vsmall)) name(_xshd2, replace) nodraw
    * continuous part of the chi-bar-square density; mass 2^-2N at zero
    local fx ""
    forvalues l = 1/`d2' {
        local w = comb(`d2', `l') * 0.5^`d2'
        local fx "`fx' + `w'*chi2den(`l', x)"
    }
    local fx = substr("`fx'", 4, .)
    * 5% critical value of the chi-bar-square by bisection
    xtptcoint_shengine st_numscalar("_xsh_wc", _xsh_chibarcv(`d2', 0.05))
    local wc = scalar(_xsh_wc)
    scalar drop _xsh_wc
    local whi = max(`Wm', `wc') * 1.45
    twoway (function `fx', range(0.05 `whi') lcolor(navy) lwidth(medthick)) ///
           (function `fx', range(`wc' `whi') recast(area) color(navy%25)), ///
        xline(`Wm', lcolor(maroon) lwidth(thick)) `st' ytitle("Density") xtitle("") ///
        title("W- ~ chi-bar-square(`d2')", size(medsmall)) legend(off) ///
        note("Observed `Wf'.", size(vsmall)) name(_xshd3, replace) nodraw
    if ("`single'" != "") {
        graph combine _xshd1 _xshd2 _xshd3, cols(3) graphregion(color(white)) ///
            title("Limiting null distributions", size(medsmall)) ///
            note("Maroon: observed statistic. Shaded: 5% rejection region.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    else {
        graph combine _xshd1 _xshd2 _xshd3, cols(3) graphregion(color(white)) ///
            title("Limiting null distributions (Theorem 2.1)", size(medsmall)) ///
            note("Maroon: observed statistic. Shaded: 5% rejection region. tau-bar rejects in the left tail, P and W- in the right tail.", size(vsmall)) ///
            xsize(12) ysize(4.5) name(`name', replace) nodraw
    }
    graph drop _xshd1 _xshd2 _xshd3
end
