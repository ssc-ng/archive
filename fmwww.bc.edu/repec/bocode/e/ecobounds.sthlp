{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{* 26dec2026}{...}
{title:ecobounds -- partial identification for policy microsimulation}

{pstd}Partial identification for fixed finite-state allocation models; not an estimator of demand parameters.

{title:Syntax}
{pstd}{cmd:ecobounds buildinfo} reports the loaded dispatcher version.
{p 8 12 2}{cmd:ecobounds solve} {it:outcome}, {cmd:id(}{it:var}{cmd:)} {cmd:state(}{it:var}{cmd:)} {cmd:group(}{it:var}{cmd:)} {cmd:weight(}{it:var}{cmd:)}
[{cmd:allowed(}{it:var}{cmd:)}] {cmd:margins(}{it:filename}{cmd:)} or {cmd:unrestricted}
[{cmd:method(auto|binary|lp)} {cmd:saving(}{it:filename}{cmd:)} {cmd:replace} {cmd:maxcells(}{it:#}{cmd:)} {cmd:tol(}{it:#}{cmd:)}]

{pstd}{cmd:ecobounds compare} {it:outcomeA outcomeB}, same options: optimizes their difference using a common latent-state coupling.

{pstd}{cmd:ecobounds check} {it:outcome}, same options except saving(): checks data and feasibility using zero objective.

{pstd}{cmd:ecobounds report using} {it:witnessfile}: checks stored probabilities, masses, rectangular grid and margins and reports group means; it does not certify optimality or authenticity of an edited file. Schema 1 and legacy witnesses are accepted.

{pstd}{cmd:ecobounds infer}: exact CP projection for fixed-roster uncertainty; see {help ecobounds_infer}.
{pstd}{cmd:ecobounds popinfer}: population projection with known finite types; see {help ecobounds_popinfer}.

{pstd}{cmd:ecobounds clusterbands}: simultaneous bands for independent bounded cluster means; see {help ecobounds_clusterbands}.
{pstd}{cmd:ecobounds costbands}: simultaneous input bands for independent bounded cost draws; see {help ecobounds_costbands}.
{pstd}{cmd:ecobounds bandinfer}: outer projection of user-supplied marginal and cost bands; see {help ecobounds_bandinfer}.

{pstd}{cmd:ecobounds gapinfer}: binomial projection with fixed masses; see {help ecobounds_gapinfer}.
{pstd}{cmd:ecobounds gap}: conditional two-group bounds; see {help ecobounds_gap}.

{title:Input contract}
{pstd}Long data: numeric ID globally unique per household; unique ID-state pairs; group and strictly positive household weight constant within ID. Explicit rectangular state grid per disjoint group, same state labels for all households in a group. Allowed is binary 0/1 (default 1); retain forbidden rows; missing costs permitted only for forbidden states. No observations silently dropped. No string keys, no if/in in solve. Encode strings consistently before using.
{pstd}Margin file: exactly one row per observed group-state with identical key names and finite lower/upper proportions in [0,1]. Use [0,1] explicitly for unknown cells. Alternatively choose unrestricted explicitly. Margins conditional on group and household weights, not person weights. Overlapping margins not yet supported.
{pstd}The binary engine handles two states per group, including interval margins, forced states, and signed costs. LP uses Mata LinearProgram for other groups or method(lp). For two states, LP first eliminates forced rows and the complementary probability, intersects both marginal intervals, and uses an equivalent reduced LP (with exact presolve for trivial cases). The conservative original maxcells guard is retained. For three or more states, an uncertified original LP is retried using equivalent normalized joint masses and then a reference-state formulation; every successful retry requires solver convergence and original witness feasibility at the same tolerance. maxcells(2000000) limits total dense coefficient cells per group, not total process memory. Tol defaults to 1e-8; witness checks use 10*tol. A numerical failure or incompatible model raises a nonzero return code.

{title:Results}
{pstd}r(lower), r(upper), r(width), r(N_hh), r(weight), r(residual), r(groups), r(status), r(method). Check returns feasibility plus counts and group diagnostic matrix, not welfare endpoints. Group columns: group, N_hh, weight, lower, upper, width, engine (1=binary, 2=LP), residual. Witness file records conditional probabilities and actual survey masses for each extremum. Input data preserved. Editing saved witnesses will not establish optimality.
{pstd}With outcomes fixed and the discrete admissible coupling model correctly specified, bounds are sharp for the probability model, not necessarily for deterministic assignments of finite-sample households. They are not sampling confidence intervals. Outcomes must be finite; an infinite compensation cost requires a separate model and cannot be encoded as zero.

{title:Example}
{pstd}Copy these commands into a fresh Stata session (clears the current data):
{phang2}{cmd:clear}
{phang2}{cmd:set obs 4}
{phang2}{cmd:gen long hhid=ceil(_n/2)}
{phang2}{cmd:gen byte state=mod(_n-1,2)}
{phang2}{cmd:gen byte grp=1}
{phang2}{cmd:gen double wt=1}
{phang2}{cmd:gen double loss=10*hhid*(1+2*state)}
{phang2}{cmd:ecobounds solve loss, id(hhid) group(grp) state(state) weight(wt) unrestricted}
{pstd}Expected bounds: 15 and 45. A constrained example is included in examples/example.do in the distribution ZIP.

{title:References}
{pstd}Fan, Sherman and Shum (2014), Econometrica, 82(2), 811-822. {browse "https://doi.org/10.3982/ECTA10601":DOI}
{pstd}Barseghyan et al. (2021), Econometrica. {browse "https://doi.org/10.3982/ECTA17448":DOI}
{pstd}StataCorp, Mata LinearProgram. {browse "https://www.stata.com/manuals/m-5linearprogram.pdf":manual}

{p 4 4 2}See {help ecobounds_gapbands} for simultaneous fixed-weight independent-cluster bands and projection.

{pstd}{cmd:ecobounds gapproj}: external simultaneous bands; see {help ecobounds_gapproj}.
{pstd}User manual: docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows. See VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
