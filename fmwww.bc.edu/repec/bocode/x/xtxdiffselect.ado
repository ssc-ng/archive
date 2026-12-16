*! xtxdiffselect 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! Lag-order selection for the panel AR(p) with fixed effects by X-differencing
*! (Han, Phillips & Sul 2017, Econometric Reviews 36:225-240; Han, Phillips & Sul 2010, Section 4.2)
*
*  Criteria, applied to the X-differenced regression of order k = 0..kmax (HPS 2017, Tables 5-6)
*   sigma2_k = SSR_k / (2 * stacked rows)  (Var(e_t - e*_s) = 2 sigma^2);  nT_k = (i,t) pairs used
*   IC0  ln sigma2_k + k ln(nT_k)/nT_k, each k on its own rows               (BIC, eq. 3-4: overfits)
*   IC1  ln sigma2_k + k ln(sqrt(nT_k))/sqrt(nT_k)                           (modified penalty)
*   IC2  ln sigma2~_k + k ln(nT*)/nT*, every k on the rows of AR(kmax)       (truncated sample)
*   GS   k = largest k with |t_k| >= d, t_k the robust t of the k-th lag in AR(k) (eq. 5);
*        d = invnormal(1 - a/2), a = exp(ln(0.25) sqrt(nT)/10)               (eq. 6)
*   WP   2010 working paper eqs. (26)-(28): t >= 2kmax+2, s <= t-2kmax-1,
*        BIC = ln(SSR/#pairs) + k ln(nT*)/nT*, nT* = n(T - 2kmax - 1)

program define xtxdiffselect, rclass sortpreserve
    version 15.0
    syntax varname(numeric) [if] [in] [, KMax(integer 4) SELect(string) SIGlevel(real -1) ///
        TDEMean ESTimate GRaph NAME(string) EXPort(string) * ]
    local dep "`varlist'"
    if (`kmax' < 1) {
        di as err "kmax() must be at least 1"
        exit 198
    }
    local select = lower(strtrim("`select'"))
    if ("`select'" == "") local select "gs"
    if (!inlist("`select'", "gs", "ic0", "ic1", "ic2", "wp")) {
        di as err "select() must be gs, ic0, ic1, ic2 or wp"
        exit 198
    }
    if (`siglevel' != -1 & (`siglevel' <= 0 | `siglevel' >= 100)) {
        di as err "siglevel() must be a percentage between 0 and 100"
        exit 198
    }
    // the Mata engine lives in xtxdiff.ado
    capture mata: mata describe _xtxd_acc()
    if (_rc) {
        qui findfile xtxdiff.ado
        capture program drop xtxdiff
        qui run "`r(fn)'"
    }
    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    local delta = r(tdelta)
    if ("`ivar'" == "" | "`ivar'" == "." | "`tvar'" == "" | "`tvar'" == ".") {
        di as err "xtxdiffselect needs panel data declared with: xtset panelvar timevar"
        exit 459
    }
    marksample touse
    sort `ivar' `tvar'
    tempvar yc gid tpos
    if ("`tdemean'" != "") {
        tempvar mu
        qui bysort `tvar': egen double `mu' = mean(cond(`touse', `dep', .))
        qui gen double `yc' = `dep' - `mu' if `touse'
    }
    else qui gen double `yc' = `dep' if `touse'
    sort `ivar' `tvar'
    qui egen long `gid' = group(`ivar') if `touse'
    qui su `tvar' if `touse', meanonly
    qui gen long `tpos' = round((`tvar' - r(min)) / `delta') + 1 if `touse'
    qui su `tpos', meanonly
    local Tmax = r(max)
    if (`Tmax' < `kmax' + 3) {
        di as err "kmax() is too large: the AR(kmax) PFAE needs T >= kmax + 3 = " `kmax' + 3
        exit 2001
    }
    local wpok = (`Tmax' >= 2 * `kmax' + 3)
    local fixed = (`siglevel' != -1)
    local sl = `siglevel' / 100
    mata: _xtxd_select("`yc'", "`gid'", "`tpos'", "`touse'", `kmax', `fixed', `sl', `wpok')
    tempname R
    matrix `R' = r(table)
    local alpha = r(alpha)
    local dcrit = r(d)
    local nT = r(nT)
    local Ng = r(N_g)
    foreach c in ic0 ic1 ic2 wp gs {
        local k_`c' = r(k_`c')
    }
    local rn ""
    forvalues k = 0/`kmax' {
        local rn "`rn' k`k'"
    }
    matrix rownames `R' = `rn'
    matrix colnames `R' = IC0 IC1 IC2 WP t_k p_k

    // ---- table
    di
    di as txt "{bf:Lag-order selection by X-differencing}" _col(52) "Dependent var.  = " as res "`dep'"
    di as txt "Han, Phillips & Sul (2017); PFAE of AR(k), k = 0..`kmax'" _col(52) "Number of units = " as res %10.0fc `Ng'
    di as txt "{hline 7}{c TT}{hline 66}"
    di as txt "    k  {c |}" %11s "IC0" %11s "IC1" %11s "IC2" %11s "WP 2010" %11s "GS: t_k" %9s "p"
    di as txt "{hline 7}{c +}{hline 66}"
    forvalues k = 0/`kmax' {
        local r = `k' + 1
        di as txt %5.0f `k' "  {c |}" _c
        foreach c in 1 2 3 4 {
            local v = `R'[`r', `c']
            local w "ic0"
            if (`c' == 2) local w "ic1"
            if (`c' == 3) local w "ic2"
            if (`c' == 4) local w "wp"
            local mk " "
            if (`k' == `k_`w'') local mk "*"
            if (`v' >= .) di as txt %10s "." " " _c
            else di as res %10.5f `v' as txt "`mk'" _c
        }
        local tv = `R'[`r', 5]
        local pv = `R'[`r', 6]
        local mk " "
        if (`k' == `k_gs' & `k' > 0) local mk "*"
        if (`tv' >= .) di as txt %10s "." " " %9s "."
        else di as res %10.3f `tv' as txt "`mk'" as res %9.4f `pv'
    }
    di as txt "{hline 7}{c BT}{hline 66}"
    di as txt "Selected order:  IC0 = " as res `k_ic0' as txt "   IC1 = " as res `k_ic1' as txt "   IC2 = " as res `k_ic2' _c
    if (`wpok') di as txt "   WP = " as res `k_wp' _c
    di as txt "   GS = " as res `k_gs'
    if (`fixed') di as txt "GS: fixed level " as res %5.2f `siglevel' as txt "%, critical value " as res %6.3f `dcrit'
    else {
        di as txt "GS: level a = exp(ln(0.25) sqrt(nT)/10) = " as res %6.4f `alpha' as txt " (eq. 6), nT = " as res %9.0fc `nT'
        di as txt "    critical value d = " as res %6.3f `dcrit'
    }
    di as txt "IC0 is the panel BIC: inconsistent, overfits with probability near 1/2."
    di as txt "IC1, IC2 and GS are consistent; HPS (2017) find GS and IC2 most reliable."
    di as txt "* marks the order chosen by each rule."
    if (!`wpok') di as txt "WP 2010 criterion not available: it needs T >= 2 kmax + 3."
    local kh = `k_`select''
    return scalar k = `kh'
    foreach c in ic0 ic1 ic2 wp gs {
        return scalar k_`c' = `k_`c''
    }
    return scalar kmax = `kmax'
    return scalar alpha = `alpha'
    return scalar d = `dcrit'
    return scalar nT = `nT'
    return scalar N_g = `Ng'
    return local select "`select'"
    return local depvar "`dep'"
    matrix _xtxdsel = `R'
    matrix _xtxdseld = (`dcrit')
    if ("`graph'" != "") xtxdiffplot select, name(`name') export(`export')
    return matrix table = `R'
    if ("`estimate'" != "") {
        if (`kh' == 0) di as txt _n "The selected order is 0: no X-differencing regression to estimate."
        else {
            di as txt _n "Estimating the selected AR(`kh') by xtxdiff:"
            xtxdiff `dep' `if' `in', lags(`kh') `tdemean' `options'
        }
    }
end

mata:

// SSR of the X-differenced AR(k) on the pairs t >= t0, s <= t - q
real rowvector _xtxd_fitk(real matrix Y, real scalar k, real scalar t0, real scalar q)
{
    real matrix A, Ai, ci, GA, Gc, eta, Ainv, V
    real colvector c, yy, rho
    real scalar np, nit, ssr, tk, j, n

    _xtxd_acc(Y, k, t0, q, A, c, Ai, ci, yy, np, nit, GA, Gc)
    if (k == 0) return((sum(yy), np, nit, .))
    if (rank(A) < k) return((., np, nit, .))
    Ainv = invsym(A)
    rho = Ainv * c
    ssr = sum(yy) - 2 * rho' * c + rho' * A * rho
    n = rows(Y)
    eta = J(n, k, 0)
    for (j = 1; j <= k; j = j + 1) {
        eta[., j] = ci[., j] - Ai[|1, (j - 1) * k + 1 \ n, j * k|] * rho
    }
    V = Ainv * quadcross(eta, eta) * Ainv
    tk = rho[k] / sqrt(V[k, k])
    return((ssr, np, nit, tk))
}

void _xtxd_select(string scalar yv, string scalar gidv, string scalar tposv, string scalar sel,
                  real scalar kmax, real scalar fixed, real scalar sl, real scalar wpok)
{
    real matrix Y, R
    real rowvector f
    real scalar k, s2, nT, alpha, d, kh, j, best, nT2
    real colvector col
    string rowvector cn

    Y = _xtxd_ymat(yv, gidv, tposv, sel)
    R = J(kmax + 1, 6, .)
    for (k = 0; k <= kmax; k = k + 1) {
        // own rows: t >= k+2, s <= t-k-1
        f = _xtxd_fitk(Y, k, k + 2, k + 1)
        s2 = f[1] / (2 * f[2])
        nT = f[3]
        R[k + 1, 1] = ln(s2) + k * ln(nT) / nT
        R[k + 1, 2] = ln(s2) + k * ln(sqrt(nT)) / sqrt(nT)
        if (k > 0) {
            R[k + 1, 5] = f[4]
            R[k + 1, 6] = 2 * normal(-abs(f[4]))
        }
        // truncated rows of AR(kmax)
        f = _xtxd_fitk(Y, k, kmax + 2, kmax + 1)
        nT2 = f[3]
        R[k + 1, 3] = ln(f[1] / (2 * f[2])) + k * ln(nT2) / nT2
        // 2010 working paper, eqs. (26)-(28)
        if (wpok) {
            f = _xtxd_fitk(Y, k, 2 * kmax + 2, 2 * kmax + 1)
            R[k + 1, 4] = ln(f[1] / f[2]) + k * ln(f[3]) / f[3]
        }
    }
    // nT for the data-dependent level: (i,t) pairs of the AR(kmax) rows
    f = _xtxd_fitk(Y, 0, kmax + 2, kmax + 1)
    nT = f[3]
    alpha = exp(ln(0.25) * sqrt(nT) / 10)
    if (fixed) alpha = sl
    d = invnormal(1 - alpha / 2)
    cn = ("ic0", "ic1", "ic2", "wp")
    for (j = 1; j <= 4; j = j + 1) {
        col = R[., j]
        best = 0
        if (col[1] >= .) best = .
        for (k = 1; k <= kmax; k = k + 1) {
            if (col[k + 1] < .) {
                if (col[k + 1] < col[best + 1]) best = k
            }
        }
        st_numscalar("r(k_" + cn[j] + ")", best)
    }
    kh = 0
    for (k = kmax; k >= 1; k = k - 1) {
        if (R[k + 1, 5] < .) {
            if (abs(R[k + 1, 5]) >= d) {
                kh = k
                break
            }
        }
    }
    st_numscalar("r(k_gs)", kh)
    st_numscalar("r(alpha)", alpha)
    st_numscalar("r(d)", d)
    st_numscalar("r(nT)", nT)
    st_numscalar("r(N_g)", sum(rownonmissing(Y) :> 0))
    st_matrix("r(table)", R)
}

end
