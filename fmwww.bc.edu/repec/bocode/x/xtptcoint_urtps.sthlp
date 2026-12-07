{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(uo|eo)" "help xtptcoint_urt"}{...}
{vieweralsosee "xtptcoint urt, method(bc)" "help xtptcoint_urtbc"}{...}
{vieweralsosee "xtptcoint urt, method(ncips)" "help xtptcoint_urtnc"}{...}
{vieweralsosee "xtptcoint urt, method(lstt|lsttestar)" "help xtptcoint_urtlstt"}{...}
{vieweralsosee "xtptcoint urt, method(ffips)" "help xtptcoint_urtff"}{...}
{vieweralsosee "xtptcoint urt, method(rtar)" "help xtptcoint_urtsh"}{...}
{vieweralsosee "xtptcoint urt, method(nliv)" "help xtptcoint_urtch"}{...}
{vieweralsosee "xtptcoint test" "help xtptcoint_test"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtunitroot" "help xtunitroot"}{...}
{viewerjumpto "Syntax" "xtptcoint_urtps##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urtps##description"}{...}
{viewerjumpto "Options" "xtptcoint_urtps##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urtps##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urtps##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_urtps##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_urtps##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urtps##results"}{...}
{viewerjumpto "References" "xtptcoint_urtps##references"}{...}
{viewerjumpto "Author" "xtptcoint_urtps##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urtps##alsosee"}{...}
{title:Title}

{p2colset 5 35 37 2}{...}
{p2col:{bf:xtptcoint urt, method(plstar)} {hline 2}}Unit-root tests in heterogeneous panel
LSTAR / LSTART models with time as transition variable (Sandberg 2016){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {bf:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(plstar)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt tr:end}}model tau (PLSTART, eq. 11) instead of model mu (PLSTAR, eq. 10){p_end}
{synopt:{opt l:ags(#)}}fixed lag order p for all units{p_end}
{synopt:{opt maxl:ags(#)}}largest p; default int(12(T/100){c 94}0.25){p_end}
{synopt:{opt ic(maic|aic|bic)}}lag criterion; default {cmd:maic}{p_end}
{synopt:{opt tablet(#)}}standardise Z3 with the Table 6 moments at T = #{p_end}

{syntab:Inference}
{synopt:{opt r:eps(#)}}bootstrap replications (Sec. 5.4); default 499{p_end}
{synopt:{opt btype(mvn|iid)}}bootstrap innovations: multivariate normal (paper) or
resampled time periods; default {cmd:mvn}{p_end}
{synopt:{opt noboot:strap}}no bootstrap{p_end}
{synopt:{opt cvr:eps(#)}}random walks simulated for the unit p-values and Z3-adj;
default 999{p_end}
{synopt:{opt nosim}}no simulation{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt l:evel(#)}}significance level (percent) for the written conclusion; default 5{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of individual results{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types: {cmd:series}, {cmd:units},
{cmd:compare}, {cmd:linearity}, {cmd:dist}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}
The panel must be {helpb xtset}, balanced and free of gaps. {cmd:method(plstart)},
{cmd:method(sandberg)} and {cmd:method(sandberg2016)} are synonyms.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:method(plstar)} tests the null of a common unit root against the alternative that some
units follow a logistic smooth transition autoregression in time, that is, a stationary
process whose intercept, autoregressive coefficient and (model tau) trend move smoothly from
one regime to another around an unknown date, at an unknown speed that differs across units
(Sandberg 2016, eqs. 1-2). Instantaneous breaks (gamma {c -} oo) and the linear AR model
(gamma = 0) are special cases.

{pstd}
Under the null the transition parameters are not identified, so the logistic function is
replaced by its third-order Taylor expansion in time. For each unit the augmented auxiliary
regression is

{p 8 8 2}
model mu (eq. 10): y{sub:it} = d{sub:t}'l{sub:i} + rho{sub:i} y{sub:i,t-1} +
(y{sub:i,t-1}t, y{sub:i,t-1}t{c 94}2, y{sub:i,t-1}t{c 94}3)'phi{sub:i} +
sum{sub:j} z{sub:ij} dy{sub:i,t-j} + e{sub:it}, with d{sub:t} = (1, t, t{c 94}2, t{c 94}3)'

{p 8 8 2}
model tau (eq. 11): the same with d*{sub:t} = (1, t, ..., t{c 94}4)'

{pstd}
and t{sup:a}{sub:i} = (rho{sub:i} - 1)/se(rho{sub:i}) is the unit test of He and Sandberg
(2006). The panel statistic averages them as in Im, Pesaran and Shin (2003):

{p 8 8 2}
Z3 = sqrt(N) (t-bar - xi(T)) / sigma(T)   (eq. 17),

{pstd}
standardised with the mean and variance of the unit statistic simulated by Sandberg (Table 6),
and is compared with N(0,1) (left tail). Z2 (eq. 16) uses the limits T {c -} oo of the same
moments. Because Z2 and Z3 assume independent units, the paper also gives a bootstrap version
that keeps the cross-section covariance of the errors (Sec. 5.4, after Smith et al. 2004).


{marker options}{...}
{title:Options}

{phang}
{opt trend} uses model tau, whose null is a random walk with drift; the default model mu has
a driftless random walk as the null. The paper reports both (Table 5).

{phang}
{opt lags()}, {opt maxlags()} and {opt ic()}: p{sub:i} is chosen under the null, as in the
paper (Sec. 5.1), with the modified AIC of Ng and Perron (2001) by default. The criterion is
computed from the ADF regression of the OLS-demeaned series (model mu) or OLS-detrended series
(model tau), with p = 0, ..., {it:maxlags} on the common sample (Perron and Qu 2007). The
paper's p{sub:max} = int(12(T/100){c 94}0.25) is lowered automatically when T is so short that
eq. (10)/(11) would keep fewer than about ten degrees of freedom. Given p{sub:i}, the auxiliary
regression uses every available observation, t = 1, ..., T{sub:i} = T - p{sub:i} - 1, so the
time terms start at 1 at the first observation of the regression.

{phang}
{opt tablet(#)} uses the Table 6 moments at T = # for every unit. By default the moments
are interpolated (linearly in 1/T) at each unit's T{sub:i}, and Z3 takes the unbalanced form
of Sec. 4.1 (averages of the unit moments). The paper's application uses {cmd:tablet(100)}.

{phang}
{opt reps(#)} sets the bootstrap replications (the paper uses 5000). The steps are those of
Sec. 5.4: (I) the null model y{sub:it} = y{sub:i,t-1} + sum{sub:j} z{sub:ij} dy{sub:i,t-j} +
e{sub:it} (eq. 14; with a drift in model tau, eq. 15) is fitted with the selected p{sub:i};
(II) the residuals are recentred on the common sample; (III) innovations are drawn from a
multivariate normal with their covariance matrix, which keeps the cross-section dependence;
(IV) unit-root samples are rebuilt from zero initial values; (V) Z3 is recomputed, with the
lag orders chosen again on the bootstrap sample; (VI) the p-value is the share of bootstrap
Z3 below the observed Z3. {cmd:btype(iid)} replaces step III by resampling whole time periods
of the recentred residuals, which keeps the cross-section dependence without assuming
normality (the paper's footnote 9 allows other schemes).

{phang}
{opt cvreps(#)} simulates the null distribution of t{sup:a}{sub:i} from iid random walks at
each unit's own (T{sub:i}, p{sub:i}). By Lemma 1 the statistic does not depend on the starting
value or the error variance. The simulation gives the unit p-values (p-sim), the unit 5%
critical values and the moments of Z3-adj.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Individual results.} For each unit: p{sub:i}; t{sup:a}{sub:i} with stars from its
simulated null and its p-value p-sim; the linear ADF(p{sub:i}) t ratio with stars from the
finite-sample critical values of MacKinnon (2010); and three linearity F tests in eq. (10)/(11)
(Sandberg's Table 5 and footnote 14): F{sub:Dy}, phi{sub:i} = 0 (the dynamics do not change
over time); F{sub:De}, the nonlinear trend terms are zero (t, t{c 94}2, t{c 94}3 in model mu;
t{c 94}2, t{c 94}3, t{c 94}4 in model tau); F{sub:AR}, both (a linear AR model). The F tests
use the standard F distribution, as in the paper.

{pstd}
{bf:Reading a unit.} A rejection by t{sup:a}{sub:i} together with a non-rejection by the
linear ADF test points to a stationary process with structural change rather than a linear AR
model (Sandberg, footnote 2). The F tests then say whether the change is in the dynamics, in
the deterministic part, or in both.

{pstd}
{bf:Panel statistics.} Z3 (eq. 17) and Z2 (eq. 16) with N(0,1) p-values; the bootstrap
p-value of Z3 and its bootstrap critical values; Z3-adj (see Remarks); the plain averages of
t{sup:a}{sub:i} and of the ADF t ratios. For the standardised IPS test of the linear model use
{helpb xtunitroot} {cmd:ips}.

{pstd}
{bf:Cross-section dependence.} The CD test of Pesaran (2004) and the LM test of Breusch and
Pagan (1980), both from the residuals of the linear ADF(p{sub:i}) regressions, as in Sec. 6.2.

{pstd}
{bf:Conclusion.} The decision uses the bootstrap p-value when the bootstrap was run, then the
Z3-adj p-value, and the paper's Z3 otherwise. A rejection says that the common unit root is
rejected; it does not say that every unit is stationary (Sandberg, Sec. 5.3), so read it
together with the individual results.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Lag augmentation and Z3-adj (added).} The moments of Table 6 are those of the unit
statistic without lags. In finite samples every added lag moves the distribution of
t{sup:a}{sub:i} to the left, because the auxiliary regression already has eight (model mu) or
nine (model tau) regressors before the lags. When the criterion selects lags, Z3 therefore
tends to reject too often in moderate samples. The paper's statement that the distribution
depends on the lag order in finite samples (Sec. 4.2) is the source of this. Two remedies are
reported. The bootstrap of Sec. 5.4 reselects the lags in every replication, so it includes
the effect. Z3-adj, which is not in the paper, standardises t-bar with the mean and variance
of t{sup:a}{sub:i} simulated at each unit's own (T{sub:i}, p{sub:i}), as the W{sub:tbar}
statistic of Im, Pesaran and Shin (2003) does for the ADF test; it is compared with N(0,1).
Z3 itself is computed exactly as in the paper.

{pstd}
{bf:Choice of model.} Model mu suits series without a trend whose level and persistence
change (unemployment rates, real exchange rates); model tau suits trending series. Fitting
model tau to a series without a trend uses a redundant regressor and lowers power (Sandberg,
footnote 13).

{pstd}
{bf:Sample size.} The paper recommends at least 20 + p{sub:i} observations per unit; the
command requires T{sub:i} {c 62}= 15, the first row of Table 6. Power is low when T is small,
whatever N (Table 2), and when the transition is very slow (gamma near zero) or far from the
middle of the sample.

{pstd}
{bf:Replication.} With the paper's unit statistics of Table 5 and the T = 100 moments of
Table 6, the command's formula gives Z3 = -3.745 in model mu and -3.530 in model tau (paper:
-3.74 and -3.52). The simulated moments of t{sub:i}(T) agree with Table 6 to within simulation
error (for example, model mu at T = 100: mean -1.025 and variance 1.453 against -1.030 and
1.463). The Scandinavian unemployment data of the application are not distributed with the
package. See {help xtptcoint_methods##plstar:xtptcoint methods}.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:method(plstar)}, {helpb xtptcointplot} draws:

{phang}
{cmd:series}: the panel in one frame, as Fig. 1 of the paper (small multiples when N > 8).

{phang}
{cmd:units}: t{sup:a}{sub:i} and the linear ADF t ratio by unit, with their 5% critical
values; filled markers reject at 5%.

{phang}
{cmd:compare}: the linear ADF t ratio against t{sup:a}{sub:i}, with the 5% critical values
dividing the plane into four quadrants; units in the quadrant "nonlinear only" are those
whose rejection points to structural change.

{phang}
{cmd:linearity}: the three linearity tests by unit as -log10 p-values, with 5% and 1%
lines.

{phang}
{cmd:dist}: the null distribution of Z3, the bootstrap density with N(0,1) when the
bootstrap was run, with the observed Z3 marked.

{phang}
{cmd:all} (default): dashboard of {cmd:series}, {cmd:compare}, {cmd:linearity} and {cmd:dist}.


{marker examples}{...}
{title:Examples}

{pstd}Unemployment rates, model mu, 999 bootstrap replications{p_end}
{phang2}{cmd:. xtptcoint urt urate, method(plstar) reps(999) seed(1)}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot compare linearity}{p_end}

{pstd}Model tau, moments at T = 100 as in the paper, period resampling{p_end}
{phang2}{cmd:. xtptcoint urt urate, method(plstar) trend tablet(100) btype(iid) seed(1)}{p_end}

{pstd}Fixed lag order, no simulation or bootstrap (fast){p_end}
{phang2}{cmd:. xtptcoint urt urate, method(plstar) lags(1) nosim nobootstrap}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptcoint urt, method(plstar)} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synopt:{cmd:r(maxlags)}}largest lag order{p_end}
{synopt:{cmd:r(Z3)}, {cmd:r(p_Z3)}}Z3 (eq. 17) and its N(0,1) p-value{p_end}
{synopt:{cmd:r(Z2)}, {cmd:r(p_Z2)}}Z2 (eq. 16) and its N(0,1) p-value{p_end}
{synopt:{cmd:r(p_boot)}}bootstrap p-value of Z3{p_end}
{synopt:{cmd:r(Z3_adj)}, {cmd:r(p_Z3_adj)}}Z3 with lag-adjusted moments and its p-value{p_end}
{synopt:{cmd:r(reps)}}bootstrap replications{p_end}
{synopt:{cmd:r(tbar)}}mean of t{sup:a}{sub:i}{p_end}
{synopt:{cmd:r(tbar_adf)}}mean of the ADF t ratios{p_end}
{synopt:{cmd:r(xi)}, {cmd:r(sigma2)}}Table 6 moments used by Z3{p_end}
{synopt:{cmd:r(CD)}, {cmd:r(p_CD)}}Pesaran CD test{p_end}
{synopt:{cmd:r(LM)}, {cmd:r(df_LM)}, {cmd:r(p_LM)}}Breusch-Pagan LM test{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(method)}}{cmd:plstar}{p_end}
{synopt:{cmd:r(model)}}{cmd:mu} or {cmd:tau}{p_end}
{synopt:{cmd:r(conclusion)}}written conclusion{p_end}
{synopt:{cmd:r(unitnames)}}unit labels{p_end}
{synopt:{cmd:r(depvar)}, {cmd:r(ivar)}, {cmd:r(tvar)}}variables{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}by unit: lags, T_i, t_a, p_sim, cv5_sim, t_adf, F_Dy, p_Dy, F_De,
p_De, F_AR, p_AR, cv5_adf{p_end}
{synopt:{cmd:r(cv)}}bootstrap 1%, 5% and 10% critical values of Z3{p_end}
{synopt:{cmd:r(boot)}}bootstrap Z3{p_end}


{marker references}{...}
{title:References}

{phang}
Breusch, T. S. and A. R. Pagan. 1980. The Lagrange multiplier test and its applications to
model specification in econometrics. {it:Review of Economic Studies} 47: 239-253.
{browse "https://doi.org/10.2307/2297111":doi:10.2307/2297111}.

{phang}
He, C. and R. Sandberg. 2006. Dickey-Fuller type of tests against nonlinear dynamic models.
{it:Oxford Bulletin of Economics and Statistics} 68: 835-861.
{browse "https://doi.org/10.1111/j.1468-0084.2006.00459.x":doi:10.1111/j.1468-0084.2006.00459.x}.

{phang}
Im, K. S., M. H. Pesaran and Y. Shin. 2003. Testing for unit roots in heterogeneous panels.
{it:Journal of Econometrics} 115: 53-74.
{browse "https://doi.org/10.1016/S0304-4076(03)00092-7":doi:10.1016/S0304-4076(03)00092-7}.

{phang}
Lin, C.-F. J. and T. Ter{c a:}svirta. 1994. Testing the constancy of regression parameters
against continuous structural change. {it:Journal of Econometrics} 62: 211-228.
{browse "https://doi.org/10.1016/0304-4076(94)90022-1":doi:10.1016/0304-4076(94)90022-1}.

{phang}
MacKinnon, J. G. 2010. Critical values for cointegration tests. Queen's Economics Department
Working Paper 1227.

{phang}
Ng, S. and P. Perron. 2001. Lag length selection and the construction of unit root tests with
good size and power. {it:Econometrica} 69: 1519-1554.
{browse "https://doi.org/10.1111/1468-0262.00256":doi:10.1111/1468-0262.00256}.

{phang}
Perron, P. and Z. Qu. 2007. A simple modification to improve the finite sample properties of
Ng and Perron's unit root tests. {it:Economics Letters} 94: 12-19.
{browse "https://doi.org/10.1016/j.econlet.2006.06.009":doi:10.1016/j.econlet.2006.06.009}.

{phang}
Pesaran, M. H. 2004. General diagnostic tests for cross section dependence in panels.
CESifo Working Paper 1229.

{phang}
Sandberg, R. 2016. Testing for unit roots in nonlinear heterogeneous panels with smoothly
changing trends: an application to Scandinavian unemployment rates. {it:Empirical Economics}
51: 1053-1083.
{browse "https://doi.org/10.1007/s00181-015-1043-7":doi:10.1007/s00181-015-1043-7}.

{phang}
Smith, L. V., S. Leybourne, T.-H. Kim and P. Newbold. 2004. More powerful panel data unit
root tests with an application to mean reversion in real exchange rates. {it:Journal of
Applied Econometrics} 19: 147-170.
{browse "https://doi.org/10.1002/jae.723":doi:10.1002/jae.723}.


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
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {bf:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
