*! _xtptcointplot_nc 1.0.0  03dec2026
*! Graphs after xtptcoint urt, method(ncips) (Cerrato, de Peretti, Larsson and
*! Sarantis 2011)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   units    NCADF and CADF t ratios by unit with the 5% critical values
*   compare  NCADF against CADF by unit: where the nonlinear test adds evidence
*   dist     simulated null distributions of NCIPS and CIPS (CDLS Fig. 3)
*   csa      cross-section averages used as factor proxies (CDLS eq. 8)
*   series   the series by unit
*   all      dashboard

program define _xtptcointplot_nc
    version 14.0
    syntax [anything], UNIT(name) CV(name) CSA(name) NCIPS(real) CIPS(real) ///
        CS(integer) [SIM(name) UNITS(string asis) DEPVAR(string) IVAR(string)  ///
        TVAR(string) NAME(string) EXPort(string) WIDth(integer 3000) noDRAW]

    if ("`anything'" == "") local anything "all"
    local valid "units compare dist csa series all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after method(ncips): `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "units compare csa"
        if ("`sim'" != "") local types "units compare dist csa"
        local dash 1
    }
    local st "graphregion(color(white) margin(small)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_nc_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        local made 1
        if ("`t'" == "units") _xncp_units, unit(`unit') cv(`cv') units(`units') st(`st') name(`nm')
        if ("`t'" == "compare") _xncp_compare, unit(`unit') cv(`cv') units(`units') st(`st') name(`nm')
        if ("`t'" == "csa") _xncp_csa, csa(`csa') cs(`cs') st(`st') name(`nm')
        if ("`t'" == "dist") {
            if ("`sim'" == "") {
                di as txt "(dist: no simulated null distribution; rerun with cvreps() > 0)"
                local made 0
            }
            else {
                local one ""
                if (`dash') local one "single"
                _xncp_dist, sim(`sim') cv(`cv') ncips(`ncips') cips(`cips') st(`st') name(`nm') `one'
            }
        }
        if ("`t'" == "series") {
            capture confirm variable `depvar' `ivar' `tvar'
            if (_rc | "`depvar'" == "") {
                di as txt "(series: the data used by xtptcoint urt are not in memory)"
                local made 0
            }
            else _xncp_series, depvar(`depvar') ivar(`ivar') tvar(`tvar') cs(`cs') name(`nm')
        }
        if (`made') {
            local gl "`gl' `nm'"
            if (`dash' == 0) {
                if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
                if (`"`export'"' != "") _xncp_export `nm' `"`export'"' `width'
            }
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("Nonlinear CADF panel unit-root test (Cerrato et al.)", size(medsmall)) ///
            xsize(12) ysize(8) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xncp_export `dn' `"`export'"' `width'
    }
end

program define _xncp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

* ------------------------------------------------------------ units
program define _xncp_units
    syntax, unit(name) cv(name) units(string asis) st(string asis) name(string)
    tempname U Q
    matrix `U' = `unit'
    matrix `Q' = `cv'
    local N = rowsof(`U')
    local c1 = `Q'[1, 3]
    local c2 = `Q'[3, 3]
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        gen str20 lab = ""
        forvalues i = 1/`N' {
            local w : word `i' of `units'
            replace lab = subinstr("`w'", "_", " ", .) in `i'
        }
        gsort -u2
        gen double pos = _n
        gen double p1 = pos - 0.12
        gen double p2 = pos + 0.12
        gen byte r1 = u6 <= 0.05 & !missing(u6)
        local ylab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local ylab `"`ylab' `i' "`li'""'
        }
        local ytop = `N' + 0.5
        local ls "small"
        if (`N' > 12) local ls "vsmall"
        if (`N' > 30) local ls "tiny"
        local xl ""
        if (!missing(`c1')) local xl "xline(`c1', lcolor(navy) lpattern(dash))"
        if (!missing(`c2')) local xl "`xl' xline(`c2', lcolor(maroon) lpattern(shortdash))"
        local c1f : di %5.2f `c1'
        local c2f : di %5.2f `c2'
        local nt "Dashed: simulated 5% critical values (NCADF `c1f', CADF `c2f'). Filled: NCADF rejects at 5%."
        if (missing(`c1')) local nt "Critical values need the simulation (cvreps() > 0)."
        twoway (scatter p1 u2 if r1, msymbol(O) mcolor(navy)) ///
               (scatter p1 u2 if !r1, msymbol(Oh) mcolor(navy)) ///
               (scatter p2 u3, msymbol(D) mcolor(maroon%80) msize(small)), ///
            `xl' `st' ytitle("") xtitle("t ratio") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("Individual statistics by unit", size(medsmall)) ///
            legend(order(1 "NCADF (reject)" 2 "NCADF" 3 "CADF") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("`nt'", size(vsmall)) name(`name', replace) nodraw
    }
    restore
end

* ------------------------------------------------------------ compare
program define _xncp_compare
    syntax, unit(name) cv(name) units(string asis) st(string asis) name(string)
    tempname U Q
    matrix `U' = `unit'
    matrix `Q' = `cv'
    local N = rowsof(`U')
    local c1 = `Q'[1, 3]
    local c2 = `Q'[3, 3]
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        gen str20 lab = ""
        forvalues i = 1/`N' {
            local w : word `i' of `units'
            replace lab = subinstr("`w'", "_", " ", .) in `i'
        }
        summarize u2, meanonly
        local lo = r(min)
        local hi = r(max)
        summarize u3, meanonly
        local lo = min(`lo', r(min))
        local hi = max(`hi', r(max))
        if (!missing(`c1')) {
            local lo = min(`lo', `c1', `c2')
            local hi = max(`hi', `c1', `c2')
        }
        local pad = 0.06 * (`hi' - `lo')
        local lo = `lo' - `pad'
        local hi = `hi' + `pad'
        set obs `=max(_N, 2)'
        gen double dx = `lo' in 1
        replace dx = `hi' in 2
        local ref ""
        if (!missing(`c1')) local ref "yline(`c1', lcolor(navy) lpattern(dash)) xline(`c2', lcolor(maroon) lpattern(shortdash))"
        local ml "mlabel(lab) mlabsize(vsmall) mlabcolor(gs5)"
        if (`N' > 25) local ml ""
        twoway (line dx dx, lcolor(gs10) lpattern(dot)) ///
               (scatter u2 u3, msymbol(O) mcolor(navy%80) `ml'), ///
            `ref' `st' xtitle("CADF t (linear; Pesaran 2007)") ytitle("NCADF t (ESTAR; CDLS)") ///
            xscale(range(`lo' `hi')) yscale(range(`lo' `hi')) ///
            title("Nonlinear against linear evidence", size(medsmall)) legend(off) ///
            note("Below the dashed line: NCADF rejects; left of the short-dashed line: CADF rejects (5%)." ///
                 "Dotted: 45-degree line; points below it give stronger evidence against a unit root under ESTAR.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ------------------------------------------------------------ csa
program define _xncp_csa
    syntax, csa(name) cs(integer) st(string asis) name(string)
    tempname C
    matrix `C' = `csa'
    preserve
    quietly {
        clear
        svmat double `C', name(c)
        local tt "series"
        if (`cs' == 2) local tt "demeaned series"
        if (`cs' == 3) local tt "detrended series"
        twoway (line c2 c1, lcolor(navy) lwidth(medthick) yaxis(1)) ///
               (line c3 c1, lcolor(dkorange) lwidth(medthick) lpattern(dash) yaxis(2)), ///
            `st' ylabel(, angle(0) nogrid labsize(small) axis(2)) ///
            ytitle("ybar{sub:t}", axis(1)) ytitle("mean of y{sup:3}{sub:it}", axis(2)) xtitle("") ///
            title("Cross-section averages (factor proxies)", size(medsmall)) ///
            legend(order(1 "ybar{sub:t} (left)" 2 "mean(y{sup:3}){sub:t} (right)") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Averages of the `tt'; their lags and differences proxy the common factor (CDLS Lemma 1, eq. 8).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ------------------------------------------------------------ dist
program define _xncp_dist
    syntax, sim(name) cv(name) ncips(real) cips(real) st(string asis) name(string) [single]
    tempname S Q
    matrix `S' = `sim'
    matrix `Q' = `cv'
    preserve
    quietly {
        clear
        svmat double `S', name(s)
        local R = _N
        local gl ""
        local nk = cond("`single'" != "", 1, 2)
        forvalues k = 1/`nk' {
            local o = cond(`k' == 1, `ncips', `cips')
            local rq = cond(`k' == 1, 2, 4)
            local q = `Q'[`rq', 3]
            local tl "NCIPS (CDLS eq. 11)"
            if (`k' == 2) local tl "CIPS (Pesaran 2007)"
            _xncp_xl s`k' `o'
            local xl "`r(xl)'"
            local of : di %6.3f `o'
            local gn "_ncd`k'"
            if ("`single'" != "") local gn "`name'"
            local nt ""
            if ("`single'" != "") local nt `"note("Maroon: observed (`of'). Dashed: simulated 5% critical value. R = `R'.", size(vsmall))"'
            twoway (histogram s`k', color(navy%25) lcolor(navy%40) bin(30)) ///
                   (kdensity s`k', lcolor(navy) lwidth(medthick)), ///
                xline(`o', lcolor(maroon) lwidth(thick)) xline(`q', lpattern(dash) lcolor(gs6)) ///
                `st' `xl' legend(off) ytitle("Density") xtitle("") ///
                title("Null distribution of `tl'", size(medsmall)) `nt' ///
                name(`gn', replace) nodraw
            local gl "`gl' `gn'"
        }
        if ("`single'" == "") {
            graph combine `gl', cols(2) graphregion(color(white)) ///
                title("Simulated null distributions (R = `R')", size(medsmall)) ///
                note("Maroon: observed statistic. Dashed: 5% critical value. Design of CDLS Table 14 at this N and T.", size(vsmall)) ///
                name(`name', replace) xsize(12) ysize(5) nodraw
            graph drop `gl'
        }
    }
    restore
end

program define _xncp_xl, rclass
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
program define _xncp_series
    syntax, depvar(string) ivar(string) tvar(string) cs(integer) name(string)
    preserve
    quietly {
        keep `ivar' `tvar' `depvar'
        drop if missing(`depvar')
        twoway (line `depvar' `tvar', lcolor(navy) lwidth(medthin)), ///
            by(`ivar', note("") graphregion(color(white)) ///
                title("Series by unit", size(medsmall))) ///
            ytitle("`depvar'") xtitle("") ylabel(, angle(0) nogrid labsize(small)) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
    }
    restore
end
