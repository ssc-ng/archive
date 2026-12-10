{smcl}
{* *! version 1.0.0  02dec2026}{...}
{vieweralsosee "xtfeqiv" "help xtfeqiv"}{...}
{vieweralsosee "xtfeqivplot" "help xtfeqivplot"}{...}
{title:Title}

{p 4 4 2}
{bf:xtfeqiv methods} {hline 2} Equations, algorithms and step-by-step correspondence with
Arellano, Higgins and Weidner (2026)


{title:1. Fixed-effects QR and its profile score (Sections 2-3)}

{p 4 4 2}
theta_FE minimises L_NT(theta) = N^-1 sum_i min_alpha_i T^-1 sum_t rho_tau(y_it - z_it'theta - alpha_i).
For given theta, alpha_i is the tau-sample quantile of u_it(theta) = y_it - z_it'theta.  Sorting
the pairs [u_it(theta), z_it] by u gives the concomitants z_i[q](theta), and (Lemma 1)

{p 8 8 2}
dL_i,T/dtheta = T^-1 sum_q w^FE_T,q z_i[q],{space 3}w^FE_T,q = 1-tau (q <= floor(tau T)),
<tau T> - tau (q = floor(tau T)+1), -tau (otherwise).

{p 4 4 2}
Theorem 2 writes the expected score exactly as an integral of g_i(tau) against the kernel
h_T(tau,w) = sum_q (w_q - w_q+1) f_Beta(tau; q, T-q); Theorem 3 gives its bias
[(1-tau)tau + M_2(w)] g_i''(tau)/(2T) + ..., with M_2(w) = T sum_q (w_q - w_q+1)(q/T - tau)^2.
For FE weights M_2 = O(1/T), hence the bias B_i/T with B_i = tau(1-tau)/2 g_i''(tau) (eq. 9),
and theta_FE - theta_0 = -H^-1 B/T + O_p((NT)^-1/2) (Theorem 1).


{title:2. Jackknife weights (Section 4.1)}

{p 4 4 2}
Standard Jackknife with subsample size S (eq. 14) applied to the score; as weights (eq. 15)

{p 8 8 2}
w^JK_T,q(S) = T/(T-S) [ w^FE_T,q - C(T,S)^-1 sum_k C(q-1,k-1) C(T-q,S-k) w^FE_S,k ].

{p 4 4 2}
Modified Jackknife (eq. 16): w^MJ = w^FE + kappa (w^JK - w^FE), kappa chosen so that
M_2(w^MJ) = -tau(1-tau) exactly; this removes the 1/T bias for every S.  At S = T-1 with
tau S integer the explicit delete-one form with a = b = [T tau(1-tau) + (1-<tau T>)<tau T>]/2 is
used.  Variance inflation: b_T = T^-1 sum_q (w^MJ_q - w^FE_q)^2 (Theorem 4, 5).
{cmd:xtfeqiv} verifies M_2(w^MJ) = -tau(1-tau) and reports it.


{title:3. Bias-corrected estimator (Section 4.2)}

{p 8 8 2}
theta*(S) = argmin L_NT(theta) + theta' N^-1 sum_i T^-1 sum_q (w^MJ_T,q(S) - w^FE_T,q) z_i[q](theta_FE)

{p 4 4 2}
with the concomitants evaluated at theta_FE (ties ordered by observation index) and not
updated.  The objective is convex.  Default S = max(S_min(tau), floor(T/2)),
S_min = ceil(1/min(tau,1-tau)) (Section 4.3).  Theorem 5:
sqrt(NT)(theta* - theta_0) => N(0, H^-1 V* H^-1), V* = V_FE + b_T V_1.


{title:4. Quantile IV with fixed effects (Section 5)}

{p 4 4 2}
gamma(theta) = argmin_gamma L_NT(theta, gamma), the fixed-effects QR of y - x'theta on z;
theta_FE-IV = argmin_theta gamma(theta)'W gamma(theta).  Exogenous regressors v appear in both x
and z; {cmd:xtfeqiv} profiles their coefficients from the inner regression (Chernozhukov-Hansen),
which imposes gamma_v = 0, and searches only over the endogenous coefficients (grid centred at
the within-2SLS estimate, then golden section).  W on the excluded instruments is the inverse
of their within second-moment matrix (irrelevant when just identified).  The bias-corrected QIV
adds gamma' N^-1 sum_i T^-1 sum_q (w^MJ - w^FE) z_i[q](theta_FE-IV) to the inner objective
(Section 5.3).

{p 4 4 2}
Covariance (Theorems 6-7, App. A.2.2): with u = H^-1 s, M = H^-1 J', and the constraint
M_v delta + u_v = 0, delta = -A u solves the KKT system
[M_r'W M_r, M_v'; M_v, 0][delta; mu] = -[M_r'W u_r; u_v], so Avar = A H^-1 V H^-1 A'.  Without
exogenous regressors this is (J W J')^-1 J W V W J'(J W J')^-1 of Theorem 6 with W = H^-1 W H^-1;
just identified it is J'^-1 V J^-1.


{title:5. Variance estimators (Appendix A.2)}

{p 8 8 2}
f_i = T^-1 sum_t K_h(e_it),{space 2}lambda_i = sum_t K_h(e_it) z_it / (T f_i){break}
H = (NT)^-1 sum K_h(e_it) z_it (z_it - lambda_i)',{space 2}V_FE = tau(1-tau)(NT)^-1 sum (z_it - lambda_i)(z_it - lambda_i)'{break}
V_1,i = (T f_i)^-1 sum_t K_h(e_it)(z_it - lambda_i)(z_it - lambda_i)',{space 2}J = (NT)^-1 sum K_h(e_it) x_it (z_it - lambda_i)'

{p 4 4 2}
Epanechnikov kernel; h = hscale x s x Tbar^(-1/8), s = IQR(e)/1.349.  Unbalanced panels: b_T and
V_1 are combined with weights T_i.  SPJ uses H^-1 V_FE H^-1 (its first-order variance).


{title:6. Computation}

{p 4 4 2}
Every check-loss problem is solved in Mata by a Frisch-Newton primal-dual interior point
(Portnoy and Koenker 1997) on the dual LP max y'a s.t. D'a = (1-tau)D'1 + (0, c), 0 <= a <= 1,
D = [group dummies, regressors].  The group dummies are never formed: the normal equations are
solved with a Schur complement on the diagonal group block, using {cmd:panelsum()}, so unbalanced
panels are handled directly.  The linear bias-correction term c makes the natural starting point
infeasible; the algorithm is the infeasible-start variant (the primal residual is driven to zero
by the Newton steps).  Safeguards: stall stop, revert-on-missing.


{title:7. Step map of the code}

{p2colset 5 34 36 2}{...}
{p2col:{bf:Code}}{bf:Paper}{p_end}
{p2line}
{p2col:{cmd:_xfv_fn()}, {cmd:_xfv_solve()}}FE-QR LP, Sec 2.2, 4.3{p_end}
{p2col:{cmd:_xfv_wfe()}}w^FE, Lemma 1{p_end}
{p2col:{cmd:_xfv_wjk()}}w^JK(S), eq (15){p_end}
{p2col:{cmd:_xfv_wmj()}, {cmd:_xfv_M2()}}w^MJ(S), eq (16), M_2 of Thm 3{p_end}
{p2col:{cmd:_xfv_hT()}}h_T(tau,w), Thm 2{p_end}
{p2col:{cmd:_xfv_corr()}}correction term, Sec 4.2/5.3{p_end}
{p2col:{cmd:_xfv_search()}, {cmd:_xfv_inner()}}inverse QR, Sec 5.2{p_end}
{p2col:{cmd:_xfv_vce()}, {cmd:_xfv_avar()}}App. A.2, Thms 1, 5, 6, 7{p_end}
{p2line}
{p2colreset}{...}


{title:8. Validation}

{p 4 4 2}
(i) The Jackknife weights reproduce the paper's closed forms M_2(w^FE) = <tau T>(1-<tau T>)/T and
M_2(w^JK(S)) (footnote 8), and M_2(w^MJ) = -tau(1-tau) exactly.  (ii) The FE-QR slope equals that
of a check-loss fit with explicit group dummies to 6 decimals.  (iii) {cmd:xtfeqiv_montecarlo.do}
replicates Tables 1-2 of the paper (design eq. 21).


{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":https://github.com/merwanroudane}
{p_end}
