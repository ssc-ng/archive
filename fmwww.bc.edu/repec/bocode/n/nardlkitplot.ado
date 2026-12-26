*! nardlkitplot 1.0.0  23dec2026
*! Graphs for nardlkit results
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, https://github.com/merwanroudane

program define nardlkitplot
    version 14.0
    syntax [anything(name=types)] [, VARiable(name) Horizon(integer 24) BOOTstrap(integer 499) ///
        BType(string) SEED(string) Level(cilevel) IC(string) NAME(name) EXPort(string) WIDth(integer 2000) WINdow(integer 0) ///
        TItle(string) FORcing(name) LAGs(numlist integer min=2 max=2 >=0) HYBrid ARMax(integer 12)]
    if ("`e(cmd)'" != "nardlkit") {
        di as err "last nardlkit estimates not found"
        exit 301
    }
    local all partial drift multipliers longrun fit ect cusum bounds symmetry lags innov lp speed decompose robust rolling steps threshold adjustment regimes
    if ("`types'" == "") local types multipliers
    if ("`types'" == "all") {
        local types partial longrun multipliers decompose
        local dash 1
    }
    else local dash 0
    foreach t of local types {
        local ok : list t in all
        if (!`ok') {
            di as err "unknown plot type: `t'"
            di as err "types: `all', or all"
            exit 198
        }
    }
    local av "`e(asymvars)'"
    // one panel per decomposed variable
    if ("`variable'" == "all") {
        if (`dash') {
            di as err "variable(all) needs a plot type"
            exit 198
        }
        gettoken junk rest : 0, parse(",")
        if (`"`junk'"' == ",") local rest `", `rest'"'
        local rest = ustrregexra(`"`rest'"', "(?i)\b(var[a-z]*|name|exp[a-z]*)\([^)]*\)", "")
        local k : word count `av'
        foreach t of local types {
            // these plots describe the whole model: draw them once
            if (!inlist("`t'", "partial", "drift", "multipliers", "speed", "decompose") & ///
                !inlist("`t'", "robust", "rolling", "threshold", "regimes", "steps")) {
                local xo ""
                if ("`export'" != "") {
                    local n : word count `types'
                    local stub : subinstr local export ".png" ""
                    if (`n' > 1) local stub "`stub'_`t'"
                    local xo export("`stub'")
                }
                local g nk_`t'
                if ("`name'" != "") local g `name'
                nardlkitplot `t' `rest' name(`g') `xo'
                continue
            }
            local parts ""
            local i = 0
            foreach v of local av {
                local ++i
                nardlkitplot `t' `rest' variable(`v') name(_nkv`i')
                local parts `parts' _nkv`i'
            }
            local g nk_`t'
            if ("`name'" != "") local g `name'
            // plots that already hold two panels are stacked
            local two = inlist("`t'", "multipliers", "rolling", "robust", "steps")
            local nc = 1 + (`k' > 1 & !`two')
            local nr = ceil(`k' / `nc')
            graph combine `parts', cols(`nc') name(`g', replace) graphregion(color(white)) ///
                xsize(`=cond(`two', 9, 6 * `nc')') ysize(`=4 * `nr'') iscale(`=cond(`nr' > 1, .6, .9)')
            capture graph drop `parts'
            if ("`export'" != "") {
                local stub : subinstr local export ".png" ""
                local n : word count `types'
                if (`n' > 1) local stub "`stub'_`t'"
                qui graph export "`stub'.png", name(`g') width(`width') replace
                di as txt "saved: `stub'.png"
            }
        }
        exit
    }
    if ("`variable'" == "") local variable : word 1 of `av'
    local j : list posof "`variable'" in av
    if (`j' == 0) {
        di as err "variable() must be one of the decomposed variables: `av'"
        exit 198
    }
    if ("`ic'" == "") local ic aic
    if ("`btype'" != "") local bt btype(`btype')
    if ("`seed'" != "") local sd seed(`seed')
    if ("`forcing'" != "") local fo forcing(`forcing')
    if ("`lags'" != "") local la lags(`lags')
    foreach t of local types {
        local g nk_`t'
        if ("`name'" != "" & !`dash') {
            local n : word count `types'
            local g `name'
            if (`n' > 1) local g `name'_`t'
        }
        _nkp_`t', j(`j') v(`variable') g(`g') horizon(`horizon') boot(`bootstrap') level(`level') ///
            ic(`ic') opt(`bt' `sd') iopt(`sd' `fo' `la' `hybrid' armax(`armax')) lopt(`fo') wopt(`window') single(`dash') title(`"`title'"')
        local made `made' `g'
        if ("`export'" != "" & !`dash') {
            graph display `g'
            local stub : subinstr local export ".png" ""
            local n : word count `types'
            local file "`stub'"
            if (`n' > 1) local file "`stub'_`t'"
            qui graph export "`file'.png", name(`g') width(`width') replace
            di as txt "saved: `file'.png"
        }
    }
    if (`dash') {
        local g nk_all
        if ("`name'" != "") local g `name'
        graph combine `made', cols(2) name(`g', replace) graphregion(color(white)) ///
            xsize(12) ysize(8) iscale(.6)
        if ("`export'" != "") {
            local stub : subinstr local export ".png" ""
            qui graph export "`stub'.png", name(`g') width(`width') replace
            di as txt "saved: `stub'.png"
        }
    }
end

// common look
program define _nkp_look, sclass
    sreturn clear
    sreturn local pos "0 114 189"
    sreturn local neg "217 83 25"
    sreturn local dif "60 60 60"
    // transparency exists from Stata 15 on; solid tints before
    local t1 "204 227 242"
    local t2 "247 221 209"
    local t3 "226 226 226"
    if (c(stata_version) >= 15) {
        local t1 "0 114 189%20"
        local t2 "217 83 25%20"
        local t3 "60 60 60%16"
    }
    sreturn local tpos "`t1'"
    sreturn local tneg "`t2'"
    sreturn local tdif "`t3'"
    sreturn local base "graphregion(color(white) margin(medsmall)) plotregion(color(white) lcolor(none)) bgcolor(white)"
    sreturn local ax "ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(small)) xlabel(, nogrid labsize(small)) yscale(noline) xscale(lcolor(gs10))"
    sreturn local leg "position(6) region(lcolor(none) fcolor(none)) size(small) symxsize(8)"
end

program define _nkp_opts, sclass
    syntax , j(integer) v(name) g(name) horizon(integer) boot(integer) level(real) ic(string) ///
        [opt(string) iopt(string) lopt(string) wopt(string) single(integer 0) title(string)]
    foreach x in j v g horizon boot level ic opt iopt lopt wopt single {
        c_local `x' "``x''"
    }
    c_local title `"`title'"'
end

program define _nkp_partial
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Partial sums of `v'"
    preserve
    qui nardlkit partial, generate(_nk_)
    qui tsset
    local tv "`r(timevar)'"
    qui replace _nk_`v'_n = -_nk_`v'_n
    qui sum `v' if _nk_`v'_p < . , meanonly
    twoway (line _nk_`v'_p `tv', lcolor("`pos'") lwidth(medthick)) ///
        (line _nk_`v'_n `tv', lcolor("`neg'") lwidth(medthick)) if _nk_`v'_p < ., ///
        `base' `ax' title(`"`title'"', size(medium) color(black) position(11) span) ytitle("Cumulated change", size(small)) xtitle("") ///
        legend(order(1 "Increases" 2 "Decreases (sign reversed)") rows(1) `leg') name(`g', replace)
    restore
end

program define _nkp_drift
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "What identifies the asymmetry in `v'"
    preserve
    qui nardlkit partial, generate(_nk_)
    qui tsset
    local tv "`r(timevar)'"
    qui keep if _nk_`v'_p < .
    qui gen double _nk_A = _nk_`v'_p - _nk_`v'_n
    qui gen double _nk_S = _nk_`v'_p + _nk_`v'_n
    qui replace _nk_A = _nk_A - _nk_A[_N] * (_n - 1) / (_N - 1)
    twoway (line _nk_A `tv', lcolor("`pos'") lwidth(medthick)) (line _nk_S `tv', lcolor("`neg'") lwidth(medthin)), ///
        `base' `ax' yline(0, lcolor(gs10) lpattern(dash)) title(`"`title'"', size(medium) color(black) position(11) span) ytitle("") xtitle("") ///
        legend(order(1 "Cumulated |changes| net of trend" 2 "Level, `v' - initial value") rows(1) `leg') name(`g', replace)
    restore
end

program define _nkp_multipliers
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Cumulative dynamic multipliers, `v'"
    qui nardlkit multipliers, horizon(`horizon') bootstrap(`boot') level(`level') `opt' notable
    tempname M L U A
    matrix `M' = r(m)
    matrix `L' = r(lower)
    matrix `U' = r(upper)
    local a = colnumb(`M', "`v'_p")
    local b = colnumb(`M', "`v'_n")
    local d = colnumb(`M', "`v'_diff")
    matrix `A' = `M'[1..., `a'], -`M'[1..., `b'], `M'[1..., `d'], `L'[1..., `a'], `U'[1..., `a'], ///
        -`U'[1..., `b'], -`L'[1..., `b'], `L'[1..., `d'], `U'[1..., `d']
    _nkp_irf `A' `g' "Response of `e(depvar)'" "Unit increase" "Unit decrease" "Asymmetry" `level' `boot' `"`title'"' `single'
end

// shared picture: two responses, their combination and its interval
program define _nkp_irf
    args A g yt l1 l2 l3 level boot title single
    _nkp_look
    foreach s in pos neg dif tpos tneg tdif base ax leg {
        local `s' "`s(`s')'"
    }
    preserve
    drop _all
    matrix colnames `A' = c1 c2 c3 lo1 hi1 lo2 hi2 lo3 hi3
    qui svmat double `A', names(col)
    qui gen h = _n - 1
    local b1 ""
    local b3 ""
    local o1 `"1 "`l1'" 2 "`l2'""'
    local n3 ""
    if (`boot' > 0) {
        local b1 (rarea lo1 hi1 h, color("`tpos'") lwidth(none)) (rarea lo2 hi2 h, color("`tneg'") lwidth(none))
        local b3 (rarea lo3 hi3 h, color("`tdif'") lwidth(none))
        local o1 `"3 "`l1'" 4 "`l2'""'
        local n3 "Shaded: `level'% intervals"
    }
    if ("`single'" == "1") {
        twoway `b1' (line c1 h, lcolor("`pos'") lwidth(thick)) (line c2 h, lcolor("`neg'") lwidth(thick)) ///
            (line c3 h, lcolor("`dif'") lwidth(medthick) lpattern(dash)), `base' `ax' yline(0, lcolor(gs9) lwidth(thin)) ///
            title(`"`title'"', size(medium) color(black) position(11) span) ytitle(`"`yt'"', size(small)) ///
            xtitle("Horizon", size(small)) legend(order(`o1' `=2 + 2 * (`boot' > 0) + 1' "`l3'") rows(1) `leg') name(`g', replace)
        restore
        exit
    }
    tempname p1 p2
    twoway `b1' (line c1 h, lcolor("`pos'") lwidth(thick)) (line c2 h, lcolor("`neg'") lwidth(thick)), ///
        `base' `ax' yline(0, lcolor(gs9) lwidth(thin)) subtitle("Responses", size(medsmall) color(black) position(11)) ///
        ytitle(`"`yt'"', size(small)) xtitle("Horizon", size(small)) legend(order(`o1') rows(1) `leg') ///
        name(`p1', replace) nodraw
    twoway `b3' (line c3 h, lcolor("`dif'") lwidth(thick)), ///
        `base' `ax' yline(0, lcolor(gs9) lwidth(thin)) subtitle("`l3': difference in magnitude", size(medsmall) color(black) position(11)) ///
        ytitle("") xtitle("Horizon", size(small)) legend(off) name(`p2', replace) nodraw
    graph combine `p1' `p2', rows(1) title(`"`title'"', size(medium) color(black) position(11) span) ///
        note("`n3'", size(small)) graphregion(color(white)) xsize(10) ysize(5) iscale(1) name(`g', replace)
    capture graph drop `p1' `p2'
    restore
end

program define _nkp_innov
    _nkp_opts `0'
    if (strpos("`iopt'", "forcing(") == 0) local iopt `iopt' forcing(`v')
    _nkp_ivars, `iopt'
    if (`"`title'"' == "") local title "Responses to signed innovations of `fv'"
    qui nardlkit innov, horizon(`horizon') bootstrap(`boot') level(`level') `iopt' notable
    tempname M L U A
    matrix `M' = r(m)
    matrix `L' = r(lower)
    matrix `U' = r(upper)
    matrix `A' = `M'[1..., 1], -`M'[1..., 2], `M'[1..., 3], `L'[1..., 1], `U'[1..., 1], ///
        -`U'[1..., 2], -`L'[1..., 2], `L'[1..., 3], `U'[1..., 3]
    _nkp_irf `A' `g' "Response of `e(depvar)'" "Positive innovation" "Negative innovation" "Asymmetry" `level' `boot' `"`title'"' `single'
end

program define _nkp_ivars
    syntax [, FORcing(string) *]
    c_local fv "`forcing'"
end

program define _nkp_lp
    _nkp_opts `0'
    if (strpos("`lopt'", "forcing(") == 0) local lopt `lopt' forcing(`v')
    _nkp_ivars, `lopt'
    if (`"`title'"' == "") local title "Local projections, signed innovations of `fv'"
    qui nardlkit lp, horizon(`horizon') `lopt' notable
    tempname M S A
    matrix `M' = r(m)
    matrix `S' = r(se)
    local c = invnormal(1 - (1 - `level' / 100) / 2)
    matrix `A' = `M'[1..., 1], -`M'[1..., 2], `M'[1..., 3], ///
        `M'[1..., 1] - `c' * `S'[1..., 1], `M'[1..., 1] + `c' * `S'[1..., 1], ///
        -`M'[1..., 2] - `c' * `S'[1..., 2], -`M'[1..., 2] + `c' * `S'[1..., 2], ///
        `M'[1..., 3] - `c' * `S'[1..., 3], `M'[1..., 3] + `c' * `S'[1..., 3]
    _nkp_irf `A' `g' "Response of `e(depvar)'" "Positive innovation" "Negative innovation" "Asymmetry" `level' 1 `"`title'"' `single'
end

program define _nkp_longrun
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Long-run coefficients"
    tempname b V
    matrix `b' = e(b_lr)
    matrix `V' = e(V_lr)
    local nm : colfullnames `b'
    local k : word count `e(asymvars)' `e(linvars)' `e(asymvars)'
    local z = invnormal(1 - (1 - `level' / 100) / 2)
    local ka : word count `e(asymvars)'
    preserve
    drop _all
    qui set obs `k'
    qui gen b = .
    qui gen lo = .
    qui gen hi = .
    qui gen byte s = 3
    qui gen y = _N + 1 - _n
    forvalues i = 1/`k' {
        qui replace b  = `b'[1, `i'] in `i'
        qui replace lo = `b'[1, `i'] - `z' * sqrt(`V'[`i', `i']) in `i'
        qui replace hi = `b'[1, `i'] + `z' * sqrt(`V'[`i', `i']) in `i'
        if (`i' <= 2 * `ka') qui replace s = 1 + (`i' > `ka') in `i'
        local w : word `i' of `nm'
        local yy = `k' + 1 - `i'
        local lab `lab' `yy' "`w'"
    }
    twoway (rspike lo hi y if s == 1, horizontal lcolor("`pos'") lwidth(medthick)) ///
        (rspike lo hi y if s == 2, horizontal lcolor("`neg'") lwidth(medthick)) ///
        (rspike lo hi y if s == 3, horizontal lcolor("`dif'") lwidth(medthick)) ///
        (scatter y b if s == 1, mcolor("`pos'") msize(medlarge)) (scatter y b if s == 2, mcolor("`neg'") msize(medlarge)) ///
        (scatter y b if s == 3, mcolor("`dif'") msize(medlarge)), `base' xlabel(, nogrid labsize(small)) ///
        ylabel(`lab', angle(0) nogrid labsize(small)) yscale(range(0.5 `=`k' + .5')) xline(0, lcolor(gs10) lpattern(dash)) xscale(range(0)) xlabel(#6, nogrid labsize(small)) ///
        title(`"`title'"', size(medium) color(black) position(11) span) ytitle("") xtitle("Estimate and `level'% interval", size(small)) ///
        legend(off) name(`g', replace)
    restore
end

program define _nkp_fit
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Actual and fitted `e(depvar)'"
    tempvar f
    qui predict double `f', level
    qui tsset
    local tv "`r(timevar)'"
    twoway (line `e(depvar)' `tv', lcolor("`dif'") lwidth(medium)) ///
        (line `f' `tv', lcolor("`pos'") lwidth(medium) lpattern(dash)) if `f' < ., ///
        `base' `ax' title(`"`title'"', size(medium) color(black) position(11) span) ytitle("") xtitle("") ///
        legend(order(1 "Actual" 2 "Fitted, one step ahead") rows(1) `leg') name(`g', replace)
end

program define _nkp_ect
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Error-correction term"
    tempvar f
    qui predict double `f', ect
    qui tsset
    local tv "`r(timevar)'"
    twoway (line `f' `tv', lcolor("`pos'") lwidth(medium)) if `f' < ., `base' `ax' yline(0, lcolor(gs10)) ///
        title(`"`title'"', size(medium) color(black) position(11) span) ytitle("Deviation from the long run", size(small)) xtitle("") name(`g', replace)
end

program define _nkp_cusum
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "CUSUM, 5% lines"
    qui nardlkit diagnostics
    tempname C
    matrix `C' = r(cusum)
    preserve
    drop _all
    qui svmat double `C', names(col)
    qui gen up = 0.948 * sqrt(_N) * (1 + 2 * _n / _N)
    qui gen lo = -up
    twoway (line cusum obs, lcolor("`pos'") lwidth(medthick)) (line up obs, lcolor("`neg'") lpattern(dash)) ///
        (line lo obs, lcolor("`neg'") lpattern(dash)), `base' `ax' yline(0, lcolor(gs10)) ///
        title(`"`title'"', size(medium) color(black) position(11) span) ytitle("") xtitle("Observation", size(small)) legend(off) name(`g', replace)
    restore
end

program define _nkp_bounds
    _nkp_opts `0'
    if (`boot' < 50) local boot 499
    if (`"`title'"' == "") local title "Bootstrap null distributions, bounds tests"
    qui nardlkit bounds, reps(200) bootstrap(`boot') `opt'
    tempname D
    matrix `D' = r(draws)
    local s1 = r(F)
    local s2 = r(t)
    _nkp_dens `D' `g' "F t" "`s1' `s2'" "F, all lagged levels|t, lagged `e(depvar)'" `"`title'"'
end

program define _nkp_symmetry
    _nkp_opts `0'
    if (`boot' < 50) local boot 499
    if (`"`title'"' == "") local title "Bootstrap null distributions, symmetry tests"
    qui nardlkit symmetry, bootstrap(`boot') `opt'
    tempname D T
    matrix `D' = r(draws)
    matrix `T' = r(tests)
    if (`T'[1, 1] >= . | `T'[2, 1] >= .) {
        di as err "the fitted model imposes symmetry; there is nothing to test"
        exit 498
    }
    local s1 = `T'[1, 1]
    local s2 = `T'[2, 1]
    _nkp_dens `D' `g' "LR SR_sum" "`s1' `s2'" "Long run|Short run, sums" `"`title'"'
end

program define _nkp_dens
    args D g cols stats labs title
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    preserve
    drop _all
    qui svmat double `D', names(col)
    local i = 0
    tokenize "`labs'", parse("|")
    foreach c of local cols {
        local ++i
        local a = 2 * `i' - 1
        local s : word `i' of `stats'
        local ss : di %6.2f `s'
        local ss = strtrim("`ss'")
        qui sum `c'
        local lo = min(r(min), `s')
        local hi = max(r(max), `s')
        tempname p`i'
        twoway (histogram `c', density fcolor("`pos'") lcolor(white) lwidth(vthin)), ///
            `base' `ax' xscale(range(`lo' `hi')) xline(`s', lcolor("`neg'") lwidth(medthick)) ///
            title("``a''", size(medium) color(black) position(11) span) subtitle("Dashed: observed, `ss'", size(small) color(gs5) position(11)) ///
            ytitle("Density", size(small)) xtitle("") legend(off) name(`p`i'', replace) nodraw
        local gl `gl' `p`i''
    }
    graph combine `gl', rows(1) title(`"`title'"', size(medium) color(black) position(11) span) graphregion(color(white)) ///
        xsize(9) ysize(4) name(`g', replace)
    capture graph drop `gl'
    restore
end

program define _nkp_lags
    _nkp_opts `0'
    _nkp_look
    foreach s in base ax leg {
        local `s' "`s(`s')'"
    }
    qui nardlkit lags
    tempname I
    matrix `I' = r(ic)
    local cc AIC
    if ("`ic'" == "bic") local cc BIC
    if (`"`title'"' == "") local title "`cc' over the lag orders"
    preserve
    drop _all
    qui svmat double `I', names(col)
    // best qz for each (p, q)
    qui bysort p q (`cc'): keep if _n == 1
    qui sum `cc'
    local lo = r(min)
    local hi = r(max)
    qui gen int bin = 1 + floor(63 * (`cc' - `lo') / max(`hi' - `lo', 1e-12))
    qui sum p
    local P = r(max)
    qui sum q
    local Q = r(max)
    qui gen best = `cc' <= `lo' + 1e-6 * (1 + abs(`lo'))
    qui gen lab = string(`cc' - `lo', "%4.1f")
    local pl ""
    qui levelsof bin, local(bins)
    foreach b of local bins {
        mata: _nkp_parula(`b')
        local pl `pl' (rbar y0 y1 q if bin == `b', barwidth(.98) color("`rgb'") lwidth(none))
    }
    qui gen y0 = p - .49
    qui gen y1 = p + .49
    twoway `pl' (scatter p q if bin <= 40, msymbol(none) mlabel(lab) mlabposition(0) mlabcolor(white) mlabsize(small)) ///
        (scatter p q if bin > 40, msymbol(none) mlabel(lab) mlabposition(0) mlabcolor(black) mlabsize(small)) ///
        (rbar y0 y1 q if best, barwidth(.96) fcolor(none) lcolor("217 83 25") lwidth(vthick)), ///
        graphregion(color(white)) plotregion(color(white) margin(zero)) legend(off) ///
        ylabel(1(1)`P', angle(0) nogrid) xlabel(1(1)`Q', nogrid) ytitle("p") xtitle("q") ///
        title(`"`title'"', size(medium) color(black) position(11) span) note("Cells: distance from the minimum, which is outlined.", size(small)) name(`g', replace)
    restore
end

program define _nkp_speed
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Share of the long-run response reached, `v'"
    qui nardlkit multipliers, horizon(`horizon') notable
    tempname M b
    matrix `M' = r(m)
    matrix `b' = e(b_lr)
    local a = colnumb(`M', "`v'_p")
    local c = colnumb(`M', "`v'_n")
    local bp = `b'[1, colnumb(`b', "`v'_p")]
    local bn = `b'[1, colnumb(`b', "`v'_n")]
    preserve
    drop _all
    qui set obs `=`horizon' + 1'
    qui gen h = _n - 1
    qui gen double s1 = 100 * `M'[_n, `a'] / `bp'
    qui gen double s2 = 100 * `M'[_n, `c'] / `bn'
    twoway (line s1 h, lcolor("`pos'") lwidth(thick)) (line s2 h, lcolor("`neg'") lwidth(thick)), ///
        `base' `ax' yscale(range(0)) yline(50 90, lcolor(gs12) lpattern(shortdash)) yline(100, lcolor(gs9)) ///
        title(`"`title'"', size(medium) color(black) position(11) span) ytitle("Percent of long run", size(small)) ///
        xtitle("Horizon", size(small)) legend(order(1 "After a rise" 2 "After a fall") rows(1) `leg') name(`g', replace)
    restore
end

program define _nkp_decompose
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif tpos tneg base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Long-run contributions of `v' to `e(depvar)'"
    preserve
    qui nardlkit decompose, generate(_nk_)
    qui tsset
    local tv "`r(timevar)'"
    twoway (area _nk_`v'_p `tv', color("`tpos'") lwidth(none)) (area _nk_`v'_n `tv', color("`tneg'") lwidth(none)) ///
        (line _nk_`v'_p `tv', lcolor("`pos'") lwidth(medthick)) (line _nk_`v'_n `tv', lcolor("`neg'") lwidth(medthick)) ///
        (line _nk_`v'_net `tv', lcolor("`dif'") lwidth(thick)) if _nk_`v'_net < ., ///
        `base' `ax' yline(0, lcolor(gs9)) title(`"`title'"', size(medium) color(black) position(11) span) ///
        ytitle("Since the first observation", size(small)) xtitle("") ///
        legend(order(3 "Rises" 4 "Falls" 5 "Net") rows(1) `leg') name(`g', replace)
    restore
end

program define _nkp_rolling
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif tpos tneg base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Moving-window estimates, `v'"
    qui nardlkit rolling, window(`wopt') variable(`v')
    tempname R p1 p2
    matrix `R' = r(rolling)
    local w = r(window)
    local z = invnormal(1 - (1 - `level' / 100) / 2)
    qui tsset
    local tv "`r(timevar)'"
    local fmt : format `tv'
    local dl : char _dta[_TSdelta]
    if ("`dl'" == "") local dl 1
    local t0 = e(tmin)
    preserve
    drop _all
    qui svmat double `R', names(col)
    qui gen double tt = `t0' + (row - 1) * `dl'
    format tt `fmt'
    foreach s in p n {
        qui gen lo_`s' = b_`s' - `z' * se_`s'
        qui gen hi_`s' = b_`s' + `z' * se_`s'
    }
    twoway (rarea lo_p hi_p tt, color("`tpos'") lwidth(none)) (rarea lo_n hi_n tt, color("`tneg'") lwidth(none)) ///
        (line b_p tt, lcolor("`pos'") lwidth(thick)) (line b_n tt, lcolor("`neg'") lwidth(thick)), `base' `ax' ///
        subtitle("Long-run coefficients", size(medsmall) color(black) position(11)) ytitle("") xtitle("Window end", size(small)) ///
        legend(order(3 "Rises" 4 "Falls") rows(1) `leg') name(`p1', replace) nodraw
    twoway (line p_lr tt, lcolor("`dif'") lwidth(thick)), `base' `ax' yscale(range(0 1)) ylabel(0(.2)1, angle(0) grid glcolor(gs15) labsize(small)) ///
        yline(.05, lcolor("`neg'") lpattern(dash)) subtitle("p-value, long-run symmetry (dashed: 5%)", size(medsmall) color(black) position(11)) ///
        ytitle("") xtitle("Window end", size(small)) legend(off) name(`p2', replace) nodraw
    graph combine `p1' `p2', rows(1) title(`"`title'"', size(medium) color(black) position(11) span) ///
        note("Window: `w' observations. Shaded: `level'% intervals.", size(small)) graphregion(color(white)) ///
        xsize(10) ysize(5) iscale(1) name(`g', replace)
    capture graph drop `p1' `p2'
    restore
end

program define _nkp_robust
    _nkp_opts `0'
    if (`"`title'"' == "") local title "Long-run symmetry of `v' over the lag orders, HAC p-values"
    qui nardlkit robust, variable(`v')
    tempname R p3 p5
    matrix `R' = r(table)
    preserve
    drop _all
    qui svmat double `R', names(col)
    qui gen int bin = 1 + floor(63 * min(p_lr, 1))
    qui gen lab = string(p_lr, "%4.3f")
    qui gen y0 = p - .48
    qui gen y1 = p + .48
    qui sum p
    local P = r(max)
    qui sum q
    local Q = r(max)
    foreach c in 3 5 {
        local lb "Case 3, no trend"
        if (`c' == 5) local lb "Case 5, trend"
        local pl ""
        qui levelsof bin if case == `c', local(bins)
        foreach b of local bins {
            mata: _nkp_parula(`b')
            local pl `pl' (rbar y0 y1 q if bin == `b' & case == `c', barwidth(.96) color("`rgb'") lwidth(none))
        }
        twoway `pl' (scatter p q if bin <= 40 & case == `c', msymbol(none) mlabel(lab) mlabposition(0) mlabcolor(white) mlabsize(medsmall)) ///
            (scatter p q if bin > 40 & case == `c', msymbol(none) mlabel(lab) mlabposition(0) mlabcolor(black) mlabsize(medsmall)), ///
            graphregion(color(white)) plotregion(color(white) lcolor(none) margin(zero)) legend(off) yscale(noline) xscale(noline) ///
            ylabel(1(1)`P', angle(0) nogrid noticks) xlabel(1(1)`Q', nogrid noticks) ytitle("p") xtitle("q") ///
            subtitle("`lb'", size(medsmall) color(black) position(11)) name(`p`c'', replace) nodraw
    }
    graph combine `p3' `p5', rows(1) title(`"`title'"', size(medium) color(black) position(11) span) ///
        note("Dark cells: small p-values, symmetry rejected.", size(small)) graphregion(color(white)) ///
        xsize(10) ysize(5) iscale(1) name(`g', replace)
    capture graph drop `p3' `p5'
    restore
end

// likelihood ratio over the threshold grid
program define _nkp_threshold
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif tdif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Threshold between rises and falls of `v'"
    qui nardlkit threshold, variable(`v') level(`level')
    tempname P T
    matrix `P' = r(profile)
    matrix `T' = r(table)
    local cr = r(crit)
    local r = rownumb(`T', "`v'")
    local a = `T'[`r', 1]
    preserve
    drop _all
    qui svmat double `P', names(col)
    // the set holds only the points under the critical value; it can have holes
    qui gen double top = LR if LR <= `cr'
    qui gen double crit = `cr' if LR <= `cr'
    local x0 ""
    qui sum threshold, meanonly
    if (r(min) <= 0 & r(max) >= 0) local x0 xline(0, lcolor(gs9) lpattern(dash))
    twoway (rarea top crit threshold, color("`tdif'") lwidth(none) cmissing(n)) ///
        (line LR threshold, lcolor("`pos'") lwidth(medthick)) ///
        (scatteri 0 `a', msymbol(O) msize(large) mcolor("`neg'")), ///
        `base' `ax' yline(`cr', lcolor("`neg'") lpattern(shortdash)) `x0' ///
        title(`"`title'"', size(medium) color(black) position(11) span) ytitle("Likelihood ratio", size(small)) ///
        xtitle("Threshold for the change in `v' (dashed: zero)", size(small)) ///
        legend(order(2 "LR" 3 "Estimate" 1 "`level'% confidence set") rows(1) `leg') name(`g', replace)
    restore
end

// change of y against last period's deviation, slopes above and below
program define _nkp_adjustment
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Error correction above and below the long run"
    qui nardlkit adjustment
    tempname D A
    matrix `D' = r(data)
    matrix `A' = r(adjustment)
    local a1 : di %5.3f `A'[1, 1]
    local a2 : di %5.3f `A'[2, 1]
    local a1 = strtrim("`a1'")
    local a2 = strtrim("`a2'")
    local y "`e(depvar)'"
    local pt ""
    if (c(stata_version) >= 15) local pt "%45"
    preserve
    drop _all
    qui svmat double `D', names(col)
    sort deviation
    twoway (scatter partial deviation if above, msymbol(O) msize(small) mcolor("`pos'`pt'") mlwidth(none)) ///
        (scatter partial deviation if !above, msymbol(O) msize(small) mcolor("`neg'`pt'") mlwidth(none)) ///
        (line fit deviation if above, lcolor("`pos'") lwidth(thick)) ///
        (line fit deviation if !above, lcolor("`neg'") lwidth(thick)), ///
        `base' `ax' yline(0, lcolor(gs9) lpattern(dash)) xline(0, lcolor(gs9) lpattern(dash)) ///
        title(`"`title'"', size(medium) color(black) position(11) span) ///
        ytitle("Change in `y', other terms removed", size(small)) xtitle("Deviation from the long run, last period", size(small)) ///
        legend(order(3 "Above: `a1'" 4 "Below: `a2'") rows(1) `leg') name(`g', replace)
    restore
end

// distribution of the changes, split at the threshold
program define _nkp_regimes
    _nkp_opts `0'
    _nkp_look
    foreach s in pos neg dif base ax leg {
        local `s' "`s(`s')'"
    }
    if (`"`title'"' == "") local title "Rises and falls of `v'"
    qui nardlkit regimes
    tempname T
    matrix `T' = r(regimes)
    local r = rownumb(`T', "`v'")
    local th = `T'[`r', 1]
    local n1 = `T'[`r', 2]
    local n2 = `T'[`r', 3]
    preserve
    qui tsset
    qui keep if `r(timevar)' >= e(tmin) & `r(timevar)' <= e(tmax)
    qui gen double _nkd = D.`v'
    qui keep if _nkd < .
    qui sum _nkd
    local w = (r(max) - r(min)) / min(40, max(10, ceil(2 * sqrt(r(N)))))
    // bins start at the threshold, so no bar mixes the two sides
    qui gen double _nkb = `th' + `w' * (floor((_nkd - `th') / `w') + .5)
    qui replace _nkb = `th' - .5 * `w' if _nkd == `th'
    qui gen byte _nku = _nkd > `th'
    qui collapse (count) _nkd, by(_nkb _nku)
    local bw = .92 * `w'
    twoway (bar _nkd _nkb if _nku, barwidth(`bw') color("`pos'") lwidth(none)) ///
        (bar _nkd _nkb if !_nku, barwidth(`bw') color("`neg'") lwidth(none)), ///
        `base' `ax' xline(`th', lcolor("`dif'") lpattern(dash)) ///
        title(`"`title'"', size(medium) color(black) position(11) span) ytitle("Observations", size(small)) ///
        xtitle("Change in `v'", size(small)) ///
        legend(order(1 "Above the threshold: `n1'" 2 "Below: `n2'") rows(1) `leg') name(`g', replace)
    restore
end

program define _nkp_steps
    // Figures 1 and 2 of Cho, Greenwood-Nimmo and Shin (2026) next to each other
    syntax , v(name) g(name) horizon(integer) boot(integer) level(real) [title(string) *]
    local 0 `", `options'"'
    syntax [, opt(string) *]
    if (`"`title'"' == "") local title "Cumulative dynamic multipliers, `v'"
    foreach s in 1 2 {
        local me : word `s' of onestep twostep
        local ti : word `s' of "One step" "Two steps"
        qui nardlkit multipliers, horizon(`horizon') bootstrap(`boot') level(`level') `opt' method(`me') notable
        tempname M L U A p`s'
        matrix `M' = r(m)
        matrix `L' = r(lower)
        matrix `U' = r(upper)
        local a = colnumb(`M', "`v'_p")
        local b = colnumb(`M', "`v'_n")
        local d = colnumb(`M', "`v'_diff")
        matrix `A' = `M'[1..., `a'], -`M'[1..., `b'], `M'[1..., `d'], `L'[1..., `a'], `U'[1..., `a'], ///
            -`U'[1..., `b'], -`L'[1..., `b'], `L'[1..., `d'], `U'[1..., `d']
        _nkp_irf `A' `p`s'' "Response of `e(depvar)'" "Unit increase" "Unit decrease" "Asymmetry" `level' `boot' "`ti'" 1
    }
    local nt ""
    if (`boot' > 0) local nt "Shaded: `level'% bootstrap intervals"
    graph combine `p1' `p2', rows(1) ycommon title(`"`title'"', size(medium) color(black) position(11) span) ///
        note("`nt'", size(small)) graphregion(color(white)) xsize(10) ysize(5) iscale(1) name(`g', replace)
    capture graph drop `p1' `p2'
end

mata:
void _nkp_parula(real scalar i)
{
    real matrix P
    real rowvector c
    P = (0.2422, 0.1504, 0.6603 \ 0.2504, 0.1650, 0.7076 \ 0.2578, 0.1818, 0.7511 \ 0.2647, 0.1978, 0.7952 \
         0.2706, 0.2147, 0.8364 \ 0.2751, 0.2342, 0.8710 \ 0.2783, 0.2559, 0.8991 \ 0.2803, 0.2782, 0.9221 \
         0.2813, 0.3006, 0.9414 \ 0.2810, 0.3228, 0.9579 \ 0.2795, 0.3447, 0.9717 \ 0.2760, 0.3667, 0.9829 \
         0.2699, 0.3892, 0.9906 \ 0.2602, 0.4123, 0.9952 \ 0.2440, 0.4358, 0.9988 \ 0.2206, 0.4603, 0.9973 \
         0.1963, 0.4847, 0.9892 \ 0.1834, 0.5074, 0.9798 \ 0.1786, 0.5289, 0.9682 \ 0.1764, 0.5499, 0.9520 \
         0.1687, 0.5703, 0.9359 \ 0.1540, 0.5902, 0.9218 \ 0.1460, 0.6091, 0.9079 \ 0.1380, 0.6276, 0.8973 \
         0.1248, 0.6459, 0.8883 \ 0.1113, 0.6635, 0.8763 \ 0.0952, 0.6798, 0.8598 \ 0.0689, 0.6948, 0.8394 \
         0.0297, 0.7082, 0.8163 \ 0.0036, 0.7203, 0.7917 \ 0.0067, 0.7312, 0.7660 \ 0.0433, 0.7411, 0.7394 \
         0.0964, 0.7500, 0.7120 \ 0.1408, 0.7584, 0.6842 \ 0.1717, 0.7670, 0.6554 \ 0.1938, 0.7758, 0.6251 \
         0.2161, 0.7843, 0.5923 \ 0.2470, 0.7918, 0.5567 \ 0.2906, 0.7973, 0.5188 \ 0.3406, 0.8008, 0.4789 \
         0.3909, 0.8029, 0.4354 \ 0.4456, 0.8024, 0.3909 \ 0.5044, 0.7993, 0.3480 \ 0.5616, 0.7942, 0.3045 \
         0.6174, 0.7876, 0.2612 \ 0.6720, 0.7793, 0.2227 \ 0.7242, 0.7698, 0.1910 \ 0.7738, 0.7598, 0.1646 \
         0.8203, 0.7498, 0.1535 \ 0.8634, 0.7406, 0.1596 \ 0.9035, 0.7330, 0.1774 \ 0.9393, 0.7288, 0.2100 \
         0.9728, 0.7298, 0.2394 \ 0.9956, 0.7434, 0.2371 \ 0.9970, 0.7659, 0.2199 \ 0.9952, 0.7893, 0.2028 \
         0.9892, 0.8129, 0.1885 \ 0.9786, 0.8360, 0.1766 \ 0.9676, 0.8587, 0.1643 \ 0.9610, 0.8806, 0.1537 \
         0.9597, 0.9023, 0.1423 \ 0.9628, 0.9234, 0.1330 \ 0.9691, 0.9438, 0.1241 \ 0.9769, 0.9839, 0.0805)
    c = round(255 * P[min((max((i, 1)), 64)), .])
    st_local("rgb", invtokens(strofreal(c)))
}
end
