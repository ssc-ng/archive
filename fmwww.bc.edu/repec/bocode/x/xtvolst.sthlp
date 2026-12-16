{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolst} {hline 2} Panel smooth-transition and threshold GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolst} {depvar} [{indepvars}] {ifin} [{cmd:,} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolst} fits GARCH models whose intercept, ARCH and GARCH coefficients move between two
regimes. The transition is smooth (logistic or exponential; Gonzalez-Rivera 1998, Hagerud 1997) or abrupt
(threshold). The transition variable is the lagged standardized residual or any variable in {cmd:transition()},
for example a lagged policy-uncertainty index or a recession indicator.


{title:Options}

{phang}{opt stform(name)}: {cmd:logistic} (default), {cmd:exponential} or {cmd:threshold}.{p_end}
{phang}{opth transition(varname)} is used at lag 1; default is the lagged standardized residual.{p_end}
{phang}{opt cthreshold(#)} fixes the threshold; {opt grid(#)} and {opt trim(#)} control the grid search.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
h(it) = exp(omega_i + z'd + psi F) + (alpha + gammaF F) e(i,t-1)^2 + (beta + betaF F) h(i,t-1),
F = 1/(1+exp(-kappa(s-c))) (logistic), 1-exp(-kappa(s-c)^2) (exponential) or 1[s <= c] (threshold),
with s the transition variable at t-1 (standardized when user supplied). In the threshold model c is
chosen by maximum likelihood over a trimmed grid and inference is conditional on c. Linearity
(psi = gammaF = betaF = 0) can be tested with {cmd:test}; under linearity kappa and c are not identified,
so use the threshold or logistic fit as the alternative with care.
The speed kappa is restricted to (0, 100] for the standardized transition variable; an estimate at
the bound means the transition is effectively abrupt, and {cmd:stform(threshold)} is the better model.


{title:Examples}

{phang2}{cmd:. xtvolst r, vfe}{p_end}
{phang2}{cmd:. xtvolst r, stform(threshold) transition(epu) grid(25)}{p_end}
{phang2}{cmd:. test [Variance]psi [Variance]gammaF [Variance]betaF}{p_end}


{title:References}

{phang}Gonzalez-Rivera, G. 1998. Smooth-transition GARCH models. {it:Studies in Nonlinear Dynamics and Econometrics} 3(2): 61-78.{p_end}
{phang}Hagerud, G. E. 1997. A new non-linear GARCH model. EFI Economic Research Institute, Stockholm.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
