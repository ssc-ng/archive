*! policytree v0.4.0   Stata wrapper for econml PolicyTree
*! rewards() = two double-robust score variables (e.g. control / treated)
program define policytree, eclass
	version 16

	if replay() {
		if "`e(cmd)'" != "policytree" error 301
		syntax [, *]
		if "`options'" != "" {
			di as err "options not allowed with replay"
			exit 198
		}
		ereturn display
		exit
	}

	syntax varlist(numeric) [if] [in], rewards(varlist)					///
		[ depth(integer 1) minleaf(integer 5) honest(integer 0)				///
		seed(integer 123) prefix(name) dotfile(string) dotmaxdepth(integer 3) ]

	local nr : word count `rewards'
	if `nr' != 2 {
		di as err "rewards() must contain exactly two variables"
		exit 198
	}
	if `depth' < 1 {
		di as err "depth() must be at least 1"
		exit 198
	}
	if "`prefix'" == "" local prefix _pt

	* --- zero side effect: refuse to overwrite existing variables ---
	foreach v in `prefix' `prefix'_value `prefix'_v0 `prefix'_v1 ///
		`prefix'_p0 `prefix'_p1 {
		capture confirm variable `v'
		if !_rc {
			di as err "variable `v' already exists; specify prefix()"
			exit 110
		}
	}

	marksample touse
	markout `touse' `rewards'
	quietly count if `touse'
	local N = r(N)
	if `N' < `minleaf' {
		di as err "estimation sample too small (N=`N' < minleaf=`minleaf')"
		exit 200
	}

	* --- locate the shared Python backend ---
	capture findfile policytree.ado
	if _rc {
		di as err "policytree.ado not found on adopath"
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
	quietly gen double `prefix'_v0 = .
	quietly gen double `prefix'_v1 = .
	quietly gen double `prefix'_p0 = .
	quietly gen double `prefix'_p1 = .

	python: import sys
	python: sys.path.append(r"`pkgdir'")
	python: from policytree_policies import fit_policytree
	python: from policytree_meta import versions
	python: from sfi import Macro
	python: __pt_ver = versions()
	python: Macro.setLocal("pt_pyver", __pt_ver["python"])
	python: Macro.setLocal("pt_econmlver", __pt_ver["econml"])
	python: Macro.setLocal("pt_backendver", __pt_ver["policytree"])

	python: __pt_est = fit_policytree("`rewards'", "`varlist'", "`touse'", dict(depth=`depth', minleaf=`minleaf', honest=`honest', seed=`seed', prefix="`prefix'", dotfile=r"`dotfile'", dotmaxdepth=`dotmaxdepth'))

	ereturn clear
	ereturn post, esample(`touse') obs(`N')
	ereturn local cmd "policytree"
	ereturn local rewards "`rewards'"
	ereturn local xlist "`varlist'"
	ereturn local prefix "`prefix'"
	ereturn local estat_cmd "policytree_estat"
	ereturn scalar N = cml_n_obs
	ereturn scalar n_treated = cml_n_treated
	ereturn scalar n_control = cml_n_control
	ereturn scalar policy_value = cml_policy_value
	ereturn scalar seed = `seed'
	ereturn scalar depth = `depth'
	ereturn scalar minleaf = `minleaf'
	ereturn matrix imp = imp
	ereturn local cmdline "`0'"
	ereturn local python_ver "`pt_pyver'"
	ereturn local econml_ver "`pt_econmlver'"
	ereturn local policytree_ver "`pt_backendver'"
	if "`dotfile'" != "" ereturn local dotfile "`dotfile'"

	di as txt "PolicyTree N=" as res e(N)								///
		as txt "  treated=" as res e(n_treated)						///
		as txt "  control=" as res e(n_control)						///
		as txt "  value=" as res %9.4f e(policy_value)
end
