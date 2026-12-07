*! xtptcoint_engine 1.0.0  03dec2026
*! Mata engine for the xtptcoint package (nonlinear / threshold panel
*! unit-root and cointegration tests)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Mata functions defined in an ado-file are private to that file, so the other
* commands of the package call them through this program:
*     xtptcoint_engine _xpc_urt(...)
*
* Step -> equation map
*   _xpc_detr      deterministic terms removed by a prior LS regression on the
*                  levels (Kapetanios, Shin & Snell 2003, cases 1-3; Sollis 2009,
*                  y* = y - mu or y - a1 - a2 t)
*   _xpc_stat      model 1: KSS auxiliary regression, Ucar & Omay (2009) eq. (3)
*                  augmented as eq. (9)/(14), t-ratio of delta_i (eq. 5)
*                  model 2: Sollis (2009) auxiliary regression (19), F of
*                  H0: phi1 = phi2 = 0 (eq. 21) and t of phi2 (F_as);
*                  Emirmahmutoglu & Omay (2014) eq. (2.8)
*   _xpc_icsel     lag order by SIC/AIC from pmax down to 0 on a common sample
*                  (UO step i; EO step i)
*   _xpc_moments   E(t_i,NL), Var(t_i,NL) by stochastic simulation (UO Table 1;
*                  footnote 6 for the augmented Z_ANL)
*   _xpc_uotab     UO Table 1 moments and Tables 2-3 critical values
*   _xpc_linres    restricted (null-imposed) AR regression: UO eq. (10),
*                  EO eq. (3.2) and (3.8)
*   _xpc_gen       sieve recursion + partial sums: UO eqs. (12)-(13),
*                  EO eqs. (3.4)-(3.5); T* = 2T, first T discarded
*   _xpc_estar     ESTAR fit under phi2 = 0, EO eq. (3.7) (grid + golden search
*                  replaces the genetic algorithm; same LS optimum)
*   _xpc_genestar  EO eqs. (3.10)-(3.11)
*   _xpc_fsres     cointegration mode (Omay, Hasanov & Ucar 2014, eq. 1):
*                  first stage y_it = a_i + b'x_it + u_it, pooled within
*                  (common b, the paper) or unit by unit; also applied to
*                  every bootstrap pseudo-series (first stage re-imposed)
*   _xpc_urt       driver: statistics, moments, truncation (UO eq. 7),
*                  Z_NL (eq. 8), bootstrap (UO i-v; EO i-viii), simulated
*                  critical values

program xtptcoint_engine
    version 14.0
    if (`"`0'"' != "") {
        mata: `0'
    }
end

version 14.0
mata:

// ---------------------------------------------------------------------------
// deterministic terms: 1 none, 2 intercept (demean), 3 intercept + trend
// ---------------------------------------------------------------------------
real colvector _xpc_detr(real colvector y, real scalar cs)
{
    real scalar n
    real matrix X
    real colvector b

    n = rows(y)
    if (cs == 1) return(y)
    if (cs == 2) return(y :- mean(y))
    X = J(n, 1, 1), (1::n)
    b = invsym(cross(X, X)) * cross(X, y)
    return(y - X * b)
}

real colvector _xpc_diff(real colvector y)
{
    real scalar n
    real colvector d

    n = rows(y)
    d = J(n, 1, .)
    d[|2 \ n|] = y[|2 \ n|] - y[|1 \ n - 1|]
    return(d)
}

// lags 1..p of v for target rows s..n (v[1] may be missing)
real matrix _xpc_lagmat(real colvector v, real scalar s, real scalar p)
{
    real scalar n, j
    real matrix L

    n = rows(v)
    L = J(n - s + 1, p, .)
    for (j = 1; j <= p; j = j + 1) {
        L[., j] = v[|s - j \ n - j|]
    }
    return(L)
}

// ---------------------------------------------------------------------------
// auxiliary regressions.  yd: levels after _xpc_detr.  Rows t = s..n.
// model 1 (KSS / UO):    dy_t = delta y_{t-1}^3 + sum b_j dy_{t-j} + e
// model 2 (Sollis / EO): dy_t = phi1 y^3 + phi2 y^4 + sum b_j dy_{t-j} + e
// returns (stat1, stat2, ssr, m, k, b1, b2)
//   model 1: stat1 = t(delta), stat2 = .
//   model 2: stat1 = F(phi1 = phi2 = 0) eq. (21), stat2 = t(phi2) (F_as = t^2)
// The series is scaled by its standard deviation first: the t and F
// statistics are invariant to y -> c*y and the powers stay well conditioned.
// ---------------------------------------------------------------------------
real rowvector _xpc_stat(real colvector ydin, real scalar p, real scalar s,
                         real scalar model)
{
    real scalar n, m, k, s2, F, t, tas, sc, ssr
    real colvector yd, dy, Y, b, e, y1
    real matrix X, XX, V

    n = rows(ydin)
    sc = sqrt(variance(ydin))
    if (sc <= 0 | sc >= .) sc = 1
    yd = ydin / sc
    dy = _xpc_diff(yd)
    Y = dy[|s \ n|]
    y1 = yd[|s - 1 \ n - 1|]
    X = (y1:^3, _xpc_lagmat(dy, s, p))
    if (model == 2) X = (y1:^3, y1:^4, _xpc_lagmat(dy, s, p))
    XX = invsym(cross(X, X))
    b = XX * cross(X, Y)
    e = Y - X * b
    m = rows(Y)
    k = cols(X)
    ssr = cross(e, e)
    s2 = ssr / (m - k)
    if (model == 1) {
        t = b[1] / sqrt(s2 * XX[1, 1])
        return((t, ., ssr, m, k, b[1], .))
    }
    V = s2 * XX[|1, 1 \ 2, 2|]
    F = (b[|1 \ 2|]' * invsym(V) * b[|1 \ 2|]) / 2
    tas = b[2] / sqrt(s2 * XX[2, 2])
    return((F, tas, ssr, m, k, b[1], b[2]))
}

// lag order by information criterion on the common sample t = pmax+2..n
// ic: 1 = SIC (Schwarz), 2 = AIC
real scalar _xpc_icsel(real colvector yd, real scalar pmax, real scalar model,
                       real scalar ic)
{
    real scalar p, best, pb, crit, m, k
    real rowvector r

    best = .
    pb = 0
    for (p = pmax; p >= 0; p = p - 1) {
        r = _xpc_stat(yd, p, pmax + 2, model)
        m = r[4]
        k = r[5]
        crit = ln(r[3] / m) + k * ln(m) / m
        if (ic == 2) crit = ln(r[3] / m) + 2 * k / m
        if (crit < best) {
            best = crit
            pb = p
        }
    }
    return(pb)
}

// ---------------------------------------------------------------------------
// moments of t_i,NL under H0 (iid N(0,1) random walk, n levels, p lags)
// returns (E, Var, E_trunc, Var_trunc)
// ---------------------------------------------------------------------------
real rowvector _xpc_moments(real scalar n, real scalar p, real scalar cs,
                            real scalar R, real scalar C1, real scalar C2)
{
    real scalar r
    real colvector t, tt, y
    real rowvector st

    t = J(R, 1, .)
    for (r = 1; r <= R; r = r + 1) {
        y = runningsum(rnormal(n, 1, 0, 1))
        st = _xpc_stat(_xpc_detr(y, cs), p, p + 2, 1)
        t[r] = st[1]
    }
    tt = _xpc_trunc(t, C1, C2)
    return((mean(t), variance(t), mean(tt), variance(tt)))
}

// UO eq. (7): truncation at -C1 and C2
real colvector _xpc_trunc(real colvector t, real scalar C1, real scalar C2)
{
    real colvector tt

    tt = t
    tt = tt :* (tt :> -C1) + (-C1) :* (tt :<= -C1)
    tt = tt :* (tt :< C2) + C2 :* (tt :>= C2)
    return(tt)
}

// truncation constants, UO p. 6: C1 = -E - Phi^-1(eps/2) sqrt(V),
// C2 = E + Phi^-1(1-eps/2) sqrt(V), eps = 1e-6, large-T moments.
// case 2 values are the paper's; cases 1 and 3 use our simulation of the
// large-T moments (T = 1000, 100,000 replications):
//   case 1: E = -0.8761, Var = 0.8157 ; case 3: E = -2.1770, Var = 0.6238
real rowvector _xpc_cconst(real scalar cs)
{
    if (cs == 1) return((5.2940, 3.5418))
    if (cs == 3) return((6.0405, 1.6864))
    return((5.8308, 2.4766))
}

// UO (2009) Table 1, intercept case: T, E(t), Var(t)
real matrix _xpc_uotab1()
{
    return((5, -1.866, 2.695 \ 10, -1.620, 0.823 \ 15, -1.602, 0.760 \
            20, -1.602, 0.740 \ 25, -1.604, 0.737 \ 30, -1.605, 0.735 \
            40, -1.616, 0.735 \ 50, -1.626, 0.727 \ 100, -1.652, 0.727 \
            500, -1.675, 0.725 \ 1000, -1.677, 0.721 \ 100000, -1.677, 0.716))
}

// UO (2009) Tables 2 (which = 1, t-bar) and 3 (which = 2, Z-bar), intercept.
// rows T = 5, 10, 30, 50, 70, 100 ; cols N = 5, 10, 15, 20, 25, 50, 100
// lev: 1 = 1%, 2 = 5%, 3 = 10% ; trunc = 1 returns the truncated version
// (differs only at T = 5)
real matrix _xpc_uocv(real scalar which, real scalar lev, real scalar trunc)
{
    real matrix M
    real rowvector r5

    if (which == 1 & lev == 1) {
        M = (-4.35,-3.61,-3.27,-3.04,-2.89,-2.61,-2.34 \
             -2.65,-2.33,-2.19,-2.12,-2.06,-1.93,-1.83 \
             -2.44,-2.21,-2.10,-2.04,-2.00,-1.90,-1.80 \
             -2.45,-2.22,-2.11,-2.05,-2.00,-1.92,-1.82 \
             -2.47,-2.23,-2.12,-2.07,-2.02,-1.91,-1.83 \
             -2.47,-2.24,-2.14,-2.07,-2.03,-1.91,-1.84)
        r5 = (-3.26,-2.80,-2.58,-2.48,-2.40,-2.21,-2.08)
    }
    if (which == 1 & lev == 2) {
        M = (-3.05,-2.74,-2.59,-2.50,-2.43,-2.30,-2.15 \
             -2.31,-2.10,-2.02,-1.96,-1.92,-1.82,-1.76 \
             -2.20,-2.04,-1.96,-1.91,-1.88,-1.80,-1.74 \
             -2.22,-2.05,-1.97,-1.93,-1.90,-1.83,-1.76 \
             -2.23,-2.06,-1.99,-1.94,-1.91,-1.83,-1.78 \
             -2.24,-2.07,-2.00,-1.95,-1.92,-1.83,-1.78)
        r5 = (-2.76,-2.47,-2.33,-2.26,-2.21,-2.08,-2.00)
    }
    if (which == 1 & lev == 3) {
        M = (-2.64,-2.45,-2.35,-2.30,-2.25,-2.18,-2.07 \
             -2.14,-1.98,-1.92,-1.88,-1.85,-1.77,-1.74 \
             -2.08,-1.94,-1.88,-1.85,-1.82,-1.76,-1.72 \
             -2.09,-1.96,-1.90,-1.87,-1.84,-1.79,-1.73 \
             -2.11,-1.97,-1.91,-1.88,-1.85,-1.79,-1.75 \
             -2.12,-1.98,-1.92,-1.89,-1.86,-1.79,-1.76)
        r5 = (-2.51,-2.30,-2.20,-2.15,-2.11,-2.02,-1.95)
    }
    if (which == 2 & lev == 1) {
        M = (-3.48,-3.38,-3.26,-3.22,-3.16,-3.03,-2.89 \
             -2.56,-2.49,-2.48,-2.45,-2.46,-2.40,-2.43 \
             -2.52,-2.52,-2.27,-2.31,-2.29,-2.33,-2.35 \
             -2.19,-2.23,-2.23,-2.25,-2.26,-2.28,-2.34 \
             -2.17,-2.20,-2.21,-2.24,-2.23,-2.21,-2.31 \
             -2.15,-2.22,-2.20,-2.21,-2.22,-2.27,-2.30)
        r5 = (-2.73,-2.64,-2.56,-2.60,-2.56,-2.47,-2.47)
    }
    if (which == 2 & lev == 2) {
        M = (-1.62,-1.70,-1.71,-1.76,-1.76,-1.77,-1.76 \
             -1.70,-1.68,-1.71,-1.69,-1.68,-1.69,-1.70 \
             -1.57,-1.61,-1.62,-1.62,-1.65,-1.66,-1.68 \
             -1.56,-1.58,-1.61,-1.63,-1.62,-1.63,-1.68 \
             -1.55,-1.58,-1.59,-1.61,-1.62,-1.62,-1.64 \
             -1.54,-1.59,-1.60,-1.59,-1.61,-1.62,-1.64)
        r5 = (-1.82,-1.77,-1.74,-1.77,-1.73,-1.72,-1.72)
    }
    if (which == 2 & lev == 3) {
        M = (-1.26,-1.14,-1.17,-1.21,-1.21,-1.26,-1.27 \
             -1.28,-1.28,-1.31,-1.30,-1.29,-1.30,-1.31 \
             -1.23,-1.27,-1.29,-1.28,-1.30,-1.31,-1.33 \
             -1.24,-1.26,-1.28,-1.30,-1.29,-1.29,-1.33 \
             -1.22,-1.25,-1.26,-1.28,-1.28,-1.28,-1.29 \
             -1.23,-1.25,-1.26,-1.25,-1.26,-1.27,-1.28)
        r5 = (-1.36,-1.34,-1.32,-1.35,-1.33,-1.33,-1.33)
    }
    if (trunc == 1) M[1, .] = r5
    return(M)
}

// paper critical values for (T, N) if the cell exists, else missing
// returns 2 x 3: rows t-bar, Z-bar ; cols 1%, 5%, 10%
real matrix _xpc_uocvlook(real scalar T, real scalar N, real scalar trunc)
{
    real colvector Tg
    real rowvector Ng
    real scalar it, in, w, l
    real matrix C, M

    Tg = (5 \ 10 \ 30 \ 50 \ 70 \ 100)
    Ng = (5, 10, 15, 20, 25, 50, 100)
    C = J(2, 3, .)
    it = 0
    in = 0
    for (w = 1; w <= 6; w = w + 1) {
        if (Tg[w] == T) it = w
    }
    for (w = 1; w <= 7; w = w + 1) {
        if (Ng[w] == N) in = w
    }
    if (it == 0 | in == 0) return(C)
    for (w = 1; w <= 2; w = w + 1) {
        for (l = 1; l <= 3; l = l + 1) {
            M = _xpc_uocv(w, l, trunc)
            C[w, l] = M[it, in]
        }
    }
    return(C)
}

// Sollis (2009) Table 1 critical values of the individual F_AE
// rows T = 50, 100, 200, asymptotic ; cols 10%, 5%, 1% ; cs = case 1/2/3
// Case 1, asymptotic row: the published 1.837 / 2.505 / 4.241 contradicts the
// paper's own finite-T rows and our simulation (T = 1000, 40,000 replications,
// Stata engine and an independent numpy check): 3.449 / 4.246 / 6.044 is used.
real matrix _xpc_sollcv(real scalar cs)
{
    if (cs == 1) return((3.577, 4.464, 6.781 \ 3.527, 4.365, 6.272 \
                         3.496, 4.297, 6.066 \ 3.449, 4.246, 6.044))
    if (cs == 3) return((5.415, 6.546, 8.799 \ 5.460, 6.463, 8.531 \
                         5.590, 6.597, 8.954 \ 5.372, 6.292, 8.344))
    return((4.009, 4.886, 6.891 \ 4.157, 4.954, 6.883 \
            4.173, 4.971, 6.806 \ 3.725, 4.557, 6.236))
}

// KSS (2003) Table 1 asymptotic critical values: cols 1%, 5%, 10%
real rowvector _xpc_ksscv(real scalar cs)
{
    if (cs == 1) return((-2.82, -2.22, -1.92))
    if (cs == 3) return((-3.93, -3.40, -3.13))
    return((-3.48, -2.93, -2.66))
}

// ---------------------------------------------------------------------------
// restricted linear AR regression for the sieve (null imposed)
//   v_t = det_t' a + sum_{j<=p} b_j v_{t-j} + e_t ,  t = s..n
// nd = number of deterministic columns (0 none, 1 const, 2 const + trend)
// returns coefficients (a', b')' in coef; residuals for the window w..n
// ---------------------------------------------------------------------------
real colvector _xpc_linres(real colvector v, real scalar p, real scalar nd,
                           real scalar w, real colvector coef)
{
    real scalar n, s
    real matrix X, Xw
    real colvector Y

    n = rows(v)
    s = p + 2
    X = _xpc_detcols(s, n, nd), _xpc_lagmat(v, s, p)
    Y = v[|s \ n|]
    if (cols(X) > 0) {
        coef = invsym(cross(X, X)) * cross(X, Y)
    }
    else {
        coef = J(0, 1, .)
    }
    Xw = _xpc_detcols(w, n, nd), _xpc_lagmat(v, w, p)
    if (cols(Xw) > 0) return(v[|w \ n|] - Xw * coef)
    return(v[|w \ n|])
}

real matrix _xpc_detcols(real scalar s, real scalar n, real scalar nd)
{
    if (nd == 0) return(J(n - s + 1, 0, .))
    if (nd == 1) return(J(n - s + 1, 1, 1))
    return((J(n - s + 1, 1, 1), (s::n)))
}

// ---------------------------------------------------------------------------
// sieve recursion and partial sums.  U: T2 x N innovations (rows = time),
// Bt: pm x N AR coefficients (zero padded), D: T2 x N deterministic part.
// Returns the last n levels (the first T2 - n are discarded).
// ---------------------------------------------------------------------------
real matrix _xpc_gen(real matrix U, real matrix Bt, real matrix D, real scalar n)
{
    real scalar T2, t, j, pm, N
    real matrix dY, Yl

    T2 = rows(U)
    N = cols(U)
    pm = rows(Bt)
    dY = J(T2, N, 0)
    for (t = 1; t <= T2; t = t + 1) {
        dY[t, .] = D[t, .] + U[t, .]
        for (j = 1; j <= pm; j = j + 1) {
            if (t - j >= 1) {
                dY[t, .] = dY[t, .] + Bt[j, .] :* dY[t - j, .]
            }
        }
    }
    Yl = J(T2, N, 0)
    Yl[1, .] = dY[1, .]
    for (t = 2; t <= T2; t = t + 1) {
        Yl[t, .] = Yl[t - 1, .] + dY[t, .]
    }
    return(Yl[|T2 - n + 1, 1 \ T2, N|])
}

// column resampling with replacement (preserves the cross-section
// covariance, Chang 2004): returns T2 x N
real matrix _xpc_draw(real matrix E, real scalar T2)
{
    real colvector idx

    idx = ceil(rows(E) :* runiform(T2, 1))
    return(E[idx, .])
}

// ---------------------------------------------------------------------------
// ESTAR under the symmetric null phi2 = 0, EO eq. (3.7):
//   dy_t = (1 - exp(-g y_{t-1}^2)) rho y_{t-1} + e_t
// rho concentrated out by LS; g by a log-grid on g*var(y) in [1e-3, 1e3]
// followed by golden-section refinement.  Returns (g, rho, ssr).
// ---------------------------------------------------------------------------
real rowvector _xpc_estar_ssr(real colvector dy, real colvector y1,
                              real scalar g)
{
    real colvector x, e
    real scalar rho

    x = (1 :- exp(-g :* (y1:^2))) :* y1
    rho = cross(x, dy) / cross(x, x)
    e = dy - rho :* x
    return((g, rho, cross(e, e)))
}

real rowvector _xpc_estar(real colvector yd)
{
    real scalar n, v, k, kb, best, a, b, c, d, it
    real colvector dy, y1, lg
    real rowvector r, rc, rd

    n = rows(yd)
    dy = yd[|2 \ n|] - yd[|1 \ n - 1|]
    y1 = yd[|1 \ n - 1|]
    v = variance(yd)
    if (v <= 0 | v >= .) v = 1
    lg = rangen(ln(1e-3), ln(1e3), 121)
    best = .
    kb = 1
    for (k = 1; k <= rows(lg); k = k + 1) {
        r = _xpc_estar_ssr(dy, y1, exp(lg[k]) / v)
        if (r[3] < best) {
            best = r[3]
            kb = k
        }
    }
    a = lg[max((1, kb - 1))]
    b = lg[min((rows(lg), kb + 1))]
    for (it = 1; it <= 60; it = it + 1) {
        c = b - 0.6180339887 * (b - a)
        d = a + 0.6180339887 * (b - a)
        rc = _xpc_estar_ssr(dy, y1, exp(c) / v)
        rd = _xpc_estar_ssr(dy, y1, exp(d) / v)
        if (rc[3] < rd[3]) b = d
        if (rc[3] >= rd[3]) a = c
    }
    r = _xpc_estar_ssr(dy, y1, exp((a + b) / 2) / v)
    return(r)
}

// EO eqs. (3.10)-(3.11): AR sieve errors feeding the fitted ESTAR map
// G: 1 x N gammas, Rh: 1 x N rhos, Bt: q x N, U: T2 x N. y*_0 = 0.
real matrix _xpc_genestar(real matrix U, real matrix Bt, real rowvector G,
                          real rowvector Rh, real scalar n)
{
    real scalar T2, t, j, pm, N
    real matrix ep, Y
    real rowvector yl

    T2 = rows(U)
    N = cols(U)
    pm = rows(Bt)
    ep = J(T2, N, 0)
    Y = J(T2, N, 0)
    yl = J(1, N, 0)
    for (t = 1; t <= T2; t = t + 1) {
        ep[t, .] = U[t, .]
        for (j = 1; j <= pm; j = j + 1) {
            if (t - j >= 1) {
                ep[t, .] = ep[t, .] + Bt[j, .] :* ep[t - j, .]
            }
        }
        Y[t, .] = yl + (1 :- exp(-G :* (yl:^2))) :* Rh :* yl + ep[t, .]
        yl = Y[t, .]
    }
    return(Y[|T2 - n + 1, 1 \ T2, N|])
}

// ---------------------------------------------------------------------------
// panel statistics for a levels matrix Y (n x N)
// meth 1 (UO): returns N x 4 (t_i, t_i truncated, delta_i, .)
// meth 2 (EO): returns N x 4 (F_i, t_as_i, phi1_i, phi2_i)
// (coefficients on the scale of y / sd(y), see _xpc_stat)
// ---------------------------------------------------------------------------
real matrix _xpc_panstat(real matrix Y, real colvector p, real scalar cs,
                         real scalar meth, real scalar C1, real scalar C2)
{
    real scalar i, N
    real matrix S
    real rowvector r

    N = cols(Y)
    S = J(N, 4, .)
    for (i = 1; i <= N; i = i + 1) {
        r = _xpc_stat(_xpc_detr(Y[., i], cs), p[i], p[i] + 2, meth)
        S[i, 1] = r[1]
        S[i, 2] = r[2]
        S[i, 3] = r[6]
        S[i, 4] = r[7]
    }
    if (meth == 1) S[., 2] = _xpc_trunc(S[., 1], C1, C2)
    return(S)
}

// panel aggregates.  UO: (tbar, tbar_trunc, Z, Z_trunc) ; EO: (Fbar, tasbar)
real rowvector _xpc_agg(real matrix S, real matrix Mo, real scalar meth)
{
    real scalar N, tb, tt, Z, Zt

    N = rows(S)
    tb = mean(S[., 1])
    tt = mean(S[., 2])
    if (meth == 2) return((tb, tt, ., .))
    Z = sqrt(N) * (tb - mean(Mo[., 1])) / sqrt(mean(Mo[., 2]))
    Zt = sqrt(N) * (tt - mean(Mo[., 3])) / sqrt(mean(Mo[., 4]))
    return((tb, tt, Z, Zt))
}

// ---------------------------------------------------------------------------
// cointegration mode, Omay-Hasanov-Ucar (2014) eq. (1).  Yc: n x N levels of
// y; X: (n N) x k regressors stacked unit by unit.  slopes 1: common b with
// unit intercepts (pooled within regression, the paper); 2: unit-specific
// a_i, b_i.  Returns the n x N residuals; b (1 x k or N x k) in Bo.
// ---------------------------------------------------------------------------
real matrix _xpc_fsres(real matrix Yc, real matrix X, real scalar slopes,
                       real matrix Bo)
{
    real scalar n, N, k, i
    real matrix U, Xt, Xi, Z
    real colvector yt, b, yi

    n = rows(Yc)
    N = cols(Yc)
    k = cols(X)
    U = J(n, N, .)
    if (slopes == 1) {
        Xt = J(n * N, k, .)
        yt = J(n * N, 1, .)
        for (i = 1; i <= N; i = i + 1) {
            Xi = X[|(i - 1) * n + 1, 1 \ i * n, k|]
            Xt[|(i - 1) * n + 1, 1 \ i * n, k|] = Xi :- mean(Xi)
            yt[|(i - 1) * n + 1 \ i * n|] = Yc[., i] :- mean(Yc[., i])
        }
        b = invsym(cross(Xt, Xt)) * cross(Xt, yt)
        Bo = b'
        yt = yt - Xt * b
        for (i = 1; i <= N; i = i + 1) {
            U[., i] = yt[|(i - 1) * n + 1 \ i * n|]
        }
        return(U)
    }
    Bo = J(N, k, .)
    for (i = 1; i <= N; i = i + 1) {
        Z = J(n, 1, 1), X[|(i - 1) * n + 1, 1 \ i * n, k|]
        yi = Yc[., i]
        b = invsym(cross(Z, Z)) * cross(Z, yi)
        Bo[i, .] = b[|2 \ k + 1|]'
        U[., i] = yi - Z * b
    }
    return(U)
}

// Pesaran (2004) CD on the residuals of the unit auxiliary regressions
// (OHU 2014 eq. 9), common window t = pm + 2..n
real scalar _xpc_cdres(real matrix Y, real colvector p, real scalar cs)
{
    real scalar N, n, i, j, pm, s, sm
    real matrix E, X, C
    real colvector yd, dy, Yv, b

    N = cols(Y)
    n = rows(Y)
    pm = max(p)
    s = pm + 2
    E = J(n - s + 1, N, .)
    for (i = 1; i <= N; i = i + 1) {
        yd = _xpc_detr(Y[., i], cs)
        yd = yd / sqrt(variance(yd))
        dy = _xpc_diff(yd)
        Yv = dy[|s \ n|]
        X = (yd[|s - 1 \ n - 1|]:^3, _xpc_lagmat(dy, s, p[i]))
        b = invsym(cross(X, X)) * cross(X, Yv)
        E[., i] = Yv - X * b
    }
    C = correlation(E)
    sm = 0
    for (i = 1; i < N; i = i + 1) {
        for (j = i + 1; j <= N; j = j + 1) {
            sm = sm + C[i, j]
        }
    }
    return(sqrt(2 * rows(E) / (N * (N - 1))) * sm)
}

// ---------------------------------------------------------------------------
// driver
//   yv, tv   : variable name and touse (data sorted by panel, time; balanced)
//   n        : time periods per unit
//   meth     : 1 = Ucar-Omay (2009), 2 = Emirmahmutoglu-Omay (2014)
//   cs       : 1 none, 2 intercept, 3 intercept + trend
//   pfix     : fixed lag (>= 0) or -1 for IC selection up to pmax
//   ic       : 1 SIC, 2 AIC
//   B        : bootstrap replications (0 = none)
//   msrc     : 1 = UO Table 1 moments where available, 2 = always simulate
//   R        : replications for the simulated moments
//   ncv      : replications for simulated critical values (0 = none)
//   tasb     : 1 = also bootstrap t_as (EO second algorithm)
//   keep     : selector (N x 1, 1 = unit used) for SPSM; "" = all
//   bdet     : 0 = no deterministic term in the sieve recursion (EO 2014),
//              1 = UO (2009) eq. (12) with d_i
//   xv       : (optional) regressors: cointegration mode, OHU (2014); the
//              test is applied to the first-stage residuals and every
//              bootstrap pseudo-series is re-projected (x held fixed)
//   slopes   : 1 common b (pooled within), 2 unit-specific
// Results are left in Stata matrices _xpc_res, _xpc_unit, _xpc_boot,
// _xpc_cv, _xpc_pcv.
// ---------------------------------------------------------------------------
void _xpc_urt(string scalar yv, string scalar tv, real scalar n,
              real scalar meth, real scalar cs, real scalar pfix,
              real scalar pmax, real scalar ic, real scalar B,
              real scalar msrc, real scalar R, real scalar ncv,
              real scalar tasb, string scalar keepm, real scalar bdet,
              | string scalar xv, real scalar slopes)
{
    real scalar coint, kx
    real matrix XC, BF, BFb
    real colvector y, p, up, keep, sel
    real matrix Y, S, Mo, um, E, Bt, D, U, Yb, Sb, BS, Ui, CVS, Ys, T1
    real matrix BTa, Ea, Yd
    real rowvector cc, A, Ab, mo, r, G, Rh, er
    real scalar N, Nall, i, j, k, C1, C2, b, nd, w, pm, T2, nfail, Tt, q
    real scalar pmA, nfa, rep, ptas
    real colvector cf, e, ylev, epsr, etmp, TA, PLo, PHi
    real matrix pb, cvmat, PB2, bcv, NL
    real rowvector pv

    st_numscalar("_xpc_ptas", .)
    st_numscalar("_xpc_nfa", 0)
    y = st_data(., yv, tv)
    Nall = rows(y) / n
    Y = colshape(y, n)'
    keep = J(Nall, 1, 1)
    if (keepm != "") keep = st_matrix(keepm)
    sel = selectindex(keep :!= 0)
    Y = Y[., sel]
    N = cols(Y)
    coint = 0
    if (args() >= 16) {
        if (xv != "") coint = 1
    }
    if (coint == 1) {
        XC = st_data(., xv, tv)
        kx = cols(XC)
        BF = J(0, 0, .)
        Y = _xpc_fsres(Y, XC, slopes, BF)
        st_matrix("_xpc_beta", BF)
        st_matrix("_xpc_ylev", Y)
        ncv = 0
    }
    cc = _xpc_cconst(cs)
    C1 = cc[1]
    C2 = cc[2]

    // step (i): lags and statistics
    p = J(N, 1, 0)
    for (i = 1; i <= N; i = i + 1) {
        if (pfix >= 0) p[i] = pfix
        if (pfix < 0) p[i] = _xpc_icsel(_xpc_detr(Y[., i], cs), pmax, meth, ic)
    }
    S = _xpc_panstat(Y, p, cs, meth, C1, C2)

    // moments of t_i,NL (UO only)
    Mo = J(N, 4, .)
    if (meth == 1) {
        up = uniqrows(p)
        T1 = _xpc_uotab1()
        for (k = 1; k <= rows(up); k = k + 1) {
            mo = J(1, 4, .)
            if (msrc == 1 & cs == 2 & up[k] == 0) {
                for (j = 1; j <= rows(T1); j = j + 1) {
                    if (T1[j, 1] == n - 1) mo = (T1[j, 2], T1[j, 3], T1[j, 2], T1[j, 3])
                }
            }
            if (mo[1] >= .) mo = _xpc_moments(n, up[k], cs, R, C1, C2)
            for (i = 1; i <= N; i = i + 1) {
                if (p[i] == up[k]) Mo[i, .] = mo
            }
        }
    }
    A = _xpc_agg(S, Mo, meth)

    // ------------------------------------------------------------------
    // sieve bootstrap
    // ------------------------------------------------------------------
    BS = J(0, 4, .)
    pb = J(N, 2, .)
    pv = J(1, 4, .)
    bcv = J(4, 3, .)
    nfail = 0
    if (B > 0) {
        pm = max(p)
        w = pm + 2
        T2 = 2 * n
        nd = 0
        // bdet = 1: UO (2009) eqs. (10)-(12) literally, d_i = alpha_i or
        // alpha_i + beta_i t re-enters the recursion; bdet = 0 (default):
        // the null is imposed on the differenced demeaned/detrended level with
        // no deterministic term, as in EO (2014) eqs. (3.2)-(3.4)
        if (meth == 1 & cs == 2 & bdet == 1) nd = 1
        if (meth == 1 & cs == 3 & bdet == 1) nd = 2
        E = J(n - w + 1, N, .)
        Bt = J(pm, N, 0)
        D = J(T2, N, 0)
        for (i = 1; i <= N; i = i + 1) {
            // UO step (ii): raw dy with d_i ; EO step (ii): dy of the
            // demeaned/detrended level, no deterministic term
            ylev = Y[., i]
            if (nd == 0) ylev = _xpc_detr(Y[., i], cs)
            cf = J(0, 1, .)
            e = _xpc_linres(_xpc_diff(ylev), p[i], nd, w, cf)
            E[., i] = e
            for (j = 1; j <= p[i]; j = j + 1) {
                Bt[j, i] = cf[nd + j]
            }
            if (nd >= 1) D[., i] = J(T2, 1, cf[1])
            if (nd == 2) D[., i] = D[., i] + cf[2] :* ((1::T2) :- n)
        }
        // step (iii): Stine centring over t = p+2..T, p = max p_i
        E = E :- mean(E)
        BS = J(B, 4, .)
        PB2 = J(N, 2, 0)
        for (b = 1; b <= B; b = b + 1) {
            U = _xpc_draw(E, T2)
            Yb = _xpc_gen(U, Bt, D, n)
            if (hasmissing(Yb)) {
                nfail = nfail + 1
                continue
            }
            if (coint == 1) Yb = _xpc_fsres(Yb, XC, slopes, BFb)
            Sb = _xpc_panstat(Yb, p, cs, meth, C1, C2)
            if (hasmissing(Sb[., 1])) {
                nfail = nfail + 1
                continue
            }
            Ab = _xpc_agg(Sb, Mo, meth)
            BS[b, .] = Ab
            if (meth == 1) PB2[., 1] = PB2[., 1] + (Sb[., 1] :<= S[., 1])
            if (meth == 2) PB2[., 1] = PB2[., 1] + (Sb[., 1] :>= S[., 1])
        }
        BS = select(BS, BS[., 1] :< .)
        pb[., 1] = PB2[., 1] :/ rows(BS)
        // panel bootstrap p-values and critical values
        for (k = 1; k <= 4; k = k + 1) {
            if (meth == 1) {
                pv[k] = mean(BS[., k] :<= A[k])
                bcv[k, .] = _xpc_quant(BS[., k], (0.01, 0.05, 0.10))
            }
        }
        if (meth == 2) {
            pv[1] = mean(BS[., 1] :>= A[1])
            bcv[1, .] = _xpc_quant(BS[., 1], (0.99, 0.95, 0.90))
        }

        // EO second algorithm: t_as under the symmetric ESTAR null
        if (meth == 2 & tasb == 1) {
            G = J(1, N, .)
            Rh = J(1, N, .)
            Ea = J(0, 0, .)
            q = 0
            Ui = J(N, 1, 0)
            Yd = J(n, N, .)
            for (i = 1; i <= N; i = i + 1) {
                Yd[., i] = _xpc_detr(Y[., i], cs)
                er = _xpc_estar(Yd[., i])
                G[i] = er[1]
                Rh[i] = er[2]
            }
            // AR(q_i) on the ESTAR residuals, eq. (3.8), q_i by IC
            for (i = 1; i <= N; i = i + 1) {
                epsr = _xpc_estres(Yd[., i], G[i], Rh[i])
                if (pfix >= 0) Ui[i] = pfix
                if (pfix < 0) Ui[i] = _xpc_aric(epsr, pmax, ic)
            }
            q = max(Ui)
            w = q + 2
            Ea = J(n - w + 1, N, .)
            BTa = J(q, N, 0)
            for (i = 1; i <= N; i = i + 1) {
                epsr = _xpc_estres(Yd[., i], G[i], Rh[i])
                cf = J(0, 1, .)
                etmp = _xpc_linres(epsr, Ui[i], 0, w, cf)
                Ea[., i] = etmp
                for (j = 1; j <= Ui[i]; j = j + 1) {
                    BTa[j, i] = cf[j]
                }
            }
            Ea = Ea :- mean(Ea)
            nfa = 0
            TA = J(B, 1, .)
            PLo = J(N, 1, 0)
            PHi = J(N, 1, 0)
            for (b = 1; b <= B; b = b + 1) {
                U = _xpc_draw(Ea, T2)
                Yb = _xpc_genestar(U, BTa, G, Rh, n)
                if (hasmissing(Yb)) {
                    nfa = nfa + 1
                    continue
                }
                Sb = _xpc_panstat(Yb, p, cs, 2, C1, C2)
                if (hasmissing(Sb[., 2])) {
                    nfa = nfa + 1
                    continue
                }
                TA[b] = mean(Sb[., 2])
                PLo = PLo + (Sb[., 2] :<= S[., 2])
                PHi = PHi + (Sb[., 2] :>= S[., 2])
            }
            TA = select(TA, TA :< .)
            // equal-tailed bootstrap p-values (H1: phi2 != 0)
            pb[., 2] = rowmin((2 :* rowmin((PLo, PHi)) :/ rows(TA), J(N, 1, 1)))
            ptas = min((1, 2 * min((mean(TA :<= A[2]), mean(TA :>= A[2])))))
            st_numscalar("_xpc_ptas", ptas)
            pv[2] = ptas
            bcv[2, .] = (_xpc_quant(TA, (0.005, 0.025, 0.05)))
            st_numscalar("_xpc_nfa", nfa)
            st_matrix("_xpc_boota", TA)
            st_matrix("_xpc_estarfit", (G', Rh', Ui))
        }
    }

    // ------------------------------------------------------------------
    // simulated critical values under iid H0 with the same (n, p_i)
    // ------------------------------------------------------------------
    cvmat = J(4, 3, .)
    if (ncv > 0) {
        CVS = J(ncv, 4, .)
        for (rep = 1; rep <= ncv; rep = rep + 1) {
            Ys = J(n, N, .)
            for (i = 1; i <= N; i = i + 1) {
                Ys[., i] = runningsum(rnormal(n, 1, 0, 1))
            }
            CVS[rep, .] = _xpc_agg(_xpc_panstat(Ys, p, cs, meth, C1, C2), Mo, meth)
        }
        for (k = 1; k <= 4; k = k + 1) {
            if (meth == 1) cvmat[k, .] = _xpc_quant(CVS[., k], (0.01, 0.05, 0.10))
            if (meth == 2 & k == 1) cvmat[k, .] = _xpc_quant(CVS[., k], (0.99, 0.95, 0.90))
            if (meth == 2 & k == 2) cvmat[k, .] = _xpc_quant(CVS[., k], (0.005, 0.025, 0.05))
        }
    }

    // ------------------------------------------------------------------
    // paper critical values (UO Tables 2-3: intercept, no lags, T in grid)
    // ------------------------------------------------------------------
    st_matrix("_xpc_pcv", J(4, 3, .))
    if (coint == 1) st_numscalar("_xpc_cd", _xpc_cdres(Y, p, cs))
    if (meth == 1 & cs == 2 & max(p) == 0 & coint == 0) {
        st_matrix("_xpc_pcv", (_xpc_uocvlook(n - 1, N, 0) \ _xpc_uocvlook(n - 1, N, 1)))
    }

    // results
    r = (A, N, n, max(p), C1, C2, rows(BS), nfail)
    st_matrix("_xpc_res", r)
    // unit matrix: sel, lags, stat1, stat2, b1, b2, E, Var, E_tr, Var_tr,
    //              p_boot1, p_boot2
    um = (sel, p, S, Mo, pb)
    st_matrix("_xpc_unit", um)

    // descriptive nonlinear fit for the graphs (Sollis 2009, Sec. 5):
    // UO: ESTAR eq. (2) ; EO: AESTAR eq. (2.1); cols g1 g2 rho1 rho2 ssr y05 y95
    // (y05, y95: 5th and 95th percentiles of y*, the range plotted)
    NL = J(N, 7, .)
    for (i = 1; i <= N; i = i + 1) {
        ylev = _xpc_detr(Y[., i], cs)
        if (meth == 1) {
            er = _xpc_estar(ylev)
            NL[i, .] = (er[1], ., er[2], ., er[3], _xpc_quant(ylev, (0.05, 0.95)))
        }
        if (meth == 2) {
            er = _xpc_aestar(ylev)
            NL[i, .] = (er, _xpc_quant(ylev, (0.05, 0.95)))
        }
    }
    st_matrix("_xpc_nlfit", NL)
    st_matrix("_xpc_cv", cvmat)
    st_matrix("_xpc_pv", pv)
    st_matrix("_xpc_bcv", bcv)
    if (rows(BS) > 0) st_matrix("_xpc_boot", BS)
    if (rows(BS) == 0) st_matrix("_xpc_boot", J(1, 4, .))
}

// AESTAR, Sollis (2009) eq. (6) / EO eq. (2.1), no augmentation:
//   dy_t = G(g1, y_{t-1}) [S(g2, y_{t-1}) rho1 + (1 - S) rho2] y_{t-1} + e_t
// (rho1, rho2) concentrated out by LS; (g1, g2) by a log grid on
// g1*var(y) and g2*sd(y) in [1e-2, 1e2] (wider bounds let the fit chase a
// handful of observations) and cyclic golden-section refinement.
// Returns (g1, g2, rho1, rho2, ssr).
real rowvector _xpc_aes_ssr(real colvector dy, real colvector y1,
                            real scalar g1, real scalar g2)
{
    real colvector G, Sl, e, b
    real matrix X

    G = 1 :- exp(-g1 :* (y1:^2))
    Sl = 1 :/ (1 :+ exp(-g2 :* y1))
    X = (G :* Sl :* y1, G :* (1 :- Sl) :* y1)
    b = invsym(cross(X, X)) * cross(X, dy)
    e = dy - X * b
    return((g1, g2, b[1], b[2], cross(e, e)))
}

real rowvector _xpc_aestar(real colvector yd)
{
    real scalar n, v, sd, i, j, best, l1, l2, cyc, it, a, b, c, d, h
    real colvector dy, y1, lg
    real rowvector r, rc, rd

    n = rows(yd)
    dy = yd[|2 \ n|] - yd[|1 \ n - 1|]
    y1 = yd[|1 \ n - 1|]
    v = variance(yd)
    if (v <= 0 | v >= .) v = 1
    sd = sqrt(v)
    lg = rangen(ln(1e-2), ln(1e2), 31)
    h = lg[2] - lg[1]
    best = .
    l1 = lg[1]
    l2 = lg[1]
    for (i = 1; i <= rows(lg); i = i + 1) {
        for (j = 1; j <= rows(lg); j = j + 1) {
            r = _xpc_aes_ssr(dy, y1, exp(lg[i]) / v, exp(lg[j]) / sd)
            if (r[5] < best) {
                best = r[5]
                l1 = lg[i]
                l2 = lg[j]
            }
        }
    }
    for (cyc = 1; cyc <= 3; cyc = cyc + 1) {
        a = l1 - h
        b = l1 + h
        for (it = 1; it <= 30; it = it + 1) {
            c = b - 0.6180339887 * (b - a)
            d = a + 0.6180339887 * (b - a)
            rc = _xpc_aes_ssr(dy, y1, exp(c) / v, exp(l2) / sd)
            rd = _xpc_aes_ssr(dy, y1, exp(d) / v, exp(l2) / sd)
            if (rc[5] < rd[5]) b = d
            if (rc[5] >= rd[5]) a = c
        }
        l1 = (a + b) / 2
        a = l2 - h
        b = l2 + h
        for (it = 1; it <= 30; it = it + 1) {
            c = b - 0.6180339887 * (b - a)
            d = a + 0.6180339887 * (b - a)
            rc = _xpc_aes_ssr(dy, y1, exp(l1) / v, exp(c) / sd)
            rd = _xpc_aes_ssr(dy, y1, exp(l1) / v, exp(d) / sd)
            if (rc[5] < rd[5]) b = d
            if (rc[5] >= rd[5]) a = c
        }
        l2 = (a + b) / 2
    }
    return(_xpc_aes_ssr(dy, y1, exp(l1) / v, exp(l2) / sd))
}

// ESTAR residuals (t = 2..n) returned as an n-vector with element 1 missing
real colvector _xpc_estres(real colvector yd, real scalar g, real scalar rho)
{
    real scalar n
    real colvector dy, y1, e

    n = rows(yd)
    dy = yd[|2 \ n|] - yd[|1 \ n - 1|]
    y1 = yd[|1 \ n - 1|]
    e = J(n, 1, .)
    e[|2 \ n|] = dy - rho :* (1 :- exp(-g :* (y1:^2))) :* y1
    return(e)
}

// AR order for a residual series (element 1 missing), no constant
real scalar _xpc_aric(real colvector e, real scalar pmax, real scalar ic)
{
    real scalar q, best, qb, crit, m, k, s, n
    real colvector Y, b, u
    real matrix X

    n = rows(e)
    s = pmax + 2
    best = .
    qb = 0
    for (q = pmax; q >= 0; q = q - 1) {
        Y = e[|s \ n|]
        m = rows(Y)
        k = q
        u = Y
        if (q > 0) {
            X = _xpc_lagmat(e, s, q)
            b = invsym(cross(X, X)) * cross(X, Y)
            u = Y - X * b
        }
        crit = ln(cross(u, u) / m) + k * ln(m) / m
        if (ic == 2) crit = ln(cross(u, u) / m) + 2 * k / m
        if (crit < best) {
            best = crit
            qb = q
        }
    }
    return(qb)
}

// empirical quantiles (type-7 style on the sorted sample)
real rowvector _xpc_quant(real colvector x, real rowvector pr)
{
    real colvector s
    real rowvector q
    real scalar j, n, h, lo

    s = sort(select(x, x :< .), 1)
    n = rows(s)
    q = J(1, cols(pr), .)
    if (n == 0) return(q)
    for (j = 1; j <= cols(pr); j = j + 1) {
        h = (n - 1) * pr[j] + 1
        lo = floor(h)
        if (lo >= n) q[j] = s[n]
        if (lo < n) q[j] = s[lo] + (h - lo) * (s[lo + 1] - s[lo])
    }
    return(q)
}

// simulated quantiles of an individual statistic under the iid random walk
// (model 1: KSS t, lower tail; model 2: Sollis F, upper tail)
void _xpc_cvind(real scalar n, real scalar p, real scalar cs,
                real scalar model, real scalar R)
{
    real scalar r
    real colvector s, y
    real rowvector st

    s = J(R, 1, .)
    for (r = 1; r <= R; r = r + 1) {
        y = runningsum(rnormal(n, 1, 0, 1))
        st = _xpc_stat(_xpc_detr(y, cs), p, p + 2, model)
        s[r] = st[1]
    }
    if (model == 1) st_matrix("_xpc_cvi", _xpc_quant(s, (0.01, 0.05, 0.10)))
    if (model == 2) st_matrix("_xpc_cvi", _xpc_quant(s, (0.90, 0.95, 0.99)))
}

// standalone moment simulation (used by the validation do-file and by
// "xtptcoint urt ..., moments(sim)")
void _xpc_momtab(real scalar n, real scalar p, real scalar cs, real scalar R)
{
    real rowvector cc

    cc = _xpc_cconst(cs)
    st_matrix("_xpc_mom", _xpc_moments(n, p, cs, R, cc[1], cc[2]))
}

end
