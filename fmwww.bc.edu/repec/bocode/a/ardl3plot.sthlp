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
{vieweralsosee "ardl3_simulate" "help ardl3_simulate"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3plot##syntax"}{...}
{viewerjumpto "Common options" "ardl3plot##options"}{...}
{viewerjumpto "Remarks" "ardl3plot##remarks"}{...}
{viewerjumpto "Examples" "ardl3plot##examples"}{...}
{viewerjumpto "Also see" "ardl3plot##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3plot} {hline 2}}Graphs for ardl3 results{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {bf:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3plot} [{it:types}] [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{cmd:bounds}}the three statistics against their bounds; the default{p_end}
{synopt:{cmd:null}}null distributions of the three tests; {opt bootstrap(#)} adds the bootstrap{p_end}
{synopt:{cmd:cases}}the tests in several cases; {opt cases(numlist)}{p_end}
{synopt:{cmd:equilibrium}}{it:depvar}, its long-run level and the deviation{p_end}
{synopt:{cmd:multipliers}}cumulative responses; {opt horizon(#)}, {opt draws(#)}, {opt variable(varlist)}{p_end}
{synopt:{cmd:longrun}}long-run coefficients with intervals{p_end}
{synopt:{cmd:screen}}criterion against the number of failed tests, all models{p_end}
{synopt:{cmd:power}}rejection rates by sample size; {opt obs(numlist)}, {opt preps(#)}, {opt noequilibrium}{p_end}
{synopt:{cmd:cusum}}OLS-based CUSUM{p_end}
{synopt:{cmd:fit}}actual and fitted changes, residuals{p_end}
{synopt:{cmd:cv}}published bounds of Fx by sample size; {opt k(#)}, {opt case(#)}; no model needed{p_end}
{synopt:{cmd:all}}one page with bounds, equilibrium, multipliers and CUSUM{p_end}

{marker options}{...}
{title:Common options}

{synoptset 30}{...}
{synopt:{opt exp:ort(name)}}save as PNG; with several types, one file each{p_end}
{synopt:{opt wid:th(#)}}width in pixels; default 2000{p_end}
{synopt:{opt name(name)}}graph name; default {cmd:a3_}{it:type}{p_end}
{synopt:{opt ti:tle(string)}}title{p_end}
{synopt:{opt r:eps(#)}}draws for the critical values; default 5000{p_end}
{synopt:{opt boot:strap(#)}, {opt bt:ype(type)}}bootstrap of {cmd:null}{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
{cmd:bounds} and {cmd:cases} divide each statistic by its 5% upper bound, so the three tests share one scale: right of the line at 1 a test rejects, and the grey bar is the zone between the bounds.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2) screen}{p_end}
{phang2}{cmd:. ardl3plot bounds null, seed(1)}{p_end}
{phang2}{cmd:. ardl3plot equilibrium multipliers, seed(1) export(fig)}{p_end}
{phang2}{cmd:. ardl3plot power, obs(50 100 200 400) seed(1)}{p_end}
{phang2}{cmd:. ardl3plot all, seed(1) export(dashboard)}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
