*! xtxdiffplot 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! Graphs for the xtxdiff package:
*!   coef    coefficients and confidence intervals (after xtxdiff)
*!   lags    estimate from each X-difference gap and its weight in the aggregate (eq. 16 of
*!           Han, Phillips & Sul 2014; eq. 9 and 12 of Han, Phillips & Sul 2011) (after xtxdiff, xdiffar)
*!   select  information criteria and sequential t statistics by lag order (after xtxdiffselect)
*!   all     dashboard of every plot that applies to the results in memory
program define xtxdiffplot
    version 15.0
    syntax [anything] [, NAME(string) EXPort(string) Level(cilevel) NODRAW ]
    local type = lower(strtrim("`anything'"))
    if ("`type'" == "") local type "coef"
    local valid "coef lags select all"
    local ok : list type in valid
    if (!`ok') {
        di as err "xtxdiffplot type must be one of: `valid'"
        exit 198
    }
    if ("`name'" == "") local name "xtxdiff_`type'"
    local style "graphregion(color(white)) plotregion(color(white))"

    if ("`type'" == "all") {
        local gl ""
        if ("`e(cmd)'" == "xtxdiff") {
            xtxdiffplot coef, name(_xd1) level(`level') nodraw
            local gl "`gl' _xd1"
            if (e(K) == 0) {
                xtxdiffplot lags, name(_xd2) nodraw
                local gl "`gl' _xd2"
            }
        }
        if ("`e(cmd)'" == "xdiffar") {
            xtxdiffplot lags, name(_xd2) level(`level') nodraw
            local gl "`gl' _xd2"
        }
        capture confirm matrix _xtxdsel
        if (_rc == 0) {
            xtxdiffplot select, name(_xd3) nodraw
            local gl "`gl' _xd3"
        }
        if ("`gl'" == "") {
            di as err "no xtxdiff-family results in memory"
            exit 301
        }
        graph combine `gl', name(`name', replace) graphregion(color(white)) iscale(0.65) nodraw
        _xtxdp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "coef") {
        if ("`e(cmd)'" != "xtxdiff") {
            di as err "xtxdiffplot coef needs xtxdiff results"
            exit 301
        }
        tempname b V
        matrix `b' = e(b)
        matrix `V' = e(V)
        local k = colsof(`b')
        local cn : colnames `b'
        local ce : coleq `b'
        local crit = invnormal(1 - (1 - `level' / 100) / 2)
        if ("`e(dist)'" == "t") local crit = invttail(e(df_r), (1 - `level' / 100) / 2)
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
                replace lo = `b'[1, `j'] - `crit' * sqrt(`V'[`j', `j']) in `j'
                replace hi = `b'[1, `j'] + `crit' * sqrt(`V'[`j', `j']) in `j'
                local nm : word `j' of `cn'
                local eq : word `j' of `ce'
                if (e(K) > 0) local nm "`eq': `nm'"
                local p = `k' - `j' + 1
                local lbl `"`lbl' `p' "`nm'""'
            }
            su lo, meanonly
            local xmn = r(min)
            su hi, meanonly
            local xmx = r(max)
        }
        local zl ""
        if (`xmn' <= 0 & `xmx' >= 0) local zl "xline(0, lcolor(gs10) lpattern(dash))"
        local ol ""
        if (`xmn' <= 1 & `xmx' >= 1 & e(K) == 0) local ol "xline(1, lcolor(maroon%50) lpattern(shortdash))"
        local yr ""
        if (`k' == 1) local yr "yscale(range(0.5 1.5))"
        local ttl "X-differencing estimates (PFAE)"
        if (e(K) > 0) local ttl "Regression with AR errors (two-step)"
        twoway (rcap lo hi pos, horizontal lcolor(navy) lwidth(medthick)) ///
               (scatter pos est, mcolor(maroon) msymbol(D) msize(medlarge)), ///
               `zl' `ol' `yr' ylabel(`lbl', angle(0) nogrid labsize(small)) ytitle("") ///
               xtitle("Estimate and `level'% confidence interval") ///
               title("`ttl'", size(medsmall)) legend(off) `style' ///
               name(`name', replace) nodraw
        restore
        _xtxdp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "lags") {
        if (!inlist("`e(cmd)'", "xtxdiff", "xdiffar")) {
            di as err "xtxdiffplot lags needs xtxdiff (without regressors) or xdiffar results"
            exit 301
        }
        capture confirm matrix e(lagest)
        if (_rc) {
            di as err "no lag decomposition stored (xtxdiff with exogenous regressors has none)"
            exit 301
        }
        tempname LG
        matrix `LG' = e(lagest)
        local cn1 : colnames e(b)
        local c1 : word 1 of `cn1'
        local agg = _b[`c1']
        local aggf : di %6.4f `agg'
        local zc = invnormal(1 - (1 - `level' / 100) / 2)
        preserve
        qui {
            clear
            svmat double `LG', name(g)
        }
        if ("`e(cmd)'" == "xtxdiff") {
            qui rename (g1 g2 g3) (gap est wt)
            qui replace wt = 100 * wt
            local ag "PFAE"
            twoway (bar wt gap, yaxis(2) color(navy%25) lwidth(none) barwidth(0.8)) ///
                   (connected est gap if est < ., yaxis(1) lcolor(navy) mcolor(maroon) msymbol(O) msize(small)), ///
                   yline(`agg', axis(1) lcolor(maroon) lpattern(dash)) ///
                   ytitle("Estimate of rho_1 from gap t - s", axis(1)) ytitle("Weight in the PFAE (%)", axis(2)) ///
                   xtitle("Gap t - s") title("Gap-by-gap estimates and weights (eq. 16)", size(medsmall)) ///
                   legend(order(2 "Single-gap estimate" 1 "Weight") rows(1) size(small) position(6)) ///
                   note("Dashed line: `ag' = `aggf'", size(small)) `style' name(`name', replace) nodraw
        }
        else {
            qui rename (g1 g2 g3 g4) (l est se wt)
            qui gen double lo = est - `zc' * se
            qui gen double hi = est + `zc' * se
            qui replace wt = 100 * wt
            local ag = upper("`e(estimator)'")
            if ("`ag'" == "LAG") local ag "single lag"
            local xl ""
            if ("`e(estimator)'" != "fae") local xl "xline(`e(L)', lcolor(gs10) lpattern(shortdash))"
            qui gen double aggv = `agg'
            twoway (rarea lo hi l, color(navy%15) lwidth(none)) ///
                   (line est l, lcolor(navy)) ///
                   (line wt l, yaxis(2) lcolor(gs8) lpattern(dash)) ///
                   (line aggv l, lcolor(maroon) lpattern(longdash) lwidth(medthick)), `xl' ///
                   ytitle("Single-lag estimate (eq. 9)") ytitle("Weight in the FAE (%)", axis(2)) ///
                   xtitle("Lag difference l") title("Single-lag estimates by l", size(medsmall)) ///
                   legend(order(2 "Estimate" 1 "`level'% interval (eq. 10)" 3 "Weight" 4 "`ag' = `aggf'") rows(1) size(small) position(6)) ///
                   `style' name(`name', replace) nodraw
        }
        restore
        _xtxdp_show `name' "`export'" "`nodraw'"
        exit
    }

    if ("`type'" == "select") {
        capture confirm matrix _xtxdsel
        if (_rc) {
            di as err "run xtxdiffselect first"
            exit 301
        }
        tempname R D
        matrix `R' = _xtxdsel
        matrix `D' = _xtxdseld
        local d = `D'[1, 1]
        local df : di %5.3f `d'
        preserve
        qui {
            clear
            svmat double `R', name(c)
            rename (c1 c2 c3 c4 c5 c6) (ic0 ic1 ic2 wp tk pk)
            gen int k = _n - 1
            gen double atk = abs(tk)
            foreach v in ic0 ic1 ic2 wp {
                su `v', meanonly
                replace `v' = `v' - r(min)
            }
            count if wp < .
            local haswp = r(N)
            su k, meanonly
            local km = r(max)
        }
        local wpl ""
        local wpo ""
        if (`haswp' > 0) {
            local wpl "(connected wp k, lcolor(gs8) mcolor(gs8) msymbol(T) lpattern(dash))"
            local wpo `"4 "WP 2010""'
        }
        twoway (connected ic0 k, lcolor(gs6) mcolor(gs6) msymbol(Oh)) ///
               (connected ic1 k, lcolor(navy) mcolor(navy) msymbol(S)) ///
               (connected ic2 k, lcolor(maroon) mcolor(maroon) msymbol(D)) `wpl', ///
               xlabel(0(1)`km') xtitle("Lag order k") ytitle("Criterion - minimum", size(small)) ///
               title("Information criteria", size(medsmall)) ///
               legend(order(1 "IC0 (BIC)" 2 "IC1" 3 "IC2" `wpo') cols(2) size(small) position(6)) ///
               `style' name(_xds1, replace) nodraw
        twoway (bar atk k if k > 0, color(navy%45) barwidth(0.6)), yline(`d', lcolor(maroon) lpattern(dash)) ///
               xlabel(1(1)`km') xtitle("Lag order k") ytitle("|t| of the k-th lag in AR(k)") ///
               title("Sequential testing (GS)", size(medsmall)) ///
               note("Dashed line: critical value `df'", size(small)) `style' name(_xds2, replace) nodraw
        restore
        graph combine _xds1 _xds2, rows(1) name(`name', replace) graphregion(color(white)) ///
            title("Lag-order selection by X-differencing", size(medsmall)) nodraw
        _xtxdp_show `name' "`export'" "`nodraw'"
        exit
    }
end

program define _xtxdp_show
    args name export nodraw
    if ("`nodraw'" == "") graph display `name'
    if (`"`export'"' != "") {
        graph display `name'
        graph export `"`export'"', name(`name') replace
    }
end
