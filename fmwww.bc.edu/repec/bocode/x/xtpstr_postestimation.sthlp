{smcl}
{* *! version 1.1.0  02dec2026}{...}
{vieweralsosee "xtpstr" "help xtpstr"}{...}
{vieweralsosee "xtpstrplot" "help xtpstrplot"}{...}
{vieweralsosee "xtpstr methods" "help xtpstr_methods"}{...}
{viewerjumpto "Description" "xtpstr_postestimation##description"}{...}
{viewerjumpto "estat constancy" "xtpstr_postestimation##constancy"}{...}
{viewerjumpto "estat remaining" "xtpstr_postestimation##remaining"}{...}
{viewerjumpto "estat homtrans" "xtpstr_postestimation##homtrans"}{...}
{viewerjumpto "estat serial" "xtpstr_postestimation##serial"}{...}
{viewerjumpto "estat csd" "xtpstr_postestimation##csd"}{...}
{viewerjumpto "estat transition" "xtpstr_postestimation##transition"}{...}
{viewerjumpto "estat elasticity" "xtpstr_postestimation##elasticity"}{...}
{viewerjumpto "predict" "xtpstr_postestimation##predict"}{...}
{viewerjumpto "Examples" "xtpstr_postestimation##examples"}{...}
{viewerjumpto "Author" "xtpstr_postestimation##author"}{...}
{title:Title}

{p2colset 5 34 36 2}{...}
{p2col:{bf:xtpstr postestimation} {hline 2}}Evaluation tests, summaries and predictions after xtpstr{p_end}
{p2colreset}{...}


{marker description}{...}
{title:Description}

{p2colset 8 30 32 2}{...}
{p2col:{cmd:estat constancy}}test of parameter constancy (eq. 15 of the paper){p_end}
{p2col:{cmd:estat remaining}}test of no remaining heterogeneity (eq. 17); number of transitions{p_end}
{p2col:{cmd:estat homtrans}}common transition function across the switching regressors{p_end}
{p2col:{cmd:estat serial}}serial correlation of the errors{p_end}
{p2col:{cmd:estat csd}}Pesaran CD test of cross-sectional dependence of the residuals{p_end}
{p2col:{cmd:estat transition}}regime membership by period (Table 10 of the paper){p_end}
{p2col:{cmd:estat elasticity}}effective coefficients b0 + sum_j b_j g_j(q_it){p_end}
{p2col:{cmd:predict}}transition function, fitted values, residuals, effective coefficients{p_end}
{p2col:{helpb xtpstrplot}}graphs{p_end}
{p2colreset}{...}

{pstd}
The usual {helpb test}, {helpb lincom}, {helpb nlcom} and {helpb estimates} commands also
work. Use the equation names, for example {cmd:lincom [Linear]cfa + [Nonlinear]cfa}.


{marker constancy}{...}
{title:estat constancy}

{p 8 15 2}
{cmd:estat constancy} [{cmd:,} {opt o:rder(#)} {opt wb(#)} {opt wcb(#)} {opt seed(#)}
{opt w:eights(type)} {opt rcomp:at} {opt iter:ate(#)}]

{pstd}
The alternative is a time-varying PSTR in which the coefficients change smoothly with t/T
through a second logistic function of order h. A Taylor expansion of that function around
gamma2 = 0 gives an auxiliary regression in (x, z g) times (t/T, ..., (t/T){c 94}h). The test
regressors are orthogonalised against V = (x, z g, z'b1 dg/dgamma, z'b1 dg/dc), the
gradient of the estimated PSTR, as in eq. (15). {opt order(#)} (1 to 3) sets h; one row is
reported for each h up to {opt order()}.

{pstd}
{opt wb(#)} and {opt wcb(#)} add wild and wild cluster bootstrap p-values. Each replication
draws y* = fitted PSTR + w u, re-estimates the PSTR from the estimates, rebuilds V and
recomputes LM_chi2. This follows the R package PSTR.

{pstd}
With several transitions ({cmd:xtpstr, transitions(r)}), V contains the gradient with respect
to all transitions and the test regressors are (x, z g{sub:1}, ..., z g{sub:r}) times powers of t/T.
All tests report the pseudo-LRT of Colletaz and Hurlin (2006) on the last line of the table.

{pstd}
{opt rcompat} uses the construction of V and of the test regressors in the R package PSTR
2.0.0 (which differs from eq. 15: V contains the unit-specific columns of z'b1, and the
time effects enter the test regressors). It reproduces R's LM statistics exactly. The HAC
version can differ when R inverts a singular matrix without a tolerance; see
{help xtpstr_methods}.


{marker remaining}{...}
{title:estat remaining}

{p 8 15 2}
{cmd:estat remaining} [{cmd:,} {opth q(varname)} {opt o:rder(#)} {opt wb(#)} {opt wcb(#)}
{opt seed(#)} {opt w:eights(type)} {opt rcomp:at} {opt iter:ate(#)}]

{pstd}
The alternative is the additive PSTR with a second transition function in {opt q()} (the
same transition variable by default). The auxiliary regression adds z q2, ..., z q2{c 94}m,
with V as above (eq. 17). Rejection points to a further regime: following Section 3.3.3 of
the paper, fit a model with more transitions, testing at level tau alpha with 0 < tau < 1.

{pstd}
{bf:Sequential choice of the number of transitions.} Fit r = 1 and run {cmd:estat remaining}.
If H0 is rejected, refit with {cmd:transitions(2)} and run the test again, now of r = 2 against
r = 3; stop at the first r for which the test does not reject, with the significance level
reduced at each step (for example 0.05, then 0.025). The test after an r-transition model
uses the gradient of all r transitions in V.


{marker homtrans}{...}
{title:estat homtrans}

{p 8 15 2}
{cmd:estat homtrans} [{cmd:,} {opt wb(#)} {opt wcb(#)} {opt seed(#)} {opt w:eights(type)}
{opt iter:ate(#)}]

{pstd}
The PSTR assumes that all switching regressors share the same transition function. The
alternative of Demetrescu, Leppin and Reitz (2021) lets each regressor k have its own
(gamma{sub:k}, c{sub:k}): y = mu + b0'x + sum{sub:k} b1{sub:k} z{sub:k} g(q; gamma{sub:k}, c{sub:k}) + u.
Writing gamma{sub:k} = gamma + delta{sub:k} and c{sub:k} = c + d{sub:k} and expanding around
delta = d = 0 (eq. 9 of the paper) gives the LM test of the artificial regressors
b1{sub:k} z{sub:k} dg/dgamma and b1{sub:k} z{sub:k} dg/dc, k = 1, ..., K - 1 (one regressor
serves as the reference), orthogonalised against the gradient V of the estimated PSTR.
The degrees of freedom are (K - 1)(1 + m) per transition. The test needs at least two
switching regressors. Standard, HAC, F and bootstrap versions are reported as for the other
tests.

{pstd}
Rejection means that the regressors switch at different speeds or locations: estimate
separate models, or use a regime() list restricted to the regressors that share the
transition.


{marker serial}{...}
{title:estat serial}

{p 8 15 2}
{cmd:estat serial}

{pstd}
The PSTR is estimated under serially uncorrelated errors. The test follows Wooldridge
(2002, Chapter 10), adapted to the nonlinear model: the residuals are first-differenced,
which removes the fixed effects, and regressed on their own lag and on the first difference
of the gradient of the PSTR regression function (as in the tests of Eitrheim and
Ter{c a:}svirta 1996). Under no serial correlation in u{sub:it} the coefficient on the lagged
differenced residual is -0.5. The F test of this restriction uses standard errors clustered
by panel. Only observations with two consecutive predecessors in the same unit are used.

{pstd}
The clustered variance assumes cross-sectionally independent errors. In a Monte Carlo
experiment (N = 200, T = 10) the test has size 0.047 and power 1.00 against AR(1) errors
with rho = 0.6, but it rejects in 83% of the samples with iid errors plus a common shock
f{sub:t}. Run {cmd:estat csd} first, and if it rejects, refit with {opt timefe} before
reading {cmd:estat serial}.


{marker csd}{...}
{title:estat csd}

{p 8 15 2}
{cmd:estat csd}

{pstd}
Pesaran's (2004, 2015) CD test applied to the PSTR residuals, as in Omay and Kan (2010): CD =
sqrt(2/(N(N - 1))) sum{sub:i<j} sqrt(T{sub:ij}) rho{sub:ij}, where rho{sub:ij} is the
correlation of the residuals of units i and j over their T{sub:ij} common periods (at least 3,
so unbalanced panels are allowed). Under H0 of weak cross-sectional dependence CD is
asymptotically N(0, 1). The mean and the mean absolute pairwise correlation are also
reported. A rejection often disappears when the model includes time effects ({opt timefe}).


{marker transition}{...}
{title:estat transition}

{p 8 15 2}
{cmd:estat transition} [{cmd:,} {opth gen:erate(newvar)} {opt trans:ition(#)}]

{pstd}
For each period: the share of units with g > 0.5 (upper regime), the mean, quartiles and
median of g. It also reports the mean absolute change of g from one period to the next, the
mean within-unit range of g and the number of units whose range exceeds 0.75, which shows
whether units move between regimes over time (Table 10 of the paper). With several
transitions, {opt transition(#)} selects the transition function (default 1).


{marker elasticity}{...}
{title:estat elasticity}

{p 8 15 2}
{cmd:estat elasticity} [{cmd:,} {opth gen:erate(stub)}]

{pstd}
For each switching regressor, the effective coefficient b0 + b1 g(q_it) (with several
transitions, b0 + sum{sub:j} b{sub:j} g{sub:j}(q{sub:jit})) evaluated for every observation (the "individual elasticities" of Fouquau, Hurlin and Rabaud 2008):
values at g = 0 and g = 1, mean, standard deviation and percentiles. {opt generate()}
saves them as {it:stub}{it:varname}. When q is also a regressor, the full marginal effect
of q includes the term b1'z dg/dq, which is not part of this table.


{marker predict}{...}
{title:predict}

{p 8 15 2}
{cmd:predict} {dtype} {newvar} {ifin} [{cmd:,} {it:statistic}]

{synoptset 18}{...}
{synopt:{opt xb}}fitted values including the fixed effects (default){p_end}
{synopt:{opt xbu}}linear prediction excluding the fixed effects{p_end}
{synopt:{opt g}}transition function g(q_it; gamma, c) (logistic or exponential){p_end}
{synopt:{opt r:esiduals}}residuals{p_end}
{synopt:{opth co:ef(varname)}}effective coefficient b0 + sum{sub:j} b{sub:j} g{sub:j} of {it:varname}{p_end}
{synopt:{opt trans:ition(#)}}with {opt g}: which transition function (default 1){p_end}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. use xtpstr_hansen99, clear}{p_end}
{phang2}{cmd:. xtset cusip year}{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe}{p_end}
{phang2}{cmd:. estat constancy, order(2) wcb(199) seed(1)}{p_end}
{phang2}{cmd:. estat remaining, wcb(199) seed(1)}{p_end}
{phang2}{cmd:. estat remaining, q(cfa)}{p_end}
{phang2}{cmd:. estat transition}{p_end}
{phang2}{cmd:. estat elasticity, generate(e_)}{p_end}
{phang2}{cmd:. estat homtrans}{p_end}
{phang2}{cmd:. estat serial}{p_end}
{phang2}{cmd:. estat csd}{p_end}
{phang2}{cmd:. predict double g, g}{p_end}

{pstd}Number of transitions{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe transitions(2)}{p_end}
{phang2}{cmd:. estat remaining}{p_end}
{phang2}{cmd:. predict double g2, g transition(2)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:estat constancy}, {cmd:estat remaining} and {cmd:estat homtrans} return {cmd:r(results)}
(rows: order, columns LM_chi2, p, LM_F, p, HAC_chi2, p, HAC_F, p, df1, df2, p_WB, p_WCB,
LRT, p_LRT), {cmd:r(wb)}, {cmd:r(wcb)} and {cmd:r(test)}. {cmd:estat serial} returns
{cmd:r(rho)}, {cmd:r(F)}, {cmd:r(df_r)}, {cmd:r(p)} and {cmd:r(results)}. {cmd:estat csd} returns
{cmd:r(CD)}, {cmd:r(p)} and {cmd:r(results)} (CD, p, mean rho, mean |rho|, pairs).


{marker references}{...}
{title:References}

{phang}
Demetrescu, M., J. S. Leppin and S. Reitz. 2021. Homogeneous vs. heterogeneous transition
functions in panel smooth transition regressions. {it:Econometric Reviews} 40: 177-196.
{browse "https://doi.org/10.1080/07474938.2020.1773666":doi:10.1080/07474938.2020.1773666}

{phang}
Eitrheim, {c O/}. and T. Ter{c a:}svirta. 1996. Testing the adequacy of smooth transition
autoregressive models. {it:Journal of Econometrics} 74: 59-75.
{browse "https://doi.org/10.1016/0304-4076(95)01751-8":doi:10.1016/0304-4076(95)01751-8}

{phang}
Omay, T. and E. {c O:}. Kan. 2010. Re-examining the threshold effects in the inflation-growth
nexus with cross-sectionally dependent non-linear panel: evidence from six industrialized
economies. {it:Economic Modelling} 27: 996-1005.
{browse "https://doi.org/10.1016/j.econmod.2010.04.011":doi:10.1016/j.econmod.2010.04.011}

{phang}
Pesaran, M. H. 2015. Testing weak cross-sectional dependence in large panels.
{it:Econometric Reviews} 34: 1089-1117.
{browse "https://doi.org/10.1080/07474938.2014.956623":doi:10.1080/07474938.2014.956623}

{phang}
Wooldridge, J. M. 2002. {it:Econometric Analysis of Cross Section and Panel Data}.
Cambridge, MA: MIT Press.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}
