{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolegarch} {hline 2} Panel EGARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolegarch} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolegarch} fits the exponential GARCH model of Nelson (1991) to panel data. The log
variance of each panel follows its own recursion; the ARCH, leverage and GARCH parameters are common
to all panels (or unit specific with {cmd:mg}). Because the model is in logs, no parameter restrictions
are needed for a positive variance, and variance regressors in {cmd:het()} enter ln h linearly.


{title:Options}

{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
ln h(it) = omega_i + z(it)'d + alpha(|z(i,t-1)| - E|z|) + gamma z(i,t-1) + beta ln h(i,t-1),
where z = e/sqrt(h) and E|z| is sqrt(2/pi) under normality or its Student t counterpart.
gamma < 0 means negative shocks raise volatility more than positive shocks of the same size.
Persistence is beta. The variance intercepts are labelled {cmd:_cons} (or {cmd:omega_u}{it:#} with {cmd:vfe})
and are in log-variance units.


{title:Examples}

{phang2}{cmd:. xtset market day}{p_end}
{phang2}{cmd:. xtvolegarch r, vfe vce(robust)}{p_end}
{phang2}{cmd:. xtvolegarch r L.r, distribution(t) vce(dk 5)}{p_end}
{phang2}{cmd:. xtvolegarch r, mg}{p_end}


{title:References}

{phang}Nelson, D. B. 1991. Conditional heteroskedasticity in asset returns: A new approach. {it:Econometrica} 59: 347-370.{p_end}
{phang}Cermeno, R., and K. B. Grier. 2006. Conditional heteroskedasticity and cross-sectional dependence in panel data: An empirical study of inflation uncertainty in the G7 countries. In {it:Panel Data Econometrics}, ed. B. H. Baltagi. Amsterdam: Elsevier.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
