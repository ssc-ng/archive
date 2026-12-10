{smcl}
{* *! version 1.1.0  02dec2026}{...}
{vieweralsosee "xtpstr" "help xtpstr"}{...}
{vieweralsosee "xtpstr postestimation" "help xtpstr_postestimation"}{...}
{vieweralsosee "xtpstr methods" "help xtpstr_methods"}{...}
{viewerjumpto "Syntax" "xtpstrplot##syntax"}{...}
{viewerjumpto "Graphs" "xtpstrplot##graphs"}{...}
{viewerjumpto "Several transitions and ESTR" "xtpstrplot##multi"}{...}
{viewerjumpto "Options" "xtpstrplot##options"}{...}
{viewerjumpto "Examples" "xtpstrplot##examples"}{...}
{viewerjumpto "Author" "xtpstrplot##author"}{...}
{title:Title}

{p2colset 5 19 21 2}{...}
{p2col:{bf:xtpstrplot} {hline 2}}Publication-quality graphs after xtpstr{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtpstrplot} [{it:types}] [{cmd:,} {it:options}]

{pstd}
{it:types} are one or more of {cmd:transition coef profile regimes heatmap elasticity qdist}
{cmd:timeeffects residuals}, or {cmd:all}. The default is {cmd:transition}.

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt tr:ansition(#)}}transition used by {cmd:profile}, {cmd:regimes}, {cmd:heatmap} and
{cmd:qdist}; default 1{p_end}
{synopt:{opt var:iables(varlist)}}switching regressors shown by {cmd:coef} and {cmd:elasticity}{p_end}
{synopt:{opt l:evel(#)}}confidence level of the bands; default 95{p_end}
{synopt:{opt np:oints(#)}}grid points of q in {cmd:coef} (default 101) and in each profile (at most 61){p_end}
{synopt:{opt exp:ort(filename)}}export to .png, .tif, .pdf, .eps or .svg{p_end}
{synopt:{opt wid:th(#)}}width in pixels of .png and .tif files; default 3000{p_end}
{synopt:{opt name(name)}}name of the graph{p_end}
{synopt:{opt nodraw}}do not display the graph{p_end}
{synoptline}


{marker graphs}{...}
{title:Graphs}

{p2colset 8 22 24 2}{...}
{p2col:{cmd:transition}}estimated g(q) with every observation and the location(s) (Figure 1 of
the paper); one panel per transition when r > 1{p_end}
{p2col:{cmd:coef}}effective coefficient b0 + sum{sub:j} b{sub:j} g{sub:j}(q) of each switching
regressor against q, with delta-method bands that include the uncertainty in every gamma{sub:j}
and c{sub:j}{p_end}
{p2col:{cmd:profile}}concentrated RSS as a function of c and of ln(gamma) of one transition,
the others held at their estimates: the identification diagnostic{p_end}
{p2col:{cmd:regimes}}by period: mean and interquartile range of g{sub:j} and the share of
observations with g{sub:j} > 0.5{p_end}
{p2col:{cmd:heatmap}}g{sub:j} for every unit and period, units sorted by their mean g{sub:j},
Parula colours{p_end}
{p2col:{cmd:elasticity}}kernel densities of the effective coefficients across observations{p_end}
{p2col:{cmd:qdist}}histogram of the transition variable with the estimated location(s) of all
transitions that use it{p_end}
{p2col:{cmd:timeeffects}}time effects with confidence band (Figure 2 of the paper); needs
{cmd:timefe}{p_end}
{p2col:{cmd:residuals}}residuals against fitted values and a normal quantile plot{p_end}
{p2col:{cmd:all}}dashboard of transition, coef, profile, regimes, elasticity, qdist (and
timeeffects){p_end}
{p2colreset}{...}


{marker multi}{...}
{title:Several transitions (r > 1) and the exponential form}

{pstd}
After {cmd:xtpstr ..., transitions(2)} or {cmd:transitions(3)}:

{phang2}o {cmd:transition} draws one panel per transition, g{sub:1}, g{sub:2}, ..., each
against its own transition variable, and combines them in one row.{p_end}

{phang2}o {cmd:coef}: when all transitions share the same q, each regressor gets one panel
with the full additive coefficient b0 + b1 g{sub:1}(q) + b2 g{sub:2}(q) + ...; its band uses
the joint covariance of all b{sub:j}, gamma{sub:j} and c{sub:j}. The dashed lines mark every
location. When the transitions use different variables, each regressor gets one panel per
transition, b0 + b{sub:j} g{sub:j}(q{sub:j}), the other transitions held at g = 0 (stated in
the note of the graph).{p_end}

{phang2}o {cmd:profile}, {cmd:regimes} and {cmd:heatmap} describe the transition chosen by
{opt transition(#)} (default 1). For {cmd:profile} the other transitions are held at their
estimates.{p_end}

{phang2}o {cmd:qdist} shows the variable of {opt transition(#)} and the locations of all
transitions that use that variable, in colour (red: transition 1, green: 2, orange: 3).{p_end}

{phang2}o {cmd:elasticity} marks the two extreme regimes "all g{sub:j} = 0" and
"all g{sub:j} = 1".{p_end}

{pstd}
After {cmd:xtpstr ..., form(exponential)} the transition is
g = 1 - exp[-gamma (q - c){c 94}2]: {cmd:transition} is U-shaped around c, the labels read
"inner regime" (g = 0, q = c) and "outer regime" (g = 1, q far from c), and the bands of
{cmd:coef} use the derivatives of the exponential function (see {help xtpstr_methods}).


{marker options}{...}
{title:Options}

{phang}
{opt transition(#)} selects the transition shown by {cmd:profile}, {cmd:regimes},
{cmd:heatmap} and {cmd:qdist} when the model has r > 1 transitions; # is between 1 and r.

{phang}
{opt variables(varlist)} restricts {cmd:coef} and {cmd:elasticity} to some switching regressors.

{phang}
{opt level(#)} sets the confidence level of the bands; default 95.

{phang}
{opt npoints(#)} sets the number of points of q in {cmd:coef} (default 101) and of each
profile (at most 61).

{phang}
{opt export(filename)} exports the graph (the dashboard with {cmd:all}). The format follows
the extension: {cmd:.png} and {cmd:.tif} at {opt width()} pixels (default 3000), {cmd:.pdf},
{cmd:.eps} and {cmd:.svg} as vector graphics for journals.

{phang}
{opt name(name)} names the graph. {opt nodraw} does not display it (useful with {opt export()}).


{marker examples}{...}
{title:Examples}

{pstd}One transition (Hansen99 data){p_end}
{phang2}{cmd:. use xtpstr_hansen99, clear}{p_end}
{phang2}{cmd:. xtpstr inva vala debta cfa sales, threshold(vala) timefe}{p_end}
{phang2}{cmd:. xtpstrplot transition}{p_end}
{phang2}{cmd:. xtpstrplot coef, variables(cfa debta) level(90)}{p_end}
{phang2}{cmd:. xtpstrplot profile}{p_end}
{phang2}{cmd:. xtpstrplot heatmap, export(heatmap.pdf)}{p_end}
{phang2}{cmd:. xtpstrplot all, export(dashboard.png) width(4000)}{p_end}

{pstd}Two transitions in the same variable{p_end}
{phang2}{cmd:. xtpstr y x1, threshold(q) transitions(2)}{p_end}
{phang2}{cmd:. xtpstrplot transition coef}{p_end}
{phang2}{cmd:. xtpstrplot profile, transition(2)}{p_end}
{phang2}{cmd:. xtpstrplot qdist heatmap, transition(2)}{p_end}

{pstd}Exponential transition{p_end}
{phang2}{cmd:. xtpstr y x1 x2, threshold(q) form(exponential)}{p_end}
{phang2}{cmd:. xtpstrplot transition coef, export(estr.eps)}{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}
