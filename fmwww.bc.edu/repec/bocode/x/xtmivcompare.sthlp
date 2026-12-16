{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtmiv" "help xtmiv"}{...}
{vieweralsosee "xtmiv methods" "help xtmiv_methods"}{...}
{vieweralsosee "xtfdls" "help xtfdls"}{...}
{vieweralsosee "xtpvarqml" "help xtpvarqml"}{...}
{vieweralsosee "xtmivplot" "help xtmivplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtdpd" "help xtdpd"}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{viewerjumpto "Syntax" "xtmivcompare##syntax"}{...}
{viewerjumpto "Description" "xtmivcompare##description"}{...}
{viewerjumpto "Options" "xtmivcompare##options"}{...}
{viewerjumpto "Interpreting the output" "xtmivcompare##output"}{...}
{viewerjumpto "Stored results" "xtmivcompare##results"}{...}
{viewerjumpto "Examples" "xtmivcompare##examples"}{...}
{viewerjumpto "References" "xtmivcompare##references"}{...}
{viewerjumpto "Author" "xtmivcompare##author"}{...}
{viewerjumpto "Also see" "xtmivcompare##alsosee"}{...}
{title:Title}

{phang}
{bf:xtmivcompare} {hline 2} MIV-m next to the other dynamic panel estimators on the same data

{pstd}{it:Pages:} {help xtmiv} {c |} {help xtmiv_methods:methods} {c |} {help xtfdls} {c |} {help xtpvarqml}
{c |} {bf:xtmivcompare} {c |} {help xtmivplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtmivcompare} {depvar} [{it:regressors}] {ifin} [{cmd:,} {it:options}]

{pstd}
{it:depvar} and {it:regressors} are written as for {helpb xtmiv}.

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt l:ags(#)}}autoregressive order of {it:depvar}; default {cmd:1}{p_end}
{synopt:{opt set:s(numlist)}}the MIV-m versions to report; default {cmd:1 2 3}{p_end}
{synopt:{opt vce(vcetype)}}variance of MIV and IV: {cmd:robust} (default), {cmd:conventional} or
{cmd:bootstrap}{p_end}
{synopt:{opt r:eps(#)}}bootstrap replications; default {cmd:199}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt tdem:ean}}remove common time effects in every estimator{p_end}
{synopt:{opt nogmm}}skip the GMM estimators{p_end}
{synopt:{opt gr:aph}}draw the comparison ({helpb xtmivplot} {cmd:compare}){p_end}
{synopt:{opt coef(name)}}coefficient shown in the graph; default the first{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt exp:ort(filename)}}export the graph{p_end}
{synopt:{opt l:evel(#)}}confidence level of the graph; default {cmd:level(95)}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtmivcompare} fits, on the same sample, the estimators that Mehic & Nordstr{c o:}m (2026) compare
in their simulations and applications, and puts them in one table:

{p2colset 5 22 24 2}{...}
{p2col:{bf:MIV-m}}{helpb xtmiv}, one row per value in {opt sets()}{p_end}
{p2col:{bf:IV}}{helpb xtmiv} {cmd:estimator(iv)}, eq. (21){p_end}
{p2col:{bf:AH-L, AH-D}}Anderson-Hsiao with level and difference instruments (AR(1) only){p_end}
{p2col:{bf:FDLS}}{helpb xtfdls}, Han & Phillips (2010) (AR(1) only){p_end}
{p2col:{bf:FE-QML}}{helpb xtpvarqml}, Binder, Hsiao & Pesaran (2005) (AR(1) only){p_end}
{p2col:{bf:LSDV}}{helpb xtreg}{cmd:, fe}, clustered by unit{p_end}
{p2col:{bf:HK}}Hahn & Kuersteiner (2002) corrected LSDV, ((T+1)/T) rho_LSDV + 1/T (AR(1) only){p_end}
{p2col:{bf:AB-GMM, BB-GMM}}{helpb xtdpd}, difference and system GMM, two-step, robust{p_end}
{p2col:{bf:AB-coll, BB-coll}}{cmd:xtabond2} with collapsed instruments, if installed (Roodman 2009){p_end}
{p2colreset}{...}

{pstd}
The GMM estimators use every available lag from 2 on, for {it:depvar} and for the base variables of
the other regressors. The paper's Figure 1 shows how much GMM estimates move with these choices;
MIV has no such tuning beyond m.


{marker options}{...}
{title:Options}

{phang}
{opt lags(#)}, {opt tdemean} and the {it:regressors} are passed to every estimator.

{phang}
{opt sets(numlist)} lists the m values; each gives one MIV-m row.

{phang}
{opt vce()} applies to the MIV and IV rows. The other rows use the robust (unit-clustered) variance
of their own command. {opt reps()} and {opt seed()} apply when {cmd:vce(bootstrap)} is chosen.

{phang}
{opt nogmm} skips the four GMM rows, which are the slowest.

{phang}
{opt graph}, {opt coef()}, {opt name()}, {opt export()} and {opt level()} control the graph; see
{helpb xtmivplot}.


{marker output}{...}
{title:Interpreting the output}

{pstd}
Each row gives the estimate and, in parentheses, its standard error. A dot means the estimator is not
defined for this model or failed on these data. In the AR(1), LSDV is biased downward by about
(1 + rho)/T; the other rows should agree up to sampling error when the model is right. A GMM estimate
far from the MIV, FDLS and FE-QML rows usually signals weak instruments.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtmivcompare} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(level)}}confidence level{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(estimators)}}row names{p_end}
{synopt:{cmd:r(coefs)}}coefficient names{p_end}
{synopt:{cmd:r(depvar)}}dependent variable{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(table)}}one row per estimator; columns b:{it:name} and se:{it:name} for each coefficient{p_end}

{pstd}
The table is also kept in the matrix {cmd:_xtmivcmp}, which {helpb xtmivplot} {cmd:compare} reads. The
{cmd:e()} results in memory before the call are restored.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. webuse abdata, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. xtmivcompare n}{p_end}
{phang2}{cmd:. xtmivcompare n L.w L.k, sets(1 3) graph coef(L.w)}{p_end}
{phang2}{cmd:. xtmivcompare n, tdemean nogmm}{p_end}


{marker references}{...}
{title:References}

{phang}
Mehic, A. and Nordstr{c o:}m, M. 2026. A new IV estimator of a panel VAR(p) model.
IFN Working Paper No. 1555, Research Institute of Industrial Economics, Stockholm.
{browse "https://doi.org/10.2139/ssrn.6553198":doi:10.2139/ssrn.6553198}.{p_end}

{phang}
Arellano, M. and Bond, S. 1991. Some tests of specification for panel data: Monte Carlo evidence
and an application to employment equations. {it:Review of Economic Studies} 58: 277-297.
{browse "https://doi.org/10.2307/2297968":doi:10.2307/2297968}.{p_end}

{phang}
Blundell, R. and Bond, S. 1998. Initial conditions and moment restrictions in dynamic panel data
models. {it:Journal of Econometrics} 87: 115-143.
{browse "https://doi.org/10.1016/S0304-4076(98)00009-8":doi:10.1016/S0304-4076(98)00009-8}.{p_end}

{phang}
Hahn, J. and Kuersteiner, G. 2002. Asymptotically unbiased inference for a dynamic panel model with
fixed effects when both n and T are large. {it:Econometrica} 70: 1639-1657.
{browse "https://doi.org/10.1111/1468-0262.00344":doi:10.1111/1468-0262.00344}.{p_end}

{phang}
Roodman, D. 2009. How to do xtabond2: An introduction to difference and system GMM in Stata.
{it:Stata Journal} 9: 86-136.
{browse "https://doi.org/10.1177/1536867X0900900106":doi:10.1177/1536867X0900900106}.{p_end}

{pstd}
The references for MIV, Anderson-Hsiao, FDLS and FE-QML are on the pages of {helpb xtmiv},
{helpb xtfdls} and {helpb xtpvarqml}.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtmiv}, {help xtmiv_methods:xtmiv methods}, {helpb xtfdls}, {helpb xtpvarqml},
{helpb xtmivplot}{p_end}
{psee}
{manhelp xtdpd XT}, {manhelp xtreg XT}{p_end}
