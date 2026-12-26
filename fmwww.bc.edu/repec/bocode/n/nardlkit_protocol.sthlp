{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
{vieweralsosee "nardlkit_tools" "help nardlkit_tools"}{...}
{vieweralsosee "nardlkit_innov" "help nardlkit_innov"}{...}
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_protocol##syntax"}{...}
{viewerjumpto "Description" "nardlkit_protocol##description"}{...}
{viewerjumpto "Examples" "nardlkit_protocol##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_protocol##stored"}{...}
{viewerjumpto "References" "nardlkit_protocol##references"}{...}
{viewerjumpto "Also see" "nardlkit_protocol##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit protocol} {hline 2}}Is the asymmetry real, or only a drift?{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {bf:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit protocol} [{cmd:,} {opt boot:strap(#)} {opt r:eps(#)} {opt grid:reps(#)} {opt maxl:ags(#)} {opt seed(#)}]{p_end}
{p 8 16 2}{cmd:nardlkit drift} [{cmd:,} {opt qui:et}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
Golitsis and Szamosi (2026) show that, with a stationary forcing variable and no trend in the model, the estimated asymmetry converges to a {it:drift benchmark}: the growth of {it:depvar} not explained by the linear regressors, divided by half the mean absolute change of {it:x}. The usual test then rejects symmetry although none is present.{p_end}

{pstd}
{bf:drift} compares the estimate with that benchmark. A ratio near 1 is a warning.{p_end}

{pstd}
{bf:protocol} runs the steps of their section 2.6: (a) unit-root and stationarity tests; (b) correlation, cointegration and persistence of the two branches, with a grid-bootstrap interval; (c) the symmetry test without and with a trend, with a restricted wild bootstrap; (d) bootstrap bounds tests, F and t; (e) a one-line reading. The article also reports an F test on the partial-sum levels alone, taken from the augmented ARDL literature; it is not part of this package.{p_end}

{pstd}
Defaults: {cmd:bootstrap(999)}, {cmd:reps(10000)}, {cmd:gridreps(199)}, {cmd:maxlags(8)}. The command can take a few minutes on long samples.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}Data that are symmetric by construction, with a drift:{p_end}
{phang2}{cmd:. nardlkit simulate, design(gse) obs(343) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y z, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit symmetry}{p_end}
{phang2}{cmd:. nardlkit drift}{p_end}
{phang2}{cmd:. nardlkit protocol, bootstrap(499) seed(1)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:protocol}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(verdict)}}the reading, in words{p_end}
{synopt:{cmd:r(pb_case3), r(pb_case5)}}bootstrap p-values{p_end}
{synopt:{cmd:r(ratio), r(stationary)}}drift ratio; 1 if {it:x} looks stationary{p_end}
{synopt:{cmd:r(p_F), r(p_t)}}bounds tests{p_end}
{synopt:{cmd:r(unitroot), r(branches)}}tables (a) and (b){p_end}

{pstd}{ul:drift}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(ratio), r(drift)}}ratio and table{p_end}

{marker references}{...}
{title:References}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
