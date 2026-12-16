{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtmiv" "help xtmiv"}{...}
{vieweralsosee "xtmiv methods" "help xtmiv_methods"}{...}
{vieweralsosee "xtpvarqml" "help xtpvarqml"}{...}
{vieweralsosee "xtmivcompare" "help xtmivcompare"}{...}
{vieweralsosee "xtmivplot" "help xtmivplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{vieweralsosee "[XT] xtunitroot" "help xtunitroot"}{...}
{viewerjumpto "Syntax" "xtfdls##syntax"}{...}
{viewerjumpto "Description" "xtfdls##description"}{...}
{viewerjumpto "Options" "xtfdls##options"}{...}
{viewerjumpto "Interpreting the output" "xtfdls##output"}{...}
{viewerjumpto "Remarks" "xtfdls##remarks"}{...}
{viewerjumpto "Stored results" "xtfdls##results"}{...}
{viewerjumpto "Examples" "xtfdls##examples"}{...}
{viewerjumpto "Validation" "xtfdls##validation"}{...}
{viewerjumpto "References" "xtfdls##references"}{...}
{viewerjumpto "Author" "xtfdls##author"}{...}
{viewerjumpto "Also see" "xtfdls##alsosee"}{...}
{title:Title}

{phang}
{bf:xtfdls} {hline 2} First-difference least squares, first-difference GMM and double-difference
least squares for dynamic panels, with panel unit-root tests (Han & Phillips 2010)

{pstd}{it:Pages:} {help xtmiv} {c |} {help xtmiv_methods:methods} {c |} {bf:xtfdls} {c |} {help xtpvarqml}
{c |} {help xtmivcompare} {c |} {help xtmivplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtfdls} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:options}]

{pstd}
{it:indepvars} are strictly exogenous regressors entered at lag 0. Do not write the lag of
{it:depvar}: the model always contains y_t-1 and nothing else of {it:depvar}.

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt tr:end}}unit-specific linear trends: double-difference least squares (DDLS){p_end}
{synopt:{opt gmm}}two-step first-difference GMM (FDGMM) instead of FDLS (pure AR(1) only){p_end}
{synopt:{opt tdem:ean}}remove common time effects by cross-sectional demeaning (extension){p_end}
{syntab:Inference}
{synopt:{opt vce(vcetype)}}{cmd:robust} (default; clustered by unit, valid for fixed T) or
{cmd:asymptotic} (the large-T formulas of the paper){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{syntab:Exogenous regressors}
{synopt:{opt iter:ate(#)}}maximum number of iterations; default {cmd:500}{p_end}
{synopt:{opt tol:erance(#)}}convergence tolerance; default {cmd:1e-10}{p_end}
{syntab:Reporting}
{synopt:{opt notab:le}}suppress the table{p_end}
{synoptline}
{pstd}
The data must be {helpb xtset}. {opt trend} and {opt gmm} cannot be combined with {it:indepvars},
and {opt vce(asymptotic)} is not available with {opt gmm}.


{marker description}{...}
{title:Description}

{pstd}
Han & Phillips (2010) start from the panel AR(1) with fixed effects, y_it = a_i + rho y_i,t-1 + u_it.
Differencing removes a_i, and the moment condition E[Dy_t-1 (2 Dy_t + Dy_t-1 - rho Dy_t-1)] = 0 holds
for every |rho| <= 1. It gives the regression (eq. 3)

{p 8 8 2}2 Dy_t + Dy_t-1 = rho Dy_t-1 + eta_t,

{pstd}
estimated by pooled least squares. This is the {it:first-difference least squares} (FDLS)
estimator. Its instrument stays strong at rho = 1, so FDLS is asymptotically normal, with no
bias, for every rho in (-1, 1], whether n, T or both grow. Its large-T variance is 2(1 + rho)/(nT).
FDLS is the MIV estimator of {helpb xtmiv} for an AR(1) with one differencing set.

{pstd}
{opt gmm} gives the efficient two-step version (FDGMM, Section 2.2), which reweights the moment
conditions over t by the inverse of their estimated covariance.

{pstd}
With unit-specific trends, y_it = a_i + b_i t + rho y_i,t-1 + u_it, the same idea applied to the second
differences gives the regression (eq. 19)

{p 8 8 2}2 D2y_t + D2y_t-1 = theta D2y_t-1 + e_t,   theta = -(1 - rho)^2 / (3 - rho).

{pstd}
This is {it:double-difference least squares} (DDLS). rho is recovered from theta-hat, which is first
censored to [-1, 0] (Section 4).

{pstd}
With strictly exogenous regressors x_it (eqs. 14-16), {cmd:xtfdls} alternates two steps until
they settle: rho by FDLS on z = y - x'b, and b by the within regression of y_t - rho y_t-1 on
x_t - rho x_t-1.

{pstd}
Every fit also reports the panel unit-root tests of Section 5: the FDLS t-ratios for rho = 1 (three
variance versions), and, with {opt trend}, the DDLS t-ratio for theta = 0.


{marker options}{...}
{title:Options}

{phang}
{opt trend} adds an incidental linear trend for every unit and switches to DDLS. It needs at least
four consecutive periods per unit.

{phang}
{opt gmm} replaces FDLS by two-step FDGMM. The first step is FDLS; its residuals give the covariance
of the moment conditions, indexed by the time period. A balanced or nearly balanced panel is
assumed.

{phang}
{opt tdemean} subtracts the cross-sectional mean at each period before estimation. The paper does
not cover time effects; this is the usual device and is flagged in the output.

{phang}
{opt vce(robust)}, the default, is the standard error of eq. (6) (eq. (20) with {opt trend}): the
scores are summed within each unit, so serial dependence of the transformed error and
heteroskedasticity across units are allowed, and it is valid for fixed T. {opt vce(asymptotic)}
uses the large-T formula 2(1 + rho)/(nT) of Theorem 2, or the limit W of Section 4 for DDLS. These
formulas assume homoskedastic errors.

{phang}
{opt iterate(#)} and {opt tolerance(#)} control the iterations with exogenous regressors. Iteration
stops when no element of (rho, b) changes by more than {opt tolerance()}.

{phang}
{opt level(#)} sets the confidence level. {opt notable} suppresses the table.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The header gives the number of rows used, the number of units and the rows per unit.

{pstd}
For FDLS and FDGMM the table shows rho-hat as the coefficient of {cmd:L.}{it:depvar}. The
{it:Unit root} block then tests H0: rho = 1 for every unit against rho < 1 (left-tailed, standard
normal critical values):

{p 8 11 2}{bf:rho0} = sqrt(nT1)(rho-hat - 1)/2, the statistic of Section 5 under homoskedasticity;{p_end}
{p 8 11 2}{bf:rho0 (22)} allows the error variance to differ across units (eq. 22);{p_end}
{p 8 11 2}{bf:rho0 (6)} uses the robust standard error of eq. (6).{p_end}

{pstd}
A p-value below the chosen level rejects the unit root in favour of stationarity for the panel.

{pstd}
For DDLS the table shows theta-hat, then the implied rho with a delta-method standard error. The
test of H0: theta = 0 (a unit root, since theta = 0 only at rho = 1) uses {bf:rho1 (20)}, the
t-ratio with the robust standard error, and {bf:rho1 large T}, which uses the large-T variance
2/(nT2). A note appears if theta-hat had to be censored.

{pstd}
With exogenous regressors the table shows rho-hat and b-hat, with the number of iterations.


{marker remarks}{...}
{title:Remarks}

{pstd}
{it:Why FDLS?} Least squares with fixed effects (LSDV) is biased by O(1/T); difference GMM loses
strength as rho approaches one. FDLS has neither problem. Its price is a larger variance than
GMM when rho is far from one and T is large. FDGMM recovers part of that.

{pstd}
{it:Sample.} FDLS needs y_t, y_t-1 and y_t-2: at least three consecutive periods per unit. DDLS needs
four. Gaps remove only the rows that need the missing period.

{pstd}
{it:Exogenous regressors.} The x variables must be strictly exogenous. With regressors, the
standard error of rho treats b as known; the standard errors of b are clustered by unit.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtfdls} stores the following in {cmd:e()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}, {cmd:e(N_g)}}rows used and number of units{p_end}
{synopt:{cmd:e(Tmin)}, {cmd:e(Tmax)}}smallest and largest rows per unit{p_end}
{synopt:{cmd:e(rho)}, {cmd:e(se_rho)}}rho-hat and its standard error{p_end}
{synopt:{cmd:e(rho0)}, {cmd:e(p0)}}unit-root statistic and p-value, homoskedastic (FDLS, FDGMM){p_end}
{synopt:{cmd:e(rho0_het)}, {cmd:e(p0_het)}}same, heteroskedastic version (22){p_end}
{synopt:{cmd:e(rho0_rob)}, {cmd:e(p0_rob)}}same, robust standard error (6){p_end}
{synopt:{cmd:e(theta)}, {cmd:e(se_theta)}}theta-hat and its standard error (DDLS){p_end}
{synopt:{cmd:e(rho1)}, {cmd:e(p1)}}DDLS unit-root statistic and p-value{p_end}
{synopt:{cmd:e(rho1_asy)}, {cmd:e(p1_asy)}}same, large-T variance{p_end}
{synopt:{cmd:e(censored)}}1 if theta-hat was censored (DDLS){p_end}
{synopt:{cmd:e(N_within)}}rows of the within regression (exogenous regressors){p_end}
{synopt:{cmd:e(iterations)}, {cmd:e(converged)}}iterations and convergence flag (exogenous regressors){p_end}
{synopt:{cmd:e(K)}}number of exogenous regressors{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtfdls}{p_end}
{synopt:{cmd:e(model)}}{cmd:fdls}, {cmd:fdgmm}, {cmd:ddls} or {cmd:fdlsx}{p_end}
{synopt:{cmd:e(vce)}}{cmd:robust} or {cmd:asymptotic}{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(xvars)}}dependent variable and exogenous regressors{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}, {cmd:e(tdemean)}, {cmd:e(cmdline)}}panel, time, options{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficients and variance{p_end}
{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}rows used{p_end}


{marker examples}{...}
{title:Examples}

{pstd}Arellano-Bond employment data{p_end}
{phang2}{cmd:. webuse abdata, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. xtfdls n}{p_end}
{phang2}{cmd:. xtfdls n, gmm}{p_end}
{phang2}{cmd:. xtfdls n, trend}{p_end}
{phang2}{cmd:. xtfdls n w k, tdemean}{p_end}
{phang2}{cmd:. xtmivplot coef}{p_end}

{pstd}Unit-root test on simulated random walks with fixed effects{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 12}{p_end}
{phang2}{cmd:. set obs 200}{p_end}
{phang2}{cmd:. gen id = _n}{p_end}
{phang2}{cmd:. expand 12}{p_end}
{phang2}{cmd:. bysort id: gen t = _n}{p_end}
{phang2}{cmd:. xtset id t}{p_end}
{phang2}{cmd:. bysort id (t): gen y = sum(rnormal())}{p_end}
{phang2}{cmd:. xtfdls y}{p_end}


{marker validation}{...}
{title:Validation}

{p 8 11 2}- FDLS, its eq. (6) standard error, DDLS and the eq. (20) standard error equal
{cmd:regress ..., noconstant vce(cluster)} on the transformed data, up to Stata's small-sample
factor, to 1e-16;{p_end}
{p 8 11 2}- the exogenous-regressor estimates equal {cmd:xtreg, fe} on the quasi-differenced data at
the converged rho;{p_end}
{p 8 11 2}- the large-T DDLS variance formula agrees with a numerical long-run variance at rho = 0
and rho = 0.5 and equals 2 at rho = 1;{p_end}
{p 8 11 2}- one large sample recovers the true rho and theta, and the DDLS unit-root test has size
4.4% at the 5% level in a simulation.{p_end}


{marker references}{...}
{title:References}

{phang}
Han, C. and Phillips, P. C. B. 2010. GMM estimation for dynamic panels with fixed effects and strong
instruments at unity. {it:Econometric Theory} 26: 119-151.
{browse "https://doi.org/10.1017/S026646660909063X":doi:10.1017/S026646660909063X}.{p_end}

{phang}
Mehic, A. and Nordstr{c o:}m, M. 2026. A new IV estimator of a panel VAR(p) model.
IFN Working Paper No. 1555, Research Institute of Industrial Economics, Stockholm.
{browse "https://doi.org/10.2139/ssrn.6553198":doi:10.2139/ssrn.6553198}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtmiv}, {help xtmiv_methods:xtmiv methods}, {helpb xtpvarqml}, {helpb xtmivcompare},
{helpb xtmivplot}{p_end}
{psee}
{manhelp xtreg XT}, {manhelp xtunitroot XT}{p_end}
