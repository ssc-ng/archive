* forecast_example.do
* Forecasting with macsim: deterministic and stochastic projections (Nigeria, data installed
* with macsim; the WEO projections in the file serve as a benchmark).
*   A. a small estimated model (growth, inflation, policy rate)
*   B. evaluation before forecasting: static and dynamic fit, out-of-sample backtest
*   C. deterministic projections: baseline, alternative oil-price assumptions, judgement
*      through add-factors, comparison with the IMF WEO projection
*   D. stochastic projections: fan charts from bootstrapped residuals, normal shocks,
*      and coefficient uncertainty
*   E. results to Excel
*   Panels of countries: panel_example.do (macsim panel: macsim solve / stochastic)
* Graphs are named g_*.

clear all
set more off
version 15

findfile nigeria_macro.dta
use `"`r(fn)'"', clear
tsset year
label variable gdp "Real GDP (N tn, 2019 prices)"
label variable pie "Inflation (%)"
label variable rate "Policy rate (%)"
local est if inrange(year, 1983, 2024)

* ------------------------------------------------------------------
* A. Model
* ------------------------------------------------------------------
macsim create ngafc
regress D.lgdp LD.lgdp D.lpoil `est'
macsim estimates, label(growth)
regress pie L.pie D.lgdp D.lpoil `est'
macsim estimates, label(pie)
regress rate L.rate pie `est'
macsim estimates, label(rate)
macsim id gdp = exp(lgdp)
macsim describe

* ------------------------------------------------------------------
* B. Evaluation
* ------------------------------------------------------------------
macsim validate, static begin(2000) end(2024) vars(gdp pie rate)
macsim validate, begin(2000) end(2024) vars(gdp pie rate)
macsim backtest gdp pie rate, from(2010) to(2021) horizon(3)

* ------------------------------------------------------------------
* C. Deterministic projections, 2025-2031
* ------------------------------------------------------------------
macsim addfactor, hend(2024) rule(decay) rho(0.6)
macsim scenario base
macsim solve, scenario(base) begin(2025) end(2031)

* oil price 30% higher / lower from 2026
gen double lpoil_hi = cond(year >= 2026, lpoil + ln(1.3), lpoil)
gen double lpoil_lo = cond(year >= 2026, lpoil + ln(0.7), lpoil)
macsim scenario oilhi, override(lpoil=lpoil_hi)
macsim scenario oillo, override(lpoil=lpoil_lo)
macsim solve, scenario(oilhi) begin(2025) end(2031)
macsim solve, scenario(oillo) begin(2025) end(2031)

* judgement: inflation 5 pp higher in 2025-2026 than the equation implies
gen double af_pie_j = _af_pie + cond(inrange(year, 2025, 2026), 5, 0)
macsim scenario judgement, addfactor(pie=af_pie_j)
macsim solve, scenario(judgement) begin(2025) end(2031)

macsim graph gdp, scenarios(base oilhi oillo) actual noband begin(2010) title("Real GDP: oil-price scenarios") ///
    name(g_fc_gdp, replace) nodraw
macsim graph pie, scenarios(base judgement) actual noband begin(2010) title("Inflation: baseline and judgement") ///
    name(g_fc_pie, replace) nodraw
macsim graph rate, scenarios(base oilhi oillo) actual noband begin(2010) title("Policy rate") ///
    name(g_fc_rate, replace) nodraw
gen double gdp_base_j = cond(year == 2024, gdp, gdp_base)
twoway (line gdp year if inrange(year, 2010, 2024), lcolor(black)) ///
       (line gdp_base_j year if year >= 2024, lcolor(navy) lwidth(medthick)) ///
       (line gdp_path year if year >= 2024, lcolor(cranberry) lpattern(dash)), ///
    legend(order(1 "actual" 2 "macsim baseline" 3 "IMF WEO") rows(1)) ytitle("N tn") xtitle("") ///
    title("Real GDP: model and WEO projections", size(medium)) name(g_fc_weo, replace) nodraw
graph combine g_fc_gdp g_fc_pie g_fc_rate g_fc_weo, cols(2) title("Deterministic projections") name(g_fc_det, replace)

* ------------------------------------------------------------------
* D. Stochastic projections
* ------------------------------------------------------------------
* residuals bootstrapped from history (keeps their correlation and fat tails),
* coefficients drawn from their estimated distribution
macsim stochastic, scenario(base) reps(1000) residuals(bootstrap) coefficients replace ///
    begin(2025) end(2031) hbegin(1985) hend(2024) seed(2026) level(90)
macsim graph gdp, scenarios(base) actual begin(2010) title("Real GDP, 90% band") name(g_fc_fan_gdp, replace) nodraw
macsim graph pie, scenarios(base) actual begin(2010) title("Inflation, 90% band") name(g_fc_fan_pie, replace) nodraw
macsim graph rate, scenarios(base) actual begin(2010) title("Policy rate, 90% band") name(g_fc_fan_rate, replace) nodraw
graph combine g_fc_fan_gdp g_fc_fan_pie g_fc_fan_rate, cols(3) title("Stochastic projections (bootstrap and coefficients)") ///
    name(g_fc_stoch, replace)
list year gdp_base gdp_lo gdp_hi pie_base pie_lo pie_hi if year >= 2025, noobs sep(0)

* the same with normal shocks and fixed coefficients, for comparison
* (suffix() keeps these bands apart: gdp_oillo_lo, gdp_oillo_hi)
macsim stochastic, scenario(oillo) reps(1000) residuals(normal) suffix(_oillo) ///
    begin(2025) end(2031) hbegin(1985) hend(2024) seed(2026) level(90)
macsim graph gdp, scenarios(oillo) band(_oillo) actual begin(2010) title("Real GDP, low oil price, 90% band (normal shocks)") ///
    name(g_fc_fan_lo, replace)

* ------------------------------------------------------------------
* E. Tables
* ------------------------------------------------------------------
macsim report using forecast_results.xlsx, vars(gdp pie rate) scenarios(base oilhi oillo judgement) begin(2020) replace
