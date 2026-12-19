*! _xtpsvarcsd_svar 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_svar, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=2) [if] [in] [, Lags(integer 0) MAXLag(integer 4) LAGCrit(string) ///
        IDent(string) LEVels CUMulate(varlist ts) STep(integer 20) Quantiles(numlist min=2 max=2 >0 <100 ascending) ///
        MINT(integer 0) COVariates(varlist numeric) IRFtable noTABle SHOCKNames(string)]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    marksample novar, novarlist
    qui replace `touse' = `novar'
    if ("`lagcrit'" == "") local lagcrit gtos
    _xtpsvarcsd_tools lc `lagcrit'
    local lc = r(lc)
    local ident = lower("`ident'")
    if ("`ident'" == "") local ident long
    if (!inlist("`ident'", "long", "short")) {
        di as err "ident() must be long or short"
        exit 198
    }
    if ("`quantiles'" == "") local quantiles 25 75
    gettoken q1 q2 : quantiles
    local K : word count `varlist'
    if (`mint' == 0) local mint = max(10, 3 * `K' + 4)
    tempname cum
    _xtpsvarcsd_tools cum `varlist', matrix(`cum') `levels' cumulate(`cumulate')
    tempname XM AT
    local xo
    local ao
    if ("`covariates'" != "") {
        mata: _xpsv_umeans("`covariates'", "`iv'", "`touse'", "`XM'", "`AT'")
        local xo `XM'
        local ao `AT'
    }
    tsrevar `varlist'
    mata: _xpsv_pedroni_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `maxlag', `lc', `=cond("`ident'" == "short", 1, 2)', `step', st_matrix("`cum'"), `q1' / 100, `q2' / 100, `mint', "`xo'", "`ao'")
    tempname R RB FE L CS F IRF IC II RU RC RI LS FV
    matrix `R' = r(irf)
    matrix `RB' = r(irfbar)
    matrix `FE' = r(fevd)
    matrix `L' = r(lambda)
    matrix `CS' = r(commonshocks)
    matrix `RU' = r(Rcomposite)
    matrix `RC' = r(Rcommon)
    matrix `RI' = r(Ridio)
    if ("`covariates'" != "") matrix `F' = r(fitted)
    local n_g = r(N_g)
    local n_all = r(N_all)
    local T = r(T)
    local pb = r(pbar)
    _xtpsvarcsd_tools names `varlist'
    local eqs "`r(eqs)'"
    if ("`shocknames'" == "") {
        foreach e of local eqs {
            local shocknames `shocknames' `e'
        }
    }
    if (`: word count `shocknames'' != `K') {
        di as err "shocknames() must give `K' names"
        exit 198
    }
    local lt = cond(`lags' > 0, "`lags'", "`lagcrit', max `maxlag'")
    local it = cond("`ident'" == "long", "long run, A(1) lower triangular", "short run, A(0) lower triangular")
    _xtpsvarcsd_tools head, title("Structural panel VAR with common and idiosyncratic shocks") cite("Pedroni (2013)") ///
        sub("Identification: `it'") ///
        left("Units used=`n_g' of `n_all'" "Periods=`T'") ///
        right("Unit lags=`lt'" "Lags, common VAR=`pb'")
    * loadings
    mata: st_matrix("`LS'", _xpsv_lamsum(st_matrix("`L'"), `K'))
    if ("`table'" == "") {
        di
        di as txt "{bf:Loadings: correlation of the composite with the common shock}"
        di as txt "{hline 78}"
        di as txt "Shock" _col(18) "    Mean  Median     q25     q75     Min     Max   common"
        di as txt "{hline 78}"
        forvalues j = 1/`K' {
            local s : word `j' of `shocknames'
            di as txt abbrev("`s'", 16) _col(18) as res _continue
            forvalues c = 1/6 {
                di as res %8.3f `LS'[`j', `c'] _continue
            }
            di as res "  " %6.1f 100 * `LS'[`j', 7] "%"
        }
        di as txt "{hline 78}"
        _xtpsvarcsd_tools note common: average squared loading, the share of the shock variance that is common to all units.
        _xpsv_fetab `FE' "`eqs'" "`shocknames'" `step' 1
    }
    mata: st_matrix("`IRF'", (st_matrix("`R'")[., 1..3], st_matrix("`R'")[., 5..7], st_matrix("`R'")[., (4, 8)]))
    mata: st_matrix("`IC'", (st_matrix("`R'")[., 1..3], st_matrix("`R'")[., 10..12], st_matrix("`R'")[., (9, 13)]))
    mata: st_matrix("`II'", (st_matrix("`R'")[., 1..3], st_matrix("`R'")[., 15..17], st_matrix("`R'")[., (14, 18)]))
    foreach m in IRF IC II {
        matrix colnames ``m'' = shock response step est lo hi mean se
    }
    if ("`irftable'" != "") {
        _xtpsvarcsd_tools steps `step'
        local st `r(steps)'
        di
        di as txt "{bf:Responses to composite shocks: median over units [quantiles `=strtrim(string(`q1'))' and `=strtrim(string(`q2'))']}"
        mata: _xpsv_irftab("`IRF'", "`shocknames'", "`eqs'", strtoreal(tokens("`st'")), 4, 1)
        di
        di as txt "{bf:Responses to common shocks: median over units [quantiles `=strtrim(string(`q1'))' and `=strtrim(string(`q2'))']}"
        mata: _xpsv_irftab("`IC'", "`shocknames'", "`eqs'", strtoreal(tokens("`st'")), 4, 1)
        di
        di as txt "{bf:Responses to idiosyncratic shocks: median over units}"
        mata: _xpsv_irftab("`II'", "`shocknames'", "`eqs'", strtoreal(tokens("`st'")), 4, 1)
    }
    matrix colnames `FE' = shock response step total common idiosyncratic
    matrix colnames `L' = unit lags `shocknames'
    matrix colnames `CS' = time `shocknames'
    matrix rownames `LS' = `shocknames'
    matrix colnames `LS' = mean median q25 q75 min max common
    matrix colnames `RB' = shock response step est
    ereturn post, esample(`touse')
    ereturn matrix irf = `IRF'
    ereturn matrix irf_common = `IC'
    ereturn matrix irf_idio = `II'
    ereturn matrix irf_bar = `RB'
    ereturn matrix fevd = `FE'
    ereturn matrix lambda = `L'
    ereturn matrix lambda_summary = `LS'
    ereturn matrix commonshocks = `CS'
    ereturn matrix irf_units = `RU'
    ereturn matrix irf_units_common = `RC'
    ereturn matrix irf_units_idio = `RI'
    if ("`covariates'" != "") {
        matrix colnames `F' = profile shock response step composite common idiosyncratic
        matrix colnames `AT' = `covariates'
        foreach x of local covariates {
            local pn `pn' `x':p25 `x':p75
        }
        matrix rownames `AT' = `pn'
        ereturn matrix irf_fitted = `F'
        ereturn matrix at = `AT'
        ereturn local covariates "`covariates'"
    }
    ereturn scalar N_g = `n_g'
    ereturn scalar T = `T'
    ereturn scalar lags_common = `pb'
    ereturn scalar step = `step'
    ereturn scalar q_lo = `q1'
    ereturn scalar q_hi = `q2'
    ereturn local ident "`ident'"
    ereturn local shocknames "`shocknames'"
    ereturn local respnames "`eqs'"
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local title "Structural panel VAR, Pedroni (2013)"
    ereturn local subcmd "svar"
    ereturn local cmd "xtpsvarcsd"
end

program define _xpsv_fetab
    args F eqs sh H split
    local n = rowsof(`F')
    local S : word count `sh'
    di
    di as txt "{bf:Forecast-error variance decomposition, percent, mean over units}"
    local w = 24 + cond(`split', 24, 9) * `S'
    if (`split') local w = 20 + 24 * `S'
    local cw = max(15, min(30, floor(60 / `S')))
    di as txt "{hline 78}"
    di as txt "Response" _col(14) "Step" _continue
    foreach s of local sh {
        if (`split') di as txt %`cw's "`=abbrev("`s'", 14)' (common)" _continue
        else di as txt %10s abbrev("`s'", 9) _continue
    }
    di
    di as txt "{hline 78}"
    local r 0
    foreach e of local eqs {
        local ++r
        foreach h in 0 4 `H' {
            if (`h' <= `H') {
                di as txt abbrev("`e'", 12) _col(14) %4.0f `h' _continue
                forvalues s = 1/`S' {
                    forvalues i = 1/`n' {
                        if (`F'[`i', 1] == `s' & `F'[`i', 2] == `r' & `F'[`i', 3] == `h') {
                            if (`split') {
                                local a : di %5.1f 100 * `F'[`i', 5]
                                local a = strtrim("`a'")
                                local b : di %9.1f 100 * `F'[`i', 4]
                                di as res %`cw's "`b' (`a')" _continue
                            }
                            else di as res %10.1f 100 * `F'[`i', 4] _continue
                        }
                    }
                }
                di
            }
        }
    }
    di as txt "{hline 78}"
end
