{smcl}
{* *! version 1.1.0  13dec2026}{...}
{vieweralsosee "xtvol postestimation" "help xtvol_postestimation"}{...}
{vieweralsosee "[TS] arch" "help arch"}{...}
{vieweralsosee "[TS] mgarch" "help mgarch"}{...}
{viewerjumpto "Syntax" "xtvol##syntax"}{...}
{viewerjumpto "Description" "xtvol##description"}{...}
{viewerjumpto "Commands in the suite" "xtvol##suite"}{...}
{viewerjumpto "Options" "xtvol##options"}{...}
{viewerjumpto "Models" "xtvol##models"}{...}
{viewerjumpto "Remarks" "xtvol##remarks"}{...}
{viewerjumpto "Examples" "xtvol##examples"}{...}
{viewerjumpto "Stored results" "xtvol##results"}{...}
{viewerjumpto "References" "xtvol##references"}{...}
{title:Title}

{phang}
{bf:xtvol} {hline 2} Panel volatility models: pooled, fixed-effects and mean-group panel GARCH family


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:xtvol} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:options}]

{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt mod:el(name)}}variance model: {cmd:garch} (default), {cmd:gjr}, {cmd:egarch},
{cmd:aparch}, {cmd:tgarch}, {cmd:stgarch}, {cmd:figarch}, {cmd:midas} or {cmd:realized}{p_end}
{synopt:{opt arch(#)}}number of ARCH lags for {cmd:garch} and {cmd:gjr}; default 1{p_end}
{synopt:{opt garch(#)}}number of GARCH lags for {cmd:garch} and {cmd:gjr}; default 1{p_end}
{synopt:{opt delta(#)}}fix the APARCH power at {it:#}; default: estimated{p_end}
{synopt:{opt inm:ean(type)}}add the conditional {cmd:variance}, {cmd:sd} or
{cmd:logvariance} to the mean equation{p_end}
{synopt:{opth het(varlist)}}variance regressors (multiplicative in the variance intercept){p_end}
{synopt:{opt dist:ribution(name)}}{cmd:normal} (Gaussian quasi-ML, default) or {cmd:t}{p_end}

{syntab:Panel structure}
{synopt:{opt nofe}}pooled mean with a common constant; default is unit fixed effects (within){p_end}
{synopt:{opt vfe}}unit-specific variance intercepts (heterogeneous unconditional variances){p_end}
{synopt:{opt mg}}mean-group estimation: one model per unit, then averaged{p_end}
{synopt:{opt mino:bs(#)}}minimum observations per unit with {cmd:mg}; default 30{p_end}

{syntab:Spatial (garch, gjr)}
{synopt:{opt w:matrix(matname)}}N x N spatial weights matrix ordered by ascending panel id{p_end}
{synopt:{opt sp:atial(list)}}spatially lagged terms: {cmd:arch} and/or {cmd:garch}; default both{p_end}
{synopt:{opt nownorm}}do not row-normalize {cmd:wmatrix()}{p_end}

{syntab:Smooth transition / threshold (stgarch)}
{synopt:{opt stf:orm(name)}}{cmd:logistic} (default), {cmd:exponential} or {cmd:threshold}{p_end}
{synopt:{opth trans:ition(varname)}}transition variable (used at lag 1); default: lagged standardized residual{p_end}
{synopt:{opt cthr:eshold(#)}}fixed threshold for {cmd:stform(threshold)}; default: grid search{p_end}
{synopt:{opt grid(#)}}number of grid points for the threshold; default 15{p_end}
{synopt:{opt trim(#)}}trimming fraction for the threshold grid; default 0.15{p_end}

{syntab:FIGARCH}
{synopt:{opt figl:ags(#)}}truncation lag of the ARCH(infinity) representation; default 1000{p_end}

{syntab:GARCH-MIDAS}
{synopt:{opth midas(varlist)}}low-frequency variables driving the long-run component{p_end}
{synopt:{opth lfp:eriod(varname)}}integer low-frequency period of each observation (e.g. a monthly date){p_end}
{synopt:{opt mlag:s(#)}}number of low-frequency lags (MIDAS window); default 12{p_end}
{synopt:{opt twob:eta}}two-parameter Beta lag weights; default one-parameter (w1 = 1){p_end}

{syntab:Realized GARCH}
{synopt:{opth real:ized(varname)}}realized measure of volatility (strictly positive){p_end}

{syntab:SE/Robust}
{synopt:{opt vce(vcetype)}}{cmd:oim} (default), {cmd:opg}, {cmd:robust} (QML sandwich clustered by panel),
{cmd:dk} [{it:#}] (Driscoll-Kraay, robust to cross-sectional dependence, {it:#} Bartlett lags), or
{cmd:bootstrap} [{cmd:,} {opt reps(#)} {opt type(residual|units)} {opt sch:eme(iid|block|wild)} {opt block:len(#)} {opt wins:orize(#)} {opt seed(#)}]{p_end}

{syntab:Maximization}
{synopt:{opt tech:nique(name)}}{cmd:nr}, {cmd:bfgs}, {cmd:dfp} or {cmd:bhhh}; default {cmd:nr}
({cmd:bfgs} with {cmd:vfe} and more than 20 panels){p_end}
{synopt:{opt iter:ate(#)}}maximum iterations; default 300{p_end}
{synopt:{opt trace}}display the log likelihood at each iteration{p_end}

{syntab:Reporting}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synoptline}
{p 4 6 2}
The data must be {cmd:xtset} with both a panel and a time variable. {it:depvar}, {it:indepvars}
and {cmd:het()} may contain time-series operators.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtvol} fits univariate panel volatility models by (quasi-)maximum likelihood. Every panel
has its own conditional variance process, while the dynamic parameters are common to all panels
(the pooled panel GARCH of Cermeno and Grier 2006 and Lee 2010) or, with {cmd:mg}, unit specific and
averaged (mean group, Pesaran and Smith 1995). Unit fixed effects in the mean ({it:default}) and
unit-specific variance intercepts ({cmd:vfe}) allow for heterogeneous means and unconditional
variances.

{pstd}
Stata's {helpb arch} fits these variance models for a single time series only; applying it to
stacked panel data treats the end of one panel as the start of the next. {cmd:xtvol} runs a
separate recursion for each panel, handles unbalanced panels and interior gaps, and offers
inference that is robust to within-panel misspecification ({cmd:vce(robust)}) or to
cross-sectional dependence ({cmd:vce(dk)}).


{marker suite}{...}
{title:Commands in the suite}

{p2colset 5 22 24 2}{...}
{p2col:{helpb xtvolegarch}}panel EGARCH{p_end}
{p2col:{helpb xtvolgjr}}panel GJR-GARCH and Zakoian TGARCH{p_end}
{p2col:{helpb xtvolaparch}}panel asymmetric power ARCH{p_end}
{p2col:{helpb xtvolgarchm}}panel GARCH-in-mean{p_end}
{p2col:{helpb xtvoldcc}}panel DCC (within-unit series, or across units by composite likelihood){p_end}
{p2col:{helpb xtvolbekk}}panel BEKK multivariate GARCH{p_end}
{p2col:{helpb xtvolmg}}mean-group heterogeneous panel GARCH{p_end}
{p2col:{helpb xtvolfigarch}}panel FIGARCH (long memory){p_end}
{p2col:{helpb xtvolmidas}}panel GARCH-MIDAS{p_end}
{p2col:{helpb xtvolrgarch}}panel realized GARCH{p_end}
{p2col:{helpb xtvolsp}}spatiotemporal panel GARCH{p_end}
{p2col:{helpb xtvolst}}panel smooth-transition and threshold GARCH{p_end}
{p2col:{helpb xtvolgarchx}}panel GARCH-X with {helpb xtvolmargins} volatility effects{p_end}
{p2col:{helpb xtvolcd}}cross-sectional dependence and panel ARCH diagnostics{p_end}
{p2col:{helpb xtvoldiag}}normality, serial correlation, ARCH, sign bias, heteroskedasticity and stability tests{p_end}
{p2col:{helpb xtvolgraph}}volatility paths, news impact curves, Q-Q, ACF, decay, unit-estimate and VaR graphs{p_end}
{p2col:{helpb xtvolfcast}}volatility forecasts; {helpb xtvoleval} forecast evaluation and VaR backtests{p_end}
{p2col:{helpb xtvolbc}}split-panel jackknife bias correction for short panels{p_end}
{p2colreset}{...}


{marker options}{...}
{title:Options}

{phang}
{opt model(name)} selects the variance equation; see {help xtvol##models:Models}.
{cmd:tgarch} is the threshold GARCH of Zakoian (1994), fitted as an APARCH with power one.

{phang}
{opt inmean(type)} adds lambda*g(h) to the mean equation, where g(h) is h, sqrt(h) or ln(h).

{phang}
{opt het(varlist)} enters variance regressors as omega(it) = exp(omega + z(it)'d) in the
GARCH-type models (as {helpb arch}'s {cmd:het()} does), and linearly in ln(h) in {cmd:egarch} and
{cmd:realized}. The exponential form keeps the variance positive whatever the signs of d. Use
{helpb xtvolmargins} to translate d into effects on the conditional variance.

{phang}
{opt nofe} replaces the default within transformation of the mean equation by a pooled
constant. With {cmd:fe} (the default), {it:depvar} and {it:indepvars} are demeaned panel by panel
before estimation; this is the standard practice in panel GARCH applications. With
{cmd:inmean()}, the in-mean term is not demeaned, so consider {cmd:nofe} or {cmd:mg} if mean
heterogeneity is important.

{phang}
{opt vfe} gives every panel its own variance intercept. Coefficients are labelled
{cmd:omega_u1}, {cmd:omega_u2}, ...; {cmd:e(ids)} maps them to panel identifiers.

{phang}
{opt mg} estimates the model panel by panel and reports the average coefficient vector with the
mean-group variance, (N(N-1))^(-1) sum (b_i - b)(b_i - b)'. The unit estimates are in
{cmd:e(B_i)}, and a Swamy-type statistic tests homogeneity of the coefficients.

{phang}
{opt wmatrix(matname)} and {opt spatial()} add rho_arch * sum_j w_ij e(j,t-1)^2 and
rho_garch * sum_j w_ij h(j,t-1) to the variance of panel i. Rows and columns of the matrix must
follow the ascending order of the panel identifier. Balanced panels are recommended.

{phang}
{opt vce(bootstrap, reps(#) type(residual|units) scheme() blocklen(#) winsorize(#) seed(#))} computes
bootstrap standard errors, percentile intervals ({cmd:e(ci_percentile)}) and bias-corrected percentile
intervals ({cmd:e(ci_bc)}, Efron 1981). {cmd:type(residual)} (default) is a filtered-residual bootstrap in
the spirit of Pascual, Romo and Ruiz (2006):

{p 8 12 2}1. the standardized residuals z = e/sqrt(h) are re-centred and rescaled to mean 0 and variance 1
in every panel before resampling (and, with {opt winsorize(c)}, truncated at +/-c standard deviations and
standardized again, a simple outlier-downweighting step);{p_end}
{p 8 12 2}2. the variance recursion of every bootstrap sample starts from the same backcast (the sample
variance of the residuals) that the estimator uses, and the backcast for the refit is recomputed from the
bootstrap shocks;{p_end}
{p 8 12 2}3. the mean equation is rebuilt (constant or fixed effects, regressors, in-mean term) before the
model is re-estimated;{p_end}
{p 8 12 2}4. refits that fail or do not converge are dropped and counted in {cmd:e(N_fail)};{p_end}
{p 8 12 2}5. draws with persistence >= 1 are discarded and counted in {cmd:e(N_nonstat)};{p_end}
{p 8 12 2}6. {opt reps()} defaults to 999; {opt seed()} (or {helpb set seed}) makes results reproducible.{p_end}

{pmore}
Dates are resampled jointly for all panels, so contemporaneous cross-sectional dependence is preserved.
{opt scheme(iid)} (default) draws dates independently; {opt scheme(block)} draws moving blocks of
{opt blocklen()} dates (default T^(1/3)) for shocks that are not independent over time;
{opt scheme(wild)} keeps the dates in order and multiplies the shocks by Rademacher signs common to all
panels. The draws are stored in {cmd:e(b_boot)} and are used by {helpb xtvolfcast}{cmd:, intervals} for
bootstrap forecast intervals. {cmd:type(units)} resamples whole panels with replacement (valid for large N
and robust to any within-panel dependence); with {cmd:vfe}, unit variance intercepts then keep their OIM
standard errors because panel identities change across draws. Persistence also receives a bootstrap
standard error. Every variance model in the suite (GARCH, GJR, EGARCH, APARCH, smooth-transition and
threshold, FIGARCH, GARCH-MIDAS, realized GARCH, spatial) is bootstrapped with its own variance recursion.
Bootstrap refits start from the full-sample estimates and use BHHH (BFGS as fallback), which needs far
fewer likelihood evaluations per iteration than Newton-Raphson with a numerical Hessian.

{pmore}
{it:Recommended use.} For panel GARCH, {cmd:vce(bootstrap, type(residual))} with the default
{cmd:scheme(iid)} and {cmd:reps(999)} is the recommended choice: resampling dates jointly keeps the
cross-sectional dependence of the shocks, and its draws also give forecast intervals. Report the
bootstrap standard errors with {cmd:e(ci_bc)} (or {cmd:e(ci_percentile)}). Use {cmd:scheme(block)} when
{helpb xtvoldiag} still finds autocorrelation in z or z^2, and {cmd:scheme(wild)} or {cmd:winsorize(4)}
as sensitivity checks (the wild bootstrap makes the shocks symmetric). {cmd:type(units)} needs many panels
(several dozen or more). For a fast analytic alternative that is also robust to cross-sectional
dependence, use {cmd:vce(dk)}.

{phang}
{opt vce(dk #)} computes a Driscoll-Kraay sandwich: observation scores are summed over panels at
each date and a Bartlett kernel with {it:#} lags is applied (default floor(4(T/100)^(2/9))).
{cmd:vce(robust)} clusters the scores by panel. Scores are obtained by numerical differentiation
of the observation-level log likelihood.


{marker models}{...}
{title:Models}

{pstd}
For panel i and period t, y(it) = mu_i + x(it)'b [+ lambda g(h(it))] + e(it), e(it) = sqrt(h(it)) z(it),
with z(it) i.i.d. standard normal or standardized Student t. omega(it) = exp(omega_i + z(it)'d).

{p2colset 5 20 22 2}{...}
{p2col:{cmd:garch}}h = omega + sum a_j e(t-j)^2 + sum b_j h(t-j){p_end}
{p2col:{cmd:gjr}}adds gamma * e(t-1)^2 * 1[e(t-1)<0]{p_end}
{p2col:{cmd:egarch}}ln h = omega_i + z'd + alpha(|z(t-1)| - E|z|) + gamma z(t-1) + beta ln h(t-1){p_end}
{p2col:{cmd:aparch}}h^(delta/2) = omega + alpha(|e(t-1)| - gamma e(t-1))^delta + beta h(t-1)^(delta/2){p_end}
{p2col:{cmd:stgarch}}h = exp(omega_i + z'd + psi F) + (alpha + gammaF F) e(t-1)^2 + (beta + betaF F) h(t-1),
with F logistic 1/(1+exp(-kappa(s-c))), exponential 1-exp(-kappa(s-c)^2) or threshold 1[s<=c]{p_end}
{p2col:{cmd:figarch}}h = omega/(1-beta) + [1 - (1-phi L)(1-L)^d/(1-beta L)] e^2 (Baillie et al. 1996){p_end}
{p2col:{cmd:midas}}h = tau g; g = (1-alpha-beta) + alpha e(t-1)^2/tau + beta g(t-1);
ln tau = m_i + sum_j theta_j sum_k phi_k(w) X_j(i,s-k), Beta weights{p_end}
{p2col:{cmd:realized}}ln h = omega_i + beta ln h(t-1) + gamma ln x(t-1);
ln x = xi + phi ln h + tau1 z + tau2 (z^2 - 1) + u (Hansen et al. 2012){p_end}
{p2colreset}{...}

{pstd}
Recursions start from the panel's own residual variance (backcasting). Panels may start and end
at different dates; at interior gaps the recursion continues from the last observed values.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Volatility dynamics.} After estimation the output reports the persistence of the variance
process with a delta-method standard error, a one-sided test of persistence = 1 and the
half-life ln(0.5)/ln(persistence). Persistence is sum(alpha)+sum(beta) (+gamma/2 for GJR,
+rho for spatial terms), beta (EGARCH), beta + alpha E(|z|-gamma z)^delta (APARCH, Gaussian
moment), alpha+beta (MIDAS), beta + gamma phi (realized GARCH), and alpha + beta evaluated at the
average transition (ST-GARCH).

{pstd}
{bf:Computation.} Estimation is by Mata's {cmd:optimize()} with numerical derivatives. If
Newton-Raphson stops, the command switches to BFGS and then polishes with Newton-Raphson.
With {cmd:vfe} and many panels, {cmd:technique(bfgs)} is faster.

{pstd}
{bf:Model selection and testing.} {cmd:e(aic)}, {cmd:e(bic)} and {cmd:e(hqic)} are reported, and {cmd:e(rank)}
is stored so that {helpb lrtest}, {helpb estimates stats} and {helpb hausman} work. For example, {cmd:lrtest}
compares {cmd:vfe} with a common intercept or GJR with GARCH, and {cmd:hausman} compares mean-group and
pooled estimates of the common dynamic parameters (with {cmd:sigmamore}).

{pstd}
{bf:Short panels.} Fixed-effects panel GARCH estimators have an incidental-parameter bias of
order 1/T. {helpb xtvolbc} applies the split-panel jackknife correction.


{marker examples}{...}
{title:Examples}

{pstd}Setup: daily returns {cmd:r} for 20 markets, a regressor {cmd:x} and an uncertainty index {cmd:epu}{p_end}
{phang2}{cmd:. xtset market day}{p_end}

{pstd}Panel GARCH(1,1) with unit variance intercepts and Driscoll-Kraay errors{p_end}
{phang2}{cmd:. xtvol r x, vfe vce(dk)}{p_end}

{pstd}Panel GJR-GARCH with Student t errors{p_end}
{phang2}{cmd:. xtvol r, model(gjr) distribution(t) vce(robust)}{p_end}

{pstd}Variance regressor and its volatility effect{p_end}
{phang2}{cmd:. xtvol r, het(epu) vfe}{p_end}
{phang2}{cmd:. xtvolmargins}{p_end}

{pstd}Mean-group EGARCH{p_end}
{phang2}{cmd:. xtvol r, model(egarch) mg}{p_end}

{pstd}Diagnostics, forecasts and prediction{p_end}
{phang2}{cmd:. xtvolcd, lags(5) reps(199) seed(1)}{p_end}
{phang2}{cmd:. predict h, variance}{p_end}
{phang2}{cmd:. xtvolfcast hf, steps(20)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtvol} stores the following in {cmd:e()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of panels{p_end}
{synopt:{cmd:e(T)}}number of distinct periods{p_end}
{synopt:{cmd:e(ll)}}log likelihood (sum over panels for {cmd:mg}){p_end}
{synopt:{cmd:e(k)}}number of parameters{p_end}
{synopt:{cmd:e(converged)}}1 if converged{p_end}
{synopt:{cmd:e(pers)}, {cmd:e(pers_se)}}persistence and its standard error{p_end}
{synopt:{cmd:e(halflife)}}half-life of a variance shock{p_end}
{synopt:{cmd:e(cthreshold)}}threshold ({cmd:stform(threshold)}){p_end}
{synopt:{cmd:e(dklag)}}Driscoll-Kraay lags{p_end}
{synopt:{cmd:e(rank)}}number of estimated parameters{p_end}
{synopt:{cmd:e(aic)}, {cmd:e(bic)}, {cmd:e(hqic)}}information criteria{p_end}
{synopt:{cmd:e(N_reps)}}usable bootstrap replications{p_end}
{synopt:{cmd:e(N_fail)}, {cmd:e(N_nonstat)}}failed refits and discarded non-stationary draws{p_end}
{synopt:{cmd:e(N_mg)}, {cmd:e(swamy)}, {cmd:e(swamy_df)}}units averaged and homogeneity test ({cmd:mg}){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtvol}{p_end}
{synopt:{cmd:e(cmd2)}}name of the suite command that was run{p_end}
{synopt:{cmd:e(model)}}variance model{p_end}
{synopt:{cmd:e(title)}}title of the estimation{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(xvars)}, {cmd:e(hetvars)}}variables{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}}panel and time variables{p_end}
{synopt:{cmd:e(dist)}, {cmd:e(vce)}, {cmd:e(vcetype)}}distribution and variance estimator{p_end}
{synopt:{cmd:e(xvvars)}, {cmd:e(xvopts)}}specification used by postestimation commands{p_end}
{synopt:{cmd:e(predict)}}{cmd:xtvol_p}{p_end}
{synopt:{cmd:e(bstype)}, {cmd:e(bs_scheme)}}bootstrap type and resampling scheme{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficients and variance{p_end}
{synopt:{cmd:e(ids)}}panel identifiers in the order used for {cmd:vfe} and {cmd:mg}{p_end}
{synopt:{cmd:e(B_i)}}unit-by-unit estimates ({cmd:mg}){p_end}
{synopt:{cmd:e(ci_percentile)}}bootstrap percentile intervals{p_end}
{synopt:{cmd:e(ci_bc)}}bias-corrected bootstrap percentile intervals{p_end}
{synopt:{cmd:e(bs_bias)}}bootstrap estimate of bias, mean(b*) - b{p_end}
{synopt:{cmd:e(b_boot)}}bootstrap parameter draws (one row per usable replication){p_end}

{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks estimation sample{p_end}


{marker references}{...}
{title:References}

{phang}Baillie, R. T., T. Bollerslev, and H. O. Mikkelsen. 1996. Fractionally integrated generalized
autoregressive conditional heteroskedasticity. {it:Journal of Econometrics} 74: 3-30.{p_end}
{phang}Cermeno, R., and K. B. Grier. 2006. Conditional heteroskedasticity and cross-sectional
dependence in panel data: An empirical study of inflation uncertainty in the G7 countries.
In {it:Panel Data Econometrics: Theoretical Contributions and Empirical Applications}, ed.
B. H. Baltagi. Amsterdam: Elsevier.{p_end}
{phang}Ding, Z., C. W. J. Granger, and R. F. Engle. 1993. A long memory property of stock market
returns and a new model. {it:Journal of Empirical Finance} 1: 83-106.{p_end}
{phang}Driscoll, J. C., and A. C. Kraay. 1998. Consistent covariance matrix estimation with
spatially dependent panel data. {it:Review of Economics and Statistics} 80: 549-560.{p_end}
{phang}Engle, R. F., E. Ghysels, and B. Sohn. 2013. Stock market volatility and macroeconomic
fundamentals. {it:Review of Economics and Statistics} 95: 776-797.{p_end}
{phang}Glosten, L. R., R. Jagannathan, and D. E. Runkle. 1993. On the relation between the expected
value and the volatility of the nominal excess return on stocks. {it:Journal of Finance} 48: 1779-1801.{p_end}
{phang}Hansen, P. R., Z. Huang, and H. H. Shek. 2012. Realized GARCH: A joint model for returns and
realized measures of volatility. {it:Journal of Applied Econometrics} 27: 877-906.{p_end}
{phang}Lee, J. 2010. The link between output growth and volatility: Evidence from a GARCH model with
panel data. {it:Economics Letters} 106: 143-145.{p_end}
{phang}Nelson, D. B. 1991. Conditional heteroskedasticity in asset returns: A new approach.
{it:Econometrica} 59: 347-370.{p_end}
{phang}Pascual, L., J. Romo, and E. Ruiz. 2006. Bootstrap prediction for returns and volatilities in GARCH
models. {it:Computational Statistics and Data Analysis} 50: 2293-2312.{p_end}
{phang}Pesaran, M. H., and R. Smith. 1995. Estimating long-run relationships from dynamic
heterogeneous panels. {it:Journal of Econometrics} 68: 79-113.{p_end}
{phang}Zakoian, J.-M. 1994. Threshold heteroskedastic models. {it:Journal of Economic Dynamics and
Control} 18: 931-955.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
