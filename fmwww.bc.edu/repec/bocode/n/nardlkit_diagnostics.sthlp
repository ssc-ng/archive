{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
{vieweralsosee "nardlkit_tools" "help nardlkit_tools"}{...}
{vieweralsosee "nardlkit_innov" "help nardlkit_innov"}{...}
{vieweralsosee "nardlkit_protocol" "help nardlkit_protocol"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_diagnostics##syntax"}{...}
{viewerjumpto "Description" "nardlkit_diagnostics##description"}{...}
{viewerjumpto "Examples" "nardlkit_diagnostics##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_diagnostics##stored"}{...}
{viewerjumpto "References" "nardlkit_diagnostics##references"}{...}
{viewerjumpto "Also see" "nardlkit_diagnostics##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit diagnostics} {hline 2}}Residual diagnostics, comparison of models, critical values{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {bf:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit diagnostics} [{cmd:,} {opt lag:s(#)}]{p_end}
{p 8 16 2}{cmd:nardlkit compare, steps} [{opt exp:ort(filename)}]{p_end}
{p 8 16 2}{cmd:nardlkit compare} [{cmd:,} {opt not:wostep}]{p_end}
{p 8 16 2}{cmd:nardlkit lags} [{cmd:,} {opt top(#)}]{p_end}
{p 8 16 2}{cmd:nardlkit partial} [{cmd:,} {opth gen:erate(prefix)}]{p_end}
{p 8 16 2}{cmd:nardlkit cv, k(}{it:#}{cmd:)} {opt o:bs(#)} [{opt case(#)} {opt r:eps(#)} {opt seed(#)}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
{bf:diagnostics}: Breusch-Godfrey, ARCH, Breusch-Pagan-Godfrey, RESET, Jarque-Bera, and the CUSUM path against its 5% lines. After {opt twostep} it adds a Phillips-Perron statistic on the first-step residual.{p_end}

{pstd}
{bf:compare, steps}: one table with the one-step and the two-step estimates in neighboring columns, for the same sample, lags and variance: long-run coefficients, short-run dynamics, fit, and p-values of the symmetry and residual tests. The rows follow Tables 13 and 14 of Cho, Greenwood-Nimmo, and Shin (2026), who print the two-step results there and compare the two procedures through their multipliers (Figures 1 and 2; see {cmd:nardlkitplot steps}). {opt export()} saves the table as {cmd:.docx} (Stata 15 or later) or {cmd:.tex} (needs the LaTeX package booktabs). Option {opt compare} of {cmd:nardlkit} shows the same table after estimation. Cases 3 and 5 only.{p_end}

{pstd}
{bf:compare} without {opt steps}: the four combinations of long-run and short-run symmetry (Shin, Yu, and Greenwood-Nimmo 2014, eqs. 9.10 and 9.14-9.16) next to the two-step estimator.{p_end}

{pstd}
{bf:lags}: the best lag orders of the search. It needs a model fitted without {opt lags()}.{p_end}

{pstd}
{bf:partial}: creates the partial sums; default prefix {cmd:ps_}.{p_end}

{pstd}
{bf:cv}: critical values of F and t for {it:k} regressors, the given sample size and case.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit diagnostics}{p_end}
{phang2}{cmd:. nardlkit compare, steps export(table1.docx)}{p_end}
{phang2}{cmd:. nardlkit compare}{p_end}
{phang2}{cmd:. nardlkit lags, top(3)}{p_end}
{phang2}{cmd:. nardlkit cv, k(2) obs(100) case(2) seed(1)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Results}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(tests), r(cusum)}}{cmd:diagnostics}{p_end}
{synopt:{cmd:r(longrun), r(shortrun), r(stats)}}{cmd:compare, steps}{p_end}
{synopt:{cmd:r(table)}}{cmd:compare}{p_end}
{synopt:{cmd:r(ic)}}{cmd:lags}{p_end}
{synopt:{cmd:r(pos), r(neg)}}{cmd:partial}: names of the variables{p_end}
{synopt:{cmd:r(cv)}}{cmd:cv}{p_end}

{marker references}{...}
{title:References}

{phang}Cho, J. S., M. Greenwood-Nimmo, and Y. Shin. 2026. Two-step nonlinear ARDL estimation: Theory and application. Working paper, March 2026.{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
