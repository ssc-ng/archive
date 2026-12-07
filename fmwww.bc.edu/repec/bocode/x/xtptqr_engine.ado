*! xtptqr_engine 1.0.0  04dec2026
*! Mata engine for the xtptqr package (panel multi-kink quantile regression)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Mata functions defined in an ado-file are private to that file, so the other
* commands of the package call them through this program:
*     xtptqr_engine _pq_main()
*
* Step -> equation map
*   _pq_qr        linear quantile regression by the Frisch-Newton primal-dual
*                 interior point method (Koenker 2005, Sec. 6.4) on the dual LP;
*                 optional unit intercepts solved by a Schur complement
*   _pq_iter      working model of Zhong, Wan and Zhang (2022) eq. (2.4):
*                 U_k = (x - t_k)+, V_k = -1(x > t_k), update t_k <- t_k + phi_k/beta_k
*                 (Algorithm 1, Steps 2-3); inadmissible set T (Sec. 2.1.1)
*   _pq_brisq     bootstrap restarting, Zhong et al. (2022) Algorithm 1 Steps 4-5
*                 (Wood 2001)
*   _pq_profile   profile estimator of Wan, Zhong, Zhang and Zou (2023) eqs. (3)-(4),
*                 Nelder-Mead over ordered kink points
*   _pq_grid      exact profile search for one kink, Li, Wei, Chappell and He (2011)
*                 eqs. (5)-(6)
*   _pq_select    number of kinks: SIC of Wan et al. (2023) eq. (8), sBIC of Zhong
*                 et al. (2022) eq. (2.5), backward elimination (Algorithm 2) and
*                 forward addition (Wan et al. 2023, Web Appendix C.1)
*   _pq_density   Hendricks and Koenker (1992) difference quotient, kink model
*                 refitted at tau +/- h (Hall-Sheather, Bofinger, Chamberlain h)
*   _pq_vce       sandwich D^-1 C D^-1 / n: Zhong et al. (2022) Thm 2; Wan et al.
*                 (2023) eqs. (10)-(12) with the within-subject term; with unit
*                 intercepts the gradients are centred by the density-weighted unit
*                 means (Kato, Galvao and Montes-Rojas 2012, Sec. 3.1)

program xtptqr_engine
    version 15.0
    if (`"`0'"' != "") {
        mata: `0'
    }
end

version 15.0
mata:
mata set matastrict off

struct pqfit {
    real rowvector t
    real colvector th
    real scalar    obj, ok, it, K
}

// ------------------------------------------------------------------ helpers
real scalar _pq_rho(real colvector e, real scalar tau)
{
    return(quadsum(e :* (tau :- (e :< 0))))
}

real matrix _pq_U(real colvector x, real rowvector t)
{
    if (cols(t) == 0) return(J(rows(x), 0, .))
    real matrix T
    T = J(rows(x), 1, t)
    return((x :- T) :* (x :> T))
}

real matrix _pq_V(real colvector x, real rowvector t)
{
    if (cols(t) == 0) return(J(rows(x), 0, .))
    return(-(x :> J(rows(x), 1, t)))
}

// I(e < 0) with the zero residuals of the LP solution (|e| <= 1e-7 max|e|,
// numerically +-1e-12 from the interior-point solver) counted as zero, as an
// exact simplex solution gives them
real colvector _pq_neg(real colvector e)
{
    return(e :< -1e-7*max((max(abs(e)), 1e-300)))
}

real scalar _pq_quant(real colvector v, real scalar p)
{
    // type-7 sample quantile (R default)
    real colvector s
    real scalar n, h, lo
    s = sort(v, 1)
    n = rows(s)
    h = (n - 1)*p + 1
    lo = floor(h)
    if (lo >= n) return(s[n])
    return(s[lo] + (h - lo)*(s[lo+1] - s[lo]))
}

// ------------------------------------------------------- Frisch-Newton solver
real colvector _pq_Dmul(real colvector th, real matrix X, real colvector gid,
                        real scalar N, real scalar fe)
{
    if (fe) return(th[gid] + X*th[|N+1 \ rows(th)|])
    return(X*th)
}

real colvector _pq_Dtmul(real colvector v, real matrix X, real matrix info,
                         real scalar fe)
{
    if (fe) return(panelsum(v, info) \ cross(X, v))
    return(cross(X, v))
}

real colvector _pq_sol(real matrix A, real colvector r)
{
    real colvector b
    b = cholsolve(A, r)
    if (hasmissing(b)) b = lusolve(A, r)
    if (hasmissing(b)) b = pinv(A)*r
    return(b)
}

real colvector _pq_Dsolve(real colvector q, real colvector rhs, real matrix X,
                          real matrix info, real scalar fe)
{
    real matrix XI, S
    real colvector Dg, r1, r2, b, a
    real scalar N, p
    if (!fe) return(_pq_sol(cross(X, q, X), rhs))
    N  = rows(info)
    p  = cols(X)
    Dg = panelsum(q, info)
    XI = panelsum(q :* X, info)
    r1 = rhs[|1 \ N|]
    r2 = rhs[|N+1 \ N+p|]
    S  = cross(X, q, X) - cross(XI :/ Dg, XI)
    S  = (S + S') :/ 2
    b  = _pq_sol(S, r2 - cross(XI, r1 :/ Dg))
    a  = (r1 - XI*b) :/ Dg
    return(a \ b)
}

real scalar _pq_bound(real colvector x, real colvector dx)
{
    real colvector sel
    sel = selectindex(dx :< 0)
    if (length(sel) == 0) return(1e20)
    return(min(-x[sel] :/ dx[sel]))
}

// quantile regression of y on [unit intercepts (fe=1), X]; returns the
// coefficients (unit intercepts first when fe=1) and the objective in obj
real colvector _pq_qr(real colvector y, real matrix X, real colvector gid,
                      real matrix info, real scalar fe, real scalar tau,
                      real scalar obj)
{
    real scalar n, N, it, gap, fp, fd, mu, g, bet, gap0, nstall, maxit, tol
    real colvector c, x, s, z, w, yy, r, bv, q, dy, dx, ds, dz, dw
    real colvector x0, s0, z0, w0, yy0, dxdz, dsdw, xinv, sinv, xi, rr, th

    external real scalar _pq_TOL, _pq_NIT
    n = rows(y)
    N = (fe ? rows(info) : 0)
    bet = 0.99995
    maxit = 100
    tol = ((_pq_TOL == J(0, 0, .) | _pq_TOL >= .) ? 1e-10 : _pq_TOL)
    c = -y
    x = J(n, 1, 1 - tau)
    s = J(n, 1, tau)
    bv = _pq_Dtmul(x, X, info, fe)
    yy = _pq_Dsolve(J(n, 1, 1), _pq_Dtmul(c, X, info, fe), X, info, fe)
    r = c - _pq_Dmul(yy, X, gid, N, fe)
    r = r + 0.001 :* (r :== 0)
    z = r :* (r :> 0)
    w = z - r
    gap = cross(c, x) - cross(bv, yy) + sum(w)
    it = 0
    nstall = 0
    while (it < maxit) {
        if (gap <= tol*(1 + abs(cross(c, x)))) break
        it++
        x0 = x; s0 = s; z0 = z; w0 = w; yy0 = yy; gap0 = gap
        q = 1 :/ (z :/ x + w :/ s)
        r = z - w
        dy = _pq_Dsolve(q, _pq_Dtmul(q :* r, X, info, fe), X, info, fe)
        dx = q :* (_pq_Dmul(dy, X, gid, N, fe) - r)
        ds = -dx
        dz = -z :* (dx :/ x :+ 1)
        dw = -w :* (ds :/ s :+ 1)
        fp = min((bet*min((_pq_bound(x, dx), _pq_bound(s, ds))), 1))
        fd = min((bet*min((_pq_bound(w, dw), _pq_bound(z, dz))), 1))
        if (min((fp, fd)) < 1) {
            mu = cross(z, x) + cross(w, s)
            g = cross(z + fd*dz, x + fp*dx) + cross(w + fd*dw, s + fp*ds)
            mu = mu * (g/mu)^3 / (2*n)
            dxdz = dx :* dz
            dsdw = ds :* dw
            xinv = 1 :/ x
            sinv = 1 :/ s
            xi = mu :* (xinv - sinv)
            rr = q :* (r - xi + xinv :* dxdz - sinv :* dsdw)
            dy = _pq_Dsolve(q, _pq_Dtmul(rr, X, info, fe), X, info, fe)
            dx = q :* (_pq_Dmul(dy, X, gid, N, fe) + xi - r - xinv :* dxdz + sinv :* dsdw)
            ds = -dx
            dz = xinv :* (mu :- (x :* z + dxdz + z :* dx))
            dw = sinv :* (mu :- (s :* w + dsdw + w :* ds))
            fp = min((bet*min((_pq_bound(x, dx), _pq_bound(s, ds))), 1))
            fd = min((bet*min((_pq_bound(w, dw), _pq_bound(z, dz))), 1))
        }
        x = x + fp*dx
        s = s + fp*ds
        yy = yy + fd*dy
        w = w + fd*dw
        z = z + fd*dz
        gap = cross(c, x) - cross(bv, yy) + sum(w)
        if (hasmissing(yy) | hasmissing(x) | gap >= .) {
            x = x0; s = s0; z = z0; w = w0; yy = yy0; gap = gap0
            break
        }
        if (gap > 0.5*gap0) nstall++
        else nstall = 0
        if (nstall >= 3 & gap <= 1e-7*(1 + abs(cross(c, x)))) break
    }
    _pq_NIT = it
    th = -yy
    obj = _pq_rho(y - _pq_Dmul(th, X, gid, N, fe), tau)
    return(th)
}

// fitted values of a fit (with unit intercepts when fe=1)
real colvector _pq_fitted(real colvector th, real matrix X, real colvector gid,
                          real scalar N, real scalar fe)
{
    return(_pq_Dmul(th, X, gid, N, fe))
}

// ----------------------------------------------------------- kink fits
// design at kinks t: (x, U(t), Zc)   -> coefficients (beta0, beta_1..K, gamma)
real matrix _pq_design(real colvector x, real rowvector t, real matrix Zc)
{
    return((x, _pq_U(x, t), Zc))
}

struct pqfit scalar _pq_fixt(real colvector y, real colvector x, real matrix Zc,
                             real colvector gid, real matrix info, real scalar fe,
                             real scalar tau, real rowvector t)
{
    struct pqfit scalar r
    real scalar obj
    r.t = t
    r.K = cols(t)
    r.th = _pq_qr(y, _pq_design(x, t, Zc), gid, info, fe, tau, obj)
    r.obj = obj
    r.ok = 1
    r.it = 0
    return(r)
}

// admissible: inside (lo, hi) and adjacent gaps >= minsep
real scalar _pq_admiss(real rowvector t, real scalar lo, real scalar hi,
                       real scalar minsep)
{
    real rowvector s
    if (cols(t) == 0) return(1)
    if (hasmissing(t)) return(0)
    if (any(t :<= lo) | any(t :>= hi)) return(0)
    if (cols(t) > 1) {
        s = sort(t', 1)'
        if (any((s[|2 \ cols(s)|] - s[|1 \ cols(s)-1|]) :< minsep)) return(0)
    }
    return(1)
}

// remove inadmissible kinks (outside the support, or within minsep of another)
real rowvector _pq_prune(real rowvector t, real scalar lo, real scalar hi,
                         real scalar minsep)
{
    real rowvector s, keep
    real scalar k
    if (cols(t) == 0) return(t)
    s = select(t, (t :> lo) :& (t :< hi) :& (t :< .))
    if (cols(s) <= 1) return(s)
    s = sort(s', 1)'
    keep = s[1]
    for (k = 2; k <= cols(s); k++) {
        if (s[k] - keep[cols(keep)] >= minsep) keep = keep, s[k]
    }
    return(keep)
}

// Zhong et al. (2022) Algorithm 1, Steps 2-3. remove=1: drop inadmissible
// kinks and continue (Algorithm 2, Step 1). On failure the last admissible t
// is kept and ok = 0.
struct pqfit scalar _pq_iter(real colvector y, real colvector x, real matrix Zc,
                             real colvector gid, real matrix info, real scalar fe,
                             real scalar tau, real rowvector t0, real scalar itmax,
                             real scalar h, real scalar minsep, real scalar remove)
{
    struct pqfit scalar r
    real rowvector t, tn, bet, phi
    real colvector th
    real scalar lo, hi, K, it, obj, off, ok, crit, pobj

    lo = min(x)
    hi = max(x)
    t = sort(t0', 1)'
    if (remove) t = _pq_prune(t, lo, hi, minsep)
    ok = 1
    it = 0
    K = cols(t)
    off = (fe ? rows(info) : 0)
    pobj = .
    // at most itmax - 1 working-model fits; from the tenth fit on, stop when
    // the objective no longer rises by more than 1e-4 in relative terms
    // (the loop and stopping rule of brisq.fit in the MultiKink code)
    while (it < itmax - 1 & K > 0) {
        it++
        th = _pq_qr(y, (_pq_design(x, t, Zc), _pq_V(x, t)), gid, info, fe, tau, obj)
        if (it >= 10 & pobj < . & (obj - pobj)/(pobj + 1e-3) < 1e-4) break
        pobj = obj
        bet = th[|off+2 \ off+1+K|]'
        phi = th[|rows(th)-K+1 \ rows(th)|]'
        tn = t + h :* phi :/ bet
        if (hasmissing(tn)) tn = t
        if (remove) {
            tn = _pq_prune(tn, lo, hi, minsep)
            if (cols(tn) != K) {
                t = tn
                K = cols(t)
                continue
            }
        }
        else if (!_pq_admiss(tn, lo, hi, minsep)) {
            ok = 0
            break
        }
        tn = sort(tn', 1)'
        crit = max(abs(tn - t))
        t = tn
        if (crit < 1e-7*(hi - lo)) break
    }
    r = _pq_fixt(y, x, Zc, gid, info, fe, tau, t)
    r.ok = ok
    r.it = it
    return(r)
}

// bootstrap sample: observations (fe=0) or whole units with new labels (fe=1)
void _pq_bsample(real colvector gid, real matrix info, real scalar fe,
                 real scalar clus, real colvector idx, real colvector ngid,
                 real matrix ninfo)
{
    real scalar n, N, i, u, m, pos
    real colvector pick
    n = rows(gid)
    if (!clus) {
        idx = ceil(n :* runiform(n, 1))
        ngid = gid[idx]
        if (fe) {
            // relabel as unique units in the order drawn (keeps the dummies valid)
            idx = sort(idx, 1)
            ngid = gid[idx]
            ninfo = panelsetup(ngid, 1)
            ngid = J(rows(idx), 1, 0)
            for (i = 1; i <= rows(ninfo); i++) ngid[|ninfo[i,1] \ ninfo[i,2]|] = J(ninfo[i,2]-ninfo[i,1]+1, 1, i)
        }
        else {
            ngid = (1::n)
            ninfo = ((1::n), (1::n))
        }
        return
    }
    N = rows(info)
    pick = ceil(N :* runiform(N, 1))
    m = sum(info[pick, 2] - info[pick, 1] :+ 1)
    idx = J(m, 1, .)
    ngid = J(m, 1, .)
    ninfo = J(N, 2, .)
    pos = 0
    for (i = 1; i <= N; i++) {
        u = pick[i]
        m = info[u,2] - info[u,1] + 1
        idx[|pos+1 \ pos+m|] = (info[u,1]::info[u,2])
        ngid[|pos+1 \ pos+m|] = J(m, 1, i)
        ninfo[i, .] = (pos+1, pos+m)
        pos = pos + m
    }
}

// Zhong et al. (2022) Algorithm 1 (BRISQ). rst returns one row per restart:
// (t, S_n). average=1: Step 5 average over restarts within eps of the minimum.
struct pqfit scalar _pq_brisq(real colvector y, real colvector x, real matrix Zc,
                              real colvector gid, real matrix info, real scalar fe,
                              real scalar clus, real scalar tau, real rowvector t0,
                              real scalar B, real scalar average, real scalar eps,
                              real scalar minsep, real matrix rst)
{
    struct pqfit scalar cur, rb, ro, fin
    real colvector idx, ngid, sel
    real matrix ninfo, A
    real rowvector ts, lo
    real scalar b, K, Smin, hb

    K = cols(t0)
    cur = _pq_iter(y, x, Zc, gid, info, fe, tau, t0, 50, 1, minsep, 0)
    rst = (cur.t, cur.obj)
    if (K == 0) return(cur)
    hb = 1
    for (b = 1; b <= B; b++) {
        _pq_bsample(gid, info, fe, clus, idx, ngid, ninfo)
        // as in the MultiKink code: the bootstrap fit uses the full step h = 1;
        // the refit on the original data uses a step that shrinks by 0.9 per
        // restart (floor 0.2) and one more iteration each time
        rb = _pq_iter(y[idx], x[idx], Zc[idx, .], ngid, ninfo, fe, tau, cur.t,
                      50, 1, minsep, 0)
        ts = rb.t
        if (!rb.ok | cols(ts) != K) {
            ts = sort((min(x) :+ (max(x)-min(x)) :* runiform(1, K))', 1)'
        }
        hb = max((hb*0.9, 0.2))
        ro = _pq_iter(y, x, Zc, gid, info, fe, tau, ts, 50 + b, hb, minsep, 0)
        rst = rst \ (ro.t, ro.obj)
        if (ro.obj < cur.obj) cur = ro
    }
    if (!average) return(cur)
    Smin = min(rst[., K+1])
    sel = selectindex(abs(rst[., K+1] :- Smin) :/ Smin :<= eps)
    A = rst[sel, (1..K)]
    lo = colsum(A) :/ rows(A)
    fin = _pq_fixt(y, x, Zc, gid, info, fe, tau, sort(lo', 1)')
    return(fin)
}

// profile objective for Nelder-Mead (Wan et al. 2023, eq. 4)
void _pq_nmeval(real scalar todo, real rowvector p, real colvector y,
                real colvector x, real matrix Zc, real colvector gid,
                real matrix info, real scalar fe, real scalar tau,
                real rowvector lims, real scalar v, g, H)
{
    real scalar obj
    real colvector th
    if (any(p :<= lims[1]) | any(p :>= lims[2]) |
        (cols(p) > 1 ? any((p[|2 \ cols(p)|] - p[|1 \ cols(p)-1|]) :<= 0) : 0)) {
        v = lims[3]*(1 + sum(abs(p)))
        return
    }
    th = _pq_qr(y, _pq_design(x, p, Zc), gid, info, fe, tau, obj)
    v = obj
}

struct pqfit scalar _pq_profile(real colvector y, real colvector x, real matrix Zc,
                                real colvector gid, real matrix info,
                                real scalar fe, real scalar tau, real rowvector t0,
                                | real scalar dfrac)
{
    transmorphic S
    struct pqfit scalar r
    real rowvector lims, p, xs
    real scalar K, rc, obj0
    K = cols(t0)
    if (K == 0) return(_pq_fixt(y, x, Zc, gid, info, fe, tau, t0))
    xs = sort(x, 1)'
    r = _pq_fixt(y, x, Zc, gid, info, fe, tau, t0)
    obj0 = r.obj
    lims = (xs[2], xs[cols(xs)-1], 10*obj0 + 1)
    S = optimize_init()
    optimize_init_evaluator(S, &_pq_nmeval())
    optimize_init_evaluatortype(S, "d0")
    optimize_init_technique(S, "nm")
    optimize_init_which(S, "min")
    if (args() < 9) dfrac = 1/(2*(K+1))
    optimize_init_nmsimplexdeltas(S, J(1, K, (lims[2]-lims[1])*dfrac))
    optimize_init_params(S, sort(t0', 1)')
    optimize_init_argument(S, 1, y)
    optimize_init_argument(S, 2, x)
    optimize_init_argument(S, 3, Zc)
    optimize_init_argument(S, 4, gid)
    optimize_init_argument(S, 5, info)
    optimize_init_argument(S, 6, fe)
    optimize_init_argument(S, 7, tau)
    optimize_init_argument(S, 8, lims)
    optimize_init_conv_maxiter(S, 500*K)
    optimize_init_conv_ptol(S, 1e-9)
    optimize_init_conv_vtol(S, 1e-10)
    optimize_init_tracelevel(S, "none")
    optimize_init_conv_warning(S, "off")
    rc = _optimize(S)
    p = optimize_result_params(S)
    r = _pq_fixt(y, x, Zc, gid, info, fe, tau, sort(p', 1)')
    if (r.obj > obj0) r = _pq_fixt(y, x, Zc, gid, info, fe, tau, sort(t0', 1)')
    return(r)
}

// exact search for one kink (Li et al. 2011): all distinct x between the
// trimming quantiles (thinned to npt points if more), then a local pass
struct pqfit scalar _pq_grid(real colvector y, real colvector x, real matrix Zc,
                             real colvector gid, real matrix info, real scalar fe,
                             real scalar tau, real scalar trim, real scalar npt,
                             real matrix prof)
{
    struct pqfit scalar r, best
    real colvector u, gr, loc
    real scalar lo, hi, j, m, jb
    u = uniqrows(x)
    lo = _pq_quant(x, trim)
    hi = _pq_quant(x, 1 - trim)
    u = select(u, (u :>= lo) :& (u :<= hi) :& (u :> min(x)) :& (u :< max(x)))
    if (rows(u) == 0) _error(3498, "no grid points for the kink")
    if (rows(u) > npt) {
        gr = J(npt, 1, .)
        for (j = 1; j <= npt; j++) gr[j] = u[ceil(j*rows(u)/npt)]
        gr = uniqrows(gr)
    }
    else gr = u
    prof = J(rows(gr), 2, .)
    best.obj = .
    for (j = 1; j <= rows(gr); j++) {
        r = _pq_fixt(y, x, Zc, gid, info, fe, tau, gr[j])
        prof[j, .] = (gr[j], r.obj)
        if (r.obj < best.obj) {
            best = r
            jb = j
        }
    }
    // local pass between the neighbours of the best grid point
    if (rows(u) > rows(gr)) {
        loc = select(u, (u :> gr[max((1, jb-1))]) :& (u :< gr[min((rows(gr), jb+1))]))
        for (j = 1; j <= rows(loc); j++) {
            r = _pq_fixt(y, x, Zc, gid, info, fe, tau, loc[j])
            prof = prof \ (loc[j], r.obj)
            if (r.obj < best.obj) best = r
        }
        prof = sort(prof, 1)
    }
    return(best)
}

// starting values: k interior quantiles of x (MultiKink, WI_estimator.R)
real rowvector _pq_start(real colvector x, real scalar K)
{
    real rowvector t
    real scalar k
    t = J(1, K, .)
    for (k = 1; k <= K; k++) t[k] = _pq_quant(x, k/(K+1))
    return(t)
}

// fit with a fixed number of kinks by the chosen algorithm
struct pqfit scalar _pq_fitK(real colvector y, real colvector x, real matrix Zc,
                             real colvector gid, real matrix info, real scalar fe,
                             real scalar clus, real scalar tau, real scalar K,
                             string scalar alg, real scalar B, real scalar average,
                             real scalar eps, real scalar minsep, real scalar trim,
                             real matrix rst, real matrix prof, | real rowvector t0)
{
    struct pqfit scalar r, rp
    real matrix pol
    if (args() < 18 | cols(t0) != K) t0 = _pq_start(x, K)
    rst = J(0, K+1, .)
    prof = J(0, 2, .)
    if (K == 0) return(_pq_fixt(y, x, Zc, gid, info, fe, tau, J(1, 0, .)))
    if (alg == "grid") {
        if (K != 1) _error(3498, "algorithm(grid) requires one kink")
        return(_pq_grid(y, x, Zc, gid, info, fe, tau, trim, 400, prof))
    }
    if (alg == "profile") return(_pq_profile(y, x, Zc, gid, info, fe, tau, t0))
    r = _pq_brisq(y, x, Zc, gid, info, fe, clus, tau, t0, B, average, eps, minsep, rst)
    // local polish of the best restart: Nelder-Mead on the profiled check
    // loss from the BRISQ solution, kept only if it lowers S_n (main fit only;
    // the scalar __pq_pol is 0 or absent in bootstrap and unit-level fits)
    pol = st_numscalar("__pq_pol")
    if (!average & rows(pol) == 1) {
        if (pol == 1) {
            rp = _pq_profile(y, x, Zc, gid, info, fe, tau, r.t, 0.02)
            if (rp.obj < r.obj - 1e-10*abs(r.obj)) {
                rp.ok = r.ok
                rp.it = r.it
                r = rp
            }
        }
    }
    return(r)
}

real scalar _pq_sic(real scalar obj, real scalar n, real scalar np, real scalar cn)
{
    return(ln(obj/n) + np*ln(n)/(2*n)*cn)
}

// number of kinks. sel: "sic" (k = 0..kmax), "backward", "forward".
// ic returns rows (k, S_n/n, SIC, converged)
struct pqfit scalar _pq_select(real colvector y, real colvector x, real matrix Zc,
                               real colvector gid, real matrix info, real scalar fe,
                               real scalar clus, real scalar tau, real scalar kmax,
                               string scalar sel, real scalar cn, real scalar pz,
                               string scalar alg, real scalar B, real scalar average,
                               real scalar eps, real scalar minsep, real scalar trim,
                               real matrix ic, real matrix rst, real matrix prof)
{
    struct pqfit scalar r, best, prev
    real matrix rs, pf
    real scalar n, k, s, sp, Ks
    n = rows(y)
    ic = J(0, 4, .)
    best.obj = .
    if (sel == "sic") {
        sp = .
        for (k = 0; k <= kmax; k++) {
            r = _pq_fitK(y, x, Zc, gid, info, fe, clus, tau, k, (k == 1 ? alg : (alg == "grid" ? "brisq" : alg)),
                         B, average, eps, minsep, trim, rs, pf)
            s = _pq_sic(r.obj, n, 2 + pz + 2*k, cn)
            ic = ic \ (k, r.obj/n, s, r.ok)
            if (s < sp) {
                sp = s
                best = r
                rst = rs
                prof = pf
            }
        }
        return(best)
    }
    if (sel == "forward") {
        prev = _pq_fitK(y, x, Zc, gid, info, fe, clus, tau, 0, alg, B, average, eps, minsep, trim, rs, pf)
        sp = _pq_sic(prev.obj, n, 2 + pz, cn)
        ic = (0, prev.obj/n, sp, 1)
        best = prev
        rst = rs
        prof = pf
        for (k = 1; k <= kmax; k++) {
            r = _pq_fitK(y, x, Zc, gid, info, fe, clus, tau, k, (k == 1 ? alg : (alg == "grid" ? "brisq" : alg)),
                         B, average, eps, minsep, trim, rs, pf)
            s = _pq_sic(r.obj, n, 2 + pz + 2*k, cn)
            ic = ic \ (k, r.obj/n, s, r.ok)
            if (s >= sp) break
            sp = s
            best = r
            rst = rs
            prof = pf
        }
        return(best)
    }
    // backward elimination, Zhong et al. (2022) Algorithm 2
    r = _pq_iter(y, x, Zc, gid, info, fe, tau, _pq_start(x, kmax), 50, 1, minsep, 1)
    Ks = cols(r.t)
    best = _pq_fitK(y, x, Zc, gid, info, fe, clus, tau, Ks, (alg == "grid" ? "brisq" : alg),
                    B, average, eps, minsep, trim, rs, pf, r.t)
    rst = rs
    prof = pf
    sp = _pq_sic(best.obj, n, 2 + pz + 2*Ks, cn)
    ic = (Ks, best.obj/n, sp, best.ok)
    for (k = Ks - 1; k >= 0; k--) {
        r = _pq_fitK(y, x, Zc, gid, info, fe, clus, tau, k, (alg == "grid" & k != 1 ? "brisq" : alg),
                     B, average, eps, minsep, trim, rs, pf)
        s = _pq_sic(r.obj, n, 2 + pz + 2*k, cn)
        ic = ic \ (k, r.obj/n, s, r.ok)
        if (s >= sp) break
        sp = s
        best = r
        rst = rs
        prof = pf
    }
    ic = sort(ic, 1)
    return(best)
}

// ------------------------------------------------------------ inference
real scalar _pq_bw(real scalar n, real scalar tau, string scalar bwt)
{
    real scalar z, a
    a = 0.05
    if (bwt == "bofinger") {
        z = invnormal(tau)
        return(n^(-1/5) * ((4.5*normalden(z)^4)/(2*z^2 + 1)^2)^(1/5))
    }
    if (bwt == "chamberlain") return(invnormal(1 - tau/2)*sqrt(a*(1 - a)/n))
    z = invnormal(tau)
    return(n^(-1/3) * invnormal(1 - a/2)^(2/3) * ((1.5*normalden(z)^2)/(2*z^2 + 1))^(1/3))
}

// Hendricks-Koenker density at each observation: refit the kink model with the
// same number of kinks at tau +/- h, starting from the estimate
real colvector _pq_density(real colvector y, real colvector x, real matrix Zc,
                           real colvector gid, real matrix info, real scalar fe,
                           real scalar tau, real rowvector t, string scalar bwt,
                           real scalar hused)
{
    struct pqfit scalar ru, rl
    real scalar h, N, eps
    real colvector fu, fl
    N = (fe ? rows(info) : 0)
    h = _pq_bw(rows(y), tau, bwt)
    h = min((h, 0.999*tau, 0.999*(1 - tau)))
    hused = h
    eps = epsilon(1)^(2/3)
    ru = _pq_iter(y, x, Zc, gid, info, fe, tau + h, t, 50, 1, 0, 0)
    rl = _pq_iter(y, x, Zc, gid, info, fe, tau - h, t, 50, 1, 0, 0)
    fu = _pq_fitted(ru.th, _pq_design(x, ru.t, Zc), gid, N, fe)
    fl = _pq_fitted(rl.th, _pq_design(x, rl.t, Zc), gid, N, fe)
    return(rowmax((J(rows(y), 1, 0), 2*h :/ ((fu - fl) :- eps))))
}

// gradient of the quantile function: (x, U, Zc, -beta_k 1(x>t_k))
real matrix _pq_grad(real colvector x, real rowvector t, real matrix Zc,
                     real rowvector bk)
{
    if (cols(t) == 0) return((x, Zc))
    return((x, _pq_U(x, t), Zc, _pq_V(x, t) :* bk))
}

// make a symmetric matrix positive definite by clipping its eigenvalues
real matrix _pq_pd(real matrix A)
{
    real matrix X
    real rowvector L
    X = .
    L = .
    symeigensystem((A + A') :/ 2, X, L)
    if (min(L) >= 1e-10*max((max(abs(L)), 1e-300))) return((A + A') :/ 2)
    L = rowmax((L', J(cols(L), 1, 1e-10*max(abs(L)))))'
    return(X * diag(L) * X')
}

// sandwich covariance of (beta0, beta_k, gamma, t). type: iid nid general
// compound ar. e residuals, f densities (nid etc.).
real matrix _pq_vce(real matrix H, real colvector e, real colvector f,
                    real colvector gid, real matrix info, real scalar fe,
                    real scalar tau, string scalar type, real scalar sparsity)
{
    real matrix G, D, C, C2, Hi, A, S, Gi
    real colvector a, ai, gm
    real scalar n, N, i, j, l, ni, pj, np, nlag, hh
    real rowvector delta, cnt
    n = rows(H)
    N = rows(info)
    if (fe) {
        gm = panelsum(f, info)
        gm = gm + (gm :== 0)
        G = H - (panelsum(f :* H, info) :/ gm)[gid, .]
    }
    else G = H
    if (type == "iid") {
        // homoskedastic: f = 1/sparsity for every observation
        if (fe) G = H - (panelsum(H, info) :/ panelsum(J(n, 1, 1), info))[gid, .]
        A = invsym(cross(G, G))
        return(_pq_pd(tau*(1 - tau)*sparsity^2 * A))
    }
    D = cross(G, f, G) :/ n
    C = tau*(1 - tau) :* cross(G, G) :/ n
    a = _pq_neg(e)
    if (type == "general") {
        C2 = J(cols(G), cols(G), 0)
        for (i = 1; i <= N; i++) {
            if (info[i,2] == info[i,1]) continue
            Gi = G[|info[i,1], 1 \ info[i,2], .|]
            ai = a[|info[i,1] \ info[i,2]|]
            A = cross(Gi, ai)
            S = colsum(Gi)'
            C2 = C2 + A*A' - (tau/2)*(A*S' + S*A') - (1 - tau)*cross(Gi, ai, Gi)
        }
        C = C + C2 :/ n
    }
    else if (type == "compound") {
        pj = 0
        np = 0
        C2 = J(cols(G), cols(G), 0)
        for (i = 1; i <= N; i++) {
            ni = info[i,2] - info[i,1] + 1
            if (ni < 2) continue
            Gi = G[|info[i,1], 1 \ info[i,2], .|]
            ai = a[|info[i,1] \ info[i,2]|]
            pj = pj + (sum(ai)^2 - sum(ai))/2
            np = np + ni*(ni - 1)/2
            S = colsum(Gi)'
            C2 = C2 + S*S' - cross(Gi, Gi)
        }
        if (np > 0) C = C + ((pj/np) - tau^2) :* C2 :/ n
    }
    else if (type == "ar") {
        nlag = max(info[., 2] - info[., 1] :+ 1) - 1
        if (nlag >= 1) {
            delta = J(1, nlag, 0)
            cnt = J(1, nlag, 0)
            for (i = 1; i <= N; i++) {
                ni = info[i,2] - info[i,1] + 1
                ai = a[|info[i,1] \ info[i,2]|]
                for (hh = 1; hh <= ni - 1; hh++) {
                    delta[hh] = delta[hh] + 2*sum(ai[|1 \ ni-hh|] :* ai[|1+hh \ ni|])
                    cnt[hh] = cnt[hh] + 2*(ni - hh)
                }
            }
            delta = delta :/ (cnt + (cnt :== 0))
            C2 = J(cols(G), cols(G), 0)
            for (i = 1; i <= N; i++) {
                ni = info[i,2] - info[i,1] + 1
                if (ni < 2) continue
                Gi = G[|info[i,1], 1 \ info[i,2], .|]
                for (hh = 1; hh <= ni - 1; hh++) {
                    A = cross(Gi[|1, 1 \ ni-hh, .|], Gi[|1+hh, 1 \ ni, .|])
                    C2 = C2 + (delta[hh] - tau^2) :* (A + A')
                }
            }
            C = C + C2 :/ n
        }
    }
    C = _pq_pd(C)
    Hi = invsym(D)
    return(_pq_pd(Hi * C * Hi :/ n))
}

// sparsity s = 1/f for vce(iid) (Koenker 2005, Sec. 3.4): residual quantiles
real scalar _pq_sparsity(real colvector e, real scalar tau, real scalar h)
{
    return((_pq_quant(e, min((tau + h, 0.9999))) - _pq_quant(e, max((tau - h, 0.0001)))) / (2*h))
}


// ------------------------------------------- first step of fe(canay): the
// panel kink model for the conditional mean, within (LS) estimation, the same
// segmented update (Muggeo 2003) with LS fits; several starts
real matrix _pq_within(real matrix A, real colvector gid, real matrix info)
{
    real colvector ni
    ni = info[., 2] - info[., 1] :+ 1
    return(A - (panelsum(A, info) :/ ni)[gid, .])
}

struct pqfit scalar _pq_lsfixt(real colvector yw, real colvector x, real matrix Z,
                               real colvector gid, real matrix info, real rowvector t)
{
    struct pqfit scalar r
    real matrix Dw
    real colvector e
    Dw = _pq_within(_pq_design(x, t, Z), gid, info)
    r.th = _pq_sol(cross(Dw, Dw), cross(Dw, yw))
    e = yw - Dw*r.th
    r.obj = cross(e, e)
    r.t = t
    r.K = cols(t)
    r.ok = 1
    r.it = 0
    return(r)
}

struct pqfit scalar _pq_lsiter(real colvector yw, real colvector x, real matrix Z,
                               real colvector gid, real matrix info, real rowvector t0)
{
    real matrix Dw
    real colvector th
    real rowvector t, tn
    real scalar K, it, lo, hi, ok
    struct pqfit scalar r
    lo = min(x)
    hi = max(x)
    t = sort(t0', 1)'
    K = cols(t)
    ok = 1
    for (it = 1; it <= 50 & K > 0; it++) {
        Dw = _pq_within((_pq_design(x, t, Z), _pq_V(x, t)), gid, info)
        th = _pq_sol(cross(Dw, Dw), cross(Dw, yw))
        tn = t + th[|rows(th)-K+1 \ rows(th)|]' :/ th[|2 \ K+1|]'
        if (!_pq_admiss(tn, lo, hi, 0)) {
            ok = 0
            break
        }
        tn = sort(tn', 1)'
        if (max(abs(tn - t)) < 1e-8*(hi - lo)) {
            t = tn
            break
        }
        t = tn
    }
    r = _pq_lsfixt(yw, x, Z, gid, info, t)
    r.ok = ok
    return(r)
}

struct pqfit scalar _pq_lsfit(real colvector y, real colvector x, real matrix Z,
                              real colvector gid, real matrix info, real scalar K,
                              real scalar nst, | real rowvector t0)
{
    struct pqfit scalar r, best
    real colvector yw
    real scalar j
    yw = _pq_within(y, gid, info)
    if (K == 0) return(_pq_lsfixt(yw, x, Z, gid, info, J(1, 0, .)))
    if (args() < 8 | cols(t0) != K) t0 = _pq_start(x, K)
    best = _pq_lsiter(yw, x, Z, gid, info, t0)
    for (j = 1; j <= nst; j++) {
        r = _pq_lsiter(yw, x, Z, gid, info,
                       sort((min(x) :+ (max(x)-min(x)) :* runiform(1, K))', 1)')
        if (r.obj < best.obj) best = r
    }
    return(best)
}

// Canay (2011) first step: alpha_i = unit mean of y - D(t) b from the within fit
real colvector _pq_canay1(real colvector y, real colvector x, real matrix Z,
                          real colvector gid, real matrix info, real scalar K,
                          real rowvector t0, real rowvector tmu)
{
    struct pqfit scalar r
    real colvector ni, e
    r = _pq_lsfit(y, x, Z, gid, info, K, 5, t0)
    tmu = r.t
    ni = info[., 2] - info[., 1] :+ 1
    e = y - _pq_design(x, r.t, Z)*r.th
    return((panelsum(e, info) :/ ni)[gid])
}

// number of kinks of the mean model: BIC over 0..kmax (LS)
real scalar _pq_lsK(real colvector y, real colvector x, real matrix Z,
                    real colvector gid, real matrix info, real scalar kmax)
{
    struct pqfit scalar r
    real scalar k, n, b, bb, kb
    n = rows(y)
    bb = .
    kb = 0
    for (k = 0; k <= kmax; k++) {
        r = _pq_lsfit(y, x, Z, gid, info, k, 5)
        b = ln(r.obj/n) + (1 + cols(Z) + 2*k)*ln(n)/n
        if (b < bb) {
            bb = b
            kb = k
        }
    }
    return(kb)
}

// FE device: returns the working response and covariates (with a constant
// when there are no unit intercepts)
void _pq_device(string scalar fet, real colvector y, real colvector x,
                real matrix Z, real colvector gid, real matrix info,
                real scalar Kmu, real rowvector tmu0, real colvector yc,
                real matrix Zc, real matrix ahat, real rowvector tmu)
{
    real colvector ni
    yc = y
    Zc = Z
    ahat = J(rows(y), 0, .)
    tmu = J(1, 0, .)
    if (fet == "cre") {
        ni = info[., 2] - info[., 1] :+ 1
        Zc = Zc, (panelsum((x, Z), info) :/ ni)[gid, .]
    }
    if (fet == "canay" | fet == "canaymod") {
        ahat = _pq_canay1(y, x, Z, gid, info, Kmu, tmu0, tmu)
        if (fet == "canay") yc = y - ahat
        else Zc = Zc, ahat
    }
    if (fet != "dummies") Zc = Zc, J(rows(y), 1, 1)
}

// objective profile of each kink with the others held at their estimates
real matrix _pq_kprof(real colvector y, real colvector x, real matrix Zc,
                      real colvector gid, real matrix info, real scalar fe,
                      real scalar tau, real rowvector t, real scalar trim,
                      real scalar npt)
{
    struct pqfit scalar r
    real matrix P
    real rowvector tt
    real scalar k, K, a, b, j, g, n
    K = cols(t)
    n = rows(y)
    P = J(0, 3, .)
    for (k = 1; k <= K; k++) {
        a = (k == 1 ? _pq_quant(x, trim) : t[k-1])
        b = (k == K ? _pq_quant(x, 1 - trim) : t[k+1])
        if (a >= t[k]) a = min(x) + 1e-6*(max(x) - min(x))
        if (b <= t[k]) b = max(x) - 1e-6*(max(x) - min(x))
        for (j = 0; j <= npt; j++) {
            g = a + (b - a)*j/npt
            if (g <= a | g >= b) continue
            tt = t
            tt[k] = g
            r = _pq_fixt(y, x, Zc, gid, info, fe, tau, tt)
            P = P \ (k, g, r.obj/n)
        }
        r = _pq_fixt(y, x, Zc, gid, info, fe, tau, t)
        P = P \ (k, t[k], r.obj/n)
    }
    return(sort(P, (1, 2)))
}

// ------------------------------------------------------------- main driver
void _pq_main(string scalar yv, string scalar xv, string scalar zv,
              string scalar idv, string scalar tv, string scalar fet,
              string scalar kspec, string scalar sel, string scalar alg,
              string scalar vt, string scalar bwt, string scalar ahatvar,
              string scalar est, string scalar wc, string scalar cit)
{
    struct pqfit scalar r, rb
    string scalar sfx
    real rowvector taus, t, bk, tmu, tmu0, tb, opt
    real colvector y, x, gid0, gid, ycur, e, f, idx, ngid, thS, bsl, yb
    real matrix ahat, ab
    real matrix Z, info, Zc, ic, rst, prof, Hm, V, BD, ninfo, Zb, Zcb, SL, a, ppr
    real scalar n, N, fe, clus, minsep, j, K, kmax, cn, B, average, eps, reps
    real scalar trim, npg, pz, tau, hused, spar, q, rr, Kmu, i, k, obj, level, nrep
    real scalar logit, hfac, qit
    real matrix CI, PC

    // numeric options: (kmax, cn, restarts, average, eps, reps, trim, profgrid, log)
    opt = st_matrix("__pq_opt")
    taus = st_matrix("__pq_tau")
    kmax = opt[1]
    cn = opt[2]
    B = opt[3]
    average = opt[4]
    eps = opt[5]
    reps = opt[6]
    trim = opt[7]
    npg = opt[8]
    logit = opt[9]
    level = opt[10]
    hfac = opt[11]

    y = st_data(., yv, tv)
    x = st_data(., xv, tv)
    if (zv == "") Z = J(rows(y), 0, .)
    else Z = st_data(., tokens(zv), tv)
    gid0 = st_data(., idv, tv)
    info = panelsetup(gid0, 1)
    N = rows(info)
    n = rows(y)
    gid = J(n, 1, .)
    for (i = 1; i <= N; i++) gid[|info[i,1] \ info[i,2]|] = J(info[i,2]-info[i,1]+1, 1, i)
    fe = (fet == "dummies")
    clus = (N < n)
    minsep = ((kspec == "auto" & sel == "backward") ? (max(x) - min(x))/30 : 0)

    // mean-model kinks for the Canay first step
    Kmu = 0
    tmu0 = J(1, 0, .)
    if (fet == "canay" | fet == "canaymod") {
        if (kspec == "auto") Kmu = _pq_lsK(y, x, Z, gid, info, kmax)
        else Kmu = strtoreal(kspec)
    }
    _pq_device(fet, y, x, Z, gid, info, Kmu, tmu0, ycur, Zc, ahat, tmu)
    st_numscalar("__pq_Kmu", Kmu)
    st_matrix("__pq_tmu", (cols(tmu) ? tmu : J(1, 1, .)))
    if (cols(ahat) & ahatvar != "") st_store(., ahatvar, tv, ahat)
    pz = cols(Zc) - 1

    st_numscalar("__pq_pol", 1)
    for (j = 1; j <= cols(taus); j++) {
        tau = taus[j]
        sfx = strofreal(j)
        if (logit) {
            printf("{txt}  tau = %5.3f: fitting", tau)
            displayflush()
        }
        if (kspec == "auto") {
            r = _pq_select(ycur, x, Zc, gid, info, fe, clus, tau, kmax, sel, cn, pz,
                           alg, B, average, eps, minsep, trim, ic, rst, prof)
        }
        else {
            K = strtoreal(kspec)
            r = _pq_fitK(ycur, x, Zc, gid, info, fe, clus, tau, K, alg, B, average,
                         eps, minsep, trim, rst, prof)
            ic = (K, r.obj/n, _pq_sic(r.obj, n, 2 + pz + 2*K, cn), r.ok)
        }
        K = r.K
        t = r.t
        thS = (fe ? r.th[|N+1 \ rows(r.th)|] : r.th)
        bk = (K ? thS[|2 \ K+1|]' : J(1, 0, .))
        e = ycur - _pq_fitted(r.th, _pq_design(x, t, Zc), gid, N, fe)
        Hm = _pq_grad(x, t, Zc, bk)
        hused = _pq_bw(n, tau, bwt)
        spar = .
        if (vt == "iid") {
            hused = min((hused, 0.999*tau, 0.999*(1 - tau)))
            spar = _pq_sparsity(e, tau, hused)
            V = _pq_vce(Hm, e, J(n, 1, 1), gid, info, fe, tau, "iid", spar)
            f = J(n, 1, 1/spar)
        }
        else {
            f = _pq_density(ycur, x, Zc, gid, info, fe, tau, t, bwt, hused)
            V = _pq_vce(Hm, e, f, gid, info, fe, tau, (vt == "bootstrap" ? "general" : vt), spar)
        }
        qit = 0
        if (est == "qif") {
            r = _pq_qif(ycur, x, Zc, info, tau, r, K, wc, V, qit)
            t = r.t
            thS = r.th
            bk = (K ? thS[|2 \ K+1|]' : J(1, 0, .))
            e = ycur - _pq_design(x, t, Zc)*thS
            if (logit) printf("{txt}, QIF %g iterations", qit)
        }
        q = rows(thS) + K
        BD = J(0, q, .)
        if (logit) {
            printf("{txt}, K = %g, S_n = %12.0g", K, r.obj)
            displayflush()
        }
        if (vt == "bootstrap") {
            if (logit) printf("{txt}, bootstrap ")
            st_numscalar("__pq_pol", 0)
            for (rr = 1; rr <= reps; rr++) {
                if (logit & mod(rr, 10) == 0) {
                    printf("{txt}.")
                    displayflush()
                }
                _pq_bsample(gid, info, fe, clus, idx, ngid, ninfo)
                Zb = Z[idx, .]
                _pq_device(fet, y[idx], x[idx], Zb, ngid, ninfo, Kmu, tmu, yb, Zcb, ab, tb)
                rb = _pq_fitK(yb, x[idx], Zcb, ngid, ninfo, fe, clus, tau, K, alg,
                              min((B, 5)), average, eps, minsep, trim, a, ppr, t)
                if (fe) BD = BD \ (rb.th[|rows(ninfo)+1 \ rows(rb.th)|]', rb.t)
                else BD = BD \ (rb.th', rb.t)
            }
            st_numscalar("__pq_pol", 1)
            V = variance(BD)
            PC = _pq_pctci(BD, level)
        }
        // confidence intervals for the kinks: Wald, percentile bootstrap or SRS
        CI = J(max((K, 1)), 2, .)
        if (K) {
            if (cit == "boot" & vt == "bootstrap") CI = PC[|q-K+1, 1 \ q, 2|]
            else if (cit == "srs") {
                if (logit) printf("{txt}, SRS intervals")
                CI = _pq_srsci(ycur, x, Zc, gid, info, fe, tau, t, f, level, clus, hfac)
            }
            else CI = (t' :- invnormal(1 - (1 - level/100)/2)*sqrt(diagonal(V)[|q-K+1 \ q|]),
                       t' :+ invnormal(1 - (1 - level/100)/2)*sqrt(diagonal(V)[|q-K+1 \ q|]))
        }
        // regime slopes beta0 + sum_{j<=k} beta_j and their standard errors
        SL = J(K+1, 2, .)
        for (k = 0; k <= K; k++) {
            a = J(1, q, 0)
            a[|1, 1 \ 1, k+1|] = J(1, k+1, 1)
            SL[k+1, .] = (a*(thS', t)', sqrt(a*V*a'))
        }
        ppr = (K ? _pq_kprof(ycur, x, Zc, gid, info, fe, tau, t, trim, npg) : J(1, 3, .))
        if (rows(prof) > 0 & alg == "grid") ppr = (J(rows(prof), 1, 1), prof[., 1], prof[., 2] :/ n)
        if (logit) printf("{txt}\n")
        st_matrix("__pq_b" + sfx, (thS', t))
        st_matrix("__pq_V" + sfx, (V + V') :/ 2)
        st_matrix("__pq_ic" + sfx, ic)
        st_matrix("__pq_rst" + sfx, (rows(rst) ? rst : J(1, 1, .)))
        st_matrix("__pq_pr" + sfx, ppr)
        st_matrix("__pq_sl" + sfx, SL)
        st_matrix("__pq_bd" + sfx, (rows(BD) ? BD : J(1, 1, .)))
        st_matrix("__pq_ci" + sfx, CI)
        if (vt == "bootstrap") st_matrix("__pq_pc" + sfx, PC)
        st_matrix("__pq_sc" + sfx, (K, r.obj, ln(r.obj/n) + (2 + pz + 2*K)*ln(n)/(2*n)*cn, hused, spar, r.ok))
    }
    st_numscalar("__pq_pol", J(0, 0, .))
    st_numscalar("__pq_N", n)
    st_numscalar("__pq_Ng", N)
}


// =================================================================== tests
// solve H B = M for a matrix right-hand side
real matrix _pq_solm(real matrix H, real matrix M)
{
    real matrix B
    B = cholsolve(H, M)
    if (hasmissing(B)) B = lusolve(H, M)
    if (hasmissing(B)) B = pinv(H) * M
    return(B)
}

// f-weighted removal of unit means (projection on unit dummies, weights f)
real matrix _pq_wcenter(real matrix A, real colvector f, real matrix info,
                        real colvector gid)
{
    real colvector gm
    gm = panelsum(f, info)
    gm = gm + (gm :== 0)
    return(A - (panelsum(f :* A, info) :/ gm)[gid, .])
}

// density weights for a linear (H0) quantile fit at its residuals e.
// hk: Hendricks-Koenker refit at tau +/- h (Wan et al. 2023; R KinkTest);
// powell: I(|e| <= k)/(2k), k = s*(invnormal(tau+h) - invnormal(tau-h))
//   (Powell 1991; Galvao et al. 2014, eq. 9; Koenker 2005, Sec. 3.4.2);
// gauss: Gaussian kernel, Silverman bandwidth (Zhang, Wang and Zhu 2014);
// iid: unit weights (the densities cancel, ZWZ Remark 1)
real colvector _pq_dens0(real colvector y, real matrix X, real colvector gid,
                         real matrix info, real scalar fe, real scalar tau,
                         real colvector e, string scalar dtype, string scalar bwt)
{
    real scalar n, h, N, k, obj, sd
    real colvector fu, fl
    n = rows(y)
    N = (fe ? rows(info) : 0)
    if (dtype == "iid") return(J(n, 1, 1))
    if (dtype == "hk") {
        h = min((_pq_bw(n, tau, bwt), 0.999*tau, 0.999*(1 - tau)))
        fu = _pq_Dmul(_pq_qr(y, X, gid, info, fe, tau + h, obj), X, gid, N, fe)
        fl = _pq_Dmul(_pq_qr(y, X, gid, info, fe, tau - h, obj), X, gid, N, fe)
        return(rowmax((J(n, 1, 0), 2*h :/ ((fu - fl) :- epsilon(1)^(2/3)))))
    }
    if (dtype == "powell") {
        h = min((_pq_bw(n, tau, bwt), 0.999*tau, 0.999*(1 - tau)))
        sd = min((sqrt(variance(e)), (_pq_quant(e, .75) - _pq_quant(e, .25))/1.34))
        if (sd <= 0) sd = sqrt(variance(e))
        k = sd*(invnormal(tau + h) - invnormal(tau - h))
        return((abs(e) :<= k) :/ (2*k))
    }
    h = 1.06*sqrt(variance(e))*n^(-1/5)
    return(normalden(e :/ h) :/ h)
}

// |R| at each grid point: R is 1 x (G m), blocks of m
real rowvector _pq_gnorm(real matrix R, real scalar G, real scalar m)
{
    if (m == 1) return(abs(R))
    return(sqrt(rowsum(colshape(R, m):^2))')
}

// sup over the grid of |R*| for each bootstrap row of Rb (B x G m)
real colvector _pq_gmax(real matrix Rb, real scalar G, real scalar m)
{
    real matrix S
    real scalar g, B
    if (m == 1) return(rowmax(abs(Rb)))
    B = rows(Rb)
    S = J(B, G, .)
    for (g = 1; g <= G; g++) S[., g] = sqrt(rowsum(Rb[|1, (g-1)*m+1 \ B, g*m|]:^2))
    return(rowmax(S))
}

// Sup-score tests from the H0 (no kink / no threshold) fit.
//   type "kink": score regressor (s - g) I(s <= g) (Zhong et al. 2022, eq. 3.2;
//                Wan et al. 2023, eqs. 15-16; Zhang, Xie and Xiao 2025, Sec. 2.3)
//   type "jump": Zr I(s <= g), L2 norm (Zhang, Wang and Zhu 2014, eqs. 2.2-2.3)
// Multiplier processes, projected on the H0 design with density weights:
//   mult "sim":  omega (Rademacher) x psi_tau(e - invnormal(tau)), e ~ N(0,1)
//                (Zhong Alg. 3; ZWZ Sec. 2.3 and Sec. 3, same e over quantiles)
//   mult "unit": N(0,1) per unit x psi_tau(residual) (Wan Alg. 1, eq. 22)
//   mult "obs":  N(0,1) per observation x psi_tau(residual) (ZXX Alg. 1)
// Several quantiles: T = max_j sup_g |R_n|, the same draws for every tau
// (ZWZ Sec. 3; ZXX Sec. 3.2). p = share of T* >= T (Wan Alg. 1, Step 3).
// Output: ST (J x 3: tau, T_n(tau), p(tau)), P (G x (1+J): grid, |R_n(g)|),
// TB (B x (J+1)); Tall = max_j T_n(tau_j); returns the joint p-value.
real scalar _pq_stest(real colvector y, real matrix X0, real colvector gid,
                      real matrix info, real scalar fe, real rowvector taus,
                      string scalar type, real colvector s, real matrix Zr,
                      real colvector grid, string scalar dtype, string scalar bwt,
                      string scalar mult, real scalar B, real matrix ST,
                      real matrix P, real matrix TB, real scalar Tall)
{
    real scalar n, N, J, G, m, j, g, tau, obj
    real colvector th, e, psi, f
    real matrix A, Ac, Xc, Pj, R, Rb, W, ev, om, vt, H
    n = rows(y)
    N = rows(info)
    J = cols(taus)
    G = rows(grid)
    m = (type == "kink" ? 1 : cols(Zr))
    A = J(n, G*m, .)
    for (g = 1; g <= G; g++) {
        if (type == "kink") A[., g] = (s :- grid[g]) :* (s :<= grid[g])
        else A[|1, (g-1)*m+1 \ n, g*m|] = Zr :* (s :<= grid[g])
    }
    if (mult == "sim") {
        ev = rnormal(n, B, 0, 1)
        om = 2*(runiform(n, B) :< .5) :- 1
    }
    else if (mult == "unit") {
        vt = rnormal(N, B, 0, 1)
        om = vt[gid, .]
    }
    else om = rnormal(n, B, 0, 1)
    ST = J(J, 3, .)
    P = J(G, 1 + J, .)
    P[., 1] = grid
    TB = J(B, J + 1, .)
    for (j = 1; j <= J; j++) {
        tau = taus[j]
        th = _pq_qr(y, X0, gid, info, fe, tau, obj)
        e = y - _pq_Dmul(th, X0, gid, (fe ? N : 0), fe)
        psi = tau :- _pq_neg(e)
        R = (psi' * A) :/ sqrt(n)
        P[., j+1] = _pq_gnorm(R, G, m)'
        ST[j, 1] = tau
        ST[j, 2] = max(P[., j+1])
        f = _pq_dens0(y, X0, gid, info, fe, tau, e, dtype, bwt)
        if (fe) {
            Ac = _pq_wcenter(A, f, info, gid)
            Xc = _pq_wcenter(X0, f, info, gid)
        }
        else {
            Ac = A
            Xc = X0
        }
        H = cross(Xc, f, Xc)
        Pj = Ac - Xc * _pq_solm(H, cross(Xc, f, Ac))
        if (mult == "sim") W = om :* (tau :- ((ev :- invnormal(tau)) :< 0))
        else W = om :* psi
        Rb = (W' * Pj) :/ sqrt(n)
        TB[., j] = _pq_gmax(Rb, G, m)
        ST[j, 3] = mean(TB[., j] :>= ST[j, 2])
    }
    TB[., J+1] = rowmax(TB[|1, 1 \ B, J|])
    Tall = max(ST[., 2])
    return(mean(TB[., J+1] :>= Tall))
}

// Sup-Wald test over (tau, gamma) (Galvao, Kato, Montes-Rojas and Olmo 2014):
// z(g) = (X0, Xr I(q <= g)); Wald_n(tau, g) = n b2' V22^-1 b2 (eq. 2);
// V22 = tau(1-tau) R O1^-1 O0 O1^-1 R' with O0 = n^-1 Z'Z and the Powell kernel
// O1 (eq. 9) at the H0 residuals (eq. 10); critical values by simulating
// W_b = n^-1/2 sum (tau - I(u_b <= tau)) z(g), u_b ~ U(0,1), shared over (tau, g)
// (Sec. 4, steps i-iii). WS: (tau, g, Wald) rows; TB: B x (J+1) per-tau and
// overall sup. Returns the joint p-value; SW = sup Wald.
real scalar _pq_supwald(real colvector y, real matrix X0, real matrix Xr,
                        real colvector q, real rowvector taus, real colvector grid,
                        string scalar bwt, real scalar B, real matrix WS,
                        real matrix ST, real matrix TB, real scalar SW)
{
    real scalar n, J, G, d, p, j, g, tau, obj, h, sd, k, w, r
    real colvector th, e, f1, b, b2, one
    real matrix U, Psi, Z, O0, O1, O1i, L, V22, V22i, Wb, Sb, Rm
    real colvector stat
    n = rows(y)
    J = cols(taus)
    G = rows(grid)
    d = cols(Xr)
    p = cols(X0)
    one = J(n, 1, 1)
    U = runiform(n, B)
    WS = J(J*G, 3, .)
    ST = J(J, 3, .)
    TB = J(B, J + 1, 0)
    Rm = (J(d, p, 0), I(d))
    r = 0
    for (j = 1; j <= J; j++) {
        tau = taus[j]
        th = _pq_qr(y, X0, one, (1, n), 0, tau, obj)
        e = y - X0*th
        h = min((_pq_bw(n, tau, bwt), 0.999*tau, 0.999*(1 - tau)))
        sd = min((sqrt(variance(e)), (_pq_quant(e, .75) - _pq_quant(e, .25))/1.34))
        if (sd <= 0) sd = sqrt(variance(e))
        k = sd*(invnormal(tau + h) - invnormal(tau - h))
        f1 = (abs(e) :<= k) :/ (2*k)
        Psi = tau :- (U :<= tau)
        ST[j, 1] = tau
        ST[j, 2] = 0
        for (g = 1; g <= G; g++) {
            r++
            Z = (X0, Xr :* (q :<= grid[g]))
            O0 = cross(Z, Z) :/ n
            O1 = cross(Z, f1, Z) :/ n
            O1i = invsym(O1)
            if (diag0cnt(O1i) > 0) continue
            L = Rm * O1i
            V22 = tau*(1 - tau) :* (L * O0 * L')
            V22i = invsym(V22)
            if (diag0cnt(V22i) > 0) continue
            b = _pq_qr(y, Z, one, (1, n), 0, tau, obj)
            b2 = b[|p+1 \ p+d|]
            w = n * (b2' * V22i * b2)
            WS[r, .] = (tau, grid[g], w)
            if (w > ST[j, 2]) ST[j, 2] = w
            Wb = (Z' * Psi) :/ sqrt(n)
            Sb = L * Wb
            stat = colsum(Sb :* (V22i * Sb))'
            TB[., j] = rowmax((TB[., j], stat))
        }
        ST[j, 3] = mean(TB[., j] :>= ST[j, 2])
    }
    TB[., J+1] = rowmax(TB[|1, 1 \ B, J|])
    SW = max(ST[., 2])
    return(mean(TB[., J+1] :>= SW))
}

// ------------------------------------------------ common kink across quantiles
// Weighted check loss profile M(tau, g) = n^-1 sum w rho(y - D(g) b(tau, g)),
// D(g) = (x, (x-g)+, Zc), for each grid point (no unit dummies). Also returns
// the coefficients in Bc (G x cols(D)).
real colvector _pq_mprof(real colvector y, real colvector x, real matrix Zc,
                         real colvector w, real scalar tau, real colvector grid,
                         real matrix Bc)
{
    real scalar n, G, g, obj
    real colvector M, one, b
    real matrix D
    n = rows(y)
    G = rows(grid)
    one = J(n, 1, 1)
    M = J(G, 1, .)
    Bc = J(G, 2 + cols(Zc), .)
    for (g = 1; g <= G; g++) {
        D = _pq_design(x, grid[g], Zc)
        b = _pq_qr(w :* y, w :* D, one, (1, n), 0, tau, obj)
        M[g] = obj/n
        Bc[g, .] = b'
    }
    return(M)
}

real colvector _pq_rhov(real colvector e, real scalar tau)
{
    return(e :* (tau :- (e :< 0)))
}

real scalar _pq_mloss(real colvector y, real colvector x, real matrix Zc,
                      real colvector w, real scalar tau, real scalar g,
                      real rowvector b)
{
    return(sum(w :* _pq_rhov(y - _pq_design(x, g, Zc)*b', tau))/rows(y))
}


// LR-type test of a common kink over quantiles (Zhang, Xie and Xiao 2025,
// Sec. 3.3), K = 1, everything on one grid of gamma.
//   gamma~_j = argmin_g M(tau_j, b(tau_j, g), g) (unrestricted, each quantile)
//   gamma^   = argmin_g sum_j M(tau_j, b(tau_j, g), g) (common)
// lrtype "profile": LR_n = sum_j [M(tau_j, b(tau_j, g^), g^) - M(tau_j, b~_j, g~_j)],
//   the coefficients re-estimated at g^; the random-weighting statistic is eq.
//   (3.1) as printed. lrtype "fixed": the unrestricted b~_j enter both terms
//   (the LR_n printed in Sec. 3.3) and eq. (3.1) is applied with the same
//   convention. Both reduce LR* to 0 when every weight is 1.
// Weights: standard exponential, one per unit for panel data (one per obs.
// otherwise). Out: E (J x 4: tau, g~_j, M at g~_j, M at g^), gh, LR,
// LB (B x 1), MP (G x (J+2): grid, M(tau_j, g), sum_j). Returns p = share LR* > LR.
real scalar _pq_common(real colvector y, real colvector x, real matrix Zc,
                       real colvector gid, real scalar N, real rowvector taus,
                       real colvector grid, real scalar B, real scalar logit,
                       string scalar lrtype, real matrix E, real scalar gh,
                       real scalar LR, real colvector LB, real matrix MP)
{
    real scalar n, J, G, j, ig, ihb, bb, gs, lb1, lb2, prof
    real colvector w0, w, M, Ms, Msum, wt, igs
    real matrix Bt, Bh, Bc, Mb, Bcb, Bs
    n = rows(y)
    J = cols(taus)
    G = rows(grid)
    prof = (lrtype != "fixed")
    w0 = J(n, 1, 1)
    MP = J(G, J + 2, .)
    MP[., 1] = grid
    E = J(J, 4, .)
    Bt = J(J, 2 + cols(Zc), .)
    Bh = J(J, 2 + cols(Zc), .)
    Msum = J(G, 1, 0)
    for (j = 1; j <= J; j++) {
        M = _pq_mprof(y, x, Zc, w0, taus[j], grid, Bc)
        MP[., j+1] = M
        Msum = Msum + M
        minindex(M, 1, ig, wt)
        ig = ig[1]
        Bt[j, .] = Bc[ig, .]
        E[j, (1, 2, 3)] = (taus[j], grid[ig], M[ig])
        if (j == 1) Bcb = Bc
        else Bcb = Bcb \ Bc
    }
    MP[., J+2] = Msum
    minindex(Msum, 1, ihb, wt)
    ihb = ihb[1]
    gh = grid[ihb]
    LR = 0
    for (j = 1; j <= J; j++) {
        Bh[j, .] = Bcb[(j-1)*G + ihb, .]
        if (prof) E[j, 4] = MP[ihb, j+1]
        else E[j, 4] = _pq_mloss(y, x, Zc, w0, taus[j], gh, Bt[j, .])
        LR = LR + E[j, 4] - E[j, 3]
    }
    LB = J(B, 1, .)
    for (bb = 1; bb <= B; bb++) {
        if (logit & mod(bb, 10) == 0) {
            printf("{txt}.")
            displayflush()
        }
        if (N < n) w = (-ln(runiform(N, 1)))[gid]
        else w = -ln(runiform(n, 1))
        Msum = J(G, 1, 0)
        Mb = J(G, J, .)
        igs = J(J, 1, .)
        Bs = J(J, 2 + cols(Zc), .)
        for (j = 1; j <= J; j++) {
            Ms = _pq_mprof(y, x, Zc, w, taus[j], grid, Bc)
            Mb[., j] = Ms
            Msum = Msum + Ms
            minindex(Ms, 1, ig, wt)
            igs[j] = ig[1]
            Bs[j, .] = Bc[ig[1], .]
        }
        minindex(Msum, 1, gs, wt)
        gs = gs[1]
        lb1 = 0
        lb2 = 0
        for (j = 1; j <= J; j++) {
            if (prof) {
                lb1 = lb1 + Mb[gs, j] - Mb[igs[j], j]
                lb2 = lb2 + _pq_mloss(y, x, Zc, w, taus[j], gh, Bh[j, .]) -
                            _pq_mloss(y, x, Zc, w, taus[j], E[j, 2], Bt[j, .])
            }
            else {
                lb1 = lb1 + _pq_mloss(y, x, Zc, w, taus[j], grid[gs], Bs[j, .]) - Mb[igs[j], j]
                lb2 = lb2 + _pq_mloss(y, x, Zc, w, taus[j], gh, Bt[j, .]) -
                            _pq_mloss(y, x, Zc, w, taus[j], E[j, 2], Bt[j, .])
            }
        }
        LB[bb] = lb1 - lb2
    }
    return(mean(LB :> LR))
}

// ------------------------------------------- QIF / GEE estimator (Wan 2023)
// Basis matrices: cs -> (I, 11' - I); ar -> (I, first off-diagonals,
// corners (1,1) and (n_i, n_i)) (Sec. 2.2.2). Induced smoothing (Supp. A.14):
// psi~ = Phi(sqrt(N) (Y - Q)/r) - (1 - tau), r_ij = sqrt(g_ij' Gamma g_ij),
// g_ij the gradient of Q. Objective P_N = S' Xi^-1 S (eq. 7), Xi = N^-1 sum S_i
// S_i' - S S'; Gauss-Newton steps with step halving; Gamma = (D' Xi^-1 D)^-1.
// th = (beta0, beta_1..K, gamma, t). Returns V = (D' Xi^-1 D)^-1 / N.
real matrix _pq_qifbasis(real scalar ni, string scalar wc, real scalar l)
{
    real matrix M
    real scalar j
    if (l == 1) return(I(ni))
    if (wc == "cs") return(J(ni, ni, 1) - I(ni))
    M = J(ni, ni, 0)
    if (l == 2) {
        for (j = 1; j < ni; j++) {
            M[j, j+1] = 1
            M[j+1, j] = 1
        }
        return(M)
    }
    M[1, 1] = 1
    M[ni, ni] = 1
    return(M)
}

real scalar _pq_qifobj(real colvector y, real colvector x, real matrix Zc,
                       real matrix info, real scalar tau, real colvector th,
                       real scalar K, string scalar wc, real matrix Gam,
                       real colvector Sbar, real matrix Dbar, real matrix Xi)
{
    real scalar N, i, l, v, pz, ni, q, a, b
    real rowvector t, bk
    real colvector eta, Q, yi, ri, ps, ds
    real matrix G, Gi, Si, S, M
    N = rows(info)
    q = rows(th)
    pz = cols(Zc)
    t = (K ? th[|q-K+1 \ q|]' : J(1, 0, .))
    bk = (K ? th[|2 \ K+1|]' : J(1, 0, .))
    eta = th[|1 \ q-K|]
    Q = _pq_design(x, t, Zc) * eta
    G = _pq_grad(x, t, Zc, bk)
    v = (wc == "cs" ? 2 : 3)
    S = J(N, v*q, .)
    Dbar = J(v*q, q, 0)
    for (i = 1; i <= N; i++) {
        a = info[i, 1]
        b = info[i, 2]
        ni = b - a + 1
        Gi = G[|a, 1 \ b, .|]
        yi = y[|a \ b|]
        ri = sqrt(rowmax((rowsum((Gi * Gam) :* Gi), J(ni, 1, 1e-16))))
        ps = normal(sqrt(N) :* (yi - Q[|a \ b|]) :/ ri) :- (1 - tau)
        ds = sqrt(N) :* normalden(sqrt(N) :* (yi - Q[|a \ b|]) :/ ri) :/ ri
        for (l = 1; l <= v; l++) {
            if (l > 1 & ni < 2) {
                S[|i, (l-1)*q+1 \ i, l*q|] = J(1, q, 0)
                continue
            }
            M = _pq_qifbasis(ni, wc, l)
            S[|i, (l-1)*q+1 \ i, l*q|] = (Gi' * M * ps)'
            Dbar[|(l-1)*q+1, 1 \ l*q, q|] = Dbar[|(l-1)*q+1, 1 \ l*q, q|] - Gi' * M * (ds :* Gi)
        }
    }
    Sbar = colsum(S)' :/ N
    Dbar = Dbar :/ N
    Xi = cross(S, S) :/ N - Sbar * Sbar'
    return(Sbar' * pinv(Xi) * Sbar)
}

struct pqfit scalar _pq_qif(real colvector y, real colvector x, real matrix Zc,
                            real matrix info, real scalar tau, struct pqfit scalar r0,
                            real scalar K, string scalar wc, real matrix V,
                            real scalar iter)
{
    struct pqfit scalar r
    real scalar N, q, it, P, Pn, step, lo, hi
    real colvector th, thn, Sbar, dir
    real matrix Gam, Dbar, Xi, Xii, A
    N = rows(info)
    th = (r0.th \ r0.t')
    q = rows(th)
    lo = min(x)
    hi = max(x)
    Gam = I(q)
    P = _pq_qifobj(y, x, Zc, info, tau, th, K, wc, Gam, Sbar, Dbar, Xi)
    // Gauss-Newton; Gamma (the smoothing scale) is re-estimated during the first
    // 20 iterations and then held fixed, so the objective is one smooth function
    // and step halving makes it decrease
    for (it = 1; it <= 200; it++) {
        Xii = pinv(Xi)
        A = Dbar' * Xii * Dbar
        if (it <= 20) {
            Gam = pinv(A)
            P = _pq_qifobj(y, x, Zc, info, tau, th, K, wc, Gam, Sbar, Dbar, Xi)
            Xii = pinv(Xi)
            A = Dbar' * Xii * Dbar
        }
        dir = -pinv(A) * (Dbar' * Xii * Sbar)
        if (max(abs(dir)) < 1e-8*(1 + max(abs(th)))) break
        step = 1
        Pn = .
        while (step >= 1/1024) {
            thn = th + step*dir
            if (K == 0 | _pq_admiss(thn[|q-K+1 \ q|]', lo, hi, 0)) {
                Pn = _pq_qifobj(y, x, Zc, info, tau, thn, K, wc, Gam, Sbar, Dbar, Xi)
                if (Pn <= P) break
            }
            step = step/2
        }
        if (step < 1/1024 | Pn >= .) {
            P = _pq_qifobj(y, x, Zc, info, tau, th, K, wc, Gam, Sbar, Dbar, Xi)
            break
        }
        if (max(abs(thn - th)) < 1e-7*(1 + max(abs(th))) | abs(P - Pn) < 1e-12) {
            th = thn
            P = Pn
            break
        }
        th = thn
        P = Pn
    }
    iter = it
    P = _pq_qifobj(y, x, Zc, info, tau, th, K, wc, Gam, Sbar, Dbar, Xi)
    V = pinv(Dbar' * pinv(Xi) * Dbar) :/ N
    r.th = th[|1 \ q-K|]
    r.t = (K ? th[|q-K+1 \ q|]' : J(1, 0, .))
    r.K = K
    r.obj = _pq_rho(y - _pq_design(x, r.t, Zc)*r.th, tau)
    r.ok = (it < 200)
    r.it = it
    return(r)
}

// --------------------------------------------- confidence sets for the kinks
// Percentile bootstrap interval (Zhong et al. 2022, Sec. 3.2): rows of BD.
real matrix _pq_pctci(real matrix BD, real scalar level)
{
    real matrix C
    real scalar j, a
    a = (1 - level/100)/2
    C = J(cols(BD), 2, .)
    for (j = 1; j <= cols(BD); j++) {
        C[j, .] = (_pq_quant(select(BD[., j], BD[., j] :< .), a),
                   _pq_quant(select(BD[., j], BD[., j] :< .), 1 - a))
    }
    return(C)
}

// Smoothed rank score statistic for H0: t_k = d, the other kinks held at t
// (Zhong et al. 2022, eq. 3.5, Proposition 3.1): P_ik = -b_k [Phi(u) + u phi(u)],
// u = (x - d)/h, projected on M(t) with density weights f; chi2(1) under H0.
// Panel data: the variance sums the unit totals of P* psi (cluster form).
real scalar _pq_srs(real colvector y, real colvector x, real matrix Zc,
                    real colvector gid, real matrix info, real scalar fe,
                    real scalar tau, real rowvector t, real scalar k, real scalar d,
                    real colvector f, real scalar h, real scalar clus)
{
    real scalar n, N, obj, S, V, bk
    real rowvector tt
    real colvector th, e, psi, u, P, Ps, gm
    real matrix M, Mc
    n = rows(y)
    N = (fe ? rows(info) : 0)
    tt = t
    tt[k] = d
    M = _pq_design(x, tt, Zc)
    th = _pq_qr(y, M, gid, info, fe, tau, obj)
    e = y - _pq_Dmul(th, M, gid, N, fe)
    psi = tau :- _pq_neg(e)
    bk = th[(fe ? rows(info) : 0) + 1 + k]
    u = (x :- d) :/ h
    P = -bk :* (normal(u) + u :* normalden(u))
    if (fe) {
        P = _pq_wcenter(P, f, info, gid)
        Mc = _pq_wcenter(M, f, info, gid)
    }
    else Mc = M
    Ps = P - Mc * _pq_solm(cross(Mc, f, Mc), cross(Mc, f, P))
    S = sum(Ps :* psi)/sqrt(n)
    if (clus) V = sum(panelsum(Ps :* psi, info):^2)/n
    else V = tau*(1 - tau)*sum(Ps:^2)/n
    return(S^2/V)
}

// Test inversion (Zhong et al. 2022, Algorithm 4): walk out from t_k in steps
// rho until H0 is rejected, then bisect the crossing. Bounds stop at the
// neighbouring kinks or the data range.
real matrix _pq_srsci(real colvector y, real colvector x, real matrix Zc,
                      real colvector gid, real matrix info, real scalar fe,
                      real scalar tau, real rowvector t, real colvector f,
                      real scalar level, real scalar clus, real scalar hfac)
{
    real matrix C
    real scalar K, k, crit, h, rho, side, d, a, b, lo, hi, m, it, stop
    K = cols(t)
    C = J(K, 2, .)
    crit = invchi2(1, level/100)
    h = hfac*sqrt(variance(x))/sqrt(rows(y))
    rho = (max(x) - min(x))/200
    for (k = 1; k <= K; k++) {
        lo = (k == 1 ? min(x) : t[k-1])
        hi = (k == K ? max(x) : t[k+1])
        for (side = -1; side <= 1; side = side + 2) {
            a = t[k]
            d = t[k]
            stop = 0
            for (it = 1; it <= 400; it++) {
                d = d + side*rho
                if (d <= lo | d >= hi) {
                    stop = 1
                    break
                }
                if (_pq_srs(y, x, Zc, gid, info, fe, tau, t, k, d, f, h, clus) > crit) break
                a = d
            }
            if (stop) {
                C[k, (side + 3)/2] = (side < 0 ? lo : hi)
                continue
            }
            b = d
            for (it = 1; it <= 12; it++) {
                m = (a + b)/2
                if (_pq_srs(y, x, Zc, gid, info, fe, tau, t, k, m, f, h, clus) > crit) b = m
                else a = m
            }
            C[k, (side + 3)/2] = (a + b)/2
        }
    }
    return(C)
}


// ------------------------------------------------------------ test driver
// type: kink | cusum | supwald | common. Options in __pq_topt =
// (reps, npoints, trim, log); quantiles in __pq_tau. The FE device is applied
// with no kink in the first step (the H0 model is linear).
void _pq_tmain(string scalar type, string scalar yv, string scalar xv,
               string scalar zv, string scalar rv, string scalar idv,
               string scalar tv, string scalar fet, string scalar dtype,
               string scalar bwt, string scalar mult, string scalar lrtype)
{
    real rowvector opt, taus, tmu
    real colvector y, x, gid0, gid, yc, grid, LB
    real matrix Z, Zr, info, Zc, ahat, X0, ST, P, TB, WS, E, MP
    real scalar n, N, i, fe, B, npt, trim, logit, p, T, g, gh, LR
    opt = st_matrix("__pq_topt")
    taus = st_matrix("__pq_tau")
    B = opt[1]
    npt = opt[2]
    trim = opt[3]
    logit = opt[4]
    y = st_data(., yv, tv)
    x = st_data(., xv, tv)
    if (zv == "") Z = J(rows(y), 0, .)
    else Z = st_data(., tokens(zv), tv)
    gid0 = st_data(., idv, tv)
    info = panelsetup(gid0, 1)
    N = rows(info)
    n = rows(y)
    gid = J(n, 1, .)
    for (i = 1; i <= N; i++) gid[|info[i,1] \ info[i,2]|] = J(info[i,2]-info[i,1]+1, 1, i)
    fe = (fet == "dummies")
    _pq_device(fet, y, x, Z, gid, info, 0, J(1, 0, .), yc, Zc, ahat, tmu)
    if (type == "kink" | type == "cusum") {
        grid = J(npt, 1, .)
        for (g = 1; g <= npt; g++) {
            grid[g] = _pq_quant(x, trim) + (_pq_quant(x, 1 - trim) - _pq_quant(x, trim))*(g - 1)/(npt - 1)
        }
        if (type == "kink") {
            X0 = (x, Zc)
            p = _pq_stest(yc, X0, gid, info, fe, taus, "kink", x, J(n, 0, .), grid,
                          dtype, bwt, mult, B, ST, P, TB, T)
        }
        else {
            X0 = Zc
            if (rv == "") Zr = (fe ? Z : (Z, J(n, 1, 1)))
            else Zr = st_data(., tokens(rv), tv)
            p = _pq_stest(yc, X0, gid, info, fe, taus, "jump", x, Zr, grid,
                          dtype, bwt, mult, B, ST, P, TB, T)
        }
        st_matrix("__pq_tP", P)
    }
    else if (type == "supwald") {
        grid = J(npt, 1, .)
        for (g = 1; g <= npt; g++) {
            grid[g] = _pq_quant(x, trim + (1 - 2*trim)*(g - 1)/max((npt - 1, 1)))
        }
        grid = uniqrows(grid)
        X0 = Zc
        if (rv == "") Zr = (Z, J(n, 1, 1))
        else Zr = st_data(., tokens(rv), tv)
        p = _pq_supwald(yc, X0, Zr, x, taus, grid, bwt, B, WS, ST, TB, T)
        st_matrix("__pq_tWS", WS)
    }
    else {
        grid = J(npt, 1, .)
        for (g = 1; g <= npt; g++) {
            grid[g] = _pq_quant(x, trim) + (_pq_quant(x, 1 - trim) - _pq_quant(x, trim))*(g - 1)/(npt - 1)
        }
        p = _pq_common(yc, x, Zc, gid, N, taus, grid, B, logit, lrtype, E, gh, LR, LB, MP)
        st_matrix("__pq_tE", E)
        st_matrix("__pq_tMP", MP)
        st_matrix("__pq_tLB", LB)
        st_numscalar("__pq_tgh", gh)
        T = LR
        ST = E
        TB = LB
    }
    st_matrix("__pq_tST", ST)
    st_matrix("__pq_tTB", TB)
    st_numscalar("__pq_tT", T)
    st_numscalar("__pq_tp", p)
    st_numscalar("__pq_tN", n)
    st_numscalar("__pq_tNg", N)
}


// =========================== homogeneity pursuit (Sun, Wan, Zhang, Zhong 2024)
// Model (2.4): Q_i = c_i1 + beta_i0 x + sum_k beta_ik (x - t_ik)+ + z' gamma_i,
// written with segment slopes alpha_ik (alpha_i1 = beta_i0, alpha_i,k+1 =
// alpha_ik + beta_ik): Q_i = c_i1 + sum_k alpha_ik phi_k(x; t_i) + z' gamma_i.
// Items: t (i, k), k <= K_i; alpha (i, k), k <= K_i + 1; c (i); gamma (i, l).
struct pqhp {
    real colvector y, x, use
    real matrix    Z, info
    real scalar    tau, m, p, n, lo, hi
    real colvector K, tof, aof
    real colvector tlab, alab, clab
    real matrix    glab
    real scalar    Nt, Na, Nc
    real rowvector Ng
}

// segment basis: phi_1 = x - (x-t_1)+, phi_k = (x-t_{k-1})+ - (x-t_k)+,
// phi_{K+1} = (x-t_K)+ ; sum_k alpha_k phi_k = alpha_1 x + sum_k beta_k (x-t_k)+
real matrix _pq_phi(real colvector x, real rowvector t)
{
    real matrix U, P
    real scalar K, k
    K = cols(t)
    if (K == 0) return(x)
    U = _pq_U(x, t)
    P = J(rows(x), K + 1, .)
    P[., 1] = x - U[., 1]
    for (k = 2; k <= K; k++) P[., k] = U[., k-1] - U[., k]
    P[., K+1] = U[., K]
    return(P)
}

void _pq_hpoffsets(struct pqhp scalar h)
{
    real scalar i
    h.tof = J(h.m, 1, 0)
    h.aof = J(h.m, 1, 0)
    for (i = 2; i <= h.m; i++) {
        h.tof[i] = h.tof[i-1] + h.K[i-1]
        h.aof[i] = h.aof[i-1] + h.K[i-1] + 1
    }
}

// design of the grouped model (3.7) given the kink of every t item (tv)
real matrix _pq_hpdesign(struct pqhp scalar h, real colvector tv)
{
    real matrix D, Ph
    real scalar i, a, b, k, l, off, col, Ki
    real rowvector ti
    D = J(h.n, h.Nc + h.Na + sum(h.Ng), 0)
    for (i = 1; i <= h.m; i++) {
        a = h.info[i, 1]
        b = h.info[i, 2]
        Ki = h.K[i]
        ti = (Ki ? tv[|h.tof[i]+1 \ h.tof[i]+Ki|]' : J(1, 0, .))
        Ph = _pq_phi(h.x[|a \ b|], ti)
        D[|a, h.clab[i] \ b, h.clab[i]|] = J(b-a+1, 1, 1)
        for (k = 1; k <= Ki + 1; k++) {
            col = h.Nc + h.alab[h.aof[i]+k]
            D[|a, col \ b, col|] = D[|a, col \ b, col|] + Ph[., k]
        }
        off = h.Nc + h.Na
        for (l = 1; l <= h.p; l++) {
            col = off + h.glab[i, l]
            D[|a, col \ b, col|] = D[|a, col \ b, col|] + h.Z[|a, l \ b, l|]
            off = off + h.Ng[l]
        }
    }
    return(D)
}

// admissible kinks: inside (lo, hi) and increasing within every unit
real scalar _pq_hpvalid(struct pqhp scalar h, real matrix tv)
{
    real scalar i, Ki
    real colvector ti
    if (length(tv) == 0) return(1)
    tv = colshape(tv, 1)
    if (any(tv :<= h.lo) | any(tv :>= h.hi)) return(0)
    for (i = 1; i <= h.m; i++) {
        Ki = h.K[i]
        if (Ki < 2) continue
        ti = tv[|h.tof[i]+1 \ h.tof[i]+Ki|]
        if (any((ti[|2 \ Ki|] - ti[|1 \ Ki-1|]) :<= 0)) return(0)
    }
    return(1)
}

// linear part given the group kinks tg, on the training rows h.use
real colvector _pq_hpqr(struct pqhp scalar h, real colvector tg, real scalar obj)
{
    real matrix D
    real colvector tv, sel
    real scalar n1
    tv = (h.Nt ? colshape(tg[h.tlab], 1) : J(0, 1, .))
    D = _pq_hpdesign(h, tv)
    sel = selectindex(h.use)
    n1 = rows(sel)
    return(_pq_qr(h.y[sel], D[sel, .], J(n1, 1, 1), (1, n1), 0, h.tau, obj))
}

// check loss of a fit on the rows flagged by ev
real scalar _pq_hploss(struct pqhp scalar h, real colvector tg, real colvector b,
                       real colvector ev)
{
    real colvector tv, sel
    tv = (h.Nt ? colshape(tg[h.tlab], 1) : J(0, 1, .))
    sel = selectindex(ev)
    return(sum(_pq_rhov(h.y[sel] - _pq_hpdesign(h, tv)[sel, .]*b, h.tau)))
}

void _pq_hpeval(real scalar todo, real rowvector p, struct pqhp scalar h,
                real scalar big, real scalar v, g, H)
{
    real scalar obj
    real colvector b
    if (!_pq_hpvalid(h, p'[h.tlab])) {
        v = big*(1 + sum(abs(p)))
        return
    }
    b = _pq_hpqr(h, p', obj)
    v = obj
}

// Stage 3 (eq. 3.7): Nelder-Mead over the group kinks, the other group
// parameters profiled out by linear quantile regression; starts at the group
// averages of the preliminary kinks. obj = . when the start is not admissible.
real colvector _pq_hpopt(struct pqhp scalar h, real colvector tg0, real scalar obj,
                         real colvector b, real scalar donm)
{
    transmorphic S
    real colvector tg, b0
    real scalar obj0, rc
    if (h.Nt == 0) {
        b = _pq_hpqr(h, J(0, 1, .), obj)
        return(J(0, 1, .))
    }
    if (!_pq_hpvalid(h, tg0[h.tlab])) {
        obj = .
        b = J(0, 1, .)
        return(tg0)
    }
    b0 = _pq_hpqr(h, tg0, obj0)
    if (!donm) {
        obj = obj0
        b = b0
        return(tg0)
    }
    S = optimize_init()
    optimize_init_evaluator(S, &_pq_hpeval())
    optimize_init_evaluatortype(S, "d0")
    optimize_init_technique(S, "nm")
    optimize_init_which(S, "min")
    optimize_init_nmsimplexdeltas(S, J(1, h.Nt, (h.hi - h.lo)/50))
    optimize_init_params(S, tg0')
    optimize_init_argument(S, 1, h)
    optimize_init_argument(S, 2, 10*obj0 + 1)
    optimize_init_conv_maxiter(S, 200*h.Nt + 200)
    optimize_init_conv_ptol(S, 1e-8)
    optimize_init_conv_vtol(S, 1e-10)
    optimize_init_tracelevel(S, "none")
    optimize_init_conv_warning(S, "off")
    rc = _optimize(S)
    tg = optimize_result_params(S)'
    if (!_pq_hpvalid(h, tg[h.tlab])) tg = tg0
    b = _pq_hpqr(h, tg, obj)
    if (obj > obj0) {
        tg = tg0
        b = b0
        obj = obj0
    }
    return(tg)
}

// binary segmentation (Sun et al. 2024, eq. 3.5 and steps 1-3) of a with
// threshold delta; returns group labels (1..G in ascending order of the values);
// dv returns the Delta of every accepted split
real colvector _pq_binseg(real colvector a, real scalar delta, real colvector dv)
{
    real colvector o, as, cs, cut, lab, lab2
    real matrix st
    real scalar M, i, j, k, best, kb, d, s1, s2, r
    M = rows(a)
    dv = J(0, 1, .)
    if (M == 1) return(1)
    o = order(a, 1)
    as = a[o]
    cs = runningsum(as)
    cut = J(0, 1, .)
    st = (1, M)
    while (rows(st)) {
        r = rows(st)
        i = st[r, 1]
        j = st[r, 2]
        st = (r > 1 ? st[|1, 1 \ r-1, 2|] : J(0, 2, .))
        if (j <= i) continue
        best = -1
        kb = .
        for (k = i; k < j; k++) {
            s1 = cs[k] - (i > 1 ? cs[i-1] : 0)
            s2 = cs[j] - cs[k]
            d = sqrt((j - k)*(k - i + 1)/(j - i + 1)) * abs(s2/(j - k) - s1/(k - i + 1))
            if (d > best) {
                best = d
                kb = k
            }
        }
        if (best <= delta) continue
        cut = cut \ kb
        dv = dv \ best
        st = st \ (i, kb) \ (kb + 1, j)
    }
    lab = J(M, 1, 1)
    for (k = 1; k <= rows(cut); k++) lab[|cut[k]+1 \ M|] = lab[|cut[k]+1 \ M|] :+ 1
    lab2 = J(M, 1, .)
    lab2[o] = lab
    return(lab2)
}

// group averages of the item values
real colvector _pq_gmean(real colvector a, real colvector lab)
{
    real colvector g
    real scalar G, l
    G = max(lab)
    g = J(G, 1, .)
    for (l = 1; l <= G; l++) g[l] = mean(select(a, lab :== l))
    return(g)
}

// candidate thresholds: +infinity (one group), the Deltas of the full tree in
// decreasing order (at most maxc), and -1 (every item its own group)
real colvector _pq_dcand(real colvector a, real scalar maxc)
{
    real colvector dv, lab, d
    lab = _pq_binseg(a, -1, dv)
    if (rows(dv) == 0) return(-1)
    d = sort(uniqrows(dv), -1)
    if (rows(d) > maxc) d = d[|1 \ maxc|]
    return((max(dv) + 1) \ d \ -1)
}

// criterion of a fit: BIC(delta) (Sun et al. 2024, Sec. 3) or the L-fold
// cross-validation prediction error (Sec. 7, CVPE). For cv, the kinks are held
// at their full-sample values and the linear part is refitted on each fold.
real scalar _pq_hpcrit(struct pqhp scalar h, real colvector tg, real scalar obj,
                       string scalar crit, real scalar L, real colvector fold)
{
    real scalar df, l, cv, o2
    real colvector b, use0
    df = h.Nc + h.Na + sum(h.Ng) + h.Nt
    if (obj >= .) return(.)
    if (crit == "bic") return(ln(obj/h.m) + df*ln(h.m)/(2*h.m))
    use0 = h.use
    cv = 0
    for (l = 1; l <= L; l++) {
        h.use = (fold :!= l)
        b = _pq_hpqr(h, tg, o2)
        cv = cv + _pq_hploss(h, tg, b, (fold :== l))
    }
    h.use = use0
    return(cv)
}

// preliminary per-unit fit with K = k (BRISQ, Sun Remark 1); returns
// (t (1 x k), alpha (1 x k+1), gamma (1 x p), c, S_n)
real rowvector _pq_hpunit(real colvector yi, real colvector xi, real matrix Zi,
                          real scalar tau, real scalar k, real scalar B,
                          real scalar trim)
{
    struct pqfit scalar r
    real matrix Zc, rst, prof
    real colvector one, th
    real rowvector al
    real scalar ni, p, j
    ni = rows(yi)
    p = cols(Zi)
    Zc = (Zi, J(ni, 1, 1))
    one = J(ni, 1, 1)
    r = _pq_fitK(yi, xi, Zc, one, (1, ni), 0, 0, tau, k, "brisq", B, 0, 1e-3,
                 0, trim, rst, prof)
    if (r.K < k) {
        // BRISQ removed a kink: fall back to the profiled fit at the starts
        r = _pq_profile(yi, xi, Zc, one, (1, ni), 0, tau, _pq_start(xi, k))
    }
    th = r.th
    al = J(1, k + 1, .)
    al[1] = th[1]
    for (j = 1; j <= k; j++) al[j+1] = al[j] + th[1+j]
    return((r.t, al, (p ? th[|k+2 \ k+1+p|]' : J(1, 0, .)), th[k+2+p], r.obj))
}

// driver. Options in __pq_hopt = (tau, kmax, dn, restarts, folds, maxcand,
// delta_t, delta_a, delta_g, delta_c, log, trim, nmselect): dn < 0 means
// D_ni = ln(n_i); a missing delta is chosen by the criterion. nmselect = 0:
// candidate partitions of the kinks are scored at the group averages of the
// preliminary kinks (Nelder-Mead only for the final fit); 1: full Stage 3 fit
// for every candidate.
void _pq_hpmain(string scalar yv, string scalar xv, string scalar zv,
                string scalar idv, string scalar tv, string scalar crit)
{
    struct pqhp scalar h
    real rowvector opt, pr, best
    real colvector gid0, cand, lab, dv, tg, b, fold, ti, ai, ci, Kt, cnt, tgb, bb
    real matrix gi, glab0, CR, UN, Vh, Hm, Dm, f2, PRE
    real scalar m, i, k, a, bnd, ni, p, kmax, D, B, L, maxc, logit, trim, tau
    real scalar ic, cl, l, j, obj, cr, bc, bobj, dsel, s, sic, sbest, kb, nst, Kmax, donm
    real colvector del, e, f, fu, fl, yu, iti
    string scalar cls
    opt = st_matrix("__pq_hopt")
    tau = opt[1]
    kmax = opt[2]
    B = opt[4]
    L = opt[5]
    maxc = opt[6]
    del = opt[|7 \ 10|]'
    logit = opt[11]
    trim = opt[12]
    donm = opt[13]
    h.tau = tau
    h.y = st_data(., yv, tv)
    h.x = st_data(., xv, tv)
    if (zv == "") h.Z = J(rows(h.y), 0, .)
    else h.Z = st_data(., tokens(zv), tv)
    gid0 = st_data(., idv, tv)
    h.info = panelsetup(gid0, 1)
    h.m = rows(h.info)
    h.n = rows(h.y)
    h.p = cols(h.Z)
    h.lo = min(h.x)
    h.hi = max(h.x)
    h.use = J(h.n, 1, 1)
    m = h.m
    p = h.p
    // folds: consecutive blocks within every unit (CVPE)
    fold = J(h.n, 1, .)
    for (i = 1; i <= m; i++) {
        ni = h.info[i,2] - h.info[i,1] + 1
        fold[|h.info[i,1] \ h.info[i,2]|] = ceil(L :* (1::ni) :/ ni)
    }

    // ---------------------------------------------- Stage 1 (eqs. 3.1-3.4)
    if (logit) printf("{txt}Stage 1: unit-by-unit fits ")
    h.K = J(m, 1, .)
    PRE = J(m, 3, .)
    ti = J(0, 1, .)
    ai = J(0, 1, .)
    ci = J(m, 1, .)
    gi = J(m, p, .)
    for (i = 1; i <= m; i++) {
        if (logit & mod(i, 10) == 0) {
            printf("{txt}.")
            displayflush()
        }
        a = h.info[i, 1]
        bnd = h.info[i, 2]
        ni = bnd - a + 1
        D = (opt[3] < 0 ? ln(ni) : opt[3])
        sbest = .
        kb = 0
        best = J(1, 0, .)
        for (k = 0; k <= kmax; k++) {
            pr = _pq_hpunit(h.y[|a \ bnd|], h.x[|a \ bnd|], (p ? h.Z[|a, 1 \ bnd, .|] : J(ni, 0, .)),
                            tau, k, B, trim)
            sic = ln(pr[cols(pr)]/ni) + D*ln(ni)/(2*ni)*(2 + p + 2*k)
            if (sic < sbest) {
                sbest = sic
                kb = k
                best = pr
            }
        }
        h.K[i] = kb
        PRE[i, .] = (i, kb, sbest)
        if (kb) ti = ti \ best[|1 \ kb|]'
        ai = ai \ best[|kb+1 \ 2*kb+1|]'
        if (p) gi[i, .] = best[|2*kb+2 \ 2*kb+1+p|]
        ci[i] = best[2*kb+2+p]
    }
    if (logit) printf("{txt}\n")
    _pq_hpoffsets(h)

    // ---------------------------- Stage 2.1: alpha, then refine K (eq. 3.6)
    CR = J(0, 5, .)
    h.tlab = (1::rows(ti))
    h.Nt = rows(ti)
    h.clab = (1::m)
    h.Nc = m
    h.glab = J(m, p, .)
    h.Ng = J(1, p, m)
    for (l = 1; l <= p; l++) h.glab[., l] = (1::m)
    cand = (del[2] < . ? del[2] : _pq_dcand(ai, maxc))
    bc = .
    for (ic = 1; ic <= rows(cand); ic++) {
        lab = _pq_binseg(ai, cand[ic], dv)
        h.alab = lab
        h.Na = max(lab)
        b = _pq_hpqr(h, ti, obj)
        cr = (rows(cand) > 1 ? _pq_hpcrit(h, ti, obj, crit, L, fold) : 0)
        CR = CR \ (0, cand[ic], max(lab), cr, obj)
        if (cr < bc | ic == 1) {
            bc = cr
            dsel = cand[ic]
        }
    }
    lab = _pq_binseg(ai, dsel, dv)
    Kt = h.K
    for (i = 1; i <= m; i++) {
        cnt = 0
        for (k = 1; k <= h.K[i]; k++) {
            if (lab[h.aof[i]+k] == lab[h.aof[i]+k+1]) cnt++
        }
        Kt[i] = h.K[i] - cnt
    }
    UN = (PRE, Kt)

    // ---------------------------- Stage 2.2: refit with K-hat, then partitions
    if (logit) printf("{txt}Stage 2: refit with refined K and homogeneity pursuit\n")
    h.K = Kt
    _pq_hpoffsets(h)
    ti = J(0, 1, .)
    ai = J(0, 1, .)
    for (i = 1; i <= m; i++) {
        a = h.info[i, 1]
        bnd = h.info[i, 2]
        ni = bnd - a + 1
        pr = _pq_hpunit(h.y[|a \ bnd|], h.x[|a \ bnd|], (p ? h.Z[|a, 1 \ bnd, .|] : J(ni, 0, .)),
                        tau, h.K[i], B, trim)
        k = h.K[i]
        if (k) ti = ti \ pr[|1 \ k|]'
        ai = ai \ pr[|k+1 \ 2*k+1|]'
        if (p) gi[i, .] = pr[|2*k+2 \ 2*k+1+p|]
        ci[i] = pr[2*k+2+p]
    }
    // start: every item its own group
    h.Nt = rows(ti)
    h.tlab = (1::h.Nt)
    h.alab = (1::rows(ai))
    h.Na = rows(ai)
    h.clab = (1::m)
    h.Nc = m
    for (l = 1; l <= p; l++) h.glab[., l] = (1::m)
    h.Ng = J(1, p, m)
    tg = ti
    // classes in the order t, alpha, gamma (each covariate), c
    for (cl = 1; cl <= 3 + p; cl++) {
        if (cl == 1 & h.Nt == 0) continue
        if (cl == 1) {
            e = ti
            cand = (del[1] < . ? del[1] : _pq_dcand(e, maxc))
        }
        else if (cl == 2) {
            e = ai
            cand = (del[2] < . ? del[2] : _pq_dcand(e, maxc))
        }
        else if (cl <= 2 + p) {
            e = gi[., cl-2]
            cand = (del[3] < . ? del[3] : _pq_dcand(e, maxc))
        }
        else {
            e = ci
            cand = (del[4] < . ? del[4] : _pq_dcand(e, maxc))
        }
        bc = .
        for (ic = 1; ic <= rows(cand); ic++) {
            lab = _pq_binseg(e, cand[ic], dv)
            if (cl == 1) {
                h.tlab = lab
                h.Nt = max(lab)
                tgb = _pq_hpopt(h, _pq_gmean(ti, lab), obj, b, donm)
            }
            else {
                if (cl == 2) {
                    h.alab = lab
                    h.Na = max(lab)
                }
                else if (cl <= 2 + p) {
                    h.glab[., cl-2] = lab
                    h.Ng[cl-2] = max(lab)
                }
                else {
                    h.clab = lab
                    h.Nc = max(lab)
                }
                tgb = tg
                b = _pq_hpqr(h, tg, obj)
            }
            cr = (rows(cand) > 1 ? _pq_hpcrit(h, tgb, obj, crit, L, fold) : 0)
            CR = CR \ (cl, cand[ic], max(lab), cr, obj)
            if (cr < . & (cr < bc | bc >= .)) {
                bc = cr
                dsel = cand[ic]
                if (cl == 1) tg = tgb
            }
        }
        lab = _pq_binseg(e, dsel, dv)
        if (cl == 1) {
            h.tlab = lab
            h.Nt = max(lab)
            if (rows(tg) != h.Nt) tg = _pq_gmean(ti, lab)
        }
        else if (cl == 2) {
            h.alab = lab
            h.Na = max(lab)
        }
        else if (cl <= 2 + p) {
            h.glab[., cl-2] = lab
            h.Ng[cl-2] = max(lab)
        }
        else {
            h.clab = lab
            h.Nc = max(lab)
        }
    }

    // --------------------------------------------------- Stage 3 (eq. 3.7)
    if (logit) printf("{txt}Stage 3: final estimation\n")
    tg = _pq_hpopt(h, (h.Nt ? tg : J(0, 1, .)), obj, b, 1)
    if (obj >= .) {
        tg = (h.Nt ? _pq_gmean(ti, h.tlab) : J(0, 1, .))
        b = _pq_hpqr(h, tg, obj)
    }
    // sandwich with the within-unit term (Wan et al. 2023, eqs. 10-12),
    // densities by Hendricks-Koenker refits of the grouped design at fixed kinks
    Dm = _pq_hpdesign(h, (h.Nt ? colshape(tg[h.tlab], 1) : J(0, 1, .)))
    e = h.y - Dm*b
    s = min((_pq_bw(h.n, tau, "hs"), 0.999*tau, 0.999*(1 - tau)))
    h.tau = tau + s
    fu = Dm * _pq_hpqr(h, tg, cr)
    h.tau = tau - s
    fl = Dm * _pq_hpqr(h, tg, cr)
    h.tau = tau
    f = rowmax((J(h.n, 1, 0), 2*s :/ ((fu - fl) :- epsilon(1)^(2/3))))
    Hm = Dm
    if (h.Nt) {
        Hm = (Dm, J(h.n, h.Nt, 0))
        for (i = 1; i <= m; i++) {
            a = h.info[i, 1]
            bnd = h.info[i, 2]
            for (k = 1; k <= h.K[i]; k++) {
                j = h.tlab[h.tof[i]+k]
                // dQ/dt_ik = -(alpha_i,k+1 - alpha_ik) I(x > t_ik)
                Hm[|a, cols(Dm)+j \ bnd, cols(Dm)+j|] = Hm[|a, cols(Dm)+j \ bnd, cols(Dm)+j|] -
                    (b[h.Nc + h.alab[h.aof[i]+k+1]] - b[h.Nc + h.alab[h.aof[i]+k]]) :*
                    (h.x[|a \ bnd|] :> tg[j])
            }
        }
    }
    gid0 = J(h.n, 1, .)
    for (i = 1; i <= m; i++) gid0[|h.info[i,1] \ h.info[i,2]|] = J(h.info[i,2]-h.info[i,1]+1, 1, i)
    Vh = _pq_vce(Hm, e, f, gid0, h.info, 0, tau, "general", .)

    // ------------------------------------------------------------- output
    st_matrix("__pq_hb", (b', tg'))
    st_matrix("__pq_hV", (Vh + Vh') :/ 2)
    st_matrix("__pq_hcrit", CR)
    st_matrix("__pq_hunit", (UN, h.K, h.clab, (p ? h.glab : J(m, 0, .)), ci, (p ? gi : J(m, 0, .))))
    // items: t (unit, k, preliminary, group, final); alpha likewise
    f2 = J(0, 5, .)
    for (i = 1; i <= m; i++) {
        for (k = 1; k <= h.K[i]; k++) {
            j = h.tlab[h.tof[i]+k]
            f2 = f2 \ (i, k, ti[h.tof[i]+k], j, tg[j])
        }
    }
    st_matrix("__pq_htit", (rows(f2) ? f2 : J(1, 5, .)))
    f2 = J(0, 5, .)
    for (i = 1; i <= m; i++) {
        for (k = 1; k <= h.K[i] + 1; k++) {
            j = h.alab[h.aof[i]+k]
            f2 = f2 \ (i, k, ai[h.aof[i]+k], j, b[h.Nc + j])
        }
    }
    st_matrix("__pq_hait", f2)
    st_numscalar("__pq_hNt", h.Nt)
    st_numscalar("__pq_hNa", h.Na)
    st_numscalar("__pq_hNc", h.Nc)
    st_matrix("__pq_hNg", (p ? h.Ng : J(1, 1, 0)))
    st_numscalar("__pq_hobj", obj)
    st_numscalar("__pq_hbic", ln(obj/m) + (h.Nc + h.Na + sum(h.Ng) + h.Nt)*ln(m)/(2*m))
    st_numscalar("__pq_hm", m)
    st_numscalar("__pq_hn", h.n)
}

end
