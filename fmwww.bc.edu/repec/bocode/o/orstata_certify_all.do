* Certifies the whole orstata suite in one run and keeps a log.
* Usage:  do orstata_certify_all.do
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
version 14.0
set more off
capture log close orcert
log using orstata_certification.log, replace text name(orcert)

di as txt "orstata certification"
di as txt "Stata " c(stata_version) " (" c(flavor) "), " c(os) ", " c(current_date) " " c(current_time)
foreach c in orstata orsimplex ortransport orassign orqueue {
    capture noisily which `c'
}

local scripts orstata_cert orsimplex_cert ortransport_cert orassign_cert orqueue_cert
local npass 0
local nfail 0
local failed ""
foreach f of local scripts {
    di _n as res "{hline 72}" _n "Running `f'.do" _n "{hline 72}"
    capture findfile `f'.do
    if _rc {
        di as err "`f'.do not found: run {cmd:net get orstata} or place the file in the working directory"
        local ++nfail
        local failed `failed' `f'
        continue
    }
    local fn `"`r(fn)'"'
    capture noisily do `"`fn'"'
    if _rc {
        local ++nfail
        local failed `failed' `f'
        di as err "`f' FAILED with error r(" _rc ")"
    }
    else {
        local ++npass
        di as res "`f' passed"
    }
}

di _n as res "{hline 72}"
di as res "Certification summary: " as txt "`npass' script(s) passed, " ///
    as `=cond(`nfail' > 0, "err", "txt")' "`nfail' failed"
if `nfail' > 0 {
    di as err "Failed: `failed'"
    di as err "See orstata_certification.log for the first failing assertion in each script."
}
else di as res "All orstata commands are certified on this installation."
di as res "{hline 72}"
log close orcert
if `nfail' > 0 exit 9
