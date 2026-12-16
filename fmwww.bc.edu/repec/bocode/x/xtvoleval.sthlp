{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvoleval} {hline 2} Panel volatility forecast evaluation and VaR backtests


{title:Syntax}

{p 8 16 2}
{cmd:xtvoleval} {it:fcast1} [{it:fcast2}] {ifin} {cmd:,} {opth proxy(varname)} [{opt dkl:ag(#)}]

{p 8 16 2}
{cmd:xtvoleval} {ifin} {cmd:,} {opth var(varname)} {opth ret:urn(varname)} [{opt alp:ha(#)} {opt dkl:ag(#)}]


{title:Description}

{pstd}
{cmd:xtvoleval} evaluates panel volatility forecasts. The data must be {cmd:xtset}.
{pstd}
{bf:Loss-based comparison.} For one or two variance forecasts it reports the mean squared error and the
QLIKE loss ln(f) + proxy/f, which are robust to noise in the volatility proxy (Patton 2011); the proxy is
typically a squared return or a realized variance. With two forecasts it reports a panel Diebold-Mariano
test of equal average predictive accuracy: the loss differential is averaged over panels at each date and
its mean is tested with a HAC variance over time, which is robust to cross-sectional dependence in the
spirit of Qu, Timmermann and Zhu (2024). The number of units whose own DM test rejects is also shown.
{pstd}
{bf:VaR backtests.} Hits are r(it) < VaR(it). For every panel it computes the Kupiec (1995) unconditional
coverage LR, the Christoffersen (1998) independence LR and their sum; panel statistics add these over
panels (valid under cross-sectional independence), and a Driscoll-Kraay-type z test of the pooled hit rate
against alpha is robust to cross-sectional dependence.


{title:Options}

{phang}{opth proxy(varname)} volatility proxy.{p_end}
{phang}{opth var(varname)} VaR forecasts; {opth return(varname)} realized returns.{p_end}
{phang}{opt alpha(#)} VaR level; default 0.05.{p_end}
{phang}{opt dklag(#)} HAC lags; default floor(4(T/100)^(2/9)).{p_end}


{title:Examples}

{phang2}{cmd:. xtvoleval hgarch hegarch if year >= 2025, proxy(rv)}{p_end}
{phang2}{cmd:. xtvoleval, var(var1) return(r) alpha(.01)}{p_end}
{phang2}{cmd:. matrix list r(units)}{p_end}


{title:Stored results}

{pstd}Loss mode: {cmd:r(mse1)}, {cmd:r(qlike1)}, {cmd:r(mse2)}, {cmd:r(qlike2)}, {cmd:r(dm_mse)}, {cmd:r(p_mse)}, {cmd:r(dm_qlike)}, {cmd:r(p_qlike)}, {cmd:r(loss)}.
VaR mode: {cmd:r(LRuc)}, {cmd:r(LRind)}, {cmd:r(LRcc)}, {cmd:r(N_units)}, {cmd:r(hitrate)}, {cmd:r(z_hit)}, {cmd:r(units)}.{p_end}


{title:References}

{phang}Christoffersen, P. F. 1998. Evaluating interval forecasts. {it:International Economic Review} 39: 841-862.{p_end}
{phang}Diebold, F. X., and R. S. Mariano. 1995. Comparing predictive accuracy. {it:Journal of Business and Economic Statistics} 13: 253-263.{p_end}
{phang}Kupiec, P. H. 1995. Techniques for verifying the accuracy of risk measurement models. {it:Journal of Derivatives} 3: 73-84.{p_end}
{phang}Patton, A. J. 2011. Volatility forecast comparison using imperfect volatility proxies. {it:Journal of Econometrics} 160: 246-256.{p_end}
{phang}Qu, R., A. Timmermann, and Y. Zhu. 2024. Comparing forecasting performance with panel data. {it:International Journal of Forecasting} 40: 918-941.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
