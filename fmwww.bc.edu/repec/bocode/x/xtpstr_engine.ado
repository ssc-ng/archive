*! xtpstr_engine 1.1.0  02dec2026
*! Mata engine for the xtpstr package (Panel Smooth Transition Regression)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Mata functions defined in an ado-file are private to that file, so the other
* commands of the package call them through this program:
*     xtpstr_engine _pst_estimate(...)
*
* Step -> equation map (Gonzalez, Terasvirta, van Dijk & Yang 2017 revision):
*   _pst_gf / _pst_gder   transition function (2) [logistic] or exponential
*                         (Terasvirta 1994) and its first and second derivatives
*   _pst_within           within transformation M_mu, Secs. 3.1-3.2
*   _pst_ssr              concentrated SSR Q_c, eqs. (10)-(11); additive model (3)
*   _pst_gridone          grid for starting values, Sec. 3.2
*   _pst_estimate         NLS in (log gamma, c); transitions added one at a time
*   _pst_sandwich         cluster-robust sandwich covariance (as in R PSTR)
*   _pst_lm               LM_chi (6) with Sigma_ST (7) and Sigma_HAC (8), F version,
*                         pseudo-LRT (Colletaz and Hurlin 2006, eq. 26)
*   _pst_lintest          homogeneity tests, aux. regression (4); Terasvirta (1994)
*                         sequence for m; Escribano-Jorda (1999) LSTR vs ESTR
*   _pst_evaltest         parameter constancy (15), no remaining heterogeneity (17)
*   _pst_homtrans         common transition across regressors (Demetrescu,
*                         Leppin and Reitz 2021), eq. (9)
*   _pst_serial           first-order serial correlation of the errors
*   _pst_cd               Pesaran CD test on the PSTR residuals
*   _pst_bootlin/_pst_booteval   wild (WB) and wild cluster (WCB) bootstrap

program xtpstr_engine
    version 14.0
    if (`"`0'"' != "") {
        mata: `0'
    }
end

version 14.0
mata:

struct pst_data {
    real colvector y, yw, tt, tval
    real matrix X, Xw, Z, Q, info
    real scalar n, N, kx, kz, r, m, ft
    real rowvector qlo, qhi, lgmax
    string rowvector tdnames
}

// upper bound on ln(gamma_j): gamma_j sd(q_j)^(m + [ESTR]) <= 1000, where g is a
// step at the resolution of the data (Hansen's threshold limit). Without it NLS
// drifts towards gamma = infinity on a flat objective and never converges.
real rowvector _pst_clampg(real rowvector p, struct pst_data scalar D, real scalar ra)
{
    real rowvector pc
    real scalar j, o
    pc = p
    for (j = 1; j <= ra; j = j + 1) {
        o = (j - 1) * (D.m + 1)
        if (pc[o + 1] > D.lgmax[j]) pc[o + 1] = D.lgmax[j]
    }
    return(pc)
}

// ---------------------------------------------------------------------------
// building blocks
// ---------------------------------------------------------------------------

// within transformation, vectorised: panel means from panelsum() expanded to
// the rows by the panel index (no loop over panels; the rows of M are sorted
// by panel as described by info)
real matrix _pst_within(real matrix M, real matrix info)
{
    real colvector gi, Ti, st
    real matrix mu
    if (cols(M) == 0) return(M)
    gi = J(rows(M), 1, 0)
    st = info[., 1]
    gi[st] = J(rows(info), 1, 1)
    gi = runningsum(gi)
    Ti = info[., 2] - info[., 1] :+ 1
    mu = panelsum(M, info) :/ Ti
    return(M - mu[gi, .])
}

real colvector _pst_s(real colvector q, real rowvector c)
{
    real colvector s
    real scalar j
    s = J(rows(q), 1, 1)
    for (j = 1; j <= cols(c); j = j + 1) {
        s = s :* (q :- c[j])
    }
    return(s)
}

real colvector _pst_prodexcept(real colvector q, real rowvector c, real scalar j, real scalar k)
{
    real colvector s
    real scalar l
    s = J(rows(q), 1, 1)
    for (l = 1; l <= cols(c); l = l + 1) {
        if (l != j) {
            if (l != k) {
                s = s :* (q :- c[l])
            }
        }
    }
    return(s)
}

// transition function: ft = 1 logistic of order m, ft = 2 exponential (m = 1)
real colvector _pst_gf(real colvector q, real scalar gam, real rowvector c, real scalar ft)
{
    if (ft == 2) {
        return(1 :- exp(-gam :* ((q :- c[1]) :^ 2)))
    }
    return(invlogit(gam :* _pst_s(q, c)))
}

// derivatives: gg = dg/dgamma, gc = dg/dc_j (n x m), ggg, ggc (n x m), gcc (n x m*m)
void _pst_gder(real colvector q, real scalar gam, real rowvector c, real scalar ft,
    real colvector g, real colvector gg, real matrix gc, real colvector ggg,
    real matrix ggc, real matrix gcc)
{
    real colvector G1, s, e, d, ss
    real scalar m, j, l, a
    m = cols(c)
    g = _pst_gf(q, gam, c, ft)
    if (ft == 2) {
        e = 1 :- g
        d = q :- c[1]
        ss = d :^ 2
        gg = e :* ss
        gc = -2 :* gam :* d :* e
        ggg = -e :* (ss :^ 2)
        ggc = 2 :* d :* e :* (gam :* ss :- 1)
        gcc = 2 :* gam :* e :* (1 :- 2 :* gam :* ss)
        return
    }
    G1 = g :* (1 :- g)
    s = _pst_s(q, c)
    gg = G1 :* s
    gc = J(rows(q), m, .)
    for (j = 1; j <= m; j = j + 1) {
        gc[., j] = -G1 :* gam :* _pst_prodexcept(q, c, j, 0)
    }
    ggg = G1 :* (1 :- 2 :* g) :* (s :^ 2)
    ggc = J(rows(q), m, .)
    for (j = 1; j <= m; j = j + 1) {
        ggc[., j] = (1 :- 2 :* g) :* gc[., j] :* s :- G1 :* _pst_prodexcept(q, c, j, 0)
    }
    gcc = J(rows(q), m * m, 0)
    for (j = 1; j <= m; j = j + 1) {
        for (l = 1; l <= m; l = l + 1) {
            a = (j - 1) * m + l
            if (l == j) {
                gcc[., a] = -gam :* ((1 :- 2 :* g) :* gc[., l] :* _pst_prodexcept(q, c, j, 0))
            }
            else {
                gcc[., a] = -gam :* ((1 :- 2 :* g) :* gc[., l] :* _pst_prodexcept(q, c, j, 0)
                    :- G1 :* _pst_prodexcept(q, c, j, l))
            }
        }
    }
}

real scalar _pst_logit01(real scalar x)
{
    real scalar z
    z = min((max((x, 1e-9)), 1 - 1e-9))
    return(ln(z / (1 - z)))
}

// p = for each transition j: (ln gamma_j, theta_j1 [, theta_j2]) with
// qlo_j < c_j1 < c_j2 < qhi_j (paper Sec. 3.2: locations inside the range of q)
void _pst_unpack(real rowvector p, real scalar m, real scalar ra,
    real rowvector qlo, real rowvector qhi, real rowvector G, real matrix C)
{
    real scalar j, o
    G = J(1, ra, .)
    C = J(ra, m, .)
    for (j = 1; j <= ra; j = j + 1) {
        o = (j - 1) * (m + 1)
        G[j] = exp(p[o + 1])
        C[j, 1] = qlo[j] + (qhi[j] - qlo[j]) * invlogit(p[o + 2])
        if (m == 2) {
            C[j, 2] = C[j, 1] + (qhi[j] - C[j, 1]) * invlogit(p[o + 3])
        }
    }
}

real rowvector _pst_pack(real rowvector G, real matrix C, real rowvector qlo, real rowvector qhi)
{
    real rowvector p
    real scalar j
    p = J(1, 0, .)
    for (j = 1; j <= cols(G); j = j + 1) {
        p = (p, ln(G[j]), _pst_logit01((C[j, 1] - qlo[j]) / (qhi[j] - qlo[j])))
        if (cols(C) == 2) {
            p = (p, _pst_logit01((C[j, 2] - C[j, 1]) / (qhi[j] - C[j, 1])))
        }
    }
    return(p)
}

real colvector _pst_ols(real matrix A, real colvector b)
{
    return(invsym(cross(A, A)) * cross(A, b))
}

// ---------------------------------------------------------------------------
// data
// ---------------------------------------------------------------------------

struct pst_data scalar _pst_build(string scalar yv, string scalar xv,
    string scalar zv, string scalar qlist, string scalar idv, string scalar tv,
    string scalar touse, real scalar timefe, real scalar tdelta, real scalar r,
    real scalar m, real scalar ft)
{
    struct pst_data scalar D
    real colvector id, lev
    real matrix TD, Q0
    real scalar j, T0, sdq

    D.y = st_data(., yv, touse)
    D.X = J(rows(D.y), 0, .)
    if (xv != "") D.X = st_data(., tokens(xv), touse)
    D.Z = st_data(., tokens(zv), touse)
    Q0 = st_data(., tokens(qlist), touse)
    D.r = r
    D.m = m
    D.ft = ft
    if (cols(Q0) >= r) {
        D.Q = Q0[., (1..r)]
    }
    else {
        D.Q = J(1, r, Q0[., 1])
    }
    id = st_data(., idv, touse)
    D.tval = st_data(., tv, touse)
    D.info = panelsetup(id, 1)
    D.n = rows(D.y)
    D.N = rows(D.info)
    T0 = (max(D.tval) - min(D.tval)) / tdelta + 1
    D.tt = ((D.tval :- min(D.tval)) :/ tdelta :+ 1) :/ T0
    D.tdnames = J(1, 0, "")
    if (timefe) {
        lev = uniqrows(D.tval)
        TD = J(D.n, 0, .)
        for (j = 2; j <= rows(lev); j = j + 1) {
            TD = (TD, (D.tval :== lev[j]))
            D.tdnames = (D.tdnames, subinstr(tv + "_" + strofreal(lev[j], "%12.0g"), "-", "m"))
        }
        D.X = (D.X, TD)
    }
    D.kx = cols(D.X)
    D.kz = cols(D.Z)
    D.Xw = _pst_within(D.X, D.info)
    D.yw = _pst_within(D.y, D.info)
    D.qlo = J(1, r, .)
    D.qhi = J(1, r, .)
    D.lgmax = J(1, r, .)
    for (j = 1; j <= r; j = j + 1) {
        D.qlo[j] = min(D.Q[., j])
        D.qhi[j] = max(D.Q[., j])
        sdq = sqrt(variance(D.Q[., j]))
        if (sdq <= 0 | sdq >= .) sdq = 1
        D.lgmax[j] = ln(1000) - (m + (ft == 2)) * ln(sdq)
    }
    return(D)
}

// ---------------------------------------------------------------------------
// concentrated sum of squared residuals, eq. (11), additive model (3)
// ---------------------------------------------------------------------------

real matrix _pst_xx(struct pst_data scalar D, real rowvector G, real matrix C)
{
    real matrix XX
    real scalar j
    XX = D.Xw
    for (j = 1; j <= cols(G); j = j + 1) {
        XX = (XX, _pst_within(D.Z :* _pst_gf(D.Q[., j], G[j], C[j, .], D.ft), D.info))
    }
    return(XX)
}

real scalar _pst_ssr(real rowvector G, real matrix C, struct pst_data scalar D,
    real colvector beta, real colvector e)
{
    real matrix XX
    XX = _pst_xx(D, G, C)
    beta = _pst_ols(XX, D.yw)
    e = D.yw - XX * beta
    return(cross(e, e))
}

void _pst_eval(real scalar todo, real rowvector p, struct pst_data scalar D,
    real scalar ra, real scalar v, real rowvector gr, real matrix H)
{
    real rowvector G
    real matrix C
    real colvector b, e
    _pst_unpack(_pst_clampg(p, D, ra), D.m, ra, D.qlo, D.qhi, G, C)
    v = -_pst_ssr(G, C, D, b, e)
}

// SSR of the model with transition j at (gam, c), the rest of the model (XF)
// partialled out: PF = (XF'XF)^-1 and yr = M_XF yw. Equals _pst_ssr up to rounding.
real scalar _pst_ssrk(struct pst_data scalar D, real scalar j, real scalar gam,
    real rowvector c, real matrix XF, real matrix PF, real colvector yr)
{
    real matrix W
    real colvector e
    W = _pst_within(D.Z :* _pst_gf(D.Q[., j], gam, c, D.ft), D.info)
    if (cols(XF) > 0) W = W - XF * (PF * cross(XF, W))
    e = yr - W * _pst_ols(W, yr)
    return(cross(e, e))
}

// grid over transition j, the transitions 1..j-1 held at (G0, C0)
real rowvector _pst_gridone(struct pst_data scalar D, real scalar j,
    real rowvector G0, real matrix C0, real scalar ng, real scalar nc,
    real matrix prof)
{
    real rowvector Gf
    real matrix Cf
    Gf = (G0, 1)
    Cf = C0 \ J(1, D.m, 0)
    return(_pst_gridk(D, j, Gf, Cf, ng, nc, prof))
}

// grid over transition k of the model (Gf, Cf), the other transitions held
// fixed; used to add a transition (k = last) and in the refinement step
real rowvector _pst_gridk(struct pst_data scalar D, real scalar j,
    real rowvector Gf, real matrix Cf, real scalar ng, real scalar nc,
    real matrix prof)
{
    real colvector qs, cg, gg, q, yr
    real scalar sdq, i, k, l, best, v, n, gam
    real rowvector bestp, c
    real matrix XF, PF

    // the linear part and the other transitions do not change over this grid:
    // partial them out once (Frisch-Waugh-Lovell); the SSR of each candidate
    // is then that of the regression of yr on the residualised z g_j
    XF = D.Xw
    for (l = 1; l <= cols(Gf); l = l + 1) {
        if (l != j) {
            XF = (XF, _pst_within(D.Z :* _pst_gf(D.Q[., l], Gf[l], Cf[l, .], D.ft), D.info))
        }
    }
    PF = J(0, 0, .)
    yr = D.yw
    if (cols(XF) > 0) {
        PF = invsym(cross(XF, XF))
        yr = D.yw - XF * (PF * cross(XF, D.yw))
    }
    q = D.Q[., j]
    n = rows(q)
    qs = sort(q, 1)
    sdq = sqrt(variance(q))
    if (sdq <= 0) sdq = 1
    cg = J(nc, 1, .)
    for (i = 1; i <= nc; i = i + 1) {
        cg[i] = qs[max((1, min((n, ceil(n * (0.05 + 0.90 * (i - 1) / (nc - 1)))))))]
    }
    cg = uniqrows(cg)
    gg = exp(ln(0.1) :+ (ln(100) - ln(0.1)) :* ((0::ng-1) :/ (ng - 1))) :/ (sdq ^ (D.m + (D.ft == 2)))
    best = .
    bestp = J(1, D.m + 1, .)
    prof = J(0, 4, .)
    for (i = 1; i <= rows(gg); i = i + 1) {
        gam = gg[i]
        for (k = 1; k <= rows(cg); k = k + 1) {
            if (D.m == 1) {
                c = cg[k]
                v = _pst_ssrk(D, j, gam, c, XF, PF, yr)
                prof = prof \ (gam, cg[k], ., v)
                if (v < best) {
                    best = v
                    bestp = (gam, c)
                }
            }
            else {
                for (l = k + 1; l <= rows(cg); l = l + 1) {
                    c = (cg[k], cg[l])
                    v = _pst_ssrk(D, j, gam, c, XF, PF, yr)
                    prof = prof \ (gam, cg[k], cg[l], v)
                    if (v < best) {
                        best = v
                        bestp = (gam, c)
                    }
                }
            }
        }
    }
    return(bestp)
}

// candidate (gamma, c1 [, c2], k) of transition j on an ng x nc grid; k is the
// index of c1 in the location grid (used to order exchangeable transitions)
real matrix _pst_cands(struct pst_data scalar D, real scalar j, real scalar ng,
    real scalar nc)
{
    real colvector q, qs, cg, gg
    real scalar n, sdq, i, k, l
    real matrix R
    q = D.Q[., j]
    n = rows(q)
    qs = sort(q, 1)
    sdq = sqrt(variance(q))
    if (sdq <= 0) sdq = 1
    cg = J(nc, 1, .)
    for (i = 1; i <= nc; i = i + 1) {
        cg[i] = qs[max((1, min((n, ceil(n * (0.05 + 0.90 * (i - 1) / (nc - 1)))))))]
    }
    cg = uniqrows(cg)
    gg = exp(ln(0.1) :+ (ln(100) - ln(0.1)) :* ((0::ng-1) :/ (ng - 1))) :/ (sdq ^ (D.m + (D.ft == 2)))
    R = J(0, D.m + 2, .)
    for (i = 1; i <= rows(gg); i = i + 1) {
        for (k = 1; k <= rows(cg); k = k + 1) {
            if (D.m == 1) {
                R = R \ (gg[i], cg[k], k)
            }
            else {
                for (l = k + 1; l <= rows(cg); l = l + 1) {
                    R = R \ (gg[i], cg[k], cg[l], k)
                }
            }
        }
    }
    return(R)
}

// joint grid over all combinations of (gamma_j, c_j), j = 1..r: Colletaz and
// Hurlin (2006, Sec. 2.2). When the transitions share one q they are
// exchangeable and only combinations with c_11 < c_21 < ... are evaluated.
// The within-transformed z g of every candidate is computed once when the
// memory needed is below 3e7 numbers.
void _pst_gridjoint(struct pst_data scalar D, real scalar r, real scalar ng,
    real scalar nc, real rowvector G, real matrix C)
{
    real matrix A, W, Ak, Ct, PX, CW
    real rowvector st, ct, idx, bidx, Gt, ix, rg
    real colvector beta, e, tj, yr, cy, cs
    real scalar j, a, tot, same, pre, ok, v, best, carry, done, m, kz, yy
    m = D.m
    kz = D.kz
    st = J(1, r, .)
    ct = J(1, r, .)
    A = J(0, m + 2, .)
    tj = J(0, 1, .)
    for (j = 1; j <= r; j = j + 1) {
        Ak = _pst_cands(D, j, ng, nc)
        st[j] = rows(A) + 1
        ct[j] = rows(Ak)
        A = A \ Ak
        tj = tj \ J(rows(Ak), 1, j)
    }
    tot = rows(A)
    same = 1
    for (j = 2; j <= r; j = j + 1) {
        if (D.Q[., j] != D.Q[., 1]) same = 0
    }
    pre = (tot * kz * D.n <= 3e7)
    if (pre) {
        W = J(D.n, tot * kz, .)
        for (a = 1; a <= tot; a = a + 1) {
            W[|1, (a - 1) * kz + 1 \ D.n, a * kz|] = _pst_within(D.Z :*
                _pst_gf(D.Q[., tj[a]], A[a, 1], A[a, (2..(m + 1))], D.ft), D.info)
        }
        // the linear part is common to all candidates: partial it out once
        // (Frisch-Waugh-Lovell) and keep the cross products, so that the SSR of
        // a combination is yy - cy[ix]' inv(CW[ix, ix]) cy[ix]
        yr = D.yw
        if (D.kx > 0) {
            PX = invsym(cross(D.Xw, D.Xw))
            yr = D.yw - D.Xw * (PX * cross(D.Xw, D.yw))
            W = W - D.Xw * (PX * cross(D.Xw, W))
        }
        CW = cross(W, W)
        cy = cross(W, yr)
        yy = cross(yr, yr)
        W = J(0, 0, .)
    }
    idx = J(1, r, 1)
    bidx = idx
    best = .
    done = 0
    while (!done) {
        ok = 1
        if (same) {
            for (j = 2; j <= r; j = j + 1) {
                if (A[st[j] + idx[j] - 1, m + 2] <= A[st[j - 1] + idx[j - 1] - 1, m + 2]) ok = 0
            }
        }
        if (ok) {
            if (pre) {
                ix = J(1, 0, .)
                for (j = 1; j <= r; j = j + 1) {
                    a = st[j] + idx[j] - 1
                    rg = ((a - 1) * kz + 1)..(a * kz)
                    ix = (ix, rg)
                }
                cs = cy[ix]
                v = yy - cs' * invsym(CW[ix, ix]) * cs
            }
            else {
                Gt = J(1, r, .)
                Ct = J(r, m, .)
                for (j = 1; j <= r; j = j + 1) {
                    a = st[j] + idx[j] - 1
                    Gt[j] = A[a, 1]
                    Ct[j, .] = A[a, (2..(m + 1))]
                }
                v = _pst_ssr(Gt, Ct, D, beta, e)
            }
            if (v < best) {
                best = v
                bidx = idx
            }
        }
        // next combination (odometer over the r candidate lists)
        j = r
        carry = 1
        while (carry) {
            idx[j] = idx[j] + 1
            if (idx[j] <= ct[j]) {
                carry = 0
            }
            else {
                idx[j] = 1
                j = j - 1
                if (j < 1) {
                    carry = 0
                    done = 1
                }
            }
        }
    }
    G = J(1, r, .)
    C = J(r, m, .)
    for (j = 1; j <= r; j = j + 1) {
        a = st[j] + bidx[j] - 1
        G[j] = A[a, 1]
        C[j, .] = A[a, (2..(m + 1))]
    }
}

// objective with some parameters held fixed (mask = 0) at their values in pfull
void _pst_evalm(real scalar todo, real rowvector pf, struct pst_data scalar D,
    real scalar ra, real rowvector mask, real rowvector pfull, real scalar v,
    real rowvector gr, real matrix H)
{
    real rowvector p
    p = pfull
    p[selectindex(mask)] = pf
    _pst_eval(todo, p, D, ra, v, gr, H)
}

// NLS: at most 20 iterations first; if NLS has not converged, every gamma_j
// that has reached its upper bound is fixed there (the objective is flat in
// that direction, so NR would wander until maxit) and NLS continues on the
// other parameters. When the first stage converges the result is unchanged.
real rowvector _pst_nls(struct pst_data scalar D, real scalar ra, real rowvector p0,
    real scalar maxit, real scalar trace, real scalar conv, real scalar iters)
{
    real rowvector p, mask
    real scalar it1, j, o, nfix, it2
    it1 = min((maxit, 20))
    mask = J(1, cols(p0), 1)
    p = _pst_nls1(D, ra, p0, mask, it1, trace, conv, iters)
    if (conv | maxit <= it1) return(p)
    nfix = 0
    for (j = 1; j <= ra; j = j + 1) {
        o = (j - 1) * (D.m + 1)
        if (p[o + 1] >= D.lgmax[j] - 1e-6) {
            mask[o + 1] = 0
            nfix = nfix + 1
        }
    }
    p = _pst_nls1(D, ra, p, mask, maxit - it1, trace, conv, it2)
    iters = iters + it2
    return(p)
}

real rowvector _pst_nls1(struct pst_data scalar D, real scalar ra, real rowvector p0,
    real rowvector mask, real scalar maxit, real scalar trace, real scalar conv,
    real scalar iters)
{
    transmorphic S
    real scalar rc
    real rowvector p, pf0, idx
    p = p0
    idx = selectindex(mask)
    pf0 = p0[idx]
    S = optimize_init()
    optimize_init_evaluator(S, &_pst_evalm())
    optimize_init_evaluatortype(S, "d0")
    optimize_init_argument(S, 1, D)
    optimize_init_argument(S, 2, ra)
    optimize_init_argument(S, 3, mask)
    optimize_init_argument(S, 4, p0)
    optimize_init_which(S, "max")
    optimize_init_params(S, pf0)
    optimize_init_technique(S, "nr")
    optimize_init_conv_maxiter(S, maxit)
    optimize_init_singularHmethod(S, "hybrid")
    optimize_init_conv_warning(S, "off")
    optimize_init_tracelevel(S, "none")
    if (trace) optimize_init_tracelevel(S, "value")
    rc = _optimize(S)
    if (rc == 0) {
        p[idx] = optimize_result_params(S)
        conv = optimize_result_converged(S)
        iters = optimize_result_iterations(S)
        return(_pst_clampg(p, D, ra))
    }
    S = optimize_init()
    optimize_init_evaluator(S, &_pst_evalm())
    optimize_init_evaluatortype(S, "d0")
    optimize_init_argument(S, 1, D)
    optimize_init_argument(S, 2, ra)
    optimize_init_argument(S, 3, mask)
    optimize_init_argument(S, 4, p0)
    optimize_init_which(S, "max")
    optimize_init_params(S, pf0)
    optimize_init_technique(S, "bfgs")
    optimize_init_conv_maxiter(S, maxit)
    optimize_init_conv_warning(S, "off")
    optimize_init_tracelevel(S, "none")
    rc = _optimize(S)
    conv = 0
    iters = 0
    if (rc == 0) {
        p[idx] = optimize_result_params(S)
        conv = optimize_result_converged(S)
        iters = optimize_result_iterations(S)
    }
    return(_pst_clampg(p, D, ra))
}

// ---------------------------------------------------------------------------
// gradient of the regression function and sandwich covariance
// theta = (b0, b_1, ..., b_r, gamma_1, c_1, ..., gamma_r, c_r)
// ---------------------------------------------------------------------------

real matrix _pst_grad(struct pst_data scalar D, real rowvector G, real matrix C,
    real colvector beta, real scalar within)
{
    real matrix Dm, gc, ggc, gcc
    real colvector g, gg, ggg, bj
    real scalar j, l, m, kx, kz, r
    m = cols(C)
    kx = D.kx
    kz = D.kz
    r = cols(G)
    Dm = D.X
    for (j = 1; j <= r; j = j + 1) {
        _pst_gder(D.Q[., j], G[j], C[j, .], D.ft, g, gg, gc, ggg, ggc, gcc)
        Dm = (Dm, D.Z :* g)
    }
    for (j = 1; j <= r; j = j + 1) {
        _pst_gder(D.Q[., j], G[j], C[j, .], D.ft, g, gg, gc, ggg, ggc, gcc)
        bj = beta[|kx + (j - 1) * kz + 1 \ kx + j * kz|]
        Dm = (Dm, (D.Z :* gg) * bj)
        for (l = 1; l <= m; l = l + 1) {
            Dm = (Dm, (D.Z :* gc[., l]) * bj)
        }
    }
    if (within) Dm = _pst_within(Dm, D.info)
    return(Dm)
}

real matrix _pst_sandwich(struct pst_data scalar D, real rowvector G, real matrix C,
    real colvector beta, real colvector e, real scalar vcetype)
{
    real matrix Dm, H, B, Pi, gc, ggc, gcc
    real colvector g, gg, ggg, bj, hi, eg
    real scalar m, r, kx, kz, P, j, l, ll, i, a, ab, bb

    m = cols(C)
    r = cols(G)
    kx = D.kx
    kz = D.kz
    P = kx + r * kz + r * (1 + m)
    Dm = -_pst_grad(D, G, C, beta, 1)
    H = cross(Dm, Dm)
    for (j = 1; j <= r; j = j + 1) {
        _pst_gder(D.Q[., j], G[j], C[j, .], D.ft, g, gg, gc, ggg, ggc, gcc)
        bj = beta[|kx + (j - 1) * kz + 1 \ kx + j * kz|]
        ab = kx + (j - 1) * kz
        a = kx + r * kz + (j - 1) * (1 + m) + 1
        // (b_j, gamma_j) and (b_j, c_jl)
        eg = -cross(_pst_within(D.Z :* gg, D.info), e)
        for (i = 1; i <= kz; i = i + 1) {
            H[ab + i, a] = H[ab + i, a] + eg[i]
            H[a, ab + i] = H[a, ab + i] + eg[i]
        }
        for (l = 1; l <= m; l = l + 1) {
            eg = -cross(_pst_within(D.Z :* gc[., l], D.info), e)
            for (i = 1; i <= kz; i = i + 1) {
                H[ab + i, a + l] = H[ab + i, a + l] + eg[i]
                H[a + l, ab + i] = H[a + l, ab + i] + eg[i]
            }
        }
        // (gamma, gamma), (gamma, c_l), (c_l, c_ll)
        H[a, a] = H[a, a] - cross(_pst_within(D.Z :* ggg, D.info) * bj, e)
        for (l = 1; l <= m; l = l + 1) {
            bb = -cross(_pst_within(D.Z :* ggc[., l], D.info) * bj, e)
            H[a, a + l] = H[a, a + l] + bb
            H[a + l, a] = H[a + l, a] + bb
            for (ll = 1; ll <= m; ll = ll + 1) {
                bb = -cross(_pst_within(D.Z :* gcc[., (l - 1) * m + ll], D.info) * bj, e)
                H[a + l, a + ll] = H[a + l, a + ll] + bb
            }
        }
    }
    B = J(P, P, 0)
    if (vcetype == 1) {
        for (i = 1; i <= D.N; i = i + 1) {
            Pi = panelsubmatrix(Dm, i, D.info)
            hi = cross(Pi, panelsubmatrix(e, i, D.info))
            B = B + hi * hi'
        }
    }
    else {
        B = cross(Dm :* e, Dm :* e)
    }
    H = invsym(H)
    return(H * B * H)
}

// ---------------------------------------------------------------------------
// estimation
// ---------------------------------------------------------------------------

void _pst_estimate(string scalar yv, string scalar xv, string scalar zv,
    string scalar qlist, string scalar idv, string scalar tv, string scalar touse,
    real scalar timefe, real scalar tdelta, real scalar m, real scalar r,
    real scalar ft, real scalar ng, real scalar nc, real rowvector from,
    real scalar fixed, real scalar vcetype, real scalar maxit, real scalar trace,
    real scalar smode, real scalar ngj, real scalar ncj)
{
    struct pst_data scalar D
    real rowvector p, G, G0, best, startrow, st0
    real matrix C, C0, V, prof, prof1
    real scalar ssr, ssr0, conv, iters, j, cv, it
    real colvector beta, e

    D = _pst_build(yv, xv, zv, qlist, idv, tv, touse, timefe, tdelta, r, m, ft)
    prof1 = J(0, 4, .)
    st0 = from
    conv = 1
    iters = 0
    ssr0 = .
    if (cols(from) > 0) {
        G = J(1, r, .)
        C = J(r, m, .)
        for (j = 1; j <= r; j = j + 1) {
            G[j] = from[(j - 1) * (m + 1) + 1]
            C[j, .] = from[|(j - 1) * (m + 1) + 2 \ j * (m + 1)|]
        }
        ssr0 = _pst_ssr(G, C, D, beta, e)
        if (!fixed) {
            p = _pst_nls(D, r, _pst_pack(G, C, D.qlo, D.qhi), maxit, trace, conv, iters)
            _pst_unpack(p, m, r, D.qlo, D.qhi, G, C)
            if (_pst_ssr(G, C, D, beta, e) > ssr0) {
                for (j = 1; j <= r; j = j + 1) {
                    G[j] = from[(j - 1) * (m + 1) + 1]
                    C[j, .] = from[|(j - 1) * (m + 1) + 2 \ j * (m + 1)|]
                }
                conv = 0
            }
        }
    }
    else if (r >= 2 & smode == 1) {
        // joint grid over all (gamma_j, c_j), then joint NLS (Colletaz and
        // Hurlin 2006, Sec. 2.2), then the refinement step below
        _pst_gridjoint(D, r, ngj, ncj, G, C)
        for (j = 1; j <= r; j = j + 1) {
            st0 = (st0, G[j], C[j, .])
        }
        ssr0 = _pst_ssr(G, C, D, beta, e)
        p = _pst_nls(D, r, _pst_pack(G, C, D.qlo, D.qhi), maxit, trace, conv, iters)
        _pst_unpack(p, m, r, D.qlo, D.qhi, G, C)
        _pst_refine(D, r, m, ng, nc, maxit, trace, G, C, conv, iters)
        best = _pst_gridk(D, 1, G, C, ng, nc, prof1)
    }
    else {
        // transitions added one at a time (Sec. 3.3.3): grid for the new one,
        // then joint NLS over all transitions in the model
        G0 = J(1, 0, .)
        C0 = J(0, m, .)
        for (j = 1; j <= r; j = j + 1) {
            best = _pst_gridone(D, j, G0, C0, ng, nc, prof)
            st0 = (st0, best)
            if (j == 1) prof1 = prof
            G = (G0, best[1])
            C = C0 \ best[|2 \ cols(best)|]
            if (j == r) ssr0 = _pst_ssr(G, C, D, beta, e)
            p = _pst_nls(D, j, _pst_pack(G, C, D.qlo, D.qhi), maxit, trace, cv, it)
            _pst_unpack(p, m, j, D.qlo, D.qhi, G, C)
            conv = cv
            iters = iters + it
            G0 = G
            C0 = C
        }
        // refinement (r >= 2): each transition re-gridded with the others
        // held at their estimates, then joint NLS; kept only if the SSR falls.
        // The analogue of the refinement estimator of Hansen (1999, Sec. 3.3)
        // and of Bai (1997): the first transition added to the model absorbs
        // several steps at once and the sequential start can stay there.
        if (r >= 2) {
            _pst_refine(D, r, m, ng, nc, maxit, trace, G, C, conv, iters)
        }
    }
    // transitions that share one q are exchangeable: order them by c_j1
    if (r >= 2) _pst_order(D, G, C)
    ssr = _pst_ssr(G, C, D, beta, e)
    V = _pst_sandwich(D, G, C, beta, e, vcetype)
    startrow = J(1, 0, .)
    for (j = 1; j <= r; j = j + 1) {
        startrow = (startrow, G[j], C[j, .])
    }
    st_matrix("__pst_b", (beta', startrow))
    st_matrix("__pst_V", V)
    st_matrix("__pst_grid", prof1)
    st_matrix("__pst_start", st0)
    st_numscalar("__pst_ssr", ssr)
    st_numscalar("__pst_ssr0", ssr0)
    st_numscalar("__pst_s2", ssr / D.n)
    st_numscalar("__pst_n", D.n)
    st_numscalar("__pst_N", D.N)
    st_numscalar("__pst_kx", D.kx)
    st_numscalar("__pst_conv", conv)
    st_numscalar("__pst_iter", iters)
    st_global("PSTRtdnames", invtokens(D.tdnames))
    st_matrix("__pst_Ti", (min(D.info[., 2] - D.info[., 1] :+ 1),
        mean(D.info[., 2] - D.info[., 1] :+ 1), max(D.info[., 2] - D.info[., 1] :+ 1)))
}

void _pst_refine(struct pst_data scalar D, real scalar r, real scalar m,
    real scalar ng, real scalar nc, real scalar maxit, real scalar trace,
    real rowvector G, real matrix C, real scalar conv, real scalar iters)
{
    real rowvector G1, best, p
    real matrix C1, prof
    real colvector beta, e
    real scalar pass, k, improved, v, vbest, cv, it
    vbest = _pst_ssr(G, C, D, beta, e)
    for (pass = 1; pass <= 3; pass = pass + 1) {
        improved = 0
        for (k = 1; k <= r; k = k + 1) {
            best = _pst_gridk(D, k, G, C, ng, nc, prof)
            // NLS only from a grid point that already lowers the SSR (the
            // refinement step of Hansen 1999 and Bai 1997 re-estimates a
            // transition only when the concentrated objective improves)
            if (min(prof[., 4]) >= vbest - 1e-9 * (1 + vbest)) continue
            G1 = G
            C1 = C
            G1[k] = best[1]
            C1[k, .] = best[|2 \ cols(best)|]
            p = _pst_nls(D, r, _pst_pack(G1, C1, D.qlo, D.qhi), maxit, trace, cv, it)
            _pst_unpack(p, m, r, D.qlo, D.qhi, G1, C1)
            iters = iters + it
            v = _pst_ssr(G1, C1, D, beta, e)
            if (v < vbest - 1e-9 * (1 + vbest)) {
                G = G1
                C = C1
                vbest = v
                conv = cv
                improved = 1
            }
        }
        if (!improved) break
    }
}

// order transitions that share the same transition variable by c_j1
void _pst_order(struct pst_data scalar D, real rowvector G, real matrix C)
{
    real scalar j, same
    real colvector o
    same = 1
    for (j = 2; j <= cols(G); j = j + 1) {
        if (D.Q[., j] != D.Q[., 1]) same = 0
    }
    if (!same) return
    o = order(C[., 1], 1)
    G = G[o']
    C = C[o, .]
}

// unpack theta of an estimated model (as in e(b))
void _pst_theta(real rowvector theta, struct pst_data scalar D, real rowvector G,
    real matrix C, real colvector beta)
{
    real scalar j, o
    beta = theta[|1 \ D.kx + D.r * D.kz|]'
    G = J(1, D.r, .)
    C = J(D.r, D.m, .)
    for (j = 1; j <= D.r; j = j + 1) {
        o = D.kx + D.r * D.kz + (j - 1) * (D.m + 1)
        G[j] = theta[o + 1]
        C[j, .] = theta[|o + 2 \ o + 1 + D.m|]
    }
}

// ---------------------------------------------------------------------------
// LM tests (6)-(8), F versions and pseudo-LRT
// returns (LMchi, p, LMF, p, HACchi, p, HACF, p, df1, df2, LRT, p)
// ---------------------------------------------------------------------------

real rowvector _pst_lm(real colvector u, real matrix Xw, real matrix Ww,
    real matrix info, real scalar s2, real scalar n)
{
    real matrix invXX, XW, M, A, Zw, Delta, zi
    real colvector wu, vi
    real scalar df1, df2, LM1, LM2, F1, F2, i, kx, N, LR

    kx = cols(Xw)
    N = rows(info)
    df1 = cols(Ww)
    df2 = n - df1 - N - kx
    invXX = invsym(cross(Xw, Xw))
    XW = cross(Xw, Ww)
    M = cross(Ww, Ww) - XW' * invXX * XW
    wu = cross(Ww, u)
    LM1 = wu' * invsym(s2 :* M) * wu
    A = (-XW' * invXX, I(df1))
    Zw = (Xw, Ww)
    Delta = J(cols(Zw), cols(Zw), 0)
    for (i = 1; i <= N; i = i + 1) {
        zi = panelsubmatrix(Zw, i, info)
        vi = cross(zi, panelsubmatrix(u, i, info))
        Delta = Delta + vi * vi'
    }
    LM2 = wu' * invsym(A * Delta * A') * wu
    F1 = LM1 * df2 / (n * df1)
    F2 = LM2 * df2 / (n * df1)
    LR = .
    if (LM1 < n) LR = -n * ln(1 - LM1 / n)
    return((LM1, chi2tail(df1, LM1), F1, Ftail(df1, df2, F1),
        LM2, chi2tail(df1, LM2), F2, Ftail(df1, df2, F2), df1, df2,
        LR, chi2tail(df1, LR)))
}

real scalar _pst_lm1(real colvector u, real matrix Xw, real matrix Ww, real scalar s2)
{
    real matrix invXX, XW
    real colvector wu
    invXX = invsym(cross(Xw, Xw))
    XW = cross(Xw, Ww)
    wu = cross(Ww, u)
    return(wu' * invsym(s2 :* (cross(Ww, Ww) - XW' * invXX * XW)) * wu)
}

// one row of a results matrix: 10 LM entries, WB p, WCB p, LRT, p
real rowvector _pst_row(real rowvector lm, real scalar pwb, real scalar pwcb)
{
    return((lm[|1 \ 10|], pwb, pwcb, lm[|11 \ 12|]))
}

real colvector _pst_weights(real scalar n, real matrix info, real scalar cluster,
    real scalar wtype)
{
    real colvector w, u, wi
    real scalar i, nn
    nn = n
    if (cluster) nn = rows(info)
    u = runiform(nn, 1)
    if (wtype == 2) {
        wi = (u :< (sqrt(5) + 1) / (2 * sqrt(5))) :* (-(sqrt(5) - 1) / 2)
        wi = wi :+ (u :>= (sqrt(5) + 1) / (2 * sqrt(5))) :* ((sqrt(5) + 1) / 2)
    }
    else if (wtype == 3) {
        wi = (u :< 1/6) :* (-sqrt(1.5))
        wi = wi :+ ((u :>= 1/6) :* (u :< 2/6)) :* (-1)
        wi = wi :+ ((u :>= 2/6) :* (u :< 3/6)) :* (-sqrt(0.5))
        wi = wi :+ ((u :>= 3/6) :* (u :< 4/6)) :* sqrt(0.5)
        wi = wi :+ ((u :>= 4/6) :* (u :< 5/6))
        wi = wi :+ (u :>= 5/6) :* sqrt(1.5)
    }
    else {
        wi = 2 :* (u :< 0.5) :- 1
    }
    if (!cluster) return(wi)
    w = J(n, 1, .)
    for (i = 1; i <= rows(info); i = i + 1) {
        w[|info[i, 1] \ info[i, 2]|] = J(info[i, 2] - info[i, 1] + 1, 1, wi[i])
    }
    return(w)
}

real scalar _pst_bootlin(real colvector u, real matrix Xw, real matrix Ww,
    real matrix info, real scalar n, real scalar B, real scalar cluster,
    real scalar wtype, real scalar LM)
{
    real matrix invXX, XW, Minv
    real colvector r, ub, wu
    real scalar b, s2b, LMb, cnt
    invXX = invsym(cross(Xw, Xw))
    XW = cross(Xw, Ww)
    Minv = invsym(cross(Ww, Ww) - XW' * invXX * XW)
    cnt = 0
    for (b = 1; b <= B; b = b + 1) {
        r = _pst_within(_pst_weights(n, info, cluster, wtype) :* u, info)
        ub = r - Xw * (invXX * cross(Xw, r))
        s2b = cross(ub, ub) / n
        wu = cross(Ww, ub)
        LMb = (wu' * Minv * wu) / s2b
        if (LM <= LMb) cnt = cnt + 1
    }
    return(cnt / B)
}

// LM test of W given a linear null (Xw), with optional bootstraps
real rowvector _pst_lmtest(real colvector yw, real matrix Xw, real matrix Ww,
    struct pst_data scalar D, real scalar Bwb, real scalar Bwcb, real scalar wtype)
{
    real colvector u
    real rowvector lm
    real scalar pwb, pwcb
    u = yw - Xw * _pst_ols(Xw, yw)
    lm = _pst_lm(u, Xw, Ww, D.info, cross(u, u) / D.n, D.n)
    pwb = .
    pwcb = .
    if (Bwb > 0) pwb = _pst_bootlin(u, Xw, Ww, D.info, D.n, Bwb, 0, wtype, lm[1])
    if (Bwcb > 0) pwcb = _pst_bootlin(u, Xw, Ww, D.info, D.n, Bwcb, 1, wtype, lm[1])
    return(_pst_row(lm, pwb, pwcb))
}

// homogeneity tests for each candidate q: cumulative order 1..maxm, the
// Terasvirta (1994) sequence and, optionally, Escribano and Jorda (1999)
void _pst_lintest(string scalar yv, string scalar xv, string scalar zv,
    string scalar qlist, string scalar idv, string scalar tv,
    string scalar touse, real scalar timefe, real scalar tdelta,
    real scalar maxm, real scalar Bwb, real scalar Bwcb, real scalar wtype,
    real scalar ej)
{
    struct pst_data scalar D
    string rowvector qs
    real colvector q
    real matrix W, R, SQ, EJ, W1, W2
    real scalar j, mm

    qs = tokens(qlist)
    D = _pst_build(yv, xv, zv, qs[1], idv, tv, touse, timefe, tdelta, 1, 1, 1)
    for (j = 1; j <= cols(qs); j = j + 1) {
        q = st_data(., qs[j], touse)
        R = J(maxm, 14, .)
        SQ = J(maxm, 14, .)
        W = J(D.n, 0, .)
        for (mm = 1; mm <= maxm; mm = mm + 1) {
            W = (W, D.Z :* (q :^ mm))
            R[mm, .] = _pst_lmtest(D.yw, D.Xw, _pst_within(W, D.info), D, Bwb, Bwcb, wtype)
            if (mm == 1) {
                SQ[mm, .] = R[mm, .]
            }
            else {
                SQ[mm, .] = _pst_lmtest(D.yw,
                    (D.Xw, _pst_within(W[|1, 1 \ D.n, cols(W) - D.kz|], D.info)),
                    _pst_within(D.Z :* (q :^ mm), D.info), D, Bwb, Bwcb, wtype)
            }
        }
        st_matrix("__pst_lin" + strofreal(j), R)
        st_matrix("__pst_seq" + strofreal(j), SQ)
        if (ej) {
            // NL4 = all four terms; FL: odd terms given even; FE: even given odd
            EJ = J(3, 14, .)
            W1 = _pst_within((D.Z :* q, D.Z :* (q :^ 3)), D.info)
            W2 = _pst_within((D.Z :* (q :^ 2), D.Z :* (q :^ 4)), D.info)
            EJ[1, .] = _pst_lmtest(D.yw, D.Xw, (W1, W2), D, Bwb, Bwcb, wtype)
            EJ[2, .] = _pst_lmtest(D.yw, (D.Xw, W2), W1, D, Bwb, Bwcb, wtype)
            EJ[3, .] = _pst_lmtest(D.yw, (D.Xw, W1), W2, D, Bwb, Bwcb, wtype)
            st_matrix("__pst_ej" + strofreal(j), EJ)
        }
    }
    st_numscalar("__pst_n", D.n)
    st_numscalar("__pst_N", D.N)
}

// ---------------------------------------------------------------------------
// evaluation tests after estimation
// ---------------------------------------------------------------------------

real matrix _pst_vmat(struct pst_data scalar D, real rowvector G, real matrix C,
    real colvector beta, real scalar rcompat)
{
    real colvector zb
    real matrix V, Dmat
    real scalar i
    if (rcompat) {
        V = (D.X, D.Z :* _pst_gf(D.Q[., 1], G[1], C[1, .], D.ft))
        zb = D.Z * beta[|D.kx + 1 \ D.kx + D.kz|]
        Dmat = J(D.n, D.N, 0)
        for (i = 1; i <= D.N; i = i + 1) {
            Dmat[|D.info[i, 1], i \ D.info[i, 2], i|] = zb[|D.info[i, 1] \ D.info[i, 2]|]
        }
        return((V, Dmat))
    }
    return(_pst_grad(D, G, C, beta, 0))
}

real matrix _pst_wmat(struct pst_data scalar D, real rowvector G, real matrix C,
    real scalar which, real scalar order, real colvector q2, real scalar rcompat,
    real scalar kxreg)
{
    real matrix base, W
    real scalar j
    if (which == 1) {
        if (rcompat) {
            base = (D.X, D.Z :* _pst_gf(D.Q[., 1], G[1], C[1, .], D.ft))
        }
        else {
            base = J(D.n, 0, .)
            if (kxreg > 0) base = D.X[|1, 1 \ D.n, kxreg|]
            for (j = 1; j <= cols(G); j = j + 1) {
                base = (base, D.Z :* _pst_gf(D.Q[., j], G[j], C[j, .], D.ft))
            }
        }
        W = J(D.n, 0, .)
        for (j = 1; j <= order; j = j + 1) {
            W = (W, base :* (D.tt :^ j))
        }
    }
    else {
        base = D.Z
        if (rcompat) base = (D.X, D.Z :* _pst_gf(D.Q[., 1], G[1], C[1, .], D.ft))
        W = J(D.n, 0, .)
        for (j = 1; j <= order; j = j + 1) {
            W = (W, base :* (q2 :^ j))
        }
    }
    return(W)
}

void _pst_evaltest(string scalar yv, string scalar xv, string scalar zv,
    string scalar qlist, string scalar q2v, string scalar idv, string scalar tv,
    string scalar touse, real scalar timefe, real scalar tdelta,
    real rowvector theta, real scalar m, real scalar r, real scalar ft,
    real scalar which, real scalar maxorder, real scalar rcompat,
    real scalar kxreg, real scalar Bwb, real scalar Bwcb, real scalar wtype,
    real scalar maxit)
{
    struct pst_data scalar D
    real colvector beta, e, q2
    real matrix Vw, Ww, R, C
    real rowvector G, lm, p0
    real scalar k, s2, pwb, pwcb

    D = _pst_build(yv, xv, zv, qlist, idv, tv, touse, timefe, tdelta, r, m, ft)
    _pst_theta(theta, D, G, C, beta)
    s2 = _pst_ssr(G, C, D, beta, e) / D.n
    q2 = J(D.n, 1, .)
    if (which == 2) q2 = st_data(., q2v, touse)
    Vw = _pst_within(_pst_vmat(D, G, C, beta, rcompat), D.info)
    p0 = _pst_pack(G, C, D.qlo, D.qhi)
    R = J(maxorder, 14, .)
    for (k = 1; k <= maxorder; k = k + 1) {
        Ww = _pst_within(_pst_wmat(D, G, C, which, k, q2, rcompat, kxreg), D.info)
        lm = _pst_lm(e, Vw, Ww, D.info, s2, D.n)
        pwb = .
        pwcb = .
        if (Bwb > 0) pwb = _pst_booteval(D, e, p0, Ww, Bwb, 0, wtype, lm[1], maxit, rcompat)
        if (Bwcb > 0) pwcb = _pst_booteval(D, e, p0, Ww, Bwcb, 1, wtype, lm[1], maxit, rcompat)
        R[k, .] = _pst_row(lm, pwb, pwcb)
    }
    st_matrix("__pst_eval", R)
}

// bootstrap of an evaluation test: data generated from the estimated PSTR,
// the PSTR re-estimated from the estimates, V rebuilt, LM_chi recomputed
real scalar _pst_booteval(struct pst_data scalar D, real colvector e,
    real rowvector p0, real matrix Ww, real scalar B, real scalar cluster,
    real scalar wtype, real scalar LM, real scalar maxit, real scalar rcompat)
{
    struct pst_data scalar Db
    real colvector fitted, bb, eb
    real matrix Vb, Cb
    real rowvector pb, Gb
    real scalar b, cnt, ssrb, cv, it
    fitted = D.yw - e
    Db = D
    cnt = 0
    for (b = 1; b <= B; b = b + 1) {
        Db.yw = fitted + _pst_within(_pst_weights(D.n, D.info, cluster, wtype) :* e, D.info)
        pb = _pst_nls(Db, D.r, p0, maxit, 0, cv, it)
        _pst_unpack(pb, D.m, D.r, D.qlo, D.qhi, Gb, Cb)
        ssrb = _pst_ssr(Gb, Cb, Db, bb, eb)
        Vb = _pst_within(_pst_vmat(Db, Gb, Cb, bb, rcompat), D.info)
        if (_pst_lm1(eb, Vb, Ww, ssrb / D.n) >= LM) cnt = cnt + 1
    }
    return(cnt / B)
}

// common transition function across regressors against regressor-specific
// (gamma_k, c_k): Demetrescu, Leppin and Reitz (2021), eq. (9), panel version
void _pst_homtrans(string scalar yv, string scalar xv, string scalar zv,
    string scalar qlist, string scalar idv, string scalar tv, string scalar touse,
    real scalar timefe, real scalar tdelta, real rowvector theta, real scalar m,
    real scalar r, real scalar ft, real scalar Bwb, real scalar Bwcb,
    real scalar wtype, real scalar maxit)
{
    struct pst_data scalar D
    real colvector beta, e, g, gg, ggg, bj
    real matrix C, Vw, Za, gc, ggc, gcc
    real rowvector G, lm, p0
    real scalar j, k, l, s2, pwb, pwcb

    D = _pst_build(yv, xv, zv, qlist, idv, tv, touse, timefe, tdelta, r, m, ft)
    _pst_theta(theta, D, G, C, beta)
    s2 = _pst_ssr(G, C, D, beta, e) / D.n
    Vw = _pst_within(_pst_vmat(D, G, C, beta, 0), D.info)
    Za = J(D.n, 0, .)
    for (j = 1; j <= r; j = j + 1) {
        _pst_gder(D.Q[., j], G[j], C[j, .], D.ft, g, gg, gc, ggg, ggc, gcc)
        bj = beta[|D.kx + (j - 1) * D.kz + 1 \ D.kx + j * D.kz|]
        for (k = 1; k <= D.kz - 1; k = k + 1) {
            Za = (Za, bj[k] :* D.Z[., k] :* gg)
            for (l = 1; l <= m; l = l + 1) {
                Za = (Za, bj[k] :* D.Z[., k] :* gc[., l])
            }
        }
    }
    Za = _pst_within(Za, D.info)
    lm = _pst_lm(e, Vw, Za, D.info, s2, D.n)
    p0 = _pst_pack(G, C, D.qlo, D.qhi)
    pwb = .
    pwcb = .
    if (Bwb > 0) pwb = _pst_booteval(D, e, p0, Za, Bwb, 0, wtype, lm[1], maxit, 0)
    if (Bwcb > 0) pwcb = _pst_booteval(D, e, p0, Za, Bwcb, 1, wtype, lm[1], maxit, 0)
    st_matrix("__pst_eval", _pst_row(lm, pwb, pwcb))
}

// first-order serial correlation: first-differenced PSTR residuals regressed on
// the differenced gradient and their own lag; under H0 the coefficient is -0.5
// (Wooldridge 2002; gradient augmentation as in Eitrheim and Terasvirta 1996)
void _pst_serial(string scalar yv, string scalar xv, string scalar zv,
    string scalar qlist, string scalar idv, string scalar tv, string scalar touse,
    real scalar timefe, real scalar tdelta, real rowvector theta, real scalar m,
    real scalar r, real scalar ft)
{
    struct pst_data scalar D
    real colvector beta, e, de, y1, sel, idx, cl, ui, b, u
    real matrix C, Vg, dV, A, XtX, meat, Ai, info2, V
    real rowvector G
    real scalar i, t, n2, k, G2, rho, se, F, lo, hi, ssr

    D = _pst_build(yv, xv, zv, qlist, idv, tv, touse, timefe, tdelta, r, m, ft)
    _pst_theta(theta, D, G, C, beta)
    ssr = _pst_ssr(G, C, D, beta, e)
    Vg = _pst_grad(D, G, C, beta, 0)
    sel = J(D.n, 1, 0)
    cl = J(D.n, 1, .)
    for (i = 1; i <= D.N; i = i + 1) {
        lo = D.info[i, 1]
        hi = D.info[i, 2]
        cl[|lo \ hi|] = J(hi - lo + 1, 1, i)
        for (t = lo + 2; t <= hi; t = t + 1) {
            if (D.tval[t] - D.tval[t - 1] == tdelta) {
                if (D.tval[t - 1] - D.tval[t - 2] == tdelta) {
                    sel[t] = 1
                }
            }
        }
    }
    idx = selectindex(sel)
    n2 = rows(idx)
    if (n2 < 10) {
        st_matrix("__pst_serial", J(1, 6, .))
        return
    }
    de = e[idx] - e[idx :- 1]
    y1 = e[idx :- 1] - e[idx :- 2]
    dV = Vg[idx, .] - Vg[idx :- 1, .]
    A = (dV, y1)
    k = cols(A)
    XtX = invsym(cross(A, A))
    b = XtX * cross(A, de)
    u = de - A * b
    info2 = panelsetup(cl[idx], 1)
    G2 = rows(info2)
    meat = J(k, k, 0)
    for (i = 1; i <= G2; i = i + 1) {
        Ai = panelsubmatrix(A, i, info2)
        ui = panelsubmatrix(u, i, info2)
        meat = meat + cross(Ai, ui) * cross(ui, Ai)
    }
    V = XtX * meat * XtX * (G2 / (G2 - 1)) * ((n2 - 1) / (n2 - k))
    rho = b[k]
    se = sqrt(V[k, k])
    F = ((rho + 0.5) / se) ^ 2
    st_matrix("__pst_serial", (rho, se, F, 1, G2 - 1, Ftail(1, G2 - 1, F)))
}

// Pesaran CD test on the PSTR residuals (pairwise overlap for unbalanced panels)
void _pst_cd(string scalar yv, string scalar xv, string scalar zv,
    string scalar qlist, string scalar idv, string scalar tv, string scalar touse,
    real scalar timefe, real scalar tdelta, real rowvector theta, real scalar m,
    real scalar r, real scalar ft)
{
    struct pst_data scalar D
    real colvector beta, e, tix, ei, ej
    real rowvector ok, G
    real matrix C, E
    real scalar i, j, Tg, Tij, rho, ssum, sumabs, sumr, npair, cd, ssr

    D = _pst_build(yv, xv, zv, qlist, idv, tv, touse, timefe, tdelta, r, m, ft)
    _pst_theta(theta, D, G, C, beta)
    ssr = _pst_ssr(G, C, D, beta, e)
    tix = (D.tval :- min(D.tval)) :/ tdelta :+ 1
    Tg = max(tix)
    E = J(D.N, Tg, .)
    for (i = 1; i <= D.N; i = i + 1) {
        E[i, tix[|D.info[i, 1] \ D.info[i, 2]|]'] = e[|D.info[i, 1] \ D.info[i, 2]|]'
    }
    ssum = 0
    sumabs = 0
    sumr = 0
    npair = 0
    for (i = 1; i <= D.N - 1; i = i + 1) {
        for (j = i + 1; j <= D.N; j = j + 1) {
            ok = (E[i, .] :< .) :* (E[j, .] :< .)
            Tij = sum(ok)
            if (Tij >= 3) {
                ei = select(E[i, .], ok)'
                ej = select(E[j, .], ok)'
                rho = cross(ei, ej) / sqrt(cross(ei, ei) * cross(ej, ej))
                if (rho < .) {
                    ssum = ssum + sqrt(Tij) * rho
                    sumabs = sumabs + abs(rho)
                    sumr = sumr + rho
                    npair = npair + 1
                }
            }
        }
    }
    cd = ssum / sqrt(npair)
    st_matrix("__pst_cd", (cd, 2 * normal(-abs(cd)), sumr / npair, sumabs / npair, npair))
}

// concentrated RSS profiles for plotting (transition jt, the others held at
// their estimates)
void _pst_profile(string scalar yv, string scalar xv, string scalar zv,
    string scalar qlist, string scalar idv, string scalar tv, string scalar touse,
    real scalar timefe, real scalar tdelta, real rowvector theta, real scalar m,
    real scalar r, real scalar ft, real scalar npts, real scalar jt)
{
    struct pst_data scalar D
    real colvector qs, b, e, beta
    real matrix out, C, C2
    real scalar k, n, cc, lg
    real rowvector G, G2
    D = _pst_build(yv, xv, zv, qlist, idv, tv, touse, timefe, tdelta, r, m, ft)
    _pst_theta(theta, D, G, C, beta)
    n = D.n
    qs = sort(D.Q[., jt], 1)
    out = J(0, 3, .)
    for (k = 1; k <= npts; k = k + 1) {
        cc = qs[max((1, min((n, ceil(n * (0.02 + 0.96 * (k - 1) / (npts - 1)))))))]
        C2 = C
        C2[jt, 1] = cc
        if (m == 2) {
            if (cc >= C[jt, 2]) C2[jt, 1] = .
        }
        if (C2[jt, 1] < .) out = out \ (cc, _pst_ssr(G, C2, D, b, e), 1)
    }
    for (k = 1; k <= npts; k = k + 1) {
        lg = ln(G[jt]) - 4 + 8 * (k - 1) / (npts - 1)
        G2 = G
        G2[jt] = exp(lg)
        out = out \ (lg, _pst_ssr(G2, C, D, b, e), 2)
    }
    st_matrix("__pst_prof", out)
}

end
