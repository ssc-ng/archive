*! mardl_mc.do 1.0.1  17dec2026
*! Monte Carlo of Jing and Cho (2026), Tables 1-4, run through mardl
*! Author: Merwan Roudane  merwanroudane920@gmail.com  github.com/merwanroudane
*
* usage:  do mardl_mc.do [reps] [outfile] [list of n]
* the paper uses 3000 replications and n = 200 400 600 800 1000 2000 3000

version 17.0
args reps out sizes
if ("`reps'" == "")  local reps 500
if ("`out'" == "")   local out mardl_mc_results
if (`"`sizes'"' == "") local sizes 200 400 1000
set more off

capture program drop _mc_one
program define _mc_one, rclass
    args dgp ec n
    drop _all
    qui set obs `n'
    gen int t = _n
    qui tsset t
    * w_t = rho r_t + sqrt(1-rho^2) r_{t-1}, rho = 0.5, r ~ U(-.5,.5)
    gen double r = runiform() - .5
    gen double w = .5*r + sqrt(.75)*cond(_n==1, runiform()-.5, r[_n-1])
    gen double x = sum(w)
    if (`dgp' == 1) gen double u = rnormal(0, .5)
    if (`dgp' == 2) gen double u = rbeta(2, 6) - 1/6
    if (`dgp' == 3) gen double u = rgamma(3, 1) - 2
    gen double y = 0
    * Tables 1-2: MARDL(1,1) with phi1 = .5, theta0 = theta1 = .5
    * Tables 3-4: MARDL(2,1) with phi = (.5, 0), theta0 = theta1 = .5 (p. 24),
    *             that is, the same process fitted with one redundant lag
    qui replace y = .5*y[_n-1] + .5*x + .5*x[_n-1] + u in 2/l
    if (`ec' == 0) {
        qui mardl y x, lags(1 1) notable
        local c = e(converged)
        qui estat wald beta, values(2)
        return scalar s1 = r(p) < .05
        qui estat wald gamma, values(1)
        matrix W = r(W1)
        return scalar s2 = W[1,2] < .05
        qui estat wald phi, values(.5)
        return scalar s3 = r(p) < .05
        qui estat wald beta, values(1.95)
        return scalar w1 = r(p) < .05
        qui estat wald gamma, values(.7)
        matrix W = r(W1)
        return scalar w2 = W[1,2] < .05
        qui estat wald phi, values(.35)
        return scalar w3 = r(p) < .05
        matrix W = e(beta)
        return scalar b1 = W[1,1]
        matrix W = e(gamma)
        return scalar b2 = W[1,1]
        matrix W = e(phi)
        return scalar b3 = W[1,1]
    }
    else {
        qui mardl y x, lags(2 1) notable
        local c = e(converged)
        qui estat wald varphi, values(0)
        return scalar s1 = r(p) < .05
        qui estat wald psi, values(.5)
        return scalar s2 = r(p) < .05
        qui estat wald varphi, values(-.15)
        return scalar w1 = r(p) < .05
        qui estat wald psi, values(0)
        return scalar w2 = r(p) < .05
        return scalar b1 = _b[SR:LD.y]
        return scalar b2 = _b[SR:D.x]
        return scalar b3 = _b[ADJ:L.y]
    }
    return scalar conv = `c'
end

tempname P
postfile `P' byte(ec dgp) int(n reps fail) double(s1 s2 s3 w1 w2 w3 b1 b2 b3 sd1 sd2 sd3 conv) ///
    using "`out'", replace
forvalues ec = 0/1 {
    forvalues dgp = 1/3 {
        foreach n of local sizes {
            local seed = 100000*`ec' + 10000*`dgp' + `n'
            set seed `seed'
            * mean() drops rows with missings, so unused columns hold 0 until posting
            mata: A = J(0, 10, .)
            local fail 0
            forvalues i = 1/`reps' {
                capture _mc_one `dgp' `ec' `n'
                if (_rc) {
                    local fail = `fail' + 1
                    if (_rc == 1) exit 1
                    continue
                }
                mata: A = A \ (st_numscalar("r(s1)"), st_numscalar("r(s2)"), ///
                    (`ec' ? 0 : st_numscalar("r(s3)")), st_numscalar("r(w1)"), ///
                    st_numscalar("r(w2)"), (`ec' ? 0 : st_numscalar("r(w3)")), ///
                    st_numscalar("r(b1)"), st_numscalar("r(b2)"), ///
                    st_numscalar("r(b3)"), st_numscalar("r(conv)"))
            }
            mata: st_matrix("M", mean(A))
            mata: st_matrix("S", sqrt(diagonal(variance(A[.,(7,8,9)])))')
            forvalues j = 1/6 {
                if (`ec' & (`j' == 3 | `j' == 6)) matrix M[1,`j'] = .
            }
            post `P' (`ec') (`dgp') (`n') (`reps') (`fail') (100*M[1,1]) (100*M[1,2]) (100*M[1,3]) ///
                (100*M[1,4]) (100*M[1,5]) (100*M[1,6]) (M[1,7]) (M[1,8]) (M[1,9]) ///
                (S[1,1]) (S[1,2]) (S[1,3]) (M[1,10])
            di as txt "ec=`ec' dgp=`dgp' n=`n' done, failures: `fail'"
        }
    }
}
postclose `P'
use "`out'", clear
set linesize 120
format s1-w3 %6.2f
format b1-sd3 %8.4f
di as txt "ec = 0: s/w 1 beta, 2 gamma, 3 phi (Tables 1, 2).  ec = 1: 1 varphi, 2 psi (Tables 3, 4)"
di as txt "s = rejection rate under the null, w = power, b = mean estimate, sd = its standard deviation"
list ec dgp n s1-s3 w1-w3 fail, sepby(ec dgp) noobs
list ec dgp n b1-sd3 conv, sepby(ec dgp) noobs
