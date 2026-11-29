*! version 1.0.0  26nov2026
*! cspmed_p: predictions after cspmed (used by predict, margins and margeffx)
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)

program define cspmed_p
	version 14.0
	syntax newvarname [if] [in] [, PR XB EY Outcome(string) MEDiator(varname numeric) ]

	if "`e(cmd)'" != "cspmed" {
		error 301
	}
	local est `e(estimator)'
	if "`est'" == "dml" {
		di as err "predict is not available after estimator(dml): the DML outcome equation"
		di as err "is estimated on partialled-out (cross-fitted residual) data"
		exit 198
	}
	if ("`pr'" != "") + ("`xb'" != "") + ("`ey'" != "") > 1 {
		di as err "only one of pr, xb and ey is allowed"
		exit 198
	}
	marksample touse, novarlist
	tempname b
	matrix `b' = e(b)
	local dv `e(depvar)'

	/* ------------------------------------------------ mediator equations */
	if "`mediator'" != "" {
		local meds `e(mediators)'
		local pos : list posof "`mediator'" in meds
		if `pos' == 0 {
			di as err "mediator(`mediator'): not a mediator of the last cspmed model"
			exit 198
		}
		local lk : word `pos' of `e(mlinks)'
		tempvar z
		_cspp_xb `z', b(`b') eq(`mediator') touse(`touse')
		if "`xb'" != "" | "`lk'" == "0" {
			gen `typlist' `varlist' = `z' if `touse'
			label var `varlist' "Linear prediction, mediator `mediator'"
		}
		else if "`lk'" == "1" {
			gen `typlist' `varlist' = invlogit(`z') if `touse'
			label var `varlist' "Pr(`mediator'=1)"
		}
		else {
			gen `typlist' `varlist' = normal(`z') if `touse'
			label var `varlist' "Pr(`mediator'=1)"
		}
		exit
	}

	/* ------------------------------------------------ linear outcome */
	if inlist("`est'", "ols", "iv") {
		if "`pr'`ey'" != "" | `"`outcome'"' != "" {
			di as err "after estimator(`est') only xb is available"
			exit 198
		}
		tempvar z
		_cspp_xb `z', b(`b') eq(`dv') touse(`touse')
		gen `typlist' `varlist' = `z' if `touse'
		label var `varlist' "Linear prediction"
		exit
	}

	/* ------------------------------------------------ binary outcome */
	if inlist("`est'", "logit", "probit") {
		if "`ey'" != "" | `"`outcome'"' != "" {
			di as err "after estimator(`est') use pr or xb"
			exit 198
		}
		tempvar z
		_cspp_xb `z', b(`b') eq(`dv') touse(`touse')
		if "`xb'" != "" {
			gen `typlist' `varlist' = `z' if `touse'
			label var `varlist' "Linear prediction"
		}
		else {
			if "`est'" == "logit" gen `typlist' `varlist' = invlogit(`z') if `touse'
			else                  gen `typlist' `varlist' = normal(`z') if `touse'
			label var `varlist' "Pr(`dv')"
		}
		exit
	}

	/* ------------------------------------------------ ordered / multinomial */
	tempname C
	matrix `C' = e(cats)
	local K = colsof(`C')
	local ordered = inlist("`est'", "ologit", "oprobit")
	local kk ""
	if `"`outcome'"' != "" {
		local o = trim(`"`outcome'"')
		if substr("`o'", 1, 1) == "#" {
			local kk = real(substr("`o'", 2, .))
			if missing(`kk') | `kk' < 1 | `kk' > `K' {
				di as err "outcome(`o') not valid"
				exit 198
			}
		}
		else {
			confirm number `o'
			forvalues k = 1/`K' {
				if reldif(`C'[1, `k'], `o') < 1e-12 local kk `k'
			}
			if "`kk'" == "" {
				di as err "outcome(`o'): `dv' has no such category"
				exit 198
			}
		}
	}
	if "`ey'" != "" & !`ordered' {
		di as err "ey is available only after ordered outcome models"
		exit 198
	}
	if "`kk'" == "" & "`ey'" == "" & "`xb'" == "" {
		if `ordered' local ey ey
		else {
			local kk 1
			di as txt "(option outcome(#1) assumed)"
		}
	}

	if `ordered' {
		tempvar z
		_cspp_xb `z', b(`b') eq(`dv') touse(`touse')
		if "`xb'" != "" {
			gen `typlist' `varlist' = `z' if `touse'
			label var `varlist' "Linear prediction (cut points excluded)"
			exit
		}
		local F = cond("`est'" == "ologit", "invlogit", "normal")
		tempvar p hi lo
		if "`ey'" != "" {
			qui gen double `p' = 0 if `touse'
			forvalues k = 1/`K' {
				_cspp_ordk `hi' `lo', b(`b') k(`k') kmax(`K') z(`z') f(`F') touse(`touse')
				qui replace `p' = `p' + `C'[1, `k'] * (`hi' - `lo') if `touse'
				drop `hi' `lo'
			}
			gen `typlist' `varlist' = `p' if `touse'
			label var `varlist' "E(`dv')"
		}
		else {
			_cspp_ordk `hi' `lo', b(`b') k(`kk') kmax(`K') z(`z') f(`F') touse(`touse')
			gen `typlist' `varlist' = `hi' - `lo' if `touse'
			label var `varlist' "Pr(`dv'==`=`C'[1, `kk']')"
		}
		exit
	}

	/* multinomial: equations c2..cK, base c1 */
	local etas ""
	forvalues k = 2/`K' {
		tempvar e`k'
		_cspp_xb `e`k'', b(`b') eq(c`k') touse(`touse')
		local etas `etas' `e`k''
	}
	if "`xb'" != "" {
		if "`kk'" == "" | "`kk'" == "1" {
			gen `typlist' `varlist' = 0 if `touse'
		}
		else gen `typlist' `varlist' = `e`kk'' if `touse'
		label var `varlist' "Linear prediction, outcome #`=cond("`kk'"=="", 1, `kk')'"
		exit
	}
	tempvar p
	qui gen double `p' = . if `touse'
	mata: _cspp_mprob("`etas'", "`touse'", "`p'", `kk', ("`est'" == "mprobit"))
	gen `typlist' `varlist' = `p' if `touse'
	label var `varlist' "Pr(`dv'==`=`C'[1, `kk']')"
end

/* linear index of one equation of e(b), read from the coefficient stripe */
program define _cspp_xb
	syntax newvarname, b(name) eq(string) touse(varname)
	qui gen double `varlist' = 0 if `touse'
	local cfn : colfullnames `b'
	local c 0
	foreach t of local cfn {
		local ++c
		local cp = strpos("`t'", ":")
		local e  = substr("`t'", 1, `cp' - 1)
		local nm = substr("`t'", `cp' + 1, .)
		if "`e'" != "`eq'" continue
		if "`nm'" == "_cons" {
			qui replace `varlist' = `varlist' + el(`b', 1, `c') if `touse'
			continue
		}
		local term ""
		local pieces : subinstr local nm "#" " ", all
		foreach p of local pieces {
			if substr("`p'", 1, 2) == "c." local p = substr("`p'", 3, .)
			local term = cond("`term'" == "", "`p'", "`term'*`p'")
		}
		qui replace `varlist' = `varlist' + el(`b', 1, `c') * (`term') if `touse'
	}
end

/* upper and lower cumulative probabilities for ordered category k */
program define _cspp_ordk
	syntax namelist(min=2 max=2), b(name) k(integer) kmax(integer) z(varname) f(string) touse(varname)
	local hi : word 1 of `namelist'
	local lo : word 2 of `namelist'
	if `k' < `kmax' {
		local c = colnumb(`b', "cut`k':_cons")
		qui gen double `hi' = `f'(el(`b', 1, `c') - `z') if `touse'
	}
	else qui gen double `hi' = 1 if `touse'
	if `k' > 1 {
		local c = colnumb(`b', "cut`=`k'-1':_cons")
		qui gen double `lo' = `f'(el(`b', 1, `c') - `z') if `touse'
	}
	else qui gen double `lo' = 0 if `touse'
end

version 14.0
mata:
// multinomial logit, or multinomial probit with independent standard normal
// errors integrated by 15-node Gauss-Hermite quadrature (as in cspmed)
void _cspp_mprob(string scalar etas, string scalar touse, string scalar pv,
	real scalar k, real scalar probit)
{
	real matrix E, ETA, Jm, Vec
	real rowvector L, nd, wt
	real colvector pk, pr
	real scalar n, nc, q, j, i
	ETA = st_data(., tokens(etas), touse)
	n = rows(ETA)
	ETA = (J(n, 1, 0), ETA)
	nc = cols(ETA)
	if (!probit) {
		E = exp(ETA :- rowmax(ETA))
		pk = E[., k] :/ rowsum(E)
	}
	else {
		Jm = J(15, 15, 0)
		for (i = 1; i < 15; i++) {
			Jm[i, i + 1] = sqrt(i)
			Jm[i + 1, i] = sqrt(i)
		}
		symeigensystem(Jm, Vec, L)
		nd = L
		wt = Vec[1, .]:^2
		wt = wt / sum(wt)
		pk = J(n, 1, 0)
		for (q = 1; q <= cols(nd); q++) {
			pr = J(n, 1, wt[q])
			for (j = 1; j <= nc; j++) {
				if (j != k) pr = pr :* normal(nd[q] :+ (ETA[., k] - ETA[., j]))
			}
			pk = pk + pr
		}
	}
	st_store(., pv, touse, pk)
}
end
