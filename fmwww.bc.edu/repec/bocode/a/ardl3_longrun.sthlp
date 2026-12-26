{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_bounds" "help ardl3_bounds"}{...}
{vieweralsosee "ardl3_cases" "help ardl3_cases"}{...}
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
{viewerjumpto "Syntax" "ardl3_longrun##syntax"}{...}
{viewerjumpto "Description" "ardl3_longrun##description"}{...}
{viewerjumpto "Remarks" "ardl3_longrun##remarks"}{...}
{viewerjumpto "Examples" "ardl3_longrun##examples"}{...}
{viewerjumpto "Stored results" "ardl3_longrun##stored"}{...}
{viewerjumpto "References" "ardl3_longrun##references"}{...}
{viewerjumpto "Also see" "ardl3_longrun##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 longrun} {hline 2}}Long-run hypotheses and dynamic responses{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {bf:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 lrtest} {it:varname} {cmd:=} {it:#} [{it:varname} {cmd:=} {it:#} ...]{p_end}

{p 8 16 2}{cmd:ardl3 multipliers} [{cmd:,} {opt h:orizon(#)} {opt dra:ws(#)} {opt l:evel(#)} {opt seed(#)} {opt notab:le}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:lrtest} is a joint F test on the long-run coefficients. Use {cmd:_cons} for the restricted intercept of case 2 and {cmd:_trend} for the restricted trend of case 4.{p_end}

{pstd}
{cmd:multipliers} traces the response of {it:depvar} to a lasting unit change of each regressor, which tends to the long-run coefficient, and gives the half-life of a deviation from the long run. The article does not report multipliers; this is the usual ARDL calculation. {opt horizon()} defaults to 24 periods. Intervals come from {opt draws()} draws (default 1000) from the estimated distribution of the coefficients; {cmd:draws(0)} skips them.{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
Both describe an equilibrium, so run {helpb ardl3_bounds:ardl3 bounds} first. The half-life is counted on the simulated path of the deviation, so it takes all lags into account.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2)}{p_end}
{phang2}{cmd:. ardl3 lrtest x = 1}{p_end}
{phang2}{cmd:. ardl3 lrtest x = 1 _cons = 0}{p_end}
{phang2}{cmd:. ardl3 multipliers, horizon(20) seed(1)}{p_end}
{phang2}{cmd:. ardl3plot multipliers, seed(1)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:lrtest}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(F) r(df) r(df_r) r(p)}}test{p_end}
{synopt:{cmd:r(hypothesis)}}hypothesis{p_end}

{pstd}{ul:multipliers}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(m) r(lower) r(upper)}}responses and interval, one row per horizon from 0{p_end}
{synopt:{cmd:r(halflife)}}half-life{p_end}
{synopt:{cmd:r(hl_lower) r(hl_upper)}}its interval{p_end}

{marker references}{...}
{title:References}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
