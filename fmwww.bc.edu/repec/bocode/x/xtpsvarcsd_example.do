*! xtpsvarcsd_example 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
* Runs every subcommand of xtpsvarcsd on simulated data with known parameters.
* True average coefficients: y1 = .5 L.y1 + .1 L.y2,  y2 = .2 L.y1 + .4 L.y2
* True impact matrix: B = (1, 0 \ .4, .8)
* Takes a few minutes. Draws and replications are small: raise them in real work.

version 14.0
clear
set more off
set seed 101

* ---------------------------------------------------------------- data
local N 12
local T 80
set obs `=`T' + 50'
generate t = _n - 50
generate f1 = rnormal()                         // common shocks, one draw a period
generate f2 = rnormal()
expand `N'
bysort t: generate id = _n
xtset id t
foreach v in l a11 a12 a21 a22 x {
    bysort id (t): generate `v' = runiform() if _n == 1
    bysort id (t): replace `v' = `v'[1]
}
replace l = .3 + .5 * l                         // loading of the unit
replace a11 = .5 + .1 * (a11 - .5)              // slopes differ a little over units
replace a12 = .1 + .1 * (a12 - .5)
replace a21 = .2 + .1 * (a21 - .5)
replace a22 = .4 + .1 * (a22 - .5)
generate e1 = l * f1 + sqrt(1 - l^2) * rnormal()    // structural shocks, variance 1
generate e2 = l * f2 + sqrt(1 - l^2) * rnormal()
generate z = .7 * e1 + rnormal()                    // external instrument for shock 1
generate y1 = 0
generate y2 = 0
sort id t
forvalues s = -48/`T' {
    quietly replace y1 = a11 * L.y1 + a12 * L.y2 + e1 if t == `s'
    quietly replace y2 = a21 * L.y1 + a22 * L.y2 + .4 * e1 + .8 * e2 if t == `s'
}
keep if t > 0
label variable y1 "Output"
label variable y2 "Prices"
xtset id t

* ---------------------------------------------------------------- before estimation
xtpsvarcsd csd y1 y2                            // first: is there dependence?
xtpsvarcsd lagsel y1 y2, maxlag(4)
xtpsvarcsd factors y1 y2, kmax(5)

* ---------------------------------------------------------------- Huang (2008)
xtpsvarcsd fmvar y1 y2, method(aug) irftable
xtpsvarcsd plot irf
xtpsvarcsd plot coef
xtpsvarcsd plot factors
xtpsvarcsd plot ic

* ---------------------------------------------------------------- Rebucci (2010)
xtpsvarcsd pool y1 y2                           // warns: the units are dependent

* ---------------------------------------------------------------- Pedroni (2013)
xtpsvarcsd svar y1 y2, ident(short) step(10) covariates(x)
xtpsvarcsd plot irf, component(all)
xtpsvarcsd plot fevd
xtpsvarcsd plot lambda
xtpsvarcsd plot shocks
xtpsvarcsd plot fitted
xtpsvarcsd table fevd

* ---------------------------------------------------------------- Empting et al. (2026)
xtpsvarcsd proxy y1 y2, proxies(z) reps(100) step(10) seed(1)
xtpsvarcsd plot irf, unitlines
xtpsvarcsd proxy y1 y2, cholesky reps(100) step(10) seed(1) nodots
xtpsvarcsd plot fevd

* ---------------------------------------------------------------- Nazlioglu and Karul (2024)
xtpsvarcsd causality y1 y2
xtpsvarcsd causality y1 y2, method(panicca)

* ---------------------------------------------------------------- Gilhooly et al. (2012)
preserve
keep if t > 60                                  // a short panel, T = 20
xtpsvarcsd hbayes y1 y2, draws(1000) burn(500) thin(2) step(10) hdecomp seed(1)
xtpsvarcsd plot irf
xtpsvarcsd plot hd
xtpsvarcsd plot chain
restore

* ---------------------------------------------------------------- few units, one system
keep if id <= 3
xtpsvarcsd s4 y1 y2, draws(1000) burn(500) thin(2) step(8) shockunit(1) seed(1)
xtpsvarcsd plot prob
xtpsvarcsd plot irf, shocks(1)
* bprior(.01 .001): nearly flat prior on the variance of the changes in theta.
* The default of the paper, G(5,.5), dominates in short samples; compare the log ML.
xtpsvarcsd index y1 y2, bprior(.01 .001) draws(1000) burn(500) thin(2) step(8) shockunit(1) holdout(4) seed(1)
xtpsvarcsd plot theta
xtpsvarcsd plot forecast
xtpsvarcsd tvp y1 y2, draws(1000) burn(500) thin(2) step(8) shockunit(1) holdout(4) seed(1)
xtpsvarcsd plot forecast
xtpsvarcsd plot turning
