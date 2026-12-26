{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_bounds" "help ardl3_bounds"}{...}
{vieweralsosee "ardl3_cases" "help ardl3_cases"}{...}
{vieweralsosee "ardl3_longrun" "help ardl3_longrun"}{...}
{vieweralsosee "ardl3_lags" "help ardl3_lags"}{...}
{vieweralsosee "ardl3_order" "help ardl3_order"}{...}
{vieweralsosee "ardl3_power" "help ardl3_power"}{...}
{vieweralsosee "ardl3_cv" "help ardl3_cv"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3_simulate##syntax"}{...}
{viewerjumpto "Description" "ardl3_simulate##description"}{...}
{viewerjumpto "Examples" "ardl3_simulate##examples"}{...}
{viewerjumpto "Stored results" "ardl3_simulate##stored"}{...}
{viewerjumpto "References" "ardl3_simulate##references"}{...}
{viewerjumpto "Also see" "ardl3_simulate##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 simulate} {hline 2}}Data from the designs of the article{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {bf:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 simulate,} {opt des:ign(#)} {opt o:bs(#)} [{opt k(#)} {opt case(#)} {opt seed(#)} {opt clear}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
Creates {cmd:t}, {cmd:y} and {cmd:x} (or {cmd:x1}, {cmd:x2}, ...) and declares them as a time series. {cmd:case(2)} (default) has no trend; {cmd:case(4)} adds one.{p_end}

{synoptset 22}{...}
{synopt:{cmd:design(0)}}independent I(0) variables, {opt k()} regressors, no equilibrium{p_end}
{synopt:{cmd:design(1)} to {cmd:(6)}}equilibrium with y and x I(0); adjustment -.10, -.25, -.50, twice{p_end}
{synopt:{cmd:design(7)} to {cmd:(12)}}the same with a moving-average regressor{p_end}

{pstd}
In designs 1 to 12 the long-run coefficient is 1.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(3) obs(200) seed(1) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2) bounds}{p_end}
{phang2}{cmd:. ardl3 simulate, design(0) k(2) obs(200) seed(1) clear}{p_end}
{phang2}{cmd:. ardl3 y x1 x2, case(2) bounds}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(design)}}design{p_end}
{synopt:{cmd:r(adj) r(theta)}}true adjustment and long-run coefficient{p_end}

{marker references}{...}
{title:References}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
