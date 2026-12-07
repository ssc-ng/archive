*! xtptcoint_ecengine 1.0.0  03dec2026
*! Mata engine of xtptcoint ecm, step 1: panel dynamic OLS (DOLS) of the
*! long-run relation (Bereau, Lopez-Villavicencio and Mignon 2010, eq. 12)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step-to-equation map
*   _xec_unitdata  y_it = mu_i + b'x_it + sum_{j=-lags..leads} d_ij' dx_i,t+j + e_it;
*                  the unit-specific constant and lead/lag terms are partialled
*                  out unit by unit (Frisch-Waugh), which is the DOLS regression
*                  with heterogeneous short-run dynamics
*   pooled         b = (sum_i X_i'X_i)^-1 sum_i X_i'y_i on the partialled data
*                  (Kao and Chiang 2000; Mark and Sul 2003); variance
*                  A^-1 (sum_i w_i^2 X_i'X_i) A^-1 with the long-run variance
*                  w_i^2 of unit i (Mark and Sul 2003, heterogeneous form)
*   groupmean      b = N^-1 sum_i b_i, t = N^-1/2 sum_i t_i (Pedroni 2001)
*   w_i^2          Bartlett kernel, bandwidth floor(4 (n_i/100)^(2/9))

program define xtptcoint_ecengine
    version 14.0
    mata: `0'
end

mata:

// Bartlett long-run variance of a residual vector
real scalar _xec_lrv(real colvector e)
{
    real scalar n, L, j, w, s
    n = rows(e)
    L = floor(4 * (n / 100)^(2 / 9))
    s = cross(e, e) / n
    for (j = 1; j <= L; j = j + 1) {
        w = 1 - j / (L + 1)
        s = s + 2 * w * cross(e[|j + 1 \ n|], e[|1 \ n - j|]) / n
    }
    return(s)
}

// partialled DOLS data of one unit; returns 0 if too short
real scalar _xec_unitdata(real colvector y, real matrix x, real scalar leads,
                          real scalar lags, real colvector yt, real matrix Xt)
{
    real scalar T, k, t0, t1, n, j, c
    real matrix dx, W, Q
    T = rows(y)
    k = cols(x)
    t0 = lags + 2
    t1 = T - leads
    n = t1 - t0 + 1
    if (n < k * (leads + lags + 1) + k + 6) {
        return(0)
    }
    dx = J(T, k, .)
    dx[|2, 1 \ T, k|] = x[|2, 1 \ T, k|] - x[|1, 1 \ T - 1, k|]
    W = J(n, 1, 1)
    for (j = -lags; j <= leads; j = j + 1) {
        W = W, dx[|t0 + j, 1 \ t1 + j, k|]
    }
    Q = invsym(cross(W, W))
    yt = y[|t0 \ t1|]
    Xt = x[|t0, 1 \ t1, k|]
    yt = yt - W * (Q * cross(W, yt))
    Xt = Xt - W * (Q * cross(W, Xt))
    c = 1
    return(c)
}

// vars = "idn tix y x1 ... xk"; meth 1 pooled, 2 group mean
void _xec_dols(string scalar vars, string scalar tousev, real scalar k,
               real scalar leads, real scalar lags, real scalar meth)
{
    real matrix D, info, A, B, Xt, U, XX, V, Bi
    real colvector y, yt, e, bi, tsum
    real matrix x
    real scalar N, i, ok, w2, n
    real colvector b
    st_numscalar("_xec_ok", 0)
    D = st_data(., vars, tousev)
    info = panelsetup(D[., 1], 1)
    N = rows(info)
    A = J(k, k, 0)
    B = J(k, 1, 0)
    U = J(N, 2 * k + 2, .)
    Bi = J(N, k, .)
    tsum = J(k, 1, 0)
    // pass 1: pooled moments, or unit estimates for the group mean
    for (i = 1; i <= N; i = i + 1) {
        y = D[|info[i, 1], 3 \ info[i, 2], 3|]
        x = D[|info[i, 1], 4 \ info[i, 2], 3 + k|]
        ok = _xec_unitdata(y, x, leads, lags, yt, Xt)
        if (ok == 0) {
            st_numscalar("_xec_bad", i)
            return
        }
        XX = cross(Xt, Xt)
        A = A + XX
        B = B + cross(Xt, yt)
        if (meth == 2) {
            bi = invsym(XX) * cross(Xt, yt)
            e = yt - Xt * bi
            w2 = _xec_lrv(e)
            V = w2 * invsym(XX)
            U[i, .] = (bi', sqrt(diagonal(V))', rows(yt), w2)
            tsum = tsum + bi :/ sqrt(diagonal(V))
            Bi[i, .] = bi'
        }
    }
    if (meth == 2) {
        b = mean(Bi)'
        tsum = tsum / sqrt(N)
        V = diag((b :/ tsum) :^ 2)
    }
    else {
        b = invsym(A) * B
        XX = J(k, k, 0)
        for (i = 1; i <= N; i = i + 1) {
            y = D[|info[i, 1], 3 \ info[i, 2], 3|]
            x = D[|info[i, 1], 4 \ info[i, 2], 3 + k|]
            ok = _xec_unitdata(y, x, leads, lags, yt, Xt)
            e = yt - Xt * b
            w2 = _xec_lrv(e)
            n = rows(yt)
            XX = XX + w2 * cross(Xt, Xt)
            U[i, (2 * k + 1, 2 * k + 2)] = (n, w2)
        }
        V = invsym(A) * XX * invsym(A)
    }
    st_matrix("_xec_b", b')
    st_matrix("_xec_V", (V + V') / 2)
    st_matrix("_xec_unit", U)
    st_numscalar("_xec_ok", 1)
}

// effective adjustment theta(s) = th + ths g(s) and its delta-method s.e. on a
// grid; P = (th, ths, gamma, c1[, c2]) and the covariance Vp of P;
// ft 1 logistic (m = 1, 2), 2 exponential; gamma acts on the raw q, as in xtpstr
void _xec_speed(real colvector s, real rowvector P, real matrix Vp, real scalar m,
                real scalar ft, string scalar outname)
{
    real scalar n, i, g, gam, c1, c2, h, dg_dgam, dg_dc1, dg_dc2, u
    real rowvector d
    real matrix O
    n = rows(s)
    O = J(n, 4, .)
    gam = P[3]
    c1 = P[4]
    c2 = c1
    if (m == 2) {
        c2 = P[5]
    }
    for (i = 1; i <= n; i = i + 1) {
        if (ft == 2) {
            u = (s[i] - c1) * (s[i] - c1)
            g = 1 - exp(-gam * u)
            dg_dgam = u * exp(-gam * u)
            dg_dc1 = -2 * gam * (s[i] - c1) * exp(-gam * u)
            d = (1, g, P[2] * dg_dgam, P[2] * dg_dc1)
        }
        else {
            h = s[i] - c1
            if (m == 2) {
                h = (s[i] - c1) * (s[i] - c2)
            }
            g = invlogit(gam * h)
            dg_dgam = g * (1 - g) * h
            if (m == 2) {
                dg_dc1 = -g * (1 - g) * gam * (s[i] - c2)
                dg_dc2 = -g * (1 - g) * gam * (s[i] - c1)
                d = (1, g, P[2] * dg_dgam, P[2] * dg_dc1, P[2] * dg_dc2)
            }
            else {
                dg_dc1 = -g * (1 - g) * gam
                d = (1, g, P[2] * dg_dgam, P[2] * dg_dc1)
            }
        }
        O[i, .] = (s[i], P[1] + P[2] * g, sqrt(d * Vp * d'), g)
    }
    st_matrix(outname, O)
}

end
