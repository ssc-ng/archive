* Certification script for orgamen 1.0.0
* Every assert checks a result verified independently. Run with:  do orgamen_cert.do
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all
set more off
version 15.0
local tol 1e-6

* ---------------------------------------------------------------- normal
* 1. Jordan's three-player game: unique equilibrium, everyone mixes 1/2
clear
input ///
       s1         s2         s3         u1         u2         u3
        1          1          1          1          1          0
        1          1          2          1          0          1
        1          2          1          0          0          0
        1          2          2          0          1          1
        2          1          1          0          1          1
        2          1          2          0          0          0
        2          2          1          1          0          1
        2          2          2          1          1          0
end
quietly orgamen normal s1 s2 s3, payoffs(u1 u2 u3) mixed(all)
assert r(n_pure) == 0
assert r(n_ne) == 1
matrix E = r(ne)
forvalues j = 1/6 {
    assert reldif(E[1, `j'], 0.5) < `tol'
}
assert r(maxregret) < 1e-8
assert r(potential) == 0

* 2. Three-player public-goods game: free riding is the unique equilibrium;
*    full contribution is sustainable for discount factors of at least 0.5
clear
input ///
       c1         c2         c3         u1         u2         u3
        0          0          0          0          0          0
        0          0          1        0.5        0.5       -0.5
        0          1          0        0.5       -0.5        0.5
        0          1          1          1          0          0
        1          0          0       -0.5        0.5        0.5
        1          0          1          0          1          0
        1          1          0          0          0          1
        1          1          1        0.5        0.5        0.5
end
quietly orgamen normal c1 c2 c3, payoffs(u1 u2 u3) repeated target(1 1 1)
assert r(n_pure) == 1
assert reldif(r(delta_nash), 0.5) < `tol'

* 3. Congestion game (three drivers, two roads): exact potential game, 6 pure equilibria
clear
input ///
       r1         r2         r3         u1         u2         u3
        1          1          1         -3         -3         -3
        1          1          2         -2         -2         -1
        1          2          1         -2         -1         -2
        1          2          2         -1         -2         -2
        2          1          1         -1         -2         -2
        2          1          2         -2         -1         -2
        2          2          1         -2         -2         -1
        2          2          2         -3         -3         -3
end
quietly orgamen normal r1 r2 r3, payoffs(u1 u2 u3) mixed(none)
assert r(potential) == 1
assert r(n_pure) == 6

* 4. Two-player battle of the sexes: same three equilibria as orgame
clear
input ///
 str10 man str10 woman         um         uw
   "Opera"     "Opera"          2          1
   "Opera"  "Football"          0          0
"Football"     "Opera"          0          0
"Football"  "Football"          1          2
end
quietly orgamen normal man woman, payoffs(um uw) mixed(all)
assert r(n_ne) == 3
assert r(n_pure) == 2

* ---------------------------------------------------------------- tree
* 5. Entry deterrence: subgame-perfect equilibrium (In, Accommodate), payoffs (1, 1)
clear
input ///
     node     parent      mover        str15 act         u1         u2
        1          .          1               ""          .          .
        2          1          .            "Out"          0          2
        3          1          2             "In"          .          .
        4          3          .          "Fight"         -1         -1
        5          3          .    "Accommodate"          1          1
end
quietly orgamen tree, node(node) parent(parent) mover(mover) action(act) payoffs(u1 u2)
matrix V = r(value)
assert V[1, 1] == 1 & V[1, 2] == 1
assert r(perfect) == 1

* 6. Chance move: nature chooses a good (p = 0.3) or bad market before entry
clear
input ///
     node     parent      mover   str8 act       prob         u1         u2
        1          .          0         ""          .          .          .
        2          1          1     "Good"        0.3          .          .
        3          1          1      "Bad"        0.7          .          .
        4          2          .    "Enter"          .          4          1
        5          2          .     "Stay"          .          0          3
        6          3          .    "Enter"          .         -2          1
        7          3          .     "Stay"          .          0          3
end
quietly orgamen tree, node(node) parent(parent) mover(mover) action(act) prob(prob) payoffs(u1 u2)
matrix V = r(value)
assert reldif(V[1, 1], 1.2) < `tol' & reldif(V[1, 2], 2.4) < `tol'

* 7. Matching pennies as a game tree with an information set: mixed equilibrium (1/2, 1/2)
clear
input ///
     node     parent      mover   str6 act       info         u1         u2
        1          .          1         ""          1          .          .
        2          1          2        "H"          2          .          .
        3          1          2        "T"          2          .          .
        4          2          .        "h"          .          1         -1
        5          2          .        "t"          .         -1          1
        6          3          .        "h"          .         -1          1
        7          3          .        "t"          .          1         -1
end
quietly orgamen tree, node(node) parent(parent) mover(mover) action(act) infoset(info) payoffs(u1 u2) mixed(all)
assert r(perfect) == 0
assert r(n_ne) == 1
matrix E = r(ne)
assert reldif(E[1, 1], 0.5) < `tol' & reldif(E[1, 3], 0.5) < `tol'

* ---------------------------------------------------------------- coop
* 8. Glove game: player 1 holds a left glove, players 2 and 3 right gloves
clear
input ///
       p1         p2         p3          v
        1          0          0          0
        0          1          0          0
        0          0          1          0
        1          1          0          1
        1          0          1          1
        0          1          1          0
        1          1          1          1
end
quietly orgamen coop p1 p2 p3, value(v)
matrix S = r(shapley)
assert reldif(S[1, 1], 2/3) < `tol' & reldif(S[1, 2], 1/6) < `tol'
matrix N = r(nucleolus)
assert reldif(N[1, 1], 1) < `tol' & abs(N[1, 2]) < `tol'
assert r(epsilon) <= 1e-9

* 9. Airport cost game (runway costs 1, 2, 3): Shapley cost shares (1/3, 5/6, 11/6)
clear
input ///
       p1         p2         p3          c
        1          0          0          1
        0          1          0          2
        0          0          1          3
        1          1          0          2
        1          0          1          3
        0          1          1          3
        1          1          1          3
end
quietly orgamen coop p1 p2 p3, value(c) cost
matrix S = r(shapley)
assert reldif(S[1, 1], 1/3) < `tol' & reldif(S[1, 2], 5/6) < `tol' & reldif(S[1, 3], 11/6) < `tol'
assert r(convex) == 1

* 10. Three-player majority game: empty core, nucleolus (1/3, 1/3, 1/3)
clear
input ///
       p1         p2         p3          v
        1          0          0          0
        0          1          0          0
        0          0          1          0
        1          1          0          1
        1          0          1          1
        0          1          1          1
        1          1          1          1
end
quietly orgamen coop p1 p2 p3, value(v)
assert reldif(r(epsilon), 1/3) < `tol'
matrix N = r(nucleolus)
assert reldif(N[1, 1], 1/3) < `tol'

* ---------------------------------------------------------------- voting
* 11. UN Security Council: 5 permanent members (weight 7), 10 elected (weight 1), quota 39
clear
set obs 15
gen w = cond(_n <= 5, 7, 1)
quietly orgamen voting w, quota(39)
matrix SS = r(shapley_shubik)
assert reldif(SS[1, 1], 0.1962704) < 1e-5
assert reldif(SS[1, 6], 0.0018648) < 1e-4
assert r(veto) == 5

* ---------------------------------------------------------------- oligopoly
* 12. Symmetric markets: a = 100, b = 1, marginal cost 10
clear
input ///
   market       firm          c
        1          1         10
        1          2         10
        1          3         10
        2          1         10
        2          2         10
end
quietly orgamen oligopoly c, a(100) b(1) by(market) model(cournot cartel)
matrix R = r(results)
assert reldif(R[1, 1], 67.5) < `tol' & reldif(R[1, 2], 32.5) < `tol'
assert reldif(R[2, 1], 60) < `tol' & reldif(R[2, 2], 40) < `tol'
assert reldif(R[1, 29], 16/28) < `tol'
assert reldif(R[2, 29], 9/17) < `tol'
assert reldif(R[1, 22], 45) < `tol' & reldif(R[1, 23], 55) < `tol'

* 13. Stackelberg and Bertrand duopoly
clear
input ///
     firm          c       lead
        1         10          1
        2         10          0
end
quietly orgamen oligopoly c, a(100) b(1) leader(lead) model(stackelberg)
matrix R = r(results)
assert reldif(R[1, 8], 67.5) < `tol' & reldif(R[1, 9], 32.5) < `tol'
replace c = 20 in 2
quietly orgamen oligopoly c, a(100) b(1) model(bertrand)
matrix R = r(results)
assert reldif(R[1, 16], 20) < `tol' & reldif(R[1, 15], 80) < `tol'

* ---------------------------------------------------------------- bargain
* 14. Outcomes (2,0), (0,1), (0,0): Nash (1, 0.5), egalitarian (2/3, 2/3), utilitarian (2, 0)
clear
input ///
       u1         u2
        2          0
        0          1
        0          0
end
quietly orgamen bargain u1 u2
matrix B = r(solutions)
assert reldif(B[1, 1], 1) < 1e-6 & reldif(B[1, 2], 0.5) < 1e-6
assert reldif(B[2, 1], 1) < 1e-6 & reldif(B[2, 2], 0.5) < 1e-6
assert reldif(B[3, 1], 2/3) < 1e-6 & reldif(B[3, 2], 2/3) < 1e-6
assert reldif(B[4, 1], 2) < 1e-6

* ---------------------------------------------------------------- evolve
* 15. Hawk-Dove (V = 2, C = 4): the mixed equilibrium (1/2, 1/2) is the ESS
matrix HD = (-1, 2 \ 0, 1)
quietly orgamen evolve, matrix(HD) labels(Hawk Dove)
assert r(n_ess) == 1
matrix X = r(x_end)
assert abs(X[1, 1] - 0.5) < 1e-3

di as res "orgamen: all certification tests passed"
