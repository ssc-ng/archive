* offline_example.do
* macsim with your own data and no internet: import, estimate (classical and Bayesian),
* solve and simulate.
*
* With your own files, step 1 is one line, for example:
*   macsim data import using "P_Data_Extract_From_World_Development_Indicators.xlsx", clear
*   macsim data import using "mydata.xlsx", sheet("Sheet1") clear
*   macsim data import using "mydata.csv", clear
*   macsim data import using "nigeria_quarterly.xlsx", unit(NGA) clear
* Any of the usual layouts is read (wide by year, long, one country); countries may be given
* by ISO code or by name. To make this example run anywhere, it first writes a small Excel
* file from the WEO data installed with macsim, with country names and its own variable names.

clear all
set more off
version 15

* ------------------------------------------------------------------
* 0. An example file of "your own" data (country names, own variable names)
* ------------------------------------------------------------------
findfile weo_panel.dta
local wp `"`r(fn)'"'
use iso country year gdp pie rev expd debt poil ///
    if inlist(iso, "NGA", "GHA", "KEN", "ZAF", "EGY", "CIV", "SEN", "MAR") & inrange(year, 1995, 2031) ///
    using `"`wp'"', clear
drop iso
rename (country year gdp pie rev expd debt poil) (Country Year realgdp inflation revenue spending debt oilprice)
export excel using my_own_data.xlsx, firstrow(variables) replace

* ------------------------------------------------------------------
* 1. Import your file (offline)
* ------------------------------------------------------------------
macsim data import using my_own_data.xlsx, clear
macsim xtcheck realgdp inflation revenue spending debt oilprice, from(2000) to(2031) drop

gen double lgdp  = ln(realgdp)
gen double lpoil = ln(oilprice)
gen double bal   = revenue - spending
gen double sfa   = debt - (L.debt/((realgdp/L.realgdp)*(1 + inflation/100)) - bal)
replace sfa = 0 if missing(sfa)

* ------------------------------------------------------------------
* 2. Country models: classical and Bayesian equations
* ------------------------------------------------------------------
local stub own
quietly levelsof iso, local(kept) clean
foreach c of local kept {
    capture erase `stub'_`c'.mdl
}
local est if inrange(year, 2000, 2024)
* growth: Bayesian regression, persistence shrunk toward 0.3 and the oil effect toward 0.05
macsim panel, stub(`stub') quietly: macsim breg D.lgdp LD.lgdp D.lpoil `est', ///
    prior(LD.lgdp 0.3 0.15 D.lpoil 0.05 0.05)
* inflation, revenue and spending: OLS
macsim panel, stub(`stub') quietly: regress inflation L.inflation D.lgdp D.lpoil `est'
macsim panel, stub(`stub') quietly: regress revenue L.revenue D.lpoil D.lgdp `est'
macsim panel, stub(`stub') quietly: regress spending L.spending revenue `est'
* identities
macsim panel, stub(`stub') quietly: macsim id realgdp = exp(lgdp)
macsim panel, stub(`stub') quietly: macsim id bal = revenue - spending
macsim panel, stub(`stub') quietly: macsim id debt = L.debt/((realgdp/L.realgdp)*(1 + inflation/100)) - bal + sfa

* ------------------------------------------------------------------
* 3. Baseline and a lower oil price
* ------------------------------------------------------------------
macsim panel, stub(`stub') quietly: macsim addfactor, hend(2024) rule(decay) rho(0.7)
macsim panel, stub(`stub'): macsim solve, begin(2025) end(2031) suffix(_base)
gen double lpoil_low = cond(year >= 2026, ln(0.7*oilprice), lpoil)
macsim panel, stub(`stub') quietly: macsim scenario oillow, override(lpoil=lpoil_low)
macsim panel, stub(`stub'): macsim solve, scenario(oillow) begin(2025) end(2031)
gen double dev_gdp  = 100*(realgdp_oillow/realgdp_base - 1) if year >= 2025
gen double dev_debt = debt_oillow - debt_base if year >= 2025
tabstat dev_gdp dev_debt if year == 2028, by(iso) statistics(mean) format(%8.2f)

* ------------------------------------------------------------------
* 4. Panel Bayes: empirical Bayes country coefficients (short samples)
* ------------------------------------------------------------------
macsim create ebmodel
macsim xt inflation L.inflation D.lgdp `est', method(ebayes) noimport

* ------------------------------------------------------------------
* 5. Bayesian VAR for one country, with orthogonalized shocks
* ------------------------------------------------------------------
preserve
keep if iso == "NGA" & inrange(year, 1996, 2024)
tsset year
gen double dlgdp = 100*D.lgdp
macsim create bvarnga
macsim bvar dlgdp inflation if year >= 1997, lags(1) tightness(0.2) whitenoise cholesky
macsim multiplier, shock(shk_inflation) transient begin(2000) end(2010) vars(dlgdp inflation)
restore

* ------------------------------------------------------------------
* 6. A New Keynesian model (forward-looking, solved by stacked time)
* ------------------------------------------------------------------
preserve
macsim template nk, clear
macsim multiplier, shock(shk_rs) transient begin(1996q1) end(2024q4) vars(ygap pie rs rr)
matrix list r(M)
restore
