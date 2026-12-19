{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
{vieweralsosee "xtpsvarcsd lagsel" "help xtpsvarcsd_lagsel"}{...}
{vieweralsosee "xtpsvarcsd factors" "help xtpsvarcsd_factors"}{...}
{vieweralsosee "xtpsvarcsd pool" "help xtpsvarcsd_pool"}{...}
{vieweralsosee "xtpsvarcsd fmvar" "help xtpsvarcsd_fmvar"}{...}
{vieweralsosee "xtpsvarcsd svar" "help xtpsvarcsd_svar"}{...}
{vieweralsosee "xtpsvarcsd proxy" "help xtpsvarcsd_proxy"}{...}
{vieweralsosee "xtpsvarcsd causality" "help xtpsvarcsd_causality"}{...}
{vieweralsosee "xtpsvarcsd hbayes" "help xtpsvarcsd_hbayes"}{...}
{vieweralsosee "xtpsvarcsd s4" "help xtpsvarcsd_s4"}{...}
{vieweralsosee "xtpsvarcsd index" "help xtpsvarcsd_index"}{...}
{vieweralsosee "xtpsvarcsd tvp" "help xtpsvarcsd_tvp"}{...}
{vieweralsosee "xtpsvarcsd plot" "help xtpsvarcsd_plot"}{...}
{vieweralsosee "xtpsvarcsd table" "help xtpsvarcsd_table"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Notation" "xtpsvarcsd_methods##notation"}{...}
{viewerjumpto "Huang 2008" "xtpsvarcsd_methods##huang2008"}{...}
{viewerjumpto "Rebucci 2010" "xtpsvarcsd_methods##rebucci2010"}{...}
{viewerjumpto "Pedroni 2013" "xtpsvarcsd_methods##pedroni2013"}{...}
{viewerjumpto "Empting et al 2026" "xtpsvarcsd_methods##emptingetal2026"}{...}
{viewerjumpto "Nazlioglu and Karul 2024" "xtpsvarcsd_methods##nazliogluandkarul2024"}{...}
{viewerjumpto "Gilhooly Weale and Wieladek 2012" "xtpsvarcsd_methods##gilhoolywealeandwieladek2012"}{...}
{viewerjumpto "Koop and Korobilis 2016" "xtpsvarcsd_methods##koopandkorobilis2016"}{...}
{viewerjumpto "Canova and Ciccarelli 2009" "xtpsvarcsd_methods##canovaandciccarelli2009"}{...}
{viewerjumpto "Canova and Ciccarelli 2004" "xtpsvarcsd_methods##canovaandciccarelli2004"}{...}
{viewerjumpto "Numerical checks" "xtpsvarcsd_methods##numericalchecks"}{...}
{viewerjumpto "References" "xtpsvarcsd_methods##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_methods##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_methods##alsosee"}{...}
{title:Title}

{p2colset 5 30 32 2}{...}
{p2col:{bf:xtpsvarcsd methods} {hline 2}}Methods and formulas: from the papers to the code{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {bf:methods}{p_end}


{marker notation}{...}
{title:Notation}


{pstd}
Units {it:i} = 1..N, periods {it:t} = 1..T, {it:m} (or K, G) variables per unit, {it:p} lags. {it:vec} stacks columns; {it:#} is the Kronecker product. The Mata functions named below are in {cmd:_xtpsvarcsd_core.mata}, {cmd:_xtpsvarcsd_bayes.mata} and {cmd:_xtpsvarcsd_tvp.mata}.



{marker huang2008}{...}
{title:Huang 2008}


{phang2}1. Equation (2.1)-(2.2): {it:y_it = J_i(L) Dy_i,t-1 + A_i y_i,t-1 + x_it}, least squares by unit ({cmd:_xpsv_fmunit}).{p_end}
{phang2}2. Residuals of all units and equations form a T x mN matrix; principal components with F'F/T = I ({cmd:_xpsv_pca}); criteria PCp and ICp with mN in place of N ({cmd:_xpsv_ic}). The logarithm in the first criterion is ln(mNT/(mN+T)) as in Bai and Ng (2002).{p_end}
{phang2}3. FM: long-run covariances of (x, Dy_t-1) with the chosen kernel ({cmd:_xpsv_lrv}); the endogeneity and serial-correlation terms of Phillips (1995) correct the block of lagged levels only.{p_end}
{phang2}4. UFM: steps 3 with the new residuals until the change is below 0.001 or 30 rounds.{p_end}
{phang2}5. AUG: the factors are added as regressors, and step 3 is applied to the error net of the factors.{p_end}
{phang2}6. Mean group: average over units, variance = sum of squared deviations / (N(N-1)).{p_end}


{marker rebucci2010}{...}
{title:Rebucci 2010}


{pstd}
FE: within estimator, equation by equation, covariance S # (X'X)^-1 or clustered by unit. MG: average of unit estimates. IV: first differences with y_t-2 and further lagged differences as instruments. The Swamy statistic sums the squared distances of the unit estimates from their precision-weighted mean; it is chi-squared with K^2 p (N-1) degrees of freedom. The Hausman statistic uses the positive part of V(MG)-V(FE).



{marker pedroni2013}{...}
{title:Pedroni 2013}


{pstd}
Steps 1 to 6 of section 2 are in {cmd:_xpsv_pedroni}. Identification: {it:short}, A(0) = chol(Sigma); {it:long}, A(0) = F(1) chol(F(1)^-1 Sigma F(1)^-1'), with F(1) = I - F_1 - ... - F_p. Loadings: correlation of the composite and common shocks. Responses to common shocks: A_i(L) Lambda_i; to idiosyncratic shocks: A_i(L)(I - Lambda_i Lambda_i')^1/2. Fitted responses: equations (10)-(11), cross-section regressions on unit characteristics.



{marker emptingetal2026}{...}
{title:Empting et al 2026}


{phang2}1. VAR by unit, B0_i = chol(Sigma_i), baseline shocks u B0_i^-1' ({cmd:_xpsv_pmg}).{p_end}
{phang2}2. Pooled moment Psi = mean over i and t of (baseline shock x proxy'); singular value decomposition; rotation NQ, MR, JL or LT ({cmd:_xpsv_q1}).{p_end}
{phang2}3. Mean-group responses, horizon by horizon.{p_end}
{phang2}4. Algorithm 1: blocks of periods (the same for all units) and circular blocks of units; residuals recentred by position in the block; recursive design; steps 1-3 repeated ({cmd:_xpsv_pbb}).{p_end}
{phang2}5. Algorithm 2: a first loop gives the bias of the coefficients, with the stationarity adjustment of Kilian ({cmd:bias(kilian)}) or without it ({cmd:bias(full)}).{p_end}


{marker nazliogluandkarul2024}{...}
{title:Nazlioglu and Karul 2024}


{pstd}
PANIC: principal components of the differenced panel, idiosyncratic parts accumulated. PANICCA: regression of the differences on their cross-section averages, residuals accumulated ({cmd:_xpsv_defactor}). Equation (5): VAR(k+d) in levels; Wald test on the first k lags with the variance S(Z'Z)^-1 ({cmd:_xpsv_lavar}). Equations (6)-(7): P and Pm.



{marker gilhoolywealeandwieladek2012}{...}
{title:Gilhooly Weale and Wieladek 2012}


{pstd}
Conditionals of section II, drawn in turn: (4) unit coefficients given the factors, with the full error covariance; (5) common mean; (6) lambda, inverse gamma with CK^2p + v degrees of freedom; (7) Sigma_c, inverse Wishart; (8) factors, N(0,1) prior, one equation each; (9) loadings, lower triangular within an equation and first loading positive. L_c(k,n) is the ratio of residual variances of univariate autoregressions. {cmd:ident(mixed)} is scheme II. Equation (13): historical decomposition, averaged over draws.



{marker koopandkorobilis2016}{...}
{title:Koop and Korobilis 2016}


{pstd}
Priors (A.2)-(A.14). {cmd:sampler(exact)} differs from the printed algorithm in four points. (i) Indicators are drawn with the coefficients of the block integrated out, and the block is redrawn at once. (ii) Homogeneity restrictions enter as a quadratic penalty on all pairs at the same time, instead of the mean shift of (A.15). (iii) Gamma(1, theta) for the slab precisions is read with mean 1 and theta degrees of freedom (Koop 2003), so the full conditional has shape (theta + block size)/2 and rate (theta + sum of squares / c)/2, with c = 1 under the slab. (iv) The data are divided by one standard deviation per variable, averaged over the units, which leaves the restrictions unchanged. {cmd:sampler(paper)} keeps the mean shift and conditions on the coefficients. Sigma^-1 = Psi Psi' with Psi upper triangular. The probability of inclusion is common to the restrictions of a type.



{marker canovaandciccarelli2009}{...}
{title:Canova and Ciccarelli 2009}


{pstd}
Equations (2)-(5): y_t = X_t theta_t + v_t, theta_t = (1-rho) thetabar + rho theta_t-1 + eta_t, v_t ~ N(0, (1 + s2 x_t'x_t) Omega). Conditionals (23); filter and simulation smoother (24); random-walk Metropolis step for s2. Default prior: b^-1 ~ G(5, .5), Omega^-1 ~ W((z1 Omega_OLS)^-1, z1), z1 = NG + 50, theta_0 = OLS. Responses (32): paths with the coefficients drifting after the shock. Marginal likelihood: Chib (1995) with the states integrated out, harmonic mean, Schwarz.



{marker canovaandciccarelli2004}{...}
{title:Canova and Ciccarelli 2004}


{pstd}
Equation (2) with coefficients alpha_i + theta_t. The own lags of a unit come first (matrix E_i). Error covariance Sigma # H. Gibbs conditionals of the appendix; theta by filter and simulation smoother; Minnesota variances of section 4.2 ({cmd:_xpsb_minn}). Empirical Bayes: filter on (alpha_1..alpha_N, theta), one-step predictive density, simplex search. Turning points: definition 5.1, a downturn after T+h when the two previous values and the next one are lower.



{marker numericalchecks}{...}
{title:Numerical checks}


{pstd}
The package was run on the simulation designs of the papers and against the R package pvars. The results are in {cmd:xtpsvarcsd_montecarlo_results.txt}, distributed with the source, and can be repeated with {cmd:xtpsvarcsd_montecarlo.do}.


{marker references}{...}
{title:References}

{phang}
Huang, X. 2008. Panel vector autoregression under cross-sectional dependence. {it:Econometrics Journal} 11(2): 219-243. {browse "https://doi.org/10.1111/j.1368-423X.2008.00240.x"}

{phang}
Rebucci, A. 2010. Estimating VARs with long stationary heterogeneous panels: A comparison of the fixed effect and the mean group estimators. {it:Economic Modelling} 27(5): 1183-1198. {browse "https://doi.org/10.1016/j.econmod.2010.03.001"}

{phang}
Pedroni, P. 2013. Structural panel VARs. {it:Econometrics} 1(2): 180-206. {browse "https://doi.org/10.3390/econometrics1020180"}

{phang}
Empting, L., S. {c O:}zt{c u:}rk, S. Maxand, and K. Wagner. 2026. Inference in panel SVARs with two-way dependence. arXiv:2610.11898. {browse "https://arxiv.org/abs/2610.11898"}

{phang}
Nazlioglu, S., and C. Karul. 2024. Testing for Granger causality in heterogeneous panels with cross-sectional dependence. {it:Empirical Economics} 67(4): 1541-1579. {browse "https://doi.org/10.1007/s00181-024-02589-w"}

{phang}
Gilhooly, R., M. Weale, and T. Wieladek. 2012. Estimation of short dynamic panels in the presence of cross-sectional dependence and dynamic heterogeneity. External MPC Unit Discussion Paper 38, Bank of England.

{phang}
Koop, G. 2003. {it:Bayesian Econometrics}. Chichester: Wiley.

{phang}
Koop, G., and D. Korobilis. 2016. Model uncertainty in panel vector autoregressive models. {it:European Economic Review} 81: 115-131. {browse "https://doi.org/10.1016/j.euroecorev.2015.09.006"}

{phang}
Canova, F., and M. Ciccarelli. 2004. Forecasting and turning point predictions in a Bayesian panel VAR model. {it:Journal of Econometrics} 120(2): 327-359. {browse "https://doi.org/10.1016/S0304-4076(03)00216-1"}

{phang}
Canova, F., and M. Ciccarelli. 2009. Estimating multicountry VAR models. {it:International Economic Review} 50(3): 929-959. {browse "https://doi.org/10.1111/j.1468-2354.2009.00554.x"}

{phang}
Bai, J., and S. Ng. 2002. Determining the number of factors in approximate factor models. {it:Econometrica} 70(1): 191-221. {browse "https://doi.org/10.1111/1468-0262.00273"}

{phang}
Phillips, P. C. B. 1995. Fully modified least squares and vector autoregression. {it:Econometrica} 63(5): 1023-1078. {browse "https://doi.org/10.2307/2171721"}

{phang}
Chib, S. 1995. Marginal likelihood from the Gibbs output. {it:Journal of the American Statistical Association} 90(432): 1313-1321. {browse "https://doi.org/10.1080/01621459.1995.10476635"}

{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
Email: {browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{break}
GitHub: {browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Overview: {help xtpsvarcsd}{p_end}
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {bf:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
