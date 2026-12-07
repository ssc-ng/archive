* orgame examples
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all

* 1. Saddle point (pure strategies)
matrix S = (1, 3, 1 \ 0, -4, -3 \ 1, 5, -1)
orgame, matrix(S)

* 2. Algebraic 2 x 2 method and LP: value = 1, p = 0.6, q = 0.5
matrix G22 = (3, -1 \ -2, 4)
orgame, matrix(G22)

* 3. 2 x 4 game: dominance + graphical method (value = 2.4444)
matrix G = (2, 2, 3, -2 \ 4, 3, 2, 6)
matrix rownames G = A1 A2
matrix colnames G = B1 B2 B3 B4
orgame, matrix(G) graph
return list

* 4. Rock-paper-scissors with every simplex tableau (value = 0, all 1/3)
matrix R = (0, -1, 1 \ 1, 0, -1 \ -1, 1, 0)
orgame, matrix(R) rlabels(Rock Paper Scissors) clabels(Rock Paper Scissors) tableau

* 5. Battle of the sexes: two pure and one mixed equilibrium (2/3, 1/3) and (1/3, 2/3)
matrix A = (2, 0 \ 0, 1)
matrix B = (1, 0 \ 0, 2)
orgame, matrix(A) bmatrix(B) rlabels(Opera Football) clabels(Opera Football) ///
    rplayer(Husband) cplayer(Wife) steps
matrix list r(ne)

* 6. Matching pennies: unique mixed equilibrium (1/2, 1/2)
matrix A = (1, -1 \ -1, 1)
matrix B = (-1, 1 \ 1, -1)
orgame, matrix(A) bmatrix(B) clabels(Heads Tails) rlabels(Heads Tails)

* 7. Pricing game read from the data (Prisoner's Dilemma): NE (High, High)
clear
input str8 firm lowA highA lowB highB
"Low"  3 0 3 5
"High" 5 1 0 1
end
orgame lowA highA, bvars(lowB highB) rowid(firm) clabels(Low High) ///
    rplayer(Firm_A) cplayer(Firm_B)

* 8. Big data: a 300 x 200 game generated in the dataset, solved by
*    Lemke-Howson (support enumeration would be astronomically large),
*    with the equilibria written to a dataset.
*    Note: create all a-variables first and then all b-variables, so that
*    the ranges a1-a200 and b1-b200 contain only the intended columns.
clear
set seed 2026
set obs 300
forvalues j = 1/200 {
    quietly generate a`j' = runiformint(0, 99)
}
forvalues j = 1/200 {
    quietly generate b`j' = runiformint(0, 99)
}
orgame a1-a200, bvars(b1-b200) method(lh) lhstarts(3) saving(ne_300x200, replace)
display r(maxregret)
