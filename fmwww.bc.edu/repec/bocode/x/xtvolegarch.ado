*! xtvolegarch 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel EGARCH (Nelson 1991) with pooled or unit-specific variance intercepts
program define xtvolegarch, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolegarch" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, MODel(string) *]
    if "`model'" != "" {
        di as err "model() is fixed by xtvolegarch"
        exit 198
    }
    xtvol `varlist' `if' `in', model(egarch) `options' cmdname(xtvolegarch)
end
