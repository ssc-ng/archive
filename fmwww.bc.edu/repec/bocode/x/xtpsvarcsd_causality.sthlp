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
{viewerjumpto "Syntax" "xtpsvarcsd_causality##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_causality##description"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_causality##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_causality##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_causality##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_causality##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_causality##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_causality##alsosee"}{...}
{title:Title}

{p2colset 5 32 34 2}{...}
{p2col:{bf:xtpsvarcsd causality} {hline 2}}Panel Granger non-causality under cross-sectional dependence (Nazlioglu and Karul 2024){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {bf:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd causality} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt m:ethod(panic|panicca|none)}}how the common factors are removed; default {cmd:panic}{p_end}
{synopt:{opt l:ags(#)}}the same lag for all units; omitted: chosen unit by unit{p_end}
{synopt:{opt maxl:ag(#)}, {opt lagc:rit(name)}}lag search; defaults {cmd:4} and {cmd:bic}{p_end}
{synopt:{opt dmax(#)}}maximal order of integration; default {cmd:dmax(1)}{p_end}
{synopt:{opt dvar(varname)}}order of integration by unit{p_end}
{synopt:{opt fac:tors(#|crit)}, {opt kmax(#)}}number of factors for {cmd:panic}; defaults {cmd:ic2} and 5{p_end}
{synopt:{opt trend}}constant and trend{p_end}
{synopt:{opt mle}}covariance divided by T{p_end}
{synopt:{opt unit:s}}list the Wald tests by unit{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
For each ordered pair of variables the null hypothesis is that the first does not Granger-cause the second in any unit. The test has three steps:


{phang2}1. Remove the common factors from the levels with PANIC (principal components of the differences, then accumulation) or PANICCA (cross-section averages of the differences).{p_end}
{phang2}2. In each unit fit a VAR in levels with k+d lags and test the first k lags of the cause with a Wald statistic. The d extra lags make it chi-squared whatever the integration and cointegration properties.{p_end}
{phang2}3. Combine the p-values: {it:P} = -2 times the sum of their logs, and {it:Pm}, its standardised version.{p_end}


{marker remarks}{...}
{title:Remarks}


{pstd}
No unit-root or cointegration pretest is needed, but {cmd:dmax()} must be at least the highest order of integration.

{pstd}
Use {it:P} for a fixed number of units. {it:Pm} is for large N and is compared with the upper tail of the normal. At N of 10 its 5% test rejects slightly more often than {it:P}; in the tables of the paper it rejects less often, which corresponds to the two-sided 1.96 critical value.

{pstd}
In the Monte Carlo design of the paper (N = 10, T = 100, one or two factors) both methods keep their size, and PANICCA rejects a false null more often here: .22 against .15 for PANIC. The paper reports about .33 for PANIC. With the true factors removed PANIC reaches .36, so the loss comes from estimating the factors by principal components with only ten units. With few units, prefer {cmd:method(panicca)}; see xtpsvarcsd_montecarlo_results.txt ({cmd:net get xtpsvarcsd}).

{pstd}
{cmd:method(none)} assumes independent units. The command tests this on the differences and warns you.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd csd y1 y2}{p_end}
{phang2}{cmd:. xtpsvarcsd causality y1 y2}{p_end}
{phang2}{cmd:. xtpsvarcsd causality y1 y2 y3, method(panicca) units}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd causality} stores the following in {cmd:r()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N_g), r(T), r(k_factors)}}units, periods, factors removed{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(table)}}cause, effect, P, p, Pm, p, units, share of units rejecting at 5%{p_end}
{synopt:{cmd:r(units)}}lag, d, Wald statistic and p-value by unit{p_end}
{synopt:{cmd:r(cd)}}dependence tests on the differences{p_end}
{synopt:{cmd:r(ic), r(khat)}}factor criteria ({cmd:panic}){p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Nazlioglu, S., and C. Karul. 2024. Testing for Granger causality in heterogeneous panels with cross-sectional dependence. {it:Empirical Economics} 67(4): 1541-1579. {browse "https://doi.org/10.1007/s00181-024-02589-w"}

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
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {bf:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
