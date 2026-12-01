* margeffx_example.do -- worked examples for margeffx (version 2.0.1)
* Every example uses datasets shipped with Stata or simulated data.
* Run from any folder:   do margeffx_example.do
* The output is saved in margeffx_example.log.
version 11
clear all
set more off
set linesize 80
capture log close _all
log using margeffx_example.log, replace text

* ================================================================
* 1. Binary outcome: average marginal effects (AME)
* ================================================================
sysuse nlsw88, clear
logit union age grade i.race married c.tenure##c.tenure, nolog

* default: AME; dummies get the discrete change 0 -> 1,
* factor variables the change from the base level
margeffx

* effects at the means, in percentage points
margeffx, at(mean) percent

* effects at representative values (others averaged over)
margeffx, at(age=40 grade=12)

* elasticities for continuous covariates only
margeffx, elasticity(eyex) vars(age grade)

* unit change x -> x+1 for integer-valued covariates
margeffx, count vars(grade)

* ================================================================
* 2. Probit with old margeff syntax (do-files keep working)
* ================================================================
probit union age grade married south, nolog
margeffx, at(mean) replace
estimates store me_probit
margeffx replay

* ================================================================
* 3. Ordered outcome: effects on every category
* ================================================================
sysuse auto, clear
ologit rep78 mpg weight foreign, nolog
margeffx, sumcheck
margeffx, outcome(1 5)

* post the effects and test across categories
margeffx, replace
test [rep78_1]mpg = [rep78_5]mpg

* ================================================================
* 4. Multinomial outcome
* ================================================================
sysuse nlsw88, clear
mlogit race age grade union, nolog baseoutcome(1)
margeffx, sumcheck

* ================================================================
* 5. Count outcome
* ================================================================
sysuse auto, clear
poisson rep78 mpg foreign, nolog
margeffx
margeffx, eform

* ================================================================
* 6. Interaction effect in a nonlinear model (Ai and Norton 2003)
* ================================================================
sysuse nlsw88, clear
logit union i.married##i.collgrad age, nolog
margeffx, inteff(married collgrad)

logit union c.age##c.grade married, nolog
margeffx, inteff(age grade)

* ================================================================
* 7. Subgroups: equality tests and second differences
* ================================================================
logit union age grade married south, nolog
margeffx, by(south) sdiff

* ================================================================
* 8. Observation-level effects
* ================================================================
margeffx, generate(me)
summarize me_*

* ================================================================
* 9. Bootstrap standard errors
* ================================================================
margeffx, bootstrap reps(200) seed(123)

* ================================================================
* 10. Multiple imputation (margins cannot be used after mi estimate)
* ================================================================
sysuse nlsw88, clear
keep union age grade married south
drop if missing(grade)
mi set wide
mi register imputed union
mi impute logit union age grade married south, add(5) rseed(2026)
mi estimate: logit union age grade married south
margeffx

* ================================================================
* 11. Internal engine (needs only predict)
* ================================================================
sysuse nlsw88, clear
logit union age grade married south, nolog
margeffx, engine(internal)

* ================================================================
* 12. Export and graph
* ================================================================
sysuse auto, clear
ologit rep78 mpg weight foreign, nolog
margeffx, saving(margeffx_example.csv, replace) graph

* ================================================================
* 13. After cspmed (needs cspmed 1.2.2 or later)
* ================================================================
capture which cspmed_p
if !_rc {
	clear
	set obs 2000
	set seed 31415
	generate double x = rnormal()
	generate byte d = runiform() < .5
	generate double m = .5*d + .3*x + rnormal()
	generate double ys = .4*d + .6*m + .3*x + logit(runiform())
	generate byte y = 1 + (ys > -.5) + (ys > 1)
	cspmed y, treatment(d) mediators(m) controls(x) ///
		estimator(ologit) nodiag
	margeffx
	margeffx, mediator(m)
}
else display as text "(cspmed 1.2.2 not installed: example 13 skipped)"

* ================================================================
* 14. Check the installation
* ================================================================
margeffx selftest

log close
