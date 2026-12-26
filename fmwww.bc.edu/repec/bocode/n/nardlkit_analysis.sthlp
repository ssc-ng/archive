{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_tools" "help nardlkit_tools"}{...}
{vieweralsosee "nardlkit_innov" "help nardlkit_innov"}{...}
{vieweralsosee "nardlkit_protocol" "help nardlkit_protocol"}{...}
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_analysis##syntax"}{...}
{viewerjumpto "Description" "nardlkit_analysis##description"}{...}
{viewerjumpto "Examples" "nardlkit_analysis##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_analysis##stored"}{...}
{viewerjumpto "References" "nardlkit_analysis##references"}{...}
{viewerjumpto "Also see" "nardlkit_analysis##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit analysis} {hline 2}}Speed, contributions, lag robustness, moving windows{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {bf:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit speed} [{cmd:,} {opt h:orizon(#)} {opt boot:strap(#)} {opt bt:ype(type)} {opt bl:ock(#)} {opt l:evel(#)} {opt seed(#)}]{p_end}
{p 8 16 2}{cmd:nardlkit decompose} [{cmd:,} {opth gen:erate(prefix)}]{p_end}
{p 8 16 2}{cmd:nardlkit robust} [{cmd:,} {opt maxl:ags(P [Q])} {opt var:iable(name)}]{p_end}
{p 8 16 2}{cmd:nardlkit rolling} [{cmd:,} {opt w:indow(#)} {opt step(#)} {opt var:iable(name)}]{p_end}

{marker description}{...}
{title:Description}

{pstd}
These analyses use only quantities of the fitted model. They add no new estimator and do not change any test of the original articles.{p_end}

{pstd}
{bf:speed} gives the first period after which the response to a rise, or to a fall, stays within 50% and within 10% of its long-run value. It puts numbers on {it:adjustment asymmetry}, which Shin, Yu, and Greenwood-Nimmo (2014, sec. 9.2.4) read from the path of the multipliers. The response may overshoot, so the last crossing is used, not the first. "not reached" means that {opt horizon()} (default 200) was too short.{p_end}

{pstd}
{bf:decompose} splits the change of {it:depvar} since the first observation into the long-run effect of the rises, of the falls, of the linear regressors, of the fixed regressors and of the trend; the remainder is the change in the error-correction term. The parts add up exactly. It is an accounting of the estimated long-run relation, not a causal decomposition. {opt generate()} saves the series.{p_end}

{pstd}
{bf:robust} repeats the HAC test of long-run symmetry for every {it:p} and {it:q} up to {opt maxlags()} (default 4) on one common sample, without a trend (case 3) and with one (case 5), always by one-step OLS. Golitsis and Szamosi (2026) check their result over lag orders in this way: a rejection in every cell without a trend and in none with it points to a drift, not to asymmetry. {opt variable()} chooses the decomposed variable; the default is the first.{p_end}

{pstd}
{bf:rolling} re-estimates the model with the same lags on a moving window (default 40% of the sample) and lists the long-run coefficients, the adjustment coefficient and the symmetry p-value of the variable in {opt variable()}, by default the first. It comes from none of the articles and is only descriptive: the windows overlap, and many p-values are inspected at once.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit speed, bootstrap(499) seed(1)}{p_end}
{phang2}{cmd:. nardlkit decompose, generate(c_)}{p_end}
{phang2}{cmd:. nardlkit robust, maxlags(4)}{p_end}
{phang2}{cmd:. nardlkit rolling, window(80)}{p_end}
{phang2}{cmd:. nardlkitplot speed decompose robust rolling}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Matrices and scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(speed)}}periods and intervals; {cmd:draws} counts usable samples{p_end}
{synopt:{cmd:r(contributions), r(change)}}parts and total{p_end}
{synopt:{cmd:r(table)}}{cmd:robust}: one row per model{p_end}
{synopt:{cmd:r(reject3), r(reject5)}}{cmd:robust}: rejections at 5%{p_end}
{synopt:{cmd:r(rolling), r(window)}}{cmd:rolling}: one row per window{p_end}

{marker references}{...}
{title:References}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
