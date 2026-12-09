* Certification script for orassign
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
cscript "orassign certification" adofile orassign _or_engine _or_fileopt _or_noopts
version 14.0

* ---------- 1. known answers: Hungarian steps and fast solver agree ----------
matrix T = (10, 12, 19, 11 \ 5, 10, 7, 8 \ 12, 14, 13, 11 \ 8, 15, 11, 9)
matrix rownames T = Ade Bola Chidi Dupe
foreach o in steps nosteps {
    orassign, cost(T) `o'
    assert "`r(status)'" == "optimal"
    assert reldif(r(total), 38) < 1e-8
    matrix A = r(assign)
    matrix U = r(u)
    matrix V = r(v)
    * a permutation matrix
    mata: A = st_matrix("A"); st_numscalar("dev", max(abs(rowsum(A) :- 1)) + max(abs(colsum(A) :- 1)))
    assert dev < 1e-12
    * total from the assignment, dual feasibility, strong duality
    mata: st_numscalar("tot", sum(st_matrix("A") :* st_matrix("T")))
    assert reldif(tot, 38) < 1e-8
    mata: st_numscalar("dmin", min(st_matrix("T") :- st_matrix("U") :- st_matrix("V")))
    assert dmin > -1e-8
    mata: st_numscalar("dual", sum(st_matrix("U")) + sum(st_matrix("V")))
    assert reldif(dual, 38) < 1e-8
}
assert "`r(solver)'" == "jv"
orassign, cost(T) steps
assert "`r(solver)'" == "hungarian"
* forcing penalties: zero on the optimal pairs, non-negative elsewhere
matrix F = r(forcing)
matrix A = r(assign)
mata: st_numscalar("fz", sum(st_matrix("F") :* st_matrix("A")))
assert abs(fz) < 1e-8
mata: st_numscalar("fmin", min(st_matrix("F")))
assert fmin > -1e-8
* forcing a pair raises the total by exactly its penalty
mata: F = st_matrix("F"); A = st_matrix("A"); st_numscalar("f12", F[1,3]); st_numscalar("a12", A[1,3])
assert a12 == 0
matrix T2 = T
forvalues j = 1/4 {
    if `j' != 3 matrix T2[1,`j'] = .
}
forvalues i = 2/4 {
    matrix T2[`i',3] = .
}
orassign, cost(T2) nosteps
assert reldif(r(total), 38 + f12) < 1e-8

* ---------- 2. maximization, unbalanced, prohibited, infeasible ----------
matrix S = (62, 78, 50, 101, 82 \ 71, 84, 61, 73, 59 \ 87, 92, 111, 71, 81 \ 48, 64, 87, 77, .)
foreach o in steps nosteps {
    orassign, cost(S) max `o'
    assert reldif(r(total), 359) < 1e-8
    matrix A = r(assign)
    assert rowsof(A) == 5 & colsof(A) == 5
    assert A[4,5] == 0
}
matrix S2 = (1, . \ 2, .)
orassign, cost(S2) nosteps
assert "`r(status)'" == "infeasible"
* alternative optima
matrix E = J(3, 3, 4)
orassign, cost(E) nosteps
assert reldif(r(total), 12) < 1e-8
assert r(alternative) == 1
* 1 x 1 and rectangular cases
matrix O = (7)
orassign, cost(O)
assert reldif(r(total), 7) < 1e-8
matrix R = (4, 1, 3 \ 2, 0, 5)
orassign, cost(R) nosteps
assert reldif(r(total), 3) < 1e-8

* ---------- 3. random problems: Hungarian = fast solver, min and max ----------
set seed 20261206
forvalues rep = 1/30 {
    local m = 2 + mod(`rep', 6)
    local n = 2 + mod(2*`rep', 6)
    matrix C = J(`m', `n', .)
    forvalues i = 1/`m' {
        forvalues j = 1/`n' {
            matrix C[`i',`j'] = round(runiform(0, 30))
        }
    }
    foreach sense in "" "max" {
        orassign, cost(C) `sense' steps
        assert "`r(status)'" == "optimal"
        local z = r(total)
        orassign, cost(C) `sense' nosteps
        assert reldif(r(total), `z') < 1e-8
    }
}

* ---------- 3b. fast solver on a larger problem (regression: no hang) ----------
set seed 61
matrix C = J(60, 60, .)
forvalues i = 1/60 {
    forvalues j = 1/60 {
        matrix C[`i',`j'] = round(runiform(1, 500))
    }
}
orassign, cost(C) nosteps
assert "`r(status)'" == "optimal"
assert "`r(solver)'" == "jv"
matrix A = r(assign)
matrix U = r(u)
matrix V = r(v)
mata: A = st_matrix("A"); st_numscalar("dev", max(abs(rowsum(A) :- 1)) + max(abs(colsum(A) :- 1)))
assert dev < 1e-12
mata: st_numscalar("tot", sum(st_matrix("A") :* st_matrix("C")))
assert reldif(tot, r(total)) < 1e-10
mata: st_numscalar("dmin", min(st_matrix("C") :- st_matrix("U") :- st_matrix("V")))
assert dmin > -1e-8
mata: st_numscalar("dual", sum(st_matrix("U")) + sum(st_matrix("V")))
assert reldif(dual, r(total)) < 1e-8

* ---------- 4. dataset input and saving() ----------
clear
set obs 16
gen worker = ceil(_n/4)
label define wk 1 "Ade" 2 "Bola" 3 "Chidi" 4 "Dupe"
label values worker wk
gen job = mod(_n - 1, 4) + 1
gen time = .
local vals 10 12 19 11 5 10 7 8 12 14 13 11 8 15 11 9
forvalues i = 1/16 {
    local v : word `i' of `vals'
    quietly replace time = `v' in `i'
}
tempfile pairs
orassign time, from(worker) to(job) saving(`"`pairs'"', replace)
assert reldif(r(total), 38) < 1e-8
assert _N == 16
preserve
use `"`pairs'"', clear
assert _N == 16
quietly count if assigned == 1
assert r(N) == 4
quietly summarize cost if assigned == 1
assert reldif(r(sum), 38) < 1e-8
assert row == "Ade" in 1
restore
* string identifiers and if qualifier (drop Dupe: 3 workers, 4 jobs)
decode worker, gen(wname)
orassign time if wname != "Dupe", from(wname) to(job) nosteps
assert "`r(status)'" == "optimal"
* missing cost = prohibited pair
replace time = . if worker == 1 & job == 1
orassign time, from(worker) to(job) nosteps
assert "`r(status)'" == "optimal"
* data errors
preserve
expand 2 in 2
rcof "orassign time, from(worker) to(job)" == 459
restore
rcof "orassign time, from(worker)" == 198

* ---------- 5. option errors ----------
matrix T = (10, 12 \ 5, 10)
rcof "orassign" == 198
rcof "orassign, cost(T) engine(lapjv)" == 198
rcof "orassign, cost(nosuchmatrix)" == 111
matrix TM = J(2, 2, .)
rcof "orassign, cost(TM)" == 498

* ---------- 6. Python engine (Stata 16+ with NumPy and SciPy) ----------
if c(stata_version) >= 16 {
    capture quietly orstata, checkpython
    if r(python_ok) == 1 {
        matrix T = (10, 12, 19, 11 \ 5, 10, 7, 8 \ 12, 14, 13, 11 \ 8, 15, 11, 9)
        orassign, cost(T) engine(python)
        assert "`r(engine)'" == "python"
        assert reldif(r(total), 38) < 1e-8
        matrix S = (62, 78, 50, 101, 82 \ 71, 84, 61, 73, 59 \ 87, 92, 111, 71, 81 \ 48, 64, 87, 77, .)
        orassign, cost(S) max engine(python)
        assert reldif(r(total), 359) < 1e-8
    }
    else di as txt "(Python engine not available: engine(python) checks skipped)"
}

di as res "orassign certification completed successfully"
