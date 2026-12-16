*! xtmivcompare 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! Side-by-side comparison of MIV-m (Mehic & Nordstrom 2026) with IV, Anderson-Hsiao,
*! FDLS (Han & Phillips 2010), FE-QML (Binder, Hsiao & Pesaran 2005), LSDV, the
*! Hahn-Kuersteiner bias-corrected LSDV and Arellano-Bond / Blundell-Bond GMM.

program define xtmivcompare, rclass
    version 15.0
    syntax varlist(min=1 numeric ts) [if] [in] [, Lags(integer 1) SETs(numlist integer >0 sort) ///
        VCE(string) Reps(integer 199) SEED(string) TDEMean NOGMM GRaph COEF(string)          ///
        NAME(string) EXPort(string) Level(cilevel) ]

    if ("`sets'" == "") local sets "1 2 3"
    local vce = lower(strtrim("`vce'"))
    if ("`vce'" == "") local vce "robust"
    local vopt "vce(`vce')"
    if (substr("`vce'", 1, 4) == "boot") local vopt "vce(bootstrap) reps(`reps') seed(`seed')"
    if ("`seed'" != "") set seed `seed'
    gettoken dep rest : varlist
    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    tempname hold
    capture _estimates hold `hold', restore nullok

    // ---- reference names from MIV-1
    qui xtmiv `varlist' `if' `in', lags(`lags') sets(1) `vopt' `tdemean' notable
    tempname b0
    matrix `b0' = e(b)
    local cn : colnames `b0'
    local K : word count `cn'
    local ar1 = (`K' == 1 & `lags' == 1)
    // depvar lags and other regressors for the GMM and LSDV commands
    local regs "L(1/`lags').`dep' `rest'"
    local bases "`e(bases)'"
    gettoken d0 obase : bases

    local rows ""
    tempname T
    matrix `T' = J(1, 2 * `K', .)
    local first = 1

    // ---- MIV-m and IV
    foreach m of local sets {
        capture qui xtmiv `varlist' `if' `in', lags(`lags') sets(`m') `vopt' `tdemean' notable
        _xtmivc_add `T' `first' "`cn'" `= _rc'
        local first = 0
        local rows "`rows' MIV_`m'"
    }
    capture qui xtmiv `varlist' `if' `in', lags(`lags') estimator(iv) `vopt' `tdemean' notable
    _xtmivc_add `T' 0 "`cn'" `= _rc'
    local rows "`rows' IV"

    // ---- AR(1)-only comparators
    if (`ar1') {
        capture qui xtmiv `dep' `if' `in', estimator(ahl) vce(robust) `tdemean' notable
        _xtmivc_add `T' 0 "`cn'" `= _rc'
        capture qui xtmiv `dep' `if' `in', estimator(ahd) vce(robust) `tdemean' notable
        _xtmivc_add `T' 0 "`cn'" `= _rc'
        capture qui xtfdls `dep' `if' `in', `tdemean' notable
        _xtmivc_add `T' 0 "`cn'" `= _rc'
        local rows "`rows' AH_L AH_D FDLS"
        local te ""
        if ("`tdemean'" != "") local te "timeeffects"
        capture qui xtpvarqml `dep' `if' `in', `te' irfreps(0) notable nolog
        _xtmivc_add `T' 0 "`cn'" `= _rc' 1
        local rows "`rows' FE_QML"
    }
    // ---- LSDV and Hahn-Kuersteiner (2002) correction (AR(1): ((T+1)/T) rho_LSDV + 1/T)
    local tdv ""
    if ("`tdemean'" != "") local tdv "i.`tvar'"
    capture qui xtreg `dep' `regs' `tdv' `if' `in', fe vce(cluster `ivar')
    local rc = _rc
    _xtmivc_add `T' 0 "`cn'" `rc'
    local rows "`rows' LSDV"
    if (`ar1' & `rc' == 0) {
        local Tb = e(g_avg)
        tempname bh
        matrix `bh' = J(1, 2, .)
        matrix `bh'[1, 1] = ((`Tb' + 1) / `Tb') * _b[L.`dep'] + 1 / `Tb'
        matrix `bh'[1, 2] = ((`Tb' + 1) / `Tb') * _se[L.`dep']
        matrix `T' = `T' \ `bh'
        local rows "`rows' HK"
    }
    // ---- GMM: official xtdpd (always available), collapsed instruments via xtabond2 if installed
    if ("`nogmm'" == "") {
        local giv "`d0' `obase'"
        local tdv2 ""
        if ("`tdemean'" != "") local tdv2 "i.`tvar'"
        capture qui xtdpd `dep' `regs' `tdv2' `if' `in', dgmmiv(`giv', lagrange(2 .)) twostep vce(robust)
        _xtmivc_add `T' 0 "`cn'" `= _rc'
        capture qui xtdpd `dep' `regs' `tdv2' `if' `in', dgmmiv(`giv', lagrange(2 .)) lgmmiv(`giv') twostep vce(robust)
        _xtmivc_add `T' 0 "`cn'" `= _rc'
        local rows "`rows' AB_GMM BB_GMM"
        capture which xtabond2
        if (_rc == 0) {
            capture qui xtabond2 `dep' `regs' `tdv2' `if' `in', gmm(`giv', lag(2 .) collapse) noleveleq twostep robust
            _xtmivc_add `T' 0 "`cn'" `= _rc'
            capture qui xtabond2 `dep' `regs' `tdv2' `if' `in', gmm(`giv', lag(2 .) collapse) twostep robust
            _xtmivc_add `T' 0 "`cn'" `= _rc'
            local rows "`rows' AB_coll BB_coll"
        }
    }

    // ---- table
    local cols ""
    foreach c of local cn {
        local cols "`cols' b:`c' se:`c'"
    }
    matrix rownames `T' = `rows'
    matrix colnames `T' = `cols'
    local NE : word count `rows'
    di
    di as txt "{bf:Comparison of dynamic panel estimators}" _col(52) "Dependent var.  = " as res "`dep'"
    di as txt "MIV: Mehic & Nordstrom (2026); s.e. in parentheses" _col(52) as txt "MIV/IV vce      = " as res "`vce'"
    local per = 3
    local nb = ceil(`K' / `per')
    forvalues blk = 1/`nb' {
        local c1 = (`blk' - 1) * `per' + 1
        local c2 = min(`K', `blk' * `per')
        local w = 15 + (`c2' - `c1' + 1) * 21
        di as txt "{hline `w'}"
        di as txt %-14s "Estimator" " " _c
        forvalues c = `c1'/`c2' {
            local nm : word `c' of `cn'
            di as txt %20s abbrev("`nm'", 20) " " _c
        }
        di
        di as txt "{hline `w'}"
        forvalues r = 1/`NE' {
            local rn : word `r' of `rows'
            local rl = subinstr("`rn'", "_", "-", .)
            if ("`rn'" == "AB_coll") local rl "AB-GMM collapse"
            if ("`rn'" == "BB_coll") local rl "BB-GMM collapse"
            di as txt %-14s "`rl'" " " _c
            forvalues c = `c1'/`c2' {
                local bb = `T'[`r', 2 * `c' - 1]
                local ss = `T'[`r', 2 * `c']
                if (`bb' >= .) di as txt %20s "." " " _c
                else {
                    local cell : di %9.4f `bb' " (" %7.4f `ss' ")"
                    di as res %20s "`cell'" " " _c
                }
            }
            di
        }
        di as txt "{hline `w'}"
    }
    di as txt "MIV-m: d = 1..m differencing sets.  IV: eq. (21).  AH-L/AH-D: Anderson-Hsiao with"
    di as txt "level/difference instruments.  FDLS: Han-Phillips (2010).  FE-QML: Binder-Hsiao-"
    di as txt "Pesaran (2005).  HK: Hahn-Kuersteiner (2002) corrected LSDV.  AB/BB-GMM: xtdpd,"
    di as txt "two-step, robust; collapsed versions use xtabond2 (Roodman 2009)."

    // persistent copy for xtmivplot compare
    matrix _xtmivcmp = `T'
    return matrix table = `T'
    return local estimators "`rows'"
    return local coefs "`cn'"
    return local depvar "`dep'"
    return scalar level = `level'
    if ("`graph'" != "") {
        local gopt ""
        if ("`coef'" != "") local gopt "`gopt' coef(`coef')"
        if ("`name'" != "") local gopt "`gopt' name(`name')"
        if (`"`export'"' != "") local gopt `"`gopt' export(`export')"'
        xtmivplot compare, `gopt' level(`level')
    }
end

// append the coefficients of the model in e() for the reference names (missing when it failed)
program define _xtmivc_add
    args T first cn rc qml
    local K : word count `cn'
    tempname row b V
    matrix `row' = J(1, 2 * `K', .)
    if (`rc' == 0) {
        matrix `b' = e(b)
        matrix `V' = e(V)
        if ("`qml'" == "1") {
            matrix `row'[1, 1] = `b'[1, 1]
            matrix `row'[1, 2] = sqrt(`V'[1, 1])
        }
        else {
            local k = 0
            foreach c of local cn {
                local k = `k' + 1
                local j = colnumb(`b', "`c'")
                if (`j' < .) {
                    matrix `row'[1, 2 * `k' - 1] = `b'[1, `j']
                    matrix `row'[1, 2 * `k'] = sqrt(`V'[`j', `j'])
                }
            }
        }
    }
    if (`first' == 1) matrix `T' = `row'
    else matrix `T' = `T' \ `row'
end
