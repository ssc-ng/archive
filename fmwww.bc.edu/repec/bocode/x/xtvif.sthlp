{smcl}
{* *! version 0.1.0  27dec2026}{...}
{* *! Manh Hoang-Ba, hbmanh9492@gmail.com}{...}

help for {helpb xtvif}{right:Manh Hoang-Ba ({browse "mailto:hbmanh9492@gmail.com":hbmanh9492@gmail.com})}
{right:{browse "https://www.youtube.com/@manhb.econometrics":Youtube}, {browse "https://www.facebook.com/ManhHB94/":Facebook}, {browse "https://manhb94econometrics.wordpress.com":Website}}

{title:Title}

{p2colset 5 15 17 2}{...}
{p2col :{bf:xtvif} {hline 2}}Variance inflation factors for OLS-based estimators in linear panel data models{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{pstd}After an estimation command

{p 8 16 2}{cmd:xtvif} [{cmd:,} {opt un:centered}]

{pstd}Supported commands included {helpb regress}, {helpb xtreg}, {helpb areg}, {helpb reghdfe}, {helpb xtgls}, {helpb xtgls2}, {helpb xtregar}, {helpb ivregress}, {helpb ivreg2}, {helpb xtivreg} or {helpb xtivreg2}

{pstd}Stand-alone use, exogenous regressors

{p 8 16 2}{cmd:xtvif} {depvar} {indepvars} {ifin} [{it:{help weight:weight}}] [{cmd:,} {it:options}]

{pstd}Stand-alone use, endogenous regressors (2SLS)

{p 8 16 2}{cmd:xtvif} {depvar} [{it:varlist1}] {cmd:(}{it:varlist2} {cmd:=} {it:varlist_iv}{cmd:)} {ifin} [{it:{help weight:weight}}] [{cmd:,} {it:options}]

{pstd}
{it:varlist1} is the list of exogenous variables, {it:varlist2} the list of endogenous variables and {it:varlist_iv} the list of the excluded instruments, as in {helpb ivregress}.


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtvif} computes variance inflation factors (VIFs) for a wide range of estimators in linear panel data models, including pooled OLS, between (BE), fixed effects (FE), random effects (RE), correlated random effects (CRE), first differences (FD), 
two-way fixed effects (TWFE), multi-way fixed effects (MWFE), feasible generalized least squares (FGLS), and instrumental variables (IV/2SLS). 
These estimators can be formulated as OLS regressions on appropriately transformed or weighted data, and VIFs are computed using the corresponding regressors to assess multicollinearity in the actual estimation model. 
The command supports high-dimensional fixed effects, categorical interactions, and weighted estimation, and can be used independently or after Stata estimation commands.

{pstd}The latest version of {cmd:xtvif} can be found at the following link: {browse "https://github.com/ManhHB94/":https://github.com/ManhHB94/}{p_end}

{pstd}To install or update the {cmd:xtvif} package to the latest version, run either of the following commands:{p_end}
{phang2}. {stata `"ssc install xtvif, replace"'}{p_end}
{phang2}. {stata `"ado update  xtvif, update"'}{p_end}
{phang2}. {stata `"net install xtvif, from("https://manhhb94.github.io/xtvif/") replace"'}{p_end}

{marker options}{...}
{title:Options}

{synoptset 25 tabbed}{...}
{synopthdr:options}
{synoptline}
{syntab:Estimator}
{synopt:{opt gls(#)}}feasible GLS: {cmd:gls(1)} for large T ({helpb xtgls}; {helpb xtregar} with {opt fe} or {opt re}), {cmd:gls(2)} for large N ({helpb xtgls2}){p_end}

{syntab:Data transformation}
{synopt:{opt ols}}pooled data; the default{p_end}
{synopt:{opt fe}}within estimator{p_end}
{synopt:{opt re}}random-effects GLS transformation{p_end}
{synopt:{opt be}}between estimator, on the panel means{p_end}
{synopt:{opt cre}}correlated random effects{p_end}
{synopt:{opt fd}}first differences{p_end}
{synopt:{opt mwfe}{cmd:(}{help xtvif##fxterms:{it:fxterms}}{cmd:)}}absorb one or more fixed-effect terms{p_end}

{syntab:FGLS}
{synopt:{opt p:anels(string)}}error structure across panels of {cmd:gls(1) ols}: {cmd:iid}, {cmd:heteroskedastic} or {cmd:correlated}{p_end}
{synopt:{opt c:orr(string)}}autocorrelation within panels of {cmd:gls(1) ols}: {cmd:independent}, {cmd:ar1} or {cmd:psar1}{p_end}
{synopt:{opt cov(string)}}error covariance matrix of {cmd:gls(2)}: {cmd:unstructured} or {cmd:ar1}{p_end}
{synopt:{opt est:opts(string)}}other options of {helpb xtgls}, {helpb xtregar} or {helpb xtgls2}; only with {opt gls()}{p_end}

{syntab:Constant}
{synopt:{opt nocons:tant}}no constant term; not with {opt fe}, {opt re}, {opt cre}, {opt mwfe()}, {cmd:gls(1) fe} and {cmd:gls(1) re}{p_end}

{syntab:Sample and algorithm}
{synopt:{opt keepsing:leton}}do not drop singleton groups{p_end}
{synopt:{opt tol:erance(#)}}convergence criterion of the Halperin APM; default is {cmd:tolerance(1e-8)}{p_end}
{synopt:{opt iter:ate(#)}}maximum number of iterations; default is {cmd:iterate(300)}{p_end}
{synopt:{opt log}}display the iteration log; default{p_end}
{synopt:{opt nolog}}suppress the iteration log{p_end}

{syntab:VIF type}
{synopt:{opt un:centered}}uncentered VIF; automatic for {opt re}, {opt cre}, FGLS and models without constant; not with {opt fe}, {opt mwfe()} and {cmd:gls(1) fe}{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}
{indepvars}, {it:varlist1}, {it:varlist2} and {it:varlist_iv} may contain factor variables; see {help fvvarlist}.{p_end}
{p 4 6 2}
{depvar}, {indepvars}, {it:varlist1}, {it:varlist2} and {it:varlist_iv} may contain time-series operators; see {help tsvarlist}.{p_end}
{p 4 6 2}
{cmd:fweight}, {cmd:aweight}, {cmd:pweight} and {cmd:iweight} may be allowed; see {help xtvif##weights:Weights}.{p_end}
{p 4 6 2}
{cmd:xtvif} requires Stata 13 or newer. {opt fe}, {opt re}, {opt be}, {opt cre}, {opt fd} and {opt gls()} require the data to be {cmd:xtset}; see {helpb xtset:[XT] xtset}. 
{cmd:gls(1) fe} and {cmd:gls(1) re} also require a time variable. {cmd:gls(2)} requires {helpb xtgls2}. After an estimation command {cmd:xtvif} works with the commands and options of the Stata version in use; 
{cmd:xtreg, cre} and the {cmd:absorb()} option of {helpb xtreg} and {helpb ivregress} require Stata 19 or later.{p_end}


{marker fxterms}{...}
{pstd}
{it:fxterms} is a list of fixed-effect terms consisting exclusively of categorical variables. Each term may take one of the following forms:

{p2colset 8 24 26 2}{...}
{p2col :{it:a}}intercept for each category of {it:a}{p_end}
{p2col :{it:a}{cmd:#}{it:b}}intercept for each combination of {it:a} and {it:b} (more than two variables are allowed){p_end}
{p2col :{it:a}{cmd:##}{it:b}}equivalent to {it:a}, {it:b} and {it:a}{cmd:#}{it:b}{p_end}
{p2colreset}{...}

{pstd}
The prefix {cmd:i.} may be specified before the variables. Continuous variables ({cmd:c.}), and hence interactions involving continuous variables (e.g., {it:a}{cmd:#c.}{it:x}) are not allowed. 
At most one {cmd:##} operator is allowed per token.


{marker optdesc}{...}
{title:Description of options}

{dlgtab:Estimator}

{phang}
Without the block {cmd:(}{it:varlist2} {cmd:=} {it:varlist_iv}{cmd:)} all regressors are exogenous. 
The first variable of the varlist is the dependent variable. It does not enter the VIF of the estimators that need no variance components, 
but it defines the estimation sample, and with {opt re}, {opt cre} and the FGLS estimators it is used to estimate the variance components or the error covariance matrix, see {help xtvif##theory:Methods and formulas}.

{phang}
With the block {cmd:(}{it:varlist2} {cmd:=} {it:varlist_iv}{cmd:)} the estimator is 2SLS. The VIFs are those of the second stage, computed on the regressors fitted by the first stage after the data transformation that is chosen. 
The block cannot be combined with {opt cre} and {opt gls()}.

{phang}
{opt gls(#)} selects the FGLS estimator. {cmd:gls(1)} is designed for small N and large T. Alone or with {opt ols}, it is the Parks-Kmenta estimator of {helpb xtgls} and takes the options {opt panels()} and {opt corr()}. 
{cmd:gls(1) fe} and {cmd:gls(1) re} are the fixed- and random-effects estimators with AR(1) disturbances of {helpb xtregar}. {opt be}, {opt cre}, {opt fd} and {opt mwfe()} are not allowed with {cmd:gls(1)}. 
{cmd:gls(2)} is the Kiefer-Wooldridge estimator of {helpb xtgls2}, designed for large N and small T, and takes the option {opt cov()}; 
the transformation is then chosen with {opt ols} (pooled FGLS, the default), {opt re} (random-effects FGLS), {opt fe} (fixed-effects FGLS) or {opt fd} (first-difference FGLS). 
{opt be}, {opt cre} and {opt mwfe()} are not supported by {helpb xtgls2} and give an error. {helpb xtgls2} requires N > T, where N is the number of panels and T the number of time periods.

{dlgtab:Data transformation}

{phang}
{opt ols} uses the data as they are. {opt fe} subtracts the panel means and adds back the sample mean; {opt re} applies the quasi-demeaning with the variance components of the model; {opt be} uses the panel means; 
{opt cre} is the RE transformation of the regressors and of their panel means; {opt fd} takes the first differences. 
The variance components of {opt re} and {opt cre} are computed by {cmd:xtvif} with the Swamy-Arora procedure.

{phang}
{opt mwfe(fxterms)} absorbs the fixed-effect terms. With one term the result is the one-way fixed-effects model, 
with two terms the TWFE model (typically the panel and the time variables), and with three or more terms the MWFE model.

{phang}
{opt fd} has no constant when all regressors are exogenous: the VIFs are those of the OLS of the first differences without constant, and they are uncentered. 
With instruments the 2SLS of the first differences has a constant (default), as in {cmd:xtivreg, fd}, and the VIFs are centered; with {opt noconstant} they are uncentered.

{dlgtab:FGLS}

{phang}
{opt panels(string)} and {opt corr(string)} are the options {cmd:panels()} and {cmd:corr()} of {helpb xtgls}, used with {cmd:gls(1) ols} only.

{phang}
{opt cov(string)} the option {cmd:cov()} of {helpb xtgls2}; abbreviations such as {cmd:p(c)} and {cmd:c(a)} are accepted.

{phang}
{opt estopts(string)} passes other options to {helpb xtgls}, {helpb xtregar} or {helpb xtgls2}. For example, {cmd:estopts(igls)} requests the iterated GLS of {helpb xtgls} or {helpb xtgls2}, 
and {cmd:estopts(rhotype(tscorr) twostep)} or {cmd:estopts(rhof(0.3))} set how {helpb xtregar} obtains rho.

{dlgtab:Constant}

{phang}
{opt noconstant} removes the constant from the model and from the auxiliary regressions. The centered VIF is not defined without a constant, so the VIFs are uncentered and the table has no {cmd:_cons} row. 
With {cmd:gls(1) ols} and {cmd:gls(2)} the option is passed to the estimation command. It is not allowed with {opt fe}, {opt mwfe()} and {cmd:gls(1) fe}, whose transformed data include the sample mean, 
nor with {opt re}, {opt cre} and {cmd:gls(1) re}.

{dlgtab:Sample and algorithm}

{phang}
{opt keepsingleton} keeps the groups with one observation, see {help xtvif##remarks:Remarks}. The default is to drop them.

{phang}
{opt tolerance(#)} and {opt iterate(#)} control the Halperin alternating projections used when two or more fixed-effect terms are absorbed. The criterion is the largest change of the transformed variables between two iterations relative to their scale.

{phang}
{opt log} and {opt nolog} display or suppress the log of the iterations.

{dlgtab:VIF type}

{phang}
{opt uncentered} requests the uncentered VIF, where the auxiliary regressions are not computed on deviations from the mean and the (transformed) constant is one of the regressors. 
The VIF of the constant is reported in the row {cmd:_cons}, as the official {cmd:vif, uncentered} does, and the mean VIF includes it. 
It is used automatically for {opt re}, {opt cre} and the FGLS estimators other than {cmd:gls(1) fe}, whose transformed constant is in general not constant, and for models without constant. 
In the latter case {cmd:xtvif} displays the message {it:note: the model has no constant; the VIFs are uncentered}. 
It is not allowed with {opt fe}, {opt mwfe()} and {cmd:gls(1) fe}: the transformed data include the sample mean, so the uncentered VIF would be misleading. These estimators report the centered VIF.

{pstd}
The table lists the regressors in decreasing order of the VIF, as {cmd:vif} does, and {cmd:r()} stores them in the same order.


{marker standalone}{...}
{title:Stand-alone use}

{pstd}
For all estimators except FGLS {cmd:xtvif} transforms the data itself and runs no estimation command. The variance components of {opt re} and {opt cre} are also computed by {cmd:xtvif}.

{pstd}
The FGLS estimators need the estimated error covariance matrix. {cmd:xtvif} builds the estimation command from the varlist, {cmd:if}, {cmd:in}, {it:weight} and the options, runs it quietly, and then works as after that command. 
The estimation results that were in memory are restored when {cmd:xtvif} ends. The command that is run is:

{p2colset 8 24 26 2}{...}
{p2col :{bf:Options}}{bf:Estimation command that is run}{p_end}
{p2line}
{p2col :{cmd:gls(1) ols}}{helpb xtgls}, with {opt panels()} and {opt corr()}{p_end}
{p2col :{cmd:gls(1) fe}}{helpb xtregar}{cmd:, fe}{p_end}
{p2col :{cmd:gls(1) re}}{helpb xtregar}{cmd:, re}{p_end}
{p2col :{cmd:gls(2) ols}}{helpb xtgls2}{cmd:, pgls}{p_end}
{p2col :{cmd:gls(2) re}}{helpb xtgls2}{cmd:, regls}{p_end}
{p2col :{cmd:gls(2) fe}}{helpb xtgls2}{cmd:, fegls}{p_end}
{p2col :{cmd:gls(2) fd}}{helpb xtgls2}{cmd:, fdgls}{p_end}
{p2line}
{p2colreset}{...}


{marker usage}{...}
{title:Use after an estimation command}

{pstd}
If {cmd:xtvif} is typed without a varlist, it reads the model of the preceding command. The estimation sample is {cmd:e(sample)} and the weights are {cmd:e(wtype)} and {cmd:e(wexp)}, 
so {cmd:if}, {cmd:in}, weights and the model options are not allowed; the only option is {opt uncentered}. The variables of the linear estimators and of {helpb xtregar} come from the command line stored in {cmd:e(cmdline)}. 
For the CRE and 2SLS estimators and for {helpb xtgls} and {helpb xtgls2} they come from the columns of {cmd:e(b)}, from {cmd:e(endog)} or {cmd:e(instd)} (endogenous variables), 
and from {cmd:e(exog)} or {cmd:e(inexog)} and {cmd:e(exexog)} (exogenous variables and instruments).

{pstd}
The regressors are listed in decreasing order of the VIF, and {cmd:xtvif, uncentered} adds the row {cmd:_cons} when the model has a constant. 
After an estimation without constant (for example {cmd:regress, noconstant}) the VIFs are uncentered without need of the option, and {cmd:xtvif} displays a note. 
After {cmd:xtreg, re}, {cmd:xtreg, cre}, {cmd:xtivreg, re}, {cmd:xtregar, re}, {cmd:xtgls} and {cmd:xtgls2} the VIFs are also uncentered without the option. 
The option is not allowed after an estimation with the within transformation or absorbed fixed effects ({cmd:xtreg, fe}, {cmd:xtregar, fe}, {cmd:areg}, {cmd:reghdfe}, {cmd:xtivreg, fe}, {cmd:xtivreg2, fe} and {cmd:ivregress} with {cmd:absorb()}).

{pstd}
The estimator is identified as follows:

{p2colset 8 38 40 2}{...}
{p2col :{bf:Previous command}}{bf:Model used by xtvif}{p_end}
{p2line}
{p2col :{it:Exogenous regressors}}{p_end}
{p2col :{cmd:regress}}OLS; uncentered if {cmd:noconstant} was specified{p_end}
{p2col :{cmd:xtreg, fe}}FE; with {cmd:absorb()}, the panel variable plus the absorbed variables{p_end}
{p2col :{cmd:xtreg, re}}RE, with the variance components taken from {cmd:e(sigma_u)} and {cmd:e(sigma_e)}{p_end}
{p2col :{cmd:xtreg, be}}BE, on the panel means (one row per panel); weights are not allowed{p_end}
{p2col :{cmd:xtreg, cre}}CRE (Stata 19), RE transformation of the regressors and of their panel means{p_end}
{p2col :{cmd:areg}, {cmd:reghdfe}}FE, TWFE or MWFE according to the number of terms in {cmd:absorb()}; interactions of categorical variables are allowed{p_end}
{p2col :{cmd:xtgls}}FGLS, with {cmd:e(Sigma)} and {cmd:e(rho)}{p_end}
{p2col :{cmd:xtregar, fe}}FE-AR1, with {cmd:e(rho_ar)}; centered VIF{p_end}
{p2col :{cmd:xtregar, re}}RE-AR1, with {cmd:e(rho_ar)}, {cmd:e(sigma_u)} and {cmd:e(sigma_e)}{p_end}
{p2col :{cmd:xtgls2}}FGLS ({cmd:pgls}, {cmd:regls}, {cmd:fegls}, {cmd:fdgls}), with {cmd:e(Omega0)}{p_end}

{p2col :{it:Endogenous regressors}}{p_end}
{p2col :{cmd:ivregress 2sls}}2SLS; with {cmd:absorb()} (Stata 19), FE, TWFE or MWFE according to the number of terms{p_end}
{p2col :{cmd:ivreg2}}2SLS; the estimator must be 2SLS (model {cmd:iv}){p_end}
{p2col :{cmd:xtivreg}}2SLS with the FE, RE (G2SLS), BE or FD transformation, according to the estimator{p_end}
{p2col :{cmd:xtivreg2}}2SLS with the FE or FD transformation{p_end}
{p2line}
{p2colreset}{...}

{pstd}
Other commands, {cmd:xtreg, mle}, {cmd:ivregress liml} and {cmd:gmm}, {cmd:ivreg2} with an estimator other than 2SLS or with {cmd:partial()}, {cmd:xtivreg} with {cmd:ec2sls}, 
and absorbed continuous variables or slopes give an error.


{marker theory}{...}
{title:Methods and formulas}

{pstd}
Consider linear panel data model:

{p 8 8 2}y_it = x_it'*beta + w_it, w_it = u_i + v_t + e_it{p_end}

{pstd}
For regressor k, the VIF is 1 / (1 - R_k^2), where R_k^2 is the R-squared of the regression of the (transformed) regressor k on the other (transformed) regressors. 
{cmd:xtvif} does not run the K auxiliary regressions; it uses the equivalent identity VIF_k = [R^-1]_kk, 
where R is the weighted correlation matrix of the transformed regressors (centered VIF), 
or the cross-product matrix X'WX of the transformed regressors and constant, scaled to have a unit diagonal (uncentered VIF). 
Collinear regressors are detected from this matrix.

{pstd}
{bf:Exogenous regressors.} Transformations by estimator, where the bar denotes the weighted mean:

{p2colset 8 18 20 2}{...}
{p2col :{bf:Estimator}}{bf:Transformed variable}{p_end}
{p2line}
{p2col :OLS}x{p_end}
{p2col :FE}x - mean_i(x) + mean(x){p_end}
{p2col :RE}x - theta_i mean_i(x), theta_i = 1 - sqrt(s_e^2 / (T_i s_u^2 + s_e^2)); the constant is 1 - theta_i{p_end}
{p2col :BE}mean_i(x), one row per panel{p_end}
{p2col :CRE}as RE, applied to x and to the panel means mean_i(x), which are the columns of the equation {cmd:xt_means} of {cmd:e(b)}{p_end}
{p2col :MWFE}x with the fixed-effect terms removed by Halperin alternating projections, plus mean(x){p_end}
{p2col :FD}x_t - x_(t-1), on the observations that have a first difference{p_end}
{p2line}
{p2colreset}{...}

{pstd}
The constant of the auxiliary regression is 1 for OLS, FE, BE, TWFE, MWFE and 2SLS, and the centered VIF does not depend on it. 
In RE and CRE the constant of the transformed model is the variable 1 - theta_i. It is one of the regressors of the auxiliary regressions of the uncentered VIF, and its VIF is reported as {cmd:_cons}. 
The first differences of exogenous regressors have no constant.

{pstd}
{bf:Variance components.} In stand-alone use the variance components of RE and CRE are computed with the Swamy-Arora procedure. 
Let N be the number of observations, n the number of panels, K_w the rank of the within regression and K_b the rank of the between regression (constant included). 
The idiosyncratic variance is s_e^2 = SSR_w / (N - n - K_w), where SSR_w is the sum of squared residuals of the within regression.{p_end}

{p 8 8 2}Exogenous regressors, as in {cmd:xtreg, re}: s_u^2 = max{c -(}0, SSR_b / (n - K_b) - s_e^2 / T_h{c )-}, where SSR_b is the sum of squared residuals of the between regression (one observation per panel) 
and T_h the harmonic mean of the T_i.{p_end}

{p 8 8 2}2SLS, following {it:Methods and formulas} of {cmd:xtivreg}: s_u^2 = max{c -(}0, (sum_i T_i ub_i^2 - (n - K_b) s_e^2) / (N - r){c )-}, 
where ub_i are the residuals of the between 2SLS regression weighted by T_i and r = trace{c -(}(sum_i T_i z_i z_i')^-1 (sum_i T_i^2 z_i z_i'){c )-}, z_i being the panel means of the regressors and the constant.{p_end}

{pstd}
An interaction {it:a}{cmd:#}{it:b} is one fixed effect for each combination of the values of {it:a} and {it:b} that occurs in the estimation sample.

{pstd}
Unbalanced panels are handled exactly: theta_i uses the number of observations T_i of each panel and the alternating projections do not require a balanced design.

{pstd}
{bf:Feasible GLS.} The model is y = X b + w with E(ww') = Sigma_big. {cmd:xtvif} checks the regressors of the weighted regression y* = X* b + w*, X* = C^-1 X, where C C' = Sigma_big. 
Because the VIF depends on the transformed regressors only through X*'X* = X' Sigma_big^-1 X, {cmd:xtvif} computes this matrix directly, 
with a generalized inverse when the estimated covariance matrix is singular (for example {cmd:xtgls, panels(correlated)} with fewer periods than panels).

{p 8 8 2}{cmd:xtgls}: Sigma_big = Sigma (N x N, {cmd:e(Sigma)}) kron Gamma(rho). The inverse of Gamma(rho) is applied through the Prais-Winsten transformation of each panel, 
x*_it = x_it - rho_i x_i,t-1 for t > 1 and x*_i1 = sqrt(1 - rho_i^2) x_i1, where rho_i is the common {cmd:e(rho)} for {cmd:corr(ar1)}, the panel-specific values listed in {cmd:e(rho)} for {cmd:corr(psar1)}, and 0 for {cmd:corr(independent)}. 
{cmd:e(Sigma)} is the covariance matrix of the transformed innovations. When |rho_i| >= 1 the first observation of the panel gets weight 0, as in {cmd:xtgls}.{p_end}

{p 8 8 2}{cmd:xtgls2}: the error covariance matrix Omega ({cmd:e(Omega0)}) is T x T, where T is the number of distinct time values of the sample. 
Panel i, observed in a subset of the periods, has Omega_i = the sub-matrix of Omega for the periods of the panel. {cmd:pgls} and {cmd:regls} use the original data, 
{cmd:fegls} the data multiplied by the Helmert matrix H_i of order T_i - 1 of the periods of the panel, with the covariance matrix H_i (S_i Omega S_i') H_i', where Omega is the T x T matrix {cmd:e(Omega)}; 
with {cmd:fdgls} the regressors named in {cmd:e(b)} (D.x) and the sample are already first differences and Omega_D ({cmd:e(Omega0)}) is applied to the periods that have a difference. 
The Gram matrix is the sum over i of (M_i X_i)'(Omega_i)^-1(M_i X_i).{p_end}

{pstd}
For FGLS the constant of the transformed model is the transformed constant C^-1*j_T, which is not constant, and it is one of the regressors of the auxiliary regressions. 
The VIF is therefore uncentered, as for {opt re}, and the VIF of the transformed constant is reported as {cmd:_cons}. {cmd:fegls}, {cmd:fdgls} and {cmd:noconstant} models have no constant.

{pstd}
{bf:AR(1) disturbances} ({cmd:gls(1) fe}, {cmd:gls(1) re} and {helpb xtregar}). The disturbance is e_it = rho*e_(i,t-1) + eta_it, and rho is {cmd:e(rho_ar)}. 
Each panel gets the Baltagi-Wu transformation, which allows unequally spaced observations. With {it:d} the number of periods (in units of the {cmd:xtset} delta) since the previous observation of the panel,{p_end}

{p 8 8 2}x*_it = sqrt(1 - rho^2) x_it for the first observation of the panel, and{break}
x*_it = sqrt((1 - rho^2) / (1 - rho^(2{it:d}))) (x_it - rho^{it:d} x_(i,t-{it:d})) for the following ones.{p_end}

{p 8 8 2}FE-AR1: the first observation of each panel is excluded and x* - mean_i(x*) + mean(x*) is used, with a constant equal to 1. The VIF is centered. 
With gaps in the time variable the transformed fixed effect is not exactly constant within panel; {cmd:xtvif} follows the within regression of {helpb xtregar}.{p_end}

{p 8 8 2}RE-AR1: with c* the transformed constant, g_i = c*_i / sqrt(1 - rho^2), s_mu = {cmd:e(sigma_u)} sqrt(1 - rho^2) and s_e = {cmd:e(sigma_e)},{break}
x**_i = x*_i - theta_i g_i (g_i' x*_i) / (g_i' g_i), theta_i = 1 - s_e / sqrt((g_i' g_i) s_mu^2 + s_e^2).{break}
The constant is transformed in the same way, and the VIF is uncentered.{p_end}

{pstd}
{bf:Two-stage least squares.} The dependent variable, the exogenous regressors, the endogenous regressors and all the instruments are first transformed as in the estimator that is used 
(none for pooled 2SLS, the within transformation for FE, the theta transformation for RE, the panel means for BE, the first differences for FD, the absorption of the fixed effects for TWFE and MWFE). 
For RE the transformation uses the variance components described above. 
With X the transformed regressors and Z the transformed exogenous variables (the included exogenous regressors, the excluded instruments and the constant), 
the second stage regresses y on X_hat = P_Z X, P_Z = Z (Z'Z)^-1 Z'. {cmd:xtvif} computes the VIFs of the columns of X_hat from the cross-product matrix X_hat'X_hat = (X'Z)(Z'Z)^-1(Z'X), so X_hat itself is not formed. 
The exogenous regressors are their own fitted values. A large VIF of a fitted endogenous regressor points to weak instruments or to a strong correlation with the exogenous regressors.


{marker weights}{...}
{title:Weights}

{pstd}
Weights enter all means, cross products and projections. Weights must be positive: observations with zero weight are dropped, negative weights give an error and frequency weights must be integers. 
{cmd:aweight}s and {cmd:pweight}s give the same VIF, and the scale of the weights does not matter. 
The requirements follow those of the estimation commands:

{p2colset 8 24 26 2}{...}
{p2col :{bf:Model}}{bf:Weights}{p_end}
{p2line}
{p2col :{opt ols}}{cmd:fweight}, {cmd:aweight}, {cmd:pweight}, {cmd:iweight}{p_end}
{p2col :{opt fe}}{cmd:fweight}, {cmd:aweight}, {cmd:pweight}; constant within panel, as in {helpb xtreg}{p_end}
{p2col :{opt re}, {opt be}, {opt cre}}not allowed, as in {helpb xtreg}{p_end}
{p2col :{opt mwfe()}, {opt fd}}{cmd:fweight}, {cmd:aweight}, {cmd:pweight}; may vary within panel{p_end}
{p2col :{cmd:gls(1) fe}}{cmd:fweight}, {cmd:aweight}; constant within panel, and only with {cmd:rhotype(regress)}, {cmd:rhotype(freg)} or {cmd:rhof()}, as in {helpb xtregar}{p_end}
{p2col :{cmd:gls(1) re}}not allowed, as in {helpb xtregar}{p_end}
{p2col :{helpb xtgls}, {helpb xtgls2}}{cmd:aweight}, {cmd:pweight}; the data are multiplied by the square root of the weights before the transformation{p_end}
{p2col :2SLS}as the transformation that is used{p_end}
{p2line}
{p2colreset}{...}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Singleton groups.} For the fixed-effect models ({opt fe} and {opt mwfe()}) groups that consist of one observation carry no within variation. 
They are dropped iteratively, because dropping a singleton can create new singleton groups in other dimensions, as in {helpb reghdfe}. 
The number of dropped observations is reported above the table. {opt keepsingleton} keeps them. 
If no observation is left, {cmd:xtvif} stops with the error {err:no observations left after dropping singletons}. 
Singletons are not dropped for {opt ols} and {opt re}, nor for the BE, CRE, FD and FGLS estimators.

{pstd}
{bf:Nested fixed effects.} Before the alternating projections, the fixed-effect terms are checked in pairs. If every group of one term lies within a single group of another term (for example, firms within industries), 
the coarser term is redundant and is omitted with the message:

{p 8 8 2}{bf:industry} omitted because {bf:firm} is nested within it{p_end}

{pstd}
{bf:Collinearity.} The columns of the transformed model are examined in the order of the model, the constant first. A column that is a linear combination of the preceding columns, 
for example a variable that does not change over time under {opt fe}, is omitted and listed above the table:

{p 8 8 2}{bf:1979.year} omitted because of collinearity{p_end}

{pstd}
If fewer than two regressors remain, the VIF is not computed and {cmd:xtvif} states that the model has only one regressor.

{pstd}
{bf:Factor variables.} Base levels are omitted silently. In an interaction without the main effects, for example {it:a}{cmd:#c.}{it:x} or {it:a}{cmd:#}{it:b}, 
terms marked as base ({cmd:b.}) that the model estimates are kept, as {helpb regress} does.

{pstd}
{bf:Correlated random effects.} In stand-alone use {cmd:xtvif} adds the panel means of the regressors over the estimation sample and omits the means that are collinear with the constant, the regressors or the preceding means 
(for example the means of the time-invariant variables and, in balanced panels, of the time dummies). After {cmd:xtreg, cre} the regressors are the columns of the equation {cmd:xit_vars} of {cmd:e(b)} 
and the means those of the equation {cmd:xt_means}; omitted and base columns are not used, and the variance components are {cmd:e(sigma_u)} and {cmd:e(sigma_e)}. 
Every column, the means and the constant included, gets the RE transformation, and the VIF is uncentered.

{pstd}
{bf:First differences.} With {opt fd}, and after {cmd:xtivreg, fd} and {cmd:xtivreg2, fd}, the regressors, the endogenous variables and the instruments are shown with the difference operator ({cmd:D.}). 
The observations without a first difference are excluded. With exogenous regressors the VIFs of {opt fd} equal those of {cmd:vif, uncentered} after {cmd:regress} of the first differences with {cmd:noconstant}. 
The 2SLS of the first differences corresponds to {cmd:ivregress 2sls} on the differenced variables: the VIFs are centered when there is a constant and uncentered without it.

{pstd}
{bf:The constant.} The uncentered VIF treats the (transformed) constant as a regressor and reports its VIF in the row {cmd:_cons}, which is sorted with the other rows, included in the mean VIF and stored in {cmd:r()}. 
The centered VIF and the models without constant have no {cmd:_cons} row.

{pstd}
{bf:2SLS with fixed effects.} Whenever fixed effects are absorbed (the panel variable of {cmd:xtivreg, fe} and {cmd:xtivreg2, fe} or {cmd:absorb()}), the model has a constant even if {cmd:e(b)} does not list it.

{pstd}
{bf:FGLS and unbalanced panels.} {cmd:xtgls2} may be used with balanced or unbalanced panels. {cmd:xtgls} needs a balanced panel with the same time values in every panel, 
otherwise {cmd:xtvif} stops with the error {err:xtgls: the panel is not balanced}. 
The command reads {cmd:e(rho)} as a string, so its precision is the precision with which {cmd:xtgls} stores it.


{marker examples}{...}
{title:Examples}

{pstd}Arellano-Bond data{p_end}
{phang2}. {stata webuse abdata, clear}{p_end}

{pstd}{it:Exogenous regressors}: stand-alone use{p_end}
{phang2}. {stata xtvif n k w ys, ols}{p_end}
{phang2}. {stata xtvif n k w ys, ols uncentered}{p_end}
{phang2}. {stata xtvif n k w ys, ols nocons}{p_end}
{phang2}. {stata xtvif n k w ys, fe}{p_end}
{phang2}. {stata xtvif n k w ys, re}{p_end}
{phang2}. {stata xtvif n k w ys, be}{p_end}
{phang2}. {stata xtvif n k w ys ind i.year, cre}{p_end}
{phang2}. {stata xtvif n k w ys, fd}{p_end}
{phang2}. {stata xtvif n k w ys, mwfe(id year)}{p_end}

{pstd}More than two fixed-effect terms, and interactions of categorical variables{p_end}
{phang2}. {stata gen byte g3 = mod(id + year, 5)}{p_end}
{phang2}. {stata xtvif n k w ys, mwfe(id year g3)}{p_end}
{phang2}. {stata xtvif n k w ys, mwfe(id g3#year)}{p_end}

{pstd}With a factor variable and a time-series operator{p_end}
{phang2}. {stata xtvif n l.n k w i.year, fe}{p_end}

{pstd}Weights; for {opt fe} the weight must be constant within firm{p_end}
{phang2}. {stata xtvif n k w ys [aw=emp], ols}{p_end}
{phang2}. {stata `"bysort id (year): gen double w0 = emp[1]"'}{p_end}
{phang2}. {stata xtvif n k w ys [aw=w0], fe}{p_end}

{pstd}{it:Exogenous regressors}: FGLS of {helpb xtgls2} (large N, small T){p_end}
{phang2}. {stata xtvif n w k ys, gls(2) ols}{p_end}
{phang2}. {stata xtvif n w k ys, gls(2) ols nocons}{p_end}
{phang2}. {stata xtvif n w k ys, gls(2) fe}{p_end}
{phang2}. {stata xtvif n w k ys, gls(2) re cov(ar1)}{p_end}
{phang2}. {stata xtvif n w k ys if year > 1977 & year < 1983, gls(2) fd}{p_end}

{pstd}{it:Exogenous regressors}: FGLS of {helpb xtgls} (small N, large T){p_end}
{phang2}. {stata webuse invest2, clear}{p_end}
{phang2}. {stata xtset company time}{p_end}
{phang2}. {stata xtvif invest market stock, gls(1) panels(hetero) corr(ar1)}{p_end}
{phang2}. {stata xtvif invest market stock, gls(1) p(c) c(a)}{p_end}
{phang2}. {stata xtvif invest market stock, gls(1) p(c) c(a) nocons}{p_end}

{pstd}{it:Exogenous regressors}: FE-AR1 and RE-AR1 of {helpb xtregar} (large T){p_end}
{phang2}. {stata webuse grunfeld, clear}{p_end}
{phang2}. {stata xtvif invest mvalue kstock, gls(1) fe}{p_end}
{phang2}. {stata xtvif invest mvalue kstock, gls(1) re}{p_end}
{phang2}. {stata xtvif invest mvalue kstock, gls(1) re estopts(rhotype(tscorr))}{p_end}
{phang2}. {stata xtregar invest mvalue kstock, fe}{p_end}
{phang2}. {stata xtvif}{p_end}

{pstd}{it:Exogenous regressors}: after an estimation command{p_end}
{phang2}. {stata webuse abdata, clear}{p_end}
{phang2}. {stata regress n k w ys}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtvif, uncentered}{p_end}
{phang2}. {stata regress n k w ys, noconstant}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtreg n k w ys, re}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtreg n k w ys, be}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtreg n k w ys ind i.year, cre}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtreg n k w ys, fe absorb(year)}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata reghdfe n k w ys, absorb(id year)}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtgls2 n w k ys, fegls}{p_end}
{phang2}. {stata xtvif}{p_end}

{pstd}{it:Endogenous regressors} (2SLS): stand-alone use{p_end}
{phang2}. {stata xtvif n k (w = ys emp)}{p_end}
{phang2}. {stata xtvif n k (w = ys emp), fe}{p_end}
{phang2}. {stata xtvif n k (w = ys emp), re}{p_end}
{phang2}. {stata xtvif n k (w = ys emp), be nocons}{p_end}
{phang2}. {stata xtvif n k (w = ys emp), fd}{p_end}
{phang2}. {stata xtvif n k (w = ys emp), fd nocons}{p_end}
{phang2}. {stata xtvif n k (w = ys emp), mwfe(id year)}{p_end}

{pstd}{it:Endogenous regressors} (2SLS): after an estimation command{p_end}
{phang2}. {stata ivregress 2sls n k (w = ys emp)}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtivreg n k (w = ys emp), fe}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtivreg n k (w = ys emp), re}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata ivregress 2sls n k (w = ys emp), absorb(id year)}{p_end}
{phang2}. {stata xtvif}{p_end}

{pstd}Stored results{p_end}
{phang2}. {stata xtvif n k w ys, fe}{p_end}
{phang2}. {stata return list}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtvif} stores the following in {cmd:r()}, in the same layout as {helpb regress postestimation##vif:estat vif}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(vif_}{it:#}{cmd:)}}VIF of the {it:#}th row of the table (decreasing order){p_end}
{synopt:{cmd:r(vif_mean)}}mean VIF (the {cmd:_cons} row included in the uncentered VIF){p_end}
{synopt:{cmd:r(vif_min)}}smallest VIF of the rows of the table{p_end}
{synopt:{cmd:r(vif_max)}}largest VIF of the rows of the table{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(name_}{it:#}{cmd:)}}name of the {it:#}th row; {cmd:_cons} for the constant of the uncentered VIF{p_end}
{synopt:{cmd:r(vif_type)}}{cmd:centered} or {cmd:uncentered}{p_end}
{synopt:{cmd:r(model)}}data transformation: {cmd:ols}, {cmd:fe}, {cmd:re}, {cmd:be}, {cmd:cre}, {cmd:twfe}, {cmd:mwfe} or {cmd:fd}{p_end}
{synopt:{cmd:r(estimator)}}{cmd:2sls} for the 2SLS estimators, {cmd:fgls} for the FGLS estimators and empty otherwise{p_end}
{p2colreset}{...}


{marker citation}{...}
{title:Citation}

{p 4 8 2}{cmd:xtvif} is not an official Stata command.
It is a free contribution to the research community.
Please cite it as such: {p_end}

{p 8 8 2}Manh Hoang-Ba, 2026. XTVIF: Stata module to compute variance inflation factors for estimators of linear panel data models. 
{browse "https://ideas.repec.org/c/boc/bocode/s460087.html":https://ideas.repec.org/c/boc/bocode/s460087.html"}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Manh Hoang-Ba, {browse "https://manhb94econometrics.wordpress.com/"}

{pstd}
{browse "mailto:hbmanh9492@gmail.com":hbmanh9492@gmail.com}


{marker references}{...}
{title:References}

{phang}
Baltagi, B. H. 2021. {it:Econometric Analysis of Panel Data}. 6th ed. Cham: Springer.

{phang}
Baltagi, B. H., and P. X. Wu. 1999. Unequally spaced panel data regressions with AR(1) disturbances. {it:Econometric Theory} 15: 814-823.

{phang}
Correia, S. 2017. Linear models with high-dimensional fixed effects: An efficient and feasible estimator. Working paper.

{phang}
Halperin, I. 1962. The product of projection operators. {it:Acta Scientiarum Mathematicarum (Szeged)} 23: 96-99.

{phang}
Mundlak, Y. 1978. On the pooling of time series and cross section data. {it:Econometrica} 46: 69-85.

{phang}
Wooldridge, J. M. 2010. {it:Econometric Analysis of Cross Section and Panel Data}. 2nd ed. Cambridge, MA: MIT Press.


{title:Also see}

{phang}
{helpb regress postestimation##vif:estat vif}, {helpb regress}, {helpb xtreg}, {helpb areg}, {helpb xtgls}, {helpb xtregar}, {helpb ivregress}, {helpb xtivreg}, {helpb xtset}, 
{helpb reghdfe} (if installed), {helpb xtgls2}(if installed), {helpb ivreg2} (if installed), {helpb xtivreg2} (if installed)

