*! xtvolmg 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Mean-group heterogeneous panel GARCH (Pesaran and Smith 1995 type averaging)
program define xtvolmg, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolmg" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, VMODel(string) *]
    if "`vmodel'" == "" local vmodel garch
    xtvol `varlist' `if' `in', model(`vmodel') mg `options' cmdname(xtvolmg)
end
