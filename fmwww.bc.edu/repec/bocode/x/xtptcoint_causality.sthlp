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
{vieweralsosee "xtptcoint test" "help xtptcoint_test"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{viewerjumpto "Syntax" "xtptcoint_causality##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_causality##description"}{...}
{viewerjumpto "Options" "xtptcoint_causality##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_causality##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_causality##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_causality##graphs"}{...}
{viewerjumpto "Postestimation" "xtptcoint_causality##post"}{...}
{viewerjumpto "Examples" "xtptcoint_causality##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_causality##results"}{...}
{viewerjumpto "References" "xtptcoint_causality##references"}{...}
{viewerjumpto "Author" "xtptcoint_causality##author"}{...}
{viewerjumpto "Also see" "xtptcoint_causality##alsosee"}{...}
{title:Title}

{p2colset 5 32 34 2}{...}
{p2col:{bf:xtptcoint causality} {hline 2}}Panel smooth transition vector
error-correction model (PSTRVEC) and regime-wise Granger causality tests
(Omay, Hasanov and Ucar 2014; Tipoy, Breitenbach and Zerihun 2018){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {bf:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint causality} {it:y} {it:x1} [{it:x2} ...] {ifin} [{cmd:,} {it:options}]

{pstd}
The variables are the levels of the I(1) series of the system; each one has its own
equation in first differences. The first variable is the one normalized in the
long-run relation {it:y} = a{sub:i} + b'{it:x}. {cmd:xtptcoint pstrvec} is a synonym.
The data must be {helpb xtset}, and every unit must be observed at the same dates in the
estimation sample (the system is estimated date by date). Lags are formed with
time-series operators, so a period excluded by {cmd:if} only removes the observations
whose lags are missing.

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Error-correction term}
{synopt:{opt ect(varname)}}use this error-correction term; default: residual of the
pooled within regression of {it:y} on {it:x} (OHU eq. 1){p_end}
{synopt:{opt gen:erate(name)}}name of the computed term; default {cmd:_pvec_ec}{p_end}
{synopt:{opt replace}}allow {opt generate()} to overwrite an existing variable{p_end}

{syntab:Model}
{synopt:{opt lag:s(#)}}lags of the differences in every equation; default 1{p_end}
{synopt:{opt thr:eshold(spec)}}transition variable: {cmd:auto} (default), {cmd:ect},
{cmd:trend}, one of the system variables, or any variable{p_end}
{synopt:{opt del:ay(#)}}delay d of the transition variable; default 1{p_end}
{synopt:{opt sw:itches(auto|1|2)}}order m of the logistic function; default {cmd:auto}
(Terasvirta sequence){p_end}
{synopt:{opt cov(full|sur)}}error covariance of the system; default {cmd:full}{p_end}
{synopt:{opt alp:ha(#)}}level of the linearity test; default 0.05{p_end}
{synopt:{opt force}}estimate the PSTRVEC even if linearity is not rejected{p_end}
{synopt:{opt tay:lor(#)}}largest Taylor order of the linearity tests (1-3); default 3{p_end}

{syntab:Causality}
{synopt:{opt r2:test(joint|sum)}}hypothesis in regime 2; default {cmd:joint} (the
paper){p_end}

{syntab:Optimization}
{synopt:{opt gridg(#)}}points of the gamma grid; default 12{p_end}
{synopt:{opt gridc(#)}}points of the location grid; default 19{p_end}
{synopt:{opt iter:ate(#)}}maximum GLS iterations; default 200{p_end}
{synopt:{opt tol:erance(#)}}GLS convergence tolerance; default 1e-9{p_end}

{syntab:Reporting and graphs}
{synopt:{opt l:evel(#)}}confidence level of the coefficient graph{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graphs: {cmd:transition}, {cmd:gtime},
{cmd:coef}, {cmd:causality}, {cmd:linearity}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcoint causality} estimates the panel smooth transition vector
error-correction model of Omay, Hasanov and Ucar (2014, Sec. 2.2-2.3), applied
by Tipoy, Breitenbach and Zerihun (2018). It then tests Granger causality
separately in each regime, in the short run, in the long run and jointly. Use it once
{helpb xtptcoint_test:xtptcoint test, method(estar)} has found nonlinear
cointegration. The steps follow the papers:

{phang2}
1. {bf:Error-correction term} (OHU eq. 1): ec{sub:it} = y{sub:it} - a{sub:i} -
b'x{sub:it} from the pooled within regression (common b, unit intercepts), or the
variable given in {opt ect()}.{p_end}
{phang2}
2. {bf:Linear PVECM}: for every variable z{sub:l},
dz{sub:l,it} = mu{sub:li} + beta{sub:l} ec{sub:i,t-1} +
sum{sub:j} theta{sub:lj}' dz{sub:i,t-j} + e{sub:l,it}.{p_end}
{phang2}
3. {bf:Linearity tests} (OHU eqs. 12-13, Table 3): each equation is tested against
the smooth transition alternative with the LM_F statistic, for Taylor orders
k = 1, 2, 3 and every candidate transition variable. With {cmd:threshold(auto)} the
candidates are the delayed differences of the system variables, the delayed ECT and
a time trend, as in OHU. The candidate with the largest LM_F (smallest p-value) is
selected. The Terasvirta (1994) sequence F1, F2, F3 (Table 4) then chooses m. If F2
has the smallest p-value, m = 2; otherwise m = 1.{p_end}
{phang2}
4. {bf:PSTRVEC} (OHU eqs. 10-11):
dz{sub:l,it} = mu{sub:li} + beta{sub:l} ec{sub:i,t-1} + sum{sub:j} theta{sub:lj}'
dz{sub:i,t-j} + G(s{sub:it}; gamma, c) [beta~{sub:l} ec{sub:i,t-1} + sum{sub:j}
theta~{sub:lj}' dz{sub:i,t-j}] + e{sub:l,it}, with one logistic transition
G = [1 + exp(-gamma prod{sub:j}(s - c{sub:j}))]{c 94}-1 common to all equations. As
in the papers, the system is estimated by iterated nonlinear GLS, which gives the
maximum-likelihood estimates. The errors may be correlated across equations and
across units (cross-section dependence). Starting values come from a
two-dimensional grid over (gamma, c).{p_end}
{phang2}
5. {bf:Regime-wise Granger causality} (Li 2006; OHU Table 5; TBZ Table 1): Wald tests
in regime 1 (G = 0) and regime 2 (G = 1). The short run tests the lags of the cause,
the long run tests the ECT, and the joint test (the stronger form) tests both.{p_end}


{marker options}{...}
{title:Options}

{phang}
{opt ect(varname)} supplies the error-correction term, for example a misalignment
index built elsewhere (Tipoy et al. use a BEER misalignment). Its first lag enters
every equation.

{phang}
{opt threshold(spec)} sets the transition variable s{sub:it}.
{cmd:auto} tests every candidate and keeps the one that rejects linearity most
strongly. {cmd:ect} uses ec{sub:i,t-d}, the size of the disequilibrium.
{cmd:trend} uses the time variable (a time-varying model). A system variable
{it:v} uses its delayed difference, D.{it:v}{sub:t-d}: OHU use the lagged output
growth (the business cycle) and Tipoy et al. the misalignment growth with d = 2.
Any other variable or expression is used as given.

{phang}
{opt delay(#)} is d in s{sub:t-d} for {cmd:ect} and the system variables. The paper
values are d = 1 (OHU) and d = 2 (Tipoy et al.).

{phang}
{opt switches()} fixes m. With m = 1, regime 1 holds for low s and regime 2 for high
s. With m = 2, regime 1 holds for s between c1 and c2, and regime 2 for s outside.

{phang}
{opt cov(full)} estimates the unrestricted KN x KN covariance of the errors (K
equations, N units), as in both papers; this needs T > KN. If T is too short, the
command switches to {cmd:cov(sur)}, Sigma{sub:K} (x) I{sub:N} (correlation across
equations only), and says so.

{phang}
{opt force} estimates the PSTRVEC even when linearity is not rejected at
{opt alpha()}. By default the linear PVECM is then reported, with the causality tests
of the linear model.

{phang}
{opt r2test(joint)} tests regime 2 as the papers do: H0 sets the coefficients of
regime 1 and their G-parts to zero together (df doubled; this reproduces the degrees
of freedom of OHU Table 5). {opt r2test(sum)} tests instead that the regime-2
coefficients b + b~ are zero, i.e. no effect when G = 1.


{marker output}{...}
{title:Interpreting the output}

{phang}
{bf:Linearity tests}: LM_F (p-value) by equation, candidate and Taylor order k. The
mark < shows the selected candidate.{p_end}
{phang}
{bf:Choice of the transition function}: F1, F2, F3 of the Terasvirta sequence on the
selected s.{p_end}
{phang}
{bf:PSTRVEC}: for each equation, the regime-1 coefficients b (G = 0), the G-parts b~
and the regime-2 coefficients b + b~ (G = 1), with z statistics. A negative ECT
coefficient means that the variable corrects deviations from the long-run relation;
its size is the speed of adjustment in that regime.{p_end}
{phang}
{bf:Transition function}: gamma is shown scale free (gamma x sd(s){c 94}m, as in
Gonzalez et al. 2017) and on the scale of s; c is the location. A gamma at the bound
1000 means a sharp threshold. Its standard error is then not defined: it is left
missing, and the other standard errors are computed conditional on gamma.{p_end}
{phang}
{bf:Regime-wise Granger causality}: Wald chi2 (df) and p-value in each regime, for
each dependent variable. Read "D.x (short)" in the block of D.y as "x Granger-causes
y in the short run".{p_end}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Fixed effects and GLS.} The unit effects mu{sub:li} are removed by the within
transformation. In a balanced panel this is exact under GLS with any error covariance
that is constant over time, which is why every unit must be observed at the same dates. Sigma is
re-estimated from the residuals until the coefficients converge; this iterated FGLS
is the Gaussian maximum-likelihood estimator for given (gamma, c). The concentrated
log-likelihood -T/2 log|Sigma(gamma, c)| is then maximized by a grid followed by
Nelder-Mead.

{pstd}
{bf:Standard errors} come from the GLS information matrix sum{sub:t} J{sub:t}'
Sigma{c 94}-1 J{sub:t}, where J contains the regressors of both regimes and the
derivatives of the G-part with respect to gamma and c (computed analytically).

{pstd}
{bf:Checks} ({cmd:validation/cv1.do}, {cmd:cv2.py}). An independent numpy
replica reproduces the linear and nonlinear GLS coefficients and Sigma to 1e-15, the
standard errors to 1e-10 (numerical derivatives), and the LM_F statistics exactly.
With {cmd:cov(sur)} the linear coefficients equal {helpb xtreg:xtreg, fe} equation by
equation. A simulated PSTRVEC with a known transition is recovered (gamma, c and the
regime coefficients within their standard errors). The energy data of OHU (G7
countries, 1977-2007) and the exchange-rate data of Tipoy et al. are not
distributed.

{pstd}
{bf:Linearity tests are single-equation OLS}, as in OHU ("for each equation
separately"); the system estimator is used only for the model.


{marker graphs}{...}
{title:Graphs}

{pstd}
{helpb xtptcointplot} draws, after {cmd:xtptcoint causality}:
{cmd:transition} (G against s over the histogram of s, as in OHU Figure 1),
{cmd:gtime} (G over time by unit), {cmd:coef} (coefficients of both regimes with
confidence intervals, one panel per equation), {cmd:causality} (-log10 p of every
Wald test in each regime, with the 10%, 5% and 1% lines), {cmd:linearity} (LM_F by
candidate and equation, with the 5% critical value) and {cmd:all} (dashboard).
Example figures are in {cmd:figures/cv_*.png}.


{marker post}{...}
{title:Postestimation}

{pstd}
{cmd:e(b)} and {cmd:e(V)} hold the PSTRVEC coefficients with equation names
{cmd:D_}{it:var} and coefficient names {cmd:ect}, {cmd:L}{it:j}{cmd:D_}{it:var}, and
{cmd:G_} for the G-parts, plus {cmd:Transition:gamma}, {cmd:c1} [{cmd:c2}]. Hence
{helpb test} and {helpb lincom} work, e.g. {cmd:lincom [D_y]ect + [D_y]G_ect}.

{pstd}
{cmd:estat} after {cmd:xtptcoint causality}:

{synoptset 20}{...}
{synopt:{cmd:estat regimes}}share of each unit's observations in regime 2 (G > 0.5);
returns {cmd:r(regimes)}{p_end}
{synopt:{cmd:estat asymmetry}}Wald tests that the two regimes are equal: the ECT
G-part, and all G-parts, by equation and jointly; returns {cmd:r(asymmetry)}{p_end}
{synopt:{cmd:estat halflife}}ECT coefficient and half-life ln(0.5)/ln(1 + coefficient)
in each regime; returns {cmd:r(halflife)}{p_end}
{p2colreset}{...}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xtptcoint test gdp enr, method(estar) reps(499) seed(1)}{p_end}
{phang2}{cmd:. xtptcoint causality gdp enr}{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcoint causality gdp misal, threshold(misal) delay(2)}{p_end}
{phang2}{cmd:. xtptcoint causality gdp enr, threshold(gdp) switches(1) r2test(sum)}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}observations (N x T){p_end}
{synopt:{cmd:e(N_g)}, {cmd:e(T)}, {cmd:e(K)}}units, periods used, equations{p_end}
{synopt:{cmd:e(lags)}, {cmd:e(delay)}, {cmd:e(m)}}lags, delay, order m (0: linear){p_end}
{synopt:{cmd:e(ll)}, {cmd:e(ll_lin)}}Gaussian log likelihood of the model and of the linear PVECM{p_end}
{synopt:{cmd:e(p_lin)}}p-value of the linearity test of the selected s{p_end}
{synopt:{cmd:e(gamma_std)}, {cmd:e(gamma)}, {cmd:e(gamma_se)}}gamma scale free, on the scale of s, std. err. (scale free){p_end}
{synopt:{cmd:e(sd_s)}}standard deviation of s{p_end}
{synopt:{cmd:e(gmean)}, {cmd:e(share2)}}mean of G, share of observations with G > 0.5{p_end}
{synopt:{cmd:e(converged)}}1 if Nelder-Mead converged{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtptcoint_causality}{p_end}
{synopt:{cmd:e(model)}}{cmd:pstrvec} or {cmd:linear}{p_end}
{synopt:{cmd:e(depvars)}, {cmd:e(ect)}}system variables, error-correction term{p_end}
{synopt:{cmd:e(q)}, {cmd:e(qexp)}}selected transition variable (label, expression){p_end}
{synopt:{cmd:e(cov)}, {cmd:e(r2test)}}covariance and regime-2 hypothesis{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}coefficients and covariance{p_end}
{synopt:{cmd:e(b_lin)}, {cmd:e(V_lin)}}linear PVECM{p_end}
{synopt:{cmd:e(c)}}location parameters{p_end}
{synopt:{cmd:e(Sigma)}}error covariance (KN x KN){p_end}
{synopt:{cmd:e(lintest)}}LM_F and p for k = 1..3, LM chi2, pseudo-LRT; rows candidate x equation{p_end}
{synopt:{cmd:e(teras)}}F1, F2, F3 and p-values{p_end}
{synopt:{cmd:e(causality)}}chi2, df, p in regimes 1 and 2{p_end}
{synopt:{cmd:e(lr_b)}}long-run coefficients b (computed ECT only){p_end}
{synopt:{cmd:e(gs)}}unit, time, s and G for every observation{p_end}
{synopt:{cmd:e(grid)}}concentrated objective over the starting grid{p_end}
{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker references}{...}
{title:References}

{phang}
Gonzalez, A., T. Terasvirta, D. van Dijk and Y. Yang. 2017. Panel smooth transition
regression models. CREATES Research Paper 2017-36, Aarhus University.

{phang}
Li, J. 2006. Testing Granger causality in the presence of threshold effects.
{it:International Journal of Forecasting} 22: 771-780.
{browse "https://doi.org/10.1016/j.ijforecast.2006.01.003":doi:10.1016/j.ijforecast.2006.01.003}.

{phang}
Omay, T., M. Hasanov and N. Ucar. 2014. Energy consumption and economic growth:
Evidence from nonlinear panel cointegration and causality tests.
{it:Applied Econometrics} 34(2): 36-55.

{phang}
Terasvirta, T. 1994. Specification, estimation, and evaluation of smooth transition
autoregressive models. {it:Journal of the American Statistical Association} 89:
208-218.
{browse "https://doi.org/10.1080/01621459.1994.10476462":doi:10.1080/01621459.1994.10476462}.

{phang}
Tipoy, C. K., M. C. Breitenbach and M. F. Zerihun. 2018. Exchange rate misalignment
and economic growth: Evidence from nonlinear panel cointegration and Granger
causality tests. {it:Studies in Nonlinear Dynamics & Econometrics} 22(2).
{browse "https://doi.org/10.1515/snde-2016-0117":doi:10.1515/snde-2016-0117}.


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
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {bf:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
