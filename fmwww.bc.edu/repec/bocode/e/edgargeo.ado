*! version 1.1.0 27dec2026 Onyedika Nwankwo, MetricsHour
*! Licence: MIT. Source: SEC EDGAR.
*! Dataset page: https://metricshour.com/research/datasets/geo-revenue/
*! Archived snapshot concept DOI: 10.5281/zenodo.24744818

program define edgargeo
    version 14.0
    syntax, CLEAR [Ticker(string) Year(integer 0) Line(string) Label(string)]

    if "`line'" != "" & !inlist(lower("`line'"), "revenue", "segment", "long_lived_assets") {
        display as error "line() must be revenue, segment or long_lived_assets"
        exit 198
    }

    quietly findfile edgargeo_data.csv
    local datafile "`r(fn)'"

    quietly import delimited using "`datafile'", clear varnames(1) stringcols(_all)
    quietly destring fiscal_year amount pct yoy_pp, replace force

    if "`ticker'" != "" {
        quietly keep if ticker == upper("`ticker'")
    }
    if `year' != 0 {
        quietly keep if fiscal_year == `year'
    }
    if "`line'" != "" {
        quietly keep if line_type == lower("`line'")
    }
    if "`label'" != "" {
        quietly keep if strpos(lower(label), lower("`label'")) > 0
    }

    sort ticker fiscal_year line_type label

    label variable ticker "Company ticker"
    label variable fiscal_year "Fiscal year"
    label variable line_type "revenue, segment or long_lived_assets"
    label variable label "Geography or segment label exactly as filed"
    label variable amount "Reported amount in filing currency"
    label variable pct "Share of consolidated total, percent"
    label variable yoy_pp "Year on year change in share, percentage points"
    label variable iso_codes "ISO country codes where the label maps cleanly"
    label variable form "SEC form: 10-K, 20-F or 40-F"
    label variable accession "SEC EDGAR accession number"
    label variable filed_at "Filing date"
    label variable period_end "Fiscal period end date"
    label variable currency "Filing currency"
    label variable cik "SEC Central Index Key"

    notes: Geographic, segment and long-lived asset lines extracted from SEC EDGAR Form 10-K, 20-F and 40-F filings. Snapshot 2026-12-27: 583 tickers (581 distinct CIKs), 27166 rows (20062 revenue, 4005 segment, 3099 long-lived assets) before filtering.
    notes: Source: SEC EDGAR. Licence: MIT.
    notes: Dataset page and methodology: https://metricshour.com/research/datasets/geo-revenue/
    notes: Archived snapshot concept DOI: 10.5281/zenodo.24744818

    local n = _N
    display as text "edgargeo: `n' rows loaded. Source: SEC EDGAR. Licence: MIT."
end
