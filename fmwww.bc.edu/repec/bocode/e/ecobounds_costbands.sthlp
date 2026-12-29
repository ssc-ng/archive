{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_clusterbands" "help ecobounds_clusterbands"}{...}
{vieweralsosee "ecobounds_bandinfer" "help ecobounds_bandinfer"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{vieweralsosee "ecobounds_examples" "help ecobounds_examples"}{...}
{viewerjumpto "Syntax" "ecobounds_costbands##syntax"}{...}
{viewerjumpto "Description" "ecobounds_costbands##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_costbands##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_costbands##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_costbands##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_costbands##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_costbands##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_costbands##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_costbands##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_costbands##references"}{...}
{viewerjumpto "Also see" "ecobounds_costbands##also_see"}{...}
{viewerjumpto "Author" "ecobounds_costbands##author"}{...}

{title:ecobounds costbands -- Simultaneous bounded mean cost bands}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds costbands cost_draw, id(varname) state(varname)}{p_end}
{p 8 8 2}
{cmd:    draw(varname) range(varname) saving(filename)}{p_end}
{p 8 8 2}
{cmd:    [level(#) replace]}{p_end}
{pstd}
The dispatch form and the direct ecobounds_costbands form are equivalent.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Builds simultaneous Hoeffding bands for expected edge costs from bounded independent draws. Saves a keyed cost band file; does not fit a demand model.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
Unique ID-state-draw key, numeric outcome, numeric known range width constant within each edge, nonnegative. Draws independent within edge with common edge expected cost, supported by externally known finite range width. Dependence across edges allowed. Distinct variable roles.{p_end}

{marker options}{...}
{title:Options}

{phang}
{bf:id(varname)} Numeric unit identifier. The ID-state-draw combination, not the ID-state pair, must uniquely identify observations.{p_end}
{phang}
{bf:state(varname)} Numeric state identifier. No group variable or rectangular state grid is required for band construction; align the resulting edges with the allocation roster before projection.{p_end}
{phang}
{bf:draw(varname)} Numeric draw identifier within each ID-state pair.{p_end}
{phang}
{bf:range(varname)} Known ex ante upper minus lower support width; observed range is checked but does not establish a bound.{p_end}
{phang}
{bf:saving(filename)} Output DTA retaining the specified ID and state key names, plus cost_lower, cost_upper, center, radius and ndraws. Do not name either key after these output variables.{p_end}
{phang}
{bf:level(#)} Confidence level in percent, strictly between 0 and 100; default 95.{p_end}
{phang}
{bf:replace} Overwrite output DTA.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
For J edges, n_e draws, width R_e: radius_e=R_e*sqrt(ln(2J/alpha)/(2*n_e)). Center=sample edge mean. Band=center +/- radius; no automatic clipping to population support. Bonferroni controls joint failure across edges.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Simulated cost bands}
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
{cmd:gen double loss=10*hhid*(1+2*state)}{p_end}
{p 8 8 2}
{cmd:expand 100}{p_end}
{p 8 8 2}
{cmd:bysort hhid state: gen int drawid=_n}{p_end}
{p 8 8 2}
{cmd:gen double drawcost=loss+cond(mod(drawid,2),1,-1)}{p_end}
{p 8 8 2}
{cmd:gen double span=2}{p_end}
{p 8 8 2}
{cmd:tempfile cb}{p_end}
{p 8 8 2}
{cmd:ecobounds costbands drawcost, id(hhid) state(state) draw(drawid) ///}{p_end}
{p 8 8 2}
{cmd:    range(span) saving("`cb'") level(97.5) replace}{p_end}
{p 8 8 2}
{cmd:assert r(events)==4}{p_end}
{p 8 8 2}
{cmd:use "`cb'", clear}{p_end}
{p 8 8 2}
{cmd:assert _N==4}{p_end}
{p 8 8 2}
{cmd:assert ndraws==100}{p_end}
{p 8 8 2}
{cmd:assert abs(radius-2*sqrt(ln(320)/200))<1e-10}{p_end}
{p 8 8 2}
{cmd:assert abs(center-10*hhid*(1+2*state))<1e-10}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(events)} Number of distinct ID-state edges.{p_end}
{phang}
{bf:r(level)} Requested level.{p_end}
{phang}
{bf:r(method)} Macro bounded_independent_draw_Hoeffding.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
Observed range cannot establish a valid population support width. No model-based bootstrap, estimated coefficient confidence interval, or arbitrary dependent draws within an edge. Use joint error allocation with marginal bands.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Verify the stated keys, data ranges, option values, output paths and model assumptions. A nonzero return code is not an interval. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Hoeffding, W. 1963. Probability inequalities for sums of bounded random variables. Journal of the American Statistical Association 58:13-30. {browse "https://doi.org/10.1080/01621459.1963.10500830":DOI}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_clusterbands}; {help ecobounds_bandinfer}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
