{smcl}
{* *! version 2.0.4  06dec2026}{...}
{viewerjumpto "Syntax" "orsimplex##syntax"}{...}
{viewerjumpto "Description" "orsimplex##description"}{...}
{viewerjumpto "Options" "orsimplex##options"}{...}
{viewerjumpto "Sensitivity and duality" "orsimplex##sensitivity"}{...}
{viewerjumpto "Large problems" "orsimplex##large"}{...}
{viewerjumpto "Examples" "orsimplex##examples"}{...}
{viewerjumpto "Stored results" "orsimplex##results"}{...}
{viewerjumpto "References" "orsimplex##references"}{...}
{title:Title}

{phang}
{bf:orsimplex} {hline 2} Linear programming with step-by-step simplex tableaux, sensitivity analysis and the dual problem


{marker syntax}{...}
{title:Syntax}

{pstd}Problem entered as matrices

{p 8 17 2}
{cmd:orsimplex}{cmd:,} {opt c(matname)} {opt a(matname)} {opt b(matname)} [{it:options}]

{pstd}Problem stored in the dataset (one observation per constraint)

{p 8 17 2}
{cmd:orsimplex} {varlist} {ifin}{cmd:,} {opt rhs(varname)} [{opt cty:pe(varname)} {opt cnam:es(varname)} {opt c(matname)} {it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Problem}
{synopt:{opt c(matname)}}objective coefficients (1 x n){p_end}
{synopt:{opt a(matname)}}constraint coefficients (m x n); row names label the constraints{p_end}
{synopt:{opt b(matname)}}right-hand sides (m elements){p_end}
{synopt:{opt cons:traints(list)}}types {cmd:<=}, {cmd:>=}, {cmd:=}, one per constraint; default all {cmd:<=}{p_end}
{synopt:{opt rhs(varname)}}(dataset input) variable holding the right-hand sides{p_end}
{synopt:{opt cty:pe(varname)}}(dataset input) string variable with {cmd:<=}, {cmd:>=}, {cmd:=}; the value {cmd:max}, {cmd:min} or {cmd:obj} marks the objective row{p_end}
{synopt:{opt cnam:es(varname)}}(dataset input) labels of the constraints{p_end}
{synopt:{opt max}}maximize; the default{p_end}
{synopt:{opt min}}minimize{p_end}
{synopt:{opt varn:ames(list)}}names of the decision variables{p_end}

{syntab:Method}
{synopt:{opt meth:od(name)}}{cmd:bigm} (default) or {cmd:twophase} when artificial variables are needed{p_end}
{synopt:{opt eng:ine(name)}}{cmd:mata} (default; shows tableaux) or {cmd:python} (HiGHS solver for large problems){p_end}
{synopt:{opt bland}}use Bland's anti-cycling rule from the start{p_end}
{synopt:{opt iter:ate(#)}}perform and display at most # pivots; default 50 x (rows + columns), at least 100{p_end}
{synopt:{opt tol:erance(#)}}numerical tolerance; default {cmd:1e-9}{p_end}

{syntab:Output}
{synopt:{opt step:s}}display every tableau, whatever the size of the problem{p_end}
{synopt:{opt nost:eps}}display no intermediate tableaux{p_end}
{synopt:{opt frac:tion}}display numbers as exact fractions (e.g. 2/3){p_end}
{synopt:{opt nosens:itivity}}omit the sensitivity report{p_end}
{synopt:{opt nodual}}omit the dual problem and complementary slackness{p_end}
{synopt:{opt lat:ex(filename[, replace])}}write every tableau to a LaTeX file{p_end}
{synopt:{opt sav:ing(filename[, replace])}}save the sensitivity report as a Stata dataset{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:orsimplex} solves {it:max (or min) Z = cx subject to Ax (<=, >=, =) b, x >= 0} and shows
the work the way it is done by hand:

{phang2}1. the problem and its standard form (slack s#, surplus s# and artificial a# variables);{p_end}
{phang2}2. every simplex tableau, with the Cj row, Cb column, basis, Zj and Cj-Zj rows, the ratio
column, the entering and leaving variables and the pivot element in brackets; with Big-M, M is
kept symbolic (for example {cmd:3+2M}); with the two-phase method both phases are shown;{p_end}
{phang2}3. the optimal solution and the status of each constraint;{p_end}
{phang2}4. a full sensitivity report (reduced costs, shadow prices and ranging);{p_end}
{phang2}5. the dual problem, its optimal solution and the complementary slackness conditions.{p_end}

{pstd}
Unbounded and infeasible problems, ties in the ratio test (degeneracy) and alternative optima
are reported. After 30 consecutive degenerate pivots the command switches to Bland's rule, so
it cannot cycle.


{marker options}{...}
{title:Options}

{phang}
{opt c()}, {opt a()} and {opt b()} give the problem as matrices. Row names of {opt a()} label
the constraints and column names name the variables (unless {opt varnames()} is used).

{phang}
{it:varlist} {opt rhs()} [{opt ctype()} {opt cnames()}] read the problem from the data in memory.
Each observation is a constraint and the variables in {it:varlist} hold its coefficients. Mark
one observation as the objective by setting {opt ctype()} to {cmd:max}, {cmd:min} or {cmd:obj}
(its {opt rhs()} value is ignored), or give the objective in {opt c()}. This is convenient for
problems kept in a spreadsheet: {cmd:import excel}, then run {cmd:orsimplex}.

{phang}
{opt constraints(list)} gives the constraint types for matrix input, for example
{cmd:constraints(<= >= =)}. {cmd:L}, {cmd:G} and {cmd:E} are also accepted.

{phang}
{opt method(name)}: {cmd:bigm} or {cmd:twophase}.

{phang}
{opt engine(name)}: {cmd:engine(python)} solves the problem with the HiGHS solver through
Stata's Python integration (Stata 16 or later with NumPy and SciPy; check with
{cmd:orstata, checkpython}). It handles problems with many thousands of variables and
constraints. Tableaux are not shown; the solution, shadow prices and reduced costs are
reported, and ranging is computed when the optimal solution is not degenerate.

{phang}
{opt steps}, {opt iterate(#)} and {opt nosteps} control the display. By default every tableau
(Tableau 1 to the final tableau) is shown when the problem is small (at most 20 constraints and 30
columns in the tableau); for larger problems only the results are shown. {opt steps} shows every
tableau whatever the size; {opt iterate(#)} shows the tableaux of the first # iterations (and stops
there if the optimum has not been reached); {opt nosteps} shows no tableaux. Tables wider than the
Results window are printed in blocks of columns.

{phang}
{opt latex(filename[, replace])} writes each tableau as a LaTeX table, ready for lecture notes.

{phang}
{opt saving(filename[, replace])} saves one observation per variable and per constraint with
the solution value, reduced cost or shadow price, current coefficient, allowable increase and
decrease, and range limits. Missing ranges mean unlimited.


{marker sensitivity}{...}
{title:Sensitivity and duality}

{pstd}
{bf:Objective coefficients.} For each decision variable the report gives its final value, its
reduced cost (Cj-Zj), the current coefficient, and how far the coefficient can rise or fall
before the optimal basis changes. For a non-basic variable the reduced cost is the change in Z
per unit of that variable forced into the solution.

{pstd}
{bf:Right-hand sides.} For each constraint the report gives the final value of the left-hand
side, the shadow price (the change in optimal Z per unit increase in the right-hand side) and
the range over which the shadow price stays valid.

{pstd}
{bf:Dual problem.} The dual is written out with the correct sign restrictions (for a
maximization: y >= 0 for <= constraints, y <= 0 for >= constraints, unrestricted for =). The
optimal dual values equal the shadow prices; the command checks that W = Z (strong duality)
and shows the complementary slackness products (slack x dual value and value x dual surplus),
which are zero at the optimum.

{pstd}
Ranges are valid for one change at a time. When the optimal solution is degenerate, a shadow
price may hold only for increases or only for decreases; a note is displayed.


{marker large}{...}
{title:Large problems}

{pstd}
The Mata engine works on the full tableau and suits teaching and problems with up to a few
hundred constraints. For larger problems use {cmd:engine(python)}, {cmd:nosteps} and
{cmd:saving()}; tables longer than 200 rows are not displayed but are stored in {cmd:r()} and
in the saved dataset.


{marker examples}{...}
{title:Examples}

{pstd}Maximization with every tableau as fractions{p_end}
{phang2}{cmd:. matrix c = (5, 4)}{p_end}
{phang2}{cmd:. matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)}{p_end}
{phang2}{cmd:. matrix rownames A = paint1 paint2 market demand}{p_end}
{phang2}{cmd:. matrix b = (24 \ 6 \ 1 \ 2)}{p_end}
{phang2}{cmd:. orsimplex, c(c) a(A) b(b) fraction}{p_end}

{pstd}Minimization with mixed constraints: Big-M and two-phase{p_end}
{phang2}{cmd:. matrix c = (4, 1)}{p_end}
{phang2}{cmd:. matrix A = (3, 1 \ 4, 3 \ 1, 2)}{p_end}
{phang2}{cmd:. matrix b = (3 \ 6 \ 4)}{p_end}
{phang2}{cmd:. orsimplex, c(c) a(A) b(b) constraints(= >= <=) min fraction}{p_end}
{phang2}{cmd:. orsimplex, c(c) a(A) b(b) constraints(= >= <=) min method(twophase) fraction}{p_end}

{pstd}Problem kept in a dataset; tableaux saved for lecture notes{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. input str10 row x1 x2 rhs str4 type}{p_end}
{phang2}{cmd:  "profit"  5 4  .  "max"}{p_end}
{phang2}{cmd:  "paint1"  6 4 24  "<="}{p_end}
{phang2}{cmd:  "paint2"  1 2  6  "<="}{p_end}
{phang2}{cmd:  "market" -1 1  1  "<="}{p_end}
{phang2}{cmd:  "demand"  0 1  2  "<="}{p_end}
{phang2}{cmd:  end}{p_end}
{phang2}{cmd:. orsimplex x1 x2, rhs(rhs) ctype(type) cnames(row) latex(tableaux.tex, replace) saving(sens, replace)}{p_end}

{pstd}A large problem with the HiGHS engine{p_end}
{phang2}{cmd:. orsimplex x*, rhs(rhs) ctype(type) engine(python) saving(results, replace)}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(Z)}}optimal objective value{p_end}
{synopt:{cmd:r(W)}}optimal dual objective value{p_end}
{synopt:{cmd:r(iterations)}}number of pivots{p_end}
{synopt:{cmd:r(alternative)}}1 if alternative optima exist{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(status)}}{cmd:optimal}, {cmd:unbounded}, {cmd:infeasible} or {cmd:maxiter}{p_end}
{synopt:{cmd:r(sense)}}{cmd:max} or {cmd:min}{p_end}
{synopt:{cmd:r(engine)}}{cmd:mata} or {cmd:python}{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(x)}}optimal values of the decision variables{p_end}
{synopt:{cmd:r(slack)}}slack or surplus of each constraint{p_end}
{synopt:{cmd:r(dual)}}shadow prices (optimal dual values){p_end}
{synopt:{cmd:r(reduced)}}reduced costs Cj-Zj{p_end}
{synopt:{cmd:r(sens_obj)}}per variable: value, reduced cost, coefficient, allowable increase, allowable decrease{p_end}
{synopt:{cmd:r(sens_rhs)}}per constraint: LHS, shadow price, RHS, allowable increase, allowable decrease{p_end}
{synopt:{cmd:r(tableau)}}final tableau with the RHS column (Mata engine){p_end}

{pstd}
Missing values in the allowable increase or decrease mean unlimited. Matrices with more than
11,000 rows or columns are not stored; use {opt saving()}.


{marker references}{...}
{title:References}

{phang}
Bland, R. G. 1977. New finite pivoting rules for the simplex method. {it:Mathematics of Operations Research} 2: 103-107.

{phang}
Hillier, F. S., and G. J. Lieberman. 2021. {it:Introduction to Operations Research}. 11th ed. New York: McGraw-Hill.

{phang}
Huangfu, Q., and J. A. J. Hall. 2018. Parallelizing the dual revised simplex method. {it:Mathematical Programming Computation} 10: 119-142.

{phang}
Taha, H. A. 2017. {it:Operations Research: An Introduction}. 10th ed. Harlow: Pearson.


{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}


{title:Also see}

{psee}
{help orstata}, {help ortransport}, {help orassign}, {help orqueue}
{p_end}
