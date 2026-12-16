*! lpdr 1.0.0  15dec2026
*! Semiparametric doubly robust local projections with NLO cross-fitting (Goncalves et al. 2026)
*! Author: Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map (Goncalves, Herrera, Kilian, Pesavento & Kelanemer Holban 2026, arXiv:2606.13519)
*   estimand       ARF_h(delta) = E[g_h(x_t+delta, z_{t-1}) - g_h(x_t, z_{t-1})]          Prop.4.1, eq.(3)
*   Riesz rep.     alpha_0(x,z) = (f(x-delta|z) - f(x|z)) / f(x|z)                         eq.(5)
*   DR moment      psi = g(x+d,z) - g(x,z) - theta + alpha(x,z)(y_{t+h} - g(x,z))          eq.(6), Prop.4.2
*   NLO cross-fit  K contiguous blocks; nuisances fit on blocks outside {l-1,l,l+1}        sec.5 steps 1-3
*   g learner      Hermite series in standardised (x, z), total degree by AIC <= maxdeg     sec.7
*   alpha learner  Lasso minimum distance (Chernozhukov, Newey & Singh 2022, App. A)       sec.7
*                  r_L = c1 Phi^-1(1-c2/(2p))/sqrt(n), (c1,c2,c3) = (1,.1,.1), D + .2 I
*   inference      HAC of the cross-fitted influence function, Bartlett, Andrews (1991)    Thm 5.1, sec.7
*   conditional    CAR_h(delta, w): the estimator applied within {t : S_{t-1} = w}          Prop.6.1, sec.6
*   comparators    linear LP; state-dependent LP with state x covariate interactions       sec.7.2

program define lpdr, eclass
    version 15.0
    syntax varlist(min=2 max=2 numeric ts) [if] [in] [, Horizon(integer 6)      ///
        DELta(real 1) Lags(integer 1) CONTrols(varlist numeric ts) Blocks(integer 10) ///
        MAXDeg(integer 2) RDEG(integer 2) STate(varname numeric) Level(cilevel) ///
        NOLP GRaph NAME(string) TItle(string) ]

    qui tsset
    local tvar "`r(timevar)'"
    if ("`r(panelvar)'" != "") {
        di as err "lpdr is a time-series command; the data are xtset as a panel"
        exit 459
    }
    gettoken y x : varlist
    local x = strtrim("`x'")
    if (`blocks' < 4) {
        di as err "blocks() must be at least 4 (NLO cross-fitting needs K >= 4)"
        exit 198
    }
    if (`maxdeg' < 1 | `maxdeg' > 3 | `rdeg' < 1 | `rdeg' > 3) {
        di as err "maxdeg() and rdeg() must be 1, 2 or 3"
        exit 198
    }
    if (`lags' < 0 | `horizon' < 0) {
        di as err "lags() and horizon() must be non-negative"
        exit 198
    }
    marksample touse
    if ("`state'" != "") {
        markout `touse' `state'
        qui count if `touse' & !inlist(`state', 0, 1)
        if (r(N) > 0) {
            di as err "state() must be a 0/1 variable dated t-1 (e.g. gen S = L.y > 0)"
            exit 198
        }
    }
    local zlist
    if (`lags' > 0) local zlist "L(1/`lags').`x' L(1/`lags').`y'"
    local zlist "`zlist' `controls'"
    qui count if `touse'
    local T = r(N)
    tempvar tt
    qui gen double `tt' = `tvar' if `touse'
    qui summ `tt'
    if (r(max) - r(min) + 1 != `T') {
        di as err "the estimation sample must be a contiguous block of periods (no gaps)"
        exit 459
    }
    local zv
    if (strtrim("`zlist'") != "") {
        fvrevar `zlist'
        local zv "`r(varlist)'"
    }
    local ns = 1
    if ("`state'" != "") local ns = 2
    local dolp = ("`nolp'" == "")
    local z = invnormal(1 - (1 - `level' / 100) / 2)

    tempname R0 R1
    local H1 = `horizon' + 1
    matrix `R1' = J(`H1', 13, .)
    matrix `R0' = J(`H1', 13, .)
    tempvar yh th
    qui gen double `yh' = .
    qui gen byte `th' = 0
    forvalues h = 0/`horizon' {
        qui replace `yh' = F`h'.`y'
        qui replace `th' = `touse'
        markout `th' `yh' `x' `zv'
        mata: _lpdr_horizon("`yh'", "`x'", "`zv'", "`state'", "`th'", `delta', ///
            `blocks', `maxdeg', `rdeg', `dolp', `level')
        foreach w in 1 0 {
            if (`ns' == 1 & `w' == 0) continue
            local Rw "`R`w''"
            matrix `Rw'[`h' + 1, 1] = `h'
            forvalues c = 2/13 {
                matrix `Rw'[`h' + 1, `c'] = __lpdr`w'[1, `c' - 1]
            }
        }
    }
    capture matrix drop __lpdr1
    capture matrix drop __lpdr0
    local cn "h b se lo hi b_lp se_lp lo_lp hi_lp N deg bw bw_lp"
    matrix colnames `R1' = `cn'
    matrix colnames `R0' = `cn'
    local rn
    forvalues h = 0/`horizon' {
        local rn `rn' `h'
    }
    matrix rownames `R1' = `rn'
    matrix rownames `R0' = `rn'

    tempname b V
    local K = `H1' * `ns'
    matrix `b' = J(1, `K', .)
    matrix `V' = J(`K', `K', 0)
    local cn
    forvalues h = 0/`horizon' {
        matrix `b'[1, `h' + 1] = `R1'[`h' + 1, 2]
        matrix `V'[`h' + 1, `h' + 1] = `R1'[`h' + 1, 3]^2
        if (`ns' == 2) local cn `cn' S1:h`h'
        else local cn `cn' h`h'
    }
    if (`ns' == 2) {
        forvalues h = 0/`horizon' {
            local k = `H1' + `h' + 1
            matrix `b'[1, `k'] = `R0'[`h' + 1, 2]
            matrix `V'[`k', `k'] = `R0'[`h' + 1, 3]^2
            local cn `cn' S0:h`h'
        }
    }
    matrix colnames `b' = `cn'
    matrix colnames `V' = `cn'
    matrix rownames `V' = `cn'
    ereturn post `b' `V', esample(`touse') obs(`T')
    ereturn local cmd "lpdr"
    ereturn local title "Doubly robust semiparametric LP, NLO cross-fitting"
    ereturn local response "`y'"
    ereturn local impulse "`x'"
    ereturn local controls "`zlist'"
    ereturn local state "`state'"
    ereturn scalar H = `horizon'
    ereturn scalar delta = `delta'
    ereturn scalar blocks = `blocks'
    ereturn scalar maxdeg = `maxdeg'
    ereturn scalar rdeg = `rdeg'
    ereturn scalar lags = `lags'
    ereturn scalar level = `level'
    ereturn scalar lp = `dolp'
    if (`ns' == 2) {
        ereturn matrix irf0 = `R0'
        ereturn matrix irf1 = `R1', copy
    }
    ereturn matrix irf = `R1'

    _lpdr_display

    if ("`graph'" != "") {
        lpfrontierplot, name(`name') title(`title')
    }
end

program define _lpdr_display
    local H = e(H)
    local lev = e(level)
    local ns = 1
    if ("`e(state)'" != "") local ns = 2
    di
    di as txt "{bf:Semiparametric local projection} (DR-NLO, Goncalves et al. 2026)" _col(66) "T = " as res %7.0f e(N)
    di as txt "Response: " as res "`e(response)'" as txt "   Shock: " as res "`e(impulse)'" ///
        as txt "   delta = " as res e(delta) _col(66) as txt "K = " as res e(blocks)
    di as txt "Controls z(t-1): `e(controls)'"
    di as txt "g: Hermite series, degree by AIC <= " as res e(maxdeg) ///
        as txt ";  alpha: Lasso-MD, degree " as res e(rdeg) as txt ";  HAC Bartlett/Andrews"
    forvalues k = 1/`ns' {
        tempname M
        if (`ns' == 1) matrix `M' = e(irf)
        else {
            local w = 2 - `k'
            matrix `M' = e(irf`w')
            di
            local sl "expansion / S(t-1) = 1"
            if (`w' == 0) local sl "recession / S(t-1) = 0"
            di as txt "{bf:State `e(state)' = `w'}  (`sl')"
        }
        local lpl "Linear LP"
        if (`ns' == 2) local lpl "SD-LP"
        di as txt "{hline 78}"
        di as txt "    h {c |}" _col(10) "DR-NLO" _col(20) "s.e." _col(27) "[`lev'% conf. int.]" ///
            _col(47) "{c |}" _col(50) "`lpl'" _col(61) "s.e." _col(69) "Obs" _col(74) "deg"
        di as txt "{hline 6}{c +}{hline 40}{c +}{hline 30}"
        forvalues i = 1/`=`H'+1' {
            local bb = `M'[`i', 2]
            local ss = `M'[`i', 3]
            local p = 2 * normal(-abs(`bb' / `ss'))
            local st "   "
            if (`p' < .10) local st "*  "
            if (`p' < .05) local st "** "
            if (`p' < .01) local st "***"
            di as txt %5.0f `M'[`i', 1] " {c |}" as res %9.4f `bb' as txt "`st'" ///
                as res %8.4f `ss' "  " %8.4f `M'[`i', 4] " " %8.4f `M'[`i', 5] ///
                as txt " {c |}" as res %9.4f `M'[`i', 6] "  " %8.4f `M'[`i', 7] ///
                %7.0f `M'[`i', 10] "  " %4.2f `M'[`i', 11]
        }
        di as txt "{hline 78}"
    }
    di as txt "*** p<0.01, ** p<0.05, * p<0.10 (DR-NLO, normal approximation)."
    di as txt "IRF = average response to a shock of size delta (Definition 1). deg = mean"
    di as txt "AIC-selected degree of g over the K folds. LP: OLS, HAC Bartlett/Andrews."
end

mata:

// probabilists' Hermite polynomial He_n(u), n = 0..3
real colvector _lpdr_he(real colvector u, real scalar n)
{
    if (n == 0) return(J(rows(u), 1, 1))
    if (n == 1) return(u)
    if (n == 2) return(u:^2 :- 1)
    return(u:^3 - 3 * u)
}

// exponent table of all monomials of total degree <= d in m variables (degree-ordered)
real matrix _lpdr_hexp(real scalar m, real scalar d)
{
    real matrix E
    real rowvector e
    real scalar k, i, tot, done, deg
    E = J(0, m, .)
    for (deg = 0; deg <= d; deg = deg + 1) {
        e = J(1, m, 0)
        done = 0
        while (!done) {
            tot = sum(e)
            if (tot == deg) E = E \ e
            // next tuple in {0..deg}^m (odometer)
            i = m
            k = 1
            while (k) {
                e[i] = e[i] + 1
                if (e[i] > deg) {
                    e[i] = 0
                    i = i - 1
                    if (i < 1) {
                        done = 1
                        k = 0
                    }
                }
                else k = 0
            }
        }
    }
    return(E)
}

real matrix _lpdr_dict(real matrix U, real matrix E)
{
    real matrix B
    real scalar j, k
    B = J(rows(U), rows(E), 1)
    for (j = 1; j <= rows(E); j = j + 1) {
        for (k = 1; k <= cols(E); k = k + 1) {
            if (E[j, k] > 0) B[., j] = B[., j] :* _lpdr_he(U[., k], E[j, k])
        }
    }
    return(B)
}

// Lasso minimum-distance Riesz representer (Chernozhukov, Newey & Singh 2022, App. A)
real colvector _lpdr_lassomd(real matrix B, real matrix Bs)
{
    real matrix G, Mm
    real colvector M, rho, rho0, D, pen, r
    real scalar n, p, rL, it, sw, j, pj, zj, del, mx
    n = rows(B)
    p = cols(B)
    G = quadcross(B, B) / n
    Mm = Bs - B
    M = quadcolsum(Mm)' / n
    rL = invnormal(1 - .1 / (2 * p)) / sqrt(n)
    rho = J(p, 1, 0)
    for (it = 1; it <= 10; it = it + 1) {
        rho0 = rho
        r = B * rho
        D = sqrt(quadcolsum((B :* r - Mm):^2)' / n) :+ .2
        pen = rL * D
        // intercept loading scaled by c3 = .1 (CNS 2022, App. A.1, step 3b)
        pen[1] = .1 * pen[1]
        for (sw = 1; sw <= 1000; sw = sw + 1) {
            mx = 0
            for (j = 1; j <= p; j = j + 1) {
                zj = G[j, j]
                if (zj <= 0) continue
                pj = M[j] - (G[j, .] * rho - zj * rho[j])
                del = rho[j]
                if (pj < -pen[j]) rho[j] = (pj + pen[j]) / zj
                else if (pj > pen[j]) rho[j] = (pj - pen[j]) / zj
                else rho[j] = 0
                del = abs(rho[j] - del)
                if (del > mx) mx = del
            }
            if (mx < 1e-10) break
        }
        if (max(abs(rho - rho0)) < 1e-8) break
    }
    return(rho)
}

// Andrews (1991) AR(1) plug-in Bartlett bandwidth for a scalar series
real scalar _lpdr_andrews(real colvector s)
{
    real colvector u
    real scalar n, rho, a1
    u = s :- mean(s)
    n = rows(u)
    rho = quadcross(u[2::n], u[1::(n - 1)]) / quadcross(u[1::(n - 1)], u[1::(n - 1)])
    if (rho > .97) rho = .97
    if (rho < -.97) rho = -.97
    a1 = 4 * rho^2 / ((1 - rho)^2 * (1 + rho)^2)
    return(1.1447 * (a1 * n)^(1 / 3))
}

// Bartlett long-run variance with weights 1 - j/bw, j < bw
real scalar _lpdr_lrv(real colvector s, real scalar bw)
{
    real colvector u
    real scalar n, v, j, w
    u = s :- mean(s)
    n = rows(u)
    v = quadcross(u, u) / n
    for (j = 1; j < n; j = j + 1) {
        w = 1 - j / bw
        if (w <= 0) break
        v = v + 2 * w * quadcross(u[(j + 1)::n], u[1::(n - j)]) / n
    }
    return(v)
}

// DR-NLO on one (sub)sample in time order. out: theta, se, n, mean degree, bandwidth
real rowvector _lpdr_dr(real colvector Y, real colvector X, real matrix Z, real scalar delta,
    real scalar K, real scalar maxdeg, real scalar rdeg)
{
    real scalar n, m, L, l, i, d, best, aic, bdeg, nt, ssr, theta, bw, se, degsum
    real colvector blk, tr, ev, ghat, gshift, ahat, psi, cg, rho, mu, sd, e
    real matrix W, U, Us, Ed, Bd, Bds, Er, Br, Brs, Bt
    n = rows(Y)
    W = X, Z
    m = cols(W)
    L = floor(n / K)
    blk = J(n, 1, K)
    for (i = 1; i <= n; i = i + 1) {
        l = ceil(i / L)
        if (l < K) blk[i] = l
    }
    ghat = J(n, 1, .)
    gshift = J(n, 1, .)
    ahat = J(n, 1, .)
    degsum = 0
    Er = _lpdr_hexp(m, rdeg)
    for (l = 1; l <= K; l = l + 1) {
        ev = selectindex(blk :== l)
        tr = selectindex(abs(blk :- l) :> 1)
        nt = rows(tr)
        mu = mean(W[tr, .])
        sd = sqrt(diagonal(variance(W[tr, .])))'
        sd = sd + (sd :== 0)
        U = (W :- mu) :/ sd
        Us = U
        Us[., 1] = (W[., 1] :+ delta :- mu[1]) / sd[1]
        // g: Hermite series, total degree selected by AIC on the training blocks
        best = .
        bdeg = 1
        for (d = 1; d <= maxdeg; d = d + 1) {
            Bt = _lpdr_dict(U[tr, .], _lpdr_hexp(m, d))
            cg = invsym(quadcross(Bt, Bt)) * quadcross(Bt, Y[tr])
            e = Y[tr] - Bt * cg
            ssr = quadcross(e, e)
            aic = nt * ln(ssr / nt) + 2 * cols(Bt)
            if (aic < best) {
                best = aic
                bdeg = d
            }
        }
        degsum = degsum + bdeg * rows(ev)
        Ed = _lpdr_hexp(m, bdeg)
        Bt = _lpdr_dict(U[tr, .], Ed)
        cg = invsym(quadcross(Bt, Bt)) * quadcross(Bt, Y[tr])
        Bd = _lpdr_dict(U[ev, .], Ed)
        Bds = _lpdr_dict(Us[ev, .], Ed)
        ghat[ev] = Bd * cg
        gshift[ev] = Bds * cg
        // alpha: Lasso minimum distance on the degree-rdeg dictionary
        rho = _lpdr_lassomd(_lpdr_dict(U[tr, .], Er), _lpdr_dict(Us[tr, .], Er))
        ahat[ev] = _lpdr_dict(U[ev, .], Er) * rho
    }
    psi = gshift - ghat + ahat :* (Y - ghat)
    theta = mean(psi)
    psi = psi :- theta
    bw = _lpdr_andrews(psi)
    se = sqrt(_lpdr_lrv(psi, bw) / n)
    return((theta, se, n, degsum / n, bw))
}

// linear LP: OLS of Y on (1, X, Z); returns delta*b_x, se (HAC Bartlett/Andrews), bw
real rowvector _lpdr_lp(real colvector Y, real colvector X, real matrix Z, real scalar delta,
    real colvector S, real scalar w)
{
    real matrix C, Xf
    real colvector xr, e, b, sc, Sx
    real scalar n, bx, bw, se, pos
    n = rows(Y)
    if (rows(S) == 0) {
        C = J(n, 1, 1), Z
        Sx = X
    }
    else {
        // SD-LP: state x covariate interactions, one regression on the full sample
        Sx = X :* (S :== w)
        C = (S :== w), (S :== w) :* Z, (S :!= w), (S :!= w) :* X, (S :!= w) :* Z
    }
    xr = Sx - C * (invsym(quadcross(C, C)) * quadcross(C, Sx))
    Xf = Sx, C
    b = invsym(quadcross(Xf, Xf)) * quadcross(Xf, Y)
    e = Y - Xf * b
    bx = b[1]
    sc = xr :* e
    bw = _lpdr_andrews(sc)
    se = sqrt(n * _lpdr_lrv(sc, bw)) / quadcross(xr, xr)
    return((delta * bx, delta * se, bw))
}

void _lpdr_horizon(string scalar yv, string scalar xv, string scalar zv, string scalar sv,
    string scalar tous, real scalar delta, real scalar K, real scalar maxdeg, real scalar rdeg,
    real scalar dolp, real scalar lev)
{
    real colvector Y, X, S, sel
    real matrix Z
    real rowvector r, q
    real scalar z, w, nw
    Y = st_data(., yv, tous)
    X = st_data(., xv, tous)
    Z = J(rows(Y), 0, .)
    if (zv != "") Z = st_data(., zv, tous)
    S = J(0, 1, .)
    if (sv != "") S = st_data(., sv, tous)
    z = invnormal(1 - (1 - lev / 100) / 2)
    nw = 1
    if (sv != "") nw = 2
    for (w = 1; w >= 2 - nw; w = w - 1) {
        sel = (1::rows(Y))
        if (sv != "") sel = selectindex(S :== w)
        r = _lpdr_dr(Y[sel], X[sel], Z[sel, .], delta, K, maxdeg, rdeg)
        q = (., ., .)
        if (dolp) q = _lpdr_lp(Y, X, Z, delta, S, w)
        st_matrix("__lpdr" + strofreal(w), (r[1], r[2], r[1] - z * r[2], r[1] + z * r[2],
            q[1], q[2], q[1] - z * q[2], q[1] + z * q[2], r[3], r[4], r[5], q[3]))
    }
}
end
