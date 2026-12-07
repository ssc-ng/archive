*! _xtptcointplot_ls 1.0.0  03dec2026
*! Graphs after xtptcoint urt, method(lstt) (Omay, Hasanov and Shin 2018) and
*! method(lsttestar) (Omay and Ucar 2023)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   trends      the series with the fitted logistic smooth transition trend
*   transition  the estimated transition functions S_it with their midpoints
*   units       t_i and CCE t_i by unit with the 5% critical values
*   params      transition speed against the midpoint date: the break map
*   dist        bootstrap / simulated null distributions of the panel statistics
*   detrended   the series net of the smooth trend (the input of step 2)
*   all         dashboard

program define _xtptcointplot_ls
    version 14.0
    syntax [anything], UNIT(name) PAR(name) Y(name) FIT(name) SFUN(name) CV(name) ///
        TBAR(real) TCCE(real) STAT(integer) MODel(string) T0(real) DELta(real)      ///
        [BOOT(name) SIM(name) UNITS(string asis) DEPVAR(string) IVAR(string)         ///
        TVAR(string) NAME(string) EXPort(string) WIDth(integer 3000) noDRAW]

    if ("`anything'" == "") local anything "all"
    local valid "trends transition units params dist detrended all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after method(lstt): `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "trends transition units params"
        if ("`boot'`sim'" != "") local types "trends transition units dist"
        local dash 1
    }
    local tf "%9.0g"
    capture confirm variable `tvar'
    if (!_rc & "`tvar'" != "") local tf : format `tvar'
    local sn "ADF"
    local ttl "Omay-Hasanov-Shin (2018) LSTT panel unit-root test"
    if (`stat' == 2) {
        local sn "KSS"
        local ttl "Omay-Ucar (2023) LSTT-ESTAR panel unit-root test"
    }
    local st "graphregion(color(white) margin(small)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_ls_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        local made 1
        if ("`t'" == "trends" | "`t'" == "detrended") {
            _xlsp_panel, y(`y') fit(`fit') par(`par') units(`units') t0(`t0') delta(`delta') ///
                tf(`tf') depvar(`depvar') model(`model') name(`nm') which(`t')
        }
        if ("`t'" == "transition") {
            _xlsp_trans, sfun(`sfun') par(`par') unit(`unit') units(`units') t0(`t0') ///
                delta(`delta') tf(`tf') st(`st') name(`nm')
        }
        if ("`t'" == "units") {
            _xlsp_units, unit(`unit') cv(`cv') units(`units') sn(`sn') st(`st') name(`nm')
        }
        if ("`t'" == "params") {
            _xlsp_params, unit(`unit') par(`par') units(`units') tf(`tf') st(`st') name(`nm')
        }
        if ("`t'" == "dist") {
            if ("`boot'`sim'" == "") {
                di as txt "(dist: no bootstrap or simulated distribution; rerun with reps() or cvreps() > 0)"
                local made 0
            }
            else {
                local one ""
                if (`dash') local one "single"
                local bs ""
                if ("`boot'" != "") local bs "boot(`boot')"
                if ("`sim'" != "") local bs "`bs' sim(`sim')"
                _xlsp_dist, `bs' cv(`cv') tbar(`tbar') tcce(`tcce') sn(`sn') st(`st') name(`nm') `one'
            }
        }
        if (`made') {
            local gl "`gl' `nm'"
            if (`dash' == 0) {
                if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
                if (`"`export'"' != "") _xlsp_export `nm' `"`export'"' `width'
            }
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("`ttl'", size(medsmall)) xsize(12) ysize(8.5) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xlsp_export `dn' `"`export'"' `width'
    }
end

program define _xlsp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

* ---------------------------------------------- long data from the n x N matrices
program define _xlsp_long
    syntax, y(name) fit(name) sfun(name) units(string asis) t0(real) delta(real) tf(string)
    tempname Y F S
    matrix `Y' = `y'
    matrix `F' = `fit'
    matrix `S' = `sfun'
    local n = rowsof(`Y')
    local N = colsof(`Y')
    clear
    svmat double `Y', name(y)
    svmat double `F', name(f)
    svmat double `S', name(s)
    gen long k = _n
    reshape long y f s, i(k) j(unit)
    gen double time = `t0' + (k - 1) * `delta'
    format time `tf'
    capture label drop _xlspu
    forvalues i = 1/`N' {
        local w : word `i' of `units'
        local w = subinstr("`w'", "_", " ", .)
        label define _xlspu `i' "`w'", add
    }
    label values unit _xlspu
    sort unit k
end

* ---------------------------------------------- trends / detrended
program define _xlsp_panel
    syntax, y(name) fit(name) par(name) units(string asis) t0(real) delta(real) tf(string) ///
        model(string) name(string) which(string) [depvar(string)]
    tempname P
    matrix `P' = `par'
    local N = rowsof(`P')
    local nc = colsof(`P')
    preserve
    quietly {
        _xlsp_long, y(`y') fit(`fit') sfun(`fit') units(`units') t0(`t0') delta(`delta') tf(`tf')
        local n = _N / `N'
        // the fitted trend at the transition midpoint (S = 0.5)
        gen double mid = .
        forvalues i = 1/`N' {
            local km = round(`P'[`i', 2] * `n')
            local km = max(1, min(`n', `km'))
            replace mid = f if unit == `i' & k == `km'
        }
        local nt ""
        if (`N' > 30) {
            keep if unit <= 30
            local nt "First 30 units shown."
        }
        local yt "`depvar'"
        if ("`yt'" == "") local yt "y"
        local cols = ceil(sqrt(min(`N', 30)))
        if ("`which'" == "trends") {
            twoway (line y time, lcolor(gs9) lwidth(thin)) ///
                   (line f time, lcolor(navy) lwidth(medthick)) ///
                   (scatter mid time, msymbol(D) mcolor(maroon) msize(small)), ///
                by(unit, note("`nt'") graphregion(color(white)) cols(`cols') legend(pos(6)) ///
                    title("Series and fitted smooth transition trend (Model `model')", size(medsmall))) ///
                ytitle("`yt'") xtitle("") ylabel(, angle(0) nogrid labsize(vsmall)) xlabel(#3, labsize(vsmall)) ///
                subtitle(, size(small) fcolor(gs15) lcolor(white)) ///
                legend(order(1 "Series" 2 "LSTT trend (NLS, step 1)" 3 "Midpoint, S = 0.5") rows(1) size(small) region(lcolor(white))) ///
                name(`name', replace) nodraw
        }
        else {
            gen double x = y - f
            twoway (line x time, lcolor(navy) lwidth(thin)), ///
                yline(0, lcolor(gs10)) ///
                by(unit, note("Residuals of the step 1 NLS fit; step 2 tests them for a unit root. `nt'", size(vsmall)) ///
                    graphregion(color(white)) cols(`cols') ///
                    title("Series net of the smooth transition trend", size(medsmall))) ///
                ytitle("x{sub:it}") xtitle("") ylabel(, angle(0) nogrid labsize(vsmall)) xlabel(#3, labsize(vsmall)) ///
                subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
        }
    }
    restore
end

* ---------------------------------------------- transition functions
program define _xlsp_trans
    syntax, sfun(name) par(name) unit(name) units(string asis) t0(real) delta(real) ///
        tf(string) st(string asis) name(string)
    tempname P U
    matrix `P' = `par'
    matrix `U' = `unit'
    local N = rowsof(`P')
    local nc = colsof(`P')
    preserve
    quietly {
        _xlsp_long, y(`sfun') fit(`sfun') sfun(`sfun') units(`units') t0(`t0') delta(`delta') tf(`tf')
        gen double mx = .
        gen double my = .
        gen str20 ml = ""
        forvalues i = 1/`N' {
            replace mx = `P'[`i', `nc'] if unit == `i' & k == 1
            replace my = 0.5 if unit == `i' & k == 1
            local w : word `i' of `units'
            replace ml = subinstr("`w'", "_", " ", .) if unit == `i' & k == 1
        }
        local mlab "mlabel(ml) mlabsize(vsmall) mlabcolor(gs5) mlabangle(45)"
        if (`N' > 20) local mlab ""
        twoway (line s time, connect(L) lcolor(navy%45) lwidth(medthin)) ///
               (scatter my mx, msymbol(D) mcolor(maroon) msize(small) `mlab'), ///
            yline(0.5, lcolor(gs12) lpattern(dot)) `st' graphregion(margin(l=2 r=6 t=2 b=2)) ///
            ytitle("S{sub:it}") xtitle("") yscale(range(0 1.05)) ylabel(0(0.25)1, angle(0) nogrid labsize(small)) ///
            title("Estimated transition functions", size(medsmall)) legend(off) ///
            note("S{sub:it} = 1/(1 + exp(-{&gamma}{sub:i}(t - {&tau}{sub:i}T))). Diamonds: midpoints {&tau}{sub:i}T; steep curves are sharp breaks.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- units
program define _xlsp_units
    syntax, unit(name) cv(name) units(string asis) sn(string) st(string asis) name(string)
    tempname U Q
    matrix `U' = `unit'
    matrix `Q' = `cv'
    local N = rowsof(`U')
    local c1 = `Q'[1, 2]
    local c2 = `Q'[4, 2]
    preserve
    quietly {
        clear
        svmat double `U', name(u)
        gen str20 lab = ""
        forvalues i = 1/`N' {
            local w : word `i' of `units'
            replace lab = subinstr("`w'", "_", " ", .) in `i'
        }
        // rejection: bootstrap p-value if available, else the simulated one
        gen double pr = u4
        replace pr = u5 if missing(pr)
        gen byte r1 = pr <= 0.05 & !missing(pr)
        gsort -u2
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
        local xl ""
        if (!missing(`c1')) local xl "xline(`c1', lcolor(navy) lpattern(dash))"
        if (!missing(`c2')) local xl "`xl' xline(`c2', lcolor(maroon) lpattern(shortdash))"
        local c1f : di %5.2f `c1'
        local c2f : di %5.2f `c2'
        local nt "Dashed: simulated 5% critical values (t_i `c1f', CCE t_i `c2f'). Filled: rejects at 5%."
        if (missing(`c1')) local nt "Filled: rejects at 5% (bootstrap p-value)."
        else local nt "Dashed: simulated 5% critical values (t_i `c1f', CCE t_i `c2f'). Filled: t_i rejects at 5% (bootstrap p)."
        twoway (scatter p1 u2 if r1, msymbol(O) mcolor(navy)) ///
               (scatter p1 u2 if !r1, msymbol(Oh) mcolor(navy)) ///
               (scatter p2 u3, msymbol(D) mcolor(maroon%80) msize(small)), ///
            `xl' `st' ytitle("") xtitle("t ratio") ///
            ylabel(`ylab', angle(0) labsize(`ls') nogrid) yscale(reverse range(0.5 `ytop')) ///
            title("Individual `sn' statistics by unit", size(medsmall)) ///
            legend(order(1 "t{sub:i} (reject)" 2 "t{sub:i}" 3 "CCE t{sub:i}") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("`nt'", size(vsmall)) name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- params: the break map
program define _xlsp_params
    syntax, unit(name) par(name) units(string asis) tf(string) st(string asis) name(string)
    tempname U P
    matrix `U' = `unit'
    matrix `P' = `par'
    local N = rowsof(`P')
    local nc = colsof(`P')
    preserve
    quietly {
        clear
        set obs `N'
        gen double g = .
        gen double md = .
        gen double pr = .
        gen str20 lab = ""
        forvalues i = 1/`N' {
            replace g = `P'[`i', 1] in `i'
            replace md = `P'[`i', `nc'] in `i'
            local p = `U'[`i', 4]
            if (missing(`p')) local p = `U'[`i', 5]
            replace pr = `p' in `i'
            local w : word `i' of `units'
            replace lab = subinstr("`w'", "_", " ", .) in `i'
        }
        format md `tf'
        gen byte r1 = pr <= 0.05 & !missing(pr)
        local ml "mlabel(lab) mlabsize(vsmall) mlabcolor(gs5)"
        if (`N' > 25) local ml ""
        summarize g, meanonly
        local glo = r(min) / 1.3
        local ghi = r(max) * 1.3
        local yl ""
        foreach v in 0.001 0.002 0.005 0.01 0.02 0.05 0.1 0.2 0.5 1 2 5 10 20 50 100 {
            if (`v' >= `glo' & `v' <= `ghi') local yl "`yl' `v'"
        }
        if ("`yl'" == "") local yl "#4"
        twoway (scatter g md if r1, msymbol(O) mcolor(navy) `ml') ///
               (scatter g md if !r1, msymbol(Oh) mcolor(navy) `ml'), ///
            `st' graphregion(margin(l=2 r=6 t=2 b=2)) yscale(log range(`glo' `ghi')) ylabel(`yl', angle(0) nogrid labsize(small)) ytitle("Speed of transition {&gamma}{sub:i} (log scale)") xtitle("Midpoint of the transition") ///
            title("Break map: timing and speed of the smooth breaks", size(medsmall)) ///
            legend(order(1 "Unit root rejected (5%)" 2 "Not rejected") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("Large {&gamma}: nearly sharp break; small {&gamma}: gradual shift spread over many periods.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------- dist
program define _xlsp_dist
    syntax, cv(name) tbar(real) tcce(real) sn(string) st(string asis) name(string) ///
        [boot(name) sim(name) single]
    tempname Q B M
    matrix `Q' = `cv'
    preserve
    quietly {
        clear
        local gl ""
        local pan ""
        if ("`boot'" != "") local pan "1"
        if ("`sim'" != "") {
            if ("`boot'" == "") local pan "2"
            local pan "`pan' 3"
        }
        if ("`single'" != "") local pan : word 1 of `pan'
        local np : word count `pan'
        foreach k of local pan {
            clear
            if (`k' == 1) {
                matrix `B' = `boot'
                svmat double `B', name(v)
                local o = `tbar'
                local q = `Q'[3, 2]
                local tl "t-bar (`sn'), sieve bootstrap"
            }
            if (`k' == 2) {
                matrix `M' = `sim'
                svmat double `M', name(v)
                local o = `tbar'
                local q = `Q'[2, 2]
                local tl "t-bar (`sn'), simulated"
            }
            if (`k' == 3) {
                matrix `M' = `sim'
                svmat double `M', name(w)
                rename w2 v1
                local o = `tcce'
                local q = `Q'[5, 2]
                local tl "CCE t-bar (`sn'), simulated"
            }
            local R = _N
            _xlsp_xl v1 `o'
            local xl "`r(xl)'"
            local of : di %6.3f `o'
            local gn "_lsd`k'"
            if (`np' == 1) local gn "`name'"
            local nt ""
            if (`np' == 1) local nt `"note("Maroon: observed (`of'). Dashed: 5% critical value. R = `R'.", size(vsmall))"'
            twoway (histogram v1, color(navy%25) lcolor(navy%40) bin(30)) ///
                   (kdensity v1, lcolor(navy) lwidth(medthick)), ///
                xline(`o', lcolor(maroon) lwidth(thick)) xline(`q', lpattern(dash) lcolor(gs6)) ///
                `st' `xl' legend(off) ytitle("Density") xtitle("") ///
                title("`tl'", size(medsmall)) `nt' name(`gn', replace) nodraw
            local gl "`gl' `gn'"
        }
        if (`np' > 1) {
            graph combine `gl', cols(`np') graphregion(color(white)) ///
                title("Null distributions of the panel statistics", size(medsmall)) ///
                note("Maroon: observed statistic. Dashed: 5% critical value. The bootstrap re-estimates the trend in every replication.", size(vsmall)) ///
                name(`name', replace) xsize(12) ysize(4.5) nodraw
            graph drop `gl'
        }
    }
    restore
end

program define _xlsp_xl, rclass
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
