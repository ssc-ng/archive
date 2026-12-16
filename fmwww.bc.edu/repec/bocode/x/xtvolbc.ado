*! xtvolbc 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Split-panel jackknife bias correction for fixed-effects panel GARCH models
program define xtvolbc, eclass
    version 15
    if replay() {
        if "`e(cmd2)'" != "xtvolbc" error 301
        xtvol `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, VMODel(string) MG Level(cilevel) *]
    if "`mg'" != "" {
        di as err "xtvolbc corrects pooled fixed-effects estimators; mg is not allowed"
        exit 198
    }
    if "`vmodel'" == "" local vmodel garch
    local opts model(`vmodel') `options'

    tempname bf Vf b1 b2 bs est
    tempvar s rk nk h1 h2

    di as txt "Full sample ..."
    quietly xtvol `varlist' `if' `in', `opts'
    matrix `bf' = e(b)
    matrix `Vf' = e(V)
    local ivar `e(ivar)'
    local tvar `e(tvar)'
    local cth ""
    if e(cthreshold) < . local cth "cthreshold(`=e(cthreshold)')"
    quietly gen byte `s' = e(sample)
    estimates store `est'

    quietly bysort `ivar' (`tvar'): gen long `rk' = sum(`s') if `s'
    quietly bysort `ivar': egen long `nk' = total(`s')
    quietly gen byte `h1' = `s' & `rk' <= floor(`nk'/2)
    quietly gen byte `h2' = `s' & `rk' >  floor(`nk'/2) & `rk' < .

    di as txt "First half of each panel ..."
    capture quietly xtvol `varlist' if `h1', `opts'
    if _rc {
        di as err "estimation on the first half-panel failed"
        quietly estimates restore `est'
        exit 430
    }
    matrix `b1' = e(b)
    di as txt "Second half of each panel ..."
    capture quietly xtvol `varlist' if `h2', `opts'
    if _rc {
        di as err "estimation on the second half-panel failed"
        quietly estimates restore `est'
        exit 430
    }
    matrix `b2' = e(b)
    quietly estimates restore `est'
    estimates drop `est'

    local n0 : colfullnames `bf'
    local n1 : colfullnames `b1'
    local n2 : colfullnames `b2'
    if (`"`n0'"' != `"`n1'"') | (`"`n0'"' != `"`n2'"') {
        di as err "half-panel estimates do not have the same parameters as the full-sample fit"
        exit 498
    }
    matrix `bs' = 2*`bf' - 0.5*(`b1' + `b2')
    tempname bfc b1c b2c bias
    matrix `bfc' = `bf'
    matrix `b1c' = `b1'
    matrix `b2c' = `b2'
    matrix `bias' = `bf' - `bs'
    * ereturn repost moves `bs' into e(b), so keep a copy for the persistence step
    tempname bsc
    matrix `bsc' = `bs'
    ereturn repost b = `bs'

    quietly xtvol `varlist' if e(sample), `opts' `cth' persb(`bsc') persv(`Vf')
    ereturn scalar pers    = `xvc_pers'
    ereturn scalar pers_se = `xvc_perse'
    if `xvc_pers' > 0 & `xvc_pers' < 1 ereturn scalar halflife = ln(.5)/ln(`xvc_pers')
    else ereturn scalar halflife = .
    ereturn matrix b_full  = `bfc'
    ereturn matrix b_half1 = `b1c'
    ereturn matrix b_half2 = `b2c'
    ereturn matrix bias    = `bias'
    ereturn local bc    "spj"
    ereturn local title "`e(title)', split-panel jackknife corrected"
    ereturn local cmd2  "xtvolbc"
    _xtvol_display, level(`level')
    di as txt "Bias correction: split-panel jackknife (Dhaene and Jochmans 2015),"
    di as txt "  b(SPJ) = 2 b(full) - [b(half 1) + b(half 2)]/2, panels split in time at their midpoint."
    di as txt "  Standard errors are those of the full-sample estimator; e(bias) holds b(full) - b(SPJ)."
end
