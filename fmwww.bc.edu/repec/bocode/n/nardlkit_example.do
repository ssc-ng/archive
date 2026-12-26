* nardlkit: a tour on simulated data. About three minutes; raise the bootstrap
* replications to 999 or more for real work.
* Author: Dr Merwan Roudane, merwanroudane920@gmail.com
version 14.0
clear
set more off

* 1. A series that is asymmetric by construction: long run 0.5 and 1
nardlkit simulate, design(syg) obs(200) seed(3) clear
generate byte crisis = inrange(t, 80, 90)
generate byte quarter = mod(t, 4) + 1

* 2. Estimation
nardlkit y, asymmetric(x)
nardlkit diagnostics
nardlkit lags, top(3)

* 3. One step against two steps
nardlkit y, asymmetric(x) vce(hac) compare
nardlkitplot steps, bootstrap(199) seed(1)

* 4. Dummies and seasonal terms
nardlkit y, asymmetric(x) fixed(crisis i.quarter)
nardlkit bounds, reps(5000) bootstrap(199) seed(1)

* 5. Levels relation and symmetry
nardlkit y, asymmetric(x)
nardlkit unitroot
nardlkit bounds, reps(5000) bootstrap(199) seed(1)
nardlkit symmetry, bootstrap(199) seed(1)
nardlkit symmetry, bootstrap(199) method(syg) seed(1)
nardlkit compare
nardlkit robust

* 6. Adjustment, contributions, stability
nardlkit multipliers, bootstrap(199) seed(1)
nardlkit speed, bootstrap(199) seed(1)
nardlkit decompose, generate(c_)
nardlkit rolling, step(5)
nardlkit adjustment, bootstrap(199) seed(1)
nardlkit causality
nardlkit regimes
nardlkit threshold, bootstrap(99) seed(1)

* 7. Graphs
nardlkitplot all, bootstrap(199) seed(1)
nardlkitplot threshold adjustment regimes, name(more)
nardlkitplot speed robust rolling symmetry bounds lags cusum fit ect, bootstrap(199) seed(1)

* 8. Prediction
predict double ehat, residuals
predict double gap, ect

* 9. Standard errors: robust, Newey-West, bootstrap
nardlkit y, asymmetric(x) vce(robust)
nardlkit y, asymmetric(x) vce(newey 4)
nardlkit y, asymmetric(x) vce(bootstrap, reps(199) seed(1))

* 10. Several decomposed variables: joint tests and one test for each
set seed 7
generate double z = sum(rnormal())
generate double w = sum(rnormal())
generate double y2 = y + .6 * z + .3 * w + rnormal()
nardlkit y2, asymmetric(x z w)
nardlkit symmetry, bootstrap(99) method(syg) seed(1)
nardlkit robust, variable(z)
nardlkitplot multipliers, variable(all) bootstrap(99) seed(1)

* 11. A false asymmetry: symmetric data, stationary x, drift in y
nardlkit simulate, design(gse) obs(343) seed(3) clear
nardlkit y z, asymmetric(x)
nardlkit symmetry
nardlkit drift
nardlkit protocol, bootstrap(199) reps(2000) gridreps(49) seed(1)
nardlkit innov, bootstrap(199) seed(1)
nardlkit lp, horizon(12)
nardlkitplot drift robust innov lp, bootstrap(199) seed(1)

* 12. Critical values
nardlkit cv, k(2) obs(100) case(2) reps(5000) seed(1)
