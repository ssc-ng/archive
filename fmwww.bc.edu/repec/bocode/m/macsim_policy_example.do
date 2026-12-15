* policy_example.do
* Policy analysis with macsim on the oil-exporting small open economy template (oilsoe):
*   A. baseline projection to 2040
*   B. scenarios: oil price fall, and its decomposition (Shapley attribution, explain)
*   C. fiscal and monetary multipliers
*   D. policy targeting: the spending path that delivers a deficit target (instrument inversion)
*   E. optimal control: the policy-rate path that minimizes inflation deviations from target,
*      and fiscal and monetary policy chosen together
*   F. stability and stochastic simulation; results to Excel
* Graphs are named g_*.

clear all
set more off
version 15

* ------------------------------------------------------------------
* A. Baseline
* ------------------------------------------------------------------
macsim template oilsoe, clear
macsim describe
macsim addfactor, hend(2024) rule(decay) rho(0.7)
macsim solve, begin(2025) end(2040)
macsim save using oilsoe_policy.mdl, replace

* ------------------------------------------------------------------
* B. Oil price 30% lower and oil output 10% lower from 2026
*    (every solution, attribution and multiplier starts in 2025, the first period after
*     the data: the model needs the 2024 values as lags)
* ------------------------------------------------------------------
gen double poil_lo = cond(year >= 2026, 0.7*poil, poil)
gen double qoil_lo = cond(year >= 2026, 0.9*qoil, qoil)
macsim scenario oilshock, override(poil=poil_lo qoil=qoil_lo)
macsim solve, scenario(oilshock) begin(2025) end(2040)
* how much of the GDP loss comes from the price and how much from the volume (Shapley)
macsim attribute gdp debt, alt(oilshock) begin(2025) end(2032)
* which terms of the GDP identity account for the change
macsim explain gdp, from(_base) to(_oilshock) begin(2025) end(2028)
macsim graph gdp, scenarios(base oilshock) actual noband begin(2010) title("Real GDP") name(g_p_gdp, replace) nodraw
macsim graph debt, scenarios(base oilshock) actual noband begin(2010) title("Public debt") name(g_p_debt, replace) nodraw
macsim graph pie, scenarios(base oilshock) actual noband begin(2010) title("Inflation (%)") name(g_p_pie, replace) nodraw
macsim graph exr, scenarios(base oilshock) actual noband begin(2010) title("Exchange rate") name(g_p_exr, replace) nodraw
graph combine g_p_gdp g_p_debt g_p_pie g_p_exr, cols(2) title("Oil shock: baseline and scenario") name(g_p_oil, replace)

* ------------------------------------------------------------------
* C. Multipliers: government spending (permanent, 1 unit) and the policy rate (transient)
* ------------------------------------------------------------------
macsim multiplier, shock(eq:gov) size(1) begin(2025) end(2035) vars(gdp pie rate debt)
matrix MF = r(M)
macsim multiplier, shock(eq:rate) size(1) transient begin(2025) end(2035) vars(gdp pie rate exr)
matrix MM = r(M)
preserve
clear
svmat double MF, names(f_)
svmat double MM, names(m_)
gen h = _n - 1
twoway line f_1 h, lcolor(navy) yline(0, lcolor(gs10)) ytitle("GDP") xtitle("years") ///
    title("Fiscal multiplier (1 unit of spending)", size(medium)) name(g_p_fm, replace) nodraw
twoway line m_2 m_4 h, lcolor(navy cranberry) yline(0, lcolor(gs10)) xtitle("years") ///
    legend(order(1 "inflation" 2 "exchange rate") rows(1)) ///
    title("Policy rate +1 pp for one year", size(medium)) name(g_p_mm, replace) nodraw
graph combine g_p_fm g_p_mm, cols(2) name(g_p_mult, replace)
restore

* ------------------------------------------------------------------
* D-E. Policy instruments: spending and the policy rate become exogenous instruments
*      (their baseline paths are those of the estimated rules)
* ------------------------------------------------------------------
gen double govx  = cond(year >= 2025, gov_base, gov)
gen double ratex = cond(year >= 2025, rate_base, rate)
macsim drop gov
macsim drop rate
macsim id gov:  gov  = govx
macsim id rate: rate = ratex
macsim solve, begin(2025) end(2040) suffix(_rule) replace

* D. Targeting: a fiscal rule that cuts the deficit by 2 (N tn) by 2028, phased in over
*    four years, by choosing spending. (A debt target is not used here: in this template,
*    spending raises growth so strongly that higher spending lowers the debt ratio's path,
*    and a debt target has no well-behaved spending solution after the first years.)
gen double def_tgt = cond(year >= 2025, def_base - 2*min(year - 2024, 4)/4, def)
macsim scenario defrule, target(def=def_tgt:govx)
macsim solve, scenario(defrule) begin(2025) end(2040)

* E1. Optimal control: the policy-rate path that keeps inflation at its 9% target,
*     with a penalty on large changes in the rate
macsim control, instruments(ratex) targets(pie=pitarget) smooth(ratex:0.5) begin(2025) end(2040) suffix(_opt) replace
* E2. Fiscal and monetary policy together: inflation at target and the deficit on its target path
macsim control, instruments(ratex govx) targets(pie=pitarget def=def_tgt:0.5) smooth(ratex:0.5 govx:0.5) ///
    begin(2025) end(2040) suffix(_mix) replace

twoway (line rate_rule year if year >= 2020, lcolor(gs8)) (line ratex_opt year if year >= 2025, lcolor(navy) lwidth(medthick)) ///
       (line ratex_mix year if year >= 2025, lcolor(cranberry) lpattern(dash)), ///
    legend(order(1 "policy rule" 2 "optimal, inflation target" 3 "optimal, with fiscal policy") rows(2) size(vsmall)) ///
    ytitle("") xtitle("") ylabel(, angle(0) labsize(small)) xlabel(2020(5)2040, labsize(small)) title("Policy rate", size(medium)) name(g_p_rate, replace) nodraw
twoway (line pie_rule year if year >= 2020, lcolor(gs8)) (line pie_opt year if year >= 2025, lcolor(navy) lwidth(medthick)) ///
       (line pie_mix year if year >= 2025, lcolor(cranberry) lpattern(dash)) (line pitarget year if year >= 2020, lcolor(black) lpattern(shortdash)), ///
    legend(order(1 "policy rule" 2 "optimal" 3 "optimal mix" 4 "target") rows(2) size(vsmall)) ///
    ytitle("") xtitle("") ylabel(, angle(0) labsize(small)) xlabel(2020(5)2040, labsize(small)) title("Inflation", size(medium)) name(g_p_infl, replace) nodraw
twoway (line def_rule year if year >= 2020, lcolor(gs8)) (line def_defrule year if year >= 2025, lcolor(teal)) ///
       (line def_mix year if year >= 2025, lcolor(cranberry) lpattern(dash)) (line def_tgt year if year >= 2025, lcolor(black) lpattern(shortdash)), ///
    legend(order(1 "policy rule" 2 "deficit rule" 3 "optimal mix" 4 "target") rows(2) size(vsmall)) ///
    ytitle("") xtitle("") ylabel(, angle(0) labsize(small)) xlabel(2020(5)2040, labsize(small)) title("Fiscal deficit", size(medium)) name(g_p_def, replace) nodraw
twoway (line debt_rule year if year >= 2020, lcolor(gs8)) (line debt_defrule year if year >= 2025, lcolor(teal)) ///
       (line debt_mix year if year >= 2025, lcolor(cranberry) lpattern(dash)), ///
    legend(order(1 "policy rule" 2 "deficit rule" 3 "optimal mix") rows(2) size(vsmall)) ///
    ytitle("") xtitle("") ylabel(, angle(0) labsize(small)) xlabel(2020(5)2040, labsize(small)) title("Public debt", size(medium)) name(g_p_dbt, replace) nodraw
twoway (line gov_rule year if year >= 2020, lcolor(gs8)) (line govx_defrule year if year >= 2025, lcolor(teal)) ///
       (line govx_mix year if year >= 2025, lcolor(cranberry) lpattern(dash)), ///
    legend(order(1 "policy rule" 2 "deficit rule" 3 "optimal mix") rows(2) size(vsmall)) ///
    ytitle("") xtitle("") ylabel(, angle(0) labsize(small)) xlabel(2020(5)2040, labsize(small)) title("Spending", size(medium)) name(g_p_gov, replace) nodraw
graph combine g_p_rate g_p_infl g_p_def g_p_dbt g_p_gov, cols(3) iscale(0.7) xsize(12) ysize(7) ///
    title("Targeting and optimal control") name(g_p_control, replace)

* ------------------------------------------------------------------
* F. Stability, stochastic simulation, results to Excel
* ------------------------------------------------------------------
macsim load using oilsoe_policy.mdl
macsim stability, at(2024)
macsim stochastic, reps(200) begin(2025) end(2040) hbegin(1990) hend(2024) seed(2026) level(90)
macsim graph gdp, scenarios(base) actual begin(2010) title("Real GDP with 90% band") name(g_p_fan, replace)
macsim report using policy_results.xlsx, vars(gdp pie rate debt exr) scenarios(base oilshock) begin(2025) replace
