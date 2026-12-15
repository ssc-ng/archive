*! grf_p v0.4.0   predict subcommand for grf
program define grf_p
	version 16
	if "`e(cmd)'" != "grf" error 301

	* --- parse 0 = [type] newvar [if] [in] [, cate|lb|ub model(path)] ---
	* Stata 18 in this environment rejects `syntax [type] ...` with r(197),
	* so the small predict syntax is parsed manually.
	local raw "`0'"
	local comma = strpos("`raw'", ",")
	if `comma' > 0 {
		local lhs = substr("`raw'", 1, `comma'-1)
		local opt = substr("`raw'", `comma'+1, .)
	}
	else {
		local lhs "`raw'"
		local opt ""
	}

	local model ""
	if regexm("`opt'", "model[(]([^)]+)[)]") {
		local model = regexs(1)
		local opt = subinstr("`opt'", "model(`model')", "", 1)
	}

	local cate 0
	local lb 0
	local ub 0
	foreach o in `opt' {
		local ol = lower("`o'")
		if "`ol'" == "" continue
		if substr("cate", 1, length("`ol'")) == "`ol'" local cate 1
		else if substr("lb", 1, length("`ol'")) == "`ol'" local lb 1
		else if substr("ub", 1, length("`ol'")) == "`ol'" local ub 1
		else {
			di as err "option `o' not allowed"
			exit 198
		}
	}
	local nstat = `cate' + `lb' + `ub'
	if `nstat' > 1 {
		di as err "only one of cate, lb or ub may be specified"
		exit 198
	}

	gettoken first rest : lhs, parse(" ")
	local type ""
	if inlist("`first'", "byte", "int", "long", "float", "double") {
		local type "`first'"
		gettoken first rest : rest, parse(" ")
	}
	else if substr("`first'", 1, 3) == "str" {
		local type "`first'"
		gettoken first rest : rest, parse(" ")
	}
	local dst "`first'"
	if "`dst'" == "" {
		di as err "specify a new variable name"
		exit 198
	}
	capture confirm variable `dst'
	if !_rc {
		di as err "variable `dst' already exists"
		exit 110
	}

	if "`e(learner)'" != "cf" & (`lb' | `ub') {
		di as err "predict interval is only available for learner(cf)"
		exit 198
	}

	* --- out-of-sample prediction from a saved estimator ---
	if "`model'" != "" {
		capture confirm file "`model'"
		if _rc {
			di as err "model file not found: `model'"
			exit 601
		}
		capture findfile grf.ado
		if _rc {
			di as err "grf.ado not found on adopath"
			exit 111
		}
		local fullpath "`r(fn)'"
		local sep1 = max(strrpos("`fullpath'", "/"), strrpos("`fullpath'", char(92)))
		local pkgdir = substr("`fullpath'", 1, `sep1'-1)

		marksample pouse, novarlist
		markout `pouse' `e(xlist)'
		quietly gen `type' `dst' = .

		python: import sys
		python: sys.path.append(r"`pkgdir'")
		python: import numpy as np
		python: from joblib import load
		python: from sfi import Data
		python: __pm = load(r"`model'")
		python: __px = np.asarray(Data.get(var="`e(xlist)'", selectvar="`pouse'"), dtype=float)
		python: __px = __px.reshape(-1, 1) if __px.ndim == 1 else __px
		python: __pa = 1.0 - `e(level)'/100.0
		python: __pred = __pm.predict(__px, interval=True, alpha=__pa) if "`e(learner)'" == "cf" else (np.asarray(__pm.predict(__px)).ravel(), None, None)
		python: __pv = __pred[0] if `cate' else (__pred[1] if `lb' else __pred[2])
		python: Data.store("`dst'", None, np.asarray(__pv, dtype=float).ravel(), selectvar="`pouse'")
		exit
	}

	local src "`e(catevar)'"
	if `lb' local src "`e(catevar)'_lb"
	if `ub' local src "`e(catevar)'_ub"

	quietly gen `type' `dst' = `src' if e(sample)
end
