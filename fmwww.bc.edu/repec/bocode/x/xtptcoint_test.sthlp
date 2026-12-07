{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(uo|eo)" "help xtptcoint_urt"}{...}
{vieweralsosee "xtptcoint urt, method(bc)" "help xtptcoint_urtbc"}{...}
{vieweralsosee "xtptcoint urt, method(ncips)" "help xtptcoint_urtnc"}{...}
{vieweralsosee "xtptcoint urt, method(lstt|lsttestar)" "help xtptcoint_urtlstt"}{...}
{vieweralsosee "xtptcoint urt, method(ffips)" "help xtptcoint_urtff"}{...}
{vieweralsosee "xtptcoint urt, method(plstar)" "help xtptcoint_urtps"}{...}
{vieweralsosee "xtptcoint urt, method(rtar)" "help xtptcoint_urtsh"}{...}
{vieweralsosee "xtptcoint urt, method(nliv)" "help xtptcoint_urtch"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtcointtest" "help xtcointtest"}{...}
{viewerjumpto "Syntax" "xtptcoint_test##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_test##description"}{...}
{viewerjumpto "Options" "xtptcoint_test##options"}{...}
{viewerjumpto "ESTAR test (Omay-Hasanov-Ucar 2014)" "xtptcoint_test##estar"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_test##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_test##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_test##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_test##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_test##results"}{...}
{viewerjumpto "References" "xtptcoint_test##references"}{...}
{viewerjumpto "Author" "xtptcoint_test##author"}{...}
{viewerjumpto "Also see" "xtptcoint_test##alsosee"}{...}
{title:Title}

{p2colset 5 27 29 2}{...}
{p2col:{bf:xtptcoint test} {hline 2}}Residual-based panel cointegration tests: heterogeneous
fractional Fourier frequencies (Omay and Iren 2021, Appendix B) and ESTAR adjustment
(Omay, Hasanov and Ucar 2014){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {bf:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint test} {depvar} {indepvars} {ifin} [{cmd:,} {cmd:method(ffips)} {it:options}]

{p 8 17 2}
{cmd:xtptcoint test} {depvar} {indepvars} {ifin} {cmd:,} {cmd:method(estar)} [{it:{help xtptcoint_test##estar:estar_options}}]

{pstd}
Options of {cmd:method(ffips)}:

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:First stage}
{synopt:{opt noc:onstant}}no unit constant in the first stage (eq. 18 as printed){p_end}
{synopt:{opt tr:end}}unit trends in the first stage and in the residual regression{p_end}

{syntab:Residual test}
{synopt:{opt kmin(#)}}smallest frequency of the grid; default 0.1{p_end}
{synopt:{opt kmax(#)}}largest frequency of the grid; default 5; must be below T/2{p_end}
{synopt:{opt kstep(#)}}step of the grid; default 0.1{p_end}
{synopt:{opt l:ags(#)}}fixed lag order p for all units; {cmd:lags(0)} is eq. (20) as printed{p_end}
{synopt:{opt maxl:ags(#)}}largest p; default floor(4(T/100){c 94}0.25){p_end}
{synopt:{opt ic(sic|aic)}}criterion for (k{sub:i}, p{sub:i}); default {cmd:sic}{p_end}

{syntab:Inference}
{synopt:{opt r:eps(#)}}sieve-bootstrap replications; default 499{p_end}
{synopt:{opt noboot:strap}}no bootstrap{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt l:evel(#)}}significance level (percent) for the written conclusion; default 5{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of individual results{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types: {cmd:fit}, {cmd:freq}, {cmd:ssr},
{cmd:units}, {cmd:dist}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}
The panel must be {helpb xtset}, balanced and free of gaps. {cmd:method(ffips)} is the
default; {cmd:fourier}, {cmd:fips}, {cmd:oi2021} and {cmd:omayiren} are synonyms.
{cmd:method(estar)} has the synonyms {cmd:kss}, {cmd:ohu}, {cmd:ohu2014}, {cmd:uo} and
{cmd:omayhasanovucar}; its options are listed {help xtptcoint_test##estar:below}.
{cmd:xtptcoint coint} is a synonym of {cmd:xtptcoint test}.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcoint test} tests the null of no cointegration in every unit of a panel. The
alternative is cointegration around a smooth deterministic trend, whose shape differs
across units. This is the test of Omay and Iren (2021), Appendix B.

{phang2}
1. {bf:First stage} (eq. 18): for each unit,
y{sub:it} = a{sub:i} + b{sub:i}'x{sub:it} + u{sub:it} by OLS, with slopes specific to
each unit (as in Pedroni 2004).{p_end}
{phang2}
2. {bf:Residual test} (eqs. 19-20): the residuals u{sub:it} are tested with the unit-root
regression of {helpb xtptcoint_urtff:method(ffips)},
du{sub:it} = a{sub:i} + rho{sub:i} u{sub:i,t-1} + b1{sub:i} sin(2 pi k{sub:i} t/T) +
b2{sub:i} cos(2 pi k{sub:i} t/T) [+ lags] + e{sub:it}. The fractional frequency
k{sub:i} is chosen for each unit over the grid (Davies search). t{sub:i} is the t-ratio
of rho{sub:i} (eq. 20).{p_end}
{phang2}
3. {bf:Panel statistic} (eq. 21): t-bar = N{c 94}-1 sum t{sub:i}, together with the
homogeneous version with k = 1 for all units (the second column of Table 7).{p_end}
{phang2}
4. {bf:Sieve bootstrap} as in Sec. 3 of the paper. The residuals are generated under
H0 (no cointegration, a unit root with the Fourier drift of the restricted model), and
periods are resampled jointly so that cross-section dependence is kept. In every
replication the first stage is re-estimated, i.e. the pseudo-residual is projected on
(1, x{sub:i}), and k{sub:i} is re-chosen.{p_end}

{pstd}
H0: rho{sub:i} = 0 for all i (no cointegration). H1: rho{sub:i} {c 60} 0 for some i.


{marker options}{...}
{title:Options}

{phang}
{opt noconstant} drops the unit constant from the first stage, as eq. (18) is printed.
By default the constant is included, as in Engle and Granger (1987) and Pedroni (2004).
The residual regression has a constant in both cases, so the level of u{sub:it} is
absorbed there.

{phang}
{opt trend} adds a unit trend to the first stage and to the residual regression.

{phang}
{opt kmin()}, {opt kmax()}, {opt kstep()}, {opt lags()}, {opt maxlags()} and {opt ic()}
work as in {help xtptcoint_urtff##options:method(ffips)}. With {cmd:lags(0)} the test is
eq. (20) exactly.

{phang}
{opt reps(#)} sets the number of sieve-bootstrap replications. Each replication repeats
the first stage and the frequency search, so it costs about as much as the observed
test. {opt nobootstrap} reports the statistics without p-values.


{marker estar}{...}
{title:The ESTAR cointegration test: method(estar)}

{pstd}
Omay, Hasanov and Ucar (2014, Sec. 2.1) test the null of no cointegration against
cointegration with an exponential smooth transition (ESTAR) adjustment: small deviations
from the long-run relation behave like a random walk, large ones are corrected. The
steps follow the paper:

{phang2}
1. {bf:First stage} (OHU eq. 1): y{sub:it} = a{sub:i} + b'x{sub:it} + u{sub:it} by the
pooled within (fixed-effects) estimator, so b is common to all units. With
{cmd:slopes(unit)} b{sub:i} is estimated unit by unit, as in Pedroni (2004).{p_end}
{phang2}
2. {bf:Residual test} (OHU eqs. 2-6): the residuals are tested with the panel KSS test
of Ucar and Omay (2009),
du{sub:it} = d{sub:i} u{sub:i,t-1}{c 94}3 + sum{sub:j} r{sub:ij} du{sub:i,t-j} + e{sub:it},
t{sub:i,NL} the t-ratio of d{sub:i}, and t-bar{sub:NL} = N{c 94}-1 sum t{sub:i,NL} with
its standardized version Z-bar{sub:NL}. This is {helpb xtptcoint_urt:xtptcoint urt, method(uo)}
applied to the residuals.{p_end}
{phang2}
3. {bf:Cross-section dependence}: the Pesaran (2021) CD statistic of the residuals of
eq. 6 is reported, as in OHU Table 2.{p_end}
{phang2}
4. {bf:Sieve bootstrap} (OHU, following Chang 2004): pseudo-residuals are generated
under H0 (a unit root), resampling periods jointly to keep cross-section dependence.
Each pseudo-series is projected again on the regressors (stage 1 re-estimated) before
t-bar{sub:NL} is computed. The p-values come from this bootstrap only: the critical
values of Ucar and Omay (2009) are for observed series, not for residuals.{p_end}

{pstd}
H0: d{sub:i} = 0 for all i (no cointegration). H1: d{sub:i} {c 60} 0 for some i
(nonlinear, ESTAR-type cointegration).

{pstd}
{it:estar_options}

{synoptset 24 tabbed}{...}
{synopt:{opt sl:opes(common|unit)}}first-stage slopes: pooled within (default, OHU eq. 1) or unit by unit{p_end}
{synopt:{opt l:ags(#)}}fixed lag order for every unit{p_end}
{synopt:{opt maxl:ags(#)}}largest lag order searched; default 6{p_end}
{synopt:{opt ic(sic|aic)}}criterion for the lag order; default {cmd:sic}{p_end}
{synopt:{opt r:eps(#)}}sieve-bootstrap replications; default 1000{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt nobootstrap}}statistics only, without p-values{p_end}
{synopt:{opt nounit:s}}suppress the table of individual statistics{p_end}
{synopt:{opt gr:aph}, {opt pl:ot()}, {opt name()}, {opt exp:ort()}}graphs, as for {cmd:method(ffips)}{p_end}
{p2colreset}{...}

{pstd}
{opt trend}, {opt noconstant} and {opt spsm} of {cmd:xtptcoint urt} are not allowed:
the residuals have mean zero by construction, as in OHU eq. 6.

{pstd}
{bf:Output.} Stage 1 reports b with its standard error (degrees of freedom NT - N - k,
as {helpb xtreg:xtreg, fe}; the t statistic is descriptive, since the regression is
spurious under H0), or the mean, s.d. and range of the unit slopes. The residual test
reports t{sub:i,NL} for each unit, t-bar{sub:NL}, Z-bar{sub:NL}, their bootstrap
p-values and the CD statistic. Stars on the unit statistics also come from the
bootstrap.

{pstd}
{bf:Checks} ({cmd:validation/ct3.do}). With the same seed, t-bar{sub:NL} and
Z-bar{sub:NL} equal {cmd:xtptcoint urt, method(uo)} on the residuals of
{cmd:xtreg, fe} (difference 1e-15); b equals {cmd:xtreg, fe} to 10 decimals;
{cmd:slopes(unit)} equals {cmd:regress} unit by unit. In the simulation the test rejects
in a panel with ESTAR adjustment (p = 0.000) and does not reject without cointegration
(p = 0.76). The energy data of OHU are not distributed.

{pstd}
{bf:Graphs} after {cmd:method(estar)}: {cmd:series} (residuals by unit),
{cmd:units} (t{sub:i,NL}), {cmd:transition} (the ESTAR adjustment
phi(u{sub:t-1}) implied by each unit's estimate), {cmd:dist} (bootstrap distribution)
and {cmd:all}. Example figures: {cmd:figures/ct3_*.png}. The next step is
{helpb xtptcoint_causality:xtptcoint causality} (PSTRVEC and regime-wise Granger
causality, OHU Sec. 2.2-2.3).


{marker output}{...}
{title:Interpreting the output}

{phang}
{bf:Stage 1} summarizes the unit slopes b{sub:i} (mean, s.d., range); the slopes of each
unit are in {cmd:r(beta)}.{p_end}
{phang}
{bf:Individual results} give, for each unit: the lag order p{sub:i}; the frequency
k{sub:i}; the F statistic of the Fourier terms (reported without a reference
distribution, which is for observed series and not for residuals); t{sub:i} with its
bootstrap p-value; and the same with k = 1.{p_end}
{phang}
{bf:Panel statistics}: t-bar with heterogeneous k{sub:i} (the paper's tau{sub:fr}) and
with k = 1. Both are left-tailed, with bootstrap p-values and critical values. A
rejection means that at least some units are cointegrated around a smooth trend.{p_end}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Why the first stage is re-estimated in the bootstrap.} Least-squares residuals look
more mean-reverting than the true error, because the first stage chooses b{sub:i} to make
them small. A bootstrap that tested the pseudo-residuals directly would ignore this and
over-reject. Projecting each pseudo-series on (1, x{sub:i}) gives the bootstrap
residuals the same spurious mean reversion as the observed ones. The regressors are held
fixed (a conditional bootstrap).

{pstd}
{bf:Checks.} With the bootstrap switched off, the statistics equal those of
{cmd:xtptcoint urt, method(ffips)} applied to the first-stage residuals, to 1e-14. In
the simulation of {cmd:validation/ct1.do}, the test rejects in a panel cointegrated
around unit-specific Fourier breaks (p = 0.000) and does not reject when the error is a
random walk (p = 0.30). The estimated k{sub:i} lie close to the true frequencies. The
Datastream data of Table 7 (stock prices and consumer prices, 52 countries) are not
distributed.


{marker graphs}{...}
{title:Graphs}

{pstd}
{helpb xtptcointplot} draws the graphs of {help xtptcoint_urtff##graphs:method(ffips)}
for the residuals:
{cmd:fit} (first-stage residuals with the fitted Fourier trends at k{sub:i} and at k = 1),
{cmd:freq}, {cmd:ssr}, {cmd:units}, {cmd:dist} and {cmd:all}. Example figures are in
{cmd:figures/ct_*.png}.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xtptcoint test y x, reps(499) seed(1)}{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcoint test y x1 x2, lags(0) kmax(3) reps(999) seed(1) nounits}{p_end}
{phang2}{cmd:. xtptcoint test y x, trend reps(499) seed(1)}{p_end}
{phang2}{cmd:. xtptcoint test y x, method(estar) reps(999) seed(1)}{p_end}
{phang2}{cmd:. xtptcoint test y x, method(estar) slopes(unit) lags(1) reps(999) seed(1)}{p_end}
{phang2}{cmd:. xtptcoint causality y x}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
The results of {help xtptcoint_urtff##results:method(ffips)} (r(tbar), r(tbar_k1), r(p_boot),
r(p_boot_k1), r(units), r(cv), r(boot), ...), applied to the residuals, plus:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(cmd)}}{cmd:xtptcoint test}{p_end}
{synopt:{cmd:r(indepvars)}}regressors{p_end}
{synopt:{cmd:r(det1)}}first-stage deterministic terms: {cmd:constant}, {cmd:none} or {cmd:trend}{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(beta)}}first-stage coefficients, one row per unit{p_end}

{pstd}
After {cmd:method(estar)}: the results of {help xtptcoint_urt##results:xtptcoint urt, method(uo)}
for the residuals (r(tbar), r(zbar), r(p_boot), r(units), ...), plus:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(cd)}, {cmd:r(p_cd)}}Pesaran (2021) CD statistic and p-value{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(cmd)}}{cmd:xtptcoint test}{p_end}
{synopt:{cmd:r(method)}}{cmd:estar}{p_end}
{synopt:{cmd:r(indepvars)}}regressors{p_end}
{synopt:{cmd:r(slopes)}}{cmd:common} or {cmd:unit}{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(beta)}}first-stage slopes (one row; one row per unit with {cmd:slopes(unit)}){p_end}
{synopt:{cmd:r(se_beta)}}standard errors of the common slopes{p_end}
{synopt:{cmd:r(resid)}}first-stage residuals (T x N){p_end}


{marker references}{...}
{title:References}

{phang}
Chang, Y. 2004. Bootstrap unit root tests in panels with cross-sectional dependency.
{it:Journal of Econometrics} 120: 263-293.
{browse "https://doi.org/10.1016/S0304-4076(03)00214-8":doi:10.1016/S0304-4076(03)00214-8}.

{phang}
Engle, R. F. and C. W. J. Granger. 1987. Co-integration and error correction:
Representation, estimation, and testing. {it:Econometrica} 55: 251-276.
{browse "https://doi.org/10.2307/1913236":doi:10.2307/1913236}.

{phang}
Kapetanios, G., Y. Shin and A. Snell. 2003. Testing for a unit root in the nonlinear STAR
framework. {it:Journal of Econometrics} 112: 359-379.
{browse "https://doi.org/10.1016/S0304-4076(02)00202-6":doi:10.1016/S0304-4076(02)00202-6}.

{phang}
Omay, T., M. Hasanov and N. Ucar. 2014. Energy consumption and economic growth:
Evidence from nonlinear panel cointegration and causality tests.
{it:Applied Econometrics} 34(2): 36-55.

{phang}
Omay, T. and P. Iren. 2023. Controlling heterogeneous structure of smooth breaks in panel
unit root and cointegration testing. {it:Computational Economics} 61: 233-265 (online 2021).
{browse "https://doi.org/10.1007/s10614-021-10205-7":doi:10.1007/s10614-021-10205-7}.

{phang}
Pedroni, P. 2004. Panel cointegration: Asymptotic and finite sample properties of pooled
time series tests with an application to the PPP hypothesis. {it:Econometric Theory}
20: 597-625.
{browse "https://doi.org/10.1017/S0266466604203073":doi:10.1017/S0266466604203073}.

{phang}
Pesaran, M. H. 2021. General diagnostic tests for cross-sectional dependence in panels.
{it:Empirical Economics} 60: 13-50.
{browse "https://doi.org/10.1007/s00181-020-01875-7":doi:10.1007/s00181-020-01875-7}.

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

{marker alsosee}{...}
{title:Also see}

{psee}
Overview and theory: {help xtptcoint:xtptcoint (overview)}, {help xtptcointplot:xtptcointplot (graphs)}, {help xtptcoint_methods:xtptcoint methods}
{p_end}
{psee}
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {bf:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
