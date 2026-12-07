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
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "xtpstr" "help xtpstr"}{...}
{vieweralsosee "xtpstrtest" "help xtpstrtest"}{...}
{vieweralsosee "xtpstr postestimation" "help xtpstr_postestimation"}{...}
{viewerjumpto "Syntax" "xtptcoint_ecm##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_ecm##description"}{...}
{viewerjumpto "Options" "xtptcoint_ecm##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_ecm##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_ecm##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_ecm##graphs"}{...}
{viewerjumpto "Postestimation" "xtptcoint_ecm##post"}{...}
{viewerjumpto "Examples" "xtptcoint_ecm##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_ecm##results"}{...}
{viewerjumpto "References" "xtptcoint_ecm##references"}{...}
{viewerjumpto "Author" "xtptcoint_ecm##author"}{...}
{viewerjumpto "Also see" "xtptcoint_ecm##alsosee"}{...}
{title:Title}

{p2colset 5 26 28 2}{...}
{p2col:{bf:xtptcoint ecm} {hline 2}}Panel smooth transition error-correction model
(PSTR-ECM; B{c e'}reau, L{c o'}pez-Villavicencio and Mignon 2010){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {bf:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint ecm} {depvar} {it:lrvars} {ifin} [{cmd:,} {it:options}]

{pstd}
{it:lrvars} are the regressors of the long-run relation, in levels (no time-series
operators). The data must be {cmd:xtset}; panels may be unbalanced but must have no
gaps.

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Step 1: long-run relation}
{synopt:{opt dols(type)}}{cmd:pooled} (default) or {cmd:groupmean} panel DOLS{p_end}
{synopt:{opt lead:s(#)}}leads of the differenced regressors; default 1{p_end}
{synopt:{opt lag:s(#)}}lags of the differenced regressors; default 1{p_end}
{synopt:{opt ect(varname)}}use this misalignment instead of estimating step 1{p_end}
{synopt:{opt gen:erate(name)}}name of the misalignment variable; default {cmd:_ecm_z}{p_end}
{synopt:{opt replace}}overwrite the variable named in {opt generate()}{p_end}

{syntab:Steps 2-4: error-correction model}
{synopt:{opt sr(varlist)}}short-run regressors; default {cmd:D.}{it:lrvars}{p_end}
{synopt:{opt ar:lags(#)}}lags of {cmd:D.}{it:depvar}; default 0, as in the paper{p_end}
{synopt:{opt thr:eshold(s)}}transition variable: {cmd:ect} (z_t-1, default), {cmd:dy} (dy_t-1) or a variable{p_end}
{synopt:{opt s:witches(m)}}order of the logistic function: {cmd:auto} (default), {cmd:1} or {cmd:2}{p_end}
{synopt:{opt alp:ha(#)}}level of the homogeneity tests; default 0.05{p_end}
{synopt:{opt force}}fit the PSTR-ECM even when linearity is not rejected{p_end}
{synopt:{opt time:fe}}add time effects{p_end}
{synopt:{opt l:evel(#)}}confidence level of the graphs{p_end}

{syntab:Graphs}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw these graph types (see {help xtptcoint_ecm##graphs:Graphs}){p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcoint ecm} fits the nonlinear panel error-correction model of
B{c e'}reau, L{c o'}pez-Villavicencio and Mignon (2010). The speed at which {it:y}
returns to its long-run value changes smoothly with the size or the sign of the
past misalignment, or with another transition variable. The four steps follow the
paper.

{phang2}
1. {bf:Long-run relation} by panel dynamic OLS (eq. 12),
y_it = mu_i + b'x_it + sum_j d_ij' dx_i,t+j + e_it, j = -lags, ..., leads, and the
misalignment z_it = y_it - mu_i - b'x_it (eq. 7). With {cmd:dols(pooled)} the slope
is the pooled DOLS estimator of Kao and Chiang (2000), with the leads and lags
specific to each unit as in Mark and Sul (2003). With {cmd:dols(groupmean)} it is
the group mean of the unit DOLS estimates (Pedroni 2001).{p_end}
{phang2}
2. {bf:Linear ECM} (eq. 13), dy_it = mu_i + theta z_i,t-1 + beta'dx_it + e_it, by the
within estimator with cluster-robust standard errors.{p_end}
{phang2}
3. {bf:Homogeneity (linearity) tests} of Gonz{c a'}lez et al. (2005, 2017) in the
transition variable, for m = 1 and m = 2. The order m with the smallest p-value
is retained; when the two p-values are equal to four decimals the smaller BIC
decides (footnote 23 of the paper). If linearity is rejected for neither order,
the linear ECM is the model (the paper's {it:Linear} entries).{p_end}
{phang2}
4. {bf:PSTR-ECM} (eqs. 5-6),
dy_it = mu_i + theta z_i,t-1 + beta'dx_it + [theta* z_i,t-1 + beta*'dx_it]
g(s_it; gamma, c) + e_it, with logistic g of order m. All regressors switch, as
in eq. (5). The model is fitted by {helpb xtpstr}: within transformation,
grid search, then NLS.{p_end}

{pstd}
The output reproduces the layout of Tables 2-3 of the paper: theta (regime 1, g = 0)
and theta + theta* (regime 2, g = 1) with t-statistics, and gamma and c. It adds the
half-lives of a misalignment in each regime and in the linear ECM.

{pstd}
{cmd:xtptcoint ecm} needs {helpb xtpstr} (PTFrontier, library 1).


{marker options}{...}
{title:Options}

{dlgtab:Step 1}

{phang}
{opt dols(pooled|groupmean)} chooses the panel DOLS estimator. {cmd:pooled}: the
unit constants and lead/lag terms are partialled out unit by unit, and the slope is
estimated from the pooled residuals. The variance is
A^-1 (sum_i w_i^2 X_i'X_i) A^-1, where w_i^2 is the Bartlett long-run variance of
unit i (bandwidth floor(4(T_i/100)^(2/9))). {cmd:groupmean}: the average of the unit
slopes, with t = N^-1/2 sum_i t_i (Pedroni 2001).

{phang}
{opt leads(#)} and {opt lags(#)} set the leads and lags of dx in the DOLS
regression. Each unit needs at least k(leads + lags + 2) + 6 observations after
trimming.

{phang}
{opt ect(varname)} skips step 1 and uses {it:varname} as the misalignment z, for
example a misalignment from FMOLS or from another relation.

{phang}
{opt generate(name)} and {opt replace} name the misalignment variable. The
default {cmd:_ecm_z} is overwritten at each call. The variable stays in the data
because the PSTR coefficients refer to {cmd:L.}{it:name}.

{dlgtab:Steps 2-4}

{phang}
{opt sr(varlist)} sets the short-run regressors. The default is the first
difference of every long-run regressor, as in eq. (13). Time-series operators are
allowed.

{phang}
{opt arlags(#)} adds lagged dy. The paper drops them because they were
insignificant and because the PSTR assumes no lagged dependent variable. With
lags, the within estimator has an O(1/T) bias.

{phang}
{opt threshold(ect|dy|varname)} sets the transition variable:
{cmd:ect} is the lagged misalignment z_i,t-1 (Table 2), {cmd:dy} is dy_i,t-1
(Table 3), and any other entry is taken as a variable (time-series operators
allowed).

{phang}
{opt switches(auto|1|2)} sets the order m of the logistic function. m = 1 gives
two regimes, below and above c. m = 2 gives a band [c1, c2] with an outer regime.
{cmd:auto} applies the paper's rule (step 3).

{phang}
{opt alpha(#)} is the level at which linearity is rejected in step 3. {opt force}
fits the PSTR-ECM even when linearity is not rejected.

{phang}
{opt timefe} adds time effects to steps 2-4.


{marker output}{...}
{title:Interpreting the output}

{phang}
{bf:Step 1} lists the long-run slopes with their long-run-variance standard
errors. These standard errors ignore the estimation of the misalignment in later
steps, which is harmless because b is super-consistent.{p_end}
{phang}
{bf:Step 2} gives the average adjustment coefficient theta of the linear ECM.
theta < 0 means error correction. The half-life is ln(0.5)/ln|1 + theta| periods.{p_end}
{phang}
{bf:Step 3} gives the LM tests (chi2 and F versions) and the
heteroskedasticity-robust p-value of {helpb xtpstrtest}. The decision uses the
F version (LM_F).{p_end}
{phang}
{bf:Step 4}, column {it:Regime 1}, gives the coefficients when g = 0 (theta and
beta). Column {it:Regime 2} gives them when g = 1 (theta + theta*, beta + beta*),
with delta-method standard errors. With z_t-1 as the transition variable and
m = 1, regime 1 holds below c and regime 2 above c. In the paper, the
misalignment is corrected in regime 2 but not in regime 1.{p_end}
{phang}
{bf:gamma} is the slope of the transition, applied to the raw transition variable.
{bf:gamma x sd(s)^m} is the scale-free version (Gonz{c a'}lez et al. 2017).
When the scale-free value reaches 1000, the upper bound in {helpb xtpstr}, the
switch between the regimes is abrupt (a threshold model).{p_end}
{phang}
{bf:Half-lives} are given for each regime. "no reversion" means theta >= 0 or
|1 + theta| >= 1. {bf:Mean of g} and the {bf:share of observations with g > 0.5}
show how the sample is split between the regimes.{p_end}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Two-step inference.} Steps 2-4 treat z as data. Because the DOLS slope
converges at rate T sqrt(N) (pooled) or T (unit), this does not change the
limit distribution of the short-run coefficients.

{pstd}
{bf:Unit means.} z is centred on each unit's mean (eq. 7). When adjustment is
asymmetric, the misalignment does not have mean zero, and c is measured relative
to each unit's mean. Use {opt ect()} to supply a misalignment that is not
centred this way.

{pstd}
{bf:Half-lives.} The paper does not state its formula. The half-lives here are
the standard ln(0.5)/ln|1 + theta|. They are exact for a pure autoregressive
misalignment and give the time to halve a deviation within one regime. The
{cmd:decay} graph shows the full nonlinear path, along which the regime changes
as the deviation shrinks.

{pstd}
{bf:Choice of the transition variable.} Run the command with {cmd:threshold(ect)}
and with {cmd:threshold(dy)} and compare the step 3 p-values, as the paper does
across Tables 2 and 3. {helpb xtpstrtest} compares several candidates at once.

{pstd}
{bf:Cross-checks.} The pooled DOLS step equals an independent matrix replica to
10 decimals. {cmd:dols(groupmean)} equals the Pedroni group-mean DOLS of
{cmd:xtcointreg, est(dols)} to 8 decimals. Step 4 is {helpb xtpstr}, validated
in library 1.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:xtptcoint ecm}, {helpb xtptcointplot} draws the following types:

{synoptset 14}{...}
{synopt:{cmd:misalign}}z_it over time by unit, with the location c (paper, Figs. 3-7){p_end}
{synopt:{cmd:gtime}}g(s_it) over time by unit (Figs. 3-7){p_end}
{synopt:{cmd:transition}}g(s) with every observation, over the histogram of s (Figs. 1-2){p_end}
{synopt:{cmd:speed}}effective adjustment theta + theta* g(s) with a delta-method band, and the linear theta{p_end}
{synopt:{cmd:decay}}path z_h/z_0 of a misalignment from the 5th, 25th, 75th and 95th
percentiles of z, iterating z_h+1 = [1 + theta + theta* g(z_h)] z_h (dx = 0, no shocks),
against the linear ECM; transition variable z_t-1 only{p_end}
{synopt:{cmd:all}}dashboard: transition, speed, decay and gtime{p_end}

{pstd}
When the linear model is retained, only {cmd:misalign} is available. Example
figures are in the {cmd:figures} folder of the package ({cmd:ec_*.png}).


{marker post}{...}
{title:Postestimation}

{pstd}
After a PSTR-ECM fit, the results in {cmd:e()} are those of {helpb xtpstr}, with
the PSTR-ECM results added under the {cmd:ecm_} prefix. All the
{help xtpstr_postestimation:xtpstr postestimation} commands therefore apply.
{cmd:estat remaining} tests for remaining nonlinearity. {cmd:estat constancy}
tests parameter constancy. {cmd:estat transition} and {cmd:predict} work as
after {cmd:xtpstr}. Typing {cmd:xtpstr} replays the full coefficient table.


{marker examples}{...}
{title:Examples}

{pstd}Setup (simulated panel with a nonlinear error-correction mechanism):{p_end}
{phang2}{cmd:. net get xtptcoint}{p_end}
{phang2}{cmd:. do xtptcoint_example.do}{p_end}

{pstd}Pooled DOLS, z_t-1 as transition variable, m by the paper's rule:{p_end}
{phang2}{cmd:. xtptcoint ecm y x1 x2}{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. estat remaining}{p_end}

{pstd}Group-mean DOLS with two leads and lags, quadratic logistic:{p_end}
{phang2}{cmd:. xtptcoint ecm y x1 x2, dols(groupmean) leads(2) lags(2) switches(2)}{p_end}

{pstd}The real exchange rate change dy_t-1 as transition variable (Table 3):{p_end}
{phang2}{cmd:. xtptcoint ecm y x1 x2, threshold(dy)}{p_end}

{pstd}A misalignment estimated elsewhere:{p_end}
{phang2}{cmd:. xtptcoint ecm y x1 x2, ect(mymis) graph}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
After a PSTR-ECM fit, {cmd:e()} holds the results of {helpb xtpstr} (e(b), e(V),
e(gamma), e(c1), e(m), e(bic), ...) together with the items below. When the linear
ECM is retained, it holds the results of {cmd:xtreg, fe} with the same additions.

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(ecm_theta_lin)}}theta of the linear ECM{p_end}
{synopt:{cmd:e(ecm_theta_lin_se)}}its standard error{p_end}
{synopt:{cmd:e(ecm_hl_lin)}}its half-life{p_end}
{synopt:{cmd:e(ecm_theta1)}}theta, regime 1{p_end}
{synopt:{cmd:e(ecm_theta1_se)}}its standard error{p_end}
{synopt:{cmd:e(ecm_theta2)}}theta + theta*, regime 2{p_end}
{synopt:{cmd:e(ecm_theta2_se)}}its standard error{p_end}
{synopt:{cmd:e(ecm_hl1)}, {cmd:e(ecm_hl2)}}half-lives in the two regimes{p_end}
{synopt:{cmd:e(ecm_gmean)}}mean of g{p_end}
{synopt:{cmd:e(ecm_share2)}}share of observations with g > 0.5{p_end}
{synopt:{cmd:e(ecm_p_m1)}, {cmd:e(ecm_p_m2)}}LM_F p-values of the homogeneity tests{p_end}
{synopt:{cmd:e(ecm_msel)}}selected m (0 = linear){p_end}
{synopt:{cmd:e(ecm_leads)}, {cmd:e(ecm_lags)}}DOLS leads and lags{p_end}
{synopt:{cmd:e(ecm_arlags)}}lags of dy{p_end}
{synopt:{cmd:e(ecm_alpha)}}level of the homogeneity tests{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(ecm_cmd)}}{cmd:xtptcoint ecm}{p_end}
{synopt:{cmd:e(ecm_model)}}{cmd:pstr} or {cmd:linear}{p_end}
{synopt:{cmd:e(ecm_dols)}}DOLS type{p_end}
{synopt:{cmd:e(ecm_depvar)}}dependent variable{p_end}
{synopt:{cmd:e(ecm_xvars)}}long-run regressors{p_end}
{synopt:{cmd:e(ecm_sr)}}short-run regressors{p_end}
{synopt:{cmd:e(ecm_z)}}misalignment variable{p_end}
{synopt:{cmd:e(ecm_q)}}transition variable{p_end}
{synopt:{cmd:e(ecm_qtype)}}{cmd:ect}, {cmd:dy} or {cmd:var}{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(ecm_beta)}}DOLS long-run slopes{p_end}
{synopt:{cmd:e(ecm_V)}}their variance{p_end}
{synopt:{cmd:e(ecm_dolsunit)}}by unit: (b_i, se_i,) T_i, w_i^2{p_end}
{synopt:{cmd:e(ecm_lintest)}}homogeneity tests, rows m = 1, 2 (columns as in {helpb xtpstrtest}){p_end}
{synopt:{cmd:e(ecm_regimes)}}coefficient, s.e. and p-value in each regime{p_end}


{marker references}{...}
{title:References}

{phang}
B{c e'}reau, S., A. L{c o'}pez-Villavicencio and V. Mignon. 2010. Nonlinear
adjustment of the real exchange rate towards its equilibrium value: A panel smooth
transition error correction modelling. {it:Economic Modelling} 27: 404-416.
{browse "https://doi.org/10.1016/j.econmod.2009.10.007":doi:10.1016/j.econmod.2009.10.007}.

{phang}
Gonz{c a'}lez, A., T. Ter{c a:}svirta, D. van Dijk and Y. Yang. 2005, revised 2017.
Panel smooth transition regression models. CREATES Research Paper 2017-36, Aarhus
University; SSE/EFI Working Paper 604, Stockholm School of Economics.

{phang}
Kao, C. and M.-H. Chiang. 2000. On the estimation and inference of a cointegrated
regression in panel data. {it:Advances in Econometrics} 15: 179-222.
{browse "https://doi.org/10.1016/S0731-9053(00)15007-8":doi:10.1016/S0731-9053(00)15007-8}.

{phang}
Mark, N. C. and D. Sul. 2003. Cointegration vector estimation by panel DOLS and
long-run money demand. {it:Oxford Bulletin of Economics and Statistics} 65: 655-680.
{browse "https://doi.org/10.1111/j.1468-0084.2003.00066.x":doi:10.1111/j.1468-0084.2003.00066.x}.

{phang}
Pedroni, P. 2001. Purchasing power parity tests in cointegrated panels.
{it:Review of Economics and Statistics} 83: 727-731.
{browse "https://doi.org/10.1162/003465301753237803":doi:10.1162/003465301753237803}.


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
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {bf:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}
{p_end}
