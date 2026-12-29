{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_gap" "help ecobounds_gap"}{...}
{vieweralsosee "ecobounds_gapproj" "help ecobounds_gapproj"}{...}
{vieweralsosee "ecobounds_gapbands" "help ecobounds_gapbands"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{viewerjumpto "Syntax" "ecobounds_gapinfer##syntax"}{...}
{viewerjumpto "Description" "ecobounds_gapinfer##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_gapinfer##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_gapinfer##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_gapinfer##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_gapinfer##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_gapinfer##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_gapinfer##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_gapinfer##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_gapinfer##references"}{...}
{viewerjumpto "Also see" "ecobounds_gapinfer##also_see"}{...}
{viewerjumpto "Author" "ecobounds_gapinfer##author"}{...}

{title:ecobounds gapinfer -- Binomial outer confidence projection}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds gapinfer, cp(#) cn(#) dp(#) dn(#)}{p_end}
{p 8 8 2}
{cmd:    k(#) n(#) delta(#) [level(#)]}{p_end}
{pstd}
The dispatch form and the direct ecobounds_gapinfer form are equivalent.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Projects an exact binomial confidence interval for pooled fallback probability into the vulnerability gap. Fixed mass and fixed delta assumptions as in gap.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
Scalar positive clean masses, nonnegative dirty masses, integer successes k and positive integer n, k<=n. IID Bernoulli observations of pooled clean-main fallback rate from the same target. Known masses and delta; sample size is distinct from mass.{p_end}

{marker options}{...}
{title:Options}

{phang}
{bf:cp(#)} Positive clean-main mass in P.{p_end}
{phang}
{bf:cn(#)} Positive clean-main mass in N.{p_end}
{phang}
{bf:dp(#)} Nonnegative dirty-main mass in P.{p_end}
{phang}
{bf:dn(#)} Nonnegative dirty-main mass in N.{p_end}
{phang}
{bf:k(#)} Integer pooled fallback successes.{p_end}
{phang}
{bf:n(#)} Positive integer IID sample size.{p_end}
{phang}
{bf:delta(#)} Fixed maximum difference in group-specific fallback rates, in [0,1].{p_end}
{phang}
{bf:level(#)} Confidence level in percent, strictly between 0 and 100; default 95.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
Equal-tailed Clopper-Pearson interval for pooled rate t. Project over t in that interval and all feasible group fallback-rate pairs, exploiting piecewise-linear extrema. Plug-in uses t=k/n. Whole identified-set coverage at least nominal level under the stated assumptions.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Binomial projection of the gap}
{p 8 8 2}
{cmd:version 17.0}{p_end}
{p 8 8 2}
{cmd:set more off}{p_end}
{p 8 8 2}
{cmd:set varabbrev off}{p_end}
{p 8 8 2}
{cmd:clear}{p_end}
{p 8 8 2}
{cmd:set obs 1}{p_end}
{p 8 8 2}
{cmd:ecobounds gapinfer, cp(600) cn(400) dp(200) dn(50) k(15) n(100) delta(.1)}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(0.0228739583126))<1e-6 & ///}{p_end}
{p 8 8 2}
{cmd:    abs(r(upper)-(0.210214668661))<1e-6}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(lower)} Lower outer gap endpoint.{p_end}
{phang}
{bf:r(upper)} Upper outer gap endpoint.{p_end}
{phang}
{bf:r(plugin_lower)} Lower gap conditional on k/n.{p_end}
{phang}
{bf:r(plugin_upper)} Upper gap conditional on k/n.{p_end}
{phang}
{bf:r(rate_lower)} CP lower pooled rate.{p_end}
{phang}
{bf:r(rate_upper)} CP upper pooled rate.{p_end}
{phang}
{bf:r(level)} Requested confidence level.{p_end}
{phang}
{bf:r(method)} Macro CP_projection_fixed_masses.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
No estimated clean or dirty masses, survey weights, cluster dependence or uncertainty in delta. Outer interval, not a causal-effect CI.{p_end}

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
{help ecobounds}; {help ecobounds_gap}; {help ecobounds_gapproj}; {help ecobounds_gapbands}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
