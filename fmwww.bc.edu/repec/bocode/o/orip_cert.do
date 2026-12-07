* Certification script for orip 1.1.2
* Every assert checks a result verified independently. Run with:  do orip_cert.do
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all
set more off
version 15.0
local tol 1e-7

* 1. Hillier & Lieberman: z* = 40 at (0, 5); LP bound 41.25
matrix A = (1, 1 \ 5, 9)
quietly orip, c(5 8) a(A) b(6 45)
assert r(status) == 0
assert reldif(r(z), 40) < `tol'
assert reldif(r(z_lp), 41.25) < `tol'
assert el(r(x), 1, 1) == 0 & el(r(x), 1, 2) == 5
assert r(maxviol) < 1e-9

* 2. Taha: z* = 23 at (3, 2) under every strategy and branching rule
matrix A = (1, 1 \ 10, 6)
foreach s in depth breadth best {
    foreach b in first last mostfrac leastfrac {
        foreach d in down up {
            quietly orip, c(5 4) a(A) b(5 45) strategy(`s') branch(`b') direction(`d')
            assert reldif(r(z), 23) < `tol'
            quietly orip, c(5 4) a(A) b(5 45) strategy(`s') branch(`b') direction(`d') noheuristic
            assert reldif(r(z), 23) < `tol'
        }
    }
}

* 3. Tableau display must not change the answer
quietly orip, c(5 4) a(A) b(5 45) tableau
assert reldif(r(z), 23) < `tol'

* 4. Minimisation with >= constraints: z* = 8
matrix A = (1, 1 \ 1, 3)
quietly orip, c(3 2) a(A) b(3.5 5) sense(>= >=) minimize
assert reldif(r(z), 8) < `tol'

* 5. 0-1 knapsack: z* = 23
matrix W = (3, 4, 2, 3)
quietly orip, c(10 13 7 8) a(W) b(7) binary(1/4)
assert reldif(r(z), 23) < `tol'

* 6. Infeasible integer programme
matrix A = (1, 1 \ 1, 1)
quietly orip, c(1 1) a(A) b(5 4) sense(>= <=)
assert r(status) == 1

* 7. Integer-infeasible although the LP is feasible: 2x1 = 3
matrix A = (2)
quietly orip, c(1) a(A) b(3) sense(=)
assert r(status) == 1

* 8. Root shadow prices (Wyndor): (0, 1.5, 1)
matrix A = (1, 0 \ 0, 2 \ 3, 2)
quietly orip, c(3 5) a(A) b(4 12 18)
matrix D = r(dual_lp)
assert abs(D[1, 1]) < `tol' & reldif(D[1, 2], 1.5) < `tol' & reldif(D[1, 3], 1) < `tol'

* 9. Mixed-integer model from the data: z* = 42, with saving()
clear
input x1 x2 x3 rhs str2 sense
1 1 1 10 "<="
2 1 3 22 "<="
1 0 1  2 ">="
end
tempfile tree
quietly orip x1 x2 x3, c(4 3 5) rhsvar(rhs) sensevar(sense) integer(1 2) saving(`tree')
assert reldif(r(z), 42) < `tol'
use `tree', clear
assert _N >= 1

* 10. Badly scaled national-accounts magnitudes: same answer after scaling by 1e6
matrix A = (1e6, 1e6 \ 5e6, 9e6)
quietly orip, c(5 8) a(A) b(6e6 45e6)
assert reldif(r(z), 40) < `tol'

* 11. Larger random knapsack-type problem solves and is feasible
clear
set seed 2026
set obs 40
forvalues j = 1/30 {
    quietly generate v`j' = runiformint(1, 20)
}
quietly generate rhs = 100
mata: st_matrix("CC", runiformint(1, 30, 1, 30))
quietly orip v1-v30, c(CC) rhsvar(rhs) binary(1/30) nolog timelimit(120)
assert inlist(r(status), 0, 3)
assert r(maxviol) < 1e-9

di as res "orip: all certification tests passed"
