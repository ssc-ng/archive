* Certification script for orsimplex
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
cscript "orsimplex certification" adofile orsimplex _or_engine _or_fileopt _or_noopts
version 14.0

* ---------- 1. known answers: Reddy Mikks (maximization, all <=) ----------
matrix c = (5, 4)
matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
matrix b = (24 \ 6 \ 1 \ 2)
orsimplex, c(c) a(A) b(b) fraction
assert "`r(status)'" == "optimal"
assert "`r(sense)'" == "max"
assert reldif(r(Z), 21) < 1e-8
assert reldif(r(W), 21) < 1e-8
matrix X = r(x)
matrix D = r(dual)
matrix SO = r(sens_obj)
matrix SR = r(sens_rhs)
matrix SL = r(slack)
assert reldif(X[1,1], 3) < 1e-8 & reldif(X[1,2], 1.5) < 1e-8
assert reldif(D[1,1], 0.75) < 1e-8 & reldif(D[1,2], 0.5) < 1e-8
assert abs(D[1,3]) < 1e-8 & abs(D[1,4]) < 1e-8
* objective ranging: c1 in [2, 6], c2 in [10/3, 10]
assert reldif(SO[1,4], 1) < 1e-8 & reldif(SO[1,5], 3) < 1e-8
assert reldif(SO[2,4], 6) < 1e-8 & reldif(SO[2,5], 2/3) < 1e-8
* RHS ranging: b1 in [20, 36], b2 in [4, 20/3], b3 and b4 unlimited above
assert reldif(SR[1,4], 12) < 1e-8 & reldif(SR[1,5], 4) < 1e-8
assert reldif(SR[2,4], 2/3) < 1e-8 & reldif(SR[2,5], 2) < 1e-8
assert missing(SR[3,4]) & reldif(SR[3,5], 2.5) < 1e-8
assert missing(SR[4,4]) & reldif(SR[4,5], 0.5) < 1e-8
* complementary slackness
forvalues i = 1/4 {
    assert abs(SL[1,`i']*D[1,`i']) < 1e-8
}
assert r(iterations) >= 2
assert r(alternative) == 0

* ---------- 2. Big-M and two-phase give the same answer ----------
matrix c = (4, 1)
matrix A = (3, 1 \ 4, 3 \ 1, 2)
matrix b = (3 \ 6 \ 4)
foreach m in bigm twophase {
    orsimplex, c(c) a(A) b(b) constraints(= >= <=) min method(`m') fraction
    assert "`r(status)'" == "optimal"
    assert reldif(r(Z), 3.4) < 1e-8
    assert reldif(r(W), 3.4) < 1e-8
    matrix X = r(x)
    matrix D = r(dual)
    assert reldif(X[1,1], 0.4) < 1e-8 & reldif(X[1,2], 1.8) < 1e-8
    assert reldif(D[1,1], 1.4) < 1e-8 & abs(D[1,2]) < 1e-8 & reldif(D[1,3], -0.2) < 1e-8
}
* L/G/E abbreviations and a single type for all constraints
orsimplex, c(c) a(A) b(b) constraints(E G L) min nosteps
assert reldif(r(Z), 3.4) < 1e-8
matrix c = (5, 4)
matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
matrix b = (24 \ 6 \ 1 \ 2)
orsimplex, c(c) a(A) b(b) constraints(<=) nosteps
assert reldif(r(Z), 21) < 1e-8

* ---------- 3. negative right-hand side is flipped ----------
* max x1 + x2 s.t. -x1 - x2 >= -4 (i.e. x1 + x2 <= 4), x1 <= 3 ; Z = 4
matrix c = (1, 1)
matrix A = (-1, -1 \ 1, 0)
matrix b = (-4 \ 3)
orsimplex, c(c) a(A) b(b) constraints(>= <=) nosteps
assert reldif(r(Z), 4) < 1e-8
matrix D = r(dual)
* raising b1 (from -4 toward 0) tightens x1 + x2 <= -b1: shadow price -1
assert reldif(D[1,1], -1) < 1e-8

* ---------- 4. special cases ----------
matrix c = (1, 1)
matrix A = (1, 0 \ 1, 0)
matrix b = (1 \ 2)
foreach m in bigm twophase {
    orsimplex, c(c) a(A) b(b) constraints(<= >=) method(`m') nosteps
    assert "`r(status)'" == "infeasible"
}
matrix A = (1, -1)
matrix b = (1)
orsimplex, c(c) a(A) b(b) nosteps
assert "`r(status)'" == "unbounded"
* Beale's cycling example
matrix c = (0.75, -150, 0.02, -6)
matrix A = (0.25, -60, -0.04, 9 \ 0.5, -90, -0.02, 3 \ 0, 0, 1, 0)
matrix b = (0 \ 0 \ 1)
orsimplex, c(c) a(A) b(b) nosteps
assert reldif(r(Z), 0.05) < 1e-8
orsimplex, c(c) a(A) b(b) nosteps bland
assert reldif(r(Z), 0.05) < 1e-8
* alternative optima: max 2x1 + 4x2 s.t. x1 + 2x2 <= 5, x1 + x2 <= 4
matrix c = (2, 4)
matrix A = (1, 2 \ 1, 1)
matrix b = (5 \ 4)
orsimplex, c(c) a(A) b(b) nosteps
assert reldif(r(Z), 10) < 1e-8
assert r(alternative) == 1
* iteration limit
matrix c = (5, 4)
matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
matrix b = (24 \ 6 \ 1 \ 2)
orsimplex, c(c) a(A) b(b) iterate(1) nosteps
assert "`r(status)'" == "maxiter"

* ---------- 5. random problems: Big-M = two-phase, strong duality, slackness ----------
set seed 20261206
local ndual 0
forvalues rep = 1/25 {
    local m = 2 + mod(`rep', 3)
    local n = 2 + mod(`rep', 4)
    matrix A = J(`m' + 1, `n', 1)
    matrix b = J(`m' + 1, 1, .)
    matrix c = J(1, `n', .)
    local types ""
    forvalues j = 1/`n' {
        matrix c[1,`j'] = round(runiform(1, 9))
    }
    forvalues i = 1/`m' {
        local lhs 0
        forvalues j = 1/`n' {
            matrix A[`i',`j'] = round(runiform(0, 6))
            local lhs = `lhs' + A[`i',`j']
        }
        * x = (1,...,1) is feasible for every constraint
        local t = mod(`i' + `rep', 3)
        if `t' == 0 {
            matrix b[`i',1] = `lhs' + round(runiform(0, 5))
            local types "`types' <="
        }
        else if `t' == 1 {
            matrix b[`i',1] = `lhs' - round(runiform(0, `lhs'))
            local types "`types' >="
        }
        else {
            matrix b[`i',1] = `lhs'
            local types "`types' ="
        }
    }
    * bounding constraint: sum of x <= 3n
    matrix b[`m' + 1, 1] = 3*`n'
    local types "`types' <="
    foreach sense in max min {
        orsimplex, c(c) a(A) b(b) constraints(`types') `sense' method(twophase) nosteps
        assert "`r(status)'" == "optimal"
        local z1 = r(Z)
        capture matrix D = r(dual)
        if !_rc {
            local ndual = `ndual' + 1
            assert reldif(r(W), r(Z)) < 1e-6
            matrix SL = r(slack)
            forvalues i = 1/`=`m'+1' {
                assert abs(SL[1,`i']*D[1,`i']) < 1e-6
            }
        }
        orsimplex, c(c) a(A) b(b) constraints(`types') `sense' method(bigm) nosteps
        assert "`r(status)'" == "optimal"
        assert reldif(r(Z), `z1') < 1e-6
    }
}
* shadow prices must be available for most of the 50 random problems
assert `ndual' >= 25

* ---------- 6. dataset input, LaTeX and saving() ----------
clear
input str10 row x1 x2 rhs str4 type
"profit"  5 4  .  "max"
"paint1"  6 4 24  "<="
"paint2"  1 2  6  "<="
"market" -1 1  1  "<="
"demand"  0 1  2  "<="
end
tempfile sens
local tex "orsimplex_cert_tableaux.tex"
orsimplex x1 x2, rhs(rhs) ctype(type) cnames(row) latex(`tex', replace) saving(`"`sens'"', replace)
assert reldif(r(Z), 21) < 1e-8
assert _N == 5
confirm file `tex'
erase `tex'
preserve
use `"`sens'"', clear
assert _N == 6
assert section == "variable" in 1/2
assert section == "constraint" in 3/6
assert reldif(value[1], 3) < 1e-8
assert reldif(dual[3], 0.75) < 1e-8
restore
* objective supplied in c() instead of an objective row
drop in 1
matrix c = (5, 4)
orsimplex x1 x2, rhs(rhs) ctype(type) c(c) nosteps
assert reldif(r(Z), 21) < 1e-8
* objective row marked min
clear
input x1 x2 rhs str4 type
4 1 . "min"
3 1 3 "="
4 3 6 ">="
1 2 4 "<="
end
orsimplex x1 x2, rhs(rhs) ctype(type) nosteps
assert "`r(sense)'" == "min"
assert reldif(r(Z), 3.4) < 1e-8
* if qualifier drops the third constraint: min 4x1 + x2 s.t. 3x1 + x2 = 3, 4x1 + 3x2 >= 6
* optimum x1 = 0, x2 = 3, Z = 3
orsimplex x1 x2 if _n != 4, rhs(rhs) ctype(type) nosteps
assert reldif(r(Z), 3) < 1e-8

* nosteps, nosensitivity and nodual are accepted (regression: options starting with no)
matrix c = (5, 4)
matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
matrix b = (24 \ 6 \ 1 \ 2)
orsimplex, c(c) a(A) b(b) nosteps nosensitivity nodual
assert reldif(r(Z), 21) < 1e-8
* saving() with matrix input, and the data in memory are unchanged
sysuse auto, clear
datasignature set
tempfile sv2
orsimplex, c(c) a(A) b(b) nosteps saving(`"`sv2'"', replace)
datasignature confirm
preserve
use `"`sv2'"', clear
assert _N == 6
restore

* ---------- 7. error checks ----------
matrix c = (5, 4)
matrix A = (6, 4 \ 1, 2)
matrix b = (24 \ 6)
rcof "orsimplex, c(c) a(A)" == 198
rcof "orsimplex, c(c) a(A) b(b) min max" == 198
rcof "orsimplex, c(c) a(A) b(b) method(simplex)" == 198
rcof "orsimplex, c(c) a(A) b(b) constraints(<= <= <=)" == 198
rcof "orsimplex, c(c) a(A) b(b) constraints(<= ~)" == 198
rcof "orsimplex, c(c) a(A) b(b) engine(cplex)" == 198
rcof "orsimplex, c(c) a(A) b(b) tolerance(0)" == 198
matrix c3 = (1, 2, 3)
rcof "orsimplex, c(c3) a(A) b(b)" == 503
matrix b3 = (1 \ 2 \ 3)
rcof "orsimplex, c(c) a(A) b(b3)" == 503
matrix Am = (6, . \ 1, 2)
rcof "orsimplex, c(c) a(Am) b(b)" == 504
rcof "orsimplex, c(nosuchmatrix) a(A) b(b)" == 111

* ---------- 8. Python engine (Stata 16+ with NumPy and SciPy) ----------
if c(stata_version) >= 16 {
    capture quietly orstata, checkpython
    if r(python_ok) == 1 {
        matrix c = (5, 4)
        matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
        matrix b = (24 \ 6 \ 1 \ 2)
        orsimplex, c(c) a(A) b(b) engine(python)
        assert "`r(engine)'" == "python"
        assert reldif(r(Z), 21) < 1e-7
        matrix D = r(dual)
        matrix SO = r(sens_obj)
        assert reldif(D[1,1], 0.75) < 1e-7
        assert reldif(SO[1,4], 1) < 1e-7
        matrix c = (4, 1)
        matrix A = (3, 1 \ 4, 3 \ 1, 2)
        matrix b = (3 \ 6 \ 4)
        orsimplex, c(c) a(A) b(b) constraints(= >= <=) min engine(python)
        assert reldif(r(Z), 3.4) < 1e-7
        matrix c = (1, 1)
        matrix A = (1, 0 \ 1, 0)
        matrix b = (1 \ 2)
        orsimplex, c(c) a(A) b(b) constraints(<= >=) engine(python)
        assert "`r(status)'" == "infeasible"
    }
    else di as txt "(Python engine not available: engine(python) checks skipped)"
}

di as res "orsimplex certification completed successfully"
