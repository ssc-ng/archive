{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvolgarchx" "help xtvolgarchx"}{...}
{title:Title}

{phang}
{bf:xtvolmargins} {hline 2} Volatility marginal effects of variance regressors


{title:Syntax}

{p 8 16 2}
{cmd:xtvolmargins} [{cmd:,} {opt l:evel(#)}]


{title:Description}

{pstd}
{cmd:xtvolmargins} follows {helpb xtvol} or {helpb xtvolgarchx} when the model has variance
regressors in {cmd:het()}. For each regressor it reports the average impact (SR) and long-run (LR) effects on
the conditional variance, in levels and in percent, with delta-method standard errors. See {helpb xtvolgarchx}
for formulas and references.


{title:Stored results}

{pstd}{cmd:r(b)} effects; {cmd:r(V)} their variance matrix.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
