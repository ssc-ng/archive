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
{vieweralsosee "xtpsvarcsd plot" "help xtpsvarcsd_plot"}{...}
{vieweralsosee "xtpsvarcsd table" "help xtpsvarcsd_table"}{...}
{vieweralsosee "xtpsvarcsd methods" "help xtpsvarcsd_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpsvarcsd_tvp##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_tvp##description"}{...}
{viewerjumpto "Options" "xtpsvarcsd_tvp##options"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_tvp##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_tvp##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_tvp##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_tvp##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_tvp##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_tvp##alsosee"}{...}
{title:Title}

{p2colset 5 26 28 2}{...}
{p2col:{bf:xtpsvarcsd tvp} {hline 2}}Bayesian panel VAR with time-varying coefficients (Canova and Ciccarelli 2004){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {bf:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd tvp} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt m:ethod(gibbs|eb)}}full hierarchy or empirical Bayes; default {cmd:gibbs}{p_end}
{synopt:{opt l:ags(#)}}lags; default {cmd:lags(1)}{p_end}
{synopt:{opt nocons:tant}}no constant{p_end}
{synopt:{opt hyp:er(numlist)}}nine prior values; see Options{p_end}
{synopt:{opt opt:imize}}choose them by the predictive density ({cmd:method(eb)}){p_end}
{synopt:{opt maxit:er(#)}}iterations of the search; default 500{p_end}
{synopt:{opt arch(# #)}}volatility of the changes in the coefficients ({cmd:method(gibbs)}){p_end}
{synopt:{opt prior:mean(#)}}prior mean of the own first lag; default 1{p_end}
{synopt:{opt fore:cast(#)}, {opt hold:out(#)}}forecasts and hold-out evaluation{p_end}
{synopt:{opt st:ep(#)}, {opt shocku:nit(unit)}, {opt irfsav:ing(filename)}}responses{p_end}
{synopt:{opt dr:aws(#)}}draws after the burn-in{p_end}
{synopt:{opt bu:rn(#)}}discarded draws{p_end}
{synopt:{opt thin(#)}}keep one draw in {it:#}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt level(#)}}credible level; default {cmd:level(68)}{p_end}
{synopt:{opt nodots}}no progress line{p_end}
{synopt:{opt irf:table}, {opt notab:le}}output{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
Every equation contains the lags of all units. The coefficients of unit {it:i} at time {it:t} are the sum of a unit part, drawn from a distribution common to all units, and a part common to units that follows an autoregression over time. A Minnesota-type prior controls the size of both.

{pstd}
The main use is forecasting. The command reports the forecasts, the probability of an upturn or downturn after each step, and, with {cmd:holdout()}, the RMSE, MAD and Theil-U.



{marker options}{...}
{title:Options}


{phang}
{opt hyper()} in this order: tightness of the unit part, of the time-varying part and of the common mean; lag decay; tightness on the lags of other units; on the constant; autoregressive coefficient of the time-varying part; size of its changes relative to its prior variance; share of {cmd:priormean()} given to the unit part. Default {cmd:.2 .05 .2 1 .5 10 .95 .1 .9}.

{phang}
{opt method(eb)} treats the prior values as known and computes the posterior with one pass of a filter. With {cmd:optimize}, they are first chosen by a simplex search on the predictive density.

{phang}
{opt arch(a b)} the variance of the changes follows {it:a} times its last value plus {it:b} times the base variance. The default is {cmd:arch(0} {it:h8}{cmd:)}, a constant variance.



{marker remarks}{...}
{title:Remarks}


{pstd}
The unit part and the common part are separated by the prior only. Interpret their sum.

{pstd}
Use {cmd:priormean(1)} for series in levels and {cmd:priormean(0)} for growth rates.

{pstd}
The state of the filter has (N+1) G (N G p + 1) elements. Keep N G p below about 20.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd tvp y1 y2 if id<=4, priormean(0) holdout(8) seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot forecast}{p_end}
{phang2}{cmd:. xtpsvarcsd plot turning, step(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd tvp y1 y2 if id<=4, method(eb) optimize priormean(0) seed(1)}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd tvp} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(lpd)}}log predictive density ({cmd:method(eb)}){p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(theta)}}time-varying part of the own first lags{p_end}
{synopt:{cmd:e(b_average)}}coefficients of the average unit at the end of the sample{p_end}
{synopt:{cmd:e(b_units), e(sd_units)}}coefficients by unit{p_end}
{synopt:{cmd:e(Sigma_units), e(H)}}error covariance over units and over variables{p_end}
{synopt:{cmd:e(hyper)}}prior values used{p_end}
{synopt:{cmd:e(forecast), e(turning), e(accuracy)}}forecasts, turning points, RMSE, MAD, Theil-U{p_end}
{synopt:{cmd:e(irf)}}responses with the last coefficients{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Canova, F., and M. Ciccarelli. 2004. Forecasting and turning point predictions in a Bayesian panel VAR model. {it:Journal of Econometrics} 120(2): 327-359. {browse "https://doi.org/10.1016/S0304-4076(03)00216-1"}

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
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {bf:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
