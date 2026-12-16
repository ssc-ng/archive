*! xtmiv 1.0.0  15dec2026
*! Modified IV (MIV) estimator of panel AR(p) and VAR(p) equations (Mehic & Nordstrom 2026)
*! Author: Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map (Mehic & Nordstrom 2026, IFN WP 1555)
*   data       y_l stacks y_{i,t-l}, t = L+1..T, L = p + d                       sec. II.B
*   Y          y_t - y_{t-1}                                                     sec. II.B
*   X          columns y^(k)_{t-s} for every (variable k, lag s) in the model    eq. (21)
*   Z          X - X~, X~ = y^(k)_{t-L}: Z column = y^(k)_{t-s} - y^(k)_{t-L}    eq. (21)
*   IV         phi = (Z'X)^-1 Z'Y + e_1                                          eqs. (12), (21)
*   D          D_{jk}[s,.] = -1/2 sum (y^j_{t-s}-y^j_{t-L})(y^k_{t-s}-y^k_{t-L})  eq. (25)
*   B          B_{jk}[s,.] = 1/2 sum (y^j_{t-s} y^k_{t-L} - y^j_{t-L} y^k_{t-s})  eqs. (26)-(27)
*   MIV        phi = (Z'Z + D + B)^-1 Z'Y + e_1                                  eqs. (16), (29)
*              (AR(p): B = 0 and D = -1/2 diag(Z'Z) 1', eq. 16; AR(1) d=1 = eq. 4 = FDLS)
*   MIV-m      d = 1..m stacked: phi = (sum_d Q_d^-1)^-1 sum_d Z_d'Y_d + e_1      Remark 7, sec. III.A
*   variance   sigma^2 Q (sum zt zt') Q', zt = sum_d Z_d (overlap counted)       Theorem 2(b,c), 3(b,c)
*              sigma^2 = sum (D e_it)^2 / (2 n), e_it = y_it - X_it'phi           free of a_i
*              robust: cluster by unit on unit-demeaned e (large T)              Remark 3
*              bootstrap: units resampled with replacement                       Table 4, Prop. 1
*   AH-L/AH-D  Anderson-Hsiao (1981, 1982) IV on D y_t = D X phi + D e, instruments
*              X at lag s+1 (levels) or its first difference (differences)       Phillips & Han (2015)
*   time FE    cross-sectional demeaning at each t (option tdemean)              Remark 1

program define xtmiv, eclass sortpreserve
    version 15.0
    if replay() {
        if ("`e(cmd)'" != "xtmiv") error 301
        _xtmiv_display, level(`e(level)')
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, Lags(integer 1) SETs(string)  ///
        MAXSets(integer 20) ESTimator(string) VCE(string) Reps(integer 999)       ///
        SEED(string) TDEMean Level(cilevel) GRaph NOTABle ]

    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`ivar'" == "." | "`tvar'" == "" | "`tvar'" == ".") {
        di as err "xtmiv needs panel data declared with: xtset panelvar timevar"
        exit 459
    }
    if (`lags' < 1) {
        di as err "lags() must be at least 1: the first lag of the dependent variable is always in the model"
        exit 198
    }

    // ---- estimator
    local est = lower(strtrim("`estimator'"))
    if ("`est'" == "") local est "miv"
    if ("`est'" == "ahlevel" | "`est'" == "levels") local est "ahl"
    if ("`est'" == "ahdiff" | "`est'" == "differences") local est "ahd"
    local ecode = 0
    if ("`est'" == "miv") local ecode = 1
    if ("`est'" == "iv")  local ecode = 2
    if ("`est'" == "ahl") local ecode = 3
    if ("`est'" == "ahd") local ecode = 4
    if (`ecode' == 0) {
        di as err "estimator() must be miv, iv, ahl or ahd"
        exit 198
    }

    // ---- variance
    local vce = lower(strtrim("`vce'"))
    if ("`vce'" == "") {
        local vce "conventional"
        if (`ecode' >= 3) local vce "robust"
    }
    if ("`vce'" == "conv" | "`vce'" == "oim" | "`vce'" == "ols") local vce "conventional"
    if ("`vce'" == "r" | "`vce'" == "cluster" | "`vce'" == "cl") local vce "robust"
    if ("`vce'" == "boot" | "`vce'" == "bs") local vce "bootstrap"
    local vcode = 0
    if ("`vce'" == "conventional") local vcode = 1
    if ("`vce'" == "robust")       local vcode = 2
    if ("`vce'" == "bootstrap")    local vcode = 3
    if (`vcode' == 0) {
        di as err "vce() must be conventional, robust or bootstrap"
        exit 198
    }
    if (`vcode' == 1 & `ecode' >= 3) {
        di as err "the Anderson-Hsiao errors are MA(1) in differences: use vce(robust) or vce(bootstrap)"
        exit 198
    }
    if (`vcode' == 3 & `reps' < 2) {
        di as err "reps() must be at least 2"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'

    // ---- parse variables: depvar + regressors written with lag operators
    gettoken dep rhs : varlist
    _ms_parse_parts `dep'
    if ("`r(ts_op)'" != "") {
        di as err "the dependent variable cannot carry a time-series operator"
        exit 198
    }
    local bases "`dep'"
    local colk ""
    local cols ""
    local names ""
    forvalues s = 1/`lags' {
        local colk "`colk' 1"
        local cols "`cols' `s'"
        if (`s' == 1) local names "`names' L.`dep'"
        else local names "`names' L`s'.`dep'"
    }
    local lag0 = 0
    if ("`rhs'" != "") {
        tsunab rhs : `rhs'
        foreach tok of local rhs {
            local u = upper("`tok'")
            local s = 0
            local b "`tok'"
            if (regexm("`u'", "^L([0-9]*)\.(.+)$")) {
                local s = regexs(1)
                if ("`s'" == "") local s = 1
                local b = substr("`tok'", strpos("`tok'", ".") + 1, .)
            }
            else if (strpos("`tok'", ".") > 0) {
                di as err "`tok': only lag operators L. or L#. are allowed in xtmiv"
                exit 198
            }
            confirm numeric variable `b'
            if ("`b'" == "`dep'") {
                di as err "lags of `dep' are set with lags(), not in the varlist"
                exit 198
            }
            local k : list posof "`b'" in bases
            if (`k' == 0) {
                local bases "`bases' `b'"
                local k : word count `bases'
            }
            local colk "`colk' `k'"
            local cols "`cols' `s'"
            if (`s' == 0) {
                local names "`names' `b'"
                local lag0 = 1
            }
            else if (`s' == 1) local names "`names' L.`b'"
            else local names "`names' L`s'.`b'"
        }
    }
    local K : word count `bases'
    local P : word count `cols'
    local p = 0
    foreach s of local cols {
        if (`s' > `p') local p = `s'
    }
    local dupchk : list dups names
    if ("`dupchk'" != "") {
        di as err "regressor `dupchk' entered twice"
        exit 198
    }

    // ---- sample
    marksample touse, novarlist
    markout `touse' `bases'
    qui count if `touse'
    if (r(N) == 0) error 2000
    tempvar Ti
    qui bysort `ivar' (`tvar'): egen long `Ti' = total(`touse')
    qui su `Ti' if `touse', meanonly
    local Tmin = r(min)
    local Tmax = r(max)

    // ---- number of differencing sets
    local sets = lower(strtrim("`sets'"))
    local dmaxfeas = `Tmax' - `p' - 1
    if (`ecode' >= 3) local sets "1"
    if ("`sets'" == "") local sets "1"
    if ("`sets'" == "max") {
        local m = min(`dmaxfeas', `maxsets')
        local setlab "max"
    }
    else {
        capture confirm integer number `sets'
        if (_rc | real("`sets'") < 1) {
            di as err "sets() must be a positive integer or max"
            exit 198
        }
        local m = real("`sets'")
        local setlab "`m'"
    }
    if (`ecode' <= 2 & `dmaxfeas' < 1) {
        di as err "too few time periods: MIV needs T >= p + 2 (T = `Tmax', p = `p')"
        exit 2001
    }
    if (`ecode' <= 2 & `m' > `dmaxfeas') {
        di as txt "(note: sets(`sets') exceeds the feasible maximum T - p - 1 = `dmaxfeas'; using `dmaxfeas')"
        local m = `dmaxfeas'
    }
    local Lmax = `p' + `m'
    if (`ecode' >= 3) local Lmax = `p' + 2

    // ---- working copies (time demeaning) and lags
    local wvars ""
    local k = 0
    foreach b of local bases {
        local ++k
        tempvar base`k'
        if ("`tdemean'" != "") {
            tempvar mu
            qui bysort `tvar': egen double `mu' = mean(cond(`touse', `b', .))
            qui gen double `base`k'' = `b' - `mu'
            drop `mu'
            sort `ivar' `tvar'
        }
        else qui gen double `base`k'' = `b'
        forvalues l = 0/`Lmax' {
            tempvar w`k'_`l'
            qui gen double `w`k'_`l'' = L`l'.`base`k''
            local wvars "`wvars' `w`k'_`l''"
        }
    }
    sort `ivar' `tvar'
    tempvar gid esamp
    qui egen long `gid' = group(`ivar') if `touse'
    qui gen byte `esamp' = 0

    tempname CK CS
    matrix `CK' = J(1, `P', .)
    matrix `CS' = J(1, `P', .)
    forvalues c = 1/`P' {
        matrix `CK'[1, `c'] = real(word("`colk'", `c'))
        matrix `CS'[1, `c'] = real(word("`cols'", `c'))
    }

    mata: _xtmiv_core("`wvars'", "`touse'", "`gid'", "`tvar'", "`esamp'",          ///
        st_matrix("`CK'"), st_matrix("`CS'"), `K', `p', `m', `Lmax', `ecode',      ///
        `vcode', `reps')

    tempname b V A
    matrix `b' = r(b)
    matrix `V' = r(V)
    matrix `A' = r(A)
    local N = r(N)
    local Nst = r(Nstack)
    local Ng = r(Ng)
    local sig2 = r(sigma2)
    local mused = r(msets)
    matrix colnames `b' = `names'
    matrix colnames `V' = `names'
    matrix rownames `V' = `names'
    tempname BD
    if (`vcode' == 3) {
        matrix `BD' = r(boot)
        matrix colnames `BD' = `names'
    }
    // Phillips-Han (2015) analytic variance for the AR(1) Anderson-Hsiao case
    local phv = .
    if (`ecode' >= 3 & `P' == 1 & `K' == 1) {
        local phv = r(phvar)
    }

    ereturn post `b' `V', esample(`esamp') depname(`dep') obs(`N')
    ereturn scalar N_g = `Ng'
    ereturn scalar N_stack = `Nst'
    ereturn scalar Tmin = `Tmin'
    ereturn scalar Tmax = `Tmax'
    ereturn scalar p = `p'
    ereturn scalar K = `K'
    ereturn scalar sets = `mused'
    ereturn scalar sigma2 = `sig2'
    ereturn scalar level = `level'
    ereturn scalar lag0 = `lag0'
    if (`vcode' == 3) {
        ereturn scalar reps = `reps'
        ereturn matrix boot = `BD'
    }
    if (`phv' < .) ereturn scalar V_ph2015 = `phv'
    ereturn matrix A = `A'
    ereturn local bases "`bases'"
    ereturn local setlab "`setlab'"
    ereturn local estimator "`est'"
    ereturn local vce "`vce'"
    ereturn local vcetype = cond(`vcode' == 2, "Robust", cond(`vcode' == 3, "Bootstrap", ""))
    ereturn local tdemean "`tdemean'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local predict ""
    ereturn local varlist "`varlist'"
    ereturn local ifin `"`if' `in'"'
    ereturn local cmdline "xtmiv `0'"
    ereturn local title "Modified IV estimator for dynamic panels"
    ereturn local cmd "xtmiv"

    if ("`notable'" == "") _xtmiv_display, level(`level')
    if ("`graph'" != "") xtmivplot coef
end

program define _xtmiv_display
    syntax [, Level(cilevel)]
    local est "`e(estimator)'"
    local lab "Modified IV (MIV) estimator"
    local ref "Mehic & Nordstrom (2026)"
    if ("`est'" == "iv") {
        local lab "IV estimator (level-difference instruments)"
        local ref "Mehic & Nordstrom (2026), eq. (21)"
    }
    if ("`est'" == "ahl") {
        local lab "Anderson-Hsiao IV, level instruments"
        local ref "Anderson & Hsiao (1981, 1982); Phillips & Han (2015)"
    }
    if ("`est'" == "ahd") {
        local lab "Anderson-Hsiao IV, difference instruments"
        local ref "Anderson & Hsiao (1981, 1982); Phillips & Han (2015)"
    }
    local mtag ""
    if ("`est'" == "miv" | ("`est'" == "iv" & e(sets) > 1)) {
        local mtag "-`e(sets)'"
        if ("`e(setlab)'" == "max") local mtag "-max (`e(sets)' sets)"
    }
    di
    di as txt "{bf:`lab'}`mtag'" _col(52) "Number of obs   = " as res %10.0fc e(N)
    di as txt "`ref'" _col(52) "Number of units = " as res %10.0fc e(N_g)
    di as txt "Panel: " as res "`e(ivar)'" as txt "   time: " as res "`e(tvar)'" _col(52) as txt "T (min, max)    = " as res %5.0f e(Tmin) as txt "," as res %4.0f e(Tmax)
    if ("`est'" == "miv" | "`est'" == "iv") {
        di as txt "Differencing lengths d = 1..`e(sets)'" _col(52) "Stacked rows    = " as res %10.0fc e(N_stack)
    }
    di as txt "Lag order p = " as res e(p) as txt ", variables K = " as res e(K) _col(52) as txt "sigma^2         = " as res %10.4f e(sigma2)
    if ("`e(tdemean)'" != "") di as txt "Time effects removed by cross-sectional demeaning (Remark 1)"
    _xtmiv_ctable, level(`level')
    _xtmiv_lr, level(`level')
    di as txt "{hline 14}{c BT}{hline 63}"
    local vn "conventional sandwich sigma^2 Q Z'Z Q' (Theorem 2-3, large T)"
    if ("`e(vce)'" == "robust") local vn "cluster-robust by `e(ivar)' (`e(N_g)' clusters)"
    if ("`e(vce)'" == "bootstrap") local vn "unit (cluster) bootstrap, `e(reps)' replications"
    di as txt "Std. errors: `vn'"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10.  Inference uses the normal distribution."
    if (("`est'" == "miv" | "`est'" == "iv") & "`e(vce)'" == "conventional" & e(K) > 1 & e(Tmin) - e(p) - 1 < 10) {
        di as txt "Note: with a VAR and short T the conventional variance omits unobserved"
        di as txt "      terms (Theorem 3); the paper recommends vce(bootstrap) here."
    }
    if (e(lag0) == 1 & ("`est'" == "miv" | "`est'" == "iv")) {
        di as txt "Note: lag-0 regressors use the s = 0 case of eqs. (24)-(26), an extension"
        di as txt "      that is valid under strict exogeneity."
    }
    if (e(V_ph2015) < .) {
        di as txt "Phillips-Han (2015) fixed-T analytic s.e. at the estimate: " as res %9.5f sqrt(e(V_ph2015))
    }
end

program define _xtmiv_ctable
    syntax [, Level(cilevel)]
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local P = colsof(`b')
    local zc = invnormal(1 - (100 - `level') / 200)
    local dep "`e(depvar)'"
    di as txt "{hline 14}{c TT}{hline 63}"
    di as txt %13s abbrev("`dep'", 13) " {c |}" %10s "Coef." %10s "Std. err." %7s "z" %7s "P>|z|" "  [`level'% conf. interval]"
    di as txt "{hline 14}{c +}{hline 63}"
    forvalues c = 1/`P' {
        local nm : word `c' of `names'
        local bb = `b'[1, `c']
        local se = sqrt(`V'[`c', `c'])
        local z = `bb' / `se'
        local pv = 2 * normal(-abs(`z'))
        local st ""
        if (`pv' < 0.10) local st "*"
        if (`pv' < 0.05) local st "**"
        if (`pv' < 0.01) local st "***"
        local lo = `bb' - `zc' * `se'
        local hi = `bb' + `zc' * `se'
        di as txt %13s abbrev("`nm'", 13) " {c |}" as res %10.6f `bb' %10.6f `se' %7.2f `z' %7.3f `pv' %11.6f `lo' %11.6f `hi' as txt " `st'"
    }
end

program define _xtmiv_lr
    syntax [, Level(cilevel)]
    tempname b V g
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local P = colsof(`b')
    local dep "`e(depvar)'"
    local est "`e(estimator)'"
    local rho = 0
    matrix `g' = J(1, `P', 0)
    forvalues c = 1/`P' {
        local nm : word `c' of `names'
        _ms_parse_parts `nm'
        local base "`r(name)'"
        if ("`base'" == "`dep'") {
            local rho = `rho' + `b'[1, `c']
            matrix `g'[1, `c'] = 1
        }
    }
    tempname vr
    matrix `vr' = `g' * `V' * `g''
    local ser = sqrt(`vr'[1, 1])
    local zc = invnormal(1 - (100 - `level') / 200)
    di as txt "{hline 14}{c +}{hline 63}"
    di as txt %13s "Long run" " {c |}"
    di as txt %13s "sum AR coefs" " {c |}" as res %10.6f `rho' %10.6f `ser' %7.2f (`rho' - 1) / `ser' as txt "  (z: H0 sum = 1)"
    if (abs(1 - `rho') < 1e-8 | `rho' >= 1) exit
    local bases "`e(bases)'"
    local K : word count `bases'
    if (`K' < 2) exit
    forvalues k = 2/`K' {
        local v : word `k' of `bases'
        local sb = 0
        tempname gk
        matrix `gk' = J(1, `P', 0)
        forvalues c = 1/`P' {
            local nm : word `c' of `names'
            _ms_parse_parts `nm'
            local base "`r(name)'"
            if ("`base'" == "`v'") {
                local sb = `sb' + `b'[1, `c']
                matrix `gk'[1, `c'] = 1 / (1 - `rho')
            }
        }
        local th = `sb' / (1 - `rho')
        forvalues c = 1/`P' {
            if (`g'[1, `c'] == 1) matrix `gk'[1, `c'] = `sb' / (1 - `rho')^2
        }
        tempname vk
        matrix `vk' = `gk' * `V' * `gk''
        local sek = sqrt(`vk'[1, 1])
        local zz = `th' / `sek'
        local pv = 2 * normal(-abs(`zz'))
        local st ""
        if (`pv' < 0.10) local st "*"
        if (`pv' < 0.05) local st "**"
        if (`pv' < 0.01) local st "***"
        di as txt %13s abbrev("LR `v'", 13) " {c |}" as res %10.6f `th' %10.6f `sek' %7.2f `zz' %7.3f `pv' %11.6f `th' - `zc' * `sek' %11.6f `th' + `zc' * `sek' as txt " `st'"
    }
end

mata:

real scalar _xtmiv_ix(real scalar k, real scalar l, real scalar Lmax)
{
    return((k - 1) * (Lmax + 1) + l + 1)
}

void _xtmiv_core(string scalar wvars, string scalar touse, string scalar gidv,
    string scalar tv, string scalar esv, real rowvector CK, real rowvector CS,
    real scalar K, real scalar p, real scalar m, real scalar Lmax,
    real scalar est, real scalar vcode, real scalar reps)
{
    real matrix W, Agl, Mrow, Zfull, Zd, Xd, A, Ainv, S, BD, info, Ai, sums
    real colvector gid, tt, Yd, ok, okidx, need, b, bgl, e, okr, de, w, phi, ebar, eps
    real colvector draw, esamp, gsel
    real scalar n, P, N, d, L, c, r, j, k, s, nd, Nst, sig2, cnt, rr, i, Nused, msets
    real scalar ix1, ix2, ix3, ix4, phv, Tph, T1, T2, T3, Ey2, rho

    st_view(W, ., tokens(wvars), touse)
    gid = st_data(., gidv, touse)
    tt = st_data(., tv, touse)
    n = rows(W)
    P = cols(CK)
    N = max(gid)
    Agl = J(N, P * P, 0)
    bgl = J(N, P, 0)
    Zfull = J(n, P, 0)
    esamp = J(n, 1, 0)
    Nst = 0
    Nused = 0
    msets = 0

    if (est <= 2) {
        for (d = 1; d <= m; d++) {
            L = p + d
            need = (_xtmiv_ix(1, 0, Lmax), _xtmiv_ix(1, 1, Lmax))
            for (k = 1; k <= K; k++) {
                need = need, _xtmiv_ix(k, L, Lmax)
                for (c = 1; c <= P; c++) {
                    need = need, _xtmiv_ix(k, CS[c], Lmax)
                }
            }
            need = uniqrows(need')'
            ok = (rownonmissing(W[., need]) :== cols(need))
            okidx = selectindex(ok)
            nd = rows(okidx)
            if (nd == 0) {
                continue
            }
            msets = d
            Nst = Nst + nd
            if (d == 1) {
                Nused = nd
                esamp[okidx] = J(nd, 1, 1)
            }
            Yd = W[okidx, _xtmiv_ix(1, 0, Lmax)] - W[okidx, _xtmiv_ix(1, 1, Lmax)]
            Zd = J(nd, P, .)
            Xd = J(nd, P, .)
            for (c = 1; c <= P; c++) {
                Xd[., c] = W[okidx, _xtmiv_ix(CK[c], CS[c], Lmax)]
                Zd[., c] = Xd[., c] - W[okidx, _xtmiv_ix(CK[c], L, Lmax)]
            }
            Mrow = J(nd, P * P, .)
            for (r = 1; r <= P; r++) {
                j = CK[r]
                s = CS[r]
                for (c = 1; c <= P; c++) {
                    k = CK[c]
                    if (est == 2) {
                        Mrow[., (r - 1) * P + c] = Zd[., r] :* Xd[., c]
                    } else {
                        ix1 = _xtmiv_ix(j, s, Lmax)
                        ix2 = _xtmiv_ix(j, L, Lmax)
                        ix3 = _xtmiv_ix(k, s, Lmax)
                        ix4 = _xtmiv_ix(k, L, Lmax)
                        Mrow[., (r - 1) * P + c] = Zd[., r] :* Zd[., c]
                        Mrow[., (r - 1) * P + c] = Mrow[., (r - 1) * P + c] - 0.5 :* ((W[okidx, ix1] - W[okidx, ix2]) :* (W[okidx, ix3] - W[okidx, ix4]))
                        Mrow[., (r - 1) * P + c] = Mrow[., (r - 1) * P + c] + 0.5 :* (W[okidx, ix1] :* W[okidx, ix4] - W[okidx, ix2] :* W[okidx, ix3])
                    }
                }
            }
            gsel = gid[okidx]
            info = panelsetup(gsel, 1)
            sums = panelsum(Mrow, info)
            Agl[gsel[info[., 1]], .] = Agl[gsel[info[., 1]], .] + sums
            sums = panelsum(Zd :* Yd, info)
            bgl[gsel[info[., 1]], .] = bgl[gsel[info[., 1]], .] + sums
            Zfull[okidx, .] = Zfull[okidx, .] + Zd
        }
    } else {
        // Anderson-Hsiao: D y_t on D X, instruments X at lag s+1 (levels) or its difference
        need = (_xtmiv_ix(1, 0, Lmax), _xtmiv_ix(1, 1, Lmax))
        for (c = 1; c <= P; c++) {
            need = need, _xtmiv_ix(CK[c], CS[c], Lmax), _xtmiv_ix(CK[c], CS[c] + 1, Lmax)
            if (est == 4) {
                need = need, _xtmiv_ix(CK[c], CS[c] + 2, Lmax)
            }
        }
        need = uniqrows(need')'
        ok = (rownonmissing(W[., need]) :== cols(need))
        okidx = selectindex(ok)
        nd = rows(okidx)
        if (nd == 0) {
            errprintf("no observations with the lags required by the Anderson-Hsiao estimator\n")
            exit(2001)
        }
        msets = 1
        Nst = nd
        Nused = nd
        esamp[okidx] = J(nd, 1, 1)
        Yd = W[okidx, _xtmiv_ix(1, 0, Lmax)] - W[okidx, _xtmiv_ix(1, 1, Lmax)]
        Zd = J(nd, P, .)
        Xd = J(nd, P, .)
        for (c = 1; c <= P; c++) {
            Xd[., c] = W[okidx, _xtmiv_ix(CK[c], CS[c], Lmax)] - W[okidx, _xtmiv_ix(CK[c], CS[c] + 1, Lmax)]
            if (est == 3) {
                Zd[., c] = W[okidx, _xtmiv_ix(CK[c], CS[c] + 1, Lmax)]
            } else {
                Zd[., c] = W[okidx, _xtmiv_ix(CK[c], CS[c] + 1, Lmax)] - W[okidx, _xtmiv_ix(CK[c], CS[c] + 2, Lmax)]
            }
        }
        Mrow = J(nd, P * P, .)
        for (r = 1; r <= P; r++) {
            for (c = 1; c <= P; c++) {
                Mrow[., (r - 1) * P + c] = Zd[., r] :* Xd[., c]
            }
        }
        gsel = gid[okidx]
        info = panelsetup(gsel, 1)
        sums = panelsum(Mrow, info)
        Agl[gsel[info[., 1]], .] = sums
        sums = panelsum(Zd :* Yd, info)
        bgl[gsel[info[., 1]], .] = sums
        Zfull[okidx, .] = Zd
    }

    A = rowshape(colsum(Agl), P)
    b = colsum(bgl)'
    Ainv = luinv(A)
    if (hasmissing(Ainv)) {
        errprintf("the denominator matrix is singular: check the lag structure and the sample\n")
        exit(498)
    }
    phi = Ainv * b
    if (est <= 2) {
        phi[1] = phi[1] + 1
    }

    // residuals
    if (est <= 2) {
        need = _xtmiv_ix(1, 0, Lmax)
        for (c = 1; c <= P; c++) {
            need = need, _xtmiv_ix(CK[c], CS[c], Lmax)
        }
        okr = (rownonmissing(W[., need]) :== cols(need))
        e = J(n, 1, .)
        okidx = selectindex(okr)
        Xd = J(rows(okidx), P, .)
        for (c = 1; c <= P; c++) {
            Xd[., c] = W[okidx, _xtmiv_ix(CK[c], CS[c], Lmax)]
        }
        e[okidx] = W[okidx, _xtmiv_ix(1, 0, Lmax)] - Xd * phi
        // sigma^2 from first differences of e (free of unit effects)
        de = J(n, 1, .)
        for (i = 2; i <= n; i++) {
            if (gid[i] == gid[i - 1]) {
                if (tt[i] == tt[i - 1] + 1) {
                    de[i] = e[i] - e[i - 1]
                }
            }
        }
        cnt = sum(de :< .)
        sig2 = sum(de :* de) / (2 * cnt)
        // unit-demeaned residuals for the cluster-robust variance
        eps = J(n, 1, 0)
        info = panelsetup(gid, 1)
        for (i = 1; i <= rows(info); i++) {
            ebar = e[|info[i, 1] \ info[i, 2]|]
            if (sum(ebar :< .) > 0) {
                eps[|info[i, 1] \ info[i, 2]|] = editmissing(ebar :- mean(select(ebar, ebar :< .)), 0)
            }
        }
    } else {
        e = J(n, 1, 0)
        e[okidx] = Yd - Xd * phi
        sig2 = sum(e[okidx] :* e[okidx]) / (2 * nd)
        eps = e
    }

    // variance
    if (vcode == 1) {
        S = sig2 :* quadcross(Zfull, Zfull)
    } else {
        info = panelsetup(gid, 1)
        sums = panelsum(Zfull :* eps, info)
        S = quadcross(sums, sums)
    }
    V = Ainv * S * Ainv'
    if (vcode == 3) {
        BD = J(reps, P, .)
        for (rr = 1; rr <= reps; rr++) {
            draw = ceil(N :* runiform(N, 1))
            w = J(N, 1, 0)
            for (i = 1; i <= N; i++) {
                w[draw[i]] = w[draw[i]] + 1
            }
            Ai = rowshape(w' * Agl, P)
            b = (w' * bgl)'
            BD[rr, .] = (lusolve(Ai, b))'
            if (est <= 2) {
                BD[rr, 1] = BD[rr, 1] + 1
            }
        }
        V = quadvariance(BD)
        st_matrix("r(boot)", BD)
    }
    V = (V + V') / 2

    // Phillips-Han (2015) analytic fixed-T variance (AR(1), eqs. 5 and 9)
    phv = .
    if (est >= 3 & P == 1 & K == 1) {
        rho = phi[1]
        Tph = nd / N + 1
        T1 = Tph - 1
        T2 = Tph - 2
        T3 = Tph - 3
        if (est == 3) {
            Ey2 = quadvariance(select(W[., _xtmiv_ix(1, 0, Lmax)], W[., _xtmiv_ix(1, 0, Lmax)] :< .))
            phv = (2 * sig2 * Ey2 + 2 * sig2^2 * T2 / (1 + rho)) * (1 + rho)^2 / (T1^2 * sig2^2) / N
        } else {
            phv = 2 * (1 + rho) * (2 + T3 * (3 - rho)) / (T2^2 * (1 - rho)^2) / N
        }
    }

    st_store(., esv, touse, esamp)
    st_matrix("r(b)", phi')
    st_matrix("r(V)", V)
    st_matrix("r(A)", A)
    st_numscalar("r(N)", Nused)
    st_numscalar("r(Nstack)", Nst)
    st_numscalar("r(Ng)", N)
    st_numscalar("r(sigma2)", sig2)
    st_numscalar("r(msets)", msets)
    st_numscalar("r(phvar)", phv)
}
end
