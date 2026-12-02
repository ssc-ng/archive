{smcl}
{* *! version 5.0.0  17nov2026}{...}
{vieweralsosee "[D] import delimited" "help import delimited"}{...}
{vieweralsosee "[D] reshape" "help reshape"}{...}
{viewerdialog eurostatuse "dialog eurostatuse"}{...}
{viewerjumpto "Syntax" "eurostatuse##syntax"}{...}
{viewerjumpto "Description" "eurostatuse##description"}{...}
{viewerjumpto "Options" "eurostatuse##options"}{...}
{viewerjumpto "Remarks" "eurostatuse##remarks"}{...}
{viewerjumpto "Examples" "eurostatuse##examples"}{...}
{viewerjumpto "Stored results" "eurostatuse##results"}{...}
{viewerjumpto "Install" "eurostatuse##install"}{...}
{viewerjumpto "Authors" "eurostatuse##authors"}{...}
{title:Title}

{phang}
{bf:eurostatuse} {hline 2} Import Eurostat data into Stata


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:eurostatuse} {it:table_code} [{cmd:,} {it:options}]

{phang}
{it:table_code} is the code of one Eurostat table, e.g. {cmd:nama_10_gdp}. Capitalisation does not matter.

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Main}
{synopt:{opt long}}reshape to long format (one row per period){p_end}
{synopt:{opt nolabel}}do not add value-label variables{p_end}
{synopt:{opt noflags}}do not create flag variables{p_end}
{synopt:{opt clear}}replace the data in memory{p_end}
{synopt:{opt save}}save the result as {it:table_code}{cmd:.dta}{p_end}

{syntab:Select data}
{synopt:{opt start(period)}}first period to keep{p_end}
{synopt:{opt end(period)}}last period to keep{p_end}
{synopt:{opt geo(codes)}}countries or regions to keep{p_end}
{synopt:{opt keepdim(values)}}values of other dimensions to keep{p_end}

{syntab:Output}
{synopt:{opt stub(name)}}prefix of the value variables; default is {it:table_code}{p_end}
{synopt:{opt fast}}reshape with {cmd:greshape} (requires {cmd:gtools}){p_end}

{syntab:Download and import}
{synopt:{opt compressed}}download the compressed (.gz) table and decompress it{p_end}
{synopt:{opt 7zip(path)}}path to 7-zip on Windows; implies {opt compressed}{p_end}
{synopt:{opt altimport}}alternative import using a shell command{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
The dialog box: {stata db eurostatuse}.


{marker description}{...}
{title:Description}

{pstd}
{cmd:eurostatuse} downloads a table from the Eurostat database and turns it into a
Stata dataset. It displays the title, last update and time coverage of the table,
splits the values from their flags, adds labels to the codes of each dimension,
optionally reshapes the data to long format and creates a Stata date variable.

{pstd}
Use the code shown between brackets after the table title in the Eurostat
{browse "https://ec.europa.eu/eurostat/data/database":data navigation tree},
or in the {browse "https://ec.europa.eu/eurostat/databrowser/bulk?lang=en":bulk download listing}.
Do not add a file extension.


{marker options}{...}
{title:Options}

{dlgtab:Main}

{phang}
{opt long} reshapes the data to long format: one row per combination of
dimensions and period. The default is wide, with one variable per period.
For very large tables, select data first or use {opt fast}.

{phang}
{opt nolabel} does not add the {it:dimension}{cmd:_label} variables with the
descriptions of the codes. This is faster and keeps the dataset small. Variable
labels are still added.

{phang}
{opt noflags} does not create the {cmd:flags_}{it:*} variables. Eurostat flags
are notes attached to a value (see {help eurostatuse##flags:Remarks}).

{phang}
{opt clear} clears the data in memory before importing. Without it,
{cmd:eurostatuse} refuses to run when the data in memory have changed since
they were last saved.

{phang}
{opt save} saves the result as {it:table_code}{cmd:.dta} (lower case) in the
working directory, replacing an existing file.

{dlgtab:Select data}

{pstd}
Selecting data reduces processing time considerably for large tables.

{phang}
{opt start(period)} and {opt end(period)} set the first and last period to keep.
Use the period codes of the table, e.g. yearly {cmd:2008}, half-yearly {cmd:2009S2},
quarterly {cmd:2010Q3}, monthly {cmd:2011M04} or {cmd:2011-04}, daily {cmd:2012-03-15}.
A year selects all periods of that year: {cmd:start(2010) end(2012)} on monthly data
keeps 2010M1 to 2012M12. Either option may be omitted. A period that is not found
is ignored with a note.

{phang}
{opt geo(codes)} keeps the listed countries or regions. Separate codes with a
space and do not use quotes, e.g. {cmd:geo(BE DE FR NL)}. Aggregates such as
{cmd:EU27_2020} or {cmd:EA20} and NUTS regions such as {cmd:BE10} can be used.
See {help eurostatuse##geo:the list of codes} below.

{phang}
{opt keepdim(values)} keeps values of the other dimensions (all dimensions
except {cmd:geo} and {cmd:freq}). Separate values within a dimension with a
space and separate dimensions with a semicolon. Dimensions need not be named
and their order does not matter. For example, {cmd:keepdim(PC_ACT; SA; T; TOTAL)}
selects the unit, the seasonal adjustment, the sex and the age group. Codes are
case-insensitive.

{dlgtab:Output}

{phang}
{opt stub(name)} sets the prefix of the value variables. By default, this is the
table code, e.g. {cmd:nama_10_gdp2020} in wide format or {cmd:nama_10_gdp} in long
format. With {cmd:stub(y)}, these become {cmd:y2020} and {cmd:y}; the flag
variables follow ({cmd:flags_y2020}, {cmd:flags_y}). Use it when long table codes
make variable names exceed 32 characters.

{phang}
{opt fast} uses {cmd:greshape} from the {cmd:gtools} package for the reshape
to long format, which is much faster for large tables. If {cmd:greshape} is not
installed or does not work, {cmd:reshape} is used. Install it with
{stata ssc install gtools}. Only relevant with {opt long}.

{dlgtab:Download and import}

{phang}
{opt compressed} downloads the compressed table and decompresses it with a shell
command: {cmd:gunzip} on macOS and Linux, 7-zip on Windows. The compressed file
is about four times smaller and downloads correspondingly faster, which matters for
large tables (e.g. {cmd:prc_hicp_midx}: 15 MB instead of 63 MB). If decompression
fails, the uncompressed table is downloaded instead. The option {opt uncompressed} of earlier versions is still accepted;
it is now the default.

{phang}
{opt 7zip(path)} sets the full path to the 7-zip executable on Windows, e.g.
{cmd:7zip(D:/Apps/7-Zip/7z.exe)}. The default is C:\Program Files\7-Zip\7zG.exe.
It implies {opt compressed}.

{phang}
{opt altimport} replaces the commas in the table by tabs with a shell command
({cmd:tr} on macOS and Linux, PowerShell on Windows) before importing. The result
is the same as the default import; use it if the default import fails.


{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:Structure of the result.} Each dimension of the table (e.g. {cmd:freq},
{cmd:unit}, {cmd:geo}) becomes a string variable, followed by its label variable
{it:dimension}{cmd:_label}. In wide format, each period becomes a variable
{it:stub}{it:period}, e.g. {cmd:une_rt_m2020m1}, labelled with the original
Eurostat period, followed by its flag variable. In long format, the period is in
{cmd:time} and the value in {it:stub}. The title of the table is the dataset label.

{pstd}
{bf:Time variable.} In long format, {cmd:time} is a Stata date when the table
has a single frequency: a year (annual), %th (half-yearly), %tq (quarterly),
%tm (monthly), %tw (weekly) or %td (daily). For tables with mixed frequencies,
or periods Stata cannot represent (e.g. week 53), {cmd:time} remains a string.

{marker flags}{...}
{pstd}
{bf:Flags.} Missing values are shown as {cmd::} by Eurostat and become Stata
missing values. Flags are kept as text, e.g.
{cmd:b} break in time series,
{cmd:c} confidential,
{cmd:d} definition differs,
{cmd:e} estimated,
{cmd:f} forecast,
{cmd:n} not significant,
{cmd:p} provisional,
{cmd:r} revised,
{cmd:s} Eurostat estimate,
{cmd:u} low reliability,
{cmd:z} not applicable.
A value can have several flags, e.g. {cmd:bp}.

{pstd}
{bf:Downloads.} Tables and labels are downloaded to temporary files, so nothing
is written to the working directory unless {opt save} is specified. Behind a proxy,
see {browse "https://www.stata.com/support/faqs/web/common-connection-error-messages/"}.

{marker geo}{...}
{pstd}
{bf:Country codes.} Eurostat uses these codes in {opt geo()}:

{p 8}Table: Geographical aggregates and country codes{p_end}
{col 9}{dup 66:{c -}}
{col 9}Aggregates
{col 9}{bf:EU27_2020}{col 20}European Union (27 countries, from 2020)
{col 9}{bf:EU28}{col 20}European Union (28 countries, 2013-2020)
{col 9}{bf:EU}{col 20}European Union (changing composition)
{col 9}{bf:EA20}{col 20}Euro area (20 countries, from 2023)
{col 9}{bf:EA19}{col 20}Euro area (19 countries, 2015-2022)
{col 9}{bf:EA}{col 20}Euro area (changing composition)

{col 9}EU Member States
{col 9}{bf:BE}{col 20}Belgium{col 43}{bf:LT}{col 54}Lithuania
{col 9}{bf:BG}{col 20}Bulgaria{col 43}{bf:LU}{col 54}Luxembourg
{col 9}{bf:CZ}{col 20}Czechia{col 43}{bf:HU}{col 54}Hungary
{col 9}{bf:DK}{col 20}Denmark{col 43}{bf:MT}{col 54}Malta
{col 9}{bf:DE}{col 20}Germany{col 43}{bf:NL}{col 54}Netherlands
{col 9}{bf:EE}{col 20}Estonia{col 43}{bf:AT}{col 54}Austria
{col 9}{bf:IE}{col 20}Ireland{col 43}{bf:PL}{col 54}Poland
{col 9}{bf:EL}{col 20}Greece{col 43}{bf:PT}{col 54}Portugal
{col 9}{bf:ES}{col 20}Spain{col 43}{bf:RO}{col 54}Romania
{col 9}{bf:FR}{col 20}France{col 43}{bf:SI}{col 54}Slovenia
{col 9}{bf:HR}{col 20}Croatia{col 43}{bf:SK}{col 54}Slovakia
{col 9}{bf:IT}{col 20}Italy{col 43}{bf:FI}{col 54}Finland
{col 9}{bf:CY}{col 20}Cyprus{col 43}{bf:SE}{col 54}Sweden
{col 9}{bf:LV}{col 20}Latvia

{col 9}Other countries (selection)
{col 9}{bf:IS}{col 20}Iceland{col 43}{bf:ME}{col 54}Montenegro
{col 9}{bf:LI}{col 20}Liechtenstein{col 43}{bf:TR}{col 54}Türkiye
{col 9}{bf:NO}{col 20}Norway{col 43}{bf:UK}{col 54}United Kingdom
{col 9}{bf:CH}{col 20}Switzerland{col 43}{bf:US}{col 54}United States
{col 9}{dup 66:{c -}}


{marker examples}{...}
{title:Examples}

{pstd}Default: wide format with flags and labels{p_end}
{phang2}{cmd:. eurostatuse sdg_05_20, clear}{p_end}

{pstd}Values only{p_end}
{phang2}{cmd:. eurostatuse sdg_05_20, noflags nolabel clear}{p_end}

{pstd}Long format for four countries{p_end}
{phang2}{cmd:. eurostatuse une_ltu_a, noflags nolabel long geo(BE DE FR NL) clear}{p_end}

{pstd}One monthly series: Austria, 2010-2022, unemployment rate, seasonally adjusted, total, all ages{p_end}
{phang2}{cmd:. eurostatuse une_rt_m, noflags nolabel long geo(AT) start(2010M1) end(2022M12) keepdim(PC_ACT; SA; T; TOTAL) clear}{p_end}

{pstd}Quarterly GDP growth and components from 2000 onwards{p_end}
{phang2}{cmd:. eurostatuse namq_10_gdp, noflags start(2000Q1) keepdim(CLV_PCH_PRE; SCA; B1GQ P3 P51G) clear}{p_end}

{pstd}A large table (HICP): compressed download, fast reshape, short variable names{p_end}
{phang2}{cmd:. eurostatuse prc_hicp_midx, noflags nolabel long compressed fast stub(hicp) clear}{p_end}

{pstd}Regional GDP, saved as nama_10r_3gdp.dta{p_end}
{phang2}{cmd:. eurostatuse nama_10r_3gdp, long save clear}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:eurostatuse} stores the following in {cmd:r()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:r(table)}}table code (lower case){p_end}
{synopt:{cmd:r(title)}}title of the table{p_end}
{synopt:{cmd:r(lastupdate)}}date of the last data update{p_end}
{synopt:{cmd:r(datastart)}}first period available at Eurostat{p_end}
{synopt:{cmd:r(dataend)}}last period available at Eurostat{p_end}
{synopt:{cmd:r(dimensions)}}names of the dimension variables{p_end}
{p2colreset}{...}


{marker install}{...}
{title:Install}

{pstd}
From SSC: {stata ssc install eurostatuse, replace}

{pstd}
From GitHub (latest version):{p_end}
{phang2}{cmd:. net install eurostatuse, from("https://raw.githubusercontent.com/shmvon/eurostatuse/main/") replace}{p_end}

{pstd}
No other software is needed. The optional {opt compressed} download uses
{cmd:gunzip} (macOS, Linux) or {browse "https://www.7-zip.org/download.html":7-zip} (Windows).
The optional {opt fast} reshape uses {cmd:gtools} ({stata ssc install gtools}).

{pstd}
Source code, issues and version history: {browse "https://github.com/shmvon/eurostatuse"}.


{marker authors}{...}
{title:Authors}

{pstd}
Sem Vandekerckhove (contact){break}
HIVA-KU Leuven{break}
sem.vandekerckhove@kuleuven.be

{pstd}
Sebastien Fontenay{break}
UAH Universidad de Alcalá{break}
sebastien.fontenay@uah.es


{title:Acknowledgements}

{pstd}
We thank all users who reported issues and suggested improvements:

{p 8 10 2}- Asjad Naqvi: diagnosing the slow processing of large tables and suggesting the
{opt 7zip()}, {opt fast} and {opt stub()} options (version 5.0); documenting similar
Eurostat automation code on
{browse "https://medium.com/the-stata-guide/automating-eurostat-in-stata-part-1-a047941b2b4f":Medium}.{p_end}
{p 8 10 2}- Lukas Delgado-Prieto: troubleshooting version 4.{p_end}
{p 8 10 2}- Josip Arneric: signaling broken {opt start()} and {opt end()} options.{p_end}
{p 8 10 2}- Wolf-Fabian Hungerland: suggestion to include the {opt uncompressed} option.{p_end}
{p 8 10 2}- Nikolaos Kanellopoulos: date fix.{p_end}
{p 8 10 2}- Diego Jose Torres Torres: early syntax ideas.{p_end}
{p 8 10 2}- Duarte Gonçalves: early feedback and help file.{p_end}
