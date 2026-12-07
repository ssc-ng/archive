*! _xtptcointplot_run 1.0.0  03dec2026
*! Graph driver for xtptcoint urt (called by xtptcointplot and by the graph
*! option of xtptcoint urt)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   dist        sieve-bootstrap distribution of the panel statistics
*   units       individual statistics against the 5% critical value
*   pvalues     individual bootstrap p-values
*   transition  estimated adjustment function phi(y_{t-1}) by unit:
*               UO ESTAR eq. (2); EO AESTAR eq. (2.1) (Sollis 2009, Fig. 2)
*   asymmetry   phi1_i against phi2_i from the auxiliary regression (EO only)
*   series      the demeaned/detrended series, coloured by classification
*   spsm        sequential panel selection path (Chortareas-Kapetanios 2009)
*   all         dashboard
* With the cointegration test (xtptcoint test, method(estar); Omay, Hasanov &
* Ucar 2014) the same graphs describe the stage-1 residuals; series then
* plots the residuals and no unit-root critical values are drawn.

program define _xtptcointplot_run
    version 14.0
    syntax [anything], UNIT(name) NLFIT(name) METHOD(string) DET(string)     ///
        TLEN(integer) OBS1(real) [OBS2(real 0) OBS3(real 0) BOOT(name)          ///
        BOOTA(name) SPSM(name) UNITS(string asis) DEPVAR(string) IVAR(string)   ///
        TVAR(string) NAME(string) EXPort(string) WIDth(integer 3000) noDRAW     ///
        BYUNIT LEVel(real 10) COINT(name) CTIME(name)]
    local co = ("`coint'" != "")

    local meth = cond("`method'" == "uo", 1, 2)
    local cs = cond("`det'" == "none", 1, cond("`det'" == "intercept", 2, 3))
    if ("`anything'" == "") local anything "all"
    local valid "dist units pvalues transition asymmetry series spsm all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available: `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types ""
        if ("`boot'" != "") local types "dist"
        local types "`types' units transition"
        if (`co') local types "`types' series"
        if (`meth' == 2) local types "`types' asymmetry"
        if ("`spsm'" != "") local types "`types' spsm"
        local dash 1
    }

    // common style (same family as xtpstrplot)
    local st "graphregion(color(white) margin(small)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local common `"unit(`unit') nlfit(`nlfit') meth(`meth') cs(`cs') tlen(`tlen') units(`units') st(`st') co(`co')"'

    local gl ""
    foreach t of local types {
        local nm "xtptcoint_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        local made 1
        if ("`t'" == "dist") {
            if ("`boot'" == "") {
                di as txt "(dist: no bootstrap distribution; rerun with reps() > 0)"
                local made 0
            }
            else {
                local one ""
                if (`dash') local one "single"
                _xpcp_dist, `common' boot(`boot') boota(`boota') obs1(`obs1') obs2(`obs2') obs3(`obs3') name(`nm') `one'
            }
        }
        if ("`t'" == "units") _xpcp_units, `common' name(`nm')
        if ("`t'" == "pvalues") {
            if ("`boot'" == "") {
                di as txt "(pvalues: no bootstrap p-values; rerun with reps() > 0)"
                local made 0
            }
            else _xpcp_pvalues, `common' name(`nm')
        }
        if ("`t'" == "transition") _xpcp_transition, `common' name(`nm') `byunit'
        if ("`t'" == "asymmetry") {
            if (`meth' == 1) {
                di as txt "(asymmetry: available after method(eo) only)"
                local made 0
            }
            else _xpcp_asymmetry, `common' name(`nm')
        }
        if ("`t'" == "series") {
            capture confirm variable `depvar' `ivar' `tvar'
            if (`co') _xpcp_rseries, `common' name(`nm') resid(`coint') ctime(`ctime')
            else if (_rc | "`depvar'" == "") {
                di as txt "(series: the data used by xtptcoint urt are not in memory)"
                local made 0
            }
            else _xpcp_series, `common' name(`nm') depvar(`depvar') ivar(`ivar') tvar(`tvar') spsm(`spsm')
        }
        if ("`t'" == "spsm") {
            if ("`spsm'" == "") {
                di as txt "(spsm: rerun xtptcoint urt with the spsm option)"
                local made 0
            }
            else _xpcp_spsm, `common' name(`nm') spsm(`spsm') level(`level')
        }
        if (`made') {
            local gl "`gl' `nm'"
            if (`dash' == 0) {
                if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
                if (`"`export'"' != "") _xpcp_export `nm' `"`export'"' `width'
            }
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        local ttl = cond(`meth' == 1, "Ucar-Omay (2009) panel ESTAR unit-root test", ///
            "Emirmahmutoglu-Omay (2014) panel AESTAR unit-root test")
        if (`co') local ttl "Omay-Hasanov-Ucar (2014) panel ESTAR cointegration test"
        local ng : word count `gl'
        local nc = cond(`ng' <= 2, 2, cond(`ng' == 4, 2, 3))
        local ys = cond(`ng' <= 3, 5, 8)
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(`nc') ///
            title("`ttl'", size(medsmall)) xsize(12) ysize(`ys') iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xpcp_export `dn' `"`export'"' `width'
    }
end

* export by file extension: .png/.tif (width in pixels), .pdf, .eps, .svg
program define _xpcp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") {
        graph export `"`file'"', replace name(`gname') width(`width')
    }
    else {
        graph export `"`file'"', replace name(`gname')
    }
end

* 5% critical value of the individual statistic
program define _xpcp_cv, rclass
    args meth cs tlen
    if (`meth' == 1) {
        local cv = cond(`cs' == 1, -2.22, cond(`cs' == 2, -2.93, -3.40))
        return local lab "KSS (2003) 5% asymptotic critical value"
    }
    else {
        local r = cond(`tlen' - 1 <= 75, 1, cond(`tlen' - 1 <= 150, 2, cond(`tlen' - 1 <= 400, 3, 4)))
        if (`cs' == 1) local cv : word `r' of 4.464 4.365 4.297 4.246
        if (`cs' == 2) local cv : word `r' of 4.886 4.954 4.971 4.557
        if (`cs' == 3) local cv : word `r' of 6.546 6.463 6.597 6.292
        return local lab "Sollis (2009) 5% critical value"
    }
    return scalar cv = `cv'
end

* unit-level data set: stat, p-value, label, significance, position
program define _xpcp_unitdata
    syntax, unit(name) meth(integer) cs(integer) tlen(integer) units(string asis) [sortby(string) co(integer 0)]
    local N = rowsof(`unit')
    local cst = cond(`meth' == 1, colnumb(`unit', "t_NL"), colnumb(`unit', "F_AE"))
    local cp = cond(`meth' == 1, colnumb(`unit', "p_boot"), colnumb(`unit', "p_boot_F"))
    _xpcp_cv `meth' `cs' `tlen'
    local cv = r(cv)
    clear
    quietly {
        set obs `N'
        gen int k = _n
        gen double stat = .
        gen double pb = .
        gen str60 lab = ""
        forvalues i = 1/`N' {
            replace stat = `unit'[`i', `cst'] in `i'
            replace pb = `unit'[`i', `cp'] in `i'
            local u : word `i' of `units'
            replace lab = `"`u'"' in `i'
        }
        gen byte sig = (pb <= 0.05) if !missing(pb)
        if (`meth' == 1) replace sig = (stat <= `cv') if missing(pb)
        else replace sig = (stat >= `cv') if missing(pb)
        if (`co') replace sig = 0 if missing(pb)
    }
end

program define _xpcp_poslabel
    // value label for pos from lab, in the current sort order
    quietly {
        gen int pos = _n
        capture label drop _xpcul
        forvalues i = 1/`=_N' {
            local l = lab[`i']
            label define _xpcul `i' `"`l'"', add
        }
        label values pos _xpcul
    }
end

* ---------------------------------------------------------------- dist
program define _xpcp_dist
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) boot(name) obs1(real) obs2(real) obs3(real) name(string) [boota(name) single]
    tempname B A
    matrix `B' = `boot'
    local gl ""
    preserve
    quietly {
        clear
        svmat double `B', name(bs)
        drop if missing(bs1)
        local nb = _N
        if (`meth' == 1) {
            local k1 1
            local k2 3
            local t1 "t-bar{sub:NL}"
            local o2 = `obs3'
        }
        else {
            local k1 1
            local t1 "F-bar{sub:AE}"
        }
        _pctile bs`k1', p(5 95)
        local q1 = cond(`meth' == 1, r(r1), r(r2))
        local o1f : di %6.3f `obs1'
        local o2f : di %6.3f `obs3'
        local qq = cond(`meth' == 1, "5%", "95%")
        twoway (histogram bs`k1', color(navy%25) lcolor(navy%40) bin(30)) ///
               (kdensity bs`k1', lcolor(navy) lwidth(medthick)), ///
            xline(`obs1', lcolor(maroon) lwidth(thick)) xline(`q1', lpattern(dash) lcolor(gs6)) ///
            xscale(range(`obs1')) ///
            xtitle("`t1'") ytitle("Density") legend(off) `st' ///
            title("Bootstrap distribution of `t1'", size(medsmall)) ///
            note("Maroon: observed (`o1f'). Dashed: bootstrap `qq' quantile. B = `nb'.", size(vsmall)) ///
            name(`name'_1, replace) nodraw
        local gl "`name'_1"
        if (`meth' == 1 & "`single'" == "" & `co') {
            _pctile bs`k2', p(5)
            local q2 = r(r1)
            twoway (histogram bs`k2', color(navy%25) lcolor(navy%40) bin(30)) ///
                   (kdensity bs`k2', lcolor(navy) lwidth(medthick)), ///
                xline(`o2', lcolor(maroon) lwidth(thick)) xline(`q2', lpattern(dash) lcolor(gs6)) ///
                xscale(range(`o2')) xtitle("Z-bar") ytitle("Density") legend(off) `st' ///
                title("Bootstrap distribution of Z-bar", size(medsmall)) ///
                note("Maroon: observed (`o2f'). Dashed: bootstrap 5% quantile.", size(vsmall)) ///
                name(`name'_2, replace) nodraw
            local gl "`gl' `name'_2"
        }
        if (`meth' == 1 & "`single'" == "" & !`co') {
            _pctile bs`k2', p(5)
            local q2 = r(r1)
            twoway (histogram bs`k2', color(navy%25) lcolor(navy%40) bin(30)) ///
                   (kdensity bs`k2', lcolor(navy) lwidth(medthick)) ///
                   (function normalden(x), range(bs`k2') lcolor(gs8) lpattern(shortdash)), ///
                xline(`o2', lcolor(maroon) lwidth(thick)) xline(`q2', lpattern(dash) lcolor(gs6)) ///
                xscale(range(`o2')) ///
                xtitle("Z-bar") ytitle("Density") `st' ///
                legend(order(2 "bootstrap" 3 "N(0,1), UO Lemma 2") rows(1) size(small) pos(6) region(lcolor(white))) ///
                title("Bootstrap distribution of Z-bar", size(medsmall)) ///
                note("Maroon: observed (`o2f'). Dashed: bootstrap 5% quantile.", size(vsmall)) ///
                name(`name'_2, replace) nodraw
            local gl "`gl' `name'_2"
        }
        if (`meth' == 2 & "`boota'" != "" & "`single'" == "") {
            clear
            matrix `A' = `boota'
            svmat double `A', name(ta)
            drop if missing(ta1)
            _pctile ta1, p(2.5 97.5)
            local l = r(r1)
            local u = r(r2)
            twoway (histogram ta1, color(maroon%20) lcolor(maroon%40) bin(30)) ///
                   (kdensity ta1, lcolor(maroon) lwidth(medthick)), ///
                xline(`obs2', lcolor(navy) lwidth(thick)) xline(`l' `u', lpattern(dash) lcolor(gs6)) ///
                xscale(range(`obs2')) ///
                xtitle("t-bar{sub:as,AE}") ytitle("Density") legend(off) `st' ///
                title("Bootstrap distribution of t-bar{sub:as,AE}", size(medsmall)) ///
                note("Null: symmetric ESTAR (EO Sec. 3). Navy: observed. Dashed: 2.5%, 97.5%.", size(vsmall)) ///
                name(`name'_2, replace) nodraw
            local gl "`gl' `name'_2"
        }
    }
    restore
    local nc : word count `gl'
    graph combine `gl', rows(1) graphregion(color(white)) name(`name', replace) ///
        xsize(`=5 * `nc'') ysize(4) nodraw
    capture graph drop `gl'
end

* ---------------------------------------------------------------- units
program define _xpcp_units
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) name(string)
    _xpcp_cv `meth' `cs' `tlen'
    local cv = r(cv)
    local cvlab "`r(lab)'"
    local N = rowsof(`unit')
    local xt = cond(`meth' == 1, "t{sub:i,NL}", "F{sub:i,AE}")
    preserve
    quietly {
        _xpcp_unitdata, unit(`unit') meth(`meth') cs(`cs') tlen(`tlen') units(`units') co(`co')
        if (`meth' == 1) gsort -stat
        else gsort stat
        _xpcp_poslabel
        local siglab "bootstrap p {&le} 0.05"
        if (missing(pb[1])) local siglab "beyond the 5% critical value"
        local ls = cond(`N' > 25, "vsmall", "small")
        local gr "nogrid"
        local xr ""
        local l1 "dropline stat pos if sig == 1, horizontal lcolor(navy%60) mcolor(navy) msymbol(O)"
        local l0 "dropline stat pos if sig == 0, horizontal lcolor(gs11) mcolor(gs8) msymbol(Oh)"
        if (`meth' == 1) {
            // t statistics are negative and far from 0: Cleveland dot plot,
            // with a margin so that no marker sits on the frame
            local gr "grid glcolor(gs14) glpattern(solid)"
            local l1 "scatter pos stat if sig == 1, mcolor(navy) msymbol(O) msize(medlarge)"
            local l0 "scatter pos stat if sig == 0, mcolor(gs8) msymbol(Oh) msize(medlarge)"
            summarize stat, meanonly
            local lo = min(r(min), `cv')
            local hi = max(r(max), `cv')
            local pad = 0.06 * (`hi' - `lo' + 1e-8)
            local a = `lo' - `pad'
            local b = `hi' + `pad'
        }
        else {
            // F statistics are positive: the stems start at 0
            summarize stat, meanonly
            local lo = 0
            local hi = max(r(max), `cv')
            local b = `hi' + 0.06 * (`hi' + 1e-8)
            local a = 0
        }
        local xr "xscale(range(`a' `b'))"
        local ytop = `N' + 0.5
        local xl "xline(`cv', lpattern(dash) lcolor(maroon) lwidth(medthin))"
        local nt "Dashed: `cvlab'."
        if (`co') {
            local xl ""
            local nt "Stage-1 residuals: colour from the sieve bootstrap (no tabulated critical values)."
            if (missing(pb[1])) local siglab "bootstrap p {&le} 0.05"
        }
        twoway (`l1') (`l0'), `xr' yscale(range(0.5 `ytop')) ///
            `xl' `st' ///
            ylabel(1(1)`N', valuelabel angle(0) labsize(`ls') `gr') yscale(reverse) ///
            ytitle("") xtitle("`xt'") title("Individual statistics", size(medsmall)) ///
            legend(order(1 "`siglab'" 2 "not significant") rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("`nt'", size(vsmall)) name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------------------------- pvalues
program define _xpcp_pvalues
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) name(string)
    local N = rowsof(`unit')
    preserve
    quietly {
        _xpcp_unitdata, unit(`unit') meth(`meth') cs(`cs') tlen(`tlen') units(`units') co(`co')
        gsort pb
        _xpcp_poslabel
        local ls = cond(`N' > 25, "vsmall", "small")
        twoway (bar pb pos if pb <= 0.05, horizontal barwidth(0.7) color(navy)) ///
               (bar pb pos if pb > 0.05 & pb <= 0.10, horizontal barwidth(0.7) color(navy%45)) ///
               (bar pb pos if pb > 0.10, horizontal barwidth(0.7) color(gs12)), ///
            xline(0.05, lpattern(dash) lcolor(maroon)) xline(0.10, lpattern(shortdash) lcolor(gs8)) `st' ///
            ylabel(1(1)`N', valuelabel angle(0) labsize(`ls') nogrid) yscale(reverse) ///
            xscale(range(0 1)) xlabel(0 0.05 0.1 0.25 0.5 0.75 1, labsize(small)) ///
            ytitle("") xtitle("Sieve-bootstrap p-value") title("Individual bootstrap p-values", size(medsmall)) ///
            legend(order(1 "p {&le} 0.05" 2 "0.05 < p {&le} 0.10" 3 "p > 0.10") rows(1) size(small) pos(6) region(lcolor(white))) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------------------------- transition
* phi(y) = (1 - exp(-g y^2)) rho                                   (UO eq. 2)
* phi(y) = (1 - exp(-g1 y^2)) [S(g2,y) rho1 + (1 - S(g2,y)) rho2]  (EO eq. 2.1)
program define _xpcp_transition
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) name(string) [byunit]
    local N = rowsof(`unit')
    preserve
    quietly {
        _xpcp_unitdata, unit(`unit') meth(`meth') cs(`cs') tlen(`tlen') units(`units') co(`co')
        tempfile ud
        save `ud'
        clear
        local G = 101
        set obs `=`N' * `G''
        gen int k = ceil(_n / `G')
        bysort k: gen int j = _n
        gen double y = .
        gen double phi = .
        forvalues i = 1/`N' {
            local lo = `nlfit'[`i', colnumb(`nlfit', "y05")]
            local hi = `nlfit'[`i', colnumb(`nlfit', "y95")]
            replace y = `lo' + (j - 1) * (`hi' - `lo') / (`G' - 1) if k == `i'
            if (`meth' == 1) {
                local g = `nlfit'[`i', colnumb(`nlfit', "gamma")]
                local r = `nlfit'[`i', colnumb(`nlfit', "rho")]
                replace phi = (1 - exp(-`g' * y^2)) * `r' if k == `i'
            }
            else {
                local g1 = `nlfit'[`i', colnumb(`nlfit', "gamma1")]
                local g2 = `nlfit'[`i', colnumb(`nlfit', "gamma2")]
                local r1 = `nlfit'[`i', colnumb(`nlfit', "rho1")]
                local r2 = `nlfit'[`i', colnumb(`nlfit', "rho2")]
                replace phi = (1 - exp(-`g1' * y^2)) * ((1 / (1 + exp(-`g2' * y))) * `r1' ///
                    + (1 - 1 / (1 + exp(-`g2' * y))) * `r2') if k == `i'
            }
        }
        merge m:1 k using `ud', nogenerate keep(match)
        sort k j
        local ytt "{&phi}(y{sub:t-1}) = adjustment coefficient"
        local mdl = cond(`meth' == 1, "ESTAR, UO eq. (2)", "AESTAR, EO eq. (2.1)")
        local xtt = cond(`cs' == 1, "y{sub:t-1}", cond(`cs' == 2, "y{sub:t-1} - mean", "y{sub:t-1} - trend"))
        if (`co') local xtt "u{sub:t-1} (stage-1 residual)"
        if (`co') local ytt "{&phi}(u{sub:t-1}) = adjustment coefficient"
        if ("`byunit'" != "") {
            encode lab, gen(ulab)
            twoway (line phi y if sig == 1, lcolor(navy) lwidth(medthick)) ///
                   (line phi y if sig == 0, lcolor(gs9) lwidth(medthick)), ///
                by(ulab, note("") graphregion(color(white)) title("Estimated adjustment functions (`mdl')", size(medsmall)) ///
                legend(pos(6))) yline(0, lcolor(gs12)) xtitle("`xtt'") ytitle("{&phi}(y{sub:t-1})") ///
                ylabel(, angle(0) nogrid labsize(vsmall)) xlabel(, labsize(vsmall)) ///
                legend(order(1 "significant (5%)" 2 "not significant") rows(1) size(small) region(lcolor(white))) ///
                subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
        }
        else {
            local plots ""
            forvalues i = 1/`N' {
                local s = sig[(`i' - 1) * `G' + 1]
                local col = cond(`s' == 1, "navy%70", "gs11")
                local plots "`plots' (line phi y if k == `i', lcolor(`col') lwidth(medthick))"
            }
            // first significant / non-significant curves for the legend
            local i1 = 0
            local i0 = 0
            forvalues i = 1/`N' {
                local s = sig[(`i' - 1) * `G' + 1]
                if (`s' == 1 & `i1' == 0) local i1 = `i'
                if (`s' == 0 & `i0' == 0) local i0 = `i'
            }
            local lo ""
            if (`i1' > 0) local lo `"`lo' `i1' "significant (5%)""'
            if (`i0' > 0) local lo `"`lo' `i0' "not significant""'
            twoway `plots', yline(0, lcolor(gs12)) `st' xtitle("`xtt'") ytitle("`ytt'") ///
                title("Estimated adjustment functions", size(medsmall)) ///
                subtitle("`mdl', one curve per unit", size(small)) ///
                legend(order(`lo') rows(1) size(small) pos(6) region(lcolor(white))) ///
                note("Nonlinear least squares by unit (descriptive, as in Sollis 2009, Sec. 5). {&phi} = 0: unit root regime.", size(vsmall)) ///
                name(`name', replace) nodraw
        }
    }
    restore
end

* ---------------------------------------------------------------- asymmetry
program define _xpcp_asymmetry
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) name(string)
    local N = rowsof(`unit')
    preserve
    quietly {
        _xpcp_unitdata, unit(`unit') meth(`meth') cs(`cs') tlen(`tlen') units(`units') co(`co')
        gen double phi1 = .
        gen double phi2 = .
        forvalues i = 1/`N' {
            replace phi1 = `unit'[`i', colnumb(`unit', "phi1")] in `i'
            replace phi2 = `unit'[`i', colnumb(`unit', "phi2")] in `i'
        }
        summarize phi2, meanonly
        local ymx = max(abs(r(min)), abs(r(max)))
        summarize phi1, meanonly
        local xlo = r(min)
        local xhi = r(max)
        local xr = `xhi' - `xlo'
        if (`xr' <= 0) local xr = 1
        // head room for the labels placed above / below the markers
        local ytxt = 1.22 * `ymx'
        local ytxtn = -1.22 * `ymx'
        local ya = -1.28 * `ymx'
        local yb = 1.28 * `ymx'
        local xtxt = `xhi' + 0.25 * `xr'
        local xa = `xlo' - 0.25 * `xr'
        local xb = `xhi' + 0.25 * `xr'
        local ms = cond(`N' > 20, "vsmall", "small")
        // empty labelled layers break the renderer: add only non-empty ones
        local L ""
        local lo ""
        local j 0
        count if sig == 1
        if (r(N) > 0) {
            local L "`L' (scatter phi2 phi1 if sig == 1, mcolor(navy) msymbol(O))"
            local ++j
            local lo `"`lo' `j' "F{sub:i,AE} significant (5%)""'
        }
        count if sig == 0
        if (r(N) > 0) {
            local L "`L' (scatter phi2 phi1 if sig == 0, mcolor(gs8) msymbol(Oh))"
            local ++j
            local lo `"`lo' `j' "not significant""'
        }
        // unit labels as immediate layers: the graph is drawn after restore,
        // and a string mlabel() variable would no longer exist then
        // neighbours along phi1 get labels above / below in turn to limit overlap
        sort phi1
        forvalues i = 1/`N' {
            local yi = phi2[`i']
            local xi = phi1[`i']
            local li = lab[`i']
            local ci = cond(sig[`i'] == 1, "navy", "gs7")
            local lp = cond(mod(`i', 2) == 1, 12, 6)
            local L `"`L' (scatteri `yi' `xi' "`li'", msymbol(none) mlabpos(`lp') mlabsize(`ms') mlabcolor(`ci'))"'
        }
        twoway `L' ///
               (scatteri `ytxt' `xtxt' "faster reversion above equilibrium", msymbol(none) mlabpos(9) mlabsize(vsmall) mlabcolor(maroon)) ///
               (scatteri `ytxtn' `xtxt' "faster reversion below equilibrium", msymbol(none) mlabpos(9) mlabsize(vsmall) mlabcolor(maroon)), ///
            yline(0, lcolor(gs10)) `st' xscale(range(`xa' `xb')) yscale(range(`ya' `yb')) ///
            xtitle("{&phi}{sub:1,i} (y{sup:3} term)") ytitle("{&phi}{sub:2,i} (y{sup:4} term)") ///
            title("Asymmetry map (Sollis 2009, eq. 19)", size(medsmall)) ///
            legend(order(`lo') rows(1) size(small) pos(6) region(lcolor(white))) ///
            note("{&phi}{sub:2} = a({&rho}*{sub:2} - {&rho}*{sub:1}){&gamma}{sub:1}{&gamma}{sub:2}: its sign gives the side that adjusts faster. Series scaled by its s.d.", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------------------------- series
program define _xpcp_series
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) name(string) depvar(string) ivar(string) tvar(string) [spsm(name)]
    local N = rowsof(`unit')
    _xpcp_cv `meth' `cs' `tlen'
    local cv = r(cv)
    preserve
    quietly {
        tempvar yd tr cls
        gen double `yd' = .
        gen byte `cls' = .
        forvalues i = 1/`N' {
            local id = `unit'[`i', 1]
            local p = `unit'[`i', cond(`meth' == 1, colnumb(`unit', "p_boot"), colnumb(`unit', "p_boot_F"))]
            local s = cond(`meth' == 1, `unit'[`i', 3] <= `cv', `unit'[`i', 3] >= `cv')
            if (!missing(`p')) local s = (`p' <= 0.05)
            if ("`spsm'" != "") {
                local s 0
                forvalues r = 1/`=rowsof(`spsm')' {
                    if (`spsm'[`r', 6] == `i') local s 1
                }
            }
            replace `cls' = `s' if `ivar' == `id'
            if (`cs' == 1) replace `yd' = `depvar' if `ivar' == `id'
            if (`cs' == 2) {
                summarize `depvar' if `ivar' == `id', meanonly
                replace `yd' = `depvar' - r(mean) if `ivar' == `id'
            }
            if (`cs' == 3) {
                regress `depvar' `tvar' if `ivar' == `id'
                predict double `tr' if `ivar' == `id', resid
                replace `yd' = `tr' if `ivar' == `id'
                drop `tr'
            }
        }
        keep if !missing(`cls')
        local how = cond("`spsm'" != "", "SPSM classification", "bootstrap p {&le} 0.05")
        local ytt = cond(`cs' == 1, "`depvar'", cond(`cs' == 2, "`depvar' (demeaned)", "`depvar' (detrended)"))
        twoway (line `yd' `tvar' if `cls' == 1, lcolor(navy) lwidth(medthin)) ///
               (line `yd' `tvar' if `cls' == 0, lcolor(gs9) lwidth(medthin)), ///
            by(`ivar', note("") graphregion(color(white)) title("Series by unit", size(medsmall)) legend(pos(6))) ///
            yline(0, lcolor(gs13)) ytitle("`ytt'") xtitle("") ///
            ylabel(, angle(0) nogrid labsize(vsmall)) xlabel(, labsize(vsmall)) ///
            legend(order(1 "stationary (`how')" 2 "unit root") rows(1) size(small) region(lcolor(white))) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------------------------- rseries
* stage-1 residuals u_it by unit (cointegration test, OHU 2014 eq. 1)
program define _xpcp_rseries
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) name(string) resid(name) ctime(name)
    local N = rowsof(`unit')
    local n = rowsof(`resid')
    tempname R
    matrix `R' = `resid'
    preserve
    quietly {
        clear
        set obs `=`N' * `n''
        gen int k = ceil(_n / `n')
        bysort k: gen int j = _n
        gen double u = .
        gen double tt = .
        gen byte cls = 0
        gen str60 lab = ""
        forvalues i = 1/`N' {
            replace u = `R'[j, `i'] if k == `i'
            local p = `unit'[`i', colnumb(`unit', "p_boot")]
            if (!missing(`p')) replace cls = (`p' <= 0.05) if k == `i'
            local l : word `i' of `units'
            replace lab = `"`l'"' if k == `i'
        }
        replace tt = `ctime'[j, 1]
        // panels in the order of the units, not alphabetical
        capture label drop _xpcrl
        forvalues i = 1/`N' {
            local l : word `i' of `units'
            label define _xpcrl `i' `"`l'"', add
        }
        gen int ulab = k
        label values ulab _xpcrl
        twoway (line u tt if cls == 1, lcolor(navy) lwidth(medthin)) ///
               (line u tt if cls == 0, lcolor(gs9) lwidth(medthin)), ///
            by(ulab, note("") graphregion(color(white)) title("Stage-1 residuals by unit", size(medsmall)) legend(pos(6))) ///
            yline(0, lcolor(gs13)) ytitle("u{sub:it}") xtitle("") ///
            ylabel(, angle(0) nogrid labsize(vsmall)) xlabel(, labsize(vsmall)) ///
            legend(order(1 "cointegrated (bootstrap p {&le} 0.05)" 2 "not rejected") rows(1) size(small) region(lcolor(white))) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
    }
    restore
end

* ---------------------------------------------------------------- spsm
program define _xpcp_spsm
    syntax, unit(name) nlfit(name) meth(integer) cs(integer) tlen(integer) units(string asis) ///
        [co(integer 0)] st(string asis) name(string) spsm(name) level(real)
    tempname S
    matrix `S' = `spsm'
    local K = rowsof(`S')
    preserve
    quietly {
        clear
        set obs `K'
        gen int step = _n
        gen double stat = .
        gen double p = .
        gen str60 rem = ""
        forvalues r = 1/`K' {
            replace stat = `S'[`r', 2] in `r'
            replace p = `S'[`r', 3] in `r'
            local ix = `S'[`r', 6]
            if (!missing(`ix')) {
                local u : word `ix' of `units'
                replace rem = `"`u'"' in `r'
            }
            else replace rem = "(stop)" in `r'
        }
        local xl ""
        forvalues r = 1/`K' {
            local l = rem[`r']
            local xl `"`xl' `r' `"`l'"'"'
        }
        local lv = `level' / 100
        local sl = cond(`meth' == 1, "t-bar{sub:NL}", "F-bar{sub:AE}")
        twoway (connected stat step, lcolor(navy) mcolor(navy) msymbol(O) lwidth(medthick)), `st' ///
            xlabel(`xl', angle(45) labsize(small)) xtitle("unit removed at this step") ytitle("`sl'") ///
            title("Panel statistic", size(medsmall)) name(`name'_1, replace) nodraw
        twoway (connected p step, lcolor(maroon) mcolor(maroon) msymbol(D) lwidth(medthick)), `st' ///
            yline(`lv', lpattern(dash) lcolor(gs6)) ylabel(0(0.1)1) ///
            xlabel(`xl', angle(45) labsize(small)) xtitle("unit removed at this step") ytitle("bootstrap p-value") ///
            title("Bootstrap p-value", size(medsmall)) ///
            note("Dashed: stopping level `level'%.", size(vsmall)) name(`name'_2, replace) nodraw
    }
    restore
    graph combine `name'_1 `name'_2, rows(1) graphregion(color(white)) ///
        title("Sequential panel selection (Chortareas-Kapetanios 2009)", size(medsmall)) ///
        xsize(10) ysize(4.5) name(`name', replace) nodraw
    capture graph drop `name'_1 `name'_2
end
