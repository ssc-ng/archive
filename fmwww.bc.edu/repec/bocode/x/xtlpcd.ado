*! xtlpcd 1.0.0  15dec2026
*! Panel local projections in cumulative differences: CMOLS and comparators (Ugarte-Ruiz 2026)
*! Author: Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map (Ugarte-Ruiz 2026, BBVA Research WP 26/09)
*   CMOLS        y_{i,t+h} - y_{i,t-1} = c + b_h s_it + g_h s_{i,t-1} + e     pooled OLS      eq.(20)
*   CMFE1/CMRE1  same specification, within / random-effects estimator                    eq.(20)
*   CMFE/CMRE    y_{i,t+h} - y_{i,t-1} = b_h s_it + e  (no shock lag)                     eq.(25)
*   FE/RE        y_{i,t+h} = mu_h + b_h s_it + u_i + e  (levels)                           eq.(24)
*   SPJ          2 b_FE - (b_A + b_B)/2, half panels split at floor((T_i+1)/2)  Mei, Sheng & Shi (2026)
*   added lags   y lags: levels for FE/RE/SPJ, first differences for CM*;  shock lags in levels  sec.4.2
*   truth        b_h = b sum_{i=0}^{h} rho_y^{h-i} rho_s^i                                 eq.(20)
*   s.e.         cluster(panel) [default], robust (HC1) or Driscoll-Kraay (xtscc conventions)  sec.3

program define xtlpcd, eclass sortpreserve
    version 15.0
    syntax varlist(min=2 numeric ts fv) [if] [in] [, Horizon(integer 10)        ///
        ESTimators(string) YLags(integer 0) SLags(integer 0) VCE(string)        ///
        DKlag(integer -1) Level(cilevel) GRaph NAME(string) TItle(string) ]

    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`ivar'" == ".") {
        di as err "xtlpcd needs panel data: xtset panelvar timevar"
        exit 459
    }
    if (`horizon' < 0 | `ylags' < 0 | `slags' < 0) {
        di as err "horizon(), ylags() and slags() must be non-negative"
        exit 198
    }

    // ---- estimators
    local allest "cmols cmre1 cmfe1 cmre cmfe re fe spj"
    local est = lower("`estimators'")
    if ("`est'" == "") local est "cmols"
    if ("`est'" == "all") local est "`allest'"
    foreach e of local est {
        local ok : list e in allest
        if (!`ok') {
            di as err "estimators(): `e' unknown; choose from `allest' or all"
            exit 198
        }
    }
    local est : list uniq est
    local nE : word count `est'

    // ---- variance
    local vce = lower(strtrim("`vce'"))
    if ("`vce'" == "" | "`vce'" == "cl" | "`vce'" == "cluster") local vce "cluster"
    if ("`vce'" == "r") local vce "robust"
    if ("`vce'" == "dkraay" | "`vce'" == "driscoll") local vce "dk"
    local vcode = 0
    if ("`vce'" == "cluster") local vcode = 1
    if ("`vce'" == "robust")  local vcode = 2
    if ("`vce'" == "dk")      local vcode = 3
    if (`vcode' == 0) {
        di as err "vce() must be cluster, robust or dk"
        exit 198
    }

    // ---- variables: depvar shock [controls]
    gettoken y rest : varlist
    gettoken s ctrl : rest
    _fv_check_depvar `y'
    marksample touse, novarlist
    qui count if `touse'
    if (r(N) == 0) error 2000

    local cvars
    if ("`ctrl'" != "") {
        fvrevar `ctrl'
        local cvars "`r(varlist)'"
    }

    // shock lag lists: CM*1 / CMOLS always carry s_{t-1}
    local sl1 "L(1/`=1+`slags'').`s'"
    local sl0 ""
    if (`slags' > 0) local sl0 "L(1/`slags').`s'"
    local yllev ""
    local yldif ""
    if (`ylags' > 0) {
        local yllev "L(1/`ylags').`y'"
        local yldif "L(1/`ylags').D.`y'"
    }

    tempname R CMP
    local H1 = `horizon' + 1
    matrix `R' = J(`H1', 7, .)
    matrix `CMP' = J(`H1', 1 + 3 * `nE', .)
    local z = invnormal(1 - (1 - `level' / 100) / 2)

    sort `ivar' `tvar'
    tempvar lhs th
    qui gen double `lhs' = .
    qui gen byte `th' = 0
    local Nmin = .
    local Nmax = 0
    forvalues h = 0/`horizon' {
        local row = `h' + 1
        matrix `CMP'[`row', 1] = `h'
        local j = 0
        foreach e of local est {
            local j = `j' + 1
            local cm = inlist("`e'", "cmols", "cmre1", "cmfe1", "cmre", "cmfe")
            if (`cm') qui replace `lhs' = F`h'.`y' - L.`y'
            else qui replace `lhs' = F`h'.`y'
            if (inlist("`e'", "cmols", "cmre1", "cmfe1")) local rhs "`s' `sl1' `yldif'"
            else if (inlist("`e'", "cmre", "cmfe")) local rhs "`s' `sl0' `yldif'"
            else local rhs "`s' `sl0' `yllev'"
            local rhs "`rhs' `cvars'"
            fvrevar `rhs'
            local rhsv "`r(varlist)'"
            qui replace `th' = `touse'
            markout `th' `lhs' `rhsv'
            local meth = 1
            if (inlist("`e'", "cmfe1", "cmfe", "fe")) local meth = 2
            if (inlist("`e'", "cmre1", "cmre", "re")) local meth = 3
            if ("`e'" == "spj") local meth = 4
            local su = 0
            local se = 1
            if (`meth' == 3) {
                capture qui xtreg `lhs' `rhsv' if `th', re
                if (_rc) {
                    di as err "xtreg, re failed for estimator `e' at h = `h'"
                    exit _rc
                }
                local su = e(sigma_u)
                local se = e(sigma_e)
                if (`su' >= .) local su = 0
            }
            mata: _xtlpcd_fit("`lhs'", "`rhsv'", "`ivar'", "`tvar'", "`th'", ///
                `meth', `vcode', `dklag', `su', `se')
            matrix `CMP'[`row', 3 * `j' - 1] = scalar(__xlb)
            matrix `CMP'[`row', 3 * `j']     = scalar(__xls)
            matrix `CMP'[`row', 3 * `j' + 1] = scalar(__xln)
            if (`j' == 1) {
                matrix `R'[`row', 1] = `h'
                matrix `R'[`row', 2] = scalar(__xlb)
                matrix `R'[`row', 3] = scalar(__xls)
                matrix `R'[`row', 4] = scalar(__xlb) - `z' * scalar(__xls)
                matrix `R'[`row', 5] = scalar(__xlb) + `z' * scalar(__xls)
                matrix `R'[`row', 6] = scalar(__xln)
                matrix `R'[`row', 7] = scalar(__xlg)
                local Nmin = min(`Nmin', scalar(__xln))
                local Nmax = max(`Nmax', scalar(__xln))
                local dkm = scalar(__xlm)
            }
        }
    }
    capture scalar drop __xlb __xls __xln __xlg __xlm

    // ---- names
    matrix colnames `R' = h b se lo hi N panels
    local cn "h"
    foreach e of local est {
        local cn "`cn' b_`e' se_`e' N_`e'"
    }
    matrix colnames `CMP' = `cn'
    local rn
    forvalues h = 0/`horizon' {
        local rn `rn' `h'
    }
    matrix rownames `R' = `rn'
    matrix rownames `CMP' = `rn'

    // ---- post the first estimator
    tempname b V
    matrix `b' = `R'[1..., 2]'
    matrix `V' = J(`H1', `H1', 0)
    forvalues h = 1/`H1' {
        matrix `V'[`h', `h'] = `R'[`h', 3]^2
    }
    local cn
    forvalues h = 0/`horizon' {
        local cn `cn' h`h'
    }
    matrix colnames `b' = `cn'
    matrix colnames `V' = `cn'
    matrix rownames `V' = `cn'
    qui count if `touse'
    local Nall = r(N)
    ereturn post `b' `V', esample(`touse')
    ereturn local cmd "xtlpcd"
    ereturn local title "Panel local projections in cumulative differences"
    ereturn local depvar "`y'"
    ereturn local response "`y'"
    ereturn local impulse "`s'"
    ereturn local controls "`ctrl'"
    ereturn local estimators "`est'"
    ereturn local estimator : word 1 of `est'
    ereturn local vce "`vce'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn scalar N = `Nall'
    ereturn scalar N_min = `Nmin'
    ereturn scalar N_max = `Nmax'
    ereturn scalar H = `horizon'
    ereturn scalar ylags = `ylags'
    ereturn scalar slags = `slags'
    ereturn scalar level = `level'
    if ("`vce'" == "dk") ereturn scalar dklag = `dkm'
    ereturn matrix irf = `R'
    ereturn matrix compare = `CMP'

    _xtlpcd_display

    if ("`graph'" != "") {
        lpfrontierplot, name(`name') title(`title')
    }
end

program define _xtlpcd_display
    tempname M C
    matrix `M' = e(irf)
    matrix `C' = e(compare)
    local H = e(H)
    local lev = e(level)
    local est "`e(estimators)'"
    local nE : word count `est'
    local e1 : word 1 of `est'
    local lab_cmols "CMOLS"
    local lab_cmre1 "CMRE1"
    local lab_cmfe1 "CMFE1"
    local lab_cmre "CMRE"
    local lab_cmfe "CMFE"
    local lab_re "RE"
    local lab_fe "FE"
    local lab_spj "SPJ"
    local vl "clustered by `e(ivar)'"
    if ("`e(vce)'" == "robust") local vl "robust (HC1)"
    if ("`e(vce)'" == "dk") local vl "Driscoll-Kraay, lag `=e(dklag)'"
    di
    di as txt "{bf:Panel local projection}: `lab_`e1'' (Ugarte-Ruiz 2026)" _col(56) "N obs = " as res %9.0fc e(N)
    di as txt "Response: " as res "`e(response)'" as txt "   Shock: " as res "`e(impulse)'" ///
        _col(56) as txt "Obs/h = " as res %5.0f e(N_min) as txt "-" as res %5.0f e(N_max)
    if ("`e(controls)'" != "") di as txt "Controls: `e(controls)'"
    di as txt "Added lags: y " as res e(ylags) as txt ", shock " as res e(slags) ///
        as txt ".   Std. errors: `vl'"
    di as txt "{hline 78}"
    di as txt "     h {c |}" _col(13) "IRF" _col(22) "Std. err." _col(36) "z" _col(41) "P>|z|" ///
        _col(50) "[`lev'% conf. interval]" _col(73) "Obs"
    di as txt "{hline 7}{c +}{hline 70}"
    forvalues i = 1/`=`H'+1' {
        local b = `M'[`i', 2]
        local s = `M'[`i', 3]
        local zz = `b' / `s'
        local p = 2 * normal(-abs(`zz'))
        local st "   "
        if (`p' < .10) local st "*  "
        if (`p' < .05) local st "** "
        if (`p' < .01) local st "***"
        di as txt %6.0f `M'[`i', 1] " {c |}" as res %10.4f `b' as txt "`st'" ///
            as res %9.4f `s' %8.2f `zz' %8.3f `p' "   " %9.4f `M'[`i', 4] " " %9.4f `M'[`i', 5] ///
            %6.0f `M'[`i', 6]
    }
    di as txt "{hline 78}"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10."

    if (`nE' > 1) {
        local nb = ceil(`nE' / 5)
        forvalues blk = 1/`nb' {
            local j1 = (`blk' - 1) * 5 + 1
            local j2 = min(`blk' * 5, `nE')
            local w = 7 + 13 * (`j2' - `j1' + 1)
            di
            if (`blk' == 1) di as txt "Comparison of estimators (Std. err. in parentheses)"
            di as txt "{hline `w'}"
            local hdr "     h {c |}"
            di as txt "     h {c |}" _continue
            forvalues j = `j1'/`j2' {
                local e : word `j' of `est'
                di as txt %13s "`lab_`e''" _continue
            }
            di
            di as txt "{hline 7}{c +}{hline `=`w'-8'}"
            forvalues i = 1/`=`H'+1' {
                di as txt %6.0f `C'[`i', 1] " {c |}" _continue
                forvalues j = `j1'/`j2' {
                    local b = `C'[`i', 3 * `j' - 1]
                    local s = `C'[`i', 3 * `j']
                    local p = 2 * normal(-abs(`b' / `s'))
                    local st "   "
                    if (`p' < .10) local st "*  "
                    if (`p' < .05) local st "** "
                    if (`p' < .01) local st "***"
                    di as res %10.4f `b' as txt "`st'" _continue
                }
                di
                di as txt "       {c |}" _continue
                forvalues j = `j1'/`j2' {
                    local s = `C'[`i', 3 * `j']
                    local sf : di %8.4f `s'
                    local sf = strtrim("`sf'")
                    di as txt %12s "(`sf')" " " _continue
                }
                di
            }
            di as txt "{hline `w'}"
        }
        di as txt "CMOLS, CMRE1, CMFE1: y(t+h)-y(t-1) on s(t), s(t-1) (eq. 20); CMRE, CMFE: no"
        di as txt "s(t-1) (eq. 25); RE, FE, SPJ: y(t+h) in levels (eq. 24). All in e(compare)."
    }
end

mata:

// Within (fixed-effects) demeaning by panel; data sorted by panel.
real matrix _xtlpcd_within(real matrix Z, real matrix info)
{
    real matrix W
    real scalar i
    real matrix Zi
    W = Z
    for (i = 1; i <= rows(info); i = i + 1) {
        Zi = panelsubmatrix(Z, i, info)
        W[|info[i, 1], 1 \ info[i, 2], cols(Z)|] = Zi :- mean(Zi)
    }
    return(W)
}

// meth: 1 pooled OLS (+const), 2 within FE, 3 random effects (quasi-demeaned), 4 SPJ (FE)
// vce : 1 cluster by panel, 2 robust HC1, 3 Driscoll-Kraay (xtscc conventions)
void _xtlpcd_fit(string scalar yv, string scalar xv, string scalar idv, string scalar tv,
    string scalar tous, real scalar meth, real scalar vce, real scalar dklag,
    real scalar su, real scalar sige)
{
    real colvector Y, ID, TM, Yt, b, bA, bB, e, th, Ti, cut, selA, selB, tu, idx, mk
    real matrix X, Xt, D, XXi, info, M, Hm, Om, infoA, infoB, XA, XB, Xsub, Yi, Xi, gi
    real scalar n, K, G, i, kdf, adj, Tn, m, j, w, c, nA, st, en

    Y = st_data(., yv, tous)
    X = st_data(., xv, tous)
    ID = st_data(., idv, tous)
    TM = st_data(., tv, tous)
    n = rows(Y)
    K = cols(X)
    info = panelsetup(ID, 1)
    G = rows(info)
    kdf = K + 1

    if (meth == 1) {
        Xt = X, J(n, 1, 1)
        Yt = Y
    }
    else if (meth == 2 | meth == 4) {
        Xt = _xtlpcd_within(X, info)
        Yt = _xtlpcd_within(Y, info)
    }
    else {
        Ti = info[., 2] - info[., 1] :+ 1
        th = J(n, 1, 0)
        Xt = J(n, K + 1, .)
        Yt = J(n, 1, .)
        for (i = 1; i <= G; i = i + 1) {
            c = 0
            if (su > 0) c = 1 - sqrt(sige^2 / (Ti[i] * su^2 + sige^2))
            Yi = panelsubmatrix(Y, i, info)
            Xi = panelsubmatrix(X, i, info)
            Yt[|info[i, 1] \ info[i, 2]|] = Yi :- c * mean(Yi)
            Xt[|info[i, 1], 1 \ info[i, 2], K|] = Xi :- c * mean(Xi)
            Xt[|info[i, 1], K + 1 \ info[i, 2], K + 1|] = J(Ti[i], 1, 1 - c)
        }
    }
    XXi = invsym(quadcross(Xt, Xt))
    b = XXi * quadcross(Xt, Yt)
    D = Xt

    if (meth == 4) {
        // split-panel jackknife (Mei, Sheng & Shi 2026; split as in xtlp)
        mk = J(n, 1, 0)
        for (i = 1; i <= G; i = i + 1) {
            st = info[i, 1]
            en = info[i, 2]
            c = floor((en - st + 2) / 2)
            mk[|st \ (st + c - 1)|] = J(c, 1, 1)
        }
        selA = selectindex(mk :== 1)
        selB = selectindex(mk :== 0)
        infoA = panelsetup(ID[selA], 1)
        infoB = panelsetup(ID[selB], 1)
        XA = _xtlpcd_within(X[selA, .], infoA)
        XB = _xtlpcd_within(X[selB, .], infoB)
        bA = invsym(quadcross(XA, XA)) * quadcross(XA, _xtlpcd_within(Y[selA], infoA))
        bB = invsym(quadcross(XB, XB)) * quadcross(XB, _xtlpcd_within(Y[selB], infoB))
        b = 2 * b - .5 * (bA + bB)
        Xsub = J(n, K, .)
        Xsub[selA, .] = XA
        Xsub[selB, .] = XB
        D = 2 * Xt - Xsub
    }
    e = Yt - Xt * b

    if (vce == 1) {
        M = J(cols(Xt), cols(Xt), 0)
        for (i = 1; i <= G; i = i + 1) {
            gi = quadcross(panelsubmatrix(D, i, info), panelsubmatrix(e, i, info))
            M = M + gi * gi'
        }
        adj = ((n - 1) / (n - kdf)) * (G / (G - 1))
    }
    else if (vce == 2) {
        M = quadcross(D, e:^2, D)
        adj = n / (n - kdf)
        if (meth == 2 | meth == 4) adj = n / (n - G - K)
    }
    else {
        tu = uniqrows(TM)
        Tn = rows(tu)
        Hm = J(Tn, cols(D), 0)
        for (i = 1; i <= Tn; i = i + 1) {
            idx = selectindex(TM :== tu[i])
            Hm[i, .] = quadcross(D[idx, .], e[idx])'
        }
        m = dklag
        if (m < 0) m = floor(4 * (Tn / 100)^(2 / 9))
        if (m > Tn - 1) m = Tn - 1
        M = quadcross(Hm, Hm)
        for (j = 1; j <= m; j = j + 1) {
            w = 1 - j / (m + 1)
            Om = quadcross(Hm[|j + 1, 1 \ Tn, .|], Hm[|1, 1 \ Tn - j, .|])
            M = M + w * (Om + Om')
        }
        adj = ((n - 1) / (n - kdf)) * (Tn / (Tn - 1))
        st_numscalar("__xlm", m)
    }
    M = XXi * M * XXi * adj
    st_numscalar("__xlb", b[1])
    st_numscalar("__xls", sqrt(M[1, 1]))
    st_numscalar("__xln", n)
    st_numscalar("__xlg", G)
    if (vce != 3) st_numscalar("__xlm", .)
}
end
