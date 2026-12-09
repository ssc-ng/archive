{smcl}
{* *! version 2.0.4  06dec2026}{...}
{viewerjumpto "Syntax" "orqueue##syntax"}{...}
{viewerjumpto "Description" "orqueue##description"}{...}
{viewerjumpto "Models" "orqueue##models"}{...}
{viewerjumpto "Options" "orqueue##options"}{...}
{viewerjumpto "Estimation from data" "orqueue##data"}{...}
{viewerjumpto "Staffing" "orqueue##staffing"}{...}
{viewerjumpto "Formulas" "orqueue##formulas"}{...}
{viewerjumpto "Examples" "orqueue##examples"}{...}
{viewerjumpto "Stored results" "orqueue##results"}{...}
{viewerjumpto "References" "orqueue##references"}{...}
{title:Title}

{phang}
{bf:orqueue} {hline 2} Queueing models with step-by-step calculations, estimation from transaction data, group comparisons, staffing targets and cost analysis


{marker syntax}{...}
{title:Syntax}

{pstd}Rates given directly

{p 8 17 2}
{cmd:orqueue}{cmd:,} {opt mod:el(name)} {opt lam:bda(#)} {opt mu(#)} [{it:options}]

{pstd}Rates estimated from data in memory

{p 8 17 2}
{cmd:orqueue} {ifin}{cmd:,} {opt mod:el(name)} {c -(}{opt arrival:time(varname)} | {opt inter:arrival(varname)} | {opt lam:bda(#)}{c )-}
{c -(}{opt service:time(varname)} | {opt mu(#)}{c )-} [{opt by(varlist)} {opt nserv:ers(varname)} {it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt ser:vers(numlist)}}number of servers; a list compares several values{p_end}
{synopt:{opt cap:acity(#)}}maximum number in the system K ({cmd:mm1k}, {cmd:mmsk}){p_end}
{synopt:{opt pop:ulation(#)}}size of the calling population N ({cmd:mm1n}, {cmd:mmsn}){p_end}
{synopt:{opt sd(#)}}standard deviation of service time ({cmd:mg1}){p_end}
{synopt:{opt cva(#)}}coefficient of variation of interarrival times ({cmd:ggs}){p_end}
{synopt:{opt cvs(#)}}coefficient of variation of service times ({cmd:ggs}){p_end}

{syntab:Data}
{synopt:{opt arrival:time(varname)}}arrival time stamps (numbers in the time unit, or %tc clock values){p_end}
{synopt:{opt inter:arrival(varname)}}times between arrivals{p_end}
{synopt:{opt service:time(varname)}}service durations{p_end}
{synopt:{opt by(varlist)}}analyse each group (branch, hospital, state, country) separately{p_end}
{synopt:{opt nserv:ers(varname)}}number of servers of each group, from the data{p_end}

{syntab:Staffing targets (find the smallest number of servers)}
{synopt:{opt maxwq(#)}}average time in queue at most #{p_end}
{synopt:{opt maxw(#)}}average time in system at most #{p_end}
{synopt:{opt maxlq(#)}}average queue length at most #{p_end}
{synopt:{opt maxpw:ait(#)}}probability of waiting at most #{p_end}
{synopt:{opt maxpb:lock(#)}}probability of being turned away at most # (loss systems){p_end}
{synopt:{opt minsl(#)}}service level P(Wq <= {opt sltime()}) at least #{p_end}
{synopt:{opt slt:ime(#)}}waiting-time threshold t for the service level P(Wq <= t){p_end}

{syntab:Costs and output}
{synopt:{opt cw(#)}}waiting cost per customer per unit of time{p_end}
{synopt:{opt cs(#)}}cost per server per unit of time{p_end}
{synopt:{opt waitq}}charge waiting cost on Lq instead of L{p_end}
{synopt:{opt time:unit(string)}}unit of time, for example {cmd:hour}; required wording for %tc data: second, minute, hour or day{p_end}
{synopt:{opt nmax(#)}}largest n in the table of P(n); default 10{p_end}
{synopt:{opt nost:eps}}suppress the step-by-step calculations{p_end}
{synopt:{opt sav:ing(filename[, replace])}}save the results (one observation per group or per number of servers){p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:orqueue} computes the steady-state performance of a queueing system: traffic intensity,
server utilization, P0, probability of waiting, probability of being turned away, effective
arrival rate, Lq, L, Wq, W, the service level, the distribution P(n) and the total cost. The
formulas are shown with the numbers substituted unless {opt nosteps} is given.

{pstd}
It can also estimate the rates from transaction records, test whether the exponential
assumptions hold, analyse every branch or region at once with {opt by()}, and find the number
of servers needed to meet service targets.


{marker models}{...}
{title:Models}

{synoptset 12}{...}
{synopt:{cmd:mm1}}M/M/1{p_end}
{synopt:{cmd:mms}}M/M/s (also {cmd:mmc}, {cmd:erlangc}){p_end}
{synopt:{cmd:mm1k}}M/M/1/K: limited waiting room{p_end}
{synopt:{cmd:mmsk}}M/M/s/K{p_end}
{synopt:{cmd:mmss}}M/M/s/s Erlang loss system (also {cmd:erlangb}): no waiting room, e.g. hospital beds, telephone lines{p_end}
{synopt:{cmd:mm1n}}M/M/1//N: finite calling population (machine repair){p_end}
{synopt:{cmd:mmsn}}M/M/s//N{p_end}
{synopt:{cmd:mg1}}M/G/1: general service time (Pollaczek-Khinchine){p_end}
{synopt:{cmd:md1}}M/D/1: constant service time{p_end}
{synopt:{cmd:mminf}}M/M/infinity: self-service, no waiting{p_end}
{synopt:{cmd:ggs}}G/G/s: general arrivals and service (Allen-Cunneen approximation; Kingman's formula when s = 1){p_end}


{marker options}{...}
{title:Options}

{phang}
{opt lambda()} and {opt mu()} are rates per unit of time. A mean interarrival time t gives
lambda = 1/t and a mean service time t gives mu = 1/t.

{phang}
{opt servers(numlist)} with several values, for example {cmd:servers(3/8)}, prints a comparison
table and the number of servers with the minimum total cost.

{phang}
{opt saving()} stores, for each group or number of servers: s, lambda, mu, rho, util, P0, Lq,
L, Wq, W, Pwait, lambda_eff, Pblock, SL, TC, the numbers of observations, coefficients of
variation and the exponential-fit statistics.


{marker data}{...}
{title:Estimation from data}

{pstd}
With {opt arrivaltime()} the arrival stamps are sorted within each group and differenced;
lambda is 1/(mean interarrival time). With {opt servicetime()}, mu is 1/(mean service time) and
the standard deviation and coefficient of variation are also computed. When the arrival stamps
are Stata clock values (%tc), {opt timeunit()} sets the unit (hour by default).

{pstd}
Exponential interarrival and service times are tested with the Kolmogorov-Smirnov statistic
for an exponential distribution with estimated mean, using Stephens' modification
(D - 0.2/n)(sqrt(n) + 0.26 + 0.5/sqrt(n)), with critical values 0.990 (10%), 1.094 (5%) and
1.308 (1%). When exponentiality is rejected the command suggests {cmd:mg1} or {cmd:ggs}, which
use the observed variability.


{marker staffing}{...}
{title:Staffing}

{pstd}
With one or more targets, {cmd:orqueue} increases the number of servers from the smallest
stable value until every target is met, prints the search table and reports the recommended
number with its full results. Combined with {opt by()}, it gives the recommended number of
servers for every branch or region.


{marker formulas}{...}
{title:Formulas}

{pstd}
M/M/s: P0 = [sum(n=0..s-1) r^n/n! + r^s/(s!(1 - rho))]^(-1), r = lambda/mu, rho = r/s;
Lq = P0 r^s rho/[s!(1 - rho)^2]; Wq = Lq/lambda; W = Wq + 1/mu; L = lambda W;
P(wait) = r^s P0/[s!(1 - rho)]; P(Wq <= t) = 1 - P(wait) exp[-(s mu - lambda)t].

{pstd}
Finite models (K or N) are solved as birth-death processes, with times from the effective
arrival rate and Little's law; their service level uses the arrival-point distribution and
Erlang waiting times. Erlang B: P(block) = (r^s/s!)/sum(n=0..s) r^n/n!.

{pstd}
M/G/1: Lq = (lambda^2 sigma^2 + rho^2)/[2(1 - rho)]. G/G/s: Wq = Wq(M/M/s) (ca^2 + cs^2)/2.


{marker examples}{...}
{title:Examples}

{pstd}Textbook models{p_end}
{phang2}{cmd:. orqueue, model(mm1) lambda(4) mu(6) timeunit(hour)}{p_end}
{phang2}{cmd:. orqueue, model(mms) lambda(10) mu(4) servers(3) sltime(0.1) timeunit(hour)}{p_end}
{phang2}{cmd:. orqueue, model(mms) lambda(10) mu(4) servers(3/6) cs(1500) cw(2000)}{p_end}
{phang2}{cmd:. orqueue, model(erlangb) lambda(12) mu(0.25) servers(55)}{p_end}

{pstd}How many tellers are needed so that 80% of customers wait at most 5 minutes?{p_end}
{phang2}{cmd:. orqueue, model(mms) lambda(60) mu(14) minsl(0.8) sltime(0.0833) timeunit(hour)}{p_end}

{pstd}Bank transaction log: one record per customer, by branch{p_end}
{phang2}{cmd:. use banklog, clear}{p_end}
{phang2}{cmd:. orqueue, model(mms) arrivaltime(arrived) servicetime(svc_hours) by(branch) nservers(tellers) timeunit(hour)}{p_end}
{phang2}{cmd:. orqueue, model(ggs) arrivaltime(arrived) servicetime(svc_hours) by(branch) maxwq(0.1) saving(staffing, replace)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}With one group and one number of servers:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(lambda)}, {cmd:r(mu)}, {cmd:r(s)}}rates and servers used{p_end}
{synopt:{cmd:r(rho)}, {cmd:r(util)}}traffic intensity and utilization{p_end}
{synopt:{cmd:r(P0)}, {cmd:r(Pwait)}, {cmd:r(Pblock)}}probabilities{p_end}
{synopt:{cmd:r(Lq)}, {cmd:r(L)}, {cmd:r(Wq)}, {cmd:r(W)}}queue lengths and times{p_end}
{synopt:{cmd:r(lambda_eff)}}effective arrival rate{p_end}
{synopt:{cmd:r(SL)}}service level (with {opt sltime()}){p_end}
{synopt:{cmd:r(cva)}, {cmd:r(cvs)}}coefficients of variation used{p_end}
{synopt:{cmd:r(TC)}}total cost{p_end}
{synopt:{cmd:r(s_recommended)}}servers needed for the targets{p_end}
{synopt:{cmd:r(stable)}}1 if a steady state exists{p_end}
{synopt:{cmd:r(groups)}}number of groups{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(Pn)}}P(0), ..., P(nmax){p_end}
{synopt:{cmd:r(table)}}comparison over several numbers of servers, and {cmd:r(best_s)}{p_end}
{synopt:{cmd:r(bygroup)}}one row per group (with {opt by()}){p_end}


{marker references}{...}
{title:References}

{phang}
Allen, A. O. 1990. {it:Probability, Statistics, and Queueing Theory with Computer Science Applications}. 2nd ed. San Diego: Academic Press.

{phang}
D'Agostino, R. B., and M. A. Stephens, eds. 1986. {it:Goodness-of-Fit Techniques}. New York: Marcel Dekker.

{phang}
Gross, D., J. F. Shortle, J. M. Thompson, and C. M. Harris. 2018. {it:Fundamentals of Queueing Theory}. 5th ed. Hoboken, NJ: Wiley.

{phang}
Hillier, F. S., and G. J. Lieberman. 2021. {it:Introduction to Operations Research}. 11th ed. New York: McGraw-Hill.


{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}


{title:Also see}

{psee}
{help orstata}, {help orsimplex}, {help ortransport}, {help orassign}
{p_end}
