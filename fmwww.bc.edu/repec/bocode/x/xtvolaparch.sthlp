{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolaparch} {hline 2} Panel asymmetric power ARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolaparch} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolaparch} fits the asymmetric power ARCH (APARCH) model of Ding, Granger and Engle (1993)
to panel data. The power delta is estimated, or fixed with {cmd:delta(#)}: delta = 2 gives a GJR-type
model in variances and delta = 1 the Zakoian TGARCH.


{title:Options}

{phang}{opt delta(#)} fixes the power; by default it is estimated.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
h(it)^(delta/2) = exp(omega_i + z'd) + alpha(|e(i,t-1)| - gamma e(i,t-1))^delta + beta h(i,t-1)^(delta/2),
with delta > 0 and |gamma| < 1. Persistence is beta + alpha E(|z| - gamma z)^delta, evaluated with the Gaussian
moment of Ding, Granger and Engle (1993). The power is weakly identified in short samples; inspect its
standard error and consider fixing it.


{title:Examples}

{phang2}{cmd:. xtvolaparch r, vfe}{p_end}
{phang2}{cmd:. xtvolaparch r, delta(1.5) vce(robust)}{p_end}


{title:References}

{phang}Ding, Z., C. W. J. Granger, and R. F. Engle. 1993. A long memory property of stock market returns and a new model. {it:Journal of Empirical Finance} 1: 83-106.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
