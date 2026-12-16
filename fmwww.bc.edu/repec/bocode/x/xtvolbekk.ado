*! xtvolbekk 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel BEKK(1,1) multivariate GARCH with pooled dynamics and unit variance targeting
program define xtvolbekk, eclass sortpreserve
    version 15
    if replay() {
        if "`e(cmd)'" != "xtvolbekk" error 301
        syntax [, Level(cilevel)]
        _xtvolbekk_display, level(`level')
        exit
    }
    syntax varlist(min=2 max=4 numeric ts) [if] [in] [, XVars(varlist numeric ts) ///
        DIAGonal noVT VCE(string) TECHnique(string) ITERate(integer 300) TRACE      ///
        Level(cilevel) ]
    _xtvol_load
    if "`technique'" == "" local technique nr
    _xt, trequired
    local ivar `r(ivar)'
    local tvar `r(tvar)'
    marksample touse
    markout `touse' `xvars'
    tsrevar `varlist'
    local yv `r(varlist)'
    local xv ""
    if "`xvars'" != "" {
        tsrevar `xvars'
        local xv `r(varlist)'
    }
    tempvar gi gt
    quietly egen long `gi' = group(`ivar') if `touse'
    quietly egen long `gt' = group(`tvar') if `touse'
    quietly summarize `gt', meanonly
    local TT = r(max)
    _xtvol_vceparse `vce'
    local vtype `s(vtype)'
    local dkl `s(dkl)'
    local vcetype `s(vcetype)'
    local vcelab `s(vcelab)'
    if `vtype' >= 5 {
        di as err "vce(bootstrap) is available for the univariate xtvol models only"
        exit 198
    }
    if `dkl' < 0 local dkl = floor(4*(`TT'/100)^(2/9))
    local vtc = ("`vt'" != "novt")
    local dg  = ("`diagonal'" != "")
    local xv_maxiter `iterate'
    local xv_trace = ("`trace'" != "")
    local xv_tech `technique'
    tempname b V
    mata: xv_bekk("`yv'", "`xv'", "`gi'", "`gt'", "`touse'", `vtc', `dg', "`b'", "`V'", `vtype', `dkl')
    if matmissing(`V') {
        di as txt "(note: missing variance entries set to zero)"
        mata: st_replacematrix("`V'", editmissing(st_matrix("`V'"), 0))
    }
    ereturn post `b' `V', esample(`touse') obs(`xv_nobs')
    ereturn scalar N_g  = `xv_N'
    ereturn scalar T    = `xv_T'
    ereturn scalar ll   = `xv_ll'
    ereturn scalar converged = `xv_conv'
    ereturn scalar pers = `xv_pers'
    local kser : word count `varlist'
    ereturn scalar k_series = `kser'
    ereturn local depvar "`varlist'"
    ereturn local xvars "`xvars'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    local vtl = cond(`vtc', "unit-specific variance targeting", "common C matrix")
    local fml = cond(`dg', "diagonal", "full")
    ereturn local vt "`vtl'"
    ereturn local form "`fml'"
    ereturn local vce "`vcelab'"
    if "`vcetype'" != "" ereturn local vcetype "`vcetype'"
    ereturn local title "Panel BEKK(1,1)-GARCH"
    ereturn local cmd "xtvolbekk"
    _xtvolbekk_display, level(`level')
end

program define _xtvolbekk_display
    version 15
    syntax [, Level(cilevel)]
    di _n as txt "`e(title)', `e(form)' A and B"
    di as txt "Panel variable: " as res abbrev("`e(ivar)'", 14) ///
        _col(49) as txt "Number of obs" _col(67) "=" as res %10.0fc e(N)
    di as txt "Time variable:  " as res abbrev("`e(tvar)'", 14) ///
        _col(49) as txt "Number of panels" _col(67) "=" as res %10.0fc e(N_g)
    di as txt "Intercept:      " as res "`e(vt)'" ///
        _col(49) as txt "Log likelihood" _col(67) "=" as res %10.3f e(ll)
    di as txt "Series:         " as res "`e(depvar)'"
    di
    ereturn display, level(`level')
    di as txt "H(t) = C C' + A' e(t-1) e(t-1)' A + B' H(t-1) B;  series ordered as listed."
    di as txt "a_ij (i != j): spillover of shocks in series i to the variance/covariance of series j."
    di as txt "Persistence: largest |eigenvalue| of A#A + B#B = " as res %7.4f e(pers)
    if e(converged) == 0 di as err "Warning: convergence not achieved"
end
