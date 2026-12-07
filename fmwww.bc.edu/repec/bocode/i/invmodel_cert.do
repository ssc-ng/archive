* invmodel_cert.do -- certification script for invmodel 1.1.3
* Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
* Run with:  do invmodel_cert.do   (stops at the first failed assertion)

cscript "invmodel certification" adofile invmodel
version 16
set more off
which invmodel

/* ===================================================================== */
/* 1. EOQ: closed form, identities, pack size, sensitivity                */
/* ===================================================================== */
clear
invmodel eoq, demand(1000) ordercost(10) holdcost(0.5) leadtime(5) days(250) sensitivity
assert reldif(r(Q), 200) < 1e-12
assert reldif(r(Qstar), 200) < 1e-12
assert reldif(r(tc), 100) < 1e-12
assert reldif(r(ordcost), r(holdcost)) < 1e-12
assert reldif(r(orders), 5) < 1e-12
assert reldif(r(cycle), 50) < 1e-12
assert reldif(r(rop), 20) < 1e-12
assert "`r(model)'" == "eoq"
invmodel eoq, demand(1000) ordercost(10) holdrate(0.25) price(2)
assert reldif(r(Q), 200) < 1e-12
assert reldif(r(tc), 2100) < 1e-12
invmodel eoq, demand(1000) ordercost(10) holdcost(0.5) packsize(48)
assert r(Q) == 192
invmodel eoq, demand(1000) ordercost(10) holdcost(0.5) quantity(400)
assert reldif(r(tc_quantity), 125) < 1e-12

/* 2. EPQ and backorders -------------------------------------------------- */
invmodel epq, demand(1000) production(4000) setupcost(10) holdcost(0.5)
assert reldif(r(Q), sqrt(2*1000*10/(0.5*0.75))) < 1e-12
assert reldif(r(Imax), r(Q)*0.75) < 1e-12
invmodel backorder, demand(1000) ordercost(10) holdcost(0.5) shortcost(2)
assert reldif(r(Q), sqrt(2*1000*10/0.5*2.5/2)) < 1e-12
assert reldif(r(Smax), r(Q)*0.5/2.5) < 1e-12
assert reldif(r(Imax) + r(Smax), r(Q)) < 1e-12
* as the backorder cost grows, the model converges to the EOQ
invmodel backorder, demand(1000) ordercost(10) holdcost(0.5) shortcost(1e9)
assert abs(r(Q) - 200) < 1e-3

/* 3. Quantity discounts -------------------------------------------------- */
invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000 2000) prices(5 4.8 4.75)
assert r(Q) == 1000 & r(tier) == 2
assert abs(r(tc) - 24725) < 1e-8
matrix T = r(table)
assert abs(T[1, 6] - 25700) < 1e-8
assert abs(T[3, 6] - 24822.5) < 1e-8
invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000 2000) prices(5 4.8 4.75) incremental
assert abs(r(Q) - 1610.5123) < 1e-3
assert abs(r(tc) - 25566.0918) < 1e-3
* a single price tier reproduces the EOQ
invmodel discount, demand(1000) ordercost(10) holdcost(0.5) breaks(0) prices(3)
assert reldif(r(Q), 200) < 1e-12

/* 4. Reorder point, (Q,R) and periodic review ---------------------------- */
invmodel rop, dmean(50) dsd(10) leadtime(4) ltsd(1) service(.95) quantity(500)
assert abs(r(rop) - 288.5780786) < 1e-6
assert abs(r(csl) - .95) < 1e-10
local ls = r(eshort)
invmodel rop, dmean(50) dsd(10) leadtime(4) ltsd(1) fillrate(.99) quantity(500)
assert abs(r(rop) - 250.7546) < 1e-3
assert abs(r(fillrate) - .99) < 1e-8
invmodel qr, demand(1200) ordercost(50) holdcost(4) shortcost(25) ltdmean(100) ltdsd(25)
assert abs(r(Q) - 182.8757) < 1e-3
assert abs(r(R) - 149.2656) < 1e-3
assert abs(r(tc) - 928.5654) < 1e-3
* optimality condition of the Hadley-Whitin solution: P(stockout) = QH/(pD)
assert abs(r(pstock) - r(Q)*4/(25*1200)) < 1e-8
invmodel qr, demand(1200) ordercost(50) holdcost(4) fillrate(.98) ltdmean(100) ltdsd(25)
assert abs(r(R) - 117.9511) < 1e-3
assert abs(r(fill) - .98) < 1e-8
invmodel periodic, dmean(50) dsd(10) review(7) leadtime(3) service(.95)
assert abs(r(S) - 552.0148) < 1e-3
invmodel periodic, dmean(50) dsd(10) review(7) leadtime(3) fillrate(.99)
assert r(S) > 500

/* 5. Newsvendor ---------------------------------------------------------- */
invmodel newsvendor, price(10) cost(6) salvage(2) normal(100 20)
assert reldif(r(Q), 100) < 1e-12 & reldif(r(cr), .5) < 1e-12
assert reldif(r(esales) + r(elost), 100) < 1e-12
invmodel newsvendor, price(10) cost(6) salvage(2) uniform(50 150)
assert reldif(r(Q), 100) < 1e-12
invmodel newsvendor, price(10) cost(4) poisson(4)
assert r(Q) == 4
assert poisson(4, 3) < .6 & poisson(4, 4) >= .6

/* ===================================================================== */
/* 6. Dataset mode reproduces report mode, with expressions               */
/* ===================================================================== */
clear
set obs 3
gen D  = 1000*_n
gen S  = 10
gen hc = 0.5
gen pr = 2
gen grp = cond(_n < 3, 1, 2)
invmodel eoq, demand(D) ordercost(S) holdcost(hc) leadtime(5) days(250) generate(e)
assert reldif(e_q, sqrt(2*D*S/hc)) < 1e-12
assert reldif(e_tc, e_ordcost + e_holdcost) < 1e-12
assert reldif(e_rop, D/250*5) < 1e-12
matrix TOT = r(totals)
quietly summarize e_tc
assert reldif(TOT[1, 4], r(sum)) < 1e-12
invmodel eoq, demand(D) ordercost(S) holdcost(.25*pr) generate(x)
assert reldif(x_q, e_q) < 1e-12
invmodel eoq, demand(D) ordercost(S) holdcost(hc) generate(e) replace by(grp) frame(fe)
frame fe {
    assert _N == 2
    assert n_items[1] == 2 & n_items[2] == 1
}
quietly summarize e_tc if grp == 1
local s1 = r(sum)
frame fe: assert reldif(e_tc[1], `s1') < 1e-12
rcof "invmodel eoq, demand(D) ordercost(S) holdcost(hc) generate(e)" == 110
invmodel epq, demand(D) production(10000) setupcost(S) holdcost(hc) generate(p)
assert reldif(p_q, sqrt(2*D*S/(hc*(1-D/10000)))) < 1e-12
invmodel backorder, demand(D) ordercost(S) holdcost(hc) shortcost(2) generate(b)
assert reldif(b_imax + b_smax, b_q) < 1e-12
invmodel rop, dmean(D/250) dsd(D/2500) leadtime(4) service(.95) generate(r)
assert reldif(r_rop, D/250*4 + invnormal(.95)*sqrt(4)*D/2500) < 1e-10
invmodel qr, demand(1200) ordercost(50) holdcost(4) shortcost(25) ltdmean(100) ltdsd(25*_n) generate(q)
assert abs(q_q[1] - 182.8757) < 1e-3 & abs(q_r[1] - 149.2656) < 1e-3
invmodel periodic, dmean(50) dsd(10) review(7) leadtime(3) service(.95) generate(pd)
assert abs(pd_S - 552.0148) < 1e-3
invmodel newsvendor, price(10) cost(6) salvage(2) mean(100*_n) sd(20) generate(nv)
assert reldif(nv_q, 100*_n) < 1e-12

* invalid rows give missing results without stopping the run
replace D = -5 in 2
invmodel eoq, demand(D) ordercost(S) holdcost(hc) generate(bad)
assert missing(bad_q[2]) & !missing(bad_q[1]) & !missing(bad_q[3])

/* 7. Multi-item EOQ ------------------------------------------------------ */
clear
input double(D S H w)
1000  50 2 2
 500  75 3 1
2000 100 1 1.5
end
invmodel multiitem, demand(D) ordercost(S) holdcost(H) unituse(w) capacity(800) generate(m)
assert abs(m_lambda[1] - 1.2114863) < 1e-5
assert abs(m_q[1] - 120.8602) < 1e-3
assert abs(m_q[3] - 293.7856) < 1e-3
gen double wq = w*m_q
quietly summarize wq
assert abs(r(sum) - 800) < 1e-6
assert m_q <= m_q0
* a slack constraint returns the unconstrained EOQ and lambda = 0
invmodel multiitem, demand(D) ordercost(S) holdcost(H) unituse(w) capacity(1e6) generate(m) replace
assert m_lambda == 0
assert reldif(m_q, m_q0) < 1e-12
* average-inventory constraint
invmodel multiitem, demand(D) ordercost(S) holdcost(H) unituse(w) capacity(400) type(average) generate(ma)
replace wq = w*ma_q/2
quietly summarize wq
assert abs(r(sum) - 400) < 1e-6

/* 8. ABC and XYZ --------------------------------------------------------- */
clear
set obs 100
gen firm  = cond(_n <= 50, 1, 2)
gen value = 1000/_n
invmodel abc, value(value) generate(a)
assert a_class == "A" in 1
assert a_class == "C" in 100
gsort -value
assert a_cumshare[_N] > 99.9999
assert a_cumshare >= a_cumshare[_n-1] if _n > 1
assert r(n_A) + r(n_B) + r(n_C) == 100
invmodel abc, value(value) by(firm) generate(af) frame(fa)
frame fa {
    assert _N == 2
    assert n_A + n_B + n_C == 50
}
clear
set obs 30
gen item = ceil(_n/10)
gen demand = cond(item == 1, 100, cond(item == 2, 10 + 40*mod(_n, 2), 1000*(mod(_n, 10) == 0)))
invmodel xyz, demand(demand) item(item) generate(z)
assert z_class == "X" if item == 1
assert z_cv == 0 if item == 1
assert z_class == "Y" if item == 2
assert z_class == "Z" if item == 3
assert r(n_X) == 1 & r(n_Y) == 1 & r(n_Z) == 1

/* 9. Errors are trapped with informative return codes (rcof checks the
   return code silently, so no error messages appear in the log) ------------------- */
rcof "invmodel foo, demand(1)" == 198
rcof "invmodel eoq, demand(1000) ordercost(10)" == 198
rcof "invmodel eoq, demand(1000) ordercost(10) holdcost(1) holdrate(.2) price(5)" == 198
rcof "invmodel eoq, demand(1000) ordercost(10) holdrate(.2)" == 198
rcof "invmodel eoq, demand(-1000) ordercost(10) holdcost(1)" == 411
rcof "invmodel eoq, demand(1000) ordercost(10) holdcost(1) by(item)" == 198
rcof "invmodel eoq, demand(demand) ordercost(10) holdcost(1)" == 198
rcof "invmodel epq, demand(5000) production(4000) setupcost(10) holdcost(1)" == 411
rcof "invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000) prices(5 4.8 4.75)" == 198
rcof "invmodel discount, demand(5000) ordercost(49) breaks(0 1000) prices(5 4.8)" == 198
rcof "invmodel rop, dmean(50) dsd(10) leadtime(4) fillrate(.99)" == 198
rcof "invmodel rop, dmean(50) dsd(10) leadtime(4) service(1.2)" == 411
rcof "invmodel qr, demand(1200) ordercost(50) holdcost(4) ltdmean(100) ltdsd(25)" == 198
rcof "invmodel qr, demand(1200) ordercost(50) holdcost(4) shortcost(25) fillrate(.9) ltdmean(100) ltdsd(25)" == 198
rcof "invmodel newsvendor, price(5) cost(6) normal(100 20)" == 411
rcof "invmodel newsvendor, price(10) cost(6) normal(100 20) poisson(4)" == 198
rcof "invmodel multiitem, demand(demand) ordercost(10) holdcost(1) unituse(1) capacity(-5) generate(mm)" == 411
rcof "invmodel abc, value(demand) usage(demand) unitcost(demand)" == 198

di as txt "Error handling: all expected errors were trapped with the correct return codes (checked silently)."

/* 10. Graphs run without error ------------------------------------------ */
invmodel eoq, demand(1000) ordercost(10) holdcost(0.5) leadtime(5) days(250) graph sawtooth
invmodel epq, demand(1000) production(4000) setupcost(10) holdcost(0.5) graph
invmodel backorder, demand(1000) ordercost(10) holdcost(0.5) shortcost(2) graph
invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000 2000) prices(5 4.8 4.75) graph
invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000 2000) prices(5 4.8 4.75) incremental graph
clear
set obs 200
gen value = runiform()^3
invmodel abc, value(value) graph
graph drop _all

/* 11. Scale: 200,000 products in 500 firms ------------------------------ */
clear
set seed 2027
set obs 200000
gen firm  = ceil(_n/400)
gen D     = runiformint(200, 20000)
gen S     = runiform(20, 150)
gen price = runiform(1, 80)
gen space = runiform(0.5, 3)
gen cap   = 60000
timer clear 1
timer on 1
invmodel eoq, demand(D) ordercost(S) holdrate(.22) price(price) generate(e) by(firm) frame(f1)
invmodel rop, dmean(D/250) dsd(.3*D/250) leadtime(7) service(.98) generate(r) by(firm) frame(f2)
invmodel qr, demand(D) ordercost(S) holdcost(.22*price) shortcost(2*price) ///
    ltdmean(7*D/250) ltdsd(sqrt(7)*.3*D/250) generate(q)
invmodel multiitem, demand(D) ordercost(S) holdcost(.22*price) unituse(space) ///
    capacity(cap) by(firm) generate(mi) frame(f3)
invmodel abc, usage(D) unitcost(price) by(firm) generate(abc) frame(f4)
timer off 1
frame f1: assert _N == 500
assert !missing(e_q, r_rop, q_q, mi_q)
timer list 1

di as txt _n "invmodel: all certification tests passed."
