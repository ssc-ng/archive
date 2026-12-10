*! xttwfeqr_montecarlo.do  1.0.0  01dec2026
*  Monte Carlo replication of Section 5 / Table I of
*  Chiang, Galvao, Wei & Wu (2026), "Two-Way Fixed-Effects Panel Quantile Regression"
*  Author: Dr Merwan Roudane (merwanroudane920@gmail.com)
*
*  Designs (eq. 21):  y_it = x_it*beta0 + eps_it,  beta0 = 1,  x_it ~ U(0, b_i)
*                     eps_it = s_i k_i (1 + x_it)(e_it - q_i)
*    SN  : e ~ N(0,1), s_i = 1, b_i = 2, k_i = 1 (first half) / 2 (second half)
*    SC  : e ~ chi2(3), b_i = 2, (s_i,k_i) = (1,1) first half, (-1,2) second half
*    SC2 : SC with one fifth of the individuals of the first type
*    SH  : chi2(3), k_i = 1+2u_i, b_i = 3-2u_i, u_i=(i-1)/(N-1), s_i = +1 odd i, -1 even i
*  Individual and time effects are zero (no loss of generality, Sec 2.1).
*
*  For each configuration the do-file prints, like Table I:
*    Thm 1 = sqrt(NT)(B_N/T + D_N/N) computed by quadrature from (5)-(8),
*    the Monte Carlo bias x sqrt(NT) of FE (with its s.e.), z = (FE - Thm1)/s.e.,
*    the bias of ABC and SPJ, and the coverage of nominal 95% intervals:
*    FE and ABC with Omega-hat/NT, SPJ with V_J (Theorem 4) and with Omega-hat/NT.
*
*  Usage:  do xttwfeqr_montecarlo.do          (default: 200 replications, N = T = 50)
*  The paper uses 2000 replications; set the local reps below accordingly.

clear
set more off
set linesize 120
local reps 200
local N 50
local T 50
set seed 20261201

* ---------------------------------------------------------------------
*  Theorem 1 prediction by quadrature (eqs. 5-8)
* ---------------------------------------------------------------------
capture mata: mata drop _mc_theory()
mata:
real rowvector _mc_theory(real scalar tau, real colvector k, real colvector s,
                          real colvector b, real scalar chi)
{
    real scalar N, i, q, fe, fed, a, mu, H, c, Bsum, abar, cbar, Hbar, v, ng
    real colvector x, w, sig, f0, f1, ai, ci
    N = rows(k)
    ng = 4001
    ai = J(N, 1, 0)
    ci = J(N, 1, 0)
    Hbar = 0
    for (i = 1; i <= N; i = i + 1) {
        x = rangen(0, b[i], ng)
        w = J(ng, 1, 1)
        w[1] = 0.5
        w[ng] = 0.5
        w = w :/ sum(w)
        sig = k[i] :* (1 :+ x)
        if (s[i] == 1) q = tau
        else q = 1 - tau
        if (chi == 1) {
            q = invchi2(3, q)
            fe = chi2den(3, q)
            fed = fe * (1/(2*q) - 0.5)
        }
        else {
            q = invnormal(q)
            fe = normalden(q)
            fed = -q * fe
        }
        f0 = fe :/ sig
        f1 = s[i] :* fed :/ (sig :* sig)
        a = sum(w :* f0)
        mu = sum(w :* f0 :* x) / a
        H = sum(w :* f0 :* (x :- mu) :^ 2)
        c = sum(w :* f1 :* (x :- mu))
        ai[i] = a
        ci[i] = c
        Hbar = Hbar + H / N
    }
    v = tau * (1 - tau)
    Bsum = -(v/2) / Hbar * mean(ci :/ (ai :^ 2))
    abar = mean(ai)
    cbar = mean(ci)
    return((Bsum, -(v/2) / Hbar * cbar / (abar*abar)))
}
end

* ---------------------------------------------------------------------
*  one design x quantile configuration
* ---------------------------------------------------------------------
capture program drop _mc_one
program define _mc_one, rclass
    args design tau N T reps
    local NT = `N'*`T'
    * individual-level design parameters
    clear
    qui set obs `N'
    qui gen long i = _n
    qui gen double u = (i-1)/(`N'-1)
    if ("`design'" == "SN") {
        qui gen double k = cond(i <= `N'/2, 1, 2)
        qui gen double s = 1
        qui gen double b = 2
        local chi 0
    }
    else if ("`design'" == "SC") {
        qui gen double k = cond(i <= `N'/2, 1, 2)
        qui gen double s = cond(i <= `N'/2, 1, -1)
        qui gen double b = 2
        local chi 1
    }
    else if ("`design'" == "SC2") {
        qui gen double k = cond(i <= `N'/5, 1, 2)
        qui gen double s = cond(i <= `N'/5, 1, -1)
        qui gen double b = 2
        local chi 1
    }
    else {
        qui gen double k = 1 + 2*u
        qui gen double s = cond(mod(i, 2) == 1, 1, -1)
        qui gen double b = 3 - 2*u
        local chi 1
    }
    mata: _th = _mc_theory(`tau', st_data(., "k"), st_data(., "s"), st_data(., "b"), `chi')
    mata: st_local("BN", strofreal(_th[1], "%20.12g"))
    mata: st_local("DN", strofreal(_th[2], "%20.12g"))
    local thm1 = sqrt(`NT')*(`BN'/`T' + `DN'/`N')
    local pooled = sqrt(`NT')*`DN'*(1/`T' + 1/`N')

    * expand to the panel
    qui expand `T'
    qui bysort i: gen int t = _n
    qui xtset i t
    if (`chi' == 1) {
        qui gen double qq = cond(s == 1, invchi2(3, `tau'), invchi2(3, 1-`tau'))
    }
    else {
        qui gen double qq = cond(s == 1, invnormal(`tau'), invnormal(1-`tau'))
    }
    qui gen double x = .
    qui gen double y = .
    qui gen double e = .

    tempname P
    tempfile res
    postfile `P' double(bfe babc bspj sefe sespj seom) using `res'
    forvalues r = 1/`reps' {
        qui replace x = b*runiform()
        if (`chi' == 1) qui replace e = rchi2(3)
        else qui replace e = rnormal()
        qui replace y = x + s*k*(1 + x)*(e - qq)
        qui xttwfeqr y x, quantile(`tau') nolog notable noheader
        tempname BF BA BS VF VS
        matrix `BF' = e(b_fe)
        matrix `BA' = e(b_abc)
        matrix `BS' = e(b_spj)
        matrix `VF' = e(V_fe)
        matrix `VS' = e(V_spj)
        post `P' (`BF'[1,1]) (`BA'[1,1]) (`BS'[1,1]) (sqrt(`VF'[1,1])) (sqrt(`VS'[1,1])) (sqrt(`VF'[1,1]))
    }
    postclose `P'
    use `res', clear
    local sq = sqrt(`NT')
    foreach v in bfe babc bspj {
        qui gen double d_`v' = `sq'*(`v' - 1)
    }
    qui summarize d_bfe
    local fe = r(mean)
    local fese = r(sd)/sqrt(r(N))
    qui summarize d_babc
    local abc = r(mean)
    qui summarize d_bspj
    local spj = r(mean)
    qui gen byte c_fe  = abs(bfe  - 1) <= 1.959964*sefe
    qui gen byte c_abc = abs(babc - 1) <= 1.959964*sefe
    qui gen byte c_spjJ = abs(bspj - 1) <= 1.959964*sespj
    qui gen byte c_spjO = abs(bspj - 1) <= 1.959964*seom
    foreach v in c_fe c_abc c_spjJ c_spjO {
        qui summarize `v', meanonly
        local `v' = 100*r(mean)
    }
    qui summarize bspj
    local sdspj = r(sd)
    qui summarize bfe
    local sdfe = r(sd)
    di as txt %-4s "`design'" %6.2f `tau' as res %7.2f `thm1' %7.2f `fe' " (" %4.2f `fese' ")" ///
        %6.1f (`fe' - `thm1')/`fese' %6.1f (`fe' - `pooled')/`fese' ///
        %7.2f `abc' %7.2f `spj' "  " %5.1f `c_fe' %6.1f `c_abc' %6.1f `c_spjJ' %6.1f `c_spjO' ///
        %6.2f `sdspj'/`sdfe'
    return scalar thm1 = `thm1'
    return scalar fe = `fe'
end

* ---------------------------------------------------------------------
*  run the 14 configurations of the paper (Table I layout)
* ---------------------------------------------------------------------
di
di as txt "Monte Carlo: N = T = `N', `reps' replications (paper: 2000)"
di as txt "{hline 92}"
di as txt "                         bias (x sqrt(NT))                         coverage (per cent)"
di as txt "Des.  tau  Thm1     FE  (s.e.)    z zpool    ABC    SPJ     FE   ABC  SPJ_J SPJ_O sd ratio"
di as txt "{hline 92}"
foreach tau in 0.10 0.25 0.50 {
    _mc_one SN `tau' `N' `T' `reps'
}
foreach tau in 0.10 0.25 0.50 0.75 0.90 {
    _mc_one SC `tau' `N' `T' `reps'
}
_mc_one SC2 0.50 `N' `T' `reps'
foreach tau in 0.10 0.25 0.50 0.75 0.90 {
    _mc_one SH `tau' `N' `T' `reps'
}
di as txt "{hline 92}"
di as txt "Thm1: sqrt(NT)(B_N/T + D_N/N) by quadrature; z: (FE - Thm1)/s.e.; zpool: same with the"
di as txt "identical-individuals prediction sqrt(NT) D_N (1/T + 1/N).  SPJ_J uses V_J (Theorem 4),"
di as txt "SPJ_O uses Omega-hat/NT.  sd ratio: Monte Carlo sd(SPJ)/sd(FE).  Compare with Table I."
