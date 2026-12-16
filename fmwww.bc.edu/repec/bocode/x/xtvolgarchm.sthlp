{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolgarchm} {hline 2} Panel GARCH-in-mean


{title:Syntax}

{p 8 16 2}
{cmd:xtvolgarchm} {depvar} [{indepvars}] {ifin} [{cmd:,} {opt vmod:el(name)} {opt inm:ean(type)} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolgarchm} fits panel GARCH-in-mean models in which the conditional variance, standard deviation
or log variance enters the mean equation, as in Lee (2010) for output growth and volatility or
Grier and Perry (2000) for inflation uncertainty. Any variance family of {helpb xtvol} can be used.


{title:Options}

{phang}{opt vmodel(name)} variance model: {cmd:garch} (default), {cmd:gjr}, {cmd:egarch}, {cmd:aparch}, {cmd:tgarch},
{cmd:stgarch}, {cmd:figarch}, {cmd:midas} or {cmd:realized}.{p_end}
{phang}{opt inmean(type)} {cmd:variance} (default), {cmd:sd} or {cmd:logvariance}.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
y(it) = mu_i + x(it)'b + lambda g(h(it)) + e(it). The in-mean coefficient is labelled {cmd:lambda_var},
{cmd:lambda_sd} or {cmd:lambda_lnvar}. With the default within transformation the in-mean term is not
demeaned; {cmd:nofe} (pooled constant) or {cmd:mg} (unit constants) are exact alternatives.


{title:Examples}

{phang2}{cmd:. xtvolgarchm growth L.growth, inmean(sd) vfe}{p_end}
{phang2}{cmd:. xtvolgarchm infl L.infl, vmodel(egarch) inmean(logvariance) nofe}{p_end}


{title:References}

{phang}Lee, J. 2010. The link between output growth and volatility: Evidence from a GARCH model with panel data. {it:Economics Letters} 106: 143-145.{p_end}
{phang}Grier, K. B., and M. J. Perry. 2000. The effects of real and nominal uncertainty on inflation and output growth: Some GARCH-M evidence. {it:Journal of Applied Econometrics} 15: 45-58.{p_end}
{phang}Engle, R. F., D. M. Lilien, and R. P. Robins. 1987. Estimating time varying risk premia in the term structure: The ARCH-M model. {it:Econometrica} 55: 391-407.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
