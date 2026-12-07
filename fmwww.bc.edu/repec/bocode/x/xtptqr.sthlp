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
{viewerjumpto "Syntax" "xtptqr##syntax"}{...}
{viewerjumpto "Description" "xtptqr##description"}{...}
{viewerjumpto "Options" "xtptqr##options"}{...}
{viewerjumpto "Interpreting the output" "xtptqr##output"}{...}
{viewerjumpto "Remarks" "xtptqr##remarks"}{...}
{viewerjumpto "Examples" "xtptqr##examples"}{...}
{viewerjumpto "Stored results" "xtptqr##results"}{...}
{viewerjumpto "References" "xtptqr##references"}{...}
{viewerjumpto "Author" "xtptqr##author"}{...}
{viewerjumpto "Also see" "xtptqr##alsosee"}{...}
{title:Title}

{p2colset 5 15 17 2}{...}
{p2col:{bf:xtptqr} {hline 2}}Multi-kink quantile regression for panel (longitudinal) and
cross-section data: unknown number and location of kinks, unit effects, within-subject
sandwich, quadratic inference function and bootstrap inference{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {bf:overview} {c |} {help xtptqr_methods:methods} {c |} {help xtptqrtest:tests} {c |}
{help xtptqrhp:latent groups} {c |} {help xtptqr_postestimation:postestimation} {c |} {help xtptqrplot:graphs}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtptqr} {depvar} [{indepvars}] {ifin}{cmd:,}
{opth thr:eshold(varname)} [{it:options}]

{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opth thr:eshold(varname)}}kink variable x_it whose slope changes at the kinks{p_end}
{synopt:{opth q:uantiles(numlist)}}quantile levels in (0,1); default {cmd:quantiles(.5)}{p_end}
{synopt:{opt kink:s(#|auto)}}number of kinks; default {cmd:auto} (chosen by {opt select()}){p_end}
{synopt:{opt kmax(#)}}largest number of kinks tried with {cmd:kinks(auto)}; default 3{p_end}
{synopt:{opt sel:ect(rule)}}{cmd:sic} (default), {cmd:backward} or {cmd:forward}{p_end}
{synopt:{opt cn(rule)}}penalty factor C_n of the SIC: {cmd:1} (panel default), {cmd:log} (cross-section default), {cmd:loglog} or a number{p_end}
{synopt:{opt fe(type)}}unit effects: {cmd:none} (default), {cmd:dummies}, {cmd:canay}, {cmd:canaymod}, {cmd:cre}{p_end}
{synopt:{opt est:imator(type)}}{cmd:wi} (working independence, default) or {cmd:qif}{p_end}
{synopt:{opt wcorr(type)}}QIF working correlation: {cmd:cs} (default) or {cmd:ar}{p_end}

{syntab:Algorithm}
{synopt:{opt alg:orithm(type)}}{cmd:brisq} (default), {cmd:profile} or {cmd:grid} (one kink){p_end}
{synopt:{opt rest:arts(#)}}bootstrap restarts of BRISQ; default 20{p_end}
{synopt:{opt aver:age}}average the restarts within {opt eps()} of the minimum (Zhong et al. 2022, Step 5){p_end}
{synopt:{opt eps(#)}}relative tolerance of {opt average}; default 1e-3{p_end}
{synopt:{opt trim(#)}}trimming of the support of x for the kink profiles; default 0.05{p_end}
{synopt:{opt prof:grid(#)}}points of each profile in {cmd:e(profile_}{it:eq}{cmd:)}; default 40{p_end}

{syntab:Inference}
{synopt:{opt vce(type)}}{cmd:general}, {cmd:compound}, {cmd:ar}, {cmd:nid}, {cmd:iid} or {cmd:bootstrap}{p_end}
{synopt:{opt bw(type)}}density bandwidth: {cmd:hs} (Hall-Sheather, default), {cmd:bofinger}, {cmd:chamberlain}{p_end}
{synopt:{opt ci(type)}}kink intervals: {cmd:wald} (default), {cmd:srs} (rank-score inversion), {cmd:boot}{p_end}
{synopt:{opt srs:bw(#)}}bandwidth factor of {cmd:ci(srs)}; default 1{p_end}
{synopt:{opt reps(#)}}bootstrap replications with {cmd:vce(bootstrap)}; default 200{p_end}
{synopt:{opt seed(#)}}random-number seed (restarts and bootstrap){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}

{syntab:Reporting}
{synopt:{opth gen:erate(newvar)}}store the Canay first-step unit effect (with {cmd:fe(canay)} or {cmd:fe(canaymod)}){p_end}
{synopt:{opt nolog}}suppress the progress display{p_end}
{synopt:{opt graph}}draw the {help xtptqrplot} dashboard after estimation{p_end}
{synoptline}
{p 4 6 2}* {opt threshold()} is required.{p_end}
{p 4 6 2}With {cmd:xtset} data the panel variable defines the units (subjects). Without it,
every observation is its own unit and the command fits the cross-section model of
Zhong, Wan and Zhang (2022). Time-series operators are allowed in all variable lists.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptqr} estimates the multi-kink quantile regression

{p 8 8 2}
Q_tau(y_ij | x_ij, z_ij) = a + b_0 x_ij + b_1 (x_ij - t_1)+ + ... + b_K (x_ij - t_K)+ + z_ij'g,

{pstd}
where (u)+ = max(u, 0), the kink locations t_1 < ... < t_K and their number K are unknown
and may differ across quantiles, i indexes units (subjects, firms, countries) and j their
repeated observations. The slope of x is b_0 below t_1, b_0 + b_1 between t_1 and t_2,
and so on; the quantile function is continuous in x. The model and its estimation follow
Zhong, Wan and Zhang (2022) for independent data and Wan, Zhong, Zhang and Zou (2023)
for longitudinal data, where observations of the same unit may be dependent.

{pstd}
What the command adds to the R package {it:MultiKink} (Wan et al.) and to Stata:

{p2colset 8 12 14 2}{...}
{p2col:1.}several quantiles in one call, with stacked {cmd:e(b)} and {cmd:e(V)} by equation;{p_end}
{p2col:2.}three estimation algorithms: BRISQ with bootstrap restarts (Zhong et al. 2022,
Algorithm 1), the profiled Nelder-Mead estimator (Wan et al. 2023) and the exact grid
search for one kink (Li, Wei, Chappell and He 2011);{p_end}
{p2col:3.}three rules for the number of kinks: SIC (Wan et al. 2023, eq. 8), backward
elimination (Zhong et al. 2022, Algorithm 2) and forward addition (Wan et al. 2023, Supp. C.1);{p_end}
{p2col:4.}unit effects: unit dummies (Koenker 2004; Kato, Galvao and Montes-Rojas 2012), the
two-step device of Canay (2011) and correlated random effects (labelled extensions);{p_end}
{p2col:5.}the within-subject sandwich with general, compound-symmetry and AR within-unit
terms, the efficient QIF estimator with induced smoothing, and the cluster bootstrap;{p_end}
{p2col:6.}three intervals for the kinks: Wald, percentile bootstrap and the smoothed
rank-score inversion of Zhong et al. (2022, Algorithm 4);{p_end}
{p2col:7.}tests ({help xtptqrtest}), latent group structure ({help xtptqrhp}), postestimation
({help xtptqr_postestimation}) and graphs ({help xtptqrplot}).{p_end}
{p2colreset}{...}

{pstd}
Linear fixed-effects quantile regression without kinks is already available in Stata
({cmd:qregfe}, {cmd:xtqreg}, {cmd:mmqreg}); {cmd:xtptqr} does not duplicate it.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opth threshold(varname)} is the kink variable x. It enters the model through
b_0 x + sum_k b_k (x - t_k)+ and must not be listed among the {it:indepvars}.

{phang}
{opth quantiles(numlist)} lists the quantile levels. Each is estimated separately, with
its own number and location of kinks; equation names are {cmd:q25}, {cmd:q50}, ...
Cross-quantile covariances are not estimated and are set to zero in {cmd:e(V)}.

{phang}
{opt kinks(#|auto)} fixes the number of kinks ({cmd:kinks(0)} is the linear quantile
regression) or lets {opt select()} choose it from 0 to {opt kmax()}.

{phang}
{opt select(rule)} chooses the number of kinks with {cmd:kinks(auto)}.
{cmd:sic} fits k = 0, ..., kmax and keeps the minimum of
SIC(k) = ln(S_n(k)/n) + (2 + p + 2k) ln(n) C_n /(2n) (Wan et al. 2023, eq. 8; Zhong et al. 2022, eq. 2.5);
{cmd:backward} starts from kmax kinks, removes kinks that leave the support or fall
closer than range(x)/30 to another (Zhong et al. 2022, Algorithm 2) and then drops
one kink at a time while the SIC falls;
{cmd:forward} adds one kink at a time while the SIC falls (Wan et al. 2023, Supp. C.1).

{phang}
{opt cn(rule)} is the factor C_n in the SIC. The default follows each paper: C_n = 1 with
panel data, the SIC of Wan et al. (2023, eq. 8) and the default of the R package
{it:MultiKink}; C_n = ln n with one observation per unit, the choice of Zhong et al.
(2022, Sec. 4), whose simulations found it the most reliable. {cmd:loglog} gives
ln ln n and a positive number sets C_n directly. A larger C_n guards against spurious
kinks in large samples but may miss weak ones.

{phang}
{opt fe(type)} handles unit effects. {cmd:none} is the pooled longitudinal model of
Wan et al. (2023): the dependence within units is handled in the variance, not in the
mean. {cmd:dummies} adds one intercept per unit (Koenker 2004; Kato et al. 2012), which
needs large T. {cmd:canay} subtracts the unit effect of a within (mean) kink regression
before the quantile fit (Canay 2011); {cmd:canaymod} uses that effect as a regressor
instead. {cmd:cre} adds the unit means of x and of the {it:indepvars}
(correlated random effects). The last three are labelled extensions: the kink model with
these devices has no published asymptotic theory. The Canay device assumes that the
unit effects are pure location shifts; its first step uses the same number of kinks as
{opt kinks()}, or the SIC choice of a least-squares kink model with {cmd:kinks(auto)}.

{phang}
{opt estimator(type)}: {cmd:wi} is the working-independence estimator (minimum of the
pooled check loss). {cmd:qif} is the efficient quadratic inference function estimator
of Wan et al. (2023, eq. 7) with induced smoothing, started from the WI fit with the
number of kinks chosen by WI. It needs panel data and {cmd:fe(none)},
{cmd:fe(canay)}, {cmd:fe(canaymod)} or {cmd:fe(cre)}.

{phang}
{opt wcorr(type)} is the basis of the working correlation of the QIF: {cmd:cs}
(exchangeable) or {cmd:ar} (first-order autoregressive).

{dlgtab:Algorithm}

{phang}
{opt algorithm(type)}. {cmd:brisq} iterates the linearized working model of
Zhong et al. (2022, eq. 2.4), updating t_k by phi_k/b_k, with {opt restarts()} bootstrap
restarts (Wood 2001), and polishes the best restart by a Nelder-Mead search of the
profiled check loss (kept only if it lowers S_n). {cmd:profile} minimizes the profiled
check loss by Nelder-Mead from equally spaced quantile starts (Wan et al. 2023).
{cmd:grid} searches every distinct x between the trimming quantiles, for one kink
(Li et al. 2011).

{phang}
{opt restarts(#)}, {opt average} and {opt eps(#)}: BRISQ restarts on bootstrap samples
(whole units with panel data); with {opt average} the reported kinks are the mean of the
restarts whose S_n is within the relative tolerance {opt eps()} of the minimum
(Zhong et al. 2022, Algorithm 1, Step 5). Without {opt average} the best restart is
reported, as in the R package.

{phang}
{opt trim(#)} and {opt profgrid(#)} control the stored profiles of the check loss
against each kink (used by {cmd:xtptqrplot profile}).

{dlgtab:Inference}

{phang}
{opt vce(type)}. For panels the default {cmd:general} is the within-subject sandwich
H^-1 Sigma H^-1/n of Wan et al. (2023, Theorem 3.1) with the general estimator of the
within-unit term; {cmd:compound} assumes a common within-unit dependence of the
residual signs and {cmd:ar} one that depends on the lag only. For one observation per
unit the default {cmd:nid} is the Hendricks-Koenker sandwich of Zhong et al. (2022) and
{cmd:iid} the sparsity form. {cmd:bootstrap} resamples whole units (observations with
cross-sections), re-estimates the kinks in every replication from the full-sample
estimates, and uses the variance of the draws.

{phang}
{opt bw(type)} is the bandwidth h of the density estimate f_ij = 2h/(Q_(tau+h) - Q_(tau-h)),
obtained from kink fits at tau +/- h (Hendricks and Koenker 1992).

{phang}
{opt ci(type)} chooses the intervals reported for the kinks: {cmd:wald}
(t_k +/- z se), {cmd:boot} (percentile bootstrap, needs {cmd:vce(bootstrap)}) or
{cmd:srs}, the inversion of the smoothed rank-score test of Zhong et al. (2022,
Algorithm 4), which need not be symmetric. {opt srsbw(#)} scales its smoothing
bandwidth h = srsbw sd(x)/sqrt(n).

{dlgtab:Reporting}

{phang}
{opth generate(newvar)} stores the Canay first-step unit effect alpha_i.

{phang}
{opt graph} draws {cmd:xtptqrplot all}.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The header gives the sample, the unit-effect device, the algorithm, the rule for the
number of kinks, the variance and the interval type. One table follows per quantile:

{p2colset 8 26 28 2}{...}
{p2col:{it:tau = ...}}K is the number of kinks; S_n the check loss sum_ij rho_tau(e_ij); SIC the criterion at K{p_end}
{p2col:{it:Kink locations}}t_k with its standard error; the interval columns show the interval requested by {opt ci()}; the z test is against 0 and is rarely of interest{p_end}
{p2col:{it:Slope parameters}}b_0 (row named after x) and the slope changes b_k (rows (x-tk)+){p_end}
{p2col:{it:Regime slopes}}b_0 + ... + b_k, the slope of the quantile in each regime, with delta-method standard errors{p_end}
{p2col:{it:Other covariates}}the {it:indepvars}, the CRE means m_*, the Canay effect {cmd:ahat} and the constant{p_end}
{p2colreset}{...}

{pstd}
A kink is economically relevant when the adjacent regime slopes differ; test this with
{cmd:test [q50]dslope1 = 0} or, for no kink at all, with {help xtptqrtest:xtptqrtest kink},
whose bootstrap accounts for the kink being unidentified under the null.


{marker remarks}{...}
{title:Remarks}

{pstd}
{it:Number of kinks.} With {cmd:kinks(auto)} the SIC is evaluated at the best fit for
every k; {cmd:estat ic} shows the table, and {help xtptqrtest:xtptqrtest kink} tests
K = 0 against K > 0 directly. When the SIC and the test disagree, report both and the
sensitivity of the conclusions to {opt cn()}.

{pstd}
{it:Starting values and local minima.} The check loss is not convex in t. BRISQ with
restarts and the final polish make the result robust; a different {opt seed()} or more
{opt restarts()} should not change S_n. {cmd:xtptqrplot restarts} and
{cmd:xtptqrplot profile} show the objective.

{pstd}
{it:Kink intervals.} Wald intervals for t can undercover when the slope change is small
or N is small (Wan et al. 2023, Supplement); {cmd:ci(srs)} and {cmd:ci(boot)} are
the alternatives.

{pstd}
{it:Unit effects.} The panel model of Wan et al. (2023) has no unit effects in the mean:
correlation within units is in the variance. If unit effects are correlated with x,
use {cmd:fe(cre)}, {cmd:fe(canay)} (location-shift effects) or {cmd:fe(dummies)}
(large T); with T small the dummy estimator is biased (Galvao, Gu and Volgushev 2020).

{pstd}
{it:Heterogeneous kinks across units.} When units have different kinks or slopes,
use {help xtptqrhp}, which recovers latent groups of units.


{marker examples}{...}
{title:Examples}

{pstd}Simulated panel with two kinks at 4 and 7 and unit effects{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 12345}{p_end}
{phang2}{cmd:. set obs 600}{p_end}
{phang2}{cmd:. gen id = ceil(_n/12)}{p_end}
{phang2}{cmd:. bysort id: gen t = _n}{p_end}
{phang2}{cmd:. gen a = rnormal() if t == 1}{p_end}
{phang2}{cmd:. bysort id (t): replace a = a[1]}{p_end}
{phang2}{cmd:. gen x = runiform()*10}{p_end}
{phang2}{cmd:. gen z = rnormal()}{p_end}
{phang2}{cmd:. gen y = 1 + a + 0.5*x + 1.5*max(x-4,0) - 2*max(x-7,0) + 0.3*z + rt(3)}{p_end}
{phang2}{cmd:. xtset id t}{p_end}

{pstd}Number of kinks by SIC at three quantiles{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) quantiles(.25 .5 .75) seed(1)}{p_end}
{phang2}{cmd:. estat ic}{p_end}
{phang2}{cmd:. xtptqrplot all}{p_end}

{pstd}Two kinks, compound-symmetry sandwich, rank-score intervals{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) kinks(2) vce(compound) ci(srs) seed(1)}{p_end}

{pstd}Efficient QIF estimator{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) kinks(2) estimator(qif) wcorr(ar) seed(1)}{p_end}

{pstd}Unit effects by Canay's device and by correlated random effects{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) kinks(2) fe(canay) generate(alpha) seed(1)}{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) kinks(2) fe(cre) seed(1)}{p_end}

{pstd}Cluster bootstrap with percentile intervals{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) kinks(2) vce(bootstrap) reps(200) ci(boot) seed(1)}{p_end}

{pstd}Cross-section (one kink, exact grid search){p_end}
{phang2}{cmd:. xtset, clear}{p_end}
{phang2}{cmd:. xtptqr y z, threshold(x) kinks(1) algorithm(grid)}{p_end}

{pstd}A complete worked example is in {cmd:xtptqr_example.do} ({cmd:net get xtptqr}).{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtptqr} stores the following in {cmd:e()} ({it:eq} is {cmd:q25}, {cmd:q50}, ...):

{synoptset 24 tabbed}{...}
{p2col 5 24 28 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of units{p_end}
{synopt:{cmd:e(n_q)}}number of quantiles{p_end}
{synopt:{cmd:e(Kmax)}}largest number of kinks across quantiles{p_end}
{synopt:{cmd:e(kmax)}}{opt kmax()}{p_end}
{synopt:{cmd:e(cn)}}value of C_n{p_end}
{synopt:{cmd:e(restarts)}}BRISQ restarts{p_end}
{synopt:{cmd:e(eps)}}{opt eps()}{p_end}
{synopt:{cmd:e(trim)}}{opt trim()}{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{synopt:{cmd:e(panel)}}1 if units have repeated observations{p_end}
{synopt:{cmd:e(reps)}}bootstrap replications ({cmd:vce(bootstrap)}){p_end}
{synopt:{cmd:e(K_mean)}}kinks of the Canay first-step mean model{p_end}
{synopt:{cmd:e(srsbw)}}{opt srsbw()}{p_end}

{p2col 5 24 28 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtptqr}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(depvar)}}dependent variable{p_end}
{synopt:{cmd:e(threshold)}}kink variable{p_end}
{synopt:{cmd:e(indepvars)}}other covariates{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}}panel and time variables{p_end}
{synopt:{cmd:e(eqnames)}}equation names{p_end}
{synopt:{cmd:e(quantiles)}}quantile levels{p_end}
{synopt:{cmd:e(kspec)}}{opt kinks()}{p_end}
{synopt:{cmd:e(select)}, {cmd:e(cnrule)}}selection rule and C_n rule{p_end}
{synopt:{cmd:e(fe)}}unit-effect device{p_end}
{synopt:{cmd:e(estimator)}, {cmd:e(wcorr)}}estimator and QIF basis{p_end}
{synopt:{cmd:e(algorithm)}, {cmd:e(average)}}algorithm; {cmd:average} or {cmd:best}{p_end}
{synopt:{cmd:e(vce)}, {cmd:e(vcetype)}}variance type{p_end}
{synopt:{cmd:e(bw)}}bandwidth rule{p_end}
{synopt:{cmd:e(ci)}}interval type for the kinks{p_end}
{synopt:{cmd:e(seed)}}seed{p_end}
{synopt:{cmd:e(predict)}, {cmd:e(estat_cmd)}}{cmd:xtptqr_p}, {cmd:xtptqr_estat}{p_end}

{p2col 5 24 28 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficients (kinks included, named {cmd:kink1}, ...) and variance{p_end}
{synopt:{cmd:e(kinks)}, {cmd:e(kinks_se)}}kinks and standard errors, one row per quantile{p_end}
{synopt:{cmd:e(K)}}number of kinks per quantile{p_end}
{synopt:{cmd:e(stats)}}tau, K, S_n, SIC, bandwidth, sparsity, convergence per quantile{p_end}
{synopt:{cmd:e(ic_}{it:eq}{cmd:)}}k, S_n(k)/n, SIC(k), convergence{p_end}
{synopt:{cmd:e(slopes_}{it:eq}{cmd:)}}regime slopes and standard errors{p_end}
{synopt:{cmd:e(kci_}{it:eq}{cmd:)}}kink intervals (lower, upper){p_end}
{synopt:{cmd:e(profile_}{it:eq}{cmd:)}}profiled check loss: kink, t, S_n/n{p_end}
{synopt:{cmd:e(restarts_}{it:eq}{cmd:)}}kinks and S_n of every BRISQ restart{p_end}
{synopt:{cmd:e(boot_}{it:eq}{cmd:)}}bootstrap draws ({cmd:vce(bootstrap)}){p_end}
{synopt:{cmd:e(kinks_mean)}}kinks of the Canay first-step mean model{p_end}
{synopt:{cmd:e(ahat)}}unit identifier and Canay unit effect{p_end}

{p2col 5 24 28 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker references}{...}
{title:References}

{phang}
Canay, I. A. 2011. A simple approach to quantile regression for panel data.
{it:Econometrics Journal} 14: 368-386.
{browse "https://doi.org/10.1111/j.1368-423X.2011.00349.x":doi:10.1111/j.1368-423X.2011.00349.x}

{phang}
Galvao, A. F., J. Gu, and S. Volgushev. 2020. On the unbiased asymptotic normality of
quantile regression with fixed effects. {it:Journal of Econometrics} 218: 178-215.
{browse "https://doi.org/10.1016/j.jeconom.2019.12.017":doi:10.1016/j.jeconom.2019.12.017}

{phang}
Hendricks, W., and R. Koenker. 1992. Hierarchical spline models for conditional
quantiles and the demand for electricity. {it:Journal of the American Statistical Association} 87: 58-68.
{browse "https://doi.org/10.1080/01621459.1992.10475175":doi:10.1080/01621459.1992.10475175}

{phang}
Kato, K., A. F. Galvao, and G. V. Montes-Rojas. 2012. Asymptotics for panel quantile
regression models with individual effects. {it:Journal of Econometrics} 170: 76-91.
{browse "https://doi.org/10.1016/j.jeconom.2012.02.007":doi:10.1016/j.jeconom.2012.02.007}

{phang}
Koenker, R. 2004. Quantile regression for longitudinal data.
{it:Journal of Multivariate Analysis} 91: 74-89.
{browse "https://doi.org/10.1016/j.jmva.2004.05.006":doi:10.1016/j.jmva.2004.05.006}

{phang}
Li, C., Y. Wei, R. Chappell, and X. He. 2011. Bent line quantile regression with
application to an allometric study of land mammals' speed and mass.
{it:Biometrics} 67: 242-249.
{browse "https://doi.org/10.1111/j.1541-0420.2010.01436.x":doi:10.1111/j.1541-0420.2010.01436.x}

{phang}
Wan, C., W. Zhong, W. Zhang, and C. Zou. 2023. Multikink quantile regression for
longitudinal data with application to progesterone data analysis. {it:Biometrics} 79: 747-760.
{browse "https://doi.org/10.1111/biom.13667":doi:10.1111/biom.13667}

{phang}
Wood, S. N. 2001. Minimizing model fitting objectives that contain spurious local minima
by bootstrap restarting. {it:Biometrics} 57: 240-244.
{browse "https://doi.org/10.1111/j.0006-341X.2001.00240.x":doi:10.1111/j.0006-341X.2001.00240.x}

{phang}
Zhong, W., C. Wan, and W. Zhang. 2022. Estimation and inference for multi-kink quantile
regression. {it:Journal of Business and Economic Statistics} 40: 1123-1139.
{browse "https://doi.org/10.1080/07350015.2021.1901720":doi:10.1080/07350015.2021.1901720}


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
Related: {help qreg}, {help xtset}; {cmd:qregfe}, {cmd:xtqreg}, {cmd:mmqreg} (if installed)
{p_end}
