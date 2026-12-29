{smcl}
{* *! version 2.2.0 27Dec2026}{...}
{* *! version 2.1.0 11Oct2026}{...}
{* *! version 2.0.0 30Sep2026}{...}
{* *! version 1.0.0 27Jun2026}{...}
{title:Title}

{phang}
{bf:betark} {hline 2} Beta regression with AR(k) errors for proportion/rate outcomes, by joint conditional maximum likelihood


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmdab:betark}
{depvar}
[{indepvars}]
{ifin}
{cmd:,} {opt lag(#)} [{it:options}]


{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opt lag(#)}}set the order of the AR(k) process for the mean equation{p_end}
{synopt:{opt sc:ale(varlist)}}covariates for the precision (scale) equation; default is constant only{p_end}
{synopt:{opt nocons:tant}}suppress constant term from the mean equation{p_end}

{syntab:Reporting}
{synopt:{opt l:evel(#)}}set confidence level; default is {cmd:level(95)}{p_end}
{synopt:{opt coefl:egend}}display legend instead of statistics{p_end}
{synopt:{opt nol:og}}suppress the iteration log{p_end}

{syntab:Convergence}
{synopt:{opt tol:erance(#)}}convergence criterion; default is {cmd:tolerance(1e-6)}{p_end}
{synopt:{opt iter:ate(#)}}maximum iterations; default is {cmd:iterate(1500)}{p_end}
{synopt:{opt from(matrix)}}user-supplied starting values{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}* {opt lag(#)} is required.{p_end}
{p 4 6 2}
You must {cmd:tsset} your data before using {cmd:betark}; see {helpb tsset}.{p_end}
{p 4 6 2}
{it:depvar} must be strictly greater than 0 and less than 1.{p_end}
{p 4 6 2}
{it:indepvars} is optional; if omitted, an intercept-only mean equation is fitted.{p_end}
{p 4 6 2}
Factor variables and time-series operators are allowed in {it:depvar}, {it:indepvars},
and {opt scale()}; see {help fvvarlist} and {help tsvarlist}.{p_end}
{p 4 6 2}
Typing {cmd:betark} without arguments replays the last estimation results.{p_end}
{p 4 6 2}



{marker postestimation}{...}
{title:Postestimation syntax}

{pstd}
The following {helpb predict} options are available after {cmd:betark}:

{p 8 17 2}
{cmdab:predict} {newvar} {ifin} [{cmd:,} {it:statistic} {cmd:ci(}{it:lclname ucIname}{cmd:)} {cmd:reps(}{it:#}{cmd:)} {cmd:level(}{it:#}{cmd:)} {cmd:seed(}{it:#}{cmd:)}]

{synoptset 20 tabbed}{...}
{synopthdr:statistic}
{synoptline}
{synopt:{opt cmean}}conditional (AR-adjusted, one-step-ahead) mean of {it:depvar}; the default{p_end}
{synopt:{opt clinear}}conditional (AR-adjusted) linear predictor (logit scale) of {it:depvar}, before the inverse-link transform{p_end}
{synopt:{opt cvar:iance}}conditional (AR-adjusted) variance of {it:depvar}{p_end}
{synopt:{opt rsta:ndard}}standardized one-step-ahead conditional residual, ({it:depvar} - {opt cmean})/sqrt({opt cvariance}){p_end}
{synopt:{opt me:an}}marginal mean of {it:depvar}, invlogit({opt xb}), {bf:without} the AR adjustment{p_end}
{synopt:{opt xb}}linear prediction in the mean equation, {bf:without} the AR adjustment{p_end}
{synopt:{opt xbsc:ale}}linear prediction in the scale equation{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
{opt xb}, {opt xbscale}, and {opt mean} are available both in and out of sample.
{opt cmean}, {opt clinear}, {opt cvariance}, and {opt rstandard} require lagged
values of {it:depvar} and are therefore computed only where the full AR({it:k})
history is available within a contiguous time segment.

{pstd}
{opt mean} is the appropriate statistic for plotting the fitted (counterfactual
or segmented) trend; it should not be combined with {opt cvariance} to form
residuals, because {opt cvariance} is the {it:conditional} variance.

{pstd}
If the model was fit on a subset of the data (using {cmd:if} or {cmd:in}) and
earlier observations are present, {cmd:predict} uses those observations as lags,
so observations that were conditioning observations at estimation may receive
predictions. This is appropriate for forecasting; for residual diagnostics,
add {cmd:if e(sample)}.

{synoptset 20 tabbed}{...}
{synopthdr:options}
{synoptline}
{synopt:{opt ci(lclname ucIname)}}compute a confidence interval for {opt cmean},
{opt clinear}, or {opt cvariance}, storing the lower and upper bounds in the two
specified new variables{p_end}
{synopt:{opt reps(#)}}number of simulation replications used by {opt ci()}; default
is {cmd:reps(100)}{p_end}
{synopt:{opt level(#)}}confidence level for {opt ci()}; default is {cmd:level(95)}{p_end}
{synopt:{opt seed(#)}}sets the random-number seed{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
{opt ci()} is available only with {opt cmean}, {opt clinear}, or {opt cvariance}. It
is not available with {opt xb}, {opt xbscale}, or {opt mean}, as {helpb predictnl} already 
provides a delta-method confidence interval for those, and it is not available with
{opt rstandard}. Confidence limits are missing for conditioning observations.

{pstd}
{opt ci()} computes a simulation-based (Krinsky-Robb) confidence interval
({help betark##references:Krinsky and Robb 1986}) by drawing {opt reps(#)}
coefficient vectors from the estimated asymptotic distribution N(e(b), e(V)), and
recomputing the specified prediction under each draw. The {opt level(#)} percentile
interval of the resulting distribution at each observation is reported.

{pstd}
Because {opt ci()} recomputes the requested prediction {opt reps(#)} times, it is
slower than a single {cmd:predict} call. The default of 100 replications is
useful for a quick, approximate check before committing to a full run. 



{marker description}{...}
{title:Description}

{pstd}
{cmd:betark} fits a beta regression model for a continuous proportion or rate outcome
strictly bounded on (0,1), with autoregressive errors of order {it:k} in the mean
equation's linear predictor. {cmd:betark} estimates the mean equation coefficients, the
precision (scale) equation coefficients, and the AR coefficients rho_1,...,rho_k
{it:jointly} in a single exact conditional maximum likelihood. This is possible because the
recursive substitution of {help betark##references:Rocha and Cribari-Neto (2009)}
and {help betark##references:Ferreira, Figueroa-Zuniga, and de Castro (2015)} yields a
closed-form conditional beta density at each time period, given the AR(k) history.

{pstd}
After estimation, {cmd:betark} displays a table of residual autocorrelations at lags 1 through {it:k}.
The {it:untransformed} row uses the standardized residuals from the marginal mean (before the AR
adjustment), and the {it:transformed} row uses the standardized one-step-ahead conditional residuals
({cmd:predict} option {opt rstandard}). Transformed autocorrelations close to zero indicate
that the AR({it:k}) adjustment is adequate.



{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opt lag(#)} specifies the order of the AR(k) process in the mean equation and must
be a positive integer; {cmd:lag()} is required.

{phang}
{opt scale(varlist)} specifies covariates for the precision (scale) equation, on the
log scale. If omitted, the scale equation is constant-only (a single estimated
precision parameter phi, as in the default {helpb betareg} specification).

{phang}
{opt noconstant} suppresses the constant term from the mean equation. The scale
equation always includes a constant in the current version.

{dlgtab:Reporting}

{phang}
{opt level(#)} specifies the confidence level as a percentage. Default is
{cmd:level(95)}.

{phang}
{opt coeflegend}; see {helpb estimation options##coeflegend:[R] Estimation options}.

{phang}
{opt nolog} suppresses the iteration log.

{dlgtab:Convergence}

{phang}
{opt tolerance(#)} specifies the parameter- and value-change convergence criterion.
Default is {cmd:tolerance(1e-6)}.

{phang}
{opt iterate(#)} specifies the maximum number of iterations. Default is
{cmd:iterate(1500)}, matching {helpb betareg}'s default.

{phang}
{opt from(matrix)} supplies user starting values. By default, {cmd:betark} computes
fast starting values: the mean-equation coefficients from an OLS regression of
logit({it:depvar}) on the mean-equation covariates, the precision parameter phi by
the method of moments (with the coefficients on any {opt scale()} covariates set
to 0), and rho_1,...,rho_k from an OLS AR(k) regression of the resulting
logit-scale residuals. If the fit from these starting values does not converge,
{cmd:betark} refits once from a static {helpb betareg} fit (rho = 0) on the same mean
and scale specification. Both steps are skipped when {opt from()} is specified.



{marker examples}{...}
{title:Examples}

{pstd}Set-up{p_end}
{phang2}{cmd:. use barber.dta}{p_end}
{phang2}{cmd:. tsset t}{p_end}

{pstd}Fit an AR(1) model{p_end}
{phang2}{cmd:. betark outcome _t _x2003m7 _x_t2003m7 , lag(1)}{p_end}

{pstd}Assess fit after AR(1) adjustment {p_end}
{phang2}{cmd:. predict rstd1, rstandard}{p_end}
{phang2}{cmd:. ac rstd1 if e(sample), lags(12)}{p_end}
{phang2}{cmd:. wntestq rstd1 if e(sample), lags(12)}{p_end}

{pstd}Fit an AR(2) model{p_end}
{phang2}{cmd:. betark outcome _t _x2003m7 _x_t2003m7 , lag(2)}{p_end}

{pstd}Assess fit after AR(2) adjustment {p_end}
{phang2}{cmd:. predict rstd2, rstandard}{p_end}
{phang2}{cmd:. ac rstd2 if e(sample), lags(12)}{p_end}
{phang2}{cmd:. wntestq rstd2 if e(sample), lags(12)}{p_end}

{pstd}Use predict to generate mean estimates and confidence limits{p_end}
{phang2}{cmd:. betark outcome _t _x2003m7 _x_t2003m7 , lag(1)}{p_end}
{phang2}{cmd:. predict cmean, cmean ci(lcl ucl) reps(2000) seed(123456789)}{p_end}
{phang2}{cmd:. tsline outcome cmean lcl ucl, tline(2003m7)}{p_end}

{pstd}Use predictnl to generate the fitted trend and confidence limits, calculated on the logit scale and then back-transformed{p_end}
{phang2}{cmd:. betark outcome _t _x2003m7 _x_t2003m7 , lag(1)}{p_end}
{phang2}{cmd:. predictnl eta = predict(xb) if e(sample), ci(eta_lcl eta_ucl)}{p_end}
{phang2}{cmd:. gen trend = invlogit(eta)}{p_end}
{phang2}{cmd:. gen trend_lcl = invlogit(eta_lcl)}{p_end}
{phang2}{cmd:. gen trend_ucl = invlogit(eta_ucl)}{p_end}
{phang2}{cmd:. tsline outcome trend trend_lcl trend_ucl, tline(2003m7)}{p_end}



{marker stored_results}{...}
{title:Stored results}

{pstd}
{cmd:betark} stores the following in {cmd:e()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations (excludes the first {it:k} observations of
each segment, used to initialize the AR recursion but not contributing to the
likelihood){p_end}
{synopt:{cmd:e(df_m)}}mean-equation model degrees of freedom (excludes scale and AR
parameters){p_end}
{synopt:{cmd:e(chi2)}}Wald chi-squared statistic for the mean equation's non-constant
coefficients{p_end}
{synopt:{cmd:e(p)}}p-value for Wald chi-squared{p_end}
{synopt:{cmd:e(ll)}}joint conditional log likelihood at the final estimates{p_end}
{synopt:{cmd:e(p_lag)}}order of the AR process fitted{p_end}
{synopt:{cmd:e(iterations)}}number of iterations to convergence{p_end}
{synopt:{cmd:e(converged)}}1 if the optimizer reported convergence, 0 otherwise{p_end}
{synopt:{cmd:e(ngaps)}}number of gaps in sample (includes panel changes); the AR
recursion is restarted at each{p_end}
{synopt:{cmd:e(tolerance)}}convergence tolerance used{p_end}
{synopt:{cmd:e(ac_res1)}, {cmd:e(ac_res2)}, ...}autocorrelation of untransformed residuals at lag {it:k}{p_end}
{synopt:{cmd:e(ac_inn1)}, {cmd:e(ac_inn2)}, ...}autocorrelation of transformed residuals at lag {it:k}{p_end}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:betark}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(title)}}title in estimation output{p_end}
{synopt:{cmd:e(depvar)}}name of dependent variable{p_end}
{synopt:{cmd:e(timevar)}}name of time variable{p_end}
{synopt:{cmd:e(panelvar)}}name of panel variable (if panel data){p_end}
{synopt:{cmd:e(link)}}link function used for the mean equation{p_end}
{synopt:{cmd:e(linkt)}}title used to label the mean-equation link in the output header{p_end}
{synopt:{cmd:e(slink)}}link function used for the scale equation{p_end}
{synopt:{cmd:e(slinkt)}}title used to label the scale-equation link in the output header{p_end}
{synopt:{cmd:e(noconstant)}}{cmd:noconstant}, if specified{p_end}
{synopt:{cmd:e(predict)}}{cmd:betark_p}{p_end}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}coefficient vector, with three equation blocks: the mean equation
(named after {it:depvar}), {cmd:scale}, and {cmd:ar} ({cmd:rho} if {cmd:lag(1)};
otherwise {cmd:rho1}, {cmd:rho2}, ...){p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix of the joint conditional MLE{p_end}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks estimation sample{p_end}



{marker references}{...}
{title:References}

{phang}
Ferrari, S., and F. Cribari-Neto. 2004. Beta regression for modelling rates and
proportions. {it:Journal of Applied Statistics} 31(7): 799-815.

{phang}
Ferreira, G., J. I. Figueroa-Zuniga, and M. de Castro. 2015. Partially linear beta
regression model with autoregressive errors. {it:TEST} 24(4): 752-775.

{phang}
Krinsky, I., and A. L. Robb. 1986. On approximating the statistical properties of
elasticities. {it:Review of Economics and Statistics} 68(4): 715-719.

{phang}
Linden, A. 2026. Beta regression with autoregressive errors for interrupted time
series analysis of proportion and rate outcomes: A simulation study.
Preprint. 
{browse "https://doi.org/10.48550/arXiv.2603.17281":https://arxiv.org/abs/2607.07914}

{phang}
Rocha, A. V., and F. Cribari-Neto. 2009. Beta autoregressive moving average models.
{it:TEST} 18(3): 529-545.



{title:Author}

{pstd}
Ariel Linden{break}
Linden Consulting Group, LLC{break}
alinden@lindenconsulting.org{break}



{title:Citation of {cmd:betark}}

{p 4 8 2}{cmd:betark} is not an official Stata command. It is a free contribution
to the research community, like a paper. Please cite it as such: {p_end}

{p 4 8 2}
Linden, Ariel. 2026. Stata module for computing Beta regression with autoregressive-corrected errors for proportion outcomes, 
by joint conditional maximum likelihood. Statistical Software Components s459773, Boston College Department of Economics.
{p_end}



{title:Also see}

{psee}
Online: {helpb betareg}, {helpb xtbetark} (if installed), {helpb poissark} (if installed),
{helpb praisk} (if installed), {helpb xtpraisk} (if installed) {p_end}
