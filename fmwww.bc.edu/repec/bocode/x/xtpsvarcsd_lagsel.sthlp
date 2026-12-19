{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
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
{viewerjumpto "Syntax" "xtpsvarcsd_lagsel##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_lagsel##description"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_lagsel##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_lagsel##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_lagsel##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_lagsel##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_lagsel##alsosee"}{...}
{title:Title}

{p2colset 5 29 31 2}{...}
{p2col:{bf:xtpsvarcsd lagsel} {hline 2}}Lag order of the unit-specific VARs{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {bf:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd lagsel} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt maxl:ag(#)}}largest lag; default {cmd:maxlag(4)}{p_end}
{synopt:{opt trend}}constant and trend{p_end}
{synopt:{opt nocons:tant}}no deterministic terms{p_end}
{synopt:{opt unit:s}}list the choice for each unit{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd lagsel} fits a VAR to each unit for 1 to {cmd:maxlag()} lags on a common sample. It counts how many units choose each lag according to the Akaike (AIC), Schwarz (BIC) and Hannan-Quinn (HQ) criteria and to general-to-specific likelihood-ratio tests at the 10% level (GTOS), the rule used by Pedroni (2013).



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd lagsel y1 y2, maxlag(6)}{p_end}
{phang2}{cmd:. xtpsvarcsd lagsel y1 y2, units}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd lagsel} stores the following in {cmd:r()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(aic), r(bic), r(hq), r(gtos)}}most frequent choice of each rule{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}choice of each unit{p_end}
{synopt:{cmd:r(counts)}}number of units by lag and rule{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Pedroni, P. 2013. Structural panel VARs. {it:Econometrics} 1(2): 180-206. {browse "https://doi.org/10.3390/econometrics1020180"}

{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
Email: {browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{break}
GitHub: {browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Overview: {help xtpsvarcsd}{p_end}
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {bf:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
