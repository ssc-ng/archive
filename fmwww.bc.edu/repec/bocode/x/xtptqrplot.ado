*! xtptqrplot 1.0.0  04dec2026
*! Publication-quality graphs after xtptqr, xtptqrtest and xtptqrhp
*!  after xtptqr:
*!   fit        data with the fitted kinked quantile lines and the kink intervals
*!   kinks      kink locations t_k(tau) across quantiles with intervals
*!   slopes     regime slopes across quantiles (or by regime for one quantile)
*!   coef       covariate coefficients across quantiles (or dot-whisker)
*!   ic         SIC(k) against the number of kinks, minimum marked
*!   profile    check loss against each kink with the others held fixed
*!   restarts   objective of every BRISQ restart with the eps band
*!   boot       bootstrap distribution of each kink (after vce(bootstrap))
*!   residuals  residuals against the kink variable by regime
*!   all        dashboard of the graphs that apply
*!  after xtptqrtest:  test (process or profile, and bootstrap distribution)
*!  after xtptqrhp:    groups, crit, units, all
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptqrplot
    version 15.0
    syntax [anything] [, Quantile(real -1) Level(cilevel) EXPort(string) ///
        WIDth(integer 3000) NAME(string) noDRAW PARTial]
    local anything = lower(trim("`anything'"))
    * ------------------------------------------------ after xtptqrtest (r())
    if ("`anything'" == "test") {
        if ("`r(cmd)'" != "xtptqrtest") {
            di as err "plot type test needs the results of {bf:xtptqrtest} in r()"
            exit 301
        }
        local nm = cond("`name'" != "", "`name'", "xtptqr_test")
        _xtptqrplot_test, name(`nm')
        if ("`draw'" == "" | "`export'" != "") graph display `nm'
        if ("`export'" != "") _xtptqrplot_export `nm' "`export'" `width'
        exit
    }
    * ------------------------------------------------ after xtptqrhp
    if ("`e(cmd)'" == "xtptqrhp") {
        if ("`anything'" == "") local anything "all"
        local valid "groups crit units all"
        foreach t of local anything {
            local ok : list t in valid
            if (!`ok') {
                di as err "after xtptqrhp the plot types are: `valid'"
                exit 198
            }
        }
        local dash = ("`anything'" == "all")
        local types = cond(`dash', "groups crit units", "`anything'")
        local gl ""
        foreach t of local types {
            local nm "xtptqr_hp_`t'"
            if ("`name'" != "" & !`dash') local nm "`name'"
            _xtptqrplot_hp`t', name(`nm') dash(`dash')
            local gl "`gl' `nm'"
            if (!`dash') {
                if ("`draw'" == "" | "`export'" != "") graph display `nm'
                if ("`export'" != "") _xtptqrplot_export `nm' "`export'" `width'
            }
        }
        if (`dash') {
            local dn = cond("`name'" != "", "`name'", "xtptqr_hp_dashboard")
            graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(2) ///
                title("Multi-kink QR with latent groups: `e(depvar)' on `e(threshold)', {&tau} = `e(tau)'", size(medsmall)) ///
                xsize(12) ysize(8) iscale(*0.8) nodraw
            graph display `dn'
            if ("`export'" != "") _xtptqrplot_export `dn' "`export'" `width'
        }
        exit
    }
    * ------------------------------------------------ after xtptqr
    if ("`e(cmd)'" != "xtptqr") {
        di as err "last estimates not found; run {bf:xtptqr}, {bf:xtptqrtest} or {bf:xtptqrhp} first"
        exit 301
    }
    local nq = e(n_q)
    local qs "`e(quantiles)'"
    local j 1
    if (`quantile' != -1) {
        local j 0
        local i 0
        foreach q of local qs {
            local ++i
            if (abs(`q' - `quantile') < 1e-8) local j `i'
        }
        if (`j' == 0) {
            di as err "quantile `quantile' was not estimated; quantiles are: `qs'"
            exit 198
        }
    }
    tempname st
    matrix `st' = e(stats)
    local Kj = `st'[`j', 2]
    local Kmx = e(Kmax)
    if ("`anything'" == "") local anything "fit"
    local valid "fit kinks slopes coef ic profile restarts boot residuals all"
    foreach t of local anything {
        local ok : list t in valid
        if (!`ok') {
            di as err "unknown plot type `t'; available after xtptqr: `valid'"
            exit 198
        }
    }
    local dash = ("`anything'" == "all")
    local types "`anything'"
    if (`dash') {
        local types "fit"
        if (`Kmx' > 0) local types "`types' `=cond(`nq' > 1, "kinks slopes", "slopes")'"
        if ("`e(kspec)'" == "auto") local types "`types' ic"
        if (`Kj' > 0) local types "`types' profile"
        local nzc : word count `e(indepvars)'
        if (`nq' > 1 & `nzc' > 0) local types "`types' coef"
        local types "`types' residuals"
    }
    foreach t of local types {
        if (inlist("`t'", "kinks", "slopes") & `Kmx' == 0) {
            di as err "plot type `t' needs at least one kink; no quantile has a kink"
            exit 198
        }
        if ("`t'" == "profile" & `Kj' == 0) {
            di as err "plot type profile needs a kink at tau = `: word `j' of `qs''"
            exit 198
        }
        if ("`t'" == "boot" & "`e(vce)'" != "bootstrap") {
            di as err "plot type boot needs xtptqr ..., vce(bootstrap)"
            exit 198
        }
        if ("`t'" == "boot" & `Kj' == 0) {
            di as err "plot type boot needs a kink at tau = `: word `j' of `qs''"
            exit 198
        }
        if ("`t'" == "restarts") {
            capture confirm matrix e(restarts_`: word `j' of `e(eqnames)'')
            if (_rc | `Kj' == 0) {
                di as err "plot type restarts needs algorithm(brisq) and a kink at tau = `: word `j' of `qs''"
                exit 198
            }
        }
        if ("`t'" == "coef") {
            local nzc : word count `e(indepvars)'
            if (`nzc' == 0 & `nq' == 1) {
                di as err "plot type coef needs covariates or several quantiles"
                exit 198
            }
        }
    }
    local gl ""
    foreach t of local types {
        local nm "xtptqr_`t'"
        if ("`name'" != "" & !`dash') local nm "`name'"
        _xtptqrplot_`t', j(`j') level(`level') name(`nm') dash(`dash') `partial'
        local gl "`gl' `nm'"
        if (!`dash') {
            if ("`draw'" == "" | "`export'" != "") graph display `nm'
            if ("`export'" != "") _xtptqrplot_export `nm' "`export'" `width'
        }
    }
    if (`dash') {
        local dn = cond("`name'" != "", "`name'", "xtptqr_dashboard")
        local nt : word count `gl'
        local nc = cond(`nt' <= 4, 2, 3)
        graph combine `gl', name(`dn', replace) graphregion(color(white)) cols(`nc') ///
            title("Multi-kink quantile regression: `e(depvar)' on `e(threshold)'", size(medsmall)) ///
            xsize(12) ysize(8) iscale(*0.75) nodraw
        graph display `dn'
        if ("`export'" != "") _xtptqrplot_export `dn' "`export'" `width'
    }
end

* ------------------------------------------------------------------ helpers
program define _xtptqrplot_export
    args gname file width
    local ext = lower(substr("`file'", strrpos("`file'", ".") + 1, .))
    if inlist("`ext'", "png", "tif") graph export "`file'", replace name(`gname') width(`width')
    else graph export "`file'", replace name(`gname')
end

program define _xtptqr_gstyle, rclass
    return local s "graphregion(color(white) margin(small)) plotregion(lcolor(gs12) margin(small)) ylabel(, angle(0) nogrid labsize(small)) xlabel(, labsize(small) nogrid)"
end

* Parula colour map (MATLAB R2014b), n colours interpolated from 8 stops
program define _xtptqr_parula, rclass
    args n
    local R "0.2422 0.2810 0.1786 0.0689 0.2161 0.6720 0.9970 0.9769"
    local G "0.1504 0.3228 0.5289 0.6948 0.7843 0.7793 0.7659 0.9839"
    local B "0.6603 0.9579 0.9682 0.8394 0.5923 0.2227 0.2199 0.0805"
    local cols ""
    * stop before the light-yellow end so that lines stay visible on white
    forvalues i = 1/`n' {
        local x = 1 + 5.6 * (`i' - 1) / max(`n' - 1, 1)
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

* kink part beta0 x + sum beta_k (x - t_k)+ of equation eq, as an expression in v
program define _xtptqr_kexpr, rclass
    args eq K v
    local x "`e(threshold)'"
    local xn = subinstr("`x'", ".", "_", .)
    local ex "(`=_b[`eq':`xn']')*`v'"
    forvalues k = 1/`K' {
        local ex "`ex' + (`=_b[`eq':dslope`k']')*max(`v' - (`=_b[`eq':kink`k']'), 0)"
    }
    return local ex "`ex'"
end

* ------------------------------------------------------------------ fit
program define _xtptqrplot_fit
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local nq = e(n_q)
    local x "`e(threshold)'"
    local y "`e(depvar)'"
    tempname st
    matrix `st' = e(stats)
    _xtptqr_parula `nq'
    local cols `"`r(colors)'"'
    tempvar touse xb rest
    qui gen byte `touse' = e(sample)
    qui summarize `x' if `touse', meanonly
    local xmin = r(min)
    local xmax = r(max)
    * level of each line: mean over the sample of (fitted - kink part)
    forvalues q = 1/`nq' {
        local eq : word `q' of `e(eqnames)'
        local tau : word `q' of `e(quantiles)'
        local K = `st'[`q', 2]
        _xtptqr_kexpr `eq' `K' `x'
        local kx`q' "`r(ex)'"
        capture drop `xb'
        capture drop `rest'
        qui xtptqr_p `xb' if `touse', xb equation(`eq')
        qui gen double `rest' = `xb' - (`kx`q'') if `touse'
        qui summarize `rest' if `touse', meanonly
        local lev`q' = r(mean)
        if ("`partial'" != "" & `q' == `j') {
            tempvar yp
            qui gen double `yp' = `y' - `rest' + `lev`q'' if `touse'
        }
    }
    preserve
    qui keep if `touse'
    local ysrc "`y'"
    if ("`partial'" != "") local ysrc "`yp'"
    qui keep `ysrc' `x'
    qui rename `ysrc' __y
    qui rename `x' __x
    local n0 = _N
    local ng 300
    qui set obs `=`n0' + `ng''
    qui gen double __g = `xmin' + (`xmax' - `xmin')*(_n - `n0' - 1)/(`ng' - 1) if _n > `n0'
    local plots ""
    local leg ""
    local kp ""
    forvalues q = 1/`nq' {
        local eq : word `q' of `e(eqnames)'
        local tau : word `q' of `e(quantiles)'
        local K = `st'[`q', 2]
        local c : word `q' of `cols'
        _xtptqr_kexpr `eq' `K' __g
        qui gen double __f`q' = `lev`q'' + `r(ex)' if _n > `n0'
        local plots `"`plots' (line __f`q' __g, sort lcolor("`c'") lwidth(medthick))"'
        local leg `"`leg' `=`q'+1' "{&tau} = `tau'""'
        if (`K' > 0) {
            tempname kc
            matrix `kc' = e(kci_`eq')
            forvalues k = 1/`K' {
                local t = _b[`eq':kink`k']
                _xtptqr_kexpr `eq' `K' (`t')
                local yk = `lev`q'' + `r(ex)'
                local lo = `kc'[`k', 1]
                local hi = `kc'[`k', 2]
                local kp `"`kp' (pci `yk' `lo' `yk' `hi', lcolor("`c'") lwidth(medthick))"'
                local kp `"`kp' (scatteri `yk' `t', msymbol(D) msize(small) mcolor("`c'"))"'
            }
        }
    }
    local ttl = cond("`partial'" != "", "Partial residuals and fitted quantiles", "Data and fitted quantile lines")
    local ytl = cond("`partial'" != "", "`y' (adjusted)", "`y'")
    local mopt = cond(`n0' > 3000, "msize(vtiny)", "msize(tiny)")
    twoway (scatter __y __x, mcolor(gs11%45) msymbol(o) `mopt') `plots' `kp', ///
        `gs' legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6)) ///
        xtitle("`x'", size(small)) ytitle("`ytl'", size(small)) ///
        title("`ttl'", size(medsmall)) ///
        note("Diamonds: kinks t{sub:k}; bars: `e(level)'% intervals (`e(ci)'). Lines at the sample mean of the other terms.", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

* ------------------------------------------------------------------ kinks
program define _xtptqrplot_kinks
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local nq = e(n_q)
    local Kmx = e(Kmax)
    tempname st R
    matrix `st' = e(stats)
    matrix `R' = J(`nq'*`Kmx', 5, .)
    local r 0
    forvalues q = 1/`nq' {
        local eq : word `q' of `e(eqnames)'
        local tau : word `q' of `e(quantiles)'
        local K = `st'[`q', 2]
        if (`K' == 0) continue
        tempname kc
        matrix `kc' = e(kci_`eq')
        forvalues k = 1/`K' {
            local ++r
            matrix `R'[`r', 1] = `tau'
            matrix `R'[`r', 2] = `k'
            matrix `R'[`r', 3] = _b[`eq':kink`k']
            matrix `R'[`r', 4] = `kc'[`k', 1]
            matrix `R'[`r', 5] = `kc'[`k', 2]
        }
    }
    _xtptqr_parula `Kmx'
    local cols `"`r(colors)'"'
    preserve
    qui clear
    qui svmat double `R', names(c)
    qui drop if missing(c1)
    local plots ""
    local leg ""
    local off = cond(`nq' > 1, 0.004, 0.02)
    forvalues k = 1/`Kmx' {
        local c : word `k' of `cols'
        qui gen double __tx`k' = c1 + (`k' - (`Kmx' + 1)/2)*`off' if c2 == `k'
        local plots `"`plots' (rcap c4 c5 __tx`k' if c2 == `k', lcolor("`c'"))"'
        local ls = cond(`nq' > 1, "connect(l)", "")
        local plots `"`plots' (scatter c3 __tx`k' if c2 == `k', `ls' msymbol(O) mcolor("`c'") lcolor("`c'"))"'
        local leg `"`leg' `=2*`k'' "t{sub:`k'}""'
    }
    twoway `plots', `gs' legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6)) ///
        xtitle("Quantile {&tau}", size(small)) ytitle("Kink location in `e(threshold)'", size(small)) ///
        title("Kink locations across quantiles", size(medsmall)) ///
        note("Bars: `e(level)'% intervals (`e(ci)').", size(vsmall)) name(`name', replace) nodraw
    restore
end

* ------------------------------------------------------------------ slopes
program define _xtptqrplot_slopes
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local nq = e(n_q)
    local Kmx = e(Kmax)
    local z = invnormal(1 - (1 - `level'/100)/2)
    tempname st R sl
    matrix `st' = e(stats)
    matrix `R' = J(`nq'*(`Kmx' + 1), 5, .)
    local r 0
    forvalues q = 1/`nq' {
        local eq : word `q' of `e(eqnames)'
        local tau : word `q' of `e(quantiles)'
        local K = `st'[`q', 2]
        matrix `sl' = e(slopes_`eq')
        forvalues k = 0/`K' {
            local ++r
            matrix `R'[`r', 1] = `tau'
            matrix `R'[`r', 2] = `k'
            matrix `R'[`r', 3] = `sl'[`k'+1, 1]
            matrix `R'[`r', 4] = `sl'[`k'+1, 1] - `z'*`sl'[`k'+1, 2]
            matrix `R'[`r', 5] = `sl'[`k'+1, 1] + `z'*`sl'[`k'+1, 2]
        }
    }
    _xtptqr_parula `=`Kmx' + 1'
    local cols `"`r(colors)'"'
    preserve
    qui clear
    qui svmat double `R', names(c)
    qui drop if missing(c1)
    local plots ""
    local leg ""
    if (`nq' > 1) {
        forvalues k = 0/`Kmx' {
            local c : word `=`k'+1' of `cols'
            local plots `"`plots' (rarea c4 c5 c1 if c2 == `k', sort color("`c'%20") lwidth(none))"'
            local plots `"`plots' (connected c3 c1 if c2 == `k', sort msymbol(O) msize(small) mcolor("`c'") lcolor("`c'"))"'
            if (`k' == 0) local lab "x < t{sub:1}"
            else local lab "x {&ge} t{sub:`k'}"
            local leg `"`leg' `=2*`k'+2' "`lab'""'
        }
        local xt "Quantile {&tau}"
        local xl ""
    }
    else {
        forvalues k = 0/`Kmx' {
            local c : word `=`k'+1' of `cols'
            local plots `"`plots' (rcap c4 c5 c2 if c2 == `k', lcolor("`c'")) (scatter c3 c2 if c2 == `k', msymbol(O) mcolor("`c'"))"'
        }
        local xt "Regime"
        local xl "xlabel(0(1)`Kmx', valuelabel labsize(small))"
        local labs ""
        forvalues k = 0/`Kmx' {
            if (`k' == 0) local labs `"`labs' 0 "x < t1""'
            else if (`k' == `Kmx') local labs `"`labs' `k' "x {&ge} t`k'""'
            else local labs `"`labs' `k' "t`k' {&le} x < t`=`k'+1'""'
        }
        local xl `"xlabel(`labs', labsize(small)) xscale(range(-0.5 `=`Kmx'+0.5'))"'
        local leg "off"
    }
    if (`nq' > 1) local legopt `"legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6))"'
    else local legopt "legend(off)"
    _xtptqr_yr0 c4 c5
    local yr "`r(opt)'"
    twoway `plots', `gs' `legopt' `xl' `yr' yline(0, lcolor(gs10) lpattern(dash)) ///
        xtitle("`xt'", size(small)) ytitle("dQ{sub:{&tau}}(y|x)/d`e(threshold)'", size(small)) ///
        title("Regime slopes", size(medsmall)) ///
        note("`level'% Wald intervals; regime k is x {&ge} t{sub:k}.", size(vsmall)) name(`name', replace) nodraw
    restore
end

* ------------------------------------------------------------------ coef
program define _xtptqrplot_coef
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local nq = e(n_q)
    local z = invnormal(1 - (1 - `level'/100)/2)
    local zl "`e(indepvars)'"
    local nz : word count `zl'
    local x "`e(threshold)'"
    local xn = subinstr("`x'", ".", "_", .)
    if (`nq' > 1 & `nz' > 0) {
        local gl ""
        local i 0
        foreach v of local zl {
            local ++i
            local vn = subinstr("`v'", ".", "_", .)
            tempname R
            matrix `R' = J(`nq', 4, .)
            forvalues q = 1/`nq' {
                local eq : word `q' of `e(eqnames)'
                matrix `R'[`q', 1] = real(word("`e(quantiles)'", `q'))
                matrix `R'[`q', 2] = _b[`eq':`vn']
                matrix `R'[`q', 3] = _b[`eq':`vn'] - `z'*_se[`eq':`vn']
                matrix `R'[`q', 4] = _b[`eq':`vn'] + `z'*_se[`eq':`vn']
            }
            preserve
            qui clear
            qui svmat double `R', names(c)
            local gn "__xtptqr_c`i'"
            _xtptqr_yr0 c3 c4
            local yr "`r(opt)'"
            twoway (rarea c3 c4 c1, sort color("15 94 156%22") lwidth(none)) ///
                (connected c2 c1, sort msymbol(O) msize(small) mcolor("15 94 156") lcolor("15 94 156")), ///
                `gs' legend(off) `yr' yline(0, lcolor(gs10) lpattern(dash)) ///
                xtitle("Quantile {&tau}", size(small)) ytitle("{&gamma}(`v')", size(small)) ///
                title("`v'", size(small)) name(`gn', replace) nodraw
            restore
            local gl "`gl' `gn'"
        }
        if (`nz' == 1) {
            graph combine `gl', graphregion(color(white)) title("Covariate effects across quantiles", size(medsmall)) ///
                note("Shaded: `level'% Wald intervals.", size(vsmall)) name(`name', replace) nodraw
        }
        else {
            graph combine `gl', graphregion(color(white)) cols(`=min(`nz', 3)') ///
                title("Covariate effects across quantiles", size(medsmall)) ///
                note("Shaded: `level'% Wald intervals.", size(vsmall)) name(`name', replace) nodraw
        }
        foreach g of local gl {
            capture graph drop `g'
        }
        exit
    }
    * one quantile: dot-whisker of every slope parameter except the kinks
    local eq : word `j' of `e(eqnames)'
    local tau : word `j' of `e(quantiles)'
    tempname b st
    matrix `b' = e(b)
    matrix `st' = e(stats)
    local K = `st'[`j', 2]
    local cn : colnames `b'
    local ce : coleq `b'
    local p = colsof(`b')
    tempname R
    matrix `R' = J(`p', 4, .)
    local r 0
    local labs ""
    forvalues c = 1/`p' {
        local nm : word `c' of `cn'
        local ee : word `c' of `ce'
        if ("`ee'" != "`eq'" | substr("`nm'", 1, 4) == "kink" | "`nm'" == "_cons") continue
        local ++r
        local lab "`nm'"
        if (substr("`nm'", 1, 6) == "dslope") local lab "(x-t`=substr("`nm'", 7, .)')+"
        matrix `R'[`r', 1] = `r'
        matrix `R'[`r', 2] = _b[`eq':`nm']
        matrix `R'[`r', 3] = _b[`eq':`nm'] - `z'*_se[`eq':`nm']
        matrix `R'[`r', 4] = _b[`eq':`nm'] + `z'*_se[`eq':`nm']
        local labs `"`labs' `r' "`lab'""'
    }
    preserve
    qui clear
    qui svmat double `R', names(c)
    qui drop if missing(c1)
    _xtptqr_yr0 c3 c4
    local xr = subinstr(subinstr("`r(opt)'", "yscale", "xscale", 1), "ylabel", "xlabel", 1)
    twoway (rcap c3 c4 c1, horizontal lcolor("15 94 156")) (scatter c1 c2, msymbol(O) mcolor("15 94 156")), ///
        `gs' legend(off) `xr' xline(0, lcolor(gs10) lpattern(dash)) ///
        ylabel(`labs', angle(0) labsize(small) nogrid) yscale(reverse range(0.5 `=`r'+0.5')) ///
        ytitle("") xtitle("Coefficient", size(small)) ///
        title("Coefficients at {&tau} = `tau'", size(medsmall)) ///
        note("`level'% Wald intervals.", size(vsmall)) name(`name', replace) nodraw
    restore
end

* ------------------------------------------------------------------ ic
program define _xtptqrplot_ic
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local nq = e(n_q)
    _xtptqr_parula `nq'
    local cols `"`r(colors)'"'
    tempname st R
    matrix `st' = e(stats)
    local nr 0
    forvalues q = 1/`nq' {
        local eq : word `q' of `e(eqnames)'
        local nr = `nr' + rowsof(e(ic_`eq'))
    }
    matrix `R' = J(`nr', 4, .)
    local r 0
    forvalues q = 1/`nq' {
        local eq : word `q' of `e(eqnames)'
        tempname m
        matrix `m' = e(ic_`eq')
        forvalues i = 1/`=rowsof(`m')' {
            local ++r
            matrix `R'[`r', 1] = `q'
            matrix `R'[`r', 2] = `m'[`i', 1]
            matrix `R'[`r', 3] = `m'[`i', 3]
            matrix `R'[`r', 4] = (`m'[`i', 1] == `st'[`q', 2])
        }
    }
    preserve
    qui clear
    qui svmat double `R', names(c)
    local plots ""
    local leg ""
    forvalues q = 1/`nq' {
        local c : word `q' of `cols'
        local tau : word `q' of `e(quantiles)'
        local plots `"`plots' (connected c3 c2 if c1 == `q', sort msymbol(o) mcolor("`c'") lcolor("`c'"))"'
        local plots `"`plots' (scatter c3 c2 if c1 == `q' & c4 == 1, msymbol(Oh) msize(large) mcolor("`c'") mlwidth(medthick))"'
        local leg `"`leg' `=2*`q'-1' "{&tau} = `tau'""'
    }
    qui summarize c2, meanonly
    local kmx = r(max)
    twoway `plots', `gs' legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6)) ///
        xlabel(0(1)`kmx', labsize(small)) xtitle("Number of kinks k", size(small)) ///
        ytitle("SIC(k)", size(small)) title("Selection of the number of kinks", size(medsmall)) ///
        note("Circled: selected k. C{sub:n} = `e(cnrule)'.", size(vsmall)) name(`name', replace) nodraw
    restore
end

* ------------------------------------------------------------------ profile
program define _xtptqrplot_profile
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local eq : word `j' of `e(eqnames)'
    local tau : word `j' of `e(quantiles)'
    tempname st P kc
    matrix `st' = e(stats)
    local K = `st'[`j', 2]
    matrix `P' = e(profile_`eq')
    matrix `kc' = e(kci_`eq')
    _xtptqr_parula `K'
    local cols `"`r(colors)'"'
    preserve
    qui clear
    qui svmat double `P', names(c)
    local gl ""
    forvalues k = 1/`K' {
        local c : word `k' of `cols'
        local t = _b[`eq':kink`k']
        local lo = `kc'[`k', 1]
        local hi = `kc'[`k', 2]
        qui summarize c3 if c1 == `k', meanonly
        local ymin = r(min)
        local ymax = r(max)
        local gn "__xtptqr_p`k'"
        twoway (line c3 c2 if c1 == `k', sort lcolor("`c'") lwidth(medthick)) ///
            (scatteri `ymin' `lo' `ymax' `lo', recast(line) lcolor(cranberry) lpattern(dash)) ///
            (scatteri `ymin' `hi' `ymax' `hi', recast(line) lcolor(cranberry) lpattern(dash)) ///
            (scatteri `ymin' `t' `ymax' `t', recast(line) lcolor(cranberry) lpattern(solid)), ///
            `gs' legend(off) ///
            xtitle("t{sub:`k'}", size(small)) ytitle("S{sub:n}/n", size(small)) ///
            title("Kink `k': t{sub:`k'} = `=strtrim(strofreal(`t', "%9.4g"))'", size(small)) name(`gn', replace) nodraw
        local gl "`gl' `gn'"
    }
    restore
    if (`K' == 1) {
        graph combine `gl', graphregion(color(white)) ///
            title("Profiled check loss, {&tau} = `tau'", size(medsmall)) ///
            note("Others held at their estimates. Solid: estimate; dashed: `e(level)'% interval (`e(ci)').", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    else {
        graph combine `gl', graphregion(color(white)) cols(`=min(`K', 3)') ///
            title("Profiled check loss, {&tau} = `tau'", size(medsmall)) ///
            note("Others held at their estimates. Solid: estimate; dashed: `e(level)'% interval (`e(ci)').", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    foreach g of local gl {
        capture graph drop `g'
    }
end

* ------------------------------------------------------------------ restarts
program define _xtptqrplot_restarts
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local eq : word `j' of `e(eqnames)'
    local tau : word `j' of `e(quantiles)'
    tempname R
    matrix `R' = e(restarts_`eq')
    local K = colsof(`R') - 1
    preserve
    qui clear
    qui svmat double `R', names(c)
    qui gen long __b = _n - 1
    qui summarize c`=`K'+1', meanonly
    local smin = r(min)
    local band = `smin'*(1 + e(eps))
    qui gen byte __ok = (abs(c`=`K'+1' - `smin')/`smin' <= e(eps))
    qui summarize __b, meanonly
    local b0 = r(min)
    local b1 = r(max)
    twoway (scatter c`=`K'+1' __b if !__ok, msymbol(Oh) mcolor(gs8)) ///
        (scatter c`=`K'+1' __b if __ok, msymbol(O) mcolor("15 94 156")) ///
        (scatteri `smin' `b0' `smin' `b1', recast(line) lcolor(cranberry) lpattern(solid)) ///
        (scatteri `band' `b0' `band' `b1', recast(line) lcolor(cranberry) lpattern(dash)), ///
        `gs' ///
        legend(order(2 "within {&epsilon} of the minimum" 1 "other restarts") rows(1) size(small) region(lcolor(white)) pos(6)) ///
        xtitle("Restart b (0 = initial fit)", size(small)) ytitle("S{sub:n}", size(small)) ///
        title("BRISQ restarts, {&tau} = `tau'", size(medsmall)) ///
        note("Solid line: minimum; dashed: minimum x (1 + {&epsilon}), {&epsilon} = `e(eps)'.", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

* ------------------------------------------------------------------ boot
program define _xtptqrplot_boot
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local eq : word `j' of `e(eqnames)'
    local tau : word `j' of `e(quantiles)'
    tempname st B kc
    matrix `st' = e(stats)
    local K = `st'[`j', 2]
    matrix `B' = e(boot_`eq')
    matrix `kc' = e(kci_`eq')
    local q = colsof(`B')
    preserve
    qui clear
    qui svmat double `B', names(c)
    local gl ""
    forvalues k = 1/`K' {
        local col = `q' - `K' + `k'
        local t = _b[`eq':kink`k']
        local lo = `kc'[`k', 1]
        local hi = `kc'[`k', 2]
        local gn "__xtptqr_b`k'"
        tempvar hh hx kd kx
        qui twoway__histogram_gen c`col', density generate(`hh' `hx')
        qui kdensity c`col', generate(`kx' `kd') nograph
        qui summarize `hh', meanonly
        local ymx = r(max)
        qui summarize `kd', meanonly
        local ymx = max(`ymx', r(max))*1.05
        twoway (histogram c`col', color("15 94 156%45") lcolor(white) density) ///
            (kdensity c`col', lcolor("15 94 156") lwidth(medthick)) ///
            (scatteri 0 `lo' `ymx' `lo', recast(line) lcolor(cranberry) lpattern(dash)) ///
            (scatteri 0 `hi' `ymx' `hi', recast(line) lcolor(cranberry) lpattern(dash)) ///
            (scatteri 0 `t' `ymx' `t', recast(line) lcolor(cranberry) lpattern(solid)), ///
            `gs' legend(off) ///
            xtitle("t{sub:`k'}", size(small)) ytitle("Density", size(small)) ///
            title("Kink `k'", size(small)) name(`gn', replace) nodraw
        local gl "`gl' `gn'"
    }
    restore
    local cl = cond("`e(ci)'" == "boot", "percentile", "`e(ci)'")
    if (`K' == 1) {
        graph combine `gl', graphregion(color(white)) title("Bootstrap distribution of the kinks, {&tau} = `tau'", size(medsmall)) ///
            note("`e(reps)' `=cond(e(panel), "cluster ", "")'bootstrap draws. Solid: estimate; dashed: `e(level)'% interval (`cl').", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    else {
        graph combine `gl', graphregion(color(white)) cols(`=min(`K', 3)') ///
            title("Bootstrap distribution of the kinks, {&tau} = `tau'", size(medsmall)) ///
            note("`e(reps)' `=cond(e(panel), "cluster ", "")'bootstrap draws. Solid: estimate; dashed: `e(level)'% interval (`cl').", size(vsmall)) ///
            name(`name', replace) nodraw
    }
    foreach g of local gl {
        capture graph drop `g'
    }
end

* ------------------------------------------------------------------ residuals
program define _xtptqrplot_residuals
    syntax, j(integer) level(cilevel) name(string) dash(integer) [partial]
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    local eq : word `j' of `e(eqnames)'
    local tau : word `j' of `e(quantiles)'
    local x "`e(threshold)'"
    tempname st
    matrix `st' = e(stats)
    local K = `st'[`j', 2]
    tempvar touse res reg
    qui gen byte `touse' = e(sample)
    qui xtptqr_p `res' if `touse', residuals equation(`eq')
    qui xtptqr_p `reg' if `touse', regime equation(`eq')
    qui count if `res' < 0 & `touse'
    local pneg = r(N)
    qui count if `touse'
    local pneg = `pneg'/r(N)
    _xtptqr_parula `=`K' + 1'
    local cols `"`r(colors)'"'
    local plots ""
    local leg ""
    forvalues k = 1/`=`K'+1' {
        local c : word `k' of `cols'
        local plots `"`plots' (scatter `res' `x' if `touse' & `reg' == `k', msymbol(o) msize(tiny) mcolor("`c'%55"))"'
        local leg `"`leg' `k' "regime `=`k'-1'""'
    }
    local xl ""
    forvalues k = 1/`K' {
        local xl "`xl' `=_b[`eq':kink`k']'"
    }
    local xlo = cond(`K' > 0, "xline(`xl', lcolor(cranberry) lpattern(dash))", "")
    if (`K' > 0) local legopt `"legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6))"'
    else local legopt "legend(off)"
    twoway `plots', `gs' `legopt' yline(0, lcolor(black)) `xlo' ///
        xtitle("`x'", size(small)) ytitle("Residual", size(small)) ///
        title("Residuals, {&tau} = `tau'", size(medsmall)) ///
        note("Share of negative residuals: `: di %5.3f `pneg'' (target `tau'). Dashed: kinks.", size(vsmall)) ///
        name(`name', replace) nodraw
end

* ------------------------------------------------------------------ test (r())
program define _xtptqrplot_test
    syntax, name(string)
    local type "`r(test)'"
    local T = r(stat)
    local p = r(p)
    local cv = r(cv95)
    local x "`r(threshold)'"
    local qs "`r(quantiles)'"
    local nq : word count `qs'
    tempname B M
    matrix `B' = r(boot)
    if ("`type'" == "kink" | "`type'" == "cusum") matrix `M' = r(process)
    if ("`type'" == "supwald") matrix `M' = r(wald)
    if ("`type'" == "common") {
        matrix `M' = r(profile)
        local gh = r(gamma)
    }
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    _xtptqr_parula `nq'
    local cols `"`r(colors)'"'
    preserve
    qui clear
    * left panel: the statistic process
    if ("`type'" == "kink" | "`type'" == "cusum") {
        qui svmat double `M', names(c)
        local plots ""
        local leg ""
        forvalues q = 1/`nq' {
            local c : word `q' of `cols'
            local tau : word `q' of `qs'
            local plots `"`plots' (line c`=`q'+1' c1, sort lcolor("`c'") lwidth(medthick))"'
            local leg `"`leg' `q' "{&tau} = `tau'""'
        }
        qui summarize c2, meanonly
        local ymax = r(max)
        forvalues q = 2/`nq' {
            qui summarize c`=`q'+1', meanonly
            local ymax = max(`ymax', r(max))
        }
        local ymax = max(`ymax', `cv')*1.05
        local yt = cond("`type'" == "kink", "|R{sub:n}(t)|", "||R{sub:n}(u)||")
        local tt = cond("`type'" == "kink", "Score process for a kink", "CUSUM process for a threshold")
        local xt = cond("`type'" == "kink", "Candidate kink t in `x'", "Candidate threshold u in `x'")
        twoway `plots', `gs' yline(`cv', lcolor(cranberry) lpattern(dash)) yscale(range(0 `ymax')) ylabel(#6) ///
            legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6)) ///
            xtitle("`xt'", size(small)) ytitle("`yt'", size(small)) title("`tt'", size(medsmall)) ///
            note("Dashed: 5% bootstrap critical value of the `=cond(`nq' > 1, "joint ", "")'statistic.", size(vsmall)) ///
            name(__xtptqr_t1, replace) nodraw
    }
    else if ("`type'" == "supwald") {
        qui svmat double `M', names(c)
        local plots ""
        local leg ""
        local i 0
        foreach tau of local qs {
            local ++i
            local c : word `i' of `cols'
            local plots `"`plots' (connected c3 c2 if abs(c1 - `tau') < 1e-8, sort msymbol(o) msize(small) mcolor("`c'") lcolor("`c'"))"'
            local leg `"`leg' `i' "{&tau} = `tau'""'
        }
        qui summarize c3, meanonly
        local ymax = max(r(max), `cv')*1.05
        twoway `plots', `gs' yline(`cv', lcolor(cranberry) lpattern(dash)) yscale(range(0 `ymax')) ylabel(#6) ///
            legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6)) ///
            xtitle("Candidate threshold {&gamma} in `x'", size(small)) ytitle("Wald({&tau}, {&gamma})", size(small)) ///
            title("Wald statistics over ({&tau}, {&gamma})", size(medsmall)) ///
            note("Dashed: 5% simulated critical value of the sup-Wald statistic.", size(vsmall)) ///
            name(__xtptqr_t1, replace) nodraw
    }
    else {
        qui svmat double `M', names(c)
        local plots ""
        local leg ""
        forvalues q = 1/`nq' {
            local c : word `q' of `cols'
            local tau : word `q' of `qs'
            qui summarize c`=`q'+1', meanonly
            qui replace c`=`q'+1' = c`=`q'+1' - r(min)
            local plots `"`plots' (line c`=`q'+1' c1, sort lcolor("`c'") lwidth(medthick))"'
            local leg `"`leg' `q' "{&tau} = `tau'""'
        }
        local cs = `nq' + 2
        qui summarize c`cs', meanonly
        qui replace c`cs' = c`cs' - r(min)
        local plots `"`plots' (line c`cs' c1, sort lcolor(black) lpattern(dash) lwidth(medthick))"'
        local leg `"`leg' `=`nq'+1' "sum""'
        twoway `plots', `gs' xline(`gh', lcolor(cranberry)) ///
            legend(order(`leg') rows(1) size(small) region(lcolor(white)) pos(6)) ///
            xtitle("Common kink {&gamma} in `x'", size(small)) ytitle("M{sub:n}({&gamma}) - min", size(small)) ///
            title("Check loss profiles by quantile", size(medsmall)) ///
            note("Vertical line: common estimate {&gamma}-hat = `=strtrim(strofreal(`gh', "%9.4g"))'.", size(vsmall)) ///
            name(__xtptqr_t1, replace) nodraw
    }
    * right panel: bootstrap distribution of the (joint) statistic
    qui clear
    qui svmat double `B', names(b)
    local bc = colsof(`B')
    local sl = cond("`type'" == "supwald", "sup-Wald", cond("`type'" == "common", "LR{sub:n}", "T{sub:n}"))
    qui summarize b`bc', meanonly
    local xmx = max(r(max), `T')*1.05
    local xmn = min(r(min), 0)
    * heights of the histogram and the density, so that the reference lines
    * are drawn as plots (repeated xline() options share one line pattern)
    tempvar hh hx kd kx
    qui twoway__histogram_gen b`bc', density generate(`hh' `hx')
    qui kdensity b`bc', generate(`kx' `kd') nograph
    qui summarize `hh', meanonly
    local ymx = r(max)
    qui summarize `kd', meanonly
    local ymx = max(`ymx', r(max))*1.05
    local Ts = strtrim(strofreal(`T', "%10.4g"))
    local ps = strtrim(strofreal(`p', "%6.4f"))
    twoway (histogram b`bc', color("15 94 156%45") lcolor(white) density) ///
        (kdensity b`bc', lcolor("15 94 156") lwidth(medthick)) ///
        (scatteri 0 `cv' `ymx' `cv', recast(line) lcolor(gs6) lpattern(dash)) ///
        (scatteri 0 `T' `ymx' `T', recast(line) lcolor(cranberry) lwidth(medthick) lpattern(solid)), ///
        `gs' legend(off) ///
        xscale(range(`xmn' `xmx')) xtitle("`sl'", size(small)) ytitle("Density", size(small)) ///
        title("Bootstrap distribution", size(medsmall)) ///
        note("Solid: observed `sl' = `Ts'; p = `ps'. Dashed: 5% critical value.", size(vsmall)) ///
        name(__xtptqr_t2, replace) nodraw
    restore
    local ttl "Kink test in quantile regression"
    if ("`type'" == "cusum") local ttl "CUSUM test for a threshold (Zhang, Wang and Zhu 2014)"
    if ("`type'" == "supwald") local ttl "Sup-Wald test for a threshold (Galvao et al. 2014)"
    if ("`type'" == "common") local ttl "Common kink across quantiles (Zhang, Xie and Xiao 2025)"
    graph combine __xtptqr_t1 __xtptqr_t2, graphregion(color(white)) cols(2) xsize(11) ysize(4.5) ///
        title("`ttl'", size(medsmall)) iscale(*0.9) name(`name', replace) nodraw
    capture graph drop __xtptqr_t1
    capture graph drop __xtptqr_t2
end

* ------------------------------------------------------------------ hp: groups
program define _xtptqrplot_hpgroups
    syntax, name(string) dash(integer)
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    tempname TI AI
    matrix `TI' = e(kink_items)
    matrix `AI' = e(slope_items)
    local Nt = e(N_t)
    local Na = e(N_alpha)
    local ng = max(`Nt', `Na', 1)
    _xtptqr_parula `ng'
    local cols `"`r(colors)'"'
    local gl ""
    if (`Nt' > 0) {
        preserve
        qui clear
        qui svmat double `TI', names(c)
        qui sort c3
        qui gen long __r = _n
        local plots ""
        forvalues g = 1/`Nt' {
            local c : word `g' of `cols'
            local plots `"`plots' (scatter c3 __r if c4 == `g', msymbol(Oh) mcolor("`c'")) (line c5 __r if c4 == `g', lcolor("`c'") lwidth(thick))"'
        }
        twoway `plots', `gs' legend(order(1 "preliminary t{sub:ik}" 2 "group estimate") rows(1) size(small) region(lcolor(white)) pos(6)) ///
            xtitle("Unit kinks, ordered by preliminary estimate", size(small)) ytitle("Kink location", size(small)) ///
            title("Kink groups (`Nt')", size(small)) name(__xtptqr_h1, replace) nodraw
        restore
        local gl "__xtptqr_h1"
    }
    preserve
    qui clear
    qui svmat double `AI', names(c)
    qui sort c3
    qui gen long __r = _n
    local plots ""
    forvalues g = 1/`Na' {
        local c : word `g' of `cols'
        local plots `"`plots' (scatter c3 __r if c4 == `g', msymbol(Oh) mcolor("`c'")) (line c5 __r if c4 == `g', lcolor("`c'") lwidth(thick))"'
    }
    _xtptqr_yr0 c3 c5
    local yr "`r(opt)'"
    twoway `plots', `gs' legend(order(1 "preliminary {&alpha}{sub:ik}" 2 "group estimate") rows(1) size(small) region(lcolor(white)) pos(6)) ///
        `yr' yline(0, lcolor(gs10) lpattern(dash)) ///
        xtitle("Unit segment slopes, ordered by preliminary estimate", size(small)) ytitle("Segment slope", size(small)) ///
        title("Slope groups (`Na')", size(small)) name(__xtptqr_h2, replace) nodraw
    restore
    local gl "`gl' __xtptqr_h2"
    local nt : word count `gl'
    graph combine `gl', graphregion(color(white)) cols(`nt') ///
        title("Preliminary unit estimates and the recovered groups", size(medsmall)) ///
        note("Sun, Wan, Zhang and Zhong (2024), Stage 2: binary segmentation of the ordered preliminary estimates.", size(vsmall)) ///
        name(`name', replace) nodraw
    foreach g of local gl {
        capture graph drop `g'
    }
end

* ------------------------------------------------------------------ hp: crit
program define _xtptqrplot_hpcrit
    syntax, name(string) dash(integer)
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    tempname CR
    matrix `CR' = e(crit)
    local zl "`e(indepvars)'"
    local p : word count `zl'
    local lab0 "slopes (2.1)"
    local lab1 "kinks t"
    local lab2 "slopes alpha"
    local i 0
    foreach v of local zl {
        local ++i
        local lab`=2+`i'' "`v'"
    }
    local lab`=3+`p'' "intercept c"
    preserve
    qui clear
    qui svmat double `CR', names(c)
    qui drop if missing(c4)
    qui levelsof c1, local(cls)
    local ncl : word count `cls'
    _xtptqr_parula `ncl'
    local cols `"`r(colors)'"'
    * criterion relative to its minimum within each class
    qui bysort c1: egen double __m = min(c4)
    qui gen double __d = c4 - __m
    local plots ""
    local leg ""
    local i 0
    foreach c of local cls {
        local ++i
        local col : word `i' of `cols'
        local lab "`lab`c''"
        local plots `"`plots' (connected __d c3 if c1 == `c', sort msymbol(o) msize(small) mcolor("`col'") lcolor("`col'"))"'
        local leg `"`leg' `i' "`lab'""'
    }
    local ct = cond("`e(criterion)'" == "bic", "BIC({&delta}) - min", "CVPE({&delta}) - min")
    twoway `plots', `gs' legend(order(`leg') cols(3) size(small) region(lcolor(white)) pos(6)) ///
        xtitle("Number of groups", size(small)) ytitle("`ct'", size(small)) ///
        title("Choice of the segmentation threshold {&delta}", size(medsmall)) ///
        note("Each class is segmented in turn; the minimum fixes its number of groups.", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

* ------------------------------------------------------------------ hp: units
program define _xtptqrplot_hpunits
    syntax, name(string) dash(integer)
    _xtptqr_gstyle
    local gs `"`r(s)'"'
    tempname U
    matrix `U' = e(units)
    local kmx = e(kmax)
    tempname C
    matrix `C' = J(`kmx' + 1, 3, 0)
    forvalues k = 0/`kmx' {
        matrix `C'[`k'+1, 1] = `k'
        forvalues r = 1/`=rowsof(`U')' {
            if (`U'[`r', 2] == `k') matrix `C'[`k'+1, 2] = `C'[`k'+1, 2] + 1
            if (`U'[`r', 5] == `k') matrix `C'[`k'+1, 3] = `C'[`k'+1, 3] + 1
        }
    }
    preserve
    qui clear
    qui svmat double `C', names(c)
    qui gen double __x0 = c1 - 0.16
    qui gen double __x1 = c1 + 0.16
    twoway (bar c2 __x0, barwidth(0.3) color("190 190 190") lcolor(white)) ///
        (bar c3 __x1, barwidth(0.3) color("15 94 156") lcolor(white)), ///
        `gs' xlabel(0(1)`kmx', labsize(small)) ///
        legend(order(1 "preliminary K{sub:i} (SIC)" 2 "final K{sub:i}") rows(1) size(small) region(lcolor(white)) pos(6)) ///
        xtitle("Number of kinks", size(small)) ytitle("Units", size(small)) ///
        title("Number of kinks by unit", size(medsmall)) ///
        note("Final K{sub:i} after the refinement of Stage 2.1 (eq. 3.6).", size(vsmall)) ///
        name(`name', replace) nodraw
    restore
end

* y range that always contains 0 (graph combine does not clip lines)
program define _xtptqr_yr0, rclass
    syntax varlist
    local lo 0
    local hi 0
    foreach v of local varlist {
        qui summarize `v', meanonly
        if (r(N) > 0) {
            local lo = min(`lo', r(min))
            local hi = max(`hi', r(max))
        }
    }
    return local opt "yscale(range(`lo' `hi')) ylabel(#6)"
end
