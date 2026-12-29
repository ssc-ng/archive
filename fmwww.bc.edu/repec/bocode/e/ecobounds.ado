*! ecobounds 0.7.2 26dec2026
program define ecobounds, rclass
    version 17.0
    gettoken action 0 : 0, parse(" ,")
    if "`action'"=="buildinfo" {
        return local build "0.7.2"
        return local features "solve compare check report infer popinfer clusterbands costbands bandinfer gap gapinfer gapproj gapbands"
        di as result "ecobounds build 0.7.2 -- policy microsimulation"
        exit
    }
    if "`action'"=="gapbands" {
        ecobounds_gapbands `0'
        return add
        exit
    }
    if "`action'"=="gapproj" {
        ecobounds_gapproj `0'
        return add
        exit
    }
    if "`action'"=="gapinfer" {
        ecobounds_gapinfer `0'
        return add
        exit
    }
    if "`action'"=="gap" {
        ecobounds_gap `0'
        return add
        exit
    }
    if "`action'"=="costbands" {
        ecobounds_costbands `0'
        return add
        exit
    }
    if "`action'"=="bandinfer" {
        ecobounds_bandinfer `0'
        return add
        exit
    }
    if "`action'"=="clusterbands" {
        ecobounds_clusterbands `0'
        return add
        exit
    }
    if "`action'"=="infer" {
        ecobounds_infer `0'
        return add
        exit
    }
    if "`action'"=="popinfer" {
        ecobounds_popinfer `0'
        return add
        exit
    }
    if !inlist("`action'","solve","compare","check","report") {
        di as err "use ecobounds solve, compare, check, report, infer, popinfer, clusterbands, costbands, bandinfer, gap, gapinfer, gapproj, gapbands or buildinfo"
        exit 198
    }
    if "`action'"=="report" {
        _ecobounds_report `0'
        return add
        exit
    }
    syntax varlist(numeric min=1 max=2), ID(varname numeric) STATE(varname numeric) GROUP(varname numeric) WEIGHT(varname numeric) [ALLOWED(varname numeric) MARGINS(string) UNRESTRICTED METHOD(string) SAVING(string) REPLACE MAXCELLS(integer 2000000) TOL(real 1e-8)]
    local nvars : word count `varlist'
    if ("`action'"=="compare" & `nvars'!=2) | ("`action'"!="compare" & `nvars'!=1) {
        di as err "compare takes two outcomes; solve/check take one"
        exit 198
    }
    if ("`margins'"=="") == ("`unrestricted'"=="") {
        di as err "specify exactly one of margins(filename) or unrestricted"
        exit 198
    }
    if "`method'"=="" local method auto
    if !inlist("`method'","auto","binary","lp") | `tol'<=0 | `tol'>1e-5 | `maxcells'<1 {
        di as err "invalid method(), tol() or maxcells()"
        exit 198
    }
    if "`replace'"!="" & "`saving'"=="" {
        di as err "replace requires saving()"
        exit 198
    }
    if "`action'"=="check" & "`saving'"!="" {
        di as err "check does not save witnesses"
        exit 198
    }
    local keys `id' `state' `group' `weight'
    local unique : list uniq keys
    local k : word count `unique'
    if `k'!=4 {
        di as err "id, state, group, weight must be distinct variables"
        exit 198
    }
    if inlist("lower","`id'","`state'","`group'") | inlist("upper","`id'","`state'","`group'") {
        di as err "lower and upper are reserved margin columns"
        exit 198
    }
    preserve
    if _N==0 {
        di as err "empty outcome dataset"
        exit 2000
    }
    foreach v of local keys {
        assert !missing(`v')
    }
    assert `weight'>0
    isid `id' `state'
    bysort `id' (`state'): assert `group'==`group'[1] & `weight'==`weight'[1]
    tempvar ok cost lo hi
    if "`allowed'"=="" gen byte `ok'=1
    else {
        assert inlist(`allowed',0,1)
        gen byte `ok'=`allowed'
    }
    local y1 : word 1 of `varlist'
    assert !missing(`y1') if `ok'
    gen double `cost'=0
    if "`action'"=="compare" {
        local y2 : word 2 of `varlist'
        assert !missing(`y2') if `ok'
        replace `cost'=`y1'-`y2' if `ok'
    }
    else if "`action'"=="solve" {
        replace `cost'=`y1' if `ok'
    }
    assert !missing(`cost')
    keep `id' `state' `group' `weight' `ok' `cost'
    if "`unrestricted'"!="" {
        gen double `lo'=0
        gen double `hi'=1
    }
    else {
        tempfile original marg
        quietly save "`original'"
        quietly use "`margins'", clear
        confirm numeric variable `group' `state' lower upper
        keep `group' `state' lower upper
        isid `group' `state'
        assert !missing(lower,upper) & lower>=0 & upper<=1 & lower<=upper
        rename lower `lo'
        rename upper `hi'
        quietly save "`marg'"
        quietly use "`original'", clear
        tempvar mergeflag
        quietly merge m:1 `group' `state' using "`marg'", gen(`mergeflag')
        quietly count if `mergeflag'!=3
        if r(N)>0 {
            di as err "margin and outcome group-state keys must match exactly; use [0,1] explicitly for unknown cells"
            exit 459
        }
        drop `mergeflag'
    }
    sort `group' `id' `state'
    tempvar pl pu
    quietly gen double `pl'=.
    quietly gen double `pu'=.
    tempname result
    mata: _ecb_run("`group' `id' `state' `weight' `ok' `cost' `lo' `hi'", "`method'", `tol', `maxcells', "`pl'", "`pu'", "`result'")
    matrix colnames `result'=group N_hh weight lower upper width engine residual
    tempname totals
    mata: st_matrix("`totals'", _ecb_summary(st_matrix("`result'")))
    if "`saving'"!="" {
        // Canonical witness names avoid collisions with input variables.
        keep `group' `id' `state' `weight' `ok' `cost' `lo' `hi' `pl' `pu'
        tempvar g0 i0 s0 w0
        rename `group' `g0'
        rename `id' `i0'
        rename `state' `s0'
        rename `weight' `w0'
        rename (`g0' `i0' `s0' `w0' `ok' `cost' `lo' `hi' `pl' `pu') (ecb_group ecb_id ecb_state ecb_weight ecb_allowed ecb_cost ecb_marglo ecb_marghi ecb_p_lower ecb_p_upper)
        gen double ecb_mass_lower=ecb_weight*ecb_p_lower
        gen double ecb_mass_upper=ecb_weight*ecb_p_upper
        label var ecb_cost "Outcome optimized: compare = first minus second"
        // Keep the legacy compatibility marker for older readers.
        char _dta[ecobounds_version] "0.1.0-alpha"
        char _dta[ecobounds_schema] "1"
        char _dta[ecobounds_software_version] "0.7.2"
        char _dta[ecobounds_tol] "`tol'"
        char _dta[ecobounds_action] "`action'"
        char _dta[ecobounds_outcomes] "`varlist'"
        if "`replace'"!="" save "`saving'", replace
        else save "`saving'"
    }
    restore
    return matrix groups=`result'
    return scalar N_hh=`totals'[1,1]
    return scalar weight=`totals'[1,2]
    return scalar residual=`totals'[1,5]
    return local status "ok"
    return local method "`method'"
    if "`action'"!="check" {
        return scalar lower=`totals'[1,3]
        return scalar upper=`totals'[1,4]
        return scalar width=`totals'[1,4]-`totals'[1,3]
        di as txt "Conditional identification bounds (not confidence intervals)"
        di as txt "Lower: " as res %16.8g `totals'[1,3] as txt "  Upper: " as res %16.8g `totals'[1,4]
    }
    else di as txt "Feasibility check passed."
end

program define _ecobounds_report, rclass
    version 17.0
    syntax using/
    preserve
    quietly use `"`using'"', clear
    local ver : char _dta[ecobounds_version]
    local schema : char _dta[ecobounds_schema]
    local software : char _dta[ecobounds_software_version]
    if "`ver'"!="0.1.0-alpha" | !inlist("`schema'","","1") | ("`schema'"=="1" & "`software'"=="") {
        di as err "not a compatible ecobounds witness file"
        exit 459
    }
    local tol : char _dta[ecobounds_tol]
    if missing(real("`tol'")) | real("`tol'")<=0 | real("`tol'")>1e-5 exit 459
    local eps = 10*real("`tol'")
    if _N==0 exit 2000
    confirm numeric variable ecb_id ecb_state ecb_group ecb_weight ecb_cost ecb_allowed ecb_marglo ecb_marghi ecb_p_lower ecb_p_upper ecb_mass_lower ecb_mass_upper
    isid ecb_id ecb_state
    assert !missing(ecb_id,ecb_state,ecb_group,ecb_weight,ecb_cost,ecb_allowed,ecb_marglo,ecb_marghi,ecb_p_lower,ecb_p_upper,ecb_mass_lower,ecb_mass_upper)
    assert ecb_weight>0 & inlist(ecb_allowed,0,1)
    assert ecb_marglo>=0 & ecb_marghi<=1 & ecb_marglo<=ecb_marghi
    bysort ecb_group ecb_state: assert ecb_marglo==ecb_marglo[1] & ecb_marghi==ecb_marghi[1]
    tempvar state_tag state_count row_count
    egen byte `state_tag'=tag(ecb_group ecb_state)
    bysort ecb_group: egen long `state_count'=total(`state_tag')
    bysort ecb_id (ecb_state): assert ecb_group==ecb_group[1] & ecb_weight==ecb_weight[1]
    by ecb_id: gen long `row_count'=_N
    assert `row_count'==`state_count'
    tempvar a b w tag pl pu
    foreach j in lower upper {
        assert ecb_p_`j'>=-`eps' & ecb_p_`j'<=ecb_allowed+`eps'
        // Normalize to probabilities to avoid absolute weight scaling.
        assert !missing(ecb_mass_`j'/ecb_weight)
        assert abs(ecb_mass_`j'/ecb_weight-ecb_p_`j')<=`eps'
        by ecb_id: egen double `pl'=total(ecb_p_`j')
        assert abs(`pl'-1)<=`eps'
        drop `pl'
    }
    egen byte `tag'=tag(ecb_id)
    gen double `w'=ecb_weight*`tag'
    bysort ecb_group: egen double `pu'=total(`w')
    assert !missing(`pu') & `pu'>0
    foreach j in lower upper {
        gen double `a'=(ecb_weight/`pu')*ecb_p_`j'
        assert !missing(`a')
        bysort ecb_group ecb_state: egen double `pl'=total(`a')
        assert `pl'>=ecb_marglo-`eps' & `pl'<=ecb_marghi+`eps'
        drop `a' `pl'
    }
    gen double `a'=(ecb_weight/`pu')*ecb_p_lower*ecb_cost
    gen double `b'=(ecb_weight/`pu')*ecb_p_upper*ecb_cost
    assert !missing(`a',`b')
    collapse (sum) `a' `b' `w' `tag', by(ecb_group)
    rename (`a' `b' `w' `tag') (lower upper weight N_hh)
    assert !missing(lower,upper,weight) & weight>0
    assert lower<=upper+`eps'*max(1,abs(lower),abs(upper))
    gen double width=upper-lower
    list ecb_group N_hh weight lower upper width, noobs
    tempname out
    mkmat ecb_group N_hh weight lower upper width, matrix(`out')
    restore
    return matrix groups=`out'
end

mata:
void _ecb_fail(string scalar msg, real scalar g, real scalar code)
{
    errprintf("ecobounds: group %g: %s\n",g,msg)
    _error(code)
}

// Optimize the second-state fraction, with both interval margins and fixed states.
real matrix _ecb_binary(real matrix C, real matrix A, real colvector w,
    real rowvector lo, real rowvector hi, real scalar tol, real scalar g)
{
    real colvector fixed, free, d, ord, p, x
    real scalar m0, mn, mx, k, j, side, cap, target, rem, amt, scale
    real matrix P
    fixed=(A[,1]:==0)
    free=(A[,1]:==1):&(A[,2]:==1)
    m0=quadcross(w,fixed)
    cap=quadcross(w,free)
    mn=max((0,lo[2],1-hi[1],m0))
    mx=min((1,hi[2],1-lo[1],m0+cap))
    if (mn>mx+tol) _ecb_fail("incompatible binary margins/support",g,498)
    if (mn>mx) mn=mx
    // Positive objective scaling, including costs below one; zero is unchanged.
    scale=max(abs(C))
    if (scale==0) scale=1
    d=(C[,2]:/scale)-(C[,1]:/scale)
    x=selectindex(free)
    P=J(rows(w)*2,2,0)
    if (rows(x)==0) return((vec((1:-fixed,fixed)'),vec((1:-fixed,fixed)')))
    for (side=1;side<=2;side++) {
        p=fixed
        if (side==1) {
            target=min((mx,max((mn,m0+quadcross(w,free:*(d:<0))))))
            ord=order(d[x],1)
        }
        else {
            target=min((mx,max((mn,m0+quadcross(w,free:*(d:>0))))))
            ord=order(-d[x],1)
        }
        rem=max((0,target-m0))
        for (k=1;k<=rows(x);k++) {
            j=x[ord[k]]
            amt=min((max((0,rem)),w[j]))
            p[j]=amt/w[j]
            rem=rem-amt
        }
        if (abs(rem)>tol) _ecb_fail("binary allocation residual",g,498)
        P[,side]=vec((1:-p,p)')
    }
    return(P)
}

// Exact presolve for binary LP: eliminate forced rows and p(first)=1-p(second).
// The remaining nontrivial problem is solved with Mata LinearProgram, NOT _ecb_binary.
real colvector _ecb_lp_binary_reduced(real matrix C, real matrix A, real colvector w,
    real rowvector lo, real rowvector hi, real scalar tol, real scalar g, string scalar sense)
{
    class LinearProgram scalar lp
    real colvector fixed, free, x, p, q, wf, d
    real scalar m0, cap, low, high, L, U, k, scale, v
    real rowvector obj
    fixed=(A[,1]:==0)
    free=(A[,1]:==1):&(A[,2]:==1)
    x=selectindex(free)
    k=rows(x)
    if (k==0) return(vec((1:-fixed,fixed)'))
    m0=quadcross(w,fixed)
    cap=sum(w[x])
    low=max((0,lo[2]-m0,1-hi[1]-m0))
    high=min((cap,hi[2]-m0,1-lo[1]-m0))
    if (low>high+tol) _ecb_fail("incompatible binary LP margins/support",g,498)
    // Only reconcile floating-point boundary differences within the existing tolerance.
    if (low>high) low=high
    L=max((0,min((1,low/cap))))
    U=max((0,min((1,high/cap))))
    wf=w[x]:/cap
    p=fixed
    // Positive objective scaling, including costs below one; zero is unchanged.
    scale=max(abs(C))
    if (scale==0) scale=1
    d=C[x,2]:/scale-C[x,1]:/scale
    // A one-variable feasible interval or a fully fixed total at either endpoint
    // needs no numerical optimization. This is exact LP presolve.
    if (k==1) {
        if ((sense=="min" & d[1]<0) | (sense=="max" & d[1]>0)) p[x]=U
        else p[x]=L
        return(vec((1:-p,p)'))
    }
    if (U==0 | L==1) {
        p[x]=J(k,1,L)
        return(vec((1:-p,p)'))
    }
    obj=(wf:*d)'
    lp=LinearProgram()
    lp.setCoefficients(obj)
    lp.setMaxOrMin(sense)
    if (L==U | lo[1]==hi[1] | lo[2]==hi[2]) {
        lp.setEquality(wf',J(1,1,L+(U-L)/2))
    }
    else {
        // Complementary state constraints become a single interval.
        if (L>0 & U<1) lp.setInequality((-wf' \ wf'),(-L \ U))
        else if (L>0) lp.setInequality(-wf',J(1,1,-L))
        else if (U<1) lp.setInequality(wf',J(1,1,U))
    }
    lp.setBounds(J(1,k,0),J(1,k,1))
    lp.setTol(tol)
    v=lp.optimize()
    if (missing(v) | lp.converged()!=1) {
        errprintf("Mata reduced binary LP (%s): %s\n",sense,lp.errortext())
        _ecb_fail("reduced binary LP did not certify convergence",g,498)
    }
    q=lp.parameters()'
    if (rows(q)!=k | hasmissing(q)) _ecb_fail("invalid reduced binary LP witness",g,498)
    p[x]=q
    return(vec((1:-p,p)'))
}

// Equivalent alternative formulations for a nonbinary LP after numerical failure.
// mode 1: nonnegative normalized joint masses, eliminate forced rows.
// mode 2: conditional probabilities with one reference state eliminated per row.
// No tolerance relaxation, no alternate allocation algorithm. Empty vector = no certificate.
real colvector _ecb_lp_retry(real matrix C, real matrix A, real colvector w,
    real rowvector lo, real rowvector hi, real scalar tol, real scalar maxcells,
    real scalar g, string scalar sense, real scalar mode)
{
    class LinearProgram scalar lp
    real matrix B, mask, E, I, Q
    real colvector ref, free, ax, ix, hh, ss, be, bi, q, p
    real rowvector m0, l, u, obj, row, margin
    real scalar n,s,k,i,j,z,cap,scale,v,res,nf,all_exact
    n=rows(C); s=cols(C)
    B=J(n,s,0); mask=A; ref=J(n,1,.)
    free=selectindex(rowsum(A):>1); nf=rows(free)
    if (nf==0) return(vec(A'))
    cap=sum(w[free])
    if (missing(cap) | cap<=0) return(J(0,1,.))
    for (i=1;i<=n;i++) {
        ax=selectindex(A[i,.]')
        if (rows(ax)==0) return(J(0,1,.))
        ref[i]=ax[1]
        if (rows(ax)==1 | mode==2) {
            B[i,ref[i]]=1
            mask[i,ref[i]]=0
        }
    }
    ix=selectindex(vec(mask'):==1); k=rows(ix)
    if (k==0) return(J(0,1,.))
    hh=floor((ix:-1):/s):+1; ss=mod(ix:-1,s):+1
    // Margin change per unit of free probability / mass, scaled by free mass.
    m0=w'*B
    l=(lo-m0):/cap; u=(hi-m0):/cap
    obj=J(1,k,0)
    // Positive objective scaling, including costs below one; zero is unchanged.
    scale=max(abs(C))
    if (scale==0) scale=1
    for (z=1;z<=k;z++) {
        i=hh[z]; j=ss[z]
        if (mode==1) {
            obj[z]=C[i,j]/scale
        }
        else {
            obj[z]=(w[i]/cap)*(C[i,j]/scale-C[i,ref[i]]/scale)
        }
    }
    E=J(0,k,0); be=J(0,1,0); I=J(0,k,0); bi=J(0,1,0)
    for (z=1;z<=nf;z++) {
        i=free[z]; row=(hh:==i)'
        if (mode==1) {
            E=E \ row; be=be \ (w[i]/cap)
        }
        else {
            I=I \ row; bi=bi \ 1
        }
    }
    all_exact=(sum(lo:==hi)==s)
    for (j=1;j<=s;j++) {
        if (mode==1) row=(ss:==j)'
        else row=(((ss:==j)-(ref[hh]:==j)):*(w[hh]:/cap))'
        if (max(abs(row))==0) {
            if (m0[j]<lo[j]-tol | m0[j]>hi[j]+tol) return(J(0,1,.))
            continue
        }
        if (lo[j]==hi[j]) {
            if (all_exact & j==s) continue
            E=E \ row; be=be \ l[j]
        }
        else {
            if (lo[j]>0) {
                I=I \ (-row); bi=bi \ (-l[j])
            }
            if (hi[j]<1) {
                I=I \ row; bi=bi \ u[j]
            }
        }
    }
    if ((rows(E)+rows(I))*k>maxcells) return(J(0,1,.))
    lp=LinearProgram()
    lp.setCoefficients(obj)
    lp.setMaxOrMin(sense)
    if (rows(E)>0) lp.setEquality(E,be)
    if (rows(I)>0) lp.setInequality(I,bi)
    // Upper bounds are logically implied by the household simplex constraints.
    lp.setBounds(J(1,k,0),J(1,k,.))
    lp.setTol(tol)
    v=lp.optimize()
    if (missing(v) | lp.converged()!=1) {
        printf("ecobounds: equivalent LP mode %g did not converge: %s\n",mode,lp.errortext())
        return(J(0,1,.))
    }
    q=lp.parameters()'
    if (rows(q)!=k | hasmissing(q)) return(J(0,1,.))
    Q=B
    for (z=1;z<=k;z++) {
        i=hh[z]; j=ss[z]
        if (mode==1) Q[i,j]=q[z]/(w[i]/cap)
        else {
            Q[i,j]=q[z]
            Q[i,ref[i]]=Q[i,ref[i]]-q[z]
        }
    }
    margin=w'*Q
    res=max((max(abs(rowsum(Q):-1)),max(-Q),max(Q-A),max(lo-margin),max(margin-hi),0))
    if (hasmissing(Q) | missing(res) | res>10*tol) return(J(0,1,.))
    p=vec(Q')
    return(p)
}

real colvector _ecb_lp_one(real matrix C, real matrix A, real colvector w,
    real rowvector lo, real rowvector hi, real scalar tol, real scalar maxcells,
    real scalar g, string scalar sense)
{
    class LinearProgram scalar lp
    real scalar n,s,k,i,j,t,ne,ni,scale,v
    real colvector ix,hh,ss,be,bi,c,p,q,eqs,ineql,inequ
    real matrix E,I
    real rowvector obj
    n=rows(C); s=cols(C)
    ix=selectindex(vec(A'):==1)
    k=rows(ix)
    hh=floor((ix:-1):/s):+1
    ss=mod(ix:-1,s):+1
    if (k==n) return(vec(A'))
    eqs=selectindex(lo':==hi')
    if (rows(eqs)==s) {
        if (abs(sum(lo)-1)>tol) _ecb_fail("exact margins do not sum to one",g,498)
        eqs=eqs[|1\s-1|]
    }
    ineql=selectindex((lo':<hi'):&(lo':>0))
    inequ=selectindex((lo':<hi'):&(hi':<1))
    ne=n+rows(eqs); ni=rows(ineql)+rows(inequ)
    if ((ne+ni)*k>maxcells) _ecb_fail("dense LP exceeds maxcells(); split disjoint groups or use binary solver",g,908)
    // Preserve the original conservative dense-size guard and use binary presolve.
    if (s==2) return(_ecb_lp_binary_reduced(C,A,w,lo,hi,tol,g,sense))
    E=J(ne,k,0); be=J(ne,1,1)
    I=J(ni,k,0); bi=J(ni,1,0)
    for (t=1;t<=k;t++) E[hh[t],t]=1
    // State prevalence equations and inequalities: household conditional probabilities.
    for (i=1;i<=rows(eqs);i++) {
        j=eqs[i]; E[n+i,]=((ss:==j):*w[hh])'; be[n+i]=lo[j]
    }
    for (i=1;i<=rows(ineql);i++) {
        j=ineql[i]; I[i,]=-((ss:==j):*w[hh])'; bi[i]=-lo[j]
    }
    for (i=1;i<=rows(inequ);i++) {
        j=inequ[i]; t=rows(ineql)+i
        I[t,]=((ss:==j):*w[hh])'; bi[t]=hi[j]
    }
    c=vec(C')
    // Scale allowed objective coefficients even when all are smaller than one.
    scale=max(abs(c[ix]))
    if (scale==0) scale=1
    obj=(w[hh]:*(c[ix]:/scale))'
    lp=LinearProgram()
    lp.setCoefficients(obj)
    lp.setMaxOrMin(sense)
    lp.setEquality(E,be)
    if (ni>0) lp.setInequality(I,bi)
    lp.setBounds(J(1,k,0),J(1,k,1))
    lp.setTol(tol)
    v=lp.optimize()
    if (!missing(v) & lp.converged()==1) {
        q=lp.parameters()'
        if (rows(q)==k & !hasmissing(q)) {
            p=J(n*s,1,0); p[ix]=q
            return(p)
        }
    }
    // Preserve the original formulation's successful outcomes. Retry only after
    // lack of a certificate; every retry uses the same feasible set and tol.
    printf("ecobounds: group %g %s: original LP uncertified (%s); retrying equivalent LP\n",g,sense,lp.errortext())
    for (t=1;t<=2;t++) {
        p=_ecb_lp_retry(C,A,w,lo,hi,tol,maxcells,g,sense,t)
        if (rows(p)==n*s & !hasmissing(p)) {
            printf("ecobounds: group %g %s: equivalent LP mode %g certified\n",g,sense,t)
            return(p)
        }
    }
    _ecb_fail("LP did not certify convergence in any equivalent formulation",g,498)
    return(J(0,1,.))
}

// Check each conditional probability and all marginal constraints.
real rowvector _ecb_validate(real colvector p, real matrix C, real matrix A,
    real colvector w, real rowvector lo, real rowvector hi, real scalar g,
    real scalar tol)
{
    real matrix Q
    real rowvector margin
    real scalar i,n,s,r,value
    n=rows(C); s=cols(C)
    if (hasmissing(p) | rows(p)!=n*s) _ecb_fail("missing/invalid witness",g,498)
    Q=J(n,s,0)
    for (i=1;i<=n;i++) Q[i,]=p[|(i-1)*s+1\i*s|]'
    margin=w'*Q
    r=max((max(abs(rowsum(Q):-1)),max(-Q),max(Q-A),max(lo-margin),max(margin-hi),0))
    if (missing(r) | r>10*tol) _ecb_fail("witness violates constraints",g,498)
    value=quadcross(w,rowsum(Q:*C))
    if (missing(value)) _ecb_fail("nonfinite outcome",g,498)
    return((value,r))
}

void _ecb_run(string scalar vars, string scalar method, real scalar tol,
    real scalar maxcells, string scalar pl, string scalar pu, string scalar result)
{
    real matrix D,G,P,C,A,B,R
    real colvector w,iw,p1,p2,alllo,allhi,states,ids
    real rowvector lo,hi,t1,t2,st,tmp
    real scalar a,b,k,n,s,i,j,first,last,g,W,engine
    D=st_data(.,tokens(vars))
    // grouped, then sorted by id, then state; hand-rolled rectangular checks.
    G=panelsetup(D,1)
    R=J(rows(G),8,.)
    alllo=J(rows(D),1,.); allhi=J(rows(D),1,.)
    for (k=1;k<=rows(G);k++) {
        a=G[k,1]; b=G[k,2]; B=D[|a,1\b,8|]; g=B[1,1]
        ids=B[,2]; s=sum(ids:==ids[1]); n=rows(B)/s
        if (n!=floor(n)) _ecb_fail("nonrectangular group-state grid",g,459)
        st=B[|1,3\s,3|]'
        lo=B[|1,7\s,7|]'; hi=B[|1,8\s,8|]'
        C=J(n,s,0); A=J(n,s,0); w=J(n,1,.)
        for (i=1;i<=n;i++) {
            first=(i-1)*s+1; last=i*s
            if (any(B[|first,3\last,3|]':!=st) | any(ids[|first\last|]:!=ids[first])) _ecb_fail("each household must have the same explicit states within group",g,459)
            if (i>1) {
                if (ids[first]==ids[first-1]) _ecb_fail("nonrectangular or duplicate household",g,459)
            }
            w[i]=B[first,4]
            A[i,]=B[|first,5\last,5|]'
            C[i,]=B[|first,6\last,6|]'
        }
        if (any(rowsum(A):==0)) _ecb_fail("household has no allowed state",g,459)
        W=sum(w)
        if (missing(W) | W<=0) _ecb_fail("invalid group weight total",g,459)
        w=w:/W
        if (any(w:<=0)) _ecb_fail("weight underflow during normalization",g,459)
        if (sum(lo)>1+tol | sum(hi)<1-tol) _ecb_fail("incompatible marginal totals",g,498)
        if (method=="binary" & s!=2) _ecb_fail("binary requires exactly two explicit states per group",g,459)
        if (s==2 & method!="lp") {
            engine=1
            P=_ecb_binary(C,A,w,lo,hi,tol,g)
        }
        else {
            engine=2
            P=(_ecb_lp_one(C,A,w,lo,hi,tol,maxcells,g,"min"),
                _ecb_lp_one(C,A,w,lo,hi,tol,maxcells,g,"max"))
        }
        t1=_ecb_validate(P[,1],C,A,w,lo,hi,g,tol)
        t2=_ecb_validate(P[,2],C,A,w,lo,hi,g,tol)
        if (t1[1]>t2[1]+10*tol*max((1,abs(t1[1]),abs(t2[1])))) _ecb_fail("reversed endpoints",g,498)
        if (t1[1]>t2[1]) {
            printf("ecobounds: group %g: near-tied witnesses ordered within tolerance\n",g)
            P=P[,(2,1)]; tmp=t1; t1=t2; t2=tmp
        }
        R[k,]=(g,n,W,t1[1],t2[1],t2[1]-t1[1],engine,max((t1[2],t2[2])))
        alllo[|a\b|]=P[,1]; allhi[|a\b|]=P[,2]
    }
    st_store(.,pl,alllo)
    st_store(.,pu,allhi)
    st_matrix(result,R)
}

real rowvector _ecb_summary(real matrix R)
{
    real scalar W
    real colvector w
    W=sum(R[,3])
    if (missing(W) | W<=0) _error(459)
    w=R[,3]:/W
    return((sum(R[,2]),W,quadcross(w,R[,4]),quadcross(w,R[,5]),max(R[,8])))
}
end
