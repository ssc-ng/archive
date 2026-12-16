*! xtvolgarchm 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel GARCH-in-mean (Lee 2010 type)
program define xtvolgarchm, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolgarchm" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, VMODel(string) INMean(string) *]
    if "`vmodel'" == "" local vmodel garch
    if "`inmean'" == "" local inmean variance
    xtvol `varlist' `if' `in', model(`vmodel') inmean(`inmean') `options' cmdname(xtvolgarchm)
end
