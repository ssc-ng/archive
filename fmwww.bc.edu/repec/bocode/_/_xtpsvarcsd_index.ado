*! _xtpsvarcsd_index 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_index, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=1) [if] [in] [, Lags(integer 1) PREDetermined(varlist numeric ts) COMPonents(string) ///
        GRoups(varname numeric) LOADing(string) RHO(real 1) noTVP SIGMA2 SIGPRIOR(numlist min=2 max=2 >0) ///
        BPRIOR(numlist min=2 max=2 >0) DF(real 0) DRaws(integer 4000) BUrn(integer 2000) THIN(integer 4) ///
        STep(integer 10) IRFDate(string) SHOCKUnit(string) FOREcast(integer 0) HOLDout(integer 0) ///
        CONDition(name) CHIB noSTANDardize Level(real 68) SEED(string) IRFtable noTABle noDOTS IRFSAVing(string asis)]
    _xtpsvarcsd_tools load tvp
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local comp 1 1 1
    if ("`components'" != "") {
        local all common unit variable
        local comp
        foreach c of local all {
            local j : list posof "`c'" in components
            local comp `comp' `=`j' > 0'
        }
        local bad : list components - all
        if ("`bad'" != "") {
            di as err "components() may contain common, unit and variable"
            exit 198
        }
    }
    local loading = lower("`loading'")
    if ("`loading'" == "") local loading own
    if (!inlist("`loading'", "own", "all")) {
        di as err "loading() must be own or all"
        exit 198
    }
    if (`rho' <= 0 | `rho' > 1) {
        di as err "rho() must be in (0,1]"
        exit 198
    }
    if (`draws' < 10 | `burn' < 0 | `thin' < 1 | floor(`draws' / `thin') < 10) {
        di as err "draws()/thin() must leave at least 10 draws"
        exit 198
    }
    if (`holdout' > 0 & `forecast' == 0) local forecast `holdout'
    if ("`sigprior'" == "") local sigprior 1 .01
    if ("`bprior'" == "") local bprior 5 .5
    local df0 = cond(`df' > 0, `df', .)
    local dt .
    if ("`irfdate'" != "") local dt = `irfdate'
    if ("`chib'" != "" & ("`sigma2'" != "" | `rho' < 1)) {
        di as err "chib requires the exact factorisation: omit sigma2 and rho()"
        exit 198
    }
    if ("`condition'" != "") {
        confirm matrix `condition'
        qui levelsof `iv' if `touse', local(ii)
        local need = `: word count `ii'' * `: word count `varlist''
        if (rowsof(`condition') != `need') {
            di as err "condition() must have `need' rows (unit by unit, variables inside units) and one column per horizon"
            exit 503
        }
    }
    _xtpsvarcsd_tools shk "`shockunit'" `iv' `touse'
    local shk = r(shk)
    if ("`seed'" != "") set seed `seed'
    local wv
    if ("`predetermined'" != "") {
        tsrevar `predetermined'
        local wv `r(varlist)'
        markout `touse' `predetermined'
    }
    tempname GR cm
    local gn
    if ("`groups'" != "") {
        mata: _xpsv_umeans("`groups'", "`iv'", "`touse'", "`GR'", "")
        local gn `GR'
    }
    mata: st_matrix("`cm'", strtoreal(tokens("`comp'")))
    sum `tv' if `touse', meanonly
    local tmax = r(max)
    if ("`dots'" == "") di as txt "Gibbs sampler (" as res `burn' as txt " + " as res `draws' as txt " draws)"
    tsrevar `varlist'
    mata: _xpsv_index_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', "`wv'", st_matrix("`cm'"), "`gn'", `="`loading'" == "all"', `rho', `="`tvp'" == ""', `="`sigma2'" == ""', strtoreal(tokens("`bprior'")), `df0', strtoreal(tokens("`sigprior'")), `draws', `burn', `thin', `step', `forecast', "`condition'", `dt', 1, `="`standardize'" == ""', `="`chib'" != ""', `level', `shk', `="`dots'" == ""', `holdout')
    tempname TH BL HY OM CH ids IRF TP AC DG FC
    matrix `TH' = r(theta)
    matrix `BL' = r(blk)
    matrix `HY' = r(hyper)
    matrix `OM' = r(Omega)
    matrix `CH' = r(chain)
    matrix `ids' = r(ids)
    matrix `DG' = r(diag)
    foreach s in ml_hm ll_max schwarz accept npar N_g T d kept irfdraws irfdate {
        local `s' = r(`s')
    }
    local mlc .
    if ("`chib'" != "") local mlc = r(ml_chib)
    if (`forecast' > 0) {
        matrix `TP' = r(turning)
        if (`holdout' > 0) matrix `AC' = r(accuracy)
        mata: _xpsb_ftomat("`FC'")
    }
    _xtpsvarcsd_tools names `varlist'
    local eqs "`r(eqs)'"
    _xtpsvarcsd_tools unames `varlist', ids(`ids') ivar(`iv')
    local nm `"`r(names)'"'
    local units `"`r(units)'"'
    * names of the indexes
    local tn
    tokenize `comp'
    if (`1') {
        if ("`groups'" == "") local tn common
        else {
            mata: st_local("gl", invtokens(strofreal(uniqrows(st_matrix("`GR'"))')))
            foreach g of local gl {
                local tn `tn' common:`g'
            }
        }
    }
    if (`2') {
        foreach u of local units {
            local tn `tn' unit:`u'
        }
    }
    if (`3') {
        foreach e of local eqs {
            local tn `tn' var:`e'
        }
    }
    foreach x of local predetermined {
        foreach e of local eqs {
            local tn `tn' `x':`e'
        }
    }
    local m1 : di %12.2f `ml_hm'
    local m2 : di %12.2f `schwarz'
    local mt = cond("`tvp'" == "", "random walk", "constant")
    if (`rho' < 1 & "`tvp'" == "") local mt "AR(1), rho=`rho'"
    _xtpsvarcsd_tools head, title("Multi-country VAR in index form") cite("Canova and Ciccarelli (2009)") ///
        left("Units=`N_g'" "Periods used=`T'" "Variables per unit=`: word count `varlist''" "Lags=`lags'") ///
        right("Indexes=`d'" "Coefficients=`mt'" "Log ML, harmonic=`=strtrim("`m1'")'" "Schwarz=`=strtrim("`m2'")'")
    if ("`table'" == "") {
        di
        di as txt "{bf:Index coefficients theta: posterior medians over time}"
        di as txt "{hline 78}"
        di as txt "Index" _col(24) "   First     Last      Min      Max       `level'% band, last"
        di as txt "{hline 78}"
        local i 0
        foreach n of local tn {
            local ++i
            mata: st_local("o", invtokens(strofreal(_xpsb_thr(st_matrix("`TH'"), `i'), "%9.4f")))
            tokenize `o'
            di as txt abbrev("`n'", 22) _col(24) as res %8.3f `1' " " %8.3f `2' " " %8.3f `3' " " %8.3f `4' "   [" %7.3f `5' ", " %7.3f `6' "]"
        }
        di as txt "{hline 78}"
        di as txt "Variance of the changes in theta:" _continue
        local nb = rowsof(`HY') - 1
        forvalues f = 1/`nb' {
            di as res " " %8.5f `HY'[`f', 1] _continue
        }
        di
        if ("`sigma2'" != "") di as txt "sigma2 (specific coefficient component): " as res %8.5f `HY'[`nb' + 1, 1] as txt ", acceptance rate " as res %4.2f `accept'
        if (`mlc' < .) di as txt "Log marginal likelihood, Chib (1995): " as res %10.2f `mlc'
    }
    if (`forecast' > 0) _xtpsvarcsd_tools fctab `FC' `TP' `"`units'"' "`eqs'" `forecast'
    if (`holdout' > 0) _xtpsvarcsd_tools actab `AC' "`eqs'"
    _xtpsvarcsd_tools bigirf `IRF', names(`nm') step(`step') level(`level') `irftable' saving(`irfsaving') ivar(`iv')
    local kept_irf = r(kept)
    matrix colnames `TH' = index time mean sd median lo hi
    matrix colnames `HY' = mean sd median lo hi
    local n2 : subinstr local nm ":" "_", all
    capture matrix rownames `OM' = `n2'
    capture matrix colnames `OM' = `n2'
    ereturn post, esample(`touse')
    if (`kept_irf') ereturn matrix irf = `IRF'
    ereturn matrix theta = `TH'
    ereturn matrix block = `BL'
    ereturn matrix hyper = `HY'
    ereturn matrix Omega = `OM'
    ereturn matrix chain = `CH'
    ereturn matrix diag = `DG'
    ereturn matrix ids = `ids'
    if (`forecast' > 0) {
        matrix colnames `FC' = unit variable step mean sd median lo hi actual
        matrix colnames `TP' = unit variable step p_down p_up
        ereturn matrix forecast = `FC'
        ereturn matrix turning = `TP'
        if (`holdout' > 0) {
            matrix colnames `AC' = variable step rmse mad theilu
            ereturn matrix accuracy = `AC'
        }
    }
    foreach s in ml_hm ll_max schwarz accept npar N_g T irfdate {
        ereturn scalar `s' = ``s''
    }
    if (`mlc' < .) ereturn scalar ml_chib = `mlc'
    ereturn scalar lags = `lags'
    ereturn scalar step = `step'
    ereturn scalar level = `level'
    ereturn scalar draws = `kept'
    ereturn scalar shk = `shk'
    ereturn scalar horizon = `forecast'
    ereturn scalar holdout = `holdout'
    ereturn scalar delta = `dl'
    ereturn scalar origin = `tmax' - `holdout' * `dl'
    ereturn local varnames "`eqs'"
    ereturn local indexnames `"`tn'"'
    ereturn local shocknames `"`nm'"'
    ereturn local respnames `"`nm'"'
    ereturn local units `"`units'"'
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local title "Multi-country VAR in index form (Canova and Ciccarelli 2009)"
    ereturn local subcmd "index"
    ereturn local cmd "xtpsvarcsd"
end
