{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
{vieweralsosee "xtpsvarcsd lagsel" "help xtpsvarcsd_lagsel"}{...}
{vieweralsosee "xtpsvarcsd factors" "help xtpsvarcsd_factors"}{...}
{vieweralsosee "xtpsvarcsd pool" "help xtpsvarcsd_pool"}{...}
{vieweralsosee "xtpsvarcsd fmvar" "help xtpsvarcsd_fmvar"}{...}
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
{viewerjumpto "Syntax" "xtpsvarcsd_svar##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_svar##description"}{...}
{viewerjumpto "Options" "xtpsvarcsd_svar##options"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_svar##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_svar##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_svar##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_svar##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_svar##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_svar##alsosee"}{...}
{title:Title}

{p2colset 5 27 29 2}{...}
{p2col:{bf:xtpsvarcsd svar} {hline 2}}Structural panel VAR with common and idiosyncratic shocks (Pedroni 2013){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {bf:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd svar} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt id:ent(long|short)}}long-run (default) or short-run recursive restrictions{p_end}
{synopt:{opt l:ags(#)}}the same lag for all units; omitted: chosen unit by unit{p_end}
{synopt:{opt maxl:ag(#)}}largest lag of the search; default {cmd:maxlag(4)}{p_end}
{synopt:{opt lagc:rit(name)}}{cmd:gtos} (default), {cmd:aic}, {cmd:bic} or {cmd:hq}{p_end}
{synopt:{opt st:ep(#)}}horizon; default {cmd:step(20)}{p_end}
{synopt:{opt lev:els}}accumulate all responses (variables entered in differences){p_end}
{synopt:{opt cum:ulate(varlist)}}accumulate the responses of these variables{p_end}
{synopt:{opt q:uantiles(# #)}}quantiles over units; default {cmd:quantiles(25 75)}{p_end}
{synopt:{opt cov:ariates(varlist)}}unit characteristics used to explain the responses{p_end}
{synopt:{opt mint(#)}}smallest number of periods of a usable unit{p_end}
{synopt:{opt shockn:ames(names)}}names of the shocks{p_end}
{synopt:{opt irf:table}}print the responses{p_end}
{synopt:{opt notab:le}}no loading and variance tables{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
Each unit has its own structural VAR. Its composite shocks are split into a part common to all units and an idiosyncratic part: {it:eps_it = Lambda_i epsbar_t + epstilde_it}, with Lambda diagonal. The procedure is:


{phang2}1. Remove unit means and compute the averages over units at each date (time effects).{p_end}
{phang2}2. Fit a VAR to each unit and one to the averages, and identify both with the same restrictions.{p_end}
{phang2}3. The loading of unit {it:i} on shock {it:j} is the correlation between its composite shock and the common shock.{p_end}
{phang2}4. The responses to common shocks are the composite responses times the loading; those to idiosyncratic shocks, times the square root of one minus its square.{p_end}


{marker options}{...}
{title:Options}


{phang}
{opt ident(long)} A(1) is lower triangular: shock {it:j} has no long-run effect on the {it:levels} of the variables listed before {it:j}. Enter nonstationary variables in first differences and add {cmd:levels} or {cmd:cumulate()} to see level responses.

{phang}
{opt ident(short)} A(0) is lower triangular, in the order of {it:varlist}.

{phang}
{opt covariates()} regresses the unit responses and loadings on unit means of these variables, and predicts the response of a unit at the 25th and 75th percentile of each. See {cmd:xtpsvarcsd plot fitted}.



{marker remarks}{...}
{title:Remarks}


{pstd}
The panel may be unbalanced, with gaps. Bands are quantiles of the distribution of responses {it:over units}; they describe heterogeneity, not sampling error.

{pstd}
The shocks have unit variance. A response is to a shock of one standard deviation.



{marker examples}{...}
{title:Examples}


{pstd}Long-run restriction: demand shocks do not move output in the long run{p_end}
{phang2}{cmd:. xtpsvarcsd svar D.lgdp D.lcpi, ident(long) levels shocknames(supply demand)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf, component(all)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot lambda}{p_end}

{pstd}Explain the responses by trade openness{p_end}
{phang2}{cmd:. xtpsvarcsd svar D.lgdp D.lcpi, levels covariates(open)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot fitted, indexes(open)}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd svar} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N_g), e(T)}}units used, periods{p_end}
{synopt:{cmd:e(lags_common)}}lags of the VAR on the averages{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(irf)}}composite responses: median, quantiles, mean, se{p_end}
{synopt:{cmd:e(irf_common), e(irf_idio)}}responses to common and idiosyncratic shocks{p_end}
{synopt:{cmd:e(irf_bar)}}responses of the averages{p_end}
{synopt:{cmd:e(fevd)}}variance decomposition: total, common, idiosyncratic{p_end}
{synopt:{cmd:e(lambda), e(lambda_summary)}}loadings by unit and their distribution{p_end}
{synopt:{cmd:e(commonshocks)}}common shocks over time{p_end}
{synopt:{cmd:e(irf_units), e(irf_units_common), e(irf_units_idio)}}responses of each unit{p_end}
{synopt:{cmd:e(irf_fitted), e(at)}}fitted responses and the profiles used{p_end}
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
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {bf:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
