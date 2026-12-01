{smcl}
{* *! version 2.0.1  29nov2026}{...}
{viewerjumpto "Syntax" "margeffx##syntax"}{...}
{viewerjumpto "Description" "margeffx##description"}{...}
{viewerjumpto "What margeffx adds" "margeffx##added"}{...}
{viewerjumpto "Options" "margeffx##options"}{...}
{viewerjumpto "Engines" "margeffx##engines"}{...}
{viewerjumpto "Supported models" "margeffx##models"}{...}
{viewerjumpto "After cspmed" "margeffx##cspmed"}{...}
{viewerjumpto "Remarks" "margeffx##remarks"}{...}
{viewerjumpto "Examples" "margeffx##examples"}{...}
{viewerjumpto "Stored results" "margeffx##results"}{...}
{title:Title}

{phang}
{bf:margeffx} {hline 2} Marginal effects after categorical and limited dependent
variable models (margeff-compatible, for Stata 11 to 19 and later)


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:margeffx} [{cmd:compute}] {ifin} [{cmd:,} {it:options}]

{p 8 16 2}
{cmd:margeffx} {cmd:replay} [{cmd:,} {opt l:evel(#)}]

{p 8 16 2}
{cmd:margeffx} {cmd:selftest} [{cmd:,} {opt tol:erance(#)}]

{synoptset 32 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Options of the original margeff}
{synopt:{opt at(atlist)}}effects at {cmd:mean}, {cmd:median}, {cmd:zero} and/or
{it:varname}{cmd:=}{it:#}; default is average marginal effects{p_end}
{synopt:{opt count}}unit discrete change (x to x+1) for count covariates{p_end}
{synopt:{opt nodis:crete}}treat 0/1 dummies as continuous{p_end}
{synopt:{opt dum:mies(varlist1 [\ varlist2 ...])}}sets of dummies coding one
categorical variable{p_end}
{synopt:{opt eform}}effects on exp(xb); same as {cmd:link(log)}{p_end}
{synopt:{opt link(name)}}effects on F(xb): {cmd:log}, {cmd:logit}, {cmd:probit},
{cmd:cloglog} or {cmd:identity}{p_end}
{synopt:{opt mod:el(cmd)}}treat the last estimates as if fitted by {it:cmd}{p_end}
{synopt:{opt nooff:set}}ignore the offset{p_end}
{synopt:{opt out:come(numlist)}}outcomes to report; 1 = lowest category
(after {cmd:biprobit}: 1=p00 2=p01 3=p10 4=p11){p_end}
{synopt:{opt per:cent}}multiply effects by 100{p_end}
{synopt:{opt replace}}post the effects as estimation results (synonym: {opt post}){p_end}

{syntab:What and where}
{synopt:{opt meth:od(ame|mem|median|zero|mer)}}where effects are evaluated{p_end}
{synopt:{opt elas:ticity(eyex|dyex|eydx)}}elasticities for continuous covariates{p_end}
{synopt:{opt pred:ict(string)}}prediction to use (e.g. {cmd:pr(0)}, {cmd:cm}, {cmd:mu}){p_end}
{synopt:{opt var:s(varlist)}}report effects only for these covariates{p_end}
{synopt:{opt med:iator(varname)}}after {cmd:cspmed}: effects on that mediator equation{p_end}
{synopt:{opt int:eff(var1 var2)}}interaction effect (Ai-Norton cross-partial or double
difference){p_end}
{synopt:{opt dsub:pop}}old margeff averaging for {opt dummies()}{p_end}
{synopt:{opt sum:check}}adding-up check of effects across outcomes{p_end}

{syntab:Subgroups}
{synopt:{opt by(varname)}}effects within each group, with Wald tests of equality
(synonym: {opt over()}){p_end}
{synopt:{opt sdiff}}second differences: each group minus the first group{p_end}

{syntab:Inference}
{synopt:{opt boot:strap}}bootstrap standard errors (model re-fitted in each
replication){p_end}
{synopt:{opt rep:s(#)}}replications; default {cmd:reps(200)}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt bcl:uster(varname)}}resampling clusters; default {cmd:e(clustvar)}{p_end}
{synopt:{opt bstr:ata(varname)}}resampling strata{p_end}
{synopt:{opt nodots}}suppress replication dots{p_end}
{synopt:{opt l:evel(#)}}confidence level; default {cmd:level(95)}{p_end}

{syntab:Engine}
{synopt:{opt eng:ine(auto|margins|internal)}}computation engine; default {cmd:auto}{p_end}
{synopt:{opt force}}passed to {helpb margins}{p_end}

{syntab:Output}
{synopt:{opt gen:erate(stub)}}save observation-level effects as new variables{p_end}
{synopt:{opt st:ore(name)}}store the effects with {helpb estimates store}{p_end}
{synopt:{opt sav:ing(filename [, replace])}}export to .csv, .xlsx, .xls, .dta or .tex{p_end}
{synopt:{opt graph}}plot effects with confidence intervals{p_end}
{synopt:{opt gopt:s(string)}}extra {helpb twoway} options for {opt graph}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:margeffx} computes average marginal effects (AME), marginal effects at means
(MEM) or at representative values (MER), with standard errors, after binary,
ordered, multinomial, bivariate, count-data and other models. Continuous covariates
receive partial derivatives; 0/1 dummies the discrete change from 0 to 1; factor
variables the discrete change from their base level; count covariates optionally the
change from x to x+1.

{pstd}
For ordered and multinomial models the effects on the probability of every category
are reported in one table, one equation per category, with the full covariance
matrix across categories, so cross-category tests are valid. Results can be posted
({opt replace}) or stored ({opt store()}) for {helpb test}, {helpb lincom},
{helpb nlcom}, {helpb estimates table}, {cmd:esttab} or {cmd:outreg2}.

{pstd}
The syntax follows {cmd:margeff} (Bartus 2005), so old do-files run after renaming
the command.


{marker added}{...}
{title:What margeffx adds to margins}

{pstd}
{cmd:margeffx} is not a replacement for {helpb margins}: whenever {cmd:margins}
supports a model, {cmd:margeffx} uses it as its computational engine, and its
results agree with {cmd:margins} (see {cmd:margeffx selftest}). Its contribution lies
in results that {cmd:margins} cannot produce, and in results that {cmd:margins} can
produce only through several commands and additional programming.

{p 4 4 2}
{bf:1. Results that margins cannot produce}

{p2colset 5 34 36 2}{...}
{p2col:Situation}What {cmd:margeffx} does{p_end}
{p2line}
{p2col:{helpb mi estimate} with any official estimator ({cmd:logit}, {cmd:probit}, {cmd:ologit}, {cmd:oprobit}, {cmd:mlogit}, {cmd:poisson}, {cmd:nbreg}, ...)}{cmd:margins}
cannot be used after {cmd:mi estimate}. {cmd:margeffx} detects
{cmd:mi estimate} results, refits the model in each imputed dataset, computes the
effects and their delta-method covariance matrix in each, and combines them by
Rubin's rules, with degrees of freedom stored in {cmd:e(df_mi)}. (The
community-contributed {cmd:mimrgns}, Klein 2014, is an alternative for
{cmd:margins} itself.){p_end}
{p2col:Estimators that {cmd:margins} refuses but that have a {cmd:predict} program}The
internal engine needs only {cmd:predict} and {cmd:e(b)}, so it computes effects and
delta-method standard errors after, for example, the community-contributed
{cmd:cspmed} (version 1.2.2 or later), for the outcome equation and, with
{opt mediator()}, for each mediator equation. Other commands are added with one line
in {cmd:margeffx_models_user.txt}.{p_end}
{p2col:Observation-level effects}{cmd:margins} reports averages only;
{opt generate()} saves each observation's effect as a new variable and summarizes its
distribution.{p_end}
{p2line}
{p2colreset}{...}

{p 4 4 2}
{bf:2. Results that margins can produce only with several commands}

{p2colset 5 34 36 2}{...}
{p2col:Result}With {cmd:margeffx}{p_end}
{p2line}
{p2col:Effects on every category of an ordered or multinomial outcome}One command,
one table with one equation per category, the joint covariance matrix across
categories, and the adding-up check {opt sumcheck}.{p_end}
{p2col:Discrete changes for 0/1 variables not entered as factor variables}Detected
automatically, as in {cmd:margeff}; sets of dummies through {opt dummies()}.{p_end}
{p2col:Interaction effects in nonlinear models}{opt inteff()}: the average
cross-partial derivative (Ai and Norton 2003) for two continuous covariates, or the
double difference for two dummies, with standard errors.{p_end}
{p2col:Subgroup comparisons}{opt by()}: effects within each group, a Wald test of
equality across groups for every effect, and second differences ({opt sdiff};
Mize 2019).{p_end}
{p2col:Bootstrap standard errors of the effects}{opt bootstrap}: the original model
is refitted in each replication (also the full {cmd:cspmed} mediation model), with
cluster and strata resampling.{p_end}
{p2col:Posting and reporting}{opt replace} and {opt store()} post all effects for
{helpb test}, {helpb lincom}, {helpb nlcom} and table commands; {opt saving()} exports
to Excel, CSV, Stata and LaTeX files; {opt graph} plots the effects.{p_end}
{p2col:Old do-files}The syntax of {cmd:margeff}, which no longer works reliably in
Stata 15 and later, is kept.{p_end}
{p2line}
{p2colreset}{...}


{marker options}{...}
{title:Options}

{phang}
{opt at(atlist)}: {it:atlist} is {cmd:mean}|{cmd:median}|{cmd:zero} optionally
followed by {it:varname}{cmd:=}{it:#} items, or only {it:varname}{cmd:=}{it:#} items,
which fixes those variables and averages over the rest. Commas are allowed.

{phang}
{opt dummies(varlist1 \ varlist2 ...)} declares dummies from one categorical
variable: each dummy's effect compares "this dummy 1, the others in the set 0" with
"all 0". Fitting the model with factor variables ({cmd:i.}{it:var}) is better and is
detected automatically.

{phang}
{opt inteff(var1 var2)} computes the average interaction effect of Ai and Norton
(2003). The interaction must be entered with factor-variable notation (e.g.
{cmd:c.age##i.female}), not as a hand-made product.

{phang}
{opt by(varname)} computes all effects separately within each group of
{it:varname} (averaging over the group's observations, or at the group's means with
{cmd:at(mean)}). Because every group's effects are functions of the same coefficient
vector, their joint covariance is available, and {cmd:margeffx} reports for every
effect a Wald test that it is equal in all groups. {opt sdiff} adds the second
differences (Mize 2019): the effect in each group minus the effect in the first
group, with standard errors.

{phang}
{opt bootstrap} re-runs the estimation command stored in {cmd:e(cmdline)} on
{opt reps()} bootstrap samples (resampling {opt bcluster()} within
{opt bstrata()}), recomputes all effects each time, and uses the variance of the
replications. Normal-based intervals are displayed; percentile intervals are stored
in {cmd:e(ci_percentile)}. The command that fitted the model must store
{cmd:e(cmdline)} (official commands and {cmd:cspmed} do).

{phang}
{opt generate(stub)} creates one variable per covariate (and per outcome) holding
each observation's effect, evaluated at the observed data, and prints their
distribution (mean, SD, percentiles, share positive). The mean of each variable is
the AME. Names are {it:stub}{cmd:_}{it:var} or {it:stub}{cmd:_}{it:outcome}{cmd:_}{it:var}.


{marker engines}{...}
{title:Engines}

{pstd}
{cmd:engine(margins)} uses Stata's {helpb margins}, run under the version of Stata
that called {cmd:margeffx}. {cmd:engine(internal)} uses only the model's
{cmd:predict} command: derivatives by central differences in the data, and the
Jacobian with respect to the coefficients by perturbing {cmd:e(b)} with
{cmd:ereturn repost}; it works for any estimation command that has a {cmd:predict}
program reading {cmd:e(b)}. With {cmd:engine(auto)}, the default, {cmd:margeffx}
uses the engine named in the model registry and switches to the internal engine
automatically if {cmd:margins} refuses the model. The internal engine keeps factor
variables at their observed values under {cmd:at(mean)}.

{pstd}
Newer {cmd:margins} features are used only when the running Stata has them, detected
at run time (e.g. {cmd:at(}{it:x}{cmd:=generate(}{it:x}{cmd:+1))} for count
changes); otherwise an equivalent calculation is used. Exports use a temporary frame
in Stata 16 and later.


{marker models}{...}
{title:Supported models and the model registry}

{pstd}
The file {cmd:margeffx_models.txt} lists, one line per command, the model group, the
prediction and the engine. To support a new command, create
{cmd:margeffx_models_user.txt} anywhere on the adopath with lines such as

{phang2}{cmd:fracreg   single   cm   margins}{p_end}
{phang2}{cmd:myprobit  binary   pr   internal}{p_end}

{pstd}
Groups are {cmd:binary}, {cmd:ordered}, {cmd:multinomial}, {cmd:count},
{cmd:biprobit}, {cmd:single} and {cmd:cspmed}. Commands not listed are handled as
{cmd:single} with their default prediction. Survey ({cmd:svy:}) estimates, weights,
factor variables and interactions are supported; time-series operators are not.


{marker cspmed}{...}
{title:After cspmed}

{pstd}
After {cmd:cspmed} with {cmd:estimator(logit|probit|ologit|oprobit|mlogit|mprobit|ols|iv)},
{cmd:margeffx} reports the marginal effect of the treatment, every mediator and every
control on the outcome: on Pr(y=1), or on the probability of each category of an
ordered or multinomial outcome (one equation per category). These are partial
effects of the outcome equation, holding the mediators at their observed values.
The causal effects (NDE, NIE, TE, PM) are those reported by {cmd:cspmed} itself in
{cmd:e(effects)}. With {opt mediator(m)}, the effects refer to the equation of
mediator {it:m} (Pr(m=1) for a binary mediator, E(m) otherwise).

{pstd}
This requires {cmd:cspmed} 1.2.2 or later, which installs the prediction program
{cmd:cspmed_p} and stores {cmd:e(predict)}. The internal engine is used, and
{cmd:bootstrap} re-runs the full {cmd:cspmed} command in each replication.


{marker remarks}{...}
{title:Remarks: why the original margeff fails in Stata 15 and later}

{pstd}
{cmd:margeff} (last revised 2009) builds predictions by reading {cmd:e(b)} itself.
Factor variables (Stata 11) put base, omitted and interaction columns into
{cmd:e(b)}, and Stata 15 moved ancillary parameters to {cmd:/} equations
({cmd:/cut1}, {cmd:/lnalpha}, {cmd:/athrho}). {cmd:margeffx} never rebuilds
predictions from {cmd:e(b)}: it calls each estimator's own prediction routines,
reads coefficient names with Stata's parser {cmd:_ms_parse_parts}, recognises
ancillary parameters under both namings, and falls back to its internal engine.
{cmd:margeffx selftest} checks the installation against {cmd:margins} on Stata's
own example datasets; run it after every Stata update.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. margeffx selftest}{p_end}

{pstd}Binary model{p_end}
{phang2}{cmd:. sysuse nlsw88, clear}{p_end}
{phang2}{cmd:. logit union age grade i.race married c.tenure##c.tenure}{p_end}
{phang2}{cmd:. margeffx}{p_end}
{phang2}{cmd:. margeffx, at(mean) percent}{p_end}
{phang2}{cmd:. margeffx, by(south) sdiff}{p_end}
{phang2}{cmd:. margeffx, generate(me)}{p_end}
{phang2}{cmd:. margeffx, bootstrap reps(500) seed(123)}{p_end}

{pstd}Ordered and multinomial models{p_end}
{phang2}{cmd:. sysuse auto, clear}{p_end}
{phang2}{cmd:. ologit rep78 mpg weight foreign}{p_end}
{phang2}{cmd:. margeffx, sumcheck graph}{p_end}
{phang2}{cmd:. margeffx, store(me_ologit) saving(me.xlsx, replace)}{p_end}

{pstd}Multiple imputation{p_end}
{phang2}{cmd:. mi estimate: logit y x1 x2 i.region}{p_end}
{phang2}{cmd:. margeffx}{p_end}

{pstd}After cspmed{p_end}
{phang2}{cmd:. cspmed y, treatment(d) mediators(m1 m2) controls(x1 x2) estimator(ologit)}{p_end}
{phang2}{cmd:. margeffx}{p_end}
{phang2}{cmd:. margeffx, mediator(m1)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
Without {opt replace}, the original estimation results are restored and the effects
are added to them as {cmd:e(mfx_b)} and {cmd:e(mfx_V)} (and {cmd:e(mfx_bi)},
{cmd:e(mfx_Vi)}, {cmd:e(mfx_bsum)} with {opt inteff()} and {opt sumcheck}). With
{opt replace} or {opt store()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(k_out)}}number of outcomes reported{p_end}
{synopt:{cmd:e(N_reps)}, {cmd:e(N_misreps)}}bootstrap replications used and failed{p_end}
{synopt:{cmd:e(M_mi)}}number of imputations{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:margeffx}{p_end}
{synopt:{cmd:e(cmd0)}, {cmd:e(model)}}estimation command{p_end}
{synopt:{cmd:e(engine)}}{cmd:margins} or {cmd:internal}{p_end}
{synopt:{cmd:e(vce)}}{cmd:delta}, {cmd:bootstrap} or {cmd:mi}{p_end}
{synopt:{cmd:e(by)}, {cmd:e(groups)}}subgroup variable and group equation names{p_end}
{synopt:{cmd:e(continuous)}, {cmd:e(dummies)}, {cmd:e(dsets)}, {cmd:e(factors)}, {cmd:e(counts)}}covariates by type of effect{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}, {cmd:e(V)}}effects and their covariance matrix{p_end}
{synopt:{cmd:e(ci_percentile)}}bootstrap percentile intervals{p_end}
{synopt:{cmd:e(df_mi)}}MI degrees of freedom per effect{p_end}
{synopt:{cmd:e(bytest)}}chi2, df and p of the equality tests across groups{p_end}
{synopt:{cmd:e(b_sdiff)}, {cmd:e(V_sdiff)}}second differences{p_end}
{synopt:{cmd:e(b_inteff)}, {cmd:e(V_inteff)}}interaction effects{p_end}
{synopt:{cmd:e(b_sum)}, {cmd:e(V_sum)}}sums over outcomes{p_end}

{pstd}
{cmd:margeffx selftest} returns {cmd:r(N_pass)} and {cmd:r(N_fail)}.


{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}

{pstd}
Please report problems with the log of {cmd:margeffx selftest}.


{title:References}

{phang}
Ai, C. and E. C. Norton. 2003. Interaction terms in logit and probit models.
{it:Economics Letters} 80: 123-129.

{phang}
Klein, D. 2014. mimrgns: Stata module to run margins after mi estimate.
Statistical Software Components S457795, Boston College Department of Economics.

{phang}
Bartus, T. 2005. Estimation of marginal effects using margeff.
{it:Stata Journal} 5: 309-329.

{phang}
Mize, T. D. 2019. Best practices for estimating, interpreting, and presenting
nonlinear interaction effects. {it:Sociological Science} 6: 81-117.

{phang}
Rubin, D. B. 1987. {it:Multiple Imputation for Nonresponse in Surveys}. New York:
Wiley.
