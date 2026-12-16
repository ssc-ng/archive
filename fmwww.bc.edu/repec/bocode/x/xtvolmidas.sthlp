{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolmidas} {hline 2} Panel GARCH-MIDAS


{title:Syntax}

{p 8 16 2}
{cmd:xtvolmidas} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolmidas} fits the GARCH-MIDAS model of Engle, Ghysels and Sohn (2013) to panel data. The
variance of each panel is the product of a short-run unit-mean GARCH component and a long-run component
driven by mixed-frequency regressors, for example daily stock returns of many countries and each country's
monthly industrial production growth or policy-uncertainty index.


{title:Options}

{phang}{opth midas(varlist)} lists the low-frequency variables. They must be constant within each
low-frequency period of a panel (their period means are used).{p_end}
{phang}{opth lfperiod(varname)} is an integer period identifier on a regular scale, such as a Stata monthly date.{p_end}
{phang}{opt mlags(#)} is the MIDAS window K; default 12.{p_end}
{phang}{opt twobeta} estimates both Beta parameters.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
h(it) = tau(it) g(it); g(it) = (1-alpha-beta) + alpha e(i,t-1)^2/tau(it) + beta g(i,t-1);
ln tau(it) = m_i + sum_j theta_j sum_{k=1}^K phi_k(w1,w2) X_j(i,s-k), where s is the low-frequency period of
observation t and phi_k are normalised Beta weights, phi_k proportional to (k/(K+1))^(w1-1)(1-k/(K+1))^(w2-1).
By default w1 = 1 (monotonically declining weights when w2 > 1). The intercept m_i is labelled {cmd:_cons}
(or {cmd:omega_u}{it:#} with {cmd:vfe}). The first {cmd:mlags()} low-frequency periods of each panel are
used as presample.


{title:Examples}

{phang2}{cmd:. * daily returns r, monthly variables ip and epu, month = mofd(date)}{p_end}
{phang2}{cmd:. xtvolmidas r, midas(ip epu) lfperiod(month) mlags(24) vfe}{p_end}
{phang2}{cmd:. xtvolmidas r, midas(epu) lfperiod(month) twobeta vce(robust)}{p_end}


{title:References}

{phang}Engle, R. F., E. Ghysels, and B. Sohn. 2013. Stock market volatility and macroeconomic fundamentals. {it:Review of Economics and Statistics} 95: 776-797.{p_end}
{phang}Conrad, C., and K. Loch. 2015. Anticipating long-term stock market volatility. {it:Journal of Applied Econometrics} 30: 1090-1114.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
