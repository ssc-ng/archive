*! _xtptcointplot_ff 1.0.0  03dec2026
*! Graphs after xtptcoint urt, method(ffips) (Omay and Iren 2021)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   fit     the series with the fitted Fourier trend at k_i and at k = 1
*           (as Omay-Iren Fig. 1)
*   freq    the estimated frequencies k_i by unit: the heterogeneity
*   ssr     the SSR profile over the frequency grid (Davies search) by unit
*   units   t_i with k_i and with k = 1 by unit, bootstrap rejections
*   dist    bootstrap distributions of the two panel statistics
*   all     dashboard
* With option coint (xtptcoint test, Appendix B) the series are the stage-1
* residuals and the titles say so.

program define _xtptcointplot_ff
    version 14.0
    syntax [anything], UNIT(name) Y(name) FIT(name) FIT1(name) PROF(name) KG(name) ///
        CV(name) TBAR(real) TBAR1(real) T0(real) DELta(real) TF(string)              ///
        [BOOT(name) UNITS(string asis) DEPVAR(string) NAME(string) EXPort(string)    ///
        WIDth(integer 3000) noDRAW COINT]

    if ("`anything'" == "") local anything "all"
    local valid "fit freq ssr units dist all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after method(ffips): `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "fit freq units ssr"
        if ("`boot'" != "") local types "fit freq units dist"
        local dash 1
    }
    local st "graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_ff_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        local made 1
        if ("`t'" == "fit") {
            _xffp_fit, y(`y') fit(`fit') fit1(`fit1') unit(`unit') units(`units') ///
                t0(`t0') delta(`delta') tf(`tf') depvar(`depvar') name(`nm') `coint' 
        }
        if ("`t'" == "freq") _xffp_freq, unit(`unit') units(`units') st(`st') name(`nm') `coint' 
        if ("`t'" == "ssr") _xffp_ssr, prof(`prof') kg(`kg') unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "units") _xffp_units, unit(`unit') units(`units') st(`st') name(`nm')
        if ("`t'" == "dist") {
            if ("`boot'" == "") {
                di as txt "(dist: no bootstrap distribution; rerun with reps() > 0)"
                local made 0
            }
            else {
                local one ""
                if (`dash') local one "single"
                _xffp_dist, boot(`boot') cv(`cv') tbar(`tbar') tbar1(`tbar1') st(`st') name(`nm') `one'
            }
        }
        if (`made') {
            local gl "`gl' `nm'"
            if (`dash' == 0) {
                if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
                if (`"`export'"' != "") _xffp_export `nm' `"`export'"' `width'
            }
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        local dt "Omay-Iren (2021) Fourier panel unit-root test"
        if ("`coint'" != "") local dt "Omay-Iren (2021) Fourier panel cointegration test (App. B)"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("`dt'", size(medsmall)) ///
            xsize(12) ysize(8.5) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xffp_export `dn' `"`export'"' `width'
    }
end

program define _xffp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

program define _xffp_labs
    syntax, n(integer) units(string asis)
    gen str20 lab = ""
    forvalues i = 1/`n' {
        local w : word `i' of `units'
        replace lab = subinstr("`w'", "_", " ", .) in `i'
    }
end

* ---------------------------------------------- fit (Omay-Iren Fig. 1)
program define _xffp_fit
    syntax, y(name) fit(name) fit1(name) unit(name) units(string asis) t0(real) ///
        delta(real) tf(string) name(string) [depvar(string) COINT]
    tempname Y F G U
    matrix `Y' = `y'
    matrix `F' = `fit'
    matrix `G' = `fit1'
    matrix `U' = `unit'
    local N = colsof(`Y')
    preserve
    quietly {
        clear
        svmat double `Y', name(y)
        svmat double `F', name(f)
        svmat double `G', name(g)
        gen long k = _n
        reshape long y f g, i(k) j(unit)
        gen double time = `t0' + (k - 1) * `delta'
        format time `tf'
        capture label drop _xffpu
        forvalues i = 1/`N' {
            local w : word `i' of `units'
            local w = subinstr("`w'", "_", " ", .)
            local kk : di %3.1f `U'[`i', 2]
            label define _xffpu `i' "`w' (k = `kk')", add
        }
        label values unit _xffpu
        sort unit k
        local nt ""
        if (`N' > 30) {
            keep if unit <= 30
            local nt "First 30 units shown."
        }
        local yt "`depvar'"
        if ("`yt'" == "") local yt "y"
        local ft "Series and fitted Fourier trends"
        local l1 "Series"
        if ("`coint'" != "") {
            local yt "stage-1 residual u"
            local ft "Stage-1 residuals and fitted Fourier trends"
            local l1 "Residual u{sub:it}"
        }
        local cols = ceil(sqrt(min(`N', 30)))
        twoway (line y time, lcolor(gs10) lwidth(thin)) ///
               (line f time, lcolor(navy) lwidth(medthick)) ///
               (line g time, lcolor(dkorange) lwidth(medium) lpattern(dash)), ///
            by(unit, note("`nt'") graphregion(color(white)) cols(`cols') legend(pos(6)) ///
                title("`ft'", size(medsmall))) ///
            ytitle("`yt'") xtitle("") ylabel(, angle(0) nogrid labsize(vsmall)) xlabel(#3, labsize(vsmall)) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) ///
            legend(order(1 "`l1'" 2 "Fourier trend, k{sub:i}" 3 "Fourier trend, k = 1") rows(1) size(small) region(lcolor(white))) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- freq
program define _xffp_freq
    syntax, unit(name) units(string asis) st(string asis) name(string) [COINT]
    local rl "Unit root rejected (5%)"
    if ("`coint'" != "") local rl "No cointegration rejected (5%)"
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xffp_labs, n(`N') units(`units')
        gen byte r1 = u6 <= 0.05 & !missing(u6)
        gsort -u2 lab
        gen double pos = _n
        local ylab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local ylab `"`ylab' `i' "`li'""'
        }
        local ytop = `N' + 0.5
        local ls "small"
        if (`N' > 12) local ls "vsmall"
        if (`N' > 30) local ls "tiny"
        twoway (dropline u2 pos if r1, horizontal base(0) lcolor(navy%40) msymbol(O) mcolor(navy)) ///
               (dropline u2 pos if !r1, horizontal base(0) lcolor(navy%40) msymbol(Oh) mcolor(navy)), ///
            xline(1, lcolor(dkorange) lpattern(dash)) `st' ytitle("") xtitle("Fractional frequency k{sub:i}") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("Estimated frequencies by unit", size(medsmall)) ///
            legend(order(1 "`rl'" 2 "Not rejected") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Dashed: the homogeneous frequency k = 1. Small k: one slow swing; large k: several swings or sharp breaks.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- ssr profile
program define _xffp_ssr
    syntax, prof(name) kg(name) unit(name) units(string asis) st(string asis) name(string)
    tempname P K U
    matrix `P' = `prof'
    matrix `K' = `kg'
    matrix `U' = `unit'
    local N = colsof(`P')
    local nk = colsof(`K')
    preserve
    quietly {
        clear
        matrix `K' = `K''
        svmat double `P', name(p)
        svmat double `K', name(k)
        rename k1 k
        reshape long p, i(k) j(unit)
        sort unit k
        gen double mk = .
        gen double my = .
        forvalues i = 1/`N' {
            local kk = `U'[`i', 2]
            replace mk = k if unit == `i' & abs(k - `kk') < 1e-8
            replace my = p if unit == `i' & abs(k - `kk') < 1e-8
        }
        summarize p, meanonly
        local hi = r(max)
        local yl "1 1.1 1.25 1.5 2 3 5 10 20 50 100"
        if (`hi' < 1.6) local yl "1 1.05 1.1 1.15 1.2 1.25 1.3 1.4 1.5"
        local yy ""
        foreach v of local yl {
            if (`v' <= `hi' * 1.05) local yy "`yy' `v'"
        }
        twoway (line p k, connect(L) lcolor(navy%40) lwidth(medthin)) ///
               (scatter my mk, msymbol(D) mcolor(maroon) msize(small)), ///
            xline(1, lcolor(dkorange) lpattern(dash)) `st' yscale(log) ylabel(`yy', angle(0) nogrid labsize(small)) ///
            ytitle("SSR(k) / min SSR (log scale)") xtitle("Frequency k") ///
            title("Frequency search (SSR profile)", size(medsmall)) legend(off) ///
            note("One curve per unit, at its chosen lag order. Diamonds: chosen k{sub:i} (minimum SSR). Dashed: k = 1.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- units
program define _xffp_units
    syntax, unit(name) units(string asis) st(string asis) name(string)
    tempname U
    matrix `U' = `unit'
    local N = rowsof(`U')
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        _xffp_labs, n(`N') units(`units')
        gen byte r1 = u6 <= 0.05 & !missing(u6)
        gen byte r2 = u9 <= 0.05 & !missing(u9)
        gsort -u3
        gen double pos = _n
        gen double p1 = pos - 0.12
        gen double p2 = pos + 0.12
        local ylab ""
        forvalues i = 1/`N' {
            local li = lab[`i']
            local ylab `"`ylab' `i' "`li'""'
        }
        local ytop = `N' + 0.5
        local ls "small"
        if (`N' > 12) local ls "vsmall"
        if (`N' > 30) local ls "tiny"
        twoway (scatter p1 u3 if r1, msymbol(O) mcolor(navy)) ///
               (scatter p1 u3 if !r1, msymbol(Oh) mcolor(navy)) ///
               (scatter p2 u8 if r2, msymbol(D) mcolor(dkorange) msize(small)) ///
               (scatter p2 u8 if !r2, msymbol(Dh) mcolor(dkorange) msize(small)), ///
            `st' ytitle("") xtitle("t ratio of {&rho}{sub:i}") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("Individual statistics by unit", size(medsmall)) ///
            legend(order(1 "t{sub:i}, k{sub:i}" 3 "t{sub:i}, k = 1") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Filled: rejects at 5% (bootstrap p-value of the unit).", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- dist
program define _xffp_dist
    syntax, boot(name) cv(name) tbar(real) tbar1(real) st(string asis) name(string) [single]
    tempname B Q
    matrix `B' = `boot'
    matrix `Q' = `cv'
    preserve
    quietly {
        clear
        svmat double `B', name(b)
        local R = _N
        local gl ""
        local nk = 2
        if ("`single'" != "") local nk = 1
        forvalues k = 1/`nk' {
            local o = `tbar'
            if (`k' == 2) local o = `tbar1'
            local q = `Q'[`k', 2]
            local tl "t-bar, heterogeneous k{sub:i}"
            if (`k' == 2) local tl "t-bar, homogeneous k = 1"
            _xffp_xl b`k' `o'
            local xl "`r(xl)'"
            local of : di %6.3f `o'
            local gn "_ffd`k'"
            if ("`single'" != "") local gn "`name'"
            local nt ""
            if ("`single'" != "") local nt `"note("Maroon: observed (`of'). Dashed: bootstrap 5% critical value. B = `R'.", size(vsmall))"'
            twoway (histogram b`k', color(navy%25) lcolor(navy%40) bin(30)) ///
                   (kdensity b`k', lcolor(navy) lwidth(medthick)), ///
                xline(`o', lcolor(maroon) lwidth(thick)) xline(`q', lpattern(dash) lcolor(gs6)) ///
                `st' `xl' legend(off) ytitle("Density") xtitle("") ///
                title("`tl'", size(medsmall)) `nt' name(`gn', replace) nodraw
            local gl "`gl' `gn'"
        }
        if ("`single'" == "") {
            graph combine `gl', cols(2) graphregion(color(white)) ///
                title("Sieve-bootstrap distributions (B = `R')", size(medsmall)) ///
                note("Maroon: observed statistic. Dashed: 5% critical value. k{sub:i} is re-chosen in every replication.", size(vsmall)) ///
                name(`name', replace) xsize(12) ysize(4.5) nodraw
            graph drop `gl'
        }
    }
    restore
end

program define _xffp_xl, rclass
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
