*! xdiffar 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! Differencing-based estimation of a time-series AR(1) that is uniform over stationary and unit
*! root cases (Han, Phillips & Sul 2011, Econometric Theory 27:1117-1151)
*
*  Step -> equation map (Han, Phillips & Sul 2011)
*   (9)   single-lag estimator: sum_t=3+l..n (y_t-1 - y_t-1-l)(y_t - y_t-2-l) / sum (y_t-1 - y_t-1-l)^2
*   (10)  n_l^(1/2)(rho_l - rho) => N(0, 2(1+rho)/S_l(rho)),  S_l = sum_j=0..l-1 rho^j,  n_l = n-2-l
*   (12)  FAE: the same sums over l = 1..n-3;  computed through the identity (13) in O(n)
*   (13)  FAE = OLS(y_t on y_t-1, t = 3..n) + n0^-1 sum y_t-1^2 / sum ytil^2 + [y1 y2 - n0^-1 (y1+y2) sum y_t-1]/sum ytil^2
*   (18)  PAE: sums over l = 1..L;  (19) variance 2(1+rho) V_L(rho) / (n Sbar_L(rho))
*   FAE interval: limit (15) depends on the local-to-unity parameter; inverted as in Stock (1991)
*         by simulating the FAE at the sample size on a grid of rho <= 1 (Section 5, Remark 3)
*   Comparison: OLS (conditional MLE) of y_t on y_t-1 and a constant

program define xdiffar, eclass sortpreserve
    version 15.0
    if replay() {
        if ("`e(cmd)'" != "xdiffar") error 301
        _xdar_display
        exit
    }
    syntax varname(numeric ts) [if] [in] [, ESTimator(string) L(integer 0) Reps(integer 1000) ///
        SEED(string) Level(cilevel) GRid(integer 101) NOCI NOTABle ]
    local est = lower(strtrim("`estimator'"))
    if ("`est'" == "") local est "fae"
    if (!inlist("`est'", "fae", "pae", "lag")) {
        di as err "estimator() must be fae, pae or lag"
        exit 198
    }
    qui tsset
    local tvar "`r(timevar)'"
    local pvar "`r(panelvar)'"
    local delta = r(tdelta)
    marksample touse
    if ("`pvar'" != "") {
        qui levelsof `pvar' if `touse', local(pl)
        local np : word count `pl'
        if (`np' > 1) {
            di as err "xdiffar is for a single time series; select one unit with if, or use xtxdiff for panels"
            exit 459
        }
    }
    qui count if `touse'
    local n = r(N)
    if (`n' < 6) {
        di as err "at least 6 observations are needed"
        exit 2001
    }
    qui su `tvar' if `touse', meanonly
    if ((r(max) - r(min)) / `delta' + 1 != `n') {
        di as err "the sample must be a run of consecutive periods (no gaps)"
        exit 459
    }
    if ("`est'" == "pae" & `l' == 0) local l = ceil(sqrt(`n'))
    if ("`est'" == "lag" & `l' == 0) local l = 1
    if ("`est'" != "fae" & (`l' < 1 | `l' > `n' - 3)) {
        di as err "l() must be between 1 and n - 3 = " `n' - 3
        exit 198
    }
    if ("`seed'" != "") set seed `seed'
    local ecode = 1
    if ("`est'" == "pae") local ecode = 2
    if ("`est'" == "lag") local ecode = 3
    local doci = ("`noci'" == "")
    tempvar ord
    qui gen long `ord' = `tvar' if `touse'
    sort `ord'
    mata: _xdar_main("`varlist'", "`touse'", `ecode', `l', `level', `doci', `reps', `grid')
    tempname b V LG
    matrix `b' = r(rho)
    local rho = r(rho)
    local se = r(se)
    local lo = r(lo)
    local hi = r(hi)
    local mle = r(mle)
    local semle = r(se_mle)
    matrix `LG' = r(lagest)
    matrix colnames `b' = L.`varlist'
    if (`se' < .) {
        matrix `V' = (`se'^2)
        matrix colnames `V' = L.`varlist'
        matrix rownames `V' = L.`varlist'
        ereturn post `b' `V', esample(`touse') depname(`varlist') obs(`n')
    }
    else ereturn post `b', esample(`touse') depname(`varlist') obs(`n')
    ereturn scalar rho = `rho'
    ereturn scalar se = `se'
    ereturn scalar lb = `lo'
    ereturn scalar ub = `hi'
    ereturn scalar rho_mle = `mle'
    ereturn scalar se_mle = `semle'
    ereturn scalar L = `l'
    ereturn scalar level = `level'
    ereturn scalar reps = cond("`est'" == "fae" & `doci', `reps', .)
    ereturn matrix lagest = `LG'
    ereturn local estimator "`est'"
    ereturn local tvar "`tvar'"
    ereturn local title "Han-Phillips-Sul differencing estimator of an AR(1)"
    ereturn local cmdline "xdiffar `0'"
    ereturn local cmd "xdiffar"
    if ("`notable'" == "") _xdar_display
end

program define _xdar_display
    local est "`e(estimator)'"
    local lab "Full aggregation estimator (FAE), eq. (12)"
    if ("`est'" == "pae") local lab "Partial aggregation estimator (PAE), eq. (18), L = `e(L)'"
    if ("`est'" == "lag") local lab "Single-lag estimator, eq. (9), l = `e(L)'"
    local level = e(level)
    di
    di as txt "{bf:`lab'}" _col(56) "Obs = " as res %8.0fc e(N)
    di as txt "Han, Phillips & Sul (2011); time: " as res "`e(tvar)'"
    di as txt "{hline 22}{c TT}{hline 51}"
    di as txt %21s "Estimator" " {c |}" %10s "rho" %11s "Std. err." "   [`level'% conf. interval]"
    di as txt "{hline 22}{c +}{hline 51}"
    local nm "FAE"
    if ("`est'" == "pae") local nm "PAE"
    if ("`est'" == "lag") local nm "single lag"
    di as txt %21s "`nm'" " {c |}" as res %10.6f e(rho) _c
    if (e(se) < .) di as res %11.6f e(se) _c
    else di as txt %11s "" _c
    if (e(lb) < .) di as res %13.6f e(lb) %12.6f e(ub)
    else di as txt "         (not computed)"
    local zc = invnormal(1 - (1 - `level' / 100) / 2)
    di as txt %21s "OLS (conditional MLE)" " {c |}" as res %10.6f e(rho_mle) %11.6f e(se_mle) %13.6f e(rho_mle) - `zc' * e(se_mle) %12.6f e(rho_mle) + `zc' * e(se_mle)
    di as txt "{hline 22}{c BT}{hline 51}"
    if ("`est'" == "fae" & e(lb) < .) di as txt "FAE interval: simulated inversion (Stock 1991), " as res e(reps) as txt " draws per rho, rho <= 1."
    if ("`est'" == "pae") di as txt "PAE interval: uniform normal limit (19), valid for stationary and unit-root rho."
    if ("`est'" == "lag") di as txt "Interval: normal limit (10), valid for all rho in (-1, 1]."
    di as txt "The OLS interval is the usual normal one, not valid near a unit root."
end

mata:

// FAE of each column of Y through the identity (13)
real rowvector _xdar_fae(real matrix Y)
{
    real scalar n, n0
    real matrix yl, yt, ylt, ytt
    real rowvector sxx, ols, y1, y2, sl

    n = rows(Y)
    n0 = n - 2
    yl = Y[|2, 1 \ n - 1, cols(Y)|]
    yt = Y[|3, 1 \ n, cols(Y)|]
    ylt = yl :- colsum(yl) / n0
    ytt = yt :- colsum(yt) / n0
    sxx = colsum(ylt :* ylt)
    ols = colsum(ylt :* ytt) :/ sxx
    y1 = Y[1, .]
    y2 = Y[2, .]
    sl = colsum(yl)
    return(ols + (colsum(yl :* yl) / n0) :/ sxx + (y1 :* y2 - (y1 + y2) :* sl / n0) :/ sxx)
}

real scalar _xdar_S(real scalar rho, real scalar l)
{
    real scalar j, s
    s = 0
    for (j = 0; j <= l - 1; j = j + 1) {
        s = s + rho^j
    }
    return(s)
}

void _xdar_main(string scalar yv, string scalar sel, real scalar ecode, real scalar L,
                real scalar lev, real scalar doci, real scalar reps, real scalar ng)
{
    real colvector y, x, w, qs
    real scalar n, l, num, den, rho, se, lo, hi, zc, Sb, VL, j, g, rg, sd, mle, semle
    real matrix LG, Ysim, e
    real rowvector f, grid, acc
    real colvector xl, xt, res

    y = st_data(., yv, sel)
    n = rows(y)
    zc = invnormal(1 - (1 - lev / 100) / 2)
    // single-lag estimates for every l (eq. 9), their s.e. (eq. 10) and their share of the FAE weight
    LG = J(n - 3, 4, .)
    num = 0
    den = 0
    for (l = 1; l <= n - 3; l = l + 1) {
        x = y[|2 + l \ n - 1|] - y[|2 \ n - 1 - l|]
        w = y[|3 + l \ n|] - y[|1 \ n - 2 - l|]
        LG[l, 1] = l
        LG[l, 2] = quadcross(x, w) / quadcross(x, x)
        LG[l, 4] = quadcross(x, x)
        if (l <= L | ecode == 1) {
            num = num + quadcross(x, w)
            den = den + quadcross(x, x)
        }
    }
    for (l = 1; l <= n - 3; l = l + 1) {
        if (1 + LG[l, 2] > 0) {
            LG[l, 3] = sqrt(2 * (1 + LG[l, 2]) / _xdar_S(LG[l, 2], l) / (n - 2 - l))
        }
    }
    LG[., 4] = LG[., 4] / sum(LG[., 4])

    se = .
    lo = .
    hi = .
    if (ecode == 3) {
        rho = LG[L, 2]
        se = LG[L, 3]
    }
    if (ecode == 2) {
        rho = num / den
        if (1 + rho > 0) {
            Sb = 0
            for (l = 1; l <= L; l = l + 1) {
                Sb = Sb + _xdar_S(rho, l)
            }
            Sb = Sb / L
            VL = 1 / L
            for (l = 1; l <= L - 1; l = l + 1) {
                VL = VL + (1 - l / L + _xdar_S(rho, L - l) / L) * _xdar_S(rho, l) / Sb / L
            }
            se = sqrt(2 * (1 + rho) * VL / (n * Sb))
        }
    }
    if (ecode == 1) {
        f = _xdar_fae(y)
        rho = f[1]
    }
    if (ecode >= 2 & se < .) {
        lo = rho - zc * se
        hi = rho + zc * se
    }
    // FAE interval: simulate the FAE at sample size n on a grid of rho <= 1, x_0 = 0, and keep
    // the grid values whose central (lev)% simulated range covers the estimate
    if (ecode == 1 & doci) {
        sd = sqrt(max((1 - min((rho * rho, 0.99)), 1 / n)) / n)
        rg = max((-0.95, min((rho, 1)) - 8 * sd))
        grid = rg :+ (0..(ng - 1)) * ((1 - rg) / (ng - 1))
        acc = J(1, ng, 0)
        for (g = 1; g <= ng; g = g + 1) {
            e = rnormal(n, reps, 0, 1)
            Ysim = J(n, reps, 0)
            Ysim[1, .] = e[1, .]
            for (j = 2; j <= n; j = j + 1) {
                Ysim[j, .] = grid[g] * Ysim[j - 1, .] + e[j, .]
            }
            f = _xdar_fae(Ysim)
            qs = mm_quantile_xd(f', (1 - lev / 100) / 2 \ 1 - (1 - lev / 100) / 2)
            if (rho >= qs[1] & rho <= qs[2]) acc[g] = 1
        }
        if (sum(acc) > 0) {
            lo = min(select(grid, acc))
            hi = max(select(grid, acc))
        }
    }
    // OLS with a constant, t = 2..n
    xl = y[|1 \ n - 1|]
    xt = y[|2 \ n|]
    xl = xl :- mean(xl)
    mle = quadcross(xl, xt :- mean(xt)) / quadcross(xl, xl)
    res = (xt :- mean(xt)) - mle * xl
    semle = sqrt(quadcross(res, res) / (n - 3) / quadcross(xl, xl))

    st_numscalar("r(rho)", rho)
    st_numscalar("r(se)", se)
    st_numscalar("r(lo)", lo)
    st_numscalar("r(hi)", hi)
    st_numscalar("r(mle)", mle)
    st_numscalar("r(se_mle)", semle)
    st_matrix("r(lagest)", LG)
}

// empirical quantiles (type 7, as R's default)
real colvector mm_quantile_xd(real colvector x, real colvector p)
{
    real colvector s, q
    real scalar i, h, n, lo
    s = sort(x, 1)
    n = rows(s)
    q = J(rows(p), 1, .)
    for (i = 1; i <= rows(p); i = i + 1) {
        h = (n - 1) * p[i] + 1
        lo = floor(h)
        q[i] = s[n]
        if (lo < n) q[i] = s[lo] + (h - lo) * (s[lo + 1] - s[lo])
    }
    return(q)
}

end
