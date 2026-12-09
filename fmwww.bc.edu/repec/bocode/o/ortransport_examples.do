* ortransport examples: NWC, LCM, VAM, MODI, dual values and cost ranging
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
version 14.0
clear all

* 1. The same problem from three starting solutions
*    Expected initial costs: NWC 1015, LCM 814, VAM 779; optimal cost 743
matrix C = (19, 30, 50, 10 \ 70, 30, 40, 60 \ 40, 8, 70, 20)
matrix s = (7 \ 9 \ 18)
matrix d = (5, 8, 7, 14)
ortransport, cost(C) supply(s) demand(d) method(nwc)
ortransport, cost(C) supply(s) demand(d) method(lcm)
ortransport, cost(C) supply(s) demand(d) method(vam)
return list

* 2. Unbalanced problem with named sources and destinations (expected cost 2424)
matrix C = (4, 8, 8 \ 16, 24, 16 \ 8, 16, 24)
matrix rownames C = Ilorin Lagos Kano
matrix colnames C = Abuja Ibadan Jos
matrix s = (76 \ 82 \ 77)
matrix d = (72, 102, 41)
ortransport, cost(C) supply(s) demand(d)

* 3. Maximization with a prohibited route (missing cost); expected profit 2685
matrix P = (12, ., 10 \ 9, 14, 8 \ 11, 7, 13)
matrix rownames P = Ilorin Lagos Kano
matrix colnames P = Abuja Ibadan Jos
ortransport, cost(P) supply(s) demand(d) max

* 4. Routes kept in a dataset (one observation per route)
clear
input str6 src str6 dst cost sup dem
"S1" "D1" 19  7  5
"S1" "D2" 30  7  8
"S1" "D3" 50  7  7
"S1" "D4" 10  7 14
"S2" "D1" 70  9  5
"S2" "D2" 30  9  8
"S2" "D3" 40  9  7
"S2" "D4" 60  9 14
"S3" "D1" 40 18  5
"S3" "D2"  8 18  8
"S3" "D3" 70 18  7
"S3" "D4" 20 18 14
end
ortransport cost, from(src) to(dst) supply(sup) demand(dem) saving(ortransport_routes, replace)
use ortransport_routes, clear
list, noobs

* 5. A national-scale network: 40 depots x 200 destinations
clear
set seed 2026
set obs 8000
gen depot = ceil(_n/200)
gen dest  = mod(_n - 1, 200) + 1
gen cost  = round(runiform(5, 80))
bysort depot: gen cap  = round(runiform(400, 900)) if _n == 1
bysort depot (cap): replace cap = cap[1]
bysort dest:  gen need = round(runiform(50, 150)) if _n == 1
bysort dest (need): replace need = need[1]
ortransport cost, from(depot) to(dest) supply(cap) demand(need) nosteps saving(ortransport_network, replace)
* With Stata 16+ and Python (NumPy, SciPy):
* ortransport cost, from(depot) to(dest) supply(cap) demand(need) engine(python)
