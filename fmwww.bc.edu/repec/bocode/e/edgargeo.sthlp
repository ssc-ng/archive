{smcl}
{* *! version 1.1.0 27dec2026}{...}
{title:Title}

{pstd}
{cmd:edgargeo} {hline 2} Load geographic revenue breakdowns extracted from SEC EDGAR filings

{title:Syntax}

{p 8 17 2}
{cmd:edgargeo}{cmd:,} {opt clear} [{opt ticker(string)} {opt year(#)} {opt line(string)} {opt label(string)}]

{title:Description}

{pstd}
{cmd:edgargeo} loads a bundled snapshot of geographic, segment and
long-lived asset lines extracted from SEC EDGAR Form 10-K, 20-F and 40-F
filings. The snapshot dated 27 December 2026 covers 583 tickers
(581 distinct CIKs) and 27,166 rows (20,062 revenue, 4,005 segment and
3,099 long-lived asset rows) (546 Form 10-K filers, 31 Form 20-F
filers and 6 Form 40-F filers), fiscal years 2016 to 2026. Geography labels are kept exactly as filed and are never merged
into a plain country label, so a label such as Greater China stays Greater
China. Each row keeps its filing accession number so any figure can be
traced back to the filing it came from.

{pstd}
The dataset page, methodology and current downloads are at
{browse "https://metricshour.com/research/datasets/geo-revenue/":company revenue by geography from SEC filings, MetricsHour dataset}.
The archived snapshot is under concept DOI 10.5281/zenodo.24744818.

{pstd}
Source: SEC EDGAR. Licence: MIT.

{title:Options}

{phang}
{opt clear} is required. It confirms that the data in memory may be replaced.

{phang}
{opt ticker(string)} keeps only rows for one company ticker, for example
{opt ticker(AAPL)}.

{phang}
{opt year(#)} keeps only rows for one fiscal year, for example {opt year(2025)}.

{phang}
{opt line(string)} keeps one line type: {cmd:revenue}, {cmd:segment} or
{cmd:long_lived_assets}.

{phang}
{opt label(string)} keeps rows whose geography or segment label contains the
given text, ignoring case, for example {opt label(China)}.

{title:Examples}

{phang}{cmd:. edgargeo, clear}{p_end}
{phang}{cmd:. edgargeo, clear ticker(AAPL) line(revenue)}{p_end}
{phang}{cmd:. edgargeo, clear label(China) year(2025) line(revenue)}{p_end}
{phang}{cmd:. gsort -pct}{p_end}

{title:Author}

{pstd}
Onyedika Nwankwo, MetricsHour. Dataset page:
{browse "https://metricshour.com/research/datasets/geo-revenue/":https://metricshour.com/research/datasets/geo-revenue/}
