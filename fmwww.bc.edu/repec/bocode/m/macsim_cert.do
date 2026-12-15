* macsim_cert.do -- certification script for macsim 1.5.0
* Run after installing the package:  do macsim_cert.do
* Every check is reported and the run continues after a failure;
* a summary of passed and failed checks is printed at the end.

clear all
set more off
version 15
macsim version

local tol 1e-6
global MS_NPASS 0
global MS_NFAIL 0
global MS_FAILS ""

capture program drop _ckv
program define _ckv
    * _ckv "label" `"condition"' [if]: condition must hold in every observation
    gettoken lab 0 : 0
    gettoken cond 0 : 0
    syntax [if]
    marksample touse, novarlist
    quietly count if `touse' & !(`cond')
    local nbad = r(N)
    if `nbad' == 0 global MS_NPASS = $MS_NPASS + 1
    else {
        global MS_NFAIL = $MS_NFAIL + 1
        global MS_FAILS `"$MS_FAILS "`lab'""'
        di as err `"  FAILED: `lab'  (`nbad' observations)"'
    }
end

capture program drop _cks
program define _cks
    * _cks "label" value expected tolerance: relative difference
    args lab val ex tl
    local v = `val'
    local d = reldif(`v', `ex')
    if `d' < `tl' global MS_NPASS = $MS_NPASS + 1
    else {
        global MS_NFAIL = $MS_NFAIL + 1
        global MS_FAILS `"$MS_FAILS "`lab'""'
        di as err `"  FAILED: `lab'"' "  value " %20.12g `v' "  expected " %20.12g `ex' "  reldif " %10.3e `d'
    }
end

capture program drop _cka
program define _cka
    * _cka "label" value expected tolerance: absolute difference
    args lab val ex tl
    local v = `val'
    local x = `ex'
    local d = abs(`v' - `x')
    if `d' < `tl' global MS_NPASS = $MS_NPASS + 1
    else {
        global MS_NFAIL = $MS_NFAIL + 1
        global MS_FAILS `"$MS_FAILS "`lab'""'
        di as err `"  FAILED: `lab'"' "  value " %20.12g `v' "  expected " %20.12g `x' "  absdiff " %10.3e `d'
    }
end

capture program drop _ckblock
program define _ckblock
    args lab rc
    if `rc' {
        global MS_NFAIL = $MS_NFAIL + 1
        global MS_FAILS `"$MS_FAILS "block `lab' stopped with r(`rc')""'
        di as err "  BLOCK `lab' STOPPED WITH ERROR r(`rc')"
    }
end

* ------------------------------------------------------------------
* 1. Agreement with Stata's -forecast- on an estimated model
* ------------------------------------------------------------------
di as txt _n "Block 1: Agreement with Stata's -forecast- on an estimated model"
capture noisily {
    clear
    set obs 60
    gen t = _n
    tsset t
    gen double g  = 10 + 0.5*t + 2*sin(t)
    gen double e1 = 0.5*sin(1.3*t)
    gen double e2 = 0.4*cos(0.7*t)
    gen double c = 60 in 1
    gen double i = 15 in 1
    gen double y = c + i + g in 1
    forvalues k = 2/60 {
        quietly replace i = 2 + 0.1*y[`k'-1] + e2 in `k'
        quietly replace y = (5 + 0.2*c[`k'-1] + e1 + i + g)/0.4 in `k'
        quietly replace c = y - i - g in `k'
    }
    regress c y L.c
    estimates store ec
    regress i L.y
    estimates store ei

    forecast create kc, replace
    forecast estimates ec
    forecast estimates ei
    forecast identity y = c + i + g
    forecast solve, prefix(f_) begin(41) end(60)

    macsim create kc
    macsim estimates ec ei
    macsim id y = c + i + g
    macsim solve, begin(41) end(60) suffix(_m)
    foreach v in c i y {
        _ckv "reldif(f_`v', `v'_m) < `tol'" `"reldif(f_`v', `v'_m) < `tol'"' if t >= 41
    }
}
local rc = _rc
_ckblock 1 `rc'

* ------------------------------------------------------------------
* 2. Analytic multiplier, targeting and optimal control (Keynesian cross)
* ------------------------------------------------------------------
di as txt _n "Block 2: Analytic multiplier, targeting and optimal control (Keynesian cross)"
capture noisily {
    clear
    set obs 30
    gen t = _n
    tsset t
    gen double g = 100
    gen double c = .
    gen double y = .
    gen double ytarget = 500
    macsim create cross
    macsim param b = 0.75
    macsim eq c = 10 + b*y
    macsim id y = c + g
    macsim solve, begin(1) end(30)
    _ckv "reldif(y_base, 440) < `tol'" `"reldif(y_base, 440) < `tol'"'
    macsim multiplier, shock(g) size(1) begin(1) end(30) vars(y c)
    matrix M = r(M)
    di as txt "  multiplier y(1) = " as res %20.15g M[1,1] as txt "   c(30) = " as res %20.15g M[30,2]
    _cks "M[1,1]" M[1,1] 4 `tol'
    _cks "M[30,2]" M[30,2] 3 `tol'
    macsim multiplier, shock(g) size(1) begin(1) end(30) vars(y c) method(newton)
    matrix MN = r(M)
    di as txt "  Newton multiplier y(1) = " as res %20.15g MN[1,1]
    _cks "Newton MN[1,1]" MN[1,1] 4 `tol'
    macsim scenario tgt, target(y=ytarget:g)
    macsim solve, scenario(tgt) begin(1) end(30)
    _ckv "reldif(y_tgt, 500) < `tol'" `"reldif(y_tgt, 500) < `tol'"'
    _ckv "reldif(g_tgt, 115) < `tol'" `"reldif(g_tgt, 115) < `tol'"'
    macsim control, instruments(g) targets(y=500) begin(2) end(30) replace
    _ckv "reldif(g_opt, 115) < 1e-4" `"reldif(g_opt, 115) < 1e-4"' if t >= 2
    macsim sensitivity, params(b) vars(y) begin(1) end(30) step(0.01)
    matrix S = r(elast)
    _cka "S[1,1]" S[1,1] 3 0.01
}
local rc = _rc
_ckblock 2 `rc'

* ------------------------------------------------------------------
* 3. Stability of an AR(2) equation
* ------------------------------------------------------------------
di as txt _n "Block 3: Stability of an AR(2) equation"
capture noisily {
    clear
    set obs 20
    gen t = _n
    tsset t
    gen double y = 1
    macsim create ar2
    macsim eq y = 1 + 0.5*L.y + 0.3*L2.y
    macsim stability, at(10)
    _cka "r(maxmod)" r(maxmod) 0.8520797660 1e-6
    _ckv "r(n_unstable) == 0" `"r(n_unstable) == 0"'
}
local rc = _rc
_ckblock 3 `rc'

* ------------------------------------------------------------------
* 4. Forward-looking QPM: stacked time vs reference values and Fair-Taylor
* ------------------------------------------------------------------
di as txt _n "Block 4: Forward-looking QPM: stacked time vs reference values and Fair-Taylor"
capture noisily {
    macsim template qpm, clear
    macsim multiplier, shock(shk_rs) transient begin(1996q1) end(2024q4) vars(ygap pie rs zgap)
    matrix M = r(M)
    matrix R = (-0.23102138, -0.09484653, 0.88850418, -0.47008566 \ ///
                -0.27259532, -0.17076137, 0.48205728, -0.20526927 \ ///
                -0.23239242, -0.22001410, 0.19274926, -0.02975143 \ ///
                -0.16577413, -0.24407104, -0.00152828, 0.07945365)
    forvalues h = 1/4 {
        forvalues k = 1/4 {
            _cka "M[`h',`k']" M[`h',`k'] R[`h',`k'] 1e-6
        }
    }
    gen double shk_rs1 = cond(t == tq(1996q1), 1, 0)
    macsim scenario rshock, override(shk_rs=shk_rs1)
    macsim solve, scenario(rshock) begin(1996q1) end(2024q4) re(stacked) suffix(_st)
    macsim solve, scenario(rshock) begin(1996q1) end(2024q4) re(fairtaylor) suffix(_ft) maxiter(2000)
    foreach v in ygap pie rs zgap {
        _ckv "abs(`v'_st - `v'_ft) < 1e-5" `"abs(`v'_st - `v'_ft) < 1e-5"' if t >= tq(1996q1)
    }
}
local rc = _rc
_ckblock 4 `rc'

* ------------------------------------------------------------------
* 5. Oil-exporter template: synthetic history and forecasts
* ------------------------------------------------------------------
di as txt _n "Block 5: Oil-exporter template: synthetic history and forecasts"
capture noisily {
    macsim template oilsoe, clear
    _cks "gdp[44]" gdp[44] 152.65872129 `tol'
    _cks "pie[44]" pie[44] 10.67409385 `tol'
    _cks "debt[44]" debt[44] 99.77614577 `tol'
    _cks "exr[44]" exr[44] 25.57501619 `tol'
    _cks "gdp[20]" gdp[20] 51.34163938 `tol'
    macsim solve, begin(2025) end(2040) suffix(_z)
    _cks "gdp_z[60]" gdp_z[60] 332.58166226 `tol'
    _cks "pie_z[60]" pie_z[60] 11.01273918 `tol'
    _cks "debt_z[60]" debt_z[60] 172.45514688 `tol'
    macsim addfactor, rule(hold)
    macsim solve, begin(2025) end(2040) suffix(_h)
    _cks "gdp_h[60]" gdp_h[60] 310.43333188 `tol'
    _cks "rate_h[60]" rate_h[60] 13.5498873 `tol'
    * solver variants give the same answer
    macsim solve, begin(2025) end(2040) suffix(_n) method(newton)
    macsim solve, begin(2025) end(2040) suffix(_b) method(broyden)
    _ckv "reldif(gdp_n, gdp_h) < `tol'" `"reldif(gdp_n, gdp_h) < `tol'"' if year >= 2025
    _ckv "reldif(gdp_b, gdp_h) < `tol'" `"reldif(gdp_b, gdp_h) < `tol'"' if year >= 2025
}
local rc = _rc
_ckblock 5 `rc'

* ------------------------------------------------------------------
* 6. Shapley attribution adds up
* ------------------------------------------------------------------
di as txt _n "Block 6: Shapley attribution adds up"
capture noisily {
    gen double poil_hi = poil*1.2
    gen double qoil_hi = qoil + 0.3
    macsim scenario boom, override(poil=poil_hi qoil=qoil_hi)
    macsim solve, scenario(boom) begin(2025) end(2040)
    macsim solve, begin(2025) end(2040) replace
    macsim attribute gdp, alt(boom) begin(2025) end(2040)
    matrix A = r(A1)
    forvalues h = 1/16 {
        _ckv "abs(A[`h',4]) < 1e-8" `"abs(A[`h',4]) < 1e-8"'
        _ckv "reldif(A[`h',3], gdp_boom[`=`h'+44'] - gdp_base[`=`h'+44']) < 1e-6" `"reldif(A[`h',3], gdp_boom[`=`h'+44'] - gdp_base[`=`h'+44']) < 1e-6"'
    }
}
local rc = _rc
_ckblock 6 `rc'

* ------------------------------------------------------------------
* 7. Save/load and EViews/modelflow round trips
* ------------------------------------------------------------------
di as txt _n "Block 7: Save/load and EViews/modelflow round trips"
capture noisily {
    tempfile f1 f2 f3
    macsim save using "`f1'", replace
    macsim clear
    macsim load using "`f1'"
    macsim solve, begin(2025) end(2040) suffix(_l)
    _ckv "reldif(gdp_l, gdp_h) < `tol'" `"reldif(gdp_l, gdp_h) < `tol'"' if year >= 2025
    macsim export eviews using "`f2'", replace
    macsim import eviews using "`f2'"
    macsim solve, begin(2025) end(2040) suffix(_e)
    _ckv "reldif(gdp_e, gdp_h) < `tol'" `"reldif(gdp_e, gdp_h) < `tol'"' if year >= 2025
    macsim load using "`f1'"
    macsim export modelflow using "`f3'", replace
    macsim import modelflow using "`f3'"
    macsim solve, begin(2025) end(2040) suffix(_mf)
    _ckv "reldif(gdp_mf, gdp_h) < `tol'" `"reldif(gdp_mf, gdp_h) < `tol'"' if year >= 2025
}
local rc = _rc
_ckblock 7 `rc'

* ------------------------------------------------------------------
* 8. Debt and climate templates
* ------------------------------------------------------------------
di as txt _n "Block 8: Debt and climate templates"
capture noisily {
    macsim template dsa, clear
    _cks "debt[35]" debt[35] 39.69774487 `tol'
    _cks "irate[35]" irate[35] 5.52952053 `tol'
    macsim solve, begin(2025) end(2050)
    _cks "debt_base[61]" debt_base[61] 34.87175597 `tol'
    macsim stochastic, reps(100) begin(2025) end(2050) seed(2026)
    _ckv "debt_lo <= debt_hi" `"debt_lo <= debt_hi"' if year >= 2025
    macsim template climate, clear
    _cks "temp[25]" temp[25] 1.37507045 `tol'
    macsim solve, begin(2025) end(2100)
    macsim solve, scenario(policy) begin(2025) end(2100)
    _cks "temp_base[101]" temp_base[101] 2.59834409 `tol'
    _cks "temp_policy[101]" temp_policy[101] 1.83684922 `tol'
    _cks "gdp_policy[101]" gdp_policy[101] 455.25484839 `tol'
}
local rc = _rc
_ckblock 8 `rc'

* ------------------------------------------------------------------
* 9. Remaining commands run cleanly
* ------------------------------------------------------------------
di as txt _n "Block 9: Remaining commands run cleanly"
capture noisily {
    macsim template oilsoe, clear
    macsim describe
    macsim blocks
    macsim validate
    macsim validate, static
    macsim addfactor
    macsim stability, at(2024)
    macsim solve, begin(2025) end(2040)
    macsim stochastic, reps(50) begin(2025) end(2040) seed(1) coefficients
    gen double poil_lo = poil*0.7
    macsim scenario slump, override(poil=poil_lo)
    macsim solve, scenario(slump) begin(2025) end(2040)
    macsim explain gdp, from(_base) to(_slump) begin(2025) end(2027)
    macsim scenario list
}
local rc = _rc
_ckblock 9 `rc'

* ------------------------------------------------------------------
* 10. VAR and SVAR: forecasts against fcast, impulse responses against irf
* ------------------------------------------------------------------
di as txt _n "Block 10: VAR and SVAR against fcast and irf"
capture noisily {
    clear
    set seed 2026
    set obs 200
    gen t = _n
    tsset t
    gen double y1 = 0
    gen double y2 = 0
    gen double u1 = rnormal()
    gen double u2 = rnormal()
    forvalues k = 3/200 {
        quietly replace y1 = 0.5*y1[`k'-1] + 0.1*y2[`k'-1] - 0.1*y1[`k'-2] + u1 in `k'
        quietly replace y2 = 0.2*y1[`k'-1] + 0.4*y2[`k'-1] + 0.5*u1 + u2 in `k'
    }
    var y1 y2 if t <= 190, lags(1/2)
    fcast compute f_, step(10)
    macsim create v1
    macsim estimates
    macsim solve, begin(191) end(200) suffix(_m)
    foreach v in y1 y2 {
        _ckv "VAR forecast `v'" `"reldif(f_`v', `v'_m) < 1e-6"' if t >= 191
    }
    irf create o1, set(mscert_irf, replace) step(6)
    macsim create v2
    macsim estimates, cholesky
    macsim multiplier, shock(shk_y1) size(1) transient begin(150) end(156) vars(y1 y2)
    matrix M = r(M)
    preserve
    use mscert_irf.irf, clear
    keep if irfname == "o1" & impulse == "y1" & response == "y2"
    sort step
    forvalues h = 0/6 {
        local o`h' = oirf[`h'+1]
    }
    restore
    forvalues h = 0/6 {
        _cka "VAR oirf y1->y2 step `h'" M[`h'+1,2] `o`h'' 1e-6
    }
    matrix A = (1, 0 \ ., 1)
    matrix B = (., 0 \ 0, .)
    svar y1 y2 if t <= 190, lags(1/2) aeq(A) beq(B)
    irf create s1, step(6)
    macsim create v3
    macsim estimates
    macsim multiplier, shock(shk_y1) size(1) transient begin(150) end(156) vars(y1 y2)
    matrix M = r(M)
    preserve
    use mscert_irf.irf, clear
    keep if irfname == "s1" & impulse == "y1" & response == "y2"
    sort step
    forvalues h = 0/6 {
        local s`h' = sirf[`h'+1]
    }
    restore
    forvalues h = 0/6 {
        _cka "SVAR sirf y1->y2 step `h'" M[`h'+1,2] `s`h'' 1e-6
    }
}
local rc = _rc
_ckblock 10 `rc'

* ------------------------------------------------------------------
* 11. VEC model: forecasts against fcast
* ------------------------------------------------------------------
di as txt _n "Block 11: VEC against fcast"
capture noisily {
    clear
    set seed 7
    set obs 200
    gen t = _n
    tsset t
    gen double x2 = 0
    gen double x1 = 0
    forvalues k = 2/200 {
        quietly replace x2 = x2[`k'-1] + rnormal() in `k'
        quietly replace x1 = 0.5*x1[`k'-1] + 0.5*x2[`k'] + 0.5*rnormal() in `k'
    }
    vec x1 x2 if t <= 190, lags(2) rank(1)
    fcast compute g_, step(10)
    macsim create ve
    macsim estimates
    macsim solve, begin(191) end(200) suffix(_m)
    foreach v in x1 x2 {
        _ckv "VEC forecast `v'" `"reldif(g_`v', `v'_m) < 1e-6"' if t >= 191
    }
}
local rc = _rc
_ckblock 11 `rc'

* ------------------------------------------------------------------
* 12. DSGE: imported solution reproduces the policy and transition matrices
* ------------------------------------------------------------------
di as txt _n "Block 12: DSGE import"
capture noisily {
    clear
    set seed 11
    set obs 200
    gen t = _n
    tsset t
    gen double z = 0
    quietly replace z = 0.8*z[_n-1] + rnormal() in 2/l
    gen double y = z
    dsge (y = z) (F.z = {rho}*z, state), nolog
    estat policy
    matrix G = r(policy)
    estat transition
    matrix H = r(transition)
    macsim create d1
    macsim dsge, prefix(m_)
    macsim multiplier, shock(shk_m_z) size(1) transient begin(150) end(155) vars(m_y m_z)
    matrix M = r(M)
    forvalues h = 0/5 {
        local ex = G[1,1]*H[1,1]^`h'
        _cka "DSGE response of y, step `h'" M[`h'+1,1] `ex' 1e-8
    }
}
local rc = _rc
_ckblock 12 `rc'

* ------------------------------------------------------------------
* 13. Linking country models and Dynare export
* ------------------------------------------------------------------
di as txt _n "Block 13: model linking and Dynare export"
capture noisily {
    clear
    set obs 30
    gen t = _n
    tsset t
    gen double g = 100
    macsim create cross
    macsim param b = 0.75
    macsim eq c = 10 + b*y
    macsim id y = c + g
    tempfile mf df
    macsim save using "`mf'", replace
    macsim create world
    macsim link using "`mf'", prefix(a_) shared(g)
    macsim link using "`mf'", prefix(b_) shared(g)
    foreach v in a_c a_y b_c b_y {
        gen double `v' = .
    }
    macsim solve, begin(1) end(30)
    _ckv "linked model a" `"reldif(a_y_base, 440) < 1e-6"'
    _ckv "linked model b" `"reldif(b_y_base, 440) < 1e-6"'
    macsim param a_b = 0.5
    macsim solve, begin(1) end(30) suffix(_p)
    _ckv "linked parameter a" `"reldif(a_y_p, 220) < 1e-6"'
    _ckv "linked parameter b" `"reldif(b_y_p, 440) < 1e-6"'
    macsim export dynare using "`df'", replace
    confirm file "`df'"
    global MS_NPASS = $MS_NPASS + 1
}
local rc = _rc
_ckblock 13 `rc'

* ------------------------------------------------------------------
* 14. Out-of-sample backtest
* ------------------------------------------------------------------
di as txt _n "Block 14: out-of-sample backtest"
capture noisily {
    clear
    set obs 40
    gen t = _n
    tsset t
    gen double y = 10 in 1
    quietly replace y = 1 + 0.5*y[_n-1] in 2/l
    macsim create ar1
    macsim eq y = 1 + 0.5*L.y
    macsim backtest y, from(5) to(25) horizon(3)
    matrix BT = r(backtest)
    _cka "backtest model RMSE h1" BT[1,2] 0 1e-8
    _cka "backtest model RMSE h3" BT[3,2] 0 1e-8
    local rwpos = (BT[1,4] > 0)
    _cka "backtest random-walk RMSE positive" `rwpos' 1 0.5
    _cka "backtest origins" r(origins) 21 0.5
}
local rc = _rc
_ckblock 14 `rc'

* ------------------------------------------------------------------
* 15. Panels: country-by-country estimation and solution; WEO import
* ------------------------------------------------------------------
di as txt _n "Block 15: panels and WEO import"
capture noisily {
    * three countries with different consumption functions
    clear
    set obs 90
    gen cid = ceil(_n/30)
    label define cid 1 "AAA" 2 "BBB" 3 "CCC"
    label values cid cid
    bysort cid: gen year = 1990 + _n
    xtset cid year
    set seed 99
    gen double g = 50 + 10*runiform()
    gen double a = cond(cid == 1, 10, cond(cid == 2, 20, 30))
    gen double b = cond(cid == 1, 0.5, cond(cid == 2, 0.6, 0.7))
    gen double y = (a + g)/(1 - b)
    gen double c = y - g
    local stub mscert_panel
    foreach u in AAA BBB CCC {
        capture erase `stub'_`u'.mdl
    }
    macsim panel, stub(`stub'): regress c y
    macsim panel, stub(`stub'): macsim id y = c + g
    macsim panel, stub(`stub'): macsim solve, begin(2016) end(2020) suffix(_s)
    _cka "panel: units completed" r(N_units) 3 0.5
    _ckv "panel: country-specific models" `"reldif(y_s, y) < 1e-6"' if year >= 2016
    macsim panel, stub(`stub'): macsim multiplier, shock(g) size(1) begin(2016) end(2020) vars(y)
    matrix MB = r(M_BBB)
    matrix MC = r(M_CCC)
    _cka "panel: multiplier BBB" MB[1,1] 2.5 1e-6
    _cka "panel: multiplier CCC" MC[1,1] 3.333333333 1e-6
    * one common model, country effects through add-factors
    replace b = 0.6
    replace y = (a + g)/(1 - b)
    replace c = y - g
    macsim create common
    macsim eq c = 10 + 0.6*y
    macsim id y = c + g
    macsim panel: macsim addfactor, hend(2015) rule(hold)
    macsim panel: macsim solve, begin(2016) end(2020) suffix(_h)
    _ckv "panel: common model with add-factors" `"reldif(y_h, y) < 1e-6"' if year >= 2016
    * completeness check: drop a country with a gap
    replace g = . if cid == 3 & year == 2000
    macsim xtcheck g y c, from(1991) to(2020) drop
    _cka "xtcheck: complete units kept" r(N_kept) 2 0.5
    quietly levelsof cid, local(cl)
    _cka "xtcheck: incomplete unit dropped" `: word count `cl'' 2 0.5
    * WEO import from a file in the IMF layout
    clear
    set obs 5
    gen str12 A = ""
    gen str12 B = ""
    gen str12 C = ""
    gen str12 D = ""
    gen str12 E = ""
    replace A = "COUNTRY.ID" in 1
    replace B = "INDICATOR.ID" in 1
    replace C = "2020" in 1
    replace D = "2021" in 1
    replace E = "2022" in 1
    replace A = "NGA" in 2/3
    replace A = "GHA" in 4/5
    replace B = "NGDP_R" in 2
    replace B = "PCPIPCH" in 3
    replace B = "NGDP_R" in 4
    replace B = "PCPIPCH" in 5
    replace C = "1" in 2
    replace D = "2" in 2
    replace E = "3" in 2
    replace C = "10" in 3
    replace D = "11" in 3
    replace E = "12" in 3
    replace C = "4" in 4
    replace D = "5" in 4
    replace E = "6" in 4
    replace C = "7" in 5
    replace D = "n/a" in 5
    replace E = "9" in 5
    export excel using mscert_weo.xlsx, sheet("Countries") replace
    clear
    macsim data weo using mscert_weo.xlsx, indicators(NGDP_R PCPIPCH) names(gdp pie)
    quietly summarize gdp if iso == "GHA" & year == 2021
    _cka "WEO import value" r(mean) 5 1e-8
    quietly count if missing(pie) & iso == "GHA" & year == 2021
    _cka "WEO import n/a as missing" r(N) 1 0.5
    _cka "WEO import panel size" _N 6 0.5
    * one command for all sources (offline: the bundled WEO panel)
    macsim data get gdp pie debt poil, countries(NGA GHA KEN) years(2000:2031) nowdi clear
    _cka "data get: panel size" _N 96 0.5
    quietly count if missing(gdp) | missing(pie) | missing(debt) | missing(poil)
    _cka "data get: complete series" r(N) 0 0.5
    macsim data get gdp pie, countries(NGA) years(2000:2035) nowdi holdall clear
    _cka "data get: held to the horizon" gdp[36] gdp[32] 1e-8
}
local rc = _rc
_ckblock 15 `rc'

* ------------------------------------------------------------------
* 16. Panel estimators: MG, PMG, DFE, CCE, quantile; unit-specific models
* ------------------------------------------------------------------
di as txt _n "Block 16: panel estimators"
capture noisily {
    clear
    set seed 123
    set obs 600
    gen cid = ceil(_n/60)
    bysort cid: gen year = 1960 + _n
    xtset cid year
    gen double phi = -(0.2 + 0.04*cid)
    gen double c0 = 0.05*cid
    gen double x = 0
    by cid: replace x = x[_n-1] + rnormal() if _n > 1
    gen double y = 0.5*x
    by cid: replace y = y[_n-1] + phi*(y[_n-1] - 0.5*x[_n-1]) + 0.3*(x - x[_n-1]) + c0 + 0.1*rnormal() if _n > 1
    * pooled mean group: common long run 0.5
    macsim create p1
    macsim xt y, method(pmg) lr(x) sr(D.x)
    matrix TH = e(theta)
    _cka "PMG long-run coefficient" TH[1,1] 0.5 0.02
    * mean group equals the average of unit regressions
    macsim create p2
    macsim xt y, method(mg) lr(x) sr(D.x)
    local mgdx = _b[D.x]
    matrix TH = e(theta)
    _cka "MG long-run coefficient" TH[1,1] 0.5 0.03
    preserve
    statsby bdx = _b[D.x], by(cid) clear nodots: regress D.y L.y L.x D.x
    quietly summarize bdx
    local avg = r(mean)
    restore
    _cka "MG equals mean of unit OLS" `mgdx' `avg' 1e-8
    * dynamic fixed effects equals xtreg, fe
    macsim create p3
    macsim xt y, method(dfe) lr(x) sr(D.x)
    local dfe = _b[D.x]
    quietly xtreg D.y L.y L.x D.x, fe
    _cka "DFE equals xtreg, fe" `dfe' _b[D.x] 1e-10
    * unit-specific models from PMG, then solved for every unit
    forvalues i = 1/10 {
        capture erase mscert_pmg__`i'.mdl
    }
    macsim xt y, method(pmg) lr(x) sr(D.x) stub(mscert_pmg)
    macsim panel, stub(mscert_pmg): macsim solve, begin(2001) end(2020) suffix(_p)
    _cka "PMG unit models solved" r(N_failed) 0 0.5
    * common correlated effects: slope 0.8 with a common factor correlated with x
    gen double f = 0
    by cid: replace f = rnormal() if _n >= 1
    bysort year (cid): replace f = f[1]
    sort cid year
    xtset cid year
    gen double lam = 0.5 + 0.1*cid
    gen double x2 = lam*f + rnormal()
    gen double y2 = 1 + 0.8*x2 + lam*f + 0.2*rnormal()
    macsim create p4
    macsim xt y2 x2, method(cce)
    _cka "CCE slope" _b[x2] 0.8 0.05
    * panel quantile regression (median), fixed effects
    gen double y3 = cid + 0.7*x2 + rnormal()
    macsim create p5
    macsim xt y3 x2, method(qreg) quantile(0.5)
    _cka "panel median regression slope" _b[x2] 0.7 0.1
    * fixed and random effects, system GMM run and import
    macsim create p6
    macsim xt y3 x2, method(fe) noimport
    macsim xt y3 x2, method(re) noimport
    macsim xt y L.x, method(sysgmm) noimport
    global MS_NPASS = $MS_NPASS + 1
}
local rc = _rc
_ckblock 16 `rc'

* ------------------------------------------------------------------
* 17. Offline import of the user's own files, in several layouts
* ------------------------------------------------------------------
di as txt _n "Block 17: offline import of the user's own files"
capture noisily {
    findfile weo_panel.dta
    local wp `"`r(fn)'"'
    * (a) World Bank DataBank layout: wide by year, series columns, '..' for missing, a footer line
    use iso year gdp debt if inlist(iso, "NGA", "GHA", "CIV") & inrange(year, 2000, 2005) using `"`wp'"', clear
    rename (gdp debt) (v1 v2)
    reshape long v, i(iso year) j(s)
    gen str80 scode = cond(s == 1, "NY.GDP.MKTP.KN", "GC.DOD.TOTL.GD.ZS")
    gen str80 sname = cond(s == 1, "GDP (constant LCU)", "Central government debt, total (% of GDP)")
    gen str80 cname = cond(iso == "NGA", "Nigeria", cond(iso == "GHA", "Ghana", "Cote d'Ivoire"))
    gen str40 vs = strofreal(v, "%20.10g")
    replace vs = ".." if missing(v) | (iso == "GHA" & year == 2003) | (iso == "NGA" & year == 2005)
    drop v s
    reshape wide vs, i(iso scode) j(year)
    order cname iso sname scode vs*
    gen long o = _n
    set obs `=_N + 2'
    replace o = 0 in `=_N - 1'
    replace o = 999 in `=_N'
    sort o
    replace cname = "Country Name" in 1
    replace iso = "Country Code" in 1
    replace sname = "Series Name" in 1
    replace scode = "Series Code" in 1
    forvalues y = 2000/2005 {
        replace vs`y' = "`y' [YR`y']" in 1
    }
    replace cname = "Data from database: World Development Indicators" in L
    drop o
    export delimited using mscert_wdi.csv, novarnames quote replace
    macsim data import using mscert_wdi.csv, fill(none) clear
    confirm variable gdp debt
    quietly levelsof iso, local(L) clean
    local ok = ("`L'" == "CIV GHA NGA")
    _cka "import WDI layout: countries matched" `ok' 1 0.5
    rename (gdp debt) (gdp_i debt_i)
    merge 1:1 iso year using `"`wp'"', keep(match) keepusing(gdp debt) nogenerate
    _ckv "import WDI layout: values (gdp)" `"reldif(gdp_i, gdp) < 1e-8"' if !(iso == "GHA" & year == 2003) & !(iso == "NGA" & year == 2005)
    _ckv "import WDI layout: values (debt)" `"reldif(debt_i, debt) < 1e-8"' if !(iso == "GHA" & year == 2003) & !(iso == "NGA" & year == 2005)
    _ckv "import WDI layout: .. read as missing" `"missing(gdp_i)"' if (iso == "GHA" & year == 2003) | (iso == "NGA" & year == 2005)
    * default: interior gaps interpolated; holdall carries the last value forward
    macsim data import using mscert_wdi.csv, holdall clear
    sort iso year
    _ckv "import: interior gap interpolated" `"reldif(gdp, (gdp[_n-1] + gdp[_n+1])/2) < 1e-10"' if iso == "GHA" & year == 2003
    _ckv "import: last value held forward" `"gdp == gdp[_n-1]"' if iso == "NGA" & year == 2005
    _ckv "import: no gaps left" `"!missing(gdp)"'
    _ckv "flag: interpolated" `"_f_gdp == 1"' if iso == "GHA" & year == 2003
    _ckv "flag: held forward" `"_f_gdp == 2"' if iso == "NGA" & year == 2005
    _ckv "flag: data" `"_f_gdp == 0"' if !(iso == "GHA" & year == 2003) & !(iso == "NGA" & year == 2005)
    sort cid year
    xtset cid year
    macsim data show gdp debt, excel(mscert_show.xlsx) replace
    confirm file mscert_show.xlsx
    capture erase mscert_show.xlsx
    * (b) long Excel sheet with World Bank country names and own variable names
    use iso year pie debt if inlist(iso, "EGY", "KOR", "TUR") & inrange(year, 2010, 2015) using `"`wp'"', clear
    gen str30 Country = cond(iso == "EGY", "Egypt, Arab Rep.", cond(iso == "KOR", "Korea, Rep.", "Turkiye"))
    rename (year pie debt) (Year inflation public_debt)
    drop iso
    order Country Year
    export excel using mscert_long.xlsx, firstrow(variables) replace
    macsim data import using mscert_long.xlsx, clear
    quietly levelsof iso, local(L) clean
    local ok = ("`L'" == "EGY KOR TUR")
    _cka "import long Excel: names matched to ISO" `ok' 1 0.5
    merge 1:1 iso year using `"`wp'"', keep(match) keepusing(pie debt) nogenerate
    _ckv "import long Excel: values" `"reldif(inflation, pie) < 1e-6 & reldif(public_debt, debt) < 1e-6"'
    * (c) one country's quarterly series in a CSV file
    clear
    set obs 40
    gen str8 date = string(2001 + floor((_n - 1)/4)) + "Q" + string(mod(_n - 1, 4) + 1)
    gen double y = _n
    export delimited using mscert_q.csv, replace
    macsim data import using mscert_q.csv, unit(NGA) clear
    _cka "import quarterly: periods" _N 40 0.5
    local ok = (t[1] == tq(2001q1))
    _cka "import quarterly: first period" `ok' 1 0.5
    local ok = (iso[1] == "NGA")
    _cka "import quarterly: country" `ok' 1 0.5
    _cka "import quarterly: values" y[40] 40 1e-10
    * (d) macsim data get from the user's file, without internet
    macsim data get inflation public_debt, from(mscert_long.xlsx) fromonly clear
    merge 1:1 iso year using `"`wp'"', keep(match) keepusing(pie debt) nogenerate
    _ckv "data get from(): own variable names" `"reldif(inflation, pie) < 1e-6 & reldif(public_debt, debt) < 1e-6"'
    macsim data get gdp debt, from(mscert_wdi.csv) offline clear
    _ckv "flag: other source (spliced)" `"_f_gdp == 3"' if (iso == "GHA" & year == 2003) | (iso == "NGA" & year == 2005)
    _ckv "flag: own data" `"_f_gdp == 0"' if !(iso == "GHA" & year == 2003) & !(iso == "NGA" & year == 2005)
    rename (gdp debt) (gdp_i debt_i)
    merge 1:1 iso year using `"`wp'"', keep(match) keepusing(gdp debt) nogenerate
    _cka "data get from(): years of the file" _N 18 0.5
    _ckv "data get from(): own data, gap spliced offline" `"reldif(gdp_i, gdp) < 1e-8 & reldif(debt_i, debt) < 1e-8"'
    foreach f in mscert_wdi.csv mscert_long.xlsx mscert_q.csv {
        capture erase `f'
    }
}
local rc = _rc
_ckblock 17 `rc'

* ------------------------------------------------------------------
* 18. Bayesian regression and Minnesota BVAR
* ------------------------------------------------------------------
di as txt _n "Block 18: Bayesian regression and BVAR"
capture noisily {
    clear
    set seed 2026
    set obs 200
    gen t = _n
    tsset t
    gen double e1 = rnormal()
    gen double e2 = rnormal()
    gen double y1 = 0
    gen double y2 = 0
    forvalues i = 2/200 {
        quietly replace y1 = 0.5*y1[`i'-1] + 0.2*y2[`i'-1] + e1[`i'] in `i'
        quietly replace y2 = 0.1*y1[`i'-1] + 0.6*y2[`i'-1] + e2[`i'] in `i'
    }
    gen double x = rnormal()
    gen double z = 1 + 2*x + rnormal()
    * no prior: posterior mean equals OLS, and the equation enters the model
    macsim create b1
    macsim breg z x
    local bb = _b[x]
    local bc = _b[_cons]
    macsim solve, begin(2) end(200) suffix(_s)
    _ckv "breg equation in the model" `"abs(z_s - (`bc' + `bb'*x)) < 1e-8"' if t >= 2
    quietly regress z x
    _cka "breg without prior equals OLS" `bb' _b[x] 1e-8
    * a tight prior: posterior equals the prior
    macsim create b2
    macsim breg z x, prior(x 3 1e-6)
    _cka "breg with a tight prior equals the prior" _b[x] 3 1e-4
    * Gibbs sampler with a diffuse prior
    macsim create b3
    macsim breg z x, draws(3000) burnin(500) rseed(11)
    local bg = _b[x]
    quietly regress z x
    _cka "breg Gibbs sampler, diffuse prior" `bg' _b[x] 0.01
    * BVAR: a loose prior reproduces var
    macsim create v1
    macsim bvar y1 y2, lags(2) tightness(1e6)
    local a1 = _b[y1:L.y1]
    local a2 = _b[y2:L2.y1]
    local a3 = _b[y1:_cons]
    quietly var y1 y2, lags(1/2)
    _cka "BVAR loose prior = var (y1:L.y1)" `a1' _b[y1:L.y1] 1e-6
    _cka "BVAR loose prior = var (y2:L2.y1)" `a2' _b[y2:L2.y1] 1e-6
    _cka "BVAR loose prior = var (y1:_cons)" `a3' _b[y1:_cons] 1e-6
    * a tight prior gives the prior mean (random walk)
    macsim create v2
    macsim bvar y1 y2, lags(2) tightness(1e-6)
    _cka "BVAR tight prior: own lag" _b[y1:L.y1] 1 1e-4
    _cka "BVAR tight prior: other lag" _b[y1:L.y2] 0 1e-4
    * Minnesota prior with orthogonalized shocks, imported and solved
    macsim create v3
    macsim bvar y1 y2, lags(2) whitenoise cholesky
    macsim solve, begin(10) end(200) suffix(_b)
    global MS_NPASS = $MS_NPASS + 1
}
local rc = _rc
_ckblock 18 `rc'

* ------------------------------------------------------------------
* 19. Empirical Bayes panel and New Keynesian template
* ------------------------------------------------------------------
di as txt _n "Block 19: empirical Bayes panel and New Keynesian template"
capture noisily {
    clear
    set seed 5
    set obs 400
    gen cid = ceil(_n/20)
    bysort cid: gen year = 2000 + _n
    xtset cid year
    gen double bi = 1 + 0.3*rnormal()
    by cid: replace bi = bi[1]
    gen double x = rnormal()
    gen double y = 2 + bi*x + rnormal()
    macsim create e1
    macsim xt y x, method(mg) noimport
    matrix BM = e(b_i)
    macsim xt y x, method(ebayes) noimport
    matrix BE = e(b_i)
    _cka "empirical Bayes mean slope" _b[x] 1 0.15
    mata: _m = st_matrix("BM")
    mata: _e = st_matrix("BE")
    mata: st_numscalar("SDR", sqrt(variance(_e[., 1])) / sqrt(variance(_m[., 1])))
    local ok = (scalar(SDR) < 1)
    _cka "empirical Bayes shrinks the unit slopes" `ok' 1 0.5
    forvalues i = 1/20 {
        capture erase mscert_eb__`i'.mdl
    }
    macsim xt y x, method(ebayes) stub(mscert_eb)
    macsim panel, stub(mscert_eb): macsim solve, begin(2001) end(2020) suffix(_e)
    _cka "empirical Bayes unit models solved" r(N_failed) 0 0.5
    forvalues i = 1/20 {
        capture erase mscert_eb__`i'.mdl
    }
    * New Keynesian model: impulse responses to a policy-rate shock (stacked time)
    macsim template nk, clear
    macsim multiplier, shock(shk_rs) transient begin(1996q1) end(2024q4) vars(ygap pie rs rr)
    matrix M = r(M)
    matrix R = (-1.9842732707, -0.4083595830, 0.7418279400, 0.9538807238 \ ///
                -1.0303925470, -0.2120527838, 0.3852160848, 0.4953307606 \ ///
                -0.5350617864, -0.1101146758, 0.2000348382, 0.2572151384 \ ///
                -0.2778466479, -0.0571803002, 0.1038740024, 0.1335665634)
    forvalues h = 1/4 {
        forvalues k = 1/4 {
            _cka "NK M[`h',`k']" M[`h',`k'] R[`h',`k'] 1e-6
        }
    }
}
local rc = _rc
_ckblock 19 `rc'

* ------------------------------------------------------------------
* Summary
* ------------------------------------------------------------------
di as txt _n "{hline 60}"
di as txt "macsim certification: " as res $MS_NPASS as txt " checks passed, " as res $MS_NFAIL as txt " failed"
if $MS_NFAIL > 0 {
    di as err "Failed checks:"
    foreach f of global MS_FAILS {
        di as err "  `f'"
    }
}
else di as res "macsim certification: all tests passed"
di as txt "{hline 60}"
