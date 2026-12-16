* xtvol_cert.do : certification script for the xtvol suite
* Checks that every command runs, converges, returns sensible results and
* recovers the parameters of the simulated data-generating process.
version 15
* --- make the package available --------------------------------------------
* If this folder holds the package (xtvol.pkg), (re)install it from here so the
* code being tested is the code in this folder. Otherwise xtvol must already be
* installed (net install) - then the script runs from any working directory.
capture confirm file "xtvol.pkg"
if !_rc {
    local xv_here = subinstr(c(pwd), "\", "/", .)
    quietly net install xtvol, from(`"`xv_here'"') replace
    discard
}
capture which xtvol
if _rc {
    display as error "xtvol is not installed and the current folder is not the xtvol package folder."
    display as error "Either install it once:   net install xtvol, from(" _char(34) "C:/path/to/xtvol_1.1.0" _char(34) ") replace"
    display as error "or change to the folder:  cd " _char(34) "C:/path/to/xtvol_1.1.0" _char(34)
    display as error "and run this do-file again."
    exit 111
}
cscript "xtvol suite" adofile xtvol xtvoldiag xtvolgraph xtvolegarch xtvolgjr xtvolaparch xtvolgarchm xtvoldcc xtvolbekk ///
    xtvolmg xtvolfigarch xtvolmidas xtvolrgarch xtvolsp xtvolst xtvolgarchx xtvolmargins ///
    xtvolcd xtvolfcast xtvoleval xtvolbc xtvol_p
clear all
set seed 20261209
quietly findfile xtvol_simdata.do
quietly do `"`r(fn)'"'

* --- the true GARCH-X/GJR process: recovery
xtvolgarchx r x, het(epu) vmodel(gjr) vfe distribution(t)
assert e(converged) == 1
assert e(N) == 10000 & e(N_g) == 10
assert abs(_b[Mean:x] - 0.10)          < 0.03
assert abs(_b[Variance:epu] - 0.30)    < 0.12
assert abs(_b[Variance:alpha1] - 0.04) < 0.03
assert abs(_b[Variance:gamma] - 0.08)  < 0.04
assert abs(_b[Variance:beta1] - 0.86)  < 0.04
assert abs(_b[Dist:df] - 7) < 3
assert e(pers) > 0.85 & e(pers) < 1
xtvolmargins
matrix M = r(b)
assert M[1,1] > 0
predict double hh, variance
predict double zz, stdresid
quietly correlate hh htrue
assert r(rho) > 0.9
quietly summarize zz
assert abs(r(mean)) < 0.1 & abs(r(sd) - 1) < 0.1
drop hh zz

* --- consistency of the engine with a single-panel fit against official arch
preserve
quietly keep if id == 1
quietly xtset id t
xtvol r x, model(garch) nofe
local b1 = _b[Variance:beta1]
local l1 = e(ll)
quietly tsset t
quietly arch r x, arch(1) garch(1)
assert abs(`b1' - _b[ARCH:L.garch]) < 0.02
assert reldif(`l1', e(ll)) < 0.01
restore

* --- every model runs and converges
foreach m in garch egarch aparch tgarch figarch {
    xtvol r x, model(`m') vfe
    assert e(converged) == 1
}
xtvol r x, model(stgarch)
assert e(converged) == 1
xtvol r, model(stgarch) stform(threshold) transition(epu) grid(7)
assert e(cthreshold) < .
xtvol r, model(midas) midas(ip) lfperiod(month) mlags(12)
assert e(converged) == 1
xtvol r, model(realized) realized(rv) vfe
assert e(converged) == 1
assert abs(_b[Measure:phi] - 1) < 0.25
xtvolgarchm r, inmean(sd) nofe
assert e(converged) == 1
mata:
W = J(10, 10, 0)
for (i=1; i<=10; i++) {
    W[i, mod(i-2, 10)+1] = 1
    W[i, mod(i, 10)+1] = 1
}
st_matrix("W", W)
end
xtvolsp r, wmatrix(W) vfe
assert e(converged) == 1

* --- VCE variants give the same point estimates
xtvol r x, model(gjr) vfe
matrix b0 = e(b)
xtvol r x, model(gjr) vfe vce(robust)
matrix bx = e(b)
assert mreldif(bx, b0) < 1e-6
xtvol r x, model(gjr) vfe vce(dk 4)
matrix bx = e(b)
assert mreldif(bx, b0) < 1e-6
assert e(dklag) == 4

* --- mean group
xtvolmg r x, vmodel(gjr)
assert e(N_mg) == 10
matrix Bi = e(B_i)
assert rowsof(Bi) == 10
assert abs(_b[Variance:beta1] - 0.86) < 0.06

* --- diagnostics
xtvol r x, model(gjr) vfe
xtvolcd, lags(1) reps(49) seed(5)
assert r(p_cd_z) < .
assert r(N) == 10

* --- forecasts
xtvolfcast fh, steps(5)
quietly count if fh < .
assert r(N) == 50
drop if t > 1000
xtvolfcast h1, holdout(50) var(v5)
quietly count if h1 < .
assert r(N) == 500
xtvoleval if v5 < ., var(v5) return(r)
assert r(hitrate) > 0 & r(hitrate) < 0.2
xtvoleval h1 if h1 < ., proxy(rv)
assert r(qlike1) < .

* --- multivariate
xtvoldcc r r2, vfe gencorr(rho)
assert e(converged) == 1
assert abs(_b[DCC:a] - 0.05) < 0.04 & abs(_b[DCC:b] - 0.90) < 0.08
quietly summarize rho
assert abs(r(mean) - 0.4) < 0.1
drop rho
* panels are independent in the simulated data, so across-unit DCC has a = 0 and b
* is not identified: check that the estimator runs and returns admissible values
xtvoldcc r, mode(across)
assert e(N_pairs) == 9
assert _b[DCC:a] >= 0 & _b[DCC:b] >= 0 & _b[DCC:a] + _b[DCC:b] < 1
xtvolbekk r r2
assert e(converged) == 1
assert e(pers) < 1

* --- bias correction
xtvolbc r x, vmodel(gjr) vfe
assert "`e(bc)'" == "spj"
matrix bias = e(bias)
assert rowsof(bias) == 1

* --- version 1.1: information criteria, diagnostics, graphs, bootstrap
xtvol r x, model(gjr) vfe
assert e(rank) == e(k)
assert reldif(e(aic), -2*e(ll) + 2*e(k)) < 1e-10
estimates store g1
xtvol r x, model(garch) vfe
estimates store g0
lrtest g1 g0
assert r(p) < 0.05
estimates restore g1
xtvoldiag, lags(10) archlags(5) sims(499)
matrix T = r(tests)
assert T[1,1] < . & T[8,1] < . & T[13,1] < .
assert r(p_nyblom_joint) > 0.01
foreach g in nic qq hist acf acf2 decay volatility {
    xtvolgraph `g', name(g_`g', replace)
}
graph drop _all
set seed 77
xtvol r x, model(gjr) vfe vce(bootstrap, reps(20))
assert e(N_reps) >= 10
assert "`e(vcetype)'" == "Bootstrap"
matrix CI = e(ci_percentile)
* (with few replications the check is that intervals exist and are ordered)
assert CI[1, colnumb(CI, "Variance:beta1")] < CI[2, colnumb(CI, "Variance:beta1")]
assert e(N_fail) < . & e(N_nonstat) < .
matrix bboot = e(b_boot)
assert rowsof(bboot) == e(N_reps)
assert "`e(bs_scheme)'" == "iid"
matrix CB = e(ci_bc)
local jb = colnumb(CB, "Variance:beta1")
assert CB[1, `jb'] < CB[2, `jb'] | missing(CB[1, `jb'])
* bootstrap forecast intervals (Pascual, Romo and Ruiz) from the draws just stored
xtvolfcast fb, steps(5) intervals paths(5)
quietly count if fb < .
assert r(N) == 50
assert fb_lo <= fb_hi if fb < .
assert fb_ylo <= fb_yhi if fb < .
assert fb_es <= fb_var if fb_var < . & fb_es < .
drop if t > 1000
drop fb fb_*
* moving-block residual bootstrap
xtvol r x, model(garch) vfe vce(bootstrap, reps(20) scheme(block) blocklen(10) seed(3))
assert "`e(bs_scheme)'" == "block"
assert e(N_reps) >= 10
xtvol r x, model(gjr) vce(bootstrap, reps(20) type(units))
assert e(N_reps) >= 10

di as res "xtvol suite: all certification checks passed"
