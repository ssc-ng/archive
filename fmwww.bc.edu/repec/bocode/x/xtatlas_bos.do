*! Real-data validation; from repository root. Clears active dataset.
version 16
args datapath
if "`datapath'"=="" local datapath "data/XTATLAS_BOS_PANEL.dta"
use "`datapath'", clear
gen double d_c=dcoop/100
gen double d_d=dcomp/100
gen double incentive_gap=cont_gain-(temptation-reward+punishment-sucker)
assert abs(incentive_gap)>1e-10
gen byte regime=incentive_gap>0
gen double dw=ln(1+delta/(1-delta)*reward/100)-ln(1+delta/(1-delta)*punishment/100)
xtatlas choice, panel(id) episode(episode) time(round) pair(pair) ///
    opponent(rival) regime(regime) payoffs(d_c d_d) opportunity(dw) ///
    cluster(session_id) generate(phat) belief(bhat)
assert e(N)==14620 & e(N_clust)==10
matrix nat=e(b_natural)
assert abs(nat[1,1]-5.62352)<.03 & abs(nat[1,2]-3.72192)<.03
assert abs(nat[1,3]-.83881)<.015 & abs(nat[1,4]-.60247)<.015
assert abs(nat[1,5]-.44457)<.015
assert abs(e(ll)+6795.8113)<.05
assert abs(e(brier)-.15401)<.0001
assert !missing(phat,bhat) & inrange(phat,0,1) & inrange(bhat,0,1)
assert abs(e(regime_p)-.02571)<.005
assert !missing(e(cl_p_eff),e(claic),e(clbic),e(r2_adjusted),e(mse),e(brier_skill))
assert abs(e(mse)-e(brier))<1e-10
assert abs(e(brier_skill)-e(r2_sse))<1e-10
nlcom (kappa0: exp(_b[ln_kappa0])) (kappa1: exp(_b[ln_kappa1])) ///
    (lambda0: invlogit(_b[logit_lambda0])) (lambda1: invlogit(_b[logit_lambda1])) ///
    (omega: exp(_b[ln_omega]))
di as result "XTATLAS BOS ASSERTIONS PASSED"
