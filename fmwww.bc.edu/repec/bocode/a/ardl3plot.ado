*! ardl3plot 1.0.0  23dec2026
*! Graphs for ardl3 results
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, https://github.com/merwanroudane

program define ardl3plot
    version 14.0
    syntax [anything(name=types)] [, NAME(name) EXPort(string) WIDth(integer 2000) TItle(string) SEED(string) ///
        Level(cilevel) Reps(integer 5000) CASES(string) Horizon(integer 24) DRAws(integer 1000) ///
        VARiable(string) Obs(numlist integer min=2 >=20 sort) PREps(integer 500) NOEQuilibrium ///
        BOOTstrap(integer 0) BType(string) K(integer 1) CASE(integer 2)]
    local all bounds null cases equilibrium multipliers longrun screen power cusum fit cv
    if ("`types'" == "") local types bounds
    local dash 0
    if ("`types'" == "all") {
        local types bounds equilibrium multipliers cusum
        local dash 1
    }
    foreach t of local types {
        local ok : list t in all
        if (!`ok') {
            di as err "unknown plot type: `t'"
            di as err "types: `all', or all"
            exit 198
        }
    }
    local onlycv = ("`types'" == "cv")
    if (!`onlycv' & "`e(cmd)'" != "ardl3") {
        di as err "last ardl3 estimates not found"
        exit 301
    }
    local n : word count `types'
    if (`dash' & "`variable'" == "") local variable : word 1 of `e(indepvars)'
    if ("`seed'" != "") local sd seed(`seed')
    if ("`btype'" != "") local bt btype(`btype')
    if ("`obs'" != "") local ob obs(`obs')
    if ("`cases'" != "") local cs cases(`cases')
    foreach t of local types {
        local g a3_`t'
        if ("`name'" != "" & !`dash') {
            local g `name'
            if (`n' > 1) local g `name'_`t'
        }
        _a3p_`t', g(`g') title(`"`title'"') sopt(`sd') level(`level') reps(`reps') copt(`cs') horizon(`horizon') ///
            draws(`draws') v(`variable') oopt(`ob' `noequilibrium') preps(`preps') boot(`bootstrap') bopt(`bt') k(`k') case(`case')
        local made `made' `g'
        if ("`export'" != "" & !`dash') {
            local stub : subinstr local export ".png" ""
            if (`n' > 1) local stub "`stub'_`t'"
            graph display `g'
            qui graph export "`stub'.png", name(`g') width(`width') replace
            di as txt "saved: `stub'.png"
        }
    }
    if (`dash') {
        local g a3_all
        if ("`name'" != "") local g `name'
        graph combine `made', cols(2) name(`g', replace) graphregion(color(white)) xsize(12) ysize(8) iscale(.6)
        if ("`export'" != "") {
            local stub : subinstr local export ".png" ""
            qui graph export "`stub'.png", name(`g') width(`width') replace
            di as txt "saved: `stub'.png"
        }
    }
end

// options and look shared by every plot, set in the caller
program define _a3p_set
    syntax , g(name) [title(string) sopt(string) level(real 95) reps(integer 5000) copt(string) horizon(integer 24) ///
        draws(integer 1000) v(string) oopt(string) preps(integer 500) boot(integer 0) bopt(string) k(integer 1) case(integer 2)]
    foreach x in g sopt level reps copt horizon draws v oopt preps boot bopt k case {
        c_local `x' "``x''"
    }
    c_local title `"`title'"'
    c_local blue "0 114 189"
    c_local red "217 83 25"
    c_local ink "60 60 60"
    local t1 "204 227 242"
    local t3 "226 226 226"
    if (c(stata_version) >= 15) {
        local t1 "0 114 189%20"
        local t3 "60 60 60%16"
    }
    c_local tblue "`t1'"
    c_local tink "`t3'"
    c_local base "graphregion(color(white) margin(medsmall)) plotregion(color(white) lcolor(none)) bgcolor(white)"
    c_local yax "ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(small)) yscale(noline)"
    c_local xax "xlabel(, nogrid labsize(small)) xscale(lcolor(gs10))"
    c_local leg "position(6) region(lcolor(none) fcolor(none)) size(small) symxsize(8)"
    c_local tt "size(medium) color(black) position(11) span"
end

// ------------------------------- the three statistics on the scale of their bounds
program define _a3p_bounds
    _a3p_set `0'
    qui ardl3 bounds, reps(`reps') `sopt'
    tempname C
    matrix `C' = r(cv)
    local s1 = r(Fxy)
    local s2 = r(ty)
    local s3 = r(Fx)
    if (`"`title'"' == "") local title "Three bounds tests for `e(depvar)', case `e(case)'"
    preserve
    drop _all
    qui set obs 3
    qui gen y = 4 - _n
    qui gen s = .
    qui gen l = .
    qui gen str20 lab = ""
    forvalues i = 1/3 {
        qui replace s = `s`i'' / `C'[`i', 6] in `i'
        qui replace l = `C'[`i', 2] / `C'[`i', 6] in `i'
        qui replace lab = strtrim(string(`s`i'', "%9.2f")) in `i'
    }
    qui gen a = 0
    qui gen b = y - .22
    qui gen c = y + .22
    qui sum s, meanonly
    local hi = max(1.25, r(max) * 1.12)
    local lo = min(0, r(min) * 1.1)
    local bars ""
    forvalues i = 1/3 {
        local l0 = l[`i']
        local y0 = b[`i']
        local y1 = c[`i']
        local bars `bars' (scatteri `y0' `l0' `y1' `l0' `y1' 1 `y0' 1, recast(area) color("`tink'") lwidth(none) nodropbase)
    }
    twoway `bars' (rspike a s y, horizontal lcolor("`blue'") lwidth(medthick)) ///
        (scatter y s, msymbol(O) msize(large) mcolor("`blue'") mlabel(lab) mlabposition(12) mlabgap(2) mlabcolor("`ink'") mlabsize(small)), ///
        `base' xline(1, lcolor("`red'") lpattern(solid) lwidth(medthick)) xscale(range(`lo' `hi') lcolor(gs10)) xlabel(#6, nogrid labsize(small)) ///
        ylabel(3 `""Fxy" "all lagged levels""' 2 `""ty" "lagged `e(depvar)'""' 1 `""Fx" "lagged regressors""', angle(0) nogrid labsize(small) noticks) ///
        yscale(range(.5 3.6) noline) ytitle("") xtitle("Statistic / 5% upper bound", size(small)) title(`"`title'"', `tt') ///
        legend(order(5 "Statistic" 1 "Between the bounds") rows(1) `leg') ///
        note("A test rejects at 5% to the right of the red line.", size(small)) name(`g', replace)
    restore
end

// -------------------------------------------- simulated null distributions
program define _a3p_null
    _a3p_set `0'
    local bb ""
    if (`boot' > 0) local bb bootstrap(`boot') `bopt'
    qui ardl3 bounds, reps(`reps') `sopt' `bb' keep
    tempname N C D
    matrix `N' = r(null)
    matrix `C' = r(cv)
    if (`boot' > 0) matrix `D' = r(draws)
    local s1 = r(Fxy)
    local s2 = r(ty)
    local s3 = r(Fx)
    if (`"`title'"' == "") local title "Null distributions of the three tests, case `e(case)'"
    preserve
    drop _all
    qui svmat double `N', name(n)
    if (`boot' > 0) qui svmat double `D', name(d)
    local t1 "Fxy, all lagged levels"
    local t2 "ty, lagged `e(depvar)'"
    local t3 "Fx, lagged regressors"
    forvalues i = 1/3 {
        tempname p`i'
        local j = `i' + 3
        qui _pctile n`j', p(1 99)
        local lo = r(r1)
        local hi = r(r2)
        local xl = min(`lo', `s`i'')
        local xh = max(`hi', `s`i'')
        local w ""
        if (`boot' > 0) local w (kdensity d`i' if inrange(d`i', `lo', `hi'), lcolor("`ink'") lpattern(shortdash) lwidth(medium))
        local cv = `C'[`i', 6]
        local ss = strtrim(string(`s`i'', "%9.2f"))
        local cc = strtrim(string(`cv', "%9.2f"))
        twoway (kdensity n`i' if inrange(n`i', `lo', `hi'), lcolor("`blue'") lwidth(medthick)) ///
            (kdensity n`j' if inrange(n`j', `lo', `hi'), lcolor("`red'") lwidth(medthick) lpattern(longdash)) `w', ///
            `base' `yax' `xax' xscale(range(`xl' `xh')) xline(`cv', lcolor(gs10) lpattern(dash)) xline(`s`i'', lcolor("`ink'") lpattern(solid) lwidth(medthick)) ///
            title("`t`i''", `tt') subtitle("Observed `ss', 5% upper bound `cc'", size(small) color(gs5) position(11) span) ///
            ytitle("Density", size(small)) xtitle("") legend(off) name(`p`i'', replace) nodraw
        local gl `gl' `p`i''
    }
    local nb "Blue: x I(0). Orange, dashed: x I(1). Solid vertical line: observed. Dashed vertical line: 5% upper bound."
    if (`boot' > 0) local nb "`nb' Grey, dashed: bootstrap."
    graph combine `gl', rows(1) title(`"`title'"', `tt') note("`nb'", size(small)) graphregion(color(white)) ///
        xsize(12) ysize(4.4) name(`g', replace)
    capture graph drop `gl'
    restore
end

// ------------------------------------------------ the tests in several cases
program define _a3p_cases
    _a3p_set `0'
    qui ardl3 cases, reps(`reps') `sopt' `copt'
    tempname R
    matrix `R' = r(tests)
    local cl "`r(cases)'"
    local nc : word count `cl'
    if (`"`title'"' == "") local title "Bounds tests for `e(depvar)' by deterministic case"
    preserve
    drop _all
    qui set obs `=3 * `nc''
    qui gen y = .
    qui gen s = .
    qui gen f = .
    local bars ""
    local yl ""
    local r = 0
    local nm1 Fxy
    local nm2 ty
    local nm3 Fx
    forvalues c = 1/`nc' {
        local cw : word `c' of `cl'
        forvalues i = 1/3 {
            local ++r
            local y0 = -(4 * (`c' - 1) + `i')
            local u = `R'[`c', 4 * `i' - 1]
            local l0 = `R'[`c', 4 * `i' - 2] / `u'
            qui replace y = `y0' in `r'
            qui replace s = `R'[`c', 4 * `i' - 3] / `u' in `r'
            qui replace f = `i' in `r'
            local a = `y0' - .32
            local b = `y0' + .32
            local bars `bars' (scatteri `a' `l0' `b' `l0' `b' 1 `a' 1, recast(area) color("`tink'") lwidth(none) nodropbase)
            local yl `yl' `y0' "Case `cw', `nm`i''"
        }
    }
    qui gen z = 0
    qui sum s, meanonly
    local hi = max(1.25, r(max) * 1.05)
    local lo = min(0, r(min) * 1.1)
    twoway `bars' (rspike z s y, horizontal lcolor("`blue'") lwidth(medthick)) ///
        (scatter y s if s <= 1, msymbol(O) msize(medlarge) mcolor(white) mlcolor("`blue'") mlwidth(medthick)) ///
        (scatter y s if s > 1, msymbol(O) msize(medlarge) mcolor("`blue'")), ///
        `base' xline(1, lcolor("`red'") lpattern(solid) lwidth(medthick)) xscale(range(`lo' `hi') lcolor(gs10)) xlabel(#6, nogrid labsize(small)) ///
        ylabel(`yl', angle(0) nogrid labsize(small) noticks) yscale(noline) ytitle("") xtitle("Statistic / 5% upper bound", size(small)) ///
        title(`"`title'"', `tt') legend(order(`=3 * `nc' + 3' "Rejects at 5%" `=3 * `nc' + 2' "Does not reject" 1 "Between the bounds") rows(1) `leg') ///
        ysize(`=3 + .6 * `nc'') xsize(6.5) name(`g', replace)
    restore
end

// ------------------------------------------ actual series and long-run level
program define _a3p_equilibrium
    _a3p_set `0'
    if (`"`title'"' == "") local title "`e(depvar)' and its long-run level"
    qui tsset
    local tv "`r(timevar)'"
    preserve
    tempvar q d
    qui predict double `q', equilibrium
    qui predict double `d', ect
    qui keep if `q' < .
    tempname p1 p2
    twoway (line `e(depvar)' `tv', lcolor("`blue'") lwidth(medium)) (line `q' `tv', lcolor("`red'") lwidth(medthick)), ///
        `base' `yax' `xax' title(`"`title'"', `tt') ytitle("") xtitle("") legend(order(1 "Actual" 2 "Long-run level") rows(1) `leg') ///
        fysize(62) name(`p1', replace) nodraw
    twoway (area `d' `tv', fcolor("`tblue'") lcolor("`blue'") lwidth(thin)), `base' `yax' `xax' yline(0, lcolor(gs8) lpattern(solid) lwidth(thin)) ///
        title("Deviation from the long run", `tt') ytitle("") xtitle("") legend(off) fysize(38) name(`p2', replace) nodraw
    graph combine `p1' `p2', cols(1) xcommon graphregion(color(white)) name(`g', replace)
    capture graph drop `p1' `p2'
    restore
end

// ------------------------------------------------------------- multipliers
program define _a3p_multipliers
    _a3p_set `0'
    local x "`e(indepvars)'"
    if ("`v'" == "") local v `x'
    foreach w of local v {
        local ok : list posof "`w'" in x
        if (`ok' == 0) {
            di as err "`w' is not a regressor of the model: `x'"
            exit 198
        }
    }
    qui ardl3 multipliers, horizon(`horizon') draws(`draws') level(`level') `sopt' notable
    tempname M L U B
    matrix `M' = r(m)
    matrix `B' = e(b_lr)
    if (`draws' > 0) {
        matrix `L' = r(lower)
        matrix `U' = r(upper)
    }
    local nv : word count `v'
    preserve
    drop _all
    qui set obs `=`horizon' + 1'
    qui gen h = _n - 1
    foreach w of local v {
        local j : list posof "`w'" in x
        tempname p`j'
        capture drop m l u
        qui gen m = `M'[_n, `j']
        local lr = `B'[1, `j']
        local band ""
        local o 1
        local lb ""
        if (`draws' > 0) {
            qui gen l = `L'[_n, `j']
            qui gen u = `U'[_n, `j']
            local band (rarea l u h, color("`tblue'") lwidth(none))
            local o 2
            local lb `"1 "`level'% interval""'
        }
        local lrs = strtrim(string(`lr', "%9.3g"))
        local tw `"`title'"'
        if (`"`title'"' == "" | `nv' > 1) local tw "Response of `e(depvar)' to a lasting unit change in `w'"
        if (`nv' == 1) twoway `band' (line m h, lcolor("`blue'") lwidth(medthick)) (function y = `lr', range(0 `horizon') lcolor("`red'") lpattern(dash) lwidth(medium)), ///
            `base' `yax' `xax' yline(0, lcolor(gs10) lpattern(solid) lwidth(thin)) title(`"`tw'"', `tt') ytitle("") xtitle("Periods", size(small)) ///
            legend(order(`o' "Cumulative response" `=`o' + 1' "Long run, `lrs'" `lb') rows(1) `leg') name(`g', replace)
        else {
            twoway `band' (line m h, lcolor("`blue'") lwidth(medthick)) (function y = `lr', range(0 `horizon') lcolor("`red'") lpattern(dash) lwidth(medium)), ///
                `base' `yax' `xax' yline(0, lcolor(gs10) lpattern(solid) lwidth(thin)) title(`"Response to `w'"', `tt') ytitle("") xtitle("Periods", size(small)) ///
                legend(order(`o' "Cumulative response" `=`o' + 1' "Long run, `lrs'") rows(1) `leg') name(`p`j'', replace) nodraw
            local gl `gl' `p`j''
        }
    }
    if (`nv' > 1) {
        local nr = ceil(`nv' / 2)
        graph combine `gl', cols(2) graphregion(color(white)) xsize(11) ysize(`=4.5 * `nr'') iscale(`=cond(`nr' > 1, .6, .9)') ///
            title(`"`title'"', `tt') name(`g', replace)
        capture graph drop `gl'
    }
    restore
end

// ------------------------------------------------------- long-run coefficients
program define _a3p_longrun
    _a3p_set `0'
    if (`"`title'"' == "") local title "Long-run coefficients, `level'% intervals"
    tempname B V
    matrix `B' = e(b_lr)
    matrix `V' = e(V_lr)
    local x "`e(indepvars)'"
    local n : word count `x'
    local c = invttail(e(df_r), (1 - `level' / 100) / 2)
    preserve
    drop _all
    qui set obs `n'
    qui gen y = -_n
    qui gen b = `B'[1, _n]
    qui gen l = .
    qui gen u = .
    qui gen str12 lab = strtrim(string(b, "%9.3g"))
    local yl ""
    forvalues i = 1/`n' {
        qui replace l = b - `c' * sqrt(`V'[`i', `i']) in `i'
        qui replace u = b + `c' * sqrt(`V'[`i', `i']) in `i'
        local w : word `i' of `x'
        local yl `yl' -`i' "`w'"
    }
    twoway (rspike l u y, horizontal lcolor("`blue'") lwidth(medthick)) ///
        (scatter y b, msymbol(O) msize(large) mcolor("`blue'") mlabel(lab) mlabposition(12) mlabgap(2) mlabcolor("`ink'") mlabsize(small)), ///
        `base' xline(0, lcolor(gs8) lpattern(dash)) ylabel(`yl', angle(0) nogrid labsize(small) noticks) yscale(range(-`=`n' + .6' -.4) noline) ///
        `xax' ytitle("") xtitle("") title(`"`title'"', `tt') legend(off) ysize(`=2.6 + .5 * `n'') xsize(6.5) name(`g', replace)
    restore
end

// ------------------------------------------------------------ choice of the lags
program define _a3p_screen
    _a3p_set `0'
    if ("`e(select)'" == "") {
        di as err "the lags were fixed by lags(); there is no choice to draw"
        exit 301
    }
    if (`"`title'"' == "") local title "Lag choice: fit against failed tests"
    tempname I
    matrix `I' = e(ic)
    local K = e(K)
    local n = rowsof(`I')
    local cr = `K' + 2 + (strpos("`e(select)'", "bic") > 0)
    local cn = cond(`cr' == `K' + 2, "AIC", "BIC")
    local scr = (`I'[1, `K' + 4] < .)
    local lg = subinstr("`e(lags)'", " ", ",", .)
    preserve
    drop _all
    qui set obs `n'
    qui gen ic = `I'[_n, `cr']
    qui gen f = `I'[_n, `K' + 4]
    qui gen str20 lab = ""
    qui replace lab = "ARDL(`lg')" in 1
    if (`scr') {
        // spread models with the same number of failures sideways, in a fixed order
        qui bysort f (ic): gen o = _n
        qui by f: gen m = _N
        qui gen xx = f + cond(m > 1, .30 * (mod(o * 7, 11) - 5) / 5, 0)
        qui replace xx = f if lab != ""
        qui sum f, meanonly
        local fm = max(3, r(max))
        twoway (scatter ic xx if lab == "", msymbol(O) msize(medium) mcolor("`blue'") mlcolor(white) mlwidth(vthin)) ///
            (scatter ic xx if lab != "", msymbol(O) msize(large) mcolor("`red'") mlabel(lab) mlabposition(3) mlabgap(2) mlabcolor("`ink'") mlabsize(small)), ///
            `base' `yax' xlabel(0(1)`fm', nogrid labsize(small)) xscale(range(-.4 `=`fm' + .4') lcolor(gs10)) title(`"`title'"', `tt') ///
            ytitle("`cn'", size(small)) xtitle("Misspecification tests failed at `=100 * e(alpha)'%, out of 6", size(small)) ///
            legend(order(1 "Models" 2 "Chosen") rows(1) `leg') name(`g', replace)
    }
    else {
        qui gen rk = _n
        qui keep if rk <= 40
        twoway (scatter ic rk if lab == "", msymbol(O) msize(medium) mcolor("`blue'")) ///
            (scatter ic rk if lab != "", msymbol(O) msize(large) mcolor("`red'") mlabel(lab) mlabposition(3) mlabgap(2) mlabcolor("`ink'") mlabsize(small)), ///
            `base' `yax' `xax' title("Lag choice by `cn'", `tt') ytitle("`cn'", size(small)) xtitle("Rank of the model", size(small)) ///
            legend(order(1 "Models" 2 "Chosen") rows(1) `leg') name(`g', replace)
    }
    restore
end

// ------------------------------------------------------------------- power
program define _a3p_power
    _a3p_set `0'
    if (`"`title'"' == "") {
        local title "Power in data like the fitted model, case `e(case)'"
        if (strpos("`oopt'", "noeq")) local title "Rejections with no relation to x, y I(0), case `e(case)'"
    }
    qui ardl3 power, reps(`preps') cvreps(`=max(2000, `preps')') `oopt' `sopt'
    tempname R
    matrix `R' = r(rates)
    local nk "Fxy, ty and all three: upper bounds. Sample size on a log scale."
    preserve
    drop _all
    qui svmat double `R', names(col)
    qui levelsof T, local(tl)
    twoway (connected Fxy T, lcolor(gs9) mcolor(gs9) lpattern(shortdash) msymbol(T)) ///
        (connected ty T, lcolor("`ink'") mcolor("`ink'") lpattern(dash) msymbol(S)) ///
        (connected Fx_U T, lcolor("`red'") mcolor("`red'") lwidth(medthick) msymbol(D)) ///
        (connected three T, lcolor("`blue'") mcolor("`blue'") lwidth(thick) msymbol(O)), ///
        `base' ylabel(0(.2)1, format(%3.1f) angle(0) grid glcolor(gs15) glwidth(vthin) labsize(small)) yscale(noline range(0 1)) ///
        xscale(log lcolor(gs10)) xlabel(`tl', nogrid labsize(small)) yline(.05, lcolor(gs12) lpattern(dash)) title(`"`title'"', `tt') ///
        ytitle("Share of samples rejecting at 5%", size(small)) xtitle("Observations", size(small)) note("`nk'", size(small)) ///
        legend(order(4 "All three tests" 3 "Fx" 2 "ty" 1 "Fxy") rows(1) `leg') name(`g', replace)
    restore
end

// ------------------------------------------------------------------- CUSUM
program define _a3p_cusum
    _a3p_set `0'
    if (`"`title'"' == "") local title "Structural stability, OLS-based CUSUM"
    qui ardl3 diagnostics
    tempname C D
    matrix `C' = r(cusum)
    matrix `D' = r(tests)
    local pv = strtrim(string(`D'[6, 3], "%5.3f"))
    preserve
    drop _all
    qui svmat double `C', names(col)
    qui gen up = 1.358
    qui gen lo = -1.358
    twoway (rarea lo up obs, color("`tink'") lwidth(none)) (line cusum obs, lcolor("`blue'") lwidth(medthick)), ///
        `base' `yax' `xax' yline(0, lcolor(gs10) lpattern(solid) lwidth(thin)) title(`"`title'"', `tt') ytitle("") xtitle("Observation", size(small)) ///
        legend(order(2 "CUSUM, p = `pv'" 1 "5% band") rows(1) `leg') name(`g', replace)
    restore
end

// --------------------------------------------------------------------- fit
program define _a3p_fit
    _a3p_set `0'
    if (`"`title'"' == "") local title "Change in `e(depvar)', actual and fitted"
    qui tsset
    local tv "`r(timevar)'"
    preserve
    tempvar q r d
    qui predict double `q', xb
    qui predict double `r', residuals
    qui gen double `d' = D.`e(depvar)'
    qui keep if `q' < .
    tempname p1 p2
    twoway (line `d' `tv', lcolor("`blue'") lwidth(medium)) (line `q' `tv', lcolor("`red'") lwidth(medium)), ///
        `base' `yax' `xax' title(`"`title'"', `tt') ytitle("") xtitle("") legend(order(1 "Actual" 2 "Fitted") rows(1) `leg') ///
        fysize(62) name(`p1', replace) nodraw
    twoway (spike `r' `tv', lcolor("`ink'") lwidth(thin)), `base' `yax' `xax' yline(0, lcolor(gs8) lpattern(solid) lwidth(thin)) ///
        title("Residuals", `tt') ytitle("") xtitle("") legend(off) fysize(38) name(`p2', replace) nodraw
    graph combine `p1' `p2', cols(1) xcommon graphregion(color(white)) name(`g', replace)
    capture graph drop `p1' `p2'
    restore
end

// --------------------------------------------- published Fx values against T
program define _a3p_cv
    _a3p_set `0'
    if (`"`title'"' == "") local title "Fx test, 5% bounds of Stewart (2025), case `case', K = `k'"
    qui ardl3 cv, k(`k') obs(100) case(`case') published
    tempname P
    matrix `P' = r(published)
    preserve
    drop _all
    qui svmat double `P', names(col)
    twoway (rarea lower upper T, color("`tink'") lwidth(none)) (connected upper T, lcolor("`red'") mcolor("`red'") lwidth(medthick) msymbol(D)) ///
        (connected lower T, lcolor("`blue'") mcolor("`blue'") lwidth(medthick) msymbol(O)), ///
        `base' `yax' xscale(log lcolor(gs10)) xlabel(30 50 100 200 500 1000 10000, nogrid labsize(small)) title(`"`title'"', `tt') ///
        ytitle("Critical value", size(small)) xtitle("Observations, log scale", size(small)) ///
        legend(order(2 "Upper bound, x I(1)" 3 "Lower bound, x I(0)") rows(1) `leg') name(`g', replace)
    restore
end
