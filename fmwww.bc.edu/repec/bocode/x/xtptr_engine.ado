*! xtptr_engine 1.0.0  04dec2026
*! Mata engine for the xtptr package (extended Hansen panel threshold regression)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Mata functions defined in an ado-file are private to that file, so the other
* commands of the package call them through this program:
*     xtptr_engine _ptr_main()
*
* Step -> equation map
*   _ptr_T         within transformation (Hansen 1999 p. 348; Zhang-Zhou-Jiang 2017
*                  eq. 2.3); transform(hansen) deletes the last period of each unit
*                  as in Hansen (1999) and his joe_99 code; absorb() adds further
*                  fixed effects by alternating projections (exact when unbalanced)
*   _ptr_grid      threshold grid: Hansen's quantile grid (joe_99 code) or the
*                  distinct values between the trimming quantiles
*   _ptr_search    concentrated SSR S(gamma), Hansen (1999) eq. (7); argmin eq. (8).
*                  Columns [X, R, R*1(q<g1), ..., R*1(q<gm)] span the same space as
*                  the regime-specific blocks of eq. (2)
*   _ptr_excl      trimming of grid points next to the fixed thresholds (joe_99)
*   _ptr_seq       sequential estimation, Hansen (1999) Sec. 5, eqs. (16)-(18);
*                  Bai (1997); Gonzalo and Pitarakis (2002) Sec. 2
*   _ptr_refine    refinement / repartition, Hansen (1999) eqs. (19)-(20); Bai (1997)
*   _ptr_boottest  bootstrap F test, Hansen (1999) eqs. (12), (21); Hansen (1996);
*                  residual-vector, wild and wild cluster schemes with H0 residuals
*                  (MacKinnon and Webb 2017); weights Rademacher, Mammen (1993),
*                  Webb (2014), normal, centred Gamma(4,1/2) (Liu 1988)
*   _ptr_eta2      heteroskedasticity scale, Hansen (2000) Sec. 3.4, eq. (10), kernel
*                  with the plug-in bandwidth of his thr_est code; = HLS (2019) eq. (14)
*   _ptr_gridboot  grid bootstrap confidence set, Hidalgo, Lee and Seo (2019) Sec. 4.1
*   _ptr_ic        information criteria, Gonzalo and Pitarakis (2002) eqs. (27)-(29)
*   _ptr_kink*     panel kink model, Zhang, Zhou and Jiang (2017) eqs. (2.2)-(2.5),
*                  Thm 2.1; Hansen (2017) Algorithms 1-2

program xtptr_engine
    version 14.0
    if (`"`0'"' != "") {
        mata: `0'
    }
end

version 14.0
mata:

struct ptr_s {
    real scalar N, n, kx, kr, G, qn, transform, nabs, Nr, neff, dfa, cache, model
    real colvector y, q, gid, keep, grid, yT, rgid, qr, tv, clid
    real matrix X, R, info, rinfo, XT, RT, F0, Zc, XK
    pointer(real colvector) rowvector aperm, agid
    pointer(real matrix) rowvector ainfo
}

// ------------------------------------------------------------------ utilities
real matrix _ptr_bymean(real matrix M, real matrix info, real colvector gid)
{
    real matrix s
    real colvector cnt
    s = panelsum(M, info)
    cnt = info[., 2] - info[., 1] :+ 1
    s = s :/ cnt
    return(s[gid, .])
}

real colvector _ptr_gidx(real matrix info, real scalar N)
{
    real colvector g
    real scalar r
    g = J(N, 1, 0)
    for (r = 1; r <= rows(info); r = r + 1) {
        g[|info[r, 1] \ info[r, 2]|] = J(info[r, 2] - info[r, 1] + 1, 1, r)
    }
    return(g)
}

real matrix _ptr_T(struct ptr_s scalar S, real matrix M)
{
    real matrix W, W0, Ms
    real scalar it, k, d, sc
    W = M - _ptr_bymean(M, S.info, S.gid)
    if (S.nabs > 0) {
        sc = max(abs(M))
        if (sc <= 0 | sc >= .) sc = 1
        for (it = 1; it <= 10000; it = it + 1) {
            W0 = W
            for (k = 1; k <= S.nabs; k = k + 1) {
                Ms = W[*S.aperm[k], .]
                Ms = Ms - _ptr_bymean(Ms, *S.ainfo[k], *S.agid[k])
                W[*S.aperm[k], .] = Ms
            }
            W = W - _ptr_bymean(W, S.info, S.gid)
            d = max(abs(W - W0))
            if (d <= 1e-12 * sc) break
        }
    }
    if (S.transform == 2) W = select(W, S.keep)
    return(W)
}

// bootstrap weights: 1 Rademacher, 2 Mammen, 3 Webb, 4 normal, 5 Gamma(4,1/2)-2
real matrix _ptr_w(real scalar r, real scalar c, real scalar ws)
{
    real matrix u, v
    real scalar s5, p
    if (ws == 4) return(rnormal(r, c, 0, 1))
    if (ws == 5) return(rgamma(r, c, 4, 0.5) :- 2)
    u = runiform(r, c)
    if (ws == 2) {
        s5 = sqrt(5)
        p = (s5 + 1) / (2 * s5)
        v = (u :< p) :* (-(s5 - 1) / 2) + (u :>= p) :* ((s5 + 1) / 2)
        return(v)
    }
    if (ws == 3) {
        v = ceil(6 :* u)
        v = (v :== 1) :* (-sqrt(1.5)) + (v :== 2) :* (-1) + (v :== 3) :* (-sqrt(0.5)) /*
            */ + (v :== 4) :* sqrt(0.5) + (v :== 5) :* 1 + (v :== 6) :* sqrt(1.5)
        return(v)
    }
    return(2 :* (u :< 0.5) :- 1)
}

// ------------------------------------------------------------------ setup
void _ptr_setup(struct ptr_s scalar S, string scalar yv, string scalar xv,
                string scalar rv, string scalar qv, string scalar idv,
                string scalar tvv, string scalar touse, string scalar absv,
                string scalar clv, real scalar transform)
{
    real colvector idc, v, p, ord
    real scalar k
    string rowvector av
    real matrix A

    S.transform = transform
    S.model = 1
    S.y = st_data(., yv, touse)
    if (xv != "") S.X = st_data(., tokens(xv), touse)
    else S.X = J(rows(S.y), 0, .)
    if (rv != "") S.R = st_data(., tokens(rv), touse)
    else S.R = J(rows(S.y), 0, .)
    if (qv != "") S.q = st_data(., qv, touse)
    else S.q = J(rows(S.y), 1, 0)
    idc = st_data(., idv, touse)
    S.tv = st_data(., tvv, touse)
    S.N = rows(S.y)
    S.kx = cols(S.X)
    S.kr = cols(S.R)
    S.info = panelsetup(idc, 1)
    S.n = rows(S.info)
    S.gid = _ptr_gidx(S.info, S.N)
    S.nabs = 0
    S.dfa = 0
    if (absv != "") {
        av = tokens(absv)
        S.nabs = cols(av)
        S.aperm = J(1, S.nabs, NULL)
        S.ainfo = J(1, S.nabs, NULL)
        S.agid = J(1, S.nabs, NULL)
        for (k = 1; k <= S.nabs; k = k + 1) {
            v = st_data(., av[k], touse)
            ord = order((v, (1::S.N)), (1, 2))
            p = ord
            A = panelsetup(v[p], 1)
            S.aperm[k] = &(p[.])
            S.ainfo[k] = &(A[., .])
            S.agid[k] = &(_ptr_gidx(A, S.N))
            S.dfa = S.dfa + rows(A) - 1
        }
    }
    S.keep = J(S.N, 1, 1)
    if (transform == 2) {
        S.keep[S.info[., 2]] = J(S.n, 1, 0)
    }
    S.rgid = select(S.gid, S.keep)
    S.rinfo = panelsetup(S.rgid, 1)
    S.qr = select(S.q, S.keep)
    S.Nr = rows(S.rgid)
    S.neff = S.N - S.n - S.dfa
    if (clv != "") S.clid = select(st_data(., clv, touse), S.keep)
    else S.clid = S.rgid
    S.yT = _ptr_T(S, S.y)
    if (S.kx > 0) S.XT = _ptr_T(S, S.X)
    else S.XT = J(S.Nr, 0, .)
    if (S.kr > 0) S.RT = _ptr_T(S, S.R)
    else S.RT = J(S.Nr, 0, .)
    S.F0 = (S.XT, S.RT)
    S.cache = 0
}

void _ptr_grid(struct ptr_s scalar S, real scalar qn, real scalar trim)
{
    real colvector dd, sq, ix, qs
    real scalar nd, qnt, K, lo, hi, lq, hq
    dd = uniqrows(S.q)
    nd = rows(dd)
    if (qn > 0) {
        qnt = qn * trim
        K = floor(qn - 2 * qnt + 1e-9)
        sq = trim :+ (0::K) :* (1 / qn)
        ix = floor(sq :* nd)
        ix = ix :* (ix :>= 1) + (ix :< 1)
        ix = ix :* (ix :<= nd) + nd :* (ix :> nd)
        S.grid = dd[ix]
        S.qn = qn
    }
    else {
        qs = sort(S.q, 1)
        lq = ceil(trim * S.N)
        if (lq < 1) lq = 1
        hq = floor((1 - trim) * S.N)
        if (hq < lq) hq = lq
        lo = qs[lq]
        hi = qs[hq]
        S.grid = select(dd, (dd :>= lo) :& (dd :<= hi))
        S.qn = nd
    }
    S.G = rows(S.grid)
    S.cache = 0
}

void _ptr_buildcache(struct ptr_s scalar S)
{
    real scalar g
    S.cache = 0
    if (S.Nr * S.kr * S.G > 1.5e7) return
    S.Zc = J(S.Nr, S.kr * S.G, .)
    for (g = 1; g <= S.G; g = g + 1) {
        S.Zc[., ((g - 1) * S.kr + 1)..(g * S.kr)] = _ptr_Zraw(S, g)
    }
    S.cache = 1
}

real matrix _ptr_Zraw(struct ptr_s scalar S, real scalar g)
{
    real colvector u
    if (S.model == 2) {
        // kink: T((x - g)_+); T((x - g)_-) = T(x) - T((x - g)_+)
        u = S.q :- S.grid[g]
        return(_ptr_T(S, u :* (u :> 0)))
    }
    return(_ptr_T(S, S.R :* (S.q :< S.grid[g])))
}

real matrix _ptr_Z(struct ptr_s scalar S, real scalar g)
{
    if (S.cache) return(S.Zc[., ((g - 1) * S.kr + 1)..(g * S.kr)])
    return(_ptr_Zraw(S, g))
}

real rowvector _ptr_drop(real rowvector fix, real scalar j)
{
    real rowvector o
    real scalar k
    o = J(1, 0, .)
    for (k = 1; k <= cols(fix); k = k + 1) {
        if (k != j) o = (o, fix[k])
    }
    return(o)
}

real matrix _ptr_F(struct ptr_s scalar S, real rowvector fix)
{
    real matrix Fm
    real scalar j
    Fm = S.F0
    for (j = 1; j <= cols(fix); j = j + 1) {
        Fm = (Fm, _ptr_Z(S, fix[j]))
    }
    return(Fm)
}

real colvector _ptr_excl(struct ptr_s scalar S, real rowvector fix, real scalar trim)
{
    real colvector ex, i
    real scalar j, nn, qnt
    ex = J(S.G, 1, 0)
    if (cols(fix) == 0) return(ex)
    qnt = S.qn * trim
    i = (1::S.G)
    for (j = 1; j <= cols(fix); j = j + 1) {
        if (fix[j] < 1) continue
        nn = sum(S.grid :< S.grid[fix[j]])
        // GAUSS/MATLAB joe_99 code: exclude nn - qnt < i <= nn + qnt
        ex = ex :| ((i :> nn - qnt) :& (i :<= nn + qnt))
    }
    return(ex)
}

// ------------------------------------------------------------------ search
void _ptr_search(struct ptr_s scalar S, real matrix Y, real matrix Fm,
                 real colvector ex, real rowvector best, real rowvector bidx,
                 real matrix prof, real scalar want)
{
    real matrix FFi, PY, Z, Zt, A, Ai, b
    real rowvector S0, sg, sel
    real scalar g, B, zs
    B = cols(Y)
    FFi = invsym(cross(Fm, Fm))
    PY = Y - Fm * (FFi * cross(Fm, Y))
    S0 = colsum(PY :* PY)
    best = J(1, B, .)
    bidx = J(1, B, 0)
    if (want) prof = J(S.G, B, .)
    for (g = 1; g <= S.G; g = g + 1) {
        if (ex[g]) continue
        Z = _ptr_Z(S, g)
        zs = max(colsum(Z :* Z))
        if (zs <= 0) continue
        Zt = Z - Fm * (FFi * cross(Fm, Z))
        A = cross(Zt, Zt)
        if (min(diagonal(A)) <= 1e-10 * zs) continue
        Ai = invsym(A)
        b = cross(Zt, PY)
        sg = S0 - colsum(b :* (Ai * b))
        if (want) prof[g, .] = sg
        sel = selectindex(sg :< best)
        if (length(sel) > 0) {
            best[sel] = sg[sel]
            bidx[sel] = J(1, length(sel), g)
        }
    }
}

real scalar _ptr_ssr(struct ptr_s scalar S, real rowvector fix)
{
    real matrix Fm
    real colvector e
    Fm = _ptr_F(S, fix)
    e = S.yT - Fm * (invsym(cross(Fm, Fm)) * cross(Fm, S.yT))
    return(cross(e, e))
}

void _ptr_seq(struct ptr_s scalar S, real matrix Y, real scalar m, real scalar trimm,
              real matrix ssr, real matrix idx)
{
    real matrix FFi, PY, keys, uk, Fm, prof
    real rowvector best, bidx, fx, sel
    real colvector ex
    real scalar B, s, u
    best = J(1, 0, .)
    bidx = J(1, 0, .)
    prof = J(0, 0, .)
    B = cols(Y)
    ssr = J(B, m + 1, .)
    idx = J(B, m, 0)
    FFi = invsym(cross(S.F0, S.F0))
    PY = Y - S.F0 * (FFi * cross(S.F0, Y))
    ssr[., 1] = colsum(PY :* PY)'
    if (m < 1) return
    _ptr_search(S, Y, S.F0, J(S.G, 1, 0), best, bidx, prof, 0)
    ssr[., 2] = best'
    idx[., 1] = bidx'
    for (s = 2; s <= m; s = s + 1) {
        keys = idx[., 1..(s - 1)]
        uk = uniqrows(keys)
        for (u = 1; u <= rows(uk); u = u + 1) {
            sel = selectindex((rowsum(keys :== uk[u, .]) :== (s - 1))')
            fx = uk[u, .]
            Fm = _ptr_F(S, fx)
            ex = _ptr_excl(S, fx, trimm)
            _ptr_search(S, Y[., sel], Fm, ex, best, bidx, prof, 0)
            ssr[sel', s + 1] = best'
            idx[sel', s] = bidx'
        }
    }
}

real rowvector _ptr_refine(struct ptr_s scalar S, real rowvector fix0, real scalar trim,
                           real scalar maxit)
{
    real rowvector fix, oth, best, bidx
    real matrix Fm, prof
    real colvector ex
    real scalar it, j, ch, m
    best = J(1, 0, .)
    bidx = J(1, 0, .)
    prof = J(0, 0, .)
    fix = fix0
    m = cols(fix)
    if (m < 2) return(fix)
    for (it = 1; it <= maxit; it = it + 1) {
        ch = 0
        for (j = 1; j <= m; j = j + 1) {
            oth = _ptr_drop(fix, j)
            Fm = _ptr_F(S, oth)
            ex = _ptr_excl(S, oth, trim)
            _ptr_search(S, S.yT, Fm, ex, best, bidx, prof, 0)
            if (bidx[1] >= 1 & bidx[1] != fix[j]) {
                fix[j] = bidx[1]
                ch = 1
            }
        }
        if (!ch) break
    }
    return(fix)
}

// profile S(gamma_j | others) over the grid (missing where excluded)
real colvector _ptr_profile(struct ptr_s scalar S, real rowvector fix, real scalar j,
                            real scalar trim)
{
    real rowvector oth, best, bidx
    real matrix Fm, prof
    real colvector ex
    best = J(1, 0, .)
    bidx = J(1, 0, .)
    prof = J(0, 0, .)
    oth = _ptr_drop(fix, j)
    Fm = _ptr_F(S, oth)
    ex = _ptr_excl(S, oth, trim)
    _ptr_search(S, S.yT, Fm, ex, best, bidx, prof, 1)
    return(prof)
}

// regime-specific design for the reported coefficients
real matrix _ptr_regdesign(struct ptr_s scalar S, real rowvector fix)
{
    real colvector gs, d, dprev
    real matrix D
    real scalar j, m
    m = cols(fix)
    gs = sort(S.grid[fix'], 1)
    D = S.XT
    dprev = J(S.N, 1, 0)
    for (j = 1; j <= m; j = j + 1) {
        d = (S.q :< gs[j])
        D = (D, _ptr_T(S, S.R :* (d - dprev)))
        dprev = d
    }
    D = (D, _ptr_T(S, S.R :* (1 :- dprev)))
    return(D)
}

void _ptr_vce(struct ptr_s scalar S, real matrix D, real colvector e, real scalar vce,
              real matrix V)
{
    real matrix Di, M, info, se
    real colvector o, c
    real scalar k, s2, Gc, fac
    k = cols(D)
    Di = invsym(cross(D, D))
    if (vce == 2) {
        M = cross(D, e :* e, D)
        V = Di * M * Di
        return
    }
    if (vce == 3) {
        o = order(S.clid, 1)
        c = S.clid[o]
        info = panelsetup(c, 1)
        se = panelsum(D[o, .] :* e[o], info)
        Gc = rows(info)
        fac = (Gc / (Gc - 1)) * ((S.Nr - 1) / (S.Nr - k))
        V = fac * Di * cross(se, se) * Di
        return
    }
    s2 = cross(e, e) / (S.Nr - S.n - S.dfa - k)
    V = s2 * Di
}

// ------------------------------------------------------------------ eta^2 / xi
// Hansen (2000) Sec. 3.4 kernel estimator with the plug-in bandwidth of his
// thr_est code; returns g2/g1 = sigma^2 * eta^2 (so LR_het = (S - Smin)/(g2/g1))
real scalar _ptr_eta(real colvector q, real colvector r1, real colvector e,
                     real scalar qhat)
{
    real colvector u, u2, r2, kh, eps, m1
    real matrix qx
    real scalar n, sigq, hb, f, df, sige, g1, g2, den
    n = rows(q)
    r2 = r1 :* (e :* e)
    qx = (J(n, 1, 1), q, q :* q)
    m1 = invsym(cross(qx, qx)) * cross(qx, r1)
    sigq = sqrt(mean((q :- mean(q)) :^ 2))
    hb = 2.344 * sigq / (n ^ 0.2)
    u = (qhat :- q) / hb
    u2 = u :* u
    f = mean((1 :- u2) :* (u2 :<= 1)) * (0.75 / hb)
    df = -mean(-u :* (u2 :<= 1)) * (1.5 / (hb * hb))
    eps = r1 - qx * m1
    sige = cross(eps, eps) / (n - 3)
    den = 4 * f * ((m1[3] + (m1[2] + 2 * m1[3] * qhat) * df / f) ^ 2)
    hb = .
    if (den > 0 & den < .) hb = sige / den
    g1 = .
    g2 = .
    if (hb > 0 & hb < .) {
        u2 = ((qhat :- q) / hb) :^ 2
        kh = ((1 :- u2) :* 0.75 / hb) :* (u2 :<= 1)
        g1 = mean(kh :* r1)
        g2 = mean(kh :* r2)
    }
    if (!(g1 > 0 & g1 < . & g2 < .)) {
        // fall back on Hansen's quadratic regression estimator (nonpar = 1)
        g1 = (1, qhat, qhat * qhat) * m1
        g2 = (1, qhat, qhat * qhat) * (invsym(cross(qx, qx)) * cross(qx, r2))
    }
    if (!(g1 > 0 & g2 > 0 & g1 < . & g2 < .)) return(.)
    return(g2 / g1)
}

// delta' x for threshold j of a fitted regime model (coefficients bR: kr x (m+1))
real colvector _ptr_dx(struct ptr_s scalar S, real matrix bR, real scalar j)
{
    return(S.RT * (bR[., j + 1] - bR[., j]))
}

// ------------------------------------------------------------------ bootstrap F
// H0 = model with the m-1 thresholds fix0 (grid indices); statistic F_m
real colvector _ptr_boottest(struct ptr_s scalar S, real rowvector fix0, real scalar m,
                             real scalar trimm, real scalar B, real scalar bs,
                             real scalar ws, real scalar showlog)
{
    real matrix Fm, Yb, W, ssr, idx
    real colvector yh, e0, Fb, rows_, u
    real scalar blk, b0, b1, nb, Tr, i
    ssr = J(0, 0, .)
    idx = J(0, 0, .)
    Fm = _ptr_F(S, fix0)
    yh = Fm * (invsym(cross(Fm, Fm)) * cross(Fm, S.yT))
    e0 = S.yT - yh
    Fb = J(B, 1, .)
    blk = floor(2e7 / S.Nr)
    if (blk < 1) blk = 1
    if (blk > 200) blk = 200
    Tr = S.rinfo[1, 2] - S.rinfo[1, 1] + 1
    for (b0 = 1; b0 <= B; b0 = b0 + blk) {
        b1 = b0 + blk - 1
        if (b1 > B) b1 = B
        nb = b1 - b0 + 1
        if (bs == 1) {
            Yb = J(S.Nr, nb, .)
            for (i = 1; i <= nb; i = i + 1) {
                u = ceil(runiform(S.n, 1) :* S.n)
                rows_ = vec(J(1, S.n, (1::Tr)) :+ J(Tr, 1, (u' :- 1) :* Tr))
                Yb[., i] = yh + e0[rows_]
            }
        }
        else if (bs == 2) {
            W = _ptr_w(S.N, nb, ws)
            Yb = yh :+ _ptr_T(S, e0 :* W)
        }
        else {
            W = _ptr_w(S.n, nb, ws)
            if (S.nabs == 0 & S.transform == 1) Yb = yh :+ e0 :* W[S.gid, .]
            else Yb = yh :+ _ptr_T(S, e0 :* W[S.gid, .])
        }
        _ptr_seq(S, Yb, m, trimm, ssr, idx)
        Fb[b0..b1] = (ssr[., m] - ssr[., m + 1]) :/ (ssr[., m + 1] :/ S.neff)
        if (showlog) {
            printf("{txt}.")
            displayflush()
        }
    }
    return(Fb)
}

// ------------------------------------------------------------------ CI helpers
real rowvector _ptr_ciset(real colvector grid, real colvector stat, real colvector crit)
{
    real colvector in, gi
    real scalar g, pieces, prev, lo, hi
    in = (stat :< crit) :& (stat :< .)
    if (sum(in) == 0) return((., ., 0))
    gi = select(grid, in)
    lo = min(gi)
    hi = max(gi)
    pieces = 0
    prev = 0
    for (g = 1; g <= rows(in); g = g + 1) {
        if (stat[g] >= .) continue
        if (in[g] & !prev) pieces = pieces + 1
        prev = in[g]
    }
    return((lo, hi, pieces))
}

// grid bootstrap (HLS 2019 Sec. 4.1), panel adaptation: eta drawn per unit
real colvector _ptr_gridboot(struct ptr_s scalar S, real rowvector fix, real scalar j,
                             real scalar trim, real scalar Bg, real scalar np,
                             real scalar ws, real scalar level, real matrix GB)
{
    real rowvector oth, best, bidx
    real matrix Fo, Fl, Yb, prof, D, bR, Fg, W
    real colvector ex, al, e, valid, pts, Fq, st, eb, crit
    real scalar l, gl, b, k, nv, gb, ssr1, gi, kk
    best = J(1, 0, .)
    bidx = J(1, 0, .)
    prof = J(0, 0, .)
    oth = _ptr_drop(fix, j)
    Fo = _ptr_F(S, oth)
    ex = _ptr_excl(S, oth, trim)
    // step 1: LSE at gamma-hat (cumulative parametrisation, column of threshold j last)
    Fl = (Fo, _ptr_Z(S, fix[j]))
    al = invsym(cross(Fl, Fl)) * cross(Fl, S.yT)
    e = S.yT - Fl * al
    // candidate points: np equally spaced (in index) over the admissible grid
    valid = selectindex(!ex)
    nv = rows(valid)
    if (np > nv) np = nv
    pts = valid[round(1 :+ (0::(np - 1)) :* ((nv - 1) / max((np - 1, 1))))]
    pts = uniqrows(pts)
    np = rows(pts)
    Fq = J(np, 1, .)
    kk = cols(Fl)
    for (l = 1; l <= np; l = l + 1) {
        gl = pts[l]
        Fg = (Fo, _ptr_Z(S, gl))
        // step 2: y* = alpha-hat' x(gamma_l) + e * eta (eta per unit)
        W = _ptr_w(S.n, Bg, ws)
        Yb = (Fg * al) :+ e :* W[S.rgid, .]
        // step 3: LSE on y*
        _ptr_search(S, Yb, Fo, ex, best, bidx, prof, 1)
        // step 4: QLR* and xi*
        st = J(Bg, 1, .)
        for (b = 1; b <= Bg; b = b + 1) {
            gb = bidx[b]
            if (gb < 1) continue
            D = (Fo, _ptr_Z(S, gb))
            bR = invsym(cross(D, D)) * cross(D, Yb[., b])
            eb = Yb[., b] - D * bR
            ssr1 = cross(eb, eb)
            k = _ptr_eta(S.qr, (S.RT * bR[(kk - S.kr + 1)..kk]) :^ 2, eb, S.grid[gb])
            if (k >= . | k <= 0) continue
            st[b] = S.neff * (prof[gl, b] - ssr1) / ssr1 / (k / (ssr1 / S.neff))
        }
        st = select(st, st :< .)
        if (rows(st) > 0) {
            st = sort(st, 1)
            Fq[l] = st[ceil(level * rows(st))]
        }
    }
    GB = (S.grid[pts], Fq)
    // interpolate F*(s|gamma) over the grid
    crit = J(S.G, 1, .)
    for (gi = 1; gi <= S.G; gi = gi + 1) {
        if (ex[gi]) continue
        crit[gi] = _ptr_interp(S.grid[pts], Fq, S.grid[gi])
    }
    return(crit)
}

real scalar _ptr_interp(real colvector x, real colvector y, real scalar x0)
{
    real colvector ok, xx, yy
    real scalar i, n
    ok = (y :< .)
    xx = select(x, ok)
    yy = select(y, ok)
    n = rows(xx)
    if (n == 0) return(.)
    if (n == 1 | x0 <= xx[1]) return(yy[1])
    if (x0 >= xx[n]) return(yy[n])
    for (i = 2; i <= n; i = i + 1) {
        if (x0 <= xx[i]) {
            if (xx[i] == xx[i - 1]) return(yy[i])
            return(yy[i - 1] + (yy[i] - yy[i - 1]) * (x0 - xx[i - 1]) / (xx[i] - xx[i - 1]))
        }
    }
    return(yy[n])
}

// ------------------------------------------------------------------ main (jump model)
void _ptr_main(string scalar yv, string scalar xv, string scalar rv, string scalar qv,
               string scalar idv, string scalar tvv, string scalar touse,
               string scalar absv, string scalar clv)
{
    struct ptr_s scalar S
    real rowvector opt, trims, reps, fix, best, bidx, cs, fixm
    real matrix thr, Ft, IC, prof, D, V, bR, models, Fb, regs, GB, ssrs
    real colvector b, e, pr, lrs, crit, Fbs, ord, tu, rg, inT
    real scalar transform, thnum, sel, maxth, gridn, bs, ws, seed, cim, level
    real scalar vce, refine, showlog, sig, gbreps, gbpts, mfit, m, j, cval, i
    real scalar ssr0, ssrm, k, mhat, mtest, Bm, xihat, et, smin
    V = J(0, 0, .)
    best = J(1, 0, .)
    bidx = J(1, 0, .)
    prof = J(0, 0, .)

    opt = st_matrix("__ptr_opt")
    trims = st_matrix("__ptr_trim")
    reps = st_matrix("__ptr_reps")
    transform = opt[1]
    thnum = opt[2]
    sel = opt[3]
    maxth = opt[4]
    gridn = opt[5]
    bs = opt[6]
    ws = opt[7]
    seed = opt[8]
    cim = opt[9]
    level = opt[10] / 100
    vce = opt[11]
    refine = opt[12]
    showlog = opt[13]
    sig = opt[14]
    gbreps = opt[15]
    gbpts = opt[16]

    _ptr_setup(S, yv, xv, rv, qv, idv, tvv, touse, absv, clv, transform)
    if (bs == 1) {
        if (min(S.rinfo[., 2] - S.rinfo[., 1]) != max(S.rinfo[., 2] - S.rinfo[., 1])) {
            errprintf("bootstrap(resid) resamples whole residual vectors and needs a balanced panel;\n")
            errprintf("use bootstrap(wildcluster) or bootstrap(wild)\n")
            exit(459)
        }
    }
    _ptr_grid(S, gridn, trims[1])
    if (S.G < 2) {
        errprintf("the threshold grid has fewer than 2 points\n")
        exit(459)
    }
    _ptr_buildcache(S)
    if (seed < .) rseed(seed)

    mfit = thnum
    if (sel > 0) mfit = maxth
    // sequential estimation with refinement for m = 1..mfit
    models = J(mfit, mfit, 0)
    ssrs = J(mfit + 1, 1, .)
    ssrs[1] = _ptr_ssr(S, J(1, 0, .))
    fix = J(1, 0, .)
    if (showlog) printf("{txt}Estimating thresholds:")
    for (m = 1; m <= mfit; m = m + 1) {
        Fb = _ptr_F(S, fix)
        _ptr_search(S, S.yT, Fb, _ptr_excl(S, fix, trims[m]), best, bidx, prof, 0)
        if (bidx[1] < 1) {
            errprintf("no admissible grid point left for threshold %f; reduce trim() or thnum()\n", m)
            exit(459)
        }
        fix = (fix, bidx[1])
        if (refine) fix = _ptr_refine(S, fix, trims[m], 10)
        models[m, 1..m] = fix
        ssrs[m + 1] = _ptr_ssr(S, fix)
        if (showlog) {
            printf("{txt} %f", m)
            displayflush()
        }
    }
    if (showlog) printf("\n")

    // tests F_m, m = 1..mtest
    mtest = mfit
    Ft = J(mtest, 7, .)
    st_matrix("__ptr_Fb", J(0, 0, .))
    for (m = 1; m <= mtest; m = m + 1) {
        if (m == 1) fixm = J(1, 0, .)
        else fixm = models[m - 1, 1..(m - 1)]
        // observed F_m: (S_{m-1} - S_m(search given the m-1 model)) / sigma2
        Fb = _ptr_F(S, fixm)
        _ptr_search(S, S.yT, Fb, _ptr_excl(S, fixm, trims[m]), best, bidx, prof, 0)
        ssr0 = ssrs[m]
        ssrm = best[1]
        Ft[m, 1] = (ssr0 - ssrm) / (ssrm / S.neff)
        Bm = reps[m]
        Ft[m, 7] = Bm
        Ft[m, 6] = ssrm
        if (Bm > 0) {
            if (showlog) printf("{txt}Bootstrap test for %f threshold(s) (%f replications) ", m, Bm)
            Fbs = _ptr_boottest(S, fixm, m, trims[m], Bm, bs, ws, showlog)
            if (showlog) printf("\n")
            Ft[m, 2] = mean(Fbs :> Ft[m, 1])
            ord = sort(Fbs, 1)
            Ft[m, 3] = ord[ceil(0.90 * Bm)]
            Ft[m, 4] = ord[ceil(0.95 * Bm)]
            Ft[m, 5] = ord[ceil(0.99 * Bm)]
            st_matrix("__ptr_bootF" + strofreal(m), Fbs)
            if (sel == 1 & Ft[m, 2] >= sig) {
                mtest = m
                break
            }
        }
    }
    Ft = Ft[1..mtest, .]

    // information criteria (GP 2002 eq. 27), m = 0..mfit
    IC = J(mfit + 1, 7, .)
    for (m = 0; m <= mfit; m = m + 1) {
        IC[m + 1, 1] = m
        IC[m + 1, 2] = ssrs[m + 1]
        IC[m + 1, 3] = ln(ssrs[m + 1] / S.neff)
        IC[m + 1, 4] = IC[m + 1, 3] + ln(S.neff) * S.kr * (m + 1) / S.neff
        IC[m + 1, 5] = IC[m + 1, 3] + 2 * S.kr * (m + 1) / S.neff
        IC[m + 1, 6] = IC[m + 1, 3] + 2 * ln(ln(S.neff)) * S.kr * (m + 1) / S.neff
        IC[m + 1, 7] = IC[m + 1, 3] + 2 * ln(S.neff) * S.kr * (m + 1) / S.neff
    }
    IC = (IC, IC[., 3] :+ 3 * ln(S.neff) * S.kr * (IC[., 1] :+ 1) / S.neff)

    // selected number of thresholds
    mhat = thnum
    if (sel == 1) {
        mhat = 0
        for (m = 1; m <= rows(Ft); m = m + 1) {
            if (Ft[m, 2] < sig) mhat = m
            else break
        }
    }
    else if (sel >= 2) {
        k = sel + 2
        mhat = 0
        for (m = 1; m <= mfit; m = m + 1) {
            if (IC[m + 1, k] < IC[mhat + 1, k]) mhat = m
        }
    }
    st_numscalar("__ptr_mhat", mhat)

    // final model
    if (mhat > 0) fix = models[mhat, 1..mhat]
    else fix = J(1, 0, .)
    // sort thresholds ascending
    if (mhat > 0) {
        ord = order(S.grid[fix'], 1)
        fix = fix[ord']
    }
    D = _ptr_regdesign(S, fix)
    b = invsym(cross(D, D)) * cross(D, S.yT)
    e = S.yT - D * b
    _ptr_vce(S, D, e, vce, V)
    st_matrix("__ptr_b", b')
    st_matrix("__ptr_V", (V + V') / 2)
    st_numscalar("__ptr_rss", cross(e, e))
    st_numscalar("__ptr_N", S.N)
    st_numscalar("__ptr_Nr", S.Nr)
    st_numscalar("__ptr_n", S.n)
    st_numscalar("__ptr_neff", S.neff)
    st_numscalar("__ptr_G", S.G)
    st_numscalar("__ptr_dfa", S.dfa)
    st_numscalar("__ptr_df_r", S.Nr - S.n - S.dfa - cols(D))
    st_numscalar("__ptr_cache", S.cache)

    // threshold confidence sets
    thr = J(mhat, 7, .)
    cval = -2 * ln(1 - sqrt(level))
    if (mhat > 0) bR = rowshape(b[(S.kx + 1)..rows(b)], mhat + 1)'
    for (j = 1; j <= mhat; j = j + 1) {
        pr = _ptr_profile(S, fix, j, trims[mhat])
        smin = min(pr)
        lrs = S.neff :* (pr :/ smin :- 1)
        crit = J(S.G, 1, cval)
        xihat = 1
        if (cim >= 2) {
            et = _ptr_eta(S.qr, _ptr_dx(S, bR, j) :^ 2, e, S.grid[fix[j]])
            if (et < . & et > 0) xihat = et / (smin / S.neff)
            lrs = lrs :/ xihat
        }
        GB = J(0, 2, .)
        if (cim == 3) {
            crit = _ptr_gridboot(S, fix, j, trims[mhat], gbreps, gbpts, ws, level, GB)
            st_matrix("__ptr_GB" + strofreal(j), GB)
        }
        cs = _ptr_ciset(S.grid, lrs, crit)
        thr[j, .] = (S.grid[fix[j]], cs, smin, xihat, fix[j])
        st_matrix("__ptr_LR" + strofreal(j), (S.grid, lrs, crit))
    }
    // regime shares by period (regime 1: q < gamma_1; regime j+1: q >= gamma_j)
    tu = uniqrows(S.tv)
    regs = J(rows(tu), mhat + 2, .)
    rg = J(S.N, 1, 1)
    for (j = 1; j <= mhat; j = j + 1) {
        rg = rg + (S.q :>= S.grid[fix[j]])
    }
    for (i = 1; i <= rows(tu); i = i + 1) {
        inT = (S.tv :== tu[i])
        regs[i, 1] = tu[i]
        for (j = 1; j <= mhat + 1; j = j + 1) {
            regs[i, j + 1] = sum(inT :& (rg :== j)) / sum(inT)
        }
    }
    st_matrix("__ptr_regs", regs)
    st_matrix("__ptr_thr", thr)
    st_matrix("__ptr_Ft", Ft)
    st_matrix("__ptr_IC", IC)
    st_matrix("__ptr_grid", S.grid)
}


// ------------------------------------------------------------------ kink model
// design at grid point g: (T((x-g)_-), T((x-g)_+), XT)
real matrix _ptr_kD(struct ptr_s scalar S, real scalar g)
{
    real matrix Zp
    Zp = _ptr_Z(S, g)
    return((S.RT - Zp, Zp, S.XT))
}

// sandwich pieces for theta = (b-, b+, b2, gamma), vectorised over the columns of Y.
// Returns Wald statistics for H0: b+ = b- (ZZJ 2017 eq. 2.5) in W, SSR in ssr,
// and (B = 1) the full covariance matrix in V and coefficients in bt.
void _ptr_kwald(struct ptr_s scalar S, real matrix D, real colvector im, real colvector ip,
                real matrix Y, real scalar vce, real rowvector W, real rowvector ssr,
                real matrix V, real matrix bt)
{
    real matrix Ai, E, Hg, DH, DD, Sall, G, Sm, Gi, Ds, Es, info
    real rowvector bm, bp, HH, iem, iep, s2
    real colvector o
    real scalar k, kt, B, b, j, l, fac, nc, v
    real rowvector ev
    pointer(real matrix) rowvector P
    k = cols(D)
    kt = k + 1
    B = cols(Y)
    DD = cross(D, D)
    Ai = invsym(DD)
    bt = Ai * cross(D, Y)
    E = Y - D * bt
    ssr = colsum(E :* E)
    bm = bt[1, .]
    bp = bt[2, .]
    Hg = -(im * bm + ip * bp)
    DH = -(cross(D, im) * bm + cross(D, ip) * bp)
    HH = colsum(Hg :* Hg)
    iem = cross(im, E)
    iep = cross(ip, E)
    // score contributions
    P = J(1, kt, NULL)
    if (vce == 3) {
        o = order(S.clid, 1)
        info = panelsetup(S.clid[o], 1)
        nc = rows(info)
        Es = E[o, .]
        Ds = D[o, .]
        for (j = 1; j <= k; j = j + 1) {
            P[j] = &(panelsum(Ds[., j] :* Es, info))
        }
        P[kt] = &(panelsum(Hg[o, .] :* Es, info))
        fac = (nc / (nc - 1)) * ((S.Nr - 1) / (S.Nr - kt))
    }
    else if (vce == 2) {
        for (j = 1; j <= k; j = j + 1) {
            P[j] = &(D[., j] :* E)
        }
        P[kt] = &(Hg :* E)
        fac = S.Nr / (S.Nr - S.n - S.dfa - kt)
    }
    else {
        s2 = ssr :/ (S.Nr - S.n - S.dfa - kt)
        fac = 1
    }
    Sall = J(kt * kt, B, 0)
    if (vce == 2 | vce == 3) {
        for (j = 1; j <= kt; j = j + 1) {
            for (l = j; l <= kt; l = l + 1) {
                Sall[(j - 1) * kt + l, .] = fac :* colsum((*P[j]) :* (*P[l]))
                Sall[(l - 1) * kt + j, .] = Sall[(j - 1) * kt + l, .]
            }
        }
    }
    W = J(1, B, .)
    for (b = 1; b <= B; b = b + 1) {
        G = J(kt, kt, 0)
        G[1..k, 1..k] = DD
        G[1..k, kt] = DH[., b]
        G[1, kt] = G[1, kt] + iem[b]
        G[2, kt] = G[2, kt] + iep[b]
        G[kt, 1..k] = G[1..k, kt]'
        G[kt, kt] = HH[b]
        if (vce == 1) {
            Sm = G
            Sm[1, kt] = DH[1, b]
            Sm[2, kt] = DH[2, b]
            Sm[kt, 1] = Sm[1, kt]
            Sm[kt, 2] = Sm[2, kt]
            Sm = s2[b] :* Sm
        }
        else {
            Sm = rowshape(Sall[., b], kt)
        }
        Gi = invsym(G)
        V = Gi * Sm * Gi
        v = V[1, 1] + V[2, 2] - 2 * V[1, 2]
        // W(gamma) only where G_N(theta(gamma)) is positive definite, so that
        // V = G^-1 S G^-1 is a valid variance (ZZJ 2017, Assumption 6); away
        // from gamma-hat the Hessian in gamma can be indefinite under H0
        ev = symeigenvalues((G + G') / 2)
        if (min(ev) > 1e-10 * max(abs(ev)) & v > 0 & v < .) W[b] = (bp[b] - bm[b]) ^ 2 / v
    }
}

void _ptr_kgrid(struct ptr_s scalar S, real scalar qn, real scalar trim, real rowvector rng)
{
    real colvector qs
    real scalar lo, hi, lq, hq
    if (cols(rng) == 2) {
        lo = rng[1]
        hi = rng[2]
    }
    else {
        qs = sort(S.q, 1)
        lq = ceil(trim * S.N)
        if (lq < 1) lq = 1
        hq = floor((1 - trim) * S.N)
        if (hq < lq) hq = lq
        lo = qs[lq]
        hi = qs[hq]
    }
    if (qn < 2) qn = 400
    S.grid = lo :+ (0::(qn - 1)) :* ((hi - lo) / (qn - 1))
    S.G = rows(S.grid)
    S.qn = qn
    S.cache = 0
}

void _ptr_kmain(string scalar yv, string scalar xv, string scalar qv, string scalar idv,
                string scalar tvv, string scalar touse, string scalar absv, string scalar clv)
{
    struct ptr_s scalar S
    real rowvector opt, trims, reps, rng, W, ssr, Wb, Fb, Wmax, Smin, S0b, Sg, Cstar
    real matrix V, bt, D, Yb, Y2, Wall, Fall, Vh, kf, bth, tmp, W5
    real colvector im, ip, yh0, e0, e1, yh1, Fn, srt, xs, gr, fit, crit, cs
    real scalar g, gi, B, bs, ws, seed, cim, level, vce, showlog, k, b0, b1, nb, blk
    real scalar supW, supF, ssr0, smin, cval, kt, ghat, i, x0, sf
    W = J(1, 0, .)
    ssr = J(1, 0, .)
    V = J(0, 0, .)
    bt = J(0, 0, .)
    Vh = J(0, 0, .)
    bth = J(0, 0, .)

    opt = st_matrix("__ptr_opt")
    trims = st_matrix("__ptr_trim")
    reps = st_matrix("__ptr_reps")
    rng = st_matrix("__ptr_krange")
    bs = opt[6]
    ws = opt[7]
    seed = opt[8]
    cim = opt[9]
    level = opt[10] / 100
    vce = opt[11]
    showlog = opt[13]

    _ptr_setup(S, yv, xv, qv, qv, idv, tvv, touse, absv, clv, opt[1])
    S.model = 2
    if (cols(rng) != 2) rng = J(1, 0, .)
    _ptr_kgrid(S, opt[5], trims[1], rng)
    _ptr_buildcache(S)
    if (seed < .) rseed(seed)
    k = 2 + S.kx
    kt = k + 1

    // linear FE model (H0) and the concentrated SSR / Wald profiles
    yh0 = S.F0 * (invsym(cross(S.F0, S.F0)) * cross(S.F0, S.yT))
    e0 = S.yT - yh0
    ssr0 = cross(e0, e0)
    Wall = J(S.G, 1, .)
    Fall = J(S.G, 1, .)
    for (g = 1; g <= S.G; g = g + 1) {
        D = _ptr_kD(S, g)
        im = _ptr_T(S, S.q :< S.grid[g])
        ip = _ptr_T(S, S.q :> S.grid[g])
        _ptr_kwald(S, D, im, ip, S.yT, vce, W, ssr, V, bt)
        Wall[g] = W[1]
        Fall[g] = ssr[1]
    }
    gi = 1
    for (g = 2; g <= S.G; g = g + 1) {
        if (Fall[g] < Fall[gi]) gi = g
    }
    smin = Fall[gi]
    supW = max(Wall)
    supF = S.neff * (ssr0 - smin) / smin
    Fn = S.neff :* (Fall :/ smin :- 1)
    ghat = S.grid[gi]

    // estimates and covariance at gamma-hat (ZZJ Thm 2.1; Hansen 2017 Thm 2)
    D = _ptr_kD(S, gi)
    im = _ptr_T(S, S.q :< ghat)
    ip = _ptr_T(S, S.q :> ghat)
    _ptr_kwald(S, D, im, ip, S.yT, vce, W, ssr, V, bt)
    yh1 = D * bt
    e1 = S.yT - yh1
    st_matrix("__ptr_b", (bt', ghat))
    st_matrix("__ptr_V", (V + V') / 2)
    st_numscalar("__ptr_rss", smin)
    st_numscalar("__ptr_N", S.N)
    st_numscalar("__ptr_Nr", S.Nr)
    st_numscalar("__ptr_n", S.n)
    st_numscalar("__ptr_neff", S.neff)
    st_numscalar("__ptr_G", S.G)
    st_numscalar("__ptr_dfa", S.dfa)
    st_numscalar("__ptr_df_r", S.Nr - S.n - S.dfa - kt)

    // bootstrap: H0 test (ZZJ steps i-v; Hansen 2017 Algorithm 1) and, with
    // ci(boot), the threshold critical value of Hansen (2017) Algorithm 2
    B = reps[1]
    Wb = J(B, 1, .)
    Fb = J(B, 1, .)
    Cstar = J(B, 1, .)
    if (B > 0) {
        if (showlog) printf("{txt}Bootstrap (%f replications) ", B)
        blk = floor(2e7 / (S.Nr * 2))
        if (blk < 1) blk = 1
        if (blk > 100) blk = 100
        for (b0 = 1; b0 <= B; b0 = b0 + blk) {
            b1 = b0 + blk - 1
            if (b1 > B) b1 = B
            nb = b1 - b0 + 1
            if (bs == 3) {
                W5 = _ptr_w(S.n, nb, ws)
                Yb = yh0 :+ _ptr_T(S, e0 :* W5[S.gid, .])
            }
            else {
                Yb = yh0 :+ _ptr_T(S, e0 :* _ptr_w(S.N, nb, ws))
            }
            S0b = colsum((Yb - S.F0 * (invsym(cross(S.F0, S.F0)) * cross(S.F0, Yb))) :^ 2)
            Wmax = J(1, nb, .)
            Smin = J(1, nb, .)
            if (cim == 4) {
                if (bs == 3) {
                    W5 = _ptr_w(S.n, nb, ws)
                    Y2 = yh1 :+ _ptr_T(S, e1 :* W5[S.gid, .])
                }
                else Y2 = yh1 :+ _ptr_T(S, e1 :* _ptr_w(S.N, nb, ws))
                Sg = J(1, nb, .)
                tmp = J(1, nb, .)
            }
            for (g = 1; g <= S.G; g = g + 1) {
                D = _ptr_kD(S, g)
                im = _ptr_T(S, S.q :< S.grid[g])
                ip = _ptr_T(S, S.q :> S.grid[g])
                _ptr_kwald(S, D, im, ip, Yb, vce, W, ssr, Vh, bth)
                Wmax = colmax((Wmax \ W))
                Smin = colmin((Smin \ ssr))
                if (cim == 4) {
                    ssr = colsum((Y2 - D * (invsym(cross(D, D)) * cross(D, Y2))) :^ 2)
                    tmp = colmin((tmp \ ssr))
                    if (g == gi) Sg = ssr
                }
            }
            Wb[b0..b1] = Wmax'
            Fb[b0..b1] = (S.neff :* (S0b - Smin) :/ Smin)'
            if (cim == 4) Cstar[b0..b1] = (S.neff :* (Sg - tmp) :/ tmp)'
            if (showlog) {
                printf("{txt}.")
                displayflush()
            }
        }
        if (showlog) printf("\n")
        st_matrix("__ptr_bootW", Wb)
        st_matrix("__ptr_bootF", Fb)
        st_numscalar("__ptr_k_pW", mean(Wb :>= supW))
        st_numscalar("__ptr_k_pF", mean(Fb :>= supF))
        srt = sort(Wb, 1)
        st_numscalar("__ptr_k_cvW90", srt[ceil(0.90 * B)])
        st_numscalar("__ptr_k_cvW95", srt[ceil(0.95 * B)])
        st_numscalar("__ptr_k_cvW99", srt[ceil(0.99 * B)])
        srt = sort(Fb, 1)
        st_numscalar("__ptr_k_cvF90", srt[ceil(0.90 * B)])
        st_numscalar("__ptr_k_cvF95", srt[ceil(0.95 * B)])
        st_numscalar("__ptr_k_cvF99", srt[ceil(0.99 * B)])
    }
    st_numscalar("__ptr_k_supW", supW)
    st_numscalar("__ptr_k_nW", sum(Wall :< .))
    st_numscalar("__ptr_k_supF", supF)
    st_numscalar("__ptr_k_kreps", B)

    // confidence set for gamma: F_n(gamma) <= chi2(1) (Hansen 2017 eq. 13) or c*
    cval = invchi2(1, level)
    if (cim == 4 & B > 0) {
        srt = sort(Cstar, 1)
        cval = srt[ceil(level * B)]
    }
    crit = J(S.G, 1, cval)
    cs = _ptr_ciset(S.grid, Fn, crit)'
    st_numscalar("__ptr_k_gam_lo", cs[1])
    st_numscalar("__ptr_k_gam_hi", cs[2])
    st_numscalar("__ptr_k_gam_pieces", cs[3])
    st_numscalar("__ptr_k_crit", cval)
    st_matrix("__ptr_LR1", (S.grid, Fn, crit))
    st_matrix("__ptr_Wg", (S.grid, Wall))
    st_matrix("__ptr_grid", S.grid)

    // fitted kink function with delta-method band (gradient wrt b-, b+, gamma)
    xs = sort(S.q, 1)
    gr = xs[max((1, ceil(0.01 * S.N)))] :+ (0::99) :* ((xs[ceil(0.99 * S.N)] - xs[max((1, ceil(0.01 * S.N)))]) / 99)
    kf = J(100, 4, .)
    Vh = (V + V') / 2
    for (i = 1; i <= 100; i = i + 1) {
        x0 = gr[i] - ghat
        fit = bt[1] * (x0 * (x0 < 0)) + bt[2] * (x0 * (x0 > 0))
        tmp = J(1, kt, 0)
        tmp[1] = x0 * (x0 < 0)
        tmp[2] = x0 * (x0 > 0)
        tmp[kt] = -bt[1] * (x0 < 0) - bt[2] * (x0 > 0)
        sf = sqrt(tmp * Vh * tmp')
        kf[i, .] = (gr[i], fit, fit - invnormal(0.5 + level / 2) * sf, fit + invnormal(0.5 + level / 2) * sf)
    }
    st_matrix("__ptr_kfit", kf)
}


// ------------------------------------------------------------------ continuity
// Kink (continuous) against jump (discontinuous) threshold model in the kink
// variable x, same grid. Research extension of Hidalgo, Lee and Seo (2019):
//   unrestricted  y = u_i + b x + d0 1(x>g) + d1 x 1(x>g) + z'c + e
//   restricted    y = u_i + b- (x-g)_- + b+ (x-g)_+ + z'c + e   (d0 + d1 g = 0)
// sup-LR = N_eff (S_kink - S_jump) / S_jump, both minimised over the grid;
// bootstrap under the fitted kink model with wild or wild-cluster weights.
void _ptr_contin(string scalar yv, string scalar xv, string scalar qv, string scalar idv,
                 string scalar tvv, string scalar touse, string scalar absv, string scalar clv)
{
    struct ptr_s scalar S
    real rowvector opt, Sk, Sj, smk, smj
    real matrix D, Yb, Dk, Dj, W5, Pk
    real colvector yh, e, ind, gk, stat
    real scalar B, bs, ws, seed, g, gk1, gj1, lr, b0, b1, nb, blk, skmin, sjmin
    opt = st_matrix("__ptr_copt")
    B = opt[1]
    bs = opt[2]
    ws = opt[3]
    seed = opt[4]
    _ptr_setup(S, yv, xv, qv, qv, idv, tvv, touse, absv, clv, 1)
    S.model = 2
    S.grid = st_matrix("__ptr_cgrid")
    if (cols(S.grid) > 1) S.grid = S.grid'
    S.G = rows(S.grid)
    S.cache = 0
    if (seed < .) rseed(seed)
    Sk = J(1, S.G, .)
    Sj = J(1, S.G, .)
    for (g = 1; g <= S.G; g = g + 1) {
        Dk = (S.F0, _ptr_Zraw(S, g))
        ind = (S.q :> S.grid[g])
        Dj = (S.F0, _ptr_T(S, ind), _ptr_T(S, S.q :* ind))
        Sk[g] = sum((S.yT - Dk * (invsym(cross(Dk, Dk)) * cross(Dk, S.yT))) :^ 2)
        Sj[g] = sum((S.yT - Dj * (invsym(cross(Dj, Dj)) * cross(Dj, S.yT))) :^ 2)
    }
    gk1 = 1
    gj1 = 1
    for (g = 2; g <= S.G; g = g + 1) {
        if (Sk[g] < Sk[gk1]) gk1 = g
        if (Sj[g] < Sj[gj1]) gj1 = g
    }
    skmin = Sk[gk1]
    sjmin = Sj[gj1]
    lr = S.neff * (skmin - sjmin) / sjmin
    Dk = (S.F0, _ptr_Zraw(S, gk1))
    yh = Dk * (invsym(cross(Dk, Dk)) * cross(Dk, S.yT))
    e = S.yT - yh
    stat = J(B, 1, .)
    blk = 50
    for (b0 = 1; b0 <= B; b0 = b0 + blk) {
        b1 = b0 + blk - 1
        if (b1 > B) b1 = B
        nb = b1 - b0 + 1
        if (bs == 3) {
            W5 = _ptr_w(S.n, nb, ws)
            Yb = yh :+ _ptr_T(S, e :* W5[S.gid, .])
        }
        else Yb = yh :+ _ptr_T(S, e :* _ptr_w(S.N, nb, ws))
        smk = J(1, nb, .)
        smj = J(1, nb, .)
        for (g = 1; g <= S.G; g = g + 1) {
            Dk = (S.F0, _ptr_Zraw(S, g))
            ind = (S.q :> S.grid[g])
            Dj = (S.F0, _ptr_T(S, ind), _ptr_T(S, S.q :* ind))
            Pk = colsum((Yb - Dk * (invsym(cross(Dk, Dk)) * cross(Dk, Yb))) :^ 2)
            smk = colmin((smk \ Pk))
            Pk = colsum((Yb - Dj * (invsym(cross(Dj, Dj)) * cross(Dj, Yb))) :^ 2)
            smj = colmin((smj \ Pk))
        }
        stat[b0..b1] = (S.neff :* (smk - smj) :/ smj)'
    }
    gk = sort(stat, 1)
    st_numscalar("__ptr_c_lr", lr)
    st_numscalar("__ptr_c_p", mean(stat :>= lr))
    st_numscalar("__ptr_c_cv90", gk[ceil(0.90 * B)])
    st_numscalar("__ptr_c_cv95", gk[ceil(0.95 * B)])
    st_numscalar("__ptr_c_cv99", gk[ceil(0.99 * B)])
    st_numscalar("__ptr_c_gk", S.grid[gk1])
    st_numscalar("__ptr_c_gj", S.grid[gj1])
    st_numscalar("__ptr_c_sk", skmin)
    st_numscalar("__ptr_c_sj", sjmin)
    st_matrix("__ptr_c_boot", stat)
    D = (S.grid, Sk', Sj')
    st_matrix("__ptr_c_prof", D)
}

end
