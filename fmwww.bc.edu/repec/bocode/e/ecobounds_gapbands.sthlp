{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_gap" "help ecobounds_gap"}{...}
{vieweralsosee "ecobounds_gapproj" "help ecobounds_gapproj"}{...}
{vieweralsosee "ecobounds_clusterbands" "help ecobounds_clusterbands"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{viewerjumpto "Syntax" "ecobounds_gapbands##syntax"}{...}
{viewerjumpto "Description" "ecobounds_gapbands##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_gapbands##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_gapbands##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_gapbands##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_gapbands##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_gapbands##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_gapbands##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_gapbands##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_gapbands##references"}{...}
{viewerjumpto "Also see" "ecobounds_gapbands##also_see"}{...}
{viewerjumpto "Author" "ecobounds_gapbands##author"}{...}

{title:ecobounds gapbands -- Fixed-weight cluster vulnerability bands}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds gapbands, parameter(varname) cluster(varname)}{p_end}
{p 8 8 2}
{cmd:    share(varname) weight(varname) delta(#) [level(#)]}{p_end}
{pstd}
The dispatch form and the direct ecobounds_gapbands form are equivalent.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Constructs four simultaneous fixed-weight Hoeffding bands, then projects them using gapproj.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
One row per parameter-cluster; all four numeric parameter codes required: 1=p, 2=dP, 3=dN, 4=t (definitions in gapproj). Numeric unique parameter-cluster pairs, shares in [0,1] and positive fixed weight. Independent bounded clusters within each parameter; dependence between parameters allowed.{p_end}

{marker options}{...}
{title:Options}

{phang}
{bf:parameter(varname)} Integer code 1, 2, 3 or 4.{p_end}
{phang}
{bf:cluster(varname)} Numeric cluster identifier within parameter.{p_end}
{phang}
{bf:share(varname)} Bounded contribution for parameter.{p_end}
{phang}
{bf:weight(varname)} Required positive fixed cluster weight; normalized separately per parameter.{p_end}
{phang}
{bf:delta(#)} Fixed maximum difference in group-specific fallback rates, in [0,1].{p_end}
{phang}
{bf:level(#)} Confidence level in percent, strictly between 0 and 100; default 95.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
Weighted center, radius=sqrt(sum(omega_j^2)*ln(8/alpha)/2) in each of four families; clip bands to [0,1]. Project via gapproj. Weight normalizations are parameter-specific; fixed-weight expectations, not generic ratios of random totals.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Cluster-based gap projection}
{p 8 8 2}
{cmd:version 17.0}{p_end}
{p 8 8 2}
{cmd:set more off}{p_end}
{p 8 8 2}
{cmd:set varabbrev off}{p_end}
{p 8 8 2}
{cmd:clear}{p_end}
{p 8 8 2}
{cmd:set obs 400}{p_end}
{p 8 8 2}
{cmd:gen byte param=ceil(_n/100)}{p_end}
{p 8 8 2}
{cmd:gen int cl=mod(_n-1,100)+1}{p_end}
{p 8 8 2}
{cmd:gen double share=cond(param==1,.6,cond(param==2,.25, ///}{p_end}
{p 8 8 2}
{cmd:    cond(param==3,50/450,.15)))}{p_end}
{p 8 8 2}
{cmd:gen double wt=1}{p_end}
{p 8 8 2}
{cmd:ecobounds gapbands, parameter(param) cluster(cl) share(share) ///}{p_end}
{p 8 8 2}
{cmd:    weight(wt) delta(.1) level(95)}{p_end}
{p 8 8 2}
{cmd:assert !missing(r(lower),r(upper)) & ///}{p_end}
{p 8 8 2}
{cmd:    r(lower)<=.0347222222223 & r(upper)>=.2013888888888}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(bands)} 4 x 4 matrix; rows p, dp, dn, t; columns center, radius, lower, upper.{p_end}
{phang}
{bf:r(lower)} Lower outer gap.{p_end}
{phang}
{bf:r(upper)} Upper outer gap.{p_end}
{phang}
{bf:r(level)} Requested confidence level.{p_end}
{phang}
{bf:r(method)} Macro fixed_weight_independent_cluster_hoeffding.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
No general svy inference, unknown transportability, random domain denominators or estimated weights. Do not infer independence from cluster labels alone.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Verify the stated keys, data ranges, option values, output paths and model assumptions. A nonzero return code is not an interval. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Hoeffding, W. 1963. Probability inequalities for sums of bounded random variables. Journal of the American Statistical Association 58:13-30. {browse "https://doi.org/10.1080/01621459.1963.10500830":DOI}.{p_end}
{pstd}
Tamer, E. 2010. Partial identification in econometrics. Annual Review of Economics 2:167-195. {browse "https://doi.org/10.1146/annurev.economics.050708.143401":DOI}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_gap}; {help ecobounds_gapproj}; {help ecobounds_clusterbands}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
