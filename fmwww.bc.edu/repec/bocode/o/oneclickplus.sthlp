{smcl}
{* *! version 1.0.0  19dec2026  eStata}{...}
{vieweralsosee "help oneclickplus" "help oneclickplus"}{...}
{viewerjumpto "Syntax" "oneclickplus##syntax"}{...}
{viewerjumpto "Description" "oneclickplus##description"}{...}
{viewerjumpto "Options" "oneclickplus##options"}{...}
{viewerjumpto "Examples" "oneclickplus##examples"}{...}
{viewerjumpto "Stored results" "oneclickplus##stored"}{...}
{viewerjumpto "Author" "oneclickplus##author"}{...}

{hline}
help for {hi:oneclickplus}
{hline}

{title:Multi-dimensional specification search for significance}

{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:oneclickplus} {depvar} {controls}
{ifin}
{cmd:,} {opth core(varname)}
[
{opt p(real)}
{opt transform(str)}
{opt winsor(str)}
{opth aw(varname)}
{opth cluster(varname)}
{opt tail(str)}
{opt fe(str)}
{opth feid(varname)}
{opth fetid(varname)}
]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth core(varname)}}core explanatory variable (required, not screened){p_end}
{synopt:{opt p(real)}}target significance level; default {cmd:0.05}{p_end}
{synopt:{opt transform(str)}}{cmd:none} | {cmd:basic} | {cmd:all}; transform Y and X{p_end}
{synopt:{opt winsor(str)}}{cmd:1} or {cmd:5}; winsorize before search{p_end}
{synopt:{opth aw(varname)}}WLS weight variable{p_end}
{synopt:{opth cluster(varname)}}cluster-robust standard error variable{p_end}
{synopt:{opt tail(str)}}{cmd:two} | {cmd:one}; one- or two-sided test{p_end}
{synopt:{opt fe(str)}}{cmd:none} | {cmd:individual} | {cmd:time} | {cmd:both}{p_end}
{synopt:{opth feid(varname)}}panel individual ID (for individual/both FE){p_end}
{synopt:{opth fetid(varname)}}panel time ID (for time/both FE){p_end}
{synoptline}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{pstd}
{cmd:oneclickplus} searches over all combinations of the listed {it:controls}
and, optionally, over transformations, winsorization, and fixed-effects
specifications, and reports the specifications in which the {opth core()}
variable reaches the target significance level {opt p()}. It is a
multi-dimensional extension of the community command {cmd:oneclick}.

{pstd}
The engine is implemented in Mata: it solves all 2^K control-variable subsets
from the Gram matrix rather than calling {cmd:regress} once per subset. It is
20-75 times faster than a loop of regressions and loses no subset.

{pstd}
All options change the specification only; {bf:the sample size is never
changed}. Winsorization pulls extreme values back to percentile bounds rather
than deleting observations.

{pstd}
Results are written to {cmd:subset.dta} in the current directory, with
variables {cmd:subset}, {cmd:ytr}, {cmd:xtr}, {cmd:ws}, {cmd:b}, {cmd:se},
{cmd:t}, {cmd:pval}, {cmd:N}, {cmd:k}, and {cmd:positive}.

{marker options}{...}
{title:Options}

{phang}
{opth core(varname)} specifies the core explanatory variable. It is required
and is always retained in every regression; it is not screened.

{phang}
{opt p(real)} sets the target two-sided p-value. The default is 0.05.

{phang}
{opt transform(str)} sets the function forms tried for both the dependent and
core variables. {cmd:none} uses raw values only; {cmd:basic} tries raw,
ln, and inverse hyperbolic sine; {cmd:all} adds square root and inverse.

{phang}
{opt winsor(str)} applies winsorization at the 1 ({cmd:1}) or 5 ({cmd:5})
percent level to the dependent and core variables before searching.

{phang}
{opth aw(varname)} specifies analytic (a) weights for WLS.

{phang}
{opth cluster(varname)} requests cluster-robust standard errors.

{phang}
{opt tail(str)} selects a two-sided ({cmd:two}, default) or one-sided
({cmd:one}) test based on the absolute t statistic.

{phang}
{opt fe(str)} adds fixed effects: {cmd:individual}, {cmd:time}, or {cmd:both}.
Use {opth feid()} and/or {opth fetid()} to supply the panel identifiers.

{marker examples}{...}
{title:Examples}

{pstd}
Basic search over control variables only:{p_end}
{phang2}{cmd:. sysuse auto, clear}{p_end}
{phang2}{cmd:. oneclickplus price headroom trunk weight, core(mpg) p(0.05)}{p_end}

{pstd}
Cross-dimensional search with transformations and winsorization:{p_end}
{phang2}{cmd:. oneclickplus headroom mpg trunk length turn, core(weight) ///}{p_end}
{phang2}{cmd:     p(0.05) transform(basic) winsor(5)}{p_end}

{pstd}
Panel data with individual fixed effects and cluster-robust SE:{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. oneclickplus y c1 c2, core(x) fe(individual) feid(id) ///}{p_end}
{phang2}{cmd:     cluster(year) transform(basic)}{p_end}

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
{p2colreset}{...}

{marker author}{...}
{title:Author}

{pstd}
Zhong, ZhuoLin, School of Statistics and Data Science, Jiangxi University of Finance and Economics.{p_end}
{pstd}
Email: 2202520473@stu.jxufe.edu.cn{p_end}
{pstd}
The implementation is inspired by Shutter Zor's {cmd:oneclick} but is written independently in Mata.{p_end}

{pstd}
{it:Copyright (c) 2026 eStata. MIT License.}{p_end}
{pstd}
{it:Please cite this software if you use it in published work.}{p_end}
