* pertcpm_cert.do -- certification script for pertcpm 1.1.1
* Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
* Run with:  do pertcpm_cert.do   (stops at the first failed assertion)

cscript "pertcpm certification" adofile pertcpm
version 16
set more off
which pertcpm

* test data (Hillier & Lieberman, Reliable Construction Co.), saved once and
* reloaded by -_mkdata- before each test
clear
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
tempfile pcpmdata
save "`pcpmdata'"
global PCPM_CERTDATA "`pcpmdata'"

capture program drop _mkdata
program define _mkdata
    use "$PCPM_CERTDATA", clear
end

/* ===================================================================== */
/* 1. Known answers: Hillier & Lieberman, Reliable Construction Co.       */
/* ===================================================================== */
_mkdata
pertcpm act, predecessors(pred) duration(dur) generate(s) notable
assert r(N) == 14
assert r(duration) == 44
assert r(n_critical) == 8
assert r(n_paths) == 1
assert "`r(path1)'" == "A-B-C-E-F-J-L-N"
assert "`r(critical)'" == "A B C E F J L N"
assert "`r(method)'" == "CPM"
matrix S = r(schedule)
assert rowsof(S) == 14 & colsof(S) == 9

* scheduling identities that must hold for every activity
assert s_ef == s_es + s_te
assert s_lf == s_ls + s_te
assert reldif(s_tf, s_ls - s_es) < 1e-10
assert s_tf >= 0 & s_ff >= 0
assert s_ff <= s_tf + 1e-10
assert (s_tf == 0) == (s_crit == 1)
assert s_es >= 0 & s_lf <= 44
quietly summarize s_ef
assert r(max) == 44
* textbook values for selected activities
assert s_es == 16 & s_ls == 20 if act == "D"
assert s_es == 29 & s_ls == 33 if act == "H"
assert s_tf == 4 if inlist(act, "D", "G")

/* 2. PERT: mean 44, variance 9, P(T <= 47) = 0.8413 --------------------- */
_mkdata
pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) ///
    target(47) probability(.95) generate(p) notable
assert reldif(r(duration), 44) < 1e-10
assert reldif(r(variance), 9) < 1e-10
assert reldif(r(sd), 3) < 1e-10
assert abs(r(prob) - normal(1)) < 1e-10
assert abs(r(time_p) - (44 + invnormal(.95)*3)) < 1e-8
assert "`r(method)'" == "PERT"
assert reldif(p_te, (a + 4*m + b)/6) < 1e-12
assert reldif(p_var, ((b - a)/6)^2) < 1e-12 | p_var == 0

/* 3. Monte Carlo: reproducible with seed; merge-event bias ------------- */
_mkdata
pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) ///
    target(47) simulate(20000) seed(12345) generate(mc) notable
local m1 = r(sim_mean)
local p1 = r(sim_prob)
assert r(sim_mean) > 44.1 & r(sim_mean) < 44.6
assert r(sim_prob) > 0.79 & r(sim_prob) < 0.84
assert r(sim_prob) < r(prob)
assert mc_ci == 1 if inlist(act, "A", "B", "C")
assert mc_ci >= 0 & mc_ci <= 1
matrix Q = r(sim_quantiles)
assert rowsof(Q) == 9
forvalues k = 2/9 {
    assert Q[`k', 2] >= Q[`k'-1, 2]
}
pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) ///
    target(47) simulate(20000) seed(12345) notable
assert r(sim_mean) == `m1'
assert r(sim_prob) == `p1'
foreach d in triangular uniform {
    pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) ///
        simulate(5000) simdist(`d') seed(1) notable
    assert "`r(simdist)'" == "`d'"
    assert r(sim_mean) > 40 & r(sim_mean) < 60
}

/* 4. Crashing: deadline 40 costs 140; all-crash duration 28 ------------ */
_mkdata
pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc) ///
    crashcost(cc) deadline(40) tradeoff generate(k) notable
assert abs(r(crash_cost) - 140) < 1e-4
assert abs(r(duration_crashed) - 40) < 1e-6
assert r(duration_min) == 28
assert r(normal_cost) == 4550
assert abs(r(total_cost) - 4690) < 1e-4
assert abs(k_crash - 2) < 1e-6 if inlist(act, "F", "J")
assert abs(k_crash) < 1e-6 if !inlist(act, "F", "J")
assert k_newdur >= dc - 1e-8 & k_newdur <= dur + 1e-8
matrix T = r(tradeoff)
assert T[1, 1] == 44 & T[1, 2] == 0
assert T[rowsof(T), 1] == 28
forvalues k = 2/`= rowsof(T)' {
    assert T[`k', 2] >= T[`k'-1, 2] - 1e-6
}
* deadline at or above the normal duration costs nothing
pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc) ///
    crashcost(cc) deadline(50) notable
assert r(crash_cost) == 0
* deadline as a variable
gen dl = 40
pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc) ///
    crashcost(cc) deadline(dl) notable
assert abs(r(crash_cost) - 140) < 1e-4

/* 5. Resources, levelling, S-curves ------------------------------------ */
_mkdata
pertcpm act, pred(pred) duration(dur) resource(workers) level ///
    cost(budget) generate(r) notable
assert r(duration) == 44
assert r(budget) == 4550
assert r(peak_levelled) < .
matrix P = r(resource_profile)
assert rowsof(P) == 44
matrix C = r(scurve)
assert abs(C[rowsof(C), 2] - 4550) < 1e-6
assert abs(C[rowsof(C), 3] - 4550) < 1e-6
assert C[1, 2] == 0
* levelled schedule respects precedence and the project duration
assert r_lstart >= r_es - 1e-9 & r_lstart <= r_ls + 1e-9
assert r_lstart + dur <= 44 + 1e-9
* total resource-time is unchanged by levelling
mata: P = st_matrix("P"); assert(abs(sum(P[., 3]) - sum(P[., 5])) < 1e-8)

/* 6. Lags (and leads) and calendar dates ------------------------------- */
_mkdata
replace pred = "A(2)" if act == "B"
pertcpm act, pred(pred) duration(dur) notable generate(g)
assert r(duration) == 46
assert g_es == 4 if act == "B"
replace pred = "A(-1)" if act == "B"
pertcpm act, pred(pred) duration(dur) notable
assert r(duration) == 43
_mkdata
pertcpm act, pred(pred) duration(dur) startdate(2027-01-04) workdays ///
    generate(c) notable
assert c_esdate == td(04jan2027) if act == "A"
assert c_efdate == td(05jan2027) if act == "A"
assert dow(c_esdate) >= 1 & dow(c_esdate) <= 5
assert dow(c_efdate) >= 1 & dow(c_efdate) <= 5
pertcpm act, pred(pred) duration(dur) startdate(2027-01-04) generate(cd) notable
assert cd_esdate == td(04jan2027) + cd_es

/* 7. Input variants: numeric IDs, separators, if/in, replace ---------- */
_mkdata
encode act, gen(nid)
gen str20 npred = ""
replace npred = "1"     if act == "B"
replace npred = "2"     if act == "C"
replace npred = "3"     if inlist(act, "D", "E", "I")
replace npred = "5"     if act == "F"
replace npred = "4"     if act == "G"
replace npred = "5;7"   if act == "H"
replace npred = "6 9"   if act == "J"
replace npred = "10"    if inlist(act, "K", "L")
replace npred = "8"     if act == "M"
replace npred = "11,12" if act == "N"
pertcpm nid, pred(npred) duration(dur) notable
assert r(duration) == 44
_mkdata
pertcpm act in 1/3, pred(pred) duration(dur) notable
assert r(duration) == 16 & r(N) == 3
pertcpm act, pred(pred) duration(dur) generate(s) notable
pertcpm act, pred(pred) duration(dur) generate(s) replace notable
rcof "pertcpm act, pred(pred) duration(dur) generate(s) notable" == 110

/* 8. Many projects: by() must reproduce the single-project answers ---- */
_mkdata
expand 3
bysort act: gen proj = _n
replace dur = dur + 1 if proj == 2 & act == "G"
replace dur = dur * 2 if proj == 3
pertcpm act, pred(pred) duration(dur) by(proj) generate(bb) frame(pr) notable
assert r(projects) == 3
assert r(N) == 42
frame pr {
    assert _N == 3
    assert duration[1] == 44 & duration[2] == 44 & duration[3] == 88
    assert n_critical[1] == 8
    assert n_critical[2] == 8
}
pertcpm act if proj == 3, pred(pred) duration(dur) generate(one) notable
assert bb_es == one_es if proj == 3
assert bb_tf == one_tf if proj == 3
* string group variable, saving()
gen str5 sproj = "P" + string(proj)
tempfile res
pertcpm act, pred(pred) duration(dur) by(sproj) saving("`res'", replace) notable
use "`res'", clear
assert _N == 3
assert sproj[1] == "P1"

/* 9. Errors are trapped with informative return codes (rcof checks the
   return code silently, so no error messages appear in the log) ----------------- */
_mkdata
rcof "pertcpm act, pred(pred)" == 198
rcof "pertcpm act, pred(pred) duration(dur) optimistic(a) mostlikely(m) pessimistic(b)" == 198
rcof "pertcpm act, pred(pred) duration(dur) target(47)" == 198
rcof "pertcpm act, pred(pred) optimistic(a) mostlikely(m)" == 198
rcof "pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) simgraph" == 198
rcof "pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc) crashcost(cc) deadline(27) notable" == 498
rcof "pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc)" == 198
rcof "pertcpm act, pred(pred) duration(dur) level" == 198
rcof "pertcpm act, pred(pred) duration(dur) frame(x)" == 198
gen p1 = 1
rcof "pertcpm act, pred(pred) duration(dur) by(p1) gantt" == 198
preserve
replace dur = -1 in 1
rcof "pertcpm act, pred(pred) duration(dur)" == 498
restore
preserve
replace m = 20 in 1
rcof "pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b)" == 498
restore
preserve
replace pred = "N" if act == "A"
rcof "pertcpm act, pred(pred) duration(dur) notable" == 498
restore
preserve
replace pred = "Z" if act == "B"
rcof "pertcpm act, pred(pred) duration(dur) notable" == 111
restore
preserve
replace pred = "B" if act == "B"
rcof "pertcpm act, pred(pred) duration(dur) notable" == 198
restore
preserve
replace act = "A" if act == "B"
rcof "pertcpm act, pred(pred) duration(dur) notable" == 198
restore
preserve
replace pred = "A(x)" if act == "B"
rcof "pertcpm act, pred(pred) duration(dur) notable" == 198
restore

di as txt "Error handling: all expected errors were trapped with the correct return codes (checked silently)."

/* 10. Graphs run without error ---------------------------------------- */
_mkdata
pertcpm act, pred(pred) duration(dur) gantt network notable
pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc) crashcost(cc) ///
    tradeoff notable
pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) target(47) ///
    simulate(2000) seed(1) simgraph notable
pertcpm act, pred(pred) duration(dur) resource(workers) level resgraph ///
    cost(budget) scurve notable
graph drop _all

/* 11. Scale: 1,000 projects in one call ------------------------------- */
_mkdata
expand 1000
bysort act: gen proj = _n
set seed 99
replace dur = dur * runiform(0.8, 1.3)
timer clear 1
timer on 1
pertcpm act, pred(pred) duration(dur) by(proj) generate(big) notable
timer off 1
assert r(projects) == 1000
assert r(N) == 14000
assert big_ef == big_es + big_te
timer list 1

macro drop PCPM_CERTDATA
di as txt _n "pertcpm: all certification tests passed."
