{smcl}
{* 18Dec2026}{...}
{* 13Dec2026}{...}
{* 12Dec2026}{...}
{* 10Dec2026}{...}
{* 09Dec2026}{...}
{* 06Oct2026}{...}
{* 01Apr2026}{...}
{* 10Feb2026}{...}
{* 19Sep2025}{...}
{* 31Jul2025}{...}
{* 23Jul2025}{...}
{* 06Jun2025}{...}
{* 02Nov2024}{...}
{* 09Sep2024}{...}
{* 20Aug2024}{...}
{* 13May2024}{...}
{* 01May2024}{...}
{* 10Apr2024}{...}
{* 29Mar2024}{...}
{* 10Mar2021}{...}
{* 03Mar2021}{...}
{* 04Dec2017}{...}
{* 09Aug2016}{...}
{* 17Jun2016}{...}
{* 17sep2014}{...}
{* 06Aug2014}{...}
{* 24Mar2014}{...}
{* 11Feb2014}{...}
{cmd:help itsa}{right: ({browse "https://doi.org/10.1177/1536867X251322975":SJ25-1: st0389_11})}
{hline}

{title:Title}

{p2colset 5 13 15 2}{...}
{p2col :{hi:itsa} {hline 2}}Interrupted time-series analysis for single and multiple groups {p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 12 2}
{cmd:itsa} {depvar} [{indepvars}] {ifin} {weight}{cmd:,}
{cmdab:trp:eriod(}{it:{help datetime:datelist}}{cmd:)}
{cmd:lag(}{it:#} | {cmd:auto} [{cmd:, max(}{it:#}{cmd:)}]{cmd:)}
[{it:options}]


{pstd}
A dataset for a single panel must be declared to be time-series data by using
{cmd:tsset} {it:timevar}. When the dataset contains multiple panels, a
strongly balanced panel dataset using {cmd:tsset} {it:panelvar} {it:timevar}
must be declared. See {helpb tsset}.


{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{p2coldent:* {opt trp:eriod}{cmd:(}{it:{help datetime:datelist}}{cmd:)}}specify the time period(s) when the intervention begins (e.g. {cmd:trperiod(2020)} or {cmd:trperiod(2001q2)} or {cmd:trperiod(21jan2020 ; 08feb2020)})  {p_end}
{p2coldent:* {opt lag}{cmd:(}{it:#} | {cmd:auto} [{cmd:, max(}{it:#}{cmd:)}]{cmd:)}}specify the maximum lag to be considered, or select it automatically{p_end}
{synopt:{opt sing:le}}indicates that {cmd:itsa} will be used for a single-group analysis {p_end}
{synopt:{opt treat:id}{cmd:(#)}}specify the treated unit's identifier. Not required when only the treated unit is in the data
and {cmd:single} is specified {p_end}
{synopt:{opt cont:id}{cmd:(}{it:{help numlist:numlist}} | {cmd:auto)}}specify a list of identifiers to be used as control units in the multiple-group analysis, or {cmd:auto} to select them automatically; default is to use all{p_end}
{synopt:{opt pool}{cmd:({it:{help numlist:numlist}}})}restrict the candidate controls considered by {cmd:contid(auto)}; default is all nontreated units{p_end}
{synopt:{opt min:cont}{cmd:(#)}}minimum number of controls selected by {cmd:contid(auto)}{p_end}
{synopt:{opt max:cont}{cmd:(#)}}maximum number of controls selected by {cmd:contid(auto)}{p_end}
{synopt:{opt bal:ance}}display the pretreatment balance table in multiple-group analyses{p_end}
{synopt:{opt seas:on}{cmd:(auto} |{it:#} [{cmd:, period(}{it:#}{cmd:)}]{cmd:)}}add seasonal (sine and cosine) terms; the number of harmonics is chosen automatically or specified as {it:#}{p_end}
{synopt:{opt contid2}{cmd:({it:{help numlist:numlist}}})}specify a list of identifiers to be used as a second set of control units {p_end}
{synopt:{opt praisk}}fit a {helpb praisk} model for continuous dependent variables. Default is to fit a {helpb glm} model with Newey-West standard errors {p_end}
{synopt:{opt betark}}fit a {helpb betark} model for proportion or rate dependent variables that are greater than 0 and less than 1{p_end}
{synopt:{opt fig:ure}[{cmd:(}{it:{help twoway_options:twoway_options}}{cmd:)}]}produce an interrupted time-series plot. Specifying {cmd:figure} without options uses the default
graph settings {p_end}
{synopt:{opt low:ess}[{cmd:(#)}]}plot a lowess smoothed line of {it:depvar} on {it:timevar} on the figure; optionally specify the bandwidth{p_end}
{synopt:{opt ci}}plot the confidence interval(s) on the figure {p_end}
{synopt:{opt cf}}plot the counterfactual for the intervention period of a single-group ITSA on the figure {p_end}
{synopt:{opt shad:e}{cmd:(}{it:{help datetime:date1}} ; {it:{help datetime:date2}}{cmd:)}}plot a shaded area on the figure between two dates, separated by a semicolon (e.g. {cmd:shade(21jan2020 ; 08feb2020)}) {p_end}
{synopt:{opt smin}{cmd:(#)}}specify the minimum value displayed on {cmd:ylabel()} when {cmd:shade()} is specified {p_end}
{synopt:{opt smax}{cmd:(#)}}specify the maximum value displayed on {cmd:ylabel()} when {cmd:shade()} is specified {p_end}
{synopt:{opt posttr:end}}produce post-intervention trend estimates using {helpb lincom}, for the specified model {p_end}
{synopt:{opt repl:ace}}replace variables created by {cmd:itsa} if they already exist {p_end}
{synopt:{opt pre:fix}{cmd:(}{it:string}{cmd:)}}add a prefix to the names of variables created by {cmd:itsa}. Short prefixes are recommended {p_end}
{synopt:[{it:model_options}]}specify all available options for {helpb praisk}, {helpb betark}, or {helpb glm}, depending on model chosen {p_end}
{synoptline}
{p 4 6 2}* {opt trperiod()} and {opt lag()} are required. {p_end}
{pstd}
{it:indepvars} may contain factor variables; see {helpb fvvarlist}.{p_end}
{pstd}
{it:depvar} and {it:indepvars} may contain time-series operators; see {helpb tsvarlist}. {p_end}
{pstd}
{opt aweight}s are allowed only with the default {helpb glm} model (not with {cmd:praisk} or {cmd:betark}); see {helpb weight}. {p_end}
{pstd}
See {manhelp glm_postestimation R:glm postestimation},
{helpb praisk}, and {helpb betark} for features available after estimation.{p_end}
{p2colreset}{...}



{title:Description}

{pstd}
{cmd:itsa} estimates the effect of an intervention when the outcome variable
is ordered as a time series and a number of observations are available in both
preintervention and postintervention periods. The study design is generally
referred to as an interrupted time-series analysis (ITSA) because the
intervention is expected to interrupt the level or trend subsequent to its
introduction (Campbell and Stanley 1966; Glass, Willson, and Gottman 1975;
Shadish, Cook, and Campbell 2002).

{pstd}
{cmd:itsa} is a wrapper program for {helpb glm} by default, and produces
Newey-West standard errors to adjust for an error structure that is assumed
to be heteroskedastic and possibly autocorrelated up to some user-defined lag.
It can optionally be a wrapper for {helpb praisk}, which uses the generalized
least-squares method to estimate the parameters in a linear regression model
in which the errors are assumed to follow a {it:k}-order autoregressive process.
If the dependent variable is a proportion or rate (greater than 0 and less than 1),
the {helpb betark} option can be implemented as an alternative to glm with
family(binomial) and HAC standard errors.

{pstd}
{cmd:itsa} estimates treatment effects for (1) a single treatment unit
(with preintervention and postintervention observations), (2) a multiple-group
comparison (that is, the single treatment unit is compared to a control
group), and (3) a "three-group" ITSA, in which a treatment unit is compared
to two different sets of controls. Additionally, {cmd:itsa} can estimate treatment
effects for multiple sequential treatments. Because itsa is a wrapper for {helpb glm},
{helpb praisk}, and {helpb betark}, all available model options are allowed. {p_end}



{title:Options}

{phang}
{cmd:trperiod(}{it:datelist}{cmd:)} specifies the time period when the
intervention begins. The value(s) entered for time period(s) must be in the same
units as the panel time variable specified in {helpb tsset}. Dates should be
specified using the respective pseudofunction (see {helpb datetime:datetime}),
such as {cmd:trperiod(2020)} for a four-digit year, {cmd:trperiod(2019m11)} for
monthly data or {cmd:trperiod(20jan2021)} for daily data. Multiple periods
may be specified, separated by a semicolon, as {cmd:trperiod(2019m6 ; 2019m11)};
{cmd:trperiod() is required}.

{phang}
{cmd:lag(}{it:#} | {cmd:auto} [{cmd:, max(}{it:#}{cmd:)}]{cmd:)} specifies the maximum lag to be considered in the
autocorrelation structure. {cmd:lag() is required}. {it:#} must be >= 0 for the default model
and >= 1 when {cmd:praisk} or {cmd:betark} is specified.

{pmore}
{cmd:lag(auto)} selects the lag automatically from the data, using the Cumby-Huizinga test for
autocorrelation (Cumby and Huizinga 1992), as implemented in {helpb actest} (Baum and Schaffer 2013).
The test is applied to the residuals of the treated unit only, from the single-group model for the
treated unit (including any {it:indepvars} and seasonal terms) fit without any correction for
autocorrelation: the {cmd:glm} model with the specified {it:model_options} by default, ordinary least squares
when {cmd:praisk} is specified, and a fractional logit {cmd:glm} model when {cmd:betark} is specified.
At each lag {it:j}, the null hypothesis is that the residuals are a moving average process of order
{it:j}-1, against the alternative of autocorrelation at lag {it:j}; the per-lag statistics are identical
to those in the right-hand panel of {helpb actest} run after the same model. The selected lag is the last lag in
the unbroken run of lags, starting at lag 1, that are significant at the 5% level, so that isolated
significant lags further out are ignored. If lag 1 is not significant, the selected lag is 0 for the
default model and 1 when {cmd:praisk} or {cmd:betark} is specified.

{pmore}
By default, lags 1 to min(12, {it:T}/4) are tested, where {it:T} is the number of time periods for the
treated unit; {cmd:max(}{it:#}{cmd:)} sets the largest lag tested. The tested lags never reach the
seasonal lag: the largest lag is capped at one less than the seasonal period, which is taken from
{cmd:season()} when specified, and otherwise from the format of the time variable (11 for monthly, 3
for quarterly, 51 for weekly, 6 for daily, and 1 for half-yearly data). A table of the per-lag
statistics and the selected lag are displayed, and the selected lag, the last significant lag in the run,
the largest lag tested, and the table of statistics are returned in {cmd:r(lag)}, {cmd:r(lag_q)},
{cmd:r(lag_maxlag)}, and {cmd:r(lag_ac)}.

{pmore}
Because the Newey-West standard errors do not change the coefficients or the residuals, the lag is
selected in a single step. For {cmd:praisk} and {cmd:betark}, the AR innovation residuals of the
fitted model can be examined afterward ({cmd:predict} {it:newvar}{cmd:, ue} after {helpb praisk};
{cmd:predict} {it:newvar}{cmd:, rstandard} after {helpb betark}) to confirm that the selected order
has removed the autocorrelation.

{phang}
{cmd:single} indicates that {cmd:itsa} will be used for a single-group
analysis. Conversely, omitting {cmd:single} indicates that {cmd:itsa} is for
a multiple-group comparison.

{phang}
{cmd:treatid(}{it:#}{cmd:)} specifies the identifier of the single treated
unit under study when the dataset contains multiple panels. The value entered
must be in the same units as the panel variable specified in {cmd:tsset}
{it:panelvar timevar}; see {helpb tsset}.  When the dataset contains data for
only a single panel, {cmd:treatid()} must be omitted.

{phang}
{cmd:contid(}{it:numlist}{cmd:)} specifies a list of identifiers to be used as
control units in the multiple-group analysis. The values entered must be in
the same units as the panel variable specified in {cmd:tsset} {it:panelvar}
{it:timevar}; see {helpb tsset}. If {cmd:contid()} is not specified, all
nontreated units in the data will be used as controls.

{pmore}
{cmd:contid(auto)} selects the controls automatically. {cmd:itsa} searches for the
set of candidate units whose simple average most closely tracks the treated unit
over the preintervention period, on the scale of the specified model (for example,
the log of the controls' average under a Poisson GLM). The criterion penalizes the
difference in level, the drift in trend across the preintervention period, and the
remaining period-to-period discrepancies. When {it:indepvars} are specified, they
are balanced as well and together receive half of the total weight, shared equally
among them. A factor variable (for example, {cmd:i.region}) is expanded into an
indicator for each level and counts as one covariate, its share being split among
its levels; interactions are not used. Balancing on additional variables may come at the cost of a
poorer preintervention fit of {it:depvar}. To restrict the selection strictly to units sharing a characteristic
with the treated unit (for example, the same region), list those units in {cmd:pool()} instead. At least 6
nonmissing preintervention periods are required, and candidates with missing
preintervention data are excluded. A selection summary is displayed, and the
selected controls are returned in {cmd:r(contid)}.

{pmore}
In every multiple-group analysis (but not a three-group ITSA), {cmd:itsa} computes a
pretreatment balance table comparing the treated unit with the average of the
controls on {it:depvar} and {it:indepvars} (one row per level of a factor variable).
It reports the difference in level and in linear trend, both raw and standardized by
the pooled preintervention standard deviation (the trend as drift over the preintervention
period). Standardized values near 0 indicate good balance. The table is returned in {cmd:r(balance)}; specify {cmd:balance} to display it.

{phang}
{cmd:pool(}{it:numlist}{cmd:)} restricts the candidate controls considered by
{cmd:contid(auto)} to the listed units. By default, all nontreated units are candidates.

{phang}
{cmd:mincont(}{it:#}{cmd:)} and {cmd:maxcont(}{it:#}{cmd:)} set the minimum and
maximum number of controls that {cmd:contid(auto)} may select. By default, any
number from 1 to all candidates may be selected.

{phang}
{cmd:balance} displays the pretreatment balance table in a multiple-group analysis. Whether or not
{cmd:balance} is specified, the table is computed and returned in {cmd:r(balance)}.
{cmd:balance} has no effect in single-group or three-group analyses.

{phang}
{cmd:season(auto} |{it:#} [{cmd:, period(}{it:#}{cmd:)}]{cmd:)} adds pairs of sine and cosine
terms (harmonics) to the model to account for a seasonal pattern in {it:depvar}. The seasonal
period is taken from the format of the time variable: 12 for monthly, 4 for quarterly, 52 for
weekly, 2 for half-yearly, and 7 for daily data. {cmd:period(}{it:#}{cmd:)} specifies a different
period and is required for yearly and other time formats. {cmd:season(}{it:#}{cmd:)} adds {it:#}
harmonics, up to half the period. {cmd:season(auto)} chooses between 0 and 3 harmonics (or up to
half the period, if smaller) by the Bayesian information criterion (BIC), using only the treated
unit's preintervention data and the specified model (ordinary least squares when {cmd:praisk} is
specified). At least two full seasonal cycles before the intervention are required. If no seasonal
component is detected, a note is displayed and the model is fit without seasonal terms.

{pmore}
The terms are added as the variables {cmd:_sin1}, {cmd:_cos1}, {cmd:_sin2}, {cmd:_cos2}, ...
(with any {cmd:prefix()}); when the period is even, the highest possible harmonic has a cosine
term only. The terms are included in the counterfactual plotted by {cmd:cf}. In a multiple-group
analysis, the same terms apply to the treated unit and the controls, so they change the standard
errors of the treatment-effect estimates rather than the estimates themselves. A seasonal pattern
that differs between the treated unit and its controls indicates poorly matched controls (see
{cmd:contid(auto)}). The seasonal terms are not used by {cmd:contid(auto)} and are not shown in the
balance table. A summary of the seasonal component is displayed, and the period, the number of
harmonics, the names of the added variables, and (with {cmd:auto}) the BIC values are returned in
{cmd:r(season_period)}, {cmd:r(season_k)}, {cmd:r(season_vars)}, and {cmd:r(season_bic)}. When seasonal terms are
included in the model, the note on the {cmd:figure} indicates that the estimates are seasonally adjusted.

{phang}
{cmd:contid2(}{it:numlist}{cmd:)} specifies a list of identifiers to be used as
a second control group in a "three-group" ITSA. The values entered must be
in the same units as the panel variable specified in {cmd:tsset} {it:panelvar}
{it:timevar}; see {helpb tsset}.

{phang}
{cmd:praisk} specifies to fit a {helpb praisk} model. If {cmd:praisk} is
not specified, {cmd:itsa} will use {helpb glm} with Newey-West standard errors,
as the default model.

{phang}
{cmd:betark} specifies to fit a {helpb betark} model. This model is for dependent variables
that are a rate or proportion (greater than 0 and less than 1). {cmd:betark} is an alternative
to a fractional continuous model specified with GLM using family(binomial).


{phang}
{cmd:figure}[{cmd:(}{it:{help twoway_options:twoway_options}}{cmd:)}] produces
a line plot of the predicted {it:depvar} variable combined with a scatterplot
of the actual values of {it:depvar} over time. In a multiple-group analysis,
{cmd:figure} plots the average values of all controls used in the analysis
(more specifically, data for specified controls are collapsed and the monthly
observations are averaged). Specifying {cmd:figure} without options uses the
default graph settings.

{phang}
{cmd:lowess}[{cmd:(}{it:#}{cmd:)}] plots a lowess smoothed line of {it:depvar} on {it:timevar}.
Specifying {cmd:lowess} without an argument uses the default bandwidth of 0.8. Specifying
{cmd:lowess(}{it:#}{cmd:)} sets the bandwidth to {it:#}, where 0 < {it:#} {ul:<} 1.
Centered subsets of N*{it:#} observations, {it:N} = number of observations,
are used for calculating smoothed values for each point in the data except for
endpoints, where smaller, uncentered subsets are used. The greater the bandwidth,
the greater the smoothing.

{phang}
{cmd:ci} plots the confidence interval(s) on the {cmd:figure}. By default,
95% CIs are presented but can be changed by specifying {cmd:level()} as
a model option.

{phang}
{cmd:cf} plots the counterfactual for the intervention period in a single-group ITSA
on the {cmd:figure}. In a multiple-group ITSA, the control(s) serve as the counterfactual.

{phang}
{cmd:shade(}{it:date1} ; {it:date2}{cmd:)} plots a shaded area on the figure
between two dates, specified by the user and separated by a semicolon. The values
entered for time periods must be in the same units as the panel time variable
specified in {helpb tsset}. Dates should be specified using the respective
pseudofunction (see {helpb datetime:datetime}), such as {cmd:shade(2020 ; 2021)}
for a four-digit year, {cmd:shade(2019m11 ; 2020m3)} for monthly data or
{cmd:shade(20jan2021 ; 30jan2021)} for daily data. Shading may be helpful to
highlight a "washout" period before introduction of the intervention, or
to highlight some other event worthy of note.

{phang}
{cmd:smin(}{it:#}{cmd:)} specifies the minimum value of the {cmd:ylabel()} when the {cmd:shade()} option is
specified. {cmd:smin()} is most relevant when the user overrides the default {cmd:ylabel()} settings,
leaving the shading section misaligned with the bottom of the graph.

{phang}
{cmd:smax(}{it:#}{cmd:)} specifies the maximum value of the {cmd:ylabel()} when the {cmd:shade()} option is
specified. {cmd:smax()} is most relevant when the user overrides the default {cmd:ylabel()} settings,
leaving the shading section misaligned with the top of the graph.

{phang}
{cmd:posttrend} produces posttreatment trend estimates using {helpb lincom},
for the specified model. In the case of a single-group ITSA, one estimate is
produced. In the case of a multiple-group ITSA, an estimate is produced for
the treatment group, the control group, and the difference. In the case of
multiple treatment periods, a separate table is produced for each treatment
period. In the case of a three-group ITSA, an estimate is produced for each of the
three groups and for each pairwise difference.

{phang}
{cmd:replace} replaces variables created by {cmd:itsa} if they already exist. If
{cmd:prefix()} is specified, only variables created by {cmd:itsa} with the
same prefix will be replaced.

{phang}
{cmd:prefix(}{it:string}{cmd:)} adds a prefix to the names of variables
created by {cmd:itsa}. Short prefixes are recommended.

{phang}
{it:model_options} specify all available options for {helpb praisk} when the
{cmd:praisk} option is chosen, or for {helpb betark} when the {cmd:betark} option
is chosen; otherwise, all available options for {helpb glm} can be specified.



{title:Remarks}

{pstd}
Regression (with methods to account for autocorrelation) is the most commonly
used modeling technique in interrupted time-series analyses. When there is
only one group under study (no comparison groups), the regression model
assumes the following form (Simonton 1977a, 1977b; Huitema and McKean 2000;
Linden and Adams 2011):

{pmore}
Y_t = Beta_0 + Beta_1(T) + Beta_2(X_t) + Beta_3(TX_t) + ε {space 5}(1)

{pstd}
Here Y_t is the aggregated outcome variable measured at each equally spaced
time point t, T is the time since the start of the study, X_t is a dummy
(indicator) variable representing the intervention (preintervention periods 0,
otherwise 1), and TX_t is an interaction term between X_t and a sequentially
numbered variable starting in the period immediately following the intervention.

{pstd}
In the case of a single-group study, Beta_0 represents the intercept or
starting level of the outcome variable. Beta_1 is the slope or trajectory of
the outcome variable until the introduction of the intervention. Beta_2
represents the change in the level of the outcome that occurs in the period
immediately following the introduction of the intervention (compared with the
counterfactual). Beta_3 represents the difference between preintervention and
postintervention slopes of the outcome. Thus we look for significant p-values
in Beta_2 to indicate an immediate treatment effect, or in Beta_3 to indicate
a treatment effect over time (Linden and Adams 2011). However, single-group
ITSA models may provide misleading results, so multiple-group ITSA models
should be implemented whenever possible (Linden 2017b and 2017c).

{pstd}
When one or more control groups are available for comparison, the regression
model in (1) is expanded to include four additional terms (Beta_4 to Beta_7)
(Simonton 1977a, 1977b; Linden and Adams 2011):

{pmore} Y_t = Beta_0 + Beta_1(T) + Beta_2(X_t) + Beta_3(TX_t) +
Beta_4(Z) + Beta_5(ZT) + Beta_6(ZX_t) + Beta_7(ZTX_t) + ε {space 5}(2)

{pstd}
Here Z is a dummy variable to denote the cohort assignment (treatment or
control), and ZT, ZX_t, and ZTX_t are all interaction terms among previously
described variables. Now the coefficients Beta_0 to Beta_3 represent the
control group, and the coefficients Beta_4 to Beta_7 represent values of the
treatment group. More specifically, Beta_4 represents the difference in the
level (intercept) of the dependent variable between treatment and controls
prior to the intervention, Beta_5 represents the difference in the slope
(trend) of the dependent variable between treatment and controls prior to the
intervention, Beta_6 indicates the difference between treatment and control
groups in the level of the dependent variable immediately following
introduction of the intervention, and Beta_7 represents the difference between
treatment and control groups in the slope (trend) of the dependent variable
after initiation of the intervention compared with preintervention (akin to a
difference-in-differences of slopes).

{pstd}
The two parameters Beta_4 and Beta_5 play a particularly important role in
establishing whether the treatment and control groups are balanced on both the
level and the trajectory of the dependent variable in the preintervention
period. If these data were from a randomized controlled trial, we would
expect similar levels and slopes prior to the intervention. However, in an
observational study where equivalence between groups cannot be ensured, any
observed differences will likely raise concerns about the ability to draw
causal inferences about the relationship between the intervention and the
outcomes (Linden and Adams 2011). See Linden (2017a) for many
additional ITSA postestimation measures.

{pstd}
In the "three-group" ITSA design, the treated unit is compared to two
different sets of controls. For this design, the regression
model in (2) is expanded to include four additional terms (Beta_8 to Beta_11):

{pmore} Y_t = Beta_0 + Beta_1(T) + Beta_2(X_t) + Beta_3(TX_t) + Beta_4(Z1) + Beta_5(Z1T) + Beta_6(Z1X_t) + {p_end}
{pmore} {space 8} Beta_7(Z1TX_t) +  Beta_8(Z2) + Beta_9(Z2T) + Beta_10(Z2X_t) + Beta_11(Z2TX_t) + ε {space 15}(3)

{pstd}
Here Z1 is a dummy variable to denote the treatment unit and Z2 is a dummy variable to denote the control group 2.
Therefore, all variables and coefficients that include Z1 are equivalent to those in Model 2 and all variables and coefficients
that include Z2 compare control group 2 to control group 1. More specifically, Beta_8 represents the difference in the
level (intercept) of the dependent variable between control group 2 and control group 1 prior to the intervention,
Beta_9 represents the difference in the slope (trend) of the dependent variable between control group 2 and control group 1
prior to the intervention, Beta_10 indicates the difference between control group 2 and control group 1 in the level of the
dependent variable immediately following introduction of the intervention, and Beta_11 represents the difference between
control group 2 and control group 1 in the slope (trend) of the dependent variable after initiation of the intervention
compared with preintervention.

{pstd}
Beta_4 and Beta_5 compare the preintervention level and trend of the treatment group with control group 1; 
(Beta_4 - Beta_8) and (Beta_5 - Beta_9) compare the treatment group with control group 2; and Beta_8 and Beta_9 compare 
the two control groups. These comparisons can reveal preintervention differences but do not establish equivalence or 
confirm that the identifying assumptions hold. The treatment-versus-control-group-2 contrasts in level and slope change 
are (Beta_6 - Beta_10) and (Beta_7 - Beta_11), which can be estimated with {helpb lincom}.



{title:Examples}

{pstd}
There are four general scenarios in which {cmd:itsa} can be implemented: 1) a
single-group ITSA using data with only the one panel, 2) a single-group ITSA
in data where there are other panels, 3) a multiple-group ITSA where the treatment
unit is compared to a single control group, and 4) a "three-group" ITSA in
which the treatment unit is compared to two different sets of controls. The
examples below are described accordingly, using data from Abadie, Diamond, and
Hainmueller (2010) and Linden and Adams (2011):

{pstd}
{opt 1) Single-group ITSA in data with only one panel:}{p_end}

{pmore}
Load single panel data and declare the dataset as time series: {p_end}

{pmore2}{bf:{stata "use cigsales_single, clear":. use cigsales_single, clear}}{p_end}
{pmore2}{bf:{stata "tsset year": . tsset year}} {p_end}

{pmore}
We specify a single-group ITSA and 1989 as the first year of the intervention,
plot the results, and produce a table of the posttreatment trend estimates.
We then run {helpb actest} to test for autocorrelation over the past 12
periods.{p_end}

{phang3}{bf:{stata "itsa cigsale, single trperiod(1989) lag(1) fig posttrend": . itsa cigsale, single trperiod(1989) lag(1) fig posttrend}}{p_end}
{phang3}{bf:{stata "actest, lags(12)": . actest, lags(12)}}{p_end}

{pmore}
Same as above, but the lag is selected automatically with the Cumby-Huizinga test {p_end}

{phang3}{bf:{stata "itsa cigsale, single trperiod(1989) lag(auto) fig posttrend replace": . itsa cigsale, single trperiod(1989) lag(auto) fig posttrend replace}}{p_end}

{pmore}
Same as above but we now specify that the counterfactual for the intervention period be added to the graph {p_end}

{phang3}{bf:{stata "itsa cigsale, single trperiod(1989) lag(1) fig posttrend cf replace": . itsa cigsale, single trperiod(1989) lag(1) fig posttrend cf replace}}{p_end}

{pmore}
Same as above but we now specify that the confidence interval and lowess smoother be added to the graph {p_end}

{phang3}{bf:{stata "itsa cigsale, single trperiod(1989) lag(1) fig posttrend ci low replace": . itsa cigsale, single trperiod(1989) lag(1) fig posttrend ci low replace}}{p_end}

{pmore}
Now we use the rescaled outcome ({opt cigsale_scaled}) which lies between 0 and 1, and accordingly, we specify the binomial GLM family with logit link. We also add CIs to the graph {p_end}

{phang3}{bf:{stata "itsa cigsale_scaled, single trperiod(1989) lag(1) fig posttrend f(binomial) l(logit) replace ci": . itsa cigsale_scaled, single trperiod(1989) lag(1) fig posttrend f(binomial) l(logit) replace ci}} {p_end}
{phang3}{bf:{stata "actest, lags(12)": . actest, lags(12)}}{p_end}

{pmore}
Same as above but we now specify {cmd:betark} to fit a beta AR(1) model instead of a GLM {p_end}

{phang3}{bf:{stata "itsa cigsale_scaled, single trperiod(1989) lag(1) fig posttrend betark replace ci": . itsa cigsale_scaled, single trperiod(1989) lag(1) fig posttrend betark replace ci}}{p_end}

{pmore}
Now we use the rescaled count outcome ({opt cigsale_count}) which is a non-negative integer, and accordingly, we specify the poisson GLM family with log link. Additionally, we add CIs and a
lowess smoother to the graph {p_end}

{phang3}{bf:{stata "itsa cigsale_count, single trperiod(1989) lag(1) fig posttrend f(poisson) l(log) replace ci low": . itsa cigsale_count, single trperiod(1989) lag(1) fig posttrend f(poisson)l(log) replace ci low}}{p_end}
{phang3}{bf:{stata "actest, lags(12)": . actest, lags(12)}}{p_end}

{pmore}
We now specify two sequential treatment periods and shade the area between them on the graph, We also add the confidence interval and lowess smoother to the graph {p_end}

{phang3}{bf:{stata "itsa cigsale, single trperiod(1986; 1989) shade(1986; 1989) lag(1) fig posttrend ci low replace": . itsa cigsale, single trperiod(1986 ; 1989) shade(1986; 1989) lag(1) fig posttrend ci low replace}}{p_end}


{pstd}
{opt 2) Single-group ITSA in data with multiple panels:}{p_end}

{pmore}
Load multiple-panel data and declare the dataset as panel: {p_end}

{phang3}{bf:{stata "use cigsales, clear":. use cigsales, clear}}{p_end}
{phang3}{bf:{stata "tsset state year":. tsset state year}}{p_end}

{pmore}
We specify a single-group ITSA with California (state number 3 in the study)
as the treatment group and 1989 as the first year of the intervention, plot
the results with an added lowess smoother, and produce a table of the posttreatment trend estimates.
We then run {helpb actest} to test for autocorrelation over the past 12
periods.

{phang3}{bf:{stata "itsa cigsale, single treat(3) trperiod(1989) lag(1) fig low posttrend replace": . itsa cigsale, single treatid(3) trperiod(1989) lag(1) fig low posttrend replace}}{p_end}
{phang3}{bf:{stata "actest, lags(12)": . actest, lags(12)}}{p_end}

{pmore}
Same as above, but we now specify that the counterfactual for the intervention period be presented on the graph instead of the lowess smoother.

{phang3}{bf:{stata "itsa cigsale, single treat(3) trperiod(1989) lag(1) fig posttrend replace cf": . itsa cigsale, single treatid(3) trperiod(1989) lag(1) fig posttrend replace cf}}{p_end}

{pmore}
Same as above, but we now specify that CIs be presented on the graph instead of the cf or lowess smoother.

{phang3}{bf:{stata "itsa cigsale, single treat(3) trperiod(1989) lag(1) fig posttrend replace ci": . itsa cigsale, single treatid(3) trperiod(1989) lag(1) fig posttrend replace ci}}{p_end}

{pmore}
Now we specify {cmd:praisk} to fit an AR(1) model and compute robust standard errors. We also add CIs and a lowess smoother to the graph

{phang3}{bf:{stata "itsa cigsale, single treatid(3) trperiod(1989) posttr replace praisk lag(1) vce(robust) fig ci low":. itsa cigsale, single treatid(3) trperiod(1989) posttr replace praisk lag(1) vce(robust) fig ci low}} {p_end}

{pmore}
Here we specify two sequential treatment periods and shade the area between them, starting in 1982 and 1989 and specify
that {cmd:xlabel()} shows 5-year increments. We also add a lowess smoother to the graph.

{phang3}{bf:{stata "itsa cigsale, single treat(3) trperiod(1982; 1989) shade(1982; 1989) lag(1) fig low replace":. itsa cigsale, single treatid(3) trperiod(1982; 1989) shade(1982; 1989) lag(1) figure(xlabel(1970(5)2000)) low replace}}{p_end}

{pmore}
Here we specify shading, but manually override the {cmd:ylabel()} settings and specify a range between 0 and 140 in increments of 20. We now need to set the {cmd:smin()} value to 0
to align with the minimum value that we specified in {cmd:ylabel()}. If we do not specify {cmd:smin()}, the shaded section will not reach the bottom of the graph.

{phang3}{bf:{stata "itsa cigsale, single treat(3) trperiod(1989) shade(1988;1989) lag(1) fig(ylabel(0(20)140)) smin(0) repl":. itsa cigsale, single treatid(3) trperiod(1989) shade(1988;1989) lag(1) fig(ylabel(0(20)140)) smin(0) repl}}{p_end}

{pmore}
Here we limit the range of observations to the period 1975 to 1995 and add CIs to the graph.

{phang3}{bf:{stata "itsa cigsale if inrange(year, 1975, 1995), single treatid(3) trperiod(1982; 1989) lag(1) fig ci posttr repl":. itsa cigsale if inrange(year, 1975, 1995), single treatid(3) trperiod(1982; 1989) lag(1) fig ci posttr repl}}


{pstd}
{opt 3) Multiple-group ITSA:}{p_end}

{pmore}
We specify a multiple-group ITSA by omitting {cmd:single} and allowing all
other groups in the file to be used as control groups.{p_end}

{phang3}{bf:{stata "itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace":. itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace}}{p_end}

{pmore}
Same as above, but we add CIs and lowess smoother to the graph.

{phang3}{bf:{stata "itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace ci low":. itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace ci low}}{p_end}

{pmore}
Here we specify the ITSA model using weights described in Abadie et al. (2010) as {opt aweights} and estimate the weighted model. We also add a lowess smoother to the graph.

{phang3}{bf:{stata "itsa cigsale [aw=weights], treatid(3) trperiod(1989) replace lag(1) figure(xlabel(1970(5)2000)) posttrend low": . itsa cigsale [aw=weights], treatid(3) trperiod(1989) replace lag(1) figure(xlabel(1970(5)2000)) posttrend low}}{p_end}

{pmore}
We now indicate specific control groups to use in the analysis that were identified using {helpb itsamatch}. We add a lowess smoother to the graph

{phang3}{bf:{stata "itsa cigsale, treatid(3) trperiod(1989) contid(4 8 19) lag(1) replace figure(xlabel(1970(5)2000)) posttr low": . itsa cigsale, treatid(3) trperiod(1989) contid(4 8 19) lag(1) replace figure(xlabel(1970(5)2000)) posttr low}}

{pmore}
We now use a proportion outcome ({opt cigsale_scaled}) with the best single match identified using {helpb itsamatch}. We also add a lowess smoother to the graph.

{phang3}{bf:{stata "itsa cigsale_scaled, trperiod(1989) treatid(3) lag(1) contid(23) replace posttrend f(binomial) fig low": . itsa cigsale_scaled, trperiod(1989) treatid(3) lag(1) contid(23) replace posttrend f(binomial) fig low}}

{pmore}
Same as above but we now specify {cmd:betark} to fit a beta AR(1) model instead of a GLM.

{phang3}{bf:{stata "itsa cigsale_scaled, trperiod(1989) treatid(3) lag(1) contid(23) replace posttrend betark fig low": . itsa cigsale_scaled, trperiod(1989) treatid(3) lag(1) contid(23) replace posttrend betark fig low}}

{pmore}
Now we use the rescaled count version of the outcome ({opt cigsale_count}) with matches identified using {helpb itsamatch}. We also add CIs to the graph.

{phang3}{bf:{stata "itsa cigsale_count, trperiod(1989) treatid(3) lag(1) contid(4 8 19) replace posttrend f(poisson) fig ci": . itsa cigsale_count, trperiod(1989) treatid(3) lag(1) contid(4 8 19) replace posttrend f(poisson) fig ci}}

{pmore}
We now let {cmd:itsa} select the controls automatically, balancing on both {cmd:cigsale} and the covariate {cmd:retprice}. We also add a lowess smoother to the graph.

{phang3}{bf:{stata "itsa cigsale retprice, treatid(3) trperiod(1989) contid(auto) lag(1) replace fig posttrend low": . itsa cigsale retprice, treatid(3) trperiod(1989) contid(auto) lag(1) replace fig posttrend low}}{p_end}

{pmore}
Here we add a covariate {cmd:retprice} to the model and specify that estimates be computed at the 99% level. We also add CIs to the graph. One can see that, with the addition of covariates, the estimates are no longer linear.

{phang3}{bf:{stata "itsa cigsale retprice, treatid(3) trperiod(1989) lag(1) replace fig posttrend ci level(99)": . itsa cigsale retprice, treatid(3) trperiod(1989) lag(1) replace fig posttrend ci level(99)}}{p_end}

{pmore}
Here we specify two sequential treatment periods and shade the area between them on the graph. We also add CIs and lowess smoother.

{phang3}{bf:{stata "itsa cigsale, treatid(3) trperiod(1986; 1989) shade(1986 ; 1989) lag(1) replace fig posttr ci low": . itsa cigsale, treatid(3) trperiod(1986; 1989) shade(1986 ; 1989) lag(1) replace fig posttr ci low}}


{pstd}
{opt 4) "Three-group" ITSA:}{p_end}

{pmore}
We estimate a three-group ITSA by specifying the unit(s) assigned to the first control group {cmd:contid()} and specifying the unit(s) assigned
to the second control group {cmd:contid2()}. Here we assign Idaho and Montana to the first control group {cmd:contid(8 19)} and Colorado to the second control group
{cmd:contid2(4)}.  {p_end}

{phang3}{bf:{stata "itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace contid(8 19) contid2(4)":. itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace contid(8 19) contid2(4)}}{p_end}

{pmore}
Same as above but we now add a lowess smoother to better track the outcome over time amongst the groups. We specify {cmd:lowess(0.4)} to set the bandwidth to 0.4 to get better fits.  {p_end}

{phang3}{bf:{stata "itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace contid(8 19) contid2(4) low(0.4)":. itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttr repl contid(8 19) contid2(4) low(0.4)}} {p_end}

{pmore}
We now request confidence intervals instead of the lowess smoother.  {p_end}

{phang3}{bf:{stata "itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttrend replace contid(8 19) contid2(4) ci":. itsa cigsale, treatid(3) trperiod(1989) lag(1) fig posttr repl contid(8 19) contid2(4) ci}} {p_end}



{title:Output table}

{pstd}
{cmd:itsa} produces several variables, as defined under {cmd:Remarks} above.
Below is a cross reference to default names for those variables that appear in
the regression output tables (and used when {cmd:posttrend} is specified).
Variables starting with {cmd:_z} are added to the dataset only when a
multiple-group comparison is specified, and variables starting with {cmd:_z1}
and {cmd:_z2} are added to the dataset only when a "three-group" ITSA
is specified. {cmd:(trperiod)} is a suffix added to certain variables indicating
the start of the intervention period. This is particularly helpful for differentiating
between added variables when multiple interventions are specified. If the user specifies
a {cmd:prefix()}, it will be applied to all variables generated by {cmd:itsa}.

{synoptset 18}{...}
{synopt:Variable}Description{p_end}
{synoptline}
{synopt:{cmd:_}{it:depvar}}dependent variable{p_end}
{synopt:{cmd:_t}}time since start of study{p_end}
{synopt:{cmd:_x(trperiod)}}dummy variable representing the intervention periods (preintervention periods {cmd:0}, otherwise {cmd:1}){p_end}
{synopt:{cmd:_x_t(trperiod)}}interaction between {cmd:_x} and a sequentially numbered variable starting in the period immediately following the intervention{p_end}
{synopt:{cmd:_z}}dummy variable to denote the cohort assignment (treatment or control) in a multiple-group ITSA {p_end}
{synopt:{cmd:_z_x(trperiod)}}interaction of {cmd:_z} and {cmd:_x} in a multiple-group ITSA{p_end}
{synopt:{cmd:_z_x_t(trperiod)}}interaction of {cmd:_z} and {cmd:_x_t} in a multiple-group ITSA{p_end}
{synopt:{cmd:_z1}}dummy variable to denote the treatment unit in a three-group ITSA {p_end}
{synopt:{cmd:_z1_x(trperiod)}}interaction of {cmd:_z1} and {cmd:_x} in a three-group ITSA{p_end}
{synopt:{cmd:_z1_x_t(trperiod)}}interaction of {cmd:_z1} and {cmd:_x_t} in a three-group ITSA {p_end}
{synopt:{cmd:_z2}}dummy variable to denote the second control group in a three-group ITSA {p_end}
{synopt:{cmd:_z2_x(trperiod)}}interaction of {cmd:_z2} and {cmd:_x} in a three-group ITSA{p_end}
{synopt:{cmd:_z2_x_t(trperiod)}}interaction of {cmd:_z2} and {cmd:_x_t} in a three-group ITSA {p_end}
{synopt:{cmd:_s_}{it:depvar}{cmd:_pred}}predicted value generated after running {cmd:itsa} for a single group {p_end}
{synopt:{cmd:_m_}{it:depvar}{cmd:_pred}}predicted value generated after estimating {cmd:itsa} a multiple-group or three-group model {p_end}
{synoptline}
{p2colreset}{...}



{title:Acknowledgments}

{p 4 4 2}
I owe a tremendous debt of gratitude to Nicholas J. Cox for his never-ending
support and patience with me while originally developing {cmd:itsa}. I would
also like to thank Steven J. Samuels for initially creating the {cmd:posttrend} option
and helping with various other early improvements to {cmd:itsa}. Federico Tedeschi
found an error in the multiple-group or multiple-intervention posttrend
estimation. Nicola Orsini correctly noted that {cmd:_t} should start at 0,
rather than 1.



{title:References}

{phang}
Abadie, A., A. Diamond, and J. Hainmueller. 2010.
Synthetic control methods for comparative case studies: Estimating the
effect of California's tobacco control program.
{it:Journal of the American Statistical Association}
105: 493-505.

{phang}
Baum, C. F., and M. E. Schaffer. 2013.
actest: Stata module to perform Cumby-Huizinga general test for autocorrelation in time series.
Statistical Software Components S457668, Boston College Department of Economics.

{phang}
Campbell, D. T., and J. C. Stanley. 1966.
{it:Experimental and Quasi-Experimental Designs for Research.}
Chicago: Rand McNally.

{phang}
Cumby, R. E., and J. Huizinga. 1992.
Testing the autocorrelation structure of disturbances in ordinary least squares and instrumental variables regressions.
{it:Econometrica}
60: 185-195.

{phang}
Glass, G. V., V. L. Willson, and J. M. Gottman. 1975.
{it:Design and Analysis of Time-Series Experiments.}
Boulder, CO: Colorado Associated University Press.

{phang}
Huitema, B. E., and J. W. McKean. 2000.
Design specification issues in time-series intervention models.
{it:Educational and Psychological Measurement}
60: 38-58.

{phang}
Linden, A. 2015.
{browse "http://www.stata-journal.com/article.html?article=st0389":Conducting interrupted time series analysis for single and multiple group comparisons}.
{it:Stata Journal}.
15: 480-500.

{phang}
------. 2017a.
{browse "http://www.stata-journal.com/article.html?article=st0389_3":A comprehensive set of postestimation measures to enrich interrupted time-series analysis}.
{it:Stata Journal}
17: 73-88.

{phang}
------. 2017b.
Challenges to validity in single-group interrupted time series analysis.
{it:Journal of Evaluation in Clinical Practice}.
23: 413-418.

{phang}
------. 2017c.
Persistent threats to validity in single-group interrupted time series analysis with a crossover design.
{it:Journal of Evaluation in Clinical Practice}.
23: 419-425.

{phang}
------. 2018a.
Combining synthetic controls and interrupted time series analysis to improve causal inference in program evaluation.
{it:Journal of Evaluation in Clinical Practice}
24: 447-453.

{phang}
------. 2018b.
A matching framework to improve causal inference in interrupted time series analysis.
{it:Journal of Evaluation in Clinical Practice}
24: 408-415.

{phang}
------. 2018c.
Using permutation tests to enhance causal inference in interrupted time series analysis.
{it:Journal of Evaluation in Clinical Practice}
24: 496-501.

{phang}
------. 2022.
{browse "https://journals.sagepub.com/doi/full/10.1177/1536867X221083929": Erratum: A comprehensive set of postestimation measures to enrich interrupted time-series analysis}.
{it:Stata Journal}
22: 231-233.

{phang}
------. 2025.
{browse "https://journals.sagepub.com/doi/10.1177/01632787251361514": A comprehensive simulation study to evaluate the effect size and study length relationship in single-group interrupted time series analysis}.
{it:Evaluation & the Health Professions}

{phang}
------. 2026.
{browse "https://journals.sagepub.com/doi/10.1177/01632787261428159?int.sj-abstract.similar-articles.4": Power considerations for multiple-group (controlled) interrupted time series analysis: A comprehensive simulation Study}.
{it:Evaluation & the Health Professions}

{phang}
------. 2026.
{browse "https://doi.org/10.21203/rs.3.rs-8865851/v1": Adjustment for autocorrelation in multiple-group (controlled) interrupted time series analysis and its effect on power: A simulation study of the Newey-West and Prais-Winsten methods}.
Preprint. Research Square.

{phang}
------. 2026.
Multiple-group (controlled) interrupted time series analysis with higher-order autoregressive errors: A simulation study comparing Newey–West and Prais–Winsten methods.
{it:Journal of Statistical Computation and Simulation}
DOI: 10.1080/00949655.2026.2697351

{phang}
------. 2026.
{browse "https://doi.org/10.48550/arXiv.2603.17281": Improving causal inference in interrupted time series analysis: the triple difference design}.
Preprint. arXiv

{phang}
------. 2026.
{browse "https://arxiv.org/abs/2607.07914": Beta regression with autoregressive errors for interrupted time series analysis of proportion and rate outcomes: A simulation study}.
Preprint. arXiv

{phang}
Linden, A., and J. L. Adams. 2011.
Applying a propensity-score based weighting model to interrupted time
series data: Improving causal inference in program evaluation.
{it:Journal of Evaluation in Clinical Practice}
17: 1231-1238.

{phang}
Linden, A., and P. R. Yarnold. 2016.
Using machine learning to identify structural breaks in single-group
interrupted time series designs.
{it:Journal of Evaluation in Clinical Practice}
22: 855-859.

{phang}
Shadish, W. R., T. D. Cook, and D. T. Campbell. 2002.
{it:Experimental and Quasi-Experimental Designs for Generalized Causal Inference.}
Boston: Houghton Mifflin.

{phang}
Simonton, D. K. 1977a.
Cross-sectional time-series experiments: Some suggested statistical analyses.
{it:Psychological Bulletin}
84: 489-502.

{phang}
Simonton, D. K. 1977b. Erratum to Simonton. {it:Psychological Bulletin}
84: 1097.



{title:Author}

{pstd}Ariel Linden{p_end}
{pstd}Linden Consulting Group, LLC{p_end}
{pstd}alinden@lindenconsulting.org{p_end}



{title:Also see}

{p 4 13 2}
          Article: {it:Stata Journal}, volume 25, number 1: {browse "https://doi.org/10.1177/1536867X251322975":st0389_11},{break}
					{it:Stata Journal}, volume 24, number 4: {browse "https://doi.org/10.1177/1536867X241297954":st0389_10},{break}
					{it:Stata Journal}, volume 24, number 2: {browse "https://doi.org/10.1177/1536867X241258015":st0389_9},{break}
                    {it:Stata Journal}, volume 22, number 1: {browse "https://doi.org/10.1177/1536867X221083929":st0389_8},{break}
                    {it:Stata Journal}, volume 21, number 3: {browse "https://doi.org/10.1177/1536867X211045584":st0389_7},{break}
                    {it:Stata Journal}, volume 21, number 2: {browse "https://doi.org/10.1177/1536867X211025840":st0389_6},{break}
                    {it:Stata Journal}, volume 17, number 4: {browse "http://www.stata-journal.com/article.html?article=up0057":st0389_5},{break}
                    {it:Stata Journal}, volume 17, number 2: {browse "http://www.stata-journal.com/article.html?article=up0055":st0389_4},{break}
                    {it:Stata Journal}, volume 17, number 1: {browse "http://www.stata-journal.com/article.html?article=st0389_3":st0389_3},{break}
                    {it:Stata Journal}, volume 16, number 3: {browse "http://www.stata-journal.com/article.html?article=up0052":st0389_2},{break}
                    {it:Stata Journal}, volume 16, number 2: {browse "http://www.stata-journal.com/article.html?article=up0051":st0389_1},{break}
                    {it:Stata Journal}, volume 15, number 2: {browse "http://www.stata-journal.com/article.html?article=st0389":st0389}


{p 7 14 2}Help: {helpb glm}, {helpb newey}, {helpb praisk} (if installed), {helpb betark} (if installed), {helpb actest} (if installed),
{helpb itsamatch} (if installed), {helpb itsaperm} (if installed), {helpb power_itsa} (if installed), {helpb xtitsa} (if installed) {p_end}
