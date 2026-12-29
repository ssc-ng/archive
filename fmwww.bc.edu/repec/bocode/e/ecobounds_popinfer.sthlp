{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_infer" "help ecobounds_infer"}{...}
{vieweralsosee "ecobounds_bandinfer" "help ecobounds_bandinfer"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{vieweralsosee "ecobounds_examples" "help ecobounds_examples"}{...}
{viewerjumpto "Syntax" "ecobounds_popinfer##syntax"}{...}
{viewerjumpto "Description" "ecobounds_popinfer##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_popinfer##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_popinfer##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_popinfer##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_popinfer##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_popinfer##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_popinfer##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_popinfer##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_popinfer##references"}{...}
{viewerjumpto "Also see" "ecobounds_popinfer##also_see"}{...}
{viewerjumpto "Author" "ecobounds_popinfer##author"}{...}

{title:ecobounds popinfer -- Known finite-type population confidence projection}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds popinfer outcome [alternative], type(varname)}{p_end}
{p 8 8 2}
{cmd:    group(varname) state(varname) typecount(varname)}{p_end}
{p 8 8 2}
{cmd:    statecount(varname) ntotal(#) stotal(#)}{p_end}
{p 8 8 2}
{cmd:    [allowed(varname) level(#) maxcells(#) tol(#)]}{p_end}
{pstd}
The dispatch form and the direct ecobounds_popinfer form are equivalent.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Bounds population mean or common-coupling difference when type and unconditional group-state probabilities are estimated separately, and the finite type roster is known.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
One row per type-state; numeric unique type-state key, full rectangular state grid by group, global type, fixed group by type. Type count repeated across its states; state count repeated across all types in each group-state. All integer nonnegative; include zero-count categories. Distinct type and group-state counts must sum to externally verified sample sizes. Two IID categorical samples from same target population; dependence across samples is allowed under valid marginal laws.{p_end}

{marker options}{...}
{title:Options}

{phang}
{bf:type(varname)} Global known type identifier.{p_end}
{phang}
{bf:group(varname)} Numeric disjoint group; constant within each type.{p_end}
{phang}
{bf:state(varname)} Numeric state identifier; each group must have an explicit rectangular state grid.{p_end}
{phang}
{bf:typecount(varname)} Repeated type count; integer nonnegative.{p_end}
{phang}
{bf:statecount(varname)} Repeated unconditional group-state count; integer nonnegative.{p_end}
{phang}
{bf:ntotal(#)} Externally verified type sample size.{p_end}
{phang}
{bf:stotal(#)} Externally verified group-state sample size.{p_end}
{phang}
{bf:allowed(varname)} Optional binary support (0 or 1). Default all allowed. Retain forbidden rows; at least one allowed state per type.{p_end}
{phang}
{bf:level(#)} Confidence level in percent, strictly between 0 and 100; default 95.{p_end}
{phang}
{bf:maxcells(#)} Default 2000000; positive integer guard on the single population LP, not a per-group limit. With M distinct type and group-state margins and K allowed edges, the guard checks (5*M+1)*K; it is not a total-memory limit.{p_end}
{phang}
{bf:tol(#)} Default 1e-8; positive and at most 1e-5. The LP uses this tolerance and checks mass feasibility against 10*tol; no witness file is saved.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
Construct CP bands across all distinct type and group-state events, allocating alpha/J. Optimize over unconditional joint masses x_is>=0 with sum(x)=1, admissible support and row/column marginal intervals. No fixed roster weights. Two outcomes use the difference cost. The population LP uses a dense-cell guard and original mass residual checks.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Finite-type population inference}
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
{cmd:gen int tc=50}{p_end}
{p 8 8 2}
{cmd:gen int sc=50}{p_end}
{p 8 8 2}
{cmd:ecobounds popinfer loss, type(hhid) group(grp) state(state) ///}{p_end}
{p 8 8 2}
{cmd:    typecount(tc) statecount(sc) ntotal(100) stotal(100) level(95)}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(21.1768571762))<1e-6 & abs(r(upper)-(41.3719047064))<1e-6}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(lower)} Lower population outer endpoint.{p_end}
{phang}
{bf:r(upper)} Upper population outer endpoint.{p_end}
{phang}
{bf:r(residual)} Maximum mass feasibility residual.{p_end}
{phang}
{bf:r(level)} Requested confidence level.{p_end}
{phang}
{bf:r(cells)} Number of distinct type plus group-state events.{p_end}
{phang}
{bf:r(N_type_sample)} Type sample size.{p_end}
{phang}
{bf:r(N_state_sample)} Group-state sample size.{p_end}
{phang}
{bf:r(target)} Macro finite_type_population.{p_end}
{phang}
{bf:r(method)} Macro CP_Bonferroni_projection.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
No unknown types, estimated costs, conditional state samples substituted for unconditional counts, survey weights or complex survey inference. Sample alignment and finite support must be justified.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Verify the stated keys, data ranges, option values, output paths and model assumptions. A nonzero return code is not an interval. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Clopper, C. J., and E. S. Pearson. 1934. The use of confidence or fiducial limits illustrated in the case of the binomial. Biometrika 26:404-413. {browse "https://doi.org/10.1093/biomet/26.4.404":DOI}.{p_end}
{pstd}
Tamer, E. 2010. Partial identification in econometrics. Annual Review of Economics 2:167-195. {browse "https://doi.org/10.1146/annurev.economics.050708.143401":DOI}.{p_end}
{pstd}
Fan, Y., E. Guerre, and D. Zhu. 2017. Partial identification of functionals of the joint distribution of potential outcomes. Journal of Econometrics 197:42-59. {browse "https://doi.org/10.1016/j.jeconom.2016.10.005":DOI}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_infer}; {help ecobounds_bandinfer}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
