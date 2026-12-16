{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvoldcc} {hline 2} Panel dynamic conditional correlation GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvoldcc} {varlist} {ifin} [{cmd:,} {it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mode(within|across)}}several series per panel, or one series with panels as the cross-section{p_end}
{synopt:{opt pair:s(contiguous|all)}}pairs used in the composite likelihood ({cmd:across}); default {cmd:contiguous}{p_end}
{synopt:{opth xv:ars(varlist)}}mean regressors in each first-stage equation{p_end}
{synopt:{opt vmod:el(name)}}first-stage variance model; default {cmd:garch}{p_end}
{synopt:{opt vfe}, {opt nofe}, {opt dist:ribution()}}first-stage options, as in {helpb xtvol}{p_end}
{synopt:{opt vce(vcetype)}}{cmd:oim}, {cmd:opg}, {cmd:robust} or {cmd:dk} [{it:#}] for the DCC stage{p_end}
{synopt:{opt gen:corr(newvar)}}save the conditional correlation of the first two series ({cmd:within}){p_end}
{synopt:{opt tech:nique()}, {opt iter:ate()}, {opt trace}, {opt l:evel()}}maximization and reporting{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:xtvoldcc} fits the dynamic conditional correlation model of Engle (2002) to panel data in two
steps. Each series is first fitted with a univariate panel GARCH ({helpb xtvol}); the standardized
residuals then enter a DCC recursion whose parameters a and b are common across panels.
{pstd}
{cmd:mode(within)}: each panel has k >= 2 series (for example stock and bond returns of each country);
every panel has its own correlation target Qbar_i and its own correlation path.
{pstd}
{cmd:mode(across)}: one series per panel, and the panels themselves form the large cross-section of
correlated assets. The pooled DCC parameters are estimated by the composite likelihood of Engle, Shephard and
Sheppard (2008) and Pakel et al. (2021) over pairs of panels, which avoids inverting an N x N matrix. Use
{cmd:vce(dk)}, which is the default advice for composite likelihood, to account for overlapping pairs.


{title:Model}

{pstd}
Q(t) = (1-a-b) Qbar + a u(t-1)u(t-1)' + b Q(t-1); R(t) = diag(Q(t))^(-1/2) Q(t) diag(Q(t))^(-1/2),
with u the first-stage standardized residuals and Qbar their sample correlation. The second-stage log likelihood
contribution is -0.5[ln|R(t)| + u(t)'R(t)^(-1)u(t) - u(t)'u(t)]. Standard errors of a and b are conditional on the
first stage; the first-stage blocks of {cmd:e(V)} come from each univariate fit.


{title:Examples}

{phang2}{cmd:. xtvoldcc stock bond, vfe genc(rho_sb)}{p_end}
{phang2}{cmd:. xtvoldcc r, mode(across) pairs(all) vce(dk)}{p_end}


{title:Stored results}

{pstd}{cmd:e(b)}, {cmd:e(V)} (first-stage blocks and DCC a, b), {cmd:e(ll)}, {cmd:e(ll_dcc)}, {cmd:e(pers)} = a + b,
{cmd:e(N)}, {cmd:e(N_g)}, {cmd:e(T)}, {cmd:e(N_pairs)} ({cmd:across}), {cmd:e(mode)}, {cmd:e(vmodel)}, {cmd:e(cmd)} = {cmd:xtvoldcc}.{p_end}


{title:References}

{phang}Engle, R. F. 2002. Dynamic conditional correlation: A simple class of multivariate generalized autoregressive conditional heteroskedasticity models. {it:Journal of Business and Economic Statistics} 20: 339-350.{p_end}
{phang}Engle, R. F., N. Shephard, and K. Sheppard. 2008. Fitting vast dimensional time-varying covariance models. Working paper, University of Oxford.{p_end}
{phang}Pakel, C., N. Shephard, K. Sheppard, and R. F. Engle. 2021. Fitting vast dimensional time-varying covariance models. {it:Journal of Business and Economic Statistics} 39: 652-668.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
