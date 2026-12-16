*! xtvolfcast 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel volatility forecasting: multi-step and pseudo out-of-sample one-step forecasts
program define xtvolfcast
    version 15
    syntax newvarname [, STEPs(integer 0) REPs(integer 500) SEED(string)   ///
        HOLDout(integer 0) REFit(integer 0) VAR(name) ALPha(real 0.05)    ///
        INTervals PATHs(integer 20) Level(cilevel) ]
    if "`e(cmd)'" != "xtvol" {
        di as err "xtvolfcast requires estimates from xtvol or one of its wrappers"
        exit 301
    }
    if (`steps' > 0) + (`holdout' > 0) != 1 {
        di as err "specify exactly one of steps() or holdout()"
        exit 198
    }
    if `alpha' <= 0 | `alpha' >= 1 {
        di as err "alpha() must be in (0,1)"
        exit 198
    }
    _xtvol_load
    local ivar `e(ivar)'
    local tvar `e(tvar)'
    local vars `e(xvvars)'
    local opts `e(xvopts)'
    local cth ""
    if e(cthreshold) < . local cth "cthreshold(`=e(cthreshold)')"
    if "`seed'" != "" set seed `seed'

    if "`intervals'" != "" & `steps' <= 0 {
        di as err "intervals requires steps()"
        exit 198
    }

    /* ------------- bootstrap forecast intervals (Pascual, Romo and Ruiz) */
    if "`intervals'" != "" {
        if "`var'" != "" {
            di as err "var() is available with holdout(); intervals stores VaR in `varlist'_var"
            exit 198
        }
        if "`e(mg)'" == "1" {
            di as err "intervals is not available after mean-group estimation"
            exit 198
        }
        if "`e(bstype)'" != "residual" {
            di as err "intervals needs the bootstrap parameter draws of a residual bootstrap:"
            di as err "refit the model with vce(bootstrap) [type(residual), the default]"
            exit 198
        }
        if `paths' < 1 {
            di as err "paths() must be at least 1"
            exit 198
        }
        if strlen("`varlist'") > 28 {
            di as err "the stub `varlist' is too long; use at most 28 characters"
            exit 198
        }
        foreach suf in _lo _hi _ylo _yhi _var _es {
            confirm new variable `varlist'`suf'
        }
        tempname b Bd ids M1 M2 M3 M4 M5 M6 M7
        tempvar s old step fu
        matrix `b' = e(b)
        matrix `Bd' = e(b_boot)
        local sch = cond("`e(bs_scheme)'" == "block", 2, cond("`e(bs_scheme)'" == "wild", 3, 1))
        local bl = e(bs_blocklen)
        if `bl' >= . local bl 0
        local wz = e(bs_winsorize)
        if `wz' >= . local wz 0
        quietly gen byte `s' = e(sample)
        di as txt "(simulating " as res rowsof(`Bd') as txt " parameter draws x " as res `paths' ///
            as txt " paths, " as res `steps' as txt " steps ahead ...)"
        quietly xtvol `vars' if `s', `opts' `cth' prrb(`b') prrd(`Bd') prrsteps(`steps') ///
            prrpaths(`paths') prrlev(`level') prralpha(`alpha') prrscheme(`sch') prrblen(`bl') ///
            prrwins(`wz') prrmats("`M1' `M2' `M3' `M4' `M5' `M6' `M7'") prrids(`ids')
        local npaths `xvc_prrn'
        quietly gen byte `old' = 1
        quietly tsappend, add(`steps')
        quietly bysort `ivar' (`tvar'): gen long `step' = sum(missing(`old')) if missing(`old')
        quietly gen byte `fu' = missing(`old')
        local j 0
        foreach suf in "" _lo _hi _ylo _yhi _var _es {
            local ++j
            quietly gen double `varlist'`suf' = .
            mata: xv_fillfc("`M`j''", "`ids'", "`ivar'", "`step'", "`varlist'`suf'", "`fu'")
        }
        label variable `varlist'      "Bootstrap mean forecast of h, 1-`steps' steps"
        label variable `varlist'_lo   "Lower `level'% bound of h (PRR bootstrap)"
        label variable `varlist'_hi   "Upper `level'% bound of h (PRR bootstrap)"
        label variable `varlist'_ylo  "Lower `level'% bound of y (PRR bootstrap)"
        label variable `varlist'_yhi  "Upper `level'% bound of y (PRR bootstrap)"
        label variable `varlist'_var  "VaR at alpha = `alpha' (PRR bootstrap)"
        label variable `varlist'_es   "Expected shortfall at alpha = `alpha' (PRR bootstrap)"
        quietly count if `fu'
        di as txt "(" as res r(N) as txt " observations appended; " as res `npaths' ///
            as txt " simulated paths; Pascual, Romo and Ruiz (2006) bootstrap intervals)"
        di as txt "Variables: `varlist' (mean h), `varlist'_lo/_hi (h), `varlist'_ylo/_yhi (y), " ///
            "`varlist'_var (VaR), `varlist'_es (ES)"
        exit
    }

    /* ------------------------------------------- multi-step forecasts */
    if `steps' > 0 {
        if "`var'" != "" {
            di as err "var() is available with holdout() only"
            exit 198
        }
        tempname b Bi F ids
        tempvar s old step
        matrix `b' = e(b)
        if "`e(mg)'" == "1" matrix `Bi' = e(B_i)
        quietly gen byte `s' = e(sample)
        quietly xtvol `vars' if `s', `opts' `cth' predb(`b') predbi(`Bi') ///
            fcsteps(`steps') fcreps(`reps') fcmat(`F') fcids(`ids')
        quietly gen byte `old' = 1
        quietly tsappend, add(`steps')
        quietly bysort `ivar' (`tvar'): gen long `step' = sum(missing(`old')) if missing(`old')
        quietly gen double `varlist' = .
        tempvar fu
        quietly gen byte `fu' = missing(`old')
        mata: xv_fillfc("`F'", "`ids'", "`ivar'", "`step'", "`varlist'", "`fu'")
        label variable `varlist' "Forecast of conditional variance, 1-`steps' steps ahead"
        quietly count if `fu'
        di as txt "(" as res r(N) as txt " observations appended with " as res "tsappend" ///
            as txt "; `varlist' holds h-step-ahead variance forecasts)"
        if !inlist("`e(model)'", "garch", "gjr", "gjrgarch") {
            di as txt "(forecasts are Monte Carlo averages over " as res `reps' as txt " simulated paths)"
        }
        exit
    }

    /* ------------------------- pseudo out-of-sample one-step forecasts */
    tempname est bb BB
    tempvar s gt hv rv ok
    quietly gen byte `s' = e(sample)
    estimates store `est'
    quietly egen long `gt' = group(`tvar') if `s'
    quietly summarize `gt', meanonly
    local Tmax = r(max)
    local T0 = `Tmax' - `holdout'
    if `T0' < 20 {
        di as err "holdout() leaves fewer than 20 estimation periods"
        estimates drop `est'
        exit 198
    }
    if `refit' <= 0 local refit = `holdout'
    local dist "`e(dist)'"
    quietly gen double `varlist' = .
    if "`var'" != "" quietly gen double `var' = .
    local start = `T0'
    local nfit 0
    while `start' < `Tmax' {
        local stop = min(`start' + `refit', `Tmax')
        capture quietly xtvol `vars' if `s' & `gt' <= `start', `opts'
        if _rc {
            di as err "re-estimation through period `start' failed"
            quietly estimates restore `est'
            estimates drop `est'
            exit 430
        }
        local ++nfit
        matrix `bb' = e(b)
        if "`e(mg)'" == "1" matrix `BB' = e(B_i)
        local cthk ""
        if e(cthreshold) < . local cthk "cthreshold(`=e(cthreshold)')"
        local q = invnormal(`alpha')
        if "`dist'" == "Student t" & "`e(mg)'" != "1" {
            local df = _b[Dist:df]
            local q = invt(`df', `alpha')*sqrt((`df' - 2)/`df')
        }
        capture drop `hv'
        capture drop `rv'
        quietly xtvol `vars' if `s' & `gt' <= `stop', `opts' `cthk' ///
            predict(`hv' variance) predb(`bb') predbi(`BB')
        quietly replace `varlist' = `hv' if `s' & `gt' > `start' & `gt' <= `stop'
        if "`var'" != "" {
            quietly xtvol `vars' if `s' & `gt' <= `stop', `opts' `cthk' ///
                predict(`rv' residuals) predb(`bb') predbi(`BB')
            gettoken dep : vars
            quietly replace `var' = `dep' - `rv' + `q'*sqrt(`hv') ///
                if `s' & `gt' > `start' & `gt' <= `stop'
        }
        local start = `stop'
    }
    quietly estimates restore `est'
    estimates drop `est'
    label variable `varlist' "One-step-ahead variance forecast (hold-out)"
    if "`var'" != "" label variable `var' "One-step-ahead VaR at alpha = `alpha'"
    quietly count if `varlist' < .
    di as txt "(" as res r(N) as txt " one-step-ahead forecasts over the last " as res `holdout' ///
        as txt " periods; model re-estimated " as res `nfit' as txt " time(s))"
    if "`e(meanspec)'" == "fixed effects (within)" {
        di as txt "(note: within-demeaning of the mean equation uses each prediction window's sample means)"
    }
end
