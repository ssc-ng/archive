*! version 0.2.0  02dec2026  Marco Ranaldi
*! Income-factor concentration (IFC) index, Ranaldi (2022, Review of Income and Wealth 68: 139-160)
program define ifc, rclass byable(recall) sortpreserve
	version 16

	syntax varlist(min=2 max=2 numeric) [if] [in]                       ///
		[aweight fweight pweight iweight]                               ///
		[, Rank(varname numeric) NEGative(string) CURves(name)          ///
		   REPLACE GRaph *]

	if `"`options'"' != "" & "`graph'" == "" {
		di as err `"option(s) `options' not allowed"'
		exit 198
	}
	if "`graph'" != "" & _by() {
		di as err "option graph may not be combined with by"
		exit 190
	}
	if "`curves'" != "" & _by() {
		di as err "option curves() may not be combined with by"
		exit 190
	}

	* ---- negative values policy ----
	if "`negative'" == "" local negative drop
	if !inlist("`negative'", "drop", "zero", "error") {
		di as err "negative() must be drop, zero, or error"
		exit 198
	}

	marksample touse
	if "`rank'" != "" markout `touse' `rank'

	gettoken v1 v2 : varlist
	local v2 = trim("`v2'")

	tempvar w x1 x2 r neg
	if "`weight'" == "" quietly generate double `w' = 1 if `touse'
	else quietly generate double `w' `exp' if `touse'
	markout `touse' `w'

	quietly count if `touse' & `w' < 0
	if r(N) {
		di as err "negative weights not allowed"
		exit 402
	}

	quietly generate byte `neg' = (`v1' < 0 | `v2' < 0) if `touse'
	quietly summarize `w' if `touse', meanonly
	local wall = r(sum)
	quietly summarize `w' if `touse' & `neg', meanonly
	local Nneg  = r(N)
	local wneg  = cond(r(N), r(sum), 0)
	local negsh = cond(`wall' > 0, `wneg'/`wall', 0)

	if `Nneg' & "`negative'" == "error" {
		di as err "`v1' and `v2' must be nonnegative;"
		di as err "`Nneg' observations have a negative component"
		exit 459
	}
	if "`negative'" == "drop" quietly replace `touse' = 0 if `neg' == 1

	if "`negative'" == "zero" {
		quietly generate double `x1' = max(`v1', 0) if `touse'
		quietly generate double `x2' = max(`v2', 0) if `touse'
	}
	else {
		quietly generate double `x1' = `v1' if `touse'
		quietly generate double `x2' = `v2' if `touse'
	}

	quietly count if `touse'
	if r(N) == 0 error 2000
	local N = r(N)

	if "`rank'" == "" quietly generate double `r' = `x1' + `x2' if `touse'
	else              quietly generate double `r' = `rank'      if `touse'

	* ---- computation ----
	local keep = ("`curves'" != "" | "`graph'" != "")
	local savecurves = ("`curves'" != "")
	tempname res
	mata: _ifc_compute("`x1'", "`x2'", "`w'", "`r'", "`touse'", "`res'", `keep')

	local ifc   = `res'[1,1]
	local gini  = `res'[1,2]
	local mu1   = `res'[1,3]
	local mu2   = `res'[1,4]
	local s1    = `res'[1,5]
	local A     = `res'[1,6]
	local B     = `res'[1,7]
	local nrank = `res'[1,8]
	local sumw  = `res'[1,9]
	local top   = `res'[1,10]

	* ---- curves and graph ----
	if `keep' {
		if "`curves'" == "" tempname curves
		else if "`replace'" != "" capture frame drop `curves'
		else {
			capture confirm frame `curves'
			if !_rc {
				di as err "frame `curves' already exists; specify replace"
				exit 110
			}
		}
		local ifcfmt : display %5.3f `ifc'
		frame create `curves'
		frame `curves' {
			mata: _ifc_curves_store()
			label variable p       "Cumulative population share"
			label variable L_total "Concentration curve of total income"
			label variable L_1     "Concentration curve of `v1'"
			label variable L_2     "Concentration curve of `v2'"
			label variable L_zero  "Zero-concentration curve of `v1'"
			label variable L_max   "Maximum-concentration curve of `v1'"
			if "`graph'" != "" {
				twoway (line L_max  p, lcolor(gs9)  lpattern(dash))           ///
				       (line L_zero p, lcolor(gs6)  lpattern(shortdash))      ///
				       (line L_1    p, lcolor(black) lpattern(solid)),        ///
				       legend(order(3 "Concentration curve" 2                 ///
				         "Zero-concentration curve" 1                         ///
				         "Maximum-concentration curve") cols(1) ring(0)       ///
				         position(11))                                        ///
				       xtitle("Cumulative population share")                  ///
				       ytitle("Cumulative share of total income")            ///
				       xlabel(0(.2)1) note("Factor: `v1'. IFC = `ifcfmt'")    ///
				       `options'
			}
		}
	}

	* ---- display ----
	if "`rank'" == "" {
		local rlab "total income (`v1' + `v2')"
		local glab "Gini of total income"
		local title "Income-factor concentration (IFC) index"
	}
	else {
		local rlab "`rank'"
		local glab "Concentration coeff. of total"
		local title "Pseudo income-factor concentration index"
	}
	di
	di as txt "`title'" _col(52) "Number of obs   = " as res %10.0fc `N'
	if "`weight'" != "" di as txt _col(52) "Sum of weights  = " as res %10.0gc `sumw'
	di as txt _col(52) "Distinct ranks  = " as res %10.0fc `nrank'
	di as txt "Factor 1: " as res "`v1'" as txt "   Factor 2: " as res "`v2'"
	di as txt "Ranking:  " as res "`rlab'"
	di as txt "{hline 46}"
	di as txt %-32s "Share of factor 1" " {c |} " as res %10.4f `s1'
	di as txt %-32s "IFC index" " {c |} " as res %10.4f `ifc'
	di as txt %-32s "`glab'" " {c |} " as res %10.4f `gini'
	di as txt %-32s "Area under conc. curve, factor 1" " {c |} " as res %10.4f `mu1'
	di as txt %-32s "Area under conc. curve, factor 2" " {c |} " as res %10.4f `mu2'
	di as txt "{hline 46}"
	if `top' di as txt "Note: factor 1 lies mainly at the top of the ranking."
	else     di as txt "Note: factor 1 lies mainly at the bottom of the ranking."
	if `Nneg' {
		local what = cond("`negative'" == "drop", "excluded", "set to zero")
		local pct : display %4.1f 100*`negsh'
		di as txt "Note: `Nneg' obs. with negative values `what' (" trim("`pct'") ///
			"% of weighted pop.)."
	}

	* ---- stored results ----
	return scalar N      = `N'
	return scalar sum_w  = `sumw'
	return scalar N_rank = `nrank'
	return scalar N_neg  = `Nneg'
	return scalar negshare = `negsh'
	return scalar share1 = `s1'
	return scalar ifc    = `ifc'
	return scalar gini   = `gini'
	return scalar mu1    = `mu1'
	return scalar mu2    = `mu2'
	return scalar A      = `A'
	return scalar B      = `B'
	return scalar top    = `top'
	return local  var1   "`v1'"
	return local  var2   "`v2'"
	return local  rank   "`rank'"
	return local  negative "`negative'"
	return local  wtype  "`weight'"
	return local  wexp   "`exp'"
	if `savecurves' return local curves "`curves'"
end

version 16
mata:
mata set matastrict on

// exact integral, over a segment of width dp, of min(L, c) where L is linear from a0 to a1
real scalar _ifc_segmin(real scalar a0, real scalar a1, real scalar c, real scalar dp)
{
	real scalar t
	if (a0 <= c & a1 <= c) return(0.5*(a0 + a1)*dp)
	if (a0 >= c & a1 >= c) return(c*dp)
	t = (c - a0)/(a1 - a0)
	if (a0 < c) return(0.5*(a0 + c)*t*dp + c*(1 - t)*dp)
	return(c*t*dp + 0.5*(c + a1)*(1 - t)*dp)
}

void _ifc_compute(string scalar v1, string scalar v2, string scalar wv,
                  string scalar rv, string scalar touse, string scalar res,
                  real scalar keep)
{
	real matrix    X, info, S, C
	real colvector W, Y, Y1, Y2, p, Ly, L1, L2, dp
	real scalar    G, k, sw, sy, pi, om, Ay, A1, A2, Az, Amin, Amax, top, B, c, t
	pointer(real matrix) scalar pc

	st_view(X = ., ., (rv, wv, v1, v2), touse)
	X = sort(X, 1)
	info = panelsetup(X, 1)          // blocks of tied ranking values
	G = rows(info)

	W = Y1 = Y2 = J(G, 1, .)
	for (k = 1; k <= G; k++) {
		S = panelsubmatrix(X, k, info)
		W[k]  = quadsum(S[., 2])
		Y1[k] = quadsum(S[., 2]:*S[., 3])
		Y2[k] = quadsum(S[., 2]:*S[., 4])
	}
	Y  = Y1 + Y2
	sw = quadsum(W)
	sy = quadsum(Y)
	if (sw <= 0) _error(2000, "sum of weights is zero")
	if (sy <= 0) _error(459, "total income sums to zero")
	pi = quadsum(Y1)/sy
	om = 1 - pi
	if (pi <= 0 | om <= 0) _error(459, "one of the two factors sums to zero")

	// curves evaluated at the end of each block, starting from the origin;
	// linear within blocks
	p  = 0 \ quadrunningsum(W)/sw
	Ly = 0 \ quadrunningsum(Y)/sy
	L1 = 0 \ quadrunningsum(Y1)/sy
	L2 = 0 \ quadrunningsum(Y2)/sy
	dp = p[|2 \ G+1|] - p[|1 \ G|]

	Ay = quadsum(0.5*(Ly[|1 \ G|] + Ly[|2 \ G+1|]):*dp)
	A1 = quadsum(0.5*(L1[|1 \ G|] + L1[|2 \ G+1|]):*dp)
	A2 = quadsum(0.5*(L2[|1 \ G|] + L2[|2 \ G+1|]):*dp)
	Az = pi*Ay                        // area under the zero-concentration curve

	top = (Az >= A1)                  // factor 1 mainly at the top
	c   = (top ? om : pi)             // level at which the maximum curve kinks
	Amin = 0
	for (k = 1; k <= G; k++) Amin = Amin + _ifc_segmin(Ly[k], Ly[k+1], c, dp[k])
	// top:    L_m(p) = max(0, L(p) - omega) = L(p) - min(L(p), omega)
	// bottom: L_M(p) = min(L(p), pi)
	Amax = (top ? Ay - Amin : Amin)
	B = abs(Az - Amax)

	st_matrix(res, ((Az - A1)/B, 1 - 2*Ay, A1/pi, A2/om, pi, Az - A1, B, G, sw, top))

	if (keep) {
		// curve points: p, L_total, L_1, L_2, plus the kink of the maximum curve
		C = (p, Ly, L1, L2)
		for (k = 1; k <= G; k++) {
			if ((Ly[k] < c & Ly[k+1] > c) | (Ly[k] > c & Ly[k+1] < c)) {
				t = (c - Ly[k])/(Ly[k+1] - Ly[k])
				C = C \ (C[k, .] + t*(C[k+1, .] - C[k, .]))
			}
		}
		C = sort(C, (1, 2))
		C = C, pi*C[., 2], (top ? C[., 2] - rowmin((C[., 2], J(rows(C), 1, om))) :
		                          rowmin((C[., 2], J(rows(C), 1, pi))))
		if ((pc = findexternal("_ifc_curves")) == NULL) pc = crexternal("_ifc_curves")
		*pc = C
	}
}

void _ifc_curves_store()
{
	pointer(real matrix) scalar pc
	pc = findexternal("_ifc_curves")
	st_addobs(rows(*pc))
	st_store(., st_addvar("double", ("p", "L_total", "L_1", "L_2", "L_zero", "L_max")), *pc)
	rmexternal("_ifc_curves")
}
end
