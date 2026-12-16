* xtvol_example.do : runs every command of the xtvol suite on simulated data
version 15
* --- make the package available --------------------------------------------
* If this folder holds the package (xtvol.pkg), (re)install it from here so the
* code being tested is the code in this folder. Otherwise xtvol must already be
* installed (net install) - then the script runs from any working directory.
capture confirm file "xtvol.pkg"
if !_rc {
    local xv_here = subinstr(c(pwd), "\", "/", .)
    quietly net install xtvol, from(`"`xv_here'"') replace
    discard
}
capture which xtvol
if _rc {
    display as error "xtvol is not installed and the current folder is not the xtvol package folder."
    display as error "Either install it once:   net install xtvol, from(" _char(34) "C:/path/to/xtvol_1.1.0" _char(34) ") replace"
    display as error "or change to the folder:  cd " _char(34) "C:/path/to/xtvol_1.1.0" _char(34)
    display as error "and run this do-file again."
    exit 111
}
clear all
set more off
set seed 20261209
quietly findfile xtvol_simdata.do
quietly do `"`r(fn)'"'

* 1-4. Asymmetric and in-mean models
xtvolegarch r x, vfe
xtvolgjr r x, vfe distribution(t) vce(robust)
xtvolgjr r, zakoian
xtvolaparch r, delta(1.5)
xtvolgarchm r, inmean(sd) nofe

* 13. Variance regressors and volatility marginal effects
xtvolgarchx r x, het(epu) vmodel(gjr) vfe
xtvolmargins

* 7. Mean-group panel GARCH
xtvolmg r x, vmodel(gjr)

* 8-10. Long memory, mixed frequency, realized measures
xtvolfigarch r, figlags(500)
xtvolmidas r, midas(ip) lfperiod(month) mlags(12)
xtvolrgarch r, realized(rv) vfe

* 11. Spatiotemporal GARCH with a ring contiguity matrix
mata:
W = J(10, 10, 0)
for (i=1; i<=10; i++) {
    W[i, mod(i-2, 10)+1] = 1
    W[i, mod(i, 10)+1] = 1
}
st_matrix("W", W)
end
xtvolsp r, wmatrix(W) vfe

* 12. Smooth-transition and threshold GARCH
xtvolst r, vfe
xtvolst r, stform(threshold) transition(epu) grid(9)

* 14. Cross-sectional dependence and panel ARCH diagnostics with DK errors
xtvol r x, model(gjr) vfe vce(dk)
xtvolcd, lags(2) reps(99) seed(1)

* 15. Forecasting and evaluation
predict hfit, variance
xtvolfcast h1, holdout(100) refit(50) var(var5)
generate double e2 = r^2
xtvol r x, model(garch) vfe
xtvolfcast h0, holdout(100)
xtvoleval h0 h1 if h1 < . & h0 < ., proxy(rv)
xtvoleval if var5 < ., var(var5) return(r) alpha(.05)
xtvol r x, model(gjr) vfe
xtvolfcast hf, steps(10)
drop if t > 1000

* 5-6. Multivariate: panel DCC and panel BEKK
xtvoldcc r r2, vfe gencorr(rho12)
xtvoldcc r, mode(across) pairs(all) vce(dk)
xtvolbekk r r2, vce(robust)

* 16. Split-panel jackknife bias correction
xtvolbc r x, vmodel(gjr) vfe
matrix list e(bias)

* --- version 1.1: diagnostics, graphs, bootstrap, model selection
* (bootstraps use reps(20) to keep this demonstration short; use reps(999) in applications)
xtvolgjr r x, vfe
estimates store gjr
xtvoldiag, lags(10) archlags(5) sims(499) detail
xtvolgraph nic, name(nic, replace)
xtvolgraph qq, name(qq, replace)
xtvolgraph acf2, name(acf2, replace)
xtvolgraph decay, name(decay, replace)
xtvolgraph volatility, units(1 2 3 4) name(vol, replace)
xtvol r x, vfe
estimates store garch
lrtest gjr garch
estimates stats garch gjr
set seed 2026
xtvolgjr r x, vfe vce(bootstrap, reps(20))
matrix list e(ci_percentile)
matrix list e(ci_bc)
* bootstrap forecast intervals, VaR and ES (Pascual, Romo and Ruiz 2006)
xtvolfcast hb, steps(10) intervals paths(10) alpha(.05)
list id t hb hb_lo hb_hi hb_var hb_es if id == 1 & hb < ., noobs
drop if t > 1000
drop hb hb_*
* block and wild residual bootstraps, winsorized shocks
xtvolgjr r x, vfe vce(bootstrap, reps(20) scheme(block) blocklen(10) seed(11))
xtvolgjr r x, vfe vce(bootstrap, reps(20) scheme(wild) winsorize(4) seed(12))
xtvolgjr r x, vfe vce(bootstrap, reps(20) type(units))
xtvolmg r x, vmodel(gjr)
xtvolgraph coef, param(Variance:gamma) name(coef, replace)
