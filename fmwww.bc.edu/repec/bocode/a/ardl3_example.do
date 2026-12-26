* ardl3: a tour on simulated data. About two minutes; raise the numbers of draws
* and replications for real work.
* Author: Dr Merwan Roudane, merwanroudane920@gmail.com
version 14.0
clear
set more off

* 1. y and x are both I(0) and share an equilibrium: long-run coefficient 1
ardl3 simulate, design(3) obs(200) seed(5) clear

* 2. Estimation; the lags come from the models that fail the fewest tests
ardl3 y x, case(2) maxlags(4) screen
ardl3 screen, top(5)
ardl3 diagnostics

* 3. The three tests, and the order of integration
ardl3 order
ardl3 bounds, reps(5000) seed(1) bootstrap(199)
return list

* 4. Cases 2, 3 and 4 in one table, with proportionality
ardl3 cases, reps(5000) seed(1)
ardl3 lrtest x = 1

* 5. Dynamics
ardl3 multipliers, horizon(12) draws(500) seed(1)
predict double lr, equilibrium
predict double dev, ect
summarize y lr dev

* 6. Would a shorter sample have been enough?
ardl3 power, obs(30 50 100) reps(300) cvreps(2000) seed(1)
ardl3 power, obs(30 50 100) reps(300) cvreps(2000) seed(1) noequilibrium

* 7. Dummies, robust and Newey-West variances, ARCH errors
generate byte crisis = inrange(t, 90, 100)
generate byte quarter = mod(t, 4) + 1
ardl3 y x, lags(1 1) case(3) fixed(crisis i.quarter) vce(robust)
ardl3 y x, lags(1 1) case(3) vce(newey 4)
ardl3 bounds, reps(5000) seed(1)

* 8. Critical values without a model
ardl3 cv, k(1) obs(100) case(2) reps(5000) seed(1)
ardl3 cv, k(1) obs(100) case(2) published

* 9. No equilibrium: y is I(0) but unrelated to x1 and x2
preserve
ardl3 simulate, design(0) k(2) obs(200) seed(1) clear
ardl3 y x1 x2, lags(1 1 1) case(3) notable
ardl3 bounds, reps(5000) seed(1)
restore

* 10. Graphs
ardl3 y x, case(2) maxlags(4) screen notable
ardl3plot all, seed(1) reps(3000) draws(300)
ardl3plot cases, seed(1) reps(3000)
ardl3plot power, seed(1) obs(30 50 100 200) preps(200)
