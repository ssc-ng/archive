{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolgjr} {hline 2} Panel GJR-GARCH and threshold GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolgjr} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolgjr} fits the GJR-GARCH(p,q) model of Glosten, Jagannathan and Runkle (1993) to panel
data. With {cmd:zakoian}, it fits the threshold GARCH of Zakoian (1994), in which the conditional
standard deviation responds asymmetrically to shocks (APARCH with power 1).


{title:Options}

{phang}{opt zakoian} fits the threshold GARCH of Zakoian (1994) instead of GJR.{p_end}
{phang}{opt arch(#)} and {opt garch(#)} set the lag orders; the asymmetry term uses lag 1.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
GJR: h(it) = exp(omega_i + z'd) + sum alpha_j e(i,t-j)^2 + gamma e(i,t-1)^2 1[e(i,t-1)<0] + sum beta_j h(i,t-j).
Persistence is sum(alpha) + sum(beta) + gamma/2 (symmetric errors).
{pstd}
TGARCH ({cmd:zakoian}): sd(it) = exp(omega_i + z'd) + alpha(|e(i,t-1)| - gamma e(i,t-1)) + beta sd(i,t-1).


{title:Examples}

{phang2}{cmd:. xtvolgjr r, vfe distribution(t)}{p_end}
{phang2}{cmd:. xtvolgjr r, arch(2) garch(1) vce(dk)}{p_end}
{phang2}{cmd:. xtvolgjr r, zakoian}{p_end}


{title:References}

{phang}Glosten, L. R., R. Jagannathan, and D. E. Runkle. 1993. On the relation between the expected value and the volatility of the nominal excess return on stocks. {it:Journal of Finance} 48: 1779-1801.{p_end}
{phang}Zakoian, J.-M. 1994. Threshold heteroskedastic models. {it:Journal of Economic Dynamics and Control} 18: 931-955.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
