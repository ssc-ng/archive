*! xtpqvar 1.3.0  20dec2026
*! Panel quantile vector autoregression: estimation (MG, MdG, CCE, one- and
*! two-way FE, interactive effects; QR, Bayesian or non-crossing fits),
*! quantile impulse responses (iterated or local projections), variance
*! decompositions, forecasts and stress tests, Granger and other tests,
*! heterogeneity analysis
*! Author : Dr Merwan Roudane (merwanroudane920@gmail.com)
*! GitHub : https://github.com/merwanroudane
*
*  Implements
*    Chavleishvili, S. and Manganelli, S. (2024) JAE 39(1) 66-85, doi:10.1002/jae.3009
*    Schueler, Y.S. (2020) Bundesbank DP 14/2020 (co-exceedance identification)
*    Beutel, Emter, Metiu, Prieto and Schueler (2025) JIMF 156, 103342,
*      doi:10.1016/j.jimonfin.2025.103342 (multi-country QVAR, group QIRFs)
*    Montes-Rojas, G. (2019) JTSA 40, 739-752, doi:10.1111/jtsa.12452
*    White, Kim and Manganelli (2015) JoE 187, 169-188, doi:10.1016/j.jeconom.2015.02.004
*    Pesaran and Smith (1995) JoE 68, 79-113, doi:10.1016/0304-4076(94)01644-F
*    Degasperi, Hong and Ricco (2020) CEPR DP 14533 (median group)
*    Koenker (2004) JMVA 91, 74-89, doi:10.1016/j.jmva.2004.05.006 (FE-QR)
*    Kato, Galvao and Montes-Rojas (2012) JoE 170, 76-91, doi:10.1016/j.jeconom.2012.02.007
*    Dhaene and Jochmans (2015) REStud 82, 991-1030, doi:10.1093/restud/rdv007
*    Harding, Lamarche and Pesaran (2020) JAE 35, 294-314, doi:10.1002/jae.2753 (QCCE)
*    Pesaran (2006) Econometrica 74, 967-1012; Chudik and Pesaran (2015) JoE 188, 393-420
*    Chiang, Galvao, Wei and Wu (2026) arXiv:2611.35144 (two-way FE-QR)
*    Chiang, Galvao and Wei (2026) arXiv:2602.19201 (common-shock inference)
*    Chavleishvili, Engle, Fahr, Kremer, Lund-Thomsen, Manganelli and Schwaab (2026)
*      JoE 256, 106230, doi:10.1016/j.jeconom.2026.106230 (Bayesian structural QVAR)
*    Kozumi and Kobayashi (2011) JSCS 81, 1565-1578, doi:10.1080/00949655.2010.496117
*    Ando, Hoshino and Tsay (2026) arXiv:2601.04663 (QVAR without crossing)
*    Koenker and Ng (2005) AMAS 21, 225-236, doi:10.1007/s10255-005-0231-1
*    Chen, Shin and Zheng (2023) Reading DP 2023-06 (dynamic QR with interactive effects)
*    Bai (2009) Econometrica 77, 1229-1279; Bai and Ng (2002) Econometrica 70, 191-221
*    Jorda (2005) AER 95, 161-182, doi:10.1257/0002828053828518 (local projections)
*    Koenker and Machado (1999) JASA 94, 1296-1310, doi:10.1080/01621459.1999.10473882
*    Chuang, Kuan and Lin (2009) JBF 33, 1351-1360, doi:10.1016/j.jbankfin.2009.02.013
*    Galvao, Parker and Xiao (2024) JBES 42, 628-639, doi:10.1080/07350015.2023.2210189
*    Lutkepohl (2005) New Introduction to Multiple Time Series Analysis, Springer
*
*  Step -> equation map (full map in: help xtpqvar methods)
*    E1 quantile regression by Frisch-Newton interior point ....... rq_fnm/lp_fnm (C-M code)
*    E2 reduced-form QVAR, one equation per variable ............. Beutel eq.(1); Schueler eq.(1)
*    E3 recursive (structural) QVAR, A0 strictly lower triangular  C-M (2024) eq.(4)-(6)
*    E4 unit-by-unit fits, mean group / median group ............. Pesaran-Smith (1995); Degasperi et al. (2020)
*    E5 pooled fixed-effects QR (no penalty), split-panel jackknife Koenker (2004); Dhaene-Jochmans (2015)
*    V1 joint covariance across equations and quantiles .......... WKM (2015) Thm; C-M QVAR_Cov.m, Q.m
*    E6 quantile CCE: CSA of all variables, lags 0..pT ............ HLP (2020) eq.(15)
*    E7 two-way FE-QR, split-panel jackknife 3b - bT - bN ........... CGWW (2026) eq.(19)
*    V2 common-shock covariance (period means of the scores) ...... Chiang-Galvao-Wei (2026); xtpqcs
*    V3 MG variance  sum (b_i-bbar)(b_i-bbar)'/(N(N-1)) ........... Pesaran-Smith (1995)
*    F1 quantile forecast path, scenarios, delta band, density ... C-M (2024) QuantileForecast.m
*    I1 QIRF = Phi(theta)^h * impact ................................. Beutel eq.(5)-(8)
*    I2 co-exceedance Omega, Cholesky ................................ Schueler eq.(3)-(4); Beutel eq.(9)-(11)
*    I3 random-coefficient Var(nu), short/long-run Cholesky ........ C-M JAE code C_matrix.m
*    I4 OLS-VAR Cholesky shock, QVAR propagation .................... Montes-Rojas (2019) Sec.4
*    I5 delta-method bands, numerical derivatives (step 1e-3) ....... C-M JAE code
*    B1 Bayesian QR, Gibbs sampler, Minnesota-type prior ........... Kozumi-Kobayashi (2011); BSQVAR code
*    S1 non-crossing I-spline QVAR, constrained Frisch-Newton ....... AHT (2026) eqs.(3)-(6); Koenker-Ng (2005)
*    S2 sieve sandwich covariance ................................. AHT (2026) Thm 4.3
*    X1 interactive effects: IPC factors, QR with unit loadings ..... CSZ (2023) Sec.2; Bai (2009); Bai-Ng (2002)
*    X2 IFE covariance and split-panel jackknife .................... CSZ (2023) eqs.(15)-(16)
*    L1 local-projection QIRF (point estimates) ..................... Montes-Rojas (2019) eqs.(7)-(8)
*    D1 pseudo FEVD from the unnormalised Cholesky responses ........ Schueler (2020); Lutkepohl (2005) 2.3.3
*    G1 quantile Granger non-causality Wald ......................... Koenker-Machado (1999); Chuang-Kuan-Lin (2009)
*    R1 random-weighted bootstrap of FE-QR .......................... Galvao-Parker-Xiao (2024) Sec.3.2, eqs.(8),(10)

program define xtpqvar, eclass
    version 15.1
    if replay() {
        if ("`e(cmd)'" != "xtpqvar") error 301
        _xtpqvar_display `0'
        exit
    }
    gettoken sub rest : 0, parse(" ,")
    local sub = lower("`sub'")
    if ("`sub'" == "estimate" | "`sub'" == "est") {
        _xtpqvar_estimate `rest'
    }
    else if ("`sub'" == "irf") {
        _xtpqvar_irf `rest'
    }
    else if ("`sub'" == "forecast" | "`sub'" == "fcast" | "`sub'" == "stress") {
        _xtpqvar_forecast `rest'
    }
    else if ("`sub'" == "test") {
        _xtpqvar_test `rest'
    }
    else if ("`sub'" == "fevd" | "`sub'" == "pfevd") {
        _xtpqvar_fevd `rest'
    }
    else if ("`sub'" == "lagselect" | "`sub'" == "lags") {
        _xtpqvar_lagselect `rest'
    }
    else if ("`sub'" == "heterog" | "`sub'" == "heterogeneity") {
        _xtpqvar_heterog `rest'
    }
    else if ("`sub'" == "plot" | "`sub'" == "graph") {
        xtpqvarplot `rest'
    }
    else if ("`sub'" == "table") {
        _xtpqvar_display `rest'
    }
    else {
        * no subcommand: treat the whole line as  xtpqvar estimate
        _xtpqvar_estimate `0'
    }
end

* =====================================================================
* ESTIMATE
* =====================================================================
program define _xtpqvar_estimate, eclass sortpreserve
    syntax varlist(min=2 numeric ts) [if] [in] [,                ///
        Lags(integer 1) Quantiles(numlist >0 <1 sort)            ///
        ESTimator(string) EXog(varlist numeric ts) FORM(string)   ///
        MINTime(integer 0) BIASCorr(string) REPS(integer 200)     ///
        SEED(string) VCE(string) CRLags(integer -1) Level(cilevel) noTABle ///
        METHod(string) DRaws(integer 5000) BURN(integer 2500) THIN(integer 1) ///
        OWNlag(real 0) PRIor(numlist min=4 max=4) LOOSE                   ///
        KNots(integer 2) SQGrid(integer 30) FACtors(integer -1) RMAX(integer 8) ]

    capture qui xtset
    if (_rc) {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "both a panel variable and a time variable must be {bf:xtset}"
        exit 459
    }
    if (`lags' < 1) {
        di as err "lags() must be a positive integer"
        exit 198
    }
    if ("`quantiles'" == "") local quantiles "0.1 0.5 0.9"
    local estimator = lower(strtrim("`estimator'"))
    if ("`estimator'" == "") local estimator "mg"
    if !inlist("`estimator'", "mg", "mdg", "cce", "fe", "twfe", "ife") {
        di as err "estimator() must be {bf:mg}, {bf:mdg}, {bf:cce}, {bf:fe}, {bf:twfe} or {bf:ife}"
        exit 198
    }
    local method = lower(strtrim("`method'"))
    if ("`method'" == "" | "`method'" == "frequentist") local method "qr"
    if !inlist("`method'", "qr", "bayes", "sqvar") {
        di as err "method() must be {bf:qr}, {bf:bayes} or {bf:sqvar}"
        exit 198
    }
    if ("`method'" != "qr" & !inlist("`estimator'", "mg", "mdg", "cce")) {
        di as err "method(`method') fits unit by unit: use it with estimator(mg), (mdg) or (cce)"
        exit 198
    }
    local mset ""
    if ("`method'" == "bayes") {
        if (`draws' < 10 | `burn' < 0 | `burn' >= `draws' | `thin' < 1) {
            di as err "draws(), burn() and thin() need draws > burn >= 0 and thin >= 1"
            exit 198
        }
        if ("`prior'" == "") local prior "0.2 0.5 100000 1"
        local mset "`draws' `burn' `thin' `ownlag' `prior' `=("`loose'" != "")'"
    }
    if ("`method'" == "sqvar") {
        if (`knots' < 0 | `sqgrid' < 5) {
            di as err "knots() must be >= 0 and sqgrid() >= 5"
            exit 198
        }
        local mset "`knots' `sqgrid'"
    }
    local vce = lower(strtrim("`vce'"))
    if ("`vce'" == "robust" | "`vce'" == "kernel") local vce ""
    if (inlist("`vce'", "bootstrap", "boot", "bs")) local vce "boot"
    if ("`vce'" != "" & "`vce'" != "cs" & "`vce'" != "boot") {
        di as err "vce() must be {bf:cs} (common-shock robust), {bf:boot} (bootstrap over units) or omitted"
        exit 198
    }
    if ("`vce'" == "cs" & "`estimator'" != "fe") {
        di as err "vce(cs) is available with estimator(fe) only"
        exit 198
    }
    if ("`vce'" == "boot" & "`estimator'" != "fe") {
        di as err "vce(boot) is the random-weighted bootstrap of Galvao, Parker and Xiao (2024) for one-way FE-QR: use it with estimator(fe)"
        exit 198
    }
    if ("`vce'" == "boot" & `reps' < 2) {
        di as err "reps() must be at least 2"
        exit 198
    }
    local form = lower(strtrim("`form'"))
    if ("`form'" == "") local form "reduced"
    if !inlist("`form'", "reduced", "recursive") {
        di as err "form() must be {bf:reduced} or {bf:recursive}"
        exit 198
    }
    local rec = ("`form'" == "recursive")
    local biascorr = lower(strtrim("`biascorr'"))
    if ("`biascorr'" == "none") local biascorr ""
    if ("`biascorr'" != "" & "`biascorr'" != "spj") {
        di as err "biascorr() must be {bf:spj} or {bf:none}"
        exit 198
    }
    if ("`vce'" == "boot" & "`biascorr'" != "") {
        di as err "vce(boot) cannot be combined with biascorr(spj): Galvao, Parker and Xiao (2024) bootstrap the FE-QR estimator itself"
        exit 198
    }
    if ("`biascorr'" != "" & !inlist("`estimator'", "fe", "twfe", "ife")) {
        di as err "biascorr(spj) is available with estimator(fe), (twfe) or (ife) only"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'

    marksample touse
    markout `touse' `ivar' `tvar'
    tempvar tin
    qui gen byte `tin' = `touse'

    local K : word count `varlist'
    tsrevar `varlist'
    local yv "`r(varlist)'"
    local lagv ""
    forvalues l = 1/`lags' {
        foreach v of local varlist {
            tsrevar L`l'.`v'
            local lagv "`lagv' `r(varlist)'"
        }
    }
    local m 0
    local wv ""
    if ("`exog'" != "") {
        local m : word count `exog'
        tsrevar `exog'
        local wv "`r(varlist)'"
    }
    markout `touse' `yv' `lagv' `wv'

    * CCE: cross-section averages of all variables, lags 0..crlags
    *      (Pesaran 2006; Chudik and Pesaran 2015; Harding, Lamarche and Pesaran 2020)
    local ncsa 0
    tempname csamat
    if ("`estimator'" == "cce") {
        tempvar anyu Ti0 tag0
        qui bysort `ivar': egen byte `anyu' = max(`touse')
        if (`crlags' < 0) {
            qui bysort `ivar': egen long `Ti0' = total(`touse')
            qui bysort `ivar': gen byte `tag0' = (_n == 1) & `anyu'
            qui summarize `Ti0' if `tag0', meanonly
            local crlags = floor(r(mean)^(1/3))
        }
        local srcv "`yv' `wv'"
        local nc : word count `srcv'
        local csav ""
        local c 0
        foreach v of local srcv {
            local c = `c' + 1
            tempvar cs`c'
            qui bysort `tvar': egen double `cs`c'' = mean(`v') if `anyu' & `tin'
            local csav "`csav' `cs`c''"
        }
        sort `ivar' `tvar'
        local csalist ""
        forvalues c = 1/`nc' {
            forvalues l = 0/`crlags' {
                if (`l' == 0) {
                    local csalist "`csalist' `cs`c''"
                }
                else {
                    tsrevar L`l'.`cs`c''
                    local csalist "`csalist' `r(varlist)'"
                }
            }
        }
        local ncsa : word count `csalist'
        markout `touse' `csalist'
        mata: st_matrix("`csamat'", uniqrows(select(st_data(., tokens("`tvar' `csav'")), st_data(., "`anyu'") :& rowmissing(st_data(., tokens("`tvar' `csav'"))) :== 0)))
        local wv "`wv' `csalist'"
    }

    * minimum time-series length per unit
    local kmax = 1 + `K'*`lags' + `m' + `ncsa' + `rec'*(`K'-1)
    if (`mintime' <= 0) local mintime = max(10, 3*`kmax')
    tempvar Ti
    qui bysort `ivar': egen long `Ti' = total(`touse')
    qui count if `touse' & `Ti' < `mintime'
    local ndropobs = r(N)
    qui replace `touse' = 0 if `Ti' < `mintime'
    qui count if `touse'
    if (r(N) == 0) {
        di as err "no unit has at least `mintime' usable observations"
        exit 2001
    }
    sort `ivar' `tvar'

    * names for e(b)
    local cnames ""
    local eqnames ""
    local taulab ""
    foreach q of local quantiles {
        local ql = string(round(100*`q', 0.1))
        local ql = subinstr("`ql'", ".", "_", .)
        local taulab "`taulab' q`ql'"
    }
    local k 0
    foreach v of local varlist {
        local k = `k' + 1
        local vn = subinstr("`v'", ".", "_", .)
        local rn ""
        if (!inlist("`estimator'", "fe", "twfe", "ife")) local rn "_cons"
        forvalues l = 1/`lags' {
            foreach u of local varlist {
                local un = subinstr("`u'", ".", "_", .)
                local rn "`rn' L`l'_`un'"
            }
        }
        foreach w of local exog {
            local wn = subinstr("`w'", ".", "_", .)
            local rn "`rn' `wn'"
        }
        if (`rec' & `k' > 1) {
            local j 0
            foreach u of local varlist {
                local j = `j' + 1
                if (`j' < `k') {
                    local un = subinstr("`u'", ".", "_", .)
                    local rn "`rn' c_`un'"
                }
            }
        }
        foreach ql of local taulab {
            foreach r of local rn {
                local cnames "`cnames' `r'"
                local eqnames "`eqnames' `vn'_`ql'"
            }
        }
    }

    * interactive effects: number of factors per equation (fixed or Bai-Ng 2002 IC)
    local facs ""
    if ("`estimator'" == "ife") {
        tempname facm
        capture noisily mata: _xpq_ifesel("`yv'", "`lagv'", "`wv'", "`ivar'", "`touse'", `rec', ///
            `rmax', `factors', "`facm'")
        if (_rc) exit _rc
        forvalues k = 1/`K' {
            local facs "`facs' `=`facm'[1,`k']'"
        }
    }
    mata: _xpq_setmeth("`method'", "`mset'")
    mata: _xpq_setfac("`facs'")

    tempname b V Bu Uid Tvec alpha
    mata: _xpq_estimate("`yv'", "`lagv'", "`wv'", "`ivar'", "`tvar'", "`touse'", ///
        "`quantiles'", `lags', `rec', "`estimator'", "`biascorr'", `reps', ///
        "`vce'", `ncsa', "`b'", "`V'", "`Bu'", "`Uid'", "`Tvec'", "`alpha'")

    local Nu = rowsof(`Uid')
    matrix colnames `b' = `cnames'
    matrix coleq `b' = `eqnames'
    matrix rownames `V' = `cnames'
    matrix roweq `V' = `eqnames'
    matrix colnames `V' = `cnames'
    matrix coleq `V' = `eqnames'
    qui count if `touse'
    local nobs = r(N)
    ereturn post `b' `V', esample(`touse') obs(`nobs')
    ereturn local cmd "xtpqvar"
    ereturn local cmdline `"xtpqvar estimate `0'"'
    ereturn local title "Panel quantile VAR"
    ereturn local depvars "`varlist'"
    ereturn local exog "`exog'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local estimator "`estimator'"
    ereturn local form "`form'"
    ereturn local quantiles "`quantiles'"
    ereturn local biascorr "`biascorr'"
    ereturn local vce "`vce'"
    ereturn local method "`method'"
    ereturn local mset "`mset'"
    ereturn local factors "`=strtrim("`facs'")'"
    if ("`estimator'" == "ife") ereturn scalar rmax = `rmax'
    ereturn scalar ncsa = `ncsa'
    if ("`estimator'" == "cce") {
        ereturn scalar crlags = `crlags'
        ereturn matrix csa = `csamat'
    }
    ereturn scalar K = `K'
    ereturn scalar lags = `lags'
    ereturn scalar nexog = `m'
    ereturn scalar N_g = `Nu'
    ereturn scalar mintime = `mintime'
    ereturn scalar ndropobs = `ndropobs'
    ereturn scalar nq = `: word count `quantiles''
    ereturn scalar reps = `reps'
    ereturn scalar level = `level'
    matrix colnames `Bu' = `cnames'
    matrix coleq `Bu' = `eqnames'
    ereturn matrix b_unit = `Bu'
    ereturn matrix units = `Uid'
    ereturn matrix T_unit = `Tvec'
    if (inlist("`estimator'", "fe", "twfe", "ife")) ereturn matrix alpha = `alpha'
    mata: st_local("tmin", strofreal(min(st_matrix("e(T_unit)"))))
    mata: st_local("tmax", strofreal(max(st_matrix("e(T_unit)"))))
    mata: st_local("tbar", strofreal(mean(st_matrix("e(T_unit)"))))
    ereturn scalar Tmin = `tmin'
    ereturn scalar Tmax = `tmax'
    ereturn scalar Tbar = `tbar'
    if ("`table'" == "") _xtpqvar_display, level(`level')
end

* =====================================================================
* DISPLAY: one block per equation, quantiles side by side
* =====================================================================
program define _xtpqvar_display
    syntax [, Level(cilevel) EQuation(string) ]
    if ("`e(cmd)'" != "xtpqvar") error 301
    local est "`e(estimator)'"
    local estlab "Mean group (Pesaran-Smith)"
    if ("`est'" == "mdg") local estlab "Median group (bootstrap s.e.)"
    if ("`est'" == "cce") local estlab "CCE mean group (HLP 2020)"
    if ("`est'" == "fe") {
        local estlab "Pooled FE-QR (Koenker 2004)"
        if ("`e(biascorr)'" == "spj") local estlab "Pooled FE-QR, split-panel jackknife"
    }
    if ("`est'" == "ife") {
        local estlab "Interactive effects QR (CSZ 2023)"
        if ("`e(biascorr)'" == "spj") local estlab "IFE-QR, split-panel jackknife"
    }
    if (e(N_g) == 1 & inlist("`est'", "mg", "mdg")) local estlab "Single unit (time-series QVAR)"
    local mlab "quantile regression (Frisch-Newton)"
    if ("`e(method)'" == "bayes") local mlab "Bayesian QR, Gibbs sampler (BSQVAR)"
    if ("`e(method)'" == "sqvar") local mlab "non-crossing SQVAR (Ando-Hoshino-Tsay 2026)"
    if ("`est'" == "twfe") {
        local estlab "Two-way FE-QR (CGWW 2026)"
        if ("`e(biascorr)'" == "spj") local estlab "Two-way FE-QR, split-panel jackknife"
    }
    local formlab "reduced form"
    if ("`e(form)'" == "recursive") local formlab "recursive (structural) form"
    di
    di as text "Panel quantile VAR" _col(49) "Number of obs   = " as result %9.0f e(N)
    di as text "Estimator: " as result "`estlab'" _col(49) as text "Number of units = " as result %9.0f e(N_g)
    di as text "Form     : " as result "`formlab'" _col(49) as text "Lags            = " as result %9.0f e(lags)
    di as text "Method   : " as result "`mlab'"
    di as text "Units' T : min " as result e(Tmin) as text ", mean " as result %5.1f e(Tbar) ///
        as text ", max " as result e(Tmax)
    if (e(ndropobs) > 0) {
        di as text "(" e(ndropobs) " observations of units with T < " e(mintime) " excluded)"
    }
    if ("`est'" == "cce") {
        di as text "Cross-section averages of all variables, lags 0-" e(crlags) ///
            " (" e(ncsa) " terms per equation, not shown)"
    }
    if ("`est'" == "ife") {
        di as text "Common factors per equation (order of variables): " as result "`e(factors)'" ///
            as text "  (iterative PCA; unit loadings not shown)"
    }
    if ("`e(method)'" == "bayes") {
        local ms "`e(mset)'"
        local d1 : word 1 of `ms'
        local d2 : word 2 of `ms'
        local d3 : word 3 of `ms'
        di as text "Gibbs sampler: " as result "`d1'" as text " draws, burn-in " as result "`d2'" ///
            as text ", thinning " as result "`d3'" as text "; estimates are posterior means"
    }
    if ("`e(method)'" == "sqvar") {
        local ms "`e(mset)'"
        local d1 : word 1 of `ms'
        local d2 : word 2 of `ms'
        di as text "Monotone I-spline coefficients: " as result "`d1'" as text " interior knots (H = " ///
            as result "`=`d1'+4'" as text "), " as result "`d2'" as text " quantile levels in the composite loss"
    }

    local qs "`e(quantiles)'"
    local nq : word count `qs'
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local eqs : coleq `b'
    local P = colsof(`b')
    local zc = invnormal(1 - (1 - `level'/100)/2)
    local w = 13
    local first = 20

    local k 0
    foreach v in `e(depvars)' {
        local k = `k' + 1
        local vn = subinstr("`v'", ".", "_", .)
        if ("`equation'" != "" & "`equation'" != "`v'") continue
        di
        di as text "Equation: " as result "`v'"
        di as text "{hline `first'}{c TT}{hline `=`w'*`nq''}"
        di as text %`=`first'-1's "" " {c |}" _continue
        foreach q of local qs {
            local qf : di %4.2f `q'
            di as text %`w's "tau = `qf'" _continue
        }
        di
        di as text "{hline `first'}{c +}{hline `=`w'*`nq''}"
        * the regressor list of this equation (from the first quantile block)
        local ql1 : word 1 of `qs'
        local ql1 = string(round(100*`ql1', 0.1))
        local ql1 = subinstr("`ql1'", ".", "_", .)
        local rlist ""
        forvalues j = 1/`P' {
            local ej : word `j' of `eqs'
            if ("`ej'" == "`vn'_q`ql1'") {
                local nj : word `j' of `names'
                local rlist "`rlist' `nj'"
            }
        }
        foreach r of local rlist {
            local rlab = abbrev("`r'", `first'-2)
            di as text %`=`first'-1's "`rlab'" " {c |}" _continue
            local selist ""
            foreach q of local qs {
                local ql = string(round(100*`q', 0.1))
                local ql = subinstr("`ql'", ".", "_", .)
                local ix = colnumb(`b', "`vn'_q`ql':`r'")
                local cf = `b'[1, `ix']
                local se = sqrt(`V'[`ix', `ix'])
                local st ""
                if (`se' > 0 & `se' < .) {
                    local pv = 2*normal(-abs(`cf'/`se'))
                    if (`pv' < 0.10) local st "*"
                    if (`pv' < 0.05) local st "**"
                    if (`pv' < 0.01) local st "***"
                }
                local cfs : di %9.4f `cf'
                di as result %`=`w'-3's "`cfs'" as text %-3s "`st'" _continue
                local selist "`selist' `se'"
            }
            di
            di as text %`=`first'-1's "" " {c |}" _continue
            foreach se of local selist {
                local ses : di %8.4f `se'
                di as text %`=`w'-3's "(`=strtrim("`ses'")')" "   " _continue
            }
            di
        }
        di as text "{hline `first'}{c BT}{hline `=`w'*`nq''}"
    }
    local vlab "MG variance sum(b_i-bbar)(b_i-bbar)'/(N(N-1))"
    if (e(N_g) == 1) local vlab "joint WKM sandwich across equations and quantiles"
    if ("`est'" == "mdg") local vlab "bootstrap over units, `e(reps)' replications"
    if ("`est'" == "cce") local vlab "MG variance of the unit CCE-QR slopes (N(N-1) divisor)"
    if (inlist("`est'", "fe", "twfe")) local vlab "Powell-kernel sandwich (Kato, Galvao & Montes-Rojas 2012)"
    if ("`est'" == "ife") local vlab "Chen, Shin & Zheng (2023) eq.(15) sandwich"
    if (e(N_g) == 1 & "`e(method)'" == "bayes") local vlab "posterior standard deviations"
    if (e(N_g) == 1 & "`e(method)'" == "sqvar") local vlab "sieve sandwich (Ando, Hoshino & Tsay 2026, Thm 4.3)"
    if ("`e(vce)'" == "cs") local vlab "common-shock robust (Chiang, Galvao & Wei 2026)"
    if ("`e(vce)'" == "boot") local vlab "random-weighted bootstrap, `e(reps)' draws (Galvao, Parker and Xiao 2024)"
    di as text "Standard errors in parentheses: `vlab'."
    di as text "*** p<0.01, ** p<0.05, * p<0.1.  L#_x = lag # of x;  c_x = contemporaneous x."
end

* =====================================================================
* IRF
* =====================================================================
program define _xtpqvar_irf, eclass
    syntax , IMPulse(string) [ THeta(numlist >0 <1) Quantile(real 0.5)  ///
        HORizon(integer 16) IDent(string) SHOCKsize(string)            ///
        CMgrid(numlist >0 <1 sort) AGGregate(string) Level(cilevel)     ///
        REPS(integer 500) SEED(string) UNITBands noBands noTABle         ///
        DENSity(string) STEP(real 0.001) LP ]

    if ("`e(cmd)'" != "xtpqvar") {
        di as err "run {bf:xtpqvar estimate} first"
        exit 301
    }
    local vars "`e(depvars)'"
    local K = e(K)
    local p = e(lags)
    local est "`e(estimator)'"
    mata: _xpq_setmeth("`e(method)'", "`e(mset)'")
    mata: _xpq_setfac("`e(factors)'")
    mata: _xpq_setlp(`=("`lp'" != "")')
    if ("`lp'" != "") {
        // Montes-Rojas (2019, eqs. 7-8) defines local projections for one
        // system and gives no inference for them
        if (inlist("`e(estimator)'", "fe", "twfe", "ife")) {
            di as err "lp is available for one unit and for the unit-by-unit estimators mg, mdg and cce"
            exit 198
        }
        if ("`unitbands'" != "") {
            di as err "unitbands cannot be combined with lp: Montes-Rojas (2019) gives no inference for local projections"
            exit 198
        }
        if (e(N_g) == 1 & "`bands'" == "") {
            local bands "nobands"
            di as text "(no bands: Montes-Rojas 2019 gives no inference for local projections)"
        }
    }
    local j = 0
    local i = 0
    foreach v of local vars {
        local i = `i' + 1
        if ("`v'" == "`impulse'") local j = `i'
    }
    if (`j' == 0) {
        di as err "impulse() must be one of: `vars'"
        exit 198
    }
    if ("`theta'" == "") {
        local theta ""
        forvalues i = 1/`K' {
            local theta "`theta' `quantile'"
        }
    }
    if (`: word count `theta'' != `K') {
        di as err "theta() needs one quantile per variable (`K' values, in the order: `vars')"
        exit 198
    }
    local ident = lower(strtrim("`ident'"))
    if ("`ident'" == "") local ident "coexceed"
    if !inlist("`ident'", "coexceed", "cm", "cmlr", "ols", "recursive") {
        di as err "ident() must be {bf:coexceed}, {bf:cm}, {bf:cmlr}, {bf:ols} or {bf:recursive}"
        exit 198
    }
    local shocksize = lower(strtrim("`shocksize'"))
    if ("`shocksize'" == "") local shocksize "sd"
    local ssval = .
    if ("`shocksize'" == "sd") local ssmode 1
    else if ("`shocksize'" == "unit") local ssmode 0
    else {
        capture confirm number `shocksize'
        if (_rc) {
            di as err "shocksize() must be {bf:sd}, {bf:unit} or a number"
            exit 198
        }
        local ssmode 2
        local ssval = `shocksize'
    }
    if ("`cmgrid'" == "") local cmgrid "0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95"
    local aggregate = lower(strtrim("`aggregate'"))
    if ("`aggregate'" == "") {
        local aggregate "mean"
        if ("`est'" == "mdg") local aggregate "median"
    }
    if !inlist("`aggregate'", "mean", "median") {
        di as err "aggregate() must be {bf:mean} or {bf:median}"
        exit 198
    }
    local density = lower(strtrim("`density'"))
    if ("`density'" == "") local density "powell"
    if !inlist("`density'", "powell", "kernel") {
        di as err "density() must be {bf:powell} or {bf:kernel}"
        exit 198
    }
    if (`horizon' < 1) {
        di as err "horizon() must be positive"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'
    local dobands = ("`bands'" == "")
    local dounit = ("`unitbands'" != "" | (e(N_g) == 1 & `dobands') | (inlist("`est'", "fe", "twfe", "ife") & `dobands'))

    tempvar touse
    qui gen byte `touse' = e(sample)
    local ivar "`e(ivar)'"
    local tvar "`e(tvar)'"
    tsrevar `vars'
    local yv "`r(varlist)'"
    local lagv ""
    forvalues l = 1/`p' {
        foreach v of local vars {
            tsrevar L`l'.`v'
            local lagv "`lagv' `r(varlist)'"
        }
    }
    local wv ""
    if ("`e(exog)'" != "") {
        tsrevar `e(exog)'
        local wv "`r(varlist)'"
    }
    if ("`e(estimator)'" == "cce") {
        _xtpqvar_csamake
        local nc = r(nc)
        sort `ivar' `tvar'
        forvalues c = 1/`nc' {
            forvalues l = 0/`=e(crlags)' {
                if (`l' == 0) {
                    local wv "`wv' __xpqcsa`c'"
                }
                else {
                    tsrevar L`l'.__xpqcsa`c'
                    local wv "`wv' `r(varlist)'"
                }
            }
        }
    }
    sort `ivar' `tvar'

    tempname G GL GH DL DH UR US
    capture noisily mata: _xpq_irf("`yv'", "`lagv'", "`wv'", "`ivar'", "`tvar'", "`touse'", ///
        `p', "`est'", "`e(biascorr)'", "`e(vce)'", `j', "`theta'", `horizon', "`ident'", ///
        `ssmode', `ssval', "`cmgrid'", "`aggregate'", `level', `reps', `dounit', `dobands', ///
        "`density'", `step', "`G'", "`GL'", "`GH'", "`DL'", "`DH'", "`UR'", "`US'")
    local rc = _rc
    capture drop __xpqcsa*
    if (`rc') exit `rc'

    local hn ""
    forvalues h = 0/`horizon' {
        local hn "`hn' h`h'"
    }
    foreach M in G GL GH DL DH {
        matrix rownames ``M'' = `hn'
        matrix colnames ``M'' = `vars'
    }
    ereturn matrix irf = `G', copy
    ereturn matrix irf_lo = `GL', copy
    ereturn matrix irf_hi = `GH', copy
    ereturn matrix irf_dlo = `DL', copy
    ereturn matrix irf_dhi = `DH', copy
    ereturn matrix irf_unit = `UR', copy
    if (`dounit') ereturn matrix irf_unitse = `US', copy
    ereturn local irf_impulse "`impulse'"
    ereturn local irf_theta = strtrim("`theta'")
    ereturn local irf_ident "`ident'"
    ereturn local irf_shocksize "`shocksize'"
    ereturn local irf_aggregate "`aggregate'"
    ereturn local irf_density "`density'"
    ereturn scalar irf_H = `horizon'
    ereturn scalar irf_level = `level'
    ereturn scalar irf_bands = `dobands'
    ereturn scalar irf_unitbands = `dounit'
    ereturn scalar irf_lp = ("`lp'" != "")
    if ("`table'" == "") _xtpqvar_irftable
end

program define _xtpqvar_irftable
    local vars "`e(depvars)'"
    local K = e(K)
    local H = e(irf_H)
    local idl "co-exceedance Cholesky (Schueler 2020; Beutel et al. 2025)"
    if ("`e(irf_ident)'" == "cm") local idl "random-coefficient short run (Chavleishvili-Manganelli 2024)"
    if ("`e(irf_ident)'" == "cmlr") local idl "random-coefficient long run (Chavleishvili-Manganelli 2024)"
    if ("`e(irf_ident)'" == "ols") local idl "OLS-VAR Cholesky shock (Montes-Rojas 2019)"
    if ("`e(irf_ident)'" == "recursive") local idl "recursive structural QVAR shock"
    local agl "mean group"
    if ("`e(irf_aggregate)'" == "median") local agl "median group"
    if (e(N_g) == 1) local agl "single unit"
    if ("`e(estimator)'" == "fe") local agl "pooled fixed effects"
    if ("`e(estimator)'" == "twfe") local agl "two-way fixed effects"
    if ("`e(estimator)'" == "ife") local agl "interactive effects"
    if ("`e(estimator)'" == "cce") local agl "CCE mean group"
    if ("`e(estimator)'" == "cce" & "`e(irf_aggregate)'" == "median") local agl "CCE median group"
    di
    di as text "Quantile impulse responses to a shock in " as result "`e(irf_impulse)'"
    di as text "Identification : " as result "`idl'"
    if (e(irf_lp) == 1) di as text "Responses      : " as result "local projections" as text " (Montes-Rojas 2019, eqs. 7-8; Jorda 2005)"
    di as text "Quantile path  : " as result "`e(irf_theta)'" as text "  (order: `vars')"
    local nul ", `e(N_g)' units"
    if (e(N_g) == 1) local nul ""
    di as text "Shock size     : " as result "`e(irf_shocksize)'" as text "    Aggregation: " as result "`agl'" ///
        as text "`nul'"
    tempname G L U
    matrix `G' = e(irf)
    matrix `L' = e(irf_lo)
    matrix `U' = e(irf_hi)
    local w 26
    di as text "{hline 6}{c TT}{hline `=`w'*`K''}"
    di as text %5s "h" " {c |}" _continue
    foreach v of local vars {
        di as text %`w's "`=abbrev("`v'",20)'" _continue
    }
    di
    di as text "{hline 6}{c +}{hline `=`w'*`K''}"
    forvalues h = 0/`H' {
        di as text %5.0f `h' " {c |}" _continue
        forvalues k = 1/`K' {
            local g : di %8.4f `G'[`h'+1, `k']
            if (e(irf_bands)) {
                local lo : di %7.3f `L'[`h'+1, `k']
                local hi : di %7.3f `U'[`h'+1, `k']
                di as result %9s "`g'" as text %17s "[`=strtrim("`lo'")',`=strtrim("`hi'")']" _continue
            }
            else {
                di as result %`w's "`g'" _continue
            }
        }
        di
    }
    di as text "{hline 6}{c BT}{hline `=`w'*`K''}"
    if (e(irf_bands)) {
        local bl "`e(irf_level)'% band: mean-group s.e. = s.d. across units / sqrt(N)"
        if ("`e(irf_aggregate)'" == "median") local bl "`e(irf_level)'% band: bootstrap over units of the median group"
        if (e(N_g) == 1 | inlist("`e(estimator)'", "fe", "twfe", "ife")) local bl "`e(irf_level)'% band: delta method, numerical derivatives (Chavleishvili-Manganelli 2024)"
        if (e(N_g) == 1 & "`e(method)'" == "bayes") local bl "`e(irf_level)'% band: posterior percentiles of the QIRF over the kept draws"
        if ("`e(vce)'" == "boot") local bl "`bl' (analytic covariance; the bootstrap covers e(b) only)"
        di as text "`bl'"
        if e(irf_lp) != 1 & (inlist("`e(irf_ident)'", "coexceed", "ols") & (e(N_g) == 1 | inlist("`e(estimator)'", "fe", "twfe", "ife"))) {
            di as text "(the band holds the impact matrix fixed; see {help xtpqvar_methods:methods})"
        }
    }
end

* =====================================================================
* FORECAST and stress scenarios (Chavleishvili and Manganelli 2024)
* =====================================================================
program define _xtpqvar_forecast, eclass
    syntax [, HORizon(integer 8) THeta(numlist >0 <1) Quantile(real 0.5)          ///
        SCENario(string) UNIT(string) ORIGin(string) DENSity REPS(integer 1000)     ///
        FGRid(numlist >0 <1 sort) Level(cilevel) noBands STEP(real 0.001)          ///
        SEED(string) noTABle ]
    if ("`e(cmd)'" != "xtpqvar") {
        di as err "run {bf:xtpqvar estimate} first"
        exit 301
    }
    local est "`e(estimator)'"
    if (inlist("`est'", "cce", "twfe", "ife")) {
        di as err "forecasts need future common factors (cce, ife) or time effects (twfe); use mg, mdg or fe"
        exit 198
    }
    mata: _xpq_setmeth("`e(method)'", "`e(mset)'")
    if (`horizon' < 1) {
        di as err "horizon() must be positive"
        exit 198
    }
    local vars "`e(depvars)'"
    local K = e(K)
    local p = e(lags)
    local rec = ("`e(form)'" == "recursive")
    if ("`theta'" == "") {
        local theta ""
        forvalues i = 1/`K' {
            local theta "`theta' `quantile'"
        }
    }
    if (`: word count `theta'' != `K') {
        di as err "theta() needs one quantile per variable (`K' values, in the order: `vars')"
        exit 198
    }
    * the H x K quantile path: scenario rows first, then theta()
    tempname S SC
    matrix `S' = J(`horizon', `K', .)
    local ns 0
    if ("`scenario'" != "") {
        capture matrix `SC' = `scenario'
        if (_rc) {
            di as err "scenario() must name a Stata matrix with one row per horizon and `K' columns"
            exit 198
        }
        if (colsof(`SC') != `K') {
            di as err "scenario() matrix must have `K' columns (order: `vars')"
            exit 503
        }
        local ns = min(rowsof(`SC'), `horizon')
        forvalues h = 1/`ns' {
            forvalues k = 1/`K' {
                local v = `SC'[`h', `k']
                if (`v' <= 0 | `v' >= 1) {
                    di as err "scenario() quantiles must lie strictly between 0 and 1"
                    exit 198
                }
                matrix `S'[`h', `k'] = `v'
            }
        }
    }
    forvalues h = `=`ns'+1'/`horizon' {
        forvalues k = 1/`K' {
            local v : word `k' of `theta'
            matrix `S'[`h', `k'] = `v'
        }
    }
    if ("`fgrid'" == "") {
        local fgrid ""
        forvalues g = 1/39 {
            local fgrid "`fgrid' `=`g'/40'"
        }
    }
    tempname U
    matrix `U' = e(units)
    if ("`unit'" == "") local uval = `U'[1, 1]
    else {
        capture confirm number `unit'
        if (_rc) {
            di as err "unit() must be a value of the panel variable `e(ivar)'"
            exit 198
        }
        local uval = `unit'
    }
    local org = .
    if ("`origin'" != "") {
        capture confirm number `origin'
        if (_rc) {
            di as err "origin() must be a value of the time variable `e(tvar)'"
            exit 198
        }
        local org = `origin'
    }
    if ("`seed'" != "") set seed `seed'
    local dosim = ("`density'" != "")
    local dobands = ("`bands'" == "")

    tempvar touse
    qui gen byte `touse' = e(sample)
    local ivar "`e(ivar)'"
    local tvar "`e(tvar)'"
    tsrevar `vars'
    local yv "`r(varlist)'"
    local lagv ""
    forvalues l = 1/`p' {
        foreach v of local vars {
            tsrevar L`l'.`v'
            local lagv "`lagv' `r(varlist)'"
        }
    }
    local wv ""
    if ("`e(exog)'" != "") {
        tsrevar `e(exog)'
        local wv "`r(varlist)'"
    }
    sort `ivar' `tvar'
    tempname F FL FH P FA O
    mata: _xpq_forecast("`yv'", "`lagv'", "`wv'", "`ivar'", "`tvar'", "`touse'", `p', ///
        "`est'", "`e(biascorr)'", `rec', "`e(vce)'", "`S'", `uval', `org', `dosim', ///
        `reps', "`fgrid'", `level', `dobands', `step', "`F'", "`FL'", "`FH'", "`P'", ///
        "`FA'", "`O'")
    local hn ""
    forvalues h = 0/`horizon' {
        local hn "`hn' h`h'"
    }
    foreach M in F FL FH P {
        matrix rownames ``M'' = `hn'
    }
    foreach M in F FL FH {
        matrix colnames ``M'' = `vars'
    }
    local pn ""
    foreach v of local vars {
        foreach q in 5 10 25 50 75 90 95 {
            local pn "`pn' `v'_p`q'"
        }
    }
    matrix colnames `P' = `pn'
    local hs ""
    forvalues h = 1/`horizon' {
        local hs "`hs' h`h'"
    }
    matrix rownames `S' = `hs'
    matrix colnames `S' = `vars'
    ereturn matrix fc = `F', copy
    ereturn matrix fc_lo = `FL', copy
    ereturn matrix fc_hi = `FH', copy
    if (`dosim') ereturn matrix fc_pct = `P', copy
    ereturn matrix fc_unit = `FA', copy
    ereturn matrix fc_path = `S', copy
    ereturn scalar fc_H = `horizon'
    ereturn scalar fc_unitid = `uval'
    ereturn scalar fc_origin = scalar(`O')
    ereturn scalar fc_level = `level'
    ereturn scalar fc_bands = `dobands'
    ereturn scalar fc_density = `dosim'
    ereturn scalar fc_nscen = `ns'
    ereturn local fc_theta = strtrim("`theta'")
    if ("`table'" == "") _xtpqvar_fctable
end

program define _xtpqvar_fctable
    local vars "`e(depvars)'"
    local K = e(K)
    local H = e(fc_H)
    tempname F L U S P
    matrix `F' = e(fc)
    matrix `L' = e(fc_lo)
    matrix `U' = e(fc_hi)
    matrix `S' = e(fc_path)
    di
    di as text "Quantile VAR forecast for unit " as result e(fc_unitid) ///
        as text " of `e(ivar)', origin `e(tvar)' = " as result e(fc_origin)
    if (e(fc_nscen) > 0) {
        di as text "Stress scenario on horizons 1-" e(fc_nscen) ", then quantile path " ///
            as result "`e(fc_theta)'" as text "  (order: `vars')"
    }
    else {
        di as text "Quantile path: " as result "`e(fc_theta)'" as text "  (order: `vars')"
    }
    local w 26
    di as text "{hline 6}{c TT}{hline 12}{c TT}{hline `=`w'*`K''}"
    di as text %5s "h" " {c |}" %11s "quantiles" " {c |}" _continue
    foreach v of local vars {
        di as text %`w's "`=abbrev("`v'",20)'" _continue
    }
    di
    di as text "{hline 6}{c +}{hline 12}{c +}{hline `=`w'*`K''}"
    forvalues h = 0/`H' {
        local ql "origin"
        if (`h' > 0) {
            local ql ""
            local sep ""
            forvalues k = 1/`K' {
                local qq : di %3.2f `S'[`h', `k']
                local qq = subinstr("`qq'", "0.", ".", 1)
                local ql "`ql'`sep'`qq'"
                local sep "/"
            }
        }
        di as text %5.0f `h' " {c |}" %11s "`ql'" " {c |}" _continue
        forvalues k = 1/`K' {
            local g : di %8.4f `F'[`h'+1, `k']
            if (e(fc_bands) & `h' > 0) {
                local lo : di %7.3f `L'[`h'+1, `k']
                local hi : di %7.3f `U'[`h'+1, `k']
                di as result %9s "`g'" as text %17s "[`=strtrim("`lo'")',`=strtrim("`hi'")']" _continue
            }
            else {
                di as result %9s "`g'" as text %17s "" _continue
            }
        }
        di
    }
    di as text "{hline 6}{c BT}{hline 12}{c BT}{hline `=`w'*`K''}"
    if (e(fc_bands)) {
        local fbl "`e(fc_level)'% band: delta method (Chavleishvili-Manganelli 2024), unit's own coefficients"
        if (e(N_g) == 1 & "`e(method)'" == "bayes") local fbl "`e(fc_level)'% band: posterior percentiles of the forecast over the kept draws"
        if ("`e(vce)'" == "boot") local fbl "`fbl' (analytic covariance; the bootstrap covers e(b) only)"
        di as text "`fbl'"
    }
    if (e(fc_density)) {
        matrix `P' = e(fc_pct)
        di
        di as text "Density forecast: percentiles over random quantile paths (each equation draws its"
        di as text "quantile uniformly at every horizon)"
        di as text "{hline 6}{c TT}{hline `=`w'*`K''}"
        di as text %5s "h" " {c |}" _continue
        foreach v of local vars {
            di as text %`w's "`=abbrev("`v'",12)' p10 / p50 / p90" _continue
        }
        di
        di as text "{hline 6}{c +}{hline `=`w'*`K''}"
        forvalues h = 1/`H' {
            di as text %5.0f `h' " {c |}" _continue
            forvalues k = 1/`K' {
                local a : di %7.3f `P'[`h'+1, (`k'-1)*7 + 2]
                local b : di %7.3f `P'[`h'+1, (`k'-1)*7 + 4]
                local c : di %7.3f `P'[`h'+1, (`k'-1)*7 + 6]
                di as result %`w's "`=strtrim("`a'")' / `=strtrim("`b'")' / `=strtrim("`c'")'" _continue
            }
            di
        }
        di as text "{hline 6}{c BT}{hline `=`w'*`K''}"
    }
end

* =====================================================================
* TEST: cd | homogeneity | equality
* =====================================================================
program define _xtpqvar_test, rclass
    gettoken t rest : 0, parse(" ,")
    local t = lower("`t'")
    if ("`e(cmd)'" != "xtpqvar") {
        di as err "run {bf:xtpqvar estimate} first"
        exit 301
    }
    local 0 "`rest'"
    syntax [, Quantiles(numlist >0 <1 min=2 max=2) SCores CAUSE(string) EFFect(string) ]
    mata: _xpq_setmeth("`e(method)'", "`e(mset)'")
    mata: _xpq_setfac("`e(factors)'")
    local vars "`e(depvars)'"
    local p = e(lags)
    tempvar touse
    qui gen byte `touse' = e(sample)
    local ivar "`e(ivar)'"
    local tvar "`e(tvar)'"
    tsrevar `vars'
    local yv "`r(varlist)'"
    local lagv ""
    forvalues l = 1/`p' {
        foreach v of local vars {
            tsrevar L`l'.`v'
            local lagv "`lagv' `r(varlist)'"
        }
    }
    local wv ""
    if ("`e(exog)'" != "") {
        tsrevar `e(exog)'
        local wv "`r(varlist)'"
    }
    if ("`e(estimator)'" == "cce") {
        _xtpqvar_csamake
        local nc = r(nc)
        sort `ivar' `tvar'
        forvalues c = 1/`nc' {
            forvalues l = 0/`=e(crlags)' {
                if (`l' == 0) {
                    local wv "`wv' __xpqcsa`c'"
                }
                else {
                    tsrevar L`l'.__xpqcsa`c'
                    local wv "`wv' `r(varlist)'"
                }
            }
        }
    }
    sort `ivar' `tvar'
    local rec = ("`e(form)'" == "recursive")
    tempname R
    local rc 0
    if ("`t'" == "cd") {
        capture noisily mata: _xpq_test_cd("`yv'", "`lagv'", "`wv'", "`ivar'", "`touse'", "`e(quantiles)'", ///
            `p', `rec', "`e(estimator)'", "`scores'" != "", "`R'")
        local rc = _rc
        local title "Pesaran (2015) CD test on QVAR residuals"
        if ("`scores'" != "") local title "Pesaran (2015) CD test on quantile scores tau - 1(u<0)"
        local cols "CD p-value mean_rho N_pairs"
    }
    else if ("`t'" == "homogeneity" | "`t'" == "hom" | "`t'" == "swamy") {
        if (inlist("`e(estimator)'", "fe", "twfe", "ife")) {
            di as err "the homogeneity test needs unit-by-unit fits: estimator mg, mdg or cce"
            capture drop __xpqcsa*
            exit 198
        }
        capture noisily mata: _xpq_test_hom("`yv'", "`lagv'", "`wv'", "`ivar'", "`touse'", ///
            "`e(quantiles)'", `p', `rec', `=e(ncsa)', "`R'")
        local rc = _rc
        local title "Swamy-type slope homogeneity test across units"
        local cols "S df p-value Delta p(Delta)"
    }
    else if ("`t'" == "equality" | "`t'" == "eq" | "`t'" == "location") {
        if ("`e(vce)'" == "boot") {
            di as err "test equality compares two quantiles; after vce(boot) the covariance is"
            di as err "established for one quantile only (Galvao, Parker and Xiao 2024)"
            capture drop __xpqcsa*
            exit 198
        }
        if ("`quantiles'" == "") {
            local q1 : word 1 of `e(quantiles)'
            local nq = e(nq)
            local q2 : word `nq' of `e(quantiles)'
            local quantiles "`q1' `q2'"
        }
        local q1 : word 1 of `quantiles'
        local q2 : word 2 of `quantiles'
        _xtpqvar_eqtest `q1' `q2' `R'
        local title "Wald test of equal slopes at tau = `q1' and tau = `q2' (location-shift QVAR)"
        local cols "chi2 df p-value"
    }
    else if ("`t'" == "granger" | "`t'" == "causality") {
        local t "granger"
        if ("`cause'" == "") local cause "`vars'"
        if ("`effect'" == "") local effect "`vars'"
        foreach c of local cause {
            local ok : list c in vars
            if (!`ok') {
                di as err "cause() must list variables of the system: `vars'"
                capture drop __xpqcsa*
                exit 198
            }
        }
        foreach c of local effect {
            local ok : list c in vars
            if (!`ok') {
                di as err "effect() must list variables of the system: `vars'"
                capture drop __xpqcsa*
                exit 198
            }
        }
        // joint rows need cross-quantile covariances; Galvao, Parker and Xiao
        // (2024) establish the bootstrap covariance for one quantile only
        local doall = ("`e(vce)'" != "boot")
        tempname b V
        matrix `b' = e(b)
        matrix `V' = e(V)
        local names : colnames `b'
        local eqs : coleq `b'
        local P = colsof(`b')
        local qs "`e(quantiles)'"
        local nq : word count `qs'
        local npair 0
        local rn ""
        foreach c of local cause {
            foreach f of local effect {
                if ("`c'" != "`f'") local npair = `npair' + 1
            }
        }
        if (`npair' == 0) {
            di as err "no pair to test: cause() and effect() must differ"
            capture drop __xpqcsa*
            exit 198
        }
        matrix `R' = J(`npair'*(`nq'+1), 3, .)
        local row 0
        local kc 0
        foreach c of local vars {
            local kc = `kc' + 1
            local inc : list c in cause
            if (!`inc') continue
            local cn = subinstr("`c'", ".", "_", .)
            local ke 0
            foreach f of local vars {
                local ke = `ke' + 1
                local inf : list f in effect
                if (!`inf' | "`c'" == "`f'") continue
                local fn = subinstr("`f'", ".", "_", .)
                local alli ""
                local r0 = `row'
                foreach q of local qs {
                    local row = `row' + 1
                    local ql = subinstr(string(round(100*`q', 0.1)), ".", "_", .)
                    local ix ""
                    forvalues j = 1/`P' {
                        local nj : word `j' of `names'
                        local ej : word `j' of `eqs'
                        if ("`ej'" == "`fn'_q`ql'") {
                            forvalues l = 1/`p' {
                                if ("`nj'" == "L`l'_`cn'") local ix "`ix' `j'"
                            }
                        }
                    }
                    mata: _xpq_wald0("`b'", "`V'", "`ix'", "`R'", `row')
                    local alli "`alli' `ix'"
                    local rn "`rn' `cn'_`fn'_q`ql'"
                }
                local row = `row' + 1
                if (`doall') mata: _xpq_wald0("`b'", "`V'", "`alli'", "`R'", `row')
                local rn "`rn' `cn'_`fn'_all"
            }
        }
        local title "Panel quantile Granger non-causality test"
        local cols "W df p-value"
    }
    else {
        di as err "test must be {bf:cd}, {bf:homogeneity}, {bf:equality} or {bf:granger}"
        capture drop __xpqcsa*
        exit 198
    }
    capture drop __xpqcsa*
    if (`rc') exit `rc'
    * row names = equation x quantile
    if ("`t'" != "granger") local rn ""
    if ("`t'" == "granger") {
    }
    else if ("`t'" == "equality" | "`t'" == "eq" | "`t'" == "location") {
        foreach v of local vars {
            local rn "`rn' `=subinstr("`v'",".","_",.)'"
        }
        local rn "`rn' joint"
    }
    else {
        foreach v of local vars {
            foreach q in `e(quantiles)' {
                local ql = string(round(100*`q', 0.1))
                local ql = subinstr("`ql'", ".", "_", .)
                local rn "`rn' `=subinstr("`v'",".","_",.)'_q`ql'"
            }
        }
    }
    matrix rownames `R' = `rn'
    matrix colnames `R' = `cols'
    di
    di as text "`title'"
    if ("`t'" == "cd") di as text "H0: no cross-sectional dependence (CD ~ N(0,1))"
    if ("`t'" == "cd" & inlist("`e(estimator)'", "cce", "ife")) {
        di as text "{p 0 4 2}Note: residuals after removing estimated factors (CCE averages or principal"
        di as text "components) are mechanically correlated (mean rho near -1/(N-1) in small N), so CD"
        di as text "is biased towards negative values here (Juodis and Reese 2022). Test the mg"
        di as text "residuals for the presence of common factors.{p_end}"
    }
    if ("`t'" == "homogeneity" | "`t'" == "hom" | "`t'" == "swamy") {
        di as text "H0: slopes equal across units.  S ~ chi2(df); Delta = (S-df)/sqrt(2 df) ~ N(0,1)"
    }
    if ("`t'" == "equality" | "`t'" == "eq" | "`t'" == "location") {
        di as text "H0: A(`q1') = A(`q2') (QIRF equals the mean IRF up to location; Beutel et al. 2025, Sec. 2.1.1)"
    }
    if ("`t'" == "granger") {
        di as text "H0: the lags of the cause do not enter the effect's quantile equation (row c_e_q##:"
        di as text "c does not cause e at that quantile; c_e_all: at none of the estimated quantiles)."
        local wl "W: Wald on e(b), e(V) of the `e(estimator)' estimator"
        if (e(N_g) == 1) local wl "W: Wald on the joint WKM covariance (single unit)"
        di as text "`wl'."
        if (!`doall') di as text "Rows c_e_all are not computed after vce(boot): the bootstrap covariance is established for one quantile (Galvao, Parker and Xiao 2024)."
    }
    _xtpqvar_rtable `R'
    return matrix table = `R'
    return local test "`t'"
end

program define _xtpqvar_eqtest
    args q1 q2 R
    * Wald test on the stacked slope differences, using e(V)
    local vars "`e(depvars)'"
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local eqs : coleq `b'
    local P = colsof(`b')
    local l1 = string(round(100*`q1', 0.1))
    local l1 = subinstr("`l1'", ".", "_", .)
    local l2 = string(round(100*`q2', 0.1))
    local l2 = subinstr("`l2'", ".", "_", .)
    local K : word count `vars'
    matrix `R' = J(`K'+1, 3, .)
    local alli1 ""
    local alli2 ""
    local k 0
    foreach v of local vars {
        local k = `k' + 1
        local vn = subinstr("`v'", ".", "_", .)
        local i1 ""
        local i2 ""
        forvalues c = 1/`P' {
            local nc : word `c' of `names'
            local ec : word `c' of `eqs'
            if ("`nc'" != "_cons") {
                if ("`ec'" == "`vn'_q`l1'") local i1 "`i1' `c'"
                if ("`ec'" == "`vn'_q`l2'") local i2 "`i2' `c'"
            }
        }
        if ("`i1'" == "" | "`i2'" == "") {
            di as err "quantiles `q1' and `q2' must both be among the estimated quantiles (`e(quantiles)')"
            exit 198
        }
        mata: _xpq_wald("`b'", "`V'", "`i1'", "`i2'", "`R'", `k')
        local alli1 "`alli1' `i1'"
        local alli2 "`alli2' `i2'"
    }
    mata: _xpq_wald("`b'", "`V'", "`alli1'", "`alli2'", "`R'", `K'+1)
end

program define _xtpqvar_rtable
    args R
    local r = rowsof(`R')
    local c = colsof(`R')
    local rn : rownames `R'
    local cn : colnames `R'
    di as text "{hline 22}{c TT}{hline `=12*`c''}"
    di as text %21s "" " {c |}" _continue
    foreach x of local cn {
        di as text %12s "`x'" _continue
    }
    di
    di as text "{hline 22}{c +}{hline `=12*`c''}"
    forvalues i = 1/`r' {
        local lab : word `i' of `rn'
        di as text %21s "`=abbrev("`lab'",21)'" " {c |}" _continue
        forvalues j = 1/`c' {
            local x = `R'[`i', `j']
            if (`x' >= .) di as text %12s "." _continue
            else di as result %12.4f `x' _continue
        }
        di
    }
    di as text "{hline 22}{c BT}{hline `=12*`c''}"
end

* rebuild the CCE cross-section averages from e(csa) as __xpqcsa# variables
program define _xtpqvar_csamake, rclass
    tempname C
    matrix `C' = e(csa)
    local nc = colsof(`C') - 1
    forvalues c = 1/`nc' {
        capture drop __xpqcsa`c'
        qui gen double __xpqcsa`c' = .
    }
    mata: _xpq_csafill("`e(tvar)'", "`C'", `nc')
    return scalar nc = `nc'
end

* =====================================================================
* LAG SELECTION: BIC of Ando, Hoshino & Tsay (2026, eq. 3.2)
* =====================================================================
program define _xtpqvar_lagselect, rclass sortpreserve
    syntax varlist(min=2 numeric ts) [if] [in] [, MAXlag(integer 4) ///
        Quantiles(numlist >0 <1 sort) EXog(varlist numeric ts) ESTimator(string) ]
    capture qui xtset
    if (_rc) {
        di as err "data must be {bf:xtset}"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`quantiles'" == "") local quantiles "0.1 0.5 0.9"
    local estimator = lower("`estimator'")
    if ("`estimator'" == "") local estimator "mg"
    if !inlist("`estimator'", "mg", "mdg", "fe") {
        di as err "lagselect supports estimator(mg), (mdg) and (fe); for cce or twfe select p with mg or fe"
        exit 198
    }
    marksample touse
    markout `touse' `ivar' `tvar'
    tsrevar `varlist'
    local yv "`r(varlist)'"
    local lagall ""
    forvalues l = 1/`maxlag' {
        foreach v of local varlist {
            tsrevar L`l'.`v'
            local lagall "`lagall' `r(varlist)'"
        }
    }
    local wv ""
    if ("`exog'" != "") {
        tsrevar `exog'
        local wv "`r(varlist)'"
    }
    markout `touse' `yv' `lagall' `wv'
    sort `ivar' `tvar'
    tempname R
    mata: _xpq_lagselect("`yv'", "`lagall'", "`wv'", "`ivar'", "`touse'", "`quantiles'", ///
        `maxlag', "`estimator'", "`R'")
    local rn ""
    forvalues l = 1/`maxlag' {
        local rn "`rn' p=`l'"
    }
    matrix rownames `R' = `rn'
    matrix colnames `R' = BIC
    local best 1
    local bmin = `R'[1,1]
    forvalues l = 2/`maxlag' {
        if (`R'[`l',1] < `bmin') {
            local bmin = `R'[`l',1]
            local best `l'
        }
    }
    di
    di as text "Lag-order selection by the quantile BIC (Ando, Hoshino & Tsay 2026, eq. 3.2)"
    di as text "BIC = sum_k ln( sum_tau sum_t rho_tau(u) / (L T) ) + k ln(T)/(2T), averaged over units"
    di as text "Common sample with maxlag(`maxlag'); quantiles: `quantiles'"
    di as text "{hline 10}{c TT}{hline 16}"
    forvalues l = 1/`maxlag' {
        local mk ""
        if (`l' == `best') local mk " *"
        di as text %9s "p = `l'" " {c |}" as result %14.5f `R'[`l',1] as text "`mk'"
    }
    di as text "{hline 10}{c BT}{hline 16}"
    di as text "* selected lag order: " as result `best'
    return scalar lag = `best'
    return matrix bic = `R'
end

* =====================================================================
* HETEROGENEITY: second stage of Beutel et al. (2025, Sec. 2.2)
* =====================================================================
program define _xtpqvar_heterog, rclass
    syntax varlist(numeric) [, Response(string) Horizon(integer 3) vce(passthru) ]
    if ("`e(cmd)'" != "xtpqvar") {
        di as err "run {bf:xtpqvar estimate} and {bf:xtpqvar irf} first"
        exit 301
    }
    capture confirm matrix e(irf_unit)
    if (_rc) {
        di as err "run {bf:xtpqvar irf} first"
        exit 301
    }
    if (e(N_g) < 3) {
        di as err "the heterogeneity regression needs at least 3 units"
        exit 2001
    }
    local vars "`e(depvars)'"
    if ("`response'" == "") local response : word 2 of `vars'
    local k 0
    local i 0
    foreach v of local vars {
        local i = `i' + 1
        if ("`v'" == "`response'") local k = `i'
    }
    if (`k' == 0) {
        di as err "response() must be one of: `vars'"
        exit 198
    }
    local H = e(irf_H)
    if (`horizon' > `H') {
        di as err "horizon() cannot exceed the irf horizon (`H')"
        exit 198
    }
    tempname U ids C
    matrix `U' = e(irf_unit)
    matrix `ids' = e(units)
    local N = rowsof(`U')
    * cumulative response over h = 0..horizon (Beutel et al.: 4-quarter sum)
    matrix `C' = J(`N', 2, 0)
    forvalues i = 1/`N' {
        matrix `C'[`i', 1] = `ids'[`i', 1]
        local s 0
        forvalues h = 0/`horizon' {
            local s = `s' + `U'[`i', (`k'-1)*(`H'+1) + `h' + 1]
        }
        matrix `C'[`i', 2] = `s'
    }
    local ivar "`e(ivar)'"
    tempname hold
    _estimates hold `hold', restore nullok copy
    preserve
    tempvar touse
    qui gen byte `touse' = e(sample)
    qui keep if `touse'
    qui collapse (mean) `varlist', by(`ivar')
    tempfile chars
    qui save `chars'
    clear
    qui svmat double `C', name(hz)
    rename hz1 `ivar'
    rename hz2 cumqirf
    qui merge 1:1 `ivar' using `chars', nogen keep(match)
    di
    di as text "Second stage: cumulative QIRF of " as result "`response'" ///
        as text " (h = 0..`horizon') on unit characteristics"
    di as text "Shock: `e(irf_impulse)';  quantile path: `e(irf_theta)';  identification: `e(irf_ident)'"
    di as text "(Characteristics are unit means over the estimation sample. The first-stage"
    di as text " estimation error is not propagated; Beutel et al. 2025, Sec. 2.2.)"
    if ("`vce'" == "") local vce "vce(robust)"
    regress cumqirf `varlist', `vce'
    tempname rb rV
    matrix `rb' = e(b)
    matrix `rV' = e(V)
    local rN = e(N)
    local rr2 = e(r2)
    local rdf = e(df_r)
    restore
    _estimates unhold `hold'
    _xtpqvar_hetstore `rb' `rV' `C' `rN' `rr2' `horizon' `rdf' "`response'" "`varlist'"
    return scalar N = `rN'
    return scalar r2 = `rr2'
    return matrix b = `rb'
    return matrix V = `rV'
end

* keep the second-stage results in e() for xtpqvarplot heterog
program define _xtpqvar_hetstore, eclass
    args rb rV C rN rr2 horizon rdf response vl
    ereturn matrix het_b = `rb', copy
    ereturn matrix het_V = `rV', copy
    matrix colnames `C' = unit cumqirf
    ereturn matrix het_cum = `C', copy
    ereturn scalar het_N = `rN'
    ereturn scalar het_r2 = `rr2'
    ereturn scalar het_h = `horizon'
    ereturn scalar het_df_r = `rdf'
    ereturn local het_response "`response'"
    ereturn local het_vars "`vl'"
end

* =====================================================================
* FEVD (pseudo forecast error variance decomposition, Schueler 2020)
* =====================================================================
program define _xtpqvar_fevd, eclass
    syntax [, THeta(numlist >0 <1) Quantile(real 0.5) HORizon(integer 12) ///
        IDent(string) CMgrid(numlist >0 <1 sort) UNIT(string)           ///
        DENSity(string) SEED(string) STEPs(numlist integer >=0) noTABle ]
    if ("`e(cmd)'" != "xtpqvar") {
        di as err "run {bf:xtpqvar estimate} first"
        exit 301
    }
    local ident = lower(strtrim("`ident'"))
    if ("`ident'" == "") local ident "coexceed"
    if ("`ident'" == "recursive") {
        di as err "the FEVD needs orthogonal shocks with a covariance: ident(coexceed), (cm), (cmlr) or (ols)"
        exit 198
    }
    local vars "`e(depvars)'"
    local K = e(K)
    if ("`theta'" == "") {
        forvalues i = 1/`K' {
            local theta "`theta' `quantile'"
        }
    }
    local opts "theta(`theta') horizon(`horizon') ident(`ident') shocksize(unit) nobands notable"
    if ("`cmgrid'" != "") local opts "`opts' cmgrid(`cmgrid')"
    if ("`density'" != "") local opts "`opts' density(`density')"
    if ("`seed'" != "") set seed `seed'
    local nms ""
    local j 0
    foreach v of local vars {
        local j = `j' + 1
        tempname U`j'
        _xtpqvar_irf, impulse(`v') `opts'
        matrix `U`j'' = e(irf_unit)
        local nms "`nms' `U`j''"
    }
    // one system (one unit, fe, twfe, ife) or the unit chosen in unit()
    local onesys = (e(N_g) == 1 | inlist("`e(estimator)'", "fe", "twfe", "ife"))
    tempname UV F FU
    matrix `UV' = e(units)
    local urow 1
    local uval = `UV'[1, 1]
    if (!`onesys' & "`unit'" != "") {
        capture confirm number `unit'
        if (_rc) {
            di as err "unit() must be a value of the panel variable `e(ivar)'"
            exit 198
        }
        local urow 0
        local nuv = rowsof(`UV')
        forvalues i = 1/`nuv' {
            if (`UV'[`i', 1] == `unit') local urow `i'
        }
        if (`urow' == 0) {
            di as err "unit `unit' is not in the estimation sample"
            exit 198
        }
        local uval = `unit'
    }
    mata: _xpq_fevdcalc("`nms'", `K', `horizon', `urow', "`F'", "`FU'")
    local rn ""
    foreach v of local vars {
        forvalues h = 0/`horizon' {
            local rn "`rn' `=subinstr("`v'",".","_",.)':h`h'"
        }
    }
    matrix rownames `F' = `rn'
    matrix colnames `F' = `vars'
    ereturn matrix fevd = `F', copy
    ereturn matrix fevd_unit = `FU', copy
    ereturn local fevd_ident "`ident'"
    ereturn local fevd_theta = strtrim("`theta'")
    if (!`onesys') ereturn scalar fevd_unitid = `uval'
    ereturn scalar fevd_H = `horizon'
    if ("`table'" != "") exit
    if ("`steps'" == "") {
        local steps "0"
        foreach h in 1 2 4 8 12 16 24 36 {
            if (`h' <= `horizon') local steps "`steps' `h'"
        }
        local inq : list horizon in steps
        if (!`inq') local steps "`steps' `horizon'"
    }
    local idl "co-exceedance Cholesky (Schueler 2020)"
    if ("`ident'" == "cm") local idl "random-coefficient short run (Chavleishvili-Manganelli 2024)"
    if ("`ident'" == "cmlr") local idl "random-coefficient long run (Chavleishvili-Manganelli 2024)"
    if ("`ident'" == "ols") local idl "OLS-VAR Cholesky (Montes-Rojas 2019)"
    local agl "one system"
    if (!`onesys') local agl "unit `uval' of `e(ivar)' (all units in e(fevd_unit); choose with unit())"
    di
    di as text "Pseudo forecast error variance decomposition (Schueler 2020), in %"
    di as text "Identification : " as result "`idl'"
    di as text "Quantile path  : " as result "`=strtrim("`theta'")'" as text "  (order: `vars')"
    di as text "System         : " as result "`agl'"
    local w 12
    local k 0
    foreach r of local vars {
        local k = `k' + 1
        di
        di as text "Share of the variance of " as result "`r'" as text " explained by shocks to:"
        di as text "{hline 6}{c TT}{hline `=`w'*`K''}"
        di as text %5s "h" " {c |}" _continue
        foreach v of local vars {
            di as text %`w's "`=abbrev("`v'",10)'" _continue
        }
        di
        di as text "{hline 6}{c +}{hline `=`w'*`K''}"
        foreach h of local steps {
            if (`h' > `horizon') continue
            di as text %5.0f `h' " {c |}" _continue
            forvalues j = 1/`K' {
                di as result %`w'.1f 100*`F'[(`k'-1)*(`horizon'+1) + `h' + 1, `j'] _continue
            }
            di
        }
        di as text "{hline 6}{c BT}{hline `=`w'*`K''}"
    }
    di as text "{p 0 2 2}Shares at horizon h use the responses at 0..h to unnormalised shocks"
    di as text "(the Cholesky factor itself, not one-s.d. shocks; Schueler 2020), with the"
    di as text "standard FEVD formula (Lutkepohl 2005, Sec. 2.3.3). Each row sums to 100."
    local lastv : word `K' of `vars'
    di as text "Note: e(irf*) now hold the responses to the last shock (`lastv').{p_end}"
end

* =====================================================================
* MATA ENGINE
* =====================================================================
mata:

// ---------------------------------------------------------------
// E1. Frisch-Newton interior point for quantile regression.
//     Line-by-line port of rq_fnm / lp_fnm (Morillo-Koenker; Eilers),
//     as shipped with the Chavleishvili-Manganelli code.
//     Tolerance is relative (tighter than the absolute 1e-5 there),
//     with a revert-on-NaN guard and a stall stop.
// ---------------------------------------------------------------
real scalar _xpq_bound(real colvector v, real colvector dv)
{
    real colvector sel
    real scalar b
    sel = selectindex(dv :< 0)
    b = 1e20
    if (rows(sel) > 0) {
        b = min(-v[sel] :/ dv[sel])
    }
    return(b)
}

real colvector _xpq_lssolve(real matrix M, real colvector v)
{
    real colvector s
    s = cholsolve(M, v)
    if (hasmissing(s)) {
        s = lusolve(M, v)
    }
    if (hasmissing(s)) {
        s = pinv(M) * v
    }
    return(s)
}

real colvector _xpq_rq(real matrix X, real colvector y, real scalar tau)
{
    real scalar n, k, beta, it, maxit, gap, gapold, fp, fd, mu, g, stall, obj
    real colvector a, x, s, yv, r, z, w, q, dy, dx, ds, dz, dw
    real colvector dxdz, dsdw, xinv, sinv, xi, bX, yvold, rr
    real matrix M

    n = rows(X)
    k = cols(X)
    beta = 0.9995
    maxit = 100
    a = J(n, 1, 1 - tau)
    bX = cross(X, a)
    x = a
    s = J(n, 1, 1) - x
    yv = qrsolve(X, -y)
    r = -y - X*yv
    r = r + 0.001*(r :== 0)
    z = r :* (r :> 0)
    w = z - r
    gap = cross(-y, x) - cross(yv, bX) + sum(w)
    it = 0
    stall = 0
    gapold = gap
    yvold = yv
    while (it < maxit) {
        obj = abs(cross(-y, x))
        if (gap < . & gap <= 1e-10*(1 + obj)) break
        if (stall >= 3 & gap < . & gap <= 1e-7*(1 + obj)) break
        it = it + 1
        q = 1 :/ (z :/ x + w :/ s)
        rr = z - w
        M = cross(X, q, X)
        dy = _xpq_lssolve(M, cross(X, q :* rr))
        dx = q :* (X*dy - rr)
        ds = -dx
        dz = -z :* (1 :+ dx :/ x)
        dw = -w :* (1 :+ ds :/ s)
        fp = min((beta*min((_xpq_bound(x, dx), _xpq_bound(s, ds))), 1))
        fd = min((beta*min((_xpq_bound(w, dw), _xpq_bound(z, dz))), 1))
        if (min((fp, fd)) < 1) {
            mu = cross(z, x) + cross(w, s)
            g = cross(z + fd*dz, x + fp*dx) + cross(w + fd*dw, s + fp*ds)
            mu = mu * (g/mu)^3 / (2*n)
            dxdz = dx :* dz
            dsdw = ds :* dw
            xinv = 1 :/ x
            sinv = 1 :/ s
            xi = mu*(xinv - sinv)
            dy = _xpq_lssolve(M, cross(X, q :* (rr + dxdz - dsdw - xi)))
            dx = q :* (X*dy + xi - rr - dxdz + dsdw)
            ds = -dx
            dz = mu*xinv - z - (xinv :* z :* dx) - dxdz
            dw = mu*sinv - w - (sinv :* w :* ds) - dsdw
            fp = min((beta*min((_xpq_bound(x, dx), _xpq_bound(s, ds))), 1))
            fd = min((beta*min((_xpq_bound(w, dw), _xpq_bound(z, dz))), 1))
        }
        yvold = yv
        x = x + fp*dx
        s = s + fp*ds
        yv = yv + fd*dy
        w = w + fd*dw
        z = z + fd*dz
        gap = cross(-y, x) - cross(yv, bX) + sum(w)
        if (hasmissing(yv) | gap >= .) {
            yv = yvold
            break
        }
        if (gap > 0.5*gapold) stall = stall + 1
        else stall = 0
        gapold = gap
    }
    return(-yv)
}

// ---------------------------------------------------------------
// helpers
// ---------------------------------------------------------------
real scalar _xpq_median(real colvector v)
{
    real colvector s
    real scalar n
    s = sort(v, 1)
    n = rows(s)
    if (n == 0) return(.)
    if (mod(n, 2) == 1) return(s[(n+1)/2])
    return((s[n/2] + s[n/2+1])/2)
}

real rowvector _xpq_colmedian(real matrix A)
{
    real rowvector m
    real scalar j
    m = J(1, cols(A), .)
    for (j = 1; j <= cols(A); j = j + 1) {
        m[j] = _xpq_median(A[., j])
    }
    return(m)
}

// Hall-Sheather bandwidth and Powell window exactly as in C-M Q.m
real scalar _xpq_hsdelta(real colvector e, real scalar tau)
{
    real scalar T, kappa, h, zt, lo, hi
    T = rows(e)
    kappa = _xpq_median(abs(e :- _xpq_median(e)))
    zt = invnormal(tau)
    h = T^(-1/3) * invnormal(0.975)^(2/3) * ((1.5*normalden(zt)^2)/(2*zt^2 + 1))^(1/3)
    lo = tau - h
    hi = tau + h
    if (lo < 1e-4) lo = 1e-4
    if (hi > 1 - 1e-4) hi = 1 - 1e-4
    return(kappa*(invnormal(hi) - invnormal(lo)))
}

real matrix _xpq_Qmat(real colvector e, real scalar tau, real matrix Z)
{
    real scalar d, T
    T = rows(e)
    d = _xpq_hsdelta(e, tau)
    if (d <= 0 | d >= .) d = 1e-6
    return(cross(Z, (abs(e) :<= d), Z) / (2*d*T))
}

// f_e(0): Powell (as C-M Q.m with Z = 1) or Gaussian kernel, Silverman bandwidth
real scalar _xpq_f0(real colvector e, real scalar tau, string scalar dens)
{
    real scalar T, d, s, iq, hb
    T = rows(e)
    if (dens == "kernel") {
        s = sqrt(variance(e))
        iq = (_xpq_quantile(e, 0.75) - _xpq_quantile(e, 0.25))/1.349
        if (iq > 0 & iq < s) s = iq
        hb = 0.9*s*T^(-1/5)
        if (hb <= 0 | hb >= .) hb = 1e-6
        return(mean(normalden(e :/ hb))/hb)
    }
    d = _xpq_hsdelta(e, tau)
    if (d <= 0 | d >= .) d = 1e-6
    return(sum(abs(e) :<= d)/(2*d*T))
}

real scalar _xpq_quantile(real colvector v, real scalar p)
{
    real colvector s
    real scalar n, h
    s = sort(v, 1)
    n = rows(s)
    h = (n - 1)*p + 1
    if (h <= 1) return(s[1])
    if (h >= n) return(s[n])
    return(s[floor(h)] + (h - floor(h))*(s[floor(h)+1] - s[floor(h)]))
}

// regressor matrix of equation k: [1, lags, exog, (contemporaneous y_1..y_{k-1})]
real matrix _xpq_X(real matrix Y, real matrix L, real matrix W, real scalar k, ///
    real scalar rec, real scalar cons)
{
    real matrix X
    X = L
    if (cols(W) > 0) X = X, W
    if (rec & k > 1) X = X, Y[., 1..(k-1)]
    if (cons) X = J(rows(Y), 1, 1), X
    return(X)
}

real scalar _xpq_ncoef(real scalar K, real scalar p, real scalar m, real scalar k, ///
    real scalar rec, real scalar cons)
{
    real scalar n
    n = K*p + m + cons
    if (rec & k > 1) n = n + k - 1
    return(n)
}

real rowvector _xpq_parse(string scalar s)
{
    real rowvector v
    string rowvector t
    real scalar i
    t = tokens(s)
    v = J(1, cols(t), .)
    for (i = 1; i <= cols(t); i = i + 1) {
        v[i] = strtoreal(t[i])
    }
    return(v)
}

// ---------------------------------------------------------------
// E2-E3. one unit: fit every equation at every quantile
//   returns the stacked coefficient row (equation outer, quantile inner)
//   E: residuals (T x K*nq), same order
// ---------------------------------------------------------------
real rowvector _xpq_fitunit(real matrix Y, real matrix L, real matrix W, ///
    real rowvector taus, real scalar rec, real matrix E)
{
    real scalar K, nq, k
    real matrix B, Ek
    real rowvector out
    K = cols(Y)
    nq = cols(taus)
    out = J(1, 0, .)
    E = J(rows(Y), K*nq, .)
    _xpq_mreset()
    for (k = 1; k <= K; k = k + 1) {
        B = _xpq_fiteq(Y, L, W, k, rec, taus, Ek)
        out = out, rowshape(B, 1)
        E[., ((k-1)*nq + 1)..(k*nq)] = Ek
    }
    return(out)
}

// E5. pooled fixed-effects QR for equation k at tau (no penalty, Koenker 2004)
//   returns slopes; alpha (N x 1) the unit effects; e the residuals
real colvector _xpq_fefit(real matrix X, real colvector y, real matrix info, ///
    real scalar tau, real colvector alpha, real colvector e)
{
    real scalar N, n, i, kx
    real matrix D
    real colvector b
    N = rows(info)
    n = rows(X)
    kx = cols(X)
    D = J(n, N, 0)
    for (i = 1; i <= N; i = i + 1) {
        D[|info[i,1], i \ info[i,2], i|] = J(info[i,2] - info[i,1] + 1, 1, 1)
    }
    b = _xpq_rq((X, D), y, tau)
    alpha = b[(kx+1)..(kx+N)]
    e = y - (X, D)*b
    return(b[1..kx])
}

// FE-adjusted regressors x - gamma_i (gamma_i = Powell-weighted unit mean)
real matrix _xpq_xtilde(real matrix X, real colvector e, real scalar tau, real matrix info)
{
    real scalar N, i, d
    real matrix Xt, Xi
    real colvector wi
    N = rows(info)
    Xt = X
    d = _xpq_hsdelta(e, tau)
    if (d <= 0 | d >= .) d = 1e-6
    for (i = 1; i <= N; i = i + 1) {
        Xi = X[|info[i,1], 1 \ info[i,2], cols(X)|]
        wi = abs(e[|info[i,1] \ info[i,2]|]) :<= d
        if (sum(wi) > 0) {
            Xt[|info[i,1], 1 \ info[i,2], cols(X)|] = Xi :- (cross(wi, Xi) / sum(wi))
        }
        else {
            Xt[|info[i,1], 1 \ info[i,2], cols(X)|] = Xi :- mean(Xi)
        }
    }
    return(Xt)
}

// V1. joint covariance of the stacked blocks (WKM 2015; C-M QVAR_Cov.m)
//   Zs : T x sum(kb) regressors of all blocks side by side
//   Es : T x B residuals,  taus : 1 x B,  kb : 1 x B block sizes
real matrix _xpq_jointcov(real matrix Zs, real matrix Es, real rowvector taus, real rowvector kb)
{
    real scalar T, B, b, c0, P
    real matrix Psi, Qm, Vm, Zb, Qi
    T = rows(Zs)
    B = cols(taus)
    P = sum(kb)
    Psi = J(T, P, .)
    Qm = J(P, P, 0)
    c0 = 0
    for (b = 1; b <= B; b = b + 1) {
        Zb = Zs[., (c0+1)..(c0+kb[b])]
        Psi[., (c0+1)..(c0+kb[b])] = Zb :* (taus[b] :- (Es[., b] :< 0))
        Qm[|c0+1, c0+1 \ c0+kb[b], c0+kb[b]|] = _xpq_Qmat(Es[., b], taus[b], Zb)
        c0 = c0 + kb[b]
    }
    Vm = cross(Psi, Psi)/T
    Qi = invsym(Qm)
    if (hasmissing(Qi)) Qi = pinv(Qm)
    return(Qi*Vm*Qi/T)
}

// ---------------------------------------------------------------
// panel data reader
// ---------------------------------------------------------------
void _xpq_read(string scalar yv, string scalar lagv, string scalar wv, ///
    string scalar ivar, string scalar touse, real matrix Y, real matrix L, ///
    real matrix W, real colvector id, real matrix info)
{
    Y = st_data(., tokens(yv), touse)
    L = st_data(., tokens(lagv), touse)
    if (strtrim(wv) != "") W = st_data(., tokens(wv), touse)
    else W = J(rows(Y), 0, .)
    id = st_data(., ivar, touse)
    info = panelsetup(id, 1)
}

// ---------------------------------------------------------------
// two-way and common-shock helpers
// ---------------------------------------------------------------
// consecutive index 1..T of the distinct time values
real colvector _xpq_tindex(real colvector t)
{
    real colvector o, tid
    real scalar r, c
    o = order(t, 1)
    tid = J(rows(t), 1, .)
    c = 0
    for (r = 1; r <= rows(t); r = r + 1) {
        if (r == 1) {
            c = 1
        }
        else {
            if (t[o[r]] != t[o[r-1]]) c = c + 1
        }
        tid[o[r]] = c
    }
    return(tid)
}

real matrix _xpq_udum(real matrix info, real scalar n)
{
    real matrix D
    real scalar i
    D = J(n, rows(info), 0)
    for (i = 1; i <= rows(info); i = i + 1) {
        D[|info[i,1], i \ info[i,2], i|] = J(info[i,2] - info[i,1] + 1, 1, 1)
    }
    return(D)
}

real matrix _xpq_tdum(real colvector tid)
{
    real scalar Tn
    Tn = max(tid)
    if (Tn < 2) return(J(rows(tid), 0, .))
    return(J(1, Tn-1, tid) :== J(rows(tid), 1, (2..Tn)))
}

// E6. two-way fixed-effects QR: unit and time dummies (Chiang, Galvao, Wei and Wu 2026)
real colvector _xpq_twfit(real matrix X, real colvector y, real matrix info, ///
    real colvector tid, real scalar tau, real colvector alpha, real colvector delta, ///
    real colvector e)
{
    real scalar N, kx
    real matrix Z
    real colvector b
    N = rows(info)
    kx = cols(X)
    Z = X, _xpq_udum(info, rows(X)), _xpq_tdum(tid)
    b = _xpq_rq(Z, y, tau)
    alpha = b[(kx+1)..(kx+N)]
    if (cols(Z) > kx + N) {
        delta = 0 \ b[(kx+N+1)..cols(Z)]
    }
    else {
        delta = 0
    }
    e = y - Z*b
    return(b[1..kx])
}

// pooled fit: one-way (fe) or two-way (twfe)
real colvector _xpq_pfit(real matrix X, real colvector y, real matrix info, ///
    real colvector tid, real scalar tw, real scalar tau, real colvector alpha, ///
    real colvector delta, real colvector e)
{
    external real scalar XPQ_IFRC
    if (tw == 1) return(_xpq_twfit(X, y, info, tid, tau, alpha, delta, e))
    delta = 0
    if (tw == 2) return(_xpq_ifefit(X, y, info, tau, XPQ_IFRC, alpha, e, 1))
    return(_xpq_fefit(X, y, info, tau, alpha, e))
}

real colvector _xpq_subtw(real matrix X, real colvector y, real colvector id, ///
    real colvector tid, real colvector s, real scalar tau)
{
    real colvector a, d, e
    return(_xpq_twfit(X[s, .], y[s], panelsetup(id[s], 1), _xpq_tindex(tid[s]), tau, a, d, e))
}

// split-panel jackknife for two-way FE (Chiang, Galvao, Wei and Wu 2026, eq. 19):
//   3 b - (b_T1 + b_T2)/2 - (b_N1 + b_N2)/2, time halves and a random split of units
real colvector _xpq_spjtw(real matrix X, real colvector y, real colvector id, ///
    real colvector tid, real scalar tau, real colvector b)
{
    real scalar Tn, T1, N
    real colvector s1, s2, bT, bN, u, perm, g1, in1
    Tn = max(tid)
    T1 = floor(Tn/2)
    s1 = selectindex(tid :<= T1)
    s2 = selectindex(tid :> T1)
    bT = (_xpq_subtw(X, y, id, tid, s1, tau) + _xpq_subtw(X, y, id, tid, s2, tau))/2
    u = uniqrows(id)
    N = rows(u)
    perm = order(runiform(N, 1), 1)
    g1 = u[perm[1..floor(N/2)]]
    in1 = rowsum(J(1, rows(g1), id) :== J(rows(id), 1, g1'))
    s1 = selectindex(in1)
    s2 = selectindex(!in1)
    bN = (_xpq_subtw(X, y, id, tid, s1, tau) + _xpq_subtw(X, y, id, tid, s2, tau))/2
    return(3*b - bT - bN)
}

// x minus its Powell-weighted projection on unit and time dummies (alternating projections)
real matrix _xpq_xtilde2(real matrix X, real colvector e, real scalar tau, ///
    real matrix info, real colvector tid)
{
    real scalar d, it, i, t, sw, k
    real colvector w, o, idx, wt
    real matrix Xt, Xo, iT, Xi
    k = cols(X)
    d = _xpq_hsdelta(e, tau)
    if (d <= 0 | d >= .) d = 1e-6
    w = (abs(e) :<= d)
    o = order(tid, 1)
    iT = panelsetup(tid[o], 1)
    Xt = X
    for (it = 1; it <= 1000; it = it + 1) {
        Xo = Xt
        for (i = 1; i <= rows(info); i = i + 1) {
            wt = w[|info[i,1] \ info[i,2]|]
            sw = sum(wt)
            if (sw > 0) {
                Xi = Xt[|info[i,1], 1 \ info[i,2], k|]
                Xt[|info[i,1], 1 \ info[i,2], k|] = Xi :- (cross(wt, Xi)/sw)
            }
        }
        for (t = 1; t <= rows(iT); t = t + 1) {
            idx = o[|iT[t,1] \ iT[t,2]|]
            wt = w[idx]
            sw = sum(wt)
            if (sw > 0) {
                Xi = Xt[idx, .]
                Xt[idx, .] = Xi :- (cross(wt, Xi)/sw)
            }
        }
        if (max(abs(Xt - Xo)) < 1e-11) break
    }
    return(Xt)
}

// V2. common-shock robust covariance (Chiang, Galvao and Wei 2026, eq. 9; as xtpqcs),
//     joint across equations and quantiles
//   Xs: raw regressors of each block side by side; Es: residuals; kb: block sizes
real matrix _xpq_cscov(real matrix Xs, real matrix Es, real rowvector taus, ///
    real rowvector kb, real matrix info, real colvector tid)
{
    real scalar n, P, B, N, b, c0, i, h, fi, Tn, t
    real matrix Psi, G, Xb, glong, Xt, Gb, Mt, iT, Gi
    real colvector e, Kw, Ki, o
    real rowvector mbar
    n = rows(Xs)
    P = sum(kb)
    B = cols(taus)
    N = rows(info)
    Psi = J(n, P, .)
    G = J(P, P, 0)
    c0 = 0
    for (b = 1; b <= B; b = b + 1) {
        Xb = Xs[., (c0+1)..(c0+kb[b])]
        e = Es[., b]
        h = max((0.05, 1.06*sqrt(variance(e))*N^(-1/5)))
        Kw = normalden(e :/ h) :/ h
        glong = J(n, kb[b], 0)
        for (i = 1; i <= N; i = i + 1) {
            Ki = Kw[|info[i,1] \ info[i,2]|]
            fi = sum(Ki)
            if (fi > 1e-12) {
                glong[|info[i,1], 1 \ info[i,2], kb[b]|] = J(info[i,2] - info[i,1] + 1, 1, ///
                    cross(Ki, Xb[|info[i,1], 1 \ info[i,2], kb[b]|])/fi)
            }
        }
        Xt = Xb - glong
        // basis residuals are zero up to rounding: count them as e <= 0 (xtpqcs rule)
        Psi[., (c0+1)..(c0+kb[b])] = (taus[b] :- (e :<= 1e-8*(1 + max(abs(e))))) :* Xt
        Gb = cross(Xb, Kw, Xt)/n
        G[|c0+1, c0+1 \ c0+kb[b], c0+kb[b]|] = (Gb + Gb')/2
        c0 = c0 + kb[b]
    }
    o = order(tid, 1)
    iT = panelsetup(tid[o], 1)
    Tn = rows(iT)
    Mt = J(Tn, P, .)
    for (t = 1; t <= Tn; t = t + 1) {
        Mt[t, .] = mean(Psi[o[|iT[t,1] \ iT[t,2]|], .])
    }
    mbar = mean(Mt)
    Gi = invsym(G)
    if (hasmissing(Gi)) Gi = pinv(G)
    return(Gi*(cross(Mt :- mbar, Mt :- mbar)/Tn)*Gi'/Tn)
}

// positions kept in e(b) when the last ncsa exogenous columns are CSA nuisance terms
real rowvector _xpq_keepidx(real scalar K, real scalar p, real scalar m, ///
    real scalar rec, real scalar nq, real scalar ncsa)
{
    real rowvector keep
    real scalar k, g, c, pos, nk, lo, hi
    keep = J(1, 0, .)
    pos = 0
    lo = 1 + K*p + m - ncsa
    hi = 1 + K*p + m
    for (k = 1; k <= K; k = k + 1) {
        nk = _xpq_ncoef(K, p, m, k, rec, 1)
        for (g = 1; g <= nq; g = g + 1) {
            for (c = 1; c <= nk; c = c + 1) {
                pos = pos + 1
                if (c <= lo | c > hi) keep = keep, pos
            }
        }
    }
    return(keep)
}

// ---------------------------------------------------------------
// E4-E6. estimation driver
// ---------------------------------------------------------------
void _xpq_estimate(string scalar yv, string scalar lagv, string scalar wv, ///
    string scalar ivar, string scalar tvar, string scalar touse, string scalar qs, ///
    real scalar p, real scalar rec, string scalar est, string scalar bc, ///
    real scalar reps, string scalar vce, real scalar ncsa, ///
    string scalar nb, string scalar nV, string scalar nBu, string scalar nU, ///
    string scalar nT, string scalar nA)
{
    real matrix Y, L, W, info, Bu, E, Yi, Li, Wi, V, Bb, A, Zs, Es, Xr, Xt
    real colvector id, Tv, alpha, delta, e, ix, sl, tid
    real rowvector taus, b, kb, tb, keep
    real scalar N, K, nq, i, r, k, g, m, P, nk, tw

    _xpq_read(yv, lagv, wv, ivar, touse, Y, L, W, id, info)
    tid = _xpq_tindex(st_data(., tvar, touse))
    taus = _xpq_parse(qs)
    N = rows(info)
    K = cols(Y)
    m = cols(W)
    nq = cols(taus)
    Tv = info[., 2] - info[., 1] :+ 1
    tw = _xpq_twcode(est)

    if (est == "mg" | est == "mdg" | est == "cce") {
        P = 0
        for (k = 1; k <= K; k = k + 1) {
            P = P + nq*_xpq_ncoef(K, p, m, k, rec, 1)
        }
        keep = _xpq_keepidx(K, p, m, rec, nq, ncsa)
        Bu = J(N, P, .)
        for (i = 1; i <= N; i = i + 1) {
            Yi = Y[|info[i,1], 1 \ info[i,2], K|]
            Li = L[|info[i,1], 1 \ info[i,2], cols(L)|]
            if (m > 0) Wi = W[|info[i,1], 1 \ info[i,2], m|]
            else Wi = J(rows(Yi), 0, .)
            Bu[i, .] = _xpq_fitunit(Yi, Li, Wi, taus, rec, E)
        }
        Bu = Bu[., keep]
        P = cols(keep)
        if (N == 1) {
            // single unit: WKM joint covariance (C-M QVAR_Cov.m); posterior
            // covariance (bayes) or sieve sandwich (sqvar) from the fit just made
            b = Bu
            if (_xpq_meth() == "qr") V = _xpq_unitcov(Y, L, W, taus, rec)
            else V = _xpq_mcov(J(0, 0, .), J(0, 0, .), J(1, 0, .), J(1, 0, .))
            V = V[keep, keep]
        }
        else if (est == "mdg") {
            b = _xpq_colmedian(Bu)
            Bb = J(reps, P, .)
            for (r = 1; r <= reps; r = r + 1) {
                ix = ceil(N*runiform(N, 1))
                Bb[r, .] = _xpq_colmedian(Bu[ix, .])
            }
            V = variance(Bb)
        }
        else {
            b = mean(Bu)
            V = variance(Bu)/N
        }
        A = J(0, 1, .)
    }
    else {
        // pooled FE-QR (one-way or two-way): one equation x quantile at a time
        kb = J(1, 0, .)
        b = J(1, 0, .)
        A = J(N, 0, .)
        Zs = J(rows(Y), 0, .)
        Xr = J(rows(Y), 0, .)
        Es = J(rows(Y), 0, .)
        tb = J(1, 0, .)
        _xpq_ifereset()
        for (k = 1; k <= K; k = k + 1) {
            Xt = _xpq_X(Y, L, W, k, rec, 0)
            nk = cols(Xt)
            _xpq_ifsetr(k)
            for (g = 1; g <= nq; g = g + 1) {
                sl = _xpq_pfit(Xt, Y[., k], info, tid, tw, taus[g], alpha, delta, e)
                if (bc == "spj") {
                    if (tw == 1) sl = _xpq_spjtw(Xt, Y[., k], id, tid, taus[g], sl)
                    else if (tw == 2) sl = _xpq_spjife(Xt, Y[., k], id, tid, taus[g], _xpq_ifrc(), sl)
                    else sl = _xpq_spj(Xt, Y[., k], info, taus[g], sl, alpha)
                }
                b = b, sl'
                A = A, alpha
                if (tw == 1) Zs = Zs, _xpq_xtilde2(Xt, e, taus[g], info, tid)
                else if (tw == 0) Zs = Zs, _xpq_xtilde(Xt, e, taus[g], info)
                Xr = Xr, Xt
                Es = Es, e
                tb = tb, taus[g]
                kb = kb, nk
            }
        }
        if (vce == "boot") V = _xpq_gpxboot(Y, L, W, info, taus, rec, reps)
        else if (tw == 2) V = _xpq_ifecov(kb :+ 1, 1)
        else if (vce == "cs") V = _xpq_cscov(Xr, Es, tb, kb, info, tid)
        else V = _xpq_jointcov(Zs, Es, tb, kb)
        Bu = b
    }
    st_matrix(nb, b)
    st_matrix(nV, (V + V')/2)
    st_matrix(nBu, Bu)
    st_matrix(nU, id[info[., 1]])
    st_matrix(nT, Tv)
    st_matrix(nA, A)
}

// split-panel jackknife (Dhaene-Jochmans 2015): 2 b - (b_1 + b_2)/2, time halves
real colvector _xpq_spj(real matrix X, real colvector y, real matrix info, ///
    real scalar tau, real colvector b, real colvector alpha)
{
    real scalar N, i, T, h
    real matrix i1, i2
    real colvector s1, s2, a1, a2, e1, e2, sel1, sel2
    N = rows(info)
    sel1 = J(0, 1, .)
    sel2 = J(0, 1, .)
    i1 = J(N, 2, .)
    i2 = J(N, 2, .)
    for (i = 1; i <= N; i = i + 1) {
        T = info[i,2] - info[i,1] + 1
        h = floor(T/2)
        sel1 = sel1 \ (info[i,1]::(info[i,1]+h-1))
        sel2 = sel2 \ ((info[i,1]+h)::info[i,2])
    }
    i1 = panelsetup(_xpq_rowid(info, 1), 1)
    i2 = panelsetup(_xpq_rowid(info, 2), 1)
    s1 = _xpq_fefit(X[sel1, .], y[sel1], i1, tau, a1, e1)
    s2 = _xpq_fefit(X[sel2, .], y[sel2], i2, tau, a2, e2)
    alpha = 2*alpha - (a1 + a2)/2
    return(2*b - (s1 + s2)/2)
}

real colvector _xpq_rowid(real matrix info, real scalar half)
{
    real scalar i, T, h
    real colvector id
    id = J(0, 1, .)
    for (i = 1; i <= rows(info); i = i + 1) {
        T = info[i,2] - info[i,1] + 1
        h = floor(T/2)
        if (half == 1) id = id \ J(h, 1, i)
        else id = id \ J(T - h, 1, i)
    }
    return(id)
}

// joint covariance for a single unit (all equations x quantiles)
real matrix _xpq_unitcov(real matrix Y, real matrix L, real matrix W, ///
    real rowvector taus, real scalar rec)
{
    real scalar K, nq, k, g
    real matrix X, Zs, Es
    real colvector b
    real rowvector kb, tb
    if (_xpq_meth() != "qr") {
        (void) _xpq_fitunit(Y, L, W, taus, rec, Es)
        return(_xpq_mcov(J(0, 0, .), J(0, 0, .), J(1, 0, .), J(1, 0, .)))
    }
    K = cols(Y)
    nq = cols(taus)
    Zs = J(rows(Y), 0, .)
    Es = J(rows(Y), 0, .)
    kb = J(1, 0, .)
    tb = J(1, 0, .)
    for (k = 1; k <= K; k = k + 1) {
        X = _xpq_X(Y, L, W, k, rec, 1)
        for (g = 1; g <= nq; g = g + 1) {
            b = _xpq_rq(X, Y[., k], taus[g])
            Zs = Zs, X
            Es = Es, (Y[., k] - X*b)
            kb = kb, cols(X)
            tb = tb, taus[g]
        }
    }
    return(_xpq_jointcov(Zs, Es, tb, kb))
}

// Wald test of b[i1] = b[i2]
void _xpq_wald(string scalar nb, string scalar nV, string scalar s1, string scalar s2, ///
    string scalar nR, real scalar row)
{
    real rowvector b, i1, i2
    real matrix V, R, Vd
    real colvector d
    real scalar W, df
    b = st_matrix(nb)
    V = st_matrix(nV)
    i1 = _xpq_parse(s1)
    i2 = _xpq_parse(s2)
    d = (b[i1] - b[i2])'
    Vd = V[i1, i1] + V[i2, i2] - V[i1, i2] - V[i2, i1]
    W = d' * invsym(Vd) * d
    df = rank(Vd)
    R = st_matrix(nR)
    R[row, 1] = W
    R[row, 2] = df
    R[row, 3] = chi2tail(df, W)
    st_matrix(nR, R)
}

// ---------------------------------------------------------------
// I1. QIRF propagation: Bl = [B1,...,Bp] (K x Kp), s impact (K x 1)
// ---------------------------------------------------------------
real matrix _xpq_propagate(real matrix Bl, real colvector s, real scalar H)
{
    real scalar K, p, h, l
    real matrix R
    K = rows(Bl)
    p = cols(Bl)/K
    R = J(K, H+1, 0)
    R[., 1] = s
    for (h = 1; h <= H; h = h + 1) {
        for (l = 1; l <= p; l = l + 1) {
            if (h - l >= 0) {
                R[., h+1] = R[., h+1] + Bl[., ((l-1)*K+1)..(l*K)] * R[., h-l+1]
            }
        }
    }
    return(R)
}

// coefficient store: Cst[g, block of eq k]; blocks = cumulative offsets
// returns A0 (K x K), Al (K x Kp), om (K x 1) for path rows gk (1 x K)
void _xpq_unpack(real matrix Cst, real rowvector off, real rowvector gk, real scalar K, ///
    real scalar p, real scalar m, real scalar rec, real scalar cons, ///
    real matrix A0, real matrix Al, real colvector om)
{
    external real rowvector XPQ_WBAR
    real scalar k, c
    real rowvector bk
    A0 = J(K, K, 0)
    Al = J(K, K*p, 0)
    om = J(K, 1, 0)
    for (k = 1; k <= K; k = k + 1) {
        bk = Cst[gk[k], (off[k]+1)..off[k+1]]
        c = 0
        if (cons) {
            om[k] = bk[1]
            c = 1
        }
        // exogenous terms (and CSA under cce) enter at the values in XPQ_WBAR
        if (m > 0) {
            if (cols(XPQ_WBAR) == m) {
                om[k] = om[k] + bk[(c+K*p+1)..(c+K*p+m)]*XPQ_WBAR'
            }
        }
        Al[k, .] = bk[(c+1)..(c+K*p)]
        if (rec & k > 1) A0[k, 1..(k-1)] = bk[(c+K*p+m+1)..(c+K*p+m+k-1)]
    }
}

// I3. exact moments of the random-coefficient representation (C-M C_matrix.m,
//     with the uniform draw over the grid replaced by exact enumeration)
void _xpq_cmmoments(real matrix Cst, real rowvector off, real colvector grows, ///
    real scalar K, real scalar p, real scalar m, real matrix Vnu, real matrix muB)
{
    real scalar G, k, g, j, l
    real colvector Eom, mnu, Eom2, om
    real matrix Ea0, EA, Eoma0, S, Ek, A0, Al
    real rowvector gk
    G = rows(grows)
    // grid averages per equation
    Eom = J(K, 1, 0)
    Eom2 = J(K, 1, 0)
    Ea0 = J(K, K, 0)
    EA = J(K, K*p, 0)
    Eoma0 = J(K, K, 0)
    muB = J(K, K*p, 0)
    S = J(K, K, 0)
    mnu = J(K, 1, 0)
    for (k = 1; k <= K; k = k + 1) {
        Ek = J(K, K, 0)
        for (g = 1; g <= G; g = g + 1) {
            gk = J(1, K, grows[g])
            _xpq_unpack(Cst, off, gk, K, p, m, 1, 1, A0, Al, om)
            Eom[k] = Eom[k] + om[k]/G
            Eom2[k] = Eom2[k] + om[k]^2/G
            Ea0[k, .] = Ea0[k, .] + A0[k, .]/G
            EA[k, .] = EA[k, .] + Al[k, .]/G
            Eoma0[k, .] = Eoma0[k, .] + om[k]*A0[k, .]/G
            Ek = Ek + A0[k, .]'*A0[k, .]/G
        }
        // recursion (theta_k independent of theta_1..theta_{k-1})
        mnu[k] = Eom[k]
        muB[k, .] = EA[k, .]
        for (j = 1; j < k; j = j + 1) {
            mnu[k] = mnu[k] + Ea0[k, j]*mnu[j]
            muB[k, .] = muB[k, .] + Ea0[k, j]*muB[j, .]
        }
        for (l = 1; l < k; l = l + 1) {
            S[k, l] = Eom[k]*mnu[l]
            for (j = 1; j < k; j = j + 1) {
                S[k, l] = S[k, l] + Ea0[k, j]*S[j, l]
            }
            S[l, k] = S[k, l]
        }
        S[k, k] = Eom2[k]
        for (j = 1; j < k; j = j + 1) {
            S[k, k] = S[k, k] + 2*Eoma0[k, j]*mnu[j]
            for (l = 1; l < k; l = l + 1) {
                S[k, k] = S[k, k] + Ek[j, l]*S[j, l]
            }
        }
    }
    Vnu = S - mnu*mnu'
}

// the QIRF of one unit as a function of the coefficient store
//   id: 1 coexceed, 2 cm, 3 cmlr, 4 ols, 5 recursive
//   Pimp: fixed impact matrix for coexceed / ols
real matrix _xpq_qirf(real matrix Cst, real rowvector off, real rowvector gk, ///
    real colvector grows, real scalar K, real scalar p, real scalar m, ///
    real scalar id, real matrix Pimp, real scalar j, real scalar H, ///
    real scalar ssmode, real scalar ssval, real scalar sdj)
{
    real matrix A0, Al, Bl, IA, C, Vnu, muB, Mlr, Pc, R
    real colvector om, s
    real scalar rec, l, sc
    rec = (id == 2 | id == 3 | id == 5)
    _xpq_unpack(Cst, off, gk, K, p, m, rec, 1, A0, Al, om)
    IA = luinv(I(K) - A0)
    Bl = IA*Al
    if (id == 1 | id == 4) {
        s = Pimp[., j]
    }
    else if (id == 5) {
        s = IA[., j]
    }
    else {
        _xpq_cmmoments(Cst, off, grows, K, p, m, Vnu, muB)
        C = cholesky((Vnu + Vnu')/2)
        if (id == 3) {
            Mlr = I(K)
            for (l = 1; l <= p; l = l + 1) {
                Mlr = Mlr - muB[., ((l-1)*K+1)..(l*K)]
            }
            Pc = cholesky(luinv(Mlr)*Vnu*luinv(Mlr)')
            C = Mlr*Pc
        }
        s = C[., j]
    }
    sc = 1
    if (ssmode == 1) sc = sdj/s[j]
    if (ssmode == 2) sc = ssval/s[j]
    R = _xpq_propagate(Bl, s*sc, H)
    return(R)
}

// impact matrices that are held fixed in the delta method
real matrix _xpq_coexceed(real matrix Ep, real rowvector th, string scalar dens)
{
    real scalar K, k
    real matrix Ps
    K = cols(Ep)
    Ps = J(rows(Ep), K, .)
    for (k = 1; k <= K; k = k + 1) {
        Ps[., k] = (th[k] :- (Ep[., k] :< 0)) / _xpq_f0(Ep[., k], th[k], dens)
    }
    return(cholesky(cross(Ps, Ps)/rows(Ps)))
}

real matrix _xpq_olschol(real matrix Y, real matrix L, real matrix W)
{
    real matrix X, B, U
    X = J(rows(Y), 1, 1), L
    if (cols(W) > 0) X = X, W
    B = qrsolve(X, Y)
    U = Y - X*B
    return(cholesky(cross(U, U)/(rows(U) - cols(X))))
}

// ---------------------------------------------------------------
// IRF driver
// ---------------------------------------------------------------
void _xpq_irf(string scalar yv, string scalar lagv, string scalar wv, ///
    string scalar ivar, string scalar tvar, string scalar touse, real scalar p, ///
    string scalar est, string scalar bc, string scalar vce, real scalar j, ///
    string scalar ths, real scalar H, ///
    string scalar ident, real scalar ssmode, real scalar ssval, string scalar grs, ///
    string scalar agg, real scalar lev, real scalar reps, real scalar dounit, ///
    real scalar dobands, string scalar dens, real scalar step, ///
    string scalar nG, string scalar nGL, string scalar nGH, string scalar nDL, ///
    string scalar nDH, string scalar nUR, string scalar nUS)
{
    external real rowvector XPQ_WBAR
    external real matrix XPQ_RDRAW
    real matrix Y, L, W, info, Yi, Li, Wi, UR, US, R, Rse, Gm, GL, GH, DL, DH, Bb
    real colvector id, tid, ix
    real rowvector th, grid, rw, sw
    real scalar N, K, m, i, idn, z, r, k

    XPQ_WBAR = J(1, 0, .)
    _xpq_read(yv, lagv, wv, ivar, touse, Y, L, W, id, info)
    tid = _xpq_tindex(st_data(., tvar, touse))
    th = _xpq_parse(ths)
    grid = _xpq_parse(grs)
    K = cols(Y)
    m = cols(W)
    N = rows(info)
    idn = 1
    if (ident == "cm") idn = 2
    if (ident == "cmlr") idn = 3
    if (ident == "ols") idn = 4
    if (ident == "recursive") idn = 5
    z = invnormal(1 - (1 - lev/100)/2)

    if (est == "fe" | est == "twfe" | est == "ife") {
        R = _xpq_irf_fe(Y, L, W, info, id, tid, _xpq_twcode(est), vce, p, bc, j, th, grid, ///
            H, idn, ssmode, ssval, dounit, dens, step, Rse)
        UR = rowshape(R, 1)
        US = rowshape(Rse, 1)
        Gm = R'
        GL = Gm - z*Rse'
        GH = Gm + z*Rse'
        DL = Gm
        DH = Gm
    }
    else {
        UR = J(N, K*(H+1), .)
        US = J(N, K*(H+1), .)
        for (i = 1; i <= N; i = i + 1) {
            Yi = Y[|info[i,1], 1 \ info[i,2], K|]
            Li = L[|info[i,1], 1 \ info[i,2], cols(L)|]
            if (m > 0) Wi = W[|info[i,1], 1 \ info[i,2], m|]
            else Wi = J(rows(Yi), 0, .)
            if (_xpq_lp()) {
                R = _xpq_irf_unit(Yi, Li, Wi, p, j, th, grid, 0, idn, ssmode, ssval, ///
                    0, dens, step, Rse)
                R = _xpq_lpunit(Yi, Li, Wi, tid[|info[i,1] \ info[i,2]|], p, R[., 1], th, H, Rse)
            }
            else {
                R = _xpq_irf_unit(Yi, Li, Wi, p, j, th, grid, H, idn, ssmode, ssval, ///
                    dounit, dens, step, Rse)
            }
            UR[i, .] = rowshape(R, 1)
            if (dounit) US[i, .] = rowshape(Rse, 1)
        }
        // aggregation across units
        if (agg == "mean") {
            rw = mean(UR)
        }
        else {
            rw = _xpq_colmedian(UR)
        }
        if (N > 1) sw = sqrt(colsum((UR :- mean(UR)):^2)/(N - 1))
        else sw = J(1, cols(UR), 0)
        Gm = rowshape(rw, K)'
        DL = rowshape(rw - sw, K)'
        DH = rowshape(rw + sw, K)'
        if (N == 1) {
            GL = rowshape(rw - z*US[1, .], K)'
            GH = rowshape(rw + z*US[1, .], K)'
            if (_xpq_meth() == "bayes" & dounit & !_xpq_lp()) {
                // posterior percentile bands (BSQVAR S4_QIRF.m)
                GL = rowshape(_xpq_colpct(XPQ_RDRAW, (1 - lev/100)/2), K)'
                GH = rowshape(_xpq_colpct(XPQ_RDRAW, 1 - (1 - lev/100)/2), K)'
            }
        }
        else if (agg == "mean") {
            GL = rowshape(rw - z*sw/sqrt(N), K)'
            GH = rowshape(rw + z*sw/sqrt(N), K)'
        }
        else {
            Bb = J(reps, cols(UR), .)
            for (r = 1; r <= reps; r = r + 1) {
                ix = ceil(N*runiform(N, 1))
                Bb[r, .] = _xpq_colmedian(UR[ix, .])
            }
            GL = J(1, cols(UR), .)
            GH = J(1, cols(UR), .)
            for (k = 1; k <= cols(UR); k = k + 1) {
                GL[k] = _xpq_quantile(Bb[., k], (1 - lev/100)/2)
                GH[k] = _xpq_quantile(Bb[., k], 1 - (1 - lev/100)/2)
            }
            GL = rowshape(GL, K)'
            GH = rowshape(GH, K)'
        }
    }
    if (!dobands) {
        GL = J(rows(Gm), cols(Gm), .)
        GH = GL
    }
    XPQ_WBAR = J(1, 0, .)
    st_matrix(nG, Gm)
    st_matrix(nGL, GL)
    st_matrix(nGH, GH)
    st_matrix(nDL, DL)
    st_matrix(nDH, DH)
    st_matrix(nUR, UR)
    st_matrix(nUS, US)
}

// quantile list used by a unit/pooled QIRF: path quantiles first, then the grid
//   returns the store rows of the path (gk) and of the grid (grows)
real rowvector _xpq_qlist(real rowvector th, real rowvector grid, real scalar idn, ///
    real rowvector gk, real colvector grows)
{
    real rowvector ql
    real scalar k, g, f, K
    K = cols(th)
    ql = J(1, 0, .)
    gk = J(1, K, .)
    if (idn == 2 | idn == 3) {
        ql = grid
        grows = (1::cols(grid))
    }
    else {
        grows = J(0, 1, .)
    }
    for (k = 1; k <= K; k = k + 1) {
        f = 0
        for (g = 1; g <= cols(ql); g = g + 1) {
            if (abs(ql[g] - th[k]) < 1e-9) f = g
        }
        if (f == 0) {
            ql = ql, th[k]
            f = cols(ql)
        }
        gk[k] = f
    }
    return(ql)
}

// fit the store: Cst[g, eq block] for all quantiles in ql; residuals and
// regressors kept for the joint covariance
real matrix _xpq_store(real matrix Y, real matrix L, real matrix W, real rowvector ql, ///
    real scalar rec, real rowvector off, real matrix Zs, real matrix Es, ///
    real rowvector tb, real rowvector kb, real matrix Epath, real rowvector gk)
{
    real scalar K, G, k, g, nk
    real matrix X, Cst, B, Ek
    K = cols(Y)
    G = cols(ql)
    off = J(1, K+1, 0)
    for (k = 1; k <= K; k = k + 1) {
        off[k+1] = off[k] + cols(_xpq_X(Y, L, W, k, rec, 1))
    }
    Cst = J(G, off[K+1], 0)
    Zs = J(rows(Y), 0, .)
    Es = J(rows(Y), 0, .)
    tb = J(1, 0, .)
    kb = J(1, 0, .)
    Epath = J(rows(Y), K, .)
    _xpq_mreset()
    for (k = 1; k <= K; k = k + 1) {
        X = _xpq_X(Y, L, W, k, rec, 1)
        nk = cols(X)
        B = _xpq_fiteq(Y, L, W, k, rec, ql, Ek)
        for (g = 1; g <= G; g = g + 1) {
            Cst[g, (off[k]+1)..off[k+1]] = B[g, .]
            Zs = Zs, X
            Es = Es, Ek[., g]
            tb = tb, ql[g]
            kb = kb, nk
            if (g == gk[k]) Epath[., k] = Ek[., g]
        }
    }
    return(Cst)
}

real matrix _xpq_irf_unit(real matrix Y, real matrix L, real matrix W, real scalar p, ///
    real scalar j, real rowvector th, real rowvector grid, real scalar H, ///
    real scalar idn, real scalar ssmode, real scalar ssval, real scalar dounit, ///
    string scalar dens, real scalar step, real matrix Rse)
{
    external real rowvector XPQ_WBAR
    external real matrix XPQ_DRW, XPQ_RDRAW
    real scalar K, m, rec, sdj, r
    real colvector dix
    real rowvector ql, gk, off, tb, kb
    real colvector grows
    real matrix Cst, Zs, Es, Epath, Pimp, R, V
    K = cols(Y)
    m = cols(W)
    XPQ_WBAR = J(1, 0, .)
    if (m > 0) XPQ_WBAR = mean(W)
    rec = (idn == 2 | idn == 3 | idn == 5)
    ql = _xpq_qlist(th, grid, idn, gk, grows)
    Cst = _xpq_store(Y, L, W, ql, rec, off, Zs, Es, tb, kb, Epath, gk)
    Pimp = J(K, K, 0)
    if (idn == 1) Pimp = _xpq_coexceed(Epath, th, dens)
    if (idn == 4) Pimp = _xpq_olschol(Y, L, W)
    sdj = sqrt(variance(Y[., j]))
    R = _xpq_qirf(Cst, off, gk, grows, K, p, m, idn, Pimp, j, H, ssmode, ssval, sdj)
    Rse = J(K, H+1, .)
    XPQ_RDRAW = J(0, 0, .)
    if (dounit) {
        if (_xpq_meth() == "bayes") {
            // QIRF at every kept posterior draw (BSQVAR S4_QIRF.m)
            dix = _xpq_drawidx(rows(XPQ_DRW), 1000)
            XPQ_RDRAW = J(rows(dix), K*(H+1), .)
            for (r = 1; r <= rows(dix); r = r + 1) {
                XPQ_RDRAW[r, .] = rowshape(_xpq_qirf(_xpq_drawcst(XPQ_DRW[dix[r], .], off, rows(Cst)), ///
                    off, gk, grows, K, p, m, idn, Pimp, j, H, ssmode, ssval, sdj), 1)
            }
            Rse = rowshape(sqrt(diagonal(variance(XPQ_RDRAW)))', K)
        }
        else {
            V = _xpq_mcov(Zs, Es, tb, kb)
            Rse = _xpq_delta(Cst, off, gk, grows, K, p, m, idn, Pimp, j, H, ssmode, ssval, ///
                sdj, V, step)
        }
    }
    return(R)
}

// I5. delta method: numerical derivatives of vec(QIRF) wrt every stored coefficient
real matrix _xpq_delta(real matrix Cst, real rowvector off, real rowvector gk, ///
    real colvector grows, real scalar K, real scalar p, real scalar m, real scalar idn, ///
    real matrix Pimp, real scalar j, real scalar H, real scalar ssmode, real scalar ssval, ///
    real scalar sdj, real matrix V, real scalar step)
{
    real scalar G, k, g, c, par, np
    real matrix D, Cp, Cm, Rp, Rm
    real colvector se
    G = rows(Cst)
    np = 0
    for (k = 1; k <= K; k = k + 1) {
        np = np + G*(off[k+1] - off[k])
    }
    D = J(K*(H+1), np, 0)
    par = 0
    // parameter order = equation outer, quantile inner, coefficient innermost (as V)
    for (k = 1; k <= K; k = k + 1) {
        for (g = 1; g <= G; g = g + 1) {
            for (c = off[k] + 1; c <= off[k+1]; c = c + 1) {
                par = par + 1
                Cp = Cst
                Cm = Cst
                Cp[g, c] = Cp[g, c] + step
                Cm[g, c] = Cm[g, c] - step
                Rp = _xpq_qirf(Cp, off, gk, grows, K, p, m, idn, Pimp, j, H, ssmode, ssval, sdj)
                Rm = _xpq_qirf(Cm, off, gk, grows, K, p, m, idn, Pimp, j, H, ssmode, ssval, sdj)
                D[., par] = vec((Rp - Rm)'/(2*step))
            }
        }
    }
    se = sqrt(diagonal(D*V*D'))
    return(rowshape(se, K))
}

// pooled (one- or two-way) FE store: Cst[g, eq block] = [intercept slot, slopes]
//   intercept slot = mean unit effect (+ mean time effect); AU[(k-1)G+g, i] = unit effects
real matrix _xpq_festore(real matrix Y, real matrix L, real matrix W, real matrix info, ///
    real colvector id, real colvector tid, real scalar tw, string scalar bc, ///
    real rowvector ql, real scalar rec, real rowvector gk, real rowvector off, ///
    real matrix Zs, real matrix Xr, real matrix Es, real rowvector tb, real rowvector kb, ///
    real matrix Epath, real matrix AU)
{
    real scalar K, G, k, g, nk
    real colvector sl, alpha, delta, e
    real matrix X, Cst
    K = cols(Y)
    G = cols(ql)
    off = J(1, K+1, 0)
    for (k = 1; k <= K; k = k + 1) {
        off[k+1] = off[k] + 1 + cols(_xpq_X(Y, L, W, k, rec, 0))
    }
    Cst = J(G, off[K+1], 0)
    Zs = J(rows(Y), 0, .)
    Xr = J(rows(Y), 0, .)
    Es = J(rows(Y), 0, .)
    tb = J(1, 0, .)
    kb = J(1, 0, .)
    Epath = J(rows(Y), K, .)
    AU = J(G*K, rows(info), .)
    _xpq_ifereset()
    for (k = 1; k <= K; k = k + 1) {
        X = _xpq_X(Y, L, W, k, rec, 0)
        nk = cols(X)
        _xpq_ifsetr(k)
        for (g = 1; g <= G; g = g + 1) {
            sl = _xpq_pfit(X, Y[., k], info, tid, tw, ql[g], alpha, delta, e)
            if (bc == "spj") {
                if (tw == 1) sl = _xpq_spjtw(X, Y[., k], id, tid, ql[g], sl)
                else if (tw == 2) sl = _xpq_spjife(X, Y[., k], id, tid, ql[g], _xpq_ifrc(), sl)
                else sl = _xpq_spj(X, Y[., k], info, ql[g], sl, alpha)
            }
            Cst[g, (off[k]+1)..off[k+1]] = mean(alpha) + mean(delta), sl'
            AU[(k-1)*G + g, .] = alpha'
            if (tw == 1) Zs = Zs, (J(rows(X), 1, 0), _xpq_xtilde2(X, e, ql[g], info, tid))
            else if (tw == 0) Zs = Zs, (J(rows(X), 1, 0), _xpq_xtilde(X, e, ql[g], info))
            Xr = Xr, (J(rows(X), 1, 0), X)
            Es = Es, e
            tb = tb, ql[g]
            kb = kb, nk + 1
            if (g == gk[k]) Epath[., k] = e
        }
    }
    return(Cst)
}

// pooled fixed-effects QIRF
real matrix _xpq_irf_fe(real matrix Y, real matrix L, real matrix W, real matrix info, ///
    real colvector id, real colvector tid, real scalar tw, string scalar vce, ///
    real scalar p, string scalar bc, real scalar j, real rowvector th, real rowvector grid, ///
    real scalar H, real scalar idn, real scalar ssmode, real scalar ssval, ///
    real scalar dounit, string scalar dens, real scalar step, real matrix Rse)
{
    external real rowvector XPQ_WBAR
    real scalar K, m, rec, sdj, i, k
    real rowvector ql, gk, off, tb, kb
    real colvector grows
    real matrix Cst, Zs, Xr, Es, Epath, Pimp, R, V, X, U, Yd, AU, o, iT
    K = cols(Y)
    m = cols(W)
    XPQ_WBAR = J(1, 0, .)
    if (m > 0) XPQ_WBAR = mean(W)
    rec = (idn == 2 | idn == 3 | idn == 5)
    ql = _xpq_qlist(th, grid, idn, gk, grows)
    Cst = _xpq_festore(Y, L, W, info, id, tid, tw, bc, ql, rec, gk, off, Zs, Xr, Es, tb, kb, ///
        Epath, AU)
    Pimp = J(K, K, 0)
    if (idn == 1) Pimp = _xpq_coexceed(Epath, th, dens)
    if (idn == 4) {
        // pooled within-OLS VAR residual covariance (unit, and time under twfe, demeaned)
        X = L
        if (m > 0) X = X, W
        Yd = Y
        for (i = 1; i <= rows(info); i = i + 1) {
            X[|info[i,1], 1 \ info[i,2], cols(X)|] = X[|info[i,1], 1 \ info[i,2], cols(X)|] :- mean(X[|info[i,1], 1 \ info[i,2], cols(X)|])
            Yd[|info[i,1], 1 \ info[i,2], K|] = Yd[|info[i,1], 1 \ info[i,2], K|] :- mean(Yd[|info[i,1], 1 \ info[i,2], K|])
        }
        if (tw == 1) {
            X = X, _xpq_tdum(tid)
        }
        U = Yd - X*qrsolve(X, Yd)
        Pimp = cholesky(cross(U, U)/(rows(U) - cols(X) - rows(info)))
    }
    sdj = sqrt(variance(Y[., j]))
    R = _xpq_qirf(Cst, off, gk, grows, K, p, m, idn, Pimp, j, H, ssmode, ssval, sdj)
    Rse = J(K, H+1, .)
    if (dounit) {
        if (tw == 2) V = _xpq_ifecov(kb, 0)
        else if (vce == "cs") V = _xpq_cscov(Xr, Es, tb, kb, info, tid)
        else V = _xpq_jointcov(Zs, Es, tb, kb)
        // intercept rows/cols of V are zero: the mean effect is held fixed
        Rse = _xpq_delta(Cst, off, gk, grows, K, p, m, idn, Pimp, j, H, ssmode, ssval, ///
            sdj, V, step)
    }
    return(R)
}

// ---------------------------------------------------------------
// TESTS
// ---------------------------------------------------------------
// residuals of every equation x quantile (unit-by-unit or pooled FE)
real matrix _xpq_allres(real matrix Y, real matrix L, real matrix W, real matrix info, ///
    real rowvector taus, real scalar rec, string scalar est, real colvector tid)
{
    real scalar N, K, m, i, k, g, c
    real matrix E, Ei, Yi, Li, Wi, X
    real colvector alpha, delta, e, sl
    N = rows(info)
    K = cols(Y)
    m = cols(W)
    E = J(rows(Y), K*cols(taus), .)
    if (est == "fe" | est == "twfe" | est == "ife") {
        c = 0
        _xpq_ifereset()
        for (k = 1; k <= K; k = k + 1) {
            X = _xpq_X(Y, L, W, k, rec, 0)
            _xpq_ifsetr(k)
            for (g = 1; g <= cols(taus); g = g + 1) {
                c = c + 1
                sl = _xpq_pfit(X, Y[., k], info, tid, _xpq_twcode(est), taus[g], alpha, delta, e)
                E[., c] = e
            }
        }
        return(E)
    }
    for (i = 1; i <= N; i = i + 1) {
        Yi = Y[|info[i,1], 1 \ info[i,2], K|]
        Li = L[|info[i,1], 1 \ info[i,2], cols(L)|]
        if (m > 0) Wi = W[|info[i,1], 1 \ info[i,2], m|]
        else Wi = J(rows(Yi), 0, .)
        (void) _xpq_fitunit(Yi, Li, Wi, taus, rec, Ei)
        E[|info[i,1], 1 \ info[i,2], cols(E)|] = Ei
    }
    return(E)
}

// Pesaran (2015) CD with unit-pair overlapping periods
void _xpq_test_cd(string scalar yv, string scalar lagv, string scalar wv, ///
    string scalar ivar, string scalar touse, string scalar qs, real scalar p, ///
    real scalar rec, string scalar est, real scalar scores, string scalar nR)
{
    real matrix Y, L, W, info, E, R, tv
    real colvector id, t, ei, ej, ti, tj, a, b
    real rowvector taus
    real scalar N, c, i, jj, s, np, rs, Tij, rho, cd
    string scalar tvar
    _xpq_read(yv, lagv, wv, ivar, touse, Y, L, W, id, info)
    tvar = st_global("e(tvar)")
    t = st_data(., tvar, touse)
    taus = _xpq_parse(qs)
    N = rows(info)
    E = _xpq_allres(Y, L, W, info, taus, rec, est, _xpq_tindex(t))
    R = J(cols(E), 4, .)
    for (c = 1; c <= cols(E); c = c + 1) {
        if (scores) {
            E[., c] = taus[mod(c - 1, cols(taus)) + 1] :- (E[., c] :< 0)
        }
        s = 0
        np = 0
        rs = 0
        for (i = 1; i < N; i = i + 1) {
            for (jj = i + 1; jj <= N; jj = jj + 1) {
                ti = t[|info[i,1] \ info[i,2]|]
                tj = t[|info[jj,1] \ info[jj,2]|]
                ei = E[|info[i,1], c \ info[i,2], c|]
                ej = E[|info[jj,1], c \ info[jj,2], c|]
                _xpq_overlap(ti, ei, tj, ej, a, b)
                Tij = rows(a)
                if (Tij >= 3) {
                    rho = _xpq_corr(a, b)
                    if (rho < .) {
                        s = s + sqrt(Tij)*rho
                        rs = rs + rho
                        np = np + 1
                    }
                }
            }
        }
        if (np > 0) {
            cd = sqrt(1/np)*s
            R[c, .] = (cd, 2*normal(-abs(cd)), rs/np, np)
        }
    }
    st_matrix(nR, R)
}

void _xpq_overlap(real colvector ti, real colvector ei, real colvector tj, ///
    real colvector ej, real colvector a, real colvector b)
{
    real scalar r, s
    a = J(0, 1, .)
    b = J(0, 1, .)
    r = 1
    s = 1
    while (r <= rows(ti)) {
        if (s > rows(tj)) break
        if (ti[r] == tj[s]) {
            a = a \ ei[r]
            b = b \ ej[s]
            r = r + 1
            s = s + 1
        }
        else if (ti[r] < tj[s]) {
            r = r + 1
        }
        else {
            s = s + 1
        }
    }
}

real scalar _xpq_corr(real colvector a, real colvector b)
{
    real scalar va, vb
    va = variance(a)
    vb = variance(b)
    if (va <= 0 | vb <= 0) return(.)
    return(((a :- mean(a))'(b :- mean(b)))/(rows(a) - 1)/sqrt(va*vb))
}

// Swamy-type homogeneity: S = sum_i (b_i - b_w)' V_i^-1 (b_i - b_w), slopes only
void _xpq_test_hom(string scalar yv, string scalar lagv, string scalar wv, ///
    string scalar ivar, string scalar touse, string scalar qs, real scalar p, ///
    real scalar rec, real scalar ncsa, string scalar nR)
{
    real matrix Y, L, W, info, R, X, Yi, Li, Wi, Vi, Bi, Vinv, Sw
    real colvector id, b, e, bw, d
    real rowvector taus, sx
    real scalar N, K, m, k, g, i, c, S, df, kk, Dl, nk, q
    pointer(real matrix) colvector Vp
    _xpq_read(yv, lagv, wv, ivar, touse, Y, L, W, id, info)
    taus = _xpq_parse(qs)
    N = rows(info)
    K = cols(Y)
    m = cols(W)
    R = J(K*cols(taus), 5, .)
    c = 0
    for (k = 1; k <= K; k = k + 1) {
        for (g = 1; g <= cols(taus); g = g + 1) {
            c = c + 1
            // slopes tested: lags, own exogenous terms, contemporaneous terms (not CSA)
            nk = _xpq_ncoef(K, p, m, k, rec, 1)
            sx = J(1, 0, .)
            for (q = 2; q <= nk; q = q + 1) {
                if (q <= 1 + K*p + m - ncsa | q > 1 + K*p + m) sx = sx, q
            }
            kk = cols(sx)
            Bi = J(N, kk, .)
            Vp = J(N, 1, NULL)
            Sw = J(kk, kk, 0)
            bw = J(kk, 1, 0)
            for (i = 1; i <= N; i = i + 1) {
                Yi = Y[|info[i,1], 1 \ info[i,2], K|]
                Li = L[|info[i,1], 1 \ info[i,2], cols(L)|]
                if (m > 0) Wi = W[|info[i,1], 1 \ info[i,2], m|]
                else Wi = J(rows(Yi), 0, .)
                X = _xpq_X(Yi, Li, Wi, k, rec, 1)
                b = _xpq_rq(X, Yi[., k], taus[g])
                e = Yi[., k] - X*b
                Vi = _xpq_jointcov(X, e, taus[g], cols(X))
                Vi = Vi[sx, sx]
                Vinv = invsym(Vi)
                Bi[i, .] = b[sx]'
                Vp[i] = &(Vinv[., .])
                Sw = Sw + Vinv
                bw = bw + Vinv*b[sx]
            }
            bw = invsym(Sw)*bw
            S = 0
            for (i = 1; i <= N; i = i + 1) {
                d = Bi[i, .]' - bw
                S = S + d'*(*Vp[i])*d
            }
            df = kk*(N - 1)
            Dl = (S - df)/sqrt(2*df)
            R[c, .] = (S, df, chi2tail(df, S), Dl, 2*normal(-abs(Dl)))
        }
    }
    st_matrix(nR, R)
}

// BIC of Ando, Hoshino & Tsay (2026, eq. 3.2), averaged over units
void _xpq_lagselect(string scalar yv, string scalar lagall, string scalar wv, ///
    string scalar ivar, string scalar touse, string scalar qs, real scalar maxlag, ///
    string scalar est, string scalar nR)
{
    real matrix Y, Lall, W, info, L, X, Yi, Li, Wi, R
    real colvector id, b, u, alpha, e
    real rowvector taus
    real scalar N, K, m, pl, i, k, g, loss, T, kk, bic, tot
    _xpq_read(yv, lagall, wv, ivar, touse, Y, Lall, W, id, info)
    taus = _xpq_parse(qs)
    N = rows(info)
    K = cols(Y)
    m = cols(W)
    R = J(maxlag, 1, .)
    for (pl = 1; pl <= maxlag; pl = pl + 1) {
        L = Lall[., 1..(K*pl)]
        tot = 0
        if (est == "fe") {
            T = rows(Y)
            for (k = 1; k <= K; k = k + 1) {
                X = _xpq_X(Y, L, W, k, 0, 0)
                loss = 0
                for (g = 1; g <= cols(taus); g = g + 1) {
                    b = _xpq_fefit(X, Y[., k], info, taus[g], alpha, e)
                    loss = loss + sum(e :* (taus[g] :- (e :< 0)))
                }
                kk = cols(X)
                tot = tot + ln(loss/(cols(taus)*T)) + kk*ln(T)/(2*T)
            }
            R[pl] = tot
        }
        else {
            for (i = 1; i <= N; i = i + 1) {
                Yi = Y[|info[i,1], 1 \ info[i,2], K|]
                Li = L[|info[i,1], 1 \ info[i,2], cols(L)|]
                if (m > 0) Wi = W[|info[i,1], 1 \ info[i,2], m|]
                else Wi = J(rows(Yi), 0, .)
                T = rows(Yi)
                bic = 0
                for (k = 1; k <= K; k = k + 1) {
                    X = _xpq_X(Yi, Li, Wi, k, 0, 1)
                    loss = 0
                    for (g = 1; g <= cols(taus); g = g + 1) {
                        b = _xpq_rq(X, Yi[., k], taus[g])
                        u = Yi[., k] - X*b
                        loss = loss + sum(u :* (taus[g] :- (u :< 0)))
                    }
                    kk = cols(X)
                    bic = bic + ln(loss/(cols(taus)*T)) + kk*ln(T)/(2*T)
                }
                tot = tot + bic/N
            }
            R[pl] = tot
        }
    }
    st_matrix(nR, R)
}

// ---------------------------------------------------------------
// F1. forecasts along a quantile path (Chavleishvili-Manganelli 2024, Thm 3;
//     code QuantileForecast.m): y_t+h = (I - A0(th_h))^-1 [w(th_h) + sum_l A_l(th_h) y_t+h-l]
//     GK: H x K rows of the store used at each horizon; hist: p x K, row 1 = y_t
// ---------------------------------------------------------------
real matrix _xpq_fcpath(real matrix Cst, real rowvector off, real matrix GK, ///
    real matrix hist, real scalar K, real scalar p, real scalar m, real scalar rec)
{
    real scalar H, h, l
    real matrix A0, Al, Hs, R
    real colvector om, ynew
    H = rows(GK)
    R = J(K, H+1, .)
    R[., 1] = hist[1, .]'
    Hs = hist'
    for (h = 1; h <= H; h = h + 1) {
        _xpq_unpack(Cst, off, GK[h, .], K, p, m, rec, 1, A0, Al, om)
        ynew = om
        for (l = 1; l <= p; l = l + 1) {
            ynew = ynew + Al[., ((l-1)*K+1)..(l*K)]*Hs[., l]
        }
        ynew = luinv(I(K) - A0)*ynew
        if (p > 1) {
            Hs = ynew, Hs[., 1..(p-1)]
        }
        else {
            Hs = ynew
        }
        R[., h+1] = ynew
    }
    return(R)
}

// F2. delta-method standard errors of the forecast path (as QuantileForecast.m)
real matrix _xpq_fcdelta(real matrix Cst, real rowvector off, real matrix GK, ///
    real matrix hist, real scalar K, real scalar p, real scalar m, real scalar rec, ///
    real matrix V, real scalar step)
{
    real scalar G, k, g, c, par, np, H
    real matrix D, Cp, Cm
    G = rows(Cst)
    H = rows(GK)
    np = 0
    for (k = 1; k <= K; k = k + 1) {
        np = np + G*(off[k+1] - off[k])
    }
    D = J(K*(H+1), np, 0)
    par = 0
    for (k = 1; k <= K; k = k + 1) {
        for (g = 1; g <= G; g = g + 1) {
            for (c = off[k] + 1; c <= off[k+1]; c = c + 1) {
                par = par + 1
                Cp = Cst
                Cm = Cst
                Cp[g, c] = Cp[g, c] + step
                Cm[g, c] = Cm[g, c] - step
                D[., par] = vec((_xpq_fcpath(Cp, off, GK, hist, K, p, m, rec) - ///
                    _xpq_fcpath(Cm, off, GK, hist, K, p, m, rec))'/(2*step))
            }
        }
    }
    return(rowshape(sqrt(diagonal(D*V*D')), K))
}

// F3. density forecast by simulation: at every horizon each equation draws its
//     quantile uniformly from the fine grid (C-M, Sec. 6: random quantile paths)
real matrix _xpq_fcsim(real matrix Cg, real rowvector off, real scalar H, ///
    real matrix hist, real scalar K, real scalar p, real scalar m, real scalar rec, ///
    real scalar reps)
{
    real scalar G, r, k, j
    real matrix GK, Ys, P, R
    real rowvector pr
    G = rows(Cg)
    Ys = J(reps, K*(H+1), .)
    for (r = 1; r <= reps; r = r + 1) {
        GK = ceil(G*runiform(H, K))
        R = _xpq_fcpath(Cg, off, GK, hist, K, p, m, rec)
        Ys[r, .] = rowshape(R, 1)
    }
    pr = (0.05, 0.10, 0.25, 0.50, 0.75, 0.90, 0.95)
    P = J(H+1, 7*K, .)
    for (k = 1; k <= K; k = k + 1) {
        for (r = 1; r <= H+1; r = r + 1) {
            for (j = 1; j <= 7; j = j + 1) {
                P[r, (k-1)*7 + j] = _xpq_quantile(Ys[., (k-1)*(H+1) + r], pr[j])
            }
        }
    }
    return(P)
}

// origin of a unit: row r0 (last, or the row whose time equals org) and its history
real matrix _xpq_hist(real matrix Yi, real matrix Li, real colvector ti, real scalar org, ///
    real scalar p, real scalar r0)
{
    real matrix hist
    real scalar K, l
    K = cols(Yi)
    r0 = rows(Yi)
    if (org < .) {
        r0 = 0
        for (l = 1; l <= rows(ti); l = l + 1) {
            if (ti[l] == org) r0 = l
        }
        if (r0 == 0) {
            errprintf("origin(%g) is not in the estimation sample of the selected unit\n", org)
            exit(498)
        }
    }
    hist = J(p, K, .)
    hist[1, .] = Yi[r0, .]
    for (l = 2; l <= p; l = l + 1) {
        hist[l, .] = Li[r0, ((l-2)*K+1)..((l-1)*K)]
    }
    return(hist)
}

// forecast driver
void _xpq_forecast(string scalar yv, string scalar lagv, string scalar wv, ///
    string scalar ivar, string scalar tvar, string scalar touse, real scalar p, ///
    string scalar est, string scalar bc, real scalar rec, string scalar vce, ///
    string scalar nS, real scalar uval, real scalar org, real scalar dosim, ///
    real scalar reps, string scalar fgs, real scalar lev, real scalar dobands, ///
    real scalar step, string scalar nF, string scalar nFL, string scalar nFH, ///
    string scalar nP, string scalar nFA, string scalar nO)
{
    external real rowvector XPQ_WBAR
    external real matrix XPQ_DRW
    real matrix Y, L, W, info, S, GK, Yi, Li, Wi, Cst, Cu, Zs, Xr, Es, Ep, AU, V, R, Rse
    real matrix FA, hist, Cg, Pc, AUg, Dfc
    real colvector id, t, tid, ti, grows, dix
    real rowvector ql, off, tb, kb, gk, fg, offg
    real scalar N, K, m, H, G, i, h, k, g, sel, r0, z, Gf, tw, r

    XPQ_WBAR = J(1, 0, .)
    Dfc = J(0, 0, .)
    _xpq_read(yv, lagv, wv, ivar, touse, Y, L, W, id, info)
    t = st_data(., tvar, touse)
    tid = _xpq_tindex(t)
    S = st_matrix(nS)
    K = cols(Y)
    m = cols(W)
    N = rows(info)
    H = rows(S)
    z = invnormal(1 - (1 - lev/100)/2)
    tw = _xpq_twcode(est)
    ql = uniqrows(vec(S))'
    G = cols(ql)
    GK = J(H, K, .)
    for (h = 1; h <= H; h = h + 1) {
        for (k = 1; k <= K; k = k + 1) {
            for (g = 1; g <= G; g = g + 1) {
                if (abs(ql[g] - S[h, k]) < 1e-12) GK[h, k] = g
            }
        }
    }
    sel = 0
    for (i = 1; i <= N; i = i + 1) {
        if (id[info[i,1]] == uval) sel = i
    }
    if (sel == 0) {
        errprintf("unit(%g) is not in the estimation sample\n", uval)
        exit(498)
    }
    gk = J(1, K, 1)
    fg = _xpq_parse(fgs)
    Gf = cols(fg)
    FA = J(N, K*(H+1), .)
    Rse = J(K, H+1, .)
    Pc = J(H+1, 7*K, .)
    if (est == "fe") {
        Cst = _xpq_festore(Y, L, W, info, id, tid, tw, bc, ql, rec, gk, off, Zs, Xr, Es, tb, kb, ///
            Ep, AU)
        for (i = 1; i <= N; i = i + 1) {
            Yi = Y[|info[i,1], 1 \ info[i,2], K|]
            Li = L[|info[i,1], 1 \ info[i,2], cols(L)|]
            ti = t[|info[i,1] \ info[i,2]|]
            if (i == sel) hist = _xpq_hist(Yi, Li, ti, org, p, r0)
            else hist = _xpq_hist(Yi, Li, ti, ., p, r0)
            if (m > 0) XPQ_WBAR = W[info[i,1] + r0 - 1, .]
            Cu = Cst
            for (k = 1; k <= K; k = k + 1) {
                for (g = 1; g <= G; g = g + 1) {
                    Cu[g, off[k]+1] = AU[(k-1)*G + g, i]
                }
            }
            R = _xpq_fcpath(Cu, off, GK, hist, K, p, m, rec)
            FA[i, .] = rowshape(R, 1)
            if (i == sel) {
                st_matrix(nF, R')
                st_numscalar(nO, ti[r0])
                if (dobands) {
                    if (vce == "cs") V = _xpq_cscov(Xr, Es, tb, kb, info, tid)
                    else V = _xpq_jointcov(Zs, Es, tb, kb)
                    Rse = _xpq_fcdelta(Cu, off, GK, hist, K, p, m, rec, V, step)
                }
                if (dosim) {
                    Cg = _xpq_festore(Y, L, W, info, id, tid, tw, bc, fg, rec, gk, offg, ///
                        Zs, Xr, Es, tb, kb, Ep, AUg)
                    for (k = 1; k <= K; k = k + 1) {
                        for (g = 1; g <= Gf; g = g + 1) {
                            Cg[g, offg[k]+1] = AUg[(k-1)*Gf + g, i]
                        }
                    }
                    Pc = _xpq_fcsim(Cg, offg, H, hist, K, p, m, rec, reps)
                }
            }
        }
    }
    else {
        for (i = 1; i <= N; i = i + 1) {
            Yi = Y[|info[i,1], 1 \ info[i,2], K|]
            Li = L[|info[i,1], 1 \ info[i,2], cols(L)|]
            if (m > 0) Wi = W[|info[i,1], 1 \ info[i,2], m|]
            else Wi = J(rows(Yi), 0, .)
            ti = t[|info[i,1] \ info[i,2]|]
            if (i == sel) hist = _xpq_hist(Yi, Li, ti, org, p, r0)
            else hist = _xpq_hist(Yi, Li, ti, ., p, r0)
            if (m > 0) XPQ_WBAR = Wi[r0, .]
            Cst = _xpq_store(Yi, Li, Wi, ql, rec, off, Zs, Es, tb, kb, Ep, gk)
            R = _xpq_fcpath(Cst, off, GK, hist, K, p, m, rec)
            FA[i, .] = rowshape(R, 1)
            if (i == sel) {
                st_matrix(nF, R')
                st_numscalar(nO, ti[r0])
                if (dobands) {
                    if (_xpq_meth() == "bayes") {
                        // forecast path at every kept posterior draw
                        dix = _xpq_drawidx(rows(XPQ_DRW), 1000)
                        Dfc = J(rows(dix), K*(H+1), .)
                        for (r = 1; r <= rows(dix); r = r + 1) {
                            Dfc[r, .] = rowshape(_xpq_fcpath(_xpq_drawcst(XPQ_DRW[dix[r], .], off, rows(Cst)), ///
                                off, GK, hist, K, p, m, rec), 1)
                        }
                        Rse = rowshape(sqrt(diagonal(variance(Dfc)))', K)
                    }
                    else {
                        V = _xpq_mcov(Zs, Es, tb, kb)
                        Rse = _xpq_fcdelta(Cst, off, GK, hist, K, p, m, rec, V, step)
                    }
                }
                if (dosim) {
                    Cg = _xpq_store(Yi, Li, Wi, fg, rec, offg, Zs, Es, tb, kb, Ep, gk)
                    Pc = _xpq_fcsim(Cg, offg, H, hist, K, p, m, rec, reps)
                }
            }
        }
    }
    XPQ_WBAR = J(1, 0, .)
    R = st_matrix(nF)
    if (dobands & rows(Dfc) > 0) {
        // posterior percentile bands
        st_matrix(nFL, rowshape(_xpq_colpct(Dfc, (1 - lev/100)/2), K)')
        st_matrix(nFH, rowshape(_xpq_colpct(Dfc, 1 - (1 - lev/100)/2), K)')
    }
    else if (dobands) {
        st_matrix(nFL, R - z*Rse')
        st_matrix(nFH, R + z*Rse')
    }
    else {
        st_matrix(nFL, J(H+1, K, .))
        st_matrix(nFH, J(H+1, K, .))
    }
    st_matrix(nP, Pc)
    st_matrix(nFA, FA)
}

// fill the cross-section averages stored in e(csa) back into variables
void _xpq_csafill(string scalar tvar, string scalar nC, real scalar nc)
{
    real matrix C
    real colvector t, ix
    real scalar r, c
    C = st_matrix(nC)
    t = st_data(., tvar)
    for (r = 1; r <= rows(C); r = r + 1) {
        ix = selectindex(t :== C[r, 1])
        if (rows(ix) > 0) {
            for (c = 1; c <= nc; c = c + 1) {
                st_store(ix, "__xpqcsa" + strofreal(c), J(rows(ix), 1, C[r, c+1]))
            }
        }
    }
}


// ===============================================================
// PHASE 3. method switch, constrained QR, SQVAR, Bayesian QVAR,
//          interactive effects (Chen, Shin and Zheng 2023)
// ===============================================================

// current unit-level fitting method: qr (default), bayes or sqvar
string scalar _xpq_meth()
{
    pointer() scalar pm
    pm = findexternal("XPQ_METH")
    if (pm == NULL) return("qr")
    if (eltype(*pm) != "string") return("qr")
    if ((*pm) == "") return("qr")
    return(*pm)
}

void _xpq_setmeth(string scalar meth, string scalar sets)
{
    external string scalar XPQ_METH
    external real rowvector XPQ_MSET
    XPQ_METH = strtrim(meth)
    if (XPQ_METH == "") XPQ_METH = "qr"
    XPQ_MSET = _xpq_parse(sets)
}

// number of factors per equation (interactive effects)
void _xpq_setfac(string scalar s)
{
    external real rowvector XPQ_IFR
    XPQ_IFR = _xpq_parse(s)
}

real scalar _xpq_ifrc()
{
    external real scalar XPQ_IFRC
    return(XPQ_IFRC)
}

void _xpq_ifsetr(real scalar k)
{
    external real rowvector XPQ_IFR
    external real scalar XPQ_IFRC
    XPQ_IFRC = 0
    if (cols(XPQ_IFR) >= k) XPQ_IFRC = XPQ_IFR[k]
}

// 0 = one-way FE, 1 = two-way FE, 2 = interactive effects
real scalar _xpq_twcode(string scalar est)
{
    if (est == "twfe") return(1)
    if (est == "ife") return(2)
    return(0)
}

// clear the per-unit stash used by the Bayesian and SQVAR covariances
void _xpq_mreset()
{
    external real matrix XPQ_DRW, XPQ_SQPSI, XPQ_SQJ, XPQ_SQA
    XPQ_DRW = J(0, 0, .)
    XPQ_SQPSI = J(0, 0, .)
    XPQ_SQJ = J(0, 0, .)
    XPQ_SQA = J(0, 0, .)
}

real matrix _xpq_hcat(real matrix A, real matrix B)
{
    if (cols(A) == 0) return(B)
    return((A, B))
}

real matrix _xpq_bdiag(real matrix A, real matrix B)
{
    if (rows(A) == 0) return(B)
    return(blockdiag(A, B))
}

// ---------------------------------------------------------------
// Q1. constrained quantile regression, observation-specific tau
//     min sum rho_{tau_i}(y_i - x_i'b)  s.t.  R b >= r
//     dual: min -y'a - r'w, X'a + R'w = X'(1-tau), 0<=a<=1, w>=0
//     (Koenker and Ng 2005; infeasible start as quantreg rq.fit.fnc)
//     Mehrotra predictor-corrector, relative tolerance, NaN revert
// ---------------------------------------------------------------
real colvector _xpq_rqc(real matrix X, real colvector y, real colvector tau, ///
    real matrix R, real colvector r)
{
    real scalar n, k, m, NN, beta, it, gap, obj, mu, ap, ad, mua, sig, tol, nb, nc, stall, gapold
    real colvector c1, c2, b, x1, s1, x2, yv, rr, z1, w1, z2, rp, rd1, rd2, q1, q2
    real colvector g1, g2, dy, dx1, dx2, dz1, dw1, dz2, yvold, t1, t2, t3, d0v
    real matrix M
    real scalar d0
    n = rows(X)
    k = cols(X)
    m = rows(R)
    NN = 2*n + m
    beta = 0.9995
    tol = 1e-10
    c1 = -y
    if (m > 0) c2 = -r
    else c2 = J(0, 1, .)
    b = cross(X, 1 :- tau)
    x1 = 1 :- tau
    s1 = tau
    x2 = J(m, 1, 1)
    yv = qrsolve(X, -y)
    rr = c1 - X*yv
    d0 = 1e-3*(1 + mean(abs(rr)))
    z1 = (rr :* (rr :> 0)) :+ d0
    w1 = (-rr :* (rr :< 0)) :+ d0
    z2 = J(m, 1, 1)
    nb = sqrt(cross(b, b))
    nc = sqrt(cross(c1, c1) + cross(c2, c2))
    stall = 0
    gapold = .
    for (it = 1; it <= 300; it = it + 1) {
        rp = b - cross(X, x1)
        if (m > 0) rp = rp - cross(R, x2)
        rd1 = c1 - X*yv - z1 + w1
        if (m > 0) rd2 = c2 - R*yv - z2
        else rd2 = J(0, 1, .)
        gap = cross(x1, z1) + cross(s1, w1) + cross(x2, z2)
        obj = abs(cross(c1, x1) + cross(c2, x2))
        if (gap < . & sqrt(cross(rp, rp)) <= tol*(1 + nb) & ///
            sqrt(cross(rd1, rd1) + cross(rd2, rd2)) <= tol*(1 + nc) & gap <= tol*(1 + obj)) break
        if (stall >= 5 & gap < . & gap <= 1e-7*(1 + obj)) break
        mu = gap/NN
        q1 = 1 :/ (z1 :/ x1 + w1 :/ s1)
        q2 = x2 :/ z2
        M = cross(X, q1, X)
        if (m > 0) M = M + cross(R, q2, R)
        // predictor
        t1 = -(x1 :* z1)
        t2 = -(s1 :* w1)
        t3 = -(x2 :* z2)
        g1 = rd1 - t1 :/ x1 + t2 :/ s1
        g2 = rd2 - t3 :/ x2
        if (m > 0) dy = _xpq_lssolve(M, rp + cross(X, q1 :* g1) + cross(R, q2 :* g2))
        else dy = _xpq_lssolve(M, rp + cross(X, q1 :* g1))
        dx1 = q1 :* (X*dy - g1)
        if (m > 0) dx2 = q2 :* (R*dy - g2)
        else dx2 = J(0, 1, .)
        dz1 = (t1 - z1 :* dx1) :/ x1
        dw1 = (t2 + w1 :* dx1) :/ s1
        dz2 = (t3 - z2 :* dx2) :/ x2
        ap = min((1, beta*min((_xpq_bound(x1, dx1), _xpq_bound(s1, -dx1), _xpq_bound(x2, dx2)))))
        ad = min((1, beta*min((_xpq_bound(z1, dz1), _xpq_bound(w1, dw1), _xpq_bound(z2, dz2)))))
        mua = cross(x1 + ap*dx1, z1 + ad*dz1) + cross(s1 - ap*dx1, w1 + ad*dw1) + ///
            cross(x2 + ap*dx2, z2 + ad*dz2)
        sig = (mua/(mu*NN))^3
        // corrector
        t1 = (sig*mu) :- (x1 :* z1 + dx1 :* dz1)
        t2 = (sig*mu) :- (s1 :* w1 - dx1 :* dw1)
        t3 = (sig*mu) :- (x2 :* z2 + dx2 :* dz2)
        g1 = rd1 - t1 :/ x1 + t2 :/ s1
        g2 = rd2 - t3 :/ x2
        if (m > 0) dy = _xpq_lssolve(M, rp + cross(X, q1 :* g1) + cross(R, q2 :* g2))
        else dy = _xpq_lssolve(M, rp + cross(X, q1 :* g1))
        dx1 = q1 :* (X*dy - g1)
        if (m > 0) dx2 = q2 :* (R*dy - g2)
        dz1 = (t1 - z1 :* dx1) :/ x1
        dw1 = (t2 + w1 :* dx1) :/ s1
        dz2 = (t3 - z2 :* dx2) :/ x2
        ap = min((1, beta*min((_xpq_bound(x1, dx1), _xpq_bound(s1, -dx1), _xpq_bound(x2, dx2)))))
        ad = min((1, beta*min((_xpq_bound(z1, dz1), _xpq_bound(w1, dw1), _xpq_bound(z2, dz2)))))
        if (hasmissing(dy) | hasmissing(dx1)) break
        yvold = yv
        x1 = x1 + ap*dx1
        s1 = s1 - ap*dx1
        if (m > 0) x2 = x2 + ap*dx2
        yv = yv + ad*dy
        z1 = z1 + ad*dz1
        w1 = w1 + ad*dw1
        if (m > 0) z2 = z2 + ad*dz2
        if (hasmissing(yv)) {
            yv = yvold
            break
        }
        if (gapold < . & gap > 0.5*gapold) stall = stall + 1
        else stall = 0
        gapold = gap
    }
    return(-yv)
}

// ---------------------------------------------------------------
// S1. monotone basis b_H(tau) = (1, I_2(tau), ..., I_H(tau)):
//     I_h = sum_{j>=h} B_j, B_j cubic B-splines on [0,1] with nk
//     equally spaced interior knots; H = nk + 4
//     (Ando, Hoshino and Tsay 2026, Sec. 3 and Remark 4.1)
// ---------------------------------------------------------------
real rowvector _xpq_ibasis(real scalar x, real scalar nk)
{
    real rowvector t, B, Bn, out
    real scalar nt, i, m, a, c, nb, h, xx
    xx = x
    if (xx >= 1) xx = 1 - 1e-12
    if (xx < 0) xx = 0
    t = J(1, 4, 0)
    for (i = 1; i <= nk; i = i + 1) {
        t = t, i/(nk + 1)
    }
    t = t, J(1, 4, 1)
    nt = cols(t)
    B = J(1, nt - 1, 0)
    for (i = 1; i <= nt - 1; i = i + 1) {
        if (t[i] <= xx & xx < t[i+1]) B[i] = 1
    }
    for (m = 2; m <= 4; m = m + 1) {
        Bn = J(1, nt - m, 0)
        for (i = 1; i <= nt - m; i = i + 1) {
            a = 0
            c = 0
            if (t[i+m-1] > t[i]) a = (xx - t[i])/(t[i+m-1] - t[i])*B[i]
            if (t[i+m] > t[i+1]) c = (t[i+m] - xx)/(t[i+m] - t[i+1])*B[i+1]
            Bn[i] = a + c
        }
        B = Bn
    }
    nb = cols(B)
    out = J(1, nb, 1)
    for (h = 2; h <= nb; h = h + 1) {
        out[h] = sum(B[h..nb])
    }
    return(out)
}

// ---------------------------------------------------------------
// S2. SQVAR for one equation (Ando, Hoshino and Tsay 2026):
//     simplex coordinates c_l = (x_l - lb_l)/(N Delta_l), c_0 = 1 - sum c_l,
//     y = sum_j beta_j(U) c_j with beta_j(tau) = b_H(tau)'gamma_j, gamma_jh >= 0 (h>=2),
//     composite check loss over tau_l = l/(L+1), l = 1..L.
//     Returns the implied coefficients (constant, slopes) at ql (G x k) and
//     stores the sieve sandwich pieces (Theorem 4.3)
// ---------------------------------------------------------------
real matrix _xpq_sqfit(real matrix X, real colvector y, real rowvector ql)
{
    external real rowvector XPQ_MSET
    external real matrix XPQ_SQPSI, XPQ_SQJ, XPQ_SQA
    real scalar T, k, Nc, nk, L, H, l, g, j, G, P, d, c0
    real matrix Xr, C, Bl, Z, Rm, B, A, Gm, Psi, Jm, Zl
    real rowvector lb, dl, tl, bq
    real colvector yy, tv, gam, be, al, ee, el, sel
    T = rows(X)
    k = cols(X)
    Nc = k - 1
    nk = XPQ_MSET[1]
    L = XPQ_MSET[2]
    G = cols(ql)
    if (Nc < 1) {
        errprintf("SQVAR needs at least one regressor besides the constant\n")
        exit(498)
    }
    Xr = X[., 2..k]
    lb = colmin(Xr)
    dl = colmax(Xr) - lb
    if (min(dl) <= 0) {
        errprintf("SQVAR: a regressor is constant within a unit; drop it\n")
        exit(498)
    }
    C = (Xr :- lb) :/ (Nc*dl)
    C = (1 :- rowsum(C)), C
    tl = (1..L)/(L + 1)
    H = cols(_xpq_ibasis(0.5, nk))
    Bl = J(L, H, .)
    for (l = 1; l <= L; l = l + 1) {
        Bl[l, .] = _xpq_ibasis(tl[l], nk)
    }
    P = (Nc + 1)*H
    Z = J(T*L, P, .)
    for (l = 1; l <= L; l = l + 1) {
        Z[|(l-1)*T + 1, 1 \ l*T, P|] = C # Bl[l, .]
    }
    yy = J(L, 1, y)
    tv = vec(J(T, 1, tl))
    Rm = J(0, P, 0)
    for (j = 1; j <= Nc + 1; j = j + 1) {
        for (l = 2; l <= H; l = l + 1) {
            Rm = Rm \ e((j-1)*H + l, P)
        }
    }
    gam = _xpq_rqc(Z, yy, tv, Rm, J(rows(Rm), 1, 0))
    Gm = rowshape(gam, Nc + 1)
    // back-transformation (AHT 2026, Appendix B):
    //   alpha_l = (beta_l - beta_0)/(N Delta_l),  alpha_0 = beta_0 - sum_l lb_l alpha_l
    B = J(G, k, .)
    A = J(G*k, P, 0)
    for (g = 1; g <= G; g = g + 1) {
        bq = _xpq_ibasis(ql[g], nk)
        be = Gm*bq'
        al = (be[2..(Nc+1)] :- be[1]) :/ (Nc*dl')
        B[g, .] = (be[1] - lb*al), al'
        for (j = 1; j <= Nc; j = j + 1) {
            A[(g-1)*k + 1 + j, (j*H + 1)..((j+1)*H)] = bq/(Nc*dl[j])
            A[(g-1)*k + 1 + j, 1..H] = -bq/(Nc*dl[j])
        }
        A[(g-1)*k + 1, 1..H] = bq
        for (j = 1; j <= Nc; j = j + 1) {
            A[(g-1)*k + 1, .] = A[(g-1)*k + 1, .] - lb[j]*A[(g-1)*k + 1 + j, .]
        }
    }
    // sieve sandwich pieces: psi_t = L^-1 sum_l z_tl (tau_l - 1(e_tl <= 0)),
    // J = (LT)^-1 sum_l sum_t fhat_tl z_tl z_tl'  (Powell kernel, Hall-Sheather bandwidth)
    ee = yy - Z*gam
    Psi = J(T, P, 0)
    Jm = J(P, P, 0)
    for (l = 1; l <= L; l = l + 1) {
        c0 = (l - 1)*T
        el = ee[(c0+1)..(c0+T)]
        Zl = Z[(c0+1)..(c0+T), .]
        Psi = Psi + Zl :* (tl[l] :- (el :<= 1e-8*(1 + max(abs(ee)))))
        d = _xpq_hsdelta(el, tl[l])
        if (d <= 0 | d >= .) d = 1e-6
        Jm = Jm + cross(Zl, (abs(el) :<= d), Zl)/(2*d)
    }
    Psi = Psi/L
    Jm = Jm/(L*T)
    XPQ_SQPSI = _xpq_hcat(XPQ_SQPSI, Psi)
    XPQ_SQJ = _xpq_bdiag(XPQ_SQJ, Jm)
    XPQ_SQA = _xpq_bdiag(XPQ_SQA, A)
    return(B)
}

// ---------------------------------------------------------------
// B1. Bayesian quantile regression: Gibbs sampler of Kozumi and
//     Kobayashi (2011) as in BSQVAR QVAR_system_ZB.m (Chavleishvili, Engle, Fahr, Kremer,
//     Lund-Thomsen, Manganelli and Schwaab 2026): asymmetric Laplace likelihood, normal
//     prior N(mu, diag(pv)), IG(0.01, 0.01) scale, optional
//     hierarchical tightness lambda ~ IG(3, 6). Returns kept draws.
// ---------------------------------------------------------------
real colvector _xpq_igrnd(real colvector mu, real scalar lam)
{
    real scalar T
    real colvector v0, w, c, x1, x2, p1, out, sel, rt
    T = rows(mu)
    v0 = rnormal(T, 1, 0, 1):^2
    w = mu :* v0
    c = mu :/ (2*lam)
    rt = sqrt(w :* ((4*lam) :+ w))
    x1 = mu + c :* (w - rt)
    x2 = (mu:^2) :/ x1
    p1 = mu :/ (mu + x1)
    out = x1
    sel = selectindex(runiform(T, 1) :> p1)
    if (rows(sel) > 0) out[sel] = x2[sel]
    return(out)
}

real scalar _xpq_nkeep()
{
    external real rowvector XPQ_MSET
    return(floor((XPQ_MSET[1] - XPQ_MSET[2])/XPQ_MSET[3]))
}

real matrix _xpq_gibbs(real matrix Z, real colvector y, real scalar tau, ///
    real colvector mu, real colvector pv)
{
    external real rowvector XPQ_MSET
    real scalar T, k, niter, burn, thin, loose, tsq, th, abar, gbar, sig, lam, ii, r, nk, k2
    real colvector nu, yt, b, mub, k1, w, dv, res
    real matrix Sinv, Zt, Sb, Out
    niter = XPQ_MSET[1]
    burn = XPQ_MSET[2]
    thin = XPQ_MSET[3]
    loose = XPQ_MSET[9]
    T = rows(Z)
    k = cols(Z)
    tsq = 2/(tau*(1 - tau))
    th = (1 - 2*tau)/(tau*(1 - tau))
    Sinv = diag(1 :/ pv)
    b = mu
    nu = J(T, 1, 1)
    lam = 1
    nk = _xpq_nkeep()
    Out = J(nk, k, .)
    r = 0
    abar = 0.01 + 3*T/2
    for (ii = 1; ii <= niter; ii = ii + 1) {
        yt = y - th*nu
        res = yt - Z*b
        gbar = 0.01 + sum(nu) + 0.5*sum((res:^2) :/ (tsq*nu))
        sig = gbar/rgamma(1, 1, abar, 1)
        w = 1 :/ sqrt((sig*tsq)*nu)
        Zt = Z :* w
        Sb = invsym(cross(Zt, Zt) + Sinv/lam)
        Sb = (Sb + Sb')/2
        mub = Sb*(cross(Zt, yt :* w) + (Sinv/lam)*mu)
        b = mub + cholesky(Sb)*rnormal(k, 1, 0, 1)
        dv = abs(y - Z*b)
        dv = dv + 1e-12*(dv :< 1e-12)
        k1 = sqrt(th^2 + 2*tsq) :/ dv
        k2 = (th^2 + 2*tsq)/(sig*tsq)
        nu = 1 :/ _xpq_igrnd(k1, k2)
        if (loose) {
            lam = (6 + 0.5*(b - mu)'*Sinv*(b - mu))/rgamma(1, 1, 3 + k/2, 1)
        }
        if (ii > burn) {
            if (mod(ii - burn, thin) == 0 & r < nk) {
                r = r + 1
                Out[r, .] = b'
            }
        }
    }
    return(Out)
}

// Minnesota-type prior of BSQVAR S3_Estimation.m for equation k
//   regressor order [1, lags (lag outer, variable inner), exog, contemporaneous y_1..y_{k-1}]
//   variances: constant/exog (phi0 phi2)^2; lag l of j: (phi0 c_lj / l^phi3 * s_k/s_j)^2,
//   c_lj = 1 for the own first lag, phi1 otherwise; contemporaneous (phi0 phi1 s_k/s_j)^2;
//   prior mean = ownlag on the own first lag, 0 elsewhere.
//   s_j = s.d. of residuals of a median autoregression of variable j (own lags, constant)
void _xpq_bprior(real matrix Y, real matrix L, real matrix W, real scalar k, ///
    real scalar rec, real colvector pm, real colvector pv)
{
    external real rowvector XPQ_MSET
    real scalar K, p, m, j, l, ph0, ph1, ph2, ph3, own, c, cf
    real rowvector sd, ix
    real matrix Xj
    real colvector bj
    K = cols(Y)
    p = cols(L)/K
    m = cols(W)
    own = XPQ_MSET[4]
    ph0 = XPQ_MSET[5]
    ph1 = XPQ_MSET[6]
    ph2 = XPQ_MSET[7]
    ph3 = XPQ_MSET[8]
    sd = J(1, K, .)
    for (j = 1; j <= K; j = j + 1) {
        ix = j :+ (0..(p-1))*K
        Xj = J(rows(Y), 1, 1), L[., ix]
        bj = _xpq_rq(Xj, Y[., j], 0.5)
        sd[j] = sqrt(variance(Y[., j] - Xj*bj))
        if (sd[j] <= 0 | sd[j] >= .) sd[j] = 1
    }
    pm = 0
    pv = (ph0*ph2)^2
    for (l = 1; l <= p; l = l + 1) {
        for (j = 1; j <= K; j = j + 1) {
            cf = ph1
            if (l == 1 & j == k) cf = 1
            c = ph0*cf/(l^ph3)*sd[k]/sd[j]
            pv = pv \ c^2
            if (l == 1 & j == k) pm = pm \ own
            else pm = pm \ 0
        }
    }
    for (j = 1; j <= m; j = j + 1) {
        pv = pv \ (ph0*ph2)^2
        pm = pm \ 0
    }
    if (rec & k > 1) {
        for (j = 1; j <= k - 1; j = j + 1) {
            pv = pv \ (ph0*ph1*sd[k]/sd[j])^2
            pm = pm \ 0
        }
    }
}

// one equation at every quantile in ql, by the current method
//   returns G x k coefficients; E: T x G residuals
real matrix _xpq_fiteq(real matrix Y, real matrix L, real matrix W, real scalar k, ///
    real scalar rec, real rowvector ql, real matrix E)
{
    external real matrix XPQ_DRW
    string scalar meth
    real scalar G, g
    real matrix X, B, D, Dg
    real colvector y, pm, pv
    meth = _xpq_meth()
    X = _xpq_X(Y, L, W, k, rec, 1)
    y = Y[., k]
    G = cols(ql)
    if (meth == "sqvar") {
        B = _xpq_sqfit(X, y, ql)
    }
    else if (meth == "bayes") {
        _xpq_bprior(Y, L, W, k, rec, pm, pv)
        B = J(G, cols(X), .)
        D = J(_xpq_nkeep(), 0, .)
        for (g = 1; g <= G; g = g + 1) {
            Dg = _xpq_gibbs(X, y, ql[g], pm, pv)
            B[g, .] = mean(Dg)
            D = D, Dg
        }
        XPQ_DRW = _xpq_hcat(XPQ_DRW, D)
    }
    else {
        B = J(G, cols(X), .)
        for (g = 1; g <= G; g = g + 1) {
            B[g, .] = _xpq_rq(X, y, ql[g])'
        }
    }
    E = y :- X*B'
    return(B)
}

// joint covariance of the stacked unit coefficients by method
real matrix _xpq_mcov(real matrix Zs, real matrix Es, real rowvector tb, real rowvector kb)
{
    external real matrix XPQ_DRW, XPQ_SQPSI, XPQ_SQJ, XPQ_SQA
    string scalar meth
    real matrix Ji
    real scalar T
    meth = _xpq_meth()
    if (meth == "bayes") return(variance(XPQ_DRW))
    if (meth == "sqvar") {
        T = rows(XPQ_SQPSI)
        Ji = invsym(XPQ_SQJ)
        if (hasmissing(Ji)) Ji = pinv(XPQ_SQJ)
        return(XPQ_SQA*Ji*(cross(XPQ_SQPSI, XPQ_SQPSI)/T)*Ji'*XPQ_SQA'/T)
    }
    return(_xpq_jointcov(Zs, Es, tb, kb))
}

// stored-coefficient matrix (G x off[K+1]) from one stacked posterior draw
real matrix _xpq_drawcst(real rowvector d, real rowvector off, real scalar G)
{
    real scalar K, k, g, pos, nk
    real matrix C
    K = cols(off) - 1
    C = J(G, off[K+1], 0)
    pos = 0
    for (k = 1; k <= K; k = k + 1) {
        nk = off[k+1] - off[k]
        for (g = 1; g <= G; g = g + 1) {
            C[g, (off[k]+1)..off[k+1]] = d[(pos+1)..(pos+nk)]
            pos = pos + nk
        }
    }
    return(C)
}

// at most cap evenly spaced kept draws (QIRF and forecast bands)
real colvector _xpq_drawidx(real scalar n, real scalar cap)
{
    if (n <= cap) return((1::n))
    return(uniqrows(round(1 :+ (0::(cap-1))*(n - 1)/(cap - 1))))
}

// column percentiles of a draw matrix
real rowvector _xpq_colpct(real matrix D, real scalar p)
{
    real rowvector out
    real scalar c
    out = J(1, cols(D), .)
    for (c = 1; c <= cols(D); c = c + 1) {
        out[c] = _xpq_quantile(D[., c], p)
    }
    return(out)
}

// ---------------------------------------------------------------
// X1. interactive effects (Chen, Shin and Zheng 2023):
//     step 1 iterative principal components on the mean model
//     (Bai 2009; Moon and Weidner 2017); step 2 QR on z_it and
//     unit-specific loadings on the estimated factors; eq.(15)
//     variance; eq.(16) split-panel jackknife; Bai-Ng (2002) IC.
//     Balanced panel, rows sorted unit then time.
// ---------------------------------------------------------------
real colvector _xpq_ipc(real matrix Z, real colvector y, real scalar N, real scalar Tn, ///
    real scalar r, real matrix F, real matrix Lm, real colvector e)
{
    real scalar it
    real matrix Wm, Ev, FL
    real rowvector ev
    real colvector th, thn, o
    th = qrsolve(Z, y)
    if (r <= 0) {
        F = J(Tn, 0, .)
        Lm = J(N, 0, .)
        e = y - Z*th
        return(th)
    }
    for (it = 1; it <= 10000; it = it + 1) {
        Wm = colshape(y - Z*th, Tn)'
        symeigensystem(Wm*Wm', Ev, ev)
        o = order(-ev', 1)
        F = sqrt(Tn)*Ev[., o[1..r]]
        Lm = Wm'*F/Tn
        FL = F*Lm'
        thn = qrsolve(Z, y - vec(FL))
        if (max(abs(thn - th)) < 1e-10) {
            th = thn
            break
        }
        th = thn
    }
    Wm = colshape(y - Z*th, Tn)'
    symeigensystem(Wm*Wm', Ev, ev)
    o = order(-ev', 1)
    F = sqrt(Tn)*Ev[., o[1..r]]
    Lm = Wm'*F/Tn
    e = y - Z*th - vec(F*Lm')
    return(th)
}

// Bai and Ng (2002) IC: ln(SSR/NT) + m (N+T)/(NT) ln(min(N,T)), m = 0..rmax (CSZ fn. 11)
real scalar _xpq_icfac(real matrix Z, real colvector y, real scalar N, real scalar Tn, ///
    real scalar rmax)
{
    real scalar m, ic, best, bm
    real matrix F, Lm
    real colvector e, th
    best = .
    bm = 0
    for (m = 0; m <= rmax; m = m + 1) {
        th = _xpq_ipc(Z, y, N, Tn, m, F, Lm, e)
        ic = ln(cross(e, e)/(N*Tn)) + m*(N + Tn)/(N*Tn)*ln(min((N, Tn)))
        if (ic < best) {
            best = ic
            bm = m
        }
    }
    return(bm)
}

// two-step interactive-effects QR for one equation and one tau
//   X: slope regressors (no constant); returns slopes; alpha: unit intercepts
//   (constant + loadings' mean factors); e: QR residuals; stash = 1 keeps eq.(15) pieces
real colvector _xpq_ifefit(real matrix X, real colvector y, real matrix info, ///
    real scalar tau, real scalar r, real colvector alpha, real colvector e, real scalar stash)
{
    external real matrix XPQ_IFV, XPQ_IFDI
    real scalar N, Tn, n, kz, q, i
    real matrix Z, F, Lm, D, G, gq, V, Dli
    real colvector th, em, b, Fl
    N = rows(info)
    n = rows(y)
    Tn = n/N
    if (Tn != floor(Tn) | min(info[., 2] - info[., 1] :+ 1) != max(info[., 2] - info[., 1] :+ 1)) {
        errprintf("estimator(ife) needs a balanced panel\n")
        exit(498)
    }
    Z = J(n, 1, 1), X
    kz = cols(Z)
    th = _xpq_ipc(Z, y, N, Tn, r, F, Lm, em)
    G = J(n, 0, .)
    if (r > 0) {
        D = _xpq_udum(info, n)
        for (q = 1; q <= r; q = q + 1) {
            Fl = J(N, 1, F[., q])
            G = G, (D :* Fl)
        }
    }
    b = _xpq_rq((Z, G), y, tau)
    e = y - (Z, G)*b
    if (r > 0) gq = colshape(b[(kz+1)..(kz+N*r)]', N)'
    else gq = J(N, 0, .)
    alpha = J(N, 1, b[1])
    if (r > 0) alpha = alpha + gq*mean(F)'
    if (stash) {
        _xpq_ifevar(Z, e, em, F, Lm, gq, tau, info, V, Dli)
        XPQ_IFV = _xpq_hcat(XPQ_IFV, V)
        XPQ_IFDI = _xpq_bdiag(XPQ_IFDI, Dli)
    }
    return(b[2..kz])
}

// CSZ (2023) eq.(15): v_it and Delta^-1 (Powell kernel, Hall-Sheather bandwidth; fn. 7)
void _xpq_ifevar(real matrix Z, real colvector mu, real colvector em, real matrix F, ///
    real matrix Lm, real matrix gq, real scalar tau, real matrix info, real matrix V, ///
    real matrix Dli)
{
    real scalar n, N, Tn, kz, r, d, i, j, t
    real matrix Wh, Zi, Xi, Om, Oi, Gm, Ag, Lt, MF, MZ, Zt, Aij, Phi, Dm, Dl, acc
    real colvector Kh, neg, ix, it
    n = rows(Z)
    N = rows(info)
    Tn = n/N
    kz = cols(Z)
    r = cols(F)
    d = _xpq_hsdelta(mu, tau)
    if (d <= 0 | d >= .) d = 1e-6
    Kh = (abs(mu) :<= d)/(2*d)
    neg = (mu :<= 1e-8*(1 + max(abs(mu))))
    if (r == 0) {
        V = (tau :- neg) :* Z
        Dl = cross(Z, Kh, Z)/n
        Dli = invsym(Dl)
        if (hasmissing(Dli)) Dli = pinv(Dl)
        return
    }
    Wh = J(n, kz, .)
    for (i = 1; i <= N; i = i + 1) {
        ix = info[i,1]::info[i,2]
        Zi = Z[ix, .]
        Xi = cross(Zi, Kh[ix], F)/Tn
        Om = cross(F, Kh[ix], F)/Tn
        Oi = invsym(Om)
        if (hasmissing(Oi)) Oi = pinv(Om)
        Wh[ix, .] = Zi - F*Oi*Xi'
    }
    Gm = invsym(cross(Lm, Lm)/N)
    Ag = J(n, kz, .)
    for (t = 1; t <= Tn; t = t + 1) {
        it = (0::(N-1))*Tn :+ t
        Lt = cross(Wh[it, .], Kh[it], gq)/N
        Ag[it, .] = Lm*Gm*Lt'
    }
    Phi = cross(Ag, Z)/n
    MF = I(Tn) - F*invsym(cross(F, F))*F'
    MZ = J(n, kz, .)
    for (i = 1; i <= N; i = i + 1) {
        ix = info[i,1]::info[i,2]
        MZ[ix, .] = MF*Z[ix, .]
    }
    Aij = Lm*Gm*Lm'
    Zt = J(n, kz, .)
    for (i = 1; i <= N; i = i + 1) {
        acc = J(Tn, kz, 0)
        for (j = 1; j <= N; j = j + 1) {
            acc = acc + Aij[i, j]*MZ[|info[j,1], 1 \ info[j,2], kz|]
        }
        Zt[|info[i,1], 1 \ info[i,2], kz|] = MZ[|info[i,1], 1 \ info[i,2], kz|] - acc/N
    }
    Dm = cross(Zt, Zt)/n
    V = (Zt :* em)*invsym(Dm)*Phi' + (tau :- neg) :* Wh - Ag :* em
    Dl = cross(Wh, Kh, Wh)/n
    Dli = invsym(Dl)
    if (hasmissing(Dli)) Dli = pinv(Dl)
}

void _xpq_ifereset()
{
    external real matrix XPQ_IFV, XPQ_IFDI
    XPQ_IFV = J(0, 0, .)
    XPQ_IFDI = J(0, 0, .)
}

// joint eq.(15) covariance over the stacked blocks [constant, slopes]
//   dropcons = 1: slopes only; 0: keep the constant slot with zero variance
real matrix _xpq_ifecov(real rowvector kz, real scalar dropcons)
{
    external real matrix XPQ_IFV, XPQ_IFDI
    real scalar n, b, c0
    real matrix V
    real rowvector keep, zero
    n = rows(XPQ_IFV)
    V = XPQ_IFDI*(cross(XPQ_IFV, XPQ_IFV)/n)*XPQ_IFDI'/n
    keep = J(1, 0, .)
    zero = J(1, 0, .)
    c0 = 0
    for (b = 1; b <= cols(kz); b = b + 1) {
        zero = zero, c0 + 1
        if (kz[b] > 1) keep = keep, ((c0+2)..(c0+kz[b]))
        c0 = c0 + kz[b]
    }
    if (dropcons) return(V[keep, keep])
    V[zero, .] = J(cols(zero), cols(V), 0)
    V[., zero] = J(rows(V), cols(zero), 0)
    return(V)
}

real colvector _xpq_subife(real matrix X, real colvector y, real colvector id, ///
    real colvector s, real scalar tau, real scalar r)
{
    real colvector a, e
    return(_xpq_ifefit(X[s, .], y[s], panelsetup(id[s], 1), tau, r, a, e, 0))
}

// CSZ (2023) eq.(16): 3 b - (b_T1 + b_T2)/2 - (b_N1 + b_N2)/2, halves in fixed order
real colvector _xpq_spjife(real matrix X, real colvector y, real colvector id, ///
    real colvector tid, real scalar tau, real scalar r, real colvector b)
{
    real scalar Tn, N
    real colvector u, s1, s2, bT, bN, pos
    Tn = max(tid)
    s1 = selectindex(tid :<= floor((Tn + 1)/2))
    s2 = selectindex(tid :>= floor(Tn/2) + 1)
    bT = (_xpq_subife(X, y, id, s1, tau, r) + _xpq_subife(X, y, id, s2, tau, r))/2
    u = uniqrows(id)
    N = rows(u)
    pos = rowsum((J(1, N, id) :== J(rows(id), 1, u')) :* (1..N))
    s1 = selectindex(pos :<= floor((N + 1)/2))
    s2 = selectindex(pos :>= floor(N/2) + 1)
    bN = (_xpq_subife(X, y, id, s1, tau, r) + _xpq_subife(X, y, id, s2, tau, r))/2
    return(3*b - bT - bN)
}

// number of factors per equation: fixed (rfix >= 0) or Bai-Ng IC up to rmax
void _xpq_ifesel(string scalar yv, string scalar lagv, string scalar wv, ///
    string scalar ivar, string scalar touse, real scalar rec, real scalar rmax, ///
    real scalar rfix, string scalar nR)
{
    real matrix Y, L, W, info, X
    real colvector id
    real rowvector rr
    real scalar K, k, N, Tn
    _xpq_read(yv, lagv, wv, ivar, touse, Y, L, W, id, info)
    K = cols(Y)
    N = rows(info)
    Tn = rows(Y)/N
    if (Tn != floor(Tn) | min(info[., 2] - info[., 1] :+ 1) != max(info[., 2] - info[., 1] :+ 1)) {
        errprintf("estimator(ife) needs a balanced panel (equal T for every unit)\n")
        exit(498)
    }
    rr = J(1, K, rfix)
    if (rfix < 0) {
        for (k = 1; k <= K; k = k + 1) {
            X = J(rows(Y), 1, 1), _xpq_X(Y, L, W, k, rec, 0)
            rr[k] = _xpq_icfac(X, Y[., k], N, Tn, min((rmax, min((N, Tn)) - 1)))
        }
    }
    st_matrix(nR, rr)
}


// ---------------------------------------------------------------
// version 1.3.0 additions
//   R1 random-weighted FE-QR bootstrap (Galvao, Parker and Xiao 2024)
//   L1 local-projection QIRF (Montes-Rojas 2019, eqs. 7-8; Jorda 2005)
//   D1 pseudo forecast error variance decomposition (Schueler 2020)
//   G1 quantile Granger non-causality Wald (Koenker-Machado 1999)
// ---------------------------------------------------------------

void _xpq_setlp(real scalar v)
{
    external real scalar XPQ_LP
    XPQ_LP = v
}

real scalar _xpq_lp()
{
    external real scalar XPQ_LP
    if (rows(XPQ_LP) == 0) return(0)
    if (XPQ_LP >= .) return(0)
    return(XPQ_LP)
}

// R1. random-weighted bootstrap of the FE-QR slopes (Galvao, Parker and Xiao
//   2024, Sec. 3.2): Step 1 draws one weight per unit, omega_i ~ exp(1) (mean
//   and variance one; the distribution of their Sec. 5); Step 2 fits the
//   weighted FE-QR of their eq. (8), sum_i omega_i sum_t rho_tau(.), which
//   equals QR on the rows (and unit dummies) of unit i multiplied by omega_i;
//   V is their eq. (10): B^-1 sum_b (b*_b - bhat)(b*_b - bhat)'.
//   Order of the slopes: equation outer, quantile inner, as in e(b).
real matrix _xpq_gpxboot(real matrix Y, real matrix L, real matrix W, real matrix info, ///
    real rowvector ql, real scalar rec, real scalar reps)
{
    real scalar K, G, N, n, i, k, g, r, nk
    real matrix D, X, XD, Bd, Dc
    real colvector uix, om, w, b
    real rowvector bh, d
    K = cols(Y)
    G = cols(ql)
    N = rows(info)
    n = rows(Y)
    D = J(n, N, 0)
    uix = J(n, 1, .)
    for (i = 1; i <= N; i = i + 1) {
        D[|info[i,1], i \ info[i,2], i|] = J(info[i,2] - info[i,1] + 1, 1, 1)
        uix[|info[i,1] \ info[i,2]|] = J(info[i,2] - info[i,1] + 1, 1, i)
    }
    bh = J(1, 0, .)
    for (k = 1; k <= K; k = k + 1) {
        X = _xpq_X(Y, L, W, k, rec, 0)
        nk = cols(X)
        for (g = 1; g <= G; g = g + 1) {
            b = _xpq_rq((X, D), Y[., k], ql[g])
            bh = bh, b[1..nk]'
        }
    }
    Bd = J(reps, cols(bh), .)
    for (r = 1; r <= reps; r = r + 1) {
        om = -ln(1 :- runiform(N, 1))
        w = om[uix]
        d = J(1, 0, .)
        for (k = 1; k <= K; k = k + 1) {
            X = _xpq_X(Y, L, W, k, rec, 0)
            nk = cols(X)
            XD = (X, D) :* w
            for (g = 1; g <= G; g = g + 1) {
                b = _xpq_rq(XD, Y[., k] :* w, ql[g])
                d = d, b[1..nk]'
            }
        }
        Bd[r, .] = d
    }
    Dc = Bd :- bh
    return(cross(Dc, Dc)/reps)
}

// L1. local projections of one unit: Q_th_k(y_k,t+h | y_t, ..., y_t-p+1, w_t)
//   response(h) = coefficient block on y_t times the impact vector s
real matrix _xpq_lpunit(real matrix Y, real matrix L, real matrix W, real colvector ti, ///
    real scalar p, real colvector s, real rowvector th, real scalar H, real matrix Rse)
{
    real scalar K, n, h, k, r
    real matrix X0, X, V, R
    real colvector sel, y, b, e
    K = cols(Y)
    n = rows(Y)
    X0 = J(n, 1, 1), Y
    if (p > 1) X0 = X0, L[., 1..(K*(p-1))]
    if (cols(W) > 0) X0 = X0, W
    R = J(K, H+1, 0)
    R[., 1] = s
    Rse = J(K, H+1, .)
    Rse[., 1] = J(K, 1, 0)
    for (h = 1; h <= H; h = h + 1) {
        sel = J(0, 1, .)
        for (r = 1; r <= n - h; r = r + 1) {
            if (ti[r+h] - ti[r] == h) sel = sel \ r
        }
        if (rows(sel) < cols(X0) + 5) {
            errprintf("local projection at horizon %g: too few periods with a lead of %g\n", h, h)
            exit(2001)
        }
        X = X0[sel, .]
        for (k = 1; k <= K; k = k + 1) {
            y = Y[sel :+ h, k]
            b = _xpq_rq(X, y, th[k])
            R[k, h+1] = b[2..(K+1)]'*s
        }
    }
    return(R)
}

// D1. PFEVD from the unnormalised responses to every shock
//   nms: names of K Stata matrices N x K(H+1) (variable outer, horizon inner)
//   F  : K(H+1) x K for row u of FU, row (k, h), column = shock; FU: N x K(H+1)K
void _xpq_fevdcalc(string scalar nms, real scalar K, real scalar H, real scalar u, ///
    string scalar nF, string scalar nFU)
{
    string rowvector nm
    real scalar N, i, j, k, h, tot
    real matrix F, FU, C, Uj
    pointer(real matrix) rowvector U
    nm = tokens(nms)
    U = J(1, K, NULL)
    for (j = 1; j <= K; j = j + 1) {
        Uj = st_matrix(nm[j])
        U[j] = &(Uj[., .])
    }
    N = rows(*U[1])
    FU = J(N, K*(H+1)*K, .)
    for (i = 1; i <= N; i = i + 1) {
        F = J(K*(H+1), K, .)
        for (k = 1; k <= K; k = k + 1) {
            C = J(1, K, 0)
            for (h = 0; h <= H; h = h + 1) {
                for (j = 1; j <= K; j = j + 1) {
                    C[j] = C[j] + (*U[j])[i, (k-1)*(H+1) + h + 1]^2
                }
                tot = sum(C)
                if (tot > 0) F[(k-1)*(H+1) + h + 1, .] = C/tot
            }
        }
        FU[i, .] = rowshape(F, 1)
    }
    // D1: the system's own shares (no averaging across units)
    F = rowshape(FU[u, .], K*(H+1))
    st_matrix(nF, F)
    st_matrix(nFU, FU)
}

void _xpq_wald0(string scalar nb, string scalar nV, string scalar sx, ///
    string scalar nR, real scalar row)
{
    real rowvector b, ix
    real matrix V, R, Vd
    real scalar Wd, df
    b = st_matrix(nb)
    V = st_matrix(nV)
    ix = _xpq_parse(sx)
    Vd = V[ix, ix]
    Wd = b[ix]*invsym(Vd)*b[ix]'
    df = rank(Vd)
    R = st_matrix(nR)
    R[row, 1] = Wd
    R[row, 2] = df
    R[row, 3] = chi2tail(df, Wd)
    st_matrix(nR, R)
}

end
