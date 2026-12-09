* Certification script for ortransport
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
cscript "ortransport certification" adofile ortransport _or_engine _or_fileopt _or_noopts
version 14.0

* ---------- 1. known answers from three starting methods ----------
matrix C = (19, 30, 50, 10 \ 70, 30, 40, 60 \ 40, 8, 70, 20)
matrix s = (7 \ 9 \ 18)
matrix d = (5, 8, 7, 14)
local init_nwc 1015
local init_lcm 814
local init_vam 779
foreach m in nwc lcm vam {
    ortransport, cost(C) supply(s) demand(d) method(`m')
    assert "`r(status)'" == "optimal"
    assert "`r(method)'" == "`m'"
    assert reldif(r(initial), `init_`m'') < 1e-8
    assert reldif(r(total), 743) < 1e-8
    matrix X = r(X)
    matrix U = r(u)
    matrix V = r(v)
    * flows meet every supply and demand exactly
    mata: st_numscalar("dev", max(abs(rowsum(st_matrix("X")) - st_matrix("s"))))
    assert dev < 1e-8
    mata: st_numscalar("dev", max(abs(colsum(st_matrix("X")) - st_matrix("d"))))
    assert dev < 1e-8
    assert X[1,1] >= 0
    * dual feasibility, complementary slackness and strong duality
    mata: st_numscalar("dmin", min(st_matrix("C") :- st_matrix("U") :- st_matrix("V")))
    assert dmin > -1e-8
    mata: st_numscalar("cs", max(abs(st_matrix("X") :* (st_matrix("C") :- st_matrix("U") :- st_matrix("V")))))
    assert cs < 1e-8
    mata: st_numscalar("dual", st_matrix("s")'*st_matrix("U") + st_matrix("d")*st_matrix("V")')
    assert reldif(dual, 743) < 1e-8
    assert abs(U[1,1]) < 1e-12
}
* auto chooses VAM for small problems
ortransport, cost(C) supply(s) demand(d) nosteps
assert "`r(method)'" == "vam"

* ---------- 2. unbalanced, maximization, prohibited routes, degeneracy ----------
matrix C = (4, 8, 8 \ 16, 24, 16 \ 8, 16, 24)
matrix s = (76 \ 82 \ 77)
matrix d = (72, 102, 41)
ortransport, cost(C) supply(s) demand(d) nosteps
assert reldif(r(total), 2424) < 1e-8
matrix X = r(X)
assert colsof(X) == 4
mata: st_numscalar("dev", max(abs(rowsum(st_matrix("X")) - st_matrix("s"))))
assert dev < 1e-8
mata: X = st_matrix("X"); st_numscalar("dev", max(abs(colsum(X[., (1..3)]) - st_matrix("d"))))
assert dev < 1e-8
matrix P = (12, ., 10 \ 9, 14, 8 \ 11, 7, 13)
ortransport, cost(P) supply(s) demand(d) max nosteps
assert "`r(status)'" == "optimal"
assert reldif(r(total), 2685) < 1e-8
matrix X = r(X)
assert X[1,2] == 0
* no feasible schedule avoids the prohibited routes
matrix P = (1, . \ ., 1)
matrix s2 = (5 \ 5)
matrix d2 = (3, 7)
ortransport, cost(P) supply(s2) demand(d2) nosteps
assert "`r(status)'" == "infeasible"
* degenerate starting solution (NWC exhausts a row and a column together)
matrix C = (1, 4 \ 3, 2)
matrix s2 = (10 \ 20)
matrix d2 = (10, 20)
ortransport, cost(C) supply(s2) demand(d2) method(nwc)
assert reldif(r(total), 50) < 1e-8
* degenerate start for every method and with dataset-free VAM/LCM (regression)
foreach m2 in nwc lcm vam {
    ortransport, cost(C) supply(s2) demand(d2) method(`m2') nosteps
    assert reldif(r(total), 50) < 1e-8
}
* alternative optima flag
matrix C = (1, 1 \ 1, 1)
ortransport, cost(C) supply(s2) demand(d2) nosteps
assert reldif(r(total), 30) < 1e-8
assert r(alternative) == 1

* ---------- 3. random problems: all starting methods reach the same optimum ----------
set seed 20261206
forvalues rep = 1/20 {
    local m = 2 + mod(`rep', 5)
    local n = 2 + mod(3*`rep', 5)
    matrix C = J(`m', `n', .)
    matrix s = J(`m', 1, .)
    matrix d = J(1, `n', .)
    local ts 0
    forvalues i = 1/`m' {
        matrix s[`i',1] = round(runiform(5, 40))
        local ts = `ts' + s[`i',1]
        forvalues j = 1/`n' {
            matrix C[`i',`j'] = round(runiform(1, 20))
        }
    }
    local td 0
    forvalues j = 1/`n' {
        matrix d[1,`j'] = round(runiform(5, 40))
        local td = `td' + d[1,`j']
    }
    local z ""
    foreach m2 in nwc lcm vam {
        ortransport, cost(C) supply(s) demand(d) method(`m2') nosteps
        assert "`r(status)'" == "optimal"
        assert r(initial) >= r(total) - 1e-8
        if "`z'" == "" local z = r(total)
        else assert reldif(r(total), `z') < 1e-8
        ortransport, cost(C) supply(s) demand(d) method(`m2') max nosteps
        assert "`r(status)'" == "optimal"
        if "`zmax'" == "" | "`m2'" == "nwc" local zmax = r(total)
        else assert reldif(r(total), `zmax') < 1e-8
    }
    assert `zmax' >= `z' - 1e-8
}

* ---------- 4. dataset input, cost ranging and saving() ----------
clear
input str6 src str6 dst cost sup dem
"S1" "D1" 19  7  5
"S1" "D2" 30  7  8
"S1" "D3" 50  7  7
"S1" "D4" 10  7 14
"S2" "D1" 70  9  5
"S2" "D2" 30  9  8
"S2" "D3" 40  9  7
"S2" "D4" 60  9 14
"S3" "D1" 40 18  5
"S3" "D2"  8 18  8
"S3" "D3" 70 18  7
"S3" "D4" 20 18 14
end
tempfile routes
ortransport cost, from(src) to(dst) supply(sup) demand(dem) saving(`"`routes'"', replace)
assert reldif(r(total), 743) < 1e-8
assert r(routes_used) >= 1
assert _N == 12
preserve
use `"`routes'"', clear
assert _N == 12
quietly summarize flow
assert reldif(r(sum), 34) < 1e-8
gen double cst = flow*unit_cost
quietly summarize cst
assert reldif(r(sum), 743) < 1e-8
local K = _N
forvalues k = 1/`K' {
    local f`k' = from[`k']
    local t`k' = to[`k']
    local fl`k' = flow[`k']
    local b`k' = basic[`k']
    local ai`k' = allow_inc[`k']
    local ad`k' = allow_dec[`k']
}
restore
* within its range a route's cost change moves the total by flow x change only
local nchk 0
forvalues k = 1/`K' {
    if `b`k'' == 1 & `fl`k'' > 0 & !missing(`ai`k'') {
        if `ai`k'' > 0.01 {
            local delta = `ai`k''/2
            quietly replace cost = cost + `delta' if src == "`f`k''" & dst == "`t`k''"
            ortransport cost, from(src) to(dst) supply(sup) demand(dem) nosteps
            assert reldif(r(total), 743 + `fl`k''*`delta') < 1e-8
            quietly replace cost = cost - `delta' if src == "`f`k''" & dst == "`t`k''"
            local ++nchk
        }
    }
    if `b`k'' == 0 & !missing(`ad`k'') {
        if `ad`k'' > 0.01 {
            local delta = `ad`k''/2
            quietly replace cost = cost - `delta' if src == "`f`k''" & dst == "`t`k''"
            ortransport cost, from(src) to(dst) supply(sup) demand(dem) nosteps
            assert reldif(r(total), 743) < 1e-8
            quietly replace cost = cost + `delta' if src == "`f`k''" & dst == "`t`k''"
            local ++nchk
        }
    }
}
assert `nchk' >= 3
* numeric identifiers with value labels
encode src, gen(srcn)
encode dst, gen(dstn)
ortransport cost, from(srcn) to(dstn) supply(sup) demand(dem) nosteps
assert reldif(r(total), 743) < 1e-8
* a missing cost prohibits that route; if qualifier
replace cost = . if src == "S3" & dst == "D2"
ortransport cost, from(src) to(dst) supply(sup) demand(dem) nosteps
assert "`r(status)'" == "optimal"
assert r(total) > 743
replace cost = 8 if src == "S3" & dst == "D2"
ortransport cost if dst != "D4", from(src) to(dst) supply(sup) demand(dem) nosteps
assert "`r(status)'" == "optimal"
* data errors
preserve
replace sup = 8 in 2
rcof "ortransport cost, from(src) to(dst) supply(sup) demand(dem)" == 459
restore
preserve
expand 2 in 1
rcof "ortransport cost, from(src) to(dst) supply(sup) demand(dem)" == 459
restore
preserve
replace dem = . if dst == "D4"
rcof "ortransport cost, from(src) to(dst) supply(sup) demand(dem)" == 416
restore
rcof "ortransport cost, from(src) supply(sup) demand(dem)" == 198

* ---------- 5. option and matrix errors ----------
matrix C = (19, 30, 50, 10 \ 70, 30, 40, 60 \ 40, 8, 70, 20)
matrix s = (7 \ 9 \ 18)
matrix d = (5, 8, 7, 14)
rcof "ortransport, cost(C) supply(s)" == 198
rcof "ortransport, cost(C) supply(s) demand(d) method(russell)" == 198
rcof "ortransport, cost(C) supply(s) demand(d) engine(gurobi)" == 198
matrix sneg = (-7 \ 9 \ 18)
rcof "ortransport, cost(C) supply(sneg) demand(d)" == 411
matrix s4 = (7 \ 9 \ 18 \ 1)
rcof "ortransport, cost(C) supply(s4) demand(d)" == 503
matrix CM = J(3, 4, .)
rcof "ortransport, cost(CM) supply(s) demand(d)" == 498

* ---------- 6. Python engine (Stata 16+ with NumPy and SciPy) ----------
if c(stata_version) >= 16 {
    capture quietly orstata, checkpython
    if r(python_ok) == 1 {
        ortransport cost, from(src) to(dst) supply(sup) demand(dem) engine(python)
        assert "`r(engine)'" == "python"
        assert reldif(r(total), 743) < 1e-7
        matrix U = r(u)
        assert abs(U[1,1]) < 1e-9
        ortransport, cost(C) supply(s) demand(d) engine(python)
        assert reldif(r(total), 743) < 1e-7
        matrix P = (1, . \ ., 1)
        matrix s2 = (5 \ 5)
        matrix d2 = (3, 7)
        ortransport, cost(P) supply(s2) demand(d2) engine(python)
        assert "`r(status)'" == "infeasible"
    }
    else di as txt "(Python engine not available: engine(python) checks skipped)"
}

di as res "ortransport certification completed successfully"
