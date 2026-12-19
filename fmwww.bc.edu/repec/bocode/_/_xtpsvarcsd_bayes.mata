*! _xtpsvarcsd_bayes.mata 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
*! Bayesian engine of xtpsvarcsd, part 1: tools, hierarchical panel VAR, S4

version 14.0
mata:

real scalar _xpsb_ok() return(1)

// ======================================================================
// 0. random draws and helpers
// ======================================================================
// draw from N(Q^-1 b, Q^-1)
real colvector _xpsb_ndraw(real matrix Q, real colvector b)
{
    real matrix L
    L = _xpsv_chol(Q)
    return(solveupper(L', solvelower(L, b) + rnormal(rows(b), 1, 0, 1)))
}

// W ~ Wishart(S^-1, df), that is W^-1 ~ IW(S, df)
real matrix _xpsb_wish(real matrix S, real scalar df)
{
    real matrix L, A
    real scalar n, i, j
    n = rows(S)
    L = _xpsv_chol(invsym(_xpsv_sym(S)))
    A = J(n, n, 0)
    for (i = 1; i <= n; i++) {
        A[i, i] = sqrt(rchi2(1, 1, df - i + 1))
        for (j = 1; j < i; j++) A[i, j] = rnormal(1, 1, 0, 1)
    }
    A = L * A
    return(A * A')
}

real scalar _xpsb_beta(real scalar a, real scalar b)
{
    real scalar x, y
    x = rgamma(1, 1, a, 1)
    y = rgamma(1, 1, b, 1)
    return(min((max((x / (x + y), 1e-6)), 1 - 1e-6)))
}

real scalar _xpsb_lngmv(real scalar n, real scalar a)
{
    real scalar j, s
    s = n * (n - 1) / 4 * ln(pi())
    for (j = 1; j <= n; j++) s = s + lngamma(a + (1 - j) / 2)
    return(s)
}

// log density of W ~ Wishart(S^-1, v)
real scalar _xpsb_lnwish(real matrix W, real matrix S, real scalar v)
{
    real scalar n
    n = rows(W)
    return((v - n - 1) / 2 * ln(det(W)) - .5 * trace(S * W) + v / 2 * ln(det(S)) -
        v * n / 2 * ln(2) - _xpsb_lngmv(n, v / 2))
}

// residual variance of a univariate AR(p) with constant, for each column
real rowvector _xpsb_arvar(real matrix Y, real scalar p)
{
    real matrix y, Z, F, U, S, ZZi
    real colvector tix
    real rowvector r
    real scalar j, q
    r = J(1, cols(Y), .)
    for (j = 1; j <= cols(Y); j++) {
        q = p
        _xpsv_reg(Y[., j], q, 1, y = ., Z = ., tix = .)
        while (q > 1 & rows(y) < q + 3) {
            q = q - 1
            _xpsv_reg(Y[., j], q, 1, y = ., Z = ., tix = .)
        }
        _xpsv_ols(y, Z, 1, F = ., U = ., S = ., ZZi = .)
        r[j] = S[1, 1]
        if (r[j] >= . | r[j] <= 0) r[j] = variance(y)
    }
    return(r)
}

void _xpsb_std(real matrix Y, real scalar centre, real scalar scale,
    real rowvector mu, real rowvector sd)
{
    mu = J(1, cols(Y), 0)
    sd = J(1, cols(Y), 1)
    if (centre) mu = mean(Y)
    if (scale) sd = sqrt(diagonal(variance(Y)))'
    Y = (Y :- mu) :/ sd
}

void _xpsb_dots(real scalar it, real scalar tot, real scalar on)
{
    real scalar s
    if (on) {
        s = max((1, round(tot / 50)))
        if (mod(it, s) == 0) {
            if (it / s <= 50) {
                printf("{txt}.")
                displayflush()
            }
        }
        if (it == tot) printf("{txt} %g draws\n", tot)
    }
}

// summary columns: mean sd median lo hi
real matrix _xpsb_sum(real matrix D, real scalar lo, real scalar hi)
    return((mean(D)', _xpsv_sd(D)', _xpsv_q(D, .5)', _xpsv_q(D, lo)', _xpsv_q(D, hi)'))

real scalar _xpsb_nwvar(real colvector x)
{
    real scalar n, l, j, v
    real colvector d
    n = rows(x)
    d = x :- mean(x)
    l = min((n - 1, floor(4 * (n / 100)^(2 / 9)) + 4))
    v = cross(d, d) / n
    for (j = 1; j <= l; j++) {
        v = v + 2 * (1 - j / (l + 1)) * cross(d[|1 \ n - j|], d[|1 + j \ n|]) / n
    }
    return(max((v, 1e-300)))
}

// chain diagnostics: autocorrelation of order 10 and Geweke z
real rowvector _xpsb_diag(real colvector x)
{
    real scalar n, m, a, b
    real colvector d, x1, x2
    n = rows(x)
    if (n < 40) return((., .))
    d = x :- mean(x)
    m = cross(d, d)
    if (m <= 0) return((., .))
    a = cross(d[|1 \ n - 10|], d[|11 \ n|]) / m
    x1 = x[|1 \ floor(.1 * n)|]
    x2 = x[|ceil(.5 * n) \ n|]
    b = (mean(x1) - mean(x2)) / sqrt(_xpsb_nwvar(x1) / rows(x1) + _xpsb_nwvar(x2) / rows(x2))
    return((a, b))
}

// objects handed back to the ado files
void _xpsb_keep(real matrix X)
{
    external real matrix _xpsb_store
    _xpsb_store = X
}

void _xpsb_tomat(string scalar nm)
{
    external real matrix _xpsb_store
    st_matrix(nm, _xpsb_store)
}

real scalar _xpsb_nrow()
{
    external real matrix _xpsb_store
    return(rows(_xpsb_store))
}

void _xpsb_todata(string scalar stub)
{
    external real matrix _xpsb_store
    real scalar j
    string rowvector v
    st_addobs(rows(_xpsb_store))
    v = J(1, cols(_xpsb_store), "")
    for (j = 1; j <= cols(_xpsb_store); j++) v[j] = stub + strofreal(j)
    (void) st_addvar("double", v)
    st_store(., v, _xpsb_store)
}

void _xpsb_fkeep(real matrix X)
{
    external real matrix _xpsb_fstore
    _xpsb_fstore = X
}

void _xpsb_ftomat(string scalar nm)
{
    external real matrix _xpsb_fstore
    st_matrix(nm, _xpsb_fstore)
}

// ======================================================================
// 1. Gilhooly, Weale and Wieladek (2012)
// ======================================================================
// identification: 1 short run, 2 long run, 3 mixed (their scheme II)
real matrix _xpsb_hident(real matrix S, real matrix A, real scalar type)
{
    real scalar K, h, x
    real matrix R, C1, C0, B, V
    if (type <= 2) return(_xpsv_ident(S, A, type))
    K = rows(A)
    h = K / 2
    R = luinv(_xpsv_A1(A))
    C0 = J(K, K, 0)
    C1 = J(h, K, 0)
    for (x = 1; x <= h; x++) C1[x, .] = R[x, .] / R[x, x]
    C0[|1, 1 \ h, K|] = C1
    C0[|h + 1, 1 \ K, h|] = I(h)
    // rows of C0_22 by instrumental variables, instruments eps_1 = C1*u
    B = C1 * S
    C0[|h + 1, h + 1 \ K, K|] = -(luinv(B[|1, h + 1 \ h, K|]) * B[|1, 1 \ h, h|])'
    B = luinv(C0)
    V = C0 * S * C0'
    return(B :* sqrt(diagonal(V))')
}

// one draw of the historical decomposition, eq (13).
// HD columns: unit time variable | data baseline factors shock1..shockK
void _xpsb_hd(real matrix HD, real matrix A, real matrix B, real matrix y,
    real matrix U, real matrix F, real colvector d, real colvector eqf,
    real scalar nF, real scalar p, real scalar o, real scalar hd0t,
    real colvector tm)
{
    real scalar T, K, t, s, l, t0, n, r, c
    real matrix eps, Cc, P
    T = rows(y)
    K = cols(y)
    eps = U * luinv(B)'
    t0 = 0
    if (hd0t < .) t0 = sum(tm :<= hd0t)
    for (s = 0; s <= K; s++) {
        if (s == 0) {
            P = J(T, K, 0)
            for (r = 1; r <= nF; r++) P[., eqf[r]] = P[., eqf[r]] + F[., r] * d[r]
        }
        else P = eps[., s] * B[., s]'
        Cc = J(T, K, 0)
        for (t = t0 + 1; t <= T; t++) {
            Cc[t, .] = P[t, .]
            for (l = 1; l <= p; l++) {
                if (t - l >= 1) {
                    Cc[t, .] = Cc[t, .] + Cc[t - l, .] * A[|1, (l - 1) * K + 1 \ K, l * K|]'
                }
            }
        }
        c = 6 + s
        HD[|o + 1, c \ o + T * K, c|] = HD[|o + 1, c \ o + T * K, c|] + vec(Cc)
        HD[|o + 1, 5 \ o + T * K, 5|] = HD[|o + 1, 5 \ o + T * K, 5|] - vec(Cc)
    }
    HD[|o + 1, 4 \ o + T * K, 4|] = HD[|o + 1, 4 \ o + T * K, 4|] + vec(y)
    HD[|o + 1, 5 \ o + T * K, 5|] = HD[|o + 1, 5 \ o + T * K, 5|] + vec(y)
}

// share of the sum of squared contributions: factors, shock1..shockK
real matrix _xpsb_hdshare(real matrix HD, real scalar K)
{
    real matrix R, X
    real scalar n
    R = J(K, K + 1, .)
    for (n = 1; n <= K; n++) {
        X = select(HD, HD[., 3] :== n)
        X = colsum(X[|1, 6 \ rows(X), 6 + K|]:^2)
        R[n, .] = X / sum(X)
    }
    return(R)
}

void _xpsv_hbayes_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar p, real scalar det,
    real rowvector nfq, real scalar draws, real scalar burn, real scalar thin,
    real scalar s0, real scalar v0, real scalar ident, real scalar H,
    real rowvector cum, real scalar hd, real scalar hd0t, real scalar level,
    real scalar dots, real scalar pool)
{
    real matrix Y, Li, B, Sd, F, D, Bd, Ld, Rm, HD, U, Z, E, S, S2, Q, A, Im, O, Mn, UM
    real matrix Dd, Fm, X1, Bs, CD, G, Bsq, y1, Lo
    real colvector ids, tt, tix, bb, b, w, num, f, eqf, Tc, hoff
    real matrix rt
    real rowvector sd2
    real scalar K, C, c, n, k, kk, nF, r, it, g0, lam, tot, pr, T, m, s, wi, nk, a1
    pointer(real matrix) colvector y, X, XX, Si, Uu
    pointer(real colvector) colvector TX

    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., K = .)
    C = rows(ids)
    T = rows(Y) - p
    kk = K * p
    nF = sum(nfq)
    if (hasmissing(Y) & nF > 0) {
        errprintf("factors() requires a balanced panel without gaps\n")
        exit(459)
    }
    eqf = J(0, 1, .)
    for (n = 1; n <= K; n++) {
        if (nfq[n] > 0) eqf = eqf \ J(nfq[n], 1, n)
    }
    y = J(C, 1, NULL)
    X = y
    XX = y
    Si = y
    Uu = y
    TX = J(C, 1, NULL)
    Tc = J(C, 1, .)
    Li = J(C, kk * K, .)
    for (c = 1; c <= C; c++) {
        _xpsv_reg(_xpsv_blk(Y, c, K), p, 0, O = ., Z = ., tix = .)
        if (rows(O) < K + det + 1) {
            errprintf("unit %g has too few observations\n", ids[c])
            exit(2001)
        }
        if (det > 0) {
            X1 = J(rows(O), 1, 1)
            if (det == 2) X1 = X1, tix
            Q = invsym(cross(X1, X1))
            O = O - X1 * (Q * cross(X1, O))
            Z = Z - X1 * (Q * cross(X1, Z))
        }
        y[c] = &(O * 1)
        X[c] = &(Z * 1)
        XX[c] = &(cross(Z, Z) * 1)
        TX[c] = &(tix * 1)
        Tc[c] = rows(O) - det
        sd2 = _xpsb_arvar(_xpsv_blk(Y, c, K), p)
        for (n = 1; n <= K; n++) {
            for (k = 1; k <= kk; k++) {
                // inverse of L_c(k,n) = s2(n)/s2(k)
                Li[c, (n - 1) * kk + k] = sd2[mod(k - 1, K) + 1] / sd2[n]
            }
        }
        Si[c] = &(diag(1 :/ sd2) * 1)
        Uu[c] = &(O * 1)
    }
    B = J(C, kk * K, 0)
    bb = J(kk * K, 1, 0)
    lam = (pool ? 1e-10 : .1)
    F = rnormal(T, max((nF, 1)), 0, 1)
    D = J(max((nF, 1)), C, 0)
    for (r = 1; r <= nF; r++) D[r, .] = J(1, C, .1)
    nk = floor(draws / thin)
    Bd = J(nk, kk * K, .)
    Ld = J(nk, 1, .)
    Sd = J(C, K * K, 0)
    Mn = J(C, kk * K, 0)
    Bsq = Mn
    Dd = J(nk, max((nF * C, 1)), .)
    Fm = J(T, max((nF, 1)), 0)
    m = K * K * (H + 1)
    Rm = J(nk, m, .)
    UM = J(C * m, nk, .)
    rt = J(nk, C, .)
    tot = burn + draws
    g0 = 0
    if (hd) {
        HD = J(0, 3, .)
        hoff = J(C, 1, 0)
        for (c = 1; c <= C; c++) {
            hoff[c] = rows(HD)
            for (n = 1; n <= K; n++) {
                HD = HD \ (J(rows(*y[c]), 1, ids[c]), tt[*TX[c]], J(rows(*y[c]), 1, n))
            }
        }
        HD = HD, J(rows(HD), 3 + K, 0)
    }
    for (it = 1; it <= tot; it++) {
        // (4) unit coefficients
        for (c = 1; c <= C; c++) {
            E = *y[c]
            for (r = 1; r <= nF; r++) E[., eqf[r]] = E[., eqf[r]] - F[., r] * D[r, c]
            w = Li[c, .]' / lam
            Q = (*Si[c]) # (*XX[c])
            _diag(Q, diagonal(Q) + w)
            b = _xpsb_ndraw(Q, vec(cross(*X[c], E) * *Si[c]) + w :* bb)
            B[c, .] = b'
            U = E - *X[c] * colshape(b, kk)'
            // (7) residual covariance
            Si[c] = &(_xpsb_wish(cross(U, U), Tc[c]) * 1)
            Uu[c] = &(U * 1)
        }
        // (5) common mean, (6) degree of heterogeneity
        w = colsum(Li)'
        bb = colsum(Li :* B)' :/ w + rnormal(kk * K, 1, 0, 1) :* sqrt(lam :/ w)
        if (pool == 0) {
            s = s0 + sum(Li :* ((B :- bb'):^2))
            lam = 1 / rgamma(1, 1, (C * kk * K + v0) / 2, 2 / s)
        }
        // (8) factors and (9) loadings
        for (r = 1; r <= nF; r++) {
            n = eqf[r]
            pr = 1
            num = J(T, 1, 0)
            for (c = 1; c <= C; c++) {
                U = *Uu[c]
                U[., n] = U[., n] + F[., r] * D[r, c]
                Uu[c] = &(U * 1)
                S = *Si[c]
                pr = pr + D[r, c]^2 * S[n, n]
                num = num + D[r, c] * (U * S[., n])
            }
            f = num / pr + rnormal(T, 1, 0, 1) / sqrt(pr)
            // order of factor r inside its equation: lower triangular loadings
            k = sum(eqf[|1 \ r|] :== n)
            s = cross(f, f)
            for (c = 1; c <= C; c++) {
                U = *Uu[c]
                S = *Si[c]
                D[r, c] = 0
                if (c >= k) {
                    pr = s * S[n, n]
                    D[r, c] = cross(f, U * S[., n]) / pr + rnormal(1, 1, 0, 1) / sqrt(pr)
                }
                U[., n] = U[., n] - f * D[r, c]
                Uu[c] = &(U * 1)
            }
            F[., r] = f
            if (D[r, k] < 0) {
                F[., r] = -f
                D[r, .] = -D[r, .]
            }
        }
        _xpsb_dots(it, tot, dots)
        if (it > burn & mod(it - burn, thin) == 0 & g0 < nk) {
            g0 = g0 + 1
            Bd[g0, .] = bb'
            Ld[g0] = lam
            Mn = Mn + B
            Bsq = Bsq + B:^2
            if (nF > 0) {
                Dd[g0, .] = vec(D')'
                Fm = Fm + F
            }
            Im = J(1, m, 0)
            wi = 0
            for (c = 1; c <= C; c++) {
                A = colshape(B[c, .]', kk)
                S = invsym(*Si[c])
                Sd[c, .] = Sd[c, .] + vec(S)'
                rt[g0, c] = _xpsv_maxroot(A)
                S2 = _xpsb_hident(S, A, ident)
                O = _xpsv_irfrow(A, S2, H, cum)
                UM[|(c - 1) * m + 1, g0 \ c * m, g0|] = O'
                if (hasmissing(O) == 0) {
                    Im = Im + O
                    wi = wi + 1
                }
                if (hd) {
                    _xpsb_hd(HD, A, S2, *y[c], *Uu[c], F, D[., c], eqf, nF, p,
                        hoff[c], hd0t, tt[*TX[c]])
                }
            }
            if (wi > 0) Rm[g0, .] = Im / wi
        }
    }
    a1 = (100 - level) / 200
    Mn = Mn / g0
    Bs = Bsq / g0 - Mn:^2
    Bs = sqrt(Bs :* (Bs :> 0))
    Sd = Sd / g0
    st_matrix("r(bbar)", _xpsb_sum(Bd, a1, 1 - a1))
    st_matrix("r(Vbar)", variance(Bd))
    st_matrix("r(lambda)", _xpsb_sum(Ld, a1, 1 - a1))
    st_matrix("r(lambdadraws)", Ld[|1 \ min((g0, 5000))|])
    st_matrix("r(lambdadiag)", _xpsb_diag(Ld))
    st_matrix("r(bunits)", (ids, Mn))
    st_matrix("r(sdunits)", (ids, Bs))
    st_matrix("r(Sunits)", (ids, Sd))
    st_matrix("r(roots)", (ids, _xpsv_q(rt, .5)'))
    Rm = select(Rm, rowmissing(Rm) :== 0)
    st_matrix("r(irf)", (_xpsv_irfkey(K, K, H), _xpsb_sum(Rm, a1, 1 - a1)))
    O = J(C, m, .)
    for (c = 1; c <= C; c++) O[c, .] = _xpsv_q(UM[|(c - 1) * m + 1, 1 \ c * m, nk|]', .5)
    st_matrix("r(Rcomposite)", (ids, O))
    Lo = J(C, max((nF, 1)), 0)
    if (nF > 0) {
        Fm = Fm / g0
        st_matrix("r(factors)", (tt[|p + 1 \ p + T|], Fm))
        O = colshape(mean(Dd)', C)
        Lo = O'
        st_matrix("r(loadings)", (ids, Lo))
        st_matrix("r(factoreq)", eqf')
    }
    if (hd) {
        HD[|1, 4 \ rows(HD), cols(HD)|] = HD[|1, 4 \ rows(HD), cols(HD)|] / g0
        st_matrix("r(hdshare)", _xpsb_hdshare(HD, K))
        _xpsb_keep(HD)
    }
    // residual dependence, before and after the factor term
    if (hasmissing(Y) == 0) {
        CD = J(K, 12, .)
        E = J(T, C * K, .)
        G = E
        for (c = 1; c <= C; c++) {
            A = colshape(Mn[c, .]', kk)
            y1 = *y[c] - *X[c] * A'
            G[|1, (c - 1) * K + 1 \ T, c * K|] = y1
            for (r = 1; r <= nF; r++) y1[., eqf[r]] = y1[., eqf[r]] - Fm[., r] * Lo[c, r]
            E[|1, (c - 1) * K + 1 \ T, c * K|] = y1
        }
        for (n = 1; n <= K; n++) {
            CD[|n, 1 \ n, 4|] = _xpsv_cd(G[., _xpsv_eq(n, K, C)])
            CD[|n, 5 \ n, 8|] = _xpsv_cd(E[., _xpsv_eq(n, K, C)])
            CD[|n, 9 \ n, 10|] = _xpsv_puy(G[., _xpsv_eq(n, K, C)], Y, K, p, det)
            CD[|n, 11 \ n, 12|] = _xpsv_puy(E[., _xpsv_eq(n, K, C)], Y, K, p, det)
        }
        st_matrix("r(cd)", CD)
    }
    st_numscalar("r(N_g)", C)
    st_numscalar("r(T)", mean(Tc :+ det))
    st_numscalar("r(nfactors)", nF)
    st_numscalar("r(kept)", g0)
}

// ======================================================================
// 2. Koop and Korobilis (2016): S4
// ======================================================================
// probability that an indicator is one, from two log kernels
real scalar _xpsb_p1(real scalar l1, real scalar l0)
{
    real scalar d
    d = l0 - l1
    if (d > 700) return(0)
    if (d < -700) return(1)
    return(1 / (1 + exp(d)))
}

// log marginal likelihood of a block with precision S, linear term s and
// prior N(0, v I), up to terms free of v
real scalar _xpsb_bml(real matrix S, real colvector s, real scalar v)
{
    real matrix L
    real colvector z
    L = S
    _diag(L, diagonal(L) :+ 1 / v)
    L = _xpsv_chol(L)
    z = solvelower(L, s)
    return(-.5 * rows(S) * ln(v) - sum(ln(diagonal(L))) + .5 * cross(z, z))
}

// log kernel of changing the weight of one pair from w to w1
real scalar _xpsb_wml(real matrix G, real colvector m, real scalar w, real scalar w1)
{
    real matrix A
    real scalar d
    d = w1 - w
    A = I(rows(G)) + d * G
    return(.5 * rows(G) * ln(w1) - .5 * ln(abs(det(A))) - .5 * d * m' * luinv(A) * m)
}

// selects a_ii - a_jj from the stacked own-lag blocks
real matrix _xpsb_sel(real scalar i, real scalar j, real scalar N, real scalar nc)
    return((((1::N) :== i) - ((1::N) :== j)) # I(nc))

// mode codes: 0 unrestricted (slab), 1 searched, 2 imposed (spike)
void _xpsv_s4_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar p, real scalar det,
    real scalar mDI, real scalar mSI, real scalar mCSH, real rowvector hyp,
    real scalar draws, real scalar burn, real scalar thin, real scalar H,
    real scalar cen, real scalar sca, real scalar paper, real scalar level,
    real scalar shk, real scalar dots)
{
    real matrix Y, y, Z, ZZ, ZY, S, Si, E, Psi, B, DI, SI, CSH, gD, gS, gC, vD, vS, vC
    real matrix Sm, Q, O, R, W, Rd, As, Li1, Dl, Q0, LX
    real colvector dg
    real colvector ids, tt, tix, a, pdv, b, s, dp, x, Am, A2
    real rowvector mu, sd
    real scalar G, N, M, k, T, i, j, it, tot, n, nc, c0, ph, pi1, pi2, pi3, w, ss, v
    real scalar cD, cC, cS, tD, tC, tS, k22, r1, r2, jj, g0, nk, D0, Dbar, m, q, e, dev, ni, st, m1, m0
    pointer(real colvector) matrix ix

    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., G = .)
    if (hasmissing(Y)) {
        errprintf("s4 requires a balanced panel without gaps\n")
        exit(459)
    }
    N = rows(ids)
    M = N * G
    _xpsb_std(Y, cen, 0, mu = ., sd = .)
    if (sca) {
        // one scale per variable, pooled over units: D_i = D for every unit,
        // so zero blocks, A_ii = A_jj and zero error blocks are unchanged
        sd = sqrt(mean(colshape(diagonal(variance(Y))', G)))
        sd = J(1, N, 1) # sd
        Y = Y :/ sd
    }
    _xpsv_reg(Y, p, det, y = ., Z = ., tix = .)
    T = rows(y)
    k = cols(Z)
    cD = hyp[1]
    cC = hyp[2]
    cS = hyp[3]
    tD = hyp[4]
    tC = hyp[5]
    tS = hyp[6]
    ph = hyp[7]
    k22 = hyp[8]
    r1 = hyp[9]
    r2 = hyp[10]
    // positions of the elements of A_ij (all lags) in vec(B)
    ix = J(N, N, NULL)
    for (i = 1; i <= N; i++) {
        for (j = 1; j <= N; j++) {
            x = J(0, 1, .)
            for (e = 1; e <= G; e++) {
                for (q = 1; q <= p; q++) {
                    x = x \ ((((i - 1) * G + e - 1) * k + det + (q - 1) * M + (j - 1) * G) :+ (1::G))
                }
            }
            ix[i, j] = &(x * 1)
        }
    }
    nc = G * G * p
    dg = J(0, 1, .)
    for (i = 1; i <= N; i++) dg = dg \ *ix[i, i]
    ZZ = cross(Z, Z)
    ZY = cross(Z, y)
    gD = J(N, N, (mDI == 2 ? 0 : 1))
    gC = J(N, N, (mCSH == 2 ? 0 : 1))
    gS = J(N, N, (mSI == 2 ? 0 : 1))
    vD = J(N, N, 1)
    vC = vD
    vS = vD
    pi1 = .5
    pi2 = .5
    pi3 = .5
    // starting values: OLS, or ridge when T is short
    Q = ZZ + I(k) * (T > k + 5 ? 1e-6 : .1 * T)
    B = cholinv(Q) * ZY
    E = y - Z * B
    Psi = diag(sqrt(T :/ diagonal(cross(E, E))))
    nk = floor(draws / thin)
    tot = burn + draws
    Am = J(k * M, 1, 0)
    A2 = Am
    Sm = J(M, M, 0)
    DI = J(N, N, 0)
    SI = DI
    CSH = DI
    Dbar = 0
    m = M * (shk > 0 ? G : M) * (H + 1)
    ni = min((nk, max((200, floor(2.5e7 / m)))))
    st = ceil(nk / ni)
    ni = floor(nk / st)
    Rd = J(ni, m, .)
    g0 = 0
    Dl = J(nk, 4, .)
    for (it = 1; it <= tot; it++) {
        // --- step 1: coefficients
        Si = Psi * Psi'
        Q = Si # ZZ
        if (paper == 0) Q0 = Q
        b = vec(ZY * Si)
        pdv = J(k * M, 1, 0)
        for (i = 1; i <= N; i++) {
            for (j = 1; j <= N; j++) {
                if (i != j) {
                    pdv[*ix[i, j]] = J(nc, 1, 1 / (vD[i, j] * (gD[i, j] ? 1 : cD)))
                }
            }
        }
        if (mCSH > 0) {
            for (i = 1; i < N; i++) {
                for (j = i + 1; j <= N; j++) {
                    w = 1 / (vC[i, j] * (gC[i, j] ? 1 : cC))
                    x = *ix[i, i]
                    s = *ix[j, j]
                    pdv[x] = pdv[x] :+ w
                    pdv[s] = pdv[s] :+ w
                    if (paper == 0) {
                        for (e = 1; e <= nc; e++) {
                            Q[x[e], s[e]] = Q[x[e], s[e]] - w
                            Q[s[e], x[e]] = Q[s[e], x[e]] - w
                        }
                    }
                }
            }
        }
        _diag(Q, diagonal(Q) + pdv)
        if (paper & mCSH > 0) {
            // mean shift Gamma*mu of eq (A.15)
            W = _xpsv_chol(Q)
            a = solveupper(W', solvelower(W, b))
            for (i = N - 1; i >= 1; i--) {
                for (j = N; j >= i + 1; j--) {
                    if (gC[i, j] == 0) a[*ix[i, i]] = a[*ix[j, j]]
                }
            }
            a = a + solveupper(W', rnormal(k * M, 1, 0, 1))
        }
        else a = _xpsb_ndraw(Q, b)
        // --- steps 2, 4, 5: dynamic interdependencies
        c0 = 0
        n = 0
        for (i = 1; i <= N; i++) {
            for (j = 1; j <= N; j++) {
                if (i != j) {
                    if (mDI == 1 & paper == 0) {
                        // indicator with the block integrated out, then the block
                        v = vD[i, j]
                        x = *ix[i, j]
                        S = Q0[x, x]
                        s = b[x] - Q0[x, .] * a + S * a[x]
                        gD[i, j] = runiform(1, 1) < _xpsb_p1(
                            ln(pi1) + _xpsb_bml(S, s, v),
                            ln(1 - pi1) + _xpsb_bml(S, s, v * cD))
                        _diag(S, diagonal(S) :+ 1 / (v * (gD[i, j] ? 1 : cD)))
                        a[x] = _xpsb_ndraw(S, s)
                        c0 = c0 + gD[i, j]
                        n = n + 1
                    }
                    ss = sum(a[*ix[i, j]]:^2)
                    if (mDI == 1 & paper) {
                        v = vD[i, j]
                        gD[i, j] = runiform(1, 1) < _xpsb_p1(ln(pi1) - .5 * ss / v,
                            ln(1 - pi1) - .5 * nc * ln(cD) - .5 * ss / (v * cD))
                        c0 = c0 + gD[i, j]
                        n = n + 1
                    }
                    vD[i, j] = 1 / rgamma(1, 1, tD / 2 + nc / 2, 1 / (tD / 2 + .5 * ss / (gD[i, j] ? 1 : cD)))
                }
            }
        }
        if (mDI == 1) pi1 = _xpsb_beta(1 + c0, ph + n - c0)
        // --- steps 3, 6, 7: cross-section homogeneity
        if (mCSH > 0) {
            c0 = 0
            n = 0
            if (mCSH == 1 & paper == 0) {
                // indicators with all own-lag blocks integrated out
                s = b - Q0 * a + Q0[., dg] * a[dg]
                s = s[dg]
                S = Q0[dg, dg]
                for (i = 1; i < N; i++) {
                    for (j = i + 1; j <= N; j++) {
                        w = 1 / (vC[i, j] * (gC[i, j] ? 1 : cC))
                        R = _xpsb_sel(i, j, N, nc)
                        S = S + w * (R * R')
                    }
                }
                S = cholinv(_xpsv_sym(S))
                for (i = 1; i < N; i++) {
                    for (j = i + 1; j <= N; j++) {
                        v = vC[i, j]
                        R = S * _xpsb_sel(i, j, N, nc)
                        W = R[|(i - 1) * nc + 1, 1 \ i * nc, nc|] -
                            R[|(j - 1) * nc + 1, 1 \ j * nc, nc|]
                        x = R' * s
                        w = 1 / (v * (gC[i, j] ? 1 : cC))
                        e = runiform(1, 1) < _xpsb_p1(
                            ln(pi2) + _xpsb_wml(W, x, w, 1 / v),
                            ln(1 - pi2) + _xpsb_wml(W, x, w, 1 / (v * cC)))
                        if (e != gC[i, j]) {
                            q = 1 / (v * (e ? 1 : cC)) - w
                            S = _xpsv_sym(S - q * R * luinv(I(nc) + q * W) * R')
                            gC[i, j] = e
                        }
                        c0 = c0 + gC[i, j]
                        n = n + 1
                    }
                }
                a[dg] = S * s + _xpsv_chol(S) * rnormal(rows(dg), 1, 0, 1)
            }
            for (i = 1; i < N; i++) {
                for (j = i + 1; j <= N; j++) {
                    ss = sum((a[*ix[i, i]] - a[*ix[j, j]]):^2)
                    if (mCSH == 1 & paper) {
                        v = vC[i, j]
                        gC[i, j] = runiform(1, 1) < _xpsb_p1(ln(pi2) - .5 * ss / v,
                            ln(1 - pi2) - .5 * nc * ln(cC) - .5 * ss / (v * cC))
                        c0 = c0 + gC[i, j]
                        n = n + 1
                    }
                    vC[i, j] = 1 / rgamma(1, 1, tC / 2 + nc / 2, 1 / (tC / 2 + .5 * ss / (gC[i, j] ? 1 : cC)))
                }
            }
            if (mCSH == 1) pi2 = _xpsb_beta(1 + c0, ph + n - c0)
        }
        B = colshape(a, k)'
        // --- step 8: Sigma^-1 = Psi Psi', Psi upper triangular
        E = y - Z * B
        S = cross(E, E)
        Psi[1, 1] = sqrt(rgamma(1, 1, r1 + T / 2, 1 / (r2 + .5 * S[1, 1])))
        for (jj = 2; jj <= M; jj++) {
            dp = J(jj - 1, 1, 1 / k22)
            i = floor((jj - 1) / G) + 1
            for (e = 1; e < jj; e++) {
                j = floor((e - 1) / G) + 1
                if (j != i) dp[e] = 1 / (vS[j, i] * (gS[j, i] ? 1 : cS))
            }
            Q = S[|1, 1 \ jj - 1, jj - 1|]
            _diag(Q, diagonal(Q) + dp)
            W = _xpsv_chol(Q)
            x = solvelower(W, S[|1, jj \ jj - 1, jj|])
            Psi[jj, jj] = sqrt(rgamma(1, 1, r1 + T / 2,
                1 / (r2 + .5 * max((S[jj, jj] - cross(x, x), 1e-12)))))
            Psi[|1, jj \ jj - 1, jj|] = solveupper(W',
                rnormal(jj - 1, 1, 0, 1) - Psi[jj, jj] * x)
        }
        // static interdependencies
        c0 = 0
        n = 0
        for (i = 1; i < N; i++) {
            for (j = i + 1; j <= N; j++) {
                if (mSI == 1 & paper == 0) {
                    // indicator with the block of Psi integrated out
                    v = vS[i, j]
                    x = ((i - 1) * G) :+ (1::G)
                    W = S[x, x]
                    m1 = 0
                    m0 = 0
                    LX = J(G, G, .)
                    for (e = 1; e <= G; e++) {
                        jj = (j - 1) * G + e
                        s = -Psi[jj, jj] * S[x, jj]
                        if (jj > 1) s = s - S[|x[1], 1 \ x[G], jj - 1|] * Psi[|1, jj \ jj - 1, jj|] + W * Psi[x, jj]
                        LX[., e] = s
                        m1 = m1 + _xpsb_bml(W, s, v)
                        m0 = m0 + _xpsb_bml(W, s, v * cS)
                    }
                    gS[i, j] = runiform(1, 1) < _xpsb_p1(ln(pi3) + m1, ln(1 - pi3) + m0)
                    _diag(W, diagonal(W) :+ 1 / (v * (gS[i, j] ? 1 : cS)))
                    for (e = 1; e <= G; e++) Psi[x, (j - 1) * G + e] = _xpsb_ndraw(W, LX[., e])
                    c0 = c0 + gS[i, j]
                    n = n + 1
                }
                ss = sum(Psi[|(i - 1) * G + 1, (j - 1) * G + 1 \ i * G, j * G|]:^2)
                if (mSI == 1 & paper) {
                    v = vS[i, j]
                    gS[i, j] = runiform(1, 1) < _xpsb_p1(ln(pi3) - .5 * ss / v,
                        ln(1 - pi3) - .5 * G * G * ln(cS) - .5 * ss / (v * cS))
                    c0 = c0 + gS[i, j]
                    n = n + 1
                }
                vS[i, j] = 1 / rgamma(1, 1, tS / 2 + G * G / 2, 1 / (tS / 2 + .5 * ss / (gS[i, j] ? 1 : cS)))
            }
        }
        if (mSI == 1) pi3 = _xpsb_beta(1 + c0, ph + n - c0)
        _xpsb_dots(it, tot, dots)
        // --- store
        if (it > burn & mod(it - burn, thin) == 0 & g0 < nk) {
            g0 = g0 + 1
            Am = Am + a
            A2 = A2 + a:^2
            Li1 = solveupper(Psi, I(M))
            O = Li1' * Li1
            Sm = Sm + O
            DI = DI + (gD :== 0)
            CSH = CSH + (gC :== 0)
            SI = SI + (gS :== 0)
            dev = T * M * ln(2 * pi()) - 2 * T * sum(ln(diagonal(Psi))) + sum((E * Psi):^2)
            Dbar = Dbar + dev
            Dl[g0, .] = (dev, 0, 0, 0)
            for (i = 1; i <= N; i++) {
                for (j = 1; j <= N; j++) {
                    if (i != j) Dl[g0, 2] = Dl[g0, 2] + (gD[i, j] == 0)
                    if (i < j) {
                        Dl[g0, 3] = Dl[g0, 3] + (gC[i, j] == 0)
                        Dl[g0, 4] = Dl[g0, 4] + (gS[i, j] == 0)
                    }
                }
            }
            if (mod(g0, st) == 0 & g0 / st <= ni) {
                As = B[|det + 1, 1 \ k, M|]'
                As = (sd' :* As) :/ J(1, p, sd)
                O = _xpsv_chol((sd' * sd) :* O)
                if (shk > 0) O = O[|1, (shk - 1) * G + 1 \ M, shk * G|]
                Rd[g0 / st, .] = _xpsv_irfrow(As, O, H, J(1, M, 0))
            }
        }
    }
    Am = Am / g0
    A2 = A2 / g0 - Am:^2
    A2 = sqrt(A2 :* (A2 :> 0))
    Sm = Sm / g0
    Dbar = Dbar / g0
    B = colshape(Am, k)'
    E = y - Z * B
    D0 = T * M * ln(2 * pi()) + T * ln(det(Sm)) + sum((E * invsym(Sm)) :* E)
    st_numscalar("r(dic)", 2 * Dbar - D0)
    st_numscalar("r(pd)", Dbar - D0)
    st_numscalar("r(dbar)", Dbar)
    for (i = 1; i <= N; i++) {
        DI[i, i] = .
        CSH[i, i] = .
        SI[i, i] = .
        for (j = 1; j < i; j++) {
            CSH[i, j] = CSH[j, i]
            SI[i, j] = SI[j, i]
        }
    }
    st_matrix("r(pDI)", DI / g0)
    st_matrix("r(pCSH)", CSH / g0)
    st_matrix("r(pSI)", SI / g0)
    // back to the original scale
    As = B[|det + 1, 1 \ k, M|]'
    W = colshape(A2, k)'
    W = W[|det + 1, 1 \ k, M|]'
    st_matrix("r(A)", (sd' :* As) :/ J(1, p, sd))
    st_matrix("r(Asd)", (sd' :* W) :/ J(1, p, sd))
    st_matrix("r(Sigma)", (sd' * sd) :* Sm)
    st_matrix("r(chain)", Dl[|1, 1 \ min((g0, 5000)), 4|])
    st_matrix("r(diag)", (_xpsb_diag(Dl[., 1]) \ _xpsb_diag(Dl[., 2]) \
        _xpsb_diag(Dl[., 3]) \ _xpsb_diag(Dl[., 4])))
    st_numscalar("r(maxroot)", _xpsv_maxroot(As))
    Rd = select(Rd, rowmissing(Rd) :== 0)
    R = _xpsv_irfkey((shk > 0 ? G : M), M, H)
    if (shk > 0) R[., 1] = R[., 1] :+ (shk - 1) * G
    _xpsb_keep((R, _xpsb_sum(Rd, (100 - level) / 200, (100 + level) / 200)))
    st_numscalar("r(irfdraws)", rows(Rd))
    st_matrix("r(ids)", ids)
    st_numscalar("r(N_g)", N)
    st_numscalar("r(T)", T)
    st_numscalar("r(kept)", g0)
}

end
