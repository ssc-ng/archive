{smcl}
{* *! version 0.0.1  28dec2026}{...}
{* *! Manh Hoang-Ba, hbmanh9492@gmail.com}{...}

help for {helpb xtmfe}{right:Manh Hoang-Ba ({browse "mailto:hbmanh9492@gmail.com":hbmanh9492@gmail.com})}
{right:{browse "https://www.youtube.com/@manhb.econometrics":Youtube}, {browse "https://www.facebook.com/ManhHB94/":Facebook}, {browse "https://manhb94econometrics.wordpress.com":Website}}


{title:Title}

{p2colset 5 14 16 2}{...}
{p2col :{bf:xtmfe} {hline 2}}performs GMM estimation in fixed-T dynamic panel data models with multifactor errors{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 14 2}{cmd:xtmfe} {depvar} {indepvars} {ifin} {weight} [{cmd:,} {it:options}]


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtmfe} performs GMM estimation in linear panel data models with fixed-T and unobserved multifactor error structures. The command accommodates both static and dynamic specifications,
allowing exogenous or endogenous explanatory variables to be included in the model. It also allows for cross-sectional dependence arising from unobserved common factors 
with heterogeneous factor loadings across panel units.

{p 8 8 2}{it:y_it} = sum_{it:j a_j*y_}({it:i},{it:t}-{it:j}) + {it:x_it'*b} + {it:lambda_i'*f_t} + {it:e_it}{p_end}

{pstd}
where {it:f_t} is an {it:L} x 1 vector of unobserved common factors and {it:lambda_i} are the unit-specific loadings. Lags of the dependent variable are included in the varlist with time-series operators, for example {cmd:L.y} or {cmd:L(1/2).y}.

{pstd}
Six GMM estimators reviewed by Juodis and Sarafidis (2018) are available:

{p2colset 9 18 20 2}{...}
{p2col :{opt lin}}linearized quasi-long-differenced GMM (Hayakawa, 2012){p_end}
{p2col :{opt qld}}quasi-long-differenced GMM (Ahn, Lee, and Schmidt; 2013){p_end}
{p2col :{opt qd}}quasi-differenced GMM (Holtz-Eakin, Newey, and Rosen; 1988); one factor only{p_end}
{p2col :{opt fivu}}factor IV estimator, unrestricted (Robertson and Sarafidis, 2015){p_end}
{p2col :{opt fivr}}factor IV estimator with the restrictions implied by the lags of {depvar} (Robertson and Sarafidis, 2015){p_end}
{p2col :{opt proj}}projection GMM (Hayakawa, 2012){p_end}
{p2colreset}{...}

{pstd}
The number of factors is fixed with {opt nfactors()} or selected from the data with {opt lmax()}.


{marker options}{...}
{title:Options}

{synoptset 26 tabbed}{...}
{synopthdr:options}
{synoptline}
{syntab:Model}
{synopt:{opt est(estimators)}}estimators: {opt lin qld qd fivu fivr proj} or {opt all}; default is {cmd:est(all)}{p_end}
{synopt:{opt gmm:vars}{cmd:(}{help xtmfe##gmm_spec:{it:gmm_spec}}{cmd:)}}GMM-style instruments; can be specified more than once{p_end}
{synopt:{opt iv:vars}{cmd:(}{varlist}{cmd:)}}IV-style instruments; can be specified more than once{p_end}
{synopt:{opt nf:actors(#)}}number of factors; default is {cmd:nfactors(1)}{p_end}
{synopt:{opt lmax(#)}}select the number of factors among 1 to {it:#}; {it:#} >= 2{p_end}
{synopt:{opt lcrit(crit)}}selection criterion with {opt lmax()}: {opt bic} (default), {opt bic2}, {opt er}, or {opt gr}{p_end}
{synopt:{opt rho(#)}}penalty constant of the BIC; default is {cmd:rho(0.75)}{p_end}
{synopt:{opt subset(#)}}use at most the {it:#} most recent lags; not allowed with {opt gmmvars()} or {opt ivvars()}{p_end}

{syntab:Estimation}
{synopt:{opt step(1|2|cue)}}one-step, two-step (default), or continuously updated GMM{p_end}
{synopt:{opt w1(zz|id)}}one-step weighting matrix{p_end}

{syntab:SE/Robust}
{synopt:{opt r:obust}}robust standard errors, Windmeijer corrected for the two-step estimator{p_end}
{synopt:{opt cl:uster}{cmd:(}{varname}{cmd:)}}cluster-robust standard errors{p_end}
{synopt:{opt nowind:meijer}}omit the Windmeijer correction; requires {opt robust} or {opt cluster()}{p_end}
{synopt:{opt sm:all}}small-sample adjustment; t and F statistics{p_end}

{syntab:Optimization}
{synopt:{opt nrand(#)}}number of random starting values; default is {cmd:nrand(2)}{p_end}
{synopt:{opt nnuis(#)}}number of random starting values of the nuisance parameters; default is {cmd:nnuis(2)}{p_end}
{synopt:{opt seed(#)}}random-number seed for the starting values{p_end}
{synopt:{opt maxiter(#)}}maximum number of iterations; default is {cmd:maxiter(400)}{p_end}
{synopt:{opt noals}}do not refine starting values by alternating least squares{p_end}
{synopt:{opt checkrank}}compute the rank of the Jacobian at the solution and store it in {cmd:e(rank)}{p_end}

{syntab:Reporting}
{synopt:{opt l:evel(#)}}set confidence level; default is {cmd:level(95)}{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}
{opt fweight}s, {opt aweight}s, and {opt pweight}s are allowed; see {help weight}. Weights must be constant within panel. An {opt fweight} is the number of copies of a panel; {opt pweight}s imply {opt robust}.{p_end}
{p 4 6 2}
{indepvars} may contain factor variables; see {help fvvarlist}. {depvar} may not be a factor variable.{p_end}
{p 4 6 2}
{depvar} and all {it:{help varlist}} may contain time-series operators; see {help tsvarlist}.{p_end}
{p 4 6 2}
{helpb xtmfe} requires Stata 12 or newer. Data must be {cmd:xtset} (see {helpb xtset:[XT] xtset}) and the estimation sample must be a strongly balanced panel without gaps.{p_end}


{marker gmm_spec}{...}
{pstd}
{it:gmm_spec} is

{p 12 12 2}{it:{help varlist}} [{cmd:,} {it:gmm_opts}]

{pstd}
where {it:varlist} specifies the variables used to form GMM-style instruments.

{synoptset 23 tabbed}{...}
{synopthdr:gmm_opts}
{synoptline}
{synopt:{cmd:lag(}{it:a b}{cmd:)}}use lags {it:a} to {it:b} relative to the period of the equation; negative values are leads; {cmd:.} means no limit for {it:b} and the default for {it:a}{p_end}
{synopt:{opt col:lapse}}one moment condition per variable and lag instead of one per variable, lag, and period{p_end}
{synopt:{opt pre:sample}}also use values of the variables from periods before the first estimation period{p_end}
{synoptline}
{p2colreset}{...}


{marker optdesc}{...}
{title:Description of options}

{dlgtab:Model}

{phang}
{opt est(estimators)} specifies one or more of {opt lin}, {opt qld}, {opt qd}, {opt fivu}, {opt fivr}, and {opt proj}. With {cmd:est(all)} (the default) all of them are run in turn. 
Each set of results is displayed and stored with {helpb estimates store} under the name {it:xtmfe_estimator}; {cmd:e()} holds the last one.

{phang}
{opt gmmvars(varlist [, gmm_opts])} specifies variables that generate GMM-style instruments. The option may be repeated with different {it:gmm_opts}. Variable are used as typed: {cmd:gmm(L.x)} uses the variable {cmd:L.x}.

{phang2}
{cmd:lag(}{it:a b}{cmd:)} uses, in the equation of period {it:t}, the values of the variable {it:a} to {it:b} periods before {it:t}, with {it:a} <= {it:b}. The default is {cmd:lag(0 .)} for regressors (predetermined) 
and, for {opt qd}, {cmd:lag(1 .)}. A lower bound of 1 or more treats a regressor as endogenous. A negative lower bound also uses future values (leads); whether these are valid instruments is for the user to decide. 
With {it:T} estimation periods, {cmd:lag(-}{it:c}{cmd: .)} with {it:c} = {it:T} - 1 uses all periods in every equation; larger values give the same instruments.
For the dependent variable the lag range cannot start before its first valid lag.

{phang2}
{opt collapse} sums the moment conditions of a variable at a given lag (or lead) over the equations. It is available for all estimators. 
It can leave a model underidentified, in particular with {opt fivu}, {opt fivr}, and {opt lin}; the command then stops with an error or warns that {it:J'WJ} is rank deficient.

{phang2}
{opt presample} allows values observed before the first estimation period, such as {it:x_i0} in a model with {cmd:L.y}, to be used as instruments. It matters only for variables other than the dependent variable, 
whose initial values are always used. A presample column with missing values is not used. It has no effect in a model without lags of {depvar}.

{phang}
{opt ivvars(varlist)} specifies IV-style instruments: one instrument per variable in each equation, namely its value at the period of the equation. It is meant for strictly exogenous variables. The option takes no suboptions.

{pmore}
When {opt gmmvars()} or {opt ivvars()} is specified, every explanatory variable, including the lags of {depvar}, must be covered by one of them, and the dependent variable may not appear in {opt ivvars()}. 
When neither is specified, all regressors are treated as predetermined and all available lags are used.

{pmore}
{opt lin} takes the levels of {depvar} as instruments automatically, so lag ranges of the dependent variable do not apply to it, and it does not allow a lower lag bound of 1 or more for the regressors. 
{opt proj} always uses the constant and the initial values of {depvar}.

{phang}
{opt nfactors(#)} specifies the number of factors {it:L}. {opt qd} allows only one factor; with {cmd:est(all)} and {it:L} > 1 it is skipped.

{phang}
{opt lmax(#)} selects the number of factors separately for each estimator; {opt nfactors()} is then ignored. With {opt lcrit(bic)}, the criterion of Ahn, Lee, and Schmidt (2013), {it:S} = {it:J} - ln({it:N})/{it:T}^0.3 * {it:rho} * {it:df}, 
is minimized over {it:L} = 1,...,{it:#}; {opt lcrit(bic2)} uses the penalty ln({it:N})/ln(5). {opt lcrit(er)} and {opt lcrit(gr)} use the eigenvalue-ratio and growth-ratio statistics of Ahn and Horenstein (2013), 
computed from plug-in estimates as in Juodis and Sarafidis (2022).

{dlgtab:Estimation}

{phang}
{opt step(1|2|cue)} selects one-step, two-step, or continuously updated estimation. With {cmd:step(1)} the reported Hansen {it:J} statistic is the two-step one.

{phang}
{opt w1(zz|id)} sets the one-step weighting matrix: {opt zz} is the block-diagonal inverse of {it:Z'Z/N} and {opt id} is the identity matrix. 
The default is {opt zz} for {opt lin}, {opt qld}, {opt qd}, and {opt proj}, and {opt id} for {opt fivu} and {opt fivr}.

{dlgtab:SE/Robust}

{phang}
{opt robust} requests robust standard errors; for the two-step estimator they include the Windmeijer (2005) finite-sample correction. {opt cluster(varname)} requests cluster-robust standard errors; 
the cluster variable must be constant within panel. {opt nowindmeijer} omits the correction.

{phang}
{opt small} multiplies the variance matrix by {it:N}/({it:N} - {it:k} + 1) * {it:G}/({it:G} - 1), where k is the number of structural coefficients and {it:G} the number of groups or clusters, and reports t and F statistics with {it:G} - 1 degrees of freedom.

{dlgtab:Optimization}

{phang}
All estimators except {opt lin} solve a nonlinear problem. {cmd:xtmfe} starts the optimizer from several values ({opt nrand()}, {opt nnuis()}) and keeps the converged solution with the smallest objective function. 
Specify {opt seed()} to make results reproducible. If no starting value converges within {opt maxiter()} iterations, the estimator fails with an error message.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Identification.} The nuisance parameters of these models are identified only up to normalizations. The output reports the number of identified parameters, which is used for the degrees of freedom of the {it:J} statistic. 
A warning that {it:J'WJ} is rank deficient means that some parameters are not, or only weakly, identified and that standard errors are not reliable.

{pstd}
{bf:Singular covariance matrix.} If the covariance matrix of the moment conditions has a rank smaller than the number of moment conditions, a generalized inverse is used and a warning is displayed. 
The {it:J} test is then unreliable. Consider {opt lag()}, {opt collapse}, or fewer instruments.

{pstd}
{bf:lin with several factors.} With {it:L} > 1 and regressors that are not strictly exogenous, {opt lin} can be very weakly identified: estimates may be far from the truth in samples of usual size even though 
the reported standard errors are small. Prefer {opt fivu} or {opt fivr} in that case.

{pstd}
{bf:Time-invariant and collinear regressors.} Regressors that are constant within every group are absorbed by the factor component and are dropped with a note. Collinear regressors are dropped.

{pstd}
{bf:Multiple factors.} With {it:L} > 1 the normalization of {opt qld} uses the last {it:L} periods and can be unstable when the factors of those periods are nearly collinear. 
{opt fivu} and {opt fivr} do not rely on this normalization. {opt proj} can be weakly identified with several factors.


{title:Citation}

{p 4 8 2}{cmd:xtmfe} is not an official Stata command.
It is a free contribution to the research community.
Please cite it as such: {p_end}

{p 8 8 2}Manh Hoang-Ba, 2026. XTMFE: Stata module to perform GMM estimation of fixed-T dynamic panel data models with multifactor errors.{p_end}


{marker examples}{...}
{title:Examples}

{pstd}Arellano-Bond data, balanced subsample{p_end}
{phang2}. {stata `"webuse abdata, clear"'}{p_end}
{phang2}. {stata `"keep if year>=1978 & year<=1982"'}{p_end}

{pstd}All estimators with one factor{p_end}
{phang2}. {stata `"xtmfe l(0/1).n w k, seed(1)"'}{p_end}

{pstd}QLD with Windmeijer-corrected robust standard errors{p_end}
{phang2}. {stata `"xtmfe l(0/1).n w k, est(qld) robust seed(1)"'}{p_end}

{pstd}GMM-style instruments with endogenous regressors, collapsed{p_end}
{phang2}. {stata `"xtmfe l(0/1).n w k, est(qld) gmm(L.n, collapse) gmm(w k, lag(1 .) collapse) robust seed(1)"'}{p_end}

{pstd}FIVU with presample values as instruments{p_end}
{phang2}. {stata `"xtmfe l(0/1).n w k, est(fivu) gmm(L.n) gmm(w k, presample) seed(1)"'}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtmfe} stores the following in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of groups{p_end}
{synopt:{cmd:e(T)}}number of estimation periods (also {cmd:e(Tmin)}, {cmd:e(Tbar)}, {cmd:e(Tmax)}){p_end}
{synopt:{cmd:e(K)}}number of regressors other than lags of the dependent variable{p_end}
{synopt:{cmd:e(n_lags)}}number of lags of the dependent variable{p_end}
{synopt:{cmd:e(max_lag)}}longest lag of the dependent variable{p_end}
{synopt:{cmd:e(nfactors)}}number of factors{p_end}
{synopt:{cmd:e(n_moments)}}number of moment conditions{p_end}
{synopt:{cmd:e(n_params)}}number of parameters{p_end}
{synopt:{cmd:e(n_params_id)}}number of identified parameters{p_end}
{synopt:{cmd:e(J)}}Hansen {it:J} statistic{p_end}
{synopt:{cmd:e(J_df)}}degrees of freedom of the {it:J} statistic{p_end}
{synopt:{cmd:e(J_p)}}p-value of the {it:J} statistic{p_end}
{synopt:{cmd:e(bic)}}BIC{p_end}
{synopt:{cmd:e(Q_step1)}}one-step objective function{p_end}
{synopt:{cmd:e(Q_step2)}}two-step objective function{p_end}
{synopt:{cmd:e(cond_S)}}condition number of the moment covariance matrix{p_end}
{synopt:{cmd:e(rank_S)}}rank of the moment covariance matrix{p_end}
{synopt:{cmd:e(rank_JWJ)}}rank of {it:J'WJ}{p_end}
{synopt:{cmd:e(rank)}}rank of the Jacobian (with {opt checkrank}){p_end}
{synopt:{cmd:e(n_starts)}}number of starting values{p_end}
{synopt:{cmd:e(n_conv)}}number of starting values that converged{p_end}
{synopt:{cmd:e(subset)}}value of {opt subset()}{p_end}
{synopt:{cmd:e(Lmax)}}value of {opt lmax()} (with {opt lmax()}){p_end}
{synopt:{cmd:e(rho)}}penalty constant (with {opt lmax()}){p_end}
{synopt:{cmd:e(L_plug)}}number of factors of the plug-in estimates (with {opt er} or {opt gr}){p_end}
{synopt:{cmd:e(N_clust)}}number of clusters (with {opt robust} or {opt cluster()}){p_end}
{synopt:{cmd:e(chi2)}, {cmd:e(chi2_p)}}Wald test of the coefficients and its p-value (without {opt small}){p_end}
{synopt:{cmd:e(F_model)}}F test (with {opt small}){p_end}
{synopt:{cmd:e(F_model_p)}}F p-value (with {opt small}){p_end}
{synopt:{cmd:e(df_m)}}model degrees of freedom{p_end}
{synopt:{cmd:e(small_factor)}}small-sample factor (with {opt small}){p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtmfe}{p_end}
{synopt:{cmd:e(depvar)}}name of dependent variable{p_end}
{synopt:{cmd:e(wtype)}, {cmd:e(wexp)}}weight type and expression{p_end}
{synopt:{cmd:e(estimator)}}estimator{p_end}
{synopt:{cmd:e(step)}}{cmd:1}, {cmd:2}, or {cmd:cue}{p_end}
{synopt:{cmd:e(ivar)}}panel variable{p_end}
{synopt:{cmd:e(tvar)}}time variable{p_end}
{synopt:{cmd:e(lags)}}lags of the dependent variable{p_end}
{synopt:{cmd:e(indepvars)}}other regressors{p_end}
{synopt:{cmd:e(gmmvars)}}GMM-style instrument variables{p_end}
{synopt:{cmd:e(ivvars)}}IV-style instrument variables{p_end}
{synopt:{cmd:e(stat_note)}}how the number of factors was obtained{p_end}
{synopt:{cmd:e(lselect)}}selection criterion (with {opt lmax()}){p_end}
{synopt:{cmd:e(vce)}}{cmd:robust} or {cmd:cluster}{p_end}
{synopt:{cmd:e(vcetype)}}{cmd:Robust} or {cmd:WC-Robust}{p_end}
{synopt:{cmd:e(clustvar)}}name of cluster variable{p_end}
{synopt:{cmd:e(small)}}{cmd:small} if specified{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}coefficient vector{p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix of the coefficients{p_end}
{synopt:{cmd:e(b_step1)}}one-step coefficients{p_end}
{synopt:{cmd:e(b_step2)}}two-step coefficients{p_end}
{synopt:{cmd:e(Lsel)}}results for each number of factors (with {cmd:lcrit(bic)} or {cmd:lcrit(bic2)}){p_end}
{synopt:{cmd:e(Qev)}}squared singular values (with {cmd:lcrit(er)} or {cmd:lcrit(gr)}){p_end}
{synopt:{cmd:e(Fstar)}}nuisance parameters F* ({opt lin}, {opt qld}){p_end}
{synopt:{cmd:e(Falpha)}, {cmd:e(Fbeta)}}further nuisance parameters ({opt lin}){p_end}
{synopt:{cmd:e(rr)}}quasi-differencing parameters ({opt qd}){p_end}
{synopt:{cmd:e(F)}}factor parameters ({opt fivu}, {opt fivr}, {opt proj}){p_end}
{synopt:{cmd:e(Gy)}, {cmd:e(Gx)}}covariances of instruments and loadings ({opt fivu}, {opt fivr}){p_end}
{synopt:{cmd:e(Phi)}}projection coefficients ({opt proj}){p_end}

{p2col 5 22 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks estimation sample{p_end}
{p2colreset}{...}

{pstd}
With more than one factor the layout of the nuisance matrices differs from the one-factor case (for several estimators they are stored in vectorized form).


{marker author}{...}
{title:Author}

{pstd}
Manh Hoang-Ba, {browse "https://manhb94econometrics.wordpress.com/"}

{pstd}
hbmanh9492@gmail.com


{title:Acknowledgement}

{pstd}
I would like to express my sincere gratitude to Arturas Juodis and Vasilis Sarafidis, whose work on fixed-T dynamic panel data estimators with multifactor errors is the basis of {cmd:xtmfe}.


{marker references}{...}
{title:References}

{phang}
Ahn, S. C., and A. R. Horenstein. 2013. Eigenvalue ratio test for the number of factors. {it:Econometrica} 81: 1203-1227.

{phang}
Ahn, S. C., Y. H. Lee, and P. Schmidt. 2013. Panel data models with multiple time-varying individual effects. {it:Journal of Econometrics} 174: 1-14.

{phang}
Hayakawa, K. 2012. GMM estimation of short dynamic panel data models with interactive fixed effects. {it:Journal of the Japan Statistical Society} 42: 109-123.

{phang}
Holtz-Eakin, D., W. Newey, and H. S. Rosen. 1988. Estimating vector autoregressions with panel data. {it:Econometrica} 56: 1371-1395.

{phang}
Juodis, A., and V. Sarafidis. 2018. Fixed T dynamic panel data estimators with multifactor errors. {it:Econometric Reviews} 37: 893-929.

{phang}
Juodis, A., and V. Sarafidis. 2022. A linear estimator for factor-augmented fixed-T panels with endogenous regressors. {it:Journal of Business & Economic Statistics} 40: 1-15.

{phang}
Robertson, D., and V. Sarafidis. 2015. IV estimation of panels with factor residuals. {it:Journal of Econometrics} 185: 526-541.

{phang}
Windmeijer, F. 2005. A finite sample correction for the variance of linear efficient two-step GMM estimators. {it:Journal of Econometrics} 126: 25-51.


{title:Also see}

{phang}
{helpb xtset}, {helpb xtdpd}, {helpb xtgmmfa} (if installed), {helpb xtabond2} (if installed)

