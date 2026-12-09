* Certification script for orqueue
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
cscript "orqueue certification" adofile orqueue _or_fileopt _or_noopts
version 14.0

* ---------- 1. known answers ----------
* M/M/1: rho = 2/3, P0 = 1/3, L = 2, Lq = 4/3, W = 1/2, Wq = 1/3
orqueue, model(mm1) lambda(4) mu(6) timeunit(hour)
assert r(stable) == 1
assert reldif(r(rho), 2/3) < 1e-10 & reldif(r(P0), 1/3) < 1e-10
assert reldif(r(L), 2) < 1e-10 & reldif(r(Lq), 4/3) < 1e-10
assert reldif(r(W), 0.5) < 1e-10 & reldif(r(Wq), 1/3) < 1e-10
assert reldif(r(Pwait), 2/3) < 1e-10
matrix Pn = r(Pn)
assert reldif(Pn[1,2], (1/3)*(2/3)) < 1e-10
* model name variants
orqueue, model(M/M/1) lambda(4) mu(6)
assert reldif(r(L), 2) < 1e-10
* M/M/3: P0 = 0.0449438, Lq = 3.5112360, W = 0.6011236, Erlang C = 0.7022472, SL(0.1) = 0.4250486
orqueue, model(mms) lambda(10) mu(4) servers(3) sltime(0.1)
assert reldif(r(P0), 0.0449438202) < 1e-8
assert reldif(r(Lq), 3.5112359551) < 1e-8
assert reldif(r(W), 0.6011235955) < 1e-8
assert reldif(r(Pwait), 0.7022471910) < 1e-8
assert reldif(r(SL), 0.4250486285) < 1e-8
* M/M/c alias and M/M/s with s = 1 equal M/M/1
orqueue, model(mmc) lambda(4) mu(6) servers(1)
assert reldif(r(L), 2) < 1e-10
* M/M/1/K with rho = 1: Pn = 1/(K+1), L = K/2
orqueue, model(mm1k) lambda(5) mu(5) capacity(4)
assert reldif(r(P0), 0.2) < 1e-10 & reldif(r(L), 2) < 1e-10
assert reldif(r(Pblock), 0.2) < 1e-10
* M/M/1/K closed form with rho = 2/3, K = 5
orqueue, model(mm1k) lambda(4) mu(6) capacity(5)
local rho = 4/6
assert reldif(r(P0), (1 - `rho')/(1 - `rho'^6)) < 1e-10
assert reldif(r(L), `rho'/(1 - `rho') - 6*`rho'^6/(1 - `rho'^6)) < 1e-10
* finite source M/M/1//5: P0 = 0.5639522, Lq = 0.2034739
orqueue, model(mm1n) lambda(0.05) mu(0.5) population(5)
assert reldif(r(P0), 0.5639521769) < 1e-8
assert reldif(r(Lq), 0.2034739454) < 1e-8
assert reldif(r(lambda_eff), 0.05*(5 - r(L))) < 1e-10
* Erlang B equals M/M/s/K with K = s
orqueue, model(erlangb) lambda(10) mu(4) servers(3)
assert reldif(r(Pblock), 0.2821670429) < 1e-8
local pb = r(Pblock)
orqueue, model(mmsk) lambda(10) mu(4) servers(3) capacity(3)
assert reldif(r(Pblock), `pb') < 1e-10
* M/M/s/K with a very large K approaches M/M/s
orqueue, model(mmsk) lambda(10) mu(4) servers(3) capacity(400) sltime(0.1)
assert reldif(r(Lq), 3.5112359551) < 1e-6
assert reldif(r(SL), 0.4250486285) < 1e-6
* M/G/1 with sd = 0 equals M/D/1; M/G/1 with sd = 1/mu equals M/M/1
orqueue, model(md1) lambda(4) mu(6)
local lq = r(Lq)
assert reldif(`lq', 2/3) < 1e-10
orqueue, model(mg1) lambda(4) mu(6) sd(0)
assert reldif(r(Lq), `lq') < 1e-10
orqueue, model(mg1) lambda(4) mu(6) sd(`=1/6')
assert reldif(r(Lq), 4/3) < 1e-10
* G/G/s with both CVs = 1 equals M/M/s
orqueue, model(ggs) lambda(10) mu(4) servers(3) cva(1) cvs(1)
assert reldif(r(Lq), 3.5112359551) < 1e-8
orqueue, model(ggs) lambda(10) mu(4) servers(3) cva(0.5) cvs(0.5)
assert reldif(r(Lq), 3.5112359551*0.25) < 1e-8
* M/M/infinity
orqueue, model(mminf) lambda(10) mu(4)
assert reldif(r(L), 2.5) < 1e-10 & r(Lq) == 0 & reldif(r(P0), exp(-2.5)) < 1e-10

* ---------- 2. Little's law and probability totals for every model ----------
foreach spec in "mm1 servers(1)" "mms servers(3)" "mm1k capacity(6)" "mmsk servers(2) capacity(8)" ///
    "mmss servers(4)" "mm1n population(6)" "mmsn servers(2) population(12)" {
    gettoken mdl opts : spec
    orqueue, model(`mdl') lambda(2) mu(3) `opts' nmax(40) nosteps
    assert r(stable) == 1
    assert reldif(r(L), r(lambda_eff)*r(W)) < 1e-8
    assert reldif(r(Lq) + 1, r(lambda_eff)*r(Wq) + 1) < 1e-8
    assert r(P0) > 0 & r(P0) < 1
    assert r(Pwait) >= 0 & r(Pwait) <= 1
}
foreach spec in "mm1k capacity(6)" "mmsk servers(2) capacity(8)" "mm1n population(6)" "mmsn servers(2) population(12)" {
    gettoken mdl opts : spec
    orqueue, model(`mdl') lambda(2) mu(3) `opts' nmax(40) nosteps
    matrix Pn = r(Pn)
    mata: st_numscalar("ptot", sum(st_matrix("Pn")))
    assert reldif(ptot, 1) < 1e-10
}
* unstable system
orqueue, model(mms) lambda(10) mu(4) servers(2)
assert r(stable) == 0

* ---------- 3. comparisons, costs and staffing ----------
orqueue, model(mms) lambda(10) mu(4) servers(3/6) cs(1500) cw(2000)
matrix TB = r(table)
assert rowsof(TB) == 4
assert inrange(r(best_s), 3, 6)
mata: TB = st_matrix("TB"); st_numscalar("bestc", min(TB[., 10]))
mata: k = selectindex(TB[., 10] :== min(TB[., 10])); st_numscalar("bests", TB[k[1], 1])
assert r(best_s) == bests
orqueue, model(mms) lambda(10) mu(4) servers(3) cs(1500) cw(2000)
assert reldif(r(TC), 3*1500 + 2000*r(L)) < 1e-10
orqueue, model(mms) lambda(10) mu(4) servers(3) cs(1500) cw(2000) waitq
assert reldif(r(TC), 3*1500 + 2000*r(Lq)) < 1e-10
* smallest s with Wq <= 0.1 is 4 (Wq = 0.3511 at s = 3, 0.0533 at s = 4)
orqueue, model(mms) lambda(10) mu(4) maxwq(0.1)
assert r(s_recommended) == 4
assert r(Wq) <= 0.1
* service level target
orqueue, model(mms) lambda(10) mu(4) minsl(0.8) sltime(0.1)
local s1 = r(s_recommended)
assert r(SL) >= 0.8
orqueue, model(mms) lambda(10) mu(4) servers(`=`s1'-1') sltime(0.1)
assert r(SL) < 0.8 | r(stable) == 0
* blocking target in a loss system
orqueue, model(erlangb) lambda(10) mu(4) maxpblock(0.05)
assert r(Pblock) <= 0.05
local s2 = r(s_recommended)
orqueue, model(erlangb) lambda(10) mu(4) servers(`=`s2'-1')
assert r(Pblock) > 0.05

* ---------- 4. estimation from data, by-groups and saving() ----------
clear
set obs 20
gen branch = cond(_n <= 10, 1, 2)
gen double ia = mod(_n - 1, 10)/10 + 0.1
gen double st = 0.2
orqueue, model(mm1) interarrival(ia) mu(4)
assert reldif(r(lambda), 1/0.55) < 1e-10
orqueue, model(mm1) interarrival(ia) servicetime(st)
assert reldif(r(mu), 5) < 1e-10
assert abs(r(cvs)) < 1e-10
tempfile qres
orqueue, model(mms) interarrival(ia) servicetime(st) servers(1) by(branch) saving(`"`qres'"', replace)
assert r(groups) == 2
matrix G = r(bygroup)
assert rowsof(G) == 2
assert reldif(G[1,2], 1/0.55) < 1e-10
preserve
use `"`qres'"', clear
assert _N == 2
assert reldif(lambda[2], 1/0.55) < 1e-10
restore
* clock arrival stamps every 6 minutes: lambda = 10 per hour
clear
set obs 50
gen double t = clock("2026-12-07 08:00:00", "YMDhms") + (_n - 1)*360000
format t %tc
orqueue, model(mm1) arrivaltime(t) mu(12) timeunit(hour)
assert reldif(r(lambda), 10) < 1e-10
orqueue, model(mm1) arrivaltime(t) mu(0.2) timeunit(minute)
assert reldif(r(lambda), 1/6) < 1e-10
* servers per group taken from the data; staffing by group
clear
set seed 20261206
set obs 2000
gen branch = ceil(_n/1000)
gen ia = rexponential(1/(10*branch))
bysort branch: gen arr = sum(ia)
gen svc = rexponential(0.25)
gen tellers = 3*branch + 1
orqueue, model(mms) arrivaltime(arr) servicetime(svc) by(branch) nservers(tellers)
matrix G = r(bygroup)
assert G[1,1] == 4 & G[2,1] == 7
orqueue, model(mms) arrivaltime(arr) servicetime(svc) by(branch) maxwq(0.05)
matrix G = r(bygroup)
assert G[1,9] <= 0.05 & G[2,9] <= 0.05
* exponential-fit statistic: well below the 5% critical value for exponential data
orqueue, model(mms) arrivaltime(arr) servicetime(svc) by(branch) nservers(tellers)
matrix G = r(bygroup)
assert G[1,21] < 1.6 & G[2,21] < 1.6

* ---------- 5. errors ----------
rcof "orqueue, model(mmx) lambda(4) mu(6)" == 198
rcof "orqueue, model(mm1) mu(6)" == 198
rcof "orqueue, model(mm1) lambda(4)" == 198
rcof "orqueue, model(mm1) lambda(4) mu(6) servers(2)" == 198
rcof "orqueue, model(mmsk) lambda(4) mu(6) servers(2)" == 198
rcof "orqueue, model(mmsk) lambda(4) mu(6) servers(5) capacity(3)" == 198
rcof "orqueue, model(mmsn) lambda(4) mu(6) servers(2)" == 198
rcof "orqueue, model(mg1) lambda(4) mu(6)" == 198
rcof "orqueue, model(ggs) lambda(4) mu(6) servers(2)" == 198
rcof "orqueue, model(mm1) lambda(4) mu(6) maxwq(0.1)" == 198
rcof "orqueue, model(mms) lambda(4) mu(6) minsl(0.8)" == 198
rcof "orqueue, model(mms) lambda(4) mu(6) maxpwait(1.5)" == 198
rcof "orqueue, model(mms) lambda(4) mu(6) servers(1/3) maxwq(0.1)" == 198
rcof "orqueue, model(mm1) lambda(4) mu(6) by(branch)" == 198

di as res "orqueue certification completed successfully"
