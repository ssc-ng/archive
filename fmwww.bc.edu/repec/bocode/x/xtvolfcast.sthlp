{smcl}
{* *! version 1.0.0  09dec2026}{...}
{vieweralsosee "xtvol" "help xtvol"}{...}
{title:Title}

{phang}
{bf:xtvolfcast} {hline 2} Panel volatility forecasts


{title:Syntax}

{p 8 16 2}
{cmd:xtvolfcast} {newvar} {cmd:,} {opt step:s(#)} [{opt rep:s(#)} {opt seed(#)}]

{p 8 16 2}
{cmd:xtvolfcast} {it:stub} {cmd:,} {opt step:s(#)} {opt int:ervals} [{opt path:s(#)} {opt l:evel(#)} {opt alp:ha(#)} {opt seed(#)}]

{p 8 16 2}
{cmd:xtvolfcast} {newvar} {cmd:,} {opt hold:out(#)} [{opt ref:it(#)} {opt var(newvar)} {opt alp:ha(#)}]


{title:Description}

{pstd}
{cmd:xtvolfcast} produces conditional-variance forecasts after any {helpb xtvol} family model.
{pstd}
With {cmd:steps(}{it:#}{cmd:)}, {it:#} observations are appended to every panel with {helpb tsappend} and filled
with 1- to {it:#}-step-ahead forecasts from the end of the estimation sample. GARCH and GJR forecasts are
computed exactly by iterating the expected variance; for all other models they are averages over
{cmd:reps()} simulated paths. Variance regressors and transition variables are held at their last values.
{pstd}
With {cmd:holdout(}{it:#}{cmd:)}, the last {it:#} periods are a pseudo out-of-sample period: the model is
re-estimated on the earlier data (and again every {cmd:refit()} periods with an expanding window) and
one-step-ahead forecasts are produced for each hold-out observation. {cmd:var()} also stores the
one-step-ahead Value-at-Risk at level {cmd:alpha()}, using the normal or Student t quantile.
Evaluate the forecasts with {helpb xtvoleval}.
{pstd}
With {cmd:intervals}, {cmd:xtvolfcast} computes bootstrap forecast intervals following Pascual, Romo and
Ruiz (2006). It needs a model fitted with {cmd:vce(bootstrap)} ({cmd:type(residual)}), whose parameter
draws are in {cmd:e(b_boot)}. For every draw b*, the variance recursion is run on the {it:original} data
up to the last estimation period, so that h(T+1)* is anchored to the observed history; {cmd:paths()}
future paths are then simulated with resampled standardized residuals (dates drawn jointly for all
panels; moving blocks if the bootstrap used {cmd:scheme(block)}). The intervals therefore reflect both
parameter uncertainty and future shocks. Seven variables are created: {it:stub} (mean forecast of h),
{it:stub}{cmd:_lo} and {it:stub}{cmd:_hi} ({cmd:level()}% interval for h), {it:stub}{cmd:_ylo} and
{it:stub}{cmd:_yhi} (interval for the return y), {it:stub}{cmd:_var} (Value-at-Risk, the {cmd:alpha()}
quantile of y) and {it:stub}{cmd:_es} (expected shortfall, the mean of y below the VaR). Return
forecasts include the conditional mean (fixed effects, regressors held at their last values and the
in-mean term).


{title:Options}

{phang}{opt steps(#)} forecast horizon.{p_end}
{phang}{opt reps(#)} simulated paths; default 500.{p_end}
{phang}{opt holdout(#)} number of final periods held out.{p_end}
{phang}{opt refit(#)} re-estimate every {it:#} periods; default: estimate once.{p_end}
{phang}{opt var(newvar)} store the one-step VaR; {opt alpha(#)} its level, default 0.05.{p_end}
{phang}{opt seed(#)} random-number seed.{p_end}
{phang}{opt intervals} bootstrap forecast intervals, VaR and expected shortfall (requires {opt steps()}).{p_end}
{phang}{opt paths(#)} simulated paths per bootstrap draw; default 20.{p_end}
{phang}{opt level(#)} confidence level of the intervals; default {cmd:c(level)}.{p_end}


{title:Examples}

{phang2}{cmd:. xtvol r, model(gjr) vfe}{p_end}
{phang2}{cmd:. xtvolfcast hf, steps(10)}{p_end}
{phang2}{cmd:. xtvolfcast h1, holdout(250) refit(50) var(var5)}{p_end}
{phang2}{cmd:. gen e2 = r^2}{p_end}
{phang2}{cmd:. xtvoleval h1, proxy(e2)}{p_end}
{phang2}{cmd:. xtvoleval, var(var5) return(r) alpha(.05)}{p_end}
{phang2}{cmd:. xtvol r, model(gjr) vfe vce(bootstrap, reps(999) seed(1))}{p_end}
{phang2}{cmd:. xtvolfcast hb, steps(10) intervals paths(20) alpha(.01)}{p_end}


{title:References}

{phang}Pascual, L., J. Romo and E. Ruiz. 2006. Bootstrap prediction for returns and volatilities in GARCH
models. {it:Computational Statistics and Data Analysis} 50: 2293-2312.{p_end}

{phang}West, K. D. 1996. Asymptotic inference about predictive ability. {it:Econometrica} 64: 1067-1084.{p_end}


{title:Authors}

{pstd}Muktar Sabi Adamu{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:muktar.adamu@kwasu.edu.ng":muktar.adamu@kwasu.edu.ng}{p_end}

{pstd}Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
