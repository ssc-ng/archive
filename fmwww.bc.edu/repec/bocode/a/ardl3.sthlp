{smcl}
{* *! version 1.0.0  23dec2026}{...}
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
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3##syntax"}{...}
{viewerjumpto "Options" "ardl3##options"}{...}
{viewerjumpto "Description" "ardl3##description"}{...}
{viewerjumpto "How to read the three tests" "ardl3##reading"}{...}
{viewerjumpto "Deterministic cases" "ardl3##cases"}{...}
{viewerjumpto "Remarks" "ardl3##remarks"}{...}
{viewerjumpto "Examples" "ardl3##examples"}{...}
{viewerjumpto "Stored results" "ardl3##stored"}{...}
{viewerjumpto "References" "ardl3##references"}{...}
{viewerjumpto "Also see" "ardl3##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3} {hline 2}}ARDL bounds testing with three tests, dependent variable I(0) or I(1){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {bf:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {help ardl3_power:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{pstd}Estimation{p_end}

{p 8 16 2}{cmd:ardl3} {it:depvar} {it:indepvars} {ifin} [{cmd:,} {it:options}]{p_end}

{pstd}Tests and tools{p_end}

{p 8 16 2}{cmd:ardl3} {it:subcommand} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{helpb ardl3_bounds:bounds}}the three bounds tests and the decision{p_end}
{synopt:{helpb ardl3_cases:cases}}tests and long-run relation in several deterministic cases, side by side; Word or LaTeX{p_end}
{synopt:{helpb ardl3_longrun:lrtest}}test values of the long-run coefficients, such as proportionality{p_end}
{synopt:{helpb ardl3_longrun:multipliers}}cumulative responses and half-life{p_end}
{synopt:{helpb ardl3_lags:screen}}ranking of the lag orders, with six misspecification tests{p_end}
{synopt:{helpb ardl3_lags:diagnostics}}the six misspecification tests of the fitted model{p_end}
{synopt:{helpb ardl3_order:order}}orders of integration: ADF, PP, DF-GLS, KPSS{p_end}
{synopt:{helpb ardl3_power:power}}how often would the tests detect a relation like yours?{p_end}
{synopt:{helpb ardl3_cv:cv}}critical values, simulated or published (no model needed){p_end}
{synopt:{helpb ardl3_simulate:simulate}}data from the designs of the article (no model needed){p_end}

{pstd}Subcommands can be abbreviated to two letters or more. The data must be {helpb tsset} as one time series, and the sample cannot have gaps. Graphs: {helpb ardl3plot}.{p_end}

{marker options}{...}
{title:Options}

{synoptset 30}{...}
{synopt:{opt case(#)}}deterministic case, 1 to 5; default {cmd:case(3)}{p_end}
{synopt:{opt lag:s(p q1 [q2 ...])}}fixed lag orders; the last {it:q} repeats{p_end}
{synopt:{opt maxl:ags(p q1 [q2 ...])}}largest orders in the search; default 4{p_end}
{synopt:{opt ic(aic|bic)}}criterion of the search; default {cmd:aic}{p_end}
{synopt:{opt scr:een}}choose among the models that fail the fewest misspecification tests{p_end}
{synopt:{opt alp:ha(#)}}level of the misspecification tests in the search; default .05{p_end}
{synopt:{opt dl:ags(#)}}lags of the autocorrelation and ARCH tests in the search; default 4{p_end}
{synopt:{opt fix:ed(varlist)}}dummies and other fixed terms, factor variables allowed{p_end}
{synopt:{opt vce(type)}}{cmd:ols} (default), {cmd:robust}, {cmd:hac} [{it:#}] or {cmd:newey} [{it:#}]{p_end}
{synopt:{opt arch(#)}}ARCH(#) errors, with the Bollerslev-Wooldridge covariance{p_end}
{synopt:{opt bou:nds}}run {cmd:ardl3 bounds} right after estimation{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt notab:le}}no output{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:ardl3} estimates an ARDL model in error-correction form and runs the three bounds tests of the augmented ARDL approach. It follows Stewart (2025), who shows that the three tests can find an equilibrium when the dependent variable is I(0), not only when it is I(1), and who gives the missing critical values of the third test for a restricted intercept (case 2) and a restricted trend (case 4).{p_end}

{pstd}
The three tests are {bf:Fxy} on all lagged levels and {bf:ty} on the lagged dependent variable (Pesaran, Shin, and Smith 2001), and {bf:Fx} on the lagged regressors (McNown, Sam, and Goh 2018; Sam, McNown, and Goh 2019).{p_end}

{marker reading}{...}
{title:How to read the three tests}

{p2colset 5 17 19 2}{...}
{p2col:{ul:Fxy ty Fx}}{ul:Meaning (Table 1 of the article)}{p_end}
{p2col:yes yes yes}equilibrium; {it:depvar} is I(1) (cointegration) or I(0){p_end}
{p2col:yes yes no}no equilibrium; {it:depvar} is I(0) and unrelated to the regressors{p_end}
{p2col:no no no}no equilibrium; {it:depvar} is I(1){p_end}
{p2col:yes no -}no equilibrium; the lagged {it:depvar} is irrelevant (degenerate case){p_end}
{p2colreset}{...}

{pstd}
The point of the article is the first row: rejection by all three tests does not prove that {it:depvar} is I(1). Use {helpb ardl3_order:ardl3 order} to tell the two readings apart.{p_end}

{marker cases}{...}
{title:Deterministic cases}

{synoptset 14}{...}
{synopt:{cmd:case(1)}}no intercept, no trend{p_end}
{synopt:{cmd:case(2)}}intercept restricted to the long-run relation; Fxy and Fx include it{p_end}
{synopt:{cmd:case(3)}}unrestricted intercept{p_end}
{synopt:{cmd:case(4)}}unrestricted intercept, trend restricted to the long-run relation; Fxy and Fx include it{p_end}
{synopt:{cmd:case(5)}}unrestricted intercept and trend{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Lag choice.} The search uses one common sample for all combinations; the chosen model is then estimated on the longest sample. {opt screen} follows section 4.2 of the article: keep the models with the fewest failures among six misspecification tests, then take the lowest criterion.{p_end}

{pstd}
{bf:Fixed terms.} {opt fixed()} enters in levels, without lags and outside the bounds tests. A variable that never changes, such as gender in a single series, equals the intercept and is left out with a note. The article has no dummies: this option is an extension. The critical values assume no such terms; with a lasting dummy, prefer {cmd:ardl3 bounds, bootstrap()}.{p_end}

{pstd}
{bf:Variance.} {opt vce()} changes the standard errors and the test statistics, as the article does with the White and Bollerslev-Wooldridge covariances. {cmd:newey} is a synonym of {cmd:hac}. Without {it:#}, the window is 4(T/100)^(2/9), rounded up.{p_end}

{pstd}
{bf:Other commands.} For Fourier terms or an asymmetric model, use other packages; {cmd:ardl3} covers the linear model with three tests.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2)}{p_end}
{phang2}{cmd:. ardl3 bounds, seed(1)}{p_end}
{phang2}{cmd:. ardl3 y x, maxlags(6) screen case(3) vce(robust)}{p_end}
{phang2}{cmd:. ardl3 cases, seed(1) export(table.docx)}{p_end}
{phang2}{cmd:. ardl3plot all, seed(1)}{p_end}

{pstd}The file {cmd:ardl3_example.do} runs every subcommand.{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:e(N)}}observations used{p_end}
{synopt:{cmd:e(N_span)}}observations with the lost starting values{p_end}
{synopt:{cmd:e(K)}}number of regressors{p_end}
{synopt:{cmd:e(p)}}lag order of {it:depvar}{p_end}
{synopt:{cmd:e(case)}}deterministic case{p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom{p_end}
{synopt:{cmd:e(k_par)}}coefficients in the mean equation{p_end}
{synopt:{cmd:e(rss) e(rmse)}}residual sum of squares, root mean squared error{p_end}
{synopt:{cmd:e(r2) e(r2_a)}}R2 and adjusted R2{p_end}
{synopt:{cmd:e(ll) e(aic) e(bic)}}log likelihood and criteria, per observation{p_end}
{synopt:{cmd:e(arch)}}ARCH order, 0 if none{p_end}
{synopt:{cmd:e(hac_lag)}}Newey-West window{p_end}
{synopt:{cmd:e(N_models)}}models in the search{p_end}
{synopt:{cmd:e(tmin) e(tmax)}}first and last period{p_end}

{pstd}{ul:Macros}{p_end}
{synoptset 24}{...}
{synopt:{cmd:e(cmd) e(cmdline)}}command{p_end}
{synopt:{cmd:e(depvar) e(indepvars)}}variables{p_end}
{synopt:{cmd:e(lags)}}p q1 ... qK{p_end}
{synopt:{cmd:e(select)}}how the lags were chosen{p_end}
{synopt:{cmd:e(fixedvars)}}fixed terms kept{p_end}
{synopt:{cmd:e(vcetype)}}variance{p_end}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:e(b) e(V)}}error-correction equation{p_end}
{synopt:{cmd:e(b_lr) e(V_lr)}}long-run coefficients{p_end}
{synopt:{cmd:e(ic)}}all models of the search, best first{p_end}
{synopt:{cmd:e(b_arch)}}variance equation{p_end}

{marker references}{...}
{title:References}

{phang}Bollerslev, T., and J. M. Wooldridge. 1992. Quasi-maximum likelihood estimation and inference in dynamic models with time-varying covariances. {it:Econometric Reviews} 11: 143-172.{p_end}

{phang}McNown, R., C. Y. Sam, and S. K. Goh. 2018. Bootstrapping the autoregressive distributed lag test for cointegration. {it:Applied Economics} 50: 1509-1521.{p_end}

{phang}Pesaran, M. H., Y. Shin, and R. J. Smith. 2001. Bounds testing approaches to the analysis of level relationships. {it:Journal of Applied Econometrics} 16: 289-326.{p_end}

{phang}Sam, C. Y., R. McNown, and S. K. Goh. 2019. An augmented autoregressive distributed lag bounds test for cointegration. {it:Economic Modelling} 80: 130-141.{p_end}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_power}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
