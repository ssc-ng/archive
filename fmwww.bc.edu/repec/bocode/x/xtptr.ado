*! xtptr 1.0.0  04dec2026
*! Extended Hansen panel threshold regression: any number of thresholds,
*! unbalanced panels, multi-way fixed effects, wild (cluster) bootstrap,
*! LR / heteroskedastic LR / grid-bootstrap confidence sets, panel kink model
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Syntax
*   xtptr depvar [indepvars] [if] [in], rx(varlist) qx(varname) [options]
*   xtptr depvar [indepvars] [if] [in], kink(varname) [options]
* See help xtptr and help xtptr_methods for the step -> equation map.

program define xtptr, eclass sortpreserve
    version 14.0
    if replay() {
        if ("`e(cmd)'" != "xtptr") error 301
        _xtptr_display `0'
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, RX(varlist numeric ts) ///
        QX(varname numeric ts) KINK(varname numeric ts) THnum(integer 1) ///
        SELect(string) MAXth(integer 3) noREFine TRANSform(string) ///
        ABSorb(varlist) GRID(string) TRIM(numlist >=0 <0.5) ///
        REPS(numlist integer >=0) BOOTstrap(string) BWeight(string) ///
        SEED(string) CI(string) GBReps(integer 199) GBPoints(integer 10) ///
        Level(cilevel) VCE(string) SIGlevel(real 0.05) KINKtest(string) ///
        GRIDRange(numlist min=2 max=2 ascending) noLOG GRAPH ]

    * ---------------------------------------------------------------- panel
    capture xtset
    if (_rc) {
        di as err "data must be xtset (panel and time variables) before using xtptr"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "xtptr needs both a panel and a time variable: xtset panelvar timevar"
        exit 459
    }

    * ---------------------------------------------------------------- model
    local model "jump"
    if ("`kink'" != "") {
        local model "kink"
        if ("`rx'" != "" | "`qx'" != "") {
            di as err "kink() cannot be combined with rx() or qx(); the kink variable is its own threshold variable"
            exit 198
        }
    }
    else {
        if ("`rx'" == "" | "`qx'" == "") {
            di as err "specify rx() and qx() (threshold model) or kink() (kink model)"
            exit 198
        }
    }
    gettoken depvar indepvars : varlist
    if ("`model'" == "jump") {
        local both : list indepvars & rx
        if ("`both'" != "") {
            di as err "`both' cannot be both regime-independent (indepvars) and regime-dependent (rx())"
            exit 198
        }
    }

    * ---------------------------------------------------------------- options
    local transform = lower("`transform'")
    if ("`transform'" == "" | "`transform'" == "within") local tr 1
    else if ("`transform'" == "hansen") local tr 2
    else {
        di as err "transform() must be within or hansen"
        exit 198
    }
    if (`tr' == 2 & "`absorb'" != "") {
        di as err "transform(hansen) cannot be combined with absorb()"
        exit 198
    }
    local sel = lower("`select'")
    local seln 0
    if ("`sel'" == "seq") local seln 1
    else if ("`sel'" == "bic") local seln 2
    else if ("`sel'" == "aic") local seln 3
    else if ("`sel'" == "hq") local seln 4
    else if ("`sel'" == "bic2") local seln 5
    else if ("`sel'" == "bic3") local seln 6
    else if ("`sel'" != "") {
        di as err "select() must be seq, bic, aic, hq, bic2 or bic3"
        exit 198
    }
    if (`thnum' < 0) {
        di as err "thnum() must be >= 0"
        exit 198
    }
    if (`maxth' < 1) {
        di as err "maxth() must be >= 1"
        exit 198
    }
    local mfit = `thnum'
    if (`seln' > 0) local mfit = `maxth'
    if ("`model'" == "kink") local mfit 1

    local gridn 400
    if ("`grid'" != "") {
        if (lower("`grid'") == "distinct") local gridn 0
        else {
            capture confirm integer number `grid'
            if (_rc | `grid' < 10) {
                di as err "grid() must be an integer >= 10 or distinct"
                exit 198
            }
            local gridn = `grid'
        }
    }
    * trims and reps: one value per threshold; the last value is recycled
    local mt = max(`mfit', 1)
    tempname trimm repsm
    matrix `trimm' = J(1, `mt', 0.01)
    if ("`model'" == "kink") matrix `trimm' = J(1, `mt', 0.05)
    if ("`trim'" != "") {
        local nt : word count `trim'
        forvalues j = 1/`mt' {
            local w = min(`j', `nt')
            local v : word `w' of `trim'
            matrix `trimm'[1, `j'] = `v'
        }
    }
    matrix `repsm' = J(1, `mt', 300)
    if ("`reps'" != "") {
        local nr : word count `reps'
        forvalues j = 1/`mt' {
            local w = min(`j', `nr')
            local v : word `w' of `reps'
            matrix `repsm'[1, `j'] = `v'
        }
    }
    if ("`model'" == "kink" & `tr' == 2) {
        di as err "the kink model uses transform(within)"
        exit 198
    }
    if ("`gridrange'" != "" & "`model'" != "kink") {
        di as err "gridrange() is available with kink() only"
        exit 198
    }
    local bs = lower("`bootstrap'")
    if ("`bs'" == "") {
        if (`tr' == 2) local bs "resid"
        else if ("`model'" == "kink") local bs "wild"
        else local bs "wildcluster"
    }
    if ("`bs'" == "resid" | "`bs'" == "residual") local bsn 1
    else if ("`bs'" == "wild") local bsn 2
    else if ("`bs'" == "wildcluster" | "`bs'" == "wcb") local bsn 3
    else {
        di as err "bootstrap() must be resid, wild or wildcluster"
        exit 198
    }
    if ("`model'" == "kink" & `bsn' == 1) {
        di as err "the kink model uses bootstrap(wild) or bootstrap(wildcluster)"
        exit 198
    }
    if (`tr' == 2 & `bsn' != 1) {
        di as err "transform(hansen) supports only bootstrap(resid), as in Hansen (1999)"
        exit 198
    }
    local ws = lower("`bweight'")
    if ("`ws'" == "") local wsn 0
    else if ("`ws'" == "rademacher") local wsn 1
    else if ("`ws'" == "mammen") local wsn 2
    else if ("`ws'" == "webb") local wsn 3
    else if ("`ws'" == "normal") local wsn 4
    else if ("`ws'" == "gamma") local wsn 5
    else {
        di as err "bweight() must be rademacher, mammen, webb, normal or gamma"
        exit 198
    }
    local seedn = .
    if ("`seed'" != "") {
        capture confirm integer number `seed'
        if (_rc) {
            di as err "seed() must be an integer"
            exit 198
        }
        local seedn = `seed'
    }
    local cim = lower("`ci'")
    if ("`cim'" == "" | "`cim'" == "lr") local cin 1
    else if ("`cim'" == "lrhet") local cin 2
    else if ("`cim'" == "gridboot") local cin 3
    else if ("`cim'" == "boot" & "`model'" == "kink") local cin 4
    else {
        di as err "ci() must be lr, lrhet or gridboot (kink model: lr or boot)"
        exit 198
    }
    if (`cin' == 3 & `tr' == 2) {
        di as err "ci(gridboot) requires transform(within)"
        exit 198
    }
    local vcen 1
    local clv ""
    local vce = trim("`vce'")
    if ("`vce'" != "") {
        gettoken v1 v2 : vce
        local v1 = lower("`v1'")
        if ("`v1'" == "conventional" | "`v1'" == "ols") local vcen 1
        else if (substr("`v1'", 1, 3) == "rob") local vcen 2
        else if (substr("`v1'", 1, 2) == "cl") {
            local vcen 3
            local clv = trim("`v2'")
            if ("`clv'" == "") local clv "`ivar'"
            confirm numeric variable `clv'
        }
        else {
            di as err "vce() must be conventional, robust or cluster clustvar"
            exit 198
        }
    }
    if ("`model'" == "kink" & "`vce'" == "") {
        local vcen 3
        local clv "`ivar'"
    }
    local ktn 1
    if ("`kinktest'" != "") {
        local kt = lower("`kinktest'")
        if ("`kt'" == "wald") local ktn 1
        else if ("`kt'" == "f") local ktn 2
        else {
            di as err "kinktest() must be wald or f"
            exit 198
        }
    }
    if (`siglevel' <= 0 | `siglevel' >= 1) {
        di as err "siglevel() must lie in (0,1)"
        exit 198
    }

    * ---------------------------------------------------------------- sample
    marksample touse
    markout `touse' `rx' `qx' `kink' `ivar' `tvar'
    if ("`absorb'" != "") markout `touse' `absorb', strok
    if ("`clv'" != "") markout `touse' `clv'
    qui count if `touse'
    if (r(N) == 0) error 2000

    * time-series operators -> temporary variables
    tsrevar `depvar'
    local yv "`r(varlist)'"
    local xv ""
    if ("`indepvars'" != "") {
        tsrevar `indepvars'
        local xv "`r(varlist)'"
    }
    local rv ""
    local qv ""
    if ("`model'" == "jump") {
        tsrevar `rx'
        local rv "`r(varlist)'"
        tsrevar `qx'
        local qv "`r(varlist)'"
    }
    else {
        tsrevar `kink'
        local qv "`r(varlist)'"
    }
    markout `touse' `yv' `xv' `rv' `qv'
    * units with a single observation carry no within information
    tempvar nobs
    qui bysort `touse' `ivar': gen long `nobs' = _N if `touse'
    qui replace `touse' = 0 if `nobs' < 2
    if (`tr' == 2) {
        qui count if `touse' & `nobs' < 3
        if (r(N) > 0) {
            di as err "transform(hansen) needs at least 3 periods per unit"
            exit 459
        }
    }
    qui count if `touse'
    if (r(N) == 0) error 2000

    * absorbed effects -> group codes
    local absg ""
    foreach a of local absorb {
        tempvar g
        qui egen long `g' = group(`a') if `touse'
        local absg "`absg' `g'"
    }
    local clg ""
    if ("`clv'" != "") {
        tempvar cg
        qui egen long `cg' = group(`clv') if `touse'
        local clg "`cg'"
    }

    * weights default: Webb if fewer than 12 clusters, else Rademacher
    if (`wsn' == 0 & "`model'" == "kink") local wsn 4
    if (`wsn' == 0) {
        qui tab `ivar' if `touse'
        if (r(r) < 12) local wsn 3
        else local wsn 1
    }

    sort `ivar' `tvar'
    local refn = ("`refine'" == "")
    local logn = ("`log'" == "")
    local modn = 1 + ("`model'" == "kink")
    tempname opt
    matrix `opt' = (`tr', `thnum', `seln', `maxth', `gridn', `bsn', `wsn', ///
        `seedn', `cin', `level', `vcen', `refn', `logn', ///
        `siglevel', `gbreps', `gbpoints', `modn', `ktn', 1)
    matrix __ptr_opt = `opt'
    matrix __ptr_trim = `trimm'
    matrix __ptr_reps = `repsm'
    matrix __ptr_krange = J(1, 1, .)
    if ("`gridrange'" != "") {
        local gr1 : word 1 of `gridrange'
        local gr2 : word 2 of `gridrange'
        matrix __ptr_krange = (`gr1', `gr2')
    }
    capture noisily {
        if ("`model'" == "jump") {
            xtptr_engine _ptr_main("`yv'", "`xv'", "`rv'", "`qv'", "`ivar'", "`tvar'", "`touse'", "`absg'", "`clg'")
        }
        else {
            xtptr_engine _ptr_kmain("`yv'", "`xv'", "`qv'", "`ivar'", "`tvar'", "`touse'", "`absg'", "`clg'")
        }
    }
    local rc = _rc
    capture matrix drop __ptr_opt __ptr_trim __ptr_reps __ptr_krange
    if (`rc') {
        _xtptr_cleanup
        exit `rc'
    }

    * ---------------------------------------------------------------- post
    if ("`model'" == "jump") _xtptr_postjump, depvar(`depvar') indepvars(`indepvars') ///
        rx(`rx') qx(`qx') touse(`touse') ivar(`ivar') tvar(`tvar')
    else _xtptr_postkink, depvar(`depvar') indepvars(`indepvars') kink(`kink') ///
        touse(`touse') ivar(`ivar') tvar(`tvar')

    tempvar one es
    qui gen byte `es' = e(sample)
    qui bysort `es' `ivar': gen byte `one' = (_n == 1) if `es'
    qui summ `nobs' if `es' & `one'
    ereturn scalar g_min = r(min)
    ereturn scalar g_avg = r(mean)
    ereturn scalar g_max = r(max)
    ereturn scalar level = `level'
    ereturn scalar siglevel = `siglevel'
    ereturn scalar grid = `gridn'
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local transform = cond(`tr' == 1, "within", "hansen")
    ereturn local absorb "`absorb'"
    ereturn local bootstrap = word("resid wild wildcluster", `bsn')
    ereturn local bweight = word("rademacher mammen webb normal gamma", `wsn')
    if ("`model'" == "jump") ereturn local ci = word("lr lrhet gridboot", `cin')
    else ereturn local ci = word("lr lr lr boot", `cin')
    ereturn local select "`sel'"
    ereturn local refine = cond("`refine'" == "", "refine", "norefine")
    ereturn local vce = word("conventional robust cluster", `vcen')
    ereturn local vcetype = word("Conventional Robust Cluster", `vcen')
    if (`vcen' == 3) ereturn local clustvar "`clv'"
    ereturn local seed "`seed'"
    ereturn local predict "xtptr_p"
    ereturn local estat_cmd "xtptr_estat"
    ereturn local model "`model'"
    ereturn local cmdline `"xtptr `0'"'
    ereturn local cmd "xtptr"
    _xtptr_display, level(`level')
    if ("`graph'" != "") xtptrplot all
end

program define _xtptr_cleanup
    foreach m in b V thr Ft IC grid regs GB1 GB2 GB3 kfit Wg bootW bootF krange {
        capture matrix drop __ptr_`m'
    }
    forvalues j = 1/20 {
        capture matrix drop __ptr_LR`j'
        capture matrix drop __ptr_GB`j'
        capture matrix drop __ptr_bootF`j'
    }
    foreach s in rss N Nr n neff G dfa df_r cache mhat {
        capture scalar drop __ptr_`s'
    }
end

program define _xtptr_postjump, eclass
    syntax , depvar(string) touse(string) ivar(string) tvar(string) ///
        [indepvars(string) rx(string) qx(string)]
    local m = __ptr_mhat
    tempname b V thr Ft IC grid regs
    matrix `b' = __ptr_b
    matrix `V' = __ptr_V
    local names ""
    foreach v of local indepvars {
        local names "`names' Common:`v'"
    }
    forvalues j = 1/`=`m' + 1' {
        foreach v of local rx {
            local names "`names' Regime`j':`v'"
        }
    }
    matrix colnames `b' = `names'
    matrix colnames `V' = `names'
    matrix rownames `V' = `names'
    local N = __ptr_N
    local dfr = __ptr_df_r
    ereturn post `b' `V', esample(`touse') depname(`depvar') obs(`N') dof(`dfr')
    ereturn scalar N_g = __ptr_n
    ereturn scalar N_reg = __ptr_Nr
    ereturn scalar N_eff = __ptr_neff
    ereturn scalar df_a = __ptr_dfa
    ereturn scalar rss = __ptr_rss
    ereturn scalar sigma2 = __ptr_rss / __ptr_neff
    ereturn scalar nth = `m'
    ereturn scalar ngrid = __ptr_G
    if (`m' > 0) {
        matrix `thr' = __ptr_thr
        matrix colnames `thr' = gamma lower upper pieces ssr xi gridpos
        local rn ""
        forvalues j = 1/`m' {
            local rn "`rn' gamma`j'"
            ereturn scalar gamma`j' = `thr'[`j', 1]
            tempname L
            matrix `L' = __ptr_LR`j'
            matrix colnames `L' = gamma lr crit
            ereturn matrix LR`j' = `L'
            capture confirm matrix __ptr_GB`j'
            if (!_rc) {
                tempname GBm
                matrix `GBm' = __ptr_GB`j'
                matrix colnames `GBm' = gamma fstar
                ereturn matrix GB`j' = `GBm'
            }
        }
        matrix rownames `thr' = `rn'
        ereturn matrix thresholds = `thr'
    }
    matrix `Ft' = __ptr_Ft
    local nt = rowsof(`Ft')
    matrix colnames `Ft' = F p cv90 cv95 cv99 ssr reps
    local rn ""
    forvalues j = 1/`nt' {
        local rn "`rn' `=`j'-1'vs`j'"
        capture confirm matrix __ptr_bootF`j'
        if (!_rc) {
            tempname BF
            matrix `BF' = __ptr_bootF`j'
            ereturn matrix bootF`j' = `BF'
        }
        ereturn scalar F`j' = `Ft'[`j', 1]
        ereturn scalar p`j' = `Ft'[`j', 2]
    }
    matrix rownames `Ft' = `rn'
    ereturn matrix Ftest = `Ft'
    matrix `IC' = __ptr_IC
    matrix colnames `IC' = m ssr logsig2 bic aic hq bic2 bic3
    ereturn matrix IC = `IC'
    matrix `grid' = __ptr_grid
    ereturn matrix tgrid = `grid'
    matrix `regs' = __ptr_regs
    local cn "`tvar'"
    forvalues j = 1/`=`m' + 1' {
        local cn "`cn' regime`j'"
    }
    matrix colnames `regs' = `cn'
    ereturn matrix regshare = `regs'
    ereturn local depvar "`depvar'"
    ereturn local indepvars "`indepvars'"
    ereturn local rx "`rx'"
    ereturn local qx "`qx'"
    ereturn local title "Panel threshold regression"
    _xtptr_cleanup
end

program define _xtptr_postkink, eclass
    syntax , depvar(string) touse(string) ivar(string) tvar(string) kink(string) ///
        [indepvars(string)]
    tempname b V
    matrix `b' = __ptr_b
    matrix `V' = __ptr_V
    local names "Kink:`kink'_minus Kink:`kink'_plus"
    foreach v of local indepvars {
        local names "`names' Common:`v'"
    }
    local names "`names' Threshold:gamma"
    matrix colnames `b' = `names'
    matrix colnames `V' = `names'
    matrix rownames `V' = `names'
    local N = __ptr_N
    local dfr = __ptr_df_r
    ereturn post `b' `V', esample(`touse') depname(`depvar') obs(`N') dof(`dfr')
    ereturn scalar N_g = __ptr_n
    ereturn scalar N_reg = __ptr_Nr
    ereturn scalar N_eff = __ptr_neff
    ereturn scalar df_a = __ptr_dfa
    ereturn scalar rss = __ptr_rss
    ereturn scalar sigma2 = __ptr_rss / __ptr_neff
    ereturn scalar nth = 1
    ereturn scalar ngrid = __ptr_G
    foreach s in supW supF pW pF cvW90 cvW95 cvW99 cvF90 cvF95 cvF99 kreps gam_lo gam_hi gam_pieces crit nW {
        capture ereturn scalar `s' = __ptr_k_`s'
        capture scalar drop __ptr_k_`s'
    }
    ereturn scalar gamma1 = _b[Threshold:gamma]
    foreach mname in LR1 Wg kfit bootW bootF {
        capture confirm matrix __ptr_`mname'
        if (!_rc) {
            tempname M
            matrix `M' = __ptr_`mname'
            ereturn matrix `mname' = `M'
            capture matrix drop __ptr_`mname'
        }
    }
    tempname grid
    matrix `grid' = __ptr_grid
    ereturn matrix tgrid = `grid'
    ereturn local depvar "`depvar'"
    ereturn local indepvars "`indepvars'"
    ereturn local kinkvar "`kink'"
    ereturn local qx "`kink'"
    ereturn local title "Panel kink regression"
    _xtptr_cleanup
end

* ====================================================================== display
program define _xtptr_display
    syntax [, Level(cilevel)]
    if ("`e(model)'" == "kink") {
        _xtptr_kdisplay, level(`level')
        exit
    }
    local m = e(nth)
    di
    local tl "Panel threshold regression (Hansen 1999)"
    di as txt "`tl'" _col(49) "Number of obs" _col(67) "=" as res %10.0fc e(N)
    local fe "`e(ivar)'"
    if ("`e(absorb)'" != "") local fe "`e(ivar)' `e(absorb)'"
    di as txt "Fixed effects: " as res "`fe'" ///
        _col(49) as txt "Number of groups" _col(67) "=" as res %10.0fc e(N_g)
    di as txt "Threshold variable: " as res "`e(qx)'" ///
        _col(49) as txt "Obs per group: min" _col(67) "=" as res %10.0f e(g_min)
    local tlab "within"
    if ("`e(transform)'" == "hansen") local tlab "within, last period deleted (Hansen)"
    di as txt "Transformation: " as res "`tlab'" ///
        _col(49) as txt _col(62) "avg" _col(67) "=" as res %10.1f e(g_avg)
    local slab "fixed by thnum()"
    if ("`e(select)'" == "seq") local slab "sequential bootstrap tests"
    else if ("`e(select)'" != "") local slab = "selected by " + upper("`e(select)'") + ", Gonzalo-Pitarakis"
    di as txt "Number of thresholds: " as res "`m'" as txt " (`slab')" ///
        _col(49) as txt _col(62) "max" _col(67) "=" as res %10.0f e(g_max)
    di as txt "RSS = " as res %12.6g e(rss) as txt "   sigma2 = " as res %9.6g e(sigma2) ///
        _col(49) as txt "Grid points" _col(67) "=" as res %10.0f e(ngrid)

    * thresholds
    if (`m' > 0) {
        tempname T
        matrix `T' = e(thresholds)
        local cil "LR inversion"
        if ("`e(ci)'" == "lrhet") local cil "LR/eta^2, Hansen 2000"
        if ("`e(ci)'" == "gridboot") local cil "grid bootstrap, HLS 2019"
        di
        di as txt "Threshold estimates and `e(level)'% confidence sets (`cil')"
        di as txt "{hline 13}{c TT}{hline 64}"
        di as txt _col(14) "{c |}" _col(19) "Estimate" _col(33) "Lower" _col(45) "Upper" ///
            _col(54) "Pieces" _col(67) "SSR"
        di as txt "{hline 13}{c +}{hline 64}"
        forvalues j = 1/`m' {
            di as txt %12s "gamma_`j'" " {c |}" as res _col(16) %11.0g `T'[`j', 1] ///
                _col(29) %11.0g `T'[`j', 2] _col(41) %11.0g `T'[`j', 3] ///
                _col(56) %4.0f `T'[`j', 4] _col(62) %14.0g `T'[`j', 5]
        }
        di as txt "{hline 13}{c BT}{hline 64}"
        local anyp 0
        forvalues j = 1/`m' {
            if (`T'[`j', 4] > 1 & `T'[`j', 4] < .) local anyp 1
        }
        if (`anyp') di as txt "Pieces > 1: the set is a union of intervals; Lower/Upper give its hull."
        if ("`e(ci)'" != "lr") di as txt "Scale xi-hat: " _c
        if ("`e(ci)'" != "lr") {
            forvalues j = 1/`m' {
                di as res %8.4f `T'[`j', 6] _c
            }
            di
        }
    }

    * tests
    tempname F
    matrix `F' = e(Ftest)
    local nt = rowsof(`F')
    local brep = `F'[1, 7]
    di
    if (`brep' > 0 & `brep' < .) {
        di as txt "Tests for the number of thresholds (bootstrap: `e(bootstrap)'" _c
        if ("`e(bootstrap)'" != "resid") di as txt ", `e(bweight)' weights" _c
        di as txt ")"
    }
    else di as txt "Tests for the number of thresholds (no bootstrap: reps(0))"
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt _col(5) "H0 vs H1" _col(14) "{c |}" _col(22) "F" _col(29) "p-value" ///
        _col(43) "10%" _col(54) "5%" _col(65) "1%" _col(72) "Reps"
    di as txt "{hline 13}{c +}{hline 64}"
    forvalues j = 1/`nt' {
        local p = `F'[`j', 2]
        local st ""
        if (`p' < 0.10) local st "*"
        if (`p' < 0.05) local st "**"
        if (`p' < 0.01) local st "***"
        di as txt _col(5) "`=`j'-1' vs `j'" _col(14) "{c |}" as res _col(16) %9.3f `F'[`j', 1] ///
            _col(28) %6.3f `p' as txt " `st'" as res _col(38) %8.3f `F'[`j', 3] ///
            _col(49) %8.3f `F'[`j', 4] _col(60) %8.3f `F'[`j', 5] _col(70) %6.0f `F'[`j', 7]
    }
    di as txt "{hline 13}{c BT}{hline 64}"
    di as txt "F = (SSR(m-1) - SSR(m)) / sigma2(m), Hansen (1999) eqs. (12) and (21)."
    if !(`brep' > 0 & `brep' < .) {
        di as txt "Note: F has no standard distribution (the threshold is not identified"
        di as txt "under H0), so p-values and critical values come only from the bootstrap."
        di as txt "Specify reps(#), e.g. reps(300), to obtain them."
    }

    * coefficients
    local cilab = "[`level'% conf. interval]"
    di
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt %12s abbrev("`e(depvar)'", 12) " {c |}" _col(19) "Coef." _col(28) "Std. err." _col(42) "t" ///
        _col(47) "P>|t|" _col(58) "`cilab'"
    di as txt "{hline 13}{c +}{hline 64}"
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local df = e(df_r)
    if ("`e(indepvars)'" != "") {
        di as txt _col(14) "{c |} " as res "Regime-independent"
        foreach v in `e(indepvars)' {
            local j = colnumb(`b', "Common:`v'")
            _xtptr_row "`v'" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level' `df'
        }
    }
    if (`m' > 0) {
        tempname T
        matrix `T' = e(thresholds)
    }
    forvalues r = 1/`=`m' + 1' {
        di as txt "{hline 13}{c +}{hline 64}"
        if (`m' == 0) local rl "Linear model (no threshold)"
        else if (`r' == 1) local rl = "Regime 1: `e(qx)' < " + strtrim(string(`T'[1, 1], "%10.4g"))
        else if (`r' == `m' + 1) local rl = "Regime `r': `e(qx)' >= " + strtrim(string(`T'[`m', 1], "%10.4g"))
        else local rl = "Regime `r': " + strtrim(string(`T'[`r' - 1, 1], "%10.4g")) + " <= `e(qx)' < " + strtrim(string(`T'[`r', 1], "%10.4g"))
        di as txt _col(14) "{c |} " as res "`rl'"
        foreach v in `e(rx)' {
            local j = colnumb(`b', "Regime`r':`v'")
            _xtptr_row "`v'" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level' `df'
        }
    }
    di as txt "{hline 13}{c BT}{hline 64}"
    local vl "`e(vcetype)'"
    if ("`e(vce)'" == "cluster") local vl "Cluster (`e(clustvar)')"
    di as txt "Std. errors: `vl'.  *** p<0.01, ** p<0.05, * p<0.10"
end

program define _xtptr_row
    args name coef se level df nostar
    local z = `coef' / `se'
    local p = 2 * ttail(`df', abs(`z'))
    local q = invttail(`df', (1 - `level' / 100) / 2)
    local lo = `coef' - `q' * `se'
    local hi = `coef' + `q' * `se'
    local st ""
    if ("`nostar'" == "") {
        if (`p' < 0.10) local st "*"
        if (`p' < 0.05) local st "**"
        if (`p' < 0.01) local st "***"
    }
    local nm = abbrev("`name'", 12)
    di as txt %12s "`nm'" " {c |}" as res _col(16) %9.0g `coef' _col(27) %9.0g `se' ///
        _col(38) %7.2f `z' _col(46) %6.3f `p' _col(55) %9.0g `lo' _col(66) %9.0g `hi' ///
        as txt " `st'"
end

program define _xtptr_kdisplay
    syntax [, Level(cilevel)]
    di
    di as txt "Panel kink regression (Zhang-Zhou-Jiang 2017)" _col(49) "Number of obs" _col(67) "=" as res %10.0fc e(N)
    local fe "`e(ivar)'"
    if ("`e(absorb)'" != "") local fe "`e(ivar)' `e(absorb)'"
    di as txt "Fixed effects: " as res "`fe'" ///
        _col(49) as txt "Number of groups" _col(67) "=" as res %10.0fc e(N_g)
    di as txt "Kink variable: " as res "`e(kinkvar)'" ///
        _col(49) as txt "Obs per group: min" _col(67) "=" as res %10.0f e(g_min)
    di as txt "Model: y = b-(x-g)_- + b+(x-g)_+ + z'b + u_i + e" ///
        _col(49) as txt _col(62) "avg" _col(67) "=" as res %10.1f e(g_avg)
    di as txt "RSS = " as res %12.6g e(rss) as txt "   sigma2 = " as res %9.6g e(sigma2) ///
        _col(49) as txt _col(62) "max" _col(67) "=" as res %10.0f e(g_max)

    local cilab = "[`level'% conf. interval]"
    di
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt %12s abbrev("`e(depvar)'", 12) " {c |}" _col(19) "Coef." _col(28) "Std. err." _col(42) "t" ///
        _col(47) "P>|t|" _col(58) "`cilab'"
    di as txt "{hline 13}{c +}{hline 64}"
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local df = e(df_r)
    di as txt _col(14) "{c |} " as res "Kink in `e(kinkvar)'"
    local j = colnumb(`b', "Kink:`e(kinkvar)'_minus")
    _xtptr_row "slope below" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level' `df'
    local j = colnumb(`b', "Kink:`e(kinkvar)'_plus")
    _xtptr_row "slope above" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level' `df'
    if ("`e(indepvars)'" != "") {
        di as txt "{hline 13}{c +}{hline 64}"
        di as txt _col(14) "{c |} " as res "Controls"
        foreach v in `e(indepvars)' {
            local j = colnumb(`b', "Common:`v'")
            _xtptr_row "`v'" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level' `df'
        }
    }
    di as txt "{hline 13}{c +}{hline 64}"
    di as txt _col(14) "{c |} " as res "Threshold (kink point)"
    local j = colnumb(`b', "Threshold:gamma")
    _xtptr_row "gamma" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level' `df' nostar
    di as txt "{hline 13}{c BT}{hline 64}"
    local vl "`e(vcetype)'"
    if ("`e(vce)'" == "cluster") local vl "Cluster (`e(clustvar)')"
    di as txt "Std. errors: `vl'; V = G^-1 S G^-1 includes gamma (ZZJ 2017, Thm 2.1)."
    local glo : di %10.0g e(gam_lo)
    local ghi : di %10.0g e(gam_hi)
    local cty "chi2(1)"
    if ("`e(ci)'" == "boot") local cty "bootstrap"
    di as txt "`e(level)'% set for gamma by F(gamma) inversion, `cty' c.v. (Hansen 2017):"
    di as txt _col(14) "[" as res trim("`glo'") as txt ", " as res trim("`ghi'") as txt "]" _c
    if (e(gam_pieces) > 1 & e(gam_pieces) < .) di as txt ", " as res e(gam_pieces) as txt " disjoint pieces" _c
    di
    di
    if (e(kreps) > 0 & e(kreps) < .) di as txt "Test for a kink effect, H0: b- = b+ (bootstrap: `e(bootstrap)', `e(bweight)' weights, " as res e(kreps) as txt " reps)"
    else di as txt "Test for a kink effect, H0: b- = b+ (no bootstrap: reps(0))"
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt _col(14) "{c |}" _col(19) "Statistic" _col(31) "p-value" _col(43) "10%" _col(54) "5%" _col(65) "1%"
    di as txt "{hline 13}{c +}{hline 64}"
    foreach s in W F {
        local lab = cond("`s'" == "W", "sup-Wald", "sup-F")
        local p = e(p`s')
        local st ""
        if (`p' < 0.10) local st "*"
        if (`p' < 0.05) local st "**"
        if (`p' < 0.01) local st "***"
        di as txt %12s "`lab'" " {c |}" as res _col(17) %10.3f e(sup`s') _col(30) %6.3f `p' ///
            as txt " `st'" as res _col(38) %8.3f e(cv`s'90) _col(49) %8.3f e(cv`s'95) _col(60) %8.3f e(cv`s'99)
    }
    di as txt "{hline 13}{c BT}{hline 64}"
    di as txt "sup-Wald: ZZJ (2017) eq. (2.5); G pos. definite at " as res e(nW) as txt "/" as res e(ngrid) ///
        as txt " grid points."
    di as txt "sup-F: Hansen (2017) Sec. 4, Algorithm 1."
    if !(e(kreps) > 0 & e(kreps) < .) {
        di as txt "Note: sup-Wald and sup-F have no standard distribution (the kink point"
        di as txt "is not identified under H0), so p-values and critical values come only"
        di as txt "from the bootstrap. Specify reps(#), e.g. reps(300), to obtain them."
    }
end
