{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptqr (overview)" "help xtptqr"}{...}
{vieweralsosee "xtptqr methods" "help xtptqr_methods"}{...}
{vieweralsosee "xtptqrtest (kink and threshold tests)" "help xtptqrtest"}{...}
{vieweralsosee "xtptqrhp (latent groups)" "help xtptqrhp"}{...}
{vieweralsosee "xtptqr postestimation" "help xtptqr_postestimation"}{...}
{vieweralsosee "xtptqrplot (graphs)" "help xtptqrplot"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[R] qreg" "help qreg"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{viewerjumpto "Syntax" "xtptqrhp##syntax"}{...}
{viewerjumpto "Description" "xtptqrhp##description"}{...}
{viewerjumpto "Options" "xtptqrhp##options"}{...}
{viewerjumpto "Interpreting the output" "xtptqrhp##output"}{...}
{viewerjumpto "Remarks" "xtptqrhp##remarks"}{...}
{viewerjumpto "Examples" "xtptqrhp##examples"}{...}
{viewerjumpto "Stored results" "xtptqrhp##results"}{...}
{viewerjumpto "References" "xtptqrhp##references"}{...}
{viewerjumpto "Author" "xtptqrhp##author"}{...}
{viewerjumpto "Also see" "xtptqrhp##alsosee"}{...}
{title:Title}

{p2colset 5 17 19 2}{...}
{p2col:{bf:xtptqrhp} {hline 2}}Panel multi-kink quantile regression with latent
homogeneous structure: unit-specific kinks, slopes, covariate effects and intercepts
grouped by homogeneity pursuit{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptqr:overview} {c |} {help xtptqr_methods:methods} {c |} {help xtptqrtest:tests} {c |}
{bf:latent groups} {c |} {help xtptqr_postestimation:postestimation} {c |} {help xtptqrplot:graphs}
{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 15 2}
{cmd:xtptqrhp} {depvar} [{indepvars}] {ifin}{cmd:,}
{opth thr:eshold(varname)} [{it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opth thr:eshold(varname)}}the kink variable x{p_end}
{synopt:{opt q:uantile(#)}}quantile level; default {cmd:quantile(0.5)}{p_end}
{synopt:{opt kmax(#)}}largest number of kinks per unit in stage 1; default 2{p_end}
{synopt:{opt dn(log|#)}}SIC penalty D_n of the unit fits; default {cmd:log} (ln n_i){p_end}
{synopt:{opt rest:arts(#)}}bootstrap restarts of each unit fit (BRISQ); default 10{p_end}
{synopt:{opt trim(#)}}keep kinks between the # and 1-# quantiles of x; default 0.05{p_end}

{syntab:Homogeneity pursuit}
{synopt:{opt crit:erion(bic|cv)}}choice of each threshold delta: {cmd:bic} (default) or K-fold cross-validated prediction error{p_end}
{synopt:{opt fold:s(#)}}folds for {cmd:criterion(cv)}; default 5{p_end}
{synopt:{opt maxc:and(#)}}largest number of candidate deltas per parameter class; default 20{p_end}
{synopt:{opth del:ta(numlist)}}fix delta: one value for every class, or four values (t alpha gamma c){p_end}
{synopt:{opt nmsel:ect}}score every candidate partition of the kinks with the full joint fit{p_end}

{syntab:Reporting}
{synopt:{opt seed(#)}}random-number seed (restarts and folds){p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}
{synopt:{opt nolog}}suppress the progress display{p_end}
{synopt:{opt graph}}draw the group graph ({cmd:xtptqrplot groups}){p_end}
{synoptline}
{p 4 6 2}* {opt threshold()} is required. The data must be {helpb xtset}. Every unit
needs at least 2(2 + p + 2 kmax) + 5 observations, with p the number of
{it:indepvars}.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:xtptqrhp} estimates the heterogeneous panel multi-kink quantile regression of Sun,
Wan, Zhang and Zhong (2024),

{p 8 8 2}
Q_tau(y_ij | x_ij, z_ij) = c_i + alpha_i0 x_ij + sum_k (alpha_ik - alpha_i,k-1)(x_ij - t_ik)+ + z_ij'g_i,

{pstd}
in which every unit i has its own kinks t_ik, segment slopes alpha_ik, covariate effects
g_i and intercept c_i, and in which these parameters take only a few distinct values
across units: the units form latent groups, which are not known. The command finds the
groups of each parameter class separately and then estimates the group values jointly.
A unit may thus share its kinks with one set of units and its slopes with another.

{pstd}
The algorithm has three stages (details in
{help xtptqr_methods##hp:xtptqr methods, section 8}):

{p2colset 5 14 16 2}{...}
{p2col:Stage 1}a multi-kink QR is fitted to each unit with the bootstrap restarting
algorithm of {helpb xtptqr}; the number of kinks K_i is chosen by the SIC of the
paper (eq. 3.4).{p_end}
{p2col:Stage 2}binary segmentation of the sorted preliminary estimates (eq. 3.5):
first the segment slopes, which refine the K_i (eq. 3.6), then, after a refit, the
kinks, the slopes, each covariate effect and the intercepts in turn. The threshold delta
of each class is chosen by a BIC (Sec. 3.3) or by cross-validated prediction error.{p_end}
{p2col:Stage 3}the group kinks are estimated by Nelder-Mead and, given them, the
group slopes, effects and intercepts by linear programming (eq. 3.7); standard errors
from the within-unit sandwich at the estimated partition (Theorem 4.2).{p_end}
{p2colreset}{...}

{pstd}
When every unit has the same parameters, use {helpb xtptqr}, which is the homogeneous
model. {cmd:xtptqrhp} needs a moderate number of observations per unit (the paper takes
n_i = 100 or more), since each unit is first fitted alone.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opth threshold(varname)} is the kink variable x. It must not be listed among the
{it:indepvars}.

{phang}
{opt quantile(#)} sets the quantile level, 0 < # < 1.

{phang}
{opt kmax(#)} is the largest number of kinks of a unit in stage 1. Units with fewer
kinks are allowed: K_i is chosen by the SIC from 0, ..., {opt kmax()}.

{phang}
{opt dn(log|#)} sets the penalty factor D_n of the SIC of the unit fits,
SIC(K) = ln(S_n/n_i) + (2+p+2K) ln(n_i) D_n/(2 n_i). {cmd:log} (default) uses
D_n = ln(n_i), as in the simulations of Sun et al. (2024); a number fixes it.

{phang}
{opt restarts(#)} sets the number of bootstrap restarts of each unit fit; 0 turns the
restarts off.

{phang}
{opt trim(#)} keeps the kinks of the unit fits away from the tails of x.

{dlgtab:Homogeneity pursuit}

{phang}
{opt criterion(bic|cv)} chooses the threshold delta of each class. {cmd:bic} minimizes
BIC(delta) = ln(m^-1 sum rho) + df ln(m)/(2m) with df the number of free group
parameters (Sec. 3.3). {cmd:cv} minimizes the K-fold prediction error of the check loss,
with the folds drawn within units ({cmd:cvpe} is a synonym).

{phang}
{opt folds(#)} sets the number of folds of {cmd:criterion(cv)}; at least 2.

{phang}
{opt maxcand(#)} limits the candidate deltas of each class: no split, the largest gaps of
the segmentation tree in decreasing order (at most {it:#}), and "every unit its own
group".

{phang}
{opth delta(numlist)} fixes the thresholds instead of choosing them. One value applies
to every class; four values give delta for the kinks t, the slopes alpha, the covariate
effects g and the intercepts c, in that order. A segmentation splits wherever the gap
between sorted estimates exceeds delta, so {cmd:delta(0)} gives every distinct estimate
its own group and a very large delta gives one common group.

{phang}
{opt nmselect} scores each candidate partition of the kinks with the full stage-3 fit
(Nelder-Mead over the group kinks). By default the candidates are scored at the group
averages of the preliminary kinks, and Nelder-Mead runs only for the final fit, which is
much faster and gives the same partition when the groups are well separated.

{dlgtab:Reporting}

{phang}
{opt seed(#)} sets the seed of the restarts and of the folds.

{phang}
{opt level(#)} sets the confidence level of the intervals.

{phang}
{opt nolog} suppresses the progress display.

{phang}
{opt graph} draws the group graph after estimation; see {helpb xtptqrplot}.


{marker output}{...}
{title:Interpreting the output}

{pstd}
The header gives the sample, the quantile, the partition criterion, the SIC penalty, the
check loss and the BIC of the final model, and the number of groups found for the kinks,
the segment slopes, the intercepts and each covariate.

{pstd}
The table has one block per parameter class: {bf:Kink locations t} (one row per group
kink), {bf:Segment slopes alpha} (one row per group slope), {bf:Effect of} each covariate
and {bf:Intercept c_i1}. Rows are labelled {cmd:group 1}, {cmd:group 2}, ...; the
membership of each unit is in {cmd:e(units)}. The standard errors are those of the
oracle estimator that knows the partition (Theorem 4.2); they do not include the
uncertainty of the grouping, which vanishes asymptotically.

{pstd}
A slope group is defined on the segments, not on the units: unit i with K_i kinks has
K_i + 1 segment slopes, each assigned to a slope group. Two units can share their kinks
and differ in their slopes.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Time.} Stage 1 fits m units with restarts, so the time grows with m x
{opt restarts()}. With 100 units of 60 observations and the defaults the command takes
a few minutes. Use {opt restarts(5)} for exploration.

{pstd}
{bf:Check the groups.} {cmd:xtptqrplot crit} shows the criterion against the candidate
deltas of each class; a flat criterion means that the partition is weakly determined.
{cmd:xtptqrplot groups} shows the preliminary unit estimates sorted, with the group
values: well separated steps support the grouping.

{pstd}
{bf:Fixed delta.} {opt delta()} imposes a partition: {cmd:delta(1e10)} gives one common
group in every class (a homogeneous model), {cmd:delta(0)} gives every unit its own
group (the unit-by-unit fits).


{marker examples}{...}
{title:Examples}

{pstd}Two groups of intercepts, kinks and slopes (as in Sun et al. 2024, Model 2){p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 7}{p_end}
{phang2}{cmd:. set obs 60}{p_end}
{phang2}{cmd:. gen id = _n}{p_end}
{phang2}{cmd:. gen g = (id > 30)}{p_end}
{phang2}{cmd:. expand 100}{p_end}
{phang2}{cmd:. bysort id: gen t = _n}{p_end}
{phang2}{cmd:. xtset id t}{p_end}
{phang2}{cmd:. gen x = runiform()*8 - 4}{p_end}
{phang2}{cmd:. gen z = rnormal()}{p_end}
{phang2}{cmd:. gen tk = cond(g, 2, -2)}{p_end}
{phang2}{cmd:. gen y = cond(g, 3, -3) + cond(g, -2, 2)*min(x - tk, 0) + 1.5*z + rnormal()}{p_end}

{pstd}Estimation with a graph{p_end}
{phang2}{cmd:. xtptqrhp y z, threshold(x) kmax(2) restarts(5) seed(1)}{p_end}
{phang2}{cmd:. xtptqrplot all}{p_end}

{pstd}Group membership{p_end}
{phang2}{cmd:. matrix list e(units)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtptqrhp} stores the following in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of units{p_end}
{synopt:{cmd:e(tau)}}quantile level{p_end}
{synopt:{cmd:e(kmax)}}largest number of kinks per unit{p_end}
{synopt:{cmd:e(N_t)}}number of kink groups{p_end}
{synopt:{cmd:e(N_alpha)}}number of slope groups{p_end}
{synopt:{cmd:e(N_c)}}number of intercept groups{p_end}
{synopt:{cmd:e(df)}}number of group parameters{p_end}
{synopt:{cmd:e(loss)}}check loss of the final fit{p_end}
{synopt:{cmd:e(bic)}}BIC of the final fit{p_end}
{synopt:{cmd:e(folds)}, {cmd:e(restarts)}, {cmd:e(level)}}option values{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:xtptqrhp}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(depvar)}}dependent variable{p_end}
{synopt:{cmd:e(threshold)}}kink variable{p_end}
{synopt:{cmd:e(indepvars)}}covariates{p_end}
{synopt:{cmd:e(ivar)}, {cmd:e(tvar)}}panel and time variables{p_end}
{synopt:{cmd:e(criterion)}}{cmd:bic} or {cmd:cv}{p_end}
{synopt:{cmd:e(dn)}}SIC penalty{p_end}
{synopt:{cmd:e(delta)}}fixed deltas, if any{p_end}
{synopt:{cmd:e(seed)}}seed{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}group estimates and their variance (equations {cmd:kink}, {cmd:alpha}, {cmd:gamma_}{it:var}, {cmd:c}){p_end}
{synopt:{cmd:e(units)}}one row per unit: unit id, preliminary K_i, its SIC, refined K_i (eq. 3.6), K_i used, intercept group, group of each covariate effect, preliminary intercept and effects{p_end}
{synopt:{cmd:e(kink_items)}}unit, k, preliminary kink, group, group estimate{p_end}
{synopt:{cmd:e(slope_items)}}unit, k, preliminary segment slope, group, group estimate{p_end}
{synopt:{cmd:e(crit)}}class, delta, number of groups, criterion and loss for every candidate{p_end}
{synopt:{cmd:e(N_gamma)}}number of groups of each covariate effect{p_end}

{p2col 5 22 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}estimation sample{p_end}


{marker references}{...}
{title:References}

{phang}
Ke, Y., J. Li, and W. Zhang. 2016. Structure identification in panel data analysis.
{it:Annals of Statistics} 44: 1193-1233.
{browse "https://doi.org/10.1214/15-AOS1403":doi:10.1214/15-AOS1403}

{phang}
Sun, X., C. Wan, W. Zhang, and W. Zhong. 2024. A multi-kink quantile regression model with
common structure for panel data analysis. {it:Journal of Econometrics} 239: 105304.
{browse "https://doi.org/10.1016/j.jeconom.2022.04.012":doi:10.1016/j.jeconom.2022.04.012}

{phang}
Zhong, W., C. Wan, and W. Zhang. 2022. Estimation and inference for multi-kink quantile
regression. {it:Journal of Business and Economic Statistics} 40: 1123-1139.
{browse "https://doi.org/10.1080/07350015.2021.1901720":doi:10.1080/07350015.2021.1901720}

{pstd}
Further references: {help xtptqr_methods##references:xtptqr methods}.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}
xtptqr pages: {help xtptqr:overview}, {help xtptqr_methods:methods (equations, step map, validation)},
{help xtptqrtest:xtptqrtest (kink and threshold tests)}, {help xtptqrhp:xtptqrhp (latent groups)},
{help xtptqr_postestimation:postestimation (estat, predict)}, {help xtptqrplot:xtptqrplot (graphs)}
{p_end}
{psee}
Related: {help qreg}, {help xtset}
{p_end}
