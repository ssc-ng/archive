*! _xtpsvarcsd_tvp.mata 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
*! Bayesian engine of xtpsvarcsd, part 2: index model and time-varying panel VAR

version 14.0
mata:

real scalar _xpst_ok() return(1)

// ======================================================================
// 1. Canova and Ciccarelli (April 2008; IER 2009): index model
// ======================================================================
// indicator design: state r enters equation m with the sum In[r][m,.]*s_t
void _xpsb_design(real scalar N, real scalar G, real scalar q,
    real rowvector comp, real colvector grp, real scalar all,
    pointer(real matrix) colvector In, real colvector blk)
{
    real scalar M, r, i, g, j, f
    real matrix A
    real colvector gl, e
    M = N * G
    In = J(0, 1, NULL)
    blk = J(0, 1, .)
    gl = uniqrows(grp)
    f = 0
    if (comp[1]) {
        f = f + 1
        for (r = 1; r <= rows(gl); r++) {
            e = (grp :== gl[r]) # J(G, 1, 1)
            A = (all ? J(M, 1, 1) : e) * e'
            In = In \ &((A, J(M, q, 0)) * 1)
            blk = blk \ f
        }
    }
    if (comp[2]) {
        f = f + 1
        for (i = 1; i <= N; i++) {
            e = ((1::N) :== i) # J(G, 1, 1)
            A = (all ? J(M, 1, 1) : e) * e'
            In = In \ &((A, J(M, q, 0)) * 1)
            blk = blk \ f
        }
    }
    if (comp[3]) {
        f = f + 1
        for (g = 1; g <= G; g++) {
            e = J(N, 1, 1) # ((1::G) :== g)
            A = (all ? J(M, 1, 1) : e) * e'
            In = In \ &((A, J(M, q, 0)) * 1)
            blk = blk \ f
        }
    }
    if (q > 0) {
        f = f + 1
        for (j = 1; j <= q; j++) {
            for (g = 1; g <= G; g++) {
                A = J(M, M + q, 0)
                A[., M + j] = J(N, 1, 1) # ((1::G) :== g)
                In = In \ &(A * 1)
                blk = blk \ f
            }
        }
    }
}

// Kalman filter; returns the log likelihood with the states integrated out
real scalar _xpsb_kf(real matrix y, pointer(real matrix) colvector X,
    real matrix Oi, real scalar ldO, real colvector sg, real scalar rho,
    real colvector tb, real colvector bv, real colvector a0, real matrix R0,
    real matrix af, pointer(real matrix) colvector Pf)
{
    real scalar T, t, M, ll
    real matrix P, Pp, XO, Pi
    real colvector a, ap, v, w
    T = rows(y)
    M = cols(y)
    af = J(rows(a0), T, .)
    Pf = J(T, 1, NULL)
    a = a0
    P = R0
    ll = -.5 * T * (M * ln(2 * pi()) + ldO)
    for (t = 1; t <= T; t++) {
        ap = (1 - rho) * tb + rho * a
        Pp = _xpsv_sym(rho^2 * P)
        _diag(Pp, diagonal(Pp) + bv)
        XO = cross(*X[t], Oi) / sg[t]
        v = y[t, .]' - *X[t] * ap
        w = XO * v
        Pi = cholinv(Pp)
        P = _xpsv_sym(cholinv(_xpsv_sym(Pi + XO * *X[t])))
        ll = ll - .5 * (M * ln(sg[t]) + 2 * sum(ln(diagonal(cholesky(Pp)))) -
            2 * sum(ln(diagonal(cholesky(P)))) + cross(v, Oi * v) / sg[t] - cross(w, P * w))
        a = ap + P * w
        af[., t] = a
        Pf[t] = &(P * 1)
    }
    return(ll)
}

// simulation smoother; columns 1..T+1 are theta_0..theta_T
real matrix _xpsb_ck(real matrix af, pointer(real matrix) colvector Pf,
    real scalar rho, real colvector tb, real colvector bv, real colvector a0,
    real matrix R0)
{
    real scalar T, t, d
    real matrix th, P, Pp, J1
    real colvector a
    T = cols(af)
    d = rows(af)
    th = J(d, T + 1, .)
    th[., T + 1] = af[., T] + _xpsv_chol(*Pf[T]) * rnormal(d, 1, 0, 1)
    for (t = T - 1; t >= 0; t--) {
        if (t > 0) {
            P = *Pf[t]
            a = af[., t]
        }
        else {
            P = R0
            a = a0
        }
        Pp = _xpsv_sym(rho^2 * P)
        _diag(Pp, diagonal(Pp) + bv)
        J1 = rho * P * cholinv(Pp)
        th[., t + 1] = a + J1 * (th[., t + 2] - (1 - rho) * tb - rho * a) +
            _xpsv_chol(P - rho * J1 * P) * rnormal(d, 1, 0, 1)
    }
    return(th)
}

// coefficient matrix (M x M+q) implied by the state; the same for every lag
real matrix _xpsb_coef(real colvector th, pointer(real matrix) colvector In)
{
    real matrix A
    real scalar r
    A = th[1] * *In[1]
    for (r = 2; r <= rows(th); r++) A = A + th[r] * *In[r]
    return(A)
}

// responses at a date, eq (32), along one path of the future shocks to theta
real rowvector _xpsb_tvirf(real colvector th0, real scalar rho, real colvector tb,
    real colvector bv, pointer(real matrix) colvector In, real scalar M,
    real scalar p, real matrix L, real scalar H, real rowvector sd)
{
    real matrix A, X, R, S
    real scalar h, l, c
    real colvector th
    th = th0
    c = cols(L)
    X = J(M, c * (H + 1), 0)
    X[|1, 1 \ M, c|] = L
    R = J(H + 1, M * c, .)
    R[1, .] = vec(L)'
    for (h = 1; h <= H; h++) {
        th = (1 - rho) * tb + rho * th + sqrt(bv) :* rnormal(rows(th), 1, 0, 1)
        A = _xpsb_coef(th, In)
        A = (sd' :* A[|1, 1 \ M, M|]) :/ sd
        S = J(M, c, 0)
        for (l = 1; l <= min((p, h)); l++) S = S + X[|1, (h - l) * c + 1 \ M, (h - l + 1) * c|]
        S = A * S
        X[|1, h * c + 1 \ M, (h + 1) * c|] = S
        R[h + 1, .] = vec(S)'
    }
    return(vec(R)')
}

// draw a normal vector, some elements of which are pinned down by a path
real colvector _xpsb_condraw(real matrix Om, real colvector mn, real colvector fix)
{
    real colvector y, a, b
    real matrix V, W
    if (rows(fix) == 0) return(mn + _xpsv_chol(Om) * rnormal(rows(mn), 1, 0, 1))
    if (sum(fix :< .) == 0) return(mn + _xpsv_chol(Om) * rnormal(rows(mn), 1, 0, 1))
    y = fix
    a = select((1::rows(mn)), fix :< .)
    if (rows(a) < rows(mn)) {
        b = select((1::rows(mn)), fix :>= .)
        W = Om[b, a] * invsym(Om[a, a])
        V = Om[b, b] - W * Om[a, b]
        y[b] = mn[b] + W * (fix[a] - mn[a]) + _xpsv_chol(V) * rnormal(rows(b), 1, 0, 1)
    }
    return(y)
}

real matrix _xpsb_fcast(real matrix Y, real matrix Wraw, real colvector th0,
    real scalar rho, real colvector tb, real colvector bv,
    pointer(real matrix) colvector In, real scalar M, real scalar q,
    real scalar p, real matrix Om, real scalar s2, real scalar fh,
    real matrix Cnd, real rowvector m0, real rowvector sd)
{
    real matrix Yx, R
    real colvector th, z, s, fx
    real scalar h, n, l, sg
    Yx = Y
    th = th0
    R = J(fh, M, .)
    for (h = 1; h <= fh; h++) {
        n = rows(Yx)
        th = (1 - rho) * tb + rho * th + sqrt(bv) :* rnormal(rows(th), 1, 0, 1)
        z = J(M, 1, 0)
        sg = 0
        for (l = 1; l <= p; l++) {
            z = z + Yx[n + 1 - l, .]'
            sg = sg + sum(Yx[n + 1 - l, .]:^2)
        }
        // predetermined variables: the known value, their mean (zero) afterwards
        if (q > 0) {
            if (n <= rows(Wraw)) z = z \ Wraw[n, .]'
            else z = z \ J(q, 1, 0)
        }
        fx = J(0, 1, .)
        if (rows(Cnd) > 0) {
            if (h <= cols(Cnd)) fx = (Cnd[., h] - m0') :/ sd'
        }
        s = _xpsb_condraw((1 + s2 * sg) * Om, _xpsb_coef(th, In) * z, fx)
        Yx = Yx \ s'
        R[h, .] = (s' :* sd) + m0
    }
    return(R)
}

// forecasts, turning points and, with a hold-out, accuracy measures
// Fd: draws x vec(fh x M); Yall: original data; n: last observation used
void _xpsb_fout(real matrix Fd, real matrix Yall, real scalar n, real scalar N,
    real scalar G, real scalar fh, real scalar e, real colvector ids, real scalar hold)
{
    real matrix F, P, X, A
    real scalar M, i, g, h, m, c
    real colvector a, b
    M = N * G
    F = J(0, 3, .)
    for (i = 1; i <= N; i++) {
        for (g = 1; g <= G; g++) F = F \ (J(fh, 1, ids[i]), J(fh, 1, g), (1::fh))
    }
    F = F, _xpsb_sum(Fd, e, 1 - e), J(rows(F), 1, .)
    if (hold > 0) {
        for (m = 1; m <= M; m++) {
            for (h = 1; h <= min((fh, hold)); h++) F[(m - 1) * fh + h, 9] = Yall[n + h, m]
        }
    }
    _xpsb_fkeep(F)
    // turning points, definition 5.1
    P = J(M * fh, 5, .)
    c = 0
    for (i = 1; i <= N; i++) {
        for (g = 1; g <= G; g++) {
            m = (i - 1) * G + g
            X = J(rows(Fd), 1, Yall[|n - 2, m \ n, m|]'),
                Fd[|1, (m - 1) * fh + 1 \ rows(Fd), m * fh|]
            for (h = 0; h < fh; h++) {
                a = X[., h + 3]
                c = c + 1
                b = (X[., h + 1] :< a) :& (X[., h + 2] :< a) :& (X[., h + 4] :< a)
                P[|c, 1 \ c, 4|] = (ids[i], g, h + 1, mean(b))
                b = (X[., h + 1] :> a) :& (X[., h + 2] :> a) :& (X[., h + 4] :> a)
                P[c, 5] = mean(b)
            }
        }
    }
    st_matrix("r(turning)", P)
    if (hold > 0) {
        // averages over units by variable and horizon: RMSE, MAD, Theil-U
        A = J(0, 5, .)
        for (g = 1; g <= G; g++) {
            for (h = 1; h <= min((fh, hold)); h++) {
                a = J(N, 1, .)
                b = a
                for (i = 1; i <= N; i++) {
                    m = (i - 1) * G + g
                    a[i] = F[(m - 1) * fh + h, 6] - Yall[n + h, m]
                    b[i] = Yall[n, m] - Yall[n + h, m]
                }
                A = A \ (g, h, sqrt(mean(a:^2)), mean(abs(a)), sqrt(mean(a:^2)) / sqrt(mean(b:^2)))
            }
        }
        st_matrix("r(accuracy)", A)
    }
}

// Chib (1995) with theta latent, for the exact factorisation with C = I
real scalar _xpsb_chib(real matrix y, pointer(real matrix) colvector X,
    real colvector a0, real matrix R0, real colvector blk, real scalar nb,
    real scalar tvp, real matrix Oms, real colvector bs, real matrix S1,
    real scalar z0, real rowvector bpr, real scalar draws)
{
    real matrix Ois, Oi, af, th, E, St
    real colvector bf, bv, sg, tb, l1, l2, v
    real scalar T, t, it, ll, f, e, burn, pr, d, po, mx, a, b
    pointer(real matrix) colvector Pf
    T = rows(y)
    d = rows(blk)
    Ois = invsym(Oms)
    Oi = Ois
    bf = bs
    bv = bf[blk]
    sg = J(T, 1, 1)
    tb = J(d, 1, 0)
    burn = 200
    E = J(T, cols(y), .)
    l1 = J(draws, 1, .)
    l2 = J(draws, 1, 0)
    // main sampler: ordinate of Omega^-1
    for (it = 1; it <= draws + burn; it++) {
        (void) _xpsb_kf(y, X, Oi, 0, sg, 1, tb, bv, a0, R0, af = ., Pf)
        th = _xpsb_ck(af, Pf, 1, tb, bv, a0, R0)
        for (t = 1; t <= T; t++) E[t, .] = y[t, .] - (*X[t] * th[., t + 1])'
        St = S1 + cross(E, E)
        if (it > burn) l1[it - burn] = _xpsb_lnwish(Ois, St, z0 + T)
        Oi = _xpsb_wish(St, z0 + T)
        if (tvp) {
            v = rowsum((th[|1, 2 \ d, T + 1|] - th[|1, 1 \ d, T|]):^2)
            for (f = 1; f <= nb; f++) {
                e = sum(blk :== f)
                bf[f] = 1 / rgamma(1, 1, bpr[1] + T * e / 2, 1 / (bpr[2] + .5 * sum(v :* (blk :== f))))
            }
            bv = bf[blk]
        }
    }
    // reduced sampler: ordinate of b^-1 given Omega*
    if (tvp) {
        for (it = 1; it <= draws + burn; it++) {
            (void) _xpsb_kf(y, X, Ois, 0, sg, 1, tb, bv, a0, R0, af = ., Pf)
            th = _xpsb_ck(af, Pf, 1, tb, bv, a0, R0)
            v = rowsum((th[|1, 2 \ d, T + 1|] - th[|1, 1 \ d, T|]):^2)
            po = 0
            for (f = 1; f <= nb; f++) {
                e = sum(blk :== f)
                a = bpr[1] + T * e / 2
                b = bpr[2] + .5 * sum(v :* (blk :== f))
                po = po + a * ln(b) - lngamma(a) + (a - 1) * ln(1 / bs[f]) - b / bs[f]
                bf[f] = 1 / rgamma(1, 1, a, 1 / b)
            }
            bv = bf[blk]
            if (it > burn) l2[it - burn] = po
        }
    }
    bv = bs[blk]
    ll = _xpsb_kf(y, X, Ois, ln(det(Oms)), sg, 1, tb, bv, a0, R0, af = ., Pf)
    pr = _xpsb_lnwish(Ois, S1, z0)
    if (tvp) {
        for (f = 1; f <= nb; f++) {
            pr = pr + bpr[1] * ln(bpr[2]) - lngamma(bpr[1]) +
                (bpr[1] - 1) * ln(1 / bs[f]) - bpr[2] / bs[f]
        }
    }
    mx = max(l1)
    po = mx + ln(mean(exp(l1 :- mx)))
    if (tvp) {
        mx = max(l2)
        po = po + mx + ln(mean(exp(l2 :- mx)))
    }
    return(ll + pr - po)
}

void _xpsv_index_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar p, string scalar wv,
    real rowvector comp, string scalar grpname, real scalar all,
    real scalar rho, real scalar tvp, real scalar exact, real rowvector bpr,
    real scalar z0u, real rowvector apr, real scalar draws, real scalar burn,
    real scalar thin, real scalar H, real scalar fh, string scalar cname,
    real scalar irft, real scalar cen, real scalar sca, real scalar chib,
    real scalar level, real scalar shk, real scalar dots, real scalar hold)
{
    real matrix Y, y, Z, Om, Oi, S0, af, th, E, Td, Fd, Rd, O, Cnd, Yall, XX, Om1, S1, Ph, R0, Bd, Q, Wraw, L
    real colvector ids, tt, blk, a0, bv, sg, tb, grp, xx, bf, mu, ps, v, x, Ls, w
    real rowvector m0, sd
    real scalar G, N, M, q, T, d, t, r, it, tot, nk, g0, ll, s2, nb, f, ac, cc, l1, l0, m, l, ni, st, e, s2n, mx, K1, z0, t0
    pointer(real matrix) colvector X, In, Pf

    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., G = .)
    if (hasmissing(Y)) {
        errprintf("index requires a balanced panel without gaps\n")
        exit(459)
    }
    N = rows(ids)
    M = N * G
    Yall = Y
    if (hold > 0) Y = Y[|1, 1 \ rows(Y) - hold, M|]
    _xpsb_std(Y, cen, sca, m0 = ., sd = .)
    q = 0
    Wraw = J(rows(Yall), 0, .)
    if (wv != "") {
        _xpsv_load(wv, idv, tv, touse, delta, O = ., xx = ., x = ., q = .)
        Wraw = O[|1, 1 \ rows(O), q|]
        Wraw = (Wraw :- mean(Wraw)) :/ sqrt(diagonal(variance(Wraw)))'
    }
    grp = J(N, 1, 1)
    if (grpname != "") grp = st_matrix(grpname)
    _xpsb_design(N, G, q, comp, grp, all, In, blk = .)
    d = rows(In)
    T = rows(Y) - p
    y = Y[|p + 1, 1 \ p + T, M|]
    Z = J(T, M, 0)
    xx = J(T, 1, 0)
    for (l = 1; l <= p; l++) {
        Z = Z + Y[|p + 1 - l, 1 \ p + T - l, M|]
        xx = xx + rowsum(Y[|p + 1 - l, 1 \ p + T - l, M|]:^2)
    }
    // one lag of the predetermined variables
    if (q > 0) {
        Z = Z, Wraw[|p, 1 \ p + T - 1, q|]
        xx = xx + rowsum(Z[|1, M + 1 \ T, M + q|]:^2)
    }
    X = J(T, 1, NULL)
    for (t = 1; t <= T; t++) {
        XX = J(M, d, .)
        for (r = 1; r <= d; r++) XX[., r] = *In[r] * Z[t, .]'
        X[t] = &(XX * 1)
    }
    // constant-coefficient version: OLS, then one feasible GLS pass
    Oi = I(M)
    E = J(T, M, .)
    for (it = 1; it <= 2; it++) {
        Q = J(d, d, 0)
        x = J(d, 1, 0)
        for (t = 1; t <= T; t++) {
            Q = Q + cross(*X[t], Oi) * *X[t]
            x = x + cross(*X[t], Oi) * y[t, .]'
        }
        a0 = invsym(Q) * x
        for (t = 1; t <= T; t++) E[t, .] = y[t, .] - (*X[t] * a0)'
        S0 = cross(E, E) / T
        if (T < 2 * M) S0 = .5 * S0 + .5 * diag(S0)
        Oi = invsym(S0)
    }
    R0 = I(d) * mean(_xpsb_arvar(Y, p)')
    z0 = (z0u < . ? z0u : M + 50)
    Om = S0
    S1 = z0 * S0
    nb = max(blk)
    bf = J(nb, 1, (tvp ? .01 : 1e-10))
    bv = bf[blk]
    tb = J(d, 1, 0)
    mu = J(nb, 1, 0)
    ps = J(nb, 1, 1)
    s2 = (exact ? 0 : .01)
    sg = 1 :+ s2 * xx
    cc = .005
    ac = 0
    tot = burn + draws
    nk = floor(draws / thin)
    Td = J(nk, d * (T + 1), .)
    Bd = J(nk, nb + 1, .)
    Ls = J(nk, 1, .)
    Om1 = J(M, M, 0)
    m = M * (shk > 0 ? G : M) * (H + 1)
    ni = min((nk, max((200, floor(2.5e7 / m)))))
    st = ceil(nk / ni)
    ni = floor(nk / st)
    Rd = J(ni, m, .)
    Cnd = J(0, 0, .)
    if (cname != "") Cnd = st_matrix(cname)
    if (fh > 0) Fd = J(nk, M * fh, .)
    t0 = T
    if (irft < .) t0 = sum(tt[|p + 1 \ p + T|] :<= irft)
    if (t0 < 1) t0 = 1
    g0 = 0
    for (it = 1; it <= tot; it++) {
        ll = _xpsb_kf(y, X, Oi, ln(det(Om)), sg, rho, tb, bv, a0, R0, af = ., Pf)
        th = _xpsb_ck(af, Pf, rho, tb, bv, a0, R0)
        for (t = 1; t <= T; t++) E[t, .] = y[t, .] - (*X[t] * th[., t + 1])'
        Oi = _xpsb_wish(S1 + cross(E, 1 :/ sg, E), z0 + T)
        Om = invsym(Oi)
        Ph = (th[|1, 2 \ d, T + 1|] - rho * th[|1, 1 \ d, T|])
        if (rho < 1) {
            v = rowsum(Ph)
            for (r = 1; r <= d; r++) {
                f = blk[r]
                l1 = 1 / ps[f] + (1 - rho)^2 * T / bv[r]
                tb[r] = (mu[f] / ps[f] + (1 - rho) * v[r] / bv[r]) / l1 + rnormal(1, 1, 0, 1) / sqrt(l1)
            }
            for (f = 1; f <= nb; f++) {
                w = (blk :== f)
                l1 = sum(w) / ps[f] + .1
                mu[f] = sum(tb :* w) / ps[f] / l1 + rnormal(1, 1, 0, 1) / sqrt(l1)
                ps[f] = 1 / rgamma(1, 1, 1 + sum(w) / 2, 1 / (.1 + .5 * sum(w :* ((tb :- mu[f]):^2))))
            }
            Ph = Ph :- (1 - rho) * tb
        }
        if (tvp) {
            v = rowsum(Ph:^2)
            for (f = 1; f <= nb; f++) {
                w = (blk :== f)
                bf[f] = 1 / rgamma(1, 1, bpr[1] + T * sum(w) / 2, 1 / (bpr[2] + .5 * sum(v :* w)))
            }
            bv = bf[blk]
        }
        if (exact == 0) {
            // Metropolis step for sigma2
            v = rowsum((E * Oi) :* E)
            s2n = s2 + cc * rnormal(1, 1, 0, 1)
            if (s2n > 0) {
                l0 = -(apr[1] / 2 + 1) * ln(s2) - apr[2] / (2 * s2) - .5 * sum(M * ln(sg) + v :/ sg)
                w = 1 :+ s2n * xx
                l1 = -(apr[1] / 2 + 1) * ln(s2n) - apr[2] / (2 * s2n) - .5 * sum(M * ln(w) + v :/ w)
                if (ln(runiform(1, 1)) < l1 - l0) {
                    s2 = s2n
                    sg = w
                    ac = ac + 1
                }
            }
            if (it <= burn & mod(it, 50) == 0) {
                if (ac / 50 > .35) cc = cc * 1.3
                if (ac / 50 < .2) cc = cc * .7
                ac = 0
            }
            if (it == burn) ac = 0
        }
        _xpsb_dots(it, tot, dots)
        if (it > burn & mod(it - burn, thin) == 0 & g0 < nk) {
            g0 = g0 + 1
            Ls[g0] = ll
            Td[g0, .] = vec(th')'
            Bd[g0, .] = (bf', s2)
            Om1 = Om1 + Om
            if (mod(g0, st) == 0 & g0 / st <= ni) {
                L = _xpsv_chol((sd' * sd) :* Om)
                if (shk > 0) L = L[|1, (shk - 1) * G + 1 \ M, shk * G|]
                Rd[g0 / st, .] = _xpsb_tvirf(th[., t0 + 1], rho, tb, bv, In, M, p, L, H, sd)
            }
            if (fh > 0) {
                Fd[g0, .] = vec(_xpsb_fcast(Y, Wraw, th[., T + 1], rho, tb, bv,
                    In, M, q, p, Om, s2, fh, Cnd, m0, sd))'
            }
        }
    }
    e = (100 - level) / 200
    O = J(0, 2, .)
    for (r = 1; r <= d; r++) O = O \ (J(T + 1, 1, r), tt[|p \ p + T|])
    st_matrix("r(theta)", (O, _xpsb_sum(Td, e, 1 - e)))
    st_matrix("r(blk)", blk')
    st_matrix("r(hyper)", _xpsb_sum(Bd, e, 1 - e))
    Om1 = Om1 / g0
    st_matrix("r(Omega)", (sd' * sd) :* Om1)
    // marginal likelihood: harmonic mean, maximum and Schwarz
    mx = max(-Ls)
    st_numscalar("r(ml_hm)", -(mx + ln(mean(exp(-Ls :- mx)))))
    st_numscalar("r(ll_max)", max(Ls))
    K1 = M * (M + 1) / 2 + (tvp ? nb : 0) + (exact ? 0 : 1)
    st_numscalar("r(npar)", K1)
    st_numscalar("r(schwarz)", max(Ls) - .5 * K1 * ln(T))
    st_numscalar("r(accept)", (exact ? . : ac / draws))
    st_matrix("r(diag)", _xpsb_diag(Ls))
    if (chib & exact & rho == 1) {
        x = mean(Bd)'
        st_numscalar("r(ml_chib)", _xpsb_chib(y, X, a0, R0, blk, nb, tvp, Om1,
            x[|1 \ nb|], S1, z0, bpr, min((draws, 2000))))
    }
    st_matrix("r(chain)", (Ls, Bd)[|1, 1 \ min((g0, 5000)), nb + 2|])
    Rd = select(Rd, rowmissing(Rd) :== 0)
    O = _xpsv_irfkey((shk > 0 ? G : M), M, H)
    if (shk > 0) O[., 1] = O[., 1] :+ (shk - 1) * G
    _xpsb_keep((O, _xpsb_sum(Rd, e, 1 - e)))
    st_numscalar("r(irfdraws)", rows(Rd))
    st_numscalar("r(irfdate)", tt[p + t0])
    if (fh > 0) _xpsb_fout(Fd, Yall, rows(Y), N, G, fh, e, ids, hold)
    st_matrix("r(ids)", ids)
    st_numscalar("r(N_g)", N)
    st_numscalar("r(T)", T)
    st_numscalar("r(d)", d)
    st_numscalar("r(kept)", g0)
}

// ======================================================================
// 2. Canova and Ciccarelli (2004)
// ======================================================================
// variable order for unit i: its own block first (the role of E_i)
real rowvector _xpsb_ownord(real scalar i, real scalar N, real scalar G)
{
    real rowvector o
    real scalar j
    o = ((i - 1) * G + 1)..(i * G)
    for (j = 1; j <= N; j++) {
        if (j != i) o = o, (((j - 1) * G + 1)..(j * G))
    }
    return(o)
}

// Y: wide T x NG; regressors for periods t1..t2
real matrix _xpsb_ownreg(real matrix Y, real scalar i, real scalar N,
    real scalar G, real scalar p, real scalar det, real scalar t1, real scalar t2)
{
    real matrix Z, B
    real rowvector o
    real scalar l
    o = _xpsb_ownord(i, N, G)
    Z = J(t2 - t1 + 1, 0, .)
    for (l = 1; l <= p; l++) {
        B = Y[|t1 - l, 1 \ t2 - l, N * G|]
        Z = Z, B[., o]
    }
    if (det) Z = Z, J(rows(Z), 1, 1)
    return(Z)
}

// M x Mp matrix of lag coefficients from k x G blocks C[i] (own ordering)
real matrix _xpsb_ownback(pointer(real matrix) colvector C, real scalar G, real scalar p)
{
    real matrix A, B
    real rowvector o
    real scalar i, j, l, N, M
    N = rows(C)
    M = N * G
    A = J(M, M * p, .)
    for (i = 1; i <= N; i++) {
        o = _xpsb_ownord(i, N, G)
        B = *C[i]
        for (l = 1; l <= p; l++) {
            for (j = 1; j <= M; j++) {
                A[|(i - 1) * G + 1, (l - 1) * M + o[j] \ i * G, (l - 1) * M + o[j]|] =
                    B[(l - 1) * M + j, .]'
            }
        }
    }
    return(A)
}

// Minnesota-type diagonal, section 4.2: tightness p1, decay p2, others p3, exogenous p4
real colvector _xpsb_minn(real scalar p1, real scalar p2, real scalar p3,
    real scalar p4, real rowvector sg, real scalar N, real scalar p, real scalar det)
{
    real colvector v
    real scalar l, u, g, G
    G = cols(sg)
    v = J(0, 1, .)
    for (l = 1; l <= p; l++) {
        for (u = 1; u <= N; u++) {
            for (g = 1; g <= G; g++) {
                v = v \ (p1 * (u > 1 ? p3 : 1) / (l^p2 * sg[g]))^2
            }
        }
    }
    if (det) v = v \ (p1 * p4)^2
    return(v)
}

// separable covariance Sigma (N x N) and H (G x G) from residuals (flip-flop)
void _xpsb_sep(real matrix E, real scalar N, real scalar G, real matrix Sg, real matrix H)
{
    real matrix Hi, Si, Ei, Ej
    real scalar T, i, j, it, s
    T = rows(E)
    H = J(G, G, 0)
    for (i = 1; i <= N; i++) {
        Ei = _xpsv_blk(E, i, G)
        H = H + cross(Ei, Ei) / (T * N)
    }
    Sg = I(N)
    for (it = 1; it <= 30; it++) {
        Hi = invsym(H)
        for (i = 1; i <= N; i++) {
            Ei = _xpsv_blk(E, i, G)
            for (j = 1; j <= i; j++) {
                Ej = _xpsv_blk(E, j, G)
                Sg[i, j] = sum((Ei * Hi) :* Ej) / (T * G)
                Sg[j, i] = Sg[i, j]
            }
        }
        if (T * G < 3 * N) Sg = .5 * Sg + .5 * diag(Sg)
        s = trace(Sg) / N
        Sg = Sg / s
        Si = invsym(Sg)
        H = J(G, G, 0)
        for (i = 1; i <= N; i++) {
            Ei = _xpsv_blk(E, i, G)
            for (j = 1; j <= N; j++) {
                H = H + Si[i, j] * cross(Ei, _xpsv_blk(E, j, G)) / (T * N)
            }
        }
        H = _xpsv_sym(H)
    }
}

// empirical-Bayes filter, eqs (13)-(20): state (alpha_1..alpha_N, theta)
// h: nine hyperparameters. Returns the log predictive density
real scalar _xpsb_ebfilter(real matrix y, pointer(real matrix) colvector X,
    real matrix Sg, real matrix H, real rowvector h, real rowvector sg,
    real scalar p, real scalar det, real scalar pm, real colvector a, real matrix P,
    real matrix path)
{
    real matrix Ha, Z, PZ, F, L, W, Q0, Q1, Ou
    real colvector da, dt, db, m1, m0, v, tix, aix
    real scalar N, G, k, n, T, t, i, g, ll, rho, kG
    N = rows(Sg)
    G = rows(H)
    k = cols(*X[1])
    kG = k * G
    n = (N + 1) * kG
    T = rows(y)
    da = _xpsb_minn(h[1], h[4], h[5], h[6], sg, N, p, det)
    dt = _xpsb_minn(h[2], h[4], h[5], h[6], sg, N, p, det)
    db = _xpsb_minn(h[3], h[4], h[5], h[6], sg, N, p, det)
    rho = h[7]
    m1 = J(kG, 1, 0)
    for (g = 1; g <= G; g++) m1[(g - 1) * k + g] = pm
    m0 = (1 - h[9]) * m1
    a = (J(N, 1, 1) # (h[9] * m1)) \ m0
    Ha = J(N, N, 1) # (H # diag(db)) + I(N) # (H # diag(da))
    P = blockdiag(Ha, H # diag(dt))
    tix = (N * kG) :+ (1::kG)
    aix = (1::(N * kG))
    Q0 = H # diag(((1 - rho)^2 + h[8]) * dt)
    Ou = Sg # H
    ll = 0
    path = J(T, 2 * G, .)
    for (t = 1; t <= T; t++) {
        // prediction
        a[tix] = rho * a[tix] + (1 - rho) * m0
        Q1 = P[|1, N * kG + 1 \ N * kG, n|] * rho
        P[|1, N * kG + 1 \ N * kG, n|] = Q1
        P[|N * kG + 1, 1 \ n, N * kG|] = Q1'
        P[|N * kG + 1, N * kG + 1 \ n, n|] = rho^2 * P[|N * kG + 1, N * kG + 1 \ n, n|] + Q0
        // observation matrix
        Z = J(N * G, n, 0)
        for (i = 1; i <= N; i++) {
            W = I(G) # (*X[i])[t, .]
            Z[|(i - 1) * G + 1, (i - 1) * kG + 1 \ i * G, i * kG|] = W
            Z[|(i - 1) * G + 1, N * kG + 1 \ i * G, n|] = W
        }
        PZ = P * Z'
        F = _xpsv_sym(Z * PZ + Ou)
        L = cholesky(F)
        if (hasmissing(L)) return(.)
        v = y[t, .]' - Z * a
        W = solvelower(L, (v, PZ'))
        ll = ll - .5 * (N * G * ln(2 * pi()) + 2 * sum(ln(diagonal(L))) + cross(W[., 1], W[., 1]))
        PZ = W[|1, 2 \ N * G, n + 1|]
        a = a + PZ' * W[., 1]
        P = P - cross(PZ, PZ)
        for (g = 1; g <= G; g++) {
            path[t, g] = a[N * kG + (g - 1) * k + g]
            path[t, G + g] = sqrt(max((P[N * kG + (g - 1) * k + g, N * kG + (g - 1) * k + g], 0)))
        }
    }
    P = _xpsv_sym(P)
    return(ll)
}

real rowvector _xpsb_ebpar(real rowvector q)
{
    real rowvector h
    h = exp(q)
    h[7] = invlogit(q[7])
    h[9] = invlogit(q[9])
    return(h)
}

void _xpsb_ebeval(real scalar todo, real rowvector q, real matrix y,
    pointer(real matrix) colvector X, real matrix Sg, real matrix H,
    real rowvector sg, real rowvector pdet, real scalar v, real rowvector gr, real matrix He)
{
    real matrix P, path
    real colvector a
    v = _xpsb_ebfilter(y, X, Sg, H, _xpsb_ebpar(q), sg, pdet[1], pdet[2], pdet[3],
        a = ., P = ., path = .)
}

// forecasts from one draw: C[i] = unit parts, th = common part (k x G)
real matrix _xpsb_tvfcast(real matrix Y, pointer(real matrix) colvector C,
    real matrix th0, real matrix thbar, real scalar rho, real matrix LO,
    real matrix LV, real matrix LS, real matrix LH, real scalar p, real scalar det,
    real scalar fh)
{
    real matrix Yx, R, th, E
    real scalar N, G, h, n, i
    real rowvector r
    N = rows(C)
    G = cols(th0)
    Yx = Y
    th = th0
    R = J(fh, N * G, .)
    for (h = 1; h <= fh; h++) {
        th = rho * th + (1 - rho) * thbar + LO * rnormal(rows(LO), G, 0, 1) * LV'
        n = rows(Yx) + 1
        Yx = Yx \ J(1, N * G, 0)
        E = LS * rnormal(N, G, 0, 1) * LH'
        r = J(1, N * G, .)
        for (i = 1; i <= N; i++) {
            r[|(i - 1) * G + 1 \ i * G|] = _xpsb_ownreg(Yx, i, N, G, p, det, n, n) *
                (*C[i] + th) + E[i, .]
        }
        Yx[n, .] = r
        R[h, .] = r
    }
    return(R)
}

void _xpsv_tvp_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar p, real scalar det,
    real scalar eb, real rowvector hyp, real scalar opt, real scalar maxit,
    real rowvector arch, real scalar pm, real scalar draws, real scalar burn,
    real scalar thin, real scalar H, real scalar fh, real scalar level,
    real scalar shk, real scalar dots, real scalar hold)
{
    real matrix Y, Yall, y, E, Sg, Hm, P, path, L, Rd, Fd, Cd, Ud, A, O, TP, F, U, S, Z, ZZi
    real colvector ids, tt, a, z, tix
    real rowvector s2, q, h, r
    real scalar N, G, M, k, kG, T, i, g, j, nk, e, ll, c0, m, ni, st
    pointer(real matrix) colvector X, C
    transmorphic Sp

    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., G = .)
    if (hasmissing(Y)) {
        errprintf("tvp requires a balanced panel without gaps\n")
        exit(459)
    }
    N = rows(ids)
    M = N * G
    Yall = Y
    if (hold > 0) Y = Y[|1, 1 \ rows(Y) - hold, M|]
    T = rows(Y) - p
    y = Y[|p + 1, 1 \ p + T, M|]
    k = M * p + det
    kG = k * G
    X = J(N, 1, NULL)
    for (i = 1; i <= N; i++) X[i] = &(_xpsb_ownreg(Y, i, N, G, p, det, p + 1, p + T) * 1)
    // scales: univariate AR residuals
    s2 = colshape(_xpsb_arvar(Y, p)', G)
    s2 = sqrt(mean(s2))
    E = J(T, M, .)
    for (j = 1; j <= M; j++) {
        _xpsv_reg(Y[., j], p, 1, O = ., Z = ., tix = .)
        _xpsv_ols(O, Z, 1, F = ., U = ., S = ., ZZi = .)
        E[., j] = U
    }
    _xpsb_sep(E, N, G, Sg = ., Hm = .)
    e = (100 - level) / 200
    h = hyp
    nk = floor(draws / thin)
    Fd = J(nk, max((1, M * fh)), .)
    Cd = J(nk, kG, .)
    Ud = J(nk, N * kG, .)
    m = M * (shk > 0 ? G : M) * (H + 1)
    ni = min((nk, max((200, floor(2.5e7 / m)))))
    st = ceil(nk / ni)
    ni = floor(nk / st)
    Rd = J(ni, m, .)
    C = J(N, 1, NULL)
    if (eb) {
        if (opt) {
            q = ln(h)
            q[7] = logit(min((h[7], .9999)))
            q[9] = logit(min((max((h[9], .0001)), .9999)))
            Sp = optimize_init()
            optimize_init_evaluator(Sp, &_xpsb_ebeval())
            optimize_init_evaluatortype(Sp, "d0")
            optimize_init_technique(Sp, "nm")
            optimize_init_nmsimplexdeltas(Sp, J(1, 9, .5))
            optimize_init_argument(Sp, 1, y)
            optimize_init_argument(Sp, 2, X)
            optimize_init_argument(Sp, 3, Sg)
            optimize_init_argument(Sp, 4, Hm)
            optimize_init_argument(Sp, 5, s2)
            optimize_init_argument(Sp, 6, (p, det, pm))
            optimize_init_params(Sp, q)
            optimize_init_conv_maxiter(Sp, maxit)
            optimize_init_conv_warning(Sp, "off")
            optimize_init_tracelevel(Sp, "none")
            optimize_init_conv_ptol(Sp, 1e-3)
            optimize_init_conv_vtol(Sp, 1e-5)
            (void) _optimize(Sp)
            h = _xpsb_ebpar(optimize_result_params(Sp))
            st_numscalar("r(converged)", optimize_result_converged(Sp))
        }
        ll = _xpsb_ebfilter(y, X, Sg, Hm, h, s2, p, det, pm, a = ., P = ., path = .)
        if (ll >= .) {
            errprintf("the filter failed; change hyper()\n")
            exit(498)
        }
        st_numscalar("r(lpd)", ll)
        // theta path of the own first lag: median equals mean, normal bands
        c0 = invnormal(1 - e)
        TP = J(0, 7, .)
        for (g = 1; g <= G; g++) {
            TP = TP \ (J(T, 1, g), tt[|p + 1 \ p + T|], path[., g], path[., G + g], path[., g],
                path[., g] - c0 * path[., G + g], path[., g] + c0 * path[., G + g])
        }
        L = _xpsv_chol(P)
        O = _xpsb_minn(h[2], h[4], h[5], h[6], s2, N, p, det)
        S = J(k, G, 0)
        for (g = 1; g <= G; g++) S[g, g] = (1 - h[9]) * pm
        c0 = 0
        for (j = 1; j <= nk; j++) {
            z = a + L * rnormal(rows(a), 1, 0, 1)
            F = colshape(z[|N * kG + 1 \ (N + 1) * kG|], k)'
            U = J(k, G, 0)
            for (i = 1; i <= N; i++) {
                A = colshape(z[|(i - 1) * kG + 1 \ i * kG|], k)'
                C[i] = &(A * 1)
                U = U + A / N
                Ud[|j, (i - 1) * kG + 1 \ j, i * kG|] = vec(A + F)'
            }
            Cd[j, .] = vec(U + F)'
            if (fh > 0) {
                Fd[j, .] = vec(_xpsb_tvfcast(Y, C, F, S, h[7], diag(sqrt(h[8] * O)),
                    _xpsv_chol(Hm), _xpsv_chol(Sg), _xpsv_chol(Hm), p, det, fh))'
            }
            if (mod(j, st) == 0 & j / st <= ni) {
                for (i = 1; i <= N; i++) C[i] = &((*C[i] + F) * 1)
                A = _xpsb_ownback(C, G, p)
                O = _xpsv_chol(Sg # Hm)
                if (shk > 0) O = O[|1, (shk - 1) * G + 1 \ M, shk * G|]
                Rd[j / st, .] = _xpsv_irfrow(A, O, H, J(1, M, 0))
                O = _xpsb_minn(h[2], h[4], h[5], h[6], s2, N, p, det)
            }
            _xpsb_dots(j, nk, dots)
        }
        st_matrix("r(SigmaN)", Sg)
        st_matrix("r(H)", Hm)
    }
    else {
        _xpsb_tvgibbs(y, Y, X, Sg, Hm, h, s2, p, det, arch, pm, draws, burn, thin, H, fh,
            shk, dots, st, ni, Cd, Ud, Rd, Fd, TP = ., tt, e)
    }
    st_matrix("r(hyper)", h)
    st_matrix("r(theta)", TP)
    st_matrix("r(bbar)", _xpsb_sum(Cd, e, 1 - e))
    O = colshape(mean(Ud)', kG)
    st_matrix("r(bunits)", (ids, O))
    st_matrix("r(sdunits)", (ids, colshape(_xpsv_sd(Ud)', kG)))
    Rd = select(Rd, rowmissing(Rd) :== 0)
    O = _xpsv_irfkey((shk > 0 ? G : M), M, H)
    if (shk > 0) O[., 1] = O[., 1] :+ (shk - 1) * G
    _xpsb_keep((O, _xpsb_sum(Rd, e, 1 - e)))
    st_numscalar("r(irfdraws)", rows(Rd))
    if (fh > 0) _xpsb_fout(Fd, Yall, rows(Y), N, G, fh, e, ids, hold)
    st_matrix("r(ids)", ids)
    st_numscalar("r(N_g)", N)
    st_numscalar("r(T)", T)
    st_numscalar("r(k)", k)
    st_numscalar("r(kept)", nk)
}

// Gibbs sampler of section 4.1 and appendix A.
// Ab, B[i], Th: k x G matrices with the equations in the columns
void _xpsb_tvgibbs(real matrix y, real matrix Y, pointer(real matrix) colvector X,
    real matrix Sg0, real matrix H0, real rowvector h, real rowvector sg,
    real scalar p, real scalar det, real rowvector arch, real scalar pm,
    real scalar draws, real scalar burn, real scalar thin, real scalar Hor,
    real scalar fh, real scalar shk, real scalar dots, real scalar st, real scalar ni,
    real matrix Cd, real matrix Ud, real matrix Rd, real matrix Fd, real matrix TP,
    real colvector tt, real scalar e)
{
    real matrix Si, Hi, V, Vi, W1, W2, O1i, O2i, Ab, Mu, M0, P0, Q, R, E, D, Th, T0, A, O, Yr, af, Pp, Pn, J1, U
    real matrix Pi, Td, K1, PhI, Sgm, Hm, Sacc, Hacc, Kb
    real colvector db, xi, b, ap, a, hy, w
    real scalar N, G, k, kG, T, i, j, t, g, it, tot, g0, rho, w1, w2, s0, h0, nk, c, M, x0
    pointer(real matrix) colvector B, Yi, Pf, Xt, C
    pointer(real matrix) matrix XX

    N = rows(Sg0)
    G = rows(H0)
    M = N * G
    k = cols(*X[1])
    kG = k * G
    T = rows(y)
    nk = floor(draws / thin)
    rho = h[7]
    // variance of the shocks to theta: Om2_t = xi_t * Om20
    xi = J(T, 1, .)
    for (t = 1; t <= T; t++) {
        xi[t] = arch[1]^t + arch[2] * (arch[1] < 1 ? (1 - arch[1]^t) / (1 - arch[1]) : t)
        if (arch[1] == 0) xi[t] = arch[2]
    }
    V = diag(H0)
    Vi = invsym(V)
    db = _xpsb_minn(h[3], h[4], h[5], h[6], sg, N, p, det)
    PhI = diag(1 :/ db)
    w1 = k + 2
    w2 = k + 2
    s0 = N + 2
    h0 = G + 2
    W1 = diag(_xpsb_minn(h[1], h[4], h[5], h[6], sg, N, p, det)) * (w1 - k - 1)
    W2 = diag(_xpsb_minn(h[2], h[4], h[5], h[6], sg, N, p, det)) * (w2 - k - 1)
    Mu = J(k, G, 0)
    for (g = 1; g <= G; g++) Mu[g, g] = pm
    T0 = (1 - h[9]) * Mu
    M0 = T0
    Mu = h[9] * Mu
    Ab = Mu
    O1i = invsym(W1)
    O2i = invsym(W2)
    Si = invsym(Sg0)
    Hi = invsym(H0)
    B = J(N, 1, NULL)
    Yi = B
    C = B
    for (i = 1; i <= N; i++) {
        B[i] = &(Mu * 1)
        Yi[i] = &(_xpsv_blk(y, i, G) * 1)
    }
    XX = J(N, N, NULL)
    for (i = 1; i <= N; i++) {
        for (j = 1; j <= N; j++) XX[i, j] = &(cross(*X[i], *X[j]) * 1)
    }
    Xt = J(T, 1, NULL)
    for (t = 1; t <= T; t++) {
        A = J(N, k, .)
        for (i = 1; i <= N; i++) A[i, .] = (*X[i])[t, .]
        Xt[t] = &(A * 1)
    }
    Th = J(T, kG, 0) :+ vec(T0)'
    Td = J(nk, T * G, .)
    Sacc = J(N, N, 0)
    Hacc = J(G, G, 0)
    tot = burn + draws
    g0 = 0
    P0 = H0 * (h0 - G - 1)
    Kb = Sg0 * (s0 - N - 1)
    for (it = 1; it <= tot; it++) {
        // --- unit effects alpha
        Q = J(N * kG, N * kG, .)
        b = J(N * kG, 1, 0)
        E = J(T, M, .)
        for (i = 1; i <= N; i++) {
            R = J(T, G, .)
            for (g = 1; g <= G; g++) {
                R[., g] = rowsum(*X[i] :* Th[|1, (g - 1) * k + 1 \ T, g * k|])
            }
            E[|1, (i - 1) * G + 1 \ T, i * G|] = *Yi[i] - R
        }
        for (i = 1; i <= N; i++) {
            R = J(T, G, 0)
            for (j = 1; j <= N; j++) {
                Q[|(i - 1) * kG + 1, (j - 1) * kG + 1 \ i * kG, j * kG|] = Si[i, j] * (Hi # (*XX[i, j]))
                R = R + Si[i, j] * _xpsv_blk(E, j, G)
            }
            Q[|(i - 1) * kG + 1, (i - 1) * kG + 1 \ i * kG, i * kG|] =
                Q[|(i - 1) * kG + 1, (i - 1) * kG + 1 \ i * kG, i * kG|] + Vi # O1i
            b[|(i - 1) * kG + 1 \ i * kG|] = vec(cross(*X[i], R) * Hi + O1i * Ab * Vi)
        }
        b = _xpsb_ndraw(_xpsv_sym(Q), b)
        A = J(k, G, 0)
        for (i = 1; i <= N; i++) {
            B[i] = &(colshape(b[|(i - 1) * kG + 1 \ i * kG|], k)' * 1)
            A = A + *B[i]
        }
        // --- common mean, Om1
        Ab = colshape(_xpsb_ndraw(Vi # (N * O1i + PhI), vec((O1i * A + PhI * Mu) * Vi)), k)'
        A = W1
        for (i = 1; i <= N; i++) A = A + (*B[i] - Ab) * Vi * (*B[i] - Ab)'
        O1i = _xpsb_wish(A, w1 + N * G)
        // --- time-varying part: filter and simulation smoother given theta_0
        Yr = J(T, M, .)
        for (i = 1; i <= N; i++) {
            Yr[|1, (i - 1) * G + 1 \ T, i * G|] = *Yi[i] - *X[i] * *B[i]
        }
        K1 = V # invsym(O2i)
        af = J(kG, T, .)
        Pf = J(T, 1, NULL)
        a = vec(T0)
        Pn = J(kG, kG, 0)
        for (t = 1; t <= T; t++) {
            ap = rho * a + (1 - rho) * vec(T0)
            Pp = _xpsv_sym(rho^2 * Pn + xi[t] * K1)
            Pi = cholinv(Pp)
            A = cross(*Xt[t], Si)
            D = rowshape(Yr[t, .], N) - *Xt[t] * colshape(ap, k)'
            Pn = _xpsv_sym(cholinv(_xpsv_sym(Pi + Hi # (A * *Xt[t]))))
            a = ap + Pn * vec(A * D * Hi)
            af[., t] = a
            Pf[t] = &(Pn * 1)
        }
        b = af[., T] + _xpsv_chol(Pn) * rnormal(kG, 1, 0, 1)
        Th[T, .] = b'
        for (t = T - 1; t >= 1; t--) {
            Pn = *Pf[t]
            Pp = _xpsv_sym(rho^2 * Pn + xi[t + 1] * K1)
            J1 = rho * Pn * cholinv(Pp)
            b = af[., t] + J1 * (b - rho * af[., t] - (1 - rho) * vec(T0)) +
                _xpsv_chol(Pn - rho * J1 * Pn) * rnormal(kG, 1, 0, 1)
            Th[t, .] = b'
        }
        // --- theta_0: prior N(M0, V#Om20), theta_1 = theta_0 + e_1
        x0 = 1 + 1 / xi[1]
        w = vec(M0) + Th[1, .]' / xi[1]
        for (t = 2; t <= T; t++) {
            x0 = x0 + (1 - rho)^2 / xi[t]
            w = w + (1 - rho) / xi[t] * (Th[t, .] - rho * Th[t - 1, .])'
        }
        w = w / x0 + _xpsv_chol(K1) * rnormal(kG, 1, 0, 1) / sqrt(x0)
        T0 = colshape(w, k)'
        // --- Om20
        A = W2 + (T0 - M0) * Vi * (T0 - M0)'
        for (t = 1; t <= T; t++) {
            if (t == 1) D = colshape(Th[1, .]', k)' - T0
            else D = colshape((Th[t, .] - rho * Th[t - 1, .])', k)' - (1 - rho) * T0
            A = A + D * Vi * D' / xi[t]
        }
        O2i = _xpsb_wish(A, w2 + (T + 1) * G)
        // --- Sigma and H
        for (i = 1; i <= N; i++) {
            R = J(T, G, .)
            for (g = 1; g <= G; g++) {
                R[., g] = rowsum(*X[i] :* Th[|1, (g - 1) * k + 1 \ T, g * k|])
            }
            E[|1, (i - 1) * G + 1 \ T, i * G|] = Yr[|1, (i - 1) * G + 1 \ T, i * G|] - R
        }
        A = Kb
        for (i = 1; i <= N; i++) {
            for (j = 1; j <= N; j++) {
                A[i, j] = A[i, j] + sum((_xpsv_blk(E, i, G) * Hi) :* _xpsv_blk(E, j, G))
            }
        }
        Si = _xpsb_wish(A, s0 + G * T)
        A = P0
        for (i = 1; i <= N; i++) {
            for (j = 1; j <= N; j++) {
                A = A + Si[i, j] * cross(_xpsv_blk(E, i, G), _xpsv_blk(E, j, G))
            }
        }
        Hi = _xpsb_wish(A, h0 + N * T)
        _xpsb_dots(it, tot, dots)
        // --- store
        if (it > burn & mod(it - burn, thin) == 0 & g0 < nk) {
            g0 = g0 + 1
            Sgm = invsym(Si)
            Hm = invsym(Hi)
            c = trace(Sgm) / N
            Sacc = Sacc + Sgm / c
            Hacc = Hacc + Hm * c
            U = colshape(Th[T, .]', k)'
            Cd[g0, .] = vec(Ab + U)'
            for (i = 1; i <= N; i++) {
                Ud[|g0, (i - 1) * kG + 1 \ g0, i * kG|] = vec(*B[i] + U)'
            }
            for (g = 1; g <= G; g++) {
                Td[|g0, (g - 1) * T + 1 \ g0, g * T|] = Th[., (g - 1) * k + g]'
            }
            if (fh > 0) {
                Fd[g0, .] = vec(_xpsb_tvfcast(Y, B, U, T0, rho,
                    _xpsv_chol(xi[T] * invsym(O2i)), sqrt(V), _xpsv_chol(Sgm),
                    _xpsv_chol(Hm), p, det, fh))'
            }
            if (mod(g0, st) == 0 & g0 / st <= ni) {
                for (i = 1; i <= N; i++) C[i] = &((*B[i] + U) * 1)
                A = _xpsb_ownback(C, G, p)
                O = _xpsv_chol(Sgm # Hm)
                if (shk > 0) O = O[|1, (shk - 1) * G + 1 \ M, shk * G|]
                Rd[g0 / st, .] = _xpsv_irfrow(A, O, Hor, J(1, M, 0))
            }
        }
    }
    TP = J(0, 2, .)
    for (g = 1; g <= G; g++) TP = TP \ (J(T, 1, g), tt[|p + 1 \ p + T|])
    TP = TP, _xpsb_sum(Td, e, 1 - e)
    st_matrix("r(SigmaN)", Sacc / g0)
    st_matrix("r(H)", Hacc / g0)
}

// first, last, min, max of the posterior median of index i, and its last band
real rowvector _xpsb_thr(real matrix TH, real scalar i)
{
    real matrix X
    X = select(TH, TH[., 1] :== i)
    return((X[1, 5], X[rows(X), 5], min(X[., 5]), max(X[., 5]), X[rows(X), 6], X[rows(X), 7]))
}

// own-lag coefficients of the average unit: K x G*p tables
void _xpsb_owntab(string scalar Bn, real scalar k, real scalar G, real scalar N,
    real scalar p, string scalar B, string scalar S, string scalar P)
{
    real matrix M, b, s
    real colvector r
    real scalar l
    M = st_matrix(Bn)
    b = colshape(M[., 1], k)
    s = colshape(M[., 2], k)
    r = J(0, 1, .)
    for (l = 1; l <= p; l++) r = r \ ((l - 1) * N * G :+ (1::G))
    st_matrix(B, b[., r])
    st_matrix(S, s[., r])
    st_matrix(P, J(G, G * p, .))
}

end
