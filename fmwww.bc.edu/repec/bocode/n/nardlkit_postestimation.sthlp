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
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_postestimation##syntax"}{...}
{viewerjumpto "Description" "nardlkit_postestimation##description"}{...}
{viewerjumpto "Examples" "nardlkit_postestimation##examples"}{...}
{viewerjumpto "Also see" "nardlkit_postestimation##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit postestimation} {hline 2}}Postestimation tools for nardlkit{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {bf:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:predict} {dtype} {newvar} {ifin} [{cmd:,} {it:statistic}]{p_end}

{synoptset 30}{...}
{synopt:{opt xb}}fitted change of {it:depvar}; the default{p_end}
{synopt:{opt r:esiduals}}residuals{p_end}
{synopt:{opt ect}}error-correction term{p_end}
{synopt:{opt lev:el}}fitted level of {it:depvar}, one step ahead{p_end}

{p 8 16 2}{cmd:estat} {it:subcommand} [{cmd:,} {it:options}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:estat} accepts every subcommand that needs a fitted model: {cmd:estat bounds} is the same as {cmd:nardlkit bounds}.{p_end}

{pstd}
{helpb test}, {helpb lincom} and {helpb nlcom} work on the coefficients of the error-correction equation. The long-run coefficients are in {cmd:e(b_lr)}.{p_end}

{pstd}
The error-correction term is the deviation from the estimated long-run relation. Unless the constant is restricted (case 2) its mean need not be zero.{p_end}

{pstd}
Subcommands read the data again, so the sample and the {helpb tsset} settings must not change after estimation.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. predict e, residuals}{p_end}
{phang2}{cmd:. predict gap, ect}{p_end}
{phang2}{cmd:. estat symmetry}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
