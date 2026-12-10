*! xttwfeqr_example.do  1.0.0  01dec2026
*  Self-test / worked example for xttwfeqr
*  Author: Dr Merwan Roudane (merwanroudane920@gmail.com)
*
*  Simulates a heterogeneous two-way panel in the spirit of design SC of
*  Chiang, Galvao, Wei & Wu (2026, Sec. 5), WITH nonzero individual and
*  time effects, and exercises every code path of xttwfeqr:
*    1. single quantile, default ABC posting, all three estimators displayed
*    2. equivariance: the slope does not change when the effects are removed
*    3. cross-check of the FE slope against Stata's qreg with dummies
*    4. several quantiles + journal-style graphs
*    5. SPJ posted, averaged over several random splits, Wald test with V_J
*    6. one-way (individual effects) special case, clustered variance
*    7. bandwidth sensitivity (hscale/gscale) and the common bandwidth
*    8. generate(): residuals and fitted effects
*    9. replay
*  Run after installing (net install) or after:  do xttwfeqr.ado

clear
set more off
set seed 20261201

* ---------------------------------------------------------------------
*  Data: N = 60 individuals, T = 60 periods, true slope beta0 = 1
* ---------------------------------------------------------------------
local N 60
local T 60
local tau0 0.25
set obs `=`N'*`T''
gen long id = ceil(_n/`T')
gen int  t  = _n - (id-1)*`T'
xtset id t

* two individual types with errors skewed in opposite directions (design SC)
gen byte  type = cond(id <= `N'/2, 1, 2)
gen double s   = cond(type == 1, 1, -1)
gen double k   = cond(type == 1, 1, 2)

* individual effects correlated with the regressor level (fixed effects)
bysort id (t): gen double alpha0 = rnormal() if _n == 1
bysort id (t): replace alpha0 = alpha0[1]
* COMMON time effects: drawn once per period and shared by all individuals
bysort t (id): gen double gamma0 = 0.5*rnormal() if _n == 1
bysort t (id): replace gamma0 = gamma0[1]
sort id t

gen double x  = 2*runiform() + 0.5*alpha0
gen double qq = cond(s == 1, invchi2(3, `tau0'), invchi2(3, 1 - `tau0'))
gen double eps = s*k*(1 + (x - 0.5*alpha0))*(rchi2(3) - qq)
gen double y  = alpha0 + gamma0 + 1*x + eps
gen double y0 = 1*x + eps
label var y "outcome"
label var x "regressor"

* ---------------------------------------------------------------------
* 1. single quantile: FE, ABC (posted) and SPJ with V_J
* ---------------------------------------------------------------------
xttwfeqr y x, quantile(`tau0') seed(7)
local bfe = e(b_fe)[1,1]
di as txt "true beta0 = 1;  FE = " as res %8.5f `bfe' ///
   as txt ", ABC = " as res %8.5f e(b_abc)[1,1] as txt ", SPJ = " as res %8.5f e(b_spj)[1,1]

* ---------------------------------------------------------------------
* 2. equivariance (Sec 2.1): same slope without the additive effects
* ---------------------------------------------------------------------
quietly xttwfeqr y0 x, quantile(`tau0') seed(7) nolog
di as txt "slope with effects = " as res %10.7f `bfe' ///
   as txt "   without effects = " as res %10.7f e(b_fe)[1,1]
assert abs(`bfe' - e(b_fe)[1,1]) < 1e-4

* ---------------------------------------------------------------------
* 3. cross-check against qreg with N + T-1 dummies (Sec 4.3)
* ---------------------------------------------------------------------
capture quietly qreg y x i.id i.t, quantile(`tau0') iterate(5000) vce(iid)
if (_rc == 0) {
    di as txt "qreg slope = " as res %10.7f _b[x] as txt "   xttwfeqr FE = " as res %10.7f `bfe'
}
else {
    di as txt "(qreg with dummies did not converge; the R quantreg cross-check is"
    di as txt " documented in help xttwfeqr methods)"
}

* ---------------------------------------------------------------------
* 4. a grid of quantiles with the full set of graphs
* ---------------------------------------------------------------------
gen double z = rnormal()
replace y = y + 0.5*z
xttwfeqr y x z, quantile(10 25 50 75 90) seed(7) nolog
matrix list e(biasT)
matrix list e(biasN)
* every graph + dashboard (named xtq_coef, xtq_bias, xtq_compare, xtq_spj,
* xtq_effects, xtq_density, xtq_dashboard), exported to PNG
xttwfeqrplot all, export(xttwfeqr_fig) width(1600)
* individual plot types
xttwfeqrplot coef bias, variables(x) name(fig)
xttwfeqrplot spj effects density, quantile(25) name(fig25)
graph display xtq_dashboard

* ---------------------------------------------------------------------
* 5. post SPJ, average over 5 random individual splits, Wald test with V_J
* ---------------------------------------------------------------------
xttwfeqr y x z, quantile(`tau0') estimator(spj) splits(5) seed(7) nolog
test x = 1
lincom x - 1

* ---------------------------------------------------------------------
* SPJ anatomy for this fit, averaged over 5 random individual splits
xttwfeqrplot spj compare, name(spj5)

* ---------------------------------------------------------------------
* 6. one-way model (individual effects only) with clustered variance
*    (Chiang & Wu 2026; time effects are then omitted from the model)
* ---------------------------------------------------------------------
xttwfeqr y0 x, quantile(`tau0') effects(individual) vce(cluster) nolog

* ---------------------------------------------------------------------
* 7. bandwidth sensitivity (paper Sec 5 multiplies pi_a, pi_c by 2/3, 3/2)
* ---------------------------------------------------------------------
foreach hs in 0.6667 1 1.5 {
    quietly xttwfeqr y x, quantile(`tau0') hscale(`hs') seed(7) nolog
    di as txt "hscale = " %6.4f `hs' "   ABC = " as res %8.5f e(b_abc)[1,1] ///
       as txt "  se = " as res %8.5f sqrt(e(V_abc)[1,1])
}
quietly xttwfeqr y x, quantile(`tau0') bwidth(common) seed(7) nolog
di as txt "common bandwidth h = " as res %6.4f e(bw) as txt "   ABC = " as res %8.5f e(b_abc)[1,1] ///
   as txt "  se = " as res %8.5f sqrt(e(V_abc)[1,1]) as txt "  (paper: performs poorly)"

* ---------------------------------------------------------------------
* 8. residuals and fitted effects
* ---------------------------------------------------------------------
xttwfeqr y x, quantile(`tau0') generate(fit) seed(7) nolog notable
summarize fit_res fit_alpha fit_gamma
correlate fit_alpha alpha0
correlate fit_gamma gamma0
* share of nonpositive residuals is tau (subgradient condition)
count if fit_res <= 1e-8
di as txt "share of residuals <= 0 = " as res %6.4f r(N)/_N as txt "  (tau = `tau0')"

* ---------------------------------------------------------------------
* 9. replay
* ---------------------------------------------------------------------
xttwfeqr
ereturn list
