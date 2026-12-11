*! version 0.8.2  09dec2026  Thomas P. Romano
*! findata: load FinData (World Bank Financial Development Data) from Data360

program define findata, rclass
    version 14.0
    syntax [, CLEAR ALL SERies(string) COUNtries(string)                ///
        YEARs(numlist integer) AGGregates LONG REFRESH noCACHE URL(string)]

    * ---- option checks -------------------------------------------------
    if c(changed) & "`clear'" == "" error 4

    if "`all'" != "" & `"`series'"' != "" {
        di as err "options {bf:all} and {bf:series()} may not be combined"
        exit 198
    }

    if `"`url'"' == "" {
        local url "https://data360files.worldbank.org/data360-data/data/WB_FINDATA"
    }

    * The 16 indices, in the order of the FinData website file
    local indices OFD FI FM FI_depth FI_access FI_eff FM_depth FM_access ///
        FM_eff BK NB EM DM Depth Access Efficiency

    * index: the 16 indices (FD_FDI_OVRL.csv, about 25 MB)
    * full:  indices and indicators (WB_FINDATA.csv, about 130 MB)
    local which "index"
    if "`all'" != "" local which "full"
    foreach s of local series {
        local isindex 0
        foreach i of local indices {
            if lower("`s'") == lower("`i'") local isindex 1
        }
        if !`isindex' local which "full"
    }
    if "`which'" == "full" local file "`url'/WB_FINDATA.csv"
    else                   local file "`url'/FD_FDI_OVRL.csv"

    * ---- local copy --------------------------------------------------------
    * Downloads are kept in the folder findata inside PLUS, so that later
    * calls load in seconds. -refresh- downloads again; -nocache- skips it.
    * The number in the file name changes when the stored layout changes.
    if "`cache'" != "nocache" {
        local cachedir  "`c(sysdir_plus)'findata"
        local cachefile "`cachedir'/findata_`which'_2.dta"
        capture mkdir "`cachedir'"
        mata: st_local("ok", strofreal(direxists(st_local("cachedir"))))
        if "`ok'" != "1" {
            di as err "could not create the folder `cachedir' for the local copy"
            di as err "specify {bf:nocache} to download without keeping a local copy"
            exit 603
        }
    }

    * The data are loaded from, and saved through, a temporary file, so that
    * a later -save, replace- by the user cannot overwrite the local copy.
    tempfile work
    capture confirm file "`cachefile'"
    if "`cache'" != "nocache" & "`refresh'" == "" & !_rc {
        quietly copy "`cachefile'" "`work'", replace
        use "`work'", clear
        local dldate : char _dta[findata_date]
        di as txt "(using the copy of FinData downloaded on `dldate';" ///
            " specify {bf:refresh} to download it again)"
    }
    else {
        _findata_download `"`file'"' `"`indices'"'
        local dldate "`c(current_date)'"
        char _dta[findata_date] "`dldate'"
        if "`cache'" != "nocache" {
            quietly compress
            quietly save "`work'"
            quietly copy "`work'" "`cachefile'", replace
            di as txt "(saved a local copy: `cachefile')"
        }
    }

    * ---- aggregates ------------------------------------------------------
    * Regional, income-group and world aggregates are dropped unless
    * -aggregates- is specified; then -type- tells them apart from economies.
    local regions AFE AFW EAS ECS LCN MEA NAC SAS
    local incomes HIC UMC LMC LIC
    quietly generate str12 type = "Economy"
    foreach a of local regions {
        quietly replace type = "Region" if cncode == "`a'"
    }
    foreach a of local incomes {
        quietly replace type = "Income group" if cncode == "`a'"
    }
    quietly replace type = "World" if cncode == "WLD"
    if "`aggregates'" == "" {
        quietly drop if type != "Economy"
        drop type
    }

    * ---- filters -------------------------------------------------------
    if `"`series'"' != "" {
        _findata_keep series `series'
    }
    if `"`countries'"' != "" {
        _findata_keep cncode `countries'
    }
    if "`years'" != "" {
        tempvar k
        quietly generate byte `k' = 0
        foreach y of local years {
            quietly replace `k' = 1 if year == `y'
        }
        quietly keep if `k'
        drop `k'
    }
    if _N == 0 {
        di as err "no observations match the options specified"
        exit 2000
    }

    * ---- names, labels and units of the FinData website file --------------
    _findata_meta
    quietly replace cn = "Puerto Rico (U.S.)" if cncode == "PRI"
    quietly replace cn = "Somalia, Fed. Rep." if cncode == "SOM"
    quietly replace cn = "Viet Nam"           if cncode == "VNM"

    quietly levelsof series, local(slist) clean
    foreach s of local slist {
        if `"`lab_`s''"' == "" {
            di as err "series `s' is not in the FinData metadata known to findata"
            exit 459
        }
        quietly replace series_name = `"`lab_`s''"'  if series == "`s'"
        quietly replace unit        = `"`unit_`s''"' if series == "`s'"
    }

    local idvars cncode cn
    if "`aggregates'" != "" local idvars cncode cn type

    * ---- balanced panel ----------------------------------------------------
    * Every economy with data in the selection appears in every year of the
    * selection (the years in years(), or all years from the first to the
    * last with data), with empty values where there are no data.
    if "`years'" != "" local yrs `years'
    else {
        quietly summarize year
        numlist "`r(min)'/`r(max)'"
        local yrs `r(numlist)'
    }
    tempfile data econ ser
    quietly save "`data'"
    keep `idvars'
    quietly duplicates drop
    quietly save "`econ'"

    * ---- long --------------------------------------------------------------
    if "`long'" != "" {
        use "`data'", clear
        keep series series_name unit
        quietly duplicates drop
        quietly save "`ser'"
        _findata_grid "`econ'" `yrs'
        quietly cross using "`ser'"
        quietly merge 1:1 series cncode year using "`data'", ///
            keepusing(value) assert(master match) nogenerate

        order series series_name `idvars' year value unit
        sort series cncode year
        label variable series      "Series code"
        label variable series_name "Series name"
        label variable value       "Value"
        label variable unit        "Unit of measure"

        * Drop descriptive variables that take the same value in every
        * observation (e.g. series_name when one series is loaded). Their
        * value goes into the dataset notes and the label of -value-.
        local dropped
        local vlabel
        local vunit
        foreach v in series series_name unit {
            quietly count if `v' != `v'[1]
            if r(N) == 0 {
                local dropped `dropped' `v'
                notes _dta: `v' = `=`v'[1]' for all observations.
                if "`v'" == "series_name" local vlabel "`=series_name[1]'"
                if "`v'" == "unit"        local vunit  "`=unit[1]'"
            }
        }
        if "`vlabel'" != "" & "`vunit'" != "" local vlabel "`vlabel' (`vunit')"
        else if "`vunit'" != ""               local vlabel "Value (`vunit')"
        if "`vlabel'" != "" label variable value `"`vlabel'"'
        if "`dropped'" != "" drop `dropped'
    }

    * ---- wide (default) ----------------------------------------------------
    else {
        use "`data'", clear
        isid series cncode year
        keep cncode year series value
        quietly reshape wide value, i(cncode year) j(series) string
        rename value* *
        quietly save "`data'", replace

        _findata_grid "`econ'" `yrs'
        quietly merge 1:1 cncode year using "`data'", ///
            keepusing(`slist') assert(master match) nogenerate

        foreach s of local slist {
            label variable `s' `"`lab_`s''"'
            if `"`desc_`s''"' != "" notes `s': `desc_`s''
            notes `s': Unit: `unit_`s''
        }

        * column order of the FinData website file
        local present
        foreach s of local siteorder {
            capture confirm variable `s', exact
            if !_rc local present `present' `s'
        }
        local typevar
        if "`aggregates'" != "" local typevar type
        order cn cncode `typevar' year `present'
        sort cncode year
    }

    label variable year "Reference year"
    if "`aggregates'" != "" {
        label variable cncode "Economy or aggregate code"
        label variable cn     "Economy or aggregate name"
        label variable type   "Economy, region, income group or world"
    }
    else {
        label variable cncode "ISO 3 country code"
        label variable cn     "Country name"
    }

    char _dta[findata_date]
    notes _dta: FinData downloaded from `file' on `dldate'.

    quietly count
    di as txt "(" as res r(N) as txt " observations; FinData downloaded on `dldate')"
    di as txt "Please cite: Bertay, Feyen, Mare, Marzluf and Sourrouille (2026)." ///
        " The Financial Development Data: Methodology for Measuring Financial" ///
        " Development. Washington, DC: World Bank Group."

    return local source "`file'"
    return local date   "`dldate'"
end

* Download one FinData file, import it, and leave a tidy long dataset in
* memory: series series_name cncode cn year value unit
program define _findata_download
    args file indices

    tempfile tmp
    local csv "`tmp'.csv"

    di as txt "Downloading `file'..."
    capture copy "`file'" "`csv'", replace
    if _rc {
        local rc = _rc
        di as err "could not download `file'"
        di as err "check your internet connection, or whether the file has moved (see option {bf:url()})"
        exit `rc'
    }

    capture noisily quietly import delimited using "`csv'", clear      ///
        varnames(1) case(lower) stringcols(_all) encoding("utf-8")    ///
        bindquotes(strict)
    local rc = _rc
    capture erase "`csv'"
    if `rc' exit `rc'

    local needed indicator indicator_label segment ev_criteria ref_area ///
        ref_area_label time_period obs_value unit_measure_label
    foreach v of local needed {
        capture confirm variable `v'
        if _rc {
            quietly ds
            di as err "unexpected file layout in `file': variable `v' not found"
            di as err "variables in file: `r(varlist)'"
            exit 111
        }
    }
    keep `needed'

    * the files have a row for every economy-year, with an empty value
    * where there are no data; drop those rows
    quietly drop if obs_value == ""

    * Series codes as in the FinData website file: indicators drop the FD_
    * prefix (FD_SCOIMF01 -> SCOIMF01); the 16 indices share the Data360 code
    * FD_FDI_OVRL and are told apart by segment and dimension.
    quietly generate str12 series = subinstr(indicator, "FD_", "", 1)
    tempvar idx seg dim
    quietly generate byte `idx' = indicator == "FD_FDI_OVRL"
    quietly generate str4 `seg' = cond(segment == "NBFI", "NB", segment)
    quietly generate str12 `dim' = ""
    quietly replace `dim' = "depth"  if ev_criteria == "DH"
    quietly replace `dim' = "access" if ev_criteria == "AC"
    quietly replace `dim' = "eff"    if ev_criteria == "EF"
    quietly replace series = `seg' + cond(`dim' != "", "_" + `dim', "") ///
        if `idx' & segment != "_T"
    quietly replace series = "OFD"        if `idx' & segment == "_T" & ev_criteria == "_T"
    quietly replace series = "Depth"      if `idx' & segment == "_T" & ev_criteria == "DH"
    quietly replace series = "Access"     if `idx' & segment == "_T" & ev_criteria == "AC"
    quietly replace series = "Efficiency" if `idx' & segment == "_T" & ev_criteria == "EF"

    tempvar known
    quietly generate byte `known' = !`idx'
    foreach i of local indices {
        quietly replace `known' = 1 if series == "`i'"
    }
    quietly count if !`known'
    if r(N) {
        di as err "unexpected segment and dimension codes for FD_FDI_OVRL in `file'"
        exit 459
    }

    * Series names: the index names of the FinData website file; for
    * indicators, the Data360 indicator name
    quietly generate str244 series_name = indicator_label
    quietly replace series_name = "Overall Financial Development index"   if series == "OFD"
    quietly replace series_name = "Financial Institutions index"          if series == "FI"
    quietly replace series_name = "Financial Markets index"               if series == "FM"
    quietly replace series_name = "Financial Institutions Depth index"    if series == "FI_depth"
    quietly replace series_name = "Financial Institutions Access index"   if series == "FI_access"
    quietly replace series_name = "Financial Institutions Efficiency index" if series == "FI_eff"
    quietly replace series_name = "Financial Markets Depth index"         if series == "FM_depth"
    quietly replace series_name = "Financial Markets Access index"        if series == "FM_access"
    quietly replace series_name = "Financial Markets Efficiency index"    if series == "FM_eff"
    quietly replace series_name = "Banks index"                           if series == "BK"
    quietly replace series_name = "Non-Bank Financial Institutions index" if series == "NB"
    quietly replace series_name = "Equity Markets index"                  if series == "EM"
    quietly replace series_name = "Debt Markets index"                    if series == "DM"
    quietly replace series_name = "Financial Depth index"                 if series == "Depth"
    quietly replace series_name = "Financial Access index"                if series == "Access"
    quietly replace series_name = "Financial Efficiency index"            if series == "Efficiency"

    rename ref_area           cncode
    rename ref_area_label     cn
    rename time_period        year
    rename obs_value          value
    rename unit_measure_label unit
    quietly replace unit = "Index score (0-100)" if `idx'

    keep series series_name cncode cn year value unit
    quietly destring year value, replace
end

* Keep observations where -var- equals one of the listed values (ignoring
* case); stop with an error if a listed value does not occur in the data
program define _findata_keep
    gettoken var 0 : 0
    tempvar k
    quietly generate byte `k' = 0
    foreach c of local 0 {
        quietly count if lower(`var') == lower("`c'")
        if r(N) == 0 {
            di as err "`c' not found in `var'"
            exit 111
        }
        quietly replace `k' = 1 if lower(`var') == lower("`c'")
    }
    quietly keep if `k'
end

* Leave in memory every combination of the economies in -econ- and the
* listed years
program define _findata_grid
    gettoken econ yrs : 0
    local ny : word count `yrs'
    clear
    quietly set obs `ny'
    quietly generate int year = .
    forvalues i = 1/`ny' {
        quietly replace year = `: word `i' of `yrs'' in `i'
    }
    quietly cross using "`econ'"
end

* Series labels, units and descriptions from the metadata sheet of the FinData
* website file (version of 16 November 2026), set as locals in the caller.
program define _findata_meta
    c_local siteorder ///
        OFD FI FM FI_depth FI_access FI_eff FM_depth FM_access ///
        FM_eff BK NB EM DM Depth Access Efficiency ///
        SCOIMF01 SCOIMF02 SCOBIS01 SCOFIN01 SCOFIN02 SCOFIN03 SCOESS02 SCOESS01 ///
        SCOFIT01 SCOFIT02 SCOFIT04 SCOFIT03 SCOFSI01 SCOFSI02 SCONBF01 SCONBF02 ///
        SCONBF03 SCOSEX01 SCOSEX02 SCOPIT01 SCOPIT02 SCOSEX04 SCOPIT03 SCOPIT04 ///
        SCOSEX03 SCOBBG02 SCOBBG01 SCOBIS02 SCOBIS03 SCODEA01 SCODEA02 SCODEA03 ///
        SCOBBG03 SCOIMF03 SSUAXC01 SSUAXC02 SSUAXC03 SSUESS01 SSUESS02 SSUESS03 ///
        SSUFAS01 SSUFAS02 SSUFAS03 SSUFAS04 SSUFAS05 SSUFAS06 SSUFIN01 SSUFIT01 ///
        SSUFIT02 SSUFIT10 SSUFIT11 SSUFIT12 SSUFIT13 SSUFIT14 SSUFSI01 SSUFSI02 ///
        SSUIMF01 SSUIMF02 SSUIMF03 SSUIRS01 SSUOTH01 SSUOTH02 SSUREM01 SSUSUS01 ///
        SSUSUS02 SSUSUS03 SSUSUS04
    c_local lab_OFD `"Overall Financial Development index"'
    c_local unit_OFD `"Index score (0–100)"'
    c_local desc_OFD `"Overall Financial Development index. Composite index measuring financial development across financial institutions and financial markets."'
    c_local lab_FI `"Financial Institutions index"'
    c_local unit_FI `"Index score (0–100)"'
    c_local desc_FI `"Financial Institutions index. Composite index measuring the depth, access, and efficiency of financial institutions."'
    c_local lab_FM `"Financial Markets index"'
    c_local unit_FM `"Index score (0–100)"'
    c_local desc_FM `"Financial Markets index. Composite index measuring the depth, access, and efficiency of financial markets."'
    c_local lab_FI_depth `"Financial Institutions Depth index"'
    c_local unit_FI_depth `"Index score (0–100)"'
    c_local desc_FI_depth `"Financial Institutions Depth index. Measures the depth of banks and non-bank financial institutions."'
    c_local lab_FI_access `"Financial Institutions Access index"'
    c_local unit_FI_access `"Index score (0–100)"'
    c_local desc_FI_access `"Financial Institutions Access index. Measures access to financial services provided by banks."'
    c_local lab_FI_eff `"Financial Institutions Efficiency index"'
    c_local unit_FI_eff `"Index score (0–100)"'
    c_local desc_FI_eff `"Financial Institutions Efficiency index. Measures the efficiency of banking activities."'
    c_local lab_FM_depth `"Financial Markets Depth index"'
    c_local unit_FM_depth `"Index score (0–100)"'
    c_local desc_FM_depth `"Financial Markets Depth index. Measures the depth of equity and debt markets."'
    c_local lab_FM_access `"Financial Markets Access index"'
    c_local unit_FM_access `"Index score (0–100)"'
    c_local desc_FM_access `"Financial Markets Access index. Measures access to equity and debt markets."'
    c_local lab_FM_eff `"Financial Markets Efficiency index"'
    c_local unit_FM_eff `"Index score (0–100)"'
    c_local desc_FM_eff `"Financial Markets Efficiency index. Measures the efficiency of equity and debt markets."'
    c_local lab_BK `"Banks index"'
    c_local unit_BK `"Index score (0–100)"'
    c_local desc_BK `"Banks index. Composite index measuring the depth, access, and efficiency of the banking sector."'
    c_local lab_NB `"Non-Bank Financial Institutions index"'
    c_local unit_NB `"Index score (0–100)"'
    c_local desc_NB `"Non-Bank Financial Institutions index. Measures the depth of non-bank financial institutions."'
    c_local lab_EM `"Equity Markets index"'
    c_local unit_EM `"Index score (0–100)"'
    c_local desc_EM `"Equity Markets index. Composite index measuring the depth, access, and efficiency of equity markets."'
    c_local lab_DM `"Debt Markets index"'
    c_local unit_DM `"Index score (0–100)"'
    c_local desc_DM `"Debt Markets index. Composite index measuring the depth, access, and efficiency of debt markets."'
    c_local lab_Depth `"Financial Depth index"'
    c_local unit_Depth `"Index score (0–100)"'
    c_local desc_Depth `"Financial Depth index. Measures the depth of banks, non-bank financial institutions, equity markets, and debt markets."'
    c_local lab_Access `"Financial Access index"'
    c_local unit_Access `"Index score (0–100)"'
    c_local desc_Access `"Financial Access index. Measures access to banking services, equity markets, and debt markets."'
    c_local lab_Efficiency `"Financial Efficiency index"'
    c_local unit_Efficiency `"Index score (0–100)"'
    c_local desc_Efficiency `"Financial Efficiency index. Measures the efficiency of banks, equity markets, and debt markets."'
    c_local lab_SCOIMF01 `"Private credit by deposit money banks to GDP (%)"'
    c_local unit_SCOIMF01 `"Percentage"'
    c_local lab_SCOIMF02 `"Deposit money banks' assets to GDP (%)"'
    c_local unit_SCOIMF02 `"Percentage"'
    c_local lab_SCOBIS01 `"Consolidated international claims of BIS-reporting banks to GDP (%)"'
    c_local unit_SCOBIS01 `"Percentage"'
    c_local lab_SCOFIN01 `"Account at a bank or similar financial institution (%, age 15+)"'
    c_local unit_SCOFIN01 `"Percentage"'
    c_local lab_SCOFIN02 `"Borrowed from a formal bank or similar financial institution (%, age 15+)"'
    c_local unit_SCOFIN02 `"Percentage"'
    c_local lab_SCOFIN03 `"Made or received a digital payment (%, age 15+)"'
    c_local unit_SCOFIN03 `"Percentage"'
    c_local lab_SCOESS02 `"SMEs with a checking or savings account (% of SMEs)"'
    c_local unit_SCOESS02 `"Percentage"'
    c_local lab_SCOESS01 `"SMEs with a line of credit (% of SMEs)"'
    c_local unit_SCOESS01 `"Percentage"'
    c_local lab_SCOFIT01 `"Bank net interest margin (%)"'
    c_local unit_SCOFIT01 `"Percentage"'
    c_local lab_SCOFIT02 `"Bank cost-to-income ratio (%)"'
    c_local unit_SCOFIT02 `"Percentage"'
    c_local lab_SCOFIT04 `"Bank return on assets (%)"'
    c_local unit_SCOFIT04 `"Percentage"'
    c_local lab_SCOFIT03 `"Bank Z-score (standard deviations)"'
    c_local unit_SCOFIT03 `"Standard Deviations"'
    c_local lab_SCOFSI01 `"Bank nonperforming loans to gross loans (%)"'
    c_local unit_SCOFSI01 `"Percentage"'
    c_local lab_SCOFSI02 `"Bank Tier 1 capital to risk-weighted assets (%)"'
    c_local unit_SCOFSI02 `"Percentage"'
    c_local lab_SCONBF01 `"Insurance company assets to GDP (%)"'
    c_local unit_SCONBF01 `"Percentage"'
    c_local lab_SCONBF02 `"Pension fund assets to GDP (%)"'
    c_local unit_SCONBF02 `"Percentage"'
    c_local lab_SCONBF03 `"Mutual fund assets to GDP (%)"'
    c_local unit_SCONBF03 `"Percentage"'
    c_local lab_SCOSEX01 `"Stock market capitalization to GDP (%)"'
    c_local unit_SCOSEX01 `"Percentage"'
    c_local lab_SCOSEX02 `"Stock market total value traded to GDP (%)"'
    c_local unit_SCOSEX02 `"Percentage"'
    c_local lab_SCOPIT01 `"Private equity investment to GDP (%)"'
    c_local unit_SCOPIT01 `"Percentage"'
    c_local lab_SCOPIT02 `"Venture capital investment to GDP (%)"'
    c_local unit_SCOPIT02 `"Percentage"'
    c_local lab_SCOSEX04 `"Number of listed companies per 10 million adults"'
    c_local unit_SCOSEX04 `"Per 10 000 000 adults"'
    c_local lab_SCOPIT03 `"Private equity-backed firms per 10 million adults"'
    c_local unit_SCOPIT03 `"Per 10 000 000 adults"'
    c_local lab_SCOPIT04 `"Venture capital-backed firms per 10 million adults"'
    c_local unit_SCOPIT04 `"Per 10 000 000 adults"'
    c_local lab_SCOSEX03 `"Stock market turnover ratio (%)"'
    c_local unit_SCOSEX03 `"Percentage"'
    c_local lab_SCOBBG02 `"Free float on equity market (%)"'
    c_local unit_SCOBBG02 `"Percentage"'
    c_local lab_SCOBBG01 `"Stock price volatility"'
    c_local unit_SCOBBG01 `"Percentage"'
    c_local lab_SCOBIS02 `"Outstanding international public debt securities to GDP (%)"'
    c_local unit_SCOBIS02 `"Percentage"'
    c_local lab_SCOBIS03 `"Outstanding international private debt securities to GDP (%)"'
    c_local unit_SCOBIS03 `"Percentage"'
    c_local lab_SCODEA01 `"Bond issuance to GDP (%)"'
    c_local unit_SCODEA01 `"Percentage"'
    c_local lab_SCODEA02 `"Number of issuers of corporate debt per 10 million adults"'
    c_local unit_SCODEA02 `"Per 10 000 000 adults"'
    c_local lab_SCODEA03 `"Corporate debt issuance outside the top 5 companies to total issuance (%)"'
    c_local unit_SCODEA03 `"Percentage"'
    c_local lab_SCOBBG03 `"Quoted bid-ask spread on 5-year government bonds (basis points)"'
    c_local unit_SCOBBG03 `"Basis points"'
    c_local lab_SCOIMF03 `"Total debt in local currency to total debt (%)"'
    c_local unit_SCOIMF03 `"Percentage"'
    c_local lab_SSUAXC01 `"Life insurance premiums to GDP (%)"'
    c_local unit_SSUAXC01 `"Percentage"'
    c_local lab_SSUAXC02 `"Non-life insurance premiums to GDP (%)"'
    c_local unit_SSUAXC02 `"Percentage"'
    c_local lab_SSUAXC03 `"Insurance losses and expenses to gross earned premiums (%)"'
    c_local unit_SSUAXC03 `"Percentage"'
    c_local lab_SSUESS01 `"Fixed-asset purchases financed by NBFIs (%)"'
    c_local unit_SSUESS01 `"Percentage"'
    c_local lab_SSUESS02 `"Fully credit-constrained firms (% of firms)"'
    c_local unit_SSUESS02 `"Percentage"'
    c_local lab_SSUESS03 `"Firms using electronic payments (% of firms)"'
    c_local unit_SSUESS03 `"Percentage"'
    c_local lab_SSUFAS01 `"Commercial bank deposit accounts per 1,000 adults"'
    c_local unit_SSUFAS01 `"Per 1 000 adults"'
    c_local lab_SSUFAS02 `"Commercial bank loan accounts per 1,000 adults"'
    c_local unit_SSUFAS02 `"Per 1 000 adults"'
    c_local lab_SSUFAS03 `"Commercial bank branches per 100,000 adults"'
    c_local unit_SSUFAS03 `"Per 100 000 adults"'
    c_local lab_SSUFAS04 `"Life insurance policies per 1,000 adults"'
    c_local unit_SSUFAS04 `"Per 1 000 adults"'
    c_local lab_SSUFAS05 `"Non-life insurance policies per 1,000 adults"'
    c_local unit_SSUFAS05 `"Per 1 000 adults"'
    c_local lab_SSUFAS06 `"Branches of other deposit takers per 100,000 adults"'
    c_local unit_SSUFAS06 `"Per 100 000 adults"'
    c_local lab_SSUFIN01 `"Saved at a bank or similar financial institution (%, age 15+)"'
    c_local unit_SSUFIN01 `"Percentage"'
    c_local lab_SSUFIT01 `"Bank overheads to total assets (%)"'
    c_local unit_SSUFIT01 `"Percentage"'
    c_local lab_SSUFIT02 `"Bank equity capital to total assets (%)"'
    c_local unit_SSUFIT02 `"Percentage"'
    c_local lab_SSUFIT10 `"NBFI cost-to-income ratio (%)"'
    c_local unit_SSUFIT10 `"Percentage"'
    c_local lab_SSUFIT11 `"NBFI Z-score (standard deviations)"'
    c_local unit_SSUFIT11 `"Standard Deviations"'
    c_local lab_SSUFIT12 `"NBFI return on assets (%)"'
    c_local unit_SSUFIT12 `"Percentage"'
    c_local lab_SSUFIT13 `"NBFI equity capital to total assets (%)"'
    c_local unit_SSUFIT13 `"Percentage"'
    c_local lab_SSUFIT14 `"Credit by NBFIs to GDP (%)"'
    c_local unit_SSUFIT14 `"Percentage"'
    c_local lab_SSUFSI01 `"Bank Tier 1 capital to total assets (%)"'
    c_local unit_SSUFSI01 `"Percentage"'
    c_local lab_SSUFSI02 `"Bank regulatory capital to risk-weighted assets (%)"'
    c_local unit_SSUFSI02 `"Percentage"'
    c_local lab_SSUIMF01 `"Credit to government and state-owned enterprises to GDP (%)"'
    c_local unit_SSUIMF01 `"Percentage"'
    c_local lab_SSUIMF02 `"Deposit money banks' deposits to GDP (%)"'
    c_local unit_SSUIMF02 `"Percentage"'
    c_local lab_SSUIMF03 `"Bank credit-to-deposit ratio (%)"'
    c_local unit_SSUIMF03 `"Percentage"'
    c_local lab_SSUIRS01 `"Bank lending-deposit spread (percentage points)"'
    c_local unit_SSUIRS01 `"Percentage points"'
    c_local lab_SSUOTH01 `"Leasing volume to GDP (%)"'
    c_local unit_SSUOTH01 `"Percentage"'
    c_local lab_SSUOTH02 `"Factoring volume to GDP (%)"'
    c_local unit_SSUOTH02 `"Percentage"'
    c_local lab_SSUREM01 `"Average cost of sending USD 200 to the country (% of amount sent)"'
    c_local unit_SSUREM01 `"Percentage"'
    c_local lab_SSUSUS01 `"Green bond issuance to GDP (%)"'
    c_local unit_SSUSUS01 `"Percentage"'
    c_local lab_SSUSUS02 `"Other sustainable bond issuance to GDP (%)"'
    c_local unit_SSUSUS02 `"Percentage"'
    c_local lab_SSUSUS03 `"Sustainability-linked loan issuance to GDP (%)"'
    c_local unit_SSUSUS03 `"Percentage"'
    c_local lab_SSUSUS04 `"Other sustainable loan issuance to GDP (%)"'
    c_local unit_SSUSUS04 `"Percentage"'
end
