{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_bounds" "help ardl3_bounds"}{...}
{vieweralsosee "ardl3_cases" "help ardl3_cases"}{...}
{vieweralsosee "ardl3_longrun" "help ardl3_longrun"}{...}
{vieweralsosee "ardl3_lags" "help ardl3_lags"}{...}
{vieweralsosee "ardl3_power" "help ardl3_power"}{...}
{vieweralsosee "ardl3_cv" "help ardl3_cv"}{...}
{vieweralsosee "ardl3_simulate" "help ardl3_simulate"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3_order##syntax"}{...}
{viewerjumpto "Description" "ardl3_order##description"}{...}
{viewerjumpto "Remarks" "ardl3_order##remarks"}{...}
{viewerjumpto "Examples" "ardl3_order##examples"}{...}
{viewerjumpto "Stored results" "ardl3_order##stored"}{...}
{viewerjumpto "References" "ardl3_order##references"}{...}
{viewerjumpto "Also see" "ardl3_order##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 order} {hline 2}}Orders of integration{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {bf:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 order} [{varlist}] {ifin} [{cmd:,} {opt maxl:ags(#)} {opt tr:end}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
Runs ADF, Phillips-Perron, DF-GLS and KPSS tests on the levels and on the first differences, the layout of Table 7 of Stewart (2025). Without {varlist}, it uses the variables and the sample of the last model.{p_end}

{pstd}
Lags of ADF and DF-GLS minimize the modified AIC, up to {opt maxlags()} (default 12(T/100)^(1/4)); {opt trend} adds a trend. KPSS uses a Bartlett window of 4(T/100)^(2/9).{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
ADF, PP and DF-GLS take the higher order as the null, KPSS the lower one. The line per variable counts how many of the four support I(0).{p_end}

{pstd}
The bounds tests do not need the answer. It matters for the wording: with an I(1) {it:depvar} an equilibrium is cointegration, with an I(0) {it:depvar} it is a levels relation between stationary variables. These tests have low power, so a variable that looks I(1) may be I(0); this is why the article asks the bounds tests to work in both cases.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2)}{p_end}
{phang2}{cmd:. ardl3 order}{p_end}
{phang2}{cmd:. ardl3 order y x, trend}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Results}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(tests)}}two rows per variable, level and difference: statistics, lags, 5% value of DF-GLS{p_end}
{synopt:{cmd:r(votes)}}tests in favor of I(0), one number per variable{p_end}
{synopt:{cmd:r(vars)}}variables{p_end}

{marker references}{...}
{title:References}

{phang}Elliott, G., T. J. Rothenberg, and J. H. Stock. 1996. Efficient tests for an autoregressive unit root. {it:Econometrica} 64: 813-836.{p_end}

{phang}Kwiatkowski, D., P. C. B. Phillips, P. Schmidt, and Y. Shin. 1992. Testing the null hypothesis of stationarity against the alternative of a unit root. {it:Journal of Econometrics} 54: 159-178.{p_end}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
