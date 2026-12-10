* xtpstr_example.do -- worked example and self-test for the xtpstr package
* Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
* Part A: simulated PSTR with known parameters (design of Section 4 of the paper)
* Part B: Hansen (1999) investment data, the full modelling cycle
clear
set more off
set seed 20261202

* ---------------------------------------------------------------- Part A
* y_it = mu_i + b0'x_it + b1'x_it g(q_it; gamma = 4, c = 3.5) + u_it
* with b0 = (1, 1), b1 = (0.7, 0.7); x and q from a VAR(1) as in eq. (18)
local N 200
local T 10
set obs `N'
gen long id = _n
gen double mu = 10 * rnormal()
expand `T'
bysort id: gen int t = _n
xtset id t
matrix C = (0.3, 0.1, 0.1 \ 0.1, 0.3, 0.1 \ 0.1, 0.1, 0.3)
drawnorm e1 e2 e3, cov(C)
gen double x1 = 0.2 / (1 - 0.5) + e1 if t == 1
gen double x2 = 0.2 / (1 - 0.4) + e2 if t == 1
gen double q = 2.45 / (1 - 0.3) + e3 if t == 1
bysort id (t): replace x1 = 0.2 + 0.5 * x1[_n - 1] + e1 if t > 1
bysort id (t): replace x2 = 0.2 + 0.4 * x2[_n - 1] + e2 if t > 1
bysort id (t): replace q = 2.45 + 0.3 * q[_n - 1] + e3 if t > 1
gen double gtrue = invlogit(4 * (q - 3.5))
gen double y = mu + x1 + x2 + 0.7 * (x1 + x2) * gtrue + rnormal()

* specification: q should be selected and m = 1
xtpstrtest y x1 x2, threshold(q x1) wcb(99) seed(1)
* estimation: truth gamma = 4, c = 3.5, beta0 = (1, 1), beta0 + beta1 = (1.7, 1.7)
xtpstr y x1 x2, threshold(q)
di as txt "truth: gamma = 4, c = 3.5;  estimates: gamma = " %6.3f e(gamma) ", c = " %6.3f e(c1)
lincom [Linear]x1 + [Nonlinear]x1
* evaluation: H0 true for both tests
estat constancy, wcb(99) seed(2)
estat remaining, wcb(99) seed(3)
xtpstrplot transition coef

* ---------------------------------------------------------------- Part A2 (v1.1)
* diagnostics of the estimated model: common transition across regressors
* (Demetrescu, Leppin and Reitz 2021), serial correlation, cross-section dependence
estat homtrans
estat serial
estat csd

* exponential PSTR: y = mu + x1 + x2 + (x1 + x2) [1 - exp(-2 (q - 3.5)^2)] + u
gen double ye = mu + x1 + x2 + (x1 + x2) * (1 - exp(-2 * (q - 3.5)^2)) + rnormal()
* Escribano-Jorda choice of the form; centre q first (the rule is not shift-invariant)
summarize q, meanonly
gen double qc = q - r(mean)
xtpstrtest ye x1 x2, threshold(qc) ej
xtpstr ye x1 x2, threshold(q) form(exponential)
di as txt "truth: gamma = 2, c = 3.5;  estimates: gamma = " %6.3f e(gamma) ", c = " %6.3f e(c1)
xtpstrplot transition coef

* additive PSTR with two transitions in q: the effect of x1 rises at c = 2.8 and
* falls back at c = 4.2 (truth b1 = 1.5, b2 = -1.5)
gen double y2 = mu + x1 + 1.5 * x1 * invlogit(6 * (q - 2.8)) - 1.5 * x1 * invlogit(6 * (q - 4.2)) + rnormal()
xtpstr y2 x1, threshold(q)
estat remaining
xtpstr y2 x1, threshold(q) transitions(2)
di as txt "truth: c = 2.8, 4.2;  estimates: c = " %6.3f e(c1) ", " %6.3f e(c1_2)
estat remaining
xtpstrplot transition coef
xtpstrplot profile, transition(2)

* ---------------------------------------------------------------- Part B
use xtpstr_hansen99, clear
xtset cusip year
* 1. specification
xtpstrtest inva vala debta cfa sales, threshold(vala debta cfa sales) timefe graph
* 2. estimation
xtpstr inva vala debta cfa sales, threshold(vala) timefe
* 3. evaluation
estat constancy
estat remaining
* 4. interpretation
estat transition
estat elasticity
xtpstrplot all
xtpstrplot heatmap
* 5. reproduce the R package PSTR at its vignette point
xtpstr inva vala debta cfa sales, threshold(vala) timefe from(0.63002146351639 -1.35594952030849e-06) fixed
