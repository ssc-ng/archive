* orip examples
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all

* 1. Hillier & Lieberman: LP (2.25, 3.75) z = 41.25; IP (0, 5) z = 40
matrix A = (1, 1 \ 5, 9)
orip, c(5 8) a(A) b(6 45) tree graph
return list
matrix list r(tree)

* 2. Taha: IP (3, 2) z = 23, with Phase I/II simplex tableaux at every node
matrix A = (1, 1 \ 10, 6)
orip, c(5 4) a(A) b(5 45) tableau

* 3. Same problem under the other search strategies and branching rules
orip, c(5 4) a(A) b(5 45) strategy(breadth) branch(mostfrac) nolog
orip, c(5 4) a(A) b(5 45) strategy(best) direction(up) tree

* 4. Minimisation with >= constraints: optimum (0, 4), z = 8
matrix A = (1, 1 \ 1, 3)
orip, c(3 2) a(A) b(3.5 5) sense(>= >=) minimize graph

* 5. 0-1 knapsack: take A and B, z = 23
matrix W = (3, 4, 2, 3)
orip, c(10 13 7 8) a(W) b(7) binary(1/4) xnames(A B C D) tree

* 6. Mixed-integer model read from the dataset (x3 continuous): z = 42
clear
input x1 x2 x3 rhs str2 sense
1 1 1 10 "<="
2 1 3 22 "<="
1 0 1  2 ">="
end
orip x1 x2 x3, c(4 3 5) rhsvar(rhs) sensevar(sense) integer(1 2)

* 7. Larger problem from the data with a time limit, quiet log and saved node log
clear
set seed 2026
set obs 40
forvalues j = 1/30 {
    quietly generate v`j' = runiformint(1, 20)
}
generate rhs = 100
mata: st_matrix("CC", runiformint(1, 30, 1, 30))
orip v1-v30, c(CC) rhsvar(rhs) binary(1/30) nolog timelimit(60) saving(bbtree, replace)
return list
