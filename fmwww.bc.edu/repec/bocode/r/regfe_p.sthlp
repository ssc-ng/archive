{smcl}
{* *! version 2.2.0 24dec2026}{...}
{vieweralsosee "regfe" "help regfe"}{...}
{vieweralsosee "regfelogit" "help regfelogit"}{...}
{vieweralsosee "regfeppml" "help regfeppml"}{...}
{vieweralsosee "regfenbreg" "help regfenbreg"}{...}
{vieweralsosee "regfeiv" "help regfeiv"}{...}
{viewerjumpto "Title" "regfe_p##title"}{...}
{viewerjumpto "Syntax" "regfe_p##syntax"}{...}
{viewerjumpto "Description" "regfe_p##description"}{...}
{viewerjumpto "References" "regfe_p##references"}{...}
{marker title}{...}
{title:Title}

{p2colset 5 17 19 2}{...}
{p2col :{cmd:regfe_p} {hline 2}}Prediction adapter for the regfe family{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}{cmd:predict} {it:newvar} [{ifin}] [, {cmd:xb} {cmd:pr} {cmd:mu} {cmd:nooffset}]{p_end}

{marker description}{...}
{title:Description}

{pstd}{cmd:regfe_p} implements {cmd:predict} after {helpb regfe},
{helpb regfelogit}, {helpb regfeppml}, {helpb regfenbreg} and {helpb regfeiv}.
It computes the linear index from the reported coefficient vector {cmd:e(b)}.
With absorbed fixed effects the fitted linear index excludes the absorbed
fixed-effect contribution, matching the convention of {helpb regfe}.
The high-dimensional fixed-effect conventions follow
{help regfe_p##ref_orig0:Guimaraes and Portugal (2010)} and
{help regfe_p##ref_orig2:Correia (2017)}; the inverse-link transformations
use the generalized linear model formulation of
{help regfe_p##ref_orig3:Nelder and Wedderburn (1972)} and
{help regfe_p##ref_orig4:McCullagh and Nelder (1989)}.{p_end}

{pstd}{cmd:xb} (the default) computes the linear index. {cmd:pr} is available
after {helpb regfelogit} and computes the logistic probability. {cmd:mu} is
available after {helpb regfeppml} and {helpb regfenbreg} and computes the
exponentiated mean on the original scale. Specify at most one of {cmd:xb}, {cmd:pr}, and {cmd:mu}. The index includes
the offset or log exposure unless {cmd:nooffset} is specified. Use
{cmd:if e(sample)} to restrict prediction to the estimation sample.{p_end}

{title:Author}

{p2colset 5 20 22 2}{...}
{p2col :Weiwei Zheng}{p_end}
{p2col :{email:vivid_zheng@126.com}}{p_end}
{p2colreset}{...}

{pstd}For adjusted predictions see {help regfe_p##ref_marg:Williams (2012)}. Applying an inverse link to the reported index excludes absorbed effects. Averaging such predictions and recovering group-specific means are different operations.{p_end}

{marker references}{...}
{title:References}

{marker ref_base10}{...}
{phang}
Abowd, John M., Robert H. Creecy, and Francis Kramarz. 2002. "Computing Person
and Firm Effects Using Linked Longitudinal Employer-Employee Data." LEHD
Technical Paper TP-2002-06, U.S. Census Bureau.{p_end}

{marker ref_sep}{...}
{phang}
Albert, A. and J. A. Anderson. 1984. "On the existence of maximum likelihood estimates in logistic regression models." {it:Biometrika} 71: 1-10. {browse "https://doi.org/10.1093/biomet/71.1.1":doi:10.1093/biomet/71.1.1}{p_end}

{marker ref_aw}{...}
{phang}
Allison, P. D. and R. P. Waterman. 2002. "Fixed-effects negative binomial regression models." {it:Sociological Methodology} 32: 247-265. {browse "https://doi.org/10.1111/1467-9531.00117":doi:10.1111/1467-9531.00117}{p_end}

{marker ref_cz}{...}
{phang}
Correia, S., P. Guimaraes and T. Zylkin. 2019. "Verifying the existence of maximum likelihood estimates for generalized linear models." {browse "https://arxiv.org/abs/1903.01633":arXiv:1903.01633}.{p_end}

{marker ref_orig6}{...}
{phang}
Correia, Sergio, Paulo Guimaraes, and Tom Zylkin. 2020. "Fast Poisson
Estimation with High-Dimensional Fixed Effects." {it:Stata Journal} 20(1):
95-115.
{browse "https://doi.org/10.1177/1536867X20909691":doi:10.1177/1536867X20909691}.{p_end}

{marker ref_orig2}{...}
{phang}
Correia, Sergio. 2017. "Linear Models with High-Dimensional Fixed Effects: An
Efficient and Feasible Estimator." Working paper.
{browse "https://www.scorreia.com/research/hdfe.pdf":https://www.scorreia.com/research/hdfe.pdf}.{p_end}

{marker ref_base14}{...}
{phang}
Cox, David R. 1958. "The Regression Analysis of Binary Sequences."
{it:Journal of the Royal Statistical Society, Series B} 20(2): 215-242.
{browse "https://doi.org/10.1111/j.2517-6161.1958.tb00292.x":doi:10.1111/j.2517-6161.1958.tb00292.x}.{p_end}

{marker ref_base16}{...}
{phang}
Fernandez-Val, Ivan, and Martin Weidner. 2016. "Individual and Time Effects in
Nonlinear Panel Models with Large N, T." {it:Journal of Econometrics} 192(1):
291-312.
{browse "https://doi.org/10.1016/j.jeconom.2015.12.014":doi:10.1016/j.jeconom.2015.12.014}.{p_end}

{marker ref_base8}{...}
{phang}
Frisch, Ragnar, and Frederick V. Waugh. 1933. "Partial Time Regressions as
Compared with Individual Trends." {it:Econometrica} 1(4): 387-401.
{browse "https://doi.org/10.2307/1907330":doi:10.2307/1907330}.{p_end}

{marker ref_orig1}{...}
{phang}
Gaure, Simen. 2013. "OLS with Multiple High Dimensional Category Variables."
{it:Computational Statistics & Data Analysis} 66: 8-18.
{browse "https://doi.org/10.1016/j.csda.2013.03.024":doi:10.1016/j.csda.2013.03.024}.{p_end}

{marker ref_orig0}{...}
{phang}
Guimaraes, Paulo, and Pedro Portugal. 2010. "A Simple Feasible Procedure to Fit
Models with High-Dimensional Fixed Effects." {it:Stata Journal} 10(4): 628-649.
{browse "https://doi.org/10.1177/1536867X1101000406":doi:10.1177/1536867X1101000406}.{p_end}

{marker ref_bias}{...}
{phang}
Hahn, J. and W. Newey. 2004. "Jackknife and analytical bias reduction for nonlinear panel models." {it:Econometrica} 72: 1295-1319. {browse "https://doi.org/10.1111/j.1468-0262.2004.00533.x":doi:10.1111/j.1468-0262.2004.00533.x}{p_end}

{marker ref_orig7}{...}
{phang}
Hausman, Jerry A., Bronwyn H. Hall, and Zvi Griliches. 1984. "Econometric
Models for Count Data with an Application to the Patents-R&D Relationship."
{it:Econometrica} 52(4): 909-938.
{browse "https://doi.org/10.2307/1911191":doi:10.2307/1911191}.{p_end}

{marker ref_base13}{...}
{phang}
Hestenes, Magnus R., and Eduard Stiefel. 1952. "Methods of Conjugate Gradients
for Solving Linear Systems." {it:Journal of Research of the National Bureau of
Standards} 49(6): 409-436.
{browse "https://doi.org/10.6028/jres.049.044":doi:10.6028/jres.049.044}.{p_end}

{marker ref_base15}{...}
{phang}
Hilbe, Joseph M. 2011. {it:Negative Binomial Regression}. 2nd ed. Cambridge:
Cambridge University Press.
{browse "https://doi.org/10.1017/CBO9780511973420":doi:10.1017/CBO9780511973420}.{p_end}

{marker ref_base12}{...}
{phang}
Irons, Bruce M., and Robert C. Tuck. 1969. "A Version of the Aitken Accelerator
for Computer Iteration." {it:International Journal for Numerical Methods in
Engineering} 1(3): 275-277.
{browse "https://doi.org/10.1002/nme.1620010306":doi:10.1002/nme.1620010306}.{p_end}

{marker ref_base9}{...}
{phang}
Lovell, Michael C. 1963. "Seasonal Adjustment of Economic Time Series and
Multiple Regression Analysis." {it:Journal of the American Statistical
Association} 58(304): 993-1010.
{browse "https://doi.org/10.1080/01621459.1963.10480682":doi:10.1080/01621459.1963.10480682}.{p_end}

{marker ref_orig4}{...}
{phang}
McCullagh, Peter, and John A. Nelder. 1989. {it:Generalized Linear Models}.
2nd ed. London: Chapman and Hall.{p_end}

{marker ref_orig3}{...}
{phang}
Nelder, John A., and Robert W. M. Wedderburn. 1972. "Generalized Linear
Models." {it:Journal of the Royal Statistical Society, Series A} 135(3):
370-384.
{browse "https://doi.org/10.2307/2344614":doi:10.2307/2344614}.{p_end}

{marker ref_orig5}{...}
{phang}
Santos Silva, J. M. C., and Silvana Tenreyro. 2006. "The Log of Gravity."
{it:Review of Economics and Statistics} 88(4): 641-658.
{browse "https://doi.org/10.1162/rest.88.4.641":doi:10.1162/rest.88.4.641}.{p_end}

{marker ref_base11}{...}
{phang}
Somaini, Paulo, and Frank A. Wolak. 2016. "An Algorithm to Estimate the Two-Way
Fixed Effects Model." {it:Journal of Econometric Methods} 5(1): 143-152.
{browse "https://doi.org/10.1515/jem-2014-0008":doi:10.1515/jem-2014-0008}.{p_end}

{marker ref_stamm}{...}
{phang}
Stammann, A. 2018. "Fast and feasible estimation of generalized linear models with high-dimensional k-way fixed effects." {browse "https://arxiv.org/abs/1707.01815v3":arXiv:1707.01815v3}.{p_end}

{marker ref_marg}{...}
{phang}
Williams, R. 2012. "Using the margins command to estimate and interpret adjusted predictions and marginal effects." {it:Stata Journal} 12: 308-331. {browse "https://doi.org/10.1177/1536867X1201200209":doi:10.1177/1536867X1201200209}{p_end}

{marker ref_pw}{...}
{phang}
Wooldridge, J. M. 1999. "Distribution-free estimation of some nonlinear panel data models." {it:Journal of Econometrics} 90: 77-97. {browse "https://doi.org/10.1016/S0304-4076(98)00033-5":doi:10.1016/S0304-4076(98)00033-5}{p_end}

{title:Also see}

{helpb regfe}, {helpb regfelogit}, {helpb regfeppml}, {helpb regfenbreg}, {helpb regfeiv}
