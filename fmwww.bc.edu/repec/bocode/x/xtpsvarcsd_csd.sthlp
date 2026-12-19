{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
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
{viewerjumpto "Syntax" "xtpsvarcsd_csd##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_csd##description"}{...}
{viewerjumpto "Interpreting the output" "xtpsvarcsd_csd##interpretingtheoutput"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_csd##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_csd##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_csd##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_csd##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_csd##alsosee"}{...}
{title:Title}

{p2colset 5 26 28 2}{...}
{p2col:{bf:xtpsvarcsd csd} {hline 2}}Cross-sectional dependence in the variables and in the VAR residuals{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {bf:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd csd} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt l:ags(#)}}lags of the unit VARs; default {cmd:lags(1)}{p_end}
{synopt:{opt trend}}constant and trend in each unit VAR{p_end}
{synopt:{opt nocons:tant}}no deterministic terms{p_end}
{synopt:{opt kmax(#)}}largest number of factors considered; default {cmd:kmax(5)}{p_end}
{synopt:{opt nofac:tors}}do not print the factor criteria{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd csd} reports the Pesaran CD statistic for each variable and for the residuals of each equation of unit-by-unit VARs. It adds the bias-adjusted LM statistic of Pesaran, Ullah and Yamagata (2008) for the residuals, and the Bai-Ng criteria for the number of common factors.

{pstd}
This is the first step of the workflow. When independence is rejected, estimators that assume independent units give invalid standard errors.



{marker interpretingtheoutput}{...}
{title:Interpreting the output}


{phang}
{bf:CD, p-value} standard normal under independence. A small p-value is evidence of dependence.

{phang}
{bf:|corr|} the average absolute pairwise correlation. It measures the size of the dependence, which the CD statistic does not.

{phang}
{bf:LMadj} built from squared correlations. CD averages signed correlations and has no power when positive and negative ones cancel out, for example with factor loadings centred at zero. Rely on LMadj in that case. LMadj needs T larger than the number of regressors plus eight and a balanced panel.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd csd y1 y2}{p_end}
{phang2}{cmd:. xtpsvarcsd csd y1 y2, lags(2) trend}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd csd} stores the following in {cmd:r()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N_g)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(cd)}}statistics and p-values by variable{p_end}
{synopt:{cmd:r(ic)}}factor criteria by number of factors{p_end}
{synopt:{cmd:r(khat)}}number of factors chosen by each criterion{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Pesaran, M. H. 2021. General diagnostic tests for cross-sectional dependence in panels. {it:Empirical Economics} 60(1): 13-50. {browse "https://doi.org/10.1007/s00181-020-01875-7"}

{phang}
Pesaran, M. H., A. Ullah, and T. Yamagata. 2008. A bias-adjusted LM test of error cross-section independence. {it:Econometrics Journal} 11(1): 105-127. {browse "https://doi.org/10.1111/j.1368-423X.2007.00227.x"}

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
{psee}Before estimation: {bf:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
