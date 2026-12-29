{smcl}
{* *! version 1.0.0 28dec2026}{...}
{vieweralsosee "x13seas_setup" "help x13seas_setup"}{...}
{viewerjumpto "Syntax" "x13seas##syntax"}{...}
{viewerjumpto "Description" "x13seas##description"}{...}
{viewerjumpto "Requirements and data" "x13seas##requirements"}{...}
{viewerjumpto "Options" "x13seas##options"}{...}
{viewerjumpto "Generated variables" "x13seas##generated"}{...}
{viewerjumpto "Examples" "x13seas##examples"}{...}
{viewerjumpto "Stored results" "x13seas##results"}{...}
{viewerjumpto "References" "x13seas##references"}{...}
{title:x13seas — Seasonal adjustment with X-13ARIMA-SEATS}

{phang}
{cmd:x13seas} performs seasonal adjustment of a monthly or quarterly
time series using the U.S. Census Bureau's X-13ARIMA-SEATS program.
SEATS is used by default; X-11 can be selected with the {cmd:x11} option.

{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:x13seas} {it:varname} {ifin}
[{cmd:,} {it:options}]

{p 8 16 2}
{cmd:x13seas_setup}

{pstd}
Run {cmd:x13seas_setup} once to download and install the X-13ARIMA-SEATS
executable. See {help x13seas_setup}.

{marker description}{...}
{title:Description}

{pstd}
{cmd:x13seas} passes a time series and user-specified options to
X-13ARIMA-SEATS, runs the program, and imports the resulting adjusted
series and components into Stata. The command supports automatic or
fixed ARIMA modelling, transformations, regression effects, outlier
detection, user-supplied regressors, forecasts, and a graph comparing
the original and adjusted series.

{marker requirements}{...}
{title:Requirements and data}

{pstd}
The command requires Stata 17 or later and an installed X-13ARIMA-SEATS
executable. If the executable is not already installed, run
{cmd:x13seas_setup}. The data must first be declared using {help tsset}
with a monthly ({cmd:%tm}) or quarterly ({cmd:%tq}) time variable.

{pstd}
The time series must have a continuous sequence of dates over the
estimation sample. If dates are missing, use {help tsfill} as appropriate.
Missing values inside the series are not allowed unless the {cmd:missing}
option is specified. Leading and trailing observations outside the first
and last nonmissing values are excluded from the estimation sample.

{pstd}
For panel data, select one panel at a time using {cmd:if}. The command
does not estimate multiple panels in one call. X-13 is limited by this
implementation to series no longer than 85 years.

{marker options}{...}
{title:Options}

{phang}
{opt x11} specifies the X-11 seasonal adjustment method. By default,
the command uses SEATS.

{phang}
{opt transform(s)} specifies the transformation used by X-13.
Allowed values are {cmd:auto} (the default), {cmd:log}, and {cmd:none}.

{phang}
{opt arima(s)} specifies a fixed ARIMA model. For example,
{cmd:arima("(0 1 1)(0 1 1)")}. If omitted, X-13 automatic model selection
({cmd:automdl}) is used.

{phang}
{opt regvars(s)} specifies regression variables for the X-13 regression
specification. For example, {cmd:regvars(td1coef easter[1])}.

{phang}
{opt aictest(s)} specifies regression effects to test using AIC.
The default is {cmd:td easter}.

{phang}
{opt noaictest} suppresses the automatic AIC test of regression effects.

{phang}
{opt nooutlier} suppresses automatic outlier detection. Outlier detection
is enabled by default.

{phang}
{opt xreg(varlist)} supplies user-defined regressors, such as holiday
indicators. The variables must be numeric and aligned with the time series.

{phang}
{opt xregtype(s)} specifies the type of user-supplied regressors, for
example {cmd:holiday}.

{phang}
{opt forecast(#)} requests forecasts for the specified number of periods.
When a forecast file is produced, the forecast results are returned in
{cmd:r(forecast)}. With {cmd:xreg()}, user-supplied regressor values must
also be available over the forecast horizon; {help tsappend} can be used
to extend the dataset.

{phang}
{opt missing} allows missing observations inside the series to be passed
to X-13 as missing values for internal handling. Without this option,
internal missing values cause an error.

{phang}
{opt add(list)} passes additional X-13 specifications in
{it:spec.argument=value} form. Each specification should be quoted
separately. User-supplied specifications are added after the command's
default specifications and can override them.

{phang}
{opt generate(name)} specifies the prefix used for generated variables.
The default prefix is the input variable name.

{phang}
{opt replace} permits the command to replace generated variables that
already exist. Without {cmd:replace}, the command stops if a generated
variable name already exists.

{phang}
{opt plot} draws a time-series graph of the original variable and the
seasonally adjusted series.

{phang}
{opt savedir(folder)} copies the X-13 working files, including the
specification, report, and output tables, to the specified folder.

{phang}
{opt x13path(path)} specifies the location of the X-13 executable.
The path may identify the executable or a folder containing it.
If omitted, the command checks the global macro {cmd:X13PATH} and then
the {cmd:x13} subdirectory of Stata's PERSONAL directory.

{phang}
{opt nosummary} suppresses the results summary printed by the command.

{marker generated}{...}
{title:Generated variables}

{pstd}
For an input variable {cmd:sales}, the default generated variables are:

{synoptset 20 tabbed}{...}
{synopt:{cmd:sales_final}}Final seasonally adjusted series{p_end}
{synopt:{cmd:sales_trend}}Estimated trend component{p_end}
{synopt:{cmd:sales_seasonal}}Estimated seasonal component{p_end}
{synopt:{cmd:sales_irregular}}Estimated irregular component{p_end}
{synopt:{cmd:sales_adjfac}}Seasonal adjustment factor{p_end}
{synopt:{cmd:sales_outlier}}Identified outlier type (string variable){p_end}
{synoptline}

{pstd}
The prefix can be changed using {cmd:generate(name)}. For example,
{cmd:generate(sa)} creates {cmd:sa_final}, {cmd:sa_trend}, and the
corresponding component variables.

{marker examples}{...}
{title:Examples}

{pstd}Declare monthly data and perform default SEATS adjustment:

{phang2}{cmd:. tsset date, monthly}{p_end}
{phang2}{cmd:. x13seas sales}{p_end}

{pstd}Use X-11 and graph the original and adjusted series:

{phang2}{cmd:. x13seas sales, x11 replace plot}{p_end}

{pstd}Specify a fixed ARIMA model:

{phang2}{cmd:. x13seas sales, arima("(0 1 1)(0 1 1)")}{p_end}

{pstd}Apply a logarithmic transformation:

{phang2}{cmd:. x13seas sales, transform(log)}{p_end}

{pstd}Request 12 forecast periods:

{phang2}{cmd:. x13seas sales, forecast(12)}{p_end}

{pstd}Pass additional X-13 specifications:

{phang2}{cmd:. x13seas sales, replace add("force.type=denton" "x11.seasonalma=s3x5") x11}{p_end}

{pstd}Retain the X-13 output files:

{phang2}{cmd:. x13seas sales, savedir("x13_results")}{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:x13seas} stores the following results in {cmd:r()}:

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(N)}}Number of observations in the estimation sample{p_end}
{synopt:{cmd:r(aicc)}}Corrected Akaike information criterion{p_end}
{synopt:{cmd:r(bic)}}Bayesian information criterion{p_end}
{synopt:{cmd:r(qs)}}QS test statistic for seasonality in the adjusted series{p_end}
{synopt:{cmd:r(qs_p)}}P-value of the QS test{p_end}
{synopt:{cmd:r(arima)}}Selected or specified ARIMA model{p_end}
{synopt:{cmd:r(transform)}}Transformation used{p_end}
{synopt:{cmd:r(method)}}Seasonal adjustment method (SEATS or X11){p_end}
{synopt:{cmd:r(coef)}}Coefficient matrix with estimates, standard errors, z statistics, and p-values, when available{p_end}
{synopt:{cmd:r(forecast)}}Forecast matrix, when forecast output is available{p_end}
{synoptline}

{pstd}
The coefficient matrix contains available ARIMA and regression coefficient
estimates, standard errors, z statistics, and p-values. The forecast matrix
contains the columns read from the X-13 forecast output.

{marker references}{...}
{title:References}

{pstd}
U.S. Census Bureau. {it:X-13ARIMA-SEATS Seasonal Adjustment Program}.
Software and documentation:
{browse "https://www.census.gov/data/software/x13as.html"}.

{pstd}
Sax, C., and D. Eddelbuettel. 2018. Seasonal adjustment by
X-13ARIMA-SEATS in R. {it:Journal of Statistical Software} 87(11): 1–17.
{browse "https://doi.org/10.18637/jss.v087.i11"}.

{pstd}
The command's interface and workflow are modelled on the R package
{cmd:seasonal} by Christoph Sax and co-authors.

{title:Author}

{pstd}
Hamid Adebayo Muili{break}
Email: {browse "mailto:hamidmuili@gmail.com":hamidmuili@gmail.com}

{title:Also see}

{psee}
{help x13seas_setup}, {help tsset}, {help tsfill}, {help tsappend}
