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
{vieweralsosee "xtptcointplot (graphs)" "help xtptcointplot"}{...}
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "xtdcce2 (if installed)" "help xtdcce2"}{...}
{viewerjumpto "Syntax" "xtptcoint_csardl##syntax"}{...}
{viewerjumpto "Description" "xtptcoint_csardl##description"}{...}
{viewerjumpto "Options" "xtptcoint_csardl##options"}{...}
{viewerjumpto "Interpreting the output" "xtptcoint_csardl##output"}{...}
{viewerjumpto "Remarks" "xtptcoint_csardl##remarks"}{...}
{viewerjumpto "Graphs" "xtptcoint_csardl##graphs"}{...}
{viewerjumpto "Postestimation" "xtptcoint_csardl##post"}{...}
{viewerjumpto "Examples" "xtptcoint_csardl##examples"}{...}
{viewerjumpto "Stored results" "xtptcoint_csardl##results"}{...}
{viewerjumpto "References" "xtptcoint_csardl##references"}{...}
{viewerjumpto "Author" "xtptcoint_csardl##author"}{...}
{viewerjumpto "Also see" "xtptcoint_csardl##alsosee"}{...}
{title:Title}

{p2colset 5 30 32 2}{...}
{p2col:{bf:xtptcoint csardl} {hline 2}}Panel threshold tests in ARDL, DL, CS-ARDL
and CS-DL models (Chudik, Mohaddes, Pesaran and Raissi 2017){p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {bf:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint csardl} {depvar} {indepvars} {ifin}{cmd:,}
{opt thr:eshold(varname)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opt thr:eshold(varname)}}threshold variable q (debt-to-GDP in logs in CMPR){p_end}
{synopt:{opt mod:el(ardl|dl)}}ARDL (eq. 22, default) or distributed lag (eq. 23){p_end}
{synopt:{opt l:ags(#)}}lag order p, common to all variables and units; default 1{p_end}
{synopt:{opt cs}}add cross-section averages: CS-ARDL (eq. 24) or CS-DL (eq. 25){p_end}
{synopt:{opt inter:action(varname)}}second threshold term g2 = g1 x {it:varname}; default
max(0, D.q){p_end}

{syntab:Threshold grid}
{synopt:{opt log}}q is in logs; the grid and tau-hat are on the level scale, g1 = 1[q > ln tau]{p_end}
{synopt:{opt grid(numlist)}}values of tau (e.g. {cmd:grid(0.1(0.1)1.2)}){p_end}
{synopt:{opt ngrid(#)}}number of quantiles of q forming the default grid; default 20{p_end}
{synopt:{opt trim(#)}}lowest and highest quantile of the default grid; default 0.10{p_end}

{syntab:Tests}
{synopt:{opt test:s(list)}}any of {cmd:joint} (g1 and g2), {cmd:g1}, {cmd:g2}; default all three{p_end}
{synopt:{opt r:eps(#)}}bootstrap replications; default 499; 0 gives the statistics only{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt wild(iid|time)}}bootstrap multipliers by observation (default) or by date{p_end}

{syntab:Graphs}
{synopt:{opt gr:aph}}draw the dashboard{p_end}
{synopt:{opt pl:ot(types)}}{cmd:profile}, {cmd:dist}, {cmd:regime}, {cmd:lr}, {cmd:all}{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synoptline}
{p 4 6 2}* required. The data must be {helpb xtset}; unbalanced panels are allowed.
{it:depvar} and {it:indepvars} may contain time-series operators. {cmd:csdl} and
{cmd:debt} are synonyms of {cmd:csardl}.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcoint csardl} tests for threshold effects in dynamic heterogeneous panels with
cross-section dependence, as in Chudik, Mohaddes, Pesaran and Raissi (2017, CMPR), who
ask whether there is a debt threshold above which output growth falls. With y the
dependent variable (output growth), x the regressors (debt growth) and q the threshold
variable (log debt-to-GDP), the models are:

{phang2}
ARDL (eq. 22): y{sub:it} = c{sub:i} + phi'g(q{sub:it}, tau) + sum{sub:l=1..p} lambda{sub:il}
y{sub:i,t-l} + sum{sub:l=0..p} beta{sub:il}'x{sub:i,t-l} + v{sub:it}{p_end}
{phang2}
DL (eq. 23): y{sub:it} = c{sub:i} + phi'g(q{sub:it}, tau) + phi{sub:i}'x{sub:it} +
sum{sub:l=0..p} alpha{sub:il}'D.x{sub:i,t-l} + v{sub:it}{p_end}
{phang2}
CS-ARDL (eq. 24) adds the cross-section averages of y and x at lags 0..p and the
averages of g at date t; CS-DL (eq. 25) adds the average of y at date t, the average of
x at lags 0..p and the averages of g.{p_end}

{pstd}
The threshold terms are g1 = 1[q{sub:it} > tau] and g2 = g1 x max(0, D.q{sub:it}) (CMPR
eq. 8): g2 is non-zero only when debt is above the threshold and rising. All
coefficients except phi are unit specific. For a given tau, phi is estimated by the
filtered pooled estimator: each unit's dependent variable and threshold terms are
projected off the unit's own regressors, and the residuals are pooled (CMPR eq. 10).

{pstd}
H0: phi = 0 (no threshold effect). tau is not identified under H0, so the F statistic
F{sub:NT}(tau) is computed over a grid of tau and summarized by its supremum (SupF)
and average (AveF) (CMPR eqs. 11-12). For a single threshold term the square root is
used (SupT, AveT). The three panels of CMPR Tables 4-6 are reported: (a) g1 and g2
jointly, (b) g1 alone, (c) g2 alone.

{pstd}
The linear CS-ARDL and CS-DL estimators are in {cmd:xtdcce2} (Ditzen 2018); this command
adds the unknown threshold and the tests of CMPR, which are not available elsewhere.


{marker options}{...}
{title:Options}

{phang}
{opt model(dl)} gives the distributed lag form. CMPR use p = 1 to 3 for ARDL and
p = 0 to 3 for DL; the DL form has better small-sample properties for moderate T
(Chudik et al. 2016).

{phang}
{opt cs} augments every unit regression with cross-section averages, computed for each
date over all available observations. CMPR show that without this augmentation the
tests over-reject badly when the common factors themselves have threshold effects.

{phang}
{opt log} and {opt grid()}: in CMPR q is the log debt-to-GDP ratio and tau a ratio, so
{cmd:log grid(0.1(0.1)1.2)} searches thresholds from 10% to 120% of GDP. Grid values
that leave less than 1% of the observations on one side are dropped.

{phang}
{opt wild(time)} draws one bootstrap multiplier per date, shared by all units, so that
the remaining cross-section correlation of the residuals is kept in the bootstrap.


{marker output}{...}
{title:Interpreting the output}

{phang}
{bf:Test table}: SupF/AveF or SupT/AveT for each panel, the bootstrap p-value, the
bootstrap 10%, 5% and 1% critical values, and tau-hat, the value of the grid that
minimizes the residual sum of squares.{p_end}
{phang}
{bf:Threshold coefficients}: phi at tau-hat with its standard error (pooled residual
variance, conditional on tau-hat), and the CD statistic of Pesaran (2015) for the
residuals. A large CD (N(0,1) under weak dependence) calls for {opt cs}.{p_end}
{phang}
{bf:Mean group long-run effects}: for each regressor, the unit long-run coefficients
(ARDL: sum(beta)/(1 - sum(lambda)); DL: phi{sub:i}) averaged over units, with
standard error sd/sqrt(N) (CMPR Table 8), with and without the threshold terms.{p_end}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Critical values.} CMPR state that the limiting distributions "can be easily
simulated" without giving the method. The command uses the fixed-regressor wild
bootstrap of Hansen (1996, 2000): the dependent variable is replaced by the residuals of
the model without threshold terms times N(0,1) multipliers, the regressors are kept, and
the whole grid is searched again in every replication. This reproduces the distribution
of the Sup and Ave statistics, including heteroskedasticity across units.

{pstd}
{bf:tau-hat} is the least-squares estimate (minimum residual sum of squares), as in the
CMPR simulations. With {opt cs} the averages of g depend on tau, so tau-hat need not
maximize F{sub:NT}(tau).

{pstd}
{bf:Checks} ({cmd:validation/cs1.do}). F{sub:NT}(tau-hat) and phi-hat equal
{cmd:regress} with unit-specific slopes followed by {cmd:test}, to 1e-13, for the ARDL
and for the CS-ARDL forms. In a simulated panel with tau = 0.8 and phi1 = -0.01, the
ARDL tests select tau-hat = 0.8 and reject. The debt data of CMPR are not distributed.


{marker graphs}{...}
{title:Graphs}

{pstd}
{helpb xtptcointplot} after {cmd:xtptcoint csardl}: {cmd:profile} (F{sub:NT}(tau) or its
square root over the grid, with the 5% critical value of the Sup statistic and tau-hat),
{cmd:dist} (bootstrap distributions of the Sup statistics), {cmd:regime} (share of units
above tau-hat at each date), {cmd:lr} (unit long-run effects and the mean group estimate)
and {cmd:all}. Example figures: {cmd:figures/cs_*.png}.


{marker post}{...}
{title:Postestimation}

{pstd}
{cmd:estat regimes} lists the share of each unit's observations above tau-hat (of the
first test) and the number of units that never switch; returns {cmd:r(regimes)}.
{cmd:test} and {cmd:lincom} work on {cmd:e(b)}, e.g. {cmd:test [joint]g1 [joint]g2}
(a standard F test at the estimated tau, not the Sup test).


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xtptcoint csardl dy D.d, threshold(d) log grid(0.1(0.1)1.2) lags(1)}{p_end}
{phang2}{cmd:. xtptcoint csardl dy D.d, threshold(d) log grid(0.1(0.1)1.2) lags(1) cs wild(time)}{p_end}
{phang2}{cmd:. xtptcoint csardl dy D.d, threshold(d) log grid(0.1(0.1)1.2) model(dl) lags(2) cs}{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. estat regimes}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:e(N)}, {cmd:e(N_g)}}observations, units{p_end}
{synopt:{cmd:e(Tmin)}, {cmd:e(Tmax)}}shortest and longest unit{p_end}
{synopt:{cmd:e(lags)}, {cmd:e(reps)}, {cmd:e(n_grid)}, {cmd:e(cs)}}settings{p_end}
{synopt:{cmd:e(sup_}{it:t}{cmd:)}, {cmd:e(p_sup_}{it:t}{cmd:)}}Sup statistic and p-value; {it:t} = joint, g1, g2{p_end}
{synopt:{cmd:e(ave_}{it:t}{cmd:)}, {cmd:e(p_ave_}{it:t}{cmd:)}}Ave statistic and p-value{p_end}
{synopt:{cmd:e(tau_}{it:t}{cmd:)}, {cmd:e(cd_}{it:t}{cmd:)}}tau-hat and CD statistic{p_end}
{synopt:{cmd:e(cd_lin)}}CD statistic of the model without threshold terms{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtptcoint_csardl}{p_end}
{synopt:{cmd:e(model)}}ARDL, DL, CS-ARDL or CS-DL{p_end}
{synopt:{cmd:e(depvar)}, {cmd:e(indepvars)}, {cmd:e(thvar)}}variables{p_end}
{synopt:{cmd:e(tests)}, {cmd:e(wild)}, {cmd:e(log)}}options{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}phi at tau-hat for each test (equations joint, g1, g2){p_end}
{synopt:{cmd:e(stats)}}statistics, p-values, tau-hat index, critical values, CD{p_end}
{synopt:{cmd:e(grid)}}tau, F{sub:NT}(tau) and RSS for each test{p_end}
{synopt:{cmd:e(boot)}}bootstrap Sup and Ave statistics{p_end}
{synopt:{cmd:e(lr)}, {cmd:e(lr_units)}}mean group and unit long-run effects{p_end}
{synopt:{cmd:e(cd)}}CD statistics and p-values{p_end}
{synopt:{cmd:e(qdata)}}unit, time and q of the estimation sample{p_end}
{p2col 5 20 24 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker references}{...}
{title:References}

{phang}
Chudik, A., K. Mohaddes, M. H. Pesaran and M. Raissi. 2016. Long-run effects in large
heterogeneous panel data models with cross-sectionally correlated errors. In
{it:Essays in Honor of Aman Ullah} (Advances in Econometrics 36), 85-135.
{browse "https://doi.org/10.1108/S0731-905320160000036013":doi:10.1108/S0731-905320160000036013}.

{phang}
Chudik, A., K. Mohaddes, M. H. Pesaran and M. Raissi. 2017. Is there a debt-threshold
effect on output growth? {it:Review of Economics and Statistics} 99: 135-150.
{browse "https://doi.org/10.1162/REST_a_00593":doi:10.1162/REST_a_00593}.

{phang}
Ditzen, J. 2018. Estimating dynamic common-correlated effects in Stata.
{it:Stata Journal} 18: 585-617.
{browse "https://doi.org/10.1177/1536867X1801800306":doi:10.1177/1536867X1801800306}.

{phang}
Hansen, B. E. 1996. Inference when a nuisance parameter is not identified under the
null hypothesis. {it:Econometrica} 64: 413-430.
{browse "https://doi.org/10.2307/2171789":doi:10.2307/2171789}.

{phang}
Hansen, B. E. 2000. Testing for structural change in conditional models.
{it:Journal of Econometrics} 97: 93-115.
{browse "https://doi.org/10.1016/S0304-4076(99)00068-8":doi:10.1016/S0304-4076(99)00068-8}.

{phang}
Pesaran, M. H. 2015. Testing weak cross-sectional dependence in large panels.
{it:Econometric Reviews} 34: 1089-1117.
{browse "https://doi.org/10.1080/07474938.2014.956623":doi:10.1080/07474938.2014.956623}.

{phang}
Pesaran, M. H. and R. Smith. 1995. Estimating long-run relationships from dynamic
heterogeneous panels. {it:Journal of Econometrics} 68: 79-113.
{browse "https://doi.org/10.1016/0304-4076(94)01644-F":doi:10.1016/0304-4076(94)01644-F}.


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
Cointegration, models and causality: {help xtptcoint_test:xtptcoint test}, {help xtptcoint_ecm:xtptcoint ecm}, {help xtptcoint_causality:xtptcoint causality}, {bf:xtptcoint csardl}
{p_end}
{psee}
Postestimation: {help xtptcoint_causality##post:estat after causality}, {help xtptcoint_ecm##post:results after ecm}
{p_end}
