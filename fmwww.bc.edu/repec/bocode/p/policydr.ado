*! policydr v0.4.0   Stata wrapper for econml DRPolicyTree / DRPolicyForest


program define policydr, eclass
	version 16

	if replay() {
		if "`e(cmd)'" != "policydr" error 301
		syntax [, *]
		if "`options'" != "" {
			di as err "options not allowed with replay"
			exit 198
		}
		ereturn display
		exit
	}

	syntax varlist(numeric) [if] [in], treat(varname numeric)		///
		[ learner(string) prefix(name) kwargs(string asis)			///
		dotfile(string) dotmaxdepth(integer 4) ]

	local y : word 1 of `varlist'
	local xlist : list varlist - y
	if "`learner'" == "" local learner drpt
	if !inlist("`learner'", "drpt", "drpf") {
		di as err "learner() must be drpt or drpf"
		exit 198
	}
	if "`prefix'" == "" local prefix _pdr

	foreach v in `prefix' `prefix'_value `prefix'_p0 `prefix'_p1 {
		capture confirm variable `v'
		if !_rc {
			di as err "variable `v' already exists; specify prefix()"
			exit 110
		}
	}

	marksample touse
	markout `touse' `treat'
	quietly count if `touse'
	local N = r(N)
	if `N' < 2 {
		di as err "estimation sample too small (N=`N' < 2)"
		exit 200
	}

	capture findfile policydr.ado
	if _rc {
		di as err "policydr.ado not found on adopath"
		exit 111
	}
	local fullpath "`r(fn)'"
	local sep1 = max(strrpos("`fullpath'", "/"), strrpos("`fullpath'", char(92)))
	local pkgdir = substr("`fullpath'", 1, `sep1'-1)
	capture confirm file "`pkgdir'/policytree_policies.py"
	if _rc {
		di as err "Python backend policytree_policies.py not found under `pkgdir'"
		exit 111
	}

	quietly gen double `prefix' = .
	quietly gen double `prefix'_value = .
	quietly gen double `prefix'_p0 = .
	quietly gen double `prefix'_p1 = .

	python: import sys
	python: sys.path.append(r"`pkgdir'")
	python: from policytree_policies import fit_drpolicy
	python: from policytree_meta import versions
	python: from sfi import Macro
	python: __pdr_ver = versions()
	python: Macro.setLocal("pdr_pyver", __pdr_ver["python"])
	python: Macro.setLocal("pdr_econmlver", __pdr_ver["econml"])
	python: Macro.setLocal("pdr_backendver", __pdr_ver["policytree"])

	python: __pdr_est = fit_drpolicy("`y'", "`treat'", "`xlist'", "`touse'", dict(learner="`learner'", prefix="`prefix'", kwargs=r""" `kwargs' """, dotfile=r"`dotfile'", dotmaxdepth=`dotmaxdepth'))

	ereturn clear
	ereturn post, esample(`touse') obs(`N')
	ereturn local cmd "policydr"
	ereturn local depvar "`y'"
	ereturn local treat "`treat'"
	ereturn local xlist "`xlist'"
	ereturn local learner "`learner'"
	ereturn local prefix "`prefix'"
	ereturn local estat_cmd "policydr_estat"
	ereturn scalar N = cml_n_obs
	ereturn scalar n_treated = cml_n_treated
	ereturn scalar n_control = cml_n_control
	ereturn scalar policy_value = cml_policy_value
	ereturn matrix imp = imp
	ereturn local cmdline "`0'"
	ereturn local python_ver "`pdr_pyver'"
	ereturn local econml_ver "`pdr_econmlver'"
	ereturn local policydr_ver "`pdr_backendver'"
	if "`dotfile'" != "" ereturn local dotfile "`dotfile'"

	di as txt "DRPolicy (`learner') N=" as res e(N)				///
		as txt "  treated=" as res e(n_treated)					///
		as txt "  control=" as res e(n_control)					///
		as txt "  value=" as res %9.4f e(policy_value)
end
