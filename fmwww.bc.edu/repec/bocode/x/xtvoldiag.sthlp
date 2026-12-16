{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{vieweralsosee "xtvolcd" "help xtvolcd"}{...}
{title:Title}

{phang}
{bf:xtvoldiag} {hline 2} Residual diagnostics and parameter-stability tests after panel volatility models


{title:Syntax}

{p 8 16 2}
{cmd:xtvoldiag} [{cmd:,} {opt l:ags(#)} {opt arch:lags(#)} {opth het:vars(varlist)} {opt nonyb:lom} {opt sim:s(#)} {opt seed(#)} {opt det:ail}]


{title:Description}

{pstd}
{cmd:xtvoldiag} tests whether the standardized residuals z(it) = e(it)/sqrt(h(it)) of the last {helpb xtvol}
family model behave as the model assumes: no remaining autocorrelation, no remaining ARCH, no unmodelled
asymmetry, no heteroskedasticity related to observed variables, a common scale across panels, the assumed
distribution, and constant parameters over time. Every test is computed panel by panel and then combined, or
computed on the pooled residuals with panel-clustered inference.
{pstd}
{bf:Normality.} Jarque-Bera tests by panel (summed into a chi2(2N) statistic) and pooled skewness,
excess-kurtosis and Jarque-Bera tests. With {cmd:distribution(t)} rejection of normality is expected.
{pstd}
{bf:Serial correlation and remaining ARCH.} Ljung-Box Q statistics on z (serial correlation in the mean)
and on z^2 (McLeod and Li 1983), and Engle LM tests, combined across panels as
Z-bar = sqrt(N)[mean(stat_i) - df]/sqrt(2 df). For a version robust to cross-sectional dependence, see {helpb xtvolcd}.
{pstd}
{bf:Asymmetry.} The sign-bias, negative size-bias and positive size-bias tests of Engle and Ng (1993) from the
pooled regression of z^2(it) on 1[z(i,t-1)<0], 1[z(i,t-1)<0]z(i,t-1) and 1[z(i,t-1)>=0]z(i,t-1), with panel-clustered
Wald statistics. Rejection after a symmetric GARCH points to GJR, EGARCH or APARCH.
{pstd}
{bf:Heteroskedasticity.} A panel-clustered Wald test of z^2 on the mean regressors and variance regressors (or the
variables in {cmd:hetvars()}): any remaining dependence of the scaled variance on observables indicates a
misspecified variance equation.
{pstd}
{bf:Equal scale across panels.} The Brown and Forsythe (1974) test of equal variances of z across panels.
Rejection after a model with a common variance intercept suggests {cmd:vfe} or {cmd:mg}.
{pstd}
{bf:Parameter stability.} A panel version of the Nyblom (1989) and Hansen (1992) test. Observation scores are
summed over panels at each date; L = T^(-1) sum_t S(t)' V^(-1) S(t) with S(t) the cumulated scores and V their
outer product. Individual statistics are given for each common parameter and a joint statistic for all of them;
p-values come from simulated integrals of squared Brownian bridges. Unit variance intercepts are excluded.


{title:Options}

{phang}{opt lags(#)} Ljung-Box lags; default 10.{p_end}
{phang}{opt archlags(#)} ARCH-LM lags; default 5.{p_end}
{phang}{opth hetvars(varlist)} regressors for the heteroskedasticity test; default the model's mean and variance regressors.{p_end}
{phang}{opt nonyblom} skips the stability test, which needs numerical scores and can take time with many parameters.{p_end}
{phang}{opt sims(#)} simulations for the stability p-values; default 2000.{p_end}
{phang}{opt seed(#)} random-number seed.{p_end}
{phang}{opt detail} adds a table of unit-level results.{p_end}


{title:Examples}

{phang2}{cmd:. xtvol r x, vfe}{p_end}
{phang2}{cmd:. xtvoldiag, lags(20) detail}{p_end}
{phang2}{cmd:. xtvoldiag, hetvars(epu oil) nonyblom}{p_end}


{title:Stored results}

{pstd}{cmd:r(tests)} (rows: JB_sum skew kurt JB_pooled LB_z LB_z2 ARCHLM EN_joint EN_sign EN_neg EN_pos het BF; columns: stat df p),
{cmd:r(units)} (unit-level results), {cmd:r(nyblom)}, {cmd:r(nyblom_joint)}, {cmd:r(p_nyblom_joint)}, {cmd:r(N)}.{p_end}


{title:References}

{phang}Brown, M. B., and A. B. Forsythe. 1974. Robust tests for the equality of variances. {it:Journal of the American Statistical Association} 69: 364-367.{p_end}
{phang}Engle, R. F., and V. K. Ng. 1993. Measuring and testing the impact of news on volatility. {it:Journal of Finance} 48: 1749-1778.{p_end}
{phang}Hansen, B. E. 1992. Testing for parameter instability in linear models. {it:Journal of Policy Modeling} 14: 517-533.{p_end}
{phang}Jarque, C. M., and A. K. Bera. 1987. A test for normality of observations and regression residuals. {it:International Statistical Review} 55: 163-172.{p_end}
{phang}Ljung, G. M., and G. E. P. Box. 1978. On a measure of lack of fit in time series models. {it:Biometrika} 65: 297-303.{p_end}
{phang}McLeod, A. I., and W. K. Li. 1983. Diagnostic checking ARMA time series models using squared-residual autocorrelations. {it:Journal of Time Series Analysis} 4: 269-273.{p_end}
{phang}Nyblom, J. 1989. Testing for the constancy of parameters over time. {it:Journal of the American Statistical Association} 84: 223-230.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
