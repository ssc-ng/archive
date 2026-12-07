{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptqr (overview)" "help xtptqr"}{...}
{vieweralsosee "xtptqr methods" "help xtptqr_methods"}{...}
{vieweralsosee "xtptqrtest (kink and threshold tests)" "help xtptqrtest"}{...}
{vieweralsosee "xtptqrhp (latent groups)" "help xtptqrhp"}{...}
{vieweralsosee "xtptqr postestimation" "help xtptqr_postestimation"}{...}
{vieweralsosee "xtptqrplot (graphs)" "help xtptqrplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] qreg" "help qreg"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{viewerjumpto "Syntax" "xtptqrtest##syntax"}{...}
{viewerjumpto "Description" "xtptqrtest##description"}{...}
{viewerjumpto "Options" "xtptqrtest##options"}{...}
{viewerjumpto "Interpreting the output" "xtptqrtest##output"}{...}
{viewerjumpto "Remarks" "xtptqrtest##remarks"}{...}
{viewerjumpto "Examples" "xtptqrtest##examples"}{...}
{viewerjumpto "Stored results" "xtptqrtest##results"}{...}
{viewerjumpto "References" "xtptqrtest##references"}{...}
{viewerjumpto "Author" "xtptqrtest##author"}{...}
{viewerjumpto "Also see" "xtptqrtest##alsosee"}{...}
{title:Title}

{p2colset 5 19 21 2}{...}
{p2col:{bf:xtptqrtest} {hline 2}}Tests for kink and threshold effects in panel and
cross-section quantile regression: sup-score kink test, CUSUM and sup-Wald threshold
tests, and a test of a common kink across quantiles{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptqr:overview} {c |} {help xtptqr_methods:methods} {c |} {bf:tests} {c |}
{help xtptqrhp:latent groups} {c |} {help xtptqr_postestimation:postestimation} {c |} {help xtptqrplot:graphs}
{p_end}


{marker syntax}{...}
{title:Syntax}

{pstd}
Kink test (H0: no kink)

{p 8 15 2}
{cmd:xtptqrtest kink} {depvar} [{indepvars}] {ifin}{cmd:,}
{opth thr:eshold(varname)} [{it:options}]

{pstd}
Threshold (jump) test (H0: no change in the coefficients at any value of the threshold variable)

{p 8 15 2}
{cmd:xtptqrtest jump} {depvar} [{indepvars}] {ifin}{cmd:,}
{opth thr:eshold(varname)} [{opt met:hod(cusum|supwald)} {opth reg:ime(varlist)} {it:options}]

{pstd}
Common kink across quantiles (H0: the kink location is the same at every quantile)

{p 8 15 2}
{cmd:xtptqrtest common} {depvar} [{indepvars}] {ifin}{cmd:,}
{opth thr:eshold(varname)} {opth q:uantiles(numlist)} [{it:options}]

{pstd}
After {helpb xtptqr}, the model can be reused by omitting the variables:

{p 8 15 2}
{cmd:xtptqrtest} {cmd:kink}|{cmd:jump}|{cmd:common} [{cmd:,} {it:options}]

{pstd}
The reused model takes {it:depvar}, {it:indepvars}, the sample, {opt threshold()},
{opt fe()} and {opt quantiles()} from {cmd:e()}; options typed after the comma are added
(a typed {opt quantiles()} replaces the stored one).

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opth thr:eshold(varname)}}the kink (threshold) variable x or q{p_end}
{synopt:{opth q:uantiles(numlist)}}quantiles tested; default {cmd:quantiles(0.5)}{p_end}
{synopt:{opt fe(type)}}unit effects: {cmd:none} (default), {cmd:dummies}, {cmd:canay},
{cmd:canaymod} or {cmd:cre}; as in {helpb xtptqr##options:xtptqr}{p_end}
{synopt:{opt met:hod(name)}}{cmd:jump} only: {cmd:cusum} (default) or {cmd:supwald}{p_end}
{synopt:{opth reg:ime(varlist)}}{cmd:jump} only: the regressors whose coefficients may change; default all{p_end}

{syntab:Grid}
{synopt:{opt np:oints(#)}}grid points: 100 for {cmd:kink} and {cmd:cusum}, 9 for
{cmd:supwald}, 50 for {cmd:common}{p_end}
{synopt:{opt trim(#)}}grid between the {it:#} and 1-{it:#} quantiles of the threshold variable; default 0.10{p_end}

{syntab:Inference}
{synopt:{opt reps(#)}}bootstrap or simulation draws; default 500 (199 for {cmd:common}); at least 20{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt mult:iplier(type)}}{cmd:kink} and {cmd:cusum}: {cmd:sim}, {cmd:unit} or {cmd:obs};
default {cmd:unit} with panels, {cmd:sim} otherwise{p_end}
{synopt:{opt den:sity(type)}}density weights: {cmd:hk} (Hendricks-Koenker, default for
{cmd:kink}), {cmd:gauss} (kernel, default for {cmd:cusum}), {cmd:powell} or {cmd:iid}{p_end}
{synopt:{opt bw(type)}}bandwidth rule: {cmd:hs} (Hall-Sheather, default), {cmd:bofinger} or {cmd:chamberlain}{p_end}
{synopt:{opt lr:type(type)}}{cmd:common} only: {cmd:profile} (default) or {cmd:fixed}{p_end}

{syntab:Reporting and graphs}
{synopt:{opt l:evel(#)}}confidence level for the graph; default {cmd:level(95)}{p_end}
{synopt:{opt nolog}}suppress the progress dots{p_end}
{synopt:{opt graph}}draw the test graph with {helpb xtptqrplot:xtptqrplot test}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph (.png, .pdf, .eps, .svg){p_end}
{synoptline}
{p 4 6 2}* {opt threshold()} is required unless the model is reused from {helpb xtptqr}.{p_end}
{p 4 6 2}With {opt fe()} other than {cmd:none} the data must be {helpb xtset}.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptqrtest} gathers the tests that decide whether a quantile regression needs a kink
or a threshold, and whether a kink is the same across quantiles. All statistics are
suprema over an unknown location, so they have no standard distribution: the p-values
and critical values come from a multiplier bootstrap, a simulation or a random-weighting
bootstrap, as in each paper.

{p2colset 5 14 16 2}{...}
{p2col:{cmd:kink}}sup-score test of H0: no kink in x (continuous change in slope),
against one or more kinks (Zhong, Wan and Zhang 2022, Sec. 3; Wan, Zhong, Zhang and Zou
2023, eqs. 15-16 and Algorithm 1, for longitudinal data). With several quantiles the
joint statistic is the maximum over quantiles (Zhang, Xie and Xiao 2025, Sec. 3.2).
Run it before {helpb xtptqr}: with no kink the multi-kink model is not identified.{p_end}
{p2col:{cmd:jump}}tests a discontinuous threshold in the coefficients:
{cmd:method(cusum)}, the CUSUM sup-score test of Zhang, Wang and Zhu (2014); or
{cmd:method(supwald)}, the sup-Wald test over (tau, gamma) of Galvao, Kato,
Montes-Rojas and Olmo (2014), uniform over the quantiles tested.{p_end}
{p2col:{cmd:common}}LR-type test that the kink location is common to all the quantiles
in {opt quantiles()} (Zhang, Xie and Xiao 2025, Sec. 3.3), one kink per quantile.{p_end}
{p2colreset}{...}

{pstd}
The equations and the bootstrap of every test are in
{help xtptqr_methods##tests:xtptqr methods, section 7}.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opth threshold(varname)} is the variable x in which the kink, or q in which the
threshold, is sought. For {cmd:kink} and {cmd:common} it must not be listed among the
{it:indepvars}. For {cmd:jump} it may also be a regressor.

{phang}
{opth quantiles(numlist)} lists the quantile levels in (0,1). With several levels
{cmd:kink} and {cmd:jump} report each level and a joint test; {cmd:common} needs at
least two.

{phang}
{opt fe(type)} handles unit effects as in {helpb xtptqr##options:xtptqr}: {cmd:dummies}
(Koenker 2004; Kato, Galvao and Montes-Rojas 2012), {cmd:canay} (Canay 2011, the
first-step effect subtracted from y), {cmd:canaymod} (the effect added as a regressor),
{cmd:cre} (unit means of the regressors, Abrevaya and Dahl 2008). {cmd:supwald} and
{cmd:common} do not support {cmd:dummies}. Units with one observation are dropped.

{phang}
{opt method(cusum|supwald)} selects the threshold test of {cmd:xtptqrtest jump}.
{cmd:wald} and {cmd:galvao} are synonyms of {cmd:supwald}.

{phang}
{opth regime(varlist)} gives the regressors Z whose coefficients may change at the
threshold, i.e. the alternative is Q(y|X) = X'b + Z'd I(q <= gamma). The default is all
regressors, the constant included. With {cmd:fe(dummies)} the CUSUM test needs
{opt regime()} or {it:indepvars}, since the constant is absorbed.

{dlgtab:Grid}

{phang}
{opt npoints(#)} sets the number of grid points for the location; at least 3. The grid
is equally spaced in the quantiles of the threshold variable, between {opt trim()} and
1-{opt trim()}.

{phang}
{opt trim(#)}, 0 < # < 0.5, trims the tails of the threshold variable; default 0.10, as
in Zhong et al. (2022) and Galvao et al. (2014).

{dlgtab:Inference}

{phang}
{opt reps(#)} sets the number of bootstrap or simulation draws. The p-value is the share
of draws at or above the statistic. Use 500 or more for a final result.

{phang}
{opt seed(#)} sets the seed, so that results can be reproduced.

{phang}
{opt multiplier(type)} chooses the multiplier bootstrap of {cmd:kink} and {cmd:cusum}.
{cmd:sim}: Rademacher weights times psi(e* - Phi^-1(tau)) with e* simulated N(0,1)
(Zhong et al. 2022), valid with independent observations. {cmd:unit}: one N(0,1) weight
per unit times psi(residual) (Wan et al. 2023, eq. 22), which keeps any dependence
within a unit; the default with panels. {cmd:obs}: one N(0,1) weight per observation
(Zhang, Xie and Xiao 2025, Algorithm 1).

{phang}
{opt density(type)} chooses the density weights that project the score process off the
null model: {cmd:hk}, the Hendricks-Koenker difference quotient; {cmd:gauss}, a Gaussian
kernel with Silverman bandwidth (Zhang, Wang and Zhu 2014); {cmd:powell}, the Powell
uniform kernel; {cmd:iid}, a common density. {cmd:nid} is a synonym of {cmd:hk} and
{cmd:kernel} of {cmd:gauss}.

{phang}
{opt bw(type)} chooses the bandwidth rule for {cmd:hk} and {cmd:powell}:
Hall-Sheather (default), Bofinger or Chamberlain.

{phang}
{opt lrtype(type)}, {cmd:common} only. {cmd:profile} (default) re-estimates the slope
coefficients at the common kink, which matches the restricted estimator of Zhang, Xie
and Xiao (2025, eq. 3.1); {cmd:fixed} keeps the unrestricted coefficients in both terms,
as the statistic is printed in the paper. See
{help xtptqr_methods##tests:methods, section 7}.

{dlgtab:Reporting and graphs}

{phang}
{opt nolog} suppresses the progress display.

{phang}
{opt graph} draws the test graph: the score process |R_n(t)| with its bootstrap critical
value ({cmd:kink}, {cmd:cusum}), the Wald surface over gamma for every quantile
({cmd:supwald}), or the profiled objective of every quantile with the common kink
({cmd:common}), next to the bootstrap distribution of the statistic. {opt name()} and
{opt export()} are passed to {helpb xtptqrplot}. The same graph can be drawn later with
{cmd:xtptqrplot test} while {cmd:r()} is unchanged.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The header gives the hypothesis, the sample, the treatment of unit effects, the number
of draws, the grid, the density weights and the multipliers.

{pstd}
{bf:kink, jump.} One row per quantile: {cmd:T_n} (or {cmd:sup-Wald}) and its p-value,
with stars at 10%, 5% and 1%. With several quantiles the {cmd:joint} row tests all of
them at once: it is the maximum (sup) over quantiles, and its bootstrap uses the same
draws at every quantile, so it controls the size jointly. The last line gives the 10%,
5% and 1% critical values of the joint (or single) statistic. A rejection of the kink
test means that a linear quantile regression is rejected in favour of at least one kink;
the number and location of the kinks are then estimated by {helpb xtptqr}.

{pstd}
{bf:common.} One row per quantile: the unrestricted kink gamma(tau), the check loss
M at gamma(tau) and at the common kink. {cmd:LR_n} is the sum over quantiles of the
increase in the loss when the kink is forced to be common. A small p-value rejects a
common kink: the location of the kink then depends on the quantile.

{pstd}
With panels the simulation of {cmd:supwald} assumes independent observations
(Galvao et al. 2014, Remark 1), and a note says so.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Which test.} Use {cmd:kink} when the relation is continuous but its slope may
change, {cmd:jump} when the conditional quantile may jump at the threshold. The kink test
has power against kinks; the CUSUM and sup-Wald tests have power against any change in
the coefficients, jumps included. A kink test that rejects is the usual first step
before {cmd:xtptqr}; {cmd:common} is a post-test once kinks are found at several
quantiles.

{pstd}
{bf:Panels.} With longitudinal data keep {cmd:multiplier(unit)} (the default): it is the
bootstrap of Wan et al. (2023), robust to any correlation within a unit. {cmd:sim}
assumes independent observations and can over-reject with serial correlation.

{pstd}
{bf:Unit effects.} {cmd:fe(canay)} and {cmd:fe(cre)} are the fastest; {cmd:fe(dummies)}
is consistent only when T is large relative to N (Kato, Galvao and Montes-Rojas 2012).
The asymptotic theory of the tests is derived for the pooled model; with unit effects the
first step is treated as known, as in Canay (2011).

{pstd}
{bf:Draws.} p-values near 0.05 need several hundred draws; the bootstrap standard error
of a p-value p is about sqrt(p(1-p)/reps).


{marker examples}{...}
{title:Examples}

{pstd}Simulated panel with two kinks{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 12}{p_end}
{phang2}{cmd:. set obs 100}{p_end}
{phang2}{cmd:. gen id = _n}{p_end}
{phang2}{cmd:. gen a = rnormal()}{p_end}
{phang2}{cmd:. expand 8}{p_end}
{phang2}{cmd:. bysort id: gen t = _n}{p_end}
{phang2}{cmd:. xtset id t}{p_end}
{phang2}{cmd:. gen x = runiform()*10}{p_end}
{phang2}{cmd:. gen z = rnormal()}{p_end}
{phang2}{cmd:. gen y = 1 + 0.5*x + 2*max(x-4,0) - 2.5*max(x-6,0) + 0.5*z + a + rnormal()}{p_end}

{pstd}Kink test at three quantiles, with the Canay effects and a graph{p_end}
{phang2}{cmd:. xtptqrtest kink y z, threshold(x) quantiles(.25 .5 .75) fe(canay) reps(500) seed(1) graph}{p_end}

{pstd}Threshold tests{p_end}
{phang2}{cmd:. xtptqrtest jump y z, threshold(x) method(cusum) reps(500) seed(1)}{p_end}
{phang2}{cmd:. xtptqrtest jump y z, threshold(x) method(supwald) quantiles(.25 .5 .75) reps(500) seed(1)}{p_end}

{pstd}After estimation: reuse the model of {cmd:xtptqr}{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) quantiles(.25 .5 .75) fe(canay) seed(1)}{p_end}
{phang2}{cmd:. xtptqrtest kink, reps(500) seed(1)}{p_end}
{phang2}{cmd:. xtptqrtest common, reps(199) seed(1) graph}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptqrtest} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of observations{p_end}
{synopt:{cmd:r(N_g)}}number of units{p_end}
{synopt:{cmd:r(reps)}}number of draws{p_end}
{synopt:{cmd:r(stat)}}test statistic (joint statistic with several quantiles){p_end}
{synopt:{cmd:r(p)}}p-value of {cmd:r(stat)}{p_end}
{synopt:{cmd:r(cv90)}, {cmd:r(cv95)}, {cmd:r(cv99)}}bootstrap critical values at 10%, 5%, 1%{p_end}
{synopt:{cmd:r(gamma)}}{cmd:common}: common kink estimate{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(cmd)}}{cmd:xtptqrtest}{p_end}
{synopt:{cmd:r(test)}}{cmd:kink}, {cmd:cusum}, {cmd:supwald} or {cmd:common}{p_end}
{synopt:{cmd:r(threshold)}}threshold variable{p_end}
{synopt:{cmd:r(quantiles)}}quantiles tested{p_end}
{synopt:{cmd:r(fe)}}unit-effect treatment{p_end}
{synopt:{cmd:r(density)}}density weights{p_end}
{synopt:{cmd:r(multiplier)}}multiplier type{p_end}
{synopt:{cmd:r(lrtype)}}{cmd:common}: {cmd:profile} or {cmd:fixed}{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(stats)}}{cmd:kink}, {cmd:jump}: tau, statistic, p-value per quantile{p_end}
{synopt:{cmd:r(est)}}{cmd:common}: tau, gamma(tau), loss at gamma(tau), loss at the common kink{p_end}
{synopt:{cmd:r(process)}}{cmd:kink}, {cmd:cusum}: grid point and |R_n| for every quantile{p_end}
{synopt:{cmd:r(wald)}}{cmd:supwald}: tau, gamma, Wald statistic over the grid{p_end}
{synopt:{cmd:r(profile)}}{cmd:common}: grid point and loss for every quantile{p_end}
{synopt:{cmd:r(boot)}}bootstrap draws of the statistics (last column: joint){p_end}


{marker references}{...}
{title:References}

{phang}
Canay, I. A. 2011. A simple approach to quantile regression for panel data.
{it:Econometrics Journal} 14: 368-386.
{browse "https://doi.org/10.1111/j.1368-423X.2011.00349.x":doi:10.1111/j.1368-423X.2011.00349.x}

{phang}
Galvao, A. F., K. Kato, G. Montes-Rojas, and J. Olmo. 2014. Testing linearity against
threshold effects: uniform inference in quantile regression.
{it:Annals of the Institute of Statistical Mathematics} 66: 413-439.
{browse "https://doi.org/10.1007/s10463-013-0418-9":doi:10.1007/s10463-013-0418-9}

{phang}
Kato, K., A. F. Galvao, and G. V. Montes-Rojas. 2012. Asymptotics for panel quantile
regression models with individual effects. {it:Journal of Econometrics} 170: 76-91.
{browse "https://doi.org/10.1016/j.jeconom.2012.02.007":doi:10.1016/j.jeconom.2012.02.007}

{phang}
Koenker, R. 2004. Quantile regression for longitudinal data.
{it:Journal of Multivariate Analysis} 91: 74-89.
{browse "https://doi.org/10.1016/j.jmva.2004.05.006":doi:10.1016/j.jmva.2004.05.006}

{phang}
Wan, C., W. Zhong, W. Zhang, and C. Zou. 2023. Multikink quantile regression for
longitudinal data with application to progesterone data analysis. {it:Biometrics} 79: 747-760.
{browse "https://doi.org/10.1111/biom.13667":doi:10.1111/biom.13667}

{phang}
Zhang, F., X. Xie, and Z. Xiao. 2025. Time series quantile regression kink with an
unknown threshold. {it:Econometric Reviews} 44: 1275-1320.
{browse "https://doi.org/10.1080/07474938.2025.2504110":doi:10.1080/07474938.2025.2504110}

{phang}
Zhang, L., H. J. Wang, and Z. Zhu. 2014. Testing for change points due to a covariate
threshold in quantile regression. {it:Statistica Sinica} 24: 1859-1877.
{browse "https://doi.org/10.5705/ss.2012.322":doi:10.5705/ss.2012.322}

{phang}
Zhong, W., C. Wan, and W. Zhang. 2022. Estimation and inference for multi-kink quantile
regression. {it:Journal of Business and Economic Statistics} 40: 1123-1139.
{browse "https://doi.org/10.1080/07350015.2021.1901720":doi:10.1080/07350015.2021.1901720}

{pstd}
Further references: {help xtptqr_methods##references:xtptqr methods}.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}
xtptqr pages: {help xtptqr:overview}, {help xtptqr_methods:methods (equations, step map, validation)},
{help xtptqrtest:xtptqrtest (kink and threshold tests)}, {help xtptqrhp:xtptqrhp (latent groups)},
{help xtptqr_postestimation:postestimation (estat, predict)}, {help xtptqrplot:xtptqrplot (graphs)}
{p_end}
{psee}
Related: {help qreg}, {help xtset}
{p_end}
