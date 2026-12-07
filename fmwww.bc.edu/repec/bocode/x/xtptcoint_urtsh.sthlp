{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(uo|eo)" "help xtptcoint_urt"}{...}
{vieweralsosee "xtptcoint urt, method(bc)" "help xtptcoint_urtbc"}{...}
{vieweralsosee "xtptcoint urt, method(ncips)" "help xtptcoint_urtnc"}{...}
{vieweralsosee "xtptcoint urt, method(lstt|lsttestar)" "help xtptcoint_urtlstt"}{...}
{vieweralsosee "xtptcoint urt, method(ffips)" "help xtptcoint_urtff"}{...}
{vieweralsosee "xtptcoint urt, method(plstar)" "help xtptcoint_urtps"}{...}
{vieweralsosee "xtptcoint urt, method(nliv)" "help xtptcoint_urtch"}{...}
{vieweralsosee "xtptcoint test" "help xtptcoint_test"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtunitroot" "help xtunitroot"}{...}
{viewerjumpto "Syntax" "xtptcoint_urtsh##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urtsh##description"}{...}
{viewerjumpto "Options" "xtptcoint_urtsh##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urtsh##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urtsh##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_urtsh##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_urtsh##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urtsh##results"}{...}
{viewerjumpto "References" "xtptcoint_urtsh##references"}{...}
{viewerjumpto "Author" "xtptcoint_urtsh##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urtsh##alsosee"}{...}
{title:Title}

{p2colset 5 33 35 2}{...}
{p2col:{bf:xtptcoint urt, method(rtar)} {hline 2}}Robust unit-root tests for a panel
momentum-TAR model under cross-section dependence (Shin 2011){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {bf:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(rtar)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt tr:end}}mean function with a linear trend; default is a constant mean{p_end}
{synopt:{opt ell(#)}}Huber constant for the rotated errors; default 2 ({cmd:ell(0)}: sign){p_end}
{synopt:{opt m(#)}}Huber constant for the instruments; default 0 (sign instruments){p_end}
{synopt:{opt rot:ation(chol|sym)}}square root of Sigma_u used to remove the
cross-section dependence; default {cmd:chol}{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of individual results{p_end}
{synopt:{opt l:evel(#)}}significance level (percent) for the written conclusion; default 5{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types: {cmd:series}, {cmd:units},
{cmd:asym}, {cmd:huber}, {cmd:dist}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}
The panel must be {helpb xtset}, balanced and free of gaps, with T - 2 {c 62} N.
{cmd:method(shin)}, {cmd:method(shin2011)}, {cmd:method(robusttar)} and
{cmd:method(mtar)} are synonyms.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:method(rtar)} tests the null of a unit root in every unit against the alternative that
some units revert to their mean, with a speed of adjustment that depends on the direction of
the last change (a momentum threshold autoregression, Enders and Granger 1998). The model of
Shin (2011, eq. 2.1) is

{p 8 8 2}
dy{sub:it} = rho{sub:1i} (y{sub:i,t-1} - mu{sub:i,t-1}) I{sub:1it} +
rho{sub:2i} (y{sub:i,t-1} - mu{sub:i,t-1}) I{sub:2it} + u{sub:it},

{pstd}
with I{sub:1it} = I(dy{sub:i,t-1} {c 62} 0), I{sub:2it} = 1 - I{sub:1it}, mu{sub:it} = mu{sub:i}
or beta{sub:i0} + beta{sub:i1}t, and errors u{sub:t} = (u{sub:1t}, ..., u{sub:nt})' that are
correlated across units with covariance Sigma_u. The null is rho{sub:1i} = rho{sub:2i} = 0
for all i, the alternative rho{sub:ki} {c 60}= 0 with at least one strict inequality.

{pstd}
The test is built to be robust in three directions at once. (i) {bf:Cross-section
dependence.} The differences z{sub:t} = dy{sub:t} are rotated by a square root of
Sigma_u{c 94}-1, z*{sub:t} = Gamma z{sub:t}, so that the rotated errors are uncorrelated
across units under the null. (ii) {bf:Outliers.} Large rotated errors are discounted with the
Huber function h{sub:l}(x) = -1, x/l, 1 for x {c 60} -l, |x| {c 60}= l, x {c 62} l
(Huber 1981); l = 0 gives the sign function. (iii) {bf:Nonstandard limits.} The regressor
is replaced by the instrument h{sub:kit} = h{sub:m}((y{sub:i,t-1} - mu{sub:i,t-1})/sigma{sub:i})
I{sub:kit}, a bounded function of the level, with the mean adjusted recursively (Shin and So
2001) so that the products form a martingale difference sequence. The unit statistics

{p 8 8 2}
tau{sub:ki} = sum{sub:t} h{sub:kit} z*H{sub:it} / {c -(}s (sum{sub:t} h{sub:kit}{c 94}2){c 94}(1/2){c )-},
k = 1, 2,

{pstd}
are therefore asymptotically independent N(0,1) under the null (Theorem 2.1), whatever the
cross-section covariance, and the panel statistics have standard null distributions:

{p 8 8 2}
tau-bar = (2n){c 94}(-1/2) sum{sub:i,k} tau{sub:ki} ~ N(0,1), left tail{break}
P = -2 sum{sub:i,k} ln Phi(tau{sub:ki}) ~ chi2(4n) (Fisher type, Choi 2001){break}
W- = sum{sub:i,k} tau{sub:ki}{c 94}2 I(tau{sub:ki} {c 60} 0) ~ chi-bar-square with 2n components{break}
W-bar- = sum{sub:k} (n{c 94}(-1/2) sum{sub:i} tau{sub:ki}){c 94}2 I(. {c 60} 0) ~ chi-bar-square with 2 components{break}
W = sum{sub:i,k} tau{sub:ki}{c 94}2 ~ chi2(2n) (two-sided Wald)

{pstd}
where a chi-bar-square with L components has P(X {c 62} x) = sum{sub:l=1..L} C(L,l)
2{c 94}(-L) P(chi2(l) {c 62} x). No simulated critical values, no bootstrap and no lag
selection are needed.


{marker options}{...}
{title:Options}

{phang}
{opt trend} adjusts y{sub:i,t-1} by the recursive OLS trend: the fitted value at t - 1 of the
regression of y{sub:i1}, ..., y{sub:i,t-1} on (1, s) (Shin 2011, Sec. 2). The differences are
demeaned before Sigma_u is estimated, since under the null they have a drift. Without
{cmd:trend}, mu{sub:i,t-1} is the mean of y{sub:i1}, ..., y{sub:i,t-1}, as in the paper's
application.

{phang}
{opt ell(#)} is the Huber constant l applied to the rotated errors. Shin recommends
(l, m) = (2, 0) for errors with finite variance (best size, power not below the other
choices) and (l, m) = (0, 2) for infinite-variance errors such as Cauchy (Sec. 3).

{phang}
{opt m(#)} is the Huber constant m applied to the standardised levels in the instruments;
{cmd:m(0)} gives sign instruments, sign(y{sub:i,t-1} - mu{sub:i,t-1}) I{sub:kit}.

{phang}
{opt rotation(chol|sym)} chooses Gamma with Gamma Sigma_u Gamma' = I. {cmd:chol} (default)
uses the inverse of the lower Cholesky factor of Sigma_u, the triangular (LU) decomposition
of the paper. {cmd:sym} uses the symmetric root Sigma_u{c 94}(-1/2), which does not depend on
the order of the units. Sigma_u = T{c 94}-1 sum{sub:t} z{sub:t}z{sub:t}' is the paper's
estimator for T {c 62} n.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Header.} The mean function, the rotation, the average pairwise correlation of the
differenced series (Shin reports 0.626 for the Canadian provinces), the Huber constants, the
share of rotated errors beyond +/- l (these are discounted) and the share of observations in
the up regime (dy{sub:i,t-1} {c 62} 0).

{pstd}
{bf:Individual results.} For each unit: the share of up-regime periods; tau{sub:1i} (up regime)
and tau{sub:2i} (down regime), each N(0,1) under the null, with stars for a left-tail rejection;
W-{sub:i} = tau{sub:1i}{c 94}2 I(tau{sub:1i} {c 60} 0) + tau{sub:2i}{c 94}2 I(tau{sub:2i} {c 60} 0)
and its chi-bar-square(2) p-value. A unit with tau{sub:1i} clearly below tau{sub:2i} adjusts
faster after rises than after falls; a negative tau in one regime only is the asymmetric
adjustment that the TAR model allows and a linear test averages away.

{pstd}
{bf:Panel statistics.} tau-bar, P, W-, W-bar- and W with their null distributions and
p-values. tau-bar, P, W- and W-bar- are one-sided (they use only evidence of mean reversion);
W is two-sided and is shown for reference.

{pstd}
{bf:Conclusion.} Following Shin's simulation results (Sec. 3), the written conclusion uses
tau-bar when the cross-section dependence is weak and P when it is strong; the command treats
an average correlation above 0.5 as strong (the paper's weak and strong designs have averages
below 0.1 and above 0.6). A rejection says that the unit root is rejected for some units, not
for all of them.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Which test to read.} The paper's size and power study (Tables 3.1-3.2) gives: tau-bar has
the best power under weak dependence; P and W- under strong dependence; W-bar- is the most
conservative. Tests with m = 2 can be oversized in small samples. All four keep their size
under normal-mixture, ARCH and Cauchy errors, which is the point of the construction.

{pstd}
{bf:Sample size.} Sigma_u must be invertible, so the command requires T - 2 {c 62} N (two
periods are used by the differences and the regime indicator) and T {c 62}= 12. When N is
large relative to T, the paper suggests a factor-model estimate of Sigma_u instead; this is not
implemented.

{pstd}
{bf:Ordering and rotation.} With {cmd:rotation(chol)} the rotated errors, and so the
statistics, depend slightly on the order of the units. {cmd:rotation(sym)} removes this
dependence and has the same limit.

{pstd}
{bf:Replication.} The p-values of Table 4.1 of the paper are reproduced from its statistics
by the command's null distributions, which confirms the chi-bar-square weights: for example
W-bar- = 0.00 gives p = 0.75 and W- = 4.46 (2n = 20) gives p = 0.89. The Canadian provincial
unemployment data of the application are not distributed with the package. See
{help xtptcoint_methods##rtar:xtptcoint methods}.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:method(rtar)}, {helpb xtptcointplot} draws:

{phang}
{cmd:series}: the levels and the first differences (the regime indicator), as Figs. 4.1-4.2 of
the paper.

{phang}
{cmd:units}: tau{sub:1i} and tau{sub:2i} by unit with the 5% critical value -1.645.

{phang}
{cmd:asym}: the asymmetry map, tau{sub:2i} against tau{sub:1i}, with the 45-degree line
(symmetric adjustment) and the critical values marking units that revert in one regime only.

{phang}
{cmd:huber}: the distribution of the rotated errors z* with the Huber bounds +/- l and the
N(0,1) density.

{phang}
{cmd:dist}: the limiting null distributions of tau-bar, P and W-, with the observed values
and the 5% rejection regions.

{phang}
{cmd:all} (default): dashboard of {cmd:series}, {cmd:asym}, {cmd:huber} and {cmd:dist}.


{marker examples}{...}
{title:Examples}

{pstd}Unemployment rates, the paper's recommended (l, m) = (2, 0){p_end}
{phang2}{cmd:. xtptcoint urt urate, method(rtar)}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot asym huber}{p_end}

{pstd}Heavy tails: sign errors and Huber instruments{p_end}
{phang2}{cmd:. xtptcoint urt urate, method(rtar) ell(0) m(2)}{p_end}

{pstd}The four settings of Table 4.1{p_end}
{phang2}{cmd:. foreach l in 0 2 {c -(}}{p_end}
{phang2}{cmd:.     foreach m in 0 2 {c -(}}{p_end}
{phang2}{cmd:.         qui xtptcoint urt urate, method(rtar) ell(`l') m(`m')}{p_end}
{phang2}{cmd:.         di "l=`l' m=`m': tau-bar " %6.2f r(tau_bar) " P " %6.2f r(P)}{p_end}
{phang2}{cmd:.     {c )-}}{p_end}
{phang2}{cmd:. {c )-}}{p_end}

{pstd}Trending series, order-free rotation{p_end}
{phang2}{cmd:. xtptcoint urt lny, method(rtar) trend rotation(sym)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptcoint urt, method(rtar)} stores the following in {cmd:r()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synopt:{cmd:r(T_est)}}periods used, T - 2{p_end}
{synopt:{cmd:r(ell)}, {cmd:r(m)}}Huber constants{p_end}
{synopt:{cmd:r(tau_bar)}, {cmd:r(p_tau_bar)}}tau-bar and its N(0,1) p-value{p_end}
{synopt:{cmd:r(P)}, {cmd:r(p_P)}}Fisher-type P and its chi2(4n) p-value{p_end}
{synopt:{cmd:r(W_minus)}, {cmd:r(p_W_minus)}}W- and its chi-bar-square p-value{p_end}
{synopt:{cmd:r(Wbar_minus)}, {cmd:r(p_Wbar_minus)}}W-bar- and its p-value{p_end}
{synopt:{cmd:r(W)}, {cmd:r(p_W)}}W and its chi2(2n) p-value{p_end}
{synopt:{cmd:r(share_up)}}mean share of up-regime periods{p_end}
{synopt:{cmd:r(rho_bar)}}average pairwise correlation of the differences{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(method)}}{cmd:rtar}{p_end}
{synopt:{cmd:r(det)}}mean function{p_end}
{synopt:{cmd:r(rotation)}}rotation{p_end}
{synopt:{cmd:r(conclusion)}}written conclusion{p_end}
{synopt:{cmd:r(unitnames)}}unit labels{p_end}
{synopt:{cmd:r(depvar)}, {cmd:r(ivar)}, {cmd:r(tvar)}}variables{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}by unit: tau1, tau2, p1, p2, W, p(W), W-, p(W-), share_up, n_up{p_end}
{synopt:{cmd:r(stats)}}panel statistics: value, p-value, df{p_end}


{marker references}{...}
{title:References}

{phang}
Choi, I. 2001. Unit root tests for panel data. {it:Journal of International Money and Finance}
20: 249-272.
{browse "https://doi.org/10.1016/S0261-5606(00)00048-6":doi:10.1016/S0261-5606(00)00048-6}.

{phang}
Enders, W. and C. W. J. Granger. 1998. Unit-root tests and asymmetric adjustment with an
example using the term structure of interest rates. {it:Journal of Business & Economic
Statistics} 16: 304-311.
{browse "https://doi.org/10.1080/07350015.1998.10524769":doi:10.1080/07350015.1998.10524769}.

{phang}
Huber, P. J. 1981. {it:Robust Statistics}. New York: Wiley.

{phang}
Shin, D. W. 2011. Robust unit root tests for a panel TAR model. {it:The Korean Journal of
Applied Statistics} 24: 11-23.
{browse "https://doi.org/10.5351/KJAS.2011.24.1.011":doi:10.5351/KJAS.2011.24.1.011}.

{phang}
Shin, D. W. and S. Kang. 2006. An instrumental variable approach for panel unit root tests
under cross-sectional dependence. {it:Journal of Econometrics} 134: 215-234.
{browse "https://doi.org/10.1016/j.jeconom.2005.06.021":doi:10.1016/j.jeconom.2005.06.021}.

{phang}
Shin, D. W. and B. S. So. 2001. Recursive mean adjustment for unit root tests. {it:Journal of
Time Series Analysis} 22: 595-612.
{browse "https://doi.org/10.1111/1467-9892.00243":doi:10.1111/1467-9892.00243}.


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
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {bf:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
