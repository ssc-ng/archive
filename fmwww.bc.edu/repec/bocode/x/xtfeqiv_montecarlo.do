*! xtfeqiv_montecarlo.do  1.0.0  02dec2026
*  Monte Carlo replication of Tables 1 and 2 of
*  Arellano, Higgins & Weidner (2026), "Quantile Methods in Large Panels with Fixed Effects"
*  Author: Dr Merwan Roudane (merwanroudane920@gmail.com)
*
*  Design (eq. 21):
*     y_it = 100 (alpha_i + x_it + (1 + 0.5 x_it) eps_it)
*     x_it = 0.3 alpha_i + z_it + rho eps_it,   z_it = 0.3 alpha_i + eta_it
*     eta ~ chi2(3), alpha ~ U[0,1], eps ~ N(0,1);   theta(tau) = 100 + 50 Phi^-1(tau)
*  rho = 0   : exogenous regressor  (Table 1)  -> xtfeqiv y x
*  rho = 0.5 : endogenous regressor (Table 2)  -> xtfeqiv y (x = z)
*
*  Reported: bias, std, rmse of FE, MJ(S) with S = max(S_min, floor(T/2)), JK(S) and SPJ,
*  next to the paper's numbers, plus the coverage of nominal 95% intervals for FE and MJ
*  (an addition: the paper does not report coverage).
*  The paper uses N = 1000 and 1000 replications; the defaults below are smaller so that
*  the do-file runs in reasonable time. Increase reps for a closer replication.

clear
set more off
set linesize 120
set seed 20261202

local N    1000
local reps 100
local repsiv 30

capture program drop _mcx_one
program define _mcx_one, rclass
    args N T tau rho reps opts
    tempname P
    tempfile res
    postfile `P' double(bfe bmj bjk bspj sefe semj) using `res'
    local th0 = 100 + 50*invnormal(`tau')
    forvalues r = 1/`reps' {
        quietly {
            clear
            set obs `=`N'*`T''
            gen long id = ceil(_n/`T')
            gen int t = _n - (id-1)*`T'
            bysort id (t): gen double a = runiform() if _n == 1
            bysort id (t): replace a = a[1]
            sort id t
            xtset id t
            gen double eps = rnormal()
            gen double z = 0.3*a + rchi2(3)
            gen double x = 0.3*a + z + `rho'*eps
            gen double y = 100*(a + x + (1 + 0.5*x)*eps)
        }
        if (`rho' == 0) {
            quietly xtfeqiv y x, quantile(`tau') `opts' nolog notable noheader
        }
        else {
            quietly xtfeqiv y (x = z), quantile(`tau') `opts' nolog notable noheader
        }
        tempname F M J S VF VM
        matrix `F' = e(b_fe)
        matrix `M' = e(b_mj)
        matrix `VF' = e(V_fe)
        matrix `VM' = e(V_mj)
        local bj = .
        local bs = .
        if (e(jk) == 1) {
            matrix `J' = e(b_jk)
            local bj = `J'[1,1]
        }
        if (e(spj) == 1) {
            matrix `S' = e(b_spj)
            local bs = `S'[1,1]
        }
        post `P' (`F'[1,1]) (`M'[1,1]) (`bj') (`bs') (sqrt(`VF'[1,1])) (sqrt(`VM'[1,1]))
    }
    postclose `P'
    use `res', clear
    foreach v in bfe bmj bjk bspj {
        quietly summarize `v'
        return scalar b_`v' = r(mean) - `th0'
        return scalar s_`v' = r(sd)
        return scalar r_`v' = sqrt((r(mean) - `th0')^2 + r(sd)^2)
    }
    quietly gen byte cf = abs(bfe - `th0') <= 1.959964*sefe
    quietly gen byte cm = abs(bmj - `th0') <= 1.959964*semj
    quietly summarize cf, meanonly
    return scalar cov_fe = 100*r(mean)
    quietly summarize cm, meanonly
    return scalar cov_mj = 100*r(mean)
end

capture program drop _mcx_row
program define _mcx_row
    args lab b s r pb ps
    di as txt %-8s "`lab'" as res %9.3f `b' %8.3f `s' %8.3f `r' as txt "   paper:" as res %8.3f `pb' %8.3f `ps'
end

* ---------------------------------------------------------------------
*  Table 1: exogenous regressor (rho = 0), N = `N', T = 10, 20
* ---------------------------------------------------------------------
* paper values (bias, std) for S = T/2, Table 1
matrix P1 = ( 3.565, 2.379, -0.033, 2.740,  0.583, 2.666,  0.242, 3.101 \ ///
              1.785, 1.706, -0.020, 1.874,  0.144, 1.852,  0.027, 2.021 \ ///
              0.037, 2.109,  0.038, 2.288,  0.038, 2.334,  0.028, 2.538 \ ///
              0.045, 1.469,  0.057, 1.606,  0.054, 1.591,  0.073, 1.705 \ ///
             -1.785, 2.155,  0.435, 2.408,  1.050, 2.485,  1.487, 2.754 \ ///
             -0.958, 1.472,  0.012, 1.622, -0.075, 1.605, -0.006, 1.728 )
di
di as txt "{bf:Table 1 replication: exogenous regressor, N = `N', `reps' replications (paper: 1000)}"
local row = 0
foreach tau in 0.2 0.5 0.7 {
    foreach T in 10 20 {
        local ++row
        _mcx_one `N' `T' `tau' 0 `reps' "jk"
        di
        di as txt "tau = `tau', T = `T'" _col(12) "     bias     std    rmse            bias     std"
        _mcx_row "FE-QR" r(b_bfe) r(s_bfe) r(r_bfe) P1[`row',1] P1[`row',2]
        _mcx_row "MJ" r(b_bmj) r(s_bmj) r(r_bmj) P1[`row',3] P1[`row',4]
        _mcx_row "JK" r(b_bjk) r(s_bjk) r(r_bjk) P1[`row',5] P1[`row',6]
        _mcx_row "SPJ" r(b_bspj) r(s_bspj) r(r_bspj) P1[`row',7] P1[`row',8]
        di as txt "coverage of 95% intervals: FE " as res %5.1f r(cov_fe) as txt "   MJ " as res %5.1f r(cov_mj)
    }
}

* ---------------------------------------------------------------------
*  Table 2: endogenous regressor (rho = 0.5), N = `N', T = 20
* ---------------------------------------------------------------------
matrix P2 = ( 0.739, 1.542, -0.402, 1.706, -0.406, 1.837 \ ///
             -0.694, 1.406, -0.085, 1.542, -0.094, 1.653 \ ///
             -1.732, 1.537, -0.122, 1.681, -0.140, 1.815 )
di
di as txt "{bf:Table 2 replication: endogenous regressor, N = `N', T = 20, `repsiv' replications (paper: 1000)}"
local row = 0
foreach tau in 0.2 0.5 0.7 {
    local ++row
    _mcx_one `N' 20 `tau' 0.5 `repsiv' ""
    di
    di as txt "tau = `tau', T = 20" _col(12) "     bias     std    rmse            bias     std"
    _mcx_row "FE-QIV" r(b_bfe) r(s_bfe) r(r_bfe) P2[`row',1] P2[`row',2]
    _mcx_row "MJ" r(b_bmj) r(s_bmj) r(r_bmj) P2[`row',3] P2[`row',4]
    _mcx_row "SPJ" r(b_bspj) r(s_bspj) r(r_bspj) P2[`row',5] P2[`row',6]
    di as txt "coverage of 95% intervals: FE-QIV " as res %5.1f r(cov_fe) as txt "   MJ " as res %5.1f r(cov_mj)
}
