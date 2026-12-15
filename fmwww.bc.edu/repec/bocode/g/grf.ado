*! grf v0.4.0   Stata wrapper for econml generalized random forest
*! requires Stata 16+, Python with econml/numpy/scikit-learn/sfi
program define grf, eclass
	version 16

	if replay() {
		if "`e(cmd)'" != "grf" error 301
		syntax [, *]
		if "`options'" != "" {
			di as err "options not allowed with replay"
			exit 198
		}
		ereturn display
		exit
	}

	syntax varlist(numeric) [if] [in], treat(varname numeric)				///
		[ learner(string) nestimators(integer 500) minleaf(integer 5)		///
		maxdepth(integer 0) maxfeatures(string) honest(integer 1)			///
		samprate(real 0.45) subforestsize(integer 4) seed(integer 123)		///
		level(integer 90) njobs(integer -1) prefix(name)					///
		zlist(varlist numeric) modelsave(string) kwargs(string asis) ]

	local y : word 1 of `varlist'
	local xlist : list varlist - y
	if "`learner'" == "" local learner cf
	if "`maxfeatures'" == "" local maxfeatures auto
	if "`prefix'" == "" local prefix _cate
	if !inlist("`learner'", "cf", "rf", "ivcf") {
		di as err "learner() must be cf, rf or ivcf"
		exit 198
	}
	if `level' <= 0 | `level' >= 100 {
		di as err "level() must be between 1 and 99"
		exit 198
	}

	* --- zero side effect: refuse to overwrite existing variables ---
	foreach v in `prefix' `prefix'_lb `prefix'_ub {
		capture confirm variable `v'
		if !_rc {
			di as err "variable `v' already exists; specify prefix()"
			exit 110
		}
	}

	marksample touse
	markout `touse' `treat' `zlist'
	quietly count if `touse'
	local N = r(N)
	if `N' < `minleaf' {
		di as err "estimation sample too small (N=`N' < minleaf=`minleaf')"
		exit 200
	}

	* --- locate the shared Python backend ---
	capture findfile grf.ado
	if _rc {
		di as err "grf.ado not found on adopath"
		exit 111
	}
	local fullpath "`r(fn)'"
	local sep1 = max(strrpos("`fullpath'", "/"), strrpos("`fullpath'", char(92)))
	local pkgdir = substr("`fullpath'", 1, `sep1'-1)
	capture confirm file "`pkgdir'/grf_forests.py"
	if _rc {
		di as err "Python backend grf_forests.py not found under `pkgdir'"
		exit 111
	}

	* --- pre-create variables so sfi Data.store can write into them ---
	quietly gen double `prefix' = .
	if "`learner'" == "cf" {
		quietly gen double `prefix'_lb = .
		quietly gen double `prefix'_ub = .
	}

	python: import sys
	python: sys.path.append(r"`pkgdir'")
	python: from grf_forests import fit_grf
	python: from grf_meta import versions
	python: from sfi import Macro
	python: __grf_ver = versions()
	python: Macro.setLocal("grf_pyver", __grf_ver["python"])
	python: Macro.setLocal("grf_econmlver", __grf_ver["econml"])
	python: Macro.setLocal("grf_backendver", __grf_ver["grf"])

	python: __grf_est = fit_grf("`y'", "`treat'", "`xlist'", "`touse'", dict(learner="`learner'", nestimators=`nestimators', minleaf=`minleaf', maxdepth=`maxdepth', maxfeatures="`maxfeatures'", honest=`honest', samprate=`samprate', subforestsize=`subforestsize', seed=`seed', level=`level', njobs=`njobs', prefix="`prefix'", kwargs=r""" `kwargs' """), "`zlist'")

	if "`modelsave'" != "" {
		python: from joblib import dump
		python: dump(__grf_est, r"`modelsave'")
	}

	ereturn clear
	ereturn post, esample(`touse') obs(`N')
	ereturn local cmd "grf"
	ereturn local depvar "`y'"
	ereturn local treat "`treat'"
	ereturn local xlist "`xlist'"
	ereturn local learner "`learner'"
	ereturn local catevar "`prefix'"
	ereturn local predict "grf_p"
	ereturn local estat_cmd "grf_estat"
	ereturn scalar N = `N'
	ereturn scalar seed = `seed'
	ereturn scalar level = `level'
	ereturn matrix imp = imp
	ereturn scalar cate_mean = cml_cate_mean
	ereturn scalar cate_sd = cml_cate_sd
	ereturn scalar ci_coverage = cml_ci_coverage
	ereturn scalar cml_n_obs = cml_n_obs
	ereturn scalar cml_n_features = cml_n_features
	ereturn local cmdline "`0'"
	ereturn local python_ver "`grf_pyver'"
	ereturn local econml_ver "`grf_econmlver'"
	ereturn local grf_ver "`grf_backendver'"

	di as txt "GRF (`learner') N=`N'  CATE mean=" as res %9.4f e(cate_mean)		///
		as txt "  SD=" as res %9.4f e(cate_sd)
	if "`learner'" == "cf" {
		di as txt "`level'% CI coverage=" as res %6.4f e(ci_coverage)
	}
end
