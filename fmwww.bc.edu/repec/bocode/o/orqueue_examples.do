* orqueue examples: queueing models, estimation from data, staffing and costs
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
version 14.0
clear all

* 1. Textbook models
*    M/M/1: expected L = 2, Lq = 4/3, W = 1/2 hour, Wq = 1/3 hour
orqueue, model(mm1) lambda(4) mu(6) timeunit(hour)
*    M/M/3: expected P0 = 0.0449, Lq = 3.5112, W = 0.6011 hour; SL(0.1) = 0.4250
orqueue, model(M/M/s) lambda(10) mu(4) servers(3) sltime(0.1) timeunit(hour)
*    Limited waiting room and finite calling population
orqueue, model(mm1k) lambda(4) mu(6) capacity(5)
orqueue, model(mm1n) lambda(0.05) mu(0.5) population(5)
orqueue, model(mmsn) lambda(0.05) mu(0.5) servers(2) population(10)
*    General and constant service times
orqueue, model(mg1) lambda(4) mu(6) sd(0.1)
orqueue, model(md1) lambda(4) mu(6)
*    Loss system (Erlang B), self-service and G/G/s
orqueue, model(erlangb) lambda(10) mu(4) servers(3)
orqueue, model(mminf) lambda(10) mu(4)
orqueue, model(ggs) lambda(10) mu(4) servers(3) cva(0.8) cvs(1.2)

* 2. Cost comparison and staffing targets
orqueue, model(mms) lambda(10) mu(4) servers(3/6) cs(1500) cw(2000) timeunit(hour)
orqueue, model(mms) lambda(10) mu(4) maxwq(0.1) timeunit(hour)
orqueue, model(mms) lambda(60) mu(14) minsl(0.8) sltime(0.0833) timeunit(hour)

* 3. Transaction log for three branches: estimate rates and staff each branch
clear
set seed 11
set obs 3000
gen branch = ceil(_n/1000)
label define br 1 "Ilorin" 2 "Malete" 3 "Offa"
label values branch br
gen ia = rexponential(1/(8 + 4*branch))
bysort branch: gen arrived = sum(ia)
gen svc = rexponential(1/5)
gen tellers = branch + 2
orqueue, model(mms) arrivaltime(arrived) servicetime(svc) by(branch) nservers(tellers) timeunit(hour)
orqueue, model(ggs) arrivaltime(arrived) servicetime(svc) by(branch) maxwq(0.05) ///
    timeunit(hour) saving(orqueue_staffing, replace)
use orqueue_staffing, clear
list group s lambda mu Wq Pwait, noobs

* 4. Clock-time arrival stamps (%tc), one branch
clear
set obs 500
gen double arrived = clock("2026-12-07 08:00:00", "YMDhms") + sum(rexponential(300000))
format arrived %tc
gen svc = rexponential(0.08)
orqueue, model(mms) arrivaltime(arrived) servicetime(svc) servers(2) timeunit(hour)
