*! lpgmm 1.0.0  15dec2026
*! Overidentified GMM local projections (Guo, Wang & Xu 2026)
*! Author: Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map (Guo, Wang & Xu 2026, arXiv:2610.13269)
*   LP regression           y_{1,t+h} = beta_h' y_t + eta' (y_{t-1},...,y_{t-p+1}) + e   eq.(2)
*   instruments             Y_{t,q} = (y_t, ..., y_{t-q+1}),  q >= p >= d              sec.2.2
*   first-step residual     OLS LALP residual (p = d+1)                                   sec.2.2
*   HAC score variance      Omega = sum_l k(l/b) Gamma(l), Bartlett kernel                sec.2.2
*   bandwidth               Newey-West (1994) automatic, floored at h (paper: "automatic") sec.2.2
*   estimator               optimal-IV form after FWL partialling of w_{t,p}             Prop.1, sec.2.3
*   variance                V = (S Omega^-1 S')^-1                                         eq.(4)-(5)
*   bootstrap               recursive wild VAR(p) bootstrap, percentile-t                 App. G
*   defaults                p = d+1, q = d+2  (GMM-LALP, one overidentifying lag block)  sec.2.3

program define lpgmm, eclass
    version 15.0
    syntax varlist(numeric ts min=1) [if] [in], Response(varname numeric) ///
        Impulse(varname numeric) [ Horizon(integer 12) Lags(integer -1)        ///
        MAXLags(integer 12) P(integer -1) Q(integer -1) BWidth(real -1)        ///
        Reps(integer 0) Seed(integer -1) Level(cilevel) NODEMEAN               ///
        BWRule(string) GRaph NAME(string) TItle(string) ]

    if ("`bwrule'" == "") local bwrule "nw"
    if (!inlist("`bwrule'", "nw", "andrews")) {
        di as err "bwrule() must be nw or andrews"
        exit 198
    }
    if (`bwidth' <= 0 & "`bwrule'" == "andrews") local bwidth = -2

    * ---- data checks -----------------------------------------------------
    qui tsset
    local tvar "`r(timevar)'"
    if ("`r(panelvar)'" != "") {
        di as err "lpgmm is a time-series command; the data are xtset as a panel"
        exit 459
    }
    marksample touse
    local sys `varlist'
    local inr : list response in sys
    local ini : list impulse in sys
    if (!`inr') {
        di as err "response() must be one of the system variables"
        exit 198
    }
    if (!`ini') {
        di as err "impulse() must be one of the system variables"
        exit 198
    }
    local K : word count `sys'
    local r = 0
    local s = 0
    forvalues j = 1/`K' {
        local v : word `j' of `sys'
        if ("`v'" == "`response'") local r = `j'
        if ("`v'" == "`impulse'")  local s = `j'
    }
    qui count if `touse'
    local T = r(N)
    tempvar tt
    qui gen double `tt' = `tvar' if `touse'
    qui summ `tt'
    if (r(max) - r(min) + 1 != `T') {
        di as err "the estimation sample must be a contiguous block of periods (no gaps)"
        exit 459
    }
    if (`horizon' < 1) {
        di as err "horizon() must be >= 1"
        exit 198
    }

    * ---- lag order --------------------------------------------------------
    local aic = 0
    if (`lags' < 0) {
        local aic = 1
        mata: st_local("lags", strofreal(_lpgmm_aic(st_data(., "`sys'", "`touse'"), `maxlags')))
    }
    local d = `lags'
    if (`d' < 1) local d = 1
    if (`p' < 0) local p = `d' + 1
    if (`q' < 0) local q = `p' + 1
    if (`p' < `d' | `q' < `p') {
        di as err "lag orders must satisfy q >= p >= d"
        exit 198
    }
    if (`p' < 2) {
        di as txt "(note: p < 2 -- the persistence-robust theory of Guo, Wang & Xu needs p >= 2)"
    }
    local demean = ("`nodemean'" == "")
    if (`seed' >= 0) set seed `seed'
    local nmin = `T' - `horizon' - max(`q', `d' + 1) + 1
    if (`nmin' < 3 * (`K' * `q') + 10) {
        di as err "too few observations for horizon `horizon' with q = `q' lags"
        exit 2001
    }

    * ---- estimation in Mata ------------------------------------------------
    tempname IRF
    mata: _lpgmm_main("`sys'", "`touse'", `r', `s', `horizon', `d', `p', `q', ///
        `bwidth', `reps', `level', `demean', "`IRF'")

    * ---- post ----------------------------------------------------------------
    tempname b V
    matrix `b' = `IRF'[1..., 2]'
    matrix `V' = J(`horizon', `horizon', 0)
    forvalues h = 1/`horizon' {
        matrix `V'[`h', `h'] = `IRF'[`h', 3]^2
    }
    local cn
    forvalues h = 1/`horizon' {
        local cn `cn' h`h'
    }
    matrix colnames `b' = `cn'
    matrix colnames `V' = `cn'
    matrix rownames `V' = `cn'
    ereturn post `b' `V', esample(`touse') obs(`T')
    ereturn local cmd "lpgmm"
    ereturn local title "GMM local projection (Guo, Wang & Xu 2026)"
    ereturn local response "`response'"
    ereturn local impulse "`impulse'"
    ereturn local sysvars "`sys'"
    ereturn local kernel "Bartlett"
    local bwr "`bwrule'"
    if (`bwidth' > 0) local bwr "fixed"
    ereturn local bwrule "`bwr'"
    ereturn scalar H = `horizon'
    ereturn scalar d = `d'
    ereturn scalar p = `p'
    ereturn scalar q = `q'
    ereturn scalar K = `K'
    ereturn scalar reps = `reps'
    ereturn scalar level = `level'
    ereturn scalar lagaic = `aic'
    ereturn matrix irf = `IRF'

    _lpgmm_display

    if ("`graph'" != "") {
        lpfrontierplot, name(`name') title(`title')
    }
end

program define _lpgmm_display
    tempname M
    matrix `M' = e(irf)
    local H = e(H)
    local lev = e(level)
    local reps = e(reps)
    di
    di as txt "{bf:GMM local projection} (Guo, Wang & Xu 2026)" _col(56) "T = " as res %8.0f e(N)
    di as txt "Response: " as res "`e(response)'" as txt "   Impulse: " as res "`e(impulse)'" ///
        _col(56) as txt "d = " as res e(d) as txt "  p = " as res e(p) as txt "  q = " as res e(q)
    if (e(lagaic)) di as txt "(VAR order d selected by AIC)"
    local cil "`lev'% CI (normal)"
    if (`reps' > 0) local cil "`lev'% CI (boot pct-t)"
    di as txt "{hline 79}"
    di as txt "     h {c |}" _col(12) "GMM(p,q)" _col(27) "s.e." _col(34) "`cil'" ///
        _col(53) "{c |}" _col(58) "LALP" _col(68) "s.e." _col(74) "ratio"
    di as txt "{hline 7}{c +}{hline 44}{c +}{hline 26}"
    forvalues h = 1/`H' {
        local bg = `M'[`h', 2]
        local sg = `M'[`h', 3]
        local bo = `M'[`h', 8]
        local so = `M'[`h', 9]
        if (`reps' > 0) {
            local lo = `M'[`h', 6]
            local hi = `M'[`h', 7]
            local lo2 = `M'[`h', 12]
            local hi2 = `M'[`h', 13]
        }
        else {
            local lo = `M'[`h', 4]
            local hi = `M'[`h', 5]
            local lo2 = `M'[`h', 10]
            local hi2 = `M'[`h', 11]
        }
        local z = abs(`bg' / `sg')
        local pv = 2 * normal(-`z')
        local st ""
        if (`pv' < 0.10) local st "*"
        if (`pv' < 0.05) local st "**"
        if (`pv' < 0.01) local st "***"
        local rat = (`hi2' - `lo2') / (`hi' - `lo')
        di as txt %6.0f `h' " {c |}" as res %10.4f `bg' as txt "`st'" _col(23) as res %8.4f `sg' ///
            _col(33) "[" %8.4f `lo' "," %8.4f `hi' "]" _col(53) as txt "{c |}" ///
            as res %9.4f `bo' _col(64) %8.4f `so' _col(74) %5.3f `rat'
    }
    di as txt "{hline 79}"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10 (normal approximation, GMM column)."
    local bwl "Newey-West (1994) automatic bandwidth, floor h"
    if ("`e(bwrule)'" == "andrews") local bwl "Andrews (1991) AR(1) plug-in bandwidth"
    if ("`e(bwrule)'" == "fixed")   local bwl "fixed bandwidth"
    di as txt "GMM: optimal IV, lags p..q-1 as excluded instruments; Bartlett HAC,"
    di as txt "     `bwl' (e(irf) column bwidth)."
    di as txt "LALP: OLS with p = d+1 lags (Montiel Olea & Plagborg-Moller 2021), EHW s.e."
    di as txt "ratio: LALP CI length / GMM CI length (> 1: GMM interval is shorter)."
end

mata:

// ---------------------------------------------------------------- helpers
real matrix _lpgmm_lagblock(real matrix Y, real colvector idx, real scalar j1, real scalar j2)
{
    // columns (y_{t-j1}, ..., y_{t-j2}) for rows idx; empty if j2 < j1
    real matrix X
    real scalar j
    if (j2 < j1) return(J(rows(idx), 0, .))
    X = Y[idx :- j1, .]
    for (j = j1 + 1; j <= j2; j = j + 1) {
        X = X, Y[idx :- j, .]
    }
    return(X)
}

real matrix _lpgmm_resid(real matrix A, real matrix W)
{
    if (cols(W) == 0) return(A)
    return(A - W * (invsym(quadcross(W, W)) * quadcross(W, A)))
}

real scalar _lpgmm_andrews(real matrix S)
{
    // Andrews (1991) AR(1) plug-in bandwidth for the Bartlett kernel
    real scalar n, a, num, den, rho, s2, al
    real colvector x, x0, x1, u
    n = rows(S)
    num = 0
    den = 0
    for (a = 1; a <= cols(S); a = a + 1) {
        x = S[., a]
        x1 = x[2::n]
        x0 = x[1::(n - 1)]
        rho = quadcross(x0, x1) / quadcross(x0, x0)
        if (rho > 0.97) rho = 0.97
        if (rho < -0.97) rho = -0.97
        u = x1 - rho * x0
        s2 = quadcross(u, u) / (n - 1)
        num = num + 4 * rho * rho * s2 * s2 / ((1 - rho)^6 * (1 + rho)^2)
        den = den + s2 * s2 / (1 - rho)^4
    }
    if (den <= 0) return(1)
    al = num / den
    return(1.1447 * (al * n)^(1 / 3))
}

real scalar _lpgmm_nw94(real matrix S, real scalar h)
{
    // Newey-West (1994) automatic Bartlett bandwidth, applied moment by moment
    // (each column standardised), aggregated as sum s1^2 / sum s0^2; floor h.
    real scalar n, m, a, j, s0, s1, num, den, rj, g, bw
    real colvector x
    n = rows(S)
    m = floor(4 * (n / 100)^(2 / 9))
    if (m < h) m = h
    if (m > n - 2) m = n - 2
    num = 0
    den = 0
    for (a = 1; a <= cols(S); a = a + 1) {
        x = S[., a]
        s0 = 1
        s1 = 0
        for (j = 1; j <= m; j = j + 1) {
            rj = quadcross(x[(j + 1)::n], x[1::(n - j)]) / quadcross(x, x)
            s0 = s0 + 2 * rj
            s1 = s1 + 2 * j * rj
        }
        num = num + s1 * s1
        den = den + s0 * s0
    }
    if (den <= 0) return(h)
    g = 1.1447 * (num / den)^(1 / 3)
    bw = g * n^(1 / 3)
    if (bw < h) bw = h
    if (bw > n / 2) bw = n / 2
    return(bw)
}

real matrix _lpgmm_hac(real matrix S, real scalar bw)
{
    // raw (unscaled) Bartlett HAC: sum_l k(l/bw) sum_t s_t s_{t-l}'
    real matrix O, G
    real scalar n, l, w
    n = rows(S)
    O = quadcross(S, S)
    for (l = 1; l < bw; l = l + 1) {
        if (l >= n) break
        w = 1 - l / bw
        G = quadcross(S[(l + 1)::n, .], S[1::(n - l), .])
        O = O + w * (G + G')
    }
    return(O)
}

real scalar _lpgmm_aic(real matrix Y, real scalar pmax)
{
    real scalar T, K, pp, best, bic, i0, n
    real matrix X, B, U, Sg
    real colvector idx
    T = rows(Y)
    K = cols(Y)
    best = .
    pp = 1
    i0 = pmax + 1
    idx = (i0::T)
    n = rows(idx)
    for (i = 1; i <= pmax; i = i + 1) {
        X = J(n, 1, 1), _lpgmm_lagblock(Y, idx, 1, i)
        B = invsym(quadcross(X, X)) * quadcross(X, Y[idx, .])
        U = Y[idx, .] - X * B
        Sg = quadcross(U, U) / n
        bic = ln(det(Sg)) + 2 * i * K * K / n
        if (bic < best) {
            best = bic
            pp = i
        }
    }
    return(pp)
}

// ---------------------------------------------------------------- one horizon
// returns (via pointers) GMM beta (K), V (KxK), OLS-LALP beta, V, bandwidth
void _lpgmm_one(real matrix Y, real scalar r, real scalar h, real scalar d,
    real scalar p, real scalar q, real scalar bwin, real scalar bwout,
    real colvector bg, real matrix Vg, real colvector bo, real matrix Vo)
{
    real scalar T, K, t0, p1
    real colvector idx, yl, e1, eo
    real matrix yt, W, Zx, Z, yp, zp, X1, Xp, Sg, Om, iOm, A, s, ypy
    T = rows(Y)
    K = cols(Y)
    p1 = d + 1
    t0 = max((q, p1, p))
    idx = (t0::(T - h))
    yl = Y[idx :+ h, r]
    yt = Y[idx, .]
    W  = _lpgmm_lagblock(Y, idx, 1, p - 1)
    Zx = _lpgmm_lagblock(Y, idx, p, q - 1)
    yp = _lpgmm_resid(yt, W)
    zp = yp
    if (cols(Zx) > 0) zp = yp, _lpgmm_resid(Zx, W)
    // first-step residual: OLS LALP with d+1 lags (paper sec. 2.2)
    X1 = _lpgmm_lagblock(Y, idx, 0, p1 - 1)
    e1 = yl - X1 * (invsym(quadcross(X1, X1)) * quadcross(X1, yl))
    s = zp :* e1
    if (bwin > 0) bwout = bwin
    else if (bwin == -2) bwout = _lpgmm_andrews(s)
    else bwout = _lpgmm_nw94(s, h)
    Om = _lpgmm_hac(s, bwout)
    iOm = invsym(Om)
    Sg = quadcross(yp, zp)
    A = Sg * iOm * Sg'
    Vg = invsym(A)
    bg = Vg * (Sg * iOm * quadcross(zp, yl))
    // OLS LALP with p regressors (exactly identified, EHW variance)
    ypy = invsym(quadcross(yp, yp))
    bo = ypy * quadcross(yp, yl)
    Xp = _lpgmm_lagblock(Y, idx, 0, p - 1)
    eo = yl - Xp * (invsym(quadcross(Xp, Xp)) * quadcross(Xp, yl))
    Vo = ypy * quadcross(yp :* eo, yp :* eo) * ypy
}

// ---------------------------------------------------------------- VAR(p)
void _lpgmm_var(real matrix Y, real scalar p, real colvector c, real matrix B, real matrix U)
{
    real colvector idx
    real matrix X, BB
    idx = ((p + 1)::rows(Y))
    X = J(rows(idx), 1, 1), _lpgmm_lagblock(Y, idx, 1, p)
    BB = invsym(quadcross(X, X)) * quadcross(X, Y[idx, .])
    c = BB[1, .]'
    B = BB[2::rows(BB), .]
    U = Y[idx, .] - X * BB
}

real colvector _lpgmm_varirf(real matrix B, real scalar K, real scalar p, real scalar r, real scalar h)
{
    // row r of Psi_h = J A^h J'  (as a K-column)
    real matrix A, Ah
    real scalar j
    A = J(K * p, K * p, 0)
    A[1::K, .] = B'
    if (p > 1) A[(K + 1)::(K * p), 1::(K * (p - 1))] = I(K * (p - 1))
    Ah = I(K * p)
    for (j = 1; j <= h; j = j + 1) {
        Ah = Ah * A
    }
    return(Ah[r, 1::K]')
}

// ---------------------------------------------------------------- driver
void _lpgmm_main(string scalar vars, string scalar tous, real scalar r, real scalar s,
    real scalar H, real scalar d, real scalar p, real scalar q, real scalar bwin,
    real scalar reps, real scalar lev, real scalar demean, string scalar outname)
{
    real matrix Y, Yb, M, Vg, Vo, B, U, Ub, Tg, To
    real colvector bg, bo, bw, c, bvar, xi
    real scalar T, K, h, b, zc, t, j, bws, a2
    Y = st_data(., vars, tous)
    T = rows(Y)
    K = cols(Y)
    if (demean) Y = Y :- mean(Y)
    zc = invnormal(1 - (1 - lev / 100) / 2)
    M = J(H, 15, .)
    bw = J(H, 1, .)
    for (h = 1; h <= H; h = h + 1) {
        bws = .
        _lpgmm_one(Y, r, h, d, p, q, bwin, bws, bg, Vg, bo, Vo)
        bw[h] = bws
        M[h, 1] = h
        M[h, 2] = bg[s]
        M[h, 3] = sqrt(Vg[s, s])
        M[h, 4] = bg[s] - zc * M[h, 3]
        M[h, 5] = bg[s] + zc * M[h, 3]
        M[h, 8] = bo[s]
        M[h, 9] = sqrt(Vo[s, s])
        M[h, 10] = bo[s] - zc * M[h, 9]
        M[h, 11] = bo[s] + zc * M[h, 9]
        M[h, 15] = bws
    }
    if (reps > 0) {
        // Appendix G: recursive wild bootstrap around a VAR(p), percentile-t
        _lpgmm_var(Y, p, c, B, U)
        Tg = J(reps, H, .)
        To = J(reps, H, .)
        for (b = 1; b <= reps; b = b + 1) {
            xi = rnormal(rows(U), 1, 0, 1)
            Ub = U :* xi
            Yb = Y
            for (t = p + 1; t <= T; t = t + 1) {
                Yb[t, .] = c'
                for (j = 1; j <= p; j = j + 1) {
                    Yb[t, .] = Yb[t, .] + Yb[t - j, .] * B[((j - 1) * K + 1)::(j * K), .]
                }
                Yb[t, .] = Yb[t, .] + Ub[t - p, .]
            }
            if (demean) Yb = Yb :- mean(Yb)
            for (h = 1; h <= H; h = h + 1) {
                bvar = _lpgmm_varirf(B, K, p, r, h)
                bws = .
                _lpgmm_one(Yb, r, h, d, p, q, bw[h], bws, bg, Vg, bo, Vo)
                Tg[b, h] = (bg[s] - bvar[s]) / sqrt(Vg[s, s])
                To[b, h] = (bo[s] - bvar[s]) / sqrt(Vo[s, s])
            }
        }
        a2 = (1 - lev / 100) / 2
        for (h = 1; h <= H; h = h + 1) {
            M[h, 6] = M[h, 2] - M[h, 3] * _lpgmm_quant(Tg[., h], 1 - a2)
            M[h, 7] = M[h, 2] - M[h, 3] * _lpgmm_quant(Tg[., h], a2)
            M[h, 12] = M[h, 8] - M[h, 9] * _lpgmm_quant(To[., h], 1 - a2)
            M[h, 13] = M[h, 8] - M[h, 9] * _lpgmm_quant(To[., h], a2)
        }
    }
    for (h = 1; h <= H; h = h + 1) {
        if (reps > 0) M[h, 14] = (M[h, 13] - M[h, 12]) / (M[h, 7] - M[h, 6])
        else M[h, 14] = (M[h, 11] - M[h, 10]) / (M[h, 5] - M[h, 4])
    }
    st_matrix(outname, M)
    st_matrixcolstripe(outname, (J(15, 1, ""), ("h" \ "b_gmm" \ "se_gmm" \ "lo_gmm" \ "hi_gmm" \
        "blo_gmm" \ "bhi_gmm" \ "b_lalp" \ "se_lalp" \ "lo_lalp" \ "hi_lalp" \ "blo_lalp" \
        "bhi_lalp" \ "ciratio" \ "bwidth")))
}

real scalar _lpgmm_quant(real colvector x, real scalar a)
{
    real colvector y
    real scalar n, k
    y = sort(select(x, x :< .), 1)
    n = rows(y)
    if (n == 0) return(.)
    k = ceil(a * n)
    if (k < 1) k = 1
    if (k > n) k = n
    return(y[k])
}
end
