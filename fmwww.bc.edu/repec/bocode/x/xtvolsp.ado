*! xtvolsp 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Spatiotemporal panel GARCH with spatially lagged ARCH and GARCH terms
program define xtvolsp, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolsp" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] , Wmatrix(name) [VMODel(string) *]
    if "`vmodel'" == "" local vmodel garch
    if !inlist("`vmodel'", "garch", "gjr") {
        di as err "vmodel() must be garch or gjr"
        exit 198
    }
    xtvol `varlist' `if' `in', model(`vmodel') wmatrix(`wmatrix') `options' cmdname(xtvolsp)
end
