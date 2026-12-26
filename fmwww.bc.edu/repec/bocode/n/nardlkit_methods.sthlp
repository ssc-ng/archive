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
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "From the articles to the code" "nardlkit_methods##map"}{...}
{viewerjumpto "Choices the articles leave open" "nardlkit_methods##choices"}{...}
{viewerjumpto "Limits" "nardlkit_methods##limits"}{...}
{viewerjumpto "Checks" "nardlkit_methods##validation"}{...}
{viewerjumpto "References" "nardlkit_methods##references"}{...}
{viewerjumpto "Also see" "nardlkit_methods##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit methods} {hline 2}}Methods and the source of each step{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {bf:methods}{p_end}


{marker map}{...}
{title:From the articles to the code}

{pstd}SYG: Shin, Yu, and Greenwood-Nimmo (2014). CGS: Cho, Greenwood-Nimmo, and Shin (2026). CHO: Cho (2026). GS: Golitsis and Szamosi (2026).{p_end}

{synoptset 28}{...}
{synopt:One-step equation}SYG eq. 9.10; OLS with an intercept{p_end}
{synopt:Long-run coefficients}-theta/rho, delta method{p_end}
{synopt:Symmetry combinations}SYG eqs. 9.14-9.16{p_end}
{synopt:Equation with a trend}CHO eqs. 1 and 2; case 5{p_end}
{synopt:Two-step, first step}CGS: fully modified OLS on (1, x+, x); with several regressors or a trend, x+ is first detrended{p_end}
{synopt:Two-step, second step}CGS eq. 2: OLS given the first-step residual{p_end}
{synopt:F and t bounds tests}SYG sec. 9.2; two counts of k{p_end}
{synopt:Bootstrap of the bounds}SYG eq. 9.24 is the restricted model{p_end}
{synopt:Critical values of F and t}simulated under the null of Pesaran, Shin, and Smith (2001){p_end}
{synopt:Symmetry, chi-squared}SYG; CHO, standard Wald statistics{p_end}
{synopt:Symmetry, primitive}CHO: nonstandard limit, residual bootstrap{p_end}
{synopt:Symmetry, wild bootstrap}GS sec. 2.4: recursive, null imposed{p_end}
{synopt:Symmetry, method(syg)}SYG sec. 9.3 (p. 297) suggests it; scheme of sec. 9.2 and footnote 17{p_end}
{synopt:Symmetry by variable}the same Wald statistics, one variable at a time{p_end}
{synopt:vce(bootstrap)}recursive residual bootstrap, as for the multipliers (SYG sec. 9.3, CGS){p_end}
{synopt:Dynamic multipliers}SYG eqs. 9.11-9.13{p_end}
{synopt:Block bootstrap}CGS: moving blocks of T^(1/3){p_end}
{synopt:One step against two}CGS Tables 13-14 and Figures 1-2{p_end}
{synopt:Drift benchmark}GS eq. 7{p_end}
{synopt:fixed()}none of the articles; treated like the constant{p_end}
{synopt:Signed innovations}GS eqs. 8 and 9; state-dependent, eq. 10{p_end}
{synopt:Protocol}GS sec. 2.6{p_end}
{synopt:speed}uses the multipliers of SYG eq. 9.13{p_end}
{synopt:decompose}uses the estimated long-run relation{p_end}
{synopt:robust}GS: symmetry over lag orders, without and with a trend{p_end}
{synopt:rolling}none of the articles; descriptive{p_end}
{synopt:regimes}SYG footnote 7{p_end}
{synopt:threshold}extension named by SYG, CGS and GS; Hansen (2000){p_end}
{synopt:adjustment}extension named in the conclusion of SYG{p_end}
{synopt:causality}weak exogeneity assumed by SYG{p_end}
{synopt:unitroot}GS: integration tests before the model{p_end}

{marker choices}{...}
{title:Choices the articles leave open}

{pstd}
The one-sided long-run covariance in the first step is an unweighted sum, as printed in CGS; {opt pibartlett} adds Bartlett weights. The default lag is the integer part of T^(1/4).{p_end}

{pstd}
With several regressors the error-correction term of the two-step estimator is the first-step residual including the fitted trend.{p_end}

{pstd}
{cmd:vce(bootstrap)}: samples are generated recursively from the fitted model with the lags held fixed; draws without error correction are discarded; the intervals are percentile intervals. Bounds, symmetry and the other subcommands compute their Wald statistics with the variance that suits the draws: classical (iid), robust (wild) or HAC (block).{p_end}

{pstd}
HAC tests use the Bartlett kernel; {cmd:vce(hac} {it:#}{cmd:)} sets the lag.{p_end}

{marker limits}{...}
{title:Limits}

{pstd}
The two-step theory assumes changes of {it:x} with mean zero when there are several regressors.{p_end}

{pstd}
The primitive tests need a trend in the model. The short-run test is the same for both estimators, so it is shown once.{p_end}

{pstd}
The bounds tests were derived for variables that are not partial sums. Critical values for partial sums do not exist in these articles, which is why two counts of k and a bootstrap are given.{p_end}

{pstd}
The model is for one time series, without breaks and with weakly exogenous {it:x} beyond what the current change picks up.{p_end}

{marker validation}{...}
{title:Checks}

{pstd}
One-step results agree with {helpb regress} and {helpb newey}; F and t agree with the community-contributed {cmd:ardl}; the first step agrees with an independent R program. Simulated sizes and powers are compared with the tables of the articles in {cmd:MONTECARLO_RESULTS.md} (in the package folder).{p_end}

{marker references}{...}
{title:References}

{phang}Cho, J. S. 2026. Estimation and inference of nonlinear autoregressive distributed lag models with time trend by ordinary least squares. {it:Econometric Theory}. doi 10.1017/S0266466626100590{p_end}

{phang}Cho, J. S., M. Greenwood-Nimmo, and Y. Shin. 2026. Two-step nonlinear ARDL estimation: Theory and application. Working paper, March 2026.{p_end}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{phang}Hansen, B. E. 2000. Sample splitting and threshold estimation. {it:Econometrica} 68: 575-603.{p_end}

{phang}Pesaran, M. H., Y. Shin, and R. J. Smith. 2001. Bounds testing approaches to the analysis of level relationships. {it:Journal of Applied Econometrics} 16: 289-326.{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{phang}Zivot, E., and D. W. K. Andrews. 1992. Further evidence on the great crash, the oil-price shock, and the unit-root hypothesis. {it:Journal of Business & Economic Statistics} 10: 251-270.{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
