{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(bc)" "help xtptcoint_urtbc"}{...}
{vieweralsosee "xtptcoint urt, method(ncips)" "help xtptcoint_urtnc"}{...}
{vieweralsosee "xtptcoint urt, method(lstt|lsttestar)" "help xtptcoint_urtlstt"}{...}
{vieweralsosee "xtptcoint urt, method(ffips)" "help xtptcoint_urtff"}{...}
{vieweralsosee "xtptcoint urt, method(plstar)" "help xtptcoint_urtps"}{...}
{vieweralsosee "xtptcoint urt, method(rtar)" "help xtptcoint_urtsh"}{...}
{vieweralsosee "xtptcoint urt, method(nliv)" "help xtptcoint_urtch"}{...}
{vieweralsosee "xtptcoint test" "help xtptcoint_test"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtunitroot" "help xtunitroot"}{...}
{viewerjumpto "Syntax" "xtptcoint_urt##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urt##description"}{...}
{viewerjumpto "Options" "xtptcoint_urt##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urt##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urt##remarks"}{...}
{viewerjumpto "Examples" "xtptcoint_urt##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urt##results"}{...}
{viewerjumpto "References" "xtptcoint_urt##references"}{...}
{viewerjumpto "Author" "xtptcoint_urt##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urt##alsosee"}{...}
{title:Title}

{p2colset 5 24 26 2}{...}
{p2col:{bf:xtptcoint urt} {hline 2}}Panel unit-root tests against ESTAR and asymmetric ESTAR
alternatives{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {bf:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {bf:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin} [{cmd:,} {it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Test}
{synopt:{opt m:ethod(name)}}{cmd:uo}: Ucar-Omay (2009) panel KSS test (default);
{cmd:eo}: Emirmahmutoglu-Omay (2014) panel AESTAR test; {cmd:bc}: Beyaert-Camacho (2008)
panel TAR tests ({helpb xtptcoint_urtbc}); {cmd:ncips}: Cerrato et al. (2011) nonlinear CADF
test under cross-section dependence ({helpb xtptcoint_urtnc}); {cmd:lstt}, {cmd:lsttestar}:
Omay-Hasanov-Shin (2018) and Omay-Ucar (2023) tests with logistic smooth breaks
({helpb xtptcoint_urtlstt}); {cmd:ffips}: Omay-Iren (2021) test with heterogeneous
fractional Fourier frequencies ({helpb xtptcoint_urtff}); {cmd:plstar}: Sandberg (2016)
tests in panel LSTAR / LSTART models in time ({helpb xtptcoint_urtps}); {cmd:rtar}: Shin
(2011) robust tests in a panel momentum-TAR model ({helpb xtptcoint_urtsh}); {cmd:nliv}:
Chang (2002) nonlinear IV test under cross-section dependence ({helpb xtptcoint_urtch}){p_end}
{synopt:{opt noc:onstant}}no deterministic terms{p_end}
{synopt:{opt tr:end}}intercept and linear trend (series detrended){p_end}

{syntab:Lags}
{synopt:{opt l:ags(#)}}fixed lag order for every unit{p_end}
{synopt:{opt maxl:ags(#)}}largest lag order searched; default 6 for {cmd:uo}, 8 for {cmd:eo}{p_end}
{synopt:{opt ic(sic|aic)}}information criterion for the lag order; default {cmd:sic}{p_end}

{syntab:Bootstrap}
{synopt:{opt r:eps(#)}}sieve-bootstrap replications; default 1000{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt nobootstrap}}skip the bootstrap (asymptotic or simulated critical values only){p_end}
{synopt:{opt bootd:et(none|paper)}}({cmd:uo} only) deterministic term in the bootstrap
recursion; default {cmd:none}{p_end}
{synopt:{opt notas}}({cmd:eo} only) skip the second bootstrap for the symmetry statistic{p_end}

{syntab:Critical values ({cmd:uo})}
{synopt:{opt mom:ents(table|sim)}}moments of t{sub:i,NL}: UO (2009) Table 1 when available
(default) or simulated{p_end}
{synopt:{opt mr:eps(#)}}replications for simulated moments; default 10000{p_end}
{synopt:{opt cv:sim(#)}}also simulate finite-sample critical values with # replications{p_end}

{syntab:Sequential panel selection}
{synopt:{opt spsm}}Chortareas-Kapetanios (2009) sequential panel selection{p_end}
{synopt:{opt spsml:evel(#)}}stopping level in percent; default 10{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of individual statistics{p_end}
{synopt:{opt gr:aph}}draw the {helpb xtptcointplot} dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types (see {helpb xtptcointplot}){p_end}
{synopt:{opt name(stub)}}graph name stub{p_end}
{synopt:{opt exp:ort(filename)}}export the graph(s); {cmd:.png}, {cmd:.pdf}, {cmd:.eps}, {cmd:.svg}, {cmd:.tif}{p_end}
{synoptline}
{p 4 6 2}
The data must be {helpb xtset} with a panel and a time variable. The panel must be balanced
and free of gaps, because the sieve bootstrap resamples complete cross-sections.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcoint urt} tests the null hypothesis that every series of a panel has a linear unit
root against the alternative that some of them are globally stationary exponential smooth
transition autoregressive (ESTAR) processes. Such processes behave like a random walk close to
equilibrium and revert faster the further they are from it, which is the pattern implied by
transaction costs in real exchange rates, interest-rate spreads or commodity prices. Linear
panel tests (IPS, LLC, Hadri; see {helpb xtunitroot}) have low power against this alternative.

{pstd}
{bf:method(uo)} implements Ucar and Omay (2009). Each unit gives the Kapetanios, Shin and
Snell (2003) t statistic on y{sub:i,t-1}{c 94}3. The panel statistic is their mean,
t-bar{sub:NL}, in the style of Im, Pesaran and Shin (2003), together with the standardised
Z-bar{sub:NL} and the truncated versions that keep the moments finite (UO eqs. 4-8).

{pstd}
{bf:method(eo)} implements Emirmahmutoglu and Omay (2014). Each unit gives the Sollis (2009)
F statistic on y{sub:i,t-1}{c 94}3 and y{sub:i,t-1}{c 94}4, which has power against both
symmetric and asymmetric ESTAR. The panel statistic is their mean, F-bar{sub:AE}. When the
unit-root null is rejected, the panel symmetry statistic t-bar{sub:as,AE} tests symmetric
against asymmetric adjustment.

{pstd}
In both cases p-values come from the sieve bootstrap of Chang (2004), which resamples complete
cross-sections and therefore remains valid under cross-section dependence. The optional
sequential panel selection method (SPSM) of Chortareas and Kapetanios (2009) splits the panel
into stationary and nonstationary units, as in EO (2014), Section 5.

{pstd}
The step-by-step mapping of the code to the papers' equations, and every decision a paper
leaves open, are documented in {help xtptcoint_methods}.


{marker options}{...}
{title:Options}

{dlgtab:Test}

{phang}
{opt method(uo|eo)} selects the test. {cmd:uo} (also {cmd:ucaromay}) is the panel KSS test of
Ucar and Omay (2009); {cmd:eo} (also {cmd:aestar}) is the panel AESTAR test of Emirmahmutoglu
and Omay (2014). The default is {cmd:uo}.

{phang}
{opt noconstant} and {opt trend} select the deterministic case. By default the series is
demeaned (case 2). {opt trend} detrends it by least squares (case 3); {opt noconstant} uses the
raw series (case 1). The KSS and Sollis regressions are run on the demeaned or detrended series,
as in both papers. Critical values and moments change with the case.

{dlgtab:Lags}

{phang}
{opt lags(#)} fixes the augmentation order p{sub:i} = # for every unit.

{phang}
{opt maxlags(#)} sets the largest order considered when the order is chosen by the
information criterion. The default is 6 for {cmd:uo} and 8 for {cmd:eo}, as in the papers'
applications. All orders are compared on the same estimation sample.

{phang}
{opt ic(sic|aic)} chooses the criterion; {cmd:sic} (Schwarz, the default) or {cmd:aic}.

{dlgtab:Bootstrap}

{phang}
{opt reps(#)} sets the number of sieve-bootstrap replications. The default is 1000. Use at
least 499 for reported results; 199 is enough for exploration.

{phang}
{opt seed(#)} sets the random-number seed so that the bootstrap can be reproduced.

{phang}
{opt nobootstrap} skips the bootstrap. The command then reports UO (2009) Tables 2-3 critical
values when (T, N) is a tabulated cell, simulated values if {opt cvsim()} is given, and the
N(0,1) critical values for Z-bar. These are valid only under cross-section independence.

{phang}
{opt bootdet(none|paper)} ({cmd:uo} only) chooses how the deterministic term enters the
bootstrap. {cmd:none} (the default) imposes the null on the difference of the demeaned or
detrended series, as EO (2014) does. {cmd:paper} follows UO (2009) eq. (12) literally: the
intercept (and trend) of the restricted autoregression re-enters the recursion. The test
statistics are computed on demeaned or detrended data in both cases, so the default generates
bootstrap samples that match them without a drift; see
{help xtptcoint_methods##decisions:methods}.

{phang}
{opt notas} ({cmd:eo} only) skips the second bootstrap, which simulates t-bar{sub:as,AE}
under a fitted symmetric ESTAR null. This bootstrap fits a nonlinear model for every unit in
every replication, so it is the slowest part of the command.

{dlgtab:Critical values (uo)}

{phang}
{opt moments(table|sim)} chooses the moments E(t{sub:i,NL}) and Var(t{sub:i,NL}) used in
Z-bar. {cmd:table} (the default) uses UO (2009) Table 1 when the deterministic case is the
intercept, p{sub:i} = 0 and T is a tabulated row; otherwise the moments are simulated for the
actual (T, p{sub:i}). {cmd:sim} always simulates them.

{phang}
{opt mreps(#)} sets the replications used to simulate the moments; default 10000.

{phang}
{opt cvsim(#)} simulates finite-sample critical values of the panel statistics under the null
with independent Gaussian random walks of the same N, T, deterministic case and lag orders.
They are stored in {cmd:r(cv_sim)} and shown when no paper table applies.

{dlgtab:Sequential panel selection}

{phang}
{opt spsm} runs the sequential panel selection method. While the panel test rejects at the
{opt spsmlevel()} level, the unit with the strongest individual evidence of stationarity
(smallest t{sub:i,NL} or largest F{sub:i,AE}) is removed and the test is rerun on the remaining
units. Removed units are classified as stationary; the units left when the test stops are
classified as I(1). Requires the bootstrap.

{phang}
{opt spsmlevel(#)} sets the stopping level in percent. The default is 10, as in EO (2014).

{dlgtab:Reporting and graphs}

{phang}
{opt nounits} suppresses the table of individual statistics.

{phang}
{opt graph} draws the dashboard ({cmd:xtptcointplot all}) after the test.
{opt plot(types)} draws the listed types instead; see {helpb xtptcointplot}.
{opt name()} and {opt export()} are passed to the graph command. After the test, any graph
can also be drawn with {helpb xtptcointplot}.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Header.} It states the hypotheses and the auxiliary regression of the chosen method, the
panel dimensions, the deterministic case, the lag orders selected (smallest and largest
across units), the source of the moments ({cmd:uo}) and the number of bootstrap replications.
Replications that produced non-finite values, which is rare, are dropped and counted.

{pstd}
{bf:Panel table ({cmd:uo}).} Four statistics:

{p2colset 8 30 32 2}{...}
{p2col:t-bar{sub:NL}}mean of the individual KSS t statistics; reject for small values{p_end}
{p2col:t-bar{sub:NL} (trunc.)}the same with each t{sub:i} truncated to [-C1, C2] (UO eq. 7){p_end}
{p2col:Z-bar{sub:NL}}standardised t-bar: N(0,1) as N grows under independence (UO eq. 8);
labelled Z-bar{sub:ANL} when lags are included{p_end}
{p2col:Z-bar{sub:NL} (trunc.)}the standardised truncated mean{p_end}
{p2colreset}{...}

{pstd}
{bf:Boot. p} is the sieve-bootstrap p-value: the share of bootstrap statistics at or below the
observed one. It is robust to cross-section dependence; use it for inference. The 1%, 5% and
10% columns give critical values and {bf:Source} says where they come from: {it:UO Table 2/3}
(paper, independence, exact (T, N) cell), {it:simulated} ({opt cvsim()}), {it:bootstrap}
(quantiles of the bootstrap distribution) or {it:N(0,1) asy.} (Z-bar). Stars use the bootstrap
p-value when available, otherwise the critical values.

{pstd}
{bf:Panel table ({cmd:eo}).} F-bar{sub:AE} is the mean of the Sollis F statistics and is
right-tailed. Its bootstrap p-value answers the main question: is there evidence of nonlinear
mean reversion in the panel? t-bar{sub:as,AE} is the mean of the t statistics on
y{sub:t-1}{c 94}4. Read it only after the unit-root null is rejected: a significant value
(two-sided, from the second bootstrap under a symmetric ESTAR null) indicates asymmetric
adjustment, so that deviations above and below equilibrium die out at different speeds.

{pstd}
{bf:Individual table ({cmd:uo}).} For each unit: the lag order, t{sub:i,NL}, its truncated
value, the bootstrap p-value of the unit and the moment E(t{sub:i}) used in Z-bar. Stars use
the individual bootstrap p-values (the bootstrap keeps the cross-section dependence), or the
KSS (2003) asymptotic critical values without the bootstrap.

{pstd}
{bf:Individual table ({cmd:eo}).} For each unit: F{sub:i,AE} with its bootstrap p-value,
and t{sub:as,i} with its p-value from the second bootstrap. Without the bootstrap the stars on
F{sub:i,AE} use Sollis (2009) Table 1 for the nearest sample size. The sign of
{it:phi2}{sub:i} (stored in {cmd:r(units)}) gives the side that adjusts faster: positive,
faster above equilibrium; negative, faster below.

{pstd}
{bf:SPSM table.} One row per step: the number of units in the panel, the panel statistic, its
bootstrap p-value, the second statistic (Z-bar for {cmd:uo}, t-bar{sub:as} for {cmd:eo}) with
its p-value, and the unit removed. The last row, marked {it:(stop)}, is the first step at which
the panel test no longer rejects.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Which test?} Use {cmd:uo} when theory suggests symmetric adjustment (for example,
symmetric transaction costs). Use {cmd:eo} when the adjustment may differ above and below
equilibrium, or when unsure: F{sub:AE} has power against both cases, and t-bar{sub:as}
then tells you which one the data support.

{pstd}
{bf:Rejection means "some units".} As with IPS, rejecting the panel null says that at least
one unit is stationary, not that all are. Use {opt spsm} to find which ones.

{pstd}
{bf:Cross-section dependence.} Z-bar and the paper tables assume independent units. With a
common factor (exchange rates against one base currency, prices in one market) use the
bootstrap p-values, which resample whole cross-sections and keep the dependence.

{pstd}
{bf:Sample size.} The command requires T {c 62}= 2 {it:maxlags} + 5 (+1 for {cmd:eo}). Power
against ESTAR grows quickly with T; with T below 50, small maxlags and the bootstrap are
recommended. Very persistent ESTAR processes with small transition speed are hard to tell
from a unit root in any sample.

{pstd}
{bf:Time.} With N = 12, T = 100 and 499 replications, {cmd:uo} runs in under a second and
{cmd:eo} (with the symmetry bootstrap) in a few seconds; {opt spsm} reruns the test at each
step.

{pstd}
{bf:Missing values} inside a series make the panel unbalanced; drop or fill them first.


{marker examples}{...}
{title:Examples}

{pstd}Setup: 12 countries, 100 years; six series follow an asymmetric ESTAR, six are random
walks, with a common shock.{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 777}{p_end}
{phang2}{cmd:. set obs 1200}{p_end}
{phang2}{cmd:. gen id = ceil(_n/100)}{p_end}
{phang2}{cmd:. bysort id: gen year = 1920 + _n}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. gen f = rnormal() if id == 1}{p_end}
{phang2}{cmd:. bysort year (id): replace f = f[1]}{p_end}
{phang2}{cmd:. gen e = 0.6*f + rnormal()}{p_end}
{phang2}{cmd:. gen y = e if year == 1921}{p_end}
{phang2}{cmd:. bysort id (year): replace y = y[_n-1] + (1-exp(-0.8*y[_n-1]^2))*((1/(1+exp(-2*y[_n-1])))*(-0.05) + (1-1/(1+exp(-2*y[_n-1])))*(-0.7))*y[_n-1] + e if _n > 1 & id <= 6}{p_end}
{phang2}{cmd:. bysort id (year): replace y = y[_n-1] + e if _n > 1 & id > 6}{p_end}

{pstd}Ucar-Omay test with bootstrap p-values{p_end}
{phang2}{cmd:. xtptcoint urt y, method(uo) reps(499) seed(1)}{p_end}

{pstd}Emirmahmutoglu-Omay test, sequential panel selection and the dashboard{p_end}
{phang2}{cmd:. xtptcoint urt y, method(eo) reps(499) seed(1) spsm graph}{p_end}

{pstd}Single graphs after the test{p_end}
{phang2}{cmd:. xtptcointplot asymmetry}{p_end}
{phang2}{cmd:. xtptcointplot transition, byunit}{p_end}

{pstd}Detrended data, AIC lags, no bootstrap, simulated critical values{p_end}
{phang2}{cmd:. xtptcoint urt y, trend ic(aic) maxlags(4) nobootstrap cvsim(2000)}{p_end}

{pstd}The UO bootstrap exactly as in UO (2009) eq. (12){p_end}
{phang2}{cmd:. xtptcoint urt y, reps(499) seed(1) bootdet(paper)}{p_end}

{pstd}Use the stored results{p_end}
{phang2}{cmd:. xtptcoint urt y, method(eo) reps(499) seed(1) nounits}{p_end}
{phang2}{cmd:. display r(Fbar) "  " r(p_Fbar)}{p_end}
{phang2}{cmd:. matrix list r(units)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptcoint urt} stores the following in {cmd:r()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synopt:{cmd:r(reps)}}bootstrap replications used (0 with {opt nobootstrap}){p_end}
{synopt:{cmd:r(maxlag)}}largest lag order allowed{p_end}
{synopt:{cmd:r(tbar)}}t-bar{sub:NL} ({cmd:uo}){p_end}
{synopt:{cmd:r(tbar_trunc)}}truncated t-bar{sub:NL} ({cmd:uo}){p_end}
{synopt:{cmd:r(zbar)}}Z-bar{sub:NL} ({cmd:uo}){p_end}
{synopt:{cmd:r(zbar_trunc)}}truncated Z-bar{sub:NL} ({cmd:uo}){p_end}
{synopt:{cmd:r(p_tbar)} ...}bootstrap p-values of the four statistics: {cmd:p_tbar},
{cmd:p_tbar_trunc}, {cmd:p_zbar}, {cmd:p_zbar_trunc} ({cmd:uo}){p_end}
{synopt:{cmd:r(C1)}, {cmd:r(C2)}}truncation constants ({cmd:uo}){p_end}
{synopt:{cmd:r(Fbar)}}F-bar{sub:AE} ({cmd:eo}){p_end}
{synopt:{cmd:r(tbar_as)}}t-bar{sub:as,AE} ({cmd:eo}){p_end}
{synopt:{cmd:r(p_Fbar)}}bootstrap p-value of F-bar{sub:AE} ({cmd:eo}){p_end}
{synopt:{cmd:r(p_tbar_as)}}bootstrap p-value of t-bar{sub:as,AE}, two-sided ({cmd:eo}){p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(cmd)}}{cmd:xtptcoint urt}{p_end}
{synopt:{cmd:r(method)}}{cmd:uo} or {cmd:eo}{p_end}
{synopt:{cmd:r(deterministics)}}{cmd:none}, {cmd:intercept} or {cmd:trend}{p_end}
{synopt:{cmd:r(depvar)}}tested variable{p_end}
{synopt:{cmd:r(ivar)}, {cmd:r(tvar)}}panel and time variables{p_end}
{synopt:{cmd:r(unitnames)}}unit labels, in the order of {cmd:r(units)}{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}one row per unit. {cmd:uo}: unit, lags, t_NL, t_trunc, delta, E_t,
Var_t, E_trunc, Var_trunc, p_boot. {cmd:eo}: unit, lags, F_AE, t_as, phi1, phi2, p_boot_F,
p_boot_tas{p_end}
{synopt:{cmd:r(nlfit)}}descriptive nonlinear fit by unit used by the graphs. {cmd:uo}: gamma,
rho, ssr, y05, y95 (ESTAR); {cmd:eo}: gamma1, gamma2, rho1, rho2, ssr, y05, y95 (AESTAR){p_end}
{synopt:{cmd:r(boot)}}bootstrap draws of the panel statistics (B x 4){p_end}
{synopt:{cmd:r(cv_boot)}}bootstrap critical values (rows: statistics; columns: 1%, 5%, 10%){p_end}
{synopt:{cmd:r(cv_sim)}}simulated critical values ({opt cvsim()}){p_end}
{synopt:{cmd:r(cv_paper)}}UO (2009) Tables 2-3 critical values for this (T, N), missing if
not tabulated ({cmd:uo}){p_end}
{synopt:{cmd:r(estar_null)}}fitted symmetric ESTAR null for the t-bar{sub:as} bootstrap ({cmd:eo}){p_end}
{synopt:{cmd:r(boot_tas)}}bootstrap draws of t-bar{sub:as,AE} ({cmd:eo}){p_end}
{synopt:{cmd:r(spsm)}}SPSM path: N, stat, pvalue, stat2, pvalue2, removed (unit row){p_end}


{marker references}{...}
{title:References}

{phang}
Chang, Y. 2004. Bootstrap unit root tests in panels with cross-sectional dependency.
{it:Journal of Econometrics} 120: 263-293.
{browse "https://doi.org/10.1016/S0304-4076(03)00214-8":doi:10.1016/S0304-4076(03)00214-8}.

{phang}
Chortareas, G. and G. Kapetanios. 2009. Getting PPP right: Identifying mean-reverting real
exchange rates in panels. {it:Journal of Banking & Finance} 33: 390-404.
{browse "https://doi.org/10.1016/j.jbankfin.2008.08.010":doi:10.1016/j.jbankfin.2008.08.010}.

{phang}
Emirmahmutoglu, F. and T. Omay. 2014. Reexamining the PPP hypothesis: A nonlinear asymmetric
heterogeneous panel unit root test. {it:Economic Modelling} 40: 184-190.
{browse "https://doi.org/10.1016/j.econmod.2014.03.028":doi:10.1016/j.econmod.2014.03.028}.

{phang}
Im, K. S., M. H. Pesaran and Y. Shin. 2003. Testing for unit roots in heterogeneous panels.
{it:Journal of Econometrics} 115: 53-74.
{browse "https://doi.org/10.1016/S0304-4076(03)00092-7":doi:10.1016/S0304-4076(03)00092-7}.

{phang}
Kapetanios, G., Y. Shin and A. Snell. 2003. Testing for a unit root in the nonlinear STAR
framework. {it:Journal of Econometrics} 112: 359-379.
{browse "https://doi.org/10.1016/S0304-4076(02)00202-6":doi:10.1016/S0304-4076(02)00202-6}.

{phang}
Sollis, R. 2009. A simple unit root test against asymmetric STAR nonlinearity with an
application to real exchange rates in Nordic countries. {it:Economic Modelling} 26: 118-125.
{browse "https://doi.org/10.1016/j.econmod.2008.06.002":doi:10.1016/j.econmod.2008.06.002}.

{phang}
Ucar, N. and T. Omay. 2009. Testing for unit root in nonlinear heterogeneous panels.
{it:Economics Letters} 104: 5-8.
{browse "https://doi.org/10.1016/j.econlet.2009.03.018":doi:10.1016/j.econlet.2009.03.018}.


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
Overview and theory: {help xtptcoint:xtptcoint (overview)}, {help xtptcointplot:xtptcointplot (graphs)}, {help xtptcoint_methods:xtptcoint methods}
{p_end}
{psee}
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {bf:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
