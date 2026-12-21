* cgemod_nigeria_equations.do
* Nigeria 2021 SAM: full 42-sector model and 8-sector aggregate.
* For each model: import, balance, calibrate, check, benchmark equations,
* one simulation with its equations, then several scenarios with their equations.
* Run from the folder that holds SAM_NIGERIA_2021.xlsx and nga2021_map8.csv.

clear all
set more off
capture log close _nga
log using cgemod_nigeria_equations.log, replace text name(_nga)

* =====================================================================
* PART A. FULL MODEL (42 activities and commodities)
* Fuel (refined petroleum) is in the commodity cchem.
* =====================================================================

* A1. Import with the codes in column 2 as account names
cgemod samimport using "SAM_NIGERIA_2021.xlsx", labelcol(2) name(NGA)
* keep the account roles at once (later commands overwrite r()); tariff() makes mtax an import tariff
global roles activities(`r(activities)') commodities(`r(commodities)') factors(`r(factors)') households(`r(households)') enterprises(`r(enterprises)') government(`r(government)') row(`r(row)') savinv(`r(savinv)') taxes(`r(taxes)') tariff(`r(tariff)') margins(`r(margins)') stocks(`r(stocks)')

* A2. Balance and calibrate
cgemod sambalance, sam(NGA) name(NGA_bal)
cgemod calibrate, sam(NGA_bal) $roles frisch(-2)
cgemod describe
cgemod check

* A3. Benchmark equations (appendix)
cgemod equations, word(NGA42_equations.docx) latex(NGA42_equations.tex) excel(NGA42_equations.xlsx) replace nodisplay

* A4. One simulation: fuel subsidy removal (fuel price up 50%), then its equations
cgemod sim, tq(cchem+0.5) title(Fuel subsidy removal)
cgemod equations, sim word(NGA42_eq_fuel.docx) latex(NGA42_eq_fuel.tex) excel(NGA42_eq_fuel.xlsx) replace nodisplay

* A5. Several scenarios, some with their own closure
cgemod scenario drop _all
cgemod scenario define tariff50, tm(cchem*1.5) ///
    description("Tariff on refined petroleum raised by 50%")
cgemod scenario define subsidy_save, tq(cchem+0.5) ///
    description("Fuel subsidy removed; savings kept by government")
cgemod scenario define subsidy_cash, tq(cchem+0.5) closure(gsav(fixed) fiscal(transfers)) ///
    description("Fuel subsidy removed; savings returned to households as transfers")
cgemod scenario define subsidy_spend, tq(cchem+0.5) closure(gsav(fixed) fiscal(spending)) ///
    description("Fuel subsidy removed; savings spent on government consumption")
cgemod scenario define subsidy_fixer, tq(cchem+0.5) closure(exchange(fixed)) ///
    description("Fuel subsidy removed under a fixed exchange rate")
cgemod scenario run
cgemod scenario table

* A6. Equations for all scenarios (and for any subset)
cgemod equations, scenarios(_all) word(NGA42_eq_scenarios.docx) latex(NGA42_eq_scenarios.tex) excel(NGA42_eq_scenarios.xlsx) replace nodisplay
cgemod equations, scenarios(subsidy_cash subsidy_fixer) word(NGA42_eq_closures.docx) replace nodisplay

* =====================================================================
* PART B. AGGREGATED MODEL (8 sectors, nga2021_map8.csv)
* Fuel is inside manufacturing, cmanu.
* =====================================================================

* B1. Import and aggregate with the mapping file
cgemod samimport using "SAM_NIGERIA_2021.xlsx", labelcol(2) name(NGA8) map(nga2021_map8.csv)
global roles8 activities(`r(activities)') commodities(`r(commodities)') factors(`r(factors)') households(`r(households)') enterprises(`r(enterprises)') government(`r(government)') row(`r(row)') savinv(`r(savinv)') taxes(`r(taxes)') tariff(`r(tariff)') margins(`r(margins)') stocks(`r(stocks)')

* B2. Balance and calibrate
cgemod sambalance, sam(NGA8) name(NGA8_bal)
cgemod calibrate, sam(NGA8_bal) $roles8 frisch(-2)
cgemod describe
cgemod check

* B3. Benchmark equations
cgemod equations, word(NGA8_equations.docx) latex(NGA8_equations.tex) excel(NGA8_equations.xlsx) replace nodisplay

* B4. One simulation and its equations
cgemod sim, tq(cmanu+0.5) title(Manufactured goods (incl. fuel) price up 50%)
cgemod equations, sim word(NGA8_eq_fuel.docx) latex(NGA8_eq_fuel.tex) excel(NGA8_eq_fuel.xlsx) replace nodisplay

* B5. Scenarios
cgemod scenario drop _all
cgemod scenario define tariff50, tm(cmanu*1.5) ///
    description("Tariff on manufactures raised by 50%")
cgemod scenario define subsidy_save, tq(cmanu+0.5) ///
    description("Subsidy removed; savings kept by government")
cgemod scenario define subsidy_cash, tq(cmanu+0.5) closure(gsav(fixed) fiscal(transfers)) ///
    description("Subsidy removed; savings returned as transfers")
cgemod scenario define subsidy_spend, tq(cmanu+0.5) closure(gsav(fixed) fiscal(spending)) ///
    description("Subsidy removed; savings spent on government consumption")
cgemod scenario define subsidy_fixer, tq(cmanu+0.5) closure(exchange(fixed)) ///
    description("Subsidy removed under a fixed exchange rate")
cgemod scenario run
cgemod scenario table

* B6. Equations for the scenarios
cgemod equations, scenarios(_all) word(NGA8_eq_scenarios.docx) latex(NGA8_eq_scenarios.tex) excel(NGA8_eq_scenarios.xlsx) replace nodisplay

log close _nga
