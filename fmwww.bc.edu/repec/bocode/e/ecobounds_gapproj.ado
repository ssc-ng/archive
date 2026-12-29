*! ecobounds_gapproj 0.7.2 26dec2026
program define ecobounds_gapproj, rclass
    version 17.0
    syntax , PLO(real) PHI(real) DPL(real) DPU(real) DNL(real) DNU(real) TLO(real) THI(real) DELTA(real)
    if missing(`plo',`phi',`dpl',`dpu',`dnl',`dnu',`tlo',`thi',`delta') exit 198
    if !inrange(`plo',0,1) | !inrange(`phi',`plo',1) | !inrange(`dpl',0,1) | !inrange(`dpu',`dpl',1) | !inrange(`dnl',0,1) | !inrange(`dnu',`dnl',1) | !inrange(`tlo',0,1) | !inrange(`thi',`tlo',1) | !inrange(`delta',0,1) exit 198
    tempname p q tl tu knots x a b l u L U
    scalar `p'=(`plo'+`phi')/2
    scalar `q'=1-`p'
    scalar `tl'=max(0,`tlo'-(`phi'-`plo')*`delta'/2)
    scalar `tu'=min(1,`thi'+(`phi'-`plo')*`delta'/2)
    scalar `L'=-1
    scalar `U'=1
    if `p'>0 & `q'>0 {
        matrix `knots'=(`tl',`tu',`q',`p',`delta'*`q',1-`p'*`delta',1-`q'*`delta',`p'*`delta')
        scalar `L'=.
        scalar `U'=.
        forvalues i=1/8 {
            scalar `x'=`knots'[1,`i']
            if inrange(`x',`tl',`tu') {
                scalar `a'=max(-`delta',-`x'/`q',-(1-`x')/`p')
                scalar `b'=min(`delta',(1-`x')/`q',`x'/`p')
                scalar `l'=`dpl'-`dnu'+(1-`dpl')*(`x'+`q'*`a')-(1-`dnu')*(`x'-`p'*`a')
                scalar `u'=`dpu'-`dnl'+(1-`dpu')*(`x'+`q'*`b')-(1-`dnl')*(`x'-`p'*`b')
                scalar `L'=min(`L',`l')
                scalar `U'=max(`U',`u')
            }
        }
    }
    if missing(`L',`U') | `L'>`U'+1e-10 exit 498
    return scalar lower=max(-1,`L')
    return scalar upper=min(1,`U')
    return scalar expanded_tlo=`tl'
    return scalar expanded_thi=`tu'
    return local method "external_box_outer_projection"
    di as txt "Outer projection; coverage depends on supplied simultaneous bands"
    di as res %12.8f max(-1,`L') "  " %12.8f min(1,`U')
end
