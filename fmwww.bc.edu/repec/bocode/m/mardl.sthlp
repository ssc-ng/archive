{smcl}
{* *! mardl 1.0.1  17dec2026}{...}
{vieweralsosee "mardl postestimation" "help mardl_postestimation"}{...}
{vieweralsosee "mardlplot" "help mardlplot"}{...}
{vieweralsosee "mardl methods" "help mardl_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] qreg" "help qreg"}{...}
{vieweralsosee "[TS] dfuller" "help dfuller"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "mardl##syntax"}{...}
{viewerjumpto "Description" "mardl##description"}{...}
{viewerjumpto "Options" "mardl##options"}{...}
{viewerjumpto "Interpreting the output" "mardl##output"}{...}
{viewerjumpto "Remarks" "mardl##remarks"}{...}
{viewerjumpto "Examples" "mardl##examples"}{...}
{viewerjumpto "Stored results" "mardl##results"}{...}
{viewerjumpto "References" "mardl##references"}{...}
{viewerjumpto "Also see" "mardl##alsosee"}{...}
{title:Title}

{p2colset 5 14 16 2}{...}
{p2col:{bf:mardl} {hline 2}}Modal autoregressive distributed lag (MARDL) regression{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {bf:mardl} {c |} {help mardl_postestimation:postestimation} {c |}
{help mardlplot:graphs} {c |} {help mardl_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 14 2}
{cmd:mardl} {depvar} {indepvars} {ifin} [{cmd:,} {it:options}]

{p 8 14 2}
{cmd:mardl} [{cmd:,} {opt l:evel(#)} {opt lev:els} {opt nohead:er}] {space 4}(replay)

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Lag orders}
{synopt:{opt la:gs(p q)}}fix the orders; or {cmd:lags(}{it:p q1 ... qk}{cmd:)} with one q per regressor{p_end}
{synopt:{opt maxl:ags(P Q)}}choose p in 1..P and a common q in 1..Q; default {cmd:maxlags(4 4)}{p_end}
{synopt:{opt ic(bic|aic)}}information criterion; default {cmd:bic}{p_end}

{syntab:Model}
{synopt:{opt ex:og(varlist)}}stationary regressors entered without lags; time-series operators allowed{p_end}

{syntab:Modal regression}
{synopt:{opt bwc:onst(#)}}constant c in h = c n^(-1/7) MAD; default 1.6{p_end}
{synopt:{opt bw:idth(#)}}set h directly{p_end}
{synopt:{opt st:arts(#)}}additional perturbed starting values; default 0{p_end}
{synopt:{opt seed(#)}}random-number seed for {opt starts()}{p_end}
{synopt:{opt tol:erance(#)}}EM stopping rule; default 1e-10{p_end}
{synopt:{opt iter:ate(#)}}maximum EM iterations; default 20000{p_end}

{syntab:Inference and reporting}
{synopt:{opt unc:entered}}covariance of the short-run block exactly as printed on p. 22 of the paper{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt lev:els}}display the level form instead of the error-correction form{p_end}
{synopt:{opt nohead:er}}suppress the header{p_end}
{synopt:{opt notab:le}}suppress all output{p_end}
{synopt:{opt gr:aph}}draw the {helpb mardlplot} dashboard{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
The data must be {helpb tsset} as a single time series without gaps in the estimation sample. Both p and q must
be at least 1.{p_end}

{pstd}
{cmd:mardl} requires Stata 17 or later.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:mardl} estimates the autoregressive distributed lag model for the conditional {it:mode} of {depvar},
following Jing and Cho (2026). It returns the long-run coefficients, the adjustment speed and the short-run
dynamics, with standard errors from the asymptotic theory of that paper.{p_end}

{pstd}
Least-squares ARDL describes the conditional mean, and quantile ARDL a conditional quantile. The mode is the
most likely value. It is little affected by outliers, and under skewness it differs from the mean and the
median. If the error is independent of the regressors, the three models share the same slopes and differ only in the
constant; the choice then matters for robustness and precision.{p_end}


{marker options}{...}
{title:Options}

{phang}{opt lags(p q)} fixes the orders. With two numbers, q applies to every regressor, as in the paper.{p_end}

{phang}{opt maxlags(P Q)} searches all pairs by the information criterion of the least-squares ARDL on a common
sample. The model is then refitted on all observations that the chosen orders allow. {cmd:e(ic)} holds
the criterion values.{p_end}

{phang}{opt exog(varlist)} adds stationary variables such as dummies or growth rates. Do not enter I(1) variables
or trends here.{p_end}

{phang}{opt bwconst(#)} and {opt bwidth(#)} control the bandwidth. A small h follows the mode closely but
raises the variance; a large h moves the estimator towards least squares. Check the result with
{cmd:estat bandwidth}.{p_end}

{phang}{opt starts(#)} repeats the EM algorithm from perturbed least-squares values and keeps the highest
objective. The objective can have several local maxima, above all in small samples or with a small h.
{cmd:estat bandwidth} and {cmd:estat roll} reuse the same number of restarts and the same seed.{p_end}


{marker output}{...}
{title:Interpreting the output}

{p2colset 5 24 26 2}{...}
{p2col:{bf:Bandwidth h}}kernel bandwidth of the modal objective{p_end}
{p2col:{bf:Pilot bandwidth}}bandwidth used only for the residual density in the standard errors{p_end}
{p2col:{bf:omega}}scale of all variances. A flat density around the mode gives a large omega{p_end}
{p2col:{bf:Adjustment}}zeta, the coefficient of L.{it:depvar}: the share of a deviation corrected per period.
It must be negative{p_end}
{p2col:{bf:Long run}}beta in y = x'beta{p_end}
{p2col:{bf:Short run}}coefficients of lagged D.{it:depvar}, of D.{it:indepvars}, and of {opt exog()}{p_end}
{p2col:{bf:Cumulative}}sums of the short-run coefficients, the momentum and impact effects of Table 6 of the paper{p_end}
{p2col:{bf:CQF}}median absolute in-sample error{p_end}
{p2colreset}{...}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Workflow.} (1) Check that {depvar} and {indepvars} are I(1) and cointegrated with the tests of your choice;
{cmd:mardl} does not test this. (2) Run {cmd:mardl}. (3) Inspect {cmd:mardlplot density} and
{cmd:estat residuals}. (4) Report {cmd:estat bandwidth} and {cmd:estat compare} as robustness evidence.{p_end}

{pstd}
{bf:Sample size.} Short-run estimates converge at rate (n h^3)^(1/2), about n^(2/7), slower than least squares. In
the paper's simulations 5% tests reject a true null in 7% to 14% of samples at n = 200 and in about 4% to 8%
at n = 1000. Treat p-values near 0.05 with care in short macroeconomic series.{p_end}

{pstd}
{bf:Assumptions.} Errors are IID and independent of Dx at all leads and lags, with a unique mode. The
regressors are not cointegrated with each other. Correlation between u_t and Dx_t is absorbed by the term in Dx_t, which the
model always includes.{p_end}

{pstd}
{bf:Constant.} It carries a smoothing bias of order h^2 when the density is skewed. Slopes, and therefore
the long-run and short-run coefficients, do not.{p_end}

{pstd}
{bf:Weak adjustment.} beta divides by 1 - sum(phi). When the adjustment coefficient is close to zero, beta is weakly
identified and its standard error is unreliable.{p_end}


{marker examples}{...}
{title:Examples}

{pstd}Simulated data with a skewed error; true long-run coefficient 2, adjustment -0.5{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 101}{p_end}
{phang2}{cmd:. set obs 500}{p_end}
{phang2}{cmd:. gen t = _n}{p_end}
{phang2}{cmd:. tsset t}{p_end}
{phang2}{cmd:. gen double x = sum(rnormal())}{p_end}
{phang2}{cmd:. gen double u = rgamma(3,1) - 2}{p_end}
{phang2}{cmd:. gen double y = 0}{p_end}
{phang2}{cmd:. replace y = .5*L.y + .5*x + .5*L.x + u in 2/l}{p_end}

{pstd}Estimation{p_end}
{phang2}{cmd:. mardl y x}{p_end}
{phang2}{cmd:. mardl y x, lags(1 1)}{p_end}
{phang2}{cmd:. mardl, levels}{p_end}

{pstd}Tests and robustness{p_end}
{phang2}{cmd:. estat wald beta, values(2)}{p_end}
{phang2}{cmd:. estat compare}{p_end}
{phang2}{cmd:. estat bandwidth}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. mardlplot all}{p_end}

{pstd}The ancillary file {cmd:mardl_example.do} contains a longer session.{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:mardl} stores the following in {cmd:e()}:{p_end}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(p)}, {cmd:e(k)}}autoregressive order; number of regressors{p_end}
{synopt:{cmd:e(h)}, {cmd:e(hpilot)}}bandwidths{p_end}
{synopt:{cmd:e(bwconst)}}bandwidth constant; missing with {opt bwidth()}{p_end}
{synopt:{cmd:e(mad)}}median absolute deviation of the least-squares residuals{p_end}
{synopt:{cmd:e(f0)}, {cmd:e(f2)}}residual density and its second derivative at 0{p_end}
{synopt:{cmd:e(omega)}}variance scale{p_end}
{synopt:{cmd:e(Q)}}maximized objective{p_end}
{synopt:{cmd:e(iter)}, {cmd:e(converged)}}EM iterations; 1 if converged{p_end}
{synopt:{cmd:e(starts)}}additional starting values{p_end}
{synopt:{cmd:e(rmse)}, {cmd:e(mae)}, {cmd:e(cqf)}}in-sample fit{p_end}
{synopt:{cmd:e(umean)}, {cmd:e(umedian)}}mean and median of the modal residuals{p_end}
{synopt:{cmd:e(tmin)}, {cmd:e(tmax)}}first and last period{p_end}
{synopt:{cmd:e(df_levels)}}number of level coefficients{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}, {cmd:e(cmdline)}}{cmd:mardl}; command as typed{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(indepvars)}}variables{p_end}
{synopt:{cmd:e(exog)}}stationary regressors{p_end}
{synopt:{cmd:e(seed)}}seed given in {opt seed()}{p_end}
{synopt:{cmd:e(qlags)}}q for each regressor{p_end}
{synopt:{cmd:e(ic_type)}}criterion, if orders were selected{p_end}
{synopt:{cmd:e(timevar)}, {cmd:e(tmins)}, {cmd:e(tmaxs)}}time variable and formatted sample limits{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}error-correction form; equations {cmd:ADJ}, {cmd:LR}, {cmd:SR}{p_end}
{synopt:{cmd:e(b_lev)}, {cmd:e(V_lev)}}level form{p_end}
{synopt:{cmd:e(phi)}, {cmd:e(Pi)}}autoregressive coefficients and Pi of Theorem 1{p_end}
{synopt:{cmd:e(gamma)}, {cmd:e(beta)}}level sums and long-run coefficients{p_end}
{synopt:{cmd:e(XXinv)}}inverse moment matrix of the projected regressors{p_end}
{synopt:{cmd:e(ic)}}information criteria, if orders were selected{p_end}

{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks the estimation sample{p_end}
{p2colreset}{...}


{marker references}{...}
{title:References}

{phang}Jing, X., and J. S. Cho. 2026. Modal estimation and inference of autoregressive distributed lag model
applied to COVID-19 pandemic data. Working paper 2026rwp-298, Yonsei University.
{browse "https://econpapers.repec.org/RePEc:yon:wpaper:2026rwp-298"}.{p_end}

{phang}Yao, W., and L. Li. 2014. A new regression model: Modal linear regression.
{it:Scandinavian Journal of Statistics} 41: 656-671. {browse "https://doi.org/10.1111/sjos.12054"}.{p_end}

{pstd}The full list is in {help mardl_methods##references:mardl methods}.{p_end}


{title:Author}

{pstd}Merwan Roudane{p_end}
{pstd}{browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{p_end}
{pstd}{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{pstd}Please cite Jing and Cho (2026) for the method. This implementation is independent of the authors of the
paper.{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}Package: {help mardl_postestimation:mardl postestimation}, {helpb mardlplot}, {help mardl_methods:mardl methods}{p_end}
{psee}Stata: {helpb qreg}, {helpb regress}, {helpb dfuller}, {helpb tsset}{p_end}
