*! _xtptcointplot_ecm 1.0.0  03dec2026
*! Graphs after xtptcoint ecm (PSTR-ECM, Bereau, Lopez-Villavicencio and
*! Mignon 2010)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Plot types
*   misalign    misalignment z_it over time by unit, with the location c when
*               z_t-1 is the transition variable (paper, Figs. 3-7, top)
*   gtime       transition function g(s_it) over time by unit (Figs. 3-7)
*   transition  g(s) against s with every observation, over the histogram of
*               the transition variable (Figs. 1-2)
*   speed       effective adjustment coefficient theta + theta* g(s) with a
*               delta-method band, against the linear theta
*   decay       deterministic adjustment of a misalignment z_0 (dx = 0, no
*               shocks) for small and large, positive and negative z_0:
*               nonlinear half-lives (transition variable z_t-1 only)
*   all         dashboard

program define _xtptcointplot_ecm
    version 14.0
    syntax [anything] [, NAME(string) EXPort(string) WIDth(integer 3000) noDRAW ///
        LEVel(real -1)]
    if ("`e(ecm_cmd)'" != "xtptcoint ecm") {
        di as err "results of {bf:xtptcoint ecm} not found; run it first"
        exit 301
    }
    local lev = c(level)
    if (`level' > 0) local lev = `level'
    local model "`e(ecm_model)'"
    local qtype "`e(ecm_qtype)'"
    if ("`anything'" == "") local anything "all"
    local valid "misalign gtime transition speed decay all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after xtptcoint ecm: `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local dash 1
        if ("`model'" == "linear") local types "misalign"
        else if ("`qtype'" == "ect") local types "transition speed decay gtime"
        else local types "transition speed gtime misalign"
    }
    if ("`model'" == "linear") {
        local other : subinstr local types "misalign" "", all word
        if (trim("`other'") != "") di as txt "(linear model: only {bf:misalign} is available)"
        local types "misalign"
        local dash 0
    }
    if ("`qtype'" != "ect") {
        local hasd : list posof "decay" in types
        if (`hasd') {
            di as txt "(decay needs the misalignment z_t-1 as the transition variable; skipped)"
            local types : list types - "decay"
        }
    }
    local st "graphregion(color(white) margin(l=2 r=6 t=2 b=2)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
    local gl ""
    foreach t of local types {
        local nm "xtptcoint_ecm_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        _xecp_`t', st(`st') name(`nm') lev(`lev') dash(`dash')
        local gl "`gl' `nm'"
        if (`dash' == 0) {
            if ("`draw'" == "" | `"`export'"' != "") graph display `nm'
            if (`"`export'"' != "") _xecp_export `nm' `"`export'"' `width'
        }
    }
    if (`dash' & "`gl'" != "") {
        local dn "xtptcoint_dashboard"
        if ("`name'" != "") local dn "`name'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
            title("PSTR error-correction model (Bereau et al. 2010)", size(medsmall)) ///
            xsize(12) ysize(8.5) iscale(*0.8) nodraw
        if ("`draw'" == "" | `"`export'"' != "") graph display `dn'
        if (`"`export'"' != "") _xecp_export `dn' `"`export'"' `width'
    }
end

program define _xecp_export
    args gname file width
    local ext = lower(substr(`"`file'"', strrpos(`"`file'"', ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export `"`file'"', replace name(`gname') width(`width')
    else graph export `"`file'"', replace name(`gname')
end

// transition function value at s (logistic, m = 1, 2; exponential)
program define _xecp_glist, rclass
    local m = e(m)
    local ft = e(ft)
    local gam = e(gamma)
    local c1 = e(c1)
    local c2 = `c1'
    if (`m' == 2) local c2 = e(c2)
    local ex "invlogit(`gam' * (@ - `c1'))"
    if (`m' == 2) local ex "invlogit(`gam' * (@ - `c1') * (@ - `c2'))"
    if (`ft' == 2) local ex "1 - exp(-`gam' * (@ - `c1')^2)"
    return local ex "`ex'"
    return local c1 = `c1'
    return local c2 = `c2'
end

// ---------------------------------------------------------------------------
program define _xecp_misalign
    syntax, st(string) name(string) lev(real) dash(integer)
    local z "`e(ecm_z)'"
    local iv "`e(ecm_ivar)'"
    local tv "`e(ecm_tvar)'"
    local cl ""
    if ("`e(ecm_model)'" == "pstr" & "`e(ecm_qtype)'" == "ect") {
        local cl "yline(`=e(c1)', lcolor(maroon) lpattern(dash))"
        if (e(m) == 2) local cl "yline(`=e(c1)' `=e(c2)', lcolor(maroon) lpattern(dash))"
    }
    preserve
    qui keep if `z' < .
    sort `iv' `tv'
    qui levelsof `iv', local(us)
    local nu : word count `us'
    local nt "dashed: location c of the transition; z > 0: y above its long-run value"
    if ("`cl'" == "") local nt "z > 0: y above its long-run value"
    if (`nu' <= 20 & `dash' == 0) {
        twoway line `z' `tv', lcolor(navy) lwidth(medthin) by(`iv', note("`nt'", size(vsmall)) ///
            graphregion(color(white)) title("Misalignment by unit", size(medium))) ///
            yline(0, lcolor(gs10)) `cl' ytitle("z{sub:it}") xtitle("") ///
            ylabel(, angle(0) nogrid labsize(vsmall)) xlabel(, labsize(vsmall)) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
    }
    else {
        twoway line `z' `tv', connect(L) lcolor(navy%35) lwidth(thin) ///
            yline(0, lcolor(gs10)) `cl' ytitle("z{sub:it}") xtitle("`tv'") ///
            title("Misalignment, all units", size(medium)) note("`nt'", size(vsmall)) ///
            legend(off) `st' name(`name', replace) nodraw
    }
    restore
end

// ---------------------------------------------------------------------------
program define _xecp_gtime
    syntax, st(string) name(string) lev(real) dash(integer)
    local iv "`e(ecm_ivar)'"
    local tv "`e(ecm_tvar)'"
    tempvar g
    qui predict double `g' if e(sample), g
    preserve
    qui keep if `g' < .
    qui levelsof `iv', local(us)
    local nu : word count `us'
    if (`nu' <= 20 & `dash' == 0) {
        twoway area `g' `tv', color(navy%40) lwidth(none) by(`iv', ///
            note("g = 1: regime 2 (coefficient theta + theta*); g = 0: regime 1", size(vsmall)) ///
            graphregion(color(white)) title("Transition function over time", size(medium))) ///
            yline(0.5, lcolor(gs10) lpattern(dash)) ytitle("g(s{sub:it})") xtitle("") ///
            ylabel(0(0.5)1, angle(0) nogrid labsize(vsmall)) xlabel(, labsize(vsmall)) ///
            subtitle(, size(small) fcolor(gs15) lcolor(white)) name(`name', replace) nodraw
    }
    else {
        tempvar gm
        qui bysort `tv': egen double `gm' = mean(`g')
        qui bysort `tv': gen byte first = (_n == 1)
        twoway (scatter `g' `tv', msymbol(o) msize(vsmall) mcolor(navy%25) jitter(2)) ///
            (line `gm' `tv' if first, sort lcolor(maroon) lwidth(medthick)), ///
            yline(0.5, lcolor(gs10) lpattern(dash)) ytitle("g(s{sub:it})") xtitle("`tv'") ///
            ylabel(0(0.25)1) legend(order(1 "units" 2 "mean over units") rows(1) ///
            size(small) pos(6) region(lcolor(white))) ///
            title("Transition function over time", size(medium)) `st' name(`name', replace) nodraw
    }
    restore
end

// ---------------------------------------------------------------------------
program define _xecp_transition
    syntax, st(string) name(string) lev(real) dash(integer)
    tempvar g s
    qui predict double `g' if e(sample), g
    qui gen double `s' = `e(ecm_q)' if e(sample)
    _xecp_glist
    local c1 = r(c1)
    local c2 = r(c2)
    local xl "xline(`c1', lcolor(maroon) lpattern(dash))"
    if (e(m) == 2) local xl "xline(`c1' `c2', lcolor(maroon) lpattern(dash))"
    qui sum `s'
    local lo = r(min)
    local hi = r(max)
    qui count if `g' > 0.5 & `g' < .
    local sh : di %4.1f 100 * r(N) / e(N)
    local gs : di %6.2f e(gamma)
    local cs : di %6.3f `c1'
    preserve
    qui keep if `g' < .
    sort `s'
    twoway (histogram `s', yaxis(2) color(gs14) lcolor(gs12) bin(30)) ///
        (line `g' `s', lcolor(navy) lwidth(medthick)) ///
        (scatter `g' `s', msymbol(o) msize(vsmall) mcolor(maroon%45)), `xl' ///
        ytitle("g(s; {&gamma}, c)") ytitle("density of s", axis(2)) ///
        yscale(alt) yscale(alt axis(2)) ///
        ylabel(0(0.25)1, angle(0) nogrid labsize(small)) ylabel(, axis(2) angle(0) labsize(vsmall) nogrid) ///
        xtitle("transition variable s = `e(ecm_q)'") ///
        legend(order(2 "g(s)" 3 "observations" 1 "distribution of s") rows(1) size(small) ///
        pos(6) region(lcolor(white))) ///
        title("Transition function", size(medium)) ///
        note("{&gamma} = `=trim("`gs'")', c = `=trim("`cs'")'; `sh'% of observations with g > 0.5", size(vsmall)) ///
        graphregion(color(white) margin(l=2 r=2 t=2 b=2)) plotregion(lcolor(gs12)) xlabel(, labsize(small)) ///
        name(`name', replace) nodraw
    restore
end

// ---------------------------------------------------------------------------
program define _xecp_speed
    syntax, st(string) name(string) lev(real) dash(integer)
    local z "`e(ecm_z)'"
    local m = e(m)
    tempvar s
    qui gen double `s' = `e(ecm_q)' if e(sample)
    qui sum `s'
    local lo = r(min)
    local hi = r(max)
    local zc "L.`z'"
    tempname bb VV P Vp S
    matrix `bb' = e(b)
    matrix `VV' = e(V)
    local cols "Linear:`zc' Nonlinear:`zc' Transition:gamma Transition:c1"
    if (`m' == 2) local cols "`cols' Transition:c2"
    local np : word count `cols'
    matrix `P' = J(1, `np', .)
    matrix `Vp' = J(`np', `np', .)
    forvalues i = 1/`np' {
        local ci : word `i' of `cols'
        local ii = colnumb(`bb', "`ci'")
        matrix `P'[1, `i'] = `bb'[1, `ii']
        forvalues j = 1/`np' {
            local cj : word `j' of `cols'
            local jj = colnumb(`bb', "`cj'")
            matrix `Vp'[`i', `j'] = `VV'[`ii', `jj']
        }
    }
    matrix `S' = J(201, 1, .)
    forvalues i = 1/201 {
        matrix `S'[`i', 1] = `lo' + (`hi' - `lo') * (`i' - 1) / 200
    }
    xtptcoint_ecengine _xec_speed(st_matrix("`S'"), st_matrix("`P'"), st_matrix("`Vp'"), ///
        `m', `=e(ft)', "_xec_O")
    local thl = e(ecm_theta_lin)
    local zq = invnormal(0.5 + `lev' / 200)
    _xecp_glist
    local c1 = r(c1)
    local c2 = r(c2)
    local xl "xline(`c1', lcolor(maroon) lpattern(dash))"
    if (`m' == 2) local xl "xline(`c1' `c2', lcolor(maroon) lpattern(dash))"
    preserve
    qui drop _all
    qui svmat double _xec_O, name(o)
    matrix drop _xec_O
    qui gen double lo = o2 - `zq' * o3
    qui gen double hi = o2 + `zq' * o3
    twoway (rarea lo hi o1, color(navy%20) lwidth(none)) ///
        (line o2 o1, lcolor(navy) lwidth(medthick)), ///
        yline(`thl', lcolor(dkorange) lpattern(longdash)) yline(0, lcolor(gs10)) `xl' ///
        ytitle("{&theta} + {&theta}* g(s)") xtitle("transition variable s = `e(ecm_q)'") ///
        legend(order(2 "PSTR-ECM" 1 "`lev'% band (delta method)") rows(1) size(small) ///
        pos(6) region(lcolor(white))) title("Effective adjustment coefficient", size(medium)) ///
        note("Long dash: linear ECM {&theta}; below 0 = error correction", size(vsmall)) ///
        `st' name(`name', replace) nodraw
    restore
end

// ---------------------------------------------------------------------------
program define _xecp_decay
    syntax, st(string) name(string) lev(real) dash(integer)
    local z "`e(ecm_z)'"
    tempvar s
    qui gen double `s' = L.`z' if e(sample)
    qui _pctile `s', p(5 25 75 95)
    local z1 = r(r1)
    local z2 = r(r2)
    local z3 = r(r3)
    local z4 = r(r4)
    tempname RG
    matrix `RG' = e(ecm_regimes)
    local th1 = `RG'[1, 1]
    local th2 = `RG'[1, 4]
    local ths = `th2' - `th1'
    local thl = e(ecm_theta_lin)
    _xecp_glist
    local ex "`r(ex)'"
    local H 20
    if (e(ecm_hl_lin) < . & 2 * e(ecm_hl_lin) > `H') local H = min(40, ceil(2 * e(ecm_hl_lin)))
    preserve
    qui drop _all
    qui set obs `=`H' + 1'
    qui gen int h = _n - 1
    forvalues j = 1/4 {
        qui gen double p`j' = .
        qui replace p`j' = `z`j'' in 1
        forvalues r = 2/`=`H' + 1' {
            local zp = p`j'[`r' - 1]
            local gx : subinstr local ex "@" "(`zp')", all
            qui replace p`j' = (1 + `th1' + `ths' * (`gx')) * `zp' in `r'
        }
        qui replace p`j' = p`j' / `z`j''
    }
    qui gen double pl = (1 + `thl')^h
    local l1 : di %6.3f `z1'
    local l2 : di %6.3f `z2'
    local l3 : di %6.3f `z3'
    local l4 : di %6.3f `z4'
    twoway (line p1 h, lcolor(navy) lwidth(medthick)) ///
        (line p2 h, lcolor(navy) lpattern(dash)) ///
        (line p3 h, lcolor(maroon) lpattern(dash)) ///
        (line p4 h, lcolor(maroon) lwidth(medthick)) ///
        (line pl h, lcolor(dkorange) lpattern(longdash)), ///
        yline(0.5, lcolor(gs10) lpattern(shortdash)) yline(0, lcolor(gs12)) ///
        ytitle("z{sub:h} / z{sub:0}  (share of misalignment left)") xtitle("periods after the deviation") ///
        legend(order(1 "z{sub:0} = `=trim("`l1'")' (p5)" 2 "`=trim("`l2'")' (p25)" ///
        3 "`=trim("`l3'")' (p75)" 4 "`=trim("`l4'")' (p95)" 5 "linear ECM") rows(2) size(small) ///
        pos(6) region(lcolor(white))) title("Adjustment of a misalignment", size(medium)) ///
        note("z{sub:h+1} = [1 + {&theta} + {&theta}* g(z{sub:h})] z{sub:h} with dx = 0 and no shocks; half-life where a path crosses 0.5", size(vsmall)) ///
        `st' name(`name', replace) nodraw
    restore
end
