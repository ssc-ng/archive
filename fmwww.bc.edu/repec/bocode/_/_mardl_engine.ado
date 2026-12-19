*! _mardl_engine 1.0.1  17dec2026
*! Computational engine of mardl (modal ARDL of Jing and Cho 2026)
*! Author: Merwan Roudane  merwanroudane920@gmail.com  github.com/merwanroudane
program define _mardl_engine, rclass
    version 17.0
    syntax varname(numeric ts) [if] [in], X(string) YLags(string) W(string) ///
        Q(numlist integer >=1) [ Exog(string) H(real 0) HConst(real 1.6)    ///
        TOLerance(real 1e-10) ITERate(integer 20000) STarts(integer 0)     ///
        UNCentered ROLL(integer 0) STEP(integer 1) MULT(numlist >0) ]
    marksample touse, novarlist
    local unc = ("`uncentered'" != "")
    tempname Q
    local nq : word count `q'
    matrix `Q' = J(1, `nq', 0)
    local j 0
    foreach v of local q {
        local j = `j' + 1
        matrix `Q'[1,`j'] = `v'
    }
    tempname b V blev Vlev phi Pi gamma beta XX stat R M
    if (`roll' > 0) {
        mata: _mardl_roll("`varlist'","`w' `exog'","`x'","`ylags'","`touse'", ///
            st_matrix("`Q'"),`h',`hconst',`tolerance',`iterate',`unc',`starts',`roll',`step',"`R'")
        return matrix roll = `R'
        exit
    }
    if ("`mult'" != "") {
        local nm : word count `mult'
        matrix `M' = J(1, `nm', 0)
        local j 0
        foreach v of local mult {
            local j = `j' + 1
            matrix `M'[1,`j'] = `v'
        }
        mata: _mardl_mult("`varlist'","`w' `exog'","`x'","`ylags'","`touse'", ///
            st_matrix("`Q'"),st_matrix("`M'"),`tolerance',`iterate',`unc',`starts',"`R'")
        return matrix mult = `R'
        exit
    }
    mata: _mardl_main("`varlist'","`w' `exog'","`x'","`ylags'","`touse'",  ///
        st_matrix("`Q'"),`h',`hconst',`tolerance',`iterate',`unc',`starts', ///
        "`b'","`V'","`blev'","`Vlev'","`phi'","`Pi'","`gamma'","`beta'","`XX'","`stat'")
    foreach m in b V blev Vlev phi Pi gamma beta XX stat {
        return matrix `m' = ``m''
    }
end

mata:
// ---------------------------------------------------------------------------
// results of one MARDL fit
// ---------------------------------------------------------------------------
struct _mardl_res {
    real scalar    n, p, k, K1, h, ht, f0, f2, omega, iter, conv, Q, mad, rc, sphi
    real colvector alpha, b0, u, phi, gamma, beta, delta
    real matrix    Pi, XXi, bec, Vec, blev, Vlev
}

// objective Q_nh(alpha) = n^-1 sum phi_h(y - z'alpha)
real scalar _mardl_obj(real colvector e, real scalar h)
{
    return(mean(normalden(e:/h))/h)
}

// Modal EM of Li, Ray and Lindsay (2007), Remark 3(i), followed by Newton
// steps that are accepted only if they raise the objective.
// Z is already standardised; convergence is judged on fitted values / h.
real colvector _mardl_mem(real colvector y, real matrix Z, real scalar h,
    real colvector bstart, real scalar tol, real scalar maxit,
    real scalar iter, real scalar conv)
{
    real colvector b, bn, e, w, g
    real matrix H, A
    real scalar d, q0, q1, s

    b = bstart
    conv = 0
    iter = 0
    while (iter < maxit) {
        iter = iter + 1
        e = y - Z*b
        w = exp(-0.5*(e:/h):^2)
        A = invsym(quadcross(Z, w, Z))
        bn = A*quadcross(Z, w, y)
        if (hasmissing(bn)) return(b)
        d = max(abs(Z*(bn - b)))/h
        b = bn
        if (d < tol) {
            conv = 1
            break
        }
    }
    // Newton polish
    e = y - Z*b
    q0 = _mardl_obj(e, h)
    for (s=1; s<=10; s=s+1) {
        w = exp(-0.5*(e:/h):^2)
        g = quadcross(Z, w:*e)/h^2
        H = -quadcross(Z, w:*((e:/h):^2 :- 1), Z)/h^2
        A = cholinv(H)
        if (hasmissing(A)) break
        bn = b + A*g
        d = max(abs(Z*(bn - b)))/h
        e = y - Z*bn
        q1 = _mardl_obj(e, h)
        if (q1 < q0 - 1e-14*abs(q0)) break
        b = bn
        q0 = q1
        if (d < 1e-13) break
    }
    return(b)
}

real scalar _mardl_median(real colvector x)
{
    real colvector s
    real scalar n, m
    s = sort(x, 1)
    n = rows(s)
    m = floor(n/2)
    if (mod(n,2)==1) return(s[m+1])
    return((s[m] + s[m+1])/2)
}

// percentile with Stata's default definition (as summarize, detail)
real scalar _mardl_pct(real colvector x, real scalar pr)
{
    real colvector s
    real scalar n, r, f
    s = sort(x, 1)
    n = rows(s)
    r = n*pr
    f = floor(r)
    if (abs(r - round(r)) < 1e-10) {
        f = round(r)
        if (f < 1) return(s[1])
        if (f >= n) return(s[n])
        return((s[f] + s[f+1])/2)
    }
    return(s[f+1])
}

// ---------------------------------------------------------------------------
// one fit: y (n x 1), W = (dx lags grouped by regressor, then exog),
// X (n x k), YL (n x p), q (1 x k)
// hfix>0 fixes the bandwidth, otherwise h = hc * n^(-1/7) * MAD
// ---------------------------------------------------------------------------
struct _mardl_res scalar _mardl_fit(real colvector y, real matrix W,
    real matrix X, real matrix YL, real rowvector q, real scalar hfix,
    real scalar hc, real scalar tol, real scalar maxit, real scalar unc,
    real scalar starts)
{
    struct _mardl_res scalar r
    real matrix Z, Zs, Wh, WWi, Bx, Xt, Kr, Ck, Kh, Xi, V0, S, C, G, GL, R1, A, HKi, se0
    real colvector b, bb, e, t, best
    real rowvector m, sd, ax, ak
    real scalar n, p, k, K1, nz, j, i, it, cv, qb, q1, s2, v2, cf, pos, row, g0, kq, nb, off

    n  = rows(y)
    p  = cols(YL)
    k  = cols(X)
    K1 = cols(W)
    r.n = n
    r.p = p
    r.k = k
    r.K1 = K1
    r.rc = 0

    // z_t = (1, wbar', exog', x', ylags')'  eq. (7)
    Z  = (J(n,1,1), W, X, YL)
    nz = cols(Z)
    if (n <= nz + 5) {
        r.rc = 2001
        return(r)
    }
    m  = mean(Z)
    sd = sqrt(diagonal(quadvariance(Z)))'
    m[1]  = 0
    sd[1] = 1
    if (min(sd) <= 0) {
        r.rc = 459
        return(r)
    }
    Zs = (Z :- m):/sd

    // preliminary least squares, MAD, bandwidth  Remark 3(ii)
    A = invsym(quadcross(Zs, Zs))
    if (diag0cnt(A) > 0) {
        r.rc = 459
        return(r)
    }
    b = A*quadcross(Zs, y)
    e = y - Zs*b
    r.mad = _mardl_median(abs(e :- _mardl_median(e)))
    if (hfix > 0) r.h = hfix
    else r.h = hc*n^(-1/7)*r.mad
    if (r.h <= 0 | r.h >= .) {
        r.rc = 498
        return(r)
    }
    r.b0 = b

    // MEM from least squares, then optional perturbed restarts
    best = _mardl_mem(y, Zs, r.h, b, tol, maxit, it, cv)
    qb = _mardl_obj(y - Zs*best, r.h)
    r.iter = it
    r.conv = cv
    if (starts > 0) {
        s2  = quadcross(e, e)/(n - nz)
        se0 = cholesky(s2*A)
        for (j=1; j<=starts; j=j+1) {
            bb = _mardl_mem(y, Zs, r.h, b + 3*se0*rnormal(nz,1,0,1), tol, maxit, it, cv)
            q1 = _mardl_obj(y - Zs*bb, r.h)
            if (q1 > qb*(1 + 1e-10)) {
                best = bb
                qb = q1
                r.iter = it
                r.conv = cv
            }
        }
    }
    r.Q = qb
    r.u = y - Zs*best

    // back to the original scale
    b = best:/sd'
    b[1] = best[1] - sum(best:*(m:/sd)')
    r.alpha = b
    b = r.b0:/sd'
    b[1] = r.b0[1] - sum(r.b0:*(m:/sd)')
    r.b0 = b
    b = r.alpha

    r.delta = b[|2 \ 1+K1|]
    r.gamma = b[|2+K1 \ 1+K1+k|]
    r.phi   = b[|2+K1+k \ nz|]
    r.sphi  = sum(r.phi)
    r.beta  = r.gamma/(1 - r.sphi)                             // eq. (5)

    // pilot bandwidth and omega_n, p. 18
    s2 = sqrt(quadvariance(r.u))
    v2 = (_mardl_pct(r.u,0.75) - _mardl_pct(r.u,0.25))/1.349
    r.ht = 1.06*n^(-1/9)*min((s2, v2))
    t = r.u:/r.ht
    r.f0 = mean(normalden(t))/r.ht
    r.f2 = mean((t:^2 :- 1):*normalden(t))/r.ht^3
    v2 = 1/(4*sqrt(pi()))
    r.omega = v2*r.f0/r.f2^2

    // projections on what_t = (1, wbar')'
    Wh  = (J(n,1,1), W)
    WWi = invsym(quadcross(Wh, Wh))
    Bx  = WWi*quadcross(Wh, X)
    Xt  = X - Wh*Bx                                            // xtilde, eq. (18)
    Kr  = YL - (X*r.beta)*J(1,p,1)
    Ck  = WWi*quadcross(Wh, Kr)
    Kh  = Kr - Wh*Ck                                           // khat, p. 19
    ax  = Bx[1,.]
    ak  = Ck[1,.]
    Xi  = Ck[|2,1 \ 1+K1,p|]                                   // Xi_n, p. 22
    r.XXi = invsym(quadcross(Xt, Xt))
    HKi   = invsym(quadcross(Kh, Kh))
    r.Pi  = r.omega*n*HKi                                      // Pi_n
    cf    = r.omega/r.h^3

    // covariance of the orthogonal block vector (nu, upsilon, phi, kappa)
    V0 = J(1+K1+p+k, 1+K1+p+k, 0)
    A  = WWi
    if (unc) {
        A[|1,2 \ 1,1+K1|]     = J(1,K1,0)
        A[|2,1 \ 1+K1,1|]     = J(K1,1,0)
        A[|2,2 \ 1+K1,1+K1|]  = invsym(quadcross(W, W))
    }
    V0[|1,1 \ 1+K1,1+K1|] = A
    V0[|2+K1,2+K1 \ 1+K1+p,1+K1+p|] = HKi
    V0[|2+K1+p,2+K1+p \ 1+K1+p+k,1+K1+p+k|] = r.XXi
    V0 = cf*V0

    // S maps gamma into the rows of dx_t; C = Xi + S beta i_p'
    kq = sum(q)
    S  = J(K1, k, 0)
    pos = 1
    for (j=1; j<=k; j=j+1) {
        S[pos,j] = 1
        pos = pos + q[j]
    }
    C = Xi + S*r.beta*J(1,p,1)

    // error-correction form: zeta, beta, varphi, psi, exog, constant
    nb = 1 + k + (p-1) + K1 + 1
    G  = J(nb, 1+K1+p+k, 0)
    r.bec = J(nb, 1, 0)
    r.bec[1] = r.sphi - 1
    G[|1,2+K1 \ 1,1+K1+p|] = J(1,p,1)
    r.bec[|2 \ 1+k|] = r.beta
    G[|2,2+K1+p \ 1+k,1+K1+p+k|] = I(k)/(1 - r.sphi)           // Theorem 3
    if (p > 1) {
        R1 = J(p-1, p, 0)
        for (i=1; i<=p-1; i=i+1) {
            for (j=i+1; j<=p; j=j+1) {
                R1[i,j] = 1
            }
        }
        r.bec[|2+k \ k+p|] = -R1*r.phi                         // eq. (6)
        G[|2+k,2+K1 \ k+p,1+K1+p|] = -R1                       // Theorem 4
    }
    r.bec[|k+p+1 \ k+p+K1|] = r.delta + S*r.gamma              // psi, eq. (6)
    G[|k+p+1,2 \ k+p+K1,1+K1|] = I(K1)
    G[|k+p+1,2+K1 \ k+p+K1,1+K1+p|] = -C                       // Theorem 5(ii)
    r.bec[nb] = b[1]
    G[nb,1] = 1
    G[|nb,2+K1 \ nb,1+K1+p|] = -ak
    G[|nb,2+K1+p \ nb,1+K1+p+k|] = -ax
    r.Vec = G*V0*G'
    r.Vec = (r.Vec + r.Vec')/2

    // level form (1): phi, theta_0..theta_q by regressor, exog, constant
    g0 = K1 - kq
    nb = p + kq + k + g0 + 1
    GL = J(nb, 1+K1+p+k, 0)
    r.blev = J(nb, 1, 0)
    r.blev[|1 \ p|] = r.phi
    GL[|1,2+K1 \ p,1+K1+p|] = I(p)
    row = p
    off = 0
    for (j=1; j<=k; j=j+1) {
        // theta_0 = psi_0
        r.blev[row+1] = r.delta[off+1] + r.gamma[j]
        GL[row+1,1+off+1] = 1
        GL[|row+1,2+K1 \ row+1,1+K1+p|] = -C[off+1,.]
        // theta_i = delta_i - delta_{i-1}, with delta_q = 0
        for (i=1; i<=q[j]; i=i+1) {
            if (i < q[j]) {
                r.blev[row+1+i] = r.delta[off+i+1] - r.delta[off+i]
                GL[row+1+i,1+off+i+1] = 1
                GL[row+1+i,1+off+i] = -1
                GL[|row+1+i,2+K1 \ row+1+i,1+K1+p|] = Xi[off+i,.] - Xi[off+i+1,.]
            }
            else {
                r.blev[row+1+i] = -r.delta[off+i]
                GL[row+1+i,1+off+i] = -1
                GL[|row+1+i,2+K1 \ row+1+i,1+K1+p|] = Xi[off+i,.]
            }
        }
        row = row + q[j] + 1
        off = off + q[j]
    }
    if (g0 > 0) {
        r.blev[|row+1 \ row+g0|] = r.delta[|kq+1 \ K1|]
        GL[|row+1,1+kq+1 \ row+g0,1+K1|] = I(g0)
        GL[|row+1,2+K1 \ row+g0,1+K1+p|] = -Xi[|kq+1,1 \ K1,p|]
    }
    r.blev[nb] = b[1]
    GL[nb,1] = 1
    GL[|nb,2+K1 \ nb,1+K1+p|] = -ak
    GL[|nb,2+K1+p \ nb,1+K1+p+k|] = -ax
    r.Vlev = GL*V0*GL'
    r.Vlev = (r.Vlev + r.Vlev')/2
    return(r)
}

void _mardl_err(real scalar rc)
{
    if (rc == 2001) errprintf("insufficient observations for the requested lags\n")
    if (rc == 459)  errprintf("regressors are collinear or constant in the estimation sample\n")
    if (rc == 498)  errprintf("bandwidth is zero: the least-squares residuals have MAD = 0\n")
    exit(rc)
}

void _mardl_main(string scalar yv, string scalar wv, string scalar xv,
    string scalar lv, string scalar tv, real rowvector q, real scalar h,
    real scalar hc, real scalar tol, real scalar maxit, real scalar unc,
    real scalar starts, string scalar nb, string scalar nV, string scalar nbl,
    string scalar nVl, string scalar nphi, string scalar nPi,
    string scalar ngam, string scalar nbet, string scalar nXX, string scalar nst)
{
    struct _mardl_res scalar r
    real colvector a, u
    r = _mardl_fit(st_data(.,yv,tv), st_data(.,tokens(wv),tv), st_data(.,tokens(xv),tv),
        st_data(.,tokens(lv),tv), q, h, hc, tol, maxit, unc, starts)
    if (r.rc) _mardl_err(r.rc)
    st_matrix(nb,   r.bec')
    st_matrix(nV,   r.Vec)
    st_matrix(nbl,  r.blev')
    st_matrix(nVl,  r.Vlev)
    st_matrix(nphi, r.phi')
    st_matrix(nPi,  r.Pi)
    st_matrix(ngam, r.gamma')
    st_matrix(nbet, r.beta')
    st_matrix(nXX,  r.XXi)
    u = r.u
    a = abs(u)
    st_matrix(nst, (r.n, r.h, r.ht, r.mad, r.f0, r.f2, r.omega, r.iter, r.conv, r.Q,
        sqrt(mean(u:^2)), mean(a), _mardl_median(a), mean(u), _mardl_median(u)))
}

// summary row of a fit: zeta, beta(k), sum varphi, sum psi(k) and their s.e.
real rowvector _mardl_sum(struct _mardl_res scalar r, real rowvector q)
{
    real matrix L
    real rowvector e, s
    real scalar j, pos, k, p
    k = r.k
    p = r.p
    L = J(2+2*k, rows(r.bec), 0)
    L[|1,1 \ 1+k,1+k|] = I(1+k)
    if (p > 1) L[|2+k,2+k \ 2+k,k+p|] = J(1,p-1,1)
    pos = k + p
    for (j=1; j<=k; j=j+1) {
        L[|2+k+j,pos+1 \ 2+k+j,pos+q[j]|] = J(1,q[j],1)
        pos = pos + q[j]
    }
    e = (L*r.bec)'
    s = sqrt(diagonal(L*r.Vec*L'))'
    return((e, s))
}

void _mardl_roll(string scalar yv, string scalar wv, string scalar xv,
    string scalar lv, string scalar tv, real rowvector q, real scalar h,
    real scalar hc, real scalar tol, real scalar maxit, real scalar unc,
    real scalar starts, real scalar win, real scalar step, string scalar out)
{
    struct _mardl_res scalar r
    real matrix W, X, L, R
    real colvector y
    real scalar n, s, e, c, nw, k
    y = st_data(.,yv,tv)
    W = st_data(.,tokens(wv),tv)
    X = st_data(.,tokens(xv),tv)
    L = st_data(.,tokens(lv),tv)
    n = rows(y)
    k = cols(X)
    nw = floor((n - win)/step) + 1
    R = J(nw, 4+2*(2+2*k), .)
    c = 0
    for (s=1; s+win-1<=n; s=s+step) {
        c = c + 1
        e = s + win - 1
        r = _mardl_fit(y[|s \ e|], W[|s,1 \ e,cols(W)|], X[|s,1 \ e,k|],
            L[|s,1 \ e,cols(L)|], q, h, hc, tol, maxit, unc, starts)
        R[c,1] = c
        R[c,2] = s
        R[c,3] = e
        if (r.rc == 0) {
            R[c,4] = r.h
            R[|c,5 \ c,cols(R)|] = _mardl_sum(r, q)
        }
    }
    st_matrix(out, R)
}

void _mardl_mult(string scalar yv, string scalar wv, string scalar xv,
    string scalar lv, string scalar tv, real rowvector q, real rowvector m,
    real scalar tol, real scalar maxit, real scalar unc, real scalar starts,
    string scalar out)
{
    struct _mardl_res scalar r
    real matrix W, X, L, R
    real colvector y
    real scalar j, k
    y = st_data(.,yv,tv)
    W = st_data(.,tokens(wv),tv)
    X = st_data(.,tokens(xv),tv)
    L = st_data(.,tokens(lv),tv)
    k = cols(X)
    R = J(cols(m), 4+2*(2+2*k), .)
    for (j=1; j<=cols(m); j=j+1) {
        r = _mardl_fit(y, W, X, L, q, 0, m[j], tol, maxit, unc, starts)
        R[j,1] = m[j]
        if (r.rc == 0) {
            R[j,2] = r.h
            R[j,3] = _mardl_median(abs(r.u))
            R[j,4] = r.conv
            R[|j,5 \ j,cols(R)|] = _mardl_sum(r, q)
        }
    }
    st_matrix(out, R)
}
end
