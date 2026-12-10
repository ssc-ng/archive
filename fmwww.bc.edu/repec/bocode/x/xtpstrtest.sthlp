{smcl}
{* *! version 1.1.0  02dec2026}{...}
{vieweralsosee "xtpstr" "help xtpstr"}{...}
{vieweralsosee "xtpstr postestimation" "help xtpstr_postestimation"}{...}
{vieweralsosee "xtpstr methods" "help xtpstr_methods"}{...}
{viewerjumpto "Syntax" "xtpstrtest##syntax"}{...}
{viewerjumpto "Description" "xtpstrtest##description"}{...}
{viewerjumpto "Options" "xtpstrtest##options"}{...}
{viewerjumpto "Interpreting the output" "xtpstrtest##output"}{...}
{viewerjumpto "Examples" "xtpstrtest##examples"}{...}
{viewerjumpto "Stored results" "xtpstrtest##results"}{...}
{viewerjumpto "Author" "xtpstrtest##author"}{...}
{title:Title}

{p2colset 5 19 21 2}{...}
{p2col:{bf:xtpstrtest} {hline 2}}Homogeneity (linearity) tests and specification of the PSTR model{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtpstrtest} {depvar} {indepvars} {ifin}{cmd:,}
{opth thr:eshold(varlist)} [{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{p2coltab:* {opth thr:eshold(varlist)}}one or more candidate transition variables{p_end}
{synopt:{opth reg:ime(varlist)}}switching regressors; default: all {it:indepvars}{p_end}
{synopt:{opt maxm(#)}}highest order of the auxiliary regression, 1-3; default 3{p_end}
{synopt:{opt time:fe}}time fixed effects{p_end}
{synopt:{opt wb(#)}}wild bootstrap replications{p_end}
{synopt:{opt wcb(#)}}wild cluster bootstrap replications{p_end}
{synopt:{opt w:eights(type)}}{cmd:rademacher} (default), {cmd:mammen} or {cmd:webb}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt sel:ect(type)}}p-values used to choose q and m: {cmd:std}, {cmd:hac}, {cmd:wb}, {cmd:wcb}{p_end}
{synopt:{opt noseq:uence}}skip the sequence for m{p_end}
{synopt:{opt ej}}Escribano-Jord{c a'} choice between logistic and exponential transitions{p_end}
{synopt:{opt regint:ercept}}include a switching intercept in z{p_end}
{synopt:{opt gr:aph}}graph of the p-values by candidate and order{p_end}
{synopt:{opt exp:ort(filename)}}export the graph (.png, .pdf, .eps, .svg){p_end}
{synopt:{opt wid:th(#)}}width in pixels of an exported .png; default 3000{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtpstrtest} carries out the specification stage of the PSTR modelling cycle of
Gonz{c a'}lez, Ter{c a:}svirta, van Dijk and Yang (2017, Section 3.1).

{pstd}
The null hypothesis of homogeneity, H0: gamma = 0, leaves c and b1 unidentified. Following
Luukkonen, Saikkonen and Ter{c a:}svirta (1988), g is replaced by its Taylor expansion
around gamma = 0, which gives the auxiliary regression

{p 8 8 2}
y{sub:it} = mu{sub:i} + b0'x{sub:it} + b1*'z{sub:it}q{sub:it} + ... + bm*'z{sub:it}q{sub:it}{c 94}m + u*{sub:it},

{pstd}
and homogeneity becomes H0*: b1* = ... = bm* = 0. Four versions of the LM statistic are
reported for each candidate q and order m:

{p2colset 8 24 26 2}{...}
{p2col:{bf:LM_chi2}}LM statistic with the standard covariance (eq. 7), chi2(mk){p_end}
{p2col:{bf:LM_F}}F version, F(mk, NT - N - k_x - mk){p_end}
{p2col:{bf:HAC_chi2}}LM with the cluster-robust covariance (eq. 8){p_end}
{p2col:{bf:HAC_F}}its F version{p_end}
{p2col:{bf:p-WB, p-WCB}}wild and wild cluster bootstrap p-values of LM_chi2{p_end}
{p2col:{bf:LRT}}pseudo likelihood-ratio statistic of Colletaz and Hurlin (2006),
NT ln(SSR0/SSR1) = -NT ln(1 - LM_chi2/NT), chi2(mk); their eq. (26) as printed omits the
factor NT/2 (see {help xtpstr_methods}){p_end}
{p2colreset}{...}

{pstd}
The paper's simulations show that the standard tests over-reject under heteroskedasticity,
that the HAC F test under-rejects, and that the wild cluster bootstrap (Cameron, Gelbach
and Miller 2008) keeps the size close to the nominal level. Use {opt wcb()} for final
inference.

{pstd}
{bf:Choice of q.} The candidate with the strongest rejection (smallest p-value of the
{opt select()} version) is recommended.

{pstd}
{bf:Choice of m.} With {cmd:maxm(3)} the Ter{c a:}svirta (1994) sequence is computed:
H0_3: b3* = 0; H0_2: b2* = 0 | b3* = 0; H0_1: b1* = 0 | b2* = b3* = 0. m = 2 is chosen if
H0_2 gives the strongest rejection, otherwise m = 1.

{pstd}
{bf:Logistic or exponential (option ej).} Escribano and Jord{c a'} (1999, Section 4.2) extend the
auxiliary regression to the fourth order, y = ... + b1*'z q + b2*'z q{c 94}2 + b3*'z q{c 94}3 +
b4*'z q{c 94}4, which approximates both transition functions (test {bf:NL4}). The Taylor
expansion of a logistic function around its centre has only odd powers and that of an
exponential function only even powers. Two tests are computed in the fourth-order
regression: {bf:FL}, H0: b1* = b3* = 0, and {bf:FE}, H0: b2* = b4* = 0. If FL has the smaller
p-value the logistic form is chosen, if FE has it the exponential form. The rule assumes
that the location c is near the origin of q: for c far from 0 the odd terms of (q - c){c 94}2
are large and the rule can select the logistic form for an exponential model. Centring q
(for example at its median) before the test brings the setting closer to the one studied by
the authors; the estimated model does not depend on this shift.


{marker options}{...}
{title:Options}

{phang}
{opt wb(#)} and {opt wcb(#)} set the number of bootstrap replications. The bootstrap
generates y* = fitted values of the linear fixed-effects model + w u, with w drawn per
observation (WB) or per panel (WCB), re-estimates the linear model and recomputes LM_chi2;
the p-value is the share of bootstrap statistics at least as large as the observed one. The
test regressors do not depend on y, so each replication is fast.

{phang}
{opt select()} chooses which p-values drive the recommendation. The default is {cmd:wcb}
when {opt wcb()} is given and {cmd:hac} otherwise.

{phang}
{opt ej} adds, for each candidate, the NL4, FL and FE tests and the selected form. All the
versions (standard, HAC, WB, WCB) are computed; the choice uses the {opt select()} version.

{phang}
{opt regintercept} adds a constant to the switching regressors, so that the tests also have
power against a shift in the intercept (the terms q, q{c 94}2, ... enter on their own). Use it
when the model will be estimated with {cmd:xtpstr, regintercept}.

{phang}
{opt graph} plots -log10(p) of the LM F, the HAC F and the selected version for each
candidate and each order m, with the 5% and 1% lines.


{marker output}{...}
{title:Interpreting the output}

{pstd}
A small p-value rejects homogeneity: the coefficients of the switching regressors vary with
the candidate q. If no candidate rejects, a linear fixed-effects model is adequate. Rows
m = 2, 3 add powers of q and have more power against non-monotonic (m = 2) transitions.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. use xtpstr_hansen99, clear}{p_end}
{phang2}{cmd:. xtset cusip year}{p_end}
{phang2}{cmd:. xtpstrtest inva vala debta cfa sales, threshold(vala debta cfa sales) timefe}{p_end}
{phang2}{cmd:. xtpstrtest inva vala debta cfa sales, threshold(vala) timefe wcb(499) seed(1) graph}{p_end}
{phang2}{cmd:. xtpstrtest inva vala debta cfa sales, threshold(vala) timefe ej}{p_end}


{marker results}{...}
{title:Stored results}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N)}, {cmd:r(N_g)}}observations and groups{p_end}
{synopt:{cmd:r(selected_m)}}recommended order m{p_end}
{synopt:{cmd:r(maxm)}, {cmd:r(wb)}, {cmd:r(wcb)}}settings{p_end}
{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(selected_q)}}recommended transition variable{p_end}
{synopt:{cmd:r(select)}, {cmd:r(weights)}}settings{p_end}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(lin_}{it:q}{cmd:)}}tests for candidate {it:q}, rows m = 1..maxm; columns LM_chi2,
p, LM_F, p, HAC_chi2, p, HAC_F, p, df1, df2, p_WB, p_WCB, LRT, p_LRT{p_end}
{synopt:{cmd:r(seq_}{it:q}{cmd:)}}the same for the sequence tests{p_end}
{synopt:{cmd:r(ej_}{it:q}{cmd:)}}with {opt ej}: rows NL4, FL, FE, same columns{p_end}
{synopt:{cmd:r(summary)}}one row per candidate; the last column {cmd:ej_form} is 1 (logistic)
or 2 (exponential) with {opt ej}{p_end}


{marker references}{...}
{title:References}

{phang}
Colletaz, G. and C. Hurlin. 2006. Threshold effects in the public capital productivity: an
international panel smooth transition approach. Working paper, LEO, University of Orl{c e'}ans;
HAL halshs-00008056.

{phang}
Escribano, A. and O. Jord{c a'}. 1999. Improved testing and specification of smooth transition
regression models. In {it:Nonlinear Time Series Analysis of Economic and Financial Data}, ed.
P. Rothman, 289-319. Boston: Kluwer.
{browse "https://doi.org/10.1007/978-1-4615-5129-4_14":doi:10.1007/978-1-4615-5129-4_14}

{phang}
Gonz{c a'}lez, A., T. Ter{c a:}svirta, D. van Dijk and Y. Yang. 2017. Panel smooth transition
regression models. CREATES Research Paper 2017-36.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}
