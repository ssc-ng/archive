{smcl}
{* *! version 1.0.0  15dec2026}{...}
{vieweralsosee "xtxdiff" "help xtxdiff"}{...}
{vieweralsosee "xtxdiff methods" "help xtxdiff_methods"}{...}
{vieweralsosee "xtxdiffselect" "help xtxdiffselect"}{...}
{vieweralsosee "xtxdiffplot" "help xtxdiffplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] arima" "help arima"}{...}
{vieweralsosee "[TS] dfuller" "help dfuller"}{...}
{viewerjumpto "Syntax" "xdiffar##syntax"}{...}
{viewerjumpto "Description" "xdiffar##description"}{...}
{viewerjumpto "Options" "xdiffar##options"}{...}
{viewerjumpto "Interpreting the output" "xdiffar##output"}{...}
{viewerjumpto "Remarks" "xdiffar##remarks"}{...}
{viewerjumpto "Stored results" "xdiffar##results"}{...}
{viewerjumpto "Examples" "xdiffar##examples"}{...}
{viewerjumpto "References" "xdiffar##references"}{...}
{viewerjumpto "Author" "xdiffar##author"}{...}
{viewerjumpto "Also see" "xdiffar##alsosee"}{...}
{title:Title}

{phang}
{bf:xdiffar} {hline 2} Differencing estimators of a time-series AR(1) with Gaussian inference that is
uniform over stationary and unit-root cases (Han, Phillips & Sul 2011)

{pstd}{it:Pages:} {help xtxdiff} {c |} {help xtxdiff_methods:methods} {c |} {help xtxdiffselect}
{c |} {bf:xdiffar} {c |} {help xtxdiffplot}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xdiffar} {varname} {ifin} [{cmd:,} {it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt est:imator(name)}}{cmd:fae} (full aggregation, default), {cmd:pae} (partial aggregation) or
{cmd:lag} (single lag difference){p_end}
{synopt:{opt l(#)}}number of lag differences L aggregated by {cmd:pae} (default ceil(sqrt(n))), or the lag
difference l used by {cmd:lag} (default 1){p_end}
{synopt:{opt r:eps(#)}}simulation draws per grid point for the FAE interval; default {cmd:reps(1000)}{p_end}
{synopt:{opt gr:id(#)}}grid points for the FAE interval; default {cmd:grid(101)}{p_end}
{synopt:{opt seed(#)}}random-number seed for the FAE interval{p_end}
{synopt:{opt noci}}skip the simulated FAE interval{p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt notab:le}}suppress the table{p_end}
{synoptline}
{p 4 6 2}
The data must be {cmd:tsset}; the sample must be a single run of consecutive periods with at least 6
observations. With panel data, select one unit with {cmd:if}; for panels use {helpb xtxdiff}.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xdiffar} estimates rho in the AR(1) model y_t = mu + rho y_t-1 + e_t, with |rho| < 1 or rho = 1, by
the differencing estimators of Han, Phillips & Sul (2011). For a lag difference l, the equation in
differences

{p 12 12 2}
y_t - y_t-2-l = rho (y_t-1 - y_t-1-l) + error

{pstd}
has a regressor uncorrelated with the error, so the {it:single-lag estimator} rho_l (eq. 9) is consistent
and, unlike least squares, is asymptotically normal with the same formula whether or not rho = 1:
sqrt(n_l)(rho_l - rho) => N(0, 2(1+rho)/S_l(rho)), S_l(rho) = 1 + rho + ... + rho{c 94}(l-1) (eq. 10).
No Dickey-Fuller tables are needed.

{pstd}
Aggregating the single-lag equations gains efficiency. The {it:partial aggregation estimator} (PAE, eq. 18)
pools the lag differences l = 1, ..., L and keeps a uniform normal limit (eq. 19) when L grows more slowly
than n. The {it:full aggregation estimator} (FAE, eq. 12) pools every lag difference l = 1, ..., n-3; it is the
most efficient, with variance close to that of least squares for stationary rho and much smaller bias, but
its limit distribution is normal only for stationary rho and changes near unity. {cmd:xdiffar} therefore
builds the FAE confidence interval by inverting the FAE's sampling distribution, simulated at the sample size
on a grid of rho <= 1 (as Stock 1991 does for least squares); the interval is valid uniformly.

{pstd}
The OLS estimate (the conditional MLE with a constant) is shown for comparison: its normal interval is
not valid near a unit root and the estimate itself is biased downward in short series.


{marker options}{...}
{title:Options}

{phang}
{opt estimator(name)} chooses {cmd:fae}, {cmd:pae} or {cmd:lag}. The FAE is computed in O(n) operations
through the exact identity (13) of the paper, so long series are fast.

{phang}
{opt l(#)}: for {cmd:pae}, the number L of lag differences pooled (default ceil(sqrt(n)), a choice that
satisfies the rate condition of the paper); for {cmd:lag}, the lag difference l (default 1). It must lie
between 1 and n-3.

{phang}
{opt reps(#)}, {opt grid(#)} and {opt seed(#)} control the simulated FAE interval: at each of {opt grid()}
values of rho from max(-0.95, rho_hat - 8 s) to 1 the FAE is simulated {opt reps()} times at sample size n
(with Gaussian shocks and y_0 = 0), and the interval collects the grid values whose central level%
simulated range covers the estimate. Larger values give a smoother interval at a cost in time;
{opt noci} skips it.

{phang}
{opt level(#)} sets the confidence level; {opt notable} suppresses the table.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The first row gives the chosen estimator with its standard error (from eq. 10 or 19; not reported for the
FAE, whose limit is not normal at unity) and its interval. The second row gives OLS. An interval whose upper
end is 1 means a unit root cannot be rejected at that level. Because rho is restricted to rho <= 1 in the
FAE inversion, the FAE interval never exceeds 1; it is empty (missing) only if the estimate is far above any
value generated by rho <= 1, which signals an explosive series.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Which estimator.} Use the FAE for the point estimate (smallest bias and variance) and its simulated
interval for inference. Use the PAE when you want a closed-form standard error valid for all rho, for
example to report a t statistic. The single-lag estimator with l = 1 is the simplest and is mainly of
pedagogical interest; {cmd:xtxdiffplot lags} shows every rho_l, its interval and its weight in the FAE.

{pstd}
{bf:Unit root test.} The PAE t statistic (rho_PAE - 1)/s.e. is standard normal under rho = 1, so a one-sided
test rejects a unit root when it is below -1.645 at 5%. With the FAE, reject at level 2.5% one-sided (5%
two-sided interval) when the interval excludes 1.

{pstd}
{bf:Assumptions.} The shocks are martingale differences with constant variance; the model has an intercept
but no trend, and is AR(1). The simulated FAE interval assumes Gaussian shocks and a zero initial deviation;
it is robust to the intercept because every differencing estimator is invariant to adding a constant to y.

{pstd}
{bf:Checks.} The FAE through the identity (13) equals the direct aggregation over all lags to 7e-16; the
single-lag estimator equals {cmd:regress} on the differenced equation. In 200 simulated series of length 100,
the 95% FAE interval covered rho = 1 in 92.5% and rho = 0.9 in 94% of the samples; the PAE interval in 96.5%
and 95%. See {help xtxdiff_methods##validation:methods}.


{marker results}{...}
{title:Stored results}

{pstd}{cmd:xdiffar} stores the following in {cmd:e()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(rho)}}estimate of rho{p_end}
{synopt:{cmd:e(se)}}standard error (missing for the FAE){p_end}
{synopt:{cmd:e(lb)}, {cmd:e(ub)}}confidence interval{p_end}
{synopt:{cmd:e(rho_mle)}}OLS estimate{p_end}
{synopt:{cmd:e(se_mle)}}its standard error{p_end}
{synopt:{cmd:e(L)}}L ({cmd:pae}) or l ({cmd:lag}); 0 for the FAE{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{synopt:{cmd:e(reps)}}simulation draws per grid point (FAE){p_end}

{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xdiffar}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(depvar)}}variable{p_end}
{synopt:{cmd:e(estimator)}}{cmd:fae}, {cmd:pae} or {cmd:lag}{p_end}
{synopt:{cmd:e(tvar)}}time variable{p_end}
{synopt:{cmd:e(title)}}title{p_end}

{p2col 5 18 22 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}estimate{p_end}
{synopt:{cmd:e(V)}}variance (PAE and single lag){p_end}
{synopt:{cmd:e(lagest)}}rows l = 1..n-3: l, rho_l (eq. 9), its standard error (eq. 10), and its share of the
FAE weight{p_end}

{p2col 5 18 22 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker examples}{...}
{title:Examples}

{pstd}A near-unit-root series{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 2011}{p_end}
{phang2}{cmd:. set obs 200}{p_end}
{phang2}{cmd:. gen t = _n}{p_end}
{phang2}{cmd:. tsset t}{p_end}
{phang2}{cmd:. gen y = rnormal() in 1}{p_end}
{phang2}{cmd:. replace y = 0.95*L.y + rnormal() in 2/l}{p_end}

{phang2}{cmd:. xdiffar y, seed(1)}{p_end}
{phang2}{cmd:. xdiffar y, estimator(pae)}{p_end}
{phang2}{cmd:. display (e(rho) - 1) / e(se)}{p_end}
{phang2}{cmd:. xdiffar y, estimator(lag) l(1)}{p_end}
{phang2}{cmd:. xtxdiffplot lags}{p_end}

{pstd}One unit of a panel{p_end}
{phang2}{cmd:. webuse grunfeld, clear}{p_end}
{phang2}{cmd:. gen lninv = ln(invest)}{p_end}
{phang2}{cmd:. xdiffar lninv if company == 1, seed(1)}{p_end}


{marker references}{...}
{title:References}

{phang}
Han, C., Phillips, P. C. B. and Sul, D. 2011. Uniform asymptotic normality in stationary and unit root
autoregression. {it:Econometric Theory} 27: 1117-1151.
{browse "https://doi.org/10.1017/S0266466611000016":doi:10.1017/S0266466611000016}.{p_end}

{phang}
Stock, J. H. 1991. Confidence intervals for the largest autoregressive root in U.S. macroeconomic time series.
{it:Journal of Monetary Economics} 28: 435-459.
{browse "https://doi.org/10.1016/0304-3932(91)90034-L":doi:10.1016/0304-3932(91)90034-L}.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}


{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtxdiff}, {help xtxdiff_methods:xtxdiff methods}, {helpb xtxdiffselect}, {helpb xtxdiffplot}{p_end}
{psee}
{manhelp arima TS}, {manhelp dfuller TS}{p_end}
