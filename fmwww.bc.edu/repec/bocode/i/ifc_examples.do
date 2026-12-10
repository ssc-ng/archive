* ifc_examples.do -- reproduces every example in the Stata Journal article
* "ifc: Measuring compositional inequality in Stata".
* Requires ifc.ado and ifc_example.dta in the current directory or on the
* adopath, sgini (ssc install sgini) for example 3b, and sjlog (from the
* sjlatex package) to write the .log.tex files.
version 16
clear all
set more off
set linesize 80
set scheme sj
capture log close _all
* With global IFC_SJ = 1 the examples are written to .log.tex files with sjlog
* (for the article); otherwise everything goes to ifc_examples.log.
capture program drop exlog
program define exlog
	if "$IFC_SJ" == "1" sjlog `0'
end
if "$IFC_SJ" != "1" log using ifc_examples.log, text replace name(main)

* ---- Figure 1: the curves behind the index (stylized) ----------------------
* Lorenz curve L(p) = p^3, capital share pi = 0.3, capital concentration
* curve C(p) = p^6 (capital mainly at the top)
local pi = 0.3
twoway (function y = x^3, range(0 1) lcolor(gs12) lpattern(solid))       ///
       (function y = `pi'*x^3, range(0 1) lcolor(gs6) lpattern(shortdash)) ///
       (function y = `pi'*x^6, range(0 1) lcolor(black) lpattern(solid))  ///
       (function y = max(0, x^3 - (1-`pi')), range(0 1) lcolor(gs9)      ///
           lpattern(dash)),                                               ///
       legend(order(1 "Lorenz curve L(p)"                                  ///
                    2 "Zero-concentration curve {&pi}L(p)"                 ///
                    3 "Concentration curve of capital"                     ///
                    4 "Maximum-concentration curve")                       ///
              cols(1) ring(0) position(11) size(small))                    ///
       xtitle("Cumulative population share, p")                           ///
       ytitle("Cumulative share of total income")                         ///
       xlabel(0(.2)1) ylabel(0(.2)1) xsize(5) ysize(4.2) name(gt, replace)
graph export fig_theory.pdf, replace
graph export fig_theory.eps, replace

* ---- Example 1: a two-person economy --------------------------------------
exlog using ex_toy, replace
clear
input cap lab w
0 1 9
9 0 1
end
ifc cap lab [fw = w]
expand w
ifc cap lab
exlog close, replace

* ---- Example 2: the synthetic data -----------------------------------------
exlog using ex_describe, replace
use ifc_example, clear
describe, short
tabulate country stratum
exlog close, replace

* ---- Example 3: the IFC index for one country -----------------------------
exlog using ex_basic, replace
use ifc_example, clear
ifc capinc labinc [pw = weight] if country == 1
exlog close, replace

* ---- Example 3b: the numerator from concentration coefficients -------------
exlog using ex_sgini, replace
generate double tot = capinc + labinc if capinc >= 0 & labinc >= 0
sgini capinc labinc [aw = weight] if country == 1, sortvar(tot)
matrix G = r(coeffs)
quietly ifc capinc labinc [aw = weight] if country == 1
scalar sh1 = r(share1)
display "A from ifc:   " %8.6f r(A)
display "A from sgini: " %8.6f sh1*(1 - sh1)/2*(G[1,1] - G[1,2])
display "B from ifc:   " %8.6f r(B)
exlog close, replace
drop tot

* ---- Example 4: comparing countries ---------------------------------------
exlog using ex_by, replace
by country, sort: ifc capinc labinc [pw = weight]
exlog close, replace

* ---- Example 5: why the weights matter ------------------------------------
exlog using ex_weights, replace
quietly ifc capinc labinc [pw = weight] if country == 1
display "weighted:   IFC = " %6.4f r(ifc) "   Gini = " %6.4f r(gini)
quietly ifc capinc labinc if country == 1
display "unweighted: IFC = " %6.4f r(ifc) "   Gini = " %6.4f r(gini)
exlog close, replace

* ---- Example 6: negative values -------------------------------------------
exlog using ex_negative, replace
count if capinc < 0 | labinc < 0
quietly ifc capinc labinc [pw = weight] if country == 1
display "negative(drop): IFC = " %6.4f r(ifc) "  N = " r(N)
quietly ifc capinc labinc [pw = weight] if country == 1, negative(zero)
display "negative(zero): IFC = " %6.4f r(ifc) "  N = " r(N)
capture noisily ifc capinc labinc [pw = weight], negative(error)
exlog close, replace

* ---- Example 7: pseudo-IFC, ranking by wealth -----------------------------
exlog using ex_pseudo, replace
ifc capinc labinc [pw = weight] if country == 1, rank(wealth)
exlog close, replace

* ---- Example 8: curves and graphs -----------------------------------------
exlog using ex_curves, replace
ifc capinc labinc [pw = weight] if country == 1, curves(cl) replace
frame cl: describe, short
frame cl: list in 1/5, abbreviate(8)
exlog close, replace

quietly ifc capinc labinc [pw = weight] if country == 1, graph ///
	title("Classical") name(g1, replace)
quietly ifc capinc labinc [pw = weight] if country == 2, graph ///
	title("Mixed") name(g2, replace)
graph combine g1 g2, ycommon xsize(6.5) ysize(3.2) name(gc, replace)
graph export fig_curves.pdf, replace
graph export fig_curves.eps, replace

* ---- Example 9: bootstrap confidence intervals ----------------------------
exlog using ex_boot, replace
program define ifcdiff, rclass
	quietly ifc capinc labinc [pw = weight] if country == 1
	local i1 = r(ifc)
	quietly ifc capinc labinc [pw = weight] if country == 2
	local i2 = r(ifc)
	return scalar ifc1 = `i1'
	return scalar ifc2 = `i2'
	return scalar diff = `i1' - `i2'
end
bootstrap ifc1 = r(ifc1) ifc2 = r(ifc2) diff = r(diff), reps(500) ///
	seed(20261202) strata(country stratum) nodots: ifcdiff
estat bootstrap, percentile
exlog close, replace

if "$IFC_SJ" != "1" log close main
