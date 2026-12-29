{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_clusterbands" "help ecobounds_clusterbands"}{...}
{vieweralsosee "ecobounds_costbands" "help ecobounds_costbands"}{...}
{vieweralsosee "ecobounds_infer" "help ecobounds_infer"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{viewerjumpto "Syntax" "ecobounds_bandinfer##syntax"}{...}
{viewerjumpto "Description" "ecobounds_bandinfer##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_bandinfer##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_bandinfer##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_bandinfer##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_bandinfer##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_bandinfer##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_bandinfer##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_bandinfer##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_bandinfer##references"}{...}
{viewerjumpto "Also see" "ecobounds_bandinfer##also_see"}{...}
{viewerjumpto "Author" "ecobounds_bandinfer##author"}{...}

{title:ecobounds bandinfer -- Joint fixed-roster cost and margin projection}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds bandinfer cost_lower cost_upper, id(varname) group(varname) state(varname) weight(varname)}{p_end}
{p 8 8 2}
{cmd:    margins(filename) [allowed(varname)}{p_end}
{p 8 8 2}
{cmd:    method(auto|binary|lp) maxcells(#) tol(#)]}{p_end}
{pstd}
The dispatch form and the direct ecobounds_bandinfer form are equivalent.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Projects externally supplied simultaneous bands for margins and state-contingent expected costs. The caller establishes joint coverage; the command does not compute a confidence level.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
Core roster with two cost-bound variables: lower <= upper on each allowed edge; fixed weights and support. Margin DTA with exact group-state keys and lower/upper shares. Cost file from costbands is merged by ID-state first.{p_end}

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
{bf:margins(filename)} Stata DTA file with exactly one row per group-state, matching key names, plus numeric lower and upper in [0,1]. Exact shares use lower=upper. Unknown cells use [0,1].{p_end}
{phang}
{bf:method(auto|binary|lp)} Default auto. Binary sorting for groups with two states; LP otherwise. Explicit binary requires two states; LP uses reduced binary formulation for two states.{p_end}
{phang}
{bf:maxcells(#)} Default 2000000; positive integer guard on dense coefficient cells, per group; not a total-memory limit.{p_end}
{phang}
{bf:tol(#)} Default 1e-8; positive and at most 1e-5. LP convergence and witness checks use stated tolerance; witness residual threshold 10*tol. Do not inflate it to hide infeasibility.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
Minimize lower costs and maximize upper costs over the allocation polytope with band margins. Nonnegative masses imply outward containment on the event that inputs contain truth. For 95% joint coverage, 97.5% margin and 97.5% cost families suffice by the union bound, without independence between families. For policy difference use simultaneous bands for that difference or valid outward difference bands.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Joint margin and cost bands}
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
{cmd:tempfile base counts m cb}{p_end}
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
{cmd:gen double k=50}{p_end}
{p 8 8 2}
{cmd:gen double n=100}{p_end}
{p 8 8 2}
{cmd:save "`counts'"}{p_end}
{p 8 8 2}
{cmd:use "`base'", clear}{p_end}
{p 8 8 2}
{cmd:ecobounds infer loss, id(hhid) group(grp) state(state) weight(wt) ///}{p_end}
{p 8 8 2}
{cmd:    counts("`counts'") level(95)}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(22.695587146))<1e-6 & abs(r(upper)-(37.304412854))<1e-6}{p_end}
{p 8 8 2}
{cmd:clear}{p_end}
{p 8 8 2}
{cmd:set obs 200}{p_end}
{p 8 8 2}
{cmd:gen int cl=ceil(_n/2)}{p_end}
{p 8 8 2}
{cmd:gen byte state=mod(_n-1,2)}{p_end}
{p 8 8 2}
{cmd:gen byte grp=1}{p_end}
{p 8 8 2}
{cmd:gen double share=mod(cl+state,2)}{p_end}
{p 8 8 2}
{cmd:ecobounds clusterbands, group(grp) state(state) cluster(cl) ///}{p_end}
{p 8 8 2}
{cmd:    share(share) saving("`m'") level(97.5) replace}{p_end}
{p 8 8 2}
{cmd:use "`base'", clear}{p_end}
{p 8 8 2}
{cmd:expand 100}{p_end}
{p 8 8 2}
{cmd:bysort hhid state: gen int drawid=_n}{p_end}
{p 8 8 2}
{cmd:gen double drawcost=loss+cond(mod(drawid,2),1,-1)}{p_end}
{p 8 8 2}
{cmd:gen double span=2}{p_end}
{p 8 8 2}
{cmd:ecobounds costbands drawcost, id(hhid) state(state) draw(drawid) ///}{p_end}
{p 8 8 2}
{cmd:    range(span) saving("`cb'") level(97.5) replace}{p_end}
{p 8 8 2}
{cmd:use "`base'", clear}{p_end}
{p 8 8 2}
{cmd:merge 1:1 hhid state using "`cb'", assert(match) nogen}{p_end}
{p 8 8 2}
{cmd:ecobounds bandinfer cost_lower cost_upper, id(hhid) group(grp) ///}{p_end}
{p 8 8 2}
{cmd:    state(state) weight(wt) margins("`m'")}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(21.6999292992))<1e-6 & abs(r(upper)-(38.3000707008))<1e-6}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(lower)} Lower outer endpoint.{p_end}
{phang}
{bf:r(upper)} Upper outer endpoint.{p_end}
{phang}
{bf:r(residual)} Maximum feasibility residual.{p_end}
{phang}
{bf:r(N_hh)} Number of fixed roster units.{p_end}
{phang}
{bf:r(target)} Macro fixed_roster_user_supplied_joint_bands.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
No automatic confidence guarantee, no level() option, no generic survey or fitted-model inference. External bands must be simultaneous, compatible and aligned. Arbitrary joint input regions may be conservatively enlarged by rectangular bands.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Verify the stated keys, data ranges, option values, output paths and model assumptions. A nonzero return code is not an interval. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Hoeffding, W. 1963. Probability inequalities for sums of bounded random variables. Journal of the American Statistical Association 58:13-30. {browse "https://doi.org/10.1080/01621459.1963.10500830":DOI}.{p_end}
{pstd}
Clopper, C. J., and E. S. Pearson. 1934. The use of confidence or fiducial limits illustrated in the case of the binomial. Biometrika 26:404-413. {browse "https://doi.org/10.1093/biomet/26.4.404":DOI}.{p_end}
{pstd}
Imbens, G. W., and C. F. Manski. 2004. Confidence intervals for partially identified parameters. Econometrica 72:1845-1857. {browse "https://doi.org/10.1111/j.1468-0262.2004.00555.x":DOI}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_clusterbands}; {help ecobounds_costbands}; {help ecobounds_infer}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
