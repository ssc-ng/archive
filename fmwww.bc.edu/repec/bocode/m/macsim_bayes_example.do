* bayes_example.do
* Bayesian estimation with macsim, for one country (time series) and for many countries (panel).
* Runs offline with the data installed with macsim (nigeria_macro.dta and weo_panel.dta).
*
*   Time series (Nigeria)
*   1. macsim breg: Normal priors on coefficients; no prior reproduces OLS
*   2. Gibbs sampler; a small Bayesian model solved to 2031 with Bayesian fan charts
*   3. Stata's bayes: regress imported with macsim estimates
*   4. macsim bvar: Minnesota-prior VAR, the effect of the prior, impulse responses, forecast
*   Panel (20 African countries)
*   5. empirical Bayes (method(ebayes)) against mean group: shrinkage of country coefficients
*   6. a Bayesian growth equation for every country, solved with fan charts by country
*   7. a BVAR for every country: impulse responses compared across countries
* Graphs are named g_*; display one with  graph display g_ts_fan

clear all
set more off
version 15

* ==================================================================
* TIME SERIES: NIGERIA
* ==================================================================
findfile nigeria_macro.dta
use `"`r(fn)'"', clear
tsset year
local est if inrange(year, 1983, 2024)
label variable pie "CPI inflation (%)"

* ------------------------------------------------------------------
* 1. Bayesian regression: without a prior the posterior mean is OLS
* ------------------------------------------------------------------
macsim create ngabayes
macsim breg D.lgdp LD.lgdp D.lpoil `est', noimport
matrix B_bayes = e(b)
regress D.lgdp LD.lgdp D.lpoil `est'
matrix B_ols = e(b)
matrix list B_bayes
matrix list B_ols

* with priors: growth persistence around 0.3, oil-price effect around 0.05
macsim breg D.lgdp LD.lgdp D.lpoil `est', prior(LD.lgdp 0.3 0.15 D.lpoil 0.05 0.05) label(growth)

* ------------------------------------------------------------------
* 2. Gibbs sampler for the inflation equation; model solved with Bayesian fan charts
* ------------------------------------------------------------------
macsim breg pie L.pie D.lgdp `est', prior(L.pie 0.6 0.1) draws(5000) burnin(1000) rseed(2026) label(infl)
macsim id gdp = exp(lgdp)
macsim describe
macsim addfactor, hend(2024) rule(decay) rho(0.7)
macsim scenario base
macsim solve, scenario(base) begin(2025) end(2031)
* coefficients drawn from their posterior distribution, together with residual shocks
macsim stochastic, scenario(base) reps(500) begin(2025) end(2031) hbegin(1985) hend(2024) ///
    coefficients seed(2026) level(90) replace
macsim graph gdp, scenarios(base) actual begin(2005) title("Real GDP") name(g_ts_gdp, replace) nodraw
macsim graph pie, scenarios(base) actual begin(2005) title("Inflation (%)") name(g_ts_pie, replace) nodraw
graph combine g_ts_gdp g_ts_pie, cols(2) title("Nigeria, Bayesian model: projections with 90% bands") ///
    name(g_ts_fan, replace)

* ------------------------------------------------------------------
* 3. Stata's own Bayesian estimation, imported at the posterior means
* ------------------------------------------------------------------
capture noisily {
    bayes, rseed(1) mcmcsize(5000) dots(1000): regress pie L.pie D.lgdp `est'
    macsim create ngastata
    macsim estimates, bmatrix(e(mean)) label(infl_bayes)
    macsim describe
}
if _rc di as txt "(bayes: regress skipped)"

* ------------------------------------------------------------------
* 4. Bayesian VAR with the Minnesota prior: growth and inflation, oil price exogenous
* ------------------------------------------------------------------
gen double dlgdp = 100*D.lgdp
label variable dlgdp "real GDP growth (%)"
local vs if inrange(year, 1985, 2024)

* how the prior changes the estimates: loose (close to var), medium, tight
foreach tg in 10 0.2 0.05 {
    local nm = subinstr("`tg'", ".", "", .)
    macsim create bv`nm'
    macsim bvar dlgdp pie `vs', lags(2) tightness(`tg') whitenoise exog(D.lpoil) cholesky
    macsim multiplier, shock(shk_dlgdp) transient begin(2000) end(2012) vars(dlgdp pie)
    matrix IRF_`nm' = r(M)
}
var dlgdp pie `vs', lags(1/2) exog(D.lpoil)

preserve
clear
foreach nm in 10 02 005 {
    svmat double IRF_`nm', names(t`nm'_)
}
gen h = _n - 1
twoway (line t10_2 h, lcolor(gs8)) (line t02_2 h, lcolor(navy) lwidth(medthick)) ///
       (line t005_2 h, lcolor(cranberry) lpattern(dash)), ///
    legend(order(1 "loose prior (10)" 2 "tightness 0.2" 3 "tight prior (0.05)") rows(1) size(small)) ///
    yline(0, lcolor(gs10)) xtitle("years after the shock") ytitle("inflation (pp)") ///
    title("Nigeria BVAR: inflation after a growth shock, three priors", size(medium)) name(g_bvar_prior, replace)
restore

* BVAR forecast to 2031 with Bayesian fan chart (tightness 0.2)
macsim create bvfc
macsim bvar dlgdp pie `vs', lags(2) tightness(0.2) whitenoise exog(D.lpoil)
macsim addfactor, hend(2024) rule(zero)
macsim scenario base
macsim solve, scenario(base) begin(2025) end(2031) replace
macsim stochastic, scenario(base) reps(500) begin(2025) end(2031) hbegin(1987) hend(2024) ///
    coefficients seed(7) level(90) replace
macsim graph dlgdp, scenarios(base) actual begin(2005) title("Nigeria: growth forecast from the BVAR, 90% band") ///
    name(g_bvar_fc, replace)

* ==================================================================
* PANEL: 20 AFRICAN COUNTRIES (WEO data installed with macsim)
* ==================================================================
local countries AGO BEN BWA CIV CMR COD EGY ETH GHA KEN MAR MOZ NAM NGA RWA SEN TUN UGA ZAF ZMB
macsim data get g pie poil, countries(`countries') years(1995:2031) nowdi clear
macsim xtcheck g pie poil, from(1997) to(2031) drop
gen double lpoil = ln(poil)
label variable g "real GDP growth (%)"
xtset cid year
local est if inrange(year, 2000, 2024)
quietly levelsof iso, local(kept) clean

* ------------------------------------------------------------------
* 5. Mean group against empirical Bayes: country coefficients shrunk toward the mean
* ------------------------------------------------------------------
macsim create pmg
macsim xt g L.g D.lpoil `est', method(mg) noimport
matrix BMG = e(b_i)
matrix IDS = e(ids)
macsim xt g L.g D.lpoil `est', method(ebayes) noimport
matrix BEB = e(b_i)
local ebmean = _b[L.g]
quietly levelsof cid, local(cids)
foreach i of local cids {
    local lab`i' : label (cid) `i'
}
preserve
clear
svmat double BMG, names(mg_)
svmat double BEB, names(eb_)
svmat double IDS, names(cid)
gen str3 iso = ""
forvalues r = 1/`=_N' {
    local i = cid1[`r']
    quietly replace iso = "`lab`i''" in `r'
}
label variable mg_1 "mean group (country OLS)"
label variable eb_1 "empirical Bayes"
graph dot (asis) mg_1 eb_1, over(iso, sort(2) label(labsize(vsmall))) ///
    marker(1, msymbol(Oh) mcolor(gs8)) marker(2, msymbol(D) mcolor(navy)) ///
    yline(`ebmean', lcolor(cranberry) lpattern(dash)) ///
    legend(order(1 "country OLS (mean group)" 2 "empirical Bayes") rows(1) size(small)) ///
    title("Growth persistence by country: shrinkage toward the panel mean", size(medium)) ///
    name(g_pan_shrink, replace)
restore

* ------------------------------------------------------------------
* 6. A Bayesian growth equation for every country, solved with fan charts
* ------------------------------------------------------------------
foreach c of local kept {
    capture erase pbayes_`c'.mdl
}
macsim panel, stub(pbayes) quietly: macsim breg g L.g D.lpoil `est', prior(L.g 0.3 0.15 D.lpoil 0 2)
* posterior means of every country (r(b_<country>))
tempname pf
tempfile bp
quietly postfile `pf' str3 iso double(persist oil) using `bp', replace
foreach c of local kept {
    capture confirm matrix r(b_`c')
    if _rc continue
    matrix B = r(b_`c')
    post `pf' ("`c'") (B[1, 1]) (B[1, 2])
}
postclose `pf'
preserve
use `bp', clear
if _N == 0 di as txt "(no posterior means returned by macsim panel)"
else {
    * horizontal bars drawn with twoway, countries sorted by their estimate
    gsort -persist
    gen int rank = _n
    forvalues r = 1/`=_N' {
        label define rk `r' "`=iso[`r']'", modify
    }
    label values rank rk
    twoway bar persist rank, horizontal barwidth(0.7) color(navy) ///
        xline(0.3, lcolor(cranberry) lpattern(dash)) ///
        ylabel(1/`=_N', valuelabel angle(0) labsize(vsmall)) yscale(reverse) ytitle("") ///
        xtitle("posterior mean of the coefficient on L.g (prior mean 0.3, dashed)") ///
        title("Growth persistence by country, Bayesian estimates", size(medium)) ///
        legend(off) name(g_pan_persist, replace)
}
restore
macsim panel, stub(pbayes) quietly: macsim addfactor, hend(2024) rule(decay) rho(0.7)
macsim panel, stub(pbayes) quietly: macsim scenario base
macsim panel, stub(pbayes) quietly: macsim solve, scenario(base) begin(2025) end(2031)
macsim panel, stub(pbayes) quietly: macsim stochastic, scenario(base) reps(300) begin(2025) end(2031) ///
    hbegin(2000) hend(2024) coefficients seed(11) level(90) replace
macsim graph g, scenarios(base) actual begin(2010) units(NGA GHA KEN ZAF EGY ETH) ///
    title("Real GDP growth: Bayesian projections with 90% bands") name(g_pan_fan, replace)

* ------------------------------------------------------------------
* 7. A BVAR for every country: inflation after a growth shock
* ------------------------------------------------------------------
foreach c of local kept {
    capture erase pbvar_`c'.mdl
}
macsim panel, stub(pbvar) quietly: macsim bvar g pie if inrange(year, 1998, 2024), lags(1) tightness(0.2) ///
    whitenoise exog(D.lpoil) cholesky
macsim panel, stub(pbvar): macsim multiplier, shock(shk_g) transient begin(2005) end(2015) vars(g pie)
quietly postfile `pf' str3 iso int h double(irf_g irf_pie) using `bp', replace
foreach c of local kept {
    capture confirm matrix r(M_`c')
    if _rc continue
    matrix M = r(M_`c')
    forvalues h = 1/`=rowsof(M)' {
        post `pf' ("`c'") (`h' - 1) (M[`h', 1]) (M[`h', 2])
    }
}
postclose `pf'
preserve
use `bp', clear
encode iso, gen(ccid)
xtset ccid h
label variable irf_g "growth response"
label variable irf_pie "inflation response"
macsim xtgraph irf_pie, type(fan) name(g_pan_bvar_fan) title("Inflation after a growth shock: spread across countries")
macsim xtgraph irf_pie, type(compare) at(1) name(g_pan_bvar_cmp) title("Inflation one year after a growth shock")
macsim xtgraph irf_g irf_pie, type(paths) lab1(growth) lab2(inflation) name(g_pan_bvar_paths) ///
    title("BVAR impulse responses to a growth shock, country by country")
restore
