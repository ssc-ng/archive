* orgamen examples
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all
set more off

* ======================================================================
* 1. n-player strategic games
* ======================================================================

* 1a. Three-firm technology adoption (coordination with a free-rider)
clear
input ///
  str4 f1    str4 f2    str4 f3         u1         u2         u3
    "Old"      "Old"      "Old"          2          2          2
    "Old"      "Old"      "New"          2          2          1
    "Old"      "New"      "Old"          2          1          2
    "Old"      "New"      "New"          3          3          3
    "New"      "Old"      "Old"          1          2          2
    "New"      "Old"      "New"          3          3          3
    "New"      "New"      "Old"          3          3          3
    "New"      "New"      "New"          4          4          4
end
orgamen normal f1 f2 f3, payoffs(u1 u2 u3) names(FirmA FirmB FirmC) mixed(all)

* 1b. Public-goods game with repeated interaction: can full contribution be sustained?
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
orgamen normal c1 c2 c3, payoffs(u1 u2 u3) repeated target(1 1 1)

* 1c. A larger game generated in the data: 4 players x 5 strategies (625 profiles)
clear
set seed 2026
set obs 625
gen s1 = floor((_n - 1)/125) + 1
gen s2 = mod(floor((_n - 1)/25), 5) + 1
gen s3 = mod(floor((_n - 1)/5), 5) + 1
gen s4 = mod(_n - 1, 5) + 1
forvalues i = 1/4 {
    gen u`i' = runiform()
}
orgamen normal s1 s2 s3 s4, payoffs(u1 u2 u3 u4) maxne(5) mtime(20) saving(ne4p, replace)

* ======================================================================
* 2. Sequential games
* ======================================================================

* 2a. Entry deterrence, with the game tree drawn
clear
input ///
     node     parent      mover        str15 act         u1         u2
        1          .          1               ""          .          .
        2          1          .            "Out"          0          2
        3          1          2             "In"          .          .
        4          3          .          "Fight"         -1         -1
        5          3          .    "Accommodate"          1          1
end
orgamen tree, node(node) parent(parent) mover(mover) action(act) payoffs(u1 u2) ///
    names(Entrant Incumbent) graph

* 2b. Three-stage centipede game with three players
clear
input ///
     node     parent      mover   str6 act         u1         u2         u3
        1          .          1         ""          .          .          .
        2          1          .     "Stop"          2          1          1
        3          1          2       "Go"          .          .          .
        4          3          .     "Stop"          1          3          1
        5          3          3       "Go"          .          .          .
        6          5          .     "Stop"          1          1          4
        7          5          .       "Go"          3          3          3
end
orgamen tree, node(node) parent(parent) mover(mover) action(act) payoffs(u1 u2 u3) graph

* 2c. Simultaneous moves written as a tree with an information set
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
orgamen tree, node(node) parent(parent) mover(mover) action(act) infoset(info) payoffs(u1 u2)

* ======================================================================
* 3. Cooperative games
* ======================================================================

* 3a. Three municipalities sharing a water-treatment plant (cost game)
clear
input ///
        A          B          C       cost
        1          0          0        120
        0          1          0        140
        0          0          1        120
        1          1          0        170
        1          0          1        160
        0          1          1        190
        1          1          1        255
end
orgamen coop A B C, value(cost) cost saving(costshares, replace)

* 3b. Four-country trade bloc (gains from cooperation)
clear
set obs 15
forvalues i = 1/4 {
    gen c`i' = mod(floor(_n / 2^(`i' - 1)), 2)
}
gen size = c1 + c2 + c3 + c4
gen v = size^2 + 3*c1*c2
orgamen coop c1 c2 c3 c4, value(v) names(Nigeria Ghana Senegal Kenya)

* ======================================================================
* 4. Weighted voting
* ======================================================================

* 4a. UN Security Council
clear
set obs 15
gen str12 member = cond(_n <= 5, "Permanent" + string(_n), "Elected" + string(_n - 5))
gen w = cond(_n <= 5, 7, 1)
orgamen voting w, quota(39) id(member)

* 4b. A 150-member assembly with unequal votes and a 2/3 majority
clear
set seed 7
set obs 150
gen votes = ceil(runiform()^3 * 400)
orgamen voting votes, quota(0.6667) relative maxdisplay(10) saving(power150, replace)

* ======================================================================
* 5. Oligopoly
* ======================================================================

* 5a. One market, four firms with different costs, all models
clear
input ///
str8 firm       cost       lead
"Dangote"         20          1
    "BUA"         25          0
"Lafarge"         30          0
  "Other"         45          0
end
orgamen oligopoly cost, a(200) b(0.5) leader(lead) id(firm)

* 5b. 2,000 local markets at once, with results written back to the data
clear
set seed 11
set obs 2000
gen market = _n
expand 3
bysort market: gen firm = _n
gen cost = 10 + 10*runiform()
gen a = 80 + 40*runiform()
bysort market (firm): replace a = a[1]
orgamen oligopoly cost, a(a) b(1) by(market) model(cournot cartel) generate(m_)
summarize m_q_cournot m_pi_cournot

* ======================================================================
* 6. Bargaining
* ======================================================================
clear
input ///
str10 deal      union       firm       govt
       "A"         60         40         10
       "B"         30         70         20
       "C"         50         50         30
       "D"         20         20         70
end
orgamen bargain union firm govt, id(deal) disagree(10 10 5)
orgamen bargain union firm govt, id(deal) disagree(10 10 5) power(2 1 1)

* ======================================================================
* 7. Evolutionary games
* ======================================================================
matrix HD = (-1, 2 \ 0, 1)
orgamen evolve, matrix(HD) labels(Hawk Dove) graph
matrix RPS = (0, -1, 2 \ 2, 0, -1 \ -1, 2, 0)
orgamen evolve, matrix(RPS) labels(Rock Paper Scissors) start(0.6 0.3 0.1) steps(10000) graph
