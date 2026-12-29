{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_gap" "help ecobounds_gap"}{...}
{vieweralsosee "ecobounds_gapinfer" "help ecobounds_gapinfer"}{...}
{vieweralsosee "ecobounds_gapbands" "help ecobounds_gapbands"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{viewerjumpto "Syntax" "ecobounds_gapproj##syntax"}{...}
{viewerjumpto "Description" "ecobounds_gapproj##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_gapproj##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_gapproj##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_gapproj##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_gapproj##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_gapproj##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_gapproj##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_gapproj##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_gapproj##references"}{...}
{viewerjumpto "Also see" "ecobounds_gapproj##also_see"}{...}
{viewerjumpto "Author" "ecobounds_gapproj##author"}{...}

{title:ecobounds gapproj -- External simultaneous bands for vulnerability}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds gapproj, plo(#) phi(#) dpl(#) dpu(#)}{p_end}
{p 8 8 2}
{cmd:    dnl(#) dnu(#) tlo(#) thi(#) delta(#)}{p_end}
{pstd}
The dispatch form and the direct ecobounds_gapproj form are equivalent.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Conservative outer projection of supplied bands for four vulnerability parameters; allows uncertain clean-group mixture share.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
Scalar lower/upper probabilities all in [0,1] and ordered. p=clean P/total clean; dP,dN are dirty-main shares within their corresponding full group; t pooled fallback among clean. Caller must justify simultaneous coverage, not just separate marginal intervals.{p_end}

{marker options}{...}
{title:Options}

{phang}
{bf:plo(#) phi(#)} Lower and upper clean share p of group P among all clean units.{p_end}
{phang}
{bf:dpl(#) dpu(#)} Lower and upper dirty-main share within P.{p_end}
{phang}
{bf:dnl(#) dnu(#)} Lower and upper dirty-main share within N.{p_end}
{phang}
{bf:tlo(#) thi(#)} Lower and upper pooled fallback probability among clean units.{p_end}
{phang}
{bf:delta(#)} Fixed maximum difference in group-specific fallback rates, in [0,1].{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
Use midpoint pbar and expand pooled t interval by delta*(phi-plo)/2 on each side, clipping to [0,1]; all originally compatible fallback pairs stay feasible. Choose opposing dirty-share corners for lower/upper gap and evaluate piecewise-linear endpoints and knots in t. Fixed p and dirty shares give exact projection over t; uncertain p may enlarge it. If pbar=0 or 1, return [-1,1].{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:External band projection}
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
{cmd:local dn=50/450}{p_end}
{p 8 8 2}
{cmd:ecobounds gapproj, plo(.6) phi(.6) dpl(.25) dpu(.25) ///}{p_end}
{p 8 8 2}
{cmd:    dnl(`dn') dnu(`dn') tlo(.15) thi(.15) delta(.1)}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(0.0347222222222))<1e-6 & ///}{p_end}
{p 8 8 2}
{cmd:    abs(r(upper)-(0.201388888889))<1e-6}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(lower)} Lower projected gap.{p_end}
{phang}
{bf:r(upper)} Upper projected gap.{p_end}
{phang}
{bf:r(expanded_tlo)} Lower expanded t interval.{p_end}
{phang}
{bf:r(expanded_thi)} Upper expanded t interval.{p_end}
{phang}
{bf:r(method)} Macro external_box_outer_projection.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
No level() or data design estimation. Coverage depends on supplied simultaneous bands; widening for uncertain p can be conservative. Does not verify that externally estimated ratios meet sampling assumptions.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Verify the stated keys, data ranges, option values, output paths and model assumptions. A nonzero return code is not an interval. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Tamer, E. 2010. Partial identification in econometrics. Annual Review of Economics 2:167-195. {browse "https://doi.org/10.1146/annurev.economics.050708.143401":DOI}.{p_end}
{pstd}
Imbens, G. W., and C. F. Manski. 2004. Confidence intervals for partially identified parameters. Econometrica 72:1845-1857. {browse "https://doi.org/10.1111/j.1468-0262.2004.00555.x":DOI}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_gap}; {help ecobounds_gapinfer}; {help ecobounds_gapbands}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
