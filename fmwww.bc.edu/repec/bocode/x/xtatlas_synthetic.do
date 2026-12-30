*! Synthetic smoke test; no external data, clears active dataset.
version 16
clear
set seed 28122026
set obs 8000
gen int round=ceil(_n/200)
gen int player=mod(_n-1,200)+1
gen int pair=mod(player-1,100)+1
gen int episode=player
gen byte regime=mod(floor((round-1)/10)+mod(pair,2),2)
gen double dc=.45-.65*regime+1.5*(runiform()-.5)
gen double dd=-.45+.05*regime+1.5*(runiform()-.5)
gen double dw=.4*(runiform()-.3)
gen double b=.5 if round==1
gen byte choice=.
gen byte rival=.
forvalues r=1/40 {
    if `r'>1 {
        quietly bysort player (round): replace b=b[_n-1]+(.25+.4*regime[_n-1])*(rival[_n-1]-b[_n-1]) if round==`r'
    }
    quietly replace choice=runiform()<invlogit((1.4+.8*regime)*(dd+b*(dc-dd)+2*dw)) if round==`r'
    quietly bysort pair round (player): replace rival=choice[3-_n] if round==`r'
}
xtatlas choice, panel(player) episode(episode) time(round) pair(pair) ///
    opponent(rival) regime(regime) payoffs(dc dd) opportunity(dw) ///
    cluster(pair) generate(phat) belief(bhat)
assert e(N)==8000 & e(N_clust)==100 & e(converged)==1
assert e(gradient_check)<1e-6 & e(min_eigenvalue)>0
assert !missing(phat,bhat) & inrange(phat,0,1) & inrange(bhat,0,1)
assert bhat==.5 if round==1
matrix base=e(b)
* Repeatability and output variable protection.
xtatlas choice, panel(player) episode(episode) time(round) pair(pair) ///
    opponent(rival) regime(regime) payoffs(dc dd) opportunity(dw) cluster(pair)
matrix repeat=e(b)
mata: st_numscalar("xtatlas_test_diff",max(abs(st_matrix("base")-st_matrix("repeat"))))
assert scalar(xtatlas_test_diff)<1e-7
capture xtatlas choice if round>1, panel(player) episode(episode) time(round) pair(pair) ///
    opponent(rival) regime(regime) payoffs(dc dd) opportunity(dw) cluster(pair)
local rc=_rc
assert `rc'==459
capture xtatlas choice, panel(player) episode(episode) time(round) pair(pair) ///
    opponent(rival) regime(regime) payoffs(dc dd) opportunity(dw) cluster(pair) generate(phat)
local rc=_rc
assert `rc'!=0
di as result "XTATLAS SYNTHETIC ASSERTIONS PASSED"
