{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolbc} {hline 2} Split-panel jackknife bias correction for panel GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolbc} {depvar} [{indepvars}] {ifin} [{cmd:,} {opt vmod:el(name)} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolbc} corrects the incidental-parameter bias of fixed-effects panel GARCH estimators
when T is moderate, using the split-panel jackknife of Dhaene and Jochmans (2015). Each panel is split
at its midpoint in time, the model is re-estimated on both halves, and
b(SPJ) = 2 b(full) - [b(half 1) + b(half 2)]/2.
The correction removes the O(1/T) bias from the unit mean and variance intercepts without changing
the asymptotic variance, so the full-sample standard errors are reported.


{title:Options}

{phang}{opt vmodel(name)} any {helpb xtvol} variance model; default {cmd:garch}. {cmd:mg} is not allowed.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Examples}

{phang2}{cmd:. xtvolbc r, vfe}{p_end}
{phang2}{cmd:. matrix list e(bias)}{p_end}
{phang2}{cmd:. xtvolbc r, vmodel(egarch) vfe vce(robust)}{p_end}


{title:Stored results}

{pstd}In addition to the results of {helpb xtvol}: {cmd:e(b_full)}, {cmd:e(b_half1)}, {cmd:e(b_half2)} and {cmd:e(bias)} = b(full) - b(SPJ); {cmd:e(bc)} = {cmd:spj}.{p_end}


{title:References}

{phang}Dhaene, G., and K. Jochmans. 2015. Split-panel jackknife estimation of fixed-effect models. {it:Review of Economic Studies} 82: 991-1030.{p_end}
{phang}Fernandez-Val, I., and M. Weidner. 2018. Fixed effects estimation of large-T panel data models. {it:Annual Review of Economics} 10: 109-138.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
