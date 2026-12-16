{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier" "help lpfrontier"}{...}
{vieweralsosee "lpavg" "help lpavg"}{...}
{vieweralsosee "lpdr" "help lpdr"}{...}
{vieweralsosee "lpgmm" "help lpgmm"}{...}
{vieweralsosee "xtlpcd" "help xtlpcd"}{...}
{vieweralsosee "xtmrlp" "help xtmrlp"}{...}
{vieweralsosee "lpfrontierplot" "help lpfrontierplot"}{...}
{viewerjumpto "lpavg" "lpfrontier_methods##lpavg"}{...}
{viewerjumpto "lpdr" "lpfrontier_methods##lpdr"}{...}
{viewerjumpto "lpgmm" "lpfrontier_methods##lpgmm"}{...}
{viewerjumpto "xtlpcd" "lpfrontier_methods##xtlpcd"}{...}
{viewerjumpto "xtmrlp" "lpfrontier_methods##xtmrlp"}{...}
{viewerjumpto "Decisions" "lpfrontier_methods##decisions"}{...}
{viewerjumpto "Also see" "lpfrontier_methods##alsosee"}{...}
{title:Title}

{phang}
{bf:lpfrontier methods} {hline 2} Step-by-step map from code to the equations of each paper

{pstd}{it:Pages:} {help lpfrontier:overview} {c |} {bf:methods} {c |} {help lpavg} {c |} {help lpdr}
{c |} {help lpgmm} {c |} {help xtlpcd} {c |} {help xtmrlp} {c |} {help lpfrontierplot}{p_end}

{pstd}
Each block below lists, in the order the code executes, the step, the formula as implemented, and
the equation, algorithm line or assumption of the paper it implements. Where the code departs from
the paper, or where the paper leaves a choice open, the decision is stated with its reason.


{marker lpavg}{...}
{title:lpavg: Chen, Pesavento & Vonn{c a'}k (2026)}

{p2colset 5 30 32 2}{...}
{p2col:LP}y_{t+h} = c_h + theta_h x_t + gamma_h' z_t + u, z_t the lags of the system; eq. (2.1){p_end}
{p2col:VAR}theta_VAR,h from the VAR(p) companion form; Cholesky or proxy identification; eq. (2.2){p_end}
{p2col:Combination}theta(w) = w theta_LP + (1-w) theta_VAR; eq. (2.3){p_end}
{p2col:Oracle weight}w* = (d-f)/(a+d-2f) clipped to [0,1], a = MSE_LP, d = MSE_VAR, f = cross
term; eq. (2.5){c -}(2.6){p_end}
{p2col:Feasible weight}univariate AR sieves, BIC order; centred residuals resampled iid; burn-in;
B pseudo-samples; MSE terms against the sieve pseudo-truth; Algorithm 1{p_end}
{p2col:Variance}V_h = w{c 178} O11 + (1-w){c 178} O22 + 2w(1-w) O12; eq. (3.7), Theorem 3{p_end}
{p2col:R{c 178} weight}w_M = R{c 178}_LP,h / (R{c 178}_LP,h + R{c 178}_VAR); eq. (2.10){p_end}
{p2col:TLP weight}v = max{1 - (V_LP - C)/(theta_LP - theta_VAR){c 178}, 0}, capped at 1; v = 0
when the two estimates coincide; Nemtyrev & Boldea (2026), eq. (20), Theorem 4{p_end}
{p2col:Nested interval}wild Rademacher sieve bootstrap repeating the weight choice; symmetric
interval; eq. (3.9){p_end}
{p2colreset}{...}
{pstd}
Departures: the sieve has an intercept (the paper's does not) and its order is at least 1; both are
immaterial for demeaned data and keep the sieve stable.


{marker lpdr}{...}
{title:lpdr: Gon{c c,}alves, Herrera, Kilian, Pesavento & Kelanemer Holban (2026)}

{p2colset 5 30 32 2}{...}
{p2col:Estimand}ARF_h(delta) = E[g_h(x+delta,z) - g_h(x,z)]; Definition 1, Prop. 4.1, eq. (3){p_end}
{p2col:Riesz representer}alpha_0 = [f(x-delta|z) - f(x|z)]/f(x|z); eq. (5){p_end}
{p2col:Moment}psi = g(x+delta,z) - g(x,z) - theta + alpha(y - g); doubly robust; eq. (6), Prop. 4.2{p_end}
{p2col:NLO cross-fitting}K contiguous blocks; nuisances for block l trained on blocks not in
{l-1, l, l+1}; theta = mean of psi over all blocks; sec. 5, steps 1{c -}3{p_end}
{p2col:g learner}Hermite polynomials in standardised (x,z), total degree by AIC up to 2; sec. 7{p_end}
{p2col:alpha learner}Lasso minimum distance: minimise rho'G rho - 2 rho'M + 2 r_L sum D_j|rho_j|,
m(W,b) = b(x+delta,z) - b(x,z); r_L = c1 Phi^{-1}(1-c2/(2p))/sqrt(n); D from the
residual moments + .2; at most 10 updates, warm start; intercept loading times c3;
coordinate soft-thresholding; Chernozhukov, Newey & Singh (2022), App. A.1{c -}A.2{p_end}
{p2col:Variance}HAC of the cross-fitted psi, Bartlett, Andrews (1991) AR(1) plug-in; Theorem 5.1{p_end}
{p2col:State dependence}the estimator on {t: S_{t-1} = w}; Definition 3, Prop. 6.1{p_end}
{p2col:SD-LP comparator}OLS with state-by-covariate interactions, one lag of (x,y); sec. 7.2{p_end}
{p2colreset}{...}
{pstd}
Decision: the AIC search for g starts at degree 1, so that the plug-in part always contains the
linear response. With equal dictionaries for g and alpha and no penalty, the correction term would
vanish in sample; the Lasso penalty and cross-fitting keep it active, and in the package's
simulations the estimator is closer to the truth than the degree-2 plug-in.


{marker lpgmm}{...}
{title:lpgmm: Guo, Wang & Xu (2026)}

{p2colset 5 30 32 2}{...}
{p2col:LP}y_{1,t+h} = beta_h' y_t + eta'(y_{t-1},...,y_{t-p+1}) + e; eq. (2){p_end}
{p2col:Instruments}Y_{t,q} = (y_t, ..., y_{t-q+1}), q >= p >= d; sec. 2.2{p_end}
{p2col:First step}LALP (p = d+1) residuals by OLS; sec. 2.2{p_end}
{p2col:Score variance}Omega = sum_l k(l/b) Gamma(l), Bartlett; sec. 2.2{p_end}
{p2col:Estimator}optimal-instrument GMM after partialling out the controls (Frisch-Waugh); Prop. 1, sec. 2.3{p_end}
{p2col:Variance}V = (S Omega^{-1} S')^{-1}; eq. (4){c -}(5){p_end}
{p2col:Bootstrap}recursive wild VAR(p) bootstrap, percentile-t; App. G{p_end}
{p2colreset}{...}
{pstd}
Decision: the paper's bandwidth is "automatic". The default applies Newey & West (1994) to each
standardised moment column, with pre-truncation max(floor(4(n/100)^{2/9}), h), and floors the
bandwidth at h because the LP score is MA(h). In simulation, the Andrews AR(1) rule gave bandwidths
near 2 at h = 6 and understated the variance; it is kept as {cmd:bwrule(andrews)}.


{marker xtlpcd}{...}
{title:xtlpcd: Ugarte-Ruiz (2026)}

{p2colset 5 30 32 2}{...}
{p2col:CMOLS}y_{i,t+h} - y_{i,t-1} = c + b_h s_it + g_h s_{i,t-1} + e, pooled OLS; eq. (20){p_end}
{p2col:CMFE1, CMRE1}eq. (20) by within and random-effects GLS{p_end}
{p2col:CMFE, CMRE}y_{i,t+h} - y_{i,t-1} = b_h s_it + e; eq. (25){p_end}
{p2col:FE, RE}y_{i,t+h} = mu + b_h s_it + u_i + e; eq. (24){p_end}
{p2col:SPJ}2 b_FE - (b_A + b_B)/2, halves split at floor((T_i+1)/2) per unit; Mei, Sheng & Shi (2026){p_end}
{p2col:Added lags}outcome lags in differences for CM*, in levels for FE/RE/SPJ; shock lags in levels; sec. 4.2{p_end}
{p2col:Truth}b_h = beta sum_{i=0}^{h} rho_y^{h-i} rho_s^i{p_end}
{p2col:Cluster}factor (n-1)/(n-K-1) G/(G-1), as {cmd:regress}/{cmd:xtreg}{p_end}
{p2col:Driscoll-Kraay}Bartlett weights 1-j/(m+1), m = floor(4(T/100)^{2/9}), factor
(n-1)/(n-K-1) T/(T-1), as {cmd:xtscc}{p_end}
{p2colreset}{...}


{marker xtmrlp}{...}
{title:xtmrlp: Tao (2026)}

{p2colset 5 30 32 2}{...}
{p2col:Projection}y_{i,t+h} = a_ih + x_it' b_h + u over all admissible dates T_h; eq. (1), (4){c -}(5){p_end}
{p2col:Factor model}Z = eta 1' + Lambda F', F'1 = 0, F'F/T = I_r, observed through R; eq. (2){c -}(3){p_end}
{p2col:Step 1}observed-entry least squares (10) by alternating least squares; initial factors from
the SVD of the demeaned auxiliary block; factor mean moved to eta and factors renormalised at each
pass; sec. 3.1{p_end}
{p2col:Step 2}Z_check = R o Z + (1-R) o C_hat; Gamma_ik from observed residual pairs; mu_k =
F_k(Z_check) + N^{-1} sum_i (1-p_ik) Gamma_ik; eq. (11){c -}(12){p_end}
{p2col:Step 3, a_k}N^{-1} sum_i E[ebar_1i ebar_2i | C,R], the mean product removed by demeaning,
estimated from within-unit residual cross-covariances with lag cut-off L_T = ceil(ln T) and count
cut-off k_T = ceil(.5 T^{3/4}); eq. (7), (13){c -}(14){p_end}
{p2col:Step 3, b_k}not implemented: it is defined in Online Appendix A.1, A.4 and A.7; it is
identically zero in a balanced panel (Remark 2){p_end}
{p2col:Inference}unit-clustered score of the restored normal equations (provisional); the localized
multiplier bootstrap of sec. 3.4 needs Online Appendix B{p_end}
{p2colreset}{...}
{pstd}
The derivation of a_k: with sample demeaning over T_h, the expected idiosyncratic part of F_k is
p_ik Gamma_ik - E[ebar_1 ebar_2], since imputed entries carry no idiosyncratic error. Restoring
(1-p_ik) Gamma_ik and adding back E[ebar_1 ebar_2] yields the target mu_k of eq. (6).


{marker decisions}{...}
{title:Common conventions}

{pstd}
All horizons are estimated on the sample available at that horizon. Every command posts the
response of interest by horizon in {cmd:e(b)} with a diagonal {cmd:e(V)}, and the full results in
{cmd:e(irf)}, which {helpb lpfrontierplot} reads.


{title:Author}

{pstd}
Dr Merwan Roudane, merwanroudane920@gmail.com, {browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier:lpfrontier}, {helpb lpavg}, {helpb lpdr}, {helpb lpgmm}, {helpb xtlpcd},
{helpb xtmrlp}, {helpb lpfrontierplot}{p_end}
