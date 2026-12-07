{smcl}
{* *! version 1.0.0  03dec2026}{...}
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
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtunitroot" "help xtunitroot"}{...}
{viewerjumpto "Syntax" "xtptcoint##syntax"}{...}
{viewerjumpto "Description" "xtptcoint##description"}{...}
{viewerjumpto "Workflow" "xtptcoint##workflow"}{...}
{viewerjumpto "Example" "xtptcoint##example"}{...}
{viewerjumpto "Files" "xtptcoint##files"}{...}
{viewerjumpto "Author" "xtptcoint##author"}{...}
{viewerjumpto "Also see" "xtptcoint##alsosee"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{bf:xtptcoint} {hline 2}}Nonlinear panel unit-root and cointegration tests,
error-correction models and regime-wise Granger causality{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {bf:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {help xtptcointplot:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtptcoint} {it:subcommand} {varname} {ifin} [{cmd:,} {it:options}]

{synoptset 22}{...}
{p2col 5 22 24 2:{it:subcommand}}Description{p_end}
{synoptline}
{synopt:{helpb xtptcoint_urt:urt}}panel unit-root tests against ESTAR (Ucar and Omay 2009)
and asymmetric ESTAR (Emirmahmutoglu and Omay 2014) alternatives, with sieve-bootstrap
p-values and sequential panel selection; panel TAR unit-root and convergence tests
(Beyaert and Camacho 2008; {helpb xtptcoint_urtbc:method(bc)}); nonlinear CADF/NCIPS test under
cross-section dependence (Cerrato et al. 2011; {helpb xtptcoint_urtnc:method(ncips)}); tests
against stationarity around logistic smooth transition trends with ADF (Omay, Hasanov and Shin
2018) or ESTAR (Omay and Ucar 2023) second steps ({helpb xtptcoint_urtlstt:method(lstt|lsttestar)});
test with heterogeneous fractional Fourier frequencies (Omay and Iren 2021;
{helpb xtptcoint_urtff:method(ffips)}); tests in panel LSTAR / LSTART models with time as
transition variable (Sandberg 2016; {helpb xtptcoint_urtps:method(plstar)}); robust tests in
a panel momentum-TAR model under cross-section dependence (Shin 2011;
{helpb xtptcoint_urtsh:method(rtar)}); nonlinear IV test for panels with any
cross-section dependence (Chang 2002; {helpb xtptcoint_urtch:method(nliv)}){p_end}
{synopt:{helpb xtptcoint_test:test}}residual-based panel cointegration tests with a sieve
bootstrap that re-estimates the first stage: heterogeneous fractional Fourier frequencies
(Omay and Iren 2021, Appendix B) or ESTAR adjustment (Omay, Hasanov and Ucar 2014;
{helpb xtptcoint_test##estar:method(estar)}){p_end}
{synopt:{helpb xtptcoint_ecm:ecm}}panel smooth transition error-correction model
(B{c e'}reau, L{c o'}pez-Villavicencio and Mignon 2010): panel DOLS long-run relation,
linear ECM, homogeneity tests, PSTR-ECM with regime adjustment speeds and half-lives{p_end}
{synopt:{helpb xtptcoint_causality:causality}}panel smooth transition vector
error-correction model (PSTRVEC) estimated as a system by iterated GLS, with linearity
tests, choice of the transition variable and regime-wise short-run, long-run and joint
Granger causality tests (Omay, Hasanov and Ucar 2014; Tipoy, Breitenbach and Zerihun 2018){p_end}
{synopt:{helpb xtptcoint_csardl:csardl}}tests for an unknown threshold (SupF, AveF, SupT,
AveT) in ARDL, DL, CS-ARDL and CS-DL panels with heterogeneous dynamics and
cross-section dependence (Chudik, Mohaddes, Pesaran and Raissi 2017){p_end}
{synoptline}

{p 8 17 2}
{cmd:xtptcointplot} [{it:types}] [{cmd:,} {it:options}]{space 4}graphs after
{cmd:xtptcoint urt}, {cmd:test}, {cmd:ecm}, {cmd:causality} and {cmd:csardl}; see {helpb xtptcointplot}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcoint} collects panel tests for nonlinear and threshold adjustment that are not
otherwise available in Stata. The first subcommand, {helpb xtptcoint_urt:urt}, tests the null
of a linear unit root in every series of a panel against nonlinear mean reversion:

{p 8 12 2}
- {bf:method(uo)}: the panel KSS test of Ucar and Omay (2009), a nonlinear
Im-Pesaran-Shin test against symmetric ESTAR;{p_end}
{p 8 12 2}
- {bf:method(eo)}: the panel test of Emirmahmutoglu and Omay (2014), built on Sollis (2009),
against symmetric or asymmetric ESTAR, with a test of symmetry.{p_end}

{pstd}
Both use the sieve bootstrap of Chang (2004) for inference under cross-section dependence, and
the sequential panel selection method of Chortareas and Kapetanios (2009) to tell which units
are stationary. Results are shown in journal-style tables and in the graphs of
{helpb xtptcointplot}.

{pstd}
{helpb xtptcoint_test:test} tests for cointegration around unit-specific smooth breaks
(Omay and Iren 2021, Appendix B), or with ESTAR adjustment towards the long-run relation
(Omay, Hasanov and Ucar 2014). These are the {cmd:ffips} and {cmd:uo} tests applied to
first-stage residuals, with a bootstrap that re-estimates the first stage.

{pstd}
{helpb xtptcoint_ecm:ecm} models the adjustment once the variables are
cointegrated. The speed of error correction changes smoothly with the past misalignment (or
another transition variable) in the PSTR-ECM of B{c e'}reau, L{c o'}pez-Villavicencio and
Mignon (2010). It needs {helpb xtpstr}.

{pstd}
{helpb xtptcoint_causality:causality} treats all the variables as endogenous. It estimates
the PSTRVEC of Omay, Hasanov and Ucar (2014), in which every equation switches between two
regimes with a common logistic function, and tests Granger causality in each regime.

{pstd}
The equations behind each step, the choices left open by the papers, and the replication of
the papers' tables are in {help xtptcoint_methods}.


{marker workflow}{...}
{title:Workflow}

{phang}
1. {helpb xtset} the data. The panel must be balanced and free of gaps.

{phang}
2. Run {cmd:xtptcoint urt} {it:y}{cmd:, method(eo) reps(999) seed(}{it:#}{cmd:) spsm}.
F-bar{sub:AE} tests the unit root; t-bar{sub:as,AE} then says whether the adjustment is
symmetric; the SPSM table lists the stationary units. Use {cmd:method(uo)} for the symmetric
ESTAR test of Ucar and Omay.

{phang}
3. For cointegration: {cmd:xtptcoint test} {it:y x}{cmd:, method(estar) reps(999) seed(}{it:#}{cmd:)},
then {cmd:xtptcoint causality} {it:y x} for the adjustment and the causality in each
regime, or {cmd:xtptcoint ecm} for a single-equation PSTR-ECM.

{phang}
4. Draw the dashboard with {cmd:xtptcointplot} and single graphs with
{cmd:xtptcointplot} {it:type}.


{marker example}{...}
{title:Example}

{phang2}{cmd:. net get xtptcoint}{p_end}
{phang2}{cmd:. do xtptcoint_example.do}{p_end}

{pstd}
See {help xtptcoint_urt##examples:xtptcoint urt} for the individual commands.


{marker files}{...}
{title:Files}

{p2colset 5 32 34 2}{...}
{p2col:{cmd:xtptcoint.ado}}subcommand dispatcher{p_end}
{p2col:{cmd:xtptcoint_urt.ado}}panel unit-root tests{p_end}
{p2col:{cmd:xtptcoint_engine.ado}}Mata engine (statistics, moments, bootstrap){p_end}
{p2col:{cmd:xtptcoint_urtbc.ado}}panel TAR tests, {cmd:method(bc)}{p_end}
{p2col:{cmd:xtptcoint_tarengine.ado}}Mata engine of {cmd:method(bc)} (grid-FGLS, bootstrap){p_end}
{p2col:{cmd:xtptcointplot.ado}}graph command{p_end}
{p2col:{cmd:_xtptcointplot_run.ado}}graph driver ({cmd:uo}, {cmd:eo}){p_end}
{p2col:{cmd:_xtptcointplot_bc.ado}}graph driver ({cmd:bc}){p_end}
{p2col:{cmd:xtptcoint_urtnc.ado}}nonlinear CADF test, {cmd:method(ncips)}{p_end}
{p2col:{cmd:xtptcoint_ncengine.ado}}Mata engine of {cmd:method(ncips)}{p_end}
{p2col:{cmd:_xtptcointplot_nc.ado}}graph driver ({cmd:ncips}){p_end}
{p2col:{cmd:xtptcoint_urtlstt.ado}}smooth-break tests, {cmd:method(lstt|lsttestar)}{p_end}
{p2col:{cmd:xtptcoint_lsttengine.ado}}Mata engine of {cmd:method(lstt|lsttestar)} (NLS, bootstrap){p_end}
{p2col:{cmd:_xtptcointplot_ls.ado}}graph driver ({cmd:lstt}, {cmd:lsttestar}){p_end}
{p2col:{cmd:xtptcoint_urtff.ado}}Fourier test, {cmd:method(ffips)}{p_end}
{p2col:{cmd:xtptcoint_ffengine.ado}}Mata engine of {cmd:method(ffips)}{p_end}
{p2col:{cmd:_xtptcointplot_ff.ado}}graph driver ({cmd:ffips}){p_end}
{p2col:{cmd:xtptcoint_urtps.ado}}panel LSTAR test, {cmd:method(plstar)}{p_end}
{p2col:{cmd:xtptcoint_psengine.ado}}Mata engine of {cmd:method(plstar)}{p_end}
{p2col:{cmd:_xtptcointplot_ps.ado}}graph driver ({cmd:plstar}){p_end}
{p2col:{cmd:xtptcoint_urtsh.ado}}robust panel TAR test, {cmd:method(rtar)}{p_end}
{p2col:{cmd:xtptcoint_shengine.ado}}Mata engine of {cmd:method(rtar)}{p_end}
{p2col:{cmd:_xtptcointplot_sh.ado}}graph driver ({cmd:rtar}){p_end}
{p2col:{cmd:xtptcoint_urtch.ado}}nonlinear IV test, {cmd:method(nliv)}{p_end}
{p2col:{cmd:xtptcoint_chengine.ado}}Mata engine of {cmd:method(nliv)}{p_end}
{p2col:{cmd:_xtptcointplot_ch.ado}}graph driver ({cmd:nliv}){p_end}
{p2col:{cmd:xtptcoint_test.ado}}cointegration tests, {cmd:xtptcoint test}{p_end}
{p2col:{cmd:xtptcoint_ecm.ado}}PSTR error-correction model, {cmd:xtptcoint ecm}{p_end}
{p2col:{cmd:xtptcoint_ecengine.ado}}Mata engine of {cmd:ecm} (panel DOLS, adjustment speed){p_end}
{p2col:{cmd:_xtptcointplot_ecm.ado}}graph driver ({cmd:ecm}){p_end}
{p2col:{cmd:xtptcoint_causality.ado}}PSTRVEC and causality, {cmd:xtptcoint causality}{p_end}
{p2col:{cmd:xtptcoint_cvengine.ado}}Mata engine of {cmd:causality} (system GLS, linearity tests){p_end}
{p2col:{cmd:_xtptcointplot_cv.ado}}graph driver ({cmd:causality}){p_end}
{p2col:{cmd:xtptcoint_csardl.ado}}threshold tests, {cmd:xtptcoint csardl}{p_end}
{p2col:{cmd:xtptcoint_csengine.ado}}Mata engine of {cmd:csardl} (filtered pooled estimator, bootstrap){p_end}
{p2col:{cmd:_xtptcointplot_cs.ado}}graph driver ({cmd:csardl}){p_end}
{p2col:{cmd:xtptcoint_estat.ado}}{cmd:estat regimes}, {cmd:asymmetry}, {cmd:halflife}{p_end}
{p2col:{cmd:xtptcoint_example.do}}worked example (ancillary, {cmd:net get xtptcoint}){p_end}
{p2colreset}{...}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}

{pstd}
Please cite the papers whose methods you use (see {help xtptcoint_urt##references:references})
and this package.
{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}
Overview and theory: {bf:xtptcoint (overview)}, {help xtptcointplot:xtptcointplot (graphs)}, {help xtptcoint_methods:xtptcoint methods}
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
