{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtmiv" "help xtmiv"}{...}
{vieweralsosee "xtfdls" "help xtfdls"}{...}
{vieweralsosee "xtpvarqml" "help xtpvarqml"}{...}
{vieweralsosee "xtmivcompare" "help xtmivcompare"}{...}
{vieweralsosee "xtmivplot" "help xtmivplot"}{...}
{viewerjumpto "MIV and IV" "xtmiv_methods##miv"}{...}
{viewerjumpto "Variances" "xtmiv_methods##variance"}{...}
{viewerjumpto "Anderson-Hsiao" "xtmiv_methods##ah"}{...}
{viewerjumpto "FDLS, FDGMM, DDLS" "xtmiv_methods##fdls"}{...}
{viewerjumpto "FE-QML" "xtmiv_methods##qml"}{...}
{viewerjumpto "Decisions" "xtmiv_methods##decisions"}{...}
{viewerjumpto "Validation" "xtmiv_methods##validation"}{...}
{viewerjumpto "References" "xtmiv_methods##references"}{...}
{viewerjumpto "Author" "xtmiv_methods##author"}{...}
{viewerjumpto "Also see" "xtmiv_methods##alsosee"}{...}
{title:Title}

{phang}
{bf:xtmiv methods} {hline 2} The formulas behind the xtmiv package, mapped to the papers' equations

{pstd}{it:Pages:} {help xtmiv} {c |} {bf:methods} {c |} {help xtfdls} {c |} {help xtpvarqml}
{c |} {help xtmivcompare} {c |} {help xtmivplot}{p_end}

{pstd}
Equation numbers refer to Mehic & Nordstr{c o:}m (2026) unless another paper is named. Notation: unit
i = 1..N, period t, K variables y{c 94}(k), lag order p, differencing length d >= 1, L = p + d.


{marker miv}{...}
{title:MIV and IV (xtmiv)}

{p2colset 5 30 32 2}{...}
{p2col:{it:Step}}{it:Formula (equation)}{p_end}
{p2line}
{p2col:Dependent variable}Y = y_t - y_t-1 for the equation of {it:depvar}, rows t = L+1..T (Section II.B){p_end}
{p2col:Regressors}X: one column y{c 94}(k)_t-s for each variable k and lag s in the model (eq. 21){p_end}
{p2col:Instruments}Z = X - X~, with X~ the same variable at lag L: z = y{c 94}(k)_t-s - y{c 94}(k)_t-L (eq. 21){p_end}
{p2col:IV}phi = (Z'X){c 94}-1 Z'Y + e1 (eqs. 12, 21); e1 adds 1 to the first AR coefficient{p_end}
{p2col:Correction D}D_jk[s,.] = -1/2 sum (y{c 94}j_t-s - y{c 94}j_t-L)(y{c 94}k_t-s - y{c 94}k_t-L) (eq. 25){p_end}
{p2col:Correction B}B_jk[s,.] = 1/2 sum (y{c 94}j_t-s y{c 94}k_t-L - y{c 94}j_t-L y{c 94}k_t-s) (eqs. 26-27){p_end}
{p2col:MIV}phi = (Z'Z + D + B){c 94}-1 Z'Y + e1 (eqs. 16, 29){p_end}
{p2col:AR(p)}B = 0 and D = -1/2 diag(Z'Z) 1' (eq. 16); AR(1) with d = 1 is FDLS (eq. 4){p_end}
{p2col:MIV-m}phi = (sum_d Q_d{c 94}-1){c 94}-1 sum_d Z_d'Y_d + e1, d = 1..m, Q_d = A_d{c 94}-1 (Remark 7){p_end}
{p2line}
{p2colreset}{...}

{pstd}
Each d uses its own rows t = p+d+1..T. A row enters a given d only if every lag it needs exists, so
unbalanced panels and gaps are handled row by row.


{marker variance}{...}
{title:Variances (xtmiv)}

{p2colset 5 30 32 2}{...}
{p2col:{cmd:vce(conventional)}}sigma{c 94}2 Q (sum z_t z_t') Q' (Theorems 2(b,c) and 3(b,c)), where z_t is the
instrument summed over the stacked sets, so the overlap between sets is counted{p_end}
{p2col:sigma{c 94}2}sum (D e_it){c 94}2 / (2 n), e_it = y_it - X_it'phi: free of the fixed effects and defined
even when T - p - 1 = 1{p_end}
{p2col:{cmd:vce(robust)}}Q (sum_i S_i S_i') Q', S_i = sum_t z_t e~_it with e~ demeaned within unit: clustered by
unit, no small-sample factor (Remark 3){p_end}
{p2col:{cmd:vce(bootstrap)}}units drawn with replacement; each draw re-solves the estimating equations from the
units' own contributions to A and Z'Y (Table 4, Proposition 1){p_end}
{p2colreset}{...}


{marker ah}{...}
{title:Anderson-Hsiao (xtmiv, estimator(ahl) and estimator(ahd))}

{pstd}
Dy_t = DX phi + De_t, estimated by IV with instruments X at lag s+1 ({cmd:ahl}, levels) or the first
difference of X at lag s+1 ({cmd:ahd}, differences) (Anderson & Hsiao 1981, 1982). The error
De_t is MA(1), so the conventional variance is not offered; the default is clustered by unit.

{pstd}
For the AR(1) the footer also shows the fixed-T analytic variance of Phillips & Han (2015), evaluated
at the estimate: for the levels estimator
[2 sigma{c 94}2 E(Dy{c 94}2) + 2 sigma{c 94}4 (T-2)/(1+rho)] (1+rho){c 94}2 / [(T-1){c 94}2 sigma{c 94}4 N],
and for the differences estimator 2(1+rho)[2 + (T-3)(3-rho)] / [(T-2){c 94}2 (1-rho){c 94}2 N].


{marker fdls}{...}
{title:FDLS, FDGMM and DDLS (xtfdls; Han & Phillips 2010)}

{p2colset 5 30 32 2}{...}
{p2col:FDLS}pooled OLS of 2 Dy_t + Dy_t-1 on Dy_t-1 (eq. 3){p_end}
{p2col:Robust s.e.}sqrt(sum_i (sum_t Dy_t-1 e_t){c 94}2) / sum Dy_t-1{c 94}2 (eq. 6){p_end}
{p2col:Large T}Var = 2(1 + rho)/(nT) (Theorem 2){p_end}
{p2col:FDGMM}two step: instrument h_t Dy_t-1 with h = Omega{c 94}-1 D; Var = (n D' Omega{c 94}-1 D){c 94}-1 (Section 2.2){p_end}
{p2col:Exogenous x}alternate rho = FDLS on z = y - x'b and b = within regression of y_t - rho y_t-1 on
x_t - rho x_t-1, until (rho, b) settle (eqs. 14-16){p_end}
{p2col:DDLS}pooled OLS of 2 D2y_t + D2y_t-1 on D2y_t-1, theta = -(1-rho){c 94}2/(3-rho) (eq. 19){p_end}
{p2col:rho from theta}theta censored to [-1, 0]; rho = [2 + theta - sqrt(theta{c 94}2 - 8 theta)]/2 (Section 4){p_end}
{p2col:DDLS s.e.}eq. (20), robust; or the large-T limit W (Section 4){p_end}
{p2col:Unit-root tests}rho0 = sqrt(nT)(rho - 1)/2; heteroskedastic version (eq. 22); robust version with
eq. (6); DDLS: rho1 = theta/se(theta). All left-tailed N(0,1) (Section 5){p_end}
{p2colreset}{...}


{marker qml}{...}
{title:FE-QML panel VAR(1) (xtpvarqml; Binder, Hsiao & Pesaran 2005)}

{p2colset 5 30 32 2}{...}
{p2col:Model}Dw_it = Phi Dw_i,t-1 + De_it, t = 2..T (eq. 4.1){p_end}
{p2col:Initial condition}Var(Dw_i1) = C, Cov(Dw_i1, De_i2) = -Omega (assumption F1, eq. 4.2){p_end}
{p2col:Covariance}Var of (Dw_i1', De_i2', ..., De_iT')': block tridiagonal, C, 2 Omega on the diagonal,
-Omega next to it (eq. 4.3){p_end}
{p2col:Likelihood}-mNT/2 log 2pi - N/2 log|S| - 1/2 sum_i Dh_i' S{c 94}-1 Dh_i (eq. 4.4), maximised by
Newton-Raphson over vec(Phi) and the Cholesky factors of Omega and C{p_end}
{p2col:Variance}robust H{c 94}-1 G H{c 94}-1 (Proposition 4.1) or inverse Hessian{p_end}
{p2col:Time effects}cross-sectional mean of Dw_it subtracted at each t (Remark 4.3){p_end}
{p2col:Impulse responses}Phi{c 94}h and Phi{c 94}h P, P = chol(Omega); bands from draws of vec(Phi) ~
N(Phi-hat, V-hat){p_end}
{p2colreset}{...}


{marker decisions}{...}
{title:Decisions where the papers leave a choice}

{p 4 7 2}1. {it:Stacking for MIV-m.} The paper says the moments of d = 1..m are "stacked". The code combines
the per-d systems as (sum_d Q_d{c 94}-1){c 94}-1 sum_d Z_d'Y_d, each d on its own rows. This reproduces
the paper's Tables 1 and 3 within simulation error.{p_end}
{p 4 7 2}2. {it:sets(max)} uses d = 1..T-p-1, capped at 20 as in the note to the paper's Table 3.{p_end}
{p 4 7 2}3. {it:Regressors at lag 0} are an extension: s = 0 in eqs. (24)-(26). It needs strict exogeneity,
is not covered by the paper's theory, and is flagged in the output.{p_end}
{p 4 7 2}4. {it:Time effects} (Remark 1) are removed by cross-sectional demeaning at each period.{p_end}
{p 4 7 2}5. {it:Hahn-Kuersteiner} in {helpb xtmivcompare} is the AR(1) correction only; the paper does not
give its multivariate version.{p_end}
{p 4 7 2}6. {it:FE-QML} needs a balanced panel; incomplete units are dropped, not imputed.{p_end}


{marker validation}{...}
{title:Validation}

{p 8 11 2}- IV = {cmd:ivregress 2sls} on the same instruments, to 1e-16.{p_end}
{p 8 11 2}- MIV-1 for an AR(1) = FDLS by {cmd:regress}, to 1e-16.{p_end}
{p 8 11 2}- Anderson-Hsiao = {cmd:ivregress, vce(cluster)} (standard errors equal up to Stata's
small-sample factor).{p_end}
{p 8 11 2}- MIV-1, MIV-2, MIV-3 and IV in a bivariate VAR = an independent numpy implementation, to 1e-9.{p_end}
{p 8 11 2}- A numpy replica reproduces the means and root mean squared errors of the paper's Table 1
(VAR(1), N = 50, T = 10) and Table 3 (AR(2), N = 40, T = 13).{p_end}
{p 8 11 2}- FDLS and DDLS and their eq. (6) and (20) standard errors = {cmd:regress} with
{cmd:vce(cluster)} on the transformed data.{p_end}
{p 8 11 2}- FE-QML: same maximum as a scipy implementation of eq. (4.4); with N = 20000 every element of
Phi is within about one standard error of the truth.{p_end}


{marker references}{...}
{title:References}

{phang}
Mehic, A. and Nordstr{c o:}m, M. 2026. A new IV estimator of a panel VAR(p) model.
IFN Working Paper No. 1555, Research Institute of Industrial Economics, Stockholm.
{browse "https://doi.org/10.2139/ssrn.6553198":doi:10.2139/ssrn.6553198}.{p_end}

{phang}
Anderson, T. W. and Hsiao, C. 1981. Estimation of dynamic models with error components.
{it:Journal of the American Statistical Association} 76: 598-606.
{browse "https://doi.org/10.1080/01621459.1981.10477691":doi:10.1080/01621459.1981.10477691}.{p_end}

{phang}
Anderson, T. W. and Hsiao, C. 1982. Formulation and estimation of dynamic models using panel data.
{it:Journal of Econometrics} 18: 47-82.
{browse "https://doi.org/10.1016/0304-4076(82)90095-1":doi:10.1016/0304-4076(82)90095-1}.{p_end}

{phang}
Binder, M., Hsiao, C. and Pesaran, M. H. 2005. Estimation and inference in short panel vector
autoregressions with unit roots and cointegration. {it:Econometric Theory} 21: 795-837.
{browse "https://doi.org/10.1017/S0266466605050413":doi:10.1017/S0266466605050413}.{p_end}

{phang}
Han, C. and Phillips, P. C. B. 2010. GMM estimation for dynamic panels with fixed effects and strong
instruments at unity. {it:Econometric Theory} 26: 119-151.
{browse "https://doi.org/10.1017/S026646660909063X":doi:10.1017/S026646660909063X}.{p_end}

{phang}
Han, C., Phillips, P. C. B. and Sul, D. 2014. X-differencing and dynamic panel model estimation.
{it:Econometric Theory} 30: 201-251.
{browse "https://doi.org/10.1017/S0266466613000170":doi:10.1017/S0266466613000170}.{p_end}

{phang}
Phillips, P. C. B. and Han, C. 2015. The true limit distributions of the Anderson-Hsiao IV
estimators in panel autoregression. {it:Economics Letters} 127: 89-92.
{browse "https://doi.org/10.1016/j.econlet.2014.11.030":doi:10.1016/j.econlet.2014.11.030}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtmiv}, {helpb xtfdls}, {helpb xtpvarqml}, {helpb xtmivcompare}, {helpb xtmivplot}{p_end}
