*! xtvolst 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel smooth-transition and threshold GARCH
program define xtvolst, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolst" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, MODel(string) *]
    if "`model'" != "" {
        di as err "model() is fixed by xtvolst"
        exit 198
    }
    xtvol `varlist' `if' `in', model(stgarch) `options' cmdname(xtvolst)
end
