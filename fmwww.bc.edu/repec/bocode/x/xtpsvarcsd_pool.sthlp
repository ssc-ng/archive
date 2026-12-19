{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
{vieweralsosee "xtpsvarcsd lagsel" "help xtpsvarcsd_lagsel"}{...}
{vieweralsosee "xtpsvarcsd factors" "help xtpsvarcsd_factors"}{...}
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
{viewerjumpto "Syntax" "xtpsvarcsd_pool##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_pool##description"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_pool##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_pool##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_pool##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_pool##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_pool##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_pool##alsosee"}{...}
{title:Title}

{p2colset 5 27 29 2}{...}
{p2col:{bf:xtpsvarcsd pool} {hline 2}}Fixed effects, mean group and IV panel VAR (Rebucci 2010){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {bf:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd pool} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt l:ags(#)}}lags; default {cmd:lags(1)}{p_end}
{synopt:{opt est:imator(mg|fe|iv)}}estimates left in {cmd:e(b)}; default {cmd:mg}{p_end}
{synopt:{opt rob:ust}}standard errors of FE clustered by unit{p_end}
{synopt:{opt st:ep(#)}}response horizon; default {cmd:step(10)}{p_end}
{synopt:{opt lev:els}}accumulate all responses{p_end}
{synopt:{opt cum:ulate(varlist)}}accumulate the responses of these variables{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt irf:table}}print the mean-group responses{p_end}
{synopt:{opt notab:le}}no coefficient tables{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd pool} compares three estimators of a panel VAR with unit effects: pooled fixed effects (FE), the mean group of unit estimates (MG), and instrumental variables on first differences (IV, instruments: levels lagged twice). It adds three checks of slope homogeneity: a Swamy statistic, its standardised version, and a Hausman comparison of MG and FE.



{marker remarks}{...}
{title:Remarks}


{pstd}
{bf:All three estimators assume independent units.} The command tests the residuals and says so when independence is rejected. In that case use {helpb xtpsvarcsd_fmvar:fmvar}, {helpb xtpsvarcsd_hbayes:hbayes} or {helpb xtpsvarcsd_proxy:proxy}.

{pstd}
Pooling heterogeneous slopes biases FE and IV even when T is large; the bias grows with the dispersion of the slopes and with their correlation with the unit effects. MG is free of this bias but suffers from small-T bias and needs about 40 to 60 periods (Rebucci 2010).

{pstd}
Reading the results: if FE and MG agree, keep FE, which is more precise. If they differ and T is at least 40 to 60, keep MG. If they differ and T is short, use the Bayesian estimator {helpb xtpsvarcsd_hbayes:hbayes}.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd csd y1 y2}{p_end}
{phang2}{cmd:. xtpsvarcsd pool y1 y2, lags(2)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot coef}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd pool} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(swamy), e(swamy_df)}}homogeneity statistic and degrees of freedom{p_end}
{synopt:{cmd:e(delta)}}standardised dispersion{p_end}
{synopt:{cmd:e(hausman), e(hausman_df), e(hausman_p)}}MG against FE{p_end}
{synopt:{cmd:e(rootfe), e(rootmg)}}largest roots{p_end}
{synopt:{cmd:e(N_g), e(T), e(N)}}units, average periods, observations{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b), e(V)}}estimates chosen by {cmd:estimator()}{p_end}
{synopt:{cmd:e(b_fe), e(b_mg), e(b_iv)}}coefficients of each estimator{p_end}
{synopt:{cmd:e(V_fe), e(V_mg), e(V_iv)}}covariances{p_end}
{synopt:{cmd:e(b_units), e(roots)}}unit estimates and roots{p_end}
{synopt:{cmd:e(irf)}}responses (last column: FE){p_end}
{synopt:{cmd:e(cd)}}dependence tests on the residuals{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Rebucci, A. 2010. Estimating VARs with long stationary heterogeneous panels: A comparison of the fixed effect and the mean group estimators. {it:Economic Modelling} 27(5): 1183-1198. {browse "https://doi.org/10.1016/j.econmod.2010.03.001"}

{phang}
Pesaran, M. H. 2021. General diagnostic tests for cross-sectional dependence in panels. {it:Empirical Economics} 60(1): 13-50. {browse "https://doi.org/10.1007/s00181-020-01875-7"}

{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
Email: {browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{break}
GitHub: {browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Overview: {help xtpsvarcsd}{p_end}
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {bf:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
