*! xtptqr 1.0.0  04dec2026
*! Panel (longitudinal) multi-kink quantile regression: BRISQ / profile / grid
*! estimation, number of kinks by SIC or backward/forward selection, unit fixed
*! effects (dummies, Canay two-step, correlated random effects), within-subject
*! sandwich or cluster-bootstrap inference
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Syntax
*   xtptqr depvar [indepvars] [if] [in], threshold(varname) [options]
* Step -> equation map: help xtptqr_methods.

program define xtptqr, eclass sortpreserve
    version 15.0
    if replay() {
        if ("`e(cmd)'" != "xtptqr") error 301
        syntax [, Level(cilevel) *]
        _xtptqr_display, level(`level') `options'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in], THReshold(varname numeric ts) ///
        [ Quantiles(numlist >0 <1 sort) KINKs(string) KMAX(integer 3)     ///
          SELect(string) CN(string) FE(string) ESTimator(string)           ///
          WCORR(string) ALGorithm(string) RESTarts(integer 20) EPS(real 1e-3) ///
          AVERage VCE(string) BW(string) REPS(integer 200) SEED(string)    ///
          Level(cilevel) TRIM(real 0.05) PROFgrid(integer 40)              ///
          CI(string) SRSbw(real 1) GENerate(name) noLOG GRAPH ]

    gettoken depvar indepvars : varlist

    * ---------------------------------------------------------------- panel
    local ivar ""
    local tvar ""
    capture xtset
    if (!_rc) {
        local ivar "`r(panelvar)'"
        local tvar "`r(timevar)'"
    }

    * ---------------------------------------------------------------- options
    if ("`quantiles'" == "") local quantiles 0.5
    local nq : word count `quantiles'
    local kinks = lower(trim("`kinks'"))
    if ("`kinks'" == "") local kinks "auto"
    if ("`kinks'" != "auto") {
        capture confirm integer number `kinks'
        if (_rc | real("`kinks'") < 0) {
            di as err "kinks() must be a nonnegative integer or auto"
            exit 198
        }
    }
    if (`kmax' < 1) {
        di as err "kmax() must be >= 1"
        exit 198
    }
    local select = lower("`select'")
    if ("`select'" == "") local select "sic"
    if (!inlist("`select'", "sic", "backward", "forward")) {
        di as err "select() must be sic, backward or forward"
        exit 198
    }
    local fe = lower("`fe'")
    if ("`fe'" == "") local fe "none"
    if ("`fe'" == "kgm" | "`fe'" == "koenker") local fe "dummies"
    if ("`fe'" == "canay(modified)" | "`fe'" == "canaymodified") local fe "canaymod"
    if (!inlist("`fe'", "none", "dummies", "canay", "canaymod", "cre")) {
        di as err "fe() must be none, dummies, canay, canaymod or cre"
        exit 198
    }
    local estimator = lower("`estimator'")
    if ("`estimator'" == "") local estimator "wi"
    if (!inlist("`estimator'", "wi", "qif")) {
        di as err "estimator() must be wi or qif"
        exit 198
    }
    local wcorr = lower("`wcorr'")
    if ("`wcorr'" == "") local wcorr "cs"
    if ("`wcorr'" == "exchangeable") local wcorr "cs"
    if (!inlist("`wcorr'", "cs", "ar")) {
        di as err "wcorr() must be cs or ar"
        exit 198
    }
    local ci = lower("`ci'")
    if ("`ci'" == "") local ci "wald"
    if ("`ci'" == "bootstrap") local ci "boot"
    if (!inlist("`ci'", "wald", "srs", "boot")) {
        di as err "ci() must be wald, srs or boot"
        exit 198
    }
    if (`srsbw' <= 0) {
        di as err "srsbw() must be positive"
        exit 198
    }
    local algorithm = lower("`algorithm'")
    if ("`algorithm'" == "") local algorithm "brisq"
    if (!inlist("`algorithm'", "brisq", "profile", "grid")) {
        di as err "algorithm() must be brisq, profile or grid"
        exit 198
    }
    if ("`algorithm'" == "grid" & "`kinks'" != "1") {
        di as err "algorithm(grid) requires kinks(1)"
        exit 198
    }
    if (`restarts' < 0) {
        di as err "restarts() must be >= 0"
        exit 198
    }
    if (`eps' <= 0) {
        di as err "eps() must be positive"
        exit 198
    }
    if (`trim' <= 0 | `trim' >= 0.5) {
        di as err "trim() must lie in (0, 0.5)"
        exit 198
    }
    if (`profgrid' < 5) {
        di as err "profgrid() must be >= 5"
        exit 198
    }
    local bw = lower("`bw'")
    if ("`bw'" == "") local bw "hs"
    if ("`bw'" == "hallsheather") local bw "hs"
    if (!inlist("`bw'", "hs", "bofinger", "chamberlain")) {
        di as err "bw() must be hs, bofinger or chamberlain"
        exit 198
    }
    if ("`seed'" != "") {
        capture confirm integer number `seed'
        if (_rc) {
            di as err "seed() must be an integer"
            exit 198
        }
    }

    * ---------------------------------------------------------------- sample
    marksample touse
    markout `touse' `threshold'
    if ("`ivar'" != "") markout `touse' `ivar'
    qui count if `touse'
    if (r(N) == 0) error 2000
    tsrevar `depvar'
    local yv "`r(varlist)'"
    tsrevar `threshold'
    local xv "`r(varlist)'"
    local zv ""
    if ("`indepvars'" != "") {
        local both : list indepvars & threshold
        if ("`both'" != "") {
            di as err "`threshold' is the kink variable; do not list it among indepvars"
            exit 198
        }
        tsrevar `indepvars'
        local zv "`r(varlist)'"
    }
    markout `touse' `yv' `xv' `zv'

    * unit identifier: the panel variable, or each observation its own unit
    tempvar gidv nobs
    if ("`ivar'" != "") qui gen double `gidv' = `ivar' if `touse'
    else qui gen double `gidv' = _n if `touse'
    if ("`fe'" != "none") {
        if ("`ivar'" == "") {
            di as err "fe(`fe') needs panel data: xtset panelvar [timevar]"
            exit 459
        }
        qui bysort `touse' `gidv': gen long `nobs' = _N if `touse'
        qui replace `touse' = 0 if `nobs' < 2
        qui count if `touse'
        if (r(N) == 0) error 2000
    }
    qui count if `touse'
    local N = r(N)
    qui tab `gidv' if `touse'
    local Ng = r(r)
    local panel = (`Ng' < `N')

    * variance default: within-subject sandwich for panels, nid otherwise
    local vce = lower(trim("`vce'"))
    if ("`vce'" == "") local vce = cond(`panel', "general", "nid")
    if ("`vce'" == "wi" | "`vce'" == "within") local vce "general"
    if ("`vce'" == "cs" | "`vce'" == "exchangeable") local vce "compound"
    if ("`vce'" == "boot") local vce "bootstrap"
    if (!inlist("`vce'", "general", "compound", "ar", "iid", "nid", "bootstrap")) {
        di as err "vce() must be general, compound, ar, iid, nid or bootstrap"
        exit 198
    }
    if (!`panel' & inlist("`vce'", "general", "compound", "ar")) {
        di as txt "(one observation per unit: vce(`vce') reduces to vce(nid))"
        local vce "nid"
    }
    if ("`estimator'" == "qif") {
        if (!`panel') {
            di as err "estimator(qif) needs panel (longitudinal) data with repeated observations"
            exit 459
        }
        if ("`fe'" == "dummies") {
            di as err "estimator(qif) cannot be combined with fe(dummies)"
            exit 198
        }
        if ("`vce'" == "bootstrap") {
            di as err "estimator(qif) uses its own sandwich; vce(bootstrap) is for estimator(wi)"
            exit 198
        }
        local vce "qif"
    }
    if ("`ci'" == "boot" & "`vce'" != "bootstrap") {
        di as err "ci(boot) requires vce(bootstrap)"
        exit 198
    }
    if ("`vce'" == "bootstrap" & `reps' < 20) {
        di as err "vce(bootstrap) needs reps() >= 20"
        exit 198
    }

    * K-selection penalty C_n
    local cn = lower(trim("`cn'"))
    * default: C_n = 1 for panels (Wan et al. 2023, eq. 8), C_n = ln n for
    * independent data (the choice of Zhong et al. 2022, Sec. 4)
    if ("`cn'" == "") local cn = cond(`panel', "1", "log")
    if ("`cn'" == "log") local cnval = ln(`N')
    else if ("`cn'" == "loglog") local cnval = ln(ln(`N'))
    else {
        capture confirm number `cn'
        if (_rc | real("`cn'") <= 0) {
            di as err "cn() must be log, loglog or a positive number"
            exit 198
        }
        local cnval = real("`cn'")
    }

    * covariate names (columns of the working design)
    local znames ""
    foreach v of local indepvars {
        local nm = subinstr("`v'", ".", "_", .)
        local znames "`znames' `nm'"
    }
    local xname = subinstr("`threshold'", ".", "_", .)
    if ("`fe'" == "cre") {
        local mnames "m_`xname'"
        foreach v of local znames {
            local mnames "`mnames' m_`v'"
        }
        local znames "`znames' `mnames'"
    }
    if ("`fe'" == "canaymod") local znames "`znames' ahat"
    if ("`fe'" != "dummies") local znames "`znames' _cons"

    * ---------------------------------------------------------------- engine
    if ("`seed'" != "") set seed `seed'
    sort `gidv' `tvar'
    tempvar ahat
    qui gen double `ahat' = .
    local Kspec = cond("`kinks'" == "auto", "auto", "`kinks'")
    local logn = ("`log'" == "")
    local vcearg = cond("`vce'" == "qif", "general", "`vce'")
    local avn = ("`average'" != "")
    matrix __pq_opt = (`kmax', `cnval', `restarts', `avn', `eps', `reps', `trim', `profgrid', `logn', `level', `srsbw')
    matrix __pq_tau = J(1, `nq', .)
    forvalues j = 1/`nq' {
        local q : word `j' of `quantiles'
        matrix __pq_tau[1, `j'] = `q'
    }
    if (`logn') di as txt _n "Fitting kink quantile regressions on `threshold'"
    capture noisily xtptqr_engine _pq_main("`yv'", "`xv'", "`zv'", "`gidv'", ///
        "`touse'", "`fe'", "`Kspec'", "`select'", "`algorithm'", "`vcearg'", "`bw'", "`ahat'", ///
        "`estimator'", "`wcorr'", "`ci'")
    local rc = _rc
    capture matrix drop __pq_opt
    if (`rc') {
        _xtptqr_cleanup `nq'
        exit `rc'
    }

    * ---------------------------------------------------------------- post
    tempname b V bj Vj kmat kse Ks sc ic
    local Kmax 0
    forvalues j = 1/`nq' {
        local K`j' = __pq_sc`j'[1, 1]
        local Kmax = max(`Kmax', `K`j'')
    }
    matrix `kmat' = J(`nq', max(`Kmax', 1), .)
    matrix `kse' = J(`nq', max(`Kmax', 1), .)
    matrix `Ks' = J(1, `nq', .)
    matrix `sc' = J(`nq', 7, .)
    local eqlist ""
    forvalues j = 1/`nq' {
        local q : word `j' of `quantiles'
        local eq = "q" + subinstr(strofreal(100*`q', "%9.0g"), ".", "_", .)
        local eqlist "`eqlist' `eq'"
        local K = `K`j''
        local cn_j "`xname'"
        forvalues k = 1/`K' {
            local cn_j "`cn_j' dslope`k'"
        }
        local cn_j "`cn_j' `znames'"
        forvalues k = 1/`K' {
            local cn_j "`cn_j' kink`k'"
        }
        matrix `bj' = __pq_b`j'
        matrix `Vj' = __pq_V`j'
        local nc : word count `cn_j'
        if (colsof(`bj') != `nc') {
            di as err "internal error: `nc' names for " colsof(`bj') " coefficients"
            _xtptqr_cleanup `nq'
            exit 498
        }
        matrix colnames `bj' = `cn_j'
        matrix coleq `bj' = `eq'
        matrix rownames `Vj' = `cn_j'
        matrix colnames `Vj' = `cn_j'
        matrix roweq `Vj' = `eq'
        matrix coleq `Vj' = `eq'
        if (`j' == 1) {
            matrix `b' = `bj'
            matrix `V' = `Vj'
        }
        else {
            local p0 = colsof(`b')
            matrix `b' = (`b', `bj')
            matrix `V' = (`V', J(`p0', `nc', 0) \ J(`nc', `p0', 0), `Vj')
            matrix colnames `V' = `: colfullnames `b''
            matrix rownames `V' = `: colfullnames `b''
        }
        matrix `Ks'[1, `j'] = `K'
        forvalues k = 1/`K' {
            local c = `nc' - `K' + `k'
            matrix `kmat'[`j', `k'] = `bj'[1, `c']
            matrix `kse'[`j', `k'] = sqrt(`Vj'[`c', `c'])
        }
        matrix `sc'[`j', 1] = `q'
        forvalues c = 1/6 {
            matrix `sc'[`j', `c' + 1] = __pq_sc`j'[1, `c']
        }
    }
    local qnames ""
    foreach q of local quantiles {
        local qnames "`qnames' tau=`q'"
    }
    matrix rownames `kmat' = `eqlist'
    matrix rownames `kse' = `eqlist'
    matrix colnames `Ks' = `eqlist'
    matrix rownames `sc' = `eqlist'
    matrix colnames `sc' = tau K S_n SIC h sparsity converged
    local kc ""
    forvalues k = 1/`=max(`Kmax', 1)' {
        local kc "`kc' t`k'"
    }
    matrix colnames `kmat' = `kc'
    matrix colnames `kse' = `kc'

    tempvar es
    qui gen byte `es' = `touse'
    ereturn post `b' `V', esample(`es') depname(`depvar') obs(`N')
    ereturn scalar N_g = `Ng'
    ereturn scalar n_q = `nq'
    ereturn scalar Kmax = `Kmax'
    ereturn scalar kmax = `kmax'
    ereturn scalar cn = `cnval'
    ereturn scalar restarts = `restarts'
    ereturn scalar eps = `eps'
    ereturn scalar trim = `trim'
    ereturn scalar level = `level'
    ereturn scalar panel = `panel'
    if ("`vce'" == "bootstrap") ereturn scalar reps = `reps'
    ereturn scalar K_mean = __pq_Kmu
    ereturn matrix kinks = `kmat'
    ereturn matrix kinks_se = `kse'
    ereturn matrix K = `Ks'
    ereturn matrix stats = `sc'
    if ("`fe'" == "canay" | "`fe'" == "canaymod") {
        tempname tm
        matrix `tm' = __pq_tmu
        ereturn matrix kinks_mean = `tm'
    }
    forvalues j = 1/`nq' {
        local eq : word `j' of `eqlist'
        tempname m1 m2 m3 m4 m5
        matrix `m1' = __pq_ic`j'
        matrix colnames `m1' = k S_n_over_n SIC converged
        ereturn matrix ic_`eq' = `m1'
        matrix `m2' = __pq_sl`j'
        matrix colnames `m2' = slope se
        ereturn matrix slopes_`eq' = `m2'
        matrix `m3' = __pq_pr`j'
        matrix colnames `m3' = kink t S_n_over_n
        ereturn matrix profile_`eq' = `m3'
        if (__pq_rst`j'[1, 1] < .) {
            matrix `m4' = __pq_rst`j'
            ereturn matrix restarts_`eq' = `m4'
        }
        if ("`vce'" == "bootstrap") {
            matrix `m5' = __pq_bd`j'
            ereturn matrix boot_`eq' = `m5'
        }
        if (__pq_sc`j'[1, 1] > 0) {
            tempname m6
            matrix `m6' = __pq_ci`j'
            matrix colnames `m6' = lower upper
            ereturn matrix kci_`eq' = `m6'
        }
    }
    _xtptqr_cleanup `nq'

    ereturn local eqnames "`eqlist'"
    ereturn local quantiles "`quantiles'"
    ereturn local threshold "`threshold'"
    ereturn local indepvars "`indepvars'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local fe "`fe'"
    ereturn local kspec "`kinks'"
    ereturn local select "`select'"
    ereturn local cnrule "`cn'"
    ereturn local estimator "`estimator'"
    ereturn local algorithm "`algorithm'"
    ereturn local average = cond(`avn', "average", "best")
    ereturn local vce "`vce'"
    ereturn local ci "`ci'"
    ereturn local wcorr "`wcorr'"
    ereturn scalar srsbw = `srsbw'
    ereturn local vcetype = cond("`vce'" == "bootstrap", "Bootstrap", "Sandwich")
    ereturn local bw "`bw'"
    ereturn local seed "`seed'"
    ereturn local title "Multi-kink quantile regression"
    ereturn local predict "xtptqr_p"
    ereturn local estat_cmd "xtptqr_estat"
    ereturn local cmdline `"xtptqr `0'"'
    ereturn local cmd "xtptqr"

    if ("`fe'" == "canay" | "`fe'" == "canaymod") {
        tempvar one
        tempname AH
        qui bysort `gidv' (`touse'): gen byte `one' = (_n == _N) if e(sample)
        mkmat `ivar' `ahat' if `one' == 1, matrix(`AH')
        matrix colnames `AH' = unit ahat
        ereturn matrix ahat = `AH'
    }
    if ("`generate'" != "" & ("`fe'" == "canay" | "`fe'" == "canaymod")) {
        qui gen double `generate' = `ahat' if e(sample)
        label variable `generate' "Canay first-step unit effect"
    }
    _xtptqr_display, level(`level')
    if ("`graph'" != "") xtptqrplot all
end

program define _xtptqr_cleanup
    args nq
    capture matrix drop __pq_opt __pq_tau __pq_tmu
    capture scalar drop __pq_N __pq_Ng __pq_Kmu __pq_pol
    forvalues j = 1/`nq' {
        foreach m in b V ic rst pr sl bd sc ci pc {
            capture matrix drop __pq_`m'`j'
        }
    }
end

* ------------------------------------------------------------------ display
program define _xtptqr_display
    syntax [, Level(cilevel) noHEADer]
    local z = invnormal(1 - (1 - `level'/100)/2)
    local x "`e(threshold)'"
    if ("`header'" == "") {
        local fel "none"
        if ("`e(fe)'" == "dummies") local fel "unit dummies (Koenker 2004)"
        if ("`e(fe)'" == "canay") local fel "Canay (2011) two-step"
        if ("`e(fe)'" == "canaymod") local fel "Canay, alpha_i as regressor"
        if ("`e(fe)'" == "cre") local fel "correlated random effects"
        local al "BRISQ (`e(restarts)' restarts)"
        if ("`e(algorithm)'" == "profile") local al "profiled Nelder-Mead"
        if ("`e(algorithm)'" == "grid") local al "exact grid search"
        if ("`e(kspec)'" == "auto") {
            local kl = cond("`e(select)'" == "sic", "SIC over 0..`e(kmax)'", "`e(select)' selection, kmax = `e(kmax)'")
        }
        else local kl "fixed, kinks(`e(kspec)')"
        local vl "within-subject sandwich (`e(vce)')"
        if ("`e(vce)'" == "nid") local vl "Hendricks-Koenker sandwich (nid)"
        if ("`e(vce)'" == "iid") local vl "iid sparsity"
        if ("`e(vce)'" == "qif") local vl "QIF sandwich (`e(wcorr)' basis)"
        if ("`e(vce)'" == "bootstrap") local vl = cond(e(panel), "cluster bootstrap, `e(reps)' reps", "bootstrap, `e(reps)' reps")
        di
        di as txt "Multi-kink quantile regression" _col(49) "Number of obs" _col(67) "=" as res %10.0fc e(N)
        di as txt "Kink variable: " as res abbrev("`x'", 20) ///
            _col(49) as txt "Number of units" _col(67) "=" as res %10.0fc e(N_g)
        di as txt "Unit effects: " as res "`fel'" ///
            _col(49) as txt "Quantiles" _col(67) "=" as res %10.0f e(n_q)
        di as txt "Algorithm: " as res "`al'"
        di as txt "Number of kinks: " as res "`kl'"
        if ("`e(kspec)'" == "auto") di as txt "Penalty C_n: " as res "`e(cnrule)'" as txt " (= " as res %6.3f e(cn) as txt ")"
        di as txt "Std. errors: " as res "`vl'"
        if ("`e(estimator)'" == "qif") di as txt "Estimator: " as res "QIF with induced smoothing (Wan et al. 2023, eq. 7)"
        local cl "Wald"
        if ("`e(ci)'" == "srs") local cl "smoothed rank score inversion (Zhong et al. 2022)"
        if ("`e(ci)'" == "boot") local cl "percentile bootstrap"
        di as txt "Kink intervals: " as res "`cl'"
        if ("`e(fe)'" == "canay" | "`e(fe)'" == "canaymod") {
            di as txt "First step (within LS kink model): " as res e(K_mean) as txt " kink(s)" _c
            if (e(K_mean) > 0) {
                tempname tm
                matrix `tm' = e(kinks_mean)
                di as txt " at" _c
                forvalues k = 1/`=colsof(`tm')' {
                    di as res " " %9.0g `tm'[1, `k'] _c
                }
            }
            di
        }
    }
    tempname b V st sl
    matrix `b' = e(b)
    matrix `V' = e(V)
    matrix `st' = e(stats)
    local nq = e(n_q)
    local cilab = "[`level'% conf. interval]"
    forvalues j = 1/`nq' {
        local eq : word `j' of `e(eqnames)'
        local q : word `j' of `e(quantiles)'
        local K = `st'[`j', 2]
        matrix `sl' = e(slopes_`eq')
        di
        di as txt "{hline 13}{c TT}{hline 64}"
        di as txt %12s "tau = `q'" " {c |}" as txt "  K = " as res `K' ///
            as txt "   S_n = " as res %11.4f `st'[`j', 3] as txt "   SIC = " as res %9.4f `st'[`j', 4] _c
        if (`st'[`j', 7] == 0) di as err "  (not converged)"
        else di
        di as txt "{hline 13}{c +}{hline 64}"
        di as txt %12s abbrev("`e(depvar)'", 12) " {c |}" _col(19) "Coef." _col(28) "Std. err." _col(42) "z" ///
            _col(47) "P>|z|" _col(56) "`cilab'"
        di as txt "{hline 13}{c +}{hline 64}"
        if (`K' > 0) {
            di as txt _col(14) "{c |} " as res "Kink locations"
            tempname kc
            matrix `kc' = e(kci_`eq')
            forvalues k = 1/`K' {
                _xtptqr_row `eq' kink`k' "t`k'" `z' `=`kc'[`k', 1]' `=`kc'[`k', 2]'
            }
            di as txt "{hline 13}{c +}{hline 64}"
        }
        di as txt _col(14) "{c |} " as res "Slope parameters"
        local xn = subinstr("`x'", ".", "_", .)
        _xtptqr_row `eq' `xn' "`=abbrev("`x'", 12)'" `z'
        forvalues k = 1/`K' {
            _xtptqr_row `eq' dslope`k' "(x-t`k')+" `z'
        }
        if (`K' > 0) {
            di as txt "{hline 13}{c +}{hline 64}"
            di as txt _col(14) "{c |} " as res "Regime slopes (beta_0 + ... + beta_k)"
            forvalues k = 0/`K' {
                if (`k' == 0) local rl "x < t1"
                else if (`k' == `K') local rl "x >= t`K'"
                else local rl "t`k' <= x < t`=`k'+1'"
                local s = `sl'[`k'+1, 1]
                local se = `sl'[`k'+1, 2]
                _xtptqr_numrow "`rl'" `s' `se' `z'
            }
        }
        local zc : colnames `b'
        local ze : coleq `b'
        local hasz 0
        local p = colsof(`b')
        forvalues c = 1/`p' {
            local nm : word `c' of `zc'
            local ee : word `c' of `ze'
            if ("`ee'" != "`eq'") continue
            if ("`nm'" == "`xn'" | substr("`nm'", 1, 6) == "dslope" | substr("`nm'", 1, 4) == "kink") continue
            if (!`hasz') {
                di as txt "{hline 13}{c +}{hline 64}"
                di as txt _col(14) "{c |} " as res "Other covariates"
                local hasz 1
            }
            _xtptqr_row `eq' `nm' "`=abbrev("`nm'", 12)'" `z'
        }
        di as txt "{hline 13}{c BT}{hline 64}"
    }
    di as txt "*** p<0.01, ** p<0.05, * p<0.10.  z tests of the kink locations are against 0."
    if (`nq' > 1) di as txt "Cross-quantile covariances are not estimated (set to zero in e(V))."
end

program define _xtptqr_row
    args eq nm lab z lo hi
    local coef = _b[`eq':`nm']
    local se = _se[`eq':`nm']
    _xtptqr_numrow "`lab'" `coef' `se' `z' `lo' `hi'
end

program define _xtptqr_numrow
    args lab coef se z lo hi
    local t = `coef'/`se'
    local p = 2*normal(-abs(`t'))
    local st ""
    if (`p' < 0.10) local st "*"
    if (`p' < 0.05) local st "**"
    if (`p' < 0.01) local st "***"
    if ("`lo'" == "") local lo = `coef' - `z'*`se'
    if ("`hi'" == "") local hi = `coef' + `z'*`se'
    di as txt %12s "`lab'" " {c |}" as res _col(16) %9.0g `coef' _col(27) %9.0g `se' ///
        _col(38) %7.2f `t' _col(46) %6.3f `p' _col(55) %9.0g `lo' _col(66) %9.0g `hi' ///
        as txt " `st'"
end
