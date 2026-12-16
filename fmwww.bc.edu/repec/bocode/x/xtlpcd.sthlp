{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier" "help lpfrontier"}{...}
{vieweralsosee "lpfrontier methods" "help lpfrontier_methods"}{...}
{vieweralsosee "lpavg" "help lpavg"}{...}
{vieweralsosee "lpdr" "help lpdr"}{...}
{vieweralsosee "lpgmm" "help lpgmm"}{...}
{vieweralsosee "xtmrlp" "help xtmrlp"}{...}
{vieweralsosee "lpfrontierplot" "help lpfrontierplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{viewerjumpto "Syntax" "xtlpcd##syntax"}{...}
{viewerjumpto "Description" "xtlpcd##description"}{...}
{viewerjumpto "Options" "xtlpcd##options"}{...}
{viewerjumpto "Interpreting the output" "xtlpcd##output"}{...}
{viewerjumpto "Remarks" "xtlpcd##remarks"}{...}
{viewerjumpto "Stored results" "xtlpcd##results"}{...}
{viewerjumpto "Examples" "xtlpcd##examples"}{...}
{viewerjumpto "References" "xtlpcd##references"}{...}
{viewerjumpto "Also see" "xtlpcd##alsosee"}{...}
{title:Title}

{phang}
{bf:xtlpcd} {hline 2} Panel local projections in cumulative differences (CMOLS) and comparators

{pstd}{it:Pages:} {help lpfrontier:overview} {c |} {help lpfrontier_methods:methods} {c |} {help lpavg} {c |} {help lpdr}
{c |} {help lpgmm} {c |} {bf:xtlpcd} {c |} {help xtmrlp} {c |} {help lpfrontierplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtlpcd} {it:depvar} {it:shockvar} [{it:controls}] {ifin} [{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt h:orizon(#)}}maximum horizon; default {cmd:10}{p_end}
{synopt:{opt est:imators(list)}}one or more of {cmd:cmols cmre1 cmfe1 cmre cmfe re fe spj}, or {cmd:all}; default {cmd:cmols}{p_end}
{synopt:{opt yl:ags(#)}}lags of the outcome added as controls; default {cmd:0}{p_end}
{synopt:{opt sl:ags(#)}}lags of the shock added as controls; default {cmd:0}{p_end}
{syntab:Standard errors}
{synopt:{opt vce(cluster|robust|dk)}}clustered by panel (default), heteroskedasticity-robust (HC1) or Driscoll-Kraay{p_end}
{synopt:{opt dk:lag(#)}}Driscoll-Kraay lag; default floor(4(T/100)^(2/9)){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{syntab:Graph}
{synopt:{opt gr:aph}}draw the response of the first estimator and the comparison (calls {helpb lpfrontierplot}){p_end}
{synopt:{opt name(string)}, {opt ti:tle(string)}}graph name and title{p_end}
{synoptline}
{pstd}
The data must be {helpb xtset}. {it:controls} may contain factor variables and time-series operators.


{marker description}{...}
{title:Description}

{pstd}
Fixed-effects panel local projections of a persistent outcome suffer a Nickell-type bias that grows
with the horizon (Mei, Sheng & Shi 2026). Ugarte-Ruiz (2026) shows that projecting the cumulative
difference y(i,t+h) - y(i,t-1) on the shock s(it) and its first lag s(i,t-1) by pooled OLS (CMOLS,
eq. 20) removes the unit effect without within-demeaning, and is unbiased when the unit effect is
correlated with the shock. {cmd:xtlpcd} estimates CMOLS and the seven comparators of the paper's
simulations:

{p2colset 9 18 20 2}{...}
{p2col:{cmd:cmols}}pooled OLS of y(t+h)-y(t-1) on s(t), s(t-1), with a constant (eq. 20){p_end}
{p2col:{cmd:cmre1}}the same specification by random effects{p_end}
{p2col:{cmd:cmfe1}}the same specification by fixed effects (within){p_end}
{p2col:{cmd:cmre}, {cmd:cmfe}}cumulative difference on s(t) only, RE and FE (eq. 25){p_end}
{p2col:{cmd:re}, {cmd:fe}}y(t+h) in levels on s(t), RE and FE (eq. 24){p_end}
{p2col:{cmd:spj}}split-panel jackknife FE of Mei, Sheng & Shi (2026){p_end}
{p2colreset}{...}


{marker options}{...}
{title:Options}

{phang}
{opt ylags(#)} adds lags of the outcome: in first differences (L(1/k).D.y) for the cumulative
estimators and in levels for {cmd:re}, {cmd:fe} and {cmd:spj}, as in sec. 4.2 of the paper.
{opt slags(#)} adds lags of the shock in levels; for {cmd:cmols}, {cmd:cmre1} and {cmd:cmfe1} they
come on top of the s(t-1) already in eq. (20).

{phang}
{opt vce(dk)} uses the Driscoll-Kraay estimator with Bartlett weights and the small-sample factor
of {cmd:xtscc}; for {cmd:fe}, {cmd:cmfe} and {cmd:cmfe1} it is applied to the within-transformed
data, as {cmd:xtscc, fe} does.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The main table reports the first estimator listed: horizon, response, standard error, z, p, stars,
interval and the number of observations used at that horizon (which falls by N per horizon). With
several estimators a comparison table follows, five estimators per block, with standard errors in
parentheses. The response at horizon h is the effect of a unit shock at t on the level of y at t+h.


{marker remarks}{...}
{title:Remarks}

{pstd}
In the package's replication of the paper's Tables 1 and 9 (N=100, T=50, 100 replications), CMOLS
has an average bias below 1% of beta and coverage of .92{c -}.94 both when only the shock is
persistent and when both are, while FE, RE and the cumulative estimators without s(t-1) are badly
biased at long horizons. CMRE1 is close to CMOLS. SPJ removes most of the FE bias when only the
shock is persistent, but not when the outcome is also persistent. Use CMOLS as the default and the
comparators as diagnostics.

{pstd}
Every estimator matches an independent implementation to eight decimals: {cmd:cmols} =
{helpb regress} and {cmd:locproj}, {cmd:cmfe1}/{cmd:fe} = {helpb xtreg}{cmd:, fe} and {helpb areg},
{cmd:cmre1}/{cmd:re} = {helpb xtreg}{cmd:, re}, the Driscoll-Kraay errors = {cmd:xtscc}, and
{cmd:spj} = the authors' {cmd:xtlp}.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtlpcd} stores the following in {cmd:e()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}observations in the sample{p_end}
{synopt:{cmd:e(N_min)}, {cmd:e(N_max)}}fewest and most observations over horizons{p_end}
{synopt:{cmd:e(H)}, {cmd:e(ylags)}, {cmd:e(slags)}, {cmd:e(level)}}settings{p_end}
{synopt:{cmd:e(dklag)}}Driscoll-Kraay lag, with {cmd:vce(dk)}{p_end}
{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtlpcd}{p_end}
{synopt:{cmd:e(estimators)}, {cmd:e(estimator)}}all estimators, the first one{p_end}
{synopt:{cmd:e(response)}, {cmd:e(impulse)}, {cmd:e(controls)}}variables{p_end}
{synopt:{cmd:e(vce)}, {cmd:e(ivar)}, {cmd:e(tvar)}}variance type, panel and time variables{p_end}
{p2col 5 18 22 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}responses of the first estimator by horizon{p_end}
{synopt:{cmd:e(irf)}}(H+1) x 7: h, b, se, lo, hi, N, panels{p_end}
{synopt:{cmd:e(compare)}}(H+1) x (1+3E): h, then b, se, N of each estimator{p_end}
{p2col 5 18 22 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. webuse grunfeld, clear}{p_end}
{phang2}{cmd:. xtlpcd invest mvalue, horizon(6)}{p_end}
{phang2}{cmd:. xtlpcd invest mvalue, horizon(6) estimators(all) vce(dk)}{p_end}
{phang2}{cmd:. lpfrontierplot all}{p_end}
{phang2}{cmd:. xtlpcd invest mvalue kstock, horizon(6) estimators(cmols fe spj) ylags(1) slags(1)}{p_end}


{marker references}{...}
{title:References}

{phang}
Ugarte-Ruiz, A. 2026. Panel local projections without fixed-effects: A cumulative-difference OLS
estimator. BBVA Research Working Paper 26/09.

{phang}
Mei, Z., L. Sheng, and Z. Shi. 2026. Nickell bias in panel local projection: Financial crises are
worse than you think. arXiv:2302.13455. {browse "https://doi.org/10.48550/arXiv.2302.13455"}.

{phang}
Driscoll, J. C., and A. C. Kraay. 1998. Consistent covariance matrix estimation with spatially
dependent panel data. {it:Review of Economics and Statistics} 80: 549{c -}560.
{browse "https://doi.org/10.1162/003465398557825"}.


{title:Author}

{pstd}
Dr Merwan Roudane, merwanroudane920@gmail.com, {browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier:lpfrontier}, {help lpfrontier_methods:lpfrontier methods}, {helpb lpavg}, {helpb lpdr},
{helpb lpgmm}, {helpb xtmrlp}, {helpb lpfrontierplot}{p_end}
{psee}
{manhelp xtreg XT}{p_end}
