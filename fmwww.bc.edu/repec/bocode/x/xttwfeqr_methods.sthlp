{smcl}
{* *! version 1.0.0  01dec2026}{...}
{vieweralsosee "xttwfeqr" "help xttwfeqr"}{...}
{vieweralsosee "xttwfeqrplot" "help xttwfeqrplot"}{...}
{viewerjumpto "Model" "xttwfeqr_methods##model"}{...}
{viewerjumpto "Computation" "xttwfeqr_methods##computation"}{...}
{viewerjumpto "Bias" "xttwfeqr_methods##bias"}{...}
{viewerjumpto "ABC" "xttwfeqr_methods##abc"}{...}
{viewerjumpto "SPJ" "xttwfeqr_methods##spj"}{...}
{viewerjumpto "One-way" "xttwfeqr_methods##oneway"}{...}
{viewerjumpto "Step map" "xttwfeqr_methods##map"}{...}
{viewerjumpto "Validation" "xttwfeqr_methods##validation"}{...}
{viewerjumpto "Extensions" "xttwfeqr_methods##ext"}{...}
{title:Title}

{p 4 4 2}
{bf:xttwfeqr methods} {hline 2} Equations, algorithm and step-by-step correspondence with
Chiang, Galvao, Wei and Wu (2026)


{marker model}{...}
{title:1. Model and estimator (Section 2)}

{p 4 4 2}
For individuals i = 1,...,N and periods t = 1,...,T, at a fixed quantile level tau,

{p 8 8 2}
y_it = alpha_i + gamma_t + x_it'beta + eps_it,{space 3}Q_tau(eps_it | x_it) = 0,{space 3}sum_t gamma_t = 0{space 6}(2)

{p 4 4 2}
The TWFEQR estimator minimises the unsmoothed check loss

{p 8 8 2}
sum_i sum_t rho_tau(y_it - alpha_i - gamma_t - x_it'beta),{space 3}rho_tau(u) = u{tau - 1(u <= 0)}{space 6}(3)

{p 4 4 2}
over alpha in R^N, gamma in R^T with sum_t gamma_t = 0, and beta in R^p.  x_it has no constant.
Individuals are independent and may be heterogeneous (law P_i); observations of one individual
are iid over time (Assumption A1).  No moment of the errors is required.


{marker computation}{...}
{title:2. Computation (Section 4.3)}

{p 4 4 2}
(3) is solved as the quantile regression of y on x, N individual dummies and T-1 time dummies
(gamma_1 = 0); the effects are then renormalised by subtracting the average fitted time effect
from every gamma_t and adding it to every alpha_i.  The slope is unaffected.

{p 4 4 2}
{cmd:xttwfeqr} solves the dual linear programme

{p 8 8 2}
max_a y'a{space 3}s.t.{space 2}D'a = (1-tau)D'1,{space 2}0 <= a <= 1,{space 3}D = [individual dummies, time dummies, X]

{p 4 4 2}
by the Frisch-Newton primal-dual interior-point method with Mehrotra predictor-corrector
steps (Portnoy and Koenker 1997; Koenker 2005, Ch. 6), the method the authors use through R
{it:quantreg}.  Each iteration solves (D'QD)d = r for a diagonal Q.  The dummies are never
formed: D'QD has a diagonal N x N individual block, so the system is solved by the Schur
complement S = E - C'diag(1/q_i.)C of dimension (T-1+p), at cost O(NT p^2 + N(T+p)^2).
The coefficients are minus the dual variables of the equality constraints, and the
interior-point dual a gives the LP dual solution q = a - (1-tau) used in Theorem 4.


{marker bias}{...}
{title:3. Bias of the FE estimator (Section 3, Theorem 1)}

{p 4 4 2}
With f_i0(x) = f_i(0|x), f_i1(x) = f_i'(0|x),

{p 8 8 2}
a_i = E_i f_i0(x),{space 2}mu_i = E_i[f_i0(x)x]/a_i,{space 2}z_it = x_it - mu_i{space 6}(5){break}
H_i = E_i[f_i0(x)(x-mu_i)(x-mu_i)'],{space 2}V_i = E_i[(x-mu_i)(x-mu_i)'],{space 2}c_i = E_i[f_i1(x)(x-mu_i)]{space 6}(6){break}
H_N, V_N, a-bar, c-bar = averages over i{space 6}(7){break}
B_N = -tau(1-tau)/2 H_N^-1 (1/N) sum_i c_i/a_i^2,{space 3}D_N = -tau(1-tau)/2 H_N^-1 c-bar/a-bar^2{space 6}(8)

{p 4 4 2}
Theorem 1: b - beta0 = H_N^-1 (NT)^-1 sum z_it psi(eps_it) + B_N/T + D_N/N + o_p((NT)^-1/2), and
sqrt(NT)(b - beta0 - B_N/T - D_N/N) => N(0, Omega), Omega = tau(1-tau)H^-1 V H^-1.

{p 4 4 2}
B_N/T comes from the N individual effects (each estimated from T observations) and averages
the {it:individual} inverse squared densities; D_N/N comes from the T time effects (each from N
observations) and uses the {it:pooled} density.  With identical individuals B_N = D_N; with
heterogeneous individuals they differ, and the identical-individuals prediction
D_N(1/T+1/N), reported as {it:Homog.}, is wrong.  Both vanish when c_i = 0 for all i.


{marker abc}{...}
{title:4. Feasible analytic bias correction (Section 4.1, Theorem 2)}

{p 4 4 2}
From the full-panel residuals e_it = y_it - x_it'b - alpha_i - gamma_t, with the triweight kernel
K0(u) = 35/32 (1-u^2)^3 1(|u|<=1), K0'(u) = -105/16 u(1-u^2)^2, and individual nearest-neighbour
bandwidths

{p 8 8 2}
h_i = ceil(pi_a T)-th smallest |e_it|, pi_a = T^(-1/5);{space 3}g_i = ceil(pi_c T)-th smallest |e_it|, pi_c = T^(-1/7)

{p 8 8 2}
a_i = (T h_i)^-1 sum_t K0(e_it/h_i),{space 2}mu_i = sum_t x_it K0(e_it/h_i) / sum_t K0(e_it/h_i){space 6}(12){break}
z_it = x_it - mu_i,{space 2}c_i = -(T g_i^2)^-1 sum_t z_it K0'(e_it/g_i){space 6}(13){break}
H = N^-1 sum_i (T h_i)^-1 sum_t K0(e_it/h_i) z_it z_it',{space 2}V = (NT)^-1 sum z_it z_it'{space 6}(14){break}
B = -tau(1-tau)/2 H^-1 N^-1 sum_i c_i/a_i^2,{space 2}D = -tau(1-tau)/2 H^-1 c-bar/a-bar^2,{space 2}Omega = tau(1-tau)H^-1 V H^-1{space 6}(15){break}
b_ABC = b - B/T - D/N{space 6}(16)

{p 4 4 2}
Inference: b_ABC +/- z_(1-alpha/2) sqrt(diag(Omega)/NT).  {opt hscale()} and {opt gscale()}
multiply pi_a and pi_c.  The estimates are scale-equivariant: multiplying every residual by c>0
multiplies B and D by c and Omega by c^2.


{marker spj}{...}
{title:5. Randomised split-panel jackknife (Section 4.2, Theorems 3-4)}

{p 4 4 2}
Split the periods into T1 = {1..T1} and T2 = {T1+1..T} (default T1 = floor(T/2)) and, independently
of the data, the individuals into a uniform random partition R1, R2 (N1 = floor(N/2)).  Fit (3) on
each of the four sub-panels, each with its own effects, and form

{p 8 8 2}
bbar_T = (T1/T)b(T1) + (T2/T)b(T2),{space 2}bbar_N = (N1/N)b(R1) + (N2/N)b(R2),{space 2}b_SPJ = 3b - bbar_T - bbar_N{space 6}(19)

{p 4 4 2}
bbar_T has bias 2B/T + D/N and bbar_N has bias B/T + 2D/N, so both cancel.  The random split
keeps the heterogeneous composition of the population in each individual half; a deterministic
split need not.

{p 4 4 2}
Variance (Theorem 4).  With q^P the dual solutions of the five fits P in {F, T1, T2, R1, R2},

{p 8 8 2}
phi_it = H^-1 z_it (3 q^F_it - q^T(t)_it - q^R(i)_it),{space 3}V_J = (NT)^-2 sum_it phi_it phi_it'

{p 4 4 2}
using the full-panel z_it and H.  V_J estimates Omega/NT to first order but tracks the extra
finite-sample dispersion of the jackknife through the cells at which a half-panel fit changes
the dual value (reported as {it:changed duals}).  Wald tests use V_J and chi2(p).


{marker oneway}{...}
{title:6. One-way special case (Chiang and Wu 2026)}

{p 4 4 2}
With {cmd:effects(individual)} the model is Q_tau(y_it|x_it) = alpha_i + x_it'beta.  The bias is
B_n/T with B_n = -tau(1-tau)/2 Gamma_n^-1 n^-1 sum c_i/a_i^2 (their eq. 5, identical to B_N above),
the analytic correction is b - B/T (their Remark 4.5), the jackknife is
2b - [(T1/T)b(T1) + (T2/T)b(T2)] with contiguous halves (their eq. 11) and its default variance is
Omega-hat/NT (their Corollary 4.4).  {cmd:vce(cluster)} gives their clustered covariance
Gamma^-1 [(nT)^-1 sum_i s_i s_i'] Gamma^-1, s_i = sum_t z_it psi(e_it) (eq. 18), valid under serial
dependence (Proposition 5.6).


{marker map}{...}
{title:7. Step -> equation map of the code}

{p2colset 5 30 32 2}{...}
{p2col:{bf:Code step}}{bf:Paper}{p_end}
{p2line}
{p2col:S1 {cmd:_xtq_fn()}}eq. (3), Sec. 4.3; Frisch-Newton interior point{p_end}
{p2col:S1 {cmd:_xtq_solve()}}normal equations of the LP, Schur complement{p_end}
{p2col:S2 effect normalisation}eq. (2), Sec. 4.3{p_end}
{p2col:S3 h_i, g_i}Sec. 4.1, pi_a = T^-1/5, pi_c = T^-1/7{p_end}
{p2col:S4 a_i, mu_i, z_it, c_i, H, V}eqs. (12)-(14){p_end}
{p2col:S5 B, D, Omega}eq. (15){p_end}
{p2col:S6 b_ABC}eq. (16), Theorem 2{p_end}
{p2col:S7 b_SPJ}eq. (19), Theorem 3{p_end}
{p2col:S8 V_J}Theorem 4{p_end}
{p2col:vce(cluster)}Chiang-Wu eq. (18){p_end}
{p2col:effects(individual)}Chiang-Wu eqs. (5), (11){p_end}
{p2line}
{p2colreset}{...}


{marker validation}{...}
{title:8. Validation}

{p 4 4 2}
(i) The FE slope equals that of {cmd:qreg y x i.id i.t} and of R
{cmd:quantreg::rq(y ~ x + factor(id) + factor(t), method = "fn")} to at least 7 decimals
(checked on simulated panels with N = T = 40 and 60).

{p 4 4 2}
(ii) The Theorem 1 bias sqrt(NT)(B_N/T + D_N/N), computed by quadrature in
{cmd:xttwfeqr_montecarlo.do}, reproduces the "Thm 1" column of Table I of the paper for designs
SN, SC, SC2 and SH (e.g. 5.60, 1.87, 0.00 for SN at tau = .1, .25, .5; 1.08 for SC2).

{p 4 4 2}
(iii) The Monte Carlo of {cmd:xttwfeqr_montecarlo.do} reproduces the pattern of Table I: the
FE bias follows Theorem 1, ABC removes part of it without adding dispersion, SPJ removes the
first-order bias but is 1.4-1.7 times as dispersed as FE, and only the V_J intervals around SPJ
are close to nominal.

{p 4 4 2}
(iv) Equivariance: adding arbitrary individual and time effects to y leaves the slope unchanged
(asserted in {cmd:xttwfeqr_example.do}).


{marker ext}{...}
{title:9. What is beyond the paper}

{p 4 4 2}
{opt splits(#)} > 1 averages over several random individual partitions (each partition satisfies
Theorem 3, so the average does too to first order); {cmd:vce(cluster)} in the two-way model
applies the Chiang-Wu clustering to a setting whose bias formula the paper derives only under
independence over time; {cmd:bwidth(common)} is the deterministic bandwidth allowed by A5 and
reported by the paper to perform poorly.  The grand intercept, inference on the individual and
time effects, and uniform inference over a continuum of quantiles are not covered by the paper
and are not provided.


{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":https://github.com/merwanroudane}
{p_end}
