{smcl}
{* *! version 2.2.0 24dec2026}{...}
{vieweralsosee "[R] logit" "help logit"}{...}
{vieweralsosee "regfe" "help regfe"}{...}
{vieweralsosee "regfeppml" "help regfeppml"}{...}
{viewerjumpto "Title" "regfelogit##title"}{...}
{viewerjumpto "Syntax" "regfelogit##syntax"}{...}
{viewerjumpto "Description" "regfelogit##description"}{...}
{viewerjumpto "Nonlinear combinations" "regfelogit##nonlin"}{...}
{viewerjumpto "Options" "regfelogit##options"}{...}
{viewerjumpto "Method" "regfelogit##method"}{...}
{viewerjumpto "Examples" "regfelogit##examples"}{...}
{viewerjumpto "Stored results" "regfelogit##results"}{...}
{viewerjumpto "References" "regfelogit##references"}{...}
{viewerjumpto "Author" "regfelogit##author"}{...}
{viewerjumpto "Also see" "regfelogit##seealso"}{...}
{marker title}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col :{helpb regfelogit} {hline 2}}Logit with high-dimensional fixed
                  effects and an independent Rust-native numerical
                  engine{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}{helpb regfelogit} {it:depvar} [{it:indepvars}] {ifin} [{it:weight}]
[{cmd:,} {it:options}]{p_end}

{synoptset 29 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt a:bsorb(absvars)}}fixed effects to absorb, e.g.
                             {cmd:absorb(firm year)} or
                             {cmd:absorb(firm#year)}{p_end}
{synopt:{cmd:offset(varname)}}offset variable (added to the linear
                             predictor){p_end}
{synopt:{cmd:residuals(name)}}store the response residuals y - mu in
                             {it:name}{p_end}

{syntab:Inference and convergence}
{synopt:{cmd:vce(vcetype)}}{cmd:unadjusted} (default), {cmd:robust}, or
                             {cmd:cluster clustervars}{p_end}
{synopt:{cmd:cluster(clustervars)}}cluster-robust inference{p_end}
{synopt:{opt l:evel(#)}}confidence level (default 95){p_end}
{synopt:{opt tol:erance(#)}}IRLS convergence tolerance (default 1e-8){p_end}
{synopt:{opt it:erate(#)}}maximum IRLS iterations (default 100){p_end}

{syntab:Miscellaneous}
{synopt:{opt *}}ignored{p_end}
{synoptline}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{pstd}
{helpb regfelogit} estimates a binary logit model with arbitrarily many
high-dimensional fixed effects by iteratively reweighted least squares
(IRLS), absorbing the fixed effects with the same independent Rust-native
engine used by {helpb regfe}. The IRLS formulation follows the generalized
linear model literature
({help regfelogit##ref_orig4:Nelder and Wedderburn (1972)};
{help regfelogit##ref_orig5:McCullagh and Nelder (1989)}).{p_end}

{pstd}The response must be 0/1. When fixed effects are absorbed the constant
is collinear with them and is not reported; with no absorbed fixed effects
the intercept is reported as {cmd:_cons}.{p_end}

{pstd}The robust and cluster variance estimators follow Stata's maximum
likelihood conventions: {cmd:vce(robust)} scales the sandwich by N/(N-1) and
{cmd:cluster()} by G/(G-1), so results match {helpb logit} run with explicit
fixed-effect dummies.{p_end}

{pstd}{bf:About the incidental-parameters problem.} The logit fixed-effects
estimator is consistent for a single (group) fixed effect when the number of
observations per group grows, or via the conditional likelihood that
{helpb clogit}/{helpb xtlogit}, fe use
({help regfelogit##ref_orig6:Cox (1958)};
{help regfelogit##ref_orig7:Chamberlain (1980)}). With multiple or interacted fixed effects
no conditional likelihood exists; {helpb regfelogit} reports the unconditional
(fixed-effects) MLE and, with many units and short panels, may be subject to
the incidental-parameters
bias ({help regfelogit##ref_orig8:Neyman and Scott (1948)};
{help regfelogit##ref_orig9:Fernandez-Val and Weidner (2016)}).{p_end}

{pstd}{bf:Probit.} No {it:regfeprobit} command is provided: unlike the logit
there is no sufficient statistic for a fixed-effect probit model, so the
unconditional MLE is inconsistent
({help regfelogit##ref_orig8:Neyman and Scott (1948)};
{help regfelogit##ref_orig9:Fernandez-Val and Weidner (2016)}) with no simple
remedy. Use bias-corrected
{helpb logitfe}/{helpb probitfe} if a probit fixed-effects model is required.{p_end}

{marker nonlin}{...}
{title:Nonlinear combinations}

{pstd}The nonlinear quantities of interest in a logit model, such as a ratio
of coefficients or a marginal effect, are nonlinear combinations of the
slope coefficients. Because the estimation results post {cmd:e(b)} and
{cmd:e(V)} in the usual way, inference for them is available from the delta
method through {cmd:nlcom} (or {cmd:margins} where applicable). For a ratio
of coefficients, for example:{p_end}

{p 8 8 2}{cmd:. nlcom (ratio: _b[tenure]/_b[ttl_exp])}{p_end}

{pstd}For logit the average partial (marginal) effect of {it:x_j} is
{it:E}[mu_i(1 - mu_i)] x {it:b_j}, where mu_i = 1/(1 + exp(-x_i'b - a_g)) is
the fitted probability; the average factor E[mu_i(1 - mu_i)] can be computed
from the fitted probabilities and {cmd:nlcom} then gives its delta-method
standard error.{p_end}

{pstd}The wild cluster bootstrap of {helpb regfe} is a test-inversion
procedure for the slope coefficients and is not extended to nonlinear
combinations here: a wild bootstrap for a nonlinear restriction would need
restricted estimation under the nonlinear null.{p_end}

{marker options}{...}
{title:Options}

{pstd}{opt absorb(absvars)} is required. Absorbed slopes ({cmd:g#c.z}) are not
supported in logit.{p_end}

{pstd}{opt offset(varname)} adds {it:varname} to the linear predictor without
estimating a coefficient for it.{p_end}

{pstd}{cmd:vce(unadjusted)} is the default; with {cmd:pweight} the default
is {cmd:vce(robust)}. {cmd:vce(cluster clustervars)} allows one or more
cluster variables (multiway inclusion-inclusion).{p_end}

{marker method}{...}
{title:Method}

{pstd}The linear predictor is eta = x'b + a_g + offset, with
mu = 1/(1+exp(-eta)). IRLS
({help regfelogit##ref_orig4:Nelder and Wedderburn (1972)}) uses weights w = mu(1-mu) and working response
z = eta + (y-mu)/w. Each iteration absorbs the fixed effects from z and x
with the weighted {direct} / {cmd:map,irons-tuck} / Krylov engine of
{helpb regfe}, solves the residualised weighted least squares for b, and
updates the fixed-effect contribution alpha = P_FE(z - xb).{p_end}

{marker examples}{...}
{title:Examples}

{pstd}{bf:Setup}{p_end}
{phang2}{stata "webuse nlswork, clear":webuse nlswork, clear}{p_end}

{pstd}{bf:Two-way fixed effects}{p_end}
{phang2}{stata "regfelogit union tenure ttl_exp, absorb(ind_code year) vce(robust)":regfelogit union tenure ttl_exp, absorb(ind_code year) vce(robust)}{p_end}
{phang2}Equivalent to: {stata "logit union tenure ttl_exp i.ind_code i.year, vce(robust)":logit union tenure ttl_exp i.ind_code i.year, vce(robust)}{p_end}

{pstd}{bf:Clustered by individual}{p_end}
{phang2}{stata "regfelogit union tenure ttl_exp, absorb(ind_code year) cluster(idcode)":regfelogit union tenure ttl_exp, absorb(ind_code year) cluster(idcode)}{p_end}

{pstd}{bf:Nonlinear combinations of coefficients}{p_end}
{phang2}{stata "regfelogit union tenure ttl_exp, absorb(ind_code year) vce(robust)":regfelogit union tenure ttl_exp, absorb(ind_code year) vce(robust)}{p_end}
{phang2}{stata "nlcom (ratio: _b[tenure]/_b[ttl_exp])":nlcom (ratio: _b[tenure]/_b[ttl_exp])}{p_end}

{marker results}{...}
{title:Stored results}

{p2colset 5 21 23 2}{...}
{synoptset 21 tabbed}{...}
{synopt:{cmd:e(b)}}coefficient vector{p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(df_m)}}number of slope coefficients{p_end}
{synopt:{cmd:e(converged)}}1 for a converged fit. Coefficient tests use the standard normal distribution.{p_end}
{synopt:{cmd:e(chi2)}}Wald chi-square statistic for the slopes{p_end}
{synopt:{cmd:e(p)}}p-value of the Wald statistic{p_end}
{synopt:{cmd:e(ll)}}log-likelihood{p_end}
{synopt:{cmd:e(deviance)}}deviance{p_end}
{synopt:{cmd:e(regfe_iters)}}IRLS iterations{p_end}
{synopt:{cmd:e(regfe_converged)}}1 if IRLS converged{p_end}
{synopt:{cmd:e(regfe_method)}}{helpb logit}{p_end}
{synopt:{cmd:e(absvars)}}absorbed fixed effects{p_end}
{synopt:{cmd:e(vce)}}{cmd:unadjusted}, {cmd:robust}, or {cmd:cluster}{p_end}
{synopt:{cmd:e(cmd)}}{helpb regfelogit}{p_end}
{synopt:{cmd:e(N_clust)}}number of clusters (with {cmd:cluster()}){p_end}
{synopt:{cmd:e(predict)}}{helpb regfe_p}{p_end}
{p2colreset}{...}

{pstd}{help regfelogit##ref_sep:Albert and Anderson (1984)} discuss separation. {help regfelogit##ref_bias:Hahn and Newey (2004)} study bias reduction for nonlinear panels. Fitting the unconditional likelihood does not apply a bias correction.{p_end}

{pstd}Use {helpb predict} with {cmd:nooffset} to exclude the known offset. Absorbed effects are excluded. The estimator returns error 430 if the iteration limit is reached without convergence.{p_end}

{pstd}{cmd:e(sample)} marks retained observations. {cmd:residuals()} requires a new variable name.{p_end}

{marker references}{...}
{title:References}

{marker ref_base12}{...}
{phang}
Abowd, John M., Robert H. Creecy, and Francis Kramarz. 2002. "Computing Person
and Firm Effects Using Linked Longitudinal Employer-Employee Data." LEHD
Technical Paper TP-2002-06, U.S. Census Bureau.{p_end}

{marker ref_sep}{...}
{phang}
Albert, A. and J. A. Anderson. 1984. "On the existence of maximum likelihood estimates in logistic regression models." {it:Biometrika} 71: 1-10. {browse "https://doi.org/10.1093/biomet/71.1.1":doi:10.1093/biomet/71.1.1}{p_end}

{marker ref_cm}{...}
{phang}
Cameron, A. C. and D. L. Miller. 2015. "A practitioner's guide to cluster-robust inference." {it:Journal of Human Resources} 50: 317-372. {browse "https://doi.org/10.3368/jhr.50.2.317":doi:10.3368/jhr.50.2.317}{p_end}

{marker ref_orig7}{...}
{phang}
Chamberlain, Gary. 1980. "Analysis of Covariance with Qualitative Data."
{it:Review of Economic Studies} 47(1): 225-238.
{browse "https://doi.org/10.2307/2297110":doi:10.2307/2297110}.{p_end}

{marker ref_orig2}{...}
{phang}
Correia, Sergio. 2016. "A Feasible Estimator for Linear Models with Multi-Way
Fixed Effects." 2016 Stata Conference, Stata Users Group.
{browse "https://EconPapers.repec.org/RePEc:boc:scon16:24":https://EconPapers.repec.org/RePEc:boc:scon16:24}.{p_end}

{marker ref_orig3}{...}
{phang}
Correia, Sergio. 2017. "Linear Models with High-Dimensional Fixed Effects: An
Efficient and Feasible Estimator." Working paper.
{browse "https://www.scorreia.com/research/hdfe.pdf":https://www.scorreia.com/research/hdfe.pdf}.{p_end}

{marker ref_orig6}{...}
{phang}
Cox, David R. 1958. "The Regression Analysis of Binary Sequences."
{it:Journal of the Royal Statistical Society, Series B} 20(2): 215-242.
{browse "https://doi.org/10.1111/j.2517-6161.1958.tb00292.x":doi:10.1111/j.2517-6161.1958.tb00292.x}.{p_end}

{marker ref_orig9}{...}
{phang}
Fernandez-Val, Ivan, and Martin Weidner. 2016. "Individual and Time Effects in
Nonlinear Panel Models with Large N, T." {it:Journal of Econometrics} 192(1):
291-312.
{browse "https://doi.org/10.1016/j.jeconom.2015.12.014":doi:10.1016/j.jeconom.2015.12.014}.{p_end}

{marker ref_base10}{...}
{phang}
Frisch, Ragnar, and Frederick V. Waugh. 1933. "Partial Time Regressions as
Compared with Individual Trends." {it:Econometrica} 1(4): 387-401.
{browse "https://doi.org/10.2307/1907330":doi:10.2307/1907330}.{p_end}

{marker ref_orig1}{...}
{phang}
Gaure, Simen. 2013. "OLS with Multiple High Dimensional Category Variables."
{it:Computational Statistics & Data Analysis} 66: 8-18.
{browse "https://doi.org/10.1016/j.csda.2013.03.024":doi:10.1016/j.csda.2013.03.024}.{p_end}

{marker ref_orig0}{...}
{phang}
Guimaraes, Paulo, and Pedro Portugal. 2010. "A Simple Feasible Procedure to Fit
Models with High-Dimensional Fixed Effects." {it:Stata Journal} 10(4): 628-649.
{browse "https://doi.org/10.1177/1536867X1101000406":doi:10.1177/1536867X1101000406}.{p_end}

{marker ref_bias}{...}
{phang}
Hahn, J. and W. Newey. 2004. "Jackknife and analytical bias reduction for nonlinear panel models." {it:Econometrica} 72: 1295-1319. {browse "https://doi.org/10.1111/j.1468-0262.2004.00533.x":doi:10.1111/j.1468-0262.2004.00533.x}{p_end}

{marker ref_base15}{...}
{phang}
Hestenes, Magnus R., and Eduard Stiefel. 1952. "Methods of Conjugate Gradients
for Solving Linear Systems." {it:Journal of Research of the National Bureau of
Standards} 49(6): 409-436.
{browse "https://doi.org/10.6028/jres.049.044":doi:10.6028/jres.049.044}.{p_end}

{marker ref_base14}{...}
{phang}
Irons, Bruce M., and Robert C. Tuck. 1969. "A Version of the Aitken Accelerator
for Computer Iteration." {it:International Journal for Numerical Methods in
Engineering} 1(3): 275-277.
{browse "https://doi.org/10.1002/nme.1620010306":doi:10.1002/nme.1620010306}.{p_end}

{marker ref_base11}{...}
{phang}
Lovell, Michael C. 1963. "Seasonal Adjustment of Economic Time Series and
Multiple Regression Analysis." {it:Journal of the American Statistical
Association} 58(304): 993-1010.
{browse "https://doi.org/10.1080/01621459.1963.10480682":doi:10.1080/01621459.1963.10480682}.{p_end}

{marker ref_orig5}{...}
{phang}
McCullagh, Peter, and John A. Nelder. 1989. {it:Generalized Linear Models}.
2nd ed. London: Chapman and Hall.{p_end}

{marker ref_orig4}{...}
{phang}
Nelder, John A., and Robert W. M. Wedderburn. 1972. "Generalized Linear
Models." {it:Journal of the Royal Statistical Society, Series A} 135(3):
370-384.
{browse "https://doi.org/10.2307/2344614":doi:10.2307/2344614}.{p_end}

{marker ref_orig8}{...}
{phang}
Neyman, Jerzy, and Elizabeth L. Scott. 1948. "Consistent Estimates Based on
Partially Consistent Observations." {it:Econometrica} 16(1): 1-32.
{browse "https://doi.org/10.2307/1914288":doi:10.2307/1914288}.{p_end}

{marker ref_base13}{...}
{phang}
Somaini, Paulo, and Frank A. Wolak. 2016. "An Algorithm to Estimate the Two-Way
Fixed Effects Model." {it:Journal of Econometric Methods} 5(1): 143-152.
{browse "https://doi.org/10.1515/jem-2014-0008":doi:10.1515/jem-2014-0008}.{p_end}

{marker ref_stamm}{...}
{phang}
Stammann, A. 2018. "Fast and feasible estimation of generalized linear models with high-dimensional k-way fixed effects." {browse "https://arxiv.org/abs/1707.01815v3":arXiv:1707.01815v3}.{p_end}

{marker author}{...}
{title:Author}

{phang2}{it:{opt Weiwei ZHENG}}{p_end}
{phang2}{it:Email: vivid_zheng@126.com}{p_end}
{phang2}Homepage: {browse "https://weiweizheng.eu.org":https://weiweizheng.eu.org}{p_end}

{marker seealso}{...}
{title:Also see}

{pstd}
{helpb regfe}, {helpb regfeppml}, {helpb regfenbreg}, {helpb regfeiv}, {helpb clogit}, {helpb xtlogit}, {helpb logit}{p_end}
