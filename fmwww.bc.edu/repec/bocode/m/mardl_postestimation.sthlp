{smcl}
{* *! mardl_postestimation 1.0.1  17dec2026}{...}
{vieweralsosee "mardl" "help mardl"}{...}
{vieweralsosee "mardlplot" "help mardlplot"}{...}
{vieweralsosee "mardl methods" "help mardl_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] test" "help test"}{...}
{vieweralsosee "[R] lincom" "help lincom"}{...}
{vieweralsosee "[R] nlcom" "help nlcom"}{...}
{viewerjumpto "Commands" "mardl_postestimation##commands"}{...}
{viewerjumpto "estat wald" "mardl_postestimation##wald"}{...}
{viewerjumpto "estat compare" "mardl_postestimation##compare"}{...}
{viewerjumpto "estat bandwidth" "mardl_postestimation##bandwidth"}{...}
{viewerjumpto "estat roll" "mardl_postestimation##roll"}{...}
{viewerjumpto "estat residuals" "mardl_postestimation##residuals"}{...}
{viewerjumpto "predict" "mardl_postestimation##predict"}{...}
{viewerjumpto "Stored results" "mardl_postestimation##results"}{...}
{viewerjumpto "Examples" "mardl_postestimation##examples"}{...}
{viewerjumpto "Also see" "mardl_postestimation##alsosee"}{...}
{title:Title}

{p2colset 5 29 31 2}{...}
{p2col:{bf:mardl postestimation} {hline 2}}Tests, comparisons, predictions after mardl{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help mardl:mardl} {c |} {bf:postestimation} {c |}
{help mardlplot:graphs} {c |} {help mardl_methods:methods}{p_end}


{marker commands}{...}
{title:Commands}

{synoptset 20}{...}
{synopt:{help mardl_postestimation##wald:estat wald}}Wald tests of Jing and Cho (2026){p_end}
{synopt:{help mardl_postestimation##compare:estat compare}}RMSE, MAE and CQF of ARDL, QARDL(0.5) and MARDL{p_end}
{synopt:{help mardl_postestimation##bandwidth:estat bandwidth}}sensitivity to the bandwidth constant{p_end}
{synopt:{help mardl_postestimation##roll:estat roll}}rolling-window estimates{p_end}
{synopt:{help mardl_postestimation##residuals:estat residuals}}descriptive residual checks{p_end}
{synopt:{help mardl_postestimation##predict:predict}}fit, residuals, weights, error-correction term{p_end}
{synopt:{helpb mardlplot}}graphs{p_end}
{synopt:{helpb test}, {helpb lincom}, {helpb nlcom}}work on the error-correction coefficients, for example
{cmd:test [LR]x = 1}{p_end}
{p2colreset}{...}


{marker wald}{...}
{title:estat wald}

{p 8 16 2}
{cmd:estat} {opt wa:ld} {it:param} [{cmd:,} {opt val:ues(numlist)} {opt rmat:rix(R)} {opt qmat:rix(q)}]

{pstd}
tests H0: R {it:param} = q. Without {opt rmatrix()}, R is the identity matrix. Without {opt values()} or
{opt qmatrix()}, q = 0.{p_end}

{synoptset 12}{...}
{synopthdr:param}
{synoptline}
{synopt:{cmd:beta}}long-run coefficients, in the order of {it:indepvars}{p_end}
{synopt:{cmd:phi}}autoregressive coefficients of the level form{p_end}
{synopt:{cmd:gamma}}sums of the level coefficients of each regressor{p_end}
{synopt:{cmd:varphi}}coefficients of lagged D.{it:depvar}; needs p > 1{p_end}
{synopt:{cmd:psi}}coefficients of current and lagged D.{it:indepvars}, grouped by regressor{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
For {cmd:gamma} the limit covariance matrix has rank one. The output gives W(0), a joint test valid if
R beta = 0, and W(1), one test per row valid if that row of R beta is not zero. A pretest of R beta = 0 shows
which one applies.{p_end}


{marker compare}{...}
{title:estat compare}

{p 8 16 2}
{cmd:estat} {opt comp:are} [{cmd:,} {opt gen:erate(stub)}]

{pstd}
fits the same level regression by least squares and by median regression and reports in-sample RMSE, MAE and
CQF, the median absolute error, with the adjustment and long-run coefficients. Least squares minimizes RMSE and
median regression minimizes MAE by construction, so those two columns cannot favor MARDL. {opt generate()}
stores the three fitted series.{p_end}


{marker bandwidth}{...}
{title:estat bandwidth}

{p 8 16 2}
{cmd:estat} {opt ba:ndwidth} [{cmd:,} {opt mult(numlist)}]

{pstd}
refits the model with h = c n^(-1/7) MAD for each c in {opt mult()}; the default list runs from 0.8 to 3.
As c grows the estimator approaches least squares. Restarts requested with {opt starts()} in {cmd:mardl} are
used in every refit.{p_end}


{marker roll}{...}
{title:estat roll}

{p 8 16 2}
{cmd:estat roll}{cmd:,} {opt w:indow(#)} [{opt step(#)} {opt sav:ing(filename [, replace])} {opt notab:le}]

{pstd}
re-estimates the model over windows of {it:#} consecutive observations at the lag orders of {cmd:e()}.
The bandwidth is recomputed in each window unless {cmd:mardl} was run with {opt bwidth()}. {opt saving()}
writes one observation per window with estimates and standard errors. Short windows often have several local
maxima, and the path can then jump between them: fit the model with {opt starts()}, which each window
reuses, and compare the path with and without it.{p_end}


{marker residuals}{...}
{title:estat residuals}

{p 8 16 2}
{cmd:estat} {opt res:iduals} [{cmd:,} {opt lags(#)}]

{pstd}
gives the mean and median of the modal residuals, skewness, kurtosis, and portmanteau statistics for u and u^2.
The limit theory assumes IID errors. These are standard descriptive tools, not results of the paper, and
the p-values ignore that the residuals are estimated.{p_end}


{marker predict}{...}
{title:predict}

{p 8 16 2}
{cmd:predict} [{it:type}] {newvar} {ifin} [{cmd:,} {it:statistic}]

{synoptset 14}{...}
{synopt:{opt xb}}fitted conditional mode of {it:depvar}; the default{p_end}
{synopt:{opt dy}}fitted conditional mode of D.{it:depvar}{p_end}
{synopt:{opt r:esiduals}}modal residuals{p_end}
{synopt:{opt ec}}deviation from the long-run relation, y - x'beta{p_end}
{synopt:{opt wei:ghts}}modal EM weight divided by its maximum, between 0 and 1{p_end}
{p2colreset}{...}

{pstd}
Add {cmd:if e(sample)} to restrict predictions to the estimation sample. Predictions use observed lags, so they
are one-step ahead.{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: {cmd:estat wald}}{p_end}
{synopt:{cmd:r(chi2)}, {cmd:r(df)}, {cmd:r(p)}}statistic, degrees of freedom, p-value (not for {cmd:gamma}){p_end}
{synopt:{cmd:r(chi2_0)}, {cmd:r(p_0)}}W(0) for {cmd:gamma}{p_end}
{synopt:{cmd:r(W1)}}matrix of W(1) statistics and p-values{p_end}
{synopt:{cmd:r(chi2_pre)}, {cmd:r(p_pre)}}pretest for {cmd:gamma}{p_end}
{synopt:{cmd:r(use)}}0 or 1, the statistic indicated by the pretest at 5%{p_end}

{p2col 5 20 24 2: {cmd:estat compare}, {cmd:bandwidth}, {cmd:roll}}{p_end}
{synopt:{cmd:r(table)}}matrix of results; for {cmd:bandwidth} and {cmd:roll} it includes standard errors{p_end}

{p2col 5 20 24 2: {cmd:estat residuals}}{p_end}
{synopt:{cmd:r(skewness)}, {cmd:r(kurtosis)}}moments{p_end}
{synopt:{cmd:r(Q)}, {cmd:r(p_Q)}, {cmd:r(Q2)}, {cmd:r(p_Q2)}}portmanteau statistics and p-values{p_end}
{synopt:{cmd:r(n_down)}}observations with weight below 0.05{p_end}
{p2colreset}{...}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. mardl y x z, lags(2 1)}{p_end}
{phang2}{cmd:. estat wald beta, values(1 0.5)}{p_end}
{phang2}{cmd:. matrix R = (1, -1)}{p_end}
{phang2}{cmd:. estat wald beta, rmatrix(R)}{p_end}
{phang2}{cmd:. estat wald gamma}{p_end}
{phang2}{cmd:. test [LR]x = [LR]z}{p_end}
{phang2}{cmd:. estat compare}{p_end}
{phang2}{cmd:. estat roll, window(200) saving(roll, replace)}{p_end}
{phang2}{cmd:. predict double uhat if e(sample), residuals}{p_end}


{title:Author}

{pstd}Merwan Roudane{p_end}
{pstd}{browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{p_end}
{pstd}{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}Package: {helpb mardl}, {helpb mardlplot}, {help mardl_methods:mardl methods}{p_end}
{psee}Stata: {helpb test}, {helpb lincom}, {helpb nlcom}{p_end}
