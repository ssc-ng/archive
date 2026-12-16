{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolsp} {hline 2} Spatiotemporal panel GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolsp} {depvar} [{indepvars}] {ifin} {cmd:,} {opt w:matrix(matname)} [{opt sp:atial(list)} {opt vmod:el(name)} {opt nownorm} {it:xtvol_options}]


{title:Description}

{pstd}
{cmd:xtvolsp} fits panel GARCH models in which the variance of each unit also responds to the
lagged squared shocks and lagged variances of its neighbours, defined by a spatial weights matrix W
(geographic contiguity, trade shares, financial linkages). This is the spatially lagged volatility
spillover structure of Borovkova and Lopuhaa (2012) and Caporin and Paruolo (2015) with time-lagged
spatial terms, so the likelihood needs no Jacobian.


{title:Options}

{phang}{opt wmatrix(matname)} N x N weights; rows and columns ordered by ascending panel identifier.{p_end}
{phang}{opt spatial(list)} {cmd:arch}, {cmd:garch} or both (default).{p_end}
{phang}{opt vmodel(name)} {cmd:garch} (default) or {cmd:gjr}.{p_end}
{phang}{opt nownorm} keeps W as supplied; by default rows are normalised to sum to one.{p_end}
{pstd}
All options of {helpb xtvol} are allowed, including {cmd:vfe}, {cmd:nofe}, {cmd:het()},
{cmd:inmean()}, {cmd:distribution(t)}, {cmd:mg} and {cmd:vce(robust)} or {cmd:vce(dk)}. Use {helpb xtvol_postestimation:predict},
{helpb xtvolcd}, {helpb xtvolfcast} and {helpb xtvoleval} after estimation.


{title:Model}

{pstd}
h(it) = exp(omega_i + z'd) + alpha e(i,t-1)^2 + beta h(i,t-1) + rho_arch sum_j w_ij e(j,t-1)^2
+ rho_garch sum_j w_ij h(j,t-1). With row-normalised W, persistence is alpha + beta + rho_arch + rho_garch.
Balanced panels are recommended: a missing neighbour carries its last observed values forward.
Because neighbouring variances co-move, beta and rho_garch can be hard to separate in short
panels; their sum is well determined, and {cmd:spatial(arch)} is a robust simpler choice.


{title:Examples}

{phang2}{cmd:. spmatrix ...  (or build W in Mata)}{p_end}
{phang2}{cmd:. matrix W = ...}{p_end}
{phang2}{cmd:. xtvolsp r, wmatrix(W) vfe vce(dk)}{p_end}
{phang2}{cmd:. xtvolsp r, wmatrix(W) spatial(arch) vmodel(gjr)}{p_end}


{title:References}

{phang}Borovkova, S., and R. Lopuhaa. 2012. Spatial GARCH: A model for spatial volatility. {it:Journal of Time Series Econometrics} 4(1).{p_end}
{phang}Caporin, M., and P. Paruolo. 2015. Proximity-structured multivariate volatility models. {it:Econometric Reviews} 34: 559-593.{p_end}
{phang}Otto, P., and W. Schmid. 2021. Generalized spatial and spatiotemporal ARCH models. arXiv:2106.10477.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
