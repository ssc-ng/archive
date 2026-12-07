*! xtptcoint_csengine 1.0.0  03dec2026
*! Mata engine for xtptcoint csardl: panel threshold tests in ARDL, DL,
*! CS-ARDL and CS-DL models (Chudik, Mohaddes, Pesaran & Raissi 2017)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Mata functions defined in an ado-file are private to that file; the
* command calls them through this program:
*     xtptcoint_csengine _xcs_run(...)
*
* Step -> equation map (CMPR = Chudik, Mohaddes, Pesaran & Raissi 2017)
*   filtering    for each unit, Q_i = (1, unit regressors [, cross-section
*                averages and the averages of g_t(tau)]); M_i = I - Q_i
*                (Q_i'Q_i)^- Q_i' (CMPR eq. 10, eqs. 22-25)
*   phi(tau)     filtered pooled estimator [sum G_i'M_i G_i]^-1
*                sum G_i'M_i y_i (CMPR, below eq. 10)
*   F_NT(tau)    [(RSS_r - RSS_u)/r] / [RSS_u/(n - s)], s = sum rank(Q_i)
*                + r (CMPR eq. 11); SupF and AveF over the grid (eqs. 11-
*                12); SupT and AveT use sqrt(F) when r = 1
*   tau-hat      least-squares estimate: argmin RSS_u(tau) over the grid
*   p-values     fixed-regressor wild bootstrap (Hansen 1996, 2000):
*                y* = e_r x v with e_r the residuals of the model without
*                threshold terms and v ~ N(0, 1) by observation (iid) or by
*                date (wild(time)); the whole grid is searched again in every
*                replication
*   CD           Pesaran (2015) CD statistic for unbalanced panels on the
*                residuals at tau-hat
*   long run     unit coefficients given phi-hat; ARDL: sum(beta_il) /
*                (1 - sum(lambda_il)), DL: phi_i (CMPR Table 8); mean group
*                estimate and its standard error sd/sqrt(N) (Pesaran and
*                Smith 1995)

program xtptcoint_csengine
    version 14.0
    if (`"`0'"' != "") {
        mata: `0'
    }
end

version 14.0
mata:

// threshold terms of panel j (1: g1 and g2; 2: g1; 3: g2) at q-scale tau
real matrix _xcs_G(real colvector q, real colvector iv, real scalar tau,
                   real scalar j)
{
    real colvector g1
    g1 = (q :> tau)
    if (j == 1) return((g1, g1 :* iv))
    if (j == 2) return(g1)
    return(g1 :* iv)
}

// cross-section averages of the threshold terms by date (Tmax x 2)
real matrix _xcs_gbar(real colvector ct, real colvector cq, real colvector ci,
                      real scalar tau, real scalar Tmax)
{
    real matrix S
    real colvector g1, nt
    real scalar r
    S = J(Tmax, 2, 0)
    nt = J(Tmax, 1, 0)
    g1 = (cq :> tau)
    for (r = 1; r <= rows(ct); r = r + 1) {
        S[ct[r], 1] = S[ct[r], 1] + g1[r]
        S[ct[r], 2] = S[ct[r], 2] + g1[r] * ci[r]
        nt[ct[r]] = nt[ct[r]] + 1
    }
    nt = nt + (nt :== 0)
    return(S :/ nt)
}

// filtering matrix of a unit: constant, base regressors, averages of g
real matrix _xcs_Q(real matrix Xb, real matrix GB, real colvector tt,
                   real scalar cs, real scalar j)
{
    real matrix Q
    Q = (J(rows(Xb), 1, 1), Xb)
    if (cs == 1) {
        if (j == 1) Q = (Q, GB[tt, .])
        if (j == 2) Q = (Q, GB[tt, 1])
        if (j == 3) Q = (Q, GB[tt, 2])
    }
    return(Q)
}

// Pesaran (2015) CD for an unbalanced panel; E is N x Tmax with missing
real rowvector _xcs_cd(real matrix E)
{
    real scalar N, i, k, t, nij, sxy, sxx, syy, mi, mk, s, np
    real colvector ok
    N = rows(E)
    s = 0
    np = 0
    for (i = 1; i < N; i = i + 1) {
        for (k = i + 1; k <= N; k = k + 1) {
            ok = (E[i, .] :< .)' :* (E[k, .] :< .)'
            nij = sum(ok)
            if (nij >= 3) {
                mi = 0
                mk = 0
                for (t = 1; t <= cols(E); t = t + 1) {
                    if (ok[t]) {
                        mi = mi + E[i, t]
                        mk = mk + E[k, t]
                    }
                }
                mi = mi / nij
                mk = mk / nij
                sxy = 0
                sxx = 0
                syy = 0
                for (t = 1; t <= cols(E); t = t + 1) {
                    if (ok[t]) {
                        sxy = sxy + (E[i, t] - mi) * (E[k, t] - mk)
                        sxx = sxx + (E[i, t] - mi)^2
                        syy = syy + (E[k, t] - mk)^2
                    }
                }
                if (sxx > 0 & syy > 0) {
                    s = s + sqrt(nij) * sxy / sqrt(sxx * syy)
                    np = np + 1
                }
            }
        }
    }
    if (np == 0) return((., .))
    s = s * sqrt(1 / np)
    return((s, 2 * normal(-abs(s))))
}

// Main routine. Variables are read from the estimation sample (touse) and
// the averaging sample of the threshold terms (ctouse). Results are left in
// Stata matrices _xcs_*.
void _xcs_run(string scalar gv, string scalar tv, string scalar yv,
              string scalar xbv, string scalar qv, string scalar iv,
              string scalar touse, string scalar ctouse, string scalar gridm,
              real scalar cs, string scalar pnlm, real scalar B,
              real scalar wild, string scalar lrim, real scalar model,
              real scalar nlag)
{
    real colvector gid, tt, y, q, ivv, ct, cq, ci, grid, pnl, e, yy_b, sb,
                   ab, u, ehat, keep
    real matrix Xb, info, GB, Q, Xi, P, G, MG, Ys, MYs, Gyb, V, Vt, F, RS,
                NS, tests, boot, phis, Vphi, GGk, Lri, LR, LRu, E, Bi, CDm,
                lrout
    real scalar N, K, n, Tmax, j, k, i, a, b, r, GGs, yy, ss, nn, rk, Fk,
                kk, sig2, num, col0, nx, ix, cols0, x, den
    real rowvector rr
    real matrix GG, Gy, phi, Ff

    gid = st_data(., gv, touse)
    tt = st_data(., tv, touse)
    y = st_data(., yv, touse)
    Xb = st_data(., tokens(xbv), touse)
    q = st_data(., qv, touse)
    ivv = st_data(., iv, touse)
    ct = st_data(., tv, ctouse)
    cq = st_data(., qv, ctouse)
    ci = st_data(., iv, ctouse)
    grid = st_matrix(gridm)'
    pnl = st_matrix(pnlm)'
    Lri = st_matrix(lrim)
    info = panelsetup(gid, 1)
    N = rows(info)
    K = rows(grid)
    n = rows(y)
    Tmax = max((tt \ ct))

    // restricted residuals (no threshold terms, no averages of g)
    e = J(n, 1, .)
    for (i = 1; i <= N; i = i + 1) {
        a = info[i, 1]
        b = info[i, 2]
        Q = _xcs_Q(Xb[|a, 1 \ b, .|], J(0, 0, .), tt[|a \ b|], 0, 0)
        Xi = invsym(cross(Q, Q))
        e[|a \ b|] = y[|a \ b|] - Q * (Xi * cross(Q, y[|a \ b|]))
    }

    // bootstrap multipliers
    if (B > 0) {
        if (wild == 2) {
            Vt = rnormal(Tmax, B, 0, 1)
            V = Vt[tt, .]
        }
        else V = rnormal(n, B, 0, 1)
    }

    F = J(K, 3, .)
    RS = J(K, 3, .)
    NS = J(K, 6, .)
    boot = J(B, 6, .)
    for (j = 1; j <= 3; j = j + 1) {
        if (pnl[j] == 0) continue
        r = 1
        if (j == 1) r = 2
        if (B > 0) {
            sb = J(B, 1, -1e300)
            ab = J(B, 1, 0)
        }
        for (k = 1; k <= K; k = k + 1) {
            GB = J(Tmax, 2, 0)
            if (cs == 1) GB = _xcs_gbar(ct, cq, ci, grid[k], Tmax)
            GG = J(r, r, 0)
            Gy = J(r, 1, 0)
            yy = 0
            ss = 0
            if (B > 0) {
                yy_b = J(1, B, 0)
                Gyb = J(r, B, 0)
            }
            for (i = 1; i <= N; i = i + 1) {
                a = info[i, 1]
                b = info[i, 2]
                Q = _xcs_Q(Xb[|a, 1 \ b, .|], GB, tt[|a \ b|], cs, j)
                Xi = invsym(cross(Q, Q))
                rk = sum(diag(Xi) :!= 0)
                P = Xi * Q'
                G = _xcs_G(q[|a \ b|], ivv[|a \ b|], grid[k], j)
                u = y[|a \ b|] - Q * (P * y[|a \ b|])
                MG = G - Q * (P * G)
                GG = GG + cross(MG, MG)
                Gy = Gy + cross(MG, u)
                yy = yy + cross(u, u)
                ss = ss + rk
                if (B > 0) {
                    Ys = e[|a \ b|] :* V[|a, 1 \ b, B|]
                    MYs = Ys - Q * (P * Ys)
                    yy_b = yy_b + colsum(MYs :* MYs)
                    Gyb = Gyb + cross(MG, MYs)
                }
            }
            nn = n
            ss = ss + r
            Xi = invsym(GG)
            num = (Gy' * Xi * Gy)
            Fk = (num / r) / ((yy - num) / (nn - ss))
            F[k, j] = Fk
            RS[k, j] = yy - num
            NS[k, (2 * j - 1, 2 * j)] = (nn, ss)
            if (B > 0) {
                Ff = colsum(Gyb :* (Xi * Gyb))
                Ff = (Ff / r) :/ ((yy_b - Ff) / (nn - ss))
                Ff = Ff'
                if (r == 1) Ff = sqrt(Ff :* (Ff :> 0))
                sb = rowmax((sb, Ff))
                ab = ab + Ff / K
            }
        }
        if (B > 0) {
            boot[., 2 * j - 1] = sb
            boot[., 2 * j] = ab
        }
    }

    // statistics, tau-hat, p-values, critical values
    tests = J(3, 12, .)
    phis = J(1, 4, .)
    Vphi = J(4, 4, 0)
    E = J(N, Tmax, .)
    CDm = J(4, 2, .)
    for (j = 1; j <= 3; j = j + 1) {
        if (pnl[j] == 0) continue
        r = 1
        if (j == 1) r = 2
        Ff = F[., j]
        if (r == 1) Ff = sqrt(Ff :* (Ff :> 0))
        tests[j, 1] = max(Ff)
        tests[j, 3] = mean(Ff)
        kk = 1
        for (k = 2; k <= K; k = k + 1) {
            if (RS[k, j] < RS[kk, j]) kk = k
        }
        tests[j, 5] = kk
        if (B > 0) {
            tests[j, 2] = mean(boot[., 2 * j - 1] :>= tests[j, 1])
            tests[j, 4] = mean(boot[., 2 * j] :>= tests[j, 3])
            sb = sort(boot[., 2 * j - 1], 1)
            ab = sort(boot[., 2 * j], 1)
            tests[j, 6] = sb[max((1, ceil(0.90 * B)))]
            tests[j, 7] = sb[max((1, ceil(0.95 * B)))]
            tests[j, 8] = sb[max((1, ceil(0.99 * B)))]
            tests[j, 9] = ab[max((1, ceil(0.90 * B)))]
            tests[j, 10] = ab[max((1, ceil(0.95 * B)))]
            tests[j, 11] = ab[max((1, ceil(0.99 * B)))]
        }
        // estimates and residuals at tau-hat
        GB = J(Tmax, 2, 0)
        if (cs == 1) GB = _xcs_gbar(ct, cq, ci, grid[kk], Tmax)
        GG = J(r, r, 0)
        Gy = J(r, 1, 0)
        yy = 0
        for (i = 1; i <= N; i = i + 1) {
            a = info[i, 1]
            b = info[i, 2]
            Q = _xcs_Q(Xb[|a, 1 \ b, .|], GB, tt[|a \ b|], cs, j)
            P = invsym(cross(Q, Q)) * Q'
            G = _xcs_G(q[|a \ b|], ivv[|a \ b|], grid[kk], j)
            u = y[|a \ b|] - Q * (P * y[|a \ b|])
            MG = G - Q * (P * G)
            GG = GG + cross(MG, MG)
            Gy = Gy + cross(MG, u)
        }
        phi = invsym(GG) * Gy
        sig2 = RS[kk, j] / (NS[kk, 2 * j - 1] - NS[kk, 2 * j])
        if (j == 1) {
            phis[1, (1, 2)] = phi'
            Vphi[|1, 1 \ 2, 2|] = sig2 * invsym(GG)
        }
        else {
            phis[1, j + 1] = phi
            Vphi[j + 1, j + 1] = sig2 / GG
        }
        for (i = 1; i <= N; i = i + 1) {
            a = info[i, 1]
            b = info[i, 2]
            Q = _xcs_Q(Xb[|a, 1 \ b, .|], GB, tt[|a \ b|], cs, j)
            P = invsym(cross(Q, Q)) * Q'
            G = _xcs_G(q[|a \ b|], ivv[|a \ b|], grid[kk], j)
            u = (y[|a \ b|] - G * phi)
            u = u - Q * (P * u)
            E[i, tt[|a \ b|]'] = u'
        }
        CDm[j, .] = _xcs_cd(E)
        tests[j, 12] = CDm[j, 1]
    }

    // linear model: CD and mean group long-run effects
    E = J(N, Tmax, .)
    nx = rows(Lri)
    LR = J(N, 2 * nx, .)
    // threshold model used for the long run: first requested panel
    j = 1
    if (pnl[1] == 0) j = 2
    if (pnl[1] == 0 & pnl[2] == 0) j = 3
    kk = tests[j, 5]
    GB = J(Tmax, 2, 0)
    if (cs == 1) GB = _xcs_gbar(ct, cq, ci, grid[kk], Tmax)
    if (j == 1) phi = phis[1, (1, 2)]'
    else phi = phis[1, j + 1]
    for (i = 1; i <= N; i = i + 1) {
        a = info[i, 1]
        b = info[i, 2]
        for (x = 1; x <= 2; x = x + 1) {
            if (x == 1) {
                Q = _xcs_Q(Xb[|a, 1 \ b, .|], GB, tt[|a \ b|], cs, j)
                G = _xcs_G(q[|a \ b|], ivv[|a \ b|], grid[kk], j)
                u = y[|a \ b|] - G * phi
            }
            else {
                Q = _xcs_Q(Xb[|a, 1 \ b, .|], J(0, 0, .), tt[|a \ b|], 0, 0)
                u = y[|a \ b|]
            }
            Bi = invsym(cross(Q, Q)) * cross(Q, u)
            if (x == 2) E[i, tt[|a \ b|]'] = (u - Q * Bi)'
            for (ix = 1; ix <= nx; ix = ix + 1) {
                // Lri: x start, x end, y-lag start, y-lag end (positions in
                // the base regressors; the constant is column 1 of Q)
                den = 1
                if (model == 1 & Lri[ix, 3] > 0) {
                    den = 1 - sum(Bi[|Lri[ix, 3] + 1 \ Lri[ix, 4] + 1|])
                }
                LR[i, 2 * (ix - 1) + x] =
                    sum(Bi[|Lri[ix, 1] + 1 \ Lri[ix, 2] + 1|]) / den
            }
        }
    }
    CDm[4, .] = _xcs_cd(E)
    lrout = J(nx, 6, .)
    for (ix = 1; ix <= nx; ix = ix + 1) {
        for (x = 1; x <= 2; x = x + 1) {
            u = LR[., 2 * (ix - 1) + x]
            keep = select(u, u :< .)
            lrout[ix, 3 * (x - 1) + 1] = mean(keep)
            lrout[ix, 3 * (x - 1) + 2] = sqrt(variance(keep) / rows(keep))
            lrout[ix, 3 * (x - 1) + 3] = rows(keep)
        }
    }

    st_matrix("_xcs_F", F)
    st_matrix("_xcs_RS", RS)
    st_matrix("_xcs_NS", NS)
    st_matrix("_xcs_tests", tests)
    st_matrix("_xcs_boot", boot)
    st_matrix("_xcs_phi", phis)
    st_matrix("_xcs_Vphi", Vphi)
    st_matrix("_xcs_CD", CDm)
    st_matrix("_xcs_LRi", LR)
    st_matrix("_xcs_LR", lrout)
    st_numscalar("_xcs_N", N)
    st_numscalar("_xcs_n", n)
}

end
