*! version 5.0.0  17nov2026  Sem Vandekerckhove, Sebastien Fontenay
/*
	Authors:

	Sem Vandekerckhove (HIVA-KU LEUVEN - sem.vandekerckhove@kuleuven.be)
	Sebastien Fontenay (UAH Alcalá (Madrid), ULB - sebastien.fontenay@uah.es)

	Version: 5.0.0
	Last update: 17 November 2026
	Source: https://github.com/shmvon/eurostatuse
	Licence: GNU Affero General Public License v3.0 (AGPL-3.0)

	What's new:
	- Data are downloaded uncompressed by default: no 7-zip or shell command is needed.
		The [compressed] option restores the compressed download (gunzip on macOS
		and Linux, 7-zip on Windows); [uncompressed] is still accepted.
	- New option [7zip()] sets the path to 7-zip on Windows (implies [compressed]).
	- New option [fast] reshapes with -greshape- (gtools) when it is installed.
	- New option [stub()] sets the prefix of the value variables (default: table name).
	- Dataset title, last update and time coverage are displayed again (Eurostat table
		of contents) and the title is used as the dataset label.
	- Much faster processing of large tables: values and flags are split with real()
		instead of destring, labels are merged before the reshape.
	- start() and end() accept a year for sub-annual data (e.g. start(2010) on monthly
		data keeps 2010M1 onwards).
	- Fixed: observations without a value label were dropped; dimension codes that look
		numeric were destringed (which broke their labels); the time variable was lost for
		tables with mixed frequencies; [altimport] failed with BSD sed (macOS).
	- Downloads are written to temporary files instead of the working directory.
	- Added Linux support for the [compressed] and [altimport] options.

	Thanks to:
	- Asjad Naqvi (asjadnaqvi@gmail.com): diagnosing slow processing of large tables and
		suggesting the [7zip()], [fast] and [stub()] options (version 5.0); documenting similar
		Eurostat automation code on Medium (https://medium.com/the-stata-guide/automating-eurostat-in-stata-part-1-a047941b2b4f)
	- Lukas Delgado-Prieto (lukas.delgado-prieto@econ.uio.no): troubleshooting version 4.
	- Josip Arneric (jarneric@net.efzg.h): signaling broken start() and end() options.
	- Wolf-Fabian Hungerland (wolf-fabian.hungerland@bmwk.bund.de): suggestion to include uncompressed option.
	- Nikolaos Kanellopoulos (nkanel@kepe.gr): date fix.
	- Diego Jose Torres Torres (diegotorrestorres@gmail.com): some early syntax ideas.
	- Duarte Gonçalves: early feedback and help file.

	Notes:
	- [nolabel] is faster and reduces file size.
	- [long] is very useful, but for very large tables with a high time frequency (e.g. monthly
		or daily data), it is faster to select data first (start(), end(), geo(), keepdim())
		or to use [fast].
	- [noerase] (undocumented) keeps the downloaded table as TABLE.tsv in the working
		directory and reuses it on the next call.
	- If you are behind a proxy, please consult: http://www.stata.com/support/faqs/web/common-connection-error-messages/
*/

program define eurostatuse, rclass
version 14.0
syntax namelist(name=indicator max=1) [, long noflags nolabel 				///
	start(string) end(string) geo(string) keepdim(string) 					///
	compressed uncompressed 7zip(string) altimport fast stub(name)			///
	noerase save clear]

quietly {

* Checks
* ======

if "`clear'" != "" clear

if (c(changed) == 1) & ("`clear'" == "") {
	error 4 // no; dataset in memory has changed since last saved
	}

if "`compressed'" != "" & "`uncompressed'" != "" {
	noisily display as error "options compressed and uncompressed may not be combined"
	exit 198
	}
if `"`7zip'"' != "" & "`uncompressed'" == "" local compressed "compressed"

* greshape must be installed and working (its plugin may fail to load)
if "`fast'" != "" & "`long'" != "" {
	preserve
	clear
	set obs 2
	generate byte _eu_i = _n
	generate byte _eu_x1 = 1
	capture greshape long _eu_x, i(_eu_i) j(_eu_j)
	local rc = _rc
	restore
	if `rc' {
		noisily display as text "greshape is not installed or not working (ssc install gtools, replace); using reshape."
		local fast ""
		}
	}

local indicator = lower("`indicator'")
local upind = upper("`indicator'")
local prefix = cond("`stub'" != "", "`stub'", "`indicator'")

foreach trange in start end {
	_eu_timecode `"``trange''"'
	local `trange' "`r(code)'"
	}


* Dataset information
* ===================

preserve
tempfile toc
capture copy "https://ec.europa.eu/eurostat/api/dissemination/catalogue/toc/txt?lang=en" `"`toc'"', replace
if !_rc capture import delimited using `"`toc'"', delimiter(tab) varnames(1) stringcols(_all) encoding("utf-8") clear
if !_rc {
	keep if code == "`indicator'"
	if _N > 0 {
		local title = strtrim(title[1])
		local lastupdate = lastupdateofdata[1]
		local datastart = datastart[1]
		local dataend = dataend[1]
		noisily display as text _newline										///
			_col(5) "Dataset: " as result `"`title'"' _newline					///
			as text _col(5) "Last update: " as result "`lastupdate'" _newline	///
			as text _col(5) "Start: " as result "`datastart'" _newline			///
			as text _col(5) "End: " as result "`dataend'" _newline
		}
	else {
		noisily display as text "Table `indicator' is not in the Eurostat table of contents; trying to download it."
		}
	}
else {
	noisily display as text "Could not read the Eurostat table of contents; trying to download the table."
	}
restore


* Get data
* ========

tempfile table
local datafile `"`table'"'
local reuse = 0
if "`erase'" == "noerase" {
	capture confirm file "`upind'.tsv"
	if !_rc {
		local datafile "`upind'.tsv"
		local reuse = 1
		noisily display as input "Using existing Eurostat table (`upind'.tsv)."
		}
	}

if !`reuse' {
	noisily display as text "Downloading data ..."
	capture _eu_download, 														///
		url("https://ec.europa.eu/eurostat/api/dissemination/sdmx/2.1/data/`upind'/?format=TSV") ///
		target(`"`table'"') `compressed' sevenzip(`"`7zip'"')
	if _rc {
		noisily display as error "Dataset `indicator' could not be downloaded - consult the Eurostat website: https://ec.europa.eu/eurostat/data/database"
		exit 601
		}
	}


* Load data
* =========

noisily display as text "Formatting data ..."

if "`altimport'" == "" {
	import delimited using `"`datafile'"', delimiter(tab) varnames(1) asdouble encoding("utf-8") clear

	* The first column holds the dimensions, e.g. "freq,unit,geo\TIME_PERIOD"
	unab allvars : _all
	local firstvar : word 1 of `allvars'
	local header : variable label `firstvar'
	if `"`header'"' == "" local header "`firstvar'"
	local header = lower(substr(`"`header'"', 1, strpos(`"`header'"', "\") - 1))
	local header : subinstr local header "," " ", all
	local dn : word count `header'

	split `firstvar', parse(,) generate(_eu_dim)
	drop `firstvar'
	forvalues i = 1/`dn' {
		local dimname : word `i' of `header'
		rename _eu_dim`i' `dimname'
		local dims `dims' `dimname'
		}
	order `dims', first
	}
else {
	* Alternative import: replace commas by tabs with a shell command
	tempfile tabbed
	if c(os) == "Windows" {
		shell powershell -Command "(Get-Content '`datafile'') -replace ',', [char]9 | Set-Content '`tabbed''"
		}
	else {
		shell tr ',' '\t' < "`datafile'" > "`tabbed'"
		}
	import delimited using `"`tabbed'"', delimiter(tab) varnames(1) asdouble encoding("utf-8") clear

	* Dimensions run up to the variable that holds "\TIME_PERIOD" in its name
	foreach var of varlist _all {
		local lastdim "`var'"
		if strpos("`var'", "time_period") continue, break
		local dims `dims' `var'
		}
	local dimname = subinstr("`lastdim'", "time_period", "", 1)
	rename `lastdim' `dimname'
	local dims `dims' `dimname'
	foreach var of local dims {
		capture confirm string variable `var'
		if _rc tostring `var', replace
		}
	}

* Time series variables: name them <prefix><time code>
ds `dims', not
local rawts `r(varlist)'
if "`rawts'" == "" {
	noisily display as error "No time series found in table `indicator'."
	exit 459
	}
foreach var of local rawts {
	local period : variable label `var'
	if `"`period'"' == "" local period "`var'"
	local period = strtrim(`"`period'"')
	_eu_timecode "`period'"
	local tsname "`prefix'`r(code)'"
	if strlen("`tsname'") > 32 - 6 * ("`flags'" == "") {
		noisily display as error "Variable names would exceed 32 characters; use a shorter stub()."
		exit 198
		}
	rename `var' `tsname'
	label variable `tsname' "`period'"
	local tsvars `tsvars' `tsname'
	}


* Select data
* ===========

* Time range: exact match, or the first/last period that starts with the given code
if "`start'`end'" != "" {
	local n : word count `tsvars'
	local first = 0
	local last = 0
	forvalues i = 1/`n' {
		local code : word `i' of `tsvars'
		local code = substr("`code'", strlen("`prefix'") + 1, .)
		foreach trange in start end {
			local len = strlen("``trange''")
			if "``trange''" != "" & substr("`code'", 1, `len') == "``trange''" & 	///
				!inrange(substr("`code'", `len' + 1, 1), "0", "9") {
				if "`trange'" == "start" & `first' == 0 local first = `i'
				if "`trange'" == "end" local last = `i'
				}
			}
		}
	if "`start'" != "" & `first' == 0 noisily display as text "Start period `start' not found; using the first period."
	if "`end'" != "" & `last' == 0 noisily display as text "End period `end' not found; using the last period."
	if `first' == 0 local first = 1
	if `last' == 0 local last = `n'
	if `first' > `last' {
		noisily display as error "Start period lies after end period."
		exit 198
		}
	local keepts ""
	forvalues i = `first'/`last' {
		local keepts `keepts' `: word `i' of `tsvars''
		}
	local dropts : list tsvars - keepts
	if "`dropts'" != "" drop `dropts'
	local tsvars `keepts'
	}

* Geo
if "`geo'" != "" {
	capture confirm variable geo
	if _rc {
		noisily display as error "Table `indicator' has no geo dimension."
		exit 111
		}
	tempvar select
	generate byte `select' = 0
	foreach country of local geo {
		replace `select' = 1 if geo == upper("`country'")
		}
	keep if `select'
	drop `select'
	}

* Other dimensions: values within a group are alternatives, groups are separated by ";"
local nosel "geo freq"
local seldims : list dims - nosel
local rest `"`keepdim'"'
while `"`rest'"' != "" {
	gettoken group rest : rest, parse(";")
	if `"`group'"' == ";" | strtrim(`"`group'"') == "" continue
	noisily display as text "Selecting values: " as result strtrim(`"`group'"')
	tempvar dselect
	generate byte `dselect' = 0
	foreach var of local seldims {
		foreach value of local group {
			replace `dselect' = 1 if `var' == "`value'" | `var' == upper("`value'")
			}
		}
	keep if `dselect'
	drop `dselect'
	}

if _N == 0 {
	noisily display as error "No observations left after selecting data."
	exit 2000
	}


* Separate flags from values
* ==========================

foreach var of local tsvars {
	capture confirm string variable `var'
	if !_rc {
		if "`flags'" == "" {
			generate str flags_`var' = strtrim(substr(`var', strpos(`var', " ") + 1, .)) if strpos(`var', " ")
			}
		local period : variable label `var'
		tempvar value
		generate double `value' = real(word(`var', 1))
		drop `var'
		rename `value' `var'
		label variable `var' "`period'"
		}
	else if "`flags'" == "" {
		generate str1 flags_`var' = ""
		}
	local tsorder `tsorder' `var'
	if "`flags'" == "" local tsorder `tsorder' flags_`var'
	}


* Labels
* ======

noisily display as text "Downloading and formatting labels: " _continue
preserve

* Variable labels from the codelist inventory
tempfile codelists
capture copy "https://ec.europa.eu/eurostat/api/dissemination/files/inventory?type=codelist" `"`codelists'"', replace
if !_rc capture import delimited using `"`codelists'"', delimiter(tab) varnames(1) stringcols(_all) encoding("utf-8") clear
if !_rc {
	generate long _eu_n = _n
	foreach var of local dims {
		summarize _eu_n if code == upper("`var'"), meanonly
		if r(N) local lb_`var' = label[r(min)]
		}
	}

* Value labels: one codelist per dimension (default)
local i = 0
foreach var of local dims {
	local ++i
	noisily display as result "`var' " _continue
	if "`label'" != "nolabel" {
		local upvar = upper("`var'")
		tempfile cl`i'
		capture copy "https://ec.europa.eu/eurostat/api/dissemination/sdmx/2.1/codelist/ESTAT/`upvar'/?format=TSV&compressed=false&lang=en" `"`cl`i''"', replace
		if !_rc capture import delimited using `"`cl`i''"', delimiter(tab) varnames(nonames) stringcols(_all) bindquote(nobind) encoding("utf-8") clear
		if !_rc & c(k) >= 2 {
			keep v1 v2
			rename v1 `var'
			rename v2 `var'_label
			duplicates drop `var', force
			save `"`cl`i''"', replace
			local haslabel`i' = 1
			}
		else {
			noisily display as text "(no labels) " _continue
			}
		}
	}
restore
noisily display ""

local i = 0
foreach var of local dims {
	local ++i
	label variable `var' `"`lb_`var''"'
	local dimorder `dimorder' `var'
	if "`haslabel`i''" == "1" {
		merge m:1 `var' using `"`cl`i''"', keep(master match) nogenerate
		label variable `var'_label `"`lb_`var''"'
		local dimorder `dimorder' `var'_label
		}
	}
order `dimorder' `tsorder'


* Reshape
* =======

if "`long'" != "" {
	local freqs ""
	capture confirm variable freq
	if !_rc levelsof freq, local(freqs) clean

	local stubs `prefix'
	if "`flags'" == "" local stubs `stubs' flags_`prefix'
	if "`fast'" != "" {
		greshape long `stubs', i(`dims') j(time) string
		}
	else {
		reshape long `stubs', i(`dims') j(time) string
		}
	if `"`title'"' != "" label variable `prefix' `"`title'"'
	if "`flags'" == "" label variable flags_`prefix' "Flags"

	* Time format (single frequency only)
	rename time _eu_date
	local timefmt ""
	if `: word count `freqs'' == 1 {
		if "`freqs'" == "A" {
			generate time = real(_eu_date)
			local timefmt "Annual"
			}
		if "`freqs'" == "S" {
			generate time = halfyearly(subinstr(_eu_date, "s", "h", 1), "YH")
			format time %th
			local timefmt "Half-yearly"
			}
		if "`freqs'" == "Q" {
			generate time = quarterly(_eu_date, "YQ")
			format time %tq
			local timefmt "Quarterly"
			}
		if "`freqs'" == "M" {
			generate time = monthly(_eu_date, "YM")
			format time %tm
			local timefmt "Monthly"
			}
		if "`freqs'" == "W" {
			generate time = weekly(_eu_date, "YW")
			format time %tw
			local timefmt "Weekly"
			}
		if "`freqs'" == "D" {
			generate time = daily(subinstr(subinstr(_eu_date, "m", "-", 1), "d", "-", 1), "YMD")
			format time %td
			local timefmt "Daily"
			}
		}
	if "`timefmt'" != "" {
		count if missing(time)
		if r(N) {
			drop time
			local timefmt ""
			}
		}
	if "`timefmt'" != "" {
		drop _eu_date
		noisily display as text "`timefmt' time format"
		}
	else {
		rename _eu_date time
		noisily display as text "Time kept as a string variable (mixed or unknown frequency)"
		}
	label variable time "Time period"
	order `dimorder' time
	local sortvars `dims' time
	}
else {
	local sortvars `dims'
	}


* Finish process
* ==============

sort `sortvars'
if `"`title'"' != "" label data `"`=substr(`"`title'"', 1, 80)'"'
compress

if "`erase'" == "noerase" & !`reuse' {
	copy `"`table'"' "`upind'.tsv", replace
	noisily display as text "Original table stored as `upind'.tsv; it is reused while [noerase] is specified."
	}

if "`save'" == "save" {
	save "`indicator'.dta", replace
	noisily display as result "File `indicator'.dta was saved"
	}

noisily display as result "Program completed"

return local table "`indicator'"
return local title `"`title'"'
return local lastupdate "`lastupdate'"
return local datastart "`datastart'"
return local dataend "`dataend'"
return local dimensions "`dims'"

} // end quietly
end


* Harmonise a Eurostat time code (2010-01 -> 2010m1, 2010-Q3 -> 2010q3, ...)
program define _eu_timecode, rclass
	args code
	local code = subinstr("`code'", "-", "M", 1)
	local code = subinstr("`code'", "-", "D", 1)
	local code = subinstr("`code'", "MQ", "Q", 1)
	local code = subinstr("`code'", "MS", "S", 1)
	local code = subinstr("`code'", "MW", "W", 1)
	local code = subinstr("`code'", "M0", "M", 1)
	local code = subinstr("`code'", "D0", "D", 1)
	local code = subinstr("`code'", "W0", "W", 1)
	return local code = lower("`code'")
end


* Download a Eurostat file to target, compressed or not
program define _eu_download
	syntax, url(string) target(string) [compressed sevenzip(string)]

	if "`compressed'" != "" {
		local gz `"`target'.gz"'
		capture copy `"`url'&compressed=true"' `"`gz'"', replace
		if !_rc {
			if c(os) == "Windows" {
				if `"`sevenzip'"' == "" local sevenzip "C:\Program Files\7-Zip\7zG.exe"
				capture confirm file `"`sevenzip'"'
				if _rc {
					noisily display as text "7-zip not found (`sevenzip'), use option 7zip(); downloading uncompressed instead."
					}
				else {
					local outdir = c(tmpdir)
					while inlist(substr(`"`outdir'"', -1, 1), "/", "\") {
						local outdir = substr(`"`outdir'"', 1, strlen(`"`outdir'"') - 1)
						}
					shell "`sevenzip'" x -y -o"`outdir'" "`gz'"
					}
				}
			else {
				shell gunzip -f "`gz'"
				}
			* Give the shell some time to finish
			local wait = 0
			capture confirm file `"`target'"'
			while _rc & `wait' < 30 {
				sleep 1000
				local ++wait
				capture confirm file `"`target'"'
				}
			capture erase `"`gz'"'
			capture confirm file `"`target'"'
			if !_rc exit
			noisily display as text "Decompression failed; downloading uncompressed instead."
			}
		}
	copy `"`url'&compressed=false"' `"`target'"', replace
end
