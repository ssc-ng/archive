
{smcl}
{* *! version 0.2.2 14dec2026}{...}
{title:quadmatch -- Quadratic-match temporal disaggregation}

{pstd}
{cmd:quadmatch} converts lower-frequency time-series data into higher-frequency
series using a quadratic-match temporal disaggregation procedure. It supports
both sum and average temporal aggregation constraints.

{title:Syntax}

{p 8 15 2}
{cmd:quadmatch} {varlist} {ifin}{cmd:,}
{opt datevar(varname)}
{opt to(frequency)}
[{opt from(frequency)} {opt method(string)}
{opt weekday(string)} {opt newdate(name)} {opt clear}]

{title:Description}

{pstd}
{cmd:quadmatch} converts annual, quarterly or monthly data into higher-frequency
quarterly, monthly or weekly data. It implements the quadratic-match approach
also available in the Python package {it:quadmatch}.

{pstd}
The command supports two aggregation constraints:

{p 8 12 2}
{cmd:method(sum)} ensures that the high-frequency observations sum to the
corresponding low-frequency observation. This is appropriate for flow variables
such as expenditure, investment and production.

{p 8 12 2}
{cmd:method(average)} ensures that the average of the high-frequency
observations equals the corresponding low-frequency observation. This is
appropriate for rates, ratios and index levels.

{pstd}
The command replaces the dataset in memory with the resulting high-frequency
dataset. The output contains a date variable, named {cmd:date} by default,
and the disaggregated series with their original variable names.

{title:Supported frequency conversions}

{pstd}
The following conversions are supported:

{p2colset 12 28 30 2}
{p2col:Source frequency}Destination frequency{p_end}
{p2line}
{p2col:Annual}Quarterly, monthly or weekly{p_end}
{p2col:Quarterly}Monthly or weekly{p_end}
{p2col:Monthly}Weekly{p_end}
{p2line}
{p2colreset}

{title:Options}

{phang}
{opt datevar(varname)} specifies the variable containing the dates of the
low-frequency observations. The variable must be numeric. For annual data,
it should contain calendar years (for example, 2000). Quarterly dates should
use Stata's {cmd:%tq} format, and monthly dates should use {cmd:%tm}.
Daily dates in Stata's {cmd:%td} format are also accepted and converted to
the corresponding year, quarter or month.

{phang}
{opt to(frequency)} specifies the destination frequency. Allowed values are
{cmd:quarterly}, {cmd:monthly} and {cmd:weekly}. Short forms such as
{cmd:q}, {cmd:m} and {cmd:w} are also accepted.

{phang}
{opt from(frequency)} specifies the source frequency. Allowed values are
{cmd:annual}, {cmd:quarterly} and {cmd:monthly}. The default is {cmd:annual}.
Short forms are also accepted.

{phang}
{opt method(string)} specifies the aggregation constraint. {cmd:sum} requires
the high-frequency observations to sum to the low-frequency value, whereas
{cmd:average} requires their average to equal the low-frequency value.
The default is {cmd:sum}. The alternatives {cmd:avg} and {cmd:mean} are
accepted as abbreviations for {cmd:average}.

{phang}
{opt weekday(string)} specifies the weekday for weekly output. Accepted
values include {cmd:SUN}, {cmd:MON}, {cmd:TUE}, {cmd:WED}, {cmd:THU},
{cmd:FRI} and {cmd:SAT}. This option is only available with
{cmd:to(weekly)}. If omitted, the weekday of the first day of the first
source period is used.

{phang}
{opt newdate(name)} specifies the name of the output date variable.
The default is {cmd:date}.

{phang}
{opt clear} allows the command to replace data in memory when Stata detects
unsaved changes. The command replaces the dataset in memory regardless of
whether this option is specified. Save the original data before running
{cmd:quadmatch} if they are needed later.

{title:Data requirements and notes}

{pstd}
The observations must represent consecutive source periods, with no gaps or
repeated dates. The command sorts the observations chronologically before
performing the disaggregation.

{pstd}
At least three source observations are required. The series being
disaggregated must not contain missing values.

{pstd}
For weekly disaggregation, the number of weekly observations may differ
across source periods because calendar periods do not contain an identical
number of weeks. Depending on the selected weekday, a year may contain
52 or 53 weekly dates, a quarter 13 or 14, and a month 4 or 5.

{pstd}
The resulting dataset is declared as a time series using {cmd:tsset}.
Quarterly output uses the {cmd:%tq} date format, monthly output uses
{cmd:%tm}, and weekly output uses daily dates ({cmd:%td}) with a
seven-day interval.

{title:Examples}

{pstd}Annual data to quarterly data, preserving annual totals:

{phang2}{cmd:. import excel "my_data.xlsx", firstrow clear}

{phang2}{cmd:. quadmatch fdi gdp, datevar(year) to(quarterly) method(sum) clear}

{pstd}Annual data to monthly data, preserving annual averages:

{phang2}{cmd:. import excel "my_data.xlsx", firstrow clear}

{phang2}{cmd:. quadmatch fdi gdp, datevar(year) to(monthly) method(average) clear}

{pstd}Annual data to weekly data, using Sundays:

{phang2}{cmd:. import excel "my_data.xlsx", firstrow clear}

{phang2}{cmd:. quadmatch fdi gdp, datevar(year) to(weekly) weekday(SUN) clear}

{pstd}Quarterly data to monthly data:

{phang2}{cmd:. quadmatch x, datevar(qdate) from(quarterly) to(monthly) clear}

{pstd}Monthly data to weekly data:

{phang2}{cmd:. quadmatch x, datevar(mdate) from(monthly) to(weekly) clear}

{title:Author}

Muili Hamid Adebayo

Email: {browse "mailto:hamidmuili@gmail.com":hamidmuili@gmail.com}

Python implementation:
{browse "https://github.com/bayolad004/quadmatch":quadmatch on GitHub}
