{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier" "help lpfrontier"}{...}
{vieweralsosee "lpfrontier methods" "help lpfrontier_methods"}{...}
{vieweralsosee "lpavg" "help lpavg"}{...}
{vieweralsosee "lpdr" "help lpdr"}{...}
{vieweralsosee "xtlpcd" "help xtlpcd"}{...}
{vieweralsosee "xtmrlp" "help xtmrlp"}{...}
{vieweralsosee "lpfrontierplot" "help lpfrontierplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] gmm" "help gmm"}{...}
{viewerjumpto "Syntax" "lpgmm##syntax"}{...}
{viewerjumpto "Description" "lpgmm##description"}{...}
{viewerjumpto "Options" "lpgmm##options"}{...}
{viewerjumpto "Interpreting the output" "lpgmm##output"}{...}
{viewerjumpto "Remarks" "lpgmm##remarks"}{...}
{viewerjumpto "Stored results" "lpgmm##results"}{...}
{viewerjumpto "Examples" "lpgmm##examples"}{...}
{viewerjumpto "References" "lpgmm##references"}{...}
{viewerjumpto "Also see" "lpgmm##alsosee"}{...}
{title:Title}

{phang}
{bf:lpgmm} {hline 2} Intentionally overidentified GMM local projections

{pstd}{it:Pages:} {help lpfrontier:overview} {c |} {help lpfrontier_methods:methods} {c |} {help lpavg} {c |} {help lpdr}
{c |} {bf:lpgmm} {c |} {help xtlpcd} {c |} {help xtmrlp} {c |} {help lpfrontierplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:lpgmm} {varlist} {ifin}{cmd:,} {opt r:esponse(varname)} {opt i:mpulse(varname)} [{it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt r:esponse(varname)}}response variable, in {it:varlist}{p_end}
{synopt:{opt i:mpulse(varname)}}impulse variable, in {it:varlist}{p_end}
{synopt:{opt h:orizon(#)}}maximum horizon, at least 1; default {cmd:12}{p_end}
{synopt:{opt l:ags(#)}}VAR order d of the system; default chosen by AIC{p_end}
{synopt:{opt maxl:ags(#)}}largest order searched by AIC; default {cmd:12}{p_end}
{synopt:{opt p(#)}}lags of the system as controls in the LP; default d+1 (lag augmentation){p_end}
{synopt:{opt q(#)}}lags of the system used as instruments, q >= p; default d+2{p_end}
{synopt:{opt nodemean}}do not demean the data before estimation{p_end}
{syntab:HAC}
{synopt:{opt bwr:ule(nw|andrews)}}automatic bandwidth rule; default {cmd:nw} (Newey-West 1994, floored at h){p_end}
{synopt:{opt bw:idth(#)}}fixed Bartlett bandwidth instead of the automatic rule{p_end}
{syntab:Inference}
{synopt:{opt r:eps(#)}}recursive wild VAR bootstrap replications (percentile-t); default {cmd:0}{p_end}
{synopt:{opt s:eed(#)}}random-number seed{p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{syntab:Graph}
{synopt:{opt gr:aph}}draw the GMM and LALP responses (calls {helpb lpfrontierplot}){p_end}
{synopt:{opt name(string)}, {opt ti:tle(string)}}graph name and title{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:lpgmm} estimates the LP coefficient beta_h in y_{t+h} = beta_h' y_t + eta'(y_{t-1},...,y_{t-p+1}) + e
(eq. 2 of Guo, Wang & Xu 2026) by two-step GMM with the q >= p lags of the system as instruments.
With q = p the estimator is the lag-augmented LP (LALP) of Montiel Olea & Plagborg-M{c o/}ller (2021);
with q > p the extra lags overidentify the projection. The weight matrix is the inverse of a HAC
estimate of the score variance built from first-step LALP residuals, and the variance of the
estimator is (S Omega^{-1} S')^{-1} (eq. 4{c -}5). The LALP estimate and standard error are reported
alongside for comparison.


{marker options}{...}
{title:Options}

{phang}
{opt p()} and {opt q()}: the default p = d+1, q = d+2 is the GMM-LALP case of sec. 2.3, one block of
overidentifying lags.

{phang}
{opt bwrule()}: the paper states "automatic" bandwidth. {cmd:nw} applies the Newey-West (1994)
rule to each standardised moment column and floors the bandwidth at h, since the LP score is an
MA(h) under the null; {cmd:andrews} uses the Andrews (1991) AR(1) plug-in. The bandwidth is held
fixed in the bootstrap.

{phang}
{opt reps(#)} runs the recursive wild VAR(p) bootstrap of App. G with Rademacher multipliers and
reports percentile-t intervals for GMM and LALP.


{marker output}{...}
{title:Interpreting the output}

{pstd}
Columns: horizon; GMM(p,q) estimate with stars, standard error and interval; then the LALP
estimate, its standard error, and {it:ratio}, the length of the LALP interval divided by the length
of the GMM interval. A ratio above one means the overidentifying lags shortened the interval. The
footer names the bandwidth rule.


{marker remarks}{...}
{title:Remarks}

{pstd}
The gain from overidentification is largest when the system is persistent: in the paper's
simulations, and in the package's own Monte Carlo, the LALP/GMM length ratio rises to about 1.4
at long horizons when the root is .99 and is close to one when the root is .5, while both
intervals keep coverage near nominal. With nearly white-noise data, LALP and GMM coincide.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:lpgmm} stores the following in {cmd:e()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}observations{p_end}
{synopt:{cmd:e(H)}}maximum horizon{p_end}
{synopt:{cmd:e(d)}, {cmd:e(p)}, {cmd:e(q)}}VAR order, LP lags, instrument lags{p_end}
{synopt:{cmd:e(K)}}number of system variables{p_end}
{synopt:{cmd:e(reps)}, {cmd:e(level)}, {cmd:e(lagaic)}}bootstrap replications, level, AIC flag{p_end}
{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:lpgmm}{p_end}
{synopt:{cmd:e(response)}, {cmd:e(impulse)}, {cmd:e(sysvars)}}variables{p_end}
{synopt:{cmd:e(kernel)}, {cmd:e(bwrule)}}Bartlett; nw, andrews or fixed{p_end}
{p2col 5 18 22 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}GMM responses by horizon{p_end}
{synopt:{cmd:e(irf)}}H x 15: h, b_gmm, se_gmm, lo_gmm, hi_gmm, blo_gmm, bhi_gmm, b_lalp, se_lalp,
lo_lalp, hi_lalp, blo_lalp, bhi_lalp, ciratio, bwidth{p_end}
{p2col 5 18 22 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. webuse lutkepohl2, clear}{p_end}
{phang2}{cmd:. lpgmm dln_inv dln_inc dln_consump, response(dln_consump) impulse(dln_inc) horizon(8) lags(2)}{p_end}
{phang2}{cmd:. lpgmm dln_inv dln_inc dln_consump, response(dln_consump) impulse(dln_inc) horizon(8) lags(2) reps(499) seed(1)}{p_end}
{phang2}{cmd:. lpfrontierplot all}{p_end}


{marker references}{...}
{title:References}

{phang}
Guo, J., E. Wang, and K.-L. Xu. 2026. Intentionally overidentifying local projections.
arXiv:2610.13269. {browse "https://doi.org/10.48550/arXiv.2610.13269"}.

{phang}
Montiel Olea, J. L., and M. Plagborg-M{c o/}ller. 2021. Local projection inference is simpler and
more robust than you think. {it:Econometrica} 89: 1789{c -}1823.
{browse "https://doi.org/10.3982/ECTA18756"}.

{phang}
Newey, W. K., and K. D. West. 1994. Automatic lag selection in covariance matrix estimation.
{it:Review of Economic Studies} 61: 631{c -}653. {browse "https://doi.org/10.2307/2297912"}.


{title:Author}

{pstd}
Dr Merwan Roudane, merwanroudane920@gmail.com, {browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier:lpfrontier}, {help lpfrontier_methods:lpfrontier methods}, {helpb lpavg}, {helpb lpdr},
{helpb xtlpcd}, {helpb xtmrlp}, {helpb lpfrontierplot}{p_end}
{psee}
{manhelp gmm R}{p_end}
