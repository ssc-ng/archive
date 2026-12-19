*! _xtpsvarcsd_proxy 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_proxy, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=2) [if] [in] [, PROXies(varlist numeric ts) CHOLesky SHOCKs(integer 0) ///
        ROTation(string) noPOOL Lags(integer 1) TREND noCONStant LEVels CUMulate(varlist ts) STep(integer 20) ///
        REPs(integer 500) TBlock(integer -1) IBlock(integer -1) BIAS(string) BREPs(integer 0) HALL ///
        Level(cilevel) SEED(string) IRFtable noTABle noDOTS SHOCKNames(string) MLE]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = cond("`constant'" != "", 0, cond("`trend'" != "", 2, 1))
    local K : word count `varlist'
    local L : word count `proxies'
    if (`L' == 0 & "`cholesky'" == "") {
        di as err "give the external instruments in proxies(), or ask for recursive identification with {bf:cholesky}"
        exit 198
    }
    if (`L' > 0 & "`cholesky'" != "") {
        di as err "proxies() and cholesky cannot be combined"
        exit 198
    }
    if (`shocks' == 0) local shocks = cond(`L' > 0, min(`L', `K'), `K')
    if (`shocks' > `K' | (`L' > 0 & `shocks' > `L')) {
        di as err "shocks() cannot exceed the number of proxies or of variables"
        exit 198
    }
    local rotation = lower("`rotation'")
    if ("`rotation'" == "") local rotation nq
    local rr nq mr jl lt
    local s2 : list posof "`rotation'" in rr
    if (`s2' == 0) {
        di as err "rotation() must be nq, mr, jl or lt"
        exit 198
    }
    local bias = lower("`bias'")
    if ("`bias'" == "") local bias none
    local bb none kilian full
    local bc : list posof "`bias'" in bb
    if (`bc' == 0) {
        di as err "bias() must be none, kilian or full"
        exit 198
    }
    local --bc
    if (`breps' == 0) local breps = max(50, `reps')
    qui count if `touse'
    local nobs = r(N)
    tempname cum
    _xtpsvarcsd_tools cum `varlist', matrix(`cum') `levels' cumulate(`cumulate')
    qui levelsof `iv' if `touse', local(ii)
    local n_ : word count `ii'
    local t_ = floor(`nobs' / `n_') - `lags'
    if (`tblock' < 0) local tblock = max(1, round(`t_' / 10))
    if (`iblock' < 0) local iblock = cond(`n_' >= 10, max(1, round(`n_' / 10)), 1)
    if (`reps' > 0 & `tblock' == 0 & `iblock' == 0) {
        di as err "tblock() and iblock() cannot both be zero"
        exit 198
    }
    if (`tblock' > `t_' | `iblock' > `n_') {
        di as err "block lengths exceed the sample size"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'
    tsrevar `varlist'
    local yv `r(varlist)'
    local pv
    if (`L' > 0) {
        tempvar t2
        tsrevar `proxies'
        local pv `r(varlist)'
    }
    if (`reps' > 0 & "`dots'" == "") di as txt "Panel block bootstrap (" as res `reps' as txt " replications)"
    mata: _xpsv_proxy_st("`yv'", "`pv'", "`iv'", "`tv'", "`touse'", `dl', `lags', `det', `="`mle'" == ""', `shocks', `s2', `="`pool'" == ""', `step', st_matrix("`cum'"), `reps', `tblock', `iblock', `bc', `breps', `="`hall'" != ""', `level', `="`dots'" == ""')
    if (`reps' > 0 & "`dots'" == "") di
    tempname b V B Bse BB SS PP R C BU RT IRF RU FE ST BS
    matrix `b' = r(b)
    matrix `V' = r(V)
    matrix `B' = r(B)
    matrix `Bse' = r(Bse)
    matrix `R' = r(irf)
    matrix `C' = r(cd)
    matrix `BU' = r(bunits)
    matrix `RT' = r(roots)
    matrix `RU' = r(Rcomposite)
    local n_g = r(N_g)
    local T = r(T)
    local hasfe = `shocks' == `K'
    if (`hasfe') matrix `FE' = r(fevd)
    if (`L' > 0) matrix `ST' = r(strength)
    if (`reps' > 0) {
        matrix `BS' = r(bsirf)
        local done = r(reps)
    }
    _xtpsvarcsd_tools names `varlist', lags(`lags') det(`det')
    local eqs "`r(eqs)'"
    local xn "`r(xn)'"
    if ("`shocknames'" == "") {
        if (`L' > 0) {
            forvalues j = 1/`shocks' {
                local shocknames `shocknames' shock`j'
            }
            if (`shocks' == `L') {
                _xtpsvarcsd_tools names `proxies'
                local shocknames `r(eqs)'
            }
        }
        else local shocknames `eqs'
    }
    if (`: word count `shocknames'' != `shocks') {
        di as err "shocknames() must give `shocks' names"
        exit 198
    }
    foreach e of local eqs {
        foreach x of local xn {
            local cn `cn' `x'
            local ceq `ceq' `e'
        }
    }
    local nx : word count `xn'
    matrix colnames `b' = `cn'
    matrix coleq `b' = `ceq'
    matrix colnames `V' = `cn'
    matrix coleq `V' = `ceq'
    matrix rownames `V' = `cn'
    matrix roweq `V' = `ceq'
    local idt = cond(`L' > 0, "`L' prox`=cond(`L' == 1, "y", "ies")', `=upper("`rotation'")', " + cond("`pool'" == "", "pooled moments", "unit by unit"), "recursive (Cholesky)")
    local bt = cond(`reps' > 0, "time `tblock', unit `iblock'", "none")
    _xtpsvarcsd_tools head, title("Mean-group panel SVAR with panel block bootstrap") cite("Empting, Ozturk, Maxand and Wagner (2026)") ///
        sub("Identification: `idt'") ///
        left("Units=`n_g'" "Periods used=`T'" "Lags=`lags'" "Shocks=`shocks'") ///
        right("Block lengths=`bt'" "Replications=`reps'" "Bias correction=`bias'" "Interval=`=cond("`hall'" != "", "Hall", "percentile")', `level'%")
    if ("`table'" == "") {
        mata: _xpsv_split("`b'", "`V'", "`BB'", "`SS'", "`PP'", `nx')
        di
        di as txt "{bf:VAR coefficients, mean over units}"
        mata: _xpsv_eqtab("`BB'", "`SS'", "`PP'", "`eqs'", "`xn'", "Regressor", 4)
        di as txt "Equations in columns, mean-group standard errors in parentheses."
        di as txt "* p<0.10, ** p<0.05, *** p<0.01"
        * impact matrix: variables in rows
        tempname T1 T2 T3
        matrix `T1' = `B''
        matrix `T2' = `Bse''
        mata: st_matrix("`T3'", 2 * normal(-abs(st_matrix("`T1'") :/ st_matrix("`T2'"))))
        di
        di as txt "{bf:Mean-group impact matrix B: response of the row variable to the column shock}"
        mata: _xpsv_eqtab("`T1'", "`T2'", "`T3'", "`shocknames'", "`eqs'", "Variable", 4)
        if (`L' > 0) {
            di as txt "Singular values of the covariance of shocks and proxies:" _continue
            forvalues j = 1/`shocks' {
                di as res " " %7.4f `ST'[1, `j'] _continue
            }
            di
        }
    }
    _xtpsvarcsd_tools cdtab `C', eqs(`eqs') title("Pesaran CD test on the VAR residuals")
    matrix `IRF' = `R'
    if (`reps' == 0) {
        mata: st_matrix("`IRF'", (st_matrix("`R'")[., 1..4], st_matrix("`R'")[., (8, 9)], st_matrix("`R'")[., 7..11]))
    }
    matrix colnames `IRF' = shock response step est lo hi bse mgse_lo mgse_hi mgpc_lo mgpc_hi
    if ("`irftable'" != "") {
        _xtpsvarcsd_tools steps `step'
        mata: _xpsv_irftab("`IRF'", "`shocknames'", "`eqs'", strtoreal(tokens("`r(steps)'")), 4, 1)
    }
    matrix colnames `B' = `shocknames'
    matrix rownames `B' = `eqs'
    matrix colnames `Bse' = `shocknames'
    matrix rownames `Bse' = `eqs'
    matrix colnames `C' = cd p rho absrho
    matrix rownames `C' = `eqs'
    matrix colnames `RT' = unit maxroot
    ereturn post `b' `V', esample(`touse') obs(`nobs')
    ereturn matrix irf = `IRF'
    ereturn matrix irf_units = `RU'
    ereturn matrix B = `B'
    ereturn matrix B_se = `Bse'
    ereturn matrix cd = `C'
    ereturn matrix b_units = `BU'
    ereturn matrix roots = `RT'
    if (`hasfe') {
        matrix colnames `FE' = shock response step total common idiosyncratic
        ereturn matrix fevd = `FE'
    }
    if (`L' > 0) ereturn matrix strength = `ST'
    if (`reps' > 0) {
        ereturn matrix irf_boot = `BS'
        ereturn scalar reps = `done'
        ereturn scalar tblock = `tblock'
        ereturn scalar iblock = `iblock'
    }
    ereturn scalar N_g = `n_g'
    ereturn scalar T = `T'
    ereturn scalar lags = `lags'
    ereturn scalar step = `step'
    ereturn scalar level = `level'
    ereturn local bias "`bias'"
    ereturn local rotation "`rotation'"
    ereturn local proxies "`proxies'"
    ereturn local shocknames "`shocknames'"
    ereturn local respnames "`eqs'"
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local vcetype "Mean group"
    ereturn local title "Mean-group panel SVAR (Empting et al. 2026)"
    ereturn local subcmd "proxy"
    ereturn local cmd "xtpsvarcsd"
end
