{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(uo|eo)" "help xtptcoint_urt"}{...}
{vieweralsosee "xtptcoint urt, method(bc)" "help xtptcoint_urtbc"}{...}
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
{viewerjumpto "Syntax" "xtptcoint_urtnc##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urtnc##description"}{...}
{viewerjumpto "Options" "xtptcoint_urtnc##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urtnc##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urtnc##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_urtnc##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_urtnc##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urtnc##results"}{...}
{viewerjumpto "References" "xtptcoint_urtnc##references"}{...}
{viewerjumpto "Author" "xtptcoint_urtnc##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urtnc##alsosee"}{...}
{title:Title}

{p2colset 5 34 36 2}{...}
{p2col:{bf:xtptcoint urt, method(ncips)} {hline 2}}Nonlinear cross-sectionally augmented
panel unit-root test (Cerrato, de Peretti, Larsson and Sarantis){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {bf:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(ncips)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt noc:onstant}}no intercept, series used as they are{p_end}
{synopt:{opt tr:end}}series detrended unit by unit, intercept in the regression{p_end}
{synopt:{opt l:ags(#)}}fixed lag order p for all units{p_end}
{synopt:{opt maxl:ags(#)}}largest p for the information criterion; default
floor(4(T/100){c 94}0.25){p_end}
{synopt:{opt ic(sic|aic)}}information criterion for p{sub:i}; default {cmd:sic}{p_end}
{synopt:{opt csa(dy|eq16)}}augmentation with p {c 62} 0: {cmd:dy} adds lags of the mean of dy
(default); {cmd:eq16} uses the lags of d mean(y{c 94}3) of CDLS eq. (16){p_end}

{syntab:Null distribution}
{synopt:{opt cvr:eps(#)}}simulations of the null distribution at the sample's N and T;
default 2000{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt nosim}}no simulation; the paper's critical values are shown when (N, T) is a
cell of its tables{p_end}
{synopt:{opt l:evel(#)}}significance level (percent) for the written conclusion; default 5{p_end}

{syntab:Reporting and graphs}
{synopt:{opt nounit:s}}suppress the table of individual statistics{p_end}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}draw the listed graph types: {cmd:units}, {cmd:compare},
{cmd:dist}, {cmd:csa}, {cmd:series}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}
The panel must be {helpb xtset}, balanced and free of gaps. {cmd:method(cdls)} and
{cmd:method(ncadf)} are synonyms.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:method(ncips)} tests the null of a unit root in every series of a panel against the
alternative that a share of the units follows a globally stationary exponential smooth
transition autoregression (ESTAR), when the units are linked by an unobserved common factor.
For unit i,

{p 8 8 2}
dy{sub:it} = nu{sub:i} y{sub:i,t-1} [1 - exp(-theta{sub:i} y{sub:i,t-1}{c 94}2)] +
gamma{sub:i} f{sub:t} + e{sub:it}   (CDLS eq. 3),

{pstd}
H0: theta{sub:i} = 0 for all i, H1: theta{sub:i} {c 62} 0 for a share of the units. A Taylor
expansion as in Kapetanios, Shin and Snell (2003) and the cross-section averages of Pesaran
(2007) give the nonlinear cross-sectionally augmented Dickey-Fuller (NCADF) regression

{p 8 8 2}
dy{sub:it} = a{sub:i} + b{sub:i} y{sub:i,t-1}{c 94}3 + c{sub:i} dybar{sub:t} +
d{sub:i} mean(y{c 94}3){sub:t-1} + e{sub:it}   (CDLS eq. 8),

{pstd}
where dybar{sub:t} and mean(y{c 94}3){sub:t-1} are averages over units. The individual
statistic t{sub:i} is the t ratio on b{sub:i}; the panel statistic NCIPS is the mean of the
t{sub:i} (CDLS eq. 11). Both are left-tailed and have nonstandard distributions.

{pstd}
For comparison the command also computes the linear CADF statistics and their mean CIPS of
Pesaran (2007), as the paper does in its applications, from the same series and lags.


{marker options}{...}
{title:Options}

{phang}
{opt noconstant} and {opt trend} set the deterministic terms. By default the series are
demeaned unit by unit and the regression contains an intercept (CDLS footnotes 9 and 10);
this is the case of the paper's tables. With {opt trend} the series are detrended by least
squares before the regression.

{phang}
{opt lags(#)} fixes p{sub:i} = #. Otherwise p{sub:i} is chosen unit by unit by
{opt ic()} between 0 and {opt maxlags()}, on the common sample t = {it:maxlags} + 2, ..., T,
which is also the estimation sample. The augmented regression adds dy{sub:i,t-j} and
dybar{sub:t-j}, j = 1, ..., p{sub:i}.

{phang}
{opt csa(eq16)} follows CDLS eq. (16) literally: the averages are mean(y{c 94}3){sub:t-1} and
d mean(y{c 94}3){sub:t-j}, j = 0, ..., p, in place of dybar{sub:t-j}. With p = 0 this differs
from eq. (8), which the paper uses for its tables; see
{help xtptcoint_methods##ncips:xtptcoint methods}.

{phang}
{opt cvreps(#)} sets the number of simulations of the null distribution. The panel is
simulated as in the paper's Table 14: y{sub:it} = y{sub:i,t-1} + gamma{sub:i} f{sub:t} +
e{sub:it}, gamma{sub:i} ~ U[0, 0.2], e{sub:it} ~ N(0, s{sub:i}{c 94}2),
s{sub:i}{c 94}2 ~ U[0.5, 1.5], 51 start-up periods, at the sample's N and T and with the
chosen deterministic terms. The simulated distribution gives the critical values and the
p-values of t{sub:i}, NCIPS, CADF and CIPS. 2000 simulations take a few seconds.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Individual statistics.} p{sub:i} is the lag order; NCADF t{sub:i} and CADF t{sub:i} are the
nonlinear and the linear t ratios with their simulated p-values and stars. A unit whose NCADF
rejects while its CADF does not is evidence of nonlinear (ESTAR) mean reversion that the
linear test misses. The note under the table gives the simulated 5% critical values and,
when (N, T) is a cell of CDLS Table 13, the paper's values.

{pstd}
{bf:Panel statistics.} NCIPS and CIPS with their p-values and the simulated 1%, 5% and 10%
critical values; the row {it:CDLS Table 14} repeats the paper's critical values for this
(N, T) when they exist. Rejection of the null means that at least some units are stationary;
it does not say which ones or how many (CDLS eq. 5).

{pstd}
{bf:Conclusion.} The decision on NCIPS at {opt level()} and the number of units whose NCADF
rejects at that level.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Scale and location.} y{c 94}3 is not invariant to the location of y, so the series are
demeaned (or detrended) before the cube is taken, as in Kapetanios, Shin and Snell (2003).
The t ratio is invariant to the scale of y.

{pstd}
{bf:Critical values.} The paper's tables are for p = 0 and the intercept case. The
simulation at the sample's N and T is used for p-values in all cases. It reproduces the
paper's tables: for example N = 10, T = 50, NCIPS 1%, 2.5%, 5%, 10% = -2.37, -2.25, -2.16,
-2.05 (paper -2.36, -2.26, -2.16, -2.05); N = 20, T = 100, NCADF = -3.72, -3.40, -3.13, -2.83
(paper -3.74, -3.38, -3.09, -2.80).

{pstd}
{bf:Strength of the cross-section dependence.} The panel tables of the paper correspond to weak
dependence (gamma{sub:i} ~ U[0, 0.2]); with strong dependence the finite-sample null
distribution of NCIPS shifts slightly. The paper reports sizes close to 5% in both cases.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:method(ncips)}, {helpb xtptcointplot} draws:

{phang}
{cmd:units}: NCADF and CADF t ratios by unit, sorted, with the simulated 5% critical values;
filled markers are units whose NCADF rejects at 5%.

{phang}
{cmd:compare}: NCADF against CADF by unit, with both critical values and the 45-degree line;
units below the line give more evidence against a unit root under ESTAR than under a linear
model.

{phang}
{cmd:dist}: the simulated null distributions of NCIPS and CIPS with the observed values and
the 5% critical values (as CDLS Fig. 3).

{phang}
{cmd:csa}: the cross-section averages ybar{sub:t} and mean(y{c 94}3){sub:t}, which proxy the
common factor.

{phang}
{cmd:series}: the series by unit.

{phang}
{cmd:all} (default): dashboard of {cmd:units}, {cmd:compare}, the NCIPS distribution and
{cmd:csa}.


{marker examples}{...}
{title:Examples}

{pstd}Real exchange rates of 20 countries, lags by SIC{p_end}
{phang2}{cmd:. xtptcoint urt lrer, method(ncips) seed(1)}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot units compare}{p_end}

{pstd}Two lags, augmentation of CDLS eq. (16), 5000 simulations{p_end}
{phang2}{cmd:. xtptcoint urt lrer, method(ncips) lags(2) csa(eq16) cvreps(5000) seed(1)}{p_end}

{pstd}Trending series{p_end}
{phang2}{cmd:. xtptcoint urt lgdp, method(ncips) trend ic(aic) seed(1)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptcoint urt, method(ncips)} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synopt:{cmd:r(T_est)}}observations per unit in the regressions{p_end}
{synopt:{cmd:r(maxlags)}}largest lag order{p_end}
{synopt:{cmd:r(ncips)}}NCIPS{p_end}
{synopt:{cmd:r(cips)}}CIPS{p_end}
{synopt:{cmd:r(p_ncips)}}simulated p-value of NCIPS{p_end}
{synopt:{cmd:r(p_cips)}}simulated p-value of CIPS{p_end}
{synopt:{cmd:r(cvreps)}}number of simulations{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(method)}}{cmd:ncips}{p_end}
{synopt:{cmd:r(det)}}{cmd:none}, {cmd:constant} or {cmd:trend}{p_end}
{synopt:{cmd:r(csa)}}{cmd:dy} or {cmd:eq16}{p_end}
{synopt:{cmd:r(conclusion)}}written conclusion{p_end}
{synopt:{cmd:r(unitnames)}}unit labels{p_end}
{synopt:{cmd:r(depvar)}, {cmd:r(ivar)}, {cmd:r(tvar)}}variables{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}by unit: lags, t_ncadf, t_cadf, b_ncadf, b_cadf, p_ncadf, p_cadf{p_end}
{synopt:{cmd:r(cv)}}simulated 1%, 2.5%, 5%, 10% critical values of NCADF, NCIPS, CADF, CIPS{p_end}
{synopt:{cmd:r(cv_paper)}}CDLS Tables 13-14 at (N, T) when tabulated{p_end}
{synopt:{cmd:r(csa_series)}}time, ybar{sub:t}, mean(y{c 94}3){sub:t}{p_end}
{synopt:{cmd:r(sim)}}simulated NCIPS and CIPS{p_end}


{marker references}{...}
{title:References}

{phang}
Cerrato, M., C. de Peretti, R. Larsson and N. Sarantis. 2011. A nonlinear panel unit root
test under cross section dependence. Working paper, University of Glasgow, version of May 5,
2011.

{phang}
Kapetanios, G., Y. Shin and A. Snell. 2003. Testing for a unit root in the nonlinear STAR
framework. {it:Journal of Econometrics} 112: 359-379.
{browse "https://doi.org/10.1016/S0304-4076(02)00202-6":doi:10.1016/S0304-4076(02)00202-6}.

{phang}
Pesaran, M. H. 2007. A simple panel unit root test in the presence of cross-section
dependence. {it:Journal of Applied Econometrics} 22: 265-312.
{browse "https://doi.org/10.1002/jae.951":doi:10.1002/jae.951}.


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
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {bf:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
