*! xtpsvarcsd_montecarlo 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
* Monte Carlo checks of xtpsvarcsd on the simulation designs of the papers.
* The published results (xtpsvarcsd_montecarlo_results.txt) used more replications;
* set the local R below to repeat them. With R = 20 the file runs in about
* 40 minutes; the Bayesian designs dominate the time.
*
*   1. Huang (2008), Table 2: bias of OLS, FM, UFM and AUG
*   2. Rebucci (2010): FE, MG and Anderson-Hsiao in a short dynamic panel
*   3. Nazlioglu and Karul (2024): size and power of the causality test
*   4. Gilhooly, Weale and Wieladek (2012): hbayes with one variable
*   5. Koop and Korobilis (2016): posterior probabilities of the restrictions
*   6. Canova and Ciccarelli (2009): index model, constant theta
*   7. Canova and Ciccarelli (2004): tvp, unit coefficients

version 14.0
clear all
set more off
local R 20
if ("$MCREPS" != "") local R $MCREPS
set seed 20261216

* ----------------------------------------------------------------------
* tools
* ----------------------------------------------------------------------
mata:
// panel in long form: unit, time, then the columns of Y (T x N*G)
void mcput(real matrix Y, real scalar G, string rowvector names)
{
    real matrix D
    real scalar i, N, T
    T = rows(Y)
    N = cols(Y) / G
    D = J(0, 2 + G, .)
    for (i = 1; i <= N; i++) {
        D = D \ (J(T, 1, i), (1::T), Y[|1, (i - 1) * G + 1 \ T, i * G|])
    }
    stata("quietly drop _all")
    st_addobs(rows(D))
    (void) st_addvar("double", ("id", "t", names))
    st_store(., ("id", "t", names), D)
    stata("quietly xtset id t")
}

// VAR(1) for each unit: y_t = A_i y_t-1 + e_t, burn-in bu, returns T x N*G
real matrix mcvar(real scalar N, real scalar T, pointer(real matrix) colvector A,
    real matrix E, real scalar bu)
{
    real matrix Y, y
    real scalar i, t, G
    G = rows(*A[1])
    Y = J(T, N * G, .)
    for (i = 1; i <= N; i++) {
        y = J(T + bu, G, 0)
        for (t = 2; t <= T + bu; t++) {
            y[t, .] = y[t - 1, .] * (*A[i])' + E[|t, (i - 1) * G + 1 \ t, i * G|]
        }
        Y[|1, (i - 1) * G + 1 \ T, i * G|] = y[|bu + 1, 1 \ T + bu, G|]
    }
    return(Y)
}
end

* ----------------------------------------------------------------------
* 1. Huang (2008): A = (.5, .1 \ -.5, 1.1), three factors, loadings N(.1, 1)
* ----------------------------------------------------------------------
capture program drop mc_huang
program define mc_huang
    args N T R
    tempname B
    matrix `B' = J(`R', 16, .)
    forvalues r = 1/`R' {
        mata: A = J(`N', 1, NULL)
        mata: for (i = 1; i <= `N'; i++) A[i] = &((.5, .1 \ -.5, 1.1))
        mata: f = rnormal(`T' + 50, 3, 0, 1)
        mata: E = J(`T' + 50, 0, .)
        mata: for (i = 1; i <= `N'; i++) E = E, f * rnormal(2, 3, .1, 1)' + rnormal(`T' + 50, 2, 0, 1)
        mata: mcput(mcvar(`N', `T', A, E, 50), 2, ("y1", "y2"))
        local c 0
        foreach m in ols fm ufm aug {
            capture quietly xtpsvarcsd fmvar y1 y2, method(`m') kernel(parzen) bwidth(5) notable
            if (_rc == 0) {
                matrix `B'[`r', `c' * 4 + 1] = (_b[y1:L.y1], _b[y1:L.y2], _b[y2:L.y1], _b[y2:L.y2])
            }
            local ++c
        }
    }
    mata: b = st_matrix("`B'")
    mata: m = J(4, 4, .)
    mata: for (j = 1; j <= 16; j++) m[ceil(j / 4), mod(j - 1, 4) + 1] = mean(select(b[., j], b[., j] :< .))
    di as txt _n "Huang (2008), N = `N', T = `T', `R' replications: bias"
    di as txt "rows OLS FM UFM AUG; columns A11 A12 A21 A22"
    mata: round(m :- (.5, .1, -.5, 1.1), .001)
end

* ----------------------------------------------------------------------
* 2. Rebucci (2010): z = b_i x(-1) + a_i + e, x = z(-1) + a_i + e
*    lambda (coefficient of z on its own lag) is 0, beta = b
* ----------------------------------------------------------------------
capture program drop mc_rebucci
program define mc_rebucci
    args N T b om R
    tempname B
    matrix `B' = J(`R', 6, .)
    forvalues r = 1/`R' {
        mata: A = J(`N', 1, NULL)
        mata: E = J(`T' + 50, 0, .)
        mata: for (i = 1; i <= `N'; i++) A[i] = &((0, `b' + (2 * runiform(1, 1) - 1) * `om' * (1 - `b') \ 1, 0))
        mata: for (i = 1; i <= `N'; i++) E = E, rnormal(`T' + 50, 2, 0, 1) :+ rnormal(1, 2, 1, 1)
        mata: mcput(mcvar(`N', `T', A, E, 50), 2, ("y1", "y2"))
        capture quietly xtpsvarcsd pool y1 y2, notable
        if (_rc == 0) {
            local c 0
            tempname bb
            foreach w in mg fe iv {
                local ++c
                matrix `bb' = e(b_`w')
                matrix `B'[`r', `c'] = `bb'[1, colnumb(`bb', "y1:L.y1")]
                matrix `B'[`r', `c' + 3] = `bb'[1, colnumb(`bb', "y1:L.y2")]
            }
        }
    }
    di as txt _n "Rebucci (2010), N = `N', T = `T', beta = `b', omega = `om', `R' replications"
    di as txt "mean: lambda (true 0) MG FE IV | beta (true `b') MG FE IV"
    mata: round(mean(st_matrix("`B'")), .001)
end

* ----------------------------------------------------------------------
* 3. Nazlioglu and Karul (2024), experiment 1: y2 causes y1 when pw = 1
* ----------------------------------------------------------------------
capture program drop mc_nk
program define mc_nk
    args N T pw R
    tempname B
    matrix `B' = J(`R', 4, .)
    forvalues r = 1/`R' {
        mata: A = J(`N', 1, NULL)
        mata: F = J(`T' + 50, 2, 0)
        mata: z = rnormal(`T' + 50, 2, 0, 1)
        mata: for (t = 2; t <= `T' + 50; t++) F[t, .] = .5 * F[t - 1, .] + z[t, .]
        mata: E = J(`T' + 50, 0, .)
        mata: for (i = 1; i <= `N'; i++) A[i] = &((1, `pw' * (.05 + .2 * runiform(1, 1) - .1) \ 0, 1))
        mata: for (i = 1; i <= `N'; i++) E = E, rnormal(`T' + 50, 2, 0, 1) :* sqrt(.5 :+ runiform(1, 2))
        mata: Y = mcvar(`N', `T', A, E, 50)
        * the factors enter the levels, loadings U(0, .5)
        mata: for (i = 1; i <= `N'; i++) Y[|1, 2 * i - 1 \ `T', 2 * i|] = Y[|1, 2 * i - 1 \ `T', 2 * i|] + F[|51, 1 \ `T' + 50, 2|] * (.5 * runiform(2, 2))'
        mata: mcput(Y, 2, ("y1", "y2"))
        local c 0
        foreach m in panic panicca {
            capture quietly xtpsvarcsd causality y1 y2, method(`m') lags(1) dmax(1) factors(2)
            if (_rc == 0) {
                tempname P
                matrix `P' = r(table)
                forvalues k = 1/`=rowsof(`P')' {
                    if (`P'[`k', 1] == 2 & `P'[`k', 2] == 1) {
                        matrix `B'[`r', `c' + 1] = (`P'[`k', 4] < .05)
                        matrix `B'[`r', `c' + 3] = (`P'[`k', 6] < .05)
                    }
                }
            }
            local ++c
        }
    }
    di as txt _n "Nazlioglu and Karul (2024), N = `N', T = `T', power = `pw', `R' replications"
    di as txt "rejection rate at 5%: P PANIC, P PANICCA, Pm PANIC, Pm PANICCA"
    mata: round(mean(st_matrix("`B'")), .001)
end

* ----------------------------------------------------------------------
* 4. Gilhooly, Weale and Wieladek (2012), case I: y = .6 y(-1) + th_c f + e, no constant
* ----------------------------------------------------------------------
capture program drop mc_gww
program define mc_gww
    args T C R
    tempname B
    matrix `B' = J(`R', 1, .)
    forvalues r = 1/`R' {
        mata: f = rnormal(`T' + 51, 1, 0, 1)
        mata: A = J(`C', 1, NULL)
        mata: E = J(`T' + 51, 0, .)
        mata: for (i = 1; i <= `C'; i++) A[i] = &(.6)
        mata: for (i = 1; i <= `C'; i++) E = E, (.2 + .1 * rnormal(1, 1, 0, 1)) * f + rnormal(`T' + 51, 1, 0, 1)
        mata: mcput(mcvar(`C', `T' + 1, A, E, 50), 1, ("y"))
        capture quietly xtpsvarcsd hbayes y, noconstant factors(1) draws(2000) burn(1000) thin(2) step(1) notable nodots
        if (_rc == 0) matrix `B'[`r', 1] = _b[y:L.y]
    }
    di as txt _n "Gilhooly et al. (2012), case I, T = `T', C = `C', `R' replications"
    di as txt "mean of the common coefficient (true .6) and RMSE"
    mata: b = select(st_matrix("`B'"), st_matrix("`B'") :< .)
    mata: round((mean(b), sqrt(mean((b :- .6):^2))), .001)
end

* ----------------------------------------------------------------------
* 5. Koop and Korobilis (2016): three units, two variables, T = 50
* ----------------------------------------------------------------------
capture program drop mc_kk
program define mc_kk
    args R T
    if ("`T'" == "") local T 50
    tempname MD MC MS
    matrix `MD' = J(3, 3, 0)
    matrix `MC' = J(3, 3, 0)
    matrix `MS' = J(3, 3, 0)
    mata: AK = (.7, 0, .2, .2, 0, 0 \ 0, .7, .3, .3, 0, 0 \ 0, 0, .6, .5, 0, 0 \ 0, 0, 0, .5, 0, 0 \ .3, .4, 0, 0, .6, .5 \ .2, .4, 0, 0, 0, .5)
    mata: SK = (1, 0, .5, .5, 0, 0 \ 0, 1, .5, .5, 0, 0 \ .5, .5, 1, .5, 0, 0 \ .5, .5, .5, 1, 0, 0 \ 0, 0, 0, 0, 1, 0 \ 0, 0, 0, 0, 0, 1)
    mata: LK = cholesky(SK + 1e-9 * I(6))
    forvalues r = 1/`R' {
        mata: A = J(1, 1, NULL)
        mata: A[1] = &AK
        mata: E = (LK * rnormal(6, `T' + 51, 0, 1))'
        * one six-variable system: units 1-3 hold variables (1,2), (3,4), (5,6)
        mata: mcput(mcvar(1, `T' + 1, A, E, 50), 2, ("y1", "y2"))
        capture quietly xtpsvarcsd s4 y1 y2, draws(4000) burn(1000) thin(4) step(2) preset(montecarlo) nostandardize notable nodots
        if (_rc == 0) {
            mata: st_replacematrix("`MD'", st_matrix("`MD'") + editmissing(st_matrix("e(p_di)"), 0) / `R')
            mata: st_replacematrix("`MC'", st_matrix("`MC'") + editmissing(st_matrix("e(p_csh)"), 0) / `R')
            mata: st_replacematrix("`MS'", st_matrix("`MS'") + editmissing(st_matrix("e(p_si)"), 0) / `R')
        }
    }
    foreach m in `MD' `MC' `MS' {
        mata: st_replacematrix("`m'", st_matrix("`m'") :/ (1 :- I(3)))
    }
    di as txt _n "Koop and Korobilis (2016), T = `T', `R' replications: mean posterior probability that the restriction holds"
    di as txt "paper, T = 50: DI holds except (1,2) and (3,1) (probability 0); CSH (1,2) .072, (1,3) .055, (2,3) .543;"
    di as txt "SI (1,2) .238, (1,3) .983, (2,3) .920"
    matlist `MD', title("No dynamic interdependency (row unit, column unit)") format(%5.2f)
    matlist `MC', title("Cross-section homogeneity") format(%5.2f)
    matlist `MS', title("No static interdependency") format(%5.2f)
end

* ----------------------------------------------------------------------
* 6. Canova and Ciccarelli (2009): index model with constant theta
* ----------------------------------------------------------------------
capture program drop mc_index
program define mc_index
    args R
    tempname B
    matrix `B' = J(`R', 6, .)
    mata: tru = (.05, .10, .15, .20, .05, -.05)
    mata: AI = tru[1] * J(6, 6, 1)
    mata: for (i = 1; i <= 3; i++) AI = AI + tru[1 + i] * (((1::3) :== i) # J(2, 1, 1)) * (((1::3) :== i) # J(2, 1, 1))'
    mata: for (g = 1; g <= 2; g++) AI = AI + tru[4 + g] * (J(3, 1, 1) # ((1::2) :== g)) * (J(3, 1, 1) # ((1::2) :== g))'
    mata: LI = cholesky(.5 * I(6) + .5 * J(6, 6, .3))
    forvalues r = 1/`R' {
        mata: A = J(1, 1, NULL)
        mata: A[1] = &AI
        mata: Y = mcvar(1, 150, A, (LI * rnormal(6, 250, 0, 1))', 100)
        mata: mcput(Y, 2, ("y1", "y2"))
        capture quietly xtpsvarcsd index y1 y2, notvp nostandardize draws(1000) burn(500) thin(2) step(2) notable nodots
        if (_rc == 0) {
            mata: TH = st_matrix("e(theta)")
            mata: X = select(TH, TH[., 2] :== max(TH[., 2]))
            mata: Bm = st_matrix("`B'")
            mata: Bm[`r', .] = X[., 5]'
            mata: st_replacematrix("`B'", Bm)
        }
    }
    di as txt _n "Canova and Ciccarelli (2009), constant theta, N = 3, G = 2, T = 150, `R' replications"
    di as txt "true theta: common, unit 1-3, variable 1-2; then the mean of the posterior medians"
    mata: tru \ mean(st_matrix("`B'"))
end

* ----------------------------------------------------------------------
* 7. Canova and Ciccarelli (2004): tvp, heterogeneous constant coefficients
* ----------------------------------------------------------------------
capture program drop mc_tvp
program define mc_tvp
    args R
    tempname B
    matrix `B' = J(`R', 6, .)
    mata: AT = J(6, 6, 0)
    mata: for (i = 1; i <= 3; i++) AT[|2 * i - 1, 2 * i - 1 \ 2 * i, 2 * i|] = (.5, .1 \ .2, .4) + (i - 2) * (.1, 0 \ 0, .1)
    mata: LT = cholesky(.5 * I(6) + .5 * J(6, 6, .3))
    forvalues r = 1/`R' {
        mata: A = J(1, 1, NULL)
        mata: A[1] = &AT
        mata: Y = mcvar(1, 150, A, (LT * rnormal(6, 250, 0, 1))', 100)
        mata: mcput(Y, 2, ("y1", "y2"))
        capture quietly xtpsvarcsd tvp y1 y2, draws(1000) burn(500) thin(2) step(2) notable nodots
        if (_rc == 0) {
            * first own-lag coefficient of each equation, unit by unit
            mata: U = st_matrix("e(b_units)")
            mata: Bm = st_matrix("`B'")
            mata: k = (cols(U) - 1) / 2
            mata: for (i = 1; i <= 3; i++) Bm[`r', (2 * i - 1, 2 * i)] = (U[i, 2], U[i, 1 + k + 2])
            mata: st_replacematrix("`B'", Bm)
        }
    }
    di as txt _n "Canova and Ciccarelli (2004), N = 3, G = 2, T = 150, `R' replications"
    di as txt "own-lag coefficients y1:L.y1 and y2:L.y2, units 1-3: true, then the mean of the posterior means"
    mata: (.4, .3, .5, .4, .6, .5) \ mean(st_matrix("`B'"))
end

* ----------------------------------------------------------------------
* run
* ----------------------------------------------------------------------
timer clear 1
timer on 1
mc_huang 10 100 `R'
mc_rebucci 50 50 .2 0 `R'
mc_rebucci 50 20 .2 0 `R'
mc_nk 10 100 0 `R'
mc_nk 10 100 1 `R'
mc_gww 10 20 `R'
mc_kk `R' 50
mc_kk `R' 200
mc_index `R'
mc_tvp `R'
timer off 1
timer list 1
