{smcl}
{* *! version 0.2.0  02dec2026}{...}
{vieweralsosee "[R] inequality" "help inequality"}{...}
{viewerjumpto "Syntax" "ifc##syntax"}{...}
{viewerjumpto "Description" "ifc##description"}{...}
{viewerjumpto "Options" "ifc##options"}{...}
{viewerjumpto "Remarks" "ifc##remarks"}{...}
{viewerjumpto "Examples" "ifc##examples"}{...}
{viewerjumpto "Stored results" "ifc##results"}{...}
{viewerjumpto "References" "ifc##references"}{...}
{title:Title}

{phang}
{bf:ifc} {hline 2} Income-factor concentration (IFC) index of compositional inequality


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:ifc}
{it:varname1} {it:varname2}
{ifin}
{weight}
[{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Main}
{synopt:{opt r:ank(varname)}}rank observations by {it:varname} instead of
total income; computes the pseudo-IFC index{p_end}
{synopt:{opt neg:ative(policy)}}treatment of negative values: {cmd:drop}
(the default), {cmd:zero}, or {cmd:error}{p_end}

{syntab:Curves and graph}
{synopt:{opt cur:ves(framename)}}save the curves in a new frame{p_end}
{synopt:{opt replace}}allow {cmd:curves()} to replace an existing frame{p_end}
{synopt:{opt gr:aph}}plot the concentration, zero-concentration, and
maximum-concentration curves of {it:varname1}{p_end}
{synopt:{it:twoway_options}}any options documented in
{manhelpi twoway_options G-3}, allowed with {cmd:graph}{p_end}
{synoptline}
{p 4 6 2}
{cmd:aweight}s, {cmd:fweight}s, {cmd:iweight}s, and {cmd:pweight}s are
allowed; see {help weight}.{p_end}
{p 4 6 2}
{cmd:by} is allowed (but not with {cmd:curves()} or {cmd:graph}); see
{help prefix}.{p_end}
{p 4 6 2}
{cmd:ifc} requires Stata 16 or later.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:ifc} computes the income-factor concentration (IFC) index of
Ranaldi (2022). Total income is the sum of two nonnegative components,
{it:varname1} and {it:varname2} (for example, capital and labor income).
The index measures how unevenly the composition of income is distributed
across the income distribution: it compares the concentration curve of
{it:varname1} with the curve it would have if every person had the same
composition of income (the zero-concentration curve) and with the curve it
would have if the poorest people earned only one factor and the richest only
the other (the maximum-concentration curve).

{pstd}
The index lies between -1 and 1. It is positive when {it:varname1} is
concentrated at the top of the ranking and negative when it is concentrated
at the bottom; it equals 1 when the bottom of the distribution earns only
{it:varname2} and the top only {it:varname1}. Exchanging {it:varname1} and
{it:varname2} changes the sign of the index but not its absolute value.

{pstd}
{cmd:ifc} also reports the Gini coefficient of total income and the areas
under the concentration curves of the two factors.


{marker options}{...}
{title:Options}

{phang}
{opt rank(varname)} ranks observations by {it:varname} instead of by total
income {it:varname1} + {it:varname2}. The result is the pseudo-IFC index,
for example, the composition of disposable income across the distribution of
market income or of wealth. The reported Gini coefficient is then the
concentration coefficient of total income with respect to {it:varname}.

{phang}
{opt negative(policy)} specifies how observations with a negative value of
{it:varname1} or {it:varname2} are handled. The index is defined for
nonnegative components only. {cmd:negative(drop)}, the default, excludes
these observations. {cmd:negative(zero)} keeps them and sets the negative
component to zero. {cmd:negative(error)} stops with an error. In all cases
{cmd:ifc} reports the number of affected observations and their share of the
weighted population.

{phang}
{opt curves(framename)} saves the curves in a new frame with variables
{cmd:p} (cumulative population share), {cmd:L_total}, {cmd:L_1}, {cmd:L_2}
(concentration curves of total income and of each factor, as shares of total
income), {cmd:L_zero}, and {cmd:L_max} (zero- and maximum-concentration
curves of {it:varname1}). The frame holds one point per distinct ranking
value plus the origin and the kink of the maximum-concentration curve.

{phang}
{opt replace} allows {cmd:curves()} to overwrite an existing frame.

{phang}
{opt graph} plots the concentration, zero-concentration, and
maximum-concentration curves of {it:varname1}. {it:twoway_options} such as
{cmd:title()} and {cmd:name()} may be added.


{marker remarks}{...}
{title:Remarks}

{pstd}
The curves are computed on the weighted population axis: each observation
occupies a share of the horizontal axis equal to its share of the sum of
weights, and the areas are integrated by the trapezoid rule. Observations
with the same ranking value are treated as one block, so the results do not
depend on the sort order of the data. The kink of the maximum-concentration
curve is located exactly. Units with zero total income are kept; they do not
affect the IFC index but they do affect the Gini coefficient.

{pstd}
{cmd:ifc} stores its results in {cmd:r()}, so it can be used with
{helpb bootstrap} and {helpb statsby}. Because {cmd:bootstrap} does not accept
weights, put a weighted call to {cmd:ifc} inside a small program; see the
examples.


{marker examples}{...}
{title:Examples}

{pstd}Setup (synthetic data){p_end}
{phang2}{cmd:. use ifc_example}{p_end}

{pstd}IFC index of capital income, with sampling weights{p_end}
{phang2}{cmd:. ifc capinc labinc [pw = weight] if country == 1}{p_end}

{pstd}By country{p_end}
{phang2}{cmd:. by country, sort: ifc capinc labinc [pw = weight]}{p_end}

{pstd}Set negative components to zero instead of dropping them{p_end}
{phang2}{cmd:. ifc capinc labinc [pw = weight], negative(zero)}{p_end}

{pstd}Pseudo-IFC index: ranking by wealth{p_end}
{phang2}{cmd:. ifc capinc labinc [pw = weight] if country == 1, rank(wealth)}{p_end}

{pstd}Graph and saved curves{p_end}
{phang2}{cmd:. ifc capinc labinc [pw = weight] if country == 1, graph}{p_end}
{phang2}{cmd:. ifc capinc labinc [pw = weight] if country == 1, curves(cl) replace}{p_end}
{phang2}{cmd:. frame cl: list in 1/5}{p_end}

{pstd}Bootstrap confidence interval with sampling weights{p_end}
{phang2}{cmd:. program define myifc, rclass}{p_end}
{phang2}{cmd:  1.     ifc capinc labinc [pw = weight] if country == 1}{p_end}
{phang2}{cmd:  2.     return scalar ifc = r(ifc)}{p_end}
{phang2}{cmd:  3. end}{p_end}
{phang2}{cmd:. bootstrap ifc = r(ifc), reps(500) strata(stratum) seed(1): myifc}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:ifc} stores the following in {cmd:r()}:

{synoptset 15 tabbed}{...}
{p2col 5 15 19 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of observations used{p_end}
{synopt:{cmd:r(sum_w)}}sum of weights{p_end}
{synopt:{cmd:r(N_rank)}}number of distinct ranking values{p_end}
{synopt:{cmd:r(N_neg)}}number of observations with a negative component{p_end}
{synopt:{cmd:r(negshare)}}their share of the weighted population{p_end}
{synopt:{cmd:r(share1)}}share of {it:varname1} in total income{p_end}
{synopt:{cmd:r(ifc)}}IFC index{p_end}
{synopt:{cmd:r(gini)}}Gini coefficient of total income (concentration
coefficient with {cmd:rank()}){p_end}
{synopt:{cmd:r(mu1)}}area under the concentration curve of {it:varname1}{p_end}
{synopt:{cmd:r(mu2)}}area under the concentration curve of {it:varname2}{p_end}
{synopt:{cmd:r(A)}}area between the zero-concentration and concentration curves{p_end}
{synopt:{cmd:r(B)}}area between the zero- and maximum-concentration curves{p_end}
{synopt:{cmd:r(top)}}1 if {it:varname1} lies mainly at the top, 0 otherwise{p_end}

{synoptset 15 tabbed}{...}
{p2col 5 15 19 2: Macros}{p_end}
{synopt:{cmd:r(var1)}}{it:varname1}{p_end}
{synopt:{cmd:r(var2)}}{it:varname2}{p_end}
{synopt:{cmd:r(rank)}}ranking variable, if specified{p_end}
{synopt:{cmd:r(negative)}}negative-values policy{p_end}
{synopt:{cmd:r(wtype)}}weight type{p_end}
{synopt:{cmd:r(wexp)}}weight expression{p_end}
{synopt:{cmd:r(curves)}}name of the frame holding the curves{p_end}


{marker references}{...}
{title:References}

{phang}
Ranaldi, M. 2022. Income composition inequality.
{it:Review of Income and Wealth} 68: 139-160.

{phang}
Ranaldi, M. 2026. ifc: Measuring compositional inequality in Stata.
SSRN working paper 7777904, under review at the {it:Stata Journal}.
{browse "https://papers.ssrn.com/sol3/papers.cfm?abstract_id=7777904"}


{title:Author}

{pstd}
Marco Ranaldi{break}
University College London{break}
London, UK{break}
m.ranaldi@ucl.ac.uk
