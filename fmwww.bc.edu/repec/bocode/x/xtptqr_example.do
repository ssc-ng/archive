* =============================================================================
* xtptqr_example.do
* Examples for the xtptqr package: panel multi-kink quantile regression,
* kink and threshold tests, latent group structure, postestimation and graphs.
* Author: Dr Merwan Roudane, merwanroudane920@gmail.com
* https://github.com/merwanroudane
*
* Get the data with:  net get xtptqr   (puts xtptqr_invest.dta in the current
* folder). Sections 1-7 use simulated data; section 8 uses the investment
* panel of Hansen (1999). The whole file runs in about 20 minutes.
* =============================================================================
version 15.0
clear
set more off
capture log close
log using xtptqr_example.log, replace text

* -----------------------------------------------------------------------------
* 1. Simulated panel with two kinks and unit effects
*    Q_tau(y | x, z, w) = a_i + 0.5x + 1.5(x-4)+ - 2(x-7)+ + 0.3z + 0.5w + ...
*    true kinks 4 and 7; the unit effect a_i is drawn once per unit
* -----------------------------------------------------------------------------
set seed 12345
set obs 600
gen id = ceil(_n/12)
bysort id: gen t = _n
gen a = rnormal() if t == 1
bysort id (t): replace a = a[1]
gen x = runiform()*10
gen z = rnormal()
gen w = runiform()
gen y = 1 + a + 0.5*x + 1.5*max(x-4,0) - 2*max(x-7,0) + 0.3*z + 0.5*w ///
    + (1 + 0.1*x)*rt(5)
xtset id t

* -----------------------------------------------------------------------------
* 2. Pre-test: is there a kink at all?  (H0: linear quantile regression)
* -----------------------------------------------------------------------------
xtptqrtest kink y z w, threshold(x) quantiles(.25 .5 .75) fe(canay) ///
    reps(500) seed(1)

* -----------------------------------------------------------------------------
* 3. Estimation: number of kinks by SIC, Canay unit effects, three quantiles,
*    smoothed rank-score intervals for the kinks
* -----------------------------------------------------------------------------
xtptqr y z w, threshold(x) quantiles(.25 .5 .75) kmax(3) fe(canay) ///
    ci(srs) restarts(10) seed(1)

* postestimation tables
estat ic
estat kinks
estat slopes

* fitted quantiles, residuals, regimes, slopes and unit effects
predict qhat50, xb quantile(.5)
predict e50, residuals quantile(.5)
predict reg50, regime quantile(.5)
predict s50, slope quantile(.5)
predict u50, u quantile(.5)
count if e50 < 0
display "share of negative residuals at tau = .5: " r(N)/_N
tabulate reg50

* tests and combinations within one quantile
test _b[q50:dslope2] = 0
lincom _b[q50:x] + _b[q50:dslope1]

* graphs: one at a time and the dashboard
xtptqrplot fit
xtptqrplot fit, partial quantile(.5)
xtptqrplot kinks slopes
xtptqrplot profile, quantile(.5)
xtptqrplot all, name(mkqr_dashboard)

* post-test: is the kink common to the three quantiles?  (one kink per
* quantile, Zhang, Xie and Xiao 2025)
xtptqrtest common, reps(199) seed(1) graph

* -----------------------------------------------------------------------------
* 4. Unit effects: other devices, and a fixed number of kinks
* -----------------------------------------------------------------------------
xtptqr y z w, threshold(x) kinks(2) fe(cre) restarts(5) seed(1) nolog
xtptqr y z w, threshold(x) kinks(2) fe(dummies) restarts(5) seed(1) nolog
xtptqr y z w, threshold(x) kinks(2) fe(canaymod) restarts(5) seed(1) nolog

* -----------------------------------------------------------------------------
* 5. Inference: cluster bootstrap with percentile intervals, and the QIF
*    estimator of Wan, Zhong, Zhang and Zou (2023) with an AR(1) working
*    correlation
* -----------------------------------------------------------------------------
xtptqr y z w, threshold(x) kinks(2) vce(bootstrap) reps(100) ci(boot) ///
    restarts(5) seed(2) nolog
xtptqrplot boot

xtptqr y z w, threshold(x) kinks(2) estimator(qif) wcorr(ar) ///
    restarts(5) seed(2) nolog

* -----------------------------------------------------------------------------
* 6. Threshold (jump) tests: CUSUM (Zhang, Wang and Zhu 2014) and sup-Wald over
*    (tau, gamma) (Galvao, Kato, Montes-Rojas and Olmo 2014)
* -----------------------------------------------------------------------------
xtptqrtest jump y z w, threshold(x) method(cusum) reps(500) seed(3) graph
xtptqrtest jump y z w, threshold(x) method(supwald) quantiles(.25 .5 .75) ///
    reps(500) seed(3)

* -----------------------------------------------------------------------------
* 7. Latent group structure (Sun, Wan, Zhang and Zhong 2024)
*    two groups of units: kinks at -2 and 2, segment slopes 2/0 and 0/-2,
*    intercepts -3 and 3, effects of z -1.5 and 1.5
* -----------------------------------------------------------------------------
clear
set seed 7
set obs 40
gen id = _n
gen g = (id > 20)
expand 60
bysort id: gen t = _n
xtset id t
gen x = runiform()*8 - 4
gen z = rnormal()
gen tk = cond(g, 2, -2)
gen y = cond(g, 3, -3) + cond(g, -2, 2)*min(x - tk, 0) ///
    + cond(g, 1.5, -1.5)*z + rt(3)/3
xtptqrhp y z, threshold(x) kmax(2) restarts(3) seed(1)
matrix list e(units)
xtptqrplot all

* -----------------------------------------------------------------------------
* 8. Real data: investment and Tobin's q (Hansen 1999 panel, 565 US firms,
*    1973-1987). Is the investment-q relation kinked, and does it differ
*    across the conditional distribution of investment?
* -----------------------------------------------------------------------------
use xtptqr_invest, clear
xtset id year
xtptqrtest kink inv cf debt, threshold(q) quantiles(.25 .5 .75) fe(canay) ///
    reps(200) seed(1)
xtptqr inv cf debt, threshold(q) quantiles(.25 .5 .75) kmax(2) fe(canay) ///
    restarts(3) seed(1)
estat slopes
xtptqrplot kinks slopes

log close
