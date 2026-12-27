version 17.0
clear
input double(hhid grp state wt allowed loss)
1 1 0 1 1 10
1 1 1 1 1 30
2 1 0 1 1 20
2 1 1 1 1 60
end
tempfile base m witness bad legacy
save "`base'"
clear
input double(grp state lower upper)
1 0 .5 .5
1 1 .5 .5
end
save "`m'"
use "`base'", clear
ecobounds solve loss, id(hhid) group(grp) state(state) weight(wt) allowed(allowed) margins("`m'") saving("`witness'") replace
ecobounds report using "`witness'"
matrix Q=r(groups)
assert abs(Q[1,4]-25)<1e-8 & abs(Q[1,5]-35)<1e-8
cf _all using "`base'", all
