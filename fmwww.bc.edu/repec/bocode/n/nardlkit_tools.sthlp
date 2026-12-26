{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
{vieweralsosee "nardlkit_innov" "help nardlkit_innov"}{...}
{vieweralsosee "nardlkit_protocol" "help nardlkit_protocol"}{...}
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_tools##syntax"}{...}
{viewerjumpto "unitroot" "nardlkit_tools##unitroot"}{...}
{viewerjumpto "regimes" "nardlkit_tools##regimes"}{...}
{viewerjumpto "threshold" "nardlkit_tools##threshold"}{...}
{viewerjumpto "adjustment" "nardlkit_tools##adjustment"}{...}
{viewerjumpto "causality" "nardlkit_tools##causality"}{...}
{viewerjumpto "Examples" "nardlkit_tools##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_tools##stored"}{...}
{viewerjumpto "References" "nardlkit_tools##references"}{...}
{viewerjumpto "Also see" "nardlkit_tools##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit tools} {hline 2}}Integration orders, thresholds, asymmetric adjustment, feedback{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {bf:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit unitroot} [{varlist}] {ifin} [{cmd:,} {opt maxl:ags(#)}]{p_end}
{p 8 16 2}{cmd:nardlkit regimes}{p_end}
{p 8 16 2}{cmd:nardlkit threshold} [{cmd:,} {opt var:iable(name)} {opt boot:strap(#)} {opt trim(#)} {opt grid(#)} {opt bt:ype(type)} {opt bl:ock(#)} {opt l:evel(#)} {opt seed(#)}]{p_end}
{p 8 16 2}{cmd:nardlkit adjustment} [{cmd:,} {opt mom:entum} {opt boot:strap(#)} {opt bt:ype(type)} {opt bl:ock(#)} {opt seed(#)}]{p_end}
{p 8 16 2}{cmd:nardlkit causality} [{cmd:,} {opt lag:s(#)}]{p_end}

{marker unitroot}{...}
{title:unitroot}

{pstd}
ADF (lags by AIC up to {opt maxlags()}, default 8), Phillips-Perron and KPSS tests in levels and first differences, and the test of Zivot and Andrews (1992) against one break. The bounds tests allow I(0) and I(1) variables but not I(2); the command warns when a variable does not look stationary after one difference. Without a {it:varlist} it uses the variables and the sample of the fitted model. The order printed is a summary of the 5% decisions, not a test.{p_end}

{marker regimes}{...}
{title:regimes}

{pstd}
Number, share and mean size of the changes above and below the threshold in use. Shin, Yu, and Greenwood-Nimmo (2014, footnote 7) advise a threshold at the mean change when one side has few observations; the command says so when a side has less than 20%.{p_end}

{marker threshold}{...}
{title:threshold}

{pstd}
NARDL splits the changes at zero. Shin, Yu, and Greenwood-Nimmo (2014), Cho, Greenwood-Nimmo, and Shin (2026), and Golitsis and Szamosi (2026) name an estimated threshold as an extension. This command estimates it by least squares over a grid of observed changes ({opt grid()} points, default 200; {opt trim()} removes 15% at each end), always with the one-step equation. With several variables it goes through them in turn until nothing changes.{p_end}

{pstd}
The confidence set holds every threshold whose likelihood ratio is below the critical value of Hansen (2000), 7.35 at 95%. The table prints its smallest and largest value; the set may have holes, which {cmd:nardlkitplot threshold} shows. The columns {it:LR at 0} and {it:LR at mean} show whether the usual choices are inside it.{p_end}

{pstd}
sup F tests a symmetric model (long and short run) against a split at an unknown point. Its distribution is not standard, so the bootstrap repeats the whole search in each sample. Hansen's theory is for stationary regressors; with partial sums treat these results as exploratory.{p_end}

{marker adjustment}{...}
{title:adjustment}

{pstd}
Lets the error-correction coefficient differ when {it:depvar} was above or below its long-run level, the state-dependent adjustment that Shin, Yu, and Greenwood-Nimmo (2014) mention in their conclusion. {opt momentum} splits by the direction of the last change of the deviation instead. The deviation has mean zero over the sample. The long-run coefficients are held at their estimates. The bootstrap imposes equal adjustment and repeats every step.{p_end}

{pstd}
The split concerns the speed of return, not the size of the long-run effects of rises and falls.{p_end}

{marker causality}{...}
{title:causality}

{pstd}
Panel A tests, in the fitted equation, that the rises, the falls, or both have no short-run or no long-run effect. Panel B regresses the change of each regressor on the lagged deviation and on lagged changes. A small p-value for the deviation means that the regressor is not weakly exogenous, an assumption behind one-equation models. {opt lags()} sets the lags in panel B. These are tests of predictive content, not proof of cause.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit unitroot}{p_end}
{phang2}{cmd:. nardlkit regimes}{p_end}
{phang2}{cmd:. nardlkit threshold, bootstrap(199) seed(1)}{p_end}
{phang2}{cmd:. nardlkit adjustment, bootstrap(499) seed(1)}{p_end}
{phang2}{cmd:. nardlkit causality}{p_end}
{phang2}{cmd:. nardlkitplot threshold adjustment regimes}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(tests)}}{cmd:unitroot}: all statistics{p_end}
{synopt:{cmd:r(regimes)}}{cmd:regimes}{p_end}
{synopt:{cmd:r(table), r(profile)}}{cmd:threshold}: estimates; likelihood ratio over the grid{p_end}
{synopt:{cmd:r(adjustment), r(data)}}{cmd:adjustment}: coefficients; data of the graph{p_end}
{synopt:{cmd:r(drivers), r(feedback)}}{cmd:causality}: panels A and B{p_end}

{pstd}{ul:Scalars and macros}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(order)}}{cmd:unitroot}: order of each variable{p_end}
{synopt:{cmd:r(threshold), r(crit)}}{cmd:threshold}: values for {opt threshold()}; critical value{p_end}
{synopt:{cmd:r(F), r(p), r(p_boot)}}{cmd:adjustment}: equal speeds{p_end}

{marker references}{...}
{title:References}

{phang}Cho, J. S., M. Greenwood-Nimmo, and Y. Shin. 2026. Two-step nonlinear ARDL estimation: Theory and application. Working paper, March 2026.{p_end}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{phang}Hansen, B. E. 2000. Sample splitting and threshold estimation. {it:Econometrica} 68: 575-603.{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{phang}Zivot, E., and D. W. K. Andrews. 1992. Further evidence on the great crash, the oil-price shock, and the unit-root hypothesis. {it:Journal of Business & Economic Statistics} 10: 251-270.{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
