{smcl}
{* *! version 1.1.2  02dec2026}{...}
{vieweralsosee "orip" "help orip"}{...}
{vieweralsosee "orgame" "help orgame"}{...}
{viewerjumpto "Syntax" "orgoal##syntax"}{...}
{viewerjumpto "Description" "orgoal##description"}{...}
{viewerjumpto "Options" "orgoal##options"}{...}
{viewerjumpto "Robustness" "orgoal##robust"}{...}
{viewerjumpto "Examples" "orgoal##examples"}{...}
{viewerjumpto "Stored results" "orgoal##results"}{...}
{viewerjumpto "Author" "orgoal##author"}{...}
{title:Title}

{phang}
{bf:orgoal} {hline 2} Goal programming (preemptive and weighted) with stage-by-stage solution


{marker syntax}{...}
{title:Syntax}

{pstd}Coefficients in Stata matrices or numlists

{p 8 16 2}
{cmd:orgoal} {cmd:,} {opt a(matname)} {opt b(rhs)} {opt ty:pe(list)} [{opt pri:ority(list)} {opt w:eight(list)} {it:options}]

{pstd}Goals and constraints held in the data (one observation per row)

{p 8 16 2}
{cmd:orgoal} {varlist} {ifin} {cmd:,} {opt rhs:var(varname)} {opt typev:ar(strvar)} [{opt priov:ar(varname)} {opt weightv:ar(varname)} {opt row:id(varname)} {it:options}]

{pstd}Each row is either a {bf:hard constraint} or a {bf:goal}:

{p2colset 9 26 28 2}{...}
{p2col:{it:type}}meaning{p_end}
{p2line}
{p2col:{cmd:<=}, {cmd:>=}, {cmd:=}}hard (system) constraint that must hold{p_end}
{p2col:{cmd:under}}goal a'x >= target: under-achievement (dm) is penalised{p_end}
{p2col:{cmd:over}}goal a'x <= target: over-achievement (dp) is penalised{p_end}
{p2col:{cmd:both}}goal a'x = target: both deviations are penalised{p_end}
{p2line}
{p2colreset}{...}

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt a(matname)}}coefficient matrix (rows = goals and constraints){p_end}
{synopt:{opt b(rhs)}}targets / right-hand sides (numlist or vector){p_end}
{synopt:{opt ty:pe(list)}}row types as above{p_end}
{synopt:{opt pri:ority(list)}}priority level of each goal, 1 = highest; {cmd:.} for hard rows; default all 1{p_end}
{synopt:{opt w:eight(list)}}weight of each goal; default all 1{p_end}
{synopt:{opt met:hod(name)}}{cmd:preemptive} (lexicographic; default) or {cmd:weighted} (Archimedean){p_end}
{synopt:{opt norm:alize}}express deviations as percentages of their targets before weighting{p_end}
{synopt:{opt int:eger(numlist)}}indices of decision variables that must be integer{p_end}
{synopt:{opt bin:ary(numlist)}}indices of 0-1 decision variables{p_end}
{synopt:{opt maxn:odes(#)}}branch-and-bound node limit for integer models; default 100,000{p_end}
{synopt:{opt maxit:er(#)}}simplex iteration limit; default 50(rows+columns)+100{p_end}
{synopt:{opt maxd:isplay(#)}}largest table or list printed in full; default 30{p_end}
{synopt:{opt sav:ing(filename[, replace])}}save the goal-attainment table as a dataset{p_end}
{synopt:{opt gl:abels(list)}}labels for the rows{p_end}
{synopt:{opt xn:ames(list)}}names of the decision variables{p_end}
{synopt:{opt nolog}}suppress the stage-by-stage log{p_end}
{synopt:{opt tab:leau}}print every simplex tableau at every stage{p_end}
{synopt:{opt gr:aph}}graphical solution for two variables{p_end}
{synopt:{opt tol:erance(#)}}simplex tolerance; default 1e-9{p_end}
{synopt:{opt f:ormat(%fmt)}}display format; default {cmd:%9.4f}{p_end}
{synopt:{it:twoway_options}}options passed to {helpb twoway} with {opt graph}{p_end}
{synoptline}
{pstd}All decision variables are non-negative.


{marker description}{...}
{title:Description}

{pstd}
{cmd:orgoal} converts every goal row i into a'_i x + dm_i - dp_i = t_i with deviational
variables dm_i, dp_i >= 0, keeps the hard constraints as they are, and then

{phang2}{bf:preemptive method}: solves one linear programme per priority level, from P1 down.
Stage s minimises the weighted penalised deviations of the goals in level s, subject to the hard
constraints and to the achievement levels already reached at P1, ..., P(s-1). Each stage prints its
objective, the solution and whether the goals at that level are fully achieved;{p_end}

{phang2}{bf:weighted method}: solves a single linear programme that minimises the sum of
weighted penalised deviations of all goals.{p_end}

{pstd}
The final report gives the decision variables, a goal-attainment table (target, achieved level,
under- and over-achievement, penalised deviation, met or not), the achievement vector and the
slack of every hard constraint. With {opt tableau}, the two-phase simplex tableaux of every stage are
printed. With {opt graph} and two decision variables, goal lines, hard constraints and the
solution are plotted.

{pstd}
With {opt integer()} or {opt binary()}, each stage is solved as a mixed-integer programme by
depth-first branch and bound, so lexicographic optimality is preserved under the integer
restrictions.

{pstd}
With {opt normalize}, each deviation is divided by its target and multiplied by 100, so that goals
measured in different units (naira, hours, tonnes of CO2) can be weighted against each other.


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
the hard constraints are checked at the solution ({cmd:r(maxviol)}).

{marker examples}{...}
{title:Examples}

{pstd}Portfolio problem (Anderson, Sweeney and Williams): funds 25U + 50H <= 80,000;
P1 risk 0.5U + 0.25H <= 700; P2 annual return 3U + 5H >= 9,000{p_end}
{phang2}{cmd:. matrix G = (25, 50 \ 0.5, 0.25 \ 3, 5)}{p_end}
{phang2}{cmd:. orgoal, a(G) b(80000 700 9000) type(<= over under) priority(. 1 2) xnames(U H) glabels(Funds Risk Return) graph}{p_end}
{pstd}(U = 800, H = 1,200; the risk goal is met and the return goal falls short by 600){p_end}

{pstd}Same model, weighted, with tableaux{p_end}
{phang2}{cmd:. orgoal, a(G) b(80000 700 9000) type(<= over under) weight(. 2 1) method(weighted) tableau}{p_end}

{pstd}Integer goal programme (whole units only){p_end}
{phang2}{cmd:. matrix P = (1, 1 \ 40, 30 \ 2, 1 \ 1, 0)}{p_end}
{phang2}{cmd:. orgoal, a(P) b(40.5 1610 60 15) type(<= under over both) priority(. 1 2 3) integer(1 2)}{p_end}

{pstd}Goals stored in the dataset{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. input str10 row x1 x2 target str6 type prio}{p_end}
{phang2}{cmd:  "Capacity"  1  1   40 "<="    .}{p_end}
{phang2}{cmd:  "Profit"   40 30 1600 "under" 1}{p_end}
{phang2}{cmd:  "Labour"    2  1   60 "over"  2}{p_end}
{phang2}{cmd:  "Product1"  1  0   15 "both"  3}{p_end}
{phang2}{cmd:  end}{p_end}
{phang2}{cmd:. orgoal x1 x2, rhsvar(target) typevar(type) priovar(prio) rowid(row)}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(status)}}0 solved, 1 hard constraints infeasible, 2 numerical failure{p_end}
{synopt:{cmd:r(x)}}decision variables{p_end}
{synopt:{cmd:r(dminus)}}under-achievement of each goal{p_end}
{synopt:{cmd:r(dplus)}}over-achievement of each goal{p_end}
{synopt:{cmd:r(goals)}}goal table: priority, weight, target, achieved, dminus, dplus, penalised, met{p_end}
{synopt:{cmd:r(achieve)}}achievement at each priority level (or the weighted total){p_end}
{synopt:{cmd:r(maxviol)}}maximum relative violation of the hard constraints{p_end}
{synopt:{cmd:r(nodes)}}branch-and-bound nodes solved (integer models){p_end}
{synopt:{cmd:r(method)}, {cmd:r(xnames)}, {cmd:r(glabels)}, {cmd:r(source)}}settings used{p_end}
{synopt:{cmd:r(version)}, {cmd:r(cmdline)}}version of {cmd:orgoal} and the command as typed{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}


{title:Also see}

{psee}
{helpb orip}, {helpb orgame}
{p_end}
