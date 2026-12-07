{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptr (overview)" "help xtptr"}{...}
{vieweralsosee "xtptr methods" "help xtptr_methods"}{...}
{vieweralsosee "xtptr postestimation" "help xtptr_postestimation"}{...}
{vieweralsosee "xtptrplot (graphs)" "help xtptrplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{viewerjumpto "Syntax" "xtptr##syntax"}{...}
{viewerjumpto "Description" "xtptr##description"}{...}
{viewerjumpto "Options" "xtptr##options"}{...}
{viewerjumpto "Interpreting the output" "xtptr##output"}{...}
{viewerjumpto "Remarks" "xtptr##remarks"}{...}
{viewerjumpto "Examples" "xtptr##examples"}{...}
{viewerjumpto "Stored results" "xtptr##results"}{...}
{viewerjumpto "References" "xtptr##references"}{...}
{viewerjumpto "Author" "xtptr##author"}{...}
{viewerjumpto "Also see" "xtptr##alsosee"}{...}
{title:Title}

{p2colset 5 14 16 2}{...}
{p2col:{bf:xtptr} {hline 2}}Panel threshold and panel kink regression with fixed effects:
any number of thresholds, unbalanced panels, multi-way fixed effects, wild (cluster)
bootstrap, heteroskedasticity-robust and grid-bootstrap confidence sets{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {bf:overview} {c |} {help xtptr_methods:methods} {c |} {help xtptr_postestimation:postestimation} {c |} {help xtptrplot:graphs}
{p_end}


{marker syntax}{...}
{title:Syntax}

{pstd}Threshold (jump) model, Hansen (1999):

{p 8 15 2}
{cmd:xtptr} {depvar} [{indepvars}] {ifin}{cmd:,}
{opth rx(varlist)} {opth qx(varname)} [{it:options}]

{pstd}Kink (continuous threshold) model, Zhang, Zhou and Jiang (2017); Hansen (2017):

{p 8 15 2}
{cmd:xtptr} {depvar} [{indepvars}] {ifin}{cmd:,}
{opth kink(varname)} [{it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opth rx(varlist)}}regressors whose coefficients change with the regime{p_end}
{p2coldent:* {opth qx(varname)}}threshold variable q_it{p_end}
{p2coldent:* {opth kink(varname)}}kink variable x_it (kink model; replaces {opt rx()} and {opt qx()}){p_end}
{synopt:{opt th:num(#)}}number of thresholds; default {cmd:thnum(1)}; any number{p_end}
{synopt:{opt sel:ect(rule)}}choose the number of thresholds: {cmd:seq}, {cmd:bic}, {cmd:aic}, {cmd:hq}, {cmd:bic2}, {cmd:bic3}{p_end}
{synopt:{opt max:th(#)}}largest number of thresholds tried by {opt select()}; default 3{p_end}
{synopt:{opt norefine}}do not refine the sequential estimates (Hansen 1999, eqs. 19-20){p_end}
{synopt:{opt trans:form(type)}}{cmd:within} (default) or {cmd:hansen} (within, last period deleted){p_end}
{synopt:{opth abs:orb(varlist)}}further fixed effects (time, sector-year, ...), exact for unbalanced panels{p_end}

{syntab:Grid}
{synopt:{opt grid(#|distinct)}}number of grid points (default 400) or every distinct value{p_end}
{synopt:{opth trim(numlist)}}trimming fraction for each threshold; default 0.01 (kink: 0.05){p_end}
{synopt:{opt gridr:ange(# #)}}kink model: equally spaced grid between two values{p_end}

{syntab:Tests and bootstrap}
{synopt:{opth reps(numlist)}}bootstrap replications for each test; default 300; {cmd:reps(0)} skips the tests{p_end}
{synopt:{opt boot:strap(scheme)}}{cmd:resid}, {cmd:wild} or {cmd:wildcluster}; see {help xtptr##boot:defaults}{p_end}
{synopt:{opt bw:eight(type)}}wild weights: {cmd:rademacher}, {cmd:mammen}, {cmd:webb}, {cmd:normal}, {cmd:gamma}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt sig:level(#)}}level of the sequential tests with {cmd:select(seq)}; default 0.05{p_end}
{synopt:{opt kinkt:est(type)}}kink model: {cmd:wald} (default) or {cmd:f}, the statistic reported first{p_end}

{syntab:Confidence sets and inference}
{synopt:{opt ci(type)}}threshold confidence set: {cmd:lr} (default), {cmd:lrhet}, {cmd:gridboot}; kink model: {cmd:lr} or {cmd:boot}{p_end}
{synopt:{opt gbr:eps(#)}}grid-bootstrap replications at each point; default 199{p_end}
{synopt:{opt gbp:oints(#)}}grid-bootstrap evaluation points; default 10{p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt vce(vcetype)}}{cmd:conventional}, {cmd:robust} or {cmd:cluster} {it:clustvar}; kink default: cluster on the panel{p_end}

{syntab:Reporting}
{synopt:{opt nolog}}suppress the progress display{p_end}
{synopt:{opt graph}}draw the {help xtptrplot} dashboard after estimation{p_end}
{synoptline}
{p 4 6 2}* Either {opt rx()} and {opt qx()} or {opt kink()} is required.{p_end}
{p 4 6 2}The data must be {cmd:xtset} with a panel and a time variable. Time-series
operators are allowed in all variable lists.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptr} estimates the fixed-effects panel threshold regression of Hansen (1999),

{p 8 8 2}
y_it = u_i + x_it'b + r_it'd_1 1(q_it < g_1) +
r_it'd_2 1(g_1 {c 0xb2} q_it < g_2) + ... + r_it'd_(m+1) 1(q_it {c 0xb3} g_m) + e_it,

{pstd}
and the fixed-effects panel kink regression of Zhang, Zhou and Jiang (2017),

{p 8 8 2}
y_it = u_i + b_-(x_it - g)_- + b_+(x_it - g)_+ + z_it'c + e_it.

{pstd}
It extends {cmd:xthreg} (Wang 2015) in several ways:

{p2colset 8 12 14 2}{...}
{p2col:1.}any number of thresholds, estimated sequentially with refinement (Hansen 1999 Sec. 5; Bai 1997),
with the number chosen by sequential bootstrap tests or by the information criteria of
Gonzalo and Pitarakis (2002);{p_end}
{p2col:2.}unbalanced panels, wild and wild cluster bootstrap tests (MacKinnon and Webb 2017)
with Rademacher, Mammen, Webb, normal or Gamma weights;{p_end}
{p2col:3.}further fixed effects through {opt absorb()};{p_end}
{p2col:4.}three confidence sets for each threshold: the LR inversion of Hansen (1999),
the heteroskedasticity-corrected LR of Hansen (2000), and the grid bootstrap of
Hidalgo, Lee and Seo (2019);{p_end}
{p2col:5.}the panel kink model with the threshold in {cmd:e(b)}, its sandwich variance,
the sup-Wald test of Zhang, Zhou and Jiang (2017), the sup-F test of Hansen (2017),
and the bootstrap confidence set of Hansen (2017, Algorithm 2);{p_end}
{p2col:6.}a test of continuity (kink against jump), {helpb xtptr_postestimation:estat continuity},
labelled as a research extension.{p_end}
{p2colreset}{...}

{pstd}
With {cmd:transform(hansen)} the command reproduces the published results of
Hansen (1999) to every printed digit; see {help xtptr_methods##validation:validation}.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opth rx(varlist)} lists the regressors r_it whose coefficients differ across regimes.
The {it:indepvars} keep one coefficient in every regime. A variable cannot be in both.

{phang}
{opth qx(varname)} is the threshold variable q_it. It may also appear in {it:indepvars}
or {opt rx()}.

{phang}
{opth kink(varname)} fits the kink model in x_it = {it:varname}. The regression function
is continuous at the threshold g, and only the slope changes. g is estimated with the
slopes and reported with a standard error.

{phang}
{opt thnum(#)} fixes the number of thresholds. {cmd:thnum(0)} fits the linear fixed-effects
model and reports only the tests. Any number is allowed. In practice the sample in each
regime limits it.

{phang}
{opt select(rule)} chooses the number of thresholds up to {opt maxth()}. {cmd:seq} applies
the bootstrap tests F_1, F_2, ... in turn and stops at the first test whose
p-value is at least {opt siglevel()} (Hansen 1999 Sec. 5). {cmd:bic}, {cmd:aic}, {cmd:hq},
{cmd:bic2} and {cmd:bic3} minimise the criterion IC(m) of Gonzalo and Pitarakis (2002,
eqs. 27-29). The criteria need no bootstrap.

{phang}
{opt norefine} keeps the sequential estimates. By default each threshold is
re-estimated with the others fixed until no threshold moves (Hansen 1999, eqs. 19-20;
Bai 1997).

{phang}
{opt transform(type)} sets the fixed-effects transformation. {cmd:within} (default)
subtracts unit means and is valid for unbalanced panels. {cmd:hansen} also deletes the last
period of each unit, as in Hansen's (1999) code. Use it to reproduce his tables. It
needs at least three periods per unit and the {cmd:resid} bootstrap.

{phang}
{opth absorb(varlist)} adds further fixed effects, for example {cmd:absorb(year)} for
two-way effects. They are removed by alternating projections, which is exact for unbalanced
panels. The degrees of freedom they use enter N_eff.

{dlgtab:Grid}

{phang}
{opt grid(#|distinct)} sets the threshold grid. With a number, the grid follows Hansen's
code: quantiles of the distinct values of q between the trimming fractions (400 by default).
{cmd:grid(distinct)} uses every distinct value. For the kink model it is the number of
equally spaced points.

{phang}
{opth trim(numlist)} sets the trimming fraction for each threshold. The last value is
recycled, so {cmd:trim(0.01 0.01 0.05)} reproduces Hansen (1999). Grid points next to an
estimated threshold are excluded in the same way.

{phang}
{opt gridrange(# #)} sets the kink grid as equally spaced points between the two values.
Hansen (2017) uses {cmd:gridrange(10 70) grid(601)}.

{marker boot}{...}
{dlgtab:Tests and bootstrap}

{phang}
{opth reps(numlist)} sets the bootstrap replications for F_1, F_2, ... (one value
per test, the last recycled), or for the kink tests. Each replication reruns the whole
sequential search on data generated under the null.
The F, sup-Wald and sup-F statistics have no standard distribution, because the
threshold (or kink point) is not identified under the null (Hansen 1996). Their p-values
and critical values therefore come only from the bootstrap: with {cmd:reps(0)} the
statistics are still shown, but the p-value and critical-value columns are missing
({cmd:.}) and a note under the table says so.

{phang}
{opt bootstrap(scheme)} chooses how the data are generated under the null.
{cmd:resid} resamples the residual vectors of whole units, as in Hansen (1999). It needs a
balanced panel and is the default with {cmd:transform(hansen)}.
{cmd:wild} multiplies each residual by an independent weight.
{cmd:wildcluster} uses one weight per unit. It keeps any dependence and heteroskedasticity
within units and is the default for {cmd:transform(within)}. The kink model uses
{cmd:wild} with normal weights by default, as in Zhang, Zhou and Jiang (2017).

{phang}
{opt bweight(type)} sets the distribution of the wild weights. The default is
{cmd:rademacher}, or {cmd:webb} when there are fewer than 12 units
(MacKinnon and Webb 2017). The kink default is {cmd:normal}. {cmd:gamma} draws
Gamma(4, 1/2) - 2 (Liu 1988).

{phang}
{opt siglevel(#)} is the level at which {cmd:select(seq)} rejects; default 0.05.

{phang}
{opt kinktest(type)} chooses which kink statistic is reported first. Both are always
computed.

{dlgtab:Confidence sets and inference}

{phang}
{opt ci(type)} chooses the confidence set for each threshold.
{cmd:lr} inverts LR(g) against c(a) = -2 log(1 - sqrt(level)) (Hansen 1999, eq. 13).
{cmd:lrhet} divides LR(g) by the scale estimate eta-hat{c 0xb2} (Hansen 2000, Sec. 3.4).
It is valid under heteroskedasticity.
{cmd:gridboot} compares LR(g)/xi-hat with the grid-bootstrap quantile curve
(Hidalgo, Lee and Seo 2019, Sec. 4.1). It is valid whether the true model has a jump or
a kink. For the kink model, {cmd:lr} inverts F_n(g) against the chi-squared(1) critical
value (Hansen 2017, eq. 13) and {cmd:boot} uses the bootstrap critical value of his Algorithm 2.
The full set {c -(}g: statistic < critical value{c )-} is kept in {cmd:e(LR}{it:j}{cmd:)}. When it is
a union of disjoint intervals, the table shows its hull and the number of pieces.

{phang}
{opt gbreps(#)} and {opt gbpoints(#)} set the grid bootstrap: replications at each
evaluation point and the number of points. The quantile curve is interpolated linearly
between the points.

{phang}
{opt vce(vcetype)} sets the coefficient standard errors given the thresholds: conventional
(Hansen 1999), robust (HC0, as in Hansen's {cmd:thresh} code), or clustered. For the kink
model, V = G^-1SG^-1 includes the threshold, and the default is clustered by unit.

{phang}
{opt level(#)}; see {helpb estimation options##level():[R] estimation options}.

{dlgtab:Reporting}

{phang}
{opt nolog} suppresses the progress dots. {opt graph} draws {cmd:xtptrplot all}.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Header.} N_eff = N - n - (absorbed df) is the divisor of sigma2 = SSR/N_eff.
With {cmd:transform(hansen)}, N counts the observations used after the last period of each
unit is deleted.

{pstd}
{bf:Threshold estimates.} For each threshold the table shows: the estimate; the bounds
of the confidence set; the number of disjoint pieces of that set; and the SSR of the
final model. Hansen (1999) reports the hull, which is shown here as Lower and Upper.
The full set is in {cmd:e(LR}{it:j}{cmd:)}.

{pstd}
{bf:Tests.} Row "m-1 vs m" tests m-1 thresholds against m:
F_m = (SSR_(m-1) - SSR_m)/sigma2_m (Hansen 1999, eqs. 12 and 21). It is
followed by the bootstrap p-value and the 10%, 5% and 1% critical values. Under the null the
threshold is not identified, so F_m has no standard distribution. Use the
bootstrap p-value, never a chi-squared table.

{pstd}
{bf:Coefficients.} Rows are grouped as "Regime-independent", then "Regime 1: q < g1", and
so on. The t statistics use N_eff - k degrees of freedom. They are conditional on the
estimated thresholds, which is valid asymptotically because the thresholds are
super-consistent (Hansen 1999, Sec. 3.3).

{pstd}
{bf:Kink model.} "slope below" and "slope above" are b_- and b_+. "gamma" is
the kink point, with a standard error from the joint sandwich, which converges at the usual
root-n rate. The line under the table gives the inverted F_n(g) set (Hansen 2017).
The test table reports the sup-Wald test of H0: b_- = b_+ (Zhang, Zhou and Jiang
2017, eq. 2.5) and the sup-F test of Hansen (2017). Both use bootstrap p-values.


{marker remarks}{...}
{title:Remarks / practical guidance}

{pstd}
{bf:Which transformation?} Use the default {cmd:within} for unbalanced panels and for new
work; it matches {cmd:xthreg}. Use {cmd:transform(hansen)} to reproduce Hansen (1999).

{pstd}
{bf:Which bootstrap?} {cmd:resid} is Hansen's scheme. It assumes errors that are
independent of the regressors. Under heteroskedasticity, the homoskedastic F statistic has a
wider null distribution, so prefer {cmd:wildcluster}. It is often more conservative.

{pstd}
{bf:Which confidence set?} The LR set assumes conditional homoskedasticity. When
xi-hat (shown with {cmd:ci(lrhet)} and {cmd:ci(gridboot)}) is far from 1, use {cmd:lrhet} or
{cmd:gridboot}. Long, flat LR profiles mean the threshold is weakly identified. The set
then covers much of the grid, and the coefficient estimates matter more than the
location of g.

{pstd}
{bf:How many thresholds?} {cmd:select(seq)} controls the size of each test.
{cmd:select(bic)} is consistent and needs no bootstrap (Gonzalo and Pitarakis 2002).
The two can disagree in small samples. Report both.

{pstd}
{bf:Trimming.} Each regime needs enough observations. Raise {opt trim()} for later
thresholds, as Hansen (1999) does for the third (0.05).

{pstd}
{bf:Kink or jump?} If theory implies a continuous effect (debt and growth, say), fit
{opt kink()} and test continuity with {helpb xtptr_postestimation:estat continuity}.
Hansen (2017, Sec. 2) notes that this test is an open problem; the bootstrap version here
is a research extension.

{pstd}
{bf:Not covered.} Dynamic panels with lagged dependent variables (use GMM threshold
methods), endogenous threshold variables, and the CT homogeneity test of Lee and Wang (2024).
They are outside the scope of this command; see {help xtptr_methods##limits:limitations}.


{marker examples}{...}
{title:Examples}

{pstd}Setup: Hansen (1999) investment data, 565 firms, 1973-1987{p_end}
{phang2}{cmd:. use xtptr_invest, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. gen q1 = L.q}{p_end}
{phang2}{cmd:. gen q2 = q1^2}{p_end}
{phang2}{cmd:. gen q3 = q1^3}{p_end}
{phang2}{cmd:. gen d1 = L.debt}{p_end}
{phang2}{cmd:. gen qd1 = q1*d1}{p_end}
{phang2}{cmd:. gen c1 = L.cf}{p_end}

{pstd}Replicate Hansen (1999): three thresholds, his transformation and bootstrap{p_end}
{phang2}{cmd:. xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(3) trim(0.01 0.01 0.05) transform(hansen) reps(300) seed(12345)}{p_end}

{pstd}Number of thresholds by BIC, wild cluster bootstrap, robust standard errors{p_end}
{phang2}{cmd:. xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) select(bic) maxth(3) bootstrap(wildcluster) reps(200) vce(robust) seed(1)}{p_end}
{phang2}{cmd:. estat ic}{p_end}

{pstd}Heteroskedasticity-robust and grid-bootstrap confidence sets{p_end}
{phang2}{cmd:. xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(2) ci(lrhet) vce(robust) reps(0)}{p_end}
{phang2}{cmd:. xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(1) ci(gridboot) gbreps(199) reps(0) seed(3)}{p_end}

{pstd}Two-way fixed effects{p_end}
{phang2}{cmd:. xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) absorb(year) reps(200) seed(2)}{p_end}

{pstd}Panel kink in Tobin's q, with continuity test and graphs{p_end}
{phang2}{cmd:. xtptr inv d1 c1, kink(q1) reps(199) seed(2)}{p_end}
{phang2}{cmd:. estat continuity, reps(199) seed(4)}{p_end}
{phang2}{cmd:. xtptrplot all}{p_end}

{pstd}The full worked example, with every graph, is in {cmd:xtptr_example.do}
({cmd:net get xtptr}).{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtptr} stores the following in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}observations used in the regression{p_end}
{synopt:{cmd:e(N_g)}}number of units{p_end}
{synopt:{cmd:e(N_reg)}}rows of the transformed regression{p_end}
{synopt:{cmd:e(N_eff)}}N - n - absorbed df (divisor of sigma2){p_end}
{synopt:{cmd:e(df_a)}}degrees of freedom absorbed by {opt absorb()}{p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom{p_end}
{synopt:{cmd:e(rss)}}SSR of the fitted model{p_end}
{synopt:{cmd:e(sigma2)}}SSR / N_eff{p_end}
{synopt:{cmd:e(nth)}}number of thresholds in the fitted model{p_end}
{synopt:{cmd:e(gamma}{it:j}{cmd:)}}threshold j{p_end}
{synopt:{cmd:e(F}{it:m}{cmd:)}, {cmd:e(p}{it:m}{cmd:)}}test statistic F_m and its bootstrap p-value{p_end}
{synopt:{cmd:e(ngrid)}}number of grid points{p_end}
{synopt:{cmd:e(g_min)}, {cmd:e(g_avg)}, {cmd:e(g_max)}}observations per unit{p_end}
{synopt:{cmd:e(level)}, {cmd:e(siglevel)}}confidence level, sequential test level{p_end}
{p2col 5 22 26 2: Kink model only}{p_end}
{synopt:{cmd:e(supW)}, {cmd:e(pW)}}sup-Wald statistic and bootstrap p-value{p_end}
{synopt:{cmd:e(supF)}, {cmd:e(pF)}}sup-F statistic and bootstrap p-value{p_end}
{synopt:{cmd:e(cvW90)} ... {cmd:e(cvF99)}}bootstrap critical values{p_end}
{synopt:{cmd:e(gam_lo)}, {cmd:e(gam_hi)}}confidence set for the kink point{p_end}
{synopt:{cmd:e(gam_pieces)}}number of disjoint pieces of that set{p_end}
{synopt:{cmd:e(crit)}}critical value used for that set{p_end}
{synopt:{cmd:e(kreps)}}bootstrap replications{p_end}
{synopt:{cmd:e(nW)}}grid points where W(g) is evaluated (G positive definite){p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtptr}{p_end}
{synopt:{cmd:e(model)}}{cmd:jump} or {cmd:kink}{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(indepvars)}}dependent and regime-independent variables{p_end}
{synopt:{cmd:e(rx)}, {cmd:e(qx)}, {cmd:e(kinkvar)}}regime-dependent, threshold and kink variables{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}}panel and time variables{p_end}
{synopt:{cmd:e(transform)}, {cmd:e(absorb)}}transformation and absorbed effects{p_end}
{synopt:{cmd:e(bootstrap)}, {cmd:e(bweight)}}bootstrap scheme and weights{p_end}
{synopt:{cmd:e(ci)}, {cmd:e(select)}, {cmd:e(refine)}}confidence set, selection rule, refinement{p_end}
{synopt:{cmd:e(vce)}, {cmd:e(vcetype)}, {cmd:e(clustvar)}}variance type{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficients (equations {cmd:Common}, {cmd:Regime1}, ...; kink: {cmd:Kink}, {cmd:Common}, {cmd:Threshold}) and variance{p_end}
{synopt:{cmd:e(thresholds)}}one row per threshold: gamma, lower, upper, pieces, ssr, xi, gridpos{p_end}
{synopt:{cmd:e(Ftest)}}one row per test: F, p, cv90, cv95, cv99, ssr, reps{p_end}
{synopt:{cmd:e(bootF}{it:m}{cmd:)}}bootstrap draws of F_m{p_end}
{synopt:{cmd:e(LR}{it:j}{cmd:)}}grid, LR statistic (scaled by xi with lrhet/gridboot), critical value{p_end}
{synopt:{cmd:e(GB}{it:j}{cmd:)}}grid-bootstrap points and quantiles{p_end}
{synopt:{cmd:e(IC)}}m, SSR, log sigma2, BIC, AIC, HQ, BIC2, BIC3{p_end}
{synopt:{cmd:e(regshare)}}period and share of units in each regime{p_end}
{synopt:{cmd:e(tgrid)}}threshold grid{p_end}
{synopt:{cmd:e(kfit)}}kink: x, fitted kink function, pointwise band{p_end}
{synopt:{cmd:e(Wg)}}kink: grid and Wald statistic W(g){p_end}
{synopt:{cmd:e(bootW)}, {cmd:e(bootF)}}kink: bootstrap draws{p_end}

{p2col 5 22 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker references}{...}
{title:References}

{phang}
Bai, J. 1997. Estimating multiple breaks one at a time. {it:Econometric Theory} 13: 315-352.
{browse "https://doi.org/10.1017/S0266466600005831":doi:10.1017/S0266466600005831}.

{phang}
Gonzalo, J., and J.-Y. Pitarakis. 2002. Estimation and model selection based inference in
single and multiple threshold models. {it:Journal of Econometrics} 110: 319-352.
{browse "https://doi.org/10.1016/S0304-4076(02)00098-2":doi:10.1016/S0304-4076(02)00098-2}.

{phang}
Hansen, B. E. 1996. Inference when a nuisance parameter is not identified under the null
hypothesis. {it:Econometrica} 64: 413-430.
{browse "https://doi.org/10.2307/2171789":doi:10.2307/2171789}.

{phang}
Hansen, B. E. 1999. Threshold effects in non-dynamic panels: Estimation, testing, and
inference. {it:Journal of Econometrics} 93: 345-368.
{browse "https://doi.org/10.1016/S0304-4076(99)00025-1":doi:10.1016/S0304-4076(99)00025-1}.

{phang}
Hansen, B. E. 2000. Sample splitting and threshold estimation. {it:Econometrica} 68: 575-603.
{browse "https://doi.org/10.1111/1468-0262.00124":doi:10.1111/1468-0262.00124}.

{phang}
Hansen, B. E. 2017. Regression kink with an unknown threshold. 
{it:Journal of Business & Economic Statistics} 35: 228-240.
{browse "https://doi.org/10.1080/07350015.2015.1073595":doi:10.1080/07350015.2015.1073595}.

{phang}
Hidalgo, J., J. Lee, and M. H. Seo. 2019. Robust inference for threshold regression models.
{it:Journal of Econometrics} 210: 291-309.
{browse "https://doi.org/10.1016/j.jeconom.2019.01.008":doi:10.1016/j.jeconom.2019.01.008}.

{phang}
Liu, R. Y. 1988. Bootstrap procedures under some non-i.i.d. models. {it:Annals of Statistics}
16: 1696-1708.
{browse "https://doi.org/10.1214/aos/1176351062":doi:10.1214/aos/1176351062}.

{phang}
MacKinnon, J. G., and M. D. Webb. 2017. Wild bootstrap inference for wildly different
cluster sizes. {it:Journal of Applied Econometrics} 32: 233-254.
{browse "https://doi.org/10.1002/jae.2508":doi:10.1002/jae.2508}.

{phang}
Mammen, E. 1993. Bootstrap and wild bootstrap for high dimensional linear models.
{it:Annals of Statistics} 21: 255-285.
{browse "https://doi.org/10.1214/aos/1176349025":doi:10.1214/aos/1176349025}.

{phang}
Wang, Q. 2015. Fixed-effect panel threshold model using Stata. {it:Stata Journal} 15: 121-134.
{browse "https://doi.org/10.1177/1536867X1501500108":doi:10.1177/1536867X1501500108}.

{phang}
Webb, M. D. 2023. Reworking wild bootstrap-based inference for clustered errors.
{it:Canadian Journal of Economics} 56: 839-858.
{browse "https://doi.org/10.1111/caje.12661":doi:10.1111/caje.12661}.

{phang}
Zhang, Y., Q. Zhou, and L. Jiang. 2017. Panel kink regression with an unknown threshold.
{it:Economics Letters} 157: 116-121.
{browse "https://doi.org/10.1016/j.econlet.2017.05.033":doi:10.1016/j.econlet.2017.05.033}.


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
xtptr pages: {help xtptr:overview}, {help xtptr_methods:methods (equations, step map, validation)},
{help xtptr_postestimation:postestimation (estat continuity, estat ic, estat regimes, predict)},
{help xtptrplot:xtptrplot (graphs)}
{p_end}
{psee}
Related: {help xtreg}, {help xthreg} (if installed)
{p_end}
