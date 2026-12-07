* pertcpm_examples.do -- certification examples with known answers
* Data: Hillier & Lieberman, Introduction to Operations Research,
* Reliable Construction Co. project.
version 16
clear all
set more off

input str1 act str5 pred dur a m b dc nc cc workers budget
A ""     2  1  2    3  1 180 280  3 180
B "A"    4  2  3.5  8  2 320 420  4 320
C "B"   10  6  9   18  7 620 860  5 620
D "C"    6  4  5.5 10  4 260 340  2 260
E "C"    4  1  4.5  5  3 410 570  6 410
F "E"    5  4  4   10  3 180 260  3 180
G "D"    7  5  6.5 11  4 900 1020 4 900
H "E,G"  9  5  8   17  6 200 380  2 200
I "C"    7  3  7.5  9  5 210 270  5 210
J "F,I"  8  3  9    9  6 430 490  6 430
K "J"    4  4  4    4  3 160 200  2 160
L "J"    5  1  5.5  7  3 250 350  3 250
M "H"    2  1  2    3  1 100 200  1 100
N "K,L"  6  5  5.5  9  3 330 510  4 330
end

* 1. CPM: 44 weeks, critical path A-B-C-E-F-J-L-N
pertcpm act, predecessors(pred) duration(dur) gantt network generate(s)
assert r(duration) == 44
assert "`r(path1)'" == "A-B-C-E-F-J-L-N"
assert s_tf == 0 if inlist(act, "A","B","C","E","F","J","L","N")

* 2. PERT: mean 44, variance 9, P(T <= 47) = 0.8413
pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) target(47) probability(.95)
assert reldif(r(duration), 44) < 1e-8
assert reldif(r(variance), 9) < 1e-8
assert abs(r(prob) - 0.8413) < 1e-4

* 3. Monte Carlo: merge-event bias -- simulated mean about 44.3 and
*    P(T <= 47) about 0.82, below the classical PERT value of 0.84
pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) target(47) ///
    simulate(50000) seed(2027) simgraph generate(p)
assert r(sim_mean) > 44.1 & r(sim_mean) < 44.5
assert r(sim_prob) > 0.80 & r(sim_prob) < 0.83
assert p_ci == 1 if inlist(act, "A", "B", "C")

* 4. Crashing to 40 weeks: minimum cost 140 (F and J by 2 weeks each)
pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc) crashcost(cc) ///
    deadline(40) tradeoff generate(k)
assert abs(r(crash_cost) - 140) < 1e-4
assert abs(r(duration_crashed) - 40) < 1e-6

* 5. Resource levelling and budget S-curves: duration must stay 44
pertcpm act, pred(pred) duration(dur) resource(workers) level cost(budget) ///
    resgraph scurve generate(r)
assert r(duration) == 44
di "peak ES = " r(peak_es) "   peak levelled = " r(peak_levelled)

* 6. Lags and calendar dates: B may start 2 weeks after A finishes
replace pred = "A(2)" if act == "B"
pertcpm act, pred(pred) duration(dur) startdate(2027-01-04) workdays notable generate(c)
assert r(duration) == 46
replace pred = "A" if act == "B"

* 7. Many projects at once: 500 copies of the network with randomised durations
preserve
expand 500
bysort act: gen project = _n
set seed 2027
replace dur = dur * runiform(0.8, 1.3)
pertcpm act, pred(pred) duration(dur) by(project) generate(b) notable ///
    frame(projects)
assert r(projects) == 500
frame projects: summarize duration n_critical
restore

di as txt _n "All pertcpm checks passed."
