*! version 1.0.3  22dec2026  eStata - oneclickplus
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
    out = J(rows(Klist), 4, .)
    N = rows(Z)
    ncols = cols(Z)
    ncl = (sum(cl) == 0 ? 0 : 1)
    G = max(cl)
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
        out[i,4] = (ncl == 1 ? G : 0)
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
         cluster(varname) tail(str) fe(str) feid(varname) fetid(varname) ///
         direction(str)]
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
    if "`direction'" == "" {
        local direction either
    }
    if !inlist("`direction'", "either", "positive", "negative") {
        di as err "direction() = either|positive|negative"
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
    * 保护用户内存数据：命令内的 keep/drop/gen 都在临时副本上进行
    preserve
    local forms raw
    if "`transform'" == "basic" {
        local forms "raw ln asinh"
    }
    if "`transform'" == "all" {
        local forms "raw ln asinh sqrt inv"
    }
    * 样本标记：varlist + core + aw + cluster + FE ID 都不能缺
    marksample touse
    markout `touse' `core'
    if "`aw'" != "" {
        markout `touse' `aw'
        * Stata 的 [aw] 会剔除权重<=0 的观测
        quietly replace `touse' = 0 if `aw' <= 0 & `touse'
    }
    if "`cluster'" != "" {
        markout `touse' `cluster'
    }
    if inlist("`fe'", "individual", "both") {
        markout `touse' `feid'
    }
    if inlist("`fe'", "time", "both") {
        markout `touse' `fetid'
    }
    quietly keep if `touse'
    local N = _N
    capture quietly drop _ocp_*
    quietly gen double _ocp_const = 1

    * 内部变量一律用序号命名，避开原变量名长度限制
    * 因变量 -> _ocp_y, 核心变量 -> _ocp_x, 控制变量 -> _ocp_c1.._ocp_cK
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
        quietly gen double _ocp_y = `y'
        quietly gen double _ocp_x = `core'
        foreach v of varlist `y' `core' {
            quietly _pctile `v', p(`wpl' `wph')
            local lo = r(r1)
            local hi = r(r2)
            local tv _ocp_y
            if "`v'" == "`core'" {
                local tv _ocp_x
            }
            quietly replace `tv' = `lo' if `tv' < `lo'
            quietly replace `tv' = `hi' if `tv' > `hi'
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
        * 聚类数必须>=2，否则无法计算聚类稳健标准误
        quietly levelsof `cluster', local(cllevels)
        local nclusters : word count `cllevels'
        if `nclusters' < 2 {
            di as err "cluster() 变量只有 `nclusters' 个类别，聚类稳健标准误无法计算"
            exit 198
        }
    }
    * FE 虚拟变量 -> _ocp_f1..（序号）
    local nfixed 0
    local fevars ""
    if inlist("`fe'", "individual", "both") {
        capture quietly drop _ocp_feid_*
        quietly tab `feid', gen(_ocp_feid_)
        unab fedall : _ocp_feid_*
        gettoken first rest : fedall
        foreach d of local rest {
            local nfixed = `nfixed' + 1
            quietly gen double _ocp_f`nfixed' = `d'
            local fevars `fevars' _ocp_f`nfixed'
        }
    }
    if inlist("`fe'", "time", "both") {
        capture quietly drop _ocp_fetid_*
        quietly tab `fetid', gen(_ocp_fetid_)
        unab fetall : _ocp_fetid_*
        gettoken first rest : fetall
        foreach d of local rest {
            local nfixed = `nfixed' + 1
            quietly gen double _ocp_f`nfixed' = `d'
            local fevars `fevars' _ocp_f`nfixed'
        }
    }
    tempname res
    postfile `res' str500 subset str10 ytr str10 xtr str8 ws ///
        double(b se t pval) long N int(k positive g) using subset.dta, replace
    local nsig 0
    local total 0
    foreach yf of local forms {
        foreach xf of local forms {
            * 变换后的 Y/X -> _ocp_ty/_ocp_tx（固定短名）
            capture quietly drop _ocp_tx _ocp_ty
            quietly gen double _ocp_tx = .
            quietly gen double _ocp_ty = .
            * X 变换
            if "`winsor'" != "" {
                local xbase _ocp_x
            }
            else {
                local xbase `core'
            }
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
            * Y 变换
            if "`winsor'" != "" {
                local ybase _ocp_y
            }
            else {
                local ybase `y'
            }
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
            * 控制变量去均值 -> 序号 _ocp_c1..（固定短名）
            capture quietly drop _ocp_v*
            local ci 0
            foreach c of local ctrl {
                local ci = `ci' + 1
                summ `c', meanonly
                quietly gen double _ocp_v`ci' = `c' - r(mean)
            }
            local Z _ocp_const _ocp_tx
            forvalues j = 1/`nctrl' {
                local Z `Z' _ocp_v`j'
            }
            local Z `Z' `fevars'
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
                local g = ocp_stat[`i',4]
                if (`t' == .) {
                    continue
                }
                local positive = (`t' > 0)
                * 方向筛选
                if "`direction'" == "positive" & `t' <= 0 {
                    continue
                }
                if "`direction'" == "negative" & `t' >= 0 {
                    continue
                }
                * p 值：有聚类用 t(G-1)，无聚类用 t(N-K)；与 Stata 回归口径一致
                if `g' > 1 {
                    local dfp = `g' - 1
                }
                else {
                    local dfp = `N' - `k'
                }
                local pval = 2*ttail(`dfp', abs(`t'))
                if "`tail'" == "one" {
                    if "`direction'" == "positive" {
                        local pval = ttail(`dfp', `t')
                    }
                    else if "`direction'" == "negative" {
                        local pval = 1 - ttail(`dfp', `t')
                    }
                    else {
                        local pval = ttail(`dfp', abs(`t'))
                    }
                }
                post `res' ("`subset'") ("`yf'") ("`xf'") ("`wsuf'") ///
                    (`b') (`se') (`t') (`pval') (`N') (`k') (`positive') (`g')
                if (`pval' < `p') {
                    local nsig = `nsig' + 1
                }
                local total = `total' + 1
            }
        }
    }
    postclose `res'
    * 挑最优（外层 preserve 会在 restore 时恢复用户原始数据）
    use subset.dta, clear
    if _N > 0 {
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
    }
    else {
        local best_p .
        local best_rank_y ""
        local best_rank_x ""
        local best_subset ""
        local best_t .
        local best_b .
        local best_se .
        local best_ws ""
    }
    restore
    di ""
    di as txt "{hline 60}"
    di as txt "  oneclickplus v1.0.3 | `total' specs | N=`N' | p<`p' | transform=`transform' | fe=`fe' | tail=`tail' | dir=`direction'"
    di as txt "{hline 60}"
    di as txt "  significant specs: " as res `nsig' as txt " / `total'"
    if `total' == 0 {
        di as txt "  no valid specifications found (check for constant core variable)"
    }
    else {
        di as txt "  ----------------------------------------------------------"
        di as txt "  BEST: y=`best_rank_y' x=`best_rank_x' controls=(" as res "`best_subset'" as txt ")"
        di as txt "        b=" as res %9.4g `best_b' as txt "  se=" as res %9.4g `best_se' ///
            as txt "  t=" as res %9.4g `best_t' as txt "  p=" as res %9.4g `best_p'
    }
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
