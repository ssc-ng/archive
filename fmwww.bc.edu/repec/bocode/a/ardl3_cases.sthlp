{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_bounds" "help ardl3_bounds"}{...}
{vieweralsosee "ardl3_longrun" "help ardl3_longrun"}{...}
{vieweralsosee "ardl3_lags" "help ardl3_lags"}{...}
{vieweralsosee "ardl3_order" "help ardl3_order"}{...}
{vieweralsosee "ardl3_power" "help ardl3_power"}{...}
{vieweralsosee "ardl3_cv" "help ardl3_cv"}{...}
{vieweralsosee "ardl3_simulate" "help ardl3_simulate"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3_cases##syntax"}{...}
{viewerjumpto "Description" "ardl3_cases##description"}{...}
{viewerjumpto "Remarks" "ardl3_cases##remarks"}{...}
{viewerjumpto "Examples" "ardl3_cases##examples"}{...}
{viewerjumpto "Stored results" "ardl3_cases##stored"}{...}
{viewerjumpto "References" "ardl3_cases##references"}{...}
{viewerjumpto "Also see" "ardl3_cases##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 cases} {hline 2}}Several deterministic cases side by side{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {bf:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 cases} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{opt c:ases(numlist)}}cases to show; default {cmd:2 3 4}{p_end}
{synopt:{opt r:eps(#)}}draws for the critical values; default 20000{p_end}
{synopt:{opt val:ue(#)}}value of the slope to test with one regressor; default 1{p_end}
{synopt:{opt noprop:ortion}}leave that test out{p_end}
{synopt:{opt exp:ort(filename)}}save the table as {it:.docx} (Stata 15 or later) or {it:.tex}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}

{marker description}{...}
{title:Description}

{pstd}
Refits the model with the same lag orders in each case and prints two panels, as Tables 8 and 9 of Stewart (2025): the three tests with their 5% bounds and the test on the long-run coefficients; then the adjustment coefficient, the long-run intercept or trend, and the slopes with t-ratios.{p_end}

{pstd}
With one regressor, the last line tests whether the slope equals {opt value()}: with 1, this is the proportionality of the law of one price or purchasing power parity.{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
{it:not with x} means that the three tests reject but the regressors alone are not significant in the long run, only the intercept (case 2) or the trend (case 4). The LaTeX table needs the package {it:booktabs}.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2)}{p_end}
{phang2}{cmd:. ardl3 cases, seed(1)}{p_end}
{phang2}{cmd:. ardl3 cases, cases(3 5) seed(1)}{p_end}
{phang2}{cmd:. ardl3 cases, seed(1) export(table1.docx)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(tests)}}one row per case: statistics, bounds, verdicts (1 rejects, 0 no, 2 between), F-theta and p-values, decision code{p_end}
{synopt:{cmd:r(longrun)}}one row per case: coefficients and t-ratios{p_end}

{pstd}{ul:Macros}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(cases)}}cases shown{p_end}

{marker references}{...}
{title:References}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
