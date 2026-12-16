{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolcd} {hline 2} Cross-sectional dependence and panel ARCH diagnostics


{title:Syntax}

{p 8 16 2}
{cmd:xtvolcd} [{cmd:,} {opt l:ags(#)} {opt rep:s(#)} {opt seed(#)}]


{title:Description}

{pstd}
{cmd:xtvolcd} tests the standardized residuals of the last {helpb xtvol} family model for
cross-sectional dependence and remaining ARCH effects. Panel GARCH models assume that the standardized
shocks are independent across units; common volatility shocks (global financial cycles, oil shocks) violate
this and make the usual standard errors and ARCH tests oversized.
{pstd}
Part A applies the CD test of Pesaran (2015), the CDw test of Juodis and Reese (2022), the Breusch-Pagan LM
test and Pesaran's scaled LM test to z(it) (common shocks in returns) and to z(it)^2 - 1 (common shocks in
volatility). Pairwise correlations use all periods common to each pair, so unbalanced panels are handled.
{pstd}
Part B tests for remaining ARCH: unit-by-unit Engle LM tests on z^2 are combined into Z-bar =
sqrt(N)[mean(LM_i) - q]/sqrt(2q). Under cross-sectional dependence this statistic is oversized, so two
robust versions are reported: a bootstrap that resamples whole cross-sections over time (which preserves
contemporaneous dependence while destroying serial dependence, that is, imposing the null), and a
CA-augmented version in which each test regression includes the cross-section average of z^2 and its lags
(in the spirit of Pesaran 2006). These extend the basic panel ARCH test of {cmd:lmharchxt}.


{title:Options}

{phang}{opt lags(#)} ARCH lags q; default 1.{p_end}
{phang}{opt reps(#)} bootstrap replications; default 0 (none).{p_end}
{phang}{opt seed(#)} random-number seed for the bootstrap and the CDw weights.{p_end}


{title:Examples}

{phang2}{cmd:. xtvol r, vfe}{p_end}
{phang2}{cmd:. xtvolcd, lags(5) reps(499) seed(2026)}{p_end}
{pstd}If CD rejects, re-estimate with {cmd:vce(dk)} for inference robust to cross-sectional dependence.{p_end}


{title:Stored results}

{pstd}{cmd:r(cd_z)}, {cmd:r(p_cd_z)}, {cmd:r(cd_z2)}, {cmd:r(p_cd_z2)}, {cmd:r(cdw_z)}, {cmd:r(cdw_z2)}, {cmd:r(lm_z)}, {cmd:r(lm_z2)},
{cmd:r(lms_z)}, {cmd:r(lms_z2)}, {cmd:r(zbar)}, {cmd:r(p_zbar)}, {cmd:r(zbar_ca)}, {cmd:r(p_zbar_ca)}, {cmd:r(p_zbar_boot)},
{cmd:r(N)}, {cmd:r(T)}, and the matrix {cmd:r(cd)} (rows: z, z^2-1; columns: CD, LM, scaled LM, CDw, mean |rho|, pairs).{p_end}


{title:References}

{phang}Juodis, A., and S. Reese. 2022. The incidental parameters problem in testing for remaining cross-section correlation. {it:Journal of Business and Economic Statistics} 40: 1191-1203.{p_end}
{phang}Pesaran, M. H. 2004. General diagnostic tests for cross section dependence in panels. CESifo Working Paper 1229.{p_end}
{phang}Pesaran, M. H. 2006. Estimation and inference in large heterogeneous panels with a multifactor error structure. {it:Econometrica} 74: 967-1012.{p_end}
{phang}Pesaran, M. H. 2015. Testing weak cross-sectional dependence in large panels. {it:Econometric Reviews} 34: 1089-1117.{p_end}
{phang}Engle, R. F. 1982. Autoregressive conditional heteroscedasticity with estimates of the variance of United Kingdom inflation. {it:Econometrica} 50: 987-1007.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
