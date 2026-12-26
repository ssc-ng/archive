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
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_simulate##syntax"}{...}
{viewerjumpto "Description" "nardlkit_simulate##description"}{...}
{viewerjumpto "Examples" "nardlkit_simulate##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_simulate##stored"}{...}
{viewerjumpto "References" "nardlkit_simulate##references"}{...}
{viewerjumpto "Also see" "nardlkit_simulate##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit simulate} {hline 2}}Data from the simulation designs of the articles{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {bf:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit simulate,} {opt des:ign(name)} {opt o:bs(#)} [{opt seed(#)} {opt r:ho(#)} {opt bp(#)} {opt bn(#)} {opt pip(#)} {opt pin(#)} {opt phi(#)} {opt om:ega(#)} {opt clear}]{p_end}

{synoptset 22}{...}
{synopt:{cmd:syg}}Shin, Yu, and Greenwood-Nimmo (2014){p_end}
{synopt:{cmd:cgs}}Cho, Greenwood-Nimmo, and Shin (2026){p_end}
{synopt:{cmd:cho}}Cho (2026){p_end}
{synopt:{cmd:gsa} {cmd:gsb}}Golitsis and Szamosi (2026): no levels relation{p_end}
{synopt:{cmd:gsc}}... I(1) forcing variable, symmetric{p_end}
{synopt:{cmd:gsd0} {cmd:gsd1}}... stationary {it:x}, no unexplained drift{p_end}
{synopt:{cmd:gse}}... stationary {it:x}, symmetric, unexplained drift{p_end}
{synopt:{cmd:gsf}}... stationary {it:x}, true asymmetry{p_end}

{marker description}{...}
{title:Description}

{pstd}
Creates {it:t}, {it:x}, {it:y} and, in some designs, a control {it:z}. The options change the parameters of the designs {cmd:syg}, {cmd:cgs} and {cmd:cho}: adjustment, long-run effects of rises and falls, impact effects, lagged change ({opt phi()}) and, in {cmd:syg}, correlation between the errors ({opt omega()}).{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) bp(1) bn(1) clear}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars and macros}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(beta_p), r(beta_n), r(rho)}}true values{p_end}
{synopt:{cmd:r(design)}}design{p_end}

{marker references}{...}
{title:References}

{phang}Cho, J. S. 2026. Estimation and inference of nonlinear autoregressive distributed lag models with time trend by ordinary least squares. {it:Econometric Theory}. doi 10.1017/S0266466626100590{p_end}

{phang}Cho, J. S., M. Greenwood-Nimmo, and Y. Shin. 2026. Two-step nonlinear ARDL estimation: Theory and application. Working paper, March 2026.{p_end}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
