*! ecobounds_clusterbands 0.7.1 26dec2026
program define ecobounds_clusterbands, rclass
    version 17.0
    syntax, GROUP(varname numeric) STATE(varname numeric) CLUSTER(varname numeric) SHARE(varname numeric) SAVING(string) [WEIGHT(varname numeric) Level(real 95) REPLACE]
    if `level'<=0 | `level'>=100 | missing(`level') exit 198
    if _N==0 exit 2000
    local keys `group' `state' `cluster' `share' `weight'
    local uniq : list uniq keys
    if wordcount("`uniq'")!=wordcount("`keys'") exit 198
    foreach v in lower upper center radius nclusters {
        if inlist("`group'","`v'") | inlist("`state'","`v'") exit 198
    }
    preserve
    isid `group' `cluster' `state'
    assert !missing(`share') & inrange(`share',0,1)
    tempvar w st ct ns nc mass norm sq contribution v
    gen double `w'=1
    if "`weight'"!="" {
        assert !missing(`weight') & `weight'>0
        quietly replace `w'=`weight'
    }
    bysort `group' `cluster' (`state'): assert `w'==`w'[1]
    by `group' `cluster': egen double `mass'=total(`share')
    assert abs(`mass'-1)<=1e-10
    egen byte `st'=tag(`group' `state')
    egen byte `ct'=tag(`group' `cluster')
    // Full unique keys give a reproducible accumulation order after egen tag.
    sort `group' `cluster' `state'
    by `group': egen long `ns'=total(`st')
    by `group': egen long `nc'=total(`ct')
    by `group' `cluster': assert _N==`ns'
    by `group': egen double `norm'=total(`w'*`ct')
    assert !missing(`norm') & `norm'>0
    gen double `contribution'=`w'/`norm'*`share'
    gen double `sq'=(`w'/`norm')^2
    keep `group' `state' `cluster' `contribution' `sq' `nc' `ns'
    sort `group' `state' `cluster'
    collapse (sum) center=`contribution' `v'=`sq' (max) nclusters=`nc' `ns', by(`group' `state')
    // Binary complements are one event; singleton groups need no uncertainty.
    tempvar events
    bysort `group' (`state'): gen double `events'=cond(_N==1,0,cond(_N==2,1,_N)) if _n==1
    tempname J
    quietly summarize `events', meanonly
    scalar `J'=r(sum)
    gen double radius=0
    if `J'>0 quietly replace radius=sqrt(`v'*ln(2*`J'/(1-`level'/100))/2) if `ns'>1
    gen double lower=max(0,center-radius)
    gen double upper=min(1,center+radius)
    quietly replace lower=1 if `ns'==1
    quietly replace upper=1 if `ns'==1
    assert !missing(center,radius,lower,upper) & lower<=upper
    keep `group' `state' lower upper center radius nclusters
    if "`replace'"!="" quietly save "`saving'", replace
    else quietly save "`saving'"
    restore
    return scalar level=`level'
    return scalar events=`J'
    return local method "independent_cluster_Hoeffding"
    di as txt "Saved simultaneous bands under independent bounded clusters and fixed weights."
end
