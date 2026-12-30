* Run in a fresh session. This example clears data and estimates.
version 16.0
clear all
set more off
set linesize 140
sysuse nlsw88
gen double lnwage=ln(wage)
quietly regress lnwage grade ttl_exp i.occupation
estimates store m1
quietly regress lnwage grade ttl_exp i.industry
estimates store m2
quietly regress lnwage grade ttl_exp i.occupation i.industry union
estimates store m3
estsamp m1 m2 m3, common(in_all) cause balance(lnwage grade ttl_exp) pairs(all)
return list
tab in_all
