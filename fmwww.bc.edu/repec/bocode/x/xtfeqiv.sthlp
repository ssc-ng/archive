{smcl}
{* *! version 1.0.0  02dec2026}{...}
{vieweralsosee "xtfeqiv methods" "help xtfeqiv_methods"}{...}
{vieweralsosee "xtfeqivplot" "help xtfeqivplot"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{viewerjumpto "Syntax" "xtfeqiv##syntax"}{...}
{viewerjumpto "Description" "xtfeqiv##description"}{...}
{viewerjumpto "Options" "xtfeqiv##options"}{...}
{viewerjumpto "Interpreting the output" "xtfeqiv##output"}{...}
{viewerjumpto "Remarks" "xtfeqiv##remarks"}{...}
{viewerjumpto "Examples" "xtfeqiv##examples"}{...}
{viewerjumpto "Stored results" "xtfeqiv##results"}{...}
{viewerjumpto "References" "xtfeqiv##references"}{...}
{viewerjumpto "Author" "xtfeqiv##author"}{...}
{title:Title}

{p2colset 5 16 18 2}{...}
{p2col:{bf:xtfeqiv} {hline 2}}Fixed-effects quantile regression and quantile IV in large
panels with modified-Jackknife bias correction{p_end}
{p2colreset}{...}

{pstd}
See also: {help xtfeqiv_methods:xtfeqiv methods} (equations and step map) and
{help xtfeqivplot:xtfeqivplot} (graphs).


{marker syntax}{...}
{title:Syntax}

{pstd}Exogenous regressors (fixed-effects quantile regression)

{p 8 16 2}
{cmd:xtfeqiv} {depvar} {indepvars} {ifin} [{cmd:,} {it:options}]

{pstd}Endogenous regressors (fixed-effects quantile IV)

{p 8 16 2}
{cmd:xtfeqiv} {depvar} [{it:exogvars}] {cmd:(}{it:endogvars} {cmd:=} {it:instruments}{cmd:)}
{ifin} [{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opth q:uantile(numlist)}}quantile levels in (0,1) or (0,100); default {cmd:quantile(50)}{p_end}
{synopt:{opt est:imator(name)}}estimator posted in {cmd:e(b)}: {cmd:mj} (default), {cmd:fe}, {cmd:jk} or {cmd:spj}{p_end}

{syntab:Jackknife bias correction}
{synopt:{opt s(#)}}subsample size S; default S = max(S_min(tau), floor(T/2)) per group (Sec. 4.3){p_end}
{synopt:{opt jk}}also compute the standard Jackknife JK(S) with weights of eq. (15){p_end}
{synopt:{opt nospj}}do not compute the split-panel Jackknife{p_end}
{synopt:{opt sprof:ile}}estimate MJ and JK for every admissible S (bias-variance profile){p_end}

{syntab:Inference}
{synopt:{opt hsc:ale(#)}}multiplier of the bandwidth h = hscale x s x T^(-1/8); default {cmd:1}{p_end}
{synopt:{opt bw(#)}}fixed bandwidth h (overrides the rule){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}

{syntab:Quantile IV search}
{synopt:{opt grid:points(#)}}grid points per endogenous coefficient; default 15 (11 with two){p_end}
{synopt:{opt gridw:idth(#)}}half-width of the grid in FE-2SLS standard errors; default {cmd:6}{p_end}

{syntab:Computation and output}
{synopt:{opt tol:erance(#)}}relative tolerance of the interior point; default {cmd:1e-8}{p_end}
{synopt:{opt max:iter(#)}}maximum interior-point iterations; default {cmd:200}{p_end}
{synopt:{opt gr:aph}}draw all graphs ({cmd:xtfeqivplot all}){p_end}
{synopt:{opt notab:le} {opt nohead:er} {opt nolog}}suppress output parts{p_end}
{synoptline}
{p 4 6 2}
The data must be {helpb xtset} with a panel variable; a time variable is optional (in the
paper's application the groups are schools and the "periods" are students).  Unbalanced panels
are allowed.  The regressors must not contain a constant.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtfeqiv} implements Arellano, Higgins and Weidner (2026).  For a quantile level tau the
model is

{p 8 8 2}
Q_tau(y_it | z_it, A_i) = z_it'theta(tau) + alpha_i(tau){space 4}(exogenous regressors), or{break}
E[ 1{c -(}y_it <= x_it'theta(tau) + alpha_i(tau){c )-} | z_it, A_i ] = tau{space 4}(quantile IV),

{pstd}
with observations iid over t within each group given the group characteristics A_i.  The
fixed-effects estimator profiles out alpha_i; it has an incidental-parameter bias of order 1/T
(Theorem 1, Theorem 6).  The paper characterises the profile score as a weighted sum of
{it:induced order statistics} (concomitants), shows that the standard delete-one Jackknife does
not remove the leading bias and inflates the variance, and proposes a {it:modified Jackknife}
MJ(S) for a general subsample size S that removes the 1/T bias for every S and keeps
sqrt(NT)-consistency when S grows proportionally to T (Theorems 5 and 7).

{pstd}
For each quantile level {cmd:xtfeqiv} reports:

{p 8 12 2}{bf:FE-QR / FE-QIV}{space 2}the uncorrected fixed-effects estimator;{p_end}
{p 8 12 2}{bf:MJ}{space 2}the modified-Jackknife bias-corrected estimator theta*(S): the
check-loss objective plus a linear term in the concomitants (Sec. 4.2, 5.3), with
S = max(S_min, floor(T/2)) as recommended in Sec. 4.3;{p_end}
{p 8 12 2}{bf:JK}{space 2}(option {cmd:jk}) the same with the standard Jackknife weights of eq. (15);{p_end}
{p 8 12 2}{bf:SPJ}{space 2}the split-panel Jackknife 2theta - (theta_1 + theta_2)/2 of Dhaene and
Jochmans (2015);{p_end}

{pstd}
with standard errors from the kernel estimators of Appendix A.2, including the variance
inflation V* = V_FE + b_T V_1 of the Jackknife (Theorems 5, 7).

{pstd}
With endogenous regressors the quantile IV estimator is the inverse quantile regression of
Chernozhukov and Hansen (2005, 2006) with fixed effects (as in Harding and Lamarche 2009): for
each candidate coefficient theta on the endogenous regressors, the fixed-effects QR of
y - x'theta on the instruments is run, and theta is chosen to make the coefficients on the
excluded instruments closest to zero.

{pstd}
{bf:Everything is computed by the package's own Mata engine}: a Frisch-Newton interior-point
solver for the check-loss problem with N group effects (never formed as dummies; Schur
complement on the group block; unbalanced panels), an infeasible-start variant for the
bias-corrected objective, the concomitant weights, the grid/golden-section inverse-QR search
and the kernel variance estimators.  No other estimation command is called.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opth quantile(numlist)} quantile levels; values >= 1 are percentages.  Each level is estimated
separately; inference is pointwise in tau.

{phang}
{opt estimator(mj|fe|jk|spj)} estimator, with its variance, posted in {cmd:e(b)} and {cmd:e(V)}
for {helpb test} and {helpb lincom}.  All computed estimators are displayed and stored.

{dlgtab:Jackknife bias correction}

{phang}
{opt s(#)} the subsample size S of the Jackknife.  By default each group with T_i periods uses
S_i = max(S_min(tau), floor(T_i/2)), where S_min(tau) = ceil(1/min(tau, 1-tau)) is the smallest
size for which the endpoint conditions on the weights hold.  Groups with T_i < S_i + 1 receive
no correction (their number is reported).  Values of S close to T-1 inflate the variance
(Section 4.1): the delete-one choice S = T-1 gives only sqrt(N)-consistency.

{phang}
{opt jk} adds the standard Jackknife JK(S).  For S proportional to T it is first-order
bias-correcting, but near S = T-1 it does not remove the leading bias (Section 4.1).

{phang}
{opt nospj} skips the split-panel Jackknife (two additional fits, or searches with IV).

{phang}
{opt sprofile} computes MJ(S) and JK(S), with standard errors, for every admissible S (at most
30 values), to display the bias-variance tradeoff with {cmd:xtfeqivplot sprofile}.

{dlgtab:Inference}

{phang}
{opt hscale(#)} the kernel bandwidth is h = hscale x s x Tbar^(-1/8), where s is the
interquartile range of the residuals divided by 1.349.  The paper gives the rate T^(-1/8)
(Appendix A.2); the scale s makes the standard errors equivariant to rescaling y.
{opt bw(#)} sets h directly.

{dlgtab:Quantile IV search}

{phang}
{opt gridpoints(#)} and {opt gridwidth(#)} define the grid for the endogenous coefficients,
centred at the fixed-effects 2SLS estimate with half-width {it:gridwidth} times its standard
error.  The grid is recentred automatically if the minimum is on its boundary, and the minimum is
refined by golden-section search.  At most two endogenous regressors are supported.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Coefficient table.}  For each regressor, the rows FE-QR (or FE-QIV), MJ, JK (option) and SPJ
with standard error, z, p-value with stars and confidence interval.  The row marked {cmd:>} is
posted in {cmd:e(b)}.

{pstd}
{bf:Bias correction line.}  S used and S_min; kappa of eq. (16); M2(w_MJ), which equals
-tau(1-tau) exactly (the condition that removes the 1/T bias, Theorem 3); b_T, the average
squared distance between the MJ and FE weights, which measures the variance inflation; and the
number of groups too short to be corrected.

{pstd}
{bf:Inference line.}  The bandwidth h, the average density at the quantile f_i, and the
interior-point iterations.  {bf:QIV search} reports the number of objective evaluations and the
minimum of gamma'W gamma (zero up to rounding in the just-identified case).

{pstd}
{bf:Reading the corrections.}  The 1/T bias of FE comes from the fluctuation of each estimated
fixed effect around its quantile: FE estimates a local average of theta(.) around tau
(Section 6).  When theta(tau) rises across quantiles, FE flattens the profile and MJ restores
the slope.  When theta does not depend on tau there is no bias at all (Section 3.4).


{marker remarks}{...}
{title:Remarks and practical guidance}

{pstd}
{bf:Which estimator?}  MJ with the default S is the paper's recommendation: it removes the
leading bias for every S and, for S near T/2, has essentially the variance of FE.  JK and SPJ
are close to MJ for S = T/2 in the paper's simulations but can differ at small T.

{pstd}
{bf:Panel dimensions.}  The theory requires N and T large with N/T^3 -> 0; for the variance
estimators T should not be too small (T >= 10 in the paper's simulations).  Tail quantiles need
larger groups: S_min(0.1) = 10.

{pstd}
{bf:Quantile IV.}  Identification requires relevant instruments conditional on the fixed
effects.  Inspect the objective profile ({cmd:xtfeqivplot objective}): a flat profile signals weak
identification, for which the paper's inference is not designed.

{pstd}
{bf:Dynamics.}  Observations must be iid over t within groups given A_i: no lagged dependent
variables.


{marker examples}{...}
{title:Examples}

{pstd}Setup: the paper's Monte Carlo design (see {cmd:xtfeqiv_example.do}){p_end}
{phang2}{cmd:. net get xtfeqiv}{p_end}
{phang2}{cmd:. do xtfeqiv_example.do}{p_end}

{pstd}Fixed-effects QR with modified-Jackknife correction{p_end}
{phang2}{cmd:. xtfeqiv y x, quantile(20 50 70)}{p_end}

{pstd}Quantile IV with fixed effects, an exogenous control, all corrections, graphs{p_end}
{phang2}{cmd:. xtfeqiv y w (x = z), quantile(10(20)90) jk graph}{p_end}

{pstd}Bias-variance tradeoff in S{p_end}
{phang2}{cmd:. xtfeqiv y x, quantile(20) jk sprofile}{p_end}
{phang2}{cmd:. xtfeqivplot sprofile tradeoff}{p_end}

{pstd}Monte Carlo replication of Tables 1-2{p_end}
{phang2}{cmd:. do xtfeqiv_montecarlo.do}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
With several quantiles, coefficient vectors are stacked with equation names {cmd:q20},
{cmd:q50}, ...

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}, {cmd:e(N_g)}}observations, groups{p_end}
{synopt:{cmd:e(Tmin)}, {cmd:e(Tbar)}, {cmd:e(Tmax)}}group sizes; {cmd:e(balanced)}{p_end}
{synopt:{cmd:e(k_q)}, {cmd:e(k_x)}, {cmd:e(k_endog)}, {cmd:e(k_inst)}}dimensions{p_end}
{synopt:{cmd:e(iv)}, {cmd:e(jk)}, {cmd:e(spj)}, {cmd:e(has_sprofile)}}flags{p_end}
{synopt:{cmd:e(S)}}user S (0 = rule){p_end}
{synopt:{cmd:e(tau_w)}}quantile used for {cmd:e(weights)}, {cmd:e(hkernel)}, {cmd:e(m2curve)}{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}, {cmd:e(cmdline)}, {cmd:e(title)}}command{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(indepvars)}, {cmd:e(endog)}, {cmd:e(exog)}, {cmd:e(insts)}}variables{p_end}
{synopt:{cmd:e(quantiles)}, {cmd:e(eqnames)}, {cmd:e(estimator)}, {cmd:e(ivar)}, {cmd:e(tvar)}}settings{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}posted estimator{p_end}
{synopt:{cmd:e(b_fe)}, {cmd:e(V_fe)}}FE-QR / FE-QIV{p_end}
{synopt:{cmd:e(b_mj)}, {cmd:e(V_mj)}}modified Jackknife MJ(S){p_end}
{synopt:{cmd:e(b_jk)}, {cmd:e(V_jk)}}standard Jackknife JK(S) (option {cmd:jk}){p_end}
{synopt:{cmd:e(b_spj)}, {cmd:e(V_spj)}}split-panel Jackknife{p_end}
{synopt:{cmd:e(b_qr)}}QIV only: FE-QR ignoring endogeneity, by quantile{p_end}
{synopt:{cmd:e(diag)}}per quantile: tau, iterations, S, S_min, kappa, M2(w_MJ), b_T, groups
skipped, h, mean f_i, QIV evaluations, QIV objective{p_end}
{synopt:{cmd:e(weights)}}q, w_FE, w_MJ, w_JK at the average T{p_end}
{synopt:{cmd:e(hkernel)}}tau grid, h_T(tau, w) for FE, MJ, JK{p_end}
{synopt:{cmd:e(m2curve)}}S, tau(1-tau)+M2(w_JK(S)), b_T(MJ), b_T(JK), kappa{p_end}
{synopt:{cmd:e(sprofile)}}(option) tau, S, b_T(MJ), b_T(JK), skipped, kappa, MJ coefs, MJ s.e., JK
coefs, JK s.e.{p_end}
{synopt:{cmd:e(objective)}}QIV with one endogenous regressor: tau, theta grid, gamma'W gamma{p_end}
{synopt:{cmd:e(f_i)}, {cmd:e(alpha)}}N x k_q densities at the quantile and fixed effects{p_end}


{marker references}{...}
{title:References}

{phang}
Arellano, M., A. Higgins, and M. Weidner. 2026. Quantile methods in large panels with fixed
effects. arXiv:2610.38665.

{phang}
Chernozhukov, V., and C. Hansen. 2005. An IV model of quantile treatment effects.
{it:Econometrica} 73: 245-261.

{phang}
Chernozhukov, V., and C. Hansen. 2006. Instrumental quantile regression inference for structural
and treatment effect models. {it:Journal of Econometrics} 132: 491-525.

{phang}
Chernozhukov, V., and C. Hansen. 2008. Instrumental variable quantile regression: a robust
inference approach. {it:Journal of Econometrics} 142: 379-398.

{phang}
Dhaene, G., and K. Jochmans. 2015. Split-panel jackknife estimation of fixed-effect models.
{it:Review of Economic Studies} 82: 991-1030.

{phang}
Harding, M., and C. Lamarche. 2009. A quantile regression approach for estimating panel data
models using instrumental variables. {it:Economics Letters} 104: 133-135.

{phang}
Kato, K., A. F. Galvao, and G. V. Montes-Rojas. 2012. Asymptotics for panel quantile regression
models with individual effects. {it:Journal of Econometrics} 170: 76-91.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":https://github.com/merwanroudane}

{pstd}
Please cite Arellano, Higgins and Weidner (2026) when using this command.
{p_end}
