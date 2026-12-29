{smcl}
{* *! version 2.4.0  27dec2026}{...}
{vieweralsosee "[R] sureg" "help sureg"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "xtdcce2 (if installed)" "help xtdcce2"}{...}
{vieweralsosee "xtmg (if installed)" "help xtmg"}{...}
{viewerjumpto "Syntax" "xtsurmg##syntax"}{...}
{viewerjumpto "Description" "xtsurmg##description"}{...}
{viewerjumpto "Options" "xtsurmg##options"}{...}
{viewerjumpto "Methods" "xtsurmg##methods"}{...}
{viewerjumpto "Examples" "xtsurmg##examples"}{...}
{viewerjumpto "Stored results" "xtsurmg##results"}{...}
{viewerjumpto "Changes from version 1" "xtsurmg##changes"}{...}
{viewerjumpto "References" "xtsurmg##references"}{...}
{title:Title}

{p2colset 5 16 18 2}{...}
{p2col:{hi:xtsurmg} {hline 2}}Mean group estimators for small heterogeneous panels with common shocks and unit-specific structural breaks{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:xtsurmg} {depvar} {indepvars} {ifin} [{cmd:,} {it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Estimator}
{synopt:(none)}SUR mean group estimator, SURMG{p_end}
{synopt:{opt cce}}common correlated effects mean group estimator, CCEMG{p_end}
{synopt:{opt four:ier(#)}}add # pairs of sine and cosine terms: F-SURMG, or F-CCEMG with {cmd:cce}{p_end}
{synopt:{cmd:cce} {cmd:fourier(bic)}}choose the number of pairs by a pooled BIC{p_end}
{synopt:{opt maxp:airs(#)}}largest number of pairs considered by the BIC; default is 2{p_end}
{synopt:{opt break:s(1)}}one dated break per unit: SURMG-EB, or CCEMG-EB with {cmd:cce}{p_end}
{synopt:{opt break:s(2)}}up to two dated breaks per unit: SURMG-EB2, or CCEMG-EB2 with {cmd:cce}{p_end}
{synopt:{opt tr:im(#)}}share of the sample excluded at each end when breaks are dated; default is .15{p_end}

{syntab:Inference}
{synopt:{cmd:vce(np)}}nonparametric (NP) standard errors, t statistics, p-values and intervals; the default{p_end}
{synopt:{cmd:vce(jackknife)}}delete-one-unit jackknife standard errors, t statistics, p-values and intervals{p_end}
{synopt:{opt norm:al}}normal critical values instead of those of t(N-1){p_end}
{synopt:{opt l:evel(#)}}confidence level; default is {cmd:level(95)}{p_end}

{syntab:Reporting}
{synopt:{opt full}}report the results of every unit as well{p_end}

{syntab:SUR family only}
{synopt:{opt boot:strap(#)}}bootstrap standard errors of the unit equations, # replications{p_end}
{synopt:{opt seed(#)}}random-number seed for {cmd:bootstrap()}{p_end}
{synopt:{cmd:vce(robust)}}robust standard errors of the unit equations{p_end}
{synopt:{opt sm:all}, {opt dfk}, {opt dfk2}, {opt isur:e}, {opt cor:r}}options of {helpb sureg}{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}The data must be {helpb xtset} with a panel and a time variable, and the estimation sample must be a balanced panel without gaps.{p_end}
{p 4 6 2}{it:depvar} and {it:indepvars} may contain time-series operators.{p_end}
{p 4 6 2}Typing {cmd:xtsurmg} without variables redisplays the last results; {opt level(#)} and {opt full} are allowed.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtsurmg} estimates the average slope of a heterogeneous panel with few units,
common shocks and structural breaks at dates that differ across units. Every estimator
fits one regression per unit and averages the coefficients. The main table reports the averages of all coefficients: the
regressors, the cross-section averages, the Fourier terms and the constant. There are two families.

{phang2}o  The {bf:SUR family} treats the common shocks as part of the errors. It estimates
the unit equations jointly by two-step feasible GLS (SURMG, Zellner 1962). It adds Fourier terms
(F-SURMG, Guliyev 2023, 2025) or dated steps (SURMG-EB, SURMG-EB2) for the breaks. It requires that the common
shocks do not enter the regressors.

{phang2}o  The {bf:CCE family} removes the common shocks with cross-section averages of the
outcome and the regressors (CCEMG, Pesaran 2006). It adds Fourier terms (F-CCEMG, Guliyev 2026) or dated
steps (CCEMG-EB, CCEMG-EB2) for the breaks.

{pstd}
The Fourier terms approximate breaks of unknown number, dates and form and suit gradual changes
best. {cmd:breaks()} dates the breaks instead and suits one or two sudden shifts.


{marker options}{...}
{title:Options}

{phang}{opt fourier(#)} adds sin(2*pi*j*t/T) and cos(2*pi*j*t/T) for j = 1, ..., #. The number is a
number of pairs and not a frequency.

{phang}{cmd:fourier(bic)}, with {cmd:cce}, chooses the number of pairs between 0 and {opt maxpairs(#)} by an information
criterion that is summed over the units. If it chooses no pair, the result is CCEMG. The number is held fixed in the
jackknife.

{phang}{opt breaks(1)} adds one step per unit at the date with the smallest residual sum of squares.
{cmd:breaks(2)} adds up to two steps, at least {cmd:trim()} times T periods apart, and chooses
their number for each unit by the BIC, in which a step counts as two parameters. The SUR family dates the breaks in the
regression of the unit on a constant and its regressors, the CCE family in the regression that also contains the
averages. A table reports the dates.

{phang}{cmd:vce()} chooses the standard errors. The t statistics, p-values and confidence intervals are computed
from the standard errors that the table shows, so they differ between the two choices.

{phang2}{cmd:vce(np)}, the default, uses the dispersion of the unit estimates (Pesaran and Smith 1995). It treats
the unit estimates as independent. With few units it is too small for the CCE family, whose unit
estimates share the averages.

{phang2}{cmd:vce(jackknife)} deletes one unit at a time and recomputes everything that depends on the other units: the
cross-section averages, the error covariance matrix and, in the CCE family, the break dates. It is recommended for the CCE
family and needs at least three units.

{phang}{opt normal} uses the normal distribution instead of t(N-1). With {cmd:vce(np)} it gives the inference of version 1.

{phang}{opt full} adds one table per unit with the coefficients of its own regression, the steps included. For the CCE
family the standard errors are those of least squares, for the SUR family those of {helpb sureg}. They take the break
dates as given.

{phang}{opt bootstrap(#)}, {cmd:vce(robust)} and {opt small} change the standard errors of the unit equations in the SUR
family and imply {opt full}. They do not change the mean group estimate or its standard error.


{marker methods}{...}
{title:Methods}

{pstd}
F-CCEMG is the mean of the unit slopes in regressions on a constant, K Fourier pairs and the cross-section
averages of the outcome and the regressors. K = 0 gives CCEMG. F-SURMG is the mean of the unit slopes
of a system of seemingly unrelated regressions with K Fourier pairs. K = 0 gives SURMG. The estimators with dated
breaks replace the Fourier pairs by steps that are 0 up to the break date of the unit and 1 after it. The steps have
different dates in different units, so only {opt full} reports their coefficients.

{pstd}
The variance estimators are

{p 8 8 2}NP: sum_i (b_i - b)(b_i - b)' / [N(N-1)]{p_end}
{p 8 8 2}JK: (N-1)/N sum_j [b(-j) - mean b(-j)][b(-j) - mean b(-j)]'

{pstd}
where b_i is the estimate of unit i, b their mean and b(-j) the estimate without unit j.


{marker examples}{...}
{title:Examples}

{pstd}G7, 1965 to 2019: output (lny), human capital (lnl), capital (lnk) and renewable energy (lnr), in logs (Guliyev 2025){p_end}
{phang2}{cmd:. copy "https://drive.google.com/uc?export=download&id=1l66oUNXDXjNWRWXmAtpZbxiZPPYc7aQX" "g7data.dta", replace}{p_end}
{phang2}{cmd:. use g7data.dta, clear}{p_end}
{phang2}{cmd:. xtset country year}{p_end}

{pstd}SURMG with NP and with jackknife standard errors, F-SURMG{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr}{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, vce(jackknife)}{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, fourier(1) bootstrap(100) seed(1234)}{p_end}

{pstd}SURMG with one dated break per country and with up to two{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, breaks(1)}{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, breaks(2)}{p_end}

{pstd}CCEMG and F-CCEMG with the number of pairs chosen by the BIC{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, cce vce(jackknife)}{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, cce fourier(bic) vce(jackknife)}{p_end}

{pstd}CCEMG with up to two dated breaks per country and the results of every country{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, cce breaks(2) vce(jackknife) full}{p_end}

{pstd}F-CCEMG with the inference of version 1{p_end}
{phang2}{cmd:. xtsurmg lny lnl lnk lnr, cce fourier(1) normal}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 24 tabbed}{...}
{p2col 5 24 28 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(groups)}}number of units{p_end}
{synopt:{cmd:e(time)}}number of periods{p_end}
{synopt:{cmd:e(df_r)}}N-1, not stored with {opt normal}{p_end}
{synopt:{cmd:e(pairs)}}number of Fourier pairs{p_end}
{synopt:{cmd:e(bootstrap_reps)}}bootstrap replications (SUR family){p_end}

{p2col 5 24 28 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}, {cmd:e(cmdline)}}{cmd:xtsurmg} and the command as typed{p_end}
{synopt:{cmd:e(estimator)}}SURMG, F-SURMG, SURMG-EB, SURMG-EB2, CCEMG, F-CCEMG, CCEMG-EB or CCEMG-EB2{p_end}
{synopt:{cmd:e(family)}, {cmd:e(cce)}}SUR or CCE; no or yes{p_end}
{synopt:{cmd:e(selection)}}{cmd:bic} if the number of pairs was chosen by the BIC{p_end}
{synopt:{cmd:e(vce)}, {cmd:e(crit)}}np or jackknife; t or z{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(indepvars)}}variables{p_end}
{synopt:{cmd:e(panelvar)}, {cmd:e(timevar)}}panel and time variable{p_end}
{synopt:{cmd:e(bootstrap)}}yes or no{p_end}

{p2col 5 24 28 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}mean group estimates and their variance matrix, NP or jackknife{p_end}
{synopt:{cmd:e(units)}}coefficients of every unit{p_end}
{synopt:{cmd:e(units_se)}, {cmd:e(units_df)}}their standard errors and degrees of freedom{p_end}
{synopt:{cmd:e(delete1)}}mean group estimates without one unit, with {cmd:vce(jackknife)}{p_end}
{synopt:{cmd:e(breaks)}}last period before each dated break{p_end}
{synopt:{cmd:e(bic)}}pooled BIC for 0, 1, ... pairs ({cmd:fourier(bic)}){p_end}
{synopt:{cmd:e(b_sur)}, {cmd:e(V_sur)}}results of {cmd:sureg} (SUR family){p_end}
{synopt:{cmd:e(mg_means)}, {cmd:e(mg_var)}, {cmd:e(mg_se)}, {cmd:e(mg_z)}, {cmd:e(mg_p)}}mean, variance, standard error, statistic and p-value under the names of version 1{p_end}

{p2col 5 24 28 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks the estimation sample{p_end}
{p2colreset}{...}

{pstd}
{helpb test}, {helpb lincom}, {helpb nlcom}, {helpb estimates store} and {helpb estimates table} can be used after {cmd:xtsurmg}.


{marker changes}{...}
{title:Changes from version 1}

{phang}o  New: estimators with dated breaks (SURMG-EB, SURMG-EB2, CCEMG-EB, CCEMG-EB2) and the number of Fourier pairs of
F-CCEMG chosen by the BIC.{p_end}
{phang}o  Jackknife standard errors with {cmd:vce(jackknife)}.{p_end}
{phang}o  Critical values of t(N-1). Version 1 used normal critical values, which {opt normal} still gives. The estimates of the
slopes and the NP standard errors are unchanged.{p_end}
{phang}o  {cmd:e(b)} and {cmd:e(V)} contain the mean group results. In version 1 they contained the {cmd:sureg}
system or, with {cmd:cce}, the regression of the last unit. The {cmd:sureg} results are now in {cmd:e(b_sur)} and {cmd:e(V_sur)}.{p_end}
{phang}o  {opt full} reports the results of every unit. The output of {cmd:sureg} is no longer shown; {opt noheader} and
{opt notable} are accepted and have no effect.{p_end}
{phang}o  {cmd:bootstrap()} no longer sets the seed 1234; use {opt seed()}.{p_end}
{phang}o  Unbalanced panels, gaps, collinear regressors and options that do not apply are refused with a message.{p_end}


{marker references}{...}
{title:References}

{phang}Guliyev, H. 2023. Heterojen yapısal kırılmaları dikkate alan heterojen panel veri tahmincilerinin türetilmesi: G7 ülkelerinde
ekonomik büyüme ile enerji tüketimi arasındaki ilişki. PhD diss., İstanbul University.

{phang}Guliyev, H. 2025. Heterogeneous panel data model with sharp and smooth changes: Testing green growth hypothesis in G7 countries.
{it:Innovation and Green Development} 4(3): 100245. {browse "https://doi.org/10.1016/j.igd.2025.100245"}

{phang}Guliyev, H. 2026. Second-generation heterogeneous panel data model with individual and common shocks. arXiv:2606.29063.
{browse "https://doi.org/10.48550/arXiv.2606.29063"}

{phang}Pesaran, M. H. 2006. Estimation and inference in large heterogeneous panels with a multifactor error structure.
{it:Econometrica} 74(4): 967-1012. {browse "https://doi.org/10.1111/j.1468-0262.2006.00692.x"}

{phang}Pesaran, M. H., and R. Smith. 1995. Estimating long-run relationships from dynamic heterogeneous panels.
{it:Journal of Econometrics} 68(1): 79-113. {browse "https://doi.org/10.1016/0304-4076(94)01644-F"}

{phang}Zellner, A. 1962. An efficient method of estimating seemingly unrelated regressions and tests for aggregation bias.
{it:Journal of the American Statistical Association} 57(298): 348-368. {browse "https://doi.org/10.1080/01621459.1962.10480664"}


{title:Author}

{pstd}Hasraddin Guliyev{break}
Azerbaijan State University of Economics (UNEC){break}
hasradding@unec.edu.az{p_end}
