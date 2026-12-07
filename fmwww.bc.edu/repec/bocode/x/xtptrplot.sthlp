{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptr (overview)" "help xtptr"}{...}
{vieweralsosee "xtptr methods" "help xtptr_methods"}{...}
{vieweralsosee "xtptr postestimation" "help xtptr_postestimation"}{...}
{vieweralsosee "xtptrplot (graphs)" "help xtptrplot"}{...}
{viewerjumpto "Syntax" "xtptrplot##syntax"}{...}
{viewerjumpto "Plot types" "xtptrplot##types"}{...}
{viewerjumpto "Options" "xtptrplot##options"}{...}
{viewerjumpto "Examples" "xtptrplot##examples"}{...}
{viewerjumpto "Author" "xtptrplot##author"}{...}
{viewerjumpto "Also see" "xtptrplot##alsosee"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{bf:xtptrplot} {hline 2}}Publication-quality graphs after {helpb xtptr}{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptr:overview} {c |} {help xtptr_methods:methods} {c |} {help xtptr_postestimation:postestimation} {c |} {bf:graphs}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtptrplot} [{it:types}] [{cmd:,} {it:options}]

{pstd}
{it:types} is one or more of the types below, or {cmd:all}. The default is {cmd:lr}
for the threshold model and {cmd:kink} for the kink model.


{marker types}{...}
{title:Plot types}

{synoptset 12}{...}
{p2coldent:Type}What it shows{p_end}
{synoptline}
{synopt:{cmd:lr}}LR(g) for each threshold, with the critical value and the confidence set
(Hansen 1999, Figs. 1-3). After {cmd:kink()}: F_n(g) with the asymptotic and bootstrap
critical values (Hansen 2017, Fig. 4){p_end}
{synopt:{cmd:gridboot}}QLR(g)/xi-hat against the interpolated grid-bootstrap quantile curve F*(g);
the set is where the first is below the second (Hidalgo, Lee and Seo 2019, Fig. 3); needs {cmd:ci(gridboot)}{p_end}
{synopt:{cmd:coef}}each regime-dependent coefficient by regime, with confidence intervals; the x axis is labelled by the regime intervals{p_end}
{synopt:{cmd:regimes}}share of units in each regime by period, as stacked bars (Hansen 1999, Table 4){p_end}
{synopt:{cmd:boot}}bootstrap density of each statistic with the observed value and the 10/5/1% critical values (needs {opt reps()} > 0){p_end}
{synopt:{cmd:ic}}BIC, HQ and AIC against m, with the minimum marked (Gonzalo and Pitarakis 2002){p_end}
{synopt:{cmd:kink}}fitted kink function with a pointwise band, partial residuals, g-hat and its confidence set (Hansen 2017, Fig. 2){p_end}
{synopt:{cmd:wald}}Wald profile W(g) for H0: b_- = b_+, with the bootstrap 5% critical value (ZZJ 2017, eq. 2.5); the curve has gaps where G is not positive definite (see {help xtptr_methods##kink:methods}){p_end}
{synopt:{cmd:all}}dashboard of the types that apply to the fitted model{p_end}
{synoptline}


{marker options}{...}
{title:Options}

{phang}
{opt threshold(#)} draws {cmd:lr} or {cmd:gridboot} for threshold # only; default: all.

{phang}
{opt level(#)} sets the confidence level of the {cmd:coef} intervals.

{phang}
{opt export(filename)} saves the graph. The format follows the extension: .png and .tif use
{opt width()}; .pdf, .eps and .svg are vector formats.

{phang}
{opt width(#)} is the width in pixels for .png and .tif; default 3000.

{phang}
{opt name(name)} names the graph. Defaults are {cmd:xtptr_}{it:type} and {cmd:xtptr_dashboard}.

{phang}
{opt nodraw} builds the graph without showing it, which is useful with {opt export()}.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. use xtptr_invest, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. gen q1 = L.q}{p_end}
{phang2}{cmd:. gen q2 = q1^2}{p_end}
{phang2}{cmd:. gen q3 = q1^3}{p_end}
{phang2}{cmd:. gen d1 = L.debt}{p_end}
{phang2}{cmd:. gen qd1 = q1*d1}{p_end}
{phang2}{cmd:. gen c1 = L.cf}{p_end}
{phang2}{cmd:. xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) thnum(2) transform(hansen) reps(199) seed(1)}{p_end}
{phang2}{cmd:. xtptrplot lr}{p_end}
{phang2}{cmd:. xtptrplot coef regimes}{p_end}
{phang2}{cmd:. xtptrplot all, export(dashboard.png)}{p_end}

{phang2}{cmd:. xtptr inv d1 c1, kink(q1) reps(199) seed(2)}{p_end}
{phang2}{cmd:. xtptrplot kink wald, export(kink.pdf)}{p_end}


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
xtptr pages: {help xtptr:overview}, {help xtptr_methods:methods},
{help xtptr_postestimation:postestimation}, {help xtptrplot:xtptrplot (graphs)}
{p_end}
{psee}
Stata: {help graph export}, {help graph combine}
{p_end}
