{smcl}
{* *! version R1.7.26  25Dec2026}{...}
{vieweralsosee "bowenfx" "help bowenfx"}{...}
{vieweralsosee "mfbowenfx" "help mfbowenfx"}{...}
{viewerjumpto "Syntax" "xtmfbowenfx##syntax"}{...}
{viewerjumpto "Description" "xtmfbowenfx##description"}{...}
{viewerjumpto "Options" "xtmfbowenfx##options"}{...}
{viewerjumpto "Saving" "xtmfbowenfx##saving"}{...}
{viewerjumpto "Remarks" "xtmfbowenfx##remarks"}{...}
{viewerjumpto "Examples" "xtmfbowenfx##examples"}{...}
{viewerjumpto "Stored results" "xtmfbowenfx##results"}{...}
{title:Title}

{phang}
{bf:xtmfbowenfx} {hline 2} performs Bowen's (2012) decomposition of a {it:{hi:Total}}
interaction effect into its {it:{hi:Structural}} and {it:{hi:Secondary}} components 
for selected nonlinear random effects panel data models with focus variable {it:F}, up to 
three moderator variables ({it:M_j, j =1,...,3}), and their interactions with {it:F}; each variable 
can be continuous or a multi-level factor variable. The program also reports corresponding Full, 
Structural and Net marginal effects of {it:F}. Use {help mfbowenfx:mfbowenfx} for 
single-equation nonlinear models estimated using pooled, cross-sectional, or time-series data.{p_end}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtmfbowenfx} {it:F} {it:M1} [{it:M2} [{it:M3}]] [{cmd:,} {it:options}]

{pstd}
{it:F} is the focal variable and {it:M1} (and, optionally, {it:M2} and {it:M3}) are the moderators with which
{it:F} is interacted in the model; each may be continuous, a 0/1 dummy, or a factor variable with any number of levels.

{pstd}{space 4}>> Run {cmd:xtmfbowenfx} immediately after estimating one's model, with no other estimation command in between.{p_end}
{pstd}{space 4}>> {it:F} and {it:M1} (and, optionally, {it:M2} and {it:M3}) {cmd:must be} the exact variable names used in your estimated model. 
{bf:DO NOT} include {cmd:i.}/{cmd:c.} prefixes (the program detects if factor-variable notation was used).{p_end}
{pstd}{space 4}>> {it:F} and {it:M1} (and, optionally, {it:M2} and {it:M3}) can be continuous, a 0/1 dummy, or a factor variable with any number 
of levels.{p_end}

{pstd}
The program accepts these models: {cmd:xtlogit}, {cmd:xtprobit}, {cmd:xtcloglog}, {cmd:xtpoisson}, {cmd:xtnbreg}, {cmd:xttobit},
{cmd:xtologit} or {cmd:xtoprobit}, all estimated with random effects ({opt re}). Note: for xttobit you must specify the limit values in ll(#)/ul(#) 
as a number and not as a variable (e.g., not as ll(lowvar)).{p_end}

{pstd}
The program {bf:does not save results to, or otherwise alter, the user's dataset} (except for the variables you ask for with {opt generate()}). Use 
{opt savedata()} to save computed effect values, etc., to a file for later use. See 
{help xtmfbowenfx##options:Options}, {help xtmfbowenfx##saving:Saving output} and 
{help xtmfbowenfx##remarks:Remarks} below. See also {help xtmfbowenfx##results:Stored Results} for 
r() values returned by the program (available only until another command that returns r() results is run).{p_end}

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Main}
{synopt:{opt l:evel(#)}}confidence level; default is {cmd:level(95)}{p_end}
{synopt:{opt nogr:aph}}suppress interaction and marginal effect graphs (prediction graphs still display if {opt predgraph}){p_end}
{synopt:{opt nome:table}}do not print the marginal-effect tables (they are still returned){p_end}
{synopt:{opt nostars}}do not print significance stars or the star legend{p_end}

{syntab:Effects}
{synopt:{opt atm:eans}}evaluate everything once at the sample means of all variables ({it:F}, the moderators and the controls){p_end}
{synopt:{opt ctrlm:eans}}hold the other moderators and all controls at their sample means{p_end}
{synopt:{opt str:uctural(own|all)}}which {it:F}#{it:M} coefficients are set to 0 in the Structural index; default {cmd:own}{p_end}
{synopt:{opt mecon:trast(# #)}}test the difference between marginal effect values at two values of each moderator (0 = average over observed {it:M}){p_end}

{syntab:Factor variables}
{synopt:{opt fb:ase(#)}}reference level of a factor {it:F}; default is the base level of the fitted model{p_end}
{synopt:{opt fc:ontrast(string)}}{cmd:base} (default) or {cmd:pairwise}: contrasts of a factor {it:F}{p_end}
{synopt:{opt mb:ase(#)}, {opt mbase2(#)}, {opt mbase3(#)}}reference level of a factor {it:M1}, {it:M2}, {it:M3}; default is the base level of the fitted model{p_end}
{synopt:{opt mc:ontrast(string)}}{cmd:base} (default) or {cmd:pairwise}: contrasts of a factor {it:M}{p_end}

{syntab:Moderator values and grids}
{synopt:{opt netgrid}}grid of marginal effects: moderator values (rows) by {it:F} values (columns){p_end}
{synopt:{opt nets:how(string)}}panels printed by {opt netgrid}, and rows of the {opt mecontrast()} and {opt gridcontrast()} tables: {cmd:full}, {cmd:struct}, {cmd:net} (one or several words) or {cmd:all} (the default){p_end}
{synopt:{opt netsd(numlist)}}positive SD multiples for {opt netgrid}; default {cmd:0.5 1 1.5}{p_end}
{synopt:{opt mv:als(numlist)},}values of a continuous moderator at which the marginal effects of {it:F} are tabulated; default is the 10th, 25th, 50th, 75th and 90th percentiles{p_end}
{synopt:{space 3}{opt mvals2()}, {opt mvals3()}}" "{p_end}
{synopt:{opt gridc:ontrast(r1 c1 r2 c2 [, ...])}}(with {opt netgrid}) test difference between pairs of grid cell values (e.g., test row r1 col c1 value vs. row r2 col c2 value, etc.){p_end}

{syntab:Log-transformed variables}
{synopt:{opt graphs:cale(log|raw)}}scale of the graphs when a variable is logged; default {cmd:raw}{p_end}
{synopt:{opt logf}, {opt logm},}F, or the continuous moderators, or the moderators in {it:varlist} entered as ln();{p_end}
{synopt:{space 3}{opt lnm:ods(varlist)}} requests effects be measured in a variable's natural (raw) units (not ln() units){p_end}

{syntab:Predictions}
{synopt:{opt predg:raph}}predicted outcomes (sample average of the model's expected outcome) at each value of {it:F} and each value of the moderator: table and graph{p_end}
{synopt:{opt predsh:ow(string)}}quantity {opt predgraph} shows: {cmd:full}, {cmd:struct}, {cmd:net}, {cmd:full_net} or {cmd:all} (default){p_end}
{synopt:{opt fv:als(numlist)}}values of a continuous {it:F} at which {opt predgraph} predicts; default is mean -1 SD, mean, mean +1 SD{p_end}
{synopt:{opt spre:ad(#)}}{opt predgraph}: horizontal distance between neighbouring moderator values, as a fraction of the distance between F values; default 0.12/(number of F values){p_end}
{synopt:{opt colf:irst}}combined {opt predgraph} figure: fill the panels column by column (Full and Structural stacked on the left, Net on the right){p_end}
{synopt:{opt ycom:mon}}combined {opt predgraph} figure: common y axis for the three panels{p_end}
{synopt:{opt yti:tle(string)}}y-axis title of the {opt predgraph} graphs; default {cmd:Predicted probability} (binary/fractional/ordered models) or {cmd:Predicted} {it:depvar}{p_end}
{synopt:{opt legr:ows(#)}}number of rows of the {opt predgraph} legend; default is chosen automatically{p_end}

{syntab:Model-specific}
{synopt:{opt cond:itional}}{cmd:xttobit} only: conditional expectation E(y | ll < y < ul) instead of the unconditional E(y); {cmd:ll()}/{cmd:ul()} must be numbers, not variables{p_end}
{synopt:{opt out:come(#)}}outcome category for {cmd:xtologit}/{cmd:xtoprobit} (required for them){p_end}
{synopt:{opt qp:oints(#)}}Gauss-Hermite points for xtlogit/xtcloglog/xtologit; default 12{p_end}

{syntab:Coefficient identification (usually not needed)}
{synopt:{opt sigu:name(name)}, {opt sige:name(name)}, {opt rn:ame(name)}, {opt sn:ame(name)}}override the e(b) names of the log-variance (sigma_u, sigma_e) and log dispersion (r, s) parameters if automatic detection fails{p_end}

{syntab:Subgroups}
{synopt:{opt over(varname)}}compute all effects separately within each level of {it:varname}; the graphs overlay the levels{p_end}
{synopt:{opt overc:ontrast(# #)}}(with {opt over()}) test the difference between two levels of the over variable{p_end}
{synopt:{opt ovci}}(with {opt over()}) add confidence bands to the overlay graphs{p_end}

{syntab:Saving and storing results}
{synopt:{opt gen:erate(stub)}}create variables in user's dataset holding the observation-level Total, Structural and Secondary effects (estimates only, no SEs); named {it:stub}_total, etc.{p_end}
{synopt:{opt graphk:eep}}append the first 8 characters of the dependent variable's name to every graph name, so a later call does not replace these graphs{p_end}
{synopt:{opt gtag(name)}}same as {opt graphkeep} but with your own name (up to 8 characters){p_end}
{synopt:{opt idv:ar(varname)}}names of variables to include in the {opt savedata()} file (to later merge program results with your dataset){p_end}
{synopt:{opt post(name [, me|inter|both])}}store the effects as estimation results in {it:name} for later use (e.g., with {cmd:esttab}/{cmd:estout}){p_end}
{synopt:{opt postpred(name [, pred|contrasts|both])}}store predicted values and/or their contrasts as estimation results in {it:name}{p_end}
{synopt:{opt saved:ata(file[, replace])}}save observation-level effects, their SEs and CIs to a .dta file named {it:file}; {opt replace} overwrites existing file{p_end}
{synopt:{opt saveg:raph(path[, replace])}}save the graphs as {it:path}_me#, {it:path}_int ...; the extension of {it:path} selects the format (.gph default, .png, .pdf, .jpg ...); {opt replace} overwrites existing files{p_end}

{synoptline}

{marker description}{...}
{title:Description}

{p 5 5 20}
{cmd:xtmfbowenfx} is the random-effects panel-data version of {helpb mfbowenfx}. It handles {it:F} and/or {it:M} that are factor variables
with more than two levels, and up to three moderators. Each definition below applies to {bf:every level} of a factor variable (contrasted with its reference level).  {cmd:xtmfbowenfx} performs Bowen's (2012) decomposition of the {bf:Total} interaction effect in a nonlinear model of the form 
Y = G(u) = G(b0 + b1*F + b2*M + b3*F#M + b4*Z), into its {bf:Structural} and {bf:Secondary} interaction effect components, each indicating how 
"focus" variable {it:F}'s effect on Y varies with a given moderator variable {it:M}. Per Bowen, the {bf:Total} interaction effect confounds two interaction effects: a {bf:Structural} effect arising from the model's nonlinearity and a {bf:Secondary} effect due to including the 
interaction variable ({it:F}#{it:M}) in the model. Bowen's method permits identification and testing of the theoretically correct {bf:Secondary} interaction effect that arises only from the presence of the interaction variable in the model. The program also computes corresponding Full, Structural and Net marginal effects of F. Finally, the program also provides for analysis of a model's predicted outcomes.{p_end}

{p 8 12 2}>> The {bf:Full} (Total) {it:marginal} {bf:effect of F} at a value of {it:M} (a level, a chosen value, or the observed
values of {it:M}) is, for a continuous {it:F}, the sample average of dG/dF and, for a factor {it:F}, 
the sample average of G(F=j) - G(F=base), one row per non-base level j.{p_end}
{p 8 12 2}>> The {bf:Total} {it:interaction} {bf:effect} is the cross difference (if factor) or cross (2nd) derivative (if continuous) of G in ({it:F}, {it:M}) implied by the full model,{p_end}
{p 8 12 2}>> In each case, {bf:Structural} is the same quantity as the Total but with the {it:F}#{it:M} coefficient(s) set to 0.  For an interaction effect (IE), {bf:Secondary IE} = {bf:Total IE} - {bf:Structural IE}. For a marginal effect (ME), {bf:Net ME} = {bf:Full ME} - {bf:Structural ME}.{p_end}

{pstd}
In what follows, a variable's {it:value} is the value it is set to, such as the level of a factor variable or a chosen value of a continuous variable (e.g., its mean or a percentile).{p_end}

{pstd}
{bf:Reference model.} Structural is the benchmark against which Net and Secondary are measured: Net = Full - Structural and Secondary = Total - Structural. Structural is the effect computed from the estimated model with the {it:F}#{it:M} coefficient(s) set to 0 in the model's linear index. Controls, their squares and interactions, main effects and the function G all remain in the reference model, so Structural is the curvature of G evaluated at the model's linear index distribution with the effect of {it:F}#{it:M} removed. Net and Secondary therefore measure what the {it:F}#{it:M} term(s) add to that reference model. With {opt ctrlmeans} or {opt atmeans} the reference is evaluated with the controls (and, for {opt atmeans}, {it:F} and the moderators) held at their sample means instead of averaged over their observed values, so Structural, Net and Secondary can change even though model coefficients do not change.{p_end}

{pstd}
{bf:Several moderators.} Each moderator {it:M_1,...,M_J} (J <= 3) is analyzed in turn. The interaction effect of {it:F} and a particular moderator {it:M_i} is the cross difference/derivative of G in ({it:F}, {it:M_i}) with all other moderators at their observed values, and the marginal-effect tables give the effect of {it:F} at the different values of {it:M_i}. With {cmd:structural(own)} (the default), only the {it:F}#{it:M_i} coefficient is set to zero in the Structural index, so the other moderators' interactions with {it:F} remain in the index, and Secondary isolates the {it:F}#{it:M_i} term. With {cmd:structural(all)}, every {it:F}#{it:M_j} coefficient, j = 1,...,J, is set to zero in the model's linear index, so the Structural index contains no interactions and the Structural effect is due only to the nonlinear model's inherent curvature; Secondary = Total - Structural is then the part due to the presence of {bf:all} the F#M coefficients. With just one moderator the two options coincide. With {cmd:ctrlmeans} the other moderators {it:M_j}, j != i, and all controls (including {cmd:inflate()} controls) are held at their sample means; {it:F} itself stays "as observed."{p_end}

{pstd}
Here G is the model's expected outcome as a function of the linear index (probability, expected count,
P(y = outcome), E(y)...). All numbers are averages over the estimation sample. Standard errors are
delta-method standard errors computed from {cmd:e(V)} by a central-difference gradient of the sample
average with respect to all coefficients (ordered-model cutpoints included; the random-effects parameters 
sigma_u, sigma_e, r and s are held fixed, see {bf:Random effects} in Remarks).{p_end}

{marker options}{...}
{title:Options}

{dlgtab:Main}

{phang}{opt nograph} suppresses the standard interaction and marginal effect graphs: for each contrast of {it:F} the marginal effect (Full,
Structural, Net, with confidence bands or bars) against {it:M}; and, when there is more than one pair of contrasts, 
the Total, Structural and Secondary interaction effect for every pair. {it:nograph} does not suppress graphs requested 
explicitly with {opt predgraph}: {cmd:nograph predgraph} draws only the prediction graphs (as chosen by {opt predshow()}) 
and the combined graph. All tables are printed, and all results are stored, whatever the graph options.{p_end}

{phang}{opt nostars} suppresses the significance stars (* p<0.05, ** p<0.01, *** p<0.001) next to the estimates in the tables, including the {opt netgrid} cells, and the line that explains them. The z statistics and p-values are still shown.{p_end}

{dlgtab:Effects}

{phang}{opt atmeans} replaces the sample average by one evaluation at the point where every variable is at its
sample mean: continuous {it:F}, continuous moderators, all controls (including {cmd:inflate()} controls), and a
factor moderator at its level shares. The Full, Structural and Net rows and the interaction effects are then
values at that point (not averages of observation-level effects). It cannot be combined with {opt ctrlmeans}.
The average results and the at-means results are separate runs (run the command twice to see both).

{phang}{opt ctrlmeans} is described in the Description section; it applies to the Full,
Structural and Net rows and to the interaction effects alike. This is closer to the ceteris paribus idea of a partial derivative, but because G is nonlinear the effect at the means is not the average of the effects, and means of dummies and factor shares are not values any observation takes. Compare with the default as a check.{p_end}

{phang}{opt structural(own|all)} chooses which {it:F}#{it:M} coefficients are set to 0 in the Structural index. It matters only with two or more moderators; with one moderator the two options are identical. See also {it:Several moderators} in the Description.{p_end}

{pmore}{cmd:own} (the default) sets to 0 only the coefficient(s) of the moderator being analyzed, {it:F}#{it:M_i}, and leaves the other moderators' interactions in the index as estimated, so the reference model still contains {it:F}'s interactions with the other moderators. Net and Secondary for {it:M_i} then measure what the {it:F}#{it:M_i} term adds to a model that already contains the rest, much as a test of a single term in a nested-model comparison, and they are 0 when that coefficient is 0. The Structural benchmark differs from one moderator to the next, and the {cmd:own} results for different moderators do not, in general, add up to the {cmd:all} results.{p_end}

{pmore}{cmd:all} sets every {it:F}#{it:M} coefficient to 0, so the reference model contains no {it:F}#{it:M} term. Net and Secondary then measure the {it:joint} contribution of all the interaction terms to the model. For a given moderator {it:M_i}, they therefore include the effect of the other moderators' interaction terms, which act through the index and the curvature of G. As a result, Net need not be 0 at {it:M_i} = 0 (or at the base level of a factor), and Secondary for {it:M_i} can differ from 0 even when the {it:F}#{it:M_i} coefficient is 0.{p_end}

{pmore}{bf:Which option to use.} Use {cmd:all} to ask how much the model's interactions matter beyond its nonlinearity, and {cmd:own} to ask about the role of one particular moderator. Running both shows how much the other interactions contribute to the {cmd:all} results for a moderator. The default is {cmd:own} because it lets you test the significance of each moderator's interaction effect separately. {it:Note:} before version 0.3.0 the default was {cmd:all}.{p_end}

{pmore}For the {it:interaction effect}, which is the change in {it:F}'s effect as {it:M_i} changes, and for the {it:Net marginal effect}, which is the part of {it:F}'s effect at a given value of {it:M_i} that is due to the interaction term, the choice has the same logic.  To ask whether the {it:F}#{it:M_i} term itself matters, use {cmd:own}: the Secondary interaction effect and the Net marginal effect of {it:M_i} are then 0 whenever the {it:F}#{it:M_i} coefficient is 0, so a significant estimate points to that term and not to the other moderators' terms. Each estimate has its own standard error and z test, and each tests for an effect on the outcome, not a coefficient. To ask how much all of the model's interaction terms together add to the effect of {it:F} beyond what the nonlinear model alone would produce, use {cmd:all}. With {cmd:all} the Secondary interaction effect and the Net marginal effect for {it:M_i} include the contribution of the other moderators' interaction terms, so a significant estimate does not by itself show that the {it:F}#{it:M_i} term matters.{p_end}

{phang}{opt mecontrast(# #)} tests whether the marginal effect of {it:F} differs between two values of the moderator. The two numbers are value numbers as in the {cmd:mvalno} column of {cmd:r(me)}: 0 is the average over the observed values of {it:M}, and 1, 2, ... are the levels of a factor or the values of a continuous moderator in the order shown in the marginal-effect tables. For every moderator, contrast of {it:F} and effect (Full, Structural, Net) the program prints ME(value #2) - ME(value #1) with its standard error, z, p-value and confidence interval. The standard error uses the covariance between the two estimates: var = V[a,a] + V[b,b] - 2*V[a,b], with V the matrix returned in {cmd:r(V_me)}. The results are returned in {cmd:r(mec)} (columns moderator, fcontrast, type, valno1, valno2, diff, se, z, p, lb, ub). A moderator that has no value with the given number is skipped. For contrasts between other pairs of effects, use {opt post()} and {cmd:lincom} or {cmd:test} as shown under {opt post()}, or {cmd:r(V_me)} directly. Example: {cmd:xtmfbowenfx f m, nograph mecontrast(1 5)} compares the effect of {it:F} at the first and fifth value of {it:M}. In the printed table each block is labelled with the two moderator values (or level labels), second value first, for example {cmd:m1: 0.682 vs avg} for the contrast of the value numbers 3 and 0 ({cmd:avg} is the average over the observed values of {it:M}); the difference is the effect at the first value shown minus the effect at the second.{p_end}

{dlgtab:Factor variables}

{phang}{opt fbase(#)}, {opt mbase(#)} choose the reference level. An effect is always "level j versus the
reference level". By default the reference level is the base level of the fitted model, read from the coefficient names (the level marked {cmd:b}, as in {cmd:3b.Modality}, which you set with {cmd:ib3.Modality} or {cmd:fvset base}); if the model has no marked base, it is the lowest level. The tables mark the reference level with "(b)" and say so in a note under the table. If you give {opt fbase()} or {opt mbase()} a level that is not the base of the fitted model, the contrasts are measured against the level you give, a note is printed, and Net is still 0 at the model's own base level. Changing the reference level re-expresses the contrasts; it does not change the model.

{phang}{opt fcontrast(pairwise)}, {opt mcontrast(pairwise)} replace the "each level versus the reference level"
contrasts by every pair of levels, the later level versus the earlier one (for levels 1-4: 2v1, 3v1, 4v1, 3v2,
4v2, 4v3). The interaction table then has one row group for every pair of F contrasts and M contrasts, so
with k levels there are k(k-1)/2 contrasts rather than k-1. They cannot be combined with {opt fbase()} /
{opt mbase()} and apply only to factor variables. For a 0/1 variable the single pair is the usual contrast.
The pairs are numbered in the order shown, which is the numbering used by {opt generate()} and by the
{cmd:fcontrast}/{cmd:mcontrast} columns of {cmd:r(inter)} and {cmd:r(me)}.

{dlgtab:Moderator values and grids}

{phang}{opt mvals(numlist)}, {opt mvals2()}, {opt mvals3()} choose the values of a continuous moderator for the
marginal-effect tables (and the range of the 21-point graph grid). A factor moderator always uses all of its
levels. {opt mbase2()}, {opt mvals2()} etc. refer to the second and third moderator and need that moderator.

{phang}{opt netgrid} evaluates the marginal effect of {it:F} on a grid: the rows are the values of a moderator
(all levels of a factor; otherwise mean + k SD) and the columns the values of a continuous {it:F} (mean + k SD),
with {it:F} and the moderator {it:fixed} at the grid values (they are not averaged); the other moderators and
the controls are averaged over the sample (or held at means with {opt ctrlmeans}/{opt atmeans}). For a factor
{it:F} there is one column per contrast. One panel each for Full, Structural and Net, estimate with (SE) below,
for every moderator and every contrast of {it:F}. {opt netsd()} sets the multiples k (the grid is -k ... 0 ... +k)
and {opt netshow()} the panels printed (all are returned). {opt netshow()} also selects which rows (Full, Structural, Net) are printed in the {opt mecontrast()} and {opt gridcontrast()} tables, for example {cmd:netshow(full)} prints only the Full rows and {cmd:netshow(full net)} the Full and Net rows; {cmd:r(mec)} and {cmd:r(gridcon)} always contain all three. {opt netshow()} may be given with {opt mecontrast()} without {opt netgrid}; {opt netsd()} requires {opt netgrid}.

{pmore}Two lines under the title of each grid state what the values are: for a continuous {it:F} or moderator, {it:mean} + {it:k}*{it:SD} with the multiples {it:k} used ({opt netsd()}, together with 0 and their negatives) and the mean and SD of the variable in the estimation sample; for a factor moderator, its levels. For a 0/1 or factor {it:F} the single column is the contrast named in the title.{p_end}

{pmore}Unless {opt nograph} is given, {opt netgrid} also draws one graph per moderator and contrast of {it:F}
(named {cmd:mfgrid}{it:i}, or {cmd:mfgrid}{it:i}{cmd:_}{it:modvar} with several moderators; saved by {opt savegraph()} as
{it:base}{cmd:_grid}{it:i}{cmd:.gph}). The moderator values are on the x axis. For a continuous {it:F} there is one
line for each {it:F} value (blue for low through grey at the mean to red for high), showing the Net marginal effect
(Full if {opt netshow(full)}, Structural if {opt netshow(struct)}), with the {it:level}% CI drawn for the line at the
mean of {it:F}. For a factor {it:F} the graph shows Total (Full), Structural and Net with CIs.

{pmore}{it:Display width.} The {opt netgrid} tables print as many F columns per row as fit the current line size ({cmd:c(linesize)}; in the Results window it follows the window width, and {cmd:set linesize} changes it, for example {cmd:set linesize 120}); the remaining columns wrap onto the next block. In the tables, an estimate or standard error whose absolute value is below 0.001 (and a confidence bound below 0.0001) is shown in scientific notation so that it does not print as 0.0000.{p_end}

{pmore}{opt gridcontrast(r1 c1 r2 c2)} tests the difference between two cells of the grid: the cell in row {it:r1}, column {it:c1} minus the cell in row {it:r2}, column {it:c2}, where rows and columns are numbered as printed (1 = first row or column). Several contrasts can be requested in one call by giving four numbers for each, optionally separated by commas, for example {cmd:gridcontrast(1 1 3 1, 3 1 5 1)} (row 1 minus row 3, then row 3 minus row 5, both in column 1); without commas the numbers are read four at a time. A table follows each grid (for each moderator and contrast of {it:F}) with, for each contrast, the difference for the Full, Structural and Net effects, its standard error, z, p-value and confidence interval; with more than one contrast the contrasts are listed above the table and numbered. The standard error uses the covariance of the two estimated cells (delta method): 
Var = Var_a + Var_b - 2*COV_ab. With a 0/1 or factor {it:F} there is one column, so every column number is 1. The values are returned in {cmd:r(gridcon)} (columns moderator, fcontrast, type, row1, col1, row2, col2, diff, se, z, p, lb, ub, contrast). {opt gridcontrast()} requires {opt netgrid} and cannot be combined with {opt over()}; Note: {opt mecontrast()} contrasts the {it:average marginal effect} values at different moderator values shown in the marginal effect tables, not those in the {opt netgrid} cells.{p_end}

{dlgtab:Log-transformed variables}

{phang}{opt logf}, {opt logm}, {opt lnmods(varlist)} say that {it:F} (continuous), all continuous moderators
({opt logm}) or the listed moderators were entered into the model as ln(F), ln(M). {opt logf}: every marginal
effect of {it:F} is per unit of the {it:raw} F, i.e. the derivative with respect to ln(F) divided by
F = exp(ln F), observation by observation. For the interaction effects a second set of rows, marked (raw),
is added (also in {cmd:r(inter_raw)}, the {opt generate()} variables ending {cmd:_raw} and the {opt savedata()}
file): the cross derivative with respect to the logged variables divided by F, by M, or by F*M, observation by
observation. Moderator values (percentiles, {opt mvals()}, grid rows) stay on the ln scale, and tables show raw
values where this helps; Net is 0 at ln(M) = 0 (raw M = 1). {opt graphscale(raw)} (the default
when a variable is logged) puts the raw value of a logged moderator on the x-axis. A 0/1 or factor variable
cannot be logged.

{dlgtab:Predictions}

{phang}{opt predgraph} reports the {it:predicted outcome}, not an effect: the sample average of the model's expected outcome G(u)
with {it:F} set to each of its values and the moderator set to each of its values (all other moderators and the controls observed, or held at means under {opt ctrlmeans}/{opt atmeans}). For a factor {it:F} the values are all its levels; for a
continuous {it:F} they are its mean -1 SD, mean and mean +1 SD. The moderator values are all levels of a factor, or the percentiles (or {opt mvals()}) of a continuous moderator. The "outcome" is a probability for logit, probit, cloglog and fracreg (a share), the probability of {opt outcome()} for ologit/oprobit, and the expected value of the dependent variable for poisson, nbreg, zip, zinb and tobit. Standard errors are delta-method. The table lists each estimate with its SE and CI, and one graph per moderator is drawn (also when {opt nograph} is given), named {cmd:mfpred} or, with several moderators, {cmd:mfpred_}{it:modvar}: {it:F} values on the x  axis, one connected line with CI bars for each moderator value, legend at the bottom. {opt savegraph()} saves it as {it:base}{cmd:_pred}{it:.ext}. The matrices {cmd:r(pred_}{it:j}{cmd:)} hold, for moderator {it:j}, the columns mvalno, mvalue, fvalno, fvalue, est, se, lb, ub (moderator values vary slowest).{p_end}

{pmore}{opt predgraph} also prints (and returns in {cmd:r(predc_}{it:j}{cmd:)}) {it:contrasts} of the predicted values, with delta-method SE, z, p and CI: the effect of {it:F} within each moderator value (type 1) and the effect of the moderator within each value of {it:F} (type 2: for example F=1 at M=1 versus F=1 at M=0). The contrasts follow {opt fcontrast()} and {opt mcontrast()} (a continuous moderator or {it:F}: last value versus first). Use these z tests, not the overlap of the confidence intervals in the graph, to judge whether two predicted values differ: non-overlap implies a significant difference, but overlap does not imply there is none, because the two predictions are correlated. Columns of {cmd:r(predc_}{it:j}{cmd:)}: ctype, fhi, flo, mhi, mlo, est, se, z, p, lb, ub.{p_end}

{pmore}By default {opt predgraph} reports all three quantities: a table, a contrast table and a graph for each of Full, Structural and Net, then a combined graph of the three. Graph names: {cmd:mfpred}, {cmd:mfpred_struct}, {cmd:mfpred_net} and {cmd:mfpred_comb} (with {cmd:_}{it:modvar} appended when there are several moderators; saved by {opt savegraph()} with suffixes {cmd:_pred}, {cmd: _pred_struct}, {cmd:_pred_net} and {cmd:_predcomb}). Returned matrices: {cmd:r(pred_} {it:j}{cmd:)} and {cmd:r(predc_}{it:j}{cmd:)} (Full), {cmd:r(predstruct_}{it:j}{cmd:)}, {cmd:r(predstructc_}{it:j}{cmd:)}, {cmd:r(prednet_}{it:j}{cmd:)} and {cmd:r(prednetc_} {it:j}{cmd:)}.{p_end}

{pmore}The combined figure puts Full and Structural in the first row and Net below Full (two columns), with a common x axis (the three panels have the same {it:F} values). {opt colfirst} fills the panels column by column instead (Full and Structural stacked on the left, Net on the right). By default each panel has its own y axis, because Net is a difference that is small and centred near 0 while Full and Structural are levels; {opt ycommon} forces one y axis for all three, which makes Full and Structural directly comparable but compresses Net.{p_end}

{pmore}{opt predshow()} chooses the quantity tabulated, contrasted and graphed: {cmd:full}, {cmd:struct}, {cmd:net}, {cmd:full_net} (Full and Net, without Structural; {cmd:fullnet} and {cmd:full net} are accepted too) or {cmd:all} (default). {cmd:full} is the prediction of the estimated model. {cmd:struct} is the prediction with the F#M coefficients set to 0: only the F#(own moderator) coefficients under {opt structural(own)}, the default, or every F#M coefficient under {opt structural(all)}; the other coefficients are as estimated. The two settings differ only with two or more moderators. {cmd:net} = Full - Structural: the part of the predicted value attributable to the F#M coefficients. For a factor it is 0 whenever F or the moderator is at its base level, and the difference of the net predictions between two F values at a moderator value is the Net marginal effect of F at that value. Standard errors are delta-method for each quantity.{p_end}

{pmore}{opt fvals(numlist)} (continuous {it:F} only, at least two values) replaces the default values of {it:F} (mean -1 SD, mean, mean +1 SD) by the values you list, for example {cmd:fvals(0 1 2 3)}. The values are on the scale of the variable in the model (ln {it:F} if {opt logf}); the graph labels show raw values when the graph scale is raw. The F-within-moderator contrast compares the last listed value with the first.{p_end}

{phang}{opt spread(#)} (with {opt predgraph}) sets the horizontal distance between the points of neighbouring moderator values drawn around each {it:F} value, in units of the distance between {it:F} values (which is 1). The default is 0.12 divided by the number of {it:F} values, so the points stay about equally far apart on the page when {it:F} has many values (0.04 for three values, 0.015 for eight). Use a larger value if the points or their confidence bars overlap, a smaller one to bring them closer. The value must be between 0 and 1.{p_end}

{phang}{opt legrows(#)} (with {opt predgraph}) sets the number of rows in the legend of the {opt predgraph} graphs. By default the program estimates the width of the legend from the length of the moderator-value labels and uses 1 to 4 rows, so that a moderator with many values (for example a seven-level factor) wraps instead of running together. Give {opt legrows()} to override this, for example {cmd:legrows(2)}. The number cannot exceed the number of moderator values. The default is the automatic choice; {cmd:legrows(0)} also gives it.{p_end}

{phang}{opt ytitle(string)} sets the y-axis title used on all of the {opt predgraph} graphs, for example {cmd:ytitle("Predicted share of micro sites")}. Without it the title is {cmd:Predicted probability} for logit, probit, cloglog, fracreg and ordered models and {cmd:Predicted} {it:depvar} for the other families (the Structural and Net graphs then say {cmd:Structural prediction} and {cmd:Net prediction}). Requires {opt predgraph}.{p_end}

{dlgtab:Model-specific}

{phang}{opt outcome(#)} is the outcome category whose probability is G() for {cmd:xtologit} and {cmd:xtoprobit}.

{phang}{opt qpoints(#)} number of Gauss-Hermite nodes used to integrate the random effect out of G() for {cmd:xtlogit}, {cmd:xtcloglog} and {cmd:xtologit} (2-100). There is no expression-length limit here, so the default is 12 (Stata's own default for {cmd:xtlogit}).{p_end}

{dlgtab:Coefficient identification (usually not needed)}

{pstd}These options are needed only if the automatic search for the random-effect and dispersion parameters fails (the program then says so). Run {cmd:matrix list e(b)} to see the names. A name may be given as the equation name shown there (for example {cmd:lnsig2u}) or as {it:eq}{cmd::_cons}.{p_end}

{phang}{opt siguname(name)} names the e(b) parameter that holds the {it:log of the panel-level variance}, ln(sigma_u^2). The program uses sigma_u = exp(value/2), so the parameter must be on the log-variance scale. It applies to {cmd:xtlogit}, {cmd:xtprobit}, {cmd:xtcloglog}, {cmd:xtologit}, {cmd:xtoprobit}, {cmd:xtpoisson} (re normal) and {cmd:xttobit}. Without the option the program uses {cmd:e(sigma_u)} if the estimation command stores it and otherwise looks for {cmd:lnsig2u} (and, for {cmd:xtologit}/{cmd:xtoprobit}, {cmd:lns1_1_1}). Do not give a parameter that holds sigma_u itself or ln(sigma_u), such as {cmd:lns1_1_1}, because it would be misread as a log variance.{p_end}

{phang}{opt sigename(name)} ({cmd:xttobit} only) names the e(b) parameter that holds the {it:log of the idiosyncratic-error variance}, ln(sigma_e^2); sigma_e = exp(value/2). The default name is {cmd:lnsig2e}. For {cmd:xttobit} the program looks for {cmd:lnsig2u} and {cmd:lnsig2e}; if neither {opt siguname()} nor {opt sigename()} is given and they are not found, it falls back to parameters named {cmd:sigma_u} and {cmd:sigma_e} (the standard deviations themselves). If you give either option, both parameters are searched on the log-variance scale (the one you did not give under its default name), and the {cmd:sigma_u}/{cmd:sigma_e} fallback is not tried, so do not use these options when your model stores the standard deviations directly.{p_end}

{phang}{opt rname(name)} and {opt sname(name)} ({cmd:xtnbreg} only) name the e(b) parameters that hold ln(r) and ln(s) of the dispersion distribution (defaults {cmd:ln_r} and {cmd:ln_s}); r = exp(value) and s = exp(value) are used in the marginal-mean factor s/(r-1), which requires r > 1. Both parameters must be found: if you give only one option, the other is searched under its default name.{p_end}

{dlgtab:Subgroups}

{phang}{opt over(varname)} computes every effect separately within each level of {it:varname}, much as {cmd:margins, over()} does, instead of over the whole estimation sample. {it:varname} is a numeric variable with integer-coded levels (at most 40 levels; in a panel model it should normally be constant within panels) and may be a control, a moderator, or a variable that is not in the model; it cannot be {it:F}. The model is not re-estimated: the same coefficients are used, and each level's table is the average over the observations in that level only. A header line "within {it:varname} = {it:level}" is printed above each level's tables.{p_end}

{pmore}What stays the same for all levels: the moderator values (for a continuous moderator the percentiles, or {opt mvals()}; for a factor all of its levels) and the levels of a factor {it:F}, which are taken from the whole estimation sample, so that the levels of {it:varname} are compared at the same moderator values. What changes: the averaging, and, with {opt ctrlmeans} or {opt atmeans}, the sample means at which variables are held, which are taken within the level. As elsewhere, a moderator value is a counterfactual: it is set for every observation in the level.{p_end}

{pmore}{bf:Using a moderator as the over variable.} When {it:varname} is itself a (categorical) moderator, the row for the value equal to the level's own value is the effect for the people actually in that level, and equals {cmd:margins, dydx(}{it:F}{cmd:) over(}{it:varname}{cmd:)}. The other values answer a counterfactual question for those people (the effect if the moderator were set to another value), as {cmd:margins, dydx(}{it:F}{cmd:) at(}{it:M}{cmd:=}{it:s}{cmd:) over(}{it:varname}{cmd:)} does. The row for value 0 (average over the observed values of the moderator) is the level's own value.{p_end}

{pmore}{bf:Results and tests.} {cmd:r(me)}, {cmd:r(inter)}, {cmd:r(inter_raw)} and {cmd:r(mec)} stack the results of the levels, in increasing order of the level, and have one extra last column, {cmd:over}, holding the level's value. {cmd:r(V_me)}, {cmd:r(V_inter)}, {cmd:r(V_inter_raw)} and {cmd:r(V_all)} are covariance matrices {it:across} levels (the levels share the same coefficient estimates, so the effects are correlated), which makes it possible to test a difference between levels: the variance of the difference between rows {it:a} and {it:b} is V[a,a] + V[b,b] - 2*V[a,b]; ignoring the covariance term gives a wrong SE. {opt mecontrast()} works within each level. See the example under Examples.{p_end}

{pmore}{bf:Graphs.} With {opt over()} the standard marginal-effect graph (and, when the moderator has more than one cell, the interaction graph) overlays the levels of {it:varname}: one figure with three panels (Total, Structural, Secondary), each showing one line per level of {it:varname} for a continuous moderator, or one marker per level, dodged around each moderator value, for a categorical moderator. The legend entries are the value labels of {it:varname} and the legend title is its variable label (its name if it has no label). The graphs are named {cmd:mfmeov}{it:#}[{it:_moderator}] and {cmd:mfintov}[{it:_moderator}] ({it:#} = contrast of F). Confidence bands are not drawn unless {opt ovci} is given, since overlapping bands are hard to read. With {opt predgraph} the predicted-value graphs are drawn separately for each level; each carries the level as a subtitle and the graph names and saved files end in {cmd:_L}{it:#} ({it:#} = position of the level, 1, 2, ...). {opt nograph} suppresses the overlay graphs. {opt savegraph()} saves the overlay figures as {it:path}[{it:_moderator}]_me#_over and {it:path}[{it:_moderator}]_int_over, and the per-level {opt predgraph} files with the {cmd:_L}{it:#} suffix; {opt graphkeep} and {opt gtag()} work as usual.{p_end}

{pmore}{bf:Testing a difference between two levels: overcontrast(a b).} {it:a} and {it:b} are two levels (values) of {it:varname}. The program prints, for every marginal effect and interaction effect, the difference (level {it:b} minus level {it:a}) with its SE, z, p and CI, computed from the covariance across levels (variance Va + Vb - 2*Cab), and returns the results in {cmd:r(overc_me)} and {cmd:r(overc_inter)}.{p_end}

{pmore}{bf:post() with over().} {opt post(name [, me|inter|both])} stores the effects of all levels in one set of estimation results. Equation names end in {cmd:_L}{it:level} (the value of the level; a minus sign in the value is written n and a decimal point p), and the full covariance matrix across levels is posted, so {cmd:test} and {cmd:lincom} work across levels, for example {cmd:lincom [ME_f_1_vs_0_L2]Full_avg - [ME_f_1_vs_0_L1]Full_avg} (with F variable {cmd:f}; {cmd:matrix list e(b)} shows the names). This reproduces the {opt overcontrast()} result. Your own model is restored afterwards.{p_end}

{pmore}{bf:netgrid, generate(), savedata() and postpred() with over().} With {opt netgrid} the grids are printed, and drawn, separately for each level (the level is named in the header; graph names and saved files end in {cmd:_L}{it:#}); the grids are not returned in {cmd:r()}. {opt generate(stub)} creates the usual variables once; the value for an observation is computed in the run of its own level, so with {opt ctrlmeans} or {opt atmeans} the controls are held at the means within that observation's level. {opt savedata(file)} writes a single file with the observations of all levels stacked and an additional variable {cmd:mf_over} holding the level; {opt idvar()} works as usual. {opt postpred(name)} stores the predicted values and contrasts of all levels as one set of estimation results with equation names ending in {cmd:_L}{it:level}; as without {opt over()}, the posted covariance matrix is diagonal (it contains the squared SEs only), so there is no covariance between predictions or between levels.{p_end}

{pmore}{bf:Restrictions.} {cmd:r(N)} is the total number of observations over all levels and the number of observations of each level is in {cmd:r(overN)}.{p_end}
{pmore}{bf:Interpretation.} The model is estimated once; {opt over()} does not re-estimate it within levels. For each level the effects are averaged over that level's observations, at their observed covariate values, using the full-sample coefficients (as {cmd:margins, over()} does). Differences between levels therefore reflect differences in the covariate distribution and the position on the nonlinear curve, not different coefficients, unless the over variable is also entered as a moderator of F ({it:F}#{it:over}; up to three moderators are allowed). The command does not accept terms that interact F or a moderator with another variable (for example {it:M}#{it:over} or {it:F}#{it:M}#{it:over}), so to compare the moderation by M between groups, estimate the model separately within each group and run the command on each. Standard errors treat the covariate values as fixed. The over variable should be a categorical (integer-coded) grouping variable other than F. It may also be a factor moderator: each level's effects then use that level's own covariate distribution, whereas the moderator-value rows set the moderator to each level for everyone.{p_end}
{pmore}{bf:Scalars.} With {opt over()} each level's interaction-effect scalars are returned with the suffix {cmd:_L}{it:#}, where {it:#} is the position of the level (1 = the lowest value of {it:varname}), for example {cmd:r(ape_total_L2)}, {cmd:r(se_total_L2)}, {cmd:r(p_total_L3)}, {cmd:r(ape_lb_structural_L1)} and, where defined, the {cmd:_raw} versions. With several moderators the moderator part of the name is cut to 9 characters (13 without {opt over()}) so that the name stays within 32 characters. {cmd:r(ncell)}, {cmd:r(nFcon)}, {cmd:r(nMcon)} (and the numbered versions) are the same at every level, because the moderator values come from the whole estimation sample, and are returned once. The level values are in {cmd:r(overlevels)}.{p_end}

{marker saving}{...}
{dlgtab:Saving and storing results}

{phang}{opt generate(stub)} adds observation-level effects to the dataset in memory as new variables (they stay in memory; use {cmd:save} to keep them). With a single pair of contrasts the
variables are {it:stub}_total, {it:stub}_structural and {it:stub}_secondary; otherwise
{it:stub}_total_{it:i}_{it:j} etc., where {it:i} is the number of the contrast of F and {it:j} the number of
the contrast of M, in the order shown in the tables. With more than one moderator the name carries
the moderator's variable name after the stub (for example {it:stub}_phase_total); the moderator part is cut to
keep names within Stata's 32 characters, and {cmd:_m1}, {cmd:_m2}, {cmd:_m3} are used if it would be ambiguous or too long. Estimates only; no standard
errors.

{phang}{opt graphkeep} and {opt gtag(name)} control graph names. Graphs are drawn with {cmd:name(..., replace)}, so a second call with the same
variables replaces the first call's graphs (for instance when you run several dependent variables). {opt graphkeep} appends
"_" and the first 8 characters of the dependent variable to every graph name (and to {opt savegraph()} file names, unless the {opt savegraph()} path already contains that text, so {cmd:savegraph(fig_`y'.png)} gives {cmd:fig_y1_me1.png}, not {cmd:fig_y1_y1_me1.png});
{opt gtag()} appends your own tag instead (use it when two dependent variables share their first 8 characters).
With a tag the moderator part of each name is cut to 10 characters to respect Stata's 32-character limit. For example,
{cmd:xtmfbowenfx ira dtype, graphkeep} names the interaction graph {cmd:mfint_}{it:depvar}. Variables from {opt generate()} and files from {opt savedata()} are
not affected: use a different stub or file name per call. With {opt over()} the tag also carries the first 3 characters of the over variable's name (and the {opt graphkeep}/{opt gtag()} part is cut to 5 characters), so that runs over different variables, for example {cmd:over(g)} and then {cmd:over(h)}, keep separate graphs, e.g. {cmd:mfmeov1_y_g} and {cmd:mfmeov1_y_h}.{p_end}

{phang}{opt post(name [, me|inter|both])} stores the estimates and standard errors as estimation results called {it:name}
({cmd:estimates store}), so they can be tabulated with {cmd:esttab}/{cmd:estout} or {cmd:estimates table}. {cmd:me} posts the marginal
effects of {it:F} (Full, Structural, Net, at the average and at each moderator value), {cmd:inter} posts the Total, Structural and Secondary
interaction effects, and {cmd:both} (the default) posts both, in separate equations for each contrast of {it:F}.
Your own model is restored afterwards, so the command can be repeated, for example in a loop over dependent variables:

{phang2}{cmd:. foreach y in y1 y2 y3 {c -(}}{p_end}
{phang2}{cmd:.     quietly xtnbreg `y' i.ira##i.dtype ln_mkt i.mon, re}{p_end}
{phang2}{cmd:.     xtmfbowenfx ira dtype, nograph post(m_`y', inter)}{p_end}
{phang2}{cmd:. {c )-}}{p_end}
{phang2}{cmd:. esttab m_y1 m_y2 m_y3, b se}{p_end}

{pmore}Coefficient and equation names are readable, so {cmd:esttab} shows them without extra options. Each contrast of {it:F} gets its own equation, {cmd:ME_}{it:contrast}
for marginal effects and {cmd:Int_}{it:contrast} for interaction effects ({it:contrast} is the label of the F contrast, for example {cmd:1_vs_0}). Within an equation the
coefficients are {it:eff}{cmd:_avg} (average) or {it:eff}{cmd:_}{it:value} for each moderator value, where {it:value} is the moderator's value label, or, for a continuous moderator, its value to three significant digits with - written as m and . as p (for example {cmd:n1p26} for -1.26)
and {it:eff} = {cmd:Full}, {cmd:Struct} or {cmd:Net}; interaction coefficients are {cmd:Total}, {cmd:Struct} or {cmd:Secondary} followed by the label of the moderator contrast.
With several moderators the first 10 characters of the moderator name are added after {it:eff}. Names are cut to 32 characters. The command lists every posted name with its description. The stored variance matrix is the full delta-method covariance matrix of the posted effects (the same matrix returned in {cmd:r(V_me)}, {cmd:r(V_inter)} or {cmd:r(V_all)}), so {cmd:esttab} and {cmd:estout} print the correct estimates, SEs, stars and confidence intervals, and {cmd:test} and {cmd:lincom} across the posted effects are valid, for example to test whether the Full marginal effect differs between two values of {it:M}. If the covariance matrix could not be computed (for example because {cmd:matsize} is too small), only the squared standard errors are posted on the diagonal; a message says which was done, and {cmd:test}/{cmd:lincom} are then not valid. The stored results
carry {cmd:e(N)}, {cmd:e(depvar)}, {cmd:e(origcmd)} and {cmd:e(level)}. Longer descriptive labels are also returned in {cmd:r(coeflabels)} for {cmd:esttab}'s {cmd:coeflabels()} option.{p_end}

{pmore}{it:Testing differences between posted effects.} Because {opt post()} stores the full covariance matrix, {cmd:lincom} and {cmd:test} can be applied to the stored effects. List the names first, then use them (replace the bracketed equation and coefficient names with the ones listed):{p_end}

{phang2}{cmd:. xtmfbowenfx f m, nograph post(chk, me)}{p_end}
{phang2}{cmd:. estimates restore chk}{p_end}
{phang2}{cmd:. estimates table chk, b se}{space 6}// lists the equation and coefficient names{p_end}
{phang2}{cmd:. lincom [ME_1_vs_0]Full_avg - [ME_1_vs_0]Full_1}{space 4}// difference of two Full effects{p_end}
{phang2}{cmd:. test [ME_1_vs_0]Full_1 = [ME_1_vs_0]Full_3}{space 8}// same test as a Wald test{p_end}
{phang2}{cmd:. lincom [ME_1_vs_0]Net_3 - [ME_1_vs_0]Net_1}{space 5}// difference of two Net effects{p_end}
{phang2}{cmd:. test [ME_1_vs_0]Net_1 [ME_1_vs_0]Net_2 [ME_1_vs_0]Net_3}{space 1}// are all Net effects 0 at once?{p_end}

{pmore}The names {cmd:ME_1_vs_0}, {cmd:Full_1}, etc. are only illustrations. The equation is named after the contrast of {it:F}, and the coefficient after the effect and the moderator value (a value label, or the value of a continuous moderator to three significant digits, with - written as n and . as p), as {cmd:estimates table} shows. For one pair of values, {opt mecontrast()} does the same calculation without posting.{p_end}

{phang}{opt postpred(name [, pred|contrasts|both])} stores the {opt predgraph} results as estimation results called {it:name}, in the same way as
{opt post()} does for the effects. {opt postpred()} computes the predictions by itself; the prediction graphs are drawn only if you also give {opt predgraph}. {cmd:pred} stores the predicted outcomes (every F value at every moderator value), {cmd:contrasts}
stores the contrasts of the predicted outcomes (F within each moderator value, and the moderator within each F value), and {cmd:both} (the default) stores both.
This is done for each quantity chosen by {opt predshow()} (Full, Structural, Net; all three by default; {cmd:full_net} gives Full and Net only). Equations are named {cmd:Pred_}{it:eff}{cmd:_}{it:moderator value}
for predicted values (coefficients are the F values), {cmd:ByM_}{it:eff}{cmd:_}{it:moderator value} for F contrasts by moderator value (coefficients such as {cmd:Post_vs_Pre}) and
{cmd:ByF_}{it:eff}{cmd:_}{it:F value} for moderator contrasts by F value, where {it:eff} is {cmd:Full}, {cmd:Struct} or {cmd:Net}; with several moderators the first 10 characters of the
moderator name are added. Names are built from value labels and cut to 32 characters. Standard errors are the delta-method SEs; unlike {opt post()}, the stored variance matrix has only the
squared SEs on its diagonal, so {cmd:test} and {cmd:lincom} across these results are not valid. Your own model is restored afterwards. Example: {cmd:xtmfbowenfx ira drug_type, nograph predgraph post(a_`y', me) postpred(p_`y')}, then {cmd:esttab p_y1 p_y2, b se}.{p_end}

{pmore}{it:Reading contrast block prefixes.} For each "block" of contrast results, "By" names the variable that defines the blocks, not the variable being contrasted. The {cmd:ByM_} blocks hold the contrasts of {it:F} computed separately within each value of the moderator, one block per moderator value (equivalent to {bf:margins r.F@M1} in Stata). The {cmd:ByF_} blocks instead hold the contrasts of the moderator computed separately within each value of {it:F}, one block per {it:F} value (equivalent to {bf:margins r.M1@F} in Stata). The same contrasts are printed under "Contrasts of the predicted outcome" and are returned in {cmd:r(predc_}{it:j}{cmd:)}.{p_end}

{phang}{opt savedata(file[, replace])} writes a .dta file restricted to the estimation sample with the
identifier ({opt idvar()}), {it:F}, the moderators, the dependent variable, the fitted value {cmd:mf_yhat} (G at the
observed values), and for every moderator, contrast of {it:F} and contrast of the moderator the
observation-level Total, Structural and Secondary effects: {cmd:mf_total_est_}{it:modvar}{cmd:_}{it:i}{cmd:_}{it:k},
with {cmd:_se_}, {cmd:_lb_}, {cmd:_ub_} counterparts (the standard error is the delta-method SE of that
observation's effect); also the marginal effect of {it:F} at the observed moderator values
({cmd:mf_mefull_*_}{it:modvar}{cmd:_c}{it:i}, {cmd:mf_mestruct_*}, {cmd:mf_menet_*}). Variables for the raw scale end
in {cmd:_raw}. {it:modvar} is the moderator's variable name, cut to keep names within 32 characters ({cmd:m}{it:j} if it would be ambiguous or too short). The data in memory are not changed.

{phang}{opt savegraph(path[, replace])} saves every graph drawn. The extension of {it:path} selects the format:
{cmd:.gph} (or no extension) uses {cmd:graph save}; {cmd:.png}, {cmd:.pdf}, {cmd:.eps}, {cmd:.tif}, {cmd:.jpg}, {cmd:.svg}, {cmd:.emf} and {cmd:.ps}
use {cmd:graph export}. The graph name is appended to the file stem (for example {cmd:savegraph(C:\out\fig.png)} writes {cmd:C:\out\fig_me1.png}).
If only an extension is given, for example {cmd:savegraph(.png, replace)}, each graph is saved under its own default name in the current directory (for example {cmd:mfme1.png}, or {cmd:mfpred_sh_metro.png} with {opt graphkeep}). Existing files are overwritten only if you add {cmd:replace} inside the parentheses; otherwise an error message is shown and the run continues.{p_end}


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Random effects.} G() is the population-averaged expected outcome (random effect integrated out):
xtprobit/xtoprobit scale the index and cutpoints by 1/sqrt(1+sigma_u^2); xtpoisson (re normal) multiplies by exp(sigma_u^2/2)
(re gamma needs no correction); xtnbreg uses the marginal-mean factor s/(r-1); xttobit uses sqrt(sigma_u^2+sigma_e^2);
xtlogit, xtcloglog and xtologit use Gauss-Hermite quadrature. sigma_u, sigma_e, r and s are held fixed in the delta method;
all coefficients and ordered-model cutpoints are live. Only {opt re} models are supported.
{p_end}

{pstd}
{it:Graph names.} With several moderators every graph name (and each file written by {opt savegraph()}) ends in the
moderator's variable name, for example {cmd:mfint_phase}, {cmd:mfme1_dtype} and {cmd:mfpred_comb_phase}. Names are cut to
16 characters (Stata limits graph names to 32); if two moderators would get the same name, {cmd:_m}{it:j} is used instead.
With one moderator no suffix is added. Variables created by {opt generate()} also carry the moderator's name; the returned scalars ({cmd:r(ape_total_phase)} etc.)
and the {opt savedata()} variables do too.

{pstd}
{it:Value labels.} Factor levels are shown with their value labels when every level in the comparison has one
(for example "Post-IRA vs Pre-IRA"); otherwise the variable name and the numeric levels are shown (for example "ira 1 vs 0").
In the tables the first column is 22 characters wide. A label that does not fit is abbreviated the way Stata abbreviates
long variable names, e.g. {cmd:longvalue~e1}; contrast labels that are too wide wrap onto a second line at " vs ".
Graph axis labels and legends use the full label. Keep value labels short (about 18 characters or fewer) for the cleanest tables.

{pstd}
{bf:Significance stars.} Every printed estimate (the marginal-effect and interaction tables and the {opt netgrid}
panels) carries stars from the two-sided z test: {bf:*} p<0.05, {bf:**} p<0.01, {bf:***} p<0.001. Comparing the stars on
Full/Total, Structural and Net shows at a glance where, for example, a significant Structural effect is offset
by a significant Secondary effect so that the Total is not significant.

{pstd}
{bf:What the model must look like.} {it:F} and {it:M} may enter only through their own main effects and the
{it:F}#{it:M} interaction, written with factor-variable notation, for example
{cmd:i.race##c.age}, {cmd:c.income##i.region} or {cmd:i.race##i.region}; with several moderators,
{cmd:i.fd##(c.age i.region i.race)}. Every listed moderator must have its own {it:F}#{it:M} term. A 0/1 variable is treated as a
two-level factor however it was entered. A model in which {it:F} or a moderator is also interacted with an
unlisted variable, has a moderator-by-moderator term ({it:M1}#{it:M2}) or an {it:F}#{it:M1}#{it:M2} term,
enters as a square or other higher-order term, or appears in the {cmd:inflate()}
equation of {cmd:zip}/{cmd:zinb}, is refused. A multi-level factor must be entered as {cmd:i.}{it:var}.
{cmd:M} may have no main effect ({cmd:c.F#c.M} only).

{pstd}
{bf:Interpretation of the Net row.} At the reference level of a factor {it:M} the full and structural
marginal effects coincide, so Net is exactly 0. At another level Net is Full - Structural, the part of
the effect of {it:F} due to the interaction term. For a continuous {it:M}, Net is 0 at M = 0 (the point where the
interaction term drops out of the index) and Secondary is the rate at which Net changes with {it:M}.

{pstd}
{bf:Number format.} Estimates, standard errors and confidence limits are printed with four decimals, with fewer decimals as the values grow (three from 100, two from 1,000, one from 10,000, none from 100,000, and scientific notation from 10,000,000) so that the columns stay aligned. When the estimate and the standard error of a row (or of a {opt netgrid} cell) are both below 0.001 in absolute value, which happens when the outcome or the variables are measured in large units, they are printed in scientific notation (for example {cmd:7.6e-06}) so that the entries do not all show as 0.0000. An estimate that is exactly 0, such as Net at a base level, is printed as 0.0000.{p_end}

{pstd}
{bf:Testing differences between effects.} Each row of {cmd:r(me)} and {cmd:r(inter)} has its own delta-method SE and z test, so a Net or interaction-effect row tests that single effect against 0. To test whether two effects differ from each other (for example the Full marginal effect at two values of {it:M}), use the covariances: with {cmd:V = r(V_me)} the variance of the difference between rows {it:a} and {it:b} is V[a,a] + V[b,b] - 2*V[a,b]; {opt mecontrast()} does this for two values of each moderator. Alternatively, store the effects with {opt post()}, which posts the full covariance matrix, and use {cmd:lincom} or {cmd:test}. The contrasts reported by {opt predgraph} already carry their own SEs.{p_end}

{pstd}
{bf:Not included in this version}: fixed-effects and population-averaged panel estimators (only {opt re} models are supported); the at-means and
average results are separate runs rather than printed together. To see the effect of a moderator at levels of F, run the command with the variables swapped.


{marker examples}{...}
{title:Examples}

{pstd}A 0/1 F (ira) and a multi-level factor M (dtype):{p_end}
{phang2}{cmd:. xtpoisson startups i.ira##i.dtype i.mon, re vce(robust)}{p_end}
{phang2}{cmd:. xtmfbowenfx ira dtype}{p_end}

{pstd}A four-level F (race) and continuous M (age):{p_end}
{phang2}{cmd:. xtlogit y i.race##c.age z1 z2, re}{p_end}
{phang2}{cmd:. xtmfbowenfx race age}{p_end}
{phang2}{cmd:. xtmfbowenfx race age, mvals(20 40 60) fbase(2)}{p_end}

{pstd}Continuous F, three-level M:{p_end}
{phang2}{cmd:. xtpoisson visits c.income##i.region z1, re}{p_end}
{phang2}{cmd:. xtmfbowenfx income region}{p_end}

{pstd}One focal variable with three moderators (continuous, 0/1, three-level factor):{p_end}
{phang2}{cmd:. xtlogit y i.treat##(c.age i.female i.region) z1 z2, re}{p_end}
{phang2}{cmd:. xtmfbowenfx treat age female region}{p_end}
{phang2}{cmd:. xtmfbowenfx treat age female region, structural(all) ctrlmeans mcontrast(pairwise)}{p_end}

{pstd}At the sample means, a marginal-effect grid, and the observation-level effects saved to a file:{p_end}
{phang2}{cmd:. xtmfbowenfx treat age female region, atmeans nograph}{p_end}
{phang2}{cmd:. xtmfbowenfx treat age female region, netgrid netsd(1 2) netshow(net)}{p_end}
{phang2}{cmd:. xtmfbowenfx treat age female region, nograph savedata(effects, replace) idvar(id)}{p_end}

{pstd}Effects within the levels of a variable ({opt over()}), and a test of the difference between two levels. The columns of {cmd:r(me)} used are 2 (mvalno), 4 (type: 1 Full), 5 (estimate), 6 (SE) and 12 (the level); {cmd:r(V_me)} spans all levels, so the covariance between levels is included:{p_end}
{phang2}{cmd:. xtlogit y i.f##c.m1 z i.g, re}{p_end}
{phang2}{cmd:. xtmfbowenfx f m1, nograph over(g)}{p_end}
{phang2}{cmd:. matrix ME = r(me)}{p_end}
{phang2}{cmd:. matrix V  = r(V_me)}{p_end}
{phang2}{cmd:. local a 0}{p_end}
{phang2}{cmd:. local b 0}{p_end}
{phang2}{cmd:. forvalues i = 1/`=rowsof(ME)' {c -(}}{p_end}
{phang2}{cmd:.     if ME[`i',2]==0 & ME[`i',4]==1 & ME[`i',12]==1 local a `i'}{p_end}
{phang2}{cmd:.     if ME[`i',2]==0 & ME[`i',4]==1 & ME[`i',12]==2 local b `i'}{p_end}
{phang2}{cmd:. {c )-}}{p_end}
{phang2}{cmd:. display "difference = " ME[`b',5] - ME[`a',5] ", SE = " sqrt(V[`a',`a'] + V[`b',`b'] - 2*V[`a',`b'])}{p_end}

{pstd}F and a moderator entered as logs (lnincome, lnage):{p_end}
{phang2}{cmd:. xtlogit y c.lnincome##(c.lnage i.female) z1, re}{p_end}
{phang2}{cmd:. xtmfbowenfx lnincome lnage female, logf logm}{p_end}

{pstd}Both multi-level, observation-level effects saved:{p_end}
{phang2}{cmd:. xtologit grade i.race##i.region z1, re}{p_end}
{phang2}{cmd:. xtmfbowenfx race region, outcome(2) generate(ie) nograph}{p_end}


{pstd}t statistics and p-values with a t distribution instead of z (for example with few clusters): the programs report estimates and standard errors, so you can compute them yourself
from {cmd:r(me)} (estimate in column 5, standard error in column 6; for {cmd:r(inter)} use columns 4 and 5). Use the number of clusters minus 1 for the degrees of freedom ({cmd:e(N_clust)} exists after {cmd:vce(cluster)}; otherwise the number of panels, {cmd:e(N_g)}, is a common choice), or your own value. Rows with a zero standard error (such as Net at a base level) give missing values:{p_end}
{phang2}{cmd:. xtmfbowenfx treat age female region, nograph}{p_end}
{phang2}{cmd:. matrix M = r(me)}{p_end}
{phang2}{cmd:. local df = e(N_clust) - 1}{p_end}
{phang2}{cmd:. matrix T = J(rowsof(M), 4, .)}{p_end}
{phang2}{cmd:. forvalues i = 1/`=rowsof(M)' {c -(}}{p_end}
{phang2}{cmd:.     matrix T[`i',1] = M[`i',5] / M[`i',6]}{p_end}
{phang2}{cmd:.     matrix T[`i',2] = 2*ttail(`df', abs(M[`i',5] / M[`i',6]))}{p_end}
{phang2}{cmd:.     matrix T[`i',3] = M[`i',5] - invttail(`df', 0.025)*M[`i',6]}{p_end}
{phang2}{cmd:.     matrix T[`i',4] = M[`i',5] + invttail(`df', 0.025)*M[`i',6]}{p_end}
{phang2}{cmd:. {c )-}}{p_end}
{phang2}{cmd:. matrix colnames T = t p lb ub}{p_end}
{phang2}{cmd:. matrix list T}{p_end}


{pstd}Overlay graphs, a difference between two levels, and posting the results of all levels (the level labels are used in the legend; {opt ovci} adds confidence bands):{p_end}
{phang2}{cmd:. xtmfbowenfx f m1, over(g)}{p_end}
{phang2}{cmd:. xtmfbowenfx f m1, over(g) ovci}{p_end}
{phang2}{cmd:. xtmfbowenfx f m1, nograph over(g) overcontrast(1 2) post(pp, me)}{p_end}
{phang2}{cmd:. lincom [ME_f_1_vs_0_L2]Full_avg - [ME_f_1_vs_0_L1]Full_avg}{p_end}
{phang2}{cmd:. xtmfbowenfx f m1, over(g) predgraph savegraph(fig.png, replace)}{p_end}

{marker results}{...}
{title:Stored results}

{pstd}{cmd:xtmfbowenfx} stores in {cmd:r()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}observations in the estimation sample{p_end}
{synopt:{cmd:r(q)}}number of moderators{p_end}
{synopt:{cmd:r(nover)}}with {opt over()}: number of levels of the over variable{p_end}
{synopt:{cmd:r(ncell)}, {cmd:r(ncell2)}, {cmd:r(ncell3)}}number of (F contrast, M contrast) pairs for each moderator{p_end}
{synopt:{cmd:r(nFcon)}, {cmd:r(nMcon)}, {cmd:r(nMcon2)}, {cmd:r(nMcon3)}}number of contrasts of F and of each moderator{p_end}
{synopt:{cmd:r(ape_total)}, {cmd:r(se_total)}, {cmd:r(z_total)}, {cmd:r(p_total)}, {cmd:r(ape_lb_total)}, {cmd:r(ape_ub_total)}}Total interaction effect, first pair of the moderator; likewise {cmd:_structural} and {cmd:_secondary}. With several moderators the names end in {cmd:_}{it:modvar}, for example {cmd:r(ape_total_phase)} (moderator name cut to 13 characters; {cmd:_m}{it:j} if ambiguous). With one moderator there is no suffix{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(inter)}}one row per pair and effect (Total, Structural, Secondary); columns fcontrast, mcontrast, type (1/2/3), est, se, z, p, lb, ub, moderator (1/2/3); the rows of moderator 1 come first{p_end}
{synopt:{cmd:r(me)}}one row per F contrast, M value (value 0 = average over observed M) and type (1 Full, 2 Structural, 3 Net); columns fcontrast, mvalno, mvalue, type, est, se, z, p, lb, ub, moderator{p_end}

{synopt:{cmd:r(inter_raw)}}as {cmd:r(inter)} for the raw scale (only with {opt logf}/{opt logm}/{opt lnmods()}){p_end}
{synopt:{cmd:r(mec)}}with {opt mecontrast()}: one row per moderator, contrast of {it:F} and effect (Full, Structural, Net); columns moderator, fcontrast, type, valno1, valno2, diff, se, z, p, lb, ub{p_end}
{synopt:{cmd:r(gridcon)}}with {opt gridcontrast()}: one row per moderator, contrast of {it:F} and effect (Full, Structural, Net); columns moderator, fcontrast, type, row1, col1, row2, col2, diff, se, z, p, lb, ub, contrast{p_end}
{synopt:{cmd:r(V_me)}}covariance matrix of the effects in {cmd:r(me)} (same row order), {it:G V G'} with {it:V} = {cmd:e(V)} and {it:G} the gradients used for the standard errors; the square roots of its diagonal are the SEs in {cmd:r(me)}. Use it to test differences between marginal effects, for example the Full effect at two values of {it:M}{p_end}
{synopt:{cmd:r(V_inter)}}likewise for the effects in {cmd:r(inter)}{p_end}
{synopt:{cmd:r(V_inter_raw)}}likewise for {cmd:r(inter_raw)} (only with {opt logf}/{opt logm}/{opt lnmods()}){p_end}
{synopt:{cmd:r(V_all)}}covariance matrix of the {cmd:r(me)} rows followed by the {cmd:r(inter)} rows{p_end}
{synopt:{cmd:r(overN)}}with {opt over()}: one row per level, columns level, N{p_end}
{synopt:{cmd:r(N)}}with {opt over()}: total number of observations over all levels{p_end}
{synopt:{cmd:r(overc_me)}}with {opt overcontrast()}: one row per F contrast, M value and type; columns fcontrast, mvalno, mvalue, type, est_a, est_b, diff (b minus a), se, z, p, lb, ub, moderator{p_end}
{synopt:{cmd:r(overc_inter)}}with {opt overcontrast()}: columns fcontrast, mcontrast, type, est_a, est_b, diff, se, z, p, lb, ub, moderator{p_end}
{synopt:{cmd:r(overcontrast)}}with {opt overcontrast()}: the two levels{p_end}
{pmore}With {opt over()}, {cmd:r(me)}, {cmd:r(inter)}, {cmd:r(inter_raw)} and {cmd:r(mec)} have an extra last column {cmd:over} (the level), and the covariance matrices span all levels (rows in the same order).{p_end}
{pmore}Covariance matrices are not returned for the {opt netgrid} and {opt predgraph} results (their SEs are in the matrices listed above), and they are omitted if {cmd:matsize} is too small to hold them.{p_end}
{synopt:{cmd:r(grid_me_}{it:j}{cmd:_}{it:i}{cmd:)}, {cmd:r(grid_mese_}{it:j}{cmd:_}{it:i}{cmd:)}}{opt netgrid}: Full estimates and SEs for moderator {it:j}, contrast {it:i} of F; likewise {cmd:grid_me0}/{cmd:grid_me0se} (Structural) and {cmd:grid_net}/{cmd:grid_netse}{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(family)}, {cmd:r(Fvar)}, {cmd:r(Mvar)}, {cmd:r(Mvar2)}, {cmd:r(Mvar3)}}model family and the variables{p_end}
{synopt:{cmd:r(Ftype)}, {cmd:r(Mtype)}, {cmd:r(Mtype2)}, {cmd:r(Mtype3)}}{cmd:cont} or {cmd:fac}{p_end}
{synopt:{cmd:r(over)}, {cmd:r(overlevels)}}with {opt over()}: the over variable and the list of its levels{p_end}
{synopt:{cmd:r(structural)}, {cmd:r(mode)}}{cmd:own}/{cmd:all}; {cmd:observed}/{cmd:ctrlmeans}/{cmd:atmeans}{p_end}
{synopt:{cmd:r(predc_}{it:j}{cmd:)}}{opt predgraph}: contrasts of predicted outcomes (ctype 1 = F within moderator value, 2 = moderator within F value; est, se, z, p, lb, ub){p_end}
{synopt:{cmd:r(pred_}{it:j}{cmd:)}}{opt predgraph}: predicted outcomes (mvalno, mvalue, fvalno, fvalue, est, se, lb, ub) for moderator {it:j}{p_end}
{synopt:{cmd:r(grid_fvals)}, {cmd:r(grid_mvals1)} ...}F values and moderator values of {opt netgrid}{p_end}
{synopt:{cmd:r(Fcontrast)}, {cmd:r(Mcontrast)}}{cmd:base} or {cmd:pairwise}{p_end}
{synopt:{cmd:r(Flevels)}, {cmd:r(Mlevels)}, {cmd:r(Fbase)}, {cmd:r(Mbase)} (and with suffix 2, 3)}levels and reference levels of factor variables{p_end}


{title:Author}

{pstd}
{cmd:Harry P. Bowen}, Queens University of Charlotte, bowenh@queens.edu{p_end}

