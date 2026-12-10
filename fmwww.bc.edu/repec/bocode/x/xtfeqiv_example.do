*! xtfeqiv_example.do  1.0.0  02dec2026
*  Self-test / worked example for xtfeqiv and xtfeqivplot
*  Author: Dr Merwan Roudane (merwanroudane920@gmail.com)
*
*  Data: the Monte Carlo design of Arellano, Higgins & Weidner (2026, eq. 21)
*     y = 100 (alpha + x + (1 + 0.5 x) eps),  x = 0.3 alpha + z + rho eps,
*     z = 0.3 alpha + chi2(3),  alpha ~ U[0,1] (group effect),  eps ~ N(0,1)
*  true coefficient theta(tau) = 100 + 50 Phi^-1(tau), varying with tau,
*  so the fixed-effects estimator has a 1/T incidental-parameter bias.
*  Exercises:
*    1. FE-QR with modified Jackknife (MJ), JK and SPJ, several quantiles
*    2. equivariance: adding group effects does not change the slope
*    3. no bias when theta does not depend on tau (Section 3.4)
*    4. quantile IV with fixed effects and an exogenous control
*    5. Wald test on the posted MJ estimator
*    6. bias-variance profile in S
*    7. unbalanced panel
*    8. all graphs + dashboard, exported to PNG
*  Run after  net install xtfeqiv  (or  do xtfeqiv.ado  and  do xtfeqivplot.ado)

clear
set more off
set seed 20261202

local N 300
local T 20
set obs `=`N'*`T''
gen long school = ceil(_n/`T')
gen int  pupil  = _n - (school-1)*`T'
xtset school pupil

bysort school (pupil): gen double alpha = runiform() if _n == 1
bysort school (pupil): replace alpha = alpha[1]
sort school pupil
gen double eps = rnormal()
gen double z   = 0.3*alpha + rchi2(3)
gen double w   = rnormal()
gen double x   = 0.3*alpha + z
gen double y   = 100*(alpha + x + (1 + 0.5*x)*eps) + 10*w
gen double xe  = 0.3*alpha + z + 0.5*eps
gen double ye  = 100*(alpha + xe + (1 + 0.5*xe)*eps) + 10*w
label var y  "outcome (exogenous design)"
label var ye "outcome (endogenous design)"

* ---------------------------------------------------------------------
* 1. FE-QR with all corrections
* ---------------------------------------------------------------------
xtfeqiv y x w, quantile(20 50 70) jk
foreach tau in 20 50 70 {
    di as txt "tau = 0.`tau': true theta = " as res %8.3f 100 + 50*invnormal(`tau'/100)
}
matrix list e(diag)

* ---------------------------------------------------------------------
* 2. equivariance: group shifts leave the slope unchanged
* ---------------------------------------------------------------------
quietly xtfeqiv y x w, quantile(20) nolog
local b1 = e(b_fe)[1,1]
gen double yshift = y + 500*school
quietly xtfeqiv yshift x w, quantile(20) nolog
di as txt "FE slope: " as res %12.6f `b1' as txt "   with group shifts: " as res %12.6f e(b_fe)[1,1]
assert abs(`b1' - e(b_fe)[1,1]) < 1e-4

* ---------------------------------------------------------------------
* 3. constant theta(tau): no incidental-parameter bias (Section 3.4)
* ---------------------------------------------------------------------
gen double yc = 100*alpha + 50*x + 30*eps
xtfeqiv yc x, quantile(20) nolog
di as txt "true slope 50; FE = " as res %8.3f e(b_fe)[1,1] as txt "   MJ = " as res %8.3f e(b_mj)[1,1]

* ---------------------------------------------------------------------
* 4. quantile IV with fixed effects (x endogenous, z instrument, w exogenous)
* ---------------------------------------------------------------------
xtfeqiv ye w (xe = z), quantile(20 50 70) nolog
matrix list e(b_qr)
di as txt "FE-QR ignoring endogeneity is inconsistent (paper Table 2: bias 25-30)"

* ---------------------------------------------------------------------
* 5. tests on the posted modified-Jackknife estimator
* ---------------------------------------------------------------------
xtfeqiv ye w (xe = z), quantile(50) nolog notable
test xe = 100
lincom xe - 100

* ---------------------------------------------------------------------
* 6. bias-variance tradeoff in S
* ---------------------------------------------------------------------
xtfeqiv y x, quantile(20) jk sprofile nolog notable
matrix list e(m2curve)
xtfeqivplot sprofile tradeoff weights, name(s20)

* ---------------------------------------------------------------------
* 7. unbalanced panel (schools of different sizes)
* ---------------------------------------------------------------------
preserve
drop if runiform() < 0.35
xtfeqiv y x w, quantile(30 70) nolog
restore

* ---------------------------------------------------------------------
* 8. all graphs for the quantile IV model, exported to PNG
* ---------------------------------------------------------------------
xtfeqiv ye w (xe = z), quantile(10 30 50 70 90) jk nolog notable
xtfeqivplot all, export(xtfeqiv_fig) width(1600)
graph display xfq_dashboard

* replay
xtfeqiv
