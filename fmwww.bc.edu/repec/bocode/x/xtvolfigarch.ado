*! xtvolfigarch 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel FIGARCH(1,d,1) long-memory volatility (Baillie, Bollerslev and Mikkelsen 1996)
program define xtvolfigarch, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolfigarch" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, MODel(string) *]
    if "`model'" != "" {
        di as err "model() is fixed by xtvolfigarch"
        exit 198
    }
    xtvol `varlist' `if' `in', model(figarch) `options' cmdname(xtvolfigarch)
end
