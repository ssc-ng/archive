{smcl}
{* *! version R1.47.0  25Dec2026}{...}
{vieweralsosee "predictnl" "help predictnl"}{...}
{vieweralsosee "margins" "help margins"}{...}
{vieweralsosee "nlcom" "help nlcom"}{...}
{vieweralsosee "logit" "help logit"}{...}
{vieweralsosee "fracreg" "help fracreg"}{...}
{vieweralsosee "tobit" "help tobit"}{...}
{vieweralsosee "xtbowenfx" "help xtbowenfx"}{...}
{vieweralsosee "mfbowenfx" "help mfbowenfx"}{...}
{vieweralsosee "xtmfbowenfx" "help xtmfbowenfx"}{...}
{viewerjumpto "Syntax" "bowenfx##syntax"}{...}
{viewerjumpto "Description" "bowenfx##description"}{...}
{viewerjumpto "Options" "bowenfx##options"}{...}
{viewerjumpto "Saving" "bowenfx##saving"}{...}
{viewerjumpto "Remarks" "bowenfx##remarks"}{...}
{viewerjumpto "Marginal effect of F" "bowenfx##netme"}{...}
{viewerjumpto "Examples" "bowenfx##examples"}{...}
{viewerjumpto "Stored results" "bowenfx##results"}{...}
{viewerjumpto "References" "bowenfx##references"}{...}
{viewerjumpto "Author" "bowenfx##author"}{...}
{hline}
help for {hi:bowenfx}
{hline}

{title:Title}

{phang}
{bf:bowenfx} {hline 2} performs Bowen's (2012) decomposition of a {it:{hi:Total}}
interaction effect into its {it:{hi:Structural}} and {it:{hi:Secondary}} components 
for selected nonlinear models with focus variable {bf:F}, moderator variable {bf:M}, 
and their interaction ({bf:F}#{bf:M}). This program allows {bf:F} and/or {bf:M} to be 
either continuous or 2-level (i.e., 0/1) factor variables. Use {help mfbowenfx:mfbowenfx} 
for multi-level factor variables as well as up to 3 moderator variables.{p_end}

{phang}
{space 4}{bf:bowenfx} is for single-equation nonlinear models estimated using pooled, cross-sectional, 
or time-series data. For panel data, see {help xtbowenfx:xtbowenfx}.{p_end}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:bowenfx} {it:F} {it:M} [{cmd:,} {it:options}]{p_end}

{pstd}{space 4}>> Run {cmd:bowenfx} immediately after estimating one's model, with no 
other estimation command in between.{p_end}
{pstd}{space 4}>> {it:F} and {it:M} {cmd:must be} the exact variable names used in estimated model. 
{bf:DO NOT} include {cmd:i.}/{cmd:c.} prefixes (the program detects if factor-variable notation was used).{p_end}
{pstd}{space 4}>> {it:F} and {it:M} {cmd:must be} either continuous or binary (0/1) factor variables. 
For multi-level factor variables use {help mfbowenfx:mfbowenfx}.{p_end}

{pstd}
The program accepts these models: {cmd:cloglog}, {cmd:logit}, {cmd:logistic}, {cmd:probit},
{cmd:fracreg (logit/probit)}, {cmd:poisson}, {cmd:zip}, {cmd:nbreg}, {cmd:zinb}, 
{cmd:ologit}, {cmd:oprobit}, {cmd:tobit}.{p_end}

{pstd}
The program {bf:does not save results to, or otherwise alter, the user's dataset}. Use 
{opt savedata()} to save computed effect values, etc., to a file for later use. See 
{help bowenfx##options:Options}, {help bowenfx##saving:Saving output} and 
{help bowenfx##remarks:Remarks} below. See also {help bowenfx##results:Stored Results} for 
r() values returned by the program (available only until Stata executes another program).{p_end}

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Main}
{synopt:{opt gen:erate(name)}}stub used internally for working
variables during the computation; default is {cmd:bfx}{p_end}
{synopt:{opt atmeans}}also report each effect evaluated once, at the
sample means (Bowen 2012 Appendix-A style){p_end}
{synopt:{opt ctrlm:eans}}also report each effect with {it:F} and {it:M}
kept at their own real, per-observation values (as in the default
average effect) but every OTHER control variable replaced by its
sample mean -- a third quantity, distinct from both the default
average effect and {opt atmeans}{p_end}
{synopt:{opt graphscale(string)}}which scale the graphs show,
{cmd:log} or {cmd:raw}; only meaningful (and only allowed) when
{opt logf} and/or {opt logm} is specified; default {cmd:raw} whenever
either is{p_end}
{synopt:{opt level(#)}}confidence level for effects and CIs; default
is {cmd:level(95)} (or {cmd:c(level)}){p_end}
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
{help bowenfx##netme:Marginal effect of F}){p_end}
{synopt:{opt netmv:als(numlist)}}values of {it:M} used by {opt netme}{p_end}
{synopt:{opt netnum}}compute every {opt netme}/{opt netgrid} entry by the numerical-gradient delta method
instead of {cmd:margins, expression()}{p_end}
{synopt:{opt netsd(numlist)}}positive SD multiples for {opt netgrid}
(default {cmd:0.5 1 1.5}){p_end}
{synopt:{opt netsh:ow(string)}}which quantities the {opt netme} and
{opt netgrid} tables print: any of {cmd:full}, {cmd:struct}, {cmd:net}
(or {cmd:all}); default all{p_end}
{synopt:{opt nogr:aph}}suppresses the three effect-vs-predicted-Y graphs, 
the combined figure, and all {opt netgraph()} graphs.{p_end}
{synopt:{opt secx:axis(string)}}x-axis choice for the Secondary graph
only ({cmd:auto} default, {cmd:full}, or {cmd:constrained}); Total is
always full-model, Structural is always constrained{p_end}
{synopt:{opt xfmt(string)}}display format for the predicted-Y (x) axis
on the graphs; default {cmd:%5.1f}{p_end}
{synopt:{opt yfmt(string)}}display format for the effect (y) axis on
the graphs; default {cmd:%5.2f}{p_end}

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

{syntab:Model-specific}
{synopt:{opt cond:itional}}(tobit only) use the conditional expectation E(y | ll < y < ul){p_end}
{synopt:{opt uncond:itional}}(tobit only, the default) use the unconditional expectation E(y){p_end}
{synopt:{opt outc:ome(#)}}{bf:required for ologit and oprobit only}: the outcome
category ("breakpoint") whose probability defines G(){p_end}

{syntab:Saving output}
{synopt:{opt saved:ata(filename[, replace])}}save a .dta with F, M, Y,
predicted Y (both full-model and b3=0), and the three effects
(value/se/CI), restricted to the estimation sample -- the {bf:only}
way to keep any of this after the command finishes. {cmd:filename} can
be the literal word {cmd:default} for an auto-generated name in your
working directory. {cmd:replace} is a suboption of {cmd:savedata()}
itself, not a separate option{p_end}
{synopt:{opt idvar(varlist)}}include one or more of your own key/
identifier variables in {opt savedata()}'s output, so you can merge
the saved effects back onto your original dataset; requires {opt savedata()}{p_end}
{synopt:{opt saveg:raph(path[, replace])}}save the three graphs (plus
the combined figure) as image files to {it:path} (a filename stub with
a recognized graphics extension, a bare filename or {cmd:.gph} for
Stata's native format, a directory, or the literal word {cmd:default}
for an auto-generated name in your working directory). Option {cmd:replace}
here is independent of {cmd:replace} in {cmd:savedata()}{p_end}
{synopt:{opt noxc:ommon}}turn off {cmd:xcommon} specifically on the combined figure ({cmd:<stub>_all_gr}).
Default: the three panels share one x axis (i.e., xcommon is active){p_end}
{synopt:{opt noyc:ommon}}turn off {cmd:ycommon} specifically on the combined figure ({cmd:<stub>_all_gr}).
Default: the three panels share one y axis (i.e., ycommon is active).{p_end}

{synoptline}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{p 5 5 20}
{cmd:bowenfx} computes, for an already-estimated nonlinear model of
the form Y = G(u) = G(b0 + b1*F + b2*M + b3*F#M + b4*Z), the {bf:Total}, 
{bf:Structural}, and {bf:Secondary} interaction effect, each indicating how 
"focus" variable F's effect on Y varies with "moderator" variable M. The 
program performs Bowen's (2012) decomposition of the {bf:Total} 
interaction effect in a nonlinear model (which is {bf:NOT} the coefficient 
(b3) on the interaction variable, see Ai and Norton (2003)). Per Bowen, 
the {bf:Total} interaction effect confounds two interaction effects: a 
{bf:Structural} effect arising from the model's nonlinearity and a {bf:Secondary} 
effect due to including an interaction variable (F#M) in the model. 
Bowen's method permits identification and testing of the theoretically 
correct {bf:Secondary} interaction effect that arises only from the presence 
of the interaction variable in the model. The program also (optionally) 
computes the marginal effect of F, which can take Full, Structural and 
Net forms (see {help bowenfx##netme:Marginal Effect of F}).{p_end}

{pstd}
The program automatically:

{phang2}1. Determines the model family.{p_end}
{phang2}2. Determines the "Case": Case 1 = F and M continuous; Case 2 = 
F continuous, M 0/1; Case 3 = F 0/1, M continuous; Case 4 = both 0/1.{p_end}
{phang2}3. Locates the coefficients on F, M, and F#M, whether or 
not factor-variable notation was used, and reconstructs the entire 
linear index (u) so standard errors correctly reflect all estimated parameters.{p_end}
{phang2}4. Builds the closed-form G() function for the model (and, for tobit, the 
limit type and conditional/unconditional expectation), along with closed-forms 
for G'() and G''() that define each effect expression (See Remarks: {bf:Closed-form derivatives}).{p_end}
{phang2}5. Displays effect estimates and their diagnostics in a single summary 
table rather than separately (see {help bowenfx##remarks:Remarks} for the table's layout). 
Additionally, each effect is plotted against predicted Y at each observation (with Case-specific 
graph styling (see {help bowenfx##remarks:Remarks})); the Total graph against the full model's predicted Y, 
the Structural graph against the constrained (b3=0) model's predicted Y, and the 
Secondary graph against a choice governed by {opt secxaxis()} (see Options below).{p_end}

{pstd}
{cmd:bowenfx} leaves the user's dataset in memory unchanged; 
{err:no results directly persist unless you use {opt savedata()}} (but see 
{helpb bowenfx##results:Stored Results}).{p_end}

{marker options}{...}
{title:Options}

{dlgtab:Main}

{phang}
{opt atmeans} additionally reports each effect evaluated {bf:once}, 
at the sample means of every right-hand-side variable - an exact analogue 
of Bowen (2012) Appendix A's approach (means of the focus, moderator, and 
interaction variables plugged directly into the total/structural/secondary 
formulas). This is a {bf:different} number from the mean (the APE value) of per-observation 
values reported by default; the two coincide only in special cases. 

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
{opt logf}/{opt logm} indicate that F and/or M
were themselves entered into the fitted model as ln(F)/ln(M), rather
than F/M directly -- i.e. this program is differentiating with respect
to ln(F)/ln(M), whatever the variable happens to be named (naming a
variable {cmd:lnF} does not itself trigger this; only the option does).
When set, every effect -- the average effect, {opt atmeans}, and (for
{opt logf}/{opt logm} together with {opt atmeans}) their standard
errors -- is additionally reported rescaled to F's and/or M's own
natural-units scale, via the exact chain rule (dividing by F, M, or
F*M, whichever was logged) described under {bf:Recovering F,M-scale
effects} in Remarks below. Only meaningful for Cases 1-3 -- a dummy
was never plausibly log-transformed, and the chain-rule rescaling this
relies on has no analogue for a 0/1 indicator, so {opt logf} errors if
F is detected as a dummy, and likewise {opt logm} for M. Either, both,
or neither may be specified.

{phang}
{opt netgraph}[{cmd:(}{it:obs}|{it:means}|{it:both}{cmd:)}] ({err:{bf:Requires {opt netme}}}). 
Draws the {opt netme} results against {it:M}: the full-model and structural
marginal effects of {it:F}, and the Net effect, with confidence
intervals shown for the full-model and Net effects. {cmd:netgraph} or 
{cmd:netgraph(obs)} uses the controls at their observed values (the average 
marginal effect; graph name {it:stub}{cmd:_netme}, default {cmd:bfx_netme});
{cmd:netgraph(means)} uses the controls at their sample means, with {it:F}
and {it:M} as above (graph name {it:stub}{cmd:_netme_cm}, default 
{cmd:bfx_netme_cm}); {cmd:netgraph(both)} draws the two as separate graphs. 
Asking for the controls-at-means graph does {it:not} print the controls-at-means 
tables or add the {opt ctrlmeans} block to the main table; use {opt ctrlmeans} 
for those as well. The title is "Marginal effect of {it:F} on {it:depvar} over 
{it:M}" with a second line "(controls as observed)" or "(controls at sample means)"; 
the ME graphs use 21 evenly spaced {it:M} values (also with {opt netmvals()}) when
{it:M} is continuous. When {it:M} is a dummy the graph has just the two points
{it:M}=0 and {it:M}=1, joined by dotted (full, Net) or dashed (structural) lines, with the
x-axis labelled 0 and 1. Option {opt netgraph} is suppressed if {opt nograph} is specified.

{phang}
{opt nograph} suppresses the three {cmd:twoway} graphs (effect vs. predicted Y, with 
confidence intervals) and the combined {cmd:graph combine} figure produced by default.

{phang}
{opt netgrid} reports the full-model marginal effect of {it:F}, 
the structural marginal effect, and their difference (Net) on a grid: 
rows are values of {it:M} and columns values of {it:F}, each equal to 
its sample mean plus k times its sample SD for 
k = -1.5, -1, -0.5, 0, 0.5, 1, 1.5, giving a 7 x 7 grid. In each cell
{it:F} and {it:M} are {it:fixed} at the grid values for every
observation (unlike {opt netme}, {it:F} is not averaged over its
observed values), so the dependence of the marginal effect on the level
of {it:F} shows up across columns. There is one panel for each of the
three quantities, with the standard error in parentheses under each
estimate. Estimates are marked with stars for two-sided significance
based on the normal z = estimate/SE: * p<0.05, ** p<0.01, *** p<0.001. 
A 0/1 {it:F} is not scaled and gives a single column (the 0 to
1 difference does not depend on a chosen {it:F}); a 0/1 {it:M} gives the
two rows 0 and 1 plus a third row, {it:M}=1 minus {it:M}=0, a contrast with its own
delta-method standard error. The contrast is the Total interaction effect for the full 
model, the Structural interaction effect for the structural panel and the Secondary 
effect for the Net panel, each at that value of {it:F}; when {it:F} is also a 0/1
dummy these equal the Total, Structural and Secondary effects in the main output. The
matrices {cmd:r(grid_*)} then have three rows. With {opt ctrlmeans}, the panels are repeated 
with the control variables at their sample means. {opt logf}/{opt logm} are allowed; 
see {help bowenfx##netme:Marginal effect of F} for how they are handled.

{phang}
{opt netme} reports, at each of several values {it:m} of {it:M}, the average 
marginal effect (APE) of {it:F} from the full model, the APE with the interaction 
coefficient set to 0 (the "structural" marginal effect), and their difference 
("Net"), each with a delta-method standard error. 
See {help bowenfx##netme:Marginal effect of F} below. {opt logf}/{opt logm}
are allowed. If {opt ctrlmeans} is also specified, the table is repeated with 
all control variables at their sample means.

{phang}
{opt netmvals(numlist)} ({err:{bf:Requires {opt netme}}}). Gives the values of 
{it:M} at which {opt netme} is evaluated (on the model's own scale, so ln(M) if 
{opt logm} is specified). If {it:M} is a 0/1 dummy the values must be 0 and/or 1
(default: both). Otherwise the default is the 10th, 25th, 50th, 75th
and 90th percentiles of {it:M} in the estimation sample; a numlist such
as {cmd:netmvals(0(0.5)4)} gives a finer grid for plotting. With {opt netgraph} 
and no {opt netmvals()}, the printed table keeps the five percentile values, but 
the graph is drawn over 21 evenly spaced values of {it:M} from its 5th to its 
95th percentile, so the curves are smooth. If you specify {opt netmvals()}, the 
table uses exactly those values and the graph is drawn over 21 evenly spaced values 
from the smallest to the largest.

{phang}
{opt netsd(numlist)} ({err:{bf:Requires {opt netgrid}}}). Gives the positive 
SD multiples used by {opt netgrid}; the grid comprises the mean and the 
mean +/- each multiple. For example {cmd:netsd(1 2)} gives a 5 x 5 grid at -2, -1, 0, 1, 2 SDs.

{phang}
{opt netsh:ow(string)} chooses which of the three quantities the {opt netme} 
and {opt netgrid} tables print: {cmd:full} (the full-model marginal effect 
of {it:F}), {cmd:struct} (the structural marginal effect, also accepted as 
{cmd:structural}) and {cmd:net} (full minus structural), in any combination, 
or {cmd:all} (the default). For example, {cmd:netshow(net)} prints only the 
Net effect and {cmd:netshow(full net)} prints the full-model and Net effects. 
The option affects only what is printed: all three quantities are still computed 
and returned in {cmd:r()}, and {opt netgraph} still plots all three. It
requires {opt netme} and/or {opt netgrid}.

{phang}
{opt netnum} ({bf:rarely needed}) ({err:{bf:Requires {opt netme} and/or {opt netgrid}}}). 
Forces a numerical-gradient delta method for every {opt netme}/{opt netgrid} entry instead 
of using {cmd:margins, expression()}. The program uses the method automatically, with a note, 
if {cmd:margins} cannot evaluate an expression (r(130)).{p_end}

{phang}
{opt secxaxis(string)} controls the x-axis used by the
{bf:Secondary} graph only. The Total graph always plots against the
full model's predicted Y, and the Structural graph always plots
against the constrained (b3=0) predicted Y, and is not user-overridable 
since each has a single internally consistent choice (see 
{help bowenfx##remarks:Remarks} below). Secondary is the only effect 
where the choice is ambiguous (per Bowen 2012's Expression 21, it is 
a function of {it:both} predictions), so it alone is offered as an option.{p_end}

{phang2}{cmd:{ul:Allowed values:}}{p_end}
{phang2}{cmd:constrained}: plot against predicted Y computed with the
interaction coefficient b3 = 0 (i.e., the fitted value from the model 
that omits the F*M term). This matches Bowen (2012) Figure 5, whose caption 
predicts "with the interaction variable excluded."{p_end}
{phang2}{cmd:full}: plot against the full model's predicted Y (the same 
series the Total graph uses).{p_end}
{phang2}{cmd:auto} (the default): {cmd:constrained} for Case 1 (F,M both 
continuous), {cmd:full} for Cases 2-4 (at least one of F/M dummy).{p_end}

{phang}
{opt xfmt(string)} sets the display format ({cmd:xlabel()}'s own
{cmd:format()}) for the
predicted-Y (x) axis on the graphs; default {cmd:%5.1f}. Both defaults
were tuned for logit/probit's 0-1 probability scale and are usually
wrong for {cmd:poisson}/{cmd:nbreg}/{cmd:zinb} (fitted counts, often
far outside 0-1) or {cmd:tobit} (whatever scale the outcome is measured
in). Override with any valid Stata numeric display format (e.g.
{cmd:xfmt(%9.0fc)} for a large comma-formatted count). Also useful
whenever the default precision isn't enough to visually distinguish
nearby axis values -- e.g. several distinct predicted-Y points that
all happen to fall within a few hundredths of each other can round to
identical-looking tick text at the default precision; a more precise
{opt xfmt()}/{opt yfmt()} resolves that.

{phang}
{opt yfmt(string)} sets the display format ({cmd:ylabel()}'s own
{cmd:format()}) for the effect (y) axis on the graphs; default {cmd:%5.2f}.

{dlgtab:Coefficient identification}

{phang}
{opt fbname(string)} (and {opt mbname(string)}, {opt fmbname(string)})
override the program's automatic search of {cmd:e(b)} for the names
of the coefficients for F (and M and F#M, respectively). Use these 
overrides if the program's automatic search fails (the program will tell you) 
or if you suspect it matched the wrong column - run {cmd:matrix list e(b)} 
to see the exact names Stata used.

{phang}
{space 3}>> {opt mbname(string)}: override the program's automatic search for the name of
M's coefficient; see {opt fbname()}.

{phang}
{space 3}>> {opt fmbname(string)}: override the program's automatic search for the name of
F#M's coefficient; see {opt fbname()}.

{phang}
{opt intvar(varname)} name of the interaction variable you created yourself and entered 
as a plain regressor, e.g., you created an interaction variable named FM (= F*M) and 
estimated your model with command line {cmd:<model name> F M FM} rather than using 
factor-variable notation such as {cmd:<model name> c.F#i.M.}{p_end}

{phang}
{opt nomainm} states that the fitted model has no main-effect coefficient for {it:M} (it contains {it:F} and
the {it:F}#{it:M} interaction but not {it:M} itself). The Structural effect is then 0 by construction and
only the Total graph is produced. It cannot be combined with {opt mbname()}. See
{bf:nomainm: models where M has no main effect} in {help bowenfx##remarks:Remarks}.

{dlgtab:Model-specific}

{phang}
{opt conditional} and {opt unconditional} apply only to tobit models
and are mutually exclusive. {opt unconditional} (the default) uses
E(y), allowing y to sit at a censoring limit; {opt conditional} uses
E(y | ll < y < ul). Both the effects and predicted Y respect this choice.

{phang}
{opt unconditional}: see {opt conditional}.

{phang}
{opt outcome(#)} is {bf:required when the estimated model is ologit or oprobit},
and is otherwise ignored. It specifies which outcome category's
probability, P(Y={it:#}|x), is used as G() -- both for the effect
calculations and for predicted Y on the graphs. Re-run the command
with a different {opt outcome(#)} to see the effect on a different
category. Each graph's title carries a second line naming which
cutpoint(s) that category's G() actually depends on: {cmd:(at cutpoint
1)} for the first category, {cmd:(at cutpoint K-1)} for the last (with
K categories total), and {cmd:(between cutpoints J and J+1)} for any
interior category -- interior categories genuinely depend on both
adjacent cutpoints at once, which is also why an interior category's
graph can show values doubling back on themselves (predicted Y is not
monotonic in the underlying index for those categories; see the
{opt outcome(#)} discussion under Remarks for why this happens and why
it is expected, not an error).

{marker saving}{...} 
{dlgtab:Saving output}

{phang} 
{opt saved:ata(filename[, replace])} writes a Stata dataset (extension {cmd:.dta} 
is added automatically if omitted) containing F, M, Y, predicted Y (full-model and 
restricted-model (when b3=0)), and all three effects with their SEs and CI bounds, 
restricted to the estimation sample. A relative path or bare filename writes to 
your current Stata working directory. {cmd:savedata(default)} saves to 
{cmd:<generate() stub>_effects.dta} in your working directory (see the note on 
{cmd:default} below). Results from {opt netme} and {opt netgrid} (if specified) 
are not saved; they are available only in {cmd:r()} (see Stored results).{p_end}

{phang}
{opt idvar(varlist)} additionally includes one or more variables of your choosing 
in {opt savedata()}'s output, alongside F/M/Y/the effects. This program operates 
only on {cmd:e(sample)}, R <= your N observations. If any observations were dropped 
due to missing values on a model variable the saved file will have R rows and 
otherwise nothing in common with your original N-row dataset to merge back with. 
Naming your own key variable (a simple id, or several variables together for panel 
data) closes that gap: an ordinary {cmd:merge 1:1 idvar using savedfile} (or {cmd:m:1}, 
depending on your data's structure) reattaches the saved effects to your original
dataset. Requires {opt savedata()} - an id variable serves no purpose without a 
saved file to attach it to; specifying {opt idvar()} without {opt savedata()} 
is an error. Uniqueness of {opt idvar()} within the estimation sample is not 
checked - you may legitimately want a non-unique key (e.g. for an {cmd:m:1} merge), 
and if your later {cmd:merge 1:1} needs uniqueness {opt idvar()} does not provide, 
Stata's {cmd:merge} will say so.{p_end}

{phang} 
{opt saveg:raph(path[, replace])} save the three graphs (plus the combined 
figure) as image files to {it:path}. {it:Path} can take many forms: a 
filename stub with a recognized graphics extension (e.g., myp.pdf) 
will generate the four files in your working directory named myp_total.pdf, 
myp_structural.pdf, myp_secondary.pdf and myp_all.pdf. A filename with no 
extension (e.g., {cmd:savegraph(myp)}) saves all graphs in {cmd:.gph} format 
to your working directory; if a directory location is specified it must end in 
a "\" or "/" (e.g., {cmd:savegraph("c:\mygraphs\myp\")} saves files named 
myp_total.gph, etc. to "c:\mygraphs\". Entering {cmd:default} as the 
{opt path} writes all files to your working directory using the default 
auto-generated names bfx_total, bfx_structural, bfx_secondary and bfx_all in 
.gph format. If no path location is specified, files are saved in your working 
directory. Any {it:path} specification not ending in "\" or "/" is considered a filename, 
which is appended as a prefix to the auto-generated filenames: _total, _structural, 
_secondary and _all. A filename with no graphic extension is written as {it:.gph} 
(the default). To write auto-named files with no user defined prefix (i.e., without the 
default "bfx" stub or a stub name specified in {opt generate()}, in say .jpg format use 
{opt savegraph(.jpg)} which will write files: _total.jpg, _secondary.jpg, etc.{p_end}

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

{phang}
{opt noycommon}/{opt noxcommon} turn off {cmd:ycommon}/{cmd:xcommon}
independently on the combined figure ({cmd:<stub>_all_gr}). By
default, the combined figure's three panels (Total/Structural/Secondary) 
share one y-axis scale, so their effect magnitudes are directly comparable and, 
separately, share one x-axis scale, even though Total's own x-axis is the full 
model's predicted Y ({cmd:yhat}) and Structural's is the constrained model's 
({cmd:yhat0}); the trade-off in either case is that a panel whose own CI 
({cmd:ycommon}) or predicted-Y range ({cmd:xcommon}) is narrow relative to the 
other two can appear visually compressed in the combined figure, even though it 
is not compressed on its own, individually-displayed graph (see {opt nograph} 
above) or in its own {opt savegraph()} output, neither of which either option 
affects. A shared x-axis compression is most likely for count/continuous-outcome 
families (e.g., {cmd:poisson}/{cmd:nbreg}/{cmd:zinb}/{cmd:tobit}), where removing 
the interaction term can shift the fitted range meaningfully; less likely for bounded 
0-1 outcomes (e.g., {cmd:logit}/{cmd:probit}/{cmd:ologit}/{cmd:oprobit}), where 
{cmd:yhat}/{cmd:yhat0} are both predicted probabilities on the same
natural scale. {opt noycommon}/{opt noxcommon} let each panel use its own
independent y-axis/x-axis scale instead. Specify either, both, or neither option. 
If you have saved the three individual graphs in Stata's own {cmd:.gph} format 
(see {opt savegraph()} above), you can also reload them later and run your own 
{cmd:graph combine} with whichever of {cmd:ycommon}/{cmd:xcommon} you want, 
entirely independent of these options.{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:The summary table.} Aside from the graphs, {cmd: bowenfx's} default console output 
is a single table of effect estimates and related diagnostics:

{phang2}{cmd:{hline 78}}{p_end}
{space 8}{cmd:bowenfx: <family>, Case <#> - Total/Structural/Secondary interaction effects}
{phang2}{cmd:{hline 78}}{p_end}
{p2col 28 32 36 2: {cmd:         Coef.   Std. Err.       z    P>|z|    [95% Conf. Interval]}}{p_end}
{phang2}{cmd:Average effects}       {space 1}|   ...{p_end}
{phang2}{cmd:  Total}               {space 11}|  ...{p_end}
{phang2}{cmd:  Structural}          {space 6}|   ...{p_end}
{phang2}{cmd:  Secondary}           {space 7}|   ...{p_end}

{pstd}
If {opt atmeans} is specified, an "At-means effects" block is also shown 
directly below the "Average effects" block with the same three rows but 
computed at the sample means of all variables. Similarly, specifying {opt ctrlmeans} 
(alone or with {opt atmeans}) adds a "Ctrlmeans effects" block. If {opt logf}/{opt logm} 
is specified, a "Rescaled" block (labeled by whether F/M was rescaled, 
e.g. "Rescaled (F,M) effects") shows the average effect converted to F's/M's 
own natural units, and (if {opt atmeans} was also specified) a further 
"Rescaled at-means" block does the same for the at-means estimates - see 
{bf:Recovering F,M-scale effects} below for details. {opt atmeans} and 
{opt ctrlmeans} are optional - the default is to show neither.

{pstd}
{opt ctrlmeans} estimates are a middle ground between the APE and {opt atmeans} estimates: 
F and M keep their own values and, importantly, their joint distribution and correlation 
with each other (important for an interaction analysis) while every {it:other} 
right-hand-side variable is set to its sample mean, removing sensitivity to 
whatever mix of control values happens to accompany each F, M pair without 
discarding F/M's actual variation the way {opt atmeans} does. Total and (through it) 
Secondary can differ meaningfully from the default average effect's own Total/Secondary 
- often in the third or fourth decimal place, sometimes more - since Total's formula 
has more terms through which a shift in the controls can compound versus Structural's 
single-term formula; Structural typically differs only slightly. This is expected 
since {opt ctrlmeans} is a different quantity by construction (same F, M values, 
controls at their means rather than their own observed values).{p_end}

{pstd}
{bf:nomainm: models where M has no main effect.} A theoretical specification 
may call for a model of the form Y = G(b1*F + b3*F*M + b4*Z + ...), 
where the moderator M has no separate main-effect coefficient but enters only 
through its interaction with F. {opt nomainm} tells {cmd:bowenfx} not to look 
for (or require) a main-effect coefficient for M in {cmd:e(b)}. However, 
both F and M must still be given in the command line since M's data 
is still needed for Case detection, graphs, etc.; only its coefficient 
is treated as absent.{p_end}

{p 6 6 20}Bowen (2012, p.10-11) shows that when M has no main effect, the 
structural effect is always zero, so the secondary effect equals 
the total effect. Both quantities still have to be computed, via G'()/G''() 
and the full model (unless the model is linear, the Secondary effect never reduces 
to the raw coefficient (b3) on the interaction variable). Because the 
Total and Secondary effects are numerically identical under {opt nomainm}, 
and the Structural effect always equals 0, the summary table will only show 
the Total row (Structural/Secondary are replaced by an explanatory note), and 
only the Total effect graph is produced. {cmd:r(structural)}/{cmd:r(secondary)} and 
the {cmd:{it:stub}_structural}/{cmd:{it:stub}_secondary} variables (if {opt generate()} 
or {opt savedata()} is used) are still computed and available should one wish to 
verify this "secondary effect equals the total effect" directly in their results.{p_end}

{p 6 6 8}{err: {bf:Note}}: {opt nomainm} cannot be combined with {opt mbname()} - the two options
make contradictory claims about the same coefficient.{p_end}

{pstd}
{cmd:fracreg logit} and {cmd:fracreg probit} use the same conditional mean 
as {cmd:logit} and {cmd:probit}, so {cmd:bowenfx} treats them exactly as in 
those models, with a 0-1 outcome scale; the fitted model's own covariance 
matrix is used, so {cmd:vce(robust)} and {cmd:vce(cluster} {it:clustvar}{cmd:)} 
carry through to the standard errors. For a pooled panel data fit with Mundlak 
terms (correlated-random-effects), the Mundlak means are treated as ordinary 
control variables - they are held at their sample means under  
{opt atmeans}/{opt ctrlmeans} like any other control variable. 

{pstd}
{bf:Closed-form derivatives.} Each model uses closed-form G'()/G''() 
derived directly for its own G(), rather than generic central finite 
differences (which would evaluate G() three times per index value: 
u+h, u-h, u, and combine algebraically). Generic finite differences 
work for a simple G(), but for a model whose G() is already 
multi-term (e.g., McDonald-Moffitt's tobit formula), tripling it 
for Total, tripling it again for Structural, then concatenating 
both full copies for Secondary can exceed Stata's documented limit 
on expression complexity (more than 255 nested parenthesis pairs or 
more than 66 dyadic operators). Building G'/G'' directly (each evaluated 
once per index value instead of three times) avoids this constraint, is 
shorter, and more accurate.{p_end}

{pstd}
{bf:Required linear index structure: F and M must not appear elsewhere.} Every
Case above differentiates the model's linear index (u) with respect to F and M 
assuming F and M enter the index {it:only} through {cmd:b1*F + b2*M + b3*F#M}, 
nowhere else. If F or M, in original or transformed form (e.g. a squared term, 
a log, or the same variable entered a second time under a different name), also 
appears elsewhere in the linear index, alone or interacted with any other variable, 
the program will produce incorrect results (since the Total/Structural/Secondary 
effects will be computed from an incomplete derivative without warning). 
For example, the model Y = G(b1*F + b2*M + b3*F*M + b4*F*H + b5*Z) would 
be invalid since F is also being interacted with variable H. By contrast, 
transformations of F or M that do not introduce a second occurrence, e.g., 
using {cmd:log(income)} as F itself, are fine: the program then differentiates 
with respect to {cmd:log(income)} directly, exactly as it would for any other F. 
Interactions or nonlinear terms confined to the {it:other} control variables 
(not involving F or M) are unaffected and do not violate this assumption.

{pstd}
{bf:Recovering F/M-scale effects} if F/M are measured as ln(F)/ln(M).
Specifying {opt logf}/{opt logm} (see Options above) will report every 
effect rescaled to F's and/or M's own (raw) natural units. For example, 
if F enters the model as ln(F) and {opt logf} is specified, the program 
reports d2Y/dFdM by weighting the log-scale effect by 1/F (since d2Y/dFdM 
= (1/F)*d2Y/dln(F)dM); if only {opt logm} is specified the weight is 1/M, 
and if both are specified the weight is 1/(F*M). When computing the APE, 
the weight(s) are applied per observation before averaging. If Y is itself 
measured as ln(Y) and F and/or M enter as ln(F)/ln(M), one would not usually 
specify {opt logf} or {opt logm} since one likely wants the effects 
on the log scale (i.e., d2ln(Y)/dln(F)dln(M)).{p_end}

{pstd}
{bf:Choosing the Secondary x-axis (secxaxis()).} Total and Structural
graphs each have a single internally consistent x-axis choice, so neither 
is user-overridable: Total's formula depends only on the full model's index, 
and Structural's formula only depends on the constrained (b3=0) model's index. 
In contrast, Secondary's formula is a function of {it:both} predictions (see 
Bowen's (2012), expression 21) - plotting it against a single x-axis requires 
a choice, which is why {opt secxaxis()} exists (and only for Secondary). 
{cmd:secxaxis(auto)}, the default, uses the constrained prediction for Case 1 
(F and M continuous) and the full-model prediction for Cases 2-4.{p_end}

{pstd}
{bf:Graph styling by Case.} Case 1 (F,M both continuous) plots one scatter 
series per graph. Cases 2 (F continuous, M dummy) and 3 (F dummy, M continuous) 
split each graph into two colored scatter series by the dummy variable's value 
(red for 0, blue for 1), with a legend. Case 4 (F,M both dummy) splits each 
graph into FOUR colored scatter series, one per (F,M) combination 
(red for F=0, M=0; blue for F=1, M=0; green for F=0, M=1; orange for F=1, M=1), 
with a legend. If the average effect's own confidence interval could not be estimated 
(missing), the scatter is restricted to the F=1, M=1 subgroup 
- the only cell where b3 actually enters - a single color, no legend needed 
- and the (missing) CI-bound reference lines are omitted. (see 
{bf:Multiple colors for dummy F/M} below for why). In every Case, 
the CI band (rcap) is pooled across all groups, not split by color.

{pstd}
{bf:Multiple colors for dummy F/M: why, and what the overlap means.}
Whenever F and/or M is a 0/1 dummy, every observation's effect is
computed from the {it:same} set of hypothetical F,M contrasts 
regardless of that observation's own F,M values (e.g., Case 4's Total
always evaluates the F=1,M=1 vs F=1,M=0 vs F=0,M=1 vs F=0,M=0
contrasts, using that observation's own Z's) - but the x-axis
(predicted Y) is evaluated at the observation's {it:actual}, observed
F,M values, which differ by group. This means the four groups can, and
routinely do, land in different, only partially overlapping regions of
the x-axis, and coloring by group makes that visible rather than mistakeable 
for something else. It also means two groups can genuinely overlap: 
if F's and M's own coefficients are close in magnitude, the two groups' 
predicted-Y ranges can overlap almost completely, and without the 
color-coding this can look like a single band with fewer groups than 
actually exist. The color-coded scatter points are what carries this 
information - the CI band itself is deliberately left pooled/uncolored.

{pstd}
{bf:Why ologit/oprobit graph can loop back on itself.} For the first category, 
G(u)=P(Y=1|x) is monotonically {it:decreasing} in the underlying index u; 
for the last category, G(u) is monotonically {it:increasing}. But for any interior 
category, G(u) is {it:hump-shaped}, not monotonic: as u sweeps from low to high, 
that category's probability rises from 0 to a peak and then falls back toward 0, 
since probability mass first flows into that category from the one below it 
and then out to the one above it. Since the graph's x-axis is predicted Y 
-- literally G(u) -- a single x-axis value can correspond to two different values 
of u for an interior category (one on the rising side of the hump, one on the falling 
side), and two observations with very different underlying indices (and hence 
very different Total/Structural/Secondary effects) can land at the same
x-axis position. The result is a graph that can trace out along one
path and then double back along a different one, forming a loop rather
than a single curve. This is a real, expected feature of interior
categories in any ordered logit/probit model, not a computational
error -- it does not occur for the first or last category, where G(u)
is monotonic throughout.{p_end}

{pstd}
{bf:Graph titles and the scale subtitle (logf/logm).} Whenever
{opt logf}/{opt logm} is specified, every graph's title changes in two
ways. First, the title explicitly shows "ln(F)" and/or "ln(M)", based on 
{opt logf}/{opt logm}. Second, a subtitle line names which scale the graph 
is showing ("F", "M", or "F,M") and matching what the summary table's 
"Rescaled" block shows. Neither line appears if {opt logf}/{opt logm} 
are never specified. This second subtitle combines independently with 
the {opt outcome()} cutpoint subtitle; an {cmd:ologit}/{cmd:oprobit} model 
with logged F or M can show all three title lines at once 
(main title, cutpoint, scale).{p_end}

{pstd}
{bf:APE display format.} Each graph marks the average effect (APE) with 
a red tick and red label on the y-axis together with red dashed 
lines for its CI. The APE's label format is derived from {opt yfmt()} 
with one more decimal place than {opt yfmt()} (default {cmd:%5.2f}, 
so the APE's label defaults to 3 decimals), remaining sensible whenever 
{opt yfmt()} is in force, including for families where Y is not a probability 
(e.g. a count model's {opt yfmt()} might reasonably have 0 decimals, in which 
case APE's label gets 1 decimal). The APE value on the graph is for quick visual 
reference only as its exact value is always available in the summary table.{p_end}

{pstd}
{bf:Miscellaneous:} {p_end}
{p 5 8 25}1) For {cmd:zinb} and {cmd:zip}, 
{bf: F and M are assumed to {bf:ONLY} enter the count equation}, not {cmd:inflate()} 
(the program checks this and refuses to proceed otherwise).{p_end}
{p 5 8 25}2) For {cmd:tobit}, if neither {cmd:ll()} nor {cmd:ul()} is found on 
the estimated model's command line the default {cmd:ll(0)} is assumed and a note 
is printed.{p_end}
{p 5 8 25}3) Dummy F/M are assumed coded 0/1 with 0 as the reference (base) level;
a custom base level is not auto-detected (use {opt fbname()}/{opt mbname()}/
{opt fmbname()} to override). The program auto-detects if a 0/1 dummy is entered 
into the interaction term via either factor-variable notation (e.g., {cmd:i.M}) 
or an explicit {cmd:c.} prefix (e.g., {cmd:c.M}, which fits the same as a 2-level 
variable but produces a different {cmd:e(b)} column name).{p_end}
{p 5 8 25}4) Control variables (Z) are reconstructed from {cmd:e(b)} column 
names by recognizing two prefix patterns per term: {cmd:c.varname} (continuous) 
and {cmd:N.varname} (factor-variable level N, e.g. {cmd:2.race}). N-way interactions 
among Z's - three-way, four-way, and beyond - reconstruct correctly regardless 
of degree, since every {cmd:#} in a column name is split and all resulting pieces
are multiplied together with no assumption about how many there are; multi-level 
factor variables and Stata's {cmd:##} full-factorial syntax are handled the same 
way. One potential gap: a term-piece that is neither {cmd:c.}-prefixed nor digit-prefixed 
(e.g., a time-series-operator prefix like {cmd:L.Z}) is not specifically parsed 
and is instead used as literal text. While still likely to be valid Stata syntax, this 
is not guaranteed; inspect {cmd:matrix list e(b)} if in doubt.{p_end}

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
For a binary (0/1) {it:M}, Net(0) = 0 and Net(1)
equals the Secondary interaction effect reported in the main table. ME_F(m) net of
the Structural shift is therefore ME_F(0) + Net(m).{p_end}

{pstd}
Each marginal effect is the APE or sample average of the observation-level 
values with {it:M} set to m for every observation and with {it:F} at its 
observed values; the APE's standard error is the delta-method standard error 
of that average, computed using the estimated {cmd:e(V)}. By default, all controls 
take their observed values; if {opt ctrlmeans} is specified, a second table reports 
values holding the controls at their sample means, the analogue of the usual 
marginal-effect plot in a linear model. The two will generally differ in a nonlinear model.{p_end}

{pstd}
{opt netgrid} reports marginal effect values as a grid in which {it:F} and {it:M} are set 
to chosen values (mean +/- k*SD). Net is still Full minus Structural, and is 0 at {it:M}=0, 
but is now evaluated at given levels of {it:F}. Since the 
values k*SD can fall outside the actual range of the data (and can be negative 
for a skewed, nonnegative {it:M}), the actual values used are printed with each 
row and column.{p_end}

{pstd}
{bf:logf and logm.} If {it:F} was entered as ln(F) ({opt logf}), the
marginal effect of {it:F} reported by {opt netme} and {opt netgrid} is
the effect per unit of the untransformed or {it:raw} units of F: the effect 
with respect to ln(F) divided by F = exp(ln(F)), applied observation by observation 
(a constant within each {opt netgrid} column). This is the same 1/F weighting used
for the rescaled Total, Structural and Secondary interaction effects. If 
{it:M} was entered as ln(M) ({opt logm}), the marginal effect of {it:F} 
itself needs no rescaling, but {it:M} stays on its transformed (model) scale: 
{opt netmvals()} values and the {opt netgrid} rows (mean + k*SD) are values of ln(M), 
the tables also show raw M = exp(ln(M)), and {opt netgrid} columns for a logged {it:F} 
are mean + k*SD of ln(F), with raw F shown. Net is 0 at ln(M)=0 
(that is, at M=1) and is measured on the ln(M) scale; it is {it:not} the Secondary effect 
integrated over raw M. With {opt netgraph}, the x-axis shows raw M (= exp(ln(M))) 
by default and the y-axis is the effect per unit of raw F; {opt graphscale(log)} puts 
the x-axis on the ln(M) scale instead.{p_end}

{pstd}
Note: ME_F0 uses b1 and b2 estimated in the full model with b3 set to 0; 
it is not the marginal effect from separately estimating a model without 
the interaction term (same as with the secondary interaction effect). If 
the resulting expression cannot be evaluated by {cmd: margins} (typically due 
to it exceeding Stata's expression-length limit, r(130)), the entry is instead computed by a numerical-gradient 
fallback (see {opt netnum}), a note is printed, and {cmd:r(netme_numgrad)}/{cmd:r(grid_numgrad)} 
is set to 1; an entry shows as missing (".") only if the fallback fails (highly unlikely).

{marker examples}{...}
{title:Examples}

{pstd}Logit, F and M both continuous{p_end}
{phang2}{cmd:. logit Y F M c.F#c.M Z1 Z2}{p_end}
{phang2}{cmd:. bowenfx F M}{p_end}

{pstd}Poisson, F continuous, M a 0/1 dummy{p_end}
{phang2}{cmd:. poisson Y F i.M c.F#i.M Z}{p_end}
{phang2}{cmd:. bowenfx F M, generate(fx2)}{p_end}

{pstd}Ordered logit, requesting the effect on category 3{p_end}
{phang2}{cmd:. ologit Yord c.F i.M c.F#i.M Z}{p_end}
{phang2}{cmd:. bowenfx F M, outcome(3)}{p_end}

{pstd}Tobit with a lower limit at 0, conditional expectation, saving output (the only way to retain results){p_end}
{phang2}{cmd:. tobit Y F M c.F#c.M Z, ll(0)}{p_end}
{phang2}{cmd:. bowenfx F M, conditional savedata("fx_results", replace) savegraph("./graphs/", replace)}{p_end}

{pstd}Also report the effect at the sample means (Bowen 2012 Appendix-A style){p_end}
{phang2}{cmd:. logit Y F M c.F#c.M Z1 Z2}{p_end}
{phang2}{cmd:. bowenfx F M, atmeans}{p_end}

{pstd}Report both the at-means and ctrlmeans versions alongside the
default average effect, to compare all three{p_end}
{phang2}{cmd:. logit Y F M c.F#c.M Z1 Z2}{p_end}
{phang2}{cmd:. bowenfx F M, atmeans ctrlmeans}{p_end}

{pstd}F was entered as ln(F) in the fitted model (M untransformed) --
report the average effect and atmeans both on this program's own
(ln(F)) scale and rescaled to F's own natural-units scale, with graphs
defaulting to the rescaled (raw) scale{p_end}
{phang2}{cmd:. gen double lnF = ln(F)}{p_end}
{phang2}{cmd:. logit Y lnF M c.lnF#c.M Z1 Z2}{p_end}
{phang2}{cmd:. bowenfx lnF M, logf atmeans}{p_end}

{pstd}Some observations were dropped from the estimation sample for
missing values -- save the effects with your own {cmd:id} variable
included, so they can be merged back with your original dataset{p_end}
{phang2}{cmd:. logit Y F M c.F#c.M Z1 Z2}{p_end}
{phang2}{cmd:. bowenfx F M, savedata(effects.dta, replace) idvar(id)}{p_end}
{phang2}{cmd:. merge 1:1 id using effects.dta}{p_end}

{pstd}Case 4 (F and M both dummy), overriding the Secondary graph's
x-axis to use the constrained (b3=0) predicted Y explicitly (Total
stays full-model, Structural stays constrained regardless){p_end}
{phang2}{cmd:. logit Y i.F i.M i.F#i.M Z}{p_end}
{phang2}{cmd:. bowenfx F M, secxaxis(constrained)}{p_end}

{pstd}Negative binomial with a large-count outcome, overriding the
graphs' default probability-scale number formats{p_end}
{phang2}{cmd:. nbreg Y F M c.F#c.M Z}{p_end}
{phang2}{cmd:. bowenfx F M, xfmt(%9.0fc) yfmt(%6.2f)}{p_end}

{pstd}Supplying the coefficient names directly, if auto-detection
fails or you already know the exact {cmd:e(b)} column names{p_end}
{phang2}{cmd:. logit Y F M c.F#c.M Z}{p_end}
{phang2}{cmd:. matrix list e(b)}{p_end}
{phang2}{cmd:. bowenfx F M, fbname(F) mbname(M) fmbname(c.F#c.M)}{p_end}

{pstd}Marginal effect of F across values of a continuous M, with the
Structural component netted out, graphed over a fine grid{p_end}
{phang2}{cmd:. logit Y F M c.F#c.M Z1 Z2}{p_end}
{phang2}{cmd:. bowenfx F M, netme netmvals(0(1)5) netgraph}{p_end}
{phang2}{cmd:. matrix list r(netme)}{p_end}

{pstd}Grid of the full, structural and Net marginal effects of F: rows
are M at its mean and +/- 0.5, 1 and 1.5 SD, columns are F at its mean
and +/- 0.5, 1 and 1.5 SD{p_end}
{phang2}{cmd:. bowenfx F M, netgrid}{p_end}
{phang2}{cmd:. matrix list r(grid_net)}{p_end}

{pstd}Print only the Net effect in the grid, and only the full and Net
rows in the {opt netme} table{p_end}
{phang2}{cmd:. bowenfx F M, netgrid netshow(net)}{p_end}
{phang2}{cmd:. bowenfx F M, netme netshow(full net)}{p_end}

{pstd}A coarser 3 x 3 grid (mean and mean +/- 1 SD), with the controls also at
their means{p_end}
{phang2}{cmd:. bowenfx F M, netgrid netsd(1) ctrlmeans}{p_end}

{pstd}Graph the net marginal effect over M for the average effect and, as
a second separate graph, with the controls at their sample means (no extra
tables){p_end}
{phang2}{cmd:. bowenfx F M, netme netgraph(both)}{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:bowenfx} stores the following in {cmd:r()}, accessible after {cmd:bowenfx} runs but before another Stata program runs:

{synoptset 32 tabbed}{...}
{p2col 5 28 28 2: {ul:Scalars}}{p_end}
{synopt:{cmd:r(ape_total)}}average partial effect, total effect{p_end}
{synopt:{cmd:r(se_total)}}standard error of {cmd:r(ape_total)}{p_end}
{synopt:{cmd:r(z_total)}}z statistic{p_end}
{synopt:{cmd:r(p_total)}}p-value{p_end}
{synopt:{cmd:r(ape_lb_total)}/{cmd:r(ape_ub_total)}}confidence interval
bounds{p_end}
{synopt:{cmd:r(ape_structural)}}average partial effect, structural
effect{p_end}
{synopt:{cmd:r(se_structural)}}standard error of
{cmd:r(ape_structural)}{p_end}
{synopt:{cmd:r(z_structural)}/{cmd:r(p_structural)}}structural effect diagnostics{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_structural)}}" "{p_end}
{synopt:{cmd:r(ape_secondary)}}average partial effect, secondary effect{p_end}
{synopt:{cmd:r(se_secondary)}}standard error of {cmd:r(ape_secondary)}{p_end}
{synopt:{cmd:r(z_secondary)}/{cmd:r(p_secondary)}}secondary effect diagnostics{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_secondary)}}" "{p_end}
{synopt:{cmd:r(atmeans_total)}}(if {opt atmeans}) total effect at the sample means{p_end}
{synopt:{cmd:r(atmeans_se_total)}}standard error of {cmd:r(atmeans_total)}{p_end}
{synopt:{cmd:r(atmeans_z_total)}}diagnostics for at-means total effect{p_end}
{synopt:{space 2}/{cmd:r(atmeans_p_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_lb_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_ub_total)}}" "{p_end}
{synopt:{cmd:r(atmeans_structural)}}(if {opt atmeans}) structural effect at the sample means{p_end}
{synopt:{cmd:r(atmeans_se_structural)}}standard error of {cmd:r(atmeans_structural)}{p_end}
{synopt:{cmd:r(atmeans_z_structural)}}diagnostics for at-means structural effect{p_end}
{synopt:{space 2}/{cmd:r(atmeans_p_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_lb_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_ub_structural)}}" "{p_end}
{synopt:{cmd:r(atmeans_secondary)}}(if {opt atmeans})secondary effect at the sample means{p_end}
{synopt:{cmd:r(atmeans_se_secondary)}}standard error of {cmd:r(atmeans_secondary)}{p_end}
{synopt:{cmd:r(atmeans_z_secondary)}}diagnostics for at-means secondary effect{p_end}
{synopt:{space 2}/{cmd:r(atmeans_p_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_lb_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(atmeans_ub_secondary)}}" "{p_end}
{synopt:{cmd:r(ape_total_raw)}}(if {opt logf}/{opt logm}) total effect
rescaled to F's/M's own natural-units scale{p_end}
{synopt:{cmd:r(se_total_raw)}}standard error of {cmd:r(ape_total_raw)}{p_end}
{synopt:{cmd:r(z_total_raw)}}diagnostics for rescaled total effect{p_end}
{synopt:{space 2}/{cmd:r(p_total_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_total_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_total_raw)}}" "{p_end}
{synopt:{cmd:r(ape_structural_raw)}}(if {opt logf}/{opt logm}) structural effect rescaled to F's/M's own natural-units scale{p_end}
{synopt:{cmd:r(se_structural_raw)}}standard error of {cmd:r(ape_structural_raw)}{p_end}
{synopt:{cmd:r(z_structural_raw)}}diagnostics for rescaled structural effect{p_end}
{synopt:{space 2}/{cmd:r(p_structural_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_lb_structural_raw)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_ub_structural_raw)}}" "{p_end}
{synopt:{cmd:r(ape_secondary_raw)}}(if {opt logf}/{opt logm})
secondary effect rescaled to F's/M's own natural-units scale{p_end}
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
{synopt:{cmd:r(ape_cm_total)}}(if {opt ctrlmeans}) total effect with F and M at their actual values, controls at their means{p_end}
{synopt:{cmd:r(se_cm_total)}}standard error of {cmd:r(ape_cm_total)}{p_end}
{synopt:{cmd:r(z_cm_total)}}diagnostics for the ctrlmeans total effect{p_end}
{synopt:{space 2}/{cmd:r(p_cm_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_lb_total)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_ub_total)}}" "{p_end}
{synopt:{cmd:r(ape_cm_structural)}}(if {opt ctrlmeans}) structural
effect with F and M at their real values, controls at their means{p_end}
{synopt:{cmd:r(se_cm_structural)}}standard error of {cmd:r(ape_cm_structural)}{p_end}
{synopt:{cmd:r(z_cm_structural)}}diagnostics for ctrlmeans structural effect{p_end}
{synopt:{space 2}/{cmd:r(p_cm_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_lb_structural)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_ub_structural)}}" "{p_end}
{synopt:{cmd:r(ape_cm_secondary)}}(if {opt ctrlmeans}) secondary effect with F and M at their real values, controls at their means{p_end}
{synopt:{cmd:r(se_cm_secondary)}}standard error of {cmd:r(ape_cm_secondary)}{p_end}
{synopt:{cmd:r(z_cm_secondary)}}diagnostics for ctrlmeans secondary effect{p_end}
{synopt:{space 2}/{cmd:r(p_cm_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_lb_secondary)}}" "{p_end}
{synopt:{space 2}/{cmd:r(ape_cm_ub_secondary)}}" "{p_end}
{synopt:{cmd:r(secondary_avg_unavailable)}}always 0; retained for backward compatibility{p_end}
{synopt:{cmd:r(secondary_avg_numgrad)}}=1 if Secondary's average-effect SE was obtained via the numerical-gradient route rather than Stata's own {cmd:predictnl}/{cmd:margins}, 0 otherwise{p_end}
{synopt:{cmd:r(total_numgrad)}}=1 if Total's/Structural's SE (both average-effect and per-observation) obtained via numerical-gradient route rather than Stata's {cmd:predictnl}/{cmd:margins}, 0 otherwise - expected to be rare{p_end}
{synopt:{space 2}/{cmd:r(structural_numgrad)}}" "{p_end}
{synopt:{cmd:r(secondary_cm_unavailable)}}always 0; retained for backward compatibility{p_end}
{synopt:{cmd:r(secondary_cm_numgrad)}}=1 if ctrlmeans's Secondary SE was obtained via the numerical-gradient route, 0 otherwise{p_end}
{synopt:{cmd:r(atmeans_shown)}}=1 if the At-means block was computed and displayed (i.e., {opt atmeans} was requested), 0 otherwise{p_end}
{synopt:{cmd:r(ctrlmeans_shown)}}=1 if the Ctrlmeans block was computed and displayed (i.e. {opt ctrlmeans} was requested), 0 otherwise{p_end}
{synopt:{cmd:r(secxaxis_constrained)}}=1 if Secondary's graph x-axis uses the constrained (b3=0) predicted Y, 0 if uses the full-model predicted Y. Available regardless of {opt nograph} since {opt secxaxis()} only specifies which variable is plotted{p_end}
{synopt:{cmd:r(forced_fallback)}}always 0, retained for backward compatibility{p_end}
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
{synopt:{cmd:r(netme_numgrad)}}(if {opt netme}) =1 if any entry used the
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
In addition, 14 working variables are used internally during the
computation (see {opt generate()} above): {cmd:<stub>_total},
{cmd:<stub>_total_se}, {cmd:<stub>_total_lb}, {cmd:<stub>_total_ub},
the same four suffixes for {cmd:_structural} and {cmd:_secondary}, and
{cmd:<stub>_yhat}/{cmd:<stub>_yhat0} (predicted Y, full model and
b3=0). {bf:None persist in your dataset} once the {cmd:bowenfx} finishes 
- use {opt savedata()} to write them to a .dta file. Unless {opt nograph} 
is specified, four named graphs ({cmd:<stub>_total_gr}, {cmd:<stub>_structural_gr}, 
{cmd:<stub>_secondary_gr}, and {cmd:<stub>_all_gr}) are created and remain in memory 
after the command finishes; they are not part of the numerical results.{p_end}

{marker references}{...}
{title:References}

{phang}
Ai, C., and E. C. Norton. 2003. "Interaction terms in logit and probit
models." {it:Economics Letters} 80(1):123-129.{p_end}

{phang}
Bowen, HP. 2012. "Testing moderating hypotheses in limited dependent
variable and other nonlinear models: Secondary versus total interactions."
{it:Journal of Management}, 38(2):860-889.{p_end}

{phang}
McDonald, J. F., and R. A. Moffitt. 1980. "The uses of Tobit analysis." 
{it:Review of Economics and Statistics} 62(2):318-321{p_end}

{phang}
Mundlak, Y. 1978. "On the Pooling of Time Series and Cross Section Data." 
{it:Econometrica} 46 (1):69–85.{p_end}
 
{marker author}{...}
{title:Author}

{pstd}
{cmd:Harry P. Bowen}, Queens University of Charlotte, bowenh@queens.edu{p_end}
