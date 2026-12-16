{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolmg} {hline 2} Mean-group heterogeneous panel GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolmg} {depvar} [{indepvars}] {ifin} [{cmd:,} {opt vmod:el(name)} {opt mino:bs(#)} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolmg} fits a volatility model separately for every panel and reports the mean-group
estimator, the simple average of the unit coefficients, with the nonparametric mean-group variance of
Pesaran and Smith (1995). It is the natural estimator when volatility dynamics differ across countries
or firms. A Swamy-type chi-squared statistic tests whether all units share the same coefficients.


{title:Options}

{phang}{opt vmodel(name)} any {helpb xtvol} variance model; default {cmd:garch}.{p_end}
{phang}{opt minobs(#)} skips panels with fewer observations; default 30.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
b_MG = N^(-1) sum b_i, Var(b_MG) = [N(N-1)]^(-1) sum (b_i - b_MG)(b_i - b_MG)'. Each unit has its own
mean constant. Units that fail to converge are dropped from the average and their row of {cmd:e(B_i)} is
missing. The homogeneity statistic sum (b_i - b_MG)' V_i^(-1) (b_i - b_MG) is compared with chi2(k(N-1)).
The persistence in the output is the average of the unit persistences, with its mean-group standard error.


{title:Examples}

{phang2}{cmd:. xtvolmg r, vmodel(gjr)}{p_end}
{phang2}{cmd:. matrix list e(B_i)}{p_end}
{phang2}{cmd:. predict h, variance}{p_end}


{title:References}

{phang}Pesaran, M. H., and R. Smith. 1995. Estimating long-run relationships from dynamic heterogeneous panels. {it:Journal of Econometrics} 68: 79-113.{p_end}
{phang}Swamy, P. A. V. B. 1970. Efficient inference in a random coefficient regression model. {it:Econometrica} 38: 311-323.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
