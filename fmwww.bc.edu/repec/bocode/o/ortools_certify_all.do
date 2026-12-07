* ortools_certify_all.do -- runs every certification and example script for
* pertcpm and invmodel, continues past failures, and prints a summary.
* Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
*
* Usage: put this file in the folder that holds the four scripts below
*        (net install ..., all copies them there), then type
*            do ortools_certify_all.do
*        A full log is written to ortools_certify_all.log in that folder.

version 16
clear all
set more off
discard

capture log close _ortools_cert
log using ortools_certify_all.log, replace text name(_ortools_cert)

di as txt _n "{hline 70}"
di as txt "Certification of pertcpm and invmodel"
di as txt "Stata " c(stata_version) " (" c(flavor) "), " c(os) ", " c(current_date) " " c(current_time)
di as txt "{hline 70}"
which pertcpm
which invmodel

local scripts pertcpm_cert.do invmodel_cert.do pertcpm_examples.do invmodel_examples.do
local k 0
foreach f of local scripts {
    local ++k
    local name`k' "`f'"
    capture confirm file "`f'"
    if _rc {
        local rc`k' 601
        local t`k' .
        di as err _n "`f' not found in the current folder (" c(pwd) ")"
        continue
    }
    di as txt _n "{hline 70}" _n "Running `f'" _n "{hline 70}"
    local start = clock("`c(current_date)' `c(current_time)'", "DMYhms")
    capture noisily do "`f'"
    local rc`k' = _rc
    local t`k' = (clock("`c(current_date)' `c(current_time)'", "DMYhms") - `start')/1000
    * restore a clean state before the next script
    capture log close _all
    log using ortools_certify_all.log, append text name(_ortools_cert)
    clear all
    discard
    capture graph drop _all
    capture macro drop PCPM_CERTDATA
}

/* ---------------- summary ---------------- */
di as txt _n "{hline 70}"
di as txt "SUMMARY"
di as txt "{hline 70}"
di as txt %-28s "Script" %12s "Result" %12s "Seconds" %12s "Code"
di as txt "{hline 70}"
local nfail 0
forvalues i = 1/`k' {
    if `rc`i'' == 0 local res "PASSED"
    else {
        local res "FAILED"
        local ++nfail
    }
    di as txt %-28s "`name`i''" as res %12s "`res'" %12.0f `t`i'' %12.0f `rc`i''
}
di as txt "{hline 70}"
if `nfail' == 0 {
    di as res "All `k' scripts passed: pertcpm and invmodel are certified on this installation."
}
else {
    di as err "`nfail' of `k' script(s) failed. The log ortools_certify_all.log shows the"
    di as err "first failing command in each failed script; send that part for correction."
}
log close _ortools_cert
if `nfail' exit 9
