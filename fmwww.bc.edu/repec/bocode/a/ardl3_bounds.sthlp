{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_cases" "help ardl3_cases"}{...}
{vieweralsosee "ardl3_longrun" "help ardl3_longrun"}{...}
{vieweralsosee "ardl3_lags" "help ardl3_lags"}{...}
{vieweralsosee "ardl3_order" "help ardl3_order"}{...}
{vieweralsosee "ardl3_power" "help ardl3_power"}{...}
{vieweralsosee "ardl3_cv" "help ardl3_cv"}{...}
{vieweralsosee "ardl3_simulate" "help ardl3_simulate"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3_bounds##syntax"}{...}
{viewerjumpto "Description" "ardl3_bounds##description"}{...}
{viewerjumpto "The test on the long-run coefficients" "ardl3_bounds##theta"}{...}
{viewerjumpto "Bootstrap" "ardl3_bounds##bootstrap"}{...}
{viewerjumpto "Remarks" "ardl3_bounds##remarks"}{...}
{viewerjumpto "Examples" "ardl3_bounds##examples"}{...}
{viewerjumpto "Stored results" "ardl3_bounds##stored"}{...}
{viewerjumpto "References" "ardl3_bounds##references"}{...}
{viewerjumpto "Also see" "ardl3_bounds##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 bounds} {hline 2}}The three bounds tests{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {bf:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 bounds} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{opt r:eps(#)}}draws for the critical values; default 20000{p_end}
{synopt:{opt boot:strap(#)}}bootstrap replications; default 0{p_end}
{synopt:{opt bt:ype(type)}}{cmd:iid} (default), {cmd:wild} or {cmd:block}{p_end}
{synopt:{opt bl:ock(#)}}block length; default T^(1/3){p_end}
{synopt:{opt res:iduals(type)}}{cmd:restricted} (default) or {cmd:unrestricted}{p_end}
{synopt:{opt fxn:ull(type)}}null of the bootstrap for Fx: {cmd:common} (default) or {cmd:own}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt keep}}return the simulated statistics in {cmd:r(null)}{p_end}

{marker description}{...}
{title:Description}

{pstd}
Prints Fxy, ty and Fx with lower and upper critical values, says for each whether it rejects at 5%, and gives the decision of Table 1 of Stewart (2025).{p_end}

{pstd}
Critical values are simulated for your sample size, number of regressors, lag orders and case, as in Table 8 of the article: {it:depvar} is a random walk, and the regressors are I(0) for the lower bound and I(1) for the upper bound. In cases 2 and 4 the published 5% values of Fx, which have no short-run terms, are shown for comparison.{p_end}

{marker theta}{...}
{title:The test on the long-run coefficients}

{pstd}
{bf:F-theta} tests the same restriction as Fx on the long-run coefficients, with delta-method standard errors and ordinary F critical values, so it has no zone between bounds. It is meaningful only if Fxy and ty reject. When they do and Fx falls between its bounds, the decision uses F-theta and says so.{p_end}

{pstd}
In cases 2 and 4 all three tests can reject only because of the intercept or the trend: {it:depvar} is then stationary around it, with no relation to the regressors. The line {it:regressors alone} checks this, and a caution is printed when they are not significant.{p_end}

{marker bootstrap}{...}
{title:Bootstrap}

{pstd}
{opt bootstrap()} replaces the two bounds by one critical value for your data, so nothing is left undecided. The article does not study it; it is an extension in the spirit of McNown, Sam, and Goh (2018). The regressors are held fixed and {it:depvar} is rebuilt from the equation without lagged levels.{p_end}

{pstd}
{cmd:fxnull(own)} rebuilds {it:depvar} for Fx with only the lagged regressors removed, keeping the estimated adjustment. Use {cmd:btype(wild)} under heteroskedasticity. The bootstrap is not available with {opt arch()}.{p_end}

{pstd}
In 250 simulated samples of 100 observations with no relation, the bootstrap Fx test rejected at 5% in 5.6% (y I(0)) and 8.0% (y I(1)) of the samples.{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
With no relation and {it:depvar} I(0), Fx rejects much less often than 5%, about 1% or less with one regressor (Table 4 of the article). So a rejection by Fx is strong evidence, and a failure to reject in a short sample is weak evidence. See {helpb ardl3_power:ardl3 power}.{p_end}

{pstd}
The tests do not need to know which variables are I(0) or I(1), but none may be I(2).{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2)}{p_end}
{phang2}{cmd:. ardl3 bounds, seed(1)}{p_end}
{phang2}{cmd:. ardl3 bounds, bootstrap(999) btype(wild) seed(1)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(Fxy) r(ty) r(Fx)}}statistics{p_end}
{synopt:{cmd:r(F_theta) r(p_theta)}}test on the long-run coefficients{p_end}
{synopt:{cmd:r(F_slopes) r(p_slopes)}}the same for the regressors alone{p_end}
{synopt:{cmd:r(dcode)}}decision: 1 equilibrium, 2 none with y I(0), 3 degenerate, 4 none with y I(1), 5 and 6 equilibrium or none by F-theta, 7 conflict, 9 undecided{p_end}
{synopt:{cmd:r(dcode_boot)}}decision of the bootstrap{p_end}

{pstd}{ul:Macros and matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(decision)}}decision in words{p_end}
{synopt:{cmd:r(cv)}}critical values: L for lower, U for upper, at 10, 5, 2.5 and 1%; p-values under each{p_end}
{synopt:{cmd:r(boot)}}bootstrap critical values and p-values{p_end}
{synopt:{cmd:r(draws) r(null)}}bootstrap and simulated statistics{p_end}

{marker references}{...}
{title:References}

{phang}McNown, R., C. Y. Sam, and S. K. Goh. 2018. Bootstrapping the autoregressive distributed lag test for cointegration. {it:Applied Economics} 50: 1509-1521.{p_end}

{phang}Pesaran, M. H., Y. Shin, and R. J. Smith. 2001. Bounds testing approaches to the analysis of level relationships. {it:Journal of Applied Econometrics} 16: 289-326.{p_end}

{phang}Sam, C. Y., R. McNown, and S. K. Goh. 2019. An augmented autoregressive distributed lag bounds test for cointegration. {it:Economic Modelling} 80: 130-141.{p_end}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
