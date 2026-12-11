{smcl}
{* *! version 0.0.1  10dec2026}{...}
{* *! Manh Hoang-Ba, hbmanh9492@gmail.com}{...}

help for {helpb xtvif}{right:Manh Hoang-Ba (hbmanh9492@gmail, {browse "https://www.youtube.com/@manhb.econometrics":Youtube}, {browse "https://www.facebook.com/ManhHB94/":Facebook}, {browse "https://manhb94econometrics.wordpress.com":Website})}

{title:Title}

{p2colset 5 15 17 2}{...}
{p2col :{bf:xtvif} {hline 2}}Variance inflation factors for OLS-based estimators in linear panel data models{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{pstd}Stand-alone use

{p 8 16 2}{cmd:xtvif} {depvar} {indepvars} {ifin} [{it:{help weight:weight}}] [{cmd:,} {it:model} {it:options}]

{pstd}After an estimation command ({helpb regress}, {helpb xtreg}, {helpb areg} or {helpb reghdfe})

{p 8 16 2}{cmd:xtvif} [{cmd:,} {it:options}]


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtvif} computes variance inflation factors (VIFs) for OLS-based estimators in linear panel data models, such as pooled OLS, fixed effects (FE), random effects (RE), two-way fixed effects (TWFE), and multi-way fixed effects (MWFE). 
These estimators can be expressed as OLS regressions on appropriately transformed data, and {cmd:xtvif} computes VIFs based on the corresponding transformed regressors. Unlike conventional VIF calculations based on the original regressors, 
this approach measures multicollinearity in the actual regression model underlying each estimator. The command supports high-dimensional fixed effects, categorical interactions, and weighted estimation. 
It can be used independently or after standard STATA estimation commands, such as {helpb regress}, {helpb xtreg}, {helpb areg}, and {helpb reghdfe}.


{marker options}{...}
{title:Options}

{synoptset 25 tabbed}{...}
{synopthdr:model}
{synoptline}
{syntab:Model}
{synopt:{opt ols}}pooled OLS; the default{p_end}
{synopt:{opt fe}}within estimator, effects of the {cmd:xtset} panel variable{p_end}
{synopt:{opt re}}random-effects GLS estimator{p_end}
{synopt:{opt mwfe}{cmd:(}{help xtvif##fxterms:{it:fxterms}}{cmd:)}}absorb one or more fixed-effect terms; {cmd:hdfe()} is a synonym{p_end}

{syntab:Sample and algorithm}
{synopt:{opt keepsing:leton}}do not drop singleton groups{p_end}
{synopt:{opt tol:erance(#)}}convergence criterion of the alternating projections; default is {cmd:tolerance(1e-8)}{p_end}
{synopt:{opt iter:ate(#)}}maximum number of iterations; default is {cmd:iterate(300)}{p_end}
{synopt:{opt log}}display the iteration log; default for stand-alone use{p_end}
{synopt:{opt nolog}}suppress the iteration log; default after an estimation command{p_end}
{synoptline}
{p2colreset}{...}

{synoptset 25 tabbed}{...}
{synopthdr:options}
{synoptline}
{syntab:VIF}
{synopt:{opt noc:onstants}}no constant term; implies {opt uncentered}{p_end}
{synopt:{opt un:centered}}uncentered VIF; the default for {opt re} and {opt noconstants}{p_end}
{synopt:{opt sort}}display and store the regressors in decreasing order of the VIF{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}
{indepvars} may contain factor variables; see {help fvvarlist}.{p_end}
{p 4 6 2}
{depvar} and {indepvars} may contain time-series operators; see {help tsvarlist}.{p_end}
{p 4 6 2}
{cmd:fweight}s, {cmd:aweight}s, {cmd:pweight}s and {cmd:iweight}s may be allowed; see {help xtvif##weights:Weights}.{p_end}
{p 4 6 2}
{cmd:xtvif} requires Stata 13 or newer. {opt fe} and {opt re} require the data to be {cmd:xtset}; see {helpb xtset:[XT] xtset}.{p_end}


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

{dlgtab:Model}

{phang}
{opt ols}, {opt fe}, {opt re} and {opt mwfe(fxterms)} choose the estimator. If none is specified, {opt ols} is used. 
The first variable of the varlist is the dependent variable. It does not enter the VIF of {opt ols}, {opt fe} and {opt mwfe()}, 
but it defines the estimation sample, and with {opt re} it is used to estimate the variance components, see {help xtvif##theory:Methods and formulas}.

{phang}
{opt mwfe(fxterms)} absorbs the fixed-effect terms. With one term the result is the one-way fixed-effects model, 
with two terms the TWFE model (typically the panel and the time variables), and with three or more terms the MWFE model.

{dlgtab:VIF}

{phang}
{opt noconstants} removes the constant from the auxiliary regressions. Because the centered VIF is not defined without a constant, {opt uncentered} is implied.

{phang}
{opt uncentered} requests the uncentered VIF, where the auxiliary regressions are not computed on deviations from the mean and the (transformed) constant is one of the regressors.
For {opt re} the uncentered VIF is the default.

{phang}
{opt sort} displays the regressors in decreasing order of the VIF, as {cmd:estat vif} does; the {cmd:r(vif_}{it:#}{cmd:)} and {cmd:r(name_}{it:#}{cmd:)} are numbered in the same order. 
By default the regressors keep the order in which they were typed.

{dlgtab:Sample and algorithm}

{phang}
{opt keepsingleton} keeps the groups with one observation, see {help xtvif##remarks:Remarks}. The default is to drop them.

{phang}
{opt tolerance(#)} and {opt iterate(#)} control the alternating projections used when two or more fixed-effect terms are absorbed. The criterion is the largest change of the transformed variables between two iterations relative to their scale.

{phang}
{opt log} and {opt nolog} display or suppress the log of the iterations. When {cmd:xtvif} is used after an estimation command, the default is {opt nolog}.


{marker usage}{...}
{title:Use after an estimation command}

{pstd}
If {cmd:xtvif} is typed without a varlist, it reads the model of the preceding command. The estimation sample is {cmd:e(sample)} and the weights are {cmd:e(wtype)} and {cmd:e(wexp)}, 
so {cmd:if}, {cmd:in}, weights and the model options are not allowed. The variables come from the command line stored in {cmd:e(cmdline)}.

{pstd}
The estimator is identified as follows:

{p2colset 8 38 40 2}{...}
{p2col :{bf:Previous command}}{bf:Model used by xtvif}{p_end}
{p2line}
{p2col :{cmd:regress}}OLS; {opt noconstants} if {cmd:noconstant} was specified{p_end}
{p2col :{cmd:xtreg, fe}}FE; with {cmd:absorb()}, the panel variable plus the absorbed variables{p_end}
{p2col :{cmd:xtreg, re}}RE, with the variance components taken from {cmd:e(sigma_u)} and {cmd:e(sigma_e)}{p_end}
{p2col :{cmd:areg}, {cmd:reghdfe}}FE, TWFE or MWFE according to the number of terms in {cmd:absorb()}; interactions of categorical variables are allowed{p_end}
{p2line}
{p2colreset}{...}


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
Transformations by estimator, where the bar denotes the weighted mean:

{p2colset 8 18 20 2}{...}
{p2col :{bf:Estimator}}{bf:Transformed variable}{p_end}
{p2line}
{p2col :OLS}x{p_end}
{p2col :FE}x - mean_i(x) + mean(x){p_end}
{p2col :RE}x - theta_i mean_i(x), theta_i = 1 - sqrt(s_e^2 / (T_i s_u^2 + s_e^2)); the constant is 1 - theta_i{p_end}
{p2col :MWFE}x with the fixed-effect terms removed by alternating projections, plus mean(x){p_end}
{p2line}
{p2colreset}{...}

{pstd}
The constant of the auxiliary regression is 1 for OLS, FE, TWFE and MWFE, and the centered VIF does not depend on it. 
In RE the constant of the transformed model is the variable 1 - theta_i, and it is one of the regressors of the auxiliary regressions of the uncentered VIF. 
It is not reported.

{pstd}
An interaction {it:a}{cmd:#}{it:b} is one fixed effect for each combination of the values of {it:a} and {it:b} that occurs in the estimation sample.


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
{p2col :{opt re}}not allowed, as in {helpb xtreg}{p_end}
{p2col :{opt mwfe()}}{cmd:fweight}, {cmd:aweight}, {cmd:pweight}; may vary within panel{p_end}
{p2line}
{p2colreset}{...}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Singleton groups.} For the fixed-effect models ({opt fe} and {opt mwfe()}) groups that consist of one observation carry no within variation. 
They are dropped iteratively, because dropping a singleton can create new singleton groups in other dimensions, as in {helpb reghdfe}. 
The number of dropped observations is reported above the table. {opt keepsingleton} keeps them. 
If no observation is left, {cmd:xtvif} stops with the error {err:no observations left after dropping singletons}. 
Singletons are not dropped for {opt ols} and {opt re}.

{pstd}
{bf:Nested fixed effects.} Before the alternating projections, the fixed-effect terms are checked in pairs. If every group of one term lies within a single group of another term (for example, firms within industries), 
the coarser term is redundant and is omitted with the message:

{p 8 8 2}{bf:industry} omitted because {bf:firm} is nested within it{p_end}

{pstd}
{bf:Collinearity.} Regressors that are perfectly collinear after the transformation, for example variables that do not change over time under {opt fe}, are omitted and listed above the table:

{p 8 8 2}{bf:1979.year} omitted because of collinearity{p_end}

{pstd}
Base levels of factor variables are omitted silently. If fewer than two regressors remain, the VIF is not computed and {cmd:xtvif} states that the model has only one regressor.

{pstd}
{bf:Sample.} Observations with missing values in any variable (including the dependent variable and the fixed-effect variables) are excluded.


{marker examples}{...}
{title:Examples}

{pstd}Arellano-Bond data{p_end}
{phang2}. {stata webuse abdata, clear}{p_end}

{pstd}Stand-alone use{p_end}
{phang2}. {stata xtvif n k w ys, ols}{p_end}
{phang2}. {stata xtvif n k w ys, fe}{p_end}
{phang2}. {stata xtvif n k w ys, re}{p_end}
{phang2}. {stata xtvif n k w ys, mwfe(id year)}{p_end}
{phang2}. {stata xtvif n k w ys, mwfe(id year) uncentered sort}{p_end}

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

{pstd}After an estimation command{p_end}
{phang2}. {stata regress n k w ys}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtreg n k w ys, re}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata xtreg n k w ys, fe absorb(year)}{p_end}
{phang2}. {stata xtvif}{p_end}
{phang2}. {stata reghdfe n k w ys, absorb(id year)}{p_end}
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
{synopt:{cmd:r(vif_}{it:#}{cmd:)}}VIF of the {it:#}th regressor{p_end}
{synopt:{cmd:r(vif_mean)}}mean VIF{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(name_}{it:#}{cmd:)}}name of the {it:#}th regressor{p_end}
{synopt:{cmd:r(vif_type)}}{cmd:centered} or {cmd:uncentered}{p_end}
{synopt:{cmd:r(model)}}{cmd:ols}, {cmd:fe}, {cmd:re}, {cmd:twfe} or {cmd:mwfe}{p_end}
{p2colreset}{...}

{pstd}
Only the regressors that are not omitted are stored. Nothing is stored if fewer than two regressors remain.


{marker citation}{...}
{title:Citation}

{p 4 8 2}{cmd:xtvif} is not an official Stata command.
It is a free contribution to the research community.
Please cite it as such: {p_end}

{p 8 8 2}Manh Hoang-Ba, 2026. XTVIF: Stata module to compute variance inflation factors for OLS-based estimators in linear panel data models.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Manh Hoang-Ba, {browse "https://manhb94econometrics.wordpress.com/"}

{pstd}
hbmanh9492@gmail.com


{marker references}{...}
{title:References}

{phang}
Correia, S. 2017. Linear models with high-dimensional fixed effects: An efficient and feasible estimator. Working paper.

{phang}
Halperin, I. 1962. The product of projection operators. {it:Acta Scientiarum Mathematicarum (Szeged)} 23: 96-99.

{phang}
Wooldridge, J. M. 2010. {it:Econometric Analysis of Cross Section and Panel Data}. 2nd ed. Cambridge, MA: MIT Press.


{title:Also see}

{phang}
{helpb regress postestimation##vif:estat vif}, {helpb xtreg}, {helpb areg}, {helpb xtset}, {helpb reghdfe} (if installed)

