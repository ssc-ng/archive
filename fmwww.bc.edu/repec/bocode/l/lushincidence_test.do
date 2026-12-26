* lushincidence_test.do - certification script: stops with an error if any check fails
version 17
clear all
set seed 12345
* 1. exact case: shares recovered without noise
set obs 1200
gen id = ceil(_n/120)
bysort id: gen m = _n
gen double c = .
bysort m: gen double e = rnormal() if _n==1
bysort m (id): replace e = e[1]
bysort id (m): replace c = sum(e)
gen double t = -.25*c
gen double g = .10*c
gen double p = c+t+g
xtset id m
lushincidence t g, price(p) shock(c) lags(2) path
assert reldif(_b[buyers],.85)<1e-8 & reldif(_b[t],.25)<1e-8 & reldif(_b[g],-.10)<1e-8
* 2. shares add to one with noise, in every mode
bysort id (m): replace t = t + sum(rnormal(0,.2))
bysort id (m): replace g = g + sum(rnormal(0,.2))
replace p = c+t+g
xtset id m
lushincidence t g, price(p) shock(c) lags(3)
assert abs(_b[buyers]+_b[t]+_b[g]-1)<1e-8
lushincidence t g, price(p) shock(c) lags(3) asymmetric
assert abs([rise]_b[buyers]+[rise]_b[t]+[rise]_b[g]-1)<1e-8
assert abs([fall]_b[buyers]+[fall]_b[t]+[fall]_b[g]-1)<1e-8
gen double z = D.c + rnormal(0,.2)
lushincidence t g, price(p) shock(c) lags(2) instrument(z)
assert abs(_b[buyers]+_b[t]+_b[g]-1)<1e-8 & e(F_first)<.
* 3. coefficients equal xtreg on the same sample
lushincidence t g, price(p) shock(c) lags(1)
scalar b1 = _b[buyers]
gen double dp = D.p
gen double x0 = D.c
gen double x1 = LD.c
xtreg dp x0 x1, fe
assert reldif(b1,_b[x0]+_b[x1])<1e-8
* 4. a missing payer stops the command
rcof "lushincidence t, price(p) shock(c)" == 459
* 5. one time series
keep if id==1
tsset m
lushincidence t g, price(p) shock(c) lags(1)
assert e(N_g)==1
* 6. replay
lushincidence
di as res "all checks passed"
