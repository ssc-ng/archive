{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtxdiff" "help xtxdiff"}{...}
{vieweralsosee "xtxdiffselect" "help xtxdiffselect"}{...}
{vieweralsosee "xdiffar" "help xdiffar"}{...}
{vieweralsosee "xtxdiffplot" "help xtxdiffplot"}{...}
{viewerjumpto "Overview" "xtxdiff_methods##overview"}{...}
{viewerjumpto "PFAE (xtxdiff)" "xtxdiff_methods##pfae"}{...}
{viewerjumpto "Regression with AR errors" "xtxdiff_methods##ghs"}{...}
{viewerjumpto "Lag selection (xtxdiffselect)" "xtxdiff_methods##select"}{...}
{viewerjumpto "Time series (xdiffar)" "xtxdiff_methods##xdiffar"}{...}
{viewerjumpto "Design decisions" "xtxdiff_methods##decisions"}{...}
{viewerjumpto "Validation" "xtxdiff_methods##validation"}{...}
{viewerjumpto "References" "xtxdiff_methods##references"}{...}
{viewerjumpto "Author" "xtxdiff_methods##author"}{...}
{viewerjumpto "Also see" "xtxdiff_methods##alsosee"}{...}
{title:Title}

{phang}
{bf:xtxdiff methods} {hline 2} Equations, design decisions and validation of the xtxdiff package

{pstd}{it:Pages:} {help xtxdiff} {c |} {bf:methods} {c |} {help xtxdiffselect}
{c |} {help xdiffar} {c |} {help xtxdiffplot}{p_end}


{marker overview}{...}
{title:Overview}

{pstd}
This page maps every number printed by the package to the equation of the paper it comes from, lists the
choices the papers leave open and how they were made, and records the checks run on the code. Equation
numbers refer to the published versions: Han, Phillips & Sul (2014) [HPS14], Greenaway-McGrevy, Han & Sul
(2014) [GHS14], Han, Phillips & Sul (2017) [HPS17] and Han, Phillips & Sul (2011) [HPS11].


{marker pfae}{...}
{title:PFAE (xtxdiff without regressors)}

{p2colset 6 22 24 2}{...}
{p2col:HPS14 (13)}y_it - y_is = sum_k rho_k (y_i,t-k - y_i,s+k) + (e_it - e*_is): the X-differenced
equation; the backward error e*_is is uncorrelated with the regressors when s <= t-p-1.{p_end}
{p2col:HPS14 (14)}Z_i,ts = (y_i,t-1 - y_i,s+1, ..., y_i,t-p - y_i,s+p)', ytil_i,ts = y_it - y_is.{p_end}
{p2col:HPS14 (15)}PFAE = [sum_i sum_t sum_s Z Z']{c 94}(-1) sum_i sum_t sum_s Z ytil, over t = p+2..T,
s = 1..t-p-1 (published) or t = 2p+2..T, s = 1..t-2p-1 (2010 working paper, option {cmd:wp}).{p_end}
{p2col:HPS14 (16)}the PFAE is a weighted average of the estimators from each X-difference gap; the weights
are stored in {cmd:e(lagest)} and drawn by {cmd:xtxdiffplot lags}.{p_end}
{p2col:HPS14 (19)}V = A{c 94}(-1) (sum_i eta_i eta_i') A{c 94}(-1), eta_i = sum_t sum_s Z (ytil - Z' rho),
A = sum Z Z': robust to heteroskedasticity and to the correlation between pairs of the same unit.{p_end}
{p2col:Section 5.III}tests and intervals with t(n-1) critical values, following Hansen (2007).{p_end}
{p2col:HPS14 (24)}PFAE+ = rho - (1 - gamma)(rho - rho_LSDV - 3/T), gamma = 5/8, rho_LSDV the within
estimator on t = 3..T; Var = 8.325/(n T{c 94}2) at rho = 1 (option {cmd:plus}).{p_end}
{p2col:Remark 3}alpha_i = mean over t of y_it - sum rho_j y_i,t-j; sigma2_e from the deviations of that
residual from alpha_i, with n + p degrees of freedom removed.{p_end}
{p2colreset}{...}


{marker ghs}{...}
{title:Regression with AR(p) errors (xtxdiff with regressors)}

{p2colset 6 22 24 2}{...}
{p2col:GHS14 step 1}within (LSDV) estimate of beta; residuals v_it = y_it - x_it' beta (the fixed effect
needs no estimate: X-differencing removes it).{p_end}
{p2col:GHS14 step 2}PFAE of the AR(p) on v_it, with the robust variance (19) treating beta as known.{p_end}
{p2col:GHS14 (4)}Cochrane-Orcutt: within regression of y_it - sum rho_j y_i,t-j on
x_it - sum rho_j x_i,t-j, t > p ({cmd:method(co)}).{p_end}
{p2col:GHS14 Appendix}first-difference GLS: the covariance of the differenced AR(p) error is built from the
autocovariances implied by rho (Yule-Walker recursion), the model is first-differenced, and GLS is applied
unit by unit ({cmd:method(fgls)}); it needs sum rho < 1.{p_end}
{p2colreset}{...}


{marker select}{...}
{title:Lag selection (xtxdiffselect)}

{p2colset 6 22 24 2}{...}
{p2col:HPS17 (3)-(4)}IC0(k) = ln sigma2_k + k ln(nT_k)/nT_k: inconsistent, overfits with probability 1/2
(Theorem 1).{p_end}
{p2col:HPS17}IC1(k) = ln sigma2_k + k ln(sqrt(nT_k))/sqrt(nT_k); IC2(k): the BIC with all k fitted on the
rows of AR(kmax).{p_end}
{p2col:HPS17 (5)-(6)}GS: the largest k with |t_k| >= d, d = invnormal(1 - a/2),
a = exp(ln(0.25) sqrt(nT)/10).{p_end}
{p2col:HPS14 WP (26)-(28)}the 2010 working-paper BIC on the pairs t >= 2kmax+2, s <= t-2kmax-1.{p_end}
{p2colreset}{...}


{marker xdiffar}{...}
{title:Time series (xdiffar)}

{p2colset 6 22 24 2}{...}
{p2col:HPS11 (9)}rho_l = sum (y_t-1 - y_t-1-l)(y_t - y_t-2-l) / sum (y_t-1 - y_t-1-l){c 94}2, t = 3+l..n.{p_end}
{p2col:HPS11 (10)}sqrt(n_l)(rho_l - rho) => N(0, 2(1+rho)/S_l(rho)), S_l = sum_{j<l} rho{c 94}j, n_l = n-2-l.{p_end}
{p2col:HPS11 (12)}FAE: numerator and denominator summed over l = 1..n-3.{p_end}
{p2col:HPS11 (13)}FAE = OLS slope + n0{c 94}(-1) sum y_t-1{c 94}2 / sum ytil{c 94}2 + [y_1 y_2 - n0{c 94}(-1)(y_1+y_2) sum y_t-1] / sum ytil{c 94}2,
n0 = n-2: used to compute the FAE in O(n).{p_end}
{p2col:HPS11 (18)-(19)}PAE over l = 1..L and its variance 2(1+rho) V_L(rho) / (n Sbar_L(rho)).{p_end}
{p2col:HPS11 (15)}the FAE limit depends on the local-to-unity parameter; the interval inverts the FAE
distribution as in Stock (1991).{p_end}
{p2colreset}{...}


{marker decisions}{...}
{title:Design decisions}

{phang}
1. {bf:Stacking.} The 2010 working paper stacks s <= t-2p-1 over t >= 2p+2; the published version stacks
every s <= t-p-1 over t >= p+2, which uses more rows. The two coincide for p = 1. A replication of the
papers' Table 3 (AR(2), n = 100, T = 10) reproduced the variance of each version (for example 1.33e-3
published vs 1.67e-3 working paper at rho_1 = 0.5). The default is the published stacking; {cmd:wp} gives
the other.{p_end}

{phang}
2. {bf:Variance.} Eq. (19) without a small-sample factor; t(n-1) critical values (Hansen 2007).
{cmd:regress} on the stacked pairs with {cmd:vce(cluster id)} gives the same coefficients and standard
errors larger by exactly sqrt[(n/(n-1))(N-1)/(N-k)], its finite-sample factor.{p_end}

{phang}
3. {bf:PFAE+} is offered for the AR(1) only, with a warning: its variance formula holds at rho = 1 and its
bias correction 3/T is asymptotic. In a panel with T = 8 and rho = 1 it gave 0.976 while the PFAE gave
0.995.{p_end}

{phang}
4. {bf:Lag selection with X-differencing.} HPS17 apply the criteria to the X-differenced regression
(their Tables 5-6) without writing sigma2_k and nT for that case. The package uses
sigma2_k = SSR_k / (2 x stacked rows), since Var(e_t - e*_s) = 2 sigma{c 94}2, and nT_k = the number of (i, t)
observations entering the AR(k) equation; IC2 fits every k on the rows of AR(kmax); GS uses the robust t of
eq. (19). The default rule is GS, the best in their Table 5.{p_end}

{phang}
5. {bf:Unbalanced panels and gaps.} A pair (t, s) of unit i enters when y_it, y_is and the 2p regressor
values are all observed.{p_end}

{phang}
6. {bf:Regressors.} The variance of rho treats beta as known (GHS14). {cmd:iterate(#)} recomputes the
residuals from the step-3 beta and repeats steps 2-3. Beta uses t(df) of the within regression after the
Cochrane-Orcutt step and the normal after FGLS.{p_end}

{phang}
7. {bf:FAE interval.} Rather than simulating the continuous-time limit (15) on a grid of the local-to-unity
parameter c and mapping c to rho = 1 + c/n, {cmd:xdiffar} simulates the FAE itself at the sample size n on a
grid of rho <= 1 (Gaussian shocks, y_0 = 0). This is the finite-sample version of the same inversion, it
needs no mapping, and it covers both the stationary and the local-to-unity region. The interval is
restricted to rho <= 1, the parameter space of the paper; rho = -1 is excluded, as in the paper.{p_end}

{phang}
8. {bf:PAE bandwidth.} L = ceil(sqrt(n)) by default, which satisfies the paper's rate condition
L/n -> 0.{p_end}


{marker validation}{...}
{title:Validation}

{pstd}
Every estimator was reproduced by an independent implementation written from the equations (NumPy), on
the same data:

{p2colset 6 44 46 2}{...}
{p2col:PFAE, AR(2), published stacking}(0.4813597587, -0.1579295876), s.e. (0.0397698918, 0.0427179985):
equal to 1e-10{p_end}
{p2col:PFAE, AR(2), working-paper stacking}(0.4622911597, -0.1505232812): equal to 1e-10{p_end}
{p2col:PFAE, AR(1)}0.4584937678, s.e. 0.0340743289: equal to 1e-10{p_end}
{p2col:PFAE on residuals; FGLS beta}0.4325460603; 1.5298717947: equal to 1e-10{p_end}
{p2col:Stacked {cmd:regress}}same coefficients; s.e. ratio sqrt(60/59) as expected{p_end}
{p2col:IC0, IC1, IC2, WP, t_k}equal to 8 decimals{p_end}
{p2col:FAE identity (13)}differs from the direct sum over all l by 7e-16{p_end}
{p2col:Single-lag estimator}equal to {cmd:regress} to 1e-16{p_end}
{p2colreset}{...}

{pstd}
Recovery of the truth: with n = 4000 and T = 8, the AR(2) PFAE gave (0.500, -0.198) for (0.5, -0.2) and
0.995 for a unit root. On an AR(2) panel all of IC0, IC2, WP and GS chose 2 and IC1 chose 1 (the
underfitting described in HPS17, Remark 2). Over 200 series of length 100, the 95% FAE interval covered the
true rho in 92.5% (rho = 1) and 94% (rho = 0.9) of samples, the PAE interval in 96.5% and 95%.


{marker references}{...}
{title:References}

{phang}
Greenaway-McGrevy, R., Han, C. and Sul, D. 2014. Efficient estimation and inference for difference-in-difference
regressions with persistent errors. {it:Advances in Econometrics} 33: 281-302.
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

{phang}
Stock, J. H. 1991. Confidence intervals for the largest autoregressive root in U.S. macroeconomic time series.
{it:Journal of Monetary Economics} 28: 435-459.
{browse "https://doi.org/10.1016/0304-3932(91)90034-L":doi:10.1016/0304-3932(91)90034-L}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtxdiff}, {helpb xtxdiffselect}, {helpb xdiffar}, {helpb xtxdiffplot}{p_end}
