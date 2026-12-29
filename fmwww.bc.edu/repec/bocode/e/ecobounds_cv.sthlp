{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{vieweralsosee "ecobounds_examples" "help ecobounds_examples"}{...}
{viewerjumpto "Syntax" "ecobounds_cv##syntax"}{...}
{viewerjumpto "Description" "ecobounds_cv##description"}{...}
{viewerjumpto "Data requirements" "ecobounds_cv##data_requirements"}{...}
{viewerjumpto "Options" "ecobounds_cv##options"}{...}
{viewerjumpto "Methods and formulas" "ecobounds_cv##methods_and_formulas"}{...}
{viewerjumpto "Examples" "ecobounds_cv##examples"}{...}
{viewerjumpto "Stored results" "ecobounds_cv##stored_results"}{...}
{viewerjumpto "Limitations" "ecobounds_cv##limitations"}{...}
{viewerjumpto "Troubleshooting" "ecobounds_cv##troubleshooting"}{...}
{viewerjumpto "References" "ecobounds_cv##references"}{...}
{viewerjumpto "Also see" "ecobounds_cv##also_see"}{...}
{viewerjumpto "Author" "ecobounds_cv##author"}{...}

{title:ecobounds_cv -- Stylized compensating-variation loss}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker syntax}{...}
{title:Syntax}

{p 8 8 2}
{cmd:ecobounds_cv [if] [in], budget(varname) alpha(varname)}{p_end}
{p 8 8 2}
{cmd:    p0(varname) pclean(varname) pdirty(varname) cap(varname)}{p_end}
{p 8 8 2}
{cmd:    generate(newvar)}{p_end}
{pstd}
This is a standalone command; do not use ecobounds cv.{p_end}

{marker description}{...}
{title:Description}

{pstd}
Generates compensating variation for a stylized Cobb-Douglas composite-good and energy-service model with a bounded clean technology. Positive means a welfare loss; negative means gain.{p_end}

{marker data_requirements}{...}
{title:Data requirements}

{pstd}
One row per target observation (e.g. unit-state). Positive finite baseline budget and prices, alpha strictly between 0 and 1, cap>=0 finite, new output variable. Common energy-service quantity units and monetary reference period. if/in supported; observations outside selection have missing generated value.{p_end}

{marker options}{...}
{title:Options}

{phang}
{bf:budget(varname)} Baseline consumption budget B.{p_end}
{phang}
{bf:alpha(varname)} Energy expenditure share in (0,1).{p_end}
{phang}
{bf:p0(varname)} Baseline energy-service unit price.{p_end}
{phang}
{bf:pclean(varname)} Post-policy clean energy-service price.{p_end}
{phang}
{bf:pdirty(varname)} Post-policy dirty energy-service price.{p_end}
{phang}
{bf:cap(varname)} Maximum clean-service quantity.{p_end}
{phang}
{bf:generate(newvar)} New variable for CV loss; cannot overwrite.{p_end}

{marker methods_and_formulas}{...}
{title:Methods and formulas}

{pstd}
Utility x^(1-alpha)*(qclean+qdirty)^alpha, composite price 1; perfect substitution in energy services. At price p, expenditure e(p)=B*(p/p0)^alpha; optimal Hicksian quantity q(p)=alpha*e(p)/p. If pclean>=pdirty use e(pdirty). Otherwise: cap>=q(pclean) gives e(pclean); cap<=q(pdirty) gives e(pdirty)-(pdirty-pclean)*cap; between thresholds use (1-alpha)*B*(alpha*B/(p0*cap))^(alpha/(1-alpha))+pclean*cap. Subtract B. The middle expression is only evaluated for positive intermediate cap.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Compensating variation}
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
{cmd:gen double budget=100*hhid}{p_end}
{p 8 8 2}
{cmd:gen double alpha=.2}{p_end}
{p 8 8 2}
{cmd:gen double p0=1}{p_end}
{p 8 8 2}
{cmd:gen double pclean=1+state}{p_end}
{p 8 8 2}
{cmd:gen double pdirty=pclean}{p_end}
{p 8 8 2}
{cmd:gen double cap=1000}{p_end}
{p 8 8 2}
{cmd:ecobounds_cv, budget(budget) alpha(alpha) p0(p0) ///}{p_end}
{p 8 8 2}
{cmd:    pclean(pclean) pdirty(pdirty) cap(cap) generate(loss)}{p_end}
{p 8 8 2}
{cmd:assert abs(loss-budget*((1+state)^.2-1))<1e-8}{p_end}
{p 8 8 2}
{cmd:ecobounds solve loss, id(hhid) group(grp) state(state) weight(wt) unrestricted}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(0))<1e-6 & abs(r(upper)-(22.3047532496))<1e-6}{p_end}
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
{cmd:ecobounds solve loss, id(hhid) group(grp) state(state) weight(wt) ///}{p_end}
{p 8 8 2}
{cmd:    margins("`m'")}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-(7.43491774985))<1e-6 & abs(r(upper)-(14.8698354997))<1e-6}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker stored_results}{...}
{title:Stored results}

{phang}
{bf:r(N)} Number of selected observations processed.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
Not fitted demand, no elasticities estimated, no policy-price calibration, no heterogeneous service quality, capital cost or general equilibrium. User supplies input prices, shares, budgets and capacity. The generated loss may then be used by solve or compare.{p_end}

{marker troubleshooting}{...}
{title:Troubleshooting}

{pstd}
Verify the stated keys, data ranges, option values, output paths and model assumptions. A nonzero return code is not an interval. See {help ecobounds_troubleshooting}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Manski, C. F. 2003. Partial Identification of Probability Distributions. Springer. {browse "https://doi.org/10.1007/b97478":DOI}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds}; {help ecobounds_methods}; {help ecobounds_methods}; {help ecobounds_examples}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
