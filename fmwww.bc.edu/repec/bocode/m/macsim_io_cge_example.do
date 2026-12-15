* io_cge_example.do
* Input-output and computable general equilibrium (CGE) models in macsim.
* macsim solves any system of (nonlinear) simultaneous equations period by period, so
* an input-output model and a small CGE model are written as equations and solved,
* shocked and compared like any other macsim model.
*
*   A. Input-output (Leontief) model with 3 sectors: quantity model, price model,
*      output and employment multipliers, checked against the Leontief inverse
*   B. A two-sector CGE model (Cobb-Douglas production and demand, two factors):
*      calibration to a benchmark, productivity and labour-supply shocks, welfare
* Graphs are named g_*.

clear all
set more off
version 15

* ==================================================================
* A. INPUT-OUTPUT MODEL (agriculture, industry, services)
* ==================================================================
* technical coefficients a_ij (input of sector i per unit of output of sector j)
matrix A = (0.15, 0.10, 0.05 \ ///
            0.20, 0.30, 0.15 \ ///
            0.10, 0.15, 0.20)
matrix rownames A = agr ind ser
matrix colnames A = agr ind ser
* jobs per unit of output
matrix L = (2.0, 0.8, 1.2)

clear
set obs 11
gen year = 2019 + _n
tsset year
* final demand grows 3% a year
gen double f1 = 50*1.03^(year - 2020)
gen double f2 = 80*1.03^(year - 2020)
gen double f3 = 120*1.03^(year - 2020)
* value-added cost per unit of output (price model); prices are 1 in the baseline
gen double vac1 = 1 - (A[1,1] + A[2,1] + A[3,1])
gen double vac2 = 1 - (A[1,2] + A[2,2] + A[3,2])
gen double vac3 = 1 - (A[1,3] + A[2,3] + A[3,3])
foreach v in x1 x2 x3 va1 va2 va3 gdp emp p1 p2 p3 cpi {
    gen double `v' = .
}
label variable x1 "Output, agriculture"
label variable x2 "Output, industry"
label variable x3 "Output, services"
label variable emp "Employment (jobs)"

macsim create io
forvalues i = 1/3 {
    forvalues j = 1/3 {
        macsim param a`i'`j' = `=A[`i',`j']'
    }
    macsim param l`i' = `=L[1,`i']'
}
* quantity model: x_i = sum_j a_ij x_j + f_i   (simultaneous)
macsim id x1: x1 = (a12*x2 + a13*x3 + f1)/(1 - a11)
macsim id x2: x2 = (a21*x1 + a23*x3 + f2)/(1 - a22)
macsim id x3: x3 = (a31*x1 + a32*x2 + f3)/(1 - a33)
macsim id va1: va1 = (1 - a11 - a21 - a31)*x1
macsim id va2: va2 = (1 - a12 - a22 - a32)*x2
macsim id va3: va3 = (1 - a13 - a23 - a33)*x3
macsim id gdp: gdp = va1 + va2 + va3
macsim id emp: emp = l1*x1 + l2*x2 + l3*x3
* price model: p_j = sum_i a_ij p_i + value-added cost_j   (simultaneous)
macsim id p1: p1 = (a21*p2 + a31*p3 + vac1)/(1 - a11)
macsim id p2: p2 = (a12*p1 + a32*p3 + vac2)/(1 - a22)
macsim id p3: p3 = (a13*p1 + a23*p2 + vac3)/(1 - a33)
macsim id cpi: cpi = (f1*p1 + f2*p2 + f3*p3)/(f1 + f2 + f3)
macsim describe
macsim solve, begin(2020) end(2030)
list year x1_base x2_base x3_base gdp_base emp_base p1_base if inlist(year, 2020, 2025, 2030), noobs
* GDP from value added equals final demand
assert reldif(gdp_base, f1 + f2 + f3) < 1e-8

* output multipliers: one more unit of final demand for each sector
forvalues j = 1/3 {
    macsim multiplier, shock(f`j') size(1) transient begin(2020) end(2020) vars(x1 x2 x3 emp gdp)
    matrix M`j' = r(M)
}
matrix MULT = (M1[1, 1..3]' , M2[1, 1..3]' , M3[1, 1..3]')
matrix rownames MULT = agr ind ser
matrix colnames MULT = agr ind ser
matrix list MULT, format(%9.4f) title("Output multipliers from macsim (column = sector of final demand)")
mata: st_matrix("LEON", luinv(I(3) - st_matrix("A")))
matrix list LEON, format(%9.4f) title("Leontief inverse (I - A)^-1")
mata: st_numscalar("maxdiff", max(abs(st_matrix("MULT") - st_matrix("LEON"))))
di as txt "largest difference between macsim multipliers and the Leontief inverse: " as res scalar(maxdiff)
matrix JOBS = (M1[1, 4], M2[1, 4], M3[1, 4])
matrix colnames JOBS = agr ind ser
matrix list JOBS, format(%9.3f) title("Employment multipliers (jobs per unit of final demand)")

* scenario: export boom in industry, final demand +20% from 2025
gen double f2_boom = cond(year >= 2025, 1.2*f2, f2)
macsim scenario boom, override(f2=f2_boom)
macsim solve, scenario(boom) begin(2020) end(2030)
* scenario: higher value-added cost in industry (wages +10%), price effects
gen double vac2_hi = cond(year >= 2025, 1.1*vac2, vac2)
macsim scenario wage, override(vac2=vac2_hi)
macsim solve, scenario(wage) begin(2020) end(2030)

preserve
keep if year == 2027
gen double dx1 = 100*(x1_boom/x1_base - 1)
gen double dx2 = 100*(x2_boom/x2_base - 1)
gen double dx3 = 100*(x3_boom/x3_base - 1)
gen double dp1 = 100*(p1_wage/p1_base - 1)
gen double dp2 = 100*(p2_wage/p2_base - 1)
gen double dp3 = 100*(p3_wage/p3_base - 1)
graph bar (asis) dx1 dx2 dx3, legend(order(1 "agriculture" 2 "industry" 3 "services") rows(1)) ///
    ytitle("% change in output") title("IO: industry export boom (+20%)", size(medium)) ///
    name(g_io_boom, replace) nodraw
graph bar (asis) dp1 dp2 dp3, legend(order(1 "agriculture" 2 "industry" 3 "services") rows(1)) ///
    ytitle("% change in price") title("IO: industry wage cost +10%", size(medium)) ///
    name(g_io_price, replace) nodraw
graph combine g_io_boom g_io_price, cols(2) title("Input-output model, 2027") name(g_io, replace)
restore

* ==================================================================
* B. A TWO-SECTOR CGE MODEL
*    X_i = A_i L_i^a_i K_i^(1-a_i)            production
*    w L_i = a_i P_i X_i, r K_i = (1-a_i) P_i X_i   factor demands
*    L1 + L2 = Lbar, K1 + K2 = Kbar             factor markets
*    Y = w Lbar + r Kbar                        household income
*    P_i C_i = b_i Y, C_i = X_i                 demand and market clearing
*    the wage is the numeraire (w = 1); by Walras' law one market clears automatically
* ==================================================================
clear
set obs 11
gen year = 2019 + _n
tsset year
* benchmark (calibration year): all prices 1
gen double w    = 1
gen double lbar = 100
gen double kbar = 100
gen double tfp1 = 100/(40^0.4*60^0.6)
gen double tfp2 = 100/(60^0.6*40^0.4)
gen double X1 = 100
gen double X2 = 100
gen double L1 = 40
gen double L2 = 60
gen double K1 = 60
gen double K2 = 40
gen double r  = 1
gen double P1 = 1
gen double P2 = 1
gen double Y  = 200
gen double C1 = 100
gen double C2 = 100
gen double cpi = 1
gen double welfare = 200

macsim create cge
macsim param a1 = 0.4 a2 = 0.6 b1 = 0.5
macsim id X1: X1 = tfp1*L1^a1*K1^(1 - a1)
macsim id X2: X2 = tfp2*L2^a2*K2^(1 - a2)
macsim id L1: L1 = a1*P1*X1/w
macsim id K1: K1 = (1 - a1)*P1*X1/r
macsim id L2: L2 = lbar - L1
macsim id K2: K2 = kbar - K1
macsim id r:  r  = (1 - a2)*P2*X2/K2
macsim id P2: P2 = w*L2/(a2*X2)
macsim id Y:  Y  = w*lbar + r*kbar
macsim id P1: P1 = b1*Y/X1
macsim id C1: C1 = b1*Y/P1
macsim id C2: C2 = (1 - b1)*Y/P2
macsim id cpi: cpi = P1^b1*P2^(1 - b1)
macsim id welfare: welfare = Y/cpi
macsim describe
macsim solve, begin(2020) end(2030)
* the benchmark is reproduced, and the second goods market clears (Walras' law)
assert reldif(X1_base, 100) < 1e-6 & reldif(P1_base, 1) < 1e-6
assert reldif(C2_base, X2_base) < 1e-6

* scenario 1: productivity in sector 1 rises 10% from 2025
gen double tfp1_hi = cond(year >= 2025, 1.1*tfp1, tfp1)
macsim scenario tfp, override(tfp1=tfp1_hi)
macsim solve, scenario(tfp) begin(2020) end(2030)
* scenario 2: labour supply rises 10% from 2025
gen double lbar_hi = cond(year >= 2025, 1.1*lbar, lbar)
macsim scenario labour, override(lbar=lbar_hi)
macsim solve, scenario(labour) begin(2020) end(2030)
assert reldif(C2_tfp, X2_tfp) < 1e-6 & reldif(C2_labour, X2_labour) < 1e-6

preserve
keep if year == 2027
foreach s in tfp labour {
    foreach v in X1 X2 P1 P2 r welfare {
        gen double d`v'_`s' = 100*(`v'_`s'/`v'_base - 1)
    }
}
list dX1_tfp dX2_tfp dP1_tfp dP2_tfp dr_tfp dwelfare_tfp, noobs
list dX1_labour dX2_labour dP1_labour dP2_labour dr_labour dwelfare_labour, noobs
graph bar (asis) dX1_tfp dX2_tfp dP1_tfp dP2_tfp dr_tfp dwelfare_tfp, ///
    legend(order(1 "output 1" 2 "output 2" 3 "price 1" 4 "price 2" 5 "rental rate" 6 "welfare") rows(2) size(small)) ///
    ytitle("% change from benchmark") title("CGE: productivity in sector 1 +10%", size(medium)) ///
    name(g_cge_tfp, replace) nodraw
graph bar (asis) dX1_labour dX2_labour dP1_labour dP2_labour dr_labour dwelfare_labour, ///
    legend(order(1 "output 1" 2 "output 2" 3 "price 1" 4 "price 2" 5 "rental rate" 6 "welfare") rows(2) size(small)) ///
    ytitle("% change from benchmark") title("CGE: labour supply +10%", size(medium)) ///
    name(g_cge_lab, replace) nodraw
graph combine g_cge_tfp g_cge_lab, cols(2) title("Two-sector CGE model, 2027") name(g_cge, replace)
restore

* Walrasian decomposition of a scenario with Shapley attribution: both shocks together
macsim scenario both, override(tfp1=tfp1_hi lbar=lbar_hi)
macsim solve, scenario(both) begin(2020) end(2030)
macsim attribute welfare, alt(both) begin(2025) end(2030)
