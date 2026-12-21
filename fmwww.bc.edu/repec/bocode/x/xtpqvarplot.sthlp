{smcl}
{* *! version 1.3.0  20dec2026}{...}
{vieweralsosee "xtpqvar" "help xtpqvar"}{...}
{vieweralsosee "xtpqvar methods" "help xtpqvar_methods"}{...}
{viewerjumpto "Syntax" "xtpqvarplot##syntax"}{...}
{viewerjumpto "Plot types" "xtpqvarplot##types"}{...}
{viewerjumpto "Options" "xtpqvarplot##options"}{...}
{viewerjumpto "Examples" "xtpqvarplot##examples"}{...}
{viewerjumpto "Author" "xtpqvarplot##author"}{...}
{viewerjumpto "Also see" "xtpqvarplot##alsosee"}{...}
{title:Title}

{phang}
{bf:xtpqvarplot} {hline 2} Graphs after {helpb xtpqvar}

{pstd}{it:Pages:} {help xtpqvar:overview} {c |} {help xtpqvar_methods:methods} {c |} {bf:graphs}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:xtpqvarplot} [{it:types}] [{cmd:,} {it:options}]

{pstd}
{it:types} is one or more of {cmd:irf}, {cmd:units}, {cmd:coef}, {cmd:fan}, {cmd:heterog}, or {cmd:all}.
Default: {cmd:irf} after {cmd:xtpqvar irf}, {cmd:coef} otherwise.
{cmd:xtpqvar plot} is a synonym.


{marker types}{...}
{title:Plot types}

{phang}{cmd:irf}: the group (or single-unit, or pooled or two-way FE) quantile impulse
response of each variable, with the confidence band and, for unit-by-unit
estimators, the {c 177}1 s.d. dispersion across units.{p_end}
{phang}{cmd:units}: every unit's response in grey with the group response on
top ({cmd:mg}, {cmd:mdg} and {cmd:cce}).{p_end}
{phang}{cmd:coef}: the coefficients of one equation across the estimated
quantiles, with confidence bands; needs two or more quantiles.{p_end}
{phang}{cmd:fan}: after {cmd:xtpqvar forecast}, the forecast path at the chosen
quantiles or stress scenario with its delta-method band and, with
{opt density}, the 5-95, 10-90 and 25-75 percent ranges and the median of the
simulated forecast distribution (as in Chavleishvili and Manganelli 2024).{p_end}
{phang}{cmd:heterog}: after {cmd:xtpqvar heterog}, two panels: the
second-stage coefficients with robust 95% intervals (horizontal bars), and
each unit's cumulative response ranked from most negative to most positive,
with the cross-unit mean as a line (the regression of Beutel et al. 2025,
Sec. 2.2, drawn).{p_end}
{phang}{cmd:irf} also draws local-projection responses ({cmd:xtpqvar irf, lp}).{p_end}
{phang}{cmd:all}: every type available for the results in memory.{p_end}


{marker options}{...}
{title:Options}

{synoptset 22 tabbed}{...}
{synopt:{opt r:esponse(varlist)}}responses to draw; default all{p_end}
{synopt:{opt eq:uation(varname)}}equation for {cmd:coef}; default the first variable{p_end}
{synopt:{opt coef(names)}}coefficients for {cmd:coef}, e.g. {cmd:L1_x _cons}{p_end}
{synopt:{opt nodisp:ersion}}omit the dispersion band{p_end}
{synopt:{opt noband:s}}omit the confidence band{p_end}
{synopt:{opt name(stub)}}graph names {it:stub}{cmd:_}{it:type}; default {cmd:xtpqvar}{p_end}
{synopt:{opt exp:ort(file)}}save each graph as {it:file}{cmd:_}{it:type}.png (or the extension given){p_end}
{synopt:{opt ti:tle(string)}}overall title{p_end}
{synoptline}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xtpqvar estimate x y, quantiles(0.1 0.25 0.5 0.75 0.9)}{p_end}
{phang2}{cmd:. xtpqvarplot coef, equation(y)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(12)}{p_end}
{phang2}{cmd:. xtpqvarplot irf units, response(y)}{p_end}
{phang2}{cmd:. xtpqvarplot all, equation(y) export(figures/qvar.png)}{p_end}
{phang2}{cmd:. matrix S = J(4, 1, 0.9), J(4, 1, 0.1)}{p_end}
{phang2}{cmd:. xtpqvar forecast, unit(2) horizon(10) scenario(S) density seed(1)}{p_end}
{phang2}{cmd:. xtpqvarplot fan, title("Stress test, unit 2")}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(x) theta(0.5 0.1) horizon(8)}{p_end}
{phang2}{cmd:. xtpqvar heterog size openness, response(y) horizon(3)}{p_end}
{phang2}{cmd:. xtpqvarplot heterog, export(figures/het.png)}{p_end}


{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}Package: {helpb xtpqvar}, {help xtpqvar_methods:xtpqvar methods}{p_end}
