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
{vieweralsosee "xtpsvarcsd tvp" "help xtpsvarcsd_tvp"}{...}
{vieweralsosee "xtpsvarcsd plot" "help xtpsvarcsd_plot"}{...}
{vieweralsosee "xtpsvarcsd table" "help xtpsvarcsd_table"}{...}
{vieweralsosee "xtpsvarcsd methods" "help xtpsvarcsd_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpsvarcsd_index##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_index##description"}{...}
{viewerjumpto "Options" "xtpsvarcsd_index##options"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_index##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_index##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_index##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_index##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_index##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_index##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:xtpsvarcsd index} {hline 2}}Multi-country VAR in index form (Canova and Ciccarelli 2009){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {bf:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd index} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt comp:onents(list)}}any of {cmd:common unit variable}; default all{p_end}
{synopt:{opt gr:oups(varname)}}one common index for each group of units{p_end}
{synopt:{opt load:ing(own|all)}}series entering the indexes of an equation; see Options{p_end}
{synopt:{opt l:ags(#)}}lags; default {cmd:lags(1)}{p_end}
{synopt:{opt pred:etermined(varlist)}}variables common to all units, lagged once{p_end}
{synopt:{opt notvp}}constant index coefficients{p_end}
{synopt:{opt rho(#)}}autoregressive coefficient of theta; default {cmd:rho(1)}{p_end}
{synopt:{opt sigma2}}add the unit-specific coefficient component{p_end}
{synopt:{opt bprior(a b)}}gamma prior of the precision of the changes in theta; default {cmd:5 .5}, as in the paper. When theta moves little this prior dominates, overstates the time variation and can make the forecasts explode; {cmd:bprior(.01 .001)} is close to flat. Compare the two with the log marginal likelihood in the header{p_end}
{synopt:{opt sigprior(v s)}}prior of sigma2{p_end}
{synopt:{opt df(#)}}prior degrees of freedom of the error covariance; default NG+50{p_end}
{synopt:{opt fore:cast(#)}}forecast horizon{p_end}
{synopt:{opt hold:out(#)}}periods left out to judge the forecasts{p_end}
{synopt:{opt cond:ition(matname)}}future paths of some variables{p_end}
{synopt:{opt chib}}marginal likelihood by the method of Chib (1995){p_end}
{synopt:{opt irfd:ate(#)}}period whose coefficients start the responses; default the last{p_end}
{synopt:{opt shocku:nit(unit)}, {opt irfsav:ing(filename)}, {opt st:ep(#)}}responses{p_end}
{synopt:{opt nostand:ardize}}keep the original scale{p_end}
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
A VAR with lags of all units in all equations has too many coefficients. Here they are driven by a few factors, and the model becomes a regression on observable indexes, averages of lagged variables: one common to all units, one for each unit, one for each variable. The index coefficients {it:theta_t} may change over time.

{pstd}
Dependence over units arises from the lagged interdependencies and from an unrestricted error covariance.



{marker options}{...}
{title:Options}


{phang}
{opt loading(own)} the unit index of an equation sums the lags of its own unit, and its variable index the lags of its own variable in all units. {opt loading(all)}: every index enters every equation.

{phang}
{opt sigma2} allows for coefficient variation that the factors do not capture. The error variance then moves with the size of the regressors. A Metropolis step is used; its acceptance rate should be between 0.2 and 0.5.

{phang}
{opt condition()} a matrix with one row for each variable of each unit (unit by unit, in the order of {it:varlist}) and one column for each future period. Missing values are free. The other variables are forecast given the stated paths.



{marker remarks}{...}
{title:Remarks}


{pstd}
The common, unit and variable indexes overlap, so the levels of their coefficients are only weakly separated; their sum in an equation is better determined.

{pstd}
Compare specifications with the marginal likelihood: higher is better. The harmonic mean is unstable; prefer {cmd:chib}, available for the exact factor structure ({cmd:rho(1)} without {cmd:sigma2}).

{pstd}
With random-walk coefficients, some draws are explosive and forecast distributions have long tails at long horizons. Point forecasts are medians.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd index y1 y2 if id<=5, seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot theta}{p_end}
{phang2}{cmd:. xtpsvarcsd index y1 y2 if id<=5, holdout(8) seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot forecast}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd index} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(ml_hm), e(ml_chib)}}log marginal likelihoods{p_end}
{synopt:{cmd:e(ll_max), e(schwarz)}}largest log likelihood, Schwarz approximation{p_end}
{synopt:{cmd:e(accept)}}acceptance rate of the Metropolis step{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(theta)}}index, time, mean, sd, median, band{p_end}
{synopt:{cmd:e(hyper)}}variances of the changes by component, then sigma2{p_end}
{synopt:{cmd:e(Omega)}}error covariance{p_end}
{synopt:{cmd:e(irf)}}responses at {cmd:irfdate()}{p_end}
{synopt:{cmd:e(forecast), e(turning), e(accuracy)}}forecasts, turning points, RMSE, MAD, Theil-U{p_end}
{synopt:{cmd:e(chain), e(diag)}}log likelihood and variances by draw; diagnostics{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Canova, F., and M. Ciccarelli. 2009. Estimating multicountry VAR models. {it:International Economic Review} 50(3): 929-959. {browse "https://doi.org/10.1111/j.1468-2354.2009.00554.x"}

{phang}
Chib, S. 1995. Marginal likelihood from the Gibbs output. {it:Journal of the American Statistical Association} 90(432): 1313-1321. {browse "https://doi.org/10.1080/01621459.1995.10476635"}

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
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {bf:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
