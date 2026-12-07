{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(uo|eo)" "help xtptcoint_urt"}{...}
{vieweralsosee "xtptcoint urt, method(ncips)" "help xtptcoint_urtnc"}{...}
{vieweralsosee "xtptcoint urt, method(lstt|lsttestar)" "help xtptcoint_urtlstt"}{...}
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
{viewerjumpto "Syntax" "xtptcoint_urtbc##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urtbc##description"}{...}
{viewerjumpto "Options" "xtptcoint_urtbc##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urtbc##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urtbc##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_urtbc##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_urtbc##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urtbc##results"}{...}
{viewerjumpto "References" "xtptcoint_urtbc##references"}{...}
{viewerjumpto "Author" "xtptcoint_urtbc##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urtbc##alsosee"}{...}
{title:Title}

{p2colset 5 34 36 2}{...}
{p2col:{bf:xtptcoint urt, method(bc)} {hline 2}}Panel TAR unit-root and convergence tests
(Beyaert and Camacho 2008){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {bf:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(bc)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt csd:emean}}use g{sub:it} = y{sub:it} - mean{sub:j} y{sub:jt} (convergence analysis){p_end}
{synopt:{opt l:ags(#)}}lag order p of the autoregression{p_end}
{synopt:{opt maxl:ags(#)}}largest p for the Ljung-Box choice when {opt lags()} is not given; default 4{p_end}
{synopt:{opt dmax(#)}}largest delay d of the transition variable; default p (1 if p = 0){p_end}
{synopt:{opt trim(#)}}smallest share of observations in each regime; default 0.15{p_end}
{synopt:{opt trans:ition(unit)}}fix the transition unit (panel id or value label){p_end}

{syntab:Bootstrap}
{synopt:{opt r:eps(#)}}bootstrap replications for each of the three bootstraps; default 499{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt nobootstrap}}estimate the models and statistics only{p_end}
{synopt:{opt l:evel(#)}}significance level (percent) used in the written conclusion; default 5{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of unit coefficients{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types: {cmd:transition}, {cmd:grid},
{cmd:dist}, {cmd:units}, {cmd:series}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}
The panel must be {helpb xtset}, balanced and free of gaps.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcoint urt, method(bc)} implements the panel threshold autoregressive (TAR) unit-root
tests of Beyaert and Camacho (2008). They extend the Evans and Karras (1996) panel test of
real convergence, in which the series of every unit is

{p 8 8 2}
dg{sub:it} = d{sub:i} + r{sub:i} g{sub:i,t-1} + sum{sub:j=1..p} f{sub:ij} dg{sub:i,t-j} + e{sub:it},

{pstd}
to a model with two regimes in which all the coefficients change with the value of a
transition variable z{sub:t-1} = g{sub:m,t-1} - g{sub:m,t-1-d}, the growth of unit m over the
last d periods relative to the panel:

{p 8 8 2}
regime I if z{sub:t-1} < lambda, regime II otherwise.

{pstd}
The errors may be correlated across units (V = Omega x I{sub:T}), so every model is estimated
by feasible GLS in SURE form. The transition unit m, the delay d and the threshold lambda are
estimated by a grid search that minimises the weighted sum of squared residuals
(grid-FGLS).

{pstd}
The command then tests, in the order recommended by the paper:

{p 8 12 2}
1. {bf:linearity}: the linear model against the TAR model, with a likelihood-ratio statistic
and two bootstraps (with and without a unit root imposed);{p_end}
{p 8 12 2}
2. {bf:unit root}: H0: r{sub:I} = r{sub:II} = 0 (divergence in both regimes) against
stationarity in both regimes (R2), in regime I only (t{sub:I}) or in regime II only
(t{sub:II});{p_end}
{p 8 12 2}
3. {bf:absolute versus conditional convergence}: whether the constants d{sub:i} are zero
in each regime (Phi{sub:a}, Phi{sub:b}, Phi{sub:c}).{p_end}

{pstd}
The linear Evans-Karras tests (common r and Phi) are reported as well, with bootstrap
p-values (Beyaert-Camacho, Sec. 2.2). All p-values come from bootstraps that resample whole
rows of residuals and so keep the correlation across units.

{pstd}
With {opt csdemean}, the series is first expressed in deviations from the cross-section mean,
as in the convergence application of the paper: a unit root then means divergence and
stationarity means convergence. Without it, the test is a general panel unit-root test
against a two-regime stationary alternative, as noted in the paper's conclusion.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opt csdemean} replaces y{sub:it} with g{sub:it} = y{sub:it} - (1/N) sum{sub:j} y{sub:jt}
(BC eq. 1). Use it for convergence analysis. As the paper stresses, if one unit diverges,
all the g{sub:it} are I(1); it is therefore wise to start with units likely to converge and to
add units step by step.

{phang}
{opt lags(#)} fixes the lag order p. Without it, p is the smallest value in 0, ...,
{opt maxlags()} for which the residuals of the linear FGLS model are serially uncorrelated
for every unit (Ljung-Box test at 5%, order min(T/2 - 2, 40)), the rule used in the paper.

{phang}
{opt dmax(#)} sets the largest delay d considered; the paper uses 1 {c 60}= d {c 60}= p.

{phang}
{opt trim(#)} sets the share pi{sub:1} of observations each regime must contain; the paper
suggests 0.10 or 0.15.

{phang}
{opt transition(unit)} fixes the transition unit m instead of searching over all units.
This divides the computing time by N.

{dlgtab:Bootstrap}

{phang}
{opt reps(#)} sets the number of replications of each bootstrap; default 499 (the paper uses
1000). Three bootstraps are run, each re-estimating the TAR model by grid-FGLS on every
bootstrap sample. See {help xtptcoint_urtbc##remarks:Remarks} for computing time.

{phang}
{opt level(#)} sets the level, in percent, at which the decision rules of the paper are applied
to write the conclusion lines; default 5.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:1. Linear model.} The t statistic on a common r in the Evans-Karras model tests a unit
root (divergence) against stationarity (convergence), left-tailed. Phi tests whether all the
constants are zero: rejection means conditional convergence (parallel paths), no rejection
means absolute convergence (a common path).

{pstd}
{bf:2. TAR model.} The first line gives the estimated transition unit, delay, threshold and
the share of observations in regime I. Regime I is the set of periods in which the relative
growth of the transition unit over the last d periods was below lambda.

{pstd}
{bf:Linearity test.} LR = -2 ln(L1/L2) compares the Gaussian likelihoods of the linear and the
TAR models. Its p-value is computed twice: with data generated from the unrestricted linear
model and from the linear model with a unit root. The paper uses the larger (more
conservative) p-value. If linearity is not rejected, use the linear tests.

{pstd}
{bf:Unit-root tests.} t{sub:I} and t{sub:II} are the t statistics on a common r within each
regime (left tail). R2 = t{sub:I}{c 94}2 + t{sub:II}{c 94}2 (right tail) is the test against
stationarity in both regimes. Small p-values for both t statistics mean full convergence;
for one of them only, partial convergence in that regime.

{pstd}
{bf:Constants.} Phi{sub:b} (regime I), Phi{sub:c} (regime II) and Phi{sub:a} (both) are the
mean squared t ratios of the constants. Read them only for the regimes in which the unit root
was rejected. The decision rules of the paper (WP Sec. 3.4) are applied automatically in the
{it:Conclusion} lines.

{pstd}
{bf:Unit coefficients.} r{sub:I}, r{sub:II}, d{sub:I}, d{sub:II} by unit with t ratios, from
the unrestricted grid-FGLS estimates. The half-life of a deviation in regime j is
ln(0.5)/ln(1 + r{sub:j}).


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Computing time.} Each bootstrap replication repeats the full grid search over units,
delays and thresholds. With N = 9, T = 55 and p = 2, one estimation takes about 0.3 seconds,
so 499 replications of the three bootstraps take about 7 minutes. Time grows with N{c 94}3 and
with T; use {opt transition()} or a smaller {opt dmax()} to reduce it, and a small
{opt reps()} for exploration.

{pstd}
{bf:Bootstrap data-generating processes} (paper, Sec. 3.3-3.4): the unrestricted linear model
(linearity test), the linear model with r{sub:i} = 0 (restricted linearity test and unit-root
tests) and the linear model without constants (Phi tests). Data are generated from the linear
model, as recommended by Caner and Hansen (2001) and the paper, because a TAR process with an
endogenous transition variable is hard to simulate and gives less reliable sizes.

{pstd}
{bf:Choices not fixed by the paper} are listed in {help xtptcoint_methods##bc:xtptcoint methods}.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:method(bc)}, {helpb xtptcointplot} draws:

{phang}
{cmd:transition}: the transition variable z{sub:t-1} = g{sub:m,t-1} - g{sub:m,t-1-d} over time,
the estimated threshold lambda (dashed) and the regime-I periods (shaded).

{phang}
{cmd:grid}: the grid-FGLS criterion s{c 94}2(lambda) for the selected (m, d), with its
minimum marked; a flat or noisy profile is a sign of a weakly identified threshold.

{phang}
{cmd:units}: rho{sub:I} and rho{sub:II} by unit with 95% intervals from the FGLS standard errors;
rho {c 60} 0 is mean reversion (convergence), rho = 0 a unit root.

{phang}
{cmd:dist}: the bootstrap distributions of LR (unrestricted and restricted), t{sub:I},
t{sub:II}, R2, Phi{sub:b} and Phi{sub:c}, with the observed value and the 5% bootstrap
critical value. Requires the bootstrap.

{phang}
{cmd:series}: the series of each unit with the regime-I periods shaded.

{phang}
{cmd:all} (default): dashboard of {cmd:transition}, {cmd:grid}, {cmd:units} and the R2
distribution.


{marker examples}{...}
{title:Examples}

{pstd}Convergence of nine countries, lags fixed at 2 as in the paper's Table 1{p_end}
{phang2}{cmd:. xtptcoint urt lgdppc, method(bc) csdemean lags(2) reps(499) seed(1)}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot transition grid}{p_end}
{phang2}{cmd:. xtptcointplot units, export(rho.png)}{p_end}

{pstd}Lags by the Ljung-Box rule, transition unit fixed{p_end}
{phang2}{cmd:. xtptcoint urt lgdppc, method(bc) csdemean maxlags(3) transition(UK)}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N)}, {cmd:r(T)}}units and periods{p_end}
{synopt:{cmd:r(T_est)}}periods used in estimation{p_end}
{synopt:{cmd:r(lags)}, {cmd:r(dmax)}, {cmd:r(trim)}}p, largest delay, trimming{p_end}
{synopt:{cmd:r(reps)}}bootstrap replications used{p_end}
{synopt:{cmd:r(transition)}}panel id of the transition unit{p_end}
{synopt:{cmd:r(delay)}, {cmd:r(lambda)}}estimated delay and threshold{p_end}
{synopt:{cmd:r(fracI)}}share of observations in regime I{p_end}
{synopt:{cmd:r(s2)}}minimised weighted sum of squared residuals{p_end}
{synopt:{cmd:r(LR)}}linearity statistic{p_end}
{synopt:{cmd:r(tI)}, {cmd:r(tII)}, {cmd:r(R2)}}unit-root statistics{p_end}
{synopt:{cmd:r(Phia)}, {cmd:r(Phib)}, {cmd:r(Phic)}}constant statistics{p_end}
{synopt:{cmd:r(tlin)}, {cmd:r(Philin)}}linear Evans-Karras statistics{p_end}
{synopt:{cmd:r(p_}{it:stat}{cmd:)}}bootstrap p-values: {cmd:p_LR_u}, {cmd:p_LR_r}, {cmd:p_tI},
{cmd:p_tII}, {cmd:p_R2}, {cmd:p_Phia}, {cmd:p_Phib}, {cmd:p_Phic}, {cmd:p_tlin}, {cmd:p_Philin}{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(cmd)}}{cmd:xtptcoint urt}{p_end}
{synopt:{cmd:r(method)}}{cmd:bc}{p_end}
{synopt:{cmd:r(transition_unit)}}label of the transition unit{p_end}
{synopt:{cmd:r(conclusion)}}conclusion on the unit root, at {opt level()}{p_end}
{synopt:{cmd:r(convergence_type)}}conclusion on absolute versus conditional convergence{p_end}
{synopt:{cmd:r(unitnames)}, {cmd:r(depvar)}, {cmd:r(ivar)}, {cmd:r(tvar)}}labels and variables{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(stats)}, {cmd:r(pvalues)}}all statistics and p-values{p_end}
{synopt:{cmd:r(units)}}by unit: rhoI, t, rhoII, t, deltaI, t, deltaII, t, and the linear rho, t,
delta, t{p_end}
{synopt:{cmd:r(grid)}}criterion profile for the selected (m, d): lambda, fracI, s2{p_end}
{synopt:{cmd:r(grid_md)}}minimum criterion for each unit m (rows) and delay d (columns){p_end}
{synopt:{cmd:r(regime)}}time, transition variable, regime-I indicator{p_end}
{synopt:{cmd:r(boot_u)}, {cmd:r(boot_r)}, {cmd:r(boot_f)}}bootstrap draws of the three
bootstraps{p_end}


{marker references}{...}
{title:References}

{phang}
Beyaert, A. and M. Camacho. 2008. TAR panel unit root tests and real convergence.
{it:Review of Development Economics} 12: 668-681.
{browse "https://doi.org/10.1111/j.1467-9361.2008.00479.x":doi:10.1111/j.1467-9361.2008.00479.x}.

{phang}
Caner, M. and B. E. Hansen. 2001. Threshold autoregression with a unit root.
{it:Econometrica} 69: 1555-1596.
{browse "https://doi.org/10.1111/1468-0262.00257":doi:10.1111/1468-0262.00257}.

{phang}
Evans, P. and G. Karras. 1996. Convergence revisited. {it:Journal of Monetary Economics} 37:
249-265.
{browse "https://doi.org/10.1016/S0304-3932(96)90036-7":doi:10.1016/S0304-3932(96)90036-7}.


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
Overview and theory: {help xtptcoint:xtptcoint (overview)}, {help xtptcointplot:xtptcointplot (graphs)}, {help xtptcoint_methods:xtptcoint methods}
{p_end}
{psee}
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {bf:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
