*! xtvolrgarch 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel realized GARCH (Hansen, Huang and Shek 2012)
program define xtvolrgarch, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolrgarch" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, MODel(string) *]
    if "`model'" != "" {
        di as err "model() is fixed by xtvolrgarch"
        exit 198
    }
    xtvol `varlist' `if' `in', model(realized) `options' cmdname(xtvolrgarch)
end
