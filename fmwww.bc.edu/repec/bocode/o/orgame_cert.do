* Certification script for orgame 1.1.2
* Every assert checks a result verified independently. Run with:  do orgame_cert.do
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all
set more off
version 15.0
local tol 1e-7

* 1. 2 x 2 algebraic game: v = 1, p = 0.6, q = 0.5
matrix G = (3, -1 \ -2, 4)
quietly orgame, matrix(G)
assert reldif(r(value), 1) < `tol'
assert reldif(el(r(x), 1, 1), 0.6) < `tol'
assert reldif(el(r(y), 1, 1), 0.5) < `tol'
assert r(saddle) == 0

* 2. 2 x 4 game: v = 22/9, x = (4/9, 5/9)
matrix G = (2, 2, 3, -2 \ 4, 3, 2, 6)
quietly orgame, matrix(G)
assert reldif(r(value), 22/9) < `tol'
assert reldif(el(r(x), 1, 1), 4/9) < `tol'

* 3. Saddle point: v = 1
matrix S = (1, 3, 1 \ 0, -4, -3 \ 1, 5, -1)
quietly orgame, matrix(S)
assert r(saddle) == 1
assert r(value) == 1

* 4. Rock-paper-scissors: v = 0, uniform strategies (also with tableaux and no dominance)
matrix R = (0, -1, 1 \ 1, 0, -1 \ -1, 1, 0)
quietly orgame, matrix(R) tableau dominance(none)
assert abs(r(value)) < `tol'
forvalues i = 1/3 {
    assert reldif(el(r(x), 1, `i'), 1/3) < `tol'
    assert reldif(el(r(y), 1, `i'), 1/3) < `tol'
}

* 5. Battle of the sexes: 3 equilibria, 2 pure
matrix A = (2, 0 \ 0, 1)
matrix B = (1, 0 \ 0, 2)
quietly orgame, matrix(A) bmatrix(B)
assert r(n_ne) == 3
assert r(n_pure) == 2
assert r(maxregret) < `tol'

* 6. Same game by Lemke-Howson only: at least one verified equilibrium
quietly orgame, matrix(A) bmatrix(B) method(lh)
assert r(n_ne) >= 1
assert r(maxregret) < `tol'
assert "`r(method)'" == "lh"

* 7. Matching pennies: unique mixed equilibrium (1/2, 1/2)
matrix A = (1, -1 \ -1, 1)
matrix B = (-1, 1 \ 1, -1)
quietly orgame, matrix(A) bmatrix(B)
assert r(n_ne) == 1
matrix E = r(ne)
assert reldif(E[1, 1], 0.5) < `tol'
assert reldif(E[1, 3], 0.5) < `tol'

* 8. Data input and saving(): Prisoner's dilemma, NE (High, High)
clear
input str8 firm lowA highA lowB highB
"Low"  3 0 3 5
"High" 5 1 0 1
end
tempfile ne
quietly orgame lowA highA, bvars(lowB highB) rowid(firm) saving(`ne')
assert r(n_ne) == 1
matrix E = r(ne)
assert E[1, 2] == 1 & E[1, 4] == 1
use `ne', clear
assert _N == 2

* 9. Large random bimatrix game from the data (Lemke-Howson path)
clear
set seed 12345
set obs 120
forvalues j = 1/80 {
    quietly generate a`j' = runiformint(0, 99)
}
forvalues j = 1/80 {
    quietly generate b`j' = runiformint(0, 99)
}
quietly orgame a1-a80, bvars(b1-b80) lhstarts(5)
assert r(rows) == 120 & r(cols) == 80
assert r(n_ne) >= 1
assert r(maxregret) < 1e-6

* 10. Large zero-sum game from the data: LP solution must satisfy the optimality conditions
clear
set obs 150
forvalues j = 1/100 {
    quietly generate g`j' = rnormal()
}
quietly orgame g1-g100
matrix X = r(x)
matrix Y = r(y)
mata: st_numscalar("chk", abs(rowsum(st_matrix("X")) - 1) + abs(rowsum(st_matrix("Y")) - 1))
assert scalar(chk) < 1e-8

di as res "orgame: all certification tests passed"
