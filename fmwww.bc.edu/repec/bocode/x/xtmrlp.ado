*! xtmrlp 1.0.0  15dec2026
*! Moment-restored panel local projections with missing data (Tao 2026)
*! Author: Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map (Tao 2026, "Panel Local Projections with Missing Data", arXiv:2611.10372)
*   projection     y(i,t+h) = a_ih + x(it)'b_h + u                                         eq.(1), (4)-(5)
*   factor model   Z = eta 1' + Lambda F',  F'1 = 0, F'F/T = I_r                              eq.(2)-(3)
*   step 1         observed-entry least squares (10) by alternating least squares:
*                  init F = sqrt(T) x leading right singular vectors of Z_A M_1;
*                  row step (eta_j, lambda_j) on observed dates; date step f_t on observed rows;
*                  factor mean moved into eta, factors renormalised, loadings rescaled      sec.3.1 step 1
*   step 2         Z_check = R o Z + (1-R) o C_hat ;  Gamma_ik from observed residual pairs   eq.(11)
*                  mu_k = F_k(Z_check) + N^-1 sum_i (1 - p_ik) Gamma_ik ;  b = Q^-1 q          eq.(12)
*   step 3 (a_k)   demeaning correction a_k = N^-1 sum_i E[ebar1_i ebar2_i | C,R], from the
*                  within-unit residual autocovariances, lags |l| <= L_T, counts >= k_T      eq.(7), (13)-(14)
*   step 3 (b_k)   factor-fitting curvature term: NOT implemented (needs Online Appendix A.1,
*                  A.4, A.7); identically zero in a balanced panel                           Remark 2
*   std. errors    unit-clustered score of the restored normal equations (provisional; the
*                  localized multiplier bootstrap of sec.3.4 needs Online Appendix B)
*   fixed effects  a_ih = cbar_y,i - cbar_x,i' b                                             sec.3.1

program define xtmrlp, eclass
    version 15.0
    syntax varlist(min=2 numeric) [if] [in], AUX(varlist numeric) [ Horizon(numlist >=0 integer) ///
        Lags(integer 1) YLags(integer 0) Rank(integer 1) NOBC LT(integer -1) KT(real -1)  ///
        MAXiter(integer 2000) TOLerance(real 1e-10) Level(cilevel) GRaph NAME(string) TItle(string) ]

    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "xtmrlp needs xtset panel data (panel and time variables)"
        exit 459
    }
    gettoken y xs : varlist
    local xs = strtrim("`xs'")
    if ("`horizon'" == "") local horizon "0 1 2 3 4"
    if (`lags' < 0 | `ylags' < 0 | `rank' < 1) {
        di as err "lags() and ylags() must be >= 0 and rank() >= 1"
        exit 198
    }
    local both : list xs & aux
    if ("`both'" != "" | `: list y in aux') {
        di as err "auxiliary series must differ from the projection variables"
        exit 198
    }
    // missing values are the point of the method: the sample keeps rows with missing y/x
    marksample touse, novarlist
    markout `touse' `ivar' `tvar'
    foreach a of local aux {
        qui count if `touse' & missing(`a')
        if (r(N) > 0) {
            di as err "auxiliary series `a' has missing values; aux() series must be complete (Assumption 1(ii))"
            exit 459
        }
    }
    local bc = ("`nobc'" == "")
    local allv "`y' `xs' `aux'"
    local qt : word count `y' `xs'
    local hl
    foreach h of local horizon {
        local hl `hl' `h'
    }
    tempname RES
    mata: _xtmrlp_main("`allv'", `qt', "`ivar'", "`tvar'", "`touse'", "`hl'", `lags', `ylags', ///
        `rank', `bc', `lt', `kt', `maxiter', `tolerance', `level', "`RES'")

    // posting: b and V of the impulse (first regressor, offset 0) across horizons
    local nh : word count `hl'
    tempname b V M
    matrix `M' = `RES'
    matrix `b' = J(1, `nh', .)
    matrix `V' = J(`nh', `nh', 0)
    local cn
    forvalues k = 1/`nh' {
        local h : word `k' of `hl'
        matrix `b'[1, `k'] = `M'[`k', 2]
        matrix `V'[`k', `k'] = `M'[`k', 3]^2
        local cn `cn' h`h'
    }
    matrix colnames `b' = `cn'
    matrix colnames `V' = `cn'
    matrix rownames `V' = `cn'
    local xn1 : word 1 of `xs'
    ereturn post `b' `V', esample(`touse')
    ereturn local cmd "xtmrlp"
    ereturn local title "Moment-restored panel local projection (MRLP-BC)"
    ereturn local response "`y'"
    ereturn local impulse "`xn1'"
    ereturn local regressors "`xs'"
    ereturn local aux "`aux'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local horizons "`hl'"
    ereturn local terms "`_xtmrlp_terms'"
    ereturn local correction = cond(`bc', "a_k (demeaning)", "none")
    ereturn local vce "cluster `ivar' (provisional)"
    ereturn scalar N_g = `_xtmrlp_N'
    ereturn scalar T = `_xtmrlp_T'
    ereturn scalar rank = `rank'
    ereturn scalar lags = `lags'
    ereturn scalar ylags = `ylags'
    ereturn scalar bc = `bc'
    ereturn scalar L_T = `_xtmrlp_LT'
    ereturn scalar k_T = `_xtmrlp_kT'
    ereturn scalar als_iter = `_xtmrlp_iter'
    ereturn scalar als_obj = `_xtmrlp_obj'
    ereturn scalar share_obs = `_xtmrlp_share'
    ereturn scalar level = `level'
    ereturn matrix coef = __xtmrlp_coef
    ereturn matrix irf = `M'

    _xtmrlp_display
    if ("`graph'" != "") lpfrontierplot, name(`name') title(`title')
end

program define _xtmrlp_display
    tempname C
    matrix `C' = e(coef)
    local lev = e(level)
    local terms "`e(terms)'"
    local p : word count `terms'
    di
    di as txt "{bf:Moment-restored panel local projection} (Tao 2026)" _col(56) "units N = " as res %8.0f e(N_g)
    di as txt "Response: " as res "`e(response)'" as txt "   Auxiliary: " as res "`e(aux)'" ///
        _col(56) as txt "dates T = " as res %8.0f e(T)
    local cl "a_k"
    if (e(bc) == 0) local cl "none"
    di as txt "Factors r = " as res e(rank) as txt ", ALS iterations " as res e(als_iter) ///
        as txt ", correction " as res "`cl'" _col(56) as txt "observed = " as res %8.3f e(share_obs)
    di as txt "{hline 78}"
    di as txt "    h  term" _col(20) "{c |}  MRLP-BC    s.e.      z     [`lev'% conf. int.]   {c |} MRLP"
    di as txt "{hline 19}{c +}{hline 47}{c +}{hline 10}"
    local r = rowsof(`C')
    forvalues i = 1/`r' {
        local h = `C'[`i', 1]
        local j = `C'[`i', 2]
        local tn : word `j' of `terms'
        local bb = `C'[`i', 3]
        local ss = `C'[`i', 4]
        local zz = `bb' / `ss'
        local pp = 2 * normal(-abs(`zz'))
        local st "   "
        if (`pp' < .10) local st "*  "
        if (`pp' < .05) local st "** "
        if (`pp' < .01) local st "***"
        local hs ""
        if (`j' == 1) local hs : di %5.0f `h'
        if (`j' != 1) local hs "     "
        di as txt "`hs'  " %-12s abbrev("`tn'", 12) "{c |}" as res %9.4f `bb' as txt "`st'" ///
            as res %7.4f `ss' %7.2f `zz' "  " %8.4f `C'[`i', 5] " " %8.4f `C'[`i', 6] ///
            as txt " {c |}" as res %9.4f `C'[`i', 7]
    }
    di as txt "{hline 78}"
    di as txt "*** p<0.01, ** p<0.05, * p<0.10. Lk.x denotes x at date t-k."
    di as txt "MRLP = restored moments (12); MRLP-BC adds the demeaning correction a_k (13)."
    di as txt "The factor-fitting term b_k and the localized multiplier bootstrap (sec. 3.4)"
    di as txt "need the online appendix and are not applied; b_k = 0 in a balanced panel."
    di as txt "Std. errors: unit-clustered restored score (provisional)."
end

mata:

// observed-entry least squares for Z = eta 1' + Lambda F' (Tao 2026, eq. 10), by ALS
void _xtmrlp_als(real matrix Z, real matrix R, real colvector arows, real scalar r,
    real scalar maxit, real scalar tol, real colvector eta, real matrix L, real matrix F,
    real scalar iter, real scalar obj)
{
    real matrix ZA, U, Vt, S, Sh, Shi, A, Xf, ev
    real colvector s, rj, zj, idx
    real rowvector fbar
    real scalar J, T, j, t, objold, k
    J = rows(Z)
    T = cols(Z)
    ZA = Z[arows, .]
    ZA = ZA :- rowsum(ZA) / T
    // leading right singular vectors of Z_A M_1 = leading eigenvectors of (Z_A M_1)'(Z_A M_1);
    // valid whatever the shape of Z_A (fewer auxiliary rows than dates included)
    symeigensystem(quadcross(ZA, ZA), Vt, s)
    if (s[r] <= 1e-12 * max((s[1], 1e-300))) {
        errprintf("rank(%f) exceeds the rank of the demeaned auxiliary block\n", r)
        exit(459)
    }
    F = sqrt(T) * Re(Vt[., 1::r])
    eta = J(J, 1, 0)
    L = J(J, r, 0)
    objold = .
    for (iter = 1; iter <= maxit; iter = iter + 1) {
        // row step: (eta_j, lambda_j) on the observed dates of row j
        Xf = J(T, 1, 1), F
        for (j = 1; j <= J; j = j + 1) {
            idx = selectindex(R[j, .]')
            if (rows(idx) == 0) continue
            A = invsym(quadcross(Xf[idx, .], Xf[idx, .])) * quadcross(Xf[idx, .], Z[j, idx]')
            eta[j] = A[1]
            L[j, .] = A[2::(r + 1)]'
        }
        // date step: f_t on the rows observed at date t
        for (t = 1; t <= T; t = t + 1) {
            idx = selectindex(R[., t])
            if (rows(idx) == 0) continue
            zj = Z[idx, t] - eta[idx]
            F[t, .] = (invsym(quadcross(L[idx, .], L[idx, .])) * quadcross(L[idx, .], zj))'
        }
        // move the factor mean to the fixed effects, renormalise, keep the fit
        fbar = mean(F)
        eta = eta + L * fbar'
        F = F :- fbar
        S = quadcross(F, F) / T
        symeigensystem(S, A, ev)
        Sh = A * diag(sqrt(ev)) * A'
        Shi = A * diag(1 :/ sqrt(ev)) * A'
        F = F * Shi
        L = L * Sh
        obj = .5 * sum((R :* (Z - eta * J(1, T, 1) - L * F')):^2)
        if (objold < .) {
            if (abs(objold - obj) <= tol * (1 + abs(obj))) break
        }
        objold = obj
    }
    if (iter > maxit) iter = maxit
}

// within-unit residual cross-covariance gamma_ab(l) = E[e_a(u) e_b(u-l)], |l| <= LT, count >= kT
real rowvector _xtmrlp_gam(real rowvector ea, real rowvector ra, real rowvector eb,
    real rowvector rb, real scalar LT, real scalar kT)
{
    real rowvector g
    real scalar T, l, cnt, lo, hi
    T = cols(ea)
    g = J(1, 2 * LT + 1, 0)
    for (l = -LT; l <= LT; l = l + 1) {
        lo = max((1, 1 + l))
        hi = min((T, T + l))
        if (hi < lo) continue
        cnt = sum(ra[lo..hi] :* rb[(lo - l)..(hi - l)])
        if (cnt < kT | cnt == 0) continue
        g[l + LT + 1] = sum(ea[lo..hi] :* eb[(lo - l)..(hi - l)] :* ra[lo..hi] :* rb[(lo - l)..(hi - l)]) / cnt
    }
    return(g)
}

void _xtmrlp_main(string scalar vlist, real scalar qt, string scalar iv, string scalar tv,
    string scalar tous, string scalar hlist, real scalar lags, real scalar ylags, real scalar r,
    real scalar bc, real scalar LT, real scalar kT, real scalar maxit, real scalar tol,
    real scalar lev, string scalar outname)
{
    real matrix D, Z, R, L, F, Zc, E, Xc, Mc, Ec, Xd, Qs, Rg, Ag, G, Q, Qu, Vs, out, coef, gam
    real colvector id, tt, uid, ui, ti, eta, arows, hs, bb, bu, sc, se
    real rowvector ta, tl, rowsel
    string rowvector vn, tn
    real scalar N, T, qa, p, i, a, c, j, l, k, h, lo, hi, m, n, cnt, ml, ia, ib, s, t, ll, z, iter, obj
    real scalar sm, dmax
    vn = tokens(vlist)
    qa = cols(vn)
    D = st_data(., (iv, tv), tous)
    id = D[., 1]
    tt = D[., 2]
    uid = uniqrows(id)
    N = rows(uid)
    ui = J(rows(id), 1, .)
    for (i = 1; i <= N; i = i + 1) {
        ui[selectindex(id :== uid[i])] = J(sum(id :== uid[i]), 1, i)
    }
    ti = tt :- min(tt) :+ 1
    T = max(ti)
    // Z is (variables x units) by dates; row of (variable a, unit i) is (a-1)N + i
    Z = J(qa * N, T, 0)
    R = J(qa * N, T, 0)
    for (a = 1; a <= qa; a = a + 1) {
        D = st_data(., vn[a], tous)
        for (k = 1; k <= rows(D); k = k + 1) {
            if (D[k] < .) {
                Z[(a - 1) * N + ui[k], ti[k]] = D[k]
                R[(a - 1) * N + ui[k], ti[k]] = 1
            }
        }
    }
    arows = ((qt * N + 1)::(qa * N))
    if (min(rowsum(R[arows, .])) < T) {
        errprintf("auxiliary rows must be observed at every date of the panel grid\n")
        exit(459)
    }
    if (LT < 0) LT = ceil(ln(T))
    if (kT < 0) kT = ceil(.5 * T^.75)
    _xtmrlp_als(Z, R, arows, r, maxit, tol, eta, L, F, iter, obj)
    Zc = R :* Z + (1 :- R) :* (eta * J(1, T, 1) + L * F')
    E = R :* (Z - eta * J(1, T, 1) - L * F')
    // projection terms: regressors x_a at offsets 0..-lags, y at offsets -1..-ylags
    ta = J(1, 0, .)
    tl = J(1, 0, .)
    tn = J(1, 0, "")
    for (a = 2; a <= qt; a = a + 1) {
        for (l = 0; l <= lags; l = l + 1) {
            ta = ta, a
            tl = tl, -l
            if (l == 0) tn = tn, vn[a]
            else tn = tn, "L" + strofreal(l) + "." + vn[a]
        }
    }
    for (l = 1; l <= ylags; l = l + 1) {
        ta = ta, 1
        tl = tl, -l
        tn = tn, "L" + strofreal(l) + "." + vn[1]
    }
    p = cols(ta)
    ml = max((lags, ylags))
    hs = strtoreal(tokens(hlist))'
    z = invnormal(1 - (1 - lev / 100) / 2)
    out = J(rows(hs), 8, .)
    coef = J(0, 7, .)
    sm = 0
    for (k = 1; k <= rows(hs); k = k + 1) {
        h = hs[k]
        lo = 1 + ml
        hi = T - h
        m = hi - lo + 1
        if (m < 3) {
            errprintf("horizon %f leaves fewer than 3 projection dates\n", h)
            exit(2001)
        }
        n = N * m
        Qs = J(p + 1, p + 1, 0)
        Rg = J(p + 1, p + 1, 0)
        Ag = J(p + 1, p + 1, 0)
        Vs = J(N, p, 0)
        G = J(0, 0, .)
        dmax = 0
        // first pass: restored within moments and covariance terms, unit by unit
        for (i = 1; i <= N; i = i + 1) {
            Xc = J(m, p + 1, .)
            Mc = J(m, p + 1, .)
            Ec = J(m, p + 1, .)
            for (c = 1; c <= p + 1; c = c + 1) {
                if (c <= p) {
                    a = ta[c]
                    l = tl[c]
                }
                else {
                    a = 1
                    l = h
                }
                Xc[., c] = Zc[(a - 1) * N + i, (lo + l)..(hi + l)]'
                Mc[., c] = R[(a - 1) * N + i, (lo + l)..(hi + l)]'
                Ec[., c] = E[(a - 1) * N + i, (lo + l)..(hi + l)]'
            }
            if (k == 1) sm = sm + sum(Mc) / (m * (p + 1))
            Xd = Xc :- mean(Xc)
            Qs = Qs + quadcross(Xd, Xd)
            for (j = 1; j <= p + 1; j = j + 1) {
                for (c = j; c <= p + 1; c = c + 1) {
                    cnt = sum(Mc[., j] :* Mc[., c])
                    if (cnt == 0) {
                        errprintf("unit %f has no observed pair for moment (%f,%f) at h = %f (Assumption 2)\n", uid[i], j, c, h)
                        exit(459)
                    }
                    Rg[j, c] = Rg[j, c] + (1 - cnt / m) * sum(Mc[., j] :* Mc[., c] :* Ec[., j] :* Ec[., c]) / cnt
                    if (bc) {
                        // E[ebar_j ebar_c]: observed entries only, lags within LT
                        if (j <= p) {
                            ia = ta[j]
                            ll = tl[j]
                        }
                        else {
                            ia = 1
                            ll = h
                        }
                        if (c <= p) {
                            ib = ta[c]
                            s = tl[c]
                        }
                        else {
                            ib = 1
                            s = h
                        }
                        gam = _xtmrlp_gam(E[(ia - 1) * N + i, .], R[(ia - 1) * N + i, .],
                            E[(ib - 1) * N + i, .], R[(ib - 1) * N + i, .], LT, kT)
                        for (t = 1; t <= m; t = t + 1) {
                            if (Mc[t, j] == 0) continue
                            for (a = max((1, t + ll - s - LT)); a <= min((m, t + ll - s + LT)); a = a + 1) {
                                if (Mc[a, c] == 0) continue
                                Ag[j, c] = Ag[j, c] + gam[(t + ll) - (a + s) + LT + 1] / (m * m)
                            }
                        }
                    }
                }
            }
        }
        Qs = Qs / n
        Rg = Rg / N
        Ag = Ag / N
        Rg = Rg + Rg' - diag(diagonal(Rg))
        Ag = Ag + Ag' - diag(diagonal(Ag))
        Qu = Qs + Rg
        Q = Qu + bc * Ag
        if (min(symeigenvalues(Q[1::p, 1::p])) <= 0) {
            errprintf("corrected regressor moment matrix is not positive definite at h = %f\n", h)
            exit(430)
        }
        bb = invsym(Q[1::p, 1::p]) * Q[1::p, p + 1]
        bu = invsym(Qu[1::p, 1::p]) * Qu[1::p, p + 1]
        // second pass: unit-clustered restored score, centred
        for (i = 1; i <= N; i = i + 1) {
            Xc = J(m, p + 1, .)
            for (c = 1; c <= p + 1; c = c + 1) {
                if (c <= p) {
                    a = ta[c]
                    l = tl[c]
                }
                else {
                    a = 1
                    l = h
                }
                Xc[., c] = Zc[(a - 1) * N + i, (lo + l)..(hi + l)]'
            }
            Xd = Xc :- mean(Xc)
            Vs[i, .] = (quadcross(Xd[., 1::p], Xd[., p + 1] - Xd[., 1::p] * bb))'
        }
        Vs = Vs :- mean(Vs)
        G = invsym(Q[1::p, 1::p])
        G = G * quadcross(Vs, Vs) * G / (n * n) * N / (N - 1)
        se = sqrt(diagonal(G))
        out[k, .] = (h, bb[1], se[1], bb[1] - z * se[1], bb[1] + z * se[1], bu[1], m, n)
        for (j = 1; j <= p; j = j + 1) {
            coef = coef \ (h, j, bb[j], se[j], bb[j] - z * se[j], bb[j] + z * se[j], bu[j])
        }
    }
    st_matrix(outname, out)
    st_matrixcolstripe(outname, (J(8, 1, ""), ("h", "b", "se", "lo", "hi", "b_mrlp", "dates", "n")'))
    st_matrix("__xtmrlp_coef", coef)
    st_matrixcolstripe("__xtmrlp_coef", (J(7, 1, ""), ("h", "term", "b", "se", "lo", "hi", "b_mrlp")'))
    st_local("_xtmrlp_terms", invtokens(tn))
    st_local("_xtmrlp_N", strofreal(N))
    st_local("_xtmrlp_T", strofreal(T))
    st_local("_xtmrlp_LT", strofreal(LT))
    st_local("_xtmrlp_kT", strofreal(kT))
    st_local("_xtmrlp_iter", strofreal(iter))
    st_local("_xtmrlp_obj", strofreal(obj, "%20.10g"))
    st_local("_xtmrlp_share", strofreal(sm / N))
}
end
