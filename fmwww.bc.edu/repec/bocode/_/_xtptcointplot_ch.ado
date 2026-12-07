*! _xtptcointplot_ch 1.0.0  03dec2026
*! Graphs after xtptcoint urt, method(nliv) (Chang 2002)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   series   the panel (levels), one line per unit
*   igf      the instrument generating function u exp(-|u|) (Chang Fig. 1),
*            u = c_i y_i,t-1, with every observation of the panel on it:
*            which observations carry the instrument
*   ci       alpha_i with the 95% confidence intervals of eq. (20)
*   units    Z_i by unit with the 5% critical value of N(0,1)
*   compare  Z_i against the OLS ADF t ratio, with their 5% critical values
*   dist     Z_i against N(0,1), and S_N on its N(0,1) null
*   all      dashboard

program define _xtptcointplot_ch
    version 14.0
    syntax [anything], UNIT(name) STAT(name) LONG(name) DET(integer) K(real) ///
        T0(real) DELta(real) TF(string) [UNITS(string asis) DEPVAR(string)  ///
        NAME(string) EXPort(string) WIDth(integer 3000) noDRAW]

    if ("`anything'" == "") local anything "all"
    local valid "series igf ci units compare dist all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after method(nliv): `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "igf ci compare dist"
        local dash 1
    }
    local nl = rowsof(`long')
    if (`nl' == 1) {
        local types : list types - "series"
        local types : list types - "igf"
        if ("`types'" == "") {
            di as err "the panel is too large to store the data for the series and igf graphs"
            exit 198
        }
    }
    local st "graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_ch_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        if ("`t'" == "series") _xchp_series, long(`long') units(`units') t0(`t0') ///
            delta(`delta') tf(`tf') depvar(`depvar') st(`st') name(`nm')
        if ("`t'" == "igf") _xchp_igf, long(`long') unit(`unit') k(`k') st(`st') name(`nm')
        if ("`t'" == "ci") _xchp_ci, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "units") _xchp_units, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "compare") _xchp_compare, unit(`unit') units(`units') det(`det') ///
            st(`st') name(`nm')
        if ("`t'" == "dist") {
            local one ""
            if (`dash') local one "single"
            _xchp_dist, unit(`unit') stat(`stat') st(`st') name(`nm') `one'
        }
        local gl "`gl' `nm'"
        if (`dash' == 0) {
            if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
            if (`"`export'"' != "") _xchp_export `nm' `"`export'"' `width'
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("Chang (2002) nonlinear IV panel unit-root test", size(medsmall)) ///
            xsize(12) ysize(8.5) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xchp_export `dn' `"`export'"' `width'
    }
end

program define _xchp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

program define _xchp_labs
    syntax, n(integer) units(string asis)
    gen str20 lab = ""
    forvalues i = 1/`n' {
        local w : word `i' of `units'
        replace lab = subinstr("`w'", "_", " ", .) in `i'
    }
end

* ---------------------------------------------- series
program define _xchp_series
    syntax, long(name) units(string asis) t0(real) delta(real) tf(string) ///
        st(string asis) name(string) [depvar(string)]
    tempname L
    matrix `L' = `long'
    preserve
    quietly {
        clear
        svmat double `L', name(c)
        gen double time = `t0' + (c2 - 1) * `delta'
        format time `tf'
        summarize c1, meanonly
        local N = r(max)
        local yt "`depvar'"
        if ("`yt'" == "") local yt "y"
        local pl ""
        forvalues i = 1/`N' {
            local c = mod(`i' - 1, 6)
            local cl : word `=`c' + 1' of navy maroon forest_green dkorange teal purple
            local pl "`pl' (line c3 time if c1 == `i', lcolor(`cl'%70) lwidth(thin))"
        }
        local lg "legend(off)"
        if (`N' <= 12) {
            local lo ""
            forvalues i = 1/`N' {
                local w : word `i' of `units'
                local w = subinstr("`w'", "_", " ", .)
                local lo `"`lo' `i' "`w'""'
            }
            local lg `"legend(order(`lo') rows(2) size(vsmall) pos(6) region(lcolor(white)) symxsize(4))"'
        }
        twoway `pl', `st' ytitle("`yt'") xtitle("") xlabel(#6, labsize(small)) ///
            title("The panel", size(medsmall)) `lg' name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- instrument generating function
program define _xchp_igf
    syntax, long(name) unit(name) k(real) st(string asis) name(string)
    tempname L U
    matrix `L' = `long'
    matrix `U' = `unit'
    preserve
    quietly {
        clear
        svmat double `L', name(c)
        drop if missing(c4)
        gen double ci = .
        local N = rowsof(`U')
        forvalues i = 1/`N' {
            replace ci = `U'[`i', 3] if c1 == `i'
        }
        * standardised argument u = c_i y_i,t-1; c_i F(y) = u exp(-|u|)
        gen double u = ci * c4
        gen double cf = ci * c5
        count if abs(u) <= 1
        local pin : di %4.1f 100 * r(N) / _N
        local pin = strtrim("`pin'")
        summarize u, meanonly
        local hi = max(abs(r(min)), abs(r(max)), 5) + 0.5
        local lo = -`hi'
        local kf : di %3.1f `k'
        local kf = strtrim("`kf'")
        twoway (function y = x * exp(-abs(x)), range(`lo' `hi') lcolor(gs8) lwidth(medthick)) ///
               (scatter cf u, msymbol(o) msize(vsmall) mcolor(navy%35)), ///
            xline(-1 1, lcolor(maroon) lpattern(dash)) yline(0, lcolor(gs12)) `st' ///
            xtitle("u = c{sub:i} y{sub:i,t-1}") ytitle("c{sub:i} F(y{sub:i,t-1}) = u e{sup:-|u|}") ///
            title("Instrument generating function", size(medsmall)) ///
            legend(order(1 "F(x) = x e{sup:-|x|} (Fig. 1)" 2 "observations") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("K = `kf'. `pin'% of the observations lie in |u| <= 1 (dashed), where the instrument is close to linear;" "far from the origin the instrument fades to zero, which removes the nonstationary part.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- confidence intervals, eq. (20)
program define _xchp_ci
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xchp_labs, n(`N') units(`units')
        gsort -u4
        gen double pos = _n
        gen byte rj = u7 <= 0.05
        local ylab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local ylab `"`ylab' `i' "`li'""'
        }
        local ytop = `N' + 0.5
        local ls "small"
        if (`N' > 12) local ls "vsmall"
        if (`N' > 30) local ls "tiny"
        twoway (rcap u8 u9 pos, horizontal lcolor(navy%60)) ///
               (scatter pos u4 if rj, msymbol(O) mcolor(maroon)) ///
               (scatter pos u4 if !rj, msymbol(Oh) mcolor(navy)), ///
            xline(1, lcolor(gs6) lpattern(dash)) `st' ytitle("") ///
            xtitle("{&alpha}{sub:i} (nonlinear IV)") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("AR coefficients and 95% intervals (eq. 20)", size(medsmall)) ///
            legend(order(2 "Z{sub:i} rejects at 5%" 3 "does not reject") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("The interval is valid for stationary and unit-root units alike (Sec. 3). Dashed: unit root.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- Z_i by unit
program define _xchp_units
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xchp_labs, n(`N') units(`units')
        gsort -u6
        gen double pos = _n
        gen byte rj = u7 <= 0.05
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
        twoway (dropline u6 pos if rj, horizontal lcolor(maroon) mcolor(maroon) msymbol(O)) ///
               (dropline u6 pos if !rj, horizontal lcolor(navy) mcolor(navy) msymbol(Oh)), ///
            xline(`cv', lcolor(gs6) lpattern(dash)) `st' ytitle("") xtitle("Z{sub:i}") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("Nonlinear IV t ratios by unit", size(medsmall)) ///
            legend(order(1 "rejects at 5%" 2 "does not reject") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Dashed: 5% critical value of N(0,1), -1.645.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- Z_i against the OLS ADF t ratio
program define _xchp_compare
    syntax, unit(name) units(string asis) det(integer) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    local dfcv = -2.86
    if (`det' == 2) local dfcv = -3.41
    if (`det' == 0) local dfcv = -1.95
    local cv = invnormal(0.05)
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xchp_labs, n(`N') units(`units')
        summarize u10, meanonly
        local xlo = min(r(min), `dfcv') - 0.6
        local xhi = max(r(max), 0) + 0.6
        summarize u6, meanonly
        local ylo = min(r(min), `cv') - 0.6
        local yhi = max(r(max), 0) + 0.6
        _natscale `xlo' `xhi' 6
        local xax "xlabel(`r(min)'(`r(delta)')`r(max)', labsize(small))"
        local xlo = min(`xlo', r(min))
        local xhi = max(`xhi', r(max))
        _natscale `ylo' `yhi' 6
        local yax "ylabel(`r(min)'(`r(delta)')`r(max)', angle(0) nogrid labsize(small))"
        local ylo = min(`ylo', r(min))
        local yhi = max(`yhi', r(max))
        local ml ""
        if (`N' <= 20) local ml "mlabel(lab) mlabsize(vsmall) mlabcolor(gs5)"
        local ya = `ylo' + 0.04 * (`yhi' - `ylo')
        local yb = `yhi' - 0.04 * (`yhi' - `ylo')
        local xa = `xlo' + 0.01 * (`xhi' - `xlo')
        local xb = `xhi' - 0.01 * (`xhi' - `xlo')
        local dff : di %5.2f `dfcv'
        local dff = strtrim("`dff'")
        twoway (scatter u6 u10, msymbol(O) mcolor(navy) `ml'), ///
            xline(`dfcv', lcolor(maroon) lpattern(dash)) yline(`cv', lcolor(maroon) lpattern(dash)) ///
            text(`ya' `xa' "Both reject", place(e) size(vsmall) color(gs6)) ///
            text(`ya' `xb' "IV only", place(w) size(vsmall) color(maroon)) ///
            text(`yb' `xa' "ADF only", place(e) size(vsmall) color(maroon)) ///
            `st' `xax' `yax' xscale(range(`xlo' `xhi')) yscale(range(`ylo' `yhi')) ///
            xtitle("OLS ADF t ratio") ytitle("Nonlinear IV t ratio Z{sub:i}") ///
            title("Nonlinear IV against OLS", size(medsmall)) legend(off) ///
            note("Dashed: 5% critical values, -1.645 for Z{sub:i} (N(0,1)) and `dff' for ADF (Dickey-Fuller).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- null distributions
program define _xchp_dist
    syntax, unit(name) stat(name) st(string asis) name(string) [single]
    tempname U S
    matrix `U' = `unit'
    matrix `S' = `stat'
    local SN = `S'[1, 1]
    local N = rowsof(`U')
    local sf : di %6.3f `SN'
    local sf = strtrim("`sf'")
    local lo = min(`SN', -4) - 0.3
    local hi = max(`SN', 4) + 0.3
    local c5 = invnormal(0.05)
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        summarize u6, meanonly
        local zlo = min(r(min), -4) - 0.3
        local zhi = max(r(max), 4) + 0.3
        local bw = max(0.5, (`zhi' - `zlo') / 20)
        twoway (histogram u6, width(`bw') color(navy%25) lcolor(navy%40)) ///
               (function normalden(x), range(`zlo' `zhi') lcolor(gs6) lpattern(dash)), ///
            `st' ytitle("Density") xtitle("Z{sub:i}") ///
            title("Unit statistics Z{sub:i}", size(medsmall)) ///
            legend(order(1 "Z{sub:i}, N = `N'" 2 "N(0,1)") rows(1) size(small) pos(6) region(lcolor(white))) ///
            name(_xchd1, replace) nodraw
    }
    restore
    twoway (function normalden(x), range(`lo' `hi') lcolor(navy) lwidth(medthick)) ///
           (function normalden(x), range(`lo' `c5') recast(area) color(navy%25)), ///
        xline(`SN', lcolor(maroon) lwidth(thick)) `st' ytitle("Density") xtitle("") ///
        title("S{sub:N} ~ N(0,1)", size(medsmall)) legend(off) ///
        note("Observed `sf'. Shaded: 5% rejection region.", size(vsmall)) ///
        name(_xchd2, replace) nodraw
    if ("`single'" != "") {
        graph combine _xchd1 _xchd2, cols(2) graphregion(color(white)) ///
            title("Null distributions", size(medsmall)) name(`name', replace) nodraw
    }
    else {
        graph combine _xchd1 _xchd2, cols(2) graphregion(color(white)) ///
            title("Null distributions (Theorems 3.3 and 4.3)", size(medsmall)) ///
            note("Each Z{sub:i} is N(0,1) under H0 and the Z{sub:i} are asymptotically independent, so S{sub:N} = N{sup:-1/2} {&Sigma} Z{sub:i} is N(0,1).", size(vsmall)) ///
            xsize(10) ysize(4.5) name(`name', replace) nodraw
    }
    graph drop _xchd1 _xchd2
end
