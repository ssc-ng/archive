{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtmiv methods" "help xtmiv_methods"}{...}
{vieweralsosee "xtfdls" "help xtfdls"}{...}
{vieweralsosee "xtpvarqml" "help xtpvarqml"}{...}
{vieweralsosee "xtmivcompare" "help xtmivcompare"}{...}
{vieweralsosee "xtmivplot" "help xtmivplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtabond" "help xtabond"}{...}
{vieweralsosee "[XT] xtdpd" "help xtdpd"}{...}
{vieweralsosee "[R] ivregress" "help ivregress"}{...}
{viewerjumpto "Syntax" "xtmiv##syntax"}{...}
{viewerjumpto "The package" "xtmiv##package"}{...}
{viewerjumpto "Description" "xtmiv##description"}{...}
{viewerjumpto "Options" "xtmiv##options"}{...}
{viewerjumpto "Interpreting the output" "xtmiv##output"}{...}
{viewerjumpto "Remarks" "xtmiv##remarks"}{...}
{viewerjumpto "Stored results" "xtmiv##results"}{...}
{viewerjumpto "Examples" "xtmiv##examples"}{...}
{viewerjumpto "Validation" "xtmiv##validation"}{...}
{viewerjumpto "References" "xtmiv##references"}{...}
{viewerjumpto "Author" "xtmiv##author"}{...}
{viewerjumpto "Also see" "xtmiv##alsosee"}{...}
{title:Title}

{phang}
{bf:xtmiv} {hline 2} Modified instrumental-variable (MIV) estimation of dynamic panel AR(p) and VAR(p)
equations with fixed effects

{pstd}{it:Pages:} {bf:xtmiv} {c |} {help xtmiv_methods:methods} {c |} {help xtfdls} {c |} {help xtpvarqml}
{c |} {help xtmivcompare} {c |} {help xtmivplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtmiv} {depvar} [{it:regressors}] {ifin} [{cmd:,} {it:options}]

{pstd}
{it:regressors} are other variables of the VAR written with lag operators, for example
{cmd:L.x}, {cmd:L(1/2).x} or {cmd:L2.z}. The lags of {it:depvar} itself are set by {opt lags()}.
A variable written without an operator enters at lag 0 (an extension, see {help xtmiv##remarks:Remarks}).

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt l:ags(#)}}autoregressive order p of {it:depvar}; default {cmd:1}{p_end}
{synopt:{opt est:imator(name)}}{cmd:miv} (default), {cmd:iv}, {cmd:ahl} (Anderson-Hsiao, level
instruments) or {cmd:ahd} (Anderson-Hsiao, difference instruments){p_end}
{synopt:{opt set:s(#|max)}}number m of differencing lengths d = 1..m stacked in MIV-m; default {cmd:1}{p_end}
{synopt:{opt maxs:ets(#)}}cap used by {cmd:sets(max)}; default {cmd:20}{p_end}
{synopt:{opt tdem:ean}}remove time effects by cross-sectional demeaning (Remark 1 of the paper){p_end}
{syntab:Inference}
{synopt:{opt vce(vcetype)}}{cmd:conventional} (default for miv and iv), {cmd:robust} (clustered by
unit; default for ahl and ahd) or {cmd:bootstrap} (unit bootstrap){p_end}
{synopt:{opt r:eps(#)}}bootstrap replications; default {cmd:999}{p_end}
{synopt:{opt seed(#)}}random-number seed for the bootstrap{p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{syntab:Reporting}
{synopt:{opt gr:aph}}draw the coefficient plot ({helpb xtmivplot} {cmd:coef}){p_end}
{synopt:{opt notab:le}}suppress the table{p_end}
{synoptline}
{pstd}
The data must be {helpb xtset}. Unbalanced panels are allowed: every row that has all the lags it
needs is used.


{marker package}{...}
{title:The package}

{pstd}
{cmd:xtmiv} is the main command of a package for short dynamic panels with fixed effects. It is
built around the modified IV estimator of Mehic & Nordstr{c o:}m (2026) and the estimators that the
paper uses as benchmarks:

{p2colset 5 22 24 2}{...}
{p2col:{helpb xtmiv}}MIV-m, IV, Anderson-Hsiao (levels and differences, with the Phillips-Han
2015 analytic variance){p_end}
{p2col:{helpb xtfdls}}first-difference least squares (FDLS), first-difference GMM, double-difference
least squares for incidental trends, exogenous regressors and panel unit-root tests
(Han & Phillips 2010){p_end}
{p2col:{helpb xtpvarqml}}fixed-effects quasi maximum likelihood estimation of a panel VAR(1)
(Binder, Hsiao & Pesaran 2005), with impulse responses{p_end}
{p2col:{helpb xtmivcompare}}MIV-m next to IV, Anderson-Hsiao, FDLS, FE-QML, LSDV, the Hahn-Kuersteiner
corrected LSDV and Arellano-Bond / Blundell-Bond GMM on the same data{p_end}
{p2col:{helpb xtmivplot}}coefficient, differencing-set, bootstrap, comparison and impulse-response graphs{p_end}
{p2colreset}{...}

{pstd}
{help xtmiv_methods:{bf:xtmiv methods}} maps every block of code to the equation it implements.


{marker description}{...}
{title:Description}

{pstd}
In the panel VAR(p) {it:y_it = mu_i + sum_s Phi_s y_i,t-s + e_it}, the fixed effect is removed by
first differencing. The level differences {it:z} = {it:y_t-s} - {it:y_t-L}, with L = p + d, are
valid instruments for the lagged levels. The plain IV estimator (eq. 21) is

{p 8 8 2}phi_IV = (Z'X)^-1 Z'Y + e1,

{pstd}
where Y is the first difference of {it:depvar} and X holds the lagged levels. Mehic & Nordstr{c o:}m
show that replacing Z'X by Z'Z + D + B keeps the estimator asymptotically unbiased when either N or
T grows large and avoids the weak-instrument problem of the IV and GMM estimators near a unit root.
Here D and B are the cross-product corrections of eqs. (25)-(26). This gives the MIV estimator
(eq. 29)

{p 8 8 2}phi_MIV = (Z'Z + D + B)^-1 Z'Y + e1.

{pstd}
For a pure AR(p), B = 0 and D = -1/2 diag(Z'Z) 1' (eq. 16). For an AR(1) with d = 1, MIV is the FDLS
estimator of Han & Phillips (2010). MIV-m stacks the moment conditions of the differencing lengths
d = 1..m (Remark 7, following Han, Phillips & Sul 2014); each d uses all rows t = p + d + 1..T for which its instruments exist. Larger m
uses more information, and the paper's simulations show the root mean squared error falling with m.

{pstd}
{cmd:estimator(ahl)} and {cmd:estimator(ahd)} give the Anderson-Hsiao (1981, 1982) estimators: the
first difference of {it:depvar} on its lagged first difference, instrumented by the level
y_t-2 or by the difference y_t-2 - y_t-3. For the AR(1), the footer also reports the fixed-T analytic
standard error of Phillips & Han (2015).


{marker options}{...}
{title:Options}

{phang}
{opt lags(#)} sets p, the number of lags of {it:depvar}. The lags 1..p of {it:depvar} are always in
the equation. Lags of the other variables come from {it:regressors}, and p is raised to the longest
lag written there.

{phang}
{opt estimator(name)} chooses the estimator. {cmd:miv} is eq. (29); {cmd:iv} is eq. (21) with the same
instruments; {cmd:ahl} and {cmd:ahd} are the Anderson-Hsiao estimators.

{phang}
{opt sets(#|max)} sets m, the number of differencing lengths. {cmd:sets(1)} is MIV-1 (the paper's
eq. 29 with d = 1); {cmd:sets(3)} is MIV-3. {cmd:sets(max)} uses d = 1..T-p-1, capped by
{opt maxsets()}. A value above the feasible maximum is reduced to it, with a note.

{phang}
{opt tdemean} subtracts the cross-sectional mean of every variable at each period before
estimation. This removes common time effects (Remark 1).

{phang}
{opt vce(conventional)} is the sandwich sigma^2 Q (Z'Z) Q' of Theorems 2-3, with sigma^2 estimated
from the first differences of the level residuals. For an AR(p) this is the paper's approximation,
with small size distortions even for T - p - 1 = 1 (Section 3, Table 3). {opt vce(robust)} clusters
by unit, with no small-sample factor, and allows heteroskedasticity (Remark 3).
{opt vce(bootstrap)} resamples units with replacement and re-solves the estimating equations. The
paper requires it for a VAR with fixed T (Theorem 3) and for an I(1) system (Proposition 1), and uses
it in its applications.

{phang}
{opt reps(#)} and {opt seed(#)} control the bootstrap. {opt level(#)} sets the confidence level.

{phang}
{opt graph} calls {helpb xtmivplot} {cmd:coef} after estimation. {opt notable} suppresses the
table.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The header gives the number of rows of the d = 1 equation ({it:Number of obs}), the number of units,
the range of T per unit, the stacked number of rows over d = 1..m, the lag order, the number of
variables K, and sigma^2 (the error variance used by the conventional variance).

{pstd}
The table lists the AR coefficients of {it:depvar} and then the other regressors. Stars mark
p < 0.10, 0.05 and 0.01. Inference uses the normal distribution.

{pstd}
The {it:Long run} block reports two things. The first is the sum of the AR coefficients, with the z
statistic for the hypothesis that it equals one: a large negative z is evidence of mean reversion.
The second, when the sum is below one, is the long-run multiplier of each other variable,
(sum of its coefficients)/(1 - sum of AR coefficients). Its standard error comes from the delta
method.

{pstd}
The footer states the variance used. For the Anderson-Hsiao AR(1) it also gives the Phillips-Han (2015)
analytic standard error.


{marker remarks}{...}
{title:Remarks}

{pstd}
{it:Which m?} The paper's simulations recommend a parsimonious choice: two sets when T = 10 and
three when T = 20 capture most of the gain, and more stacking adds little and raises sensitivity
to time-varying variance (Section III).
{helpb xtmivplot} {cmd:sets} shows how much the estimate moves with m.

{pstd}
{it:Which variance?} For an AR(p), the conventional variance is adequate (Table 3 of the paper).
For a VAR with short T, or for nonstationary data, use {cmd:vce(bootstrap)}: the conventional
formula then misses terms that cannot be estimated (Theorem 3, Proposition 1). {cmd:vce(robust)}
is a fast alternative that stays valid under heteroskedasticity across units.

{pstd}
{it:Lag-0 regressors.} The paper's equations are for lagged regressors (s >= 1). A variable written
without an operator is treated with s = 0 in eqs. (24)-(26). This extension is consistent only when
the variable is strictly exogenous, and the output flags it.

{pstd}
{it:Unbalanced panels.} Each row enters every d for which all its lags exist. Gaps in a unit's
time series remove only the rows that need the missing period.

{pstd}
{it:Time effects.} {cmd:tdemean} assumes the time effects are common to all units (Remark 1). The
cross-sectional means are taken over the estimation sample at each period.

{pstd}
{it:Requirements.} MIV needs T >= p + 2; MIV-m needs T >= p + m + 1 for its last set to be used.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtmiv} stores the following in {cmd:e()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}rows of the d = 1 equation{p_end}
{synopt:{cmd:e(N_stack)}}stacked rows over d = 1..m{p_end}
{synopt:{cmd:e(N_g)}}number of units{p_end}
{synopt:{cmd:e(Tmin)}, {cmd:e(Tmax)}}smallest and largest T per unit{p_end}
{synopt:{cmd:e(p)}, {cmd:e(K)}}lag order and number of variables{p_end}
{synopt:{cmd:e(sets)}}number of differencing lengths used{p_end}
{synopt:{cmd:e(sigma2)}}error variance{p_end}
{synopt:{cmd:e(lag0)}}1 if a lag-0 regressor is present{p_end}
{synopt:{cmd:e(reps)}}bootstrap replications{p_end}
{synopt:{cmd:e(V_ph2015)}}Phillips-Han analytic variance (Anderson-Hsiao AR(1)){p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtmiv}{p_end}
{synopt:{cmd:e(estimator)}}{cmd:miv}, {cmd:iv}, {cmd:ahl} or {cmd:ahd}{p_end}
{synopt:{cmd:e(vce)}, {cmd:e(vcetype)}}variance type{p_end}
{synopt:{cmd:e(bases)}}variables of the system, {it:depvar} first{p_end}
{synopt:{cmd:e(setlab)}}the {opt sets()} argument{p_end}
{synopt:{cmd:e(varlist)}, {cmd:e(ifin)}}specification, used by {helpb xtmivplot} {cmd:sets}{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}, {cmd:e(tdemean)}, {cmd:e(cmdline)}}panel, time, options{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficients and variance{p_end}
{synopt:{cmd:e(A)}}the matrix Z'Z + D + B (MIV) or Z'X (IV), summed over d{p_end}
{synopt:{cmd:e(boot)}}bootstrap draws (with {cmd:vce(bootstrap)}){p_end}
{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}rows of the d = 1 equation{p_end}


{marker examples}{...}
{title:Examples}

{pstd}Arellano-Bond employment data{p_end}
{phang2}{cmd:. webuse abdata, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. xtmiv n}{p_end}
{phang2}{cmd:. xtmiv n, sets(3) vce(robust)}{p_end}
{phang2}{cmd:. xtmiv n L.w L.k, lags(2) sets(3) vce(bootstrap) reps(499) seed(1)}{p_end}
{phang2}{cmd:. xtmiv n L.w L.k, sets(max) tdemean vce(robust)}{p_end}
{phang2}{cmd:. xtmiv n, estimator(ahl)}{p_end}
{phang2}{cmd:. xtmivplot sets}{p_end}

{pstd}A full simulation of the paper's designs with known truth is in {cmd:xtmiv_example.do}
({cmd:net get xtmiv}).{p_end}


{marker validation}{...}
{title:Validation}

{pstd}
The code was checked as follows (details in {help xtmiv_methods:methods}):

{p 8 11 2}- IV equals {cmd:ivregress 2sls} on the same instruments, to 1e-16;{p_end}
{p 8 11 2}- MIV-1 in the AR(1) equals FDLS computed with {cmd:regress}, to 1e-16;{p_end}
{p 8 11 2}- Anderson-Hsiao estimates and cluster standard errors equal {cmd:ivregress} with
{cmd:vce(cluster)} (ratio 1);{p_end}
{p 8 11 2}- MIV-1, MIV-2, MIV-3 and IV in a bivariate VAR equal an independent numpy implementation
to 1e-9 (the precision of the exported data);{p_end}
{p 8 11 2}- a numpy replica of the paper's Table 1 (VAR(1)) and Table 3 (AR(2)) reproduces the reported
means and root mean squared errors;{p_end}
{p 8 11 2}- one sample of N = 5000 from the Table 1 design recovers the true coefficients.{p_end}


{marker references}{...}
{title:References}

{phang}
Mehic, A. and Nordstr{c o:}m, M. 2026. A new IV estimator of a panel VAR(p) model.
IFN Working Paper No. 1555, Research Institute of Industrial Economics, Stockholm.
SSRN {browse "https://doi.org/10.2139/ssrn.6553198":doi:10.2139/ssrn.6553198}.{p_end}

{phang}
Anderson, T. W. and Hsiao, C. 1981. Estimation of dynamic models with error components.
{it:Journal of the American Statistical Association} 76: 598-606.
{browse "https://doi.org/10.1080/01621459.1981.10477691":doi:10.1080/01621459.1981.10477691}.{p_end}

{phang}
Anderson, T. W. and Hsiao, C. 1982. Formulation and estimation of dynamic models using panel data.
{it:Journal of Econometrics} 18: 47-82.
{browse "https://doi.org/10.1016/0304-4076(82)90095-1":doi:10.1016/0304-4076(82)90095-1}.{p_end}

{phang}
Han, C. and Phillips, P. C. B. 2010. GMM estimation for dynamic panels with fixed effects and strong
instruments at unity. {it:Econometric Theory} 26: 119-151.
{browse "https://doi.org/10.1017/S026646660909063X":doi:10.1017/S026646660909063X}.{p_end}

{phang}
Phillips, P. C. B. and Han, C. 2015. The true limit distributions of the Anderson-Hsiao IV
estimators in panel autoregression. {it:Economics Letters} 127: 89-92.
{browse "https://doi.org/10.1016/j.econlet.2014.11.030":doi:10.1016/j.econlet.2014.11.030}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help xtmiv_methods:xtmiv methods}, {helpb xtfdls}, {helpb xtpvarqml}, {helpb xtmivcompare},
{helpb xtmivplot}{p_end}
{psee}
{manhelp xtabond XT}, {manhelp xtdpd XT}, {manhelp ivregress R}{p_end}
