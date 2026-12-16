*! xtvolgarchx 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel GARCH-X: exogenous variance regressors and volatility marginal effects
program define xtvolgarchx, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolgarchx" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] , HET(varlist numeric ts) [VMODel(string) *]
    if "`vmodel'" == "" local vmodel garch
    if inlist("`vmodel'", "midas", "garchmidas") {
        di as err "use xtvolmidas for mixed-frequency variance regressors"
        exit 198
    }
    xtvol `varlist' `if' `in', model(`vmodel') het(`het') `options' cmdname(xtvolgarchx)
end
