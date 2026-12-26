{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
{vieweralsosee "nardlkit_tools" "help nardlkit_tools"}{...}
{vieweralsosee "nardlkit_protocol" "help nardlkit_protocol"}{...}
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_innov##syntax"}{...}
{viewerjumpto "Description" "nardlkit_innov##description"}{...}
{viewerjumpto "Examples" "nardlkit_innov##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_innov##stored"}{...}
{viewerjumpto "References" "nardlkit_innov##references"}{...}
{viewerjumpto "Also see" "nardlkit_innov##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit innov} {hline 2}}Signed innovations: distributed lags and local projections{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {bf:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit innov} [{it:depvar} {it:controls}] {ifin} [{cmd:,} {it:options}]{p_end}
{p 8 16 2}{cmd:nardlkit lp} [{it:depvar} {it:controls}] {ifin} [{cmd:,} {opth for:cing(varname)} {opt lag:s(#)} {opt ar(#)} {opt arm:ax(#)} {opt h:orizon(#)} {opt not:able}]{p_end}

{synoptset 30}{...}
{synopt:{opth for:cing(varname)}}forcing variable; default: first variable in {opt asymmetric()}{p_end}
{synopt:{opt maxl:ags(P Q)}}largest orders; default 12 12{p_end}
{synopt:{opt lag:s(p q)}}fixed orders{p_end}
{synopt:{opt zlag:s(#)}}lags of the controls; default 1{p_end}
{synopt:{opt ar(#)}, {opt arm:ax(#)}}order of the autoregression of the forcing variable, or its maximum{p_end}
{synopt:{opt bic}}select by BIC{p_end}
{synopt:{opt h:orizon(#)}}last horizon; default 24{p_end}
{synopt:{opt boot:strap(#)}}replications; default 499{p_end}
{synopt:{opt dep:endent}}dependent wild bootstrap{p_end}
{synopt:{opt hyb:rid}}error correction on the linear levels, plus signed innovations{p_end}
{synopt:{opt state}}split by the level of the forcing variable{p_end}
{synopt:{opt thr:eshold(#)}}level used by {opt state}; default 0{p_end}
{synopt:{opt l:evel(#)}, {opt seed(#)}, {opt not:able}}as usual{p_end}

{marker description}{...}
{title:Description}

{pstd}
When the forcing variable is stationary its partial sums are cointegrated by construction and partial-sum levels are a poor measure of asymmetry. Golitsis and Szamosi (2026, sec. 2.5) propose to work with stationary objects instead: the innovations of an autoregression of {it:x}, split by sign.{p_end}

{pstd}
{bf:innov} regresses the change of {it:depvar} on its lags and on current and lagged positive and negative innovations, and cumulates the responses to an innovation of one standard deviation. {bf:lp} estimates the same responses horizon by horizon.{p_end}

{pstd}
Without a variable list both commands use the variables and the sample of the last {cmd:nardlkit} model.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(gse) obs(343) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y z, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit innov, seed(1)}{p_end}
{phang2}{cmd:. nardlkit innov y z, forcing(x) hybrid seed(1)}{p_end}
{phang2}{cmd:. nardlkit lp, horizon(12)}{p_end}
{phang2}{cmd:. nardlkitplot innov lp}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(m), r(se)}}responses and HAC standard errors: pos, neg, diff{p_end}
{synopt:{cmd:r(lower), r(upper)}}{cmd:innov}: bootstrap limits{p_end}
{synopt:{cmd:r(cumulative)}}{cmd:innov}: cumulated effects{p_end}

{marker references}{...}
{title:References}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
