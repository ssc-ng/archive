{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
{vieweralsosee "xtpsvarcsd lagsel" "help xtpsvarcsd_lagsel"}{...}
{vieweralsosee "xtpsvarcsd factors" "help xtpsvarcsd_factors"}{...}
{vieweralsosee "xtpsvarcsd pool" "help xtpsvarcsd_pool"}{...}
{vieweralsosee "xtpsvarcsd svar" "help xtpsvarcsd_svar"}{...}
{vieweralsosee "xtpsvarcsd proxy" "help xtpsvarcsd_proxy"}{...}
{vieweralsosee "xtpsvarcsd causality" "help xtpsvarcsd_causality"}{...}
{vieweralsosee "xtpsvarcsd hbayes" "help xtpsvarcsd_hbayes"}{...}
{vieweralsosee "xtpsvarcsd s4" "help xtpsvarcsd_s4"}{...}
{vieweralsosee "xtpsvarcsd index" "help xtpsvarcsd_index"}{...}
{vieweralsosee "xtpsvarcsd tvp" "help xtpsvarcsd_tvp"}{...}
{vieweralsosee "xtpsvarcsd plot" "help xtpsvarcsd_plot"}{...}
{vieweralsosee "xtpsvarcsd table" "help xtpsvarcsd_table"}{...}
{vieweralsosee "xtpsvarcsd methods" "help xtpsvarcsd_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpsvarcsd_fmvar##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_fmvar##description"}{...}
{viewerjumpto "Options" "xtpsvarcsd_fmvar##options"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_fmvar##remarks"}{...}
{viewerjumpto "Interpreting the output" "xtpsvarcsd_fmvar##interpretingtheoutput"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_fmvar##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_fmvar##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_fmvar##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_fmvar##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_fmvar##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:xtpsvarcsd fmvar} {hline 2}}Panel VAR with a factor error structure (Huang 2008){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {bf:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd fmvar} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt l:ags(#)}}lags of the VAR in levels; default {cmd:lags(1)}{p_end}
{synopt:{opt m:ethod(fm|ufm|aug|ols)}}estimator; default {cmd:method(fm)}{p_end}
{synopt:{opt fac:tors(#|crit)}}number of factors, or {cmd:ic1} {cmd:ic2} {cmd:ic3} {cmd:pcp1} {cmd:pcp2} {cmd:pcp3}; default {cmd:factors(ic2)}{p_end}
{synopt:{opt kmax(#)}}largest number of factors; default {cmd:kmax(5)}{p_end}
{synopt:{opt kern:el(name)}}{cmd:parzen} (default), {cmd:bartlett} or {cmd:qs}{p_end}
{synopt:{opt bw:idth(#)}}bandwidth of the long-run covariances; default {cmd:bwidth(5)}{p_end}
{synopt:{opt trend}}constant and trend{p_end}
{synopt:{opt nocons:tant}}no deterministic terms{p_end}
{synopt:{opt st:ep(#)}}response horizon; default {cmd:step(10)}{p_end}
{synopt:{opt l:evel(#)}}confidence level of the response bands{p_end}
{synopt:{opt unit:s}}list the estimates of each unit{p_end}
{synopt:{opt irf:table}}print the responses{p_end}
{synopt:{opt notab:le}}no coefficient table{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
The model is {it:y_it = J_i(L) Dy_i,t-1 + A_i y_i,t-1 + x_it} with {it:x_it = Lambda_i f_t + e_it}. The series may be stationary, integrated, or cointegrated in an unknown way. No pretest of unit roots or cointegration is needed.

{pstd}
{cmd:fmvar} estimates each unit by the fully modified VAR of Phillips (1995) and averages over units. Standard errors come from the dispersion of the unit estimates.



{marker options}{...}
{title:Options}


{phang}
{opt method(ols)} least squares.

{phang}
{opt method(fm)} fully modified least squares. Only the coefficients on the lagged levels are corrected.

{phang}
{opt method(ufm)} updated FM. The FM residuals replace the least-squares residuals and the correction is repeated until the coefficients change by less than 0.001, or 30 times.

{phang}
{opt method(aug)} the estimated factors are added to the VAR as regressors, and the correction is applied to what remains. This estimator has the smallest bias and dispersion in the simulations of Huang (2008) and in ours.

{phang}
{opt factors()} the number of factors enters {cmd:method(aug)} and the dependence test after the factors are removed.



{marker remarks}{...}
{title:Remarks}


{pstd}
In samples of T below 100, FM and UFM overestimate the first own-lag coefficient in the design of Huang (2008), by about 0.11 to 0.18; AUG reduces the bias to about 0.03 to 0.05. Prefer {cmd:method(aug)} when factors are present.

{pstd}
{cmd:method(ufm)} iterates on its own residuals and can diverge when T is close to 10. Do not use it in short panels.

{pstd}
Responses are orthogonalised by the Cholesky factor of the covariance of {it:x_it}, in the order of {it:varlist}. They are averages over units.



{marker interpretingtheoutput}{...}
{title:Interpreting the output}


{phang}
{bf:LD., L2D. rows} short-run coefficients J. They appear when {cmd:lags()} exceeds one.

{phang}
{bf:L. rows} the levels coefficients A. Their eigenvalues close to one signal unit roots.

{phang}
{bf:Pesaran CD table} dependence of the VAR error before and after the factors are removed. The second part should be small in absolute value; |corr| tells how much is left.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd fmvar y1 y2, method(aug) factors(2)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf}{p_end}
{phang2}{cmd:. xtpsvarcsd plot factors}{p_end}
{phang2}{cmd:. xtpsvarcsd table coef using coef.tex, replace}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd fmvar} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N_g), e(T)}}units and periods{p_end}
{synopt:{cmd:e(k_factors)}}number of factors{p_end}
{synopt:{cmd:e(lags), e(step)}}lags and horizon{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b), e(V)}}mean-group coefficients and covariance{p_end}
{synopt:{cmd:e(irf)}}responses: shock, response, step, est, lo, hi, se, median, q25, q75{p_end}
{synopt:{cmd:e(b_units), e(se_units)}}unit estimates{p_end}
{synopt:{cmd:e(A_units)}}levels VAR of each unit{p_end}
{synopt:{cmd:e(Sigma_units)}}error covariance of each unit{p_end}
{synopt:{cmd:e(factors), e(loadings)}}estimated factors and loadings{p_end}
{synopt:{cmd:e(ic), e(khat), e(evshare)}}factor criteria{p_end}
{synopt:{cmd:e(cd)}}dependence tests{p_end}
{synopt:{cmd:e(roots)}}largest root and number of iterations by unit{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Huang, X. 2008. Panel vector autoregression under cross-sectional dependence. {it:Econometrics Journal} 11(2): 219-243. {browse "https://doi.org/10.1111/j.1368-423X.2008.00240.x"}

{phang}
Phillips, P. C. B. 1995. Fully modified least squares and vector autoregression. {it:Econometrica} 63(5): 1023-1078. {browse "https://doi.org/10.2307/2171721"}

{phang}
Bai, J., and S. Ng. 2002. Determining the number of factors in approximate factor models. {it:Econometrica} 70(1): 191-221. {browse "https://doi.org/10.1111/1468-0262.00273"}

{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
Email: {browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{break}
GitHub: {browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Overview: {help xtpsvarcsd}{p_end}
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {bf:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
