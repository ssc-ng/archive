{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds_getting_started" "help ecobounds_getting_started"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{vieweralsosee "ecobounds_examples" "help ecobounds_examples"}{...}
{vieweralsosee "ecobounds_postestimation" "help ecobounds_postestimation"}{...}
{vieweralsosee "ecobounds_troubleshooting" "help ecobounds_troubleshooting"}{...}
{viewerjumpto "Syntax" "ecobounds##syntax"}{...}
{viewerjumpto "Description" "ecobounds##description"}{...}
{viewerjumpto "Command overview" "ecobounds##command_overview"}{...}
{viewerjumpto "Data requirements" "ecobounds##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds##examples"}{...}
{viewerjumpto "Stored results" "ecobounds##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds##references"}{...}
{viewerjumpto "Also see" "ecobounds##also_see"}{...}
{viewerjumpto "Author" "ecobounds##author"}{...}

{title:ecobounds -- Partial identification and robust policy microsimulation}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds buildinfo}{p_end}
{p 8 8 2}
{cmd:ecobounds solve outcome, id(varname) group(varname) state(varname) weight(varname)}{p_end}
{p 8 8 2}
{cmd:    margins(filename) or unrestricted}{p_end}
{p 8 8 2}
{cmd:    [allowed(varname) method(auto|binary|lp) maxcells(#) tol(#)] [saving(filename) replace]}{p_end}
{p 8 8 2}
{cmd:ecobounds compare outcomeA outcomeB, id(varname) group(varname) state(varname) weight(varname)}{p_end}
{p 8 8 2}
{cmd:    margins(filename) or unrestricted}{p_end}
{p 8 8 2}
{cmd:    [allowed(varname) method(auto|binary|lp) maxcells(#) tol(#)] [saving(filename) replace]}{p_end}
{p 8 8 2}
{cmd:ecobounds check outcome, id(varname) group(varname) state(varname) weight(varname)}{p_end}
{p 8 8 2}
{cmd:    margins(filename) or unrestricted [allowed(varname) method(auto|binary|lp) maxcells(#) tol(#)]}{p_end}
{p 8 8 2}
{cmd:ecobounds report using filename}{p_end}

{marker description}{...}
{title:Description}

{pstd}
The analyst supplies a fixed roster of units, their state-contingent outcomes and admissible states, and information on within-group state shares. The command bounds a weighted mean without imputing a joint allocation. It is not a causal estimator, a demand model, or a complex survey estimator.{p_end}
{pstd}
Start with {help ecobounds_getting_started} for installation, data preparation and a first example. The {browse "https://aboufarasse.github.io/ecobounds/":project website} provides the extended manual and release resources. The dispatcher also supports infer, popinfer, clusterbands, costbands, bandinfer, gap, gapinfer, gapproj and gapbands. These actions have dedicated syntax and assumptions.{p_end}

{marker command_overview}{...}
{title:Command overview}

{phang}
{bf:solve} Bounds one outcome.{p_end}
{phang}
{bf:compare} Bounds first outcome minus second using the same latent allocation.{p_end}
{phang}
{bf:check} Checks the data and feasibility with a zero objective; does not report welfare endpoints.{p_end}
{phang}
{bf:report} Recomputes group means and checks structural/mass/margin consistency of a saved witness. Not an optimality certificate.{p_end}
{phang}
{bf:buildinfo} Returns loaded build string and supported dispatcher features.{p_end}
{phang}
{bf:infer} {help ecobounds_infer} -- fixed-roster count projection{p_end}
{phang}
{bf:popinfer} {help ecobounds_popinfer} -- known finite types and two marginal samples{p_end}
{phang}
{bf:clusterbands} {help ecobounds_clusterbands} -- independent bounded cluster shares{p_end}
{phang}
{bf:costbands} {help ecobounds_costbands} -- independent bounded cost draws{p_end}
{phang}
{bf:bandinfer} {help ecobounds_bandinfer} -- external jointly valid margin and cost bands{p_end}
{phang}
{bf:gap} {help ecobounds_gap} -- two-group vulnerability bounds{p_end}
{phang}
{bf:gapinfer} {help ecobounds_gapinfer} -- binomial confidence projection{p_end}
{phang}
{bf:gapproj} {help ecobounds_gapproj} -- external bands for vulnerability{p_end}
{phang}
{bf:gapbands} {help ecobounds_gapbands} -- fixed-weight cluster vulnerability bands{p_end}
{phang}
{bf:ecobounds_cv} {help ecobounds_cv} -- standalone welfare cost generator (not a dispatcher action).{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
One row per unit-state; numeric keys and distinct ID, group, state and weight variables. Every unit in a group has the same set of state labels; no string keys or if/in qualifiers for core solve. Group and weight constant within unit; positive weights; finite costs for allowed states. Costs may be signed. Missing costs are allowed only on forbidden edges. Use exact group-state keys in the margin file, not just row order.{p_end}
{pstd}
For example, household IDs 1 and 2, each with states 0 and 1, equal weights and outcomes (10,30) and (20,60), give four rows. A separate margin file with group=1, state=0, lower=.5, upper=.5 and group=1, state=1, lower=.5, upper=.5 fixes the state shares. State 1 exposure is not assigned arbitrarily to a particular household.{p_end}

{marker options}{...}
{title:Options}

{phang}
{bf:id(varname)} Numeric globally unique unit identifier; each ID-state pair must be unique.{p_end}
{phang}
{bf:state(varname)} Numeric state identifier; each group must have an explicit rectangular state grid.{p_end}
{phang}
{bf:group(varname)} Numeric disjoint group; constant within ID.{p_end}
{phang}
{bf:weight(varname)} Positive finite unit mass, constant within ID. Normalization is within group; group totals weight the overall mean.{p_end}
{phang}
{bf:allowed(varname)} Optional binary support (0 or 1). Default all allowed. Retain forbidden rows; at least one state per unit.{p_end}
{phang}
{bf:margins(filename)} Stata DTA file with exactly one row per group-state, matching key names, plus numeric lower and upper in [0,1]. Exact shares use lower=upper. Unknown cells use [0,1]. The names lower and upper are reserved and cannot be ID, group or state names.{p_end}
{phang}
{bf:unrestricted} Use [0,1] margins on every state; still enforce support and row probabilities. Mutually exclusive with margins().{p_end}
{phang}
{bf:method(auto|binary|lp)} Default auto. Binary sorting for groups with two states; LP otherwise. Explicit binary requires two states; LP uses reduced binary formulation for two states.{p_end}
{phang}
{bf:saving(filename)} Save canonical endpoint witness DTA for solve or compare, not check. Data currently in memory are preserved.{p_end}
{phang}
{bf:replace} Allow existing witness output to be overwritten; requires saving().{p_end}
{phang}
{bf:maxcells(#)} Default 2000000; positive integer guard on dense coefficient cells, per group; not a total-memory limit.{p_end}
{phang}
{bf:tol(#)} Default 1e-8; positive and at most 1e-5. LP convergence and witness checks use stated tolerance; witness residual threshold 10*tol. Do not inflate it to hide infeasibility.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
Within group g, normalize weights w_i=a_i/sum(a_i). Let p_is be a probability on admissible states; p_is>=0, sum_s p_is=1, p_is=0 on forbidden edges. Impose lower_gs <= sum_i w_i*p_is <= upper_gs. Minimize and maximize sum_i sum_s w_i*p_is*c_is. Aggregate endpoints with group mass shares.{p_end}
{pstd}
A common-coupling contrast replaces costs with cA_is-cB_is. Subtracting separately optimized intervals can give wider bounds. With loss as outcome, lower difference above zero favors policy B for every compatible allocation. With benefits, the interpretation reverses.{p_end}
{pstd}
Binary groups use sorted incremental costs and clipped feasible state mass. For other state counts the Mata LinearProgram engine solves the LP. Non-certified initial multistate LPs can retry equivalent mass and reference-state formulations. Accepted allocations are checked in original coordinates. See {help ecobounds_methods}.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Unrestricted mean loss: [15,45]; equal state margins: [25,35]; policy A minus B under common coupling: [5,5].{p_end}
{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Unrestricted assignment}
{p 8 8 2}
{cmd:version 17.0}{p_end}
{p 8 8 2}
{cmd:set more off}{p_end}
{p 8 8 2}
{cmd:set varabbrev off}{p_end}
{p 8 8 2}
{cmd:clear}{p_end}
{p 8 8 2}
{cmd:set obs 4}{p_end}
{p 8 8 2}
{cmd:gen long hhid=ceil(_n/2)}{p_end}
{p 8 8 2}
{cmd:gen byte state=mod(_n-1,2)}{p_end}
{p 8 8 2}
{cmd:gen byte grp=1}{p_end}
{p 8 8 2}
{cmd:gen double wt=1}{p_end}
{p 8 8 2}
{cmd:gen double loss=10*hhid*(1+2*state)}{p_end}
{p 8 8 2}
{cmd:ecobounds solve loss, id(hhid) group(grp) state(state) ///}{p_end}
{p 8 8 2}
{cmd:    weight(wt) unrestricted}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-15)<1e-8 & abs(r(upper)-45)<1e-8}{p_end}
{title:Known state shares and saved allocations}
{p 8 8 2}
{cmd:version 17.0}{p_end}
{p 8 8 2}
{cmd:set more off}{p_end}
{p 8 8 2}
{cmd:set varabbrev off}{p_end}
{p 8 8 2}
{cmd:clear}{p_end}
{p 8 8 2}
{cmd:set obs 4}{p_end}
{p 8 8 2}
{cmd:gen double hhid=1}{p_end}
{p 8 8 2}
{cmd:quietly replace hhid=2 in 3/4}{p_end}
{p 8 8 2}
{cmd:gen double grp=1}{p_end}
{p 8 8 2}
{cmd:gen double state=0}{p_end}
{p 8 8 2}
{cmd:quietly replace state=1 in 2}{p_end}
{p 8 8 2}
{cmd:quietly replace state=1 in 4}{p_end}
{p 8 8 2}
{cmd:gen double wt=1}{p_end}
{p 8 8 2}
{cmd:gen double loss=10}{p_end}
{p 8 8 2}
{cmd:quietly replace loss=30 in 2}{p_end}
{p 8 8 2}
{cmd:quietly replace loss=20 in 3}{p_end}
{p 8 8 2}
{cmd:quietly replace loss=60 in 4}{p_end}
{p 8 8 2}
{cmd:gen double alt=loss-5}{p_end}
{p 8 8 2}
{cmd:tempfile base m}{p_end}
{p 8 8 2}
{cmd:save "`base'"}{p_end}
{p 8 8 2}
{cmd:clear}{p_end}
{p 8 8 2}
{cmd:set obs 2}{p_end}
{p 8 8 2}
{cmd:gen double grp=1}{p_end}
{p 8 8 2}
{cmd:gen double state=0}{p_end}
{p 8 8 2}
{cmd:quietly replace state=1 in 2}{p_end}
{p 8 8 2}
{cmd:gen double lower=.5}{p_end}
{p 8 8 2}
{cmd:gen double upper=.5}{p_end}
{p 8 8 2}
{cmd:save "`m'"}{p_end}
{p 8 8 2}
{cmd:use "`base'", clear}{p_end}
{p 8 8 2}
{cmd:tempfile witness}{p_end}
{p 8 8 2}
{cmd:ecobounds check loss, id(hhid) group(grp) state(state) weight(wt) ///}{p_end}
{p 8 8 2}
{cmd:    margins("`m'")}{p_end}
{p 8 8 2}
{cmd:ecobounds solve loss, id(hhid) group(grp) state(state) weight(wt) ///}{p_end}
{p 8 8 2}
{cmd:    margins("`m'")}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(25))<1e-6 & abs(r(upper)-(35))<1e-6}{p_end}
{p 8 8 2}
{cmd:ecobounds solve alt, id(hhid) group(grp) state(state) weight(wt) margins("`m'")}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(20))<1e-6 & abs(r(upper)-(30))<1e-6}{p_end}
{p 8 8 2}
{cmd:ecobounds compare loss alt, id(hhid) group(grp) state(state) weight(wt) ///}{p_end}
{p 8 8 2}
{cmd:    margins("`m'") ///}{p_end}
{p 8 8 2}
{cmd:    saving("`witness'") replace}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(5))<1e-6 & abs(r(upper)-(5))<1e-6}{p_end}
{p 8 8 2}
{cmd:ecobounds report using "`witness'"}{p_end}
{p 8 8 2}
{cmd:matrix Q=r(groups)}{p_end}
{p 8 8 2}
{cmd:assert abs(Q[1,4]-5)<1e-6 & abs(Q[1,5]-5)<1e-6}{p_end}
{p 8 8 2}
{cmd:cf _all using "`base'", all}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(lower)} Lower endpoint (solve/compare only).{p_end}
{phang}
{bf:r(upper)} Upper endpoint (solve/compare only).{p_end}
{phang}
{bf:r(width)} Upper minus lower (solve/compare only).{p_end}
{phang}
{bf:r(N_hh)} Number of distinct units.{p_end}
{phang}
{bf:r(weight)} Total represented mass across units, not across repeated state rows.{p_end}
{phang}
{bf:r(residual)} Maximum group feasibility residual.{p_end}
{phang}
{bf:r(groups)} Matrix, one row per group: group, N_hh, weight, lower, upper, width, engine, residual. Engine 1=binary, 2=LP. check uses zero objective; its diagnostic matrix is not a welfare result.{p_end}
{phang}
{bf:r(status)} Macro ok on success.{p_end}
{phang}
{bf:r(method)} Macro requested engine selection, not necessarily every group's actual engine.{p_end}
{pstd}
report returns only r(groups), with six columns: ecb_group, N_hh, weight, lower, upper, width (no overall scalar). buildinfo returns r(build) and r(features) as macros. {help ecobounds_postestimation} lists canonical witness fields.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
Bounds are sharp for the stated continuous probability allocation, not necessarily for indivisible deterministic household assignments. If groups are coupled by aggregate restrictions, separate group optimization is not the appropriate model. Unit weights determine the estimand; they do not justify design-based inference. A failed optimizer is not proof of structural infeasibility.{p_end}
{pstd}
No automatic sampling uncertainty; use a justified inference command. No overlapping margins, integer allocation, general equilibrium, unknown support, automatic fitted-model uncertainty or causal claims.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Return code 198 signals invalid syntax or options, such as supplying both margin choices; 459 can indicate mismatched keys; 498 may indicate infeasibility or numerical failure; 908 can indicate the dense-size guard. Other Stata errors may occur. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Manski, C. F. 2003. Partial Identification of Probability Distributions. Springer. {browse "https://doi.org/10.1007/b97478":DOI}.{p_end}
{pstd}
Tamer, E. 2010. Partial identification in econometrics. Annual Review of Economics 2:167-195. {browse "https://doi.org/10.1146/annurev.economics.050708.143401":DOI}.{p_end}
{pstd}
Fan, Y., E. Guerre, and D. Zhu. 2017. Partial identification of functionals of the joint distribution of potential outcomes. Journal of Econometrics 197:42-59. {browse "https://doi.org/10.1016/j.jeconom.2016.10.005":DOI}.{p_end}
{pstd}
Hitchcock, F. L. 1941. The distribution of a product from several sources to numerous localities. Journal of Mathematics and Physics 20:224-230. {browse "https://doi.org/10.1002/sapm1941201224":DOI}.{p_end}
{pstd}
StataCorp. Mata Reference Manual, LinearProgram(): linear programming. {browse "https://www.stata.com/manuals/m.pdf":Manual}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds_getting_started}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_postestimation}; {help ecobounds_troubleshooting}; {help ecobounds_references}; {help ecobounds_infer}; {help ecobounds_popinfer}; {help ecobounds_clusterbands}; {help ecobounds_costbands}; {help ecobounds_bandinfer}; {help ecobounds_gap}; {help ecobounds_gapinfer}; {help ecobounds_gapproj}; {help ecobounds_gapbands}; {help ecobounds_cv}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
