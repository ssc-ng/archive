* orassign examples: Hungarian method, dual values and forcing penalties
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
version 14.0
clear all

* 1. Minimize total time (expected total 38)
matrix T = (10, 12, 19, 11 \ 5, 10, 7, 8 \ 12, 14, 13, 11 \ 8, 15, 11, 9)
matrix rownames T = Ade Bola Chidi Dupe
matrix colnames T = J1 J2 J3 J4
orassign, cost(T)
return list
matrix list r(forcing)

* 2. Maximization, unbalanced, one prohibited pair (expected total 359)
matrix S = (62, 78, 50, 101, 82 \ 71, 84, 61, 73, 59 \ 87, 92, 111, 71, 81 \ 48, 64, 87, 77, .)
orassign, cost(S) max

* 3. Pairs kept in a dataset (one observation per worker-job pair)
clear
set obs 16
gen worker = ceil(_n/4)
label define wk 1 "Ade" 2 "Bola" 3 "Chidi" 4 "Dupe"
label values worker wk
gen job = mod(_n - 1, 4) + 1
gen time = .
local vals 10 12 19 11 5 10 7 8 12 14 13 11 8 15 11 9
forvalues i = 1/16 {
    local v : word `i' of `vals'
    replace time = `v' in `i'
}
orassign time, from(worker) to(job) saving(orassign_pairs, replace)
use orassign_pairs, clear
list, noobs

* 4. A large posting problem: 300 officers x 300 sites
clear
set seed 7
set obs 90000
gen officer = ceil(_n/300)
gen site = mod(_n - 1, 300) + 1
gen km = round(runiform(1, 500))
orassign km, from(officer) to(site) nosteps saving(orassign_postings, replace)
* With Stata 16+ and Python (NumPy, SciPy):
* orassign km, from(officer) to(site) engine(python)
