*! _xtpsvarcsd_hbayes 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_hbayes, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=1) [if] [in] [, Lags(integer 1) TREND noCONStant FACtors(numlist integer >=0) ///
        DRaws(integer 5000) BUrn(integer 2500) THIN(integer 5) PRIOR(numlist min=2 max=2) POOLed ///
        IDent(string) LEVels CUMulate(varlist ts) STep(integer 20) Level(real 68) SEED(string) ///
        HDecomp HDSTart(string) HDSAVing(string asis) IRFtable noTABle noDOTS UNITs SHOCKNames(string)]
    _xtpsvarcsd_tools load bayes
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = cond("`constant'" != "", 0, cond("`trend'" != "", 2, 1))
    local K : word count `varlist'
    local ident = lower("`ident'")
    if ("`ident'" == "") local ident short
    local aa short long mixed
    local idc : list posof "`ident'" in aa
    if (`idc' == 0) {
        di as err "ident() must be short, long or mixed"
        exit 198
    }
    if (`idc' == 3 & mod(`K', 2)) {
        di as err "ident(mixed) needs an even number of variables"
        exit 198
    }
    if ("`factors'" == "") local factors 1
    local nf : word count `factors'
    if (`nf' == 1) {
        local f0 `factors'
        local factors
        forvalues j = 1/`K' {
            local factors `factors' `f0'
        }
    }
    else if (`nf' != `K') {
        di as err "factors() takes one number, or one number for each equation"
        exit 198
    }
    if ("`prior'" == "") local prior 0 -1
    tokenize `prior'
    local s0 `1'
    local v0 `2'
    if (`draws' < 10 | `burn' < 0 | `thin' < 1 | floor(`draws' / `thin') < 10) {
        di as err "draws()/thin() must leave at least 10 draws"
        exit 198
    }
    if (`level' <= 0 | `level' >= 100) {
        di as err "level() must be between 0 and 100"
        exit 198
    }
    local hd = "`hdecomp'`hdsaving'" != ""
    local h0 .
    if ("`hdstart'" != "") local h0 = `hdstart'
    if ("`seed'" != "") set seed `seed'
    tempname cum nfq
    _xtpsvarcsd_tools cum `varlist', matrix(`cum') `levels' cumulate(`cumulate')
    matrix `nfq' = J(1, `K', 0)
    forvalues j = 1/`K' {
        matrix `nfq'[1, `j'] = real("`: word `j' of `factors''")
    }
    if ("`dots'" == "") di as txt "Gibbs sampler (" as res `burn' as txt " + " as res `draws' as txt " draws)"
    tsrevar `varlist'
    mata: _xpsv_hbayes_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `det', st_matrix("`nfq'"), `draws', `burn', `thin', `s0', `v0', `idc', `step', st_matrix("`cum'"), `hd', `h0', `level', `="`dots'" == ""', `="`pooled'" != ""')
    tempname b V M LA LD BU SU SG RT IRF RU F LO FQ HS C B S P
    matrix `M' = r(bbar)
    matrix `V' = r(Vbar)
    matrix `LA' = r(lambda)
    matrix `LD' = r(lambdadraws)
    local dg1 = el(r(lambdadiag), 1, 1)
    local dg2 = el(r(lambdadiag), 1, 2)
    matrix `BU' = r(bunits)
    matrix `SU' = r(sdunits)
    matrix `SG' = r(Sunits)
    matrix `RT' = r(roots)
    matrix `IRF' = r(irf)
    matrix `RU' = r(Rcomposite)
    local q = r(nfactors)
    if (`q' > 0) {
        matrix `F' = r(factors)
        matrix `LO' = r(loadings)
        matrix `FQ' = r(factoreq)
    }
    if (`hd') matrix `HS' = r(hdshare)
    capture matrix `C' = r(cd)
    local hascd = _rc == 0
    if (`hascd') local hascd = colsof(`C') >= 8
    local n_g = r(N_g)
    local T = r(T)
    local kept = r(kept)
    _xtpsvarcsd_tools names `varlist', lags(`lags')
    local eqs "`r(eqs)'"
    local xn "`r(xn)'"
    local nx : word count `xn'
    if ("`shocknames'" == "") local shocknames `eqs'
    foreach e of local eqs {
        foreach x of local xn {
            local cn `cn' `x'
            local ceq `ceq' `e'
        }
    }
    mata: st_matrix("`b'", st_matrix("`M'")[., 1]')
    matrix colnames `b' = `cn'
    matrix coleq `b' = `ceq'
    matrix colnames `V' = `cn'
    matrix coleq `V' = `ceq'
    matrix rownames `V' = `cn'
    matrix roweq `V' = `ceq'
    local idt : word `idc' of "short run" "long run, recursive" "mixed short and long run"
    _xtpsvarcsd_tools head, title("Bayesian hierarchical panel VAR with factors") cite("Gilhooly, Weale and Wieladek (2012)") ///
        left("Units=`n_g'" "Average periods=`T'" "Lags=`lags'" "Identification=`idt'") ///
        right("Factors by equation=`factors'" "Draws kept=`kept'" "Burn-in=`burn'" "Credible level=`level'%")
    if ("`table'" == "") {
        mata: st_matrix("`B'", colshape(st_matrix("`M'")[., 1], `nx')); st_matrix("`S'", colshape(st_matrix("`M'")[., 2], `nx'))
        mata: st_matrix("`P'", colshape(J(`K' * `nx', 1, .) , `nx'))
        di
        di as txt "{bf:Common coefficients: posterior mean, posterior standard deviation below}"
        mata: _xpsv_eqtab("`B'", "`S'", "`P'", "`eqs'", "`xn'", "Regressor", 4)
        di as txt "Heterogeneity lambda: mean " as res %7.4f `LA'[1, 1] as txt ", median " as res %7.4f `LA'[1, 3] as txt ", `level'% band [" as res %6.4f `LA'[1, 4] as txt ", " as res %6.4f `LA'[1, 5] as txt "]"
        di as txt "Chain of lambda: 10th autocorrelation " as res %6.3f `dg1' as txt ", Geweke z " as res %6.2f `dg2'
    }
    if ("`units'" != "") {
        di
        di as txt "{bf:Posterior means by unit}"
        matlist `BU', names(columns) format(%8.4f)
    }
    if (`hascd') {
        tempname C2
        matrix `C2' = `C'[1..., 1..8]
        _xtpsvarcsd_tools cdtab `C2', eqs(`eqs') head1("without the factors") head2("with the factors")
        matrix colnames `C' = cd p rho absrho cd_f p_f rho_f absrho_f lmadj plm lmadj_f plm_f
        matrix rownames `C' = `eqs'
    }
    if (`hd') {
        di
        di as txt "{bf:Historical decomposition: share of the squared contributions, percent}"
        tempname H2
        matrix `H2' = 100 * `HS'
        mata: _xpsv_sqtab("`H2'", "`eqs'", "factors `shocknames'", "Variable", "%6.1f")
        matrix rownames `HS' = `eqs'
        matrix colnames `HS' = factors `shocknames'
        tempname HM
        mata: st_local("hr", strofreal(_xpsb_nrow()))
        if (`hr' <= 10000) mata: _xpsb_tomat("`HM'")
        else di as txt "The decomposition has `hr' rows and is not kept in e(); use hdsaving()."
        if (`"`hdsaving'"' != "") {
            preserve
            clear
            mata: _xpsb_todata("__h")
            rename __h1 `iv'
            rename __h2 `tv'
            rename __h3 equation
            rename __h4 data
            rename __h5 baseline
            rename __h6 factors
            local j 6
            foreach s of local shocknames {
                local ++j
                rename __h`j' c_`s'
            }
            local j 0
            foreach e of local eqs {
                local ++j
                label define _eq `j' "`e'", add
            }
            label values equation _eq
            save `hdsaving'
            restore
        }
    }
    mata: st_matrix("`IRF'", st_matrix("`IRF'")[., (1, 2, 3, 6, 7, 8, 4, 5)])
    matrix colnames `IRF' = shock response step est lo hi mean sd
    if ("`irftable'" != "") {
        _xtpsvarcsd_tools steps `step'
        di
        di as txt "{bf:Average response over units: posterior median and `level'% credible band}"
        mata: _xpsv_irftab("`IRF'", "`shocknames'", "`eqs'", strtoreal(tokens("`r(steps)'")), 4, 1)
    }
    matrix colnames `BU' = unit `cn'
    matrix coleq `BU' = _ `ceq'
    matrix colnames `SU' = unit `cn'
    matrix coleq `SU' = _ `ceq'
    matrix colnames `LA' = mean sd median lo hi
    matrix colnames `RT' = unit maxroot
    qui count if `touse'
    ereturn post `b' `V', esample(`touse') obs(`r(N)')
    ereturn matrix irf = `IRF'
    ereturn matrix irf_units = `RU'
    ereturn matrix lambda = `LA'
    ereturn matrix chain = `LD'
    ereturn matrix b_units = `BU'
    ereturn matrix sd_units = `SU'
    ereturn matrix Sigma_units = `SG'
    ereturn matrix roots = `RT'
    if (`q' > 0) {
        ereturn matrix factors = `F'
        ereturn matrix loadings = `LO'
        ereturn matrix factoreq = `FQ'
    }
    if (`hascd') ereturn matrix cd = `C'
    if (`hd') {
        ereturn matrix hdshare = `HS'
        if (`hr' <= 10000) ereturn matrix hd = `HM'
    }
    ereturn scalar N_g = `n_g'
    ereturn scalar T = `T'
    ereturn scalar lags = `lags'
    ereturn scalar step = `step'
    ereturn scalar level = `level'
    ereturn scalar k_factors = `q'
    ereturn scalar draws = `kept'
    ereturn local ident "`ident'"
    ereturn local shocknames "`shocknames'"
    ereturn local respnames "`eqs'"
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local vcetype "Posterior"
    ereturn local title "Bayesian hierarchical panel VAR (Gilhooly, Weale and Wieladek 2012)"
    ereturn local subcmd "hbayes"
    ereturn local cmd "xtpsvarcsd"
end
