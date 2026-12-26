*! 7.0.1 Ariel Linden 18Dec2026						// added cross-size local search to the multistart control selection in contid(auto)
*! 7.0.0 Ariel Linden 13Dec2026						// added lag(auto) for automatic lag selection using the Cumby-Huizinga test
*! 6.0.0 Ariel Linden 11Dec2026						// added season() option for automatic or user-specified seasonal (Fourier) terms
*! 5.0.0 Ariel Linden 10Dec2026						// added automatic control selection and balance table
*! 4.1.0 Ariel Linden 09Dec2026						// lowess now accepts an optional bandwidth, lowess(#); bwidth() removed
*! 4.0.0 Ariel Linden 05Oct2026						// added betark
*! 3.8.0 Ariel Linden 12Mar2026						// replaced prais with praisk; lag() required with no default
*! 3.7.0 Ariel Linden 12Jan2026						// streamlined graphing section of MG-ITSA. Now when xvar is specified, graph will be consistent with SG-ITSA
*! 3.6.2 Ariel Linden 06Jan2026						// fixed bug in multigroup graph with xvars without CI.
*! 3.6.1 Ariel Linden 16Dec2025						// fixed CI lines on graphs to consistently display as solid lines
*! 3.6.0 Ariel Linden 24Oct2025						// wrote new programs to create graph legend for multiple group with and without covariates
*! 3.5.2 Ariel Linden 24Sep2025						// fixed code for treated unit that prevented the CI from appearing on the graph in the second treatment period 
*! 3.5.1 Ariel Linden 19Sep2025						// added bwidth option for lowess smoother 
*! 3.5.0 Ariel Linden 16Sep2025						// fixed -cf- to account for different link() types
*! 3.4.0 Ariel Linden 30Jul2025						// added -cf- (counterfactual) option for single-group ITSA
*! 3.3.0 Ariel Linden 23Jul2025						// added smin() and smax() options to allow user to manually set ylabel() for shading 
*! 3.2.5 Ariel Linden 05Jun2025						// fixed bug in ylabel() that didn't allow user to overwrite existing settings 
													// implemented _natscale to get ylabels using shading to replicate standard Stata
*! 3.2.4 Ariel Linden 30Apr2025						// hardcoded lines around the legend box to work with Stata v19
*! 3.2.3 Ariel Linden 04Feb2025						// fixed bug in post-trend output that didn't account for "prefix" when specified 
													// fixed bug in single-group figure that didn't set legend at position 6
*! 3.2.2 Ariel Linden 26Dec2024						// fixed bug in legend for the case when no CI, lowess, or shading is specified 
*! 3.2.1 Ariel Linden 06Nov2024						// fixed shade() to ensure proper ordering 
*! 3.2.0 Ariel Linden 26Oct2024						// fixed trperiods() to ensure proper ordering 
													// coded legend to appear at 6 o'clock (because v18 moves the legend to 3 o'clock) 
													// added shading option
*! 3.1.2 Ariel Linden 12Sep2024						// return matrix r(table) manually to ensure it is available after -itsa-  
*! 3.1.1 Ariel Linden 09Sep2024						// changed code in CI option to utilize -predictnl- for computing predictions and CIs
*! 3.1.0 Ariel Linden 07Aug2024						// added CI option
*! 3.0.0 Ariel Linden 01Apr2024						// changed default model to -glm- with Newey-West std errors
*! 2.3.0 Ariel Linden 28Mar2024						// added lowess option 
*! 2.2.1 Ariel Linden 22Mar2021						// fixed error with trperiod() loop   
*! 2.2.0 Ariel Linden 10Mar2021 					// added parsing code to extract date(s) from trperiod() 
*! 2.1.0 Ariel Linden 03Mar2021						// fixed code to handle depvar when using ts operators (e.g. L.depvar) 
*! 2.0.8 Ariel Linden 02Feb2021						// fixed level() to ensure it is passed on to lincom from estimation model
													// fixed date on output and figure to match date format specified in (trperiod)   
*! 2.0.7 Ariel Linden 03Dec2017 					// added weight to -collapse- when generating figure for multiple group ITSA 
													// added weight to graphs in single group analyses
													// rearranged order of variables in regression output tables so that ITSA variables present first
													// specified "quietly" for generating variables that were previously missed
*! 2.0.6 Ariel Linden 08Sep2017 					// edited single group analyses to allow for segmented fits around trperiod() in figures 
*! 2.0.5 Ariel Linden 03May2017 					// set _t to start at zero
*! 2.0.4 Steve Samuels and Ariel Linden 16Jun2016 	// fixed lincom error lines 541-4, added two_way() option for the figure
*! 2.0.3 Ariel Linden 14Mar2016 					// set _t to start at zero
*! 2.0.2 Steve Samuels 28Apr2015 					// fixed lincom error for control group, multiple interventions
*! 2.0.1 Ariel Linden 								// fixed loop for -posttrend- table with multiple periods and minor changes to verbiage on figures
*! 2.0.0 Ariel Linden and Steve Samuels 17Sep2014 	// added posttrend and segmented linear fits in figures
*! 1.1.1 Ariel Linden 06Aug2014 					// added lag(#) to note and "avg." to graphs with controls. Fixed missing `touse' qualifiers
*! 1.0.1 Ariel Linden 24Mar2014
*! 1.0.0 Ariel Linden 12Feb2014
*! 0.0.9 Ariel Linden 01Jan2014

program define itsa, rclass sort
version 11.0

	syntax varlist(min=1 numeric ts fv) [if] [in] [aweight] ,	/// weight only relevant for -newey-
	TRPeriod(string)											///	when the intervention began
	LAG(string)													/// lag order: >= 0 for newey; >= 1 for praisk
	[ TREATid(numlist min=1 max=1 int sort)						/// the ID of the treated unit
	SINGle														/// specify single group ITSA
	CONTid(string)												/// IDs of controls (type 3: MG-ITSA)
	POOL(numlist int sort)										///
	MINcont(integer 0)											///
	MAXcont(integer 0)											///
	SEASon(string)												///
	BALance														///
	CONTid2(numlist int sort)									/// IDs of second set of controls for type 4 (DDD-ITSA)
	PRAISK														/// estimate Prais(k) model
	BETARK														/// estimate a beta regression model
    POSTTRend													/// produce post-trend estimates
	FIGure   FIGure2(str asis)									/// generate figure
	SHADe(string)												/// shading area of graph (for wash-out)
	SMIN(numlist min=1 max=1)									/// manually adjust min y-label for shade
	SMAX(numlist min=1 max=1)									///	manually adjust max y-label for shade
	LOWess														/// lowess smoother line
	LOWess2(numlist min=1 max=1 >0 <=1)							/// lowess with bwidth
	CI															/// confidence interval
	CF															/// counterfactual (single-group only)
	NAT(int 5)													/// UNDOCUMENTED change _natscale #_n (for shade())
	REPLace PREfix(str) *]

	if "`lowess2'" != "" local lowess lowess

	local autoc = 0
	if "`contid'" != "" {
		if "`contid'" == "auto" local autoc = 1
		else {
			numlist "`contid'", integer sort
			local contid `r(numlist)'
		}
	}
	if `autoc' == 0 & "`pool'" != "" {
		di as err "pool() may only be specified with contid(auto)"
		exit 198
	}
	if `autoc' == 0 & `maxcont' != 0 {
		di as err "maxcont() may only be specified with contid(auto)"
		exit 198
	}
	if `autoc' == 1 & "`contid2'" != "" {
		di as err "contid(auto) may not be combined with contid2()"
		exit 198
	}
	if `maxcont' < 0 {
		di as err "maxcont() must be a positive integer"
		exit 198
	}
	if `autoc' == 0 & `mincont' != 0 {
		di as err "mincont() may only be specified with contid(auto)"
		exit 198
	}
	if `mincont' < 0 {
		di as err "mincont() must be a positive integer"
		exit 198
	}
	if `maxcont' > 0 & `mincont' > `maxcont' {
		di as err "mincont() may not exceed maxcont()"
		exit 198
	}
	local dobal = ("`single'" == "" & "`contid2'" == "")

	local seas_on = 0
	local seas_auto = 0
	local seas_k = 0
	local seas_p = 0
	if `"`season'"' != "" {
		local seas_on = 1
		gettoken sk sopt : season, parse(",")
		local sk = trim(`"`sk'"')
		local sopt = trim(substr(`"`sopt'"', 2, .))
		if `"`sopt'"' != "" {
			if regexm(`"`sopt'"', "^per[a-z]*\(([0-9]+\.?[0-9]*)\)$") local seas_p = real(regexs(1))
			else {
				di as err "season(): suboption may only be period(#)"
				exit 198
			}
			if `seas_p' < 2 | `seas_p' >= . {
				di as err "season(): period() must be at least 2"
				exit 198
			}
		}
		if "`sk'" == "auto" local seas_auto = 1
		else {
			capture confirm integer number `sk'
			if _rc {
				di as err "season() must be auto or a positive integer number of harmonics"
				exit 198
			}
			local seas_k = `sk'
			if `seas_k' < 1 {
				di as err "season() must be auto or a positive integer number of harmonics"
				exit 198
			}
		}
	}

	if "`praisk'" != "" & "`betark'" != "" {
		di as err "praisk and betark options may not be combined"
		exit 198
	}

	if "`exp'" != "" & "`praisk'" != "" {
		di as err "weights may not be specified with praisk option"
		exit 101
	}

	if "`exp'" != "" & "`betark'" != "" {
		di as err "weights may not be specified with betark option"
		exit 101
	}

	local lag_auto 0
	local lag_max 0
	if regexm(`"`lag'"', "^[ ]*auto") {
		local lag_auto 1
		local lrest = trim(regexr(`"`lag'"', "^[ ]*auto", ""))
		if `"`lrest'"' != "" {
			if !regexm(`"`lrest'"', "^,[ ]*max\(([0-9]+)\)$") {
				di as err "lag() must be auto [, max(#)] or a non-negative integer"
				exit 198
			}
			local lag_max = real(regexs(1))
			if `lag_max' < 1 {
				di as err "lag(auto, max(#)) requires # >= 1"
				exit 198
			}
		}
		local lag 1
	}
	* validate lag(): required for both models; must be >= 1 for praisk, >= 0 for newey
	capture confirm integer number `lag'
	if _rc {
		di as err "lag() must be a non-negative integer"
		exit 198
	}
	local lag = int(`lag')
	if "`praisk'" != "" & `lag' < 1 {
		di as err "lag() must be >= 1 when praisk is specified"
		exit 198
	}
	if "`betark'" != "" & `lag' < 1 {
		di as err "lag() must be >= 1 when betark is specified"
		exit 198
	}
	if `lag' < 0 {
		di as err "lag() must be a non-negative integer"
		exit 198
	}

	gettoken dvar1 xvar : varlist
	local dname = strtoname("`dvar1'", 0)
	local dbase = reverse(substr(reverse("`dvar1'"), 1, strpos(reverse("`dvar1'") + ".", ".") - 1))

	di _n // new line between command line and tsset in output
	quietly {
		marksample touse
		count if `touse'
		if r(N) == 0 error 2000
		local N = r(N)
		replace `touse' = -`touse'

		/* check if data is tsset with panel and time var */
		/* -tsset- errors out if no time variable set */
		tsset
		local tvar `r(timevar)'
		local pvar `r(panelvar)'
		local multi_pnl = (r(imax)-r(imin)) > 0 & (r(imax)-r(imin)<.)
		
		/* check for gaps in the tvar */
		if `r(gaps)' ==  1 {
			di as err "" "`r(timevar)'" " (the time variable specified in -tsset-), must be evenly-spaced with no gaps" 
			exit 498			
		}
		
		/* make sure that panel is strongly balanced */
		if "`pvar'" != "" & "`single'" == "" {
			if "`r(balanced)'" != "strongly balanced" {
				di as err "strong balance required"
				exit 498
			}
		}		
		
		/* get format for timevar for output */
		* format specified for the timevar (used for lincom title and figure title)
		loc tsf `r(tsfmt)'
		* format used in regression output
		if substr("`tsf'",2,1) == "t" {
			local tsfr = substr("`tsf'",1,3)
			local period = lower(substr("`tsf'", 3, 1))
		}
		else local tsfr `tsf'

		/* parse dates in trperiod() */
		tokenize "`trperiod'", parse(";")
		local done = 0
		local i = 0
		local count = 0
		while !`done' {  
			local ++i
			local next = "``i''"
			local done = ("`next'" == "")
			// keep dates only (exclude semicolon)
			if ("`next'" != ";") & (!`done') {
				local ++count
				local trp`count' = `period'(`next') 
				local trp `trp' `trp`count''
				local trperiod `trp'
			}  // end if
		} // end while
		/* ensure correct ordering of trperiods */		
		local trperiod = subinstr("`trperiod'", " ", "\ ", .)
		mata: st_local("trperiod",  invtokens(strofreal(sort(`trperiod',1))'))		
		
		/* check if trperiod is among tvars */
		levelsof `tvar' if `touse', local(levt)
		if !`: list trperiod in levt' {
			di as err "{p}Treatment period(s) not found in the time variable: check {bf:trperiod()} to ensure that dates are specified correctly,{p_end}"
			di as err "{p} and that multiple dates are separated by semicolons (;).{p_end}"
			exit 198
		}
		
		/* parse dates in shade() */
		if "`shade'" != "" {
			tokenize "`shade'" , parse(";")
			local done = 0
			local i = 0
			local count = 0
			while !`done' {  
				local ++i
				local next = "``i''"
				local done = ("`next'" == "")
				// keep dates only (exclude semicolon)
				if ("`next'" != ";") & (!`done') {
					local ++count
					local shade`count' = `period'(`next') 
					local shading `shading' `shade`count''
					local shadeperiod `shading'
				}  // end if
			} // end while
			
			// ensure correct ordering of shade1 and shade2
			if `shade1' == `shade2' {
				di as err "shade() must contain two different values"
				exit 198
			}
			if `shade1' > `shade2' {
				local shade3 = `shade2'
				local shade4 = `shade1'
				local shade1 = `shade3'
				local shade2 = `shade4'
			}
			
			local shadecnt: word count `shadeperiod'	
			if `shadecnt' != 2 {
				di as err "shade() must contain two time values"
				exit 498
			}

		} // end parse shade

		/* check if shadeperiod is among tvars */
		levelsof `tvar' if `touse', local(levt)
		if !`: list shadeperiod in levt' {
			di as err "{p}Shade period(s) not found in the time variable: check {bf:shade()} to ensure that dates are specified correctly{p_end}"
			exit 198
		}
		
		/* New error 1 */
		if "`treatid'" !="" & "`pvar'"==""{
			di as err "treatid requires a tsset panel variable"
			exit 498
		}

		/* new error 2 */
		if `multi_pnl'==0 & "`contid'"!="" {
			di as err "only one panel in data: contid not allowed "
			exit 498
		}

		/* new error 3 */
		if `multi_pnl'== 1 & "`treatid'"==""{
			di as error "treatid required when there is more than 1 panel"
			exit 498
		}
		/* new error 4 */
		if "`single'" !="" & "`contid'"!="" {
			di as error "single & contid options may not combined"
			exit 498
		}
		
		/* verify that CF is specified with single */
		if "`cf'" != "" & "`single'" =="" {
			di as error "{bf:single} must be specified together with the {bf:cf} option"
			exit 198
		}			
		
		/* new error for type 4 */
		if "`contid2'" != "" & "`single'" != "" {
			di as err "type 4 (with contid2()) may not be combined with single option"
			exit 498
		}
		
		/* new error for type 4 */
		if "`contid2'" != "" & "`contid'" == "" {
			di as err "type 4 requires both contid() and contid2()"
			exit 498
		}

	 /***************************** SET ANALYSIS TYPES ******************************
	  *		  Type 1: Single panel in data set					 					*
	  *		  Type 2: Single group amongst multiple panels		 					*
	  *		  Type 3: Multiple group analysis (one vs controls)	 					*
	  *		  Type 4: Three-group analysis (treatment vs control1 and control2) 	*
	  ******************************************************************************/
		if `multi_pnl'==0 {
			local atype = 1
		}
		else if `multi_pnl'== 1 &  "`single'" !="" {
			local atype = 2
		}
		else if `multi_pnl'== 1 &  "`single'" =="" & "`contid2'" == "" {
			local atype = 3
		}
		else if `multi_pnl'== 1 &  "`single'" =="" & "`contid2'" != "" {
			local atype = 4
		}
		local cvx
		local cvlab
		local cvgrp
		local cvn = 0
		local cvg = 0
		if (`autoc' | `dobal') & `multi_pnl' {
			foreach v of local xvar {
				capture tsunab bvl : `v'
				if !_rc {
					foreach bv of local bvl {
						if "`bv'" != "`dvar1'" & !`: list bv in cvlab' {
							local ++cvg
							local ++cvn
							tempvar cv`cvn'
							gen double `cv`cvn'' = `bv' if `touse'
							local cvx `cvx' `cv`cvn''
							local cvlab `cvlab' `bv'
							local cvgrp `cvgrp' `cvg'
						}
					}
				}
				else if !strpos("`v'", "#") {
					capture _itsa_fvterm `v' if `touse'
					if !_rc {
						local fvv `r(vars)'
						local fvl `r(levs)'
						local nfv : word count `fvv'
						if `nfv' > 0 local ++cvg
						forvalues k = 1/`nfv' {
							local vn : word `k' of `fvv'
							local lv : word `k' of `fvl'
							if "`lv'" == "." local lb `vn'
							else local lb `lv'.`vn'
							if !`: list lb in cvlab' {
								local ++cvn
								tempvar cv`cvn'
								if "`lv'" == "." gen double `cv`cvn'' = `vn' if `touse'
								else gen double `cv`cvn'' = (`vn' == `lv') if `touse' & !missing(`vn')
								local cvx `cvx' `cv`cvn''
								local cvlab `cvlab' `lb'
								local cvgrp `cvgrp' `cvg'
							}
						}
					}
				}
			}
		}
		if `autoc' {
			if "`pool'" != "" {
				levelsof `pvar', local(levp)
				if !`: list pool in levp' {
					noi di as err "at least one unit in pool() not found in panel variable: check pool()"
					exit 498
				}
				if `: list treatid in pool' {
					noi di as err "treated ID appears in pool(): check pool() and treatid()"
					exit 498
				}
				local acpool pool(`pool')
			}
			tempvar acy acz acin
			gen double `acy' = `dvar1' if `touse'
			local trstart : word 1 of `trperiod'
			local aclink Identity
			local aclinkf
			if "`praisk'" == "" {
				if "`betark'" != "" {
					local aclink Logit
					capture betark `acy' if `touse' & `pvar' == `treatid' & `tvar' < `trstart', lag(`lag') `options'
					if !_rc & `"`e(linkt)'"' != "" local aclink `e(linkt)'
				}
				else {
					local aclink
					capture glm2 `acy' if `touse' & `pvar' == `treatid' & `tvar' < `trstart', force nodisplay `options'
					if !_rc {
						local aclink `e(linkt)'
						local aclinkf `e(linkf)'
					}
				}
			}
			local lk = 0
			local acpw = 1
			gen double `acz' = .
			if "`aclink'" == "Identity" {
				local lk = 1
				replace `acz' = `acy'
			}
			else if "`aclink'" == "Logit" {
				local lk = 2
				replace `acz' = logit(`acy')
			}
			else if "`aclink'" == "Probit" {
				local lk = 3
				replace `acz' = invnormal(`acy')
			}
			else if "`aclink'" == "Log" {
				local lk = 4
				replace `acz' = ln(`acy')
			}
			else if strpos("`aclink'", "omplementary") {
				local lk = 5
				replace `acz' = ln(-ln(1 - `acy'))
			}
			else if "`aclink'" == "Log-log" {
				local lk = 6
				replace `acz' = -ln(-ln(`acy'))
			}
			else if "`aclink'" == "Log complement" {
				local lk = 7
				replace `acz' = ln(1 - `acy')
			}
			else if "`aclink'" == "Reciprocal" {
				local lk = 9
				local acpw = -1
				replace `acz' = 1/`acy'
			}
			else if "`aclink'" == "Power(-2)" {
				local lk = 9
				local acpw = -2
				replace `acz' = 1/(`acy'^2)
			}
			else if "`aclink'" == "Power" {
				if regexm("`aclinkf'", "\(([-0-9.]+)\)") {
					local lk = 9
					local acpw = real(regexs(1))
					replace `acz' = `acy'^`acpw'
				}
			}
			local accov
			if "`cvx'" != "" local accov covars(`cvx') groups(`cvgrp')
			gen byte `acin' = (`touse' != 0) & (`tvar' < `trstart')
			if "`pool'" != "" {
				tempvar acp
				gen byte `acp' = `pvar' == `treatid'
				foreach p of local pool {
					replace `acp' = 1 if `pvar' == `p'
				}
				replace `acin' = `acin' & `acp'
			}
			local lkuse = 1
			if "`betark'" != "" {
				count if `acin' & !missing(`acy') & missing(`acz')
				if `lk' == 0 {
					replace `acz' = `acy'
					local ac_scale "Raw (no transform for `aclink' link)"
				}
				else if r(N) > 0 {
					replace `acz' = `acy'
					local ac_scale "Raw (`aclink' link undefined for some values)"
				}
				else local ac_scale "`aclink' (mean of transformed values)"
			}
			else {
				count if `acin' & `pvar' == `treatid' & !missing(`acy') & missing(`acz')
				local acbad = r(N)
				replace `acz' = `acy'
				if `lk' == 0 {
					local ac_scale "Raw (no transform for `aclink' link)"
					if "`aclink'" == "" local ac_scale "Raw (link not recognized)"
				}
				else if `acbad' > 0 local ac_scale "Raw (`aclink' link undefined for treated unit)"
				else if `lk' == 1 local ac_scale "Raw (identity link)"
				else {
					local lkuse = `lk'
					local ac_scale "`aclink' link of control mean"
				}
			}
			_itsa_autocontrol `acz' if `touse', pvar(`pvar') tvar(`tvar') treatid(`treatid') trstart(`trstart') `acpool' mincont(`mincont') maxcont(`maxcont') link(`lkuse') power(`acpw') `accov'
			local contid `r(contid)'
			local ac_contid `r(contid)'
			local ac_method `r(method)'
			local ac_npool = r(n_pool)
			local ac_nuse = r(n_use)
			local ac_nsel = r(n_sel)
			local ac_T0 = r(T0)
			local ac_critval = r(critval)
			local ac_rmse = r(rmse)
			tempname acinfo
			matrix `acinfo' = r(info)
		}
		if "`contid'" !="" {
			/* check if all supplied contids are found in pvar */
			quietly levelsof `pvar', local(levp)
			if !`: list contid in levp' {
				di as err "at least one control unit not found in panel variable: check contid()"
 				exit 498
			}
			/* check if treatid is among the controls */
			if `: list treatid in contid' {
				di as err "Treated ID appears among control units: check contid() and treatid()"
				exit 498
			}
		}
		
		/* additional checks for contid2 in type 4 */
		if "`contid2'" !="" {
			quietly levelsof `pvar', local(levp)
			if !`: list contid2 in levp' {
				di as err "at least one control unit in contid2() not found in panel variable: check contid2()"
 				exit 498
			}
			if `: list treatid in contid2' {
				di as err "treated ID appears among control units: check contid2() and treatid()"
				exit 498
			}
			if "`contid'" != "" {
				if `: list contid2 in contid' {
					di as err "control units in contid2() also appear in contid(): they should be mutually exclusive"
					exit 498
				}
			}
		}
		
		if `multi_pnl' == 0 local dobal = 0
		if `dobal' {
			local trstart : word 1 of `trperiod'
			local bcont
			if "`contid'" != "" local bcont contid(`contid')
			local bfirst `dvar1'
			local blab `dvar1'
			if "`betark'" != "" {
				tempvar blogit
				gen double `blogit' = logit(`dvar1')
				local bfirst `blogit'
				local blab logit(`dvar1')
			}
			local blab `blab' `cvlab'
			_itsa_balance `bfirst' `cvx' if `touse', pvar(`pvar') tvar(`tvar') treatid(`treatid') trstart(`trstart') `bcont'
			tempname acbal
			matrix `acbal' = r(balance)
			matrix rownames `acbal' = `dvar1' `cvlab'
		}

		/* identify specified controls and insert commas */
		if "`contid'" != "" & !strpos("`contid'", ",") {
			local contid : subinstr local contid " " ",", all
			local contid , `contid'
		}
		
		/* identify specified controls for contid2 and insert commas */
		if "`contid2'" != "" & !strpos("`contid2'", ",") {
			local contid2 : subinstr local contid2 " " ",", all
			local contid2 , `contid2'
		}

		/* verify the use of controls and generate inlist for use in model */
		if "`contid'" != "" & "`contid2'" == "" {
			local if2 & inlist(`pvar', `treatid' `contid')
		}
		else if "`contid'" != "" & "`contid2'" != "" {
			local if2 & inlist(`pvar', `treatid' `contid' `contid2')
		}

		if `seas_on' {
			if `seas_p' == 0 {
				if "`period'" == "m" local seas_p = 12
				else if "`period'" == "q" local seas_p = 4
				else if "`period'" == "w" local seas_p = 52
				else if "`period'" == "h" local seas_p = 2
				else if "`period'" == "d" local seas_p = 7
				else {
					noi di as err "season(): the seasonal period cannot be determined from the format of `tvar'; specify season(..., period(#))"
					exit 198
				}
			}
			local sstart : word 1 of `trperiod'
			tempvar sdet
			if `multi_pnl' gen byte `sdet' = (`touse' != 0) & `pvar' == `treatid' & `tvar' < `sstart' & !missing(`dvar1')
			else gen byte `sdet' = (`touse' != 0) & `tvar' < `sstart' & !missing(`dvar1')
			count if `sdet'
			local sT0 = r(N)
			local skmax = floor(`seas_p'/2)
			if `seas_auto' {
				if `sT0' < 2*`seas_p' {
					noi di as err "season(auto) requires at least two full seasonal cycles (" ceil(2*`seas_p') " periods) before the intervention"
					exit 498
				}
				local skmax = min(`skmax', 3)
				tempvar sdt sdy
				gen double `sdy' = `dvar1' if `sdet'
				tempname sbic seb
				gen double `sdt' = `tvar' if `sdet'
				matrix `sbic' = J(`skmax' + 1, 2, .)
				local sh
				local bbest = .
				forvalues k = 0/`skmax' {
					if `k' > 0 {
						if abs(2*`k' - `seas_p') > 1e-8 {
							tempvar ss`k'
							gen double `ss`k'' = sin(2*_pi*`k'*`tvar'/`seas_p')
							local sh `sh' `ss`k''
						}
						tempvar sc`k'
						gen double `sc`k'' = cos(2*_pi*`k'*`tvar'/`seas_p')
						local sh `sh' `sc`k''
					}
					matrix `sbic'[`k' + 1, 1] = `k'
					if "`praisk'" != "" capture regress `dvar1' `sdt' `sh' if `sdet'
					else if "`betark'" != "" capture betark `sdy' `sdt' `sh' if `sdet', lag(`lag') `options'
					else capture glm2 `dvar1' `sdt' `sh' if `sdet' [`weight' `exp'], force nodisplay `options'
					if !_rc {
						if e(ll) < . {
							matrix `seb' = e(b)
							matrix `sbic'[`k' + 1, 2] = -2*e(ll) + colsof(`seb')*ln(e(N))
						}
					}
					if el(`sbic', `k' + 1, 2) < `bbest' {
						local bbest = el(`sbic', `k' + 1, 2)
						local seas_k = `k'
					}
				}
				if `bbest' >= . {
					noi di as err "season(auto): the seasonal models could not be fit"
					exit 498
				}
				matrix colnames `sbic' = K BIC
			}
			else {
				if `seas_k' > `skmax' {
					noi di as err "season(): the number of harmonics may not exceed `skmax' (half the period of `seas_p')"
					exit 198
				}
				if `sT0' < 2*`seas_k' + 3 {
					noi di as err "season(): too few preintervention periods for `seas_k' harmonics"
					exit 498
				}
			}
		}

		/* drop program variables if option "replace" is chosen */
		if "`replace'" != "" {
			local itsavars : char _dta[`prefix'_itsavars]
			if "`itsavars'" != "" {
				foreach v of local itsavars {
					capture drop `v'
				}
			}
			local itsaseas : char _dta[`prefix'_itsaseas]
			if "`itsaseas'" != "" {
				foreach v of local itsaseas {
					capture drop `v'
				}
				char def _dta[`prefix'_itsaseas]
			}
		}
		
		/* clone dvar and replace "." with "_" if dvar includes time series operator (e.g. l1. or d1.)  */
		tempvar dvar2
		gen `dvar2' = `dvar1'
		local dvar `prefix'_`dname'
		rename `dvar2' `dvar'
		local w : variable label `dbase'
		if `"`w'"' != "" label variable `dvar' `"`w'"'
		if inlist(`atype', 1, 2) local pname `prefix'_s_`dname'_pred
		else local pname `prefix'_m_`dvar'_pred
		if length("`pname'") > 32 {
			noi di as err "variable name `pname' would exceed 32 characters: use a shorter {it:depvar} name or prefix()"
			exit 198
		}

		local svars
		if `seas_on' {
			forvalues k = 1/`seas_k' {
				if abs(2*`k' - `seas_p') > 1e-8 {
					if "`replace'" != "" capture drop `prefix'_sin`k'
					gen double `prefix'_sin`k' = sin(2*_pi*`k'*`tvar'/`seas_p') if `touse'
					label variable `prefix'_sin`k' "Seasonal sine, harmonic `k' (period `seas_p')"
					local svars `svars' `prefix'_sin`k'
				}
				if "`replace'" != "" capture drop `prefix'_cos`k'
				gen double `prefix'_cos`k' = cos(2*_pi*`k'*`tvar'/`seas_p') if `touse'
				label variable `prefix'_cos`k' "Seasonal cosine, harmonic `k' (period `seas_p')"
				local svars `svars' `prefix'_cos`k'
			}
			if "`svars'" != "" {
				local iv : char _dta[`prefix'_itsavars]
				char def _dta[`prefix'_itsavars] "`iv' `svars'"
				char def _dta[`prefix'_itsaseas] "`svars'"
			}
			local xvar `xvar' `svars'
		}

		/* ensure no repeated values of timevar (implying multiple panels) */
		tempvar _timedif
		bysort `touse' (`tvar'): ///
		gen `_timedif' = `tvar'[_n+1] - `tvar' if `touse'
		sum `_timedif', meanonly
		local min = r(min)
	} // end quietly
	
	if `autoc' {
		di as txt "Automatic control selection"
		di as txt "  Candidate controls:" _col(26) as res `ac_npool'
		if `ac_nuse' < `ac_npool' {
			di as txt "  Excluded (missing data):" _col(26) as res `ac_npool' - `ac_nuse'
		}
		di as txt "  Pretreatment periods:" _col(26) as res `ac_T0'
		di as txt "  Matching scale:" _col(26) as res "`ac_scale'"
		local ac_rmsed : di %9.4f `ac_rmse'
		di as txt "  Pretreatment RMSE:" _col(26) as res trim("`ac_rmsed'")
		di as txt "  Selected controls:" _col(26) as res "`ac_contid'"
		di
	}
	if `dobal' & "`balance'" != "" {
		local bw = 12
		foreach v of local blab {
			local bw = max(`bw', length("`v'"))
		}
		local bw = min(`bw', 32)
		local bw1 = `bw' + 1
		local bnote
		if "`betark'" != "" local bnote ", except the outcome, which is on the logit scale used by betark"
		di as txt "Pretreatment balance: treated vs. average of controls"
		di as txt "{hline `bw1'}{c TT}{hline 60}"
		di as txt "{space `bw1'}{c |}{space 32}[Level diff]{space 4}[Trend diff]"
		di as txt %`bw's "Variable" " {c |} Periods   Treated  Controls     Diff   Std.     Diff   Std."
		di as txt "{hline `bw1'}{c +}{hline 60}"
		local i = 0
		foreach v of local blab {
			local ++i
			di as txt %`bw's abbrev("`v'", `bw') " {c |}" as res " " %7.0f `acbal'[`i',1] " " %9.3f `acbal'[`i',2] " " %9.3f `acbal'[`i',3] " " %8.3f `acbal'[`i',4] " " %6.3f `acbal'[`i',5] " " %8.3f `acbal'[`i',6] " " %6.3f `acbal'[`i',7]
		}
		di as txt "{hline `bw1'}{c BT}{hline 60}"
		di as txt "{p 0 6 2}Note: Periods = number of preintervention periods with no missing values for the treated unit and all controls.{p_end}"
		di as txt "{p 6 6 2}Level diff = mean difference (treated minus controls).{p_end}"
		di as txt "{p 6 6 2}Trend diff = difference in linear slopes per period.{p_end}"
		di as txt "{p 6 6 2}Std. = standardized by the pooled preintervention SD (trend: drift over the preintervention span).{p_end}"
		di as txt "{p 6 6 2}Values are on the original scale of each variable`bnote'.{p_end}"
		di
	}
	
	if `seas_on' {
		di as txt "Seasonal component"
		di as txt "  Period:" _col(26) as res `seas_p'
		if `seas_auto' {
			di as txt "  Selection:" _col(26) as res "BIC, `sT0' preintervention periods" 
			local sbl
			forvalues k = 0/`skmax' {
				local sbv : di %9.2f el(`sbic', `k' + 1, 2)
				local sbl `sbl' K=`k': `=trim("`sbv'")'
				if `k' < `skmax' local sbl `sbl';
			}
			di as txt "  BIC:" _col(26) as res "`sbl'"
		}
		else di as txt "  Selection:" _col(26) as res "user-specified"
		if `seas_k' == 0 {
			di as txt "  Harmonics:" _col(26) as res 0
			di as txt "{p 2 2 2}No seasonal component was detected; the model is fit without seasonal terms.{p_end}"
		}
		else {
			di as txt "  Harmonics:" _col(26) as res `seas_k'
			di as txt "  Variables added:" _col(26) as res "`svars'"
		}
		di
	}
	
	/*************************************************
	  TYPE 1 ANALYSIS: SINGLE GROUP IN DATA
	**************************************************/
	if `atype'== 1 {
		quietly {
			sort `touse' `tvar'
			/* gen t (time from start to end) */
			/* not _n as there may be gaps    */
		 	gen `prefix'_t = `tvar' - `tvar'[1] if `touse'
			local rhs `prefix'_t // collating RHS variables

			foreach t in `trperiod' {
				local tper = strofreal(`t',"`tsfr'")
				/* x will test change in level after intervention */
				gen `prefix'_x`tper' = `tvar' >= `t' if `touse'
				/* xt will test difference in pre-post slopes */
				gen `prefix'_x_t`tper' = (`tvar' - `t') * `prefix'_x`tper' if `touse'
				local rhs `rhs' `prefix'_x`tper' `prefix'_x_t`tper'
			}

		}  // end quietly
	
		/* run Praisk or Newey regression */
		tsset
		if `lag_auto' {
			local lag_P = 0
			if `seas_on' local lag_P = `seas_p'
			else if "`period'" == "m" local lag_P = 12
			else if "`period'" == "q" local lag_P = 4
			else if "`period'" == "w" local lag_P = 52
			else if "`period'" == "h" local lag_P = 2
			else if "`period'" == "d" local lag_P = 7
			if "`praisk'" != "" local lag_mod praisk
			else if "`betark'" != "" local lag_mod betark
			else local lag_mod glm
			_itsa_aclag `dvar1' `rhs' `xvar' if `touse'  [`weight' `exp'], model(`lag_mod') maxuser(`lag_max') period(`lag_P') betay(`dvar') glmopts(`options')
			local lag = r(lag)
			local lag_maxused = r(maxlag)
			local lag_q = r(q)
			tempname aclag
			matrix `aclag' = r(results)
		}
		if "`praisk'" != "" {
			praisk `dvar1' `rhs' `xvar' if `touse' , lag(`lag') `options'
			/* create matrix of r(table) to ensure it is available */
			matrix table = r(table)
			
			local z_t t
			local z_t_p P>|t|
			
			/* capture level specified in estimation model */
			local clv `r(level)'		
			local cil `=length("`clv'")'			
			
			if "`ci'" == "" {
				quietly predictnl `prefix'_s_`dname'_pred = predict() if e(sample)
			}
			else {
				tempvar lcl ucl
				quietly predictnl `prefix'_s_`dname'_pred = predict() if e(sample), ci(`lcl' `ucl')  df(`e(df_r)') level(`clv')	
			}
			local itsavars `dvar' `rhs' `prefix'_s_`dname'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		} // end praisk
		/* if betark is specified */
		else if "`betark'" != "" {
			betark `dvar' `rhs' `xvar' if `touse' , lag(`lag') `options'
			capture matrix table = r(table)
			if _rc {
				quietly _coef_table
				matrix table = r(table)
			}
			
			local z_t z
			local z_t_p P>|z|
			
			local clv `r(level)'
			local cil `=length("`clv'")'
			
			if "`ci'" == "" {
				quietly predict `prefix'_s_`dname'_pred if e(sample), xb
				quietly replace `prefix'_s_`dname'_pred = invlogit(`prefix'_s_`dname'_pred) if e(sample)
			}
			else {
				tempvar lcl ucl
				quietly predictnl `prefix'_s_`dname'_pred = predict(xb) if e(sample), ci(`lcl' `ucl') level(`clv')
				quietly replace `prefix'_s_`dname'_pred = invlogit(`prefix'_s_`dname'_pred) if e(sample)
				quietly replace `lcl' = invlogit(`lcl') if e(sample)
				quietly replace `ucl' = invlogit(`ucl') if e(sample)
			}
			local itsavars `dvar' `rhs' `prefix'_s_`dname'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		}
		/* run a GLM model */
		else {
			* first run is to get values for vfactor
			qui glm2 `dvar1' `rhs' `xvar'  if `touse' [`weight' `exp'], force nodisplay `options'
			local vfac =  `e(N)'  /  `e(df)'
			* rerun it again, now with adjustment for autocorrelation
			glm2 `dvar1' `rhs' `xvar'  if `touse' [`weight' `exp'], force vce(hac nwest `lag') vfactor(`vfac') `options'	
			/* create matrix of r(table) to ensure it is available */
			matrix table = r(table)
			
			local z_t z			
			local z_t_p P>|z|
			
			/* capture level specified in estimation model */
			local clv `r(level)'		
			local cil `=length("`clv'")'			
			
			if "`ci'" == "" {
				quietly predictnl `prefix'_s_`dname'_pred = predict() if e(sample)
			}
			else {
				tempvar lcl ucl
				quietly predictnl `prefix'_s_`dname'_pred = predict() if e(sample), ci(`lcl' `ucl') level(`clv') 
			}
			local itsavars `dvar' `rhs' `prefix'_s_`dname'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		} // end glm	
		
		if "`cf'" != "" {
			// get xvars from r(table)
			local colnames: colnames table
			if "`betark'" != "" {
				local coleqs: coleq table
				local eq1: word 1 of `coleqs'
				local cn_all `colnames'
				local colnames
				local j = 0
				foreach cn of local cn_all {
					local ++j
					local eqj: word `j' of `coleqs'
					if "`eqj'" == "`eq1'" local colnames `colnames' `cn'
				}
			}
			gen_cf , cmdlne(`colnames') prefix(`prefix')
			local text = r(expr)
			tempvar _cf
			
			// GLM model
			if e(cmd) == "glm" {
			
				// if logit link, predict probabilities
				if e(linkt) == "Logit" {
					qui gen `_cf' = exp(`text') if `touse'
					qui replace `_cf' =  `_cf' / (1 + `_cf') if `touse'				
				}
			
				// if probit link, predict probabilities
				else if e(linkt) == "Probit" {
					qui gen `_cf' = normal(`text') if `touse'				
				}
	
				// if log link, predict count
				else if e(linkt) == "Log" {
					qui gen `_cf' = exp(`text') if `touse'				
				}	
			
				// if cloglog link, predict probabilities
				else if e(linkt) == "Complementary log–log" {
					qui gen `_cf' = 1 - exp(-exp(`text')) if `touse'
				}
			
				// if nbinomial link, predict probabilities
				else if e(linkt) == "Neg. Binomial" {
					qui gen `_cf' = exp(`text') if `touse'
					qui replace `_cf' = 1 * `_cf' / (1 - `_cf') if `touse'
				}
			
				// if log-log link, predict probabilities
				else if e(linkt) == "Log-log" {
					qui gen `_cf' = `text' if `touse'				
					qui replace `_cf' = exp(-exp(-`_cf')) if `touse'
				}
			
				// if reciprical (power -1) link, predict probabilities
				else if e(linkt) == "Reciprocal" {	
					qui gen `_cf' = `text' if `touse'	
					qui replace `_cf' = 1 / `_cf' if `touse'
				}
			
				// if (power -2) link, predict probabilities
				else if e(linkt) == "Power(-2)" {	
					qui gen `_cf' = 1/sqrt(`text') if `touse'	
				}
			
				// if another power is specified as the link, predict probabilities
				else if e(linkt) == "Power" {
					if regexm(e(linkf), "\(([-0-9]+)\)") {
						local power = regexs(1)
						qui gen `_cf' = `text' if `touse'
						qui replace `_cf' = `_cf'^(1/`power') if `touse'
					}
				}
			
				// if odds power link, predict probabilities
				else if e(linkt) == "Odds power" {
					if regexm(e(linkf), "\(([-0-9]+)\)") {
						local power = regexs(1)		
						qui gen `_cf' = `text' if `touse'	
						replace `_cf' = 1 / (1 + (1 + `power' * `_cf')^(-1 / `power')) if `touse'
					}
				}	

				// if log complement link, predict probabilities
				else if e(linkt) ==	"Log complement" {
					qui gen `_cf' = 1-exp(`text') if `touse'				
				}

				// if identity link, predict xb
				else if e(linkt) == "Identity" {
					qui gen `_cf' = `text' if `touse'
				}
			} // end glm
			
			else if e(cmd) == "betark" {
				qui gen `_cf' = invlogit(`text') if `touse'
			}
			
			// Prais model
			else {
				qui gen `_cf' = `text' if `touse'				
			}
			
		} // end "cf"
	
		/*********************************************************
		*  LINCOM: SINGLE GROUP SINGLE PANEL                     *
		**********************************************************/
		if "`posttrend'" != ""{
			
			local bexp "_b[`prefix'_t]"
			
			/* Start Loop over time */
			foreach t in `trperiod' {
				* format trperiod date for lincom output
				local tper = strofreal(`t',"`tsfr'")
				* format trperiod date for lincom title
				local tperl = strofreal(`t',"`tsf'")
				local bexp = "`bexp'+_b[`prefix'_x_t`tper']"
				qui lincom `"`bexp'"', level(`clv')
				qui return list
				di _newline(1)
				di in smcl in green _col(20) " Postintervention Linear Trend: `tperl'"  _newline
				di  "Treated: `bexp'"
				#delim ;
				di in smcl in gr "{hline 13}{c TT}{hline 64}"
				_newline "Linear Trend {c |}"
				_col(21) "Coef. "
				_col(29) "Std. Err."
				_col(44) "`z_t'"
				_col(49) "`z_t_p'"
				_col(`=61-`cil'') `"[`clv'% Conf. Interval]"'
				_newline
				in gr in smcl "{hline 13}{c +}{hline 64}"
				_newline
				_col(1) "     Treated"  /* ARGUMENT */
				_col(14) "{c |}" in ye
				_col(17) %9.7g r(estimate)
				_col(28) %9.7g r(se)
				_col(38) %8.2f r(`z_t')
				_col(46) %8.3f r(p)
				_col(58) %9.7g r(lb)
				_col(70) %9.7g r(ub)
				_newline
				in gr in smcl "{hline 13}{c BT}{hline 64}"
				;
				#delim cr
			}
	
		} /* END IF POSTTREND & LINCOM BLOCK */

		/*************************************************************
		 *                PLOT SECTION FOR TYPE 1                    *
		 *************************************************************/

		if `"`figure'`figure2'"' != "" {   /* Start Figure Loop */
			/* graph; get variable labels if they exist */
			local ydesc
			if strpos("`dvar1'", ".") == 0 local ydesc : var label `dvar'
			if `"`ydesc'"' == "" local ydesc "`dvar1'"
			local tdesc : var label `tvar'
			if `"`tdesc'"' == "" local tdesc "`tvar'"
			if "`praisk'" !="" {
				local note "Prais-Winsten AR(`lag') regression"
			}
			else if "`betark'" != "" {
				local note "Beta AR(`lag') regression, link(`e(linkt)')"
			}
			else {
				local note "GLM model: family(`e(varfunct)'), link(`e(linkt)') with Newey-West standard errors - lag(`lag')"
			} 
			if `seas_on' & `seas_k' > 0 local note "`note', seasonally adjusted"

		/* CREATE PREDICTED VALUE FOR PLOTS */
		quietly {
			tempvar ypred_t
			gen `ypred_t' = `prefix'_s_`dname'_pred
			local tct: word count `trperiod'
			local tmax: word `tct' of `trperiod'
			local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar tp_t`k' plt_t`k'
					if `k'== 1 {
						gen `tp_t`k'' = `ypred_t' if `tvar'<=`t'
						replace `tp_t`k''=. if `tvar'==`t'
						ipolate `tp_t`k'' `tvar' if `tvar' <=`t', gen(`plt_t`k'') epolate
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `tp_t`k'' = `ypred_t' if `tvar'>=`tlast' & `tvar'<=`t' // & e(sample)
						replace `tp_t`k'' = . if `tvar'==`t'
						ipolate `tp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t', gen(`plt_t`k'') epolate
					}
					if `k' ==`tct' {
						tempvar pltx
						gen `pltx' = `ypred_t' if `tvar'>=`tmax'
						}
				}  /* end of TRPERIOD LOOP */
				
			/* CREATE CI VALUES FOR PLOTS */				
			if "`ci'" != "" {	
				tempvar lcl_t ucl_t
				gen `lcl_t' = `lcl'
				gen `ucl_t' = `ucl'	
				local tct: word count `trperiod'
				local tmax: word `tct' of `trperiod'
				local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar lp_t`k' llt_t`k' up_t`k' ult_t`k'
					if `k'== 1 {
						gen `lp_t`k'' = `lcl_t' if `tvar'<=`t'
						replace `lp_t`k''=. if `tvar'==`t'
						ipolate `lp_t`k'' `tvar' if `tvar' <=`t', gen(`llt_t`k'') epolate
						gen `up_t`k'' = `ucl_t' if `tvar'<=`t'
						replace `up_t`k''=. if `tvar'==`t'
						ipolate `up_t`k'' `tvar' if `tvar' <=`t', gen(`ult_t`k'') epolate						
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `lp_t`k'' = `lcl_t' if `tvar'>=`tlast' & `tvar'<=`t'
						replace `lp_t`k'' = . if `tvar'==`t'
						ipolate `lp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t', gen(`llt_t`k'') epolate
						gen `up_t`k'' = `ucl_t' if `tvar'>=`tlast' & `tvar'<=`t'
						replace `up_t`k'' = . if `tvar'==`t'
						ipolate `up_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t', gen(`ult_t`k'') epolate						
					}
					if `k' ==`tct' {
						tempvar lltx ultx
						gen `lltx' = `lcl_t' if `tvar'>=`tmax' 
						gen `ultx' = `ucl_t' if `tvar'>=`tmax' 						
						}
				}  /* end of TRPERIOD LOOP */
			}	// end CI	
				
			/* Set up Plot Variables */
			forvalues k = 1/`tct' {
				local plotvars `plotvars' `plt_t`k'' 
				local cpart `cpart' l
				local mspart `mspart' none
				local lblack `lblack' black
			}
				
			if "`ci'" != "" {
				forvalues k = 1/`tct' {
					local plotvarsU `plotvarsU' `ult_t`k''
					local plotvarsL `plotvarsL' `llt_t`k'' 
					local lp `lp' solid
					local lblue `lblue' blue
				}
			} // end CI
		} /* end of quietly loop */

		/* connect and msymbol options (affects post-intervention periods) */
		local cpart c(. l `cpart')
		local lc lcolor(black `lblack' black)
		local mspart  ms(O none `mspart')
		local plotvars `plotvars' `pltx' 
		
		/* affects post-intervention periods */
		if "`ci'" != "" {
			local lp lp(solid `lp' solid)
			local lc2 lcolor(blue `lblue' blue)
			local plotvarsL `plotvarsL' `lltx'
			local plotvarsU `plotvarsU' `ultx'
		}
	
		/* separate multiple trperiods for subtitle */
		foreach t in `trperiod' {
			local tper = strofreal(`t',"`tsf'")
			local tperlist `tperlist' `tper'
		}
		if "`shade'" != "" {
			if "`ci'" != "" { 
				sum `dvar' if `touse', meanonly
				local mindvar_t = r(min)
				local maxdvar_t = r(max)
				sum `ypred_t' if `touse', meanonly
				local minypred_t = r(min)			
				local maxypred_t = r(max)
				sum `ucl_t' if `touse', meanonly
				local maxucl = r(max)
				sum `lcl_t' if `touse', meanonly
				local minlcl = r(min)	
				local down = min(`mindvar_t', `minypred_t',`minlcl')			
				local up = max(`maxdvar_t', `maxypred_t', `maxucl')				
			}
			else if "`ci'" == "" {
				sum `dvar' if `touse', meanonly
				local mindvar_t = r(min)
				local maxdvar_t = r(max)
				sum `ypred_t' if `touse', meanonly
				local minypred_t = r(min)			
				local maxypred_t = r(max)
				local down = min(`mindvar_t', `minypred_t')			
				local up = max(`maxdvar_t', `maxypred_t')
			}
			/* if user specifies smin and/or smax */
			if "`smin'" != "" {
				local down = `smin'
			}
			if "`smax'" != "" {
				local up = `smax'
			}			
			/* use _natscale to get "nice" lower and upper values for the shading */	
			 _natscale `down' `up' `nat'
			local ylab ylabel(`r(min)'(`r(delta)')`r(max)') 
			tempvar upy
			gen `upy' = `r(max)' if `touse'
			local shhh (area `upy' `tvar' if inrange(`tvar', `shade1',`shade2') & `touse', base(`r(min)') bcolor(gs14) plotregion(margin(b=0 t=0)))	
			
		}	// end shade		
		
		/* CF graph */
		if "`cf'" != "" {
			local cf (line `_cf' `tvar' if `touse', lcolor(gs8) lpattern(longdash))		
		}

		/* lowess graph */
		if "`lowess'" != "" {
			if "`lowess2'" != "" {
				local low (lowess `dvar' `tvar' if `touse', lcolor(red) lpattern(solid) bw(`lowess2'))
			}
			else {
				local low (lowess `dvar' `tvar' if `touse', lcolor(red) lpattern(solid))				
			}
		}
	
		/* CI graph */
		if "`ci'" != "" {
			local lcl (line `plotvarsL' `tvar' if `touse' [`weight' `exp'],  `lc2' `lp')
			local ucl (line `plotvarsU' `tvar' if `touse' [`weight' `exp'],  `lc2' `lp')
		}
		
		/* get legend specs */
		get_leg_single , tperlist(`tperlist') tct(`tct') clv(`clv') lowess(`lowess') ci(`ci') shade(`shade') cf(`cf')
		local leg = r(leg)
		
		**************
		/* graph it */
		**************
		#delim ;
		tw 
		`shhh'			
		`low'
		`lcl'
		`ucl'
		`cf'
 		(scatter  `dvar' `plotvars' `tvar' if `touse' [`weight' `exp'],		
			`cpart' `mspart' `lc'
			xline(`trperiod', lpattern(shortdash) lcolor(black))
			mcolor(black)
			note(`"`note'"')
			ytitle("`ydesc'")
			xtitle("`tdesc'")
			title("`treatdesc'")
			`ylab' ///
			`leg'
            `figure2'
		;
		#delim cr
		}  /* End of Plot Loop */
	}  /* End of TYPE 1 LOOP */
	
	/*************************************************
	  TYPE 2 ANALYSIS: SINGLE GROUP IN MULTIPLE PANELS
	**************************************************/
	else if `atype'==2 {
		/* is treatid in panelvar? */
		quietly {
			levelsof `pvar', local(levp)
			if !`: list treatid in levp' {
			di as err "treatid() not found in panel variable:" ///
			" check treatid()"
			exit 498
			}

			bysort `touse' `pvar' (`tvar'): gen `prefix'_t = `tvar' - `tvar'[1] if `touse'
			local rhs `prefix'_t // collating RHS variables

			foreach t in `trperiod' {
				local tper = strofreal(`t',"`tsfr'")
				/* x will test change in level after intervention */
				gen `prefix'_x`tper' = `tvar' >= `t' if `touse'
				/* xt will test difference in pre-post slopes */
				gen `prefix'_x_t`tper' = (`tvar' - `t') * `prefix'_x`tper' if `touse'
				local rhs `rhs' `prefix'_x`tper' `prefix'_x_t`tper'
			}

		} // end quietly

		/* run Praisk or GLM (Newey) regression */
		tsset
		if `lag_auto' {
			local lag_P = 0
			if `seas_on' local lag_P = `seas_p'
			else if "`period'" == "m" local lag_P = 12
			else if "`period'" == "q" local lag_P = 4
			else if "`period'" == "w" local lag_P = 52
			else if "`period'" == "h" local lag_P = 2
			else if "`period'" == "d" local lag_P = 7
			if "`praisk'" != "" local lag_mod praisk
			else if "`betark'" != "" local lag_mod betark
			else local lag_mod glm
			_itsa_aclag `dvar1' `rhs' `xvar' if `touse' & `pvar'==`treatid' [`weight' `exp'], model(`lag_mod') maxuser(`lag_max') period(`lag_P') betay(`dvar') glmopts(`options')
			local lag = r(lag)
			local lag_maxused = r(maxlag)
			local lag_q = r(q)
			tempname aclag
			matrix `aclag' = r(results)
		}
		if "`praisk'" != "" {
			praisk `dvar1' `rhs' `xvar' if `touse' & `pvar'==`treatid' , lag(`lag') `options'
			/* create matrix of r(table) to ensure it is available */
			matrix table =r(table)
			
			local z_t t
			local z_t_p P>|t|
			
			/* capture level specified in estimation model */
			local clv `r(level)'		
			local cil `=length("`clv'")'
			
			if "`ci'" == "" {
				quietly predictnl `prefix'_s_`dname'_pred = predict() //if e(sample)
			}
			else {
				tempvar lcl ucl
				quietly predictnl `prefix'_s_`dname'_pred = predict() if e(sample), ci(`lcl' `ucl')  df(`e(df_r)') level(`clv')	
			}
			local itsavars `dvar' `rhs' `prefix'_s_`dname'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		
		} // end praisk
		/* if betark is specified */
		else if "`betark'" != "" {
			betark `dvar' `rhs' `xvar' if `touse' & `pvar'==`treatid' , lag(`lag') `options'
			capture matrix table = r(table)
			if _rc {
				quietly _coef_table
				matrix table = r(table)
			}
			
			local z_t z
			local z_t_p P>|z|
			
			local clv `r(level)'
			local cil `=length("`clv'")'
			
			if "`ci'" == "" {
				quietly predict `prefix'_s_`dname'_pred if e(sample), xb
				quietly replace `prefix'_s_`dname'_pred = invlogit(`prefix'_s_`dname'_pred) if e(sample)
			}
			else {
				tempvar lcl ucl
				quietly predictnl `prefix'_s_`dname'_pred = predict(xb) if e(sample), ci(`lcl' `ucl') level(`clv')
				quietly replace `prefix'_s_`dname'_pred = invlogit(`prefix'_s_`dname'_pred) if e(sample)
				quietly replace `lcl' = invlogit(`lcl') if e(sample)
				quietly replace `ucl' = invlogit(`ucl') if e(sample)
			}
			local itsavars `dvar' `rhs' `prefix'_s_`dname'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		}
		/* GLM */
		else {
			* first run is to get values for vfactor
			qui glm2 `dvar1' `rhs' `xvar' if `touse' & `pvar'==`treatid' [`weight' `exp'], force nodisplay `options'
			local vfac =  `e(N)'  /  `e(df)'
			* rerun it again, now with adjustment for autocorrelation
			glm2 `dvar1' `rhs' `xvar' if `touse' & `pvar'==`treatid' [`weight' `exp'], force vce(hac nwest `lag') vfactor(`vfac') `options'	
			/* create matrix of r(table) to ensure it is available */
			matrix table =r(table)
			
			local z_t z
			local z_t_p P>|z|
			
			/* capture level specified in estimation model */
			local clv `r(level)'		
			local cil `=length("`clv'")'
			
			if "`ci'" == "" {
				quietly predictnl `prefix'_s_`dname'_pred = predict() if e(sample)
			}
			else {
				tempvar lcl ucl
				quietly predictnl `prefix'_s_`dname'_pred = predict() if e(sample), ci(`lcl' `ucl') level(`clv') 
			}
			local itsavars `dvar' `rhs' `prefix'_s_`dname'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		
		}
		
		if "`cf'" != "" {
			// get xvars from r(table)
			local colnames: colnames table
			if "`betark'" != "" {
				local coleqs: coleq table
				local eq1: word 1 of `coleqs'
				local cn_all `colnames'
				local colnames
				local j = 0
				foreach cn of local cn_all {
					local ++j
					local eqj: word `j' of `coleqs'
					if "`eqj'" == "`eq1'" local colnames `colnames' `cn'
				}
			}
			gen_cf , cmdlne(`colnames') prefix(`prefix')
			local text = r(expr)
			tempvar _cf
			
			// GLM model
			if e(cmd) == "glm" {
			
				// if logit link, predict probabilities
				if e(linkt) == "Logit" {
					qui gen `_cf' = exp(`text') if `touse'
					qui replace `_cf' =  `_cf' / (1 + `_cf') if `touse'				
				}
			
				// if probit link, predict probabilities
				else if e(linkt) == "Probit" {
					qui gen `_cf' = normal(`text') if `touse'				
				}
	
				// if log link, predict count
				else if e(linkt) == "Log" {
					qui gen `_cf' = exp(`text') if `touse'				
				}	
			
				// if cloglog link, predict probabilities
				else if e(linkt) == "Complementary log–log" {
					qui gen `_cf' = 1 - exp(-exp(`text')) if `touse'
				}
			
				// if nbinomial link, predict probabilities
				else if e(linkt) == "Neg. Binomial" {
					qui gen `_cf' = exp(`text') if `touse'
					qui replace `_cf' = 1 * `_cf' / (1 - `_cf') if `touse'
				}
			
				// if log-log link, predict probabilities
				else if e(linkt) == "Log-log" {
					qui gen `_cf' = `text' if `touse'				
					qui replace `_cf' = exp(-exp(-`_cf')) if `touse'
				}
			
				// if reciprical (power -1) link, predict probabilities
				else if e(linkt) == "Reciprocal" {	
					qui gen `_cf' = `text' if `touse'	
					qui replace `_cf' = 1 / `_cf' if `touse'
				}
			
				// if (power -2) link, predict probabilities
				else if e(linkt) == "Power(-2)" {	
					qui gen `_cf' = 1/sqrt(`text') if `touse'	
				}
			
				// if another power is specified as the link, predict probabilities
				else if e(linkt) == "Power" {
					if regexm(e(linkf), "\(([-0-9]+)\)") {
						local power = regexs(1)
						qui gen `_cf' = `text' if `touse'
						qui replace `_cf' = `_cf'^(1/`power') if `touse'
					}
				}
			
				// if odds power link, predict probabilities
				else if e(linkt) == "Odds power" {
					if regexm(e(linkf), "\(([-0-9]+)\)") {
						local power = regexs(1)		
						qui gen `_cf' = `text' if `touse'	
						replace `_cf' = 1 / (1 + (1 + `power' * `_cf')^(-1 / `power'))
					}
				}	

				// if log complement link, predict probabilities
				else if e(linkt) ==	"Log complement" {
					qui gen `_cf' = 1-exp(`text') if `touse'				
				}

				// if identity link, predict xb
				else if e(linkt) == "Identity" {
					qui gen `_cf' = `text' if `touse'
				}
			} // end glm
			/* if betark is specified */
			else if e(cmd) == "betark" {
				qui gen `_cf' = invlogit(`text') if `touse'
			}
			
			// Prais model
			else {
				qui gen `_cf' = `text' if `touse'				
			}
			
		} // end "cf"

		/**************************************************************
		*  LINCOM: SINGLE GROUP IN MULTIPLE PANELS                    *
		***************************************************************/
		if "`posttrend'" != ""{

			local bexp "_b[`prefix'_t]"
			
			/* Start Loop over time */
			foreach t in `trperiod' {
				* format trperiod date for lincom output
				local tper = strofreal(`t',"`tsfr'")
				* format trperiod date for lincom title
				local tperl = strofreal(`t',"`tsf'")
				local bexp = "`bexp'+_b[`prefix'_x_t`tper']"
				qui lincom `"`bexp'"', level(`clv')
				qui return list
				di _newline(1)
				di in smcl in green _col(20) " Postintervention Linear Trend: `tperl'"  _newline
				di  "Treated: `bexp'"
				#delim ;
				di in smcl in gr "{hline 13}{c TT}{hline 64}"
				_newline "Linear Trend {c |}"
				_col(21) "Coef. "
				_col(29) "Std. Err."
				_col(44) "`z_t'"
				_col(49) "`z_t_p'"
				_col(`=61-`cil'') `"[`clv'% Conf. Interval]"'
				_newline
				in gr in smcl "{hline 13}{c +}{hline 64}"
				_newline
				_col(1) "     Treated"  /* ARGUMENT */
				_col(14) "{c |}" in ye
				_col(17) %9.7g r(estimate)
				_col(28) %9.7g r(se)
				_col(38) %8.2f r(`z_t')
				_col(46) %8.3f r(p)
				_col(58) %9.7g r(lb)
				_col(70) %9.7g r(ub)
				_newline
				in gr in smcl "{hline 13}{c BT}{hline 64}"
				;
				#delim cr
			} /* end trperiod */
		
		} /* end if posttrend and lincom block */
		
		
		/************************************************
		*             PLOT SECTION FOR TYPE 2           *
		*************************************************/
		if `"`figure'`figure2'"' != "" {   /* Start Figure Loop */
			/* graph; get variable labels if they exist */
			local ydesc
			if strpos("`dvar1'", ".") == 0 local ydesc : var label `dvar'
			if `"`ydesc'"' == "" local ydesc "`dvar1'"
			local tdesc : var label `tvar'
			if `"`tdesc'"' == "" local tdesc "`tvar'"

			local treatdesc: label ( `pvar' )  `treatid'
			if "`treatdesc'" == "" local treatdesc "Treated"

			if "`praisk'" !="" {
				local note "Prais-Winsten AR(`lag') regression"
			}
			else if "`betark'" != "" {
				local note "Beta AR(`lag') regression, link(`e(linkt)')"
			}
			else {
				local note "GLM model: family(`e(varfunct)'), link(`e(linkt)') with Newey-West standard errors - lag(`lag')"
			}
			if `seas_on' & `seas_k' > 0 local note "`note', seasonally adjusted"

			/* create predicted values for plots */
			quietly {
				tempvar ypred_t
				gen `ypred_t' = `prefix'_s_`dname'_pred

				local tct: word count `trperiod'
				local tmax: word `tct' of `trperiod'

				local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar tp_t`k' plt_t`k'
					if `k'== 1 {
						gen `tp_t`k'' = `ypred_t' if `tvar'<=`t' & `pvar'==`treatid'
						replace `tp_t`k''=. if `tvar'==`t' & `pvar'==`treatid'
						ipolate `tp_t`k'' `tvar' if `tvar' <=`t' & `pvar'==`treatid', gen(`plt_t`k'') epolate
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `tp_t`k'' = `ypred_t' if `tvar'>=`tlast' & `tvar'<=`t' & `pvar'==`treatid'
						replace `tp_t`k'' = . if `tvar'==`t' & `pvar'==`treatid'
						ipolate `tp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `pvar'==`treatid', gen(`plt_t`k'') epolate
					}
					if `k' ==`tct' {
						tempvar pltx
						gen `pltx' = `ypred_t' if `tvar'>=`tmax' & `pvar'==`treatid'
					}
				}  /* end of TRPERIOD LOOP */
				
				/* create CI values for plots */				
				if "`ci'" != "" {	
					tempvar lcl_t ucl_t
					gen `lcl_t' = `lcl' 
					gen `ucl_t' = `ucl'	
					local tct: word count `trperiod'
					local tmax: word `tct' of `trperiod'
					local k = 0
					foreach t in `trperiod' {
						local k = `k' + 1
						tempvar lp_t`k' llt_t`k' up_t`k' ult_t`k'
						if `k'== 1 {
							gen `lp_t`k'' = `lcl_t' if `tvar'<=`t' & `pvar'==`treatid'
							replace `lp_t`k''=. if `tvar'==`t' & `pvar'==`treatid'
							ipolate `lp_t`k'' `tvar' if `tvar' <=`t' & `pvar'==`treatid', gen(`llt_t`k'') epolate
							gen `up_t`k'' = `ucl_t' if `tvar'<=`t' & `pvar'==`treatid'
							replace `up_t`k''=. if `tvar'==`t' & `pvar'==`treatid'
							ipolate `up_t`k'' `tvar' if `tvar' <=`t' & `pvar'==`treatid', gen(`ult_t`k'') epolate						
						}
						if `k'> 1 & `k'<=`tct' {
							local klast = `k'-1
							local tlast: word `klast' of `trperiod'
							gen `lp_t`k'' = `lcl_t' if `tvar'>=`tlast' & `tvar'<=`t' & `pvar'==`treatid'
							replace `lp_t`k'' = . if `tvar'==`t'
							ipolate `lp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `pvar'==`treatid', gen(`llt_t`k'') epolate
							gen `up_t`k'' = `ucl_t' if `tvar'>=`tlast' & `tvar'<=`t' & `pvar'==`treatid'
							replace `up_t`k'' = . if `tvar'==`t' & `pvar'==`treatid'
							ipolate `up_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `pvar'==`treatid', gen(`ult_t`k'') epolate						
						}
						if `k' ==`tct' {
							tempvar lltx ultx
							gen `lltx' = `lcl_t' if `tvar'>=`tmax' & `pvar'==`treatid'
							gen `ultx' = `ucl_t' if `tvar'>=`tmax' & `pvar'==`treatid'						
						}
					}  /* end of TRPERIOD LOOP */
				}	// end CI	
				
				/* set up plot variables */
				forvalues k = 1/`tct' {
					local plotvars `plotvars' `plt_t`k''
					local cpart `cpart' l
					local mspart `mspart' none
					local lblack `lblack' black
				}
				
				if "`ci'" != "" {
					forvalues k = 1/`tct' {
						local plotvarsU `plotvarsU' `ult_t`k''
						local plotvarsL `plotvarsL' `llt_t`k'' 
						local lp `lp' solid
						local lblue `lblue' blue
					}
				} // end CI

				/* connect and msymbol options (affects post-intervention periods) */
				local cpart c(. l `cpart')
				local lc lcolor(black `lblack' black)
				local mspart  ms(O none `mspart')
				local plotvars `plotvars' `pltx' 
			
				/* affects post-intervention periods */
				if "`ci'" != "" {
					local lp lp(solid `lp' solid)
					local lc2 lcolor(blue `lblue' blue)
					local plotvarsL `plotvarsL' `lltx'
					local plotvarsU `plotvarsU' `ultx'
				}			

				/* separate multiple trperiods for subtitle */
				foreach t in `trperiod' {
					local tper = strofreal(`t',"`tsf'")
					local tperlist `tperlist' `tper'
				}
			
				if "`shade'" != "" {
					if "`ci'" != "" { 
						sum `dvar' if `pvar'==`treatid' & `touse', meanonly
						local mindvar_t = r(min)
						local maxdvar_t = r(max)
						sum `ypred_t' if `pvar'==`treatid' & `touse', meanonly
						local minypred_t = r(min)			
						local maxypred_t = r(max)
						sum `ucl_t' if `pvar'==`treatid' & `touse', meanonly
						local maxucl = r(max)
						sum `lcl_t' if `pvar'==`treatid' & `touse', meanonly
						local minlcl = r(min)	
						local down = min(`mindvar_t', `minypred_t',`minlcl')			
						local up = max(`maxdvar_t', `maxypred_t', `maxucl')				
					}
					else if "`ci'" == "" {
						sum `dvar' if `pvar'==`treatid' & `touse', meanonly
						local mindvar_t = r(min)
						local maxdvar_t = r(max)
						sum `ypred_t' if `pvar'==`treatid' & `touse', meanonly
						local minypred_t = r(min)			
						local maxypred_t = r(max)
						local down = min(`mindvar_t', `minypred_t')			
						local up = max(`maxdvar_t', `maxypred_t')
					}
					/* if user specifies smin and/or smax */
					if "`smin'" != "" {
						local down = `smin'
					}
					if "`smax'" != "" {
						local up = `smax'
					}				
					/* use _natscale to get "nice" lower and upper values for the shading */			
					_natscale `down' `up' `nat'
					local ylab ylabel(`r(min)'(`r(delta)')`r(max)') 
					tempvar upy
					gen `upy' = `r(max)' if `touse'
					local shhh (area `upy' `tvar' if `pvar'==`treatid' & inrange(`tvar', `shade1',`shade2') & `touse', base(`r(min)') bcolor(gs14) plotregion(margin(b=0 t=0)))	
				}	// end shade		
		
				/* CF graph */
				if "`cf'" != "" {
					local cf (line `_cf' `tvar' if `pvar'==`treatid' & `touse', lcolor(gs8) lpattern(longdash))		
				}

				/* lowess graph */
				if "`lowess'" != "" {
					if "`lowess2'" != "" {
						local low (lowess `dvar' `tvar' if `pvar'==`treatid' & `touse', lcolor(red) lpattern(solid) bw(`lowess2'))				
					}
					else {
						local low (lowess `dvar' `tvar' if `pvar'==`treatid' & `touse', lcolor(red) lpattern(solid))			
					}
				}			
			
				/* CI graph */			
				if "`ci'" != "" {
					local lcl (line `plotvarsL' `tvar' if `pvar'==`treatid' & `touse' [`weight' `exp'], `lc2' `lp') 
					local ucl (line `plotvarsU' `tvar' if `pvar'==`treatid' & `touse' [`weight' `exp'], `lc2' `lp') 	
				}
			
				/* get legend specs */
				get_leg_single , tperlist(`tperlist') tct(`tct') clv(`clv') lowess(`lowess') ci(`ci') shade(`shade') cf(`cf')
				local leg = r(leg)
			
			} // end quietly
			
			**************
			/* graph it */
			**************
			#delim ;
			noi tw 
			`shhh'					
			`low'
			`lcl'
			`ucl'
			`cf'
			(scatter  `dvar' `plotvars' `tvar' if `pvar'==`treatid' & `touse' [`weight' `exp'],
			`cpart' `mspart' `lc'
			xline(`trperiod', lpattern(shortdash) lcolor(black))
			mcolor(black)
			note(`"`note'"')
			ytitle("`ydesc'")
			xtitle("`tdesc'")
			title("`treatdesc'")
			`ylab'
			`leg'
			`figure2'
			;
			#delim cr
		} /* END OF FIGURE BLOCK */
	} /* END OF TYPE 2 BLOCK */

	/*************************************************
	TYPE 3 ANALYSIS: MULTIPLE GROUP ANALYSIS
	**************************************************/
	else if `atype'== 3 {
		/* variables based on trperiod */
  		quietly {
			bysort `touse' `pvar' (`tvar'): gen `prefix'_t = `tvar' - `tvar'[1] if `touse'
			gen byte `prefix'_z = `pvar' == `treatid' if `touse'
			gen `prefix'_z_t = `prefix'_z * `prefix'_t if `touse'
			local rhs `prefix'_t `prefix'_z `prefix'_z_t

			foreach t in `trperiod' {
				local tper = strofreal(`t',"`tsfr'")
				
				/* x will test change in level after intervention - controls */
				gen `prefix'_x`tper' = `tvar' >= `t' if `touse'
				/* xt will test difference in pre-post slopes - controls */
				gen `prefix'_x_t`tper' = (`tvar' - `t') * `prefix'_x`tper' if `touse'
				/* zx will test difference between groups in level after intervention */
				gen `prefix'_z_x`tper' = `prefix'_z * `prefix'_x`tper' if `touse'
				/* zxt will test difference between groups in pre-post slopes */
				gen `prefix'_z_x_t`tper' = `prefix'_x_t`tper' * `prefix'_z if `touse'
				local rhs `rhs' `prefix'_x`tper' `prefix'_x_t`tper' `prefix'_z_x`tper' `prefix'_z_x_t`tper'
			} /* end trperiod */
		} //end quietly

		/* run Praisk or Newey regression */
		tsset
		if `lag_auto' {
			local lag_P = 0
			if `seas_on' local lag_P = `seas_p'
			else if "`period'" == "m" local lag_P = 12
			else if "`period'" == "q" local lag_P = 4
			else if "`period'" == "w" local lag_P = 52
			else if "`period'" == "h" local lag_P = 2
			else if "`period'" == "d" local lag_P = 7
			if "`praisk'" != "" local lag_mod praisk
			else if "`betark'" != "" local lag_mod betark
			else local lag_mod glm
			local lag_rhs `prefix'_t
			foreach t in `trperiod' {
				local tper = strofreal(`t',"`tsfr'")
				local lag_rhs `lag_rhs' `prefix'_x`tper' `prefix'_x_t`tper'
			}
			_itsa_aclag `dvar1' `lag_rhs' `xvar' if `touse' & `pvar'==`treatid' [`weight' `exp'], model(`lag_mod') maxuser(`lag_max') period(`lag_P') betay(`dvar') glmopts(`options')
			local lag = r(lag)
			local lag_maxused = r(maxlag)
			local lag_q = r(q)
			tempname aclag
			matrix `aclag' = r(results)
		}
		if "`praisk'" != "" {
			praisk `dvar1' `rhs' `xvar' if `touse' `if2' , lag(`lag') `options'
			/* create matrix of r(table) to ensure it is available for -itsamatch- */
			matrix table =r(table)
			
			local z_t t
			local z_t_p P>|t|				
		}
		/* if betark is specified */
		else if "`betark'" != "" {
			betark `dvar' `rhs' `xvar' if `touse' `if2' , lag(`lag') `options'
			capture matrix table = r(table)
			if _rc {
				quietly _coef_table
				matrix table = r(table)
			}
			local z_t z
			local z_t_p P>|z|
		}
		else {
			* first run is to get values for vfactor
			qui glm2 `dvar1' `rhs' `xvar' if `touse' `if2' [`weight' `exp'], force nodisplay `options'
			local vfac =  `e(N)'  /  `e(df)'
			* rerun it again, now with adjustment for autocorrelation
			glm2 `dvar1' `rhs' `xvar' if `touse' `if2' [`weight' `exp'], force vce(hac nwest `lag') vfactor(`vfac') `options'
			
			/* create matrix of r(table) to ensure it is available for -itsamatch- */
			matrix table =r(table)
			
			local z_t z
			local z_t_p P>|z|			
		}
		
		/* capture level specified in estimation model */
		local clv `r(level)'
		local cil `=length("`clv'")'
		
		/* generating CI values depending on whether the model was praisk, GLM, or betark */
		if "`ci'" == "" {
			if "`betark'" != "" {
				quietly predict `prefix'_m_`dvar'_pred if e(sample), xb
				quietly replace `prefix'_m_`dvar'_pred = invlogit(`prefix'_m_`dvar'_pred) if e(sample)
			}
			else {
				quietly predictnl `prefix'_m_`dvar'_pred = predict() if e(sample)
			}
			local itsavars `dvar' `rhs' `prefix'_m_`dvar'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		}
		else {
			tempvar lcl ucl
			if "`praisk'" != "" {
				quietly predictnl `prefix'_m_`dvar'_pred = predict() if e(sample), ci(`lcl' `ucl')  df(`e(df_r)') level(`clv')	
			}
			else if "`betark'" != "" {
				quietly predictnl `prefix'_m_`dvar'_pred = predict(xb) if e(sample), ci(`lcl' `ucl') level(`clv')
				quietly replace `prefix'_m_`dvar'_pred = invlogit(`prefix'_m_`dvar'_pred) if e(sample)
				quietly replace `lcl' = invlogit(`lcl') if e(sample)
				quietly replace `ucl' = invlogit(`ucl') if e(sample)
			}
			else {
				quietly predictnl `prefix'_m_`dvar'_pred = predict() if e(sample), ci(`lcl' `ucl') level(`clv') 
			}
			local itsavars `dvar' `rhs' `prefix'_m_`dvar'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"			
		} // end CI			
	
		/*******************************************
		 LINCOM:   MULTIPLE GROUP COMPARISON       *
		********************************************/
		if "`posttrend'" != "" {
		
			/* Start Loop over time */
         	local btexp "_b[`prefix'_t] + _b[`prefix'_z_t]"
            local bcexp "_b[`prefix'_t]"
           	local bdexp "_b[`prefix'_z_t]"

			foreach t in `trperiod' {
				* format trperiod date for lincom output
				local tper = strofreal(`t',"`tsfr'")
				* format trperiod date for lincom title
				local tperl = strofreal(`t',"`tsf'")
				di _newline(1)
				di in smcl in green _col(20) "Comparison of Linear Postintervention Trends: `tperl'"
				di _newline

				local btexp "`btexp' + _b[`prefix'_x_t`tper'] + _b[`prefix'_z_x_t`tper']"
				local bcexp "`bcexp' + _b[`prefix'_x_t`tper']"
  				local bdexp "`bdexp' +  _b[`prefix'_z_x_t`tper']"

				di  "Treated    : `btexp'"
				di  "Controls   : `bcexp'"
		    	di  "Difference : `bdexp'"

				/* TREATED */
				qui lincom `"`btexp'"', level(`clv')
				qui return list
				#delim ;

				di in smcl in gr "{hline 13}{c TT}{hline 64}"
				_newline "Linear Trend {c |}"
				_col(21) "Coef. "
				_col(29) "Std. Err."
				_col(44) "`z_t'"
				_col(49) "`z_t_p'"
				_col(`=61-`cil'') `"[`clv'% Conf. Interval]"'
				_newline
				in gr in smcl "{hline 13}{c +}{hline 64}"
				_newline

				_col(1) "     Treated"
				_col(14) "{c |}" in ye
				_col(17) %9.7g r(estimate)
				_col(28) %9.7g r(se)
				_col(38) %8.2f r(`z_t')
				_col(46) %8.3f r(p)
				_col(58) %9.7g r(lb)
				_col(70) %9.7g r(ub)
				;

				#delim cr

				/* CONTROLS */
				qui lincom `"`bcexp'"', level(`clv')
				qui return list
				#delim ;
				di  in smcl in gr
				_col(1) "    Controls"
				_col(14) "{c |}" in ye
				_col(17) %9.7g r(estimate)
				_col(28) %9.7g r(se)
				_col(38) %8.2f r(`z_t')
				_col(46) %8.3f r(p)
				_col(58) %9.7g r(lb)
				_col(70) %9.7g r(ub);
				#delim cr
				di in gr in smcl "{hline 13}{c +}{hline 64}"

				/* DIFFERENCE */
				qui lincom `"`bdexp'"', level(`clv')
				qui return list
				#delim ;
				di  in smcl in gr
				_col(1) "  Difference"
				_col(14) "{c |}" in ye
				_col(17) %9.7g r(estimate)
				_col(28) %9.7g r(se)
				_col(38) %8.2f r(`z_t')
				_col(46) %8.3f r(p)
				_col(58) %9.7g r(lb)
				_col(70) %9.7g r(ub);
				di in smcl in gr "{hline 13}{c BT}{hline 64}";
				#delim cr
			} /* End of TRPERIOD LOOP */
		}  /* END OF two-group posttrend LINCOM */

		/************************************************
		 *             PLOT SECTION FOR TYPE 3          *
		 ************************************************/

		if `"`figure'`figure2'"' != "" {   /* Start Figure Loop */

			/* graph; get variable labels if they exist */
			local ydesc
			if strpos("`dvar1'", ".") == 0 local ydesc : var label `dvar'
					if `"`ydesc'"' == "" local ydesc "`dvar1'"
			local tdesc : var label `tvar'
			if `"`tdesc'"' == "" local tdesc "`tvar'"

			local treatdesc: label (`pvar')  `treatid'
			if "`treatdesc'" == "" local treatdesc "Treated"

			if "`praisk'" !="" {
				local note "Prais-Winsten AR(`lag') regression"
			}
			else if "`betark'" != "" {
				local note "Beta AR(`lag') regression, link(`e(linkt)')"
			}
			else {
				local note "GLM model: family(`e(varfunct)'), link(`e(linkt)') with Newey-West standard errors - lag(`lag')"
			}
			if `seas_on' & `seas_k' > 0 local note "`note', seasonally adjusted"

			preserve

			 /* collapse actual & predicted for treat/control means */
			collapse (mean) `dvar' `prefix'_m_`dvar'_pred `lcl' `ucl' ///
				if `touse' `if2' [`weight' `exp'], by(`tvar' `prefix'_z)

			local istreat   `prefix'_z==1
			local iscontrol `prefix'_z==0

			/* start quietly loop */			
			quietly {   
				
				tempvar ypred_t ypred_c
				gen `ypred_t' =  `prefix'_m_`dvar'_pred if `istreat'
				gen `ypred_c' =  `prefix'_m_`dvar'_pred if `iscontrol'
				
				if "`ci'" != "" {
					tempvar lcl_t ucl_t lcl_c ucl_c
					gen `lcl_t' = `lcl' if `istreat'
					gen `ucl_t' = `ucl' if `istreat'	
					gen `lcl_c' = `lcl' if `iscontrol'					
					gen `ucl_c' = `ucl' if `iscontrol'					
				}
				
				local tct: word count `trperiod'
				local tmax: word `tct' of `trperiod'

				local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar tp_t`k' plt_t`k'
					if `k'== 1 {
						gen `tp_t`k'' = `ypred_t' if `tvar'<=`t' & `istreat'
						replace `tp_t`k''=. if `tvar'==`t' & `istreat'
						ipolate `tp_t`k'' `tvar' if `tvar' <=`t' & `istreat', gen(`plt_t`k'') epolate
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `tp_t`k'' = `ypred_t' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat'
						replace `tp_t`k'' = . if `tvar'==`t' & `istreat'
						ipolate `tp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat', gen(`plt_t`k'') epolate
					}
					if `k' ==`tct' {
						tempvar pltx_t
						gen `pltx_t' = `ypred_t' if `tvar'>=`tmax' &  `istreat'
					}
				} /* end "predict" trperiod loop - treatment */
				
	
				/* create CI values for plots - treatment */				
				if "`ci'" != "" {	
					local tct: word count `trperiod'
					local tmax: word `tct' of `trperiod'
					local k = 0
					foreach t in `trperiod' {
						local k = `k' + 1
						tempvar lp_t`k' llt_t`k' up_t`k' ult_t`k'
						if `k'== 1 {
							gen `lp_t`k'' = `lcl_t' if `tvar'<=`t' & `istreat'
							replace `lp_t`k''=. if `tvar'==`t' & `istreat'
							ipolate `lp_t`k'' `tvar' if `tvar' <=`t' & `istreat', gen(`llt_t`k'') epolate
							gen `up_t`k'' = `ucl_t' if `tvar'<=`t' & `istreat'
							replace `up_t`k''=. if `tvar'==`t' & `istreat'
							ipolate `up_t`k'' `tvar' if `tvar' <=`t' & `istreat', gen(`ult_t`k'') epolate						
						}
						if `k'> 1 & `k'<=`tct' {
							local klast = `k'-1
							local tlast: word `klast' of `trperiod'
							gen `lp_t`k'' = `lcl_t' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat'
							replace `lp_t`k'' = . if `tvar'==`t'
							ipolate `lp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat', gen(`llt_t`k'') epolate
							gen `up_t`k'' = `ucl_t' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat'
							replace `up_t`k'' = . if `tvar'==`t' & `istreat'
							ipolate `up_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat', gen(`ult_t`k'') epolate						
						}
						if `k' ==`tct' {
							tempvar lltx ultx
							gen `lltx' = `lcl_t' if `tvar'>=`tmax' & `istreat'
							gen `ultx' = `ucl_t' if `tvar'>=`tmax' & `istreat'	
						}
					}  /* end of TRPERIOD LOOP */
				}	// end CI	
				
				/* set up plot variables for treated */
				forvalues k = 1/`tct' {
					local plotvars_t `plotvars_t'  `plt_t`k''
					local cpart `cpart' l
					local mspart `mspart' none
					local lblack `lblack' black
					local mblack `mblack' black
				}

				/* connect and msymbol options */
				local cpart c(. l `cpart')
				local lc lcolor(black `lblack' black)
				local mc mcolor(black `mblack' black)

				local tmspart  ms(O none `mspart')
				local plotvars_t `plotvars_t' `pltx_t'		
			
				if "`ci'" != "" {
					forvalues k = 1/`tct' {
						local plotvars_t_L `plotvars_t_L' `llt_t`k''
						local plotvars_t_U `plotvars_t_U' `ult_t`k''
						local lblue `lblue' blue
						local lp `lp' solid
					}
				} // end CI					

				/* affects post-intervention periods */
				if "`ci'" != "" {
					local lc2 lcolor(blue `lblue' blue)
					local lp lp(solid `lp' solid)						
					local plotvars_t_L `plotvars_t_L' `lltx'
					local plotvars_t_U `plotvars_t_U' `ultx'
				}

				/* new CONTROLS plot section */
				local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar tp_c`k' plt_c`k'
					if `k'== 1 {
						gen `tp_c`k'' = `ypred_c' if `tvar'<=`t' & `iscontrol'
						replace `tp_c`k''=. if `tvar'==`t' & `iscontrol'
						ipolate `tp_c`k'' `tvar' if `tvar' <=`t' & `iscontrol', gen(`plt_c`k'') epolate
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `tp_c`k'' = `ypred_c' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol'
						replace `tp_c`k'' = . if `tvar'==`t' & `iscontrol'
						ipolate `tp_c`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol', gen(`plt_c`k'') epolate
					}
					if `k' ==`tct' {
						tempvar pltx_c
						gen `pltx_c' = `ypred_c' if `tvar'>=`tmax' &  `iscontrol'
					}
				} /* end trperiod loop - controls */
					
				/* create CI values for plots - CONTROLS */				
				if "`ci'" != "" {	
					local tct: word count `trperiod'
					local tmax: word `tct' of `trperiod'
					local k = 0
					foreach t in `trperiod' {
						local k = `k' + 1
						tempvar lp_c`k' llt_c`k' up_c`k' ult_c`k'
						if `k'== 1 {
							gen `lp_c`k'' = `lcl_c' if `tvar'<=`t' & `iscontrol'
							replace `lp_c`k''=. if `tvar'==`t' & `iscontrol'
							ipolate `lp_c`k'' `tvar' if `tvar' <=`t' & `iscontrol', gen(`llt_c`k'') epolate
							gen `up_c`k'' = `ucl_c' if `tvar'<=`t' & `iscontrol'
							replace `up_c`k''=. if `tvar'==`t' & `iscontrol'
							ipolate `up_c`k'' `tvar' if `tvar' <=`t' & `iscontrol', gen(`ult_c`k'') epolate						
						}
						if `k'> 1 & `k'<=`tct' {
							local klast = `k'-1
							local tlast: word `klast' of `trperiod'
							gen `lp_c`k'' = `lcl_c' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol'
							replace `lp_c`k'' = . if `tvar'==`t'
							ipolate `lp_c`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol', gen(`llt_c`k'') epolate
							gen `up_c`k'' = `ucl_c' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol'
							replace `up_c`k'' = . if `tvar'==`t' & `iscontrol'
							ipolate `up_c`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol', gen(`ult_c`k'') epolate						
						}
						if `k' ==`tct' {
							tempvar llcon ulcon
							gen `llcon' = `lcl_c' if `tvar'>=`tmax' & `iscontrol'
							gen `ulcon' = `ucl_c' if `tvar'>=`tmax' & `iscontrol'	
						}
					}  /* end of TRPERIOD LOOP */
				}	// end CI	
		
				/* set up plot variables - CONTROLS */
				forvalues k = 1/`tct' {
					local plotvars_c `plotvars_c' `plt_c`k''
					local clp `clp' dash
				}

				/* connect and msymbol options for controls */
				local cmspart  ms(Oh `mspart' none)
				local clp lpattern(blank `clp' dash)

				local plotvars_c `plotvars_c' `pltx_c'
			
				if "`ci'" != "" {
					forvalues k = 1/`tct' {
						local plotvars_c_L `plotvars_c_L' `llt_c`k''
						local plotvars_c_U `plotvars_c_U' `ult_c`k''
						local lgreen `lgreen' green
						local lp3 `lp3' solid
					}
				} // end CI	
					
				/* affects post-intervention periods */
				if "`ci'" != "" {
					local lc3 lcolor(green `lgreen' green)
					local lp3 lp(solid `lp3' solid)		
					local plotvars_c_L `plotvars_c_L' `llcon'
					local plotvars_c_U `plotvars_c_U' `ulcon'
					
					local lclt (line `plotvars_t_L' `tvar', `lc2' `lp') 
					local uclt (line `plotvars_t_U' `tvar', `lc2' `lp')
					local lclc (line `plotvars_c_L' `tvar', `lc3' `lp3') 
					local uclc (line `plotvars_c_U' `tvar', `lc3' `lp3')
					
				}
				
				tempvar dvar_t dvar_c
				gen `dvar_t' = `dvar' if `istreat'
				gen `dvar_c' = `dvar' if `iscontrol'

				/* separate multiple trperiods for subtitle */
				foreach t in `trperiod' {
					local tper = strofreal(`t',"`tsf'")
					local tperlist `tperlist' `tper'
				}
			
				if "`shade'" != "" {
					if "`ci'" != "" { 
						sum `dvar_t', meanonly
						local mindvar_t = r(min)
						local maxdvar_t = r(max)
					
						sum `ypred_t', meanonly
						local minypred_t = r(min)			
						local maxypred_t = r(max)
					
						sum `dvar_c', meanonly
						local mindvar_c = r(min)
						local maxdvar_c = r(max)
					
						sum `ypred_c', meanonly
						local minypred_c = r(min)			
						local maxypred_c = r(max)
					
						sum `ucl_t', meanonly
						local maxucl_t = r(max)
					
						sum `ucl_c', meanonly
						local maxucl_c = r(max)
					
						sum `lcl_t', meanonly
						local minlcl_t = r(min)
					
						sum `lcl_c', meanonly
						local minlcl_c = r(min)					
					
						local down = min(`mindvar_t', `minypred_t',`minlcl_t',`mindvar_c', `minypred_c',`minlcl_c')			
						local up = max(`maxdvar_t', `maxypred_t', `maxucl_t', `maxdvar_c', `maxypred_c', `maxucl_c')				
					}
					else if "`ci'" == "" {
						sum `dvar_t', meanonly
						local mindvar_t = r(min)
						local maxdvar_t = r(max)
					
						sum `ypred_t', meanonly
						local minypred_t = r(min)			
						local maxypred_t = r(max)
					
						sum `dvar_c', meanonly
						local mindvar_c = r(min)
						local maxdvar_c = r(max)
					
						sum `ypred_c', meanonly
						local minypred_c = r(min)			
						local maxypred_c = r(max)
					
						local down = min(`mindvar_t', `minypred_t',`mindvar_c', `minypred_c')			
						local up = max(`maxdvar_t', `maxypred_t',`maxdvar_c', `maxypred_c')
					}
					/* if user specifies smin and/or smax */
					if "`smin'" != "" {
						local down = `smin'
					}
					if "`smax'" != "" {
						local up = `smax'
					}				
					/* use _natscale to get "nice" lower and upper values for the shading */				
					_natscale `down' `up' `nat'
					local ylab ylabel(`r(min)'(`r(delta)')`r(max)') 
					tempvar upy
					gen `upy' = `r(max)' 
					local shhh (area `upy' `tvar' if inrange(`tvar', `shade1',`shade2'), base(`r(min)')  bcolor(gs14) plotregion(margin(b=0 t=0)))				
				}	// end shade		

				#delim ;
				/* Titles for Two-Group Comparison */
				local titlesec
				ytitle("`ydesc'")
				xtitle("`tdesc'")
				title("`treatdesc' and average of controls")
				subtitle("Intervention starts: `tperlist'")
				;
				#delim cr

				if "`lowess'" != "" {
					if "`lowess2'" != "" {
						local lowt (lowess `dvar_t'  `tvar', lcolor(red) lpattern(solid) bw(`lowess2')) 
						local lowc (lowess `dvar_c'  `tvar', lcolor(orange) lpattern(solid) bw(`lowess2'))	
					}
					else {
						local lowt (lowess `dvar_t'  `tvar', lcolor(red) lpattern(solid)) 
						local lowc (lowess `dvar_c'  `tvar', lcolor(orange) lpattern(solid))		
					}
				} // end lowess	
				
				/* get legend specs */
				get_leg_multi , treatdesc(`treatdesc')  tperlist(`tperlist') tct(`tct') clv(`clv') lowess(`lowess') ci(`ci') shade(`shade')
				local mleg = r(mleg)
				
			} // end quietly				
				
			**************
			/* graph it */
			**************
			twoway ///
				`shhh' ///				
				(scatter  `dvar_t' `plotvars_t' `tvar', `cpart' `tmspart' `lc' `mc') ///
				(scatter  `dvar_c' `plotvars_c' `tvar', `cpart' `cmspart' `lc' `mc' `clp') ///
				`lowt' ///
				`lowc' ///
				`lclt' ///
				`uclt' ///	
				`lclc' ///
				`uclc' ///	
				, xline(`trperiod', lpattern(shortdash) lcolor(black)) ///
				`ylab' ///						
				`mleg' ///
				`titlesec' note(`"`note'"') `figure2'
		}   /* End of Figure Block */
	}   /* End of Type 3 */
	
	/**************************************************
	TYPE 4 ANALYSIS: Triple difference model (DDD-ITSA)
	***************************************************/
	else if `atype'== 4 {
		quietly {
			bysort `touse' `pvar' (`tvar'): gen `prefix'_t = `tvar' - `tvar'[1] if `touse'
			gen byte `prefix'_z1 = `pvar' == `treatid' if `touse'
			gen byte `prefix'_z2 = inlist(`pvar' `contid2') if `touse'
			gen `prefix'_z1_t = `prefix'_z1 * `prefix'_t if `touse'
			gen `prefix'_z2_t = `prefix'_z2 * `prefix'_t if `touse'
			local rhs `prefix'_t `prefix'_z1 `prefix'_z2 `prefix'_z1_t `prefix'_z2_t

			foreach t in `trperiod' {
				local tper = strofreal(`t',"`tsfr'")
				gen `prefix'_x`tper' = `tvar' >= `t' if `touse'
				gen `prefix'_x_t`tper' = (`tvar' - `t') * `prefix'_x`tper' if `touse'
				gen `prefix'_z1_x`tper' = `prefix'_z1 * `prefix'_x`tper' if `touse'
				gen `prefix'_z1_x_t`tper' = `prefix'_x_t`tper' * `prefix'_z1 if `touse'
				gen `prefix'_z2_x`tper' = `prefix'_z2 * `prefix'_x`tper' if `touse'
				gen `prefix'_z2_x_t`tper' = `prefix'_x_t`tper' * `prefix'_z2 if `touse'
				local rhs `rhs' `prefix'_x`tper' `prefix'_x_t`tper' `prefix'_z1_x`tper' `prefix'_z1_x_t`tper' `prefix'_z2_x`tper' `prefix'_z2_x_t`tper'
			}
		} // end quietly

		tsset
		if `lag_auto' {
			local lag_P = 0
			if `seas_on' local lag_P = `seas_p'
			else if "`period'" == "m" local lag_P = 12
			else if "`period'" == "q" local lag_P = 4
			else if "`period'" == "w" local lag_P = 52
			else if "`period'" == "h" local lag_P = 2
			else if "`period'" == "d" local lag_P = 7
			if "`praisk'" != "" local lag_mod praisk
			else if "`betark'" != "" local lag_mod betark
			else local lag_mod glm
			local lag_rhs `prefix'_t
			foreach t in `trperiod' {
				local tper = strofreal(`t',"`tsfr'")
				local lag_rhs `lag_rhs' `prefix'_x`tper' `prefix'_x_t`tper'
			}
			_itsa_aclag `dvar1' `lag_rhs' `xvar' if `touse' & `pvar'==`treatid' [`weight' `exp'], model(`lag_mod') maxuser(`lag_max') period(`lag_P') betay(`dvar') glmopts(`options')
			local lag = r(lag)
			local lag_maxused = r(maxlag)
			local lag_q = r(q)
			tempname aclag
			matrix `aclag' = r(results)
		}
		// praisk model
		if "`praisk'" != "" {
			praisk `dvar1' `rhs' `xvar' if `touse' `if2' , lag(`lag') `options'
			matrix table =r(table)
			local z_t t
			local z_t_p P>|t|				
		}
		/* if betark is specified */
		else if "`betark'" != "" {
			betark `dvar' `rhs' `xvar' if `touse' `if2' , lag(`lag') `options'
			capture matrix table = r(table)
			if _rc {
				quietly _coef_table
				matrix table = r(table)
			}
			local z_t z
			local z_t_p P>|z|
		}
		// glm model
		else {
			qui glm2 `dvar1' `rhs' `xvar' if `touse' `if2' [`weight' `exp'], force nodisplay `options'
			local vfac =  `e(N)'  /  `e(df)'
			glm2 `dvar1' `rhs' `xvar' if `touse' `if2' [`weight' `exp'], force vce(hac nwest `lag') vfactor(`vfac') `options'
			matrix table =r(table)
			local z_t z
			local z_t_p P>|z|			
		}
    
		local clv `r(level)'
		local cil `=length("`clv'")'
    
		if "`ci'" == "" {
			if "`betark'" != "" {
				quietly predict `prefix'_m_`dvar'_pred if e(sample), xb
				quietly replace `prefix'_m_`dvar'_pred = invlogit(`prefix'_m_`dvar'_pred) if e(sample)
			}
			else {
				quietly predictnl `prefix'_m_`dvar'_pred = predict() if e(sample)
			}
			local itsavars `dvar' `rhs' `prefix'_m_`dvar'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"
		}
		else {
			tempvar lcl ucl
			if "`praisk'" != "" {
				quietly predictnl `prefix'_m_`dvar'_pred = predict() if e(sample), ci(`lcl' `ucl')  df(`e(df_r)') level(`clv')	
			}
			else if "`betark'" != "" {
				quietly predictnl `prefix'_m_`dvar'_pred = predict(xb) if e(sample), ci(`lcl' `ucl') level(`clv')
				quietly replace `prefix'_m_`dvar'_pred = invlogit(`prefix'_m_`dvar'_pred) if e(sample)
				quietly replace `lcl' = invlogit(`lcl') if e(sample)
				quietly replace `ucl' = invlogit(`ucl') if e(sample)
			}
			else {
				quietly predictnl `prefix'_m_`dvar'_pred = predict() if e(sample), ci(`lcl' `ucl') level(`clv') 
			}
			local itsavars `dvar' `rhs' `prefix'_m_`dvar'_pred
			char def _dta[`prefix'_itsavars] "`itsavars'"			
		}

		/*********************************************************
		*  LINCOM: TREATMENT VS CONTROL1 AND CONTROL2            *
		**********************************************************/		
		if "`posttrend'" != "" {
			local bt_exp "_b[`prefix'_t] + _b[`prefix'_z1_t]"
			local bc1_exp "_b[`prefix'_t]"
			local bc2_exp "_b[`prefix'_t] + _b[`prefix'_z2_t]"
			local bd_tc1 "_b[`prefix'_z1_t]"
			local bd_tc2 "_b[`prefix'_z1_t] - _b[`prefix'_z2_t]"
			local bd_c2c1 "_b[`prefix'_z2_t]"

			foreach t in `trperiod' {
				local tper = strofreal(`t',"`tsfr'")
				local tperl = strofreal(`t',"`tsf'")
				di _newline(1)
				di in smcl in green _col(20) "Three-Group Comparison of Linear Postintervention Trends: `tperl'"
				di _newline

				local bt_exp "`bt_exp' + _b[`prefix'_x_t`tper'] + _b[`prefix'_z1_x_t`tper']"
				local bc1_exp "`bc1_exp' + _b[`prefix'_x_t`tper']"
				local bc2_exp "`bc2_exp' + _b[`prefix'_x_t`tper'] + _b[`prefix'_z2_x_t`tper']"
				local bd_tc1 "`bd_tc1' + _b[`prefix'_z1_x_t`tper']"
				local bd_tc2 "`bd_tc2' + _b[`prefix'_z1_x_t`tper'] - _b[`prefix'_z2_x_t`tper']"
				local bd_c2c1 "`bd_c2c1' + _b[`prefix'_z2_x_t`tper']"

				di "Treated     : `bt_exp'"
				di "Control 1   : `bc1_exp'"
				di "Control 2   : `bc2_exp'"
				di "Treat-Con1  : `bd_tc1'"
				di "Treat-Con2  : `bd_tc2'"
				di "Con2-Con1   : `bd_c2c1'"

				qui lincom `"`bt_exp'"', level(`clv')
				local t_est = r(estimate)
				local t_se = r(se)
				local t_t = r(`z_t')
				local t_p = r(p)
				local t_lb = r(lb)
				local t_ub = r(ub)

				qui lincom `"`bc1_exp'"', level(`clv')
				local c1_est = r(estimate)
				local c1_se = r(se)
				local c1_t = r(`z_t')
				local c1_p = r(p)
				local c1_lb = r(lb)
				local c1_ub = r(ub)

				qui lincom `"`bc2_exp'"', level(`clv')
				local c2_est = r(estimate)
				local c2_se = r(se)
				local c2_t = r(`z_t')
				local c2_p = r(p)
				local c2_lb = r(lb)
				local c2_ub = r(ub)

				qui lincom `"`bd_tc1'"', level(`clv')
				local d_tc1_est = r(estimate)
				local d_tc1_se = r(se)
				local d_tc1_t = r(`z_t')
				local d_tc1_p = r(p)
				local d_tc1_lb = r(lb)
				local d_tc1_ub = r(ub)

				qui lincom `"`bd_tc2'"', level(`clv')
				local d_tc2_est = r(estimate)
				local d_tc2_se = r(se)
				local d_tc2_t = r(`z_t')
				local d_tc2_p = r(p)
				local d_tc2_lb = r(lb)
				local d_tc2_ub = r(ub)

				qui lincom `"`bd_c2c1'"', level(`clv')
				local d_c2c1_est = r(estimate)
				local d_c2c1_se = r(se)
				local d_c2c1_t = r(`z_t')
				local d_c2c1_p = r(p)
				local d_c2c1_lb = r(lb)
				local d_c2c1_ub = r(ub)

				#delim ;
				di in smcl in gr "{hline 13}{c TT}{hline 64}"
				_newline "Linear Trend {c |}"
				_col(21) "Coef. "
				_col(29) "Std. Err."
				_col(44) "`z_t'"
				_col(49) "`z_t_p'"
				_col(`=61-`cil'') `"[`clv'% Conf. Interval]"'
				_newline
				in gr in smcl "{hline 13}{c +}{hline 64}"
				_newline
				_col(1) "  Treated"
				_col(14) "{c |}" in ye
				_col(17) %9.7g `t_est'
				_col(28) %9.7g `t_se'
				_col(38) %8.2f `t_t'
				_col(46) %8.3f `t_p'
				_col(58) %9.7g `t_lb'
				_col(70) %9.7g `t_ub'
				_newline
				in gr in smcl
				_col(1) "  Control 1"
				_col(14) "{c |}" in ye
				_col(17) %9.7g `c1_est'
				_col(28) %9.7g `c1_se'
				_col(38) %8.2f `c1_t'
				_col(46) %8.3f `c1_p'
				_col(58) %9.7g `c1_lb'
				_col(70) %9.7g `c1_ub'
				_newline
				in gr in smcl
				_col(1) "  Control 2"
				_col(14) "{c |}" in ye
				_col(17) %9.7g `c2_est'
				_col(28) %9.7g `c2_se'
				_col(38) %8.2f `c2_t'
				_col(46) %8.3f `c2_p'
				_col(58) %9.7g `c2_lb'
				_col(70) %9.7g `c2_ub'
				_newline
				in gr in smcl "{hline 13}{c +}{hline 64}"
				_newline
				_col(1) "  Treat-Con1"
				_col(14) "{c |}" in ye
				_col(17) %9.7g `d_tc1_est'
				_col(28) %9.7g `d_tc1_se'
				_col(38) %8.2f `d_tc1_t'
				_col(46) %8.3f `d_tc1_p'
				_col(58) %9.7g `d_tc1_lb'
				_col(70) %9.7g `d_tc1_ub'
				_newline
				in gr in smcl
				_col(1) "  Treat-Con2"
				_col(14) "{c |}" in ye
				_col(17) %9.7g `d_tc2_est'
				_col(28) %9.7g `d_tc2_se'
				_col(38) %8.2f `d_tc2_t'
				_col(46) %8.3f `d_tc2_p'
				_col(58) %9.7g `d_tc2_lb'
				_col(70) %9.7g `d_tc2_ub'
				_newline
				in gr in smcl
				_col(1) "  Con2-Con1"
				_col(14) "{c |}" in ye
				_col(17) %9.7g `d_c2c1_est'
				_col(28) %9.7g `d_c2c1_se'
				_col(38) %8.2f `d_c2c1_t'
				_col(46) %8.3f `d_c2c1_p'
				_col(58) %9.7g `d_c2c1_lb'
				_col(70) %9.7g `d_c2c1_ub'
				_newline
				in gr in smcl "{hline 13}{c BT}{hline 64}"
				;
				#delim cr
			} // end foreach t
		} // end post-trend
		
		/* END IF POSTTREND & LINCOM BLOCK */
		
		/************************************************
		 *             PLOT SECTION FOR TYPE 4          *
		 ************************************************/

		if `"`figure'`figure2'"' != "" {
			local ydesc
			if strpos("`dvar1'", ".") == 0 local ydesc : var label `dvar'
			if `"`ydesc'"' == "" local ydesc "`dvar1'"
			local tdesc : var label `tvar'
			if `"`tdesc'"' == "" local tdesc "`tvar'"
			local treatdesc: label (`pvar')  `treatid'
			if "`treatdesc'" == "" local treatdesc "Treated"
			if "`praisk'" !="" {
				local note "Prais-Winsten AR(`lag') regression"
			}
			else if "`betark'" != "" {
				local note "Beta AR(`lag') regression, link(`e(linkt)')"
			}
			else {
				local note "GLM model: family(`e(varfunct)'), link(`e(linkt)') with Newey-West standard errors - lag(`lag')"
			}
			if `seas_on' & `seas_k' > 0 local note "`note', seasonally adjusted"

			preserve

			quietly {
				// create indicator variables for each group
				gen byte `prefix'_z_treat = `pvar' == `treatid' if `touse' `if2'
				gen byte `prefix'_z_cont1 = inlist(`pvar' `contid') if `touse' `if2'
				gen byte `prefix'_z_cont2 = inlist(`pvar' `contid2') if `touse' `if2'
            
				// create a combined variable for collapse
				gen byte `prefix'_z_group = 1 if `prefix'_z_treat == 1
				replace `prefix'_z_group = 2 if `prefix'_z_cont1 == 1
				replace `prefix'_z_group = 3 if `prefix'_z_cont2 == 1
            
				// collapse the 3 groups
				collapse (mean) `dvar' `prefix'_m_`dvar'_pred `lcl' `ucl' ///
					if `touse' `if2' [`weight' `exp'], by(`tvar' `prefix'_z_group)
            
				// group indicators
				local istreat `prefix'_z_group==1
				local iscontrol1 `prefix'_z_group==2
				local iscontrol2 `prefix'_z_group==3
            
				// generate predictions and CIs for each group
				tempvar ypred_t ypred_c1 ypred_c2
				gen `ypred_t' = `prefix'_m_`dvar'_pred if `istreat'
				gen `ypred_c1' = `prefix'_m_`dvar'_pred if `iscontrol1'
				gen `ypred_c2' = `prefix'_m_`dvar'_pred if `iscontrol2'
            
				if "`ci'" != "" {
					tempvar lcl_t ucl_t lcl_c1 ucl_c1 lcl_c2 ucl_c2
					gen `lcl_t' = `lcl' if `istreat'
					gen `ucl_t' = `ucl' if `istreat'	
					gen `lcl_c1' = `lcl' if `iscontrol1'					
					gen `ucl_c1' = `ucl' if `iscontrol1'
					gen `lcl_c2' = `lcl' if `iscontrol2'					
					gen `ucl_c2' = `ucl' if `iscontrol2'
				}
            
				// generate segmented predictions for each group
				local tct: word count `trperiod'
				local tmax: word `tct' of `trperiod'
            
				// treatment group predictions
				local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar tp_t`k' plt_t`k'
					if `k'== 1 {
						gen `tp_t`k'' = `ypred_t' if `tvar'<=`t' & `istreat'
						replace `tp_t`k''=. if `tvar'==`t' & `istreat'
						ipolate `tp_t`k'' `tvar' if `tvar' <=`t' & `istreat', gen(`plt_t`k'') epolate
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `tp_t`k'' = `ypred_t' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat'
						replace `tp_t`k'' = . if `tvar'==`t' & `istreat'
						ipolate `tp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat', gen(`plt_t`k'') epolate
					}
					if `k' ==`tct' {
						tempvar pltx_t
						gen `pltx_t' = `ypred_t' if `tvar'>=`tmax' &  `istreat'
					}
				}
            
				// control 1 group predictions
				local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar tp_c1`k' plt_c1`k'
					if `k'== 1 {
						gen `tp_c1`k'' = `ypred_c1' if `tvar'<=`t' & `iscontrol1'
						replace `tp_c1`k''=. if `tvar'==`t' & `iscontrol1'
						ipolate `tp_c1`k'' `tvar' if `tvar' <=`t' & `iscontrol1', gen(`plt_c1`k'') epolate
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `tp_c1`k'' = `ypred_c1' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol1'
						replace `tp_c1`k'' = . if `tvar'==`t' & `iscontrol1'
						ipolate `tp_c1`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol1', gen(`plt_c1`k'') epolate
					}
					if `k' ==`tct' {
						tempvar pltx_c1
						gen `pltx_c1' = `ypred_c1' if `tvar'>=`tmax' &  `iscontrol1'
					}
				}
            
				// control 2 group predictions
				local k = 0
				foreach t in `trperiod' {
					local k = `k' + 1
					tempvar tp_c2`k' plt_c2`k'
					if `k'== 1 {
						gen `tp_c2`k'' = `ypred_c2' if `tvar'<=`t' & `iscontrol2'
						replace `tp_c2`k''=. if `tvar'==`t' & `iscontrol2'
						ipolate `tp_c2`k'' `tvar' if `tvar' <=`t' & `iscontrol2', gen(`plt_c2`k'') epolate
					}
					if `k'> 1 & `k'<=`tct' {
						local klast = `k'-1
						local tlast: word `klast' of `trperiod'
						gen `tp_c2`k'' = `ypred_c2' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol2'
						replace `tp_c2`k'' = . if `tvar'==`t' & `iscontrol2'
						ipolate `tp_c2`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol2', gen(`plt_c2`k'') epolate
					}
					if `k' ==`tct' {
						tempvar pltx_c2
						gen `pltx_c2' = `ypred_c2' if `tvar'>=`tmax' &  `iscontrol2'
					}
				}
            
				// collect plot variables
				forvalues k = 1/`tct' {
					local plotvars_t `plotvars_t' `plt_t`k''
					local plotvars_c1 `plotvars_c1' `plt_c1`k''
					local plotvars_c2 `plotvars_c2' `plt_c2`k''
                
					local cpart `cpart' l
					local mspart `mspart' none
					local lblack `lblack' black
					local mblack `mblack' black
				}
            
				local cpart c(. l `cpart')
					local lc lcolor(black `lblack' black)
				local mc mcolor(black `mblack' black)
				local tmspart  ms(O none `mspart')
				local plotvars_t `plotvars_t' `pltx_t'
				local plotvars_c1 `plotvars_c1' `pltx_c1'
				local plotvars_c2 `plotvars_c2' `pltx_c2'
            
				// control line patterns
				forvalues k = 1/`tct' {
					local clp1 `clp1' dash			// Control 1: dash pattern
					local clp2 `clp2' shortdash_dot	// Control 2: shortdash_dot pattern
				}
            
				local cmspart1  ms(Oh `mspart' none)  // Control 1: Oh markers
				local cmspart2  ms(Sh `mspart' none)  // Control 2: Sh markers
				local clp1 lpattern(blank `clp1' dash)
				local clp2 lpattern(blank `clp2' shortdash_dot)
            
				// CIs
				if "`ci'" != "" {
					// treatment CIs
					local k = 0
					foreach t in `trperiod' {
						local k = `k' + 1
						tempvar lp_t`k' llt_t`k' up_t`k' ult_t`k'
						if `k'== 1 {
							gen `lp_t`k'' = `lcl_t' if `tvar'<=`t' & `istreat'
							replace `lp_t`k''=. if `tvar'==`t' & `istreat'
							ipolate `lp_t`k'' `tvar' if `tvar' <=`t' & `istreat', gen(`llt_t`k'') epolate
							gen `up_t`k'' = `ucl_t' if `tvar'<=`t' & `istreat'
							replace `up_t`k''=. if `tvar'==`t' & `istreat'
							ipolate `up_t`k'' `tvar' if `tvar' <=`t' & `istreat', gen(`ult_t`k'') epolate						
						}
						if `k'> 1 & `k'<=`tct' {
							local klast = `k'-1
							local tlast: word `klast' of `trperiod'
							gen `lp_t`k'' = `lcl_t' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat'
							replace `lp_t`k'' = . if `tvar'==`t'
							ipolate `lp_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat', gen(`llt_t`k'') epolate
							gen `up_t`k'' = `ucl_t' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat'
							replace `up_t`k'' = . if `tvar'==`t' & `istreat'
							ipolate `up_t`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `istreat', gen(`ult_t`k'') epolate						
						}
						if `k' ==`tct' {
							tempvar lltx_t ultx_t
							gen `lltx_t' = `lcl_t' if `tvar'>=`tmax' & `istreat'
							gen `ultx_t' = `ucl_t' if `tvar'>=`tmax' & `istreat'	
						}
					}
                
					// control 1 CIs
					local k = 0
					foreach t in `trperiod' {
						local k = `k' + 1
						tempvar lp_c1`k' llt_c1`k' up_c1`k' ult_c1`k'
						if `k'== 1 {
							gen `lp_c1`k'' = `lcl_c1' if `tvar'<=`t' & `iscontrol1'
							replace `lp_c1`k''=. if `tvar'==`t' & `iscontrol1'
							ipolate `lp_c1`k'' `tvar' if `tvar' <=`t' & `iscontrol1', gen(`llt_c1`k'') epolate
							gen `up_c1`k'' = `ucl_c1' if `tvar'<=`t' & `iscontrol1'
							replace `up_c1`k''=. if `tvar'==`t' & `iscontrol1'
							ipolate `up_c1`k'' `tvar' if `tvar' <=`t' & `iscontrol1', gen(`ult_c1`k'') epolate						
						}
						if `k'> 1 & `k'<=`tct' {
							local klast = `k'-1
							local tlast: word `klast' of `trperiod'
							gen `lp_c1`k'' = `lcl_c1' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol1'
							replace `lp_c1`k'' = . if `tvar'==`t'
							ipolate `lp_c1`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol1', gen(`llt_c1`k'') epolate
							gen `up_c1`k'' = `ucl_c1' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol1'
							replace `up_c1`k'' = . if `tvar'==`t' & `iscontrol1'
							ipolate `up_c1`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol1', gen(`ult_c1`k'') epolate						
						}
						if `k' ==`tct' {
							tempvar lltx_c1 ultx_c1
							gen `lltx_c1' = `lcl_c1' if `tvar'>=`tmax' & `iscontrol1'
							gen `ultx_c1' = `ucl_c1' if `tvar'>=`tmax' & `iscontrol1' 
						}
					}
                
					// control 2 CIs
					local k = 0
					foreach t in `trperiod' {
						local k = `k' + 1
						tempvar lp_c2`k' llt_c2`k' up_c2`k' ult_c2`k'
						if `k'== 1 {
							gen `lp_c2`k'' = `lcl_c2' if `tvar'<=`t' & `iscontrol2'
							replace `lp_c2`k''=. if `tvar'==`t' & `iscontrol2'
							ipolate `lp_c2`k'' `tvar' if `tvar' <=`t' & `iscontrol2', gen(`llt_c2`k'') epolate
							gen `up_c2`k'' = `ucl_c2' if `tvar'<=`t' & `iscontrol2'
							replace `up_c2`k''=. if `tvar'==`t' & `iscontrol2'
							ipolate `up_c2`k'' `tvar' if `tvar' <=`t' & `iscontrol2', gen(`ult_c2`k'') epolate						
						}
						if `k'> 1 & `k'<=`tct' {
							local klast = `k'-1
							local tlast: word `klast' of `trperiod'
							gen `lp_c2`k'' = `lcl_c2' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol2'
							replace `lp_c2`k'' = . if `tvar'==`t'
							ipolate `lp_c2`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol2', gen(`llt_c2`k'') epolate
							gen `up_c2`k'' = `ucl_c2' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol2'
							replace `up_c2`k'' = . if `tvar'==`t' & `iscontrol2'
							ipolate `up_c2`k'' `tvar' if `tvar'>=`tlast' & `tvar'<=`t' & `iscontrol2', gen(`ult_c2`k'') epolate						
						}
						if `k' ==`tct' {
							tempvar lltx_c2 ultx_c2
							gen `lltx_c2' = `lcl_c2' if `tvar'>=`tmax' & `iscontrol2'
							gen `ultx_c2' = `ucl_c2' if `tvar'>=`tmax' & `iscontrol2' 
						}
					}
                
					// set up CI plot variables
					forvalues k = 1/`tct' {
						local plotvars_t_L `plotvars_t_L' `llt_t`k''
						local plotvars_t_U `plotvars_t_U' `ult_t`k''
						local plotvars_c1_L `plotvars_c1_L' `llt_c1`k''
						local plotvars_c1_U `plotvars_c1_U' `ult_c1`k''
						local plotvars_c2_L `plotvars_c2_L' `llt_c2`k''
						local plotvars_c2_U `plotvars_c2_U' `ult_c2`k''
                    
						local lblue `lblue' blue
						local lgreen `lgreen' green
						local lbrown `lbrown' brown
						local lp `lp' solid
					}
                
					local lc2 lcolor(blue `lblue' blue)
					local lc3 lcolor(green `lgreen' green)
					local lc4 lcolor(brown `lbrown' brown)
					local lp lp(solid `lp' solid)                      
                
					local plotvars_t_L `plotvars_t_L' `lltx_t'
					local plotvars_t_U `plotvars_t_U' `ultx_t'
					local plotvars_c1_L `plotvars_c1_L' `lltx_c1'
					local plotvars_c1_U `plotvars_c1_U' `ultx_c1'
					local plotvars_c2_L `plotvars_c2_L' `lltx_c2'
					local plotvars_c2_U `plotvars_c2_U' `ultx_c2'
                
					local lclt (line `plotvars_t_L' `tvar', `lc2' `lp') 
					local uclt (line `plotvars_t_U' `tvar', `lc2' `lp')
					local lclc1 (line `plotvars_c1_L' `tvar', `lc3' `lp') 
					local uclc1 (line `plotvars_c1_U' `tvar', `lc3' `lp')
					local lclc2 (line `plotvars_c2_L' `tvar', `lc4' `lp') 
					local uclc2 (line `plotvars_c2_U' `tvar', `lc4' `lp')
				} // end CIs
            
				// generate "actual" variables
				tempvar dvar_t dvar_c1 dvar_c2
				gen `dvar_t' = `dvar' if `istreat'
				gen `dvar_c1' = `dvar' if `iscontrol1'
				gen `dvar_c2' = `dvar' if `iscontrol2'
            
				foreach t in `trperiod' {
					local tper = strofreal(`t',"`tsf'")
					local tperlist `tperlist' `tper'
				}
            
				// shading
				if "`shade'" != "" {
					if "`ci'" != "" { 
						sum `dvar_t', meanonly
						local mindvar_t = r(min)
						local maxdvar_t = r(max)
						sum `ypred_t', meanonly
						local minypred_t = r(min)			
						local maxypred_t = r(max)
						sum `dvar_c1', meanonly
						local mindvar_c1 = r(min)
						local maxdvar_c1 = r(max)
						sum `ypred_c1', meanonly
						local minypred_c1 = r(min)			
						local maxypred_c1 = r(max)
						sum `dvar_c2', meanonly
						local mindvar_c2 = r(min)
						local maxdvar_c2 = r(max)
						sum `ypred_c2', meanonly
						local minypred_c2 = r(min)			
						local maxypred_c2 = r(max)
						sum `ucl_t', meanonly
						local maxucl_t = r(max)
						sum `ucl_c1', meanonly
						local maxucl_c1 = r(max)
						sum `ucl_c2', meanonly
						local maxucl_c2 = r(max)
						sum `lcl_t', meanonly
						local minlcl_t = r(min)
						sum `lcl_c1', meanonly
						local minlcl_c1 = r(min)
						sum `lcl_c2', meanonly
						local minlcl_c2 = r(min)					
						local down = min(`mindvar_t', `minypred_t',`minlcl_t',`mindvar_c1', `minypred_c1',`minlcl_c1',`mindvar_c2', `minypred_c2',`minlcl_c2')			
						local up = max(`maxdvar_t', `maxypred_t', `maxucl_t', `maxdvar_c1', `maxypred_c1', `maxucl_c1', `maxdvar_c2', `maxypred_c2', `maxucl_c2')				
					}
					else if "`ci'" == "" {
						sum `dvar_t', meanonly
						local mindvar_t = r(min)
						local maxdvar_t = r(max)
						sum `ypred_t', meanonly
						local minypred_t = r(min)			
						local maxypred_t = r(max)
						sum `dvar_c1', meanonly
						local mindvar_c1 = r(min)
						local maxdvar_c1 = r(max)
						sum `ypred_c1', meanonly
						local minypred_c1 = r(min)			
						local maxypred_c1 = r(max)
						sum `dvar_c2', meanonly
						local mindvar_c2 = r(min)
						local maxdvar_c2 = r(max)
						sum `ypred_c2', meanonly
						local minypred_c2 = r(min)			
						local maxypred_c2 = r(max)
						local down = min(`mindvar_t', `minypred_t',`mindvar_c1', `minypred_c1',`mindvar_c2', `minypred_c2')			
						local up = max(`maxdvar_t', `maxypred_t',`maxdvar_c1', `maxypred_c1',`maxdvar_c2', `maxypred_c2')
					}
                
					if "`smin'" != "" {
						local down = `smin'
					}
					if "`smax'" != "" {
						local up = `smax'
					}				
                
					_natscale `down' `up' `nat'
					local ylab ylabel(`r(min)'(`r(delta)')`r(max)') 
					tempvar upy
					gen `upy' = `r(max)' 
					local shhh (area `upy' `tvar' if inrange(`tvar', `shade1',`shade2'), base(`r(min)')  bcolor(gs14) plotregion(margin(b=0 t=0)))				
				} // end shading	
    
				// graph title and subtitle
				#delim ;
				local titlesec
				ytitle("`ydesc'")
				xtitle("`tdesc'")
				title("Three-Group Comparison: `treatdesc', Control 1, and Control 2")
				subtitle("Intervention starts: `tperlist'")
				;
				#delim cr
    
				// lowess
				if "`lowess'" != "" {
					if "`lowess2'" != "" {
						local lowt (lowess `dvar_t' `tvar', lcolor(red) lpattern(solid) bw(`lowess2'))
						local lowc1 (lowess `dvar_c1' `tvar', lcolor(orange) lpattern(solid) bw(`lowess2'))
						local lowc2 (lowess `dvar_c2' `tvar', lcolor(purple) lpattern(solid) bw(`lowess2'))
					}
					else {
						local lowt (lowess `dvar_t' `tvar', lcolor(red) lpattern(solid))
						local lowc1 (lowess `dvar_c1' `tvar', lcolor(orange) lpattern(solid))
						local lowc2 (lowess `dvar_c2' `tvar', lcolor(purple) lpattern(solid))
					}
				} // end lowess
    
				// get legend for Type 4
				get_leg_multi2 , treatdesc(`treatdesc') tperlist(`tperlist') tct(`tct') clv(`clv') lowess(`lowess') ci(`ci') shade(`shade')
				local mleg = r(mleg)

			}  // end of quietly for figure data prep
        
			**************
			/* graph it */
			**************
			twoway ///
				`shhh' ///				
				(scatter  `dvar_t' `plotvars_t' `tvar', `cpart' `tmspart' `lc' `mc') ///
				(scatter  `dvar_c1' `plotvars_c1' `tvar', `cpart' `cmspart1' `lc' `mc' `clp1') ///
				(scatter  `dvar_c2' `plotvars_c2' `tvar', `cpart' `cmspart2' `lc' `mc' `clp2') ///
				`lowt' ///
				`lowc1' ///
				`lowc2' ///
				`lclt' ///
				`uclt' ///	
				`lclc1' ///
				`uclc1' ///	
				`lclc2' ///
				`uclc2' ///	
				, xline(`trperiod', lpattern(shortdash) lcolor(black)) ///
				`ylab' ///						
					`mleg' ///
				`titlesec' note(`"`note'"') `figure2'
        
			restore

		}  // end figure

	} // end type 4
	
	if "`svars'" != "" {
		local iv : char _dta[`prefix'_itsavars]
		char def _dta[`prefix'_itsavars] "`iv' `svars'"
	}
	if `seas_on' {
		return scalar season_period = `seas_p'
		return scalar season_k = `seas_k'
		return local season_vars "`svars'"
		if `seas_auto' return matrix season_bic = `sbic'
	}
	if `autoc' {
		return local contid "`ac_contid'"
		return local ac_method "`ac_method'"
		return local ac_scale "`ac_scale'"
		return scalar ac_npool = `ac_npool'
		return scalar ac_nuse = `ac_nuse'
		return scalar ac_nsel = `ac_nsel'
		return scalar ac_T0 = `ac_T0'
		return scalar ac_critval = `ac_critval'
		return scalar ac_rmse = `ac_rmse'
		return matrix ac_info = `acinfo'
	}
	if `lag_auto' {
		return scalar lag = `lag'
		return scalar lag_q = `lag_q'
		return scalar lag_maxlag = `lag_maxused'
		return matrix lag_ac = `aclag'
	}
	if `dobal' return matrix balance = `acbal'
	// save estimation table
	return matrix table = table	

end

// program to generate the counterfactual
program define gen_cf, rclass
version 11.0
	syntax, cmdlne(string) [prefix(string)]

	// loop to filter command line list
	foreach var in `cmdlne' {
		// skip _cons
		if "`var'" == "_cons" continue

		// handle interaction terms (e.g., c.var1#c.var2)
		if strpos("`var'", "#") {
			local cmdlne_filtered `cmdlne_filtered' `var'
			continue
		}

		// extract clean (base) variable name (after last . if any)
		local base = "`var'"
		while strpos("`base'", ".") {
			local base = substr("`base'", strpos("`base'", ".") + 1, .)
		}

		// remove user-defined prefix from base (if any)
		local base_noprefix = "`base'"
		if strpos("`base'", "`prefix'") == 1 {
			local base_noprefix = substr("`base'", length("`prefix'") + 1, .)
		}

		// skip _x* and _y
		if "`base_noprefix'" != "_y" & substr("`base_noprefix'", 1, 2) != "_x" {
			local cmdlne_filtered `cmdlne_filtered' `var'
		}
	}

	// build expression
	local first = 1
	foreach var of local cmdlne_filtered {
		// keep interaction terms as-is
		if strpos("`var'", "#") {
			local term "_b[`var'] * `var'"
		}
		else {
			// get clean (base) variable name (after last .)
			local base = "`var'"
			while strpos("`base'", ".") {
                local base = substr("`base'", strpos("`base'", ".") + 1, .)
			}

			// apply user-defined prefix only to _t
			if "`base'" == "_t" {
				local base_with_prefix "`prefix'`base'"
			}
			else {
				local base_with_prefix "`base'"
			}

			// reapply operator(s) stripped earlier
			local final_var "`var'"
			if strpos("`var'", ".") {
				local operator = substr("`var'", 1, strpos("`var'", "."))
				local final_var "`operator'`base_with_prefix'"
			}
			else {
				local final_var "`base_with_prefix'"
			}

			local term "_b[`var'] * `final_var'"
		}

		// ensure that the expression doesn't start with "+"
		if `first' {
			local expr "`term'"
			local first = 0
		}
		else {
			local expr "`expr' + `term'"
		}
	}

	// add constant term at the end
	local expr "`expr' + _b[_cons]"
	
	// save the local
	ret local expr `expr'
end

// program to get legend for single group
program define get_leg_single, rclass
version 11.0
    syntax, [ tperlist(string) tct(string) LOWess(string) clv(string) ci(string) SHade(string) cf(string) ] 

		// [1,1,1,1]
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" != "" & "`cf'" != "" {		
			local x = `tct' - 1	
			local act1 = `tct' + 7 + `x'
			local pred1 = `tct' + 8 + `x'
			local ci1 = 3
			local low1 = 2
			local cf1 = `act1' - 1
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `low1' `ci1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`low1' "Lowess") label(`ci1' "`clv'% CI") label(`cf1' "Counterfactual") position(6))),	
		}
		// [1,1,0,1]
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" == "" & "`cf'" != "" {	
			local x = `tct' - 1	
			local act1 = `tct' + 6 + `x'
			local pred1 = `tct' + 7 + `x'
			local ci1 = 3
			local low1 = 1
			local cf1 = `act1' - 1
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `low1' `ci1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`low1' "Lowess") label(`ci1' "`clv'% CI") label(`cf1' "Counterfactual") position(6))),	
		}
		// [1,0,1,1]
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" != "" & "`cf'" != "" {	
			local act1 = 4
			local pred1 = 5
			local low1 = 2
			local cf1 = 3
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `low1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`low1' "Lowess") label(`cf1' "Counterfactual") position(6))),	
		}
		// [1,0,0,1]
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" == "" & "`cf'" != "" {	
			local act1 = 3
			local pred1 = 4
			local low1 = 1			
			local cf1 = 2
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `low1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`low1' "Lowess") label(`cf1' "Counterfactual") position(6))),	
		}
		// [1,1,1,0]
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" != "" & "`cf'" == "" {
			local x = `tct' - 1	
			local act1 = `tct' + 6 + `x'
			local pred1 = `tct' + 7 + `x'
			local ci1 = 3
			local low1 = 2
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `low1' `ci1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`low1' "Lowess") label(`ci1' "`clv'% CI") position(6))),				
		}
		// [1,1,0,0]
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" == "" & "`cf'" == "" {
			local x = `tct' - 1	
			local act1 = `tct' + 5 + `x'
			local pred1 = `tct' + 6 + `x'
			local ci1 = 2
			local low1 = 1
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `low1' `ci1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`low1' "Lowess") label(`ci1' "`clv'% CI") position(6))),
		}			
		// [1,0,0,0]
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" == "" & "`cf'" == "" {
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1)  region(lcolor(black)) order(2 3 1) label(1 "Lowess") label(2 "Actual") ///
				label(3 "Predicted") position(6))),
		}
		// [1,0,1,0]		
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" != "" & "`cf'" == "" {		
			local shading = 8
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(3 4 2) label(3 "Actual") label(4 "Predicted") ///
				label(2 "Lowess") position(6))),
		}
		// [0,1,0,0]
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" == "" & "`cf'" == "" {		
			local x = `tct' - 1	
			local act1 = `tct' + 4 + `x'
			local pred1 = `tct' + 5 + `x'
			local ci1 = 1
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `ci1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`ci1' "`clv'% CI") position(6))),
		}
		// [0,1,0,1]
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" == "" & "`cf'" != "" {
			local x = `tct' - 1	
			local act1 = `tct' + 5 + `x'
			local pred1 = `tct' + 6 + `x'
			local ci1 = `pred1' - 3
			local cf1 = `pred1' - 2
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `ci1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`ci1' "`clv'% CI") label(`cf1' "Counterfactual") position(6))),
		}			
		// [0,1,1,1]
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" != "" & "`cf'" != "" {
			local x = `tct' - 1	
			local act1 = `tct' + 6 + `x'
			local pred1 = `tct' + 7 + `x'
			local ci1 = `pred1' - 3
			local cf1 = `pred1' - 2
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `ci1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`ci1' "`clv'% CI") label(`cf1' "Counterfactual") position(6))),
		}				
		// [0,0,1,1]
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" != "" & "`cf'" != "" {
			local act1 = 3
			local pred1 = 4
			local cf1 = 2
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`cf1' "Counterfactual") position(6))),
		}	
		// [0,0,0,1]
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" == "" & "`cf'" != "" {
			local act1 = 2
			local pred1 = 3
			local cf1 = 1
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `cf1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`cf1' "Counterfactual") position(6))),
		}				
		// [0,1,1,0]
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" != "" & "`cf'" == "" {				
			local x = `tct' - 1	
			local act1 = `tct' + 5 + `x'
			local pred1 = `tct' + 6 + `x'
			local ci1 = 2
			local leg subtitle("Intervention starts: `tperlist'") legend(rows(1) region(lcolor(black)) order(`act1' `pred1' `ci1') label(`act1' "Actual") ///
				label(`pred1' "Predicted") label(`ci1' "`clv'% CI") position(6))),					
		}	
		// [0,0,1,0]		
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" != "" & "`cf'" == "" {
			local leg subtitle("Intervention starts: `tperlist'")  legend(rows(1) region(lcolor(black)) order(2 4) label(2 "Actual")label(4 "Predicted") ///
				position(6))), 		
		}
		// [0,0,0,0]			
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" == "" & "`cf'" == "" {		
			local leg subtitle("Intervention starts: `tperlist'")  legend(rows(1) region(lcolor(black)) order(1 2) label(1 "Actual")label(2 "Predicted") ///
				position(6))), 
		}
	
		// save the local
		ret local leg `leg'
		
end	

// program to get legend for multiple groups
program define get_leg_multi, rclass
version 11.0
    syntax, [ treatdesc(string) tperlist(string) tct(string) LOWess(string) clv(string) ci(string) SHade(string) ] 

		// [1,1,1]
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" != "" {
			local x = `tct' - 1	
			local ctrl1 = `tct' + 4				
			local ctrl2 = `tct' + 5	
			local low1 = `ctrl2' + `tct' + 1
			local low2 = `ctrl2' + `tct' + 2
			local cl1 = `low1' + 2
			local cl2 = `tct' + `low2' + (7 + `x')
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) ///
				region(lcolor(black)) order(- "`treatdesc': " 2 3 `low1' `cl1' - "Controls average:" `ctrl1' `ctrl2' `low2' `cl2') ///
				label(3 "Predicted") label(2 "Actual") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") symxsize(8) position(6))
		}
		// [1,1,0]
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" == "" {			
			local x = `tct' - 1	
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4	
			local low1 = `ctrl2' + `tct' + 1
			local low2 = `ctrl2' + `tct' + 2
			local cl1 = `low1' + 2
			local cl2 = `tct' + `low2' + (7 + `x')
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) ///
				region(lcolor(black)) order(- "`treatdesc': " 1 2 `low1' `cl1' - "Controls average:" `ctrl1' `ctrl2' `low2' `cl2') ///
				label(1 "Actual") label(2 "Predicted") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") symxsize(8) position(6))
		}
		// [1,0,1]
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" != "" {
			local ctrl1 = `tct' + 4				
			local ctrl2 = `tct' + 5	
			local low1 = `ctrl2' + `tct' + 1
			local low2 = `ctrl2' + `tct' + 2
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) region(lcolor(black))  ///
				order(- "`treatdesc': " 2 3 `low1' - "Controls average:" `ctrl1' `ctrl2' `low2') ///
				label(3 "Predicted") label(2 "Actual") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") symxsize(8) position(6))			
		}
		// [1,0,0]
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" == "" {			
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4	
			local low1 = `ctrl2' + `tct' + 1
			local low2 = `ctrl2' + `tct' + 2
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) region(lcolor(black)) ///
				order(- "`treatdesc': " 1 2 `low1' - "Controls average:" `ctrl1' `ctrl2' `low2') ///
				label(1 "Actual") label(2 "Predicted") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") symxsize(8) position(6))		
		}
		// [0,1,1]
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" != "" {
			local ctrl1 = `tct' + 4				
			local ctrl2 = `tct' + 5	
			local cl1 = `ctrl2' + `tct' + 1
			local cl2 = `tct' + `ctrl1' + `ctrl2' + 3						
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) region(lcolor(black)) ///
				order(- "`treatdesc': " 2 3 `cl1' - "Controls average:" `ctrl1' `ctrl2' `cl2') ///
				label(3 "Predicted") label(2 "Actual") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///					
				label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") symxsize(8) position(6))							
		}
		// [0,1,0]
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" == "" {
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4	
			local cl1 = `ctrl2' + `tct' + 1
			local cl2 = `tct' + `ctrl1' + `ctrl2' + 4						
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) region(lcolor(black))  ///
				order(- "`treatdesc': " 1 2 `cl1' - "Controls average:" `ctrl1' `ctrl2' `cl2') ///
				label(1 "Actual") label(2 "Predicted") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///					
				label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") symxsize(8) position(6))
		}	
		// [0,0,1]
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" != "" {
			local ctrl1 = `tct' + 4				
			local ctrl2 = `tct' + 5	
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) region(lcolor(black))  ///
				order(- "`treatdesc': " 2 3 - "Controls average:" `ctrl1' `ctrl2') ///
				label(3 "Predicted") label(2 "Actual") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") symxsize(8) position(6))			
		}	
		// [0,0,0]
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" == "" {	
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4	
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(2) region(lcolor(black)) ///
				order(- "`treatdesc': " 1 2 - "Controls average:" `ctrl1' `ctrl2') ///
				label(1 "Actual") label(2 "Predicted") label(`ctrl1' "Actual") label(`ctrl2' "Predicted") symxsize(8) position(6))			
		}	
		// save the local
		ret local mleg `mleg'			
end

// program to get legend for triple difference (DDD-ITSA)
program define get_leg_multi2, rclass
version 11.0
    syntax, [ treatdesc(string) tperlist(string) tct(string) LOWess(string) clv(string) ci(string) SHade(string) ] 

		// [1,1,1]
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" != "" {
			local x = `tct' - 1	
			local ctrl1 = `tct' + 4				
			local ctrl2 = `tct' + 5	
			local ctrl3 = `ctrl2' + `tct' + 1
			local ctrl4 = `ctrl3' + 1	
			local low1 = `ctrl4' + `tct' + 1
			local low2 = `ctrl4' + `tct' + 2
			local low3 = `ctrl4' + `tct' + 3
			local cl1 = `low1' + 3
			local cl2 = `tct' + `low2' + (8 + `x')
			local cl3 = `cl2' + (2 * `tct' - 1)
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) ///
				region(lcolor(black)) ///
				order(- "`treatdesc':" 2 3 `low1' `cl1' ///
				      - "Control 1:" `ctrl1' `ctrl2' `low2' `cl2' ///
				      - "Control 2:" `ctrl3' `ctrl4' `low3' `cl3') ///
				label(3 "Predicted") label(2 "Actual") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") label(`low3' "Lowess") ///
				label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") label(`cl3' "`clv'% CI") ///
				symxsize(8) position(6))
		}

		// [1,1,0]		
		if "`lowess'" != "" & "`ci'" != "" & "`shade'" == "" {			
			local x = `tct' - 1	
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4	
			local ctrl3 = `ctrl2' + `tct' + 1
			local ctrl4 = `ctrl3' + 1		
			local low1 = `ctrl4' + `tct' + 1
			local low2 = `ctrl4' + `tct' + 2
			local low3 = `ctrl4' + `tct' + 3
			local cl1 = `low1' + 3
			local cl2 = `tct' + `low2' + (8 + `x')
			local cl3 = `cl2' + (2 * `tct' - 1)
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) ///
				region(lcolor(black)) ///
				order(- "`treatdesc':" 1 2 `low1' `cl1' ///
				      - "Control 1:" `ctrl1' `ctrl2' `low2' `cl2' ///
				      - "Control 2:" `ctrl3' `ctrl4' `low3' `cl3') ///
				label(1 "Actual") label(2 "Predicted") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") label(`low3' "Lowess") ///
				label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") label(`cl3' "`clv'% CI") ///
				symxsize(8) position(6))
		}

		// [1,0,1]		
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" != "" {
			local ctrl1 = `tct' + 4				
			local ctrl2 = `tct' + 5	
			local ctrl3 = `ctrl2' + `tct' + 1
			local ctrl4 = `ctrl3' + 1
			local low1 = `ctrl3' + `tct' + 2
			local low2 = `ctrl3' + `tct' + 3
			local low3 = `ctrl3' + `tct' + 4
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) region(lcolor(black))  ///
				order(- "`treatdesc':" 2 3 `low1' ///
				      - "Control 1:" `ctrl1' `ctrl2' `low2' ///
				      - "Control 2:" `ctrl3' `ctrl4' `low3') ///
				label(3 "Predicted") label(2 "Actual") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") label(`low3' "Lowess") ///
				symxsize(8) position(6))			
		}

		// [1,0,0]		
		if "`lowess'" != "" & "`ci'" == "" & "`shade'" == "" {			
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4			
			local ctrl3 = `ctrl2' + `tct' + 1
			local ctrl4 = `ctrl3' + 1		
			local low1 = `ctrl3' + `tct' + 2
			local low2 = `ctrl3' + `tct' + 3
			local low3 = `ctrl3' + `tct' + 4
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) region(lcolor(black)) ///
				order(- "`treatdesc':" 1 2 `low1' ///
				      - "Control 1:" `ctrl1' `ctrl2' `low2' ///
				      - "Control 2:" `ctrl3' `ctrl4' `low3') ///
				label(1 "Actual") label(2 "Predicted") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///					
				label(`low1' "Lowess") label(`low2' "Lowess") label(`low3' "Lowess") ///
				symxsize(8) position(6))		
		}

		// [0,1,1]		
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" != "" {
			local ctrl1 = `tct' + 4
			local ctrl2 = `tct' + 5	
			local ctrl3 = `ctrl2' + `tct' + 1		
			local ctrl4 = `ctrl3' + 1
			local cl1 = `ctrl4' + `tct' + 1
			local cl2 = `cl1' + (2 * `tct' + 2)
			local cl3 = `cl2' + (2 * `tct' + 2)
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) region(lcolor(black)) ///
				order(- "`treatdesc':" 2 3 `cl1' ///
				      - "Control 1:" `ctrl1' `ctrl2' `cl2' ///
				      - "Control 2:" `ctrl3' `ctrl4' `cl3') ///
				label(3 "Predicted") label(2 "Actual") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///					
				label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") label(`cl3' "`clv'% CI") ///
				symxsize(8) position(6))							
		}

		// [0,1,0]		
		if "`lowess'" == "" & "`ci'" != "" & "`shade'" == "" {
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4	
			local ctrl3 = `tct' + `ctrl2' + 1
			local ctrl4 = `ctrl3' + 1 
			local cl1 = `ctrl4' + `tct' + 1
			local cl2 = `tct' + `ctrl2' + `ctrl3' + 4						
			local cl3 = `cl2' + 3 * (`tct' - 1) + 1
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) region(lcolor(black))  ///
				order(- "`treatdesc':" 1 2 `cl1' ///
				      - "Control 1:" `ctrl1' `ctrl2' `cl2' ///
				      - "Control 2:" `ctrl3' `ctrl4' `cl3') ///
				label(1 "Actual") label(2 "Predicted") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///					
				label(`cl1' "`clv'% CI") label(`cl2' "`clv'% CI") label(`cl3' "`clv'% CI") ///
				symxsize(8) position(6))
		}
		
		// [0,0,1]		
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" != "" {
			local ctrl1 = `tct' + 4				
			local ctrl2 = `tct' + 5	
			local ctrl3 = `tct' + `ctrl2' + 1
			local ctrl4 = `ctrl3' + 1 
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) region(lcolor(black))  ///
				order(- "`treatdesc':" 2 3 ///
				      - "Control 1:" `ctrl1' `ctrl2' ///
				      - "Control 2:" `ctrl3' `ctrl4') ///
				label(3 "Predicted") label(2 "Actual") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///
				symxsize(8) position(6))			
		}	
		
		// [0,0,0]		
		if "`lowess'" == "" & "`ci'" == "" & "`shade'" == "" {	
			local ctrl1 = `tct' + 3				
			local ctrl2 = `tct' + 4	
			local ctrl3 = `tct' + `ctrl2' + 1
			local ctrl4 = `ctrl3' + 1 
			local mleg subtitle("Intervention starts: `tperlist'") legend(rows(3) region(lcolor(black)) ///
				order(- "`treatdesc':" 1 2 ///
				      - "Control 1:" `ctrl1' `ctrl2' ///
				      - "Control 2:" `ctrl3' `ctrl4') ///
				label(1 "Actual") label(2 "Predicted") ///
				label(`ctrl1' "Actual") label(`ctrl2' "Predicted") ///
				label(`ctrl3' "Actual") label(`ctrl4' "Predicted") ///
				symxsize(8) position(6))			
		}	

		// save the local		
		ret local mleg `mleg'			
end

program define _itsa_fvterm, rclass
version 11.0
	syntax anything(name=term) [if]
	marksample touse, novarlist
	fvexpand `term' if `touse'
	local els `r(varlist)'
	local vars
	local levs
	foreach e of local els {
		if substr("`e'", 1, 2) == "c." {
			local vars `vars' `=substr("`e'", 3, .)'
			local levs `levs' .
		}
		else {
			gettoken lv rest : e, parse(".")
			gettoken dot vn : rest, parse(".")
			local lv = regexr("`lv'", "[a-z]+", "")
			if "`lv'" != "" & "`vn'" != "" {
				local vars `vars' `vn'
				local levs `levs' `lv'
			}
		}
	}
	return local vars `vars'
	return local levs `levs'
end

program define _itsa_autocontrol, rclass
version 11.0
	syntax varname(numeric) [if], PVar(varname) TVar(varname) TREATid(integer) TRStart(real) [ POOL(numlist int) MINcont(integer 0) MAXcont(integer 0) LINK(integer 1) POWER(real 1) COVars(varlist numeric) GRoups(string) ]

	marksample touse, novarlist
	preserve
	quietly {
		keep if `touse' & `tvar' < `trstart'
		tempvar inp intt nt
		if "`pool'" == "" gen byte `inp' = 1
		else {
			gen byte `inp' = `pvar' == `treatid'
			foreach p of local pool {
				replace `inp' = 1 if `pvar' == `p'
			}
		}
		keep if `inp'
		levelsof `pvar' if `pvar' != `treatid', local(cands)
		local npool : word count `cands'
		if `npool' == 0 {
			noi di as err "no candidate control units available for contid(auto)"
			exit 498
		}
		bysort `tvar': egen byte `intt' = max(`pvar' == `treatid' & !missing(`varlist'))
		keep if `intt' == 1
		count if `pvar' == `treatid'
		local T0 = r(N)
		if `T0' < 6 {
			noi di as err "contid(auto) requires at least 6 nonmissing preintervention periods for the treated unit"
			exit 498
		}
		bysort `pvar': egen `nt' = count(`varlist')
		keep if `nt' == `T0'
		foreach c of local covars {
			tempvar trc bad
			bysort `tvar': egen byte `trc' = max(`pvar' == `treatid' & !missing(`c'))
			bysort `pvar': egen byte `bad' = max(`trc' == 1 & missing(`c'))
			drop if `bad'
			drop `trc' `bad'
		}
		levelsof `pvar' if `pvar' != `treatid', local(cands2)
		local nuse : word count `cands2'
		if `nuse' == 0 {
			noi di as err "no candidate control units have complete preintervention data for contid(auto)"
			exit 498
		}
		local maxp = `nuse'
		if `maxcont' > 0 local maxp = min(`maxp', `maxcont')
		local minp = max(1, `mincont')
		keep `pvar' `tvar' `varlist' `covars'
		sort `pvar' `tvar'
		tempname info
		mata: _itsa_ac("`varlist'", "`pvar'", "`tvar'", `treatid', `T0', `maxp', `minp', `link', `power', "`info'", "`covars'", "`groups'")
	}

	if "`ac_sel'" == "" {
		if "`ac_fail'" == "2" noi di as err "contid(auto): mincont(`mincont') exceeds the number of controls that can be selected"
		else noi di as err "contid(auto): automatic control selection failed"
		exit 498
	}
	local nsel : word count `ac_sel'
	matrix colnames `info' = controls criterion RMSE

	return local contid "`ac_sel'"
	return local method "`ac_meth'"
	return scalar n_pool = `npool'
	return scalar n_use = `nuse'
	return scalar n_sel = `nsel'
	return scalar T0 = `T0'
	return scalar critval = `ac_crit'
	return scalar rmse = `ac_rmse'
	return matrix info = `info'
end

program define _itsa_balance, rclass
version 11.0
	syntax varlist(numeric ts) [if], PVar(varname) TVar(varname) TREATid(integer) TRStart(real) [ CONTid(numlist int) ]

	marksample touse, novarlist
	local nv : word count `varlist'
	tempname B
	preserve
	quietly {
		local k = 0
		local cvars
		foreach v of local varlist {
			local ++k
			tempvar c`k'
			gen double `c`k'' = `v'
			local cvars `cvars' `c`k''
		}
		keep if `touse' & `tvar' < `trstart'
		tempvar inp
		if "`contid'" == "" gen byte `inp' = 1
		else {
			gen byte `inp' = `pvar' == `treatid'
			foreach p of local contid {
				replace `inp' = 1 if `pvar' == `p'
			}
		}
		keep if `inp'
		keep `pvar' `tvar' `cvars'
		sort `pvar' `tvar'
		mata: _itsa_bal("`cvars'", "`pvar'", "`tvar'", `treatid', "`B'")
	}
	matrix rownames `B' = `varlist'
	matrix colnames `B' = periods treated controls diff std_diff trend std_trend
	return matrix balance = `B'
end

version 11.0
program define _itsa_aclag, rclass
version 11.0
	syntax varlist(min=1 numeric ts fv) [if] [aweight] , MODel(string) [ MAXuser(integer 0) PERiod(integer 0) BETAy(string) GLMopts(string asis) ]

	gettoken y x : varlist
	if "`model'" == "praisk" {
		qui regress `y' `x' `if'
		local mdesc "OLS"
	}
	else if "`model'" == "betark" {
		qui glm `betay' `x' `if', family(binomial) link(logit)
		local mdesc "fractional logit GLM"
	}
	else {
		qui glm2 `y' `x' `if' [`weight' `exp'], force nodisplay `glmopts'
		local mdesc "GLM, family(`e(varfunct)') link(`e(linkt)')"
	}

	tempvar touse uhat wvar tindex
	qui gen byte `touse' = e(sample)
	if "`model'" == "praisk" qui predict double `uhat' if `touse', resid
	else qui predict double `uhat' if `touse', response

	local wtype "`e(wtype)'"
	local wexp "`e(wexp)'"
	if "`wtype'" != "" qui gen double `wvar' `wexp' if `touse'
	else qui gen byte `wvar' = 1 if `touse'
	qui sum `wvar' if `touse' [`wtype'`wexp'], meanonly
	if "`wtype'" == "" local wf = 1
	else local wf = r(N)/r(sum_w)

	local xv : colnames e(b)
	local xv : subinstr local xv "_cons" "", count(local cons)
	if `cons' == 1 {
		tempvar one
		qui gen byte `one' = 1 if `touse'
	}
	fvrevar `xv'
	local xv "`r(varlist)' `one'"

	qui tsset
	local tvar "`r(timevar)'"
	local ivar "`r(panelvar)'"
	local tdelta = 1
	if "`r(tdelta)'" != "" local tdelta = r(tdelta)

	if "`ivar'" != "" {
		tempvar np
		qui egen long `np' = total(`touse'), by(`ivar')
		qui sum `np' if `touse', meanonly
		local Tp = r(max)
	}
	else {
		qui count if `touse'
		local Tp = r(N)
	}

	if `maxuser' > 0 local maxlag = `maxuser'
	else local maxlag = max(1, min(12, floor(`Tp'/4)))
	if `period' > 1 & `maxlag' > `period' - 1 {
		if `maxuser' > 0 di as txt "note: lag(auto, max(`maxuser')) reduced to `=`period'-1' so that the tested lags exclude the seasonal lag (`period')"
		local maxlag = `period' - 1
	}
	if `maxlag' > `Tp' - 2 local maxlag = max(1, `Tp' - 2)

	mata: _itsa_acstat("`xv'", "`uhat'", "`touse'", "`wvar'", `wf', "`tvar'", `tdelta', "`ivar'", `maxlag', `cons')
	tempname res
	matrix `res' = r(acres)
	matrix colnames `res' = lag chi2 p
	local rn
	forvalues j = 1/`maxlag' {
		local rn `rn' lag`j'
	}
	matrix rownames `res' = `rn'

	local q = 0
	local brk = 0
	forvalues j = 1/`maxlag' {
		if !`brk' & `res'[`j',3] < 0.05 local q = `j'
		else local brk = 1
	}
	local sel = `q'
	if "`model'" != "glm" & `sel' < 1 local sel = 1

	di _n as txt "Lag selection: Cumby-Huizinga test for autocorrelation"
	di as txt "  Residuals of the treated unit from `mdesc'"
	di as txt "  H0: q = lag-1 (MA process up to order q)"
	di as txt "  HA: serial correlation present at lag specified"
	di as txt "{hline 7}{c TT}{hline 29}"
	di as txt _col(3) "lag" _col(8) "{c |}" _col(15) "chi2" _col(25) "df" _col(32) "p-val"
	di as txt "{hline 7}{c +}{hline 29}"
	forvalues j = 1/`maxlag' {
		di as res _col(2) %3.0f `j' as txt _col(8) "{c |}" as res _col(13) %7.3f `res'[`j',2] _col(26) "1" _col(31) %5.4f `res'[`j',3]
	}
	di as txt "{hline 7}{c BT}{hline 29}"
	di as txt "  Test requires conditional homoskedasticity; allows predetermined regressors"
	if `q' == 0 di as txt "  No significant autocorrelation at lag 1 (5% level)"
	else di as txt "  Contiguous significant lags (5% level): 1 to `q'"
	if `sel' != `q' di as txt "  Selected lag: `sel' (minimum allowed with `model')"
	else di as txt "  Selected lag: `sel'"

	return scalar lag = `sel'
	return scalar q = `q'
	return scalar maxlag = `maxlag'
	return matrix results = `res'
end


mata:
real scalar _itsa_pos(real matrix u, real scalar v)
{
	real scalar j

	for (j=1; j<=rows(u); j++) {
		if (u[j] == v) return(j)
	}
	return(0)
}

void _itsa_bal(string scalar vars, string scalar pv, string scalar tv, real scalar trid, string scalar bname)
{
	real matrix V, P, Tm, ut, uid, B, W, ok, x, tt, y, cc, g, X, b
	real scalar nv, nt, nu, ti, k, r, ny, sd, span

	V = st_data(., vars)
	P = st_data(., pv)
	Tm = st_data(., tv)
	ut = uniqrows(Tm)
	uid = uniqrows(P)
	nt = rows(ut)
	nu = rows(uid)
	nv = cols(V)
	B = J(nv, 7, .)
	ti = _itsa_pos(uid, trid)
	if (ti == 0 | nu < 2) {
		st_matrix(bname, B)
		return
	}
	for (k=1; k<=nv; k++) {
		W = J(nt, nu, .)
		for (r=1; r<=rows(P); r++) W[_itsa_pos(ut, Tm[r]), _itsa_pos(uid, P[r])] = V[r, k]
		ok = rowmissing(W) :== 0
		ny = sum(ok)
		B[k, 1] = ny
		if (ny >= 3) {
			x = select(W, ok)
			tt = select(ut, ok)
			y = x[., ti]
			cc = (rowsum(x) - y)/(nu - 1)
			g = y - cc
			B[k, 2] = mean(y)
			B[k, 3] = mean(cc)
			X = J(ny, 1, 1), (tt :- mean(tt))
			b = invsym(cross(X, X))*cross(X, g)
			sd = sqrt(variance(vec(x)))
			span = max(tt) - min(tt)
			B[k, 4] = b[1]
			B[k, 6] = b[2]
			if (sd > 0) {
				B[k, 5] = b[1]/sd
				B[k, 7] = b[2]*span/sd
			}
		}
	}
	st_matrix(bname, B)
}

real scalar _itsa_argmin(real matrix fv, real matrix inS)
{
	real scalar j, b, bv

	b = 0
	bv = .
	for (j=1; j<=rows(fv); j++) {
		if (inS[j] == 0) {
			if (fv[j] < bv) {
				bv = fv[j]
				b = j
			}
		}
	}
	return(b)
}

real scalar _itsa_ls(real rowvector S, real matrix G, real matrix c, real matrix d, real scalar yy, real scalar nj, real scalar minp, real scalar maxp, real scalar tol)
{
	real colvector inS, rG, fv
	real scalar k, m, sc, sg, fc, bf, mv, bi, bj, i, j, ii, f

	inS = J(nj, 1, 0)
	k = cols(S)
	for (m=1; m<=k; m++) inS[S[m]] = 1
	sc = sum(c[S, 1])
	sg = sum(G[S, S])
	rG = rowsum(G[., S])
	while (1) {
		k = cols(S)
		fc = yy - 2*sc/k + sg/(k*k)
		bf = fc
		mv = 0
		bi = 0
		bj = 0
		if (k < maxp) {
			fv = yy :- 2*(sc :+ c)/(k + 1) :+ (sg :+ 2*rG :+ d)/((k + 1)*(k + 1))
			j = _itsa_argmin(fv, inS)
			if (j > 0) {
				if (fv[j] < bf) {
					bf = fv[j]
					mv = 1
					bj = j
				}
			}
		}
		if (k > minp & k > 1) {
			for (ii=1; ii<=k; ii++) {
				i = S[ii]
				f = yy - 2*(sc - c[i])/(k - 1) + (sg - 2*rG[i] + d[i])/((k - 1)*(k - 1))
				if (f < bf) {
					bf = f
					mv = 2
					bi = ii
				}
			}
		}
		for (ii=1; ii<=k; ii++) {
			i = S[ii]
			fv = yy :- 2*(sc - c[i] :+ c)/k :+ (sg - 2*rG[i] + d[i] :+ 2*(rG - G[., i]) :+ d)/(k*k)
			j = _itsa_argmin(fv, inS)
			if (j > 0) {
				if (fv[j] < bf) {
					bf = fv[j]
					mv = 3
					bi = ii
					bj = j
				}
			}
		}
		if (!(bf < fc - tol)) break
		if (mv == 1) {
			sg = sg + 2*rG[bj] + d[bj]
			sc = sc + c[bj]
			rG = rG + G[., bj]
			inS[bj] = 1
			S = S, bj
		}
		else if (mv == 2) {
			i = S[bi]
			sg = sg - 2*rG[i] + d[i]
			sc = sc - c[i]
			rG = rG - G[., i]
			inS[i] = 0
			S = select(S, (1..k) :!= bi)
		}
		else {
			i = S[bi]
			j = bj
			sg = sg - 2*rG[i] + d[i] + 2*(rG[j] - G[i, j]) + d[j]
			sc = sc - c[i] + c[j]
			rG = rG - G[., i] + G[., j]
			inS[i] = 0
			inS[j] = 1
			S[bi] = j
		}
	}
	return(yy - 2*sc/cols(S) + sg/(cols(S)*cols(S)))
}

void _itsa_acew(real matrix y, real matrix D, real matrix y0, real matrix D0, real matrix cand, real scalar T0, real scalar maxp0, real scalar minp, string scalar infoname)
{
	real matrix G, c, d, bss, bset, idx, paths, S, inS, rG, fv, info, sel
	real scalar nj, maxp, yy, tol, ncomb, exact, k, i, m, s0, sc, sg, fc, bf, bi, bj, j, ii, bk, bc, f

	nj = cols(D0)
	maxp = (maxp0 > nj ? nj : maxp0)
	if (minp > maxp) {
		st_local("ac_fail", "2")
		return
	}
	G = cross(D, D)
	c = cross(D, y)
	yy = cross(y, y)
	d = diagonal(G)
	tol = 1e-12*yy
	bss = J(maxp, 1, .)
	bset = J(maxp, maxp, 0)
	ncomb = 0
	for (k=minp; k<=maxp; k++) ncomb = ncomb + comb(nj, k)
	exact = (ncomb <= 1e6)

	if (exact) {
		for (k=minp; k<=maxp; k++) {
			idx = (1..k)
			while (1) {
				f = yy - 2*sum(c[idx, 1])/k + sum(G[idx, idx])/(k*k)
				if (f < bss[k]) {
					bss[k] = f
					bset[k, (1..k)] = idx
				}
				i = k
				while (i >= 1) {
					if (idx[i] != nj - k + i) break
					i--
				}
				if (i < 1) break
				idx[i] = idx[i] + 1
				for (m=i+1; m<=k; m++) idx[m] = idx[m-1] + 1
			}
		}
	}
	else {
		paths = J(nj, maxp, 0)
		for (s0=1; s0<=nj; s0++) {
			inS = J(nj, 1, 0)
			inS[s0] = 1
			paths[s0, 1] = s0
			sc = c[s0]
			sg = G[s0, s0]
			rG = G[., s0]
			for (k=2; k<=maxp; k++) {
				fv = yy :- 2*(sc :+ c)/k :+ (sg :+ 2*rG :+ d)/(k*k)
				j = _itsa_argmin(fv, inS)
				paths[s0, k] = j
				inS[j] = 1
				sc = sc + c[j]
				sg = sg + 2*rG[j] + d[j]
				rG = rG + G[., j]
			}
		}
		for (k=minp; k<=maxp; k++) {
			for (s0=1; s0<=nj; s0++) {
				S = paths[s0, (1..k)]
				inS = J(nj, 1, 0)
				for (m=1; m<=k; m++) inS[S[m]] = 1
				sc = sum(c[S, 1])
				sg = sum(G[S, S])
				rG = rowsum(G[., S])
				fc = yy - 2*sc/k + sg/(k*k)
				while (1) {
					bf = fc
					bi = 0
					bj = 0
					for (ii=1; ii<=k; ii++) {
						i = S[ii]
						fv = yy :- 2*(sc - c[i] :+ c)/k :+ (sg - 2*rG[i] + d[i] :+ 2*(rG - G[., i]) :+ d)/(k*k)
						j = _itsa_argmin(fv, inS)
						if (j > 0) {
							if (fv[j] < bf) {
								bf = fv[j]
								bi = ii
								bj = j
							}
						}
					}
					if (bf < fc - tol) {
						i = S[bi]
						j = bj
						sg = sg - 2*rG[i] + d[i] + 2*(rG[j] - G[i, j]) + d[j]
						sc = sc - c[i] + c[j]
						rG = rG - G[., i] + G[., j]
						inS[i] = 0
						inS[j] = 1
						S[bi] = j
						fc = bf
					}
					else break
				}
				if (fc < bss[k]) {
					bss[k] = fc
					bset[k, .] = J(1, maxp, 0)
					bset[k, (1..k)] = S
				}
			}
		}
		for (k=minp; k<=maxp; k++) {
			if (bss[k] < .) {
				S = bset[k, (1..k)]
				fc = _itsa_ls(S, G, c, d, yy, nj, minp, maxp, tol)
				m = cols(S)
				if (fc < bss[m] - tol) {
					bss[m] = fc
					bset[m, .] = J(1, maxp, 0)
					bset[m, (1..m)] = S
				}
			}
		}
	}

	info = J(maxp, 3, .)
	bk = 0
	bc = .
	for (k=1; k<=maxp; k++) {
		info[k, 1] = k
		if (bss[k] < .) {
			info[k, 2] = sqrt(bss[k] > 0 ? bss[k] : 0)
			S = bset[k, (1..k)]
			info[k, 3] = sqrt(sum((y0 - rowsum(D0[., S])/k):^2)/T0)
		}
		if (k >= minp) {
			if (bss[k] < bc) {
				bc = bss[k]
				bk = k
			}
		}
	}
	st_matrix(infoname, info)
	if (bk == 0) return

	sel = sort(cand[bset[bk, (1..bk)], 1], 1)
	st_local("ac_sel", invtokens(strofreal(sel')))
	st_local("ac_crit", strofreal(info[bk, 2], "%18.0g"))
	st_local("ac_rmse", strofreal(info[bk, 3], "%18.0g"))
	st_local("ac_meth", (exact ? "Exhaustive search" : "Multistart swap search"))
}

real matrix _itsa_g(real matrix x, real scalar lk, real scalar pw)
{
	if (lk == 2) return(ln(x:/(1 :- x)))
	if (lk == 3) return(invnormal(x))
	if (lk == 4) return(ln(x))
	if (lk == 5) return(ln(-ln(1 :- x)))
	if (lk == 6) return(-ln(-ln(x)))
	if (lk == 7) return(ln(1 :- x))
	if (lk == 9) return(x:^pw)
	return(x)
}

real matrix _itsa_fcols(real matrix gy, real matrix xs, real matrix M, real scalar lk, real scalar pw, real matrix A0, real scalar T0)
{
	real matrix R, f, cm
	real scalar j

	R = gy :- _itsa_g(M[(1::T0), .], lk, pw)
	cm = colmissing(R)
	R = A0*editmissing(R, 0)
	f = colsum(R:^2)'
	if (rows(M) > T0) f = f + colsum((xs :- M[((T0+1)::rows(M)), .]):^2)'
	for (j=1; j<=cols(R); j++) {
		if (cm[j] > 0) f[j] = .
	}
	return(f)
}

real scalar _itsa_lsnl(real rowvector S, real matrix gy, real matrix xs, real matrix D, real scalar lk, real scalar pw, real matrix A0, real scalar T0, real scalar nj, real scalar minp, real scalar maxp, real scalar tol)
{
	real colvector inS, sv, fv
	real scalar k, m, fc, bf, mv, bi, bj, i, j, ii, f

	inS = J(nj, 1, 0)
	k = cols(S)
	for (m=1; m<=k; m++) inS[S[m]] = 1
	sv = rowsum(D[., S])
	fc = _itsa_fcols(gy, xs, sv/k, lk, pw, A0, T0)
	while (1) {
		k = cols(S)
		bf = fc
		mv = 0
		bi = 0
		bj = 0
		if (k < maxp) {
			fv = _itsa_fcols(gy, xs, (sv :+ D)/(k + 1), lk, pw, A0, T0)
			j = _itsa_argmin(fv, inS)
			if (j > 0) {
				if (fv[j] < bf) {
					bf = fv[j]
					mv = 1
					bj = j
				}
			}
		}
		if (k > minp & k > 1) {
			for (ii=1; ii<=k; ii++) {
				i = S[ii]
				f = _itsa_fcols(gy, xs, (sv - D[., i])/(k - 1), lk, pw, A0, T0)
				if (f < bf) {
					bf = f
					mv = 2
					bi = ii
				}
			}
		}
		for (ii=1; ii<=k; ii++) {
			i = S[ii]
			fv = _itsa_fcols(gy, xs, ((sv - D[., i]) :+ D)/k, lk, pw, A0, T0)
			j = _itsa_argmin(fv, inS)
			if (j > 0) {
				if (fv[j] < bf) {
					bf = fv[j]
					mv = 3
					bi = ii
					bj = j
				}
			}
		}
		if (!(bf < fc - tol)) break
		if (mv == 1) {
			sv = sv + D[., bj]
			inS[bj] = 1
			S = S, bj
		}
		else if (mv == 2) {
			i = S[bi]
			sv = sv - D[., i]
			inS[i] = 0
			S = select(S, (1..k) :!= bi)
		}
		else {
			i = S[bi]
			sv = sv - D[., i] + D[., bj]
			inS[i] = 0
			inS[bj] = 1
			S[bi] = bj
		}
		fc = bf
	}
	return(fc)
}

void _itsa_acnl(real matrix y, real matrix D0, real matrix xs, real matrix Xs, real matrix A0, real matrix cand, real scalar T0, real scalar maxp0, real scalar minp, real scalar lk, real scalar pw, string scalar infoname)
{
	real matrix D, gy, bss, bset, idx, paths, S, inS, sv, fv, info, sel, f, fc, bf
	real scalar nj, maxp, tol, ncomb, exact, k, i, m, s0, bi, bj, j, ii, bk, bc

	D = D0 \ Xs
	nj = cols(D)
	maxp = (maxp0 > nj ? nj : maxp0)
	if (minp > maxp) {
		st_local("ac_fail", "2")
		return
	}
	gy = _itsa_g(y, lk, pw)
	tol = 1e-12*(cross(A0*gy, A0*gy) + cross(xs, xs))
	bss = J(maxp, 1, .)
	bset = J(maxp, maxp, 0)
	ncomb = 0
	for (k=minp; k<=maxp; k++) ncomb = ncomb + comb(nj, k)
	exact = (ncomb <= 2e5)

	if (exact) {
		for (k=minp; k<=maxp; k++) {
			idx = (1..k)
			while (1) {
				f = _itsa_fcols(gy, xs, rowsum(D[., idx])/k, lk, pw, A0, T0)
				if (f < bss[k]) {
					bss[k] = f
					bset[k, (1..k)] = idx
				}
				i = k
				while (i >= 1) {
					if (idx[i] != nj - k + i) break
					i--
				}
				if (i < 1) break
				idx[i] = idx[i] + 1
				for (m=i+1; m<=k; m++) idx[m] = idx[m-1] + 1
			}
		}
	}
	else {
		paths = J(nj, maxp, 0)
		for (s0=1; s0<=nj; s0++) {
			inS = J(nj, 1, 0)
			inS[s0] = 1
			paths[s0, 1] = s0
			sv = D[., s0]
			for (k=2; k<=maxp; k++) {
				fv = _itsa_fcols(gy, xs, (sv :+ D)/k, lk, pw, A0, T0)
				j = _itsa_argmin(fv, inS)
				if (j == 0) j = _itsa_argmin(J(nj, 1, 0), inS)
				paths[s0, k] = j
				inS[j] = 1
				sv = sv + D[., j]
			}
		}
		for (k=minp; k<=maxp; k++) {
			for (s0=1; s0<=nj; s0++) {
				S = paths[s0, (1..k)]
				inS = J(nj, 1, 0)
				for (m=1; m<=k; m++) inS[S[m]] = 1
				sv = rowsum(D[., S])
				fc = _itsa_fcols(gy, xs, sv/k, lk, pw, A0, T0)
				while (1) {
					bf = fc
					bi = 0
					bj = 0
					for (ii=1; ii<=k; ii++) {
						i = S[ii]
						fv = _itsa_fcols(gy, xs, ((sv - D[., i]) :+ D)/k, lk, pw, A0, T0)
						j = _itsa_argmin(fv, inS)
						if (j > 0) {
							if (fv[j] < bf) {
								bf = fv[j]
								bi = ii
								bj = j
							}
						}
					}
					if (bi > 0 & bf < fc - tol) {
						i = S[bi]
						sv = sv - D[., i] + D[., bj]
						inS[i] = 0
						inS[bj] = 1
						S[bi] = bj
						fc = bf
					}
					else break
				}
				if (fc < bss[k]) {
					bss[k] = fc
					bset[k, .] = J(1, maxp, 0)
					bset[k, (1..k)] = S
				}
			}
		}
		for (k=minp; k<=maxp; k++) {
			if (bss[k] < .) {
				S = bset[k, (1..k)]
				fc = _itsa_lsnl(S, gy, xs, D, lk, pw, A0, T0, nj, minp, maxp, tol)
				m = cols(S)
				if (fc < bss[m] - tol) {
					bss[m] = fc
					bset[m, .] = J(1, maxp, 0)
					bset[m, (1..m)] = S
				}
			}
		}
	}

	info = J(maxp, 3, .)
	bk = 0
	bc = .
	for (k=1; k<=maxp; k++) {
		info[k, 1] = k
		if (bss[k] < .) {
			info[k, 2] = sqrt(bss[k] > 0 ? bss[k] : 0)
			S = bset[k, (1..k)]
			info[k, 3] = sqrt(sum((gy - _itsa_g(rowsum(D0[., S])/k, lk, pw)):^2)/T0)
		}
		if (k >= minp) {
			if (bss[k] < bc) {
				bc = bss[k]
				bk = k
			}
		}
	}
	st_matrix(infoname, info)
	if (bk == 0) return

	sel = sort(cand[bset[bk, (1..bk)], 1], 1)
	st_local("ac_sel", invtokens(strofreal(sel')))
	st_local("ac_crit", strofreal(info[bk, 2], "%18.0g"))
	st_local("ac_rmse", strofreal(info[bk, 3], "%18.0g"))
	st_local("ac_meth", (exact ? "Exhaustive search" : "Multistart swap search"))
}

real matrix _itsa_tm(real colvector tt)
{
	real colvector u
	real scalar n, cf

	n = rows(tt)
	u = tt :- mean(tt)
	cf = (max(tt) - min(tt))*sqrt(n/cross(u, u))
	u = u/sqrt(cross(u, u))
	return(I(n) + (cf - 1)*u*u')
}

void _itsa_ac(string scalar yv, string scalar pv, string scalar tv, real scalar trid, real scalar T0, real scalar maxp0, real scalar minp, real scalar lk, real scalar pw, string scalar infoname, string scalar cv, string scalar gs)
{
	real matrix Y, P, W, ids, ti, y, cand, D, tt, Mt, Xs, xs, X, Wc, r, a, gv, gid, ok, gok
	real scalar N, m, j, s0, sy, w0, ng
	string rowvector cvs

	st_local("ac_sel", "")
	st_local("ac_fail", "0")
	Y = st_data(., yv)
	P = st_data(., pv)
	N = rows(Y)/T0
	W = colshape(Y, T0)'
	ids = colshape(P, T0)[., 1]
	ti = select((1::N), ids:==trid)
	y = W[., ti]
	cand = select(ids, ids:!=trid)
	D = select(W, (ids:!=trid)')
	tt = colshape(st_data(., tv), T0)[1, .]'
	Mt = _itsa_tm(tt)
	cvs = tokens(cv)
	m = 0
	Xs = J(0, cols(D), .)
	xs = J(0, 1, .)
	if (cols(cvs) > 0) {
		gid = strtoreal(tokens(gs))'
		ok = J(cols(cvs), 1, 0)
		for (j=1; j<=cols(cvs); j++) {
			X = colshape(st_data(., cvs[j]), T0)'
			r = (X[., ti] :< .)
			if (sum(r) >= 3) {
				s0 = sqrt(variance(vec(select(X, r))))
				if (s0 > 0 & s0 < .) ok[j] = 1
			}
		}
		if (sum(ok) > 0) {
			gok = select(gid, ok)
			m = rows(uniqrows(gok))
			for (j=1; j<=cols(cvs); j++) {
				if (ok[j]) {
					X = colshape(st_data(., cvs[j]), T0)'
					r = (X[., ti] :< .)
					Wc = select(X, r)
					s0 = sqrt(variance(vec(Wc)))
					ng = sum(gok :== gid[j])
					a = _itsa_tm(select(tt, r))*sqrt(0.5/(m*ng))/(s0*sqrt(sum(r)))
					Xs = Xs \ a*select(Wc, (ids:!=trid)')
					xs = xs \ a*Wc[., ti]
				}
			}
		}
	}
	w0 = 1/sqrt(T0)
	if (m > 0) {
		gv = _itsa_g(vec(W), lk, pw)
		gv = select(gv, gv:<.)
		sy = sqrt(variance(gv))
		if (sy > 0) {
			if (sy < .) w0 = sqrt(0.5)/(sy*sqrt(T0))
		}
	}
	if (lk == 1) _itsa_acew((w0*Mt*y) \ xs, (w0*Mt*D) \ Xs, y, D, cand, T0, maxp0, minp, infoname)
	else _itsa_acnl(y, D, xs, Xs, w0*Mt, cand, T0, maxp0, minp, lk, pw, infoname)
}
real colvector _itsa_lagidx(real colvector id, real colvector tt, real scalar tdelta, real scalar tau)
{
	real scalar T, i, k, target
	real colvector p
	T = rows(tt)
	p = J(T, 1, 0)
	for (i = 1; i <= T; i++) {
		target = tt[i] - tau*tdelta
		for (k = i-1; k >= 1; k--) {
			if (id[k] != id[i]) break
			if (abs(tt[k] - target) < 1e-8) {
				p[i] = k
				break
			}
			if (tt[k] < target) break
		}
	}
	return(p)
}

void _itsa_acstat(string scalar xvars, string scalar uvar, string scalar touse,
	string scalar wvarname, real scalar wf, string scalar tvar, real scalar tdelta,
	string scalar ivar, real scalar maxlag, real scalar cons)
{
	real matrix X, eta, psi, shat, ZZh, g, A, Ainv, XZ, dhat, phi, ppp, V, res
	real rowvector L
	real colvector u, w, tt, id, pj, lu, pt, a, b
	real scalar T, h, j, tau, r, mu, ml, sigma2, sig, vr, vrhat, lqs, bhat, sw

	X = st_data(., tokens(xvars), touse)
	u = st_data(., uvar, touse)
	w = wf*st_data(., wvarname, touse)
	tt = st_data(., tvar, touse)
	if (ivar != "") id = st_data(., ivar, touse)
	else id = J(rows(u), 1, 1)
	T = rows(u)
	h = cols(X)
	sigma2 = quadcross(u, w, u)/T
	XZ = quadcross(X, w, X)
	res = J(maxlag, 3, .)

	for (j = 1; j <= maxlag; j++) {
		pj = _itsa_lagidx(id, tt, tdelta, j)
		lu = J(T, 1, 0)
		for (tau = 1; tau <= T; tau++) if (pj[tau] > 0) lu[tau] = u[pj[tau]]

		sw = quadsum(w)
		if (cons) {
			mu = quadcross(w, u)/sw
			ml = quadcross(w, lu)/sw
			r = quadcross(u :- mu, w, lu :- ml) / quadcross(u :- mu, w, u :- mu)
		}
		else r = quadcross(u, w, lu) / quadcross(u, w, u)

		eta = (X, lu)
		shat = sigma2*quadcross(eta, w, eta)
		for (tau = 1; tau <= j-1; tau++) {
			pt = _itsa_lagidx(id, tt, tdelta, tau)
			a = select((1::T), pt :> 0)
			if (rows(a) == 0) continue
			b = pt[a]
			sig = quadcross(u[a], w[a], u[b])/T
			ZZh = quadcross(eta[a,.], w[a], eta[b,.])
			g = sig*ZZh
			shat = shat + g + g'
		}
		psi = shat/T
		if (det(psi) < 0) {
			symeigensystem(psi, V=., L=.)
			psi = V*diag(abs(L))*V'
		}

		vr = psi[h+1, h+1]/(sigma2^2)
		A = psi[|1,1 \ h,h|]
		Ainv = invsym(A)
		dhat = T*invsym(XZ*Ainv*XZ')*XZ*Ainv
		phi = (-quadcross(lu, w, X)/T/sigma2*dhat, 0 \ J(1, h, 0), 1/sigma2)
		ppp = phi*psi*phi'
		vrhat = vr + ppp[1,1] + ppp[1,2] + ppp[2,1]
		lqs = T*r^2/vrhat
		res[j, .] = (j, lqs, chi2tail(1, lqs))
	}
	st_matrix("r(acres)", res)
}

end
