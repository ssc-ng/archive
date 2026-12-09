{smcl}
{* *! 1.1.0 07Dec2026}{...}
{* *! 1.0.0 10Jun2026}{...}
{title:Title}

{phang}
{bf:poissark} {hline 2} Poisson regression with integer-valued autoregressive-corrected standard errors


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:poissark}
{depvar}
[{indepvars}]
{ifin}
{cmd:,}
{cmd:lag(}{it:#}{cmd:)}
[{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opt lag(#)}}set maximum lag order of autocorrelation{p_end}
{synopt:{opt off:set(varname)}}include {it:varname} in model with coefficient constrained to 1{p_end}
{synopt:{opt exp:osure(varname)}}include ln({it:varname}) in model with coefficient constrained to 1{p_end}
{synopt:{opt nocons:tant}}suppress constant term{p_end}

{syntab:Reporting}
{synopt:{opt irr}}report incidence-rate ratios{p_end}
{synopt:{opt l:evel(#)}}set confidence level; default is {cmd:level(95)}{p_end}
{synopt:{opt coefl:egend}}display legend instead of statistics{p_end}
{synopt:{opt nol:og}}suppress iteration log{p_end}

{syntab:Convergence}
{synopt:{opt tol:erance(#)}}convergence criterion; default is {cmd:tolerance(1e-6)}{p_end}
{synopt:{opt iter:ate(#)}}maximum CLS iterations; default is {cmd:iterate(250)}{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}
* {opt lag(#)} is required.
{p_end}
{p 4 6 2}
You must {cmd:tsset} your data before using {cmd:poissark}; see {helpb tsset}.{p_end}
{p 4 6 2}
Factor variables are allowed in {it:indepvars}; see {helpb fvvarlist}.{p_end}
{p 4 6 2}
Time-series operators are allowed in {it:depvar} and {it:indepvars}; see {helpb tsvarlist}.{p_end}
{p 4 6 2}
Typing {cmd:poissark} without arguments replays the last estimation results.{p_end}



{p 4 6 2}
The following postestimation predict options are available after {cmd:poissark}:{p_end}

{p 8 17 2}
{cmd:predict} {newvar} {ifin} [{cmd:,} {it:statistic}]

{synoptset 17 tabbed}{...}
{synopthdr:statistic}
{synoptline}
{synopt:{opt n}}predicted number of events; the default; equal to exp(xb) if neither
{opt offset()} nor {opt exposure()} was specified; exp(xb+offset) if {opt offset()} was
specified; or exp(xb)*exposure if {opt exposure()} was specified{p_end}
{synopt:{opt ir}}incidence rate exp(xb), ignoring any offset or exposure variable{p_end}
{synopt:{opt xb}}linear prediction xb; equal to xb if neither {opt offset()} nor
{opt exposure()} was specified; xb+offset if {opt offset()} was specified; or
xb+ln(exposure) if {opt exposure()} was specified{p_end}
{synopt:{opt stdp}}standard error of the linear prediction{p_end}
{synopt:{opt pear:son}}Pearson residuals (y - mu)/sqrt(mu), before adjustment for autocorrelation{p_end}
{synopt:{opt ue}}standardized INAR innovation residuals{p_end}
{synoptline}
{p 4 6 2}
{opt n}, {opt ir}, {opt xb}, and {opt stdp} are available both in and out of sample; type
{cmd:predict} {it:...} {cmd:if e(sample)} {it:...} if wanted only for the estimation sample.
{opt pearson} and {opt ue} are calculated only where the dependent variable is non-missing.{p_end}
{p 4 6 2}
{opt pearson} computes (y_t - mu_t)/sqrt(mu_t), where mu_t is the predicted number of events
({opt n}), including any offset or exposure. Because the coefficients are the Poisson maximum
likelihood estimates, these are the same Pearson residuals that would be obtained after
{helpb poisson}. They are standardized by the Poisson variance but not adjusted for serial
correlation, so they show the autocorrelation that the INAR(p) model is meant to account for:
under the model, their autocorrelation at lag {it:k} is approximately the autocorrelation implied
by the estimated thinning parameters. Their sum of squares is the Pearson statistic
{cmd:e(pearson)}, and their sum of squares divided by the residual degrees of freedom is the
dispersion statistic {cmd:e(phi)}, which is close to 1 when the counts are Poisson distributed.{p_end}
{p 4 6 2}
{opt ue} computes [y_t - mu_t - rho_1(y_(t-1) - mu_(t-1)) - ... - rho_p(y_(t-p) - mu_(t-p))]/sqrt(mu_t),
the deviation of each count from its conditional mean given the previous {it:p} counts.
Under a correctly specified INAR(p) model these residuals are serially uncorrelated.
{opt ue} requires an active {helpb tsset} time variable and is set to missing for the
first {it:p} observations of each panel or segment.{p_end}
{p 4 6 2}
Use the {opt nooffset} option to ignore the offset or exposure in predictions for
{opt n} and {opt xb}.{p_end}



{marker description}{...}
{title:Description}

{pstd}
{cmd:poissark} fits Poisson regression models for count time series with
autoregressive errors of order {it:p}. The serial dependence is described by the
integer-valued autoregressive (INAR(p)) model of {help poissark##references:Du and Li (1991)},
which extends the INAR(1) model of {help poissark##references:McKenzie (1985)}
and {help poissark##references:Al-Osh and Alzaid (1987)} to arbitrary order
using independent binomial thinning at each lag. Only positive autocorrelation is 
supported (rho_j >= 0), which is a fundamental constraint
of the binomial thinning mechanism.



{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opt lag(#)} specifies the order of the autoregressive process and must be a positive integer.
{cmd:lag()} must be smaller than the length of the shortest contiguous segment;
{cmd:poissark} returns an error if this condition is not met.

{phang}
{opt off:set(varname)} specifies a variable to be included in the model
with its coefficient constrained to 1.

{phang}
{opt exp:osure(varname)} specifies a variable representing exposure time or
population size. The natural log of {it:varname} is included as an offset.

{phang}
{opt noconstant} suppresses the constant term.


{dlgtab:Reporting}

{phang}
{opt irr} reports exponentiated coefficients as incidence-rate ratios.

{phang}
{opt l:evel(#)} specifies the confidence level as a percentage. Default is
{cmd:level(95)}.

{phang}
{opt coefl:egend}  display legend instead of statistics.

{phang}
{opt nol:og} suppresses the iteration log showing rho values at each CLS iteration.

{dlgtab:Convergence}

{phang}
{opt tol:erance(#)} specifies the convergence criterion for the CLS estimation of the
thinning parameters. Iteration stops when max|rho_new - rho_old| < #. Default is {cmd:tolerance(1e-6)}.

{phang}
{opt iter:ate(#)} specifies the maximum number of CLS iterations allowed before an error is
returned. Default is {cmd:iterate(250)}.



{marker examples}{...}
{title:Examples}

{pstd}Load the example dataset (N=730, single-group ITSA, intervention at t=365):{p_end}
{phang2}{cmd:. use poissark_example, clear}{p_end}
{phang2}{cmd:. tsset t}{p_end}

{pstd}Fit AR(1) model (true rho=0.4):{p_end}
{phang2}{cmd:. poissark y_ar1 t x x_t, lag(1)}{p_end}

{pstd}Fit AR(2) model (true rho1=0.4, rho2=0.2):{p_end}
{phang2}{cmd:. poissark y_ar2 t x x_t, lag(2)}{p_end}

{pstd}Fit AR(3) model (true rho1=0.4, rho2=0.3, rho3=0.2). A warning is displayed because the
estimated drop in level at the intervention is larger than the INAR(3) model allows when the
thinning parameters sum to 0.86, so the implied innovation mean is negative in the first two
post-intervention periods:{p_end}
{phang2}{cmd:. poissark y_ar3 t x x_t, lag(3)}{p_end}

{pstd}Report incidence-rate ratios:{p_end}
{phang2}{cmd:. poissark y_ar1 t x x_t, lag(1) irr}{p_end}

{pstd}Display coefficient legends:{p_end}
{phang2}{cmd:. poissark y_ar2 t x x_t, lag(2) coefl}{p_end}

{pstd}Postestimation -- predicted counts and incidence rates. Because the model has no
{opt offset()} or {opt exposure()}, the predicted counts and incidence rates are identical;
they differ only when an offset or exposure is specified:{p_end}
{phang2}{cmd:. poissark y_ar1 t x x_t, lag(1)}{p_end}
{phang2}{cmd:. predict n_hat}{p_end}
{phang2}{cmd:. predict ir_hat, ir}{p_end}

{pstd}Postestimation -- verify that the INAR adjustment accounts for the autocorrelation.
The Pearson residuals show the serial correlation before adjustment, and the standardized
INAR innovation residuals ({opt ue}) should show none at any lag under a correctly specified
model. Here an AR(1) model is fit to the AR(2) series first, so that the remaining
autocorrelation is visible, and then the AR(2) model:{p_end}
{phang2}{cmd:. poissark y_ar2 t x x_t, lag(1)}{p_end}
{phang2}{cmd:. predict pr, pearson}{p_end}
{phang2}{cmd:. predict ue1, ue}{p_end}
{phang2}{cmd:. poissark y_ar2 t x x_t, lag(2)}{p_end}
{phang2}{cmd:. predict ue2, ue}{p_end}

{pstd}Plot the autocorrelation and partial autocorrelation functions. The Pearson residuals
show substantial autocorrelation, the AR(1) innovations still show some at lag 2, and the
AR(2) innovations should lie within the confidence bands at all lags:{p_end}
{phang2}{cmd:. ac pr}{p_end}
{phang2}{cmd:. pac pr}{p_end}
{phang2}{cmd:. ac ue1}{p_end}
{phang2}{cmd:. pac ue1}{p_end}
{phang2}{cmd:. ac ue2}{p_end}
{phang2}{cmd:. pac ue2}{p_end}

{pstd}Test formally for remaining autocorrelation with {helpb actest} (if installed;
type {cmd:ssc install actest}). The {opt robust} option is specified because the conditional
variance of INAR innovations depends on the previous counts. The null hypothesis of no
autocorrelation should be rejected for the Pearson residuals and the AR(1) innovations, but not
for the AR(2) innovations:{p_end}
{phang2}{cmd:. actest pr, lags(10) robust}{p_end}
{phang2}{cmd:. actest ue1, lags(10) robust}{p_end}
{phang2}{cmd:. actest ue2, lags(10) robust}{p_end}



{marker stored_results}{...}
{title:Stored results}

{pstd}
{cmd:poissark} stores the following in {cmd:e()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(rank)}}rank of variance-covariance matrix{p_end}
{synopt:{cmd:e(df_m)}}model degrees of freedom{p_end}
{synopt:{cmd:e(chi2)}}Wald chi-squared statistic{p_end}
{synopt:{cmd:e(p)}}p-value for Wald chi-squared{p_end}
{synopt:{cmd:e(ll)}}Poisson log likelihood at final beta estimates{p_end}
{synopt:{cmd:e(deviance)}}deviance{p_end}
{synopt:{cmd:e(pearson)}}Pearson chi-squared{p_end}
{synopt:{cmd:e(phi)}}Pearson dispersion statistic used to scale {cmd:e(V)}{p_end}
{synopt:{cmd:e(N_neglam)}}number of observations with a negative implied innovation mean{p_end}
{synopt:{cmd:e(iterations)}}number of CLS iterations to convergence{p_end}
{synopt:{cmd:e(tolerance)}}convergence tolerance{p_end}
{synopt:{cmd:e(ngaps)}}number of gaps in sample (includes panel changes){p_end}
{synopt:{cmd:e(p_lag)}}order of the INAR process{p_end}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:poissark}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(title)}}title in estimation output{p_end}
{synopt:{cmd:e(depvar)}}name of dependent variable{p_end}
{synopt:{cmd:e(timevar)}}name of time variable{p_end}
{synopt:{cmd:e(panelvar)}}name of panel variable (if panel data){p_end}
{synopt:{cmd:e(vce)}}{it:vcetype}{p_end}
{synopt:{cmd:e(vcetype)}}{cmd:INAR-corrected} (integer-valued autoregressive-corrected){p_end}
{synopt:{cmd:e(predict)}}{cmd:poissark_p}{p_end}
{synopt:{cmd:e(noconstant)}}{cmd:noconstant}, if specified{p_end}
{synopt:{cmd:e(offset)}}offset, or ln({it:varname}) if {cmd:exposure()} specified{p_end}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}coefficient vector{p_end}
{synopt:{cmd:e(V)}}integer-valued autoregressive (INAR)-corrected variance-covariance matrix{p_end}
{synopt:{cmd:e(rho)}}CLS thinning parameter estimates (1 x p){p_end}
{synopt:{cmd:e(serho)}}standard errors of thinning parameter estimates (1 x p){p_end}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks estimation sample{p_end}



{marker references}{...}
{title:References}

{phang}
Al-Osh, M.A. and A.A. Alzaid. 1987. First-order integer-valued autoregressive
(INAR(1)) process. {it:Journal of Time Series Analysis} 8(3): 261-275.

{phang}
Davis, R.A., W.T.M. Dunsmuir, and S.B. Streett. 2003. Observation-driven models for Poisson counts.
{it:Biometrika} 90(4): 777-790.

{phang}
Davis, R.A., W.T.M. Dunsmuir, and Y. Wang. 2000. On autocorrelation in a Poisson regression model.
{it:Biometrika} 87(3): 491-505.

{phang}
Du, J.G. and Y. Li. 1991. The integer-valued autoregressive (INAR(p)) model.
{it:Journal of Time Series Analysis} 12(2): 129-142.

{phang}
Klimko, L.A. and P.I. Nelson. 1978. On conditional least squares estimation
for stochastic processes. {it:Annals of Statistics} 6(3): 629-642.

{phang}
McCullagh, P. and J.A. Nelder. 1989. {it:Generalized Linear Models}. 2nd ed. London: Chapman & Hall.

{phang}
McKenzie, E. 1985. Some simple models for discrete variate time series.
{it:Journal of the American Water Resources Association} 21(4): 645-650.

{phang}
Wooldridge, J.M. 2010. {it:Econometric Analysis of Cross Section and Panel Data}. 2nd ed.
Cambridge, MA: MIT Press.

{phang}
Zeger, S.L. 1988. A regression model for time series of counts. {it:Biometrika} 75(4): 621-629.



{marker author}{...}
{title:Author}

{pstd}
Ariel Linden{break}
Linden Consulting Group, LLC{break}
alinden@lindenconsulting.org{break}



{title:Citation of {cmd:poissark}}

{p 4 8 2}{cmd:poissark} is not an official Stata command. It is a free contribution
to the research community, like a paper. Please cite it as such: {p_end}

{p 4 8 2}
Linden, Ariel. 2026. POISSARK: Stata module for computing Poisson regression with integer-valued autoregressive-corrected standard errors.
Statistical Software Components s459746, Boston College Department of Economics.
{p_end}



{psee}
Online: {helpb poisson}, {helpb praisk}, (if installed), {helpb xtpraisk}, (if installed), {helpb betark}, (if installed), {helpb xtbetark}, (if installed), {helpb qreg_hac}, (if installed), {helpb qregark}, (if installed){p_end}

