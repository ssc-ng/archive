{smcl}
{* version 1.15.2  29dec2026}{...}
{cmd:help reliabci}
{hline}

{title:Title}

{p 4 16 2}
    {hi:reliabci} {hline 2} Computes and plots confidence intervals of coefficient omega or
alpha of a scale and of omega or alpha if an item is removed from the scale{p_end}


{title:Syntax}

    {cmd:reliabci} {varlist} {ifin} [, {it:options}]

    {cmd:reliabci}, {opt mat:rix(matname)} {opt n(#)} [{it:options}]

{pstd}
{cmd:by} is allowed with raw data; see {manhelp by D}.


{synoptset 22 tabbed}{...}
{synopthdr:options}
{synoptline}
{synopt :{opt om:ega}}calculate coefficient omega; the default{p_end}
{synopt :{opt al:pha}}calculate coefficient alpha instead of omega{p_end}
{synopt :{opt mat:rix(matname)}}use variance-covariance or correlation matrix {it:matname} instead of raw data{p_end}
{synopt :{opt n(#)}}number of cases on which {it:matname} is based; required with {cmd:matrix()}{p_end}
{synopt :{opt a:sis}}take sign of each item as is{p_end}
{synopt :{opth rev:erse(varlist)}}reverse exactly these items; implies {cmd:asis}{p_end}
{synopt :{opt i:tem}}display the effects of removing an item from the scale{p_end}
{synopt :{opt s:td}}standardize items in the scale to mean 0, variance 1{p_end}
{synopt :{opt l:evel(#)}}confidence level for confidence intervals{p_end}
{synopt :{opth ci:type(reliabci##citype:citype)}}type of interval, i.e., how the limits are
calculated from the standard error; default is {cmd:logit} for omega and {cmd:bonett} for alpha{p_end}
{synopt :{cmd:vce(}{help reliabci##vce:{it:vcetype}}{cmd:)}}type of standard error used for this interval:
{cmd:robust} (default with raw data), {cmd:normal} (default with {cmd:matrix()}), or {cmd:bootstrap}{p_end}
{synopt :{opt lb0}}set negative lower bound of confidence intervals to 0{p_end}
{synopt :{cmdab:minv:alid}[{cmd:(}{help reliabci##minvalid:{it:rule}}{cmd:)}]}include cases with a minimum number of
valid items; default is complete cases only; {cmd:nv} is a synonym{p_end}
{synopt :{opt sb:rown(#)}}additionally project the coefficients to {it:#} items (Spearman-Brown formula){p_end}
{synopt :{opt g:raph}}plot coefficients and confidence intervals of scale and if item removed{p_end}
{synopt :{cmd:meta(}{it:filename}{cmd:,} {it:...}{cmd:)}}save the results in a data set for a meta-analysis{p_end}
{synopt :{cmdab:byg:raph}[{cmd:(}{it:options}{cmd:)}]}plot coefficients and confidence intervals of all groups in one graph; only with {cmd:by}{p_end}
{synopt :{opth icol:or(colorstyle)}}color of dots and CIs of items in the graph; default is {cmd:navy}{p_end}
{synopt :{opth scol:or(colorstyle)}}color of diamond, CI, and dashed line of the scale; default is {cmd:cranberry}{p_end}
{synopt :{opth bcol:or(colorstyle)}}color of the shaded area; default is {cmd:gs15}{p_end}
{synopt :{it:graph options}}options of {helpb twoway options}{p_end}
{synoptline}

{marker citype}{...}
{synoptset 22 tabbed}{...}
{synopthdr:citype}
{synoptline}
{syntab:Omega}
{synopt :{opt lo:git}}delta method on the logit scale; the default{p_end}
{synopt :{opt wa:ld}}delta method, symmetric interval{p_end}
{synopt :{opt pe:rcentile}}bootstrap percentiles; only with {cmd:vce(bootstrap)}{p_end}
{syntab:Alpha}
{synopt :{opt bo:nett}}delta method on the scale ln(1 - alpha) (Bonett); the default{p_end}
{synopt :{opt fi:sher}}Fisher confidence intervals; implies {cmd:vce(normal)}{p_end}
{synopt :{opt fe:ldt}}Feldt confidence intervals; implies {cmd:vce(normal)}{p_end}
{synopt :{opt je:ffreys}}Jeffreys confidence intervals; implies {cmd:vce(normal)}{p_end}
{synopt :{opt pe:rcentile}}bootstrap percentiles; only with {cmd:vce(bootstrap)}{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:reliabci} calculates coefficient omega (McDonald, 1999) or, with option {cmd:alpha},
coefficient (Cronbach's) alpha of the items in {varlist} and its confidence
interval. Optionally, the coefficients and confidence intervals if one of the items is
removed are calculated and plotted.

{pstd}
By default, cases with missing values on any of the items are deleted listwise; with
{cmd:minvalid()}, cases with a minimum number of valid items are included (see
{help reliabci##missing:Missing values}). The coefficients if an
item is removed are based on the same cases as the coefficient of the scale. They may differ
from the results obtained if the command is run without this item, because fewer cases may
then be excluded.

{pstd}
{it:Note the difference from Stata's} {helpb alpha}: by default, {cmd:alpha} includes cases with missing values, even if only
one item is valid; {cmd:reliabci} includes complete cases only. If values are missing, the results therefore
differ. The same alpha is obtained by

        {cmd:reliabci} {it:varlist}{cmd:, alpha}                 =  {cmd:alpha} {it:varlist}{cmd:, casewise}
        {cmd:reliabci} {it:varlist}{cmd:, alpha minvalid(}{it:#}{cmd:)}     =  {cmd:alpha} {it:varlist}{cmd:, min(}{it:#}{cmd:)}
        {cmd:reliabci} {it:varlist}{cmd:, alpha minvalid(1)}     =  {cmd:alpha} {it:varlist}

{pstd}
Coefficient omega is based on a model with one factor and uncorrelated errors, estimated
by maximum likelihood (the same model as {helpb factor:factor, ml factors(1)}). With loadings {it:l} and error
variances {it:t}, omega = (sum of {it:l})^2 / ((sum of {it:l})^2 + sum of {it:t}). A
likelihood-ratio test of the one-factor model and the RMSEA with its 90% confidence interval are
displayed. In large samples, the test becomes significant even if the misfit is trivial; the RMSEA is
then more informative. As a rule of thumb, values up to about .05 indicate a close and up to about .08 a
reasonable fit, whereas models with values above .1 should not be used (Browne & Cudeck, 1992, p. 239). With few items,
the RMSEA is often too high even if the model fits well. If one factor does not fit or
errors are correlated, omega can be misleading (see {help reliabci##facets:Scales with facets}). Omega requires at least three items, omega
if item removed at least four. Omega can also be calculated with {helpb sem} and
{helpb nlcom} (see Baldwin, 2019, pp. 340-341).

{pstd}
Coefficient alpha is calculated by {helpb alpha}. If the average interitem covariance (or
correlation) is negative, {cmd:alpha} sets alpha to missing.

{pstd}
For both coefficients, items are reversed if {helpb alpha} reverses them, unless
{cmd:asis} or {cmd:reverse()} is specified. A note is displayed if the loading of an item in the model for
omega contradicts its sign.


{marker remarks}{...}
{title:Remarks}

{pstd}
Remarks are presented under the following headings:

        {help reliabci##omegaalpha:Omega or alpha?}
        {help reliabci##facets:Does one factor fit? Scales with facets}
        {help reliabci##std:Standardized or unstandardized items?}
        {help reliabci##sbrown:Number of items (Spearman-Brown)}
        {help reliabci##missing:Missing values}
        {help reliabci##which:Which confidence interval?}
        {help reliabci##reversal:Reversed items and weak scales}
        {help reliabci##groups:Results for groups}
        {help reliabci##metaanalysis:Meta-analysis}

{marker omegaalpha}{...}
{pstd}
{bf:Omega or alpha?}

{pstd}
For typical scales, omega and alpha hardly differ. Both equal the reliability of the sum
score if there is one factor, errors are uncorrelated, and all items have the same
(unstandardized) loading. If the loadings differ, alpha is too low, whereas omega is
still correct. The difference is usually small compared with the width of the confidence
interval, but it can be substantial for scales with few items and very different
loadings. The following results are based on fictitious scales with known reliability
({it:n} = 300):

        Scale                                          true   alpha   omega
        {hline 67}
        six items, loadings .55 to .75                 .822    .821    .822
        four items, loadings .90 .85 .30 .25           .696    .632    .696
        four items, best item with largest SD          .848    .663    .848
        six items, two pairs of correlated errors      .712    .804    .806
        {hline 67}

{pstd}
A clear difference between omega and alpha is a reason to look at the loadings and the
standard deviations of the items. As the last scale shows, omega is not superior if
errors are correlated: both coefficients are too high. However, the test of the one-factor
model that is displayed with omega can indicate such problems (in the example,
chi2(9) = 167). In large samples, this test also becomes significant if the misfit is
unimportant.

{marker facets}{...}
{pstd}
{bf:Does one factor fit? Scales with facets}

{pstd}
Both coefficients assume that the items measure one construct. A high coefficient does not
show that this is the case. Therefore, check the RMSEA of the one-factor model before
interpreting omega; if you report alpha, run {cmd:reliabci} without option {cmd:alpha} as well.

{pstd}
A poor fit often means that the scale consists of several correlated facets (subscales). Omega
and alpha then do not separate the facets from measurement error. For example, for a fictitious scale
of nine items in three facets that correlate .49 (loadings of .70 within the facets), omega and
alpha are .80 and the RMSEA is .16. In fact, 85% of the variance of the sum score is due to the
general factor and the facets together (omega total) and 63% to the general factor alone
(hierarchical omega or omega-h).

{pstd}
If one factor does not fit, there are two options:

{phang2}
o  Use a separate score for each facet and run {cmd:reliabci} for the items of each facet. This is
advisable if the facets correlate only moderately.

{phang2}
o  If a total score of all items is needed, do not report the results of {cmd:reliabci} but
omega total (the reliability of the total score) and omega-h. Both require a model with
several factors, which can be estimated with {helpb sem} (see Flora, 2020, for an overview of the
different omega coefficients).

{pstd}
The facets should be based on theory. If they have been found by an exploratory factor analysis,
confirm them with other data. With three items, the one-factor model always fits perfectly
({it:df} = 0) and thus cannot be tested; no RMSEA is available. If a scale consists of several facets with three items each, the
fit can only be tested for all facets together, using a model with one factor for each facet (see {helpb sem}).

{pstd}
The graph and the results of option {cmd:item} do not show whether a scale has facets: items may form groups only
because their loadings differ, and equally strong facets remain invisible. Do not remove items before checking
the RMSEA.

{marker std}{...}
{pstd}
{bf:Standardized or unstandardized items?}

{pstd}
The coefficient should describe the score that is actually used. The question is thus not
which coefficient is higher but how the score is calculated:

{phang2}
o  If the score is the sum or mean of the {it:original} items, use unstandardized items
(the default), or the {it:covariance} matrix with {cmd:matrix()}. This is the usual case
if all items have the same response format.

{phang2}
o  If the items are {it:standardized} before they are summed or averaged, use option
{cmd:std}, or the {it:correlation} matrix with {cmd:matrix()}. This is advisable if the
items have different response formats or units, because otherwise the items with the
largest variances dominate the score.

{pstd}
If the items have the same response format and similar standard deviations, the results
hardly differ. If they differ clearly, the standard deviations of the items are very
different. In this case, first decide how the score should be calculated, and then report
the coefficient that belongs to it. Do not report a coefficient for standardized items if
the score is the sum of the original items.

{pstd}
Note that standardization depends on the sample: scores of standardized items are not
directly comparable between samples or with published norms or cut-off values, which
usually refer to the original items. If only a correlation matrix has been published,
only the coefficient for standardized items can be calculated; if the standard deviations
are known as well, the covariance matrix can be reconstructed (see
{help reliabci##rsd:Examples}).

{pstd}
If the items have different response formats and the score is based on the original items,
omega should be preferred: in simulations with items of 5 and 11 categories in turn, alpha
was .035 to .050 lower than the true reliability, whereas omega was correct.

{pstd}
The SSC command {cmd:omegacoef} (Shaw, 2021) calculates omega for standardized items. To obtain the same result, use
option {cmd:std}.

{marker sbrown}{...}
{pstd}
{bf:Number of items (Spearman-Brown)}

{pstd}
Omega and alpha increase with the number of items. With {opt sbrown(#)}, the coefficients that a scale of {it:#} items
of the same average quality would have are displayed in addition. If {it:x} is the coefficient of {it:k} items and
{it:c} = {it:#}/{it:k}, the projected value is {it:c*x}/(1 + ({it:c} - 1)*{it:x}). There are three main applications:

{phang2}
o  {it:Comparison of scales of different length.} Use the same number for all scales, e.g., {cmd:sbrown(1)}, the
reliability of a typical single item. For alpha with {cmd:std}, this is the average interitem correlation.

{phang2}
o  {it:Effect of removing an item.} Omega or alpha if an item is removed is based on one item less and thus is usually
lower, even if the item is as good as the others. Specify the number of items in the scale together with
{cmd:item} or {cmd:graph}, e.g., {cmd:sbrown(6)} for six items. The result of the scale is then unchanged, and all others are
projected to six items. If a value is about the same as that of the scale, the decrease is only due to the
smaller number of items. If it is lower, the item is better than the average of the items; if it is higher, the item is
worse than the average.

{phang2}
o  {it:Planning.} The coefficient that can be expected if the scale is lengthened or shortened.

{pstd}
In every scale with items of different quality, some items are worse than the average. This alone is not
a reason to remove them: as long as the actual coefficient decreases, the item contributes to the reliability
of the scale. Small differences from the coefficient of the scale can be due to sampling error, especially in small
samples; an item should not be removed for this reason alone. The confidence intervals are based on the same cases; whether they overlap is not a test of the
difference.

{pstd}
{it:Use the projected values to judge items only if the one-factor model fits} (see
{help reliabci##facets:Scales with facets}). If a scale has facets, the "average item" is a mixture of the facets, and the
factor is dominated by the strongest facet. Items of the other facets then appear to be worse than the average, although they
may be good items of their own facet. In this case, analyze the items of each facet separately.

{pstd}
The mean of the projected values if an item is removed is usually close to the value of the scale, but single values need not
be. If the values form two groups, one above and one below the value of the scale, this can be due to facets, but also to
items of different quality in a scale with one factor. The RMSEA helps to distinguish between the two.

{pstd}
Always report the coefficient of the actual scale; it is the one that describes the score used.

{marker missing}{...}
{pstd}
{bf:Missing values}

{pstd}
The coefficient should describe the score that is actually used. If a score is only calculated for cases without
missing values, the default (listwise deletion) is correct. Often, however, a mean score is also calculated if some
items are missing, e.g., if at least two thirds of the items, but no fewer than three, are valid. Then, two things
change:

{phang2}
o  {it:Which cases?} The coefficient should be based on all cases that obtain a score. This is the purpose of
{cmd:minvalid()}; use the same rule for the score (option {cmd:minvalid()} of the SSC package {cmd:scores}, see
{help reliabci##score:Examples}).

{phang2}
o  {it:How many items?} The mean of six valid items is less reliable than the mean of eight. The main results always refer
to a score of all items. If cases with missing values are included, the approximate coefficient of the actual score is
displayed in addition. It is projected to the average number of valid items (harmonic mean) by the Spearman-Brown formula.
It is somewhat too high if the means of the items are very different, because the score then also depends on which items are missing.

{pstd}
{it:Scenario 1: few missing values, negligible effect.} In most surveys, only few cases have missing values. Then it hardly
matters which cases are used, and the default is recommended: it is simple, there is one number of cases, and
all types of confidence intervals are available. Example: in the ISRD3 study (Enzmann et al., 2024; nine
items on self-control, 35 countries, about 5% of the cases incomplete), alpha based on cases with at least six valid
items differed from alpha based on complete cases by at most .004 in each country. This is less than the
sampling error.

{pstd}
{it:Scenario 2: many missing values, minvalid() advisable.} If many cases are incomplete, listwise deletion wastes
information, and the complete cases may be a selective group. {cmd:minvalid()} is advisable especially if

{phang2}
o  a substantial part of the cases is excluded (as a rough guide, more than 10%; {cmd:reliabci} displays the
percentage and then suggests {cmd:minvalid}),

{phang2}
o  a single item is missing much more often than the others, or

{phang2}
o  missing values probably depend on the trait that is measured.

{pstd}
The following results are based on simulated samples ({it:n} = 500, eight items with four categories, at least six valid
items required). "True" is omega of all cases with at least six valid items; the other columns show the average
estimates and, in parentheses, their average errors (root mean squared errors):

      Missing values            complete   true      complete   minvalid(6)
                                   cases           cases only
      {hline 69}
      few, at random                 87%   .791   .791 (.015)   .791 (.014)
      many, at random                53%   .791   .790 (.020)   .790 (.015)
      many, depending on trait       52%   .769   .753 (.027)   .766 (.017)
      one item, 50% missing          44%   .791   .758 (.041)   .785 (.016)
      {hline 69}

{pstd}
If in doubt, specify {cmd:minvalid} and compare the coefficient with that of the complete cases, which is displayed as
well. If both are similar, missing values are not a problem.

{pstd}
Do not replace missing values by the mean of the valid items of a person before calculating omega or alpha: the
coefficients are then too high.

{marker which}{...}
{pstd}
{bf:Which confidence interval?}

{pstd}
The following recommendations are based on simulations with continuous items and with Likert
items with 4 to 7 categories (see the report {it:reliabci_simulation_report.pdf}, an ancillary
file of this package: type {cmd:ssc install reliabci, all replace} to copy it to the current
directory). The table shows the percentage of 95% confidence intervals that
contained the true value (Likert items, {it:n} = 100; bootstrap: 5 categories only):

        Skewness of items     alpha   alpha    omega   omega    omega
                             normal  robust   normal  robust   bootstrap
        {hline 65}
        0 (symmetric)          95.2    94.2     95.2    94.6     95.3
        1                      92.7    93.5     92.5    94.2     96.1
        2                      84.8    90.6     84.3    92.9     95.1
        0 to 2                 94.6    93.4     94.1    94.0     94.8
        {hline 65}

{phang2}
o  {cmd:vce(robust)}, the default, is recommended in general. If the items are skewed in the same
direction, intervals based on normal theory are too narrow, and larger samples do not
help. With symmetric items, robust intervals are only slightly too narrow in small
samples.

{phang2}
o  {cmd:vce(bootstrap)} is recommended for omega if {it:n} is not larger than about 100. For
alpha, it hardly differs from {cmd:vce(robust)}.

{phang2}
o  {cmd:vce(normal)} is sufficient if the items are clearly symmetric. With {cmd:matrix()}, it is
the only type available; the intervals are too narrow if the items are skewed in the same
direction.

{phang2}
o  If the items are severely skewed, robust intervals for alpha are still somewhat too narrow
if {it:n} is smaller than about 250.

{pstd}
None of the intervals takes into account that the data may be clustered (e.g., pupils in
schools).

{marker reversal}{...}
{pstd}
{bf:Reversed items and weak scales}

{pstd}
In weak scales (alpha of about .50 or less) and small samples, items may be reversed by chance,
which inflates both coefficients. Thus, always check whether the reversal of an item makes
sense. It is preferable to decide on the direction of the items by their content: name the
items to be reversed in {cmd:reverse()}, or use {cmd:asis} if no item is to be reversed.

{pstd}
To calculate the score, items must be reversed within their response range. The SSC package {cmd:scores} is
recommended for this (see {help reliabci##score:Examples}): its option {cmd:reverse()} reverses the items, and its option
{cmd:minvalid()} specifies how many items must have valid values. By default, {cmd:scores} requires only one valid
item, whereas {cmd:reliabci} requires all items; therefore, specify the same rule for both programs (see
{help reliabci##missing:Missing values}). Do not use {cmd:alpha, generate()} for the score of
unstandardized items if items are reversed: it multiplies them by -1, so that the mean is no
longer within the range of the response categories. This does not affect the coefficients.

{pstd}
Omega is not recommended for very weak scales in small samples:
in simulations with a true value of .30 and {it:n} = 50, it was too high, and in 44% of the
samples no confidence interval was available.

{marker groups}{...}
{pstd}
{bf:Results for groups}

{pstd}
With {cmd:by}, the scale is analyzed separately in each group. The results of all groups are displayed in
one table, using value labels if available. If {cmd:item} or {cmd:graph} is specified, the detailed results of each group are
displayed first. Groups that cannot be analyzed, e.g., because of too few cases, are listed below the
table.

{pstd}
The signs of the items are determined in each group as well; if they differ between groups, the
scores are not comparable, and a note is displayed. To prevent this, specify the items to be reversed in all
groups with {cmd:reverse()}, or use {cmd:asis}. If {cmd:graph} is specified, a graph is created for each group; the graphs are
named {it:reliabci1}, {it:reliabci2}, etc., or by {cmd:name()} followed by the number of the group. An
additional graph named {it:reliabci_groups} (or {cmd:name()} followed by {it:_groups}) shows the results of all
groups. Use {cmd:bygraph} instead of {cmd:graph} to create this graph only, which is
recommended if there are many groups.

{marker metaanalysis}{...}
{pstd}
{bf:Meta-analysis}

{pstd}
With option {cmd:meta()}, the results are saved in a data set that is ready for Stata's {helpb meta} commands: one row for
each group with {cmd:by}, otherwise one row. With {cmd:append}, results of several data sets or studies can be collected in
one file. The data in memory are not changed. The commands for the meta-analysis are displayed; {helpb preserve} and
{cmd:restore} keep the data in memory while the saved file is analyzed; see also {help reliabci##meta:Examples}.

{pstd}
The analysis uses the scale on which the confidence intervals are symmetric: logit(omega) or ln(1 - alpha). The
transformations {cmd:invlogit} and {cmd:efficacy} convert the results back to omega and alpha.

{pstd}
A meta-analysis of reliabilities is only meaningful if the coefficients refer to the same scale and the one-factor model
fits; the RMSEA is saved as well. If the number of items differs between the studies, use the same option {opt sbrown(#)} for
all; the projected coefficients are then saved.

{pstd}
The mean describes a typical group; unlike the coefficient of the pooled data, it is not dominated by large groups and does
not depend on differences between the means of the groups. The prediction interval shows which values can be expected in a
comparable new group. The heterogeneity I2 is usually high if the groups are large. The test of theta = 0 is not
of interest: it tests whether omega is .5 or alpha is 0.

{pstd}
The commented do-file {it:example_meta_reliabci.do} and the data {it:isrd3_selfcontrol.dta} (self-control items of the ISRD3
study, 35 countries; Enzmann et al., 2024) are ancillary files of this package. To copy them to the current directory, type:

{phang2}
{cmd:. ssc install reliabci, all replace}{p_end}

{pstd}
To run the do-file, type:

{phang2}
{cmd:. do example_meta_reliabci.do}{p_end}


{title:Options}

{phang}
{opt omega} (the default) and {opt alpha} select the coefficient.

{phang}
{opt matrix(matname)} specifies that the variance-covariance matrix {it:matname} of
the items be used instead of raw data. The matrix must be symmetric and positive
semidefinite (for omega: positive definite); its column names are used as item
names. {it:varlist}, {cmd:if}, and {cmd:in} are not allowed. If all diagonal elements are
1, it is treated as a correlation matrix and option {cmd:std} is used automatically. The
data in memory are unchanged.

{phang}
{opt n(#)} specifies the number of cases on which {it:matname} is based. It is
required with {cmd:matrix()} and must be larger than the number of items.

{phang}
{opt asis} specifies that the sign of each item be taken as presented in the data. The
default is to reverse the scorings for any item that enters negatively.

{phang}
{opth reverse(varlist)} specifies that exactly the items in {it:varlist} be reversed; the signs of all other items are
taken as presented in the data, i.e., {cmd:asis} is implied. (In {helpb alpha}, by contrast, the signs of the other items are
still determined by the data.) With {cmd:matrix()}, use the column names of the matrix. The data are not changed: to
calculate a score, use option {cmd:reverse()} of {cmd:scores} (see {help reliabci##reversal:Reversed items}). A note is displayed if the loading of
an item in the model for omega contradicts its sign.

{phang}
{opt item} specifies that the effects of removing an item from the scale be displayed. The
item-test and item-rest correlations are displayed as well, for omega together with the
standardized factor loadings.

{phang}
{opt std} standardizes the items. It should be used if the score is calculated from
standardized items, see {help reliabci##std:Standardized or unstandardized items?}

{phang}
{opt level(#)} specifies the confidence level, as a percentage. The default is
{cmd:level(95)} or whatever is set by {helpb set level}.

{phang}
{opt citype(citype)} and {opt vce(vcetype)} are two different settings that are combined: {cmd:vce()} selects the standard
error, {cmd:citype()} the scale on which the limits are calculated from it. The default with raw data
is thus {cmd:citype(logit) vce(robust)} for omega and {cmd:citype(bonett) vce(robust)} for alpha. For alpha, {cmd:citype(bonett)}
always uses the transformation ln(1 - alpha) of Bonett (2002); his original interval, which also uses his standard
error for normally distributed items, is obtained by {cmd:citype(bonett) vce(normal)}. The heading of the output states
both, e.g., "95% CI (Bonett, robust)". {cmd:citype(percentile)} does not use a standard error, but the percentiles of
the bootstrap estimates; {cmd:fisher}, {cmd:feldt}, and {cmd:jeffreys} always assume normally distributed items.

{marker vce}{...}
{phang}
{opt vce(robust)} calculates the confidence intervals with standard errors that do not
assume normally distributed items. It is the default with raw data, except for
{cmd:citype(fisher)}, {cmd:citype(feldt)}, and {cmd:citype(jeffreys)}. For omega, a sandwich
estimator is used, for alpha the asymptotically distribution-free method (Yuan et al., 2003;
Maydeu-Olivares et al., 2007) with the transformation ln(1 - alpha) of {cmd:citype(bonett)}. It
requires raw data and thus is not allowed with {cmd:matrix()}. The coefficients and the test of
the one-factor model are not affected; the test and the RMSEA still assume normally distributed items.

{phang}
{opt vce(normal)} calculates the confidence intervals with standard errors that assume
normally distributed items. It is the default with {cmd:matrix()} and with
{cmd:citype(fisher)}, {cmd:citype(feldt)}, and {cmd:citype(jeffreys)}.

{phang}
{cmd:vce(bootstrap} [{cmd:,} {opt reps(#)} {opt seed(#)}]{cmd:)} draws {it:#} samples of cases with
replacement (default 2000, at least 50) and calculates the coefficients in each of them; the
same samples are used for the scale and if an item is removed. With {cmd:citype(logit)} and
{cmd:citype(bonett)}, the standard deviation of the transformed bootstrap estimates is used
as standard error; with {cmd:citype(percentile)}, the limits are percentiles of the bootstrap
estimates. {cmd:citype(fisher)}, {cmd:citype(feldt)}, and {cmd:citype(jeffreys)} are not
allowed. The signs of the items are those of the original sample. The bootstrap requires raw data.

{pmore}
{cmd:citype(percentile)} is not recommended in general: percentile intervals do not correct for the bias and skewness of the
distribution and tend to be too low (see Yuan et al., 2003, who recommend BCa intervals for alpha). The default type of
interval is preferable with {cmd:vce(bootstrap)} as well.

{pmore}
To obtain reproducible results, specify {cmd:seed()}. The results do not depend on the order of
the data, so that it is not necessary to use {helpb set sortseed}. With {cmd:by}, the same seed is
used in each group.

{phang}
{opt lb0} sets negative lower bounds of confidence intervals to 0.

{marker minvalid}{...}
{phang}
{cmd:minvalid}[{cmd:(}{it:rule}{cmd:)}] includes cases with missing values if a minimum number of items is valid (see
{help reliabci##missing:Missing values}). {it:rule} is one of

{p2colset 9 30 32 2}{...}
{p2col :{cmd:minvalid(}{it:#}{cmd:)}}at least {it:#} valid items, e.g., {cmd:minvalid(6)}{p_end}
{p2col :{cmd:minvalid(}{it:f}{cmd:,} {it:#}{cmd:)}}at least the fraction {it:f} (less than 1) of the items, rounded up, but no
fewer than {it:#} items; {it:#} is 3 if omitted{p_end}
{p2col :{cmd:minvalid}}the same as {cmd:minvalid(2/3, 3)}: six of eight items, but all of three items{p_end}
{p2colreset}{...}

{pmore}
{cmd:nv} can be used instead of {cmd:minvalid} in all three forms, as in {cmd:scores}.

{pmore}
Each covariance is based on all cases with valid values of both items. Alpha is identical to the result of {helpb alpha}
with option {opt min(#)}. The robust and bootstrap standard errors take the missing values into account. The coefficients if an
item is removed are based on the same cases as the coefficient of the scale. The option requires raw data and is not allowed with
{cmd:vce(normal)}, {cmd:citype(fisher)}, {cmd:citype(feldt)}, and {cmd:citype(jeffreys)}. If cases with missing
values are included, the test of the one-factor model and the RMSEA are based on complete cases only.

{phang}
{opt sbrown(#)} additionally displays the coefficients and confidence intervals projected to {it:#} items by the Spearman-Brown
formula (Brown, 1910, p. 299; Spearman, 1910, p. 281); {it:#} must be positive. With {cmd:item}, the coefficients of the scale and if an item is
removed are projected to the same number of items; they should only be used to judge items if the one-factor model fits. With {cmd:graph}, the projected values are plotted. With {cmd:by},
the table of the results contains an additional column. If {it:#} is the number of items in the scale, the coefficient of the
scale is unchanged; it is then not displayed again. See {help reliabci##sbrown:Number of items}.

{phang}
{opt graph} plots the coefficients and confidence intervals of the scale and if the
respective item is removed. The scale is shown with a diamond; the dashed vertical line
marks its coefficient and the shaded area its confidence interval. Reversed items are
marked with an asterisk.

{phang}
{cmd:meta(}{it:filename}{cmd:,} {cmd:replace}|{cmd:append} [{opt l:abel(text)}]{cmd:)} saves the results in the Stata data set
{it:filename}, ready for {helpb meta}; the data in memory are not changed. {cmd:replace} creates a new
file or overwrites an existing one, {cmd:append} adds the results to an existing file created by {cmd:reliabci}. Results of omega
and alpha cannot be combined. {cmd:label()} specifies the name of the study; the default is the names of the first and last
item. With {cmd:by}, the names of the groups are used, preceded by {it:text} if specified. {cmd:meta()} requires
the default type of confidence interval ({cmd:logit} or {cmd:bonett}) and is not allowed with {cmd:lb0}. The variables
are {cmd:study}, {cmd:est} (omega or alpha), {cmd:lb}, {cmd:ub}, {cmd:N}, {cmd:k_items}, {cmd:rmsea}, {cmd:es} and {cmd:se}
(effect size and its standard error), {cmd:run} (number of the call), {cmd:sb_items}, and {cmd:vce}. See
{help reliabci##metaanalysis:Meta-analysis}.

{phang}
{cmd:bygraph}[{cmd:(}{it:options}{cmd:)}] plots the coefficients and confidence intervals of all groups in one graph; it is
only allowed with {cmd:by}. {it:options} are {helpb twoway options} of this graph, e.g., {cmd:title()}, {cmd:name()}, or
{cmd:xline()}, and {opt icolor(colorstyle)}. {cmd:sort} sorts the groups by the plotted coefficient, the smallest at the
top; {cmd:sort(descending)} puts the largest at the top. By default, the groups are plotted in the order of the
table. With {cmd:graph}, this graph is created automatically; {it:options} specified
outside of {cmd:bygraph()} then only apply to the graphs of each group, except for {cmd:icolor()} and {cmd:name()}. If the
values are projected by {cmd:sbrown()}, the projected values are plotted.

{phang}
{opth icolor(colorstyle)}, {opth scolor(colorstyle)}, and {opth bcolor(colorstyle)}
specify the colors of the items, of the scale, and of the shaded area.

{phang}
{it:graph options} are {helpb twoway options}; they are only allowed together with
{cmd:graph}. The default title can be replaced by {cmd:title("}{it:text}{cmd:")} or removed
by {cmd:title("")}, the legend can be removed by {cmd:legend(off)}.

{dlgtab:Sub (option citype) for omega}

{phang}
{opt logit} calculates the limits by the delta method on the logit scale. They always lie
between 0 and 1.

{phang}
{opt wald} calculates omega +/- {it:z}*{it:se}.

{pmore}
Both use a standard error based on the expected information matrix and assume normally
distributed items with {cmd:vce(normal)}. With {cmd:std}, they take into account that the standard deviations of
the items are estimated. If the uniqueness of an item is almost 0 (Heywood case), the confidence interval is set
to missing.

{dlgtab:Sub (option citype) for alpha}

{phang}
{opt bonett} uses the transformation of Bonett (2002, p. 337). The limits are
1 - (1 - alpha)*exp(+/- {it:z}*{it:se}), where {it:se} is the standard error of ln(1 - alpha). By default, {it:se} is
the robust and with {cmd:vce(bootstrap)} the bootstrap standard error. With {cmd:vce(normal)}, it is the standard error of
Bonett, sqrt(2{it:k}/(({it:k} - 1)({it:n} - 2))), {it:k} = number of items and {it:n} = number of cases, which assumes
normally distributed items with equal variances and equal covariances.

{phang}
{opt fisher} uses the method of Fisher (1921; 1925) by treating coefficient alpha as a
correlation coefficient (see Cox, 2008). The number of items is not taken into account. The limits are
tanh(atanh(alpha) - alpha/(2({it:n} - 1)) +/- {it:z}/sqrt({it:n} - 3)). (The bias correction was misstated in Cox, 2008, pp. 422
and 434, and corrected in update pr0041_3 of {cmd:corrci}.)

{phang}
{opt feldt} uses the method of Feldt (1965), see also Kristof (1963). The interval is exact if the items are normally
distributed with equal variances and equal covariances. {opt bonett} with {cmd:vce(normal)} is an approximation based on
the same assumptions; Bonett (2002, p. 337) himself recommends the exact interval.

{phang}
{opt jeffreys} uses the method of Jeffreys (1961, pp. 174-179), treating coefficient alpha as a
correlation coefficient (see Cox, 2008). The limits are
tanh(atanh(alpha) - 5*alpha/(2{it:n}) +/- {it:z}/sqrt({it:n})).

{pmore}
For simulation studies see Romano et al. (2010) and Romano et al. (2011).


{marker examples}{...}
{title:Examples}

{pstd}
Most examples use nine self-control items of the ISRD3 study (Enzmann et al., 2024; 35 countries, four
response categories, high values = high self-control). The data are an ancillary file of this package; the
first command copies them to the current directory. They are loaded into a separate frame named
reliabci_isrd3, thus the data in memory are not changed. Click on the commands one after another:

{p 4 6 2}. {stata "ssc install reliabci, all replace"}{p_end}
{p 4 6 2}. {stata "frame create reliabci_isrd3"}{p_end}
{p 4 6 2}. {stata "frame change reliabci_isrd3"}{p_end}
{p 4 6 2}. {stata "use isrd3_selfcontrol"}{p_end}
{p 4 6 2}. {stata "describe"}{p_end}
{p 4 6 2}. {stata "notes"}{p_end}

{pstd}
{it:Which items form a scale?} One factor does not fit all nine items (RMSEA = .134), because they belong to
three facets: impulsivity (selfc01-selfc03), risk seeking (selfc04-selfc06), and self-centeredness
(selfc07-selfc09):

{p 4 6 2}. {stata "reliabci selfc01-selfc09"}{p_end}
{p 4 6 2}. {stata "reliabci selfc01-selfc03"}{p_end}
{p 4 6 2}. {stata "reliabci selfc04-selfc06"}{p_end}
{p 4 6 2}. {stata "reliabci selfc07-selfc09"}{p_end}

{pstd}
Omega of impulsivity is low (.65). With three items, the fit cannot be tested. One factor fits the following
four items very well (RMSEA = .005). They were selected by exploring the same data; thus, they only serve as
an example:

{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, alpha"}{p_end}

{pstd}
{it:Item analysis and graph:}

{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, item"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, graph"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, graph icolor(gs6) scolor(black) title(Four self-control items)"}{p_end}

{pstd}
Effect of removing an item, corrected for the number of items (here four):

{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, graph sbrown(4)"}{p_end}

{pstd}
Comparison of scales with different numbers of items (reliability of a typical item):

{p 4 6 2}. {stata "reliabci selfc04-selfc06, sbrown(1)"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, sbrown(1)"}{p_end}

{pstd}
{it:Type of standard error} (default: robust). Bootstrap standard errors are useful in small samples; here,
the first 200 cases are used (a random sample, as long as the data have not been sorted):

{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, vce(normal)"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09 in 1/200, vce(bootstrap, seed(12345))"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09 in 1/200, vce(bootstrap, reps(5000) seed(12345)) citype(percentile)"}{p_end}

{pstd}
{it:Missing values:} include cases if at least two thirds of the items, but no fewer than three, are valid
(here three of four items); the second and the third command are equivalent to the first:

{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, minvalid"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, nv"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, minvalid(3)"}{p_end}

{pstd}
{it:Reversed items:} for demonstration, selfc09 is recoded so that high values mean low self-control. It is
reversed automatically, or explicitly by {cmd:reverse()}:

{p 4 6 2}. {stata "generate selfc09r = 5 - selfc09"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07 selfc08 selfc09r"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07 selfc08 selfc09r, reverse(selfc09r)"}{p_end}

{marker score}{...}
{pstd}
{it:Reliability and score:} mean score calculated with the SSC package {cmd:scores} (response categories 1 to
4). minvalid(4) requires valid values of all four items:

{p 4 6 2}. {stata "scores control = mean(selfc02 selfc07 selfc08 selfc09r), minvalid(4) reverse(selfc09r) minval(1) maxval(4) replace"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07 selfc08 selfc09r, reverse(selfc09r)"}{p_end}

{pstd}
The same if items may be missing; use the same rule for both programs:

{p 4 6 2}. {stata "scores control = mean(selfc02 selfc07 selfc08 selfc09r), minvalid reverse(selfc09r) minval(1) maxval(4) replace"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07 selfc08 selfc09r, minvalid reverse(selfc09r)"}{p_end}

{pstd}
{cmd:reverse()} and {cmd:minvalid} without a number require version 2.4.0 or later of {cmd:scores}. Type
{cmd:which scores} to display the version installed. To install or update it, type

{p 4 6 2}. {stata "ssc install scores, replace"}{p_end}

{pstd}
Mean score of the standardized items:

{p 4 6 2}. {stata "alpha selfc02 selfc07-selfc09 if !missing(selfc02, selfc07, selfc08, selfc09), std generate(zscore)"}{p_end}
{p 4 6 2}. {stata "reliabci selfc02 selfc07-selfc09, std"}{p_end}

{pstd}
Note that score(z) of {cmd:scores} standardizes the mean score, not the items; its reliability is that of the
unstandardized items (without option {cmd:std}).

{pstd}
{it:Groups:} separate results for each country, for the first three countries with item analysis, and a graph
of all countries:

{p 4 6 2}. {stata "bysort country: reliabci selfc02 selfc07-selfc09"}{p_end}
{p 4 6 2}. {stata "bysort country: reliabci selfc02 selfc07-selfc09 if country <= 3, alpha item"}{p_end}
{p 4 6 2}. {stata "bysort country: reliabci selfc02 selfc07-selfc09, bygraph(title(Omega by country) xline(.8))"}{p_end}

{marker meta}{...}
{pstd}
{it:Meta-analysis:} random-effects meta-analysis of omega in 35 countries (risk seeking); see also the do-file
{it:example_meta_reliabci.do}. {cmd:preserve} and {cmd:restore} keep the data in memory:

{p 4 6 2}. {stata "bysort country: reliabci selfc04-selfc06, meta(riskseeking, replace)"}{p_end}
{p 4 6 2}. {stata "preserve"}{p_end}
{p 4 6 2}. {stata "use riskseeking, clear"}{p_end}
{p 4 6 2}. {stata "meta summarize, transform(Omega: invlogit) predinterval sort(es)"}{p_end}
{p 4 6 2}. {stata "meta forestplot, transform(Omega: invlogit) predinterval(95, lcolor(cranberry)) sort(es) markeropts(msize(small) mcolor(navy)) ciopts(lcolor(navy)) omarkeropts(mcolor(cranberry))"}{p_end}
{p 4 6 2}. {stata "restore"}{p_end}

{pstd}
(The options for markers and colors are not required. By default, the squares are proportional to the weights
of the studies; if all groups are large, they are so large that they hide the intervals.)

{pstd}
Graph of all countries, sorted by omega, with the mean of the meta-analysis (.814) as reference line:

{p 4 6 2}. {stata "bysort country: reliabci selfc04-selfc06, bygraph(sort xline(.814))"}{p_end}

{pstd}
The same for alpha:

{p 4 6 2}. {stata "bysort country: reliabci selfc04-selfc06, alpha meta(riskseeking_alpha, replace)"}{p_end}
{p 4 6 2}. {stata "preserve"}{p_end}
{p 4 6 2}. {stata "use riskseeking_alpha, clear"}{p_end}
{p 4 6 2}. {stata "meta summarize, transform(Alpha: efficacy) predinterval sort(es)"}{p_end}
{p 4 6 2}. {stata "restore"}{p_end}

{pstd}
{it:Using a variance-covariance matrix} (75,929 cases with valid values of all four items):

{p 4 6 2}. {stata "correlate selfc02 selfc07-selfc09, covariance"}{p_end}
{p 4 6 2}. {stata "matrix C = r(C)"}{p_end}
{p 4 6 2}. {stata "reliabci, matrix(C) n(75929) item"}{p_end}

{pstd}
Return to your own data (if they are in the frame named default):

{p 4 6 2}. {stata "frame change default"}{p_end}
{p 4 6 2}. {stata "frame drop reliabci_isrd3"}{p_end}

{pstd}
Collecting the results of several studies with different numbers of items for a meta-analysis (projected to 10
items; study1 and study2 represent your own data sets):

{p 4 6 2}{cmd:. use study1, clear}{p_end}
{p 4 6 2}{cmd:. reliabci item1-item6, sbrown(10) meta(myresults, replace label("Study 1"))}{p_end}
{p 4 6 2}{cmd:. use study2, clear}{p_end}
{p 4 6 2}{cmd:. reliabci item1-item9, sbrown(10) meta(myresults, append label("Study 2"))}{p_end}

{marker rsd}{...}
{pstd}
The following examples do not need any data; click on the commands one after another to run them (data in
memory are not changed).

{pstd}
Using a correlation matrix and a vector of standard deviations, e.g., from a publication; only the lower
triangle of the matrix needs to be typed in:

{p 4 6 2}. {stata "matrix L = (1,0,0,0 \ .52,1,0,0 \ .57,.60,1,0 \ .38,.42,.46,1)"}{p_end}
{p 4 6 2}. {stata "matrix R = L + L' - I(4)"}{p_end}
{p 4 6 2}. {stata "matrix sd = (2.1, 1.8, 2.5, 1.9)"}{p_end}
{p 4 6 2}. {stata "matrix C = diag(sd)*R*diag(sd)"}{p_end}
{p 4 6 2}. {stata "matrix C = (C + C')/2"}{p_end}
{p 4 6 2}. {stata "matrix colnames C = item1 item2 item3 item4"}{p_end}
{p 4 6 2}. {stata "reliabci, matrix(C) n(200) item sbrown(4)"}{p_end}

{pstd}
Example output:

    {txt}Coefficient omega (one factor, uncorrelated errors, unstandardized items)
    {txt}Number of items in the scale: {res}4{txt}
    {txt}Test of one-factor model: chi2({res}2{txt}) = {res}  0.12{txt}, p = {res}0.9406{txt}
    {txt}RMSEA = {res}0.0000{txt}, 90% CI [{res}0.0000{txt}, {res}0.0299{txt}]

    {txt}             {c |}               Item-test     Item-rest      Factor
    {txt}Item         {c |}   Obs Sign  correlation   correlation     loading        omega
    {txt}{hline 13}{c +}{hline 65}
    {txt}item1        {c |}{res}   200   +        0.7895        0.6076      0.6978       0.7648{txt}
    {txt}item2        {c |}{res}   200   +        0.7905        0.6446      0.7409       0.7551{txt}
    {txt}item3        {c |}{res}   200   +        0.8608        0.6860      0.8142       0.7054{txt}
    {txt}item4        {c |}{res}   200   +        0.7013        0.5003      0.5609       0.8002{txt}
    {txt}{hline 13}{c +}{hline 65}
    {txt}Test scale   {c |}{res}                                                         0.8074{txt}
    {txt}{hline 79}
    {txt}(correlations and standardized loadings after reversal of items with sign -)

    {txt}Coefficient omega and 95% confidence intervals (logit):

    {txt}        Item {c |}   omega       lb       ub
    {txt}{hline 13}{c +}{hline 26}
    {txt}       item1 {c |}{res}  0.7648   0.7001   0.8191{txt}
    {txt}       item2 {c |}{res}  0.7551   0.6894   0.8107{txt}
    {txt}       item3 {c |}{res}  0.7054   0.6305   0.7706{txt}
    {txt}       item4 {c |}{res}  0.8002   0.7463   0.8450{txt}
    {txt}{hline 13}{c +}{hline 26}
    {txt}       Scale {c |}{res}  0.8074   0.7597   0.8475{txt}

    {txt}Projected to 4 items (Spearman-Brown), scale and if item removed:

    {txt}        Item {c |}   omega       lb       ub
    {txt}{hline 13}{c +}{hline 26}
    {txt}       item1 {c |}{res}  0.8126   0.7568   0.8579{txt}
    {txt}       item2 {c |}{res}  0.8043   0.7474   0.8510{txt}
    {txt}       item3 {c |}{res}  0.7615   0.6947   0.8175{txt}
    {txt}       item4 {c |}{res}  0.8423   0.7969   0.8791{txt}
    {txt}{hline 13}{c +}{hline 26}
    {txt}       Scale {c |}{res}  0.8074   0.7597   0.8475{txt}
{p 4 5 0}{txt}(higher than Scale: the average quality of the items is higher without this item){p_end}

{pstd}
One factor fits (RMSEA = 0). Item 4 has the lowest loading. Without it, the average quality of the items would
be higher (projected omega = .842), but the actual omega would decrease (from .807 to .800). Thus, the item
should be kept.

{pstd}
The same for alpha:

{p 4 6 2}. {stata "reliabci, matrix(C) n(200) item alpha"}{p_end}

{pstd}
If the standard deviations are unknown (results for standardized items):

{p 4 6 2}. {stata "matrix colnames R = item1 item2 item3 item4"}{p_end}
{p 4 6 2}. {stata "reliabci, matrix(R) n(200) item"}{p_end}

{pstd}
Comparison of unstandardized and standardized items; the first item has the highest loading and the largest
standard deviation:

{p 4 6 2}. {stata "matrix R2 = (1,.54,.54,.54 \ .54,1,.36,.36 \ .54,.36,1,.36 \ .54,.36,.36,1)"}{p_end}
{p 4 6 2}. {stata "matrix colnames R2 = item1 item2 item3 item4"}{p_end}
{p 4 6 2}. {stata "matrix rownames R2 = item1 item2 item3 item4"}{p_end}
{p 4 6 2}. {stata "matrix sd2 = (3, 1, 1, 1)"}{p_end}
{p 4 6 2}. {stata "matrix C2 = diag(sd2)*R2*diag(sd2)"}{p_end}
{p 4 6 2}. {stata "matrix colnames C2 = item1 item2 item3 item4"}{p_end}

{pstd}
Score = sum of the original items (omega = .848, alpha = .663):

{p 4 6 2}. {stata "reliabci, matrix(C2) n(300)"}{p_end}
{p 4 6 2}. {stata "reliabci, matrix(C2) n(300) alpha"}{p_end}

{pstd}
Score = sum of the standardized items (omega = .776, alpha = .766):

{p 4 6 2}. {stata "reliabci, matrix(R2) n(300)"}{p_end}
{p 4 6 2}. {stata "reliabci, matrix(R2) n(300) alpha"}{p_end}


{title:Returned results}

{pstd} Scalars:

{p2colset 5 28 31 2}{...}
{p2col : {cmd:r(omega)}} coefficient omega of the scale{p_end}
{p2col : {cmd:r(alpha)}} coefficient alpha of the scale (option {cmd:alpha}){p_end}
{p2col : {cmd:r(lb)}, {cmd:r(ub)}} lower and upper bound of confidence interval{p_end}
{p2col : {cmd:r(level)}} confidence level in percent{p_end}
{p2col : {cmd:r(k)}} number of items in the scale{p_end}
{p2col : {cmd:r(N)}} number of cases used{p_end}
{p2col : {cmd:r(N_complete)}} number of these cases without missing values{p_end}
{p2col : {cmd:r(N_any)}} number of cases with at least one valid item{p_end}
{p2col : {cmd:r(reps)}} number of bootstrap replications (with {cmd:vce(bootstrap)}){p_end}

{pstd} Only with {cmd:sbrown()}:

{p2col : {cmd:r(m_sb)}} number of items specified{p_end}
{p2col : {cmd:r(sb)}} projected coefficient of the scale{p_end}
{p2col : {cmd:r(lb_sb)}, {cmd:r(ub_sb)}} lower and upper bound of its confidence interval{p_end}

{pstd} Only with {cmd:minvalid()}; the last three only if cases with missing values are included:

{p2col : {cmd:r(minvalid)}} minimum number of valid items{p_end}
{p2col : {cmd:r(m_valid)}} average number of valid items (harmonic mean){p_end}
{p 4 30 2}{cmd:r(omega_complete)}, {cmd:r(alpha_complete)}{space 3}coefficient of complete cases only{p_end}
{p 4 30 2}{cmd:r(omega_score)}, {cmd:r(alpha_score)}{space 3}approximate coefficient of the score{p_end}

{pstd} Only for omega:

{p2col : {cmd:r(se)}} standard error of omega (for alpha not with {cmd:vce(normal)}){p_end}
{p2col : {cmd:r(chi2)}, {cmd:r(df)}, {cmd:r(p)}} test of the one-factor model{p_end}
{p2col : {cmd:r(rmsea)}} RMSEA of the one-factor model{p_end}
{p 4 30 2}{cmd:r(lb90_rmsea)}, {cmd:r(ub90_rmsea)}{space 3}lower and upper bound of its 90% confidence interval{p_end}
{p2col : {cmd:r(heywood)}} 1 if a uniqueness is almost 0, 0 otherwise{p_end}

{pstd} Only for alpha:

{p2col : {cmd:r(cov)}} average interitem covariance if {bf:std} is not specified{p_end}
{p2col : {cmd:r(rho)}} average interitem correlation if {bf:std} is specified{p_end}

{pstd} Macros:

{p2col : {cmd:r(coef)}} {cmd:omega} or {cmd:alpha}{p_end}
{p2col : {cmd:r(citype)}} type of confidence interval{p_end}
{p2col : {cmd:r(vce)}} {cmd:robust}, {cmd:normal}, or {cmd:bootstrap}{p_end}
{p2col : {cmd:r(reversed)}} names of reversed items{p_end}
{p2col : {cmd:r(matrix)}} name of input matrix if {bf:matrix()} is specified{p_end}

{pstd} With {cmd:by}, {cmd:r(group1)}, {cmd:r(group2)}, etc. contain the values or labels of the groups,
{cmd:r(byvars)} the names of the variables, and {cmd:r(table)} the results of all groups. The other
results are those of the last group.

{pstd} Matrices:

{p2col : {cmd:r(Loadings)}} standardized loadings after reversal (omega){p_end}
{p2col : {cmd:r(table)}} with {cmd:by}: coefficient, lower and upper bound, number of cases, and (for
omega) p-value of the test and RMSEA of the one-factor model of each group; with {cmd:sbrown()} also the
projected coefficient{p_end}
{p2col : {cmd:r(Omega)}} omega and CI if item removed ({bf:item} or {bf:graph}){p_end}
{p2col : {cmd:r(Alpha)}} alpha and CI if item removed ({bf:item} or {bf:graph}){p_end}
{p 4 30 2}{cmd:r(Omega_sb)}, {cmd:r(Alpha_sb)}{space 3}the same, projected by {cmd:sbrown()}{p_end}
{p2col : {cmd:r(ItemTestCorr)}} item-test correlation ({bf:item} or {bf:graph}){p_end}
{p2col : {cmd:r(ItemRestCorr)}} item-rest correlation ({bf:item} or {bf:graph}){p_end}
{p2col : {cmd:r(MeanInterItemCov)}} average interitem covariance (alpha, without {bf:std}){p_end}
{p2col : {cmd:r(MeanInterItemCorr)}} average interitem correlation (alpha, with {bf:std}){p_end}


{title:References}

{p 4 7 2}Baldwin, S. A. (2019). {it:Psychological Statistics and Psychometrics Using Stata}. College
Station, TX: Stata Press.{p_end}

{p 4 7 2}Bonett, D. G. (2002). Sample size requirements for testing and estimating
coefficient alpha. {it:Journal of Educational and Behavioral Statistics}, {it:27}, 335-340. {browse "https://doi.org/10.3102/10769986027004335"}.{p_end}

{p 4 7 2}Brown, W. (1910). Some experimental results in the correlation of mental
abilities. {it:British Journal of Psychology}, {it:3}, 296-322. {browse "https://doi.org/10.1111/j.2044-8295.1910.tb00207.x"}.{p_end}

{p 4 7 2}Browne, M. W., & Cudeck, R. (1992). Alternative ways of assessing model fit. {it:Sociological Methods & Research},
{it:21}(2), 230-258. {browse "https://doi.org/10.1177/0049124192021002005"}.{p_end}

{p 4 7 2}Cox, N. J. (2008). Speaking Stata: Correlation with confidence, or
Fisher's {it:z} revisited. {browse "https://journals.sagepub.com/doi/10.1177/1536867X0800800307":{it:The Stata Journal}, {it:8}(3), 413-439}.{p_end}

{p 4 7 2}Enzmann, D., Marshall, I., Hough, M., Killias, M., Kivivuori, J., & Steketee, M. (2024). ISRD3 Data
[Dataset]. Harvard Dataverse. {browse "https://doi.org/10.7910/DVN/EBC78E"}.{p_end}

{p 4 7 2}Feldt, L. S. (1965). The approximate sampling distribution of
Kuder-Richardson reliability coefficient twenty. {it:Psychometrika}, {it:30}, 357-370. {browse "https://doi.org/10.1007/BF02289499"}.{p_end}

{p 4 7 2}Fisher, R. A. (1921). On the "probable error" of a coefficient of
correlation deduced from a small sample. {browse "https://hdl.handle.net/2440/15169":{it:Metron}, {it:1}(4), 3-32}.{p_end}

{p 4 7 2}Fisher, R. A. (1925). {browse "https://psychclassics.yorku.ca/Fisher/Methods/":{it:Statistical Methods for Research Workers}}. Edinburgh: Oliver & Boyd.{p_end}

{p 4 7 2}Flora, D. B. (2020). Your coefficient alpha is probably wrong, but which coefficient omega is
right? A tutorial on using R to obtain better reliability
estimates. {browse "https://journals.sagepub.com/doi/full/10.1177/2515245920951747":{it:Advances in Methods and Practices in Psychological Science}, {it:3}(4), 484-501}.{p_end}

{p 4 7 2}Jeffreys, H. (1961). {it:Theory of Probability} (3rd ed.). Oxford: Clarendon
Press.{p_end}

{p 4 7 2}Kristof, W. (1963). The statistical theory of stepped-up reliability
coefficients when a test has been divided into several equivalent
parts. {it:Psychometrika}, {it:28}, 221-238. {browse "https://doi.org/10.1007/BF02289571"}.{p_end}

{p 4 7 2}Maydeu-Olivares, A., Coffman, D. L., & Hartmann, W. M. (2007). Asymptotically
distribution-free (ADF) interval estimation of coefficient alpha. {it:Psychological Methods},
{it:12}, 157-176. {browse "https://doi.org/10.1037/1082-989X.12.2.157"}.{p_end}

{p 4 7 2}McDonald, R. P. (1999). {it:Test Theory: A Unified Treatment}. Mahwah,
NJ: Erlbaum.{p_end}

{p 4 7 2}Romano, J. L., Kromrey, J. D., & Hibbard, S. T. (2010). A Monte Carlo study
of eight confidence interval methods for coefficient alpha. {it:Educational and Psychological Measurement},
{it:70}, 376-393. {browse "https://doi.org/10.1177/0013164409355690"}.{p_end}

{p 4 7 2}Romano, J. L., Kromrey, J. D., Owens, C. M., & Scott, H. M. (2011). Confidence
interval methods for coefficient alpha on the basis of discrete, ordinal response
items: Which one, if any, is the best? {it:The Journal of Experimental Education},
{it:79}, 382-403. {browse "https://doi.org/10.1080/00220973.2010.510859"}.{p_end}

{p 4 7 2}Shaw, B. P. (2021). Meeting assumptions in the estimation of reliability. {it:Stata Journal}, {it:21}(4),
1021-1027. {browse "https://doi.org/10.1177/1536867X211063407"}.{p_end}

{p 4 7 2}Spearman, C. (1910). Correlation calculated from faulty data. {it:British Journal of Psychology},
{it:3}, 271-295. {browse "https://doi.org/10.1111/j.2044-8295.1910.tb00206.x"}.{p_end}

{p 4 7 2}Yuan, K.-H., Guarnaccia, C. A., & Hayslip, B., Jr. (2003). A study of the distribution of
sample coefficient alpha with the Hopkins Symptom Checklist: Bootstrap versus
asymptotics. {it:Educational and Psychological Measurement}, {it:63}, 5-23. {browse "https://doi.org/10.1177/0013164402239314"}.{p_end}


{title:Author}

    Dirk Enzmann, with AI assistance (Claude/Anthropic)
    {browse "https://www.wiso.uni-hamburg.de/en/fachbereich-sowi/ueber-den-fachbereich/personen/enzmann-dirk.html":Personal page at the University of Hamburg}


{title:Also see}

{psee}
Stata: {helpb alpha}, {helpb factor}; SSC packages {hi:omegacoef} ({net "describe omegacoef, from(http://fmwww.bc.edu/repec/bocode/o)":click here})
and {hi:scores} ({net "describe scores, from(http://fmwww.bc.edu/repec/bocode/s)":click here})
{p_end}
