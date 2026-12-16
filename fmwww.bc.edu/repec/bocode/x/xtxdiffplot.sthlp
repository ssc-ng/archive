{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtxdiff" "help xtxdiff"}{...}
{vieweralsosee "xtxdiff methods" "help xtxdiff_methods"}{...}
{vieweralsosee "xtxdiffselect" "help xtxdiffselect"}{...}
{vieweralsosee "xdiffar" "help xdiffar"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[G-2] graph twoway" "help twoway"}{...}
{vieweralsosee "[G-2] graph export" "help graph export"}{...}
{viewerjumpto "Syntax" "xtxdiffplot##syntax"}{...}
{viewerjumpto "Description" "xtxdiffplot##description"}{...}
{viewerjumpto "Plot types" "xtxdiffplot##types"}{...}
{viewerjumpto "Options" "xtxdiffplot##options"}{...}
{viewerjumpto "Examples" "xtxdiffplot##examples"}{...}
{viewerjumpto "Author" "xtxdiffplot##author"}{...}
{viewerjumpto "Also see" "xtxdiffplot##alsosee"}{...}
{title:Title}

{phang}
{bf:xtxdiffplot} {hline 2} Graphs for X-differencing estimates, gap-by-gap decompositions and lag-order
selection

{pstd}{it:Pages:} {help xtxdiff} {c |} {help xtxdiff_methods:methods} {c |} {help xtxdiffselect}
{c |} {help xdiffar} {c |} {bf:xtxdiffplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtxdiffplot} [{it:type}] [{cmd:,} {opt name(name)} {opt exp:ort(filename)} {opt l:evel(#)} {opt nodraw}]

{pstd}
{it:type} is {cmd:coef} (default), {cmd:lags}, {cmd:select} or {cmd:all}.


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtxdiffplot} draws the results left in memory by {helpb xtxdiff}, {helpb xdiffar} and
{helpb xtxdiffselect}. Each plot is a named graph, so it can be re-displayed, combined or exported.


{marker types}{...}
{title:Plot types}

{phang}
{cmd:coef} (after {cmd:xtxdiff}) shows each coefficient with its confidence interval: the AR coefficients
rho_1, ..., rho_p, or beta and rho after the two-step estimator. A dashed line marks 0 and, for the pure AR,
a dotted line marks 1 when the interval reaches it.

{phang}
{cmd:lags} (after {cmd:xtxdiff} without regressors) decomposes the PFAE by X-difference gap t - s. Bars give
the share of each gap in the PFAE weight (its share of the stacked cross-product matrix, eq. 16) and the
connected line the estimate of rho_1 obtained from that gap alone; the dashed line is the PFAE. The PFAE is
the weighted average of the gap estimates; gaps with little weight contribute little noise.

{phang}
{cmd:lags} (after {cmd:xdiffar}) shows the single-lag estimate rho_l (eq. 9) for every lag difference l with
its normal interval (eq. 10), the weight of each l in the FAE (right axis), and the chosen aggregate
estimate. For the PAE and the single-lag estimator a dotted vertical line marks L or l.

{phang}
{cmd:select} (after {cmd:xtxdiffselect}) has two panels: the information criteria IC0, IC1, IC2 (and the
2010 working-paper BIC) by lag order, each minus its minimum so the chosen order sits at zero; and the
absolute robust t statistic of the last lag of each AR(k) with the GS critical value.

{phang}
{cmd:all} combines every plot that applies to the results in memory into one dashboard.


{marker options}{...}
{title:Options}

{phang}
{opt name(name)} names the graph; the default is {cmd:xtxdiff_}{it:type}.

{phang}
{opt export(filename)} also writes the graph to a file; the format follows the extension
(.png, .pdf, .svg, .eps, ...).

{phang}
{opt level(#)} sets the level of the intervals in {cmd:coef} and {cmd:lags}; default {cmd:level(95)}.

{phang}
{opt nodraw} builds the graph without displaying it.


{marker examples}{...}
{title:Examples}

{pstd}After the examples in {help xtxdiff##examples:xtxdiff}{p_end}
{phang2}{cmd:. xtxdiffselect y, kmax(4)}{p_end}
{phang2}{cmd:. xtxdiff y, lags(2)}{p_end}
{phang2}{cmd:. xtxdiffplot coef}{p_end}
{phang2}{cmd:. xtxdiffplot lags, export(gaps.png)}{p_end}
{phang2}{cmd:. xtxdiffplot select}{p_end}
{phang2}{cmd:. xtxdiffplot all, name(dash)}{p_end}

{pstd}After {cmd:xdiffar}{p_end}
{phang2}{cmd:. xdiffar y if id == 1, estimator(pae)}{p_end}
{phang2}{cmd:. xtxdiffplot lags}{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtxdiff}, {help xtxdiff_methods:xtxdiff methods}, {helpb xtxdiffselect}, {helpb xdiffar}{p_end}
{psee}
{manhelp twoway G-2:graph twoway}, {manhelp graph_export G-2:graph export}{p_end}
