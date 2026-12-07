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
{vieweralsosee "xtptcoint test" "help xtptcoint_test"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtunitroot" "help xtunitroot"}{...}
{viewerjumpto "Syntax" "xtptcoint_urtch##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urtch##description"}{...}
{viewerjumpto "Options" "xtptcoint_urtch##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urtch##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urtch##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_urtch##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_urtch##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urtch##results"}{...}
{viewerjumpto "References" "xtptcoint_urtch##references"}{...}
{viewerjumpto "Author" "xtptcoint_urtch##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urtch##alsosee"}{...}
{title:Title}

{p2colset 5 33 35 2}{...}
{p2col:{bf:xtptcoint urt, method(nliv)} {hline 2}}Nonlinear IV unit-root tests in panels
with cross-sectional dependency (Chang 2002){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {bf:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(nliv)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt tr:end}}adaptive detrending (eq. 29); default is adaptive demeaning (eq. 25){p_end}
{synopt:{opt noc:onstant}}no deterministic terms (eq. 8){p_end}
{synopt:{opt l:ags(#)}}fixed lag order p for all units{p_end}
{synopt:{opt maxl:ags(#)}}largest p searched by the criterion; default 4{p_end}
{synopt:{opt ic(bic|aic)}}lag criterion; default {cmd:bic}{p_end}
{synopt:{opt k(#)}}constant K of the instrument generating function; default 3{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of individual results{p_end}
{synopt:{opt l:evel(#)}}significance level (percent) for the written conclusion; default 5{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types: {cmd:series}, {cmd:igf},
{cmd:ci}, {cmd:units}, {cmd:compare}, {cmd:dist}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}
The panel must be {helpb xtset} and free of gaps within units; it may be unbalanced, as the
paper allows. Each unit needs at least 15 observations. {cmd:method(chang)},
{cmd:method(chang2002)} and {cmd:method(igf)} are synonyms.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:method(nliv)} tests the null that every unit has a unit root against the alternative
that some units are stationary, in panels whose errors may be correlated across units in any
way (Chang 2002). For each unit the augmented autoregression

{p 8 8 2}
y{sub:it} = alpha{sub:i} y{sub:i,t-1} + sum{sub:k=1..p_i} alpha{sub:ik} dy{sub:i,t-k} + e{sub:it}   (eq. 8)

{pstd}
is estimated by instrumental variables, with the lagged differences as their own instruments
and the lagged level instrumented by an integrable transformation of itself, the instrument
generating function (IGF)

{p 8 8 2}
F(y{sub:i,t-1}) = y{sub:i,t-1} exp(-c{sub:i} |y{sub:i,t-1}|),   c{sub:i} = K / (T{sub:i}{c 94}(1/2) s(dy{sub:i}))   (Sec. 6).

{pstd}
The IV t ratio Z{sub:i} = (alpha{sub:i} - 1)/s(alpha{sub:i}) (eqs. 16-17) is asymptotically
N(0,1) under the null (Theorem 3.3), and, because integrable transformations of different
integrated series are asymptotically orthogonal, the Z{sub:i} are asymptotically independent
across units even when the errors are cross-correlated (Lemma 4.2). The panel statistic

{p 8 8 2}
S{sub:N} = N{c 94}(-1/2) sum{sub:i} Z{sub:i}   (eq. 21)

{pstd}
is therefore N(0,1) (Theorem 4.3), with no bootstrap, no simulated critical values and no
condition on N: the theory uses T-asymptotics only. Because the limit of Z{sub:i} is N(0,1)
for every |alpha{sub:i}| {c 60}= 1, the IV estimates also give confidence intervals for
alpha{sub:i} that are valid near and at the unit root (eq. 20).


{marker options}{...}
{title:Options}

{phang}
{opt trend} and {opt noconstant} choose the deterministic part. By default the series are
adaptively demeaned (Sec. 5): y{sub:it} and y{sub:i,t-1} are both measured from the mean of
y{sub:i1}, ..., y{sub:i,t-1}, which uses only past values, so the instrument
F(y{sub:i,t-1}) stays predictable. {opt trend} replaces the mean by the OLS trend through
y{sub:i1}, ..., y{sub:i,t-1}, evaluated at t and t - 1; the lagged differences are then
measured from the recursive slope. {opt noconstant} uses the data as they are (eq. 8).

{phang}
{opt lags()}, {opt maxlags()} and {opt ic()}: the paper selects p{sub:i} unit by unit with the
BIC, with maxima 4 and 6, or fixes p at 2 or 4 (Sec. 7). The criterion is computed from the
OLS ADF regression with the chosen deterministic terms, with p = 0, ..., {it:maxlags} on a
common sample; {it:maxlags} is lowered for units with few observations.

{phang}
{opt k(#)} sets K. Larger values make the IGF more concentrated around zero and the test
more conservative (Chang 2002, footnote 3). The default 3 is the value used by the R package
{cmd:pdR}; the 2000 working-paper version of the article used K = 5.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Individual results.} For each unit: p{sub:i}; T{sub:i}, the observations in the
regression; the nonlinear IV estimate of alpha{sub:i}; Z{sub:i} with stars for a left-tail
rejection and its N(0,1) p-value; the 95% interval of eq. (20); and, for comparison, the OLS
ADF t ratio with a star when it is below the asymptotic 5% Dickey-Fuller value (-1.95, -2.86
or -3.41).

{pstd}
{bf:Panel statistics.} S{sub:N} with its N(0,1) p-value; the plain average of the ADF t
ratios (the unstandardised t-bar, for reference; the standardised IPS test is in
{helpb xtunitroot} {cmd:ips}); and the CD test of Pesaran (2004) on the IV residuals, computed
over the periods each pair of units has in common. A large CD shows the cross-section
dependence that the IPS test does not allow and S{sub:N} does.

{pstd}
{bf:Conclusion.} The decision uses S{sub:N}. A rejection says that the unit root is rejected
for some units, not for all (Sec. 2); the Z{sub:i} and the intervals show which.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Why the IV t ratio is normal.} The OLS t ratio has the Dickey-Fuller distribution because
the regressor y{sub:i,t-1} is nonstationary. The instrument F(y{sub:i,t-1}) is integrable: it
fades to zero when the series wanders far from the origin, so it behaves like a stationary
variable that is active only near the origin, and the t ratio becomes mixed normal with a
normal t ratio (Chang, Park and Phillips 2001). The {cmd:igf} graph shows where the
observations sit on F.

{pstd}
{bf:Finite samples.} The scale c{sub:i} is proportional to T{sub:i}{c 94}(-1/2), so in a given
sample the instrument is a smooth function of the standardised level. In checks with the
paper's design, Z{sub:i} with adaptive demeaning is close to N(0,1) (5% rejection rate about
6.6% at T = 50, the paper's S{sub:N} has 6.6% at N = 15, T = 50), while without deterministic
terms or with a trend Z{sub:i} has a positive mean and the test is conservative. Im and Pesaran
(2004) discuss the conditions under which the asymptotic independence of the Z{sub:i} holds;
with strong cross-section dependence and large N relative to T, read S{sub:N} together with
the CD test.

{pstd}
{bf:Unbalanced panels.} Each unit may have its own sample (Sec. 4); the paper requires only
that the shortest and longest samples grow at comparable rates (Assumption 4.1).

{pstd}
{bf:Comparison with R.} {cmd:pdR::IGF} implements the same estimator with four different
conventions: the recursive mean starts at the first observation of the regression instead of
y{sub:i1}; c{sub:i} uses the centred standard deviation of the changes of the demeaned series;
the residual variance is divided by T{sub:i} - p{sub:i} - 1 instead of T{sub:i} (eq. 17); and
p{sub:i} is searched over 1, ..., {it:maxlags}. With these conventions a numpy replica
reproduces {cmd:pdR} to six decimals, and with the paper's conventions it reproduces this
command to eight. {cmd:pdR}'s options {cmd:spec = 1, 2} add a constant or trend regressor to
the adaptively demeaned regression, which is not in the paper. See
{help xtptcoint_methods##nliv:xtptcoint methods}.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:method(nliv)}, {helpb xtptcointplot} draws:

{phang}
{cmd:series}: the panel, one line per unit.

{phang}
{cmd:igf}: the IGF u e{sup:-|u|} (Fig. 1 of the paper) with every observation of the panel
placed on it, u = c{sub:i} y{sub:i,t-1}; observations far from zero carry little weight.

{phang}
{cmd:ci}: alpha{sub:i} with the 95% intervals of eq. (20), sorted, with the unit root marked.

{phang}
{cmd:units}: Z{sub:i} by unit with the 5% critical value.

{phang}
{cmd:compare}: Z{sub:i} against the OLS ADF t ratio, with both 5% critical values.

{phang}
{cmd:dist}: the Z{sub:i} against N(0,1), and S{sub:N} on its N(0,1) null.

{phang}
{cmd:all} (default): dashboard of {cmd:igf}, {cmd:ci}, {cmd:compare} and {cmd:dist}.


{marker examples}{...}
{title:Examples}

{pstd}Real exchange rates, adaptive demeaning, BIC with at most 4 lags{p_end}
{phang2}{cmd:. xtptcoint urt lnq, method(nliv)}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot igf ci}{p_end}

{pstd}Homogeneous dynamics as in Sec. 7: p = 2 and p = 4{p_end}
{phang2}{cmd:. xtptcoint urt lnq, method(nliv) lags(2)}{p_end}
{phang2}{cmd:. xtptcoint urt lnq, method(nliv) lags(4)}{p_end}

{pstd}Trending series, K of the working paper{p_end}
{phang2}{cmd:. xtptcoint urt lny, method(nliv) trend k(5)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptcoint urt, method(nliv)} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of units{p_end}
{synopt:{cmd:r(Tmin)}, {cmd:r(Tmax)}}shortest and longest unit{p_end}
{synopt:{cmd:r(K)}}IGF constant{p_end}
{synopt:{cmd:r(S_N)}, {cmd:r(p_S_N)}}S{sub:N} and its N(0,1) p-value{p_end}
{synopt:{cmd:r(tbar_adf)}}average OLS ADF t ratio{p_end}
{synopt:{cmd:r(CD)}, {cmd:r(p_CD)}}CD test of the IV residuals{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(method)}}{cmd:nliv}{p_end}
{synopt:{cmd:r(det)}}{cmd:constant}, {cmd:trend} or {cmd:none}{p_end}
{synopt:{cmd:r(conclusion)}}written conclusion{p_end}
{synopt:{cmd:r(unitnames)}}unit labels{p_end}
{synopt:{cmd:r(depvar)}, {cmd:r(ivar)}, {cmd:r(tvar)}}variables{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}by unit: lags, T_i, c_i, alpha, se, Z, p_Z, lo95, hi95, t_adf{p_end}


{marker references}{...}
{title:References}

{phang}
Chang, Y. 2002. Nonlinear IV unit root tests in panels with cross-sectional dependency.
{it:Journal of Econometrics} 110: 261-292.
{browse "https://doi.org/10.1016/S0304-4076(02)00095-7":doi:10.1016/S0304-4076(02)00095-7}.

{phang}
Chang, Y., J. Y. Park and P. C. B. Phillips. 2001. Nonlinear econometric models with
cointegrated and deterministically trending regressors. {it:Econometrics Journal} 4: 1-36.
{browse "https://doi.org/10.1111/1368-423X.00054":doi:10.1111/1368-423X.00054}.

{phang}
Im, K. S. and M. H. Pesaran. 2004. On the panel unit root tests using nonlinear instrumental
variables. Working paper.
{browse "https://doi.org/10.2139/ssrn.482463":doi:10.2139/ssrn.482463}.

{phang}
Pesaran, M. H. 2004. General diagnostic tests for cross section dependence in panels.
CESifo Working Paper 1229.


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
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {bf:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
