*! _xtpsvarcsd_plot 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_plot
    version 14.0
    syntax [anything(name=type)] [, SHocks(string) RESPonses(string) COMPonent(string) BANDs(string) UNIT(string) ///
        INDexes(string) UNITLines STep(integer 1) TItle(string asis) NAME(string) EXPort(string asis) COLs(integer 0) ///
        MAXPanels(integer 16) HISTory(integer 24) PALette(string) YCOMmon *]
    if ("`e(cmd)'" != "xtpsvarcsd") {
        di as err "run an estimation subcommand of {bf:xtpsvarcsd} first"
        exit 301
    }
    local sub "`e(subcmd)'"
    local type = lower("`type'")
    if ("`type'" == "") local type irf
    local ok_fmvar irf coef factors ic
    local ok_pool irf coef
    local ok_svar irf fevd lambda fitted shocks
    local ok_proxy irf fevd coef
    local ok_hbayes irf coef factors hd chain
    local ok_s4 irf prob chain
    local ok_index irf theta forecast turning chain
    local ok_tvp irf theta forecast turning
    local ok : list posof "`type'" in ok_`sub'
    if (`ok' == 0) {
        di as err "after {bf:xtpsvarcsd `sub'} the plot types are: `ok_`sub''"
        exit 198
    }
    _xtpsvarcsd_tools load
    if ("`name'" == "") local name xtpsv_`type'
    local nm "`name'"
    if (strpos("`name'", ",")) local nm = strtrim(substr("`name'", 1, strpos("`name'", ",") - 1))
    global XPP_name "`nm'"
    global XPP_max `maxpanels'
    global XPP_cols `cols'
    global XPP_yr = cond("`ycommon'" != "", "", "yrescale")
    capture noisily _xpp_`type', shocks(`shocks') responses(`responses') component(`component') bands(`bands') unit(`unit') ///
        indexes(`indexes') `unitlines' step(`step') title(`title') history(`history') palette(`palette') `options'
    local rc = _rc
    foreach g in name max cols yr {
        global XPP_`g'
    }
    foreach g in 1 2 3 k r {
        capture graph drop __xp`g'
    }
    if (`rc') exit `rc'
    if (`"`export'"' != "") {
        qui graph display `nm'
        gettoken f o : export, parse(",")
        if (`"`o'"' == "") {
            local o ", replace"
            if (lower(substr(`"`f'"', -4, 4)) == ".png") local o ", replace width(2400)"
        }
        graph export `"`f'"' `o'
    }
end

* numeric positions of requested names (numbers or names) in a list
program define _xpp_sel, rclass
    args want all max
    local n : word count `all'
    if (`"`want'"' == "") {
        local m = min(`n', `max')
        forvalues i = 1/`m' {
            local s `s' `i'
        }
        return local sel "`s'"
        exit
    }
    foreach x of local want {
        local j : list posof "`x'" in all
        if (`j' == 0) {
            capture confirm integer number `x'
            if (_rc == 0) {
                if (`x' >= 1 & `x' <= `n') local j `x'
            }
        }
        if (`j' == 0) {
            di as err `"`x' not found; the names are: `all'"'
            exit 198
        }
        local s `s' `j'
    }
    return local sel "`s'"
end

* one figure with panels by __p, one legend, one look
program define _xpp_draw
    syntax anything(name=plots id="plots") [, NP(integer 1) PCOLS(integer 0) YT(string) XT(string) NOTE(string asis) ///
        LEG(string asis) TITLE(string asis) LROWS(integer 1) WIDE YLAB(string asis) XLAB(string asis) FIX ZX(varname) *]
    local c `pcols'
    if (`c' == 0) local c = ceil(sqrt(`np'))
    if ("$XPP_cols" != "0") local c $XPP_cols
    local c = max(1, min(`c', `np'))
    local r = ceil(`np' / `c')
    local pw = cond("`wide'" != "", 5.2, 2.7)
    local xs = min(9, max(4.6, `pw' * `c' + .5))
    local ys = min(8.5, max(3.4, 1.75 * `r' + 1))
    local yr $XPP_yr
    if ("`fix'" != "") local yr
    if ("`zx'" != "") {
        qui gen byte __zero = 0 if __p < .
        local plots `plots' (line __zero `zx', lcolor(gs9) lwidth(thin))
    }
    if (`"`ylab'"' == "") local ylab #4
    if (`"`xlab'"' == "") local xlab #6
    if (`"`leg'"' != "") local lg legend(order(`leg') rows(`lrows') size(vsmall) symxsize(6) keygap(1) colgap(4) region(lstyle(none)) bmargin(zero))
    else local lg legend(off)
    if (`"`leg'"' != "") local lb legend(on position(6))
    else local lb legend(off)
    if (`"`title'"' != "") local tt title(`title', size(medsmall) color(black))
    twoway `plots', by(__p, cols(`c') `yr' `lb' `tt' note(`note', size(vsmall) color(gs6)) ///
            graphregion(color(white) margin(small)) plotregion(margin(zero)) imargin(small)) ///
        subtitle(, size(small) color(black) fcolor(none) lcolor(none) margin(small)) ///
        ytitle("`yt'", size(small)) xtitle("`xt'", size(vsmall)) ///
        ylabel(`ylab', angle(0) labsize(small) tlcolor(gs9) grid glcolor(gs15) glwidth(vthin)) ///
        xlabel(`xlab', labsize(small) tlcolor(gs9)) yscale(lcolor(gs9)) xscale(lcolor(gs9)) ///
        plotregion(lcolor(gs12) margin(small)) graphregion(color(white)) `lg' ///
        scheme(s1color) xsize(`xs') ysize(`ys') name($XPP_name, replace) `options'
end

* time format of the panel
program define _xpp_tfmt, rclass
    local f "%9.0g"
    capture confirm variable `e(tvar)', exact
    if (_rc == 0 & "`e(tvar)'" != "") local f : format `e(tvar)'
    if ("`f'" == "") local f "%9.0g"
    return local f "`f'"
end

program define _xpp_irf
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    local sn `"`e(shocknames)'"'
    local rn `"`e(respnames)'"'
    local component = lower("`component'")
    if ("`component'" == "") local component composite
    if (!inlist("`component'", "composite", "common", "idiosyncratic", "all")) {
        di as err "component() must be composite, common, idiosyncratic or all"
        exit 198
    }
    if ("`component'" != "composite" & "`e(subcmd)'" != "svar") {
        di as err "component() applies after {bf:xtpsvarcsd svar}"
        exit 198
    }
    tempname M C I U
    capture matrix `M' = e(irf)
    local bad = _rc
    if (`bad' == 0) local bad = `M'[1, 1] >= .
    if (`bad') {
        di as err "the responses were not kept in e(irf); estimate again with shockunit() or a smaller step()"
        exit 111
    }
    if ("`component'" == "common") matrix `M' = e(irf_common)
    if ("`component'" == "idiosyncratic") matrix `M' = e(irf_idio)
    local all = "`component'" == "all"
    if (`all') {
        matrix `C' = e(irf_common)
        matrix `I' = e(irf_idio)
    }
    local lc 5
    local hc 6
    if ("`bands'" != "") {
        if ("`e(subcmd)'" != "proxy" | !inlist("`bands'", "boot", "mgse", "mgpc")) {
            di as err "bands(boot|mgse|mgpc) applies after {bf:xtpsvarcsd proxy}"
            exit 198
        }
        if ("`bands'" == "mgse") local lc 8
        if ("`bands'" == "mgse") local hc 9
        if ("`bands'" == "mgpc") local lc 10
        if ("`bands'" == "mgpc") local hc 11
    }
    local hasu 0
    if ("`unitlines'" != "" & `all' == 0) {
        capture matrix `U' = e(irf_units)
        if (_rc == 0) {
            if (`U'[1, 1] < .) local hasu 1
        }
        if (`hasu' == 0) di as txt "(unit responses are not available after `e(subcmd)')"
    }
    * shocks present in the matrix (a single unit may have been traced)
    mata: st_local("pres", invtokens(strofreal(uniqrows(st_matrix("`M'")[., 1])')))
    if (`"`shocks'"' == "") {
        foreach j of local pres {
            local sc : word `j' of `sn'
            local shocks `shocks' `sc'
        }
    }
    _xpp_sel `"`shocks'"' `"`sn'"' 99
    local ss `r(sel)'
    _xpp_sel `"`responses'"' `"`rn'"' 99
    local rr `r(sel)'
    local ns : word count `ss'
    local np = `ns' * `: word count `rr''
    if (`np' > $XPP_max) {
        di as err "`np' panels: choose with shocks() and responses(), or raise maxpanels()"
        exit 198
    }
    preserve
    qui {
        drop _all
        svmat double `M', name(m)
        if (`all') {
            svmat double `C', name(c)
            svmat double `I', name(i)
        }
        gen int __p = .
        local g 0
        foreach r of local rr {
            foreach s of local ss {
                local ++g
                replace __p = `g' if m1 == `s' & m2 == `r'
                label define __p `g' "`: word `s' of `sn'' {&rarr} `: word `r' of `rn''", add
            }
        }
        label values __p __p
        gen int __u = 0
        gen double __y = .
        if (`hasu') {
            tempname UT
            mata: st_matrix("`UT'", st_matrix("`U'")[|1, 2 \ ., .|]')
            svmat double `UT', name(u)
            local nu = colsof(`UT')
            local n0 = _N
            expand `=`nu' + 1'
            bysort __p m1 m2 m3: replace __u = _n - 1
            forvalues q = 1/`nu' {
                replace __y = u`q' if __u == `q'
            }
        }
        keep if __p < .
        sort __p __u m3
    }
    local pc = cond(`ns' > 1, `ns', 0)
    if (`all') {
        _xpp_draw (line m4 m3, lcolor("0 62 120") lwidth(medthick)) ///
            (line c4 m3, lcolor("200 70 30") lwidth(medthick) lpattern(dash)) ///
            (line i4 m3, lcolor("60 130 80") lwidth(medthick) lpattern(shortdash)), ///
            np(`np') pcols(`pc') xt(Step) zx(m3) title(`title') leg(1 "Composite shock" 2 "Common shock" 3 "Idiosyncratic shock") ///
            note("Shock {&rarr} response. Medians over units.") `options'
        restore
        exit
    }
    local lv = e(level)
    local l1 "Estimate"
    local l2 "`lv'% band"
    if ("`e(subcmd)'" == "svar") local l1 "Median over units"
    if ("`e(subcmd)'" == "svar") local l2 "Quantiles `=100 * e(q_lo)' and `=100 * e(q_hi)' over units"
    if ("`e(subcmd)'" == "svar") {
        if (e(q_lo) >= 1) local l2 "Quantiles `=e(q_lo)' and `=e(q_hi)' over units"
    }
    if (inlist("`e(subcmd)'", "hbayes", "s4", "index", "tvp")) local l1 "Posterior median"
    if (inlist("`e(subcmd)'", "hbayes", "s4", "index", "tvp")) local l2 "`lv'% credible band"
    if (inlist("`e(subcmd)'", "s4", "index", "tvp")) local big " Names are variable:unit."
    if (`hasu') {
        _xpp_draw (rarea m`lc' m`hc' m3 if __u == 0, color("196 212 232") lwidth(none)) ///
            (line __y m3 if __u > 0, connect(L) lcolor(gs11) lwidth(vthin)) ///
            (line m4 m3 if __u == 0, lcolor("0 62 120") lwidth(medthick)), ///
            np(`np') pcols(`pc') xt(Step) zx(m3) title(`title') leg(3 "`l1'" 1 "`l2'" 2 "Each unit") note("Shock {&rarr} response.`big'") `options'
    }
    else {
        _xpp_draw (rarea m`lc' m`hc' m3, color("196 212 232") lwidth(none)) (line m4 m3, lcolor("0 62 120") lwidth(medthick)), ///
            np(`np') pcols(`pc') xt(Step) zx(m3) title(`title') leg(2 "`l1'" 1 "`l2'") note("Shock {&rarr} response.`big'") `options'
    }
    restore
end

program define _xpp_fevd
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname F
    capture matrix `F' = e(fevd)
    local bad = _rc
    if (`bad' == 0) local bad = `F'[1, 1] >= .
    if (`bad') {
        di as err "the variance decomposition needs as many shocks as variables"
        exit 111
    }
    local sn `"`e(shocknames)'"'
    local rn `"`e(respnames)'"'
    local S : word count `sn'
    local split = "`e(subcmd)'" == "svar"
    _xpp_sel `"`responses'"' `"`rn'"' 99
    local rr `r(sel)'
    local np : word count `rr'
    local pal `""0 62 120" "214 120 40" "60 130 80" "140 70 140" "190 60 60" "90 90 90" "40 160 170" "190 160 40""'
    preserve
    qui {
        drop _all
        svmat double `F', name(f)
        sort f2 f3 f1
        by f2 f3: gen double hi = 100 * sum(f4)
        by f2 f3: gen double lo = cond(_n == 1, 0, hi[_n - 1])
        gen double mid = hi
        if (`split') replace mid = lo + 100 * f5
        gen int __p = .
        local g 0
        foreach r of local rr {
            local ++g
            replace __p = `g' if f2 == `r'
            label define __p `g' "`: word `r' of `rn''", add
        }
        label values __p __p
        keep if __p < .
    }
    local c 0
    forvalues s = 1/`S' {
        local col : word `=mod(`s' - 1, 8) + 1' of `pal'
        local a : word `s' of `sn'
        if (`split') {
            local pl `pl' (rarea lo mid f3 if f1 == `s', color("`col'") lwidth(none)) (rarea mid hi f3 if f1 == `s', color("`col'*.4") lwidth(none))
            local ord `ord' `=`c' + 1' "`a', common" `=`c' + 2' "`a', idiosyncratic"
            local c = `c' + 2
        }
        else {
            local ++c
            local pl `pl' (rarea lo hi f3 if f1 == `s', color("`col'*.8") lwidth(none))
            local ord `ord' `c' "`a'"
        }
    }
    _xpp_draw `pl', np(`np') xt(Step) yt(Percent of forecast-error variance) ylab(0(25)100) title(`title') leg(`ord') lrows(`=ceil(`c' / 4)') fix ///
        note("Panels: response variables. Areas: shocks.") `options'
    restore
end

program define _xpp_lambda
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname L
    matrix `L' = e(lambda)
    local sn `"`e(shocknames)'"'
    _xpp_sel `"`shocks'"' `"`sn'"' 99
    local ss `r(sel)'
    preserve
    qui {
        drop _all
        svmat double `L', name(l)
        local g 0
        foreach s of local ss {
            local ++g
            local a`g' : word `s' of `sn'
            rename l`=`s' + 2' v`g'
        }
        keep v*
        gen long __o = _n
        reshape long v, i(__o) j(__p)
        drop if v >= .
        sort __p v
        by __p: gen rk = _n
        by __p: egen double mu = mean(v)
        sum v, meanonly
        local yl 0(.2)1
        if (r(min) < 0) local yl -1(.5)1
        forvalues j = 1/`g' {
            label define __p `j' "`a`j''", add
        }
        label values __p __p
        sum rk, meanonly
        local nu = r(max)
    }
    _xpp_draw (dropline v rk, lcolor("196 212 232") lwidth(medthick) mcolor("0 62 120") msize(medsmall) base(0)) ///
        (line mu rk, lcolor("200 70 30") lpattern(dash)), np(`g') pcols(`=min(`g', 3)') yt(Loading) xt("Units, from the smallest to the largest loading") ///
        ylab(`yl') xlab(1(`=max(1, ceil(`nu' / 8))')`nu') fix title(`title') leg(1 "Unit" 2 "Mean") ///
        note("Correlation of each unit's composite shock with the common shock.") `options'
    restore
end

program define _xpp_shocks
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname L
    matrix `L' = e(commonshocks)
    local sn `"`e(shocknames)'"'
    _xpp_sel `"`shocks'"' `"`sn'"' 99
    local ss `r(sel)'
    foreach s of local ss {
        local lab `"`lab' "`: word `s' of `sn''""'
    }
    _xpp_series `L' "`ss'" `"`lab'"' , title(`title') note("Common structural shocks, standard deviation one.") `options'
end

program define _xpp_factors
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname L Q
    if (e(k_factors) == 0) {
        di as err "the model has no common factor"
        exit 111
    }
    matrix `L' = e(factors)
    local k = colsof(`L') - 1
    if ("`e(subcmd)'" == "hbayes") {
        matrix `Q' = e(factoreq)
        local rn `"`e(respnames)'"'
    }
    forvalues s = 1/`k' {
        local ss `ss' `s'
        local a "Factor `s'"
        if ("`e(subcmd)'" == "hbayes") {
            local a "Factor `s', equation `: word `=`Q'[1, `s']' of `rn''"
        }
        local lab `"`lab' "`a'""'
    }
    _xpp_series `L' "`ss'" `"`lab'"' , title(`title') note("Estimated common factors.") `options'
end

* time series stored in a matrix: time, series 1, series 2, ...
program define _xpp_series
    gettoken L 0 : 0
    gettoken ss 0 : 0
    gettoken lab 0 : 0
    syntax [, title(string asis) note(string asis) *]
    _xpp_tfmt
    local tf `r(f)'
    preserve
    qui {
        drop _all
        svmat double `L', name(l)
        local g 0
        foreach s of local ss {
            local ++g
            rename l`=`s' + 1' v`g'
            local lb`g' "`: word `g' of `lab''"
        }
        keep l1 v*
        reshape long v, i(l1) j(__p)
        forvalues q = 1/`g' {
            label define __p `q' `"`lb`q''"', add
        }
        label values __p __p
        format l1 `tf'
        sort __p l1
    }
    _xpp_draw (line v l1, lcolor("0 62 120") lwidth(medium)), np(`g') pcols(1) wide zx(l1) title(`title') note(`note') `options'
    restore
end

program define _xpp_ic
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname I K
    matrix `I' = e(ic)
    matrix `K' = e(khat)
    preserve
    qui {
        drop _all
        svmat double `I', name(i)
        forvalues j = 1/6 {
            rename i`=`j' + 1' v`j'
        }
        reshape long v, i(i1) j(q)
        gen int __p = 1 + (q > 3)
        gen int w = q - 3 * (q > 3)
        gen double s = .
        forvalues j = 1/6 {
            replace s = v if q == `j' & i1 == `K'[1, `j']
        }
        label define __p 1 "PC{sub:p} criteria" 2 "IC{sub:p} criteria"
        label values __p __p
        sort __p w i1
    }
    local cl `""0 62 120" "214 120 40" "60 130 80""'
    forvalues j = 1/3 {
        local col : word `j' of `cl'
        local pl `pl' (connected v i1 if w == `j', lcolor("`col'") mcolor("`col'") msymbol(o) msize(small))
    }
    _xpp_draw `pl' (scatter s i1, msymbol(Oh) msize(large) mcolor(black)), np(2) pcols(2) xt(Number of factors) title(`title') ///
        leg(1 "Penalty 1" 2 "Penalty 2" 3 "Penalty 3" 4 "Minimum") note("Criteria of Bai and Ng (2002) for the stacked VAR residuals.") `options'
    restore
end

program define _xpp_coef
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname B b V
    matrix `B' = e(b_units)
    matrix `b' = e(b)
    matrix `V' = e(V)
    local eq : coleq `b'
    local cn : colnames `b'
    local rn `"`e(respnames)'"'
    _xpp_sel `"`responses'"' `"`rn'"' 99
    foreach r in `r(sel)' {
        local want `want' `: word `r' of `rn''
    }
    local n = colsof(`b')
    local z = invnormal(.975)
    if ("`e(subcmd)'" == "pool" & "`e(estimator)'" != "" & "`e(estimator)'" != "mg") local est = upper("`e(estimator)'")
    else local est "Mean of the units"
    preserve
    qui {
        drop _all
        svmat double `B', name(b)
        gen double v = .
        gen double lo = .
        gen double hi = .
        gen double mid = .
        gen int __p = .
        tempfile A
        local g 0
        local N = _N
        forvalues j = 1/`n' {
            local e : word `j' of `eq'
            local c : word `j' of `cn'
            local in : list posof "`e'" in want
            if (`in' > 0 & "`c'" != "_cons" & "`c'" != "_trend" & `g' < $XPP_max) {
                local ++g
                replace v = b`=`j' + 1'
                replace mid = `b'[1, `j']
                replace lo = mid - `z' * sqrt(`V'[`j', `j'])
                replace hi = mid + `z' * sqrt(`V'[`j', `j'])
                replace __p = `g'
                local lb`g' "`e': `c'"
                if (`g' > 1) append using `A'
                save `A', replace
                keep if _n <= `N'
            }
        }
        use `A', clear
        keep v lo hi mid __p
        drop if v >= .
        sort __p v
        by __p: gen rk = _n
        forvalues q = 1/`g' {
            label define __p `q' `"`lb`q''"', add
        }
        label values __p __p
        sum rk, meanonly
        local nu = r(max)
    }
    local K : word count `want'
    _xpp_draw (rarea lo hi rk, color("196 212 232") lwidth(none)) (line mid rk, lcolor("200 70 30") lwidth(medium)) ///
        (scatter v rk, mcolor("0 62 120") msize(medsmall)), np(`g') pcols(`=ceil(`g' / `K')') zx(rk) xt("Units, from the smallest to the largest estimate") ///
        xlab(1(`=max(1, ceil(`nu' / 8))')`nu') title(`title') leg(3 "Unit" 2 "`est'" 1 "95% band") note("Equation: regressor.") `options'
    restore
end

program define _xpp_fitted
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname F A
    capture matrix `F' = e(irf_fitted)
    if (_rc | "`e(covariates)'" == "") {
        di as err "estimate {bf:xtpsvarcsd svar} with covariates() first"
        exit 111
    }
    local c 5
    if ("`component'" == "common") local c 6
    if ("`component'" == "idiosyncratic") local c 7
    local cv `e(covariates)'
    local x 1
    if (`"`indexes'"' != "") {
        local x : list posof "`indexes'" in cv
        if (`x' == 0) {
            di as err "indexes() must name one of the covariates: `cv'"
            exit 198
        }
    }
    local sn `"`e(shocknames)'"'
    local rn `"`e(respnames)'"'
    _xpp_sel `"`shocks'"' `"`sn'"' 99
    local ss `r(sel)'
    _xpp_sel `"`responses'"' `"`rn'"' 99
    local rr `r(sel)'
    local p1 = 2 * `x' - 1
    local p2 = 2 * `x'
    preserve
    qui {
        drop _all
        svmat double `F', name(f)
        gen int __p = .
        local g 0
        foreach r of local rr {
            foreach s of local ss {
                local ++g
                replace __p = `g' if f2 == `s' & f3 == `r'
                label define __p `g' "`: word `s' of `sn'' {&rarr} `: word `r' of `rn''", add
            }
        }
        label values __p __p
        keep if __p < .
        sort __p f1 f4
    }
    local xn : word `x' of `cv'
    local ns : word count `ss'
    _xpp_draw (line f`c' f4 if f1 == `p1', lcolor("0 62 120") lwidth(medthick)) ///
        (line f`c' f4 if f1 == `p2', lcolor("200 70 30") lwidth(medthick) lpattern(dash)), np(`g') pcols(`=cond(`ns' > 1, `ns', 0)') zx(f4) xt(Step) ///
        title(`title') leg(1 "`xn' at its 25th percentile" 2 "`xn' at its 75th percentile") note("Shock {&rarr} predicted response.") `options'
    restore
end

program define _xpp_hd
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname D
    capture matrix `D' = e(hd)
    local bad = _rc
    if (`bad' == 0) local bad = `D'[1, 1] >= .
    if (`bad') {
        di as err "estimate {bf:xtpsvarcsd hbayes} with the option hdecomp first"
        exit 111
    }
    local sn `"`e(shocknames)'"'
    local rn `"`e(respnames)'"'
    local K : word count `rn'
    _xpp_sel `"`responses'"' `"`rn'"' 99
    local rr `r(sel)'
    _xpp_tfmt
    local tf `r(f)'
    if ("`unit'" == "") local unit = `D'[1, 1]
    local pal `""175 175 175" "0 62 120" "214 120 40" "60 130 80" "140 70 140" "190 60 60" "40 160 170" "190 160 40""'
    preserve
    qui {
        drop _all
        svmat double `D', name(d)
        keep if d1 == `unit'
        if (_N == 0) {
            noi di as err "unit(`unit') is not in the decomposition"
            exit 198
        }
        format d2 `tf'
        gen double p = 0
        gen double q = 0
        forvalues j = 0/`K' {
            local c = 6 + `j'
            gen double a`j' = cond(d`c' >= 0, p, q)
            replace p = p + d`c' if d`c' >= 0
            replace q = q + d`c' if d`c' < 0
            gen double b`j' = cond(d`c' >= 0, p, q)
        }
        gen double net = d4 - d5
        sort d3 d2
        local dt = d2[2] - d2[1]
        gen int __p = .
        local g 0
        foreach r of local rr {
            local ++g
            replace __p = `g' if d3 == `r'
            label define __p `g' "`: word `r' of `rn'', unit `unit'", add
        }
        label values __p __p
        keep if __p < .
        sort __p d2
    }
    forvalues j = 0/`K' {
        local col : word `=mod(`j', 8) + 1' of `pal'
        local pl `pl' (rbar a`j' b`j' d2, color("`col'") barwidth(`=.8 * `dt'') lwidth(none))
        local a "Common factors"
        if (`j' > 0) {
            local a "Shock `: word `j' of `sn''"
        }
        local ord `ord' `=`j' + 1' "`a'"
    }
    _xpp_draw `pl' (line net d2, lcolor(black) lwidth(medium)), np(`g') pcols(1) wide zx(d2) title(`title') ///
        leg(`ord' `=`K' + 2' "Series less baseline") lrows(`=ceil((`K' + 2) / 4)') note("Contribution of the factors and of the structural shocks to the series.") `options'
    restore
end

program define _xpp_chain
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname C
    matrix `C' = e(chain)
    if ("`e(subcmd)'" == "hbayes") local nm `""Degree of heterogeneity {&lambda}""'
    if ("`e(subcmd)'" == "s4") local nm `""Deviance" "Number of DI restrictions" "Number of CSH restrictions" "Number of SI restrictions""'
    if ("`e(subcmd)'" == "index") {
        local nm `""Log likelihood""'
        forvalues j = 2/`=colsof(`C') - 1' {
            local nm `"`nm' "Variance of {&theta}, component `=`j' - 1'""'
        }
        local nm `"`nm' "{&sigma}{sup:2}""'
    }
    preserve
    qui {
        drop _all
        svmat double `C', name(c)
        gen long it = _n
        local g 0
        forvalues j = 1/`=colsof(`C')' {
            sum c`j'
            if (r(sd) > 0 & r(sd) < .) {
                local ++g
                rename c`j' v`g'
                local lb`g' `"`: word `j' of `nm''"'
            }
        }
        if (`g' == 0) {
            noi di as err "nothing varies in the stored chain"
            exit 111
        }
        keep it v*
        reshape long v, i(it) j(__p)
        forvalues q = 1/`g' {
            label define __p `q' `"`lb`q''"', add
        }
        label values __p __p
        sort __p it
        by __p: egen double mu = mean(v)
    }
    _xpp_draw (line v it, lcolor("90 130 175") lwidth(vthin)) (line mu it, lcolor("200 70 30") lwidth(medium)), np(`g') pcols(`=cond(`g' > 3, 2, 1)') ///
        wide xt(Draw kept) title(`title') leg(1 "Draws" 2 "Mean") note("A stable level without trend is a sign of convergence.") `options'
    restore
end

* matrices of posterior probabilities, one cell for each pair of units
program define _xpp_prob
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    local units `"`e(units)'"'
    local N : word count `units'
    local palette = lower("`palette'")
    if ("`palette'" == "") local palette blues
    if (!inlist("`palette'", "blues", "parula", "grays")) {
        di as err "palette() must be blues, parula or grays"
        exit 198
    }
    * probability 0 to 1 in ten bins; a dark cell is a link (or a difference) found in the data
    if ("`palette'" == "blues") local pal `""8 48 107" "8 69 148" "33 102 172" "66 133 190" "107 164 208" "150 190 222" "186 212 235" "212 228 243" "230 239 248" "243 247 252""'
    if ("`palette'" == "grays") local pal `""40 40 40" "64 64 64" "90 90 90" "115 115 115" "140 140 140" "166 166 166" "190 190 190" "212 212 212" "230 230 230" "246 246 246""'
    if ("`palette'" == "parula") local pal `""53 42 135" "15 92 221" "18 125 216" "7 156 207" "21 177 180" "89 189 140" "165 190 107" "225 185 82" "252 206 46" "249 251 14""'
    local which `component'
    if ("`which'" == "") {
        foreach m in di csh si {
            if (strpos("`e(search)'", "`m'(search)")) local which `which' `m'
        }
        if ("`which'" == "") local which di csh si
    }
    local t_di "No dynamic link"
    local t_csh "Same own dynamics"
    local t_si "No error link"
    local s_di "lags of the column unit do not enter the row unit"
    local s_csh "equal own-lag coefficients in the two units"
    local s_si "no contemporaneous link of the errors"
    local np : word count `which'
    local ls = cond(`N' <= 5, "medium", cond(`N' <= 8, "small", cond(`N' <= 12, "vsmall", "tiny")))
    local ax = cond(`N' <= 8, "medium", cond(`N' <= 14, "small", "vsmall"))
    forvalues i = 1/`N' {
        local u = abbrev("`: word `i' of `units''", 10)
        local yl `yl' `=`N' + 1 - `i'' "`u'"
        local xl `xl' `i' "`u'"
    }
    local ang = cond(`N' > 8, 90, 0)
    local g 0
    foreach m of local which {
        if (!inlist("`m'", "di", "csh", "si")) {
            di as err "component() after s4 may contain di, csh and si"
            exit 198
        }
        local ++g
        tempname M
        matrix `M' = e(p_`m')
        preserve
        qui {
            drop _all
            set obs `=`N' * `N''
            gen r = floor((_n - 1) / `N') + 1
            gen x = mod(_n - 1, `N') + 1
            gen double v = `M'[r, x]
            replace v = . if r == x
            gen y = `N' + 1 - r
            gen double y0 = y - .48
            gen double y1 = y + .48
            gen bin = min(10, floor(v * 10 + 1e-9) + 1) if v < .
            gen str5 s = string(v, "%4.2f") if v < .
        }
        local pl (rbar y0 y1 x if v >= ., barwidth(.96) fcolor(gs14) lcolor(gs14) lwidth(vthin))
        forvalues b = 1/10 {
            local col : word `b' of `pal'
            local pl `pl' (rbar y0 y1 x if bin == `b', barwidth(.96) fcolor("`col'") lcolor(gs12) lwidth(vthin))
        }
        if (`N' <= 14) {
            local dk = cond("`palette'" == "parula", 4, 5)
            local pl `pl' (scatter y x if bin <= `dk', msymbol(none) mlabel(s) mlabposition(0) mlabcolor(white) mlabsize(`ls'))
            local pl `pl' (scatter y x if bin > `dk' & bin < ., msymbol(none) mlabel(s) mlabposition(0) mlabcolor("40 50 65") mlabsize(`ls'))
        }
        twoway `pl', title("{bf:`t_`m''}", size(medlarge) color(black) margin(b=1)) subtitle("`s_`m''", size(medsmall) color(gs6) margin(b=2)) ///
            ytitle("") xtitle("") graphregion(color(white) margin(small)) plotregion(color(white) margin(zero) lstyle(none)) legend(off) aspectratio(1) ///
            ylabel(`yl', angle(0) labsize(`ax') nogrid notick) xlabel(`xl', angle(`ang') labsize(`ax') notick) ///
            yscale(range(.5 `=`N' + .5') noline) xscale(range(.5 `=`N' + .5') noline) scheme(s1color) name(__xp`g', replace) nodraw `options'
        restore
        local gs `gs' __xp`g'
    }
    * colour key
    preserve
    qui {
        drop _all
        set obs 10
        gen x = (_n - .5) / 10
        gen y0 = 0
        gen y1 = 1
    }
    local pl
    forvalues b = 1/10 {
        local col : word `b' of `pal'
        local pl `pl' (rbar y0 y1 x in `b', barwidth(.1) fcolor("`col'") lcolor(gs12) lwidth(vthin))
    }
    local a = cond(`np' == 1, .15, cond(`np' == 2, .6, 1))
    twoway `pl', legend(off) ytitle("") xtitle("Posterior probability that the restriction holds. Dark cells: a link, or a difference, is present.", size(medium) color(gs5)) ///
        ylabel(none) yscale(off range(0 1)) xscale(range(`=-`a'' `=1 + `a'') noline) ///
        xlabel(0 "0" .25 ".25" .5 ".50" .75 ".75" 1 "1", labsize(medium) tlcolor(gs9)) ///
        graphregion(color(white) margin(t=1 b=1)) plotregion(margin(zero) lstyle(none)) fysize(13) scheme(s1color) name(__xpk, replace) nodraw
    restore
    graph combine `gs', rows(1) graphregion(color(white) margin(zero)) imargin(small) scheme(s1color) xsize(`=3.2 * `np'') ysize(3.5) name(__xpr, replace) nodraw
    if (`"`title'"' != "") local tt title(`title', size(medsmall) color(black))
    graph combine __xpr __xpk, cols(1) `tt' graphregion(color(white) margin(small)) imargin(zero) scheme(s1color) ///
        xsize(`=max(4, 3.2 * `np')') ysize(4.2) name($XPP_name, replace)
end

program define _xpp_theta
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname T
    matrix `T' = e(theta)
    local nm `"`e(indexnames)'"'
    _xpp_sel `"`indexes'"' `"`nm'"' $XPP_max
    local ii `r(sel)'
    local np : word count `ii'
    _xpp_tfmt
    local tf `r(f)'
    preserve
    qui {
        drop _all
        svmat double `T', name(t)
        format t2 `tf'
        gen int __p = .
        local g 0
        foreach i of local ii {
            local ++g
            local a : word `i' of `nm'
            if ("`a'" == "common") local a "Common index"
            if (substr("`a'", 1, 5) == "unit:") local a "Unit `=substr("`a'", 6, .)'"
            if (substr("`a'", 1, 4) == "var:") local a "Variable `=substr("`a'", 5, .)'"
            replace __p = `g' if t1 == `i'
            label define __p `g' "`a'", add
        }
        label values __p __p
        keep if __p < .
        sort __p t2
    }
    _xpp_draw (rarea t6 t7 t2, color("196 212 232") lwidth(none)) (line t5 t2, lcolor("0 62 120") lwidth(medthick)), np(`np') xlab(#4) zx(t2) ///
        title(`title') leg(2 "Posterior median" 1 "`e(level)'% credible band") note("Coefficients over time.") `options'
    restore
end

program define _xpp_forecast
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname F ids
    if (e(horizon) == 0) {
        di as err "estimate with forecast() or holdout() first"
        exit 111
    }
    matrix `F' = e(forecast)
    local rn `"`e(varnames)'"'
    local units `"`e(units)'"'
    matrix `ids' = e(ids)
    _xpp_sel `"`responses'"' `"`rn'"' 99
    local rr `r(sel)'
    _xpp_sel `"`unit'"' `"`units'"' 99
    local uu `r(sel)'
    local nr : word count `rr'
    local np = `: word count `uu'' * `nr'
    if (`np' > $XPP_max) {
        di as err "`np' panels: choose with unit() and responses(), or raise maxpanels()"
        exit 198
    }
    _xpp_tfmt
    local tf `r(f)'
    qui count if e(sample)
    if (r(N) == 0) {
        di as err "the estimation data are no longer in memory"
        exit 111
    }
    local org = e(origin)
    local dl = e(delta)
    local t0 = `org' - (`history' - 1) * `dl'
    tsrevar `e(varlist)'
    local yv `r(varlist)'
    preserve
    qui {
        tempvar es
        gen byte `es' = e(sample)
        keep if `es'
        keep `e(ivar)' `e(tvar)' `yv'
        rename `e(ivar)' __i
        rename `e(tvar)' __t
        local j 0
        foreach v of local yv {
            local ++j
            rename `v' __y`j'
        }
        reshape long __y, i(__i __t) j(__v)
        gen byte __k = 0
        keep if __t >= `t0'
        tempfile hist
        save `hist'
        * the forecast starts from the last observation
        keep if __t == `org'
        replace __k = 1
        gen double f6 = __y
        gen double f7 = __y
        gen double f8 = __y
        tempfile start
        save `start'
        drop _all
        svmat double `F', name(f)
        rename f1 __i
        rename f2 __v
        gen double __t = `org' + f3 * `dl'
        gen byte __k = 1
        append using `start'
        append using `hist'
        format __t `tf'
        gen int __p = .
        local g 0
        foreach r of local rr {
            foreach u of local uu {
                local ++g
                replace __p = `g' if __i == `ids'[`u', 1] & __v == `r'
                label define __p `g' "`: word `r' of `rn'', unit `: word `u' of `units''", add
            }
        }
        label values __p __p
        keep if __p < .
        * an explosive band must not hide the data
        sort __p __k __t
        tempvar a b
        by __p: egen double `a' = min(cond(__k == 0, __y, .))
        by __p: egen double `b' = max(cond(__k == 0, __y, .))
        gen double __w = `b' - `a'
        count if __k == 1 & ((f7 < `a' - __w & f7 < .) | (f8 > `b' + __w & f8 < .) | (f6 < `a' - __w) | (f6 > `b' + __w & f6 < .))
        local cut = r(N) > 0
        foreach f in f6 f7 f8 {
            replace `f' = min(max(`f', `a' - __w), `b' + __w) if `f' < .
        }
        sort __p __k __t
    }
    if (`cut') local cutn " Forecasts and bands are cut at one data range beyond the series."
    _xpp_draw (rarea f7 f8 __t if __k == 1, color("247 220 200") lwidth(none)) (line __y __t if __k == 0, lcolor("0 62 120") lwidth(medium)) ///
        (line f6 __t if __k == 1, lcolor("200 70 30") lwidth(medthick)), np(`np') pcols(`=min(5, `: word count `uu'')') xlab(#4) title(`title') ///
        leg(2 "Data" 3 "Median forecast" 1 "`e(level)'% band") xline(`org', lcolor(gs9) lpattern(dash) lwidth(thin)) note("Dashed line: last observation used.`cutn'") `options'
    restore
end

program define _xpp_turning
    syntax [, shocks(string) responses(string) component(string) bands(string) unit(string) indexes(string) ///
        unitlines step(integer 1) title(string asis) history(integer 24) palette(string) *]
    tempname P
    if (e(horizon) == 0) {
        di as err "estimate with forecast() or holdout() first"
        exit 111
    }
    if (`step' < 1 | `step' > e(horizon)) {
        di as err "step() must lie between 1 and the forecast horizon, `=e(horizon)'"
        exit 198
    }
    matrix `P' = e(turning)
    local rn `"`e(varnames)'"'
    local units `"`e(units)'"'
    local N : word count `units'
    _xpp_sel `"`responses'"' `"`rn'"' 99
    local rr `r(sel)'
    forvalues i = 1/`N' {
        local xl `xl' `i' "`=abbrev("`: word `i' of `units''", 10)'"
    }
    preserve
    qui {
        drop _all
        svmat double `P', name(p)
        keep if p3 == `step'
        sort p2 p1
        by p2: gen x = _n
        gen double no = 0 if (p4 >= . | p4 == 0) & (p5 >= . | p5 == 0)
        gen int __p = .
        local g 0
        foreach r of local rr {
            local ++g
            replace __p = `g' if p2 == `r'
            label define __p `g' "`: word `r' of `rn''", add
        }
        label values __p __p
        keep if __p < .
    }
    _xpp_draw (bar p4 x, barwidth(.6) color("200 70 30")) (bar p5 x, barwidth(.6) color("0 62 120")) ///
        (scatter no x, msymbol(X) mcolor(gs8)), np(`g') pcols(`=min(`g', 3)') zx(x) yt(Probability) xt(Unit) ylab(0(.25)1) xlab(`xl') fix ///
        title(`title') leg(1 "Downturn" 2 "Upturn" 3 "Neither") xscale(range(.4 `=`N' + .6')) yscale(range(0 1)) ///
        note("Turning point at step `step' of the forecast.") `options'
    restore
end
