* cgemod_equations_test.do: tests of cgemod equations (version 2.2.0)
* Run from the folder with the ancillary files: do cgemod_equations_test.do
* Expected values come from the Python implementation (cgemod 1.3.0), which uses the same equations.
version 15
clear all
set more off
capture log close _eqtest
log using cgemod_equations_test.log, replace text name(_eqtest)

cgemod samimport using cgemod_sam_ext.csv, name(EXT)
cgemod calibrate, sam(EXT) notable

* 1. Benchmark listing in the Results window and in all three formats
cgemod equations
assert r(blocks) == 46
assert r(equations) == 137
assert r(sections) == 0
cgemod equations, word(eqt_bench.docx) latex(eqt_bench.tex) excel(eqt_bench.xlsx) replace nodisplay
confirm file eqt_bench.docx
confirm file eqt_bench.tex
confirm file eqt_bench.xlsx
import excel using eqt_bench.xlsx, sheet("Equations") firstrow clear
assert _N == 46
import excel using eqt_bench.xlsx, sheet("SolverBlocks") firstrow clear
capture destring Equations, replace
quietly summarize Equations
assert r(sum) == 15
clear

* 2. Files are not overwritten without replace; extensions are added
capture cgemod equations, latex(eqt_bench.tex) nodisplay
assert _rc == 602
cgemod equations, latex(eqt_noext) replace nodisplay
confirm file eqt_noext.tex

* 3. After one simulation
cgemod sim, tm(*0) title(Tariffs removed) notable
cgemod equations, sim word(eqt_sim.docx) excel(eqt_sim.xlsx) latex(eqt_sim.tex) replace
assert r(sections) == 1
assert r(differ) == 0
confirm file eqt_sim.docx

* 4. Several scenarios, two with their own closure
cgemod scenario drop _all
cgemod scenario define free, tm(*0) description("All tariffs removed")
cgemod scenario define fixer, tm(*0) closure(exchange(fixed)) description("Tariffs removed, fixed exchange rate")
cgemod scenario define cash, pwm(C_OIL*1.3) closure(gsav(fixed) fiscal(transfers)) description("Oil price rise, savings returned as transfers")
cgemod scenario run, notable
cgemod equations, scenarios(_all) word(eqt_scen.docx) latex(eqt_scen.tex) excel(eqt_scen.xlsx) replace
assert r(sections) == 3
* fixer: the balance of payments determines FSAV; cash: income and spending change form and the fiscal rule is added
assert r(differ) == 4
cgemod equations, scenarios(fixer) nodisplay
assert r(sections) == 1 & r(differ) == 1
cgemod equations, sim scenarios(free cash) nodisplay
assert r(sections) == 3

* 5. Errors
capture cgemod equations, scenarios(nosuch) nodisplay
assert _rc == 111

* 6. A model with an unemployed factor and fixed government savings
cgemod calibrate, sam(EXT) unemployed(LAB) notable
cgemod equations, nodisplay
assert r(blocks) == 47 & r(equations) == 136

di as res _n "cgemod equations: all tests passed"
log close _eqtest
