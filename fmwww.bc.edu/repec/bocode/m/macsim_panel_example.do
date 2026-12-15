* panel_example.do
* A macroeconometric model estimated, validated, backtested, projected and shocked for
* 40 countries at once. Every country gets its own estimated model; the commands are
* written once and run for all countries with macsim panel.
*
* Data: macsim data get assembles the series from the IMF World Economic Outlook and the
*   World Bank (WDI, WGI) into one panel; see macsim data catalog for the series available.
*   Add series by name, e.g. rl ge (governance), trade fdi credit, or wdi:CODE=name.
* Change the country list freely: countries without complete data are reported and set aside.

clear all
set more off
version 15

local countries AGO BDI BEN BWA CAF CIV CMR COD COG COM CPV DZA EGY ETH GAB GHA ///
    GIN GMB GNB GNQ KEN LBR LSO MAR MDG MLI MOZ MUS NAM NER NGA RWA SEN SWZ SYC ///
    TCD TUN UGA ZAF ZMB
local weofile WEOOct2026all.xlsx

* ------------------------------------------------------------------
* 1. Data
* ------------------------------------------------------------------
* one command, whatever the source: each series is taken from the IMF WEO (the file in
* weofile() if present, otherwise weo_panel.dta installed with macsim) and gaps in the
* history are filled from the World Bank WDI when wbopendata and the internet are available
macsim data get gdp g pie rev expd debt poil, countries(`countries') years(1995:2031) ///
    weofile(`weofile') clear
keep if inrange(year, 1995, 2031)
xtset cid year

* keep the countries with complete data from 2000 to 2031
macsim xtcheck gdp pie rev expd debt poil, from(2000) to(2031) drop

* model variables
gen double lgdp  = ln(gdp)
gen double lpoil = ln(poil)
gen double bal   = rev - expd
* stock-flow adjustment implied by the WEO debt path (history and projections)
gen double sfa = debt - (L.debt/((gdp/L.gdp)*(1 + pie/100)) - bal)
replace sfa = 0 if missing(sfa)

* ------------------------------------------------------------------
* 2. Country-by-country estimation, 2000-2024: one model file per country
* ------------------------------------------------------------------
local stub africa
quietly levelsof iso, local(kept) clean
foreach c of local kept {
    capture erase `stub'_`c'.mdl
}
local est if inrange(year, 2000, 2024)
macsim panel, stub(`stub') quietly: regress D.lgdp LD.lgdp D.lpoil `est'
macsim panel, stub(`stub') quietly: regress pie L.pie D.lgdp D.lpoil `est'
macsim panel, stub(`stub') quietly: regress rev L.rev D.lpoil D.lgdp `est'
macsim panel, stub(`stub') quietly: regress expd L.expd rev `est'

* identities, the same for every country
macsim panel, stub(`stub') quietly: macsim id gdp  = exp(lgdp)
macsim panel, stub(`stub') quietly: macsim id bal  = rev - expd
macsim panel, stub(`stub') quietly: macsim id debt = L.debt/((gdp/L.gdp)*(1 + pie/100)) - bal + sfa

* ------------------------------------------------------------------
* 3. Out-of-sample evaluation: forecasts from 2012 to 2020, 1 to 3 years ahead
*    (before add-factors are set, so only the estimated equations forecast)
* ------------------------------------------------------------------
macsim panel, stub(`stub'): macsim backtest gdp pie debt, from(2012) to(2020) horizon(3)

* forecast accuracy by country: U_rw one year ahead (below 1 = the model beats the random walk)
tempname pf
tempfile bt
quietly postfile `pf' str3 iso double(u_gdp u_pie u_debt) using `bt', replace
foreach c of local kept {
    capture confirm matrix r(backtest_`c')
    if _rc continue
    matrix B = r(backtest_`c')
    local cu = colnumb(B, "U_rw")
    post `pf' ("`c'") (B[rownumb(B, "gdp:h1"), `cu']) (B[rownumb(B, "pie:h1"), `cu']) (B[rownumb(B, "debt:h1"), `cu'])
}
postclose `pf'
preserve
use `bt', clear
label variable u_gdp "U_rw, real GDP, 1 year ahead"
* dot chart drawn with twoway: one row per country, sorted by the GDP accuracy
gsort u_gdp
gen int rank = _n
forvalues r = 1/`=_N' {
    label define rkb `r' "`=iso[`r']'", modify
}
label values rank rkb
twoway (scatter rank u_gdp, msymbol(O) mcolor(navy)) (scatter rank u_pie, msymbol(D) mcolor(teal)) ///
       (scatter rank u_debt, msymbol(T) mcolor(orange)), ///
    ylabel(1/`=_N', valuelabel angle(0) labsize(vsmall)) yscale(reverse) ytitle("") ///
    xline(1, lcolor(cranberry) lpattern(dash)) ///
    legend(order(1 "GDP" 2 "inflation" 3 "debt") rows(1) size(small)) ///
    xtitle("Theil U relative to a random walk (1 year ahead; below 1 = model better)") ///
    title("Out-of-sample accuracy by country, 2012-2020", size(medium)) name(g_backtest, replace)
restore

* ------------------------------------------------------------------
* 4. Historical validation, add-factors and baseline projection 2025-2031
* ------------------------------------------------------------------
macsim panel, stub(`stub'): macsim validate, begin(2005) end(2024) vars(gdp pie rev debt)
macsim panel, stub(`stub') quietly: macsim addfactor, hend(2024) rule(decay) rho(0.7)
macsim panel, stub(`stub'): macsim solve, begin(2025) end(2031) suffix(_base)

* ------------------------------------------------------------------
* 5. Scenario for every country: oil price 30% lower from 2026
* ------------------------------------------------------------------
gen double lpoil_low = cond(year >= 2026, ln(0.7*poil), lpoil)
macsim panel, stub(`stub') quietly: macsim scenario oillow, override(lpoil=lpoil_low)
macsim panel, stub(`stub'): macsim solve, scenario(oillow) begin(2025) end(2031)

gen double dev_gdp  = 100*(gdp_oillow/gdp_base - 1) if year >= 2025
gen double dev_pie  = pie_oillow - pie_base         if year >= 2025
gen double dev_debt = debt_oillow - debt_base       if year >= 2025
format dev_* %8.2f

* responses by country, 2026-2031
table iso year if inrange(year, 2026, 2031), contents(mean dev_gdp) format(%8.2f)
table iso year if inrange(year, 2026, 2031), contents(mean dev_debt) format(%8.2f)

* ------------------------------------------------------------------
* 6. Graphs: comparing countries
* ------------------------------------------------------------------
label variable dev_gdp  "Real GDP, % deviation from baseline"
label variable dev_pie  "Inflation, pp deviation from baseline"
label variable dev_debt "Public debt, pp of GDP deviation from baseline"
gen double gdpgr_base = 100*(gdp_base/L.gdp_base - 1) if year >= 2026
label variable gdpgr_base "Real GDP growth, baseline (%)"
* (a) impact of the oil price fall in 2028, countries ranked
macsim xtgraph dev_gdp, type(compare) at(2028) name(g_gdp2028)
macsim xtgraph dev_debt, type(compare) at(2028) name(g_debt2028)
* (b) GDP and debt impacts together: which countries lose most on both
macsim xtgraph dev_debt dev_gdp, type(scatter) at(2028) name(g_gdp_debt) ///
    title("Oil price 30% lower: GDP and debt impacts, 2028")
* (c) distribution of the impact across countries over time
macsim xtgraph dev_gdp if year >= 2025, type(fan) name(g_fan_gdp)
macsim xtgraph dev_debt if year >= 2025, type(fan) name(g_fan_debt)
* (d) every country's debt path in the baseline, with the cross-country mean
replace debt_base = debt if year < 2025
macsim xtgraph debt_base if year >= 2010, type(spaghetti) name(g_debt_all) ///
    title("Public debt (% of GDP): history and baseline projection")
* (e) baseline and scenario paths, one panel per country
macsim xtgraph debt_base debt_oillow if year >= 2020, type(paths) name(g_debt_paths) ///
    title("Public debt (% of GDP): baseline and lower oil price") ///
    lab1(baseline) lab2(oil price 30% lower)
* (f) a few countries side by side
macsim xtgraph gdpgr_base if year >= 2026, type(paths) units(NGA AGO GHA KEN ZAF EGY) name(g_growth6) ///
    title("Real GDP growth, baseline projection")
* save any graph: graph export g_gdp2028.png, name(g_gdp2028) replace

* cross-country summary for 2028
tabstat dev_gdp dev_pie dev_debt if year == 2028, statistics(mean p25 median p75 min max) columns(statistics)
