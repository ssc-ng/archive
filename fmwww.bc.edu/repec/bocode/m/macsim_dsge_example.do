* dsge_example.do
* DSGE models with macsim:
*   A. a New Keynesian model written directly in macsim (forward-looking, stacked time):
*      impulse responses, a stronger policy rule, Dynare export
*   B. a DSGE model estimated with Stata's dsge, imported with macsim dsge, compared with irf
*   C. the same model estimated by Bayesian methods (bayes: dsge, Stata 17 or later)
*   D. the model estimated on Nigerian data (inflation and the policy rate, variable rate)
* Graphs are named g_*; display one with  graph display g_nk_irf

clear all
set more off
version 15

* ------------------------------------------------------------------
* A. New Keynesian model in macsim
* ------------------------------------------------------------------
macsim template nk, clear
macsim describe

* impulse responses to the three shocks (one unit, one quarter)
foreach s in rs d s {
    macsim multiplier, shock(shk_`s') transient begin(1996q1) end(2024q4) vars(ygap pie rs rr)
    matrix M_`s' = r(M)
}
* the same monetary shock under a stronger reaction to inflation (phi_pi = 2.5)
macsim param phipi = 2.5
macsim multiplier, shock(shk_rs) transient begin(1996q1) end(2024q4) vars(ygap pie rs rr)
matrix M_rs25 = r(M)
macsim param phipi = 1.5

preserve
clear
foreach s in rs d s rs25 {
    svmat double M_`s', names(`s'_)
}
gen h = _n - 1
keep if h <= 16
label variable h "quarters after the shock"
local lg legend(order(1 "output gap" 2 "inflation" 3 "policy rate" 4 "real rate") rows(1) size(small))
twoway line rs_1 rs_2 rs_3 rs_4 h, `lg' title("Monetary policy shock", size(medium)) ///
    yline(0, lcolor(gs10)) name(g_nk_rs, replace) nodraw
twoway line d_1 d_2 d_3 d_4 h, `lg' title("Demand shock", size(medium)) ///
    yline(0, lcolor(gs10)) name(g_nk_d, replace) nodraw
twoway line s_1 s_2 s_3 s_4 h, `lg' title("Cost-push shock", size(medium)) ///
    yline(0, lcolor(gs10)) name(g_nk_s, replace) nodraw
twoway (line rs_2 h, lcolor(navy)) (line rs25_2 h, lcolor(cranberry) lpattern(dash)) ///
       (line rs_1 h, lcolor(teal)) (line rs25_1 h, lcolor(orange) lpattern(dash)), ///
    legend(order(1 "inflation, phi_pi 1.5" 2 "inflation, phi_pi 2.5" 3 "output gap, phi_pi 1.5" ///
    4 "output gap, phi_pi 2.5") rows(2) size(small)) yline(0, lcolor(gs10)) ///
    title("Monetary shock under two policy rules", size(medium)) name(g_nk_rule, replace) nodraw
graph combine g_nk_rs g_nk_d g_nk_s g_nk_rule, cols(2) ///
    title("New Keynesian model: impulse responses") name(g_nk_irf, replace)
restore

* the model as a Dynare .mod file
macsim export dynare using nk_model.mod, replace

* ------------------------------------------------------------------
* B. A DSGE model estimated with Stata's dsge and imported into macsim
*    (data simulated from the model, so the true values are known:
*     kappa 0.2, phi_pi = 1 + psi = 1.5, rho_u 0.6, rho_g 0.8)
* ------------------------------------------------------------------
clear
set seed 2026
set obs 200
gen t = _n
tsset t
local kap 0.2
local phipi 1.5
local ru 0.6
local rg 0.8
gen double u = 0
gen double g = 0
quietly replace u = `ru'*u[_n-1] + 0.5*rnormal() in 2/l
quietly replace g = `rg'*g[_n-1] + 0.5*rnormal() in 2/l
* rational-expectations solution of the model (undetermined coefficients)
local du = (1 - 0.96*`ru')*(1 - `ru')/`kap' + `phipi' - `ru'
local dg = (1 - 0.96*`rg')*(1 - `rg')/`kap' + `phipi' - `rg'
gen double p = -u/`du' + g/`dg'
gen double r = `phipi'*p + u
drop u g
label variable p "inflation (deviation)"
label variable r "policy rate (deviation)"

* p = 0.96 E p(t+1) + kappa x;  x = E x(t+1) - (r - E p(t+1) - g);  r = (1+psi) p + u
dsge (p = 0.96*F.p + {kappa}*x) (x = F.x - (r - F.p - g), unobserved) ///
     (r = (1 + {psi})*p + u) (F.u = {rhou}*u, state) (F.g = {rhog}*g, state), nolog
estimates store dsge_ml
estat policy
estat transition

* import the solution into macsim: states x = H*L.x + shk_x, controls y = G*x
macsim create nkest
macsim dsge, prefix(e_)
macsim describe
* the same shock size as Stata's irf (one standard deviation of the shock)
local sdu 1
capture local sdu = _b[/sd(e.u)]
if _rc local sdu 1
macsim multiplier, shock(shk_e_u) size(`sdu') transient begin(150) end(170) vars(e_p e_x e_r)
matrix ME = r(M)

* Stata's own impulse responses, for comparison
irf set dsge_example.irf, replace
irf create ml, step(20)
irf graph irf, impulse(u) response(p x r) byopts(yrescale title("Stata irf after dsge")) ///
    name(g_stata_irf, replace)

preserve
use dsge_example.irf, clear
keep if irfname == "ml" & impulse == "u" & response == "p"
keep step irf
sort step
gen double macsim = ME[step + 1, 1] if step <= 20
twoway (line irf step, lcolor(navy) lwidth(medthick)) ///
       (scatter macsim step, mcolor(cranberry) msymbol(Oh)), ///
    legend(order(1 "Stata irf" 2 "macsim, imported model") rows(1) size(small)) ///
    xtitle("periods after the shock") ytitle("inflation") ///
    title("Policy shock: macsim reproduces Stata's DSGE impulse response", size(medium)) ///
    name(g_dsge_check, replace)
restore

* the imported model can now be combined with other equations, scenarios,
* stochastic simulation and optimal control, like any macsim model

* ------------------------------------------------------------------
* C. Bayesian estimation (bayes: dsge, Stata 17 or later)
* ------------------------------------------------------------------
* (written as in the Stata manual: beta with a tight prior around 0.96 and the policy
*  response psi entering directly, with a prior centred on 1.5)
capture noisily {
    bayes, prior({beta}, beta(96, 4)) prior({kappa}, beta(2, 8)) ///
        prior({psi}, normal(1.5, 0.25)) ///
        prior({rhou}, beta(2, 2)) prior({rhog}, beta(2, 2)) ///
        prior({sd(e.u)}, igamma(0.01, 0.01)) prior({sd(e.g)}, igamma(0.01, 0.01)) ///
        initial({beta} 0.96 {kappa} 0.2 {psi} 1.5 {rhou} 0.5 {rhog} 0.7 {sd(e.u)} 0.5 {sd(e.g)} 0.5) ///
        mcmcsize(2500) burnin(2500) rseed(17) dots(500): ///
        dsge (p = {beta}*F.p + {kappa}*x) (x = F.x - (r - F.p - g), unobserved) ///
             (r = {psi}*p + u) (F.u = {rhou}*u, state) (F.g = {rhog}*g, state)
    * save the results: first the MCMC draws (Stata requires this before
    * estimates store after bayes), then the estimates themselves
    capture noisily bayes, saving(dsge_bayes_mcmc, replace)
    if !_rc {
        estimates store dsge_bayes
        estimates save dsge_bayes, replace
    }
    * posterior means of the parameters (by name, or by position if the names differ)
    matrix BM = e(mean)
    local k 0
    foreach nm in beta kappa psi rhou rhog {
        local ++k
        local j = colnumb(BM, "`nm'")
        if missing(`j') local j `k'
        local pm_`nm' = BM[1, `j']
    }
    * the model solved at the posterior means (option solve: no estimation), so that
    * estat policy and estat transition, which macsim dsge uses, are available
    quietly dsge (p = {beta=`pm_beta'}*F.p + {kappa=`pm_kappa'}*x) (x = F.x - (r - F.p - g), unobserved) ///
        (r = {psi=`pm_psi'}*p + u) (F.u = {rhou=`pm_rhou'}*u, state) (F.g = {rhog=`pm_rhog'}*g, state), ///
        solve
    macsim create nkbayes
    macsim dsge, prefix(b_)
    macsim multiplier, shock(shk_b_u) size(`sdu') transient begin(150) end(170) vars(b_p b_x b_r)
    matrix MB = r(M)
    preserve
    clear
    svmat double ME, names(ml_)
    svmat double MB, names(by_)
    gen h = _n - 1
    twoway (line ml_1 h, lcolor(navy)) (line by_1 h, lcolor(cranberry) lpattern(dash)) ///
           (line ml_3 h, lcolor(teal)) (line by_3 h, lcolor(orange) lpattern(dash)), ///
        legend(order(1 "inflation, ML" 2 "inflation, Bayesian" 3 "policy rate, ML" ///
        4 "policy rate, Bayesian") rows(2) size(small)) yline(0, lcolor(gs10)) ///
        title("Policy shock: maximum likelihood and Bayesian estimates", size(medium)) ///
        name(g_dsge_bayes, replace)
    restore
}
if _rc di as txt "(Bayesian DSGE not completed, error r(" _rc "); bayes: dsge needs Stata 17 or later)"

* ------------------------------------------------------------------
* D. The model on Nigerian data: inflation and the monetary policy rate
*    (annual data are short for a DSGE model; treat the estimates as illustrative)
* ------------------------------------------------------------------
capture noisily {
    findfile nigeria_macro.dta
    use `"`r(fn)'"', clear
    * from 2000 (the high-inflation 1990s dominate otherwise); deviations from the mean,
    * divided by the standard deviation, which helps the likelihood maximization
    keep if inrange(year, 2000, 2024)
    tsset year
    quietly summarize pie
    gen double p = (pie - r(mean))/r(sd)
    quietly summarize rate
    gen double r = (rate - r(mean))/r(sd)
    dsge (p = 0.96*F.p + {kappa}*x) (x = F.x - (r - F.p - g), unobserved) ///
         (r = (1 + {psi})*p + u) (F.u = {rhou}*u, state) (F.g = {rhog}*g, state), nolog
    macsim create nga_nk
    macsim dsge, prefix(n_)
    macsim multiplier, shock(shk_n_u) size(1) transient begin(2005) end(2020) vars(n_p n_x n_r)
    matrix MN = r(M)
    preserve
    clear
    svmat double MN, names(n_)
    gen h = _n - 1
    twoway line n_1 n_2 n_3 h, legend(order(1 "inflation" 2 "output gap" 3 "policy rate") ///
        rows(1) size(small)) yline(0, lcolor(gs10)) xtitle("years after the shock") ///
        title("Nigeria: monetary policy shock (estimated NK model, standardised units)", size(medium)) ///
        name(g_nga_dsge, replace)
    restore
}
if _rc di as txt "(Nigeria DSGE not completed: the likelihood could not be maximized on 25 annual observations; quarterly data help)"

* ==================================================================
* E. DSGE for a panel of countries: one model per country with macsim panel
*    (simulated panel of 12 countries with different slopes of the Phillips
*     curve and policy rules, so the estimates can be checked)
* ==================================================================
clear
set seed 404
set obs 2400
gen cid = ceil(_n/200)
forvalues i = 1/12 {
    local lab = "C" + string(`i', "%02.0f")
    label define cid `i' "`lab'", add
}
label values cid cid
bysort cid: gen t = _n
xtset cid t
gen double kap_true   = 0.10 + 0.02*cid
gen double phipi_true = 1.20 + 0.05*cid
gen double u = 0
gen double g = 0
by cid: replace u = 0.6*u[_n-1] + 0.5*rnormal() if _n > 1
by cid: replace g = 0.8*g[_n-1] + 0.5*rnormal() if _n > 1
gen double du = (1 - 0.96*0.6)*(1 - 0.6)/kap_true + phipi_true - 0.6
gen double dg = (1 - 0.96*0.8)*(1 - 0.8)/kap_true + phipi_true - 0.8
gen double p = -u/du + g/dg
gen double r = phipi_true*p + u
drop u g du dg

* estimate the DSGE model country by country; each country's solution is kept in nkp_<country>.mdl
local stub nkp
quietly levelsof cid, local(ids)
foreach i of local ids {
    local c : label cid `i'
    capture erase `stub'_`c'.mdl
}
macsim panel, stub(`stub') quietly estopts(prefix(e_)): ///
    dsge (p = 0.96*F.p + {kappa}*x) (x = F.x - (r - F.p - g), unobserved) ///
         (r = (1 + {psi})*p + u) (F.u = {rhou}*u, state) (F.g = {rhog}*g, state), nolog

* estimated parameters of every country (returned as r(b_<country>))
tempname pf
tempfile est
quietly postfile `pf' str8 country double(kappa psi rhou rhog) using `est', replace
foreach i of local ids {
    local c : label cid `i'
    capture confirm matrix r(b_`c')
    if _rc continue
    matrix B = r(b_`c')
    local cn : colnames B
    foreach k in kappa psi rhou rhog {
        local j : list posof "`k'" in cn
        local v`k' = cond(`j' > 0, B[1, `j'], .)
    }
    post `pf' ("`c'") (`vkappa') (`vpsi') (`vrhou') (`vrhog')
}
postclose `pf'
preserve
use `est', clear
gen double kappa_true = 0.10 + 0.02*real(substr(country, 2, 2))
gen double phipi_true = 1.20 + 0.05*real(substr(country, 2, 2))
gen double phipi = 1 + psi
list country kappa kappa_true phipi phipi_true rhou rhog, noobs sep(0)
twoway (scatter kappa kappa_true, mlabel(country) mlabsize(vsmall) mcolor(navy)) ///
       (function y = x, range(0.1 0.36) lcolor(gs8) lpattern(dash)), ///
    legend(off) xtitle("true slope of the Phillips curve") ytitle("estimated") ///
    title("Phillips-curve slope: estimates by country", size(medium)) name(g_pdsge_kappa, replace) nodraw
twoway (scatter phipi phipi_true, mlabel(country) mlabsize(vsmall) mcolor(cranberry)) ///
       (function y = x, range(1.2 1.85) lcolor(gs8) lpattern(dash)), ///
    legend(off) xtitle("true response to inflation") ytitle("estimated") ///
    title("Policy rule: estimates by country", size(medium)) name(g_pdsge_phi, replace) nodraw
graph combine g_pdsge_kappa g_pdsge_phi, cols(2) title("Panel DSGE: estimated against true parameters") ///
    name(g_pdsge_par, replace)
restore

* impulse responses of every country's model to a 1-unit policy shock
macsim panel, stub(`stub'): macsim multiplier, shock(shk_e_u) size(1) transient begin(150) end(170) vars(e_p e_x e_r)
quietly postfile `pf' str8 country int h double(irf_p irf_x irf_r) using `est', replace
foreach i of local ids {
    local c : label cid `i'
    capture confirm matrix r(M_`c')
    if _rc continue
    matrix M = r(M_`c')
    forvalues h = 1/`=rowsof(M)' {
        post `pf' ("`c'") (`h' - 1) (M[`h', 1]) (M[`h', 2]) (M[`h', 3])
    }
}
postclose `pf'
preserve
use `est', clear
encode country, gen(ccid)
xtset ccid h
label variable irf_p "inflation response"
label variable irf_x "output gap response"
label variable irf_r "policy rate response"
macsim xtgraph irf_x, type(spaghetti) name(g_pdsge_x) title("Output gap after a policy shock, all countries")
macsim xtgraph irf_p, type(fan) name(g_pdsge_p) title("Inflation after a policy shock: spread across countries")
macsim xtgraph irf_x, type(compare) at(0) name(g_pdsge_x0) title("Output gap on impact of a policy shock")
macsim xtgraph irf_p irf_x, type(paths) name(g_pdsge_paths) lab1(inflation) lab2(output gap) ///
    title("Responses to a policy shock, country by country")
restore

* ==================================================================
* F. The panel DSGE on real data for African countries, offline
*    (WEO data installed with macsim; observed: inflation and real GDP growth,
*     each as deviations from the country's mean; the policy rate is unobserved;
*     the demand shock is called z here because g is the growth variable)
*    Two shocks with two observed series: a cost-push shock u in the Phillips curve and a
*    demand shock z in the IS curve. (With both shocks in the IS curve, as before, they
*    differ only in persistence, and dsge stopped with r(498), "identification failure",
*    in every country.) Initial values are given inside the braces ({kappa=0.1} ...),
*    with a policy response above one-for-one and different persistence for the shocks.
*    Short annual samples: countries where the estimation still does not converge
*    within 60 iterations are reported as failed (r(430)) and the others continue;
*    iterate(60) keeps the run short. The single-equation estimate below covers them.
* ==================================================================
capture noisily {
    macsim data get pie g, countries(AGO BEN BWA CIV CMR EGY ETH GHA KEN MAR MOZ NGA SEN TUN UGA ZAF ZMB) ///
        years(1995:2024) nowdi clear
    macsim xtcheck pie g, from(1995) to(2024) drop
    bysort cid: egen double mp = mean(pie)
    bysort cid: egen double mg = mean(g)
    bysort cid: egen double sp = sd(pie)
    bysort cid: egen double sg = sd(g)
    gen double p = (pie - mp)/sp
    gen double x = (g - mg)/sg
    xtset cid year
    quietly levelsof iso, local(kept) clean
    foreach c of local kept {
        capture erase afnk_`c'.mdl
    }
    macsim panel, stub(afnk) quietly estopts(prefix(e_)): ///
        dsge (p = 0.96*F.p + {kappa=0.1}*x + u) (x = F.x - ((1 + {psi=0.5})*p - F.p - z)) ///
             (F.u = {rhou=0.3}*u, state) (F.z = {rhoz=0.7}*z, state), nolog technique(bfgs 30 nr) iterate(60)
    local bad `r(failed)'
    foreach c of local kept {
        local kd_`c' .
        capture confirm matrix r(b_`c')
        if _rc continue
        matrix B = r(b_`c')
        local cn : colnames B
        local j : list posof "kappa" in cn
        if `j' > 0 local kd_`c' = B[1, `j']
    }
    * the same Phillips-curve slope from the single equation (New Keynesian Phillips curve,
    * p = b E p(t+1) + kappa x, expected inflation instrumented by lagged inflation), country by country:
    * it gives an estimate for every country, also where the full DSGE model does not converge
    foreach c of local kept {
        capture erase afpc_`c'.mdl
    }
    macsim panel, stub(afpc) quietly: ivregress 2sls p x (F.p = L.p L2.p) if inrange(year, 1998, 2023)
    tempname pf2
    tempfile af
    quietly postfile `pf2' str3 iso double(kappa_dsge kappa_nkpc) using `af', replace
    foreach c of local kept {
        local kn .
        capture confirm matrix r(b_`c')
        if !_rc {
            matrix B = r(b_`c')
            local cn : colnames B
            local j : list posof "x" in cn
            if `j' > 0 local kn = B[1, `j']
        }
        post `pf2' ("`c'") (`kd_`c'') (`kn')
    }
    postclose `pf2'
    preserve
    use `af', clear
    * estimates far outside the plausible range (standardised data: kappa between 0 and 5)
    * mean the likelihood is flat for that country; they are not shown
    quietly count if !missing(kappa_dsge) & !inrange(kappa_dsge, 0, 5)
    if r(N) > 0 {
        quietly levelsof iso if !missing(kappa_dsge) & !inrange(kappa_dsge, 0, 5), local(implaus) clean
        di as txt "full DSGE estimate of kappa not credible (outside 0 to 5), not shown: `implaus'"
        quietly replace kappa_dsge = . if !inrange(kappa_dsge, 0, 5)
    }
    quietly count if !missing(kappa_dsge) | !missing(kappa_nkpc)
    if r(N) == 0 di as txt "(no country estimated: the annual samples are too short)"
    else {
        list, noobs sep(0)
        * dot chart drawn with twoway: one row per country, sorted by the NKPC estimate
        gsort -kappa_nkpc
        gen int rank = _n
        forvalues r = 1/`=_N' {
            label define rkk `r' "`=iso[`r']'", modify
        }
        label values rank rkk
        twoway (scatter rank kappa_nkpc, msymbol(O) mcolor(navy)) ///
               (scatter rank kappa_dsge, msymbol(D) mcolor(cranberry)), ///
            ylabel(1/`=_N', valuelabel angle(0) labsize(small)) yscale(reverse) ytitle("") ///
            xline(0, lcolor(gs10)) xtitle("slope of the Phillips curve (kappa)") ///
            legend(order(1 "single equation (NKPC, IV)" 2 "full DSGE model") rows(1) size(small)) ///
            title("Estimated Phillips-curve slope by country", size(medium)) name(g_af_kappa, replace)
    }
    restore
    if "`bad'" != "" di as txt "countries where the full DSGE model did not converge (NKPC estimate shown): `bad'"
}
if _rc di as txt "(Part F stopped: see the message above)"
