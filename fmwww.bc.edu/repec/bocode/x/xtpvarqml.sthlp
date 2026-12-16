{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtmiv" "help xtmiv"}{...}
{vieweralsosee "xtmiv methods" "help xtmiv_methods"}{...}
{vieweralsosee "xtfdls" "help xtfdls"}{...}
{vieweralsosee "xtmivcompare" "help xtmivcompare"}{...}
{vieweralsosee "xtmivplot" "help xtmivplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpvarqml##syntax"}{...}
{viewerjumpto "Description" "xtpvarqml##description"}{...}
{viewerjumpto "Options" "xtpvarqml##options"}{...}
{viewerjumpto "Interpreting the output" "xtpvarqml##output"}{...}
{viewerjumpto "Remarks" "xtpvarqml##remarks"}{...}
{viewerjumpto "Stored results" "xtpvarqml##results"}{...}
{viewerjumpto "Examples" "xtpvarqml##examples"}{...}
{viewerjumpto "Validation" "xtpvarqml##validation"}{...}
{viewerjumpto "References" "xtpvarqml##references"}{...}
{viewerjumpto "Author" "xtpvarqml##author"}{...}
{viewerjumpto "Also see" "xtpvarqml##alsosee"}{...}
{title:Title}

{phang}
{bf:xtpvarqml} {hline 2} Fixed-effects quasi maximum likelihood (FE-QML) estimation of a short
panel VAR(1), with impulse responses (Binder, Hsiao & Pesaran 2005)

{pstd}{it:Pages:} {help xtmiv} {c |} {help xtmiv_methods:methods} {c |} {help xtfdls} {c |} {bf:xtpvarqml}
{c |} {help xtmivcompare} {c |} {help xtmivplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtpvarqml} {varlist} {ifin} [{cmd:,} {it:options}]

{pstd}
{it:varlist} holds the m variables of the VAR. With one variable the model is a panel AR(1).

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt time:effects}}remove common time effects (Remark 4.3 of the paper){p_end}
{synopt:{opt iter:ate(#)}}maximum Newton-Raphson iterations; default {cmd:300}{p_end}
{syntab:Inference}
{synopt:{opt vce(vcetype)}}{cmd:robust} (default; sandwich of Proposition 4.1) or {cmd:oim}
(inverse Hessian){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{syntab:Impulse responses}
{synopt:{opt irf(#)}}horizon H of the impulse responses; default {cmd:10}{p_end}
{synopt:{opt irfr:eps(#)}}draws for the bands; default {cmd:500}; {cmd:0} gives no bands{p_end}
{synopt:{opt seed(#)}}random-number seed for the draws{p_end}
{syntab:Reporting}
{synopt:{opt notab:le}}suppress the table{p_end}
{synopt:{opt nolog}}suppress the iteration log{p_end}
{synoptline}
{pstd}
The data must be {helpb xtset}. The likelihood needs a balanced panel with a common time span:
units that are not observed at every period of the longest span are dropped, with a note.


{marker description}{...}
{title:Description}

{pstd}
In the panel VAR(1) w_it = mu_i + Phi w_i,t-1 + e_it with fixed effects and short T, least squares with
fixed effects is inconsistent, and GMM can be weak when Phi has roots near one. Binder, Hsiao &
Pesaran (2005) difference out mu_i,

{p 8 8 2}Dw_it = Phi Dw_i,t-1 + De_it,   t = 2..T   (eq. 4.1),

{pstd}
and model the first difference Dw_i1 through its variance C and its covariance -Omega with De_i2
(assumption F1). The vector (Dw_i1', De_i2', ..., De_iT')' then has a block-tridiagonal covariance:
C in the first block, 2 Omega on the other diagonal blocks and -Omega next to the diagonal (eq. 4.3).
{cmd:xtpvarqml} maximises the resulting Gaussian likelihood (eq. 4.4) over Phi, Omega and C. Omega
and C enter through their Cholesky factors, so both stay positive definite.

{pstd}
The estimator is consistent and asymptotically normal as N grows with T fixed, without normality,
and it remains valid with unit roots and cointegration (Remark 4.1). With one variable it is the
transformed likelihood estimator of Hsiao, Pesaran & Tahmiscioglu (2002).

{pstd}
After estimation {cmd:xtpvarqml} computes the impulse responses Phi{c 94}h and the orthogonalised
responses Phi{c 94}h P, with P the Cholesky factor of Omega, for h = 0..H. {helpb xtmivplot} {cmd:irf}
draws them.


{marker options}{...}
{title:Options}

{phang}
{opt timeeffects} removes common time effects. Following Remark 4.3, the cross-sectional mean of the
first differences at each period is subtracted before estimation.

{phang}
{opt iterate(#)} sets the maximum number of Newton-Raphson iterations.

{phang}
{opt vce(robust)}, the default, is the sandwich H{c 94}-1 G H{c 94}-1 of Proposition 4.1, built from
the per-unit scores. It is valid when the errors are not normal. {opt vce(oim)} is the inverse of
the observed information, valid under normal errors.

{phang}
{opt irf(#)} sets the horizon of the impulse responses. {opt irfreps(#)} sets the number of draws of
Phi from N(Phi-hat, V-hat) used for the pointwise bands; Omega is held at its estimate.
{opt seed(#)} makes the bands reproducible.

{phang}
{opt level(#)} sets the confidence level of the table and of the bands. {opt notable} and
{opt nolog} suppress the table and the iteration log.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The header gives the number of observations in differences, the number of units, T (the number of
differences per unit), the log likelihood and the number of parameters, m{c 94}2 + m(m+1).

{pstd}
The table has one block per equation. The row {cmd:L.}{it:x} in the block of {it:y} is the element
Phi[y, x]: the effect of last period's {it:x} on {it:y}.

{pstd}
The footer lists the moduli of the eigenvalues of Phi-hat. All below one means the estimated VAR is
stable. A modulus at or above one points to a unit or explosive root; the estimator stays valid
there, but the impulse responses then do not die out.


{marker remarks}{...}
{title:Remarks}

{pstd}
{it:Lag order.} The paper's likelihood is for the VAR(1). For an AR(p) or VAR(p), use {helpb xtmiv}.

{pstd}
{it:Balanced panel.} The covariance in eq. (4.3) is over a common span t = 0..T. Units with missing
periods are dropped rather than imputed.

{pstd}
{it:Starting values.} The optimiser starts from pooled least squares of Dw_t on Dw_t-1 for Phi,
half the residual covariance for Omega, and the sample covariance of Dw_i1 (plus that Omega) for C. If it reports non-convergence, raise {opt iterate()} or check
for a variable that is close to constant within units.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtpvarqml} stores the following in {cmd:e()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}, {cmd:e(N_g)}}observations in differences and number of units{p_end}
{synopt:{cmd:e(T)}}differences per unit{p_end}
{synopt:{cmd:e(m)}}number of variables{p_end}
{synopt:{cmd:e(ll)}}log likelihood{p_end}
{synopt:{cmd:e(k)}}number of parameters{p_end}
{synopt:{cmd:e(converged)}, {cmd:e(iterations)}}convergence flag and iterations{p_end}
{synopt:{cmd:e(dropped)}}observations dropped to balance the panel{p_end}
{synopt:{cmd:e(irf_h)}, {cmd:e(irf_reps)}}impulse-response horizon and draws{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtpvarqml}{p_end}
{synopt:{cmd:e(depvar)}}the variables of the VAR{p_end}
{synopt:{cmd:e(vce)}, {cmd:e(vcetype)}}variance type{p_end}
{synopt:{cmd:e(timeeffects)}, {cmd:e(ivar)}, {cmd:e(tvar)}, {cmd:e(cmdline)}}options, panel, time{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}vec(Phi) by equation, and its variance{p_end}
{synopt:{cmd:e(Omega)}, {cmd:e(C)}}error covariance and covariance of the first difference Dw_i1{p_end}
{synopt:{cmd:e(eig)}}eigenvalues of Phi: real part, imaginary part, modulus{p_end}
{synopt:{cmd:e(irf)}, {cmd:e(irf_lo)}, {cmd:e(irf_hi)}}impulse responses and bands; row h+1 is horizon
h, column {it:r}:{it:s} is the response of {it:r} to {it:s}{p_end}
{synopt:{cmd:e(oirf)}, {cmd:e(oirf_lo)}, {cmd:e(oirf_hi)}}same, orthogonalised{p_end}
{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}observations used in differences{p_end}


{marker examples}{...}
{title:Examples}

{pstd}Arellano-Bond employment data, panel AR(1) and bivariate VAR(1){p_end}
{phang2}{cmd:. webuse abdata, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. xtpvarqml n if year >= 1978 & year <= 1982}{p_end}
{phang2}{cmd:. xtpvarqml n w if year >= 1978 & year <= 1982, timeeffects irf(8) seed(1)}{p_end}
{phang2}{cmd:. xtmivplot irf}{p_end}
{phang2}{cmd:. xtmivplot irf, orthogonal}{p_end}

{pstd}A simulated VAR(1) with known Phi is in {cmd:xtmiv_example.do} ({cmd:net get xtmiv}).{p_end}


{marker validation}{...}
{title:Validation}

{p 8 11 2}- the log likelihood and the estimates equal those of an independent implementation (numpy
and scipy, the same likelihood written from eq. 4.3) at the maximum;{p_end}
{p 8 11 2}- with N = 20000 units, every element of Phi is within about one standard error of the
truth.{p_end}


{marker references}{...}
{title:References}

{phang}
Binder, M., Hsiao, C. and Pesaran, M. H. 2005. Estimation and inference in short panel vector
autoregressions with unit roots and cointegration. {it:Econometric Theory} 21: 795-837.
{browse "https://doi.org/10.1017/S0266466605050413":doi:10.1017/S0266466605050413}.{p_end}

{phang}
Hsiao, C., Pesaran, M. H. and Tahmiscioglu, A. K. 2002. Maximum likelihood estimation of fixed
effects dynamic panel data models covering short time periods. {it:Journal of Econometrics} 109:
107-150. {browse "https://doi.org/10.1016/S0304-4076(01)00143-9":doi:10.1016/S0304-4076(01)00143-9}.{p_end}

{phang}
Mehic, A. and Nordstr{c o:}m, M. 2026. A new IV estimator of a panel VAR(p) model.
IFN Working Paper No. 1555, Research Institute of Industrial Economics, Stockholm.
{browse "https://doi.org/10.2139/ssrn.6553198":doi:10.2139/ssrn.6553198}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtmiv}, {help xtmiv_methods:xtmiv methods}, {helpb xtfdls}, {helpb xtmivcompare},
{helpb xtmivplot}{p_end}
{psee}
{manhelp var TS}, {manhelp irf TS}{p_end}
