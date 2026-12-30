*! version 0.7.4 28dec2026
*! Dr. Zehra Yalniz; Prof. Dr. Figen Buyukakin; Sinan Bedir
*! Release candidate: generic, episode-based structural marginal choice estimator.
program define xtatlas, eclass sortpreserve
    version 16.0
    if replay() {
        if "`e(cmd)'"!="xtatlas" error 301
        syntax [, Level(cilevel)]
        xtatlas073_report, level(`level')
        exit
    }
    syntax varname(numeric) [if] [in], PANEL(varname numeric) EPISODE(varname numeric) ///
        TIME(varname numeric) PAIR(varname numeric) OPPONENT(varname numeric) ///
        REGIME(varname numeric) PAYOFFS(varlist numeric min=2 max=2) ///
        OPPORTUNITY(varname numeric) CLUSTER(varname numeric) ///
        [ GENerate(name) BELief(name) Level(cilevel) ]
    local y `varlist'
    local dc : word 1 of `payoffs'
    local dd : word 2 of `payoffs'
    if "`generate'"!="" confirm new variable `generate'
    if "`belief'"!="" confirm new variable `belief'
    if "`generate'"!="" & "`generate'"=="`belief'" {
        di as error "generate() and belief() must name different new variables"
        exit 198
    }
    marksample touse, novarlist
    quietly count if `touse'
    local N=r(N)
    if `N'==0 error 2000
    quietly count if `touse' & missing(`y',`panel',`episode',`time',`pair',`opponent',`regime',`dc',`dd',`opportunity',`cluster')
    if r(N)>0 {
        di as error "Selected sample contains missing required variables"
        exit 459
    }
    quietly count if `touse' & (!inlist(`y',0,1) | !inlist(`opponent',0,1) | !inlist(`regime',0,1))
    if r(N)>0 {
        di as error "Outcome, opponent and regime must be coded 0/1"
        exit 459
    }
    quietly count if `touse' & `time'<1
    if r(N)>0 {
        di as error "time() must start at 1 in each episode"
        exit 459
    }
    tempvar emin emax ctag gtag
    quietly bysort `episode': egen byte `emin'=min(`touse')
    quietly by `episode': egen byte `emax'=max(`touse')
    quietly count if `touse' & `emin'!=`emax'
    if r(N)>0 {
        di as error "if/in may select complete episodes only"
        exit 459
    }
    capture quietly bysort `touse' `episode' (`time'): assert `time'==_n & ///
        `panel'==`panel'[1] & `pair'==`pair'[1] & `cluster'==`cluster'[1] if `touse'
    if _rc {
        di as error "Each globally unique episode must have consecutive rounds 1,...,T and fixed player, pair and cluster"
        exit 459
    }
    capture quietly bysort `touse' `pair' `time' (`panel'): assert _N==2 & ///
        `panel'[1]!=`panel'[2] & `opponent'==`y'[3-_n] & ///
        `regime'==`regime'[1] & `cluster'==`cluster'[1] if `touse'
    if _rc {
        di as error "Each pair-round must contain two distinct players, reciprocal opponent actions and the same regime and cluster"
        exit 459
    }
    capture quietly bysort `touse' `pair' `panel' (`time'): assert `episode'==`episode'[1] if `touse'
    if _rc {
        di as error "pair() must identify a unique dyad episode, not a reused pairing label"
        exit 459
    }
    capture quietly bysort `touse' `panel' (`cluster'): assert `cluster'==`cluster'[1] if `touse'
    if _rc {
        di as error "Repeated observations on a player must be nested in one independent cluster"
        exit 459
    }
    quietly egen byte `ctag'=tag(`cluster') if `touse'
    quietly count if `ctag'==1
    local G=r(N)
    if `G'<6 {
        di as error "At least six independent clusters required; substantially more are recommended"
        exit 2001
    }
    foreach r in 0 1 {
        quietly count if `touse' & `regime'==`r' & `time'>1
        if r(N)==0 {
            di as error "Both regimes require post-initial rounds to identify learning"
            exit 459
        }
        foreach yy in 0 1 {
            quietly count if `touse' & `regime'==`r' & `y'==`yy'
            if r(N)==0 {
                di as error "Each regime requires both outcome values"
                exit 459
            }
        }
    }
    tempname pre
    * Design-support checks (descriptive; not unit-root or OLS pretests).
    tempvar regime_tag spread
    quietly egen byte `regime_tag'=tag(`regime' `cluster') if `touse'
    quietly gen double `spread'=`dc'-`dd' if `touse'
    matrix `pre'=J(2,7,.)
    forvalues rr=0/1 {
        local i=`rr'+1
        quietly summarize `y' if `touse' & `regime'==`rr', meanonly
        matrix `pre'[`i',1]=r(N)
        matrix `pre'[`i',2]=r(mean)
        quietly count if `regime_tag'==1 & `regime'==`rr'
        matrix `pre'[`i',3]=r(N)
        quietly count if `touse' & `regime'==`rr' & `time'>1
        matrix `pre'[`i',4]=r(N)
        quietly summarize `spread' if `touse' & `regime'==`rr'
        matrix `pre'[`i',5]=r(sd)
        quietly summarize `opportunity' if `touse' & `regime'==`rr'
        matrix `pre'[`i',6]=r(sd)
        quietly summarize `time' if `touse' & `regime'==`rr', meanonly
        matrix `pre'[`i',7]=r(max)
    }
    matrix rownames `pre'=Regime_0 Regime_1
    matrix colnames `pre'=N Share_1 Clusters Later_rounds SD_payoff_gap SD_opportunity Max_round
    di as text "XTATLAS | Pre-estimation design support"
    matlist `pre', format(%10.4f)
    di as text "Complete episodes, paired actions, coding, and cluster nesting: passed"
    tempvar phat bhat
    quietly gen double `phat'=.
    quietly gen double `bhat'=.
    tempname grad starts ll score eig cond b V nat Vnat dif eq joint ng ll0 r2 mtests metrics cal nash
    quietly sort `touse' `episode' `time'
    ereturn clear
    capture noisily mata: xtatlas071_run(st_data(.,("`cluster'","`time'","`regime'","`y'","`opponent'","`dc'","`dd'","`opportunity'"),"`touse'"),"`touse'","`phat'","`bhat'",tokens("`grad' `starts' `ll' `score' `eig' `cond' `b' `V' `nat' `Vnat' `dif' `eq' `joint' `ng' `ll0' `r2' `mtests' `metrics' `cal'"))
    local fitrc=_rc
    if `fitrc' {
        di as error "Structural fit or inference failed; check scaling, support, identification and cluster count"
        exit `fitrc'
    }
    local df=`G'-1
    matrix colnames `b'=ln_kappa0 ln_kappa1 logit_lambda0 logit_lambda1 ln_omega
    matrix colnames `V'=ln_kappa0 ln_kappa1 logit_lambda0 logit_lambda1 ln_omega
    matrix rownames `V'=ln_kappa0 ln_kappa1 logit_lambda0 logit_lambda1 ln_omega
    matrix colnames `nat'=kappa0 kappa1 lambda0 lambda1 omega
    matrix rownames `Vnat'=kappa0 kappa1 lambda0 lambda1 omega
    matrix colnames `Vnat'=kappa0 kappa1 lambda0 lambda1 omega
    matrix rownames `dif'=kappa1_minus_0 lambda1_minus_0
    matrix colnames `dif'=Difference Cluster_SE t_delta
    matrix rownames `eq'=kappa_equality lambda_equality
    matrix colnames `eq'=Transformed_difference Cluster_SE t
    matrix colnames `starts'=Converged LogCriterion MaxMeanScore
    tempvar sq ae correct
    quietly gen double `sq'=(`y'-`phat')^2 if `touse'
    quietly gen double `ae'=abs(`y'-`phat') if `touse'
    quietly gen byte `correct'=(`phat'>=.5)==`y' if `touse'
    quietly summarize `sq' if `touse', meanonly
    local brier=r(mean)
    quietly summarize `ae' if `touse', meanonly
    local mae=r(mean)
    quietly summarize `correct' if `touse', meanonly
    local acc=r(mean)
    quietly summarize `y' if `touse', meanonly
    local mu=r(mean)
    * Pair-round ordering required only for the augmented-stage Nash benchmark.
    quietly sort `touse' `pair' `time' `panel'
    mata: xtatlas073_nash(st_data(.,("`dc'","`dd'","`opportunity'","`phat'"),"`touse'"),st_matrix("`nat'"),"`nash'")
    matrix rownames `mtests'=Calibration Serial Specification All_moments
    matrix colnames `mtests'=df Chi2 P_value
    matrix colnames `metrics'=AUC Sensitivity Specificity Tjur_R2
    matrix colnames `cal'=N Mean_prediction Mean_outcome
    matrix colnames `nash'=Mean_distance Evaluated Ties_excluded
    ereturn post `b' `V', esample(`touse') obs(`N') dof(`df') depname(`y')
    ereturn scalar N_clust=`G'
    ereturn scalar ll=scalar(`ll')
    ereturn scalar ll0=scalar(`ll0')
    ereturn scalar r2_p=scalar(`r2')
    ereturn scalar r2_sse=1-`brier'/(`mu'*(1-`mu'))
    ereturn scalar brier=`brier'
    ereturn scalar rmse=sqrt(`brier')
    ereturn scalar mae=`mae'
    ereturn scalar accuracy=`acc'
    ereturn scalar majority=max(`mu',1-`mu')
    ereturn scalar gradient_check=scalar(`grad')
    ereturn scalar max_mean_score=scalar(`score')
    ereturn scalar min_eigenvalue=scalar(`eig')
    ereturn scalar condition=scalar(`cond')
    ereturn scalar regime_F=scalar(`joint')
    ereturn scalar regime_p=Ftail(2,`df',scalar(`joint'))
    ereturn scalar kappa_p=2*ttail(`df',abs(`eq'[1,3]))
    ereturn scalar lambda_p=2*ttail(`df',abs(`eq'[2,3]))
    ereturn scalar auc=`metrics'[1,1]
    ereturn scalar sensitivity=`metrics'[1,2]
    ereturn scalar specificity=`metrics'[1,3]
    ereturn scalar r2_tjur=`metrics'[1,4]
    ereturn scalar logloss=-scalar(`ll')/`N'
    ereturn scalar ndi=`nash'[1,1]
    ereturn scalar ndi_games=`nash'[1,2]
    ereturn scalar ndi_excluded=`nash'[1,3]
    ereturn scalar p_cal=`mtests'[1,3]
    ereturn scalar p_serial=`mtests'[2,3]
    ereturn scalar p_spec=`mtests'[3,3]
    ereturn scalar p_all=`mtests'[4,3]
    ereturn matrix pretest=`pre'
    ereturn matrix diagnostics=`mtests'
    ereturn matrix calibration=`cal'
    ereturn matrix nash=`nash'
    ereturn scalar cl_p_eff=scalar(ATLAS_CL_PE)
    ereturn scalar claic=-2*e(ll)+2*e(cl_p_eff)
    ereturn scalar clbic=-2*e(ll)+ln(e(N_clust))*e(cl_p_eff)
    ereturn scalar r2_adjusted=1-(1-e(r2_sse))*(e(N)-1)/(e(N)-5)
    ereturn scalar mse=e(brier)
    ereturn scalar brier_skill=e(r2_sse)
    ereturn scalar converged=1
    ereturn matrix b_natural=`nat'
    ereturn matrix V_natural=`Vnat'
    ereturn matrix contrasts=`dif'
    ereturn matrix equality=`eq'
    ereturn matrix starts=`starts'
    ereturn local cmd "xtatlas"
    ereturn local cmdline `"xtatlas `0'"'
    ereturn local vce "cluster"
    ereturn local vcetype "Robust"
    ereturn local clustvar "`cluster'"
    if "`generate'"!="" quietly gen double `generate'=`phat' if e(sample)
    if "`belief'"!="" quietly gen double `belief'=`bhat' if e(sample)
    xtatlas073_report, level(`level') fitted
end

program define xtatlas073_report
    version 16.0
    syntax [, Level(cilevel) FITTED]
    tempname bb vv nat vn dif eq nt ct fit diag starts pre crit
    matrix `bb'=e(b)
    matrix `vv'=e(V)
    matrix `nat'=e(b_natural)
    matrix `vn'=e(V_natural)
    matrix `dif'=e(contrasts)
    matrix `eq'=e(equality)
    scalar `crit'=invttail(e(df_r),(100-`level')/200)
    if "`fitted'"=="" {
        matrix `pre'=e(pretest)
        di as text "XTATLAS | Pre-estimation design support"
        matlist `pre', format(%10.4f)
    }
    di as text _newline "XTATLAS v0.7.4 | Structural panel estimation"
    di as text "Observations = " as result %10.0f e(N) as text "   Independent clusters = " as result %9.0f e(N_clust)
    di as text "Marginal log criterion = " as result %12.4f e(ll)
    di as text "Composite-likelihood information criteria (descriptive model comparison)"
    di as text "Effective parameters trace(H^-1 J) = " as result %10.5f e(cl_p_eff)
    di as text "CLAIC = " as result %12.4f e(claic) as text "   CLBIC = " as result %12.4f e(clbic)
    di as text "CLBIC uses log(number of independent clusters); compare same sample and criterion."
    di as text "McFadden-type pseudo R2 = " as result %10.5f e(r2_p)
    di as text "SSE R2 = " as result %10.5f e(r2_sse)
    di as text "Adjusted SSE R2 (descriptive) = " as result %10.5f e(r2_adjusted)
    di as text "Tjur R2 = " as result %10.5f e(r2_tjur)
    di as text "Brier skill score = " as result %10.5f e(brier_skill)
    di as text "MSE = " as result %10.5f e(mse)
    di as text "RMSE = " as result %10.5f e(rmse)
    di as text "MAE = " as result %10.5f e(mae)
    di as text "Brier score = " as result %10.5f e(brier)
    di as text "Accuracy = " as result %10.5f e(accuracy)
    di as text "AUC = " as result %10.5f e(auc)
    di as text "Log-loss = " as result %10.5f e(logloss)
    di as text "Mean Nash distance (non-tied games) = " as result %10.5f e(ndi)
    di as text "Nash stages evaluated = " as result %10.0f e(ndi_games) as text "   Tied stages excluded = " as result %10.0f e(ndi_excluded)
    di as text _newline "Unconstrained coefficients (H0: transformed parameter = 0)"
    ereturn display, level(`level')
    matrix `nt'=J(5,7,.)
    forvalues j=1/5 {
        local q=`bb'[1,`j']
        local se=sqrt(`vv'[`j',`j'])
        local lo=`q'-scalar(`crit')*`se'
        local hi=`q'+scalar(`crit')*`se'
        matrix `nt'[`j',1]=`nat'[1,`j']
        matrix `nt'[`j',2]=sqrt(`vn'[`j',`j'])
        if inlist(`j',3,4) {
            matrix `nt'[`j',3]=invlogit(`lo')
            matrix `nt'[`j',4]=invlogit(`hi')
            matrix `nt'[`j',5]=.5
        }
        else {
            matrix `nt'[`j',3]=exp(`lo')
            matrix `nt'[`j',4]=exp(`hi')
            matrix `nt'[`j',5]=1
        }
        matrix `nt'[`j',6]=`q'/`se'
        matrix `nt'[`j',7]=2*ttail(e(df_r),abs(`q'/`se'))
    }
    matrix rownames `nt'=kappa0 kappa1 lambda0 lambda1 omega
    matrix colnames `nt'=Estimate Cluster_SE CI_lower CI_upper H0_ref t P_value
    di as text _newline "Natural parameters | `level'% back-transformed confidence intervals"
    matlist `nt', format(%10.5f)
    di as text "P values test the reference in H0_ref, not absence of learning or sensitivity."
    matrix `ct'=J(2,6,.)
    forvalues j=1/2 {
        matrix `ct'[`j',1]=`dif'[`j',1]
        matrix `ct'[`j',2]=`dif'[`j',2]
        matrix `ct'[`j',3]=`dif'[`j',1]-scalar(`crit')*`dif'[`j',2]
        matrix `ct'[`j',4]=`dif'[`j',1]+scalar(`crit')*`dif'[`j',2]
        matrix `ct'[`j',5]=2*ttail(e(df_r),abs(`dif'[`j',3]))
        matrix `ct'[`j',6]=2*ttail(e(df_r),abs(`eq'[`j',3]))
    }
    matrix rownames `ct'=kappa1_minus_0 lambda1_minus_0
    matrix colnames `ct'=Difference Cluster_SE CI_lower CI_upper P_delta P_equality
    di as text _newline "Regime contrasts | natural differences (delta-method CI)"
    matlist `ct', format(%10.5f)
    di as text "Primary equality tests use transformed coefficients (P_equality)."
    di as text "Joint regime equality F(2," e(df_r) ") = " as result %9.4f e(regime_F) ///
        as text "   p = " as result %9.5f e(regime_p)
    matrix `fit'=(e(ll) \ e(ll0) \ e(r2_p) \ e(r2_sse) \ e(r2_tjur) \ e(brier) \ e(rmse) \ e(mae) \ e(logloss) \ e(auc) \ e(accuracy) \ e(majority) \ e(sensitivity) \ e(specificity))
    matrix rownames `fit'=Log_criterion Constant_criterion McFadden_R2 SSE_probability_R2 Tjur_R2 Brier RMSE MAE Log_loss AUC Accuracy Majority_accuracy Sensitivity Specificity
    matrix colnames `fit'=Value
    di as text _newline "Model fit | in-sample descriptive measures"
    matlist `fit', format(%12.5f)
    di as text "Probability R2 measures are not ordinary or adjusted OLS R2."
    di as text _newline "Game-theoretic benchmark | augmented one-stage Nash"
    di as text "Mean Nash distance = " as result %10.5f e(ndi)
    di as text "Evaluated pair-rounds = " as result %10.0f e(ndi_games) ///
        as text "   Tied pair-rounds excluded = " as result %10.0f e(ndi_excluded)
    di as text "Descriptive distance to closest equilibrium; not a dynamic Nash test."
    matrix `diag'=e(diagnostics)
    di as text _newline "Post-estimation | cluster-adjusted residual moment tests"
    matlist `diag', format(%10.5f)
    di as text "Asymptotic chi-square references; missing = insufficient cluster rank."
    di as text "Joint moment test was oversized in legacy simulations; exploratory."
    di as text _newline "Numerical diagnostics"
    di as text "Converged = " as result e(converged) ///
        as text "   Gradient check error = " as result %12.3e e(gradient_check)
    di as text "Maximum mean score = " as result %12.3e e(max_mean_score)
    di as text "Min. information eigenvalue = " as result %12.5g e(min_eigenvalue) ///
        as text "   Condition number = " as result %12.5g e(condition)
    matrix `starts'=e(starts)
    matlist `starts', format(%12.6g)
    if e(N_clust)<30 di as error "Caution: few independent clusters; t/F and moment p-values are approximate."
end

capture mata: mata drop xtatlas071_prob()
capture mata: mata drop xtatlas071_nat()
capture mata: mata drop xtatlas071_calc()
capture mata: mata drop xtatlas071_eval()
capture mata: mata drop xtatlas071_run()
capture mata: mata drop xtatlas073_moments()
capture mata: mata drop xtatlas073_mwald()
capture mata: mata drop xtatlas073_post()
capture mata: mata drop xtatlas073_nash()
mata:
real colvector xtatlas071_prob(real colvector z)
{
    real colvector e
    e=exp(-abs(z))
    return(((z:>=0):+(z:<0):*e):/(1:+e))
}
real rowvector xtatlas071_nat(real rowvector p)
{
    return((exp(p[1]),exp(p[2]),1/(1+exp(-p[3])),1/(1+exp(-p[4])),exp(p[5])))
}
// X columns: session, within-episode round, regime, own choice, rival choice, dc, dd, dw
// Sorted by episode and round; every episode starts at zero-history b=.5.
void xtatlas071_calc(real rowvector p, real matrix X, real scalar val, real rowvector g,
               real matrix S,real colvector pr,real colvector b)
{
    real scalar n,t,l0,l1,w
    real rowvector nat
    real colvector rr,r,y,rv,dc,dd,dw,k,l,ix,prev,z,e,sc,le
    real matrix db,Jx
    n=rows(X)
    rr=X[,2];r=X[,3];y=X[,4];rv=X[,5];dc=X[,6];dd=X[,7];dw=X[,8]
    nat=xtatlas071_nat(p); l0=nat[3];l1=nat[4];w=nat[5]
    k=nat[1]*(1:-r):+nat[2]*r
    l=l0*(1:-r):+l1*r
    b=J(n,1,.5); db=J(n,2,0)
    for(t=2;t<=max(rr);t++) {
        ix=selectindex(rr:==t)
        if(rows(ix)==0) continue
        prev=ix:-1
        le=rv[prev]:-b[prev]
        b[ix]=b[prev]:+l[prev]:*le
        db[ix,1]=(1:-l[prev]):*db[prev,1]:+l0*(1-l0)*(1:-r[prev]):*le
        db[ix,2]=(1:-l[prev]):*db[prev,2]:+l1*(1-l1)*r[prev]:*le
    }
    z=k:*(dd:+b:*(dc:-dd):+w*dw)
    e=exp(-abs(z))
    pr=xtatlas071_prob(z)
    val=sum(y:*z:-(z:>0):*z:-ln(1:+e))/n
    Jx=(z:*(1:-r),z:*r,k:*(dc:-dd):*db[,1],k:*(dc:-dd):*db[,2],k:*w:*dw)
    sc=y:-pr
    S=Jx:*(sc*J(1,5,1))
    g=colsum(S)/n
}
void xtatlas071_eval(real scalar todo,real rowvector p,real matrix X,real scalar val,
               real rowvector g,real matrix H)
{
    real matrix S
    real colvector pr,b
    if(max(abs(p))>20) {
        val=-1e10
        g=J(1,5,0)
        return
    }
    xtatlas071_calc(p,X,val,g,S,pr,b)
}
// Six residual moments, reset at each episode; same instruments as legacy MC.
real matrix xtatlas073_moments(real matrix X, real rowvector p, real colvector groups)
{
    real scalar n,val,i
    real rowvector g
    real matrix S,F,M
    real colvector pr,b,u,lagu,lagy,lagr,ix
    n=rows(X)
    xtatlas071_calc(p,X,val,g,S,pr,b)
    u=X[,4]-pr
    lagu=J(n,1,0); lagy=lagu; lagr=lagu
    ix=selectindex(X[,2]:>1)
    if(rows(ix)>0) {
        lagu[ix]=u[ix:-1]
        lagy[ix]=X[ix:-1,4]
        lagr[ix]=X[ix:-1,5]
    }
    F=(u,u:*pr,u:*lagu,u:*X[,3],u:*lagy,u:*lagr)
    M=J(rows(groups),6,0)
    for(i=1;i<=rows(groups);i++) {
        ix=selectindex(X[,1]:==groups[i])
        M[i,]=colsum(F[ix,])
    }
    return(M)
}
real rowvector xtatlas073_mwald(real matrix M, real matrix C, real rowvector ix)
{
    real matrix V
    real rowvector ev,z
    real scalar df,W
    df=cols(ix)
    if(rows(M)<=df) return((df,.,.))
    V=C[ix,ix]
    V=(V+V')/2
    ev=symeigenvalues(V)
    if(min(ev)<=0 | min(ev)>=. | min(ev)/max(ev)<1e-10) return((df,.,.))
    z=colsum(M[,ix])
    W=z*invsym(V)*z'
    if(W<0 | W>=.) return((df,.,.))
    return((df,W,chi2tail(df,W)))
}
void xtatlas073_post(real matrix X, real rowvector p, real colvector groups,
                    real matrix Hinv, real matrix SS, real colvector pr,
                    string rowvector out)
{
    real matrix M,Mp,Mm,D,U,C,tests,cal
    real rowvector qp,qm
    real colvector y,id,sp,dy,ix
    real scalar h,j,i,G,n1,n0,rk,a,b
    G=rows(groups)
    M=xtatlas073_moments(X,p,groups)
    D=J(6,5,.)
    for(j=1;j<=5;j++) {
        h=.0001*(1+abs(p[j])); qp=p; qm=p
        qp[j]=qp[j]+h; qm[j]=qm[j]-h
        Mp=xtatlas073_moments(X,qp,groups)
        Mm=xtatlas073_moments(X,qm,groups)
        D[,j]=(colsum(Mp)-colsum(Mm))'/(2*h)
    }
    U=M+SS*Hinv*D'
    U=U:-mean(U)
    C=(G/(G-1))*quadcross(U,U)
    tests=xtatlas073_mwald(M,C,(1,2))\xtatlas073_mwald(M,C,(3))\xtatlas073_mwald(M,C,(4,5,6))\xtatlas073_mwald(M,C,(1,2,3,4,5,6))
    st_matrix(out[17],tests)
    y=X[,4]; n1=sum(y); n0=rows(y)-n1
    id=order(pr,1); sp=pr[id]; dy=y[id]
    rk=0; i=1
    while(i<=rows(sp)) {
        j=i
        while(j<rows(sp)) {
            if(sp[j+1]!=sp[i]) break
            j++
        }
        rk=rk+((i+j)/2)*sum(dy[|i\j|])
        i=j+1
    }
    st_matrix(out[18],((rk-n1*(n1+1)/2)/(n1*n0),sum((pr:>=.5):*y)/n1,sum((pr:<.5):*(1:-y))/n0,sum(pr:*y)/n1-sum(pr:*(1:-y))/n0))
    cal=J(10,3,.)
    for(i=1;i<=10;i++) {
        a=(i-1)/10; b=i/10
        ix=selectindex((pr:>=a):*((pr:<b):+(i==10):*(pr:==b)))
        cal[i,1]=rows(ix)
        if(rows(ix)>0) {
            cal[i,2]=mean(pr[ix])
            cal[i,3]=mean(y[ix])
        }
    }
    st_matrix(out[19],cal)
}
// X columns: dc, dd, dw, predicted probability, sorted by pair-round-player.
void xtatlas073_nash(real matrix X, real rowvector nat, string scalar out)
{
    real colvector A,B,pr,ds
    real scalar i,j,a1,a2,b1,b2,p1,p2,ng,ex,nd,w
    w=nat[5]
    A=X[,1]:+w*X[,3]; B=X[,2]:+w*X[,3]; pr=X[,4]
    ng=0; ex=0; nd=0
    for(i=1;i<=rows(X);i=i+2) {
        j=i+1
        a1=A[i]; a2=A[j]; b1=B[i]; b2=B[j]
        if(min(abs((a1,a2,b1,b2)))<=1e-10) {
            ex++
            continue
        }
        ds=J(0,1,.)
        if(b1<0 & b2<0) ds=ds\((pr[i]+pr[j])/2)
        if(a1>0 & a2>0) ds=ds\((2-pr[i]-pr[j])/2)
        if(b1>0 & a2<0) ds=ds\((1-pr[i]+pr[j])/2)
        if(a1<0 & b2>0) ds=ds\((pr[i]+1-pr[j])/2)
        if(a1*b1<0 & a2*b2<0) {
            p1=-b2/(a2-b2); p2=-b1/(a1-b1)
            ds=ds\((abs(pr[i]-p1)+abs(pr[j]-p2))/2)
        }
        if(rows(ds)==0) _error(3498)
        nd=nd+min(ds); ng++
    }
    if(ng>0) st_matrix(out,(nd/ng,ng,ex))
    else st_matrix(out,(.,ng,ex))
}
void xtatlas071_run(real matrix X, string scalar usevar, string scalar pvar, string scalar bvar, string rowvector out)
{
    transmorphic opt
    real rowvector p,g,gp,gm,qp,qm,best,nat,ev,jac,se,est,lo,hi
    real matrix H,S,SS,Z,V,Vn,C,Q,tab,ct,A,starts
    real colvector pr,b,pr2,b2,groups,ix,diff,dse,qs,diffq
    real scalar j,i,h,val,vp,vm,bestval,ok,ng,n,err,mu,ll0,crit,W,condition,rc
    n=rows(X)
    starts=(0,0,-1,-1,0\1,1,-2,-2,1\2,2,1,1,-1\1,1,0,0,0)
    p=starts[1,]
    xtatlas071_eval(1,p,X,val,g,H)
    err=0
    for(j=1;j<=5;j++) {
        qp=p;qm=p;h=1e-5;qp[j]=qp[j]+h;qm[j]=qm[j]-h
        xtatlas071_eval(0,qp,X,vp,gp,H);xtatlas071_eval(0,qm,X,vm,gm,H)
        err=max((err,abs((vp-vm)/(2*h)-g[j])))
    }
    st_numscalar(out[1],err)
    if(err>1e-6 | err>=.) _error(3498)
    bestval=-1e20
    A=J(rows(starts),3,.)
    for(i=1;i<=rows(starts);i++) {
        opt=optimize_init()
        optimize_init_which(opt,"max")
        optimize_init_evaluator(opt,&xtatlas071_eval())
        optimize_init_evaluatortype(opt,"d1")
        optimize_init_argument(opt,1,X)
        optimize_init_technique(opt,"bfgs")
        optimize_init_params(opt,starts[i,])
        optimize_init_conv_maxiter(opt,500)
        optimize_init_tracelevel(opt,"none")
        rc=_optimize(opt)
        if(rc!=0) {
            A[i,1]=0
            continue
        }
        p=optimize_result_params(opt)
        xtatlas071_eval(1,p,X,val,g,H)
        ok=(optimize_result_converged(opt)==1 & max(abs(g))<.0001 & max(abs(p))<19.9 & val<. & val>-1e9)
        A[i,]=(ok,val*n,max(abs(g)))
        if(ok & val>bestval) {
            bestval=val
            best=p
        }
    }
    st_matrix(out[2],A)
    if(bestval<=-1e19) _error(3498)
    p=best
    xtatlas071_calc(p,X,val,g,S,pr,b)
    st_store(.,pvar,usevar,pr); st_store(.,bvar,usevar,b)
    st_numscalar(out[3],val*n)
    st_numscalar(out[4],max(abs(g)))
    H=J(5,5,.)
    for(j=1;j<=5;j++) {
        h=.0001*(1+abs(p[j]));qp=p;qm=p;qp[j]=qp[j]+h;qm[j]=qm[j]-h
        xtatlas071_eval(1,qp,X,vp,gp,Z);xtatlas071_eval(1,qm,X,vm,gm,Z)
        H[,j]=-(gp-gm)'*n/(2*h)
    }
    H=(H+H')/2
    ev=symeigenvalues(H)
    st_numscalar(out[5],min(ev))
    if(min(ev)<=1e-8 | min(ev)/max(ev)<1e-10 | min(ev)>=.) _error(3498)
    st_numscalar(out[6],max(ev)/min(ev))
    groups=uniqrows(sort(X[,1],1));ng=rows(groups)
    if(ng<6) _error(3498)
    SS=J(ng,5,0)
    for(i=1;i<=ng;i++) {
        ix=selectindex(X[,1]:==groups[i])
        SS[i,]=colsum(S[ix,])
    }
    Z=invsym(H)
    V=(ng/(ng-1))*Z*(SS'*SS)*Z
    V=(V+V')/2
    if(min(symeigenvalues(V))<=0) _error(3498)
    nat=xtatlas071_nat(p)
    jac=(nat[1],nat[2],nat[3]*(1-nat[3]),nat[4]*(1-nat[4]),nat[5])
    Vn=diag(jac)*V*diag(jac)
    qs=sqrt(diagonal(V));se=sqrt(diagonal(Vn))'
    C=(-1,1,0,0,0\0,0,-1,1,0)
    diff=C*nat';dse=sqrt(diagonal(C*Vn*C'))
    diffq=C*p';Q=C*V*C'
    W=(diffq'*invsym(Q)*diffq)/2
    st_matrix(out[7],p);st_matrix(out[8],V);st_matrix(out[9],nat)
    st_matrix(out[10],Vn);st_matrix(out[11],(diff,dse,diff:/dse))
    st_matrix(out[12],(diffq,sqrt(diagonal(Q)),diffq:/sqrt(diagonal(Q))))
    st_numscalar(out[13],W)
    st_numscalar(out[14],ng)
    // Composite information criteria: uncorrected session score meat.
    st_numscalar("ATLAS_CL_PE",trace(Z*(SS'*SS)))
    mu=mean(X[,4]);ll0=sum(X[,4]:*ln(mu):+(1:-X[,4]):*ln(1-mu))
    st_numscalar(out[15],ll0)
    st_numscalar(out[16],1-val*n/ll0)
    xtatlas073_post(X,p,groups,Z,SS,pr,out)
}
end

