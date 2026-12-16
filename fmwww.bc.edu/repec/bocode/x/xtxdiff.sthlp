{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtxdiff methods" "help xtxdiff_methods"}{...}
{vieweralsosee "xtxdiffselect" "help xtxdiffselect"}{...}
{vieweralsosee "xdiffar" "help xdiffar"}{...}
{vieweralsosee "xtxdiffplot" "help xtxdiffplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{vieweralsosee "[XT] xtabond" "help xtabond"}{...}
{vieweralsosee "[XT] xtunitroot" "help xtunitroot"}{...}
{viewerjumpto "Syntax" "xtxdiff##syntax"}{...}
{viewerjumpto "Description" "xtxdiff##description"}{...}
{viewerjumpto "The package" "xtxdiff##package"}{...}
{viewerjumpto "Options" "xtxdiff##options"}{...}
{viewerjumpto "Interpreting the output" "xtxdiff##output"}{...}
{viewerjumpto "Remarks" "xtxdiff##remarks"}{...}
{viewerjumpto "Stored results" "xtxdiff##results"}{...}
{viewerjumpto "Examples" "xtxdiff##examples"}{...}
{viewerjumpto "Validation" "xtxdiff##validation"}{...}
{viewerjumpto "References" "xtxdiff##references"}{...}
{viewerjumpto "Author" "xtxdiff##author"}{...}
{viewerjumpto "Also see" "xtxdiff##alsosee"}{...}
{title:Title}

{phang}
{bf:xtxdiff} {hline 2} X-differencing and the panel fully aggregated estimator (PFAE) of a dynamic
panel AR(p) with fixed effects, and the two-step estimator of a panel regression with AR(p) errors

{pstd}{it:Pages:} {bf:xtxdiff} {c |} {help xtxdiff_methods:methods} {c |} {help xtxdiffselect}
{c |} {help xdiffar} {c |} {help xtxdiffplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{pstd}Panel AR(p) with fixed effects (Han, Phillips & Sul 2014)

{p 8 15 2}
{cmd:xtxdiff} {depvar} {ifin} [{cmd:,} {opt l:ags(#)} {opt wp} {opt plus} {opt tdem:ean}
{opt norm:al} {opt l:evel(#)} {opt notab:le}]

{pstd}Regression with AR(p) errors and fixed effects (Greenaway-McGrevy, Han & Sul 2014)

{p 8 15 2}
{cmd:xtxdiff} {depvar} {indepvars} {ifin} [{cmd:,} {opt l:ags(#)} {opt met:hod(co|fgls)}
{opt vce(conventional|robust)} {opt iter:ate(#)} {opt tol:erance(#)} {opt wp} {opt tdem:ean}
{opt norm:al} {opt l:evel(#)} {opt notab:le}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt l:ags(#)}}order p of the autoregression; default {cmd:lags(1)}{p_end}
{synopt:{opt wp}}stack the pairs as in the 2010 working paper (t >= 2p+2, s <= t-2p-1) instead of the
published stacking (t >= p+2, s <= t-p-1){p_end}
{synopt:{opt plus}}also report the PFAE+ of eq. (24), designed for rho = 1 (AR(1) without regressors){p_end}
{synopt:{opt tdem:ean}}remove common time effects by subtracting the cross-section mean at each period{p_end}
{syntab:Regression with AR errors}
{synopt:{opt met:hod(co|fgls)}}third step: Cochrane-Orcutt LSDV ({cmd:co}, default) or first-difference
FGLS ({cmd:fgls}){p_end}
{synopt:{opt vce(conventional|robust)}}variance of beta: conventional (default, as in the paper) or
clustered by unit{p_end}
{synopt:{opt iter:ate(#)}}repeat steps 1-3 using the step-3 beta; default {cmd:iterate(1)} (the two-step
estimator){p_end}
{synopt:{opt tol:erance(#)}}convergence tolerance on max|beta change| when {cmd:iterate()} > 1; default 1e-8{p_end}
{syntab:Inference and reporting}
{synopt:{opt norm:al}}normal critical values instead of t(n-1){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt notab:le}}suppress the results table{p_end}
{synoptline}
{p 4 6 2}
The data must be {cmd:xtset} with a panel and a time variable. Unbalanced panels and panels with gaps are
allowed: a pair enters only when every value it needs is observed. {depvar} and {indepvars} may not
contain time-series operators applied to {depvar}; lags of {depvar} are built from {opt lags()}.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtxdiff} estimates the autoregressive coefficients of a dynamic panel with fixed effects by
{it:X-differencing} (Han, Phillips & Sul 2014). For a panel AR(p)

{p 12 12 2}
y_it = alpha_i + rho_1 y_i,t-1 + ... + rho_p y_i,t-p + e_it

{pstd}
the fixed effect is removed by differencing the equation at time t with the equation at an earlier time
s written {it:backward}, giving for every pair s < t

{p 12 12 2}
y_it - y_is = sum_k rho_k (y_i,t-k - y_i,s+k) + (e_it - e*_is)

{pstd}
in which the regressors (y_i,t-k - y_i,s+k) are uncorrelated with the error when s <= t-p-1. Each pair
(t, s) gives an unbiased estimating equation; the panel fully aggregated estimator (PFAE, eq. 15) pools
every admissible pair by least squares. The PFAE has no incidental-parameter bias, needs no instruments,
and has a Gaussian limit that holds {it:uniformly} for stationary panels, panels with a unit root, and
panels in between; its convergence rate is sqrt(nT). It is the panel counterpart of the time-series
differencing estimator of Han, Phillips & Sul (2011), implemented in {helpb xdiffar}.

{pstd}
Standard errors are the cluster-robust sandwich of eq. (19), clustered by unit, and tests use t(n-1)
critical values (Section 5.III, following Hansen 2007), which are reliable with a moderate number of units
and any T. The table also gives the long-run coefficient sum rho = rho_1 + ... + rho_p with a one-sided
test of H0: sum rho = 1 (a panel unit root) against sum rho < 1. Because the PFAE limit is uniform in rho,
this t test has a standard t(n-1) or N(0,1) null distribution, unlike the Dickey-Fuller type tests.

{pstd}
With {indepvars}, {cmd:xtxdiff} fits the regression with fixed effects and AR(p) errors

{p 12 12 2}
y_it = alpha_i + x_it' beta + u_it,    u_it = rho_1 u_i,t-1 + ... + rho_p u_i,t-p + e_it

{pstd}
by the two-step procedure of Greenaway-McGrevy, Han & Sul (2014): (1) LSDV residuals; (2) PFAE of the
AR(p) on those residuals; (3) Cochrane-Orcutt LSDV of the quasi-differenced data on t > p (eq. 4) or,
with {cmd:method(fgls)}, first-difference GLS with the AR(p) covariance matrix built from the Yule-Walker
equations (Appendix). The second step uses X-differencing, so rho is estimated without the Nickell bias
that afflicts the LSDV residual autocorrelation in short panels; the third step then gives an efficient
estimate of beta.


{marker package}{...}
{title:The package}

{p2colset 6 26 28 2}{...}
{p2col:{helpb xtxdiff}}PFAE of a panel AR(p); two-step estimator of a regression with AR(p) errors{p_end}
{p2col:{helpb xtxdiffselect}}choice of the lag order p by the criteria of Han, Phillips & Sul (2017){p_end}
{p2col:{helpb xdiffar}}the time-series estimators of Han, Phillips & Sul (2011): FAE, PAE, single lag{p_end}
{p2col:{helpb xtxdiffplot}}coefficient plot, estimates by gap, selection criteria, dashboard{p_end}
{p2col:{help xtxdiff_methods:methods}}equations, design decisions and validation of every command{p_end}
{p2colreset}{...}

{pstd}
A worked example covering every command is shipped as {cmd:xtxdiff_example.do}; get it with
{cmd:net get xtxdiff} (or {cmd:ssc describe xtxdiff}).


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opt lags(#)} sets the order p >= 1. Choose it with {helpb xtxdiffselect} if it is not known. The PFAE
needs at least p + 3 periods ({opt wp}: 2p + 3).

{phang}
{opt wp} uses the stacking of the 2010 working paper, pairs with t >= 2p+2 and s <= t-2p-1. The published
version (default) uses every pair with t >= p+2 and s <= t-p-1, which is valid and uses more pairs. For
p = 1 the two differ only in the earliest pairs. Use {opt wp} to reproduce numbers computed with the
working-paper code.

{phang}
{opt plus} adds the PFAE+ of eq. (24), a combination of the PFAE and the LSDV estimator on t = 3..T,
PFAE+ = rho - (1 - 5/8)(rho - rho_LSDV - 3/T), whose variance at rho = 1 is 8.325/(nT{c 94}2): it converges
at the faster rate sqrt(n) T when rho = 1. It is an asymptotic device for the unit root case
(large T, rho = 1): its standard error is valid only at rho = 1 and it is biased for small T or for
rho < 1. Available only for the AR(1) without regressors.

{phang}
{opt tdemean} subtracts from every variable its cross-section mean at each period before estimation.
This removes common time effects, as in the model with period effects of Greenaway-McGrevy, Han & Sul (2014).

{dlgtab:Regression with AR errors}

{phang}
{opt method(co|fgls)} chooses the third step. {cmd:co} (default) regresses
y_it - sum rho_j y_i,t-j on x_it - sum rho_j x_i,t-j with fixed effects on t > p (eq. 4); its standard
errors and t(df) are those of the within regression. {cmd:fgls} first-differences the model and applies
GLS with the covariance matrix of the differenced AR(p) error built from the Yule-Walker autocovariances
implied by the PFAE of rho (GHS 2014, Appendix); it uses every period and suits short panels.

{phang}
{opt vce(conventional|robust)} sets the variance of beta. {cmd:conventional} (default) is the one used by
Greenaway-McGrevy, Han & Sul (2014). {cmd:robust} (or {cmd:cluster}) clusters by unit, which also guards
against a misspecified order p.

{phang}
{opt iterate(#)} repeats steps 1-3, each time computing the AR residuals from the latest beta. The default
1 is the two-step estimator of the paper. {opt tolerance(#)} stops the iterations when the largest change in
beta is below #.

{dlgtab:Inference and reporting}

{phang}
{opt normal} uses N(0,1) instead of t(n-1) for the AR coefficients. With many units the two agree.

{phang}
{opt level(#)} sets the confidence level. {opt notable} suppresses the table.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Header.} {it:Stacked rows} is the number of (i, t, s) equations pooled by the PFAE: it grows with
T{c 94}2, which is why the estimator is precise even when T is small. {it:Periods (max)} is the longest
time span.

{pstd}
{bf:Coefficients.} {cmd:L.y}, {cmd:L2.y}, ... are rho_1, rho_2, ... . With regressors, the first block gives
beta from step 3 and the block {it:AR errors} gives the PFAE of rho on the step-1 residuals ({cmd:L.e},
{cmd:L2.e}, ...).

{pstd}
{bf:sum rho.} The persistence of the process. The line tests H0: sum rho = 1 against sum rho < 1 with the
one-sided p-value; a small p-value rejects a unit root. Because the PFAE is uniformly Gaussian this test
uses ordinary t(n-1) (or normal) critical values.

{pstd}
{bf:Remark 3 line.} sigma2(e) is the variance of the idiosyncratic shock and var(alpha_i) the variance of
the estimated fixed effects, both from the residuals y_it - sum rho_j y_i,t-j.

{pstd}
{bf:Stars.} *** p < 0.01, ** p < 0.05, * p < 0.10 (two-sided tests of a zero coefficient).


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:When to use it.} The PFAE is designed for panels with a moderate number of periods (T from about 5 to
50) and any n. It has no Nickell bias, so it is preferable to LSDV when T is small; it does not rely on
lagged levels as instruments, so unlike Arellano-Bond GMM it does not lose identification as rho
approaches 1. In the simulations of Han, Phillips & Sul (2014) its bias is very small and it compares well
with GMM estimators, with the largest gains as rho approaches 1.

{pstd}
{bf:Assumptions.} The shocks e_it are serially uncorrelated (the order p is long enough), independent
across units, and may be heteroskedastic across units and over time: the robust variance (19) allows that.
The initial values are unrestricted. With a misspecified p the PFAE is inconsistent, as all AR estimators
are: choose p with {helpb xtxdiffselect}. Cross-section dependence from a common shock can be removed with
{opt tdemean}.

{pstd}
{bf:Exogenous regressors.} In the two-step estimator, x_it must be strictly exogenous. The standard errors
of rho treat beta as known, as in GHS (2014); the step-1 beta is consistent, so this is innocuous for large
n.

{pstd}
{bf:Unit roots.} The estimator remains Gaussian and sqrt(nT)-consistent at rho = 1, so confidence intervals
for rho near 1 are valid without special tables. {opt plus} gives a faster estimator for the case rho = 1
only.

{pstd}
The equations behind each line of the output, the choice between the published and working-paper
stacking, and the numerical checks are documented in {help xtxdiff_methods}.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtxdiff} stores the following in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}stacked rows (pure AR) or observations in step 3 (with regressors){p_end}
{synopt:{cmd:e(N_g)}}number of units{p_end}
{synopt:{cmd:e(N_pairs)}}stacked (i, t, s) rows of the PFAE{p_end}
{synopt:{cmd:e(N_it)}}(i, t) observations used as left-hand periods (pure AR){p_end}
{synopt:{cmd:e(p)}}AR order{p_end}
{synopt:{cmd:e(K)}}number of regressors{p_end}
{synopt:{cmd:e(Tmax)}}number of periods{p_end}
{synopt:{cmd:e(df_r)}}n - 1 (missing with {opt normal}){p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{synopt:{cmd:e(ssr)}}sum of squared X-differenced residuals (pure AR){p_end}
{synopt:{cmd:e(sigma2_e)}}variance of e_it, Remark 3 (pure AR){p_end}
{synopt:{cmd:e(sigma2_alpha)}}variance of the fixed effects, Remark 3 (pure AR){p_end}
{synopt:{cmd:e(rho_plus)}}PFAE+ of eq. (24) ({opt plus}){p_end}
{synopt:{cmd:e(se_plus)}}its standard error at rho = 1 ({opt plus}){p_end}
{synopt:{cmd:e(rho_lsdv)}}LSDV estimate on t = 3..T used by PFAE+ ({opt plus}){p_end}
{synopt:{cmd:e(iterations)}}iterations of steps 1-3 (with regressors){p_end}
{synopt:{cmd:e(converged)}}1 if the iterations converged (missing when {cmd:iterate(1)}){p_end}
{synopt:{cmd:e(df_co)}}residual degrees of freedom of the Cochrane-Orcutt step{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtxdiff}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(depvar)}}dependent variable{p_end}
{synopt:{cmd:e(xvars)}}regressors{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}}panel and time variables{p_end}
{synopt:{cmd:e(stacking)}}{cmd:published} or {cmd:wp2010}{p_end}
{synopt:{cmd:e(dist)}}{cmd:t} or {cmd:normal}{p_end}
{synopt:{cmd:e(method)}}{cmd:co} or {cmd:fgls}{p_end}
{synopt:{cmd:e(vce)}}{cmd:conventional} or {cmd:robust}{p_end}
{synopt:{cmd:e(tdemean)}}{cmd:tdemean} if time effects were removed{p_end}
{synopt:{cmd:e(title)}}title{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}coefficients{p_end}
{synopt:{cmd:e(V)}}variance matrix (block diagonal in beta and rho with regressors){p_end}
{synopt:{cmd:e(lagest)}}by X-difference gap t - s: gap, the estimate of rho_1 from that gap alone, and the
gap's share of the PFAE weight (pure AR; drawn by {cmd:xtxdiffplot lags}){p_end}

{p2col 5 22 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}

{pstd}
{cmd:test}, {cmd:lincom}, {cmd:nlcom} and {cmd:estimates table} work after {cmd:xtxdiff}. Typing
{cmd:xtxdiff} alone replays the table.


{marker examples}{...}
{title:Examples}

{pstd}Simulate a panel AR(2) with fixed effects, n = 200, T = 8{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 12345}{p_end}
{phang2}{cmd:. set obs 200}{p_end}
{phang2}{cmd:. gen id = _n}{p_end}
{phang2}{cmd:. gen a = rnormal()}{p_end}
{phang2}{cmd:. expand 58}{p_end}
{phang2}{cmd:. bysort id: gen t = _n}{p_end}
{phang2}{cmd:. xtset id t}{p_end}
{phang2}{cmd:. gen y = a + rnormal()}{p_end}
{phang2}{cmd:. replace y = a + 0.5*L.y - 0.2*L2.y + rnormal() if t > 2}{p_end}
{phang2}{cmd:. drop if t <= 50}{p_end}

{pstd}Choose the order, then estimate{p_end}
{phang2}{cmd:. xtxdiffselect y, kmax(4)}{p_end}
{phang2}{cmd:. xtxdiff y, lags(2)}{p_end}
{phang2}{cmd:. test L.y + L2.y = 1}{p_end}
{phang2}{cmd:. xtxdiffplot all}{p_end}

{pstd}The 2010 working-paper stacking, and normal critical values{p_end}
{phang2}{cmd:. xtxdiff y, lags(2) wp normal}{p_end}

{pstd}A unit-root panel and the PFAE+{p_end}
{phang2}{cmd:. gen w = rnormal() if t == 51}{p_end}
{phang2}{cmd:. replace w = L.w + rnormal() if t > 51}{p_end}
{phang2}{cmd:. xtxdiff w, lags(1) plus}{p_end}

{pstd}Regression with AR(1) errors{p_end}
{phang2}{cmd:. gen x = rnormal()}{p_end}
{phang2}{cmd:. gen u = rnormal() if t == 51}{p_end}
{phang2}{cmd:. replace u = 0.6*L.u + rnormal() if t > 51}{p_end}
{phang2}{cmd:. gen z = a + 1.5*x + u}{p_end}
{phang2}{cmd:. xtxdiff z x, lags(1)}{p_end}
{phang2}{cmd:. xtxdiff z x, lags(1) method(fgls) vce(robust)}{p_end}


{marker validation}{...}
{title:Validation}

{pstd}
The PFAE, its robust variance (19), the working-paper stacking, the PFAE on residuals and the FGLS step were
reproduced to 1e-10 by an independent implementation; the stacked least squares coefficients equal
{cmd:regress} on the explicitly stacked pairs; with n = 4000, T = 8 the AR(2) estimate is (0.500, -0.198)
for true (0.5, -0.2), and 0.995 at a unit root. See {help xtxdiff_methods##validation:xtxdiff methods}.


{marker references}{...}
{title:References}

{phang}
Greenaway-McGrevy, R., Han, C. and Sul, D. 2014. Efficient estimation and inference for difference-in-difference
regressions with persistent errors. In {it:Essays in Honor of Peter C. B. Phillips}, ed. Y. Chang,
T. B. Fomby and J. Y. Park, {it:Advances in Econometrics} 33: 281-302.
{browse "https://doi.org/10.1108/S0731-905320140000033009":doi:10.1108/S0731-905320140000033009}.{p_end}

{phang}
Han, C., Phillips, P. C. B. and Sul, D. 2011. Uniform asymptotic normality in stationary and unit root
autoregression. {it:Econometric Theory} 27: 1117-1151.
{browse "https://doi.org/10.1017/S0266466611000016":doi:10.1017/S0266466611000016}.{p_end}

{phang}
Han, C., Phillips, P. C. B. and Sul, D. 2014. X-differencing and dynamic panel model estimation.
{it:Econometric Theory} 30: 201-251.
{browse "https://doi.org/10.1017/S0266466613000170":doi:10.1017/S0266466613000170}.{p_end}

{phang}
Han, C., Phillips, P. C. B. and Sul, D. 2017. Lag length selection in panel autoregression.
{it:Econometric Reviews} 36: 225-240.
{browse "https://doi.org/10.1080/07474938.2015.1114313":doi:10.1080/07474938.2015.1114313}.{p_end}

{phang}
Hansen, C. B. 2007. Asymptotic properties of a robust variance matrix estimator for panel data when T is
large. {it:Journal of Econometrics} 141: 597-620.
{browse "https://doi.org/10.1016/j.jeconom.2006.10.009":doi:10.1016/j.jeconom.2006.10.009}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help xtxdiff_methods:xtxdiff methods}, {helpb xtxdiffselect}, {helpb xdiffar}, {helpb xtxdiffplot}{p_end}
{psee}
{manhelp xtreg XT}, {manhelp xtabond XT}, {manhelp xtunitroot XT}{p_end}
