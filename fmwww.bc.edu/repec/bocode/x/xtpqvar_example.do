* xtpqvar_example.do -- worked session with a simulated panel QVAR
* Dr Merwan Roudane (merwanroudane920@gmail.com)
*
* DGP (location-scale QVAR with known quantile coefficients), units i = 1..30
*   x_it = 0.1 + 0.6 x_i,t-1 + 0.2 eta_it,                       eta ~ U(0,1)
*   y_it = 0.3 + b_i y_i,t-1 - 0.5 x_i,t-1 + (0.5 + x_i,t-1) eps_it, eps ~ N(0,1)
* so that, with z = invnormal(tau),
*   Q_tau(y | past) = (0.3 + 0.5 z) + b_i L.y + (-0.5 + z) L.x
*   Q_tau(x | past) = (0.1 + 0.2 tau) + 0.6 L.x
* x raises the spread of y: a rise in x lowers the lower tail of y and
* raises its upper tail. b_i = 0.4 + 0.1 u_i is heterogeneous across units.

clear
set more off
set seed 20261220
set obs 30
gen id = _n
gen u = runiform(-1, 1)
gen bi = 0.4 + 0.1*u
gen size = rnormal()
expand 250
bysort id: gen t = _n
gen x = 0.25 if t == 1
gen y = 0 if t == 1
gen eta = runiform()
gen eps = rnormal()
sort id t
qui by id: replace x = 0.1 + 0.6*x[_n-1] + 0.2*eta if t > 1
qui by id: replace y = 0.3 + bi*y[_n-1] - 0.5*x[_n-1] + (0.5 + x[_n-1])*eps if t > 1
drop if t <= 50
replace t = t - 50
xtset id t

* true quantile coefficients of the y equation
qui summarize bi
foreach q in 0.1 0.5 0.9 {
    di as text "truth tau = `q':  _cons " %7.4f 0.3+0.5*invnormal(`q') ///
       "   L1_x " %7.4f -0.5+invnormal(`q') "   L1_y (mean) " %7.4f r(mean)
}

* 1. lag order
xtpqvar lagselect x y, maxlag(3)

* 2. mean-group panel QVAR
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9)

* 3. diagnostics
xtpqvar test cd
xtpqvar test homogeneity
xtpqvar test equality, quantiles(0.1 0.9)

* 4. quantile impulse responses: median shock to x, lower tail of y
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12)
xtpqvarplot irf units, response(y)

* 5. which units react more? (second stage of Beutel et al. 2025)
xtpqvar heterog u size, response(y) horizon(3)

* 6. structural identification of Chavleishvili and Manganelli (2024)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12) ident(cm)

* 7. median group
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(mdg) reps(200) seed(1)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12) seed(2)

* 8. coefficients across quantiles
xtpqvar estimate x y, lags(1) quantiles(0.1(0.1)0.9) notable
xtpqvarplot coef, equation(y)

* 9. pooled fixed effects with split-panel jackknife
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(fe) biascorr(spj)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12)
xtpqvarplot irf, response(y)

* 10. one unit: the single-country QVAR with delta-method bands
xtpqvar estimate x y if id == 1, lags(1) quantiles(0.1 0.5 0.9) form(recursive)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12) ident(cmlr)

* 11. forecasts and a stress test for unit 5 (Chavleishvili and Manganelli 2024)
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) notable
xtpqvar forecast, unit(5) horizon(8) density reps(1000) seed(3)
matrix S = J(4, 1, 0.9), J(4, 1, 0.1)
xtpqvar forecast, unit(5) horizon(8) scenario(S)
xtpqvarplot fan, title("Stress test: high x, low y for four periods")

* ------------------------------------------------------------------
* Common factors and common shocks. A location-shift panel QVAR plus a
* factor f_t (drawn once per period) with unit loadings lam_i (drawn once
* per unit) in both equations:
*   x_it = 0.5 x_i,t-1 + lam_i f_t + eta_it
*   y_it = 0.4 y_i,t-1 - 0.5 x_i,t-1 + lam_i f_t + eps_it,  eta, eps ~ N(0,1)
* True slopes of the y equation at every quantile: L1_x = -0.5, L1_y = 0.4.
* The factor biases mean group and one-way FE; CCE removes it.
* ------------------------------------------------------------------
clear
set seed 20261221
set obs 250
gen t = _n
gen f = rnormal()
expand 30
bysort t: gen id = _n
gen lam = 0.5 + runiform() if t == 1
bysort id (t): replace lam = lam[1]
gen x = 0 if t == 1
gen y = 0 if t == 1
gen eta = rnormal()
gen eps = rnormal()
sort id t
qui by id: replace x = 0.5*x[_n-1] + lam*f + eta if t > 1
qui by id: replace y = 0.4*y[_n-1] - 0.5*x[_n-1] + lam*f + eps if t > 1
drop if t <= 50
replace t = t - 50
xtset id t

* 12. the CD test on mean-group residuals detects the factor
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) notable
xtpqvar test cd

* 13. quantile CCE mean group (Harding, Lamarche and Pesaran 2020)
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(cce)
xtpqvar test homogeneity
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12)

* 14. two-way fixed effects (Chiang, Galvao, Wei and Wu 2026) with jackknife
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(twfe) biascorr(spj) seed(4)

* 15. pooled FE with common-shock robust standard errors (Chiang, Galvao and Wei 2026)
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(fe) vce(cs)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12)

* 16. interactive effects (Chen, Shin and Zheng 2023): the number of factors
*     is chosen by the Bai-Ng (2002) criterion; L1_x should be near -0.5
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(ife)
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(ife) factors(1) biascorr(spj)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12)
xtpqvarplot irf, response(y)

* ------------------------------------------------------------------
* Bayesian and non-crossing fits, back on a location-scale panel
* (the first DGP, 12 units): x widens the spread of y.
* ------------------------------------------------------------------
clear
set seed 20261222
set obs 12
gen id = _n
gen bi = 0.4 + 0.1*runiform(-1, 1)
expand 200
bysort id: gen t = _n
gen x = 0.25 if t == 1
gen y = 0 if t == 1
gen eta = runiform()
gen eps = rnormal()
sort id t
qui by id: replace x = 0.1 + 0.6*x[_n-1] + 0.2*eta if t > 1
qui by id: replace y = 0.3 + bi*y[_n-1] - 0.5*x[_n-1] + (0.5 + x[_n-1])*eps if t > 1
drop if t <= 50
replace t = t - 50
xtset id t

* 17. non-crossing QVAR (Ando, Hoshino and Tsay 2026), mean group over units
xtpqvar estimate x y, lags(1) quantiles(0.1(0.1)0.9) method(sqvar) notable
xtpqvarplot coef, equation(y)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12)

* 18. Bayesian QVAR (Kozumi-Kobayashi sampler, BSQVAR prior), mean group
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) method(bayes) draws(2000) burn(1000) seed(5)

* 19. one unit, Bayesian: QIRF and forecast bands are posterior percentiles
xtpqvar estimate x y if id == 2, lags(1) quantiles(0.1 0.5 0.9) form(recursive) method(bayes) draws(4000) burn(2000) seed(6)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(8) ident(cm)
xtpqvar forecast, unit(2) horizon(6) theta(0.1 0.1)

* ------------------------------------------------------------------
* Granger causality, variance decomposition, local projections,
* bootstrap and the heterogeneity chart (same 12-unit panel)
* ------------------------------------------------------------------
gen u = runiform(-1, 1) if t == 1
bysort id (t): replace u = u[1]

* 20. x Granger-causes the tails of y (L1_x = -0.5 + z_tau), y does not cause x
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) notable
xtpqvar test granger

* 21. pseudo forecast error variance decomposition (Schueler 2020)
xtpqvar fevd, theta(0.5 0.1) horizon(8) unit(2)

* 22. local-projection QIRF (Montes-Rojas 2019, eqs. 7-8)
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(8) lp
xtpqvarplot irf, response(y)

* 23. heterogeneity: which units react more, drawn
xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(8) notable
xtpqvar heterog u bi, response(y) horizon(3)
xtpqvarplot heterog

* 24. pooled FE with the random-weighted bootstrap (Galvao, Parker and Xiao 2024)
xtpqvar estimate x y, lags(1) quantiles(0.1 0.5 0.9) estimator(fe) vce(boot) reps(199) seed(8)
