{smcl}
{* *! version 1.6.0  20dec2026}{...}
{vieweralsosee "metan" "help metan"}{...}
{vieweralsosee "metan models" "help metan_model"}{...}
{viewerjumpto "Syntax" "gpm##syntax"}{...}
{viewerjumpto "Description" "gpm##description"}{...}
{viewerjumpto "Options" "gpm##options"}{...}
{viewerjumpto "Methods" "gpm##methods"}{...}
{viewerjumpto "Examples" "gpm##examples"}{...}
{viewerjumpto "Stored results" "gpm##results"}{...}
{viewerjumpto "Author" "gpm##author"}{...}
{viewerjumpto "References" "gpm##references"}{...}
{title:Title}

{phang}
{bf:gpm} {hline 2} Network meta-analysis by generalized pairwise modelling (GPM)


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:gpm} {it:varlist} {ifin}{cmd:,}
{opt a:ctive(varname)} {opt c:ontrol(varname)} {opt ref:erence(string)}
[{it:options}]

{pstd}
{it:varlist} is passed to {helpb metan} and may contain

{p2colset 9 30 32 2}{...}
{p2col:2 variables}{it:ES seES} (e.g. log odds ratio and its standard error){p_end}
{p2col:3 variables}{it:ES lci uci} (Normal-based, e.g. log scale, 95% limits){p_end}
{p2col:4 variables}{it:cases1 noncases1 cases2 noncases2} (binary data){p_end}
{p2col:6 variables}{it:n1 mean1 sd1 n2 mean2 sd2} (continuous data){p_end}
{p2colreset}{...}

{pstd}
where group 1 is the {cmd:active()} arm and group 2 the {cmd:control()} arm. Each
observation is one two-arm study (or a two-arm contrast of a trial).

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Required}
{synopt:{opt a:ctive(varname)}}treatment in arm 1 (string or numeric){p_end}
{synopt:{opt c:ontrol(varname)}}treatment in arm 2 (string or numeric){p_end}
{synopt:{opt ref:erence(string)}}common comparator (the MetaXL "control" node){p_end}

{syntab:Pairwise meta-analysis (passed to metan)}
{synopt:{opt mod:el(model_spec)}}model for the direct estimates, e.g. {cmd:ivhet},
{cmd:iv}, {cmd:dl}, {cmd:mh}, {cmd:peto}, {cmd:qe, qwt(}{it:varname}{cmd:)};
see {help metan_model}{p_end}
{synopt:{it:metan_options}}any other {helpb metan} option, e.g. {cmd:or}, {cmd:rr},
{cmd:rd}, {cmd:md}, {cmd:hedgesg}, {cmd:cohend}, {cmd:glassd}, {cmd:cc()}{p_end}

{syntab:Network}
{synopt:{opt metaxl}}identify duplicate indirect estimates by point estimate, as
MetaXL does; see {help gpm##duplicates:Duplicate indirect estimates}{p_end}

{syntab:Reporting}
{synopt:{opt st:udy(varname)}}study identifier; used to warn about multi-arm trials{p_end}
{synopt:{opt eform}}report exponentiated effects (automatic for OR, RR, HR, IRR){p_end}
{synopt:{opt lin:ear}}report on the analysis scale even for ratio measures{p_end}
{synopt:{opt l:evel(#)}}confidence level; default is {cmd:level(95)}{p_end}
{synopt:{opt notab:le}}suppress the results table{p_end}
{synopt:{opt nolfk}}do not compute the LFK index of the direct comparisons{p_end}
{synopt:{opt nogr:aph}}suppress the network forest plot{p_end}
{synopt:{opt netp:lot}}draw the network plot with {cmd:networkplot}{p_end}
{synopt:{opt fun:nel}}draw the comparison-adjusted funnel plot with {cmd:netfunnel}{p_end}
{synopt:{opt forest:opts(twoway_options)}}options for the network forest plot{p_end}
{synopt:{opt neto:pts(options)}}options passed to {cmd:networkplot}{p_end}
{synopt:{opt funnelo:pts(options)}}options passed to {cmd:netfunnel}{p_end}
{synopt:{cmd:{ul:sav}ing(}{it:filename}[{cmd:, replace}]{cmd:)}}save all estimates to a Stata dataset{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:gpm} performs network meta-analysis using the generalized pairwise
modelling framework of Doi and Barendregt (2018). It is a Stata port of the
{bf:MANetwork} function of the Excel add-in MetaXL (version 5.3) and reproduces its
results, with one deliberate correction to how duplicate indirect estimates are
identified (see {help gpm##duplicates:Duplicate indirect estimates}; option
{opt metaxl} restores MetaXL's rule).

{pstd}
GPM repeatedly applies adjusted indirect comparisons (Bucher et al. 1997) within
closed three-treatment loops that all share the {cmd:reference()} treatment. Every
treatment is then estimated against the reference by pooling its direct estimate
(if any) with all of its indirect estimates.

{pstd}
Analysis proceeds in two stages:

{phang2}1. Studies are grouped into direct comparisons (unordered treatment pairs),
and each comparison is meta-analysed with {helpb metan} using the model chosen in
{cmd:model()}.{p_end}
{phang2}2. The GPM algorithm builds indirect estimates from these pooled direct
estimates, then combines direct and indirect estimates for each treatment with the
inverse variance heterogeneity (IVhet) model. The IVhet combination is used
whatever {cmd:model()} is, as in MetaXL.{p_end}


{marker options}{...}
{title:Options}

{phang}
{opt active(varname)}, {opt control(varname)} identify the two treatments compared
by each observation. String variables, labelled numeric variables (the value
labels are used) and unlabelled numeric variables are allowed. Names are trimmed
of leading and trailing blanks. Spelling must be identical for the same treatment.

{phang}
{opt reference(string)} is the common comparator. All indirect and network
estimates are expressed as {it:treatment} vs {it:reference}.

{phang}
{opt model(model_spec)} is passed to {helpb metan} as {cmd:model(}{it:model_spec}{cmd:)}.
If omitted, {cmd:metan}'s default is used (Mantel-Haenszel for binary data,
common-effect inverse variance otherwise). To reproduce MetaXL analyses use
{cmd:model(ivhet)}, {cmd:model(iv)}, {cmd:model(dl)} (random effects),
{cmd:model(qe, qwt(}{it:varname}{cmd:))}, {cmd:model(mh)} or {cmd:model(peto)}.
If several models are given, the first is used.

{phang}
{it:metan_options}: all other options are passed to {cmd:metan}, e.g. the effect
measure ({cmd:or}, {cmd:rr}, {cmd:rd}, {cmd:md}, {cmd:hedgesg}...) and the continuity
correction. Options {cmd:proportion}, {cmd:by()}, {cmd:cumulative},
{cmd:influence} and {cmd:leaveoneout} are not allowed.

{phang}
{opt metaxl} identifies duplicate indirect estimates by their point estimate, as
MetaXL 5.3 does, instead of by the source estimates they are built from (the
default). Use it only to reproduce MetaXL output exactly; see
{help gpm##duplicates:Duplicate indirect estimates}. The two rules give the same
results unless two different indirect paths for the same treatment pair have
exactly the same point estimate; for all three MetaXL example networks they are
identical.

{phang}
{opt study(varname)} identifies studies. If a study contributes to more than one
comparison (a multi-arm trial), {cmd:gpm} displays a warning: like MetaXL, GPM
assumes independent pairwise comparisons, so only two arms of a multi-arm trial
should be used.

{phang}
{opt eform} and {opt linear} control the reporting scale. By default results are
exponentiated when {cmd:metan} reports a ratio measure (OR, RR, HR, IRR); use
{opt eform} with log-scale {it:ES seES} input. All computations are on the
analysis (log) scale.

{phang}
{opt netplot} draws the network plot using {cmd:networkplot} from the network
graphs package (Chaimani and Salanti 2015). Each study is one edge between its
two treatments, so by default nodes and edges are weighted by the number of
studies. Options for {cmd:networkplot} (e.g. {cmd:edgescale()},
{cmd:nodescale()}, {cmd:labels()}, {cmd:nodeweight()}) go in {opt netopts()}.
The graph is named {cmd:gpm_network}.

{phang}
{opt funnel} draws the comparison-adjusted funnel plot using {cmd:netfunnel}
(Chaimani et al. 2013). It uses the study-level effect sizes and standard errors
computed by {cmd:metan} (log scale for ratio measures), oriented like the direct
comparisons. Options for {cmd:netfunnel} (e.g. {cmd:bycomparison},
{cmd:noalphabetical}, {cmd:noci}) go in {opt funnelopts()}. Each study is
centred on the IVhet pooled effect of its comparison (the inverse-variance
weighted mean, which is {cmd:netfunnel}'s default), whatever {cmd:model()} is.
{cmd:netfunnel}'s {cmd:random} option is therefore not allowed. {cmd:gpm} draws
the pseudo 95% limits down to the largest standard error and sets y-axis labels
to match, unless {opt funnelopts()} contains {cmd:noci}, {cmd:addplot()} or
{cmd:ylabel()}. ({cmd:netfunnel} rounds the largest standard error to 0.1 and can
end the limits above the least precise studies.) Within each comparison, studies
are already oriented the same way by {cmd:gpm}. Across comparisons,
{cmd:netfunnel} orders the two treatments alphabetically by default; specify {cmd:funnelopts(noalphabetical)} to keep the direction of the
data instead. The graph is named {cmd:gpm_funnel}.

{pmore}
The network forest plot (suppressed by {opt nograph}) follows MetaXL's style:
treatments are ranked by effect size, each estimate is a filled circle with an
uncapped confidence interval, the treatment names are on the left and the
effect size and confidence interval are printed on the right. It is named {cmd:gpm_forest}.

{pmore}
The network plot's nodes are drawn in grey ({cmd:gs9}); use
{cmd:netopts(nodecolor())} to change this, e.g. {cmd:netopts(nodecolor(blue))}.
Funnel plot markers are drawn larger; giving {cmd:scatteroptions()} in
{opt funnelopts()} replaces this.

{pmore}
Text in all three graphs is enlarged by default (labels {cmd:large}, forest
plot title {cmd:vlarge}) so that it stays readable when the graphs are reduced
for publication. Your own {opt forestopts()}, {opt netopts()} and {opt funnelopts()}
settings override these defaults. For the funnel plot, giving {cmd:xtitle()},
{cmd:ytitle()}, {cmd:xlabel()} or {cmd:ylabel()} replaces gpm's version of
that option.

{pmore}
Both commands are run on a temporary copy of the study-level data, because they
change the data in memory, and your data are reloaded afterwards. {cmd:netfunnel}
is e-class and stores e(R). They require the network graphs package:
{stata "net install st0411, from(http://www.stata-journal.com/software/sj15-4)"}.

{phang}
{opt nolfk} skips the LFK index in the direct-estimates table (see
{help gpm##hetbias:Heterogeneity and asymmetry of direct estimates}).

{phang}
{cmd:saving(}{it:filename}[{cmd:, replace}]{cmd:)} saves a dataset with one row per direct,
indirect and network estimate: {cmd:section} (1 direct, 2 indirect, 3 network),
{cmd:id}, {cmd:label}, {cmd:active}, {cmd:control}, {cmd:eff} with {cmd:eff_lci}
and {cmd:eff_uci} (reporting scale), {cmd:es}, {cmd:se}, {cmd:lci} and {cmd:uci}
(analysis scale), {cmd:k}, {cmd:i2} and {cmd:lfk} (direct estimates), {cmd:Q},
{cmd:sources} and {cmd:extended}.


{marker methods}{...}
{title:Methods}

{pstd}
{bf:Orientation.} A direct comparison takes the direction of its first observation
in the data. Later studies of the same pair entered the other way round are
re-oriented automatically: the arms are swapped, or {it:ES} is negated and the
confidence limits swapped.

{pstd}
{bf:Direct estimates.} Each comparison is meta-analysed with {cmd:metan}, giving
an estimate {it:d} with standard error {it:s} on the analysis scale. Estimates are
numbered 1, 2, ... in order of first appearance in the data.

{pstd}
{bf:Indirect estimates.} Two estimates that share a common treatment B, one of
them involving the reference R, give the adjusted indirect estimate
d(A vs R) = d(A vs B) - d(R vs B), with standard error s = sqrt(s1^2 + s2^2). A
reversed copy of every direct estimate (d(B vs A) = -d(A vs B)) is also used, so
all directions are explored. As in MetaXL:

{phang2}o an indirect estimate is not added if one for the same treatments, built
from the same two source estimates, already exists (with option {opt metaxl}: one
with an identical point estimate; see below);{p_end}
{phang2}o the same source estimate is not used twice for indirect estimates of the
same treatment (MetaXL exempts the last direct estimate from this check, and
{cmd:gpm} does the same);{p_end}
{phang2}o if a treatment ("orphan") still has no estimate vs the reference,
indirect estimates are combined with direct estimates to give "extended indirect"
estimates. This is repeated until every orphan is estimated or no progress is
made. In the latter case {cmd:gpm} stops with "unattached nodes in dataset" and
lists the treatments that have no path to the reference. A frequent cause is a
treatment spelled in two different ways.{p_end}

{marker duplicates}{...}
{pstd}
{bf:Duplicate indirect estimates (difference from MetaXL).} The algorithm can reach
the same indirect estimate more than once, for example through the reversed copy
of a direct estimate, and such repeats must be counted only once. MetaXL 5.3
recognises a repeat by its value: a new indirect estimate is discarded if one for
the same treatment pair has an identical point estimate. This also discards
{it:different} indirect paths, based on independent studies, that happen to give
exactly the same point estimate (for example two paths that both give a log risk
ratio of 0.25). Only the path found first is then kept, so the network estimate,
its standard error and k depend on the order of the rows in the data. There is no
methodological reason for this, and by default {cmd:gpm} therefore recognises a
repeat by its source: an indirect estimate is discarded only if one for the same
treatment pair was built from the same two source estimates. Distinct paths are
always retained and the results do not depend on row order. Exact ties are rare
with unrounded data but can occur with rounded summary data, symmetric designs or
null effects. Option {opt metaxl} restores MetaXL's rule.

{pstd}
{bf:Network estimates.} For each treatment, all direct and indirect estimates vs
the reference are combined with the IVhet model (Doi et al. 2015): inverse
variance weights w = 1/s^2 give the pooled estimate, and its variance is
sum[(w/W)^2 (s^2 + tau^2)], where tau^2 is the DerSimonian-Laird estimate. A
single estimate is reported unchanged.

{pstd}
{bf:Consistency H.} The weighted average H over the network (Doi and
Barendregt 2018) is

{pmore}
H = sqrt( max[ max(1, N - 1), sum_j Q_j ] / (N - k + s) )

{pstd}
where Q_j is Cochran's Q for final (network) estimate j, k is the number of final
estimates, N is the total number of data points (direct and indirect estimates)
pooled across the final estimates, and s is the number of final estimates based on
a single data point. The minimum possible H is 1. H < 3 indicates minimal
inconsistency of treatment effects, 3 to 6 modest network inconsistency, and
H > 6 gross network inconsistency. This is the published formula, and it
reproduces the MetaXL User Guide value (H = 1.109 for the OralGlucoseNetwork
example). The MetaXL 5.3 source code applies the max to each final estimate
separately, which gives 1.095 for the same example.

{marker hetbias}{...}
{pstd}
{bf:Heterogeneity and asymmetry of direct estimates.} For each direct comparison
the table also reports I-squared (Higgins and Thompson 2002), as returned by
{cmd:metan} in {cmd:r(Isq)} (percent; shown for comparisons with 2 or more
studies), and the LFK index (Furuya-Kanamori et al. 2018), as returned by
{cmd:doiplot} in {cmd:r(lfk)} from the study effect sizes and standard errors on
the analysis scale (shown for comparisons with 5 or more studies). |LFK| < 1
indicates no asymmetry, 1 to 2 minor and > 2 major asymmetry of the Doi plot
(Furuya-Kanamori et al. 2025). The LFK index requires {cmd:doiplot} version 2.0 or
later ({stata ssc install doiplot}); if it is not installed the column is left
empty. Graphics are switched off while {cmd:doiplot} runs and its graph is
discarded; to view the Doi plot of a comparison, run {cmd:metan} and
{cmd:doiplot} on that comparison.

{pstd}
{bf:Ranking.} Treatments are ranked by point estimate in the network forest plot,
as in MetaXL (Doi and Barendregt 2018).


{marker examples}{...}
{title:Examples}

{pstd}
The example datasets are the three network examples supplied with MetaXL. Click
a command to run it; load the example data first (this replaces the data in
memory). The data are read from the SSC archive, so an internet connection is
needed. For local copies, type {cmd:ssc install gpm, all replace}, which copies
the datasets to the current working directory; then, for example,
{cmd:use gpm_glucose, clear}. The examples use the abbreviations
{cmd:a()}, {cmd:c()}, {cmd:ref()}, {cmd:netp}, {cmd:fun} and {cmd:funnelo()} for
{cmd:active()}, {cmd:control()}, {cmd:reference()}, {cmd:netplot}, {cmd:funnel}
and {cmd:funnelopts()}, and {cmd:bycomp} for {cmd:netfunnel}'s {cmd:bycomparison}.

{pstd}{bf:MetaXL OralGlucoseNetwork example} (Senn et al. 2013): HbA1c, weighted
mean difference, continuous data (n, mean, SD per arm), placebo as reference{p_end}
{phang2}{stata "use http://fmwww.bc.edu/repec/bocode/g/gpm_glucose.dta, clear"}{p_end}
{phang2}{stata "gpm n1 m1 sd1 n2 m2 sd2, a(active) c(control) ref(placebo) md model(ivhet) study(study)"}{p_end}

{pstd}With the network plot and the comparison-adjusted funnel plot (requires the
network graphs package){p_end}
{phang2}{stata "gpm n1 m1 sd1 n2 m2 sd2, a(active) c(control) ref(placebo) md model(ivhet) netplot funnel"}{p_end}

{pstd}{bf:MetaXL ThrombolyticsNetwork example} (Caldwell et al. 2005): mortality
after acute myocardial infarction, odds ratios, binary data (cases and non-cases
per arm), PTCA as reference{p_end}
{phang2}{stata "use http://fmwww.bc.edu/repec/bocode/g/gpm_thrombolytics.dta, clear"}{p_end}
{phang2}{stata "gpm cases1 noncases1 cases2 noncases2, a(active) c(control) ref(PTCA) or model(ivhet)"}{p_end}

{pstd}Random-effects (DerSimonian-Laird) direct estimates, with graphs; the funnel
plot is coloured by comparison{p_end}
{phang2}{stata "gpm cases1 noncases1 cases2 noncases2, a(active) c(control) ref(PTCA) or model(dl) netp fun funnelo(bycomp)"}{p_end}

{pstd}Variable {cmd:metaxl} marks the studies used in MetaXL's
ThrombolyticsNetwork.xls. Its t-PA vs PTCA input table covers only DeWood 1990,
leaving out Grines 1993 and Gibbons 1993 (OR for t-PA 1.73 rather than 1.79). To
reproduce MetaXL's stored results (option {opt metaxl} applies MetaXL's rule for
duplicate indirect estimates; here it makes no difference):{p_end}
{phang2}{stata "gpm cases1 noncases1 cases2 noncases2 if metaxl, a(active) c(control) ref(PTCA) or model(ivhet) metaxl"}{p_end}

{pstd}{bf:MetaXL IndirectAF example} (Hart et al. 1999): stroke in atrial
fibrillation, rate ratios. MetaXL's rate-ratio input (person-time and events) is
entered as pre-calculated log rate ratios ({cmd:lnrr}) and standard errors
({cmd:selnrr}, from 1/cases1 + 1/cases2), with aspirin as reference{p_end}
{phang2}{stata "use http://fmwww.bc.edu/repec/bocode/g/gpm_af.dta, clear"}{p_end}
{phang2}{stata "gpm lnrr selnrr, a(active) c(control) ref(Asp) model(ivhet) eform"}{p_end}

{pstd}Quality effects model for the direct estimates (requires a count of
implemented safeguards from a quality assessment tool, here called
{cmd:qi}){p_end}
{phang2}{cmd:. gpm cases1 noncases1 cases2 noncases2, a(active) c(control) ref(PTCA) or model(qe, qwt(qi))}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:gpm} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(H)}}network consistency H (weighted average over the network){p_end}
{synopt:{cmd:r(N_treat)}}number of treatments excluding the reference{p_end}
{synopt:{cmd:r(N_direct)}}number of direct comparisons{p_end}
{synopt:{cmd:r(N_indirect)}}number of indirect estimates (including extended){p_end}
{synopt:{cmd:r(N_extended)}}number of extended indirect estimates{p_end}
{synopt:{cmd:r(level)}}confidence level{p_end}
{synopt:{cmd:r(eform)}}1 if results are reported exponentiated{p_end}
{synopt:{cmd:r(metaxl)}}1 if option {opt metaxl} was specified{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(reference)}}reference treatment{p_end}
{synopt:{cmd:r(treatments)}}treatments, in the order of r(result){p_end}
{synopt:{cmd:r(measure)}}effect measure reported by metan{p_end}
{synopt:{cmd:r(model)}}pairwise model reported by metan{p_end}

{p2col 5 20 24 2: Matrices (analysis scale)}{p_end}
{synopt:{cmd:r(result)}}network estimates: es se lci uci k Q{p_end}
{synopt:{cmd:r(direct)}}direct estimates: es se lci uci k i2 lfk{p_end}
{synopt:{cmd:r(indirect)}}indirect estimates: id es se lci uci extended{p_end}


{marker author}{...}
{title:Author}

{pstd}
Suhail AR Doi{break}
Department of Population Medicine, College of Medicine, Qatar University, Doha, Qatar{break}
{browse "mailto:sardoi@gmx.net":sardoi@gmx.net}


{marker references}{...}
{title:References}

{phang}
Barendregt JJ, Doi SAR. MetaXL User Guide, version 5.3. EpiGear International.

{phang}
Bucher HC, Guyatt GH, Griffith LE, Walter SD. 1997. The results of direct and
indirect treatment comparisons in meta-analysis of randomized controlled trials.
{it:Journal of Clinical Epidemiology} 50: 683-691.

{phang}
Caldwell DM, Ades AE, Higgins JPT. 2005. Simultaneous comparison of multiple
treatments: combining direct and indirect evidence. {it:BMJ} 331: 897-900.

{phang}
Chaimani A, Higgins JPT, Mavridis D, Spyridonos P, Salanti G. 2013. Graphical
tools for network meta-analysis in STATA. {it:PLoS ONE} 8(10): e76654.

{phang}
Chaimani A, Salanti G. 2015. Visualizing assumptions and results in network
meta-analysis: the network graphs package. {it:Stata Journal} 15: 905-950.

{phang}
Doi SAR, Barendregt JJ. 2018. A generalized pairwise modelling framework for
network meta-analysis. {it:International Journal of Evidence-Based Healthcare}
16: 187-194. doi:10.1097/XEB.0000000000000140.

{phang}
Doi SAR, Barendregt JJ, Khan S, Thalib L, Williams GM. 2015. Advances in the
meta-analysis of heterogeneous clinical trials I: the inverse variance
heterogeneity model. {it:Contemporary Clinical Trials} 45: 130-138.

{phang}
Furuya-Kanamori L, Barendregt JJ, Doi SAR. 2018. A new improved graphical and
quantitative method for detecting bias in meta-analysis.
{it:International Journal of Evidence-Based Healthcare} 16: 195-203.

{phang}
Furuya-Kanamori L, Rousou X, Kostoulas P, Doi SAR. 2025. Examining and
interpreting Doi plot asymmetry in meta-analyses of randomized controlled trials.
{it:Journal of Evidence-Based Medicine} 18: e70063.

{phang}
Hart RG, Benavente O, McBride R, Pearce LA. 1999. Antithrombotic therapy to
prevent stroke in patients with atrial fibrillation: a meta-analysis.
{it:Annals of Internal Medicine} 131: 492-501.

{phang}
Higgins JPT, Thompson SG. 2002. Quantifying heterogeneity in a meta-analysis.
{it:Statistics in Medicine} 21: 1539-1558.

{phang}
Senn S, Gavini F, Magrez D, Scheen A. 2013. Issues in performing a network
meta-analysis. {it:Statistical Methods in Medical Research} 22: 169-189.


{title:Requires}

{pstd}
Stata 14 or later and {cmd:metan} version 4 or later ({stata ssc install metan}).
Options {opt netplot} and {opt funnel} also require {cmd:networkplot} and
{cmd:netfunnel} from the network graphs package (see above). The LFK index of
the direct comparisons requires {cmd:doiplot} version 2.0 or later
({stata ssc install doiplot}).
{p_end}
