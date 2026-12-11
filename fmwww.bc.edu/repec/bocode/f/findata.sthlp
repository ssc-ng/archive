{smcl}
{* *! version 0.8.2  09dec2026}{...}
{title:Title}

{phang}
{bf:findata} {hline 2} Load FinData (World Bank Financial Development Data) from Data360


{title:Syntax}

{p 8 16 2}
{cmd:findata} [{cmd:,} {it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:What to load}
{synopt:{it:(default)}}the 16 financial development indices{p_end}
{synopt:{opt all}}the 16 indices and the 67 indicators{p_end}
{synopt:{opt ser:ies(codes)}}only the listed indices or indicators; see {help findata##series:series codes}{p_end}

{syntab:Filters}
{synopt:{opt coun:tries(codes)}}only the listed economies; see {help findata##codes:economy codes}{p_end}
{synopt:{opt year:s(numlist)}}years, e.g. {cmd:years(2010/2024)}{p_end}
{synopt:{opt agg:regates}}also load regional, income-group and world aggregates{p_end}

{syntab:Output}
{synopt:{opt long}}one observation per series, economy and year{p_end}
{synopt:{opt clear}}replace the data in memory{p_end}
{synopt:{opt refresh}}download FinData again instead of using the local copy{p_end}
{synopt:{opt nocache}}do not keep a local copy{p_end}
{synopt:{opt url(string)}}alternative location of the FinData files{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:findata} downloads FinData, the World Bank Group's Financial Development
Data, from the World Bank's Data360 platform and loads it into memory. By
default it loads the 16 financial development indices for every economy, with
one observation per economy and year and one variable per index, as in the data
file on the FinData website.

{pstd}
Variable names, variable labels and country names follow the data file on the
FinData website: {cmd:cn} (country name), {cmd:cncode} (ISO 3 country code) and
{cmd:year} (reference year), then one variable per series, such as {cmd:OFD}
(Overall Financial Development index) or {cmd:SCOIMF01} (private credit by
deposit money banks to GDP). All codes are listed under
{help findata##series:Series codes} below. Each variable's notes give its unit
of measure and, for the indices, the full description (type {cmd:notes}).

{pstd}
The data form a balanced panel: every economy with data for the selected series
appears in every year, from the first to the last year with data (or in each
year listed in {opt years()}), with empty values where there are no data.
Economies with no data for the selected series are not listed.


{title:Options}

{phang}
{opt all} loads the 16 indices and all 67 indicators. This downloads the full
FinData file (about 130 MB) the first time.

{phang}
{opt series(codes)} loads only the listed series, using the codes listed under
{help findata##series:Series codes}, for
example {cmd:series(OFD FI FM)} or {cmd:series(OFD SCOIMF01)}. Codes are not
case sensitive. Listing any indicator downloads the full FinData file the first
time.

{phang}
{opt countries(codes)} keeps only the listed economies, using the ISO 3 codes listed
under {help findata##codes:Economy and aggregate codes}. Aggregate codes work
only together with {opt aggregates}.

{phang}
{opt years(numlist)} keeps only the listed years.

{phang}
{opt aggregates} also loads the regional, income-group and world aggregates,
which are excluded by default. They are added to the economies, with their
code in {cmd:cncode} and their name in {cmd:cn}; the variable {cmd:type} tells
them apart ({cmd:Economy}, {cmd:Region}, {cmd:Income group} or {cmd:World}).

{phang}
{opt long} gives one observation per series, economy and year, with the
variables {cmd:series}, {cmd:series_name}, {cmd:cncode}, {cmd:cn}, {cmd:year},
{cmd:value} and {cmd:unit}. Variables that take the same value in every
observation, such as {cmd:series_name} when only one series is loaded, are
dropped; their value is recorded in the dataset notes and in the label of
{cmd:value}.

{phang}
{opt clear} replaces the data in memory, even if they have not been saved.

{phang}
{opt refresh} downloads FinData from Data360 again and replaces the local copy.
Use it after a new FinData release.

{phang}
{opt nocache} neither uses nor saves a local copy. Use it if {cmd:findata}
cannot create the folder for the local copy.

{phang}
{opt url(string)} sets the folder from which FinData is downloaded. It is
needed only if the files move.


{title:Examples}

{pstd}All 16 indices{p_end}
{phang2}{cmd:. findata, clear}{p_end}

{pstd}Overall, financial institutions and financial markets indices for Kenya and Uganda since 2010{p_end}
{phang2}{cmd:. findata, series(OFD FI FM) countries(KEN UGA) years(2010/2024) clear}{p_end}

{pstd}All indices and indicators{p_end}
{phang2}{cmd:. findata, all clear}{p_end}

{pstd}Overall index for economies and aggregates, long format{p_end}
{phang2}{cmd:. findata, series(OFD) aggregates long clear}{p_end}


{marker series}{...}
{title:Series codes}

{pstd}
The codes below are used in {opt series()} and, with the default wide layout,
as variable names. They follow the FinData website file. FinData covers two
pillars (financial institutions and financial markets), four segments (banks,
non-bank financial institutions, equity markets and debt markets) and four
dimensions (depth, access, efficiency and stability).

{pstd}{bf:Indices} (index score, 0-100){p_end}

{p2colset 9 22 24 2}{...}
{p2col:{cmd:OFD}}Overall Financial Development index{p_end}
{p2col:{cmd:FI}}Financial Institutions index{p_end}
{p2col:{cmd:FM}}Financial Markets index{p_end}
{p2col:{cmd:FI_depth}}Financial Institutions Depth index{p_end}
{p2col:{cmd:FI_access}}Financial Institutions Access index{p_end}
{p2col:{cmd:FI_eff}}Financial Institutions Efficiency index{p_end}
{p2col:{cmd:FM_depth}}Financial Markets Depth index{p_end}
{p2col:{cmd:FM_access}}Financial Markets Access index{p_end}
{p2col:{cmd:FM_eff}}Financial Markets Efficiency index{p_end}
{p2col:{cmd:BK}}Banks index{p_end}
{p2col:{cmd:NB}}Non-Bank Financial Institutions index{p_end}
{p2col:{cmd:EM}}Equity Markets index{p_end}
{p2col:{cmd:DM}}Debt Markets index{p_end}
{p2col:{cmd:Depth}}Financial Depth index{p_end}
{p2col:{cmd:Access}}Financial Access index{p_end}
{p2col:{cmd:Efficiency}}Financial Efficiency index{p_end}
{p2colreset}{...}

{pstd}{bf:Core indicators}{p_end}

{pstd}{it:Financial Institutions: Banks}{p_end}
{p2colset 9 22 24 2}{...}
{p2col:{cmd:SCOIMF01}}Depth. Private credit by deposit money banks to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOIMF02}}Depth. Deposit money banks' assets to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOBIS01}}Depth. Consolidated international claims of BIS-reporting banks to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOFIN01}}Access. Account at a bank or similar financial institution (%, age 15+); Percentage{p_end}
{p2col:{cmd:SCOFIN02}}Access. Borrowed from a formal bank or similar financial institution (%, age 15+); Percentage{p_end}
{p2col:{cmd:SCOFIN03}}Access. Made or received a digital payment (%, age 15+); Percentage{p_end}
{p2col:{cmd:SCOESS02}}Access. SMEs with a checking or savings account (% of SMEs); Percentage{p_end}
{p2col:{cmd:SCOESS01}}Access. SMEs with a line of credit (% of SMEs); Percentage{p_end}
{p2col:{cmd:SCOFIT01}}Efficiency. Bank net interest margin (%); Percentage{p_end}
{p2col:{cmd:SCOFIT02}}Efficiency. Bank cost-to-income ratio (%); Percentage{p_end}
{p2col:{cmd:SCOFIT04}}Efficiency. Bank return on assets (%); Percentage{p_end}
{p2col:{cmd:SCOFIT03}}Stability. Bank Z-score (standard deviations); Standard Deviations{p_end}
{p2col:{cmd:SCOFSI01}}Stability. Bank nonperforming loans to gross loans (%); Percentage{p_end}
{p2col:{cmd:SCOFSI02}}Stability. Bank Tier 1 capital to risk-weighted assets (%); Percentage{p_end}
{p2colreset}{...}

{pstd}{it:Financial Institutions: Non-bank financial institutions}{p_end}
{p2colset 9 22 24 2}{...}
{p2col:{cmd:SCONBF01}}Depth. Insurance company assets to GDP (%); Percentage{p_end}
{p2col:{cmd:SCONBF02}}Depth. Pension fund assets to GDP (%); Percentage{p_end}
{p2col:{cmd:SCONBF03}}Depth. Mutual fund assets to GDP (%); Percentage{p_end}
{p2colreset}{...}

{pstd}{it:Financial Markets: Equity Markets}{p_end}
{p2colset 9 22 24 2}{...}
{p2col:{cmd:SCOSEX01}}Depth. Stock market capitalization to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOSEX02}}Depth. Stock market total value traded to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOPIT01}}Depth. Private equity investment to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOPIT02}}Depth. Venture capital investment to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOSEX04}}Access. Number of listed companies per 10 million adults; Per 10 000 000 adults{p_end}
{p2col:{cmd:SCOPIT03}}Access. Private equity-backed firms per 10 million adults; Per 10 000 000 adults{p_end}
{p2col:{cmd:SCOPIT04}}Access. Venture capital-backed firms per 10 million adults; Per 10 000 000 adults{p_end}
{p2col:{cmd:SCOSEX03}}Efficiency. Stock market turnover ratio (%); Percentage{p_end}
{p2col:{cmd:SCOBBG02}}Efficiency. Free float on equity market (%); Percentage{p_end}
{p2col:{cmd:SCOBBG01}}Stability. Stock price volatility; Percentage{p_end}
{p2colreset}{...}

{pstd}{it:Financial Markets: Debt Markets}{p_end}
{p2colset 9 22 24 2}{...}
{p2col:{cmd:SCOBIS02}}Depth. Outstanding international public debt securities to GDP (%); Percentage{p_end}
{p2col:{cmd:SCOBIS03}}Depth. Outstanding international private debt securities to GDP (%); Percentage{p_end}
{p2col:{cmd:SCODEA01}}Depth. Bond issuance to GDP (%); Percentage{p_end}
{p2col:{cmd:SCODEA02}}Access. Number of issuers of corporate debt per 10 million adults; Per 10 000 000 adults{p_end}
{p2col:{cmd:SCODEA03}}Access. Corporate debt issuance outside the top 5 companies to total issuance (%); Percentage{p_end}
{p2col:{cmd:SCOBBG03}}Efficiency. Quoted bid-ask spread on 5-year government bonds (basis points); Basis points{p_end}
{p2col:{cmd:SCOIMF03}}Stability. Total debt in local currency to total debt (%); Percentage{p_end}
{p2colreset}{...}

{pstd}{bf:Supplementary indicators}{p_end}

{pstd}{it:Financial Institutions: Banks}{p_end}
{p2colset 9 22 24 2}{...}
{p2col:{cmd:SSUIMF01}}Depth. Credit to government and state-owned enterprises to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUIMF02}}Depth. Deposit money banks' deposits to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUESS02}}Access. Fully credit-constrained firms (% of firms); Percentage{p_end}
{p2col:{cmd:SSUESS03}}Access. Firms using electronic payments (% of firms); Percentage{p_end}
{p2col:{cmd:SSUFAS01}}Access. Commercial bank deposit accounts per 1,000 adults; Per 1 000 adults{p_end}
{p2col:{cmd:SSUFAS02}}Access. Commercial bank loan accounts per 1,000 adults; Per 1 000 adults{p_end}
{p2col:{cmd:SSUFAS03}}Access. Commercial bank branches per 100,000 adults; Per 100 000 adults{p_end}
{p2col:{cmd:SSUFIN01}}Access. Saved at a bank or similar financial institution (%, age 15+); Percentage{p_end}
{p2col:{cmd:SSUREM01}}Access. Average cost of sending USD 200 to the country (% of amount sent); Percentage{p_end}
{p2col:{cmd:SSUFIT01}}Efficiency. Bank overheads to total assets (%); Percentage{p_end}
{p2col:{cmd:SSUIRS01}}Efficiency. Bank lending-deposit spread (percentage points); Percentage points{p_end}
{p2col:{cmd:SSUFIT02}}Stability. Bank equity capital to total assets (%); Percentage{p_end}
{p2col:{cmd:SSUFSI01}}Stability. Bank Tier 1 capital to total assets (%); Percentage{p_end}
{p2col:{cmd:SSUFSI02}}Stability. Bank regulatory capital to risk-weighted assets (%); Percentage{p_end}
{p2col:{cmd:SSUIMF03}}Stability. Bank credit-to-deposit ratio (%); Percentage{p_end}
{p2colreset}{...}

{pstd}{it:Financial Institutions: Non-bank financial institutions}{p_end}
{p2colset 9 22 24 2}{...}
{p2col:{cmd:SSUAXC01}}Depth. Life insurance premiums to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUAXC02}}Depth. Non-life insurance premiums to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUFIT14}}Depth. Credit by NBFIs to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUOTH01}}Depth. Leasing volume to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUOTH02}}Depth. Factoring volume to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUESS01}}Access. Fixed-asset purchases financed by NBFIs (%); Percentage{p_end}
{p2col:{cmd:SSUFAS04}}Access. Life insurance policies per 1,000 adults; Per 1 000 adults{p_end}
{p2col:{cmd:SSUFAS05}}Access. Non-life insurance policies per 1,000 adults; Per 1 000 adults{p_end}
{p2col:{cmd:SSUFAS06}}Access. Branches of other deposit takers per 100,000 adults; Per 100 000 adults{p_end}
{p2col:{cmd:SSUAXC03}}Efficiency. Insurance losses and expenses to gross earned premiums (%); Percentage{p_end}
{p2col:{cmd:SSUFIT10}}Efficiency. NBFI cost-to-income ratio (%); Percentage{p_end}
{p2col:{cmd:SSUFIT12}}Efficiency. NBFI return on assets (%); Percentage{p_end}
{p2col:{cmd:SSUFIT11}}Stability. NBFI Z-score (standard deviations); Standard Deviations{p_end}
{p2col:{cmd:SSUFIT13}}Stability. NBFI equity capital to total assets (%); Percentage{p_end}
{p2colreset}{...}

{pstd}{it:Financial Markets: Debt Markets}{p_end}
{p2colset 9 22 24 2}{...}
{p2col:{cmd:SSUSUS01}}Depth. Green bond issuance to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUSUS02}}Depth. Other sustainable bond issuance to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUSUS03}}Depth. Sustainability-linked loan issuance to GDP (%); Percentage{p_end}
{p2col:{cmd:SSUSUS04}}Depth. Other sustainable loan issuance to GDP (%); Percentage{p_end}
{p2colreset}{...}

{marker codes}{...}
{title:Economy and aggregate codes}

{pstd}
Used in {opt countries()}. Aggregates are loaded only with {opt aggregates}.

{pstd}{bf:Aggregates}{p_end}
{p2colset 9 18 20 2}{...}
{p2col:{cmd:AFE}}Eastern and Southern Africa (region){p_end}
{p2col:{cmd:AFW}}Western and Central Africa (region){p_end}
{p2col:{cmd:EAS}}East Asia & Pacific (region){p_end}
{p2col:{cmd:ECS}}Europe & Central Asia (region){p_end}
{p2col:{cmd:LCN}}Latin America & Caribbean (region){p_end}
{p2col:{cmd:MEA}}Middle East, North Africa, Afghanistan & Pakistan (region){p_end}
{p2col:{cmd:NAC}}North America (region){p_end}
{p2col:{cmd:SAS}}South Asia (region){p_end}
{p2col:{cmd:HIC}}High income (income group){p_end}
{p2col:{cmd:UMC}}Upper middle income (income group){p_end}
{p2col:{cmd:LMC}}Lower middle income (income group){p_end}
{p2col:{cmd:LIC}}Low income (income group){p_end}
{p2col:{cmd:WLD}}World (world){p_end}
{p2colreset}{...}

{pstd}{bf:Economies}{p_end}
{p2colset 9 18 20 2}{...}
{p2col:{cmd:ABW}}Aruba{p_end}
{p2col:{cmd:AFG}}Afghanistan{p_end}
{p2col:{cmd:AGO}}Angola{p_end}
{p2col:{cmd:ALB}}Albania{p_end}
{p2col:{cmd:AND}}Andorra{p_end}
{p2col:{cmd:ARE}}United Arab Emirates{p_end}
{p2col:{cmd:ARG}}Argentina{p_end}
{p2col:{cmd:ARM}}Armenia{p_end}
{p2col:{cmd:ASM}}American Samoa{p_end}
{p2col:{cmd:ATG}}Antigua and Barbuda{p_end}
{p2col:{cmd:AUS}}Australia{p_end}
{p2col:{cmd:AUT}}Austria{p_end}
{p2col:{cmd:AZE}}Azerbaijan{p_end}
{p2col:{cmd:BDI}}Burundi{p_end}
{p2col:{cmd:BEL}}Belgium{p_end}
{p2col:{cmd:BEN}}Benin{p_end}
{p2col:{cmd:BFA}}Burkina Faso{p_end}
{p2col:{cmd:BGD}}Bangladesh{p_end}
{p2col:{cmd:BGR}}Bulgaria{p_end}
{p2col:{cmd:BHR}}Bahrain{p_end}
{p2col:{cmd:BHS}}Bahamas, The{p_end}
{p2col:{cmd:BIH}}Bosnia and Herzegovina{p_end}
{p2col:{cmd:BLR}}Belarus{p_end}
{p2col:{cmd:BLZ}}Belize{p_end}
{p2col:{cmd:BMU}}Bermuda{p_end}
{p2col:{cmd:BOL}}Bolivia{p_end}
{p2col:{cmd:BRA}}Brazil{p_end}
{p2col:{cmd:BRB}}Barbados{p_end}
{p2col:{cmd:BRN}}Brunei Darussalam{p_end}
{p2col:{cmd:BTN}}Bhutan{p_end}
{p2col:{cmd:BWA}}Botswana{p_end}
{p2col:{cmd:CAF}}Central African Republic{p_end}
{p2col:{cmd:CAN}}Canada{p_end}
{p2col:{cmd:CHE}}Switzerland{p_end}
{p2col:{cmd:CHI}}Channel Islands{p_end}
{p2col:{cmd:CHL}}Chile{p_end}
{p2col:{cmd:CHN}}China{p_end}
{p2col:{cmd:CIV}}Côte d’Ivoire{p_end}
{p2col:{cmd:CMR}}Cameroon{p_end}
{p2col:{cmd:COD}}Congo, Dem. Rep.{p_end}
{p2col:{cmd:COG}}Congo, Rep.{p_end}
{p2col:{cmd:COL}}Colombia{p_end}
{p2col:{cmd:COM}}Comoros{p_end}
{p2col:{cmd:CPV}}Cabo Verde{p_end}
{p2col:{cmd:CRI}}Costa Rica{p_end}
{p2col:{cmd:CUB}}Cuba{p_end}
{p2col:{cmd:CUW}}Curaçao{p_end}
{p2col:{cmd:CYM}}Cayman Islands{p_end}
{p2col:{cmd:CYP}}Cyprus{p_end}
{p2col:{cmd:CZE}}Czechia{p_end}
{p2col:{cmd:DEU}}Germany{p_end}
{p2col:{cmd:DJI}}Djibouti{p_end}
{p2col:{cmd:DMA}}Dominica{p_end}
{p2col:{cmd:DNK}}Denmark{p_end}
{p2col:{cmd:DOM}}Dominican Republic{p_end}
{p2col:{cmd:DZA}}Algeria{p_end}
{p2col:{cmd:ECU}}Ecuador{p_end}
{p2col:{cmd:EGY}}Egypt, Arab Rep.{p_end}
{p2col:{cmd:ERI}}Eritrea{p_end}
{p2col:{cmd:ESP}}Spain{p_end}
{p2col:{cmd:EST}}Estonia{p_end}
{p2col:{cmd:ETH}}Ethiopia{p_end}
{p2col:{cmd:FIN}}Finland{p_end}
{p2col:{cmd:FJI}}Fiji{p_end}
{p2col:{cmd:FRA}}France{p_end}
{p2col:{cmd:FRO}}Faroe Islands{p_end}
{p2col:{cmd:FSM}}Micronesia, Fed. Sts.{p_end}
{p2col:{cmd:GAB}}Gabon{p_end}
{p2col:{cmd:GBR}}United Kingdom{p_end}
{p2col:{cmd:GEO}}Georgia{p_end}
{p2col:{cmd:GHA}}Ghana{p_end}
{p2col:{cmd:GIB}}Gibraltar{p_end}
{p2col:{cmd:GIN}}Guinea{p_end}
{p2col:{cmd:GMB}}Gambia, The{p_end}
{p2col:{cmd:GNB}}Guinea-Bissau{p_end}
{p2col:{cmd:GNQ}}Equatorial Guinea{p_end}
{p2col:{cmd:GRC}}Greece{p_end}
{p2col:{cmd:GRD}}Grenada{p_end}
{p2col:{cmd:GRL}}Greenland{p_end}
{p2col:{cmd:GTM}}Guatemala{p_end}
{p2col:{cmd:GUM}}Guam{p_end}
{p2col:{cmd:GUY}}Guyana{p_end}
{p2col:{cmd:HKG}}Hong Kong SAR, China{p_end}
{p2col:{cmd:HND}}Honduras{p_end}
{p2col:{cmd:HRV}}Croatia{p_end}
{p2col:{cmd:HTI}}Haiti{p_end}
{p2col:{cmd:HUN}}Hungary{p_end}
{p2col:{cmd:IDN}}Indonesia{p_end}
{p2col:{cmd:IMN}}Isle of Man{p_end}
{p2col:{cmd:IND}}India{p_end}
{p2col:{cmd:IRL}}Ireland{p_end}
{p2col:{cmd:IRN}}Iran, Islamic Rep.{p_end}
{p2col:{cmd:IRQ}}Iraq{p_end}
{p2col:{cmd:ISL}}Iceland{p_end}
{p2col:{cmd:ISR}}Israel{p_end}
{p2col:{cmd:ITA}}Italy{p_end}
{p2col:{cmd:JAM}}Jamaica{p_end}
{p2col:{cmd:JOR}}Jordan{p_end}
{p2col:{cmd:JPN}}Japan{p_end}
{p2col:{cmd:KAZ}}Kazakhstan{p_end}
{p2col:{cmd:KEN}}Kenya{p_end}
{p2col:{cmd:KGZ}}Kyrgyz Republic{p_end}
{p2col:{cmd:KHM}}Cambodia{p_end}
{p2col:{cmd:KIR}}Kiribati{p_end}
{p2col:{cmd:KNA}}St. Kitts and Nevis{p_end}
{p2col:{cmd:KOR}}Korea, Rep.{p_end}
{p2col:{cmd:KWT}}Kuwait{p_end}
{p2col:{cmd:LAO}}Lao PDR{p_end}
{p2col:{cmd:LBN}}Lebanon{p_end}
{p2col:{cmd:LBR}}Liberia{p_end}
{p2col:{cmd:LBY}}Libya{p_end}
{p2col:{cmd:LCA}}St. Lucia{p_end}
{p2col:{cmd:LIE}}Liechtenstein{p_end}
{p2col:{cmd:LKA}}Sri Lanka{p_end}
{p2col:{cmd:LSO}}Lesotho{p_end}
{p2col:{cmd:LTU}}Lithuania{p_end}
{p2col:{cmd:LUX}}Luxembourg{p_end}
{p2col:{cmd:LVA}}Latvia{p_end}
{p2col:{cmd:MAC}}Macao SAR, China{p_end}
{p2col:{cmd:MAF}}St. Martin (French part){p_end}
{p2col:{cmd:MAR}}Morocco{p_end}
{p2col:{cmd:MCO}}Monaco{p_end}
{p2col:{cmd:MDA}}Moldova{p_end}
{p2col:{cmd:MDG}}Madagascar{p_end}
{p2col:{cmd:MDV}}Maldives{p_end}
{p2col:{cmd:MEX}}Mexico{p_end}
{p2col:{cmd:MHL}}Marshall Islands{p_end}
{p2col:{cmd:MKD}}North Macedonia{p_end}
{p2col:{cmd:MLI}}Mali{p_end}
{p2col:{cmd:MLT}}Malta{p_end}
{p2col:{cmd:MMR}}Myanmar{p_end}
{p2col:{cmd:MNE}}Montenegro{p_end}
{p2col:{cmd:MNG}}Mongolia{p_end}
{p2col:{cmd:MOZ}}Mozambique{p_end}
{p2col:{cmd:MRT}}Mauritania{p_end}
{p2col:{cmd:MUS}}Mauritius{p_end}
{p2col:{cmd:MWI}}Malawi{p_end}
{p2col:{cmd:MYS}}Malaysia{p_end}
{p2col:{cmd:NAM}}Namibia{p_end}
{p2col:{cmd:NCL}}New Caledonia{p_end}
{p2col:{cmd:NER}}Niger{p_end}
{p2col:{cmd:NGA}}Nigeria{p_end}
{p2col:{cmd:NIC}}Nicaragua{p_end}
{p2col:{cmd:NLD}}Netherlands{p_end}
{p2col:{cmd:NOR}}Norway{p_end}
{p2col:{cmd:NPL}}Nepal{p_end}
{p2col:{cmd:NRU}}Naoero{p_end}
{p2col:{cmd:NZL}}New Zealand{p_end}
{p2col:{cmd:OMN}}Oman{p_end}
{p2col:{cmd:PAK}}Pakistan{p_end}
{p2col:{cmd:PAN}}Panama{p_end}
{p2col:{cmd:PER}}Peru{p_end}
{p2col:{cmd:PHL}}Philippines{p_end}
{p2col:{cmd:PLW}}Palau{p_end}
{p2col:{cmd:PNG}}Papua New Guinea{p_end}
{p2col:{cmd:POL}}Poland{p_end}
{p2col:{cmd:PRI}}Puerto Rico (U.S.){p_end}
{p2col:{cmd:PRT}}Portugal{p_end}
{p2col:{cmd:PRY}}Paraguay{p_end}
{p2col:{cmd:PSE}}West Bank and Gaza{p_end}
{p2col:{cmd:PYF}}French Polynesia{p_end}
{p2col:{cmd:QAT}}Qatar{p_end}
{p2col:{cmd:ROU}}Romania{p_end}
{p2col:{cmd:RUS}}Russian Federation{p_end}
{p2col:{cmd:RWA}}Rwanda{p_end}
{p2col:{cmd:SAU}}Saudi Arabia{p_end}
{p2col:{cmd:SDN}}Sudan{p_end}
{p2col:{cmd:SEN}}Senegal{p_end}
{p2col:{cmd:SGP}}Singapore{p_end}
{p2col:{cmd:SLB}}Solomon Islands{p_end}
{p2col:{cmd:SLE}}Sierra Leone{p_end}
{p2col:{cmd:SLV}}El Salvador{p_end}
{p2col:{cmd:SMR}}San Marino{p_end}
{p2col:{cmd:SOM}}Somalia, Fed. Rep.{p_end}
{p2col:{cmd:SRB}}Serbia{p_end}
{p2col:{cmd:SSD}}South Sudan{p_end}
{p2col:{cmd:STP}}São Tomé and Príncipe{p_end}
{p2col:{cmd:SUR}}Suriname{p_end}
{p2col:{cmd:SVK}}Slovak Republic{p_end}
{p2col:{cmd:SVN}}Slovenia{p_end}
{p2col:{cmd:SWE}}Sweden{p_end}
{p2col:{cmd:SWZ}}Eswatini{p_end}
{p2col:{cmd:SXM}}Sint Maarten (Dutch part){p_end}
{p2col:{cmd:SYC}}Seychelles{p_end}
{p2col:{cmd:SYR}}Syrian Arab Republic{p_end}
{p2col:{cmd:TCA}}Turks and Caicos Islands{p_end}
{p2col:{cmd:TCD}}Chad{p_end}
{p2col:{cmd:TGO}}Togo{p_end}
{p2col:{cmd:THA}}Thailand{p_end}
{p2col:{cmd:TJK}}Tajikistan{p_end}
{p2col:{cmd:TKM}}Turkmenistan{p_end}
{p2col:{cmd:TLS}}Timor-Leste{p_end}
{p2col:{cmd:TON}}Tonga{p_end}
{p2col:{cmd:TTO}}Trinidad and Tobago{p_end}
{p2col:{cmd:TUN}}Tunisia{p_end}
{p2col:{cmd:TUR}}Türkiye{p_end}
{p2col:{cmd:TUV}}Tuvalu{p_end}
{p2col:{cmd:TWN}}Taiwan, China{p_end}
{p2col:{cmd:TZA}}Tanzania{p_end}
{p2col:{cmd:UGA}}Uganda{p_end}
{p2col:{cmd:UKR}}Ukraine{p_end}
{p2col:{cmd:URY}}Uruguay{p_end}
{p2col:{cmd:USA}}United States{p_end}
{p2col:{cmd:UZB}}Uzbekistan{p_end}
{p2col:{cmd:VCT}}St. Vincent and the Grenadines{p_end}
{p2col:{cmd:VEN}}Venezuela, RB{p_end}
{p2col:{cmd:VGB}}British Virgin Islands{p_end}
{p2col:{cmd:VIR}}Virgin Islands (U.S.){p_end}
{p2col:{cmd:VNM}}Viet Nam{p_end}
{p2col:{cmd:VUT}}Vanuatu{p_end}
{p2col:{cmd:WSM}}Samoa{p_end}
{p2col:{cmd:XKX}}Kosovo{p_end}
{p2col:{cmd:YEM}}Yemen, Rep.{p_end}
{p2col:{cmd:ZAF}}South Africa{p_end}
{p2col:{cmd:ZMB}}Zambia{p_end}
{p2col:{cmd:ZWE}}Zimbabwe{p_end}
{p2colreset}{...}

{title:Notes}

{pstd}
The first call downloads FinData from Data360, which can take a few minutes:
the index file is about 25 MB and the full file about 130 MB. {cmd:findata}
then keeps a copy in the folder {cmd:findata} inside your PLUS directory (type
{cmd:sysdir} to see where), so later calls load in seconds. It shows the date
of the copy it uses. Specify {opt refresh} to download FinData again.

{pstd}
Index values for past years can change between releases. Use a single release
throughout an analysis and cite the data vintage. {cmd:findata} records the
download date in the dataset notes; type {cmd:notes} to see it.


{title:Stored results}

{pstd}
{cmd:findata} stores the following in {cmd:r()}:

{synoptset 15 tabbed}{...}
{p2col 5 15 19 2: Macros}{p_end}
{synopt:{cmd:r(source)}}URL of the file downloaded{p_end}
{synopt:{cmd:r(date)}}date the data were downloaded{p_end}


{title:Disclaimer}

{pstd}
Users should not use {cmd:findata} without first checking the definitions of
each series in the metadata of the FinData website file and in the
methodological note (see {help findata##citation:Citation}). The series codes,
names and units used by {cmd:findata} are the same as in the FinData website
file, to make cross-reference easy. Each variable's label, unit and, for the
indices, full description are stored with the data (type {cmd:notes}).


{title:Terms of use}

{pstd}
The use of World Bank datasets, including FinData, is governed by the
{browse "https://www.worldbank.org/en/about/legal/terms-of-use-for-datasets":Terms of Use for Datasets}.
The use of the Data360 files that {cmd:findata} downloads is governed by the
{browse "https://www.worldbank.org/en/about/legal/terms-and-conditions":World Bank Terms and Conditions}.


{marker citation}{...}
{title:Citation}

{pstd}
When using FinData, cite both the database and the methodological note:

{pstd}
Bertay, Ata Can; Feyen, Erik; Mare, Davide Salvatore; Marzluf, Jose;
Sourrouille, Diego M. 2026. {it:The Financial Development Data: Methodology for}
{it:Measuring Financial Development}. Washington, DC: World Bank Group.

{pstd}
Indicate the version or download date of the data used.


{title:Data inquiries}

{pstd}
For questions about FinData, its methodology, indicators or data, please write
to {browse "mailto:findata@worldbankgroup.org":findata@worldbankgroup.org}.


{title:Author}

{pstd}
Thomas P. Romano, World Bank{p_end}


{title:GitHub repository}

{pstd}
For previous releases and additional examples, please visit the
{browse "https://github.com/ThomasRomano98/findata":findata GitHub repository}.

{pstd}
Please make any enhancement suggestions and/or report any problems with
{cmd:findata} at the
{browse "https://github.com/ThomasRomano98/findata/issues":Issues and Suggestions page}.
An R version is available at
{browse "https://github.com/ThomasRomano98/findata-r":findata-r}.
