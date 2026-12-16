* lpfrontier_example.do -- worked examples for the lpfrontier package
* Dr Merwan Roudane -- merwanroudane920@gmail.com -- https://github.com/merwanroudane
* Every command is run on real data (Stata example datasets) and on the simulation designs of its
* paper, where the true response is known, so that the output can be checked against the truth.
version 15.0
clear all
set more off

*==============================================================================
* 1. lpavg, lpgmm, lpdr on Lutkepohl's West German macro data
*==============================================================================
webuse lutkepohl2, clear
tsset qtr
lpavg dln_inv dln_inc dln_consump, response(dln_consump) impulse(dln_inc) horizon(8) lags(2) seed(1)
lpfrontierplot all, name(ex_lpavg)
lpgmm dln_inv dln_inc dln_consump, response(dln_consump) impulse(dln_inc) horizon(8) lags(2)
lpfrontierplot all, name(ex_lpgmm)
lpdr dln_consump dln_inc, horizon(4) blocks(4) delta(.01)

*==============================================================================
* 2. lpavg: Chen, Pesavento & Vonnak (2026), ARMA(1,1) design, rho = .5, alpha = .5
*    LP is unbiased, the AR(1) VAR is misspecified: the MSE weight moves towards LP
*==============================================================================
clear
set seed 2605
set obs 440
gen t = _n
tsset t
gen double e = rnormal()
gen double y = e
replace y = .5 * y[_n-1] + e + .5 * e[_n-1] if _n > 1
drop if t <= 200
lpavg y, response(y) impulse(y) horizon(8) lags(1) seed(11)

*==============================================================================
* 3. lpdr: Goncalves et al. (2026), sign model (sec. 7.1) and state model (sec. 7.2)
*==============================================================================
mata:
void lpf_sim_sign(real scalar n, real scalar burn)
{
    real colvector e1, e2, x, y
    real scalar t
    e1 = rt(n + burn, 1, 10) * sqrt(.8)
    e2 = rt(n + burn, 1, 10) * sqrt(.8)
    x = J(n + burn, 1, 0)
    y = J(n + burn, 1, 0)
    for (t = 2; t <= n + burn; t = t + 1) {
        x[t] = .3 * x[t - 1] + .3 * y[t - 1] + e1[t]
        y[t] = .5 * x[t] + .3 * x[t - 1] + .5 * y[t - 1] - .4 * max((x[t], 0)) - .3 * max((x[t - 1], 0)) + e2[t]
    }
    st_store(., st_addvar("double", "x"), x[(burn + 1)::(n + burn)])
    st_store(., st_addvar("double", "y"), y[(burn + 1)::(n + burn)])
}
void lpf_sim_state(real scalar n, real scalar burn)
{
    real colvector e1, e2, x, y
    real scalar t, s
    e1 = rt(n + burn, 1, 10) * sqrt(.8)
    e2 = rt(n + burn, 1, 10) * sqrt(.8)
    x = J(n + burn, 1, 0)
    y = J(n + burn, 1, 0)
    for (t = 2; t <= n + burn; t = t + 1) {
        s = (y[t - 1] > 0)
        x[t] = .3 * x[t - 1] - .1 * y[t - 1] + e1[t]
        y[t] = (2.5 * s + 3.5 * (1 - s)) * x[t] + (.9 * s - .1 * (1 - s)) * y[t - 1] + e2[t]
    }
    st_store(., st_addvar("double", "x"), x[(burn + 1)::(n + burn)])
    st_store(., st_addvar("double", "y"), y[(burn + 1)::(n + burn)])
}
end
clear
set seed 2606
set obs 2000
gen t = _n
tsset t
mata: lpf_sim_sign(2000, 500)
* true average responses to delta = 1 (counterfactual simulation, 200,000 draws)
display "truth h=0..3: 0.302 0.440 0.387 0.318"
lpdr y x, horizon(6) blocks(20)
lpfrontierplot irf, name(ex_lpdr)
clear
set obs 2000
gen t = _n
tsset t
mata: lpf_sim_state(2000, 500)
gen byte S = L.y > 0 if !missing(L.y)
* truth at h = 0: 2.5 in expansions (S = 1), 3.5 in recessions (S = 0)
lpdr y x, horizon(8) blocks(10) state(S)
lpfrontierplot all, name(ex_lpdr_state)

*==============================================================================
* 4. xtlpcd: Ugarte-Ruiz (2026) design, rho_y = rho_s = .8, beta = 1, N = 100, T = 50
*    truth b_h = sum_{i=0}^{h} .8^(h-i) .8^i = (h+1) .8^h
*==============================================================================
clear
set seed 2609
set obs 100
gen id = _n
expand 100
bysort id: gen t = _n
xtset id t
gen double s = sqrt(20 * (1 - .8^2)) * rnormal()
by id: replace s = .8 * s[_n-1] + sqrt(20 * (1 - .8^2)) * rnormal() if _n > 1
by id: egen double sbar = mean(s)
summarize s, meanonly
gen double u = 10 * (1 - .8) * (1 + sbar - r(mean))
gen double y = 0
by id: replace y = .8 * y[_n-1] + s + u + rnormal() if _n > 1
drop if t <= 50
replace t = t - 50
xtset id t
forvalues h = 0/9 {
    display "truth h=`h': " %6.3f (`h' + 1) * .8^`h'
}
xtlpcd y s, horizon(9) estimators(all)
lpfrontierplot all, name(ex_xtlpcd)
xtlpcd y s, horizon(9) estimators(cmols fe) vce(dk)

* real panel data
webuse grunfeld, clear
xtlpcd invest mvalue, horizon(6) estimators(cmols cmfe1 fe spj)

*==============================================================================
* 5. xtmrlp: Tao (2026) DGP 5, truth (theta rho^h, 0) = (-.6 x .5^h, 0)
*    balanced panel, then unequal consecutive histories (block design)
*==============================================================================
clear
set seed 2611
set obs 200
gen id = _n
gen double sig = .5 + runiform()
gen double la = .5 + runiform()
expand 170
bysort id: gen t = _n
xtset id t
gen double v = sig * rnormal()
by id: replace v = .5 * v[_n-1] + sqrt(1 - .5^2) * sig * rnormal() if _n > 1
sort t id
by t: gen double fz = rnormal() if _n == 1
by t: replace fz = fz[1]
sort id t
gen double f = fz
by id: replace f = .5 * f[_n-1] + fz if _n > 1
by id: gen double etay = rnormal() if _n == 1
by id: replace etay = etay[1]
by id: gen double etad = rnormal() if _n == 1
by id: replace etad = etad[1]
by id: gen double etaa = rnormal() if _n == 1
by id: replace etaa = etaa[1]
gen double y = etay - .6 * v + sig * rnormal()
gen double d = etad + v
gen double a = etaa + la * f + sig * rnormal()
drop if t <= 50
replace t = t - 50
xtset id t
display "truth on d: h=0 -0.600  h=1 -0.300  h=4 -0.0375 ; on L.d: 0"
xtmrlp y d, aux(a) horizon(0 1 4)
replace y = . if id <= 100 & t > 80
replace d = . if id <= 100 & t > 80
replace y = . if id > 100 & t <= 40
replace d = . if id > 100 & t <= 40
xtmrlp y d, aux(a) horizon(0(1)6)
lpfrontierplot irf, name(ex_xtmrlp)
