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
{vieweralsosee "xtptcoint methods" "help xtptcoint_methods"}{...}
{viewerjumpto "Syntax" "xtptcointplot##syntax"}{...}
{viewerjumpto "Description" "xtptcointplot##description"}{...}
{viewerjumpto "Graph types" "xtptcointplot##types"}{...}
{viewerjumpto "Options" "xtptcointplot##options"}{...}
{viewerjumpto "Examples" "xtptcointplot##examples"}{...}
{viewerjumpto "Author" "xtptcointplot##author"}{...}
{viewerjumpto "Also see" "xtptcointplot##alsosee"}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{bf:xtptcointplot} {hline 2}}Graphs after {cmd:xtptcoint urt} and {cmd:xtptcoint ecm}{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptcoint:overview} {c |} {help xtptcoint_urt:urt} {c |} {help xtptcoint_test:test} {c |} {help xtptcoint_ecm:ecm} {c |} {help xtptcoint_causality:causality} {c |} {help xtptcoint_csardl:csardl} {c |} {bf:graphs} {c |} {help xtptcoint_methods:methods}{break}
{it:Unit-root methods:} {help xtptcoint_urt:uo/eo} {c |} {help xtptcoint_urtbc:bc} {c |} {help xtptcoint_urtnc:ncips} {c |} {help xtptcoint_urtlstt:lstt} {c |} {help xtptcoint_urtff:ffips} {c |} {help xtptcoint_urtps:plstar} {c |} {help xtptcoint_urtsh:rtar} {c |} {help xtptcoint_urtch:nliv}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 21 2}
{cmd:xtptcointplot} [{it:types}] [{cmd:,} {it:options}]

{p 4 4 2}
{it:types} is one or more of {cmd:dist}, {cmd:units}, {cmd:pvalues}, {cmd:transition},
{cmd:asymmetry}, {cmd:series}, {cmd:spsm} or {cmd:all} (the default). After
{cmd:method(bc)} the types are {cmd:transition}, {cmd:grid}, {cmd:units}, {cmd:dist},
{cmd:series} and {cmd:all}; see {help xtptcoint_urtbc##graphs:xtptcoint urtbc}. After
{cmd:method(ncips)} they are {cmd:units}, {cmd:compare}, {cmd:dist}, {cmd:csa}, {cmd:series}
and {cmd:all}; see {help xtptcoint_urtnc##graphs:xtptcoint urtnc}. After
{cmd:method(lstt)} or {cmd:method(lsttestar)} they are {cmd:trends}, {cmd:transition},
{cmd:units}, {cmd:params}, {cmd:dist}, {cmd:detrended} and {cmd:all}; see
{help xtptcoint_urtlstt##graphs:xtptcoint urtlstt}. After {cmd:method(ffips)} they are
{cmd:fit}, {cmd:freq}, {cmd:ssr}, {cmd:units}, {cmd:dist} and {cmd:all}; see
{help xtptcoint_urtff##graphs:xtptcoint urtff}. After {cmd:method(plstar)} they are
{cmd:series}, {cmd:units}, {cmd:compare}, {cmd:linearity}, {cmd:dist} and {cmd:all}; see
{help xtptcoint_urtps##graphs:xtptcoint urtps}. After {cmd:method(rtar)} they are
{cmd:series}, {cmd:units}, {cmd:asym}, {cmd:huber}, {cmd:dist} and {cmd:all}; see
{help xtptcoint_urtsh##graphs:xtptcoint urtsh}. After {cmd:method(nliv)} they are
{cmd:series}, {cmd:igf}, {cmd:ci}, {cmd:units}, {cmd:compare}, {cmd:dist} and {cmd:all}; see
{help xtptcoint_urtch##graphs:xtptcoint urtch}. After {cmd:xtptcoint test} they are those
of {cmd:method(ffips)}, drawn for the first-stage residuals; after
{cmd:xtptcoint test, method(estar)} they are {cmd:series} (the residuals), {cmd:units},
{cmd:transition}, {cmd:dist} and {cmd:all}; see {help xtptcoint_test##estar:xtptcoint test}.
After {cmd:xtptcoint ecm} they are
{cmd:misalign}, {cmd:gtime}, {cmd:transition}, {cmd:speed}, {cmd:decay} and {cmd:all}; see
{help xtptcoint_ecm##graphs:xtptcoint ecm}. After {cmd:xtptcoint causality} they are
{cmd:transition}, {cmd:gtime}, {cmd:coef}, {cmd:causality}, {cmd:linearity} and {cmd:all}; see
{help xtptcoint_causality##graphs:xtptcoint causality}. After {cmd:xtptcoint csardl} they are
{cmd:profile}, {cmd:dist}, {cmd:regime}, {cmd:lr} and {cmd:all}; see
{help xtptcoint_csardl##graphs:xtptcoint csardl}.

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt name(name)}}graph name; for {cmd:all}, the name of the combined graph{p_end}
{synopt:{opt exp:ort(filename)}}export; the format follows the extension ({cmd:.png},
{cmd:.tif}, {cmd:.pdf}, {cmd:.eps}, {cmd:.svg}){p_end}
{synopt:{opt wid:th(#)}}width in pixels of {cmd:.png} and {cmd:.tif} exports; default 3000{p_end}
{synopt:{opt nodraw}}build the graphs without displaying them{p_end}
{synopt:{opt byunit}}({cmd:transition}) one panel per unit{p_end}
{synopt:{opt lev:el(#)}}({cmd:spsm}) stopping level drawn, in percent; default: the level used
by the test. After {cmd:causality}: confidence level of the {cmd:coef} graph{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptcointplot} draws publication-quality graphs of the last {helpb xtptcoint urt}
results. It reads a copy of those results kept by the test, so it works even after other
commands have replaced {cmd:r()}, and it leaves {cmd:r()} unchanged. The same graphs are
produced by the {opt graph} and {opt plot()} options of {cmd:xtptcoint urt}.

{pstd}
With several {it:types}, one graph is drawn per type, named {cmd:xtptcoint_}{it:type} unless
{opt name()} is given. {cmd:all} combines the main graphs into a single dashboard.


{marker types}{...}
{title:Graph types}

{phang}
{cmd:dist} shows the sieve-bootstrap distribution of the panel statistic (histogram and
kernel density), with the observed value (solid line) and the 5% bootstrap critical value
(dashed). For {cmd:uo} a second panel shows Z-bar{sub:NL}; for {cmd:eo} it shows
t-bar{sub:as,AE} against its distribution under the symmetric ESTAR null, with the 2.5% and
97.5% quantiles. Requires the bootstrap.

{phang}
{cmd:units} is a dot plot of the individual statistics (t{sub:i,NL} or F{sub:i,AE}), sorted,
against the 5% critical value of the individual test (KSS 2003 or Sollis 2009). Filled markers
are units whose bootstrap p-value is at most 0.05.

{phang}
{cmd:pvalues} shows the individual bootstrap p-values, sorted, with reference lines at
0.05 and 0.10. Requires the bootstrap.

{phang}
{cmd:transition} draws, for each unit, the estimated speed of adjustment as a function of the
lagged deviation from equilibrium: phi(y) = rho(1 - exp(-gamma y{c 94}2)) for {cmd:uo} (ESTAR,
UO eq. 2), and the asymmetric version of EO eq. (2.1) for {cmd:eo}. phi = 0 is the unit-root
regime; more negative values mean faster reversion. The curves are drawn over the 5th to 95th
percentiles of each series. They come from a descriptive nonlinear least-squares fit by unit,
as in Sollis (2009, Sec. 5); the tests themselves do not need them. {opt byunit} gives one
panel per unit.

{phang}
{cmd:asymmetry} ({cmd:eo} only) plots phi1{sub:i} (y{c 94}3 term) against phi2{sub:i}
(y{c 94}4 term) from the auxiliary regression. The sign of phi2 gives the side of equilibrium
where adjustment is faster: above zero, faster above; below zero, faster below.

{phang}
{cmd:series} draws each series (demeaned or detrended, as in the test) in a panel of its own,
coloured by classification: SPSM classification if {opt spsm} was used, otherwise the
individual bootstrap test at 5%. The data used by the test must still be in memory.

{phang}
{cmd:spsm} shows the sequential panel selection path: the panel statistic and its bootstrap
p-value after each removal, the unit removed at each step and the stopping level. Requires
the {opt spsm} option of the test.

{phang}
{cmd:all} combines {cmd:dist}, {cmd:units}, {cmd:transition}, {cmd:asymmetry} ({cmd:eo}) and
{cmd:spsm} (if available) into one dashboard.


{marker options}{...}
{title:Options}

{phang}
{opt name(name)} names the graph. With several types and no {cmd:all}, each type keeps its
default name.

{phang}
{opt export(filename)} exports the graph. For {cmd:all}, the dashboard is exported; to export
several single graphs, call the command once per type.

{phang}
{opt width(#)} sets the width in pixels of bitmap exports; the default 3000 suits print.

{phang}
{opt nodraw} builds the graphs in memory without displaying them, for later
{helpb graph combine} or {helpb graph display}.

{phang}
{opt byunit} draws one panel per unit in the {cmd:transition} graph.

{phang}
{opt level(#)} sets the stopping level drawn in the {cmd:spsm} graph.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xtptcoint urt y, method(eo) reps(499) seed(1) spsm nounits}{p_end}
{phang2}{cmd:. xtptcointplot}{p_end}
{phang2}{cmd:. xtptcointplot dist units}{p_end}
{phang2}{cmd:. xtptcointplot transition, byunit}{p_end}
{phang2}{cmd:. xtptcointplot asymmetry, export(asymmetry.png)}{p_end}
{phang2}{cmd:. xtptcointplot all, export(dashboard.pdf)}{p_end}

{pstd}
The ancillary do-file {cmd:xtptcoint_example.do} ({cmd:net get xtptcoint}) draws and exports
every graph type.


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
Overview and theory: {help xtptcoint:xtptcoint (overview)}, {bf:xtptcointplot (graphs)}, {help xtptcoint_methods:xtptcoint methods}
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
