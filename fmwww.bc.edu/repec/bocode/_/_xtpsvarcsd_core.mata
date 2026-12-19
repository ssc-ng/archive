*! _xtpsvarcsd_core.mata 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
*! Shared and frequentist engine of xtpsvarcsd

version 14.0
mata:

// ======================================================================
// 0. utilities
// ======================================================================
real scalar _xpsv_ok() return(1)

// wide T x (K*N) matrix, unit blocks of K columns; missing where unobserved
void _xpsv_load(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta,
    real matrix Y, real colvector ids, real colvector tt, real scalar K)
{
    real matrix V, I
    real scalar r, i, j, tmin, T

    V = st_data(., tokens(vars), touse)
    I = st_data(., (idv, tv), touse)
    K = cols(V)
    ids = uniqrows(I[., 1])
    tmin = min(I[., 2])
    T = round((max(I[., 2]) - tmin) / delta) + 1
    tt = tmin :+ delta * (0::(T - 1))
    Y = J(T, K * rows(ids), .)
    i = 1
    for (r = 1; r <= rows(V); r++) {
        while (ids[i] != I[r, 1]) i = i + 1
        j = round((I[r, 2] - tmin) / delta) + 1
        Y[|j, (i - 1) * K + 1 \ j, i * K|] = V[r, .]
    }
}

real matrix _xpsv_blk(real matrix Y, real scalar i, real scalar K)
    return(Y[|1, (i - 1) * K + 1 \ rows(Y), i * K|])

real matrix _xpsv_sym(real matrix A) return((A + A') / 2)

// lower Cholesky factor, missing-safe
real matrix _xpsv_chol(real matrix S)
{
    real matrix L, A
    real scalar j
    A = _xpsv_sym(S)
    L = cholesky(A)
    j = 0
    while (hasmissing(L) & j < 8) {
        L = cholesky(A + I(rows(A)) * (trace(A) / rows(A)) * 10^(j - 12))
        j = j + 1
    }
    return(L)
}

// VAR(p) regressors; det: 0 none, 1 constant, 2 constant + trend
void _xpsv_reg(real matrix Y, real scalar p, real scalar det,
    real matrix y, real matrix Z, real colvector tix)
{
    real scalar T, j
    real colvector ok

    T = rows(Y)
    y = Y[|p + 1, 1 \ T, cols(Y)|]
    tix = (p + 1)::T
    Z = J(T - p, 0, 0)
    if (det >= 1) Z = Z, J(T - p, 1, 1)
    if (det >= 2) Z = Z, tix
    for (j = 1; j <= p; j++) Z = Z, Y[|p + 1 - j, 1 \ T - j, cols(Y)|]
    if (hasmissing(y) | hasmissing(Z)) {
        ok = (rowmissing(y) + rowmissing(Z)) :== 0
        y = select(y, ok)
        Z = select(Z, ok)
        tix = select(tix, ok)
    }
}

// OLS VAR. F is K x n_Z (deterministic first), S the residual covariance
void _xpsv_ols(real matrix y, real matrix Z, real scalar dof,
    real matrix F, real matrix U, real matrix S, real matrix ZZi)
{
    ZZi = invsym(cross(Z, Z))
    F = (ZZi * cross(Z, y))'
    U = y - Z * F'
    S = cross(U, U) / (dof ? rows(y) - cols(Z) : rows(y))
}

// reduced-form MA matrices Xi_0,...,Xi_H side by side; A = (A1,...,Ap)
real matrix _xpsv_vma(real matrix A, real scalar H)
{
    real matrix X, B
    real scalar K, p, h, j
    K = rows(A)
    p = cols(A) / K
    X = J(K, K * (H + 1), 0)
    X[|1, 1 \ K, K|] = I(K)
    for (h = 1; h <= H; h++) {
        B = J(K, K, 0)
        for (j = 1; j <= min((p, h)); j++) {
            B = B + X[|1, (h - j) * K + 1 \ K, (h - j + 1) * K|] *
                A[|1, (j - 1) * K + 1 \ K, j * K|]
        }
        X[|1, h * K + 1 \ K, (h + 1) * K|] = B
    }
    return(X)
}

real matrix _xpsv_comp(real matrix A)
{
    real scalar K, p
    K = rows(A)
    p = cols(A) / K
    if (p == 1) return(A)
    return(A \ (I(K * (p - 1)), J(K * (p - 1), K, 0)))
}

real scalar _xpsv_maxroot(real matrix A)
{
    if (hasmissing(A)) return(.)
    return(max(abs(eigenvalues(_xpsv_comp(A)))))
}

// I - A1 - ... - Ap
real matrix _xpsv_A1(real matrix A)
{
    real matrix S
    real scalar K, j
    K = rows(A)
    S = I(K)
    for (j = 1; j <= cols(A) / K; j++) S = S - A[|1, (j - 1) * K + 1 \ K, j * K|]
    return(S)
}

// structural responses as a row: shock m, response j, step h (h fastest)
// cum: 1 x K indicator of responses to be accumulated
real rowvector _xpsv_irfrow(real matrix A, real matrix B, real scalar H,
    real rowvector cum)
{
    real matrix X, Th, R
    real scalar K, S, h, m, j
    real colvector v
    K = rows(A)
    S = cols(B)
    X = _xpsv_vma(A, H)
    R = J(H + 1, K * S, 0)
    for (h = 0; h <= H; h++) {
        Th = X[|1, h * K + 1 \ K, (h + 1) * K|] * B
        R[h + 1, .] = vec(Th)'
    }
    for (j = 1; j <= K; j++) {
        if (cum[j]) {
            for (m = 1; m <= S; m++) {
                v = R[., (m - 1) * K + j]
                R[., (m - 1) * K + j] = runningsum(v)
            }
        }
    }
    return(vec(R)')
}

// key columns (shock, response, step) matching _xpsv_irfrow
real matrix _xpsv_irfkey(real scalar S, real scalar K, real scalar H)
{
    real matrix R
    real scalar m, j
    R = J(0, 3, .)
    for (m = 1; m <= S; m++) {
        for (j = 1; j <= K; j++) {
            R = R \ (J(H + 1, 1, m), J(H + 1, 1, j), (0::H))
        }
    }
    return(R)
}

// column quantiles (type 7, as in R and in common MATLAB code)
real rowvector _xpsv_q(real matrix X, real scalar q)
{
    real rowvector r
    real colvector x
    real scalar j, n, h, lo
    r = J(1, cols(X), .)
    for (j = 1; j <= cols(X); j++) {
        x = X[., j]
        x = select(x, x :< .)
        n = rows(x)
        if (n > 0) {
            x = sort(x, 1)
            h = (n - 1) * q + 1
            lo = floor(h)
            if (lo >= n) r[j] = x[n]
            else r[j] = x[lo] + (h - lo) * (x[lo + 1] - x[lo])
        }
    }
    return(r)
}

real rowvector _xpsv_sd(real matrix X)
{
    real rowvector m
    m = mean(X)
    return(sqrt(colsum((X :- m):^2) / (rows(X) - 1)))
}

// Pesaran CD test on a T x N matrix with possible gaps
real rowvector _xpsv_cd(real matrix E)
{
    real scalar N, i, j, s, sa, n, c
    real matrix P, C
    N = cols(E)
    s = 0
    sa = 0
    if (hasmissing(E) == 0) {
        C = correlation(E)
        for (i = 1; i < N; i++) {
            for (j = i + 1; j <= N; j++) {
                s = s + C[i, j]
                sa = sa + abs(C[i, j])
            }
        }
        n = N * (N - 1) / 2
        return((sqrt(rows(E) / n) * s, 2 * normal(-abs(sqrt(rows(E) / n) * s)), s / n, sa / n))
    }
    n = 0
    real scalar s0
    s0 = 0
    for (i = 1; i < N; i++) {
        for (j = i + 1; j <= N; j++) {
            P = E[., (i, j)]
            P = select(P, rowmissing(P) :== 0)
            if (rows(P) >= 4) {
                c = correlation(P)[2, 1]
                if (c < .) {
                    s = s + sqrt(rows(P)) * c
                    s0 = s0 + c
                    sa = sa + abs(c)
                    n = n + 1
                }
            }
        }
    }
    if (n == 0) return(J(1, 4, .))
    s = s / sqrt(n)
    return((s, 2 * normal(-abs(s)), s0 / n, sa / n))
}

// ======================================================================
// 1. long-run covariances (Huang 2008, p.224; Phillips 1995)
// ======================================================================
real scalar _xpsv_kw(string scalar k, real scalar x)
{
    real scalar a, z
    a = abs(x)
    if (k == "parzen") {
        if (a <= .5) return(1 - 6 * a^2 + 6 * a^3)
        if (a <= 1) return(2 * (1 - a)^3)
        return(0)
    }
    if (k == "bartlett") return(a < 1 ? 1 - a : 0)
    if (a < 1e-10) return(1)
    z = 6 * pi() * a / 5
    return(3 / z^2 * (sin(z) / z - cos(z)))
}

// Omega = sum_j w(j/K) Gamma(j), Delta = sum_{j>=0} w(j/K) Gamma(j),
// Gamma_ab(j) = T^-1 sum a_{t+j} b_t'
void _xpsv_lrv(real matrix a, real matrix b, real scalar bw, string scalar kern,
    real matrix Om, real matrix De)
{
    real scalar T, j, w, jm
    real matrix G1, G2
    T = rows(a)
    Om = cross(a, b) / T
    De = Om
    jm = (kern == "qs" ? T - 1 : min((T - 1, ceil(bw))))
    for (j = 1; j <= jm; j++) {
        w = _xpsv_kw(kern, j / bw)
        if (w != 0) {
            G1 = cross(a[|j + 1, 1 \ T, cols(a)|], b[|1, 1 \ T - j, cols(b)|]) / T
            G2 = cross(a[|1, 1 \ T - j, cols(a)|], b[|j + 1, 1 \ T, cols(b)|]) / T
            Om = Om + w * (G1 + G2)
            De = De + w * G1
        }
    }
}

// ======================================================================
// 2. factors (Huang 2008, section 2; Bai and Ng 2002)
// ======================================================================
// X is T x M. f = sqrt(T) x eigenvectors, lam = f'X/T. ev: eigenvalues of XX'
void _xpsv_pca(real matrix X, real scalar k, real matrix f, real matrix lam,
    real rowvector ev)
{
    real matrix V, XX
    real scalar T
    T = rows(X)
    if (T <= cols(X)) {
        XX = X * X'
        _makesymmetric(XX)
        symeigensystem(XX, V = ., ev = .)
        if (k > 0) f = sqrt(T) * V[|1, 1 \ T, k|]
    }
    else {
        XX = cross(X, X)
        symeigensystem(XX, V = ., ev = .)
        if (k > 0) {
            f = X * V[|1, 1 \ cols(X), k|]
            f = sqrt(T) * f :/ sqrt(colsum(f:^2))
        }
    }
    if (k > 0) lam = cross(f, X) / T
    else {
        f = J(T, 0, 0)
        lam = J(0, cols(X), 0)
    }
}

// rows k = 0..kmax; columns PCp1 PCp2 PCp3 ICp1 ICp2 ICp3
real matrix _xpsv_ic(real matrix X, real scalar kmax, real rowvector khat)
{
    real scalar T, M, k, V, s2, C2, g, a
    real rowvector ev, pen
    real matrix R, f, l
    real colvector w
    T = rows(X)
    M = cols(X)
    _xpsv_pca(X, 0, f = ., l = ., ev = .)
    ev = ev :* (ev :> 0)
    C2 = min((M, T))
    g = (M + T) / (M * T)
    pen = (g * ln(M * T / (M + T)), g * ln(C2), ln(C2) / C2)
    R = J(kmax + 1, 6, .)
    a = sum(ev)
    s2 = (a - (kmax > 0 ? sum(ev[|1 \ kmax|]) : 0)) / (M * T)
    for (k = 0; k <= kmax; k++) {
        V = (a - (k > 0 ? sum(ev[|1 \ k|]) : 0)) / (M * T)
        R[|k + 1, 1 \ k + 1, 3|] = V :+ k * s2 * pen
        R[|k + 1, 4 \ k + 1, 6|] = ln(V) :+ k * pen
    }
    khat = J(1, 6, .)
    real matrix mm
    for (k = 1; k <= 6; k++) {
        minindex(R[., k], 1, w = ., mm = .)
        khat[k] = w[1] - 1
    }
    return(R)
}

// ======================================================================
// 3. lag selection for one unit. crit: 1 AIC 2 BIC 3 HQ 4 GTOS
// ======================================================================
real scalar _xpsv_lag(real matrix Y, real scalar pmax, real scalar det,
    real scalar crit)
{
    real matrix y, Z, F, U, S, ZZi, Yc
    real colvector tix, ld
    real scalar p, T, K, best, v, pb, stat
    K = cols(Y)
    ld = J(pmax, 1, .)
    T = 0
    for (p = pmax; p >= 1; p--) {
        Yc = (p == pmax ? Y : Y[|pmax - p + 1, 1 \ rows(Y), K|])
        _xpsv_reg(Yc, p, det, y = ., Z = ., tix = .)
        if (rows(y) > cols(Z) + K) {
            _xpsv_ols(y, Z, 0, F = ., U = ., S = ., ZZi = .)
            ld[p] = ln(det(S))
            T = rows(y)
        }
    }
    if (T == 0) return(1)
    if (crit == 4) {
        for (p = pmax; p >= 2; p--) {
            if (ld[p] < . & ld[p - 1] < .) {
                stat = (T - det - K * p) * (ld[p - 1] - ld[p])
                if (chi2tail(K * K, stat) < .10) return(p)
            }
        }
        return(1)
    }
    best = .
    pb = 1
    for (p = 1; p <= pmax; p++) {
        if (ld[p] < .) {
            v = ld[p] + K * (K * p + det) / T *
                (crit == 1 ? 2 : (crit == 2 ? ln(T) : 2 * ln(ln(T))))
            if (v < best) {
                best = v
                pb = p
            }
        }
    }
    return(pb)
}

void _xpsv_lags_all(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar pmax, real scalar det)
{
    real matrix Y, R, Yi
    real colvector ids, tt
    real scalar K, i, c
    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., K = .)
    R = J(rows(ids), 6, .)
    for (i = 1; i <= rows(ids); i++) {
        Yi = _xpsv_blk(Y, i, K)
        R[i, 1] = ids[i]
        R[i, 2] = sum(rowmissing(Yi) :== 0)
        for (c = 1; c <= 4; c++) R[i, c + 2] = _xpsv_lag(Yi, pmax, det, c)
    }
    st_matrix("r(lags)", R)
}

// ======================================================================
// 4. Huang (2008): OLS, FM, UFM and factor-augmented FM for one unit
// ======================================================================
// Y: T x m. Effective sample t = q+2..T. f: factors on that sample (or T x 0)
// F: m x (q-1)m + r + m   [lagged differences | factors | y_{t-1}]
// x: residual of the model without factor term, x = y - J*z - A y_{-1}
void _xpsv_fmunit(real matrix Y, real scalar q, real scalar det,
    string scalar kern, real scalar bw, real scalar meth, real matrix f,
    real matrix F, real matrix x, real matrix Wi, real scalar nit)
{
    real scalar T, m, h, n, c0, conv
    real matrix y0, y1, d1, z, D, M, W, WY, Od, Dd, Ox, Dx, Cm, e, Fo, num, Oi

    T = rows(Y)
    m = cols(Y)
    n = T - q - 1
    y0 = Y[|q + 2, 1 \ T, m|]
    y1 = Y[|q + 1, 1 \ T - 1, m|]
    d1 = y1 - Y[|q, 1 \ T - 2, m|]
    z = J(n, 0, 0)
    for (h = 1; h <= q - 1; h++) {
        z = z, Y[|q + 2 - h, 1 \ T - h, m|] - Y[|q + 1 - h, 1 \ T - h - 1, m|]
    }
    if (cols(f) > 0) z = z, f
    if (det > 0) {
        D = J(n, 1, 1)
        if (det > 1) D = D, (1::n)
        M = invsym(cross(D, D))
        y0 = y0 - D * (M * cross(D, y0))
        y1 = y1 - D * (M * cross(D, y1))
        d1 = d1 - D * (M * cross(D, d1))
        if (cols(z) > 0) z = z - D * (M * cross(D, z))
    }
    W = z, y1
    Wi = invsym(cross(W, W))
    WY = cross(W, y0)
    F = (Wi * WY)'
    e = y0 - W * F'
    nit = 0
    if (meth > 1) {
        c0 = cols(W) - m
        _xpsv_lrv(d1, d1, bw, kern, Od = ., Dd = .)
        Oi = invsym(_xpsv_sym(Od))
        num = cross(d1, y1) - n * Dd
        conv = 0
        while (conv == 0) {
            Fo = F
            _xpsv_lrv(e, d1, bw, kern, Ox = ., Dx = .)
            Cm = Ox * Oi * num
            M = WY
            M[|c0 + 1, 1 \ c0 + m, m|] = M[|c0 + 1, 1 \ c0 + m, m|] - Cm'
            F = (Wi * M)'
            e = y0 - W * F'
            nit = nit + 1
            if (meth != 3) conv = 1
            else if (nit >= 30 | (nit > 1 & max(abs(F - Fo)) < .001)) conv = 1
        }
    }
    x = e
}

// level VAR coefficients (J1..Jq) from (J*,A)
real matrix _xpsv_vecm2var(real matrix Js, real matrix A, real scalar q)
{
    real matrix R
    real scalar m, h
    m = rows(A)
    R = J(m, m * q, 0)
    R[|1, 1 \ m, m|] = A
    for (h = 1; h <= q - 1; h++) {
        R[|1, (h - 1) * m + 1 \ m, h * m|] = R[|1, (h - 1) * m + 1 \ m, h * m|] +
            Js[|1, (h - 1) * m + 1 \ m, h * m|]
        R[|1, h * m + 1 \ m, (h + 1) * m|] = R[|1, h * m + 1 \ m, (h + 1) * m|] -
            Js[|1, (h - 1) * m + 1 \ m, h * m|]
    }
    return(R)
}

// full panel estimator on a balanced wide matrix.
// meth 1 OLS 2 FM 3 UFM 4 AUG. kf >= 0 fixed number of factors, else -1..-6 criterion
// C: N x m*(mq) matrix: rows vec(F') with F=[J*,A]
void _xpsv_huang(real matrix Y, real scalar m, real scalar q, real scalar det,
    string scalar kern, real scalar bw, real scalar meth, real scalar kf,
    real scalar kmax, real matrix C, real matrix SE, real matrix X,
    real matrix f, real matrix lam, real matrix IC, real rowvector khat,
    real scalar k, real rowvector ev, real rowvector its, real matrix Sx)
{
    real scalar N, i, nt, nc, j
    real matrix F, x, Wi, f0, S, e, B
    N = cols(Y) / m
    nt = rows(Y) - q - 1
    nc = m * q
    C = J(N, m * nc, .)
    SE = J(N, m * nc, .)
    X = J(nt, m * N, .)
    its = J(1, N, 0)
    Sx = J(N, m * m, .)
    f0 = J(nt, 0, 0)
    // step 1: OLS residuals
    for (i = 1; i <= N; i++) {
        _xpsv_fmunit(_xpsv_blk(Y, i, m), q, det, kern, bw, 1, f0, F = ., x = ., Wi = ., j = .)
        X[|1, (i - 1) * m + 1 \ nt, i * m|] = x
        C[i, .] = vec(F')'
        S = cross(x, x) / (nt - nc - det)
        Sx[i, .] = vec(S)'
        SE[i, .] = sqrt(diagonal(S # Wi))'
    }
    // step 2: number of factors and factors
    IC = _xpsv_ic(X, min((kmax, nt - 1, m * N - 1)), khat = .)
    k = (kf >= 0 ? kf : khat[-kf])
    _xpsv_pca(X, k, f = ., lam = ., ev = .)
    if (meth == 1) return
    // step 3
    for (i = 1; i <= N; i++) {
        _xpsv_fmunit(_xpsv_blk(Y, i, m), q, det, kern, bw, (meth == 4 ? 2 : meth),
            (meth == 4 ? f : f0), F = ., x = ., Wi = ., j = .)
        its[i] = j
        if (meth == 4 & k > 0) {
            // drop the factor columns and rebuild the composite residual
            S = cross(x, x) / (nt - nc - det - k)
            B = F[|1, (q - 1) * m + 1 \ m, (q - 1) * m + k|]
            e = x + f * B'
            X[|1, (i - 1) * m + 1 \ nt, i * m|] = e
            SE[i, .] = vec(rowshape(sqrt(diagonal(S # Wi))', m)[., _xpsv_keep(q, m, k)]')'
            F = F[., _xpsv_keep(q, m, k)]
            Sx[i, .] = vec(cross(e, e) / (nt - nc - det))'
        }
        else {
            X[|1, (i - 1) * m + 1 \ nt, i * m|] = x
            S = cross(x, x) / (nt - nc - det)
            Sx[i, .] = vec(S)'
            SE[i, .] = sqrt(diagonal(S # Wi))'
        }
        C[i, .] = vec(F')'
    }
    _xpsv_pca(X, k, f = ., lam = ., ev = .)
}

real rowvector _xpsv_keep(real scalar q, real scalar m, real scalar k)
{
    if (q == 1) return((k + 1)..(k + m))
    return((1..((q - 1) * m)), (((q - 1) * m + k + 1)..((q - 1) * m + k + m)))
}

void _xpsv_huang_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar q, real scalar det,
    string scalar kern, real scalar bw, real scalar meth, real scalar kf,
    real scalar kmax, real scalar H)
{
    real matrix Y, C, SE, X, f, lam, IC, Sx, CD, V, A, R, Js, E, Ir, Au, Vl
    real colvector ids, tt
    real rowvector khat, ev, its, b
    real scalar m, N, k, j, i, nc, rt
    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., m = .)
    N = rows(ids)
    if (hasmissing(Y)) {
        errprintf("fmvar requires a balanced panel without gaps\n")
        exit(459)
    }
    nc = m * q
    if (rows(Y) - q - 1 < nc + det + m + 3) {
        errprintf("not enough time periods for this number of lags\n")
        exit(2001)
    }
    _xpsv_huang(Y, m, q, det, kern, bw, meth, kf, kmax, C = ., SE = ., X = .,
        f = ., lam = ., IC = ., khat = ., k = ., ev = ., its = ., Sx = .)
    b = mean(C)
    V = cross(C :- b, C :- b) / (N * (N - 1))
    // CD tests by equation, before and after removing the factors
    E = X - f * lam
    CD = J(m, 6, .)
    for (j = 1; j <= m; j++) {
        i = j
        CD[|j, 1 \ j, 3|] = _xpsv_cd(X[., _xpsv_eq(j, m, N)])[(1, 2, 4)]
        CD[|j, 4 \ j, 6|] = _xpsv_cd(E[., _xpsv_eq(j, m, N)])[(1, 2, 4)]
    }
    // level coefficients, IRFs, roots
    Au = J(N, m * nc, .)
    Vl = J(N, 2, .)
    Ir = J(N, m * m * (H + 1), .)
    for (i = 1; i <= N; i++) {
        R = rowshape(C[i, .], m)
        Js = (q > 1 ? R[|1, 1 \ m, (q - 1) * m|] : J(m, 0, 0))
        A = _xpsv_vecm2var(Js, R[|1, (q - 1) * m + 1 \ m, q * m|], q)
        Au[i, .] = vec(A')'
        rt = _xpsv_maxroot(A)
        Vl[i, .] = (rt, its[i])
        Ir[i, .] = _xpsv_irfrow(A, _xpsv_chol(rowshape(Sx[i, .], m)), H, J(1, m, 0))
    }
    R = _xpsv_irfkey(m, m, H), mean(Ir)', (_xpsv_sd(Ir) / sqrt(N))',
        _xpsv_q(Ir, .5)', _xpsv_q(Ir, .25)', _xpsv_q(Ir, .75)'
    st_matrix("r(b)", b)
    st_matrix("r(V)", V)
    st_matrix("r(bunits)", (ids, C))
    st_matrix("r(seunits)", (ids, SE))
    st_matrix("r(Aunits)", (ids, Au))
    st_matrix("r(Sunits)", (ids, Sx))
    st_matrix("r(ic)", ((0::(rows(IC) - 1)), IC))
    st_matrix("r(khat)", khat)
    st_matrix("r(cd)", CD)
    st_matrix("r(irf)", R)
    st_matrix("r(roots)", (ids, Vl))
    if (k > 0) {
        st_matrix("r(factors)", (tt[|q + 2 \ rows(tt)|], f))
        st_matrix("r(loadings)", lam')
    }
    ev = ev[|1 \ min((cols(ev), 10))|] / sum(ev)
    st_matrix("r(evshare)", ev)
    st_numscalar("r(k)", k)
    st_numscalar("r(N_g)", N)
    st_numscalar("r(T)", rows(Y))
    st_numscalar("r(Teff)", rows(X))
}

// columns of equation j across units
real rowvector _xpsv_eq(real scalar j, real scalar m, real scalar N)
    return(j :+ m * (0..(N - 1)))

// ======================================================================
// 5. stand-alone CSD report and number of factors
// ======================================================================
void _xpsv_csd_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar p, real scalar det,
    real scalar kmax)
{
    real matrix Y, R, U, y, Z, F, u, S, ZZi, IC, Uc
    real colvector ids, tt, tix
    real rowvector khat
    real scalar m, N, i, j
    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., m = .)
    N = rows(ids)
    U = J(rows(Y), m * N, .)
    for (i = 1; i <= N; i++) {
        _xpsv_reg(_xpsv_blk(Y, i, m), p, det, y = ., Z = ., tix = .)
        if (rows(y) > cols(Z) + 1) {
            _xpsv_ols(y, Z, 0, F = ., u = ., S = ., ZZi = .)
            for (j = 1; j <= m; j++) U[tix, (i - 1) * m + j] = u[., j]
        }
    }
    R = J(m, 10, .)
    Uc = U[|p + 1, 1 \ rows(U), cols(U)|]
    for (j = 1; j <= m; j++) {
        R[|j, 1 \ j, 4|] = _xpsv_cd(Y[., _xpsv_eq(j, m, N)])
        R[|j, 5 \ j, 8|] = _xpsv_cd(Uc[., _xpsv_eq(j, m, N)])
        R[|j, 9 \ j, 10|] = _xpsv_puy(Uc[., _xpsv_eq(j, m, N)], Y, m, p, det)
    }
    st_matrix("r(cd)", R)
    if (hasmissing(Uc) == 0) {
        IC = _xpsv_ic(Uc, min((kmax, rows(Uc) - 1, cols(Uc) - 1)), khat = .)
        st_matrix("r(ic)", ((0::(rows(IC) - 1)), IC))
        st_matrix("r(khat)", khat)
    }
    st_numscalar("r(N_g)", N)
    st_numscalar("r(T)", rows(Y))
}

// Pesaran-Ullah-Yamagata (2008) bias-adjusted LM with the exact traces
real rowvector _xpsv_puy(real matrix E, real matrix Y, real scalar m,
    real scalar p, real scalar det)
{
    real scalar N, T, k, i, j, v, a1, a2, s, mu, sg, t1, t2, r
    real matrix y, Z, G, C
    real colvector tix
    pointer(real matrix) colvector Q
    if (hasmissing(E)) return((., .))
    N = cols(E)
    T = rows(E)
    k = det + m * p
    v = T - k
    if (v <= 8) return((., .))
    Q = J(N, 1, NULL)
    for (i = 1; i <= N; i++) {
        _xpsv_reg(_xpsv_blk(Y, i, m), p, det, y = ., Z = ., tix = .)
        G = cholesky(invsym(cross(Z, Z)))
        Q[i] = &(Z * G)
    }
    C = cross(E, E)
    C = C :/ sqrt(diagonal(C) * diagonal(C)')
    a2 = 3 * (((v - 8) * (v + 2) + 24) / ((v + 2) * (v - 2) * (v - 4)))^2
    a1 = a2 - 1 / v^2
    s = 0
    for (i = 1; i < N; i++) {
        for (j = i + 1; j <= N; j++) {
            // Mi Mj: tr = T - 2k + tr(PiPj); tr((MiMj)^2) = T-2k + tr((PiPj)^2)
            G = cross(*Q[i], *Q[j])
            t1 = sum(G:^2)
            G = cross(G, G)
            t2 = sum(G:^2)
            r = T - 2 * k
            mu = (r + t1) / v
            sg = (r + t1)^2 * a1 + 2 * (r + t2) * a2
            s = s + (v * C[i, j]^2 - mu) / sqrt(sg)
        }
    }
    s = s * sqrt(2 / (N * (N - 1)))
    return((s, 2 * normal(-abs(s))))
}

// ======================================================================
// 6. Pedroni (2013)
// ======================================================================
// type 1: A(0) lower triangular; type 2: A(1) lower triangular
real matrix _xpsv_ident(real matrix S, real matrix A, real scalar type)
{
    real matrix R1, F1
    if (type == 1) return(_xpsv_chol(S))
    R1 = _xpsv_A1(A)
    F1 = luinv(R1)
    return(R1 * _xpsv_chol(F1 * S * F1'))
}

// Y wide (gaps allowed). Returns N x K*K*(H+1) composite responses and N x K lambda
void _xpsv_pedroni(real matrix Y, real scalar K, real scalar pfix,
    real scalar pmax, real scalar crit, real scalar type, real scalar H,
    real rowvector cum, real matrix R, real matrix L, real colvector pl,
    real matrix Rbar, real scalar minT, real matrix eb, real matrix Eall)
{
    real scalar N, i, j, T, p
    real matrix Z, Yi, y, X, F, U, S, ZZi, B, zb, P
    real colvector tix, n, okr
    N = cols(Y) / K
    T = rows(Y)
    Z = Y
    for (i = 1; i <= N; i++) {
        Yi = _xpsv_blk(Y, i, K)
        okr = rowmissing(Yi) :== 0
        for (j = 1; j <= T; j++) if (okr[j] == 0) Yi[j, .] = J(1, K, .)
        Z[|1, (i - 1) * K + 1 \ T, i * K|] = Yi :- (colsum(Yi) / sum(okr))
    }
    // time effects: cross-sectional means over the units present at t
    zb = J(T, K, .)
    for (j = 1; j <= K; j++) {
        X = Z[., _xpsv_eq(j, K, N)]
        n = rownonmissing(X)
        zb[., j] = rowsum(X) :/ n
    }
    // common VAR
    p = (pfix > 0 ? pfix : _xpsv_lag(zb, pmax, 0, crit))
    pl = J(N + 1, 1, .)
    pl[N + 1] = p
    _xpsv_reg(zb, p, 0, y = ., X = ., tix = .)
    _xpsv_ols(y, X, 1, F = ., U = ., S = ., ZZi = .)
    B = _xpsv_ident(S, F, type)
    eb = J(T, K, .)
    eb[tix, .] = U * luinv(B)'
    Rbar = _xpsv_irfrow(F, B, H, cum)
    R = J(N, K * K * (H + 1), .)
    L = J(N, K, .)
    Eall = J(T, K * N, .)
    for (i = 1; i <= N; i++) {
        Yi = _xpsv_blk(Z, i, K)
        if (sum(rowmissing(Yi) :== 0) >= minT) {
            p = (pfix > 0 ? pfix : _xpsv_lag(Yi, pmax, 0, crit))
            _xpsv_reg(Yi, p, 0, y = ., X = ., tix = .)
            if (rows(y) > cols(X) + K) {
                _xpsv_ols(y, X, 1, F = ., U = ., S = ., ZZi = .)
                B = _xpsv_ident(S, F, type)
                if (hasmissing(B) == 0) {
                    pl[i] = p
                    U = U * luinv(B)'
                    for (j = 1; j <= K; j++) {
                        Eall[tix, (i - 1) * K + j] = U[., j]
                        P = U[., j], eb[tix, j]
                        P = select(P, rowmissing(P) :== 0)
                        if (rows(P) > 3) L[i, j] = correlation(P)[2, 1]
                    }
                    R[i, .] = _xpsv_irfrow(F, B, H, cum)
                }
            }
        }
    }
}

// scale a block of responses by a row of shock weights
real rowvector _xpsv_scale(real rowvector r, real rowvector w, real scalar K,
    real scalar H)
{
    return(vec(J(K * (H + 1), 1, 1) * w)' :* r)
}

// FEVD for one unit: rows key (shock,response,step), cols share, common, idio
real matrix _xpsv_fevd(real rowvector r, real rowvector lam, real scalar K,
    real scalar S, real scalar H)
{
    real matrix Q, O, tot
    real scalar j, m, c
    Q = colshape(r, H + 1)'
    Q = Q :^ 2
    for (c = 1; c <= cols(Q); c++) Q[., c] = runningsum(Q[., c])
    O = J(K * S * (H + 1), 3, .)
    for (j = 1; j <= K; j++) {
        tot = J(H + 1, 1, 0)
        for (m = 1; m <= S; m++) tot = tot + Q[., (m - 1) * K + j]
        for (m = 1; m <= S; m++) {
            c = ((m - 1) * K + j - 1) * (H + 1)
            O[|c + 1, 1 \ c + H + 1, 1|] = Q[., (m - 1) * K + j] :/ tot
            if (cols(lam) > 0) {
                O[|c + 1, 2 \ c + H + 1, 2|] = O[|c + 1, 1 \ c + H + 1, 1|] * lam[m]^2
                O[|c + 1, 3 \ c + H + 1, 3|] = O[|c + 1, 1 \ c + H + 1, 1|] * (1 - lam[m]^2)
            }
        }
    }
    return(O)
}

void _xpsv_pedroni_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar pfix, real scalar pmax,
    real scalar crit, real scalar type, real scalar H, real rowvector cum,
    real scalar qlo, real scalar qhi, real scalar minT, string scalar xname,
    string scalar atname)
{
    real matrix Y, R, L, Rb, Rc, Ri, O, FE, X, B, At, G, eb, Eall, D
    real colvector ids, tt, pl, ok
    real scalar K, N, i, n
    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., K = .)
    N = rows(ids)
    _xpsv_pedroni(Y, K, pfix, pmax, crit, type, H, cum, R = ., L = ., pl = .,
        Rb = ., minT, eb = ., Eall = .)
    ok = (rowmissing(R) + rowmissing(L)) :== 0
    n = sum(ok)
    if (n < 2) {
        errprintf("fewer than two units could be estimated; reduce the number of lags\n")
        exit(2001)
    }
    Rc = R
    Ri = R
    FE = J(cols(R), 3, 0)
    for (i = 1; i <= N; i++) {
        if (ok[i]) {
            Rc[i, .] = _xpsv_scale(R[i, .], L[i, .], K, H)
            Ri[i, .] = _xpsv_scale(R[i, .], sqrt(1 :- L[i, .]:^2), K, H)
            FE = FE + _xpsv_fevd(R[i, .], L[i, .], K, K, H) / n
        }
    }
    O = _xpsv_irfkey(K, K, H)
    for (i = 1; i <= 3; i++) {
        D = select((i == 1 ? R : (i == 2 ? Rc : Ri)), ok)
        O = O, mean(D)', _xpsv_q(D, .5)', _xpsv_q(D, qlo)', _xpsv_q(D, qhi)',
            (_xpsv_sd(D) / sqrt(n))'
    }
    st_matrix("r(irf)", O)
    st_matrix("r(irfbar)", (_xpsv_irfkey(K, K, H), Rb'))
    st_matrix("r(fevd)", (_xpsv_irfkey(K, K, H), FE))
    st_matrix("r(lambda)", (ids, pl[|1 \ N|], L))
    st_matrix("r(Rcomposite)", (ids, R))
    st_matrix("r(Rcommon)", (ids, Rc))
    st_matrix("r(Ridio)", (ids, Ri))
    st_matrix("r(commonshocks)", (tt, eb))
    st_numscalar("r(pbar)", pl[N + 1])
    st_numscalar("r(N_g)", n)
    st_numscalar("r(N_all)", N)
    st_numscalar("r(T)", rows(Y))
    // member fitted responses, eqs (10)-(11)
    if (xname != "") {
        X = st_matrix(xname)
        At = st_matrix(atname)
        ok = ok :* (rowmissing(X) :== 0)
        G = J(sum(ok), 1, 1), select(X, ok)
        B = invsym(cross(G, G)) * cross(G, (select(R, ok), select(L, ok)))
        D = (J(rows(At), 1, 1), At) * B
        O = J(0, 7, .)
        for (i = 1; i <= rows(At); i++) {
            L = D[|i, cols(R) + 1 \ i, cols(R) + K|]
            L = L :* (abs(L) :<= 1) + sign(L) :* (abs(L) :> 1)
            Rb = D[|i, 1 \ i, cols(R)|]
            O = O \ (J(cols(R), 1, i), _xpsv_irfkey(K, K, H), Rb',
                _xpsv_scale(Rb, L, K, H)', _xpsv_scale(Rb, sqrt(1 :- L:^2), K, H)')
        }
        st_matrix("r(fitted)", O)
    }
}

// ======================================================================
// 7. Empting, Ozturk, Maxand and Wagner (2026)
// ======================================================================
// signed LQ decomposition M = L*Q, L lower triangular with positive diagonal
void _xpsv_lq(real matrix M, real matrix L, real matrix Q)
{
    real matrix q, r
    real colvector s
    qrd(M', q = ., r = .)
    s = sign(diagonal(r))
    s = s + (s :== 0)
    L = (s :* r)'
    Q = (q :* s')'
}

// eps: n x K baseline shocks, pr: n x L proxies.
// s2: 1 NQ 2 MR 3 JL 4 LT. B0: baseline impact used by MR. Returns K x K1 matrix Q1
real matrix _xpsv_q1(real matrix eps, real matrix pr, real scalar K1,
    real scalar s2, real matrix B0, real rowvector d)
{
    real scalar K, L
    real matrix S, U, Vt, M1, W, a, b, Lo, B
    real colvector s
    K = cols(eps)
    L = cols(pr)
    S = cross(eps, pr) / rows(eps)
    if (hasmissing(S)) return(J(K, K1, .))
    fullsvd(S, U = ., s = ., Vt = .)
    d = s[|1 \ K1|]'
    if (K1 == K & L == K) {
        // full identification by proxies
    }
    M1 = Vt[|1, 1 \ K1, K1|]' * diag(s[|1 \ K1|])
    if (s2 == 1) {
        svd(M1, a = ., s = ., b = .)
        W = (a * b)'
    }
    else if (s2 == 3) {
        _xpsv_lq(M1, Lo = ., W = .)
        W = W'
    }
    else if (s2 == 4) {
        _xpsv_lq(U[|1, 1 \ K1, K1|], Lo = ., W = .)
        W = W'
    }
    else {
        B = B0 * U
        if (K1 < K) {
            M1 = B[|1, 1 \ K1, K1|] - B[|1, K1 + 1 \ K1, K|] *
                luinv(B[|K1 + 1, K1 + 1 \ K, K|]) * B[|K1 + 1, 1 \ K, K1|]
        }
        else M1 = B
        _xpsv_lq(M1, Lo = ., W = .)
        W = W'
    }
    return(U[|1, 1 \ K, K1|] * W)
}

// estimation step shared by the sample and the bootstrap.
// Y: wide (T0+T) x KN with p pre-sample rows; PR: T x L*N proxies (or 0 columns)
// F: N x K*(det+Kp) rows vec(F'), U: T x KN residuals, R: N x K*K1*(H+1)
void _xpsv_pmg(real matrix Y, real matrix PR, real scalar K, real scalar p,
    real scalar det, real scalar dof, real scalar K1, real scalar s2,
    real scalar pool, real scalar H, real rowvector cum, real matrix Psi,
    real colvector del, real matrix F, real matrix U, real matrix R,
    real matrix Bm, real rowvector d, pointer(real matrix) colvector ZC)
{
    real scalar N, i, L, T, nz, n1
    real matrix y, Z, Fi, u, S, ZZi, B0, E, M, Q1, B0m
    real colvector tix
    pointer(real matrix) colvector PB
    N = cols(Y) / K
    L = cols(PR) / N
    T = rows(Y) - p
    nz = det + K * p
    F = J(N, K * nz, .)
    U = J(T, K * N, .)
    R = J(N, K * K1 * (H + 1), .)
    Bm = J(N, K * K1, .)
    PB = J(N, 1, NULL)
    E = J(T * N, K, .)
    M = J(T * N, L, .)
    B0m = J(K, K, 0)
    d = J(1, K1, .)
    for (i = 1; i <= N; i++) {
        _xpsv_reg(_xpsv_blk(Y, i, K), p, det, y = ., Z = ., tix = .)
        _xpsv_ols(y, Z, dof, Fi = ., u = ., S = ., ZZi = .)
        F[i, .] = vec(Fi')'
        U[|1, (i - 1) * K + 1 \ T, i * K|] = u
        B0 = cholesky(_xpsv_sym(S))
        PB[i] = &(B0 * 1)
        B0m = B0m + B0 / N
        n1 = (i - 1) * T
        E[|n1 + 1, 1 \ n1 + T, K|] = u * luinv(B0)'
        if (L > 0) M[|n1 + 1, 1 \ n1 + T, L|] = PR[|1, (i - 1) * L + 1 \ T, i * L|]
    }
    if (L == 0) Q1 = I(K)[|1, 1 \ K, K1|]
    else if (pool) Q1 = _xpsv_q1(E, M, K1, s2, B0m, d)
    for (i = 1; i <= N; i++) {
        if (L > 0 & pool == 0) {
            n1 = (i - 1) * T
            Q1 = _xpsv_q1(E[|n1 + 1, 1 \ n1 + T, K|], M[|n1 + 1, 1 \ n1 + T, L|],
                K1, s2, *PB[i], d)
        }
        Fi = rowshape(F[i, .], K)
        if (rows(Psi) > 0) Fi = _xpsv_bab(Fi, rowshape(Psi[i, .], K), det, del)
        S = *PB[i] * Q1
        Bm[i, .] = vec(S)'
        R[i, .] = _xpsv_irfrow(Fi[|1, det + 1 \ K, nz|], S, H, cum)
        if (rows(Psi) > 0) F[i, .] = vec(Fi')'
    }
}

// bias correction with Kilian's stationarity adjustment (deltas) or delta = 1
real matrix _xpsv_bab(real matrix F, real matrix Psi, real scalar det,
    real colvector del)
{
    real scalar j, K, nz
    real matrix G
    K = rows(F)
    nz = cols(F)
    if (rows(del) == 1) return(F - del[1] * Psi)
    if (_xpsv_maxroot(F[|1, det + 1 \ K, nz|]) >= 1) return(F)
    for (j = 1; j <= rows(del); j++) {
        G = F - del[j] * Psi
        if (_xpsv_maxroot(G[|1, det + 1 \ K, nz|]) < 1) return(G)
    }
    return(F)
}

// recentering means for time blocks: row s = mean over r of u_{r+s}
real matrix _xpsv_blockmean(real matrix U, real scalar bt)
{
    real scalar s, T
    real matrix M
    T = rows(U)
    M = J(bt, cols(U), .)
    for (s = 1; s <= bt; s++) M[s, .] = mean(U[|s, 1 \ T - bt + s, cols(U)|])
    return(M)
}

// Algorithm 1 (panel block bootstrap) and Algorithm 2 (bootstrap after bootstrap)
// bt, bi: 0 no resampling, 1 iid, >1 block length
// BS: reps x K*K1*(H+1) mean-group responses; FS: mean of the coefficient draws
void _xpsv_pbb(real matrix Y, real matrix PR, real scalar K, real scalar p,
    real scalar det, real scalar dof, real scalar K1, real scalar s2,
    real scalar pool, real scalar H, real rowvector cum, real matrix F,
    real matrix U, real matrix Psi, real colvector del, real scalar bt,
    real scalar bi, real scalar reps, real scalar dots, real matrix BS,
    real matrix FS)
{
    real scalar N, T, r, i, t, j, L, g, ok
    real matrix Um, Ys, Us, Ps, Fs, U2, R, Bm, y, Fi, C, yy, A
    real colvector ts, is, st, s, z
    real rowvector d, yt
    pointer(real matrix) colvector ZC, FA
    pointer(real colvector) colvector FC
    N = cols(Y) / K
    L = cols(PR) / N
    T = rows(U)
    BS = J(reps, K * K1 * (H + 1), .)
    FS = J(N, cols(F), 0)
    Um = (bt > 0 ? _xpsv_blockmean(U, bt) : mean(U))
    FA = J(N, 1, NULL)
    for (i = 1; i <= N; i++) FA[i] = &(rowshape(F[i, .], K)' * 1)
    g = 0
    for (r = 1; r <= reps; r++) {
        // resampling indices
        if (bt > 0) {
            st = floor(runiform(ceil(T / bt), 1) * (T - bt + 1))
            ts = vec((st * J(1, bt, 1) + J(rows(st), 1, (1..bt)))')[|1 \ T|]
            s = vec((J(rows(st), 1, (1..bt)))')[|1 \ T|]
        }
        else {
            ts = (1::T)
            s = J(T, 1, 1)
        }
        if (bi > 0) {
            st = floor(runiform(ceil(N / bi), 1) * N)
            is = vec((st * J(1, bi, 1) + J(rows(st), 1, (1..bi)))')[|1 \ N|]
            is = is - N * (is :> N)
        }
        else is = (1::N)
        Ys = Y
        Ps = PR
        for (i = 1; i <= N; i++) {
            j = is[i]
            Us = U[|1, (j - 1) * K + 1 \ T, j * K|][ts, .] -
                Um[|1, (j - 1) * K + 1 \ rows(Um), j * K|][s, .]
            if (L > 0) Ps[|1, (i - 1) * L + 1 \ T, i * L|] =
                PR[|1, (j - 1) * L + 1 \ T, j * L|][ts, .]
            y = _xpsv_blk(Y, i, K)
            y = _xpsv_recur(y, Us, *FA[i], p, det)
            Ys[|1, (i - 1) * K + 1 \ rows(Y), i * K|] = y
        }
        _xpsv_pmg(Ys, Ps, K, p, det, dof, K1, s2, pool, H, cum, Psi, del,
            Fs = ., U2 = ., R = ., Bm = ., d = ., ZC)
        if (hasmissing(R) == 0) {
            BS[r, .] = mean(R)
            FS = FS + Fs
            g = g + 1
        }
        if (dots) {
            if (mod(r, 50) == 0) {
                printf("{txt}. %5.0f\n", r)
                displayflush()
            }
            else if (mod(r, 1) == 0) {
                printf("{txt}.")
                displayflush()
            }
        }
    }
    FS = FS / g
}

// recursive design; Ft is n_Z x K (transposed coefficients)
real matrix _xpsv_recur(real matrix Y0, real matrix U, real matrix Ft,
    real scalar p, real scalar det)
{
    real scalar t, K, T, j
    real matrix Y, D, A
    real rowvector x
    K = cols(Y0)
    T = rows(U)
    Y = Y0
    D = U
    if (det == 1) D = D :+ Ft[1, .]
    if (det == 2) D = D :+ Ft[1, .] + ((p + 1)::(p + T)) * Ft[2, .]
    A = Ft[|det + 1, 1 \ rows(Ft), K|]
    x = J(1, 0, .)
    for (j = 1; j <= p; j++) x = x, Y0[p + 1 - j, .]
    for (t = 1; t <= T; t++) {
        D[t, .] = D[t, .] + x * A
        if (p > 1) x = D[t, .], x[|1 \ K * (p - 1)|]
        else x = D[t, .]
    }
    Y[|p + 1, 1 \ p + T, K|] = D
    return(Y)
}

void _xpsv_proxy_st(string scalar vars, string scalar pvars, string scalar idv,
    string scalar tv, string scalar touse, real scalar delta, real scalar p,
    real scalar det, real scalar dof, real scalar K1, real scalar s2,
    real scalar pool, real scalar H, real rowvector cum, real scalar reps,
    real scalar bt, real scalar bi, real scalar bc, real scalar reps1,
    real scalar hall, real scalar level, real scalar dots)
{
    real matrix Y, P, PR, F, U, R, Bm, Psi, BS, FS, O, lo, hi, th, F2, FE, A
    real colvector ids, tt, tp, del
    real rowvector d
    real scalar K, N, L, a, T, i, z, i2, rt
    pointer(real matrix) colvector ZC
    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., K = .)
    N = rows(ids)
    if (hasmissing(Y)) {
        errprintf("proxy requires a balanced panel without gaps\n")
        exit(459)
    }
    T = rows(Y) - p
    if (T <= det + K * p + K) {
        errprintf("not enough time periods for this number of lags\n")
        exit(2001)
    }
    PR = J(T, 0, .)
    if (pvars != "") {
        _xpsv_load(pvars, idv, tv, touse, delta, P = ., F = ., tp = ., L = .)
        PR = P[|p + 1, 1 \ p + T, cols(P)|]
        if (hasmissing(PR)) {
            errprintf("the proxy variables have missing values in the estimation sample\n")
            exit(416)
        }
    }
    Psi = J(0, 0, .)
    del = J(1, 1, 1)
    _xpsv_pmg(Y, PR, K, p, det, dof, K1, s2, pool, H, cum, Psi, del,
        F = ., U = ., R = ., Bm = ., d = ., ZC)
    F2 = F
    if (bc > 0 & reps > 0) {
        if (bc == 1) {
            // Kilian's grid of shrinkage factors
            del = J(101, 1, 1)
            for (i = 2; i <= 101; i++) del[i] = del[i - 1] * (101 - i) / 100
            del = del[|1 \ 100|]
        }
        _xpsv_pbb(Y, PR, K, p, det, dof, K1, s2, pool, 0, cum, F, U, Psi, del,
            bt, bi, reps1, 0, BS = ., FS = .)
        Psi = FS - F
        _xpsv_pmg(Y, PR, K, p, det, dof, K1, s2, pool, H, cum, Psi, del,
            F2 = ., U = ., R = ., Bm = ., d = ., ZC)
    }
    th = mean(R)
    a = (100 - level) / 200
    O = _xpsv_irfkey(K1, K, H), th'
    z = invnormal(1 - a)
    if (reps > 0) {
        _xpsv_pbb(Y, PR, K, p, det, dof, K1, s2, pool, H, cum, F2, U, Psi, del,
            bt, bi, reps, dots, BS = ., FS = .)
        BS = select(BS, rowmissing(BS) :== 0)
        lo = _xpsv_q(BS, a)
        hi = _xpsv_q(BS, 1 - a)
        if (hall) {
            FS = 2 * th - hi
            hi = 2 * th - lo
            lo = FS
        }
        O = O, lo', hi', _xpsv_sd(BS)'
        st_matrix("r(bsirf)", BS[|1, 1 \ min((rows(BS), 2000)), cols(BS)|])
        st_numscalar("r(reps)", rows(BS))
    }
    else O = O, J(rows(O), 3, .)
    // MG-SE and MG-PC bands
    O = O, (th - z * _xpsv_sd(R) / sqrt(N))', (th + z * _xpsv_sd(R) / sqrt(N))',
        _xpsv_q(R, a)', _xpsv_q(R, 1 - a)'
    FE = J(rows(O), 1, 0)
    if (K1 == K) {
        for (i = 1; i <= N; i++) FE = FE + _xpsv_fevd(R[i, .], J(1, 0, .), K, K, H)[., 1] / N
        st_matrix("r(fevd)", (_xpsv_irfkey(K, K, H), FE, J(rows(FE), 2, .)))
    }
    A = J(N, 1, .)
    for (i = 1; i <= N; i++) {
        A[i] = _xpsv_maxroot(rowshape(F2[i, .], K)[|1, det + 1 \ K, det + K * p|])
    }
    st_matrix("r(roots)", (ids, A))
    st_matrix("r(irf)", O)
    st_matrix("r(Rcomposite)", (ids, R))
    st_matrix("r(b)", mean(F2))
    if (N > 1) st_matrix("r(V)", cross(F2 :- mean(F2), F2 :- mean(F2)) / (N * (N - 1)))
    st_matrix("r(bunits)", (ids, F2))
    st_matrix("r(B)", rowshape(mean(Bm), K1)')
    st_matrix("r(Bse)", rowshape(_xpsv_sd(Bm) / sqrt(N), K1)')
    if (pvars != "") st_matrix("r(strength)", d)
    st_numscalar("r(N_g)", N)
    st_numscalar("r(T)", T)
    // residual cross-section dependence by equation
    O = J(K, 4, .)
    for (i = 1; i <= K; i++) O[i, .] = _xpsv_cd(U[., _xpsv_eq(i, K, N)])
    st_matrix("r(cd)", O)
}

// ======================================================================
// 8. Nazlioglu and Karul (2024)
// ======================================================================
// Z: T x mN levels. meth 0 none, 1 PANIC, 2 PANICCA. det 1 constant, 2 trend
real matrix _xpsv_defactor(real matrix Z, real scalar m, real scalar meth,
    real scalar det, real scalar kf, real scalar kmax, real scalar k,
    real matrix IC, real rowvector khat, real matrix fo)
{
    real matrix z, f, l, E
    real rowvector ev
    real scalar N, j, T
    N = cols(Z) / m
    T = rows(Z)
    k = 0
    if (meth == 0) return(Z)
    z = Z[|2, 1 \ T, cols(Z)|] - Z[|1, 1 \ T - 1, cols(Z)|]
    if (det == 2) z = z :- mean(z)
    if (meth == 1) {
        IC = _xpsv_ic(z, min((kmax, T - 2, cols(z) - 1)), khat = .)
        k = (kf >= 0 ? kf : khat[-kf])
        _xpsv_pca(z, k, f = ., l = ., ev = .)
    }
    else {
        k = m
        f = J(T - 1, m, .)
        for (j = 1; j <= m; j++) f[., j] = mean(z[., _xpsv_eq(j, m, N)]')'
        l = invsym(cross(f, f)) * cross(f, z)
    }
    E = z - f * l
    for (j = 1; j <= cols(E); j++) E[., j] = runningsum(E[., j])
    fo = f
    return(E)
}

// LA-VAR(k+d) Wald test that cause (col c) does not enter equation e
// returns (Wald, p)
real rowvector _xpsv_lavar(real matrix Y, real scalar k, real scalar d,
    real scalar det, real scalar e, real scalar c, real scalar mle)
{
    real matrix y, Z, F, U, S, ZZi, V
    real colvector tix, b, ix
    real scalar m, j, W
    m = cols(Y)
    _xpsv_reg(Y, k + d, det, y = ., Z = ., tix = .)
    if (rows(y) <= cols(Z) + 1) return((., .))
    _xpsv_ols(y, Z, 1 - mle, F = ., U = ., S = ., ZZi = .)
    ix = J(k, 1, .)
    for (j = 1; j <= k; j++) ix[j] = det + (j - 1) * m + c
    b = F[e, ix']'
    V = S[e, e] * ZZi[ix, ix]
    W = b' * invsym(V) * b
    return((W, chi2tail(k, W)))
}

void _xpsv_causal_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar meth, real scalar det,
    real scalar kf, real scalar kmax, real scalar pfix, real scalar pmax,
    real scalar crit, real scalar d, string scalar dname, real scalar mle)
{
    real matrix Y, E, IC, fo, R, Un, Yi
    real colvector ids, tt, pl, dv, pv
    real rowvector khat, w
    real scalar m, N, k, i, e, c, r, P
    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., m = .)
    N = rows(ids)
    if (hasmissing(Y) & meth > 0) {
        errprintf("factor removal requires a balanced panel without gaps\n")
        exit(459)
    }
    dv = J(N, 1, d)
    if (dname != "") dv = st_matrix(dname)
    E = _xpsv_defactor(Y, m, meth, det, kf, kmax, k = ., IC = ., khat = ., fo = .)
    pl = J(N, 1, pfix)
    R = J(m * (m - 1), 8, .)
    Un = J(N, 2 * m * (m - 1), .)
    for (i = 1; i <= N; i++) {
        Yi = _xpsv_blk(E, i, m)
        if (pfix <= 0) pl[i] = _xpsv_lag(Yi, pmax, det, crit)
    }
    r = 0
    for (e = 1; e <= m; e++) {
        for (c = 1; c <= m; c++) {
            if (c != e) {
                r = r + 1
                pv = J(N, 1, .)
                for (i = 1; i <= N; i++) {
                    w = _xpsv_lavar(_xpsv_blk(E, i, m), pl[i], dv[i], det, e, c, mle)
                    Un[i, 2 * r - 1] = w[1]
                    Un[i, 2 * r] = w[2]
                    pv[i] = w[2]
                }
                pv = select(pv, pv :< .)
                pv = pv + (pv :< 1e-300) * 1e-300
                P = -2 * sum(ln(pv))
                R[r, .] = (c, e, P, chi2tail(2 * rows(pv), P),
                    (P - 2 * rows(pv)) / sqrt(4 * rows(pv)), 0, rows(pv), mean(pv :< .05))
                R[r, 6] = normal(-R[r, 5])
            }
        }
    }
    st_matrix("r(table)", R)
    st_matrix("r(units)", (ids, pl, dv, Un))
    st_numscalar("r(k)", k)
    st_numscalar("r(N_g)", N)
    st_numscalar("r(T)", rows(Y))
    if (meth == 1) {
        st_matrix("r(ic)", ((0::(rows(IC) - 1)), IC))
        st_matrix("r(khat)", khat)
    }
    E = J(m, 4, .)
    for (e = 1; e <= m; e++) {
        E[e, .] = _xpsv_cd(Y[|2, 1 \ rows(Y), cols(Y)|][., _xpsv_eq(e, m, N)] -
            Y[|1, 1 \ rows(Y) - 1, cols(Y)|][., _xpsv_eq(e, m, N)])
    }
    st_matrix("r(cd)", E)
}

// ======================================================================
// 9. Rebucci (2010): FE, MG and Anderson-Hsiao IV
// ======================================================================
// b rows are vec(F') with F = (A1..Ap). Balanced or unbalanced
void _xpsv_pool(real matrix Y, real scalar K, real scalar p, real scalar rob,
    real rowvector bfe, real matrix Vfe, real rowvector bmg, real matrix Vmg,
    real rowvector biv, real matrix Viv, real matrix C, real matrix Su,
    real matrix Sfe, real scalar nobs)
{
    real scalar N, i, j, T, n, ng, kk
    real matrix Yi, y, Z, F, U, S, ZZi, XX, XY, D, W, WX, WY, WW, d, e, YY, G, M, P
    real colvector tix, ok
    pointer(real matrix) colvector PX, PY
    N = cols(Y) / K
    T = rows(Y)
    kk = K * p
    C = J(N, K * kk, .)
    Su = J(N, K * K, .)
    XX = J(kk, kk, 0)
    XY = J(kk, K, 0)
    YY = J(K, K, 0)
    WX = XX
    WW = XX
    WY = XY
    PX = J(N, 1, NULL)
    PY = J(N, 1, NULL)
    n = 0
    ng = 0
    real scalar niv
    real matrix DD
    niv = 0
    DD = J(K, K, 0)
    for (i = 1; i <= N; i++) {
        Yi = _xpsv_blk(Y, i, K)
        _xpsv_reg(Yi, p, 0, y = ., Z = ., tix = .)
        if (rows(y) > kk + 1) {
            y = y :- mean(y)
            Z = Z :- mean(Z)
            PX[i] = &(Z * 1)
            PY[i] = &(y * 1)
            XX = XX + cross(Z, Z)
            XY = XY + cross(Z, y)
            n = n + rows(y)
            ng = ng + 1
            if (rows(y) > kk + 1 + K) {
                _xpsv_ols(y, Z, 0, F = ., U = ., S = ., ZZi = .)
                C[i, .] = vec(F')'
                Su[i, .] = vec(S * rows(y) / (rows(y) - kk - 1))'
            }
            // Anderson-Hsiao: differences instrumented by y_{t-2} and lagged differences
            d = Yi[|2, 1 \ T, K|] - Yi[|1, 1 \ T - 1, K|]
            if (T - 1 - p > 0) {
                _xpsv_iv(Yi, d, p, e = ., D = ., W = .)
                if (rows(e) > 0) {
                    WX = WX + cross(W, D)
                    WY = WY + cross(W, e)
                    WW = WW + cross(W, W)
                    niv = niv + rows(e)
                }
            }
        }
    }
    nobs = n
    ZZi = invsym(XX)
    F = ZZi * XY
    bfe = vec(F)'
    S = J(K, K, 0)
    M = J(K * kk, K * kk, 0)
    for (i = 1; i <= N; i++) {
        if (PX[i] != NULL) {
            U = *PY[i] - *PX[i] * F
            S = S + cross(U, U)
            if (rob) {
                G = vec(cross(*PX[i], U))
                M = M + G * G'
            }
        }
    }
    S = S / (n - ng - kk)
    Sfe = S
    if (rob) Vfe = ng / (ng - 1) * (I(K) # ZZi) * M * (I(K) # ZZi)
    else Vfe = S # ZZi
    ok = rowmissing(C) :== 0
    D = select(C, ok)
    bmg = mean(D)
    Vmg = cross(D :- bmg, D :- bmg) / (rows(D) * (rows(D) - 1))
    // IV
    biv = J(1, K * kk, .)
    Viv = J(K * kk, K * kk, .)
    if (niv > kk) {
        P = luinv(WX)
        if (hasmissing(P) == 0) {
            F = P * WY
            biv = vec(F)'
            for (i = 1; i <= N; i++) {
                if (PX[i] != NULL) {
                    Yi = _xpsv_blk(Y, i, K)
                    d = Yi[|2, 1 \ T, K|] - Yi[|1, 1 \ T - 1, K|]
                    _xpsv_iv(Yi, d, p, e = ., D = ., W = .)
                    if (rows(e) > 0) {
                        U = e - D * F
                        DD = DD + cross(U, U)
                    }
                }
            }
            Viv = (DD / (niv - kk)) # _xpsv_sym(P * WW * P')
        }
    }
}

// dependent e = dy_t, regressors dy_{t-1..t-p}, instruments y_{t-2}, dy_{t-2..t-p}
void _xpsv_iv(real matrix Yi, real matrix d, real scalar p, real matrix e,
    real matrix D, real matrix W)
{
    real scalar T, K, j
    real colvector ok
    T = rows(Yi)
    K = cols(Yi)
    // d[s,.] = y_{s+1} - y_s ; t runs p+2..T so that dy_{t-p} exists
    e = d[|p + 1, 1 \ T - 1, K|]
    D = J(rows(e), 0, 0)
    for (j = 1; j <= p; j++) D = D, d[|p + 1 - j, 1 \ T - 1 - j, K|]
    W = Yi[|p, 1 \ T - 2, K|]
    for (j = 2; j <= p; j++) W = W, d[|p + 1 - j, 1 \ T - 1 - j, K|]
    ok = (rowmissing(e) + rowmissing(D) + rowmissing(W)) :== 0
    if (sum(ok) < rows(ok)) {
        e = select(e, ok)
        D = select(D, ok)
        W = select(W, ok)
    }
}

void _xpsv_pool_st(string scalar vars, string scalar idv, string scalar tv,
    string scalar touse, real scalar delta, real scalar p, real scalar rob,
    real scalar H, real rowvector cum)
{
    real matrix Y, Vfe, Vmg, Viv, C, Su, Sfe, D, A, R, O, Vd, Vi, U, CD, y, Z, Rf
    real colvector ids, tt, ok, rt, tix
    real rowvector bfe, bmg, biv, q, ev
    real scalar K, N, nobs, i, h, df, j, hs, dfs
    real matrix Vec
    _xpsv_load(vars, idv, tv, touse, delta, Y = ., ids = ., tt = ., K = .)
    N = rows(ids)
    _xpsv_pool(Y, K, p, rob, bfe = ., Vfe = ., bmg = ., Vmg = ., biv = ., Viv = .,
        C = ., Su = ., Sfe = ., nobs = .)
    ok = rowmissing(C) :== 0
    if (sum(ok) < 2) {
        errprintf("fewer than two units have enough observations\n")
        exit(2001)
    }
    // Hausman-type comparison of FE and MG
    q = bmg - bfe
    Vd = _xpsv_sym(Vmg - Vfe)
    symeigensystem(Vd, Vec = ., ev = .)
    df = sum(ev :> 1e-10 * max((abs(ev), 1e-300)))
    h = .
    if (df > 0) {
        A = Vec[|1, 1 \ rows(Vec), df|]
        h = q * A * diag(1 :/ ev[|1 \ df|]) * A' * q'
    }
    st_numscalar("r(hausman)", h)
    st_numscalar("r(hausman_df)", df)
    st_numscalar("r(hausman_p)", (df > 0 ? chi2tail(df, h) : .))
    st_numscalar("r(hausman_pd)", df == cols(q))
    // roots, responses
    rt = J(N, 1, .)
    R = J(N, K * K * (H + 1), .)
    hs = 0
    for (i = 1; i <= N; i++) {
        if (ok[i]) {
            A = rowshape(C[i, .], K)
            rt[i] = _xpsv_maxroot(A)
            R[i, .] = _xpsv_irfrow(A, _xpsv_chol(rowshape(Su[i, .], K)), H, cum)
        }
    }
    // Swamy-type slope homogeneity statistic
    real matrix Wn, Ws, Wi
    real colvector Wb, gi
    Ws = J(cols(bfe), cols(bfe), 0)
    Wb = J(cols(bfe), 1, 0)
    for (i = 1; i <= N; i++) {
        if (ok[i]) {
            _xpsv_reg(_xpsv_blk(Y, i, K), p, 1, y = ., Z = ., tix = .)
            Z = Z[|1, 2 \ rows(Z), cols(Z)|]
            Z = Z :- mean(Z)
            Wi = invsym(rowshape(Su[i, .], K)) # cross(Z, Z)
            Ws = Ws + Wi
            Wb = Wb + Wi * C[i, .]'
        }
    }
    Wb = invsym(Ws) * Wb
    for (i = 1; i <= N; i++) {
        if (ok[i]) {
            _xpsv_reg(_xpsv_blk(Y, i, K), p, 1, y = ., Z = ., tix = .)
            Z = Z[|1, 2 \ rows(Z), cols(Z)|]
            Z = Z :- mean(Z)
            gi = C[i, .]' - Wb
            hs = hs + gi' * (invsym(rowshape(Su[i, .], K)) # cross(Z, Z)) * gi
        }
    }
    dfs = cols(bfe) * (sum(ok) - 1)
    st_numscalar("r(swamy)", hs)
    st_numscalar("r(swamy_df)", dfs)
    st_numscalar("r(delta)", (hs - dfs) / sqrt(2 * dfs))
    Rf = _xpsv_irfrow(rowshape(bfe, K), _xpsv_chol(Sfe), H, cum)
    D = select(R, ok)
    O = _xpsv_irfkey(K, K, H), mean(D)', (_xpsv_sd(D) / sqrt(sum(ok)))',
        _xpsv_q(D, .5)', Rf'
    st_matrix("r(irf)", O)
    st_matrix("r(bfe)", bfe)
    st_matrix("r(Vfe)", Vfe)
    st_matrix("r(bmg)", bmg)
    st_matrix("r(Vmg)", Vmg)
    st_matrix("r(biv)", biv)
    st_matrix("r(Viv)", Viv)
    st_matrix("r(bunits)", (ids, C))
    st_matrix("r(roots)", (ids, rt))
    st_matrix("r(Sfe)", Sfe)
    st_numscalar("r(rootmg)", _xpsv_maxroot(rowshape(bmg, K)))
    st_numscalar("r(rootfe)", _xpsv_maxroot(rowshape(bfe, K)))
    st_numscalar("r(N_g)", sum(ok))
    st_numscalar("r(T)", nobs / sum(ok))
    st_numscalar("r(N)", nobs)
    // CD on mean-group residuals
    U = J(rows(Y), K * N, .)
    for (i = 1; i <= N; i++) {
        if (ok[i]) {
            _xpsv_reg(_xpsv_blk(Y, i, K), p, 0, y = ., Z = ., tix = .)
            D = (y :- mean(y)) - (Z :- mean(Z)) * rowshape(C[i, .], K)'
            for (j = 1; j <= K; j++) U[tix, (i - 1) * K + j] = D[., j]
        }
    }
    CD = J(K, 4, .)
    for (j = 1; j <= K; j++) CD[j, .] = _xpsv_cd(U[|p + 1, 1 \ rows(U), cols(U)|][., _xpsv_eq(j, K, N)])
    st_matrix("r(cd)", CD)
}

// ======================================================================
// 10. table builders
// ======================================================================
string scalar _xpsv_star(real scalar p)
{
    if (p >= .) return("   ")
    if (p < .01) return("***")
    if (p < .05) return("** ")
    if (p < .10) return("*  ")
    return("   ")
}

// equations in columns, estimate with stars and the error below.
// B, S: K x n; P: p-values (or 0/1 coded as p in the Bayesian tables)
void _xpsv_eqtab(string scalar Bn, string scalar Sn, string scalar Pn,
    string scalar eqs, string scalar xs, string scalar corner, real scalar maxc)
{
    real matrix B, S, P
    string rowvector e, x
    real scalar K, n, c1, c2, j, i, w, zero
    string scalar f
    B = st_matrix(Bn)
    S = st_matrix(Sn)
    P = st_matrix(Pn)
    e = tokens(eqs)
    x = tokens(xs)
    K = rows(B)
    n = cols(B)
    c1 = 1
    while (c1 <= K) {
        c2 = min((K, c1 + maxc - 1))
        w = min((20, floor(60 / (c2 - c1 + 1))))
        f = "%" + strofreal(w - 3) + "s"
        printf("{txt}{hline 78}\n")
        printf("{txt}%-18s", abbrev(corner, 17))
        for (j = c1; j <= c2; j++) printf("{txt}" + f + "   ", abbrev(e[j], w - 4))
        printf("\n{txt}{hline 78}\n")
        for (i = 1; i <= n; i++) {
            printf("{txt}%-18s", abbrev(x[i], 17))
            for (j = c1; j <= c2; j++) {
                zero = (B[j, i] == 0 & (S[j, i] == 0 | S[j, i] >= .))
                if (zero) printf("{txt}" + f + "   ", "0")
                else printf("{res}" + f + "{txt}%s", _xpsv_num(B[j, i]), _xpsv_star(P[j, i]))
            }
            printf("\n%-18s", "")
            for (j = c1; j <= c2; j++) {
                zero = (B[j, i] == 0 & S[j, i] == 0)
                if (S[j, i] < . & !zero) printf("{txt}" + f + "   ", "(" + _xpsv_num(S[j, i]) + ")")
                else printf("{txt}" + f + "   ", "")
            }
            printf("\n")
        }
        printf("{txt}{hline 78}\n")
        c1 = c2 + 1
    }
}
// number of decimals that shows about four digits of the largest value
string scalar _xpsv_dfmt(real colvector x)
{
    real scalar m
    m = max(abs(select(x, x :< .) \ 0))
    if (m == 0) return("%12.4f")
    m = max((1, min((8, 3 - floor(log10(m))))))
    return("%14." + strofreal(m) + "f")
}
// fixed-format number without a signed zero
string scalar _xpsv_fix(real scalar x, string scalar f)
{
    string scalar s
    if (x >= .) return(".")
    s = strtrim(strofreal(x, f))
    if (substr(s, 1, 1) == "-" & strtoreal(s) == 0) s = substr(s, 2, .)
    return(s)
}

string scalar _xpsv_num(real scalar x)
{
    if (x >= .) return(".")
    if (abs(x) >= 1e5 | (abs(x) < .0001 & x != 0)) return(strtrim(strofreal(x, "%9.2e")))
    if (abs(x) >= 1000) return(strtrim(strofreal(x, "%9.1f")))
    return(strtrim(strofreal(x, "%9.4f")))
}

// responses at chosen steps: one block per shock, responses in columns
void _xpsv_irftab(string scalar In, string scalar sh, string scalar re,
    real rowvector steps, real scalar maxc, real scalar band)
{
    real matrix R, X, Y
    string rowvector s, r, f
    string scalar ce, ci
    real colvector us, ur
    real scalar a, c1, c2, j, i, w, one, nc
    R = st_matrix(In)
    s = tokens(sh)
    r = tokens(re)
    us = uniqrows(R[., 1])
    ur = uniqrows(R[., 2])
    f = J(1, rows(ur), "")
    for (j = 1; j <= rows(ur); j++) f[j] = _xpsv_dfmt(select(R[., 4], R[., 2] :== ur[j]))
    for (a = 1; a <= rows(us); a++) {
        X = select(R, R[., 1] :== us[a])
        c1 = 1
        while (c1 <= rows(ur)) {
            c2 = min((rows(ur), c1 + maxc - 1))
            nc = c2 - c1 + 1
            // estimate and interval on one line when there is room
            one = band & nc <= 2
            w = (one ? (nc == 1 ? 40 : 35) : min((20, floor(70 / nc))))
            ce = "%" + strofreal(one ? 11 : w) + "s"
            ci = "%" + strofreal(one ? w - 11 : w) + "s"
            printf("\n{txt}Shock: {res}%s\n{txt}{hline 78}\n", s[us[a]])
            printf("{txt}%-8s", "Step")
            for (j = c1; j <= c2; j++) {
                printf("{txt}" + ce, abbrev(r[ur[j]], (one ? 10 : w - 2)))
                if (one) printf("{txt}" + ci, "[Interval]")
            }
            printf("\n{txt}{hline 78}\n")
            for (i = 1; i <= cols(steps); i++) {
                printf("{txt}%-8.0f", steps[i])
                for (j = c1; j <= c2; j++) {
                    Y = select(X, (X[., 2] :== ur[j]) :& (X[., 3] :== steps[i]))
                    if (rows(Y) == 0) printf("%" + strofreal(w) + "s", "")
                    else {
                        printf("{res}" + ce, _xpsv_fix(Y[1, 4], f[j]))
                        if (one) {
                            if (Y[1, 5] < .) printf("{txt}" + ci, "[" + _xpsv_fix(Y[1, 5], f[j]) + ", " + _xpsv_fix(Y[1, 6], f[j]) + "]")
                            else printf(ci, "")
                        }
                    }
                }
                printf("\n")
                if (band & !one) {
                    printf("%-8s", "")
                    for (j = c1; j <= c2; j++) {
                        Y = select(X, (X[., 2] :== ur[j]) :& (X[., 3] :== steps[i]))
                        if (rows(Y) == 0) printf(ce, "")
                        else if (Y[1, 5] >= .) printf(ce, "")
                        else printf("{txt}" + ce, "[" + _xpsv_fix(Y[1, 5], "%9.3f") + "," + _xpsv_fix(Y[1, 6], "%9.3f") + "]")
                    }
                    printf("\n")
                }
            }
            printf("{txt}{hline 78}\n")
            c1 = c2 + 1
        }
    }
}

// square matrix with labels
void _xpsv_sqtab(string scalar Mn, string scalar rn, string scalar cn,
    string scalar corner, string scalar fmt)
{
    real matrix M
    string rowvector r, c
    real scalar i, j, c1, c2, w
    string scalar f
    M = st_matrix(Mn)
    r = tokens(rn)
    c = tokens(cn)
    c1 = 1
    while (c1 <= cols(M)) {
        c2 = min((cols(M), c1 + 6))
        w = min((14, floor(62 / (c2 - c1 + 1))))
        f = "%" + strofreal(w) + "s"
        printf("{txt}{hline 78}\n%-16s", abbrev(corner, 15))
        for (j = c1; j <= c2; j++) printf("{txt}" + f, abbrev(c[j], max((5, min((w - 1, 12))))))
        printf("\n{hline 78}\n")
        for (i = 1; i <= rows(M); i++) {
            printf("{txt}%-16s", abbrev(r[i], 15))
            for (j = c1; j <= c2; j++) {
                if (M[i, j] >= .) printf("{txt}" + f, "-")
                else printf("{res}" + f, _xpsv_fix(M[i, j], fmt))
            }
            printf("\n")
        }
        printf("{txt}{hline 78}\n")
        c1 = c2 + 1
    }
}

// split e(b), e(V) in K x n tables of estimates, errors and p-values
void _xpsv_split(string scalar b, string scalar V, string scalar B,
    string scalar S, string scalar P, real scalar n)
{
    real matrix e, s
    e = colshape(st_matrix(b)', n)
    s = colshape(sqrt(diagonal(st_matrix(V))), n)
    st_matrix(B, e)
    st_matrix(S, s)
    st_matrix(P, 2 * normal(-abs(e :/ s)))
}

// unit means of variables, and profiles at the quartiles of each of them
void _xpsv_umeans(string scalar vars, string scalar idv, string scalar touse,
    string scalar Mn, string scalar An)
{
    real matrix X, M, A
    real colvector id, u
    real scalar i, j
    X = st_data(., tokens(vars), touse)
    id = st_data(., idv, touse)
    u = uniqrows(id)
    M = J(rows(u), cols(X), .)
    for (i = 1; i <= rows(u); i++) {
        for (j = 1; j <= cols(X); j++) M[i, j] = mean(select(X[., j], (id :== u[i]) :& (X[., j] :< .)))
    }
    st_matrix(Mn, M)
    if (An != "") {
        A = J(0, cols(X), .)
        for (j = 1; j <= cols(X); j++) {
            A = A \ mean(M) \ mean(M)
            A[rows(A) - 1, j] = _xpsv_q(M[., j], .25)
            A[rows(A), j] = _xpsv_q(M[., j], .75)
        }
        st_matrix(An, A)
    }
}

// summary of the loadings: mean median q25 q75 min max mean-square
real matrix _xpsv_lamsum(real matrix L, real scalar K)
{
    real matrix X
    X = L[|1, 3 \ rows(L), 2 + K|]
    X = select(X, rowmissing(X) :== 0)
    return((mean(X)', _xpsv_q(X, .5)', _xpsv_q(X, .25)', _xpsv_q(X, .75)',
        colmin(X)', colmax(X)', mean(X:^2)'))
}

// keep the requested shocks and responses (names or numbers)
void _xpsv_irfsel(string scalar Mn, string scalar sh, string scalar re,
    string scalar sn, string scalar rn, string scalar Out)
{
    real matrix M
    M = st_matrix(Mn)
    if (sh != "") M = select(M, _xpsv_inlist(M[., 1], sh, sn))
    if (re != "") M = select(M, _xpsv_inlist(M[., 2], re, rn))
    if (rows(M) == 0) {
        errprintf("no response matches shocks() and responses()\n")
        exit(198)
    }
    st_matrix(Out, M)
}

real colvector _xpsv_inlist(real colvector x, string scalar want, string scalar all)
{
    string rowvector w, a
    real colvector r
    real scalar i, j, k
    w = tokens(want)
    a = tokens(all)
    r = J(rows(x), 1, 0)
    for (i = 1; i <= cols(w); i++) {
        k = strtoreal(w[i])
        for (j = 1; j <= cols(a); j++) if (a[j] == w[i]) k = j
        if (k < .) r = r :| (x :== k)
    }
    return(r)
}

// write a string table as LaTeX (.tex) or comma separated (any other suffix)
void _xpsv_write(string scalar fn, string matrix X, string scalar title,
    string scalar note, real rowvector rules)
{
    real scalar fh, i, j, tex, k
    string scalar s, c
    tex = strlower(substr(fn, -4, 4)) == ".tex"
    k = cols(X)
    if (fileexists(fn)) unlink(fn)
    fh = fopen(fn, "w")
    if (tex) {
        fput(fh, "\begin{table}[htbp]")
        fput(fh, "\centering")
        if (title != "") fput(fh, "\caption{" + _xpsv_tex(title) + "}")
        fput(fh, "\begin{tabular}{l" + (k - 1) * "c" + "}")
        fput(fh, "\hline\hline")
    }
    else if (title != "") fput(fh, `"""' + title + `"""')
    for (i = 1; i <= rows(X); i++) {
        s = ""
        // a row that starts with a bar is a panel title
        if (substr(X[i, 1], 1, 1) == "|") {
            c = substr(X[i, 1], 2, .)
            if (tex) s = "\multicolumn{" + strofreal(k) + "}{l}{\textit{" + _xpsv_tex(c) + "}}"
            else s = `"""' + c + `"""'
        }
        else {
            for (j = 1; j <= k; j++) {
                c = X[i, j]
                if (tex) {
                    c = _xpsv_tex(c)
                    if (substr(c, 1, 1) == "-") c = "$-$" + substr(c, 2, .)
                    c = subinstr(subinstr(c, "[-", "[$-$"), ", -", ", $-$")
                    s = s + (j > 1 ? " & " : "") + c
                }
                else s = s + (j > 1 ? "," : "") + `"""' + c + `"""'
            }
        }
        if (tex) s = s + " \\"
        fput(fh, s)
        if (tex & anyof(rules, i) & i < rows(X)) fput(fh, "\hline")
    }
    if (tex) {
        fput(fh, "\hline\hline")
        fput(fh, "\end{tabular}")
        if (note != "") {
            fput(fh, "")
            fput(fh, "\smallskip")
            fput(fh, "{\footnotesize " + _xpsv_tex(note) + "}")
        }
        fput(fh, "\end{table}")
    }
    else if (note != "") fput(fh, `"""' + note + `"""')
    fclose(fh)
}
string scalar _xpsv_tex(string scalar x)
{
    string scalar s
    s = subinstr(x, "_", "\_")
    s = subinstr(s, "%", "\%")
    s = subinstr(s, "&", "\&")
    s = subinstr(s, "<", "$<$")
    if (!strpos(s, " ")) {
        if (strpos(s, "***")) s = subinstr(s, "***", "$^{***}$")
        else if (strpos(s, "**")) s = subinstr(s, "**", "$^{**}$")
        else if (strpos(s, "*")) s = subinstr(s, "*", "$^{*}$")
    }
    return(s)
}

void _xpsv_expcoef(string scalar fn, string scalar Bn, string scalar Sn,
    string scalar Pn, string scalar eqs, string scalar xs, string scalar title)
{
    real matrix B, S, P
    string matrix X
    string rowvector x
    real scalar i, j
    B = st_matrix(Bn)
    S = st_matrix(Sn)
    P = st_matrix(Pn)
    x = tokens(xs)
    X = "", tokens(eqs)
    for (i = 1; i <= cols(B); i++) {
        X = X \ (x[i], J(1, rows(B), "")) \ ("", J(1, rows(B), ""))
        for (j = 1; j <= rows(B); j++) {
            X[2 * i, j + 1] = _xpsv_num(B[j, i]) + strtrim(_xpsv_star(P[j, i]))
            X[2 * i + 1, j + 1] = "(" + _xpsv_num(S[j, i]) + ")"
        }
    }
    _xpsv_write(fn, X, title, (hasmissing(P) ? "Posterior means, posterior standard deviations in parentheses." :
        "Standard errors in parentheses. * p<0.10, ** p<0.05, *** p<0.01."), 1)
}

void _xpsv_expirf(string scalar fn, string scalar Mn, string scalar sn,
    string scalar rn, real rowvector steps, string scalar title, string scalar note)
{
    real matrix M, Y
    real colvector us, ur
    string matrix X, R
    string rowvector s, r, f
    real scalar a, i, j, band, l
    real rowvector rules
    M = st_matrix(Mn)
    s = tokens(sn)
    r = tokens(rn)
    us = uniqrows(M[., 1])
    ur = uniqrows(M[., 2])
    band = (missing(M[., 5]) < rows(M))
    f = J(1, rows(ur), "")
    for (j = 1; j <= rows(ur); j++) f[j] = _xpsv_dfmt(select(M[., 4], M[., 2] :== ur[j]))
    X = ("Step", r[ur'])
    rules = 1
    for (a = 1; a <= rows(us); a++) {
        R = ("|Shock: " + s[us[a]], J(1, rows(ur), ""))
        for (i = 1; i <= cols(steps); i++) {
            R = R \ (strofreal(steps[i]), J(1, rows(ur), ""))
            if (band) R = R \ ("", J(1, rows(ur), ""))
            l = rows(R) - band
            for (j = 1; j <= rows(ur); j++) {
                Y = select(M, (M[., 1] :== us[a]) :& (M[., 2] :== ur[j]) :& (M[., 3] :== steps[i]))
                if (rows(Y) > 0) {
                    R[l, j + 1] = _xpsv_fix(Y[1, 4], f[j])
                    if (Y[1, 5] < .) R[l + 1, j + 1] = "[" + _xpsv_fix(Y[1, 5], f[j]) + ", " + _xpsv_fix(Y[1, 6], f[j]) + "]"
                }
            }
        }
        X = X \ R
        rules = rules, rows(X)
    }
    _xpsv_write(fn, X, title, note, rules)
}

end
