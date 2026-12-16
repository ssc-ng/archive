*! xtvolgjr 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel GJR-GARCH (Glosten, Jagannathan and Runkle 1993) and Zakoian TGARCH
program define xtvolgjr, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolgjr" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, ZAKoian *]
    if "`zakoian'" != "" {
        xtvol `varlist' `if' `in', model(tgarch) `options' cmdname(xtvolgjr)
    }
    else {
        xtvol `varlist' `if' `in', model(gjr) `options' cmdname(xtvolgjr)
    }
end
