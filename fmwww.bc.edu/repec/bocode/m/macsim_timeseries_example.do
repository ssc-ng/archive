* timeseries_example.do
* Time-series models in macsim, on Nigerian data (nigeria_macro.dta, installed with macsim):
*   A. VAR: estimated with var, imported, orthogonalized impulse responses checked against irf
*   B. SVAR: short-run restrictions (recursive A matrix), structural shocks, checked against irf
*   C. VECM: cointegration of GDP and consumption, imported, forecasts checked against fcast
*   D. ARDL in error-correction form: long-run and short-run effects, historical simulation
*      (and the ardl command from SSC, if installed)
*   E. Bayesian VAR: see bayes_example.do
* Graphs are named g_*.

clear all
set more off
version 15

findfile nigeria_macro.dta
use `"`r(fn)'"', clear
tsset year
gen double dlgdp = 100*D.lgdp
label variable dlgdp "real GDP growth (%)"
label variable pie "inflation (%)"
label variable rate "policy rate (%)"
local smp if inrange(year, 1985, 2024)

* ------------------------------------------------------------------
* A. VAR(2) of growth, inflation and the policy rate
* ------------------------------------------------------------------
var dlgdp pie rate `smp', lags(1/2)
irf set ts_example.irf, replace
irf create var2, step(10)
macsim create ngavar
macsim estimates, cholesky
macsim describe
* orthogonalized responses to a one-standard-deviation policy-rate shock
macsim multiplier, shock(shk_rate) transient begin(2010) end(2020) vars(dlgdp pie rate)
matrix MV = r(M)
preserve
use ts_example.irf, clear
keep if irfname == "var2" & impulse == "rate" & response == "pie"
keep step oirf
sort step
gen double macsim = MV[step + 1, 2] if step <= 10
twoway (line oirf step, lcolor(navy) lwidth(medthick)) (scatter macsim step, mcolor(cranberry) msymbol(Oh)), ///
    legend(order(1 "Stata irf (oirf)" 2 "macsim") rows(1)) xtitle("years after the shock") ytitle("inflation") ///
    title("VAR: inflation after a policy-rate shock", size(medium)) name(g_var, replace)
restore

* ------------------------------------------------------------------
* B. SVAR with a recursive A matrix (growth, inflation, policy rate)
* ------------------------------------------------------------------
matrix Arest = (1, 0, 0 \ ., 1, 0 \ ., ., 1)
matrix Brest = (., 0, 0 \ 0, ., 0 \ 0, 0, .)
svar dlgdp pie rate `smp', lags(1/2) aeq(Arest) beq(Brest)
irf create svar2, step(10)
macsim create ngasvar
macsim estimates
macsim multiplier, shock(shk_rate) transient begin(2010) end(2020) vars(dlgdp pie rate)
matrix MS = r(M)
preserve
use ts_example.irf, clear
keep if irfname == "svar2" & impulse == "rate" & response == "dlgdp"
keep step sirf
sort step
gen double macsim = MS[step + 1, 1] if step <= 10
twoway (line sirf step, lcolor(navy) lwidth(medthick)) (scatter macsim step, mcolor(cranberry) msymbol(Oh)), ///
    legend(order(1 "Stata irf (sirf)" 2 "macsim") rows(1)) xtitle("years after the shock") ytitle("growth") ///
    title("SVAR: growth after a structural policy shock", size(medium)) name(g_svar, replace)
restore

* ------------------------------------------------------------------
* C. VECM: real GDP and consumption, one cointegrating relation
* ------------------------------------------------------------------
vec lgdp lcons if inrange(year, 1983, 2024), rank(1) lags(2)
fcast compute vf_, step(7)
macsim create ngavec
macsim estimates
macsim describe
macsim solve, begin(2025) end(2031) suffix(_vec)
gen double gap_lgdp = lgdp_vec - vf_lgdp if year >= 2025
summarize gap_lgdp
twoway (line lgdp year if inrange(year, 2005, 2024), lcolor(black)) ///
       (line vf_lgdp year if year >= 2025, lcolor(navy) lwidth(medthick)) ///
       (scatter lgdp_vec year if year >= 2025, mcolor(cranberry) msymbol(Oh)), ///
    legend(order(1 "actual" 2 "Stata fcast" 3 "macsim") rows(1)) ytitle("log real GDP") xtitle("") ///
    title("VECM forecast of real GDP", size(medium)) name(g_vec, replace)

* ------------------------------------------------------------------
* D. ARDL(2,1) in error-correction form: consumption and income
* ------------------------------------------------------------------
regress D.lcons L.lcons L.lgdp LD.lcons D.lgdp if inrange(year, 1983, 2024)
nlcom (long_run_elasticity: -_b[L.lgdp]/_b[L.lcons]) (speed_of_adjustment: _b[L.lcons])
macsim create ngaardl
macsim estimates, label(cons)
* dynamic simulation over history, with GDP at its actual values
macsim validate, begin(1995) end(2024) vars(lcons)
macsim solve, begin(1995) end(2024) suffix(_ardl)
twoway (line lcons year if year >= 1995, lcolor(black)) (line lcons_ardl year if year >= 1995, lcolor(navy) lpattern(dash)), ///
    legend(order(1 "actual" 2 "dynamic simulation") rows(1)) ytitle("log consumption") xtitle("") ///
    title("ARDL (error-correction) consumption function", size(medium)) name(g_ardl, replace)
* the shock: GDP 1% higher permanently from 2010
macsim multiplier, shock(lgdp) size(0.01) begin(2010) end(2020) vars(lcons)

* ardl from SSC (Kripfganz and Schneider): estimate, then import the error-correction form
capture which ardl
if !_rc {
    capture noisily {
        ardl lcons lgdp if inrange(year, 1983, 2024), lags(2 1)
        macsim create ngaardl2
        macsim estimates, label(cons2)
    }
}
else di as txt "(ardl not installed: ssc install ardl. The regress form above gives the same model.)"

graph combine g_var g_svar g_vec g_ardl, cols(2) title("Time-series models in macsim") name(g_ts_all, replace)
