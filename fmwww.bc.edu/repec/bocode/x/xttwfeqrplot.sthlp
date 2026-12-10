{smcl}
{* *! version 1.0.0  01dec2026}{...}
{vieweralsosee "xttwfeqr" "help xttwfeqr"}{...}
{vieweralsosee "xttwfeqr methods" "help xttwfeqr_methods"}{...}
{viewerjumpto "Syntax" "xttwfeqrplot##syntax"}{...}
{viewerjumpto "Description" "xttwfeqrplot##description"}{...}
{viewerjumpto "Plot types" "xttwfeqrplot##types"}{...}
{viewerjumpto "Options" "xttwfeqrplot##options"}{...}
{viewerjumpto "Examples" "xttwfeqrplot##examples"}{...}
{viewerjumpto "Author" "xttwfeqrplot##author"}{...}
{title:Title}

{p2colset 5 21 23 2}{...}
{p2col:{bf:xttwfeqrplot} {hline 2}}Journal-style graphs after {helpb xttwfeqr}{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 20 2}
{cmd:xttwfeqrplot} [{it:types}] [{cmd:,} {it:options}]

{pstd}
where {it:types} is one or more of {cmd:coef}, {cmd:bias}, {cmd:compare}, {cmd:spj},
{cmd:effects}, {cmd:density} and {cmd:all} (the default).

{synoptset 22}{...}
{synopthdr}
{synoptline}
{synopt:{opt q:uantile(#)}}quantile level used by the single-tau plots; default: the level
closest to 0.5{p_end}
{synopt:{opt var:iables(names)}}regressors to plot; default all{p_end}
{synopt:{opt l:evel(#)}}confidence level of the bands; default {cmd:95}{p_end}
{synopt:{opt name(stub)}}graph names {it:stub}{cmd:_}{it:type}; default {cmd:xtq}{p_end}
{synopt:{opt exp:ort(filestub)}}export every graph to {it:filestub}{cmd:_}{it:type}{cmd:.png}{p_end}
{synopt:{opt wid:th(#)}}width in pixels of exported PNG files; default {cmd:2000}{p_end}
{synopt:{opt sch:eme(name)}}graph scheme; default {cmd:s2color}{p_end}
{synopt:{opt nodraw}}build the graphs in memory without drawing them{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xttwfeqrplot} draws the graphs that accompany two-way fixed-effects quantile regression
(Chiang, Galvao, Wei and Wu 2026) from the results left in {cmd:e()} by {helpb xttwfeqr}.  All
graphs use a white background, light grids and a fixed colour code: FE in grey, the analytic
bias correction (ABC) in navy, the split-panel jackknife (SPJ) in cranberry.  Each type is
stored as a named graph ({cmd:xtq_coef}, {cmd:xtq_bias}, ...) that can be redisplayed with
{helpb graph display}, combined, or exported.  {cmd:xttwfeqr, graph} calls
{cmd:xttwfeqrplot all}.


{marker types}{...}
{title:Plot types}

{phang}
{cmd:coef} {hline 1} the coefficient process: FE, ABC and SPJ plotted against tau, with the
ABC confidence band (shaded) and the SPJ band (dashed).  One panel per regressor.  Needs at
least two quantile levels; with one level the {cmd:compare} plot is shown.

{phang}
{cmd:bias} {hline 1} the incidental-parameter bias of Theorem 1 at each tau: bars for B-hat/T
(individual effects) and D-hat/N (time effects), the total B-hat/T + D-hat/N (diamonds) and the
identical-individuals prediction D-hat(1/T+1/N) (hollow circles).  The gap between diamonds and
circles shows how much individual heterogeneity changes the bias (Section 3).

{phang}
{cmd:compare} {hline 1} FE, ABC and SPJ with their confidence intervals at one quantile; the
dotted line marks FE.

{phang}
{cmd:spj} {hline 1} the anatomy of the split-panel jackknife of eq. (19): the slopes of the two
time halves, their size-weighted average bbar(T), the average over the random individual halves
bbar(N), the full-panel FE and the jackknife SPJ = 3FE - bbar(T) - bbar(N) with its interval.

{phang}
{cmd:effects} {hline 1} the fitted time effects gamma_t over the time variable (normalised to
sum to zero, eq. 2) and the sorted individual effects alpha_i (caterpillar plot).

{phang}
{cmd:density} {hline 1} the distribution of the densities at the quantile a_i (eq. 12) across
individuals, with the pooled a-bar, and a_i against the nearest-neighbour bandwidths h_i of
Section 4.1.  Dispersion of a_i is what makes the two bias coefficients differ.

{phang}
{cmd:all} {hline 1} every plot above plus a dashboard {it:stub}{cmd:_dashboard} combining, for the
first regressor, the coefficient process (or comparison), bias, jackknife anatomy, time effects
and densities.


{marker options}{...}
{title:Options}

{phang}
{opt quantile(#)} chooses the level for {cmd:compare}, {cmd:spj}, {cmd:effects} and
{cmd:density}; values >= 1 are percentages.  The closest estimated level is used.

{phang}
{opt variables(names)} restricts the per-regressor plots to the listed regressors.

{phang}
{opt export(filestub)} writes each graph to a PNG file named {it:filestub}{cmd:_coef.png},
{it:filestub}{cmd:_bias.png}, ..., {it:filestub}{cmd:_dashboard.png}.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xttwfeqr y x z, quantile(10 25 50 75 90) seed(7) nolog}{p_end}
{phang2}{cmd:. xttwfeqrplot}{p_end}
{phang2}{cmd:. xttwfeqrplot coef bias, variables(x)}{p_end}
{phang2}{cmd:. xttwfeqrplot spj effects, quantile(25)}{p_end}
{phang2}{cmd:. xttwfeqrplot all, export(results/fig) width(2400)}{p_end}
{phang2}{cmd:. graph display xtq_dashboard}{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":https://github.com/merwanroudane}
{p_end}
