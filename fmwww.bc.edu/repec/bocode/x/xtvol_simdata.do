* xtvol_simdata.do
* Creates a simulated daily panel used by xtvol_example.do and xtvol_cert.do.
* N = 10 markets, T = 1000 days. True data-generating process for r:
*   r(it)  = 0.02 + 0.10 x(it) + e(it),  e = sqrt(h) z,  z ~ standardized t(7)
*   h(it)  = exp(w_i + 0.30 epu(it)) + 0.04 e(t-1)^2 + 0.08 e(t-1)^2 1[e(t-1)<0] + 0.86 h(t-1)
*   rv(it) = realized measure, ln rv = ln h - 0.1 + 0.1 z + 0.25 u
*   r2(it) = second series, GARCH(1,1); DCC(0.05, 0.90) correlation with r, unconditional 0.4
*   ip     = monthly variable (constant within 22-day months), month = month index
version 15
clear
capture mata: mata drop xvsim()
local N = 10
local T = 1000
mata:
void xvsim(real scalar N, real scalar T)
{
    real matrix out
    real colvector w, epu, ipm, x, z, z2, e, e2, h, h2, r, r2, rv, mo
    real scalar i, t, row, nm, df, q11, q22, q12, rt
    real colvector nz
    df  = 7
    w   = ln(runiform(N, 1)*0.04 :+ 0.02)
    out = J(N*T, 10, .)
    row = 0
    nm  = ceil(T/22)
    for (i=1; i<=N; i++) {
        mo  = ceil((1::T)/22)
        ipm = J(nm, 1, 0)
        for (t=2; t<=nm; t++) ipm[t] = 0.7*ipm[t-1] + rnormal(1, 1, 0, 1)
        epu = J(T, 1, 0)
        for (t=2; t<=T; t++) epu[t] = 0.8*epu[t-1] + 0.6*rnormal(1, 1, 0, 1)
        x  = rnormal(T, 1, 0, 1)
        z  = rt(T, 1, df)*sqrt((df-2)/df)
        /* r2: DCC(1,1) correlation with r, a = 0.05, b = 0.90, unconditional 0.4
           (same random draws as before, so every other series is unchanged) */
        nz  = rnormal(T, 1, 0, 1)
        z2  = J(T, 1, .)
        q11 = 1
        q22 = 1
        q12 = 0.4
        for (t=1; t<=T; t++) {
            rt = q12/sqrt(q11*q22)
            z2[t] = rt*z[t] + sqrt(1 - rt^2)*nz[t]
            q11 = (0.05*z[t]^2 + 0.90*q11) + 0.05
            q22 = (0.05*z2[t]^2 + 0.90*q22) + 0.05
            q12 = (0.05*z[t]*z2[t] + 0.90*q12) + 0.05*0.4
        }
        h  = J(T, 1, .); e = J(T, 1, .); h2 = J(T, 1, .); e2 = J(T, 1, .)
        h[1]  = exp(w[i])/(1-0.94)
        e[1]  = sqrt(h[1])*z[1]
        h2[1] = 0.02/(1-0.96)
        e2[1] = sqrt(h2[1])*z2[1]
        for (t=2; t<=T; t++) {
            h[t]  = exp(w[i] + 0.3*epu[t]) + 0.04*e[t-1]^2 + 0.08*e[t-1]^2*(e[t-1]<0) + 0.86*h[t-1]
            e[t]  = sqrt(h[t])*z[t]
            h2[t] = 0.02 + 0.06*e2[t-1]^2 + 0.90*h2[t-1]
            e2[t] = sqrt(h2[t])*z2[t]
        }
        r  = (0.02 :+ 0.10*x) + e
        r2 = 0.01 :+ e2
        rv = exp(ln(h) :- 0.1 + 0.1*z + 0.25*rnormal(T, 1, 0, 1))
        out[|row+1, 1 \ row+T, 10|] = (J(T, 1, i), (1::T), r, r2, x, epu, ipm[mo], mo, rv, h)
        row = row + T
    }
    st_addobs(N*T)
    (void) st_addvar("double", ("id", "t", "r", "r2", "x", "epu", "ip", "month", "rv", "htrue"))
    st_store(., ("id", "t", "r", "r2", "x", "epu", "ip", "month", "rv", "htrue"), out)
}
end
mata: xvsim(`N', `T')
xtset id t
label variable r     "Return, market i"
label variable r2    "Second return series"
label variable x     "Mean regressor"
label variable epu   "Uncertainty index (variance regressor)"
label variable ip    "Monthly macro variable"
label variable month "Month index (22 trading days)"
label variable rv    "Realized variance"
label variable htrue "True conditional variance of r"
