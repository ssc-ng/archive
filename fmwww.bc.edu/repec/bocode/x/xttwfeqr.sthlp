{smcl}
{* *! version 1.0.0  01dec2026}{...}
{vieweralsosee "xttwfeqr methods" "help xttwfeqr_methods"}{...}
{vieweralsosee "xttwfeqrplot" "help xttwfeqrplot"}{...}
{vieweralsosee "[R] qreg" "help qreg"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{viewerjumpto "Syntax" "xttwfeqr##syntax"}{...}
{viewerjumpto "Description" "xttwfeqr##description"}{...}
{viewerjumpto "Options" "xttwfeqr##options"}{...}
{viewerjumpto "Interpreting the output" "xttwfeqr##output"}{...}
{viewerjumpto "Remarks" "xttwfeqr##remarks"}{...}
{viewerjumpto "Examples" "xttwfeqr##examples"}{...}
{viewerjumpto "Stored results" "xttwfeqr##results"}{...}
{viewerjumpto "References" "xttwfeqr##references"}{...}
{viewerjumpto "Author" "xttwfeqr##author"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{bf:xttwfeqr} {hline 2}}Two-way fixed-effects panel quantile regression with
analytic and split-panel jackknife bias correction{p_end}
{p2colreset}{...}

{pstd}
See also: {help xttwfeqr_methods:xttwfeqr methods} (equations and step-by-step map to the
paper) and {help xttwfeqrplot:xttwfeqrplot} (graphs).


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xttwfeqr} {depvar} {indepvars} {ifin} [{cmd:,} {it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opth q:uantile(numlist)}}quantile levels in (0,1) or (0,100); default {cmd:quantile(50)}{p_end}
{synopt:{opt eff:ects(type)}}{cmd:twoway} (default; individual + time effects) or {cmd:individual}{p_end}
{synopt:{opt est:imator(name)}}estimator posted in {cmd:e(b)}: {cmd:abc} (default), {cmd:spj} or {cmd:fe}{p_end}

{syntab:Split-panel jackknife}
{synopt:{opt ts:plit(#)}}number of periods T1 in the first time half; default floor(T/2){p_end}
{synopt:{opt split:s(#)}}number of random individual splits averaged; default {cmd:1} (the paper){p_end}
{synopt:{opt seed(#)}}random-number seed for the individual split{p_end}
{synopt:{opt spjv:ce(type)}}variance of SPJ: {cmd:vj} (Theorem 4; two-way default) or {cmd:omega}{p_end}

{syntab:Bias and variance estimation}
{synopt:{opt hsc:ale(#)}}multiplier of the fraction pi_a = T^(-1/5); default {cmd:1}{p_end}
{synopt:{opt gsc:ale(#)}}multiplier of the fraction pi_c = T^(-1/7); default {cmd:1}{p_end}
{synopt:{opt bw:idth(type)}}{cmd:nn} nearest-neighbour bandwidths (default) or {cmd:common}{p_end}
{synopt:{opt bw(#)}}common bandwidth for {cmd:bwidth(common)}; default min(N,T)^(-1/12){p_end}
{synopt:{opt vce(type)}}{cmd:iid} (default, eq. 15) or {cmd:cluster} (by individual){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}

{syntab:Computation and output}
{synopt:{opt tol:erance(#)}}relative duality-gap tolerance of the interior point; default {cmd:1e-8}{p_end}
{synopt:{opt max:iter(#)}}maximum interior-point iterations; default {cmd:200}{p_end}
{synopt:{opt gen:erate(stub)}}save {it:stub}{cmd:_res}, {it:stub}{cmd:_alpha}, {it:stub}{cmd:_gamma} (one quantile){p_end}
{synopt:{opt gr:aph}}draw the full set of graphs ({cmd:xttwfeqrplot all}){p_end}
{synopt:{opt notab:le}}suppress the coefficient tables{p_end}
{synopt:{opt nohead:er}}suppress the header{p_end}
{synopt:{opt nolog}}suppress the progress line{p_end}
{synoptline}
{p 4 6 2}
The data must be {helpb xtset} with a panel and a time variable and form a {it:complete}
(balanced) panel in the estimation sample.  {it:indepvars} may contain time-series operators;
they must not contain a constant and must vary within individuals (and, in the two-way model,
across individuals).{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xttwfeqr} fits the two-way fixed-effects quantile regression model of Chiang, Galvao,
Wei and Wu (2026)

{p 8 8 2}
Q_tau(y_it | x_it) = alpha_i + gamma_t + x_it'beta,{space 4}sum_t gamma_t = 0,

{pstd}
by minimising the {it:unsmoothed} check loss jointly over the N individual effects, the T time
effects and the slope (their eq. 3).  When N and T grow at the same rate, the slope estimator is
asymptotically normal at rate sqrt(NT) but is centred at two incidental-parameter biases,
B/T from the individual effects and D/N from the time effects (Theorem 1).  Conventional
intervals are therefore invalid.  {cmd:xttwfeqr} reports, for every quantile level,

{p 8 12 2}{bf:FE}{space 2}the uncorrected two-way fixed-effects QR estimator;{p_end}
{p 8 12 2}{bf:ABC}{space 1}the feasible analytic bias correction b - B-hat/T - D-hat/N (eq. 16),
with heterogeneous, individual-specific nearest-neighbour bandwidths (Theorem 2);{p_end}
{p 8 12 2}{bf:SPJ}{space 1}the randomised split-panel jackknife 3b - bbar_T - bbar_N (eq. 19), which
splits the periods into halves and the individuals at random to preserve their heterogeneous
composition (Theorem 3), with the variance estimator V_J built from the dual solutions of the
five fits (Theorem 4);{p_end}

{pstd}
together with the estimated bias coefficients B-hat and D-hat (eq. 15), the
identical-individuals prediction, and diagnostics.  The individuals may be heterogeneous:
the laws of regressors and errors, and the densities at the quantile, may differ across
individuals; no moment of the errors is required.

{pstd}
With {cmd:effects(individual)} the command fits the one-way model
Q_tau(y_it|x_it) = alpha_i + x_it'beta of Koenker (2004) and Kato, Galvao and Montes-Rojas
(2012), whose bias B/T is given by Chiang and Wu (2026, eq. 5); the jackknife is then the
contiguous half-panel jackknife 2b - bbar_T (Chiang and Wu 2026, eq. 11).

{pstd}
The linear programme is solved by a Frisch-Newton primal-dual interior-point algorithm
(Portnoy and Koenker 1997), the algorithm the authors use through R's {it:quantreg}, written in
Mata so that the N + T - 1 dummies are never formed: the normal equations are solved through a
Schur complement on the diagonal individual block.  The FE slope coincides with
{cmd:qreg} {it:depvar indepvars} {cmd:i.}{it:panelvar} {cmd:i.}{it:timevar} and with R's
{cmd:rq()}, but is obtained in a fraction of a second for N = T = 100.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opth quantile(numlist)} the quantile levels; values >= 1 are read as percentages, so
{cmd:quantile(10 25 50)} and {cmd:quantile(.1 .25 .5)} are equivalent.  Each level is
estimated separately; intervals are pointwise in tau.

{phang}
{opt effects(twoway|individual)} chooses between the two-way model (default) and the one-way
model with individual effects only.

{phang}
{opt estimator(abc|spj|fe)} which estimator, with its variance, is posted in {cmd:e(b)} and
{cmd:e(V)} for {helpb test}, {helpb lincom} and {helpb nlcom}.  All three are always displayed and
stored ({cmd:e(b_fe)}, {cmd:e(b_abc)}, {cmd:e(b_spj)}).

{dlgtab:Split-panel jackknife}

{phang}
{opt tsplit(#)} sets T1, the number of periods of the first time half (default floor(T/2));
2 <= T1 <= T-2.  The halves are contiguous blocks of periods.

{phang}
{opt splits(#)} averages bbar_N, and the individual-half dual values entering V_J, over
{it:#} independent random partitions of the individuals.  The paper uses one partition
({cmd:splits(1)}, the default); several partitions remove the dependence of the point estimate on
a single random draw at no first-order cost (an extension; see {help xttwfeqr_methods}).

{phang}
{opt seed(#)} sets the random-number seed before the individual partition is drawn, so that SPJ
is reproducible.

{phang}
{opt spjvce(vj|omega)} variance used for SPJ: {cmd:vj} is V_J of Theorem 4 (default in the
two-way model), which tracks the extra finite-sample dispersion of the jackknife; {cmd:omega} is
Omega-hat/NT, the first-order variance (default in the one-way model, following Chiang and Wu
2026, Corollary 4.4).

{dlgtab:Bias and variance estimation}

{phang}
{opt hscale(#)} and {opt gscale(#)} multiply the nearest-neighbour fractions pi_a = T^(-1/5)
(densities, eq. 12) and pi_c = T^(-1/7) (density derivatives, eq. 13).  Bandwidth h_i is the
ceil(pi_a T)-th smallest absolute residual of individual i, and g_i the ceil(pi_c T)-th.  The
paper reports results for multipliers 2/3 and 3/2 (Section 5).

{phang}
{opt bwidth(common)} uses a deterministic bandwidth h common to all individuals for both
h_i and g_i, set by {opt bw(#)} (default min(N,T)^(-1/12), as in the paper's Table S.VIII).
Assumption A5 allows it, but the paper finds that it performs poorly with heterogeneous
individuals; it is offered for comparison.

{phang}
{opt vce(iid|cluster)} {cmd:iid} is Omega-hat = tau(1-tau) H^-1 V H^-1 of eq. (15), valid
under Assumption A1 (independence over time).  {cmd:cluster} replaces tau(1-tau)V by the
individual-clustered long-run variance of the scores (Chiang and Wu 2026, eq. 18), robust to
serial dependence within individuals; it also clusters V_J.

{dlgtab:Computation and output}

{phang}
{opt tolerance(#)} and {opt maxiter(#)} control the interior-point algorithm; the stopping rule
is duality gap <= tolerance x (1 + |objective|).  Convergence of the full-panel and all
half-panel fits is reported.

{phang}
{opt generate(stub)} (single quantile only) creates {it:stub}{cmd:_res} (residuals of the
full-panel fit), {it:stub}{cmd:_alpha} and, in the two-way model, {it:stub}{cmd:_gamma}, the
fitted effects normalised so that the time effects sum to zero.

{phang}
{opt graph} calls {helpb xttwfeqrplot} {cmd:all} after estimation.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Header.}  N, T and NT; the type of effects; the bandwidth rule; the jackknife split
(T1 periods in the first time half, N1 individuals in the first random half) and the variance
types.  {cmd:e(b)} names the estimator posted for postestimation.

{pstd}
{bf:Coefficient table.}  For each regressor three rows: FE, ABC and SPJ, each with its standard
error, z statistic, p-value with stars (*** 1%, ** 5%, * 10%) and confidence interval.  The row
marked {cmd:>} is posted in {cmd:e(b)}.  FE and ABC share the standard error Omega-hat/NT
(Theorem 2: ABC has the same first-order variance); SPJ uses V_J.

{pstd}
{bf:Bias block.}  B-hat and D-hat are the estimated bias coefficients of eq. (15); B-hat/T is the
bias induced by estimating the N individual effects (each from T observations) and D-hat/N that
from estimating the T time effects (each from N observations).  {it:Total bias} = B-hat/T + D-hat/N
is what ABC subtracts.  {it:Homog.} is D-hat(1/T+1/N), the prediction obtained when all individuals
are treated as identical; a large gap between {it:Total bias} and {it:Homog.} signals that
heterogeneity in the densities at the quantile matters (Section 3: the individual bias averages
c_i/a_i^2, the time bias uses the pooled c-bar/a-bar^2).

{pstd}
{bf:SPJ fits.}  b(T1) and b(T2) are the slopes of the two time halves, bbar(N) the
size-weighted average over the two random individual halves.  se(SPJ)/se(Omega) is the ratio of
the V_J standard error to the first-order one; values above 1 (the paper finds 1.3 to 1.7)
show the extra dispersion of the jackknife that V_J accounts for.

{pstd}
{bf:Diagnostics.}  Interior-point iterations of the full panel and of the half panels,
convergence, the share of cells at which the dual values of the half-panel fits differ from those
of the full panel (the paper reports 3 to 10 percent), mean bandwidths, the average density a-bar
and the smallest a_i.


{marker remarks}{...}
{title:Remarks and practical guidance}

{pstd}
{bf:Which estimator?}  ABC is deterministic and does not inflate the variance; in the paper's
simulations it removes about half of the bias and its intervals are close to nominal at
N = T = 100.  SPJ removes the first-order bias entirely but is more dispersed, and its
intervals need V_J; it requires no bandwidth for the point estimate.  When the two agree the
conclusion is robust; when they differ, report both.  FE intervals are invalid unless
sqrt(N/T)B and sqrt(T/N)D are small.

{pstd}
{bf:Panel dimensions.}  The theory requires N and T to grow at the same rate (N/T -> kappa).
For very unequal panels one bias term dominates: sqrt(NT)B/T grows with N/T, sqrt(NT)D/N with
T/N.  Use at least moderate T (T >= 20 is a practical minimum for the kernel estimates and the
time halves).

{pstd}
{bf:When is there no bias?}  If c_i = 0 for every individual, i.e. the regressor and the error
are independent within individuals, or tau = 0.5 with conditionally symmetric errors, both
biases vanish.  Tail quantiles of skewed designs carry the largest biases.

{pstd}
{bf:Regressors.}  No constant (it is absorbed by the individual effects).  A regressor constant
over time is collinear with the individual effects; one common to all individuals in each
period is collinear with the time effects; such regressors are rejected.

{pstd}
{bf:Serial dependence.}  Theorems 1-4 assume independence over time within individuals.  With
serially dependent data use {cmd:vce(cluster)}; the contiguous time halves of the jackknife are
the ones that remain valid under dependence (Chiang and Wu 2026, Section 5), but the two-way bias
formula is then not covered by the paper.

{pstd}
{bf:Randomness.}  SPJ depends on the random individual split; set {opt seed()} for
reproducibility and consider {opt splits()} > 1 to average over partitions.


{marker examples}{...}
{title:Examples}

{pstd}Setup: a heterogeneous simulated panel (see {cmd:xttwfeqr_example.do}){p_end}
{phang2}{cmd:. net get xttwfeqr}{p_end}
{phang2}{cmd:. do xttwfeqr_example.do}{p_end}

{pstd}Median and lower quartile, ABC posted{p_end}
{phang2}{cmd:. xtset id t}{p_end}
{phang2}{cmd:. xttwfeqr y x, quantile(25 50) seed(7)}{p_end}

{pstd}Post the split-panel jackknife and test the slope with V_J (Theorem 4){p_end}
{phang2}{cmd:. xttwfeqr y x, quantile(25) estimator(spj) seed(7)}{p_end}
{phang2}{cmd:. test x = 1}{p_end}

{pstd}Quantile process with all graphs{p_end}
{phang2}{cmd:. xttwfeqr y x z, quantile(10(10)90) seed(7) nolog graph}{p_end}
{phang2}{cmd:. xttwfeqrplot bias, export(mybias)}{p_end}

{pstd}One-way model with clustered standard errors{p_end}
{phang2}{cmd:. xttwfeqr y x, quantile(50) effects(individual) vce(cluster)}{p_end}

{pstd}Bandwidth sensitivity{p_end}
{phang2}{cmd:. xttwfeqr y x, quantile(10) hscale(1.5)}{p_end}

{pstd}Monte Carlo replication of the paper's Table I{p_end}
{phang2}{cmd:. do xttwfeqr_montecarlo.do}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xttwfeqr} stores the following in {cmd:e()}.  With several quantiles, coefficient vectors
are stacked by quantile with equation names {cmd:q10}, {cmd:q25}, ...; row-wise matrices have one
row per quantile.

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations NT{p_end}
{synopt:{cmd:e(N_g)}}number of individuals N{p_end}
{synopt:{cmd:e(T)}}number of periods T{p_end}
{synopt:{cmd:e(T1)}}periods in the first time half{p_end}
{synopt:{cmd:e(N1)}}individuals in the first random half{p_end}
{synopt:{cmd:e(splits)}}number of random individual splits{p_end}
{synopt:{cmd:e(k_q)}}number of quantile levels{p_end}
{synopt:{cmd:e(k_x)}}number of regressors{p_end}
{synopt:{cmd:e(twoway)}}1 if two-way model, 0 if one-way{p_end}
{synopt:{cmd:e(hscale)}, {cmd:e(gscale)}}bandwidth multipliers{p_end}
{synopt:{cmd:e(bw)}}common bandwidth (0 if nearest-neighbour){p_end}
{synopt:{cmd:e(tau)}}first quantile level{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xttwfeqr}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(indepvars)}}variables{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}}panel and time variables{p_end}
{synopt:{cmd:e(quantiles)}}quantile levels{p_end}
{synopt:{cmd:e(eqnames)}}equation names{p_end}
{synopt:{cmd:e(estimator)}}estimator in {cmd:e(b)}{p_end}
{synopt:{cmd:e(effects)}, {cmd:e(vce)}, {cmd:e(spjvce)}, {cmd:e(bwidth)}}settings{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}posted estimator and variance{p_end}
{synopt:{cmd:e(b_fe)}, {cmd:e(V_fe)}}FE and Omega-hat/NT{p_end}
{synopt:{cmd:e(b_abc)}, {cmd:e(V_abc)}}ABC (eq. 16) and its variance{p_end}
{synopt:{cmd:e(b_spj)}, {cmd:e(V_spj)}}SPJ (eq. 19) and V_J (or Omega-hat/NT){p_end}
{synopt:{cmd:e(B)}, {cmd:e(D)}}bias coefficients B-hat, D-hat (eq. 15){p_end}
{synopt:{cmd:e(biasT)}, {cmd:e(biasN)}}B-hat/T and D-hat/N{p_end}
{synopt:{cmd:e(b_T1)}, {cmd:e(b_T2)}, {cmd:e(b_Nbar)}}half-panel slopes and bbar_N{p_end}
{synopt:{cmd:e(seratio)}}se(V_J)/se(Omega-hat/NT){p_end}
{synopt:{cmd:e(diag)}}per quantile: tau, iterations, convergence, half-panel iterations, share of
changed dual values, mean h_i, mean g_i, min a_i, a-bar, N1, splits{p_end}
{synopt:{cmd:e(a_i)}, {cmd:e(h_i)}, {cmd:e(g_i)}}N x k_q densities at the quantile and bandwidths{p_end}
{synopt:{cmd:e(alpha)}, {cmd:e(gamma)}}N x k_q and T x k_q fitted effects{p_end}
{synopt:{cmd:e(ivals)}, {cmd:e(tvals)}}panel identifiers and time values{p_end}
{synopt:{cmd:e(H)}, {cmd:e(Vhat)}, {cmd:e(Omega)}}H-hat, V-hat and Omega-hat at the last quantile{p_end}

{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks the estimation sample{p_end}


{marker references}{...}
{title:References}

{phang}
Chiang, H. D., A. F. Galvao, C.-M. Wei, and W. B. Wu. 2026. Two-way fixed-effects panel
quantile regression. arXiv:2611.35144.

{phang}
Chiang, H. D., and W. B. Wu. 2026. Bias correction and inference for panel quantile
regression. arXiv:2610.36443.

{phang}
Dhaene, G., and K. Jochmans. 2015. Split-panel jackknife estimation of fixed-effect models.
{it:Review of Economic Studies} 82: 991-1030.

{phang}
Fernandez-Val, I., and M. Weidner. 2016. Individual and time effects in nonlinear panel models
with large N, T. {it:Journal of Econometrics} 192: 291-312.

{phang}
Galvao, A. F., and K. Kato. 2016. Smoothed quantile regression for panel data.
{it:Journal of Econometrics} 193: 92-112.

{phang}
Kato, K., A. F. Galvao, and G. V. Montes-Rojas. 2012. Asymptotics for panel quantile regression
models with individual effects. {it:Journal of Econometrics} 170: 76-91.

{phang}
Koenker, R. 2004. Quantile regression for longitudinal data. {it:Journal of Multivariate
Analysis} 91: 74-89.

{phang}
Portnoy, S., and R. Koenker. 1997. The Gaussian hare and the Laplacian tortoise: computability
of squared-error versus absolute-error estimators. {it:Statistical Science} 12: 279-300.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":https://github.com/merwanroudane}

{pstd}
Please cite the paper of Chiang, Galvao, Wei and Wu (2026) when using this command.
{p_end}
