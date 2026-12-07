* invmodel_examples.do -- certification examples with known answers
version 16
clear all
set more off

* 1. Classic EOQ: D = 1000, S = 10, H = 0.5 -> Q* = 200, cost = 100; sensitivity tables
invmodel eoq, demand(1000) ordercost(10) holdcost(0.5) leadtime(5) days(250) sensitivity graph sawtooth
assert abs(r(Q) - 200) < 1e-8
assert abs(r(tc) - 100) < 1e-8
assert abs(r(rop) - 20) < 1e-8

* 2. Pack-size rounding: cartons of 48 -> best multiple is 192
invmodel eoq, demand(1000) ordercost(10) holdcost(0.5) packsize(48)
assert r(Q) == 192

* 3. EPQ -> Q* = 230.94, cost = 86.60
invmodel epq, demand(1000) production(4000) setupcost(10) holdcost(0.5) graph
assert abs(r(Q) - 230.9401077) < 1e-6
assert abs(r(tc) - 86.6025404) < 1e-6

* 4. Planned backorders -> Q* = 223.61, S* = 44.72
invmodel backorder, demand(1000) ordercost(10) holdcost(0.5) shortcost(2) graph
assert abs(r(Q) - 223.6067977) < 1e-6
assert abs(r(Smax) - 44.7213595) < 1e-6

* 5. All-units discounts (Heizer & Render) -> order 1000, cost 24,725
invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000 2000) prices(5 4.8 4.75) graph
assert r(Q) == 1000
assert abs(r(tc) - 24725) < 1e-6

* 6. Incremental discounts on the same data -> Q = 1610.51, cost = 25,566.09
invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000 2000) prices(5 4.8 4.75) incremental graph
assert abs(r(Q) - 1610.5123) < 1e-3
assert abs(r(tc) - 25566.0918) < 1e-3

* 7. Reorder point: cycle service 95%, and fill-rate target 99% with Q = 500
invmodel rop, dmean(50) dsd(10) leadtime(4) ltsd(1) service(.95) quantity(500)
assert abs(r(rop) - 288.5780786) < 1e-5
invmodel rop, dmean(50) dsd(10) leadtime(4) ltsd(1) fillrate(.99) quantity(500)
assert abs(r(rop) - 250.7546) < 1e-3

* 8. (Q, R) policy, Hadley-Whitin with shortage cost 25 -> Q = 182.88, R = 149.27, cost = 928.57
invmodel qr, demand(1200) ordercost(50) holdcost(4) shortcost(25) ltdmean(100) ltdsd(25)
assert abs(r(Q) - 182.8757) < 1e-3
assert abs(r(R) - 149.2656) < 1e-3
assert abs(r(tc) - 928.5654) < 1e-3
invmodel qr, demand(1200) ordercost(50) holdcost(4) fillrate(.98) ltdmean(100) ltdsd(25)
assert abs(r(R) - 117.9511) < 1e-3

* 9. Periodic review: T = 7, L = 3 -> order-up-to level 552.01
invmodel periodic, dmean(50) dsd(10) review(7) leadtime(3) service(.95)
assert abs(r(S) - 552.0148) < 1e-3

* 10. Newsvendor
invmodel newsvendor, price(10) cost(6) salvage(2) normal(100 20)
assert abs(r(Q) - 100) < 1e-8
invmodel newsvendor, price(10) cost(4) poisson(4)
assert r(Q) == 4

* 11. Multi-item EOQ with storage capacity 800 -> lambda = 1.2115
clear
input double(D S H w)
1000  50 2 2
 500  75 3 1
2000 100 1 1.5
end
invmodel multiitem, demand(D) ordercost(S) holdcost(H) unituse(w) capacity(800) generate(m)
assert abs(m_lambda[1] - 1.2114863) < 1e-5
assert abs(m_q[3] - 293.7856) < 1e-3

* 12. Big data: 50 firms x 400 products, 24 months of demand
clear
set seed 2027
set obs 20000
gen firm    = ceil(_n/400)
gen product = _n
gen D       = runiformint(200, 20000)
gen S       = runiform(20, 150)
gen price   = runiform(1, 80)
gen dbar    = D/250
gen dsd     = runiform(0.1, 0.6)*dbar
gen space   = runiform(0.5, 3)
gen cap     = 60000
invmodel eoq, demand(D) ordercost(S) holdrate(.22) price(price) leadtime(7) days(250) ///
    generate(e) by(firm) frame(firm_eoq)
invmodel rop, dmean(dbar) dsd(dsd) leadtime(7) service(.98) generate(r) by(firm) frame(firm_ss)
invmodel qr, demand(D) ordercost(S) holdcost(.22*price) shortcost(2*price) ///
    ltdmean(7*dbar) ltdsd(sqrt(7)*dsd) generate(q)
invmodel multiitem, demand(D) ordercost(S) holdcost(.22*price) unituse(space) ///
    capacity(cap) by(firm) generate(mi) frame(firm_space)
invmodel abc, usage(D) unitcost(price) by(firm) generate(abc) frame(firm_abc)

* XYZ needs a demand history: expand to 24 months
preserve
keep if firm <= 5
expand 24
bysort product: gen month = _n
gen demand = max(0, rnormal(dbar*21, dsd*sqrt(21)))
invmodel xyz, demand(demand) item(product) generate(xyz)
restore

di as txt _n "All invmodel checks passed."
