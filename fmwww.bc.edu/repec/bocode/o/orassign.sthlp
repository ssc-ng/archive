{smcl}
{* *! version 2.0.4  06dec2026}{...}
{viewerjumpto "Syntax" "orassign##syntax"}{...}
{viewerjumpto "Description" "orassign##description"}{...}
{viewerjumpto "Options" "orassign##options"}{...}
{viewerjumpto "Duals and forcing penalties" "orassign##duals"}{...}
{viewerjumpto "Examples" "orassign##examples"}{...}
{viewerjumpto "Stored results" "orassign##results"}{...}
{viewerjumpto "References" "orassign##references"}{...}
{title:Title}

{phang}
{bf:orassign} {hline 2} Assignment problem: step-by-step Hungarian method, fast solver for large problems, dual values and forcing penalties


{marker syntax}{...}
{title:Syntax}

{pstd}Matrix input

{p 8 17 2}
{cmd:orassign}{cmd:,} {opt cost(matname)} [{it:options}]

{pstd}Dataset input (one observation per permitted pair)

{p 8 17 2}
{cmd:orassign} {it:costvar} {ifin}{cmd:,} {opt from(varname)} {opt to(varname)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt max}}maximize total profit (or score) instead of minimizing total cost{p_end}
{synopt:{opt eng:ine(name)}}{cmd:mata} (default) or {cmd:python} (SciPy, for very large problems){p_end}
{synopt:{opt step:s}}show every step of the Hungarian method whatever the size{p_end}
{synopt:{opt nost:eps}}use the fast solver and show only the results{p_end}
{synopt:{opt nosens:itivity}}omit dual values and forcing penalties{p_end}
{synopt:{opt iter:ate(#)}}maximum number of Step 4 adjustments{p_end}
{synopt:{opt sav:ing(filename[, replace])}}save one observation per pair{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
For small problems (order 8 or less), or with {opt steps} or {opt iterate(#)}, {cmd:orassign} shows the
Hungarian method step by step:

{phang2}Step 1. Row reduction.{p_end}
{phang2}Step 2. Column reduction.{p_end}
{phang2}Step 3. Cover all zeros with the minimum number of lines (covered rows and columns are marked x); the minimum is found exactly from a maximum matching of the zeros (Konig's theorem).{p_end}
{phang2}Step 4. If there are fewer lines than the order of the matrix, subtract the smallest uncovered element from uncovered elements and add it at intersections; repeat Step 3.{p_end}
{phang2}Step 5. Assign among the zeros (shown in brackets).{p_end}

{pstd}
Larger problems, and any problem with {opt nosteps}, are solved with the O(n^3) shortest-augmenting-path form of the Hungarian
(Kuhn-Munkres) algorithm, which handles matrices with thousands of rows in Mata.
{cmd:engine(python)} uses SciPy's {cmd:linear_sum_assignment} for even larger problems.

{pstd}
Unbalanced problems receive dummy rows or columns of zeros; maximization problems are converted
to an opportunity-loss matrix (largest element minus each element); prohibited pairs (missing
costs, or pairs absent from the dataset) receive a very large cost M. Alternative optima are
reported.


{marker options}{...}
{title:Options}

{phang}
{it:costvar} {opt from()} {opt to()}: dataset input in long form, for example workers and jobs,
or vehicles and delivery zones. {opt from()} and {opt to()} may be numeric, labelled numeric or
string.

{phang}
{opt saving()} saves variables {cmd:row}, {cmd:column}, {cmd:cost}, {cmd:assigned},
{cmd:reduced} and {cmd:forcing}.


{marker duals}{...}
{title:Duals and forcing penalties}

{pstd}
The dual values u(i) (rows) and v(j) (columns) satisfy u(i) + v(j) <= c(ij) for every pair with
equality for assigned pairs; their sum equals the optimal total (in opportunity-loss terms for
maximization). The reduced cost c(ij) - u(i) - v(j) of an unassigned pair is a lower bound on
the extra cost of using it.

{pstd}
For problems of order 15 or less, the {it:forcing penalty} table gives the exact extra cost
(or profit lost) if each pair were made compulsory, found by re-solving the problem with that
pair fixed. It answers questions such as "what does it cost if Ade must do job 3?".


{marker examples}{...}
{title:Examples}

{pstd}Minimize total time{p_end}
{phang2}{cmd:. matrix T = (10, 12, 19, 11 \ 5, 10, 7, 8 \ 12, 14, 13, 11 \ 8, 15, 11, 9)}{p_end}
{phang2}{cmd:. matrix rownames T = Ade Bola Chidi Dupe}{p_end}
{phang2}{cmd:. matrix colnames T = J1 J2 J3 J4}{p_end}
{phang2}{cmd:. orassign, cost(T)}{p_end}

{pstd}Maximization, unbalanced, with a prohibited pair{p_end}
{phang2}{cmd:. matrix S = (62, 78, 50, 101, 82 \ 71, 84, 61, 73, 59 \ 87, 92, 111, 71, 81 \ 48, 64, 87, 77, .)}{p_end}
{phang2}{cmd:. orassign, cost(S) max}{p_end}

{pstd}Large problem from a dataset{p_end}
{phang2}{cmd:. orassign traveltime, from(officer) to(site) nosteps saving(postings, replace)}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(total)}}optimal total cost (or profit){p_end}
{synopt:{cmd:r(iterations)}}number of Step 4 adjustments (Hungarian display){p_end}
{synopt:{cmd:r(alternative)}}1 if alternative optimal assignments exist{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(status)}}{cmd:optimal}, {cmd:infeasible} or {cmd:maxiter}{p_end}
{synopt:{cmd:r(solver)}}{cmd:hungarian}, {cmd:jv} or {cmd:scipy}{p_end}
{synopt:{cmd:r(engine)}}{cmd:mata} or {cmd:python}{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(assignment)}}column assigned to each row{p_end}
{synopt:{cmd:r(assign)}}0/1 assignment matrix (order 800 or less){p_end}
{synopt:{cmd:r(u)}, {cmd:r(v)}}dual values of rows and columns{p_end}
{synopt:{cmd:r(forcing)}}forcing penalties (order 15 or less){p_end}


{marker references}{...}
{title:References}

{phang}
Jonker, R., and A. Volgenant. 1987. A shortest augmenting path algorithm for dense and sparse linear assignment problems. {it:Computing} 38: 325-340.

{phang}
Kuhn, H. W. 1955. The Hungarian method for the assignment problem. {it:Naval Research Logistics Quarterly} 2: 83-97.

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
{help orstata}, {help orsimplex}, {help ortransport}, {help orqueue}
{p_end}
