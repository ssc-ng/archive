{smcl}
{* *! version 1.3.0  20dec2026}{...}
{vieweralsosee "xtpqvar" "help xtpqvar"}{...}
{vieweralsosee "xtpqvarplot" "help xtpqvarplot"}{...}
{viewerjumpto "Model" "xtpqvar_methods##model"}{...}
{viewerjumpto "Estimation" "xtpqvar_methods##est"}{...}
{viewerjumpto "Bayesian, non-crossing, interactive effects" "xtpqvar_methods##p3"}{...}
{viewerjumpto "Covariance" "xtpqvar_methods##cov"}{...}
{viewerjumpto "Impulse responses" "xtpqvar_methods##irf"}{...}
{viewerjumpto "Bands" "xtpqvar_methods##bands"}{...}
{viewerjumpto "Forecasts" "xtpqvar_methods##fc"}{...}
{viewerjumpto "Tests" "xtpqvar_methods##tests"}{...}
{viewerjumpto "Local projections, PFEVD, bootstrap" "xtpqvar_methods##lp"}{...}
{viewerjumpto "Step to equation map" "xtpqvar_methods##map"}{...}
{viewerjumpto "Validation" "xtpqvar_methods##valid"}{...}
{viewerjumpto "Limitations" "xtpqvar_methods##limits"}{...}
{viewerjumpto "Author" "xtpqvar_methods##author"}{...}
{viewerjumpto "Also see" "xtpqvar_methods##alsosee"}{...}
{title:Title}

{phang}
{bf:xtpqvar methods} {hline 2} Formulas, conventions and validation of {helpb xtpqvar}

{pstd}{it:Pages:} {help xtpqvar:overview} {c |} {bf:methods} {c |} {help xtpqvarplot:graphs}{p_end}


{marker model}{...}
{title:1. Model}

{pstd}
For unit i and period t, y_it is a K-vector. The reduced-form QVAR (Schüler
2020, eq. 1; Beutel et al. 2025, eq. 1) specifies, for each variable k and
quantile {it:tau},

{p 8 8 2}Q_tau(y_k,it | F_t-1) = w_k,i(tau) + sum_l A_l,k.,i(tau) y_i,t-l

{pstd}
The recursive (structural) QVAR of Chavleishvili and Manganelli (2024, eqs.
4-6) adds the contemporaneous values of the variables ordered before k:

{p 8 8 2}Q_tau(y_k,it | F_t-1, y_1,it ..., y_k-1,it) = w_k(tau) + sum_j<k a0_kj(tau) y_j,it + sum_l A_l,k.(tau) y_i,t-l

{pstd}
so that A0(tau) is strictly lower triangular. Exogenous variables in
{opt exog()} enter every equation linearly.


{marker est}{...}
{title:2. Estimation}

{pstd}
{bf:E1. Quantile regression.} Each equation and quantile is a linear
programme solved by the Frisch-Newton interior-point method (Portnoy and
Koenker 1997), ported line by line from the {cmd:rq_fnm}/{cmd:lp_fnm} code
distributed with Chavleishvili and Manganelli (2024). The stopping rule is
relative (duality gap <= 1e-10 (1 + |objective|)), tighter than the absolute
1e-5 of that code; a previous iterate is restored if a step produces missing
values.

{pstd}
{bf:E4. Mean group and median group.} Unit coefficients b_i(tau) are
estimated separately. Mean group: b = N{c 94}-1 sum_i b_i, V = sum_i (b_i -
b)(b_i - b)'/(N(N-1)) (Pesaran and Smith 1995). Median group: the
element-wise median across units (Degasperi, Hong and Ricco 2020), with V from
{opt reps()} bootstrap draws of units.

{pstd}
{bf:E5. Pooled fixed effects.} The slopes and N unit intercepts solve one
quantile regression with unit dummies, without penalty (Koenker 2004 with
lambda = 0; Kato, Galvao and Montes-Rojas 2012). With {cmd:biascorr(spj)}
the half-panel jackknife of Dhaene and Jochmans (2015) is applied: b_SPJ =
2 b - (b_(1) + b_(2))/2, where b_(1), b_(2) are the FE estimates on the first
and second half of each unit's periods. The unit effects receive the same
correction.

{pstd}
{bf:E6. Quantile CCE mean group.} For each unit, every equation is augmented
with the cross-section averages ybar_t = N_t{c 94}-1 sum_i y_it (and of the
exogenous variables) at lags 0, ..., p_T, with p_T = floor(Tbar{c 94}(1/3)) by
default (Chudik and Pesaran 2015; Harding, Lamarche and Pesaran 2020, eq. 15;
the default of {cmd:xtpqcce}). The unit slopes are then averaged as in E4;
the coefficients of the averages are nuisance parameters and are not reported.
In impulse responses the averages are treated as exogenous: they enter the
intercept at their unit sample means, and only the unit's own lag matrices
propagate the shock.

{pstd}
{bf:E7. Two-way fixed effects.} The slopes, N unit effects and T - 1 time
effects solve one quantile regression with unit and time dummies (Chiang,
Galvao, Wei and Wu 2026). With {cmd:biascorr(spj)} the split-panel jackknife
of their eq. 19 is applied, as in {cmd:xttwfeqr}: b_SPJ = 3 b - bbar_T -
bbar_N, where bbar_T averages the estimates on the two halves of the time
periods and bbar_N those on a random split of the units ({opt seed()}).


{marker p3}{...}
{title:2b. Bayesian, non-crossing and interactive-effects estimators}

{pstd}
{bf:B1. Bayesian QR (method(bayes)).} For equation k at quantile tau, with
regressors z_t, the asymmetric Laplace likelihood is written as a scale
mixture (Kozumi and Kobayashi 2011): y_t = z_t'b + theta nu_t + sqrt(sigma
tsq nu_t) u_t, theta = (1 - 2 tau)/(tau(1 - tau)), tsq = 2/(tau(1 - tau)),
nu_t ~ Exp(sigma), u_t ~ N(0, 1). The sampler cycles, exactly as
{cmd:QVAR_system_ZB.m} of Chavleishvili et al. (2026):{p_end}
{phang2}sigma | . ~ IG(0.01 + 3T/2, 0.01 + sum nu_t + sum (y_t - z_t'b - theta nu_t){c 94}2/(2 tsq nu_t)){p_end}
{phang2}b | . ~ N(S (Z~'y~ + Sigma{c 94}-1 mu / lambda), S), S = (Z~'Z~ + Sigma{c 94}-1/lambda){c 94}-1, with rows of Z and y - theta nu scaled by (sigma tsq nu_t){c 94}(-1/2){p_end}
{phang2}1/nu_t | . ~ inverse Gaussian(sqrt(theta{c 94}2 + 2 tsq)/|y_t - z_t'b|, (theta{c 94}2 + 2 tsq)/(sigma tsq)){p_end}
{phang2}with {cmd:loose}: lambda | . ~ IG(3 + k/2, 6 + (b - mu)'Sigma{c 94}-1(b - mu)/2); otherwise lambda = 1.{p_end}
{pstd}The prior N(mu, Sigma) is the one of {cmd:S3_Estimation.m}: diagonal
Sigma with the variances listed in {help xtpqvar##remarks:Remarks}; mu is 0
except {opt ownlag()} on the own first lag. Each equation and quantile is an
independent chain started at the prior mean (nu = 1); the unit estimate is the mean of
the kept draws. For one unit, V is the posterior covariance of the kept draws
across all equations and quantiles (independent chains make the cross-blocks
near zero); QIRF and forecast bands are percentiles over draws of the whole
response, recomputed at each draw (at most 1,000 evenly spaced draws).

{pstd}
{bf:S1. Non-crossing QVAR (method(sqvar)).} Ando, Hoshino and Tsay (2026).
Every non-constant regressor x_l is mapped to c_l = (x_l - lb_l)/(L_x Delta_l)
on its sample box [lb_l, lb_l + Delta_l], L_x the number of such regressors,
and c_0 = 1 - sum_l c_l, so that c lies in the unit simplex. The quantile
function is Q(tau | c) = sum_j c_j beta_j(tau), with beta_j(tau) = gamma_j1 +
sum_(h>=2) gamma_jh I_h(tau), I_h the cubic I-splines on {opt knots()} equally
spaced interior knots (tail sums of cubic B-splines, monotone increasing from
0 to 1). With gamma_jh >= 0 for h >= 2, each beta_j is nondecreasing in tau,
and Q is nondecreasing for every c in the simplex: the fitted quantiles cannot
cross on the sample box. gamma minimises the composite check loss sum_l
sum_t rho_(tau_l)(y_t - b_H(tau_l)'Gamma'c_t) over tau_l = l/(L+1), l = 1..L
({opt sqgrid()}), a linear programme with nonnegativity constraints solved by
the constrained Frisch-Newton method (Koenker and Ng 2005; {cmd:rq.fit.fnc}).
The reported coefficients at tau are the slopes alpha_l(tau) = (beta_l(tau) -
beta_0(tau))/(L_x Delta_l) and the constant alpha_0(tau) = beta_0(tau) - sum_l
lb_l alpha_l(tau).

{pstd}
{bf:S2. Sieve covariance.} Their Theorem 4.3 sandwich for gamma:
V_gamma = J{c 94}-1 (Psi'Psi/T) J{c 94}-1/T, Psi_t = L{c 94}-1 sum_l z_tl
(tau_l - 1(e_tl <= 0)), J = (LT){c 94}-1 sum_l sum_t f_tl z_tl z_tl', z_tl =
b_H(tau_l) (x) c_t, with f_tl the Powell kernel at the Hall-Sheather bandwidth
of tau_l. V_coef = A V_gamma A', A the linear map from gamma to the reported
coefficients; equations are stacked jointly.

{pstd}
{bf:X1. Interactive effects (estimator(ife)).} Chen, Shin and Zheng (2023).
Model: Q_tau(y_it | z_it, f_t) = z_it'theta(tau) + lambda_i(tau)'f_t, z_it =
(1, lags, exogenous). Step 1: iterative principal components on the mean
model y = Z theta + F Lambda' + e (Bai 2009; Moon and Weidner 2017): from
pooled OLS, alternate F = sqrt(T) x (first r eigenvectors of W W'), W the T x N
residual matrix, Lambda = W'F/T, and theta by OLS on y - F Lambda', until
max|theta change| < 1e-10. Step 2: for each tau, the quantile regression of
y_it on z_it and the N r interactions D_i f^_t (unit loadings; the constant
is common). r is chosen per equation by IC_p2 of Bai and Ng (2002) on the
step-1 residuals, r <= {opt rmax()}, unless {opt factors()} is set.

{pstd}
{bf:X2. IFE covariance.} Their eq. (15): v_it = Phi D{c 94}-1 z~_it e_it +
(tau - 1(mu_it <= 0)) w_it - Lambda_tN (Gamma'Gamma/N){c 94}-1 gamma_i e_it,
where e is the step-1 residual, mu the step-2 residual, w_it = z_it -
Omega_i{c 94}-1 Xi_i' f_t the factor-projected regressor with Powell-kernel
weights, z~ the regressor after the factor projection and the loading
correction, D = n{c 94}-1 sum z~ z~', Lambda_tN = N{c 94}-1 sum_i k_it w_it
gamma_i(tau)' and Phi = n{c 94}-1 sum Lambda_tN (Gamma'Gamma/N){c 94}-1
gamma_i z_it'. V = Delta{c 94}-1 (n{c 94}-1 sum v v') Delta{c 94}-1/n,
Delta = n{c 94}-1 sum k_it w_it w_it', with the Powell kernel k at the
Hall-Sheather bandwidth. With {cmd:biascorr(spj)}, their eq. (16):
theta_SPJ = 3 theta - (theta_T1 + theta_T2)/2 - (theta_N1 + theta_N2)/2 over
the two time halves and the two unit halves (factors re-estimated on each
half).


{marker cov}{...}
{title:3. Covariance across equations and quantiles}

{pstd}
{bf:V1.} For one unit (and for {cmd:fe}), the covariance of all coefficients,
across equations and quantiles jointly, is the sandwich of White, Kim and
Manganelli (2015), computed exactly as in the {cmd:QVAR_Cov.m} and {cmd:Q.m}
files of Chavleishvili and Manganelli (2024):

{p 8 8 2}Psi_t = [ Z_t,b (tau_b - 1(e_t,b < 0)) ]_b,  V = T{c 94}-1 sum_t Psi_t' Psi_t

{p 8 8 2}Q_b = (2 d_b T){c 94}-1 sum_t Z_t,b' Z_t,b 1(|e_t,b| <= d_b),  Sigma = Q{c 94}-1 V Q{c 94}-1 / T

{pstd}
where b indexes the (equation, quantile) blocks, Q is block diagonal, and the
Powell window is d_b = MAD(e_b) [Phi{c 94}-1(tau+h) - Phi{c 94}-1(tau-h)] with
the Hall-Sheather bandwidth h = T{c 94}(-1/3) z_0.975{c 94}(2/3)
[1.5 phi(Phi{c 94}-1(tau)){c 94}2 / (2 Phi{c 94}-1(tau){c 94}2 + 1)]{c 94}(1/3).
For {cmd:fe}, Z is the regressor matrix minus Powell-weighted unit means, the
estimate of x - gamma_i in Kato, Galvao and Montes-Rojas (2012, Thm 3.2). For
{cmd:twfe}, Z is the residual of the Powell-weighted projection of x on unit
and time effects (computed by alternating projections).

{pstd}
{bf:V2. Common shocks} ({cmd:vce(cs)}, Chiang, Galvao and Wei 2026; the
formula of {cmd:xtpqcs}). For each block b, with Gaussian kernel K_h(e) and
h = max(0.05, 1.06 s.d.(e_b) N{c 94}(-1/5)):

{p 8 8 2}gamma_i,b = sum_t K_h(e_it,b) x_it / sum_t K_h(e_it,b),  psi_it,b = (tau_b - 1(e_it,b <= 0)) (x_it - gamma_i,b)

{p 8 8 2}m_t = N{c 94}-1 sum_i psi_it,  Sigma = T{c 94}-1 sum_t (m_t - mbar)(m_t - mbar)'

{p 8 8 2}Gamma_b = n{c 94}-1 sum_it K_h(e_it,b) x_it (x_it - gamma_i,b)' (symmetrised),  V = Gamma{c 94}-1 Sigma Gamma{c 94}-1 / T

{pstd}
The scores are averaged over units within each period before their variance
is taken, so any dependence across units within a period is allowed. V is
joint across equations and quantiles. Residuals within 1e-8(1 + max|e|) of
zero (the observations interpolated by the solution) count as e <= 0.

{pstd}
{it:Convention.} T is the number of usable observations. The C-M code divides
by the length of the raw sample (one more than T with one lag); its V_T equals
ours times ((T)/(T+1)){c 94}2.


{marker irf}{...}
{title:4. Quantile impulse responses}

{pstd}
{bf:I1. Propagation.} Let B_l(theta) = (I - A0(theta)){c 94}-1 A_l(theta),
with A0 = 0 in the reduced form, at the quantile path theta = (theta_1, ...,
theta_K), equation k at quantile theta_k. For an impact vector s,

{p 8 8 2}R_0 = s,  R_h = sum_l=1..p B_l(theta) R_h-l   (Beutel et al. 2025, eqs. 5-8).

{pstd}
The impact vector depends on {opt ident()}:

{phang2}
{bf:I2. coexceed} (Schüler 2020, eqs. 3-4). psi_k = theta_k - 1(v_k < 0),
Omega_jk = E[psi_j psi_k] / (f_j(0) f_k(0)), Omega = P P' (Cholesky), s = P e_j.
f_k(0) is the Powell estimate of section 3 ({cmd:density(powell)}) or a
Gaussian kernel density at zero with Silverman's bandwidth
({cmd:density(kernel)}).{p_end}

{phang2}
{bf:I3. cm, cmlr} (Chavleishvili and Manganelli 2024, code {cmd:C_matrix.m}).
Draw one quantile for each equation uniformly and independently from the grid
{opt cmgrid()}; then y_t = nu_t + B_t y_t-1 with nu = (I - A0){c 94}-1 w.
Short run: C = chol(Var nu). Long run: P = chol((I - mu_B){c 94}-1 Var(nu)
(I - mu_B){c 94}-1'), C = (I - mu_B) P, with mu_B = E[sum_l B_l]. s = C e_j.
The C-M code simulates these moments; {cmd:xtpqvar} computes them exactly by
recursion over the triangular system, using the independence of the draws:
E nu_k = E w_k + sum_j<k E a0_kj E nu_j, and the second moments likewise.{p_end}

{phang2}
{bf:I4. ols} (Montes-Rojas 2019, Sec. 4). s = column j of the Cholesky
factor of the residual covariance of the OLS VAR with the same lags
(within-unit demeaned under {cmd:fe}).{p_end}

{phang2}
{bf:I5. recursive.} s = column j of (I - A0(theta)){c 94}-1, a unit shock to
the j-th structural quantile equation.{p_end}

{pstd}
{bf:Shock size.} {cmd:shocksize(sd)} rescales s so that the impact on the
impulse variable equals its sample standard deviation (Schüler 2020);
{cmd:unit} keeps s; a number sets that impact.

{pstd}
{bf:Aggregation.} Unit responses R_i,h are combined across units at each
horizon by the mean or by the median (Degasperi, Hong and Ricco 2020). Under
{cmd:fe} one response is computed from the pooled slopes; the mean unit
effect plays the role of the intercept in the {cmd:cm} moments.


{marker bands}{...}
{title:5. Confidence bands}

{phang2}{bf:One unit, fe:} delta method (Chavleishvili and Manganelli 2024):
D = d vec R / d coef by central differences with step {opt step()}, var =
D Sigma D'. Every coefficient on the grid and at the path enters. For
{cmd:coexceed} and {cmd:ols} the impact matrix is held fixed: the band
reflects the uncertainty of propagation, not of the impact.{p_end}
{phang2}{bf:mg:} mean +/- z s.d.(R_i,h)/sqrt(N).{p_end}
{phang2}{bf:mdg:} percentile band of the median over {opt reps()} bootstrap
draws of units.{p_end}
{phang2}{bf:Dispersion band} ({cmd:e(irf_dlo)}, {cmd:e(irf_dhi)}): +/- 1 s.d.
of the unit responses, as plotted by Beutel et al. (2025).{p_end}


{marker fc}{...}
{title:5b. Forecasts and stress tests}

{pstd}
{bf:F1. Quantile path} (Chavleishvili and Manganelli 2024, Sec. 4, code
{cmd:QuantileForecast.m}). Given the origin Y_t and a path theta_1, ...,
theta_H, each a K-vector of quantiles,

{p 8 8 2}Y_t+h = (I - A0(theta_h)){c 94}-1 [ w(theta_h) + sum_l A_l(theta_h) Y_t+h-l ]

{pstd}
A {opt scenario()} matrix sets theta_h for the first horizons; {opt theta()}
sets the rest. Under {cmd:fe} the intercept is the unit's own effect.
Exogenous variables are held at their origin values.

{pstd}
{bf:F2. Band.} D = d vec(Y_t+1..t+H) / d coef by central differences, var =
D Sigma D' with the joint covariance of section 3 (V2 after {cmd:vce(cs)}),
as in the C-M code.

{pstd}
{bf:F3. Density.} At each horizon each equation draws its quantile uniformly
on {opt fgrid()}, independently across equations and horizons; F1 is iterated
on {opt reps()} such paths and the percentiles of Y_t+h are reported. This is
the random-coefficient representation of section I3 run forward.


{marker tests}{...}
{title:6. Tests}

{phang2}{bf:CD} (Pesaran 2015): CD = sqrt(2/(N(N-1))) sum_i<j sqrt(T_ij)
rho_ij, over the residuals (or quantile scores) of each equation and
quantile; T_ij is the number of common periods; pairs with T_ij < 3 are
skipped.{p_end}
{phang2}{bf:Homogeneity:} Swamy-type statistic with the unit Powell
sandwiches (section 3), slopes only; S ~ chi2(k(N-1)) and the standardised
Delta ~ N(0,1) as N grows. Under {cmd:cce} the coefficients of the
cross-section averages are excluded.{p_end}
{phang2}{bf:Equality:} W = d' (V_11 + V_22 - V_12 - V_21){c 94}-1 d with d the
slope difference between two quantiles, from {cmd:e(V)}. Under {cmd:mg} and
{cmd:mdg} the cross-quantile covariance comes from the cross-unit variation of
the unit estimates.{p_end}
{phang2}{bf:Lag BIC} (Ando, Hoshino and Tsay 2026, eq. 3.2): sum_k [ln(sum_tau
sum_t rho_tau(u_kt)/(L T)) + k ln T/(2T)].{p_end}
{phang2}{bf:G1. Granger} non-causality from c to e: W = b_R' V_R{c 94}-1 b_R,
with b_R the p lag coefficients of c in the equation of e (at one quantile, or
stacked over all estimated quantiles) and V_R their block of {cmd:e(V)};
W ~ chi2(rank V_R): the Wald test of Koenker and Machado (1999), used for
Granger causality in quantiles by Chuang, Kuan and Lin (2009). The joint row
uses the cross-quantile blocks of {cmd:e(V)} and is not computed after
{cmd:vce(boot)}.{p_end}


{marker lp}{...}
{title:6b. Local projections, variance decomposition, bootstrap}

{pstd}
{bf:L1. Local-projection QIRF} (Montes-Rojas 2019, eqs. 7-8; Jordà 2005).
For h = 1..H and each variable k: Q_theta_k(y_(k,t+h) | x_t) = A_h + B_h x_t
(eq. 7), with x_t = (y_t, y_(t-1), ..., y_(t-p+1), w_t), estimated unit by
unit on the periods t of the QVAR sample whose lead t+h is observed. Eq. (8):
the response is Q(theta | x_t + shock) - Q(theta | x_t) = B_h0(theta_k)[k, .] s,
where s is the impact vector of the chosen identification (Montes-Rojas,
Sec. 4.1: the shock comes from another mechanism; here the h = 0 column of
the QVAR QIRF). Montes-Rojas gives no inference for the local projections:
one unit has no bands; under {cmd:mg}, {cmd:mdg} and {cmd:cce} the unit
responses are aggregated with the group rules of section 5.

{pstd}
{bf:D1. PFEVD} (Schüler 2020, Sec. 3: "I construct the PFEVD using the
unnormalized decomposition of the co-exceedance measure"). For shocks j = 1..K
the responses r_kj(s), s = 0..h, are computed with {cmd:shocksize(unit)}, i.e.
with the column of the unnormalised Cholesky factor of the co-exceedance
matrix (or of Var(nu) for {cmd:cm}/{cmd:cmlr}, or of the OLS residual
covariance for {cmd:ols}). Share_kj(h) = sum_(s<=h) r_kj(s){c 94}2 / sum_m
sum_(s<=h) r_km(s){c 94}2, the standard FEVD formula (Lütkepohl 2005, Sec.
2.3.3). The decomposition belongs to one system; after the unit-by-unit
estimators each unit's decomposition is reported separately.

{pstd}
{bf:R1. Random-weighted bootstrap} ({cmd:vce(boot)}; Galvao, Parker and
Xiao 2024, Sec. 3.2). Step 1: draw i.i.d. weights omega_i, i = 1..N, with mean
and variance one; omega_i ~ exp(1), the distribution of their simulations
(Sec. 5). Step 2: fit the weighted FE-QR of their eq. (8), (alpha*, beta*) =
argmin sum_i omega_i sum_t rho_tau(y_it - alpha_i - x_it' beta); since
rho_tau(omega u) = omega rho_tau(u) for omega > 0, this is the quantile
regression of omega_i y_it on omega_i (x_it, d_it), d_it the unit dummies.
Step 3: repeat {opt reps()} times. Covariance (their eq. 10): V = B{c 94}-1
sum_b (beta*_b - beta-hat)(beta*_b - beta-hat)', centred at the full-sample
estimate. The same weights are used for every equation and quantile of a
draw. Their theory (Theorems 1-2: one-way FE-QR, a fixed quantile, n(log
T){c 94}4/T -> 0) covers {cmd:estimator(fe)} without a bias correction;
{cmd:vce(boot)} is therefore limited to that case and to {cmd:e(V)}.


{marker map}{...}
{title:7. Step to equation map}

{p2colset 6 22 24 2}{...}
{p2col:Code}Source{p_end}
{p2line}
{p2col:{cmd:_xpq_rq}}E1; Portnoy-Koenker (1997); C-M {cmd:lp_fnm.m}{p_end}
{p2col:{cmd:_xpq_X}}regressor sets of section 1; C-M {cmd:QVAR_Estim.m} order [1, y_t-1, ..., y_1..y_k-1]{p_end}
{p2col:{cmd:_xpq_estimate}}E4, E5, E6, E7{p_end}
{p2col:{cmd:_xpq_pfit}, {cmd:_xpq_twfit}}E5, E7; unit (and time) dummies{p_end}
{p2col:{cmd:_xpq_spj}}Dhaene-Jochmans (2015), half panels{p_end}
{p2col:{cmd:_xpq_spjtw}}E7; CGWW (2026) eq. 19{p_end}
{p2col:{cmd:_xpq_cscov}}V2; Chiang-Galvao-Wei (2026); {cmd:xtpqcs}{p_end}
{p2col:{cmd:_xpq_xtilde2}}two-way Powell-weighted projection (V1 under {cmd:twfe}){p_end}
{p2col:{cmd:_xpq_jointcov}}V1; WKM (2015); C-M {cmd:QVAR_Cov.m}{p_end}
{p2col:{cmd:_xpq_Qmat}, {cmd:_xpq_hsdelta}}C-M {cmd:Q.m}{p_end}
{p2col:{cmd:_xpq_xtilde}}KGM (2012) x - gamma_i{p_end}
{p2col:{cmd:_xpq_propagate}}I1; Beutel et al. eqs. 5-8{p_end}
{p2col:{cmd:_xpq_coexceed}}I2; Schüler eqs. 3-4{p_end}
{p2col:{cmd:_xpq_cmmoments}}I3; C-M {cmd:C_matrix.m}, exact moments{p_end}
{p2col:{cmd:_xpq_olschol}}I4; Montes-Rojas (2019){p_end}
{p2col:{cmd:_xpq_delta}}section 5; C-M delta method{p_end}
{p2col:{cmd:_xpq_fcpath}}F1; C-M {cmd:QuantileForecast.m}{p_end}
{p2col:{cmd:_xpq_fcdelta}, {cmd:_xpq_fcsim}}F2, F3{p_end}
{p2col:{cmd:_xpq_rqc}}S1; constrained Frisch-Newton, Koenker-Ng (2005), {cmd:rq.fit.fnc}{p_end}
{p2col:{cmd:_xpq_ibasis}, {cmd:_xpq_sqfit}}S1, S2; Ando-Hoshino-Tsay (2026) eqs. 3-6 and Thm 4.3{p_end}
{p2col:{cmd:_xpq_gibbs}, {cmd:_xpq_bprior}}B1; BSQVAR {cmd:QVAR_system_ZB.m}, {cmd:S3_Estimation.m}{p_end}
{p2col:{cmd:_xpq_fiteq}, {cmd:_xpq_mcov}}method dispatch (qr, bayes, sqvar) and its covariance{p_end}
{p2col:{cmd:_xpq_ipc}, {cmd:_xpq_icfac}}X1 step 1; Bai (2009); Bai-Ng (2002) IC_p2{p_end}
{p2col:{cmd:_xpq_ifefit}, {cmd:_xpq_ifevar}, {cmd:_xpq_ifecov}}X1 step 2, X2; CSZ (2023) eq. 15{p_end}
{p2col:{cmd:_xpq_spjife}}X2; CSZ (2023) eq. 16{p_end}
{p2col:{cmd:_xpq_lpunit}}L1; Montes-Rojas (2019) eqs. 7-8{p_end}
{p2col:{cmd:_xpq_fevdcalc}}D1; Schüler (2020); Lütkepohl (2005) 2.3.3{p_end}
{p2col:{cmd:_xpq_wald0}}G1; Koenker-Machado (1999); Chuang-Kuan-Lin (2009){p_end}
{p2col:{cmd:_xpq_gpxboot}}R1; Galvao-Parker-Xiao (2024) eqs. 8, 10{p_end}
{p2col:{cmd:_xtpqvar_csamake}}E6; rebuilds the averages from {cmd:e(csa)}{p_end}
{p2col:{cmd:_xpq_test_cd}, {cmd:_hom}, {cmd:_wald}, {cmd:_lagselect}}section 6{p_end}
{p2colreset}{...}


{marker valid}{...}
{title:8. Validation}

{pstd}On the Chavleishvili-Manganelli replication data (industrial production
and CISS, 19 quantiles, recursive form):{p_end}
{phang2}coefficients equal R {cmd:quantreg::rq(method="br")} to 9e-7 (C-M's
own solver: 1.4e-5, its looser tolerance);{p_end}
{phang2}the 133 x 133 joint covariance equals C-M's V_T to 4e-5 relative,
after the T convention of section 3;{p_end}
{phang2}short- and long-run QIRFs at theta = (0.1, 0.5) and (0.5, 0.5) equal
the exact C-M values to 1e-6; delta-method standard errors to 4e-4.{p_end}
{phang2}forecasts from the Lehman origin (September 2008, 10 periods at the
median, and the 6-period stress scenario theta = (0.1, 0.9)) equal C-M's
{cmd:QuantileForecast.m} to 8e-6, and their band to 1e-5.{p_end}
{pstd}Unit fits, mean group and the pooled FE fit equal {helpb qreg} (with unit
dummies for FE) to 1e-10. The CCE unit fits and their mean group equal
{helpb qreg} on hand-built cross-section averages to 2e-9. The two-way FE fit
equals R {cmd:quantreg::rq} with unit and time dummies to 2e-8. The
common-shock covariance V2 equals an independent replica of the formula to
5e-9 (relative). A simulated location-scale panel QVAR recovers the true
quantile coefficients; with a common factor, the CCE mean group recovers the
true lag coefficient (-0.409 against -0.4) where the plain mean group does
not (-0.371).{p_end}
{pstd}Version 1.2.0 estimators:{p_end}
{phang2}the constrained solver equals the HiGHS linear-programming solution on
six problems (with constraints and quantile vectors) to 5e-8 in the
coefficients and 7e-10 in the objective; without constraints it equals E1 to
3e-10;{p_end}
{phang2}{cmd:method(sqvar)} on the C-M data (p = 2, tau = 0.1, 0.5, 0.9)
equals an independent Python replica (scipy B-splines and HiGHS) to 2.3e-6;
over 19 quantiles the fitted quantiles cross at 0 observations, against 150
for unit-by-unit QR;{p_end}
{phang2}{cmd:method(bayes)} on the C-M data (recursive, p = 2) agrees with a
run of the BSQVAR MATLAB code: posterior means differ by at most 0.056
posterior standard deviations and the standard deviations by 2-4%, as
expected between two Monte Carlo chains;{p_end}
{phang2}{cmd:estimator(ife)} equals an independent Python replica of both
steps and of eq. (15) to 5e-8 in the coefficients and 1e-7 (relative) in the
standard errors. On a three-factor panel (N = 40, T = 59) whose factors also
drive x, it recovers L1_x = -0.50 (truth -0.5), where one-way FE gives -0.33;
the split-panel jackknife moves L1_y from 0.37 to 0.38 (truth 0.4).{p_end}
{pstd}Version 1.3.0 additions (15-unit simulated panel, T = 149):{p_end}
{phang2}G1: the Wald statistics per quantile and joint equal Stata's
{cmd:test} on the same {cmd:e(b)} and {cmd:e(V)} to 1e-14;{p_end}
{phang2}D1: unit shares equal the squared responses of two separate
{cmd:irf, shocksize(unit)} runs to 1e-6; every row sums to one to 1e-16;{p_end}
{phang2}L1: the projections equal {cmd:qreg} of the generated leads on the
same regressors (one unit, h = 2 and 4) times the impact vector, to 1e-9;{p_end}
{phang2}R1: the bootstrap centre equals {cmd:qreg} with unit dummies to 3e-11,
and {cmd:e(V)} equals an independent Python replica of eqs. (8) and (10)
(HiGHS on the weighted rows, the same exp(1) weights) to 3e-8.{p_end}


{marker limits}{...}
{title:9. Limitations}

{phang2}Mean-group and median-group inference assume cross-sectionally
independent units; check {cmd:xtpqvar test cd}.{p_end}
{phang2}The score in V1 uses the sign of the residual; at the observations
interpolated by the solution the residual is zero up to rounding, and its sign
moves V by a few percent in small samples. This is inherent to the
WKM/C-M estimator and is kept for comparability.{p_end}
{phang2}The heterogeneity regression does not propagate first-stage estimation
error (as in Beutel et al. 2025).{p_end}
{phang2}After {cmd:cce}, the CD test on the residuals is biased towards
negative values in small panels (Juodis and Reese 2022).{p_end}
{phang2}Forecasts are not available after {cmd:cce}, {cmd:twfe} and {cmd:ife}: they would
need forecasts of the common factors or time effects.{p_end}
{phang2}{cmd:vce(cs)} corrects inference under common shocks; it does not
remove the bias that strong factors cause in the pooled slopes (use
{cmd:twfe} or {cmd:cce} for that).{p_end}
{phang2}{cmd:method(bayes)}: the default prior shrinks cross-variable lags;
convergence is not diagnosed (rerun with another {opt seed()} and more
{opt draws()}); the homogeneity and equality tests remain frequentist and use
the posterior means and covariance.{p_end}
{phang2}{cmd:method(sqvar)}: the group-SCAD lag selection and its BIC tuning
of Ando, Hoshino and Tsay (2026) are not implemented; the sieve standard
errors ignore binding nonnegativity constraints; quantiles outside the grid
range [1/(L+1), L/(L+1)] are extrapolated by the spline.{p_end}
{phang2}{cmd:estimator(ife)}: balanced panels only; factors are taken from the
mean model, so factors that affect only the tails are missed (Ando and Bai
2020); the quantile step is the exact, not the smoothed, check function;
forecasts and the homogeneity test are not available.{p_end}
{phang2}Local projections: no quantile path for the intermediate periods and no
inference for one unit (Montes-Rojas 2019 gives none); not offered for the
pooled estimators, for which there is no source.{p_end}
{phang2}PFEVD: point estimates only (Schüler 2020 reports none); no group
decomposition across units.{p_end}
{phang2}{cmd:vce(boot)}: one-way FE-QR without bias correction, {cmd:e(V)}
only; the smallest panel in the simulations of Galvao, Parker and Xiao (2024)
has n = 25.{p_end}
{phang2}Granger test: Wald tests on the estimates in memory only; no panel
statistic that combines unit-level tests (none was found in the sources).{p_end}


{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}Package: {helpb xtpqvar}, {helpb xtpqvarplot}{p_end}
{psee}Stata: {helpb qreg}{p_end}
