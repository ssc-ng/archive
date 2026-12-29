*! ecobounds_gapinfer 0.7.2 26dec2026
program define ecobounds_gapinfer, rclass
    version 17.0
    syntax , CP(real) CN(real) DP(real) DN(real) K(real) N(real) DELTA(real) [Level(real 95)]
    if missing(`k',`n',`level') | `n'<=0 | `k'<0 | `k'>`n' | `k'!=floor(`k') | `n'!=floor(`n') | `level'<=0 | `level'>=100 exit 198
    if missing(`cp',`cn',`dp',`dn',`delta') | `cp'<=0 | `cn'<=0 | `dp'<0 | `dn'<0 | !inrange(`delta',0,1) exit 198
    tempname c p q tail tl tu t a b l u L U pl pu base wp wn knots
    scalar `c'=`cp'+`cn'
    if missing(`c',`cp'+`dp',`cn'+`dn') exit 198
    scalar `p'=`cp'/`c'
    scalar `q'=`cn'/`c'
    if `p'<=0 | `q'<=0 exit 198
    scalar `wp'=`cp'/(`cp'+`dp')
    scalar `wn'=`cn'/(`cn'+`dn')
    scalar `base'=`dp'/(`cp'+`dp')-`dn'/(`cn'+`dn')
    scalar `tail'=(1-`level'/100)/2
    scalar `tl'=0
    scalar `tu'=1
    if `k'>0 scalar `tl'=invibeta(`k',`n'-`k'+1,`tail')
    if `k'<`n' scalar `tu'=1-invibeta(`n'-`k',`k'+1,`tail')
    if missing(`tl',`tu') | `tl'>`tu' exit 498
    matrix `knots'=(`tl',`tu',`delta'*`q',`q',1-`p'*`delta',`p',1-`delta'*`q',`p'*`delta',`k'/`n')
    scalar `L'=.
    scalar `U'=.
    forvalues i=1/9 {
        scalar `t'=`knots'[1,`i']
        if `i'==9 | inrange(`t',`tl',`tu') {
            scalar `a'=max(-`delta',-`t'/`q',-(1-`t')/`p')
            scalar `b'=min(`delta',(1-`t')/`q',`t'/`p')
            scalar `l'=`base'+`wp'*(`t'+`q'*`a')-`wn'*(`t'-`p'*`a')
            scalar `u'=`base'+`wp'*(`t'+`q'*`b')-`wn'*(`t'-`p'*`b')
            if missing(`l',`u') | `l'>`u'+1e-10 exit 498
            if `i'==9 {
                scalar `pl'=`l'
                scalar `pu'=`u'
            }
            else {
                scalar `L'=min(`L',`l')
                scalar `U'=max(`U',`u')
            }
        }
    }
    if missing(`L',`U',`pl',`pu') exit 498
    return scalar lower=`L'
    return scalar upper=`U'
    return scalar plugin_lower=`pl'
    return scalar plugin_upper=`pu'
    return scalar rate_lower=`tl'
    return scalar rate_upper=`tu'
    return scalar level=`level'
    return local method "CP_projection_fixed_masses"
    di as txt "Outer confidence region: fixed masses, iid binomial margin"
    di as res %12.8f `L' "  " %12.8f `U'
end
