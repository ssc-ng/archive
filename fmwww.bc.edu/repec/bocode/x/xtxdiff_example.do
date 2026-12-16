* xtxdiff_example.do -- worked examples for the xtxdiff package
* Dr Merwan Roudane -- merwanroudane920@gmail.com -- https://github.com/merwanroudane
*
* Part 1  panel AR(2) with fixed effects: lag selection, PFAE, tests, plots
* Part 2  unit-root panel: PFAE and PFAE+; working-paper stacking
* Part 3  regression with AR(1) errors: two-step estimator (Cochrane-Orcutt and FGLS)
* Part 4  time series: FAE, PAE and single-lag estimators of Han, Phillips & Sul (2011)
* Part 5  real data: Grunfeld investment panel

version 15.0
clear all
set more off

* ------------------------------------------------------------------ Part 1
* y_it = a_i + 0.5 y_i,t-1 - 0.2 y_i,t-2 + e_it,  n = 200, T = 8 (after 50 burn-in periods)
set seed 12345
set obs 200
gen id = _n
gen a = rnormal()
expand 58
bysort id: gen t = _n
xtset id t
gen y = a + rnormal()
replace y = a + 0.5*L.y - 0.2*L2.y + rnormal() if t > 2
drop if t <= 50

* lag order: GS (default) and IC2 are the recommended rules
xtxdiffselect y, kmax(4)
return list

* PFAE of the AR(2)
xtxdiff y, lags(2)
test L.y + L2.y = 1
lincom L.y + L2.y
xtxdiffplot all, name(part1)

* comparison: within estimator (Nickell-biased for small T)
xtreg y L.y L2.y, fe

* ------------------------------------------------------------------ Part 2
* a panel with a unit root: the PFAE stays Gaussian and unbiased
gen w = rnormal() if t == 51
replace w = L.w + rnormal() if t > 51
xtxdiff w, lags(1) plus
* the 2010 working-paper stacking: fewer pairs, larger variance for p >= 2
xtxdiff y, lags(2) wp
* normal critical values instead of t(n-1)
xtxdiff y, lags(2) normal

* ------------------------------------------------------------------ Part 3
* z_it = a_i + 1.5 x_it + u_it,  u_it = 0.6 u_i,t-1 + e_it
gen x = rnormal()
gen u = rnormal() / sqrt(1 - 0.36) if t == 51
replace u = 0.6*L.u + rnormal() if t > 51
gen z = a + 1.5*x + u
xtxdiff z x, lags(1)
xtxdiff z x, lags(1) method(fgls) vce(robust)
xtxdiff z x, lags(1) iterate(20)
xtxdiffplot coef, name(part3)

* ------------------------------------------------------------------ Part 4
* one long near-unit-root series
preserve
clear
set obs 200
gen t = _n
tsset t
gen y = rnormal() in 1
replace y = 0.95*L.y + rnormal() in 2/l
xdiffar y, seed(1)
xdiffar y, estimator(pae)
display "PAE unit-root t statistic = " (e(rho) - 1) / e(se) "   one-sided 5% critical value = -1.645"
xtxdiffplot lags, name(part4)
xdiffar y, estimator(lag) l(1)
restore

* ------------------------------------------------------------------ Part 5
* Grunfeld (1958) investment data: 10 firms, 20 years
capture noisily {
    webuse grunfeld, clear
    gen lninv = ln(invest)
    gen lnk = ln(kstock)
    xtxdiffselect lninv, kmax(3)
    local k = max(1, r(k))
    xtxdiff lninv, lags(`k')
    xtxdiff lninv lnk, lags(1)
    xdiffar lninv if company == 1, seed(1)
}
if (_rc) display as text "Part 5 needs internet access (webuse grunfeld)."
