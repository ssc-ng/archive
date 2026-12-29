*! ecobounds_gapbands 0.7.2 26dec2026
program define ecobounds_gapbands, rclass
    version 17.0
    syntax , PARAMeter(varname numeric) CLuster(varname numeric) SHARE(varname numeric) WEIGHT(varname numeric) DELTA(real) [Level(real 95)]
    if missing(`delta',`level') | !inrange(`delta',0,1) | `level'<=0 | `level'>=100 exit 198
    local keys `parameter' `cluster' `share' `weight'
    local unique : list uniq keys
    local nk : word count `unique'
    if `nk' != 4 exit 198
    preserve
    quietly {
        assert !missing(`parameter',`cluster',`share',`weight')
        assert inlist(`parameter',1,2,3,4) & inrange(`share',0,1) & `weight'>0
        isid `parameter' `cluster'
        sort `parameter' `cluster'
        tempname B W C R L U
        matrix `B'=J(4,4,.)
        tempvar a ax a2
        forvalues j=1/4 {
            summarize `weight' if `parameter'==`j', meanonly
            if r(N)==0 exit 2000
            scalar `W'=r(sum)
            if missing(`W') | `W'<=0 exit 198
            gen double `a'=`weight'/`W' if `parameter'==`j'
            gen double `ax'=`a'*`share'
            gen double `a2'=`a'^2
            summarize `ax', meanonly
            scalar `C'=r(sum)
            summarize `a2', meanonly
            scalar `R'=sqrt(log(8/(1-`level'/100))*r(sum)/2)
            matrix `B'[`j',1]=`C'
            matrix `B'[`j',2]=`R'
            matrix `B'[`j',3]=max(0,`C'-`R')
            matrix `B'[`j',4]=min(1,`C'+`R')
            drop `a' `ax' `a2'
        }
        matrix rownames `B'=p dp dn t
        matrix colnames `B'=center radius lower upper
        local plo=`B'[1,3]
        local phi=`B'[1,4]
        local dpl=`B'[2,3]
        local dpu=`B'[2,4]
        local dnl=`B'[3,3]
        local dnu=`B'[3,4]
        local tlo=`B'[4,3]
        local thi=`B'[4,4]
        ecobounds_gapproj, plo(`plo') phi(`phi') dpl(`dpl') dpu(`dpu') dnl(`dnl') dnu(`dnu') tlo(`tlo') thi(`thi') delta(`delta')
        scalar `L'=r(lower)
        scalar `U'=r(upper)
    }
    restore
    return matrix bands=`B'
    return scalar lower=`L'
    return scalar upper=`U'
    return scalar level=`level'
    return local method "fixed_weight_independent_cluster_hoeffding"
    di as txt "Simultaneous Hoeffding projection; independent bounded clusters and fixed weights required"
    di as res %12.8f `L' "  " %12.8f `U'
end
