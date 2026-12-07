{smcl}
{* *! version 1.1.2  02dec2026}{...}
{vieweralsosee "orgame" "help orgame"}{...}
{vieweralsosee "orgoal" "help orgoal"}{...}
{viewerjumpto "Syntax" "orip##syntax"}{...}
{viewerjumpto "Description" "orip##description"}{...}
{viewerjumpto "Options" "orip##options"}{...}
{viewerjumpto "Robustness" "orip##robust"}{...}
{viewerjumpto "Examples" "orip##examples"}{...}
{viewerjumpto "Stored results" "orip##results"}{...}
{viewerjumpto "Author" "orip##author"}{...}
{title:Title}

{phang}
{bf:orip} {hline 2} Integer and mixed-integer linear programming by branch and bound, shown step by step


{marker syntax}{...}
{title:Syntax}

{pstd}Coefficients in Stata matrices or numlists

{p 8 16 2}
{cmd:orip} {cmd:,} {opt c(objective)} {opt a(matname)} {opt b(rhs)} [{opt sen:se(list)} {it:options}]

{pstd}Constraints held in the data (each observation = one constraint)

{p 8 16 2}
{cmd:orip} {varlist} {ifin} {cmd:,} {opt c(objective)} {opt rhs:var(varname)} [{opt sensev:ar(strvar)} {it:options}]

{pstd}
{it:objective}, {it:rhs} and {opt upper()} may be a numlist (e.g. {cmd:c(5 8)}) or the name of a row or column vector.

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt c(objective)}}objective coefficients (required){p_end}
{synopt:{opt a(matname)}}constraint coefficient matrix (m x n){p_end}
{synopt:{opt b(rhs)}}right-hand sides (m){p_end}
{synopt:{opt sen:se(list)}}m entries from {cmd:<=}, {cmd:>=}, {cmd:=} (also {cmd:le ge eq}); default all {cmd:<=}{p_end}
{synopt:{opt rhs:var(varname)}}right-hand-side variable (data input){p_end}
{synopt:{opt sensev:ar(strvar)}}string variable holding each constraint's sense (data input){p_end}
{synopt:{opt max:imize}}maximise (the default){p_end}
{synopt:{opt min:imize}}minimise{p_end}
{synopt:{opt int:eger(numlist)}}indices of integer variables; default: all variables are integer{p_end}
{synopt:{opt bin:ary(numlist)}}indices of 0-1 variables{p_end}
{synopt:{opt up:per(list)}}upper bounds; use {cmd:.} for none{p_end}
{synopt:{opt xn:ames(list)}}names of the decision variables{p_end}

{syntab:Search}
{synopt:{opt strat:egy(name)}}{cmd:depth} (default), {cmd:breadth} or {cmd:best} (best bound){p_end}
{synopt:{opt br:anch(rule)}}{cmd:first} (default), {cmd:last}, {cmd:mostfrac} or {cmd:leastfrac} fractional variable{p_end}
{synopt:{opt dir:ection(dir)}}explore the {cmd:down} (<=, default) or {cmd:up} (>=) branch first{p_end}
{synopt:{opt maxn:odes(#)}}maximum number of LP relaxations; default 100,000{p_end}
{synopt:{opt time:limit(#)}}stop after # seconds (0 = no limit){p_end}
{synopt:{opt maxit:er(#)}}simplex iteration limit per LP; default 50(rows+columns)+100{p_end}
{synopt:{opt noheur:istic}}do not try the rounding heuristic at the root{p_end}
{synopt:{opt intt:ol(#)}}integrality tolerance; default 1e-6{p_end}
{synopt:{opt tol:erance(#)}}simplex tolerance; default 1e-9{p_end}

{syntab:Output}
{synopt:{opt nolog}}suppress the node-by-node log{p_end}
{synopt:{opt log:max(#)}}print at most # nodes in full; default 100{p_end}
{synopt:{opt maxd:isplay(#)}}largest table or list printed in full; default 30{p_end}
{synopt:{opt sav:ing(filename[, replace])}}save the full node log as a dataset{p_end}
{synopt:{opt tab:leau}}print every simplex tableau (Phase I and II) at every node{p_end}
{synopt:{opt tree}}draw the branch-and-bound tree{p_end}
{synopt:{opt treeop:ts(options)}}{helpb twoway} options for the tree{p_end}
{synopt:{opt gr:aph}}graphical solution for problems with two variables{p_end}
{synopt:{opt f:ormat(%fmt)}}display format; default {cmd:%9.4f}{p_end}
{synopt:{it:twoway_options}}options passed to {helpb twoway} with {opt graph}{p_end}
{synoptline}
{pstd}All decision variables are non-negative.


{marker description}{...}
{title:Description}

{pstd}
{cmd:orip} solves pure integer, mixed-integer and 0-1 linear programmes with the
Land-Doig branch-and-bound algorithm and prints the work node by node:

{phang2}1. Node 1 solves the LP relaxation; its value is a bound on the integer optimum.{p_end}
{phang2}2. At each node the bounds in force are listed, the LP relaxation is solved by the two-phase simplex method, and its solution and objective value are shown.{p_end}
{phang2}3. The node is then fathomed {it:by infeasibility} (LP infeasible), {it:by bound} (LP value no better than the incumbent), or {it:by integrality} (a new incumbent), or else a fractional variable x_j = f is chosen and two children are created with x_j <= floor(f) and x_j >= floor(f) + 1.{p_end}
{phang2}4. Waiting nodes whose parent bound cannot beat the incumbent are pruned without solving.{p_end}
{phang2}5. A summary table of all nodes, the optimal integer solution, the LP bound, the integrality gap, a feasibility check of the solution and the shadow prices of the root LP relaxation are reported.{p_end}

{pstd}
Two devices reduce the size of the tree. When the objective can take only integer values at
integer points (integer coefficients on integer variables and zero coefficients on continuous
ones), every LP bound is rounded down (up for minimisation) before it is compared with the
incumbent. At the root a rounding heuristic tries the nearest, rounded-down and rounded-up points
and, if one is feasible, starts the search with it as the incumbent.

{pstd}
With {opt tableau}, every simplex iteration of every node is displayed (entering and leaving
variables, pivot element and the new tableau). With {opt tree}, the search tree is drawn, with each
node coloured by how it was fathomed and each edge labelled with its branching constraint.
With {opt graph} and two variables, the feasible integer lattice, constraint lines, LP optimum,
integer optimum and objective line are plotted.

{pstd}
Constraints may be read from the dataset (one observation per constraint), so models generated
from organisational or national data can be solved without retyping coefficients.


{marker options}{...}
{title:Options}

{phang}
{opt integer()} and {opt binary()}: if neither is given, every variable must be integer.
If either is given, only the listed variables are integer (mixed-integer programme).
{opt binary()} adds the bound x_j <= 1.

{phang}
{opt strategy(depth)} follows one branch to the bottom first (as in most textbooks);
{opt strategy(breadth)} solves nodes in the order created; {opt strategy(best)} always solves
the waiting node whose parent has the best LP bound.

{phang}
{opt branch(first)} branches on the lowest-indexed fractional variable; {opt branch(mostfrac)}
on the one whose fractional part is closest to 0.5.


{marker robust}{...}
{title:Version control, big data and robustness}

{pstd}
{bf:Version control.} The command and its Mata code run under {cmd:version 15.0} and use only
documented Stata and Mata features, so results are reproduced exactly in Stata 15 and in every
later release. {cmd:r(version)} and {cmd:r(cmdline)} record the version of the command and the
call that produced the results.

{pstd}
{bf:Big data.} When the model is held in the dataset, it is read directly into Mata with
{cmd:st_data()}, so neither {cmd:matsize} nor Stata's matrix-size limit applies. Results too large to
post as {cmd:r()} matrices are reported with a note and can be written to a Stata dataset with
{opt saving()}. Long listings are capped by {opt maxdisplay()} and computations are vectorised.

{pstd}
{bf:Robustness.} The simplex method switches to Bland's anti-cycling rule after half of its iteration
budget ({opt maxiter()}); rows are scaled to unit maximum and empty rows are checked
before solving (unless tableaux are requested, in which case the textbook form is kept); tiny
round-off values are cleaned after every pivot; labels are converted into valid, unique names; and
every reported solution is checked against the original constraints ({cmd:r(maxviol)}). Each node stores only its branching constraint and parent, so the tree costs very little memory, and {opt timelimit()} and {opt maxnodes()} return the best solution found, together with the best remaining bound, when a search is stopped early.

{marker examples}{...}
{title:Examples}

{pstd}Hillier and Lieberman: max 5x1 + 8x2 s.t. x1 + x2 <= 6, 5x1 + 9x2 <= 45{p_end}
{phang2}{cmd:. matrix A = (1, 1 \ 5, 9)}{p_end}
{phang2}{cmd:. orip, c(5 8) a(A) b(6 45) tree graph}{p_end}
{pstd}(LP relaxation x = (2.25, 3.75), z = 41.25; integer optimum x = (0, 5), z = 40){p_end}

{pstd}Taha: max 5x1 + 4x2 s.t. x1 + x2 <= 5, 10x1 + 6x2 <= 45, with tableaux{p_end}
{phang2}{cmd:. matrix A = (1, 1 \ 10, 6)}{p_end}
{phang2}{cmd:. orip, c(5 4) a(A) b(5 45) tableau}{p_end}
{pstd}(integer optimum x = (3, 2), z = 23){p_end}

{pstd}Minimisation with >= constraints, best-bound search{p_end}
{phang2}{cmd:. matrix A = (1, 1 \ 1, 3)}{p_end}
{phang2}{cmd:. orip, c(3 2) a(A) b(3.5 5) sense(>= >=) minimize strategy(best)}{p_end}

{pstd}0-1 knapsack{p_end}
{phang2}{cmd:. matrix W = (3, 4, 2, 3)}{p_end}
{phang2}{cmd:. orip, c(10 13 7 8) a(W) b(7) binary(1/4) xnames(A B C D) tree}{p_end}

{pstd}Mixed-integer problem read from the dataset{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. input x1 x2 x3 rhs str2 sense}{p_end}
{phang2}{cmd:  1 1 1 10 "<="}{p_end}
{phang2}{cmd:  2 1 3 22 "<="}{p_end}
{phang2}{cmd:  1 0 1  2 ">="}{p_end}
{phang2}{cmd:  end}{p_end}
{phang2}{cmd:. orip x1 x2 x3, c(4 3 5) rhsvar(rhs) sensevar(sense) integer(1 2)}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(z)}}optimal objective value{p_end}
{synopt:{cmd:r(z_lp)}}LP relaxation (root) value{p_end}
{synopt:{cmd:r(gap)}}integrality gap |z_LP - z*|{p_end}
{synopt:{cmd:r(maxviol)}}maximum relative constraint violation of the solution{p_end}
{synopt:{cmd:r(time)}}seconds used{p_end}
{synopt:{cmd:r(nodes)}}number of nodes created{p_end}
{synopt:{cmd:r(lps)}}number of LP relaxations solved{p_end}
{synopt:{cmd:r(status)}}0 optimal, 1 infeasible, 2 unbounded, 3 stopped (node, time or iteration limit){p_end}
{synopt:{cmd:r(x)}}optimal integer solution{p_end}
{synopt:{cmd:r(x_lp)}}LP relaxation solution{p_end}
{synopt:{cmd:r(dual_lp)}}shadow prices of the constraints in the root LP relaxation{p_end}
{synopt:{cmd:r(tree)}}node log: node, parent, depth, branching variable, direction (1 <=, 2 >=), bound, status, z, plotting coordinates, x{p_end}
{synopt:{cmd:r(version)}, {cmd:r(cmdline)}}version of {cmd:orip} and the command as typed{p_end}
{synopt:{cmd:r(status_text)}, {cmd:r(source)}, {cmd:r(sense)}, {cmd:r(strategy)}, {cmd:r(branch)}, {cmd:r(direction)}, {cmd:r(xnames)}}settings used{p_end}

{pstd}Node status codes in {cmd:r(tree)}: 1 integer (incumbent), 2 infeasible, 3 fathomed by bound,
4 branched, 5 pruned before solving, 6 unbounded or stopped, missing = not explored.


{marker author}{...}
{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}


{title:Also see}

{psee}
{helpb orgame}, {helpb orgoal}
{p_end}
