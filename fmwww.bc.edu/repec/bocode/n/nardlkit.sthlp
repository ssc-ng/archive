{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
{vieweralsosee "nardlkit_tools" "help nardlkit_tools"}{...}
{vieweralsosee "nardlkit_innov" "help nardlkit_innov"}{...}
{vieweralsosee "nardlkit_protocol" "help nardlkit_protocol"}{...}
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit##syntax"}{...}
{viewerjumpto "Options" "nardlkit##options"}{...}
{viewerjumpto "Dummies and fixed variables" "nardlkit##fixed"}{...}
{viewerjumpto "Description" "nardlkit##description"}{...}
{viewerjumpto "Reading the output" "nardlkit##reading"}{...}
{viewerjumpto "Suggested order of work" "nardlkit##workflow"}{...}
{viewerjumpto "Examples" "nardlkit##examples"}{...}
{viewerjumpto "Stored results" "nardlkit##stored"}{...}
{viewerjumpto "References" "nardlkit##references"}{...}
{viewerjumpto "Also see" "nardlkit##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit} {hline 2}}Nonlinear ARDL models: estimation, tests, multipliers, graphs{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {bf:overview} {c |} {help nardlkit_bounds:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{pstd}Estimation{p_end}

{p 8 16 2}{cmd:nardlkit} {it:depvar} [{it:linear_vars}] {ifin}{cmd:,} {opth asym:metric(varlist)} [{it:options}]{p_end}

{pstd}After estimation{p_end}

{p 8 16 2}{cmd:nardlkit} {it:subcommand} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{helpb nardlkit_bounds:bounds}}F and t bounds tests for a levels relation{p_end}
{synopt:{helpb nardlkit_symmetry:symmetry}}long-run and short-run symmetry tests{p_end}
{synopt:{helpb nardlkit_multipliers:multipliers}}cumulative dynamic multipliers{p_end}
{synopt:{helpb nardlkit_analysis:speed}}periods needed to reach the long run{p_end}
{synopt:{helpb nardlkit_analysis:decompose}}contributions of rises and falls to the level of {it:depvar}{p_end}
{synopt:{helpb nardlkit_analysis:robust}}symmetry over all lag orders, without and with a trend{p_end}
{synopt:{helpb nardlkit_analysis:rolling}}moving-window estimates{p_end}
{synopt:{helpb nardlkit_tools:unitroot}}integration orders: ADF, PP, KPSS, Zivot-Andrews{p_end}
{synopt:{helpb nardlkit_tools:regimes}}number and size of rises and falls{p_end}
{synopt:{helpb nardlkit_tools:threshold}}estimate the point that separates rises from falls{p_end}
{synopt:{helpb nardlkit_tools:adjustment}}error correction above and below the long run{p_end}
{synopt:{helpb nardlkit_tools:causality}}what moves {it:depvar}, and does it feed back?{p_end}
{synopt:{helpb nardlkit_protocol:protocol}}is the asymmetry only a drift? full diagnostic protocol{p_end}
{synopt:{helpb nardlkit_protocol:drift}}drift benchmark{p_end}
{synopt:{helpb nardlkit_innov:innov}}distributed lags on signed innovations{p_end}
{synopt:{helpb nardlkit_innov:lp}}local projections on signed innovations{p_end}
{synopt:{helpb nardlkit_diagnostics:diagnostics}}residual diagnostics and CUSUM{p_end}
{synopt:{helpb nardlkit_diagnostics:compare}}one step against two steps, and the symmetry specifications{p_end}
{synopt:{helpb nardlkit_diagnostics:lags}}ranking of the lag orders{p_end}
{synopt:{helpb nardlkit_diagnostics:partial}}create the partial sums{p_end}
{synopt:{helpb nardlkit_diagnostics:cv}}simulate critical values (no model needed){p_end}
{synopt:{helpb nardlkit_simulate:simulate}}data from the designs of the papers (no model needed){p_end}

{pstd}Subcommands can be abbreviated to two letters or more. The data must be {helpb tsset} as one time series, and the sample cannot have gaps.{p_end}

{marker options}{...}
{title:Options}

{synoptset 30}{...}
{synopt:{opth asym:metric(varlist)}}one or more variables, each split into positive and negative partial sums; required{p_end}
{synopt:{opt lag:s(p q [qz])}}fixed lag orders; {it:qz} is for the linear variables{p_end}
{synopt:{opt maxl:ags(p q [qz])}}largest orders in the search; default 4{p_end}
{synopt:{opt ic(aic|bic)}}criterion for the search; default {cmd:aic}{p_end}
{synopt:{opt gets(alpha)}}general-to-specific: drop differenced terms with p > alpha{p_end}
{synopt:{opt case(1-5)}}deterministic terms, as in Pesaran, Shin, and Smith (2001); default 3{p_end}
{synopt:{opt two:step}}two-step estimator; cases 3 and 5 only{p_end}
{synopt:{opt first(fm|ols)}}first step by fully modified OLS (default) or OLS{p_end}
{synopt:{opt lr:symmetric}}impose long-run symmetry{p_end}
{synopt:{opt sr:symmetric(type)}}impose short-run symmetry: {cmd:additive} or {cmd:pairwise}{p_end}
{synopt:{opth fix:ed(varlist)}}dummies and other fixed terms, in levels and without lags; factor variables allowed{p_end}
{synopt:{opth exog(varlist)}}extra stationary regressors, short-run equation only{p_end}
{synopt:{opt com:pare}}also show the one-step and two-step estimates side by side; cases 3 and 5{p_end}
{synopt:{opt thr:eshold(#|mean)}}split the changes at {it:#} or at their mean; default 0{p_end}
{synopt:{opt vce(type)}}{cmd:ols}, {cmd:robust}, {cmd:hac} [{it:#}] (Newey-West; {cmd:newey} is a synonym) or {cmd:bootstrap} [{cmd:,} {opt r:eps(#)} {opt bt:ype(iid|wild|block)} {opt bl:ock(#)} {opt seed(#)}]{p_end}
{synopt:{opt bw:idth(#)}}lag of the long-run covariance in the first step{p_end}
{synopt:{opt pib:artlett}}Bartlett weights in the one-sided long-run covariance{p_end}
{synopt:{opth gen:erate(name)}}save the partial sums with this prefix{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synopt:{opt notab:le}}no output{p_end}

{pstd}Orders: {opt lags(p q)} means lags 1 to {it:p}-1 of the differenced {it:depvar} and lags 0 to {it:q}-1 of the differenced partial sums.
Cases: 1 none, 2 restricted constant, 3 constant, 4 constant and restricted trend, 5 constant and trend.{p_end}

{marker fixed}{...}
{title:Dummies and fixed variables}

{pstd}
{opt fixed()} is for terms that are not decomposed, differenced or lagged: crisis or policy dummies, seasonal dummies ({cmd:fixed(i.quarter)}), regime indicators. They enter the error-correction equation in levels. With {opt twostep} they also enter the first step, next to the constant, so that both estimators describe the same model.{p_end}

{pstd}
A characteristic that never changes in the sample, such as the gender of the group behind the series, equals a constant. In a single time series its effect cannot be separated from the intercept, so it is left out with a note. To compare groups, fit the model to each group's series. A dummy that is on only in the observations lost to lags is left out too.{p_end}

{pstd}
{opt fixed()} versus {opt exog()}: use {opt fixed()} for deterministic terms and {opt exog()} for random stationary regressors.{p_end}

{pstd}
{ul:Bounds tests}: the simulated critical values ignore {opt fixed()}. One-off and seasonal dummies do no harm; with a step dummy use {cmd:nardlkit bounds, bootstrap()}, which keeps the dummy in every sample. The articles do not treat dummies; placing them with the deterministic terms is a choice of this package. {cmd:nardlkit innov} and {cmd:nardlkit lp} do not use {opt fixed()}.{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:nardlkit} fits the nonlinear autoregressive distributed lag (NARDL) model of Shin, Yu, and Greenwood-Nimmo (2014). Each variable in {opt asymmetric()} is split into the running sum of its increases, {it:x_p}, and of its decreases, {it:x_n}, and each part has its own long-run and short-run effect.{p_end}

{pstd}
{ul:One step} (default): the error-correction equation is estimated by OLS and the long-run coefficients are -theta/rho, with delta-method standard errors.{p_end}

{pstd}
{ul:Two steps} ({opt twostep}): the long-run relation is estimated first by fully modified OLS on a reparameterized equation that avoids the singularity of the one-step problem; the dynamics follow by OLS, given the first-step residual (Cho, Greenwood-Nimmo, and Shin 2026).{p_end}

{pstd}
{ul:Trend} ({cmd:case(5)}): OLS stays consistent and mixed normal with a time trend (Cho 2026). A trend also protects the symmetry test when {it:depvar} drifts for reasons unrelated to {it:x} (Golitsis and Szamosi 2026).{p_end}

{marker reading}{...}
{title:Reading the output}

{pstd}
{ul:Long-run coefficients}: effect on the level of {it:depvar} of a permanent one-unit rise ({it:x_p}) and, with the sign of the change, of a fall ({it:x_n}). A coefficient of 0.9 on {it:x_n} means that a one-unit fall lowers {it:depvar} by 0.9.{p_end}

{pstd}
{ul:Adjustment coefficient}: share of the gap to the long run closed each period; it should lie between -2 and 0. Its t ratio is the bounds t statistic and does not follow the usual t table: use {helpb nardlkit_bounds:nardlkit bounds}.{p_end}

{marker workflow}{...}
{title:Suggested order of work}

{phang}1. Fit the model and check it: {cmd:nardlkit diagnostics}.{p_end}
{phang}2. Test for a levels relation: {cmd:nardlkit bounds, bootstrap(999)}.{p_end}
{phang}3. Check that the asymmetry is not a drift: {cmd:nardlkit protocol}. If it is, refit with {cmd:case(5)}.{p_end}
{phang}4. Test symmetry: {cmd:nardlkit symmetry, bootstrap(999)}, then {cmd:nardlkit robust}.{p_end}
{phang}5. Show the adjustment: {cmd:nardlkit multipliers}, {cmd:nardlkit speed}, {cmd:nardlkitplot all}.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit bounds, bootstrap(999) seed(1)}{p_end}
{phang2}{cmd:. nardlkit symmetry, bootstrap(999) seed(1)}{p_end}
{phang2}{cmd:. nardlkitplot all, export(dashboard)}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x) twostep}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x) vce(hac) compare}{p_end}
{phang2}{cmd:. generate crisis = inrange(t, 80, 90)}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x) fixed(crisis)}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x) case(5) vce(hac)}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x) lrsymmetric srsymmetric(additive)}{p_end}

{pstd}A longer tour is in {cmd:nardlkit_example.do} ({cmd:net get nardlkit}).{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:e(N)}}observations used{p_end}
{synopt:{cmd:e(N_span)}}length of the sample span{p_end}
{synopt:{cmd:e(p), e(q), e(qz)}}lag orders{p_end}
{synopt:{cmd:e(case)}}deterministic case{p_end}
{synopt:{cmd:e(rss), e(r2), e(r2_a), e(rmse)}}fit{p_end}
{synopt:{cmd:e(ll), e(aic), e(bic)}}likelihood and criteria{p_end}
{synopt:{cmd:e(df_r), e(k_par)}}degrees of freedom, parameters{p_end}
{synopt:{cmd:e(tmin), e(tmax)}}first and last period{p_end}
{synopt:{cmd:e(hac_lag)}}HAC lag, if used{p_end}
{synopt:{cmd:e(tau2)}}first-step long-run variance (two-step){p_end}

{pstd}{ul:Macros}{p_end}
{synoptset 24}{...}
{synopt:{cmd:e(depvar), e(asymvars)}}variables{p_end}
{synopt:{cmd:e(linvars), e(exogvars), e(fixedvars)}}variables{p_end}
{synopt:{cmd:e(method), e(vcetype)}}estimator and variance{p_end}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:e(b), e(V)}}error-correction equation{p_end}
{synopt:{cmd:e(b_lr), e(V_lr)}}long-run coefficients{p_end}
{synopt:{cmd:e(ic)}}criteria of the lag search{p_end}

{marker references}{...}
{title:References}

{phang}Cho, J. S. 2026. Estimation and inference of nonlinear autoregressive distributed lag models with time trend by ordinary least squares. {it:Econometric Theory}. doi 10.1017/S0266466626100590{p_end}

{phang}Cho, J. S., M. Greenwood-Nimmo, and Y. Shin. 2026. Two-step nonlinear ARDL estimation: Theory and application. Working paper, March 2026.{p_end}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{phang}Pesaran, M. H., Y. Shin, and R. J. Smith. 2001. Bounds testing approaches to the analysis of level relationships. {it:Journal of Applied Econometrics} 16: 289-326.{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit_bounds}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
