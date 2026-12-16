*! xtvol.mata 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Mata engine for the xtvol suite of panel volatility estimators
version 15
mata:
mata set matastrict off

/* ===================================================================== */
/*  Structures                                                           */
/* ===================================================================== */

struct xv_spec {
    real scalar   model, p, q, dist, inmean, vfe, mcons, kx, kz
    real scalar   T, N, nobs, stform, stuser, cfix, deltafix
    real scalar   spA, spG, figK, mJ, mK, twobeta, simT0, simmode
    real scalar   maxiter, trace, cons0, mg, minobs
    string scalar tech
    string rowvector xn, zn, mn
    real matrix   Y, X, Z, A, W, ST, MV, LX, D, D2
    real colvector hb, lxbar, b0, ids, stq
    real rowvector ymu
}

struct xv_par {
    real colvector b, d, a, bg, theta
    real rowvector w
    real scalar    cons, lam, gam, delta, psi, gF, bF, kap, c, phi, fd
    real scalar    w1, w2, xi, fphi, tau1, tau2, lnsu, rA, rG, df
}

/* ===================================================================== */
/*  Small helpers                                                        */
/* ===================================================================== */

real matrix xv_blk(real matrix X, real scalar k, real scalar N)
{
    return(X[|(1), ((k-1)*N+1) \ (rows(X)), (k*N)|])
}

real rowvector xv_upd(real rowvector nw, real rowvector old, real rowvector act)
{
    return(act:*editmissing(nw, 0) + (1:-act):*old)
}

real scalar xv_quant(real colvector x, real scalar q)
{
    real colvector s
    real scalar n, k
    s = sort(select(x, x:<.), 1)
    n = rows(s)
    if (n==0) return(.)
    k = max((1, min((n, ceil(q*n)))))
    return(s[k])
}

real colvector xv_figlam(real scalar phi, real scalar d, real scalar beta, real scalar K)
{
    real colvector pk, ck, ps
    real scalar k
    pk = J(K+1, 1, 0); pk[1] = 1
    for (k=1; k<=K; k++) pk[k+1] = pk[k]*(k-1-d)/k
    ck = pk
    for (k=1; k<=K; k++) ck[k+1] = pk[k+1] - phi*pk[k]
    ps = J(K+1, 1, 0); ps[1] = 1
    for (k=1; k<=K; k++) ps[k+1] = ck[k+1] + beta*ps[k]
    return(-ps[|(2) \ (K+1)|])
}

real scalar xv_kappa(real scalar gam, real scalar delta)
{
    /* E(|z| - gam z)^delta for z ~ N(0,1)  (Ding, Granger and Engle 1993) */
    return(((1+gam)^delta + (1-gam)^delta) * 2^((delta-1)/2) *
           exp(lngamma((delta+1)/2)) / sqrt(2*pi()))
}

void xv_put(struct xv_spec scalar S)
{
    pointer() scalar p
    p = findexternal("xv__S")
    if (p==NULL) p = crexternal("xv__S")
    *p = S
}

struct xv_spec scalar xv_get()
{
    pointer() scalar p
    p = findexternal("xv__S")
    if (p==NULL) _error(3499, "xtvol: model specification not found")
    return(*p)
}

/* ===================================================================== */
/*  Parameter unpacking                                                  */
/* ===================================================================== */

struct xv_par scalar xv_unpack(struct xv_spec scalar S, real rowvector p)
{
    struct xv_par scalar P
    real scalar pos

    pos = 1
    P.b = J(0, 1, .)
    if (S.kx>0) {
        P.b = (p[|(pos) \ (pos+S.kx-1)|])'
        pos = pos + S.kx
    }
    P.cons = 0
    if (S.mcons) {
        P.cons = p[pos]
        pos = pos + 1
    }
    P.lam = 0
    if (S.inmean) {
        P.lam = p[pos]
        pos = pos + 1
    }
    P.d = J(0, 1, .)
    if (S.kz>0) {
        P.d = (p[|(pos) \ (pos+S.kz-1)|])'
        pos = pos + S.kz
    }
    if (S.vfe) {
        P.w = p[|(pos) \ (pos+S.N-1)|]
        pos = pos + S.N
    }
    else {
        P.w = J(1, S.N, p[pos])
        pos = pos + 1
    }

    P.gam = 0; P.delta = 2; P.psi = 0; P.gF = 0; P.bF = 0; P.kap = 1
    P.c = S.cfix; P.phi = 0; P.fd = 0; P.w1 = 1; P.w2 = 1
    P.xi = 0; P.fphi = 0; P.tau1 = 0; P.tau2 = 0; P.lnsu = 0
    P.rA = 0; P.rG = 0; P.df = .
    P.a = J(0, 1, .); P.bg = J(0, 1, .); P.theta = J(0, 1, .)

    if (S.model==1 | S.model==2) {
        P.a = (p[|(pos) \ (pos+S.p-1)|])'; pos = pos + S.p
        if (S.model==2) {
            P.gam = p[pos]
            pos = pos + 1
        }
        P.bg = (p[|(pos) \ (pos+S.q-1)|])'; pos = pos + S.q
    }
    else if (S.model==3 | S.model==4) {
        P.a = p[pos]; P.gam = p[pos+1]; P.bg = p[pos+2]; pos = pos + 3
        if (S.model==4) {
            if (S.deltafix<.) P.delta = S.deltafix
            else {
                P.delta = p[pos]
                pos = pos + 1
            }
        }
    }
    else if (S.model==5) {
        P.a = p[pos]; P.bg = p[pos+1]; P.psi = p[pos+2]
        P.gF = p[pos+3]; P.bF = p[pos+4]; pos = pos + 5
        if (S.stform<3) {
            P.kap = p[pos]
            P.c = p[pos+1]
            pos = pos + 2
        }
    }
    else if (S.model==6) {
        P.phi = p[pos]; P.fd = p[pos+1]; P.bg = p[pos+2]; pos = pos + 3
    }
    else if (S.model==7) {
        P.a = p[pos]; P.bg = p[pos+1]; pos = pos + 2
        P.theta = (p[|(pos) \ (pos+S.mJ-1)|])'; pos = pos + S.mJ
        P.w2 = p[pos]; pos = pos + 1
        if (S.twobeta) {
            P.w1 = p[pos]
            pos = pos + 1
        }
    }
    else if (S.model==8) {
        P.bg = p[pos]; P.gam = p[pos+1]; pos = pos + 2
        P.xi = p[pos]; P.fphi = p[pos+1]; P.tau1 = p[pos+2]
        P.tau2 = p[pos+3]; P.lnsu = p[pos+4]; pos = pos + 5
    }
    if (S.spA) {
        P.rA = p[pos]
        pos = pos + 1
    }
    if (S.spG) {
        P.rG = p[pos]
        pos = pos + 1
    }
    if (S.dist==2) {
        P.df = p[pos]
        pos = pos + 1
    }
    return(P)
}

/* ===================================================================== */
/*  The filter: conditional variances, residuals, log-likelihood         */
/*  model: 1 garch 2 gjr 3 egarch 4 aparch 5 st/threshold 6 figarch      */
/*         7 garch-midas 8 realized garch                                */
/*  Returns 1 on success, 0 if parameters are inadmissible.              */
/* ===================================================================== */

real scalar xv_filter(struct xv_spec scalar S, real rowvector p,
                      real matrix E, real matrix H, real matrix L)
{
    struct xv_par scalar P
    real scalar T, N, t, k, j, m, K, Ez, cdf, sim
    real rowvector act, na, hb, ht, et, zt, e2, lt, F, s, tau, gt, lnht
    real rowvector mt, ux, lxt, h1, e21, en1, z1, az1, lnh1, sd1, ap1, g1, lx1
    real matrix M, Om, EL, HL, E2M
    real colvector lam, tail, xk, phiw

    P = xv_unpack(S, p)
    T = S.T; N = S.N

    if (S.dist==2) {
        if (P.df<=2.05 | P.df>=.) return(0)
    }
    if (S.model==4) {
        if (P.delta<=0.05 | abs(P.gam)>=1) return(0)
    }
    if (S.model==5 & S.stform<3) {
        if (P.kap<=0 | P.kap>100) return(0)
    }
    if (S.model==6) {
        if (P.fd<=0 | P.fd>=1 | P.bg>=1) return(0)
    }
    if (S.model==7) {
        if (P.a<0 | P.bg<0 | P.a+P.bg>=1 | P.w1<=0 | P.w2<=0) return(0)
    }

    M = J(T, N, P.cons)
    for (k=1; k<=S.kx; k++) M = M + P.b[k]*xv_blk(S.X, k, N)
    Om = J(T, 1, P.w)
    for (k=1; k<=S.kz; k++) Om = Om + P.d[k]*xv_blk(S.Z, k, N)
    if (S.model==7) {
        K = S.mK
        xk = (1::K)/(K+1)
        phiw = (xk:^(P.w1-1)):*((1:-xk):^(P.w2-1))
        phiw = phiw/sum(phiw)
        for (j=1; j<=S.mJ; j++) {
            for (k=1; k<=K; k++) {
                Om = Om + P.theta[j]*phiw[k]*xv_blk(S.MV, (j-1)*K+k, N)
            }
        }
    }

    if (S.dist==2) {
        cdf = lngamma((P.df+1)/2) - lngamma(P.df/2) - 0.5*ln(pi()*(P.df-2))
        Ez  = sqrt(P.df-2)*exp(lngamma((P.df-1)/2) - lngamma(P.df/2))/sqrt(pi())
    }
    else {
        cdf = -0.5*ln(2*pi())
        Ez  = sqrt(2/pi())
    }

    hb   = S.hb'
    h1   = hb;  e21 = hb;  en1 = hb/2
    z1   = J(1, N, 0); az1 = J(1, N, Ez)
    lnh1 = ln(hb); sd1 = hb:^(P.delta/2); ap1 = sd1
    g1   = J(1, N, 1); lx1 = S.lxbar'
    if (S.model==1 | S.model==2) {
        EL = J(S.p, 1, hb)
        HL = J(S.q, 1, hb)
    }
    if (S.model==6) {
        K    = S.figK
        lam  = xv_figlam(P.phi, P.fd, P.bg, K)
        tail = runningsum(lam[K::1])
        tail = tail[K::1]
        E2M  = J(T, N, 0)
    }

    E = J(T, N, 0); H = J(T, N, .); L = J(T, N, 0)

    for (t=1; t<=T; t++) {
        act = S.A[t,.]
        na  = 1:-act
        sim = 0
        if (S.simT0<.) sim = (t>S.simT0)

        /* ---------------- conditional variance ---------------- */
        if (S.model==1 | S.model==2) {
            ht = exp(Om[t,.]) + P.a'*EL + P.bg'*HL
            if (S.model==2) ht = ht + P.gam*en1
            if (S.spA) ht = ht + P.rA*(EL[1,.]*S.W')
            if (S.spG) ht = ht + P.rG*(HL[1,.]*S.W')
        }
        else if (S.model==3) {
            lnht = Om[t,.] + P.a*(az1:-Ez) + P.gam*z1 + P.bg*lnh1
            ht   = exp(lnht)
        }
        else if (S.model==4) {
            ht = (exp(Om[t,.]) + P.a*ap1 + P.bg*sd1):^(2/P.delta)
        }
        else if (S.model==5) {
            if (S.stuser) s = S.ST[t,.]
            else s = z1
            if (S.stform==1)      F = 1:/(1:+exp(-P.kap*(s:-P.c)))
            else if (S.stform==2) F = 1:-exp(-P.kap*((s:-P.c):^2))
            else                  F = (s:<=P.c)
            ht = exp(Om[t,.] + P.psi*F) + (P.a:+P.gF*F):*e21 + (P.bg:+P.bF*F):*h1
        }
        else if (S.model==6) {
            m  = min((t-1, K))
            ht = exp(Om[t,.])/(1-P.bg)
            if (m>=1) ht = ht + (lam[|(1) \ (m)|])'*E2M[((t-1)::(t-m)), .]
            if (t<=K) ht = ht + tail[t]*hb
        }
        else if (S.model==7) {
            tau = exp(Om[t,.])
            gt  = ((1-P.a-P.bg) :+ P.a*(e21:/tau)) + P.bg*g1
            ht  = tau:*gt
        }
        else if (S.model==8) {
            lnht = Om[t,.] + P.bg*lnh1 + P.gam*lx1
            ht   = exp(lnht)
        }

        if (sum(((ht:<=0) :| (ht:>=.)):*act)>0) return(0)

        /* ---------------- mean, residual, density ------------- */
        mt = M[t,.]
        if (S.inmean==1)      mt = mt + P.lam*ht
        else if (S.inmean==2) mt = mt + P.lam*sqrt(ht)
        else if (S.inmean==3) mt = mt + P.lam*ln(ht)

        if (sim & S.simmode==1) et = sqrt(ht):*S.D[t,.]
        else if (sim)           et = J(1, N, 0)
        else                    et = S.Y[t,.] - mt
        zt = et:/sqrt(ht)
        e2 = et:^2
        if (sim & S.simmode==2) e2 = ht

        if (S.dist==2) lt = cdf :- 0.5*ln(ht) :- ((P.df+1)/2)*ln(1 :+ e2:/(ht*(P.df-2)))
        else           lt = cdf :- 0.5*ln(ht) :- 0.5*e2:/ht

        if (S.model==8) {
            if (sim & S.simmode==1) {
                lxt = (((P.xi :+ P.fphi*ln(ht)) + P.tau1*zt) + P.tau2*(zt:^2:-1)) + exp(P.lnsu)*S.D2[t,.]
            }
            else if (sim) lxt = P.xi :+ P.fphi*ln(ht)
            else lxt = S.LX[t,.]
            if (sim) S.LX[t,.] = lxt
            ux = (((lxt :- P.xi) - P.fphi*ln(ht)) - P.tau1*zt) - P.tau2*(zt:^2:-1)
            lt = lt :- 0.5*ln(2*pi()) :- P.lnsu :- 0.5*(ux:^2)/exp(2*P.lnsu)
        }

        E[t,.] = et
        H[t,.] = ht
        L[t,.] = editmissing(lt, 0):*act
        if (hasmissing(select(lt, act))) return(0)

        /* ---------------- update states (active units only) --- */
        if (S.model==1 | S.model==2) {
            if (S.p>1) {
                EL = (xv_upd(e2, EL[1,.], act) \
                     (J(S.p-1,1,act):*EL[|(1), (1) \ (S.p-1), (N)|] + J(S.p-1,1,na):*EL[|(2), (1) \ (S.p), (N)|]))
            }
            else EL = xv_upd(e2, EL, act)
            if (S.q>1) {
                HL = (xv_upd(ht, HL[1,.], act) \
                     (J(S.q-1,1,act):*HL[|(1), (1) \ (S.q-1), (N)|] + J(S.q-1,1,na):*HL[|(2), (1) \ (S.q), (N)|]))
            }
            else HL = xv_upd(ht, HL, act)
            if (sim & S.simmode==2) en1 = xv_upd(ht/2, en1, act)
            else en1 = xv_upd(e2:*(et:<0), en1, act)
        }
        else if (S.model==3) {
            lnh1 = xv_upd(lnht, lnh1, act)
            if (sim & S.simmode==2) {
                az1 = xv_upd(J(1,N,Ez), az1, act)
                z1  = xv_upd(J(1,N,0), z1, act)
            }
            else {
                az1 = xv_upd(abs(zt), az1, act)
                z1  = xv_upd(zt, z1, act)
            }
        }
        else if (S.model==4) {
            sd1 = xv_upd(ht:^(P.delta/2), sd1, act)
            if (sim & S.simmode==2) ap1 = xv_upd(xv_kappa(P.gam, P.delta)*ht:^(P.delta/2), ap1, act)
            else ap1 = xv_upd((abs(et) - P.gam*et):^P.delta, ap1, act)
        }
        else if (S.model==5) {
            h1  = xv_upd(ht, h1, act)
            e21 = xv_upd(e2, e21, act)
            z1  = xv_upd(zt, z1, act)
        }
        else if (S.model==6) {
            E2M[t,.] = act:*editmissing(e2, 0) + na:*hb
        }
        else if (S.model==7) {
            g1  = xv_upd(gt, g1, act)
            e21 = xv_upd(e2, e21, act)
        }
        else if (S.model==8) {
            lnh1 = xv_upd(lnht, lnh1, act)
            lx1  = xv_upd(lxt, lx1, act)
        }
    }
    return(1)
}

/* ===================================================================== */
/*  Evaluator for optimize() (gf0: one contribution per observation)     */
/* ===================================================================== */

void xv_eval(real scalar todo, real rowvector p, struct xv_spec scalar S,
             real colvector lnf, real matrix g, real matrix Hs)
{
    real matrix E, Hm, L
    if (xv_filter(S, p, E, Hm, L)==0) {
        lnf = J(S.nobs, 1, .)
        return
    }
    lnf = select(vec(L), vec(S.A))
    if (hasmissing(lnf)) lnf = J(S.nobs, 1, .)
}

/* observation-level contributions (used for numerical scores) */
real colvector xv_contrib(struct xv_spec scalar S, real rowvector p)
{
    real matrix E, Hm, L
    if (xv_filter(S, p, E, Hm, L)==0) return(J(S.nobs, 1, .))
    return(select(vec(L), vec(S.A)))
}

/* ===================================================================== */
/*  Data construction from Stata                                         */
/* ===================================================================== */

real matrix xv_tomat(real colvector v, real colvector idx, real scalar T, real scalar N)
{
    real colvector m
    m = J(T*N, 1, 0)
    m[idx] = v
    return(colshape(m, T)')
}

real matrix xv_readblk(string scalar vars, string scalar touse, real colvector idx,
                       real scalar T, real scalar N)
{
    string rowvector v
    real matrix out, D
    real scalar k
    v = tokens(vars)
    if (cols(v)==0) return(J(T, 0, .))
    D = st_data(., v, touse)
    out = J(T, 0, .)
    for (k=1; k<=cols(v); k++) out = out, xv_tomat(D[.,k], idx, T, N)
    return(out)
}

real matrix xv_demean(real matrix M, real matrix A, real scalar N)
{
    real scalar nb, b, i, c
    real matrix out
    out = M
    if (cols(M)==0) return(out)
    nb = cols(M)/N
    for (b=1; b<=nb; b++) {
        for (i=1; i<=N; i++) {
            c = (b-1)*N + i
            out[.,c] = A[.,i]:*(M[.,c] :- sum(A[.,i]:*M[.,c])/sum(A[.,i]))
        }
    }
    return(out)
}

real matrix xv_cols(real matrix M, real scalar i, real scalar N, real scalar nb)
{
    real matrix out
    real scalar b
    out = J(rows(M), 0, .)
    for (b=1; b<=nb; b++) out = out, M[., (b-1)*N + i]
    return(out)
}

real matrix xv_stack(real matrix M, real matrix A, real scalar N, real scalar nb)
{
    /* stack active observations of nb blocks into an (nobs x nb) matrix */
    real matrix out
    real colvector a
    real scalar b
    a = vec(A)
    out = J(sum(a), 0, .)
    for (b=1; b<=nb; b++) out = out, select(vec(xv_blk(M, b, N)), a)
    return(out)
}

void xv_build()
{
    struct xv_spec scalar S
    string scalar touse, wname
    real colvector iv, tv, idx, y, r, a, ui, z0, sv, ra, idv
    real matrix Xs, XX, rr, Wm
    real scalar n, i, k, sd, mu, nq, trim

    touse = st_local("xv_touse")
    iv  = st_data(., st_local("xv_i"), touse)
    tv  = st_data(., st_local("xv_t"), touse)
    idv = st_data(., st_local("xv_idvar"), touse)
    n   = rows(iv)
    S.N = max(iv); S.T = max(tv); S.nobs = n
    idx = (iv:-1)*S.T + tv
    if (rows(uniqrows(idx)) < n) _error(451, "repeated time values within panel")

    S.ids = J(S.N, 1, .)
    S.ids[iv, 1] = idv   /* matrix subscript: also valid when N = 1 */

    S.model    = strtoreal(st_local("xv_model"))
    S.p        = strtoreal(st_local("xv_p"))
    S.q        = strtoreal(st_local("xv_q"))
    S.dist     = strtoreal(st_local("xv_dist"))
    S.inmean   = strtoreal(st_local("xv_inmean"))
    S.vfe      = strtoreal(st_local("xv_vfe"))
    S.mcons    = 1 - strtoreal(st_local("xv_fe"))
    S.stform   = strtoreal(st_local("xv_stform"))
    S.cfix     = strtoreal(st_local("xv_cfix"))
    S.deltafix = strtoreal(st_local("xv_delta"))
    S.spA      = strtoreal(st_local("xv_spA"))
    S.spG      = strtoreal(st_local("xv_spG"))
    S.figK     = strtoreal(st_local("xv_figK"))
    S.mJ       = strtoreal(st_local("xv_mJ"))
    S.mK       = strtoreal(st_local("xv_mK"))
    S.twobeta  = strtoreal(st_local("xv_twobeta"))
    S.maxiter  = strtoreal(st_local("xv_maxiter"))
    S.trace    = strtoreal(st_local("xv_trace"))
    S.mg       = strtoreal(st_local("xv_mg"))
    S.minobs   = strtoreal(st_local("xv_minobs"))
    S.tech     = st_local("xv_tech")
    S.xn       = tokens(st_local("xv_xnames"))
    S.zn       = tokens(st_local("xv_znames"))
    S.mn       = tokens(st_local("xv_mnames"))
    S.simT0    = .
    S.simmode  = 0
    S.stuser   = (st_local("xv_stvar")!="")

    S.A  = xv_tomat(J(n, 1, 1), idx, S.T, S.N)
    S.Y  = xv_tomat(st_data(., st_local("xv_y"), touse), idx, S.T, S.N)
    S.X  = xv_readblk(st_local("xv_x"), touse, idx, S.T, S.N)
    S.Z  = xv_readblk(st_local("xv_z"), touse, idx, S.T, S.N)
    S.kx = cols(S.X)/S.N
    S.kz = cols(S.Z)/S.N
    /* unit means of y (added back to fixed-effects return forecasts) */
    S.ymu = J(1, S.N, 0)
    if (S.mcons==0) S.ymu = colsum(S.A:*S.Y):/colsum(S.A)
    if (S.mcons==0) {
        S.Y = xv_demean(S.Y, S.A, S.N)
        S.X = xv_demean(S.X, S.A, S.N)
    }
    S.MV = xv_readblk(st_local("xv_mvars"), touse, idx, S.T, S.N)
    S.ST = J(S.T, S.N, 0)
    if (S.stuser) {
        sv = st_data(., st_local("xv_stvar"), touse)
        mu = mean(sv); sd = sqrt(variance(sv))
        if (sd<=0) _error(498, "transition variable has no variation")
        S.ST = xv_tomat((sv:-mu)/sd, idx, S.T, S.N)
    }
    S.LX = J(S.T, S.N, 0)
    S.lxbar = J(S.N, 1, 0)
    if (S.model==8) {
        r = st_data(., st_local("xv_rm"), touse)
        if (min(r)<=0) _error(498, "realized measure must be strictly positive")
        S.LX = xv_tomat(ln(r), idx, S.T, S.N)
        for (i=1; i<=S.N; i++) S.lxbar[i] = sum(S.A[.,i]:*S.LX[.,i])/sum(S.A[.,i])
    }
    S.W = J(0, 0, .)
    if (S.spA | S.spG) {
        wname = st_local("xv_W")
        Wm = st_matrix(wname)
        if (rows(Wm)!=S.N | cols(Wm)!=S.N) {
            _error(503, "spatial weights matrix must be N x N with N = number of panels")
        }
        if (st_local("xv_wnorm")=="1") Wm = Wm:/editvalue(rowsum(Wm), 0, 1)
        S.W = Wm
    }

    /* pooled OLS starting values and unit backcast variances */
    a  = vec(S.A)
    y  = select(vec(S.Y), a)
    Xs = xv_stack(S.X, S.A, S.N, S.kx)
    if (S.mcons) XX = Xs, J(n, 1, 1)
    else XX = Xs
    if (cols(XX)>0) {
        r = invsym(cross(XX, XX))*cross(XX, y)
        ra = y - XX*r
    }
    else {
        r = J(0, 1, .)
        ra = y
    }
    S.b0 = J(0, 1, .); S.cons0 = 0
    if (S.kx>0) S.b0 = r[|(1) \ (S.kx)|]
    if (S.mcons) S.cons0 = r[rows(r)]
    rr = J(S.T*S.N, 1, 0); rr[selectindex(a)] = ra
    rr = colshape(rr, S.T)'
    S.hb = J(S.N, 1, .)
    for (i=1; i<=S.N; i++) {
        S.hb[i] = sum(S.A[.,i]:*rr[.,i]:^2)/sum(S.A[.,i])
        if (S.hb[i]<=0 | S.hb[i]>=.) S.hb[i] = variance(ra)
    }

    /* candidate thresholds for the threshold GARCH grid */
    S.stq = J(0, 1, .)
    if (S.model==5 & S.stform==3) {
        nq   = strtoreal(st_local("xv_grid"))
        trim = strtoreal(st_local("xv_trim"))
        if (S.stuser) z0 = select(vec(S.ST), a)
        else {
            z0 = select(vec(rr:/sqrt(J(S.T, 1, S.hb'))), a)
        }
        for (k=0; k<nq; k++) S.stq = S.stq \ xv_quant(z0, trim + (1-2*trim)*k/max((nq-1, 1)))
        S.stq = uniqrows(S.stq)
    }
    S.D = J(0, 0, .); S.D2 = J(0, 0, .)

    /* FIGARCH: no interior gaps allowed */
    if (S.model==6) {
        for (i=1; i<=S.N; i++) {
            ui = selectindex(S.A[.,i])
            if (rows(ui)>0) {
                if (ui[rows(ui)] - ui[1] + 1 != rows(ui)) {
                    _error(459, "FIGARCH requires panels without interior gaps")
                }
            }
        }
        S.figK = min((S.figK, S.T))
    }
    xv_put(S)
}

/* ===================================================================== */
/*  Starting values and coefficient names                                */
/* ===================================================================== */

real rowvector xv_start(struct xv_spec scalar S)
{
    real rowvector p0, hb, wv, rest, th
    real colvector mv
    real scalar del, xi0, j, sdm

    hb = S.hb'
    p0 = J(1, 0, .)
    if (S.kx>0) p0 = p0, S.b0'
    if (S.mcons) p0 = p0, S.cons0
    if (S.inmean) p0 = p0, 0
    if (S.kz>0) p0 = p0, J(1, S.kz, 0)

    if (S.model==1) {
        wv = ln(.05*hb)
        rest = J(1, S.p, .05/S.p), J(1, S.q, .90/S.q)
    }
    else if (S.model==2) {
        wv = ln(.045*hb)
        rest = J(1, S.p, .03/S.p), .05, J(1, S.q, .90/S.q)
    }
    else if (S.model==3) {
        wv = .1*ln(hb)
        rest = (.1, -.05, .9)
    }
    else if (S.model==4) {
        del = (S.deltafix<. ? S.deltafix : 1.5)
        wv = ln(.05) :+ (del/2)*ln(hb)
        rest = (.05, .1, .9)
        if (S.deltafix>=.) rest = rest, del
    }
    else if (S.model==5) {
        wv = ln(.05*hb)
        rest = (.05, .88, 0, .05, 0)
        if (S.stform<3) rest = rest, (2, 0)
    }
    else if (S.model==6) {
        wv = ln(.05*hb)
        rest = (.2, .4, .5)
    }
    else if (S.model==7) {
        /* theta must start away from 0: at theta = 0 the weight parameter w2
           does not enter the likelihood and numerical derivatives fail.
           Start at 0.1 per s.d. of the low-frequency variable and recentre
           the intercept so that the long-run component starts at the
           backcast variance. */
        wv = ln(hb)
        th = J(1, S.mJ, .1)
        for (j=1; j<=S.mJ; j++) {
            mv  = select(vec(xv_blk(S.MV, (j-1)*S.mK+1, S.N)), vec(S.A))
            sdm = sqrt(variance(mv))
            if (sdm>0 & sdm<.) th[j] = .1/sdm
            wv  = wv :- th[j]*mean(mv)
        }
        rest = (.05, .90), th, 3
        if (S.twobeta) rest = rest, 1
    }
    else if (S.model==8) {
        xi0 = mean(S.lxbar - ln(S.hb))
        wv = .05*ln(hb) :- .4*xi0
        rest = (.55, .4, xi0, 1, 0, .05, ln(.5))
    }
    if (S.vfe) p0 = p0, wv
    else p0 = p0, mean(wv')
    p0 = p0, rest
    if (S.spA) p0 = p0, .02
    if (S.spG) p0 = p0, 0
    if (S.dist==2) p0 = p0, 8
    return(p0)
}

string matrix xv_names(struct xv_spec scalar S)
{
    string colvector eq, nm
    real scalar k, i

    eq = J(0, 1, ""); nm = J(0, 1, "")
    for (k=1; k<=S.kx; k++) {
        eq = eq \ "Mean"
        nm = nm \ S.xn[k]
    }
    if (S.mcons) {
        eq = eq \ "Mean"
        nm = nm \ "_cons"
    }
    if (S.inmean) {
        lnm = ("lambda_var", "lambda_sd", "lambda_lnvar")
        eq = eq \ "Mean"; nm = nm \ lnm[S.inmean]
    }
    for (k=1; k<=S.kz; k++) {
        eq = eq \ "Variance"
        nm = nm \ S.zn[k]
    }
    if (S.vfe) {
        for (i=1; i<=S.N; i++) {
            eq = eq \ "Variance"
            nm = nm \ ("omega_u" + strofreal(i))
        }
    }
    else {
        eq = eq \ "Variance"
        nm = nm \ "_cons"
    }

    if (S.model==1 | S.model==2) {
        for (k=1; k<=S.p; k++) {
            eq = eq \ "Variance"
            nm = nm \ ("alpha" + strofreal(k))
        }
        if (S.model==2) {
            eq = eq \ "Variance"
            nm = nm \ "gamma"
        }
        for (k=1; k<=S.q; k++) {
            eq = eq \ "Variance"
            nm = nm \ ("beta" + strofreal(k))
        }
    }
    else if (S.model==3) {
        eq = eq \ J(3, 1, "Variance"); nm = nm \ ("alpha" \ "gamma" \ "beta")
    }
    else if (S.model==4) {
        eq = eq \ J(3, 1, "Variance"); nm = nm \ ("alpha" \ "gamma" \ "beta")
        if (S.deltafix>=.) {
            eq = eq \ "Variance"
            nm = nm \ "delta"
        }
    }
    else if (S.model==5) {
        eq = eq \ J(5, 1, "Variance")
        nm = nm \ ("alpha" \ "beta" \ "psi" \ "gammaF" \ "betaF")
        if (S.stform<3) {
            eq = eq \ J(2, 1, "Transition")
            nm = nm \ ("kappa" \ "c")
        }
    }
    else if (S.model==6) {
        eq = eq \ J(3, 1, "Variance"); nm = nm \ ("phi" \ "d" \ "beta")
    }
    else if (S.model==7) {
        eq = eq \ J(2, 1, "Variance"); nm = nm \ ("alpha" \ "beta")
        for (k=1; k<=S.mJ; k++) {
            eq = eq \ "MIDAS"
            nm = nm \ ("theta_" + S.mn[k])
        }
        eq = eq \ "MIDAS"; nm = nm \ "w2"
        if (S.twobeta) {
            eq = eq \ "MIDAS"
            nm = nm \ "w1"
        }
    }
    else if (S.model==8) {
        eq = eq \ J(2, 1, "Variance"); nm = nm \ ("beta" \ "gamma")
        eq = eq \ J(5, 1, "Measure"); nm = nm \ ("xi" \ "phi" \ "tau1" \ "tau2" \ "lnsigma_u")
    }
    if (S.spA) {
        eq = eq \ "Spatial"
        nm = nm \ "rho_arch"
    }
    if (S.spG) {
        eq = eq \ "Spatial"
        nm = nm \ "rho_garch"
    }
    if (S.dist==2) {
        eq = eq \ "Dist"
        nm = nm \ "df"
    }
    return((eq, nm))
}

/* ===================================================================== */
/*  Optimisation                                                         */
/* ===================================================================== */

transmorphic xv_oinit(struct xv_spec scalar S, real rowvector p0, string scalar tech)
{
    transmorphic O
    O = optimize_init()
    optimize_init_evaluator(O, &xv_eval())
    optimize_init_evaluatortype(O, "gf0")
    optimize_init_argument(O, 1, S)
    optimize_init_which(O, "max")
    optimize_init_params(O, p0)
    optimize_init_technique(O, tech)
    optimize_init_conv_maxiter(O, S.maxiter)
    optimize_init_singularHmethod(O, "hybrid")
    optimize_init_conv_warning(O, "off")
    optimize_init_tracelevel(O, (S.trace ? "value" : "none"))
    return(O)
}

real scalar xv_opt(struct xv_spec scalar S, real rowvector p0, real rowvector bh,
                   real scalar ll, real scalar conv)
{
    transmorphic O, O2
    real scalar rc

    if (S.tech=="nr") {
        /* fast path: 5 BHHH steps (about k likelihood evaluations each) and then
           Newton-Raphson (about k^2 evaluations each with a numerical Hessian);
           the final steps and the convergence check are Newton-Raphson's */
        O = xv_oinit(S, p0, "bhhh 5 nr 1000")
        rc = _optimize(O)
        if (rc==0) {
            bh = optimize_result_params(O)
            ll = optimize_result_value(O)
            conv = optimize_result_converged(O)
            if (conv==1) return(0)
        }
    }
    O = xv_oinit(S, p0, S.tech)
    rc = _optimize(O)
    if (rc==0) {
        bh = optimize_result_params(O)
        ll = optimize_result_value(O)
        conv = optimize_result_converged(O)
        if (conv==1 | S.tech!="nr") return(0)
    }
    O = xv_oinit(S, p0, "bfgs")
    rc = _optimize(O)
    if (rc) return(rc)
    bh = optimize_result_params(O)
    ll = optimize_result_value(O)
    conv = optimize_result_converged(O)
    O2 = xv_oinit(S, bh, "nr")
    if (_optimize(O2)==0) {
        if (optimize_result_value(O2) >= ll - 1e-8) {
            bh = optimize_result_params(O2)
            ll = optimize_result_value(O2)
            conv = optimize_result_converged(O2)
        }
    }
    return(0)
}

real matrix xv_hess(struct xv_spec scalar S, real rowvector b)
{
    transmorphic O
    O = xv_oinit(S, b, "nr")
    if (_optimize_evaluate(O)) return(J(cols(b), cols(b), .))
    return(optimize_result_Hessian(O))
}

/* ===================================================================== */
/*  Variance-covariance estimators                                       */
/* ===================================================================== */

real matrix xv_numsc(pointer(real colvector function) scalar f, transmorphic S,
                     real rowvector b)
{
    real matrix Sc
    real colvector c0
    real rowvector bp, bm
    real scalar j, h
    c0 = (*f)(S, b)
    Sc = J(rows(c0), cols(b), .)
    for (j=1; j<=cols(b); j++) {
        h  = 1e-5*(abs(b[j]) + 1e-2)
        bp = b; bp[j] = b[j] + h
        bm = b; bm[j] = b[j] - h
        Sc[., j] = ((*f)(S, bp) - (*f)(S, bm))/(2*h)
    }
    return(Sc)
}

real matrix xv_gsum(real matrix Sc, real colvector g, real scalar G)
{
    real matrix out
    real scalar n
    out = J(G, cols(Sc), 0)
    for (n=1; n<=rows(Sc); n++) out[g[n],.] = out[g[n],.] + Sc[n,.]
    return(out)
}

real matrix xv_vce(real matrix Hs, real matrix Sc, real scalar vtype, real scalar dkl,
                   real colvector uidx, real colvector tidx, real scalar G, real scalar TT)
{
    real matrix Hi, Gs, Om, Gl
    real scalar ng, l, wl
    Hi = invsym(-Hs)
    if (vtype==1) return(Hi)
    if (vtype==2) return(invsym(cross(Sc, Sc)))
    if (vtype==3) {
        Gs = xv_gsum(Sc, uidx, G)
        ng = sum(rowsum(abs(Gs)):>0)
        return(Hi*cross(Gs, Gs)*Hi*ng/(ng-1))
    }
    Gs = xv_gsum(Sc, tidx, TT)
    Om = cross(Gs, Gs)
    for (l=1; l<=dkl; l++) {
        if (l>=TT) break
        wl = 1 - l/(dkl+1)
        Gl = cross(Gs[|(l+1), (1) \ (TT), .|], Gs[|(1), (1) \ (TT-l), .|])
        Om = Om + wl*(Gl + Gl')
    }
    return(Hi*Om*Hi)
}

/* ===================================================================== */
/*  Persistence                                                          */
/* ===================================================================== */

real matrix xv_Fmat(struct xv_spec scalar S, struct xv_par scalar P,
                    real matrix E, real matrix H)
{
    real matrix s, Zm
    if (S.stuser) s = S.ST
    else {
        Zm = editmissing(E:/sqrt(H), 0)
        s  = J(1, S.N, 0) \ Zm[|(1), (1) \ (S.T-1), (S.N)|]
    }
    if (S.stform==1)      return(1:/(1:+exp(-P.kap*(s:-P.c))))
    else if (S.stform==2) return(1:-exp(-P.kap*((s:-P.c):^2)))
    return(s:<=P.c)
}

real scalar xv_pers(struct xv_spec scalar S, real rowvector b)
{
    struct xv_par scalar P
    real matrix E, H, L, F
    real scalar Fb
    P = xv_unpack(S, b)
    if (S.model==1 | S.model==2) return(sum(P.a) + sum(P.bg) + P.gam/2 + P.rA + P.rG)
    if (S.model==3) return(P.bg)
    if (S.model==4) return(P.bg + P.a*xv_kappa(P.gam, P.delta))
    if (S.model==5) {
        if (xv_filter(S, b, E, H, L)==0) return(.)
        F  = xv_Fmat(S, P, E, H)
        Fb = sum(F:*S.A)/sum(S.A)
        return(P.a + P.bg + (P.gF + P.bF)*Fb)
    }
    if (S.model==7) return(P.a + P.bg)
    if (S.model==8) return(P.bg + P.gam*P.fphi)
    return(.)
}

real rowvector xv_persse(struct xv_spec scalar S, real rowvector b, real matrix V)
{
    real rowvector g, bp, bm
    real scalar p0, j, h
    p0 = xv_pers(S, b)
    if (p0>=.) return((., .))
    g = J(1, cols(b), 0)
    for (j=1; j<=cols(b); j++) {
        h = 1e-5*(abs(b[j]) + 1e-2)
        bp = b; bp[j] = b[j] + h
        bm = b; bm[j] = b[j] - h
        g[j] = (xv_pers(S, bp) - xv_pers(S, bm))/(2*h)
    }
    return((p0, sqrt(g*V*g')))
}

/* ===================================================================== */
/*  Main entry: pooled estimation                                        */
/* ===================================================================== */

void xv_obsidx(struct xv_spec scalar S, real colvector uidx, real colvector tidx)
{
    real colvector a
    a = vec(S.A)
    uidx = select(vec(J(S.T, 1, (1..S.N))), a)
    tidx = select(vec(J(1, S.N, (1::S.T))), a)
}

void xv_run(string scalar bname, string scalar vname, real scalar vtype, real scalar dkl)
{
    struct xv_spec scalar S
    real rowvector p0, bh, bbest, ps
    real matrix Hs, V, Sc
    real colvector uidx, tidx
    real scalar ll, conv, rc, best, cbest, k, llk, convk
    string matrix nm

    S = xv_get()
    if (S.mg) {
        xv_runmg(bname, vname)
        return
    }
    if (S.model==5 & S.stform==3 & S.cfix>=.) {
        best = .; cbest = .
        for (k=1; k<=rows(S.stq); k++) {
            S.cfix = S.stq[k]
            p0 = xv_start(S)
            rc = xv_opt(S, p0, bh, llk, convk)
            if (rc==0 & llk<.) {
                if (best>=. | llk>best) {
                    best = llk
                    cbest = S.stq[k]
                    bbest = bh
                }
            }
        }
        if (cbest>=.) _error(430, "threshold grid search failed for all candidate thresholds")
        S.cfix = cbest
        xv_put(S)
        p0 = bbest
    }
    else p0 = xv_start(S)

    rc = xv_opt(S, p0, bh, ll, conv)
    if (rc) _error(430, "xtvol: the likelihood could not be maximized from the starting values")
    Hs = xv_hess(S, bh)
    xv_obsidx(S, uidx, tidx)
    Sc = J(0, 0, .)
    if (vtype>1 & vtype<5) Sc = xv_numsc(&xv_contrib(), S, bh)
    V  = xv_vce(Hs, Sc, (vtype>=5 ? 1 : vtype), dkl, uidx, tidx, S.N, S.T)
    nm = xv_names(S)
    psb = .
    if (vtype>=5) {
        xv_bootvce(S, bh, Hs, vtype-4, strtoreal(st_local("xv_breps")),
                   strtoreal(st_local("xv_level")), V, psb)
    }

    st_matrix(bname, bh)
    st_matrixcolstripe(bname, nm)
    st_matrix(vname, V)
    st_matrixcolstripe(vname, nm)
    st_matrixrowstripe(vname, nm)
    ps = xv_persse(S, bh, V)
    if (psb<.) ps[2] = psb
    st_local("xv_ll",    strofreal(ll, "%21.15g"))
    st_local("xv_conv",  strofreal(conv))
    st_local("xv_N",     strofreal(S.N))
    st_local("xv_T",     strofreal(S.T))
    st_local("xv_nobs",  strofreal(S.nobs))
    st_local("xv_pers",  strofreal(ps[1], "%21.15g"))
    st_local("xv_perse", strofreal(ps[2], "%21.15g"))
    st_local("xv_cfixed", strofreal(S.cfix, "%21.15g"))
    st_local("xv_k",     strofreal(cols(bh)))
    st_matrix(st_local("xv_idsmat"), S.ids)
}

/* ===================================================================== */
/*  Mean-group estimation                                                */
/* ===================================================================== */

struct xv_spec scalar xv_sub(struct xv_spec scalar S, real scalar i)
{
    struct xv_spec scalar Si
    real colvector a, y, r
    real matrix X

    Si = S
    Si.N = 1; Si.vfe = 0; Si.mcons = 1; Si.spA = 0; Si.spG = 0; Si.mg = 0
    Si.Y = S.Y[., i]; Si.A = S.A[., i]
    Si.X = xv_cols(S.X, i, S.N, S.kx)
    Si.Z = xv_cols(S.Z, i, S.N, S.kz)
    Si.MV = xv_cols(S.MV, i, S.N, S.mJ*S.mK)
    Si.ST = S.ST[., i]; Si.LX = S.LX[., i]
    Si.hb = S.hb[i]; Si.lxbar = S.lxbar[i]; Si.ids = S.ids[i]
    Si.nobs = sum(Si.A)
    if (rows(S.D)>0)  Si.D  = S.D[., i]
    if (rows(S.D2)>0) Si.D2 = S.D2[., i]
    a = Si.A
    y = select(Si.Y, a)
    X = select(Si.X, a), J(rows(y), 1, 1)
    r = invsym(cross(X, X))*cross(X, y)
    Si.b0 = J(0, 1, .)
    if (S.kx>0) Si.b0 = r[|(1) \ (S.kx)|]
    Si.cons0 = r[rows(r)]
    return(Si)
}

void xv_runmg(string scalar bname, string scalar vname)
{
    struct xv_spec scalar S, Si
    real matrix B, Hs, Vi, Bc, Dv, VMG
    real rowvector p0, bh, bmg, okv, pr
    real colvector cv, persv
    real scalar i, rc, ll, conv, Nv, sw, llsum, k

    S = xv_get()
    k = .
    B = J(S.N, 0, .)
    okv = J(1, S.N, 0); cv = J(S.N, 1, 0); persv = J(S.N, 1, .)
    sw = 0; llsum = 0
    for (i=1; i<=S.N; i++) {
        Si = xv_sub(S, i)
        if (Si.nobs < S.minobs) continue
        p0 = xv_start(Si)
        rc = xv_opt(Si, p0, bh, ll, conv)
        if (rc) continue
        if (k>=.) {
            k = cols(bh)
            B = J(S.N, k, .)
        }
        B[i,.] = bh
        okv[i] = 1; cv[i] = conv
        persv[i] = xv_pers(Si, bh)
        llsum = llsum + ll
    }
    Nv = sum(okv)
    if (Nv<2) _error(430, "mean-group estimation needs at least two units that converge")
    Bc  = select(B, okv')
    bmg = mean(Bc)
    Dv  = Bc :- bmg
    VMG = cross(Dv, Dv)/(Nv*(Nv-1))

    /* Swamy-type homogeneity statistic based on unit OIM variances */
    sw = 0; nsw = 0
    for (i=1; i<=S.N; i++) {
        if (okv[i]==0) continue
        Si = xv_sub(S, i)
        Vi = invsym(-xv_hess(Si, B[i,.]))
        if (!hasmissing(Vi)) sw = sw + (B[i,.] - bmg)*invsym(Vi)*(B[i,.] - bmg)'
        else nsw = nsw + 1
    }

    Si = xv_sub(S, 1)
    st_matrix(bname, bmg)
    st_matrixcolstripe(bname, xv_names(Si))
    st_matrix(vname, VMG)
    st_matrixcolstripe(vname, xv_names(Si))
    st_matrixrowstripe(vname, xv_names(Si))
    st_matrix(st_local("xv_bimat"), B)
    st_matrixcolstripe(st_local("xv_bimat"), xv_names(Si))
    st_matrix(st_local("xv_idsmat"), S.ids)
    pr = select(persv', okv)
    pr = select(pr, pr:<.)
    st_local("xv_ll",    strofreal(llsum, "%21.15g"))
    st_local("xv_conv",  strofreal(min(select(cv', okv))))
    st_local("xv_N",     strofreal(S.N))
    st_local("xv_Nmg",   strofreal(Nv))
    st_local("xv_T",     strofreal(S.T))
    st_local("xv_nobs",  strofreal(S.nobs))
    st_local("xv_swamy", strofreal(sw, "%21.15g"))
    st_local("xv_swdf",  strofreal(k*(Nv-1-nsw)))
    st_local("xv_k",     strofreal(k))
    if (cols(pr)>1) {
        st_local("xv_pers",  strofreal(mean(pr'), "%21.15g"))
        st_local("xv_perse", strofreal(sqrt(variance(pr')/cols(pr)), "%21.15g"))
    }
    else {
        st_local("xv_pers", "."); st_local("xv_perse", ".")
    }
}

/* ===================================================================== */
/*  Prediction                                                           */
/* ===================================================================== */

real matrix xv_ptype(real matrix E, real matrix H, real matrix Y, real scalar ptype)
{
    if (ptype==1) return(H)
    if (ptype==2) return(sqrt(H))
    if (ptype==3) return(E)
    if (ptype==4) return(E:/sqrt(H))
    return(Y - E)
}

void xv_predict(string scalar bname, string scalar bimat, string scalar newvar,
                real scalar ptype, string scalar touse)
{
    struct xv_spec scalar S, Si
    real matrix Out, E, H, L, Bi
    real rowvector b
    real scalar i

    S = xv_get()
    if (S.mg) {
        Bi = st_matrix(bimat)
        Out = J(S.T, S.N, .)
        for (i=1; i<=S.N; i++) {
            if (i>rows(Bi)) break
            if (hasmissing(Bi[i,.])) continue
            Si = xv_sub(S, i)
            if (xv_filter(Si, Bi[i,.], E, H, L)) Out[., i] = xv_ptype(E, H, Si.Y, ptype)
        }
    }
    else {
        b = st_matrix(bname)
        if (xv_filter(S, b, E, H, L)==0) _error(498, "coefficients are inadmissible for this sample")
        Out = xv_ptype(E, H, S.Y, ptype)
    }
    st_store(., newvar, touse, select(vec(Out), vec(S.A)))
}

/* ===================================================================== */
/*  Volatility marginal effects of variance regressors                   */
/* ===================================================================== */

real rowvector xv_amef(struct xv_spec scalar S, real rowvector b)
{
    struct xv_par scalar P
    real matrix E, H, L, Om, dh, F
    real colvector a
    real rowvector out
    real scalar k, sr, srs, lr, lrs, pers, den

    P = xv_unpack(S, b)
    if (xv_filter(S, b, E, H, L)==0) return(J(1, 4*S.kz, .))
    a = vec(S.A)
    Om = J(S.T, 1, P.w)
    for (k=1; k<=S.kz; k++) Om = Om + P.d[k]*xv_blk(S.Z, k, S.N)
    pers = xv_pers(S, b)
    out = J(1, 0, .)
    for (k=1; k<=S.kz; k++) {
        if (S.model==1 | S.model==2) dh = exp(Om)*P.d[k]
        else if (S.model==3 | S.model==8) dh = H*P.d[k]
        else if (S.model==4) dh = (((2/P.delta)*(H:^(1-P.delta/2))):*exp(Om))*P.d[k]
        else if (S.model==5) {
            F  = xv_Fmat(S, P, E, H)
            dh = exp(Om + P.psi*F)*P.d[k]
        }
        else if (S.model==6) dh = exp(Om)*P.d[k]/(1-P.bg)
        else dh = J(S.T, S.N, .)
        sr  = mean(select(vec(dh), a))
        srs = mean(select(vec(dh:/H), a))
        if (S.model==3) {
            lr = sr/(1-P.bg); lrs = P.d[k]/(1-P.bg)
        }
        else if (S.model==8) {
            den = 1 - P.bg - P.gam*P.fphi
            lr = sr/den; lrs = P.d[k]/den
        }
        else if (S.model==6) {
            lr = .; lrs = .
        }
        else {
            lr = sr/(1-pers); lrs = srs/(1-pers)
        }
        out = out, (sr, 100*srs, lr, 100*lrs)
    }
    return(out)
}

void xv_margins(string scalar bname, string scalar vname, string scalar rb, string scalar rv)
{
    struct xv_spec scalar S
    real rowvector b, m, bp, bm
    real matrix V, Jm
    real scalar j, h, k
    string colvector eq, nm

    S = xv_get()
    b = st_matrix(bname); V = st_matrix(vname)
    m = xv_amef(S, b)
    Jm = J(cols(m), cols(b), .)
    for (j=1; j<=cols(b); j++) {
        h = 1e-5*(abs(b[j]) + 1e-2)
        bp = b; bp[j] = b[j] + h
        bm = b; bm[j] = b[j] - h
        Jm[., j] = ((xv_amef(S, bp) - xv_amef(S, bm))/(2*h))'
    }
    eq = J(0, 1, ""); nm = J(0, 1, "")
    for (k=1; k<=S.kz; k++) {
        eq = eq \ J(4, 1, S.zn[k])
        nm = nm \ ("SR_level" \ "SR_pct" \ "LR_level" \ "LR_pct")
    }
    st_matrix(rb, m)
    st_matrixcolstripe(rb, (eq, nm))
    st_matrix(rv, Jm*V*Jm')
    st_matrixcolstripe(rv, (eq, nm))
    st_matrixrowstripe(rv, (eq, nm))
}

/* ===================================================================== */
/*  Multi-step out-of-sample variance forecasts                          */
/* ===================================================================== */

real matrix xv_holdlast(real matrix M, real matrix A, real scalar N, real scalar steps)
{
    real matrix out
    real scalar nb, b, i, c, last
    real colvector ai
    if (cols(M)==0) return(J(rows(M)+steps, 0, .))
    nb = cols(M)/N
    out = M \ J(steps, cols(M), 0)
    for (i=1; i<=N; i++) {
        ai = selectindex(A[., i])
        if (rows(ai)==0) continue
        last = ai[rows(ai)]
        for (b=1; b<=nb; b++) {
            c = (b-1)*N + i
            out[|(rows(M)+1), (c) \ (rows(M)+steps), (c)|] = J(steps, 1, M[last, c])
        }
    }
    return(out)
}

struct xv_spec scalar xv_extend(struct xv_spec scalar S, real scalar steps)
{
    struct xv_spec scalar Sf
    Sf = S
    Sf.Y  = S.Y \ J(steps, S.N, 0)
    Sf.X  = xv_holdlast(S.X, S.A, S.N, steps)
    Sf.Z  = xv_holdlast(S.Z, S.A, S.N, steps)
    Sf.MV = xv_holdlast(S.MV, S.A, S.N, steps)
    Sf.ST = xv_holdlast(S.ST, S.A, S.N, steps)
    Sf.LX = xv_holdlast(S.LX, S.A, S.N, steps)
    Sf.A  = S.A \ J(steps, S.N, 1)
    Sf.T  = S.T + steps
    Sf.simT0 = S.T
    return(Sf)
}

real matrix xv_draws(real scalar r, real scalar c, real scalar dist, real scalar df)
{
    if (dist==2) return(rt(r, c, df)*sqrt((df-2)/df))
    return(rnormal(r, c, 0, 1))
}

void xv_forecast(string scalar bname, string scalar bimat, real scalar steps,
                 real scalar reps, string scalar fmat)
{
    struct xv_spec scalar S, Sf, Si
    struct xv_par scalar P
    real matrix F, E, H, L, Bi
    real rowvector b
    real scalar r, i, T0, nrep, okf

    S  = xv_get()
    T0 = S.T
    Sf = xv_extend(S, steps)
    if (S.model==1 | S.model==2) {
        Sf.simmode = 2
        nrep = 1
    }
    else {
        Sf.simmode = 1
        nrep = reps
    }
    F = J(S.N, steps, 0)
    if (S.mg) Bi = st_matrix(bimat)
    else b = st_matrix(bname)
    okf = 0
    for (r=1; r<=nrep; r++) {
        if (S.mg) {
            for (i=1; i<=S.N; i++) {
                if (hasmissing(Bi[i,.])) {
                    F[i,.] = J(1, steps, .)
                    continue
                }
                Si = xv_sub(Sf, i)
                P = xv_unpack(Si, Bi[i,.])
                Si.D  = J(T0, 1, 0) \ xv_draws(steps, 1, S.dist, P.df)
                Si.D2 = J(T0, 1, 0) \ rnormal(steps, 1, 0, 1)
                if (xv_filter(Si, Bi[i,.], E, H, L)) {
                    F[i,.] = F[i,.] + (H[|(T0+1), (1) \ (T0+steps), (1)|])'
                }
            }
            okf = okf + 1
        }
        else {
            P = xv_unpack(Sf, b)
            Sf.D  = J(T0, S.N, 0) \ xv_draws(steps, S.N, S.dist, P.df)
            Sf.D2 = J(T0, S.N, 0) \ rnormal(steps, S.N, 0, 1)
            if (xv_filter(Sf, b, E, H, L)) {
                F = F + (H[|(T0+1), (1) \ (T0+steps), (S.N)|])'
                okf = okf + 1
            }
        }
    }
    if (okf==0) _error(498, "forecast simulation failed")
    st_matrix(fmat, F/okf)
    st_matrix(st_local("xv_idsmat"), S.ids)
}

/* ===================================================================== */
/*  Panel DCC (second stage, Engle 2002)                                 */
/*  mode 1: within  - k series per unit, (a,b) pooled across units      */
/*  mode 2: across  - one series per unit, composite likelihood over     */
/*                    pairs of units (Engle, Shephard and Sheppard 2008) */
/* ===================================================================== */

struct xv_dspec {
    real scalar   N, T, k, mode, nobs, npair, maxiter, trace
    string scalar tech
    real matrix   U, A, PR, QB
    real colvector tix, gix
}

real colvector xv_dcc1(real matrix U, real matrix Qb, real scalar a, real scalar b)
{
    real colvector l
    real matrix Q, R, Ri
    real rowvector u
    real colvector d
    real scalar n, t, dt
    n = rows(U)
    l = J(n, 1, .)
    Q = Qb
    for (t=1; t<=n; t++) {
        u  = U[t,.]
        d  = sqrt(diagonal(Q))
        R  = Q:/(d*d')
        dt = det(R)
        if (dt<=0 | dt>=.) return(J(n, 1, .))
        Ri = invsym(R)
        l[t] = -0.5*(ln(dt) + u*Ri*u' - u*u')
        Q = (1-a-b)*Qb + a*(u'*u) + b*Q
    }
    return(l)
}

real matrix xv_dccunit(struct xv_dspec scalar D, real scalar r)
{
    real colvector rows_
    real scalar i, j, c
    real matrix U
    if (D.mode==1) {
        rows_ = selectindex(D.A[., r])
        U = J(rows(rows_), 0, .)
        for (c=1; c<=D.k; c++) U = U, D.U[rows_, (c-1)*D.N + r]
        return(U)
    }
    i = D.PR[r, 1]; j = D.PR[r, 2]
    rows_ = selectindex(D.A[., i]:*D.A[., j])
    return((D.U[rows_, i], D.U[rows_, j]))
}

real colvector xv_dccc(struct xv_dspec scalar D, real rowvector p)
{
    real colvector out, l
    real scalar a, b, r, pos, nr, kk
    real matrix U, Qb
    a = p[1]; b = p[2]
    if (a<0 | b<0 | a+b>=1) return(J(D.nobs, 1, .))
    out = J(D.nobs, 1, .)
    pos = 0
    nr = (D.mode==1 ? D.N : D.npair)
    kk = (D.mode==1 ? D.k : 2)
    for (r=1; r<=nr; r++) {
        U  = xv_dccunit(D, r)
        if (rows(U)<kk+2) continue
        Qb = D.QB[|((r-1)*kk+1), (1) \ (r*kk), (kk)|]
        l  = xv_dcc1(U, Qb, a, b)
        out[|(pos+1) \ (pos+rows(l))|] = l
        pos = pos + rows(l)
    }
    return(out)
}

/* DCC parameters are estimated through an unconstrained transformation:
   a = exp(t1)/(1+exp(t1)+exp(t2)), b = exp(t2)/(1+exp(t1)+exp(t2)),
   so that a > 0, b > 0 and a + b < 1 hold for every t and the likelihood is
   never evaluated outside the admissible region (no missing values near
   the boundary a = 0, which is where constant correlations put it). */
real rowvector xv_dab(real rowvector th)
{
    /* numerically safe: t capped at +/-30 and the largest exponent factored
       out, so a + b < 1 holds exactly and nothing overflows */
    real scalar t1, t2, m, e0, e1, e2, s
    t1 = min((max((th[1], -30)), 30))
    t2 = min((max((th[2], -30)), 30))
    m  = max((0, t1, t2))
    e0 = exp(-m)
    e1 = exp(t1 - m)
    e2 = exp(t2 - m)
    s  = (e0 + e1) + e2
    return((e1/s, e2/s))
}

real rowvector xv_dth(real rowvector ab)
{
    real scalar c
    c = (1 - ab[1]) - ab[2]
    return((ln(ab[1]/c), ln(ab[2]/c)))
}

real colvector xv_dcct(struct xv_dspec scalar D, real rowvector th)
{
    return(xv_dccc(D, xv_dab(th)))
}

/* Derivative-free pattern search (Hooke-Jeeves) for the two DCC parameters
   in th-space.  Used when the likelihood is flat (constant correlations,
   a at its lower bound), where Newton-Raphson keeps meeting non-concave
   iterations and never declares convergence.  The step is halved until it
   falls below 1e-6; returns th and the log likelihood in fbest. */
real rowvector xv_dccpat(struct xv_dspec scalar D, real rowvector th0, real scalar fbest)
{
    real rowvector th, tr
    real scalar st, j, f, moved, it
    th = th0
    fbest = sum(xv_dcct(D, th))
    st = 1
    it = 0
    while (st>1e-6 & it<5000) {
        moved = 0
        for (j=1; j<=2; j++) {
            tr = th
            tr[j] = th[j] + st
            f = sum(xv_dcct(D, tr))
            if (f<. & f>fbest + 1e-10) {
                th = tr
                fbest = f
                moved = 1
            }
            else {
                tr = th
                tr[j] = th[j] - st
                f = sum(xv_dcct(D, tr))
                if (f<. & f>fbest + 1e-10) {
                    th = tr
                    fbest = f
                    moved = 1
                }
            }
        }
        if (!moved) st = st/2
        it = it + 1
    }
    return(th)
}

void xv_deval(real scalar todo, real rowvector p, struct xv_dspec scalar D,
              real colvector lnf, real matrix g, real matrix Hs)
{
    lnf = xv_dcct(D, p)
    if (hasmissing(lnf)) lnf = J(D.nobs, 1, .)
}

transmorphic xv_doinit(struct xv_dspec scalar D, real rowvector p0, string scalar tech)
{
    transmorphic O
    O = optimize_init()
    optimize_init_evaluator(O, &xv_deval())
    optimize_init_evaluatortype(O, "gf0")
    optimize_init_argument(O, 1, D)
    optimize_init_which(O, "max")
    optimize_init_params(O, p0)
    optimize_init_technique(O, tech)
    optimize_init_conv_maxiter(O, D.maxiter)
    optimize_init_singularHmethod(O, "hybrid")
    optimize_init_conv_warning(O, "off")
    optimize_init_tracelevel(O, (D.trace ? "value" : "none"))
    return(O)
}

void xv_dcc(string scalar zvars, string scalar ivar, string scalar tvar, string scalar touse,
            real scalar mode, string scalar pairs, string scalar bname, string scalar vname,
            real scalar vtype, real scalar dkl)
{
    struct xv_dspec scalar D
    real colvector iv, tv, idx, r_
    real matrix Z, U, Hs, Sc, V, Vt, Jd
    real rowvector bh, th, thb, ag, bg
    real scalar n, r, i, j, ll, conv, rc, kk, best, ll0, besta
    transmorphic O
    string rowvector zv

    zv = tokens(zvars)
    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    n  = rows(iv)
    D.N = max(iv); D.T = max(tv)
    idx = (iv:-1)*D.T + tv
    D.A = xv_tomat(J(n, 1, 1), idx, D.T, D.N)
    Z = st_data(., zv, touse)
    D.U = J(D.T, 0, .)
    for (r=1; r<=cols(zv); r++) D.U = D.U, xv_tomat(Z[., r], idx, D.T, D.N)
    D.k = cols(zv); D.mode = mode
    D.maxiter = strtoreal(st_local("xv_maxiter"))
    D.trace = strtoreal(st_local("xv_trace"))
    D.tech = st_local("xv_tech")

    if (mode==1) {
        if (D.k<2) _error(198, "within-unit DCC needs at least two series")
        D.npair = 0
        D.PR = J(0, 2, .)
    }
    else {
        if (D.k!=1) _error(198, "across-unit DCC uses one series per unit")
        if (pairs=="all") {
            D.PR = J(0, 2, .)
            for (i=1; i<D.N; i++) for (j=i+1; j<=D.N; j++) D.PR = D.PR \ (i, j)
        }
        else {
            D.PR = (1::D.N-1), (2::D.N)
        }
        D.npair = rows(D.PR)
    }
    kk = (mode==1 ? D.k : 2)
    nr_ = (mode==1 ? D.N : D.npair)
    D.QB = J(0, kk, .)
    D.tix = J(0, 1, .); D.gix = J(0, 1, .)
    for (r=1; r<=nr_; r++) {
        U = xv_dccunit(D, r)
        if (rows(U)<kk+2) {
            D.QB = D.QB \ I(kk)
            continue
        }
        D.QB = D.QB \ correlation(U)
        if (mode==1) r_ = selectindex(D.A[., r])
        else r_ = selectindex(D.A[., D.PR[r,1]]:*D.A[., D.PR[r,2]])
        D.tix = D.tix \ r_
        D.gix = D.gix \ J(rows(r_), 1, r)
    }
    D.nobs = rows(D.tix)

    /* starting values: best point of a small (a, b) grid */
    ag = (.01, .03, .05, .10)
    bg = (.50, .80, .90, .95)
    best = .
    besta = .
    thb = xv_dth((.03, .95))
    for (i=1; i<=4; i++) {
        for (j=1; j<=4; j++) {
            ll0 = sum(xv_dccc(D, (ag[i], bg[j])))
            if (ll0<.) {
                if (best>=. | ll0>best) {
                    best = ll0
                    besta = ag[i]
                    thb = xv_dth((ag[i], bg[j]))
                }
            }
        }
    }
    /* estimation in the unconstrained parameters th = (t1, t2):
       Newton-Raphson (at most 50 iterations) unless the grid already puts a
       at its smallest value (flat likelihood); pattern search otherwise */
    rc = 1
    conv = 0
    ll = .
    th = thb
    if (besta>.01) {
        O = xv_doinit(D, thb, D.tech)
        optimize_init_conv_maxiter(O, 50)
        rc = _optimize(O)
        if (rc==0) {
            th = optimize_result_params(O)
            ll = optimize_result_value(O)
            conv = optimize_result_converged(O)
        }
    }
    if (rc!=0 | conv!=1) {
        if (ll>=. | ll<best) th = thb
        th = xv_dccpat(D, th, ll)
        conv = 1
    }
    O = xv_doinit(D, th, "nr")
    if (_optimize_evaluate(O)) Hs = J(2, 2, .)
    else Hs = optimize_result_Hessian(O)
    Sc = J(0, 0, .)
    if (vtype>1) Sc = xv_numsc(&xv_dcct(), D, th)
    Vt = xv_vce(Hs, Sc, vtype, dkl, D.gix, D.tix, nr_, D.T)
    /* back to (a, b) with the delta method */
    bh = xv_dab(th)
    Jd = (bh[1]*(1-bh[1]), -bh[1]*bh[2] \ -bh[1]*bh[2], bh[2]*(1-bh[2]))
    V = Jd*Vt*Jd'
    st_matrix(bname, bh)
    st_matrixcolstripe(bname, (("DCC" \ "DCC"), ("a" \ "b")))
    st_matrix(vname, V)
    st_matrixcolstripe(vname, (("DCC" \ "DCC"), ("a" \ "b")))
    st_matrixrowstripe(vname, (("DCC" \ "DCC"), ("a" \ "b")))
    st_local("xv_ll", strofreal(ll, "%21.15g"))
    st_local("xv_conv", strofreal(conv))
    st_local("xv_N", strofreal(D.N))
    st_local("xv_T", strofreal(D.T))
    st_local("xv_nobs", strofreal(D.nobs))
    st_local("xv_npair", strofreal(D.npair))
    xv_dput(D)
}

void xv_dput(struct xv_dspec scalar D)
{
    pointer() scalar p
    p = findexternal("xv__D")
    if (p==NULL) p = crexternal("xv__D")
    *p = D
}

void xv_dccrho(string scalar bname, string scalar newvar, string scalar ivar,
               string scalar tvar, string scalar touse)
{
    /* conditional correlation between the first two series (within mode) */
    struct xv_dspec scalar D
    pointer() scalar pp
    real rowvector b
    real matrix Rm, U, Q, Qb
    real colvector rws, iv, tv, idx, out
    real rowvector u
    real colvector d
    real scalar i, t, a, bb

    pp = findexternal("xv__D")
    if (pp==NULL) _error(3499, "DCC results not found")
    D = *pp
    b = st_matrix(bname); a = b[1]; bb = b[2]
    Rm = J(D.T, D.N, .)
    for (i=1; i<=D.N; i++) {
        rws = selectindex(D.A[., i])
        if (rows(rws)==0) continue
        U  = xv_dccunit(D, i)
        Qb = D.QB[|((i-1)*D.k+1), (1) \ (i*D.k), (D.k)|]
        Q  = Qb
        for (t=1; t<=rows(U); t++) {
            d = sqrt(diagonal(Q))
            Rm[rws[t], i] = Q[1, 2]/(d[1]*d[2])
            u = U[t,.]
            Q = (1-a-bb)*Qb + a*(u'*u) + bb*Q
        }
    }
    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    idx = (iv:-1)*D.T + tv
    out = vec(Rm)
    out = out[idx]
    st_store(., newvar, touse, out)
}

/* ===================================================================== */
/*  Panel BEKK(1,1) with pooled A, B and unit-specific variance          */
/*  targeting (Engle and Kroner 1995; Pedersen and Rahbek 2014)          */
/* ===================================================================== */

struct xv_bspec {
    real scalar   N, T, k, nobs, vt, diag, maxiter, trace, np
    string scalar tech
    real matrix   E, A, SG
    real colvector tix, gix
}

void xv_bmats(struct xv_bspec scalar B, real rowvector p, real matrix Am,
              real matrix Bm, real matrix Cm)
{
    real scalar k, pos, i, j
    k = B.k
    if (B.diag) {
        Am = diag(p[|(1) \ (k)|]); Bm = diag(p[|(k+1) \ (2*k)|]); pos = 2*k + 1
    }
    else {
        Am = rowshape(p[|(1) \ (k*k)|], k); Bm = rowshape(p[|(k*k+1) \ (2*k*k)|], k)
        pos = 2*k*k + 1
    }
    Cm = J(k, k, 0)
    if (!B.vt) {
        for (i=1; i<=k; i++) {
            for (j=1; j<=i; j++) {
                Cm[i, j] = p[pos]; pos = pos + 1
            }
        }
    }
}

real colvector xv_bekkc(struct xv_bspec scalar B, real rowvector p)
{
    real matrix Am, Bm, Cm, CC, Sg, H, Lc, Ei
    real colvector out, rws, x
    real rowvector e
    real scalar i, t, pos, k, ld

    xv_bmats(B, p, Am, Bm, Cm)
    if (Am[1, 1]<0 | Bm[1, 1]<0) return(J(B.nobs, 1, .))
    k = B.k
    out = J(B.nobs, 1, .)
    pos = 0
    for (i=1; i<=B.N; i++) {
        rws = selectindex(B.A[., i])
        if (rows(rws)==0) continue
        Ei = xv_cols(B.E, i, B.N, k)
        Ei = Ei[rws,.]
        Sg = B.SG[|((i-1)*k+1), (1) \ (i*k), (k)|]
        if (B.vt) {
            CC = Sg - Am'*Sg*Am - Bm'*Sg*Bm
            CC = (CC + CC')/2
            if (min(symeigenvalues(CC))<=0) return(J(B.nobs, 1, .))
        }
        else CC = Cm*Cm'
        H = Sg
        for (t=1; t<=rows(Ei); t++) {
            e  = Ei[t,.]
            Lc = cholesky(H)
            if (hasmissing(Lc)) return(J(B.nobs, 1, .))
            ld = 2*sum(ln(diagonal(Lc)))
            x  = solvelower(Lc, e')
            out[pos+t] = -0.5*(k*ln(2*pi()) + ld + x'*x)
            H = CC + Am'*(e'*e)*Am + Bm'*H*Bm
            H = (H + H')/2
        }
        pos = pos + rows(Ei)
    }
    return(out)
}

void xv_beval(real scalar todo, real rowvector p, struct xv_bspec scalar B,
              real colvector lnf, real matrix g, real matrix Hs)
{
    lnf = xv_bekkc(B, p)
    if (hasmissing(lnf)) lnf = J(B.nobs, 1, .)
}

transmorphic xv_boinit(struct xv_bspec scalar B, real rowvector p0, string scalar tech)
{
    transmorphic O
    O = optimize_init()
    optimize_init_evaluator(O, &xv_beval())
    optimize_init_evaluatortype(O, "gf0")
    optimize_init_argument(O, 1, B)
    optimize_init_which(O, "max")
    optimize_init_params(O, p0)
    optimize_init_technique(O, tech)
    optimize_init_conv_maxiter(O, B.maxiter)
    optimize_init_singularHmethod(O, "hybrid")
    optimize_init_conv_warning(O, "off")
    optimize_init_tracelevel(O, (B.trace ? "value" : "none"))
    return(O)
}

void xv_bekk(string scalar yvars, string scalar xvars, string scalar ivar, string scalar tvar,
             string scalar touse, real scalar vt, real scalar dg, string scalar bname,
             string scalar vname, real scalar vtype, real scalar dkl)
{
    struct xv_bspec scalar B
    real colvector iv, tv, idx, rws, y, a, uidx
    real matrix Y, X, Ei, Sg, Hs, Sc, V, Am, Bm, Cm, Xs, Sp, Lp, KK
    real rowvector p0, bh
    real scalar n, k, kx, j, i, ll, conv, rc, pers
    string rowvector yv, xv
    string colvector eq, nm
    transmorphic O

    yv = tokens(yvars); xv = tokens(xvars)
    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    n = rows(iv)
    B.N = max(iv); B.T = max(tv); k = cols(yv); B.k = k
    idx = (iv:-1)*B.T + tv
    B.A = xv_tomat(J(n, 1, 1), idx, B.T, B.N)
    a = vec(B.A)
    X = xv_readblk(xvars, touse, idx, B.T, B.N)
    X = xv_demean(X, B.A, B.N)
    kx = cols(xv)
    Xs = xv_stack(X, B.A, B.N, kx)
    B.E = J(B.T, 0, .)
    for (j=1; j<=k; j++) {
        Y = xv_demean(xv_tomat(st_data(., yv[j], touse), idx, B.T, B.N), B.A, B.N)
        if (kx>0) {
            y = select(vec(Y), a)
            y = y - Xs*(invsym(cross(Xs, Xs))*cross(Xs, y))
            Y = J(B.T*B.N, 1, 0); Y[selectindex(a)] = y
            Y = colshape(Y, B.T)'
        }
        B.E = B.E, Y
    }
    B.SG = J(0, k, .)
    B.tix = J(0, 1, .); B.gix = J(0, 1, .)
    Sp = J(k, k, 0)
    for (i=1; i<=B.N; i++) {
        rws = selectindex(B.A[., i])
        Ei = xv_cols(B.E, i, B.N, k)
        Ei = Ei[rws,.]
        Sg = cross(Ei, Ei)/rows(Ei)
        B.SG = B.SG \ Sg
        Sp = Sp + Sg/B.N
        B.tix = B.tix \ rws
        B.gix = B.gix \ J(rows(rws), 1, i)
    }
    B.nobs = rows(B.tix)
    B.vt = vt; B.diag = dg
    B.maxiter = strtoreal(st_local("xv_maxiter"))
    B.trace = strtoreal(st_local("xv_trace"))
    B.tech = st_local("xv_tech")

    if (dg) p0 = J(1, k, sqrt(.05)), J(1, k, sqrt(.90))
    else p0 = vec(sqrt(.05)*I(k))', vec(sqrt(.90)*I(k))'
    if (!vt) {
        Lp = cholesky(.05*Sp)
        for (i=1; i<=k; i++) for (j=1; j<=i; j++) p0 = p0, Lp[i, j]
    }
    O = xv_boinit(B, p0, B.tech)
    rc = _optimize(O)
    if (rc) {
        O = xv_boinit(B, p0, "bfgs")
        rc = _optimize(O)
        if (rc) {
            O = xv_boinit(B, p0, "bhhh")
            rc = _optimize(O)
            if (rc) _error(430, "BEKK likelihood could not be maximized")
        }
    }
    bh = optimize_result_params(O)
    ll = optimize_result_value(O)
    conv = optimize_result_converged(O)
    O = xv_boinit(B, bh, "nr")
    if (_optimize_evaluate(O)) Hs = J(cols(bh), cols(bh), .)
    else Hs = optimize_result_Hessian(O)
    Sc = J(0, 0, .)
    if (vtype>1) Sc = xv_numsc(&xv_bekkc(), B, bh)
    V = xv_vce(Hs, Sc, vtype, dkl, B.gix, B.tix, B.N, B.T)

    eq = J(0, 1, ""); nm = J(0, 1, "")
    if (dg) {
        for (i=1; i<=k; i++) {
            eq = eq \ "A"
            nm = nm \ ("a" + strofreal(i) + strofreal(i))
        }
        for (i=1; i<=k; i++) {
            eq = eq \ "B"
            nm = nm \ ("b" + strofreal(i) + strofreal(i))
        }
    }
    else {
        for (i=1; i<=k; i++) for (j=1; j<=k; j++) {
            eq = eq \ "A"
            nm = nm \ ("a" + strofreal(i) + strofreal(j))
        }
        for (i=1; i<=k; i++) for (j=1; j<=k; j++) {
            eq = eq \ "B"
            nm = nm \ ("b" + strofreal(i) + strofreal(j))
        }
    }
    if (!vt) {
        for (i=1; i<=k; i++) for (j=1; j<=i; j++) {
            eq = eq \ "C"
            nm = nm \ ("c" + strofreal(i) + strofreal(j))
        }
    }
    st_matrix(bname, bh); st_matrixcolstripe(bname, (eq, nm))
    st_matrix(vname, V); st_matrixcolstripe(vname, (eq, nm)); st_matrixrowstripe(vname, (eq, nm))
    xv_bmats(B, bh, Am, Bm, Cm)
    KK = Am#Am + Bm#Bm
    pers = max(abs(eigenvalues(KK)))
    st_local("xv_ll", strofreal(ll, "%21.15g"))
    st_local("xv_conv", strofreal(conv))
    st_local("xv_N", strofreal(B.N))
    st_local("xv_T", strofreal(B.T))
    st_local("xv_nobs", strofreal(B.nobs))
    st_local("xv_pers", strofreal(pers, "%21.15g"))
}

/* ===================================================================== */
/*  Cross-sectional dependence diagnostics for standardized residuals    */
/* ===================================================================== */

real rowvector xv_cdstats(real matrix Z, real rowvector w)
{
    real scalar N, i, j, Tij, rho, s1, sLM, sLMs, sw, np, sabs
    real colvector cm, xi, xj
    N = cols(Z)
    s1 = 0; sLM = 0; sLMs = 0; sw = 0; np = 0; sabs = 0
    for (i=1; i<N; i++) {
        for (j=i+1; j<=N; j++) {
            cm = (Z[., i]:<.) :& (Z[., j]:<.)
            Tij = sum(cm)
            if (Tij<3) continue
            xi = select(Z[., i], cm); xj = select(Z[., j], cm)
            xi = xi :- mean(xi); xj = xj :- mean(xj)
            rho = sum(xi:*xj)/sqrt(sum(xi:^2)*sum(xj:^2))
            if (rho>=.) continue
            s1   = s1 + sqrt(Tij)*rho
            sLM  = sLM + Tij*rho^2
            sLMs = sLMs + Tij*rho^2 - 1
            sw   = sw + sqrt(Tij)*rho*w[i]*w[j]
            sabs = sabs + abs(rho)
            np   = np + 1
        }
    }
    if (np==0) return(J(1, 6, .))
    return((s1/sqrt(np), sLM, sLMs/sqrt(np), sw/sqrt(np), sabs/np, np))
}

real colvector xv_archlm(real matrix Z, real scalar q, real scalar ca)
{
    real matrix U, Xu, Xr, Xl, Cl
    real colvector lm, ub, y, ok, r, cn
    real scalar N, T, i, l, n, rssu, rssr, tss
    U = Z:^2
    N = cols(U); T = rows(U)
    lm = J(N, 1, .)
    cn = rowsum(U:<.)
    ub = rowsum(editmissing(U, 0)):/editvalue(cn, 0, .)
    for (i=1; i<=N; i++) {
        Xl = J(T, q, .)
        for (l=1; l<=q; l++) Xl[|(l+1), (l) \ (T), (l)|] = U[|(1), (i) \ (T-l), (i)|]
        Cl = J(T, 0, .)
        if (ca) {
            Cl = ub
            for (l=1; l<=q; l++) Cl = Cl, (J(l, 1, .) \ ub[|(1) \ (T-l)|])
        }
        y  = U[., i]
        ok = (rowmissing((y, Xl, Cl)):==0)
        n  = sum(ok)
        if (n < 3*q + 10) continue
        Xu = select((J(T, 1, 1), Cl, Xl), ok)
        Xr = select((J(T, 1, 1), Cl), ok)
        y  = select(y, ok)
        r  = y - Xu*(invsym(cross(Xu, Xu))*cross(Xu, y))
        rssu = r'*r
        r  = y - Xr*(invsym(cross(Xr, Xr))*cross(Xr, y))
        rssr = r'*r
        if (ca) lm[i] = n*(rssr - rssu)/rssr
        else {
            tss = sum((y :- mean(y)):^2)
            lm[i] = n*(tss - rssu)/tss
        }
    }
    return(lm)
}

real scalar xv_zbar(real colvector lm, real scalar q)
{
    real colvector v
    v = select(lm, lm:<.)
    if (rows(v)==0) return(.)
    return(sqrt(rows(v))*(mean(v) - q)/sqrt(2*q))
}

void xv_cdtests(string scalar zvar, string scalar ivar, string scalar tvar,
                string scalar touse, real scalar q, real scalar reps, string scalar rmat)
{
    real colvector iv, tv, idx, z, lm, lmca, lmb
    real matrix Z, Zb, out
    real rowvector w, c1, c2
    real scalar N, T, n, r, zb, zbca, cnt, zbr
    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    z  = st_data(., zvar, touse)
    n = rows(iv); N = max(iv); T = max(tv)
    idx = (iv:-1)*T + tv
    Z = J(T*N, 1, .); Z[idx] = z; Z = colshape(Z, T)'
    w = (runiform(1, N):<.5)*2 :- 1
    c1 = xv_cdstats(Z, w)
    c2 = xv_cdstats(Z:^2 :- 1, w)
    lm = xv_archlm(Z, q, 0)
    lmca = xv_archlm(Z, q, 1)
    zb = xv_zbar(lm, q)
    zbca = xv_zbar(lmca, q)
    cnt = 0; zbr = 0
    if (reps>0 & zb<.) {
        for (r=1; r<=reps; r++) {
            Zb = Z[ceil(runiform(T, 1)*T),.]
            lmb = xv_archlm(Zb, q, 0)
            if (xv_zbar(lmb, q) >= zb) cnt = cnt + 1
            zbr = zbr + 1
        }
    }
    out = c1 \ c2
    st_matrix(rmat, out)
    st_local("xv_zbar", strofreal(zb, "%21.15g"))
    st_local("xv_zbarca", strofreal(zbca, "%21.15g"))
    st_local("xv_zbarp", strofreal((zbr>0 ? (cnt+1)/(zbr+1) : .), "%21.15g"))
    st_local("xv_nlm", strofreal(sum(lm:<.)))
    st_local("xv_nlmca", strofreal(sum(lmca:<.)))
    st_local("xv_lmrej", strofreal(sum(chi2tail(q, select(lm, lm:<.)):<.05)))
    st_local("xv_N", strofreal(N))
    st_local("xv_T", strofreal(T))
}

/* ===================================================================== */
/*  Forecast evaluation: losses, panel Diebold-Mariano, VaR backtests    */
/* ===================================================================== */

real scalar xv_nwvar(real colvector s, real scalar L)
{
    real colvector u
    real scalar n, v, l
    u = s :- mean(s); n = rows(u)
    v = cross(u, u)/n
    for (l=1; l<=L; l++) {
        if (l>=n) break
        v = v + 2*(1 - l/(L+1))*cross(u[|(l+1) \ (n)|], u[|(1) \ (n-l)|])/n
    }
    return(v)
}

real colvector xv_tmean(real colvector x, real colvector t)
{
    real colvector ut, out
    real scalar k
    ut = uniqrows(t)
    out = J(rows(ut), 1, .)
    for (k=1; k<=rows(ut); k++) out[k] = mean(select(x, t:==ut[k]))
    return(out)
}

void xv_losses(string scalar f1, string scalar f2, string scalar proxy, string scalar ivar,
               string scalar tvar, string scalar touse, real scalar dkl, string scalar rmat)
{
    real colvector a, b, y, iv, tv, m1, m2, q1, q2, d, dt, ui, sel
    real matrix out
    real scalar two, j, s, nrej_m, nrej_q, i, tt, nui
    two = (f2!="")
    a  = st_data(., f1, touse)
    y  = st_data(., proxy, touse)
    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    m1 = (y - a):^2
    q1 = ln(a) + y:/a
    out = (mean(m1), mean(q1))
    if (two) {
        b  = st_data(., f2, touse)
        m2 = (y - b):^2
        q2 = ln(b) + y:/b
        out = out \ (mean(m2), mean(q2))
        /* panel DM on MSE and on QLIKE: time-averaged differential, HAC over time */
        for (j=1; j<=2; j++) {
            d  = (j==1 ? m1 - m2 : q1 - q2)
            dt = xv_tmean(d, tv)
            s  = mean(dt)/sqrt(xv_nwvar(dt, dkl)/rows(dt))
            out = out \ (s, 2*normal(-abs(s)))
        }
        /* unit-by-unit DM rejections at 5% */
        ui = uniqrows(iv); nrej_m = 0; nrej_q = 0; nui = 0
        for (i=1; i<=rows(ui); i++) {
            sel = (iv:==ui[i])
            if (sum(sel)<10) continue
            nui = nui + 1
            d = select(m1 - m2, sel)
            tt = mean(d)/sqrt(xv_nwvar(d, dkl)/rows(d))
            if (abs(tt)>1.96 & tt<.) nrej_m = nrej_m + 1
            d = select(q1 - q2, sel)
            tt = mean(d)/sqrt(xv_nwvar(d, dkl)/rows(d))
            if (abs(tt)>1.96 & tt<.) nrej_q = nrej_q + 1
        }
        out = out \ (nrej_m, nrej_q) \ (nui, nui)
    }
    st_matrix(rmat, out)
}

real scalar xv_xlny(real scalar x, real scalar y)
{
    if (x==0) return(0)
    return(x*ln(y))
}

void xv_varbt(string scalar ret, string scalar vv, string scalar ivar, string scalar tvar,
              string scalar touse, real scalar al, real scalar dkl, string scalar rmat)
{
    real colvector r, v, iv, tv, ui, h, hi, ht
    real matrix out
    real scalar i, n, x, ph, luc, lind, n00, n01, n10, n11, p01, p11, p2, t, s
    real scalar suc, sind, Nu
    r  = st_data(., ret, touse); v = st_data(., vv, touse)
    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    h  = (r:<v)
    ui = uniqrows(iv)
    out = J(0, 7, .)
    suc = 0; sind = 0; Nu = 0
    for (i=1; i<=rows(ui); i++) {
        hi = select(h, iv:==ui[i])
        n = rows(hi); x = sum(hi)
        if (n<10) continue
        ph = x/n
        luc = -2*(xv_xlny(n-x, 1-al) + xv_xlny(x, al)) + 2*(xv_xlny(n-x, 1-ph) + xv_xlny(x, ph))
        n00 = 0; n01 = 0; n10 = 0; n11 = 0
        for (t=2; t<=n; t++) {
            if (hi[t-1]==0 & hi[t]==0) n00++
            else if (hi[t-1]==0 & hi[t]==1) n01++
            else if (hi[t-1]==1 & hi[t]==0) n10++
            else n11++
        }
        p01 = (n00+n01>0 ? n01/(n00+n01) : 0)
        p11 = (n10+n11>0 ? n11/(n10+n11) : 0)
        p2  = (n01+n11)/(n00+n01+n10+n11)
        lind = (-2*(xv_xlny(n00+n10, 1-p2) + xv_xlny(n01+n11, p2)) +
                2*(xv_xlny(n00, 1-p01) + xv_xlny(n01, p01) + xv_xlny(n10, 1-p11) + xv_xlny(n11, p11)))
        out = out \ (ui[i], n, x, ph, luc, lind, luc+lind)
        suc = suc + luc; sind = sind + lind; Nu = Nu + 1
    }
    ht = xv_tmean(h :- al, tv)
    s  = mean(ht)/sqrt(xv_nwvar(ht, dkl)/rows(ht))
    st_matrix(rmat, out)
    st_local("xv_suc", strofreal(suc, "%21.15g"))
    st_local("xv_sind", strofreal(sind, "%21.15g"))
    st_local("xv_Nu", strofreal(Nu))
    st_local("xv_hitrate", strofreal(mean(h), "%21.15g"))
    st_local("xv_zhit", strofreal(s, "%21.15g"))
}

void xv_persrun(string scalar bname, string scalar vname)
{
    struct xv_spec scalar S
    real rowvector ps
    S  = xv_get()
    ps = xv_persse(S, st_matrix(bname), st_matrix(vname))
    st_local("xv_pers",  strofreal(ps[1], "%21.15g"))
    st_local("xv_perse", strofreal(ps[2], "%21.15g"))
}

void xv_fillfc(string scalar fmat, string scalar idsmat, string scalar idvar,
               string scalar stepvar, string scalar newvar, string scalar touse)
{
    real matrix F
    real colvector ids, iv, st, out
    real scalar n, r, j
    F   = st_matrix(fmat)
    ids = st_matrix(idsmat)
    iv  = st_data(., idvar, touse)
    st  = st_data(., stepvar, touse)
    out = J(rows(iv), 1, .)
    for (n=1; n<=rows(iv); n++) {
        r = selectindex(ids:==iv[n])
        if (rows(r)==0) continue
        j = st[n]
        if (j>=1 & j<=cols(F)) out[n] = F[r[1], j]
    }
    st_store(., newvar, touse, out)
}

/* ===================================================================== */
/*  Version 1.1 additions                                                */
/* ===================================================================== */

/* conditional-mean and variance-intercept matrices */
real matrix xv_meanmat(struct xv_spec scalar S, struct xv_par scalar P)
{
    real matrix M
    real scalar k
    M = J(S.T, S.N, P.cons)
    for (k=1; k<=S.kx; k++) M = M + P.b[k]*xv_blk(S.X, k, S.N)
    return(M)
}

real matrix xv_ommat(struct xv_spec scalar S, struct xv_par scalar P)
{
    real matrix Om
    real colvector xk, phiw
    real scalar j, k, K
    Om = J(S.T, 1, P.w)
    for (k=1; k<=S.kz; k++) Om = Om + P.d[k]*xv_blk(S.Z, k, S.N)
    if (S.model==7) {
        K = S.mK
        xk = (1::K)/(K+1)
        phiw = (xk:^(P.w1-1)):*((1:-xk):^(P.w2-1))
        phiw = phiw/sum(phiw)
        for (j=1; j<=S.mJ; j++) {
            for (k=1; k<=K; k++) Om = Om + P.theta[j]*phiw[k]*xv_blk(S.MV, (j-1)*K+k, S.N)
        }
    }
    return(Om)
}

/* standardized residuals (missing where inactive), each unit rescaled to mean 0, var 1 */
real matrix xv_stdz(real matrix Zin, real matrix A)
{
    real matrix Z
    real scalar i, m, sd
    real colvector zi
    Z = Zin:/A
    for (i=1; i<=cols(Z); i++) {
        zi = select(Z[., i], Z[., i]:<.)
        if (rows(zi)<3) continue
        m = mean(zi); sd = sqrt(variance(zi))
        if (sd>0) Z[., i] = (Z[., i]:-m):/sd
    }
    return(Z)
}

real matrix xv_rowdraw(real matrix Zr, real colvector idx)
{
    real matrix D
    real colvector miss, zi
    real scalar i
    D = Zr[idx,.]
    for (i=1; i<=cols(D); i++) {
        miss = selectindex(D[., i]:>=.)
        if (rows(miss)==0) continue
        zi = select(Zr[., i], Zr[., i]:<.)
        if (rows(zi)==0) {
            D[miss, i] = rnormal(rows(miss), 1, 0, 1)
            continue
        }
        D[miss, i] = zi[ceil(runiform(rows(miss), 1)*rows(zi))]
    }
    return(D)
}

real matrix xv_colsel(real matrix M, real colvector idx, real scalar N, real scalar nb)
{
    real matrix out
    real scalar b
    out = J(rows(M), 0, .)
    for (b=1; b<=nb; b++) out = out, M[., (b-1)*N :+ idx']
    return(out)
}

/* resample whole panels (cluster / panel bootstrap) */
struct xv_spec scalar xv_unitsel(struct xv_spec scalar S, real colvector idx)
{
    struct xv_spec scalar Sb
    Sb = S
    Sb.Y  = S.Y[., idx];  Sb.A = S.A[., idx]
    Sb.X  = xv_colsel(S.X, idx, S.N, S.kx)
    Sb.Z  = xv_colsel(S.Z, idx, S.N, S.kz)
    Sb.MV = xv_colsel(S.MV, idx, S.N, S.mJ*S.mK)
    Sb.ST = S.ST[., idx]; Sb.LX = S.LX[., idx]
    Sb.hb = S.hb[idx];   Sb.lxbar = S.lxbar[idx]; Sb.ids = S.ids[idx]
    Sb.nobs = sum(Sb.A)
    return(Sb)
}

/* ---------------------------------------------------------------------
   Resampling indices for the residual bootstrap.
   scheme 1 = iid dates, 2 = moving blocks of dates (length blen, default
   T^(1/3)), 3 = wild (dates kept in order; signs flipped by the caller).
   Dates are always drawn jointly for all panels, which keeps the
   contemporaneous cross-sectional dependence of the shocks.
   --------------------------------------------------------------------- */
real colvector xv_bootidx(real scalar n, real scalar T, real scalar scheme,
                          real scalar blen)
{
    real colvector idx, st
    real scalar L, nb, j
    if (scheme==3) {
        idx = (1::n)
        idx = idx :- T*floor((idx :- 1)/T)
        return(idx)
    }
    if (scheme==2) {
        L = blen
        if (L<1 | L>=.) L = max((1, round(T^(1/3))))
        if (L>T) L = T
        nb = ceil(n/L)
        st = ceil(runiform(nb, 1)*(T-L+1))
        idx = J(0, 1, .)
        for (j=1; j<=nb; j++) {
            idx = idx \ (st[j]::(st[j]+L-1))
        }
        return(idx[|(1) \ (n)|])
    }
    return(ceil(runiform(n, 1)*T))
}

/* winsorize standardized residuals at +/- c (missing values left alone) */
real matrix xv_winsor(real matrix Z, real scalar c)
{
    real matrix W
    real scalar i, t
    W = Z
    for (i=1; i<=cols(W); i++) {
        for (t=1; t<=rows(W); t++) {
            if (W[t, i]<.) {
                if (W[t, i]>c) W[t, i] = c
                else if (W[t, i]<(-c)) W[t, i] = -c
            }
        }
    }
    return(W)
}

/* standardized shocks used for resampling: z = e/sqrt(h), re-centred and
   rescaled to mean 0 and variance 1 in every panel, optionally winsorized
   (and then standardized again) */
real matrix xv_bootz(struct xv_spec scalar S, real matrix E, real matrix H,
                     real scalar wc)
{
    real matrix Zr
    Zr = xv_stdz(E:/sqrt(H), S.A)
    if (wc>0 & wc<.) {
        Zr = xv_winsor(Zr, wc)
        Zr = xv_stdz(Zr, S.A)
    }
    return(Zr)
}

real matrix xv_bootu(struct xv_spec scalar S, struct xv_par scalar P,
                     real matrix E, real matrix H, real scalar wc)
{
    real matrix Ur
    Ur = J(S.T, S.N, .)
    if (S.model==8) {
        Ur = ((((S.LX :- P.xi) - P.fphi*ln(H)) - P.tau1*(E:/sqrt(H))) - P.tau2*((E:^2):/H :- 1))
        Ur = xv_stdz(Ur, S.A)
        if (wc>0 & wc<.) {
            Ur = xv_winsor(Ur, wc)
            Ur = xv_stdz(Ur, S.A)
        }
    }
    return(Ur)
}

/* one residual-bootstrap data set.  The variance recursion starts from the
   same backcast (sample variance) the estimator uses; the mean equation is
   rebuilt (constant or fixed effects, regressors, in-mean term) and the
   bootstrap backcast for the refit is recomputed from the bootstrap shocks. */
real scalar xv_bootdata(struct xv_spec scalar S, real rowvector b, real matrix Zr,
                        real matrix Ur, real matrix Ys, real matrix LXs,
                        real colvector hbs, real scalar scheme, real scalar blen)
{
    struct xv_spec scalar Sb
    struct xv_par scalar P
    real matrix E, H, L, G
    real colvector idx, sg, den
    P   = xv_unpack(S, b)
    idx = xv_bootidx(S.T, S.T, scheme, blen)
    Sb  = S
    Sb.simT0 = 0
    Sb.simmode = 1
    Sb.D = xv_rowdraw(Zr, idx)
    if (S.model==8) Sb.D2 = xv_rowdraw(Ur, idx)
    else Sb.D2 = J(S.T, S.N, 0)
    if (scheme==3) {
        sg = ((runiform(S.T, 1):<.5)*2) :- 1
        Sb.D = Sb.D:*sg
        Sb.D2 = Sb.D2:*sg
    }
    if (xv_filter(Sb, b, E, H, L)==0) return(0)
    G = J(S.T, S.N, 0)
    if (S.inmean==1)      G = H
    else if (S.inmean==2) G = sqrt(H)
    else if (S.inmean==3) G = ln(H)
    Ys  = editmissing(((xv_meanmat(S, P) + P.lam*G) + E):*S.A, 0)
    LXs = editmissing(Sb.LX:*S.A, 0)
    den = colsum(S.A)'
    hbs = colsum(editmissing((E:^2):*S.A, 0))'
    hbs = hbs:/editvalue(den, 0, 1)
    return(1)
}

void xv_bootvce(struct xv_spec scalar S, real rowvector bh, real matrix Hs,
                real scalar btype, real scalar reps, real scalar lev,
                real matrix V, real scalar psb)
{
    struct xv_spec scalar Sb
    struct xv_par scalar P
    real matrix E, H, L, Zr, Ur, Ys, LXs, B, Dv, Vb, Hi, ci, cb
    real colvector idx, persd, cs, hbs
    real rowvector bb, st
    real scalar r, rc, ll, conv, k, nb, j, o1, i, a, ps, nfail, nns, p0, z0
    real scalar scheme, blen, wc

    scheme = strtoreal(st_local("xv_bscheme"))
    if (scheme>=.) scheme = 1
    blen = strtoreal(st_local("xv_blen"))
    if (blen>=.) blen = 0
    wc = strtoreal(st_local("xv_bwins"))
    if (wc>=.) wc = 0

    k = cols(bh)
    P = xv_unpack(S, bh)
    if (xv_filter(S, bh, E, H, L)==0) _error(498, "bootstrap: estimates inadmissible")
    Zr = xv_bootz(S, E, H, wc)
    Ur = xv_bootu(S, P, E, H, wc)
    B = J(0, k, .)
    persd = J(0, 1, .)
    nfail = 0
    nns = 0
    o1 = S.kx + S.mcons + (S.inmean>0) + S.kz + 1
    for (r=1; r<=reps; r++) {
        if (btype==1) {
            Sb = S
            if (xv_bootdata(S, bh, Zr, Ur, Ys, LXs, hbs, scheme, blen)==0) {
                nfail = nfail + 1
                continue
            }
            Sb.Y = Ys
            Sb.hb = hbs
            for (i=1; i<=S.N; i++) {
                if (Sb.hb[i]<=0 | Sb.hb[i]>=.) Sb.hb[i] = S.hb[i]
            }
            if (S.model==8) {
                Sb.LX = LXs
                for (i=1; i<=S.N; i++) {
                    Sb.lxbar[i] = sum(S.A[., i]:*LXs[., i])/max((sum(S.A[., i]), 1))
                }
            }
            st = bh
        }
        else {
            idx = ceil(runiform(S.N, 1)*S.N)
            Sb  = xv_unitsel(S, idx)
            st  = bh
            if (S.vfe) st[|(o1) \ (o1+S.N-1)|] = bh[o1 :+ idx' :- 1]
        }
        rc = xv_optboot(Sb, st, bb, ll, conv)
        if (rc!=0 | conv!=1 | hasmissing(bb)) {
            nfail = nfail + 1
            continue
        }
        /* stationarity screen: discard explosive or unit-root draws */
        ps = xv_pers(Sb, bb)
        if (ps<. & ps>=1) {
            nns = nns + 1
            continue
        }
        B = B \ bb
        persd = persd \ ps
    }
    nb = rows(B)
    st_local("xv_nfail", strofreal(nfail))
    st_local("xv_nnonstat", strofreal(nns))
    if (nb<10) _error(430, "bootstrap: fewer than 10 usable replications (" +
        strofreal(nfail) + " failed refits, " + strofreal(nns) + " non-stationary draws)")
    Dv = B :- mean(B)
    Vb = cross(Dv, Dv)/(nb-1)
    if (btype==2 & S.vfe) {
        /* panel identities change across unit-bootstrap draws: keep OIM for unit intercepts */
        Hi = invsym(-Hs)
        Vb[|(o1), (1) \ (o1+S.N-1), (k)|] = J(S.N, k, 0)
        Vb[|(1), (o1) \ (k), (o1+S.N-1)|] = J(k, S.N, 0)
        Vb[|(o1), (o1) \ (o1+S.N-1), (o1+S.N-1)|] = Hi[|(o1), (o1) \ (o1+S.N-1), (o1+S.N-1)|]
    }
    V = Vb
    a = (100-lev)/200
    ci = J(2, k, .)
    cb = J(2, k, .)
    for (j=1; j<=k; j++) {
        cs = B[., j]
        ci[1, j] = xv_quant(cs, a)
        ci[2, j] = xv_quant(cs, 1-a)
        /* bias-corrected percentile interval (Efron 1981) */
        p0 = mean(cs:<bh[j])
        if (p0>0 & p0<1) {
            z0 = invnormal(p0)
            cb[1, j] = xv_quant(cs, normal(2*z0 + invnormal(a)))
            cb[2, j] = xv_quant(cs, normal(2*z0 + invnormal(1-a)))
        }
    }
    st_matrix(st_local("xv_bcimat"), ci)
    st_matrix(st_local("xv_bcbcmat"), cb)
    st_matrix(st_local("xv_bbiasmat"), mean(B) - bh)
    st_matrix(st_local("xv_bdrawmat"), B)
    st_local("xv_nreps", strofreal(nb))
    persd = select(persd, persd:<.)
    psb = (rows(persd)>2 ? sqrt(variance(persd)) : .)
}

/* Refit used inside the bootstrap.  The start is the full-sample estimate,
   so BHHH (outer product of the numerical scores: about k likelihood
   evaluations per iteration, against about k^2 for Newton-Raphson with a
   numerical Hessian) converges in a few iterations; BFGS is the fallback. */
real scalar xv_optboot(struct xv_spec scalar S, real rowvector p0, real rowvector bh,
                       real scalar ll, real scalar conv)
{
    transmorphic O
    real scalar rc
    O = xv_oinit(S, p0, "bhhh")
    optimize_init_conv_maxiter(O, 100)
    rc = _optimize(O)
    if (rc==0) {
        bh = optimize_result_params(O)
        ll = optimize_result_value(O)
        conv = optimize_result_converged(O)
        if (conv==1) return(0)
    }
    O = xv_oinit(S, p0, "bfgs")
    optimize_init_conv_maxiter(O, 200)
    rc = _optimize(O)
    if (rc) return(rc)
    bh = optimize_result_params(O)
    ll = optimize_result_value(O)
    conv = optimize_result_converged(O)
    return(0)
}

/* m side-by-side copies of every panel (used to simulate m forecast paths
   in a single pass of the filter) */
struct xv_spec scalar xv_repl(struct xv_spec scalar S, real scalar m)
{
    struct xv_spec scalar Sr
    real colvector idx
    idx = J(m, 1, (1::S.N))
    Sr = xv_unitsel(S, idx)
    Sr.N = rows(idx)
    if (rows(S.W)>0) Sr.W = I(m)#S.W
    Sr.ymu = J(1, m, S.ymu)
    Sr.D = J(0, 0, .)
    Sr.D2 = J(0, 0, .)
    return(Sr)
}

/* coefficient vector for the replicated panels: unit intercepts copied */
real rowvector xv_bexp(struct xv_spec scalar S, real rowvector b, real colvector idx)
{
    real rowvector out
    real scalar o1, k
    if (!S.vfe) return(b)
    o1 = S.kx + S.mcons + (S.inmean>0) + S.kz + 1
    k = cols(b)
    out = J(1, 0, .)
    if (o1>1) out = b[|(1) \ (o1-1)|]
    out = out, b[o1 :+ (idx' :- 1)]
    if (o1+S.N<=k) out = out, b[|(o1+S.N) \ (k)|]
    return(out)
}

/* ---------------------------------------------------------------------
   Bootstrap forecast intervals (Pascual, Romo and Ruiz 2006).
   For every bootstrap parameter draw b* the variance recursion is run on
   the ORIGINAL data up to T, so that h(T+1)* is anchored to the observed
   history; paths are then simulated forward with resampled standardized
   shocks.  All paths of one draw are simulated in a single pass of the
   filter by placing them side by side as copies of the panels.
   Output (N x steps each): mean h, lower/upper quantile of h, lower/upper
   quantile of y, VaR(alpha) and expected shortfall of y.
   --------------------------------------------------------------------- */
void xv_prr(string scalar bname, string scalar dname, real scalar steps,
            real scalar paths, real scalar lev, real scalar al,
            real scalar scheme, real scalar blen, real scalar wc,
            string scalar fnames)
{
    struct xv_spec scalar S, Sr, Sf
    struct xv_par scalar P, Pd
    real matrix E, H, L, Bd, Zr, Ur, HS, YS, Mb, Gb, Yb, Dn, Du, Hf, Yf
    real matrix R1, R2, R3, R4, R5, R6, R7
    real rowvector b, bb, bx
    real colvector idx, ridx, hc, yc, tl
    real scalar T0, N, NR, r, k, c, i, s, nd, row, a, sch, v
    string rowvector fn

    S  = xv_get()
    b  = st_matrix(bname)
    Bd = st_matrix(dname)
    fn = tokens(fnames)
    if (cols(fn)!=7) _error(198, "xv_prr: seven result names required")
    if (cols(Bd)!=cols(b)) _error(503, "bootstrap draws do not match the coefficient vector")
    T0 = S.T
    N  = S.N
    NR = N*paths
    P  = xv_unpack(S, b)
    if (xv_filter(S, b, E, H, L)==0) _error(498, "estimates inadmissible for this sample")
    Zr = xv_bootz(S, E, H, wc)
    Ur = xv_bootu(S, P, E, H, wc)
    ridx = J(paths, 1, (1::N))
    Sr = xv_repl(S, paths)
    Sf = xv_extend(Sr, steps)
    Sf.simmode = 1
    sch = scheme
    if (sch==3) sch = 1
    nd = rows(Bd)
    HS = J(nd*paths, N*steps, .)
    YS = J(nd*paths, N*steps, .)
    row = 0
    for (r=1; r<=nd; r++) {
        bb = Bd[r,.]
        if (hasmissing(bb)) continue
        bx = xv_bexp(S, bb, ridx)
        Pd = xv_unpack(Sf, bx)
        Dn = J(steps, 0, .)
        Du = J(steps, 0, .)
        for (k=1; k<=paths; k++) {
            idx = xv_bootidx(steps, T0, sch, blen)
            Dn = Dn, xv_rowdraw(Zr, idx)
            if (S.model==8) Du = Du, xv_rowdraw(Ur, idx)
        }
        Sf.D = J(T0, NR, 0) \ Dn
        if (S.model==8) Sf.D2 = J(T0, NR, 0) \ Du
        else Sf.D2 = J(T0+steps, NR, 0)
        if (xv_filter(Sf, bx, E, H, L)==0) continue
        Mb = xv_meanmat(Sf, Pd)
        Gb = J(T0+steps, NR, 0)
        if (Sf.inmean==1)      Gb = H
        else if (Sf.inmean==2) Gb = sqrt(H)
        else if (Sf.inmean==3) Gb = ln(H)
        Yb = ((Mb :+ Sf.ymu) + Pd.lam*Gb) + E
        Hf = H[|(T0+1), (1) \ (T0+steps), (NR)|]
        Yf = Yb[|(T0+1), (1) \ (T0+steps), (NR)|]
        for (k=1; k<=paths; k++) {
            row = row + 1
            HS[row,.] = (vec((Hf[|(1), ((k-1)*N+1) \ (steps), (k*N)|])'))'
            YS[row,.] = (vec((Yf[|(1), ((k-1)*N+1) \ (steps), (k*N)|])'))'
        }
    }
    if (row<10) _error(430, "bootstrap forecast: fewer than 10 simulated paths succeeded")
    HS = HS[|(1), (1) \ (row), (N*steps)|]
    YS = YS[|(1), (1) \ (row), (N*steps)|]
    a = (100-lev)/200
    R1 = J(N, steps, .)
    R2 = R1
    R3 = R1
    R4 = R1
    R5 = R1
    R6 = R1
    R7 = R1
    for (s=1; s<=steps; s++) {
        for (i=1; i<=N; i++) {
            c = (s-1)*N + i
            hc = select(HS[., c], HS[., c]:<.)
            yc = select(YS[., c], YS[., c]:<.)
            if (rows(hc)==0 | rows(yc)==0) continue
            R1[i, s] = mean(hc)
            R2[i, s] = xv_quant(hc, a)
            R3[i, s] = xv_quant(hc, 1-a)
            R4[i, s] = xv_quant(yc, a)
            R5[i, s] = xv_quant(yc, 1-a)
            v = xv_quant(yc, al)
            R6[i, s] = v
            tl = select(yc, yc:<=v)
            if (rows(tl)>0) R7[i, s] = mean(tl)
        }
    }
    st_matrix(fn[1], R1)
    st_matrix(fn[2], R2)
    st_matrix(fn[3], R3)
    st_matrix(fn[4], R4)
    st_matrix(fn[5], R5)
    st_matrix(fn[6], R6)
    st_matrix(fn[7], R7)
    st_matrix(st_local("xv_idsmat"), S.ids)
    st_local("xv_prrn", strofreal(row))
    st_local("xv_prrd", strofreal(nd))
}

/* ===================================================================== */
/*  Information criteria helper (k, ll, n)                               */
/* ===================================================================== */

real rowvector xv_ic(real scalar ll, real scalar k, real scalar n)
{
    return((-2*ll + 2*k, -2*ll + k*ln(n), -2*ll + 2*k*ln(ln(n))))
}

/* ===================================================================== */
/*  News impact curve with delta-method bands                            */
/* ===================================================================== */

real rowvector xv_nicf(struct xv_spec scalar S, real rowvector b, real colvector eg,
                       real scalar hbar, real scalar ombar)
{
    struct xv_par scalar P
    real colvector h, zz, F, s, lam
    real scalar Ez, df, K
    P = xv_unpack(S, b)
    zz = eg/sqrt(hbar)
    df = P.df
    Ez = (S.dist==2 ? sqrt(df-2)*exp(lngamma((df-1)/2)-lngamma(df/2))/sqrt(pi()) : sqrt(2/pi()))
    if (S.model==1 | S.model==2) {
        h = exp(ombar) :+ P.a[1]*eg:^2 :+ (sum(P.a) - P.a[1] + sum(P.bg) + P.rA + P.rG)*hbar
        if (S.model==2) h = h + P.gam*(eg:^2):*(eg:<0)
    }
    else if (S.model==3) {
        h = exp(((ombar :+ P.a*(abs(zz):-Ez)) + P.gam*zz) :+ P.bg*ln(hbar))
    }
    else if (S.model==4) {
        h = (exp(ombar) :+ P.a*(abs(eg) - P.gam*eg):^P.delta :+ P.bg*hbar^(P.delta/2)):^(2/P.delta)
    }
    else if (S.model==5) {
        if (S.stuser) s = J(rows(eg), 1, 0)
        else s = zz
        if (S.stform==1)      F = 1:/(1:+exp(-P.kap*(s:-P.c)))
        else if (S.stform==2) F = 1:-exp(-P.kap*((s:-P.c):^2))
        else                  F = (s:<=P.c)
        h = exp(ombar :+ P.psi*F) + (P.a:+P.gF*F):*(eg:^2) + (P.bg:+P.bF*F)*hbar
    }
    else if (S.model==6) {
        K = S.figK
        lam = xv_figlam(P.phi, P.fd, P.bg, K)
        h = exp(ombar)/(1-P.bg) :+ lam[1]*eg:^2 :+ (sum(lam) - lam[1])*hbar
    }
    else if (S.model==7) {
        h = exp(ombar)*((1-P.a-P.bg) :+ P.a*eg:^2/exp(ombar) :+ P.bg)
    }
    else {
        h = exp(ombar :+ P.bg*ln(hbar) :+ P.gam*(P.xi :+ P.fphi*ln(hbar) :+ P.tau1*zz :+ P.tau2*(zz:^2:-1)))
    }
    return(h')
}

void xv_nic(string scalar bname, string scalar vname, real scalar ng, real scalar rng,
            string scalar rmat)
{
    struct xv_spec scalar S
    struct xv_par scalar P
    real rowvector b, f0, bp, bm
    real matrix V, Jm, E, H, L, Om
    real colvector eg, se, a
    real scalar hbar, ombar, j, h
    S = xv_get()
    b = st_matrix(bname); V = st_matrix(vname)
    if (xv_filter(S, b, E, H, L)==0) _error(498, "estimates inadmissible")
    a = vec(S.A)
    hbar  = mean(select(vec(H), a))
    P = xv_unpack(S, b)
    Om = xv_ommat(S, P)
    ombar = mean(select(vec(Om), a))
    eg = rng*sqrt(hbar)*((0::ng-1)/(ng-1)*2 :- 1)
    f0 = xv_nicf(S, b, eg, hbar, ombar)
    Jm = J(ng, cols(b), 0)
    for (j=1; j<=cols(b); j++) {
        h = 1e-5*(abs(b[j]) + 1e-2)
        bp = b; bp[j] = b[j] + h
        bm = b; bm[j] = b[j] - h
        Jm[., j] = ((xv_nicf(S, bp, eg, hbar, ombar) - xv_nicf(S, bm, eg, hbar, ombar))/(2*h))'
    }
    se = sqrt(diagonal(Jm*V*Jm'))
    st_matrix(rmat, (eg/sqrt(hbar), eg, f0', se))
    st_matrixcolstripe(rmat, (J(4, 1, ""), ("zshock" \ "shock" \ "h" \ "se")))
    st_local("xv_hbar", strofreal(hbar, "%21.15g"))
}

/* ===================================================================== */
/*  Decay of a variance shock (normalised impulse response)              */
/* ===================================================================== */

void xv_decay(string scalar bname, real scalar K, string scalar rmat)
{
    struct xv_spec scalar S
    struct xv_par scalar P
    real rowvector b
    real colvector r, lam
    real scalar k, j, pers
    S = xv_get(); b = st_matrix(bname)
    P = xv_unpack(S, b)
    r = J(K, 1, .)
    if (S.model==6) {
        lam = xv_figlam(P.phi, P.fd, P.bg, max((K, 2)))
        r[1] = lam[1]
        for (k=2; k<=K; k++) {
            r[k] = lam[k]
            for (j=1; j<k; j++) r[k] = r[k] + lam[j]*r[k-j]
        }
        r = r/r[1]
    }
    else {
        pers = xv_pers(S, b)
        for (k=1; k<=K; k++) r[k] = pers^(k-1)
    }
    st_matrix(rmat, ((1::K), r))
    st_matrixcolstripe(rmat, (J(2, 1, ""), ("h" \ "response")))
}

/* ===================================================================== */
/*  Panel Nyblom-Hansen parameter-stability test                         */
/* ===================================================================== */

real matrix xv_bbint(real scalar sims, real scalar m, real scalar G)
{
    /* integrals of squared Brownian bridges: sims x m */
    real matrix out, W
    real colvector r
    real scalar s, j
    out = J(sims, m, .)
    r = (1::G)/G
    for (s=1; s<=sims; s++) {
        W = rnormal(G, m, 0, 1)/sqrt(G)
        for (j=1; j<=m; j++) {
            W[., j] = runningsum(W[., j])
            out[s, j] = mean((W[., j] - r*W[G, j]):^2)
        }
    }
    return(out)
}

void xv_nyblom(string scalar bname, real scalar sims, string scalar rmat)
{
    struct xv_spec scalar S
    real rowvector b, keep, Lj
    real matrix Sc, St, Cc, Vm, Sim, out
    real colvector uidx, tidx, pj, ok
    real scalar k, T, j, Lc, pc, o1, m
    string matrix nm
    S = xv_get(); b = st_matrix(bname)
    Sc = xv_numsc(&xv_contrib(), S, b)
    xv_obsidx(S, uidx, tidx)
    St = xv_gsum(Sc, tidx, S.T)
    ok = (rowsum(abs(St)):>0)
    St = select(St, ok)
    k = cols(b)
    keep = J(1, k, 1)
    if (S.vfe) {
        o1 = S.kx + S.mcons + (S.inmean>0) + S.kz + 1
        keep[|(o1) \ (o1+S.N-1)|] = J(1, S.N, 0)
    }
    St = select(St, keep)
    nm = select(xv_names(S)', keep)'
    m = cols(St); T = rows(St)
    Cc = J(T, m, .)
    for (j=1; j<=m; j++) Cc[., j] = runningsum(St[., j])
    Vm = cross(St, St)
    Lj = colsum(Cc:^2):/(T*diagonal(Vm)')
    Lc = sum((Cc*invsym(Vm)):*Cc)/T
    Sim = xv_bbint(sims, m, 1000)
    pj = J(m, 1, .)
    for (j=1; j<=m; j++) pj[j] = (sum(Sim[., 1]:>=Lj[j]) + 1)/(sims + 1)
    pc = (sum(rowsum(Sim):>=Lc) + 1)/(sims + 1)
    out = (Lj', pj) \ (Lc, pc)
    st_matrix(rmat, out)
    st_matrixrowstripe(rmat, (nm \ ("Joint", "all")))
    st_matrixcolstripe(rmat, (J(2, 1, ""), ("L" \ "p")))
}

/* ===================================================================== */
/*  Residual diagnostics                                                 */
/* ===================================================================== */

real scalar xv_lb(real colvector x, real scalar m)
{
    real colvector u
    real scalar n, k, d, q, rho
    u = x :- mean(x); n = rows(u)
    d = cross(u, u)
    if (d<=0 | n<=m+2) return(.)
    q = 0
    for (k=1; k<=m; k++) {
        rho = cross(u[|(k+1) \ (n)|], u[|(1) \ (n-k)|])/d
        q = q + rho^2/(n-k)
    }
    return(n*(n+2)*q)
}

real matrix xv_cluwald(real colvector y, real matrix X, real colvector g, real colvector sel)
{
    /* OLS with panel-clustered variance; Wald test that coefficients sel are zero */
    real matrix XX, Vc, M, Xi, bsel, Vs
    real colvector b, u, ug
    real scalar G, gi, n
    XX = invsym(cross(X, X))
    b  = XX*cross(X, y)
    u  = y - X*b
    ug = uniqrows(g); G = rows(ug)
    M  = J(cols(X), cols(X), 0)
    for (gi=1; gi<=G; gi++) {
        Xi = select(X, g:==ug[gi])
        M  = M + (Xi'*select(u, g:==ug[gi]))*(Xi'*select(u, g:==ug[gi]))'
    }
    n  = rows(y)
    Vc = XX*M*XX*(G/(G-1))*((n-1)/(n-cols(X)))
    bsel = select(b, sel)
    Vs = select(select(Vc, sel), sel')
    return((bsel'*invsym(Vs)*bsel, sum(sel)))
}

void xv_diag(string scalar zvar, string scalar ivar, string scalar tvar, string scalar hvars,
             string scalar touse, real scalar m, real scalar q, string scalar umat,
             string scalar pmat)
{
    real colvector iv, tv, idx, z, zi, lm, d, gr, y, sel, zl, sm, ok, e2
    real matrix Z, U, Pm, X, W, Zl, Wh, R
    real scalar N, T, n, i, ni, mu, sd, sk, ku, jb, Nv, sumjb, skp, kup, zq, zq2
    real scalar dbar, num, den, med, Fbf
    real rowvector qz, qz2
    string rowvector hv

    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    z  = st_data(., zvar, touse)
    n = rows(z); N = max(iv); T = max(tv)
    idx = (iv:-1)*T + tv
    Z = J(T*N, 1, .); Z[idx] = z; Z = colshape(Z, T)'
    lm = xv_archlm(Z, q, 0)
    U = J(N, 14, .)
    sumjb = 0; Nv = 0
    qz = J(1, 0, .); qz2 = J(1, 0, .)
    for (i=1; i<=N; i++) {
        zi = select(Z[., i], Z[., i]:<.)
        ni = rows(zi)
        if (ni<10) continue
        mu = mean(zi); sd = sqrt(mean((zi:-mu):^2))
        sk = mean((zi:-mu):^3)/sd^3
        ku = mean((zi:-mu):^4)/sd^4
        jb = ni*(sk^2/6 + (ku-3)^2/24)
        U[i,.] = (i, ni, mu, sd, sk, ku, jb, chi2tail(2, jb), xv_lb(zi, m), ., xv_lb(zi:^2, m), ., lm[i], .)
        U[i, 10] = chi2tail(m, U[i, 9]); U[i, 12] = chi2tail(m, U[i, 11]); U[i, 14] = chi2tail(q, U[i, 13])
        sumjb = sumjb + jb; Nv = Nv + 1
        if (U[i, 9]<.)  qz  = qz, U[i, 9]
        if (U[i, 11]<.) qz2 = qz2, U[i, 11]
    }
    /* pooled moments */
    mu = mean(z); sd = sqrt(mean((z:-mu):^2))
    sk = mean((z:-mu):^3)/sd^3; ku = mean((z:-mu):^4)/sd^4
    skp = sk*sqrt(n/6); kup = (ku-3)*sqrt(n/24)
    zq  = (cols(qz)>0  ? sqrt(cols(qz))*(mean(qz')  - m)/sqrt(2*m) : .)
    zq2 = (cols(qz2)>0 ? sqrt(cols(qz2))*(mean(qz2') - m)/sqrt(2*m) : .)
    Pm = J(13, 3, .)
    Pm[1,.] = (sumjb, 2*Nv, chi2tail(2*Nv, sumjb))
    Pm[2,.] = (skp, ., 2*normal(-abs(skp)))
    Pm[3,.] = (kup, ., 2*normal(-abs(kup)))
    Pm[4,.] = (skp^2 + kup^2, 2, chi2tail(2, skp^2 + kup^2))
    Pm[5,.] = (zq, ., 1-normal(zq))
    Pm[6,.] = (zq2, ., 1-normal(zq2))
    Pm[7,.] = (xv_zbar(lm, q), ., 1-normal(xv_zbar(lm, q)))

    /* Engle-Ng sign and size bias, pooled, clustered by panel */
    Zl = J(1, N, .) \ Z[|(1), (1) \ (T-1), (N)|]
    y  = vec(Z:^2); zl = vec(Zl); gr = vec(J(T, 1, (1..N)))
    ok = (y:<.) :& (zl:<.)
    y = select(y, ok); zl = select(zl, ok); gr = select(gr, ok)
    sm = (zl:<0)
    X = J(rows(y), 1, 1), sm, sm:*zl, (1:-sm):*zl
    R = xv_cluwald(y, X, gr, (0 \ 1 \ 1 \ 1))
    Pm[8,.] = (R[1, 1], 3, chi2tail(3, R[1, 1]))
    for (i=2; i<=4; i++) {
        sel = J(4, 1, 0); sel[i] = 1
        R = xv_cluwald(y, X, gr, sel)
        Pm[7+i,.] = (sign(xv_olsb(y, X, i))*sqrt(R[1, 1]), ., 2*normal(-sqrt(R[1, 1])))
    }

    /* heteroskedasticity of z^2 in chosen regressors, clustered by panel */
    hv = tokens(hvars)
    if (cols(hv)>0) {
        W = st_data(., hv, touse)
        e2 = z:^2
        ok = (rowmissing(W):==0)
        X = J(sum(ok), 1, 1), select(W, ok)
        sel = 0 \ J(cols(hv), 1, 1)
        R = xv_cluwald(select(e2, ok), X, select(iv, ok), sel)
        Pm[12,.] = (R[1, 1], cols(hv), chi2tail(cols(hv), R[1, 1]))
    }

    /* Brown-Forsythe test of equal variance of z across panels */
    num = 0; den = 0; d = J(0, 1, .); gr = J(0, 1, .)
    for (i=1; i<=N; i++) {
        zi = select(Z[., i], Z[., i]:<.)
        if (rows(zi)<3) continue
        med = xv_quant(zi, .5)
        d = d \ abs(zi:-med); gr = gr \ J(rows(zi), 1, i)
    }
    dbar = mean(d)
    for (i=1; i<=N; i++) {
        sel = (gr:==i)
        if (sum(sel)==0) continue
        num = num + sum(sel)*(mean(select(d, sel)) - dbar)^2
        den = den + sum((select(d, sel) :- mean(select(d, sel))):^2)
    }
    Fbf = (rows(d)-Nv)/(Nv-1)*num/den
    Pm[13,.] = (Fbf, Nv-1, Ftail(Nv-1, rows(d)-Nv, Fbf))
    st_local("xv_bfdf2", strofreal(rows(d)-Nv))
    st_matrix(umat, select(U, U[., 1]:<.))
    st_matrix(pmat, Pm)
    st_local("xv_N", strofreal(Nv))
    st_local("xv_n", strofreal(n))
}

real scalar xv_olsb(real colvector y, real matrix X, real scalar j)
{
    real colvector b
    b = invsym(cross(X, X))*cross(X, y)
    return(b[j])
}

/* pooled autocorrelation function of z or z^2 (average of unit ACFs) */
void xv_acf(string scalar zvar, string scalar ivar, string scalar tvar, string scalar touse,
            real scalar L, real scalar pw, string scalar rmat)
{
    real colvector iv, tv, idx, z, u, rho, cnt
    real matrix Z
    real scalar N, T, i, k, n, d, ntot
    iv = st_data(., ivar, touse); tv = st_data(., tvar, touse)
    z = st_data(., zvar, touse):^pw
    N = max(iv); T = max(tv)
    idx = (iv:-1)*T + tv
    Z = J(T*N, 1, .); Z[idx] = z; Z = colshape(Z, T)'
    rho = J(L, 1, 0); cnt = J(L, 1, 0); ntot = 0
    for (i=1; i<=N; i++) {
        u = select(Z[., i], Z[., i]:<.)
        n = rows(u)
        if (n<=L+2) continue
        u = u :- mean(u); d = cross(u, u)
        if (d<=0) continue
        ntot = ntot + n
        for (k=1; k<=L; k++) {
            rho[k] = rho[k] + cross(u[|(k+1) \ (n)|], u[|(1) \ (n-k)|])/d
            cnt[k] = cnt[k] + 1
        }
    }
    rho = rho:/cnt
    st_matrix(rmat, ((1::L), rho, J(L, 1, 1.96/sqrt(ntot))))
    st_matrixcolstripe(rmat, (J(3, 1, ""), ("lag" \ "acf" \ "band")))
}

/* marker used by _xtvol_load: defined last, so it exists only after a full load */
void xv__loaded()
{
}
end
