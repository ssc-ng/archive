{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolbekk} {hline 2} Panel BEKK multivariate GARCH


{title:Syntax}

{p 8 16 2}
{cmd:xtvolbekk} {varlist} {ifin} [{cmd:,} {opth xv:ars(varlist)} {opt diag:onal} {opt novt} {opt vce(vcetype)} {opt tech:nique()} {opt iter:ate()} {opt trace} {opt l:evel()}]


{title:Description}

{pstd}
{cmd:xtvolbekk} fits the BEKK(1,1) multivariate GARCH model of Engle and Kroner (1995) to panels in which
each unit has k = 2 to 4 series, such as exchange-rate and stock returns of each country, or oil and food
prices in each market. The A and B matrices, and therefore the shock and volatility spillovers between the
series, are common to all panels. Each panel keeps its own unconditional covariance through variance
targeting (Pedersen and Rahbek 2014), so heterogeneity in volatility levels does not bias the dynamics.
Stata's {helpb mgarch} has no BEKK model.


{title:Options}

{phang}{opth xvars(varlist)} regressors in every mean equation; means are unit-demeaned (fixed effects) and
the residuals of a pooled within regression enter the BEKK stage.{p_end}
{phang}{opt diagonal} restricts A and B to be diagonal (no spillovers).{p_end}
{phang}{opt novt} replaces variance targeting by a common lower-triangular C.{p_end}
{phang}{opt vce()} {cmd:oim}, {cmd:opg}, {cmd:robust} (clustered by panel) or {cmd:dk} [{it:#}].{p_end}


{title:Model}

{pstd}
H(it) = C_i C_i' + A' e(i,t-1) e(i,t-1)' A + B' H(i,t-1) B, with C_i C_i' = S_i - A'S_iA - B'S_iB and S_i the
sample covariance of panel i. a11 > 0 and b11 > 0 are imposed for identification. Element a_ij (i != j)
measures the spillover from shocks in series i to the conditional (co)variance of series j.
Persistence is the largest modulus of the eigenvalues of A#A + B#B (Kronecker products); values below one
imply covariance stationarity.


{title:Examples}

{phang2}{cmd:. xtvolbekk fx stock, vce(robust)}{p_end}
{phang2}{cmd:. xtvolbekk oil food fert, diagonal}{p_end}
{phang2}{cmd:. test [A]a12 [A]a21 [B]b12 [B]b21}{p_end}


{title:Stored results}

{pstd}{cmd:e(b)}, {cmd:e(V)}, {cmd:e(ll)}, {cmd:e(pers)}, {cmd:e(N)}, {cmd:e(N_g)}, {cmd:e(T)}, {cmd:e(form)}, {cmd:e(vt)}, {cmd:e(cmd)} = {cmd:xtvolbekk}.{p_end}


{title:References}

{phang}Engle, R. F., and K. F. Kroner. 1995. Multivariate simultaneous generalized ARCH. {it:Econometric Theory} 11: 122-150.{p_end}
{phang}Pedersen, R. S., and A. Rahbek. 2014. Multivariate variance targeting in the BEKK-GARCH model. {it:Econometrics Journal} 17: 24-55.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
