{smcl}
{* *! version 1.0.1  28dec2026}{...}
{vieweralsosee "[R] poisson" "help poisson"}{...}
{vieweralsosee "[R] nbreg" "help nbreg"}{...}
{vieweralsosee "[R] zip" "help zip"}{...}
{vieweralsosee "[R] zinb" "help zinb"}{...}
{viewerjumpto "Syntax" "lushbellreg##syntax"}{...}
{viewerjumpto "Description" "lushbellreg##description"}{...}
{viewerjumpto "Options" "lushbellreg##options"}{...}
{viewerjumpto "predict" "lushbellreg##predict"}{...}
{viewerjumpto "Methods" "lushbellreg##methods"}{...}
{viewerjumpto "Examples" "lushbellreg##examples"}{...}
{viewerjumpto "Stored results" "lushbellreg##results"}{...}
{viewerjumpto "References" "lushbellreg##references"}{...}
{title:Title}

{p 4 18 2}
{bf:lushbellreg} {hline 2} Bell, zero-inflated Bell, and hurdle Bell regression for overdispersed counts


{marker syntax}{...}
{title:Syntax}

{p 4 4 2}Bell regression

{p 8 16 2}
{cmd:lushbellreg} {depvar} [{indepvars}] {ifin} {weight} [{cmd:,} {it:options}]

{p 4 4 2}Zero-inflated Bell regression

{p 8 16 2}
{cmd:lushbellreg} {depvar} [{indepvars}] {ifin} {weight}{cmd:,}
{cmdab:inf:late(}{varlist}[{cmd:,} {cmdab:nocon:stant}]|{cmd:_cons)} [{it:options}]

{p 4 4 2}Hurdle Bell regression

{p 8 16 2}
{cmd:lushbellreg} {depvar} [{indepvars}] {ifin} {weight}{cmd:,}
{cmdab:hur:dle(}{varlist}[{cmd:,} {cmdab:nocon:stant}]|{cmd:_cons)} [{it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt inf:late()}}equation for the probability of a structural zero (logit){p_end}
{synopt:{opt hur:dle()}}equation for the probability of a positive count (logit){p_end}
{synopt:{opt nocon:stant}}suppress constant in the count equation{p_end}
{synopt:{opth e:xposure(varname)}}include ln({it:varname}) with coefficient constrained to 1{p_end}
{synopt:{opth off:set(varname)}}include {it:varname} with coefficient constrained to 1{p_end}
{synopt:{opt vce(vcetype)}}{cmd:oim}, {cmd:opg}, {opt r:obust}, or {opt cl:uster} {it:clustvar}{p_end}
{synopt:{opt ir:r}}report incidence-rate ratios for the count equation{p_end}
{synopt:{opt l:evel(#)}}set confidence level{p_end}
{synopt:{it:maximize_options}}see {manhelp maximize R}; {opt constraints()} is allowed{p_end}
{synoptline}
{p 4 6 2}{it:indepvars} and the zero equations may contain factor variables; see {help fvvarlist}.{p_end}
{p 4 6 2}{cmd:fweight}s, {cmd:pweight}s, and {cmd:iweight}s are allowed. {cmd:by}, {cmd:bootstrap}, {cmd:jackknife}, and {cmd:svy} prefixes are allowed.{p_end}


{marker description}{...}
{title:Description}

{p 4 4 2}
{cmd:lushbellreg} fits by maximum likelihood regression models for a count outcome that
follows the Bell distribution (Castellares, Ferrari, and Lemonte 2018). The Bell
distribution has one parameter and is always overdispersed: with mean mu, the variance
is mu*(1+theta), where theta > 0 solves theta*exp(theta) = mu. It therefore allows
overdispersion without the extra parameter that {helpb nbreg} estimates.

{p 4 4 2}
With {opt inflate()} it fits the zero-inflated Bell model of Lemonte, Moreno-Arenas,
and Castellares (2020), in which some zeros are structural. With {opt hurdle()} it fits
a hurdle model: a logit decides whether the count is positive, and a zero-truncated
Bell distribution describes the positive counts.

{p 4 4 2}
The amount of overdispersion is tied to the mean. If the data are less dispersed or much
more dispersed than mu*(1+theta), another model fits better. Compare the models with
{cmd:estat ic}, and consider {cmd:vce(robust)}.


{marker options}{...}
{title:Options}

{p 4 8 2}
{opt inflate(varlist [, noconstant]|_cons)} requests the zero-inflated model. A
{it:positive} coefficient {it:raises} the probability of a structural zero.
{cmd:_cons} specifies a constant only.

{p 4 8 2}
{opt hurdle(varlist [, noconstant]|_cons)} requests the hurdle model. A {it:positive}
coefficient {it:raises} the probability that the count is above zero. The sign
convention is therefore opposite to that of {opt inflate()}.

{p 4 8 2}
{opt irr} reports exp(b) for the count equation. In the Bell model these are ratios of
expected counts. With {opt inflate()} they refer to the expected count among those not
structurally zero. With {opt hurdle()} they refer to the mean of the underlying
{it:untruncated} Bell distribution, not to E(y|y>0); use {helpb margins} for effects on
observed counts.


{marker predict}{...}
{title:Syntax for predict}

{p 8 16 2}
{cmd:predict} {dtype} {newvar} {ifin} [{cmd:,} {it:statistic} {opt nooff:set}]

{p 8 16 2}
{cmd:predict} {dtype} {it:stub}{cmd:*} {ifin}{cmd:,} {opt sc:ores}

{synoptset 16}{...}
{synopthdr:statistic}
{synoptline}
{synopt:{opt n}}predicted mean of {it:depvar}, including zeros; the default{p_end}
{synopt:{opt pr(a)}}Pr({it:depvar} = {it:a}){p_end}
{synopt:{opt pr(a,b)}}Pr({it:a} <= {it:depvar} <= {it:b}); {it:b} = {cmd:.} means no upper limit{p_end}
{synopt:{opt pzero}}Pr({it:depvar} = 0){p_end}
{synopt:{opt pzeq}}fitted probability from the {cmd:inflate} or {cmd:hurdle} equation{p_end}
{synopt:{opt var:iance}}predicted variance of {it:depvar}{p_end}
{synopt:{opt th:eta}}Bell parameter theta{p_end}
{synopt:{opt xb}}linear prediction, count equation{p_end}
{synopt:{opt xbz}}linear prediction, zero equation{p_end}
{synopt:{opt stdp}}standard error of {opt xb}{p_end}
{synoptline}

{p 4 4 2}
{helpb margins} may be used with every statistic except {opt stdp} and {opt scores}.


{marker methods}{...}
{title:Methods and formulas}

{p 4 4 2}Let B_y be the Bell numbers (1, 1, 2, 5, 15, 52, ...). The Bell probability function is

{p 8 8 2}f(y) = theta^y * exp(1 - exp(theta)) * B_y / y!,  y = 0, 1, 2, ...

{p 4 4 2}with mu = theta*exp(theta) = exp(xb + offset), so theta = W(mu), the Lambert W function,
found by Newton's method. Let f0 = f(0) = exp(1 - exp(theta)) and p = invlogit(zg). Then

{p 8 8 2}Zero-inflated:  Pr(y=0) = p + (1-p)*f0;  Pr(y) = (1-p)*f(y) for y > 0{break}
Hurdle:  Pr(y=0) = 1-p;  Pr(y) = p*f(y)/(1-f0) for y > 0

{p 4 4 2}The log likelihood is maximized by {helpb ml} (method {cmd:lf1}) with analytic scores.
The Bell-model score with respect to xb is (y-mu)/(1+theta).
Log Bell numbers are computed from Dobinski's formula. The largest count allowed is 1,000,000.


{marker examples}{...}
{title:Examples}

{p 4 4 2}Setup (needs internet access){p_end}
{phang2}{cmd:. webuse fish, clear}{p_end}

{p 4 4 2}Bell regression, then incidence-rate ratios{p_end}
{phang2}{cmd:. lushbellreg count persons i.livebait}{p_end}
{phang2}{cmd:. lushbellreg, irr}{p_end}

{p 4 4 2}Zero-inflated Bell, average marginal effects, predicted probabilities{p_end}
{phang2}{cmd:. lushbellreg count persons i.livebait, inflate(child i.camper)}{p_end}
{phang2}{cmd:. margins, dydx(*)}{p_end}
{phang2}{cmd:. predict p0, pzero}{p_end}
{phang2}{cmd:. predict p5up, pr(5,.)}{p_end}

{p 4 4 2}Hurdle Bell with robust standard errors{p_end}
{phang2}{cmd:. lushbellreg count persons i.livebait, hurdle(child i.camper) vce(robust)}{p_end}

{p 4 4 2}Compare with other count models{p_end}
{phang2}{cmd:. quietly lushbellreg count persons i.livebait, inflate(child i.camper)}{p_end}
{phang2}{cmd:. estimates store zibell}{p_end}
{phang2}{cmd:. quietly zinb count persons i.livebait, inflate(child i.camper)}{p_end}
{phang2}{cmd:. estimates store zinb}{p_end}
{phang2}{cmd:. estimates stats zibell zinb}{p_end}


{marker results}{...}
{title:Stored results}

{p 4 4 2}{cmd:lushbellreg} stores the usual {helpb ml} results in {cmd:e()}, and also:

{synoptset 16 tabbed}{...}
{synopt:{cmd:e(N_zero)}}number of zero observations; frequency weights are applied{p_end}
{synopt:{cmd:e(r2_p)}}pseudo-R-squared, when the constant-only model is fit{p_end}
{synopt:{cmd:e(cmd)}}{cmd:lushbellreg}{p_end}
{synopt:{cmd:e(model)}}{cmd:bell}, {cmd:zibell}, or {cmd:hbell}{p_end}
{synopt:{cmd:e(predict)}}{cmd:lushbellreg_p}{p_end}


{marker references}{...}
{title:References}

{p 4 8 2}
Castellares, F., S. L. P. Ferrari, and A. J. Lemonte. 2018. On the Bell distribution and
its associated regression model for count data. {it:Applied Mathematical Modelling} 56: 172-185.

{p 4 8 2}
Lemonte, A. J., G. Moreno-Arenas, and F. Castellares. 2020. Zero-inflated Bell regression
models for count data. {it:Journal of Applied Statistics} 47: 265-286.


{title:Author}

{p 4 4 2}
Eliya Lushiku, Department of Economics, Institute of Finance Management (IFM),
Dar es Salaam, Tanzania. eliya.lushiku@ifm.ac.tz


{marker ack}{...}
{title:Acknowledgment}

{pstd}
Choonjoo Lee reported that {cmd:e(N_zero)} ignored frequency weights in version 1.0.0 and suggested the correction.
