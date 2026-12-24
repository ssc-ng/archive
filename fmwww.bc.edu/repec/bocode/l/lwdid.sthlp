{smcl}
{* *! version 3.7 18dec2026 Soo Jeong Lee and Jeffrey M. Wooldridge *}
{viewerjumpto "Syntax" "lwdid##syntax"}{...}
{viewerjumpto "Required options" "lwdid##required"}{...}
{viewerjumpto "Options" "lwdid##options"}{...}
{viewerjumpto "Description" "lwdid##description"}{...}
{viewerjumpto "Stored results" "lwdid##results"}{...}
{viewerjumpto "Examples" "lwdid##examples"}{...}
{viewerjumpto "Citation" "lwdid##citation"}{...}
{viewerjumpto "References" "lwdid##references"}{...}
{viewerjumpto "Authors" "lwdid##author"}{...}

{title:Title}

{p2colset 5 20 22 2}{...}
{p2col :{bf:lwdid} {hline 2}}Rolling difference-in-differences for small and large panels: Estimation, inference, and visualization{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{pstd}
{bf:Large-N estimation}{p_end}

{p 8 16 2}
{cmd:lwdid} {it:depvar} [{it:indepvars}]
[{cmd:if} {it:exp}] [{cmd:in} {it:range}]{cmd:,}
{cmd:ivar(}{it:id}{cmd:)}
{cmd:tvar(}{it:time}{cmd:)}
{cmd:gvar(}{it:cohort}{cmd:)}
{cmd:rolling(}{it:type}{cmd:)}
{cmd:method(}{it:method}{cmd:)}
[{it:options}]{p_end}

{pstd}
{bf:Small-N estimation}{p_end}

{p 8 16 2}
{cmd:lwdid} {it:depvar} [{it:indepvars}]
[{cmd:if} {it:exp}] [{cmd:in} {it:range}]{cmd:,}
{cmd:ivar(}{it:id}{cmd:)}
{cmd:tvar(}{it:time}{cmd:)}
{cmd:gvar(}{it:cohort}{cmd:)}
{cmd:rolling(}{it:type}{cmd:)}
{cmd:small} [{it:options}]{p_end}

{pstd}
Covariates are optional, should be time invariant, and may
use factor-variable notation.{p_end}

{marker required}{...}
{title:Required options}

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}

{synopt:{opt ivar(varname)}}Numeric or string panel identifier.{p_end}

{synopt:{opt tvar(varname)}}Numeric time variable.{p_end}

{synopt:{opt gvar(varname)}}Numeric treatment cohort variable
indicating the first treatment period. Must be constant within
each unit and measured on the same scale as {cmd:tvar()}.{break}
Treatment cohorts must be positive integers.
Never-treated units should be coded as 0 or missing.{break}
For quarterly or monthly seasonal adjustments, format both
{cmd:tvar()} and {cmd:gvar()} with {cmd:%tq} or {cmd:%tm},
respectively. See {help lwdid##dates:Examples 4 and 5}.{p_end}

{synopt:{opt rolling(type)}}Unit-specific transformation fitted
over the pre-treatment window.{break}
{cmd:demean} removes the mean.{break}
{cmd:detrend} removes a linear trend.{break}
{cmd:demeanq} and {cmd:detrendq} additionally adjust for quarter
of the year.{break}
{cmd:demeanm} and {cmd:detrendm} additionally adjust for month
of the year.{p_end}

{syntab:Estimation mode (specify one)}

{synopt:{opt method(ra|ipw|ipwra)}}Required for the large-N implementation:{break}
{cmd:ra} for regression adjustment{break}
{cmd:ipw} for inverse probability weighting{break}
{cmd:ipwra} for inverse probability weighted regression adjustment (doubly robust){break}
{cmd:ipw} and {cmd:ipwra} require covariates.{p_end}

{synopt:{opt small}} Required for the small-N implementation
(few treated or control units). Additive covariates are supported
for both common timing and staggered adoption. {p_end}

{synoptline}

{marker argsopts}{...}
{marker options}{...}
{title:Options}

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}

{syntab:Large-N only}

{synopt:{opt pre(#)}}Specifies the number of pre-treatment periods
used to construct the outcome transformation. By default, all
available pre-treatment periods are used.{break}
For example, {cmd:pre(1)} uses only the last pre-treatment period,
while {cmd:pre(3)} uses the last three pre-treatment periods.{break}
The minimum is 2 for {cmd:detrend}, 5 for {cmd:detrendq},
and 13 for {cmd:detrendm}.{p_end}
{synopt:{opt never}}Uses only never-treated units as controls;
by default, {cmd:lwdid} uses both never-treated and
not-yet-treated units.{p_end}
{synopt:{opt cluster(varname)}}Specifies the clustering level
for ATT(g,t) standard errors and multiplier-bootstrap inference.
By default, clustering is at the unit level.{p_end}
{synopt:{opt cond:itional}}Holds cohort-size weights and,
for RA and IPWRA with covariates, treated-group covariate means
fixed for inference. Retained for replication of earlier
inference procedures. Point estimates are unchanged.{p_end}
{synopt:{opt reps(#)}}Number of multiplier bootstrap
replications (default = 999).{p_end}
{synopt:{opt seed(#)}}Random-number seed for the bootstrap
(for reproducibility).{p_end}
{synopt:{opt cb}}Uses simultaneous confidence bands over all
estimated relative times r (pre- and post-treatment) in both
the event-study table and graph. By default, pointwise
confidence intervals are reported.{p_end}
{synopt:{opt ydot}}Saves the cohort-specific transformed
outcome variables for further analysis.{p_end}

{syntab:Small-N only}

{synopt:{opt vce(vartype)}}Alternative variance estimator
(e.g., {cmd:vce(hc3)}), recommended when the number of treated
units is sufficiently large. Requires at least two never-treated
units and two treated units in each cohort.{p_end}
{synopt:{opt ri}}Built-in randomization inference (RI) for the
overall effect (common timing only). For staggered adoption,
see the external {cmd:ritest} example below.{p_end}
{synopt:{opt rireps(#)}}Number of RI repetitions
(default = 999).{p_end}
{synopt:{opt riseed(#)}}Random-number seed for RI
(for reproducibility). The seed used is reported in the output
and stored in {cmd:e(riseed)}.{p_end}

{syntab:Graphs}

{synopt:{opt graph}}Displays graphical results.{break}
{bf:Large-N:} plots weighted ATT estimates by exposure time r.{break}
{bf:Small-N:} plots average transformed outcomes of treated
and control units in calendar time (common timing) or
exposure time (staggered adoption).{p_end}
{synopt:{opt gap}}{it:Small-N common timing only.}
Plots period-specific regression-adjusted gaps with pointwise
t-based confidence intervals. Requires {cmd:graph}.
Results are stored in {cmd:e(gap)} and {cmd:e(gap_level)}.{p_end}
{synopt:{opt gid(id)}}{it:Small-N common timing only.}
Selects a treated unit to plot (default: treated-group average).{p_end}
{synopt:{opt gopts(string)}}Additional {cmd:twoway} graph options
(applied to the main graph only).{p_end}
{synopt:{opt scheme(name)}}Specifies a Stata graph scheme
(e.g., {cmd:scheme(s2mono)} for monochrome output).{p_end}


{syntab:Reporting and storage}

{synopt:{opt level(#)}}Confidence level, in percent
(default = 95).{p_end}
{synopt:{opt attgt}}Displays disaggregated estimates.{break}
{bf:Large-N:} displays post-treatment ATT(g,t) estimates.{break}
{bf:Small-N, common timing:} displays all post-treatment
period-specific ATTs (default: up to 40 periods).{break}
{bf:Small-N, staggered adoption:} displays all estimable
post-treatment cohort-time ATTs.{break}
All estimable cell-level results are stored in {cmd:e(attgt)}
regardless of the display option.{p_end}
{synopt:{opt save(filename)}}Saves estimation results as a
Stata dataset, replacing existing files with the same names.{break}
{bf:Large-N:} saves aggregate and exposure-time estimates.
With {cmd:attgt}, cell-level estimates are saved separately
in {it:filename}{cmd:_attgt.dta}.{break}
{bf:Small-N:} saves the overall and period-specific estimates
(common timing) or cohort-time estimates (staggered adoption).{p_end}

{synoptline}

{marker description}{...}
{title:Description}

{pstd}
{cmd:lwdid} implements the transformation-based rolling difference-in-differences
estimators developed in Lee and Wooldridge (2026a, 2026b).
The command provides a unified implementation for both large-N and small-N
panel data settings under staggered treatment adoption and common timing.{p_end}

{pstd}
The central idea is to transform outcome variables within each unit to remove
pre-treatment means, trends, or seasonal components.
This within-unit transformation converts panel data into a series of
cross-sectional datasets, allowing treatment effects to be estimated
separately and subsequently aggregated (large-N), or estimated directly
after aggregating the transformed outcomes (small-N).{p_end}

{pstd}
{bf:Large-N implementation.}
ATT(g,t) is estimated for each cohort and period and aggregated,
with treated cohort-size weights, into WATT(r) and pre- and
post-treatment averages. Inference uses a multiplier bootstrap
of the influence functions. By default, inference accounts for
sampling variation in the estimated cohort-size weights and,
for RA and IPWRA with covariates, in the treated-group
covariate means.{p_end}

{pstd}
{bf:Small-N implementation.}
When the cross-sectional dimension is small, conventional large-N
inference may be unreliable. The {cmd:small} option invokes the
small-sample inference procedures developed in Lee and Wooldridge (2026b).
The overall treatment effect is estimated from a single cross-sectional
regression using never-treated units as controls, with t-based inference.{p_end}

{pstd}
Adding the {cmd:graph} option provides visualization of the
results within the same command.{p_end}

{pstd}
Details of the implementation are given in Hur, Lee, and Wooldridge (2026);
see also the {browse "https://github.com/Soo-econ/lwdid":lwdid GitHub repository}
for additional examples and documentation.{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:lwdid} stores the following results in {cmd:e()}.
Type {cmd:ereturn list} to view the stored results.{p_end}

{synoptset 24 tabbed}{...}
{synoptline}

{syntab:Scalars}

{synopt:{cmd:e(att)}}overall post-treatment ATT (large-N){p_end}
{synopt:{cmd:e(se_att)}}standard error of overall ATT (large-N){p_end}
{synopt:{cmd:e(N_attgt)}}number of estimated cohort-time cells (large-N){p_end}
{synopt:{cmd:e(N_dropped)}}number of excluded cohort-time cells (large-N){p_end}
{synopt:{cmd:e(reps)}}number of multiplier bootstrap replications (large-N){p_end}
{synopt:{cmd:e(cb_crit)}}simultaneous critical value (large-N){p_end}

{synopt:{cmd:e(N)}}number of observations in the overall regression (small-N){p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom (small-N){p_end}
{synopt:{cmd:e(N_tr)}}number of treated units in the overall regression (small-N){p_end}
{synopt:{cmd:e(N_unt)}}number of never-treated units in the overall regression (small-N){p_end}
{synopt:{cmd:e(N_total)}}total number of units in the overall regression (small-N){p_end}

{synopt:{cmd:e(K)}}last pre-treatment time index (small-N, common timing){p_end}
{synopt:{cmd:e(tpost1)}}first post-treatment time index (small-N, common timing){p_end}
{synopt:{cmd:e(p_ri)}}two-sided RI p-value, with {cmd:ri}{p_end}
{synopt:{cmd:e(riseed)}}random-number seed used for RI{p_end}
{synopt:{cmd:e(gap_level)}}confidence level for gap estimates
(small-N, common timing), with {cmd:graph gap}{p_end}

{syntab:Macros}

{synopt:{cmd:e(cmd)}}{cmd:lwdid}{p_end}
{synopt:{cmd:e(depvar)}}outcome variable{p_end}
{synopt:{cmd:e(controls)}}specified covariates, if any{p_end}
{synopt:{cmd:e(rolling)}}transformation type{p_end}
{synopt:{cmd:e(method)}}estimation method: {cmd:ra}, {cmd:ipw}, or {cmd:ipwra} (large-N){p_end}
{synopt:{cmd:e(ci_default)}}default interval type ({cmd:pointwise}) (large-N){p_end}
{synopt:{cmd:e(ci_display)}}reported interval type for WATT(r) (large-N){p_end}
{synopt:{cmd:e(ifagg)}}inference type: {cmd:unconditional} or {cmd:conditional} (large-N){p_end}
{synopt:{cmd:e(gid)}}selected treated unit, if specified (small-N, common timing){p_end}

{syntab:Matrices}

{synopt:{cmd:e(b)}}coefficient vector.{break}
Large-N: pre- and post-treatment averages ({cmd:Pre_avg} and
{cmd:Post_avg}), when available, and exposure-time estimates.{break}
Small-N: overall effect ({cmd:Post_avg}) only.{p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix of {cmd:e(b)}{p_end}
{synopt:{cmd:e(attgt)}}cohort-time estimates; for large-N,
includes both pre- and post-treatment estimates.
Columns: {cmd:cohort time ryear att se N_tr N_unt N_total}{p_end}
{synopt:{cmd:e(watt)}}exposure-time estimates with counts of
contributing cohorts and distinct treated and comparison units
(large-N); columns:
{cmd:ryear watt se N_cohorts N_unique_tr N_unique_unt}{p_end}
{synopt:{cmd:e(attgt_dropped)}}cohort-time cells for which ATT(g,t)
could not be estimated, if any (large-N);
columns: {cmd:cohort time ryear reason}{p_end}
{synopt:{cmd:e(gap)}}period-specific regression-adjusted gaps
for both pre- and post-treatment periods
(small-N, common timing), with {cmd:graph gap};
columns: {cmd:cohort time ryear gap se ci_lw ci_up df_r}{p_end}
{synopt:{cmd:e(cohort_att)}}cohort-specific post-treatment ATTs
(small-N, staggered adoption); columns:
{cmd:cohort att se N_tr N_unt N_total}{p_end}

{synoptline}



{marker examples}{...}
{title:Examples}

{pstd}
These examples assume that the appropriate panel is in memory.
Replace the variable names with those in your data.{p_end}

{pstd}
{bf:Example 1. Large-N estimation with regression adjustment}{p_end}

{phang2}{cmd:. lwdid y, ivar(id) tvar(year) gvar(first_treat) ///}{break}
{cmd:    rolling(demean) method(ra) seed(12345) graph}{p_end}

{pstd}
{bf:Example 2. Simultaneous confidence bands and graph customization}{p_end}

{phang2}{cmd:. lwdid y x1 x2, ivar(id) tvar(year) gvar(first_treat) ///}{break}
{cmd:    rolling(detrend) method(ipwra) seed(12345) graph cb ///}{break}
{cmd:    save(myresult) scheme(s2mono) ///}{break}
{cmd:    gopts(ytitle("WATT(r)") xtitle("Exposure time (r)") ///}{break}
{cmd:          title("Treatment effects by exposure time"))}{p_end}


{pstd}
{bf:Example 3. Accessing cohort-time and exposure-time estimates}{p_end}

{phang2}{cmd:. lwdid y, ivar(id) tvar(year) gvar(first_treat) ///}{break}
{cmd:    rolling(detrend) method(ra) seed(12345) attgt}{p_end}
{phang2}{cmd:. matrix list e(attgt)}{p_end}
{phang2}{cmd:. matrix list e(watt)}{p_end}
{phang2}{cmd:. scalar post_att = _b[Post_avg]}{p_end}

{marker dates}{...}
{pstd}
{bf:Example 4. Quarterly data with seasonal adjustment}{p_end}

{pstd}
Convert the time and treatment cohort variables to Stata quarterly
dates, leaving the cohort date missing for never-treated units
whose {cmd:first_year} is coded as 0 or missing.{p_end}

{phang2}{cmd:. generate qdate = yq(year, quarter)}{p_end}
{phang2}{cmd:. generate gq = yq(first_year, first_quarter) ///}{break}
{cmd:    if first_year > 0 & first_year < .}{p_end}
{phang2}{cmd:. format qdate gq %tq}{p_end}
{phang2}{cmd:. lwdid y, small ivar(id) tvar(qdate) gvar(gq) ///}{break}
{cmd:    rolling(detrendq) attgt graph}{p_end}

{pstd}
{bf:Example 5. Monthly data with seasonal adjustment}{p_end}

{pstd}
Similarly, convert the time and treatment cohort variables
to Stata monthly dates.{p_end}

{phang2}{cmd:. generate mdate = ym(year, month)}{p_end}
{phang2}{cmd:. generate gm = ym(first_year, first_month) ///}{break}
{cmd:    if first_year > 0 & first_year < .}{p_end}
{phang2}{cmd:. format mdate gm %tm}{p_end}
{phang2}{cmd:. lwdid y, small ivar(id) tvar(mdate) gvar(gm) ///}{break}
{cmd:    rolling(detrendm) graph}{p_end}


{marker ritest}{...}
{pstd}
{bf:Example 6. Randomization inference with staggered adoption (small-N)}{p_end}

{pstd}
For staggered adoption, randomization inference can be implemented
using the community-contributed command {cmd:ritest} (Heß 2017),
provided that the treatment assignment mechanism justifies
the permutations. Code never-treated units as 0.{p_end}

{phang2}{cmd:. ssc install ritest}{p_end}
{phang2}{cmd:. ritest first_treat _b[Post_avg], cluster(id) ///}{break}
{cmd:    reps(999) seed(12345) nodots: ///}{break}
{cmd:    lwdid y x, small ivar(id) tvar(year) gvar(first_treat) ///}{break}
{cmd:    rolling(demean)}{p_end}

{marker gapexample}{...}
{pstd}
{bf:Example 7. Small-N common timing with gap plots and randomization inference}{p_end}

{pstd}
The {cmd:gap} option plots pre- and post-treatment
regression-adjusted gaps with pointwise confidence intervals,
while {cmd:ri} performs randomization inference for the
overall treatment effect.{p_end}

{phang2}{cmd:. lwdid y, small ivar(id) tvar(year) gvar(first_treat) ///}{break}
{cmd:    rolling(detrend) graph gap scheme(s2mono) ///}{break}
{cmd:    ri riseed(349139) rireps(999)}{p_end}

{phang2}{cmd:. matrix list e(gap)}{p_end}
{phang2}{cmd:. display e(p_ri)}{p_end}


{marker citation}{...}
{title:Citation}

{pstd}
Lee, S. J., and Wooldridge, J. M. (2026a),
"A Simple Transformation Approach to Difference-in-Differences Estimation for Panel Data," forthcoming in
{browse "https://doi.org/10.1080/07350015.2026.2683047":{it:Journal of Business & Economic Statistics}}.

{pstd}
Lee, S. J., and Wooldridge, J. M. (2026b),
"Simple Approaches to Inference with Difference-in-Differences Estimators with Small Cross-Sectional Sample Sizes,"
Working paper. Available at {browse "https://dx.doi.org/10.2139/ssrn.5325686":SSRN 5325686}.

{pstd}
Hur, E. K., Lee, S. J., and Wooldridge, J. M. (2026),
"Rolling Difference-in-Differences Estimation for Small and Large Panels,"
Working paper. Available at {browse "https://dx.doi.org/10.2139/ssrn.6502558":SSRN 6502558}.

{marker references}{...}
{title:References}

{pstd}
Heß, S. (2017), "Randomization Inference with Stata: A Guide and Software,"
{it:Stata Journal} 17(3), 630-651.

{marker author}{...}
{title:Authors}

    Soo Jeong Lee
    Southern Illinois University
    {browse "mailto:soojeong.lee@siu.edu":soojeong.lee@siu.edu}

    Jeffrey M. Wooldridge
    Michigan State University
    {browse "mailto:wooldri1@msu.edu":wooldri1@msu.edu}
