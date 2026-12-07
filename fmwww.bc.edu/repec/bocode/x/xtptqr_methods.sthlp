{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptqr (overview)" "help xtptqr"}{...}
{vieweralsosee "xtptqr methods" "help xtptqr_methods"}{...}
{vieweralsosee "xtptqrtest (kink and threshold tests)" "help xtptqrtest"}{...}
{vieweralsosee "xtptqrhp (latent groups)" "help xtptqrhp"}{...}
{vieweralsosee "xtptqr postestimation" "help xtptqr_postestimation"}{...}
{vieweralsosee "xtptqrplot (graphs)" "help xtptqrplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] qreg" "help qreg"}{...}
{viewerjumpto "Model" "xtptqr_methods##model"}{...}
{viewerjumpto "Estimation: step map" "xtptqr_methods##steps"}{...}
{viewerjumpto "Number of kinks" "xtptqr_methods##sic"}{...}
{viewerjumpto "Variance and intervals" "xtptqr_methods##vce"}{...}
{viewerjumpto "QIF estimator" "xtptqr_methods##qif"}{...}
{viewerjumpto "Unit effects" "xtptqr_methods##fe"}{...}
{viewerjumpto "Tests" "xtptqr_methods##tests"}{...}
{viewerjumpto "Latent groups" "xtptqr_methods##hp"}{...}
{viewerjumpto "Decisions" "xtptqr_methods##decisions"}{...}
{viewerjumpto "Validation" "xtptqr_methods##validation"}{...}
{viewerjumpto "Limitations" "xtptqr_methods##limits"}{...}
{viewerjumpto "References" "xtptqr_methods##references"}{...}
{viewerjumpto "Author" "xtptqr_methods##author"}{...}
{viewerjumpto "Also see" "xtptqr_methods##alsosee"}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{bf:xtptqr methods} {hline 2}}Equations, algorithms, the step-to-equation map, the
decisions the papers leave open, and the numerical validation{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptqr:overview} {c |} {bf:methods} {c |} {help xtptqrtest:tests} {c |}
{help xtptqrhp:latent groups} {c |} {help xtptqr_postestimation:postestimation} {c |} {help xtptqrplot:graphs}
{p_end}


{marker model}{...}
{title:1. Model}

{pstd}
For unit i = 1, ..., N with observations j = 1, ..., n_i (n = sum n_i), and a quantile
level tau, the multi-kink quantile regression (MKQR) is

{p 8 8 2}
Q_tau(y_ij | W_ij) = a + b_0 x_ij + sum_(k=1..K) b_k (x_ij - t_k)+ + z_ij'g = h(W_ij; theta),

{pstd}
with theta = (eta', t')', eta = (a, b_0, b_1, ..., b_K, g')', t_1 < ... < t_K
(Zhong, Wan and Zhang 2022, eq. 2.1; Wan, Zhong, Zhang and Zou 2023, eq. 1). The slope of
x in regime k (t_k <= x < t_(k+1)) is b_0 + ... + b_k. Identification needs b_k != 0 for
every k and kinks inside the support of x. The check loss is
S_n(theta) = sum_ij rho_tau(y_ij - h(W_ij; theta)), rho_tau(u) = u(tau - I(u < 0)).

{pstd}
The working-independence (WI) estimator minimizes S_n. With panel data the observations
of a unit may be dependent; this affects the variance (section 4) and the efficient
estimator (section 5), not the WI point estimate.


{marker steps}{...}
{title:2. Estimation: step-to-equation map}

{p2colset 5 30 32 2}{...}
{p2col:{it:Step}}{it:Paper and Mata routine}{p_end}
{p2line}
{p2col:QR fit for given t}Frisch-Newton interior point (Koenker 2005, Sec. 6.3); unit dummies by a Schur complement. {cmd:_pq_qr()}{p_end}
{p2col:Working model}Zhong et al. (2022, eq. 2.4): regress y on (1, x, (x - t)+, z, V), V_k = -I(x > t_k); then t_k <- t_k + h phi_k/b_k (Algorithm 1, Steps 2-3). {cmd:_pq_iter()}{p_end}
{p2col:Stopping rule}at most it.max - 1 fits; from the tenth fit on, stop when the working-model objective rises by less than 1e-4 in relative terms (the rule of the MultiKink code). {cmd:_pq_iter()}{p_end}
{p2col:Bootstrap restarting}Algorithm 1, Step 4 (Wood 2001): refit on a bootstrap sample (whole units with panels) from the current best t with h = 1; refit on the data from that t with h shrinking by 0.9 per restart (floor 0.2) and one more iteration each time; keep the lower S_n. {cmd:_pq_brisq()}{p_end}
{p2col:Step 5 (option {opt average})}mean of the restarts within relative {opt eps()} of the minimum. {cmd:_pq_brisq()}{p_end}
{p2col:Polish}Nelder-Mead on the profiled S_n(t) from the best restart (simplex 2% of the range); kept only if S_n falls. Main fit only. {cmd:_pq_fitK()}{p_end}
{p2col:{cmd:algorithm(profile)}}Nelder-Mead on the profiled loss from the k/(K+1) quantiles of x (Wan et al. 2023, eq. 4). {cmd:_pq_profile()}{p_end}
{p2col:{cmd:algorithm(grid)}}exact search over the distinct x between the trimming quantiles, then a local pass (Li, Wei, Chappell and He 2011, eqs. 5-6). {cmd:_pq_grid()}{p_end}
{p2col:Regime slopes}b_0 + ... + b_k with delta-method variance a'Va. {cmd:_pq_main()}{p_end}
{p2colreset}{...}


{marker sic}{...}
{title:3. Number of kinks}

{pstd}
SIC(k) = ln(S_n(theta_k)/n) + (2 + p + 2k) ln(n) C_n/(2n), k = 0, ..., kmax
(Zhong et al. 2022, eq. 2.5; Wan et al. 2023, eq. 8, where the 1/n inside the log only
shifts all k equally). p is the number of other covariates (with the CRE means and the
Canay effect when present). {cmd:select(backward)} implements Algorithm 2 of Zhong et
al. (2022): start from kmax equally spaced kinks, drop kinks that leave the support or
come within range(x)/30 of another while iterating, then remove one kink at a time while
the SIC falls. {cmd:select(forward)} adds one at a time (Wan et al. 2023, Supp. C.1).


{marker vce}{...}
{title:4. Variance and intervals}

{pstd}
With g_ij = dh/dtheta = (1, x_ij, (x_ij - t)+, z_ij, -b I(x_ij > t)), the WI estimator
satisfies sqrt(n)(theta-hat - theta) -> N(0, H^-1 Sigma H^-1) (Wan et al. 2023,
Theorem 3.1, eqs. 10-12) with

{p 8 8 2}
H_n = n^-1 sum_ij f_ij g_ij g_ij',{break}
Sigma_n = n^-1 [ sum_ij tau(1-tau) g_ij g_ij' + sum_i sum_(j != j') (delta_ijj' - tau^2) g_ij g_ij'' ].

{pstd}
{cmd:vce(general)} estimates delta_ijj' - tau^2 by
I(e_ij<0)I(e_ij'<0) - tau[I(e_ij<0) + I(e_ij'<0)]/2 (the {it:general} estimator of the
MultiKink code), computed in closed form per unit as
A A' - (tau/2)(A S' + S A') - (1-tau) sum_j I(e_ij<0) g_ij g_ij', A = sum_j I(e_ij<0) g_ij,
S = sum_j g_ij. {cmd:vce(compound)} uses one pooled P(e_ij<0, e_ij'<0); {cmd:vce(ar)}
one per lag |j - j'|. Residuals of the LP solution that are zero up to 1e-7 max|e| count
as zero, not negative. f_ij comes from kink fits at tau +/- h (Hendricks and Koenker
1992), f_ij = 2h/(Q_(tau+h) - Q_(tau-h)), h by {opt bw()}. With one observation per unit
the second sum vanishes ({cmd:vce(nid)}, Zhong et al. 2022, Theorem 2.2); {cmd:vce(iid)}
replaces f_ij by 1/s, s the sparsity at the residual quantile. With fixed effects as
dummies, g is centred within units with density weights before H and Sigma are formed.
A non-positive-definite Sigma or V is projected on the positive-definite cone.

{pstd}
{cmd:ci(srs)}: the smoothed rank-score test of Zhong et al. (2022, Algorithm 4) for
H0: t_k = d is inverted: the profile score uses
P = -b_k [Phi(u) + u phi(u)], u = (x - d)/h, h = srsbw sd(x)/sqrt(n), and its variance
from the same sandwich (cluster form with panels). The set of d not rejected at the
chosen level is found on a grid of step range/200 around t_k and refined by bisection.

{pstd}
{cmd:vce(bootstrap)}: whole units are resampled (observations with cross-sections), the
unit-effect device is redone in each replication, and the kinks are re-estimated by BRISQ
(at most 5 restarts) from the full-sample estimates. {cmd:ci(boot)} gives percentile
intervals.


{marker qif}{...}
{title:5. QIF estimator}

{pstd}
{cmd:estimator(qif)} solves Wan et al. (2023, eq. 7):
theta-hat = argmin S(theta)' Xi_N^-1(theta) S(theta), S = N^-1 sum_i S_i,
S_i = (S_i1', ..., S_iv')', S_il = X_i' M_l psi_i, with basis matrices M_1 = I and,
for {cmd:wcorr(cs)}, M_2 = 11' - I; for {cmd:wcorr(ar)}, M_2 with ones on the two first
off-diagonals and M_3 with ones at (1,1) and (n_i,n_i). Xi_N = N^-1 sum_i S_i S_i' - S S'.
psi is smoothed (induced smoothing, Leng and Zhang 2014):
psi_ij = Phi(sqrt(N)(y_ij - h_ij)/r_ij) - (1 - tau), r_ij = sqrt(g_ij' Gamma g_ij).
The minimization is by Gauss-Newton from the WI fit with step halving; Gamma is updated
to (D' Xi^-1 D)^-1 and frozen after 20 iterations so that the smoothing does not chase
the iterate. The variance is (D' Xi^-1 D)^-1/N (Theorem 3.2, eq. 13). The number of kinks
is the WI choice.


{marker fe}{...}
{title:6. Unit effects}

{pstd}
{cmd:fe(dummies)}: Q_tau(y_ij) = a_i + ... (Koenker 2004 with no shrinkage; Kato,
Galvao and Montes-Rojas 2012). The kinks are common; the a_i are profiled in every LP.
Consistency needs T large relative to N (Galvao, Gu and Volgushev 2020).

{pstd}
{cmd:fe(canay)}: step 1 fits the panel kink model by within least squares with the same
number of kinks (or the SIC choice with {cmd:kinks(auto)}), gives
alpha_i = mean_j(y_ij - x-part_ij); step 2 fits the MKQR to y_ij - alpha_i (Canay 2011).
{cmd:fe(canaymod)} keeps alpha_i as a regressor. {cmd:fe(cre)} adds the unit means of x
and z (Abrevaya and Dahl 2008). These are labelled extensions: no paper gives the theory
of the kink model with these devices, and Canay's device assumes pure location effects.


{marker tests}{...}
{title:7. Tests (xtptqrtest)}

{pstd}
{bf:Kink} (H0: K = 0). Fit the linear QR, e = y - xi'U, psi = tau - I(e < 0), and
R_n(t) = n^-1/2 sum_ij psi_ij (x_ij - t) I(x_ij <= t), T_n = sup_t |R_n(t)| over 100
points between the 10% and 90% quantiles of x (Wan et al. 2023, eqs. 15-16; Zhong et al.
2022, Sec. 3). Critical values by multiplier bootstrap of the projected process
(x - t)I(x <= t) - U D_n^-1 D_n(t) with density weights: {cmd:multiplier(sim)}
Rademacher w times psi(e* - Phi^-1(tau)), e* ~ N(0,1) (Zhong et al. 2022);
{cmd:multiplier(unit)} one N(0,1) per unit times psi(e) (Wan et al. 2023, Algorithm 1,
eq. 22); {cmd:multiplier(obs)} one per observation (Zhang, Xie and Xiao 2025,
Algorithm 1). Several quantiles: T = max_tau T_n(tau) with draws shared across tau
(ZXX Sec. 3.2). p = mean(T* >= T).

{pstd}
{bf:Jump, CUSUM} (Zhang, Wang and Zhu 2014): R_n(u) = n^-1/2 sum psi(e) Z I(q <= u)
(eq. 2.2) with Z the regime regressors, norm ||.||_2, projected with kernel density
weights (Gaussian kernel, Silverman bandwidth by default), Rademacher multipliers
(eqs. 2.7-2.8); several quantiles by the sup over tau (Sec. 3).

{pstd}
{bf:Jump, sup-Wald} (Galvao, Kato, Montes-Rojas and Olmo 2014): for every (tau, gamma) on
the grid the Wald statistic of the coefficients of Z I(q <= gamma) in the QR on
(X, Z I(q <= gamma)) with the Powell kernel variance (eq. 9; Hall-Sheather bandwidth
scaled by a robust sd). Critical values by simulating W^b(tau, gamma) with one uniform
draw per observation shared over the grid (Sec. 4). gamma grid: the 10%, ..., 90%
quantiles of q. The simulation assumes independent observations.

{pstd}
{bf:Common kink across quantiles} (Zhang, Xie and Xiao 2025, Sec. 3.3), one kink:
gamma-tilde = argmin_g sum_j M_n(tau_j, g) on a grid; LR_n = sum_j [M_n(tau_j, gamma-tilde) - M_n(tau_j, gamma-hat_j)].
Critical values by random weighting with Exp(1) weights (per unit with panels).
{cmd:lrtype(profile)} (default) re-estimates the slope coefficients at the restricted
kink, the form consistent with the estimator of eq. 3.1; {cmd:lrtype(fixed)} keeps the
unrestricted coefficients in both terms, as the statistic is printed. Both give
LR* = 0 when every weight equals 1. p = mean(LR* > LR).


{marker hp}{...}
{title:8. Latent groups (xtptqrhp)}

{pstd}
Sun, Wan, Zhang and Zhong (2024): unit-specific MKQR
Q_tau(y_ij) = c_i + sum_k alpha_ik phi_k(x_ij; t_i) + z_ij'g_i, with segment slopes
alpha_ik on the basis phi of segments between kinks.

{p2colset 5 22 24 2}{...}
{p2col:Stage 1}unit-by-unit MKQR (BRISQ) with K_i by SIC (eq. 3.4), D_n = ln(n_i) ({opt dn()}).{p_end}
{p2col:Stage 2.1}binary segmentation (eq. 3.5) of the sorted preliminary slopes with threshold delta; refined K_i by eq. 3.6.{p_end}
{p2col:Stage 2.2}refit with the refined K_i, then segment in turn the kinks t, the slopes alpha, each covariate effect g_l and the intercepts c; each delta chosen by BIC(delta) = ln(m^-1 sum rho) + df ln(m)/(2m) (Sec. 3.3), or by K-fold cross-validated prediction error ({cmd:criterion(cv)}).{p_end}
{p2col:Stage 3}joint estimation with the group restrictions (eq. 3.7): Nelder-Mead over the group kinks, the linear part by LP.{p_end}
{p2colreset}{...}

{pstd}
Candidate deltas: +inf (no split), the gaps of the segmentation tree in decreasing order
(at most {opt maxcand()}), and -1 (every unit its own group). df(delta) is the number of
free group parameters. Standard errors: the within-subject sandwich at the estimated
partition, with the gradient of the group kinks -(alpha_(k+1) - alpha_k) I(x > t_k)
(the oracle form of Theorem 4.2).


{marker decisions}{...}
{title:9. Decisions the papers leave open}

{p2colset 5 9 11 2}{...}
{p2col:D1}C_n: 1 for panels (Wan et al. 2023, eq. 8 and the R package); ln n for cross-sections (Zhong et al. 2022, Sec. 4).{p_end}
{p2col:D2}BRISQ reports the best restart (as the R package); {opt average} gives Step 5 of Algorithm 1. The final polish is an addition: it can only lower S_n.{p_end}
{p2col:D3}The step size and iteration schedule of the restarts follow the MultiKink code (h = 1 on the bootstrap sample, shrinking h on the data).{p_end}
{p2col:D4}Density f_ij from deterministic kink fits at tau +/- h started from t-hat (the R package uses random restarts there).{p_end}
{p2col:D5}Zero LP residuals (|e| <= 1e-7 max|e|) count as zero in I(e < 0).{p_end}
{p2col:D6}QIF: Gamma frozen after 20 Gauss-Newton iterations; started from the WI fit with the WI number of kinks.{p_end}
{p2col:D7}SRS interval: bandwidth h = srsbw sd(x)/sqrt(n) (the paper gives the rate only).{p_end}
{p2col:D8}Common-kink LR: {cmd:lrtype(profile)} by default (see section 7).{p_end}
{p2col:D9}Sun et al. (2024): df(delta) = number of free group parameters; final-stage variance by the sandwich at the estimated partition (the supplement with the exact forms is not available).{p_end}
{p2col:D10}Bootstrap p-values use >= (kink, jump) and > (common, as printed in ZXX).{p_end}
{p2colreset}{...}


{marker validation}{...}
{title:10. Validation}

{pstd}
Against the R package {it:MultiKink} 0.2.0 (sourced from the CRAN tarball, examples of
its help pages; scripts in {cmd:validation/r/}):

{p2colset 8 32 34 2}{...}
{p2col:iid, tau = 0.25, K = 2}S_n = 165.50271 in both; every coefficient equal to 7 digits; every standard error equal to 6-7 digits (t_1 se .0921944 vs .0921941; t_2 .0749349 vs .0749348) with R's formula evaluated at the same estimates.{p_end}
{p2col:iid, tau = 0.5}xtptqr S_n = 209.6608 < R 209.6622 (R stops at a worse local minimum); standard errors equal to 5 digits at the same estimates.{p_end}
{p2col:panel, N = 200, T = 5}xtptqr S_n = 538.7905 < R 538.7925 (general), 538.7974 (AR); the within-unit matrix Sigma_n equals R's to all digits once zero residuals are treated as zero (R counts three residuals of -1e-15 as negative).{p_end}
{p2col:score test T_n}equal to R's {cmd:KinkTest} to 9 digits (0.2361146, 0.2522015, 0.2654843); one case differs by a single zero residual of a non-unique LP solution.{p_end}
{p2colreset}{...}

{pstd}
Simulation designs of the papers (known truth): Sun et al. (2024) Model 2 with K = 1,
m = 60, n = 100, t(3)/3 errors: intercepts -2.99/2.98 (true -3/3), segment slopes
-2.00/0.00/2.00 (true -2/0/2), kinks -2.009/2.004 (true -2/2), effects of z -1.49/1.51
(true -1.5/1.5), intercept groups recovered without error. Two-kink panel with unit
effects: kinks 3.82/7.06 at tau = 0.25 and 3.62/7.05 at tau = 0.5 (true 4/7); the
share of negative residuals 0.250 at tau = 0.25 and 0.500 with unit dummies.


{marker limits}{...}
{title:11. Limitations}

{phang}o The kink model with {cmd:fe(canay)}, {cmd:fe(canaymod)} or {cmd:fe(cre)} has no published theory; {cmd:fe(dummies)} needs large T.{p_end}
{phang}o A jump-threshold quantile regression with unit fixed effects has no published estimator with theory; {cmd:xtptqrtest jump} tests for it but no jump model is estimated.{p_end}
{phang}o The sup-Wald simulation assumes independent observations.{p_end}
{phang}o Cross-quantile covariances are not estimated.{p_end}
{phang}o The QIF basis assumes balanced, equally spaced observations within units for {cmd:wcorr(ar)}.{p_end}


{marker references}{...}
{title:References}

{phang}
Abrevaya, J., and C. M. Dahl. 2008. The effects of birth inputs on birthweight.
{it:Journal of Business and Economic Statistics} 26: 379-397.
{browse "https://doi.org/10.1198/073500107000000269":doi:10.1198/073500107000000269}

{phang}
Canay, I. A. 2011. A simple approach to quantile regression for panel data.
{it:Econometrics Journal} 14: 368-386.
{browse "https://doi.org/10.1111/j.1368-423X.2011.00349.x":doi:10.1111/j.1368-423X.2011.00349.x}

{phang}
Galvao, A. F., J. Gu, and S. Volgushev. 2020. On the unbiased asymptotic normality of
quantile regression with fixed effects. {it:Journal of Econometrics} 218: 178-215.
{browse "https://doi.org/10.1016/j.jeconom.2019.12.017":doi:10.1016/j.jeconom.2019.12.017}

{phang}
Galvao, A. F., K. Kato, G. Montes-Rojas, and J. Olmo. 2014. Testing linearity against
threshold effects: uniform inference in quantile regression.
{it:Annals of the Institute of Statistical Mathematics} 66: 413-439.
{browse "https://doi.org/10.1007/s10463-013-0418-9":doi:10.1007/s10463-013-0418-9}

{phang}
Hendricks, W., and R. Koenker. 1992. Hierarchical spline models for conditional
quantiles and the demand for electricity. {it:Journal of the American Statistical Association} 87: 58-68.
{browse "https://doi.org/10.1080/01621459.1992.10475175":doi:10.1080/01621459.1992.10475175}

{phang}
Kato, K., A. F. Galvao, and G. V. Montes-Rojas. 2012. Asymptotics for panel quantile
regression models with individual effects. {it:Journal of Econometrics} 170: 76-91.
{browse "https://doi.org/10.1016/j.jeconom.2012.02.007":doi:10.1016/j.jeconom.2012.02.007}

{phang}
Ke, Y., J. Li, and W. Zhang. 2016. Structure identification in panel data analysis. {it:Annals of Statistics} 44: 1193-1233.
{browse "https://doi.org/10.1214/15-AOS1403":doi:10.1214/15-AOS1403}

{phang}
Koenker, R. 2004. Quantile regression for longitudinal data.
{it:Journal of Multivariate Analysis} 91: 74-89.
{browse "https://doi.org/10.1016/j.jmva.2004.05.006":doi:10.1016/j.jmva.2004.05.006}

{phang}
Koenker, R. 2005. {it:Quantile Regression}. Cambridge: Cambridge University Press.

{phang}
Leng, C., and W. Zhang. 2014. Smoothing combined estimating equations in quantile
regression for longitudinal data. {it:Statistics and Computing} 24: 123-136.
{browse "https://doi.org/10.1007/s11222-012-9358-0":doi:10.1007/s11222-012-9358-0}

{phang}
Li, C., Y. Wei, R. Chappell, and X. He. 2011. Bent line quantile regression with
application to an allometric study of land mammals' speed and mass.
{it:Biometrics} 67: 242-249.
{browse "https://doi.org/10.1111/j.1541-0420.2010.01436.x":doi:10.1111/j.1541-0420.2010.01436.x}

{phang}
Qu, A., B. G. Lindsay, and B. Li. 2000. Improving generalised estimating equations using
quadratic inference functions. {it:Biometrika} 87: 823-836.
{browse "https://doi.org/10.1093/biomet/87.4.823":doi:10.1093/biomet/87.4.823}

{phang}
Sun, X., C. Wan, W. Zhang, and W. Zhong. 2024. A multi-kink quantile regression model with
common structure for panel data analysis. {it:Journal of Econometrics} 239: 105304.
{browse "https://doi.org/10.1016/j.jeconom.2022.04.012":doi:10.1016/j.jeconom.2022.04.012}

{phang}
Wan, C., W. Zhong, W. Zhang, and C. Zou. 2023. Multikink quantile regression for
longitudinal data with application to progesterone data analysis. {it:Biometrics} 79: 747-760.
{browse "https://doi.org/10.1111/biom.13667":doi:10.1111/biom.13667}

{phang}
Wood, S. N. 2001. Minimizing model fitting objectives that contain spurious local minima
by bootstrap restarting. {it:Biometrics} 57: 240-244.
{browse "https://doi.org/10.1111/j.0006-341X.2001.00240.x":doi:10.1111/j.0006-341X.2001.00240.x}

{phang}
Zhang, F., X. Xie, and Z. Xiao. 2025. Time series quantile regression kink with an
unknown threshold. {it:Econometric Reviews} 44: 1275-1320.
{browse "https://doi.org/10.1080/07474938.2025.2504110":doi:10.1080/07474938.2025.2504110}

{phang}
Zhang, L., H. J. Wang, and Z. Zhu. 2014. Testing for change points due to a covariate
threshold in quantile regression. {it:Statistica Sinica} 24: 1859-1877.
{browse "https://doi.org/10.5705/ss.2012.322":doi:10.5705/ss.2012.322}

{phang}
Zhong, W., C. Wan, and W. Zhang. 2022. Estimation and inference for multi-kink quantile
regression. {it:Journal of Business and Economic Statistics} 40: 1123-1139.
{browse "https://doi.org/10.1080/07350015.2021.1901720":doi:10.1080/07350015.2021.1901720}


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
xtptqr pages: {help xtptqr:overview}, {help xtptqr_methods:methods (equations, step map, validation)},
{help xtptqrtest:xtptqrtest (kink and threshold tests)}, {help xtptqrhp:xtptqrhp (latent groups)},
{help xtptqr_postestimation:postestimation (estat, predict)}, {help xtptqrplot:xtptqrplot (graphs)}
{p_end}
{psee}
Related: {help qreg}, {help xtset}
{p_end}
