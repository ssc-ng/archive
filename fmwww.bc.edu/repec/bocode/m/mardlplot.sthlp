{smcl}
{* *! mardlplot 1.0.1  17dec2026}{...}
{vieweralsosee "mardl" "help mardl"}{...}
{vieweralsosee "mardl postestimation" "help mardl_postestimation"}{...}
{vieweralsosee "mardl methods" "help mardl_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[G-2] graph twoway" "help twoway"}{...}
{vieweralsosee "[G-2] graph export" "help graph export"}{...}
{viewerjumpto "Syntax" "mardlplot##syntax"}{...}
{viewerjumpto "Plot types" "mardlplot##types"}{...}
{viewerjumpto "Options" "mardlplot##options"}{...}
{viewerjumpto "Examples" "mardlplot##examples"}{...}
{viewerjumpto "Also see" "mardlplot##alsosee"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{bf:mardlplot} {hline 2}}Graphs after mardl{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help mardl:mardl} {c |} {help mardl_postestimation:postestimation} {c |}
{bf:graphs} {c |} {help mardl_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 18 2}
{cmd:mardlplot} [{it:types}] [{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt w:indow(#)}}window length; required for {cmd:roll}{p_end}
{synopt:{opt step(#)}}step between windows; default {cmd:step(1)}{p_end}
{synopt:{opt mult(numlist)}}bandwidth constants for {cmd:bandwidth}; default 0.8(0.1)3{p_end}
{synopt:{opt var:iable(name)}}regressor shown in {cmd:roll} and {cmd:bandwidth}; default is the first{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt name(string)}}graph name; default {cmd:mardl}{p_end}
{synopt:{opt exp:ort(filename)}}save as .png, .pdf, .eps, .svg or .tif{p_end}
{synopt:{opt wid:th(#)}}pixel width of .png and .tif files; default 2000{p_end}
{synoptline}
{p2colreset}{...}


{marker types}{...}
{title:Plot types}

{synoptset 14}{...}
{synopt:{cmd:fit}}actual series and modal fit (Figure 2 of the paper); the default{p_end}
{synopt:{cmd:density}}density of the modal residuals with mode, median and mean. A gap between the three lines
shows skewness and hence where mean and modal regression differ{p_end}
{synopt:{cmd:weights}}modal EM weight of each observation, 1 at the mode; red points have weight below 0.05{p_end}
{synopt:{cmd:coef}}estimates with confidence intervals by block{p_end}
{synopt:{cmd:ecm}}y - x'beta and its sample mean{p_end}
{synopt:{cmd:compare}}ARDL, QARDL(0.5) and MARDL fits{p_end}
{synopt:{cmd:bandwidth}}main parameters against the bandwidth constant; the line marks 1.6{p_end}
{synopt:{cmd:roll}}rolling estimates with pointwise confidence bands (Figure 3){p_end}
{synopt:{cmd:all}}dashboard of the first six types{p_end}
{p2colreset}{...}


{marker options}{...}
{title:Options}

{phang}{opt window(#)} counts observations including those lost to lags, as in the paper: 365 daily
observations and {cmd:window(266)} give 100 windows.{p_end}

{phang}{opt export(filename)} writes one file. If several types are requested, the type is added to each
file name. Existing files are replaced.{p_end}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. mardl y x, lags(2 1)}{p_end}
{phang2}{cmd:. mardlplot}{p_end}
{phang2}{cmd:. mardlplot all, export(dashboard.png)}{p_end}
{phang2}{cmd:. mardlplot density weights, export(resid.pdf)}{p_end}
{phang2}{cmd:. mardlplot roll, window(300) step(5)}{p_end}
{phang2}{cmd:. mardlplot bandwidth, mult(1(0.2)3)}{p_end}


{title:Author}

{pstd}Merwan Roudane{p_end}
{pstd}{browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{p_end}
{pstd}{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}Package: {helpb mardl}, {help mardl_postestimation:mardl postestimation}, {help mardl_methods:mardl methods}{p_end}
{psee}Stata: {helpb twoway}, {helpb graph export}{p_end}
