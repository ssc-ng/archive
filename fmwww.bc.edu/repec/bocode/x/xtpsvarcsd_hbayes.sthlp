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
{viewerjumpto "Syntax" "xtpsvarcsd_hbayes##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_hbayes##description"}{...}
{viewerjumpto "Options" "xtpsvarcsd_hbayes##options"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_hbayes##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_hbayes##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_hbayes##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_hbayes##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_hbayes##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_hbayes##alsosee"}{...}
{title:Title}

{p2colset 5 29 31 2}{...}
{p2col:{bf:xtpsvarcsd hbayes} {hline 2}}Bayesian hierarchical panel VAR with factors (Gilhooly, Weale and Wieladek 2012){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {bf:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd hbayes} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt l:ags(#)}}lags; default {cmd:lags(1)}{p_end}
{synopt:{opt fac:tors(numlist)}}factors per equation: one number, or one for each variable; default {cmd:factors(1)}{p_end}
{synopt:{opt trend}, {opt nocons:tant}}deterministic terms, removed unit by unit{p_end}
{synopt:{opt pool:ed}}impose the same coefficients in all units{p_end}
{synopt:{opt prior(s v)}}inverse-gamma prior of lambda; default {cmd:prior(0 -1)}{p_end}
{synopt:{opt id:ent(short|long|mixed)}}identification; default {cmd:short}{p_end}
{synopt:{opt st:ep(#)}}horizon; default {cmd:step(20)}{p_end}
{synopt:{opt lev:els}, {opt cum:ulate(varlist)}}accumulated responses{p_end}
{synopt:{opt hd:ecomp}}historical decomposition{p_end}
{synopt:{opt hdst:art(#)}}last period of the baseline of the decomposition{p_end}
{synopt:{opt hdsav:ing(filename)}}save the decomposition as a dataset{p_end}
{synopt:{opt dr:aws(#)}}draws after the burn-in{p_end}
{synopt:{opt bu:rn(#)}}discarded draws{p_end}
{synopt:{opt thin(#)}}keep one draw in {it:#}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt level(#)}}credible level; default {cmd:level(68)}{p_end}
{synopt:{opt nodots}}no progress line{p_end}
{synopt:{opt unit:s}, {opt irf:table}, {opt notab:le}}output{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
Each unit has its own coefficients, drawn from a common normal distribution: {it:b_c ~ N(bbar, lambda L_c)}. The data decide how much the units differ: lambda near zero is a pooled model, a large lambda is unit-by-unit estimation. Dependence over units enters through unobserved factors with unit-specific loadings. The posterior is simulated with a Gibbs sampler.

{pstd}
The estimator is meant for short panels, where common correlated effects estimators are badly biased. In the design of the paper (one variable, true coefficient .6, 20 units) the posterior mean is .56 at T = 10 and .58 at T = 20, as in the paper; at T = 5 it is .39 against the paper's .58. The command uses the exact conditional of the loadings, which includes Sigma_c, whereas equation (9) of the paper omits it. See xtpsvarcsd_montecarlo_results.txt.



{marker options}{...}
{title:Options}


{phang}
{opt factors()} a factor enters one equation only, so shocks common to all equations need one factor for each. {cmd:factors(0)} assumes independent units and accepts unbalanced panels.

{phang}
{opt ident(mixed)} for an even number of variables: the first half of the shocks is permanent and the second half transitory (scheme II of the paper).

{phang}
{opt hdecomp} splits each series into a baseline, the factors and the structural shocks. See {cmd:xtpsvarcsd plot hd}.



{marker remarks}{...}
{title:Remarks}


{pstd}
The defaults run 2,500 + 5,000 draws. For publication use more, as the authors do (10,000 with 5,000 discarded), and inspect {cmd:xtpsvarcsd plot chain}. A 10th autocorrelation near zero and a Geweke z below 2 in absolute value indicate convergence.

{pstd}
With {it:N} small the prior {cmd:prior(0 -1)} is weak; check the results with {cmd:prior(1 3)}.

{pstd}
The table shows the mean of the distribution of coefficients over units, not the estimates of one unit. Use {cmd:units} for these.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd hbayes y1 y2, seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd hbayes y1 y2, draws(10000) burn(5000) hdecomp seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot hd, unit(3)}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd hbayes} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N_g), e(T), e(k_factors), e(draws)}}units, periods, factors, draws kept{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b), e(V)}}posterior mean and covariance of the common coefficients{p_end}
{synopt:{cmd:e(lambda), e(chain)}}degree of heterogeneity: summary and draws{p_end}
{synopt:{cmd:e(irf)}}average response: median, band, mean, sd{p_end}
{synopt:{cmd:e(irf_units), e(b_units), e(sd_units), e(Sigma_units)}}results by unit{p_end}
{synopt:{cmd:e(factors), e(loadings), e(factoreq)}}factors, loadings, equation of each factor{p_end}
{synopt:{cmd:e(hd), e(hdshare)}}historical decomposition{p_end}
{synopt:{cmd:e(cd)}}dependence of the residuals without and with the factors{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Gilhooly, R., M. Weale, and T. Wieladek. 2012. Estimation of short dynamic panels in the presence of cross-sectional dependence and dynamic heterogeneity. External MPC Unit Discussion Paper 38, Bank of England.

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
{psee}Bayesian models: {bf:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
