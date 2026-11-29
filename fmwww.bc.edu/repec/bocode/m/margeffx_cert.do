* margeffx_cert.do -- certification script for margeffx 2.0 (and cspmed_p)
* 1. the built-in selftest (Stata's own example data, no internet needed)
* 2. multiple imputation, bootstrap and cspmed checks
version 11
clear all
set more off
capture log close _all
log using margeffx_cert.log, replace text

* use the files of this release first: this folder, then ../cspmed and ../certification
local here "`c(pwd)'"
adopath ++ "`here'"
foreach d in "`here'/../certification" "`here'/../cspmed" {
	capture confirm file "`d'/cspmed_p.ado"
	if !_rc adopath ++ "`d'"
}
discard

capture program drop _chk
program define _chk
	args name value target tol
	local d = reldif(`value', `target')
	if `d' > `tol' | `d' >= . {
		di as err "FAIL `name': `value' vs `target'"
		exit 9
	}
	di as txt "ok   `name'" _col(50) as res %10.2e `d'
end

* ------------------------------------------------------------ 1. selftest
margeffx selftest
assert r(N_fail) == 0

* ------------------------------------------------------------ 2. multiple imputation
sysuse nlsw88, clear
keep union age grade married south
drop if missing(grade)
mi set wide
mi register imputed union
mi impute logit union age grade married south, add(5) rseed(2026)
mi estimate: logit union age grade married south
margeffx
local mi_age = el(e(mfx_b), 1, colnumb(e(mfx_b), "age"))
local s 0
forvalues m = 1/5 {
	preserve
	quietly mi extract `m', clear
	quietly logit union age grade married south
	quietly margeffx
	local s = `s' + el(e(mfx_b), 1, colnumb(e(mfx_b), "age"))
	restore
}
_chk "MI point estimate = mean over imputations" `mi_age' `=`s'/5' 1e-8

* ------------------------------------------------------------ 3. bootstrap
sysuse nlsw88, clear
logit union age grade married south
margeffx
local dse = sqrt(el(e(mfx_V), 1, 1))
margeffx, bootstrap reps(200) seed(123) replace
assert e(N_reps) >= 190
di as txt "delta SE(age) = " `dse' "   bootstrap SE(age) = " _se[age]
assert abs(_se[age] / `dse' - 1) < 0.25

* ------------------------------------------------------------ 4. cspmed
local cspok 0
capture which cspmed_p
if !_rc local cspok 1
if !`cspok' {
	di as txt "(cspmed 1.2.2 with cspmed_p.ado not found: cspmed checks skipped)"
	di as txt "(put the release's cspmed folder next to this margeffx folder, or copy"
	di as txt " cspmed.ado, cspmed_p.ado and cspmed.sthlp into your PLUS or PERSONAL folder)"
}
if `cspok' {
	which cspmed
	which cspmed_p
	clear
	set obs 2000
	set seed 31415
	gen double x = rnormal()
	gen byte d = runiform() < .5
	gen double m = .5*d + .3*x + rnormal()
	gen byte mb = runiform() < invlogit(-.3 + .8*d + .2*x)
	gen double ys = .4*d + .6*m + .3*x + logit(runiform())
	gen byte y3 = 1 + (ys > -.5) + (ys > 1)
	gen byte yb = ys > .3

	* predict program against official logit
	cspmed yb, treatment(d) mediators(m) controls(x) estimator(logit) nodiag
	predict double p_cs, pr
	logit yb d m x
	predict double p_lg, pr
	_chk "cspmed_p pr = logit pr" `=p_cs[17]' `=p_lg[17]' 1e-4

	* ordered outcome: category effects equal those after ologit
	cspmed y3, treatment(d) mediators(m) controls(x) estimator(ologit) nodiag
	margeffx
	tempname A
	matrix `A' = e(mfx_b)
	ologit y3 d m x
	margeffx
	foreach k in 1 2 3 {
		foreach v in d m x {
			local c = colnumb(`A', "y3_`k':`v'")
			_chk "cspmed ologit, Pr(y3=`k'), `v'" `=el(`A',1,`c')' `=el(e(mfx_b),1,colnumb(e(mfx_b),"y3_`k':`v'"))' 1e-4
		}
	}

	* multinomial outcome
	cspmed y3, treatment(d) mediators(m) controls(x) estimator(mlogit) nodiag
	margeffx
	matrix `A' = e(mfx_b)
	mlogit y3 d m x, baseoutcome(1)
	margeffx
	_chk "cspmed mlogit, Pr(y3=2), m" `=el(`A',1,colnumb(`A',"y3_2:m"))' `=el(e(mfx_b),1,colnumb(e(mfx_b),"y3_2:m"))' 1e-4

	* mediator equation of a binary mediator
	cspmed yb, treatment(d) mediators(mb) controls(x) estimator(logit) nodiag
	margeffx, mediator(mb)
	matrix `A' = e(mfx_b)
	logit mb d x
	margeffx
	_chk "cspmed mediator(mb), d" `=el(`A',1,colnumb(`A',"d"))' `=el(e(mfx_b),1,colnumb(e(mfx_b),"d"))' 1e-4

	* subgroup effects and bootstrap after cspmed
	cspmed yb, treatment(d) mediators(m) controls(x) estimator(probit) nodiag
	margeffx, by(d)
	margeffx, bootstrap reps(50) seed(7)
}

di as res _n "margeffx certification passed"
log close
