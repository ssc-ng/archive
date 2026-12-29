*! ecobounds_gap 0.7.2 26dec2026
program define ecobounds_gap, rclass
    version 17.0
    syntax , CP(real) CN(real) DP(real) DN(real) TOTAL(real) DELTA(real)
    if missing(`cp',`cn',`dp',`dn',`total',`delta') | `cp'<=0 | `cn'<=0 | `dp'<0 | `dn'<0 | `total'<0 | !inrange(`delta',0,1) {
        di as err "invalid masses or delta"
        exit 198
    }
    tempname c p n t a b l u base slope
    scalar `c'=`cp'+`cn'
    if missing(`c',`cp'+`dp',`cn'+`dn') | `total'>`c' exit 198
    scalar `p'=`cp'/`c'
    scalar `n'=`cn'/`c'
    scalar `t'=`total'/`c'
    if `p'<=0 | `n'<=0 exit 198
    scalar `a'=max(-`delta',-`t'/`n',-(1-`t')/`p')
    scalar `b'=min(`delta',(1-`t')/`n',`t'/`p')
    scalar `base'=`dp'/(`cp'+`dp')-`dn'/(`cn'+`dn')
    scalar `l'=`base'+(`t'+`n'*`a')*(`cp'/(`cp'+`dp'))-(`t'-`p'*`a')*(`cn'/(`cn'+`dn'))
    scalar `u'=`base'+(`t'+`n'*`b')*(`cp'/(`cp'+`dp'))-(`t'-`p'*`b')*(`cn'/(`cn'+`dn'))
    if missing(`l',`u') exit 498
    return scalar lower=`l'
    return scalar upper=`u'
    return scalar qp_lower=max(0,min(1,`t'+`n'*`a'))
    return scalar qp_upper=max(0,min(1,`t'+`n'*`b'))
    return scalar qn_at_lower=max(0,min(1,`t'-`p'*`a'))
    return scalar qn_at_upper=max(0,min(1,`t'-`p'*`b'))
    di as txt "Conditional identification bounds (not confidence intervals)"
    di as res %12.8f `l' "  " %12.8f `u'
end
