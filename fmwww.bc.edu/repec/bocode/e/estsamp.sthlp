{smcl}
{* *! version 1.0.0 29dec2026}{...}
{vieweralsosee "estimates store" "help estimates store"}{...}
{vieweralsosee "regress" "help regress"}{...}
{viewerjumpto "Syntax" "estsamp##syntax"}{...}
{viewerjumpto "Interpretation" "estsamp##interpretation"}{...}
{viewerjumpto "Examples" "estsamp##examples"}{...}
{viewerjumpto "Stored results" "estsamp##results"}{...}
{title:Title}

{p 4 8 2}
{bf:estsamp} {hline 2} Audit estimation samples, missingness and balance

{marker syntax}{...}
{title:Syntax}

{p 8 12 2}
{cmd:estsamp} {it:name1 name2} [{it:...}] [{cmd:,} {opt cau:se} {it:options}]

{p 8 12 2}
{cmd:estsamp} {ifin}{cmd:,} {opt fl:ags(varlist)} [{it:options}]

{synoptset 23 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt com:mon(newvar)}}mark rows shared by every sample{p_end}
{synopt:{opt gen:erate(newvar)}}classify rows for exactly two samples{p_end}
{synopt:{opt pa:irs(all)}}print three pairwise matrices{p_end}
{synopt:{opt pan:el(varname)}}count distinct IDs and use as default cluster{p_end}
{synopt:{opt cau:se}}attribute exits and entries using stored estimates{p_end}
{synopt:{opt bal:ance(varlist)}}compare numeric means with the adjacent overlap{p_end}
{synopt:{opt cl:uster(varname)}}override the inference cluster{p_end}
{synopt:{opt d:etail}}show scope, union and zero marginal counts{p_end}
{synoptline}

{pstd}
Specify at least two names from {help estimates store}, in comparison order,
or at least two numeric flags. A flag must be 0 or 1 on every selected row.
Missing flags and missing panel or cluster IDs in scope give error 459.
An empty selection gives error 2000. The estimates form uses the entire dataset.
The current estimation results are restored on exit.

{marker interpretation}{...}
{title:Interpretation}

{pstd}
N counts rows. For frequency weights, the sum of weights in e(sample)
is checked against e(N). Otherwise the row count is checked. A discrepancy
stops the audit. Matching counts cannot establish row identity or detect
all edits. Use the original estimation data and time declaration.
For estimators with a different definition of e(N), supply verified flags.

{pstd}
Exit and entry are the two set differences. Net change equals entries minus
exits. Turnover is their sum. Jaccard is 100 times intersection over union,
missing for an empty union. An entity is present if any of its rows is
present. Common entities may have observations at different dates.

{pstd}
{opt common()} creates a byte indicator. {opt generate()} codes 0 Neither,
1 Only 1, 2 Only 2 and 3 Both. Both leave out-of-scope rows missing.
Existing variables are protected.

{pstd}
{opt cause} evaluates exits against the destination and entries against
the origin. It uses available dependent variables, coefficient names,
absorbed effects, cluster, instrument, panel, time and weight metadata.
Factor levels share a base variable. Time operators are evaluated on the
declared series. Marginal counts may overlap. Sole counts plus rows missing
multiple terms equal the missing total.

{pstd}
The FE diagnostic pools the target sample with complete rows in the
directional difference. It iteratively removes candidate rows unique in
any recovered FE dimension, retaining target rows. Each row is counted
once. Other complete exclusions may reflect restrictions, weights or
perfect prediction. The counts describe this reconstructed pool. They do
not establish why an estimator dropped a row. Hidden covariates, unavailable
metadata, expression domains and original restrictions may be unrecoverable.

{pstd}
{opt balance()} compares exits and, for at least two entries, entries
with adjacent common rows. Each variable uses its nonmissing observations.
Diff is group minus common. SMD divides Diff by the square root of the
average of the two sample variances. Two-sided p-values use Welch's
unequal-variance test or a regression on a group indicator with clustered
standard errors. SMD and p are missing for groups below two observations
or zero variance. Undefined cluster tests report missing p.

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. sysuse auto, clear}{p_end}
{phang2}{cmd:. regress price weight}{p_end}
{phang2}{cmd:. estimates store a}{p_end}
{phang2}{cmd:. regress price weight i.rep78}{p_end}
{phang2}{cmd:. estimates store b}{p_end}
{phang2}{cmd:. estsamp a b, cause balance(mpg) common(keepboth)}{p_end}
{phang2}{cmd:. matrix list r(transitions)}{p_end}
{phang2}{cmd:. generate byte first = foreign == 0}{p_end}
{phang2}{cmd:. estsamp if mpg > 15, flags(first keepboth) generate(status)}{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:estsamp} stores the following in {cmd:r()}.

{synoptset 24}{...}
{synopt:{cmd:r(K)}}number of samples{p_end}
{synopt:{cmd:r(N_all)}}rows in scope{p_end}
{synopt:{cmd:r(N_common)}}intersection size{p_end}
{synopt:{cmd:r(N_union)}}union size{p_end}
{synopt:{cmd:r(share_common)}}intersection as percent of union{p_end}
{synopt:{cmd:r(N_id_all)}}IDs in scope, missing without panel(){p_end}
{synopt:{cmd:r(N_id_common)}}IDs in every model{p_end}
{synopt:{cmd:r(summary)}}sample sizes and optional ID counts{p_end}
{synopt:{cmd:r(transitions)}}adjacent counts, changes and Jaccard percentages{p_end}
{synopt:{cmd:r(common)}}pairwise overlap counts{p_end}
{synopt:{cmd:r(turnover)}}pairwise symmetric differences{p_end}
{synopt:{cmd:r(jaccard)}}pairwise Jaccard percentages{p_end}
{synopt:{cmd:r(causes)}}optional directional decomposition{p_end}
{synopt:{cmd:r(balance)}}optional group sizes, means, Diff, SMD and p{p_end}

{pstd}
With two samples, additional scalars are {cmd:r(n_1)}, {cmd:r(n_2)},
{cmd:r(only_1)}, {cmd:r(only_2)}, {cmd:r(both)}, {cmd:r(neither)},
{cmd:r(net_diff)}, {cmd:r(diff_total)} (turnover) and {cmd:r(jaccard_pct)}.
The last equals {cmd:r(jaccard)[1,2]}. Matrix and scalar names share a namespace.

{pstd}
Macros are {cmd:r(models)}, {cmd:r(mode)} (estimates or flags),
{cmd:r(common_var)}, {cmd:r(panelvar)} and {cmd:r(clustervar)}.
In directional rows m1_exit refers to exits from sample 1 to sample 2.
m1_enter refers to entries in the same transition.

{title:Author}

{pstd}Chenzhao Li, Zhejiang University of Technology{break}
{browse "mailto:lichenzhao@zjut.edu.cn":lichenzhao@zjut.edu.cn}{p_end}
