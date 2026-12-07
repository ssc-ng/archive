{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptqr (overview)" "help xtptqr"}{...}
{vieweralsosee "xtptqr methods" "help xtptqr_methods"}{...}
{vieweralsosee "xtptqrtest (kink and threshold tests)" "help xtptqrtest"}{...}
{vieweralsosee "xtptqrhp (latent groups)" "help xtptqrhp"}{...}
{vieweralsosee "xtptqr postestimation" "help xtptqr_postestimation"}{...}
{vieweralsosee "xtptqrplot (graphs)" "help xtptqrplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[G-2] graph export" "help graph export"}{...}
{vieweralsosee "[G-2] graph combine" "help graph combine"}{...}
{viewerjumpto "Syntax" "xtptqrplot##syntax"}{...}
{viewerjumpto "Description" "xtptqrplot##description"}{...}
{viewerjumpto "Plot types" "xtptqrplot##types"}{...}
{viewerjumpto "Options" "xtptqrplot##options"}{...}
{viewerjumpto "Remarks" "xtptqrplot##remarks"}{...}
{viewerjumpto "Examples" "xtptqrplot##examples"}{...}
{viewerjumpto "Author" "xtptqrplot##author"}{...}
{viewerjumpto "Also see" "xtptqrplot##alsosee"}{...}
{title:Title}

{p2colset 5 19 21 2}{...}
{p2col:{bf:xtptqrplot} {hline 2}}Graphs after xtptqr, xtptqrtest and xtptqrhp{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptqr:overview} {c |} {help xtptqr_methods:methods} {c |} {help xtptqrtest:tests} {c |}
{help xtptqrhp:latent groups} {c |} {help xtptqr_postestimation:postestimation} {c |} {bf:graphs}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtptqrplot} [{it:types}] [{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt q:uantile(#)}}quantile used by the one-quantile graphs; default the first estimated{p_end}
{synopt:{opt l:evel(#)}}confidence level of the Wald bands; default {cmd:level(95)}{p_end}
{synopt:{opt part:ial}}{cmd:fit}: plot y net of the covariate effects (partial residuals){p_end}
{synopt:{opt exp:ort(filename)}}export the graph; the format follows the extension (.png, .pdf, .eps, .svg, .tif){p_end}
{synopt:{opt wid:th(#)}}width in pixels of .png and .tif exports; default 3000{p_end}
{synopt:{opt name(name)}}graph name{p_end}
{synopt:{opt nodraw}}do not display the graph (it is still exported){p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptqrplot} draws publication-quality graphs from the stored results of the
commands of the package: white background, axes labelled with the symbols of the papers,
confidence bands or intervals, and the Parula colour map for the quantiles or regimes.
Several types can be listed at once; {cmd:all} combines the types that apply into one
dashboard. With no type the default is {cmd:fit} after {cmd:xtptqr} and {cmd:all} after
{cmd:xtptqrhp}.

{pstd}
The estimation commands draw the same graphs with their {cmd:graph} option.


{marker types}{...}
{title:Plot types}

{dlgtab:After xtptqr}

{p2colset 5 17 19 2}{...}
{p2col:{cmd:fit}}scatter of y against x with the fitted kinked quantile line of every
quantile (other regressors at their sample means), the kinks marked and their intervals
as horizontal bars. With {opt partial} the scatter is y minus the covariate effects and
the unit effect, so that the kinks are visible when other regressors matter.{p_end}
{p2col:{cmd:kinks}}kink locations t_k(tau) against tau with their intervals (several
quantiles). Parallel flat lines suggest a common kink; see
{helpb xtptqrtest:xtptqrtest common}.{p_end}
{p2col:{cmd:slopes}}slope of each regime against tau with Wald bands (several
quantiles), or a dot-whisker graph of the regime slopes (one quantile).{p_end}
{p2col:{cmd:coef}}coefficient of every covariate against tau with Wald bands (several
quantiles), or a dot-whisker graph of all slope coefficients (one quantile).{p_end}
{p2col:{cmd:ic}}SIC(k) against the number of kinks k for every quantile, the selected k
circled (needs {cmd:kinks(auto)}).{p_end}
{p2col:{cmd:profile}}check loss S_n/n against each kink in turn, the other parameters held
at their estimates, with the estimate and its interval: a check that the estimate is the
minimum and a view of how sharply the kink is identified.{p_end}
{p2col:{cmd:restarts}}objective of the initial fit and of every bootstrap restart of
BRISQ, with the minimum and the band minimum x (1 + eps); the restarts inside the band are
those averaged by {cmd:average}.{p_end}
{p2col:{cmd:boot}}histogram and kernel density of the bootstrap draws of each kink, with
the percentile interval (needs {cmd:vce(bootstrap)}).{p_end}
{p2col:{cmd:residuals}}residuals against x, coloured by regime, with the kinks; the share
of negative residuals is given in the note (it should be close to tau).{p_end}
{p2col:{cmd:all}}dashboard of {cmd:fit}, {cmd:kinks}, {cmd:slopes}, {cmd:ic},
{cmd:profile}, {cmd:coef} and {cmd:residuals}, as they apply.{p_end}
{p2colreset}{...}

{dlgtab:After xtptqrtest}

{p2colset 5 17 19 2}{...}
{p2col:{cmd:test}}reads {cmd:r()} of the last {helpb xtptqrtest}: the score process
|R_n(t)| over the grid with its bootstrap critical value ({cmd:kink}, {cmd:cusum}), the
Wald statistic over gamma for every quantile ({cmd:supwald}) or the profiled check loss
of every quantile with the unrestricted and common kinks ({cmd:common}); next to it the
bootstrap distribution of the statistic with the observed value. Run it right after
{cmd:xtptqrtest}, before any command that clears {cmd:r()}.{p_end}
{p2colreset}{...}

{dlgtab:After xtptqrhp}

{p2colset 5 17 19 2}{...}
{p2col:{cmd:groups}}the preliminary unit kinks and segment slopes, sorted, with the group
estimates as steps.{p_end}
{p2col:{cmd:crit}}the criterion (BIC or CVPE) against the number of groups of each
parameter class (relative to its minimum); the minimum fixes the number of groups.{p_end}
{p2col:{cmd:units}}the distribution of the number of kinks K_i across units.{p_end}
{p2col:{cmd:all}}dashboard of the three.{p_end}
{p2colreset}{...}


{marker options}{...}
{title:Options}

{phang}
{opt quantile(#)} chooses the quantile of the graphs that show one quantile
({cmd:profile}, {cmd:restarts}, {cmd:boot}, {cmd:residuals}, and {cmd:slopes} or
{cmd:coef} when only one quantile was estimated). It must be one of the quantiles in
{cmd:e(quantiles)}.

{phang}
{opt level(#)} sets the level of the Wald bands. The kink intervals of {cmd:ci(srs)} and
{cmd:ci(boot)} keep the level used at estimation.

{phang}
{opt partial} applies to {cmd:fit}.

{phang}
{opt export(filename)} exports the graph, or the dashboard with {cmd:all}. When several
types are listed, the same file is overwritten; export them one at a time.

{phang}
{opt width(#)} sets the width in pixels of .png and .tif files.

{phang}
{opt name(name)} names the graph (the dashboard with {cmd:all}). The default names are
{cmd:xtptqr_}{it:type}, {cmd:xtptqr_dashboard}, {cmd:xtptqr_test} and
{cmd:xtptqr_hp_}{it:type}.

{phang}
{opt nodraw} suppresses the display of single graphs; they can be exported and shown
later with {helpb graph display}.


{marker remarks}{...}
{title:Remarks}

{pstd}
The graphs are built from {cmd:e()} (or {cmd:r()} for {cmd:test}) and the data in memory;
they do not change the data or the stored results. {cmd:fit} and {cmd:residuals} need the estimation sample to be in memory.

{pstd}
For an article, {cmd:export(}{it:file}{cmd:.pdf)} or {cmd:.eps} gives vector graphics;
{cmd:.png} with the default width of 3000 pixels is suitable for slides and Word.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. xtptqr y z, threshold(x) quantiles(.25 .5 .75) fe(canay) seed(1)}{p_end}
{phang2}{cmd:. xtptqrplot fit}{p_end}
{phang2}{cmd:. xtptqrplot fit, partial quantile(.5)}{p_end}
{phang2}{cmd:. xtptqrplot kinks slopes coef}{p_end}
{phang2}{cmd:. xtptqrplot profile, quantile(.75)}{p_end}
{phang2}{cmd:. xtptqrplot all, export(mkqr_dashboard.png)}{p_end}

{phang2}{cmd:. xtptqr y z, threshold(x) kinks(2) vce(bootstrap) reps(200) ci(boot) seed(1)}{p_end}
{phang2}{cmd:. xtptqrplot boot, export(boot.pdf)}{p_end}

{phang2}{cmd:. xtptqrtest kink y z, threshold(x) quantiles(.25 .5 .75) seed(1)}{p_end}
{phang2}{cmd:. xtptqrplot test}{p_end}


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
xtptqr pages: {help xtptqr:overview}, {help xtptqr_methods:methods (equations, step map, validation)},
{help xtptqrtest:xtptqrtest (kink and threshold tests)}, {help xtptqrhp:xtptqrhp (latent groups)},
{help xtptqr_postestimation:postestimation (estat, predict)}, {help xtptqrplot:xtptqrplot (graphs)}
{p_end}
{psee}
Related: {help graph export}, {help graph combine}
{p_end}
