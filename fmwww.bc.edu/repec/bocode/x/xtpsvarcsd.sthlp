{smcl}
{* *! version 1.0.0  16dec2026}{...}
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
{vieweralsosee "xtpsvarcsd methods" "help xtpsvarcsd_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpsvarcsd##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd##description"}{...}
{viewerjumpto "Which subcommand should I use" "xtpsvarcsd##whichsubcommandshouldiuse"}{...}
{viewerjumpto "Data requirements" "xtpsvarcsd##datarequirements"}{...}
{viewerjumpto "Examples" "xtpsvarcsd##examples"}{...}
{viewerjumpto "References" "xtpsvarcsd##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd##alsosee"}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{bf:xtpsvarcsd} {hline 2}}Panel VAR and structural panel VAR models under cross-sectional dependence{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {bf:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd} {it:subcommand} [{varlist}] {ifin} [{cmd:,} {it:options}]

{synoptset 14 tabbed}{...}
{synopthdr:subcommand}
{synoptline}
{syntab:Before estimation}
{synopt:{helpb xtpsvarcsd_csd:csd}}cross-sectional dependence of the variables and of the VAR residuals{p_end}
{synopt:{helpb xtpsvarcsd_lagsel:lagsel}}lag order of the unit-specific VARs{p_end}
{synopt:{helpb xtpsvarcsd_factors:factors}}number of common factors in the VAR errors{p_end}
{syntab:Estimation and tests}
{synopt:{helpb xtpsvarcsd_fmvar:fmvar}}VAR with a factor error structure: FM, updated FM, factor-augmented FM; Huang (2008){p_end}
{synopt:{helpb xtpsvarcsd_pool:pool}}fixed effects, mean group and IV, slope homogeneity; Rebucci (2010){p_end}
{synopt:{helpb xtpsvarcsd_svar:svar}}structural VAR with common and idiosyncratic shocks; Pedroni (2013){p_end}
{synopt:{helpb xtpsvarcsd_proxy:proxy}}mean-group (proxy) SVAR with panel block bootstrap; Empting et al. (2026){p_end}
{synopt:{helpb xtpsvarcsd_causality:causality}}Granger non-causality with PANIC or PANICCA; Nazlioglu and Karul (2024){p_end}
{syntab:Bayesian models}
{synopt:{helpb xtpsvarcsd_hbayes:hbayes}}hierarchical VAR with factors for short panels; Gilhooly, Weale and Wieladek (2012){p_end}
{synopt:{helpb xtpsvarcsd_s4:s4}}search over interdependency and homogeneity restrictions; Koop and Korobilis (2016){p_end}
{synopt:{helpb xtpsvarcsd_index:index}}multi-country VAR in index form; Canova and Ciccarelli (2009){p_end}
{synopt:{helpb xtpsvarcsd_tvp:tvp}}time-varying coefficients, forecasts, turning points; Canova and Ciccarelli (2004){p_end}
{syntab:After estimation}
{synopt:{helpb xtpsvarcsd_plot:plot}}graphs{p_end}
{synopt:{helpb xtpsvarcsd_table:table}}tables on screen, in LaTeX or in CSV{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
Subcommands may be abbreviated to three letters or more when the abbreviation is unique.


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd} estimates reduced-form and structural vector autoregressions on panel data whose units are hit by common shocks. Each subcommand follows one paper; {help xtpsvarcsd_methods:methods} maps every step of the code to the equations of that paper.

{pstd}
The starting point is Huang (2008): the VAR error of unit {it:i} is {it:x_it = lambda_i f_t + e_it}, and the series may be any mixture of stationary and unit-root processes. The other subcommands treat dependence in different ways: through common structural shocks, block resampling, defactoring, or a Bayesian prior.



{marker whichsubcommandshouldiuse}{...}
{title:Which subcommand should I use}


{pstd}
{ul:Step 1.} Test dependence with {helpb xtpsvarcsd_csd:csd}. The rest of the workflow depends on the result.

{pstd}
{ul:Step 2.} If independence is rejected, choose by purpose:


{p2colset 5 42 44 2}{...}
{p2col:{it:You want}}{it:Use}{p_end}
{p2line}
{p2col:Reduced-form dynamics, possibly nonstationary, N and T large}{cmd:fmvar}, {cmd:method(aug)}{p_end}
{p2col:Responses split in common and unit-specific shocks}{cmd:svar}{p_end}
{p2col:A shock identified by an external instrument}{cmd:proxy, proxies()}{p_end}
{p2col:Recursive shocks, with bands robust to dependence}{cmd:proxy, cholesky}{p_end}
{p2col:Who Granger-causes whom, without unit-root pretests}{cmd:causality}{p_end}
{p2col:A short panel (T of 5 to 40) with heterogeneous units}{cmd:hbayes}{p_end}
{p2col:Spillovers across a few units, and which of them exist}{cmd:s4}{p_end}
{p2col:Spillovers that change over time, forecasts}{cmd:index}, {cmd:tvp}{p_end}
{p2line}
{p2colreset}{...}

{pstd}
{ul:Step 3.} {cmd:pool} assumes independent units. Use it when independence is not rejected, or to judge how different the slopes are. It prints a warning when its residuals are dependent.



{marker datarequirements}{...}
{title:Data requirements}


{pstd}
Balanced panel without gaps: {cmd:fmvar}, {cmd:proxy}, {cmd:causality} with factor removal, {cmd:hbayes} with factors, {cmd:s4}, {cmd:index}, {cmd:tvp}. Unbalanced panels are accepted by {cmd:csd}, {cmd:lagsel}, {cmd:pool}, {cmd:svar} and {cmd:hbayes} with {cmd:factors(0)}.

{pstd}
{cmd:s4}, {cmd:index} and {cmd:tvp} put all units in one system of {it:N} times {it:G} equations. They are meant for a small number of units (about 2 to 15).



{marker examples}{...}
{title:Examples}


{pstd}Simulate a panel in which two factors move the errors{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 101}{p_end}
{phang2}{cmd:. set obs 60}{p_end}
{phang2}{cmd:. generate t = _n}{p_end}
{phang2}{cmd:. generate f1 = rnormal()}{p_end}
{phang2}{cmd:. generate f2 = rnormal()}{p_end}
{phang2}{cmd:. expand 20}{p_end}
{phang2}{cmd:. bysort t: generate id = _n}{p_end}
{phang2}{cmd:. xtset id t}{p_end}
{phang2}{cmd:. bysort id (t): generate l1 = .4 + .4*runiform() if _n==1}{p_end}
{phang2}{cmd:. bysort id (t): replace l1 = l1[1]}{p_end}
{phang2}{cmd:. generate u1 = l1*f1 + rnormal()}{p_end}
{phang2}{cmd:. generate u2 = l1*f2 + .4*u1 + rnormal()}{p_end}
{phang2}{cmd:. generate y1 = u1 if t==1}{p_end}
{phang2}{cmd:. generate y2 = u2 if t==1}{p_end}
{phang2}{cmd:. forvalues s = 2/60 {c -(}}{p_end}
{phang2}{cmd:.    quietly replace y1 = .5*L.y1 + .1*L.y2 + u1 if t==`s'}{p_end}
{phang2}{cmd:.    quietly replace y2 = .2*L.y1 + .4*L.y2 + u2 if t==`s'}{p_end}
{phang2}{cmd:. {c )-}}{p_end}

{pstd}Test dependence, then estimate{p_end}
{phang2}{cmd:. xtpsvarcsd csd y1 y2}{p_end}
{phang2}{cmd:. xtpsvarcsd fmvar y1 y2, method(aug) irftable}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf}{p_end}
{phang2}{cmd:. xtpsvarcsd svar y1 y2, ident(short)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf, component(all)}{p_end}
{phang2}{cmd:. xtpsvarcsd proxy y1 y2, cholesky reps(200)}{p_end}
{phang2}{cmd:. xtpsvarcsd causality y1 y2}{p_end}

{pstd}A do-file that runs every subcommand comes with the package{p_end}
{phang2}{cmd:. net get xtpsvarcsd}{p_end}
{phang2}{cmd:. do xtpsvarcsd_example.do}{p_end}

{marker references}{...}
{title:References}

{phang}
Huang, X. 2008. Panel vector autoregression under cross-sectional dependence. {it:Econometrics Journal} 11(2): 219-243. {browse "https://doi.org/10.1111/j.1368-423X.2008.00240.x"}

{phang}
Pedroni, P. 2013. Structural panel VARs. {it:Econometrics} 1(2): 180-206. {browse "https://doi.org/10.3390/econometrics1020180"}

{phang}
Empting, L., S. {c O:}zt{c u:}rk, S. Maxand, and K. Wagner. 2026. Inference in panel SVARs with two-way dependence. arXiv:2610.11898. {browse "https://arxiv.org/abs/2610.11898"}

{phang}
Nazlioglu, S., and C. Karul. 2024. Testing for Granger causality in heterogeneous panels with cross-sectional dependence. {it:Empirical Economics} 67(4): 1541-1579. {browse "https://doi.org/10.1007/s00181-024-02589-w"}

{phang}
Rebucci, A. 2010. Estimating VARs with long stationary heterogeneous panels: A comparison of the fixed effect and the mean group estimators. {it:Economic Modelling} 27(5): 1183-1198. {browse "https://doi.org/10.1016/j.econmod.2010.03.001"}

{phang}
Gilhooly, R., M. Weale, and T. Wieladek. 2012. Estimation of short dynamic panels in the presence of cross-sectional dependence and dynamic heterogeneity. External MPC Unit Discussion Paper 38, Bank of England.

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

{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
Email: {browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{break}
GitHub: {browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
