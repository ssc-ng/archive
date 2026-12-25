{smcl}
{* *! version 2.2.0 24dec2026}{...}
{vieweralsosee "[R] poisson" "help poisson"}{...}
{vieweralsosee "regfe" "help regfe"}{...}
{vieweralsosee "regfelogit" "help regfelogit"}{...}
{viewerjumpto "Title" "regfeppml##title"}{...}
{viewerjumpto "Syntax" "regfeppml##syntax"}{...}
{viewerjumpto "Description" "regfeppml##description"}{...}
{viewerjumpto "Nonlinear combinations" "regfeppml##nonlin"}{...}
{viewerjumpto "Options" "regfeppml##options"}{...}
{viewerjumpto "Method" "regfeppml##method"}{...}
{viewerjumpto "Examples" "regfeppml##examples"}{...}
{viewerjumpto "Stored results" "regfeppml##results"}{...}
{viewerjumpto "References" "regfeppml##references"}{...}
{viewerjumpto "Author" "regfeppml##author"}{...}
{viewerjumpto "Also see" "regfeppml##seealso"}{...}
{marker title}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col :{helpb regfeppml} {hline 2}}PPML (Poisson pseudo-maximum likelihood)
                  with high-dimensional fixed effects and an independent
                  Rust-native numerical engine{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}{helpb regfeppml} {it:depvar} [{it:indepvars}] {ifin} [{it:weight}]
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
{helpb regfeppml} estimates a Poisson (log-link) model by iteratively reweighted
least squares (PPML) with arbitrarily many high-dimensional fixed effects,
following {help regfeppml##ref_orig0:Santos Silva and Tenreyro (2006)} and
{help regfeppml##ref_orig5:Correia, Guimaraes, and Zylkin (2020)}. Each IRLS
iteration absorbs the fixed effects with the same independent Rust-native
engine used by {helpb regfe}, which is faster than {helpb reghdfe} on large
panels. The reweighted least-squares step follows the generalized linear model
formulation of {help regfeppml##ref_orig6:Nelder and Wedderburn (1972)} and
{help regfeppml##ref_orig7:McCullagh and Nelder (1989)}.{p_end}

{pstd}When fixed effects are absorbed the constant is collinear with them and
is not reported; when there are no absorbed fixed effects the intercept is
reported as {cmd:_cons}.{p_end}

{pstd}The robust and cluster variance estimators follow Stata's maximum
likelihood conventions: {cmd:vce(robust)} scales the sandwich by
N/(N-1) and {cmd:cluster()} by G/(G-1), so results match {helpb poisson} run
with explicit fixed-effect dummies.{p_end}

{marker nonlin}{...}
{title:Nonlinear combinations}

{pstd}The nonlinear quantities of interest in a count model, such as a ratio
of coefficients or a marginal effect, are nonlinear combinations of the
slope coefficients. Because the estimation results post {cmd:e(b)} and
{cmd:e(V)} in the usual way, inference for them is available from the delta
method through {cmd:nlcom} (or {cmd:margins} where applicable). For a ratio
of coefficients, for example:{p_end}

{p 8 8 2}{cmd:. nlcom (ratio: _b[tenure]/_b[ttl_exp])}{p_end}

{pstd}For PPML the average partial (marginal) effect of {it:x_j} is
{it:E}[mu_i] x {it:b_j}, where mu_i = exp(x_i'b + a_g) is the fitted mean;
the average factor E[mu_i] can be computed from the fitted values and
{cmd:nlcom} then gives its delta-method standard error.{p_end}

{pstd}The wild cluster bootstrap of {helpb regfe} is a test-inversion
procedure for the slope coefficients and is not extended to nonlinear
combinations here: a wild bootstrap for a nonlinear restriction would need
restricted estimation under the nonlinear null.{p_end}

{marker options}{...}
{title:Options}

{pstd}{opt absorb(absvars)} is required. Absorbed slopes ({cmd:g#c.z}) are not
supported in PPML.{p_end}

{pstd}{opt exposure(varname)} and {opt offset(varname)} enter the linear
predictor on the log scale, as in {helpb poisson}.{p_end}

{pstd}{cmd:vce(unadjusted)} is the default; with {cmd:pweight} the default
is {cmd:vce(robust)}. {cmd:vce(cluster clustervars)} allows one or more
cluster variables (multiway inclusion-exclusion).{p_end}

{marker method}{...}
{title:Method}

{pstd}The model is log{it:E}[y|x] = x'b + a_g + offset, where a_g are the
absorbed fixed effects. IRLS forms the working response z = eta + (y-mu)/mu
and weights w = mu, absorbs the fixed effects with the weighted
{direct} / {cmd:map,irons-tuck} / Krylov engine of {helpb regfe}, solves the
residualised weighted least squares for b, and updates the fixed-effect
contribution alpha = P_FE(z - xb) in the weighted-metric projection
({help regfeppml##ref_orig6:Nelder and Wedderburn (1972)}).{p_end}

{marker examples}{...}
{title:Examples}

{pstd}{bf:Setup}{p_end}
{phang2}{stata "webuse nlswork, clear":webuse nlswork, clear}{p_end}

{pstd}{bf:Two-way fixed effects}{p_end}
{phang2}{stata "regfeppml wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)":regfeppml wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)}{p_end}
{phang2}Equivalent to: {stata "poisson wks_work tenure ttl_exp i.ind_code i.year, vce(robust)":poisson wks_work tenure ttl_exp i.ind_code i.year, vce(robust)}{p_end}

{pstd}{bf:Interaction of two absorbed effects}{p_end}
{phang2}{stata "regfeppml wks_work tenure ttl_exp, absorb(ind_code#year) vce(robust)":regfeppml wks_work tenure ttl_exp, absorb(ind_code#year) vce(robust)}{p_end}
{phang2}Equivalent to: {stata "poisson wks_work tenure ttl_exp i.ind_code#i.year, vce(robust)":poisson wks_work tenure ttl_exp i.ind_code#i.year, vce(robust)}{p_end}

{pstd}{bf:Clustered by individual}{p_end}
{phang2}{stata "regfeppml wks_work tenure ttl_exp, absorb(ind_code year) cluster(idcode)":regfeppml wks_work tenure ttl_exp, absorb(ind_code year) cluster(idcode)}{p_end}

{pstd}{bf:With an exposure}{p_end}
{phang2}{stata "regfeppml wks_work tenure ttl_exp, absorb(ind_code year) exposure(hours) vce(robust)":regfeppml wks_work tenure ttl_exp, absorb(ind_code year) exposure(hours) vce(robust)}{p_end}
{phang2}Equivalent to: {stata "poisson wks_work tenure ttl_exp i.ind_code i.year, exposure(hours) vce(robust)":poisson wks_work tenure ttl_exp i.ind_code i.year, exposure(hours) vce(robust)}{p_end}

{pstd}{bf:Nonlinear combinations of coefficients}{p_end}
{phang2}{stata "regfeppml wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)":regfeppml wks_work tenure ttl_exp, absorb(ind_code year) vce(robust)}{p_end}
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
{synopt:{cmd:e(regfe_method)}}{helpb poisson}{p_end}
{synopt:{cmd:e(absvars)}}absorbed fixed effects{p_end}
{synopt:{cmd:e(vce)}}{cmd:unadjusted}, {cmd:robust}, or {cmd:cluster}{p_end}
{synopt:{cmd:e(cmd)}}{helpb regfeppml}{p_end}
{synopt:{cmd:e(N_clust)}}number of clusters (with {cmd:cluster()}){p_end}
{synopt:{cmd:e(predict)}}{helpb regfe_p}{p_end}
{synopt:{cmd:e(title)}}model title{p_end}
{p2colreset}{...}

{pstd}{help regfeppml##ref_pp:Gourieroux, Monfort, and Trognon (1984)} develop pseudo-likelihood estimation. For existence and three-way panel bias see {help regfeppml##ref_cz:Correia, Guimaraes, and Zylkin (2019)} and {help regfeppml##ref_wz:Weidner and Zylkin (2021)}.{p_end}

{pstd}Use {helpb predict} with {cmd:nooffset} to exclude the known offset or log exposure. Absorbed effects are excluded. The estimator returns error 430 if the iteration limit is reached without convergence.{p_end}

{pstd}{cmd:e(sample)} marks retained observations. {cmd:residuals()} requires a new variable name.{p_end}

{marker references}{...}
{title:References}

{marker ref_base10}{...}
{phang}
Abowd, John M., Robert H. Creecy, and Francis Kramarz. 2002. "Computing Person
and Firm Effects Using Linked Longitudinal Employer-Employee Data." LEHD
Technical Paper TP-2002-06, U.S. Census Bureau.{p_end}

{marker ref_cm}{...}
{phang}
Cameron, A. C. and D. L. Miller. 2015. "A practitioner's guide to cluster-robust inference." {it:Journal of Human Resources} 50: 317-372. {browse "https://doi.org/10.3368/jhr.50.2.317":doi:10.3368/jhr.50.2.317}{p_end}

{marker ref_cz}{...}
{phang}
Correia, S., P. Guimaraes and T. Zylkin. 2019. "Verifying the existence of maximum likelihood estimates for generalized linear models." {browse "https://arxiv.org/abs/1903.01633":arXiv:1903.01633}.{p_end}

{marker ref_orig5}{...}
{phang}
Correia, Sergio, Paulo Guimaraes, and Tom Zylkin. 2020. "Fast Poisson
Estimation with High-Dimensional Fixed Effects." {it:Stata Journal} 20(1):
95-115.
{browse "https://doi.org/10.1177/1536867X20909691":doi:10.1177/1536867X20909691}.{p_end}

{marker ref_orig3}{...}
{phang}
Correia, Sergio. 2016. "A Feasible Estimator for Linear Models with Multi-Way
Fixed Effects." 2016 Stata Conference, Stata Users Group.
{browse "https://EconPapers.repec.org/RePEc:boc:scon16:24":https://EconPapers.repec.org/RePEc:boc:scon16:24}.{p_end}

{marker ref_orig4}{...}
{phang}
Correia, Sergio. 2017. "Linear Models with High-Dimensional Fixed Effects: An
Efficient and Feasible Estimator." Working paper.
{browse "https://www.scorreia.com/research/hdfe.pdf":https://www.scorreia.com/research/hdfe.pdf}.{p_end}

{marker ref_base8}{...}
{phang}
Frisch, Ragnar, and Frederick V. Waugh. 1933. "Partial Time Regressions as
Compared with Individual Trends." {it:Econometrica} 1(4): 387-401.
{browse "https://doi.org/10.2307/1907330":doi:10.2307/1907330}.{p_end}

{marker ref_orig2}{...}
{phang}
Gaure, Simen. 2013. "OLS with Multiple High Dimensional Category Variables."
{it:Computational Statistics & Data Analysis} 66: 8-18.
{browse "https://doi.org/10.1016/j.csda.2013.03.024":doi:10.1016/j.csda.2013.03.024}.{p_end}

{marker ref_pp}{...}
{phang}
Gourieroux, C., A. Monfort and A. Trognon. 1984. "Pseudo maximum likelihood methods: Applications to Poisson models." {it:Econometrica} 52: 701-720. {browse "https://doi.org/10.2307/1913472":doi:10.2307/1913472}{p_end}

{marker ref_orig1}{...}
{phang}
Guimaraes, Paulo, and Pedro Portugal. 2010. "A Simple Feasible Procedure to Fit
Models with High-Dimensional Fixed Effects." {it:Stata Journal} 10(4): 628-649.
{browse "https://doi.org/10.1177/1536867X1101000406":doi:10.1177/1536867X1101000406}.{p_end}

{marker ref_bias}{...}
{phang}
Hahn, J. and W. Newey. 2004. "Jackknife and analytical bias reduction for nonlinear panel models." {it:Econometrica} 72: 1295-1319. {browse "https://doi.org/10.1111/j.1468-0262.2004.00533.x":doi:10.1111/j.1468-0262.2004.00533.x}{p_end}

{marker ref_base13}{...}
{phang}
Hestenes, Magnus R., and Eduard Stiefel. 1952. "Methods of Conjugate Gradients
for Solving Linear Systems." {it:Journal of Research of the National Bureau of
Standards} 49(6): 409-436.
{browse "https://doi.org/10.6028/jres.049.044":doi:10.6028/jres.049.044}.{p_end}

{marker ref_base12}{...}
{phang}
Irons, Bruce M., and Robert C. Tuck. 1969. "A Version of the Aitken Accelerator
for Computer Iteration." {it:International Journal for Numerical Methods in
Engineering} 1(3): 275-277.
{browse "https://doi.org/10.1002/nme.1620010306":doi:10.1002/nme.1620010306}.{p_end}

{marker ref_base9}{...}
{phang}
Lovell, Michael C. 1963. "Seasonal Adjustment of Economic Time Series and
Multiple Regression Analysis." {it:Journal of the American Statistical
Association} 58(304): 993-1010.
{browse "https://doi.org/10.1080/01621459.1963.10480682":doi:10.1080/01621459.1963.10480682}.{p_end}

{marker ref_orig7}{...}
{phang}
McCullagh, Peter, and John A. Nelder. 1989. {it:Generalized Linear Models}.
2nd ed. London: Chapman and Hall.{p_end}

{marker ref_orig6}{...}
{phang}
Nelder, John A., and Robert W. M. Wedderburn. 1972. "Generalized Linear
Models." {it:Journal of the Royal Statistical Society, Series A} 135(3):
370-384.
{browse "https://doi.org/10.2307/2344614":doi:10.2307/2344614}.{p_end}

{marker ref_orig0}{...}
{phang}
Santos Silva, J. M. C., and Silvana Tenreyro. 2006. "The Log of Gravity."
{it:Review of Economics and Statistics} 88(4): 641-658.
{browse "https://doi.org/10.1162/rest.88.4.641":doi:10.1162/rest.88.4.641}.{p_end}

{marker ref_base11}{...}
{phang}
Somaini, Paulo, and Frank A. Wolak. 2016. "An Algorithm to Estimate the Two-Way
Fixed Effects Model." {it:Journal of Econometric Methods} 5(1): 143-152.
{browse "https://doi.org/10.1515/jem-2014-0008":doi:10.1515/jem-2014-0008}.{p_end}

{marker ref_stamm}{...}
{phang}
Stammann, A. 2018. "Fast and feasible estimation of generalized linear models with high-dimensional k-way fixed effects." {browse "https://arxiv.org/abs/1707.01815v3":arXiv:1707.01815v3}.{p_end}

{marker ref_wz}{...}
{phang}
Weidner, M. and T. Zylkin. 2021. "Bias and consistency in three-way gravity models." {it:Journal of International Economics} 132: 103513. {browse "https://doi.org/10.1016/j.jinteco.2021.103513":doi:10.1016/j.jinteco.2021.103513}{p_end}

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
{helpb regfe}, {helpb regfelogit}, {helpb regfenbreg}, {helpb regfeiv}, {helpb reghdfe}, {helpb ppmlhdfe}, {helpb poisson}{p_end}
