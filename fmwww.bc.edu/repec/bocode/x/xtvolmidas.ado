*! xtvolmidas 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel GARCH-MIDAS (Engle, Ghysels and Sohn 2013)
program define xtvolmidas, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolmidas" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, MODel(string) *]
    if "`model'" != "" {
        di as err "model() is fixed by xtvolmidas"
        exit 198
    }
    xtvol `varlist' `if' `in', model(midas) `options' cmdname(xtvolmidas)
end
