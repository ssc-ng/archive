{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolfigarch} {hline 2} Panel FIGARCH long-memory volatility


{title:Syntax}

{p 8 16 2}
{cmd:xtvolfigarch} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolfigarch} fits the fractionally integrated GARCH(1,d,1) model of Baillie, Bollerslev and
Mikkelsen (1996) to panel data, with a common long-memory parameter d across panels (or unit-specific d
with {cmd:mg}). Shocks to volatility die out at a hyperbolic rate, so there is no finite half-life.


{title:Options}

{phang}{opt figlags(#)} sets the truncation lag; default 1000 (or T if smaller).{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
h(it) = exp(omega_i + z'd)/(1-beta) + lambda(L) e(it)^2, lambda(L) = 1 - (1-phi L)(1-L)^d/(1-beta L),
truncated at {cmd:figlags()} lags (default 1000), with presample squared residuals set to the panel's
residual variance. The estimator requires 0 < d < 1 and beta < 1; positivity of the lambda weights is not
imposed but the likelihood rejects any parameter value that yields a non-positive variance.
Panels must not have interior gaps.


{title:Examples}

{phang2}{cmd:. xtvolfigarch r, vfe}{p_end}
{phang2}{cmd:. xtvolfigarch r, figlags(500) vce(dk)}{p_end}


{title:References}

{phang}Baillie, R. T., T. Bollerslev, and H. O. Mikkelsen. 1996. Fractionally integrated generalized autoregressive conditional heteroskedasticity. {it:Journal of Econometrics} 74: 3-30.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
