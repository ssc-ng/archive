{smcl}
{* *! version 1.1.1  06dec2026}{...}
{vieweralsosee "invmodel" "help invmodel"}{...}
{vieweralsosee "[M-5] LinearProgram()" "help mf_linearprogram"}{...}
{title:Title}

{phang}
{bf:pertcpm} {hline 2} Project scheduling: Critical Path Method (CPM), PERT, Monte Carlo risk analysis,
time-cost trade-off (crashing), resource levelling and budget S-curves, for one project or thousands


{title:Syntax}

{p 8 16 2}
{cmd:pertcpm} {it:activityvar} {ifin}{cmd:,} {opt pred:ecessors(varname)}
{c -(}{opt d:uration(varname)} | {opt o:ptimistic(varname)} {opt most:likely(varname)} {opt p:essimistic(varname)}{c )-}
[{it:options}]

{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Network}
{synopt:{opt pred:ecessors(varname)}}immediate predecessors, separated by commas or spaces. A finish-to-start
lag (or lead, if negative) is written in parentheses, for example {cmd:A, B(2), C(-1)}. Empty, {cmd:-} or
{cmd:.} for start activities{p_end}
{synopt:{opt d:uration(varname)}}activity duration (CPM); the normal time when crashing{p_end}
{synopt:{opt o:ptimistic()}, {opt most:likely()}, {opt p:essimistic()}}PERT three-time estimates{p_end}

{syntab:Many projects (firms, ministries, states, countries)}
{synopt:{opt by(varname)}}schedule a separate project for each value of {it:varname}{p_end}
{synopt:{opt frame(name)}}frame for project-level results; default {cmd:pertcpm_results}{p_end}
{synopt:{opt saving(filename[, replace])}}also save the project-level results to disk{p_end}

{syntab:PERT risk analysis}
{synopt:{opt targ:et(# | varname)}}probability of completion by the target (a variable may give a different
target for each project){p_end}
{synopt:{opt prob:ability(#)}}duration met with probability {it:#}{p_end}
{synopt:{opt sim:ulate(#)}}Monte Carlo simulation with {it:#} replications{p_end}
{synopt:{opt simd:ist(name)}}{cmd:beta} (PERT-beta; default), {cmd:triangular} or {cmd:uniform}{p_end}
{synopt:{opt seed(#)}}random-number seed for reproducible simulations{p_end}

{syntab:Crashing (CPM)}
{synopt:{opt crasht:ime()}, {opt normalc:ost()}, {opt crashc:ost()}}crash time, normal cost and crash cost
variables{p_end}
{synopt:{opt dead:line(# | varname)}}minimum-cost plan to finish by the deadline{p_end}
{synopt:{opt trade:off}}full time-cost trade-off curve; {opt trades:tep(#)} sets its step{p_end}

{syntab:Resources, cost and calendar}
{synopt:{opt res:ource(varname)}}resource units used per period by each activity{p_end}
{synopt:{opt level}}level resources within float without delaying the project (Burgess heuristic){p_end}
{synopt:{opt cost(varname)}}budgeted cost of each activity, spread evenly over its duration{p_end}
{synopt:{opt per:iod(#)}}length of a period for resource and cost profiles; default 1{p_end}
{synopt:{opt start:date(date)}}calendar start date, for example {cmd:2027-01-04}{p_end}
{synopt:{opt work:days}}count durations in working days (Monday-Friday){p_end}

{syntab:Output}
{synopt:{opt gen:erate(stub)}}save activity-level results as {it:stub}{cmd:_*} variables; {opt replace} overwrites{p_end}
{synopt:{opt gantt}, {opt net:work}, {opt simg:raph}, {opt resg:raph}, {opt scurve}}Gantt chart, network diagram,
simulated duration histogram, resource histogram, budget S-curves{p_end}
{synopt:{opt notab:le}}suppress tables{p_end}
{synopt:{opt maxp:aths(#)}}maximum critical paths to list; default 20{p_end}
{synopt:{opt for:mat(%fmt)}}display format; default {cmd:%9.2f}{p_end}
{synopt:{it:graph}{opt opts()}}{help twoway_options} for each graph: {cmd:ganttopts()}, {cmd:netopts()},
{cmd:tradeopts()}, {cmd:simopts()}, {cmd:resopts()}, {cmd:scurveopts()}{p_end}
{synoptline}
{p 4 6 2}
Each observation is one activity; identifiers must be unique within a project and contain no spaces, commas,
semicolons or parentheses. Requires Stata 16 or newer.


{title:Description}

{pstd}
{cmd:pertcpm} schedules projects in activity-on-node form. It runs the forward and backward passes and
reports, for every activity, the earliest and latest start and finish times, total float and free float.
It identifies the critical activities and enumerates all critical paths. Finish-to-start lags and leads are
supported.

{pstd}
{bf:PERT.} Expected times are t = (a + 4m + b)/6 and variances ((b - a)/6)^2. Completion probabilities use the
normal approximation on the critical path with the largest variance. Because the classical approach ignores
near-critical paths, it is optimistic when paths merge. {opt simulate()} replaces it with a Monte Carlo
simulation of the whole network. That gives the full distribution of project duration, simulated completion
probabilities and percentiles, and each activity's {it:criticality index}: the share of replications in
which it is critical.

{pstd}
{bf:Crashing.} The minimum-cost time-cost trade-off is solved exactly as a linear program using Stata's
{help mf_linearprogram:LinearProgram()} class, so the answer stays optimal when several critical paths must be
shortened at once. {opt tradeoff} traces the whole curve, from the normal duration down to the all-crash
duration.

{pstd}
{bf:Resources and budgets.} {opt resource()} produces resource-loading profiles for the earliest-start and
latest-start schedules. {opt level} applies the Burgess-Killebrew levelling heuristic: activities are delayed
within their available float so that the sum of squared resource requirements falls, while precedence and
the project duration are kept. {opt cost()} produces the planned-value S-curves for the earliest- and
latest-start schedules, the budget envelope used in project evaluation and earned-value management.

{pstd}
{bf:Big data.} With {opt by()}, {cmd:pertcpm} schedules every project in the dataset in one pass. Examples are
all capital projects of a ministry, all sites of a firm, or comparable projects across states or countries.
Each project can have its own {opt target()} and {opt deadline()}, supplied as variables. Activity-level
results are stored with {opt generate()}. Project-level results (duration, critical activities, PERT and
simulated probabilities, crashing cost, resource peaks) are written to a frame. The algorithms are linear in
the size of the network, simulations are processed in memory-safe blocks, and results that would exceed
Stata's matrix limit ({cmd:c(max_matdim)}) are kept as variables only.


{title:Examples}

{pstd}See {cmd:pertcpm_examples.do}, which reproduces textbook problems with known answers.{p_end}

{phang2}{cmd:. pertcpm act, predecessors(pred) duration(dur) gantt network generate(s)}{p_end}
{phang2}{cmd:. pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) target(47) simulate(20000) seed(2027) simgraph}{p_end}
{phang2}{cmd:. pertcpm act, pred(pred) duration(dur) crashtime(dc) normalcost(nc) crashcost(cc) deadline(40) tradeoff}{p_end}
{phang2}{cmd:. pertcpm act, pred(pred) duration(dur) resource(workers) level cost(budget) resgraph scurve}{p_end}
{phang2}{cmd:. pertcpm act, pred(pred) duration(dur) startdate(2027-01-04) workdays generate(s)}{p_end}
{phang2}{cmd:. pertcpm act, pred(pred) optimistic(a) mostlikely(m) pessimistic(b) by(project) target(due) generate(s) saving(projects, replace)}{p_end}


{title:Stored results}

{pstd}Single project:{p_end}
{synoptset 24 tabbed}{...}
{synopt:{cmd:r(N)}, {cmd:r(duration)}}activities; project duration{p_end}
{synopt:{cmd:r(n_critical)}, {cmd:r(n_paths)}}critical activities; critical paths listed{p_end}
{synopt:{cmd:r(variance)}, {cmd:r(sd)}}PERT variance and standard deviation{p_end}
{synopt:{cmd:r(prob)}, {cmd:r(time_p)}}PERT completion probability; duration at {cmd:probability()}{p_end}
{synopt:{cmd:r(sim_mean)}, {cmd:r(sim_sd)}, {cmd:r(sim_p95)}}simulated mean, s.d. and 95th percentile{p_end}
{synopt:{cmd:r(sim_prob)}, {cmd:r(sim_time_p)}}simulated completion probability and duration{p_end}
{synopt:{cmd:r(duration_min)}, {cmd:r(normal_cost)}}all-crash duration; normal cost{p_end}
{synopt:{cmd:r(crash_cost)}, {cmd:r(total_cost)}, {cmd:r(duration_crashed)}}crashing results{p_end}
{synopt:{cmd:r(peak_es)}, {cmd:r(peak_ls)}, {cmd:r(peak_levelled)}}resource peaks{p_end}
{synopt:{cmd:r(budget)}}total budgeted cost{p_end}
{synopt:{cmd:r(method)}, {cmd:r(critical)}, {cmd:r(path}{it:k}{cmd:)}}method, critical activities, critical paths{p_end}
{synopt:{cmd:r(schedule)}, {cmd:r(tradeoff)}, {cmd:r(sim_quantiles)}, {cmd:r(resource_profile)}, {cmd:r(scurve)}}matrices{p_end}

{pstd}With {opt by()}: {cmd:r(N)}, {cmd:r(projects)}, {cmd:r(frame)} and {cmd:r(method)}. The frame holds one
row per project with {cmd:n_activities}, {cmd:duration}, {cmd:n_critical}, {cmd:n_paths} and, where
requested, {cmd:variance}, {cmd:sd}, {cmd:prob_target}, {cmd:time_p}, {cmd:sim_mean}, {cmd:sim_sd},
{cmd:sim_prob}, {cmd:sim_time_p}, {cmd:sim_p95}, {cmd:duration_min}, {cmd:normal_cost}, {cmd:crash_cost},
{cmd:total_cost}, {cmd:duration_crashed}, {cmd:peak_es}, {cmd:peak_levelled}, {cmd:target} and
{cmd:deadline}.

{pstd}Variables created by {opt generate(stub)}: {it:stub}{cmd:_es}, {cmd:_ef}, {cmd:_ls}, {cmd:_lf}, {cmd:_tf},
{cmd:_ff}, {cmd:_crit}, {cmd:_te}, {cmd:_var} and {cmd:_level}, plus {cmd:_crash} and {cmd:_newdur}
(deadline), {cmd:_ci} (simulation), {cmd:_lstart} (level), and {cmd:_esdate}, {cmd:_efdate} and
{cmd:_lfdate} (startdate).


{title:References}

{phang}Burgess, A. R., and J. B. Killebrew. 1962. Variation in activity level on a cyclical arrow diagram. {it:Journal of Industrial Engineering} 13: 76-83.{p_end}
{phang}Hillier, F. S., and G. J. Lieberman. 2021. {it:Introduction to Operations Research}. 11th ed. New York: McGraw-Hill.{p_end}
{phang}Kelley, J. E. 1961. Critical-path planning and scheduling: Mathematical basis. {it:Operations Research} 9: 296-320.{p_end}
{phang}Malcolm, D. G., J. H. Roseboom, C. E. Clark, and W. Fazar. 1959. Application of a technique for research and development program evaluation. {it:Operations Research} 7: 646-669.{p_end}
{phang}Van Slyke, R. M. 1963. Monte Carlo methods and the PERT problem. {it:Operations Research} 11: 839-860.{p_end}


{title:Author}

{pstd}Dr. Yusuf Toyin Yusuf{p_end}
{pstd}Department of Economics and Development Studies{p_end}
{pstd}Kwara State University, Malete, Nigeria{p_end}
{pstd}Email: {browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
{pstd}WhatsApp: +234 816 928 4335{p_end}
