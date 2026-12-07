*! xtptqrhp 1.0.0  04dec2026
*! Panel multi-kink quantile regression with latent homogeneous structure
*! (Sun, Wan, Zhang and Zhong 2024): unit-by-unit preliminary fits with SIC,
*! binary-segmentation homogeneity pursuit of kinks, segment slopes,
*! covariate effects and intercepts, grouped final estimation
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptqrhp, eclass sortpreserve
    version 15.0
    if replay() {
        if ("`e(cmd)'" != "xtptqrhp") error 301
        syntax [, Level(cilevel)]
        _xtptqrhp_display, level(`level')
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in], THReshold(varname numeric ts) ///
        [ Quantile(real 0.5) KMAX(integer 2) DN(string) RESTarts(integer 10) ///
          CRITerion(string) FOLDs(integer 5) MAXCand(integer 20)             ///
          DELta(numlist max=4 >=0) NMSELect TRIM(real 0.05) SEED(string)     ///
          Level(cilevel) noLOG GRAPH ]

    gettoken depvar indepvars : varlist
    capture xtset
    if (_rc) {
        di as err "data must be xtset: xtset panelvar [timevar]"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if (`quantile' <= 0 | `quantile' >= 1) {
        di as err "quantile() must lie in (0,1)"
        exit 198
    }
    if (`kmax' < 0) {
        di as err "kmax() must be >= 0"
        exit 198
    }
    if (`restarts' < 0) {
        di as err "restarts() must be >= 0"
        exit 198
    }
    if (`folds' < 2) {
        di as err "folds() must be >= 2"
        exit 198
    }
    if (`maxcand' < 1) {
        di as err "maxcand() must be >= 1"
        exit 198
    }
    if (`trim' <= 0 | `trim' >= 0.5) {
        di as err "trim() must lie in (0, 0.5)"
        exit 198
    }
    local criterion = lower("`criterion'")
    if ("`criterion'" == "") local criterion "bic"
    if ("`criterion'" == "cvpe") local criterion "cv"
    if (!inlist("`criterion'", "bic", "cv")) {
        di as err "criterion() must be bic or cv"
        exit 198
    }
    local dn = lower(trim("`dn'"))
    if ("`dn'" == "" | "`dn'" == "log") local dnv -1
    else {
        capture confirm number `dn'
        if (_rc | real("`dn'") <= 0) {
            di as err "dn() must be log or a positive number"
            exit 198
        }
        local dnv = real("`dn'")
    }
    if ("`dn'" == "") local dn "log"
    * delta: one value for every class, or (t alpha gamma c)
    local d1 .
    local d2 .
    local d3 .
    local d4 .
    if ("`delta'" != "") {
        local nd : word count `delta'
        if (`nd' == 1) {
            forvalues j = 1/4 {
                local d`j' `delta'
            }
        }
        else if (`nd' == 4) {
            forvalues j = 1/4 {
                local d`j' : word `j' of `delta'
            }
        }
        else {
            di as err "delta() takes one value or four values (t alpha gamma c)"
            exit 198
        }
    }
    if ("`seed'" != "") {
        capture confirm integer number `seed'
        if (_rc) {
            di as err "seed() must be an integer"
            exit 198
        }
        set seed `seed'
    }

    marksample touse
    markout `touse' `threshold' `ivar'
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
    local p : word count `indepvars'
    tempvar nobs
    qui bysort `touse' `ivar': gen long `nobs' = _N if `touse'
    qui summ `nobs' if `touse'
    if (r(N) == 0) error 2000
    local minobs = 2*(2 + `p' + 2*`kmax') + 5
    if (r(min) < `minobs') {
        di as err "every unit needs at least `minobs' observations for kmax(`kmax') (smallest: " r(min) ")"
        exit 2001
    }
    qui count if `touse'
    local N = r(N)
    qui tab `ivar' if `touse'
    local m = r(r)
    if (`m' < 2) {
        di as err "homogeneity pursuit needs at least two units"
        exit 2001
    }

    sort `ivar' `tvar'
    tempname uid
    qui levelsof `ivar' if `touse', local(ulev)
    matrix `uid' = J(`m', 1, .)
    local i 0
    foreach u of local ulev {
        local ++i
        matrix `uid'[`i', 1] = `u'
    }
    local logn = ("`log'" == "")
    local nms = ("`nmselect'" != "")
    matrix __pq_hopt = (`quantile', `kmax', `dnv', `restarts', `folds', `maxcand', ///
        `d1', `d2', `d3', `d4', `logn', `trim', `nms')
    capture noisily xtptqr_engine _pq_hpmain("`yv'", "`xv'", "`zv'", "`ivar'", "`touse'", "`criterion'")
    local rc = _rc
    capture matrix drop __pq_hopt
    if (`rc') {
        _xtptqrhp_clean
        exit `rc'
    }

    * ---------------------------------------------------------------- post
    local Nt = __pq_hNt
    local Na = __pq_hNa
    local Nc = __pq_hNc
    tempname b V Ng U TI AI CR
    matrix `b' = __pq_hb
    matrix `V' = __pq_hV
    matrix `Ng' = __pq_hNg
    matrix `U' = __pq_hunit
    matrix `TI' = __pq_htit
    matrix `AI' = __pq_hait
    matrix `CR' = __pq_hcrit
    local obj = __pq_hobj
    local bic = __pq_hbic
    local names ""
    local eqs ""
    forvalues g = 1/`Nc' {
        local names "`names' g`g'"
        local eqs "`eqs' c"
    }
    forvalues g = 1/`Na' {
        local names "`names' g`g'"
        local eqs "`eqs' alpha"
    }
    local l 0
    foreach v of local indepvars {
        local ++l
        local ng = `Ng'[1, `l']
        local vn = substr(subinstr("`v'", ".", "_", .), 1, 24)
        forvalues g = 1/`ng' {
            local names "`names' g`g'"
            local eqs "`eqs' gamma_`vn'"
        }
    }
    forvalues g = 1/`Nt' {
        local names "`names' g`g'"
        local eqs "`eqs' kink"
    }
    matrix colnames `b' = `names'
    matrix coleq `b' = `eqs'
    matrix colnames `V' = `names'
    matrix coleq `V' = `eqs'
    matrix rownames `V' = `names'
    matrix roweq `V' = `eqs'
    * unit table: id, K preliminary, SIC, K refined (3.6), K used, c group,
    * gamma groups, c preliminary, gamma preliminary
    matrix `U' = (`uid', `U'[1..., 2...])
    local uc "unit K_prelim SIC K_refined K c_group"
    foreach v of local indepvars {
        local vn = substr(subinstr("`v'", ".", "_", .), 1, 20)
        local uc "`uc' g_`vn'"
    }
    local uc "`uc' c_prelim"
    foreach v of local indepvars {
        local vn = substr(subinstr("`v'", ".", "_", .), 1, 20)
        local uc "`uc' p_`vn'"
    }
    matrix colnames `U' = `uc'
    if (`TI'[1, 1] < .) {
        forvalues r = 1/`=rowsof(`TI')' {
            matrix `TI'[`r', 1] = `uid'[`TI'[`r', 1], 1]
        }
    }
    forvalues r = 1/`=rowsof(`AI')' {
        matrix `AI'[`r', 1] = `uid'[`AI'[`r', 1], 1]
    }
    matrix colnames `TI' = unit k prelim group final
    matrix colnames `AI' = unit k prelim group final
    matrix colnames `CR' = class delta groups criterion loss
    _xtptqrhp_clean

    local df = colsof(`b')
    tempvar es
    qui gen byte `es' = `touse'
    ereturn post `b' `V', esample(`es') depname(`depvar') obs(`N')
    ereturn scalar N_g = `m'
    ereturn scalar tau = `quantile'
    ereturn scalar kmax = `kmax'
    ereturn scalar N_t = `Nt'
    ereturn scalar N_alpha = `Na'
    ereturn scalar N_c = `Nc'
    ereturn scalar df = `df'
    ereturn scalar loss = `obj'
    ereturn scalar bic = `bic'
    ereturn scalar folds = `folds'
    ereturn scalar restarts = `restarts'
    ereturn scalar level = `level'
    ereturn matrix units = `U'
    ereturn matrix kink_items = `TI'
    ereturn matrix slope_items = `AI'
    ereturn matrix crit = `CR'
    ereturn matrix N_gamma = `Ng'
    ereturn local threshold "`threshold'"
    ereturn local indepvars "`indepvars'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local criterion "`criterion'"
    ereturn local dn "`dn'"
    ereturn local delta "`delta'"
    ereturn local seed "`seed'"
    ereturn local title "Multi-kink QR with latent homogeneous structure"
    ereturn local cmdline `"xtptqrhp `0'"'
    ereturn local cmd "xtptqrhp"
    _xtptqrhp_display, level(`level')
    if ("`graph'" != "") xtptqrplot groups
end

program define _xtptqrhp_clean
    foreach m in __pq_hb __pq_hV __pq_hcrit __pq_hunit __pq_htit __pq_hait __pq_hNg __pq_hopt __pq_tmu {
        capture matrix drop `m'
    }
    foreach s in __pq_hNt __pq_hNa __pq_hNc __pq_hobj __pq_hbic __pq_hm __pq_hn __pq_N __pq_Ng __pq_Kmu __pq_pol {
        capture scalar drop `s'
    }
end

program define _xtptqrhp_display
    syntax [, Level(cilevel)]
    local z = invnormal(1 - (1 - `level'/100)/2)
    di
    di as txt "Multi-kink QR with latent group structure" _col(49) "Number of obs" _col(67) "=" as res %10.0fc e(N)
    di as txt "(Sun, Wan, Zhang and Zhong 2024)" _col(49) "Number of units" _col(67) "=" as res %10.0fc e(N_g)
    di as txt "Kink variable: " as res abbrev("`e(threshold)'", 20) _col(49) as txt "Quantile" _col(67) "=" as res %10.3f e(tau)
    di as txt "Partition criterion: " as res cond("`e(criterion)'" == "bic", "BIC(delta)", "`e(folds)'-fold CVPE") ///
        _col(49) as txt "Check loss" _col(67) "=" as res %10.3f e(loss)
    di as txt "SIC penalty D_n: " as res "`e(dn)'" _col(49) as txt "BIC" _col(67) "=" as res %10.4f e(bic)
    di as txt "Groups: kinks " as res e(N_t) as txt ", slopes " as res e(N_alpha) as txt ", intercepts " as res e(N_c) _c
    if ("`e(indepvars)'" != "") {
        tempname ng
        matrix `ng' = e(N_gamma)
        local l 0
        local zl "`e(indepvars)'"
        foreach v of local zl {
            local ++l
            di as txt ", `v' " as res `ng'[1, `l'] _c
        }
    }
    di
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local eqs : coleq `b'
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt %12s abbrev("`e(depvar)'", 12) " {c |}" _col(19) "Coef." _col(28) "Std. err." _col(42) "z" ///
        _col(47) "P>|z|" _col(56) "[`level'% conf. interval]"
    local prev ""
    local p = colsof(`b')
    forvalues c = 1/`p' {
        local eq : word `c' of `eqs'
        local nm : word `c' of `names'
        if ("`eq'" != "`prev'") {
            di as txt "{hline 13}{c +}{hline 64}"
            local lab "`eq'"
            if ("`eq'" == "c") local lab "Intercept c_i1"
            if ("`eq'" == "alpha") local lab "Segment slopes alpha"
            if ("`eq'" == "kink") local lab "Kink locations t"
            if (substr("`eq'", 1, 6) == "gamma_") local lab "Effect of `=substr("`eq'", 7, .)'"
            di as txt _col(14) "{c |} " as res "`lab'"
            local prev "`eq'"
        }
        local co = `b'[1, `c']
        local se = sqrt(`V'[`c', `c'])
        local t = `co'/`se'
        local pv = 2*normal(-abs(`t'))
        local st = cond(`pv' < .01, "***", cond(`pv' < .05, "**", cond(`pv' < .10, "*", "")))
        di as txt %12s "group `=substr("`nm'", 2, .)'" " {c |}" as res _col(16) %9.0g `co' _col(27) %9.0g `se' ///
            _col(38) %7.2f `t' _col(46) %6.3f `pv' _col(55) %9.0g `co'-`z'*`se' _col(66) %9.0g `co'+`z'*`se' ///
            as txt " `st'"
    }
    di as txt "{hline 13}{c BT}{hline 64}"
    di as txt "Std. errors: within-subject sandwich at the estimated partition (oracle form)."
    * membership of the kink groups
    if (e(N_t) > 0) {
        tempname TI
        matrix `TI' = e(kink_items)
        di as txt _n "Kink groups (unit:kink order)"
        forvalues g = 1/`=e(N_t)' {
            local mem ""
            forvalues r = 1/`=rowsof(`TI')' {
                if (`TI'[`r', 4] == `g') local mem "`mem' `=`TI'[`r', 1]':`=`TI'[`r', 2]'"
            }
            local mem = trim("`mem'")
            if (strlen("`mem'") > 64) local mem = substr("`mem'", 1, 60) + " ..."
            di as txt %12s "group `g'" " {c |} " as res "`mem'"
        }
    }
    tempname U
    matrix `U' = e(units)
    local nk ""
    forvalues k = 0/`=e(kmax)' {
        local cnt 0
        forvalues r = 1/`=rowsof(`U')' {
            if (`U'[`r', 5] == `k') local ++cnt
        }
        local nk "`nk'  K=`k': `cnt'"
    }
    di as txt "Units by number of kinks:" as res "`nk'"
end
