*! ecobounds_popinfer 0.7.1 26dec2026
program define ecobounds_popinfer, rclass
    version 17.0
    syntax varlist(numeric min=1 max=2), TYPE(varname numeric) GROUP(varname numeric) STATE(varname numeric) TYPECOUNT(varname numeric) STATECOUNT(varname numeric) NTOTAL(real) STOTAL(real) [ALLOWED(varname numeric) Level(real 95) MAXCELLS(integer 2000000) TOL(real 1e-8)]
    if `level'<=0 | `level'>=100 | missing(`level') | `tol'<=0 | `tol'>1e-5 | `maxcells'<1 exit 198
    local keys `type' `group' `state' `typecount' `statecount'
    local uniq : list uniq keys
    if wordcount("`uniq'")!=5 exit 198
    preserve
    if _N==0 exit 2000
    isid `type' `state'
    foreach v of local keys {
        assert !missing(`v')
    }
    assert `typecount'>=0 & `typecount'==floor(`typecount')
    assert `statecount'>=0 & `statecount'==floor(`statecount')
    bysort `type' (`state'): assert `group'==`group'[1] & `typecount'==`typecount'[1]
    bysort `group' `state': assert `statecount'==`statecount'[1]
    tempvar ti si ttag stag tc sc cost ok loT hiT loS hiS numstates ns
    egen long `ti'=group(`type')
    egen long `si'=group(`group' `state')
    egen byte `ttag'=tag(`ti')
    egen byte `stag'=tag(`si')
    bysort `group': egen long `numstates'=total(`stag')
    bysort `type': gen long `ns'=_N
    assert `numstates'==`ns'
    tempname nt nsamp m tail res
    quietly summarize `typecount' if `ttag', meanonly
    scalar `nt'=r(sum)
    quietly summarize `statecount' if `stag', meanonly
    scalar `nsamp'=r(sum)
    assert `nt'>0 & `nsamp'>0 & !missing(`nt',`nsamp')
    assert `nt'==`ntotal' & `nsamp'==`stotal'
    quietly count if `ttag'
    scalar `m'=r(N)
    quietly count if `stag'
    scalar `m'=`m'+r(N)
    scalar `tail'=(1-`level'/100)/(2*`m')
    gen double `loT'=0
    gen double `hiT'=1
    gen double `loS'=0
    gen double `hiS'=1
    quietly replace `loT'=invibeta(`typecount',`nt'-`typecount'+1,`tail') if `typecount'>0
    quietly replace `hiT'=1-invibeta(`nt'-`typecount',`typecount'+1,`tail') if `typecount'<`nt'
    quietly replace `loS'=invibeta(`statecount',`nsamp'-`statecount'+1,`tail') if `statecount'>0
    quietly replace `hiS'=1-invibeta(`nsamp'-`statecount',`statecount'+1,`tail') if `statecount'<`nsamp'
    assert !missing(`loT',`hiT',`loS',`hiS') & `loT'>=0 & `hiT'<=1 & `loS'>=0 & `hiS'<=1 & `loT'<=`hiT' & `loS'<=`hiS'
    gen byte `ok'=1
    if "`allowed'"!="" {
        assert inlist(`allowed',0,1)
        quietly replace `ok'=`allowed'
    }
    bysort `type': egen byte `tc'=max(`ok')
    assert `tc'==1
    local y1 : word 1 of `varlist'
    assert !missing(`y1') if `ok'
    gen double `cost'=0
    quietly replace `cost'=`y1' if `ok'
    if wordcount("`varlist'")==2 {
        local y2 : word 2 of `varlist'
        assert !missing(`y2') if `ok'
        quietly replace `cost'=`cost'-`y2' if `ok'
    }
    assert !missing(`cost')
    mata: _ecb_pi_run("`ti' `si' `ok' `cost' `loT' `hiT' `loS' `hiS'", `tol', `maxcells', "`res'")
    restore
    return scalar lower=`res'[1,1]
    return scalar upper=`res'[1,2]
    return scalar residual=`res'[1,3]
    return scalar level=`level'
    return scalar cells=`m'
    return scalar N_type_sample=`nt'
    return scalar N_state_sample=`nsamp'
    return local target "finite_type_population"
    return local method "CP_Bonferroni_projection"
    di as txt "Joint outer confidence interval for finite-type population identified set"
    di as txt "Level: " as res %6.2f `level' as txt "   Lower: " as res %16.8g `res'[1,1] as txt "   Upper: " as res %16.8g `res'[1,2]
end

mata:
void _ecb_pi_run(string scalar vars, real scalar tol, real scalar maxcells, string scalar out)
{
    class LinearProgram scalar lp
    real matrix D,A,I,E
    real colvector ix,lo,hi,b,x,v,rr
    real rowvector obj,ans
    real scalar nt,ns,m,k,i,j,side,z,scale,r,val
    D=st_data(.,tokens(vars))
    nt=max(D[,1]); ns=max(D[,2]); m=nt+ns
    ix=selectindex(D[,3]:==1); k=rows(ix)
    if (k==0 | (5*m+1)*k>maxcells) {
        errprintf("empty support or dense population LP exceeds maxcells()\n")
        _error(908)
    }
    A=J(m,k,0); lo=J(m,1,.); hi=J(m,1,.)
    for (i=1;i<=rows(D);i++) {
        j=D[i,1]; lo[j]=D[i,5]; hi[j]=D[i,6]
        j=nt+D[i,2]; lo[j]=D[i,7]; hi[j]=D[i,8]
    }
    for (i=1;i<=k;i++) {
        A[D[ix[i],1],i]=1
        A[nt+D[ix[i],2],i]=1
    }
    E=J(1,k,1)
    I=(-A\A); b=(-lo\hi)
    scale=max((1,max(abs(D[ix,4]))))
    obj=(D[ix,4]:/scale)'
    ans=J(1,3,0)
    for (side=1;side<=2;side++) {
        lp=LinearProgram()
        lp.setCoefficients(obj)
        if (side==1) lp.setMaxOrMin("min")
        else lp.setMaxOrMin("max")
        lp.setEquality(E,1)
        lp.setInequality(I,b)
        lp.setBounds(J(1,k,0),J(1,k,1))
        lp.setTol(tol)
        z=lp.optimize()
        if (missing(z) | lp.converged()!=1) {
            errprintf("population projection not solved: %s\n",lp.errortext())
            _error(498)
        }
        x=lp.parameters()'
        if (rows(x)!=k | hasmissing(x)) _error(498)
        v=A*x
        r=max((0,abs(sum(x)-1),max(-x),max(x:-1),max(lo-v),max(v-hi)))
        if (missing(r) | r>10*tol) _error(498)
        val=quadcross(D[ix,4],x)
        if (missing(val)) _error(498)
        ans[side]=val; ans[3]=max((ans[3],r))
    }
    if (ans[1]>ans[2]) {
        if (ans[1]-ans[2]>10*tol*max((1,abs(ans[1]),abs(ans[2])))) _error(498)
        val=ans[1]; ans[1]=ans[2]; ans[2]=val
    }
    st_matrix(out,ans)
}
end
