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
{vieweralsosee "xtptcoint causality" "help xtptcoint_causality"}{...}
{vieweralsosee "xtptcoint csardl" "help xtptcoint_csardl"}{...}
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{viewerjumpto "Models" "xtptcoint_methods##models"}{...}
{viewerjumpto "Step-to-equation map: uo" "xtptcoint_methods##uo"}{...}
{viewerjumpto "Step-to-equation map: eo" "xtptcoint_methods##eo"}{...}
{viewerjumpto "Sieve bootstrap" "xtptcoint_methods##boot"}{...}
{viewerjumpto "SPSM" "xtptcoint_methods##spsm"}{...}
{viewerjumpto "Panel TAR: bc" "xtptcoint_methods##bc"}{...}
{viewerjumpto "Nonlinear CADF: ncips" "xtptcoint_methods##ncips"}{...}
{viewerjumpto "Smooth breaks: lstt, lsttestar" "xtptcoint_methods##lstt"}{...}
{viewerjumpto "Fourier: ffips" "xtptcoint_methods##ffips"}{...}
{viewerjumpto "Panel LSTAR in time: plstar" "xtptcoint_methods##plstar"}{...}
{viewerjumpto "Robust panel TAR: rtar" "xtptcoint_methods##rtar"}{...}
{viewerjumpto "Nonlinear IV: nliv" "xtptcoint_methods##nliv"}{...}
{viewerjumpto "Fourier cointegration: test" "xtptcoint_methods##ctest"}{...}
{viewerjumpto "PSTR-ECM: ecm" "xtptcoint_methods##ecm"}{...}
{viewerjumpto "ESTAR cointegration: test, method(estar)" "xtptcoint_methods##estar"}{...}
{viewerjumpto "PSTRVEC and causality: causality" "xtptcoint_methods##causality"}{...}
{viewerjumpto "Threshold CS-ARDL: csardl" "xtptcoint_methods##csardl"}{...}
{viewerjumpto "Implementation decisions" "xtptcoint_methods##decisions"}{...}
{viewerjumpto "Replication of the papers" "xtptcoint_methods##replication"}{...}
{viewerjumpto "References" "xtptcoint_methods##references"}{...}
{viewerjumpto "Author" "xtptcoint_methods##author"}{...}
{viewerjumpto "Also see" "xtptcoint_methods##alsosee"}{...}
{title:Title}

{p2colset 5 26 28 2}{...}
{p2col:{bf:xtptcoint methods} {hline 2}}Methods and formulas of {cmd:xtptcoint urt}{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {bf:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{pstd}
This page maps each step of {helpb xtptcoint urt} to the equations of the papers it
implements, lists the choices the papers leave open, and records the replication of the
papers' tables. Equation numbers refer to Ucar and Omay (2009) [UO], Emirmahmutoglu and Omay
(2014) [EO], Kapetanios, Shin and Snell (2003) [KSS], Sollis (2009), Beyaert and Camacho
(2008) [BC], Cerrato, de Peretti, Larsson and Sarantis (2011) [CDLS], Omay, Hasanov and
Shin (2018) [OHS], Omay and Ucar (2023) [OU] and Omay and Iren (2021) [OI].


{marker models}{...}
{title:Models}

{pstd}
{bf:ESTAR (UO eq. 2).} For unit i = 1, ..., N and t = 1, ..., T,

{p 8 8 2}
dy{sub:it} = gamma{sub:i} y{sub:i,t-1} [1 - exp(-theta{sub:i} y{sub:i,t-1}{c 94}2)] + e{sub:it},
theta{sub:i} {c 62}= 0.

{pstd}
H0: theta{sub:i} = 0 for all i (linear unit root). H1: theta{sub:i} > 0 and gamma{sub:i} < 0
for some i. gamma{sub:i} is not identified under H0, so a first-order Taylor expansion around
theta{sub:i} = 0 gives the auxiliary regression (UO eqs. 3 and 9)

{p 8 8 2}
dy{sub:it} = delta{sub:i} y{sub:i,t-1}{c 94}3 + sum{sub:j=1..p_i} rho{sub:ij} dy{sub:i,t-j} + u{sub:it},

{pstd}
and H0 becomes delta{sub:i} = 0 for all i.

{pstd}
{bf:AESTAR (EO eq. 2.1; Sollis 2009).}

{p 8 8 2}
dy{sub:it} = G{sub:it} [S{sub:it} rho{sub:1i} + (1 - S{sub:it}) rho{sub:2i}] y{sub:i,t-1} + e{sub:it},{break}
G{sub:it} = 1 - exp(-gamma{sub:1i} y{sub:i,t-1}{c 94}2),
S{sub:it} = [1 + exp(-gamma{sub:2i} y{sub:i,t-1})]{c 94}(-1).

{pstd}
G gives the symmetric ESTAR shape; S lets the speed of adjustment differ above and below
equilibrium (rho{sub:1i} above, rho{sub:2i} below). A Taylor expansion in gamma{sub:1i} and
gamma{sub:2i} gives (EO eq. 2.8)

{p 8 8 2}
dy{sub:it} = phi{sub:1i} y{sub:i,t-1}{c 94}3 + phi{sub:2i} y{sub:i,t-1}{c 94}4 +
sum{sub:j} d{sub:ij} dy{sub:i,t-j} + u{sub:it},

{pstd}
with H0: phi{sub:1i} = phi{sub:2i} = 0 (unit root) and, given stationarity,
H0{sub:sym}: phi{sub:2i} = 0 (symmetric ESTAR).


{marker uo}{...}
{title:Step-to-equation map: method(uo)}

{p2colset 5 34 36 2}{...}
{p2col:{it:Step}}{it:Paper and code}{p_end}
{p2line}
{p2col:1. Deterministics}y demeaned (case 2), detrended by least squares (case 3) or left raw
(case 1), unit by unit (UO Sec. 2; KSS Sec. 3).{p_end}
{p2col:2. Lag order p{sub:i}}SIC or AIC from {it:maxlags} down to 0 on the common sample
t = {it:maxlags} + 2, ..., T, so that all orders use the same observations.{p_end}
{p2col:3. t{sub:i,NL}}t statistic on delta{sub:i} in the auxiliary regression, no intercept,
sigma{c 94}2 = SSR/(T - k) (UO eq. 4; KSS eq. 8).{p_end}
{p2col:4. t-bar{sub:NL}}mean of t{sub:i,NL} over i (UO eq. 5).{p_end}
{p2col:5. Truncation}t*{sub:i} = max(-C1, min(t{sub:i}, C2)) (UO eq. 6). C1 and C2 come from
UO eq. (7) with epsilon = 1e-6; case 2: C1 = 5.8308, C2 = 2.4766 (paper).{p_end}
{p2col:6. Moments}E(t{sub:i}) and Var(t{sub:i}) from UO Table 1 (case 2, p{sub:i} = 0,
tabulated T), otherwise simulated for (T, p{sub:i}) under H0.{p_end}
{p2col:7. Z-bar{sub:NL}}sqrt(N)[t-bar - mean{sub:i} E(t{sub:i})] / sqrt(mean{sub:i} Var(t{sub:i}))
(UO eq. 8); the same with the truncated statistics and their moments.{p_end}
{p2col:8. Bootstrap}sieve bootstrap, UO Sec. 4, eqs. (10)-(12); see below.{p_end}
{p2line}
{p2colreset}{...}


{marker eo}{...}
{title:Step-to-equation map: method(eo)}

{p2colset 5 34 36 2}{...}
{p2col:{it:Step}}{it:Paper and code}{p_end}
{p2line}
{p2col:1. Deterministics}as for {cmd:uo} (EO Sec. 2; Sollis 2009 Sec. 2).{p_end}
{p2col:2. Lag order}as for {cmd:uo}.{p_end}
{p2col:3. F{sub:i,AE}}Wald statistic for phi{sub:1i} = phi{sub:2i} = 0 divided by 2, i.e. the
F form of Sollis (2009, eq. 21).{p_end}
{p2col:4. F-bar{sub:AE}}mean of F{sub:i,AE} over i (EO eq. 2.9); right-tailed.{p_end}
{p2col:5. t{sub:as,i}}t statistic on phi{sub:2i} (Sollis 2009; F{sub:as} = t{sub:as}{c 94}2).{p_end}
{p2col:6. t-bar{sub:as,AE}}mean of t{sub:as,i}; two-sided.{p_end}
{p2col:7. Bootstrap 1}sieve bootstrap under the unit-root null for F-bar{sub:AE} (EO Sec. 3,
steps i-v).{p_end}
{p2col:8. Bootstrap 2}bootstrap under a fitted symmetric ESTAR null for t-bar{sub:as,AE} (EO
Sec. 3, steps vi-viii); see below.{p_end}
{p2line}
{p2colreset}{...}


{marker boot}{...}
{title:Sieve bootstrap (Chang 2004; UO Sec. 4; EO Sec. 3)}

{phang}
(i) For each unit, impose the null and fit the restricted autoregression
dy{sub:it} = sum{sub:j} b{sub:ij} dy{sub:i,t-j} + e{sub:it} with the selected p{sub:i}.

{phang}
(ii) Centre the residuals (Stine 1987) over the common window t = max p{sub:i} + 2, ..., T.

{phang}
(iii) Resample complete cross-sections, i.e. rows (e{sub:1t}, ..., e{sub:Nt}), with
replacement. This keeps the contemporaneous covariance across units and makes the test
robust to cross-section dependence.

{phang}
(iv) Build dy* by the autoregressive recursion and y* by partial sums. 2T values are
generated and the first T are discarded to remove the effect of the initial values.

{phang}
(v) Compute the panel statistic on y* exactly as on the data, with the same deterministic
case and lag orders. Repeat B times. The p-value is the share of bootstrap statistics at or
beyond the observed one (left tail for t-bar and Z-bar, right tail for F-bar).

{pstd}
{bf:Symmetry bootstrap (eo).} (vi) For each unit, fit the symmetric ESTAR
dy{sub:it} = [1 - exp(-gamma{sub:i} y{sub:i,t-1}{c 94}2)] rho{sub:i} y{sub:i,t-1} + e{sub:it} by
nonlinear least squares, with an AR(q{sub:i}) on the residuals chosen by the criterion.
(vii) Resample the cross-sections of the residuals and generate data from the fitted ESTAR.
(viii) Compute t-bar{sub:as,AE}; the p-value is two-sided (equal tails).


{marker spsm}{...}
{title:Sequential panel selection (Chortareas and Kapetanios 2009; EO Sec. 5)}

{pstd}
Run the panel test on all units. If its bootstrap p-value is at most the stopping level
(default 10%, as in EO), remove the unit with the most negative t{sub:i,NL} ({cmd:uo}) or the
largest F{sub:i,AE} ({cmd:eo}) and rerun the test, with a new bootstrap, on the units left.
Stop when the test no longer rejects or one unit is left. Removed units are classified as
stationary and the others as I(1).


{marker decisions}{...}
{title:Implementation decisions}

{pstd}
These points are not fixed by the papers, or the papers disagree with one another. Each
choice is stated so that results can be compared with other software.

{phang}
1. {bf:Time index.} With n observations in levels, T = n - 1 (the number of differences), as
in UO Tables 1-3. This convention reproduces those tables (see below).

{phang}
2. {bf:Scaling.} Each series is divided by its standard deviation after demeaning or
detrending. The t, F and Wald statistics are scale invariant, so the tests are unchanged;
the scaling only makes the nonlinear fits used by the graphs and by the symmetry bootstrap
numerically stable.

{phang}
3. {bf:Truncation constants, cases 1 and 3.} UO report C1 and C2 for the intercept case only.
For cases 1 and 3 the same formula (UO eq. 7, epsilon = 1e-6) is applied to the large-T
moments of the KSS t statistic: case 1, E = -0.8761 and Var = 0.8157 (C1 = 5.2940,
C2 = 3.5418); case 3, E = -2.1770 and Var = 0.6238 (C1 = 6.0405, C2 = 1.6864). Their quantiles
agree with KSS (2003) Table 1.

{phang}
4. {bf:Sollis (2009) critical values, case 1.} The published asymptotic row (1.837, 2.505,
4.241) is inconsistent with the paper's own finite-sample rows for T = 50 to 200, which are
around 3.5, 4.4 and 6.5. The command uses 3.449, 4.246 and 6.044 instead, computed with
T = 1000 and checked with an independent implementation. These values are used only for the
stars of the individual table when the bootstrap is switched off.

{phang}
5. {bf:Deterministic term in the bootstrap ({cmd:uo}).} UO eq. (12) keeps the intercept (or
intercept and trend) of the restricted autoregression in the recursion, while EO impose the
null on the demeaned or detrended series with no deterministic term. Because both tests are
computed on demeaned or detrended data, the default {cmd:bootdet(none)} follows EO for both
methods; {cmd:bootdet(paper)} gives UO eq. (12) literally.

{phang}
6. {bf:Lag order in the bootstrap.} p{sub:i} is held at the value selected on the data, as in
both papers.

{phang}
7. {bf:Nonlinear least squares for the symmetry bootstrap.} EO estimate the symmetric ESTAR
null by a genetic algorithm. The command concentrates out rho{sub:i} by least squares and
searches gamma{sub:i} var(y{sub:i}) over a 121-point logarithmic grid on [0.001, 1000], then
refines it by golden-section search. This finds the global minimum of the one-dimensional
profile and is reproducible.

{phang}
8. {bf:Two-sided p-value of t-bar{sub:as}.} EO do not state the tail. phi{sub:2i} can have
either sign (faster adjustment above or below equilibrium), so equal tails are used.

{phang}
9. {bf:Balanced panel.} The sieve bootstrap resamples complete cross-sections, so the panel
must be balanced and free of gaps, as in both papers.

{phang}
10. {bf:Graphs.} The adjustment functions drawn by {helpb xtptcointplot} come from
descriptive nonlinear fits by unit (as in Sollis 2009, Sec. 5) and are drawn over the 5th to
95th percentiles of each series. They do not enter the tests.


{marker bc}{...}
{title:Panel TAR unit-root tests: method(bc) (Beyaert and Camacho 2008)}

{pstd}
{bf:Model.} g{sub:it} is the series (the deviation from the cross-section mean under
{opt csdemean}, as in the convergence application). The linear model is the Evans and
Karras (1996) panel

{p 8 8 2}
dg{sub:it} = delta{sub:i} + rho{sub:i} g{sub:i,t-1} + sum{sub:j=1..p} phi{sub:ij} dg{sub:i,t-j} + e{sub:it},

{pstd}
and the TAR model (BC eq. 2; working paper eq. 13) lets every coefficient switch with the
regime indicator I(z{sub:t-1} {c 60} lambda), where z{sub:t} = g{sub:m,t} - g{sub:m,t-d} is the
change over d periods of a transition unit m. The errors are correlated across units,
Var(e{sub:t}) = Omega, so all models are estimated as SURE systems.

{p2colset 5 34 36 2}{...}
{p2col:{it:Step}}{it:Paper and code}{p_end}
{p2line}
{p2col:1. Lags}p fixed by {opt lags()}, or the smallest p such that the linear FGLS residuals
of every unit pass the Ljung-Box test at 5% (BC Sec. 3).{p_end}
{p2col:2. Linear FGLS}OLS by unit, Omega-hat = E'E/T, then GLS with V = Omega-hat (x) I{sub:T}.
t{sub:lin} is the t ratio on a common rho, Phi{sub:lin} = sum t{sub:delta,i}{c 94}2/(N-1).{p_end}
{p2col:3. Grid}for each m = 1..N, d = 1..{it:dmax} and each observed value lambda of z{sub:t-1}
that leaves a share {opt trim()} in both regimes: OLS by regime, Omega from the OLS residuals,
then GLS; the criterion is s{c 94}2 = trace(Omega{c 94}-1 E'E)/T (BC Sec. 2).{p_end}
{p2col:4. Estimate}(m, d, lambda) minimise s{c 94}2.{p_end}
{p2col:5. Linearity}LR = T [ln|Sigma{sub:lin}| - ln|Sigma{sub:TAR}|] with Sigma from the GLS
residuals (BC eq. 4).{p_end}
{p2col:6. Unit roots}t{sub:I}, t{sub:II}: t ratios on a common rho within each regime from the
restricted GLS (left tail); R2 = t{sub:I}{c 94}2 + t{sub:II}{c 94}2 (right tail) (BC eq. 5).{p_end}
{p2col:7. Constants}Phi{sub:a} = (sum t{sub:delta,I}{c 94}2 + sum t{sub:delta,II}{c 94}2)/(2N-1),
Phi{sub:b} = sum t{sub:delta,I}{c 94}2/(N-1), Phi{sub:c} = sum t{sub:delta,II}{c 94}2/(N-1)
(BC eq. 6).{p_end}
{p2col:8. Bootstrap}three residual bootstraps (BC Sec. 2): linear model (1) for LR; linear
model with rho = 0 (22) for LR, t{sub:I}, t{sub:II}, R2 and t{sub:lin}; linear model with
delta = 0 (33) for the Phi statistics. All three DGPs are linear because the transition
variable is endogenous (BC Sec. 2; Caner and Hansen 2001). Each replication re-runs the full grid of step 3.{p_end}
{p2col:9. Decision}linearity uses the larger of the two LR p-values; then full, partial or no
convergence from t{sub:I}, t{sub:II} and R2; then absolute or conditional convergence from
Phi{sub:b}, Phi{sub:c} and Phi{sub:a} (working paper Sec. 3.4).{p_end}
{p2line}
{p2colreset}{...}

{pstd}
{bf:Choices the paper leaves open.}

{phang}
1. {bf:Omega at each grid point} is re-estimated from that point's OLS residuals, so each
(m, d, lambda) is a full two-step FGLS fit.

{phang}
2. {bf:Common sample.} z{sub:t-1} needs max(p, d) lags, so all models use t = s, ..., T with
s = max(p, {it:dmax}) + 2. The LR, t and Phi statistics are therefore computed on the same
observations.

{phang}
3. {bf:Bootstrap p-value of LR} is the share of bootstrap LR at least as large as the observed
value. The working paper's wording ("smaller") is read as a typo, since LR is right-tailed.

{phang}
4. {bf:Resampling.} Whole rows of the recentred residual matrix are drawn (each unit's residual
mean is removed), which keeps the cross-section correlation. The first s - 1 observations of
the data start the recursion.

{phang}
5. {bf:Ljung-Box order} is min(floor(T/2) - 2, 40).

{phang}
6. {bf:Replications.} The default is {opt reps(499)}. The working paper uses 1,000; a full
re-estimated grid per replication makes 499 the practical default.

{marker ncips}{...}
{title:Nonlinear CADF test: method(ncips) (Cerrato, de Peretti, Larsson and Sarantis 2011)}

{p2colset 5 34 36 2}{...}
{p2col:{it:Step}}{it:Paper and code}{p_end}
{p2line}
{p2col:1. Deterministics}series demeaned (default) or detrended unit by unit, intercept in the
regression (CDLS footnotes 9-10); or raw series without intercept.{p_end}
{p2col:2. Averages}dybar{sub:t} and mean(y{c 94}3){sub:t} over the units (CDLS Lemma 1,
eq. 7), equal weights.{p_end}
{p2col:3. NCADF}OLS of dy{sub:it} on y{sub:i,t-1}{c 94}3, mean(y{c 94}3){sub:t-1}, dybar{sub:t}
and the intercept (eq. 8); t{sub:i} is the t ratio on y{sub:i,t-1}{c 94}3 (eqs. 9-10).{p_end}
{p2col:4. Lags}p{sub:i} by SIC or AIC on the common sample; the regression adds
dy{sub:i,t-j} and dybar{sub:t-j}, j = 1..p{sub:i} (default), or the eq. (16) set.{p_end}
{p2col:5. NCIPS}mean of t{sub:i} (eq. 11).{p_end}
{p2col:6. CADF, CIPS}Pesaran (2007, eq. 54) on the same series and lags.{p_end}
{p2col:7. Null distribution}simulation under the Table 14 design at the sample's N and T;
p-values are the shares of simulated statistics at or below the observed ones.{p_end}
{p2line}
{p2colreset}{...}

{pstd}
{bf:Choices the paper leaves open.}

{phang}
1. {bf:Augmentation with lags.} Eq. (16) proxies the factor with mean(y{c 94}3){sub:t-1} and
d mean(y{c 94}3){sub:t-j}, j = 0..p, but eq. (8), used for all the paper's tables, has
dybar{sub:t}; the two do not coincide at p = 0. The default keeps eq. (8) and adds
dybar{sub:t-j} as in Pesaran (2007); {opt csa(eq16)} gives eq. (16) as printed.

{phang}
2. {bf:Demeaning.} The paper includes an intercept (footnote 9) and demeans series with a
non-zero mean (footnote 10). The command does both, which also makes y{c 94}3 independent of
the units of measurement's origin. With this choice the simulated critical values match the
paper's Tables 13 and 14 more closely than with undemeaned series.

{phang}
3. {bf:Sample.} T in the tables is the number of periods; the regression with p = 0 uses
T - 1 observations. With lags, all units use t = {it:maxlags} + 2, ..., T.

{phang}
4. {bf:Design of the null simulation.} Table 14 is reproduced with weak dependence,
gamma{sub:i} ~ U[0, 0.2], and s{sub:i}{c 94}2 ~ U[0.5, 1.5] (eq. 17); the simulation uses that
design. Replication with the command's engine (5000 draws): N = 10, T = 50: NCIPS -2.37,
-2.25, -2.16, -2.05 (paper -2.36, -2.26, -2.16, -2.05); N = 20, T = 100: -2.26, -2.19, -2.13,
-2.05 (paper -2.24, -2.16, -2.11, -2.03); NCADF -3.72, -3.40, -3.13, -2.83 (paper -3.74,
-3.38, -3.09, -2.80); N = 30, T = 200: NCADF -3.73, -3.42, -3.15, -2.85 (paper -3.68, -3.37,
-3.11, -2.84).

{phang}
5. {bf:Check of the linear part.} CADF and CIPS equal those of {cmd:pescadf} (SSC) and of
{cmd:regress} on the same data (for example CIPS = -2.005 in both).

{marker lstt}{...}
{title:Smooth-break tests: method(lstt) and method(lsttestar) (Omay, Hasanov and Shin 2018; Omay and Ucar 2023)}

{pstd}
Step-to-equation map. [OHS] = Omay, Hasanov and Shin (2018); [OU] = Omay and Ucar (2023);
[LNV] = Leybourne, Newbold and Vougas (1998).

{phang}
1. {bf:Transition function.} S{sub:it}(gamma{sub:i}, tau{sub:i}) =
1/[1 + exp(-gamma{sub:i}(t - tau{sub:i}T))], t = 1, ..., T ([LNV] eq. 2; [OHS] eq. 2;
[OU] eq. 5).

{phang}
2. {bf:Step 1, NLS.} Models A, B, C ([OHS] eqs. 3-5; [OU] eqs. 6-8). For given
(gamma, tau) the model is linear in the trend coefficients, which are concentrated out by
least squares; the concentrated sum of squares is minimised over a 20 x 25 grid of
(gamma, tau) (gamma log-spaced on [1/T, 10], tau on [0.02, 0.98]) and then by Nelder-Mead over
(ln gamma, tau) with tau in [0.01, 0.99]. The residuals are x{sub:it} (OHS eq. 6).

{phang}
3. {bf:Step 2.} [OHS] eq. 9: ADF regression of dx{sub:it} on a constant, x{sub:i,t-1} and
dx{sub:i,t-j}; [OU] eq. 13: KSS regression with x{sub:i,t-1}{c 94}3 in place of x{sub:i,t-1}.
The constant follows the M{sub:T} projection of [OHS] eq. 7 and [OU] eq. 14. t{sub:i} is the t
ratio on the first regressor.

{phang}
4. {bf:Panel statistic.} t-bar = N{c 94}-1 sum t{sub:i} ([OHS] eq. 8; [OU] eq. 15).

{phang}
5. {bf:CCE version.} The step 2 regression adds xbar{sub:t-1} (ADF) or
mean(x{c 94}3){sub:t-1} (KSS), and dxbar{sub:t-j}, j = 0, ..., p{sub:i} ([OHS] eq. 16;
[OU] eq. 26, following Pesaran 2007).

{phang}
6. {bf:Sieve bootstrap.} [OHS] Appendix 1 and [OU] steps (i)-(iv): AR(p{sub:i}) fitted to
dx{sub:it} with the coefficients of the unrestricted step 2 regression; centred residuals
resampled by time period for all units jointly; dx* rebuilt recursively from zero initial
values with 50 start-up periods and cumulated.

{pstd}
Choices left open by the papers:

{phang}
a. {bf:Re-estimation of the trend in the bootstrap.} [OU] states that the deterministic terms
enter the bootstrap computations; read literally, [OHS] eq. 26 tests the resampled series
without re-fitting the trend, which centres the bootstrap distribution away from that of the
observed statistic. The command re-runs step 1 and the lag choice in every replication.

{phang}
b. {bf:NLS algorithm.} The papers do not state it. The grid start avoids poor local minima;
the papers' optimiser seems local (OU Table 16 reports tau clustered near 0.47).

{phang}
c. {bf:Critical values.} The papers tabulate t-bar under independent units for N in
{c -(}5, 10, 15, 20, 25, 50, 100{c )-} and T in {c -(}30, 50, 70, 100{c )-}. The command
simulates at the sample's N and T and prints the paper's values for the nearest cell.

{phang}
d. {bf:Replication} (N = 10, T = 50, Model A, 500 draws, 1%, 5%, 10%). t-bar ADF -3.547,
-3.360, -3.283 (OHS Table 1: -3.594, -3.366, -3.264); t-bar KSS -3.080, -2.844, -2.758 (OU Table
1: -3.048, -2.860, -2.765); CCE t-bar KSS -3.020, -2.830, -2.736 (OU Table 10: -3.051, -2.848,
-2.743). Model C: t-bar ADF -4.625, -4.406, -4.290 (OHS: -4.479, -4.287, -4.183); t-bar KSS
-3.780, -3.619, -3.524 (OU: -3.752, -3.559, -3.438); CCE t-bar KSS -3.852, -3.516, -3.423 (OU:
-3.745, -3.493, -3.378). The CCE t-bar of OHS Table 4 (-3.468, -3.233, -3.105 for Model A) is
not reproduced with independent units (-3.653, -3.465, -3.352) and lies between the
independent and the strong-factor designs (-3.317, -3.105, -2.969 with loadings U[1, 3]), so
the dependence of that table is not fully stated.

{marker ffips}{...}
{title:Heterogeneous Fourier frequencies: method(ffips) (Omay and Iren 2021)}

{pstd}
Step-to-equation map ([OI] = Omay and Iren 2021).

{phang}
1. {bf:Deterministic part.} d{sub:i}(t) = b0{sub:i} + b1{sub:i} sin(2 pi k{sub:i} t/T) +
b2{sub:i} cos(2 pi k{sub:i} t/T), k{sub:i} fractional ([OI] eq. 2; Omay 2015).

{phang}
2. {bf:Test regression.} [OI] eq. 3 with lags: dy{sub:it} on 1, [t], y{sub:i,t-1}, the two
trigonometric terms and dy{sub:i,t-j}, on t = {it:maxlags} + 2, ..., T.

{phang}
3. {bf:Frequency.} Grid search for the SSR minimum over kmin(kstep)kmax (Davies 1987, [OI]
Sec. 3). The SSR of every grid point is computed at once by partialling the other regressors
out and solving the 2 x 2 normal equations of the trigonometric pair.

{phang}
4. {bf:Statistics.} t{sub:i} = t ratio of rho{sub:i} ([OI] eq. 5); t-bar = mean ([OI] eq. 6);
F{sub:i} = F statistic of b1{sub:i} = b2{sub:i} = 0 at k{sub:i} (Enders and Lee 2012; Omay
2015).

{phang}
5. {bf:Bootstrap.} [OI] steps (i)-(v), eqs. 7-11, as described in
{help xtptcoint_urtff##options:xtptcoint urtff}.

{pstd}
Choices left open by the paper:

{phang}
a. {bf:Lag order and frequency.} (k{sub:i}, p{sub:i}) are chosen jointly by SIC (or AIC); for
fixed p this is the SSR minimum of step 3.

{phang}
b. {bf:Bootstrap statistic.} Eq. 11 keeps p{sub:i}; the frequency is chosen again on every
bootstrap sample, so that the bootstrap reproduces the search of the observed statistic.

{phang}
c. {bf:Start-up periods.} d{sub:i}(t) is evaluated at t = 1 - M, ..., 0 during the M = 50
start-up periods of eq. 9, which keeps the deterministic part continuous.

{phang}
d. {bf:Homogeneous version.} The k = 1 statistic has its own restricted model and bootstrap,
drawn with the same resampled periods.

{phang}
e. {bf:Null of the F statistic.} Not tabulated for fractional grids; simulated from random walks
of length T with the same grid and deterministic terms.

{phang}
f. {bf:Checks.} Table 1 of [OI] (Fourier fits to 16 deterministic breaks, T = 100) is reproduced
with the level regression on (1, t, sin, cos) used by the {cmd:fit} graph: case (a) SSR 0.754,
F 51.42 at k = 1, linear SSR 1.562 (paper 0.754, 51.41, 1.563); case (g) 0.060, F 2377 (paper
0.059, 2398). On a simulated panel p{sub:i}, k{sub:i}, t{sub:i}, F{sub:i} and the k = 1
statistics equal those of an independent implementation to 3e-7 (files
{cmd:validation/oi_table1.py} and {cmd:validation/ff2.py} of the source folder).

{marker plstar}{...}
{title:Panel LSTAR models in time: method(plstar) (Sandberg 2016)}

{pstd}
Step-to-equation map ([S] = Sandberg 2016; [HS] = He and Sandberg 2006).

{phang}
1. {bf:Model.} y{sub:it} = a{sub:i}'x{sub:it} + b{sub:i}'x{sub:it} G{sub:i}(t) + e{sub:it},
x{sub:it} = (1, y{sub:i,t-1}) (model mu) or (1, y{sub:i,t-1}, t) (model tau), G{sub:i} the
logistic function of time centred at zero ([S] eqs. 1-2). Null: rho{sub:i} = 1 with
gamma{sub:i} = 0 ([S] eqs. 3-4).

{phang}
2. {bf:Auxiliary regression.} Third-order Taylor expansion of G{sub:i} around gamma{sub:i} = 0
([S] eqs. 5-6), augmented with dy{sub:i,t-j} ([S] eqs. 10-11). The time terms are scaled by
T{sub:i} in the computation; this leaves the coefficient and t ratio of y{sub:i,t-1}
unchanged because only whole columns are rescaled.

{phang}
3. {bf:Unit statistic.} t{sup:a}{sub:i} = (rho{sub:i} - 1)/se ([S] Sec. 4.2; [HS] Corollary 4).

{phang}
4. {bf:Panel statistics.} Z3 ([S] eq. 17) with the Table 6 moments, interpolated linearly in
1/T between tabulated rows; Z2 ([S] eq. 16) with the rows T = oo.

{phang}
5. {bf:Bootstrap.} [S] Sec. 5.4, steps I-VI (after Smith et al. 2004).

{phang}
6. {bf:Diagnostics.} Linearity F tests ([S] Table 5, footnote 14); CD and Breusch-Pagan LM
tests on the residuals of the linear ADF(p{sub:i}) regressions ([S] Sec. 6.2).

{pstd}
Choices left open by the paper:

{phang}
a. {bf:Lag criterion.} "MAIC under the null" is implemented as the MAIC of Ng and Perron
(2001) in the ADF regression of the OLS-demeaned (mu) or OLS-detrended (tau) series (Perron and
Qu 2007), on the common sample, with p{sub:max} = int(12(T/100){c 94}0.25). AIC and BIC are
available.

{phang}
b. {bf:Time index with lags.} With initial values y{sub:i,-p}, ..., y{sub:i0} the regression
runs over t = 1, ..., T{sub:i} = T - p{sub:i} - 1, as the paper writes eqs. 10-11; the Table 6
moments are taken at T{sub:i}.

{phang}
c. {bf:Linearity test of the deterministics in model tau.} The paper states the hypotheses for
model mu only (footnote 14). For model tau the linear model keeps the linear trend, so
F{sub:De} tests t{c 94}2, t{c 94}3, t{c 94}4.

{phang}
d. {bf:Bootstrap statistic.} The lag orders are chosen again on each bootstrap sample, so the
bootstrap reproduces the lag selection of the observed Z3. Bootstrap samples have the length
of the data and start from zero.

{phang}
e. {bf:Unit p-values and Z3-adj (added).} Not in the paper. The null of t{sup:a}{sub:i} is
simulated from iid random walks at each unit's (T{sub:i}, p{sub:i}); its mean and variance give
Z3-adj, the analogue of the W{sub:tbar} statistic of Im, Pesaran and Shin (2003). The paper's
critical values for t{sup:a}{sub:i} ([HS] Table 1) are not reproduced.

{phang}
f. {bf:Checks.} Table 6 moments simulated with the engine (20000 draws): model mu, T = 25:
-0.660 and 1.575 (paper -0.652, 1.579); T = 100: -1.025 and 1.453 (paper -1.030, 1.463);
T = 250: -1.106 and 1.438 (paper -1.112, 1.452). Model tau, T = 100: -0.963 and 1.334
(paper -0.972, 1.338). Table 5: from the paper's unit statistics, Z3 = -3.745 (mu) and
-3.530 (tau) with the T = 100 moments (paper -3.74 and -3.52). File
{cmd:validation/ps0.do} of the source folder.

{marker rtar}{...}
{title:Robust panel momentum-TAR tests: method(rtar) (Shin 2011)}

{pstd}
Step-to-equation map ([Sh] = Shin 2011; [SS] = Shin and So 2001).

{phang}
1. {bf:Model.} dy{sub:it} = rho{sub:1i} (y{sub:i,t-1} - mu{sub:i,t-1}) I{sub:1it} +
rho{sub:2i} (y{sub:i,t-1} - mu{sub:i,t-1}) I{sub:2it} + u{sub:it}, I{sub:1it} =
I(dy{sub:i,t-1} {c 62} 0) ([Sh] eq. 2.1). Null rho{sub:1i} = rho{sub:2i} = 0 for all i;
one-sided alternative.

{phang}
2. {bf:Recursive adjustment.} mu{sub:i,t-1} is the mean of y{sub:i1}, ..., y{sub:i,t-1}
(constant mean), or the fitted value at t - 1 of the OLS trend through y{sub:i1}, ...,
y{sub:i,t-1} ({cmd:trend}) ([Sh] Sec. 2; [SS]). Only past values enter, which gives the
martingale structure of the score.

{phang}
3. {bf:Rotation.} Sigma_u = T{c 94}-1 sum{sub:t} z{sub:t}z{sub:t}', z{sub:t} = dy{sub:t} (demeaned
with {cmd:trend}); z*{sub:t} = Gamma z{sub:t} with Gamma Sigma_u Gamma' = I. The paper writes
the triangular decomposition as Gamma Gamma' = Sigma_u{c 94}-1; the condition that makes the
rotated errors uncorrelated is Gamma'Gamma = Sigma_u{c 94}-1, which the inverse of the lower
Cholesky factor of Sigma_u satisfies. {cmd:rotation(sym)} uses Sigma_u{c 94}(-1/2).

{phang}
4. {bf:Discounting.} z*H{sub:it} = h{sub:l}(z*{sub:it}); instruments h{sub:kit} =
h{sub:m}((y{sub:i,t-1} - mu{sub:i,t-1})/sigma{sub:i}) I{sub:kit}, sigma{sub:i}{c 94}2 the (i, i)
element of Sigma_u ([Sh] Sec. 2, Appendix).

{phang}
5. {bf:Unit statistics.} tau{sub:ki} = sum{sub:t} h{sub:kit} z*H{sub:it} / {c -(}s (sum{sub:t}
h{sub:kit}{c 94}2){c 94}(1/2){c )-}, s{c 94}2 = (nT){c 94}-1 sum{sub:i,t} (z*H{sub:it}){c 94}2,
the common variance of the discounted rotated errors (equal for all units because the rotation
standardises them).

{phang}
6. {bf:Panel statistics.} W, W-, W-bar-, tau-bar and P with their limits ([Sh] Theorem 2.1):
chi2(2n); chi-bar-square with 2n components; chi-bar-square with 2 components; N(0,1); chi2(4n).

{pstd}
Choices left open by the paper:

{phang}
a. {bf:Estimation sample.} The regime indicator needs dy{sub:i,t-1}, so the statistics use
t = 3, ..., T (T - 2 periods); Sigma_u is estimated on the same periods.

{phang}
b. {bf:Common scale s.} The paper standardises by the variance of the discounted rotated errors
without saying whether it is pooled; the command pools over units and periods, which is valid
under the null because the rotated errors are identically distributed across units.

{phang}
c. {bf:Written conclusion.} The paper recommends tau-bar under weak and P or W- under strong
dependence; the command switches to P when the average pairwise correlation of the differences
exceeds 0.5 (the paper's designs: below 0.1 and above 0.6; its application: 0.626).

{phang}
d. {bf:Checks.} The chi-bar-square weights C(L,l)2{c 94}(-L) reproduce every p-value of [Sh]
Table 4.1 from its statistics, for example W-bar- = 0.00, p = 0.75 = 1 - 2{c 94}-2; W- = 4.46,
6.32, 7.26, 6.78 with 2n = 20, p = 0.89, 0.75, 0.67, 0.71; P = 27.77 with chi2(40), p = 0.93;
tau-bar = 1.81, p = 0.96. The 5% critical value of the chi-bar-square with 2 components is
4.2306. The recursive trend agrees with OLS on the first t observations. File
{cmd:validation/sh0.do} of the source folder.

{marker nliv}{...}
{title:Nonlinear IV panel unit-root test: method(nliv) (Chang 2002)}

{pstd}
Step-to-equation map ([C] = Chang 2002; the equation numbers are those of the July 2000
working-paper version, CIRJE-F-85, held in the source folder).

{phang}
1. {bf:Model.} y{sub:it} = alpha{sub:i} y{sub:i,t-1} + u{sub:it}, u{sub:it} an AR(p{sub:i})
process with cross-correlated innovations ([C] eqs. 1-3); augmented form (8). Null
alpha{sub:i} = 1 for all i; alternative |alpha{sub:i}| {c 60} 1 for some i.

{phang}
2. {bf:Adaptive adjustment.} [C] Sec. 5, eqs. (23)-(30): the deterministic part is estimated
from data up to the current period only. The command measures y{sub:it} and y{sub:i,t-1} from
the same estimate based on y{sub:i1}, ..., y{sub:i,t-1} (the recursive mean adjustment of Shin
and So 2001), so the regression keeps its form and F(y{sub:i,t-1}) is predictable.

{phang}
3. {bf:IGF.} F(x) = x e{sup:-c|x|} ([C] Fig. 1), c{sub:i} = K/(T{sub:i}{c 94}(1/2) s(dy{sub:i})),
s{c 94}2(dy{sub:i}) = T{sub:i}{c 94}-1 sum dy{sub:it}{c 94}2 ([C] Sec. 6; centred with
{cmd:trend}). The working paper's text writes c{sub:i} = K T{sub:i}{c 94}(-1/2) s(dy{sub:i});
the inverse of s is needed for the test to be invariant to the scale of the data and is what
{cmd:pdR} uses.

{phang}
4. {bf:IV estimation.} gamma{sub:i} = (W{sub:i}'Y{sub:i}){c 94}-1 W{sub:i}'y{sub:i} with
W{sub:i} = (F(y{sub:i,t-1}), x{sub:it}) ([C] eqs. 9-11); s(alpha{sub:i}){c 94}2 =
sigma{sub:i}{c 94}2 B{c 94}-2 C ([C] eqs. 13-17), computed as the (1,1) element of
sigma{sub:i}{c 94}2 (W'Y){c 94}-1 W'W (Y'W){c 94}-1, which is the same quantity by partitioned
inversion; sigma{sub:i}{c 94}2 = T{sub:i}{c 94}-1 sum e{sub:it}{c 94}2 from the IV residuals.

{phang}
5. {bf:Statistics.} Z{sub:i} ([C] eq. 16), N(0,1) (Theorem 3.3); interval eq. (20); S{sub:N}
([C] eq. 21), N(0,1) (Theorem 4.3).

{pstd}
Choices left open by the paper:

{phang}
a. {bf:K.} The working paper uses K = 5; the default is 3, the value of {cmd:pdR}; {opt k()}
sets either.

{phang}
b. {bf:Lag selection.} BIC (the paper's application) or AIC on the OLS ADF regression with the
chosen deterministic terms, p = 0, ..., {it:maxlags} on a common sample; default maximum 4,
the smaller of the paper's two choices.

{phang}
c. {bf:Trend.} The paper fits the trend to z{sub:i1}, ..., z{sub:it} (eq. 30); the command
fits it to y{sub:i1}, ..., y{sub:i,t-1} and evaluates it at t and t - 1, the analogue of
step 2, so that the adjustment of y{sub:i,t-1} is predictable.

{phang}
d. {bf:Additions.} The OLS ADF t ratios and their average, and the CD test of the IV
residuals on the periods each pair of units shares, are reported for comparison; they do not
enter S{sub:N}.

{phang}
e. {bf:Checks.} A numpy replica ({cmd:validation/ch2.py}) reproduces every Z{sub:i},
alpha{sub:i}, s(alpha{sub:i}), c{sub:i} and S{sub:N} of the command to eight digits, with
constant and with trend, on an unbalanced panel. The same replica with {cmd:pdR}'s conventions
({cmd:validation/ch4.py}) reproduces {cmd:pdR::IGF} to six decimals ({cmd:validation/ch3.R}).
With the paper's simulation design and adaptive demeaning, Z{sub:i} rejects at 5% in about
6.6% of samples at T = 50 (the paper reports 6.6% for S{sub:N} at N = 15, T = 50). The PPP
data of Tables 4-5 are not distributed with the package.

{marker ctest}{...}
{title:Fourier panel cointegration test: xtptcoint test (Omay and Iren 2021, Appendix B)}

{pstd}
Step-to-equation map ([OI] = Omay and Iren 2021).

{phang}
1. {bf:First stage.} y{sub:it} = a{sub:i} + b{sub:i}'x{sub:it} + u{sub:it} ([OI] eq. 18), by
OLS unit by unit.

{phang}
2. {bf:Residual regression.} [OI] eq. (19), in differences: du{sub:it} = a{sub:i} +
rho{sub:i} u{sub:i,t-1} + b1{sub:i} sin(2 pi k{sub:i} t/T) + b2{sub:i} cos(2 pi k{sub:i}
t/T) + e{sub:it}. The t-ratio of rho{sub:i} is eq. (20); its denominator uses
sigma{sub:i}{c 94}2 = SSR/(T - 4), which is the OLS variance with four regressors.
k{sub:i} is chosen by the {cmd:ffips} grid search (see {help xtptcoint_methods##ffips:ffips}).

{phang}
3. {bf:Panel statistic.} t-bar = N{c 94}-1 sum t{sub:i} ([OI] eq. 21).

{phang}
4. {bf:Bootstrap.} "The similar bootstrap algorithm is used in Sect. 3" ([OI] App. B).
The restricted model of the residuals under H0 is fitted, and the sieve bootstrap
resamples periods jointly. Each pseudo-series is projected on (1, x{sub:i}), which
re-estimates the first stage, and k{sub:i} is re-chosen.

{pstd}
Choices left open by the paper:

{phang}
a. {bf:First-stage constant.} Eq. (18) is printed without a constant. The command
includes one by default, as Engle-Granger and Pedroni do; {opt noconstant} gives the
printed form.

{phang}
b. {bf:Lags.} Eq. (20) has no augmentation. Lags chosen jointly with k{sub:i}, as in
{cmd:ffips}, are the default; {cmd:lags(0)} gives eq. (20) exactly.

{phang}
c. {bf:Re-estimating the first stage in the bootstrap.} The paper says only that the
algorithm of Sect. 3 is used. Without the projection, the bootstrap residuals would lack
the mean reversion that least squares adds to the observed residuals, and the test would
over-reject. The regressors are held fixed.

{phang}
d. {bf:Checks.} Without the bootstrap, the statistics equal {cmd:urt, method(ffips)} on
the residuals to 1e-14 ({cmd:validation/ct1.do}). Under cointegration around
unit-specific Fourier breaks the test rejects with p = 0.000, and the estimated
frequencies are close to the true ones. When the error is a random walk, p = 0.30. The
Datastream data of Table 7 are not distributed.

{marker ecm}{...}
{title:Panel smooth transition error-correction model: xtptcoint ecm (B{c e'}reau et al. 2010)}

{pstd}
Step-to-equation map ([BLM] = B{c e'}reau, L{c o'}pez-Villavicencio and Mignon 2010).

{phang}
1. {bf:Long-run relation.} y{sub:it} = mu{sub:i} + b'x{sub:it} estimated by panel DOLS
([BLM] eq. 12). For each unit the constant and dx{sub:i,t+j}, j = -lags, ..., leads, are
partialled out (Frisch-Waugh), so the short-run dynamics differ across units. The pooled slope
b = (sum{sub:i} X{sub:i}'X{sub:i}){c 94}-1 sum{sub:i} X{sub:i}'y{sub:i} is the estimator of
Kao and Chiang (2000) in the heterogeneous form of Mark and Sul (2003), with variance
A{c 94}-1 (sum{sub:i} w{sub:i}{c 94}2 X{sub:i}'X{sub:i}) A{c 94}-1. The group mean of the unit
slopes is that of Pedroni (2001).

{phang}
2. {bf:Misalignment.} z{sub:it} = y{sub:it} - mu{sub:i} - b'x{sub:it} ([BLM] eq. 7), with
mu{sub:i} the unit mean of y - b'x.

{phang}
3. {bf:Linear ECM.} dy{sub:it} = mu{sub:i} + theta z{sub:i,t-1} + beta'dx{sub:it} + e{sub:it}
([BLM] eq. 13). The paper drops dy{sub:i,t-1} (footnote 22) and the command does the same by
default. Without the lagged dependent variable the within estimator is consistent, so it
replaces the paper's GMM.

{phang}
4. {bf:Homogeneity tests.} LM tests of Gonz{c a'}lez et al. (eqs. 4-8 of the 2017 revision)
on the first-order Taylor expansion of g with m = 1, 2, computed by {cmd:xtpstrtest}. The
order with the smallest LM_F p-value is selected, and BIC decides ties ([BLM] Sec. 4.3,
footnote 23).

{phang}
5. {bf:PSTR-ECM.} [BLM] eqs. (5)-(6): every regressor switches with
g(s; gamma, c) = [1 + exp(-gamma prod{sub:l}(s - c{sub:l}))]{c 94}-1. The model is fitted by
{cmd:xtpstr} (within transformation, grid search, NLS, cluster-robust covariance).

{phang}
6. {bf:Output.} theta and theta + theta* with t-statistics, and gamma and c ([BLM] Tables
2-3). theta + theta* uses the delta-method (lincom) standard error.

{pstd}
Choices left open by the paper:

{phang}
a. {bf:Panel DOLS variant.} The paper does not say which. Pooled (default) and group-mean
estimators are offered, with one lead and one lag by default, the default of
{cmd:xtcointreg}.

{phang}
b. {bf:Half-life.} The paper reports half-lives without a formula, and its figures cannot be
recovered from its tables with the usual formulas. The command reports
ln(0.5)/ln|1 + theta|. The {cmd:decay} graph shows the full nonlinear path.

{phang}
c. {bf:Lagged dependent variable.} Option {opt arlags()}. With lags, the within estimator has
the Nickell bias of order 1/T.

{phang}
d. {bf:Checks.} The numpy replica {cmd:validation/ec2.py} reproduces the pooled DOLS slopes
and their variance to 10 decimals. {cmd:dols(groupmean)} equals
{cmd:xtcointreg, est(dols) dlead(1) dlag(1)} to 8 decimals. With the true misalignment
supplied through {opt ect()}, the simulated design of {cmd:validation/ec1.do} recovers the
true gamma, c and theta within their standard errors. A linear design returns the linear
ECM. The real exchange-rate data of the paper are not public and are not distributed.

{marker estar}{...}
{title:ESTAR panel cointegration test: xtptcoint test, method(estar) (Omay, Hasanov and Ucar 2014)}

{pstd}
Step-to-equation map ([OHU] = Omay, Hasanov and Ucar 2014).

{phang}
1. {bf:First stage.} y{sub:it} = a{sub:i} + b'x{sub:it} + u{sub:it} ([OHU] eq. 1) by the
pooled within estimator; {opt slopes(unit)} gives b{sub:i} by OLS unit by unit.

{phang}
2. {bf:ESTAR adjustment.} du{sub:it} = phi{sub:i} u{sub:i,t-1}[1 - exp(-theta{sub:i}
u{sub:i,t-1}{c 94}2)] + e{sub:it} ([OHU] eqs. 2-3). theta{sub:i} is not identified under H0,
so the exponential is replaced by its first-order Taylor expansion ([OHU] eqs. 4-5), which
gives du{sub:it} = d{sub:i} u{sub:i,t-1}{c 94}3 + sum{sub:j} r{sub:ij} du{sub:i,t-j} +
e{sub:it} ([OHU] eq. 6).

{phang}
3. {bf:Statistics.} t{sub:i,NL} is the t-ratio of d{sub:i}; t-bar{sub:NL} and Z-bar{sub:NL}
are those of Ucar and Omay (2009), computed by the {cmd:uo} engine
(see {help xtptcoint_methods##uo:uo}) on the residuals.

{phang}
4. {bf:Cross-section dependence.} The CD statistic of Pesaran (2021) on the residuals of
eq. 6 over the common window ([OHU] Table 2).

{phang}
5. {bf:Bootstrap.} The sieve bootstrap of Chang (2004), as in [OHU]: pseudo-residuals
under H0, periods resampled jointly, each pseudo-series projected again on the
regressors (stage 1 re-estimated with the same slope choice) before t-bar{sub:NL}.

{pstd}
Choices left open by the paper:

{phang}
a. {bf:Inference.} [OHU] use the bootstrap. The command reports bootstrap p-values only;
the UO (2009) critical values are for observed series and would over-reject for residuals.

{phang}
b. {bf:Standard error of b.} Reported with NT - N - k degrees of freedom, as
{cmd:xtreg, fe}; it is descriptive, because the regression is spurious under H0.

{phang}
c. {bf:Checks.} With the same seed, the statistics equal {cmd:urt, method(uo)} on the
residuals of {cmd:xtreg, fe} to 1e-15, and b equals {cmd:xtreg, fe} to 10 decimals
({cmd:validation/ct3.do}). The test rejects under ESTAR cointegration (p = 0.000) and not
without cointegration (p = 0.76).

{marker causality}{...}
{title:PSTRVEC and regime-wise Granger causality: xtptcoint causality (Omay, Hasanov and Ucar 2014; Tipoy, Breitenbach and Zerihun 2018)}

{pstd}
Step-to-equation map ([OHU] as above; [TBZ] = Tipoy, Breitenbach and Zerihun 2018).

{phang}
1. {bf:Error-correction term.} ec{sub:it} = y{sub:it} - a{sub:i} - b'x{sub:it} from the
pooled within regression ([OHU] eq. 1), or a user variable ([TBZ] use a misalignment
index).

{phang}
2. {bf:Linear PVECM.} For each of the K variables z{sub:l}: dz{sub:l,it} = mu{sub:li} +
beta{sub:l} ec{sub:i,t-1} + sum{sub:j=1..p} theta{sub:lj}'dz{sub:i,t-j} + e{sub:l,it}
([OHU] eqs. 7-9).

{phang}
3. {bf:Linearity tests.} Each equation is tested separately ([OHU] eqs. 12-13, Table 3):
the auxiliary regression adds W{sub:it} s{sub:it}{c 94}k, k = 1, ..., K{sub:T}, with
W{sub:it} the regressors of step 2, and LM_F = [(SSR0 - SSR1)/(k q)]/[SSR0/(NT - N - q -
k q)]. LM = NT(SSR0 - SSR1)/SSR0 and the pseudo-LRT -NT ln(SSR1/SSR0) of [TBZ] are stored.
s is standardized before the powers are formed; the F statistics are invariant to this.

{phang}
4. {bf:Transition variable.} The candidate with the largest LM_F at k = 1 ([OHU] choose the
candidate that rejects most strongly), among the lagged differences of the system
variables, the lagged ECT and a trend.

{phang}
5. {bf:Order m.} The Ter{c a:}svirta (1994) sequence on the selecting equation: F3 tests
the k = 3 terms given k <= 2, F2 the k = 2 terms given k = 1, F1 the k = 1 terms. m = 2 if
F2 has the smallest p-value, otherwise m = 1 ([OHU] Table 4).

{phang}
6. {bf:PSTRVEC.} [OHU] eqs. 10-11: the regressors of step 2 enter linearly and multiplied
by G(s{sub:it}; gamma, c) = [1 + exp(-gamma/sd(s){c 94}m prod{sub:j}(s - c{sub:j}))]{c 94}-1, one
function common to all equations.

{phang}
7. {bf:Estimation.} For given (gamma, c) the system is linear in the coefficients. The
fixed effects are removed by the within transformation, exact under GLS for a balanced
panel with a time-invariant covariance. Feasible GLS is iterated: Sigma = E'E/T (KN x KN,
or Sigma{sub:K} (x) I{sub:N} with {cmd:cov(sur)}) and the coefficients are re-solved until
they converge, which gives the Gaussian ML estimates. The concentrated objective
log|Sigma(gamma, c)| is minimized by a grid over (ln gamma, c) and Nelder-Mead, with gamma
<= 1000 and c inside the range of s.

{phang}
8. {bf:Covariance.} The inverse of sum{sub:t} J{sub:t}'Sigma{c 94}-1 J{sub:t}, where J{sub:t}
holds the regressors of both regimes and the analytic derivatives of the G-part with
respect to gamma and c.

{phang}
9. {bf:Causality.} Wald tests (Li 2006; [OHU] Table 5; [TBZ] Table 1). Regime 1: H0
b = 0 for the lags of the cause (short run), the ECT (long run) or both (joint).
Regime 2: H0 b = b~ = 0, which doubles the degrees of freedom as in [OHU] Table 5;
{opt r2test(sum)} tests b + b~ = 0 instead.

{pstd}
Choices left open by the papers:

{phang}
a. {bf:System estimator.} [OHU] describe the PSTRVEC as a system estimated by nonlinear
GLS without details. The command uses iterated FGLS with the full KN x KN covariance,
which allows correlation across equations and units; {cmd:cov(sur)} restricts it.

{phang}
b. {bf:Scale of gamma.} gamma is divided by sd(s){c 94}m, as in Gonz{c a'}lez et al. (2017), so
that it is comparable across transition variables; both scales are reported.

{phang}
c. {bf:Checks.} The numpy replica {cmd:validation/cv2.py} reproduces the linear and
nonlinear GLS coefficients and Sigma to 1e-15, the standard errors to 1e-10 and the LM_F
statistics exactly. With {cmd:cov(sur)} the linear coefficients equal {cmd:xtreg, fe}
equation by equation. The simulated PSTRVEC of {cmd:validation/cv1.do} (s = dy{sub:t-1},
gamma = 4 on the scale of s, c = 0) is recovered: the tests select s = dy{sub:t-1} and m = 1,
gamma/sd(s) = 2.97 (s.e. 0.78) and c = 0.34 (s.e. 0.11); the regime coefficients lie within
their standard errors of the truth. The data of [OHU] and [TBZ] are not distributed.

{marker csardl}{...}
{title:Panel threshold tests in CS-ARDL and CS-DL models: xtptcoint csardl (Chudik, Mohaddes, Pesaran and Raissi 2017)}

{pstd}
Step-to-equation map ([CMPR] = Chudik, Mohaddes, Pesaran and Raissi 2017).

{phang}
1. {bf:Threshold terms.} g1 = 1[q > tau], g2 = g1 max(0, D.q) ([CMPR] eq. 8).

{phang}
2. {bf:Models.} ARDL [CMPR] eq. (22), DL eq. (23), CS-ARDL eq. (24), CS-DL eq. (25). The
cross-section averages are computed for each date over all available observations;
the averages of g depend on tau and are recomputed at every grid point.

{phang}
3. {bf:Filtered pooled estimator.} phi(tau) = [sum G{sub:i}'M{sub:i}G{sub:i}]{c 94}-1 sum
G{sub:i}'M{sub:i}y{sub:i}, M{sub:i} the residual maker of unit i's regressors ([CMPR] below
eq. 10).

{phang}
4. {bf:Statistics.} F{sub:NT}(tau) = [(RSS{sub:r} - RSS{sub:u})/r]/[RSS{sub:u}/(n - s)],
s = sum rank(Q{sub:i}) + r; SupF and AveF ([CMPR] eqs. 11-12); SupT and AveT from
sqrt(F) when r = 1. tau-hat = argmin RSS{sub:u}.

{phang}
5. {bf:CD and long run.} Pesaran (2015) CD of the residuals ([CMPR] Tables 4-6); mean
group long-run effects ([CMPR] Table 8).

{pstd}
Choices left open by the paper:

{phang}
a. {bf:Critical values.} Fixed-regressor wild bootstrap (Hansen 1996, 2000), searching the
grid again in every replication; {opt wild(time)} keeps residual cross-correlation.

{phang}
b. {bf:Grid.} Not stated; [CMPR] report tau on a 0.1 grid. Default: 20 quantiles of q
between 10% and 90%; {opt grid()} sets it.

{phang}
c. {bf:Checks.} F{sub:NT}(tau-hat), phi-hat and its standard error equal {cmd:regress}
with unit-specific slopes and {cmd:test}, for the ARDL and the CS-ARDL forms (difference
1e-14; {cmd:validation/cs1.do}).

{marker replication}{...}
{title:Replication of the papers}

{pstd}
{bf:UO (2009) Table 1} (moments of t{sub:i,NL}, intercept case), simulated by the command's
own engine: T = 10, E = -1.619 and Var = 0.820 (paper -1.620, 0.823); T = 50, -1.633 and
0.721 (paper -1.626, 0.727); T = 100, -1.654 and 0.717 (paper -1.652, 0.727). Large T,
E = -1.676 and Var = 0.720 (paper -1.677, 0.716).

{pstd}
{bf:UO (2009) Tables 2-3} (critical values of t-bar{sub:NL} and Z-bar{sub:NL}), with
{opt cvsim()}: T = 50, N = 10, t-bar 1/5/10% = -2.227, -2.062, -1.969 (paper -2.22, -2.05,
-1.96); Z-bar = -2.230, -1.619, -1.274 (paper -2.23, -1.58, -1.26). T = 100, N = 25:
t-bar = -2.034, -1.928, -1.869 (paper -2.03, -1.92, -1.86). The paper tables are stored in the
command and shown whenever (T, N) is a tabulated cell.

{pstd}
{bf:Sollis (2009) Table 1} (critical values of F{sub:AE}): case 2, T = 50: 4.057, 4.886,
6.970 (paper 4.009, 4.886, 6.891); case 3, T = 50: 5.507, 6.637, 9.207 (paper 5.415, 6.546,
8.799).

{pstd}
{bf:KSS (2003) Table 1}: the simulated quantiles of t{sub:i,NL} match the published
asymptotic critical values in all three deterministic cases.


{marker references}{...}
{title:References}

{phang}
B{c e'}reau, S., A. L{c o'}pez-Villavicencio and V. Mignon. 2010. Nonlinear adjustment of the
real exchange rate towards its equilibrium value: A panel smooth transition error correction
modelling. {it:Economic Modelling} 27: 404-416.
{browse "https://doi.org/10.1016/j.econmod.2009.10.007":doi:10.1016/j.econmod.2009.10.007}.

{phang}
Beyaert, A. and M. Camacho. 2008. TAR panel unit root tests and real convergence.
{it:Review of Development Economics} 12: 668-681.
{browse "https://doi.org/10.1111/j.1467-9361.2008.00479.x":doi:10.1111/j.1467-9361.2008.00479.x}.

{phang}
Caner, M. and B. E. Hansen. 2001. Threshold autoregression with a unit root.
{it:Econometrica} 69: 1555-1596.
{browse "https://doi.org/10.1111/1468-0262.00257":doi:10.1111/1468-0262.00257}.

{phang}
Cerrato, M., C. de Peretti, R. Larsson and N. Sarantis. 2011. A nonlinear panel unit root
test under cross section dependence. Working paper, University of Glasgow, May 5, 2011.

{phang}
Chang, Y. 2002. Nonlinear IV unit root tests in panels with cross-sectional dependency.
{it:Journal of Econometrics} 110: 261-292.
{browse "https://doi.org/10.1016/S0304-4076(02)00095-7":doi:10.1016/S0304-4076(02)00095-7}.

{phang}
Chang, Y., J. Y. Park and P. C. B. Phillips. 2001. Nonlinear econometric models with
cointegrated and deterministically trending regressors. {it:Econometrics Journal} 4: 1-36.
{browse "https://doi.org/10.1111/1368-423X.00054":doi:10.1111/1368-423X.00054}.

{phang}
Chang, Y. 2004. Bootstrap unit root tests in panels with cross-sectional dependency.
{it:Journal of Econometrics} 120: 263-293.
{browse "https://doi.org/10.1016/S0304-4076(03)00214-8":doi:10.1016/S0304-4076(03)00214-8}.

{phang}
Choi, I. 2001. Unit root tests for panel data. {it:Journal of International Money and Finance}
20: 249-272.
{browse "https://doi.org/10.1016/S0261-5606(00)00048-6":doi:10.1016/S0261-5606(00)00048-6}.

{phang}
Chortareas, G. and G. Kapetanios. 2009. Getting PPP right: Identifying mean-reverting real
exchange rates in panels. {it:Journal of Banking & Finance} 33: 390-404.
{browse "https://doi.org/10.1016/j.jbankfin.2008.08.010":doi:10.1016/j.jbankfin.2008.08.010}.

{phang}
Emirmahmutoglu, F. and T. Omay. 2014. Reexamining the PPP hypothesis: A nonlinear asymmetric
heterogeneous panel unit root test. {it:Economic Modelling} 40: 184-190.
{browse "https://doi.org/10.1016/j.econmod.2014.03.028":doi:10.1016/j.econmod.2014.03.028}.

{phang}
Enders, W. and C. W. J. Granger. 1998. Unit-root tests and asymmetric adjustment with an
example using the term structure of interest rates. {it:Journal of Business & Economic
Statistics} 16: 304-311.
{browse "https://doi.org/10.1080/07350015.1998.10524769":doi:10.1080/07350015.1998.10524769}.

{phang}
Enders, W. and J. Lee. 2012. The flexible Fourier form and Dickey-Fuller type unit root tests.
{it:Economics Letters} 117: 196-199.
{browse "https://doi.org/10.1016/j.econlet.2012.04.081":doi:10.1016/j.econlet.2012.04.081}.

{phang}
Engle, R. F. and C. W. J. Granger. 1987. Co-integration and error correction: Representation,
estimation, and testing. {it:Econometrica} 55: 251-276.
{browse "https://doi.org/10.2307/1913236":doi:10.2307/1913236}.

{phang}
Evans, P. and G. Karras. 1996. Convergence revisited. {it:Journal of Monetary Economics}
37: 249-265.
{browse "https://doi.org/10.1016/S0304-3932(96)90036-7":doi:10.1016/S0304-3932(96)90036-7}.

{phang}
Gonz{c a'}lez, A., T. Ter{c a:}svirta, D. van Dijk and Y. Yang. 2005, revised 2017. Panel
smooth transition regression models. CREATES Research Paper 2017-36, Aarhus University.

{phang}
He, C. and R. Sandberg. 2006. Dickey-Fuller type of tests against nonlinear dynamic models.
{it:Oxford Bulletin of Economics and Statistics} 68: 835-861.
{browse "https://doi.org/10.1111/j.1468-0084.2006.00459.x":doi:10.1111/j.1468-0084.2006.00459.x}.

{phang}
Huber, P. J. 1981. {it:Robust Statistics}. New York: Wiley.

{phang}
Im, K. S. and M. H. Pesaran. 2004. On the panel unit root tests using nonlinear instrumental
variables. Working paper.
{browse "https://doi.org/10.2139/ssrn.482463":doi:10.2139/ssrn.482463}.

{phang}
Im, K. S., M. H. Pesaran and Y. Shin. 2003. Testing for unit roots in heterogeneous panels.
{it:Journal of Econometrics} 115: 53-74.
{browse "https://doi.org/10.1016/S0304-4076(03)00092-7":doi:10.1016/S0304-4076(03)00092-7}.

{phang}
Kao, C. and M.-H. Chiang. 2000. On the estimation and inference of a cointegrated regression
in panel data. {it:Advances in Econometrics} 15: 179-222.
{browse "https://doi.org/10.1016/S0731-9053(00)15007-8":doi:10.1016/S0731-9053(00)15007-8}.

{phang}
Kapetanios, G., Y. Shin and A. Snell. 2003. Testing for a unit root in the nonlinear STAR
framework. {it:Journal of Econometrics} 112: 359-379.
{browse "https://doi.org/10.1016/S0304-4076(02)00202-6":doi:10.1016/S0304-4076(02)00202-6}.

{phang}
Leybourne, S., P. Newbold and D. Vougas. 1998. Unit roots and smooth transitions.
{it:Journal of Time Series Analysis} 19: 83-97.
{browse "https://doi.org/10.1111/1467-9892.00078":doi:10.1111/1467-9892.00078}.

{phang}
Li, J. 2006. Testing Granger causality in the presence of threshold effects.
{it:International Journal of Forecasting} 22: 771-780.
{browse "https://doi.org/10.1016/j.ijforecast.2006.01.003":doi:10.1016/j.ijforecast.2006.01.003}.

{phang}
Mark, N. C. and D. Sul. 2003. Cointegration vector estimation by panel DOLS and long-run
money demand. {it:Oxford Bulletin of Economics and Statistics} 65: 655-680.
{browse "https://doi.org/10.1111/j.1468-0084.2003.00066.x":doi:10.1111/j.1468-0084.2003.00066.x}.

{phang}
Ng, S. and P. Perron. 2001. Lag length selection and the construction of unit root tests with
good size and power. {it:Econometrica} 69: 1519-1554.
{browse "https://doi.org/10.1111/1468-0262.00256":doi:10.1111/1468-0262.00256}.

{phang}
Omay, T. 2015. Fractional frequency flexible Fourier form to approximate smooth breaks in unit
root testing. {it:Economics Letters} 134: 123-126.
{browse "https://doi.org/10.1016/j.econlet.2015.07.010":doi:10.1016/j.econlet.2015.07.010}.

{phang}
Omay, T. and N. Ucar. 2023. Testing for unit roots in nonlinear dynamic heterogeneous panels
with logistic smooth breaks. {it:Symmetry} 15: 747.
{browse "https://doi.org/10.3390/sym15030747":doi:10.3390/sym15030747}.

{phang}
Omay, T. and P. Iren. 2023. Controlling heterogeneous structure of smooth breaks in panel unit
root and cointegration testing. {it:Computational Economics} 61: 233-265 (online 2021).
{browse "https://doi.org/10.1007/s10614-021-10205-7":doi:10.1007/s10614-021-10205-7}.

{phang}
Omay, T., M. Hasanov and N. Ucar. 2014. Energy consumption and economic growth:
Evidence from nonlinear panel cointegration and causality tests.
{it:Applied Econometrics} 34(2): 36-55.

{phang}
Omay, T., M. Hasanov and Y. Shin. 2018. Testing for unit roots in dynamic panels with smooth
breaks and cross-sectionally dependent errors. {it:Computational Economics} 52: 167-193.
{browse "https://doi.org/10.1007/s10614-017-9667-7":doi:10.1007/s10614-017-9667-7}.

{phang}
Pedroni, P. 2001. Purchasing power parity tests in cointegrated panels. {it:Review of
Economics and Statistics} 83: 727-731.
{browse "https://doi.org/10.1162/003465301753237803":doi:10.1162/003465301753237803}.

{phang}
Pedroni, P. 2004. Panel cointegration: Asymptotic and finite sample properties of pooled time
series tests with an application to the PPP hypothesis. {it:Econometric Theory} 20: 597-625.
{browse "https://doi.org/10.1017/S0266466604203073":doi:10.1017/S0266466604203073}.

{phang}
Perron, P. and Z. Qu. 2007. A simple modification to improve the finite sample properties of
Ng and Perron's unit root tests. {it:Economics Letters} 94: 12-19.
{browse "https://doi.org/10.1016/j.econlet.2006.06.009":doi:10.1016/j.econlet.2006.06.009}.

{phang}
Pesaran, M. H. 2021. General diagnostic tests for cross-sectional dependence in panels.
{it:Empirical Economics} 60: 13-50.
{browse "https://doi.org/10.1007/s00181-020-01875-7":doi:10.1007/s00181-020-01875-7}.

{phang}
Pesaran, M. H. 2007. A simple panel unit root test in the presence of cross-section
dependence. {it:Journal of Applied Econometrics} 22: 265-312.
{browse "https://doi.org/10.1002/jae.951":doi:10.1002/jae.951}.

{phang}
Sandberg, R. 2016. Testing for unit roots in nonlinear heterogeneous panels with smoothly
changing trends: an application to Scandinavian unemployment rates. {it:Empirical Economics}
51: 1053-1083.
{browse "https://doi.org/10.1007/s00181-015-1043-7":doi:10.1007/s00181-015-1043-7}.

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

{phang}
Smith, L. V., S. Leybourne, T.-H. Kim and P. Newbold. 2004. More powerful panel data unit
root tests with an application to mean reversion in real exchange rates. {it:Journal of
Applied Econometrics} 19: 147-170.
{browse "https://doi.org/10.1002/jae.723":doi:10.1002/jae.723}.

{phang}
Sollis, R. 2009. A simple unit root test against asymmetric STAR nonlinearity with an
application to real exchange rates in Nordic countries. {it:Economic Modelling} 26: 118-125.
{browse "https://doi.org/10.1016/j.econmod.2008.06.002":doi:10.1016/j.econmod.2008.06.002}.

{phang}
Stine, R. A. 1987. Estimating properties of autoregressive forecasts. {it:Journal of the
American Statistical Association} 82: 1072-1078.
{browse "https://doi.org/10.1080/01621459.1987.10478542":doi:10.1080/01621459.1987.10478542}.

{phang}
Ter{c a:}svirta, T. 1994. Specification, estimation, and evaluation of smooth transition
autoregressive models. {it:Journal of the American Statistical Association} 89: 208-218.
{browse "https://doi.org/10.1080/01621459.1994.10476462":doi:10.1080/01621459.1994.10476462}.

{phang}
Tipoy, C. K., M. C. Breitenbach and M. F. Zerihun. 2018. Exchange rate misalignment and
economic growth: Evidence from nonlinear panel cointegration and Granger causality tests.
{it:Studies in Nonlinear Dynamics & Econometrics} 22(2).
{browse "https://doi.org/10.1515/snde-2016-0117":doi:10.1515/snde-2016-0117}.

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
Overview and theory: {help xtptcoint:xtptcoint (overview)}, {help xtptcointplot:xtptcointplot (graphs)}, {bf:xtptcoint methods}
{p_end}
{psee}
Panel unit-root tests, {cmd:xtptcoint urt, method()}: {help xtptcoint_urt:uo|eo}, {help xtptcoint_urtbc:bc}, {help xtptcoint_urtnc:ncips}, {help xtptcoint_urtlstt:lstt|lsttestar}, {help xtptcoint_urtff:ffips}, {help xtptcoint_urtps:plstar}, {help xtptcoint_urtsh:rtar}, {help xtptcoint_urtch:nliv}
{p_end}
{psee}
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {help xtptcoint_csardl:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_csardl##post:estat after csardl}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
