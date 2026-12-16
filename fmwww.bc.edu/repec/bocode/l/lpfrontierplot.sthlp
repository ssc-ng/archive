{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "lpfrontier" "help lpfrontier"}{...}
{vieweralsosee "lpfrontier methods" "help lpfrontier_methods"}{...}
{vieweralsosee "lpavg" "help lpavg"}{...}
{vieweralsosee "lpdr" "help lpdr"}{...}
{vieweralsosee "lpgmm" "help lpgmm"}{...}
{vieweralsosee "xtlpcd" "help xtlpcd"}{...}
{vieweralsosee "xtmrlp" "help xtmrlp"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[G-2] graph twoway" "help twoway"}{...}
{viewerjumpto "Syntax" "lpfrontierplot##syntax"}{...}
{viewerjumpto "Plot types" "lpfrontierplot##types"}{...}
{viewerjumpto "Examples" "lpfrontierplot##examples"}{...}
{viewerjumpto "Also see" "lpfrontierplot##alsosee"}{...}
{title:Title}

{phang}
{bf:lpfrontierplot} {hline 2} Journal-style graphs after the lpfrontier commands

{pstd}{it:Pages:} {help lpfrontier:overview} {c |} {help lpfrontier_methods:methods} {c |} {help lpavg} {c |} {help lpdr}
{c |} {help lpgmm} {c |} {help xtlpcd} {c |} {help xtmrlp} {c |} {bf:lpfrontierplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:lpfrontierplot} [{it:types}] [{cmd:,} {opt name(string)} {opt ti:tle(string)} {opt exp:ort(filename)}]

{pstd}
{cmd:lpfrontierplot} reads the results of the last {helpb lpavg}, {helpb lpdr}, {helpb lpgmm},
{helpb xtlpcd} or {helpb xtmrlp} in memory. With one type it draws one graph named {opt name()}
(default {cmd:lpf}); with several types it draws {it:name}_{it:type} for each and combines them.
{opt export()} writes the displayed graph to a file ({cmd:.png}, {cmd:.pdf}, {cmd:.eps}, ...).
Each command's {opt graph} option calls {cmd:lpfrontierplot} with its default type.


{marker types}{...}
{title:Plot types}

{p2colset 5 30 32 2}{...}
{p2col:{it:after}}{it:types}{p_end}
{p2line}
{p2col:{helpb lpavg}}{cmd:irf} averaged response with interval, LP and VAR; {cmd:weights} weight on
LP by horizon under the MSE, R{c 178} and TLP rules; {cmd:all}{p_end}
{p2col:{helpb lpdr}}{cmd:irf} DR-NLO response with HAC band and the linear (or SD-) LP;
{cmd:irf0} the S(t-1)=0 state after {opt state()}; {cmd:all}{p_end}
{p2col:{helpb lpgmm}}{cmd:irf} GMM and LALP responses with their bands; {cmd:ratio} LALP/GMM
interval length by horizon, against 1; {cmd:all}{p_end}
{p2col:{helpb xtlpcd}}{cmd:irf} first estimator with its band; {cmd:compare} all estimators;
{cmd:all}{p_end}
{p2col:{helpb xtmrlp}}{cmd:irf} MRLP-BC response with band and the uncorrected MRLP{p_end}
{p2colreset}{...}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. webuse lutkepohl2, clear}{p_end}
{phang2}{cmd:. lpgmm dln_inv dln_inc dln_consump, response(dln_consump) impulse(dln_inc) horizon(8) lags(2)}{p_end}
{phang2}{cmd:. lpfrontierplot all, name(gmm) export(lpgmm.png)}{p_end}
{phang2}{cmd:. lpfrontierplot ratio, title("Interval length, LALP / GMM")}{p_end}


{title:Author}

{pstd}
Dr Merwan Roudane, merwanroudane920@gmail.com, {browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{help lpfrontier:lpfrontier}, {help lpfrontier_methods:lpfrontier methods}, {helpb lpavg}, {helpb lpdr},
{helpb lpgmm}, {helpb xtlpcd}, {helpb xtmrlp}{p_end}
