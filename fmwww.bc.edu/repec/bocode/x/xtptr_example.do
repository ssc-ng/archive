*! xtptr_example.do  1.0.0  04dec2026
* Worked example for xtptr: every estimator, test, confidence set, postestimation
* command and graph type on the Hansen (1999) investment panel (565 firms, 1973-1987).
* Dr Merwan Roudane -- merwanroudane920@gmail.com -- github.com/merwanroudane
*
* Get the data with:  net get xtptr   (puts xtptr_invest.dta in the current folder)
* Running time: about 5 minutes on a laptop.

version 14.0
clear
set more off

use xtptr_invest, clear
xtset id year
gen double q1  = L.q
gen double q2  = q1^2
gen double q3  = q1^3
gen double d1  = L.debt
gen double qd1 = q1*d1
gen double c1  = L.cf

* ----------------------------------------------------------------------------
* 1. Hansen (1999): three thresholds, his transform, residual bootstrap.
*    The F statistics, thresholds and confidence sets match his Tables 2-3.
* ----------------------------------------------------------------------------
xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(3) trim(0.01 0.01 0.05) ///
    transform(hansen) reps(199) seed(12345)
estat regimes
test [Regime1]c1 = [Regime2]c1
xtptrplot all, name(hansen_dash)

* ----------------------------------------------------------------------------
* 2. Number of thresholds chosen by BIC (Gonzalo and Pitarakis 2002),
*    with a wild-cluster bootstrap and cluster-robust standard errors.
* ----------------------------------------------------------------------------
xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) select(bic) maxth(2) ///
    bootstrap(wildcluster) bweight(webb) reps(99) vce(cluster id) seed(1)
estat ic
xtptrplot ic boot

* ----------------------------------------------------------------------------
* 3. Sequential selection (Bai-Perron style) with a Mammen wild bootstrap
* ----------------------------------------------------------------------------
xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) select(seq) maxth(3) ///
    bootstrap(wild) bweight(mammen) reps(99) seed(5)

* ----------------------------------------------------------------------------
* 4. Confidence sets robust to heteroskedasticity (Hansen 2000, eta^2)
*    and the grid bootstrap of Hidalgo, Lee and Seo (2019)
* ----------------------------------------------------------------------------
xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(2) ci(lrhet) vce(robust) reps(0)
xtptrplot lr

xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(1) ci(gridboot) ///
    gbreps(99) gbpoints(8) reps(0) seed(3)
xtptrplot gridboot

* ----------------------------------------------------------------------------
* 5. Extra fixed effects with absorb() (here: year effects)
* ----------------------------------------------------------------------------
xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) absorb(year) reps(99) seed(2)

* ----------------------------------------------------------------------------
* 6. Unbalanced panel: drop 10% of observations at random
* ----------------------------------------------------------------------------
preserve
set seed 99
drop if runiform() < 0.10
xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(1) reps(99) seed(6)
restore

* ----------------------------------------------------------------------------
* 7. predict after the threshold model
* ----------------------------------------------------------------------------
xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(2) reps(0)
predict double xb_hat, xb
predict double u_hat, u
predict double e_hat, e
predict byte regime, regime
tab regime if e(sample)
summarize e_hat if e(sample)

* ----------------------------------------------------------------------------
* 8. Panel kink model (Zhang, Zhou and Jiang 2017; Hansen 2017):
*    sup-Wald and sup-F tests of no kink, bootstrap confidence interval for g
* ----------------------------------------------------------------------------
xtptr inv d1 c1, kink(q1) vce(robust) reps(199) seed(2) ci(boot)
xtptrplot all, name(kink_dash)

* ----------------------------------------------------------------------------
* 9. Continuity: kink against jump (research extension; see help xtptr_methods)
* ----------------------------------------------------------------------------
estat continuity, reps(99) seed(4)
return list
