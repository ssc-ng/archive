{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolgarchx} {hline 2} Panel GARCH-X with volatility marginal effects


{title:Syntax}

{p 8 16 2}
{cmd:xtvolgarchx} {depvar} [{indepvars}] {ifin} {cmd:,} {opth het(varlist)} [{opt vmod:el(name)} {it:xtvol_options}]

{p 8 16 2}
{cmd:xtvolmargins} [{cmd:,} {opt l:evel(#)}]


{title:Description}

{pstd}
{cmd:xtvolgarchx} fits panel GARCH models with exogenous variables in the variance equation, for
example policy uncertainty, oil-price shocks, institutional quality or capital-account openness.
{cmd:xtvolmargins} then reports how a change in each variable moves the conditional variance:
the impact (short-run) effect and the long-run effect once volatility dynamics have settled, in levels
and in percent, averaged over the estimation sample, with delta-method standard errors. The raw
coefficients of a GARCH variance equation are hard to interpret (Benton, Jordan and Philips 2026), so these
effects are what should be reported.


{title:Options}

{phang}{opth het(varlist)} variance regressors.{p_end}
{phang}{opt vmodel(name)} any {helpb xtvol} variance model except {cmd:midas}.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
In GARCH-type models omega(it) = exp(omega_i + z(it)'d), so dh/dz_k = omega(it) d_k at impact and
dh/dz_k / (1 - persistence) in the long run. In EGARCH and realized GARCH, d_k is the impact semi-elasticity
of h, and d_k/(1-beta) (EGARCH) or d_k/(1-beta-gamma phi) (realized GARCH) the long-run semi-elasticity.
For FIGARCH only impact effects are defined.


{title:Examples}

{phang2}{cmd:. xtvolgarchx r, het(epu oilvol) vfe vce(dk)}{p_end}
{phang2}{cmd:. xtvolmargins}{p_end}
{phang2}{cmd:. xtvolgarchx r, het(epu) vmodel(egarch)}{p_end}
{phang2}{cmd:. xtvolmargins, level(90)}{p_end}


{title:Stored results}

{pstd}{cmd:xtvolmargins} stores {cmd:r(b)} (effects) and {cmd:r(V)} (their variance).{p_end}


{title:References}

{phang}Benton, Jordan, and Philips. 2026. Volatility dynamics in ARCH-GARCH models. {it:Stata Journal}, forthcoming (introduces the {cmd:gbmake} and {cmd:gbplot} commands).{p_end}
{phang}Engle, R. F., and V. K. Ng. 1993. Measuring and testing the impact of news on volatility. {it:Journal of Finance} 48: 1749-1778.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
