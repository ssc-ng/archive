{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier" "help lpfrontier"}{...}
{vieweralsosee "lpfrontier methods" "help lpfrontier_methods"}{...}
{vieweralsosee "lpdr" "help lpdr"}{...}
{vieweralsosee "lpgmm" "help lpgmm"}{...}
{vieweralsosee "xtlpcd" "help xtlpcd"}{...}
{vieweralsosee "xtmrlp" "help xtmrlp"}{...}
{vieweralsosee "lpfrontierplot" "help lpfrontierplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{viewerjumpto "Syntax" "lpavg##syntax"}{...}
{viewerjumpto "Description" "lpavg##description"}{...}
{viewerjumpto "Options" "lpavg##options"}{...}
{viewerjumpto "Interpreting the output" "lpavg##output"}{...}
{viewerjumpto "Remarks" "lpavg##remarks"}{...}
{viewerjumpto "Stored results" "lpavg##results"}{...}
{viewerjumpto "Examples" "lpavg##examples"}{...}
{viewerjumpto "References" "lpavg##references"}{...}
{viewerjumpto "Also see" "lpavg##alsosee"}{...}
{title:Title}

{phang}
{bf:lpavg} {hline 2} Estimator averaging of local projection and VAR impulse responses

{pstd}{it:Pages:} {help lpfrontier:overview} {c |} {help lpfrontier_methods:methods} {c |} {bf:lpavg} {c |} {help lpdr}
{c |} {help lpgmm} {c |} {help xtlpcd} {c |} {help xtmrlp} {c |} {help lpfrontierplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:lpavg} {varlist} {ifin}{cmd:,} {opt r:esponse(varname)} {opt i:mpulse(varname)} [{it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt r:esponse(varname)}}response variable; must be in {it:varlist}{p_end}
{synopt:{opt i:mpulse(varname)}}impulse variable; must be in {it:varlist}{p_end}
{synopt:{opt h:orizon(#)}}maximum horizon; default {cmd:12}{p_end}
{synopt:{opt l:ags(#)}}VAR and LP lag order; default chosen by AIC{p_end}
{synopt:{opt maxl:ags(#)}}largest order searched by AIC; default {cmd:8}{p_end}
{synopt:{opt iv(varname)}}external instrument (proxy) for the impulse; default is recursive (Cholesky) identification{p_end}
{syntab:Weight}
{synopt:{opt rule(mse|r2|tlp)}}weight rule used for the reported estimate; default {cmd:mse}{p_end}
{synopt:{opt nobias}}do not include the sieve bias terms in the MSE weight{p_end}
{synopt:{opt sieve:max(#)}}largest AR order of the bootstrap sieve (BIC); default {cmd:lags()}+4{p_end}
{synopt:{opt r:eps(#)}}sieve bootstrap replications for the weight; default {cmd:500}{p_end}
{synopt:{opt burn:in(#)}}burn-in of each bootstrap path; default {cmd:200}{p_end}
{syntab:Inference}
{synopt:{opt cir:eps(#)}}replications of the nested wild bootstrap interval of eq. (3.9); default {cmd:0} (plug-in interval){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt s:eed(#)}}random-number seed{p_end}
{syntab:Graph}
{synopt:{opt gr:aph}}draw the averaged response with LP and VAR (calls {helpb lpfrontierplot}){p_end}
{synopt:{opt name(string)}, {opt ti:tle(string)}}graph name and title{p_end}
{synoptline}
{pstd}
The data must be {helpb tsset}, the sample a contiguous block of periods. {it:varlist} is the VAR
system.


{marker description}{...}
{title:Description}

{pstd}
{cmd:lpavg} estimates the impulse response of {opt response()} to {opt impulse()} by local
projection (LP) and by the VAR in {it:varlist}, then reports their combination
theta(w) = w theta_LP + (1-w) theta_VAR at each horizon (Chen, Pesavento & Vonn{c a'}k 2026). The
default weight minimises the estimated mean squared error of the combination; its bias and
variance terms come from an autoregressive sieve bootstrap (Algorithm 1 of the paper). Two
alternative weights are computed on the same draws and always displayed: the model-averaging R{c 178}
weight of eq. (2.10) and the targeted-LP weight of Nemtyrev & Boldea (2026, eq. 20).


{marker options}{...}
{title:Options}

{phang}
{opt rule()} selects the weight that defines the posted estimate {cmd:e(b)}: {cmd:mse} (estimator
averaging, eq. 2.5{c -}2.6), {cmd:r2} (model averaging, eq. 2.10) or {cmd:tlp} (targeted LP). The
three weights are reported in the second table whatever the choice.

{phang}
{opt nobias} drops the squared-bias terms from the MSE weight, so that the weight depends on the
variances and covariance only.

{phang}
{opt cireps(#)} replaces the plug-in interval by the nested wild bootstrap of eq. (3.9): the whole
weight selection is repeated in every outer replication. This is slow; {cmd:cireps(199)} with
{cmd:reps(200)} is a reasonable compromise.

{phang}
{opt iv(varname)} identifies the shock with an external instrument; the same Rademacher multiplier
is applied to the instrument innovation in the bootstrap.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The first table lists, for each horizon {it:h}, the LP and VAR responses, the weight on LP
{it:w(LP)}, the averaged response, its standard error (eq. 3.7) and the interval. A weight near 1
means the VAR bias dominates its variance gain at that horizon; a weight near 0 means the VAR is
preferred. At {it:h}=0 LP and VAR coincide by construction; the MSE weight is then set to .5 and
the TLP weight to 0. The second table shows the weight and the averaged response under each of the
three rules.


{marker remarks}{...}
{title:Remarks}

{pstd}
The sieve is a univariate autoregression fitted to each variable, with order chosen by BIC up to
{opt sievemax()}; residuals are centred and resampled with replacement. The paper's sieve has no
intercept; {cmd:lpavg} includes one, which is harmless for demeaned data. Bias is measured against
the sieve's own impulse response (the pseudo-truth of Algorithm 1). Weights are re-estimated at
every horizon and clipped to [0,1].

{pstd}
In samples of a few hundred observations the MSE weight is close to the oracle weight; the R{c 178}
weight leans towards the VAR at short horizons when the VAR fits well in sample, which is the
failure mode the paper documents for misspecified VARs.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:lpavg} stores the following in {cmd:e()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}observations{p_end}
{synopt:{cmd:e(H)}}maximum horizon{p_end}
{synopt:{cmd:e(p)}}lag order{p_end}
{synopt:{cmd:e(lagaic)}}1 if the lag order was chosen by AIC{p_end}
{synopt:{cmd:e(psieve)}}sieve order chosen by BIC{p_end}
{synopt:{cmd:e(reps)}, {cmd:e(cireps)}}bootstrap replications{p_end}
{synopt:{cmd:e(bias)}}1 if the bias terms enter the weight{p_end}
{synopt:{cmd:e(col_w)}, {cmd:e(col_b)}, {cmd:e(col_se)}}columns of {cmd:e(irf)} for the chosen rule{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:lpavg}{p_end}
{synopt:{cmd:e(rule)}}weight rule{p_end}
{synopt:{cmd:e(response)}, {cmd:e(impulse)}}variables{p_end}
{synopt:{cmd:e(sysvars)}}VAR system{p_end}
{synopt:{cmd:e(ident)}, {cmd:e(iv)}}identification and instrument{p_end}
{p2col 5 18 22 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}averaged response and its (diagonal) variance by horizon{p_end}
{synopt:{cmd:e(irf)}}(H+1) x 21: h, b_lp, b_var, w_mse, b_mse, se_mse, lo_mse, hi_mse, w_r2,
b_r2, se_r2, se_lp, se_var, bias_lp, bias_var, r2_lp, blo, bhi, w_tlp, b_tlp, se_tlp{p_end}
{p2col 5 18 22 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. webuse lutkepohl2, clear}{p_end}
{phang2}{cmd:. lpavg dln_inv dln_inc dln_consump, response(dln_consump) impulse(dln_inc) horizon(8) lags(2) seed(1)}{p_end}
{phang2}{cmd:. lpfrontierplot all}{p_end}
{phang2}{cmd:. lpavg dln_inv dln_inc dln_consump, response(dln_consump) impulse(dln_inc) horizon(8) lags(2) rule(tlp) seed(1)}{p_end}
{phang2}{cmd:. matrix list e(irf)}{p_end}


{marker references}{...}
{title:References}

{phang}
Chen, C., E. Pesavento, and B. Vonn{c a'}k. 2026. Estimator averaging of local projection and VAR
impulse responses. arXiv:2605.05456. {browse "https://doi.org/10.48550/arXiv.2605.05456"}.

{phang}
Nemtyrev, A., and O. Boldea. 2026. Targeted local projections. arXiv:2603.00248.
{browse "https://doi.org/10.48550/arXiv.2603.00248"}.


{title:Author}

{pstd}
Dr Merwan Roudane, merwanroudane920@gmail.com, {browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier:lpfrontier}, {help lpfrontier_methods:lpfrontier methods}, {helpb lpdr}, {helpb lpgmm},
{helpb xtlpcd}, {helpb xtmrlp}, {helpb lpfrontierplot}{p_end}
{psee}
{manhelp var TS}, {manhelp irf TS}{p_end}
