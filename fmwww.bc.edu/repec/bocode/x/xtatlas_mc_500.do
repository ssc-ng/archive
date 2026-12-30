*! Exact original fixed-dyad Monte Carlo: 500 for each scenario.
*! Clears active data; writes timestamped .dta in current directory.
version 16
do "replication/XTATLAS_MC_v0_6_0_FULL.do" 500 100 40 all
