* international_example.do
* Multi-country models with economic linkages (macsim link), offline with the WEO data
* installed with macsim. Four West African economies: Nigeria, Ghana, Cote d'Ivoire, Senegal.
*   A. one growth equation per country, estimated on its own data, where growth depends on
*      its own past, the oil price (shared by all) and partner-country growth (trade linkage)
*   B. the country models linked into one regional model: partner growth is an identity
*      in the other countries' growth, so shocks spill over between countries
*   C. spillovers: a growth shock in Nigeria and its effect on the neighbours,
*      with and without the trade linkage
*   D. a common shock (oil price) through the linked model; forecasts to 2031
* Graphs are named g_*.

clear all
set more off
version 15

local ctys NGA GHA CIV SEN
* export weights to the other three (equal here; use trade shares from DOTS or COMTRADE)
local w = 1/3

* ------------------------------------------------------------------
* Data: one row per year, one column per country and variable (NGA_g, GHA_g, ...)
* ------------------------------------------------------------------
findfile weo_panel.dta
use iso year g poil using `"`r(fn)'"', clear
keep if inlist(iso, "NGA", "GHA", "CIV", "SEN") & inrange(year, 1995, 2031)
reshape wide g, i(year) j(iso) string
foreach c of local ctys {
    rename g`c' `c'_g
}
bysort year: keep if _n == 1
tsset year
gen double lpoil = ln(poil)
* partner growth for each country: average growth of the other three
foreach c of local ctys {
    local others : list ctys - c
    local s
    foreach o of local others {
        local s `s' + `o'_g
    }
    gen double `c'_gp = (0 `s')/3
    gen double `c'_shift = 0
    label variable `c'_g "`c' real GDP growth (%)"
}

* ------------------------------------------------------------------
* A. Country models, each estimated on its own data and saved
* ------------------------------------------------------------------
foreach c of local ctys {
    gen double g = `c'_g
    gen double gp = `c'_gp
    regress g L.g gp D.lpoil if inrange(year, 2000, 2024)
    macsim create `c'
    macsim estimates, label(g) addterm(shift)
    macsim save using cty_`c'.mdl, replace
    drop g gp
}

* ------------------------------------------------------------------
* B. The linked regional model
* ------------------------------------------------------------------
macsim create region
foreach c of local ctys {
    macsim link using cty_`c'.mdl, prefix(`c'_) shared(lpoil)
}
* trade linkages: partner growth from the other countries' growth
foreach c of local ctys {
    local others : list ctys - c
    local s
    foreach o of local others {
        local s `s' + `w'*`o'_g
    }
    macsim id `c'_gp = 0 `s'
}
macsim describe
macsim addfactor, hend(2024) rule(decay) rho(0.5)
macsim solve, begin(2025) end(2031)

* ------------------------------------------------------------------
* C. Spillovers: Nigeria's growth 1 pp higher for one year (2026)
* ------------------------------------------------------------------
macsim multiplier, shock(NGA_shift) size(1) transient begin(2026) end(2031) vars(NGA_g GHA_g CIV_g SEN_g)
matrix SP = r(M)
* the same shock without trade linkages: the four country models linked again, with
* partner growth left exogenous. The WEO growth data stop in 2025, so partner growth has
* no data after that: it is held at its path in the linked baseline, which is exactly the
* "no feedback" case (partners do not react to the Nigerian shock)
foreach c of local ctys {
    capture confirm variable `c'_gp_base
    if !_rc replace `c'_gp = `c'_gp_base if missing(`c'_gp) & !missing(`c'_gp_base)
    replace `c'_gp = `c'_gp[_n-1] if missing(`c'_gp) & year > 2024
}
macsim save using region_linked.mdl, replace
macsim create region_nolink
foreach c of local ctys {
    macsim link using cty_`c'.mdl, prefix(`c'_) shared(lpoil)
}
macsim addfactor, hend(2024) rule(decay) rho(0.5)
macsim multiplier, shock(NGA_shift) size(1) transient begin(2026) end(2031) vars(NGA_g GHA_g CIV_g SEN_g)
matrix SPN = r(M)
* back to the linked model
macsim load using region_linked.mdl
preserve
clear
svmat double SP, names(l_)
svmat double SPN, names(n_)
gen year = 2025 + _n
graph bar (asis) l_2 l_3 l_4 if year == 2026, ///
    legend(order(1 "Ghana" 2 "Cote d'Ivoire" 3 "Senegal") rows(1)) ytitle("pp of growth") ///
    title("Impact on neighbours of a 1 pp growth shock in Nigeria, 2026", size(medium)) ///
    name(g_int_spill, replace) nodraw
twoway (line l_1 year, lcolor(navy) lwidth(medthick)) (line l_2 year, lcolor(cranberry)) ///
       (line l_3 year, lcolor(teal)) (line l_4 year, lcolor(orange)) (line n_2 year, lcolor(cranberry) lpattern(dash)), ///
    legend(order(1 "Nigeria" 2 "Ghana" 3 "Cote d'Ivoire" 4 "Senegal" 5 "Ghana, no linkage") rows(2) size(small)) ///
    yline(0, lcolor(gs10)) ytitle("pp of growth") xtitle("") ///
    title("Responses over time", size(medium)) name(g_int_path, replace) nodraw
graph combine g_int_spill g_int_path, cols(2) title("Regional spillovers from Nigeria") name(g_int, replace)
restore

* ------------------------------------------------------------------
* D. A common shock: oil price 30% lower from 2026, through the linked model
* ------------------------------------------------------------------
gen double lpoil_lo = cond(year >= 2026, lpoil + ln(0.7), lpoil)
macsim scenario oillow, override(lpoil=lpoil_lo)
macsim solve, scenario(oillow) begin(2025) end(2031)
preserve
keep if year >= 2025
foreach c of local ctys {
    gen double d_`c' = `c'_g_oillow - `c'_g_base
}
twoway (line d_NGA year, lcolor(navy) lwidth(medthick)) (line d_GHA year, lcolor(cranberry)) ///
       (line d_CIV year, lcolor(teal)) (line d_SEN year, lcolor(orange)), ///
    legend(order(1 "Nigeria" 2 "Ghana" 3 "Cote d'Ivoire" 4 "Senegal") rows(1)) yline(0, lcolor(gs10)) ///
    ytitle("growth, pp difference from baseline") xtitle("") ///
    title("Oil price 30% lower: effects through the linked model", size(medium)) name(g_int_oil, replace)
restore
foreach c of local ctys {
    macsim graph `c'_g, scenarios(base oillow) actual noband begin(2010) title("`c'") name(g_int_`c', replace) nodraw
}
graph combine g_int_NGA g_int_GHA g_int_CIV g_int_SEN, cols(2) title("Growth: baseline and lower oil price") name(g_int_fc, replace)
