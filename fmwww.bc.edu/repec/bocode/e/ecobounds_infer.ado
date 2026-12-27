*! ecobounds_infer 0.7.1 26dec2026
program define ecobounds_infer, rclass
    version 17.0
    syntax varlist(numeric min=1 max=2), ID(varname numeric) STATE(varname numeric) GROUP(varname numeric) WEIGHT(varname numeric) COUNTS(string) [ALLOWED(varname numeric) Level(real 95) METHOD(string) MAXCELLS(integer 2000000) TOL(real 1e-8)]
    if `level'<=0 | `level'>=100 | missing(`level') exit 198
    if inlist("`group'","k","n","lower","upper") | inlist("`state'","k","n","lower","upper") exit 198
    if "`method'"=="" local method auto
    local action solve
    if wordcount("`varlist'")==2 local action compare
    local allowedopt
    if "`allowed'"!="" local allowedopt allowed(`allowed')
    local opts id(`id') state(`state') group(`group') weight(`weight') `allowedopt' method(`method') maxcells(`maxcells') tol(`tol')
    tempfile band point
    tempname m tail L U PL PU N HH R
    preserve
    quietly use "`counts'", clear
    confirm numeric variable `group' `state' k n
    keep `group' `state' k n
    isid `group' `state'
    if _N==0 exit 2000
    assert !missing(k,n) & n>0 & k>=0 & k<=n & k==floor(k) & n==floor(n)
    bysort `group' (`state'): assert n==n[1]
    tempvar total
    by `group': egen double `total'=total(k)
    assert `total'==n
    scalar `m'=_N
    scalar `tail'=(1-`level'/100)/(2*`m')
    gen double lower=0
    gen double upper=1
    quietly replace lower=invibeta(k,n-k+1,`tail') if k>0
    // symmetry avoids subtracting a very small tail from one before inversion
    quietly replace upper=1-invibeta(n-k,k+1,`tail') if k<n
    assert !missing(lower,upper) & lower>=0 & upper<=1 & lower<=upper
    quietly save "`band'"
    quietly replace lower=k/n
    quietly replace upper=lower
    quietly save "`point'"
    restore
    quietly ecobounds `action' `varlist', `opts' margins("`band'")
    scalar `L'=r(lower)
    scalar `U'=r(upper)
    scalar `N'=r(N_hh)
    scalar `R'=r(residual)
    // Point estimates may contradict known support; keep outer projection if so.
    capture quietly ecobounds `action' `varlist', `opts' margins("`point'")
    local rc=_rc
    scalar `PL'=.
    scalar `PU'=.
    if `rc'==0 {
        scalar `PL'=r(lower)
        scalar `PU'=r(upper)
    }
    else di as txt "Exact empirical margins not solved; plug-in endpoints missing (rc=`rc')."
    return scalar lower=`L'
    return scalar upper=`U'
    return scalar plugin_lower=`PL'
    return scalar plugin_upper=`PU'
    return scalar plugin_rc=`rc'
    return scalar level=`level'
    return scalar cells=`m'
    return scalar N_hh=`N'
    return scalar residual=`R'
    return local target "fixed_roster"
    return local method "CP_Bonferroni_projection"
    di as txt "Joint outer confidence interval for the fixed-roster identified set"
    di as txt "Level: " as res %6.2f `level' as txt "   Lower: " as res %16.8g `L' as txt "   Upper: " as res %16.8g `U'
end
