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
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Model" "ardl3_methods##model"}{...}
{viewerjumpto "Equation map" "ardl3_methods##map"}{...}
{viewerjumpto "What is not in the article" "ardl3_methods##extensions"}{...}
{viewerjumpto "Checks" "ardl3_methods##checks"}{...}
{viewerjumpto "Limits" "ardl3_methods##limits"}{...}
{viewerjumpto "References" "ardl3_methods##references"}{...}
{viewerjumpto "Also see" "ardl3_methods##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 methods} {hline 2}}Methods, and the equation behind each number{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {bf:methods}{p_end}


{marker model}{...}
{title:Model}

{pstd}
The error-correction form of an ARDL(p, q1, ..., qK), equation (2) of Stewart (2025):{p_end}

{p 8 8 2}D.y(t) = c0 + c1 t + pi_y y(t-1) + sum pi_k x_k(t-1) + sum psi_i D.y(t-i) + sum omega_kj D.x_k(t-j) + u(t){p_end}

{pstd}
with i = 1, ..., p-1 and j = 0, ..., q_k-1. For q_k = 0, x_k(t) enters in place of x_k(t-1) and there are no D.x_k terms. The long-run coefficients are theta_k = -pi_k/pi_y, theta_0 = -c0/pi_y in case 2 and theta_1 = -c1/pi_y in case 4; their variance comes from the delta method.{p_end}

{marker map}{...}
{title:Equation map}

{synoptset 22}{...}
{synopt:Fxy}pi_y = 0 and pi = 0, plus c0 = 0 in case 2 and c1 = 0 in case 4{p_end}
{synopt:ty}pi_y = 0{p_end}
{synopt:Fx}eq. (5): pi = 0, plus c0 = 0 in case 2 and c1 = 0 in case 4{p_end}
{synopt:F-theta}eq. (8): the same restriction on theta, delta method, F critical values{p_end}
{synopt:decision}Table 1{p_end}
{synopt:critical values}eqs. (10)-(12): y is a random walk without drift; x is white noise (lower) or a random walk (upper); statistics are computed in the regression of the case{p_end}
{synopt:published Fx values}Tables 2 and 3, interpolated in 1/T{p_end}
{synopt:design 0}eq. (13), Table 4{p_end}
{synopt:designs 1-12}eqs. (14)-(16), Table 5{p_end}
{synopt:cases}Tables 8 and 9{p_end}
{synopt:order}Table 7{p_end}
{synopt:screen}section 4.2{p_end}

{marker extensions}{...}
{title:What is not in the article}

{pstd}
The bootstrap, {opt fixed()}, power for the fitted model, multipliers with half-life, Newey-West standard errors, the use of F-theta when Fx falls between its bounds, and the graphs. None of them changes the three tests or their critical values.{p_end}

{marker checks}{...}
{title:Checks}

{pstd}
Coefficients, standard errors, Fxy, ty, Fx, F-theta and the diagnostic tests agree with {helpb regress}, {helpb newey}, {helpb nlcom}, {helpb arch} and the {helpb regress postestimation} tests on simulated data to about seven digits; the bounds statistics agree with the community-contributed {cmd:ardl}. Simulated critical values and sizes are close to Tables 2, 3, 4 and 8 of the article. The power of Table 6 is reproduced for DGP 1 only; see {helpb ardl3_power##remarks:ardl3 power}.{p_end}

{pstd}
The empirical tables of the article were not reproduced: its data are not part of this package.{p_end}

{marker limits}{...}
{title:Limits}

{pstd}
One time series, no gaps, no I(2) variables. The published values exist for Fx at 5% in cases 2 and 4; everything else is simulated. The bounds assume that {it:depvar} does not feed back into the levels of the regressors.{p_end}

{marker references}{...}
{title:References}

{phang}Bollerslev, T., and J. M. Wooldridge. 1992. Quasi-maximum likelihood estimation and inference in dynamic models with time-varying covariances. {it:Econometric Reviews} 11: 143-172.{p_end}

{phang}Elliott, G., T. J. Rothenberg, and J. H. Stock. 1996. Efficient tests for an autoregressive unit root. {it:Econometrica} 64: 813-836.{p_end}

{phang}Kwiatkowski, D., P. C. B. Phillips, P. Schmidt, and Y. Shin. 1992. Testing the null hypothesis of stationarity against the alternative of a unit root. {it:Journal of Econometrics} 54: 159-178.{p_end}

{phang}McNown, R., C. Y. Sam, and S. K. Goh. 2018. Bootstrapping the autoregressive distributed lag test for cointegration. {it:Applied Economics} 50: 1509-1521.{p_end}

{phang}Pesaran, M. H., Y. Shin, and R. J. Smith. 2001. Bounds testing approaches to the analysis of level relationships. {it:Journal of Applied Econometrics} 16: 289-326.{p_end}

{phang}Sam, C. Y., R. McNown, and S. K. Goh. 2019. An augmented autoregressive distributed lag bounds test for cointegration. {it:Economic Modelling} 80: 130-141.{p_end}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
