*! xtvif version 0.0.1  10dec2026
*! Manh Hoang-Ba, hbmanh9492@gmail.com
*! Variance inflation factors for OLS, FE, RE, TWFE and MWFE panel data estimators
version 13.0

* ------------------------------------------------------------------
* xtvif
* ------------------------------------------------------------------
program define xtvif, rclass sortpreserve
	version 13.0
	syntax [anything(name=vlist id="varlist")] [if] [in] [fweight aweight pweight iweight] ///
		[, OLS FE RE MWFE(string) HDFE(string) NOConstants UNcentered ///
		LOG NOLOG SORT KEEPSINGleton ///
		TOLerance(real 1e-8) ITERate(integer 300)]

	tempvar wv
	tempname vm nres itn ws ss1 ss2 ehold nnest
	local post = (`"`vlist'"' == "")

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

	* ---------- model, sample, fixed-effect terms ----------
	if `post' {
		// After an estimation command
		if `"`e(cmd)'"' == "" {
			display as err "no estimation results found; specify a varlist"
			exit 301
		}
		if "`ols'`fe'`re'`mwfe'" != "" {
			display as err "ols, fe, re and mwfe() are not allowed after an estimation command"
			exit 198
		}
		if `"`if'`in'"' != "" | "`weight'" != "" {
			display as err "if, in and weight are not allowed after an estimation command"
			exit 198
		}
		local cmd "`e(cmd)'"
		if !inlist("`cmd'", "regress", "xtreg", "areg", "reghdfe") {
			display as err "xtvif does not support e(cmd) = `cmd'"
			exit 301
		}
		local cl `"`e(cmdline)'"'
		gettoken cmdname cl : cl
		gettoken before after : cl, parse(",") bind
		mhb_cmdparse `before'
		local varlist `"`s(varlist)'"'
		if regexm(`"`after'"', "(^|[ ,])noc") {
			local noconstants "noconstants"
		}
		local absopt ""
		if regexm(`"`after'"', "[ ,]abs[a-z]*\(([^)]*)\)") {
			local absopt = regexs(1)
		}

		local pnl ""
		local absv ""
		if "`cmd'" == "xtreg" {
			local model "`e(model)'"
			if !inlist("`model'", "fe", "re") {
				display as err "after xtreg, xtvif supports only the fe and re estimators"
				exit 301
			}
			local pnl "`e(ivar)'"
			if "`model'" == "re" {
				scalar `ss1' = e(sigma_e)
				scalar `ss2' = e(sigma_u)
			}
			else {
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

		if "`model'" == "re" {
			local fxlist "`pnl'"
		}
		else {
			local fxlist "`pnl' `absv'"
			local fxlist : list uniq fxlist
		}

		tempvar touse
		qui gen byte `touse' = e(sample)
		local weight "`e(wtype)'"
		local exp `"`e(wexp)'"'
	}
	else {
		// Stand-alone use: parse varlist (ts and fv allowed, at least 2 variables)
		mhb_cmdparse `vlist'
		local varlist `"`s(varlist)'"'
		local nv : word count `varlist'
		if `nv' < 2 {
			display as err "too few variables specified"
			exit 102
		}
		marksample touse
		local nopt : word count `ols' `fe' `re'
		if "`mwfe'" != "" {
			local ++nopt
		}
		if `nopt' > 1 {
			display as err "specify only one of ols, fe, re and mwfe()"
			exit 198
		}
		if "`mwfe'" != "" {
			local fxlist "`mwfe'"
		}
		else if "`fe'`re'" != "" {
			capture qui xtset
			if _rc | "`r(panelvar)'" == "" {
				display as err "panel variable not set; use xtset"
				exit 459
			}
			local fxlist "`r(panelvar)'"
			if "`re'" != "" {
				local model "re"
			}
			else {
				local chkw 1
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
	if "`model'" == "re" {
		if `nterm' != 1 {
			display as err "the re model needs exactly one panel variable"
			exit 198
		}
	}
	else {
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

	* ---------- weights ----------
	local wvname ""
	if "`weight'" != "" {
		if "`model'" == "re" {
			display as err "weights are not allowed with re"
			exit 101
		}
		if "`weight'" == "iweight" & "`model'" != "ols" {
			display as err "iweights are allowed only with ols"
			exit 101
		}
		qui gen double `wv' `exp' if `touse'
		qui count if `touse' & (`wv' < 0)
		if r(N) > 0 {
			display as err "negative weights encountered"
			exit 402
		}
		if "`weight'" == "fweight" {
			qui count if `touse' & `wv' != int(`wv')
			if r(N) > 0 {
				display as err "fweights must be integers"
				exit 401
			}
		}
		qui replace `touse' = 0 if `wv' == 0 | missing(`wv')
		local wvname "`wv'"
	}
	qui count if `touse'
	if r(N) == 0 {
		display as err "no observations"
		exit 2000
	}

	* ---------- regressors ----------
	gettoken yvar xvars : varlist
	fvexpand `xvars' if `touse'
	local xexp `r(varlist)'
	local xnames ""
	foreach t of local xexp {
		if regexm("`t'", "[0-9]+[bo]\.") {
			continue
		}
		local xnames `xnames' `t'
	}
	local nx : word count `xnames'
	if `nx' == 0 {
		display as err "no regressors left after removing base levels"
		exit 198
	}
	fvrevar `xnames'
	local xv `r(varlist)'

	* ---------- group ids of the fixed-effect terms ----------
	local gids ""
	forvalues j = 1/`nterm' {
		tempvar g`j'
		qui egen long `g`j'' = group(`tcat`j'') if `touse'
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

	* ---------- sigma_e, sigma_u for RE (stand-alone) ----------
	if "`model'" == "re" & !`post' {
		_estimates hold `ehold', restore nullok
		qui xtreg `varlist' if `touse', re
		scalar `ss1' = e(sigma_e)
		scalar `ss2' = e(sigma_u)
	}

	* ---------- VIF type and constant ----------
	local unc = ("`uncentered'" != "") | ("`noconstants'" != "")
	if "`model'" == "re" {
		local unc 1
	}
	local cons = ("`noconstants'" == "")
	local vtype = cond(`unc', "uncentered", "centered")
	local dsing = ("`keepsingleton'" == "")

	* ---------- log default: off after estimation, on stand-alone ----------
	local lg = cond(`post', 0, 1)
	if "`log'" != "" {
		local lg 1
	}
	if "`nolog'" != "" {
		local lg 0
	}

	* ---------- compute ----------
	mata: mhb_run("`xv'", "`touse'", "`wvname'", "`gids'", "`model'", `unc', `cons', "`ss1'", "`ss2'", `lg', `tolerance', `iterate', `dsing', "`nres'", "`vm'", "`itn'", "`nnest'")

	if el(`nres', 1, 1) == 2 {
		display as err "no observations left after dropping singletons"
		exit 2000
	}
	local nsing = el(`nres', 1, 4)
	local nestinfo ""
	if "`model'" == "twfe" | "`model'" == "mwfe" {
		forvalues j = 1/`nterm' {
			local nby = el(`nnest', 1, `j')
			if `nby' > 0 {
				local nestinfo `nestinfo' `tlab`j'':`tlab`nby''
			}
		}
	}
	if scalar(`itn') < 0 {
		display as err "convergence not achieved"
	}

	* ---------- kept and omitted regressors ----------
	local kk 0
	local mvif 0
	local dropped ""
	forvalues i = 1/`nx' {
		local v = el(`vm', `i', 1)
		local nm : word `i' of `xnames'
		if `v' > 0 {
			local ++kk
			local mvif = `mvif' + `v'
		}
		else {
			local dropped `dropped' `nm'
		}
	}
	if `kk' < 2 {
		display
		mhb_omitnote, sing(`nsing') nest(`nestinfo') names(`dropped')
		if `kk' == 0 {
			display as err "no regressors left after omitting collinear variables"
			exit 498
		}
		display as txt "model has only 1 regressor; no need to check multicollinearity"
		exit
	}
	local mvif = `mvif' / `kk'

	* ---------- display order ----------
	local ord ""
	forvalues i = 1/`nx' {
		local ord `ord' `i'
	}
	if "`sort'" != "" {
		mata: st_local("ord", invtokens(strofreal(order(-st_matrix("`vm'"), 1)')))
	}

	* ---------- table and returned results ----------
	display
	mhb_omitnote, sing(`nsing') nest(`nestinfo') names(`dropped')
	display as txt "Variance inflation factors (`vtype'), model: " upper("`model'")
	display as txt "{hline 13}{c TT}{hline 22}"
	display as txt "    Variable {c |}        VIF       1/VIF"
	display as txt "{hline 13}{c +}{hline 22}"
	local j 0
	foreach i of local ord {
		local v = el(`vm', `i', 1)
		local nm : word `i' of `xnames'
		if `v' > 0 {
			local ++j
			return scalar vif_`j' = `v'
			return local name_`j' "`nm'"
			display as txt %-12s abbrev("`nm'", 12) " {c |}" as res %10.2f `v' %12.6f 1/`v'
		}
	}
	display as txt "{hline 13}{c +}{hline 22}"
	display as txt "    Mean VIF {c |}" as res %10.2f `mvif'
	display as txt "{hline 13}{c BT}{hline 22}"

	return scalar vif_mean = `mvif'
	return local vif_type "`vtype'"
	return local model "`model'"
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

// Main routine: transform data by model, then VIF from the inverse correlation matrix
void mhb_run(string scalar xvars, string scalar touse, string scalar wvar,
	string scalar gvars, string scalar model,
	real scalar unc, real scalar cons, string scalar nsige, string scalar nsigu,
	real scalar lg, real scalar tol, real scalar maxit, real scalar dsing,
	string scalar nres, string scalar nvif, string scalar itn,
	string scalar nnest)
{
	real matrix X, Z, G, D, A, S, R, Ri
	real colvector w, cnt, th, thi, c, dg, tot, vf, vx, idx, o, ok, sd, kpm
	real rowvector nby, kp, mu
	real scalar n, K, d, m, off, status, sw, sige, sigu, nsing, ndrop, i, j
	string rowvector xn, gn

	status = 0
	nsing = 0
	st_numscalar(itn, 0)
	xn = tokens(xvars)
	K = cols(xn)
	X = st_data(., xn, touse)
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
					return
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
	else {
		Z = mhb_apm(X, G, w, tol, maxit, lg, itn)
		Z = Z :+ colsum(X :* w) :/ sum(w)
		c = J(n, 1, 1)
	}

	// Cross-product matrix and valid columns
	sw = sum(w)
	if (unc) {
		if (cons) {
			A = (c, Z)
			off = 1
		}
		else {
			A = Z
			off = 0
		}
		S = cross(A, w, A)
		dg = diagonal(S)
		ok = (dg :> 0)
	}
	else {
		off = 0
		A = Z
		mu = colsum(Z :* w) :/ sw
		S = cross(Z, w, Z)
		tot = diagonal(S)
		S = S - sw * (mu' * mu)
		dg = diagonal(S)
		ok = (dg :> 1e-12 :* tot) :& (tot :> 0)
	}

	// VIF_k = k-th diagonal element of the inverse correlation matrix
	m = cols(A)
	vf = J(m, 1, 0)
	idx = selectindex(ok)
	if (rows(idx) > 0) {
		sd = sqrt(dg[idx])
		R = S[idx, idx] :/ (sd * sd')
		Ri = invsym(R)
		vf[idx] = diagonal(Ri)
	}
	vx = vf[|off + 1 \ off + K|]

	st_matrix(nvif, vx)
	st_matrix(nres, (status, n, sw, nsing))
}

end
