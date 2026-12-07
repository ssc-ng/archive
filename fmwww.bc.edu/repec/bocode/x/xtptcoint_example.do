* xtptcoint_example.do  version 1.0.0  03dec2026
* Worked example for xtptcoint urt, test, ecm, causality, csardl and xtptcointplot
* Dr Merwan Roudane, merwanroudane920@gmail.com, https://github.com/merwanroudane
*
* Simulated panel: 12 "countries", 100 years. Units 1-6 follow an asymmetric
* ESTAR (EO 2014, eq. 2.1): close to a random walk near equilibrium, faster
* reversion below it than above. Units 7-12 are random walks. A common shock
* makes the units cross-sectionally dependent.
*
* Set the local below to 1 to export every graph as PNG into the current folder.

local export 0

clear
set more off
set seed 777
set obs 1200
gen id = ceil(_n/100)
bysort id: gen year = 1920 + _n
xtset id year
gen f = rnormal() if id == 1
bysort year (id): replace f = f[1]
gen e = 0.6*f + rnormal()
gen y = e if year == 1921
bysort id (year): replace y = y[_n-1] + (1-exp(-0.8*y[_n-1]^2)) *        ///
    ((1/(1+exp(-2*y[_n-1])))*(-0.05) + (1-1/(1+exp(-2*y[_n-1])))*(-0.7)) ///
    * y[_n-1] + e if _n > 1 & id <= 6
bysort id (year): replace y = y[_n-1] + e if _n > 1 & id > 6
label define cty 1 "Austria" 2 "Belgium" 3 "Denmark" 4 "Finland" 5 "France"  ///
    6 "Germany" 7 "Greece" 8 "Ireland" 9 "Italy" 10 "Netherlands" 11 "Portugal" 12 "Spain"
label values id cty
drop f e

* ---------------------------------------------------------------------------
* 1. Ucar-Omay (2009): panel KSS test against symmetric ESTAR
* ---------------------------------------------------------------------------
xtptcoint urt y, method(uo) reps(499) seed(1)
display "t-bar = " r(tbar) "   bootstrap p = " r(p_tbar)
matrix list r(units)

* the same with UO (2009) eq. (12) in the bootstrap, and without bootstrap
xtptcoint urt y, method(uo) reps(499) seed(1) bootdet(paper) nounits
xtptcoint urt y, method(uo) nobootstrap nounits

* detrended data, AIC lags and simulated finite-sample critical values
xtptcoint urt y, method(uo) trend ic(aic) maxlags(4) nobootstrap cvsim(1000) nounits
matrix list r(cv_sim)

* ---------------------------------------------------------------------------
* 2. Emirmahmutoglu-Omay (2014): panel AESTAR test, symmetry test and SPSM
* ---------------------------------------------------------------------------
xtptcoint urt y, method(eo) reps(499) seed(1) spsm
display "F-bar = " r(Fbar) " (p = " r(p_Fbar) ")   t-bar_as = " r(tbar_as) " (p = " r(p_tbar_as) ")"
matrix list r(spsm)

* ---------------------------------------------------------------------------
* 3. Graphs (results of the last test are kept for xtptcointplot)
* ---------------------------------------------------------------------------
xtptcointplot
foreach g in dist units pvalues transition asymmetry series spsm {
    if (`export') xtptcointplot `g', export("xtptcoint_eo_`g'.png")
    else xtptcointplot `g'
}
xtptcointplot transition, byunit
if (`export') xtptcointplot all, export("xtptcoint_eo_dashboard.png")

* graphs straight from the test command
xtptcoint urt y, method(uo) reps(499) seed(1) spsm nounits graph
xtptcoint urt y, method(uo) reps(199) seed(1) nounits plot(units transition)

* ---------------------------------------------------------------------------
* 4. Without the symmetry bootstrap (faster), lags fixed at 1, no constant
* ---------------------------------------------------------------------------
xtptcoint urt y, method(eo) lags(1) noconstant reps(199) seed(2) notas nounits

* ---------------------------------------------------------------------------
* 5. Beyaert-Camacho (2008): panel TAR unit-root and convergence tests
* ---------------------------------------------------------------------------
* Simulated log GDP per capita of 9 countries, 1950-2004: a common trend plus
* a deviation g that reverts to zero (convergence) except when the UK change
* over the last periods is below a threshold (regime I: unit root).
clear
set seed 2008
mata:
N = 9
n = 55
G = J(n, N, 0)
G[1, .] = rnormal(1, N, 0, 0.3)
G[2, .] = G[1, .] + rnormal(1, N, 0, 0.02)
f = rnormal(n, 1, 0, 0.015)
for (t = 3; t <= n; t++) {
    z = G[t-1, 9] - G[t-2, 9]
    rho = J(1, N, -0.35)
    if (z < -0.005) rho = J(1, N, 0)
    G[t, .] = G[t-1, .] + rho :* G[t-1, .] + rnormal(1, N, 0, 0.02) + 0.5 * f[t] * (runiform(1, N) :- 0.5)
}
Y = G :+ (9 :+ 0.025 * (0::n-1))
st_addobs(n * N)
st_store(., st_addvar("double", "lgdppc"), vec(Y))
end
gen id = ceil(_n/55)
bysort id: gen year = 1949 + _n
xtset id year
label define cty9 1 "Austria" 2 "Belgium" 3 "Denmark" 4 "Finland" 5 "France" ///
    6 "Italy" 7 "Netherlands" 8 "Sweden" 9 "UK"
label values id cty9

* Lags fixed at 2 as in the paper's Table 1 (B = 199 keeps the run short;
* use reps(499) or more in applied work)
xtptcoint urt lgdppc, method(bc) csdemean lags(2) reps(199) seed(1)
return list

* Graphs of the panel TAR results
xtptcointplot
foreach g in transition grid units dist series {
    if (`export') xtptcointplot `g', export("xtptcoint_bc_`g'.png")
    else xtptcointplot `g'
}

* Lags from the Ljung-Box rule, transition unit fixed, no bootstrap
xtptcoint urt lgdppc, method(bc) csdemean maxlags(3) transition(UK) nobootstrap nounits

* ---------------------------------------------------------------------------
* 6. Cerrato, de Peretti, Larsson and Sarantis (2011): nonlinear CADF test
* ---------------------------------------------------------------------------
* Simulated panel ESTAR with a strong common factor (CDLS eq. 17): 20 units,
* 100 periods; units 11-20 are globally stationary ESTAR, 1-10 random walks.
clear
set seed 2011
set obs 2000
gen id = ceil(_n/100)
bysort id: gen t = _n
xtset id t
gen f = rnormal() if id == 1
bysort t (id): replace f = f[1]
gen g = runiform(1, 3) if t == 1
bysort id (t): replace g = g[1]
gen th = cond(id > 10, 0.15, 0)
gen e = g*f + rnormal()*sqrt(0.5 + runiform())
gen y = e if t == 1
bysort id (t): replace y = y[_n-1] - y[_n-1]*(1 - exp(-th*y[_n-1]^2)) + e if _n > 1
drop f g th e

* NCADF/NCIPS with lags by SIC; simulated p-values at this N and T
xtptcoint urt y, method(ncips) seed(1)

* Graphs
xtptcointplot
foreach g in units compare dist csa series {
    if (`export') xtptcointplot `g', export("xtptcoint_nc_`g'.png")
    else xtptcointplot `g'
}

* Eq. (16) augmentation and trend case
xtptcoint urt y, method(ncips) lags(2) csa(eq16) cvreps(1000) seed(1) nounits
xtptcoint urt y, method(ncips) trend cvreps(1000) seed(1) nounits

* ---------------------------------------------------------------------------
* 7. Omay-Hasanov-Shin (2018) and Omay-Ucar (2023): smooth-break panel tests
* ---------------------------------------------------------------------------
* Simulated panel: 10 economies, 1990q1-2014q4; every series has a logistic
* smooth shift in level at its own date and speed; the deviations of units 1-5
* are stationary AR(1), those of units 6-10 random walks.
clear
set seed 2018
set obs 1000
gen id = ceil(_n/100)
bysort id: gen k = _n
gen t = yq(1989, 4) + k
format t %tq
xtset id t
gen g = runiform(0.05, 0.6) if k == 1
gen tau = runiform(0.3, 0.7) if k == 1
gen a2 = runiform(1, 3) * cond(runiform() < 0.5, -1, 1) if k == 1
foreach v in g tau a2 {
    bysort id (k): replace `v' = `v'[1]
}
gen e = rnormal()*0.4
gen x = e if k == 1
bysort id (k): replace x = cond(id <= 5, 0.6, 1)*x[_n-1] + e if k > 1
gen y = 2 + 0.01*k + a2/(1 + exp(-g*(k - tau*100))) + x
label define cc 1 "Brazil" 2 "Chile" 3 "Colombia" 4 "India" 5 "Indonesia" 6 "Korea" ///
    7 "Malaysia" 8 "Mexico" 9 "Peru" 10 "Turkey"
label values id cc
drop g tau a2 e x

* ADF second step (OHS), Model C, bootstrap and simulated p-values
xtptcoint urt y, method(lstt) model(C) reps(199) cvreps(199) seed(1)

* Graphs
xtptcointplot
foreach g in trends transition units params dist detrended {
    if (`export') xtptcointplot `g', export("xtptcoint_ls_`g'.png")
    else xtptcointplot `g'
}

* ESTAR second step (OU), Model B; quick grid-only run without simulation
xtptcoint urt y, method(lsttestar) model(B) reps(199) cvreps(199) seed(1) nounits
xtptcoint urt y, method(lstt) model(A) nls(grid) reps(99) nosim nounits

* ---------------------------------------------------------------------------
* 8. Omay-Iren (2021): heterogeneous fractional Fourier frequencies
* ---------------------------------------------------------------------------
* Simulated panel: 10 countries, 2005m1-2014m12; each series swings around
* a Fourier trend with its own frequency k_i in [0.5, 3]; deviations of units
* 1-5 are stationary AR(1), of units 6-10 random walks; a common factor.
clear
set seed 2021
set obs 1200
gen id = ceil(_n/120)
bysort id: gen k = _n
gen t = ym(2004, 12) + k
format t %tm
xtset id t
gen kf = runiform(0.5, 3) if k == 1
gen b1 = runiform(0, 2) if k == 1
gen b2 = runiform(1, 3) if k == 1
gen lam = runiform(-1, 3) if k == 1
foreach v in kf b1 b2 lam {
    bysort id (k): replace `v' = `v'[1]
}
gen f = rnormal() if id == 1
bysort k (id): replace f = f[1]
gen e = 0.5*lam*f + rnormal()*sqrt(0.5 + runiform())
gen x = e if k == 1
bysort id (k): replace x = cond(id <= 5, 0.7, 1)*x[_n-1] + e if k > 1
gen y = 4 + b1*sin(2*_pi*kf*k/120) + b2*cos(2*_pi*kf*k/120) + x
label define cf 1 "Austria" 2 "Belgium" 3 "Canada" 4 "Denmark" 5 "Finland" 6 "France" ///
    7 "Greece" 8 "Hungary" 9 "Israel" 10 "Norway"
label values id cf
drop kf b1 b2 lam f e x

* Heterogeneous frequencies with the homogeneous k = 1 version alongside
xtptcoint urt y, method(ffips) reps(199) seed(1)

* Graphs
xtptcointplot
foreach g in fit freq ssr units dist {
    if (`export') xtptcointplot `g', export("xtptcoint_ff_`g'.png")
    else xtptcointplot `g'
}

* Trend case, finer grid, one lag
xtptcoint urt y, method(ffips) trend lags(1) kmax(4) kstep(0.05) reps(99) seed(1) nounits

* ---------------------------------------------------------------------------
* 9. Sandberg (2016): unit-root tests in panel LSTAR models in time
* ---------------------------------------------------------------------------
* Simulated panel shaped like the paper's application: 5 countries,
* 1980q1-2007q1 (T = 109). Units 1-4 follow the PLSTAR model of eq. (19)
* with parameters drawn from eq. (21); unit 5 is a random walk.
clear
set seed 2016
set obs 545
gen id = ceil(_n/109)
bysort id: gen k = _n
gen t = yq(1979, 4) + k
format t %tq
xtset id t
gen a0 = runiform(0, 1) if k == 1
gen a1 = runiform(.6, .7) if k == 1
gen b0 = runiform(.1, 2.5) if k == 1
gen b1 = runiform(.15, .29) if k == 1
gen g = runiform(.01, 5) if k == 1
gen c = runiform(.4*109, .6*109) if k == 1
foreach v in a0 a1 b0 b1 g c {
    bysort id (k): replace `v' = `v'[1]
}
gen G = 1/(1 + exp(-g*(k - c)))
gen e = rnormal()
gen y = 5 + e if k == 1
bysort id (k): replace y = a0 + a1*y[_n-1] + G*(b0 + b1*y[_n-1]) + e if k > 1 & id <= 4
bysort id (k): replace y = y[_n-1] + e if k > 1 & id == 5
label define cs 1 "Sweden" 2 "Finland" 3 "Norway" 4 "Denmark" 5 "Iceland"
label values id cs
drop a0 a1 b0 b1 g c G e

* Model mu: Z3, Z2, bootstrap, Z3-adj, linearity and CD tests
xtptcoint urt y, method(plstar) seed(1)

* Graphs
xtptcointplot
foreach g in series units compare linearity dist {
    if (`export') xtptcointplot `g', export("xtptcoint_ps_`g'.png")
    else xtptcointplot `g'
}

* Model tau with the T = 100 moments, as in the paper's Table 5
xtptcoint urt y, method(plstar) trend tablet(100) reps(199) seed(1) nounits

* ---------------------------------------------------------------------------
* 10. Shin (2011): robust unit-root tests for a panel momentum-TAR model
* ---------------------------------------------------------------------------
* n = 10 units, T = 34 years (the size of the paper's Canadian application).
* Errors share one common factor (strong cross-section dependence, as the
* paper's design C2); units 1-6 follow an MTAR model, units 7-10 have a unit
* root.
clear
set seed 2011
set obs 340
gen id = ceil(_n/34)
bysort id: gen t = 1975 + _n
xtset id t
gen double r1 = cond(id <= 6, runiform(-.6, -.2), 0)
gen double r2 = cond(id <= 6, runiform(-.8, -.3), 0)
gen double dl = runiform(1, 3)
foreach v in r1 r2 dl {
    bysort id (t): replace `v' = `v'[1]
}
gen double f = rnormal()
bysort t (id): replace f = f[1]
gen double u = dl*f + rnormal()
xtset id t
gen double y = 7 + u if t == 1976
gen double z = 0 if t == 1976
forvalues s = 2/34 {
    bysort id (t): replace z = cond(z[_n-1] > 0, r1, r2)*(y[_n-1] - 7) + u if _n == `s'
    bysort id (t): replace y = y[_n-1] + z if _n == `s'
}
label define pr 1 "NL" 2 "PE" 3 "NS" 4 "NB" 5 "QC" 6 "ON" 7 "MB" 8 "SK" 9 "AB" 10 "BC"
label values id pr
drop r1 r2 dl f u z

* Recommended (l, m) = (2, 0): tau-bar, P, W-, W-bar-, W
xtptcoint urt y, method(rtar)

* Graphs
xtptcointplot
foreach g in series units asym huber dist {
    if (`export') xtptcointplot `g', export("xtptcoint_sh_`g'.png")
    else xtptcointplot `g'
}

* The four (l, m) settings of the paper's Table 4.1
foreach l in 0 2 {
    foreach m in 0 2 {
        quietly xtptcoint urt y, method(rtar) ell(`l') m(`m')
        di "l = `l', m = `m':  tau-bar " %6.2f r(tau_bar) " (" %4.2f r(p_tau_bar) ")" ///
            "  P " %6.2f r(P) " (" %4.2f r(p_P) ")"
    }
}

* ---------------------------------------------------------------------------
* 11. Chang (2002): nonlinear IV unit-root test under cross-section dependence
* ---------------------------------------------------------------------------
* The paper's simulation design (Sec. 6): N = 10, T = 100, innovations
* N(0, Sigma) with Sigma = H Lambda H' (eigenvalues in [0.1, 1]), AR(1) errors
* with rho_i ~ U[0.2, 0.4]. Units 1-6 are stationary (alpha_i ~ U[0.8, 0.9]),
* units 7-10 have a unit root. Unit 3 starts 20 periods later: the test
* allows unbalanced panels.
clear
set seed 2002
mata:
N = 10
T = 150
M = runiform(N, N)
symeigensystem(M'M, V = ., L = .)
H = M * V * diag(1 :/ sqrt(L)) * V'
lam = 0.1 \ runiform(N - 2, 1) :* 0.9 :+ 0.1 \ 1
E = rnormal(T, N, 0, 1) * cholesky(H * diag(lam) * H')'
rho = runiform(N, 1) :* 0.2 :+ 0.2
alp = (runiform(6, 1) :* 0.1 :+ 0.8) \ J(4, 1, 1)
U = J(T, N, 0)
Y = J(T, N, 0)
for (t = 2; t <= T; t++) {
    U[t, .] = rho' :* U[t - 1, .] + E[t, .]
    Y[t, .] = alp' :* Y[t - 1, .] + U[t, .]
}
st_matrix("Y", Y[|51, 1 \ T, N|])
end
svmat double Y, name(y)
gen t = _n
reshape long y, i(t) j(id)
xtset id t
replace y = y + 5*id
drop if id == 3 & t <= 20
label define cc 1 "AUT" 2 "BEL" 3 "DNK" 4 "FIN" 5 "FRA" 6 "DEU" 7 "ITA" 8 "JPN" 9 "NLD" 10 "NOR"
label values id cc

* Adaptive demeaning, BIC lag choice: S_N, Z_i, intervals of eq. (20), CD test
xtptcoint urt y, method(nliv)

* Graphs
xtptcointplot
foreach g in series igf ci units compare dist {
    if (`export') xtptcointplot `g', export("xtptcoint_ch_`g'.png")
    else xtptcointplot `g'
}

* Homogeneous dynamics (p = 2) and the working paper's K = 5
xtptcoint urt y, method(nliv) lags(2) k(5) nounits

* ---------------------------------------------------------------------------
* 12. Bereau, Lopez-Villavicencio and Mignon (2010): PSTR error-correction model
* ---------------------------------------------------------------------------
* y = mu_i + b'x + z with b = (-0.33, -0.83) (the slopes of the paper's eq. 12)
* and x1, x2 random walks. The misalignment z corrects slowly below c = 0
* (theta = -0.10) and fast above it (theta + theta* = -0.60), with a logistic
* transition in z_t-1 (gamma = 30). 20 units, 80 years. Needs xtpstr.
clear
set seed 2010
mata:
N = 20
T = 80
B = 50
Y = J(0, 5, .)
for (i = 1; i <= N; i++) {
    x = runningsum(rnormal(T + B, 1, 0, 0.05)), runningsum(rnormal(T + B, 1, 0, 0.05))
    x = x[|B + 1, 1 \ T + B, 2|]
    z = J(T + B, 1, 0)
    u = rnormal(T + B, 1, 0, 0.05)
    for (t = 2; t <= T + B; t++) {
        g = invlogit(30 * z[t - 1])
        z[t] = z[t - 1] + (-0.10 - 0.50 * g) * z[t - 1] + u[t]
    }
    z = z[|B + 1 \ T + B|]
    y = rnormal(1, 1, 0, 0.5) :+ x * (-0.33 \ -0.83) + z
    Y = Y \ (J(T, 1, i), (1925::1925 + T - 1), y, x)
}
st_addobs(rows(Y))
st_store(., st_addvar("double", ("id", "year", "y", "x1", "x2")), Y)
end
xtset id year

capture findfile xtpstr.ado
if (_rc) {
    di as txt "xtptcoint ecm needs xtpstr: ssc install xtpstr; section 12 skipped"
}
else {
    * Pooled DOLS, misalignment z_t-1 as transition variable, m by the paper's rule
    xtptcoint ecm y x1 x2

    * Graphs
    xtptcointplot
    foreach g in misalign transition speed decay gtime {
        if (`export') xtptcointplot `g', export("xtptcoint_ecm_`g'.png")
        else xtptcointplot `g'
    }

    * Postestimation of xtpstr: remaining nonlinearity (PSTR-ECM retained)
    if ("`e(ecm_model)'" == "pstr") estat remaining

    * dy_t-1 as transition variable (the paper's Table 3), group-mean DOLS
    xtptcoint ecm y x1 x2, threshold(dy) dols(groupmean)
}

* ---------------------------------------------------------------------------
* 13. Omay and Iren (2021), Appendix B: panel cointegration test with
*     heterogeneous fractional Fourier frequencies
* ---------------------------------------------------------------------------
* y = mu_i + b_i x + u, x a random walk, b_i ~ U[0.5, 1.5]. The equilibrium
* error moves around a smooth break of frequency k_i ~ U[0.3, 2.5], different
* in every unit: u = 1.2 sin(2 pi k_i t/T) + 1.2 cos(2 pi k_i t/T) + v,
* v AR(1) with a common factor. y0 is the same panel without cointegration.
clear
set seed 2021
mata:
N = 10
T = 100
k = runiform(N, 1) :* 2.2 :+ 0.3
b = runiform(N, 1) :+ 0.5
f = rnormal(T, 1, 0, 1)
Y = J(0, 5, .)
for (i = 1; i <= N; i++) {
    x = runningsum(rnormal(T, 1, 0, 1))
    e = 0.5 :* f + rnormal(T, 1, 0, 1)
    v = J(T, 1, 0)
    w = J(T, 1, 0)
    for (t = 2; t <= T; t++) {
        v[t] = 0.5 * v[t - 1] + e[t]
        w[t] = w[t - 1] + e[t]
    }
    tt = (1::T)
    s = 1.2 :* sin(2 * pi() * k[i] :* tt / T) + 1.2 :* cos(2 * pi() * k[i] :* tt / T)
    y = rnormal(1, 1, 0, 1) :+ b[i] :* x + s + v
    y0 = rnormal(1, 1, 0, 1) :+ b[i] :* x + w
    Y = Y \ (J(T, 1, i), (1901::1900 + T), y, y0, x)
}
st_addobs(rows(Y))
st_store(., st_addvar("double", ("id", "year", "y", "y0", "x")), Y)
end
xtset id year

* Cointegration around unit-specific smooth breaks (B = 199 keeps the run short)
xtptcoint test y x, reps(199) seed(1)

* Graphs
xtptcointplot
foreach g in fit freq ssr units dist {
    if (`export') xtptcointplot `g', export("xtptcoint_ct_`g'.png")
    else xtptcointplot `g'
}

* No cointegration: the error is a random walk
xtptcoint test y0 x, reps(199) seed(1) nounits

* ---------------------------------------------------------------------------
* 14. Omay, Hasanov and Ucar (2014): panel cointegration test against ESTAR
*     adjustment
* ---------------------------------------------------------------------------
* y = a_i + 1.2 x + u, x a random walk. The equilibrium error follows an ESTAR:
* a unit root near equilibrium, fast correction far from it,
* u_t = u_t-1 - 0.9 (1 - exp(-0.8 u_t-1^2)) u_t-1 + e_t, with a common factor
* in e. y0 is the same panel without cointegration (u a random walk).
clear
set seed 2014
mata:
N = 10
T = 100
B = 50
f = rnormal(T + B, 1, 0, 1)
Y = J(0, 5, .)
for (i = 1; i <= N; i++) {
    x = runningsum(rnormal(T + B, 1, 0, 1))
    e = 0.5 :* f + rnormal(T + B, 1, 0, 1)
    u = J(T + B, 1, 0)
    w = J(T + B, 1, 0)
    for (t = 2; t <= T + B; t++) {
        u[t] = u[t - 1] - 0.9 * (1 - exp(-0.8 * u[t - 1]^2)) * u[t - 1] + e[t]
        w[t] = w[t - 1] + e[t]
    }
    a = rnormal(1, 1, 0, 2)
    s = (B + 1)::(T + B)
    Y = Y \ (J(T, 1, i), (1901::1900 + T), a :+ 1.2 :* x[s] + u[s], a :+ 1.2 :* x[s] + w[s], x[s])
}
st_addobs(rows(Y))
st_store(., st_addvar("double", ("id", "year", "y", "y0", "x")), Y)
end
xtset id year

* Common slope (pooled within first stage, OHU eq. 1), sieve bootstrap
xtptcoint test y x, method(estar) reps(199) seed(1)

* Graphs
xtptcointplot
foreach g in series units transition dist {
    if (`export') xtptcointplot `g', export("xtptcoint_ohu_`g'.png")
    else xtptcointplot `g'
}

* Unit-specific slopes; then no cointegration
xtptcoint test y x, method(estar) slopes(unit) reps(199) seed(1) nounits
xtptcoint test y0 x, method(estar) reps(199) seed(1) nounits

* ---------------------------------------------------------------------------
* 15. Omay, Hasanov and Ucar (2014); Tipoy, Breitenbach and Zerihun (2018):
*     PSTRVEC and regime-wise Granger causality
* ---------------------------------------------------------------------------
* z = (y, x), ec = y - a_i - 1.2 x. One logistic transition in dy_t-1,
* G = 1 / (1 + exp(-4 dy_t-1)), common to both equations:
*   dy = -0.05 ec + 0.20 dy_1 + 0.30 dx_1 + G (-0.35 ec - 0.25 dx_1) + e1
*   dx =           0.10 dy_1 + 0.20 dx_1 + G ( 0.20 dy_1)           + e2
* y corrects deviations from the long run mostly when output growth is high
* (regime 2); x does not correct. Common factors in e1 and e2. N = 6, T = 150.
clear
set seed 2018
mata:
N = 6
T = 150
B = 100
F1 = rnormal(T + B, 1, 0, 1)
F2 = rnormal(T + B, 1, 0, 1)
Y = J(0, 4, .)
for (i = 1; i <= N; i++) {
    a = rnormal(1, 1, 0, 1)
    y = J(T + B, 1, 0)
    x = J(T + B, 1, 0)
    dy = J(T + B, 1, 0)
    dx = J(T + B, 1, 0)
    ec = J(T + B, 1, 0)
    for (t = 3; t <= T + B; t++) {
        G = invlogit(4 * dy[t - 1])
        dy[t] = -0.05 * ec[t - 1] + 0.20 * dy[t - 1] + 0.30 * dx[t - 1] + G * (-0.35 * ec[t - 1] - 0.25 * dx[t - 1]) + 0.5 * F1[t] + rnormal(1, 1, 0, 1)
        dx[t] = 0.10 * dy[t - 1] + 0.20 * dx[t - 1] + G * (0.20 * dy[t - 1]) + 0.5 * F2[t] + rnormal(1, 1, 0, 1)
        y[t] = y[t - 1] + dy[t]
        x[t] = x[t - 1] + dx[t]
        ec[t] = y[t] - 1.2 * x[t]
    }
    s = (B + 1)::(T + B)
    Y = Y \ (J(T, 1, i), (1::T), y[s] :+ a, x[s])
}
st_addobs(rows(Y))
st_store(., st_addvar("double", ("id", "quarter", "y", "x")), Y)
end
xtset id quarter

* Step 1: nonlinear cointegration; step 2: PSTRVEC with the transition
* variable and m chosen by the linearity tests, then causality by regime
xtptcoint test y x, method(estar) reps(199) seed(1) nounits
xtptcoint causality y x

* Graphs
xtptcointplot
foreach g in transition gtime coef causality linearity {
    if (`export') xtptcointplot `g', export("xtptcoint_cv_`g'.png")
    else xtptcointplot `g'
}

* Regime 2 tested as b + b~ = 0; transition variable fixed to the lagged ECT
xtptcoint causality y x, r2test(sum)
xtptcoint causality y x, threshold(ect) switches(1)

* ---------------------------------------------------------------------------
* 16. Chudik, Mohaddes, Pesaran and Raissi (2017): debt-threshold tests in
*     ARDL and CS-ARDL panels
* ---------------------------------------------------------------------------
* d: log debt-to-GDP, persistent, with feedback from growth; dy: output
* growth, 2 points lower when debt exceeds 80% of GDP (tau = 0.8, phi1 =
* -0.01 per year in growth units), endogenous debt (correlated errors) and a
* common factor. 30 countries, 60 years.
clear
set seed 2017
mata:
N = 30
T = 60
B = 100
f1 = rnormal(T + B, 1, 0, 1)
f2 = rnormal(T + B, 1, 0, 1)
Y = J(0, 4, .)
for (i = 1; i <= N; i++) {
    lam = runiform(1, 1) * 0.5 + 0.1
    rho = runiform(1, 1) * 0.2 + 0.75
    psi = runiform(1, 1) * 0.5
    gy = rnormal(1, 1, 0.01, 0.01)
    gd = rnormal(1, 1, 0.1, 0.1)
    my = runiform(1, 1) * 0.02 + 0.01
    md = ln(0.6) + rnormal(1, 1, 0, 0.3)
    dy = J(T + B, 1, 0)
    d = J(T + B, 1, md)
    for (t = 2; t <= T + B; t++) {
        eps = rnormal(1, 1, 0, 0.1)
        e = 0.1 * eps + rnormal(1, 1, 0, 0.02 * sqrt(0.75))
        d[t] = (1 - rho) * md + rho * d[t - 1] + psi * dy[t - 1] + 0.1 * gd * f2[t] + eps
        dy[t] = (1 - lam) * my + lam * dy[t - 1] - 0.01 * (d[t] > ln(0.8)) + gy * f1[t] + e
    }
    s = (B + 1)::(T + B)
    Y = Y \ (J(T, 1, i), (1961::1960 + T), dy[s], d[s])
}
st_addobs(rows(Y))
st_store(., st_addvar("double", ("id", "year", "dy", "d")), Y)
end
xtset id year

* ARDL(1,1) on a 10% grid of the debt ratio, as in CMPR Tables 4-6
xtptcoint csardl dy D.d, threshold(d) log grid(0.4(0.1)1.2) lags(1) reps(199) seed(1)

* Graphs
xtptcointplot
foreach g in profile dist regime lr {
    if (`export') xtptcointplot `g', export("xtptcoint_cs_`g'.png")
    else xtptcointplot `g'
}

* CS-DL with bootstrap multipliers by date
xtptcoint csardl dy D.d, threshold(d) log grid(0.4(0.1)1.2) model(dl) lags(1) cs wild(time) reps(199) seed(1)
