{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier" "help lpfrontier"}{...}
{vieweralsosee "lpfrontier methods" "help lpfrontier_methods"}{...}
{vieweralsosee "lpavg" "help lpavg"}{...}
{vieweralsosee "lpdr" "help lpdr"}{...}
{vieweralsosee "lpgmm" "help lpgmm"}{...}
{vieweralsosee "xtlpcd" "help xtlpcd"}{...}
{vieweralsosee "lpfrontierplot" "help lpfrontierplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{viewerjumpto "Syntax" "xtmrlp##syntax"}{...}
{viewerjumpto "Description" "xtmrlp##description"}{...}
{viewerjumpto "Options" "xtmrlp##options"}{...}
{viewerjumpto "Interpreting the output" "xtmrlp##output"}{...}
{viewerjumpto "Remarks" "xtmrlp##remarks"}{...}
{viewerjumpto "Stored results" "xtmrlp##results"}{...}
{viewerjumpto "Examples" "xtmrlp##examples"}{...}
{viewerjumpto "References" "xtmrlp##references"}{...}
{viewerjumpto "Also see" "xtmrlp##alsosee"}{...}
{title:Title}

{phang}
{bf:xtmrlp} {hline 2} Moment-restored panel local projections with missing data

{pstd}{it:Pages:} {help lpfrontier:overview} {c |} {help lpfrontier_methods:methods} {c |} {help lpavg} {c |} {help lpdr}
{c |} {help lpgmm} {c |} {help xtlpcd} {c |} {bf:xtmrlp} {c |} {help lpfrontierplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtmrlp} {it:depvar} {it:regressors} {ifin}{cmd:,} {opt aux(varlist)} [{it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt aux(varlist)}}auxiliary series observed at every date; they identify the factors{p_end}
{synopt:{opt h:orizon(numlist)}}horizons; default {cmd:0 1 2 3 4}{p_end}
{synopt:{opt l:ags(#)}}lags of each regressor in x(it); default {cmd:1}, giving (x_t, x_{t-1}){p_end}
{synopt:{opt yl:ags(#)}}lags of {it:depvar} in x(it); default {cmd:0}{p_end}
{synopt:{opt r:ank(#)}}number of factors r; default {cmd:1}{p_end}
{syntab:Correction}
{synopt:{opt nobc}}report MRLP without the demeaning correction{p_end}
{synopt:{opt lt(#)}}lag cut-off L_T of the residual covariances; default ceil(ln T){p_end}
{synopt:{opt kt(#)}}minimum number of residual pairs k_T; default ceil(.5 T^(3/4)){p_end}
{synopt:{opt maxi:ter(#)}, {opt tol:erance(#)}}alternating least squares control; defaults {cmd:2000}, {cmd:1e-10}{p_end}
{syntab:Reporting}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt gr:aph}}draw the response of the first regressor (calls {helpb lpfrontierplot}){p_end}
{synopt:{opt name(string)}, {opt ti:tle(string)}}graph name and title{p_end}
{synoptline}
{pstd}
The data must be {helpb xtset}. Missing values of {it:depvar} and {it:regressors} are allowed and
are the point of the method; {opt aux()} series must be complete.


{marker description}{...}
{title:Description}

{pstd}
With gaps, ragged edges or periodic missingness, a panel local projection may have few or even no
complete regression cases, yet each entry of its normal equations can still be observed on many
dates. Tao (2026) estimates the full-period projection by restoring the normal equations. A factor
model fitted to the observed entries and to complete auxiliary series supplies the conditional
means of the missing entries (step 1). The observed values are kept, missing values are replaced
by the fitted means, and the idiosyncratic covariance lost by mean imputation is added back from
the observed residual pairs of each unit (step 2, MRLP, eq. 12). A second-order correction then
removes the bias of within-unit demeaning (step 3, MRLP-BC, eq. 13).


{marker options}{...}
{title:Options}

{phang}
{opt aux(varlist)} lists series observed for every unit and date. They must carry the factors that
drive the projection variables (Assumption 1(ii)). In a balanced panel with no common factors any
complete series can serve.

{phang}
{opt rank(#)} is the number of factors r. Supply the rank you believe; the paper's simulations give
the true rank.

{phang}
{opt lt(#)} and {opt kt(#)} implement the lag and count cut-offs of Assumption 6, using the rates
suggested after it.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The header gives the panel dimensions, the number of factors, the ALS iterations and the share of
observed projection entries. For each horizon the table lists every term of x(it): MRLP-BC estimate
with stars, standard error, z and interval, then the uncorrected MRLP estimate. {cmd:L1.d} denotes d at t-1.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:What is implemented.} Steps 1 and 2 of sec. 3.1 in full, and the demeaning correction a_k of
step 3, derived from eqs. (5){c -}(7) (see {help lpfrontier_methods##xtmrlp:lpfrontier methods}). In
a balanced panel the uncorrected MRLP equals the within (FE) estimator exactly, and MRLP-BC is the
estimator of Remark 2, which is exact because the factor-fitting term b_k is zero there.

{pstd}
{bf:What is not yet implemented.} The factor-fitting term b_k and the localized multiplier
bootstrap (sec. 3.4) are defined through matrices in the paper's online appendix, which was not
available when this version was written. With missing entries, MRLP-BC here omits b_k and the
standard errors are unit-clustered scores of the restored normal equations; Remark 6 of the paper
explains why such errors can miss part of the variation. Treat intervals in unbalanced panels as
indicative. Both pieces will be added when the appendix is published.

{pstd}
{bf:Simulation evidence} (Tao 2026, DGP 5, N = 200, T = 120, rho = .5, h = 4, 100 replications;
truth -.0375). In the balanced panel the correction reduces the bias of the within estimator from
.0108 to .0024 and raises coverage of the 95% interval from .79 to .92. With unequal consecutive
histories (half the units observed on the first two thirds, half on the last two thirds) it
reduces the bias from .0176 to .0120, but coverage is .62: the missing-data case needs the b_k term
and the bootstrap of the appendix. With N = 1,000 and a balanced panel the corrected estimate is
-.0379 against the truth -.0375.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtmrlp} stores the following in {cmd:e()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:e(N_g)}, {cmd:e(T)}}units and dates of the panel grid{p_end}
{synopt:{cmd:e(rank)}, {cmd:e(lags)}, {cmd:e(ylags)}}settings{p_end}
{synopt:{cmd:e(bc)}, {cmd:e(L_T)}, {cmd:e(k_T)}}correction flag and cut-offs{p_end}
{synopt:{cmd:e(als_iter)}, {cmd:e(als_obj)}}ALS iterations and objective (10){p_end}
{synopt:{cmd:e(share_obs)}}share of observed entries in the projection{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtmrlp}{p_end}
{synopt:{cmd:e(response)}, {cmd:e(impulse)}, {cmd:e(regressors)}, {cmd:e(aux)}}variables{p_end}
{synopt:{cmd:e(terms)}}names of the terms of x(it){p_end}
{synopt:{cmd:e(horizons)}, {cmd:e(correction)}, {cmd:e(vce)}}settings{p_end}
{p2col 5 18 22 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficient on the first regressor at t, by horizon{p_end}
{synopt:{cmd:e(irf)}}one row per horizon: h, b, se, lo, hi, b_mrlp, dates, n{p_end}
{synopt:{cmd:e(coef)}}one row per horizon and term: h, term, b, se, lo, hi, b_mrlp{p_end}
{p2col 5 18 22 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker examples}{...}
{title:Examples}

{pstd}With the simulated panel of the ancillary do-file (Tao 2026, DGP 5):{p_end}
{phang2}{cmd:. xtmrlp y d, aux(a) horizon(0 1 4)}{p_end}
{phang2}{cmd:. matrix list e(coef)}{p_end}
{phang2}{cmd:. xtmrlp y d, aux(a) horizon(0(1)6) rank(1) graph}{p_end}


{marker references}{...}
{title:References}

{phang}
Tao, Y. 2026. Panel local projections with missing data. arXiv:2611.10372.
{browse "https://doi.org/10.48550/arXiv.2611.10372"}.

{phang}
Mei, Z., L. Sheng, and Z. Shi. 2026. Nickell bias in panel local projection: Financial crises are
worse than you think. arXiv:2302.13455. {browse "https://doi.org/10.48550/arXiv.2302.13455"}.


{title:Author}

{pstd}
Dr Merwan Roudane, merwanroudane920@gmail.com, {browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier:lpfrontier}, {help lpfrontier_methods:lpfrontier methods}, {helpb lpavg}, {helpb lpdr},
{helpb lpgmm}, {helpb xtlpcd}, {helpb lpfrontierplot}{p_end}
{psee}
{manhelp xtreg XT}{p_end}
