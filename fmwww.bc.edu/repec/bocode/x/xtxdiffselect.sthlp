{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtxdiff" "help xtxdiff"}{...}
{vieweralsosee "xtxdiff methods" "help xtxdiff_methods"}{...}
{vieweralsosee "xdiffar" "help xdiffar"}{...}
{vieweralsosee "xtxdiffplot" "help xtxdiffplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] varsoc" "help varsoc"}{...}
{viewerjumpto "Syntax" "xtxdiffselect##syntax"}{...}
{viewerjumpto "Description" "xtxdiffselect##description"}{...}
{viewerjumpto "Options" "xtxdiffselect##options"}{...}
{viewerjumpto "Interpreting the output" "xtxdiffselect##output"}{...}
{viewerjumpto "Remarks" "xtxdiffselect##remarks"}{...}
{viewerjumpto "Stored results" "xtxdiffselect##results"}{...}
{viewerjumpto "Examples" "xtxdiffselect##examples"}{...}
{viewerjumpto "References" "xtxdiffselect##references"}{...}
{viewerjumpto "Author" "xtxdiffselect##author"}{...}
{viewerjumpto "Also see" "xtxdiffselect##alsosee"}{...}
{title:Title}

{phang}
{bf:xtxdiffselect} {hline 2} Lag-order selection for a dynamic panel AR(p) with fixed effects by
X-differencing (Han, Phillips & Sul 2017)

{pstd}{it:Pages:} {help xtxdiff} {c |} {help xtxdiff_methods:methods} {c |} {bf:xtxdiffselect}
{c |} {help xdiffar} {c |} {help xtxdiffplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtxdiffselect} {varname} {ifin} [{cmd:,} {it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt km:ax(#)}}largest order considered; default {cmd:kmax(4)}{p_end}
{synopt:{opt sel:ect(rule)}}rule whose choice is returned in {cmd:r(k)}: {cmd:gs} (default), {cmd:ic0},
{cmd:ic1}, {cmd:ic2} or {cmd:wp}{p_end}
{synopt:{opt sig:level(#)}}fixed significance level, in percent, for the general-to-specific rule; default is
the sample-size dependent level of eq. (6){p_end}
{synopt:{opt tdem:ean}}remove common time effects first{p_end}
{synopt:{opt est:imate}}fit the selected AR(k) with {helpb xtxdiff}; other options are passed to it{p_end}
{synopt:{opt gr:aph}}draw the criteria with {helpb xtxdiffplot}{p_end}
{synopt:{opt name(name)}}name of the graph{p_end}
{synopt:{opt exp:ort(file)}}export the graph (e.g. {cmd:export(sel.png)}){p_end}
{synoptline}
{p 4 6 2}
The data must be {cmd:xtset}. The AR(kmax) PFAE needs T >= kmax + 3; the 2010 working-paper criterion needs
T >= 2 kmax + 3 and is omitted otherwise.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtxdiffselect} fits the X-differenced panel AR(k) for k = 0, 1, ..., kmax and applies the lag-order rules
of Han, Phillips & Sul (2017). With sigma2_k the residual variance of the X-differenced regression of order k
(the sum of squared residuals over twice the number of stacked rows, since Var(e_t - e*_s) = 2 sigma{c 94}2) and
nT the number of (i, t) observations:

{p2colset 8 20 22 2}{...}
{p2col:{bf:IC0}}ln sigma2_k + k ln(nT)/nT, each k on its own rows. The panel BIC. It is {it:not} consistent
in panels: the drop in sigma2_k from adding a redundant lag is of order (nT){c 94}(-1/2), much larger than the
penalty ln(nT)/nT, so IC0 overfits with probability tending to 1/2 as n grows (HPS 2017, Theorem 1).{p_end}
{p2col:{bf:IC1}}ln sigma2_k + k ln(sqrt(nT))/sqrt(nT): the heavier penalty makes it consistent, but in small
samples it tends to underfit.{p_end}
{p2col:{bf:IC2}}the BIC computed for every k on the common rows of the AR(kmax) regression (truncated sample).
Consistent.{p_end}
{p2col:{bf:GS}}general-to-specific: starting from kmax, the order is the largest k whose last coefficient has a
robust t statistic |t_k| >= d, where d = invnormal(1 - a/2) and a = exp(ln(0.25) sqrt(nT)/10) shrinks with
the sample size (eqs. 5-6). Consistent.{p_end}
{p2col:{bf:WP}}the BIC of the 2010 working paper (eqs. 26-28): all orders on the pairs t >= 2kmax+2,
s <= t-2kmax-1, with penalty k ln(nT*)/nT*, nT* = n(T - 2kmax - 1).{p_end}
{p2colreset}{...}

{pstd}
Han, Phillips & Sul (2017) find that GS and IC2 select the true order most often in finite samples; GS is the
default.


{marker options}{...}
{title:Options}

{phang}
{opt kmax(#)} is the largest order searched. Choose it generously (the GS rule starts from it), within the
limit T >= kmax + 3.

{phang}
{opt select(rule)} names the rule whose order is stored in {cmd:r(k)} and used by {opt estimate}. All rules are
always displayed.

{phang}
{opt siglevel(#)} replaces the sample-size dependent level of the GS rule by a fixed level, e.g.
{cmd:siglevel(5)}. A fixed level is not consistent: it keeps a probability # / 100 of overfitting.

{phang}
{opt tdemean} subtracts the cross-section mean at each period, as in {helpb xtxdiff}.

{phang}
{opt estimate} runs {cmd:xtxdiff} {it:varname}{cmd:, lags(}{it:k}{cmd:)} with the selected order. Any option
not listed above, such as {cmd:plus} or {cmd:normal}, is passed to {cmd:xtxdiff}.

{phang}
{opt graph}, {opt name()} and {opt export()} draw the criteria (as {cmd:xtxdiffplot select}).


{marker output}{...}
{title:Interpreting the output}

{pstd}
Each row is an order k. Columns IC0 to WP 2010 give the criterion values: the smallest value in each column
(marked *) is that rule's choice. The column {it:GS: t_k} is the robust t statistic of the k-th lag in the
AR(k) fit, with its two-sided p-value; the * marks the largest k with |t_k| >= d. The note below the table
gives the GS level a and critical value d actually used.


{marker remarks}{...}
{title:Remarks}

{pstd}
The criteria assume that the true order is at most kmax and that the shocks are serially uncorrelated at the
true order. If the rules disagree, the larger order is the safer choice for estimation: an overfitted AR is
still consistent, an underfitted one is not. The selection is not affected by a unit root: the X-differenced
regression is uniformly valid over rho.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtxdiffselect} stores the following in {cmd:r()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:r(k)}}order chosen by the rule in {opt select()}{p_end}
{synopt:{cmd:r(k_gs)}}general-to-specific choice{p_end}
{synopt:{cmd:r(k_ic0)}, {cmd:r(k_ic1)}, {cmd:r(k_ic2)}}information-criterion choices{p_end}
{synopt:{cmd:r(k_wp)}}2010 working-paper choice (missing if not available){p_end}
{synopt:{cmd:r(kmax)}}largest order{p_end}
{synopt:{cmd:r(alpha)}}level of the GS rule{p_end}
{synopt:{cmd:r(d)}}critical value of the GS rule{p_end}
{synopt:{cmd:r(nT)}}number of (i, t) observations{p_end}
{synopt:{cmd:r(N_g)}}number of units{p_end}

{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:r(select)}}rule in {opt select()}{p_end}
{synopt:{cmd:r(depvar)}}variable{p_end}

{p2col 5 18 22 2: Matrices}{p_end}
{synopt:{cmd:r(table)}}rows k = 0..kmax; columns IC0, IC1, IC2, WP, t_k, p_k{p_end}

{pstd}
The table is also kept in the matrix {cmd:_xtxdsel} (and the GS critical value in {cmd:_xtxdseld}) for
{helpb xtxdiffplot}; with {opt estimate}, {cmd:e()} holds the {cmd:xtxdiff} results.


{marker examples}{...}
{title:Examples}

{pstd}Panel AR(2), n = 200, T = 8 (see {help xtxdiff##examples:xtxdiff} for the data){p_end}
{phang2}{cmd:. xtxdiffselect y, kmax(4)}{p_end}
{phang2}{cmd:. xtxdiffselect y, kmax(4) select(ic2) estimate}{p_end}
{phang2}{cmd:. xtxdiffselect y, kmax(3) siglevel(5) graph}{p_end}
{phang2}{cmd:. matrix list r(table)}{p_end}


{marker references}{...}
{title:References}

{phang}
Han, C., Phillips, P. C. B. and Sul, D. 2017. Lag length selection in panel autoregression.
{it:Econometric Reviews} 36: 225-240.
{browse "https://doi.org/10.1080/07474938.2015.1114313":doi:10.1080/07474938.2015.1114313}.{p_end}

{phang}
Han, C., Phillips, P. C. B. and Sul, D. 2014. X-differencing and dynamic panel model estimation.
{it:Econometric Theory} 30: 201-251.
{browse "https://doi.org/10.1017/S0266466613000170":doi:10.1017/S0266466613000170}.
(2010 working-paper version, Section 4.2, for the WP criterion.){p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtxdiff}, {help xtxdiff_methods:xtxdiff methods}, {helpb xdiffar}, {helpb xtxdiffplot}{p_end}
{psee}
{manhelp varsoc TS}{p_end}
