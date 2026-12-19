{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
{vieweralsosee "xtpsvarcsd lagsel" "help xtpsvarcsd_lagsel"}{...}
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
{viewerjumpto "Syntax" "xtpsvarcsd_factors##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_factors##description"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_factors##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_factors##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_factors##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_factors##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_factors##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_factors##alsosee"}{...}
{title:Title}

{p2colset 5 30 32 2}{...}
{p2col:{bf:xtpsvarcsd factors} {hline 2}}Number of common factors in the panel VAR errors{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {bf:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd factors} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt l:ags(#)}}lags of the VAR; default {cmd:lags(1)}{p_end}
{synopt:{opt kmax(#)}}largest number of factors; default {cmd:kmax(5)}{p_end}
{synopt:{opt trend}}constant and trend{p_end}
{synopt:{opt nocons:tant}}no deterministic terms{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd factors} carries out the first two steps of Huang (2008). It estimates the VAR of each unit by least squares, stacks the residuals of all units and equations, and applies principal components. It prints the criteria PCp1-PCp3 and ICp1-ICp3 of Bai and Ng (2002), extended by Huang to vector processes, and the variance share of each component.



{marker remarks}{...}
{title:Remarks}


{pstd}
The cross-section dimension of the stacked residuals is the number of units times the number of variables. Huang (2008) advises the IC criteria. With few units, ICp3 and the PCp criteria tend to choose too many factors.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd factors y1 y2, kmax(8)}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd factors} stores the following in {cmd:r()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(ic)}}criteria by number of factors{p_end}
{synopt:{cmd:r(khat)}}number of factors chosen by each criterion{p_end}
{synopt:{cmd:r(evshare)}}variance share of the first components{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Huang, X. 2008. Panel vector autoregression under cross-sectional dependence. {it:Econometrics Journal} 11(2): 219-243. {browse "https://doi.org/10.1111/j.1368-423X.2008.00240.x"}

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
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {bf:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
