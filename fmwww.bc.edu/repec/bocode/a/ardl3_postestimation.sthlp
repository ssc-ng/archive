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
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax for predict" "ardl3_postestimation##syntax"}{...}
{viewerjumpto "Description" "ardl3_postestimation##description"}{...}
{viewerjumpto "Examples" "ardl3_postestimation##examples"}{...}
{viewerjumpto "Also see" "ardl3_postestimation##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 postestimation} {hline 2}}Postestimation tools{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {bf:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax for predict}

{p 8 16 2}{cmd:predict} [{it:type}] {newvar} {ifin} [{cmd:,} {it:statistic}]{p_end}

{synoptset 30}{...}
{synopt:{opt xb}}fitted change of {it:depvar}; the default{p_end}
{synopt:{opt r:esiduals}}residuals{p_end}
{synopt:{opt lev:el}}fitted level, one step ahead{p_end}
{synopt:{opt equ:ilibrium}}long-run level of {it:depvar} given the regressors{p_end}
{synopt:{opt ect}}deviation from it{p_end}

{marker description}{...}
{title:Description}

{pstd}
In case 2 the long-run level includes the restricted intercept, and in case 4 the restricted trend. In cases 3, 4 and 5 the unrestricted intercept is not part of the relation, so the long-run level is shifted to the mean of {it:depvar}.{p_end}

{pstd}
{cmd:estat} accepts the subcommands of {cmd:ardl3} that need a model, for example {cmd:estat bounds}. {helpb test}, {helpb lincom}, {helpb nlcom} and {helpb estimates} work on the error-correction equation. The usual critical values do not apply to the lagged levels: use {helpb ardl3_bounds:ardl3 bounds}.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2)}{p_end}
{phang2}{cmd:. predict double lr, equilibrium}{p_end}
{phang2}{cmd:. predict double dev, ect}{p_end}
{phang2}{cmd:. estat bounds}{p_end}
{phang2}{cmd:. estat diagnostics}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
