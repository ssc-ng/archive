*! xtvif version 0.1.0  27dec2026
*! Manh Hoang-Ba, hbmanh9492@gmail.com
*! Variance inflation factors for OLS-based estimators in linear panel data models
*! Version history
*! 10dec2026 - v 0.0.1 - first-time contribution
*! 27dec2026 - v 0.1.0 - drop option sort and correct uncentered VIFs
*                      - support FGLS and 2SLS estimators
*

* ------------------------------------------------------------------
* xtvif
* ------------------------------------------------------------------
program define xtvif, rclass sortpreserve
	version 13.0
	local rawcmd `"`0'"'
	syntax [anything(name=vlist id="varlist" equalok)] [if] [in] [fweight aweight pweight iweight] ///
		[, OLS FE RE BE CRE FD MWFE(string) HDFE(string) GLS(integer 0) ///
		Panels(string) Corr(string) COV(string) ESTopts(string) ///
		NOCONStant UNcentered ///
		LOG NOLOG KEEPSINGleton ///
		TOLerance(real 1e-8) ITERate(integer 300)]

	tempvar wv
	tempname vm nres itn ws ss1 ss2 ehold nnest omm omm2 kmt arho
	local post = (`"`vlist'"' == "")
	local noconstants ""
	if "`noconstant'" != "" {
		local noconstants "noconstants"
	}

	if "`hdfe'" != "" {
		if "`mwfe'" != "" {
			display as err "options mwfe() and hdfe() may not be combined"
			exit 198
		}
		local mwfe "`hdfe'"
	}
	if "`log'" != "" & "`nolog'" != "" {
		display as err "options log and nolog may not be combined"
		exit 198
	}

	local fxlist ""
	local model "ols"
	local chkw 0
	local fam "lin"
	local est ""
	local endl ""
	local zl ""
	local rholist ""
	local hascons 1
	local direct 0

	* ---------- model, sample, fixed-effect terms ----------
	if `post' {
		// After an estimation command
		if `"`e(cmd)'"' == "" {
			display as err "no estimation results found; specify a varlist"
			exit 301
		}
		// the only option allowed is uncentered; the raw command line is checked
		gettoken rawpre rawopts : rawcmd, parse(",")
		local rawopts = trim(subinstr(`"`rawopts'"', ",", " ", 1))
		foreach tk of local rawopts {
			local tk = lower("`tk'")
			if strlen("`tk'") < 2 | strpos("uncentered", "`tk'") != 1 {
				display as err "after an estimation command the only option allowed is uncentered"
				exit 198
			}
		}
		if `"`if'`in'"' != "" | "`weight'" != "" {
			display as err "if, in and weight are not allowed after an estimation command"
			exit 198
		}
		local cmd "`e(cmd)'"
		if !inlist("`cmd'", "regress", "xtreg", "areg", "reghdfe", "ivregress") & ///
			!inlist("`cmd'", "ivreg2", "xtivreg", "xtivreg2", "xtgls", "xtgls2", "xtregar") {
			display as err "xtvif does not support e(cmd) = `cmd'"
			exit 301
		}
		capture quietly xtset
		local xtpnl "`r(panelvar)'"
		local xttim "`r(timevar)'"
		if inlist("`cmd'", "xtreg", "xtivreg", "xtivreg2", "xtgls", "xtgls2", "xtregar") & "`xtpnl'" == "" {
			display as err "panel variable not set; use xtset"
			exit 459
		}
		local cl `"`e(cmdline)'"'
		gettoken cmdname cl : cl
		gettoken before after : cl, parse(",") bind
		local absopt ""
		if regexm(`"`after'"', "[ ,]abs[a-z]*\(([^)]*)\)") {
			local absopt = regexs(1)
		}
		local pnl ""
		local absv ""

		* ----- linear estimators -----
		if inlist("`cmd'", "regress", "xtreg", "areg", "reghdfe") {
			mhb_cmdparse `before'
			local varlist `"`s(varlist)'"'
			if regexm(`"`after'"', "(^|[ ,])noc") {
				local noconstants "noconstants"
			}
			if "`cmd'" == "xtreg" {
				local model "`e(model)'"
				if !inlist("`model'", "fe", "re", "be", "cre") {
					display as err "after xtreg, xtvif supports only the fe, re, be and cre estimators"
					exit 301
				}
				local pnl "`xtpnl'"
				if inlist("`model'", "re", "cre") {
					scalar `ss1' = e(sigma_e)
					scalar `ss2' = e(sigma_u)
				}
				else if "`model'" == "fe" {
					local absv "`e(absvar)'"
					if "`absv'" == "" {
						local absv "`absopt'"
					}
				}
			}
			else if "`cmd'" == "areg" {
				local absv "`e(absvar)'"
				if "`absv'" == "" {
					local absv "`absopt'"
				}
			}
			else if "`cmd'" == "reghdfe" {
				local absv "`e(extended_absvars)'"
				if "`absv'" == "" {
					local absv "`e(absvars)'"
				}
				local absv = subinstr("`absv'", "_cons", "", .)
			}
		}

		* ----- xtregar: FE and RE with AR(1) disturbances -----
		else if "`cmd'" == "xtregar" {
			mhb_cmdparse `before'
			local varlist `"`s(varlist)'"'
			if !inlist("`e(model)'", "fe", "re") {
				display as err "after xtregar, xtvif supports only the fe and re estimators"
				exit 301
			}
			local model "`e(model)'ar1"
			local est "fgls"
			local pnl "`e(ivar)'"
			local tvn "`e(tvar)'"
			scalar `arho' = e(rho_ar)
			scalar `ss1' = e(sigma_e)
			if "`model'" == "rear1" {
				scalar `ss2' = e(sigma_u)
			}
		}

		* ----- two-stage least squares -----
		else if inlist("`cmd'", "ivregress", "ivreg2", "xtivreg", "xtivreg2") {
			local fam "iv"
			local est "2sls"
			if "`cmd'" == "ivregress" {
				if "`e(estimator)'" != "2sls" {
					display as err "after ivregress, xtvif supports only the 2sls estimator"
					exit 301
				}
				local absv "`e(absvar)'"
				if "`absv'" == "" {
					local absv "`absopt'"
				}
				local endl "`e(endog)'"
				local zl "`e(exog)'"
			}
			else if "`cmd'" == "ivreg2" | "`cmd'" == "xtivreg2" {
				if "`e(model)'" != "" & "`e(model)'" != "iv" {
					display as err "after `cmd', xtvif supports only the 2sls estimator (model iv)"
					exit 301
				}
				if "`e(partial)'" != "" {
					display as err "partial() is not supported by xtvif"
					exit 301
				}
				local endl "`e(instd)'"
				local zl "`e(inexog)' `e(exexog)'"
				if trim("`zl'") == "" {
					local zl "`e(insts)'"
				}
				if "`cmd'" == "xtivreg2" {
					if regexm(`"`after'"', "(^|[ ,])fe([ ,]|$)") {
						local model "fe"
						local pnl "`xtpnl'"
					}
					else if regexm(`"`after'"', "(^|[ ,])fd([ ,]|$)") {
						local model "fd"
					}
					else {
						display as err "after xtivreg2, xtvif supports only the fe and fd estimators"
						exit 301
					}
				}
			}
			else {
				local model "`e(model)'"
				if "`model'" == "g2sls" {
					local model "re"
				}
				if !inlist("`model'", "fe", "re", "be", "fd") {
					display as err "after xtivreg, xtvif supports only fe, re (g2sls; ec2sls is not supported), be and fd"
					exit 301
				}
				if "`model'" != "fd" {
					local pnl "`xtpnl'"
				}
				if "`model'" == "re" {
					scalar `ss1' = e(sigma_e)
					scalar `ss2' = e(sigma_u)
				}
				local endl "`e(endog)'"
				local zl "`e(exog)'"
			}
			local endl = subinstr("`endl'", "_cons", "", .)
			local zl = subinstr("`zl'", "_cons", "", .)
		}

		* ----- FGLS -----
		else {
			local fam "gls"
			local est "fgls"
			local pnl "`xtpnl'"
			local tvn "`xttim'"
			if "`cmd'" == "xtgls" {
				local model "xtgls"
				capture matrix `omm' = e(Sigma)
				if _rc {
					display as err "e(Sigma) not found"
					exit 301
				}
				local rholist "`e(rho)'"
			}
			else {
				local model "`e(model)'"
				if !inlist("`model'", "pgls", "regls", "fegls", "fdgls") {
					display as err "after xtgls2, xtvif supports pgls, regls, fegls and fdgls"
					exit 301
				}
				capture matrix `omm' = e(Omega0)
				if _rc {
					display as err "e(Omega0) not found"
					exit 301
				}
				if "`model'" == "fegls" {
					capture matrix `omm2' = e(Omega)
					if _rc {
						display as err "e(Omega) not found"
						exit 301
					}
				}
			}
		}

		if "`fam'" != "gls" {
			if inlist("`model'", "re", "be", "cre") {
				local fxlist "`pnl'"
			}
			else if inlist("`model'", "fd", "fear1", "rear1") {
				local fxlist ""
			}
			else {
				local fxlist "`pnl' `absv'"
				local fxlist : list uniq fxlist
			}
		}

		tempvar touse
		quietly gen byte `touse' = e(sample)
		local weight "`e(wtype)'"
		local exp `"`e(wexp)'"'
	}
	else {
		// Stand-alone use: the (endogenous = instruments) block, if any, is separated from the other variables
		mhb_vparse `vlist'
		local yx `"`s(exog)'"'
		local endog `"`s(endog)'"'
		local inst `"`s(inst)'"'
		local hasiv = ("`s(hasiv)'" == "1")
		mhb_cmdparse `yx'
		local yx `"`s(varlist)'"'
		if `hasiv' {
			mhb_cmdparse `endog'
			local endog `"`s(varlist)'"'
			mhb_cmdparse `inst'
			local inst `"`s(varlist)'"'
		}
		local varlist "`yx' `endog'"
		local nv : word count `varlist'
		if `nv' < 2 {
			display as err "too few variables specified"
			exit 102
		}
		marksample touse
		if `hasiv' {
			markout `touse' `inst'
		}

		* ----- options: the estimator is given by (endogenous = instruments) and gls(), the data transformation by the other options -----
		if !inlist(`gls', 0, 1, 2) {
			display as err "gls() must be 1 (xtgls, xtregar) or 2 (xtgls2)"
			exit 198
		}
		local nlin : word count `ols' `fe' `re' `be' `cre' `fd'
		if "`mwfe'" != "" {
			local ++nlin
		}
		if `nlin' > 1 {
			display as err "specify only one of ols, fe, re, be, cre, fd and mwfe()"
			exit 198
		}
		if `gls' == 0 & `"`panels'`corr'`cov'`estopts'"' != "" {
			display as err "panels() and corr() are options of gls(1), cov() of gls(2); estopts() is available only with gls()"
			exit 198
		}
		if `gls' == 1 & (`"`cov'"' != "" | "`be'`cre'`fd'`mwfe'" != "") {
			display as err "gls(1) is used with ols (xtgls), fe or re (xtregar); cov() is an option of gls(2)"
			exit 198
		}
		if `gls' == 1 & "`fe'`re'" != "" & `"`panels'`corr'"' != "" {
			display as err "panels() and corr() are options of xtgls; they are not allowed with gls(1) fe and gls(1) re"
			exit 198
		}
		if `gls' == 1 & "`fe'" != "" & "`noconstant'" != "" {
			display as err "noconstant is not available with gls(1) fe"
			exit 198
		}
		if `gls' == 2 & `"`panels'`corr'"' != "" {
			display as err "panels() and corr() are options of gls(1)"
			exit 198
		}
		if `gls' == 2 & ("`be'`cre'`mwfe'" != "") {
			display as err "gls(2) (xtgls2) does not support be, cre and mwfe(); use ols, fe, re or fd"
			exit 198
		}
		if `gls' > 0 & `hasiv' {
			display as err "FGLS is not available with instrumental variables"
			exit 198
		}
		if "`cre'" != "" & `hasiv' {
			display as err "cre is not available with instrumental variables"
			exit 198
		}
		if "`noconstant'" != "" & "`re'`cre'" != "" {
			display as err "noconstant is not available with re and cre"
			exit 198
		}

		* ----- gls(): xtgls and xtgls2 are run in the background, then xtvif works as after the estimation command -----
		if `gls' > 0 {
			local wtexp ""
			if "`weight'" != "" {
				local wtexp "[`weight'`exp']"
			}
			capture quietly xtset
			local xpnl "`r(panelvar)'"
			if "`xpnl'" == "" {
				display as err "panel variable not set; use xtset"
				exit 459
			}
			if `gls' == 1 & "`fe'`re'" != "" {
				local eopts "`fe'`re'"
				local ename "xtregar"
			}
			else if `gls' == 1 {
				local eopts ""
				if `"`panels'"' != "" {
					local eopts `eopts' panels(`panels')
				}
				if `"`corr'"' != "" {
					local eopts `eopts' corr(`corr')
				}
				local ename "xtgls"
			}
			else {
				local m "pgls"
				if "`fe'" != "" {
					local m "fegls"
				}
				if "`re'" != "" {
					local m "regls"
				}
				if "`fd'" != "" {
					local m "fdgls"
				}
				local eopts "`m'"
				if `"`cov'"' != "" {
					local eopts `eopts' cov(`cov')
				}
				local ename "xtgls2"
			}
			if "`noconstant'" != "" {
				local eopts `eopts' noconstant
			}
			local eopts `eopts' `estopts'
			local estcmd `"`ename' `yx' `if' `in' `wtexp'"'
			if trim(`"`eopts'"') != "" {
				local estcmd `"`estcmd', `eopts'"'
			}
			_estimates hold `ehold', restore nullok
			quietly `estcmd'
			local postopts ""
			if "`uncentered'" != "" {
				local postopts "uncentered"
			}
			xtvif, `postopts'
			return add
			exit
		}

		* ----- the other estimators: the data are transformed directly, no estimator is run -----
		if `hasiv' {
			local fam "iv"
			local est "2sls"
			local direct 1
			gettoken yvar exogx : yx
			local varlist "`yvar' `endog' `exogx'"
			local endl "`endog'"
			local zl "`exogx' `inst'"
		}
		if "`mwfe'" != "" {
			local fxlist "`mwfe'"
		}
		else if "`fe'`re'`be'`cre'" != "" {
			capture quietly xtset
			if _rc | "`r(panelvar)'" == "" {
				display as err "panel variable not set; use xtset"
				exit 459
			}
			local fxlist "`r(panelvar)'"
			local xpnl "`r(panelvar)'"
			if "`re'" != "" {
				local model "re"
			}
			else if "`be'" != "" {
				local model "be"
			}
			else if "`cre'" != "" {
				local model "cre"
			}
			else {
				local chkw 1
			}
		}
		else if "`fd'" != "" {
			capture quietly xtset
			if _rc | "`r(timevar)'" == "" {
				display as err "panel and time variables not set; use xtset"
				exit 459
			}
			local model "fd"
			// exogenous fd has no constant; 2SLS fd keeps it, as xtivreg, fd does (noconstant removes it)
			if !`hasiv' {
				local noconstants "noconstants"
			}
		}
	}

	* ---------- fixed-effect terms ----------
	local nterm 0
	if "`fxlist'" != "" {
		mhb_fxparse `fxlist'
		local nterm = `s(nterm)'
		forvalues j = 1/`nterm' {
			local tlab`j' `"`s(lab`j')'"'
			local tcat`j' `"`s(cat`j')'"'
		}
		local allfx ""
		forvalues j = 1/`nterm' {
			local allfx `allfx' `tcat`j''
		}
		markout `touse' `allfx', strok
	}
	if "`fam'" != "gls" {
		if inlist("`model'", "re", "be", "cre") {
			if `nterm' != 1 {
				display as err "the `model' model needs exactly one panel variable"
				exit 198
			}
		}
		else if !inlist("`model'", "fd", "fear1", "rear1") {
			if `nterm' == 0 {
				local model "ols"
			}
			else if `nterm' == 1 {
				local model "fe"
			}
			else if `nterm' == 2 {
				local model "twfe"
			}
			else {
				local model "mwfe"
			}
		}
	}

	* ---------- weights ----------
	local wvname ""
	if "`weight'" != "" {
		if "`fam'" == "gls" {
			if !inlist("`weight'", "aweight", "pweight") {
				display as err "FGLS: only aweights and pweights are supported"
				exit 101
			}
		}
		else {
			if inlist("`model'", "re", "be", "cre") {
				display as err "weights are not allowed with `model'"
				exit 101
			}
			if "`weight'" == "iweight" & "`model'" != "ols" {
				display as err "iweights are allowed only with ols"
				exit 101
			}
		}
		quietly gen double `wv' `exp' if `touse'
		quietly count if `touse' & (`wv' < 0)
		if r(N) > 0 {
			display as err "negative weights encountered"
			exit 402
		}
		if "`weight'" == "fweight" {
			quietly count if `touse' & `wv' != int(`wv')
			if r(N) > 0 {
				display as err "fweights must be integers"
				exit 401
			}
		}
		quietly replace `touse' = 0 if `wv' == 0 | missing(`wv')
		local wvname "`wv'"
	}
	quietly count if `touse'
	if r(N) == 0 {
		display as err "no observations"
		exit 2000
	}

	* ---------- regressors (and instruments) ----------
	if "`model'" == "cre" & `post' {
		// xit_vars and the panel means xt_means; the omitted columns are those flagged in e(b)
		local cfn : colfullnames e(b)
		local xn1 ""
		local xn2 ""
		local hascons 0
		foreach t of local cfn {
			gettoken eqn nm : t, parse(":")
			local nm = substr("`nm'", 2, .)
			if "`nm'" == "_cons" {
				local hascons 1
				continue
			}
			mhb_isomit `nm'
			if `s(omit)' {
				continue
			}
			if "`eqn'" == "xt_means" {
				local xn2 `xn2' `nm'
			}
			else {
				local xn1 `xn1' `nm'
			}
		}
		if !`hascons' {
			local noconstants "noconstants"
		}
		local xv ""
		local j 0
		foreach nm of local xn1 {
			local ++j
			tempvar cf`j'
			mhb_fvone `nm', generate(`cf`j'')
			local xv `xv' `s(var)'
		}
		local xnames `xn1'
		foreach nm of local xn2 {
			local ++j
			tempvar cf`j'
			mhb_fvone `nm', generate(`cf`j'')
			tempvar mm
			quietly egen double `mm' = mean(`s(var)') if `touse', by(`pnl')
			local xv `xv' `mm'
			local xnames `xnames' xt_means:`nm'
		}
	}
	else if "`fam'" == "lin" | `direct' {
		gettoken yvar xvars : varlist
		fvexpand `xvars' if `touse'
		local xexp `r(varlist)'
		local xnames ""
		foreach t of local xexp {
			mhb_isomit `t'
			if `s(omit)' {
				continue
			}
			local t2 = regexr("`t'", "bn\.", ".")
			local xnames `xnames' `t2'
		}
	}
	else {
		// names of the regressors come from the columns of e(b)
		local cn : colnames e(b)
		local xnames ""
		local hascons 0
		foreach t of local cn {
			if "`t'" == "_cons" {
				local hascons 1
				continue
			}
			mhb_isomit `t'
			if `s(omit)' {
				continue
			}
			local xnames `xnames' `t'
		}
		if !`hascons' & ("`fam'" == "gls" | trim("`absv'`pnl'") == "") {
			local noconstants "noconstants"
		}
	}
	if "`model'" == "fd" {
		mhb_dprefix `xnames'
		local xnames `"`s(list)'"'
	}
	local nx : word count `xnames'
	if `nx' == 0 {
		display as err "no regressors left after removing base levels"
		exit 198
	}
	if !("`model'" == "cre" & `post') {
		local xv ""
		local j 0
		foreach nm of local xnames {
			local ++j
			tempvar xf`j'
			mhb_fvone `nm', generate(`xf`j'')
			local xv `xv' `s(var)'
		}
		if "`model'" == "fd" & "`fam'" != "iv" {
			markout `touse' `xv'
		}
	}
	if "`model'" == "cre" & !`post' {
		// panel means of the regressors; a mean collinear with the constant, the regressors or the preceding means is omitted
		local mvl ""
		local mnl ""
		local j 0
		foreach nm of local xnames {
			local ++j
			local xj : word `j' of `xv'
			tempvar mm
			quietly egen double `mm' = mean(`xj') if `touse', by(`xpnl')
			local mvl `mvl' `mm'
			local mnl `mnl' `nm'
		}
		mata: mhb_keepmeans("`xv'", "`mvl'", "`touse'", "`kmt'")
		local j 0
		foreach nm of local mnl {
			local ++j
			if el(`kmt', 1, `j') == 1 {
				local mj : word `j' of `mvl'
				local xv `xv' `mj'
				local xnames `xnames' xt_means:`nm'
			}
		}
		local nx : word count `xnames'
	}

	local zv ""
	if "`fam'" == "iv" {
		// endogenous regressors and the full list of exogenous variables (included and excluded instruments)
		local endx ""
		if trim("`endl'") != "" {
			mhb_expand `endl' if `touse'
			local endx `"`s(list)'"'
		}
		if "`model'" == "fd" & trim("`endx'") != "" {
			mhb_dprefix `endx'
			local endx `"`s(list)'"'
		}
		local exogr ""
		foreach t of local xnames {
			local p : list posof "`t'" in endx
			if `p' == 0 {
				local exogr `exogr' `t'
			}
		}
		local zx ""
		if trim("`zl'") != "" {
			mhb_expand `zl' if `touse'
			local zx `"`s(list)'"'
		}
		if "`model'" == "fd" & trim("`zx'") != "" {
			mhb_dprefix `zx'
			local zx `"`s(list)'"'
		}
		local zx `zx' `exogr'
		local zx : list uniq zx
		local j 0
		foreach nm of local zx {
			local ++j
			tempvar zf`j'
			mhb_fvone `nm', generate(`zf`j'')
			local zv `zv' `s(var)'
		}
		if "`model'" == "fd" {
			markout `touse' `xv' `zv'
		}
	}

	* ---------- group ids of the fixed-effect terms ----------
	local gids ""
	forvalues j = 1/`nterm' {
		tempvar g`j'
		quietly egen long `g`j'' = group(`tcat`j'') if `touse'
		local gids `gids' `g`j''
	}

	* ---------- weight restriction for fe (as in xtreg, fe) ----------
	if "`wvname'" != "" & `chkw' {
		mata: st_numscalar("`ws'", mhb_wconst("`g1'", "`wvname'", "`touse'"))
		if scalar(`ws') == 0 {
			display as err "weights must be constant within panel for the fe model"
			exit 401
		}
	}

	* ---------- sigma_e, sigma_u for RE and CRE (stand-alone): Swamy-Arora ----------
	if inlist("`model'", "re", "cre") & !`post' {
		fvrevar `yvar'
		local yvr `r(varlist)'
		mata: mhb_sigma_sa("`yvr'", "`xv'", "`zv'", "`touse'", "`g1'", "`ss1'", "`ss2'")
	}

	* ---------- VIF type and constant ----------
	if inlist("`model'", "fe", "twfe", "mwfe", "fear1") {
		// the transformed data contain the sample means: the constant is in the model and the uncentered VIF would mislead
		if "`uncentered'" != "" {
			display as err "option uncentered is not allowed with fe models and mwfe(): the transformed data include the sample means"
			exit 198
		}
		if "`noconstant'" != "" {
			display as err "option noconstant is not allowed with fe and mwfe(): the transformed data include the sample means"
			exit 198
		}
	}
	local unc = ("`uncentered'" != "")
	if inlist("`model'", "re", "cre", "rear1") | "`fam'" == "gls" {
		local unc 1
	}
	local nocnote 0
	if "`noconstants'" != "" {
		// a model without constant has only the uncentered VIF
		local unc 1
		local nocnote 1
	}
	local cons = ("`noconstants'" == "")
	local vtype = cond(`unc', "uncentered", "centered")
	local dsing = ("`keepsingleton'" == "")
	local mmodel "`model'"
	if "`model'" == "fd" {
		local mmodel "ols"
	}
	if "`model'" == "cre" {
		local mmodel "re"
	}

	* ---------- log default: off after estimation, on stand-alone ----------
	local lg = cond(`post', 0, 1)
	if "`log'" != "" {
		local lg 1
	}
	if "`nolog'" != "" {
		local lg 0
	}

	* ---------- compute ----------
	if inlist("`model'", "fear1", "rear1") {
		if missing(scalar(`arho')) | abs(scalar(`arho')) >= 1 {
			display as err "the estimate of rho is not in (-1, 1)"
			exit 459
		}
		quietly xtset
		local delta = r(tdelta)
		tempvar gar
		quietly egen long `gar' = group(`pnl') if `touse'
		matrix `nres' = J(1, 4, 0)
		scalar `itn' = 0
		mata: mhb_ar1("`xv'", "`touse'", "`wvname'", "`gar'", "`tvn'", "`model'", `delta', "`arho'", "`ss1'", "`ss2'", "`vm'")
	}
	else if "`fam'" == "gls" {
		if "`tvn'" == "" {
			// no time variable (independent errors within panels): order within panel
			tempvar tvq
			quietly bysort `pnl': gen long `tvq' = sum(`touse')
			local tvn "`tvq'"
		}
		mata: mhb_fgls("`xv'", "`touse'", "`wvname'", "`pnl'", "`tvn'", "`model'", "`omm'", "`omm2'", "`rholist'", `cons', "`nres'", "`vm'")
	}
	else {
		mata: mhb_run("`xv'", "`zv'", "`touse'", "`wvname'", "`gids'", "`mmodel'", `unc', `cons', "`ss1'", "`ss2'", `lg', `tolerance', `iterate', `dsing', "`nres'", "`vm'", "`itn'", "`nnest'")
	}

	if el(`nres', 1, 1) == 2 {
		display as err "no observations left after dropping singletons"
		exit 2000
	}
	if el(`nres', 1, 1) == 3 {
		display as err "xtgls: the panel is not balanced; only balanced panels are supported"
		exit 459
	}
	if el(`nres', 1, 1) == 4 {
		display as err "FGLS: the dimension of the stored covariance matrix does not match the data"
		exit 498
	}
	local nsing = el(`nres', 1, 4)
	local nestinfo ""
	if "`fam'" != "gls" & ("`model'" == "twfe" | "`model'" == "mwfe") {
		forvalues j = 1/`nterm' {
			local nby = el(`nnest', 1, `j')
			if `nby' > 0 {
				local nestinfo `nestinfo' `tlab`j'':`tlab`nby''
			}
		}
	}
	if "`fam'" != "gls" {
		if scalar(`itn') < 0 {
			display as err "convergence not achieved"
		}
	}

	* ---------- cre: the names have the equations of e(b) of xtreg, cre ----------
	if "`model'" == "cre" {
		local eqnames ""
		foreach nm of local xnames {
			if strpos("`nm'", "xt_means:") != 1 {
				local eqnames `eqnames' xit_vars:`nm'
			}
			else {
				local eqnames `eqnames' `nm'
			}
		}
		local xnames `eqnames'
	}

	* ---------- kept and omitted regressors; the constant of the uncentered VIF is reported as _cons, as vif does ----------
	local nrow = `nx'
	if `unc' & `cons' {
		local xnames `xnames' _cons
		local nrow = `nx' + 1
	}
	local kk 0
	local kreg 0
	local mvif 0
	local dropped ""
	forvalues i = 1/`nrow' {
		local v = el(`vm', `i', 1)
		local nm : word `i' of `xnames'
		if `v' > 0 {
			local ++kk
			if "`nm'" != "_cons" {
				local ++kreg
			}
			local mvif = `mvif' + `v'
		}
		else if "`nm'" != "_cons" {
			local dropped `dropped' `nm'
		}
	}
	if `kreg' < 2 {
		display
		mhb_omitnote, sing(`nsing') nest(`nestinfo') names(`dropped')
		if `kreg' == 0 {
			display as err "no regressors left after omitting collinear variables"
			exit 498
		}
		display as txt "model has only 1 regressor; no need to check multicollinearity"
		exit
	}
	local mvif = `mvif' / `kk'

	* ---------- display order: always decreasing, as vif ----------
	local ord ""
	forvalues i = 1/`nrow' {
		local ord `ord' `i'
	}
	mata: st_local("ord", invtokens(strofreal(order(-st_matrix("`vm'"), 1)')))
	if "`model'" == "cre" {
		// xit_vars, xt_means, then _cons; the decreasing order is kept within each equation
		local ord1 ""
		local ord2 ""
		local ord3 ""
		foreach i of local ord {
			local nm : word `i' of `xnames'
			if strpos("`nm'", "xit_vars:") == 1 {
				local ord1 `ord1' `i'
			}
			else if strpos("`nm'", "xt_means:") == 1 {
				local ord2 `ord2' `i'
			}
			else {
				local ord3 `ord3' `i'
			}
		}
		local ord `ord1' `ord2' `ord3'
	}

	* ---------- table and returned results ----------
	local estlab ""
	if "`est'" == "2sls" {
		local estlab ", 2SLS"
	}
	else if "`est'" == "fgls" {
		local estlab ", FGLS"
	}
	display
	if `nocnote' {
		display as txt "note: the model has no constant; the VIFs are uncentered"
		display
	}
	mhb_omitnote, sing(`nsing') nest(`nestinfo') names(`dropped')
	display as txt "Variance inflation factors (`vtype'), model: " upper("`model'") "`estlab'"
	display as txt "{hline 13}{c TT}{hline 22}"
	display as txt "    Variable {c |}        VIF       1/VIF"
	display as txt "{hline 13}{c +}{hline 22}"
	local j 0
	local eqold ""
	local vmin .
	local vmax 0
	foreach i of local ord {
		local v = el(`vm', `i', 1)
		local nm : word `i' of `xnames'
		if `v' > 0 {
			local ++j
			return scalar vif_`j' = `v'
			return local name_`j' "`nm'"
			// smallest and largest VIF of the rows of the table
			if `v' < `vmin' {
				local vmin = `v'
			}
			if `v' > `vmax' {
				local vmax = `v'
			}
			local shown "`nm'"
			if "`model'" == "cre" {
				local eq ""
				local pos = strpos("`nm'", ":")
				if `pos' > 0 {
					local eq = substr("`nm'", 1, `pos' - 1)
					local shown = substr("`nm'", `pos' + 1, .)
				}
				if "`eq'" != "`eqold'" {
					if `j' > 1 {
						display as txt "{hline 13}{c +}{hline 22}"
					}
					if "`eq'" != "" {
						display as res %-12s "`eq'" as txt " {c |}"
					}
					local eqold "`eq'"
				}
			}
			display as txt %-12s abbrev("`shown'", 12) " {c |}" as res %10.2f `v' %12.6f 1/`v'
		}
	}
	display as txt "{hline 13}{c +}{hline 22}"
	display as txt "    Mean VIF {c |}" as res %10.2f `mvif'
	display as txt "{hline 13}{c BT}{hline 22}"

	// r(model) is the data transformation; r(estimator) says fgls or 2sls
	local rmodel "`model'"
	if inlist("`model'", "xtgls", "pgls") {
		local rmodel "ols"
	}
	else if inlist("`model'", "fegls", "fear1") {
		local rmodel "fe"
	}
	else if inlist("`model'", "regls", "rear1") {
		local rmodel "re"
	}
	else if "`model'" == "fdgls" {
		local rmodel "fd"
	}

	return scalar vif_mean = `mvif'
	return scalar vif_min = `vmin'
	return scalar vif_max = `vmax'
	return local vif_type "`vtype'"
	return local model "`rmodel'"
	return local estimator "`est'"
end

* ------------------------------------------------------------------
* Helper: separate the (endogenous = instruments) block from the other variables
* ------------------------------------------------------------------
program define mhb_vparse, sclass
	version 13.0
	syntax anything(name=vl equalok)
	local ex ""
	local en ""
	local ins ""
	local hasiv 0
	while `"`vl'"' != "" {
		gettoken tok vl : vl, bind
		if substr(`"`tok'"', 1, 1) == "(" {
			local hasiv 1
			local inner = substr(`"`tok'"', 2, strlen(`"`tok'"') - 2)
			gettoken lhs rhs : inner, parse("=")
			local en `en' `lhs'
			local rhs = substr(`"`rhs'"', 2, .)
			local ins `ins' `rhs'
		}
		else {
			local ex `ex' `tok'
		}
	}
	sreturn local exog "`ex'"
	sreturn local endog "`en'"
	sreturn local inst "`ins'"
	sreturn local hasiv "`hasiv'"
end

* ------------------------------------------------------------------
* Helper: parse varlist from a stored command line
* ------------------------------------------------------------------
program define mhb_cmdparse, sclass
	version 13.0
	syntax varlist(ts fv) [if] [in] [fweight aweight pweight iweight]
	sreturn local varlist "`varlist'"
end

* ------------------------------------------------------------------
* Helper: is an expanded term (name of fvexpand or of e(b)) left out of the model?
* A term is left out if a part is marked o (omitted) or if it has no continuous part and all its
* factor parts are base levels. A base mark alone does not remove a term: in a#c.x or a#b without
* the main effects, 0b.a#c.x and 0b.a#1.b are estimated.
* ------------------------------------------------------------------
program define mhb_isomit, sclass
	version 13.0
	args term
	local body "`term'"
	if regexm("`body'", "^[LFDS][0-9]*\.([0-9].*)$") {
		local body = regexs(1)
	}
	local omit 0
	local nfac 0
	local nbase 0
	local ncont 0
	local parts = subinstr("`body'", "#", " ", .)
	foreach p of local parts {
		if regexm("`p'", "^[0-9]+[bn]*o[bn]*([LFDS][0-9]*)?\.") | regexm("`p'", "^c?([LFDS][0-9]*)?o([LFDS][0-9]*)?\.") {
			local omit 1
		}
		else if regexm("`p'", "^[0-9]+b([LFDS][0-9]*)?\.") {
			local ++nfac
			local ++nbase
		}
		else if regexm("`p'", "^[0-9]+(bn)?([LFDS][0-9]*)?\.") {
			local ++nfac
		}
		else {
			local ++ncont
		}
	}
	if `ncont' == 0 & `nbase' > 0 & `nbase' == `nfac' {
		local omit 1
	}
	sreturn local omit `omit'
end

* ------------------------------------------------------------------
* Helper: the variable of one expanded term (factor level, interaction, time-series operator)
* generate() is a temporary name of the caller, so the new variable lives as long as the caller
* ------------------------------------------------------------------
program define mhb_fvone, sclass
	version 13.0
	syntax anything(name=term), GENerate(name)
	if !strpos("`term'", ".") & !strpos("`term'", "#") {
		sreturn local var "`term'"
		exit
	}
	local body "`term'"
	local outop ""
	if regexm("`body'", "^([LFDS][0-9]*)\.([0-9].*)$") {
		local outop = regexs(1)
		local body = regexs(2)
	}
	local expr ""
	local parts = subinstr("`body'", "#", " ", .)
	foreach p of local parts {
		if regexm("`p'", "^([0-9]+)[bon]*([LFDS][0-9]*)?\.(.+)$") {
			local lev = regexs(1)
			local op = regexs(2)
			local v = regexs(3)
			if "`op'" != "" {
				local v "`op'.`v'"
			}
			local f "((`v' == `lev') / !missing(`v'))"
		}
		else if regexm("`p'", "^c([LFDS][0-9]*)?\.(.+)$") {
			local op = regexs(1)
			local v = regexs(2)
			if "`op'" != "" {
				local v "`op'.`v'"
			}
			local f "`v'"
		}
		else {
			local f "`p'"
		}
		if "`expr'" == "" {
			local expr "`f'"
		}
		else {
			local expr "`expr' * `f'"
		}
	}
	if "`outop'" == "" {
		quietly generate double `generate' = `expr'
	}
	else {
		tempvar base
		quietly generate double `base' = `expr'
		quietly generate double `generate' = `outop'.`base'
	}
	sreturn local var "`generate'"
end

* ------------------------------------------------------------------
* Helper: put the first-difference operator in front of the names that do not have it
* ------------------------------------------------------------------
program define mhb_dprefix, sclass
	version 13.0
	syntax anything(name=lst)
	local out ""
	foreach t of local lst {
		if regexm("`t'", "^D[0-9]*\.") {
			local out `out' `t'
		}
		else {
			local out `out' D.`t'
		}
	}
	sreturn local list "`out'"
end

* ------------------------------------------------------------------
* Helper: expand a list of variables, dropping base levels and _cons
* ------------------------------------------------------------------
program define mhb_expand, sclass
	version 13.0
	syntax anything(name=lst) [if]
	local out ""
	fvexpand `lst' `if'
	foreach t in `r(varlist)' {
		if "`t'" == "_cons" {
			continue
		}
		mhb_isomit `t'
		if `s(omit)' {
			continue
		}
		local t2 = regexr("`t'", "bn\.", ".")
		local out `out' `t2'
	}
	sreturn local list "`out'"
end

* ------------------------------------------------------------------
* Helper: parse fixed-effect terms (a, a#b, a##b); categorical variables only
* ------------------------------------------------------------------
program define mhb_fxparse, sclass
	version 13.0
	syntax anything(name=fxl)
	local terms ""
	foreach tok of local fxl {
		if strpos("`tok'", "##") {
			local sp = subinstr("`tok'", "##", " ", .)
			local nc : word count `sp'
			if `nc' != 2 {
				display as err "only one ## operator per term is supported: `tok'"
				exit 198
			}
			local c1 : word 1 of `sp'
			local c2 : word 2 of `sp'
			local terms `terms' `c1' `c2' `c1'#`c2'
		}
		else {
			local terms `terms' `tok'
		}
	}
	local nt 0
	foreach t of local terms {
		local ++nt
		local cats ""
		local parts = subinstr("`t'", "#", " ", .)
		foreach p of local parts {
			if substr("`p'", 1, 2) == "i." {
				local p = substr("`p'", 3, .)
			}
			if strpos("`p'", ".") {
				display as err "only categorical variables and their interactions are allowed in absorb() and mwfe(): `t'"
				exit 198
			}
			local cats `cats' `p'
		}
		unab cats : `cats'
		sreturn local lab`nt' "`t'"
		sreturn local cat`nt' "`cats'"
	}
	sreturn local nterm "`nt'"
end

* ------------------------------------------------------------------
* Helper: notes about omitted fixed effects / variables
* ------------------------------------------------------------------
program define mhb_omitnote
	version 13.0
	syntax [, NEST(string) NAMES(string) SING(string)]
	local any 0
	if "`sing'" != "" {
		if `sing' > 0 {
			display as txt "(`sing' singleton observation(s) dropped)"
			local any 1
		}
	}
	foreach pr of local nest {
		gettoken gj gi : pr, parse(":")
		local gi = subinstr("`gi'", ":", "", 1)
		display as txt "{bf:`gj'} omitted because {bf:`gi'} is nested within it"
		local any 1
	}
	foreach nm of local names {
		display as txt "{bf:`nm'} omitted because of collinearity"
		local any 1
	}
	if `any' {
		display
	}
end

* ------------------------------------------------------------------
* MATA utilities
* ------------------------------------------------------------------
mata:

// Group sizes; groups coded 1..G
real colvector mhb_gcount(real colvector g)
{
	real colvector o, gs
	real matrix info

	o = order(g, 1)
	gs = g[o]
	info = panelsetup(gs, 1)
	return(info[., 2] - info[., 1] :+ 1)
}

// Weighted within-group demeaning; o = order(g, 1), groups coded 1..G
real matrix mhb_gdm(real matrix X, real colvector g, real colvector w, real colvector o)
{
	real matrix Xs, M, R, info
	real colvector gs, ws

	gs = g[o]
	ws = w[o]
	Xs = X[o, .]
	info = panelsetup(gs, 1)
	M = panelsum(Xs :* ws, info) :/ panelsum(ws, info)
	R = J(rows(X), cols(X), .)
	R[o, .] = Xs - M[gs, .]
	return(R)
}

// 1 if the weight is constant within every group, else 0
real scalar mhb_wconst(string scalar gvar, string scalar wvar, string scalar touse)
{
	real colvector g, w, o, gs, ws, m
	real matrix info

	g = st_data(., gvar, touse)
	w = st_data(., wvar, touse)
	o = order(g, 1)
	gs = g[o]
	ws = w[o]
	info = panelsetup(gs, 1)
	m = panelsum(ws, info) :/ (info[., 2] - info[., 1] :+ 1)
	return(max(abs(ws - m[gs])) <= 1e-10 * max(abs(ws)))
}

// Alternating projections (Halperin): residuals of X after absorbing the terms in G
real matrix mhb_apm(real matrix X, real matrix G, real colvector w,
	real scalar tol, real scalar maxit, real scalar lg, string scalar itn)
{
	real scalar d, j, it, crit, conv
	real matrix Y, Yold, O
	real rowvector scale

	d = cols(G)
	O = J(rows(G), d, .)
	for (j = 1; j <= d; j++) {
		O[., j] = order(G[., j], 1)
	}
	Y = X
	if (d == 1) {
		return(mhb_gdm(Y, G[., 1], w, O[., 1]))
	}
	scale = 1 :+ colmax(abs(X))
	conv = 0
	for (it = 1; it <= maxit; it++) {
		Yold = Y
		for (j = 1; j <= d; j++) {
			Y = mhb_gdm(Y, G[., j], w, O[., j])
		}
		crit = max(colmax(abs(Y - Yold)) :/ scale)
		if (lg & it == 1) {
			printf("\n")
		}
		if (lg) {
			printf("{txt}APM iteration %3.0f: max rel. change = %10.3e\n", it, crit)
			displayflush()
		}
		if (crit < tol) {
			conv = 1
			break
		}
	}
	if (conv) {
		st_numscalar(itn, it)
	}
	else {
		st_numscalar(itn, -maxit)
	}
	return(Y)
}

// Recode group ids to 1..G (ascending order of the old ids)
real colvector mhb_recode(real colvector g)
{
	real colvector o, gs, f, r

	if (rows(g) == 1) {
		return(1)
	}
	o = order(g, 1)
	gs = g[o]
	f = (gs :!= (gs[1] - 1 \ gs[|1 \ rows(gs) - 1|]))
	r = J(rows(g), 1, .)
	r[o] = runningsum(f)
	return(r)
}

// 1 if every group of ga lies inside a single group of gb (ga nested in gb)
real scalar mhb_nested(real colvector ga, real colvector gb)
{
	real colvector o, gs, bs, m
	real matrix info

	o = order(ga, 1)
	gs = ga[o]
	bs = gb[o]
	info = panelsetup(gs, 1)
	m = panelsum(bs, info) :/ (info[., 2] - info[., 1] :+ 1)
	return(max(abs(bs - m[gs])) < 1e-9)
}

// VIF from the Gram matrix A of the columns (constant first when off = 1) followed by K regressors
// 1 for the columns of a correlation-scaled cross-product matrix that are not collinear with the preceding
// kept columns (sweep in the given order)
real colvector mhb_indep(real matrix R)
{
	real matrix A
	real colvector keep, a
	real scalar j, k, d

	k = rows(R)
	keep = J(k, 1, 0)
	A = R
	for (j = 1; j <= k; j++) {
		d = A[j, j]
		if (d > 1e-10) {
			keep[j] = 1
			a = A[., j]
			A = A - a * (a' / d)
		}
	}
	return(keep)
}

void mhb_vifgram(real matrix A, real scalar off, real scalar K, real scalar unc, string scalar nvif)
{
	real matrix S, R, Ri
	real colvector dg, tot, ok, idx, vf, sd, vx, kp
	real scalar m, offx

	if (unc) {
		S = A
		dg = diagonal(S)
		ok = (dg :> 0)
		offx = off
	}
	else {
		// centered: partial out the constant column
		S = A[|2, 2 \ K + 1, K + 1|] - A[|2, 1 \ K + 1, 1|] * A[|1, 2 \ 1, K + 1|] / A[1, 1]
		tot = diagonal(A[|2, 2 \ K + 1, K + 1|])
		dg = diagonal(S)
		ok = (dg :> 1e-12 :* tot) :& (tot :> 0)
		offx = 0
	}
	m = rows(S)
	vf = J(m, 1, 0)
	idx = selectindex(ok)
	if (rows(idx) > 0) {
		sd = sqrt(dg[idx])
		R = S[idx, idx] :/ (sd * sd')
		// keep the columns in the order of the model (the constant first): the later column is omitted
		kp = selectindex(mhb_indep(R))
		idx = idx[kp]
		Ri = invsym(R[kp, kp])
		vf[idx] = diagonal(Ri)
	}
	vx = vf[|offx + 1 \ offx + K|]
	if (unc & off) {
		// the constant of the uncentered VIF is reported after the regressors
		vx = (vx \ vf[1])
	}
	st_matrix(nvif, vx)
}

// Data transformation by model, applied alike to the regressors and the instruments (shared with the coefficient test)
// Returns 2 when no observation is left after dropping the singletons, else 0. Z holds the transformed columns of
// xvars and zvars, c the transformed constant and w the weights of the rows of Z.
real scalar mhb_transform(string scalar xvars, string scalar zvars, string scalar touse, string scalar wvar,
	string scalar gvars, string scalar model, string scalar nsige, string scalar nsigu,
	real scalar lg, real scalar tol, real scalar maxit, real scalar dsing,
	string scalar nres, string scalar itn, string scalar nnest,
	real matrix Z, real colvector c, real colvector w)
{
	real matrix X, Zi, G, D, A, info
	real colvector cnt, th, thi, idx, o, kpm, first, gs
	real rowvector nby, kp
	real scalar n, d, sw, sige, sigu, nsing, ndrop, i, j
	string rowvector xn, gn, zn

	nsing = 0
	st_numscalar(itn, 0)
	xn = tokens(xvars)
	X = st_data(., xn, touse)
	if (zvars != "") {
		zn = tokens(zvars)
		Zi = st_data(., zn, touse)
		X = (X, Zi)
	}
	n = rows(X)
	if (wvar == "") {
		w = J(n, 1, 1)
	}
	else {
		w = st_data(., wvar, touse)
	}

	// Fixed-effect group ids
	d = 0
	if (gvars != "") {
		gn = tokens(gvars)
		d = cols(gn)
		G = st_data(., gn, touse)
	}

	// Drop singleton groups iteratively (FE-type models)
	if (dsing & (model == "fe" | model == "twfe" | model == "mwfe")) {
		ndrop = 1
		while (ndrop > 0) {
			kpm = J(rows(G), 1, 1)
			for (j = 1; j <= d; j++) {
				cnt = mhb_gcount(G[., j])
				kpm = kpm :& (cnt[G[., j]] :> 1)
			}
			ndrop = rows(G) - sum(kpm)
			if (ndrop > 0) {
				nsing = nsing + ndrop
				idx = selectindex(kpm)
				if (rows(idx) == 0) {
					st_matrix(nres, (2, 0, 0, nsing))
					return(2)
				}
				X = X[idx, .]
				w = w[idx]
				G = G[idx, .]
				for (j = 1; j <= d; j++) {
					G[., j] = mhb_recode(G[., j])
				}
			}
		}
		n = rows(X)
	}

	// Multi-way FE: drop a fixed effect when a finer one is nested within it
	if (model == "twfe" | model == "mwfe") {
		nby = J(1, d, 0)
		for (i = 1; i < d; i++) {
			for (j = i + 1; j <= d; j++) {
				if (nby[i] == 0 & nby[j] == 0) {
					if (mhb_nested(G[., i], G[., j])) {
						nby[j] = i
					}
					else if (mhb_nested(G[., j], G[., i])) {
						nby[i] = j
					}
				}
			}
		}
		kp = selectindex(nby :== 0)
		G = G[., kp]
		d = cols(G)
		st_matrix(nnest, nby)
	}

	// Data transformation
	if (model == "ols") {
		Z = X
		c = J(n, 1, 1)
	}
	else if (model == "re") {
		sige = st_numscalar(nsige)
		sigu = st_numscalar(nsigu)
		cnt = mhb_gcount(G[., 1])
		o = order(G[., 1], 1)
		D = mhb_gdm(X, G[., 1], w, o)
		th = 1 :- sqrt(sige^2 :/ (cnt :* sigu^2 :+ sige^2))
		thi = th[G[., 1]]
		Z = X - (X - D) :* thi
		c = 1 :- thi
	}
	else if (model == "be") {
		// between: one row per panel, the panel means (regressors and instruments)
		o = order(G[., 1], 1)
		gs = G[o, 1]
		info = panelsetup(gs, 1)
		D = mhb_gdm(X, G[., 1], w, o)
		A = X - D
		first = o[info[., 1]]
		Z = A[first, .]
		n = rows(Z)
		w = J(n, 1, 1)
		c = J(n, 1, 1)
	}
	else {
		Z = mhb_apm(X, G, w, tol, maxit, lg, itn)
		Z = Z :+ colsum(X :* w) :/ sum(w)
		c = J(n, 1, 1)
	}
	sw = sum(w)
	st_matrix(nres, (0, n, sw, nsing))
	return(0)
}

// Main routine: transform data by model (and project on the instruments for 2SLS), then the VIF
void mhb_run(string scalar xvars, string scalar zvars, string scalar touse, string scalar wvar,
	string scalar gvars, string scalar model,
	real scalar unc, real scalar cons, string scalar nsige, string scalar nsigu,
	real scalar lg, real scalar tol, real scalar maxit, real scalar dsing,
	string scalar nres, string scalar nvif, string scalar itn,
	string scalar nnest)
{
	real matrix Z, A, Xf, Zf, ZZ, XZ
	real colvector c, w
	real scalar n, K, L, st
	string rowvector xn, zn

	xn = tokens(xvars)
	K = cols(xn)
	L = 0
	if (zvars != "") {
		zn = tokens(zvars)
		L = cols(zn)
	}
	st = mhb_transform(xvars, zvars, touse, wvar, gvars, model, nsige, nsigu, lg, tol, maxit, dsing, nres, itn, nnest, Z, c, w)
	if (st != 0) {
		return
	}

	// Gram matrix: columns (constant first) of the regressors, or of their projection on the instruments
	n = rows(Z)
	Xf = Z[|1, 1 \ n, K|]
	if (L > 0) {
		Zf = Z[|1, K + 1 \ n, K + L|]
		if (cons) {
			Xf = (c, Xf)
			Zf = (c, Zf)
		}
		ZZ = cross(Zf, w, Zf)
		XZ = cross(Xf, w, Zf)
		A = XZ * invsym(ZZ) * XZ'
	}
	else {
		if (cons) {
			Xf = (c, Xf)
		}
		A = cross(Xf, w, Xf)
	}
	mhb_vifgram(A, cons, K, unc, nvif)
}

// xtregar: Baltagi-Wu AR(1) transformation (unequally spaced panels), then
// fear1: within transformation without the first observation of each panel, centered VIF
// rear1: GLS transformation with theta_i, uncentered VIF with the transformed constant
void mhb_ar1(string scalar xvars, string scalar touse, string scalar wvar, string scalar gvar,
	string scalar tvar, string scalar model, real scalar delta, string scalar nrho,
	string scalar nsige, string scalar nsigu, string scalar nvif)
{
	real matrix X, Z, info, Zi, Xc
	real colvector g, t, w, o, c, first, keep, wi, gi, ci
	real scalar rho, K, N, i, j, a, b, d, q, f, g2, theta, se, su

	X = st_data(., tokens(xvars), touse)
	g = st_data(., gvar, touse)
	t = st_data(., tvar, touse)
	N = rows(X)
	K = cols(X)
	if (wvar == "") {
		w = J(N, 1, 1)
	}
	else {
		w = st_data(., wvar, touse)
	}
	o = order((g, t), (1, 2))
	X = X[o, .]
	g = g[o]
	t = t[o]
	w = w[o]
	rho = st_numscalar(nrho)

	// Z and c: the transformed regressors and constant
	Z = J(N, K, 0)
	c = J(N, 1, 0)
	first = J(N, 1, 0)
	info = panelsetup(g, 1)
	for (i = 1; i <= rows(info); i++) {
		a = info[i, 1]
		b = info[i, 2]
		first[a] = 1
		Z[a, .] = sqrt(1 - rho^2) * X[a, .]
		c[a] = sqrt(1 - rho^2)
		for (j = a + 1; j <= b; j++) {
			d = (t[j] - t[j - 1]) / delta
			q = rho^d
			f = sqrt((1 - rho^2) / (1 - rho^(2 * d)))
			Z[j, .] = f * (X[j, .] - q * X[j - 1, .])
			c[j] = f * (1 - q)
		}
	}

	if (model == "fear1") {
		keep = selectindex(first :== 0)
		Z = Z[keep, .]
		g = g[keep]
		w = w[keep]
		Xc = J(rows(Z), K, 0)
		info = panelsetup(g, 1)
		for (i = 1; i <= rows(info); i++) {
			a = info[i, 1]
			b = info[i, 2]
			Zi = Z[|a, 1 \ b, K|]
			wi = w[|a \ b|]
			Xc[|a, 1 \ b, K|] = Zi :- colsum(Zi :* wi) / sum(wi)
		}
		// the grand mean is added back, as in the within estimator
		Xc = Xc :+ colsum(Z :* w) / sum(w)
		Xc = (J(rows(Xc), 1, 1), Xc)
		mhb_vifgram(cross(Xc, w, Xc), 1, K, 0, nvif)
	}
	else {
		// sigma_mu of Baltagi-Wu is e(sigma_u) * sqrt(1 - rho^2)
		se = st_numscalar(nsige)
		su = st_numscalar(nsigu) * sqrt(1 - rho^2)
		for (i = 1; i <= rows(info); i++) {
			a = info[i, 1]
			b = info[i, 2]
			Zi = Z[|a, 1 \ b, K|]
			ci = c[|a \ b|]
			gi = ci / sqrt(1 - rho^2)
			g2 = cross(gi, gi)
			theta = 1 - se / sqrt(g2 * su^2 + se^2)
			Z[|a, 1 \ b, K|] = Zi - theta * gi * (cross(gi, Zi) / g2)
			c[|a \ b|] = ci - theta * gi * (cross(gi, ci) / g2)
		}
		Xc = (c, Z)
		mhb_vifgram(cross(Xc, w, Xc), 1, K, 1, nvif)
	}
}

// Helmert matrix, (T-1) x T: row r has 1/sqrt(r(r+1)) in the first r columns and -r/sqrt(r(r+1)) in column r+1
real matrix mhb_helmert(real scalar T)
{
	real matrix H
	real scalar r, t

	H = J(T - 1, T, 0)
	for (r = 1; r <= T - 1; r++) {
		for (t = 1; t <= r; t++) {
			H[r, t] = 1 / sqrt(r * (r + 1))
		}
		H[r, r + 1] = -r / sqrt(r * (r + 1))
	}
	return(H)
}

// FGLS: Gram matrix sum_i X_i' Omega_i^-1 X_i of the regressors (constant first)
// xtgls: balanced panels only, Omega = Sigma kron Gamma(rho).
// xtgls2: balanced or unbalanced panels; Omega_i is the sub-matrix of the stored Omega on the time values observed by
// panel i (fegls: Helmert matrix of the periods of the panel applied to the sub-matrix of the T x T e(Omega)).
// fdgls: the regressors of e(b) and the sample are already first-differenced (D.x), so Omega_D applies directly.
real scalar mhb_fgls_gram(string scalar xvars, string scalar touse, string scalar wvar,
	string scalar ivar, string scalar tvar, string scalar kind, string scalar nom, string scalar nom2,
	string scalar rholist, real scalar cons, real matrix A, real scalar n)
{
	real matrix X, Xa, Om, Om2, Mt, Xi, Xp, info, Sinv, tm, Ri
	real colvector w, id, tt, o, cnt, cvec, tdist, ti, idx
	real rowvector rhos
	real scalar K, N, T, Tn, Ti, m, i, j, t, rho
	string rowvector xn

	xn = tokens(xvars)
	K = cols(xn)
	X = st_data(., xn, touse)
	id = st_data(., ivar, touse)
	tt = st_data(., tvar, touse)
	n = rows(X)
	if (wvar == "") {
		w = J(n, 1, 1)
	}
	else {
		w = st_data(., wvar, touse)
	}
	o = order((id, tt), (1, 2))
	X = X[o, .]
	w = w[o]
	id = id[o]
	tt = tt[o]
	info = panelsetup(id, 1)
	N = rows(info)
	cnt = info[., 2] - info[., 1] :+ 1
	Om = st_matrix(nom)

	// Weights: rows (and the constant) are multiplied by the square root of the weights
	cvec = J(n, 1, 1)
	if (wvar != "") {
		X = X :* sqrt(w)
		cvec = sqrt(w)
	}
	if (cons) {
		Xa = (cvec, X)
	}
	else {
		Xa = X
	}
	m = cols(Xa)
	A = J(m, m, 0)

	if (kind == "xtgls") {
		T = cnt[1]
		if (min(cnt) != max(cnt)) {
			return(3)
		}
		tm = colshape(tt, T)
		for (i = 2; i <= N; i++) {
			if (max(abs(tm[i, .] - tm[1, .])) > 0) {
				return(3)
			}
		}
		// Omega = Sigma (N x N) kron Gamma(rho); Gamma^-1 is applied through the Prais-Winsten transformation
		if (rows(Om) != N | cols(Om) != N) {
			return(4)
		}
		rhos = strtoreal(tokens(rholist))
		if (cols(rhos) == 0) {
			rhos = J(1, N, 0)
		}
		else if (cols(rhos) == 1) {
			rhos = J(1, N, rhos[1])
		}
		else if (cols(rhos) != N) {
			return(4)
		}
		Xp = Xa
		for (i = 1; i <= N; i++) {
			rho = rhos[i]
			Xi = Xa[|info[i, 1], 1 \ info[i, 2], m|]
			Mt = Xi
			Mt[|2, 1 \ T, m|] = Xi[|2, 1 \ T, m|] - rho * Xi[|1, 1 \ T - 1, m|]
			Mt[1, .] = sqrt(max((0, 1 - rho^2))) * Xi[1, .]
			Xp[|info[i, 1], 1 \ info[i, 2], m|] = Mt
		}
		Sinv = pinv(Om)
		for (i = 1; i <= N; i++) {
			for (j = 1; j <= N; j++) {
				if (Sinv[i, j] != 0) {
					A = A + Sinv[i, j] * cross(Xp[|info[i, 1], 1 \ info[i, 2], m|], Xp[|info[j, 1], 1 \ info[j, 2], m|])
				}
			}
		}
	}
	else {
		// xtgls2: the time values of the sample index the rows of Omega
		tdist = uniqrows(tt)
		Tn = rows(tdist)
		if (kind == "fegls") {
			Om2 = st_matrix(nom2)
			if (rows(Om2) != Tn | cols(Om2) != Tn) {
				return(4)
			}
		}
		else if (rows(Om) != Tn | cols(Om) != Tn) {
			return(4)
		}
		for (i = 1; i <= N; i++) {
			Ti = cnt[i]
			ti = tt[|info[i, 1] \ info[i, 2]|]
			idx = J(Ti, 1, .)
			for (t = 1; t <= Ti; t++) {
				idx[t] = sum(tdist :< ti[t]) + 1
			}
			Xi = Xa[|info[i, 1], 1 \ info[i, 2], m|]
			if (kind == "fegls") {
				if (Ti < 2) {
					continue
				}
				Mt = mhb_helmert(Ti)
				Ri = Mt * Om2[idx, idx] * Mt'
				Xi = Mt * Xi
			}
			else {
				Ri = Om[idx, idx]
			}
			A = A + Xi' * pinv(Ri) * Xi
		}
	}

	return(0)
}

// FGLS: the VIF from the Gram matrix of the regressors
void mhb_fgls(string scalar xvars, string scalar touse, string scalar wvar,
	string scalar ivar, string scalar tvar, string scalar kind, string scalar nom, string scalar nom2,
	string scalar rholist, real scalar cons, string scalar nres, string scalar nvif)
{
	real matrix A
	real scalar n, st

	st = mhb_fgls_gram(xvars, touse, wvar, ivar, tvar, kind, nom, nom2, rholist, cons, A, n)
	if (st != 0) {
		st_matrix(nres, (st, n, 0, 0))
		return
	}
	mhb_vifgram(A, cons, cols(tokens(xvars)), 1, nvif)
	st_matrix(nres, (0, n, 0, 0))
}

// Number of non-zero pivots of invsym(A): the rank of a symmetric positive semidefinite matrix
real scalar mhb_rank(real matrix A)
{
	return(sum(diagonal(invsym(A)) :!= 0))
}

// Variance components of the random-effects model by the Swamy-Arora procedure (as xtreg, re and xtivreg, re)
// OLS (zvars empty): xtreg, re, with the harmonic mean of the T_i.
// 2SLS (zvars = exogenous variables and instruments): xtivreg, re (G2SLS), with the between 2SLS weighted by T_i.
void mhb_sigma_sa(string scalar yvar, string scalar xvars, string scalar zvars, string scalar touse,
	string scalar gvar, string scalar nsige, string scalar nsigu)
{
	real matrix R, E, Rm, Em, Rw, Ew, Rc, Ec, info, A, B, RE, EE
	real colvector y, g, o, Tw, ym, yw, bw, bb, uw, ub
	real scalar N, n, Kw, Kb, se2, su2, tbar, ssb, rr
	real scalar iv

	y = st_data(., yvar, touse)
	R = st_data(., tokens(xvars), touse)
	iv = (zvars != "")
	if (iv) {
		E = st_data(., tokens(zvars), touse)
	}
	else {
		E = R
	}
	g = st_data(., gvar, touse)
	o = order(g, 1)
	y = y[o]
	R = R[o, .]
	E = E[o, .]
	g = g[o]
	N = rows(y)
	info = panelsetup(g, 1)
	n = rows(info)
	Tw = info[., 2] - info[., 1] :+ 1
	ym = panelsum(y, info) :/ Tw
	Rm = panelsum(R, info) :/ Tw
	Em = panelsum(E, info) :/ Tw
	yw = y - ym[g]
	Rw = R - Rm[g, .]
	Ew = E - Em[g, .]

	// within estimator and sigma_e
	if (iv) {
		RE = cross(Rw, Ew)
		EE = invsym(cross(Ew, Ew))
		A = RE * EE * RE'
		bw = invsym(A) * RE * EE * cross(Ew, yw)
	}
	else {
		A = cross(Rw, Rw)
		bw = invsym(A) * cross(Rw, yw)
	}
	Kw = mhb_rank(A)
	uw = yw - Rw * bw
	se2 = sum(uw:^2) / (N - n - Kw)

	// between estimator and sigma_u
	Rc = (J(n, 1, 1), Rm)
	if (iv) {
		Ec = (J(n, 1, 1), Em)
		RE = cross(Rc, Tw, Ec)
		EE = invsym(cross(Ec, Tw, Ec))
		B = RE * EE * RE'
		bb = invsym(B) * RE * EE * cross(Ec, Tw, ym)
		Kb = mhb_rank(B)
		ub = ym - Rc * bb
		ssb = sum(Tw :* ub:^2)
		rr = trace(invsym(cross(Rc, Tw, Rc)) * cross(Rc, Tw:^2, Rc))
		su2 = max((0, (ssb - (n - Kb) * se2) / (N - rr)))
	}
	else {
		B = cross(Rc, Rc)
		bb = invsym(B) * cross(Rc, ym)
		Kb = mhb_rank(B)
		ub = ym - Rc * bb
		ssb = sum(ub:^2)
		tbar = n / sum(1 :/ Tw)
		su2 = max((0, ssb / (n - Kb) - se2 / tbar))
	}
	st_numscalar(nsige, sqrt(se2))
	st_numscalar(nsigu, sqrt(su2))
}

// CRE: 1 for the panel means that are not collinear with the constant, the regressors and the preceding means
void mhb_keepmeans(string scalar xvars, string scalar mvars, string scalar touse, string scalar nkeep)
{
	real matrix X, M, A, Ai
	real colvector d
	real scalar K, Km

	X = st_data(., tokens(xvars), touse)
	M = st_data(., tokens(mvars), touse)
	K = cols(X)
	Km = cols(M)
	A = (J(rows(X), 1, 1), X, M)
	Ai = invsym(cross(A, A))
	d = diagonal(Ai)
	st_matrix(nkeep, (d[|K + 2 \ K + 1 + Km|] :!= 0)')
}

end
