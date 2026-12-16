{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier" "help lpfrontier"}{...}
{vieweralsosee "lpfrontier methods" "help lpfrontier_methods"}{...}
{vieweralsosee "lpavg" "help lpavg"}{...}
{vieweralsosee "lpgmm" "help lpgmm"}{...}
{vieweralsosee "xtlpcd" "help xtlpcd"}{...}
{vieweralsosee "xtmrlp" "help xtmrlp"}{...}
{vieweralsosee "lpfrontierplot" "help lpfrontierplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{viewerjumpto "Syntax" "lpdr##syntax"}{...}
{viewerjumpto "Description" "lpdr##description"}{...}
{viewerjumpto "Options" "lpdr##options"}{...}
{viewerjumpto "Interpreting the output" "lpdr##output"}{...}
{viewerjumpto "Remarks" "lpdr##remarks"}{...}
{viewerjumpto "Stored results" "lpdr##results"}{...}
{viewerjumpto "Examples" "lpdr##examples"}{...}
{viewerjumpto "References" "lpdr##references"}{...}
{viewerjumpto "Also see" "lpdr##alsosee"}{...}
{title:Title}

{phang}
{bf:lpdr} {hline 2} Semiparametric doubly robust local projections with NLO cross-fitting

{pstd}{it:Pages:} {help lpfrontier:overview} {c |} {help lpfrontier_methods:methods} {c |} {help lpavg} {c |} {bf:lpdr}
{c |} {help lpgmm} {c |} {help xtlpcd} {c |} {help xtmrlp} {c |} {help lpfrontierplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:lpdr} {it:yvar} {it:xvar} {ifin} [{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt h:orizon(#)}}maximum horizon; default {cmd:6}{p_end}
{synopt:{opt del:ta(#)}}size of the shock to {it:xvar}; default {cmd:1}{p_end}
{synopt:{opt l:ags(#)}}lags of {it:xvar} and {it:yvar} in z(t-1); default {cmd:1}{p_end}
{synopt:{opt cont:rols(varlist)}}further predetermined controls (time-series operators allowed){p_end}
{synopt:{opt st:ate(varname)}}0/1 state S(t-1); estimate the conditional response in each state{p_end}
{syntab:Learners}
{synopt:{opt b:locks(#)}}number K of contiguous blocks for NLO cross-fitting; default {cmd:10}, at least 4{p_end}
{synopt:{opt maxd:eg(#)}}largest total degree of the Hermite series for g, chosen by AIC; default {cmd:2}{p_end}
{synopt:{opt rdeg(#)}}total degree of the Hermite dictionary for the Riesz representer; default {cmd:2}{p_end}
{syntab:Reporting}
{synopt:{opt nolp}}do not compute the linear (or state-dependent) LP comparator{p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt gr:aph}}draw the response (calls {helpb lpfrontierplot}){p_end}
{synopt:{opt name(string)}, {opt ti:tle(string)}}graph name and title{p_end}
{synoptline}
{pstd}
The data must be {helpb tsset}; the sample must be a contiguous block of periods.


{marker description}{...}
{title:Description}

{pstd}
{cmd:lpdr} estimates the average response of {it:yvar} at horizon {it:h} to a shock of size delta in
the structural innovation of {it:xvar},

{p 8 8 2}ARF_h(delta) = E[ g_h(x_t + delta, z_{t-1}) - g_h(x_t, z_{t-1}) ],   g_h(x,z) = E(y_{t+h} | x_t = x, z_{t-1} = z),

{pstd}
(Gon{c c,}alves, Herrera, Kilian, Pesavento & Kelanemer Holban 2026, Proposition 4.1). The estimator
solves the doubly robust moment of eq. (6),

{p 8 8 2}psi = g(x+delta,z) - g(x,z) - theta + alpha(x,z)(y_{t+h} - g(x,z)),

{pstd}
in which the Riesz representer alpha(x,z) = [f(x-delta|z) - f(x|z)]/f(x|z) corrects the
first-order bias of the plug-in estimator. Both nuisance functions are fitted with
neighbours-left-out (NLO) cross-fitting: the sample is split into K contiguous blocks and the
learners for block l are trained on all blocks except l-1, l and l+1, so that training and
evaluation sets are separated in time (Semenova et al. 2023). Standard errors are HAC (Bartlett
kernel, Andrews 1991 automatic bandwidth) of the cross-fitted influence function (Theorem 5.1).

{pstd}
With {opt state()}, the estimator is applied separately to the periods with S(t-1)=1 and S(t-1)=0,
giving the conditional average response of Definition 3 and Proposition 6.1. The comparator is
then the state-dependent LP with state-by-covariate interactions (sec. 7.2).


{marker options}{...}
{title:Options}

{phang}
{opt delta(#)} is the size of the shock, in units of {it:xvar}. The response is not linear in delta
when the model is nonlinear, so report the delta you care about (one standard deviation is common).

{phang}
{opt blocks(#)} sets K. The paper uses K=20 in the nonlinear-regressor design and K=10 in the
state-dependent design. Each block should contain at least about 40 observations.

{phang}
{opt maxdeg(#)} and {opt rdeg(#)} follow sec. 7 of the paper: g is a Hermite series in the
standardised (x, z) whose total degree is chosen by AIC up to {opt maxdeg()}; alpha is a Lasso
minimum-distance fit on the Hermite dictionary of degree {opt rdeg()} (Chernozhukov, Newey & Singh
2022, App. A).

{phang}
{opt state(varname)} must be a 0/1 variable dated t-1, for example {cmd:gen S = L.y > 0}.


{marker output}{...}
{title:Interpreting the output}

{pstd}
For each horizon the table gives the DR-NLO estimate with stars, its HAC standard error and
interval, then the linear LP (or SD-LP) estimate scaled by delta, the number of observations and
{it:deg}, the mean AIC-selected degree of g across folds. A gap between DR-NLO and linear LP that
exceeds the standard errors is evidence that the linear LP is misspecified for the average
response; the paper uses exactly this comparison as a diagnostic.


{marker remarks}{...}
{title:Remarks}

{pstd}
The Lasso penalty is r_L = c1 Phi^{-1}(1 - c2/(2p))/sqrt(n) with (c1,c2,c3) = (1, .1, .1); the
loadings are the square roots of the empirical second moments of b(x)b(x)'rho - m(W,b), plus .2,
iterated at most 10 times with warm starts; the intercept loading is scaled by c3. The coordinate
descent uses the soft-thresholding update of App. A.2.

{pstd}
Identification requires an additive structural shock in x (eq. 1). Bounded Riesz representers
hold for Student-t shocks but not for Gaussian shocks (Assumption 2(i)); in practice the estimator
works well in both. Coverage is below nominal in samples of a few hundred and improves with T, as
in the paper's Figures 2 and 5.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:lpdr} stores the following in {cmd:e()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}observations{p_end}
{synopt:{cmd:e(H)}, {cmd:e(delta)}}maximum horizon, shock size{p_end}
{synopt:{cmd:e(blocks)}}K{p_end}
{synopt:{cmd:e(maxdeg)}, {cmd:e(rdeg)}}series degrees{p_end}
{synopt:{cmd:e(lags)}, {cmd:e(lp)}, {cmd:e(level)}}lags, comparator flag, level{p_end}
{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:lpdr}{p_end}
{synopt:{cmd:e(response)}, {cmd:e(impulse)}}variables{p_end}
{synopt:{cmd:e(controls)}, {cmd:e(state)}}controls z(t-1), state variable{p_end}
{p2col 5 18 22 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}DR-NLO responses (equations S1: and S0: with {opt state()}){p_end}
{synopt:{cmd:e(irf)}}(H+1) x 13: h, b, se, lo, hi, b_lp, se_lp, lo_lp, hi_lp, N, deg, bw, bw_lp;
the S(t-1)=1 state with {opt state()}{p_end}
{synopt:{cmd:e(irf1)}, {cmd:e(irf0)}}the two states, with {opt state()}{p_end}
{p2col 5 18 22 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker examples}{...}
{title:Examples}

{pstd}Sign nonlinearity: simulate the design of sec. 7.1 with the ancillary do-file, then{p_end}
{phang2}{cmd:. lpdr y x, horizon(6) blocks(20)}{p_end}
{phang2}{cmd:. lpfrontierplot irf}{p_end}

{pstd}State dependence (sec. 7.2):{p_end}
{phang2}{cmd:. generate byte S = L.y > 0 if !missing(L.y)}{p_end}
{phang2}{cmd:. lpdr y x, horizon(8) blocks(10) state(S)}{p_end}
{phang2}{cmd:. lpfrontierplot all}{p_end}

{pstd}Real data:{p_end}
{phang2}{cmd:. webuse lutkepohl2, clear}{p_end}
{phang2}{cmd:. lpdr dln_consump dln_inc, horizon(4) blocks(4) delta(.01)}{p_end}


{marker references}{...}
{title:References}

{phang}
Gon{c c,}alves, S., A. M. Herrera, L. Kilian, E. Pesavento, and I. Kelanemer Holban. 2026.
Semiparametric local projections. arXiv:2606.13519.
{browse "https://doi.org/10.48550/arXiv.2606.13519"}.

{phang}
Chernozhukov, V., W. K. Newey, and R. Singh. 2022. Automatic debiased machine learning of causal
and structural effects. {it:Econometrica} 90: 967{c -}1027. {browse "https://doi.org/10.3982/ECTA18515"}.

{phang}
Semenova, V., M. Goldman, V. Chernozhukov, and M. Taddy. 2023. Inference on heterogeneous treatment
effects in high-dimensional dynamic panels under weak dependence. {it:Quantitative Economics} 14:
471{c -}510. {browse "https://doi.org/10.3982/QE1670"}.

{phang}
Andrews, D. W. K. 1991. Heteroskedasticity and autocorrelation consistent covariance matrix
estimation. {it:Econometrica} 59: 817{c -}858. {browse "https://doi.org/10.2307/2938229"}.


{title:Author}

{pstd}
Dr Merwan Roudane, merwanroudane920@gmail.com, {browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier:lpfrontier}, {help lpfrontier_methods:lpfrontier methods}, {helpb lpavg}, {helpb lpgmm},
{helpb xtlpcd}, {helpb xtmrlp}, {helpb lpfrontierplot}{p_end}
