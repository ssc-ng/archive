{smcl}
{* *! version R1.25.0  25Dec2026}{...}
{vieweralsosee "predictnl" "help predictnl"}{...}
{vieweralsosee "margins" "help margins"}{...}
{vieweralsosee "nlcom" "help nlcom"}{...}
{vieweralsosee "xtlogit" "help xtlogit"}{...}
{vieweralsosee "xtprobit" "help xtprobit"}{...}
{vieweralsosee "xtcloglog" "help xtcloglog"}{...}
{vieweralsosee "xtologit" "help xtologit"}{...}
{vieweralsosee "xtoprobit" "help xtoprobit"}{...}
{vieweralsosee "xtpoisson" "help xtpoisson"}{...}
{vieweralsosee "xtnbreg" "help xtnbreg"}{...}
{vieweralsosee "xttobit" "help xttobit"}{...}
{vieweralsosee "bowenfx" "help bowenfx"}{...}
{vieweralsosee "mfbowenfx" "help mfbowenfx"}{...} 
{vieweralsosee "xtmfbowenfx" "help xtmfbowenfx"}{...}
{vieweralsosee "xtset" "help xtset"}{...}
{viewerjumpto "Syntax" "xtbowenfx##syntax"}{...}
{viewerjumpto "Description" "xtbowenfx##description"}{...}
{viewerjumpto "Options" "xtbowenfx##options"}{...}
{viewerjumpto "Saving" "xtbowenfx##saving"}{...}
{viewerjumpto "Remarks" "xtbowenfx##remarks"}{...}
{viewerjumpto "Marginal effect of F" "xtbowenfx##netme"}{...}
{viewerjumpto "Examples" "xtbowenfx##examples"}{...}
{viewerjumpto "Stored results" "xtbowenfx##results"}{...}
{viewerjumpto "References" "xtbowenfx##references"}{...}
{viewerjumpto "Author" "xtbowenfx##author"}{...}
{hline}
help for {hi:xtbowenfx}
{hline}

{marker title}{...} 
{title:Title}

{phang}
{bf:xtbowenfx} {hline 2} performs Bowen's (2012) decomposition of a {it:{hi:Total}}
interaction effect into its {it:{hi:Structural}} and {it:{hi:Secondary}} components 
for selected nonlinear panel-data models with focus variable {bf:F}, moderator 
variable {bf:M}, and their interaction ({bf:F}#{bf:M}). This program allows {bf:F} 
and/or {bf:M} to be either continuous or 2-level (i.e., 0/1) factor variables. Use 
{help xtmfbowenfx:xtmfbowenfx} for models with multi-level factor variables and 
up to 3 moderator variables. For pooled, cross-sectional, or time-series data 
see {help bowenfx:bowenfx} or {help mfbowenfx:mfbowenfx}.{p_end}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtbowenfx} {it:F} {it:M} [{cmd:,} {it:options}]{p_end} 

{pstd}{space 4}>> Run {cmd:xtbowenfx} immediately after estimating your model, with no  
other estimation command in between.{p_end}
{pstd}{space 4}>> {it:F} and {it:M} {cmd:must be} the exact variable names used in your estimated model. 
{bf:DO NOT} include {cmd:i.}/{cmd:c.} prefixes (the program detects if factor-variable notation was used).{p_end}
{pstd}{space 4}>> {it:F} and {it:M} {cmd:must be} either continuous or binary (0/1) factor variables. 
For multi-level factor variables use {help xtmfbowenfx:xtmfbowenfx}.{p_end}

{pstd}
The program supports {cmd:xtlogit}, {cmd:xtprobit}, {cmd:xtcloglog}, {cmd:xtpoisson}, {cmd:xtnbreg} and 
{cmd:xttobit} with the {cmd:re} (random-effects) specification as well as {cmd:xtologit} and {cmd:xtoprobit} 
(which are random-effects by construction). A {cmd:fe}/{cmd:pa} specification is auto detected and refused.{p_end}

{pstd}
The program {bf:does not save results to, or otherwise alter, the user's dataset}. Use 
{opt savedata()} to save computed effect values, etc., to a file for later use. See 
{help xtbowenfx##options:Options}, {help xtbowenfx##saving:Saving} and 
{help xtbowenfx##remarks:Remarks} below. See also {help xtbowenfx##results:Stored Results} for 
r() values returned by the program (available only until Stata executes another program).{p_end}

{pstd}
{bf:Note}: It is recommended (not required) to estimate one's random-effects model using 
Mundlak's (1978) endogeneity correction. This involves adding to one's model the mean 
(over time) of every {ul:time-varying right-hand-side variable}. Exclude adding the means 
of F and M when F/M are dummy (0/1) if each cross-sectional unit's dummy values are constant 
over time (the usual). For unbalanced panels, also add a variable (one for each time-varying 
variable) whose value is the number of time-series observations for each cross-sectional 
unit. Jointly testing if all group-average variable coefficients equal zero can be used to 
determine if Mundlak's correction is required. See Wooldridge (2019, 2025) for details.{p_end}

{synoptset 32 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Main}
{synopt:{opt gen:erate(name)}}stub used internally for working
variables during the computation; default is {cmd:bfx}{p_end}
{synopt:{opt atmeans}}also report each effect evaluated once, at the
sample means{p_end}
{synopt:{opt ctrlm:eans}}also report each effect with {it:F} and {it:M}
kept at their own real, per-observation values (as in the default
average effect) but every OTHER control variable replaced by its
sample mean -- a third quantity, distinct from both the default
average effect and {opt atmeans}{p_end}
{synopt:{opt graphscale(string)}}which scale the graphs show,
{cmd:log} or {cmd:raw}; only meaningful (and only allowed) when
{opt logf} and/or {opt logm} is specified; default {cmd:raw}{p_end}
{synopt:{opt level(#)}}confidence level for effects and confidence 
intervals (CIs); default is {cmd:c(level)}, normally 95{p_end}
{synopt:{opt logf}}F was itself entered as ln(F) in the fitted model;
also report every effect rescaled to F's own natural-units scale
(Cases 1-3 only){p_end}
{synopt:{opt logm}}M was itself entered as ln(M) in the fitted model;
also report every effect rescaled to M's own natural-units scale
(Cases 1-3 only){p_end}
{synopt:{opt netg:raph}[{cmd:(}{it:obs}|{it:means}|{it:both}{cmd:)}]}graph
the {opt netme} results against {it:M}: controls at their observed values
(default), at their sample means, or both as two separate graphs{p_end}
{synopt:{opt netgrid}}grid of the same quantities: rows are values of
{it:M}, columns values of {it:F}, each the sample mean plus or minus
multiples of its SD{p_end}
{synopt:{opt netme}}also report the marginal effect of {it:F} at chosen
values of {it:M}, with the Structural component netted out (see
{help xtbowenfx##netme:Marginal effect of F}){p_end}
{synopt:{opt netmv:als(numlist)}}values of {it:M} used by {opt netme}{p_end}
{synopt:{opt netnum}}(rarely needed) compute every {opt netme}/{opt netgrid} entry by the numerical-gradient delta method
instead of using {cmd:margins, expression()}{p_end}
{synopt:{opt netsd(numlist)}}positive SD multiples for {opt netgrid}
(default {cmd:0.5 1 1.5}){p_end}
{synopt:{opt netsh:ow(string)}}which quantities the {opt netme} and
{opt netgrid} tables print: any of {cmd:full}, {cmd:struct}, {cmd:net}
(or {cmd:all}); default: {cmd:all}{p_end}
{synopt:{opt nogr:aph}}suppresses {opt netgraph}'s graphs, the three 
interaction effect vs. predicted-Y graphs, and their combined figure{p_end}
{synopt:{opt secx:axis(string)}}x-axis choice for the Secondary graph
only ({cmd:auto}, the default, {cmd:full}, or {cmd:constrained}); Total is
always full-model, Structural is always constrained{p_end}
{synopt:{opt xfmt(string)}}display format for the predicted-Y (x) axis
on the graphs; default: {cmd:%5.1f}{p_end}
{synopt:{opt yfmt(string)}}display format for the effect (y) axis on
the graphs; default: {cmd:%5.2f}{p_end}

{syntab:Coefficient identification (usually not needed)}
{synopt:{opt fbname(string)}}override the auto-detected {cmd:e(b)}
column name for {it:F}'s own coefficient{p_end}
{synopt:{opt fmbname(string)}}override the auto-detected {cmd:e(b)}
column name for the F#M interaction coefficient{p_end}
{synopt:{opt intv:ar(varname)}}name of a user-created F*M product
variable, for models that did {bf:not} use factor-variable notation for
the interaction term{p_end}
{synopt:{opt mbname(string)}}override the auto-detected {cmd:e(b)}
column name for {it:M}'s own coefficient{p_end}
{synopt:{opt nomainm}}{it:M} has no main-effect coefficient in the
fitted model -- cannot be combined with {cmd:mbname()}; see Remarks{p_end}
{synopt:{opt rname(string)}}override the auto-detected {cmd:e(b)}
column name for {cmd:xtnbreg}'s ln(r) dispersion parameter{p_end}
{synopt:{opt sigename(string)}}override the auto-detected {cmd:e(b)}
column name for {cmd:xttobit}'s log idiosyncratic-error variance,
ln(sigma_e^2){p_end}
{synopt:{opt siguname(string)}}override the auto-detected {cmd:e(b)}
column name for the log panel-level variance, ln(sigma_u^2)
(all supported models except {cmd:xtnbreg} and {cmd:xtpoisson} with gamma
random effects){p_end}
{synopt:{opt sname(string)}}override the auto-detected {cmd:e(b)}
column name for {cmd:xtnbreg}'s ln(s) dispersion parameter{p_end}

{syntab:Model-specific}
{synopt:{opt cond:itional}}({cmd:xttobit} only) use the conditional
expectation E(y | inside the censoring limits){p_end}
{synopt:{opt uncond:itional}}({cmd:xttobit} only, the default) use the
unconditional expectation E(y){p_end}
{synopt:{opt outcome(#)}}(required for {cmd:xtologit}/{cmd:xtoprobit}). The 
response category whose probability P(Y=#) defines G(){p_end}
{synopt:{opt qpoints(#)}}(only for {cmd:xtlogit}, {cmd:xtcloglog}, {cmd:xtologit}) 
Gauss-Hermite quadrature point count; default = 4. Must be one of 
3/4/5/6/7/8/10/12. A larger value is more accurate, but more likely to hit
an "expression too long" error with many control variables; A smaller value  
is the reverse{p_end}

{syntab:Saving output}
{synopt:{opt saved:ata(filename[, replace])}}save a .dta with F, M, Y,
predicted Y (both full-model and restricted-model (b3=0)), and the three 
effects (value/SE/CI), restricted to the estimation sample; the {bf:only}
way to retain these values once the program finishes. {cmd:filename} can
be just the word {cmd:default} for an auto-generated named file saved to 
your working directory. The suboption {cmd:replace} overwrites a pre-existing 
file{p_end}
{synopt:{opt idvar(varlist)}} ({bf:{err:requires}} {opt savedata()}). Also include one 
or more of your own key/identifier variables in {opt savedata()}'s output, so 
you can later merge the saved effects back into your original dataset. For panel 
data, a natural choice is your {opt xtset} panel and time variables. The variable 
name(s) given must exist in your dataset{p_end} 
{synopt:{opt saveg:raph(path[, replace])}}save the three graphs (plus
the combined figure) as image files to {it:path} (a filename stub with
a recognized graphics extension, a bare filename or {cmd:.gph} for
Stata's native format, a directory, or just the word {cmd:default} for an 
auto-generated name in your working directory). {opt savegraph()}'s 
{cmd:replace} suboption is independent of {cmd:savedata()}'s {cmd:replace} 
suboption {p_end}
{synopt:{opt noxc:ommon}}turn off {cmd:xcommon} on the combined figure 
({cmd:<stub>_all_gr}). Default: the three panels share a common x-axis.{p_end}
{synopt:{opt noyc:ommon}}turn off {cmd:ycommon} specifically on the combined 
figure ({cmd:<stub>_all_gr}). Default: the three panels share a common y-axis.{p_end}

{synoptline}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{pstd}
For an already-estimated random-effects nonlinear panel data model of the form 
Y = G(b1*F + b2*M + b3*F#M + b4*Z + ... + u), {cmd:xtbowenfx} computes the 
{bf:Total}, {bf:Structural}, and {bf:Secondary} interaction effect indicating 
how "focus" variable F's effect on Y varies with a "moderator" variable M. 
The program implements Bowen's (2012) decomposition of a {bf:Total} interaction 
effect (which is not the coefficient on the interaction variable (b3), see Ai and 
Norton (2003)). Per Bowen, the {bf:Total} interaction effect confounds 
two interaction effects: a {bf:Structural} effect arising from the model's 
nonlinearity and a {bf:Secondary} effect arising from including the interaction 
variable in the model. Bowen's method permits identification and testing of the 
theoretically correct {bf:Secondary} interaction effect that arises only from the 
presence of the interaction variable in the model. The program also (optionally) 
computes the marginal effect of F, which can take Full, Structural and Net 
forms (see {help xtbowenfx##netme:Marginal Effect of F}){p_end}

{pstd}
{cmd:xtbowenfx} applies to models of the form

{pstd}
{space 8}Y_it = G(b1*F_it + b2*M_it + b3*F_it*M_it + b4*Z_it + u_i)

{pstd}
where u_i is the panel-level random effect. A random-effects model does
not give G(xb) directly; it only gives the conditional-on-u_i expression 
G(xb + u_i). {cmd:xtbowenfx} computes its effects for the "unconditional" 
(population-level) E[Y|x] obtained by integrating the conditional-on-u_i 
expression over the random effect's distribution:

{pstd}
{space 8}E[Y_it | x_it] = INTEGRAL[G(x_it'b + u) f(u) du]

{pstd}
This integral has a closed form for xtprobit, xtoprobit, xtpoisson, xtnbreg 
and xttobit while xtlogit, xtcloglog and xtologit use Gauss-Hermite quadrature.{p_end}

{pstd}
{bf:Note: variables F and M must appear only once in a model}. The 
program requires that F and M enter the linear index {bf:Xb} {it:only} 
through (b1*F + b2*M + b3*F*M) and nowhere else. If F or M, in original or 
transformed form (e.g., squared, in logs, or the same variable entered a 
second time under a different name), also appear elsewhere in the model, 
alone or interacted with any other variable, the program will not detect 
this and will produce incorrect results. For example, the model 
Y = G(b1*F + b2*M + b3*F*M + b4*X*M + b5*Z) would produce incorrect
results since M is also being interacted with variable X. This requirement 
does not apply to the variable averages (over time) entered if using the Mundlak 
correction (see {bf:Note} in {help xtbowenfx##syntax:Syntax} section above).{p_end}

{pstd}
This program automatically:

{phang2}1. Determines the model family, and confirms {cmd:re} 
(not {cmd:fe}/{cmd:pa}) was used.{p_end}
{phang2}2. Determines the "Case" - whether F and/or M is a 0/1 dummy or
continuous; {p_end}
{phang2}3. Locates the coefficients on F, M, and F#M, whether or not 
factor-variable notation was used, and reconstructs the rest of the linear 
index symbolically.{p_end}
{phang2}4. Locates the random-effects (or dispersion) ancillary
parameter(s) of the model family, and builds the random-effects-integrated 
G(), G'() and G''() accordingly: closed form for xtprobit, xtoprobit, 
xtpoisson, xtnbreg and xttobit, and a Gauss-Hermite quadrature sum 
(qpoints() nodes) for xtlogit, xtcloglog and xtologit.{p_end}
{phang2}5. Uses {helpb predictnl} to compute each effect and its delta-
method standard error at every observation, {helpb margins} to obtain
the average partial effect (APE) and, if {opt atmeans} is specified, 
{helpb nlcom} to obtain the effect at the sample means. Results are 
collected into a single summary table rather than displayed separately; 
see Remarks below for the table's format.{p_end}
{phang2}6. Plots each effect against predicted Y, with Case-specific
graph styling (see Remarks), then combines all three into a fourth, 
combined graph.{p_end}
{phang2}7. Leaves the user's dataset in memory unchanged; none of the 
variables created during execution persist unless you use {opt savedata()}.{p_end}

{marker options}{...}
{title:Options}

{dlgtab:Main}

{phang}
{opt generate(name)} sets the variable-name stub used {bf:internally}
during the computation. With the default stub {cmd:bfx}, the program
builds {cmd:bfx_total}, {cmd:bfx_total_se}, {cmd:bfx_total_lb},
{cmd:bfx_total_ub}, the analogous four variables for {cmd:_structural}
and {cmd:_secondary}, and {cmd:bfx_yhat}/{cmd:bfx_yhat0} (predicted Y,
full model and b3=0) -- 14 variables in all. {bf:None
of these are left in your dataset} when the command finishes (see the
note under Syntax above); {opt generate()} mainly matters for avoiding
a name clash with an existing variable during the computation itself,
and for naming the columns if you use {opt savedata()} to keep them.
The program refuses to run if any of these 14 names already exist in
your dataset -- choose a different stub or {cmd:drop} the conflicting
variable first.

{phang}
{opt atmeans} additionally reports each effect evaluated {bf:once}, 
at the sample means of every right-hand-side variable - an exact analogue 
of Bowen (2012) Appendix A's approach (means of the focus, moderator, and 
interaction variables plugged directly into the total/structural/secondary 
formulas). This is a {bf:different} number from the APE value reported by 
default (the mean of per-observation values); the two coincide only in special cases. 

{phang}
{opt ctrlmeans} additionally reports a third version of each effect: 
F and M keep their own per-observation values - exactly like the 
default average effect - but every OTHER right-hand-side variable 
is replaced by its sample mean. This is a different quantity from both
the APE and {opt atmeans}: unlike the default APE, nuisance variation
coming from the controls is removed; unlike {opt atmeans}, F and M's
own values - and, importantly, their real joint distribution and
correlation with each other - are preserved rather than collapsed to
a single point. For Case 4 (F, M both dummy), {opt ctrlmeans} and 
{opt atmeans} are numerically identical, since F and M never appear at 
their own observed values in Case 4's formula - {opt ctrlmeans} only 
adds genuinely new information for Cases 1-3. {opt atmeans} and 
{opt ctrlmeans} may be requested separately, together, or neither; 
neither is shown by default.

{phang}
{opt graphscale(log|raw)} controls which scale the graphs show, and is
only allowed when {opt logf} and/or {opt logm} is specified (nothing
to choose between otherwise). Defaults to {cmd:raw} -- F,M's own
natural-units scale -- whenever {opt logf}/{opt logm} makes that
possible, since that is presumably the point of specifying them;
{cmd:graphscale(log)} overrides back to this program's own units. Both the
graph's main title and its subtitle reflect this -- see {bf:Graph
titles and the scale subtitle} in Remarks below.

{phang}
{opt level(#)} sets the confidence level used both for the CI bounds
attached to each graphed observation-level effect, in the APE table, 
and (if requested) in the {opt atmeans}/{opt ctrlmeans} tables.

{phang}
{opt logf}/{opt logm} indicate that F and/or M were themselves entered into 
the fitted model as ln(F)/ln(M), rather than F/M directly -- i.e. this program 
is differentiating with respect to ln(F)/ln(M), whatever the variable happens 
to be named (naming a variable {cmd:lnF} does not itself trigger this; only the 
option does). When set, every effect -- the average effect, {opt atmeans}, 
and their standard errors (for {opt logf}/{opt logm} together with {opt atmeans}) 
are additionally reported rescaled to F's/M's own natural-units scale via the method 
(dividing by F, M, or F*M, whichever was logged) described under 
{bf:Recovering F,M-scale effects} in Remarks below. Only meaningful for 
Cases 1-3 since a dummy (0/1) is never plausibly log-transformed, and the chain-rule 
rescaling method has no analogue for a 0/1 indicator, so {opt logf} errors if
F is dummy and likewise {opt logm} for M. Either, both, or neither may be specified.{p_end}

{phang}
{opt netme} reports, at each of several values {it:m} of {it:M}, the average marginal 
effect of {it:F} from the full model, the same marginal effect with the interaction 
coefficient set to 0 (the "structural" marginal effect), and their difference ("Net"),
each with a delta-method standard error. See {help xtbowenfx##netme:Marginal effect of F} 
below. {opt logf}/{opt logm} are allowed (see that section below for how). If {opt ctrlmeans} 
is also specified, the table is repeated with the control variables at their sample means.

{phang}
{opt netgraph}[{cmd:(}{it:obs}|{it:means}|{it:both}{cmd:)}] ({err:{bf:Requires {opt netme}}}). 
Draws the {opt netme} results against {it:M}: the full-model and structural
marginal effects of {it:F}, and the Net effect, with confidence
intervals shown for the full-model and Net effects. {cmd:netgraph} or 
{cmd:netgraph(obs)} uses the controls at their observed values (the 
average marginal effect; graph name {it:stub}{cmd:_netme}, default {cmd:bfx_netme});
{cmd:netgraph(means)} uses the controls at their sample means, with {it:F}
and {it:M} as above (graph name {it:stub}{cmd:_netme_cm}, default {cmd:bfx_netme_cm}); 
{cmd:netgraph(both)} draws the two as separate graphs. Asking for the controls-at-means 
graph does {it:not} print the controls-at-means tables or add the {opt ctrlmeans}
block to the main table; use {opt ctrlmeans} as well for those. The title is 
"Marginal effect of {it:F} on {it:depvar} over {it:M}" with a second line 
"(controls as observed)" or "(controls at sample means)"; the ME graphs use 21 
evenly spaced {it:M} values (also with {opt netmvals()}) when {it:M} is continuous. 
When {it:M} is a dummy the graph has just the two points {it:M}=0 and {it:M}=1, joined 
by dotted (full, Net) or dashed (structural) lines, with the x-axis labelled 0 and 1.
{opt netgraph} is suppressed by {opt nograph}.{p_end}

{phang}
{opt netgrid} reports the full-model marginal effect of {it:F}, the structural 
marginal effect, and their difference (Net) on a grid: rows are values of 
{it:M} and columns are values of {it:F}, each value equal to its sample mean plus 
k times its sample SD for k = -1.5, -1, -0.5, 0, 0.5, 1, 1.5, giving a 7 x 7 grid. 
In each cell {it:F} and {it:M} are {it:fixed} at the grid values for every observation 
(unlike {opt netme}, {it:F} is not averaged over its observed values), so the 
dependence of the marginal effect on the level of {it:F} shows up across columns. 
There is one panel for each of the three quantities, with the standard error in 
parentheses under each estimate. Estimates are marked with stars for two-sided 
significance based on the normal z = estimate/SE: * p<0.05, ** p<0.01, *** p<0.001. 
A 0/1 {it:F} is not scaled and gives a single column (the 0 to 1 difference does not 
depend on a chosen {it:F}); a 0/1 {it:M} gives the two rows 0 and 1 plus a third row, 
{it:M}=1 minus {it:M}=0, a contrast with its own delta-method standard error. The contrast 
is the Total interaction effect for the full model, the Structural interaction effect for 
the structural panel and the Secondary effect for the Net panel, each at that value of 
{it:F}; when {it:F} is also a 0/1 dummy these equal the Total, Structural and Secondary effects 
in the main output. The matrices {cmd:r(grid_*)} then have three rows. With {opt ctrlmeans}, 
the panels are repeated with the control variables at their sample means. {opt logf}/{opt logm} 
are allowed; see {help xtbowenfx##netme:Marginal effect of F}.{p_end}

{phang}
{opt netmvals(numlist)} ({err:{bf:Requires {opt netme}}}). Gives the values of {it:M} 
at which {opt netme} is evaluated (on the model's own scale, so ln(M) if {opt logm} is
specified). If {it:M} is a 0/1 dummy the values must be 0 and/or 1 (default: both). Otherwise 
the default is the 10th, 25th, 50th, 75th and 90th percentiles of {it:M} in the estimation 
sample; a numlist such as {cmd:netmvals(0(0.5)4)} gives a finer grid for plotting. With 
{opt netgraph} and no {opt netmvals()}, the printed table keeps the five percentile values, 
but the graph is drawn over 21 evenly spaced values of {it:M} from its 5th to 95th 
percentile, so the curves are smoother. If you give {opt netmvals()}, the grid table 
uses exactly those values and the graph is drawn over 21 evenly spaced values from 
smallest to largest.{p_end}

{phang}
{opt netsd(numlist)} ({err:{bf:Requires {opt netgrid}}}). Lists the positive SD 
multiples (k) used by {opt netgrid}; the grid values comprise the mean and the 
mean +/- each multiple. For example, {cmd:netsd(1 2)} gives a 5 x 5 grid 
at -2, -1, 0, 1, 2 SDs.{p_end}

{phang}
{opt netshow(string)} chooses which of the three quantities the {opt netme} 
and {opt netgrid} tables print: {cmd:full} (the full-model marginal effect of 
{it:F}), {cmd:struct} (the structural marginal effect, also accepted as 
{cmd:structural}) and {cmd:net} (full minus structural), in any combination, 
or {cmd:all} (the default). For example, {cmd:netshow(net)} prints only the Net effect 
and {cmd:netshow(full net)} prints the full-model and Net effects. It affects
only what is printed: all three quantities are still computed and returned in 
{cmd:r()}, and {opt netgraph} still plots all three. It requires {opt netme} 
and/or {opt netgrid}.{p_end}

{phang}
{opt netnum} ({bf:rarely needed}) ({err:{bf:Requires {opt netme} and/or {opt netgrid}}}). 
Forces every {opt netme}/{opt netgrid} entry to be computed by a numerical-gradient delta 
method instead of {cmd:margins, expression()}. It is a fallback method the program switches 
to automatically if {cmd:margins} cannot evaluate an expression due to Stata's expression-length 
limit, r(130)). The program prints a note if this fallback is used. {opt netnum} only 
exists so this fallback can be tested.{p_end}

{phang}
{opt nograph} suppresses the three {cmd:twoway} graphs (effect vs. predicted Y 
with confidence intervals) and the combined {cmd:graph combine} figure produced 
by default.{p_end}

{phang}
{opt secxaxis(string)} controls the x-axis used by the {bf:Secondary}
graph only. Total always plots against the full model's predicted Y;
Structural always plots against the constrained (b3=0) predicted Y;
so neither is affected by this option since each has a single internally
consistent choice.{p_end}

{phang2}{ul:Allowed values:}{p_end}
{phang2}{cmd:constrained}: plot against predicted Y computed with 
interaction coefficient b3 = 0 (i.e., the fitted value from the model 
omitting interaction F#M).{p_end}
{phang2}{cmd:full}: plot against the full model's predicted Y (the
same series the Total graph uses).{p_end}
{phang2}{cmd:auto} (the default): same as {cmd:full} for every Case. Use
{opt secxaxis(constrained)} to plot against the constrained prediction.{p_end}

{phang}
{opt xfmt(string)} sets the display format of ({cmd:xlabel()}'s own
{cmd:format()}) for the predicted-Y (x) axis on the graphs; default 
{cmd:%5.1f}. Both defaults were tuned for logit/probit's 0-1 probability 
scale and are usually wrong for {cmd:poisson}/{cmd:nbreg}/{cmd:zinb} 
(fitted counts, often far outside 0-1) or {cmd:tobit} (whatever scale the 
outcome is measured in). Override with any valid Stata numeric display 
format (e.g. {cmd:xfmt(%9.0fc)} for a large comma-formatted count). 
Also useful whenever the default precision isn't enough to visually 
distinguish nearby axis values -- e.g. several distinct predicted-Y 
points that all happen to fall within a few hundredths of each other 
can round to identical-looking tick text at the default precision; 
a more precise {opt xfmt()}/{opt yfmt()} resolves that.{p_end}

{phang}
{opt yfmt(string)} sets the display format of {cmd:ylabel()}'s own 
{cmd:format()}) for the effect (y) axis on the graphs; default {cmd:%5.2f}.{p_end}

{dlgtab:Coefficient identification}

{phang}
{opt fbname(string)} (and {opt mbname(string)}, {opt fmbname(string)})
override the program's automatic search of {cmd:e(b)} for the names
of the coefficients for F (and M and F#M, respectively). Use these 
overrides if the program's automatic search fails (the program will tell you) 
or if you suspect it matched the wrong column - run {cmd:matrix list e(b)} 
to see the exact names Stata used.{p_end}

{phang}
{space 3}>> {opt mbname(string)}: override the program's automatic search for the name of
M's coefficient; see {opt fbname()}.

{phang}
{space 3}>> {opt fmbname(string)}: override the program's automatic search for the name of
F#M's coefficient; see {opt fbname()}.{p_end}

{phang}
{opt intvar(varname)} name of the interaction variable you created yourself and entered 
as a plain regressor, e.g., you created an interaction variable named FM (= F*M) and 
estimated your model with command line {cmd:<model name> F M FM} rather than using 
factor-variable notation such as {cmd:<model name> c.F#i.M.}{p_end}

{phang}
{opt nomainm} states that the fitted model has no main-effect coefficient for {it:M} (it contains {it:F} and
the {it:F}#{it:M} interaction but not {it:M} itself). The Structural effect is then 0 by construction and
only the Total graph is produced. It cannot be combined with {opt mbname()}. See
{bf:nomainm: models where M has no main effect} in {help xtbowenfx##remarks:Remarks}.{p_end}

{phang}
{opt siguname(string)}, {opt sigename(string)}, {opt rname(string)} and 
{opt sname(string)} let you supply the {cmd:e(b)} name of the random-effects/dispersion 
ancillary parameter(s) directly. Use these only if auto-detection fails or you suspect the 
program chose the wrong parameter. Run {cmd:matrix list e(b)} to find the name, which may be 
given as the equation name shown there (for example {cmd:lnsig2u}) or as {it:eq}{cmd::_cons}. 
The parameters must be on the log scale shown below, since the program exponentiates them:{p_end}
{pstd}{space 8}>> {opt siguname()} names the parameter holding ln(sigma_u^2), the log of the panel-level variance; sigma_u = exp(value/2). 
It applies to {cmd:xtlogit}, {cmd:xtprobit}, {cmd:xtcloglog}, {cmd:xtologit}, {cmd:xtoprobit}, 
{cmd:xtpoisson re normal} and {cmd:xttobit}. Without it the program uses {cmd:e(sigma_u)} when the 
estimation command stores it, otherwise {cmd:lnsig2u} (for {cmd:xtologit}/{cmd:xtoprobit} also {cmd:lns1_1_1}). 
A parameter holding sigma_u itself or ln(sigma_u), such as {cmd:lns1_1_1}, is not valid here;{p_end}
{pstd}{space 8}>> {opt sigename()} ({cmd:xttobit} only) names the parameter holding ln(sigma_e^2); sigma_e = exp(value/2); default {cmd:lnsig2e}. 
For {cmd:xttobit} the program also accepts models that store {cmd:sigma_u} and {cmd:sigma_e} directly, but 
only when neither {opt siguname()} nor {opt sigename()} is given. If you give either, both are 
searched on the log-variance scale (the other under its default name) and that fallback is not tried;{p_end}
{pstd}{space 8}>> {opt rname()}/{opt sname()} ({cmd:xtnbreg} only) name the parameters holding ln(r) and ln(s) (defaults {cmd:ln_r}, {cmd:ln_s}); both must be found, so if you give one the other is searched under its default name.{p_end}

{dlgtab:Model-specific}

{phang}
{opt conditional} and {opt unconditional} apply only to {cmd:xttobit} 
(an error for any other command) and are mutually exclusive. 
{opt unconditional} (the default) uses E(y), allowing y to sit at 
a censoring limit; {opt conditional} uses E(y | ll < y < ul). 
Both the effects and predicted Y respect this choice.{p_end}

{phang}
{opt outcome(#)} specifies the outcome category whose probability, P(Y={it:#}), is analyzed. 
It is {bf:{err:required}} after {cmd:xtologit} or {cmd:xtoprobit} and is an error after any 
other command. Categories are numbered 1, 2, ..., K in ascending order of the dependent variable's 
values. To analyze a different category, run {cmd:xtbowenfx} again with a different {opt outcome()}. 
Each graph's subtitle names the cutpoint(s) the chosen category depends on.{p_end}

{phang}
{opt qpoints(#)} applies only to {cmd:xtlogit}, {cmd:xtcloglog} and {cmd:xtologit}
(silently ignored if specified for any other model; only these three need quadrature). 
Controls how many Gauss-Hermite points are used to integrate G(), G'(), and G''() 
over the random effect; default = 4, down from Stata's {cmd:xtlogit} default of 12. 
See {help xtbowenfx##remarks:Remarks} below for the reason for setting a lower default 
value, and for an accuracy-vs-complexity tradeoff involved in changing it.{p_end}

{marker saving}{...} 
{dlgtab:Saving output}

{phang} 
{opt saved:ata(filename[, replace])} writes a Stata dataset containing F, M, Y, 
predicted Y (from the full model and from the model with b3 = 0), and the 
Total, Structural and Secondary effects with their SEs and CI bounds (plus 
the rescaled effects if {opt logf}/{opt logm} is specified), restricted to 
the estimation sample. Any variables named in {opt idvar()} are also saved. 
This is the {bf:only} way to keep these observation-level results once the 
program ends. Results from {opt netme} and {opt netgrid} are not saved; they 
are available only in {cmd:r()} until the next command is run. The {cmd:.dta} 
extension is added automatically if omitted, and a bare filename or relative 
path writes to your current working directory. Specify {cmd:replace} to 
overwrite an existing file. {cmd:savedata(default)} saves to 
{cmd:<generate() stub>_effects.dta} in your working directory 
(see the note on {cmd:default} below).{p_end}

{phang}
{opt idvar(varlist)} {bf:{err:requires}} {opt savedata()}. Additionally include 
one or more variables of your choosing in {opt savedata()}'s output, alongside 
F/M/Y and the effects. {cmd:xtbowenfx} operates only on {cmd:e(sample)} 
(i.e., on R of your N observations if any were dropped due to missing values), 
so {opt savedata()}'s .dta file has R rows and otherwise nothing in common with 
your original N-row dataset. Naming your own key variable(s) resolves this. An 
ordinary {cmd:merge 1:1 idvar using savedfile.dta} (or {cmd:m:1}, depending on your
data's structure) will reattach the saved effects to your original dataset. 
Uniqueness of {opt idvar()} within the estimation sample is not checked - you may 
legitimately want a non-unique key (e.g. for an {cmd:m:1} merge), and if your subsequent 
{cmd:merge 1:1} needs uniqueness that {opt idvar()} does not provide, Stata's 
{cmd:merge} will say so.{p_end}

{phang} 
{opt saveg:raph(path[, replace])} save the three graphs (plus the combined 
figure) as image files to {it:path}. {it:Path} can take many forms: a 
filename stub with a recognized graphics extension (e.g., myp.pdf) 
will generate the four files in your working directory named myp_total.pdf, 
myp_structural.pdf, myp_secondary.pdf and myp_all.pdf. A filename with no 
extension (e.g., {cmd:savegraph(myp)}) saves all graphs in {cmd:.gph} format 
to your working directory; if a directory location is specified it must end in 
a "\" or "/" (e.g., {cmd:savegraph("c:\mygraphs\")} saves files named 
bfx_total.gph, etc. to "c:\mygraphs\"). Entering {cmd:default} as the 
{opt path} writes all files to your working directory using the default 
auto-generated names bfx_total, bfx_structural, bfx_secondary and bfx_all in 
.gph format. If no path location is specified, files are saved in your working 
directory. Any {it:path} specification not ending in "\" or "/" is considered a filename, 
which is appended as a prefix to the auto-generated filenames: _total, _structural, 
_secondary and _all. A filename with no graphic extension is written as {it:.gph} 
(the default). Entering just a graph format writes auto-named graph files in 
that format to your working directory but with no user defined prefix (i.e., 
without the default "bfx" stub or a stub name specified in {opt generate()}). For 
example, {opt savegraph(.jpg)} will write: _total.jpg, _structural.jpg, 
_secondary.jpg and _all.jpg to your working directory.{p_end}

{p 8 8 2} Unless {opt nograph} is used, the program displays all graphs which the user 
may then save/export to any location and in any format they choose. Specifying 
{cmd: replace} inside {cmd:savegraph()} is independent of {cmd:savedata()}'s 
{cmd:replace} option, e.g. specifying {cmd:savedata(results.dta, replace)} and 
{opt savegraph(myfigs)} would replace the dataset "results.dta" but not replace 
any pre-existing graph files with filename stub "myfigs".{p_end}

{p 8 8 20}{opt savedata(default)} and {opt savegraph(default)} resolve to an 
auto-generated filename built from {opt generate()}'s stub and saved 
in your current Stata working directory. Keyword {cmd:default} is a 
quick choice in {opt savedata()} and {opt savegraph()} to just do a 
quick save. Both {opt savedata()} and {opt savegraph()} generate a 
confirmation message below the summary table of results, showing 
exactly where file(s) were written. If either option fails to save 
an error message below the summary table is printed instead.{p_end}

{pstd}
{opt noycommon}/{opt noxcommon} turn off {cmd:ycommon}/{cmd:xcommon}
independently on the combined figure ({cmd:<stub>_all_gr}). By
default, the combined figure's three panels (Total/Structural/Secondary) 
share one y-axis scale, so their effect magnitudes are directly comparable and, 
separately, share one x-axis scale, even though Total's own x-axis is the 
full model's predicted Y ({cmd:yhat}) and Structural's is the constrained model's 
({cmd:yhat0}); the trade-off in either case is that a panel whose own CI 
({cmd:ycommon}) or predicted-Y range ({cmd:xcommon}) is narrow relative to the other 
two can appear visually compressed in the combined figure, even though it is not 
compressed in its own, individually-displayed graph (see {opt nograph} above) or 
in its own {opt savegraph()} output, neither of which either option affects. 
A shared x-axis compression is most likely for count/continuous-outcome families 
({cmd:xtpoisson}/{cmd:xtnbreg}/{cmd:xttobit}), where removing the interaction term can 
shift the fitted range meaningfully; less likely for bounded 0-1 outcomes 
(e.g., {cmd:xtlogit}/{cmd:xtprobit}/{cmd:xtologit}), where {cmd:yhat}/{cmd:yhat0} are 
predicted probabilities on the same natural scale. Specify either, both, or neither option. 
If you have saved the three individual graphs in Stata's own {cmd:.gph} format (see 
{opt savegraph()} above), you can also reload them later and run your own {cmd:graph combine} 
with whichever of {cmd:ycommon}/{cmd:xcommon} you want, entirely independent of these options.{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:The summary table.} Aside from the graphs, {cmd: xtbowenfx's} default console output 
is a single table of effect estimates and related diagnostics:

{phang2}{cmd:{hline 78}}{p_end}
{space 8}{cmd:xtbowenfx: <family> (re), Case <#> -- Total/Structural/Secondary interaction effects}
{phang2}{cmd:{hline 78}}{p_end}
{p2col 28 32 36 2: {cmd:         Coef.   Std. Err.       z    P>|z|      [95% Conf. Interval]}}{p_end}
{phang2}{cmd:Average effects}       {space 1}|   ...{p_end}
{phang2}{cmd:  Total}               {space 11}|  ...{p_end}
{phang2}{cmd:  Structural}          {space 6}|   ...{p_end}
{phang2}{cmd:  Secondary}           {space 7}|   ...{p_end}

{pstd}
If {opt atmeans} is specified, an “At-means effects” block with the same 
three rows, computed at the sample means, is shown directly underneath the 
“Average effects” block. If {opt ctrlmeans} is specified, a “Ctrlmeans effects” 
block is added. If {opt logf}/{opt logm} is specified, a “Rescaled” block 
(labeled by whichever of F/M was rescaled, e.g., “Rescaled (F,M) effects”) 
shows the average effect converted to F’s/M’s own natural-units scale, and, 
if {opt atmeans} was also specified, a “Rescaled at-means” block does the 
same for the at-means results (see {bf:Recovering F,M-scale effects}). The 
{opt atmeans} and {opt ctrlmeans} blocks are shown only when requested.{p_end}

{pstd}
{opt ctrlmeans} estimates are a middle ground between the APE and {opt atmeans} 
estimates: F and M keep their own values and, importantly, their joint distribution 
and correlation with each other (important for an interaction analysis) while every 
{it:other} right-hand-side variable is set to its sample mean, removing sensitivity to 
whatever mix of control values happens to accompany each F, M pair without 
discarding F/M's actual variation the way {opt atmeans} does. Total and (through it) 
Secondary can differ meaningfully from the default average effect's Total/Secondary, often 
at the third or fourth decimal place, sometimes more - since Total's formula has more 
terms through which a shift in the controls can compound versus Structural's 
single-term formula; Structural typically differs only slightly. This is expected 
since {opt ctrlmeans} is a different quantity by construction (same F, M values, 
but controls at their means rather than their own observed values).{p_end}

{pstd}
{bf:nomainm: models where M has no main effect.} A theoretical specification 
may call for a model of the form Y = G(b1*F + b3*F*M + b4*Z + ...), where 
moderator M has no main-effect coefficient but enters only through its 
interaction with F. {opt nomainm} tells {cmd:xtbowenfx} not to look for 
(or require) a main-effect coefficient for M in {cmd:e(b)}. However, both 
F and M must still be given in {cmd:xtbowenfx}'s command line since M's data 
is still needed for Case detection, graphs, etc.; only its coefficient is 
treated as absent.{p_end}

{p 8 8 20} Per Bowen (2012, p.10-11), if M has no main effect the Structural 
effect = 0 and hence the Secondary effect equals the Total effect. As a result, 
under {opt nomainm}, the summary table will only show the Total row 
(Structural/Secondary are replaced by an explanatory note), and only the Total 
effect graph is produced. {cmd:r(structural)}/{cmd:r(secondary)} and the 
{cmd:{it:stub}_structural}/{cmd:{it:stub}_secondary} variables (if {opt generate()} 
or {opt savedata()} is used) are still computed and available.{p_end}

{p 6 6 8}{err: {bf:Note}}: {opt nomainm} cannot be combined with {opt mbname()} - the two options
make contradictory claims about the same coefficient.{p_end}

{pstd}
{bf:Recovering F/M-scale effects} if F/M are measured as ln(F)/ln(M).
Specifying {opt logf}/{opt logm} will report every effect rescaled to F's 
and/or M's own (raw) natural units. For example, if F enters the model as 
ln(F) and {opt logf} is specified, the program reports d2Y/dFdM by weighting 
the log-scale effect by 1/F (since d2Y/dFdM = (1/F)*d2Y/dln(F)dM); if only 
{opt logm} is specified the weight is 1/M, and if both are specified the 
weight is 1/(F*M). When computing the APE, the weight(s) are applied per observation 
before averaging. If Y is itself measured as ln(Y) and F and/or M enter as 
ln(F)/ln(M), one would not usually specify {opt logf} or {opt logm} since 
one likely wants the effects on the log scale (i.e., d2ln(Y)/(dln(F)dln(M))).{p_end}

{pstd}
{bf:Required index structure: F and M must not appear elsewhere.}
Every Case differentiates the model's linear index with respect to F
and M under one assumption: that F and M enter the index {it:only}
through {cmd:b1*F + b2*M + b3*F*M}. If F or M - in original or 
transformed form, alone or interacted with any other variable - 
also appears elsewhere in the index (e.g. a second interaction sharing 
the same moderator, such as F, M, F*M, X, and X*M all in one model), 
the true derivative with respect to F or M picks up an extra term this 
program cannot see, and Total/Structural/Secondary will be computed from 
an incomplete derivative without any warning; swapping which variable is 
treated as the focus does not fix this, it only relocates the identical gap. 
Transformations that do not introduce a second occurrence of F or M, e.g., using 
{cmd:log(income)} as F itself, are fine. 

{pstd}
{bf:Graph styling by Case.} Case 1 (F,M both continuous) plots one 
scatter series per graph. Cases 2 (F continuous, M dummy) and 3 
(F dummy, M continuous) split each graph into two colored scatter 
series by the dummy variable's value (red for 0, blue for 1), with 
a legend. Case 4 (F,M both dummy) splits each graph into FOUR colored 
scatter series, one per (F,M) combination (red for F=0,M=0; blue 
for F=1,M=0; green for F=0,M=1; orange for F=1,M=1), with a legend 
on a single row naming each combination; these individual graphs display 
normally, exactly like every other Case (see the note under 
{opt savegraph()} above); if the average effect's own confidence
interval could not be estimated (missing), the scatter is restricted
to the F=1,M=1 subgroup -- the only cell where b3 actually enters -- a
single color, no legend needed -- and the (missing) CI-bound reference
lines are omitted. In every Case, the CI band (rcap) is pooled across
all groups, not split by color, and is drawn {it:underneath} the
scatter point(s) specifically so the colored points always stay
visible even where the CI band is densest.{p_end}

{pstd}
{bf:Multiple colors for dummy F/M: why, and what the overlap means.}
Whenever F and/or M is a 0/1 dummy, every observation's effect is
computed from the {it:same} set of hypothetical F,M contrasts
regardless of that observation's own F,M values -- but the x-axis
(predicted Y) is evaluated at the observation's {it:actual}, observed
F,M values, which differ by group. This means the groups can, and
routinely do, land in different, only partially overlapping regions of
the x-axis, and coloring by group is what makes that visible rather
than mistakeable for something else. It also means two groups can
genuinely overlap: if F's and M's own coefficients happen to be close
in magnitude, two groups' predicted-Y ranges can overlap almost
completely, and without the color-coding this can look like a single
band with fewer groups than actually exist.{p_end}

{pstd}
{bf:Graph titles and the scale subtitle (logf/logm).} Whenever {opt logf} and/or 
{opt logm} is specified, each graph's title shows "ln(F)" and/or "ln(M)" in place 
of the plain variable name, and a subtitle names the scale being plotted: e.g., 
"(F,M in natural units, scaled)" by default, or "(F,M in logs, unscaled)" 
if you specify {cmd:graphscale(log)}. The subtitle shows only F, only M, or F,M 
according to which of {opt logf}/{opt logm} was specified.{p_end}

{pstd}
{bf:The APE label's display format.} Each graph marks the average partial 
effect (APE) with a red tick and label on the y-axis. This label's format 
is derived from {opt yfmt()} directly -- one more decimal place than 
{opt yfmt()} itself uses (default {cmd:%5.2f}, so the APE label defaults 
to 3 decimals) -- rather than a fixed number of digits, so it stays 
sensible whichever {opt yfmt()} is in force, including for families 
where Y is not a probability (e.g. a count model's {opt yfmt()} might 
reasonably have 0 decimals, in which case the APE label gets 1). 
The APE figure on the graph is there for visual reference only; the 
exact value is always available from the summary table or {cmd:r()}.{p_end}

{pstd}
{bf:qpoints(): accuracy vs. complexity (xtlogit, xtcloglog, xtologit).}
The default of 4 quadrature points (Stata's default is 12) keeps expressions 
short enough to avoid Stata's "expression too long" error, but fewer points 
mean a less precise integral. At the default of 4 points the error is negligible 
(< 1e-8) when sigma_u = 0.3, small (about 3e-5) at sigma_u = 0.8, still modest 
(about 5e-4) at sigma_u = 1.5, and only meaningful (about 2%) at sigma_u = 3.0, 
which is a fairly large panel-level random-effect SD. If your estimated sigma_u 
is that large, consider raising {opt qpoints()} (7 or 8 should work with a small 
set of control variables). If you then get an "expression too long" error, lower 
{opt qpoints()} again or reduce the number of control variables. No single value 
of {opt qpoints()} is both the most accurate and safe from this error for every 
model, which is why it is an option.{p_end}

{pstd}
{bf:Why only re, never fe or pa.} Fixed effects condition the random
effect out of the likelihood entirely - there is no remaining random effect
to integrate over, and no meaningful "unconditional E[y|x]" distinct
from the model already estimated. Population-averaged (GEE-style)
models are already population-averaged by construction, with no
underlying random-effects index at all. Neither has the "conditional
building block -> integrate over u_i" structure this command relies
on, so both are detected (via the {cmd:fe}/{cmd:pa} option on the
estimation command line) and refused with an error.{p_end}

{pstd}
{bf:xtpoisson}'s random-effect distribution is chosen when you run xtpoisson, 
it is not an option of this program. Stata's own default assumes the random 
effect is Gamma-distributed with mean one; adding the {cmd:normal} option to 
your {cmd:xtpoisson} call instead assumes a normal random effect. This program 
does not ask you to repeat that choice - it reads your already-fitted model's own
{cmd:e(cmdline)} to detect which one you used, and applies the matching formula 
automatically. Fit whichever you want.{p_end}

{marker netme}{...}
{title:Marginal effect of F}

{pstd}Note: The Net marginal effect is not the Secondary interaction effect, though the two 
are related. Net is {it:F}'s Full marginal effect minus its Structural marginal effect at 
{it:M}=m, so it is the part of {it:F}'s effect at {it:M}=m that is due to the interaction 
term. The Secondary interaction effect is the rate at which Net changes as {it:M} changes, 
so Net(m) is the Secondary effect integrated over {it:M} from 0 to m. For a 0/1 {it:M} 
the two coincide at {it:M}=1.

{pstd}
In a linear model, {it:F}'s marginal effect is b1 + b3*{it:M}, and the interaction 
coefficient b3 is how that effect changes with {it:M}. In a nonlinear model 
the marginal effect is G'(u)*(b1 + b3*{it:M}) and its change with {it:M} 
is the Total effect, which is the sum of the Structural effect (curvature of 
G acting through b1 and b2) and the Secondary effect (due to the interaction term). 
{opt netme} separates the two:

{phang2}ME_F(m) = marginal effect of {it:F} at {it:M}=m, full model
(a difference in G between F=1 and F=0 if {it:F} is a 0/1 dummy){p_end}
{phang2}ME_F0(m) = the same effect but with the interaction coefficient 
set to 0; it still changes with m, but acts through the curvature of G via 
its main effect (b2).{p_end}
{phang2}Net(m) = ME_F(m) - ME_F0(m){p_end}

{pstd}
The two curves coincide at {it:M}=0, because the interaction term drops out of the 
index there. Net(m) is therefore 0 at {it:M}=0 and, at any other m, is the part of {it:F}'s 
marginal effect that is due to the interaction term. Net is measured against the Structural 
effect, not against a base level of {it:M}; where it equals 0 depends on how {it:M} is coded 
(centring or rescaling {it:M} moves that point). Equivalently, since dME_F/d{it:M} is Total and 
dME_F0/d{it:M} is Structural, Net(m) is the Secondary interaction effect integrated over {it:M} from 0 to m. 
For a 0/1 {it:M}, Net(0) = 0 and Net(1)
equals the Secondary interaction effect reported in the main table. ME_F(m) net of
the Structural shift is therefore ME_F(0) + Net(m).{p_end}

{pstd}
For random-effects models, G is the random-effects-integrated expectation 
(closed form for xtprobit, xtoprobit, xtpoisson, xtnbreg and xttobit; 
Gauss-Hermite quadrature with {opt qpoints()} points for xtlogit, 
xtcloglog and xtologit), exactly as done for the Total, Structural 
and Secondary interaction effects.{p_end}

{pstd}
{opt netgrid} reports marginal effect values as a grid in which {it:F} and {it:M} are set 
to chosen values (mean and mean +/- k*SD). Net is still Full minus Structural, and is 0 at {it:M}=0, 
but is now evaluated at given levels of {it:F}. Since the 
values k*SD can fall outside the actual range of the data (and can be negative 
for a skewed, nonnegative {it:M}), the actual values used are printed with each 
row and column.{p_end}

{pstd}
{bf:logf and logm.} If {it:F} was entered as ln(F) ({opt logf}), the
marginal effect of {it:F} reported by {opt netme} and {opt netgrid} is
the effect per natural({it:raw})-unit of F (i.e., the effect with respect 
to ln(F) divided by F = exp(ln(F)), applied observation by observation; a 
constant within each {opt netgrid} column). This is the same 1/F weighting 
used for the rescaled Total, Structural and Secondary interaction effects. 
If {it:M} is entered as ln(M) ({opt logm}), the marginal effect of 
{it:F} itself needs no rescaling, but {it:M} stays on its model (ln()) scale: 
(i.e., {opt netmvals()} values and the {opt netgrid} rows (mean and mean +/- k*SD) 
are values of ln(M)), the tables also show raw M = exp(ln(M)), and {opt netgrid} 
columns for a logged {it:F} are mean and mean +/- k*SD of ln(F), with raw F units shown. 
Net is 0 at ln(M)=0 (i.e., at
M=1) and is measured on the ln(M) scale; it is {it:not} the Secondary effect integrated over raw M. With
{opt netgraph}, the x-axis shows raw M (= exp(ln(M))) by default, and the
y-axis is the effect per unit of raw F; {opt graphscale(log)} instead puts 
the x-axis on the ln(M) scale.

{pstd}
Finally, note that ME_F0 uses the values of b1 and b2 estimated in the full model 
but with b3 = 0; it is not the marginal effect from separately estimating a
model without the interaction term. If {cmd:margins} cannot evaluate an
expression (typically Stata's expression-length limit, r(130)), that entry is
computed using the numerical-gradient fallback (see {opt netnum}), a note is printed
and {cmd:r(netme_numgrad)}/{cmd:r(grid_numgrad)} is set to 1; an entry is shown as
missing only if that fallback also fails.

{marker examples}{...}
{title:Examples}

{pstd}Random-effects probit, F and M both continuous{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. xtprobit Y F M c.F#c.M Z1 Z2, re}{p_end}
{phang2}{cmd:. xtbowenfx F M}{p_end}

{pstd}Random-effects Poisson (gamma default), F continuous, M a 0/1
dummy{p_end}
{phang2}{cmd:. xtpoisson Y F i.M c.F#i.M Z, re}{p_end}
{phang2}{cmd:. xtbowenfx F M, generate(fx2)}{p_end}

{pstd}Random-effects negative binomial{p_end}
{phang2}{cmd:. xtnbreg Y F M c.F#c.M Z, re}{p_end}
{phang2}{cmd:. xtbowenfx F M}{p_end}

{pstd}Report both the at-means and ctrlmeans versions alongside the
default average effect, to compare all three{p_end}
{phang2}{cmd:. xtprobit Y F M c.F#c.M Z, re}{p_end}
{phang2}{cmd:. xtbowenfx F M, atmeans ctrlmeans}{p_end}

{pstd}F was entered as ln(F) in the fitted model (M untransformed). 
Report the average effect and atmeans both on this program's own (ln(F)) 
scale and rescaled to F's own natural-units scale, with graphs defaulting 
to the rescaled (raw) scale{p_end}
{phang2}{cmd:. gen double lnF = ln(F)}{p_end}
{phang2}{cmd:. xtprobit Y lnF M c.lnF#c.M Z, re}{p_end}
{phang2}{cmd:. xtbowenfx lnF M, logf atmeans}{p_end}

{pstd}Some observations dropped from the estimation sample for missing values. 
Save the effects along with your panel id and time variables (year) 
included, so they can be merged back with your original dataset{p_end}
{phang2}{cmd:. xtprobit Y F M c.F#c.M Z, re}{p_end}
{phang2}{cmd:. xtbowenfx F M, savedata(effects.dta, replace) idvar(id year)}{p_end}
{phang2}{cmd:. merge 1:1 id year using effects.dta}{p_end}

{pstd}Random-effects tobit with a lower limit at 0, conditional expectation{p_end}
{phang2}{cmd:. xttobit Y F M c.F#c.M Z, ll(0)}{p_end}
{phang2}{cmd:. xtbowenfx F M, conditional}{p_end}

{pstd}Random-effects logit -- both F and M dummy (Case 4); expect this call to run more slowly than the other families{p_end}
{phang2}{cmd:. xtlogit Y i.F i.M i.F#i.M Z, re}{p_end}
{phang2}{cmd:. xtbowenfx F M}{p_end}

{pstd}Random-effects ordered probit/logit and cloglog; {opt outcome(#)} is required for the ordered models{p_end}
{phang2}{cmd:. xtoprobit Yord i.F i.M i.F#i.M Z}{p_end}
{phang2}{cmd:. xtbowenfx F M, outcome(2)}{p_end}
{phang2}{cmd:. xtologit Yord i.F i.M i.F#i.M Z}{p_end}
{phang2}{cmd:. xtbowenfx F M, outcome(2) qpoints(6)}{p_end}
{phang2}{cmd:. xtcloglog Y i.F i.M i.F#i.M Z, re}{p_end}
{phang2}{cmd:. xtbowenfx F M}{p_end}

{pstd}Supplying the ancillary-parameter names directly (only if auto-detection fails). The names must be those of the log-variance parameters, ln(sigma_u^2) and ln(sigma_e^2), as shown by {cmd:matrix list e(b)}; if your {cmd:xttobit} stores {cmd:sigma_u} and {cmd:sigma_e} directly, do not use these options, since the program finds them automatically{p_end}
{phang2}{cmd:. xttobit Y F M c.F#c.M Z, ll(0)}{p_end}
{phang2}{cmd:. matrix list e(b)}{p_end}
{phang2}{cmd:. xtbowenfx F M, siguname(lnsig2u) sigename(lnsig2e)}{p_end}

{pstd}Supplying the F/M/F#M coefficient names directly (a separate, unrelated override from the ancillary-parameter one above), 
if auto-detection fails or you already know the exact {cmd:e(b)}
column names{p_end}
{phang2}{cmd:. xtprobit Y F M c.F#c.M Z, re}{p_end}
{phang2}{cmd:. matrix list e(b)}{p_end}
{phang2}{cmd:. xtbowenfx F M, fbname(F) mbname(M) fmbname(c.F#c.M)}{p_end}

{pstd}Saving the effects dataset and the graphs, each allowed to overwrite existing output{p_end}
{phang2}{cmd:. xtbowenfx F M, savedata(results.dta, replace) savegraph(figs, replace)}{p_end}

{pstd}xtlogit with many control variables; lower {opt qpoints()} if the 
default of 4 gives "expression too long" error{p_end}
{phang2}{cmd:. xtlogit Y F M c.F#c.M Z1 Z2 Z3 Z4 Z5, re}{p_end}
{phang2}{cmd:. xtbowenfx F M, qpoints(3)}{p_end}

{pstd}Marginal effect of F across values of a continuous M, with the
Structural component netted out, graphed over a fine grid{p_end}
{phang2}{cmd:. xtlogit Y F M c.F#c.M Z1 Z2, re}{p_end}
{phang2}{cmd:. xtbowenfx F M, netme netmvals(0(1)5) netgraph}{p_end}
{phang2}{cmd:. matrix list r(netme)}{p_end}

{pstd}Grid of the full, structural and Net marginal effects of F: rows
are M at its mean and mean +/- 0.5, 1 and 1.5 SD, columns are F at its mean
and mean +/- 0.5, 1 and 1.5 SD{p_end}
{phang2}{cmd:. xtbowenfx F M, netgrid}{p_end}
{phang2}{cmd:. matrix list r(grid_net)}{p_end}

{pstd}Print only the Net effect in the grid, and only the full and Net
rows in the {opt netme} table{p_end}
{phang2}{cmd:. xtbowenfx F M, netgrid netshow(net)}{p_end}
{phang2}{cmd:. xtbowenfx F M, netme netshow(full net)}{p_end}

{pstd}A coarser 3 x 3 grid (mean and mean +/- 1 SD), with the controls also at
their means{p_end}
{phang2}{cmd:. xtbowenfx F M, netgrid netsd(1) ctrlmeans}{p_end}

{pstd}Graph the net marginal effect over M for the average effect and, as
a second separate graph, with the controls at their sample means (no extra
tables){p_end}
{phang2}{cmd:. xtbowenfx F M, netme netgraph(both)}{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtbowenfx} stores the following in {cmd:r()}, accessible after {cmd:xtbowenfx} runs but before another Stata program runs:

{synoptset 32 tabbed}{...}
{p2col 5 28 28 2: {ul:Scalars}}{p_end}
{synopt:{cmd:r(ape_total)}}average partial effect, total effect{p_end}
{synopt:{cmd:r(se_total)}}standard error of {cmd:r(ape_total)}{p_end}
{synopt:{cmd:r(z_total)}}z statistic{p_end}
{synopt:{cmd:r(p_total)}}p-value{p_end}
{synopt:{cmd:r(ape_lb_total)}/{cmd:r(ape_ub_total)}}confidence interval bounds{p_end}
{synopt:{cmd:r(ape_structural)}}average partial effect, structural effect{p_end}
{synopt:{cmd:r(se_structural)}}standard error of {cmd:r(ape_structural)}{p_end}
{synopt:{cmd:r(z_structural)}}diagnostics for Structural effect{p_end}
{synopt:{space 2}/{cmd:r(p_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_structural)}}" "{p_end}
{synopt:{cmd:r(ape_secondary)}}average partial effect, secondary effect{p_end}
{synopt:{cmd:r(se_secondary)}}standard error of {cmd:r(ape_secondary)}{p_end}
{synopt:{cmd:r(z_secondary)}}diagnostics for Secondary effect{p_end}
{synopt:{space 2}/{cmd:r(p_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_secondary)}}" "{p_end}
{synopt:{cmd:r(secondary_avg_unavailable)}}always 0; retained for backward compatibility{p_end}
{synopt:{cmd:r(secondary_avg_numgrad)}}1 if Secondary's average-effect SE obtained via numerical-gradient rather than Stata's {cmd:predictnl}/{cmd:margins}, 0 otherwise{p_end}
{synopt:{cmd:r(total_numgrad)}}1 if Total's/Structural's SE (both average & per-observation effects) obtained via numerical-gradient rather{p_end}
{synopt:{space 2}/{cmd:r(structural_numgrad)}}       than Stata's {cmd:predictnl}/{cmd:margins}, 0 otherwise (expected to be rare){p_end}
{synopt:{cmd:r(atmeans_total)}}(if {opt atmeans}) total effect at the sample means{p_end}
{synopt:{cmd:r(atmeans_se_total)}}standard error of {cmd:r(atmeans_total)}{p_end}
{synopt:{cmd:r(atmeans_z_total)}}diagnostics for at-means total effect{p_end}
{synopt:{space 2}/{cmd:r(atmeans_p_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_lb_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_ub_total)}}" "{p_end}
{synopt:{cmd:r(atmeans_structural)}}(if {opt atmeans}) structural
effect at the sample means{p_end}
{synopt:{cmd:r(atmeans_se_structural)}}standard error of
{cmd:r(atmeans_structural)}{p_end}
{synopt:{cmd:r(atmeans_z_structural)}}diagnostics for at-means structural effect{p_end}
{synopt:{space 2}/{cmd:r(atmeans_p_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_lb_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_ub_structural)}}" "{p_end}
{synopt:{cmd:r(atmeans_secondary)}}(if {opt atmeans}) secondary effect
at the sample means{p_end}
{synopt:{cmd:r(atmeans_se_secondary)}}standard error of
{cmd:r(atmeans_secondary)}{p_end}
{synopt:{cmd:r(atmeans_z_secondary)}}diagnostics for at-means secondary effect{p_end}
{synopt:{space 2}/{cmd:r(atmeans_p_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_lb_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_ub_secondary)}}" "{p_end}
{synopt:{cmd:r(ape_total_raw)}}(if {opt logf}/{opt logm}) total effect rescaled to F's/M's own natural-units scale{p_end}
{synopt:{cmd:r(se_total_raw)}}standard error of {cmd:r(ape_total_raw)}{p_end}
{synopt:{cmd:r(z_total_raw)}}diagnostics for the rescaled total effect{p_end}
{synopt:{space 2}/{cmd:r(p_total_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_total_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_total_raw)}}" "{p_end}
{synopt:{cmd:r(ape_structural_raw)}}(if {opt logf}/{opt logm}) structural effect rescaled to F's/M's own natural-units scale{p_end}
{synopt:{cmd:r(se_structural_raw)}}standard error of {cmd:r(ape_structural_raw)}{p_end}
{synopt:{cmd:r(z_structural_raw)}}diagnostics for rescaled structural effect{p_end}
{synopt:{space 2}/{cmd:r(p_structural_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_structural_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_structural_raw)}}" "{p_end}
{synopt:{cmd:r(ape_secondary_raw)}}(if {opt logf}/{opt logm}) secondary effect rescaled to F's/M's own natural-units scale{p_end}
{synopt:{cmd:r(se_secondary_raw)}}standard error of {cmd:r(ape_secondary_raw)}{p_end}
{synopt:{cmd:r(z_secondary_raw)}}diagnostics for rescaled secondary effect{p_end}
{synopt:{space 2}/{cmd:r(p_secondary_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_secondary_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_secondary_raw)}}" "{p_end}
{synopt:{cmd:r(atmeans_total_raw)}}(if {opt logf}/{opt logm} with {opt atmeans}) at-means total effect rescaled to F's/M's own natural-units scale{p_end}
{synopt:{cmd:r(atmeans_se_total_raw)}}standard error of {cmd:r(atmeans_total_raw)}{p_end}
{synopt:{cmd:r(atmeans_structural_raw)}}(if {opt logf}/{opt logm} with {opt atmeans}) at-means structural effect rescaled{p_end}
{synopt:{cmd:r(atmeans_se_structural_raw)}}standard error of {cmd:r(atmeans_structural_raw)}{p_end}
{synopt:{cmd:r(atmeans_secondary_raw)}}(if {opt logf}/{opt logm} with {opt atmeans}) at-means secondary effect rescaled{p_end}
{synopt:{cmd:r(atmeans_se_secondary_raw)}}standard error of {cmd:r(atmeans_secondary_raw)}{p_end}
{synopt:{cmd:r(ape_cm_total)}}(if {opt ctrlmeans}) total effect with F and M at their real values, controls at their means{p_end}
{synopt:{cmd:r(se_cm_total)}}standard error of {cmd:r(ape_cm_total)}{p_end}
{synopt:{cmd:r(z_cm_total)}}diagnostics for the ctrlmeans total effect{p_end}
{synopt:{space 2}/{cmd:r(p_cm_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_lb_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_ub_total)}}" "{p_end}
{synopt:{cmd:r(ape_cm_structural)}}(if {opt ctrlmeans}) structural effect with F and M at their real values, controls at their means{p_end}
{synopt:{cmd:r(se_cm_structural)}}standard error of {cmd:r(ape_cm_structural)}{p_end}
{synopt:{cmd:r(z_cm_structural)}}diagnostics for the ctrlmeans structural effect{p_end}
{synopt:{space 2}/{cmd:r(p_cm_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_lb_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_ub_structural)}}" "{p_end}
{synopt:{cmd:r(ape_cm_secondary)}}(if {opt ctrlmeans}) secondary
effect with F and M at their real values, controls at their means{p_end}
{synopt:{cmd:r(se_cm_secondary)}}standard error of {cmd:r(ape_cm_secondary)}{p_end}
{synopt:{cmd:r(z_cm_secondary)}}diagnostics for the ctrlmeans secondary effect{p_end}
{synopt:{space 2}/{cmd:r(p_cm_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_lb_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_ub_secondary)}}" "{p_end}
{synopt:{cmd:r(secondary_cm_unavailable)}}always 0; retained for backward compatibility{p_end}
{synopt:{cmd:r(secondary_cm_numgrad)}}1 if ctrlmeans's own Secondary SE was obtained via the numerical-gradient route, 0 otherwise{p_end}
{synopt:{cmd:r(atmeans_shown)}}1 if the At-means block was computed and
displayed (i.e. {opt atmeans} was requested), 0 otherwise{p_end}
{synopt:{cmd:r(ctrlmeans_shown)}}1 if the Ctrlmeans block was computed and displayed (i.e. {opt ctrlmeans} was requested), 0 otherwise{p_end}
{synopt:{cmd:r(secxaxis_constrained)}}1 if Secondary's own graph uses the constrained (b3=0) predicted Y as its x-axis, 0 if it uses the full-model predicted Y{p_end}
{synopt:{cmd:r(forced_fallback)}}always 0; retained for backward compatibility{p_end}
{p2colreset}{...}

{synoptset 32 tabbed}{...}
{p2col 5 28 28 2: {ul:Matrices}}{p_end}
{synopt:{cmd:r(netme)}}(if {opt netme}) one row per value of {it:M}, columns
{cmd:m me se_me me0 se_me0 net se_net z_net p_net lb_net ub_net lb_me
ub_me lb_me0 ub_me0}: {it:M} value; full-model marginal effect of {it:F}
and its SE; structural marginal effect and its SE; Net effect, SE, z,
p-value and confidence bounds; and the confidence bounds of the first
two. Controls at observed values{p_end}
{synopt:{cmd:r(netme_cm)}}(if {opt netme} and {opt ctrlmeans}) same layout,
controls at their sample means{p_end}
{synopt:{cmd:r(netme_numgrad)}}(if {opt netme}) 1 if any entry used the
numerical-gradient fallback, 0 otherwise{p_end}
{synopt:{cmd:r(grid_numgrad)}}(if {opt netgrid}) the same for the grid{p_end}
{synopt:{cmd:r(grid_me)}}(if {opt netgrid}) full-model marginal effect of
{it:F}; rows are values of {it:M}, columns values of {it:F}{p_end}
{synopt:{cmd:r(grid_mese)}}its standard errors{p_end}
{synopt:{cmd:r(grid_me0)}, {cmd:r(grid_me0se)}}structural marginal effect
and its standard errors{p_end}
{synopt:{cmd:r(grid_net)}, {cmd:r(grid_netse)}}Net effect and its standard
errors{p_end}
{synopt:{cmd:r(grid_fvals)}, {cmd:r(grid_mvals)}}the {it:F} (row vector,
missing if {it:F} is a dummy) and {it:M} values defining the columns and
rows{p_end}
{synopt:{cmd:r(grid_me_cm)}, ...}(if {opt netgrid} and {opt ctrlmeans}) the
same six matrices with the controls at their sample means, with suffix
{cmd:_cm}{p_end}
{p2colreset}{...}

{pstd}
In addition, 14 working variables are used internally during 
computations (see {opt generate()} above): {cmd:<stub>_total},
{cmd:<stub>_total_se}, {cmd:<stub>_total_lb}, {cmd:<stub>_total_ub},
the same four suffixes for {cmd:_structural} and {cmd:_secondary}, and
{cmd:<stub>_yhat}/{cmd:<stub>_yhat0} (predicted Y, full model and
b3=0). {err:{bf:None of these results persist in your dataset once the program ends}} 
- use {opt savedata()} to save them in a separate file. 
Unless {opt nograph} is specified, four named graphs ({cmd:<stub>_total_gr}, 
{cmd:<stub>_structural_gr}, {cmd:<stub>_secondary_gr} and {cmd:<stub>_all_gr}, 
the last combining the first three) remain in memory after {cmd:xtbowenfx} finishes.{p_end}

{marker references}{...}
{title:References}

{phang}
Ai, C., and E. C. Norton. 2003. "Interaction terms in logit and probit models." {it:Economics Letters} 80(1):123-129.

{phang}
Bowen, H.P. 2012. "Testing moderating hypotheses in limited dependent variable and other nonlinear models: Secondary versus total interactions."
{it:Journal of Management}, 38(2):860-889.

{phang}
Mundlak, Y. 1978. "On the Pooling of Time Series and Cross Section Data." {it:Econometrica} 46(1):69-85.  

{phang}
Wooldridge, JM. 2019. "Correlated Random Effects Models with Unbalanced Panels." {it:Journal of Econometrics} 211(1):137-150. 

{phang}
Wooldridge, JM. 2025. "Two-Way Fixed Effects, the Two-Way Mundlak Regression, and Difference-in-Differences Estimators." {it:Empirical Economics} 69 (5). 

{marker author}{...}
{title:Author}

{pstd}
{cmd:Harry P. Bowen}, Queens University of Charlotte, bowenh@queens.edu{p_end}


