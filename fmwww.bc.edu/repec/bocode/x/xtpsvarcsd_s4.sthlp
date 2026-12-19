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
{vieweralsosee "xtpsvarcsd index" "help xtpsvarcsd_index"}{...}
{vieweralsosee "xtpsvarcsd tvp" "help xtpsvarcsd_tvp"}{...}
{vieweralsosee "xtpsvarcsd plot" "help xtpsvarcsd_plot"}{...}
{vieweralsosee "xtpsvarcsd table" "help xtpsvarcsd_table"}{...}
{vieweralsosee "xtpsvarcsd methods" "help xtpsvarcsd_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpsvarcsd_s4##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_s4##description"}{...}
{viewerjumpto "Options" "xtpsvarcsd_s4##options"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_s4##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_s4##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_s4##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_s4##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_s4##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_s4##alsosee"}{...}
{title:Title}

{p2colset 5 25 27 2}{...}
{p2col:{bf:xtpsvarcsd s4} {hline 2}}Stochastic search specification selection (Koop and Korobilis 2016){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {bf:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd s4} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt di(search|off|on)}}dynamic interdependencies; default {cmd:search}{p_end}
{synopt:{opt csh(search|off|on)}}cross-section homogeneity; default {cmd:search}{p_end}
{synopt:{opt si(search|off|on)}}static interdependencies; default {cmd:search}{p_end}
{synopt:{opt l:ags(#)}}lags; default {cmd:lags(1)}{p_end}
{synopt:{opt trend}, {opt nocons:tant}}deterministic terms{p_end}
{synopt:{opt pre:set(empirical|montecarlo)}}prior values of the paper; default {cmd:empirical}{p_end}
{synopt:{opt hyp:er(numlist)}}ten prior values: c_DI c_CSH c_SI theta_DI theta_CSH theta_SI phi kappa2 rho1 rho2; see Remarks{p_end}
{synopt:{opt samp:ler(exact|paper)}}see Remarks; default {cmd:exact}{p_end}
{synopt:{opt nostand:ardize}}do not rescale the data; by default each variable is divided by its standard deviation averaged over the units, one scale per variable, so that every restriction keeps its meaning{p_end}
{synopt:{opt st:ep(#)}}horizon; default {cmd:step(10)}{p_end}
{synopt:{opt shocku:nit(unit)}}trace the shocks of one unit only{p_end}
{synopt:{opt irfsav:ing(filename)}}save all responses as a dataset{p_end}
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
All units form one large VAR. Three kinds of restrictions are examined for each pair of units:


{phang2}{bf:DI}: lags of unit {it:j} do not enter the equations of unit {it:i}.{p_end}
{phang2}{bf:CSH}: the two units have the same coefficients on their own lags.{p_end}
{phang2}{bf:SI}: the errors of the two units are not linked contemporaneously.{p_end}

{pstd}
The sampler visits models with and without each restriction, and the estimates average over them (Bayesian model averaging). The output is the posterior probability that each restriction holds.



{marker options}{...}
{title:Options}


{phang}
{opt off}, {opt on} {cmd:off} never imposes the restriction; {cmd:on} always does. Compare the DIC of different choices: lower is better. For example {cmd:di(on) csh(on) si(off)} is a homogeneous panel VAR without spillovers.



{marker remarks}{...}
{title:Remarks}


{pstd}
{cmd:sampler(exact)} draws each indicator after integrating out the coefficients it governs. With the very small spike variances of the paper, the textbook scheme of {cmd:sampler(paper)} can stay for ever in its starting model. Both target the same posterior except for two approximations of the paper, described in {help xtpsvarcsd_methods:methods}; {cmd:paper} is provided for comparison.

{pstd}
{it:Prior scales.} In (A.3), (A.7) and (A.11) the precision of each slab, tau^-2, xi^-2 or kappa^-2, follows Gamma(1, theta). The command reads this as in Koop (2003): mean 1 and theta degrees of freedom, that is shape theta/2 and rate theta/2. The slab then has a variance near 1 on the scaled data and the spike a variance near c. With this reading the Monte Carlo design of section 4 gives the paper's probabilities for the dynamic and static restrictions; see xtpsvarcsd_montecarlo_results.txt ({cmd:net get xtpsvarcsd}).

{pstd}
{it:Homogeneity in short samples.} When two pairs of units are already tied, the third pair is tied through them, and the spike then gains the full Occam factor c^-(G^2 p)/2. In short samples the exact posterior therefore leans toward homogeneity more than the paper's Table: at T = 50 the probabilities of A11 = A22 and A11 = A33 are .65 to .93 here, depending on the replications, against .07 and .06 in the paper. They are about .4 at T = 100 and .01 at T = 200, while the true homogeneity A22 = A33 keeps a probability of 1. Read them together with {cmd:csh(on)} against {cmd:csh(off)} by DIC.

{pstd}
The model has (N G)^2 p slope coefficients and the number of responses grows in the same way. Use {cmd:shockunit()} or {cmd:irfsaving()} when the responses do not fit in {cmd:e()}.

{pstd}
Responses are orthogonalised in the order of the units, then of {it:varlist}.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd s4 y1 y2 if id<=5, seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot prob}{p_end}
{phang2}{cmd:. xtpsvarcsd s4 y1 y2 if id<=5, di(on) csh(off) seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd s4 y1 y2 if id<=5, shockunit(1) seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd s4} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(dic), e(pd)}}deviance information criterion, effective parameters{p_end}
{synopt:{cmd:e(maxroot)}}largest root at the posterior mean{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(p_di), e(p_csh), e(p_si)}}probabilities that the restrictions hold{p_end}
{synopt:{cmd:e(A), e(A_sd)}}coefficients on the lags, equations in rows{p_end}
{synopt:{cmd:e(Sigma)}}error covariance{p_end}
{synopt:{cmd:e(irf)}}responses: median, band, mean, sd{p_end}
{synopt:{cmd:e(chain), e(diag)}}deviance and number of restrictions by draw; diagnostics{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Koop, G. 2003. {it:Bayesian Econometrics}. Chichester: Wiley.

{phang}
Koop, G., and D. Korobilis. 2016. Model uncertainty in panel vector autoregressive models. {it:European Economic Review} 81: 115-131. {browse "https://doi.org/10.1016/j.euroecorev.2015.09.006"}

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
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {bf:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
