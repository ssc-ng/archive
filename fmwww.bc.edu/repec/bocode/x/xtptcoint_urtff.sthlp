{smcl}
{* *! version 1.0.0  03dec2026}{...}
{vieweralsosee "xtptcoint (overview)" "help xtptcoint"}{...}
{vieweralsosee "xtptcoint urt, method(uo|eo)" "help xtptcoint_urt"}{...}
{vieweralsosee "xtptcoint urt, method(bc)" "help xtptcoint_urtbc"}{...}
{vieweralsosee "xtptcoint urt, method(ncips)" "help xtptcoint_urtnc"}{...}
{vieweralsosee "xtptcoint urt, method(lstt|lsttestar)" "help xtptcoint_urtlstt"}{...}
{vieweralsosee "xtptcoint urt, method(plstar)" "help xtptcoint_urtps"}{...}
{vieweralsosee "xtptcoint urt, method(rtar)" "help xtptcoint_urtsh"}{...}
{vieweralsosee "xtptcoint urt, method(nliv)" "help xtptcoint_urtch"}{...}
{vieweralsosee "xtptcoint test" "help xtptcoint_test"}{...}
{vieweralsosee "xtptcoint ecm" "help xtptcoint_ecm"}{...}
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{viewerjumpto "Syntax" "xtptcoint_urtff##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_urtff##description"}{...}
{viewerjumpto "Options" "xtptcoint_urtff##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_urtff##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_urtff##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_urtff##graphs"}{...}
{viewerjumpto "Examples" "xtptcoint_urtff##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_urtff##results"}{...}
{viewerjumpto "References" "xtptcoint_urtff##references"}{...}
{viewerjumpto "Author" "xtptcoint_urtff##author"}{...}
{viewerjumpto "Also see" "xtptcoint_urtff##alsosee"}{...}
{title:Title}

{p2colset 5 34 36 2}{...}
{p2col:{bf:xtptcoint urt, method(ffips)} {hline 2}}Panel unit-root test with heterogeneous
fractional Fourier frequencies and sieve bootstrap (Omay and Iren 2021){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {bf:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint urt} {varname} {ifin}{cmd:, method(ffips)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt tr:end}}add a linear trend to the constant{p_end}
{synopt:{opt kmin(#)}}smallest frequency of the grid; default 0.1{p_end}
{synopt:{opt kmax(#)}}largest frequency of the grid; default 5; must be below T/2{p_end}
{synopt:{opt kstep(#)}}step of the grid; default 0.1{p_end}
{synopt:{opt l:ags(#)}}fixed lag order p for all units{p_end}
{synopt:{opt maxl:ags(#)}}largest p; default floor(4(T/100){c 94}0.25){p_end}
{synopt:{opt ic(sic|aic)}}criterion for (k{sub:i}, p{sub:i}); default {cmd:sic}{p_end}

{syntab:Inference}
{synopt:{opt r:eps(#)}}sieve-bootstrap replications; default 499{p_end}
{synopt:{opt noboot:strap}}no bootstrap{p_end}
{synopt:{opt fr:eps(#)}}simulations of the null distribution of the F statistic;
default 499{p_end}
{synopt:{opt nof:sim}}no simulation of the F statistic{p_end}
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
The panel must be {helpb xtset}, balanced and free of gaps. {cmd:method(fourier)},
{cmd:method(fips)} and {cmd:method(oi2021)} are synonyms.
{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:method(ffips)} tests for a unit root in every series of a panel against stationarity
around a smooth deterministic trend whose shape is approximated by a Fourier term with a
fractional frequency that differs across units. For unit i the test regression is

{p 8 8 2}
dy{sub:it} = a{sub:i} + rho{sub:i} y{sub:i,t-1} + b1{sub:i} sin(2 pi k{sub:i} t/T) +
b2{sub:i} cos(2 pi k{sub:i} t/T) + sum{sub:j} f{sub:ij} dy{sub:i,t-j} + e{sub:it}
(Omay and Iren 2021, eq. 3),

{pstd}
H0: rho{sub:i} = 0 for all i; H1: rho{sub:i} {c 60} 0 for some i. The frequency k{sub:i} is
found unit by unit on a grid by minimising the sum of squared residuals (Davies 1987; Omay
2015). t{sub:i} is the t ratio of rho{sub:i} (eq. 5) and the panel statistic is t-bar, the mean
of the t{sub:i} (eq. 6). A single frequency k = 1 for all units, as in earlier panel Fourier
tests, is the homogeneous special case; the command reports it as well, as the paper does, so that the
cost of imposing a common frequency is visible.

{pstd}
The null distribution depends on every k{sub:i}, so the paper uses the sieve bootstrap of
Chang (2004), which also keeps the cross-section dependence: the residuals of all units are
resampled by whole time periods.


{marker options}{...}
{title:Options}

{phang}
{opt trend} adds a linear trend to the deterministic terms. The paper reports the intercept
case (footnote 7).

{phang}
{opt kmin()}, {opt kmax()} and {opt kstep()} set the frequency grid. The paper allows any
upper bound below T/2; its applications give frequencies between 0.1 and 3.4. A larger
{opt kmax()} lets the Fourier term follow sharper breaks and several swings.

{phang}
{opt lags()}, {opt maxlags()} and {opt ic()}: (k{sub:i}, p{sub:i}) are chosen jointly by the
criterion on the common sample t = {it:maxlags} + 2, ..., T. For a given p the criterion is
minimised by the k of smallest SSR, so k{sub:i} is the SSR-minimising frequency at the chosen
lag order.

{phang}
{opt reps(#)} sets the bootstrap replications (the paper uses 2000). Each replication follows
the paper's steps (i)-(iv): the restricted model with rho{sub:i} = 0 (eq. 7) is fitted, its
residuals are centred (eq. 8) and resampled by time period, dy* is rebuilt recursively with the
estimated deterministic part and lags after 50 start-up periods (eq. 9) and cumulated (eq. 10).
The statistic is then recomputed with the frequency chosen again on the bootstrap sample and
the lag order of the unit (eq. 11). The homogeneous statistic has its own bootstrap from its
own restricted model, with the same resampled periods.

{phang}
{opt freps(#)} simulates the null distribution of F{sub:i}, the F statistic of
b1{sub:i} = b2{sub:i} = 0 at the chosen frequency (the sup over the grid), from random walks
of the sample's length.


{marker output}{...}
{title:Interpreting the output}

{pstd}
{bf:Individual results.} p{sub:i} and k{sub:i}; F{sub:i} with stars from its simulated
distribution (a significant F{sub:i} says that the Fourier trend is needed for that unit);
t{sub:i} with its bootstrap p-value; then p{sub:i} and t{sub:i} of the homogeneous version
k = 1.

{pstd}
{bf:Panel statistics.} t-bar with heterogeneous frequencies and with k = 1, each with its
bootstrap p-value and 1%, 5% and 10% critical values.

{pstd}
{bf:Conclusion.} The decision on the heterogeneous t-bar. Rejection means that some units are
stationary around a smooth Fourier trend.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Why heterogeneous frequencies.} With a common k the Fourier term can only follow breaks of
one shape and timing. When the units break at different dates, or some have one break and
others several, a common k leaves part of the break in the residual and the test loses power
or rejects too often (Omay and Iren 2021, Tables 2 and 3).

{pstd}
{bf:Replication.} The paper's tables are Monte Carlo size and power studies and an application
whose data must be downloaded, so there is no critical-value table to reproduce. Its Table 1
(fits of the Fourier trend to deterministic breaks, T = 100) is reproduced with the regression
used by the {cmd:fit} graph: for case (a), SSR 0.754 and F 51.42 at k = 1 and SSR 1.562 for the
linear trend (paper: 0.754, 51.41, 1.563); for case (g), 0.060 and 2377 (paper: 0.059, 2398).
The individual statistics (p{sub:i}, k{sub:i}, t{sub:i}, F{sub:i}) agree with an independent
implementation to 1e-6; see
{help xtptcoint_methods##ffips:xtptcoint methods}.


{marker graphs}{...}
{title:Graphs}

{pstd}
After {cmd:method(ffips)}, {helpb xtptcointplot} draws:

{phang}
{cmd:fit}: each series with its fitted Fourier trend at k{sub:i} and at k = 1, as Fig. 1 of the
paper; the panel titles give k{sub:i}.

{phang}
{cmd:freq}: the estimated frequencies by unit, with k = 1 marked; filled markers reject at 5%.

{phang}
{cmd:ssr}: the frequency search, SSR(k)/min SSR over the grid for every unit, with the chosen
k{sub:i}.

{phang}
{cmd:units}: t{sub:i} with k{sub:i} and with k = 1 by unit; filled markers reject at 5%.

{phang}
{cmd:dist}: the bootstrap distributions of the two panel statistics.

{phang}
{cmd:all} (default): dashboard of {cmd:fit}, {cmd:freq}, {cmd:units} and {cmd:dist}.


{marker examples}{...}
{title:Examples}

{pstd}Real exchange rates, intercept case, 999 bootstrap replications{p_end}
{phang2}{cmd:. xtptcoint urt lrer, method(ffips) reps(999) seed(1)}{p_end}

{pstd}Graphs{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot fit ssr}{p_end}

{pstd}Trend case, finer grid up to k = 4{p_end}
{phang2}{cmd:. xtptcoint urt lgdp, method(ffips) trend kmax(4) kstep(0.05) seed(1)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptcoint urt, method(ffips)} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synopt:{cmd:r(T_est)}}observations per unit in the regressions{p_end}
{synopt:{cmd:r(maxlags)}}largest lag order{p_end}
{synopt:{cmd:r(tbar)}}t-bar with heterogeneous frequencies{p_end}
{synopt:{cmd:r(tbar_k1)}}t-bar with k = 1{p_end}
{synopt:{cmd:r(p_boot)}}bootstrap p-value of t-bar{p_end}
{synopt:{cmd:r(p_boot_k1)}}bootstrap p-value of t-bar with k = 1{p_end}
{synopt:{cmd:r(reps)}}bootstrap replications{p_end}
{synopt:{cmd:r(freps)}}simulations of the F statistic{p_end}
{synopt:{cmd:r(kmin)}, {cmd:r(kmax)}, {cmd:r(kstep)}}frequency grid{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(method)}}{cmd:ffips}{p_end}
{synopt:{cmd:r(det)}}{cmd:constant} or {cmd:trend}{p_end}
{synopt:{cmd:r(conclusion)}}written conclusion{p_end}
{synopt:{cmd:r(unitnames)}}unit labels{p_end}
{synopt:{cmd:r(depvar)}, {cmd:r(ivar)}, {cmd:r(tvar)}}variables{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(units)}}by unit: lags, k, t, F, p_F, p_boot, lags_k1, t_k1, p_boot_k1{p_end}
{synopt:{cmd:r(cv)}}bootstrap 1%, 5%, 10% critical values of the two t-bars; simulated 90%,
95%, 99% quantiles of F{p_end}
{synopt:{cmd:r(pvalues)}}p_boot, p_boot_k1{p_end}
{synopt:{cmd:r(fitted)}, {cmd:r(fitted_k1)}}T x N fitted Fourier trends{p_end}
{synopt:{cmd:r(ssr_profile)}}K x N SSR(k)/min SSR{p_end}
{synopt:{cmd:r(kgrid)}}the frequency grid{p_end}
{synopt:{cmd:r(boot)}}bootstrap t-bars{p_end}
{synopt:{cmd:r(fsim)}}simulated F statistics{p_end}


{marker references}{...}
{title:References}

{phang}
Chang, Y. 2004. Bootstrap unit root tests in panels with cross-sectional dependency.
{it:Journal of Econometrics} 120: 263-293.
{browse "https://doi.org/10.1016/S0304-4076(03)00214-8":doi:10.1016/S0304-4076(03)00214-8}.

{phang}
Enders, W. and J. Lee. 2012. The flexible Fourier form and Dickey-Fuller type unit root tests.
{it:Economics Letters} 117: 196-199.
{browse "https://doi.org/10.1016/j.econlet.2012.04.081":doi:10.1016/j.econlet.2012.04.081}.

{phang}
Omay, T. 2015. Fractional frequency flexible Fourier form to approximate smooth breaks in unit
root testing. {it:Economics Letters} 134: 123-126.
{browse "https://doi.org/10.1016/j.econlet.2015.07.010":doi:10.1016/j.econlet.2015.07.010}.

{phang}
Omay, T. and P. Iren. 2023. Controlling heterogeneous structure of smooth breaks in panel unit
root and cointegration testing. {it:Computational Economics} 61: 233-265 (online 2021).
{browse "https://doi.org/10.1007/s10614-021-10205-7":doi:10.1007/s10614-021-10205-7}.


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
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {bf:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
