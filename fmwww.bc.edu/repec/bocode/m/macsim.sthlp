{smcl}
{* *! version 1.5.0  13dec2026}{...}
{vieweralsosee "[TS] forecast" "help forecast"}{...}
{vieweralsosee "[DSGE] dsge" "help dsge"}{...}
{viewerjumpto "Syntax" "macsim##syntax"}{...}
{viewerjumpto "Description" "macsim##description"}{...}
{viewerjumpto "Model language" "macsim##language"}{...}
{viewerjumpto "Solution methods" "macsim##methods"}{...}
{viewerjumpto "Scenarios" "macsim##scenarios"}{...}
{viewerjumpto "Analysis" "macsim##analysis"}{...}
{viewerjumpto "Templates" "macsim##templates"}{...}
{viewerjumpto "Panels" "macsim##panel"}{...}
{viewerjumpto "Panel estimators" "macsim##xt"}{...}
{viewerjumpto "Examples" "macsim##examples"}{...}
{viewerjumpto "Authors" "macsim##authors"}{...}
{viewerjumpto "Stored results" "macsim##results"}{...}
{viewerjumpto "References" "macsim##references"}{...}
{title:Title}

{phang}
{bf:macsim} {hline 2} Macroeconometric model building, simulation and policy analysis


{marker syntax}{...}
{title:Syntax}

{pstd}{ul:Building a model}{p_end}

{p 8 16 2}{cmd:macsim create} [{it:name}]{p_end}
{p 8 16 2}{cmd:macsim eq} [{it:label}{cmd::}] {it:lhs} {cmd:=} {it:expression}{p_end}
{p 8 16 2}{cmd:macsim id} [{it:label}{cmd::}] {it:lhs} {cmd:=} {it:expression}{p_end}
{p 8 16 2}{cmd:macsim param} {it:name} {cmd:=} {it:value} [{it:name} {cmd:=} {it:value} ...]{p_end}
{p 8 16 2}{cmd:macsim estimates} [{it:estnames}] [{cmd:,} {opt lab:el(name)} {opt pre:fix(name)} {opt add:term(expression)} {opt chol:esky} {opt noshock:s} {opt bmat:rix(name)} {opt vmat:rix(name)}]{p_end}
{p 8 16 2}{cmd:macsim dsge} [{cmd:,} {opt pre:fix(string)}]{p_end}
{p 8 16 2}{cmd:macsim breg} {it:depvar} [{it:indepvars}] [{it:if}] [{it:in}] [{cmd:,} {opt pri:or(coef mean sd ...)} {opt draw:s(#)} {opt burn:in(#)} {opt rseed(#)} {opt nocons:tant} {opt lab:el(name)} {opt noimp:ort}]{p_end}
{p 8 16 2}{cmd:macsim bvar} {it:varlist} [{it:if}] [{it:in}] [{cmd:,} {opt lag:s(#)} {opt tight:ness(#)} {opt dec:ay(#)} {opt cross:weight(#)} {opt mean(#)} {opt white:noise} {opt exo:g(varlist)} {opt nocons:tant} {opt chol:esky} {opt noimp:ort}]{p_end}
{p 8 16 2}{cmd:macsim xt} {it:depvar} [{it:indepvars}] [{it:if}] [{it:in}]{cmd:,} {opt met:hod(name)} [{opt lr(varlist)} {opt sr(varlist)} {opt csl:ags(#)} {opt lag:s(#)} {opt q:uantile(#)} {opt gmm:opts(string)} {opt vce(vcetype)} {opt stub(path)} {opt lab:el(name)} {opt noimp:ort}]{p_end}
{p 8 16 2}{cmd:macsim panel} [{cmd:,} {opt stub(path)} {opt unit:s(list)} {opt est:opts(options)} {opt qui:etly}]{cmd::} {it:command}{p_end}
{p 8 16 2}{cmd:macsim xtgraph} {it:varlist} [{it:if}] [{it:in}]{cmd:,} {opt t:ype}({cmd:compare}|{cmd:paths}|{cmd:fan}|{cmd:spaghetti}|{cmd:scatter}) [{opt at(period)} {opt unit:s(list)} {opt nam:e(name)} {opt sav:ing(file)} {opt ti:tle(text)} {opt yti:tle(text)} {opt lab1(text)} {opt lab2(text)} {opt leg:end(options)} {opt nodraw}]{p_end}
{p 8 16 2}{cmd:macsim xtcheck} {it:varlist}{cmd:,} {opt from(period)} {opt to(period)} [{opt drop}]{p_end}
{p 8 16 2}{cmd:macsim data import using} {it:file} [{cmd:,} {opt sheet(name)} {opt cell:range(range)} {opt cou:ntries(iso3 codes)} {opt year:s(y1:y2)} {opt unit(country)} {opt nam:e(name)} {opt isomap(name=ISO, ...)} {opt cnamevar(column)} {opt isovar(column)} {opt timevar(column)} {opt ser:ies(column)} {opt nocon:cepts} {opt fill(ipolate|none)} {opt hold(names)} {opt holdall} {opt nofl:ags} {opt sav:ing(file)} {opt merge} {opt clear}]{p_end}
{p 8 16 2}{cmd:macsim data get} {it:concepts} [{cmd:,} {opt from(file)} {opt fromonly} {opt off:line} {opt cou:ntries(iso3 codes)} {opt year:s(y1:y2)} {opt weo:file(file)} {opt nowdi} {opt fill(ipolate|none)} {opt hold(names)} {opt holdall} {opt nofl:ags} {opt merge} {opt clear}]{p_end}
{p 8 16 2}{cmd:macsim data show} {it:varlist} [{it:if}] [{it:in}] [{cmd:,} {opt exc:el(file)} {opt replace} {opt nolis:t}]{p_end}
{p 8 16 2}{cmd:macsim data catalog}{p_end}
{p 8 16 2}{cmd:macsim data wdi,} {opt ind:icators(codes)} [{opt cou:ntries(iso3 codes)} {opt nam:es(names)} {opt year:s(y1:y2)} {opt merge} {opt clear}]{p_end}
{p 8 16 2}{cmd:macsim data weo using} {it:file}{cmd:,} {opt ind:icators(codes)} [{opt cou:ntries()} {opt nam:es()} {opt sheet()} {opt world} {opt merge} {opt clear}]{p_end}
{p 8 16 2}{cmd:macsim link using} {it:filename}{cmd:,} {opt pre:fix(string)} [{opt share:d(names)}]{p_end}
{p 8 16 2}{cmd:macsim exog} {it:names}{p_end}
{p 8 16 2}{cmd:macsim drop} {it:label}{p_end}
{p 8 16 2}{cmd:macsim describe}{p_end}
{p 8 16 2}{cmd:macsim blocks} [{cmd:,} {opt dot(filename)} {opt replace}]{p_end}
{p 8 16 2}{cmd:macsim save using} {it:filename} [{cmd:,} {opt replace}]{p_end}
{p 8 16 2}{cmd:macsim load using} {it:filename} [{cmd:,} {opt add}]{p_end}
{p 8 16 2}{cmd:macsim import} {{cmd:eviews}|{cmd:modelflow}|{cmd:macsim}} {cmd:using} {it:filename} [{cmd:,} {opt pres:erve} {opt add}]{p_end}
{p 8 16 2}{cmd:macsim export} {{cmd:eviews}|{cmd:modelflow}|{cmd:dynare}|{cmd:macsim}} {cmd:using} {it:filename} [{cmd:,} {opt replace}]{p_end}
{p 8 16 2}{cmd:macsim template} {{cmd:qpm}|{cmd:nk}|{cmd:oilsoe}|{cmd:dsa}|{cmd:climate}} [{cmd:,} {opt clear}]{p_end}
{p 8 16 2}{cmd:macsim clear}{p_end}

{pstd}{ul:Scenarios and solution}{p_end}

{p 8 16 2}{cmd:macsim scenario} {it:name}{cmd:,} [{opt over:ride(x=newx ...)} {opt fix(y[=path] ...)} {opt tar:get(y=path:instrument ...)}
{opt add:factor(y=afvar ...)} {opt par:am(p=value ...)} {opt replace}]{p_end}
{p 8 16 2}{cmd:macsim scenario list}{p_end}
{p 8 16 2}{cmd:macsim scenario drop} {it:name}{p_end}
{p 8 16 2}{cmd:macsim addfactor} [{cmd:,} {opt hbeg:in()} {opt hend()} {opt rule(zero|hold|decay|none)} {opt rho(#)} {opt fend()}]{p_end}
{p 8 16 2}{cmd:macsim solve} [{cmd:,} {opt sc:enario(name)} {it:period_options} {opt suf:fix(string)} {opt static} {opt act:ual} {opt replace} {it:solver_options}]{p_end}

{pstd}{ul:Analysis}{p_end}

{p 8 16 2}{cmd:macsim validate} [{cmd:,} {opt static} {opt add:factors} {opt var:s(names)} {opt suf:fix()} {it:period_options} {it:solver_options}]{p_end}
{p 8 16 2}{cmd:macsim stochastic} [{cmd:,} {opt rep:s(#)} {opt res:iduals(bootstrap|normal)} {opt coef:ficients} {opt lev:el(#)} {opt hbeg:in()} {opt hend()} {opt seed()} {opt suf:fix()} {opt sc:enario()} {it:period_options}]{p_end}
{p 8 16 2}{cmd:macsim multiplier}{cmd:,} {opt sh:ock(x|eq:y)} [{opt size(#)} {opt pcts:hock} {opt pctr:esponse} {opt trans:ient} {opt var:s()} {opt gen:erate(stub)} {opt sc:enario()} {it:period_options}]{p_end}
{p 8 16 2}{cmd:macsim attribute} [{it:endogvars}]{cmd:,} {opt alt(scenario)} [{opt base(scenario)} {opt decomp:osition(shapley|oneatatime)} {it:period_options}]{p_end}
{p 8 16 2}{cmd:macsim explain} {it:endogvar}{cmd:,} {opt from(suffix)} {opt to(suffix)} [{it:period_options}]{p_end}
{p 8 16 2}{cmd:macsim control}{cmd:,} {opt inst:ruments(names)} {opt tar:gets(y=value|path[:weight] ...)} [{opt sm:ooth([x:]lambda)} {opt iter:ate(#)} {opt suf:fix()} {opt sc:enario()} {it:period_options}]{p_end}
{p 8 16 2}{cmd:macsim stability} [{cmd:,} {opt at(period)} {opt suf:fix()} {opt lev:els}]{p_end}
{p 8 16 2}{cmd:macsim backtest} {it:endogvars}{cmd:,} {opt from(period)} {opt to(period)} [{opt hor:izon(#)} {opt sc:enario()} {opt sav:ing(filename)} {it:solver_options}]{p_end}
{p 8 16 2}{cmd:macsim sensitivity} [{cmd:,} {opt par:ams(names)} {opt var:s(names)} {opt step(#)} {it:period_options}]{p_end}
{p 8 16 2}{cmd:macsim report using} {it:file.xlsx|.csv|.docx}{cmd:,} {opt var:s(names)} [{opt sc:enarios(names)} {opt pct:dev(scenario)} {opt format(%fmt)} {it:period_options} {opt replace}]{p_end}
{p 8 16 2}{cmd:macsim graph} {it:varname} [{cmd:,} {opt sc:enarios(names)} {opt band(suffix)} {opt noband} {opt act:ual} {it:period_options} {it:twoway_options}]{p_end}

{synoptset 24 tabbed}{...}
{synopthdr:period_options}
{synoptline}
{synopt:{opt beg:in(period)}}first period; e.g. {cmd:2025}, {cmd:2025q1}, {cmd:tq(2025q1)}{p_end}
{synopt:{opt end(period)}}last period; default is the last observation{p_end}
{synopt:{opt per:iods(#)}}number of periods, alternative to {opt end()}{p_end}
{synoptline}

{synopthdr:solver_options}
{synoptline}
{synopt:{opt met:hod(name)}}{cmd:auto} (Gauss-Seidel by blocks, Newton fallback; default), {cmd:gaussseidel}, {cmd:newton}, {cmd:broyden}{p_end}
{synopt:{opt re(name)}}rational expectations: {cmd:stacked} (default when leads are present), {cmd:fairtaylor}, {cmd:none}{p_end}
{synopt:{opt term:inal(name)}}terminal condition for leads: {cmd:auto}, {cmd:constant}, {cmd:growth}, {cmd:linear}, {cmd:data}{p_end}
{synopt:{opt tol(#)}}convergence tolerance; default {cmd:1e-9}{p_end}
{synopt:{opt max:iter(#)}}maximum iterations; default {cmd:500}{p_end}
{synopt:{opt damp(#)}}Gauss-Seidel damping factor in [0,1); default {cmd:0}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:macsim} builds, solves and analyses medium- and large-scale macroeconometric models:
systems of estimated behavioural equations and accounting identities, possibly nonlinear,
simultaneous and forward-looking. This is the class of models run by ministries of finance,
central banks and international organizations for forecasting and policy analysis.
In one Stata package it brings together what has needed several programs: model definition in a readable
equation language, block decomposition, several solution algorithms, model-consistent
expectations, scenarios with exogenization and target-instrument inversion, add-factors,
stochastic simulation, multipliers, Shapley attribution of scenario differences,
equation-level decomposition, optimal control, stability analysis, parameter sensitivity,
historical validation, exchange of models with EViews and the World Bank's {it:modelflow},
ready-made templates and export of results.

{pstd}
The data must be {helpb tsset} with no gaps. Use {helpb tsappend} to add future periods
before forecasting. Solutions are stored in new variables named {it:var}{it:suffix}
({it:suffix} defaults to {cmd:_base}, or {cmd:_}{it:scenario}).


{marker language}{...}
{title:Model language}

{pstd}
{cmd:macsim eq} adds a stochastic (behavioural) equation and {cmd:macsim id} an identity.
Stochastic equations accept add-factors and residual shocks; identities do not.
Expressions use Stata syntax: {cmd:+ - * / ^}, comparisons, {cmd:&} and {cmd:|},
parentheses, numbers, variables, parameters and the functions {cmd:ln()} ({cmd:log()}), {cmd:exp()},
{cmd:sqrt()}, {cmd:abs()}, {cmd:min()}, {cmd:max()}, {cmd:cond()}, {cmd:normal()},
{cmd:invlogit()} and {cmd:log10()}. Time-series operators work as in Stata:
{cmd:L.x}, {cmd:L2.x}, {cmd:F.x} (a lead), {cmd:D.x}, {cmd:S4.x} and combinations such as {cmd:LD.x}.

{pstd}
The left-hand side may be {it:y}, {cmd:ln(}{it:y}{cmd:)}, {cmd:dln(}{it:y}{cmd:)} (= ln y - ln L.y),
or {it:y} with lag operators such as {cmd:D.}{it:y} or {cmd:S4.}{it:y}; {cmd:macsim} normalizes
each equation on {it:y}. Each endogenous variable has exactly one equation; adding a second
equation for the same variable replaces the first. Names that are not parameters and not
left-hand-side variables are exogenous.

{pstd}
{cmd:macsim estimates} turns stored results from linear estimators ({helpb regress},
{helpb ivregress}, {helpb reg3}, {helpb sureg}, {helpb newey}, ...) into equations. The coefficients become
parameters ({cmd:_b_}{it:label}{cmd:_}{it:k}), and their covariance matrix is kept so that
{cmd:macsim stochastic, coefficients} can draw parameter uncertainty. {opt addterm()} appends a term that is not estimated, typically an exogenous shift variable used
as an instrument for {opt target()}. Constrained estimates from {helpb cnsreg} are accepted. Interactions
({cmd:c.x#c.z}) are supported. Factor variables must be turned into indicator variables first.

{pstd}
Model files ({cmd:macsim save}/{cmd:load}) are plain text with lines {cmd:model}, {cmd:param},
{cmd:exog}, {cmd:eq}, {cmd:id}, {cmd:coef}, {cmd:cov} and {cmd:scenario}. They can be edited by hand.
{cmd:macsim import eviews} reads EViews model text (as shown in the model object's text view with
substituted coefficients), including {cmd:@identity}, {cmd:X(-1)}, {cmd:LOG()}, {cmd:DLOG()},
{cmd:D()}, {cmd:@PCH()} and {cmd:@ABS()}. {cmd:macsim import modelflow} reads {cmd:FRML <...> ... $}
statements. Variable names are converted to lower case unless {opt preserve} is given.
{cmd:macsim export} writes models in both formats.


{marker methods}{...}
{title:Solution methods}

{pstd}
{cmd:macsim} first decomposes the model into blocks. It takes the transitive closure of the
contemporaneous dependency graph, finds the strongly connected components and orders them
topologically. Recursive equations are evaluated once. Simultaneous blocks are solved by
Gauss-Seidel, with Newton-Raphson (numerical Jacobian, line search) as a fallback
({cmd:method(auto)}). {cmd:method(newton)} and {cmd:method(broyden)} solve each period's full
system. {cmd:macsim blocks, dot()} writes the dependency graph for Graphviz.

{pstd}
Models with leads of endogenous variables are solved under model-consistent expectations.
{cmd:re(stacked)} solves all periods jointly by Newton's method on the stacked-time system
with a banded numerical Jacobian. {cmd:re(fairtaylor)} uses the extended-path iterations of
Fair and Taylor (1983). Leads beyond the last solution period come from {opt terminal()}:
{cmd:auto} uses data where available and otherwise holds the last solved value,
{cmd:constant}, {cmd:growth} (constant growth rate), {cmd:linear}, or {cmd:data}.
{cmd:re(none)} treats leads as given by the data.

{pstd}
{opt static} computes one-step-ahead solutions, with lags taken from the data. The default is a dynamic simulation.


{marker scenarios}{...}
{title:Scenarios}

{pstd}
A scenario is a named set of changes applied on top of the data. {opt override(x=newx)} replaces
the path of exogenous {it:x} by variable {it:newx}. {opt fix(y)} exogenizes endogenous {it:y}
at its data values (or at {it:path} with {cmd:fix(y=path)}) and drops its equation.
{opt target(y=path:z)} makes {it:y} follow {it:path} by solving for exogenous instrument {it:z}
(endogenous-exogenous swap). {opt addfactor(y=afvar)} sets the add-factor of {it:y}'s equation,
and {opt param(p=value)} changes a parameter. Unless the solve uses a scenario, it is the baseline.

{pstd}
Add-factors are variables {cmd:_af_}{it:y} that are added to the right-hand side of stochastic
equations. {cmd:macsim addfactor} sets them to the residuals over the history, so the model
reproduces the data exactly. Over the forecast it extends them by {opt rule()}: {cmd:hold} (last
residual, the default), {cmd:zero}, or {cmd:decay} at rate {opt rho()}.


{marker analysis}{...}
{title:Analysis}

{phang}
{cmd:macsim validate} runs dynamic (or {opt static}) historical simulations, with add-factors
set to zero unless {opt addfactors} is given. It reports RMSE, MAE, MAPE, Theil's U1 and its
bias/variance/covariance proportions, and directional accuracy.

{phang}
{cmd:macsim stochastic} repeats the solution with random shocks to the stochastic equations.
The shocks are drawn jointly from the historical residual vectors ({cmd:bootstrap}, which keeps
cross-equation correlation and non-normality) or from a multivariate normal distribution with
their covariance ({cmd:normal}). With {opt coefficients}, it also draws coefficients from
N(b, V) for estimated equations. It creates {it:var}{cmd:_mean}, {cmd:_sd}, {cmd:_lo} and {cmd:_hi} (fan-chart bands).

{phang}
{cmd:macsim multiplier} shocks an exogenous variable or, with {cmd:shock(eq:}{it:y}{cmd:)}, the
equation of {it:y}. The shock is permanent unless {opt transient} is given. The command reports
responses as deviations from the baseline (or as percent deviations with {opt pctresponse}).
These are impulse responses and dynamic multipliers.

{phang}
{cmd:macsim attribute} decomposes the difference between two scenarios into the contribution
of each changed assumption. It uses an exact Shapley decomposition (2^K solutions for K
assumptions; contributions add up to the total) or the one-at-a-time method, which reports
the interaction term.

{phang}
{cmd:macsim explain} decomposes the change in one variable between two solutions into the
contributions of each right-hand-side term of its equation, using symmetric (two-ordering)
substitutions. The remainder is reported as a nonlinearity term.

{phang}
{cmd:macsim control} chooses the paths of policy instruments to minimize
sum_t sum_k w_k (y_kt - y*_kt)^2 + sum_t lambda (z_t - z_t-1)^2
by Levenberg-Marquardt over the full simulation. Targets are values or variables.

{phang}
{cmd:macsim stability} linearizes the model at a period and reports the eigenvalues of the
companion matrix of its backward-looking dynamics. Positive variables are measured in proportional
(log) deviations, so the growth of trending levels does not appear as an explosive root; roots within
0.01 of the unit circle are reported as unit roots. {opt levels} uses deviations in levels instead.

{phang}
{cmd:macsim sensitivity} reports elasticities of selected variables with respect to each parameter.

{phang}
{cmd:macsim report} exports scenario tables to Excel, CSV or Word. {cmd:macsim graph} plots
scenarios, actual data and stochastic bands.


{marker xt}{...}
{title:Panel estimators}

{phang}
{cmd:macsim xt} estimates an equation on a panel ({cmd:xtset} data) and adds it to the model.
{opt method()} chooses the estimator:

{p2colset 9 22 24 2}{...}
{p2col:{cmd:pooled}}pooled OLS with standard errors clustered by panel unit{p_end}
{p2col:{cmd:fe}, {cmd:re}, {cmd:be}}fixed, random and between effects ({cmd:xtreg}){p_end}
{p2col:{cmd:dk}}fixed effects with Driscoll-Kraay standard errors ({cmd:xtscc}, from SSC){p_end}
{p2col:{cmd:gmm}}Arellano-Bond difference GMM, two-step with robust standard errors ({cmd:xtabond}), with the serial-correlation tests; {opt lags(#)} lags of the dependent variable, {opt gmmopts()} further options{p_end}
{p2col:{cmd:sysgmm}}Blundell-Bond system GMM ({cmd:xtdpdsys}), as above{p_end}
{p2col:{cmd:dfe}}dynamic fixed effects in error-correction form, with the long-run coefficients by {cmd:nlcom}{p_end}
{p2col:{cmd:mg}}Pesaran-Smith mean group: unit-by-unit OLS, coefficients averaged, standard errors from their dispersion{p_end}
{p2col:{cmd:cce}}Pesaran (2006) common correlated effects mean group: each unit regression is augmented with cross-section averages of the dependent variable and regressors and, with {opt cslags(#)}, their lags (CS-ARDL){p_end}
{p2col:{cmd:pmg}}Pesaran-Shin-Smith pooled mean group: common long-run coefficients by maximum likelihood, unit-specific short-run coefficients and speeds of adjustment; with the Hausman test of MG against PMG{p_end}
{p2col:{cmd:ebayes}}Swamy random coefficients with empirical Bayes unit coefficients (Hsiao, Pesaran and Tahmiscioglu 1999): the reported coefficients are the Swamy GLS mean, and each country's coefficients are shrunk toward it in proportion to their imprecision, which steadies country models estimated on short samples; works with {opt lr()}/{opt sr()} and {opt stub()}{p_end}
{p2col:{cmd:qreg}}panel quantile regression with fixed effects (Canay 2011 two-step) at {opt quantile(#)}{p_end}
{p2colreset}{...}

{phang}
Error-correction models are written with {opt lr()} and {opt sr()}: {cmd:macsim xt y, method(pmg) lr(x1 x2) sr(D.x1 D.x2)}
estimates D.y = phi_i*(L.y - theta1*L.x1 - theta2*L.x2) + short-run terms + mu_i for every unit.
The mean group estimators report the Pesaran (2021) CD test of cross-sectional dependence in the residuals.

{phang}
The estimates become model equations with {cmd:macsim estimates}. By default, one equation (the
common or mean coefficients) is added to the model in memory; country intercepts are then
captured by {cmd:macsim panel: macsim addfactor}. With {cmd:mg}, {cmd:cce}, {cmd:pmg} and {cmd:ebayes},
{opt stub(path)} instead writes each unit's own coefficients into its model file
{it:path}{cmd:_}{it:unit}{cmd:.mdl}, ready for {cmd:macsim panel, stub(}{it:path}{cmd:)}. {opt noimport}
only estimates. Other panel estimators (for example {cmd:xtdcce2}, {cmd:xtpmg}, {cmd:xtabond2},
{cmd:mmqreg} or {cmd:xtqreg}) can be run directly and imported with {cmd:macsim estimates};
for results with several equations, use {cmd:bmatrix()} with the relevant row.

{phang}
Stored results: {cmd:e(b)}, {cmd:e(V)}, {cmd:e(b_i)} (unit coefficients), {cmd:e(ids)},
{cmd:e(theta)} and {cmd:e(V_theta)} (long run), {cmd:e(cd)}, {cmd:e(cd_p)}, {cmd:e(hausman)},
{cmd:e(N_g)}, {cmd:e(macsim_method)}.


{marker panel}{...}
{title:Several countries: panels and data}

{phang}
{cmd:macsim panel} runs a command for every country of a panel ({cmd:xtset} data) and puts the
results back into the panel. The command can be any {cmd:macsim} subcommand ({cmd:solve},
{cmd:validate}, {cmd:addfactor}, {cmd:scenario}, {cmd:multiplier}, {cmd:stochastic},
{cmd:backtest}, {cmd:id}, {cmd:eq}, ...) or an estimation command ({cmd:regress}, {cmd:cnsreg},
{cmd:ivregress}, {cmd:var}, ...), which is estimated country by country and added to that
country's model with {cmd:macsim estimates} (options in {opt estopts()}). A DSGE model ({cmd:dsge}, {cmd:dsgenl} or {cmd:bayes: dsge}) is estimated country by country and imported with {cmd:macsim dsge} (for example {cmd:estopts(prefix(e_))}). The coefficients of every country are returned as {cmd:r(b_}{it:country}{cmd:)}.

{phang}
With {opt stub(path)}, each country has its own model, kept in the file {it:path}{cmd:_}{it:country}{cmd:.mdl}
(created on first use), so coefficients differ across countries. Without {opt stub()}, the
model in memory is used for every country: estimate it once on the pooled panel (for example
with {cmd:regress} or {cmd:xtreg, fe} followed by {cmd:macsim estimates}) and let
{cmd:macsim panel: macsim addfactor} capture country-specific intercepts. {opt units()} selects
countries by code or number. Matrices returned by the command are returned for each country as
{cmd:r(}{it:name}{cmd:_}{it:country}{cmd:)}, for example {cmd:r(M_GHA)} after
{cmd:macsim multiplier}.

{phang}
{cmd:macsim data import} reads your own data file without internet access and returns it as a
panel that every macsim command can use. It accepts Excel ({cmd:.xlsx}, {cmd:.xls}), text
({cmd:.csv}, {cmd:.txt}) and Stata ({cmd:.dta}) files in any of the usual layouts, which it
recognises from the column headings:
(1) wide by year with a series column, as downloaded from the World Bank DataBank (Country Name,
Country Code, Series Name, Series Code, 1990 [YR1990], ...) or the IMF WEO;
(2) wide by year with one series ({opt name()} names it);
(3) long, one row per country and period with one column per variable (Penn World Table,
Our World in Data, your own sheets);
(4) long with a series column and one value column (IMF data portal, OECD, SDMX files: OBS_VALUE);
(5) one country's time series with a year, quarter, month or date column ({opt unit()} names the
country).
Periods may be years (1990, YR1990), quarters (1990Q1) or months (1990M01, 1990-01, dates).
Countries are identified by ISO codes or by their names in any of the usual spellings (for
example "Egypt, Arab Rep.", "Cote d'Ivoire", "Congo, Dem. Rep.", "Korea, Rep.", "Turkiye",
"Gambia, The"), matched to ISO codes with the table {cmd:macsim_countries.dta}; names it does not
recognise are reported and kept under their own names, and {opt isomap()} assigns codes to them.
Missing-value markers such as {cmd:..}, {cmd:n/a} and {cmd:--} become missing; title, note and
footer lines are ignored. When the headings are unusual, {opt cnamevar()}, {opt isovar()},
{opt timevar()} and {opt series()} name the columns. Series whose codes are known (WDI or WEO codes of the catalog) are given
the concept names of {cmd:macsim data get} ({cmd:NY.GDP.MKTP.KN} becomes {cmd:gdp}), unless {opt noconcepts}
is specified; other series are named from their codes or headings and labelled with the series
names. The result has {cmd:iso}, {cmd:cid} and {cmd:year} (and {cmd:t} for quarterly or monthly data)
and is {cmd:xtset}; {opt merge} adds it to the panel in memory and {opt saving()} keeps a copy.
As with {cmd:macsim data get}, gaps inside each country's series are filled by linear
interpolation ({opt fill(none)} keeps them), and {opt hold(names)} or {opt holdall} carries the last
available value forward to the last period of the panel; the number of values filled is reported.

{phang}
{ul:Telling filled values from data.} {cmd:macsim data import} and {cmd:macsim data get} record
where every value comes from in a flag variable {cmd:_f_}{it:name} (for example {cmd:_f_gdp}),
labelled 0 {it:data}, 1 {it:interpolated}, 2 {it:held forward} and 3 {it:other source} (filled from a
later source by splicing); {opt noflags} omits them. Stata's Data Editor cannot colour single
cells, so {cmd:macsim data show} {it:varlist} lists the values in colour in the Results window
(data in the normal result colour, interpolated values in red, held values in red italics,
values from another source in italics) and counts the values of each origin; with
{opt excel(file)} it also writes the values to an Excel file in which interpolated cells are red,
held cells yellow and cells from another source blue, with a legend sheet. In the Data Editor,
{cmd:browse gdp _f_gdp} shows each value next to its origin, and
{cmd:browse gdp if _f_gdp == 1} shows only the interpolated values. {opt nolist} skips the listing.

{phang}
Once the data are in memory, nothing else needs internet: estimation, {cmd:macsim panel},
{cmd:macsim xt}, solution, scenarios and backtests all run on whatever data you imported.
{cmd:macsim data get ..., from(}{it:file}{cmd:)} also uses your file: every concept is looked up first
in it (under its concept name, or under the WDI or WEO code), and only the years your file lacks are
filled from the bundled WEO data; {opt fromonly} uses your file alone, and {opt offline} never
tries the internet. Variables that are not in the catalog can be requested by their names in
your file. Without {opt countries()} and {opt years()}, the countries and years of the file are used.

{phang}
{cmd:macsim data get} assembles a country-year panel from several sources with one command, so
that a model runs whatever the source of each series. Series are requested by concept
({cmd:gdp}, {cmd:g}, {cmd:pie}, {cmd:rev}, {cmd:expd}, {cmd:debt}, {cmd:cab}, {cmd:poil},
national accounts {cmd:cons} {cmd:inv} {cmd:gov} {cmd:xgs} {cmd:imp}, {cmd:gdppc}, {cmd:pop},
{cmd:exr}, {cmd:lrate}, {cmd:unemp}, {cmd:trade}, {cmd:fdi}, {cmd:credit}, {cmd:m2},
{cmd:remit}, {cmd:oilrent} and the governance indicators {cmd:ge} {cmd:cc} {cmd:rl}
{cmd:rq} {cmd:pv} {cmd:va}); {cmd:macsim data catalog} lists them with their sources.
Any other series is requested as {cmd:wdi:}{it:CODE}{cmd:=}{it:name} or
{cmd:weo:}{it:CODE}{cmd:=}{it:name}. For each concept the sources are tried in order of
preference (IMF WEO from the file in {opt weofile()} or from {cmd:weo_panel.dta}, then the World
Bank through {cmd:wbopendata}); later sources fill years the first source lacks, by ratio
splicing for levels and directly for rates and ratios. Country codes are harmonised (ISO 3),
every country gets the same years, interior gaps are interpolated ({opt fill(none)} keeps them),
and {opt hold()} or {opt holdall} carries the last value forward to the end of {opt years()}
for series without projections. A table reports the source and coverage of each series, and
the variable labels record the sources. {opt nowdi} works offline from the bundled WEO data.

{phang}
{cmd:macsim data wdi} downloads World Development Indicators through the World Bank's
{cmd:wbopendata} command ({cmd:ssc install wbopendata}) for the countries and years requested.
{cmd:macsim data weo} reads the IMF World Economic Outlook database file (the Excel file from
the WEO database page, or the older tab-delimited file) and keeps the WEO subject codes
requested; with {opt world} and {cmd:sheet("Commodity Prices")} it adds world series such as
the oil price ({cmd:POILAPSP}) to every country. Both produce a country-year panel with
{cmd:iso}, {cmd:cid} and {cmd:year}, run {cmd:xtset cid year}, and with {opt merge} add the new
series to the panel in memory. {opt names()} renames the series in the order of
{opt indicators()}. Every country is given the same years ({cmd:tsfill, full}).

{phang}
{cmd:macsim xtgraph} draws graphs that compare countries in a panel: {cmd:type(compare)} ranks
the countries by one variable in the period {opt at()} (horizontal bars, for example the effect of
a scenario in 2028); {cmd:type(scatter)} plots two variables across countries in {opt at()}, each
point labelled with the country, with a fitted line; {cmd:type(fan)} shows the cross-country
median, mean, interquartile range and 10-90 percentile range of one variable over time;
{cmd:type(spaghetti)} draws every country's path with the cross-country mean; {cmd:type(paths)}
draws one or two variables (for example {it:var}{cmd:_base} and {it:var}{cmd:_}{it:scenario}) over time
in one small panel per country, with {opt lab1()} and {opt lab2()} naming the two lines in the legend (no quotes needed). {opt units()} restricts the graph to some countries, {opt name()}
names it and {opt saving()} exports it (.png, .pdf, .svg, ...). {cmd:panel_example.do} draws all of them.

{phang}
{cmd:macsim xtcheck} lists the countries that do not have complete data for {it:varlist} over
{opt from()} to {opt to()}; with {opt drop}, those countries are removed, so that a model can be
estimated and solved for all remaining countries over the same period. It returns
{cmd:r(N_kept)}, {cmd:r(N_dropped)}, {cmd:r(kept)} and {cmd:r(dropped)}.

{phang}
The dataset {cmd:weo_panel.dta}, installed with macsim, holds IMF WEO October 2026 series for
all 197 WEO countries, 1980-2031: real GDP, growth, inflation, government revenue, expenditure
and gross debt (% of GDP), the current account (% of GDP) and the oil price. The file {cmd:panel_example.do} builds, estimates, backtests, validates, projects and
shocks a model for 40 countries in this way.


{marker models}{...}
{title:Time-series, DSGE, Bayesian and multi-country models}

{phang}
{cmd:macsim estimates} turns estimation results into model equations. Besides single-equation
and system estimators ({cmd:regress}, {cmd:ivregress}, {cmd:cnsreg}, {cmd:newey}, {cmd:sureg},
{cmd:reg3}), it accepts:

{p2colset 9 24 26 2}{...}
{p2col:{cmd:var}}one equation per variable. With {opt cholesky}, orthogonalized shocks
{cmd:shk_}{it:var} enter each equation through the Cholesky factor of {cmd:e(Sigma)}, so that
{cmd:macsim multiplier, shock(shk_}{it:var}{cmd:) transient} reproduces the orthogonalized
impulse responses of {cmd:irf}.{p_end}
{p2col:{cmd:svar}}the reduced form ({cmd:e(b_var)}) plus structural shocks {cmd:shk_}{it:var}
entering through inv(A)*B; transient shocks reproduce the structural impulse responses.
{opt noshocks} omits them.{p_end}
{p2col:{cmd:vec}}one equation for D.{it:var} per variable, with each lagged cointegrating
relation written out from {cmd:e(beta)}; the model solves for levels. Trend specifications
{cmd:constant}, {cmd:rconstant} and {cmd:none} are supported.{p_end}
{p2col:Bayesian}after {cmd:bayes:} estimation, specify {cmd:bmatrix(e(mean))} (posterior means)
and, optionally, {opt vmatrix()} with the posterior covariance; equations are taken for the
dependent variables only.{p_end}
{p2colreset}{...}

{phang}
{cmd:macsim breg} estimates a regression with a Normal prior on the coefficients and adds it
to the model. {opt prior()} takes triples {it:coefficient prior-mean prior-sd}, for example
{cmd:prior(L.lc 0.8 0.05 lyd 0.2 0.1)}; coefficients without a prior get a diffuse one, so that with
no prior the posterior mean equals OLS. By default the error variance is set at its OLS estimate
and the posterior is Normal (Theil-Goldberger mixed estimation), with 90% credible intervals;
{opt draws(#)} instead runs a Gibbs sampler with an inverse-gamma error variance ({opt burnin()},
{opt rseed()}). The table shows prior, posterior and OLS. The posterior covariance is stored with
the equation, so {cmd:macsim stochastic, coefficients} draws the coefficients from the posterior
(Bayesian fan charts). Stored: {cmd:e(b)}, {cmd:e(V)}, {cmd:e(b_ols)}, {cmd:e(ci90)},
{cmd:e(prior_mean)}, {cmd:e(prior_sd)}.

{phang}
{cmd:macsim bvar} estimates a Bayesian VAR with the Minnesota (Litterman) prior and adds one
equation per variable to the model. The prior mean is {opt mean()} (1, a random walk, by default;
{opt whitenoise} sets 0) on each variable's own first lag and 0 elsewhere; the prior standard
deviation of the coefficient of lag {it:l} of variable {it:j} in the equation of variable {it:i} is
{opt tightness()}/{it:l}^{opt decay()}, multiplied by {opt crossweight()}*s_i/s_j when {it:j} differs from {it:i},
where s are residual standard deviations of univariate AR({opt lags()}) regressions. Constants and
{opt exog()} variables have diffuse priors. A large {opt tightness()} reproduces {cmd:var}; a small one
pulls the model toward the prior. With {opt cholesky}, orthogonalized shocks are added as after
{cmd:var}. Stored: {cmd:e(b)}, {cmd:e(V)}, {cmd:e(Sigma)} and the hyperparameters. The file {cmd:bayes_example.do} shows the Bayesian commands for one country (Nigeria: {cmd:breg} with priors and the Gibbs sampler, Bayesian fan charts, {cmd:bayes: regress} imported, {cmd:bvar} under three priors and a BVAR forecast) and for a panel of 20 countries ({cmd:ebayes} against mean group, a Bayesian equation and a BVAR for every country with {cmd:macsim panel}). With {cmd:macsim panel}, the posterior means of every country are returned as {cmd:r(b_}{it:country}{cmd:)}.

{phang}
DSGE models: macsim solves models with leads ({cmd:F.}) by stacked time under perfect
foresight, so forward-looking New Keynesian models are written directly with {cmd:macsim eq}
(see the {cmd:nk} and {cmd:qpm} templates) and solved, shocked, simulated and controlled like any
other model. Models estimated by Stata's {cmd:dsge}, {cmd:dsgenl} or {cmd:bayes: dsge} are
imported with {cmd:macsim dsge}, below, and {cmd:macsim export dynare} writes a model for Dynare. The file {cmd:dsge_example.do} shows both: impulse responses of the {cmd:nk} template under two policy rules, a model estimated by {cmd:dsge} and imported (its impulse responses checked against {cmd:irf}), the same model estimated by {cmd:bayes: dsge}, and the model estimated on Nigerian data.

{phang}
{cmd:macsim dsge} imports the linear solution of a model estimated by {cmd:dsge},
{cmd:dsgenl} or {cmd:bayes: dsge}. It runs {cmd:estat policy} and {cmd:estat transition}
and writes each state as x = H*L.x + shk_x and each control as y = G*x. Variables are
deviations from the steady state; {opt prefix()} avoids clashes with variables in the data.
Missing variables are created at zero. The imported model can then be combined with other
equations, scenarios, stochastic simulation and optimal control.

{phang}
{cmd:macsim link} adds a saved model to the current one with every variable, parameter and
equation renamed by {opt prefix()}; variables listed in {opt shared()} (world prices, foreign
demand, exchange rates) keep their names and connect the models. Link several country models
under different prefixes and add the linkage equations with {cmd:macsim id}, for example
world trade or export demand as a function of partners' imports. The data must contain the
prefixed variables.

{phang}
{cmd:macsim backtest} evaluates out-of-sample performance. For each forecast origin from
{opt from()} to {opt to()} it solves the model dynamically for {opt horizon()} periods, with
exogenous variables at their actual values, and compares the forecasts with outturns and with
a random walk. It reports N, RMSE and MAE by variable and horizon, the RMSE of the random walk,
the ratio U_rw (below 1 when the model is more accurate) and the Diebold-Mariano statistic with
the Harvey-Leybourne-Newbold correction and its p-value. {opt saving()} keeps the forecast
errors. Results are in {cmd:r(backtest)}.

{phang}
{cmd:macsim export dynare} writes a Dynare .mod file (var, varexo and model blocks, with
coefficients substituted and equations tagged by name), for use with Dynare in MATLAB or
Octave. The modelflow format is read by the World Bank's Python package modelflow.


{marker templates}{...}
{title:Templates}

{phang}{cmd:qpm}: canonical quarterly projection model in gap form (IS curve, Phillips curve,
Taylor rule, UIP), forward-looking, with zero steady state. It is ready for impulse responses.{p_end}
{phang}{cmd:nk}: three-equation New Keynesian model (forward-looking IS curve, New Keynesian Phillips
curve, Taylor rule with smoothing, real rate identity) with AR(1) demand and cost-push shocks;
quarterly, calibrated (beta 0.99, kappa 0.10, phi_pi 1.5, phi_y 0.125). Shocks: {cmd:shk_rs},
{cmd:shk_d}, {cmd:shk_s}.{p_end}
{phang}{cmd:oilsoe}: a 14-equation oil-exporting small open economy with consumption,
investment, a fiscal rule linked to oil revenue, imports, inflation with exchange-rate
pass-through, a policy rule, the exchange rate, the real exchange rate, the deficit and debt.
It comes with synthetic data and an illustrative calibration; re-estimate on country data.{p_end}
{phang}{cmd:dsa}: public debt dynamics with an effective interest rate, a risk premium and a
fiscal reaction function. It is suited to stochastic debt fan charts.{p_end}
{phang}{cmd:climate}: potential output, quadratic climate damages, emissions intensity,
CO2 concentration and temperature, with a {cmd:policy} decarbonization scenario.{p_end}


{marker examples}{...}
{title:Examples}

{pstd}{ul:Example files} (installed with macsim; each runs offline on the data installed with it){p_end}
{p2colset 9 32 34 2}{...}
{p2col:{cmd:nigeria_model.do}}an estimated model of Nigeria: estimation, validation, WEO targeting, scenarios, fan charts{p_end}
{p2col:{cmd:timeseries_example.do}}VAR, SVAR, VECM and ARDL models imported and checked against {cmd:irf} and {cmd:fcast}{p_end}
{p2col:{cmd:forecast_example.do}}deterministic and stochastic projections, judgement, backtests, tables{p_end}
{p2col:{cmd:policy_example.do}}scenarios, attribution, multipliers, policy targeting and optimal control{p_end}
{p2col:{cmd:international_example.do}}country models linked by trade into a regional model; spillovers{p_end}
{p2col:{cmd:panel_example.do}}a model estimated, projected and shocked for 40 countries; graphs comparing countries{p_end}
{p2col:{cmd:offline_example.do}}your own files imported without internet{p_end}
{p2col:{cmd:bayes_example.do}}Bayesian regression, BVAR and empirical Bayes, for one country and for panels{p_end}
{p2col:{cmd:dsge_example.do}}New Keynesian models; DSGE models estimated by {cmd:dsge} and {cmd:bayes: dsge}, also for panels{p_end}
{p2col:{cmd:io_cge_example.do}}an input-output model and a two-sector CGE model{p_end}
{p2colreset}{...}


{pstd}A model from estimated equations{p_end}
{phang2}{cmd:. regress c y L.c}{p_end}
{phang2}{cmd:. estimates store ec}{p_end}
{phang2}{cmd:. regress i L.y}{p_end}
{phang2}{cmd:. estimates store ei}{p_end}
{phang2}{cmd:. macsim create small}{p_end}
{phang2}{cmd:. macsim estimates ec ei}{p_end}
{phang2}{cmd:. macsim id y = c + i + g}{p_end}
{phang2}{cmd:. tsappend, add(8)}{p_end}
{phang2}{cmd:. replace g = L.g*1.02 if missing(g)}{p_end}
{phang2}{cmd:. macsim addfactor}{p_end}
{phang2}{cmd:. macsim solve}{p_end}

{pstd}Scenario, attribution and fan chart with the oil-exporter template{p_end}
{phang2}{cmd:. macsim template oilsoe, clear}{p_end}
{phang2}{cmd:. macsim addfactor}{p_end}
{phang2}{cmd:. gen poil_lo = poil*0.7}{p_end}
{phang2}{cmd:. macsim scenario slump, override(poil=poil_lo)}{p_end}
{phang2}{cmd:. macsim solve, begin(2025) end(2040)}{p_end}
{phang2}{cmd:. macsim solve, scenario(slump) begin(2025) end(2040)}{p_end}
{phang2}{cmd:. macsim attribute gdp debt, alt(slump) begin(2025) end(2040)}{p_end}
{phang2}{cmd:. macsim stochastic, reps(500) begin(2025) end(2040) seed(1)}{p_end}
{phang2}{cmd:. macsim graph gdp, scenarios(base slump) actual}{p_end}
{phang2}{cmd:. macsim report using results.xlsx, vars(gdp pie debt) scenarios(base slump) pctdev(base) replace}{p_end}

{pstd}Inflation targeting by inverting the policy rule{p_end}
{phang2}{cmd:. gen pitarget_path = 9}{p_end}
{phang2}{cmd:. gen rshift = 0}{p_end}
{pstd}(add {cmd:+ rshift} to the policy-rate equation, then){p_end}
{phang2}{cmd:. macsim scenario hit, target(pie=pitarget_path:rshift)}{p_end}
{phang2}{cmd:. macsim solve, scenario(hit) begin(2025) end(2030)}{p_end}

{pstd}Forward-looking model{p_end}
{phang2}{cmd:. macsim template qpm, clear}{p_end}
{phang2}{cmd:. macsim multiplier, shock(shk_rs) transient begin(1996q1) end(2024q4) vars(ygap pie rs zgap)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:macsim solve}: {cmd:r(b)}, {cmd:r(e)}, {cmd:r(suffix)}, {cmd:r(scenario)}, {cmd:r(method)}.{p_end}
{pstd}{cmd:macsim validate}: {cmd:r(stats)}.{p_end}
{pstd}{cmd:macsim multiplier}: {cmd:r(M)} (periods x variables).{p_end}
{pstd}{cmd:macsim attribute}: {cmd:r(A1)}, {cmd:r(A2)}, ... (one per variable), {cmd:r(groups)}, {cmd:r(solves)}.{p_end}
{pstd}{cmd:macsim explain}: {cmd:r(explain)}.{p_end}
{pstd}{cmd:macsim control}: {cmd:r(path)}, {cmd:r(loss)}, {cmd:r(loss0)}, {cmd:r(iter)}.{p_end}
{pstd}{cmd:macsim stability}: {cmd:r(eig)}, {cmd:r(maxmod)}, {cmd:r(n_unstable)}, {cmd:r(n_unit)}.{p_end}
{pstd}{cmd:macsim sensitivity}: {cmd:r(elast)}, {cmd:r(elast_avg)}.{p_end}
{pstd}{cmd:macsim stochastic}: {cmd:r(reps)}, {cmd:r(failed)}, {cmd:r(n_resid)}.{p_end}
{pstd}{cmd:macsim panel}: {cmd:r(N_units)}, {cmd:r(N_failed)}, {cmd:r(units)}, {cmd:r(failed)}, and {cmd:r(}{it:matrix}{cmd:_}{it:country}{cmd:)}.{p_end}
{pstd}{cmd:macsim backtest}: {cmd:r(backtest)}, {cmd:r(origins)}, {cmd:r(horizon)}.{p_end}
{pstd}{cmd:macsim describe}: {cmd:r(neq)}, {cmd:r(n_endog)}, {cmd:r(n_exog)}, {cmd:r(maxlag)}, {cmd:r(maxlead)}, {cmd:r(endog)}, {cmd:r(exog)}.{p_end}


{marker references}{...}
{title:References}

{phang}Diebold, F. X., and R. S. Mariano. 1995. Comparing predictive accuracy. {it:Journal of Business and Economic Statistics} 13: 253-263.{p_end}
{phang}Arellano, M., and S. Bond. 1991. Some tests of specification for panel data: Monte Carlo evidence and an application to employment equations. {it:Review of Economic Studies} 58: 277-297.{p_end}
{phang}Blundell, R., and S. Bond. 1998. Initial conditions and moment restrictions in dynamic panel data models. {it:Journal of Econometrics} 87: 115-143.{p_end}
{phang}Canay, I. A. 2011. A simple approach to quantile regression for panel data. {it:Econometrics Journal} 14: 368-386.{p_end}
{phang}Driscoll, J. C., and A. C. Kraay. 1998. Consistent covariance matrix estimation with spatially dependent panel data. {it:Review of Economics and Statistics} 80: 549-560.{p_end}
{phang}Fair, R. C. 1984. {it:Specification, Estimation, and Analysis of Macroeconometric Models}. Cambridge, MA: Harvard University Press.{p_end}
{phang}Fair, R. C., and J. B. Taylor. 1983. Solution and maximum likelihood estimation of dynamic nonlinear rational expectations models. {it:Econometrica} 51: 1169-1185.{p_end}
{phang}Doan, T., R. Litterman, and C. Sims. 1984. Forecasting and conditional projection using realistic prior distributions. {it:Econometric Reviews} 3: 1-100.{p_end}
{phang}Gali, J. 2015. {it:Monetary Policy, Inflation, and the Business Cycle}. 2nd ed. Princeton: Princeton University Press.{p_end}
{phang}Harvey, D., S. Leybourne, and P. Newbold. 1997. Testing the equality of prediction mean squared errors. {it:International Journal of Forecasting} 13: 281-291.{p_end}
{phang}Hsiao, C., M. H. Pesaran, and A. K. Tahmiscioglu. 1999. Bayes estimation of short-run coefficients in dynamic panel data models. In {it:Analysis of Panels and Limited Dependent Variable Models}, ed. C. Hsiao, K. Lahiri, L.-F. Lee, and M. H. Pesaran, 268-296. Cambridge: Cambridge University Press.{p_end}
{phang}Laxton, D., P. Isard, H. Faruqee, E. Prasad, and B. Turtelboom. 1998. MULTIMOD Mark III: The core dynamic and steady-state models. IMF Occasional Paper 164.{p_end}
{phang}Litterman, R. B. 1986. Forecasting with Bayesian vector autoregressions: Five years of experience. {it:Journal of Business and Economic Statistics} 4: 25-38.{p_end}
{phang}Pesaran, M. H. 2006. Estimation and inference in large heterogeneous panels with a multifactor error structure. {it:Econometrica} 74: 967-1012.{p_end}
{phang}Pesaran, M. H. 2021. General diagnostic tests for cross-sectional dependence in panels. {it:Empirical Economics} 60: 13-50.{p_end}
{phang}Pesaran, M. H., Y. Shin, and R. P. Smith. 1999. Pooled mean group estimation of dynamic heterogeneous panels. {it:Journal of the American Statistical Association} 94: 621-634.{p_end}
{phang}Pesaran, M. H., and R. Smith. 1995. Estimating long-run relationships from dynamic heterogeneous panels. {it:Journal of Econometrics} 68: 79-113.{p_end}
{phang}Shapley, L. S. 1953. A value for n-person games. In {it:Contributions to the Theory of Games II}, ed. H. W. Kuhn and A. W. Tucker, 307-317. Princeton: Princeton University Press.{p_end}
{phang}Swamy, P. A. V. B. 1970. Efficient inference in a random coefficient regression model. {it:Econometrica} 38: 311-323.{p_end}
{phang}Theil, H., and A. S. Goldberger. 1961. On pure and mixed statistical estimation in economics. {it:International Economic Review} 2: 65-78.{p_end}
{phang}Theil, H. 1966. {it:Applied Economic Forecasting}. Amsterdam: North-Holland.{p_end}


{marker authors}{...}
{title:Authors}

{pstd}Prof. A. A. Kilishi{p_end}
{pstd}Department of Economics, Faculty of Social Sciences, University of Ilorin, Ilorin, Nigeria{p_end}
{pstd}meetkilishi@yahoo.com{p_end}

{pstd}Dr. Yusuf Toyin Yusuf{p_end}
{pstd}Department of Economics and Development Studies, Kwara State University, Malete, Nigeria{p_end}
{pstd}ytoyinyusuf@gmail.com{p_end}

{pstd}Adebiyi Musa Ayodeji{p_end}
{pstd}University of Ilorin, Ilorin, Nigeria{p_end}
{pstd}musa.adebiyi88@gmail.com{p_end}
