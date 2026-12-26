{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "ardl3" "help ardl3"}{...}
{vieweralsosee "ardl3_bounds" "help ardl3_bounds"}{...}
{vieweralsosee "ardl3_cases" "help ardl3_cases"}{...}
{vieweralsosee "ardl3_longrun" "help ardl3_longrun"}{...}
{vieweralsosee "ardl3_lags" "help ardl3_lags"}{...}
{vieweralsosee "ardl3_order" "help ardl3_order"}{...}
{vieweralsosee "ardl3_cv" "help ardl3_cv"}{...}
{vieweralsosee "ardl3_simulate" "help ardl3_simulate"}{...}
{vieweralsosee "ardl3_postestimation" "help ardl3_postestimation"}{...}
{vieweralsosee "ardl3plot" "help ardl3plot"}{...}
{vieweralsosee "ardl3_methods" "help ardl3_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "ardl3_power##syntax"}{...}
{viewerjumpto "Description" "ardl3_power##description"}{...}
{viewerjumpto "Remarks" "ardl3_power##remarks"}{...}
{viewerjumpto "Examples" "ardl3_power##examples"}{...}
{viewerjumpto "Stored results" "ardl3_power##stored"}{...}
{viewerjumpto "References" "ardl3_power##references"}{...}
{viewerjumpto "Also see" "ardl3_power##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:ardl3 power} {hline 2}}How often would the tests detect a relation?{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help ardl3:overview} {c |} {help ardl3_bounds:bounds} {c |} {help ardl3_cases:cases} {c |} {help ardl3_longrun:long run} {c |} {help ardl3_lags:lags and diagnostics} {c |} {help ardl3_order:integration} {c |} {bf:power} {c |} {help ardl3_cv:critical values} {c |} {help ardl3_simulate:simulate} {c |} {help ardl3_postestimation:postestimation} {c |} {help ardl3plot:graphs} {c |} {help ardl3_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:ardl3 power} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{opt o:bs(numlist)}}sample sizes; default T, 2T and 4T{p_end}
{synopt:{opt adj:ustment(numlist)}}adjustment coefficients, negative; default the estimate{p_end}
{synopt:{opt noeq:uilibrium}}{it:depvar} I(0) with no relation to the regressors{p_end}
{synopt:{opt xp:rocess(type)}}{cmd:auto} (default), {cmd:levels} or {cmd:differences}: how the regressors are modelled{p_end}
{synopt:{opt des:ign(#)}}0 to 12: a design of the article instead of your model{p_end}
{synopt:{opt case(#)}, {opt k(#)}}with {opt design()}: case, default 2, and number of regressors for design 0{p_end}
{synopt:{opt pub:lished}}use the published Fx values where they exist{p_end}
{synopt:{opt r:eps(#)}}samples; default 1000{p_end}
{synopt:{opt cvr:eps(#)}}draws for the critical values; default 5000{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}

{marker description}{...}
{title:Description}

{pstd}
Without {opt design()}, samples are generated from the fitted model with resampled residuals, and the three tests are applied to each. The table shows how often each one rejects at 5%, all three together, and F-theta with and without the other two. If your tests did not reject and the power at your sample size is low, the sample is too short to conclude.{p_end}

{pstd}
This use on a fitted model is an extension that the article suggests as a check (its note 31). With {opt design()}, the command simulates the designs of the article: design 0 is that of Table 4 (independent I(0) variables), designs 1 to 12 those of Table 5.{p_end}

{marker remarks}{...}
{title:Remarks}

{pstd}
{opt adjustment()} rescales the adjustment and keeps the long-run coefficients. With {opt noequilibrium}, Fxy and ty should reject, because {it:depvar} is I(0), while Fx should not: this shows on your own model why the third test is needed. In case 2 the intercept is then also zero, since it belongs to the null of Fx.{p_end}

{pstd}
{bf:Table 6 of the article.} {cmd:ardl3} reproduces its rows for DGP 1, but for DGPs 2 to 12 the parameters printed in Table 5 give lower power than the article reports: for DGP 2, case 4, T = 100 and the upper bound, 0.30 against 0.46. A separate program written in Python gives the same rates as {cmd:ardl3}. The critical values and the tests are not affected.{p_end}

{pstd}
Each regressor is modelled by an autoregression, in levels or in differences; {cmd:auto} decides with an ADF test.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. ardl3 simulate, design(2) obs(200) seed(5) clear}{p_end}
{phang2}{cmd:. ardl3 y x, case(2)}{p_end}
{phang2}{cmd:. ardl3 power, obs(50 100 200) seed(1)}{p_end}
{phang2}{cmd:. ardl3 power, obs(50 100 200) noequilibrium seed(1)}{p_end}
{phang2}{cmd:. ardl3 power, design(2) case(2) obs(100) published reps(5000) seed(1)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(rates)}}one row per sample size and adjustment: rejection rates{p_end}

{marker references}{...}
{title:References}

{phang}Stewart, C. 2025. Demonstrating that the autoregressive distributed lag bounds test can detect a long-run levels relationship when the dependent variable is I(0). {it:Econometrics} 13(4), 39. doi 10.3390/econometrics13040039{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb ardl3}, {helpb ardl3_bounds}, {helpb ardl3_cases}, {helpb ardl3_longrun}, {helpb ardl3_lags}, {helpb ardl3_order}, {helpb ardl3_cv}, {helpb ardl3_simulate}, {helpb ardl3_postestimation}, {helpb ardl3plot}, {helpb ardl3_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
