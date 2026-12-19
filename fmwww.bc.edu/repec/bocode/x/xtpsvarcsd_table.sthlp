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
{vieweralsosee "xtpsvarcsd methods" "help xtpsvarcsd_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpsvarcsd_table##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_table##description"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_table##examples"}{...}
{viewerjumpto "References" "xtpsvarcsd_table##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_table##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_table##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:xtpsvarcsd table} {hline 2}}Tables after xtpsvarcsd, on screen, in LaTeX or in CSV{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {bf:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd table} [{cmd:irf}{c |}{cmd:coef}{c |}{cmd:fevd}] [{cmd:using} {it:filename}] [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt step:s(numlist)}}horizons to show{p_end}
{synopt:{opt sh:ocks(list)}}shocks, by name or number{p_end}
{synopt:{opt resp:onses(list)}}responses{p_end}
{synopt:{opt ti:tle(text)}}title of the file{p_end}
{synopt:{opt replace}}overwrite the file{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd table} shows the responses (default), the coefficients or the variance decomposition of the last estimation. With {cmd:using} it writes the same table to a file: LaTeX when the name ends in {cmd:.tex}, comma-separated values otherwise.

{pstd}
{cmd:coef} is available after {cmd:fmvar}, {cmd:pool}, {cmd:proxy} and {cmd:hbayes}; {cmd:fevd} after {cmd:svar} and {cmd:proxy}.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd fmvar y1 y2, method(aug)}{p_end}
{phang2}{cmd:. xtpsvarcsd table coef using coef.tex, replace title(Mean-group estimates)}{p_end}
{phang2}{cmd:. xtpsvarcsd table irf using irf.csv, replace steps(0 1 4 8)}{p_end}

{marker references}{...}
{title:References}

{phang}
Huang, X. 2008. Panel vector autoregression under cross-sectional dependence. {it:Econometrics Journal} 11(2): 219-243. {browse "https://doi.org/10.1111/j.1368-423X.2008.00240.x"}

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
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {bf:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
