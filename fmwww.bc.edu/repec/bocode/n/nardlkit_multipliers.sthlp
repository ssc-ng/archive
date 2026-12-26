{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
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
{viewerjumpto "Syntax" "nardlkit_multipliers##syntax"}{...}
{viewerjumpto "Description" "nardlkit_multipliers##description"}{...}
{viewerjumpto "Examples" "nardlkit_multipliers##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_multipliers##stored"}{...}
{viewerjumpto "References" "nardlkit_multipliers##references"}{...}
{viewerjumpto "Also see" "nardlkit_multipliers##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit multipliers} {hline 2}}Cumulative dynamic multipliers{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {bf:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit multipliers} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{opt h:orizon(#)}}last horizon; default 24{p_end}
{synopt:{opt boot:strap(#)}}replications for the intervals; default 0{p_end}
{synopt:{opt bt:ype(type)}}{cmd:iid}; {cmd:block} after {opt twostep}{p_end}
{synopt:{opt bl:ock(#)}}block length; default T^(1/3){p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt met:hod(type)}}{cmd:onestep} or {cmd:twostep}; default the fitted estimator{p_end}
{synopt:{opt not:able}}no output{p_end}

{marker description}{...}
{title:Description}

{pstd}
The multiplier at horizon {it:h} is the cumulated effect on {it:depvar} of a unit change in {it:x_p} or {it:x_n} ({it:h} periods earlier). It starts at the impact effect and ends at the long-run coefficient (Shin, Yu, and Greenwood-Nimmo 2014, eq. 9.13).{p_end}

{pstd}
The difference {it:m+ - m-} is the asymmetry at each horizon. Intervals are percentile intervals from a recursive residual bootstrap. After {opt twostep} a moving block bootstrap with blocks of T^(1/3) is used, as in Cho, Greenwood-Nimmo, and Shin (2026).{p_end}

{pstd}
In graphs the response to a fall is drawn with its sign reversed, so that it shows what {it:depvar} does after a decrease.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit multipliers, bootstrap(999) seed(1)}{p_end}
{phang2}{cmd:. nardlkitplot multipliers, bootstrap(999) seed(1) export(multipliers)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(horizon), r(level)}}settings{p_end}
{synopt:{cmd:r(kept)}}bootstrap samples kept{p_end}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(m)}}multipliers: columns {it:x}_p, {it:x}_n, {it:x}_diff{p_end}
{synopt:{cmd:r(lower), r(upper)}}interval limits{p_end}
{synopt:{cmd:r(lr_ci)}}bootstrap intervals of the long-run coefficients{p_end}

{marker references}{...}
{title:References}

{phang}Cho, J. S., M. Greenwood-Nimmo, and Y. Shin. 2026. Two-step nonlinear ARDL estimation: Theory and application. Working paper, March 2026.{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
