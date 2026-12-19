{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
{vieweralsosee "xtpsvarcsd lagsel" "help xtpsvarcsd_lagsel"}{...}
{vieweralsosee "xtpsvarcsd factors" "help xtpsvarcsd_factors"}{...}
{vieweralsosee "xtpsvarcsd pool" "help xtpsvarcsd_pool"}{...}
{vieweralsosee "xtpsvarcsd fmvar" "help xtpsvarcsd_fmvar"}{...}
{vieweralsosee "xtpsvarcsd svar" "help xtpsvarcsd_svar"}{...}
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
{viewerjumpto "Syntax" "xtpsvarcsd_proxy##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_proxy##description"}{...}
{viewerjumpto "Options" "xtpsvarcsd_proxy##options"}{...}
{viewerjumpto "Remarks" "xtpsvarcsd_proxy##remarks"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_proxy##examples"}{...}
{viewerjumpto "Stored results" "xtpsvarcsd_proxy##storedresults"}{...}
{viewerjumpto "References" "xtpsvarcsd_proxy##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_proxy##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_proxy##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:xtpsvarcsd proxy} {hline 2}}Mean-group (proxy) SVAR with panel block bootstrap (Empting et al. 2026){p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {bf:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {help xtpsvarcsd_plot:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd proxy} {varlist} {ifin}{cmd:,} {c -(}{opt prox:ies(varlist)} {c |} {opt chol:esky}{c )-} [{it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt prox:ies(varlist)}}external instruments for the shocks{p_end}
{synopt:{opt chol:esky}}recursive identification, no instruments{p_end}
{synopt:{opt shock:s(#)}}number of identified shocks; default: number of proxies{p_end}
{synopt:{opt rot:ation(nq|mr|jl|lt)}}how several proxies are rotated; default {cmd:nq}{p_end}
{synopt:{opt nopool}}identify each unit with its own moments{p_end}
{synopt:{opt l:ags(#)}}lags; default {cmd:lags(1)}{p_end}
{synopt:{opt trend}, {opt nocons:tant}}deterministic terms{p_end}
{synopt:{opt reps(#)}}bootstrap replications; default {cmd:reps(500)}; 0 for none{p_end}
{synopt:{opt tb:lock(#)}}length of the time blocks; 1 iid, 0 no resampling; default T/10{p_end}
{synopt:{opt ib:lock(#)}}length of the unit blocks; 1 iid, 0 no resampling; default N/10{p_end}
{synopt:{opt bias(none|kilian|full)}}bias correction of the VAR coefficients{p_end}
{synopt:{opt brep:s(#)}}replications of the bias step{p_end}
{synopt:{opt hall}}Hall instead of percentile intervals{p_end}
{synopt:{opt mle}}divide residual covariances by T, not by T minus the regressors{p_end}
{synopt:{opt st:ep(#)}}horizon; default {cmd:step(20)}{p_end}
{synopt:{opt lev:els}, {opt cum:ulate(varlist)}}accumulated responses{p_end}
{synopt:{opt l:evel(#)}, {opt seed(#)}}confidence level, seed{p_end}
{synopt:{opt shockn:ames(names)}}names of the shocks{p_end}
{synopt:{opt irf:table}, {opt notab:le}, {opt nodots}}output{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd proxy} estimates heterogeneous VARs unit by unit, identifies the shocks, and averages the responses over units (mean group). The errors may be dependent over units and over time. Inference uses a recursive-design bootstrap that resamples blocks of periods, blocks of units, or both.

{pstd}
With {cmd:proxies()}, the covariance between the baseline (Cholesky) shocks and the proxies is pooled over all units, and its singular value decomposition gives the rotation in closed form.



{marker options}{...}
{title:Options}


{phang}
{opt rotation()} matters only with two proxies or more. {cmd:nq}: the rotation closest to the proxies, the one proposed by the authors for pooling. {cmd:mr}: Mertens and Ravn, recursive in the impact of the first variables. {cmd:jl}: Jentsch and Lunsford, recursive in the proxies. {cmd:lt}: recursive in the baseline shocks.

{phang}
{opt tblock()}, {opt iblock()} resampling both dimensions is the scheme whose coverage the authors prove under two-way dependence. Resampling units only gives intervals that are much too narrow under common shocks.

{phang}
{opt bias(kilian)} first bootstrap loop estimates the bias; the correction is shrunk when it would make a stable VAR explosive.



{marker remarks}{...}
{title:Remarks}


{pstd}
The sign of an identified shock is such that it is positively correlated with its proxy. Responses are to one standard deviation.

{pstd}
A singular value close to zero means weak proxies.

{pstd}
Coefficients, impact matrices (Cholesky and proxy with {cmd:nq}, {cmd:mr}, {cmd:jl}, with the option {cmd:mle}) were checked against the R package {bf:pvars} and agree to six decimals.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd proxy y1 y2, proxies(z) reps(500) seed(1)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf, bands(mgse)}{p_end}
{phang2}{cmd:. xtpsvarcsd proxy y1 y2, cholesky tblock(6) iblock(3)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot fevd}{p_end}


{marker storedresults}{...}
{title:Stored results}


{pstd}{cmd:xtpsvarcsd proxy} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N_g), e(T)}}units, periods used{p_end}
{synopt:{cmd:e(reps), e(tblock), e(iblock)}}bootstrap settings{p_end}
{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b), e(V)}}mean-group VAR coefficients{p_end}
{synopt:{cmd:e(B), e(B_se)}}mean-group impact matrix{p_end}
{synopt:{cmd:e(irf)}}responses: estimate, bootstrap band, bootstrap se, MG normal band, MG quantile band{p_end}
{synopt:{cmd:e(irf_units), e(irf_boot)}}responses by unit and by replication{p_end}
{synopt:{cmd:e(fevd)}}variance decomposition (as many shocks as variables){p_end}
{synopt:{cmd:e(strength)}}singular values of the proxy covariance{p_end}
{synopt:{cmd:e(b_units), e(roots), e(cd)}}unit coefficients, roots, dependence tests{p_end}
{p2colreset}{...}

{marker references}{...}
{title:References}

{phang}
Empting, L., S. {c O:}zt{c u:}rk, S. Maxand, and K. Wagner. 2026. Inference in panel SVARs with two-way dependence. arXiv:2610.11898. {browse "https://arxiv.org/abs/2610.11898"}

{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
Email: {browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{break}
GitHub: {browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Overview: {help xtpsvarcsd}{p_end}
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {bf:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {help xtpsvarcsd_plot:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
