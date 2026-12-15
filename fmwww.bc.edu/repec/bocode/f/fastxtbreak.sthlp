{smcl}
{* *! version 1.2.0  11dec2026}{...}
{vieweralsosee "[TS] estat sbsingle" "help estat sbsingle"}{...}
{vieweralsosee "[TS] estat sbknown" "help estat sbknown"}{...}
{vieweralsosee "xtbreak (if installed)" "help xtbreak"}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col :{cmd:fastxtbreak} {hline 2}}Fast O(1) prefix-sum dynamic programming for Bai-Perron (1998, 2003) univariate structural breaks{p_end}
{p2colreset}{...}

{title:Syntax}

{p 8 16 2}
{cmd:fastxtbreak} {varname} {ifin} [{cmd:,} {it:options}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt :{opt m:axbreaks(#)}}maximum number of structural breaks; default is {cmd:maxbreaks(4)}{p_end}
{synopt :{opt t:rimming(real)}}minimum segment length fraction; default is {cmd:trimming(0.10)}{p_end}
{synopt :{opt d:atevar(varname)}}calendar date variable for formatted break dates{p_end}
{synopt :{opt l:ag(#)}}Newey-West HAC lag order for joint Wald test; default is {cmd:lag(10)}{p_end}
{synopt :{bf:trend}}allow breaks in both level and sequential linear trend (1, 2, ..., N){p_end}
{synopt :{bf:trendvar(}{it:varname}{bf:)}}allow breaks in both level and custom numeric trend variable{p_end}
{synopt :{opt detail}}display jump/slope magnitudes and 95% confidence intervals (mean model){p_end}
{synoptline}

{title:Description}

{pstd}
{cmd:fastxtbreak} estimates global Sum-of-Squared-Residuals (SSR) minimizing break dates
for multiple structural breaks in a univariate time series following Bai and Perron (1998, 2003).
By default, it estimates breaks in mean (level shifts). When {bf:trend} or {bf:trendvar()} is specified,
it estimates joint breaks in level and linear time trend without requiring the user to generate
auxiliary trend variables. Using O(1) closed-form prefix sums in Mata, {cmd:fastxtbreak} solves
large daily samples (e.g., N > 4,000) in around one second.

{title:Remarks}

{pstd}
Version 1.2.0 corrects three items in version 1.1.0.
{p_end}

{pstd}
The trend-model HAC Wald test includes the base trend, so {cmd:testparm}
tests equality of the regime slopes and intercepts.
{p_end}

{pstd}
Mean-model 95% confidence intervals use a full-sample Bartlett-kernel
HAC long-run variance. The squared jump is computed as a product, so the
interval width is correct when the jump is negative.
{p_end}

{pstd}
A jump of zero is reported as {cmd:95% CI: n/a}.
{p_end}

{pstd}
{cmd:fastxtbreak} is a specialized high-speed solver designed specifically for
{bf:univariate time-series structural breaks} in mean or linear trend. Whereas standard
regression-based dynamic programming evaluates segment SSRs in O(T^3) operations - which
becomes computationally prohibitive on high-frequency daily series with thousands of
observations - {cmd:fastxtbreak} uses cumulative prefix sums to compute every candidate
segment SSR in O(1) time (O(T^2) overall), yielding identical global SSR-minimizing
break dates in a fraction of a second.

{pstd}
For panel datasets ({cmd:xtset}), multivariate slope breaks with external covariates,
or formal sequential F(l+1|l) / UDmax critical-value tests, use {cmd:xtbreak} (if installed).

{title:Performance & Equivalence Benchmark}

{pstd}
For a univariate joint mean- and trend-break model, running:

{phang2}{cmd:. fastxtbreak tci, maxbreaks(2) trimming(0.15) datevar(date) trend detail}{p_end}

{pstd}
produces mathematically {bf:identical} break dates and minimized SSR as generating a separate
trend variable and running native {cmd:xtbreak}:

{phang2}{cmd:. gen double trend_var = _n}{p_end}
{phang2}{cmd:. xtbreak estimate tci trend_var, breaks(2) trimming(0.15) breakconstant}{p_end}

{pstd}
On the bundled example dataset restricted to N = 1,000 observations ({cmd:keep in 1/1000}),
both commands yield identical break indices ({cmd:165} and {cmd:807}) and minimized SSR
({cmd:18742.48}), while {cmd:fastxtbreak} completes in {bf:0.208 seconds} compared to
{bf:19.995 seconds} for {cmd:xtbreak} on the same machine - {bf:96 times faster} even though
{cmd:fastxtbreak} simultaneously solves m = 1 and m = 2 and computes the Newey-West HAC Wald test.
For larger samples (N > 2,000), {cmd:xtbreak} literally refuses to run or requires an
impractically long wait on an average home computer due to O(T^3) scaling and matrix limits,
whereas {cmd:fastxtbreak} solves the full N = 4,364 sample in around one second.

{title:Examples}

{pstd}
1. Load the bundled example dataset (daily Total Connectedness Index, N = 4,364),
taken from the Hong Kong Institute for Monetary and Financial Research (HKIMR) seminar
"Firm Level vs. Broad Market Integration under Stock Connect: Evidence and Policy Implications
for Reciprocal Listings" (Speakers: Joseph Fung and Matthew Yeung, 5 June 2026;
{browse "https://www.aof.org.hk/research/HKIMR/seminars/previous-seminars"}):

{phang2}{cmd:. use fastxtbreak_example.dta, clear}{p_end}
{phang2}{cmd:. tsset t}{p_end}

{pstd}
2. Estimate up to 4 endogenous structural breaks in mean:

{phang2}{cmd:. fastxtbreak tci, maxbreaks(4) trimming(0.075) datevar(date) detail}{p_end}

{pstd}
3. Estimate up to 4 endogenous structural breaks in both mean and linear trend:

{phang2}{cmd:. fastxtbreak tci, maxbreaks(4) trimming(0.075) datevar(date) trend detail}{p_end}

{pstd}
4. Reproduce the exact equivalence and runtime benchmark against {cmd:xtbreak}
(using high-numbered timers 91 and 92 so they do not collide with {cmd:xtbreak}'s internal timers):

{phang2}{cmd:. use fastxtbreak_example.dta, clear}{p_end}
{phang2}{cmd:. keep in 1/1000}{p_end}
{phang2}{cmd:. tsset t}{p_end}
{phang2}{cmd:. gen double trend_var = _n}{p_end}
{phang2}{cmd:. timer clear}{p_end}
{phang2}{cmd:. timer on 91}{p_end}
{phang2}{cmd:. fastxtbreak tci, maxbreaks(2) trimming(0.15) datevar(date) trend detail}{p_end}
{phang2}{cmd:. timer off 91}{p_end}
{phang2}{cmd:. timer on 92}{p_end}
{phang2}{cmd:. xtbreak estimate tci trend_var, breaks(2) trimming(0.15) breakconstant}{p_end}
{phang2}{cmd:. timer off 92}{p_end}
{phang2}{cmd:. timer list 91}{p_end}
{phang2}{cmd:. timer list 92}{p_end}

{title:Stored results}

{synoptset 15 tabbed}{...}
{p2col 5 15 19 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of observations{p_end}
{synopt:{cmd:r(F)}}Newey-West HAC joint F-statistic across regimes{p_end}
{synopt:{cmd:r(p)}}p-value of joint HAC F-statistic{p_end}

{p2col 5 15 19 2: Matrices}{p_end}
{synopt:{cmd:r(breaks)}}maxbreaks x maxbreaks matrix of optimal subsample break indices{p_end}
{synopt:{cmd:r(ssr)}}maxbreaks x 1 vector of minimized global SSR values{p_end}

{title:Citation}

{pstd}
If you use {cmd:fastxtbreak} in your research, please cite it as:

{pstd}
{bf:Suggested Citation}{p_end}
{phang2}
Matthew Yeung & Aaron Tao, 2026. "FASTXTBREAK: Stata module for fast O(1) prefix-sum dynamic programming estimation of multiple univariate structural breaks," Statistical Software Components S460025, Boston College Department of Economics.{p_end}

{title:References}

{pstd}
Bai, J., and P. Perron. 1998. Estimating and testing linear models with multiple structural changes. {it:Econometrica} 66: 47-78.{p_end}
{pstd}
Bai, J., and P. Perron. 2003. Computation and analysis of multiple structural change models. {it:Journal of Applied Econometrics} 18: 1-22.{p_end}
{pstd}
Ditzen, J., Y. Karavias, and J. Westerlund. 2025. Testing and estimating structural breaks in time series and panel data in Stata. {it:Stata Journal} 25(1): 126-162.{p_end}