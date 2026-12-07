*! xtptrplot 1.0.0  04dec2026
*! Publication-quality graphs after xtptr
*!   lr        LR(gamma) / F(gamma) profile with critical value(s) and confidence set
*!   gridboot  rescaled QLR(gamma) against the grid-bootstrap quantile curve (HLS 2019)
*!   coef      regime-dependent coefficients by regime with confidence intervals
*!   regimes   share of units in each regime by period
*!   boot      bootstrap distribution of each test statistic with critical values
*!   ic        information criteria against the number of thresholds
*!   kink      fitted kink function with band, partial residuals and gamma-hat
*!   wald      sup-Wald profile W(gamma) with the bootstrap critical value
*!   all       dashboard of the graphs that apply to the fitted model
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptrplot
    version 14.0
    if ("`e(cmd)'" != "xtptr") {
        di as err "last estimates not found; run {bf:xtptr} first"
        exit 301
    }
    syntax [anything] [, THReshold(integer 0) Level(cilevel) ///
        EXPort(string) WIDth(integer 3000) NAME(string) noDRAW]
    local kink = ("`e(model)'" == "kink")
    local m = e(nth)
    if (`threshold' < 0 | `threshold' > `m') {
        di as err "threshold() must be between 1 and `m' (0 = all)"
        exit 198
    }
    if ("`anything'" == "") {
        if (`kink') local anything "kink"
        else local anything "lr"
    }
    local valid "lr gridboot coef regimes boot ic kink wald all"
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
    local types = trim("`types'")
    local dash 0
    if ("`types'" == "all") {
        local dash 1
        if (`kink') {
            local types "kink lr wald"
            if (e(kreps) > 0 & e(kreps) < .) local types "`types' boot"
        }
        else {
            local types ""
            if (`m' > 0) local types "lr"
            if ("`e(ci)'" == "gridboot") local types "`types' gridboot"
            if (`m' > 0) local types "`types' coef regimes"
            tempname F
            matrix `F' = e(Ftest)
            if (`F'[1, 7] > 0 & `F'[1, 7] < .) local types "`types' boot"
            local types "`types' ic"
        }
    }
    * types that need a threshold or a model
    foreach t of local types {
        if (`kink' & inlist("`t'", "gridboot", "coef", "regimes", "ic")) {
            di as err "plot type `t' is for the threshold (jump) model"
            exit 198
        }
        if (!`kink' & inlist("`t'", "kink", "wald")) {
            di as err "plot type `t' is for the kink model (xtptr ..., kink())"
            exit 198
        }
        if (!`kink' & `m' == 0 & inlist("`t'", "lr", "gridboot", "coef", "regimes")) {
            di as err "plot type `t' needs at least one threshold; the fitted model has none"
            exit 198
        }
        if ("`t'" == "gridboot" & "`e(ci)'" != "gridboot") {
            di as err "plot type gridboot needs xtptr ..., ci(gridboot)"
            exit 198
        }
    }
    local gl ""
    foreach t of local types {
        local nm "xtptr_`t'"
        if ("`name'" != "" & `dash' == 0) local nm "`name'"
        _xtptrplot_`t', threshold(`threshold') level(`level') name(`nm') dash(`dash')
        local gl "`gl' `nm'"
        if (`dash' == 0) {
            if ("`draw'" == "" | "`export'" != "") graph display `nm'
            if ("`export'" != "") _xtptrplot_export `nm' "`export'" `width'
        }
    }
    if (`dash') {
        local dn "xtptr_dashboard"
        if ("`name'" != "") local dn "`name'"
        local nt : word count `gl'
        local nc = cond(`nt' <= 4, 2, 3)
        local tt "Panel threshold regression: `e(depvar)' on threshold variable `e(qx)'"
        if (`kink') local tt "Panel kink regression: `e(depvar)', kink in `e(kinkvar)'"
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(`nc') ///
            title("`tt'", size(medsmall)) xsize(12) ysize(8) iscale(*0.75) nodraw
        graph display `dn'
        if ("`export'" != "") _xtptrplot_export `dn' "`export'" `width'
    }
end

* export by file extension: .png (width in pixels), .pdf, .eps, .svg, .tif
program define _xtptrplot_export
    args gname file width
    local ext = lower(substr("`file'", strrpos("`file'", ".") + 1, .))
    if inlist("`ext'", "png", "tif") {
        graph export "`file'", replace name(`gname') width(`width')
    }
    else {
        graph export "`file'", replace name(`gname')
    }
end

program define _xtptr_gstyle, rclass
    return local s "graphregion(color(white) margin(small)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small))"
end

* Parula colour map (MATLAB R2014b), n colours interpolated from 8 stops
program define _xtptr_parula, rclass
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

* which thresholds to draw
program define _xtptr_thlist, rclass
    args threshold
    local m = e(nth)
    if ("`e(model)'" == "kink") local m 1
    local js ""
    if (`threshold' > 0) local js "`threshold'"
    else {
        forvalues j = 1/`m' {
            local js "`js' `j'"
        }
    }
    return local js "`js'"
end

* ---------------------------------------------------------------- lr
program define _xtptrplot_lr
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    _xtptr_thlist `threshold'
    local js "`r(js)'"
    local nj : word count `js'
    local kink = ("`e(model)'" == "kink")
    local gl ""
    foreach j of local js {
        tempname L
        matrix `L' = e(LR`j')
        preserve
        qui drop _all
        qui svmat double `L', name(c)
        rename (c1 c2 c3) (gam lr crit)
        if (`kink') {
            local ghat = _b[Threshold:gamma]
            local lo = e(gam_lo)
            local hi = e(gam_hi)
            local ca = invchi2(1, e(level) / 100)
            local yt "F{sub:n}({&gamma})"
            local tt "Threshold F statistic (Hansen 2017, eq. 13)"
            local cav : di %5.2f `ca'
            local cnote "Dashed: asymptotic `e(level)'% critical value `cav'."
            local extra ""
            if ("`e(ci)'" == "boot") {
                local cbv : di %5.2f e(crit)
                local extra "(line crit gam, lcolor(maroon) lpattern(shortdash) lwidth(medium))"
                local cnote "Dashed: asymptotic `e(level)'% critical value `cav'; dotted: bootstrap `cbv'."
            }
            qui gen double ca = `ca'
            local lns "(line ca gam, lcolor(dkorange) lpattern(dash) lwidth(medium)) `extra'"
        }
        else {
            tempname T
            matrix `T' = e(thresholds)
            local ghat = `T'[`j', 1]
            local lo = `T'[`j', 2]
            local hi = `T'[`j', 3]
            local pcs = `T'[`j', 4]
            local yt "LR{sub:`j'}({&gamma})"
            if ("`e(ci)'" != "lr") local yt "LR{sub:`j'}({&gamma}) / {&xi}{sub:`j'}"
            local tt "Likelihood ratio, threshold `j'"
            if (`nj' == 1 & e(nth) == 1) local tt "Likelihood ratio for the threshold"
            local cl "asymptotic critical value c(`e(level)'%)"
            if ("`e(ci)'" == "gridboot") local cl "grid-bootstrap critical value"
            local cnote "Dashed: `cl'."
            if (`pcs' > 1 & `pcs' < .) local cnote "`cnote' The confidence set has `pcs' disjoint pieces."
            local lns "(line crit gam, lcolor(maroon) lpattern(dash) lwidth(medium))"
        }
        local gv : di %9.0g `ghat'
        local gv = trim("`gv'")
        local lov : di %9.0g `lo'
        local hiv : di %9.0g `hi'
        local cnote "`cnote' {&gamma}-hat = `gv'; `e(level)'% set [`=trim("`lov'")', `=trim("`hiv'")']."
        if (`dash') local cnote "{&gamma}-hat = `gv'; set [`=trim("`lov'")', `=trim("`hiv'")']"
        local nm "`name'"
        if (`nj' > 1) local nm "`name'_`j'"
        local tto `"title("`tt'", size(medium))"'
        if (`dash') local tto ""
        twoway (line lr gam, lcolor(navy) lwidth(medthick) cmissing(n)) `lns' ///
            (scatteri 0 `ghat', msymbol(D) mcolor(red) msize(small)), `st' ///
            xline(`lo' `hi', lpattern(dot) lcolor(gs8)) ytitle("`yt'") xtitle("{&gamma} (`e(qx)')") ///
            legend(off) `tto' note("`cnote'", size(vsmall)) name(`nm', replace) nodraw
        restore
        local gl "`gl' `nm'"
    }
    if (`nj' > 1) {
        graph combine `gl', name(`name', replace) graphregion(color(white)) cols(`=min(`nj', 3)') ///
            title("Likelihood ratio sequences", size(medium)) nodraw
    }
end

* ---------------------------------------------------------------- gridboot
program define _xtptrplot_gridboot
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    _xtptr_thlist `threshold'
    local js "`r(js)'"
    local nj : word count `js'
    local gl ""
    foreach j of local js {
        tempname L G T
        matrix `L' = e(LR`j')
        matrix `G' = e(GB`j')
        matrix `T' = e(thresholds)
        local ghat = `T'[`j', 1]
        local xi : di %6.3f `T'[`j', 6]
        local pcs = `T'[`j', 4]
        preserve
        qui drop _all
        local nl = rowsof(`L')
        local ng = rowsof(`G')
        qui set obs `=max(`nl', `ng')'
        qui svmat double `L', name(c)
        qui svmat double `G', name(p)
        rename (c1 c2 c3 p1 p2) (gam qlr fstar gp fp)
        local nm "`name'"
        if (`nj' > 1) local nm "`name'_`j'"
        local tto `"title("Grid bootstrap, threshold `j'", size(medium))"'
        if (`dash') local tto ""
        local cnote "Solid: QLR({&gamma})/{&xi}-hat ({&xi}-hat = `=trim("`xi'")'); dashed: F*(`e(level)'%|{&gamma}) interpolated; circles: grid-bootstrap points. Set = {&gamma} where solid < dashed"
        if (`pcs' > 1 & `pcs' < .) local cnote "`cnote' (`pcs' pieces)"
        twoway (line qlr gam, lcolor(navy) lwidth(medthick) cmissing(n)) ///
            (line fstar gam, lcolor(maroon) lpattern(dash) lwidth(medium) cmissing(n)) ///
            (scatter fp gp, msymbol(O) mcolor(maroon) msize(small)) ///
            (scatteri 0 `ghat', msymbol(D) mcolor(red) msize(small)), `st' ///
            ytitle("QLR / {&xi}") xtitle("{&gamma} (`e(qx)')") legend(off) `tto' ///
            note("`cnote'.", size(vsmall)) name(`nm', replace) nodraw
        restore
        local gl "`gl' `nm'"
    }
    if (`nj' > 1) {
        graph combine `gl', name(`name', replace) graphregion(color(white)) cols(`=min(`nj', 3)') ///
            title("Grid bootstrap confidence sets (Hidalgo, Lee and Seo 2019)", size(medium)) nodraw
    }
end

* ---------------------------------------------------------------- coef
program define _xtptrplot_coef
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    local m = e(nth)
    local R = `m' + 1
    local q = invttail(e(df_r), (1 - `level' / 100) / 2)
    tempname T
    matrix `T' = e(thresholds)
    * regime labels
    local qn "`e(qx)'"
    if (strlen("`qn'") > 8) local qn "q"
    local xl ""
    forvalues r = 1/`R' {
        if (`r' == 1) {
            local a : di %6.3g `T'[1, 1]
            local lab "`qn' < `=trim("`a'")'"
        }
        else if (`r' == `R') {
            local a : di %6.3g `T'[`m', 1]
            local lab "`qn' {&ge} `=trim("`a'")'"
        }
        else {
            local a : di %6.3g `T'[`r' - 1, 1]
            local b : di %6.3g `T'[`r', 1]
            local lab "`=trim("`a'")'-`=trim("`b'")'"
        }
        local xl `"`xl' `r' "`lab'""'
    }
    local vars "`e(rx)'"
    local nv : word count `vars'
    local gl ""
    local i 0
    foreach v of local vars {
        local ++i
        preserve
        qui drop _all
        qui set obs `R'
        qui gen int reg = _n
        qui gen double b = .
        qui gen double lo = .
        qui gen double hi = .
        forvalues r = 1/`R' {
            local bb = _b[Regime`r':`v']
            local ss = _se[Regime`r':`v']
            qui replace b = `bb' in `r'
            qui replace lo = `bb' - `q' * `ss' in `r'
            qui replace hi = `bb' + `q' * `ss' in `r'
        }
        local nm "`name'"
        if (`nv' > 1) local nm "`name'_`i'"
        qui summ lo, meanonly
        local ymn = r(min)
        qui summ hi, meanonly
        local ymx = r(max)
        local zl ""
        if (`ymn' < 0 & `ymx' > 0) local zl "yline(0, lcolor(gs10))"
        local tto `"title("Coefficient of `v' by regime", size(medium))"'
        if (`dash') local tto ""
        twoway (rcap lo hi reg, lcolor(navy) lwidth(medthick)) ///
            (scatter b reg, msymbol(O) mcolor(maroon) msize(medium)) ///
            (connected b reg, lcolor(maroon%40) lpattern(dash) msymbol(none)), `st' ///
            `zl' xlabel(`xl', labsize(small)) xscale(range(0.5 `R'.5)) ///
            xtitle("Regime of `e(qx)'") ytitle("Coefficient of `v'") legend(off) `tto' ///
            note("Points: estimates; caps: `level'% confidence intervals (`e(vcetype)' std. errors).", size(vsmall)) ///
            name(`nm', replace) nodraw
        restore
        local gl "`gl' `nm'"
    }
    if (`nv' > 1) {
        graph combine `gl', name(`name', replace) graphregion(color(white)) ///
            title("Regime-dependent coefficients", size(medium)) nodraw
    }
end

* ---------------------------------------------------------------- regimes
program define _xtptrplot_regimes
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    local R = e(nth) + 1
    tempname S
    matrix `S' = e(regshare)
    _xtptr_parula `R'
    local cols `"`r(colors)'"'
    preserve
    qui drop _all
    qui svmat double `S', name(c)
    rename c1 t
    qui gen double cum0 = 0
    local bars ""
    local lg ""
    forvalues r = 1/`R' {
        local c = `r' + 1
        qui gen double cum`r' = cum`=`r' - 1' + c`c'
        local col : word `r' of `cols'
        local bars "`bars' (rbar cum`=`r' - 1' cum`r' t, barwidth(0.8) color("`col'") lcolor(white) lwidth(vthin))"
        local lg `"`lg' `r' "Regime `r'""'
    }
    qui summ t, meanonly
    local t0 = r(min)
    local t1 = r(max)
    local stp = max(1, ceil((`t1' - `t0') / 7))
    local tto `"title("Units by regime over time", size(medium))"'
    if (`dash') local tto ""
    twoway `bars', `st' ylabel(0(0.25)1) ytitle("Share of units") xtitle("`e(tvar)'") xscale(range(`=`t0' - 0.6' `=`t1' + 0.6')) xlabel(`t0'(`stp')`t1') ///
        legend(order(`lg') rows(1) size(small) region(lcolor(white))) `tto' ///
        note("Regimes defined by `e(qx)' and the estimated thresholds.", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

* ---------------------------------------------------------------- boot
program define _xtptrplot_boot
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    local gl ""
    if ("`e(model)'" == "kink") {
        local sets "W F"
        local i 0
        foreach s of local sets {
            local ++i
            tempname B
            matrix `B' = e(boot`s')
            local obs = e(sup`s')
            local c90 = e(cv`s'90)
            local c95 = e(cv`s'95)
            local c99 = e(cv`s'99)
            local p : di %5.3f e(p`s')
            local lab = cond("`s'" == "W", "sup-Wald", "sup-F")
            _xtptr_bootpanel `B' `obs' `c90' `c95' `c99' "`lab'" "`p'" "`name'_`i'" `dash'
            local gl "`gl' `name'_`i'"
        }
    }
    else {
        tempname F
        matrix `F' = e(Ftest)
        local nt = rowsof(`F')
        forvalues j = 1/`nt' {
            if (`F'[`j', 7] > 0 & `F'[`j', 7] < .) {
                tempname B
                matrix `B' = e(bootF`j')
                local p : di %5.3f `F'[`j', 2]
                _xtptr_bootpanel `B' `=`F'[`j', 1]' `=`F'[`j', 3]' `=`F'[`j', 4]' `=`F'[`j', 5]' ///
                    "F{sub:`j'} (`=`j' - 1' vs `j')" "`p'" "`name'_`j'" `dash'
                local gl "`gl' `name'_`j'"
            }
        }
    }
    local ng : word count `gl'
    if (`ng' == 0) {
        di as err "no bootstrap replications stored; refit with reps() > 0"
        exit 198
    }
    if (`ng' == 1) {
        graph rename `gl' `name', replace
    }
    else {
        graph combine `gl', name(`name', replace) graphregion(color(white)) cols(`=min(`ng', 3)') ///
            title("Bootstrap distributions of the test statistics", size(medium)) nodraw
    }
end

program define _xtptr_bootpanel
    args B obs c90 c95 c99 lab p nm dash
    _xtptr_gstyle
    local st "`r(s)'"
    preserve
    qui drop _all
    qui svmat double `B', name(f)
    qui drop if f1 >= .
    local tto `"title("`lab'", size(medium))"'
    if (`dash') local tto `"title("`lab'", size(small))"'
    local ov : di %7.3f `obs'
    qui summ f1, meanonly
    local xlo = min(r(min), `obs')
    local xhi = max(r(max), `obs', `c99') * 1.03
    local bn "Red: observed `=trim("`ov'")', p = `p'. Dashed: 10/5/1% c.v."
    if (`dash') local bn "Obs. `=trim("`ov'")'; p = `p'"
    local xto `"xtitle("Bootstrap statistic")"'
    if (`dash') local xto `"xtitle("Bootstrap statistic", size(small))"'
    twoway (histogram f1, density bin(30) fcolor(navy%25) lcolor(navy%60)) ///
        (kdensity f1, lcolor(navy) lwidth(medthick)), `st' ///
        xline(`obs', lcolor(red) lwidth(medthick)) ///
        xline(`c90' `c95' `c99', lcolor(maroon) lpattern(dash)) ///
        ytitle("Density") `xto' legend(off) `tto' ///
        xscale(range(`xlo' `xhi')) note("`bn'", size(vsmall)) ///
        name(`nm', replace) nodraw
    restore
end

* ---------------------------------------------------------------- ic
program define _xtptrplot_ic
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    tempname IC
    matrix `IC' = e(IC)
    preserve
    qui drop _all
    qui svmat double `IC', name(c)
    rename (c1 c2 c3 c4 c5 c6 c7 c8) (m ssr ls bic aic hq bic2 bic3)
    local sel "`e(select)'"
    if ("`sel'" == "" | "`sel'" == "seq") local sel "bic"
    qui summ `sel', meanonly
    qui gen double best = `sel' if `sel' == r(min)
    local mx = m[_N]
    local tto `"title("Information criteria", size(medium))"'
    if (`dash') local tto ""
    twoway (connected bic m, lcolor(navy) mcolor(navy) msymbol(O)) ///
        (connected hq m, lcolor(forest_green) mcolor(forest_green) msymbol(T)) ///
        (connected aic m, lcolor(dkorange) mcolor(dkorange) msymbol(S)) ///
        (scatter best m, msymbol(Oh) msize(vlarge) mcolor(red)), `st' ///
        xlabel(0(1)`mx') xtitle("Number of thresholds m") ytitle("IC(m)", margin(r+3)) ///
        legend(order(1 "BIC" 2 "HQ" 3 "AIC") rows(1) size(small) region(lcolor(white))) `tto' ///
        note("IC(m) = log(SSR{sub:m}/N) + {&lambda} k(m+1)/N (Gonzalo and Pitarakis 2002); red circle: minimum of `=upper("`sel'")'.", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

* ---------------------------------------------------------------- kink
program define _xtptrplot_kink
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    local k "`e(kinkvar)'"
    local g = _b[Threshold:gamma]
    local bm = _b[Kink:`k'_minus]
    local bp = _b[Kink:`k'_plus]
    local lo = e(gam_lo)
    local hi = e(gam_hi)
    tempname K
    matrix `K' = e(kfit)
    * partial residuals: kink function + idiosyncratic residual
    local pr 0
    if ("`e(absorb)'" == "") {
        tempvar eh
        qui predict double `eh' if e(sample), e
        local pr 1
    }
    preserve
    if (`pr') {
        qui keep if e(sample)
        qui gen double px = `k'
        qui gen double py = `bm' * min(`k' - `g', 0) + `bp' * max(`k' - `g', 0) + `eh'
        keep px py
    }
    else {
        qui drop _all
    }
    local n0 = _N
    local nk = rowsof(`K')
    if (`nk' > `n0') qui set obs `nk'
    qui svmat double `K', name(k)
    rename (k1 k2 k3 k4) (x fit flo fhi)
    local sc ""
    if (`pr') local sc "(scatter py px, msymbol(Oh) mcolor(navy%25) msize(vsmall))"
    local gv : di %9.0g `g'
    local lov : di %9.0g `lo'
    local hiv : di %9.0g `hi'
    local tto `"title("Estimated kink function", size(medium))"'
    if (`dash') local tto ""
    local kn "Kink at {&gamma}-hat = `=trim("`gv'")' (dashed), `e(level)'% set [`=trim("`lov'")', `=trim("`hiv'")'] (dotted); band: pointwise `e(level)'% (delta method); circles: partial residuals."
    if (`dash') local kn "{&gamma}-hat = `=trim("`gv'")'; `e(level)'% set [`=trim("`lov'")', `=trim("`hiv'")']; band: pointwise `e(level)'%"
    twoway `sc' (rarea flo fhi x, color(maroon%20) lwidth(none)) ///
        (line fit x, lcolor(maroon) lwidth(thick)) ///
        (scatteri 0 `g', msymbol(D) mcolor(red) msize(medium)), `st' ///
        xline(`g', lcolor(red) lpattern(dash)) xline(`lo' `hi', lcolor(gs8) lpattern(dot)) ///
        xtitle("`k'") ytitle("Partial effect on `e(depvar)'") legend(off) `tto' ///
        note("`kn'", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

* ---------------------------------------------------------------- wald
program define _xtptrplot_wald
    syntax [, THReshold(integer 0) Level(cilevel) NAME(string) DASH(integer 0)]
    _xtptr_gstyle
    local st "`r(s)'"
    tempname W
    matrix `W' = e(Wg)
    local g = _b[Threshold:gamma]
    preserve
    qui drop _all
    qui svmat double `W', name(w)
    rename (w1 w2) (gam wald)
    local cl ""
    local cn ""
    if (e(kreps) > 0 & e(kreps) < .) {
        local c = e(cvW95)
        qui summ wald, meanonly
        local ytop = max(r(max), `c') * 1.05
        local cl "yline(`c', lcolor(maroon) lpattern(dash)) yscale(range(0 `ytop')) ylabel(#6)"
        local cv : di %6.3f `c'
        local p : di %5.3f e(pW)
        local cn " Dashed: bootstrap 5% critical value `=trim("`cv'")'; p = `p'."
    }
    local sw : di %7.3f e(supW)
    local tto `"title("Wald statistic for H{sub:0}: {&beta}{sub:-} = {&beta}{sub:+}", size(medium))"'
    if (`dash') local tto ""
    local wn "sup-Wald = `=trim("`sw'")' (ZZJ 2017, eq. 2.5); gaps: G not pos. definite.`cn'"
    if (`dash') local wn "sup-Wald = `=trim("`sw'")'.`cn' Gaps: G not positive definite."
    twoway (line wald gam, lcolor(navy) lwidth(medthick) cmissing(n)), `st' `cl' ///
        xline(`g', lcolor(red) lpattern(dot)) xtitle("{&gamma} (`e(kinkvar)')") ytitle("W({&gamma})") ///
        legend(off) `tto' note("`wn'", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end
