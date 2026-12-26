{smcl}
{* *! version 1.0.0  19dec2026}{...}
{title:Title}

{pstd}
{cmd:oneclickplus}: Multi-dimensional specification search


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:oneclickplus} {depvar} {controls} {ifin}, {opth core(varname)}
{opt p(#)} {opt transform(str)} {opt winsor(str)} {opth aw(varname)}
{opth cluster(varname)} {opt tail(str)} {opt fe(str)}
{opth feid(varname)} {opth fetid(varname)} {opt direction(str)}


{marker description}{...}
{title:Description}

{pstd}
{cmd:oneclickplus} searches over combinations of control variables and other
specification choices, and reports those in which the {opth core()} variable
reaches the target significance level {opt p()}. It extends the community
command {cmd:oneclick}. The engine is written in Mata and computes t statistics
from the Gram matrix rather than calling {cmd:regress} once per subset.

{pstd}
All options change the specification only; the sample size is never changed.
Winsorization pulls extreme values back to percentile bounds rather than
deleting observations. Results are written to {cmd:subset.dta} in the current
directory.


{marker options}{...}
{title:Options}

{phang}
{opth core(varname)} specifies the core explanatory variable. Required; held
fixed in every regression and not screened.

{phang}
{opt p(#)} sets the target two-sided p-value. Default is 0.05.

{phang}
{opt transform(str)} sets function forms for Y and X. {cmd:none} uses raw
values; {cmd:basic} adds ln and inverse hyperbolic sine; {cmd:all} adds square
root and inverse.

{phang}
{opt winsor(str)} winsorizes Y and X at 1 ({cmd:1}) or 5 ({cmd:5}) percent.

{phang}
{opth aw(varname)} specifies analytic weights for WLS. {cmd:aw} is used instead
of {cmd:weight} to avoid Stata's reserved keyword.

{phang}
{opth cluster(varname)} requests cluster-robust standard errors.

{phang}
{opt tail(str)} selects a two-sided ({cmd:two}, default) or one-sided
({cmd:one}) test. With {cmd:one}, the p-value follows {opt direction()}.

{phang}
{opt direction(str)} restricts results to the expected sign: {cmd:either}
(default), {cmd:positive}, or {cmd:negative}. With {cmd:tail(one)}, the
one-sided p-value is computed in that direction.

{phang}
{opt fe(str)} adds fixed effects: {cmd:individual}, {cmd:time}, or {cmd:both}.
Use {opth feid()} and {opth fetid()} to supply the panel identifiers.


{marker examples}{...}
{title:Examples}

{pstd}
Basic search:{p_end}
{phang2}{cmd:. sysuse auto, clear}{p_end}
{phang2}{cmd:. oneclickplus price headroom trunk weight, core(mpg) p(0.05)}{p_end}

{pstd}
With transformations and winsorization:{p_end}
{phang2}{cmd:. oneclickplus price headroom trunk weight, core(mpg) ///}{p_end}
{phang2}{cmd:     p(0.05) transform(basic) winsor(5)}{p_end}


{marker stored}{...}
{title:Stored results}

{pstd}
{cmd:oneclickplus} stores the following in {cmd:r()}:{p_end}
{synoptset 20 tabbed}{...}
{synopt:{cmd:r(nspecs)}}number of specifications searched{p_end}
{synopt:{cmd:r(nsig)}}number of significant specifications{p_end}
{synopt:{cmd:r(best_p)}}p-value of the best specification{p_end}
{synopt:{cmd:r(best_t)}}t statistic of the best specification{p_end}
{synopt:{cmd:r(best_subset)}}control variables in the best specification{p_end}
{synopt:{cmd:r(best_ytr)}}dependent-variable form of the best specification{p_end}
{synopt:{cmd:r(best_xtr)}}core-variable form of the best specification{p_end}
{synopt:{cmd:r(best_ws)}}winsorization setting of the best specification{p_end}


{marker author}{...}
{title:Author}

{pstd}
Zhong, ZhuoLin, School of Statistics and Data Science, Jiangxi University of Finance and Economics.{p_end}
{pstd}
Email: 2202520473@stu.jxufe.edu.cn{p_end}
{pstd}
The implementation is inspired by Shutter Zor's {cmd:oneclick} but is written independently in Mata.{p_end}
