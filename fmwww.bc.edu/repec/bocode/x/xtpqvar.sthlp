{smcl}
{* *! version 1.3.0  20dec2026}{...}
{vieweralsosee "xtpqvar methods" "help xtpqvar_methods"}{...}
{vieweralsosee "xtpqvarplot" "help xtpqvarplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "qreg" "help qreg"}{...}
{vieweralsosee "qvar (SSC)" "net describe qvar, from(http://fmwww.bc.edu/RePEc/bocode/q)"}{...}
{vieweralsosee "xtpqcce (SSC)" "net describe xtpqcce, from(http://fmwww.bc.edu/RePEc/bocode/x)"}{...}
{vieweralsosee "xtpqcs (SSC)" "net describe xtpqcs, from(http://fmwww.bc.edu/RePEc/bocode/x)"}{...}
{viewerjumpto "Syntax" "xtpqvar##syntax"}{...}
{viewerjumpto "Description" "xtpqvar##description"}{...}
{viewerjumpto "Estimate" "xtpqvar##estimate"}{...}
{viewerjumpto "Impulse responses" "xtpqvar##irf"}{...}
{viewerjumpto "Forecasts and stress tests" "xtpqvar##forecast"}{...}
{viewerjumpto "Variance decomposition" "xtpqvar##fevd"}{...}
{viewerjumpto "Tests" "xtpqvar##test"}{...}
{viewerjumpto "Lag selection" "xtpqvar##lagselect"}{...}
{viewerjumpto "Heterogeneity" "xtpqvar##heterog"}{...}
{viewerjumpto "Interpreting the output" "xtpqvar##interpret"}{...}
{viewerjumpto "Remarks" "xtpqvar##remarks"}{...}
{viewerjumpto "Stored results" "xtpqvar##results"}{...}
{viewerjumpto "Examples" "xtpqvar##examples"}{...}
{viewerjumpto "References" "xtpqvar##references"}{...}
{viewerjumpto "Author" "xtpqvar##author"}{...}
{viewerjumpto "Also see" "xtpqvar##alsosee"}{...}
{title:Title}

{phang}
{bf:xtpqvar} {hline 2} Panel quantile vector autoregression: estimation,
quantile impulse responses, variance decompositions, forecasts and stress
tests, Granger and other tests, and heterogeneity analysis

{pstd}{it:Pages:} {bf:overview} {c |} {help xtpqvar_methods:methods} {c |} {help xtpqvarplot:graphs}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:xtpqvar} {cmd:estimate} {varlist} {ifin} [{cmd:,} {it:estimate_options}]

{p 8 16 2}
{cmd:xtpqvar} {cmd:irf} {cmd:,} {opt imp:ulse(varname)} [{it:irf_options}]

{p 8 16 2}
{cmd:xtpqvar} {cmd:fevd} [{cmd:,} {it:fevd_options}]

{p 8 16 2}
{cmd:xtpqvar} {cmd:forecast} [{cmd:,} {it:forecast_options}]

{p 8 16 2}
{cmd:xtpqvar} {cmd:test} {c -(}{cmd:cd}|{cmd:homogeneity}|{cmd:equality}|{cmd:granger}{c )-} [{cmd:,} {it:test_options}]

{p 8 16 2}
{cmd:xtpqvar} {cmd:lagselect} {varlist} {ifin} [{cmd:,} {opt max:lag(#)} {opt q:uantiles(numlist)} {opt ex:og(varlist)} {opt est:imator(name)}]

{p 8 16 2}
{cmd:xtpqvar} {cmd:heterog} {varlist} [{cmd:,} {opt r:esponse(varname)} {opt h:orizon(#)} {opt vce(vcetype)}]

{p 8 16 2}
{cmd:xtpqvar} {cmd:plot} [{it:types}] [{cmd:,} {it:options}] {space 4}(see {helpb xtpqvarplot})

{pstd}
The data must be {helpb xtset} with a panel and a time variable. The order of
{it:varlist} is the recursive ordering used by every Cholesky-type
identification. Time-series operators are allowed.


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtpqvar} estimates quantile vector autoregressions (QVARs) on panel data
and computes quantile impulse response functions (QIRFs). Each equation of the
VAR is a linear quantile regression of one variable on the lags of all
variables (reduced form), or also on the contemporaneous values of the
variables ordered before it (recursive, structural form of Chavleishvili and
Manganelli 2024).

{pstd}
Six panel estimators are offered:

{p2colset 8 20 22 2}{...}
{p2col:{bf:mg}}unit-by-unit QVARs averaged across units (mean group; Pesaran
and Smith 1995), as in the multi-country QVAR of Beutel et al. (2025). Default.{p_end}
{p2col:{bf:mdg}}unit-by-unit QVARs, cross-unit median (median group; Degasperi,
Hong and Ricco 2020), bootstrap over units.{p_end}
{p2col:{bf:cce}}unit-by-unit QVARs in which every equation is augmented
with the cross-section averages of all variables and their lags, then averaged
(quantile CCE mean group; Harding, Lamarche and Pesaran 2020, building on
Pesaran 2006 and Chudik and Pesaran 2015). Removes unobserved common factors
with heterogeneous loadings.{p_end}
{p2col:{bf:fe}}one pooled QVAR with unit fixed effects (Koenker 2004; Kato,
Galvao and Montes-Rojas 2012), optional split-panel jackknife bias correction
(Dhaene and Jochmans 2015) and common-shock robust inference {cmd:vce(cs)}
(Chiang, Galvao and Wei 2026).{p_end}
{p2col:{bf:twfe}}one pooled QVAR with unit and time fixed effects (Chiang,
Galvao, Wei and Wu 2026); the time effects absorb common shocks with equal
loadings. Optional split-panel jackknife over time and units.{p_end}
{p2col:{bf:ife}}one pooled QVAR with interactive effects (Chen, Shin and Zheng
2023): common factors are estimated by iterative principal components on the
mean model (Bai 2009; Moon and Weidner 2017), then each equation is a
quantile regression on the lags and unit-specific loadings on the factors.
Factors may affect y and the regressors with any loadings; the number of
factors is chosen by the criterion of Bai and Ng (2002) unless set.
Optional split-panel jackknife (their eq. 16). Balanced panels only.{p_end}
{p2colreset}{...}

{pstd}
The unit-by-unit estimators ({cmd:mg}, {cmd:mdg}, {cmd:cce}, and N = 1) can
fit each unit in three ways ({opt method()}):

{p2colset 8 20 22 2}{...}
{p2col:{bf:qr}}quantile regression, one quantile at a time. Default.{p_end}
{p2col:{bf:bayes}}Bayesian quantile regression: the Gibbs sampler of Kozumi
and Kobayashi (2011) with the Minnesota-type prior of the Bayesian structural
QVAR of Chavleishvili, Engle, Fahr, Kremer, Lund-Thomsen, Manganelli and
Schwaab (2026). Estimates are posterior means; with one unit the QIRF and
forecast bands are posterior percentiles.{p_end}
{p2col:{bf:sqvar}}non-crossing QVAR of Ando, Hoshino and Tsay (2026): every
coefficient is a monotone I-spline function of the quantile level on simplex
coordinates of the regressors, fitted jointly over a grid of quantile levels,
so that the fitted quantiles never cross inside the range of the data.{p_end}
{p2colreset}{...}

{pstd}
A single unit (N = 1) is allowed: {cmd:xtpqvar} then reproduces the
single-country QVAR of Chavleishvili and Manganelli (2024), with their joint
covariance across equations and quantiles and their delta-method QIRF bands.

{pstd}
QIRFs can be identified in five ways ({opt ident()}): the co-exceedance Cholesky
of Schüler (2020) used by Beutel et al. (2025); the short- and long-run
random-coefficient Cholesky of Chavleishvili and Manganelli (2024); the
OLS-VAR Cholesky shock of Montes-Rojas (2019); and the impact column of the
recursive QVAR. The formulas are in {help xtpqvar_methods:xtpqvar methods}.

{pstd}
{cmd:xtpqvar irf, lp} replaces the iterated propagation by local projections
(Jordà 2005; Montes-Rojas 2019, eqs. 7-8): one quantile regression per
horizon. {cmd:xtpqvar fevd} gives the pseudo forecast error variance
decomposition of Schüler (2020), and {cmd:xtpqvar test granger} tests quantile
Granger non-causality with Wald tests on the lag coefficients.

{pstd}
{cmd:xtpqvar forecast} gives the quantile forecasts of Chavleishvili and
Manganelli (2024): the path of the system when each equation sits at a chosen
quantile at each horizon. A {opt scenario()} matrix sets adverse quantiles for
the first horizons (a stress test), and {opt density} simulates the whole
forecast distribution from random quantile paths.


{marker estimate}{...}
{title:Options for xtpqvar estimate}

{synoptset 26 tabbed}{...}
{synopthdr:estimate_options}
{synoptline}
{synopt:{opt l:ags(#)}}number of lags p; default {cmd:1}{p_end}
{synopt:{opt q:uantiles(numlist)}}quantile levels in (0,1); default {cmd:0.1 0.5 0.9}{p_end}
{synopt:{opt est:imator(name)}}{cmd:mg} (default), {cmd:mdg}, {cmd:cce}, {cmd:fe}, {cmd:twfe} or {cmd:ife}{p_end}
{synopt:{opt meth:od(name)}}{cmd:qr} (default), {cmd:bayes} or {cmd:sqvar}; with {cmd:mg}, {cmd:mdg} or {cmd:cce}{p_end}
{synopt:{opt form(name)}}{cmd:reduced} (default) or {cmd:recursive}{p_end}
{synopt:{opt ex:og(varlist)}}exogenous regressors added to every equation{p_end}
{synopt:{opt biasc:orr(spj)}}split-panel jackknife bias correction; {cmd:estimator(fe)}, {cmd:(twfe)} or {cmd:(ife)}{p_end}
{synopt:{opt vce(cs)}}common-shock robust covariance (Chiang, Galvao and Wei 2026); {cmd:estimator(fe)} only{p_end}
{synopt:{opt vce(boot)}}random-weighted bootstrap of Galvao, Parker and Xiao (2024): {opt reps()} draws of unit weights exp(1), weighted FE-QR refitted on each; {cmd:estimator(fe)} without {opt biascorr()}{p_end}
{synopt:{opt crl:ags(#)}}lags of the cross-section averages under {cmd:cce}; default floor(T{c 94}(1/3)), T = mean usable periods{p_end}
{syntab:method(bayes)}
{synopt:{opt dr:aws(#)}}Gibbs iterations per equation and quantile; default {cmd:5000}{p_end}
{synopt:{opt burn(#)}}burn-in; default {cmd:2500}{p_end}
{synopt:{opt thin(#)}}keep every #th draw after burn-in; default {cmd:1}{p_end}
{synopt:{opt own:lag(#)}}prior mean of the own first lag; default {cmd:0} (use about 0.9 for levels){p_end}
{synopt:{opt pri:or(# # # #)}}prior tightness phi0 phi1 phi2 phi3; default {cmd:0.2 0.5 100000 1}{p_end}
{synopt:{opt loose}}hierarchical overall tightness lambda ~ IG(3, 6){p_end}
{syntab:method(sqvar)}
{synopt:{opt kn:ots(#)}}interior knots of the cubic I-splines; default {cmd:2} (H = knots + 4 = 6 basis functions){p_end}
{synopt:{opt sqg:rid(#)}}quantile levels l/(L+1), l = 1..L, in the composite loss; default {cmd:30}{p_end}
{syntab:estimator(ife)}
{synopt:{opt fac:tors(#)}}number of common factors in every equation; default: Bai-Ng (2002) criterion per equation{p_end}
{synopt:{opt rmax(#)}}largest number of factors searched; default {cmd:8}{p_end}
{syntab:other}
{synopt:{opt mint:ime(#)}}units with fewer usable periods are dropped; default max(10, 3k), k = regressors per equation{p_end}
{synopt:{opt reps(#)}}bootstrap replications for {cmd:mdg} and {cmd:vce(boot)}; default {cmd:200}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:c(level)}{p_end}
{synopt:{opt notab:le}}suppress the coefficient table{p_end}
{synoptline}

{pstd}
Unbalanced panels and gaps are allowed: a period enters a unit's regression
when the variable and all its lags are observed. Under {cmd:cce} the
cross-section averages at period t are the means over the units observed at t;
they are stored in {cmd:e(csa)} and rebuilt by {cmd:irf} and {cmd:test}, and
their coefficients are not reported.


{marker irf}{...}
{title:Options for xtpqvar irf}

{synoptset 26 tabbed}{...}
{synopthdr:irf_options}
{synoptline}
{synopt:{opt imp:ulse(varname)}}the variable that is shocked (required){p_end}
{synopt:{opt th:eta(numlist)}}quantile path: one quantile per variable, in the order of {it:varlist}{p_end}
{synopt:{opt q:uantile(#)}}same quantile for every variable when {opt theta()} is not given; default {cmd:0.5}{p_end}
{synopt:{opt hor:izon(#)}}last horizon H; default {cmd:16}{p_end}
{synopt:{opt id:ent(name)}}{cmd:coexceed} (default), {cmd:cm}, {cmd:cmlr}, {cmd:ols} or {cmd:recursive}{p_end}
{synopt:{opt shock:size(spec)}}{cmd:sd} (default: impact on the impulse variable = its standard deviation), {cmd:unit} (the identified shock itself) or a number{p_end}
{synopt:{opt cmg:rid(numlist)}}quantile grid of the random-coefficient representation ({cmd:cm}, {cmd:cmlr}); default 0.05(0.05)0.95{p_end}
{synopt:{opt agg:regate(name)}}{cmd:mean} or {cmd:median} across units; default follows the estimator{p_end}
{synopt:{opt dens:ity(name)}}f(0) in the co-exceedance matrix: {cmd:powell} (default) or {cmd:kernel}{p_end}
{synopt:{opt lp}}local-projection responses (Montes-Rojas 2019, eqs. 7-8); one unit, {cmd:mg}, {cmd:mdg}, {cmd:cce}{p_end}
{synopt:{opt unitb:ands}}also compute delta-method bands for every unit{p_end}
{synopt:{opt reps(#)}}bootstrap replications for median-group bands; default {cmd:500}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt step(#)}}step of the numerical derivatives; default {cmd:0.001}{p_end}
{synopt:{opt nob:ands}}no confidence bands{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt notab:le}}suppress the response table{p_end}
{synoptline}

{pstd}
{cmd:xtpqvar irf} re-estimates the equations it needs on {cmd:e(sample)} and
adds the responses to {cmd:e()}, so the estimates stay in memory for
{cmd:heterog} and {helpb xtpqvarplot}. The identifications {cmd:cm},
{cmd:cmlr} and {cmd:recursive} need the recursive form; they fit it
internally whatever {opt form()} was used for {cmd:estimate}.

{pstd}
{bf:Local projections.} With {opt lp}, the impact vector is identified as
without it (any {opt ident()}), and the response at horizon h >= 1 is
b_h(theta_k)' s, where b_h is the coefficient on y_t in the quantile
regression of y_(k,t+h) on y_t, ..., y_(t-p+1) and the exogenous terms, unit
by unit (Montes-Rojas 2019, eq. 7). The quantile of variable k is theta_k at
every horizon, but there is no quantile path: as Montes-Rojas notes (p. 745),
the intermediate periods are implicitly evaluated at mean-based values.
Montes-Rojas gives no inference for the local projections, so one unit gets
no bands; under {cmd:mg}, {cmd:mdg} and {cmd:cce} the unit responses are
aggregated, with group bands, exactly as the iterated responses. {opt lp} is
not available for the pooled estimators. The local projections are quantile
regressions whatever {opt method()} was used.

{pstd}
{cmd:vce(boot)} applies to {cmd:e(V)} only: {cmd:irf} and {cmd:forecast} keep
the analytic covariance, and {cmd:test equality} and the joint rows of
{cmd:test granger} are not available, because Galvao, Parker and Xiao (2024)
establish the bootstrap covariance for one quantile at a time.


{marker fevd}{...}
{title:Variance decomposition}

{p 8 16 2}
{cmd:xtpqvar} {cmd:fevd} [{cmd:,} {opt th:eta(numlist)} {opt q:uantile(#)} {opt hor:izon(#)}
{opt id:ent(name)} {opt cmg:rid(numlist)} {opt unit(#)} {opt dens:ity(name)}
{opt steps(numlist)} {opt seed(#)} {opt notab:le}]

{pstd}
The pseudo forecast error variance decomposition (PFEVD) of Schüler (2020):
the share of the h-step variance of variable k due to shock j is sum_(s<=h)
r_kj(s){c 94}2 / sum_m sum_(s<=h) r_km(s){c 94}2, where r_kj(s) is the QIRF to
the unnormalised orthogonal shock j: Schüler (2020) builds the PFEVD from the
unnormalised decomposition of the co-exceedance matrix, and the shares follow
the standard FEVD formula (Lütkepohl 2005, Sec. 2.3.3). It is "pseudo"
because the quantile path is held fixed. The decomposition belongs to one
system: one unit, or the pooled {cmd:fe}, {cmd:twfe} and {cmd:ife} systems.
After {cmd:mg}, {cmd:mdg} and {cmd:cce}, every unit's decomposition is stored
in {cmd:e(fevd_unit)} and the unit chosen with {opt unit(#)} (a value of the
panel variable; default the first unit) is shown; shares are not averaged
across units. {opt ident()} may be {cmd:coexceed}
(default), {cmd:cm}, {cmd:cmlr} or {cmd:ols}; {cmd:recursive} has no shock
covariance and is refused. {opt steps()} chooses the horizons shown (all are
stored). {cmd:fevd} runs {cmd:irf} once per shock, so {cmd:e(irf*)} afterwards
holds the responses to the last variable.


{marker forecast}{...}
{title:Options for xtpqvar forecast}

{synoptset 26 tabbed}{...}
{synopthdr:forecast_options}
{synoptline}
{synopt:{opt hor:izon(#)}}number of periods ahead H; default {cmd:8}{p_end}
{synopt:{opt th:eta(numlist)}}quantile of each equation, in the order of {it:varlist}, at every horizon not set by {opt scenario()}{p_end}
{synopt:{opt q:uantile(#)}}same quantile for every equation when {opt theta()} is not given; default {cmd:0.5}{p_end}
{synopt:{opt scen:ario(matname)}}stress scenario: a Stata matrix with one row per horizon and one column per variable, holding quantiles; its rows set horizons 1, 2, ...{p_end}
{synopt:{opt unit(#)}}the unit to forecast (a value of the panel variable); default the first unit{p_end}
{synopt:{opt orig:in(#)}}forecast origin (a value of the time variable in the estimation sample); default the unit's last period{p_end}
{synopt:{opt dens:ity}}also simulate the forecast distribution: at each horizon each equation draws its quantile uniformly on {opt fgrid()}{p_end}
{synopt:{opt reps(#)}}simulated paths for {opt density}; default {cmd:1000}{p_end}
{synopt:{opt fgr:id(numlist)}}quantile grid for {opt density}; default 0.025(0.025)0.975{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt nob:ands}}no delta-method band{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt notab:le}}suppress the forecast table{p_end}
{synoptline}

{pstd}
The forecast uses the coefficients of the chosen unit: its own QVAR under
{cmd:mg} and {cmd:mdg}, the common slopes and its own fixed effect under
{cmd:fe}. Under {cmd:cce} and {cmd:twfe} the forecast would need the future
common factors or time effects, so {cmd:forecast} is not available there.
Exogenous variables are held at their values at the origin. Only quantiles
estimated by {cmd:estimate} can be used in {opt theta()} and {opt scenario()};
{opt density} re-estimates on {opt fgrid()}.

{pstd}
Example of a six-quarter stress scenario with low growth (first variable) and
high financial stress (second variable), then median quantiles:{p_end}
{phang2}{cmd:. matrix S = J(6, 1, 0.1), J(6, 1, 0.9)}{p_end}
{phang2}{cmd:. xtpqvar forecast, scenario(S) horizon(10) unit(3)}{p_end}


{marker test}{...}
{title:Tests}

{phang}
{cmd:xtpqvar test cd} [{cmd:, scores}] {hline 1} Pesaran (2015) CD test on the
residuals of every equation and quantile, with pairwise overlapping periods in
unbalanced panels. With {opt scores}, the test is computed on the quantile
scores {it:tau} - 1(u < 0). Run it before trusting mean-group bands: they
assume independent units. After {cmd:cce}, the residuals of a small panel are
mechanically correlated (Juodis and Reese 2022) and the CD test is biased
towards negative values; test the {cmd:mg} residuals to decide whether CCE is
needed.

{phang}
{cmd:xtpqvar test homogeneity} {hline 1} Swamy-type test that the slopes of
each equation and quantile are equal across units. S = sum_i (b_i - b_w)'
V_i{c 94}-1 (b_i - b_w) with the Powell-kernel unit covariances V_i and the
precision-weighted b_w; S ~ chi2(k(N-1)), and Delta = (S - df)/sqrt(2 df) is
the standardised version for large N. Requires {cmd:mg}, {cmd:mdg} or
{cmd:cce} (slopes only; the cross-section averages are excluded).

{phang}
{cmd:xtpqvar test equality} [{cmd:, quantiles(}{it:#1 #2}{cmd:)}] {hline 1} Wald
test that the slope coefficients are equal at two quantiles, equation by
equation and jointly, using {cmd:e(V)}. Under the null the QVAR is a location
shift model and the QIRF does not depend on the quantile (Beutel et al. 2025,
Sec. 2.1.1). Default: the lowest and highest estimated quantiles.

{phang}
{cmd:xtpqvar test granger} [{cmd:, cause(}{it:varlist}{cmd:) effect(}{it:varlist}{cmd:)}]
{hline 1} quantile Granger non-causality from each {it:cause} to each
{it:effect} (default: every ordered pair). H0 for row c_e_q##: the p lags of c
have zero coefficients in the quantile equation of e at that quantile (the
Wald test of Koenker and Machado 1999, used for Granger causality in
quantiles by Chuang, Kuan and Lin 2009); row c_e_all tests all estimated
quantiles jointly. {bf:W} is the Wald statistic from {cmd:e(b)} and
{cmd:e(V)} of the estimator in memory (mean group, median group, pooled, or
the joint WKM covariance of one unit), W ~ chi2(df) under H0.


{marker lagselect}{...}
{title:Lag selection}

{pstd}
{cmd:xtpqvar lagselect} computes, for p = 1, ..., {opt maxlag()}, the quantile
BIC of Ando, Hoshino and Tsay (2026, eq. 3.2), summed over equations and
averaged over units (pooled for {cmd:estimator(fe)}; {cmd:cce} and {cmd:twfe}
are not supported, select p with {cmd:mg} or {cmd:fe}), on the common sample that
{opt maxlag()} allows. The selected order is marked and returned in
{cmd:r(lag)}.


{marker heterog}{...}
{title:Heterogeneity}

{pstd}
{cmd:xtpqvar heterog} {it:varlist} implements the second stage of Beutel et
al. (2025, Sec. 2.2): the cumulative unit QIRF of {opt response()} over
horizons 0 to {opt horizon()} is regressed on the unit means of {it:varlist}.
Run {cmd:xtpqvar irf} first. {cmd:e()} from {cmd:xtpqvar} is preserved; the
regression is returned in {cmd:r()} and also kept in {cmd:e(het_b)},
{cmd:e(het_V)} and {cmd:e(het_cum)} for {cmd:xtpqvarplot heterog}, which draws
the coefficients with 95% intervals next to the ranked unit responses.


{marker interpret}{...}
{title:Interpreting the output}

{pstd}
{bf:Coefficient table.} One block per equation, one column per quantile.
{cmd:_cons} is the intercept (absent under {cmd:fe} and {cmd:twfe}, where it
is absorbed by the fixed effects), {cmd:L}{it:#}{cmd:_}{it:x} the coefficient on lag {it:#} of
{it:x}, {cmd:c_}{it:x} the contemporaneous coefficient in the recursive form.
A coefficient that changes across columns means that the variable moves the
tails of the conditional distribution differently from its centre.

{pstd}
{bf:Response table.} Row {it:h} gives the response of each variable {it:h}
periods after the shock, at the quantile path in {opt theta()}. Under
{cmd:mg} the band is the mean-group band (s.d. across units / sqrt(N)); under
{cmd:mdg} it is a bootstrap-over-units band; for one unit, {cmd:fe} or {cmd:twfe}
it is the delta-method band of Chavleishvili and Manganelli (2024), built on
{cmd:e(V)} (so on the common-shock covariance after {cmd:vce(cs)}).

{pstd}
{bf:Forecast table.} Row {it:h} gives the forecast {it:h} periods after the
origin, the quantile of each equation at that horizon, and the delta-method
band. With {opt density}, a second table gives the 10th, 50th and 90th
percentiles of the simulated forecast distribution.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Which estimator.} With long time series per unit (T of 80 or more) and
heterogeneous dynamics, use {cmd:mg} or {cmd:mdg}; {cmd:mdg} resists outlying
units. When {cmd:test cd} rejects on the {cmd:mg} residuals, use {cmd:cce}.
With short T and the belief that slopes are common, use {cmd:fe}; the
fixed-effects QR estimator of a dynamic panel is biased of order 1/T, and
{cmd:biascorr(spj)} removes the leading term. Under common shocks, use
{cmd:twfe} (shocks that hit all units alike) or {cmd:fe} with {cmd:vce(cs)}
(shocks with any loadings; this corrects the standard errors, not the
estimates). {cmd:test homogeneity} helps choose between pooled and
unit-by-unit estimators.

{pstd}
{bf:Which identification.} {cmd:coexceed} follows the panel literature
(Beutel et al. 2025): the impact matrix changes with the quantile path, so a
shock has a different size in the tails. {cmd:cm} and {cmd:cmlr} fix the
structural shock independently of the quantile path and let the quantile
matter only through propagation; they reproduce Chavleishvili and Manganelli
(2024). {cmd:ols} uses the mean-VAR shock (Montes-Rojas 2019).
{cmd:recursive} uses the impact column of the recursive QVAR at the path
quantiles.

{pstd}
{bf:Quantile path.} {opt theta()} holds the quantile of each equation fixed
over all horizons, as in Beutel et al. (2025). {cmd:theta(0.5 0.1)} with
{it:varlist} {cmd:x y} studies the lower tail of {cmd:y} after a median shock
to {cmd:x}.

{pstd}
{bf:Cross-sectional dependence.} Mean-group and median-group bands treat units
as independent. If {cmd:xtpqvar test cd} rejects, use {cmd:cce}, {cmd:twfe}, or
{cmd:fe} with {cmd:vce(cs)}.

{pstd}
{bf:CCE and impulse responses.} Under {cmd:cce} the QIRF is built from the
unit's own lag coefficients; the cross-section averages are treated as
exogenous and enter the intercept at their sample means. The response is
therefore the response of one unit to its own shock, holding the common
factors fixed.

{pstd}
{bf:Bayesian QVAR.} {cmd:method(bayes)} runs, for every equation and quantile,
the Gibbs sampler of Kozumi and Kobayashi (2011) exactly as the BSQVAR code of
Chavleishvili et al. (2026): asymmetric Laplace likelihood, inverse-gamma(0.01,
0.01) scale, and a normal prior whose variances are (phi0 c / l{c 94}phi3 *
s_k/s_j){c 94}2 for lag l of variable j in equation k (c = 1 for the own first
lag, phi1 otherwise), (phi0 phi1 s_k/s_j){c 94}2 for contemporaneous terms and
(phi0 phi2){c 94}2 for the constant and exogenous terms; s_j is the residual
s.d. of a median autoregression of variable j. The default prior is loose on
deterministic terms and moderately tight on lags, so posterior means shrink
cross-variable lags towards zero; use {cmd:prior()} to change it. Check
convergence by rerunning with another {cmd:seed()} and more {cmd:draws()}.
With N > 1 the posterior means of the units are averaged as under {cmd:qr}.
QIRF and forecast bands for one unit use at most 1,000 evenly spaced kept
draws.

{pstd}
{bf:Non-crossing QVAR.} Ordinary quantile regressions are fitted one quantile
at a time and the fitted quantiles can cross: a 10% quantile above the 50%
quantile at some lag values. {cmd:method(sqvar)} rules this out on the box
spanned by the sample range of every regressor, at the cost of a smooth
(spline) quantile process. Standard errors (N = 1) are the sieve sandwich of
Ando, Hoshino and Tsay (2026, Theorem 4.3) mapped to the reported
coefficients; they ignore the nonnegativity constraints and are conservative
near binding constraints. The group-SCAD selection of their paper is not
implemented; choose the lag order with {cmd:lagselect}.

{pstd}
{bf:Interactive effects.} {cmd:estimator(ife)} allows factors that load
differently on each unit and are correlated with the lags (the case where
one-way and two-way fixed effects are biased). The quantile step is the exact
(unsmoothed) quantile regression; Chen, Shin and Zheng (2023) smooth the check
function only to derive the theory, and the two are asymptotically equivalent.
Standard errors follow their eq. (15) with the Powell kernel and the
Hall-Sheather bandwidth (their footnote 7 allows any kernel here). The
factors are estimated from the mean model, so factors that move only the
tails are not captured (see Ando and Bai 2020 for a joint estimator).

{pstd}
{bf:Computation.} Every quantile regression is solved by the Frisch-Newton
interior point algorithm (the algorithm of Koenker's {cmd:rq.fit.fnb} and the
Chavleishvili-Manganelli code). Delta-method bands differentiate the whole
response numerically with respect to every coefficient on the grid, which is
the slow step for one unit with {cmd:cm} or {cmd:cmlr}.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtpqvar estimate} stores in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}observations{p_end}
{synopt:{cmd:e(N_g)}}units{p_end}
{synopt:{cmd:e(K)}}variables{p_end}
{synopt:{cmd:e(lags)}}lags{p_end}
{synopt:{cmd:e(nq)}}quantiles{p_end}
{synopt:{cmd:e(Tmin)}, {cmd:e(Tbar)}, {cmd:e(Tmax)}}usable periods per unit{p_end}
{synopt:{cmd:e(ndropobs)}}observations of units dropped by {opt mintime()}{p_end}
{synopt:{cmd:e(ncsa)}}cross-section average terms per equation (0 unless {cmd:cce}){p_end}
{synopt:{cmd:e(crlags)}}lags of the cross-section averages ({cmd:cce}){p_end}
{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtpqvar}{p_end}
{synopt:{cmd:e(depvars)}}variables, in order{p_end}
{synopt:{cmd:e(estimator)}}{cmd:mg}, {cmd:mdg}, {cmd:cce}, {cmd:fe}, {cmd:twfe} or {cmd:ife}{p_end}
{synopt:{cmd:e(method)}}{cmd:qr}, {cmd:bayes} or {cmd:sqvar}{p_end}
{synopt:{cmd:e(mset)}}method settings (draws burn thin ownlag phi0-3 loose; or knots L){p_end}
{synopt:{cmd:e(factors)}}number of factors per equation ({cmd:ife}){p_end}
{synopt:{cmd:e(vce)}}{cmd:cs} after {cmd:vce(cs)}, empty otherwise{p_end}
{synopt:{cmd:e(biascorr)}}{cmd:spj} or empty{p_end}
{synopt:{cmd:e(form)}}{cmd:reduced} or {cmd:recursive}{p_end}
{synopt:{cmd:e(quantiles)}}quantile levels{p_end}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficients and covariance; equations named {it:var}{cmd:_q}{it:##}{p_end}
{synopt:{cmd:e(b_unit)}}unit coefficients, one row per unit ({cmd:mg}, {cmd:mdg}){p_end}
{synopt:{cmd:e(units)}, {cmd:e(T_unit)}}unit identifiers and usable periods{p_end}
{synopt:{cmd:e(alpha)}}unit effects ({cmd:fe}, {cmd:twfe}); constant plus loadings times mean factors ({cmd:ife}){p_end}
{synopt:{cmd:e(csa)}}cross-section averages by period: time, then one column per variable ({cmd:cce}){p_end}

{pstd}{cmd:xtpqvar irf} adds:

{synopt:{cmd:e(irf)}}(H+1) x K responses{p_end}
{synopt:{cmd:e(irf_lo)}, {cmd:e(irf_hi)}}confidence band{p_end}
{synopt:{cmd:e(irf_dlo)}, {cmd:e(irf_dhi)}}{c 177}1 s.d. dispersion across units{p_end}
{synopt:{cmd:e(irf_unit)}}unit responses, N x K(H+1), variable outer and horizon inner{p_end}
{synopt:{cmd:e(irf_unitse)}}their delta-method standard errors (when computed){p_end}
{synopt:{cmd:e(irf_impulse)}, {cmd:e(irf_theta)}, {cmd:e(irf_ident)}}shock, quantile path, identification{p_end}
{synopt:{cmd:e(irf_lp)}}1 after {opt lp}{p_end}

{pstd}{cmd:xtpqvar fevd} adds:

{synopt:{cmd:e(fevd)}}K(H+1) x K shares of the system shown: row {it:var}:h{it:#}, column = shock{p_end}
{synopt:{cmd:e(fevd_unit)}}every unit's shares, N x K(H+1)K (rows of its {cmd:e(fevd)} side by side){p_end}
{synopt:{cmd:e(fevd_unitid)}}the unit shown (unit-by-unit estimators){p_end}
{synopt:{cmd:e(fevd_H)}, {cmd:e(fevd_ident)}, {cmd:e(fevd_theta)}}settings{p_end}

{pstd}{cmd:xtpqvar heterog} adds {cmd:e(het_b)}, {cmd:e(het_V)}, {cmd:e(het_cum)}
(unit, cumulative response), {cmd:e(het_N)}, {cmd:e(het_r2)}, {cmd:e(het_h)}, {cmd:e(het_df_r)},
{cmd:e(het_response)} and {cmd:e(het_vars)}.

{pstd}{cmd:xtpqvar forecast} adds:

{synopt:{cmd:e(fc)}}(H+1) x K forecasts; row 1 is the origin{p_end}
{synopt:{cmd:e(fc_lo)}, {cmd:e(fc_hi)}}delta-method band{p_end}
{synopt:{cmd:e(fc_pct)}}with {opt density}: percentiles 5, 10, 25, 50, 75, 90, 95 of each variable{p_end}
{synopt:{cmd:e(fc_unit)}}the same quantile path for every unit, N x K(H+1){p_end}
{synopt:{cmd:e(fc_path)}}H x K quantiles used at each horizon{p_end}
{synopt:{cmd:e(fc_H)}, {cmd:e(fc_unitid)}, {cmd:e(fc_origin)}, {cmd:e(fc_nscen)}}horizon, unit, origin, scenario length{p_end}

{pstd}{cmd:xtpqvar test} returns {cmd:r(table)}; {cmd:lagselect} returns
{cmd:r(bic)} and {cmd:r(lag)}; {cmd:heterog} returns {cmd:r(b)}, {cmd:r(V)},
{cmd:r(N)} and {cmd:r(r2)}.


{marker examples}{...}
{title:Examples}

{pstd}A full worked session with a simulated panel is in
{cmd:xtpqvar_example.do} ({cmd:net get xtpqvar}).{p_end}

{phang2}{cmd:. xtset country quarter}{p_end}
{phang2}{cmd:. xtpqvar lagselect ebp gdp, maxlag(4)}{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(2) quantiles(0.1 0.5 0.9)}{p_end}
{phang2}{cmd:. xtpqvar test cd}{p_end}
{phang2}{cmd:. xtpqvar test homogeneity}{p_end}
{phang2}{cmd:. xtpqvar test equality, quantiles(0.1 0.9)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ebp) theta(0.5 0.1) horizon(12)}{p_end}
{phang2}{cmd:. xtpqvarplot irf, response(gdp)}{p_end}
{phang2}{cmd:. xtpqvar heterog leverage openness, response(gdp) horizon(3)}{p_end}

{pstd}Median group, structural identification of Chavleishvili-Manganelli:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(2) estimator(mdg) form(recursive) reps(500) seed(1)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ebp) theta(0.5 0.1) ident(cm) seed(2)}{p_end}

{pstd}Pooled fixed effects with split-panel jackknife:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) estimator(fe) biascorr(spj)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ebp) theta(0.5 0.1)}{p_end}

{pstd}Common factors (quantile CCE mean group):{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) estimator(cce) crlags(2)}{p_end}
{phang2}{cmd:. xtpqvar test homogeneity}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ebp) theta(0.5 0.1)}{p_end}

{pstd}Common shocks: two-way fixed effects, or common-shock robust standard errors:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) estimator(twfe) biascorr(spj) seed(1)}{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) estimator(fe) vce(cs)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ebp) theta(0.5 0.1)}{p_end}

{pstd}Granger causality in quantiles, variance decomposition, local projections:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(2) quantiles(0.1 0.5 0.9)}{p_end}
{phang2}{cmd:. xtpqvar test granger, cause(ebp) effect(gdp)}{p_end}
{phang2}{cmd:. xtpqvar fevd, theta(0.5 0.1) horizon(12) unit(3)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ebp) theta(0.5 0.1) horizon(12) lp}{p_end}
{phang2}{cmd:. xtpqvar heterog leverage openness, response(gdp) horizon(3)}{p_end}
{phang2}{cmd:. xtpqvarplot heterog}{p_end}

{pstd}Pooled FE with the random-weighted bootstrap:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) estimator(fe) vce(boot) reps(999) seed(1)}{p_end}

{pstd}Forecast and stress test for country 3:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) quantiles(0.1 0.5 0.9)}{p_end}
{phang2}{cmd:. xtpqvar forecast, unit(3) horizon(8) density seed(1)}{p_end}
{phang2}{cmd:. matrix S = J(4, 1, 0.9), J(4, 1, 0.1)}{p_end}
{phang2}{cmd:. xtpqvar forecast, unit(3) horizon(8) scenario(S)}{p_end}
{phang2}{cmd:. xtpqvarplot fan}{p_end}

{pstd}Interactive effects, number of factors by the Bai-Ng criterion, jackknife:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) estimator(ife) biascorr(spj)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ebp) theta(0.5 0.1)}{p_end}

{pstd}Bayesian mean group, and a Bayesian structural QVAR for one country:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(2) method(bayes) draws(5000) burn(2500) seed(1)}{p_end}
{phang2}{cmd:. xtpqvar estimate ip ciss if country == 1, lags(2) form(recursive) method(bayes) seed(1)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ciss) theta(0.1 0.5) ident(cm)}{p_end}

{pstd}Non-crossing QVAR:{p_end}
{phang2}{cmd:. xtpqvar estimate ebp gdp, lags(1) quantiles(0.05(0.05)0.95) method(sqvar)}{p_end}
{phang2}{cmd:. xtpqvar forecast, unit(3) horizon(8) density seed(1)}{p_end}

{pstd}One country (Chavleishvili-Manganelli 2024):{p_end}
{phang2}{cmd:. xtpqvar estimate ip ciss if country == 1, quantiles(0.05(0.05)0.95) form(recursive)}{p_end}
{phang2}{cmd:. xtpqvar irf, impulse(ciss) theta(0.1 0.5) ident(cm) shocksize(unit) horizon(29)}{p_end}


{marker references}{...}
{title:References}

{phang}Ando, T., T. Hoshino and R. S. Tsay. 2026. Quantile vector
autoregression without crossing. arXiv:2601.04663.{p_end}
{phang}Ando, T. and J. Bai. 2020. Quantile co-movement in financial markets: A
panel quantile model with unobserved heterogeneity. {it:Journal of the American
Statistical Association} 115: 266-279.
{browse "https://doi.org/10.1080/01621459.2018.1543598":doi:10.1080/01621459.2018.1543598}.{p_end}
{phang}Bai, J. 2009. Panel data models with interactive fixed effects.
{it:Econometrica} 77: 1229-1279.
{browse "https://doi.org/10.3982/ECTA6135":doi:10.3982/ECTA6135}.{p_end}
{phang}Bai, J. and S. Ng. 2002. Determining the number of factors in
approximate factor models. {it:Econometrica} 70: 191-221.
{browse "https://doi.org/10.1111/1468-0262.00273":doi:10.1111/1468-0262.00273}.{p_end}
{phang}Beutel, J., L. Emter, N. Metiu, E. Prieto and Y. S. Schüler. 2025. The
global financial cycle and macroeconomic tail risks. {it:Journal of
International Money and Finance} 156: 103342.
{browse "https://doi.org/10.1016/j.jimonfin.2025.103342":doi:10.1016/j.jimonfin.2025.103342}.{p_end}
{phang}Chavleishvili, S. and S. Manganelli. 2024. Forecasting and stress
testing with quantile vector autoregression. {it:Journal of Applied
Econometrics} 39: 66-85.
{browse "https://doi.org/10.1002/jae.3009":doi:10.1002/jae.3009}.{p_end}
{phang}Chavleishvili, S., R. F. Engle, S. Fahr, M. Kremer, F. Lund-Thomsen,
S. Manganelli and B. Schwaab. 2026. Macro-prudential policy under asymmetric
risks: A Bayesian structural quantile VAR approach. {it:Journal of
Econometrics} 256: 106230.
{browse "https://doi.org/10.1016/j.jeconom.2026.106230":doi:10.1016/j.jeconom.2026.106230}.{p_end}
{phang}Chen, J., Y. Shin and C. Zheng. 2023. Dynamic quantile panel data
models with interactive effects. University of Reading, Department of
Economics Discussion Paper 2023-06.{p_end}
{phang}Chiang, H. D., A. F. Galvao and C.-M. Wei. 2026. Panel quantile
regression with common shocks. arXiv:2602.19201.{p_end}
{phang}Chiang, H. D., A. F. Galvao, C.-M. Wei and W. B. Wu. 2026. Two-way
fixed-effects panel quantile regression. arXiv:2611.35144.{p_end}
{phang}Chuang, C.-C., C.-M. Kuan and H.-Y. Lin. 2009. Causality in quantiles
and dynamic stock return-volume relations. {it:Journal of Banking and
Finance} 33: 1351-1360.
{browse "https://doi.org/10.1016/j.jbankfin.2009.02.013":doi:10.1016/j.jbankfin.2009.02.013}.{p_end}
{phang}Chudik, A. and M. H. Pesaran. 2015. Common correlated effects estimation
of heterogeneous dynamic panel data models with weakly exogenous regressors.
{it:Journal of Econometrics} 188: 393-420.
{browse "https://doi.org/10.1016/j.jeconom.2015.03.007":doi:10.1016/j.jeconom.2015.03.007}.{p_end}
{phang}Degasperi, R., S. S. Hong and G. Ricco. 2020. The global transmission of
U.S. monetary policy. CEPR Discussion Paper 14533.{p_end}
{phang}Dhaene, G. and K. Jochmans. 2015. Split-panel jackknife estimation of
fixed-effect models. {it:Review of Economic Studies} 82: 991-1030.
{browse "https://doi.org/10.1093/restud/rdv007":doi:10.1093/restud/rdv007}.{p_end}
{phang}Galvao, A. F., T. Parker and Z. Xiao. 2024. Bootstrap inference for
panel data quantile regression. {it:Journal of Business and Economic
Statistics} 42: 628-639.
{browse "https://doi.org/10.1080/07350015.2023.2210189":doi:10.1080/07350015.2023.2210189}.{p_end}
{phang}Harding, M., C. Lamarche and M. H. Pesaran. 2020. Common correlated
effects estimation of heterogeneous dynamic panel quantile regression models.
{it:Journal of Applied Econometrics} 35: 294-314.
{browse "https://doi.org/10.1002/jae.2753":doi:10.1002/jae.2753}.{p_end}
{phang}Jordà, Ò. 2005. Estimation and inference of impulse responses by
local projections. {it:American Economic Review} 95: 161-182.
{browse "https://doi.org/10.1257/0002828053828518":doi:10.1257/0002828053828518}.{p_end}
{phang}Juodis, A. and S. Reese. 2022. The incidental parameters problem in
testing for remaining cross-section correlation. {it:Journal of Business and
Economic Statistics} 40: 1191-1203.
{browse "https://doi.org/10.1080/07350015.2021.1906687":doi:10.1080/07350015.2021.1906687}.{p_end}
{phang}Kato, K., A. F. Galvao and G. V. Montes-Rojas. 2012. Asymptotics for
panel quantile regression models with individual effects. {it:Journal of
Econometrics} 170: 76-91.
{browse "https://doi.org/10.1016/j.jeconom.2012.02.007":doi:10.1016/j.jeconom.2012.02.007}.{p_end}
{phang}Koenker, R. and J. A. F. Machado. 1999. Goodness of fit and related
inference processes for quantile regression. {it:Journal of the American
Statistical Association} 94: 1296-1310.
{browse "https://doi.org/10.1080/01621459.1999.10473882":doi:10.1080/01621459.1999.10473882}.{p_end}
{phang}Koenker, R. and P. Ng. 2005. A Frisch-Newton algorithm for sparse
quantile regression. {it:Acta Mathematicae Applicatae Sinica} 21: 225-236.
{browse "https://doi.org/10.1007/s10255-005-0231-1":doi:10.1007/s10255-005-0231-1}.{p_end}
{phang}Koenker, R. 2004. Quantile regression for longitudinal data.
{it:Journal of Multivariate Analysis} 91: 74-89.
{browse "https://doi.org/10.1016/j.jmva.2004.05.006":doi:10.1016/j.jmva.2004.05.006}.{p_end}
{phang}Kozumi, H. and G. Kobayashi. 2011. Gibbs sampling methods for Bayesian
quantile regression. {it:Journal of Statistical Computation and Simulation}
81: 1565-1578.
{browse "https://doi.org/10.1080/00949655.2010.496117":doi:10.1080/00949655.2010.496117}.{p_end}
{phang}Lütkepohl, H. 2005. {it:New Introduction to Multiple Time Series
Analysis}. Berlin: Springer.
{browse "https://doi.org/10.1007/978-3-540-27752-1":doi:10.1007/978-3-540-27752-1}.{p_end}
{phang}Montes-Rojas, G. 2019. Multivariate quantile impulse response functions.
{it:Journal of Time Series Analysis} 40: 739-752.
{browse "https://doi.org/10.1111/jtsa.12452":doi:10.1111/jtsa.12452}.{p_end}
{phang}Moon, H. R. and M. Weidner. 2017. Dynamic linear panel regression models
with interactive fixed effects. {it:Econometric Theory} 33: 158-195.
{browse "https://doi.org/10.1017/S0266466615000328":doi:10.1017/S0266466615000328}.{p_end}
{phang}Pesaran, M. H. 2006. Estimation and inference in large heterogeneous
panels with a multifactor error structure. {it:Econometrica} 74: 967-1012.
{browse "https://doi.org/10.1111/j.1468-0262.2006.00692.x":doi:10.1111/j.1468-0262.2006.00692.x}.{p_end}
{phang}Pesaran, M. H. 2015. Testing weak cross-sectional dependence in large
panels. {it:Econometric Reviews} 34: 1089-1117.
{browse "https://doi.org/10.1080/07474938.2014.956623":doi:10.1080/07474938.2014.956623}.{p_end}
{phang}Pesaran, M. H. and R. Smith. 1995. Estimating long-run relationships
from dynamic heterogeneous panels. {it:Journal of Econometrics} 68: 79-113.
{browse "https://doi.org/10.1016/0304-4076(94)01644-F":doi:10.1016/0304-4076(94)01644-F}.{p_end}
{phang}Schüler, Y. S. 2020. The impact of uncertainty and certainty shocks.
Deutsche Bundesbank Discussion Paper 14/2020.{p_end}
{phang}White, H., T.-H. Kim and S. Manganelli. 2015. VAR for VaR: Measuring
tail dependence using multivariate regression quantiles. {it:Journal of
Econometrics} 187: 169-188.
{browse "https://doi.org/10.1016/j.jeconom.2015.02.004":doi:10.1016/j.jeconom.2015.02.004}.{p_end}


{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}Package: {help xtpqvar_methods:xtpqvar methods}, {helpb xtpqvarplot}{p_end}
{psee}Stata: {helpb qreg}, {helpb xtset}, {helpb var}{p_end}
{psee}SSC: {cmd:qvar}, {cmd:xtpqcce}, {cmd:xtpqcs}, {cmd:xttwfeqr}{p_end}
