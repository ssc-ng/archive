{smcl}
{* *! version 2.0.4  06dec2026}{...}
{viewerjumpto "Syntax" "ortransport##syntax"}{...}
{viewerjumpto "Description" "ortransport##description"}{...}
{viewerjumpto "Options" "ortransport##options"}{...}
{viewerjumpto "Duals and ranging" "ortransport##duals"}{...}
{viewerjumpto "Large problems" "ortransport##large"}{...}
{viewerjumpto "Examples" "ortransport##examples"}{...}
{viewerjumpto "Stored results" "ortransport##results"}{...}
{viewerjumpto "References" "ortransport##references"}{...}
{title:Title}

{phang}
{bf:ortransport} {hline 2} Transportation problem: North-West Corner, Least Cost and Vogel starting solutions, MODI optimization, dual values and cost ranging


{marker syntax}{...}
{title:Syntax}

{pstd}Problem entered as matrices

{p 8 17 2}
{cmd:ortransport}{cmd:,} {opt cost(matname)} {opt sup:ply(matname)} {opt dem:and(matname)} [{it:options}]

{pstd}Problem stored in the dataset as a list of routes (one observation per route)

{p 8 17 2}
{cmd:ortransport} {it:costvar} {ifin}{cmd:,} {opt from(varname)} {opt to(varname)} {opt sup:ply(varname)} {opt dem:and(varname)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt meth:od(name)}}starting method: {cmd:auto} (default), {cmd:vam}, {cmd:lcm} or {cmd:nwc}{p_end}
{synopt:{opt max}}maximize total profit instead of minimizing total cost{p_end}
{synopt:{opt eng:ine(name)}}{cmd:mata} (default) or {cmd:python} (HiGHS network LP for very large problems){p_end}
{synopt:{opt step:s}}display every step and MODI iteration whatever the size of the problem{p_end}
{synopt:{opt nost:eps}}display no intermediate steps{p_end}
{synopt:{opt nosens:itivity}}omit dual values and cost ranging{p_end}
{synopt:{opt iter:ate(#)}}maximum number of MODI iterations; default 50 x (m + n), at least 1,000{p_end}
{synopt:{opt sav:ing(filename[, replace])}}save one observation per route with flow, reduced cost and ranges{p_end}
{synopt:{opt tol:erance(#)}}numerical tolerance; default {cmd:1e-9}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:ortransport} finds an initial basic feasible solution and improves it to optimality,
showing each step.

{pstd}
{it:Stage 1}: North-West Corner rule, Least Cost (matrix minimum) method, or Vogel's
Approximation Method, with each allocation and, for VAM, the row and column penalties.

{pstd}
{it:Stage 2}: the Modified Distribution (MODI, u-v) method: u(i) + v(j) = c(ij) for occupied
cells with u(1) = 0, opportunity costs d(ij) = c(ij) - u(i) - v(j) of empty cells, the entering
cell, the closed loop with + and - signs, theta, and the leaving cell, until no empty cell can
improve the objective.

{pstd}
Unbalanced problems receive a dummy source or destination; degenerate solutions receive zero
(epsilon) allocations so that the m + n - 1 occupied cells form a spanning tree; prohibited
routes (missing costs, or routes absent from the dataset) are penalized with a large cost M.


{marker options}{...}
{title:Options}

{phang}
{it:costvar} {opt from()} {opt to()} {opt supply()} {opt demand()}: dataset input. Each
observation is a route with its unit cost; {opt from()} and {opt to()} identify the source and
destination (numeric, labelled numeric or string); {opt supply()} must be constant within a
source and {opt demand()} within a destination. Routes that are missing from the data, or that
have a missing cost, are prohibited.

{phang}
{opt method(name)}: {cmd:auto} uses VAM when m x n <= 250,000 and a fast sorted least-cost
start otherwise.

{phang}
{opt engine(python)} solves the problem as a sparse network linear program with HiGHS (Stata 16
or later with NumPy and SciPy). It suits problems with millions of routes. The optimal flows,
dual values and reduced costs are reported; the step-by-step display and basic-route ranging are
not available.

{phang}
{opt steps}, {opt iterate(#)} and {opt nosteps}: by default every allocation step and every MODI
iteration (Iteration 1 to the final table) is shown when the problem has at most 10 sources and 10
destinations. {opt steps} shows them whatever the size; {opt iterate(#)} shows the first # MODI
iterations (and stops there); {opt nosteps} shows none. Wide tables are printed in blocks of columns.

{phang}
{opt saving()} saves variables {cmd:from}, {cmd:to}, {cmd:unit_cost}, {cmd:flow}, {cmd:reduced},
{cmd:allow_inc}, {cmd:allow_dec}, {cmd:basic} and {cmd:dummy}.


{marker duals}{...}
{title:Duals and ranging}

{pstd}
The final u(i) and v(j) are the optimal dual values (normalized with u(1) = 0). The value
u(i) + v(j) is the change in total cost when one more unit is supplied at source i and demanded
at destination j.

{pstd}
For an unused route, the reduced cost d(ij) tells how far its unit cost must fall (profit must
rise) before the route is worth using. For a route in the optimal basis, the allowable increase
and decrease give the range of its unit cost over which the optimal schedule stays optimal (one
change at a time). Ranging is computed by splitting the spanning tree of the basis at each route.


{marker large}{...}
{title:Large problems}

{pstd}
For national or company-wide networks, keep the routes in a dataset and use {cmd:nosteps} and
{cmd:saving()}. The Mata engine uses a spanning-tree MODI implementation and handles problems with
hundreds of sources and destinations; {cmd:engine(python)} handles far larger sparse networks.
{cmd:r(X)} is stored only when m x n <= 1,000,000.


{marker examples}{...}
{title:Examples}

{pstd}Three starting methods for the same problem{p_end}
{phang2}{cmd:. matrix C = (19, 30, 50, 10 \ 70, 30, 40, 60 \ 40, 8, 70, 20)}{p_end}
{phang2}{cmd:. matrix s = (7 \ 9 \ 18)}{p_end}
{phang2}{cmd:. matrix d = (5, 8, 7, 14)}{p_end}
{phang2}{cmd:. ortransport, cost(C) supply(s) demand(d) method(nwc)}{p_end}
{phang2}{cmd:. ortransport, cost(C) supply(s) demand(d) method(lcm)}{p_end}
{phang2}{cmd:. ortransport, cost(C) supply(s) demand(d) method(vam)}{p_end}

{pstd}Named, unbalanced, maximization with a prohibited route{p_end}
{phang2}{cmd:. matrix P = (12, ., 10 \ 9, 14, 8 \ 11, 7, 13)}{p_end}
{phang2}{cmd:. matrix rownames P = Ilorin Lagos Kano}{p_end}
{phang2}{cmd:. matrix colnames P = Abuja Ibadan Jos}{p_end}
{phang2}{cmd:. matrix s = (76 \ 82 \ 77)}{p_end}
{phang2}{cmd:. matrix d = (72, 102, 41)}{p_end}
{phang2}{cmd:. ortransport, cost(P) supply(s) demand(d) max}{p_end}

{pstd}Distribution network kept as a route list{p_end}
{phang2}{cmd:. use routes, clear}{p_end}
{phang2}{cmd:. ortransport unitcost, from(depot) to(state) supply(capacity) demand(need) saving(plan, replace)}{p_end}
{phang2}{cmd:. ortransport unitcost, from(depot) to(lga) supply(capacity) demand(need) engine(python) saving(plan, replace)}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(total)}}optimal total cost (or profit){p_end}
{synopt:{cmd:r(initial)}}total of the initial solution (Mata engine){p_end}
{synopt:{cmd:r(iterations)}}number of MODI iterations{p_end}
{synopt:{cmd:r(routes_used)}}number of real routes carrying shipments{p_end}
{synopt:{cmd:r(alternative)}}1 if alternative optimal schedules exist{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(status)}}{cmd:optimal}, {cmd:infeasible} or {cmd:maxiter}{p_end}
{synopt:{cmd:r(method)}}starting method used{p_end}
{synopt:{cmd:r(engine)}}{cmd:mata} or {cmd:python}{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(X)}}optimal allocation (including any dummy row or column){p_end}
{synopt:{cmd:r(u)}}dual values of the sources{p_end}
{synopt:{cmd:r(v)}}dual values of the destinations{p_end}


{marker references}{...}
{title:References}

{phang}
Hillier, F. S., and G. J. Lieberman. 2021. {it:Introduction to Operations Research}. 11th ed. New York: McGraw-Hill.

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
{help orstata}, {help orsimplex}, {help orassign}, {help orqueue}
{p_end}
