*! xtmivplot 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! Graphs for the xtmiv package:
*!   coef     coefficients and confidence intervals (after xtmiv, xtfdls, xtpvarqml)
*!   sets     MIV-m estimates across the number of differencing sets m (after xtmiv)
*!   boot     bootstrap distribution of a coefficient (after xtmiv, vce(bootstrap))
*!   compare  estimator comparison in the style of Figure 1 of Mehic & Nordstrom (after xtmivcompare)
*!   irf      impulse responses with bands (after xtpvarqml)
*!   all      dashboard of every plot that applies to the results in memory

program define xtmivplot
    version 15.0
    syntax [anything] [, COEF(string) MAXSets(integer 10) ORTHogonal NAME(string) ///
        EXPort(string) Level(cilevel) NODRAW ]
    local type = lower(strtrim("`anything'"))
    if ("`type'" == "") local type "coef"
    local valid "coef sets boot compare irf all"
    local ok : list type in valid
    if (!`ok') {
        di as err "xtmivplot type must be one of: `valid'"
        exit 198
    }
    if ("`name'" == "") local name "xtmiv_`type'"
    local style "graphregion(color(white)) plotregion(color(white))"
    local cstyle "graphregion(color(white))"

    if ("`type'" == "all") {
        local gl ""
        local cmd "`e(cmd)'"
        if (inlist("`cmd'", "xtmiv", "xtfdls", "xtpvarqml")) {
            xtmivplot coef, name(_xa1) level(`level') nodraw
            local gl "`gl' _xa1"
        }
        if ("`cmd'" == "xtmiv" & "`e(estimator)'" == "miv") {
            xtmivplot sets, name(_xa2) maxsets(`maxsets') level(`level') coef(`coef') nodraw
            local gl "`gl' _xa2"
        }
        if ("`cmd'" == "xtmiv" & "`e(vce)'" == "bootstrap") {
            xtmivplot boot, name(_xa3) coef(`coef') nodraw
            local gl "`gl' _xa3"
        }
        if ("`cmd'" == "xtpvarqml") {
            xtmivplot irf, name(_xa4) `orthogonal' nodraw
            local gl "`gl' _xa4"
        }
        capture confirm matrix _xtmivcmp
        if (_rc == 0) {
            xtmivplot compare, name(_xa5) coef(`coef') level(`level') nodraw
            local gl "`gl' _xa5"
        }
        if ("`gl'" == "") {
            di as err "no xtmiv-family results in memory"
            exit 301
        }
        graph combine `gl', name(`name', replace) `cstyle' iscale(0.6) nodraw
        _xtmivp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "coef") {
        if (!inlist("`e(cmd)'", "xtmiv", "xtfdls", "xtpvarqml")) {
            di as err "xtmivplot coef needs results from xtmiv, xtfdls or xtpvarqml"
            exit 301
        }
        tempname b V
        matrix `b' = e(b)
        matrix `V' = e(V)
        local k = colsof(`b')
        local cn : colnames `b'
        local ce : coleq `b'
        local zc = invnormal(1 - (1 - `level' / 100) / 2)
        preserve
        qui {
            clear
            set obs `k'
            gen int pos = `k' - _n + 1
            gen double est = .
            gen double lo = .
            gen double hi = .
            local lbl ""
            forvalues j = 1/`k' {
                replace est = `b'[1, `j'] in `j'
                replace lo = `b'[1, `j'] - `zc' * sqrt(`V'[`j', `j']) in `j'
                replace hi = `b'[1, `j'] + `zc' * sqrt(`V'[`j', `j']) in `j'
                local nm : word `j' of `cn'
                local eq : word `j' of `ce'
                if ("`e(cmd)'" == "xtpvarqml") local nm "`eq': `nm'"
                local p = `k' - `j' + 1
                local lbl `"`lbl' `p' "`nm'""'
            }
        }
        local ttl "`e(title)'"
        // zero line only when zero lies inside the plotted range (otherwise it is drawn clipped at the edge)
        qui su lo, meanonly
        local xmn = r(min)
        qui su hi, meanonly
        local xmx = r(max)
        local zl ""
        if (`xmn' <= 0 & `xmx' >= 0) local zl "xline(0, lcolor(gs10) lpattern(dash))"
        local yr ""
        if (`k' == 1) local yr "yscale(range(0.5 1.5))"
        twoway (rcap lo hi pos, horizontal lcolor(navy) lwidth(medthick)) ///
               (scatter pos est, mcolor(maroon) msymbol(D) msize(medlarge)), ///
               `zl' `yr' ylabel(`lbl', angle(0) nogrid labsize(small)) ///
               ytitle("") xtitle("Estimate and `level'% confidence interval") ///
               title("`ttl'", size(medsmall)) legend(off) `style' name(`name', replace) nodraw
        restore
        _xtmivp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "sets") {
        if ("`e(cmd)'" != "xtmiv") {
            di as err "xtmivplot sets needs xtmiv results"
            exit 301
        }
        local vl "`e(varlist)'"
        local ifin `"`e(ifin)'"'
        local p = e(p)
        local vce "`e(vce)'"
        if ("`vce'" == "bootstrap") local vce "robust"
        local td "`e(tdemean)'"
        tempname b0
        matrix `b0' = e(b)
        local cn : colnames `b0'
        if ("`coef'" == "") local coef : word 1 of `cn'
        if (colnumb(`b0', "`coef'") >= .) {
            di as err "coefficient `coef' not found in e(b)"
            exit 111
        }
        local mx = min(`maxsets', e(Tmin) - e(p) - 1)
        if (`mx' < 1) local mx = 1
        tempname hold R
        _estimates hold `hold', restore
        matrix `R' = J(`mx', 4, .)
        local zc = invnormal(1 - (1 - `level' / 100) / 2)
        forvalues m = 1/`mx' {
            capture qui xtmiv `vl' `ifin', lags(`p') sets(`m') vce(`vce') `td' notable
            if (_rc == 0) {
                matrix `R'[`m', 1] = `m'
                matrix `R'[`m', 2] = _b[`coef']
                matrix `R'[`m', 3] = _b[`coef'] - `zc' * _se[`coef']
                matrix `R'[`m', 4] = _b[`coef'] + `zc' * _se[`coef']
            }
        }
        preserve
        qui {
            clear
            svmat double `R', name(s)
            rename (s1 s2 s3 s4) (m est lo hi)
            drop if missing(m)
        }
        twoway (rarea lo hi m, color(navy%20) lwidth(none)) ///
               (connected est m, lcolor(navy) mcolor(maroon) msymbol(O)), ///
               xlabel(1(1)`mx') xtitle("Number of differencing sets m (MIV-m)") ///
               ytitle("`coef'") title("MIV-m estimates of `coef' across m", size(medsmall)) ///
               legend(order(2 "MIV-m estimate" 1 "`level'% interval") rows(1) size(small) position(6)) ///
               `style' name(`name', replace) nodraw
        restore
        _xtmivp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "boot") {
        if ("`e(cmd)'" != "xtmiv" | "`e(vce)'" != "bootstrap") {
            di as err "xtmivplot boot needs xtmiv results with vce(bootstrap)"
            exit 301
        }
        tempname BD b
        matrix `BD' = e(boot)
        matrix `b' = e(b)
        local cn : colnames `b'
        if ("`coef'" == "") local coef : word 1 of `cn'
        local j = colnumb(`b', "`coef'")
        if (`j' >= .) {
            di as err "coefficient `coef' not found in e(b)"
            exit 111
        }
        local est = `b'[1, `j']
        preserve
        qui {
            clear
            svmat double `BD', name(bd)
            rename bd`j' draw
            su draw
            local mu = r(mean)
            local sd = r(sd)
        }
        twoway (histogram draw, color(navy%35) lcolor(navy%60)) ///
               (function y = normalden(x, `mu', `sd'), range(draw) lcolor(maroon) lwidth(medthick)), ///
               xline(`est', lcolor(black) lpattern(dash)) xtitle("Bootstrap draws of `coef'") ///
               ytitle("Density") title("Unit bootstrap distribution, `e(reps)' replications", size(medsmall)) ///
               legend(order(1 "Bootstrap" 2 "Normal approximation") rows(1) size(small) position(6)) ///
               `style' name(`name', replace) nodraw
        restore
        _xtmivp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "compare") {
        capture confirm matrix _xtmivcmp
        if (_rc) {
            di as err "run xtmivcompare first"
            exit 301
        }
        tempname T
        matrix `T' = _xtmivcmp
        local rn : rownames `T'
        local cn : colnames `T'
        local ce : coleq `T'
        if ("`coef'" == "") local coef : word 1 of `cn'
        local j = 0
        local k = 0
        foreach c of local cn {
            local k = `k' + 1
            local q : word `k' of `ce'
            if ("`c'" == "`coef'" & "`q'" == "b" & `j' == 0) local j = `k'
        }
        if (`j' == 0) {
            di as err "coefficient `coef' not found in the comparison table"
            exit 111
        }
        local NE = rowsof(`T')
        local zc = invnormal(1 - (1 - `level' / 100) / 2)
        preserve
        qui {
            clear
            set obs `NE'
            gen int pos = `NE' - _n + 1
            gen double est = .
            gen double lo = .
            gen double hi = .
            gen byte miv = 0
            local lbl ""
            forvalues r = 1/`NE' {
                replace est = `T'[`r', `j'] in `r'
                replace lo = `T'[`r', `j'] - `zc' * `T'[`r', `j' + 1] in `r'
                replace hi = `T'[`r', `j'] + `zc' * `T'[`r', `j' + 1] in `r'
                local nm : word `r' of `rn'
                if (substr("`nm'", 1, 3) == "MIV") replace miv = 1 in `r'
                local nm = subinstr("`nm'", "_", "-", .)
                local p = `NE' - `r' + 1
                local lbl `"`lbl' `p' "`nm'""'
            }
        }
        twoway (rcap lo hi pos if miv == 0, horizontal lcolor(gs7)) ///
               (scatter pos est if miv == 0, mcolor(gs5) msymbol(O)) ///
               (rcap lo hi pos if miv == 1, horizontal lcolor(navy) lwidth(medthick)) ///
               (scatter pos est if miv == 1, mcolor(maroon) msymbol(D) msize(medlarge)), ///
               ylabel(`lbl', angle(0) nogrid labsize(small)) ytitle("") ///
               xtitle("`coef': estimate and `level'% confidence interval") ///
               title("Estimator comparison", size(medsmall)) ///
               legend(order(4 "MIV-m" 2 "Other estimators") rows(1) size(small) position(6)) ///
               `style' name(`name', replace) nodraw
        restore
        _xtmivp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "irf") {
        if ("`e(cmd)'" != "xtpvarqml") {
            di as err "xtmivplot irf needs xtpvarqml results"
            exit 301
        }
        tempname IR LO HI
        local pre ""
        local ylab "Response"
        if ("`orthogonal'" != "") {
            local pre "o"
            local ylab "Response to a one-s.d. orthogonalised shock"
        }
        matrix `IR' = e(`pre'irf)
        matrix `LO' = e(`pre'irf_lo)
        matrix `HI' = e(`pre'irf_hi)
        local m = e(m)
        local vars "`e(depvar)'"
        local H = rowsof(`IR') - 1
        preserve
        qui {
            clear
            svmat double `IR', name(ir)
            svmat double `LO', name(lo)
            svmat double `HI', name(hi)
            gen int h = _n - 1
        }
        local gl ""
        local c = 0
        forvalues r = 1/`m' {
            forvalues s = 1/`m' {
                local c = `c' + 1
                local rv : word `r' of `vars'
                local sv : word `s' of `vars'
                local band ""
                qui count if !missing(lo`c')
                if (r(N) > 0) local band "(rarea lo`c' hi`c' h, color(navy%20) lwidth(none))"
                twoway `band' (line ir`c' h, lcolor(navy) lwidth(medthick)), ///
                    yline(0, lcolor(gs10) lpattern(dash)) xlabel(0(2)`H') xtitle("Horizon") ytitle("") ///
                    title("`sv' {&rarr} `rv'", size(medsmall)) legend(off) `style' name(_xirf`c', replace) nodraw
                local gl "`gl' _xirf`c'"
            }
        }
        restore
        if (`m' == 1) graph rename _xirf1 `name', replace
        else graph combine `gl', cols(`m') name(`name', replace) `cstyle' ///
            title("Impulse responses, FE-QML panel VAR(1)", size(medsmall)) l1title("`ylab'", size(small)) nodraw
        _xtmivp_show `name' "`export'" "`nodraw'"
        exit
    }
end

program define _xtmivp_show
    args name export nodraw
    if ("`nodraw'" == "") graph display `name'
    if (`"`export'"' != "") {
        graph display `name'
        graph export `"`export'"', name(`name') replace
    }
end
