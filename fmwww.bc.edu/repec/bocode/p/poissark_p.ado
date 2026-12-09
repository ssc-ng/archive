*! 1.1.0 Ariel Linden 07Dec2026	// added pearson and ue (standardized INAR innovation residuals); offset/exposure and nooffset handled as in official poisso_p
*! 1.0.0 Ariel Linden 10Jun2026

program define poissark_p
	version 14

	local myopts "N IR PEARson UE"

	_pred_se "`myopts'" `0'
	if `s(done)' {
		exit
	}
	local vtyp `s(typ)'
	local varn `s(varn)'
	local 0    `"`s(rest)'"'

	syntax [if] [in] [, `myopts' noOFFset]

	local nopt = ("`n'"!="") + ("`ir'"!="") + ("`pearson'"!="") + ("`ue'"!="")
	if `nopt' > 1 {
		di as err "only one statistic may be specified"
		exit 198
	}
	if `nopt' == 0 {
		di in smcl in gr ///
			"(option {bf:n} assumed; predicted number of events)"
		local n "n"
	}

	marksample touse, novarlist

	if "`n'" != "" | "`ir'" != "" {
		tempvar xb
		if "`ir'" != "" {
			quietly _predict double `xb' if `touse', xb nooffset
			local varlab "Predicted incidence rate"
		}
		else {
			quietly _predict double `xb' if `touse', xb `offset'
			local varlab "Predicted number of events"
		}
		generate `vtyp' `varn' = exp(`xb') if `touse'
		label variable `varn' "`varlab'"
		exit
	}

	if "`pearson'" != "" | "`ue'" != "" {
		local yvar "`e(depvar)'"
		tempvar xb mu u
		quietly _predict double `xb' if `touse', xb
		quietly generate double `mu' = exp(`xb') if `touse'
		quietly generate double `u' = `yvar' - `mu' if `touse'

		if "`pearson'" != "" {
			generate `vtyp' `varn' = `u' / sqrt(`mu') if `touse'
			label variable `varn' "Pearson residuals"
			exit
		}

		local timevar  "`e(timevar)'"
		local panelvar "`e(panelvar)'"
		if "`timevar'" == "" {
			di as err "ue requires tsset time variable"
			exit 198
		}
		if "`panelvar'" != "" quietly tsset `panelvar' `timevar'
		else                  quietly tsset `timevar'

		tempname rhom
		matrix `rhom' = e(rho)
		local p_lag = colsof(`rhom')

		tempvar ev
		quietly generate double `ev' = `u' if `touse'
		forvalues j = 1/`p_lag' {
			local rhoj = el(`rhom', 1, `j')
			quietly replace `ev' = `ev' - `rhoj' * L`j'.`u' if `touse'
		}
		generate `vtyp' `varn' = `ev' / sqrt(`mu') if `touse'
		label variable `varn' "Standardized INAR(`p_lag') innovation residuals"
		exit
	}

	error 198
end
