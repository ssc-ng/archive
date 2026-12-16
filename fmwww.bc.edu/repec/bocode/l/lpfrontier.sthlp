{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier methods" "help lpfrontier_methods"}{...}
{vieweralsosee "lpavg" "help lpavg"}{...}
{vieweralsosee "lpdr" "help lpdr"}{...}
{vieweralsosee "lpgmm" "help lpgmm"}{...}
{vieweralsosee "xtlpcd" "help xtlpcd"}{...}
{vieweralsosee "xtmrlp" "help xtmrlp"}{...}
{vieweralsosee "lpfrontierplot" "help lpfrontierplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Commands" "lpfrontier##commands"}{...}
{viewerjumpto "Which command?" "lpfrontier##which"}{...}
{viewerjumpto "Validation" "lpfrontier##validation"}{...}
{viewerjumpto "References" "lpfrontier##references"}{...}
{viewerjumpto "Author" "lpfrontier##author"}{...}
{viewerjumpto "Also see" "lpfrontier##alsosee"}{...}
{title:Title}

{phang}
{bf:lpfrontier} {hline 2} Frontier local projection estimators for time series and panels

{pstd}{it:Pages:} {bf:overview} {c |} {help lpfrontier_methods:methods} {c |} {help lpavg} {c |} {help lpdr}
{c |} {help lpgmm} {c |} {help xtlpcd} {c |} {help xtmrlp} {c |} {help lpfrontierplot}{p_end}


{title:Description}

{pstd}
{cmd:lpfrontier} collects five 2026 estimators of impulse responses by local projection (LP), each
implemented step by step from its paper, together with a plotting command. Three commands work on
a single time series, two on panels:

{marker commands}{...}
{p2colset 5 22 24 2}{...}
{p2col:{helpb lpavg}}averages the LP and VAR impulse responses with an MSE-optimal weight, a
model-averaging R{c 178} weight or the targeted-LP weight (Chen, Pesavento & Vonn{c a'}k 2026;
Nemtyrev & Boldea 2026){p_end}
{p2col:{helpb lpdr}}semiparametric, doubly robust local projection of the average response to a
shock of size delta, with neighbours-left-out cross-fitting, and its state-dependent version
(Gon{c c,}alves, Herrera, Kilian, Pesavento & Kelanemer Holban 2026){p_end}
{p2col:{helpb lpgmm}}intentionally overidentified GMM local projection that adds lags of the
system as extra instruments, with a recursive wild bootstrap (Guo, Wang & Xu 2026){p_end}
{p2col:{helpb xtlpcd}}panel local projection in cumulative differences estimated by pooled OLS
(CMOLS), together with the fixed-effects, random-effects and split-panel jackknife comparators
(Ugarte-Ruiz 2026; Mei, Sheng & Shi 2026){p_end}
{p2col:{helpb xtmrlp}}moment-restored panel local projection when outcomes or regressors are
missing, using a factor model for auxiliary series (Tao 2026){p_end}
{p2col:{helpb lpfrontierplot}}journal-style graphs after any of the five commands{p_end}
{p2colreset}{...}

{pstd}
{help lpfrontier_methods:{bf:lpfrontier methods}} gives, for every command, the map from each block
of code to the equation, algorithm step or assumption of its paper.


{marker which}{...}
{title:Which command?}

{phang}
{bf:Short sample, smooth response, worried about LP variance:} {helpb lpavg}. The MSE weight leans
on the VAR when the VAR bias is small and on LP when it is not; the weight is reported for every
horizon.

{phang}
{bf:Nonlinear response (sign or size asymmetry, regime dependence):} {helpb lpdr}. Linear LP and
state-dependent LP estimate a different object when the regressor enters nonlinearly or the state
is endogenous; {cmd:lpdr} targets the average response of Definition 1 in the paper.

{phang}
{bf:Persistent data, wide LP intervals at long horizons:} {helpb lpgmm}. The extra lags act as
instruments and shorten intervals most when the data are close to a unit root.

{phang}
{bf:Panel with unit effects and a dynamic outcome:} {helpb xtlpcd}. CMOLS avoids the Nickell-type
bias of fixed effects in panel LP; the FE, RE and SPJ comparators are reported side by side.

{phang}
{bf:Panel with gaps, ragged edges or no complete regression case:} {helpb xtmrlp}.


{marker validation}{...}
{title:Validation}

{pstd}
Each command was checked against independent code and the paper's own simulations:

{p 8 12 2}{cmd:lpavg}: the RMSE table of Chen, Pesavento & Vonn{c a'}k (2026, Table 1) is reproduced
within Monte Carlo error for the AR(1) and ARMA designs.{p_end}
{p 8 12 2}{cmd:lpgmm}: the point estimate equals official {helpb gmm}; bootstrap coverage is near
nominal and the LP/GMM interval-length ratio exceeds one near a unit root, as in the paper.{p_end}
{p 8 12 2}{cmd:lpdr}: the estimate converges to the true average response computed by counterfactual
simulation in both designs of the paper.{p_end}
{p 8 12 2}{cmd:xtlpcd}: every estimator equals {helpb regress}, {helpb xtreg}, {helpb areg},
{cmd:xtscc}, {cmd:locproj} and the authors' {cmd:xtlp} to eight decimals.{p_end}
{p 8 12 2}{cmd:xtmrlp}: in a balanced panel the uncorrected moments equal the within estimator
exactly; Monte Carlo evidence is in {cmd:MONTECARLO_RESULTS.md}.{p_end}


{marker references}{...}
{title:References}

{phang}
Chen, C., E. Pesavento, and B. Vonn{c a'}k. 2026. Estimator averaging of local projection and VAR
impulse responses. arXiv:2605.05456. {browse "https://doi.org/10.48550/arXiv.2605.05456"}.

{phang}
Gon{c c,}alves, S., A. M. Herrera, L. Kilian, E. Pesavento, and I. Kelanemer Holban. 2026.
Semiparametric local projections. arXiv:2606.13519.
{browse "https://doi.org/10.48550/arXiv.2606.13519"}.

{phang}
Guo, J., E. Wang, and K.-L. Xu. 2026. Intentionally overidentifying local projections.
arXiv:2610.13269. {browse "https://doi.org/10.48550/arXiv.2610.13269"}.

{phang}
Tao, Y. 2026. Panel local projections with missing data. arXiv:2611.10372.
{browse "https://doi.org/10.48550/arXiv.2611.10372"}.

{phang}
Ugarte-Ruiz, A. 2026. Panel local projections without fixed-effects: A cumulative-difference OLS
estimator. BBVA Research Working Paper 26/09.

{phang}
Jord{c a'}, {c O'}. 2005. Estimation and inference of impulse responses by local projections.
{it:American Economic Review} 95: 161{c -}182. {browse "https://doi.org/10.1257/0002828053828518"}.

{pstd}
The supporting references of each method are listed on its own page and in
{help lpfrontier_methods:lpfrontier methods}.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier_methods:lpfrontier methods}, {helpb lpavg}, {helpb lpdr}, {helpb lpgmm},
{helpb xtlpcd}, {helpb xtmrlp}, {helpb lpfrontierplot}{p_end}
{psee}
{manhelp var TS}, {manhelp irf TS}, {manhelp xtreg XT}{p_end}
