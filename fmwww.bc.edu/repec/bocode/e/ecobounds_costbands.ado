*! ecobounds_costbands 0.7.1 26dec2026
program define ecobounds_costbands, rclass
    version 17.0
    syntax varname(numeric), ID(varname numeric) STATE(varname numeric) DRAW(varname numeric) RANGE(varname numeric) SAVING(string) [Level(real 95) REPLACE]
    if `level'<=0 | `level'>=100 | missing(`level') exit 198
    if _N==0 exit 2000
    local keys `varlist' `id' `state' `draw' `range'
    local uniq : list uniq keys
    if wordcount("`uniq'")!=5 exit 198
    foreach v in cost_lower cost_upper center radius ndraws {
        if inlist("`id'","`v'") | inlist("`state'","`v'") exit 198
    }
    preserve
    isid `id' `state' `draw'
    assert !missing(`varlist',`range') & `range'>=0
    bysort `id' `state' (`draw'): assert `range'==`range'[1]
    tempvar dmin dmax span
    by `id' `state': egen double `dmin'=min(`varlist')
    by `id' `state': egen double `dmax'=max(`varlist')
    assert `dmax'-`dmin'<=`range'+1e-10*max(1,`range')
    keep `id' `state' `varlist' `range'
    collapse (mean) center=`varlist' (count) ndraws=`varlist' (max) `span'=`range', by(`id' `state')
    tempname J
    scalar `J'=_N
    gen double radius=`span'*sqrt(ln(2*`J'/(1-`level'/100))/(2*ndraws))
    gen double cost_lower=center-radius
    gen double cost_upper=center+radius
    assert !missing(center,radius,cost_lower,cost_upper) & cost_lower<=cost_upper
    keep `id' `state' cost_lower cost_upper center radius ndraws
    if "`replace'"!="" quietly save "`saving'", replace
    else quietly save "`saving'"
    restore
    return scalar level=`level'
    return scalar events=`J'
    return local method "bounded_independent_draw_Hoeffding"
    di as txt "Saved simultaneous bands under independent bounded draws with pre-specified ranges."
end
