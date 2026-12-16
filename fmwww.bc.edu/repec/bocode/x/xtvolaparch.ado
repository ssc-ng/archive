*! xtvolaparch 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel asymmetric power ARCH (Ding, Granger and Engle 1993)
program define xtvolaparch, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolaparch" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, MODel(string) *]
    if "`model'" != "" {
        di as err "model() is fixed by xtvolaparch"
        exit 198
    }
    xtvol `varlist' `if' `in', model(aparch) `options' cmdname(xtvolaparch)
end
