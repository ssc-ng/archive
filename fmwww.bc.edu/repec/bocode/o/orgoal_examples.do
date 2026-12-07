* orgoal examples
* Dr. Yusuf Toyin Yusuf, Kwara State University

clear all

* 1. Portfolio goal programme (Anderson, Sweeney & Williams)
*    Hard: 25U + 50H <= 80000 (funds)
*    P1:   0.5U + 0.25H <= 700 (risk, penalise over-achievement)
*    P2:   3U + 5H >= 9000 (return, penalise under-achievement)
*    Solution: U = 800, H = 1200; return short by 600
matrix G = (25, 50 \ 0.5, 0.25 \ 3, 5)
orgoal, a(G) b(80000 700 9000) type(<= over under) priority(. 1 2) ///
    xnames(U H) glabels(Funds Risk Return) graph
return list

* 2. Same model with every simplex tableau of each stage
orgoal, a(G) b(80000 700 9000) type(<= over under) priority(. 1 2) ///
    xnames(U H) glabels(Funds Risk Return) tableau

* 3. Weighted (Archimedean) model with normalised deviations
orgoal, a(G) b(80000 700 9000) type(<= over under) weight(. 2 1) ///
    method(weighted) normalize xnames(U H) glabels(Funds Risk Return)

* 4. Production goals read from the dataset
clear
input str10 row x1 x2 target str6 type prio
"Capacity"  1  1   40 "<="    .
"Profit"   40 30 1600 "under" 1
"Labour"    2  1   60 "over"  2
"Product1"  1  0   15 "both"  3
end
orgoal x1 x2, rhsvar(target) typevar(type) priovar(prio) rowid(row) graph

* 5. Integer goal programme (whole units only): achievement (10, 20, 25)
matrix P = (1, 1 \ 40, 30 \ 2, 1 \ 1, 0)
orgoal, a(P) b(40.5 1610 60 15) type(<= under over both) priority(. 1 2 3) ///
    integer(1 2) xnames(x1 x2) glabels(Capacity Profit Labour Product1) saving(goals, replace)
