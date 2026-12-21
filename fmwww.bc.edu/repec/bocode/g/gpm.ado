*! version 1.6.0  20dec2026  Suhail AR Doi
*! gpm: network meta-analysis by generalized pairwise modelling (GPM)
*! Stata port of the MANetwork function of MetaXL 5.3 (EpiGear International)
*! Method: Doi SAR, Barendregt JJ. Int J Evid Based Healthc 2018;16:187-194
*! Author: Suhail AR Doi, Qatar University, sardoi@gmx.net
*! Requires: Stata 14; metan version 4 or later (ssc install metan)

program define gpm, rclass
	version 14.0

	syntax varlist(numeric min=2 max=6) [if] [in] ,           ///
		Active(varname) Control(varname) REFerence(string)     ///
		[ MODel(string asis) STudy(varname)                    ///
		  EFORM LINear Level(cilevel)                          ///
		  noTABle noGRaph NETPlot FUNnel METAXL noLFK          ///
		  SAVing(string asis)                                  ///
		  FORESTopts(string asis) NETOpts(string asis)         ///
		  FUNNELopts(string asis) * ]

	// ------------------------------------------------------------------
	// Checks
	// ------------------------------------------------------------------
	local nv : word count `varlist'
	if !inlist(`nv', 2, 3, 4, 6) {
		di as err "varlist must contain 2 (ES SE), 3 (ES LCI UCI), 4 (2x2 counts) or 6 (n mean SD x 2) variables"
		exit 198
	}
	if "`eform'" != "" & "`linear'" != "" {
		di as err "options eform and linear may not be combined"
		exit 198
	}
	capture which metan
	if _rc {
		di as err "gpm requires the {bf:metan} package, version 4 or later"
		di as err "type {stata ssc install metan} to install it"
		exit 199
	}
	foreach g in networkplot netfunnel {
		local gopt = cond("`g'" == "networkplot", "netplot", "funnel")
		if "``gopt''" != "" {
			capture which `g'
			if _rc {
				di as err "option {bf:`gopt'} requires {bf:`g'} from the network graphs package (Chaimani & Salanti 2015)"
				di as err `"type {stata "net install st0411, from(http://www.stata-journal.com/software/sj15-4)"}"'
				di as err `"or {stata "net install network_graphs, from(http://www.mtm.uoi.gr)"}"'
				exit 199
			}
		}
	}

	if regexm(" " + lower(`"`funnelopts'"') + " ", "[ ]random[ ,(]") {
		di as err "funnelopts(): option {bf:random} not allowed"
		di as err "the funnel plot is centred on the IVhet pooled effect of each comparison"
		exit 198
	}

	// options passed through to metan: refuse those that make no sense here
	// (checked in a subroutine: a second -syntax- here would reset varlist, if and in)
	local metanopts `"`options'"'
	_gpm_chkopts, `options'

	local reference = strtrim(`"`reference'"')

	marksample touse
	markout `touse' `active' `control', strok
	if "`study'" != "" markout `touse' `study', strok

	// treatment names as trimmed strings (string or labelled/unlabelled numeric)
	tempvar A C
	local i 0
	foreach src in `active' `control' {
		local ++i
		local tv = cond(`i' == 1, "`A'", "`C'")
		capture confirm string variable `src'
		if !_rc {
			qui gen `tv' = strtrim(`src')
		}
		else {
			local vlab : value label `src'
			if "`vlab'" != "" {
				qui decode `src', gen(`tv')
				qui replace `tv' = strtrim(`tv')
			}
			else qui gen `tv' = strtrim(strofreal(`src', "%18.0g"))
		}
	}
	qui replace `touse' = 0 if `A' == "" | `C' == ""

	qui count if `touse'
	if r(N) == 0 error 2000
	qui count if `touse' & `A' == `C'
	if r(N) {
		di as err "active and control treatments are identical in `r(N)' observation(s)"
		exit 198
	}
	qui count if `touse' & (`A' == `"`reference'"' | `C' == `"`reference'"')
	if r(N) == 0 {
		di as err `"reference treatment {bf:`reference'} not found in `active' or `control'"'
		exit 198
	}

	if `"`saving'"' != "" {
		gettoken savefile saveopts : saving, parse(",")
		gettoken comma saveopts : saveopts, parse(",")
		local saveopts = strtrim(`"`saveopts'"')
		if !inlist(`"`saveopts'"', "", "replace") {
			di as err "saving(): only suboption replace is allowed"
			exit 198
		}
	}

	tempname zcrit Hval
	scalar `zcrit' = invnormal(1 - (100 - `level') / 200)

	// ------------------------------------------------------------------
	// Set up comparisons
	// ------------------------------------------------------------------
	preserve
	qui keep if `touse'

	tempvar obs lo hi first cid flip ES SE K
	qui gen long `obs' = _n
	qui gen `lo' = cond(`A' < `C', `A', `C')
	qui gen `hi' = cond(`A' < `C', `C', `A')
	qui bysort `lo' `hi' (`obs'): gen long `first' = `obs'[1]
	qui by `lo' `hi': gen byte `flip' = (`A' != `A'[1])
	sort `obs'
	qui egen long `cid' = group(`first')
	qui summarize `cid', meanonly
	local ncomp = r(max)

	// working copies of the data, flipped where entered in the opposite direction
	local wlist
	local i 0
	foreach v of local varlist {
		local ++i
		tempvar w`i'
		qui gen double `w`i'' = `v'
		local wlist `wlist' `w`i''
	}
	qui count if `flip'
	local nflip = r(N)
	if `nflip' {
		if `nv' == 2 {
			qui replace `w1' = -`w1' if `flip'
		}
		else if `nv' == 3 {
			tempvar tmp
			qui gen double `tmp' = `w2'
			qui replace `w1' = -`w1' if `flip'
			qui replace `w2' = -`w3' if `flip'
			qui replace `w3' = -`tmp' if `flip'
			drop `tmp'
		}
		else {
			local h = `nv' / 2
			forvalues j = 1/`h' {
				local k = `j' + `h'
				tempvar tmp
				qui gen double `tmp' = `w`j''
				qui replace `w`j'' = `w`k'' if `flip'
				qui replace `w`k'' = `tmp' if `flip'
				drop `tmp'
			}
		}
		tempvar tA
		qui gen `tA' = `A'
		qui replace `A' = `C' if `flip'
		qui replace `C' = `tA' if `flip'
		drop `tA'
	}

	// multi-arm trials: warn if a study contributes to more than one comparison
	local nmulti 0
	if "`study'" != "" {
		tempvar smin smax stag
		qui bysort `study': egen long `smin' = min(`cid')
		qui by `study': egen long `smax' = max(`cid')
		qui by `study': gen byte `stag' = (_n == 1) & (`smin' != `smax')
		qui count if `stag'
		local nmulti = r(N)
		sort `obs'
	}

	// ------------------------------------------------------------------
	// Pairwise meta-analysis of each direct comparison with metan
	// ------------------------------------------------------------------
	if `"`model'"' != "" local modopt `"model(`model')"'
	qui gen double `ES' = .
	qui gen double `SE' = .
	qui gen double `K'  = .
	tempvar sES sSE I2 LFK
	qui gen double `sES' = .
	qui gen double `sSE' = .
	qui gen double `I2'  = .
	qui gen double `LFK' = .
	local measure
	local mtxt
	// LFK index of each direct comparison from doiplot (version 2.0 or later,
	// which returns r(lfk)); only for comparisons with 5 or more studies.
	// doiplot always draws a graph, so graphics are switched off while it runs.
	local dolfk = ("`lfk'" == "")
	local lfkmiss 0
	if `dolfk' {
		capture which doiplot
		if _rc {
			local dolfk 0
			local lfkmiss 1
		}
	}
	local nlfk 0
	local nlfktry 0
	local gset = c(graphics)
	local vabb = c(varabbrev)
	if `dolfk' set graphics off
	forvalues c = 1/`ncomp' {
		qui summarize `obs' if `cid' == `c', meanonly
		local o = r(min)
		capture drop _gpm_*
		capture quietly metan `wlist' if `cid' == `c', `modopt' `metanopts' ///
			nograph notable prefix(_gpm)
		if _rc {
			local rc = _rc
			local ca = `A'[`o']
			local cc = `C'[`o']
			di as err `"metan failed for comparison `ca' vs `cc' (return code `rc'); metan output follows:"'
			set graphics `gset'
			capture noisily metan `wlist' if `cid' == `c', `modopt' `metanopts' ///
				nograph prefix(_gpm)
			exit `rc'
		}
		qui replace `ES' = r(eff)    if `obs' == `o'
		qui replace `SE' = r(se_eff) if `obs' == `o'
		qui replace `K'  = r(k)      if `obs' == `o'
		// I-squared (percent) from metan; undefined for a single study
		qui replace `I2' = cond(r(k) > 1, r(Isq), .) if `obs' == `o'
		if `c' == 1 {
			local measure `"`r(measure)'"'
			local mtxt    `"`r(model)'"'
		}
		// study-level effect sizes (same orientation as the comparison), for netfunnel
		capture confirm variable _gpm_ES _gpm_seES
		if !_rc {
			qui replace `sES' = _gpm_ES   if `cid' == `c'
			qui replace `sSE' = _gpm_seES if `cid' == `c'
			if `dolfk' & `K'[`o'] >= 5 & !missing(`K'[`o']) {
				local ++nlfktry
				set varabbrev on
				capture quietly doiplot _gpm_ES _gpm_seES if `cid' == `c'
				local lrc = _rc
				set varabbrev `vabb'
				if !`lrc' & !missing(r(lfk)) {
					qui replace `LFK' = r(lfk) if `obs' == `o'
					local ++nlfk
				}
			}
		}
		capture drop _gpm_*
		capture drop _rsample
		if missing(`ES'[`o']) | missing(`SE'[`o']) {
			set graphics `gset'
			di as err "metan did not return r(eff) and r(se_eff)"
			di as err "gpm requires metan version 4 or later; type {stata ssc install metan, replace}"
			exit 498
		}
	}
	set graphics `gset'
	if `nlfktry' capture graph drop Graph

	// ------------------------------------------------------------------
	// GPM network algorithm (Mata) -> results dataset in memory
	// ------------------------------------------------------------------
	if "`netplot'`funnel'" != "" {
		tempfile studyfile
		qui keep `A' `C' `sES' `sSE' `obs' `first' `cid' `ES' `SE' `K' `I2' `LFK'
		qui save `"`studyfile'"'
	}
	qui keep if `obs' == `first'
	sort `cid'
	tempname HL
	mkmat `I2' `LFK', matrix(`HL')
	local gpm_rc 0
	local byval = ("`metaxl'" != "")
	mata: gpm_main("`A'", "`C'", "`ES'", "`SE'", "`K'", `"`reference'"', "`Hval'", `byval')
	if `gpm_rc' {
		di as err "Error: unattached nodes in dataset"
		di as err `"`gpm_nunatt' treatment(s) have no path to the reference {bf:`reference'} through any chain of comparisons:"'
		di as err `"    `gpm_unatt'"'
		di as err "check that each treatment is spelled identically throughout, or exclude these"
		di as err "treatments (e.g. with {bf:if}) or analyse their network separately"
		exit 459
	}

	// effect scale
	local measure = upper(strtrim(`"`measure'"'))
	local expo 0
	if "`eform'" != "" local expo 1
	else if "`linear'" == "" & inlist(`"`measure'"', "OR", "RR", "HR", "IRR", "RRR", "SHR", "TR") local expo 1
	if `"`measure'"' == "" local efflab "Effect"
	else local efflab `"`measure'"'
	if `expo' & !inlist(`"`measure'"', "OR", "RR", "HR", "IRR", "RRR", "SHR", "TR") local efflab `"exp(`efflab')"'

	qui gen double lci = es - `zcrit' * se
	qui gen double uci = es + `zcrit' * se
	if `expo' {
		qui gen double eff     = exp(es)
		qui gen double eff_lci = exp(lci)
		qui gen double eff_uci = exp(uci)
	}
	else {
		qui gen double eff     = es
		qui gen double eff_lci = lci
		qui gen double eff_uci = uci
	}
	label define gpm_section 1 "Direct" 2 "Indirect" 3 "Network", replace
	label values section gpm_section
	label variable section  "Type of estimate"
	label variable id       "Estimate ID (sources refer to these)"
	label variable label    "Description"
	label variable active   "Active treatment"
	label variable control  "Control treatment"
	label variable es       "Effect size (analysis scale)"
	label variable se       "Standard error (analysis scale)"
	label variable lci      "Lower `level'% CI (analysis scale)"
	label variable uci      "Upper `level'% CI (analysis scale)"
	label variable eff      `"`efflab'"'
	label variable eff_lci  "Lower `level'% CI"
	label variable eff_uci  "Upper `level'% CI"
	label variable k        "Direct: no. of studies; network: no. of pooled estimates"
	label variable Q        "Cochran's Q across pooled estimates"
	label variable sources  "IDs of source estimates"
	label variable extended "Extended indirect estimate"
	qui gen double i2  = .
	qui gen double lfk = .
	forvalues j = 1/`=rowsof(`HL')' {
		qui replace i2  = `HL'[`j', 1] if section == 1 & id == `j'
		qui replace lfk = `HL'[`j', 2] if section == 1 & id == `j'
	}
	label variable i2  "Direct: I-squared (%) from metan"
	label variable lfk "Direct: LFK index from doiplot"
	order section id label active control eff eff_lci eff_uci es se lci uci k i2 lfk Q sources extended

	// ------------------------------------------------------------------
	// Display
	// ------------------------------------------------------------------
	if "`table'" == "" {
		if `"`mtxt'"' == "" local mtxt "metan default"
		di _n as txt "Generalized pairwise modelling (GPM) network meta-analysis"
		di as txt "Reference (control) treatment: " as res `"`reference'"'
		di as txt "Direct estimates pooled by metan using: " as res `"`mtxt'"'
		di as txt "Direct and indirect estimates combined using: " as res "IVhet"
		if `byval' di as txt "Duplicate indirect estimates identified by point estimate (MetaXL rule)"
		if `nflip' di as txt "Note: `nflip' observation(s) entered in reverse direction were re-oriented"
		if `nmulti' di as txt "Warning: `nmulti' stud(y/ies) contribute to more than one comparison;" ///
			_n "         multi-arm trials violate the independence assumption of GPM"
		local eh = substr(`"`efflab'"', 1, 9)
		di as txt "{hline 96}"
		di as txt "  ID" _col(7) "Estimate (sources)" _col(50) %9s `"`eh'"' ///
			_col(61) "[`level'% Conf. Interval]" _col(84) "I2(%)" _col(93) "LFK"
		di as txt "{hline 96}"
		local prev 0
		forvalues i = 1/`=_N' {
			local s = section[`i']
			if `s' != `prev' {
				if `s' == 1 di as txt "Direct estimates (k = number of studies)"
				if `s' == 2 di as txt _n "Indirect estimates (source IDs)"
				if `s' == 3 di as txt _n "Network estimates vs `reference' (source IDs)"
				local prev `s'
			}
			if `s' == 1 local lab = label[`i'] + " (k=" + strofreal(k[`i']) + ")"
			else        local lab = label[`i'] + " (" + sources[`i'] + ")"
			local idtxt = cond(`s' == 3, "", strofreal(id[`i']))
			di as txt %4s "`idtxt'" _col(7) substr(`"`lab'"', 1, 42) ///
				as res _col(50) %9.3f eff[`i'] _col(61) %9.3f eff_lci[`i'] _col(71) %9.3f eff_uci[`i'] _c
			if `s' == 1 di as res _col(82) %7.1f i2[`i'] _col(90) %7.2f lfk[`i']
			else di ""
		}
		di as txt "{hline 96}"
		di as txt "I2: from metan (2 or more studies).  LFK index: from doiplot (5 or more studies);"
		di as txt "  |LFK| < 1 no asymmetry, 1 to 2 minor, > 2 major asymmetry"
		if `lfkmiss' di as txt "  (LFK not computed: requires doiplot version 2.0 or later; type {stata ssc install doiplot})"
		else if `nlfktry' & !`nlfk' di as txt "  (LFK not computed: requires doiplot version 2.0 or later, which returns r(lfk))"
		else if "`lfk'" != "" di as txt "  (LFK not computed: option nolfk)"
		local hv = scalar(`Hval')
		local hint = cond(`hv' < 3, "minimal inconsistency", cond(`hv' <= 6, "modest inconsistency", "gross inconsistency"))
		di as txt "Network consistency H = " as res %6.3f `hv' as txt "  (`hint'; <3 minimal, 3-6 modest, >6 gross)"
	}

	// ------------------------------------------------------------------
	// Stored matrices
	// ------------------------------------------------------------------
	tempname MD MI MR
	mkmat es se lci uci k i2 lfk if section == 1, matrix(`MD')
	local rn
	forvalues i = 1/`=_N' {
		if section[`i'] == 1 local rn `rn' `=strtoname(label[`i'])'
	}
	matrix rownames `MD' = `rn'
	qui count if section == 2
	local nind = r(N)
	if `nind' {
		mkmat id es se lci uci extended if section == 2, matrix(`MI')
		qui count if section == 2 & extended == 1
		local next = r(N)
	}
	else local next 0
	mkmat es se lci uci k Q if section == 3, matrix(`MR')
	local rn
	local treats
	forvalues i = 1/`=_N' {
		if section[`i'] == 3 {
			local rn `rn' `=strtoname(active[`i'])'
			local t = active[`i']
			local treats `"`treats' `"`t'"'"'
		}
	}
	matrix rownames `MR' = `rn'
	local ntr = rowsof(`MR')

	tempfile resfile
	qui save `"`resfile'"'

	// ------------------------------------------------------------------
	// Graphs
	// ------------------------------------------------------------------
	if "`graph'" == "" {
		qui use `"`resfile'"', clear
		qui keep if section == 3
		local nres = _N
		sort es
		qui gen int ypos = `nres' - _n + 1
		tempname ylab
		forvalues i = 1/`nres' {
			local t = active[`i']
			local yv = ypos[`i']
			label define `ylab' `yv' `"`t'"', add
		}
		label values ypos `ylab'
		local null = cond(`expo', 1, 0)
		local xaxis "xlabel(, labsize(large))"
		if `expo' {
			// log axis: Stata's default ticks are poor (e.g. only 5 and 10),
			// so label 1-2-5 values spanning all intervals and the null (1)
			qui summarize eff_lci, meanonly
			local lo = min(r(min), 1)
			qui summarize eff_uci, meanonly
			local hi = max(r(max), 1)
			local cand 0.001 0.002 0.005 0.01 0.02 0.05 0.1 0.2 0.5 1 2 5 10 20 50 100 200 500 1000
			local below 0.001
			local above
			foreach v of local cand {
				if `v' <= `lo' local below `v'
				if `v' >= `hi' & "`above'" == "" local above `v'
			}
			if "`above'" == "" local above 1000
			local ticks
			foreach v of local cand {
				if `v' >= `below' & `v' <= `above' local ticks `ticks' `v'
			}
			if `: word count `ticks'' > 9 {
				// too many: powers of ten only
				local below = max(0.001, 10^floor(log10(`lo') + 1e-9))
				local above = min(1000, 10^ceil(log10(`hi') - 1e-9))
				local ticks
				foreach v in 0.001 0.01 0.1 1 10 100 1000 {
					if `v' >= `below' * 0.999 & `v' <= `above' * 1.001 local ticks `ticks' `v'
				}
			}
			local xl
			foreach v of local ticks {
				local txt = strofreal(`v', "%9.0g")
				if substr("`txt'", 1, 1) == "." local txt "0`txt'"
				local xl `"`xl' `v' "`txt'""'
			}
			local xaxis `"xscale(log range(`below' `above')) xlabel(`xl', labsize(large))"'
		}
		// MetaXL style: spikes without caps, filled circles, and the effect
		// size with its CI printed on the right, treatments on the left
		// estimate labels are given explicitly: valuelabel would reuse the
		// treatment-name label attached to ypos.  With this construction Stata
		// draws axis 2 on the left and axis 1 on the right (checked in Stata),
		// so treatment names go on axis 2 and the estimates on axis 1.
		local rlab
		forvalues i = 1/`nres' {
			local yv = ypos[`i']
			local etxt = strtrim(string(eff[`i'], "%9.2f")) + " (" + ///
				strtrim(string(eff_lci[`i'], "%9.2f")) + ", " + ///
				strtrim(string(eff_uci[`i'], "%9.2f")) + ")"
			local rlab `"`rlab' `yv' `"`etxt'"'"'
		}
		local ytop = `nres' + 1
		local rlab `"`rlab' `ytop' `"`efflab' (`level'% CI)"'"'
		label define `ylab' `ytop' "Treatment", add
		twoway (rspike eff_lci eff_uci ypos, horizontal lcolor(navy) lwidth(thick)) ///
			(scatter ypos eff, yaxis(1 2) msymbol(O) msize(large) mcolor(navy)), ///
			ylabel(`rlab', axis(1) angle(0) nogrid noticks labsize(large)) ///
			ylabel(1(1)`ytop', axis(2) valuelabel angle(0) nogrid noticks labsize(large)) ///
			yscale(axis(1) range(0.5 `=`ytop' + 0.3') noline)          ///
			yscale(axis(2) range(0.5 `=`ytop' + 0.3') noline)          ///
			ytitle("", axis(1)) ytitle("", axis(2))                       ///
			`xaxis'                                                     ///
			xline(`null', lpattern(dash) lcolor(gs8))                     ///
			xtitle(`"`efflab'"', size(large)) ///
			legend(off) title(`"Network estimates vs `reference'"', size(vlarge))         ///
			graphregion(color(white)) name(gpm_forest, replace) `forestopts'
	}
	if `"`saving'"' != "" {
		qui use `"`resfile'"', clear
		save `"`savefile'"', `saveopts'
	}
	restore

	// ------------------------------------------------------------------
	// Network plot (networkplot) and comparison-adjusted funnel plot
	// (netfunnel), drawn from the study-level data.  Both commands alter
	// the data in memory (sort order, value label _treat, variable
	// _ES_CEN), so they are run on a copy and the user's data are reloaded.
	// ------------------------------------------------------------------
	if "`netplot'`funnel'" != "" {
		tempfile orig
		qui save `"`orig'"', emptyok
		// netfunnel refers to one of its own variables by an abbreviation
		// (_rev), which fails under set varabbrev off: switch abbreviation on for the
		// graph commands only and restore the user's setting afterwards
		local vabbrev = c(varabbrev)
		set varabbrev on
		qui use `"`studyfile'"', clear
		keep `A' `C' `sES' `sSE'
		rename (`A' `C' `sES' `sSE') (treat1 treat2 ES seES)
		label variable treat1 "Active treatment"
		label variable treat2 "Control treatment"
		label variable ES     "Study effect size (treat1 vs treat2, analysis scale)"
		label variable seES   "Standard error of ES"
		local grc 0
		if "`netplot'" != "" {
			// networkplot draws each node label as a separate plot, so a single
			// mlabsize() cannot reach them all.  Its f9 option stores the full
			// graph command in global F9: draw it once with nodraw, enlarge the
			// node labels in the stored command and draw that.  (Versions of
			// networkplot without f9 fall back to the plain call.)
			// grey nodes, unless the user chose nodecolor()
			if !strpos(" " + lower(`"`netopts'"'), " nodec") {
				local netopts `"`netopts' nodecolor(gs9)"'
			}
			global F9
			capture networkplot treat1 treat2, `netopts' f9 nodraw
			if !_rc & `"$F9"' != "" {
				local nwcmd : subinstr global F9 "nodraw" "", all
				local nwcmd : subinstr local nwcmd "mlabcolor(black)" "mlabcolor(black) mlabsize(large)", all
				capture noisily `nwcmd' name(gpm_network, replace)
				local grc = _rc
			}
			else {
				capture noisily networkplot treat1 treat2, `netopts'
				local grc = _rc
				if !`grc' capture graph rename Graph gpm_network, replace
			}
			global F9
		}
		if "`funnel'" != "" & !`grc' {
			// netfunnel centres each study on its comparison's pooled effect.
			// Only the IVhet pooled effect is allowed: netfunnel's default
			// (fixed) centre is the inverse-variance weighted mean, which is the
			// IVhet point estimate.  Option random (DerSimonian-Laird) is refused.
			qui drop if missing(ES, seES)
			// netfunnel rounds the largest SE to the nearest 0.1 and uses it for
			// both the pseudo-95% limits and ylabel(0(0.5)max): when it rounds
			// down, the limits stop short of the least precise studies and the
			// y axis gets a single label.  Unless the user set them, give
			// y labels covering all studies and add full-length limits.
			qui summarize seES, meanonly
			local ytop = ceil(r(max) * 10 - 1e-9) / 10
			if `ytop' <= 0 local ytop = 0.1
			local ystep = cond(`ytop' <= 0.6, 0.1, cond(`ytop' <= 1.2, 0.2, 0.5))
			local xtop = 1.96 * `ytop'
			local fo = " " + lower(`"`funnelopts'"') + " "
			if !strpos(`"`fo'"', " ylab") {
				local funnelopts `"`funnelopts' ylabel(0(`ystep')`ytop', labsize(large))"'
			}
			if !strpos(`"`fo'"', " xlab") {
				local funnelopts `"`funnelopts' xlabel(, labsize(large))"'
			}
			if !strpos(`"`fo'"', " xtit") {
				local xt = cond(`expo', "Log effect size", "Effect size") + ///
					" centred at comparison-specific pooled effect"
				local funnelopts `"`funnelopts' xtitle(`"`xt'"', size(large))"'
			}
			if !strpos(`"`fo'"', " ytit") {
				local funnelopts `"`funnelopts' ytitle(`"Standard error of effect size"', size(large))"'
			}
			if !strpos(`"`fo'"', " noci") & !strpos(`"`fo'"', " add") {
				// with bycomparison, netfunnel asks for a 6-column legend; in
				// schemes that put legends at the right (e.g. stcolor, Stata 18)
				// it squeezes the plot to a sliver, so put it below in 3 columns
				local lgd
				if strpos(`"`fo'"', " bycomp") local lgd "legend(position(6) cols(3) size(medium))"
				local funnelopts `"`funnelopts' addplot(function y = abs(x/1.96), range(-`xtop' `xtop') lcolor(black) lpattern(dash) `lgd')"'
			}
			// larger dots: netfunnel applies scatteroptions() only to its last
			// scatter plot, so with bycomparison the other comparisons' markers
			// are enlarged afterwards with gr_edit
			local userscat = strpos(" " + lower(`"`funnelopts'"'), " scat")
			if !`userscat' local funnelopts `"`funnelopts' scatteroptions(msize(large))"'
			capture noisily netfunnel ES seES treat1 treat2, `funnelopts'
			local grc = _rc
			if !`grc' & !`userscat' {
				qui levelsof treat1, local(l1)
				qui levelsof treat2, local(l2)
				local ncmp = `: word count `l1'' * `: word count `l2''
				forvalues p = 1/`ncmp' {
					capture gr_edit plotregion1.plot`p'.style.editstyle marker(size(large)) editcopy
				}
			}
			if !`grc' capture graph rename Graph gpm_funnel, replace
		}
		qui use `"`orig'"', clear
		set varabbrev `vabbrev'
		if `grc' {
			di as err "the graph command above failed; the GPM results are not affected"
			exit `grc'
		}
	}

	// ------------------------------------------------------------------
	// Returned results
	// ------------------------------------------------------------------
	return scalar H          = scalar(`Hval')
	return scalar N_treat    = `ntr'
	return scalar N_direct   = `ncomp'
	return scalar N_indirect = `nind'
	return scalar N_extended = `next'
	return scalar level      = `level'
	return scalar eform      = `expo'
	return scalar metaxl     = `byval'
	return local  reference  `"`reference'"'
	return local  treatments `"`treats'"'
	return local  measure    `"`measure'"'
	return local  model      `"`mtxt'"'
	return local  cmd        "gpm"
	return matrix result = `MR'
	if `nind' return matrix indirect = `MI'
	return matrix direct = `MD'
end

program define _gpm_chkopts
	version 14.0
	syntax [, PRoportion BY(string) CUMULative INFluence LEAVEoneout CLEAR * ]
	foreach o in proportion by cumulative influence leaveoneout clear {
		if `"``o''"' != "" {
			di as err "option {bf:`o'} is not allowed with gpm"
			if "`o'" == "proportion" di as err "(single-arm data cannot be used in indirect comparisons)"
			exit 198
		}
	}
end


// ======================================================================
// Mata: GPM algorithm, a line-by-line port of MetaXL TmetamultiNW /
// MANetwork (MAmainUnit.pas, MetaXL 5.3).  Note: no backtick, single
// quote or dollar characters may appear in this block (ado-file macro
// expansion); they are produced with char() where needed.
// ======================================================================
version 14.0
mata:
mata set matastrict on

// any row of S (cols: name, active, control) with active==A and control==C?
real scalar gpm_has(string matrix S, string scalar A, string scalar C)
{
	if (rows(S) == 0) return(0)
	return(sum((S[., 2] :== A) :& (S[., 3] :== C)) > 0)
}

real scalar gpm_pos(string colvector v, string scalar s)
{
	real scalar i
	for (i = 1; i <= rows(v); i++) {
		if (v[i] == s) return(i)
	}
	return(0)
}

string colvector gpm_drop(string colvector v, real scalar t)
{
	// dropping the only element: select() on a 1 x 1 vector returns a
	// 0 x 0 matrix, not a column vector, so return an empty column
	if (rows(v) <= 1) return(J(0, 1, ""))
	return(select(v, (1::rows(v)) :!= t))
}

string scalar gpm_strtype(string colvector s)
{
	real scalar L
	L = (rows(s) ? max(strlen(s)) : 1)
	if (L < 1) L = 1
	if (L > 2045) return("strL")
	return("str" + strofreal(L))
}

// TmetamultiNW.newind: may an indirect A vs C from parents id1, id2 be added?
// ID cols: 1 es, 2 se, 3 id, 4 parent1, 5 parent2, 6 extended
real scalar gpm_newind(string matrix IS, real matrix ID, string scalar A,
	string scalar C, real scalar id1, real scalar id2, real scalar halfn)
{
	real scalar i, numt, ok, p1, p2

	numt = 0
	for (i = 1; i <= rows(IS); i++) {
		if (IS[i, 2] == A & IS[i, 3] == C) numt = i
	}
	ok = 1
	if (numt) {
		p1 = ID[numt, 4]
		p2 = ID[numt, 5]
		ok = !((id1 == p1 & id2 == p2) | (id2 == p1 & id1 == p2))
		if (ok) {
			// as in MetaXL (IDs start at 1, so the last direct input is exempt)
			if (id1 < halfn) ok = ok & !(id1 == p1 | id1 == p2)
			if (id2 < halfn) ok = ok & !(id2 == p1 | id2 == p2)
		}
	}
	return(ok)
}

// TmetamultiNW.dindmatch: add indirect estimate unless it duplicates one
// already found for the same treatment pair.  Default: a duplicate is one
// built from the same two source estimates.  byval = 1 (option metaxl):
// MetaXL rule, a duplicate is one with an identical point estimate, which
// also discards distinct paths that happen to give the same value (the
// result then depends on the order of the data).
void gpm_dind(string matrix IS, real matrix ID, real scalar nextid,
	string scalar A, string scalar C, real scalar es, real scalar se,
	real scalar id1, real scalar id2, real scalar ext, real scalar byval)
{
	real scalar i
	string scalar nm

	for (i = 1; i <= rows(IS); i++) {
		if (IS[i, 2] == A & IS[i, 3] == C) {
			if (byval) {
				if (ID[i, 1] == es) return
			}
			else if ((ID[i, 4] == id1 & ID[i, 5] == id2) |
				(ID[i, 4] == id2 & ID[i, 5] == id1)) return
		}
	}
	nm = "Indirect " + A + " vs " + C
	if (ext) nm = "Extended " + nm
	IS = IS \ (nm, A, C)
	ID = ID \ (es, se, nextid, id1, id2, ext)
	nextid = nextid + 1
}

// MANetwork: returns 0 if OK, 1 if unattached nodes
real scalar gpm_core(string colvector nm, string colvector a, string colvector c,
	real colvector es, real colvector se, string scalar ref,
	string colvector tl, string matrix IS, real matrix ID,
	string matrix RS, real matrix RD, real scalar H, string colvector un,
	real scalar byval)
{
	real scalar n, i, j, t, dn, nextid, ntr, before, m, sumn, singles, sumQ
	real scalar W, mu, Q, t2
	string matrix DS
	string colvector chains
	string scalar src
	real matrix DD
	real colvector ee, ss, ii, w

	n = rows(es)
	un = J(0, 1, "")
	tl = ref
	for (i = 1; i <= n; i++) {
		if (!anyof(tl, a[i])) tl = tl \ a[i]
		if (!anyof(tl, c[i])) tl = tl \ c[i]
	}
	ntr = rows(tl) - 1

	// direct inputs followed by their reversed copies (same IDs)
	DS = (nm, a, c) \ (("Reverse " :+ c :+ " vs " :+ a), c, a)
	DD = (es, se, (1::n)) \ (-es, se, (1::n))
	dn = 2 * n
	IS = J(0, 3, "")
	ID = J(0, 6, .)
	nextid = n + 1

	// indirects on inputs with shared controls
	for (i = 1; i <= dn; i++) {
		for (j = i + 1; j <= dn; j++) {
			if (DS[j, 2] == ref & DS[i, 3] == DS[j, 3] & DS[i, 2] != DS[j, 2]) {
				if (gpm_newind(IS, ID, DS[i, 2], DS[j, 2], DD[i, 3], DD[j, 3], n)) {
					gpm_dind(IS, ID, nextid, DS[i, 2], DS[j, 2], DD[i, 1] - DD[j, 1],
						sqrt(DD[i, 2]^2 + DD[j, 2]^2), DD[i, 3], DD[j, 3], 0, byval)
				}
			}
		}
	}
	// indirects on inputs with shared actives
	for (i = 1; i <= dn; i++) {
		for (j = 1; j <= dn; j++) {
			if (DS[i, 3] != DS[j, 3] & DS[i, 2] == DS[j, 2] & DS[i, 3] == ref) {
				if (gpm_newind(IS, ID, DS[j, 3], DS[i, 3], DD[j, 3], DD[i, 3], n)) {
					gpm_dind(IS, ID, nextid, DS[j, 3], DS[i, 3], DD[i, 1] - DD[j, 1],
						sqrt(DD[j, 2]^2 + DD[i, 2]^2), DD[j, 3], DD[i, 3], 0, byval)
				}
			}
		}
	}

	// orphans: treatments with no direct or indirect estimate vs the reference
	chains = J(0, 1, "")
	for (t = 2; t <= rows(tl); t++) {
		if (!gpm_has(DS, tl[t], ref) & !gpm_has(IS, tl[t], ref)) chains = chains \ tl[t]
	}
	while (rows(chains) > 0) {
		before = rows(IS)
		for (i = 1; i <= before; i++) {
			for (j = 1; j <= dn; j++) {
				if (IS[i, 3] != DS[j, 3] & IS[i, 2] == DS[j, 2] & IS[i, 3] == ref) {
					for (t = 1; t <= rows(chains); t++) {
						if (DS[j, 3] == chains[t]) {
							gpm_dind(IS, ID, nextid, DS[j, 3], IS[i, 3], ID[i, 1] - DD[j, 1],
								sqrt(DD[j, 2]^2 + ID[i, 2]^2), DD[j, 3], ID[i, 3], 1, byval)
							chains = gpm_drop(chains, t)
							break
						}
					}
				}
			}
		}
		if (rows(IS) == before) break
	}
	if (rows(chains) > 0) {
		// treatments with no path to the reference (unattached nodes)
		un = chains
		return(1)
	}

	// network estimates: IVhet pooling of all direct and indirect estimates
	RS = J(ntr, 2, "")
	RD = J(ntr, 4, .)
	sumn = 0
	singles = 0
	sumQ = 0
	for (t = 1; t <= ntr; t++) {
		ee = J(0, 1, .)
		ss = J(0, 1, .)
		ii = J(0, 1, .)
		for (i = 1; i <= dn; i++) {
			if (DS[i, 2] == tl[t + 1] & DS[i, 3] == ref) {
				ee = ee \ DD[i, 1]
				ss = ss \ DD[i, 2]
				ii = ii \ DD[i, 3]
			}
		}
		for (i = 1; i <= rows(IS); i++) {
			if (IS[i, 2] == tl[t + 1] & IS[i, 3] == ref) {
				ee = ee \ ID[i, 1]
				ss = ss \ ID[i, 2]
				ii = ii \ ID[i, 3]
			}
		}
		m = rows(ee)
		RS[t, 1] = tl[t + 1]
		if (m == 1) {
			RD[t, .] = (ee[1], ss[1], 1, 1)
			singles = singles + 1
			sumn = sumn + 1
		}
		else if (m > 1) {
			w = 1 :/ (ss :^ 2)
			W = sum(w)
			mu = sum(ee :* w) / W
			Q = sum(w :* (ee :- mu) :^ 2)
			t2 = ((Q < m - 1) ? 0 : (Q - (m - 1)) / (W - sum(w :^ 2) / W))
			RD[t, .] = (mu, sqrt(sum((ss :^ 2 :+ t2) :* (w :/ W) :^ 2)), m, Q)
			sumn = sumn + m
		}
		if (m > 0) {
			src = strofreal(ii[1])
			for (i = 2; i <= m; i++) src = src + ", " + strofreal(ii[i])
			RS[t, 2] = src
			if (m > 1) sumQ = sumQ + RD[t, 4]
		}
	}
	// network consistency H as published (Doi & Barendregt 2018) and as in
	// the MetaXL User Guide: sqrt(max[max(1, N-1), sum Q_j] / (N - k + s)),
	// N = number of pooled data points, k = number of final estimates,
	// s = number of single data-point estimates.  (The MetaXL 5.3 source
	// applies the max per final estimate instead; that gives 1.095 rather
	// than the published 1.109 for the OralGlucoseNetwork example.)
	H = sqrt(max((1, sumn - 1, sumQ)) / (sumn - ntr + singles))
	return(0)
}

void gpm_main(string scalar avar, string scalar cvar, string scalar esvar,
	string scalar sevar, string scalar kvar, string scalar ref, string scalar Hname,
	real scalar byval)
{
	string colvector a, c, nm, tl, lab, act, ctl, srcs, un
	string matrix IS, RS
	real colvector es, se, k, sec, idv, esv, sev, kv, qv, ext
	real matrix ID, RD
	real scalar H, rc, n, nI, ntr, N

	a  = st_sdata(., avar)
	c  = st_sdata(., cvar)
	es = st_data(., esvar)
	se = st_data(., sevar)
	k  = st_data(., kvar)
	n  = rows(es)
	nm = a :+ " vs " :+ c

	rc = gpm_core(nm, a, c, es, se, ref, tl, IS, ID, RS, RD, H, un, byval)
	st_local("gpm_rc", strofreal(rc))
	if (rc) {
		st_local("gpm_unatt", invtokens(rowshape(un, 1), ", "))
		st_local("gpm_nunatt", strofreal(rows(un)))
		return
	}
	st_numscalar(Hname, H)

	nI  = rows(ID)
	ntr = rows(RD)
	N   = n + nI + ntr

	sec  = J(n, 1, 1) \ J(nI, 1, 2) \ J(ntr, 1, 3)
	idv  = (1::n) \ ID[., 3] \ J(ntr, 1, .)
	lab  = nm \ IS[., 1] \ RS[., 1]
	act  = a \ IS[., 2] \ RS[., 1]
	ctl  = c \ IS[., 3] \ J(ntr, 1, ref)
	esv  = es \ ID[., 1] \ RD[., 1]
	sev  = se \ ID[., 2] \ RD[., 2]
	kv   = k \ J(nI, 1, .) \ RD[., 3]
	qv   = J(n + nI, 1, .) \ (RD[., 4] :/ (RD[., 3] :> 1))
	srcs = J(n, 1, "") \ (strofreal(ID[., 4]) :+ ", " :+ strofreal(ID[., 5])) \ RS[., 2]
	ext  = J(n, 1, 0) \ ID[., 6] \ J(ntr, 1, 0)

	stata("clear")
	st_addobs(N)
	(void) st_addvar("byte",   "section")
	(void) st_addvar("long",   "id")
	(void) st_addvar(gpm_strtype(lab),  "label")
	(void) st_addvar(gpm_strtype(act),  "active")
	(void) st_addvar(gpm_strtype(ctl),  "control")
	(void) st_addvar("double", "es")
	(void) st_addvar("double", "se")
	(void) st_addvar("double", "k")
	(void) st_addvar("double", "Q")
	(void) st_addvar(gpm_strtype(srcs), "sources")
	(void) st_addvar("byte",   "extended")
	st_store(.,  "section",  sec)
	st_store(.,  "id",       idv)
	st_sstore(., "label",    lab)
	st_sstore(., "active",   act)
	st_sstore(., "control",  ctl)
	st_store(.,  "es",       esv)
	st_store(.,  "se",       sev)
	st_store(.,  "k",        kv)
	st_store(.,  "Q",        qv)
	st_sstore(., "sources",  srcs)
	st_store(.,  "extended", ext)
}

end
