{smcl}
{* *! version 1.1.0  02dec2026}{...}
{vieweralsosee "xtpstrtest" "help xtpstrtest"}{...}
{vieweralsosee "xtpstr postestimation" "help xtpstr_postestimation"}{...}
{vieweralsosee "xtpstrplot" "help xtpstrplot"}{...}
{vieweralsosee "xtpstr methods" "help xtpstr_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{viewerjumpto "Syntax" "xtpstr##syntax"}{...}
{viewerjumpto "Description" "xtpstr##description"}{...}
{viewerjumpto "Options" "xtpstr##options"}{...}
{viewerjumpto "Workflow" "xtpstr##workflow"}{...}
{viewerjumpto "Interpreting the output" "xtpstr##output"}{...}
{viewerjumpto "Remarks" "xtpstr##remarks"}{...}
{viewerjumpto "Examples" "xtpstr##examples"}{...}
{viewerjumpto "Stored results" "xtpstr##results"}{...}
{viewerjumpto "References" "xtpstr##references"}{...}
{viewerjumpto "Author" "xtpstr##author"}{...}
{title:Title}

{p2colset 5 15 17 2}{...}
{p2col:{bf:xtpstr} {hline 2}}Panel smooth transition regression (PSTR) with fixed effects{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtpstr} {depvar} {indepvars} {ifin}{cmd:,}
{opth thr:eshold(varlist)} [{it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coltab:* {opth thr:eshold(varlist)}}transition variable q{sub:it}; one per transition or one shared{p_end}
{synopt:{opth reg:ime(varlist)}}regressors whose coefficients switch; default: all {it:indepvars}{p_end}
{synopt:{opt s:witches(#|auto)}}order m of the logistic function, 1 (default) or 2; {cmd:auto} with {cmd:transitions(auto)}{p_end}
{synopt:{opt trans:itions(#|auto)}}number r of transition functions (additive PSTR), 1 (default) to 4, or {cmd:auto}{p_end}
{synopt:{opt form(type)}}{opt logistic} (default) or {opt exponential} transition function{p_end}
{synopt:{opt regint:ercept}}add a switching intercept to the nonlinear part{p_end}
{synopt:{opt time:fe}}add time fixed effects (period dummies){p_end}

{syntab:Number of transitions (with transitions(auto))}
{synopt:{opt rmax(#)}}largest r considered; default 4{p_end}
{synopt:{opt alp:ha(#)}}significance level of the homogeneity test; default 0.05{p_end}
{synopt:{opt tau(#)}}factor that reduces the level at each step; default 0.5{p_end}
{synopt:{opt seq:test(type)}}statistic of the sequence: {cmd:f} (LM_F, default), {cmd:chi2}, {cmd:hac}, {cmd:hacf}{p_end}
{synopt:{opt ic(aic|bic)}}criterion that chooses m with {cmd:switches(auto)}; default {cmd:bic}{p_end}

{syntab:Estimation}
{synopt:{opt st:art(joint|sequential)}}starting values for r >= 2; default {cmd:joint}{p_end}
{synopt:{opt jgr:id(# #)}}joint grid per transition (gamma points, location points){p_end}
{synopt:{opt gr:id(# #)}}grid sizes for gamma and the location(s); default {cmd:grid(25 30)}{p_end}
{synopt:{opth from(numlist)}}starting values {it:gamma c1} [{it:c2}] for each transition, instead of the grid{p_end}
{synopt:{opt fix:ed}}no optimisation: evaluate the model at {opt from()}{p_end}
{synopt:{opt iter:ate(#)}}maximum NLS iterations; default 200{p_end}
{synopt:{opt tr:ace}}display the NLS iteration log{p_end}

{syntab:Standard errors}
{synopt:{opt vce(cluster panelvar)}}cluster-robust by panel; the default{p_end}
{synopt:{opt vce(robust)}}heteroskedasticity-robust{p_end}

{syntab:Reporting}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt all:coef}}also display the time effects{p_end}
{synopt:{opt notab:le}}suppress the coefficient table{p_end}
{synopt:{opt gr:aph}}draw the estimated transition function{p_end}
{synoptline}
{p 4 6 2}* {opt threshold()} is required. The data must be {helpb xtset} with a panel and a time
variable. Time-series operators are allowed in all variable lists; factor variables are not.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtpstr} fits the panel smooth transition regression model of
Gonz{c a'}lez, Ter{c a:}svirta, van Dijk and Yang (2005, revised 2017):

{p 8 8 2}
y{sub:it} = mu{sub:i} [+ lambda{sub:t}] + b0'x{sub:it} + b1'z{sub:it} g(q{sub:it}; gamma, c) + u{sub:it},

{p 8 8 2}
g(q; gamma, c) = [1 + exp(-gamma (q - c{sub:1})...(q - c{sub:m}))]{c 94}(-1),  gamma > 0, c{sub:1} < ... < c{sub:m}.

{pstd}
Three extensions are available. With {opt transitions(r)} the model is the additive PSTR of
equation (3) of the paper, y{sub:it} = mu{sub:i} + b0'x{sub:it} + sum{sub:j} b{sub:j}'z{sub:it} g{sub:j}(q{sub:jit}; gamma{sub:j}, c{sub:j}) + u{sub:it},
with r = 2, 3 or 4 transitions in the same or in different variables; {cmd:transitions(auto)}
chooses r by the sequential procedure of the paper (Section 3.3.3). With
{cmd:form(exponential)} the transition is g(q; gamma, c) = 1 - exp(-gamma (q - c){c 94}2)
(Ter{c a:}svirta 1994): g = 0 at q = c and g -> 1 as q moves away from c in either
direction. With {opt regintercept} the nonlinear part contains a constant, so that the level
of y also shifts with g (Fouquau, Hurlin and Rabaud 2008); the fixed effects absorb the level
of the lower regime.

{pstd}
The coefficients on {it:z} move smoothly between b0 (g = 0) and b0 + b1 (g = 1) as the
transition variable q changes. With gamma -> infinity and m = 1 the model becomes the
panel threshold model of Hansen (1999); with gamma -> 0 it becomes the linear fixed-effects
model. Because q varies over units and time, each unit has its own coefficients and these
change over time.

{pstd}
Estimation follows Section 3.2 of the paper: the fixed effects are removed by the within
transformation, which is recomputed at every trial value of (gamma, c) because z g(q)
depends on them; the slope coefficients are concentrated out by OLS; and nonlinear least
squares minimises the concentrated sum of squared residuals over (ln gamma, c), starting
from the best point of a grid. The location parameters are kept inside the range of q.

{pstd}
The package is a complete PSTR modelling cycle:

{p2colset 8 32 34 2}{...}
{p2col:{helpb xtpstrtest}}specification: homogeneity tests, choice of q and of m{p_end}
{p2col:{cmd:xtpstr}}estimation{p_end}
{p2col:{helpb xtpstr_postestimation:estat constancy}}evaluation: parameter constancy{p_end}
{p2col:{helpb xtpstr_postestimation:estat remaining}}evaluation: no remaining heterogeneity; number of transitions{p_end}
{p2col:{helpb xtpstr_postestimation:estat homtrans}}evaluation: common transition function across regressors{p_end}
{p2col:{helpb xtpstr_postestimation:estat serial}}evaluation: serial correlation of the errors{p_end}
{p2col:{helpb xtpstr_postestimation:estat csd}}evaluation: cross-sectional dependence (Pesaran CD){p_end}
{p2col:{helpb xtpstr_postestimation:estat transition}}regime membership over time{p_end}
{p2col:{helpb xtpstr_postestimation:estat elasticity}}effective (unit- and time-specific) coefficients{p_end}
{p2col:{helpb xtpstrplot}}publication-quality graphs{p_end}
{p2colreset}{...}

{pstd}
The equation-by-equation derivation, the map from each code step to the paper and the
validation against the R package {bf:PSTR} are in {help xtpstr_methods:help xtpstr methods}.


{marker options}{...}
{title:Options}

{phang}
{opth threshold(varlist)} specifies the transition variable q{sub:it}. It should be
exogenous. It may also appear among the regressors. With {opt transitions(r)}, give either
one variable (all transitions in the same variable, as in the sequential procedure of the
paper) or r variables, one per transition, in order.

{phang}
{opth regime(varlist)} specifies the regressors z{sub:it} whose coefficients depend on g.
The default is all {it:indepvars}. Regressors not listed keep a single coefficient.
Every {it:indepvar} always has a coefficient in b0; a variable listed in {opt regime()} but
not in {it:indepvars} enters only through b1 g.

{phang}
{opt switches(#)} sets m. With {cmd:switches(1)} the coefficients change monotonically
from b0 to b0 + b1 as q increases, centred at c1. With {cmd:switches(2)} the transition is
symmetric around (c1 + c2)/2: g = 1 at low and at high q, and lowest between c1 and c2.

{phang}
{opt transitions(#)} sets the number r of transition functions, 1 to 4. Every transition
multiplies the same switching regressors z. The starting values are set by {opt start()}, and
the estimates are then refined (see below and {help xtpstr_methods##estimation:the methods page}).

{phang}
{cmd:transitions(auto)} chooses r by the sequential procedure of Section 3.3.3 of the paper,
as applied by Colletaz and Hurlin (2006) and Fouquau, Hurlin and Rabaud (2008): homogeneity is
tested at level alpha; if it is rejected, the PSTR with r = 1 is estimated and the hypothesis
of no remaining heterogeneity (r transitions against r + 1, {cmd:estat remaining}) is tested at
level tau{c 94}r alpha; each rejection adds a transition, and the procedure stops at the first
non-rejection or at {opt rmax()}. The reduction of the level by tau avoids too large models
(tau = 0.5 as in Gonz{c a'}lez, Ter{c a:}svirta and van Dijk 2005 and Colletaz and Hurlin 2006).
The table of the sequence is displayed and stored in {cmd:e(rseq)}. If homogeneity is not
rejected, no PSTR is estimated and {cmd:e()} is left unchanged. {cmd:transitions(auto)} needs
one transition variable in {opt threshold()}. All other options (regime, form, timefe, ...) are
passed to every model of the sequence.

{phang}
{cmd:switches(auto)} (with {cmd:transitions(auto)}) runs the sequence for m = 1 and m = 2 and
keeps the pair (m, r(m)) with the smallest information criterion {opt ic()}, as in Table 3 of
Colletaz and Hurlin (2006), who note that there is no general test for m and that different
pairs (m, r) often give the same elasticities. The table is stored in {cmd:e(mrtable)}.

{phang}
{opt rmax(#)}, {opt alpha(#)}, {opt tau(#)}, {opt seqtest()} and {opt ic()} control
{cmd:transitions(auto)}; see the syntax table. {cmd:seqtest(f)} uses LM_F, the statistic
reported by Colletaz and Hurlin (2006) and Fouquau et al. (2008); {cmd:seqtest(hac)} or
{cmd:seqtest(hacf)} is safer with heteroskedastic errors (Section 4 of the paper).

{phang}
{opt start(joint|sequential)} sets the starting values when r >= 2. {cmd:joint}, the default,
evaluates all combinations of the grids of (gamma{sub:j}, c{sub:j}), j = 1, ..., r, and starts NLS
from the best (Colletaz and Hurlin 2006, Section 2.2). When all transitions share one q they
are exchangeable and only ordered combinations c{sub:11} < c{sub:21} < ... are evaluated.
{cmd:sequential} adds the transitions one at a time (grid for transition j with the others at
their estimates, then joint NLS). In both cases a refinement step follows: each transition is
re-gridded with the others held at their estimates and, when a grid point lowers the RSS, NLS
is restarted from it; a new point is kept only if it lowers the RSS. Transitions in the same q are reported ordered by c.

{phang}
{opt jgrid(# #)} sets the joint grid per transition: the number of gamma points and of
location points. The defaults keep the number of combinations near 10,000: 8 x 12 for r = 2,
5 x 8 for r = 3 and 4 x 6 for r = 4 with m = 1; 5 x 8 (r = 2) and 3 x 6 (r >= 3) with m = 2.

{phang}
{opt form(logistic|exponential)} sets the transition function. {cmd:exponential} requires
{cmd:switches(1)}. The logistic function with m = 2 and the exponential function both give
symmetric transitions; the exponential function reaches g = 0 exactly at q = c. Use
{cmd:xtpstrtest, ej} to choose between them (Escribano and Jord{c a'} 1999).

{phang}
{opt regintercept} adds a constant to z, reported as {cmd:_cons} in each {cmd:Nonlinear}
equation: the intercept shifts by b{sub:cons} g(q). Because of the fixed effects, the
constant itself is not identified in the linear part.

{phang}
{opt timefe} adds time fixed effects as period dummies (the first period is the base).
They are reported with {opt allcoef} and plotted by {cmd:xtpstrplot timeeffects}.

{phang}
{opt grid(# #)} sets the number of grid points for gamma and for each location. Gamma
runs on a log scale over [0.1, 100]/sd(q){c 94}m; the locations run over the 5th to 95th
percentiles of q. With m = 2 every ordered pair of locations is evaluated.

{phang}
{opt from(numlist)} gives starting values {it:gamma c1} (m = 1) or {it:gamma c1 c2}
(m = 2) and skips the grid. With r transitions give r such groups, in order. {opt fixed} evaluates the model at these values without
optimisation, which is how the results of other software can be reproduced exactly.

{phang}
{opt vce(cluster panelvar)}, the default, gives the cluster-robust sandwich covariance of
all parameters, including gamma and c. {opt vce(robust)} uses observation-level scores.

{phang}
{opt allcoef} displays the time effects. {opt notable} suppresses the table. {opt graph}
draws the estimated transition function ({cmd:xtpstrplot transition}).


{marker workflow}{...}
{title:The modelling cycle}

{phang2}1. {cmd:xtpstrtest y x1 x2 x3, threshold(q1 q2 q3) timefe ej}: tests homogeneity for each
candidate, recommends the transition variable, the order m and (with {opt ej}) the logistic or
exponential form.{p_end}
{phang2}2. {cmd:xtpstr y x1 x2 x3, threshold(q) switches(m) timefe}: estimates the PSTR.{p_end}
{phang2}3. Number of transitions: {cmd:xtpstr ..., transitions(auto)} runs the sequence of
Section 3.3.3 (levels 0.05, 0.025, 0.0125, ...). By hand: {cmd:estat remaining, wcb(499)}; if it
rejects, refit with {cmd:transitions(2)} and test again at a lower level; stop at the first r
for which the test does not reject.{p_end}
{phang2}4. {cmd:estat constancy, wcb(499)}, {cmd:estat homtrans}, {cmd:estat serial},
{cmd:estat csd}: further evaluation of the final model.{p_end}
{phang2}5. {cmd:estat transition}, {cmd:estat elasticity}, {cmd:xtpstrplot all}: interpretation.{p_end}


{marker output}{...}
{title:Interpreting the output}

{phang}
{bf:Lower regime (g = 0): beta0}: the coefficients when q is far below the location
(m = 1), or between c1 and c2 (m = 2). For regressors not in {opt regime()} this is the
only coefficient.

{phang}
{bf:Upper regime (g = 1): beta0 + beta1}: the coefficients in the other extreme regime,
with standard errors that include the covariance between b0 and b1. These are the numbers
reported in Table 11 of the paper.

{phang}
{bf:Exponential form}: the blocks are labelled {bf:Inner regime (g = 0)} (q close to c) and
{bf:Outer regime (g = 1)} (q far from c).

{phang}
{bf:Several transitions}: the blocks are {bf:All transitions at g = 0: beta0},
{bf:All transitions at g = 1: beta0 + sum beta_j}, then one block
{bf:Change with transition j: beta_j} and one {bf:Transition function j} block for each
transition. The effective coefficient at any point is b0 + sum{sub:j} b{sub:j} g{sub:j};
see {cmd:estat elasticity} and {cmd:xtpstrplot coef}.

{phang}
{bf:Change between regimes: beta1}: the difference between the regimes. Its z test asks
whether the coefficient differs between the regimes, given gamma and c. It is not a test of
homogeneity: under homogeneity gamma and c are not identified, so use {helpb xtpstrtest}.

{phang}
{bf:gamma}: the speed of the transition. A large gamma means an abrupt change (close to a
threshold model). Its scale depends on the units of q; the footnote reports
gamma sd(q){c 94}m, which is comparable across applications.

{phang}
{bf:c1} (and {bf:c2}): the location(s) of the transition, in the units of q. At q = c1
(m = 1) the coefficients are halfway between the regimes.

{phang}
The z statistics for gamma and c are reported for completeness. Inference on these
parameters is non-standard near gamma = 0 or when c is close to the edge of the data. A
warning is printed when c lies outside the 1st-99th percentiles of q.


{marker remarks}{...}
{title:Remarks and practical guidance}

{pstd}
{bf:Test first.} The PSTR is not identified when the data are homogeneous, so run
{helpb xtpstrtest} before estimating. The bootstrap versions ({opt wcb()}) have the most
reliable size; the paper recommends the wild cluster bootstrap.

{pstd}
{bf:Weak identification.} The concentrated sum of squares is often flat in gamma.
{cmd:xtpstrplot profile} shows the profiles in c and ln(gamma). A flat profile, a very large
gamma, or a location at the edge of the data means the transition is poorly identified;
then report the linear model or a threshold model. gamma is bounded above by
gamma sd(q){c 94}m = 1000 (sd(q){c 94}2 for the exponential form); at that value g is a step at
the resolution of the data, and without the bound NLS drifts towards gamma = infinity on a
flat objective without converging. A note is printed when the bound is reached. On the {cmd:Hansen99} data shipped with
this package (and with the R package PSTR), the profile falls monotonically towards the
lower edge of Tobin's Q, so the estimated location sits at the boundary; see
{help xtpstr_methods##hansen:the methods page}.

{pstd}
{bf:Starting values.} The grid makes the estimates independent of user-supplied starting
values. The R package PSTR 2.0.0 starts from user values or quantiles; in its own example
its optimiser stops at the starting point (see {help xtpstr_methods##hansen:the methods page}).
{cmd:xtpstr} reproduces the R results exactly when given the same point through
{opt from()} {opt fixed}.

{pstd}
{bf:Unbalanced panels} are allowed: the within transformation uses each unit's own mean.
Units with fewer than two observations are dropped. The theory in the paper assumes a
balanced panel with fixed T and large N.

{pstd}
{bf:What the model does not cover.} The PSTR assumes exogenous regressors and an exogenous
transition variable, and static dynamics. A lagged dependent variable gives inconsistent
estimates with fixed T (Nickell bias). Endogeneity, dynamics and cross-section dependence are
outside this command.


{marker examples}{...}
{title:Examples}

{pstd}Investment and Tobin's Q (Hansen 1999 data, 560 firms, 1974-1987){p_end}
{phang2}{cmd:. use xtpstr_hansen99, clear}{p_end}
{phang2}{cmd:. xtset cusip year}{p_end}

{pstd}Specification: candidates for q and the order m{p_end}
{phang2}{cmd:. xtpstrtest inva vala debta cfa sales, threshold(vala debta cfa sales) timefe graph}{p_end}

{pstd}Estimation with the recommended transition variable{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe}{p_end}

{pstd}Evaluation with the wild cluster bootstrap{p_end}
{phang2}{cmd:. estat constancy, wcb(199) seed(12345)}{p_end}
{phang2}{cmd:. estat remaining, wcb(199) seed(12345)}{p_end}

{pstd}Interpretation{p_end}
{phang2}{cmd:. estat transition}{p_end}
{phang2}{cmd:. estat elasticity}{p_end}
{phang2}{cmd:. xtpstrplot all, export(pstr_dashboard.png)}{p_end}

{pstd}Reproduce the R package PSTR (vignette point){p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe from(0.630021 0) fixed}{p_end}

{pstd}Two locations (m = 2), only two switching regressors{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(cfa) regime(cfa debta) switches(2)}{p_end}

{pstd}Logistic or exponential? Then the exponential PSTR{p_end}
{phang2}{cmd:. xtpstrtest inva vala debta cfa sales, threshold(vala) timefe ej}{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe form(exponential)}{p_end}

{pstd}Number of transitions: sequential procedure{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe}{p_end}
{phang2}{cmd:. estat remaining}{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe transitions(2)}{p_end}
{phang2}{cmd:. estat remaining}{p_end}

{pstd}Number of transitions: automatic sequence, and the choice of (m, r) by BIC{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe transitions(auto) rmax(3)}{p_end}
{phang2}{cmd:. matrix list e(rseq)}{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe transitions(auto) switches(auto) ic(bic)}{p_end}

{pstd}Two transitions in different variables, switching intercept{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala cfa) transitions(2) regintercept}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtpstr} stores the following in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of groups{p_end}
{synopt:{cmd:e(g_min)}, {cmd:e(g_avg)}, {cmd:e(g_max)}}observations per group{p_end}
{synopt:{cmd:e(m)}}order of the transition function{p_end}
{synopt:{cmd:e(r)}}number of transition functions{p_end}
{synopt:{cmd:e(ft)}}form: 1 logistic, 2 exponential{p_end}
{synopt:{cmd:e(gamma)}, {cmd:e(c1)}, {cmd:e(c2)}}parameters of transition 1{p_end}
{synopt:{cmd:e(gamma_}{it:j}{cmd:)}, {cmd:e(c1_}{it:j}{cmd:)}, {cmd:e(c2_}{it:j}{cmd:)}}parameters of transition {it:j} = 2, ..., 4{p_end}
{synopt:{cmd:e(alpha)}, {cmd:e(tau)}, {cmd:e(rmax)}}settings of {cmd:transitions(auto)}{p_end}
{synopt:{cmd:e(gamma_std)}, {cmd:e(gamma_std_}{it:j}{cmd:)}}gamma times sd(q){c 94}m (sd(q){c 94}2 for the exponential form){p_end}
{synopt:{cmd:e(rss)}}residual sum of squares (within){p_end}
{synopt:{cmd:e(rss_start)}}RSS at the starting values{p_end}
{synopt:{cmd:e(sigma2)}, {cmd:e(sigma)}}RSS/N and its square root{p_end}
{synopt:{cmd:e(ll)}}Gaussian log likelihood (concentrated in the fixed effects){p_end}
{synopt:{cmd:e(aic)}, {cmd:e(bic)}}ln(sigma2) + penalty x k / N{p_end}
{synopt:{cmd:e(k)}}number of estimated parameters{p_end}
{synopt:{cmd:e(converged)}, {cmd:e(iterations)}}NLS convergence and iterations{p_end}
{synopt:{cmd:e(q_min)}, {cmd:e(q_max)}, {cmd:e(q_p1)}, {cmd:e(q_p99)}, {cmd:e(q_sd)}}range of q{p_end}
{synopt:{cmd:e(N_clust)}}number of clusters{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtpstr}{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(indepvars)}, {cmd:e(regime)}, {cmd:e(threshold)}}variables{p_end}
{synopt:{cmd:e(qlist)}}transition variable of each transition{p_end}
{synopt:{cmd:e(zvars)}}names in the {cmd:Nonlinear} equations ({cmd:_cons} with {opt regintercept}){p_end}
{synopt:{cmd:e(form)}, {cmd:e(regintercept)}}{cmd:logistic}/{cmd:exponential}; switching intercept{p_end}
{synopt:{cmd:e(timefe)}, {cmd:e(timeeffects)}}time effects and their names{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}}panel and time variables{p_end}
{synopt:{cmd:e(vce)}, {cmd:e(vcetype)}, {cmd:e(clustvar)}}covariance estimator{p_end}
{synopt:{cmd:e(startmode)}}{cmd:joint} or {cmd:sequential} starting values (r >= 2){p_end}
{synopt:{cmd:e(rselect)}, {cmd:e(mselect)}}{cmd:auto} after {cmd:transitions(auto)} / {cmd:switches(auto)}{p_end}
{synopt:{cmd:e(seqtest)}, {cmd:e(ic)}}statistic of the sequence; information criterion{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}coefficients: equations {cmd:Linear} (b0 and time effects),
{cmd:Nonlinear}, {cmd:Nonlinear2}, ... (b{sub:j}), {cmd:Transition}, {cmd:Transition2}, ...
(gamma, c1 [c2]){p_end}
{synopt:{cmd:e(qstats)}}min, max, sd, p1, p99 of each transition variable{p_end}
{synopt:{cmd:e(V)}}sandwich covariance of all parameters{p_end}
{synopt:{cmd:e(start)}}starting values{p_end}
{synopt:{cmd:e(gridssr)}}grid of the first transition: gamma, c1, c2, RSS{p_end}
{synopt:{cmd:e(rseq)}}after {cmd:transitions(auto)}: m, r under H0, statistic, df1, df2, p, level, reject{p_end}
{synopt:{cmd:e(mrtable)}}after {cmd:transitions(auto)}: m, r(m), k, RSS, AIC, BIC, rmax reached{p_end}

{p2col 5 22 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}

{pstd}
The upper-regime coefficient of {it:x} is {cmd:lincom [Linear]x + [Nonlinear]x}.


{marker references}{...}
{title:References}

{phang}
Gonz{c a'}lez, A., T. Ter{c a:}svirta, D. van Dijk and Y. Yang. 2005, revised 2017.
Panel smooth transition regression models. CREATES Research Paper 2017-36, Aarhus
University; SSE/EFI Working Paper 604, Stockholm School of Economics.

{phang}
Hansen, B. E. 1999. Threshold effects in non-dynamic panels: estimation, testing, and
inference. {it:Journal of Econometrics} 93: 345-368. {browse "https://doi.org/10.1016/S0304-4076(99)00025-1":doi:10.1016/S0304-4076(99)00025-1}

{phang}
Ter{c a:}svirta, T. 1994. Specification, estimation, and evaluation of smooth transition
autoregressive models. {it:Journal of the American Statistical Association} 89: 208-218.
{browse "https://doi.org/10.1080/01621459.1994.10476462":doi:10.1080/01621459.1994.10476462}

{phang}
Fouquau, J., C. Hurlin and I. Rabaud. 2008. The Feldstein-Horioka puzzle: a panel smooth
transition regression approach. {it:Economic Modelling} 25: 284-299.
{browse "https://doi.org/10.1016/j.econmod.2007.06.008":doi:10.1016/j.econmod.2007.06.008}

{phang}
Escribano, A. and O. Jord{c a'}. 1999. Improved testing and specification of smooth transition
regression models. In {it:Nonlinear Time Series Analysis of Economic and Financial Data}, ed.
P. Rothman, 289-319. Boston: Kluwer.
{browse "https://doi.org/10.1007/978-1-4615-5129-4_14":doi:10.1007/978-1-4615-5129-4_14}

{phang}
Colletaz, G. and C. Hurlin. 2006. Threshold effects in the public capital productivity: an
international panel smooth transition approach. Working paper, LEO, University of Orl{c e'}ans;
HAL halshs-00008056.

{phang}
Yang, Y. 2026. {it:PSTR: Panel Smooth Transition Regression Modelling}. R package version 2.0.0.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}

{pstd}
A previous, unpublished Stata implementation of the PSTR model by Qunyong Wang
({cmd:xtstregress}, Stata China Users Group meeting, 2020) is acknowledged. {cmd:xtpstr} is
an independent implementation with a different interface and adds the bootstrap tests, the
specification procedure, unbalanced panels and the graphs.
{p_end}
