{smcl}
{* *! version 2.2.0 24dec2026}{...}
{vieweralsosee "regfe" "help regfe"}{...}
{vieweralsosee "areg" "help areg"}{...}
{vieweralsosee "xtreg" "help xtreg"}{...}
{vieweralsosee "reghdfe" "help reghdfe"}{...}
{vieweralsosee "xhdfe" "help xhdfe"}{...}
{vieweralsosee "fereg" "help fereg"}{...}
{viewerjumpto "References" "regfe_examples##references"}{...}
{title:regfe benchmark examples}

{pstd}This page gives the complete code used for the synthetic run-time
comparison in {helpb regfe}. It generates four datasets, runs the six
commands on each dataset, and stores the warm-run times in a matrix. The
comparison commands are {helpb areg}, {helpb xtreg}, {helpb reghdfe},
{helpb xhdfe}, {helpb fereg} and {helpb regfe}. Install the comparison
commands before running the blocks for which they are available.{p_end}

{pstd}The benchmark compares implementations of the high-dimensional
fixed-effects methods surveyed by
{help regfe_examples##ref_orig0:Guimaraes and Portugal (2010)},
{help regfe_examples##ref_orig1:Gaure (2013)}, and
{help regfe_examples##ref_orig2:Correia (2017)}. The native implementations
are described by {help regfe_examples##ref_orig3:Schmieder (2026)},
{help regfe_examples##ref_orig4:Portela and Tavares (2026)}, and the
{helpb regfe} documentation; the StataCorp reference manuals document
{helpb areg} and {helpb xtreg}.{p_end}

{pstd}The multiway {cmd:absorb()} syntax for {helpb areg} and {helpb xtreg}
in this page uses Stata 19.5 (areg 2.6.0 and xtreg_fe 2.4.0). Older Stata
versions may reject multiple absorbed variables in these two commands.{p_end}

{pstd}The timing helper is external to all six commands, so the same timer
applies throughout. It runs each command once to warm the command, the
plugin path and the data, and then times the second call. Values are in
seconds and lower is faster. {helpb regfe}'s own {cmd:timeit} option is not
used here; that option stores {cmd:e(regfe_time)} for {helpb regfe} alone.{p_end}

{marker setup}{...}
{title:Setup and timer}

{asis}
clear all
set more off
set rmsg off

capture program drop _regfe_time
program define _regfe_time, rclass
    args cmd
    quietly `cmd'
    timer clear 99
    timer on 99
    quietly `cmd'
    timer off 99
    quietly timer list 99
    return scalar seconds = r(t99)
end

matrix T = J(4, 6, .)
matrix colnames T = areg xtreg reghdfe xhdfe fereg regfe
matrix rownames T = twoway ring threeway fiveway
{smcl}

{marker twoway}{...}
{title:1M observations, two-way FE}

{pstd}The baseline panel has one million observations, 100,000 workers,
10,000 firms, four random regressors and a constant.{p_end}

{asis}
clear
set seed 20260826
set obs 1000000
generate long worker = ceil(_n/10)
generate long firm = ceil(runiform()*10000)
generate double x1 = rnormal()
generate double x2 = rnormal()
generate double x3 = rnormal()
generate double x4 = rnormal()
generate double y = 0.5*x1 - 0.3*x2 + 0.2*x3 + 0.1*x4 + rnormal()
xtset firm

_regfe_time "areg y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[1,1] = r(seconds)
_regfe_time "xtreg y x1 x2 x3 x4, fe absorb(worker) vce(cluster firm)"
matrix T[1,2] = r(seconds)
_regfe_time "reghdfe y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[1,3] = r(seconds)
_regfe_time "xhdfe y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[1,4] = r(seconds)
_regfe_time "fereg y x1 x2 x3 x4, absorb(worker firm) vce(cluster firm)"
matrix T[1,5] = r(seconds)
_regfe_time "regfe y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[1,6] = r(seconds)
{smcl}

{pstd}{helpb xtreg} automatically adds the current panel variable to the
absorbed effects. The code sets {cmd:xtset firm}, so {cmd:firm} is both the
panel and cluster variable, and {cmd:absorb(worker)} supplies the remaining
high-dimensional effect. This also avoids the nesting restriction that
would reject {cmd:vce(cluster firm)} when panels are defined by
{cmd:worker}.{p_end}

{marker ring}{...}
{title:500k observations, sparse ring}

{pstd}This design has 500,000 observations and a
connected worker-firm graph with a cyclic ordering because 7 and 15,000 are coprime: {cmd:firm = mod(worker + 7*period, 15000) + 1}.{p_end}

{asis}
clear
set seed 20260826
set obs 500000
generate long worker = ceil(_n/10)
generate int period = mod(_n, 10) + 1
generate long firm = mod(worker + 7*period, 15000) + 1
generate double x1 = rnormal()
generate double x2 = rnormal()
generate double x3 = rnormal()
generate double x4 = rnormal()
generate double y = 0.5*x1 - 0.3*x2 + 0.2*x3 + 0.1*x4 + rnormal()
xtset firm

_regfe_time "areg y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[2,1] = r(seconds)
_regfe_time "xtreg y x1 x2 x3 x4, fe absorb(worker) vce(cluster firm)"
matrix T[2,2] = r(seconds)
_regfe_time "reghdfe y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[2,3] = r(seconds)
_regfe_time "xhdfe y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[2,4] = r(seconds)
_regfe_time "fereg y x1 x2 x3 x4, absorb(worker firm) vce(cluster firm)"
matrix T[2,5] = r(seconds)
_regfe_time "regfe y x1 x2 x3 x4, absorb(worker firm) cluster(firm)"
matrix T[2,6] = r(seconds)
{smcl}

{marker threeway}{...}
{title:1M observations, three-way FE}

{pstd}This design adds an industry effect with 5,000 levels to the
one-million-observation baseline.{p_end}

{asis}
clear
set seed 20260826
set obs 1000000
generate long worker = ceil(_n/10)
generate long firm = ceil(runiform()*10000)
generate double x1 = rnormal()
generate double x2 = rnormal()
generate double x3 = rnormal()
generate double x4 = rnormal()
generate double y = 0.5*x1 - 0.3*x2 + 0.2*x3 + 0.1*x4 + rnormal()
generate long ind = ceil(runiform()*5000)
xtset firm

_regfe_time "areg y x1 x2 x3 x4, absorb(worker firm ind) cluster(firm)"
matrix T[3,1] = r(seconds)
_regfe_time "xtreg y x1 x2 x3 x4, fe absorb(worker ind) vce(cluster firm)"
matrix T[3,2] = r(seconds)
_regfe_time "reghdfe y x1 x2 x3 x4, absorb(worker firm ind) cluster(firm)"
matrix T[3,3] = r(seconds)
_regfe_time "xhdfe y x1 x2 x3 x4, absorb(worker firm ind) cluster(firm)"
matrix T[3,4] = r(seconds)
_regfe_time "fereg y x1 x2 x3 x4, absorb(worker firm ind) vce(cluster firm)"
matrix T[3,5] = r(seconds)
_regfe_time "regfe y x1 x2 x3 x4, absorb(worker firm ind) cluster(firm)"
matrix T[3,6] = r(seconds)
{smcl}

{marker fiveway}{...}
{title:1M observations, five-way FE}

{pstd}This design adds industry (5,000 levels), occupation (2,000 levels)
and a 10-level year effect to the one-million-observation baseline.{p_end}

{asis}
clear
set seed 20260826
set obs 1000000
generate long worker = ceil(_n/10)
generate long firm = ceil(runiform()*10000)
generate double x1 = rnormal()
generate double x2 = rnormal()
generate double x3 = rnormal()
generate double x4 = rnormal()
generate double y = 0.5*x1 - 0.3*x2 + 0.2*x3 + 0.1*x4 + rnormal()
generate long ind = ceil(runiform()*5000)
generate long occ = ceil(runiform()*2000)
generate int yr = mod(_n, 10) + 1
xtset firm

_regfe_time "areg y x1 x2 x3 x4, absorb(worker firm ind occ yr) cluster(firm)"
matrix T[4,1] = r(seconds)
_regfe_time "xtreg y x1 x2 x3 x4, fe absorb(worker ind occ yr) vce(cluster firm)"
matrix T[4,2] = r(seconds)
_regfe_time "reghdfe y x1 x2 x3 x4, absorb(worker firm ind occ yr) cluster(firm)"
matrix T[4,3] = r(seconds)
_regfe_time "xhdfe y x1 x2 x3 x4, absorb(worker firm ind occ yr) cluster(firm)"
matrix T[4,4] = r(seconds)
_regfe_time "fereg y x1 x2 x3 x4, absorb(worker firm ind occ yr) vce(cluster firm)"
matrix T[4,5] = r(seconds)
_regfe_time "regfe y x1 x2 x3 x4, absorb(worker firm ind occ yr) cluster(firm)"
matrix T[4,6] = r(seconds)
{smcl}

{marker results}{...}
{title:Collecting the comparison table}

{pstd}After the four blocks have run, list the matrix. The rows are the four
designs and the columns are, in order, {helpb areg}, {helpb xtreg},
{helpb reghdfe}, {helpb xhdfe}, {helpb fereg} and {helpb regfe}. On a
22-thread Intel Core Ultra 9 185H running Stata 19.5 MP, the script
produces the timing table shown in {helpb regfe}.{p_end}

{asis}
matrix list T, format(%9.2f)
{smcl}

{pstd}The times depend on hardware, storage, background load and the set of
installed commands. Use the same block and timer on another computer to
obtain a comparable table for that configuration.{p_end}

{pstd}The incidence structure affects the projection problem. See {help regfe_examples##ref_hal:Halperin (1962)} on cyclic projections and {help regfe_examples##ref_jw:Jochmans and Weidner (2019)} on network structure.{p_end}

{marker references}{...}
{title:References}

{marker ref_akm}{...}
{phang}
Abowd, J. M., F. Kramarz and D. N. Margolis. 1999. "High wage workers and high wage firms." {it:Econometrica} 67: 251-333. {browse "https://doi.org/10.1111/1468-0262.00020":doi:10.1111/1468-0262.00020}{p_end}

{marker ref_base8}{...}
{phang}
Abowd, John M., Robert H. Creecy, and Francis Kramarz. 2002. "Computing Person
and Firm Effects Using Linked Longitudinal Employer-Employee Data." LEHD
Technical Paper TP-2002-06, U.S. Census Bureau.{p_end}

{marker ref_base12}{...}
{phang}
Cameron, A. Colin, Jonah B. Gelbach, and Douglas L. Miller. 2011. "Robust
Inference with Multiway Clustering." {it:Journal of Business & Economic
Statistics} 29(2): 238-249.
{browse "https://doi.org/10.1198/jbes.2010.07136":doi:10.1198/jbes.2010.07136}.{p_end}

{marker ref_base16}{...}
{phang}
Correia, Sergio. 2016. "A Feasible Estimator for Linear Models with Multi-Way
Fixed Effects." 2016 Stata Conference, Stata Users Group.
{browse "https://EconPapers.repec.org/RePEc:boc:scon16:24":https://EconPapers.repec.org/RePEc:boc:scon16:24}.{p_end}

{marker ref_orig2}{...}
{phang}
Correia, Sergio. 2017. "Linear Models with High-Dimensional Fixed Effects: An
Efficient and Feasible Estimator." Working paper.
{browse "https://www.scorreia.com/research/hdfe.pdf":https://www.scorreia.com/research/hdfe.pdf}.{p_end}

{marker ref_base15}{...}
{phang}
Driscoll, John C., and Aart C. Kraay. 1998. "Consistent Covariance Matrix
Estimation with Spatially Dependent Panel Data." {it:Review of Economics and
Statistics} 80(4): 549-560.
{browse "https://doi.org/10.1162/003465398557825":doi:10.1162/003465398557825}.{p_end}

{marker ref_base17}{...}
{phang}
Fischer, Alexander, and Kristof Schröder. 2026. "Graph Preconditioning for
High-Dimensional Fixed Effects Regression." Working paper.
{browse "https://github.com/py-econometrics/within-paper":https://github.com/py-econometrics/within-paper}.{p_end}

{marker ref_base6}{...}
{phang}
Frisch, Ragnar, and Frederick V. Waugh. 1933. "Partial Time Regressions as
Compared with Individual Trends." {it:Econometrica} 1(4): 387-401.
{browse "https://doi.org/10.2307/1907330":doi:10.2307/1907330}.{p_end}

{marker ref_orig1}{...}
{phang}
Gaure, Simen. 2013. "OLS with Multiple High Dimensional Category Variables."
{it:Computational Statistics & Data Analysis} 66: 8-18.
{browse "https://doi.org/10.1016/j.csda.2013.03.024":doi:10.1016/j.csda.2013.03.024}.{p_end}

{marker ref_lfe}{...}
{phang}
Gaure, S. 2013. "lfe: Linear group fixed effects." {it:The R Journal} 5(2): 104-116. {browse "https://doi.org/10.32614/RJ-2013-031":doi:10.32614/RJ-2013-031}{p_end}

{marker ref_orig0}{...}
{phang}
Guimaraes, Paulo, and Pedro Portugal. 2010. "A Simple Feasible Procedure to Fit
Models with High-Dimensional Fixed Effects." {it:Stata Journal} 10(4): 628-649.
{browse "https://doi.org/10.1177/1536867X1101000406":doi:10.1177/1536867X1101000406}.{p_end}

{marker ref_hal}{...}
{phang}
Halperin, I. 1962. "The product of projection operators." {it:Acta Scientiarum Mathematicarum} 23: 96-99.{p_end}

{marker ref_base11}{...}
{phang}
Hestenes, Magnus R., and Eduard Stiefel. 1952. "Methods of Conjugate Gradients
for Solving Linear Systems." {it:Journal of Research of the National Bureau of
Standards} 49(6): 409-436.
{browse "https://doi.org/10.6028/jres.049.044":doi:10.6028/jres.049.044}.{p_end}

{marker ref_base10}{...}
{phang}
Irons, Bruce M., and Robert C. Tuck. 1969. "A Version of the Aitken Accelerator
for Computer Iteration." {it:International Journal for Numerical Methods in
Engineering} 1(3): 275-277.
{browse "https://doi.org/10.1002/nme.1620010306":doi:10.1002/nme.1620010306}.{p_end}

{marker ref_jw}{...}
{phang}
Jochmans, K. and M. Weidner. 2019. "Fixed-effect regressions on network data." {it:Econometrica} 87: 1543-1560. {browse "https://doi.org/10.3982/ECTA14605":doi:10.3982/ECTA14605}{p_end}

{marker ref_kss}{...}
{phang}
Kline, P., R. Saggio and M. Sølvsten. 2020. "Leave-out estimation of variance components." {it:Econometrica} 88: 1859-1898. {browse "https://doi.org/10.3982/ECTA16410":doi:10.3982/ECTA16410}{p_end}

{marker ref_base18}{...}
{phang}
Kündig, Pascal, and Fabio Sigrist. 2025. "Scalable Krylov Subspace Methods for
Generalized Mixed-Effects Models with Crossed Random Effects." arXiv:2505.09552.
{browse "https://arxiv.org/abs/2505.09552":https://arxiv.org/abs/2505.09552}.{p_end}

{marker ref_base7}{...}
{phang}
Lovell, Michael C. 1963. "Seasonal Adjustment of Economic Time Series and
Multiple Regression Analysis." {it:Journal of the American Statistical
Association} 58(304): 993-1010.
{browse "https://doi.org/10.1080/01621459.1963.10480682":doi:10.1080/01621459.1963.10480682}.{p_end}

{marker ref_base13}{...}
{phang}
Newey, Whitney K., and Kenneth D. West. 1987. "A Simple, Positive
Semi-Definite, Heteroskedasticity and Autocorrelation Consistent Covariance
Matrix." {it:Econometrica} 55(3): 703-708.
{browse "https://doi.org/10.2307/1913610":doi:10.2307/1913610}.{p_end}

{marker ref_base14}{...}
{phang}
Newey, Whitney K., and Kenneth D. West. 1994. "Automatic Lag Selection in
Covariance Matrix Estimation." {it:Review of Economic Studies} 61(4): 631-653.
{browse "https://doi.org/10.2307/2297912":doi:10.2307/2297912}.{p_end}

{marker ref_ls}{...}
{phang}
Paige, C. C. and M. A. Saunders. 1982. "LSQR: An algorithm for sparse linear equations and sparse least squares." {it:ACM Transactions on Mathematical Software} 8: 43-71. {browse "https://doi.org/10.1145/355984.355989":doi:10.1145/355984.355989}{p_end}

{marker ref_orig4}{...}
{phang}
Portela, Miguel, and Tiago Tavares. 2026. "{helpb xhdfe}: High-Dimensional Fixed
Effects Regression via a C++ Backend." Version 2.35.0.
{browse "https://github.com/reisportela/xhdfe-xfe":https://github.com/reisportela/xhdfe-xfe}.{p_end}

{marker ref_orig3}{...}
{phang}
Schmieder, Johannes F. 2026. "{helpb fereg}: Fast High-Dimensional Fixed-Effects
Regressions in Stata." CEPR Discussion Paper No. 22170.
{browse "https://cepr.org/publications/dp22170":https://cepr.org/publications/dp22170}.
Author's copy:
{browse "https://johannes-schmieder.com/papers/fereg.pdf":https://johannes-schmieder.com/papers/fereg.pdf}.{p_end}

{marker ref_base9}{...}
{phang}
Somaini, Paulo, and Frank A. Wolak. 2016. "An Algorithm to Estimate the Two-Way
Fixed Effects Model." {it:Journal of Econometric Methods} 5(1): 143-152.
{browse "https://doi.org/10.1515/jem-2014-0008":doi:10.1515/jem-2014-0008}.{p_end}

{marker ref_st}{...}
{phang}
Spielman, D. A. and S. Teng. 2014. "Nearly linear time algorithms for preconditioning and solving symmetric, diagonally dominant linear systems." {it:SIAM Journal on Matrix Analysis and Applications} 35: 835-885. {browse "https://doi.org/10.1137/090771430":doi:10.1137/090771430}{p_end}

{marker ref_orig5}{...}
{phang}
StataCorp. 2025. {it:Stata 19 Base Reference Manual: areg} and
{it:Stata 19 Longitudinal-Data/Panel-Data Reference Manual: xtreg}. College Station, TX: Stata Press.
{browse "https://www.stata.com/manuals/rareg.pdf":https://www.stata.com/manuals/rareg.pdf};
{browse "https://www.stata.com/manuals/xtxtreg.pdf":https://www.stata.com/manuals/xtxtreg.pdf}.{p_end}
