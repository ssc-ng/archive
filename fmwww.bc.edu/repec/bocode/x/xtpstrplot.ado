*! xtpstrplot 1.1.0  02dec2026
*! Publication-quality graphs after xtpstr
*!   transition  estimated transition function g(q) with the observations
*!   coef        effective coefficients b0 + sum_j b_j g_j(q), full delta-method bands
*!   profile     concentrated RSS profiles in c and ln(gamma) (identification)
*!   regimes     regime membership over time (share g>0.5, mean, IQR of g)
*!   heatmap     g by unit and period (Parula colour scale)
*!   elasticity  distribution of the effective coefficients
*!   qdist       distribution of the transition variable with the location(s)
*!   timeeffects estimated time effects with confidence intervals
*!   residuals   residuals vs fitted and normal quantile plot
*!   all         dashboard of the main graphs
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtpstrplot
    version 14.0
    if ("`e(cmd)'" != "xtpstr") {
        di as err "last estimates not found; run {bf:xtpstr} first"
        exit 301
    }
    syntax [anything] [, VARiables(string) Level(cilevel) NPoints(integer 101) ///
        EXPort(string) WIDth(integer 3000) NAME(string) noDRAW TRANSition(integer 1)]
    local r = e(r)
    if (`r' == .) local r 1
    if (`transition' < 1 | `transition' > `r') {
        di as err "transition() must be between 1 and `r'"
        exit 198
    }
    if ("`anything'" == "") local anything "transition"
    local valid "transition coef profile regimes heatmap elasticity qdist timeeffects residuals all"
    local types ""
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'"
            di as err "available: `valid'"
            exit 198
        }
        local types "`types' `t'"
    }
    local dash 0
    if ("`types'" == " all") {
        local types "transition coef profile regimes elasticity qdist"
        if ("`e(timefe)'" != "") local types "`types' timeeffects"
        local dash 1
    }
    local gl ""
    foreach t of local types {
        local nm "xtpstr_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        _xtpstrplot_`t', variables(`variables') level(`level') npoints(`npoints') name(`nm') transition(`transition')
        local gl "`gl' `nm'"
        if (`dash' == 0) {
            if ("`draw'" == "" | "`export'" != "") graph display `nm'
            if ("`export'" != "") _xtpstrplot_export `nm' "`export'" `width'
        }
    }
    if (`dash') {
        local dn "xtpstr_dashboard"
        if ("`name'" != "") local dn "`name'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(3) ///
            title("PSTR: `e(depvar)', transition variable `e(threshold)'", size(medsmall)) ///
            xsize(12) ysize(8) iscale(*0.75) nodraw
        graph display `dn'
        if ("`export'" != "") _xtpstrplot_export `dn' "`export'" `width'
    }
end

* export by file extension: .png (width in pixels), .pdf, .eps, .svg, .tif
program define _xtpstrplot_export
    args gname file width
    local ext = lower(substr("`file'", strrpos("`file'", ".") + 1, .))
    if inlist("`ext'", "png", "tif") {
        graph export "`file'", replace name(`gname') width(`width')
    }
    else {
        graph export "`file'", replace name(`gname')
    }
end

* Parula colour map (MATLAB R2014b), n colours interpolated from 8 stops
program define _xtpstr_parula, rclass
    args n
    local R "0.2422 0.2810 0.1786 0.0689 0.2161 0.6720 0.9970 0.9769"
    local G "0.1504 0.3228 0.5289 0.6948 0.7843 0.7793 0.7659 0.9839"
    local B "0.6603 0.9579 0.9682 0.8394 0.5923 0.2227 0.2199 0.0805"
    local cols ""
    forvalues i = 1/`n' {
        local x = 1 + 7 * (`i' - 1) / max(`n' - 1, 1)
        local lo = floor(`x')
        local hi = min(`lo' + 1, 8)
        local w = `x' - `lo'
        local rgb ""
        foreach C in R G B {
            local a : word `lo' of ``C''
            local b : word `hi' of ``C''
            local v = round(255 * ((1 - `w') * `a' + `w' * `b'))
            local rgb "`rgb' `v'"
        }
        local cols `"`cols' "`=trim("`rgb'")'""'
    }
    return local colors `"`cols'"'
end

program define _xtpstr_taxis, rclass
    args tmin tmax
    local span = `tmax' - `tmin'
    local step = max(1, ceil(`span' / 7))
    return local opt "xscale(range(`tmin' `tmax')) xlabel(`tmin'(`step')`tmax', labsize(small))"
end

program define _xtpstr_gstyle, rclass
    return local s "graphregion(color(white) margin(small)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
end

program define _xtpstrplot_transition
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    local r = e(r)
    if (`r' == .) local r 1
    local m = e(m)
    local gl ""
    forvalues j = 1/`r' {
        local esf ""
        if (`j' > 1) local esf "_`j'"
        _xtpstr_gexp `j'
        local qn "`r(q)'"
        preserve
        tempvar g
        qui predict double `g' if e(sample), g transition(`j')
        qui keep if e(sample)
        qui gen double __q = `qn'
        local cl ""
        forvalues k = 1/`m' {
            local ck = e(c`k'`esf')
            local cl "`cl' xline(`ck', lpattern(dash) lcolor(maroon))"
        }
        sort __q
        local gam : di %6.3f e(gamma`esf')
        local cs : di %6.3f e(c1`esf')
        local gs ""
        local c1s "1"
        local c2s "2"
        if (`r' > 1) {
            local gs "{sub:`j'}"
            local c1s "`j'"
            local c2s "`j',2"
            if (`m' == 2) local c1s "`j',1"
        }
        local cnote "c{sub:`c1s'} = `cs'"
        if (`m' == 2) {
            local cs2 : di %6.3f e(c2`esf')
            local cnote "c{sub:`c1s'} = `cs', c{sub:`c2s'} = `cs2'"
        }
        local cnote "{&gamma}`gs' = `gam', `cnote' (dashed)."
        if (`r' == 1) local cnote "`cnote' Each circle is an observation."
        local tt "Transition function"
        if (e(ft) == 2) local tt "Exponential transition function"
        if (`r' > 1) local tt "`tt' `j'"
        local nm "`name'"
        if (`r' > 1) local nm "`name'_`j'"
        twoway (scatter `g' __q, msymbol(Oh) mcolor(navy%30) msize(vsmall)) ///
            (line `g' __q, lcolor(navy) lwidth(medthick)), `cl' `st'       ///
            ytitle("g(q{sub:it}; {&gamma}, c)") xtitle("`qn'")              ///
            ylabel(0(0.25)1) legend(off)                                    ///
            title("`tt'", size(medium))                                     ///
            note("`cnote'", size(vsmall)) ///
            name(`nm', replace) nodraw
        restore
        local gl "`gl' `nm'"
    }
    if (`r' > 1) {
        graph combine `gl', name(`name', replace) graphregion(color(white)) rows(1) ///
            title("Transition functions of the additive PSTR", size(medium)) nodraw
    }
end

program define _xtpstrplot_coef
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    if ("`variables'" == "") local variables "`e(regime)'"
    local zq = invnormal(1 - (1 - `level' / 100) / 2)
    local r = e(r)
    if (`r' == .) local r 1
    local m = e(m)
    local ft = e(ft)
    if (`ft' == .) local ft 1
    * shared transition variable: one panel per regressor with all transitions;
    * distinct variables: one panel per regressor and transition (others at g = 0)
    local q1 : word 1 of `e(qlist)'
    if ("`q1'" == "") local q1 "`e(threshold)'"
    local shared 1
    forvalues j = 2/`r' {
        local qj : word `j' of `e(qlist)'
        if ("`qj'" != "`q1'") local shared 0
    }
    local sets ""
    if (`shared') local sets "all"
    else {
        forvalues j = 1/`r' {
            local sets "`sets' `j'"
        }
    }
    tempname V
    matrix `V' = e(V)
    local gl ""
    local i = 0
    foreach v of local variables {
        local j1 = colnumb(`V', "Nonlinear:`v'")
        if (`j1' >= .) {
            di as err "`v' is not a regime-dependent regressor"
            exit 111
        }
        local j0 = colnumb(`V', "Linear:`v'")
        local b0 = 0
        if (`j0' < .) local b0 = _b[Linear:`v']
        foreach set of local sets {
            local ++i
            local act "`set'"
            if ("`set'" == "all") {
                local act ""
                forvalues j = 1/`r' {
                    local act "`act' `j'"
                }
            }
            local a1 : word 1 of `act'
            local qa : word `a1' of `e(qlist)'
            if ("`qa'" == "") local qa "`e(threshold)'"
            qui summarize `qa' if e(sample), detail
            local lo = r(p1)
            local hi = r(p99)
            preserve
            qui drop _all
            qui set obs `npoints'
            qui gen double q = `lo' + (`hi' - `lo') * (_n - 1) / (`npoints' - 1)
            qui gen double ef = `b0'
            qui gen double a0 = (`j0' < .)
            local idx "`j0'"
            local avs "a0"
            local cl ""
            foreach j of local act {
                local sfx ""
                local esf ""
                if (`j' > 1) {
                    local sfx "`j'"
                    local esf "_`j'"
                }
                local gam = e(gamma`esf')
                local c1 = e(c1`esf')
                local bj = _b[Nonlinear`sfx':`v']
                if (`ft' == 2) {
                    qui gen double g`j' = 1 - exp(-`gam' * (q - `c1')^2)
                    qui gen double ag`j' = `bj' * (1 - g`j') * (q - `c1')^2
                    qui gen double ac1_`j' = -2 * `bj' * `gam' * (q - `c1') * (1 - g`j')
                }
                else {
                    qui gen double s`j' = q - `c1'
                    if (`m' == 2) {
                        local c2 = e(c2`esf')
                        qui replace s`j' = s`j' * (q - `c2')
                    }
                    qui gen double g`j' = invlogit(`gam' * s`j')
                    qui gen double ag`j' = `bj' * g`j' * (1 - g`j') * s`j'
                    if (`m' == 1) {
                        qui gen double ac1_`j' = -`bj' * g`j' * (1 - g`j') * `gam'
                    }
                    else {
                        qui gen double ac1_`j' = -`bj' * g`j' * (1 - g`j') * `gam' * (q - `c2')
                        qui gen double ac2_`j' = -`bj' * g`j' * (1 - g`j') * `gam' * (q - `c1')
                    }
                }
                qui replace ef = ef + `bj' * g`j'
                local ib = colnumb(`V', "Nonlinear`sfx':`v'")
                local ig = colnumb(`V', "Transition`sfx':gamma")
                local ic1 = colnumb(`V', "Transition`sfx':c1")
                local idx "`idx' `ib' `ig' `ic1'"
                local avs "`avs' g`j' ag`j' ac1_`j'"
                if (`m' == 2) {
                    local ic2 = colnumb(`V', "Transition`sfx':c2")
                    local idx "`idx' `ic2'"
                    local avs "`avs' ac2_`j'"
                }
                forvalues k = 1/`m' {
                    local ck = e(c`k'`esf')
                    local cl "`cl' xline(`ck', lpattern(dash) lcolor(maroon))"
                }
            }
            qui gen double var = 0
            local na : word count `idx'
            forvalues rr = 1/`na' {
                local ir : word `rr' of `idx'
                local ar : word `rr' of `avs'
                if (`ir' < .) {
                    forvalues cc = 1/`na' {
                        local ic : word `cc' of `idx'
                        local ac : word `cc' of `avs'
                        if (`ic' < .) qui replace var = var + `ar' * `ac' * `V'[`ir', `ic']
                    }
                }
            }
            qui gen double lo = ef - `zq' * sqrt(var)
            qui gen double hi = ef + `zq' * sqrt(var)
            local nm "`name'_`i'"
            local ytl "{&beta}{sub:0} + {&beta}{sub:1} g(q)"
            if (`r' > 1) local ytl "effective coefficient"
            local ttl "`v'"
            if ("`set'" != "all") local ttl "`v', transition `set'"
            qui summarize lo, meanonly
            local ymn = r(min)
            qui summarize hi, meanonly
            local yl ""
            if (`ymn' <= 0 & r(max) >= 0) local yl "yline(0, lcolor(gs10))"
            twoway (rarea lo hi q, color(navy%18) lwidth(none)) (line ef q, lcolor(navy) lwidth(medthick)), ///
                `yl' `cl' `st' xtitle("`qa'") ///
                ytitle("`ytl'") ///
                title("`ttl'", size(medium)) legend(off) name(`nm', replace) nodraw
            restore
            local gl "`gl' `nm'"
        }
    }
    local nt "`level'% delta-method bands including the uncertainty in {&gamma} and c."
    if (!`shared') local nt "`nt' Other transitions held at g = 0."
    graph combine `gl', name(`name', replace) graphregion(color(white)) ///
        title("Effective coefficients", size(medium)) ///
        note("`nt'", size(vsmall)) nodraw
end

program define _xtpstrplot_profile, sortpreserve
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    xtpstr_engine
    local r = e(r)
    if (`r' == .) local r 1
    local ft = e(ft)
    if (`ft' == .) local ft 1
    tempvar touse
    qui gen byte `touse' = e(sample)
    tsrevar `e(depvar)'
    local yv "`r(varlist)'"
    tsrevar `e(indepvars)'
    local xv "`r(varlist)'"
    tsrevar `e(regime)'
    local zv "`r(varlist)'"
    if ("`e(regintercept)'" != "") {
        tempvar one
        qui gen double `one' = 1
        local zv "`zv' `one'"
    }
    local qlist "`e(qlist)'"
    if ("`qlist'" == "") local qlist "`e(threshold)'"
    local qv ""
    foreach qq of local qlist {
        tsrevar `qq'
        local qv "`qv' `r(varlist)'"
    }
    sort `e(ivar)' `e(tvar)'
    local tfe = ("`e(timefe)'" != "")
    tempname th
    matrix `th' = e(b)
    local np = min(`npoints', 61)
    xtpstr_engine _pst_profile("`yv'", "`xv'", "`zv'", "`qv'", "`e(ivar)'", "`e(tvar)'", ///
        "`touse'", `tfe', `e(tdelta)', st_matrix("`th'"), `=e(m)', `r', `ft', `np', `transition')
    tempname P
    matrix `P' = __pst_prof
    capture matrix drop __pst_prof
    preserve
    qui drop _all
    qui svmat double `P', name(pr)
    local esf ""
    if (`transition' > 1) local esf "_`transition'"
    local ch = e(c1`esf')
    local lg = ln(e(gamma`esf'))
    local sub ""
    local clab "c{sub:1}"
    local glab "ln {&gamma}"
    if (`r' > 1) {
        local sub " (transition `transition', others at the estimates)"
        local clab "c{sub:`transition',1}"
        local glab "ln {&gamma}{sub:`transition'}"
    }
    local qn : word `transition' of `e(qlist)'
    if ("`qn'" == "") local qn "`e(threshold)'"
    twoway line pr2 pr1 if pr3 == 1, lcolor(navy) lwidth(medthick) ///
        xline(`ch', lpattern(dash) lcolor(maroon)) `st' ///
        xtitle("`clab' (units of `qn')") ytitle("Concentrated RSS") ///
        title("Profile in `clab'", size(medium)) name(`name'_c, replace) nodraw
    twoway line pr2 pr1 if pr3 == 2, lcolor(navy) lwidth(medthick) ///
        xline(`lg', lpattern(dash) lcolor(maroon)) `st' ///
        xtitle("`glab'") ytitle("Concentrated RSS") ///
        title("Profile in `glab'", size(medium)) name(`name'_g, replace) nodraw
    restore
    graph combine `name'_c `name'_g, name(`name', replace) graphregion(color(white)) ///
        title("Concentrated RSS profiles`sub'", size(medium)) ///
        note("Dashed line: estimate. A flat profile signals weak identification.", size(vsmall)) nodraw
end

program define _xtpstrplot_regimes, sortpreserve
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    preserve
    tempvar g
    qui predict double `g' if e(sample), g transition(`transition')
    qui keep if e(sample)
    local tv "`e(tvar)'"
    local ttl "Regime membership over time"
    if (e(r) > 1 & e(r) < .) local ttl "Regime membership over time, transition `transition'"
    qui gen byte up = `g' > 0.5
    collapse (mean) share = up mean = `g' (p25) p25 = `g' (p75) p75 = `g', by(`tv')
    qui summarize `tv'
    _xtpstr_taxis `r(min)' `r(max)'
    local tax "`r(opt)'"
    twoway (rarea p25 p75 `tv', color(navy%18) lwidth(none)) ///
        (line mean `tv', lcolor(navy) lwidth(medthick)) ///
        (connected share `tv', lcolor(maroon) mcolor(maroon) msymbol(O) msize(small) lpattern(dash)), ///
        `st' `tax' ylabel(0(0.25)1) yline(0.5, lcolor(gs10)) xtitle("`tv'") ytitle("") ///
        legend(order(2 "mean of g" 1 "IQR of g" 3 "share g > 0.5") ///
        pos(6) rows(1) size(small) symxsize(*0.6) region(lcolor(white))) ///
        title("`ttl'", size(medium)) name(`name', replace) nodraw
    restore
end

program define _xtpstrplot_heatmap, sortpreserve
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    preserve
    tempvar g gm
    qui predict double `g' if e(sample), g transition(`transition')
    qui keep if e(sample)
    local tv "`e(tvar)'"
    local iv "`e(ivar)'"
    local httl "Transition function by unit and period"
    if (e(r) > 1 & e(r) < .) local httl "Transition function `transition' by unit and period"
    qui bysort `iv': egen double `gm' = mean(`g')
    qui egen long rank = group(`gm' `iv')
    qui gen double rlo = rank - 0.5
    qui gen double rhi = rank + 0.5
    qui gen byte bin = min(10, 1 + floor(10 * `g'))
    qui summarize `tv'
    _xtpstr_taxis `r(min)' `r(max)'
    local tax "`r(opt)'"
    local tmin = r(min)
    qui summarize rank
    local nunits = r(max)
    _xtpstr_parula 10
    local cols `"`r(colors)'"'
    local plots ""
    local leg ""
    local np = 0
    forvalues k = 10(-1)1 {
        qui count if bin == `k'
        if (r(N) > 0) {
            local ++np
            local col : word `k' of `cols'
            local plots `"`plots' (rbar rlo rhi `tv' if bin == `k', barwidth(1) fcolor("`col'") lcolor("`col'") lwidth(vthin))"'
            local lo : di %3.1f (`k' - 1) / 10
            local hi : di %3.1f `k' / 10
            local leg `"`leg' `np' "`lo'-`hi'""'
        }
    }
    twoway `plots', `st' `tax' ylabel(none) yscale(range(0.5 `=`nunits' + 0.5')) ///
        ytitle("units, sorted by mean g (`nunits')") xtitle("`tv'") ///
        legend(order(`leg') cols(1) pos(3) size(vsmall) symxsize(*0.4) ///
        subtitle("g", size(small)) region(lcolor(white))) ///
        title("`httl'", size(medium)) name(`name', replace) nodraw
    restore
end

program define _xtpstrplot_elasticity
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    if ("`variables'" == "") local variables "`e(regime)'"
    local r = e(r)
    if (`r' == .) local r 1
    local gl ""
    local i = 0
    foreach v of local variables {
        local ++i
        local b0 = 0
        capture local b0 = _b[Linear:`v']
        local b1 = 0
        forvalues j = 1/`r' {
            local sfx ""
            if (`j' > 1) local sfx "`j'"
            local b1 = `b1' + _b[Nonlinear`sfx':`v']
        }
        tempvar ef
        qui predict double `ef' if e(sample), coef(`v')
        qui summarize `ef'
        local nm "`name'_`i'"
        if (r(sd) > 1e-12) {
            twoway kdensity `ef', lcolor(navy) lwidth(medthick) `st' ///
                xline(`b0', lcolor(gs8) lpattern(dash)) xline(`=`b0' + `b1'', lcolor(maroon) lpattern(dash)) ///
                xtitle("effective coefficient") ytitle("density") title("`v'", size(medium)) ///
                name(`nm', replace) nodraw
        }
        else {
            twoway scatteri 1 `=r(mean)', msymbol(D) mcolor(navy) `st' xtitle("effective coefficient") ///
                ytitle("") ylabel(none) title("`v' (no variation)", size(medium)) name(`nm', replace) nodraw
        }
        local gl "`gl' `nm'"
    }
    local nt "Dashed lines: lower regime {&beta}{sub:0} (grey) and upper regime {&beta}{sub:0} + {&beta}{sub:1} (red)."
    if (e(ft) == 2) local nt "Dashed lines: inner regime {&beta}{sub:0} (grey) and outer regime {&beta}{sub:0} + {&beta}{sub:1} (red)."
    if (`r' > 1) local nt "Dashed lines: all g{sub:j} = 0 (grey) and all g{sub:j} = 1 (red)."
    graph combine `gl', name(`name', replace) graphregion(color(white)) ///
        title("Distribution of the effective coefficients", size(medium)) ///
        note("`nt'", size(vsmall)) nodraw
end

program define _xtpstrplot_qdist
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    local r = e(r)
    if (`r' == .) local r 1
    local qt : word `transition' of `e(qlist)'
    if ("`qt'" == "") local qt "`e(threshold)'"
    local lc "maroon dkgreen dkorange purple"
    local cl ""
    forvalues j = 1/`r' {
        local qj : word `j' of `e(qlist)'
        if ("`qj'" == "") local qj "`e(threshold)'"
        if ("`qj'" == "`qt'") {
            local esf ""
            if (`j' > 1) local esf "_`j'"
            local col : word `j' of `lc'
            forvalues k = 1/`=e(m)' {
                local ck = e(c`k'`esf')
                local cl "`cl' xline(`ck', lpattern(dash) lcolor(`col') lwidth(medthick))"
            }
        }
    }
    local nt "Dashed: estimated location(s) c."
    if (`r' > 1) local nt "Dashed: estimated locations (red: transition 1, green: 2, orange: 3, purple: 4)."
    twoway histogram `qt' if e(sample), percent color(navy%45) lcolor(navy%70) ///
        `cl' `st' xtitle("`qt'") ytitle("percent") ///
        title("Distribution of the transition variable", size(medium)) ///
        note("`nt'", size(vsmall)) name(`name', replace) nodraw
end

program define _xtpstrplot_timeeffects
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    if ("`e(timefe)'" == "") {
        di as err "the model has no time effects (option timefe)"
        exit 198
    }
    local zq = invnormal(1 - (1 - `level' / 100) / 2)
    local tv "`e(tvar)'"
    local nt : word count `e(timeeffects)'
    tempname R
    matrix `R' = J(`nt', 3, .)
    local i = 0
    foreach d in `e(timeeffects)' {
        local ++i
        local lev = substr("`d'", length("`tv'") + 2, .)
        local lev : subinstr local lev "m" "-"
        matrix `R'[`i', 1] = `lev'
        matrix `R'[`i', 2] = _b[Linear:`d']
        matrix `R'[`i', 3] = _se[Linear:`d']
    }
    preserve
    qui drop _all
    qui svmat double `R', name(te)
    qui gen double lo = te2 - `zq' * te3
    qui gen double hi = te2 + `zq' * te3
    qui summarize te1
    _xtpstr_taxis `r(min)' `r(max)'
    local tax "`r(opt)'"
    twoway (rarea lo hi te1, color(navy%18) lwidth(none)) ///
        (connected te2 te1, lcolor(navy) mcolor(navy) msymbol(O) msize(small)), ///
        yline(0, lcolor(gs10)) `st' `tax' xtitle("`tv'") ytitle("time effect") ///
        title("Time effects", size(medium)) legend(off) ///
        note("Relative to the first period; `level'% confidence band.", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

program define _xtpstrplot_residuals
    syntax [, VARiables(string) Level(cilevel) NPoints(integer 101) NAME(string) TRANSition(integer 1)]
    _xtpstr_gstyle
    local st "`r(s)'"
    tempvar f r
    qui predict double `f' if e(sample)
    qui predict double `r' if e(sample), residuals
    twoway scatter `r' `f', msymbol(Oh) mcolor(navy%30) msize(vsmall) yline(0, lcolor(maroon)) ///
        `st' xtitle("fitted values") ytitle("residuals") title("Residuals vs fitted", size(medium)) ///
        name(`name'_rf, replace) nodraw
    qnorm `r', msymbol(Oh) mcolor(navy%30) msize(vsmall) rlopts(lcolor(maroon)) `st' ///
        title("Normal quantile plot", size(medium)) name(`name'_qq, replace) nodraw
    graph combine `name'_rf `name'_qq, name(`name', replace) graphregion(color(white)) ///
        title("Residual diagnostics", size(medium)) nodraw
end
