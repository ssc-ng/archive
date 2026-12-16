{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{vieweralsosee "xtvoldiag" "help xtvoldiag"}{...}
{title:Title}

{phang}
{bf:xtvolgraph} {hline 2} Graphs after panel volatility models


{title:Syntax}

{p 8 16 2}
{cmd:xtvolgraph} [{it:type}] [{cmd:,} {it:options} {it:twoway_options}]

{synoptset 14 tabbed}{...}
{synopthdr:type}
{synoptline}
{synopt:{opt volatility}}conditional standard deviation of each panel over time (default){p_end}
{synopt:{opt nic}}news impact curve with a delta-method confidence band{p_end}
{synopt:{opt qq}}Q-Q plot of standardized residuals against the normal or fitted Student t{p_end}
{synopt:{opt hist}}histogram of standardized residuals with a normal density{p_end}
{synopt:{opt acf}}average autocorrelations of z across panels{p_end}
{synopt:{opt acf2}}average autocorrelations of z^2 across panels{p_end}
{synopt:{opt coef}}unit estimates of a parameter with the mean-group estimate (after {cmd:mg}){p_end}
{synopt:{opt decay}}decay of a volatility shock and the half-life{p_end}
{synopt:{opt var}}returns, VaR forecasts and exceedances by panel{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:xtvolgraph} draws the standard graphs used to present and check panel volatility models.
The news impact curve (Engle and Ng 1993) traces h(t) against the lagged shock with all other inputs at their sample
averages; its confidence band uses the delta method and {cmd:e(V)}, so it reflects robust, Driscoll-Kraay or
bootstrap standard errors when those were requested. For realized GARCH the curve runs through the leverage
function of the measurement equation. The decay graph shows the share of an initial variance response left
after k periods: persistence^(k-1) for short-memory models and the hyperbolic FIGARCH impulse response for
{cmd:figarch}.


{title:Options}

{phang}{opt units(numlist)} restricts {cmd:volatility}, {cmd:hist}, {cmd:qq}, {cmd:acf}, {cmd:acf2} and {cmd:var} to these panel identifiers.{p_end}
{phang}{opt range(#)} shock range of the news impact curve in average-s.d. units; default 4. {opt ngrid(#)} grid points; default 101.{p_end}
{phang}{opt lags(#)} ACF lags; default 20. {opt horizon(#)} decay horizon; default 50.{p_end}
{phang}{opt param(name)} parameter for {cmd:coef}, e.g. {cmd:Variance:alpha1}; default the GARCH coefficient.{p_end}
{phang}{opth var(varname)} and {opth return(varname)} VaR forecasts and returns for {cmd:var}.{p_end}
{phang}{opt level(#)} confidence level for bands.{p_end}
{phang}{opt name()}, {opt saving()} and other {it:twoway_options} are passed to the graph.{p_end}


{title:Examples}

{phang2}{cmd:. xtvolgjr r, vfe vce(dk)}{p_end}
{phang2}{cmd:. xtvolgraph nic}{p_end}
{phang2}{cmd:. xtvolgraph volatility, units(1 2 3 4)}{p_end}
{phang2}{cmd:. xtvolgraph qq}{p_end}
{phang2}{cmd:. xtvolgraph acf2, lags(30)}{p_end}
{phang2}{cmd:. xtvolmg r, vmodel(gjr)}{p_end}
{phang2}{cmd:. xtvolgraph coef, param(Variance:gamma)}{p_end}
{phang2}{cmd:. xtvolfcast h1, holdout(250) var(v5)}{p_end}
{phang2}{cmd:. xtvolgraph var, var(v5) return(r) units(3)}{p_end}


{title:References}

{phang}Engle, R. F., and V. K. Ng. 1993. Measuring and testing the impact of news on volatility. {it:Journal of Finance} 48: 1749-1778.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
