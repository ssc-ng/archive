* xtmiv_example.do -- worked examples for the xtmiv package
* Dr Merwan Roudane -- merwanroudane920@gmail.com -- https://github.com/merwanroudane
*
* Part 1  the VAR(1) design of Table 1 in Mehic & Nordstrom (2026), with known truth
* Part 2  the AR(2) design of Table 3
* Part 3  first-difference estimators and unit-root tests (Han & Phillips 2010)
* Part 4  FE-QML panel VAR(1) and impulse responses (Binder, Hsiao & Pesaran 2005)
* Part 5  applied illustration on the Arellano-Bond employment data (needs internet)

version 15.0
clear all
set more off
set seed 1555

* ---------------------------------------------------------------------------------------------
* Part 1. VAR(1): Phi = [.4 .2 \ .2 .4], fixed effects with s.d. 3, N = 50, T = 10
* ---------------------------------------------------------------------------------------------
set obs 50
gen id = _n
gen a1 = 3 * rnormal()
gen a2 = 3 * rnormal()
expand 60
bysort id: gen t = _n
xtset id t
gen u1 = 0
gen u2 = 0
gen e1 = rnormal()
gen e2 = rnormal()
forvalues s = 2/60 {
    quietly replace u1 = 0.4 * L.u1 + 0.2 * L.u2 + e1 if t == `s'
    quietly replace u2 = 0.2 * L.u1 + 0.4 * L.u2 + e2 if t == `s'
}
drop if t <= 50
replace t = t - 50
xtset id t
gen y1 = a1 + u1
gen y2 = a2 + u2

* the y1 equation of the VAR: true coefficients .4 (L.y1) and .2 (L.y2)
xtmiv y1 L.y2
xtmiv y1 L.y2, sets(3)
xtmiv y1 L.y2, sets(3) vce(bootstrap) reps(199) seed(1)
xtmivplot sets, coef(L.y1) maxsets(8)
xtmivplot boot, coef(L.y1)
xtmiv y1 L.y2, estimator(iv)

* the y2 equation
xtmiv y2 L.y1, sets(3) vce(bootstrap) reps(199) seed(2)

* all estimators on the same equation
xtmivcompare y1 L.y2, sets(1 2 3)
xtmivplot compare, coef(L.y1)

* ---------------------------------------------------------------------------------------------
* Part 2. AR(2): phi1 = .6, phi2 = -.2, N = 40, T = 13
* ---------------------------------------------------------------------------------------------
clear
set obs 40
gen id = _n
gen a = 3 * rnormal()
expand 63
bysort id: gen t = _n
xtset id t
gen u = 0
gen e = rnormal()
forvalues s = 3/63 {
    quietly replace u = 0.6 * L.u - 0.2 * L2.u + e if t == `s'
}
drop if t <= 50
replace t = t - 50
xtset id t
gen y = a + u

xtmiv y, lags(2)
xtmiv y, lags(2) sets(2)
xtmiv y, lags(2) sets(max)
xtmivplot sets, maxsets(9)

* ---------------------------------------------------------------------------------------------
* Part 3. FDLS, FDGMM, DDLS and the panel unit-root tests
* ---------------------------------------------------------------------------------------------
clear
set obs 300
gen id = _n
gen a = rnormal()
gen b = 0.2 * rnormal()
expand 62
bysort id: gen t = _n
xtset id t
gen u = rnormal() if t == 1
replace u = 0.7 * L.u + rnormal() if t > 1
gen x = rnormal() if t == 1
replace x = 0.5 * L.x + rnormal() if t > 1
drop if t <= 50
replace t = t - 50
xtset id t
* stationary AR(1), rho = .7
gen y = a + u
* with a unit-specific trend
gen ytr = a + b * t + u
* with an exogenous regressor, beta = 1
gen yx = a + x + u
* random walk (unit root)
bysort id (t): gen yrw = sum(rnormal())

xtfdls y
xtfdls y, gmm
xtfdls y, vce(asymptotic)
xtfdls ytr, trend
xtfdls yx x
xtfdls yrw
xtfdls yrw, trend
xtmivplot coef

* MIV-1 in an AR(1) is FDLS
xtmiv y

* ---------------------------------------------------------------------------------------------
* Part 4. FE-QML panel VAR(1), N = 500, T = 6
* ---------------------------------------------------------------------------------------------
clear
set obs 500
gen id = _n
gen a1 = rnormal()
gen a2 = rnormal()
expand 57
bysort id: gen t = _n
xtset id t
gen u1 = 0
gen u2 = 0
gen e1 = rnormal()
gen e2 = 0.5 * e1 + rnormal()
forvalues s = 2/57 {
    quietly replace u1 = 0.5 * L.u1 + 0.2 * L.u2 + e1 if t == `s'
    quietly replace u2 = 0.1 * L.u1 + 0.4 * L.u2 + e2 if t == `s'
}
drop if t <= 50
replace t = t - 50
xtset id t
gen y1 = a1 + u1
gen y2 = a2 + u2

xtpvarqml y1 y2, irf(10) seed(5)
xtmivplot irf
xtmivplot irf, orthogonal
xtpvarqml y1 y2, vce(oim) irfreps(0) nolog
xtpvarqml y1, nolog
xtmivplot all

* ---------------------------------------------------------------------------------------------
* Part 5. Arellano-Bond employment data
* ---------------------------------------------------------------------------------------------
capture webuse abdata, clear
if (_rc == 0) {
    xtset id year
    xtmiv n
    xtmiv n, sets(3) vce(robust)
    xtmiv n L.w L.k, lags(2) sets(3) vce(bootstrap) reps(199) seed(1)
    xtmiv n, estimator(ahl)
    xtfdls n
    xtfdls n w k, tdemean
    xtpvarqml n w if year >= 1978 & year <= 1982, timeeffects irf(8) seed(1)
    xtmivcompare n, sets(1 2 3)
    xtmivplot compare
}
else display as text "abdata could not be downloaded: Part 5 skipped"
