{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolrgarch} {hline 2} Panel realized GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolrgarch} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolrgarch} fits the log-linear realized GARCH(1,1) model of Hansen, Huang and Shek (2012)
to panel data. Returns and a realized measure of volatility (realized variance, realized kernel, range)
are modelled jointly, so the variance responds to the more informative realized measure.


{title:Options}

{phang}{opth realized(varname)} is the realized measure (strictly positive, in the units of squared returns).{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
Return: r(it) = mu_i + x'b + sqrt(h(it)) z(it).
GARCH:  ln h(it) = omega_i + z'd + beta ln h(i,t-1) + gamma ln x(i,t-1).
Measurement: ln x(it) = xi + phi ln h(it) + tau1 z(it) + tau2 (z(it)^2 - 1) + u(it), u ~ N(0, sigma_u^2).
The joint log likelihood is reported. tau1 and tau2 form the leverage function. Persistence is
beta + gamma phi. {cmd:lnsigma_u} is ln(sigma_u).


{title:Examples}

{phang2}{cmd:. xtvolrgarch r, realized(rv) vfe}{p_end}
{phang2}{cmd:. xtvolrgarch r, realized(rk) distribution(t) vce(dk)}{p_end}


{title:References}

{phang}Hansen, P. R., Z. Huang, and H. H. Shek. 2012. Realized GARCH: A joint model for returns and realized measures of volatility. {it:Journal of Applied Econometrics} 27: 877-906.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
