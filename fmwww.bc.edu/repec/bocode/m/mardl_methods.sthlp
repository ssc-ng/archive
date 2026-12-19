{smcl}
{* *! mardl_methods 1.0.1  17dec2026}{...}
{vieweralsosee "mardl" "help mardl"}{...}
{vieweralsosee "mardl postestimation" "help mardl_postestimation"}{...}
{vieweralsosee "mardlplot" "help mardlplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] qreg" "help qreg"}{...}
{vieweralsosee "[R] regress" "help regress"}{...}
{viewerjumpto "Model" "mardl_methods##model"}{...}
{viewerjumpto "Estimation" "mardl_methods##estimation"}{...}
{viewerjumpto "Covariance" "mardl_methods##covariance"}{...}
{viewerjumpto "Tests" "mardl_methods##tests"}{...}
{viewerjumpto "Code map" "mardl_methods##map"}{...}
{viewerjumpto "Choices" "mardl_methods##choices"}{...}
{viewerjumpto "Validation" "mardl_methods##validation"}{...}
{viewerjumpto "References" "mardl_methods##references"}{...}
{viewerjumpto "Also see" "mardl_methods##alsosee"}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{bf:mardl methods} {hline 2}}Methods and formulas of the modal ARDL estimator{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help mardl:mardl} {c |} {help mardl_postestimation:postestimation} {c |}
{help mardlplot:graphs} {c |} {bf:methods}{p_end}


{marker model}{...}
{title:Model}

{pstd}
All equation, theorem and page numbers refer to Jing and Cho (2026). The conditional {it:mode} of
y_t is linear in the ARDL regressors, so that (eq. 1){p_end}

{p 8 8 2}y_t = a + sum_{c -(}j=1..p{c )-} phi_j y_{c -(}t-j{c )-} + sum_{c -(}j=0..q{c )-} theta_j' x_{c -(}t-j{c )-} + u_t,
   mode(u_t | F_{c -(}t-1{c )-}) = 0,{p_end}

{pstd}
where x_t is a k-vector of I(1) regressors that are not cointegrated among themselves. The
error-correction form (eq. 2) is{p_end}

{p 8 8 2}Dy_t = a + zeta (y_{c -(}t-1{c )-} - x_{c -(}t-1{c )-}'beta) + sum_{c -(}j=1..p-1{c )-} varphi_j Dy_{c -(}t-j{c )-}
 + sum_{c -(}j=0..q-1{c )-} psi_j' Dx_{c -(}t-j{c )-} + u_t{p_end}

{p 8 8 2}zeta = sum phi_j - 1, {space 2}gamma = sum theta_j, {space 2}beta = gamma/(1 - sum phi_j) {space 2}(eq. 5){p_end}
{p 8 8 2}varphi_j = -(phi_{c -(}j+1{c )-} + ... + phi_p){p_end}
{p 8 8 2}psi_0 = theta_0, {space 2}psi_j = -(theta_{c -(}j+1{c )-} + ... + theta_q){p_end}


{marker estimation}{...}
{title:Estimation}

{pstd}
{bf:Regression.} Equation (7) collects z_t = (1, Dx_t', ..., Dx_{c -(}t-q+1{c )-}', x_t', y_{c -(}t-1{c )-}, ..., y_{c -(}t-p{c )-})'
and its coefficient A = (a, delta, gamma, phi). The estimator maximizes{p_end}

{p 8 8 2}Q(A) = (1/n) sum_t (1/h) K((y_t - z_t'A)/h), {space 2}K = standard normal density.{p_end}

{pstd}
{bf:Bandwidth} (Remark 3(ii)). h = 1.6 n^(-1/7) MAD, where MAD is the median of |e_t - median(e)| and
e_t are the least-squares residuals. No normal-consistency factor is applied to the MAD.{p_end}

{pstd}
{bf:Modal EM} (Remark 3(i); Li, Ray, and Lindsay 2007). Starting from least squares, the E step
computes weights proportional to K((y_t - z_t'A)/h), and the M step is weighted least squares.
Each pass raises Q. Iterations stop when the largest change in the fitted values is below
{opt tolerance()} times h. A few Newton steps follow; a step is kept only if Q does not fall.{p_end}


{marker covariance}{...}
{title:Covariance matrix}

{pstd}
Define what_t = (1, Dx_t', ..., Dx_{c -(}t-q+1{c )-}')'. Let xtilde_t be the residual of x_t on what_t, and khat_t the
residual of (y_{c -(}t-1{c )-} - x_t'beta, ..., y_{c -(}t-p{c )-} - x_t'beta)' on what_t. With i a vector of ones,{p_end}

{p 8 8 2}omega = v2 f(0)/f2(0)^2, {space 2}v2 = 1/(4 sqrt(pi)) {space 2}(p. 18){p_end}
{p 8 8 2}f(0) and f2(0): Gaussian kernel estimates of the residual density and its second derivative at 0,
 with bandwidth 1.06 n^(-1/9) min(sd, IQR/1.349){p_end}

{p2colset 9 26 28 2}{...}
{p2col:phi}omega (sum khat khat')^-1 / h^3 {space 2}= Pi/(n h^3) {space 1}(Theorem 1){p_end}
{p2col:zeta}i'Var(phi) i{p_end}
{p2col:beta}omega (sum xtilde xtilde')^-1 / (h^3 (1 - i'phi)^2) {space 1}(Theorem 3){p_end}
{p2col:varphi}R1 Var(phi) R1' {space 1}(Theorem 4){p_end}
{p2col:psi}[I, -C] Psi [I, -C]'/(n h^3), C = Xi + S beta i' {space 1}(Theorem 5){p_end}
{p2colreset}{...}

{pstd}
where Xi holds the slopes of the auxiliary regressions of y_{c -(}t-i{c )-} - x_t'beta on what_t, and S selects the
rows of Dx_t. {cmd:mardl} builds these blocks as one linear map of three asymptotically independent
vectors, so {cmd:e(V)} is positive semidefinite and {helpb test}, {helpb lincom} and {helpb nlcom} apply directly.
The long-run block converges at rate n h^(3/2) and the short-run block at (n h^3)^(1/2); their covariance is
set to zero, as in the limit theory.{p_end}


{marker tests}{...}
{title:Wald tests}

{pstd}
All statistics have chi-squared limits under the null (Corollaries 1-5). For gamma two statistics are
needed, because the limit covariance matrix of gamma has rank one (Theorem 2(ii)):{p_end}

{phang2}o W(0) uses omega (sum xtilde xtilde')^-1/h^3 and is valid when Q beta = 0.{p_end}
{phang2}o W(1) uses i'Pi i (q'beta)^2/(n h^3) and is valid for one restriction with q'beta != 0.{p_end}

{pstd}
{cmd:estat wald gamma} reports both, together with the pretest of Q beta = 0 recommended in Remark 8(i).{p_end}


{marker map}{...}
{title:Map from code to paper}

{p2colset 5 34 36 2}{...}
{p2col:{it:Code}}{it:Paper}{p_end}
{p2line}
{p2col:{cmd:_mardl_fit}: Z, b0, mad, h}eq. (7), Remark 3(ii){p_end}
{p2col:{cmd:_mardl_mem}}Remark 3(i); Yao and Li (2014){p_end}
{p2col:{cmd:r.beta}}eq. (5){p_end}
{p2col:{cmd:r.ht, r.f0, r.f2, r.omega}}Section 2.2, p. 18{p_end}
{p2col:{cmd:Xt, r.XXi}}eq. (18), Theorems 2(i) and 3{p_end}
{p2col:{cmd:Kh, r.Pi}}Section 2.2, p. 19, Theorem 1{p_end}
{p2col:{cmd:Xi, C}}Section 2.2, pp. 21-22, Theorem 5{p_end}
{p2col:{cmd:G} (map to {cmd:e(b)}, {cmd:e(V)})}eqs (2), (6), Theorems 3-5, Remark 5(iv){p_end}
{p2col:{cmd:estat wald}}Corollaries 1-5, Remark 8{p_end}
{p2col:{cmd:estat compare}}Table 5{p_end}
{p2col:{cmd:estat roll}}Figure 3{p_end}
{p2line}
{p2colreset}{...}


{marker choices}{...}
{title:Implementation choices}

{phang}1. {it:R1.} Equation (6) prints R1 as a partitioned matrix whose dimensions do not give the (p-1) x p
matrix that Theorem 4 needs. The code uses the definition of varphi_j stated under eq. (2).{p_end}

{phang}2. {it:Psi.} Page 22 prints the sample moment of (Dx, khat) without centering. Theorem 5 defines the
target with a variance. The two agree if E(Dx) = 0, which the paper assumes. The default centers; option
{opt uncentered} gives the printed formula.{p_end}

{phang}3. {it:Lag selection.} The paper uses the BIC without naming the regression. {cmd:mardl} uses the
least-squares ARDL on a common sample.{p_end}

{phang}4. {it:Unequal q and exogenous variables.} Separate q_j per regressor and stationary regressors in
{opt exog()} enter with the stationary block Dx. They are extensions of the paper's setup.{p_end}

{phang}5. {it:Constant.} Its standard error follows the limit in Remark 5(iv). The smoothing bias
b_h = -(h^2/2) f3(0)/f2(0), with f3 the third derivative of the density, is neither estimated nor removed.{p_end}

{phang}6. {it:Not provided by the paper}, and therefore not offered: a cointegration test, deterministic trends,
and inference robust to serially correlated or heteroskedastic errors.{p_end}


{marker validation}{...}
{title:Validation}

{pstd}
Coefficients and standard errors agree with an independent implementation to a relative error below 1e-6.
The ancillary file {cmd:mardl_mc.do} reruns the designs of Tables 1-4 of the paper through {cmd:mardl};
{cmd:net get mardl} downloads it.{p_end}


{marker references}{...}
{title:References}

{phang}Cho, J. S., T.-H. Kim, and Y. Shin. 2015. Quantile cointegration in the autoregressive distributed-lag
modeling framework. {it:Journal of Econometrics} 188: 281-300. {browse "https://doi.org/10.1016/j.jeconom.2015.05.003"}.{p_end}

{phang}Hardle, W., J. S. Marron, and M. P. Wand. 1990. Bandwidth choice for density derivatives.
{it:Journal of the Royal Statistical Society, Series B} 52: 223-232.
{browse "https://doi.org/10.1111/j.2517-6161.1990.tb01783.x"}.{p_end}

{phang}Jing, X., and J. S. Cho. 2026. Modal estimation and inference of autoregressive distributed lag model
applied to COVID-19 pandemic data. Working paper 2026rwp-298, Yonsei University.
{browse "https://econpapers.repec.org/RePEc:yon:wpaper:2026rwp-298"}.{p_end}

{phang}Kemp, G. C. R., and J. M. C. Santos Silva. 2012. Regression towards the mode.
{it:Journal of Econometrics} 170: 92-101. {browse "https://doi.org/10.1016/j.jeconom.2012.03.002"}.{p_end}

{phang}Li, J., S. Ray, and B. G. Lindsay. 2007. A nonparametric statistical approach to clustering via mode
identification. {it:Journal of Machine Learning Research} 8: 1687-1723.{p_end}

{phang}Ullah, A., T. Wang, and W. Yao. 2023. Semiparametric partially linear varying coefficient modal
regression. {it:Journal of Econometrics} 235: 1001-1026. {browse "https://doi.org/10.1016/j.jeconom.2022.09.002"}.{p_end}

{phang}Yao, W., and L. Li. 2014. A new regression model: Modal linear regression.
{it:Scandinavian Journal of Statistics} 41: 656-671. {browse "https://doi.org/10.1111/sjos.12054"}.{p_end}


{title:Author}

{pstd}Merwan Roudane{p_end}
{pstd}{browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{p_end}
{pstd}{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}Package: {helpb mardl}, {help mardl_postestimation:mardl postestimation}, {helpb mardlplot}{p_end}
{psee}Stata: {helpb regress}, {helpb qreg}, {helpb test}{p_end}
