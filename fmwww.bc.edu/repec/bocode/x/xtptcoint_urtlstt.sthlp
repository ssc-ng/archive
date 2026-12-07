{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(uo|eo)" "help xtptcoint_urt"}{...}
{vieweralsosee "xtptcoint urt, method(bc)" "help xtptcoint_urtbc"}{...}
{vieweralsosee "xtptcoint urt, method(ncips)" "help xtptcoint_urtnc"}{...}
{vieweralsosee "xtptcoint urt, method(ffips)" "help xtptcoint_urtff"}{...}
{vieweralsosee "xtptcoint urt, method(plstar)" "help xtptcoint_urtps"}{...}
{vieweralsosee "xtptcoint urt, method(rtar)" "help xtptcoint_urtsh"}{...}
{vieweralsosee "xtptcoint urt, method(nliv)" "help xtptcoint_urtch"}{...}
{vieweralsosee "xtptcoint test" "help xtptcoint_test"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{viewerjumpto "Syntax" "xtptcoint_urtlstt##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urtlstt##description"}{...}
{viewerjumpto "Options" "xtptcoint_urtlstt##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urtlstt##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urtlstt##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_urtlstt##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_urtlstt##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urtlstt##results"}{...}
{viewerjumpto "References" "xtptcoint_urtlstt##references"}{...}
{viewerjumpto "Author" "xtptcoint_urtlstt##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urtlstt##alsosee"}{...}
{title:Title}

{p2colset 5 40 42 2}{...}
{p2col:{bf:xtptcoint urt, method(lstt|lsttestar)} {hline 2}}Panel unit-root tests against
stationarity around logistic smooth transition trends (Omay, Hasanov and Shin 2018; Omay and
Ucar 2023){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {bf:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(lstt)} [{it:options}]

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(lsttestar)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt mod:el(A|B|C)}}deterministic trend of step 1; default {cmd:C}{p_end}
{synopt:{opt nls(full|grid)}}NLS of step 1: grid search then Nelder-Mead ({cmd:full}, default)
or grid search only{p_end}
{synopt:{opt l:ags(#)}}fixed lag order p for all units{p_end}
{synopt:{opt maxl:ags(#)}}largest p for the information criterion; default
floor(4(T/100){c 94}0.25){p_end}
{synopt:{opt ic(sic|aic)}}information criterion for p{sub:i}; default {cmd:sic}{p_end}

{syntab:Inference}
{synopt:{opt r:eps(#)}}sieve-bootstrap replications; default 499{p_end}
{synopt:{opt noboot:strap}}no bootstrap{p_end}
{synopt:{opt cvr:eps(#)}}simulations of the null distribution without cross-section
dependence at the sample's N and T; default 499{p_end}
{synopt:{opt nosim}}no simulation{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt l:evel(#)}}significance level (percent) for the written conclusion; default 5{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of individual results{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types: {cmd:trends}, {cmd:transition},
{cmd:units}, {cmd:params}, {cmd:dist}, {cmd:detrended}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}
The panel must be {helpb xtset}, balanced and free of gaps, with T {c 62}= 20.
{cmd:method(ohs)} is a synonym of {cmd:method(lstt)}; {cmd:method(ou2023)} is a synonym of
{cmd:method(lsttestar)}.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
Both tests ask whether the series of a panel have a unit root or are stationary around a
deterministic trend that shifts smoothly, at a date and a speed specific to each unit. They
extend the univariate approach of Leybourne, Newbold and Vougas (1998) to heterogeneous panels.

{pstd}
{bf:Step 1} (OHS eqs. 3-5; OU eqs. 6-8). For each unit, nonlinear least squares fits one of
the trends

{p 8 8 2}
Model A: y{sub:it} = a1{sub:i} + a2{sub:i} S{sub:it} + x{sub:it}{break}
Model B: y{sub:it} = a1{sub:i} + b1{sub:i} t + a2{sub:i} S{sub:it} + x{sub:it}{break}
Model C: y{sub:it} = a1{sub:i} + b1{sub:i} t + a2{sub:i} S{sub:it} + b2{sub:i} t S{sub:it} + x{sub:it}

{pstd}
with the logistic transition S{sub:it} = 1/[1 + exp(-gamma{sub:i}(t - tau{sub:i}T))].
S moves from 0 to 1; tau{sub:i}T is the midpoint of the change and gamma{sub:i} its speed. Model
A shifts the level, B the level with a fixed slope, C both the level and the slope.

{pstd}
{bf:Step 2}. The residuals x{sub:it} are tested for a unit root.

{phang2}
{cmd:method(lstt)}, Omay, Hasanov and Shin (2018), ADF regression (OHS eq. 9):
dx{sub:it} = a{sub:i} + rho{sub:i} x{sub:i,t-1} + sum{sub:j} phi{sub:ij} dx{sub:i,t-j} + e{sub:it}.
{p_end}
{phang2}
{cmd:method(lsttestar)}, Omay and Ucar (2023), the nonlinear KSS regression of Kapetanios, Shin
and Snell (2003) (OU eq. 13): dx{sub:it} = a{sub:i} + delta{sub:i} x{sub:i,t-1}{c 94}3 +
sum{sub:j} phi{sub:ij} dx{sub:i,t-j} + e{sub:it}, which is the Taylor approximation of an ESTAR
adjustment towards the smooth trend.
{p_end}

{pstd}
The individual statistic t{sub:i} is the t ratio on rho{sub:i} or delta{sub:i}; the panel
statistic is t-bar, the mean of the t{sub:i} (OHS eq. 8, OU eq. 15). H0: a unit root in every
unit; H1: some units are stationary around their trend. Both tails are left.

{pstd}
For cross-section dependence the command reports two answers, as the papers do: the sieve
bootstrap of t-bar (OHS Appendix 1, OU Section 3.1), and the cross-sectionally augmented
statistic CCE t-bar, in which the step 2 regression adds the cross-section averages of Pesaran
(2007): xbar{sub:t-1} (ADF) or mean(x{c 94}3){sub:t-1} (KSS) together with
dxbar{sub:t-j}, j = 0, ..., p (OHS eq. 16, OU eq. 26).


{marker options}{...}
{title:Options}

{phang}
{opt model(A|B|C)} chooses the trend of step 1. Model C is the most general and the default;
Model A suits series with no trend.

{phang}
{opt nls(full|grid)} sets the NLS method. The concentrated sum of squares is first evaluated on
a grid of 20 values of gamma (log-spaced from 1/T to 10) and 25 values of tau (0.02 to 0.98);
the coefficients a, b are concentrated out by least squares at every point. With {cmd:full} the
best grid point starts a Nelder-Mead search over (ln gamma, tau), tau restricted to
[0.01, 0.99]. {cmd:grid} stops at the grid and is faster.

{phang}
{opt lags(#)} fixes p{sub:i}. Otherwise p{sub:i} is chosen unit by unit by {opt ic()}
between 0 and {opt maxlags()} on the common sample t = {it:maxlags} + 2, ..., T.

{phang}
{opt reps(#)} sets the sieve-bootstrap replications. In each replication the residuals of an
AR(p{sub:i}) fitted to dx{sub:it} are centred and resampled by whole time periods (the same
draw for all units, which keeps the cross-section dependence), dx is rebuilt from the AR model
with 50 start-up values and cumulated, and the {it:whole} statistic is recomputed, including
the NLS fit of step 1 and the lag choice. This is slower than holding the trend fixed but is
the only version whose null distribution is centred correctly.

{phang}
{opt cvreps(#)} simulates t-bar and CCE t-bar under H0 with independent random walks of the
sample's N and T, giving critical values and p-values for the panel and for each unit. This is
the design of OHS Table 1 and OU Table 1.

{phang}
{opt nosim} and {opt nobootstrap} turn off the simulation or the bootstrap; the paper's critical
values are still shown when the sample is close to a cell of its tables.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Individual results.} p{sub:i}: lag order; gamma: speed of the transition; midpoint: the
date at which S{sub:it} = 0.5; t{sub:i} with its bootstrap p-value; CCE t{sub:i} with its
simulated p-value. A unit that rejects is stationary around its own smooth trend.

{pstd}
{bf:Panel statistics.} t-bar with its bootstrap and simulated p-values and critical values,
CCE t-bar with its simulated p-value, and the critical values of the paper's tables for the
nearest N and T (OHS Tables 1 and 4; OU Tables 1 and 10).

{pstd}
{bf:Conclusion.} The decision uses the bootstrap p-value of t-bar (or the CCE p-value when
there is no bootstrap). Rejection means that at least some units are stationary around a smooth
transition trend; it does not say how many.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Which statistic.} With cross-section dependence of unknown form use the bootstrap row; with
a single common factor the CCE row is a second answer. The simulated row assumes independent
units.

{pstd}
{bf:Replication.} The simulated critical values reproduce the papers' tables. For N = 10,
T = 50, Model A, 1%, 5%, 10%: t-bar (ADF) -3.55, -3.36, -3.28 (OHS Table 1: -3.59, -3.37,
-3.26); t-bar (KSS) -3.08, -2.84, -2.76 (OU Table 1: -3.05, -2.86, -2.77); CCE t-bar (KSS)
-3.02, -2.83, -2.74 (OU Table 10: -3.05, -2.85, -2.74). The CCE t-bar of OHS Table 4 is less
negative than a simulation with independent units gives (-3.65, -3.47, -3.35 against -3.47,
-3.23, -3.11); the published values lie between the independent and the strong-factor designs,
so the dependence used for that table is not fully stated. The command reports simulated values
for the sample at hand and shows the paper's table next to them.

{pstd}
{bf:NLS.} The sum of squares is not smooth in (gamma, tau) and can have several local minima;
the grid start protects against a poor local solution. When tau is near 0 or 1, the trend
coefficients of Model C are poorly determined, but the residuals, and hence the test, are not
affected.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:method(lstt)} or {cmd:method(lsttestar)}, {helpb xtptcointplot} draws:

{phang}
{cmd:trends}: each series with its fitted smooth transition trend, the midpoint marked.

{phang}
{cmd:transition}: the estimated S{sub:it} of all units on one time axis, with the midpoints;
steep curves are nearly sharp breaks.

{phang}
{cmd:units}: t{sub:i} and CCE t{sub:i} by unit with the simulated 5% critical values; filled
markers reject at 5%.

{phang}
{cmd:params}: the break map, speed gamma{sub:i} (log scale) against the midpoint date.

{phang}
{cmd:dist}: the bootstrap distribution of t-bar and the simulated distribution of CCE t-bar,
with the observed values and the 5% critical values.

{phang}
{cmd:detrended}: the residuals x{sub:it} of step 1.

{phang}
{cmd:all} (default): dashboard of {cmd:trends}, {cmd:transition}, {cmd:units} and {cmd:dist}.


{marker examples}{...}
{title:Examples}

{pstd}Real exchange rates, Model C, ADF second step{p_end}
{phang2}{cmd:. xtptcoint urt lrer, method(lstt) seed(1)}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot trends params}{p_end}

{pstd}ESTAR second step, Model B, 999 bootstrap replications{p_end}
{phang2}{cmd:. xtptcoint urt lrer, method(lsttestar) model(B) reps(999) seed(1)}{p_end}

{pstd}Quick run: grid NLS, no simulation{p_end}
{phang2}{cmd:. xtptcoint urt lrer, method(lstt) model(A) nls(grid) reps(199) nosim}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptcoint urt, method(lstt|lsttestar)} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synopt:{cmd:r(T_est)}}observations per unit in step 2{p_end}
{synopt:{cmd:r(maxlags)}}largest lag order{p_end}
{synopt:{cmd:r(tbar)}}t-bar{p_end}
{synopt:{cmd:r(tbar_cce)}}CCE t-bar{p_end}
{synopt:{cmd:r(p_boot)}}bootstrap p-value of t-bar{p_end}
{synopt:{cmd:r(p_sim)}}simulated p-value of t-bar{p_end}
{synopt:{cmd:r(p_cce)}}simulated p-value of CCE t-bar{p_end}
{synopt:{cmd:r(reps)}}valid bootstrap replications{p_end}
{synopt:{cmd:r(cvreps)}}valid simulations{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(method)}}{cmd:lstt} or {cmd:lsttestar}{p_end}
{synopt:{cmd:r(model)}}{cmd:A}, {cmd:B} or {cmd:C}{p_end}
{synopt:{cmd:r(conclusion)}}written conclusion{p_end}
{synopt:{cmd:r(unitnames)}}unit labels{p_end}
{synopt:{cmd:r(depvar)}, {cmd:r(ivar)}, {cmd:r(tvar)}}variables{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}by unit: lags, t, t_cce, p_boot, p_sim, p_sim_cce{p_end}
{synopt:{cmd:r(trend)}}by unit: gamma, tau, ssr, trend coefficients, midpoint{p_end}
{synopt:{cmd:r(cv)}}1%, 5%, 10% critical values: t{sub:i} and t-bar simulated, t-bar
bootstrap, CCE t{sub:i} and CCE t-bar simulated{p_end}
{synopt:{cmd:r(cv_paper)}}paper's critical values of t-bar and CCE t-bar{p_end}
{synopt:{cmd:r(pvalues)}}p_boot, p_sim, p_cce{p_end}
{synopt:{cmd:r(fitted)}}T x N fitted trends{p_end}
{synopt:{cmd:r(transition)}}T x N transition functions S{sub:it}{p_end}
{synopt:{cmd:r(boot)}}bootstrap t-bar{p_end}
{synopt:{cmd:r(sim)}}simulated t-bar and CCE t-bar{p_end}


{marker references}{...}
{title:References}

{phang}
Kapetanios, G., Y. Shin and A. Snell. 2003. Testing for a unit root in the nonlinear STAR
framework. {it:Journal of Econometrics} 112: 359-379.
{browse "https://doi.org/10.1016/S0304-4076(02)00202-6":doi:10.1016/S0304-4076(02)00202-6}.

{phang}
Leybourne, S., P. Newbold and D. Vougas. 1998. Unit roots and smooth transitions.
{it:Journal of Time Series Analysis} 19: 83-97.
{browse "https://doi.org/10.1111/1467-9892.00078":doi:10.1111/1467-9892.00078}.

{phang}
Omay, T., M. Hasanov and Y. Shin. 2018. Testing for unit roots in dynamic panels with smooth
breaks and cross-sectionally dependent errors. {it:Computational Economics} 52: 167-193.
{browse "https://doi.org/10.1007/s10614-017-9667-7":doi:10.1007/s10614-017-9667-7}.

{phang}
Omay, T. and N. Ucar. 2023. Testing for unit roots in nonlinear dynamic heterogeneous panels
with logistic smooth breaks. {it:Symmetry} 15: 747.
{browse "https://doi.org/10.3390/sym15030747":doi:10.3390/sym15030747}.

{phang}
Pesaran, M. H. 2007. A simple panel unit root test in the presence of cross-section
dependence. {it:Journal of Applied Econometrics} 22: 265-312.
{browse "https://doi.org/10.1002/jae.951":doi:10.1002/jae.951}.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}

{marker alsosee}{...}
{title:Also see}

{psee}
Overview and theory: {help xtptcoint:xtptcoint (overview)}, {help xtptcointplot:xtptcointplot (graphs)}, {help xtptcoint_methods:xtptcoint methods}
{p_end}
{psee}
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {bf:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
