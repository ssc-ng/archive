* Certification script for orgoal 1.1.2
* Every assert checks a result verified independently. Run with:  do orgoal_cert.do
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all
set more off
version 15.0
local tol 1e-6

* 1. Portfolio (preemptive): U = 800, H = 1200, return short by 600
matrix G = (25, 50 \ 0.5, 0.25 \ 3, 5)
quietly orgoal, a(G) b(80000 700 9000) type(<= over under) priority(. 1 2) xnames(U H) glabels(Funds Risk Return)
assert r(status) == 0
assert reldif(el(r(x), 1, 1), 800) < `tol'
assert reldif(el(r(x), 1, 2), 1200) < `tol'
matrix T = r(goals)
assert reldif(T[2, 5], 600) < `tol'
matrix H = r(achieve)
assert abs(H[1, 1]) < `tol' & reldif(H[1, 2], 600) < `tol'
assert r(maxviol) < 1e-9

* 2. Same model with tableaux: same answer
quietly orgoal, a(G) b(80000 700 9000) type(<= over under) priority(. 1 2) tableau
assert reldif(el(r(x), 1, 1), 800) < `tol'

* 3. Weighted model: minimum weighted deviation 600
quietly orgoal, a(G) b(80000 700 9000) type(<= over under) weight(. 2 1) method(weighted)
matrix H = r(achieve)
assert reldif(H[1, 1], 600) < `tol'

* 4. Three priority levels from the data: x = (40, 0), achievement (0, 20, 25)
clear
input str10 row x1 x2 target str6 type prio
"Capacity"  1  1   40 "<="    .
"Profit"   40 30 1600 "under" 1
"Labour"    2  1   60 "over"  2
"Product1"  1  0   15 "both"  3
end
tempfile gt
quietly orgoal x1 x2, rhsvar(target) typevar(type) priovar(prio) rowid(row) saving(`gt')
assert reldif(el(r(x), 1, 1), 40) < `tol'
matrix H = r(achieve)
assert abs(H[1, 1]) < `tol' & reldif(H[1, 2], 20) < `tol' & reldif(H[1, 3], 25) < `tol'
use `gt', clear
assert _N == 3

* 5. Integer goal programme: achievement (10, 20, 25) at (40, 0)
matrix P = (1, 1 \ 40, 30 \ 2, 1 \ 1, 0)
quietly orgoal, a(P) b(40.5 1610 60 15) type(<= under over both) priority(. 1 2 3) integer(1 2)
matrix H = r(achieve)
assert reldif(H[1, 1], 10) < `tol' & reldif(H[1, 2], 20) < `tol' & reldif(H[1, 3], 25) < `tol'
assert el(r(x), 1, 1) == 40 & el(r(x), 1, 2) == 0

* 6. Infeasible hard constraints
matrix Q = (1, 1 \ 1, 1 \ 1, 0)
quietly orgoal, a(Q) b(10 5 3) type(>= <= under)
assert r(status) == 1

di as res "orgoal: all certification tests passed"
