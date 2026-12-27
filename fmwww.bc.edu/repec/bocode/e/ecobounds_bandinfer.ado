*! ecobounds_bandinfer 0.7.1 26dec2026
program define ecobounds_bandinfer, rclass
    version 17.0
    syntax varlist(numeric min=2 max=2), ID(varname numeric) STATE(varname numeric) GROUP(varname numeric) WEIGHT(varname numeric) MARGINS(string) [ALLOWED(varname numeric) METHOD(string) MAXCELLS(integer 2000000) TOL(real 1e-8)]
    if _N==0 exit 2000
    local low : word 1 of `varlist'
    local high : word 2 of `varlist'
    if "`allowed'"!="" {
        assert inlist(`allowed',0,1)
        assert !missing(`low',`high') & `low'<=`high' if `allowed'==1
        local allowedopt allowed(`allowed')
    }
    else assert !missing(`low',`high') & `low'<=`high'
    if "`method'"=="" local method auto
    local opts id(`id') state(`state') group(`group') weight(`weight') margins("`margins'") `allowedopt' method(`method') maxcells(`maxcells') tol(`tol')
    tempname L U R1 R2 N
    quietly ecobounds solve `low', `opts'
    scalar `L'=r(lower)
    scalar `R1'=r(residual)
    scalar `N'=r(N_hh)
    quietly ecobounds solve `high', `opts'
    scalar `U'=r(upper)
    scalar `R2'=r(residual)
    if `L'>`U'+10*`tol'*max(1,abs(`L'),abs(`U')) exit 498
    return scalar lower=min(`L',`U')
    return scalar upper=max(`L',`U')
    return scalar residual=max(`R1',`R2')
    return scalar N_hh=`N'
    return local target "fixed_roster_user_supplied_joint_bands"
    di as txt "Outer projection of supplied cost and marginal bands (coverage not certified by command)"
    di as txt "Lower: " as res %16.8g min(`L',`U') as txt "  Upper: " as res %16.8g max(`L',`U')
end
