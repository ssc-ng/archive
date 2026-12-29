*! version 0.0.1  27dec2026  Manh Hoang-Ba
*! Wooldridge robust test for serial correlation in panel data
*! Version history
*! 27dec2026 - v 0.0.1 - first-time contribution
*

program define xtar1, rclass sortpreserve
	version 14

	syntax [, WIthin STRICTexog Lags(integer 1)]

	* ---- checks ----
	if "`e(cmd)'" != "regress" & "`e(cmd)'" != "xtreg" {
		di as err "xtar1 works only after regress or xtreg"
		exit 301
	}
	if "`e(wtype)'" != "" {
		di as err "weights are not supported"
		exit 101
	}
	qui xtset
	local id "`r(panelvar)'"
	local tvar "`r(timevar)'"
	if "`tvar'" == "" {
		di as err "time variable not specified"
		exit 498
	}

	if "`e(cmd)'" == "regress" {
		local method "pols"
	}
	else if "`e(model)'" == "fe" {
		local method = cond("`within'" != "", "within", "fd")
	}
	else if "`e(model)'" == "re" {
		local method "re"
	}
	else {
		di as err "only xtreg, fe and xtreg, re are supported"
		exit 198
	}
	if "`within'" != "" & "`method'" != "within" {
		di as err "within is allowed only after xtreg, fe"
		exit 198
	}

	if `lags' < 1 {
		di as err "lags() must be a positive integer"
		exit 198
	}
	if `lags' > 1 & ("`method'" == "fd" | "`method'" == "within") {
		di as err "lags() > 1 is allowed only for pols and re"
		exit 198
	}
	if "`strictexog'" != "" & "`method'" != "pols" {
		di as err "strictexog is allowed only after regress"
		exit 198
	}
	* ---- information from the estimation ----
	tempvar touse res y
	qui gen byte `touse' = e(sample)
	local depvar "`e(depvar)'"
	local names : colnames e(b)
	local needlag = ("`method'" != "pols" | "`strictexog'" != "")

	* lagged dependent variable violates strict exogeneity
	if `needlag' {
		local ybase = substr("`depvar'", strrpos("`depvar'", ".") + 1, .)
		foreach term of local names {
			local parts : subinstr local term "#" " ", all
			foreach part of local parts {
				local dot = strrpos("`part'", ".")
				if `dot' > 0 {
					local pre = lower(substr("`part'", 1, `dot' - 1))
					local base = substr("`part'", `dot' + 1, .)
					if "`base'" == "`ybase'" & strpos("`pre'", "l") > 0 {
						di as err "lagged dependent variable: strict exogeneity fails"
						exit 498
					}
				}
			}
		}
	}

	* residuals available from predict
	if "`method'" == "pols" {
		qui predict double `res' if `touse', residuals
	}
	else if "`method'" == "within" {
		qui predict double `res' if `touse', e
	}
	else if "`method'" == "re" {
		qui predict double `res' if `touse', ue
		local se2 = e(sigma_e)^2
		local su2x = e(sigma_u)^2
	}

	* regressors in levels (factor and time-series terms become columns)
	fvrevar `depvar'
	local src "`r(varlist)'"
	qui gen double `y' = `src' if `touse'
	local hascons 0
	local xvars
	foreach term of local names {
		if "`term'" == "_cons" {
			local hascons 1
			continue
		}
		_ms_parse_parts `term'
		if r(omit) {
			continue
		}
		fvrevar `term'
		local src "`r(varlist)'"
		tempvar v
		qui gen double `v' = `src' if `touse'
		local xvars `xvars' `v'
	}

	tempname ehold
	_estimates hold `ehold', restore

	* ---- method-specific residuals ----
	tempvar T
	qui egen double `T' = total(`touse'), by(`id')

	if "`method'" == "fd" {
		tempvar dy
		qui gen double `dy' = D.`y'
		local dx
		foreach v of local xvars {
			tempvar d
			qui gen double `d' = D.`v'
			local dx `dx' `d'
		}
		if "`dx'" == "" {
			qui gen double `res' = `dy'
		}
		else {
			qui regress `dy' `dx', noconstant
			qui predict double `res' if e(sample), residuals
		}
	}

	if "`method'" == "re" {
		tempvar first ybar bb ew vbar theta
		qui egen byte `first' = tag(`id') if `touse'
		qui egen double `ybar' = mean(`y') if `touse', by(`id')
		local xbar
		foreach v of local xvars {
			tempvar m
			qui egen double `m' = mean(`v') if `touse', by(`id')
			local xbar `xbar' `m'
		}
		* between regression and Swamy-Arora variance components
		local bcons
		if !`hascons' {
			local bcons "noconstant"
		}
		qui regress `ybar' `xbar' if `first' == 1, `bcons'
		qui predict double `bb' if `first' == 1, residuals
		local rssb = e(rss)
		local dfb = e(df_r)
		qui summarize `T' if `first' == 1, meanonly
		local npan = r(N)
		local nobs = r(sum)
		tempvar invT
		qui gen double `invT' = 1/`T' if `first' == 1
		qui summarize `invT', meanonly
		local minvT = r(mean)
		local su2 = max(0, `rssb'/`dfb' - `se2'*`minvT')
		if reldif(`su2', `su2x') > 1e-5 {
			di as err "variance components differ from default xtreg, re"
			di as err "(options sa or mle are not supported)"
			exit 498
		}
		qui xtreg `y' `xvars' if `touse', fe
		qui predict double `ew' if `touse', e
		qui gen double `theta' = 1 - sqrt(`se2'/(`T'*`su2' + `se2')) if `touse'
		qui egen double `vbar' = mean(`res') if `touse', by(`id')
		qui replace `res' = `res' - `theta'*`vbar'
	}

	* ---- auxiliary regression ----
	local lagvars
	forvalues k = 1/`lags' {
		tempvar l
		qui gen double `l' = L`k'.`res' if `touse'
		local lagvars `lagvars' `l'
	}

	local ndrop 0
	local balanced 0
	if "`method'" == "within" {
		tempvar z
		qui count if `touse' & `T' < 3
		local ndrop = r(N)
		qui gen double `z' = `res' + `lagvars'/(`T' - 1) if `touse' & `T' >= 3
		qui summarize `T' if `touse' & `T' >= 3, meanonly
		if r(N) == 0 {
			error 2001
		}
		local balanced = (r(min) == r(max))
		local Tbal = r(min)
	}

	tempname F df df_r p coef h0 b
	scalar `h0' = 0

	if "`method'" != "re" {
		if "`method'" == "pols" & "`strictexog'" == "" {
			local pcons
			if !`hascons' {
				local pcons "noconstant"
			}
			qui regress `y' `xvars' `lagvars' if `touse', `pcons' vce(cluster `id')
		}
		else if "`method'" == "within" {
			qui regress `z' `lagvars', noconstant vce(cluster `id')
		}
		else {
			qui regress `res' `lagvars' if `touse', noconstant vce(cluster `id')
		}
		local N = e(N)
		local G = e(N_clust)
		if "`method'" == "fd" {
			scalar `h0' = -0.5
			qui test `lagvars' == -0.5
		}
		else {
			qui test `lagvars'
		}
		scalar `F' = r(F)
		scalar `df' = r(df)
		scalar `df_r' = r(df_r)
		scalar `p' = r(p)
		if `lags' == 1 {
			scalar `coef' = _b[`lagvars']
		}
		if "`method'" == "within" & `balanced' {
			scalar `h0' = -1/(`Tbal' - 1)
			scalar `coef' = `coef' + `h0'
		}
	}
	else {
		* variance adjusted for the estimated theta
		qui regress `res' `lagvars' if `touse', noconstant
		matrix `b' = e(b)
		local N = e(N)
		local k = e(df_m)
		tempvar samp r ni pe pu ai bi adj ssw
		qui gen byte `samp' = e(sample)
		qui predict double `r' if `samp', residuals
		qui egen double `ni' = total(`samp'), by(`id')
		qui count if `first' == 1 & `ni' > 0
		local G = r(N)
		qui egen double `ssw' = total(`ew'^2), by(`id')
		qui gen double `pe' = (`ssw' - (`T' - 1)*`se2')/(`nobs' - `npan') if `first' == 1
		qui gen double `pu' = (`bb'^2 - `su2' - `se2'/`T')/`npan' - `minvT'*`pe' if `first' == 1
		local on = (`su2' > 0)
		qui gen double `ai' = -`ni'*(1 - `theta')^2*`on' if `first' == 1
		qui gen double `bi' = `on'*`ni'*`su2'/(`T'*`su2' + `se2') if `first' == 1
		qui summarize `ai', meanonly
		local A = r(sum)
		qui summarize `bi', meanonly
		local B = r(sum)
		qui gen double `adj' = `A'*`pu' + `B'*`pe' if `first' == 1
		local svars
		foreach l of local lagvars {
			tempvar s
			qui egen double `s' = total(cond(`samp', `l'*`r', 0)), by(`id')
			qui replace `s' = `s' + `adj' if `first' == 1
			local svars `svars' `s'
		}
		tempname Q M Qi V bl Vl W
		qui matrix accum `Q' = `lagvars' if `samp', noconstant
		qui matrix accum `M' = `svars' if `first' == 1, noconstant
		matrix `Qi' = invsym(`Q')
		matrix `V' = `Qi'*`M'*`Qi'
		local adjf = `G'/(`G' - 1)*(`N' - 1)/(`N' - `k')
		matrix `bl' = `b'[1, 1..`lags']
		matrix `Vl' = `V'[1..`lags', 1..`lags']
		matrix `Vl' = `adjf'*`Vl'
		matrix `W' = `bl'*invsym(`Vl')*`bl''
		scalar `df' = `lags'
		scalar `df_r' = `G' - 1
		scalar `F' = `W'[1, 1]/`lags'
		scalar `p' = Ftail(`df', `df_r', `F')
		if `lags' == 1 {
			scalar `coef' = `bl'[1, 1]
		}
	}

	* ---- display ----
	if "`method'" == "pols" {
		local mtext "pooled OLS residuals (Wooldridge 7.8.5)"
		local h0text "no first-order serial correlation in u(it)"
		if `lags' > 1 {
			local h0text "no serial correlation in u(it) up to order `lags'"
		}
	}
	else if "`method'" == "re" {
		local mtext "random effects, quasi-demeaned residuals (Wooldridge 10.7.2)"
		local h0text "no serial correlation in e(it)"
	}
	else if "`method'" == "within" {
		local mtext "fixed effects, within residuals (Wooldridge 10.5.4)"
		local h0text "no serial correlation in e(it): Corr = -1/(T_i-1)"
	}
	else {
		local mtext "fixed effects, first-differenced residuals (Wooldridge 10.6.3)"
		local h0text "no serial correlation in e(it): Corr(De(t), De(t-1)) = -0.5"
	}

	local mnote
	if "`method'" == "pols" & "`strictexog'" != "" {
		local mnote "strictly exogenous regressors"
	}
	if "`method'" == "re" {
		local mnote "Variance adjusted for panel clustering and estimated theta"
	}
	di
	di as txt "Wooldridge robust test for serial correlation in panel data"
	di as txt "Method: `mtext'"
	if "`mnote'" != "" {
		di as txt _col(9) "`mnote'"
	}
	di as txt "H0: `h0text'"
	di as txt _col(5) "F(" %3.0f `df' "," %8.0f `df_r' ") = " as res %10.3f `F'
	di as txt _col(5) "Prob > F        = " as res %10.4f `p'
	if `ndrop' > 0 {
		di as txt "Note: `ndrop' observations in panels with T_i < 3 excluded"
	}

	return local method "`method'"
	return scalar N = `N'
	return scalar N_g = `G'
	return scalar F = `F'
	return scalar df = `df'
	return scalar df_r = `df_r'
	return scalar p = `p'
	return scalar h0 = `h0'
	if `lags' == 1 {
		return scalar coef = `coef'
	}
end
