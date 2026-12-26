{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
{vieweralsosee "nardlkit_tools" "help nardlkit_tools"}{...}
{vieweralsosee "nardlkit_innov" "help nardlkit_innov"}{...}
{vieweralsosee "nardlkit_protocol" "help nardlkit_protocol"}{...}
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkitplot##syntax"}{...}
{viewerjumpto "Options" "nardlkitplot##options"}{...}
{viewerjumpto "Description" "nardlkitplot##description"}{...}
{viewerjumpto "Examples" "nardlkitplot##examples"}{...}
{viewerjumpto "Also see" "nardlkitplot##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkitplot} {hline 2}}Graphs for nardlkit{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {bf:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkitplot} [{it:types}] [{cmd:,} {it:options}]{p_end}

{synoptset 24}{...}
{synopt:{cmd:multipliers}}responses to a rise and to a fall, and their difference; the default{p_end}
{synopt:{cmd:steps}}multipliers of the one-step and the two-step estimator, side by side{p_end}
{synopt:{cmd:longrun}}long-run coefficients with intervals{p_end}
{synopt:{cmd:partial}}partial sums{p_end}
{synopt:{cmd:decompose}}long-run contributions of rises and falls{p_end}
{synopt:{cmd:speed}}share of the long-run response reached{p_end}
{synopt:{cmd:robust}}heat map of symmetry p-values over the lag orders{p_end}
{synopt:{cmd:rolling}}moving-window coefficients and p-value{p_end}
{synopt:{cmd:bounds} {cmd:symmetry}}bootstrap distributions with the observed statistics{p_end}
{synopt:{cmd:lags}}heat map of the information criterion{p_end}
{synopt:{cmd:drift}}what identifies the asymmetry{p_end}
{synopt:{cmd:fit} {cmd:ect} {cmd:cusum}}fit, error-correction term, CUSUM{p_end}
{synopt:{cmd:innov} {cmd:lp}}responses to signed innovations{p_end}
{synopt:{cmd:threshold}}likelihood ratio over the thresholds, with the confidence set{p_end}
{synopt:{cmd:adjustment}}error correction above and below the long run{p_end}
{synopt:{cmd:regimes}}distribution of the rises and falls{p_end}
{synopt:{cmd:all}}dashboard: partial, longrun, multipliers, decompose{p_end}

{marker options}{...}
{title:Options}

{synoptset 30}{...}
{synopt:{opt var:iable(name)}}which variable in {opt asymmetric()}; default the first; {cmd:variable(all)} draws one panel for each{p_end}
{synopt:{opt h:orizon(#)}}last horizon; default 24{p_end}
{synopt:{opt boot:strap(#)}}replications; default 499, 0 for no intervals{p_end}
{synopt:{opt bt:ype(type)}, {opt seed(#)}, {opt l:evel(#)}}passed to the bootstrap{p_end}
{synopt:{opt win:dow(#)}}window for {cmd:rolling}{p_end}
{synopt:{opt ic(aic|bic)}}criterion for {cmd:lags}{p_end}
{synopt:{opt for:cing()}, {opt lag:s()}, {opt hyb:rid}, {opt arm:ax()}}for {cmd:innov} and {cmd:lp}{p_end}
{synopt:{opt ti:tle(text)}}title{p_end}
{synopt:{opt name(name)}}graph name; default {cmd:nk_}{it:type}{p_end}
{synopt:{opt exp:ort(stub)}}save as {it:stub}.png, or {it:stub_type}.png with several types{p_end}
{synopt:{opt wid:th(#)}}width of the file in pixels; default 2000{p_end}

{marker description}{...}
{title:Description}

{pstd}
Blue always stands for rises and orange for falls; the two colors remain distinct for color-blind readers. Heat maps use the MATLAB Parula scale.{p_end}

{pstd}
Plots of the whole model, such as {cmd:longrun}, ignore {opt variable()}. {cmd:lags} needs a model fitted without {opt lags()}.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkitplot all, seed(1) export(dashboard)}{p_end}
{phang2}{cmd:. nardlkitplot steps, bootstrap(999) seed(1) export(steps)}{p_end}
{phang2}{cmd:. nardlkitplot multipliers speed, bootstrap(999) seed(1) export(fig)}{p_end}
{phang2}{cmd:. nardlkitplot multipliers, variable(all) export(all_variables)}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
