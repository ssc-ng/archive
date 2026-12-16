{smcl}
{* *! version 1.0.0 02Dec2026}{...}
{title:Title}

{phang}
{bf:xtqregark} {hline 2} Quantile regression for panel data with serially and cross-sectionally correlated errors


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmdab:xtqregark}
{depvar}
[{indepvars}]
{ifin}
{cmd:,} {opt lag(#)} [{it:options}]


{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opt lag(#)}}set the order of the AR(k) error process{p_end}
{synopt:{opt q:uantile(#)}}estimate {it:#} quantile; default is {cmd:quantile(.5)}{p_end}
{synopt:{opt nocons:tant}}suppress constant term{p_end}
{synopt:{opt corc}}conditional (Cochrane-Orcutt-type) estimator of
{help xtqregark##T2018:Tian et al. (2018)}; default is Prais-Winsten-type{p_end}
{synopt:{opt bias:correct}}correct the small-sample bias of the AR coefficients{p_end}

{syntab:SE}
{synopt:{opt vce(vcetype)}}{it:vcetype} may be {cmd:pcse} (the default), {cmd:dk},
{cmd:iid}, or {cmd:bootstrap}[{cmd:,} {opt r:eps(#)} {opt seed(#)}]{p_end}
{synopt:{opt den:sity(method)}}density estimate in the panel-corrected
sandwiches: {cmd:powell} (the default), {cmd:gaussian}, or {cmd:sparsity}{p_end}
{synopt:{opt dkl:ag(#)}}maximum time lag for {cmd:vce(dk)}; default is {cmd:dklag(0)}{p_end}
{synopt:{opt dktr:uncate}}unweighted (truncated) lag terms for {cmd:vce(dk)}; default is Bartlett weights{p_end}
{synopt:{opt bw:idth(bwidth)}}bandwidth method for the density estimate: {cmd:hsheather}
(the default), {cmd:bofinger}, or {cmd:chamberlain}{p_end}

{syntab:Reporting}
{synopt:{opt l:evel(#)}}set confidence level; default is {cmd:level(95)}{p_end}
{synopt:{opt nol:og}}suppress the iteration log{p_end}
{synopt:{it:{help xtqregark##display_options:display_options}}}control
INCLUDE help shortdes-displayoptall

{syntab:Convergence}
{synopt:{opt start(ols|median)}}starting values; default is {cmd:start(ols)}{p_end}
{synopt:{opt from(matrix)}}user-supplied starting values{p_end}
{synopt:{opt tol:erance(#)}}convergence criterion; default is {cmd:tolerance(1e-8)}{p_end}
{synopt:{opt iter:ate(#)}}maximum iterations per stage; default is {cmd:iterate(10000)}{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}* {opt lag(#)} is required.{p_end}
{p 4 6 2}
You must {cmd:xtset} your data with both a panel and a time variable before
using {cmd:xtqregark}; see {helpb xtset}.{p_end}
{p 4 6 2}
{it:indepvars} may contain factor variables and time-series operators, including
within interactions; see {help fvvarlist} and {help tsvarlist}.{p_end}
{p 4 6 2}
{opt density()} may be specified only with {cmd:vce(pcse)} or {cmd:vce(dk)};
{opt dklag()} and {opt dktruncate} only with {cmd:vce(dk)}.{p_end}
{p 4 6 2}
{opt biascorrect} may not be combined with {cmd:vce(bootstrap)}, and
{cmd:vce(bootstrap)} requires balanced panels.{p_end}
{p 4 6 2}
Typing {cmd:xtqregark} without arguments replays the last estimation results.{p_end}



{marker postestimation}{...}
{title:Postestimation syntax}

{p 8 17 2}
{cmdab:predict} {dtype} {newvar} {ifin} [{cmd:,} {it:statistic}]

{synoptset 20 tabbed}{...}
{synopthdr:statistic}
{synoptline}
{synopt:{opt xb}}linear prediction x'b, {bf:without} the AR adjustment; the default{p_end}
{synopt:{opt q:uantile}}one-step-ahead conditional quantile of {it:depvar}, x_t'b + sum_j rho_j ({it:depvar}_t-j - x_t-j'b){p_end}
{synopt:{opt r:esiduals}}residuals, {it:depvar} - {opt xb}{p_end}
{synopt:{opt i:nnovations}}innovations, {it:depvar} - {opt quantile}{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
{opt xb} and {opt residuals} are available both in and out of sample. {opt quantile}
and {opt innovations} require lagged values and are computed only where the full
AR({it:k}) history is available within a contiguous time segment of a panel.
Examine the innovations of individual panels with {helpb ac}, for example
{cmd:ac eta if e(sample) & id == 1}.

{pstd}
{cmd:_cons} is the baseline level of the {it:tau}th quantile; {opt xb} and {opt residuals} use it,
whereas {opt quantile} and {opt innovations} use the structural intercept
{cmd:e(b0_struct)}, so that the one-step quantile is that of the fitted AR model.

{pstd}
{cmd:lincom}, {cmd:nlcom}, {cmd:test}, and {cmd:predictnl} use {cmd:e(V)}.



{marker description}{...}
{title:Description}

{pstd}
{cmd:xtqregark} fits linear quantile regression models to panel data whose errors
are serially correlated within panels and correlated across panels at the same time
point. It offers two ways of handling the serial correlation: (1) By default, a 
Prais-Winsten-type estimator is used (where the option {opt corc} requests
the conditional (Cochrane-Orcutt-type) estimator of
{help xtqregark##T2018:Tian et al. (2018)}), and (2) the heteroskedasticity- and
autocorrelation-consistent estimator of
{help xtqregark##DK1998:Driscoll and Kraay (1998)}.{p_end}



{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opt lag(#)} specifies the order of the AR(k) error process and must be a nonnegative
integer; {cmd:lag()} is required. {cmd:lag(0)} fits a quantile regression without an
AR error model by {helpb qreg}; with panel indicators, {cmd:lag(0) vce(dk)
density(gaussian)} is the estimator of
{help xtqregark##CGW2026:Chiang, Galvao, and Wei (2026)}, and adding {opt dklag(#)}
{opt dktruncate} gives its extension to serially correlated common shocks. With
{cmd:lag(0)}, {cmd:corc}, {cmd:biascorrect}, {cmd:from()}, and {cmd:vce(bootstrap)}
are not allowed, and {cmd:_cons} is the intercept of the quantile regression.

{phang}
{opt quantile(#)} specifies the quantile to be estimated and should be a number
between 0 and 1, exclusive. Numbers larger than 1 are interpreted as percentages.
The default value of 0.5 corresponds to the median.

{phang}
{opt noconstant} suppresses the constant term.

{phang}
{opt corc} requests the conditional (Cochrane-Orcutt-type) estimator of
{help xtqregark##T2018:Tian et al. (2018)}. The default Prais-Winsten-type estimator
estimates the level and trends of trending series considerably more precisely when
the errors are persistent.

{phang}
{opt biascorrect} corrects the AR coefficients for their small-sample bias,
re-estimates b with the corrected AR coefficients held fixed, adjusts the variance
matrix for the correction, and adjusts {cmd:_cons} for small-sample bias; see
{helpb qregark}.

{marker vce_notes}{...}
{dlgtab:SE}

{phang}
{opt vce(vcetype)} specifies the type of standard error reported. All types share
the same point estimates.

{phang2}
{cmd:vce(pcse)}, the default, estimates Omega = sum_i sum_j Sigma_ij G_i'G_j, where
G_i holds the score rows of panel i, the rows of panels i and j are matched on
time, and Sigma_ij is the average of psi_it psi_jt over the periods in which both
panels contribute. Like the original PCSE, it has no time-lag terms: the AR({it:k})
model removes the serial dependence within panels, and only the contemporaneous
dependence between panels remains to be estimated. With independent panels,
Sigma_ij is close to zero for i != j and Sigma_ii close to tau(1-tau), so that, with
{cmd:density(sparsity)}, {cmd:vce(pcse)} is close to {cmd:vce(iid)}.

{phang2}
{cmd:vce(dk)} estimates Omega = sum_t h_t h_t', where h_t is the sum of the scores of
all panels at period t. Unlike {cmd:vce(pcse)}, it does not assume that the
covariance of the scores between panels is constant over time. With {opt dklag(#)},
it adds lag terms up to lag {it:#}; this is the extension of
{help xtqregark##CGW2026:Chiang, Galvao, and Wei (2026, sec. 5)} to serially
correlated common shocks.

{phang2}
{cmd:vce(iid)} uses tau(1-tau) s^2 (G'G)^-1, the covariance of {helpb qregark}, with
no correction for dependence between panels; it reproduces {cmd:qregark}
exactly.

{phang2}
{cmd:vce(bootstrap} [{cmd:,} {opt reps(#)} {opt seed(#)}]{cmd:)} uses a residual
bootstrap that resamples time periods: in each replication, the innovations of all
panels at a randomly drawn period are used together, so that the dependence between
panels is preserved. The initial errors of each panel are held fixed. Panels must be
balanced. The default is {cmd:reps(500)}. Percentile confidence intervals are
stored in {cmd:e(ci_percentile)}.

{pmore}
With {cmd:vce(pcse)} and {cmd:vce(dk)}, test statistics are referred to the {it:t}
distribution with T - p degrees of freedom, where T is the number of time periods
and p the number of estimated coefficients (including the AR coefficients),
because both estimators rest on the variation of the scores over T periods.
Coefficients on indicators of single panels (panel fixed effects, such as
{cmd:i.}{it:panelvar}) are not counted in p, because they vary only between panels.
{cmd:vce(iid)} and {cmd:vce(bootstrap)} use the normal distribution.

{pmore}
The standard error of {cmd:_cons}, the baseline level of the {it:tau}th quantile,
combines the variance of the estimated slopes with the sampling variance of a
sample quantile of the fitted errors. With {cmd:vce(pcse)} and {cmd:vce(dk)}, the
latter is simulated from innovations resampled by time period, as in
{cmd:vce(bootstrap)}, so that it also reflects the dependence between panels; a
panel with no innovation at a drawn period receives a random draw of its own
innovations.

{phang}
{opt density(method)} specifies how the density of the errors at the {it:tau}th
quantile enters the bread H of the sandwich in {cmd:vce(pcse)} and {cmd:vce(dk)}.

{phang2}
{cmd:density(powell)}, the default, uses the kernel estimator of
{help xtqregark##P1991:Powell (1991)}, H = sum_r K_c(r_r) g_r g_r', with a uniform
kernel and bandwidth c = kappa[invnormal(tau+h) - invnormal(tau-h)], where kappa is
the smaller of the standard deviation and the interquartile range/1.34 of the
residuals and h the bandwidth of {opt bwidth()}
({help xtqregark##K2005:Koenker 2005}, sec. 3.4). Each observation contributes its
own local density, so the estimator remains valid when the spread of the errors
differs between panels.

{phang2}
{cmd:density(gaussian)} uses H = sum_r phi(r_r/c)/c g_r g_r', with a Gaussian kernel
and bandwidth c = 1.06 sd(r) T^(-1/5), where T is the number of time periods, as in
{help xtqregark##CGW2026:Chiang, Galvao, and Wei (2026)}.

{phang2}
{cmd:density(sparsity)} uses H = (G'G)/s, with the single sparsity s of
{cmd:vce(iid)}. It assumes that the density at the quantile is the same for all
panels.

{phang}
{opt dklag(#)} specifies the maximum time lag of {cmd:vce(dk)}. The default is
{cmd:dklag(0)}, which uses the contemporaneous period sums only. Positive values
add Bartlett-weighted lag terms (or unweighted terms with {opt dktruncate}). Lags at
or beyond the number of periods contribute nothing. Because the AR({it:k}) model
already accounts for serial dependence, positive values are best viewed as a
sensitivity analysis for serially correlated common shocks.

{phang}
{opt dktruncate} gives the lag terms of {cmd:vce(dk)} equal weight, as in
{help xtqregark##CGW2026:Chiang, Galvao, and Wei (2026)}. Because the unweighted
sum is not guaranteed to be positive semidefinite, its negative eigenvalues are
set to zero.

{phang}
{opt bwidth(bwidth)} specifies the bandwidth method used for the sparsity and for the
Powell bandwidth: {cmd:hsheather} (the default), {cmd:bofinger}, or
{cmd:chamberlain}; see {help qreg##qreg_bwidth:qreg}.

{dlgtab:Reporting}

{phang}
{opt level(#)}; see {helpb estimation options##level():[R] Estimation options}.

{phang}
{opt nolog} suppresses the iteration log and the bootstrap replication dots.

{marker display_options}{...}
INCLUDE help displayopts_list

{dlgtab:Convergence}

{phang}
{opt start(ols|median)} specifies the starting values: least-squares (the default)
or median regression estimates of b, with rho from an AR(k) regression of the
residuals.

{phang}
{opt from(matrix)} supplies starting values, in the order of {cmd:e(b)}; for
example, {cmd:from(e(b))} from a previous {cmd:xtqregark} fit.

{phang}
{opt tolerance(#)} specifies the convergence criterion for the maximum relative
change in the parameters. The default is {cmd:tolerance(1e-8)}.

{phang}
{opt iterate(#)} specifies the maximum number of iterations in each stage of the
algorithm. The default is {cmd:iterate(10000)}.



{marker examples}{...}
{title:Examples}

{pstd}Setup: 10 panels observed over 40 periods, intervention at period 21 in
panels 6-10, AR(1) errors, and a shock common to all panels{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 2026}{p_end}
{phang2}{cmd:. set obs 140}{p_end}
{phang2}{cmd:. gen t = _n - 100}{p_end}
{phang2}{cmd:. gen double c = rnormal()}{p_end}
{phang2}{cmd:. expand 10}{p_end}
{phang2}{cmd:. bysort t: gen id = _n}{p_end}
{phang2}{cmd:. gen double u = sqrt(.5)*c + sqrt(.5)*rnormal()}{p_end}
{phang2}{cmd:. xtset id t}{p_end}
{phang2}{cmd:. gen double e = u}{p_end}
{phang2}{cmd:. bysort id (t): replace e = .5*e[_n-1] + u if _n > 1}{p_end}
{phang2}{cmd:. keep if t >= 1}{p_end}
{phang2}{cmd:. gen _t = t - 1}{p_end}
{phang2}{cmd:. gen _z = id > 5}{p_end}
{phang2}{cmd:. gen _x = t >= 21}{p_end}
{phang2}{cmd:. gen _x_t = _x*(t - 21)}{p_end}
{phang2}{cmd:. gen double y = 50 + .2*_t - .1*_z*_x_t + e}{p_end}

{pstd}Median regression with AR(1) errors and panel-corrected standard errors
(multiple-group ITSA){p_end}
{phang2}{cmd:. xtqregark y c._t##i._z i._x##i._z c._x_t##i._z, lag(1)}{p_end}

{pstd}Driscoll-Kraay-type standard errors, and the covariance of {cmd:qregark}{p_end}
{phang2}{cmd:. xtqregark y c._t##i._z i._x##i._z c._x_t##i._z, lag(1) vce(dk)}{p_end}
{phang2}{cmd:. xtqregark y c._t##i._z i._x##i._z c._x_t##i._z, lag(1) vce(iid)}{p_end}

{pstd}Post-intervention trend of the median in the treated panels{p_end}
{phang2}{cmd:. xtqregark y c._t##i._z i._x##i._z c._x_t##i._z, lag(1)}{p_end}
{phang2}{cmd:. lincom _t + 1._z#c._t + _x_t + 1._z#c._x_t}{p_end}

{pstd}0.25 quantile, conditional estimator{p_end}
{phang2}{cmd:. xtqregark y c._t##i._z i._x##i._z c._x_t##i._z, lag(1) quantile(.25) corc}{p_end}

{pstd}Time-period bootstrap{p_end}
{phang2}{cmd:. xtqregark y c._t##i._z i._x##i._z c._x_t##i._z, lag(1) vce(bootstrap, reps(200) seed(1234))}{p_end}

{pstd}Innovations of one panel{p_end}
{phang2}{cmd:. xtqregark y c._t##i._z i._x##i._z c._x_t##i._z, lag(1)}{p_end}
{phang2}{cmd:. predict eta, innovations}{p_end}
{phang2}{cmd:. ac eta if e(sample) & id == 1, lags(12)}{p_end}



{marker stored_results}{...}
{title:Stored results}

{pstd}
{cmd:xtqregark} stores the following in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations (with {opt corc}, excludes the first
{it:k} observations of each segment){p_end}
{synopt:{cmd:e(N_g)}}number of panels{p_end}
{synopt:{cmd:e(T)}}number of time periods{p_end}
{synopt:{cmd:e(g_min)}}smallest panel size{p_end}
{synopt:{cmd:e(g_avg)}}average panel size{p_end}
{synopt:{cmd:e(g_max)}}largest panel size{p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom, T - p ({cmd:vce(pcse)} and {cmd:vce(dk)}){p_end}
{synopt:{cmd:e(N_fe)}}number of single-panel indicators not counted in p ({cmd:vce(pcse)} and {cmd:vce(dk)}){p_end}
{synopt:{cmd:e(q)}}quantile requested{p_end}
{synopt:{cmd:e(p_lag)}}order of the AR process fitted{p_end}
{synopt:{cmd:e(df_m)}}model degrees of freedom{p_end}
{synopt:{cmd:e(chi2)}}Wald chi-squared statistic for the non-constant regression coefficients{p_end}
{synopt:{cmd:e(p)}}p-value for Wald chi-squared{p_end}
{synopt:{cmd:e(ll)}}asymmetric Laplace working criterion (log likelihood for {opt corc}){p_end}
{synopt:{cmd:e(sigma)}}asymmetric Laplace scale{p_end}
{synopt:{cmd:e(sum_adev)}}sum of check-function deviations{p_end}
{synopt:{cmd:e(N_seg)}}number of segments{p_end}
{synopt:{cmd:e(ngaps)}}number of gaps in sample (includes panel changes){p_end}
{synopt:{cmd:e(iterations)}}total number of EM iterations{p_end}
{synopt:{cmd:e(converged)}}1 if converged, 0 otherwise{p_end}
{synopt:{cmd:e(tolerance)}}convergence tolerance used{p_end}
{synopt:{cmd:e(stationary)}}1 if all eigenvalues of the AR companion matrix lie inside the unit circle, 0 otherwise{p_end}
{synopt:{cmd:e(at_limit)}}1 if the largest modulus of the eigenvalues of the AR companion matrix (uncorrected) is at the limit of .995, 0 otherwise{p_end}
{synopt:{cmd:e(sparsity)}}sparsity estimate{p_end}
{synopt:{cmd:e(bwidth)}}bandwidth of the sparsity estimate{p_end}
{synopt:{cmd:e(kbwidth)}}kernel bandwidth c ({cmd:density(powell)} or {cmd:density(gaussian)}){p_end}
{synopt:{cmd:e(dklag)}}maximum lag ({cmd:vce(dk)}){p_end}
{synopt:{cmd:e(N_reps)}}number of bootstrap replications ({cmd:vce(bootstrap)}){p_end}
{synopt:{cmd:e(N_misreps)}}number of replications that did not converge ({cmd:vce(bootstrap)}){p_end}
{synopt:{cmd:e(biascorrect)}}1 if {opt biascorrect} was specified, 0 otherwise{p_end}
{synopt:{cmd:e(b0_struct)}}structural intercept (with a constant and {cmd:lag()} > 0){p_end}
{synopt:{cmd:e(b0_unadjusted)}}baseline level before the small-sample adjustment ({opt biascorrect}){p_end}
{synopt:{cmd:e(sum_rho)}}sum of the bias-corrected AR coefficients ({opt biascorrect}){p_end}
{synopt:{cmd:e(phi_bound)}}calibration bound for the sum of the AR coefficients ({opt biascorrect}){p_end}
{synopt:{cmd:e(capped)}}1 if the calibration bound or stationarity limit was reached, or no correction was made, 0 otherwise ({opt biascorrect}){p_end}
{synopt:{cmd:e(ac_res}{it:#}{cmd:)}}autocorrelation of the residuals at lag {it:#}{p_end}
{synopt:{cmd:e(ac_inn}{it:#}{cmd:)}}autocorrelation of the innovations at lag {it:#}{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtqregark}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(title)}}title in estimation output{p_end}
{synopt:{cmd:e(method)}}{cmd:pw} or {cmd:corc} ({cmd:lag()} > 0){p_end}
{synopt:{cmd:e(depvar)}}name of dependent variable{p_end}
{synopt:{cmd:e(panelvar)} / {cmd:e(ivar)}}name of panel variable{p_end}
{synopt:{cmd:e(timevar)} / {cmd:e(tvar)}}name of time variable{p_end}
{synopt:{cmd:e(noconstant)}}{cmd:noconstant}, if specified{p_end}
{synopt:{cmd:e(start)}}{cmd:ols}, {cmd:median}, or {cmd:from}{p_end}
{synopt:{cmd:e(vce)}}{cmd:pcse}, {cmd:dk}, {cmd:iid}, or {cmd:bootstrap}{p_end}
{synopt:{cmd:e(vcetype)}}title used to label Std. err.{p_end}
{synopt:{cmd:e(density)}}{cmd:powell}, {cmd:gaussian}, or {cmd:sparsity} ({cmd:vce(pcse)} and {cmd:vce(dk)}){p_end}
{synopt:{cmd:e(dkkernel)}}{cmd:bartlett} or {cmd:truncated} ({cmd:vce(dk)}){p_end}
{synopt:{cmd:e(bwmethod)}}bandwidth method of the density estimate{p_end}
{synopt:{cmd:e(properties)}}{cmd:b V}{p_end}
{synopt:{cmd:e(predict)}}{cmd:xtqregark_p}{p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}coefficient vector, with two equation blocks: the regression
(named after {it:depvar}) and {cmd:ar} (rho_1,...,rho_k){p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix of the estimators{p_end}
{synopt:{cmd:e(rho_uncorrected)}}AR coefficients before the bias correction ({opt biascorrect}){p_end}
{synopt:{cmd:e(ci_percentile)}}bootstrap percentile confidence intervals ({cmd:vce(bootstrap)}){p_end}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks estimation sample{p_end}



{marker references}{...}
{title:References}

{marker BK1995}{...}
{phang}
Beck, N., and J. N. Katz. 1995. What to do (and not to do) with time-series
cross-section data. {it:American Political Science Review} 89: 634-647.

{marker CGW2026}{...}
{phang}
Chiang, H. D., A. F. Galvao, and C.-M. Wei. 2026. Panel quantile regression with
common shocks. arXiv:2602.19201. {browse "https://arxiv.org/abs/2602.19201"}

{marker DK1998}{...}
{phang}
Driscoll, J. C., and A. C. Kraay. 1998. Consistent covariance matrix estimation
with spatially dependent panel data. {it:Review of Economics and Statistics}
80: 549-560.

{marker K2005}{...}
{phang}
Koenker, R. 2005. {it:Quantile Regression}. New York: Cambridge University Press.

{phang}
Linden, A. 2026. Quantile regression for panel data with higher-order autoregressive
errors: Estimation and panel-robust inference. Preprint {it:arXiv}
https://doi.org/10.48550/arXiv.2612.22660

{marker P1991}{...}
{phang}
Powell, J. L. 1991. Estimation of monotonic regression models under quantile
restrictions. In {it:Nonparametric and Semiparametric Methods in Econometrics and Statistics},
ed. W. A. Barnett, J. Powell, and G. Tauchen, 357-384. Cambridge: Cambridge
University Press.

{marker T2018}{...}
{phang}
Tian, Y., M. Tang, Y. Zang, and M. Tian. 2018. Quantile regression for linear
models with autoregressive errors using EM algorithm. {it:Computational Statistics}
33: 1605-1625.


{title:Author}

{pstd}
Ariel Linden{break}
Linden Consulting Group, LLC{break}
alinden@lindenconsulting.org{break}


{title:Citation of {cmd:xtqregark}}

{p 4 8 2}{cmd:xtqregark} is not an official Stata command. It is a free contribution
to the research community, like a paper. Please cite it as such: {p_end}

{p 4 8 2}
Linden, A. 2026. XTQREGARK: Stata module for quantile regression for panel data
with serially and cross-sectionally correlated errors. Statistical Software Components S460091, Boston College Department
of Economics.{p_end}


{title:Also see}

{psee}
Online: {helpb qreg}, {helpb xtpcse}, {helpb qregark} (if installed),
{helpb qreg_hac} (if installed), {helpb xtpraisk} (if installed),
{helpb xtbetark} (if installed), {helpb xtscc} (if installed){p_end}
