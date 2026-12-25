{smcl}
{* *! version 2.2.0 24dec2026}{...}
{vieweralsosee "[R] nbreg" "help nbreg"}{...}
{vieweralsosee "[XT] xtnbreg" "help xtnbreg"}{...}
{vieweralsosee "regfe" "help regfe"}{...}
{vieweralsosee "regfelogit" "help regfelogit"}{...}
{vieweralsosee "regfeppml" "help regfeppml"}{...}
{viewerjumpto "Title" "regfenbreg##title"}{...}
{viewerjumpto "Syntax" "regfenbreg##syntax"}{...}
{viewerjumpto "Description" "regfenbreg##description"}{...}
{viewerjumpto "Nonlinear combinations" "regfenbreg##nonlin"}{...}
{viewerjumpto "Options" "regfenbreg##options"}{...}
{viewerjumpto "Method" "regfenbreg##method"}{...}
{viewerjumpto "Examples" "regfenbreg##examples"}{...}
{viewerjumpto "Stored results" "regfenbreg##results"}{...}
{viewerjumpto "References" "regfenbreg##references"}{...}
{viewerjumpto "Author" "regfenbreg##author"}{...}
{viewerjumpto "Also see" "regfenbreg##seealso"}{...}
{marker title}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col :{helpb regfenbreg} {hline 2}}Negative binomial (NB2) regression
                  with high-dimensional fixed effects and an independent
                  Rust-native numerical engine{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}{helpb regfenbreg} {it:depvar} [{it:indepvars}] {ifin}
[{cmd:,} {it:options}]{p_end}

{synoptset 29 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt a:bsorb(absvars)}}fixed effects to absorb, e.g.
                             {cmd:absorb(firm year)} or
                             {cmd:absorb(firm#year)}{p_end}
{synopt:{cmd:exposure(varname)}}exposure variable (coefficient constrained
                             to one; its log is added to the linear
                             predictor){p_end}
{synopt:{cmd:offset(varname)}}offset variable (added to the linear
                             predictor on the log scale){p_end}
{synopt:{cmd:residuals(name)}}store the response residuals y - mu in
                             {it:name}{p_end}

{syntab:Inference and convergence}
{synopt:{cmd:vce(vcetype)}}{cmd:unadjusted}, {cmd:robust}, or
                             {cmd:cluster clustervars}{p_end}
{synopt:{cmd:cluster(clustervars)}}cluster-robust inference{p_end}
{synopt:{opt l:evel(#)}}confidence level for the alpha interval
                             (default 95){p_end}
{synopt:{opt tol:erance(#)}}Newton convergence tolerance (default 1e-8){p_end}
{synopt:{opt it:erate(#)}}maximum Newton iterations (default 200){p_end}

{syntab:Miscellaneous}
{synopt:{opt *}}ignored{p_end}
{synoptline}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{pstd}
{helpb regfenbreg} estimates a negative binomial regression of the NB2 type
(Var(y|x) = mu + alpha mu^2, dispersion: mean) with arbitrarily many
high-dimensional fixed effects. For the unconditional NB2 parameterization see
{help regfenbreg##ref_orig5:Hilbe (2011)} and
{help regfenbreg##ref_orig6:Cameron and Trivedi (2013)}. The parameters and
the log-dispersion are
estimated jointly by Newton-Raphson; each (beta, fixed effect) Newton step is
a weighted least-squares problem whose weights are the observed information
mu(1 + alpha y)/(1 + alpha mu)^2, and the fixed effects are absorbed with the
same independent Rust-native engine used by {helpb regfe}. This is the
maximum-likelihood estimator that {helpb nbreg} computes with explicit
fixed-effect dummies, without the cost of building the dummy matrix.{p_end}

{pstd}When fixed effects are absorbed the constant is collinear with them and
is not reported; when there are no absorbed fixed effects the intercept is
reported as {cmd:_cons}. The dispersion parameter is reported below the table
as alpha = exp(lnalpha), together with its standard error and confidence
interval.{p_end}

{pstd}The robust and cluster variance estimators follow Stata's maximum
likelihood conventions: {cmd:vce(robust)} scales the sandwich built from the
full influence functions (slopes and log-alpha) by N/(N-1) and
{cmd:cluster()} by G/(G-1), so results match {helpb nbreg} run with explicit
fixed-effect dummies.{p_end}

{pstd}{bf:About the incidental-parameters problem.} As with logit, the
unconditional fixed-effects NB2 MLE is consistent for a single (group) fixed
effect when the number of observations per group grows; for short panels and
one panel dimension the conditional likelihood estimator {helpb xtnbreg}, fe
({help regfenbreg##ref_orig4:Hausman, Hall, and Griliches (1984)}) uses a different model for group heterogeneity. With
multiple or interacted fixed effects,
{helpb regfenbreg} reports the unconditional (fixed-effects) MLE and, with many
units and short panels, may be subject to the incidental-parameters
bias ({help regfenbreg##ref_orig7:Neyman and Scott (1948)};
{help regfenbreg##ref_orig8:Fernandez-Val and Weidner (2016)}).{p_end}

{pstd}{bf:Other models.} No derived command is provided for censored or
truncated regression with absorbed fixed effects (Tobit-type models or
{cmd:truncreg}-type truncated regression): unlike the count models, the
censored/truncated likelihood has no sufficient statistic for fixed effects,
the unconditional fixed-effects MLE is inconsistent with fixed T
({help regfenbreg##ref_orig7:Neyman and Scott 1948};
{help regfenbreg##ref_orig8:Fernandez-Val and Weidner 2016}), and
{cmd:xttobit} offers only
random effects while {cmd:truncreg} is cross-sectional. For count data the
Poisson PPML estimator of {helpb regfeppml} remains consistent for the
conditional mean even when the data are negative binomial, so
{helpb regfeppml} with clustered or robust standard errors is the recommended
robustness route; {helpb regfenbreg} adds the NB2 maximum-likelihood fit when
the variance function is of interest.{p_end}

{marker nonlin}{...}
{title:Nonlinear combinations}

{pstd}The nonlinear quantities of interest in a count model, such as a ratio
of coefficients or a marginal effect, are nonlinear combinations of the
slope coefficients. Because the estimation results post {cmd:e(b)} and
{cmd:e(V)} in the usual way, inference for them is available from the delta
method through {cmd:nlcom} (or {cmd:margins} where applicable). For a ratio
of coefficients, for example:{p_end}

{p 8 8 2}{cmd:. nlcom (ratio: _b[tenure]/_b[ttl_exp])}{p_end}

{pstd}For NB2 the average partial (marginal) effect of {it:x_j} is still
b_j E[mu_i], where mu_i = exp(x_i'b + a_g) is the fitted mean; the average
factor E[mu_i] can be computed from the fitted values (for example with
{cmd:residuals()} so that mu = y - residuals) and {cmd:nlcom} then gives its
delta-method standard error.{p_end}

{marker options}{...}
{title:Options}

{pstd}{opt absorb(absvars)} lists the fixed effects to absorb. Absorbed
slopes ({cmd:g#c.z}) are not supported in the negative binomial
model.{p_end}

{pstd}{opt exposure(varname)} and {opt offset(varname)} enter the linear
predictor on the log scale, as in {helpb nbreg}.{p_end}

{pstd}{cmd:vce(robust)} and {cmd:vce(cluster clustervars)} (multiway
inclusion-exclusion) are available; {cmd:vce(unadjusted)} is the default and
reports the inverse observed information.{p_end}

{pstd}Analytic weights are not supported yet in {helpb regfenbreg}.{p_end}

{marker method}{...}
{title:Method}

{pstd}The model is log{it:E}[y|x] = x'b + a_g + offset with
Var(y|x) = mu + alpha mu^2. Let q = log(alpha) and theta = 1/alpha. The
log-likelihood contribution is

{p 8 15 2}l_i = ln Gamma(y_i + theta) - ln Gamma(theta) - ln Gamma(y_i + 1)
+ theta ln(theta/(theta + mu_i)) + y_i ln(mu_i/(theta + mu_i)){p_end}

{pstd}and the Newton system for (b, a, q) is solved through its Schur
complement: the (b, a) block is H = Z'DZ with
D_i = mu_i(1 + alpha y_i)/(1 + alpha mu_i)^2, the cross derivative with q is
c_i = -alpha mu_i (y_i - mu_i)/(1 + alpha mu_i)^2, and the scalar q direction
uses H_qq (the observed curvature of the log-likelihood in q). Each Newton
step therefore needs one weighted absorption pass of the design and the two
score vectors; the covariance is the inverse observed information
({cmd:vce(unadjusted)}) or the sandwich from the influence functions of the
full parameter vector ({cmd:vce(robust)}, {cmd:vce(cluster)}).{p_end}

{marker examples}{...}
{title:Examples}

{pstd}{bf:Setup}{p_end}
{phang2}{stata "webuse nlswork, clear":webuse nlswork, clear}{p_end}

{pstd}{bf:Two-way fixed effects}{p_end}
{phang2}{stata "regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)":regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)}{p_end}
{phang2}Equivalent to: {stata "nbreg wks_work tenure ttl_exp i.ind_code i.year, vce(robust)":nbreg wks_work tenure ttl_exp i.ind_code i.year, vce(robust)}{p_end}

{pstd}{bf:Clustered by individual}{p_end}
{phang2}{stata "regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) cluster(idcode)":regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) cluster(idcode)}{p_end}
{phang2}Equivalent to: {stata "nbreg wks_work tenure ttl_exp i.ind_code i.year, vce(cluster idcode)":nbreg wks_work tenure ttl_exp i.ind_code i.year, vce(cluster idcode)}{p_end}

{pstd}{bf:With an exposure}{p_end}
{phang2}{stata "regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) exposure(hours) vce(robust)":regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) exposure(hours) vce(robust)}{p_end}
{phang2}Equivalent to: {stata "nbreg wks_work tenure ttl_exp i.ind_code i.year, exposure(hours) vce(robust)":nbreg wks_work tenure ttl_exp i.ind_code i.year, exposure(hours) vce(robust)}{p_end}

{pstd}{bf:Nonlinear combinations of coefficients}{p_end}
{phang2}{stata "regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)":regfenbreg wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)}{p_end}
{phang2}{stata "nlcom (ratio: _b[tenure]/_b[ttl_exp])":nlcom (ratio: _b[tenure]/_b[ttl_exp])}{p_end}

{pstd}{bf:Compare with the far more common Poisson PPML}{p_end}
{phang2}{stata "regfeppml wks_work tenure ttl_exp, absorb(ind_code year) cluster(idcode)":regfeppml wks_work tenure ttl_exp, absorb(ind_code year) cluster(idcode)}{p_end}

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
{synopt:{cmd:e(alpha)}}NB2 dispersion parameter alpha{p_end}
{synopt:{cmd:e(lnalpha)}}{cmd:ln(alpha)}{p_end}
{synopt:{cmd:e(se_alpha)}}standard error of alpha{p_end}
{synopt:{cmd:e(se_lnalpha)}}standard error of {cmd:ln(alpha)}{p_end}
{synopt:{cmd:e(regfe_iters)}}Newton iterations{p_end}
{synopt:{cmd:e(regfe_converged)}}1 if Newton converged{p_end}
{synopt:{cmd:e(regfe_method)}}{cmd:newton-raphson}{p_end}
{synopt:{cmd:e(absvars)}}absorbed fixed effects{p_end}
{synopt:{cmd:e(vce)}}{cmd:unadjusted}, {cmd:robust}, or {cmd:cluster}{p_end}
{synopt:{cmd:e(cmd)}}{helpb regfenbreg}{p_end}
{synopt:{cmd:e(N_clust)}}number of clusters (with {cmd:cluster()}){p_end}
{synopt:{cmd:e(predict)}}{helpb regfe_p}{p_end}
{synopt:{cmd:e(regfe_version)}}version of {helpb regfenbreg}{p_end}
{synopt:{cmd:e(title)}}model title{p_end}
{p2colreset}{...}

{pstd}For the distinction between conditional count models and unrestricted group intercepts see {help regfenbreg##ref_aw:Allison and Waterman (2002)}. {help regfenbreg##ref_bias:Hahn and Newey (2004)} discuss nonlinear panel bias.{p_end}

{pstd}Use {helpb predict} with {cmd:nooffset} to exclude the known offset or log exposure. Absorbed effects are excluded. The estimator returns error 430 if the iteration limit is reached without convergence.{p_end}

{pstd}{cmd:e(sample)} marks retained observations. {cmd:residuals()} requires a new variable name.{p_end}

{marker references}{...}
{title:References}

{marker ref_base11}{...}
{phang}
Abowd, John M., Robert H. Creecy, and Francis Kramarz. 2002. "Computing Person
and Firm Effects Using Linked Longitudinal Employer-Employee Data." LEHD
Technical Paper TP-2002-06, U.S. Census Bureau.{p_end}

{marker ref_aw}{...}
{phang}
Allison, P. D. and R. P. Waterman. 2002. "Fixed-effects negative binomial regression models." {it:Sociological Methodology} 32: 247-265. {browse "https://doi.org/10.1111/1467-9531.00117":doi:10.1111/1467-9531.00117}{p_end}

{marker ref_cm}{...}
{phang}
Cameron, A. C. and D. L. Miller. 2015. "A practitioner's guide to cluster-robust inference." {it:Journal of Human Resources} 50: 317-372. {browse "https://doi.org/10.3368/jhr.50.2.317":doi:10.3368/jhr.50.2.317}{p_end}

{marker ref_orig6}{...}
{phang}
Cameron, A. Colin, and Pravin K. Trivedi. 2013. {it:Regression Analysis of
Count Data}. 2nd ed. Cambridge: Cambridge University Press.
{browse "https://doi.org/10.1017/CBO9781139013567":doi:10.1017/CBO9781139013567}.{p_end}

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

{marker ref_orig8}{...}
{phang}
Fernandez-Val, Ivan, and Martin Weidner. 2016. "Individual and Time Effects in
Nonlinear Panel Models with Large N, T." {it:Journal of Econometrics} 192(1):
291-312.
{browse "https://doi.org/10.1016/j.jeconom.2015.12.014":doi:10.1016/j.jeconom.2015.12.014}.{p_end}

{marker ref_base9}{...}
{phang}
Frisch, Ragnar, and Frederick V. Waugh. 1933. "Partial Time Regressions as
Compared with Individual Trends." {it:Econometrica} 1(4): 387-401.
{browse "https://doi.org/10.2307/1907330":doi:10.2307/1907330}.{p_end}

{marker ref_orig1}{...}
{phang}
Gaure, Simen. 2013. "OLS with Multiple High Dimensional Category Variables."
{it:Computational Statistics & Data Analysis} 66: 8-18.
{browse "https://doi.org/10.1016/j.csda.2013.03.024":doi:10.1016/j.csda.2013.03.024}.{p_end}

{marker ref_pp}{...}
{phang}
Gourieroux, C., A. Monfort and A. Trognon. 1984. "Pseudo maximum likelihood methods: Applications to Poisson models." {it:Econometrica} 52: 701-720. {browse "https://doi.org/10.2307/1913472":doi:10.2307/1913472}{p_end}

{marker ref_orig0}{...}
{phang}
Guimaraes, Paulo, and Pedro Portugal. 2010. "A Simple Feasible Procedure to Fit
Models with High-Dimensional Fixed Effects." {it:Stata Journal} 10(4): 628-649.
{browse "https://doi.org/10.1177/1536867X1101000406":doi:10.1177/1536867X1101000406}.{p_end}

{marker ref_bias}{...}
{phang}
Hahn, J. and W. Newey. 2004. "Jackknife and analytical bias reduction for nonlinear panel models." {it:Econometrica} 72: 1295-1319. {browse "https://doi.org/10.1111/j.1468-0262.2004.00533.x":doi:10.1111/j.1468-0262.2004.00533.x}{p_end}

{marker ref_orig4}{...}
{phang}
Hausman, Jerry A., Bronwyn H. Hall, and Zvi Griliches. 1984. "Econometric
Models for Count Data with an Application to the Patents-R&D Relationship."
{it:Econometrica} 52(4): 909-938.
{browse "https://doi.org/10.2307/1911191":doi:10.2307/1911191}.{p_end}

{marker ref_base14}{...}
{phang}
Hestenes, Magnus R., and Eduard Stiefel. 1952. "Methods of Conjugate Gradients
for Solving Linear Systems." {it:Journal of Research of the National Bureau of
Standards} 49(6): 409-436.
{browse "https://doi.org/10.6028/jres.049.044":doi:10.6028/jres.049.044}.{p_end}

{marker ref_orig5}{...}
{phang}
Hilbe, Joseph M. 2011. {it:Negative Binomial Regression}. 2nd ed. Cambridge:
Cambridge University Press.
{browse "https://doi.org/10.1017/CBO9780511973420":doi:10.1017/CBO9780511973420}.{p_end}

{marker ref_base13}{...}
{phang}
Irons, Bruce M., and Robert C. Tuck. 1969. "A Version of the Aitken Accelerator
for Computer Iteration." {it:International Journal for Numerical Methods in
Engineering} 1(3): 275-277.
{browse "https://doi.org/10.1002/nme.1620010306":doi:10.1002/nme.1620010306}.{p_end}

{marker ref_base10}{...}
{phang}
Lovell, Michael C. 1963. "Seasonal Adjustment of Economic Time Series and
Multiple Regression Analysis." {it:Journal of the American Statistical
Association} 58(304): 993-1010.
{browse "https://doi.org/10.1080/01621459.1963.10480682":doi:10.1080/01621459.1963.10480682}.{p_end}

{marker ref_base16}{...}
{phang}
McCullagh, Peter, and John A. Nelder. 1989. {it:Generalized Linear Models}.
2nd ed. London: Chapman and Hall.{p_end}

{marker ref_base15}{...}
{phang}
Nelder, John A., and Robert W. M. Wedderburn. 1972. "Generalized Linear
Models." {it:Journal of the Royal Statistical Society, Series A} 135(3):
370-384.
{browse "https://doi.org/10.2307/2344614":doi:10.2307/2344614}.{p_end}

{marker ref_orig7}{...}
{phang}
Neyman, Jerzy, and Elizabeth L. Scott. 1948. "Consistent Estimates Based on
Partially Consistent Observations." {it:Econometrica} 16(1): 1-32.
{browse "https://doi.org/10.2307/1914288":doi:10.2307/1914288}.{p_end}

{marker ref_base12}{...}
{phang}
Somaini, Paulo, and Frank A. Wolak. 2016. "An Algorithm to Estimate the Two-Way
Fixed Effects Model." {it:Journal of Econometric Methods} 5(1): 143-152.
{browse "https://doi.org/10.1515/jem-2014-0008":doi:10.1515/jem-2014-0008}.{p_end}

{marker ref_stamm}{...}
{phang}
Stammann, A. 2018. "Fast and feasible estimation of generalized linear models with high-dimensional k-way fixed effects." {browse "https://arxiv.org/abs/1707.01815v3":arXiv:1707.01815v3}.{p_end}

{marker ref_pw}{...}
{phang}
Wooldridge, J. M. 1999. "Distribution-free estimation of some nonlinear panel data models." {it:Journal of Econometrics} 90: 77-97. {browse "https://doi.org/10.1016/S0304-4076(98)00033-5":doi:10.1016/S0304-4076(98)00033-5}{p_end}

{marker author}{...}
{title:Author}

{phang2}{it:{opt Weiwei ZHENG}}{p_end}
{phang2}{it:Email: vivid_zheng@126.com}{p_end}
{phang2}Homepage: {browse "https://weiweizheng.eu.org":https://weiweizheng.eu.org}{p_end}

{marker seealso}{...}
{title:Also see}

{pstd}
{helpb regfe}, {helpb regfeppml}, {helpb regfelogit}, {helpb regfeiv}, {helpb nbreg}, {helpb xtnbreg}, {helpb reghdfe}{p_end}
