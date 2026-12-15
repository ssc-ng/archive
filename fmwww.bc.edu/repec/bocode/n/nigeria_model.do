* nigeria_model.do
* Estimated macroeconometric model of Nigeria, 1983-2024, with a baseline
* anchored to the IMF World Economic Outlook (October 2026) and an oil-price scenario.
*
* Data (nigeria_macro.dta):
*   Real GDP: NBS rebased series at 2019 prices (WDI NY.GDP.MKTP.KN = IMF WEO NGDP_R)
*   Expenditure composition: CBN Statistical Bulletin 2025, table C.1.8; component
*     shares re-referenced to the 2019-base GDP level (shares from C.1.8 times rebased GDP)
*   CBN: oil and non-oil exports (D.1.1), policy rate (A.11), oil-sector output (C.1.2)
*   World Bank WDI: CPI inflation, official exchange rate
*   IMF WEO October 2026: fiscal ratios, debt, Brent price, US inflation, projections to 2031
*
* Requires the macsim package.

clear all
set more off
version 15
findfile nigeria_macro.dta
use `"`r(fn)'"', clear
tsset year

* ------------------------------------------------------------------
* 1. Behavioural equations
*    Demand equations are error-correction models with long-run
*    homogeneity; short-run income elasticities are imposed because the
*    2019-price expenditure series do not identify them (OLS and 2SLS
*    give explosive values above 2).
* ------------------------------------------------------------------
constraint define 1 _b[D.lgdp] = 0.8
constraint define 2 _b[L.lcons] + _b[L.lgdp] = 0
constraint define 3 _b[rate] + _b[pie] = 0
cnsreg D.lcons D.lgdp L.lcons L.lgdp rate pie LD.lpoil d2001 d2024 ///
    if inrange(year, 1983, 2024), constraints(1 2 3)
estimates store e_cons

constraint define 4 _b[D.lgdp] = 1
constraint define 5 _b[L.linv] + _b[L.lgdp] = 0
cnsreg D.linv D.lgdp L.linv L.lgdp rate pie if inrange(year, 1983, 2024), constraints(3 4 5)
estimates store e_inv

constraint define 6 _b[L.lgov] + _b[L.lgdp] = 0
cnsreg D.lgov L.lgov L.lgdp D.lrevgdp if inrange(year, 1991, 2024), constraints(6)
estimates store e_gov

constraint define 7 _b[D.ldd] = 1
constraint define 8 _b[L.limp] + _b[L.ldd] = 0
cnsreg D.limp D.ldd L.limp L.ldd D.lrer if inrange(year, 1983, 2024), constraints(7 8)
estimates store e_imp

constraint define 9 _b[L.lxno] + _b[L.lgdp] = 0
cnsreg D.lxno D.lrer L.lxno L.lgdp if inrange(year, 1983, 2024), constraints(9)
estimates store e_xno

regress pie L.pie D.lexr LD.lexr d1995 if inrange(year, 1983, 2024)
estimates store e_pie

* policy rule with a regime shift: response to inflation under the MPR framework (from 2007)
regress rate L.rate pie c.pie#c.mpr mpr if inrange(year, 1983, 2024)
estimates store e_rate
lincom pie + c.pie#c.mpr
nlcom (_b[pie] + _b[c.pie#c.mpr])/(1 - _b[L.rate])

constraint define 10 _b[L.pie] + _b[L.pistar] = 0
* exchange rate: inflation differential, lagged oil price, reform years, and
* error correction towards purchasing power parity through the real exchange rate
cnsreg D.lexr L.pie L.pistar LD.lpoil deval L.lrer if inrange(year, 1983, 2024), constraints(10)
estimates store e_exr

regress revgdp L.revgdp D.lpoil if inrange(year, 1991, 2024)
estimates store e_rev

regress expgdp L.expgdp revgdp if inrange(year, 1991, 2024)
estimates store e_exp

estimates table e_cons e_inv e_gov e_imp e_xno, b(%9.4f) t(%6.2f) stats(N r2)
estimates table e_pie e_rate e_exr e_rev e_exp, b(%9.4f) t(%6.2f) stats(N r2)

* ------------------------------------------------------------------
* 2. Assemble the model: 10 estimated equations and 14 identities
* ------------------------------------------------------------------
macsim create nigeria
macsim estimates e_cons, addterm(adj_cons)
macsim estimates e_inv e_gov e_imp e_xno
macsim estimates e_pie, addterm(adj_pie)
macsim estimates e_rate e_exr e_rev e_exp

macsim id cons    = exp(lcons)
macsim id inv     = exp(linv)
macsim id gov     = exp(lgov)
macsim id imp     = exp(limp)
macsim id xno     = exp(lxno)
macsim id exr     = exp(lexr)
macsim id gdp     = cons + inv + gov + xoil + xno - imp
macsim id lgdp    = ln(gdp)
macsim id ldd     = ln(cons + inv + gov)
macsim id rer     = L.rer*(exr/L.exr)*(1 + pistar/100)/(1 + pie/100)
macsim id lrer    = ln(rer)
macsim id lrevgdp = ln(revgdp)
macsim id balgdp  = revgdp - expgdp
macsim id debtgdp = L.debtgdp/((gdp/L.gdp)*(1 + pie/100)) - balgdp + sfa

macsim describe
macsim blocks, dot(nigeria_blocks.dot) replace
macsim save using nigeria.mdl, replace

* ------------------------------------------------------------------
* 3. Historical validation and stability
* ------------------------------------------------------------------
macsim validate, begin(1992) end(2024) vars(gdp cons inv imp pie rate exr rer debtgdp) ///
    suffix(_dyn) replace
macsim graph exr, scenarios(dyn) actual begin(1992) end(2024) ///
    title("Exchange rate: actual and dynamic simulation") name(gv, replace)
macsim stability, at(2024)

* ------------------------------------------------------------------
* 4. Baseline 2025-2031 anchored to IMF WEO October 2026
*    The consumption shift, the inflation shift and the debt stock-flow
*    adjustment are solved so that real GDP growth, CPI inflation and gross
*    public debt follow the WEO projections exactly.
* ------------------------------------------------------------------
macsim scenario weo, target(gdp=gdp_path:adj_cons pie=pie_path:adj_pie debtgdp=debtgdp_imf:sfa)
macsim solve, scenario(weo) begin(2025) end(2031)
assert reldif(gdp_weo, gdp_path) < 1e-6 if year >= 2025
assert reldif(pie_weo, pie_path) < 1e-6 if year >= 2025
assert reldif(debtgdp_weo, debtgdp_imf) < 1e-6 if year >= 2025

macsim scenario base, override(adj_cons=adj_cons_weo adj_pie=adj_pie_weo sfa=sfa_weo)
macsim solve, scenario(base) begin(2025) end(2031) actual
assert reldif(gdp_base, gdp_path) < 1e-6 if year >= 2025
assert reldif(exr_base[45], 1573.640) < 1e-4

* Comparison of the model's untargeted 2025 values with outturns
list year exr_base exr_act rate_base rate_act debtgdp_base debtgdp_imf if year == 2025, noobs

* ------------------------------------------------------------------
* 5. Scenario: Brent oil price 30% lower from 2026
* ------------------------------------------------------------------
macsim scenario oillow, override(adj_cons=adj_cons_weo adj_pie=adj_pie_weo sfa=sfa_weo lpoil=lpoil_low)
macsim solve, scenario(oillow) begin(2025) end(2031) actual
gen double dev_gdp  = 100*(gdp_oillow/gdp_base - 1)   if year >= 2025
gen double dev_pie  = pie_oillow - pie_base            if year >= 2025
gen double dev_exr  = 100*(exr_oillow/exr_base - 1)    if year >= 2025
gen double dev_rate = rate_oillow - rate_base          if year >= 2025
gen double dev_rev  = revgdp_oillow - revgdp_base      if year >= 2025
gen double dev_debt = debtgdp_oillow - debtgdp_base    if year >= 2025
format dev_* %8.2f
list year dev_gdp dev_pie dev_exr dev_rate dev_rev dev_debt if year >= 2025, noobs sep(0)
assert abs(dev_gdp[47] - (-0.576)) < 0.01
assert abs(dev_exr[47] - 13.952) < 0.05

* contribution of each equation term to the change in the exchange rate
* (exogenous paths used by each scenario are stored with the scenario suffix)
gen double lpoil_base   = lpoil
gen double lpoil_oillow = lpoil_low
macsim explain lexr, from(_base) to(_oillow) begin(2026) end(2028)

* ------------------------------------------------------------------
* 6. Monetary policy shock: policy rate 1 point higher in 2025
*    The estimated real-rate effects in the consumption and investment
*    equations are small and insignificant, and the inflation and exchange-rate
*    equations contain no policy-rate term, so the shock leaves inflation and
*    the exchange rate unchanged and moves GDP by less than 0.06 percent: the
*    1983-2024 data show no significant interest-rate channel of transmission.
* ------------------------------------------------------------------
macsim multiplier, scenario(base) shock(eq:rate) size(1) transient begin(2025) end(2031) ///
    vars(rate pie exr gdp debtgdp)

* ------------------------------------------------------------------
* 7. Uncertainty around the baseline: fan charts
* ------------------------------------------------------------------
macsim stochastic, scenario(base) reps(500) begin(2025) end(2031) hbegin(1992) hend(2024) ///
    seed(2026) level(90)
macsim graph gdp,     scenarios(base) actual begin(2005) title("Real GDP (N tn, 2019 prices)") name(g1, replace)
macsim graph debtgdp, scenarios(base oillow) actual noband begin(2005) title("Public debt (% of GDP)") name(g2, replace)
macsim graph pie,     scenarios(base oillow) actual noband begin(2005) title("Inflation (%)") name(g3, replace)

* ------------------------------------------------------------------
* 8. Results tables
* ------------------------------------------------------------------
macsim report using nigeria_results.xlsx, vars(gdp pie rate exr revgdp debtgdp) ///
    scenarios(base oillow) begin(2020) replace
