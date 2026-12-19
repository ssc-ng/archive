*! mardl 1.0.1  17dec2026
*! Modal autoregressive distributed lag (MARDL) estimation and inference
*! Author: Merwan Roudane  merwanroudane920@gmail.com  github.com/merwanroudane
*! Method: Jing and Cho (2026), Yonsei University working paper 2026rwp-298
* Step -> paper map
*   level regression in z_t ............ eq. (7)
*   MAD bandwidth ...................... Remark 3(ii)
*   modal EM iterations ................ Remark 3(i)
*   omega_n, pilot bandwidth ........... Section 2.2, p. 18
*   beta, error-correction parameters .. eqs (2), (5), (6)
*   covariance blocks .................. Theorems 1-5, Section 2.2
program define mardl, eclass
    version 17.0
    if replay() {
        if ("`e(cmd)'" != "mardl") error 301
        syntax [, Level(cilevel) LEVels noHEADer]
        _mardl_display, level(`level') `levels' `header'
        exit
    }
    local cmdline `"mardl `0'"'
    syntax varlist(min=2 numeric) [if] [in] [, LAgs(numlist integer >=1)    ///
        MAXLags(numlist integer >=1 min=1 max=2) IC(string)                 ///
        EXog(varlist numeric ts) BWidth(real 0) BWConst(real 1.6)           ///
        TOLerance(real 1e-10) ITERate(integer 20000)                        ///
        STarts(integer 0) SEED(string) UNCentered                           ///
        Level(cilevel) LEVels noHEADer noTABle GRaph ]

    gettoken y xlist : varlist
    local k : word count `xlist'
    local dup : list dups varlist
    if ("`dup'" != "") {
        di as err "variable repeated in varlist: `dup'"
        exit 198
    }
    if (`bwidth' < 0 | `bwconst' <= 0) {
        di as err "bwidth() and bwconst() must be positive"
        exit 198
    }
    if (`tolerance' <= 0 | `iterate' < 1 | `starts' < 0) {
        di as err "tolerance() and iterate() must be positive; starts() cannot be negative"
        exit 198
    }
    if ("`ic'" == "") local ic bic
    local ic = lower("`ic'")
    if (!inlist("`ic'", "bic", "aic")) {
        di as err "ic() must be bic or aic"
        exit 198
    }
    if ("`lags'" != "" & "`maxlags'" != "") {
        di as err "specify lags() or maxlags(), not both"
        exit 198
    }

    qui tsset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" != "") {
        di as err "mardl is a single time-series command; the data are declared as a panel"
        di as err "use an {bf:if} restriction after {bf:tsset} on the time variable only"
        exit 459
    }

    tempvar touse
    mark `touse' `if' `in'
    markout `touse' `varlist' `exog'

    * ------------------------------------------------------------ lag orders
    local selected 0
    if ("`lags'" != "") {
        local nl : word count `lags'
        if (`nl' != 2 & `nl' != 1 + `k') {
            di as err "lags() takes p q, or p q1 ... qk with one q per regressor (k = `k')"
            exit 198
        }
        gettoken p qs : lags
        local qs = trim("`qs'")
        if (`nl' == 2) {
            local q0 `qs'
            local qs
            forvalues j = 1/`k' {
                local qs `qs' `q0'
            }
        }
    }
    else {
        if ("`maxlags'" == "") local maxlags 4 4
        gettoken P Q : maxlags
        if ("`Q'" == "") local Q `P'
        local Q = trim("`Q'")
        tempname ICm
        _mardl_lagsel `y' `xlist' if `touse', pmax(`P') qmax(`Q') ic(`ic') exog(`exog')
        local p  = r(p)
        local q0 = r(q)
        matrix `ICm' = r(ic)
        local selected 1
        local qs
        forvalues j = 1/`k' {
            local qs `qs' `q0'
        }
    }

    * --------------------------------------------------- regressor lists/names
    local ylags
    forvalues i = 1/`p' {
        local ylags `ylags' L`i'.`y'
    }
    local w
    local j 0
    foreach x of local xlist {
        local j = `j' + 1
        local qj : word `j' of `qs'
        local qj1 = `qj' - 1
        forvalues i = 0/`qj1' {
            if (`i' == 0) local w `w' D.`x'
            else          local w `w' L`i'D.`x'
        }
    }
    markout `touse' `ylags' `w'
    qui count if `touse'
    if (r(N) == 0) error 2000
    qui tsreport if `touse'
    if (r(N_gaps) > 0) {
        di as err "the estimation sample contains gaps; mardl needs consecutive observations"
        exit 498
    }

    * tsrevar once: the engine works on plain variables
    qui tsrevar `ylags'
    local tyl `r(varlist)'
    qui tsrevar `w'
    local tw `r(varlist)'
    local tex
    if ("`exog'" != "") {
        qui tsrevar `exog'
        local tex `r(varlist)'
    }
    if ("`seed'" != "") set seed `seed'

    tempname b V bl Vl phi Pi gam bet XX st
    _mardl_engine `y' if `touse', x(`xlist') ylags(`tyl') w(`tw') exog(`tex') ///
        q(`qs') h(`bwidth') hconst(`bwconst') tolerance(`tolerance')          ///
        iterate(`iterate') starts(`starts') `uncentered'
    matrix `b'   = r(b)
    matrix `V'   = r(V)
    matrix `bl'  = r(blev)
    matrix `Vl'  = r(Vlev)
    matrix `phi' = r(phi)
    matrix `Pi'  = r(Pi)
    matrix `gam' = r(gamma)
    matrix `bet' = r(beta)
    matrix `XX'  = r(XX)
    matrix `st'  = r(stat)

    * ---------------------------------------------------------------- names
    local ec ADJ:L.`y'
    foreach x of local xlist {
        local ec `ec' LR:`x'
    }
    forvalues i = 1/`=`p'-1' {
        if (`i' == 1) local ec `ec' SR:LD.`y'
        else          local ec `ec' SR:L`i'D.`y'
    }
    foreach v of local w {
        local ec `ec' SR:`v'
    }
    foreach v of local exog {
        local ec `ec' SR:`v'
    }
    local ec `ec' SR:_cons
    matrix colnames `b' = `ec'
    matrix colnames `V' = `ec'
    matrix rownames `V' = `ec'
    local lv `ylags'
    local j 0
    foreach x of local xlist {
        local j = `j' + 1
        local qj : word `j' of `qs'
        local lv `lv' `x'
        forvalues i = 1/`qj' {
            local lv `lv' L`i'.`x'
        }
    }
    local lv `lv' `exog' _cons
    matrix colnames `bl' = `lv'
    matrix colnames `Vl' = `lv'
    matrix rownames `Vl' = `lv'
    matrix colnames `phi' = `ylags'
    matrix colnames `Pi'  = `ylags'
    matrix rownames `Pi'  = `ylags'
    matrix colnames `gam' = `xlist'
    matrix colnames `bet' = `xlist'
    matrix colnames `XX'  = `xlist'
    matrix rownames `XX'  = `xlist'
    matrix rownames `bl' = y1
    matrix rownames `phi' = y1
    matrix rownames `gam' = y1
    matrix rownames `bet' = y1

    local n = `st'[1,1]
    local nlev = colsof(`bl')
    tempvar es
    qui gen byte `es' = `touse'
    ereturn post `b' `V', esample(`es') obs(`n') depname(D.`y')
    ereturn matrix b_lev  = `bl'
    ereturn matrix V_lev  = `Vl'
    ereturn matrix phi    = `phi'
    ereturn matrix Pi     = `Pi'
    ereturn matrix gamma  = `gam'
    ereturn matrix beta   = `bet'
    ereturn matrix XXinv  = `XX'
    if (`selected') ereturn matrix ic = `ICm'
    local i 1
    foreach s in h hpilot mad f0 f2 omega iter converged Q rmse mae cqf umean umedian {
        local i = `i' + 1
        ereturn scalar `s' = `st'[1,`i']
    }
    ereturn scalar p = `p'
    ereturn scalar k = `k'
    ereturn scalar df_levels = `nlev'
    ereturn scalar bwconst = cond(`bwidth' > 0, ., `bwconst')
    ereturn scalar starts  = `starts'
    ereturn local seed    "`seed'"
    qui su `tvar' if e(sample), meanonly
    ereturn scalar tmin = r(min)
    ereturn scalar tmax = r(max)
    ereturn local tmins = string(e(tmin), "`: format `tvar''")
    ereturn local tmaxs = string(e(tmax), "`: format `tvar''")
    ereturn local qlags   "`qs'"
    ereturn local ic_type = cond(`selected', "`ic'", "")
    ereturn local uncentered "`uncentered'"
    ereturn local exog    "`exog'"
    ereturn local indepvars = trim("`xlist'")
    ereturn local timevar "`tvar'"
    ereturn local depvar  "`y'"
    ereturn local title   "Modal ARDL regression"
    ereturn local estat_cmd "mardl_estat"
    ereturn local predict "mardl_p"
    ereturn local cmdline `"`cmdline'"'
    ereturn local cmd     "mardl"

    if ("`table'" == "") _mardl_display, level(`level') `levels' `header'
    if (e(converged) == 0) {
        di as err "warning: the modal EM iterations did not converge in `iterate' steps"
    }
    if ("`graph'" != "") mardlplot all
end

* ---------------------------------------------------------------------------
* least-squares information criterion on a common sample
* ---------------------------------------------------------------------------
program define _mardl_lagsel, rclass
    version 17.0
    syntax varlist(numeric) if, PMAX(integer) QMAX(integer) IC(string) [ EXOG(string) ]
    gettoken y xlist : varlist
    marksample touse
    local wx
    foreach x of local xlist {
        local wx `wx' L(0/`qmax').`x'
    }
    markout `touse' L(1/`pmax').`y' `wx'
    qui count if `touse'
    local n = r(N)
    if (`n' < 20) {
        di as err "too few observations for the lag search; reduce maxlags()"
        exit 2001
    }
    tempname M best
    tempname _h
    capture _estimates hold `_h', restore nullok
    matrix `M' = J(`pmax', `qmax', .)
    scalar `best' = .
    local bp 1
    local bq 1
    forvalues p = 1/`pmax' {
        forvalues q = 1/`qmax' {
            local wx
            foreach x of local xlist {
                local wx `wx' L(0/`q').`x'
            }
            capture regress `y' L(1/`p').`y' `wx' `exog' if `touse'
            if (_rc == 0 & e(df_r) > 0) {
                local m = e(df_m) + 1
                local pen = cond("`ic'" == "bic", ln(`n'), 2)
                matrix `M'[`p',`q'] = `n'*ln(e(rss)/`n') + `pen'*`m'
                if (`M'[`p',`q'] < `best') {
                    scalar `best' = `M'[`p',`q']
                    local bp `p'
                    local bq `q'
                }
            }
        }
    }
    if (`best' >= .) {
        di as err "the lag search failed for every (p,q)"
        exit 498
    }
    local rn
    forvalues p = 1/`pmax' {
        local rn `rn' p`p'
    }
    local cn
    forvalues q = 1/`qmax' {
        local cn `cn' q`q'
    }
    matrix rownames `M' = `rn'
    matrix colnames `M' = `cn'
    return scalar p = `bp'
    return scalar q = `bq'
    return matrix ic = `M'
end

* ---------------------------------------------------------------------------
* display
* ---------------------------------------------------------------------------
program define _mardl_row
    version 17.0
    args name b se z0
    local nm = abbrev("`name'", 13)
    if (`se' >= . | `se' <= 0) {
        di as txt %13s "`nm'" " {c |}" as res %10.0g `b'
        exit
    }
    local z = `b'/`se'
    local pv = 2*normal(-abs(`z'))
    local st
    if (`pv' < .10) local st "*"
    if (`pv' < .05) local st "**"
    if (`pv' < .01) local st "***"
    local lo = `b' - `z0'*`se'
    local hi = `b' + `z0'*`se'
    di as txt %13s "`nm'" " {c |}" as res %10.0g `b' as txt %-4s " `st'"     ///
        as res %9.0g `se' %8.2f `z' %7.3f `pv' "  " %9.0g `lo' " " %9.0g `hi'
end

program define _mardl_display
    version 17.0
    syntax [, Level(cilevel) LEVels noHEADer]
    local y  "`e(depvar)'"
    local qs "`e(qlags)'"
    local p = e(p)
    local k = e(k)
    local same : list uniq qs
    local ns : word count `same'
    if (`ns' == 1) local order "`p',`same'"
    else {
        local order "`p'"
        foreach v of local qs {
            local order "`order',`v'"
        }
    }
    if ("`header'" == "") {
        di
        di as txt "Modal ARDL regression" _col(49) "Number of obs" _col(66) "= " as res %10.0fc e(N)
        di as txt "MARDL(" as res "`order'" as txt ")" _col(49) "Bandwidth h" _col(66) "= " as res %10.0g e(h)
        di as txt "Sample: " as res "`e(tmins)'" as txt " - " as res "`e(tmaxs)'" ///
            as txt _col(49) "Pilot bandwidth" _col(66) "= " as res %10.0g e(hpilot)
        di as txt "Kernel: " as res "Gaussian" as txt _col(49) "omega" _col(66) "= " as res %10.0g e(omega)
        local lm "fixed by user"
        if ("`e(ic_type)'" != "") local lm = upper("`e(ic_type)'") + " (least squares)"
        di as txt "Lag orders: " as res "`lm'" as txt _col(49) "EM iterations" _col(66) "= " as res %10.0fc e(iter)
    }
    local z0 = invnormal((100+`level')/200)
    tempname b V
    if ("`levels'" != "") {
        matrix `b' = e(b_lev)
        matrix `V' = e(V_lev)
        local dep "`y'"
    }
    else {
        matrix `b' = e(b)
        matrix `V' = e(V)
        local dep "D.`y'"
    }
    local dep = abbrev("`dep'", 13)
    di
    di as txt "{hline 14}{c TT}{hline 62}"
    di as txt %13s "`dep'" " {c |}" %10s "Coef." "    " %9s "Std. Err." %8s "z" %7s "P>|z|" ///
        "  " %20s "[`level'% Conf. Interval]"
    di as txt "{hline 14}{c +}{hline 62}"
    local c = colsof(`b')
    local names : colnames `b'
    local eqs   : coleq `b'
    local last
    forvalues i = 1/`c' {
        local nm : word `i' of `names'
        local eq : word `i' of `eqs'
        if ("`levels'" == "" & "`eq'" != "`last'") {
            if ("`last'" != "") di as txt "{hline 14}{c +}{hline 62}"
            if ("`eq'" == "ADJ") di as res %-13s "Adjustment" as txt " {c |}"
            if ("`eq'" == "LR")  di as res %-13s "Long run"   as txt " {c |}"
            if ("`eq'" == "SR")  di as res %-13s "Short run"  as txt " {c |}"
            local last `eq'
        }
        local bi = `b'[1,`i']
        local si = sqrt(`V'[`i',`i'])
        _mardl_row "`nm'" `bi' `si' `z0'
    }
    if ("`levels'" == "") {
        di as txt "{hline 14}{c +}{hline 62}"
        di as res %-13s "Cumulative" as txt " {c |}"
        tempname L s v
        if (`p' > 1) {
            matrix `L' = J(1, `c', 0)
            forvalues i = 1/`=`p'-1' {
                matrix `L'[1,1+`k'+`i'] = 1
            }
            matrix `s' = `L'*`b''
            matrix `v' = `L'*`V'*`L''
            _mardl_row "sum LD.`y'" `=`s'[1,1]' `=sqrt(`v'[1,1])' `z0'
        }
        local pos = `k' + `p'
        local j 0
        foreach x in `e(indepvars)' {
            local j = `j' + 1
            local qj : word `j' of `qs'
            matrix `L' = J(1, `c', 0)
            forvalues i = 1/`qj' {
                matrix `L'[1,`pos'+`i'] = 1
            }
            local pos = `pos' + `qj'
            matrix `s' = `L'*`b''
            matrix `v' = `L'*`V'*`L''
            _mardl_row "sum D.`x'" `=`s'[1,1]' `=sqrt(`v'[1,1])' `z0'
        }
    }
    di as txt "{hline 14}{c BT}{hline 62}"
    di as txt "In-sample fit:  RMSE = " as res %9.0g e(rmse) as txt "   MAE = " as res %9.0g e(mae) ///
        as txt "   CQF = " as res %9.0g e(cqf)
    di as txt "*** p<0.01, ** p<0.05, * p<0.10. Std. err.: Theorems 1-5, Jing and Cho (2026)."
    di as txt "The constant carries a smoothing bias of order h^2; the slopes do not."
    if (_b[ADJ:L.`y'] >= 0) {
        di as err "warning: the adjustment coefficient is not negative; the long-run block is not interpretable"
    }
    if (e(f2) >= 0) {
        di as err "warning: estimated curvature f''(0) is not negative; the residual density has no mode at zero"
        di as err "         and the standard errors are unreliable. Try another bwidth() or bwconst()."
    }
end
