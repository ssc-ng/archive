*! mardl_example.do 1.0.1  17dec2026
*! Worked example for mardl on simulated data with known parameters
*! Author: Merwan Roudane  merwanroudane920@gmail.com  github.com/merwanroudane

version 17.0
clear
set more off
set seed 20261217

* ---------------------------------------------------------------------------
* 1. Data: cointegrated system with a right-skewed error whose mode is zero
*    y = .5 L.y + .2 L2.y + .4 x + .2 L.x + u,   u = Gamma(3,1) - 2
*    true values: adjustment -.3, long run 2, LD.y -.2, D.x .4
* ---------------------------------------------------------------------------
set obs 600
gen t = tm(1975m1) + _n - 1
format t %tm
tsset t
gen double x = sum(rnormal(0, .8))
gen double u = rgamma(3, 1) - 2
gen double y = 0
replace y = .5*L.y + .2*L2.y + .4*x + .2*L.x + u in 3/l

* ---------------------------------------------------------------------------
* 2. Pre-tests: both series I(1), residual of the levels relation stationary
*    (mardl does not test for cointegration)
* ---------------------------------------------------------------------------
dfuller x, lags(2)
dfuller D.x, lags(2)
dfuller y, lags(2)
dfuller D.y, lags(2)

* ---------------------------------------------------------------------------
* 3. Estimation: BIC lag orders, then fixed orders, then the level form
* ---------------------------------------------------------------------------
mardl y x, maxlags(4 4)
matlist e(ic)
mardl y x, lags(2 1)
mardl, levels noheader

* ---------------------------------------------------------------------------
* 4. Wald tests of Section 2.2 at the true values
* ---------------------------------------------------------------------------
estat wald beta, values(2)
estat wald phi, values(.5 .2)
estat wald gamma, values(.6)
estat wald varphi, values(-.2)
estat wald psi, values(.4)
* the same through official test and lincom
test [LR]x = 2
lincom [SR]D.x - .4

* ---------------------------------------------------------------------------
* 5. Robustness: mean, median and mode; bandwidth; restarts; windows
* ---------------------------------------------------------------------------
estat compare
estat bandwidth
estat residuals
mardl y x, lags(2 1) starts(20) seed(1)
estat roll, window(300) step(10)

* ---------------------------------------------------------------------------
* 6. Predictions and graphs
* ---------------------------------------------------------------------------
predict double yhat, xb
predict double uhat, residuals
predict double wt, weights
predict double ect, ec
summarize yhat uhat wt ect
mardlplot all
mardlplot bandwidth, name(bw)
mardlplot roll, window(300) step(5) name(roll)
