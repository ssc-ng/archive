{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_bounds" "help ardl3_bounds"}{...}
{vieweralsosee "ardl3_cases" "help ardl3_cases"}{...}
{vieweralsosee "ardl3_longrun" "help ardl3_longrun"}{...}
{vieweralsosee "ardl3_lags" "help ardl3_lags"}{...}
{vieweralsosee "ardl3_order" "help ardl3_order"}{...}
{vieweralsosee "ardl3_power" "help ardl3_power"}{...}
{vieweralsosee "ardl3_simulate" "help ardl3_simulate"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3_cv##syntax"}{...}
{viewerjumpto "Description" "ardl3_cv##description"}{...}
{viewerjumpto "Examples" "ardl3_cv##examples"}{...}
{viewerjumpto "Stored results" "ardl3_cv##stored"}{...}
{viewerjumpto "References" "ardl3_cv##references"}{...}
{viewerjumpto "Also see" "ardl3_cv##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 cv} {hline 2}}Critical values of the three tests{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {bf:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 cv,} {opt k(#)} {opt o:bs(#)} [{it:options}]{p_end}

{synoptset 30}{...}
{synopt:{opt k(#)}}number of regressors; required{p_end}
{synopt:{opt o:bs(#)}}sample size; required{p_end}
{synopt:{opt case(#)}}deterministic case; default 3{p_end}
{synopt:{opt lag:s(p q1 [q2 ...])}}include the short-run terms of these lag orders{p_end}
{synopt:{opt r:eps(#)}}draws; default 20000{p_end}
{synopt:{opt pub:lished}}print the published 5% values of Fx, cases 2 and 4, up to 12 regressors{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}

{marker description}{...}
{title:Description}

{pstd}
Simulates lower and upper critical values at 10, 5, 2.5 and 1% for the three tests. Without {opt lags()} the regression has no short-run terms, as Tables 2 and 3 of Stewart (2025); with them it matches the way Table 8 was made.{p_end}

{pstd}
With 20000 draws a simulated 5% value of Fx moves by about 0.05 between seeds. For a final table use {cmd:reps(100000)}.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 cv, k(1) obs(100) case(2) seed(1)}{p_end}
{phang2}{cmd:. ardl3 cv, k(1) obs(282) case(2) lags(1 1) seed(1)}{p_end}
{phang2}{cmd:. ardl3 cv, k(3) obs(100) case(4) published}{p_end}
{phang2}{cmd:. ardl3plot cv, k(3) case(4)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(cv)}}simulated values{p_end}
{synopt:{cmd:r(published)}}published values: T, lower, upper{p_end}

{marker references}{...}
{title:References}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
