{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtmiv" "help xtmiv"}{...}
{vieweralsosee "xtmiv methods" "help xtmiv_methods"}{...}
{vieweralsosee "xtfdls" "help xtfdls"}{...}
{vieweralsosee "xtpvarqml" "help xtpvarqml"}{...}
{vieweralsosee "xtmivcompare" "help xtmivcompare"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[G-2] graph combine" "help graph combine"}{...}
{viewerjumpto "Syntax" "xtmivplot##syntax"}{...}
{viewerjumpto "Description" "xtmivplot##description"}{...}
{viewerjumpto "Options" "xtmivplot##options"}{...}
{viewerjumpto "Examples" "xtmivplot##examples"}{...}
{viewerjumpto "Author" "xtmivplot##author"}{...}
{viewerjumpto "Also see" "xtmivplot##alsosee"}{...}
{title:Title}

{phang}
{bf:xtmivplot} {hline 2} Graphs after {cmd:xtmiv}, {cmd:xtfdls}, {cmd:xtpvarqml} and {cmd:xtmivcompare}

{pstd}{it:Pages:} {help xtmiv} {c |} {help xtmiv_methods:methods} {c |} {help xtfdls} {c |} {help xtpvarqml}
{c |} {help xtmivcompare} {c |} {bf:xtmivplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtmivplot} [{it:type}] [{cmd:,} {it:options}]

{synoptset 14 tabbed}{...}
{synopt:{it:type}}after{p_end}
{synoptline}
{synopt:{cmd:coef}}{helpb xtmiv}, {helpb xtfdls}, {helpb xtpvarqml}: estimates with confidence
intervals (the default type){p_end}
{synopt:{cmd:sets}}{helpb xtmiv}: the MIV-m estimate of one coefficient for m = 1, 2, ...{p_end}
{synopt:{cmd:boot}}{helpb xtmiv} with {cmd:vce(bootstrap)}: bootstrap distribution of one coefficient{p_end}
{synopt:{cmd:compare}}{helpb xtmivcompare}: estimates of one coefficient across estimators{p_end}
{synopt:{cmd:irf}}{helpb xtpvarqml}: impulse responses with bands{p_end}
{synopt:{cmd:all}}every type that applies to the results in memory, combined{p_end}
{synoptline}

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt coef(name)}}coefficient for {cmd:sets}, {cmd:boot} and {cmd:compare}, e.g. {cmd:coef(L.w)};
default the first{p_end}
{synopt:{opt maxs:ets(#)}}largest m in {cmd:sets}; default {cmd:10}{p_end}
{synopt:{opt orth:ogonal}}orthogonalised impulse responses in {cmd:irf}{p_end}
{synopt:{opt l:evel(#)}}confidence level of the intervals; default {cmd:level(95)}{p_end}
{synopt:{opt name(name)}}graph name; default {cmd:xtmiv_}{it:type}{p_end}
{synopt:{opt exp:ort(filename)}}export the graph, e.g. {cmd:export(fig.png)}{p_end}
{synopt:{opt nodraw}}build the graph without displaying it{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:coef} draws each estimate as a diamond with its confidence interval. For {helpb xtpvarqml} the
labels read {it:equation}: {cmd:L.}{it:variable}.

{pstd}
{cmd:sets} refits the model in memory with m = 1, 2, ... and plots the estimate of {opt coef()} with
its interval. The paper recommends a small m (two or three); a flat line means the choice does not
matter, a trend means the extra sets add information or that the variance changes over time.
Bootstrap fits are refitted with {cmd:vce(robust)} to keep this fast. m stops at
{opt maxsets()} or at T - p - 1.

{pstd}
{cmd:boot} shows the unit-bootstrap draws of {opt coef()}, the normal density with the same mean and
standard deviation, and the estimate as a dashed line.

{pstd}
{cmd:compare} plots the rows of the last {helpb xtmivcompare} table, with the MIV-m rows highlighted,
in the style of Figure 1 of Mehic & Nordstr{c o:}m (2026).

{pstd}
{cmd:irf} draws one panel per response and shock, titled {it:shock} {c -}> {it:response}, for horizons
0..H, with the pointwise band from {helpb xtpvarqml}.

{pstd}
{cmd:all} combines the coefficient plot, the {cmd:sets} plot (MIV), the bootstrap plot (when
available), the impulse responses (after {cmd:xtpvarqml}) and the comparison (when
{cmd:xtmivcompare} was run) into one dashboard.


{marker options}{...}
{title:Options}

{phang}
{opt coef(name)} names the coefficient as it appears in {cmd:e(b)}: {cmd:L.}{it:depvar},
{cmd:L2.}{it:depvar}, {cmd:L.w}, and so on.

{phang}
{opt maxsets(#)} caps the number of differencing sets in {cmd:sets}.

{phang}
{opt orthogonal} plots the responses to one-standard-deviation orthogonalised shocks (Cholesky
order = order of the variables in {cmd:xtpvarqml}).

{phang}
{opt name()}, {opt export()} and {opt nodraw} control the graph. In batch mode {opt export()} works
without a display.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. webuse abdata, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. xtmiv n L.w, sets(2) vce(bootstrap) reps(299) seed(1)}{p_end}
{phang2}{cmd:. xtmivplot coef}{p_end}
{phang2}{cmd:. xtmivplot sets, coef(L.w) maxsets(6)}{p_end}
{phang2}{cmd:. xtmivplot boot, coef(L.w)}{p_end}
{phang2}{cmd:. xtmivcompare n L.w}{p_end}
{phang2}{cmd:. xtmivplot compare, coef(L.w) export(compare.png)}{p_end}
{phang2}{cmd:. xtmivplot all}{p_end}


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
{helpb xtmivcompare}{p_end}
{psee}
{manhelp graph_combine G-2:graph combine}{p_end}
