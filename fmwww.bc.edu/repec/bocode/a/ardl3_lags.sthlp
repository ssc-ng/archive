{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_bounds" "help ardl3_bounds"}{...}
{vieweralsosee "ardl3_cases" "help ardl3_cases"}{...}
{vieweralsosee "ardl3_longrun" "help ardl3_longrun"}{...}
{vieweralsosee "ardl3_order" "help ardl3_order"}{...}
{vieweralsosee "ardl3_power" "help ardl3_power"}{...}
{vieweralsosee "ardl3_cv" "help ardl3_cv"}{...}
{vieweralsosee "ardl3_simulate" "help ardl3_simulate"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3_lags##syntax"}{...}
{viewerjumpto "Description" "ardl3_lags##description"}{...}
{viewerjumpto "The six tests" "ardl3_lags##tests"}{...}
{viewerjumpto "Examples" "ardl3_lags##examples"}{...}
{viewerjumpto "Stored results" "ardl3_lags##stored"}{...}
{viewerjumpto "References" "ardl3_lags##references"}{...}
{viewerjumpto "Also see" "ardl3_lags##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 lags} {hline 2}}Choice of the lags and misspecification tests{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {bf:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 screen} [{cmd:,} {opt top(#)}]{p_end}

{p 8 16 2}{cmd:ardl3 diagnostics} [{cmd:,} {opt lag:s(#)}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:screen} lists the best {opt top()} lag combinations (default 10) of the last search. After {cmd:ardl3 ..., screen} it adds the p-values of six misspecification tests and the number of failures.{p_end}

{pstd}
{cmd:diagnostics} runs the six tests on the fitted model; {opt lags()} sets the order of the autocorrelation and ARCH tests, default 4.{p_end}

{marker tests}{...}
{title:The six tests}

{synoptset 22}{...}
{synopt:autocorrelation}Breusch-Godfrey, n R2 form{p_end}
{synopt:nonlinearity}RESET, F test on the squared and cubed fitted level{p_end}
{synopt:normality}Jarque-Bera{p_end}
{synopt:heteroskedasticity}Breusch-Pagan-Godfrey, n R2 form{p_end}
{synopt:ARCH}Engle, n R2 form{p_end}
{synopt:instability}OLS-based CUSUM, p-value of the Brownian bridge{p_end}

{pstd}
The article names the six problems and checks 156 models for one regressor (p from 1 to 12, q from 0 to 12). It does not say which stability test it uses; the OLS-based CUSUM is the choice made here. To repeat its search, use {cmd:maxlags(12 12) screen case(3)}.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, maxlags(6) screen}{p_end}
{phang2}{cmd:. ardl3 screen, top(5)}{p_end}
{phang2}{cmd:. ardl3 diagnostics}{p_end}
{phang2}{cmd:. ardl3plot screen cusum}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:screen}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(table)}}all models, best first: lags, AIC, BIC, failures, p-values{p_end}

{pstd}{ul:diagnostics}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(tests)}}statistics, degrees of freedom, p-values{p_end}
{synopt:{cmd:r(failures)}}tests failed at 5%{p_end}
{synopt:{cmd:r(cusum)}}period, CUSUM, cumulated share of squares{p_end}

{marker references}{...}
{title:References}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
