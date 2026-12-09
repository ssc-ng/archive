* orsimplex examples: simplex tableaux, sensitivity report and dual problem
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
version 14.0
clear all

* 1. Maximization with every tableau shown as fractions
*    Expected: x1 = 3, x2 = 3/2, Z = 21; shadow prices 3/4 and 1/2;
*    c1 range [2, 6]; c2 range [10/3, 10]; b1 range [20, 36]; b2 range [4, 20/3]
matrix c = (5, 4)
matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
matrix rownames A = paint1 paint2 market demand
matrix b = (24 \ 6 \ 1 \ 2)
orsimplex, c(c) a(A) b(b) fraction varnames(exterior interior)
return list

* 2. Minimization with =, >= and <= constraints: Big-M and two-phase
*    Expected: x1 = 2/5, x2 = 9/5, Z = 17/5; shadow prices 7/5, 0, -1/5
matrix c = (4, 1)
matrix A = (3, 1 \ 4, 3 \ 1, 2)
matrix b = (3 \ 6 \ 4)
orsimplex, c(c) a(A) b(b) constraints(= >= <=) min fraction
orsimplex, c(c) a(A) b(b) constraints(= >= <=) min method(twophase) fraction

* 3. Special cases (these are meant to end without an optimal solution)
*    Infeasible: x1 <= 1 and x1 >= 2 cannot both hold; a2 stays positive
matrix c = (1, 1)
matrix A = (1, 0 \ 1, 0)
matrix b = (1 \ 2)
orsimplex, c(c) a(A) b(b) constraints(<= >=)
*    Unbounded: x2 can grow without limit
matrix A = (1, -1)
matrix b = (1)
orsimplex, c(c) a(A) b(b)
*    Beale's cycling example (solved through Bland's rule); expected Z = 1/20
matrix c = (0.75, -150, 0.02, -6)
matrix A = (0.25, -60, -0.04, 9 \ 0.5, -90, -0.02, 3 \ 0, 0, 1, 0)
matrix b = (0 \ 0 \ 1)
orsimplex, c(c) a(A) b(b) nosteps

* 4. Problem kept in a dataset (e.g. imported from Excel),
*    tableaux exported to LaTeX and the sensitivity report saved
clear
input str10 row x1 x2 rhs str4 type
"profit"  5 4  .  "max"
"paint1"  6 4 24  "<="
"paint2"  1 2  6  "<="
"market" -1 1  1  "<="
"demand"  0 1  2  "<="
end
orsimplex x1 x2, rhs(rhs) ctype(type) cnames(row) latex(orsimplex_tableaux.tex, replace) ///
    saving(orsimplex_sensitivity, replace)
use orsimplex_sensitivity, clear
list, noobs abbreviate(12)

* 5. A larger problem: 60 products, 40 resources (nosteps hides the tableaux;
*    remove it to see every iteration)
clear
set seed 14
set obs 41
gen str8 type = cond(_n == 1, "max", "<=")
forvalues j = 1/60 {
    gen x`j' = cond(_n == 1, round(runiform(5, 40)), round(runiform(0, 9)))
}
gen rhs = cond(_n == 1, ., round(runiform(200, 600)))
orsimplex x1-x60, rhs(rhs) ctype(type) nosteps nodual saving(orsimplex_large, replace)
* With Stata 16+ and Python (NumPy, SciPy):
* orsimplex x1-x60, rhs(rhs) ctype(type) engine(python)
