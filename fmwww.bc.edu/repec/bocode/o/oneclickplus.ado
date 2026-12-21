*! version 1.0.0  19dec2026  eStata - oneclickplus
*! Copyright (c) 2026 eStata. MIT License.
*! Inspired by Shutter Zor's oneclick; independently implemented in Mata.
*! Source: https://github.com/qiufeng662/StataOneClickPlus
version 15
mata:
real matrix ocp_stats(real matrix Z, real vector y, real vector w, real vector cl, real matrix Klist, real scalar nfixed)
{
    real scalar i, k, ncols, K, N, df, bcore, ssr, s2, se, t, G, ncl, Krank
    real matrix xs, invGs, Gw, mid, Wm
    real vector yg_s, b, u, score, meat, sj
    out = J(rows(Klist), 3, .)
    N = rows(Z)
    ncols = cols(Z)
    ncl = (sum(cl) == 0 ? 0 : 1)
    for (i = 1; i <= rows(Klist); i++) {
        xs = (1, 2)
        for (k = 3; k <= ncols - nfixed; k++) {
            if (Klist[i, k-2] == 1) {
                xs = (xs, k)
            }
        }
        for (k = ncols-nfixed+1; k <= ncols; k++) {
            xs = (xs, k)
        }
        K = cols(xs)
        Wm = w * J(1, K, 1)
        Gw = cross(Z[,xs], Wm :* Z[,xs])
        yg_s = cross(Z[,xs], w :* y)
        invGs = invsym(Gw)
        if (invGs[2,2] <= 0) {
            continue
        }
        b = invGs * yg_s
        bcore = b[2]
        u = y - Z[,xs] * b
        if (ncl == 0) {
            ssr = sum(w :* (u :^ 2))
            Krank = rank(Gw)
            df = N - Krank
            if (df <= 0 | ssr <= 0) {
                continue
            }
            s2 = ssr / df
            se = sqrt(s2 * invGs[2,2])
        }
        else {
            score = (Wm :* (u * J(1, K, 1))) :* Z[,xs]
            meat = J(K, K, 0)
            G = max(cl)
            for (k = 1; k <= G; k++) {
                sj = colsum(score :* (cl :== k))
                meat = meat + sj' * sj
            }
            mid = invGs * meat * invGs
            if (G > 1) {
                mid = mid * (G / (G - 1)) * ((N - 1) / (N - rank(Gw)))
            }
            if (mid[2,2] <= 0) {
                continue
            }
            se = sqrt(mid[2,2])
        }
        t = bcore / se
        out[i,1] = t
        out[i,2] = bcore
        out[i,3] = se
    }
    return(out)
}
real matrix ocp_subsets(real scalar n)
{
    real scalar m, i, j, bit
    real matrix M
    m = 2^n
    M = J(m, n, 0)
    if (n == 0) {
        return(M)
    }
    for (i = 0; i < m; i++) {
        for (j = 1; j <= n; j++) {
            bit = floor(i/2^(j-1)) - 2*floor(i/2^j)
            M[i+1, j] = bit
        }
    }
    return(M)
}
void ocp_run(string scalar varnames, string scalar yvar, string scalar wvar, string scalar clvar, real scalar nctrl, real scalar nfixed)
{
    real matrix Zm, KL, OUT
    real vector ym, w, cl, ucl, idx
    real scalar g
    Zm = st_data(., tokens(varnames), "")
    ym = st_data(., yvar, "")
    if (wvar == "") {
        w = J(rows(Zm), 1, 1)
    }
    else {
        w = st_data(., wvar, "")
    }
    if (clvar == "") {
        cl = J(rows(Zm), 1, 0)
    }
    else {
        cl = st_data(., clvar, "")
        ucl = uniqrows(cl)
        idx = J(rows(cl), 1, 0)
        for (g = 1; g <= rows(ucl); g++) {
            idx = idx + g * (cl :== ucl[g])
        }
        cl = idx
    }
    KL = ocp_subsets(nctrl)
    OUT = ocp_stats(Zm, ym, w, cl, KL, nfixed)
    st_matrix("ocp_stat", OUT)
    st_matrix("ocp_KL", KL)
}
end

program define oneclickplus, rclass
    version 15
    syntax varlist(numeric) [if] [in], core(varname numeric) ///
        [p(real 0.05) transform(str) winsor(str) aw(str) ///
         cluster(varname) tail(str) fe(str) feid(varname) fetid(varname)]
    local y : word 1 of `varlist'
    local ctrl : list varlist - y
    local nctrl : list sizeof ctrl
    if "`core'" == "`y'" {
        di as err "core() cannot equal depvar"
        exit 198
    }
    foreach c of local ctrl {
        if "`c'" == "`core'" {
            di as err "core() var cannot be in controls"
            exit 198
        }
    }
    if "`transform'" == "" {
        local transform none
    }
    if !inlist("`transform'", "none", "basic", "all") {
        di as err "transform() = none|basic|all"
        exit 198
    }
    if "`tail'" == "" {
        local tail two
    }
    if !inlist("`tail'", "two", "one") {
        di as err "tail() = two|one"
        exit 198
    }
    if "`fe'" == "" {
        local fe none
    }
    if !inlist("`fe'", "none", "individual", "time", "both") {
        di as err "fe() = none|individual|time|both"
        exit 198
    }
    if "`fe'" != "none" {
        if inlist("`fe'", "individual", "both") & "`feid'" == "" {
            di as err "fe() individual/both needs feid()"
            exit 198
        }
        if inlist("`fe'", "time", "both") & "`fetid'" == "" {
            di as err "fe() time/both needs fetid()"
            exit 198
        }
    }
    local forms raw
    if "`transform'" == "basic" {
        local forms "raw ln asinh"
    }
    if "`transform'" == "all" {
        local forms "raw ln asinh sqrt inv"
    }
    marksample touse
    quietly keep if `touse'
    local N = _N
    capture quietly drop _ocp_*
    quietly gen double _ocp_const = 1
    local wsuf raw
    if "`winsor'" != "" {
        if !inlist("`winsor'", "1", "5", "01", "05") {
            di as err "winsor() = 1|5"
            exit 198
        }
        if ("`winsor'" == "1" | "`winsor'" == "01") {
            local wpl 1
        }
        else {
            local wpl 5
        }
        local wph = `=100-`wpl''
        local wsuf w`winsor'
        foreach v of varlist `y' `core' {
            quietly _pctile `v', p(`wpl' `wph')
            local lo = r(r1)
            local hi = r(r2)
            quietly gen double _ocp_ws_`v' = `v'
            quietly replace _ocp_ws_`v' = `lo' if _ocp_ws_`v' < `lo'
            quietly replace _ocp_ws_`v' = `hi' if _ocp_ws_`v' > `hi'
        }
    }
    local wvar ""
    if "`aw'" != "" {
        quietly gen double _ocp_w = `aw'
        local wvar _ocp_w
    }
    local clvar ""
    if "`cluster'" != "" {
        local clvar `cluster'
    }
    local dum_ind ""
    local dum_time ""
    if inlist("`fe'", "individual", "both") {
        capture quietly drop _ocp_feid_*
        quietly tab `feid', gen(_ocp_feid_)
        unab fedall : _ocp_feid_*
        gettoken first rest : fedall
        local dum_ind `rest'
    }
    if inlist("`fe'", "time", "both") {
        capture quietly drop _ocp_fetid_*
        quietly tab `fetid', gen(_ocp_fetid_)
        unab fetall : _ocp_fetid_*
        gettoken first rest : fetall
        local dum_time `rest'
    }
    local nfixed_ind : list sizeof dum_ind
    local nfixed_time : list sizeof dum_time
    local nfixed = `nfixed_ind' + `nfixed_time'
    tempname res
    postfile `res' str500 subset str10 ytr str10 xtr str8 ws ///
        double(b se t pval) int(N k positive) using subset.dta, replace
    local nsig 0
    local total 0
    foreach yf of local forms {
        foreach xf of local forms {
            local ybase `y'
            local xbase `core'
            if "`winsor'" != "" {
                local ybase _ocp_ws_`y'
                local xbase _ocp_ws_`core'
            }
            capture quietly drop _ocp_tx
            quietly gen double _ocp_tx = .
            summ `xbase', meanonly
            local xmin = r(min)
            if "`xf'" == "raw" {
                quietly replace _ocp_tx = `xbase'
            }
            if "`xf'" == "ln" {
                quietly replace _ocp_tx = ln(`xbase' - `xmin' + 1)
            }
            if "`xf'" == "asinh" {
                quietly replace _ocp_tx = ln(`xbase' + sqrt(`xbase'^2 + 1))
            }
            if "`xf'" == "sqrt" {
                quietly replace _ocp_tx = sqrt(`xbase' - `xmin')
            }
            if "`xf'" == "inv" {
                quietly replace _ocp_tx = 1/(`xbase' - `xmin' + 1)
            }
            summ _ocp_tx, meanonly
            quietly replace _ocp_tx = _ocp_tx - r(mean)
            capture quietly drop _ocp_ty
            quietly gen double _ocp_ty = .
            summ `ybase', meanonly
            local ymin = r(min)
            if "`yf'" == "raw" {
                quietly replace _ocp_ty = `ybase'
            }
            if "`yf'" == "ln" {
                quietly replace _ocp_ty = ln(`ybase' - `ymin' + 1)
            }
            if "`yf'" == "asinh" {
                quietly replace _ocp_ty = ln(`ybase' + sqrt(`ybase'^2 + 1))
            }
            if "`yf'" == "sqrt" {
                quietly replace _ocp_ty = sqrt(`ybase' - `ymin')
            }
            if "`yf'" == "inv" {
                quietly replace _ocp_ty = 1/(`ybase' - `ymin' + 1)
            }
            summ _ocp_ty, meanonly
            quietly replace _ocp_ty = _ocp_ty - r(mean)
            capture quietly drop _ocp_z_*
            foreach c of local ctrl {
                summ `c', meanonly
                quietly gen double _ocp_z_`c' = `c' - r(mean)
            }
            local Z _ocp_const _ocp_tx
            foreach c of local ctrl {
                local Z `Z' _ocp_z_`c'
            }
            capture quietly drop _ocp_fe_*
            local fedummies ""
            foreach d of local dum_ind {
                quietly gen double _ocp_fe_`d' = `d'
                local fedummies `fedummies' _ocp_fe_`d'
            }
            foreach d of local dum_time {
                quietly gen double _ocp_fe_`d' = `d'
                local fedummies `fedummies' _ocp_fe_`d'
            }
            local Z `Z' `fedummies'
            local Zlist `"`Z'"'
            mata: ocp_run("`Zlist'", "_ocp_ty", "`wvar'", "`clvar'", `nctrl', `nfixed')
            local M = rowsof(ocp_stat)
            forvalues i = 1/`M' {
                local subset ""
                local k 2
                local j 1
                foreach c of local ctrl {
                    if (ocp_KL[`i',`j'] == 1) {
                        local subset "`subset' `c'"
                        local k = `k' + 1
                    }
                    local j = `j' + 1
                }
                local t = ocp_stat[`i',1]
                local b = ocp_stat[`i',2]
                local se = ocp_stat[`i',3]
                if (`t' == .) {
                    continue
                }
                local pval = 2*normal(-abs(`t'))
                if "`tail'" == "one" {
                    local pval = normal(-abs(`t'))
                }
                local positive = (`t' > 0)
                post `res' ("`subset'") ("`yf'") ("`xf'") ("`wsuf'") ///
                    (`b') (`se') (`t') (`pval') (`N') (`k') (`positive')
                if (`pval' < `p') {
                    local nsig = `nsig' + 1
                }
                local total = `total' + 1
            }
        }
    }
    postclose `res'
    preserve
    use subset.dta, clear
    gen hasctrl = (trim(subset) != "")
    gsort -hasctrl pval k
    local best_p = pval[1]
    local best_rank_y = ytr[1]
    local best_rank_x = xtr[1]
    local best_subset = subset[1]
    local best_t = t[1]
    local best_b = b[1]
    local best_se = se[1]
    local best_ws = ws[1]
    restore
    di ""
    di as txt "{hline 60}"
    di as txt "  oneclickplus v1.0 | `total' specs | N=`N' | p<`p' | transform=`transform' | fe=`fe' | tail=`tail'"
    di as txt "{hline 60}"
    di as txt "  significant specs: " as res `nsig' as txt " / `total'"
    di as txt "  ----------------------------------------------------------"
    di as txt "  BEST: y=`best_rank_y' x=`best_rank_x' controls=(" as res "`best_subset'" as txt ")"
    di as txt "        b=" as res %9.4g `best_b' as txt "  se=" as res %9.4g `best_se' ///
        as txt "  t=" as res %9.4g `best_t' as txt "  p=" as res %9.4g `best_p'
    di as txt "  ----------------------------------------------------------"
    di as txt "  full results -> subset.dta"
    di as txt "{hline 60}"
    di as txt "  eStata - oneclickplus | github.com/qiufeng662/StataOneClickPlus"
    di as txt "{hline 60}"
    return scalar nspecs = `total'
    return scalar nsig = `nsig'
    return scalar best_p = `best_p'
    return scalar best_t = `best_t'
    return local best_subset = "`best_subset'"
    return local best_ytr = "`best_rank_y'"
    return local best_xtr = "`best_rank_x'"
    return local best_ws = "`best_ws'"
end
