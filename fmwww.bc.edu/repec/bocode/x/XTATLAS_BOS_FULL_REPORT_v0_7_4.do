*! XTATLAS v0.7.4 | Full BOS empirical report, standalone DO-file
*! Dr. Zehra Yalniz; Prof. Dr. Figen Buyukakin; Sinan Bedir
*! Based on v0.7.3 estimator; reporting updated. No Monte Carlo rerun.
*! Clears active dataset and in-memory programs. Writes a timestamped text log.
*! Syntax: do XTATLAS_BOS_FULL_REPORT.do "absolute/path/XTATLAS_BOS_PANEL.dta"
*! No participant-level records are exported. Updated reporting requires Stata verification.
version 16
clear all
set more off
set linesize 132
args datapath
if "`datapath'"=="" local datapath "data/XTATLAS_BOS_PANEL.dta"
confirm file "`datapath'"
local day=subinstr("`c(current_date)'"," ","",.)
local tm=subinstr("`c(current_time)'",":","",.)
local logpath "XTATLAS_BOS_REPORT_`day'_`tm'.log"
capture log close atlasfull
log using "`logpath'", text name(atlasfull)
di as text "XTATLAS | FULL EMPIRICAL REPORT | BOS 2011"
di as text "Data: DOI 10.3886/E114383V1; all reconstructed games"
* The original ADO follows. It is defined in memory, not installed or changed on disk.
*! version 0.7.4 28dec2026
*! Zehra Yalniz; Prof. Dr. Figen Buyukakin; Sinan Bedir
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


* ====================================================================
* 1. DATA, DESIGN, PRE-ESTIMATION CHECKS
* ====================================================================
use "`datapath'", clear
confirm variable id time episode round pair session_id opponent_id game_length game_type analysis_sample
isid id time
isid episode round
assert inlist(choice,0,1) & inlist(rival,0,1)
assert delta>0 & delta<1
assert temptation>reward & reward>punishment & punishment>sucker
bysort pair round (id): assert _N==2
by pair round: assert choice==rival[3-_n] & opponent_id==id[3-_n]
bysort episode (round): assert round==_n & _N==game_length
gen double atlas_dc=dcoop/100
gen double atlas_dd=dcomp/100
gen double atlas_riskgap=cont_gain-(temptation-reward+punishment-sucker)
assert abs(atlas_riskgap)>1e-10
gen byte atlas_regime=atlas_riskgap>0
gen double atlas_dw=ln(1+delta/(1-delta)*reward/100)-ln(1+delta/(1-delta)*punishment/100)
assert !missing(atlas_dc,atlas_dd,atlas_dw,atlas_regime)
di as text _newline "1. SAMPLE AND DESIGN SUPPORT"
egen byte atlas_player_tag=tag(id)
egen byte atlas_game_tag=tag(pair)
egen byte atlas_episode_tag=tag(episode)
egen byte atlas_session_tag=tag(session_id)
quietly count if atlas_player_tag
di as text "Participants = " as result r(N)
quietly count if atlas_game_tag
di as text "Dyad-game episodes = " as result r(N)
quietly count if atlas_episode_tag
di as text "Player-game episodes = " as result r(N)
quietly count if atlas_session_tag
di as text "Independent session clusters = " as result r(N)
bysort session_id: egen byte atlas_rmin=min(atlas_regime)
bysort session_id: egen byte atlas_rmax=max(atlas_regime)
quietly count if atlas_session_tag & atlas_rmin!=atlas_rmax
di as text "Clusters spanning both incentive regimes = " as result r(N)
tab atlas_regime
tab session_id atlas_regime
tab game_type atlas_regime
tabstat choice atlas_dc atlas_dd atlas_dw atlas_riskgap, by(atlas_regime) statistics(n mean sd min max) columns(statistics)
di as text _newline "1B. Preliminary descriptive cooperation-rate contrast"
di as text "H0: raw cooperation rates are equal across incentive regimes. Not a structural or causal pretest."
regress choice i.atlas_regime, vce(cluster session_id)
test 1.atlas_regime
di as text "Cluster t/F references approximate; the treatment is not a macroeconomic regime."
* No ADF, Hausman, OLS residual tests: these are not appropriate structural pretests.
* ====================================================================
* 2. STRUCTURAL ESTIMATION, NATURAL INFERENCE, REGIME TESTS,
*    GLOBAL FIT, RESIDUAL MOMENTS, NUMERICAL DIAGNOSTICS
* ====================================================================
di as text _newline "2. XTATLAS STRUCTURAL ESTIMATION"
xtatlas choice, panel(id) episode(episode) time(round) pair(pair) ///
    opponent(rival) regime(atlas_regime) payoffs(atlas_dc atlas_dd) ///
    opportunity(atlas_dw) cluster(session_id) generate(atlas_phat) belief(atlas_belief)
estimates store atlas_full
matrix ATLAS_NAT=e(b_natural)
scalar ATLAS_W=ATLAS_NAT[1,5]
scalar ATLAS_NDI=e(ndi)
scalar ATLAS_GLOBAL_AUC=e(auc)
scalar ATLAS_GLOBAL_RMSE=e(rmse)
scalar ATLAS_GLOBAL_MAE=e(mae)
scalar ATLAS_GLOBAL_N=e(N)
* Reproduction tolerances for the original full BOS dataset.
assert e(N)==14620 & e(N_clust)==10 & e(converged)==1
assert abs(e(ll)+6795.8113)<.05
assert abs(ATLAS_NAT[1,1]-5.62352)<.03 & abs(ATLAS_NAT[1,2]-3.72192)<.03
assert abs(ATLAS_NAT[1,3]-.83881)<.015 & abs(ATLAS_NAT[1,4]-.60247)<.015
assert abs(ATLAS_NAT[1,5]-.44457)<.015
assert abs(e(regime_p)-.02571)<.005
assert abs(e(rmse)-.3924443)<.0001 & abs(e(mae)-.3062964)<.0001
assert abs(e(auc)-.7079)<.001 & abs(e(ndi)-.223)<.002
assert !missing(atlas_phat,atlas_belief) & inrange(atlas_phat,0,1) & inrange(atlas_belief,0,1)
assert atlas_belief==.5 if round==1
assert e(ndi_games)==7310 & e(ndi_excluded)==0
assert !missing(e(p_cal),e(p_serial),e(p_spec),e(p_all))
assert e(gradient_check)<1e-6 & e(min_eigenvalue)>0
di as result "Original BOS parameter and fit assertions PASSED"
di as text "Adjusted McFadden pseudo-R2 (parameter-count penalty, not OLS adjusted R2) = " ///
    as result %10.5f (1-(e(ll)-colsof(ATLAS_NAT))/e(ll0))
* ====================================================================
* 3. PREDICTION AND BELIEF DESCRIPTIVE STATISTICS
* ====================================================================
di as text _newline "3. FITTED PROBABILITIES AND LEARNED BELIEFS"
summarize atlas_phat atlas_belief, detail
tabstat atlas_phat atlas_belief, by(atlas_regime) statistics(n mean sd min p25 p50 p75 max) columns(statistics)
di as text _newline "Mean model probabilities by incentive regime and observed action"
tabstat atlas_phat, by(atlas_regime) statistics(n mean sd min max)
* ====================================================================
* 4. GLOBAL AND REGIME-SPECIFIC PROBABILITY PERFORMANCE
* ====================================================================
gen double atlas_sq=(choice-atlas_phat)^2
gen double atlas_abs=abs(choice-atlas_phat)
gen double atlas_prclip=max(1e-15,min(1-1e-15,atlas_phat))
gen double atlas_logloss=-(choice*ln(atlas_prclip)+(1-choice)*ln(1-atlas_prclip))
capture program drop atlas_report_metrics
program define atlas_report_metrics, rclass
    version 16
    syntax [if]
    marksample touse, novarlist
    tempvar rk
    quietly summarize choice if `touse', meanonly
    local N=r(N)
    local mu=r(mean)
    local n1=r(sum)
    local n0=`N'-`n1'
    quietly summarize atlas_sq if `touse', meanonly
    local mse=r(mean)
    quietly summarize atlas_abs if `touse', meanonly
    local mae=r(mean)
    quietly summarize atlas_logloss if `touse', meanonly
    local loss=r(mean)
    local auc=.
    local tjur=.
    local sse=.
    local mcf=.
    if `n1'>0 & `n0'>0 {
        quietly egen double `rk'=rank(atlas_phat) if `touse'
        quietly summarize `rk' if `touse' & choice==1, meanonly
        local auc=(r(sum)-`n1'*(`n1'+1)/2)/(`n1'*`n0')
        quietly summarize atlas_phat if `touse' & choice==1, meanonly
        local m1=r(mean)
        quietly summarize atlas_phat if `touse' & choice==0, meanonly
        local tjur=`m1'-r(mean)
        local sse=1-`mse'/(`mu'*(1-`mu'))
        local mcf=1-`loss'/(-`mu'*ln(`mu')-(1-`mu')*ln(1-`mu'))
    }
    return scalar N=`N'
    return scalar share=`mu'
    return scalar mse=`mse'
    return scalar rmse=sqrt(`mse')
    return scalar mae=`mae'
    return scalar loss=`loss'
    return scalar auc=`auc'
    return scalar sse=`sse'
    return scalar mcf=`mcf'
    return scalar tjur=`tjur'
end
matrix ATLAS_FIT=J(3,10,.)
forvalues i=1/3 {
    if `i'==1 quietly atlas_report_metrics
    else quietly atlas_report_metrics if atlas_regime==`i'-2
    matrix ATLAS_FIT[`i',1]=(r(N),r(share),r(mse),r(rmse),r(mae),r(loss),r(auc),r(mcf),r(sse),r(tjur))
}
matrix rownames ATLAS_FIT=Overall Regime_0 Regime_1
matrix colnames ATLAS_FIT=N Coop_share MSE_Brier RMSE MAE Log_loss AUC McFadden_R2 SSE_R2 Tjur_R2
di as text _newline "4. IN-SAMPLE PROBABILITY PERFORMANCE BY REGIME"
matlist ATLAS_FIT, format(%10.5f)
assert abs(ATLAS_FIT[1,4]-scalar(ATLAS_GLOBAL_RMSE))<1e-8
assert abs(ATLAS_FIT[1,5]-scalar(ATLAS_GLOBAL_MAE))<1e-8
assert abs(ATLAS_FIT[1,7]-scalar(ATLAS_GLOBAL_AUC))<1e-8
di as text "Each regime's R2 uses its own sample intercept-only baseline."
* ROC reference as in original report; explicitly not used for clustered inference.
di as text _newline "ROC descriptive comparison; ordinary roctab CI does NOT account for clustering."
roctab choice atlas_phat
* Fixed-fit leave-one-session-out sensitivity: not out-of-sample or a refit CI.
levelsof session_id, local(atlas_sessions)
matrix ATLAS_AUC_SENS=J(10,2,.)
local i=0
foreach g of local atlas_sessions {
    local ++i
    quietly atlas_report_metrics if session_id!=`g'
    matrix ATLAS_AUC_SENS[`i',1]=`g'
    matrix ATLAS_AUC_SENS[`i',2]=r(auc)
}
matrix colnames ATLAS_AUC_SENS=Omitted_session AUC_fixed_fit
di as text "AUC sensitivity to excluding one session (fixed fitted probabilities; NOT held-out validation)"
matlist ATLAS_AUC_SENS, format(%10.5f)
* ====================================================================
* 5. CLASSIFICATION, CONFUSION MATRICES, FIXED AND PREVALENCE CUTOFF
* ====================================================================
quietly summarize choice, meanonly
local prev=r(mean)
matrix ATLAS_CLASS=J(6,11,.)
local i=0
foreach cutoff in .5 `prev' {
    forvalues rr=-1/1 {
        local ++i
        local sel "1"
        if `rr'>=0 local sel "atlas_regime==`rr'"
        quietly count if (`sel') & choice==1 & atlas_phat>=`cutoff'
        local TP=r(N)
        quietly count if (`sel') & choice==0 & atlas_phat>=`cutoff'
        local FP=r(N)
        quietly count if (`sel') & choice==0 & atlas_phat<`cutoff'
        local TN=r(N)
        quietly count if (`sel') & choice==1 & atlas_phat<`cutoff'
        local FN=r(N)
        local sens=cond(`TP'+`FN'>0,`TP'/(`TP'+`FN'),.)
        local spec=cond(`TN'+`FP'>0,`TN'/(`TN'+`FP'),.)
        local prec=cond(`TP'+`FP'>0,`TP'/(`TP'+`FP'),.)
        local f1=cond(2*`TP'+`FP'+`FN'>0,2*`TP'/(2*`TP'+`FP'+`FN'),.)
        local acc=(`TP'+`TN')/(`TP'+`FP'+`TN'+`FN')
        matrix ATLAS_CLASS[`i',1]=(`cutoff',`TP',`FP',`TN',`FN',`acc',`sens',`spec',(`sens'+`spec')/2,`prec',`f1')
    }
}
matrix rownames ATLAS_CLASS=All_05 R0_05 R1_05 All_prev R0_prev R1_prev
matrix colnames ATLAS_CLASS=Cutoff TP FP TN FN Accuracy Recall Specificity Balanced_acc Precision F1
di as text _newline "5. CLASSIFICATION | 0.5 AND FULL-SAMPLE COOPERATION PREVALENCE"
matlist ATLAS_CLASS, format(%10.5f)
di as text "Precision undefined when no positive predictions. The prevalence cutoff is descriptive, not tuned or validated out of sample."
* ====================================================================
* 6. CALIBRATION TABLE, MOMENT TESTS ALREADY PRODUCED BY ADO
* ====================================================================
estimates restore atlas_full
matrix ATLAS_CAL=e(calibration)
matrix rownames ATLAS_CAL=Bin_01 Bin_02 Bin_03 Bin_04 Bin_05 Bin_06 Bin_07 Bin_08 Bin_09 Bin_10
di as text _newline "6. CALIBRATION BY TEN EQUAL-WIDTH PROBABILITY BINS"
matlist ATLAS_CAL, format(%10.5f)
di as text "Bins cover [0,.1), [.1,.2), ... [.9,1]; empty bins have missing means."
matrix ATLAS_MTEST=e(diagnostics)
di as text "Estimation-adjusted cluster residual moment tests (exploratory chi-square reference)"
matlist ATLAS_MTEST, format(%12.6g)
di as text "Rejecting a restriction is an empirical diagnostic finding, not a software failure."
* ====================================================================
* 7. GAME THEORY: RAW AND OPPORTUNITY-AUGMENTED ONE-STAGE EQUILIBRIA
* ====================================================================
di as text _newline "7. NASH EQUILIBRIUM TYPES AND DISTANCE"
* All rows represent two-player games; tag one observation per pair-round.
bysort pair round (id): gen byte atlas_stage=(_n==1)
by pair round: gen double atlas_other_p=atlas_phat[3-_n]
gen double atlas_A=atlas_dc+scalar(ATLAS_W)*atlas_dw
gen double atlas_B=atlas_dd+scalar(ATLAS_W)*atlas_dw
gen double atlas_A0=atlas_dc
gen double atlas_B0=atlas_dd
foreach type in raw aug {
    local aa atlas_A0
    local bb atlas_B0
    if "`type'"=="aug" {
        local aa atlas_A
        local bb atlas_B
    }
    bysort pair round (id): gen double `type'_A2=`aa'[3-_n]
    by pair round: gen double `type'_B2=`bb'[3-_n]
    gen byte `type'_tie=min(abs(`aa'),abs(`bb'),abs(`type'_A2),abs(`type'_B2))<=1e-10
    gen byte `type'_dd=(`bb'<0 & `type'_B2<0) if !`type'_tie
    gen byte `type'_cc=(`aa'>0 & `type'_A2>0) if !`type'_tie
    gen byte `type'_cd=(`bb'>0 & `type'_A2<0) if !`type'_tie
    gen byte `type'_dc=(`aa'<0 & `type'_B2>0) if !`type'_tie
    gen byte `type'_mixed=(`aa'*`bb'<0 & `type'_A2*`type'_B2<0) if !`type'_tie
    gen byte `type'_pure=`type'_dd+`type'_cc+`type'_cd+`type'_dc if !`type'_tie
    gen byte `type'_total=`type'_pure+`type'_mixed if !`type'_tie
    assert `type'_total>=1 & `type'_total<. if !`type'_tie
    gen byte `type'_unique=(`type'_total==1) if !`type'_tie
    gen byte `type'_multiple=(`type'_total>1) if !`type'_tie
    gen byte `type'_realized=((choice==0 & rival==0 & `type'_dd==1) | ///
        (choice==1 & rival==1 & `type'_cc==1) | ///
        (choice==1 & rival==0 & `type'_cd==1) | ///
        (choice==0 & rival==1 & `type'_dc==1)) if !`type'_tie
    di as text _newline "`type': count of stages with each equilibrium (categories may overlap)"
    tabstat `type'_tie `type'_dd `type'_cc `type'_cd `type'_dc `type'_mixed ///
        `type'_unique `type'_multiple `type'_realized if atlas_stage, by(atlas_regime) statistics(sum n) columns(statistics)
    tab `type'_total atlas_regime if atlas_stage, missing
    gen double `type'_ndd=(atlas_phat+atlas_other_p)/2 if `type'_dd==1
    gen double `type'_ncc=(2-atlas_phat-atlas_other_p)/2 if `type'_cc==1
    gen double `type'_ncd=(1-atlas_phat+atlas_other_p)/2 if `type'_cd==1
    gen double `type'_ndc=(atlas_phat+1-atlas_other_p)/2 if `type'_dc==1
    gen double `type'_p1=-`type'_B2/(`type'_A2-`type'_B2) if `type'_mixed==1
    gen double `type'_p2=-`bb'/(`aa'-`bb') if `type'_mixed==1
    gen double `type'_nmix=(abs(atlas_phat-`type'_p1)+abs(atlas_other_p-`type'_p2))/2 if `type'_mixed==1
    egen double `type'_ndi=rowmin(`type'_ndd `type'_ncc `type'_ncd `type'_ndc `type'_nmix)
    replace `type'_ndi=. if `type'_tie
    di as text "Mean minimum L1 distance / 2 to nearest equilibrium, by regime"
    tabstat `type'_ndi if atlas_stage, by(atlas_regime) statistics(n mean sd min max)
}
quietly summarize aug_ndi if atlas_stage, meanonly
assert abs(r(mean)-scalar(ATLAS_NDI))<1e-8
di as text "Stage-game Nash is descriptive, conditional on the supplied continuation proxy; not a full dynamic Nash or causal test."
* ====================================================================
* 8. CONCLUSION AND REPRODUCIBILITY
* ====================================================================
estimates restore atlas_full
di as text _newline "8. SAVED ESTIMATION RESULTS (available in memory)"
ereturn list
di as text "All original BOS coefficient, fit and Nash assertions passed."
di as text "Ten independent sessions; only two span both incentive regimes."
di as text "No causal regime interpretation, no ordinary OLS adjusted R2, no full dynamic equilibrium."
* ====================================================================
* 9. PUBLICATION-READY REGRESSION TABLE
* ====================================================================
estimates restore atlas_full
matrix PUB_B=e(b)
matrix PUB_V=e(V)
matrix PUB_N=e(b_natural)
matrix PUB_NV=e(V_natural)
local names : colnames PUB_B
local natural : colnames PUB_N
local crit=invttail(e(df_r),.025)
di as text _newline "9. PUBLICATION-READY REGRESSION TABLE | BOS 2011"
di as text "Dependent variable: choice | Session-clustered inference"
di as text "{hline 112}"
di as text %-22s "Parameter" %15s "Coefficient" %13s "Cluster SE" %10s "t" %12s "p-value" %15s "95% CI lower" %15s "95% CI upper"
di as text "{hline 112}"
foreach scale in transformed natural {
    di as text "`scale' parameters"
    forvalues j=1/5 {
        local q=PUB_B[1,`j']
        local se=sqrt(PUB_V[`j',`j'])
        local t=`q'/`se'
        local p=2*ttail(e(df_r),abs(`t'))
        local lo=`q'-`crit'*`se'
        local hi=`q'+`crit'*`se'
        local name : word `j' of `names'
        if "`scale'"=="natural" {
            local name : word `j' of `natural'
            local q=PUB_N[1,`j']
            local se=sqrt(PUB_NV[`j',`j'])
            if inlist(`j',3,4) {
                local lo=invlogit(`lo')
                local hi=invlogit(`hi')
            }
            else {
                local lo=exp(`lo')
                local hi=exp(`hi')
            }
        }
        local stars=cond(`p'<.01,"***",cond(`p'<.05,"**",cond(`p'<.10,"*","")))
        local coef=strtrim(string(`q',"%12.6f"))+"`stars'"
        di as text %-22s "`name'" as result %15s "`coef'" %13.6f `se' %10.3f `t' %12.6f `p' %15.6f `lo' %15.6f `hi'
    }
    di as text "{hline 112}"
}
foreach stat in N N_clust ll ll0 cl_p_eff claic clbic r2_p r2_sse r2_adjusted r2_tjur brier_skill mse rmse mae logloss auc accuracy majority sensitivity specificity ndi regime_F regime_p p_cal p_serial p_spec p_all {
    di as text %-30s "`stat'" as result %18.6f e(`stat')
}
di as text "{hline 112}"
di as text "*** p<.01; ** p<.05; * p<.10. Natural-scale stars/t/p test transformed nulls: kappa/omega=1, lambda=.5."
di as text "Natural SE: delta method; CI: back-transformed. Adjusted SSE R2 is descriptive, not OLS."
di as text "CLAIC/CLBIC: trace(H^-1 J), uncorrected session score meat; CLBIC uses ln(session count)."
di as text "Only 10 independent clusters; inference approximate. All fit measures are in-sample."
di as text "Residual moment rejections indicate model limitations; no positive predictions at cutoff .5 in original BOS fit."

di as result "XTATLAS FULL EMPIRICAL REPORT COMPLETE"
di as text "Report log: `logpath'"
log close atlasfull
