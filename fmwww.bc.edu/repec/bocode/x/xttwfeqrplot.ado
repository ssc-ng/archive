*! xttwfeqrplot 1.0.0  01dec2026
*! Journal-style graphs after xttwfeqr (two-way fixed-effects panel quantile regression)
*! Author : Dr Merwan Roudane (merwanroudane920@gmail.com)
*! GitHub : https://github.com/merwanroudane
*
*  Plot types (all read the results of xttwfeqr from e()):
*    coef     coefficient process over tau: FE, ABC, SPJ with confidence bands
*    bias     incidental-parameter bias decomposition B/T (individual effects)
*             and D/N (time effects), eqs.(8),(15), with the identical-individuals
*             prediction D(1/T+1/N) of Sec. 3
*    compare  FE, ABC and SPJ estimates with confidence intervals at one tau
*    spj      anatomy of the split-panel jackknife, eq.(19): half-panel fits,
*             their averages, FE and SPJ
*    effects  fitted time effects gamma_t (sum = 0, eq. 2) and sorted
*             individual effects alpha_i
*    density  heterogeneity of the densities at the quantile a_i (eq. 12) and
*             their nearest-neighbour bandwidths h_i (Sec. 4.1)
*    all      every plot above + a combined dashboard

program define xttwfeqrplot
    version 14.0
    if ("`e(cmd)'" != "xttwfeqr") {
        di as err "xttwfeqrplot requires {bf:xttwfeqr} estimation results in memory"
        exit 301
    }
    syntax [anything(name=types)] [, Quantile(real -1) VARiables(string) ///
        Level(cilevel) NAME(string) EXPort(string) WIDth(integer 2000) ///
        noDRAW SCHeme(string)]

    if ("`types'" == "") local types "all"
    local types = lower("`types'")
    local valid "coef bias compare spj effects density all"
    foreach t of local types {
        local ok : list t in valid
        if (`ok' == 0) {
            di as err "unknown plot type {bf:`t'}; choose from: `valid'"
            exit 198
        }
    }
    local isall : list posof "all" in types
    if (`isall' > 0) local types "coef bias compare spj effects density all"
    local subnd "`draw'"
    if (`isall' > 0) local subnd "nodraw"
    if ("`name'" == "") local name "xtq"
    if ("`scheme'" == "") local scheme "s2color"

    * ---- quantile index ------------------------------------------------
    local qs "`e(quantiles)'"
    local nq = e(k_q)
    local target = `quantile'
    if (`target' == -1) local target = 0.5
    if (`target' >= 1) local target = `target'/100
    local jq = 1
    local best = 1e10
    forvalues j = 1/`nq' {
        local tj : word `j' of `qs'
        if (abs(`tj' - `target') < `best') {
            local best = abs(`tj' - `target')
            local jq = `j'
        }
    }
    local tauq : word `jq' of `qs'
    if (`quantile' != -1 & `best' > 1e-6) {
        di as txt "(note: quantile `target' not estimated; using the closest, tau = `tauq')"
    }

    * ---- regressors ------------------------------------------------------
    local xv "`e(indepvars)'"
    local p = e(k_x)
    if ("`variables'" == "") {
        local vidx ""
        forvalues m = 1/`p' {
            local vidx "`vidx' `m'"
        }
    }
    else {
        local vidx ""
        foreach v of local variables {
            local pos : list posof "`v'" in xv
            if (`pos' == 0) {
                di as err "`v' is not a regressor of the model in memory"
                exit 198
            }
            local vidx "`vidx' `pos'"
        }
    }
    local v1 : word 1 of `vidx'

    local opts "j(`jq') vidx(`vidx') level(`level') name(`name') scheme(`scheme') `subnd'"
    local made ""
    foreach t of local types {
        if ("`t'" == "all") continue
        if ("`t'" == "coef" & `nq' < 2) {
            if (`isall' == 0) {
                di as txt "(coef plot needs several quantiles; showing the compare plot instead)"
                _xtqp_compare, `opts'
                local made "`made' `name'_compare"
            }
            continue
        }
        _xtqp_`t', `opts'
        local made "`made' `name'_`t'"
    }

    * ---- dashboard ------------------------------------------------------
    if (`isall' > 0) {
        local dash ""
        local dopts "j(`jq') level(`level') scheme(`scheme') nodraw"
        if (`nq' >= 2) {
            _xtqp_coef, `dopts' vidx(`v1') name(`name'_d) single
            local dash "`dash' `name'_d_coef"
        }
        else {
            _xtqp_compare, `dopts' vidx(`v1') name(`name'_d) single
            local dash "`dash' `name'_d_compare"
        }
        _xtqp_bias, `dopts' vidx(`v1') name(`name'_d) single
        _xtqp_spj, `dopts' vidx(`v1') name(`name'_d) single
        local dash "`dash' `name'_d_bias `name'_d_spj"
        if (`nq' >= 2) {
            _xtqp_compare, `dopts' vidx(`v1') name(`name'_d) single
            local dash "`dash' `name'_d_compare"
        }
        _xtqp_effects, `dopts' vidx(`v1') name(`name'_d) single
        local dash "`dash' `name'_d_effects"
        _xtqp_density, `dopts' vidx(`v1') name(`name'_d) single
        local dash "`dash' `name'_d_density"
        local xn : word `v1' of `xv'
        local mlab "Two-way"
        if (e(twoway) == 0) local mlab "One-way"
        graph combine `dash', cols(2) iscale(0.55) xsize(10) ysize(12) ///
            graphregion(color(white)) scheme(`scheme') ///
            title("`mlab' fixed-effects quantile regression: `e(depvar)' on `xn'", size(medsmall) color(black)) ///
            subtitle("N = `e(N_g)', T = `e(T)';  Chiang, Galvao, Wei & Wu (2026)", size(small)) ///
            name(`name'_dashboard, replace) `draw'
        local made "`made' `name'_dashboard"
    }

    if ("`export'" != "") {
        foreach g of local made {
            local suffix = subinstr("`g'", "`name'_", "", 1)
            quietly graph display `g'
            quietly graph export "`export'_`suffix'.png", name(`g') replace width(`width')
            di as txt "  exported " as res "`export'_`suffix'.png"
        }
    }
    di as txt "graphs in memory: " as res strtrim("`made'")
    di as txt "(use {bf:graph display} {it:name} to show one)"
end


* ---------------------------------------------------------------------
*  common style
* ---------------------------------------------------------------------
program define _xtqp_style, rclass
    return local g `"graphregion(color(white) margin(small)) plotregion(color(white) lcolor(gs11) lwidth(vthin)) ylabel(, angle(horizontal) labsize(small) grid glcolor(gs15) glwidth(vthin)) legend(region(lcolor(white)) size(vsmall) symxsize(*0.6) position(6))"'
end


* ---------------------------------------------------------------------
*  1. coefficient process over tau
* ---------------------------------------------------------------------
program define _xtqp_coef
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xtqp_style
    local G `"`r(g)'"'
    local nq = e(k_q)
    local p  = e(k_x)
    local xv "`e(indepvars)'"
    local qs "`e(quantiles)'"
    local z  = invnormal(1 - (1 - `level'/100)/2)
    tempname BF BA BS VA VS M
    matrix `BF' = e(b_fe)
    matrix `BA' = e(b_abc)
    matrix `BS' = e(b_spj)
    matrix `VA' = e(V_abc)
    matrix `VS' = e(V_spj)
    local xl ""
    if (`nq' <= 9) local xl "xlabel(`qs', labsize(small) format(%4.2f) grid glcolor(gs15) glwidth(vthin))"
    local panels ""
    preserve
    foreach m of local vidx {
        local xn : word `m' of `xv'
        matrix `M' = J(`nq', 8, .)
        forvalues q = 1/`nq' {
            local c = (`q'-1)*`p' + `m'
            local tq : word `q' of `qs'
            matrix `M'[`q', 1] = `tq'
            matrix `M'[`q', 2] = `BF'[1, `c']
            matrix `M'[`q', 3] = `BA'[1, `c']
            matrix `M'[`q', 4] = `BS'[1, `c']
            matrix `M'[`q', 5] = `BA'[1, `c'] - `z'*sqrt(`VA'[`c', `c'])
            matrix `M'[`q', 6] = `BA'[1, `c'] + `z'*sqrt(`VA'[`c', `c'])
            matrix `M'[`q', 7] = `BS'[1, `c'] - `z'*sqrt(`VS'[`c', `c'])
            matrix `M'[`q', 8] = `BS'[1, `c'] + `z'*sqrt(`VS'[`c', `c'])
        }
        quietly {
            clear
            svmat double `M', name(g)
            summarize g5, meanonly
            local lo = r(min)
            summarize g7, meanonly
            local lo = min(`lo', r(min))
            summarize g6, meanonly
            local hi = r(max)
            summarize g8, meanonly
            local hi = max(`hi', r(max))
        }
        local zl ""
        if (`lo' < 0 & `hi' > 0) local zl "yline(0, lcolor(gs6) lwidth(thin))"
        twoway (rarea g6 g5 g1, fcolor(ltblue) lcolor(ltblue) lwidth(none)) ///
               (line g8 g1, lcolor(cranberry) lpattern(dash) lwidth(thin)) ///
               (line g7 g1, lcolor(cranberry) lpattern(dash) lwidth(thin)) ///
               (connected g2 g1, lcolor(gs5) lpattern(shortdash) mcolor(gs5) msymbol(Oh) msize(small)) ///
               (connected g3 g1, lcolor(navy) lwidth(medthick) mcolor(navy) msymbol(O) msize(small)) ///
               (connected g4 g1, lcolor(cranberry) mcolor(cranberry) msymbol(T) msize(small)), ///
               `zl' `xl' title("`xn'", size(medium) color(black)) ///
               xtitle("Quantile level {&tau}", size(small)) ytitle("Coefficient", size(small)) ///
               legend(order(5 "ABC" 6 "SPJ" 4 "FE" 1 "`level'% CI (ABC)" 2 "`level'% CI (SPJ)") rows(2)) ///
               `G' scheme(`scheme') name(`name'_coef_`m', replace) nodraw
        local panels "`panels' `name'_coef_`m'"
    }
    restore
    _xtqp_finish "`panels'" "`name'_coef" "Coefficient process across quantiles" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  2. bias decomposition B/T + D/N across tau
* ---------------------------------------------------------------------
program define _xtqp_bias
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xtqp_style
    local G `"`r(g)'"'
    local nq = e(k_q)
    local xv "`e(indepvars)'"
    local qs "`e(quantiles)'"
    local tw = e(twoway)
    local N  = e(N_g)
    local T  = e(T)
    tempname BT DN DD M
    matrix `BT' = e(biasT)
    matrix `DN' = e(biasN)
    matrix `DD' = e(D)
    * bar width from the quantile spacing
    local w = 0.08
    if (`nq' > 1) {
        local w = 1
        forvalues q = 2/`nq' {
            local a : word `=`q'-1' of `qs'
            local b : word `q' of `qs'
            local w = min(`w', `b' - `a')
        }
        local w = 0.38*`w'
    }
    local xl "xlabel(`qs', labsize(small) format(%4.2f))"
    if (`nq' == 1) local xl "xlabel(`qs', labsize(small) format(%4.2f)) xscale(range(`=`qs'-3*`w'' `=`qs'+3*`w''))"
    local panels ""
    preserve
    foreach m of local vidx {
        local xn : word `m' of `xv'
        matrix `M' = J(`nq', 5, .)
        forvalues q = 1/`nq' {
            local tq : word `q' of `qs'
            matrix `M'[`q', 1] = `tq'
            matrix `M'[`q', 2] = `BT'[`q', `m']
            matrix `M'[`q', 3] = `DN'[`q', `m']
            matrix `M'[`q', 4] = `BT'[`q', `m'] + `DN'[`q', `m']
            matrix `M'[`q', 5] = `DD'[`q', `m']*(1/`T' + 1/`N')
        }
        if (`nq' == 1) {
            local tq : di %4.2f `qs'
            local vb = `M'[1, 2]
            local vd = `M'[1, 3]
            local vt = `M'[1, 4]
            local vh = `M'[1, 5]
            quietly {
                clear
                if (`tw' == 1) {
                    set obs 4
                    gen double pos = _n
                    gen double val = cond(pos==1, `vb', cond(pos==2, `vd', cond(pos==3, `vt', `vh')))
                }
                else {
                    set obs 1
                    gen double pos = 1
                    gen double val = `vb'
                }
                summarize val, meanonly
                local ymin = min(0, r(min))
                local ymax = max(0, r(max))
                local pad = 0.15*(`ymax' - `ymin')
                if (`pad' == 0) local pad = 1e-4
            }
            if (`tw' == 1) {
                twoway (bar val pos if pos==1, barwidth(0.6) fcolor(navy) lcolor(navy)) ///
                       (bar val pos if pos==2, barwidth(0.6) fcolor(cranberry) lcolor(cranberry)) ///
                       (bar val pos if pos==3, barwidth(0.6) fcolor(gs4) lcolor(gs4)) ///
                       (bar val pos if pos==4, barwidth(0.6) fcolor(dkorange) lcolor(dkorange)), ///
                       yline(0, lcolor(gs6) lwidth(thin)) yscale(range(`=`ymin'-`pad'' `=`ymax'+`pad'')) ylabel(#5) ///
                       xlabel(1 "B/T" 2 "D/N" 3 "Total" 4 "Homog.", labsize(small) noticks) xscale(range(0.4 4.6)) ///
                       title("`xn',  {&tau} = `tq'", size(medium) color(black)) xtitle("") ///
                       ytitle("Estimated bias", size(small)) legend(off) ///
                       note("B/T: individual effects; D/N: time effects; Homog.: D(1/T+1/N).", size(vsmall)) ///
                       `G' scheme(`scheme') name(`name'_bias_`m', replace) nodraw
            }
            else {
                twoway (bar val pos, barwidth(0.5) fcolor(navy) lcolor(navy)), ///
                       yline(0, lcolor(gs6) lwidth(thin)) yscale(range(`=`ymin'-`pad'' `=`ymax'+`pad'')) ylabel(#5) ///
                       xlabel(1 "B/T", labsize(small) noticks) xscale(range(0.4 1.6)) ///
                       title("`xn',  {&tau} = `tq'", size(medium) color(black)) xtitle("") ///
                       ytitle("Estimated bias B/T", size(small)) legend(off) ///
                       `G' scheme(`scheme') name(`name'_bias_`m', replace) nodraw
            }
            local panels "`panels' `name'_bias_`m'"
            continue
        }
        quietly {
            clear
            svmat double `M', name(g)
            gen double xa = g1 - `w'/2
            gen double xb = g1 + `w'/2
        }
        if (`tw' == 1) {
            twoway (bar g2 xa, barwidth(`w') fcolor(navy) lcolor(navy)) ///
                   (bar g3 xb, barwidth(`w') fcolor(cranberry) lcolor(cranberry)) ///
                   (connected g4 g1, lcolor(black) mcolor(black) msymbol(D) msize(small)) ///
                   (scatter g5 g1, mcolor(dkorange) msymbol(Oh) msize(medium)), ///
                   yline(0, lcolor(gs6) lwidth(thin)) `xl' ///
                   title("`xn'", size(medium) color(black)) ///
                   xtitle("Quantile level {&tau}", size(small)) ytitle("Estimated bias", size(small)) ///
                   legend(order(1 "B/T (individual effects)" 2 "D/N (time effects)" 3 "Total B/T+D/N" ///
                          4 "Identical-individuals D(1/T+1/N)") rows(2)) ///
                   `G' scheme(`scheme') name(`name'_bias_`m', replace) nodraw
        }
        else {
            twoway (bar g2 g1, barwidth(`=2*`w'') fcolor(navy) lcolor(navy)), ///
                   yline(0, lcolor(gs6) lwidth(thin)) `xl' ///
                   title("`xn'", size(medium) color(black)) ///
                   xtitle("Quantile level {&tau}", size(small)) ytitle("Estimated bias B/T", size(small)) ///
                   legend(off) `G' scheme(`scheme') name(`name'_bias_`m', replace) nodraw
        }
        local panels "`panels' `name'_bias_`m'"
    }
    restore
    _xtqp_finish "`panels'" "`name'_bias" "Incidental-parameter bias, Theorem 1" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  3. estimator comparison at one tau
* ---------------------------------------------------------------------
program define _xtqp_compare
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xtqp_style
    local G `"`r(g)'"'
    local p  = e(k_x)
    local xv "`e(indepvars)'"
    local tq : word `j' of `e(quantiles)'
    local tq : di %4.2f `tq'
    local z  = invnormal(1 - (1 - `level'/100)/2)
    tempname BF BA BS VF VA VS M
    matrix `BF' = e(b_fe)
    matrix `BA' = e(b_abc)
    matrix `BS' = e(b_spj)
    matrix `VF' = e(V_fe)
    matrix `VA' = e(V_abc)
    matrix `VS' = e(V_spj)
    local vjl "Omega-hat/NT"
    if ("`e(spjvce)'" == "vj") local vjl "V_J, Theorem 4"
    local panels ""
    preserve
    foreach m of local vidx {
        local xn : word `m' of `xv'
        local c = (`j'-1)*`p' + `m'
        matrix `M' = J(3, 4, .)
        local r = 0
        foreach E in F A S {
            local ++r
            matrix `M'[`r', 1] = `r'
            matrix `M'[`r', 2] = `B`E''[1, `c']
            matrix `M'[`r', 3] = `B`E''[1, `c'] - `z'*sqrt(`V`E''[`c', `c'])
            matrix `M'[`r', 4] = `B`E''[1, `c'] + `z'*sqrt(`V`E''[`c', `c'])
        }
        local fe = `BF'[1, `c']
        quietly {
            clear
            svmat double `M', name(g)
        }
        twoway (rcap g4 g3 g1 if g1 == 1, lcolor(gs5) lwidth(medthick)) ///
               (rcap g4 g3 g1 if g1 == 2, lcolor(navy) lwidth(medthick)) ///
               (rcap g4 g3 g1 if g1 == 3, lcolor(cranberry) lwidth(medthick)) ///
               (scatter g2 g1 if g1 == 1, mcolor(gs5) msymbol(O) msize(large)) ///
               (scatter g2 g1 if g1 == 2, mcolor(navy) msymbol(D) msize(large)) ///
               (scatter g2 g1 if g1 == 3, mcolor(cranberry) msymbol(T) msize(large)), ///
               yline(`fe', lcolor(gs10) lpattern(dot)) ///
               xlabel(1 "FE" 2 "ABC" 3 "SPJ", labsize(small) noticks) xscale(range(0.5 3.5)) ///
               title("`xn',  {&tau} = `tq'", size(medium) color(black)) xtitle("") ///
               ytitle("Estimate and `level'% CI", size(small)) legend(off) ///
               note("FE/ABC: Omega-hat/NT, eq.(15).  SPJ: `vjl'.", size(vsmall)) ///
               `G' scheme(`scheme') name(`name'_compare_`m', replace) nodraw
        local panels "`panels' `name'_compare_`m'"
    }
    restore
    _xtqp_finish "`panels'" "`name'_compare" "Uncorrected and bias-corrected estimators, {&tau} = `tq'" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  4. anatomy of the split-panel jackknife (eq. 19)
* ---------------------------------------------------------------------
program define _xtqp_spj
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xtqp_style
    local G `"`r(g)'"'
    local p  = e(k_x)
    local xv "`e(indepvars)'"
    local tq : word `j' of `e(quantiles)'
    local tq : di %4.2f `tq'
    local tw = e(twoway)
    local T  = e(T)
    local T1 = e(T1)
    local z  = invnormal(1 - (1 - `level'/100)/2)
    tempname BF BS VS T1m T2m RN M
    matrix `BF' = e(b_fe)
    matrix `BS' = e(b_spj)
    matrix `VS' = e(V_spj)
    matrix `T1m' = e(b_T1)
    matrix `T2m' = e(b_T2)
    matrix `RN' = e(b_Nbar)
    local spjnote "Bar: `e(level)'% CI of SPJ (contiguous time halves)."
    if (`tw' == 1) local spjnote "Bar: `e(level)'% CI of SPJ.  Random individual split(s): `e(splits)'."
    local panels ""
    preserve
    foreach m of local vidx {
        local xn : word `m' of `xv'
        local c = (`j'-1)*`p' + `m'
        local b1 = `T1m'[`j', `m']
        local b2 = `T2m'[`j', `m']
        local bT = (`T1'/`T')*`b1' + ((`T'-`T1')/`T')*`b2'
        local fe = `BF'[1, `c']
        local sp = `BS'[1, `c']
        local se = sqrt(`VS'[`c', `c'])
        if (`tw' == 1) {
            matrix `M' = (1, `b1', ., . \ 2, `b2', ., . \ 3, `bT', ., . \ ///
                          4, `RN'[`j', `m'], ., . \ 5, `fe', ., . \ 6, `sp', `sp'-`z'*`se', `sp'+`z'*`se')
            local yl `"6 "SPJ = 3FE - bbar(T) - bbar(N)" 5 "FE (full panel)" 4 "bbar(N): individual halves" 3 "bbar(T): time halves" 2 "b(T2): periods `=`T1'+1'-`T'" 1 "b(T1): periods 1-`T1'""'
        }
        else {
            matrix `M' = (1, `b1', ., . \ 2, `b2', ., . \ 3, `bT', ., . \ ///
                          5, `fe', ., . \ 6, `sp', `sp'-`z'*`se', `sp'+`z'*`se')
            local yl `"6 "SPJ = 2FE - bbar(T)" 5 "FE (full panel)" 3 "bbar(T): time halves" 2 "b(T2): periods `=`T1'+1'-`T'" 1 "b(T1): periods 1-`T1'""'
        }
        quietly {
            clear
            svmat double `M', name(g)
        }
        twoway (rcap g3 g4 g1, horizontal lcolor(cranberry) lwidth(medthick)) ///
               (scatter g1 g2 if g1 <= 2, mcolor(gs8) msymbol(O) msize(medlarge)) ///
               (scatter g1 g2 if inlist(g1, 3, 4), mcolor(navy) msymbol(Dh) msize(large)) ///
               (scatter g1 g2 if g1 == 5, mcolor(black) msymbol(O) msize(large)) ///
               (scatter g1 g2 if g1 == 6, mcolor(cranberry) msymbol(D) msize(large)), ///
               xline(`fe', lcolor(gs10) lpattern(dot)) ///
               ylabel(`yl', angle(horizontal) labsize(vsmall) nogrid) yscale(range(0.5 6.5)) ///
               title("`xn',  {&tau} = `tq'", size(medium) color(black)) ///
               xtitle("Slope estimate", size(small)) ytitle("") legend(off) ///
               note("`spjnote'", size(vsmall)) ///
               graphregion(color(white) margin(small)) plotregion(color(white) lcolor(gs11) lwidth(vthin)) ///
               xlabel(, labsize(small) grid glcolor(gs15) glwidth(vthin)) ///
               scheme(`scheme') name(`name'_spj_`m', replace) nodraw
        local panels "`panels' `name'_spj_`m'"
    }
    restore
    _xtqp_finish "`panels'" "`name'_spj" "Split-panel jackknife, eq.(19)" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  5. fitted individual and time effects
* ---------------------------------------------------------------------
program define _xtqp_effects
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xtqp_style
    local G `"`r(g)'"'
    local tq : word `j' of `e(quantiles)'
    local tq : di %4.2f `tq'
    local tw = e(twoway)
    tempname A GA TV
    matrix `A' = e(alpha)
    matrix `GA' = e(gamma)
    matrix `TV' = e(tvals)
    matrix `A' = `A'[1..., `j']
    matrix `GA' = `GA'[1..., `j']
    local alnote "Line: mean of {&alpha}{sub:i}."
    if (`tw' == 1) local alnote "Line: mean of {&alpha}{sub:i} (includes the average time effect, eq. 2)."
    local panels ""
    preserve
    if (`tw' == 1) {
        quietly {
            clear
            svmat double `TV', name(tv)
            svmat double `GA', name(ga)
        }
        twoway (spike ga1 tv1, lcolor(ltblue) lwidth(medthick)) ///
               (connected ga1 tv1, lcolor(navy) mcolor(navy) msymbol(O) msize(vsmall) lwidth(thin)), ///
               yline(0, lcolor(gs6) lwidth(thin)) ///
               title("Time effects {&gamma}{sub:t}  ({&Sigma}{sub:t}{&gamma}{sub:t} = 0)", size(medium) color(black)) ///
               xtitle("`e(tvar)'", size(small)) ytitle("Estimate", size(small)) legend(off) ///
               xlabel(, labsize(small) grid glcolor(gs15) glwidth(vthin)) ///
               `G' scheme(`scheme') name(`name'_eff_g, replace) nodraw
        local panels "`panels' `name'_eff_g"
    }
    quietly {
        clear
        svmat double `A', name(al)
        sort al1
        gen long rank = _n
        summarize al1, meanonly
        local am = r(mean)
    }
    twoway (spike al1 rank, base(`am') lcolor(ltblue) lwidth(thin)) ///
           (scatter al1 rank, mcolor(cranberry) msymbol(O) msize(vsmall)), ///
           yline(`am', lcolor(gs6) lwidth(thin)) ///
           title("Individual effects {&alpha}{sub:i}, sorted", size(medium) color(black)) ///
           xtitle("Rank of individual", size(small)) ytitle("Estimate", size(small)) legend(off) ///
           note("`alnote'", size(vsmall)) ///
           xlabel(, labsize(small) grid glcolor(gs15) glwidth(vthin)) ///
           `G' scheme(`scheme') name(`name'_eff_a, replace) nodraw
    local panels "`panels' `name'_eff_a"
    restore
    _xtqp_finish "`panels'" "`name'_effects" "Fitted fixed effects, {&tau} = `tq'" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  6. heterogeneity of densities at the quantile and NN bandwidths
* ---------------------------------------------------------------------
program define _xtqp_density
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xtqp_style
    local G `"`r(g)'"'
    local tq : word `j' of `e(quantiles)'
    local tq : di %4.2f `tq'
    tempname A H
    matrix `A' = e(a_i)
    matrix `H' = e(h_i)
    matrix `A' = `A'[1..., `j']
    matrix `H' = `H'[1..., `j']
    local panels ""
    preserve
    quietly {
        clear
        svmat double `A', name(a)
        svmat double `H', name(h)
        summarize a1
        local am = r(mean)
        local cv = r(sd)/r(mean)
    }
    local amf : di %6.4f `am'
    local cvf : di %5.3f `cv'
    twoway (histogram a1, fcolor(ltblue) lcolor(navy) lwidth(vthin)) ///
           (kdensity a1, lcolor(navy) lwidth(medthick)), ///
           xline(`am', lcolor(cranberry) lpattern(dash)) ///
           title("Densities at the quantile, a{sub:i}", size(medium) color(black)) ///
           xtitle("a{sub:i}  (eq. 12)", size(small)) ytitle("Density", size(small)) ///
           legend(order(1 "Histogram" 2 "Kernel density") rows(1)) ///
           note("Dashed: pooled a-bar = `amf';  CV = `cvf'.", size(vsmall)) ///
           xlabel(, labsize(small) grid glcolor(gs15) glwidth(vthin)) ///
           `G' scheme(`scheme') name(`name'_den_a, replace) nodraw
    twoway (scatter a1 h1, mcolor(navy) msymbol(Oh) msize(small)), ///
           title("Nearest-neighbour bandwidths", size(medium) color(black)) ///
           xtitle("NN bandwidth h{sub:i}", size(small)) ///
           ytitle("a{sub:i}", size(small)) legend(off) ///
           note("h{sub:i} follows each individual's error scale (Sec. 4.1).", size(vsmall)) ///
           xlabel(, labsize(small) grid glcolor(gs15) glwidth(vthin)) ///
           `G' scheme(`scheme') name(`name'_den_h, replace) nodraw
    local panels "`name'_den_a `name'_den_h"
    restore
    _xtqp_finish "`panels'" "`name'_density" "Heterogeneity across individuals, {&tau} = `tq'" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  combine panels into one named graph
* ---------------------------------------------------------------------
program define _xtqp_finish
    args panels gname gtitle scheme single draw
    local np : word count `panels'
    if ("`single'" != "") {
        * dashboard building block: first panel only, no overall title
        local first : word 1 of `panels'
        if (`np' == 1) {
            graph rename `first' `gname', replace
        }
        else {
            graph combine `panels', cols(`np') graphregion(color(white)) ///
                scheme(`scheme') name(`gname', replace) nodraw
        }
        exit
    }
    local cols = cond(`np' >= 2, 2, 1)
    graph combine `panels', cols(`cols') graphregion(color(white)) ///
        title("`gtitle'", size(medsmall) color(black)) scheme(`scheme') ///
        name(`gname', replace) `draw'
end
