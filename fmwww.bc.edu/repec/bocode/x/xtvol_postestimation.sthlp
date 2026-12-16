{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvol postestimation} {hline 2} Postestimation tools for the xtvol suite


{title:Description}

{pstd}
After {helpb xtvol} and its wrappers the following are available:

{p2colset 5 22 24 2}{...}
{p2col:{cmd:predict}}conditional variance, standard deviation, residuals, standardized residuals, fitted mean{p_end}
{p2col:{helpb xtvolmargins}}average marginal effects of variance regressors{p_end}
{p2col:{helpb xtvolcd}}cross-sectional dependence and panel ARCH diagnostics{p_end}
{p2col:{helpb xtvoldiag}}residual diagnostics and Nyblom-Hansen stability tests{p_end}
{p2col:{helpb xtvolgraph}}graphs: volatility, news impact curve, Q-Q, ACF, decay, coefficients, VaR{p_end}
{p2col:{helpb xtvolfcast}}multi-step and hold-out volatility forecasts{p_end}
{p2col:{helpb xtvoleval}}forecast losses, panel Diebold-Mariano and VaR backtests{p_end}
{p2col:{cmd:test}, {cmd:lincom}, {cmd:nlcom}, {cmd:lrtest}, {cmd:hausman}, {cmd:estimates}}standard tools{p_end}
{p2colreset}{...}


{title:Syntax for predict}

{p 8 16 2}
{cmd:predict} {newvar} {ifin} [{cmd:,} {it:statistic} {cmd:all}]

{synoptset 16}{...}
{synopthdr:statistic}
{synoptline}
{synopt:{opt v:ariance}}conditional variance h(it); the default{p_end}
{synopt:{opt sd}}conditional standard deviation{p_end}
{synopt:{opt r:esiduals}}residuals e(it){p_end}
{synopt:{opt std:resid}}standardized residuals e(it)/sqrt(h(it)){p_end}
{synopt:{opt xb}}fitted conditional mean (within-transformed when the mean has fixed effects){p_end}
{synoptline}

{pstd}
Predictions are made for the estimation sample; {cmd:all} uses every observation with the required
variables. Predictions rerun the variance recursion with the stored coefficients, so the data must be
in memory as at estimation.


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
