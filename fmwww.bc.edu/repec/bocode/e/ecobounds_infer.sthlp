{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_popinfer" "help ecobounds_popinfer"}{...}
{vieweralsosee "ecobounds_bandinfer" "help ecobounds_bandinfer"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{vieweralsosee "ecobounds_examples" "help ecobounds_examples"}{...}
{viewerjumpto "Syntax" "ecobounds_infer##syntax"}{...}
{viewerjumpto "Description" "ecobounds_infer##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_infer##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_infer##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_infer##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_infer##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_infer##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_infer##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_infer##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_infer##references"}{...}
{viewerjumpto "Also see" "ecobounds_infer##also_see"}{...}
{viewerjumpto "Author" "ecobounds_infer##author"}{...}

{title:ecobounds infer -- Fixed-roster categorical confidence projection}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds infer outcome [alternative], id(varname) group(varname) state(varname) weight(varname)}{p_end}
{p 8 8 2}
{cmd:    counts(filename) [allowed(varname) level(#)}{p_end}
{p 8 8 2}
{cmd:    method(auto|binary|lp) maxcells(#) tol(#)]}{p_end}
{pstd}
The dispatch form and the direct ecobounds_infer form are equivalent.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Projects simultaneous Clopper-Pearson bands for unknown state shares through the fixed-roster allocation problem. With two outcomes, bounds first minus second under common coupling.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
Core long roster plus separate DTA counts file with same group-state keys, integer k and n, n>0 constant within group, sum(k)=n. Include every cell, even observed zero counts. Counts are IID categorical observations conditional on group; roster weights, costs and support are fixed and known. Target definitions must match.{p_end}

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
{bf:counts(filename)} DTA count table with group/state, k and n. Do not substitute weighted survey totals for IID counts.{p_end}
{phang}
{bf:level(#)} Confidence level in percent, strictly between 0 and 100; default 95.{p_end}
{phang}
{bf:method(auto|binary|lp)} Default auto. Binary sorting for groups with two states; LP otherwise. Explicit binary requires two states; LP uses reduced binary formulation for two states.{p_end}
{phang}
{bf:maxcells(#)} Default 2000000; positive integer guard on dense coefficient cells, per group; not a total-memory limit.{p_end}
{phang}
{bf:tol(#)} Default 1e-8; positive and at most 1e-5. LP convergence and witness checks use stated tolerance; witness residual threshold 10*tol. Do not inflate it to hide infeasibility.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
There are J group-state cells. With alpha=1-level/100, each two-sided Clopper-Pearson interval allocates alpha/J error; tails alpha/(2J). Union bound guarantees simultaneous inclusion under marginal binomial laws. Project through the feasible roster. Plug-in exact observed shares may be infeasible; the outer interval can still succeed, returning missing plug-in values and a nonzero plugin_rc.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Fixed-roster inference}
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
{bf:r(plugin_lower)} Lower endpoint with exact empirical shares, if solved.{p_end}
{phang}
{bf:r(plugin_upper)} Upper endpoint with exact empirical shares, if solved.{p_end}
{phang}
{bf:r(plugin_rc)} 0 on plug-in success; otherwise its return code.{p_end}
{phang}
{bf:r(level)} Requested percent confidence level.{p_end}
{phang}
{bf:r(cells)} Number of count cells J.{p_end}
{phang}
{bf:r(target)} Macro fixed_roster.{p_end}
{phang}
{bf:r(method)} Macro CP_Bonferroni_projection.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
Whole-set outer coverage conditional on known roster, support and costs, not a pointwise shortest confidence interval. Not general survey or estimated-cost inference. No automatic uncertainty about groups or weights.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Verify the stated keys, data ranges, option values, output paths and model assumptions. A nonzero return code is not an interval. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Clopper, C. J., and E. S. Pearson. 1934. The use of confidence or fiducial limits illustrated in the case of the binomial. Biometrika 26:404-413. {browse "https://doi.org/10.1093/biomet/26.4.404":DOI}.{p_end}
{pstd}
Imbens, G. W., and C. F. Manski. 2004. Confidence intervals for partially identified parameters. Econometrica 72:1845-1857. {browse "https://doi.org/10.1111/j.1468-0262.2004.00555.x":DOI}.{p_end}
{pstd}
Tamer, E. 2010. Partial identification in econometrics. Annual Review of Economics 2:167-195. {browse "https://doi.org/10.1146/annurev.economics.050708.143401":DOI}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_popinfer}; {help ecobounds_bandinfer}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
