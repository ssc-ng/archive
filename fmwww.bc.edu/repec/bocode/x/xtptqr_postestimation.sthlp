{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptqr (overview)" "help xtptqr"}{...}
{vieweralsosee "xtptqr methods" "help xtptqr_methods"}{...}
{vieweralsosee "xtptqrtest (kink and threshold tests)" "help xtptqrtest"}{...}
{vieweralsosee "xtptqrhp (latent groups)" "help xtptqrhp"}{...}
{vieweralsosee "xtptqr postestimation" "help xtptqr_postestimation"}{...}
{vieweralsosee "xtptqrplot (graphs)" "help xtptqrplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] test" "help test"}{...}
{vieweralsosee "[R] lincom" "help lincom"}{...}
{vieweralsosee "[R] nlcom" "help nlcom"}{...}
{viewerjumpto "Postestimation commands" "xtptqr_postestimation##commands"}{...}
{viewerjumpto "estat" "xtptqr_postestimation##estat"}{...}
{viewerjumpto "predict" "xtptqr_postestimation##predict"}{...}
{viewerjumpto "Coefficient names" "xtptqr_postestimation##names"}{...}
{viewerjumpto "Examples" "xtptqr_postestimation##examples"}{...}
{viewerjumpto "Stored results" "xtptqr_postestimation##results"}{...}
{viewerjumpto "Author" "xtptqr_postestimation##author"}{...}
{viewerjumpto "Also see" "xtptqr_postestimation##alsosee"}{...}
{title:Title}

{p2colset 5 30 32 2}{...}
{p2col:{bf:xtptqr postestimation} {hline 2}}Postestimation tools for xtptqr{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptqr:overview} {c |} {help xtptqr_methods:methods} {c |} {help xtptqrtest:tests} {c |}
{help xtptqrhp:latent groups} {c |} {bf:postestimation} {c |} {help xtptqrplot:graphs}
{p_end}


{marker commands}{...}
{title:Postestimation commands}

{pstd}
The following commands are available after {helpb xtptqr}:

{synoptset 22}{...}
{p2coldent:Command}Description{p_end}
{synoptline}
{synopt:{helpb xtptqr_postestimation##estat:estat ic}}SIC of every number of kinks, per quantile{p_end}
{synopt:{helpb xtptqr_postestimation##estat:estat kinks}}kink locations with their intervals across quantiles{p_end}
{synopt:{helpb xtptqr_postestimation##estat:estat slopes}}slope of the conditional quantile in each regime{p_end}
{synopt:{helpb estat summarize:estat summarize}}summary statistics of the estimation sample{p_end}
{synopt:{helpb xtptqr_postestimation##predict:predict}}fitted quantiles, index, residuals, regimes, slopes, unit effects{p_end}
{synopt:{helpb xtptqrtest}}kink test, threshold tests and common-kink test, reusing the model{p_end}
{synopt:{helpb xtptqrplot}}graphs of the fit, kinks, slopes, coefficients, SIC, profile, restarts, bootstrap, residuals{p_end}
{synopt:{helpb test}}Wald tests of linear hypotheses{p_end}
{synopt:{helpb lincom}}linear combinations of coefficients{p_end}
{synopt:{helpb nlcom}}nonlinear combinations of coefficients{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
{cmd:test}, {cmd:lincom} and {cmd:nlcom} use {cmd:e(V)}: the sandwich of the estimator
chosen in {cmd:vce()}, or the bootstrap variance. Each quantile is estimated (and
bootstrapped) on its own, so {cmd:e(V)} is block diagonal across quantiles: use
{cmd:test} and {cmd:lincom} within one equation, and {helpb xtptqrtest:xtptqrtest common}
to compare kinks across quantiles. Tests that involve kink locations rely on the normal
approximation of the kinks, which is valid when the slope changes are not small
(Zhong, Wan and Zhang 2022, Theorem 2); the intervals of {cmd:ci(srs)} or {cmd:ci(boot)}
are more reliable for the kinks themselves.


{marker estat}{...}
{title:estat}

{p 8 15 2}
{cmd:estat ic}

{p 8 15 2}
{cmd:estat kinks} [{cmd:,} {opt l:evel(#)}]

{p 8 15 2}
{cmd:estat slopes} [{cmd:,} {opt l:evel(#)}]

{p 8 15 2}
{cmd:estat summarize}

{pstd}
{cmd:estat ic} lists, for each quantile, the scaled loss S_n(k)/n, the criterion
SIC(k) = ln(S_n(k)/n) + (2 + p + 2k) ln(n) C_n/(2n) (Zhong, Wan and Zhang 2022, eq. 9)
and whether the fit with k kinks converged, for k = 0, ..., {cmd:kmax()}. The selected k
is marked. When {cmd:kinks(#)} fixed the number, the table is informative only.

{pstd}
{cmd:estat kinks} lists every kink location with its standard error and the interval of
{cmd:ci()}: Wald, smoothed rank-score inversion or percentile bootstrap. {opt level()}
changes the Wald intervals; the other intervals keep the level used at estimation.

{pstd}
{cmd:estat slopes} lists the slope of the conditional quantile with respect to x in each
regime, beta_0 + beta_1 + ... + beta_k for the regime t_k <= x < t_k+1, with its
delta-method standard error and interval. A regime with a slope near zero is a flat
section of the quantile function.


{marker predict}{...}
{title:predict}

{p 8 16 2}
{cmd:predict} {dtype} {newvar} {ifin} [{cmd:,} {it:statistic}
{opt q:uantile(#)} {opt eq:uation(name)}]

{synoptset 16 tabbed}{...}
{synopthdr:statistic}
{synoptline}
{synopt:{opt xb}}fitted conditional quantile, unit effect included; the default{p_end}
{synopt:{opt ind:ex}}the kink index beta_0 x + sum_k beta_k (x - t_k)+ + z'gamma (+ constant), without the unit effect{p_end}
{synopt:{opt r:esiduals}}y minus the fitted quantile{p_end}
{synopt:{opt reg:ime}}regime of x: 1 below t_1, 2 between t_1 and t_2, ...{p_end}
{synopt:{opt sl:ope}}slope dQ_tau(y | x)/dx at each observation{p_end}
{synopt:{opt u}}estimated unit effect{p_end}
{synoptline}

{phang}
{opt quantile(#)} or {opt equation(name)} picks the quantile. The default is the first
quantile in {cmd:e(quantiles)}. Equation names are listed in {cmd:e(eqnames)}
({cmd:q25}, {cmd:q50}, ...).

{pstd}
The unit effect depends on {cmd:fe()}:

{p2colset 9 26 28 2}{...}
{p2col:{cmd:none}}zero{p_end}
{p2col:{cmd:canay}}the first-step effect of Canay (2011), {cmd:e(ahat)}; it enters
{opt xb} and {opt residuals}{p_end}
{p2col:{cmd:canaymod}}the first-step effect times its estimated coefficient, already part
of the index; {opt u} returns zero{p_end}
{p2col:{cmd:cre}}the unit means of the regressors times their coefficients, part of the
index; {opt u} returns zero{p_end}
{p2col:{cmd:dummies}}the tau-quantile, within the unit, of y minus the index, which is the
coefficient of the unit dummy in the quantile regression (Koenker 2004){p_end}
{p2colreset}{...}

{pstd}
Out of sample, {opt xb} and {opt residuals} need the unit effect: with {cmd:canay} and
{cmd:dummies} it is available only for the units of the estimation sample. With
{cmd:cre} the means are those of the estimation sample.


{marker names}{...}
{title:Coefficient names}

{pstd}
In {cmd:e(b)} each quantile is an equation ({cmd:q25}, {cmd:q50}, ...). Within an
equation:

{p2colset 9 26 28 2}{...}
{p2col:{it:x}}beta_0, the slope below the first kink{p_end}
{p2col:{cmd:dslope}{it:k}}beta_k, the change in slope at the k-th kink{p_end}
{p2col:{cmd:kink}{it:k}}t_k, the k-th kink location{p_end}
{p2col:{it:indepvars}}gamma, the covariate effects{p_end}
{p2col:{cmd:m_}{it:var}}with {cmd:fe(cre)}: coefficient of the unit mean of {it:var}{p_end}
{p2col:{cmd:ahat}}with {cmd:fe(canaymod)}: coefficient of the first-step effect{p_end}
{p2col:{cmd:_cons}}intercept (absent with {cmd:fe(dummies)}){p_end}
{p2colreset}{...}

{pstd}
For example, the slope above the second kink at the median is
{cmd:lincom _b[q50:x] + _b[q50:dslope1] + _b[q50:dslope2]}, and the hypothesis that the
second kink adds no change in slope is {cmd:test _b[q50:dslope2] = 0}. Equation names
are {cmd:q} followed by 100 tau, with {cmd:_} for a decimal point ({cmd:q25}, {cmd:q50},
{cmd:q12_5}).


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xtptqr y z, threshold(x) quantiles(.25 .5 .75) fe(canay) seed(1)}{p_end}
{phang2}{cmd:. estat ic}{p_end}
{phang2}{cmd:. estat kinks}{p_end}
{phang2}{cmd:. estat slopes, level(90)}{p_end}
{phang2}{cmd:. predict qhat50, xb quantile(.5)}{p_end}
{phang2}{cmd:. predict e50, residuals quantile(.5)}{p_end}
{phang2}{cmd:. predict reg50, regime quantile(.5)}{p_end}
{phang2}{cmd:. predict s50, slope quantile(.5)}{p_end}
{phang2}{cmd:. predict u50, u quantile(.5)}{p_end}
{phang2}{cmd:. summarize e50}{p_end}
{phang2}{cmd:. count if e50 < 0}{p_end}
{phang2}{cmd:. lincom _b[q50:x] + _b[q50:dslope1]}{p_end}
{phang2}{cmd:. nlcom (_b[q50:kink2] - _b[q50:kink1])}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:estat ic} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(ic_}{it:eq}{cmd:)}}k, S_n(k)/n, SIC(k), converged, for each quantile{p_end}
{synopt:{cmd:r(stats)}}copy of {cmd:e(stats)}{p_end}

{pstd}
{cmd:estat kinks} stores {cmd:r(kinks)}: tau, k, kink, se, lower, upper.

{pstd}
{cmd:estat slopes} stores {cmd:r(slopes)}: tau, regime, slope, se, lower, upper.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}
xtptqr pages: {help xtptqr:overview}, {help xtptqr_methods:methods (equations, step map, validation)},
{help xtptqrtest:xtptqrtest (kink and threshold tests)}, {help xtptqrhp:xtptqrhp (latent groups)},
{help xtptqr_postestimation:postestimation (estat, predict)}, {help xtptqrplot:xtptqrplot (graphs)}
{p_end}
{psee}
Related: {help test}, {help lincom}, {help nlcom}, {help qreg postestimation}
{p_end}
