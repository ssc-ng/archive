*! nardlkit_p 1.0.0  23dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
program define nardlkit_p
    version 14.0
    syntax newvarname [if] [in] [, XB Residuals ECT LEVel]
    local n : word count `xb' `residuals' `ect' `level'
    if (`n' > 1) {
        di as err "only one statistic is allowed"
        exit 198
    }
    local w "`xb'`residuals'`ect'`level'"
    if ("`w'" == "") local w xb
    nardlkit _predict `typlist' `varlist' `if' `in', what(`w')
    local l1 "Fitted D.`e(depvar)'"
    if ("`w'" == "residuals") local l1 "Residuals"
    if ("`w'" == "ect") local l1 "Error-correction term"
    if ("`w'" == "level") local l1 "Fitted `e(depvar)', one step ahead"
    label variable `varlist' "`l1'"
end
