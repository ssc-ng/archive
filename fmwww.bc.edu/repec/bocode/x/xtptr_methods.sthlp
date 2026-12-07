{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptr (overview)" "help xtptr"}{...}
{vieweralsosee "xtptr methods" "help xtptr_methods"}{...}
{vieweralsosee "xtptr postestimation" "help xtptr_postestimation"}{...}
{vieweralsosee "xtptrplot (graphs)" "help xtptrplot"}{...}
{viewerjumpto "Model" "xtptr_methods##model"}{...}
{viewerjumpto "Estimation" "xtptr_methods##estimation"}{...}
{viewerjumpto "Multiple thresholds" "xtptr_methods##multiple"}{...}
{viewerjumpto "Tests" "xtptr_methods##tests"}{...}
{viewerjumpto "Confidence sets" "xtptr_methods##ci"}{...}
{viewerjumpto "Kink model" "xtptr_methods##kink"}{...}
{viewerjumpto "Continuity" "xtptr_methods##continuity"}{...}
{viewerjumpto "Step map" "xtptr_methods##map"}{...}
{viewerjumpto "Validation" "xtptr_methods##validation"}{...}
{viewerjumpto "Limitations" "xtptr_methods##limits"}{...}
{viewerjumpto "Author" "xtptr_methods##author"}{...}
{viewerjumpto "Also see" "xtptr_methods##alsosee"}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{bf:xtptr methods} {hline 2}}Equations, algorithms and validation of {helpb xtptr}{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptr:overview} {c |} {bf:methods} {c |} {help xtptr_postestimation:postestimation} {c |} {help xtptrplot:graphs}
{p_end}


{marker model}{...}
{title:1. The threshold model}

{pstd}
Hansen (1999, eq. 1) with m thresholds g_1 < ... < g_m and regime indicators
I_j(q) = 1(g_(j-1) {c 0xb2} q < g_j), with g_0 = -inf and g_(m+1) = +inf:

{p 8 8 2}
y_it = u_i + x_it'b + {c -(}sum over j{c )-} r_it'd_j I_j(q_it) + e_it.

{pstd}
The fixed effects u_i are removed by the within transformation (Hansen 1999, p. 348).
With {cmd:transform(hansen)}, the last period of each unit is then deleted, as in Hansen's
GAUSS/MATLAB code. With {opt absorb()}, further fixed effects are swept out by
alternating projections until the change is below 1e-12 of the scale of the data. This is
exact for unbalanced panels.

{pstd}
{bf:Parameterisation used in the code.} The design [X, R, R 1(q < g_1), ...,
R 1(q < g_m)] spans the same column space as the regime blocks
[X, R I_1, ..., R I_(m+1)], so it gives the same SSR. At each grid point only one
block changes, so the concentrated SSR is S(g) = S_F - b'A^-1b, where F holds
the fixed columns. This is computed for every grid point and every bootstrap replication at
once. The coefficients reported in {cmd:e(b)} come from the regime-block design.


{marker estimation}{...}
{title:2. Estimation of one threshold}

{pstd}
For each g in the grid, the slopes are estimated by OLS on the transformed data. The SSR
S_1(g) (Hansen 1999, eq. 7) is minimised:
g-hat = argmin S_1(g) (eq. 8), and sigma2-hat = S_1(g-hat)/N_eff (eq. 9),
with N_eff = N - n - (absorbed df).

{pstd}
{bf:Grid.} With {cmd:grid(#)} the grid is Hansen's: dd = sorted distinct values of q;
s_k = trim + k/#, k = 0, ..., # - 2#trim; grid point k = dd[floor(s_k nd)]. With
# = 400 and trim = 0.01, this gives 393 points. {cmd:grid(distinct)} uses every distinct value
between the trim quantiles.

{pstd}
{bf:Variance given the thresholds.} Conventional: s2 (D'D)^-1 with
s2 = SSR/(N_eff - k). Robust: HC0, as in Hansen's {cmd:thresh} code. Cluster: the
usual sandwich with the factor G/(G-1) (N-1)/(N-k).


{marker multiple}{...}
{title:3. Multiple thresholds}

{pstd}
{bf:Sequential estimation} (Hansen 1999, Sec. 5; Bai 1997). g_1 minimises S_1.
Given g_1, ..., g_(j-1), g_j minimises S_j(g) over the grid. Points within
trim*# grid positions of a fixed threshold are excluded. The rule nn - qnt < i {c 0xb2} nn + qnt
follows the GAUSS/MATLAB code (the R port of that code is off by one).

{pstd}
{bf:Refinement} (eqs. 19-20). Each threshold is re-estimated with the others fixed, until
no threshold moves (at most 10 passes). {opt norefine} skips this. Hansen's Table 3 reports
the refined estimates.

{pstd}
{bf:Information criteria} (Gonzalo and Pitarakis 2002, eqs. 27-29):
IC(m) = log(S_m/N_eff) + lambda kr(m+1)/N_eff, with lambda = log N (BIC),
2 (AIC), 2 log log N (HQ), 2 log N (BIC2) or 3 log N (BIC3). m-hat = argmin IC(m).
These criteria are consistent when lambda grows slower than N (their Prop. 3.2).


{marker tests}{...}
{title:4. Tests for the number of thresholds}

{pstd}
F_m = (S_(m-1) - S_m)/sigma2-hat_m, with sigma2-hat_m = S_m/N_eff
(Hansen 1999, eqs. 12 and 21). Under H0 the extra threshold is not identified, so the
bootstrap of Hansen (1996) is used:

{p2colset 8 12 14 2}{...}
{p2col:1.}fit the model with m-1 thresholds (H0) and keep its fitted values and residuals;{p_end}
{p2col:2.}generate y* = fitted + residual*, where residual* is drawn by the chosen scheme:
{cmd:resid} resamples whole residual vectors of units (Hansen 1999, Sec. 3.1);
{cmd:wild} uses e_it v_it; {cmd:wildcluster} uses e_it v_i;{p_end}
{p2col:3.}rerun the {bf:whole} sequential search on y*, from m = 0, so the bootstrap statistic
contains the same search as the observed one;{p_end}
{p2col:4.}p = share of F_m* > F_m; the critical values are the 90/95/99%
order statistics.{p_end}
{p2colreset}{...}

{pstd}
Weights v: Rademacher (+-1); Mammen (1993) two-point; Webb (2014/2023) six-point
+-sqrt(1/2), +-1, +-sqrt(3/2), each with probability 1/6; N(0,1); Gamma(4,1/2) - 2, whose
mean is 0, variance 1 and third moment 1 (Liu 1988, Sec. 4).


{marker ci}{...}
{title:5. Confidence sets for a threshold}

{pstd}
{bf:LR} (Hansen 1999, eq. 13; Hansen 2000). LR_j(g) = N_eff (S_j(g)/S_j(g-hat) - 1),
with the other thresholds fixed at their refined values. The set is
{c -(}g: LR_j(g) < c(a){c )-}, c(a) = -2 log(1 - sqrt(level)); for 95%, c = 7.35.

{pstd}
{bf:Heteroskedastic LR} (Hansen 2000, Sec. 3.4). LR is divided by
eta2-hat = E[(d'r)^2 e^2 | q = g]/(sigma2 E[(d'r)^2 | q = g]), estimated by an Epanechnikov
kernel with Hansen's plug-in bandwidth (his {cmd:thr_est} code). If that fails, a quadratic
regression is used. Here d is the jump in the coefficients at g_j.

{pstd}
{bf:Grid bootstrap} (Hidalgo, Lee and Seo 2019, Sec. 4.1, with the scale xi-hat of their eq. 14,
which equals eta2-hat). At each of {opt gbpoints()} values g_l:
(i) y* = a-hat'x(g_l) + e-hat eta, with eta drawn per unit (panel adaptation);
(ii) g* is estimated on y*; (iii) QLR*(g_l)/xi* is computed; (iv) its {opt level()} quantile
F*(g_l) is taken. F* is interpolated linearly over the grid, and the set is
{c -(}g: QLR(g)/xi-hat < F*(g){c )-}. The set is valid whether the model has a jump or a kink.

{pstd}
The full set may be a union of intervals. Lower/Upper in the table give its hull, as in
Hansen's code. The number of pieces is in column 4 of {cmd:e(thresholds)}.


{marker kink}{...}
{title:6. The kink model}

{pstd}
Zhang, Zhou and Jiang (2017, eq. 2.2): y_it = u_i + b_-(x-g)_- +
b_+(x-g)_+ + z'c + e. After the within transformation (eq. 2.3), g-hat minimises
the SSR over the grid (eq. 2.4; Hansen 2017, eq. 5).

{pstd}
{bf:Variance} (ZZJ Thm 2.1; Hansen 2017 Thm 2). theta = (b_-, b_+, c, g);
H = (D, -(b_-1(x<g) + b_+1(x>g))), where D is the transformed design.
G = H'H + M, where M puts sum 1(x<g)e and sum 1(x>g)e in the (b_-, g) and (b_+, g)
cells. This is the second-derivative term of Hansen's {cmd:growth.r}.
V = G^-1 S G^-1, with S = sum of score outer products: by cluster (default),
by observation (robust, with factor N/(N - n - k)) or s2 H'H.

{pstd}
{bf:sup-Wald} (ZZJ eq. 2.5): W(g) = (b_+ - b_-)^2/(R'V(g)R), R = (-1, 1, 0, ..., 0),
over the grid. sup-W = max W(g). ZZJ require V(g) to be nonsingular (their Assumption 6).
Away from g-hat, G is the Hessian at a point that does not minimise the SSR in g, and under
H0 (b_- = b_+) its g-row nearly vanishes after the within transformation. G can then
be indefinite, and R'VR can be close to zero. W(g) is therefore evaluated only where G is
positive definite. The number of such points is in {cmd:e(nW)}. Without this rule, a few
bootstrap draws explode and the sup-Wald p-value loses power.

{pstd}
{bf:sup-F} (Hansen 2017, Sec. 4): T = N_eff(S_0 - S(g-hat))/S(g-hat), where S_0
is the SSR of the linear fixed-effects model.

{pstd}
{bf:Bootstrap} (ZZJ steps i-v; Hansen 2017, Algorithm 1). y* = linear fit + T(e_0 v),
with v ~ N(0,1) by default. Both statistics are recomputed over the whole grid in every
replication.

{pstd}
{bf:Confidence set for g} (Hansen 2017, eq. 13): F_n(g) = N_eff(S(g) - S(g-hat))/S(g-hat) < c.
Here c = chi2(1) quantile, or, with {cmd:ci(boot)}, the bootstrap quantile of F_n*(g-hat) with
y* = kink fit + T(e-hat v) (Algorithm 2).


{marker continuity}{...}
{title:7. Continuity test (research extension)}

{pstd}
Hansen (2017, Sec. 2) states that testing a kink against a jump is an open problem.
{cmd:estat continuity} provides a bootstrap test built on the idea of Hidalgo, Lee and Seo (2019):
compare a model that allows a discontinuity with one that does not, using the same grid.

{p 8 8 2}
unrestricted (jump): y = u_i + b x + d_0 1(x>g) + d_1 x 1(x>g) + z'c + e{break}
restricted (kink): d_0 + d_1 g = 0

{pstd}
sup-LR = N_eff(S_kink - S_jump)/S_jump, where both SSRs are minimised over g.
The bootstrap generates y* = kink fit + T(e-hat v) and recomputes both minima.
No asymptotic theory for this panel version is published, so the test is labelled
as an extension in the output.


{marker map}{...}
{title:8. Step -> equation map}

{p2colset 5 24 26 2}{...}
{p2col:Mata function}Source{p_end}
{p2line}
{p2col:{cmd:_ptr_T}}within transform: Hansen (1999) p. 348; ZZJ (2017) eq. 2.3; Hansen's code for {cmd:transform(hansen)}{p_end}
{p2col:{cmd:_ptr_grid}}Hansen's quantile grid ({cmd:joe_99} code){p_end}
{p2col:{cmd:_ptr_search}}S(g), Hansen (1999) eqs. 7-8{p_end}
{p2col:{cmd:_ptr_excl}}exclusion near fixed thresholds ({cmd:joe_99} code){p_end}
{p2col:{cmd:_ptr_seq}}sequential estimation, Sec. 5; Bai (1997){p_end}
{p2col:{cmd:_ptr_refine}}refinement, eqs. 19-20{p_end}
{p2col:{cmd:_ptr_boottest}}F_m and bootstrap, eqs. 12, 21; Hansen (1996); MacKinnon and Webb (2017){p_end}
{p2col:{cmd:_ptr_w}}weights: Mammen (1993), Webb (2023), Liu (1988){p_end}
{p2col:{cmd:_ptr_eta}}eta2-hat, Hansen (2000) Sec. 3.4; HLS (2019) eq. 14{p_end}
{p2col:{cmd:_ptr_gridboot}}grid bootstrap, HLS (2019) Sec. 4.1{p_end}
{p2col:{cmd:_ptr_main}}IC, Gonzalo and Pitarakis (2002) eqs. 27-29; final fit; CIs{p_end}
{p2col:{cmd:_ptr_kwald}}kink sandwich and W(g), ZZJ Thm 2.1, eq. 2.5{p_end}
{p2col:{cmd:_ptr_kmain}}kink estimation, sup-F, Algorithms 1-2 of Hansen (2017){p_end}
{p2col:{cmd:_ptr_contin}}continuity test (extension){p_end}
{p2colreset}{...}


{marker validation}{...}
{title:9. Validation}

{pstd}
{bf:Hansen (1999), investment data} ({cmd:xtptr_invest.dta}, 565 firms, 1973-1987),
{cmd:transform(hansen)}, against the output of Hansen's own code ({cmd:thresh.out}):

{p2colset 8 40 42 2}{...}
{p2col:SSR S_0, S_1, S_2, S_3}16.591220, 16.517795, 16.459979, 16.450614 (exact){p_end}
{p2col:F_1, F_2, F_3}32.649894, 25.799434, 4.1814091 (exact){p_end}
{p2col:thresholds}0.0157, 0.53616 (refined); 0.33134 (third, unrefined) (exact){p_end}
{p2col:CI for g_1}[0.01392, 0.01806] (exact){p_end}
{p2col:CI for g_2 (double, refined)}[0.53049, 0.56287] (exact){p_end}
{p2col:coefficients, conventional and robust SE}all printed digits (exact){p_end}
{p2col:bootstrap p-values, 300 reps}0.010, 0.033, 0.673 (paper: 0.003, 0.017, 0.723; simulation noise){p_end}
{p2colreset}{...}

{pstd}
{bf:Within transformation.} With {cmd:transform(within)} the SSR at every grid point equals
{cmd:areg} with the same regime dummies to 10 decimals. {cmd:xthreg} (Wang 2015) searches a
different grid. On {cmd:hansen1999.dta}, xtptr finds a lower SSR (17.7816903 at
g = 0.0157, against 17.7818367 at 0.01538 in xthreg).

{pstd}
{bf:Hansen (2017), US debt and growth 1792-2009} (N = 1, the intercept as the fixed effect),
{cmd:gridrange(10 70) grid(601) vce(robust)}:

{p2colset 8 40 42 2}{...}
{p2col:g-hat (s.e.)}43.8 (12.06); paper 43.8 (12.1){p_end}
{p2col:b_1, b_2, rho (s.e.)}0.0335 (0.026), -0.0672 (0.048), 0.279 (0.089); paper 0.033 (0.026), -0.067 (0.048), 0.28 (0.09){p_end}
{p2col:sup-F x 218/217}5.658; paper 5.66; bootstrap p 0.14-0.16 (paper 0.15){p_end}
{p2col:90% set for g, bootstrap c*}[30.8, 70] with c* = 3.27 (paper [30.8, 70.0], 3.3){p_end}
{p2colreset}{...}

{pstd}
The factor 218/217 appears because xtptr divides by N_eff = N - 1 (the fixed effect);
Hansen divides by N.


{marker limits}{...}
{title:10. Limitations}

{phang2}o Regressors must be exogenous; the model is static (no lagged dependent variable).{p_end}
{phang2}o The {cmd:resid} bootstrap needs a balanced panel.{p_end}
{phang2}o The CT homogeneity test of Lee and Wang (2024) is not included. It assumes i.i.d.
data, which a fixed-effects panel does not satisfy.{p_end}
{phang2}o The continuity test has no published panel theory; see section 7.{p_end}
{phang2}o Coefficient inference is conditional on the estimated thresholds. This is valid
asymptotically (super-consistency) but may be optimistic in small samples.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}
xtptr pages: {help xtptr:overview}, {help xtptr_methods:methods},
{help xtptr_postestimation:postestimation (estat continuity, estat ic, estat regimes, predict)},
{help xtptrplot:xtptrplot (graphs)}
{p_end}
{psee}
References: see {help xtptr##references:the overview page}
{p_end}
