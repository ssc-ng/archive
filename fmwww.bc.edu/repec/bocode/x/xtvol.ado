*! xtvol 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel volatility models: pooled, fixed-effects and mean-group panel GARCH family
program define xtvol, eclass sortpreserve
    version 15
    if replay() {
        if "`e(cmd)'" != "xtvol" error 301
        syntax [, Level(cilevel)]
        _xtvol_display, level(`level')
        exit
    }
    _xtvol_load

    local cmdline `"xtvol `0'"'
    _parse comma lhs rhs : 0
    local rawopts = substr(`"`rhs'"', 2, .)

    syntax varlist(min=1 numeric ts) [if] [in] [,                         ///
        MODel(string) ARCH(integer 1) GARCH(integer 1)                    ///
        noFE VFE INMean(string) HET(varlist numeric ts)                   ///
        DISTribution(string) VCE(string) DELTA(real -1)                   ///
        Wmatrix(name) SPatial(string) noWNORM                             ///
        STForm(string) TRANSition(varname numeric ts)                     ///
        CTHReshold(real -999999) GRID(integer 15) TRIM(real 0.15)         ///
        FIGLags(integer 1000)                                             ///
        MIDAS(varlist numeric) LFPeriod(varname numeric)                  ///
        MLAGs(integer 12) TWOBeta                                         ///
        REALized(varname numeric)                                         ///
        MG MINObs(integer 30)                                             ///
        TECHnique(string) ITERate(integer 300) TRACE                      ///
        Level(cilevel) CMDName(string)                                    ///
        PREDict(string) PREDB(name) PREDBI(name)                          ///
        FCSTeps(integer 0) FCREPs(integer 500) FCMAT(name) FCIDS(name)    ///
        MARGB(name) MARGV(name) MARGRB(name) MARGRV(name)                 ///
        PERSB(name) PERSV(name)                                           ///
        NICB(name) NICV(name) NICR(name) NICGrid(integer 101) NICRange(real 4) ///
        DECAYB(name) DECAYK(integer 50) DECAYR(name)                      ///
        NYBB(name) NYBSims(integer 2000) NYBR(name)                       ///
        prrb(name) prrd(name) prrsteps(integer 0) prrpaths(integer 20)    ///
        prrlev(real 95) prralpha(real 0.05) prrscheme(integer 1)          ///
        prrblen(integer 0) prrwins(real 0) prrmats(string) prrids(name) ]

    /* ------------------------------------------------------------ model */
    if "`model'" == "" local model garch
    local model = lower("`model'")
    if "`model'" == "garch"                                local mcode 1
    else if inlist("`model'", "gjr", "gjrgarch")            local mcode 2
    else if "`model'" == "egarch"                           local mcode 3
    else if inlist("`model'", "aparch", "tgarch", "tarch")  local mcode 4
    else if inlist("`model'", "stgarch", "st")              local mcode 5
    else if "`model'" == "figarch"                          local mcode 6
    else if inlist("`model'", "midas", "garchmidas")        local mcode 7
    else if inlist("`model'", "realized", "rgarch")         local mcode 8
    else {
        di as err "model(`model') not recognized"
        exit 198
    }
    if inlist("`model'", "tgarch", "tarch") & `delta' < 0 local delta 1

    if `arch' < 1 | `garch' < 1 {
        di as err "arch() and garch() must be at least 1"
        exit 198
    }
    if `mcode' > 2 & (`arch' != 1 | `garch' != 1) {
        di as err "arch() and garch() orders above 1 are available for model(garch) and model(gjr) only"
        exit 198
    }

    local distribution = lower("`distribution'")
    if inlist("`distribution'", "", "normal", "gaussian") {
        local dcode 1
        local distlab "Gaussian (QML)"
    }
    else if "`distribution'" == "t" {
        local dcode 2
        local distlab "Student t"
    }
    else {
        di as err "distribution() must be normal or t"
        exit 198
    }

    local inmean = lower("`inmean'")
    if "`inmean'" == ""                                        local imcode 0
    else if inlist("`inmean'", "variance", "var")              local imcode 1
    else if "`inmean'" == "sd"                                 local imcode 2
    else if inlist("`inmean'", "logvariance", "lnvar", "logvar") local imcode 3
    else {
        di as err "inmean() must be variance, sd or logvariance"
        exit 198
    }

    local spA 0
    local spG 0
    if "`wmatrix'" != "" {
        if !inlist(`mcode', 1, 2) {
            di as err "spatial weights are available with model(garch) and model(gjr)"
            exit 198
        }
        if "`spatial'" == "" local spatial "arch garch"
        local spatial = lower("`spatial'")
        local p1 : list posof "arch" in spatial
        local p2 : list posof "garch" in spatial
        local spA = (`p1' > 0)
        local spG = (`p2' > 0)
        if !`spA' & !`spG' {
            di as err "spatial() must contain arch and/or garch"
            exit 198
        }
        capture confirm matrix `wmatrix'
        if _rc {
            di as err "matrix `wmatrix' not found"
            exit 111
        }
    }
    else if "`spatial'" != "" {
        di as err "spatial() requires wmatrix()"
        exit 198
    }

    local stcode 0
    if `mcode' == 5 {
        local stform = lower("`stform'")
        if inlist("`stform'", "", "logistic", "lstgarch")      local stcode 1
        else if inlist("`stform'", "exponential", "estgarch")  local stcode 2
        else if inlist("`stform'", "threshold", "tr")          local stcode 3
        else {
            di as err "stform() must be logistic, exponential or threshold"
            exit 198
        }
    }
    else if "`stform'`transition'" != "" {
        di as err "stform() and transition() require model(stgarch)"
        exit 198
    }
    local cfix .
    if `cthreshold' != -999999 local cfix `cthreshold'

    if `mcode' == 7 {
        if "`midas'" == "" | "`lfperiod'" == "" {
            di as err "model(midas) requires midas() and lfperiod()"
            exit 198
        }
        if "`het'" != "" {
            di as err "het() is not allowed with model(midas); put the variables in midas()"
            exit 198
        }
        if `mlags' < 2 {
            di as err "mlags() must be at least 2"
            exit 198
        }
    }
    else if "`midas'`lfperiod'" != "" {
        di as err "midas() and lfperiod() require model(midas)"
        exit 198
    }
    if `mcode' == 8 & "`realized'" == "" {
        di as err "model(realized) requires realized(varname)"
        exit 198
    }
    if `mcode' != 8 & "`realized'" != "" {
        di as err "realized() requires model(realized)"
        exit 198
    }
    local mgcode = ("`mg'" != "")
    if `mgcode' & ("`vfe'" != "" | "`wmatrix'" != "") {
        di as err "mg cannot be combined with vfe or spatial weights"
        exit 198
    }
    local fecode = ("`fe'" != "nofe")
    if `mgcode' local fecode 0

    /* ----------------------------------------------------------- sample */
    _xt, trequired
    local ivar `r(ivar)'
    local tvar `r(tvar)'
    marksample touse
    markout `touse' `het' `realized'
    if "`realized'" != "" quietly replace `touse' = 0 if `realized' <= 0

    gettoken depname xnames : varlist
    tsrevar `depname'
    local yv `r(varlist)'
    local xv ""
    if "`xnames'" != "" {
        tsrevar `xnames'
        local xv `r(varlist)'
    }
    local zv ""
    if "`het'" != "" {
        tsrevar `het'
        local zv `r(varlist)'
    }

    local stv ""
    if "`transition'" != "" {
        tempvar stv
        quietly gen double `stv' = L.`transition' if `touse'
        markout `touse' `stv'
    }

    local mvars ""
    local mJ 0
    if `mcode' == 7 {
        local mJ : word count `midas'
        tempfile lfdata
        preserve
        quietly keep if `touse'
        quietly keep `ivar' `lfperiod' `midas'
        quietly collapse (mean) `midas', by(`ivar' `lfperiod')
        quietly tsset `ivar' `lfperiod'
        local j 0
        foreach v of local midas {
            local ++j
            forvalues k = 1/`mlags' {
                tempvar m`j'_`k'
                quietly gen double `m`j'_`k'' = L`k'.`v'
                local mvars `mvars' `m`j'_`k''
            }
        }
        quietly keep `ivar' `lfperiod' `mvars'
        quietly save `"`lfdata'"'
        restore
        quietly merge m:1 `ivar' `lfperiod' using `"`lfdata'"', nogenerate keep(master match)
        markout `touse' `mvars'
    }

    quietly count if `touse'
    if r(N) == 0 error 2000

    tempvar gi gt
    quietly egen long `gi' = group(`ivar') if `touse'
    quietly egen long `gt' = group(`tvar') if `touse'
    quietly summarize `gi' if `touse', meanonly
    local NN = r(max)
    quietly summarize `gt' if `touse', meanonly
    local TT = r(max)

    if "`technique'" == "" {
        local technique nr
        if "`vfe'" != "" & `NN' > 20 local technique bfgs
    }
    _xtvol_vceparse `vce'
    local vtype `s(vtype)'
    local dkl `s(dkl)'
    local vcetype `s(vcetype)'
    local vcelab `s(vcelab)'
    local breps `s(breps)'
    local bscheme `s(bscheme)'
    local bsname  `s(bsname)'
    local blen    `s(blen)'
    local bwins   `s(bwins)'
    local bseed   `s(bseed)'
    if `dkl' < 0 local dkl = floor(4*(`TT'/100)^(2/9))
    if `vtype' >= 5 & `mgcode' {
        di as err "vce(bootstrap) is not needed with mg: the mean-group variance is already nonparametric"
        exit 198
    }
    if `vtype' == 6 & (`spA' | `spG') {
        di as err "vce(bootstrap, type(units)) cannot be used with spatial weights; use type(residual)"
        exit 198
    }

    /* ------------------------------------------------- hand over to Mata */
    local xv_touse   `touse'
    local xv_i       `gi'
    local xv_t       `gt'
    local xv_idvar   `ivar'
    local xv_y       `yv'
    local xv_x       `xv'
    local xv_z       `zv'
    local xv_model   `mcode'
    local xv_p       `arch'
    local xv_q       `garch'
    local xv_dist    `dcode'
    local xv_inmean  `imcode'
    local xv_vfe     = ("`vfe'" != "")
    local xv_fe      `fecode'
    local xv_stform  `stcode'
    local xv_stvar   `stv'
    local xv_cfix    `cfix'
    local xv_delta   = cond(`delta' > 0, `delta', .)
    local xv_spA     `spA'
    local xv_spG     `spG'
    local xv_W       `wmatrix'
    local xv_wnorm   = ("`wnorm'" != "nownorm")
    local xv_figK    `figlags'
    local xv_mvars   `mvars'
    local xv_mJ      `mJ'
    local xv_mK      = cond(`mcode' == 7, `mlags', 0)
    local xv_twobeta = ("`twobeta'" != "")
    local xv_rm      `realized'
    local xv_tech    `technique'
    local xv_maxiter `iterate'
    local xv_trace   = ("`trace'" != "")
    local xv_mg      `mgcode'
    local xv_minobs  `minobs'
    local xv_grid    `grid'
    local xv_trim    `trim'
    local xv_xnames  `xnames'
    local xv_znames  `het'
    local xv_mnames  `midas'
    local xv_breps   `breps'
    local xv_bscheme `bscheme'
    local xv_blen    `blen'
    local xv_bwins   `bwins'
    local xv_level   `level'

    mata: xv_build()

    /* ---------------------------------------------- internal services */
    if "`predict'" != "" {
        gettoken pv ptype : predict
        local ptype = trim("`ptype'")
        if "`ptype'" == "variance"      local pcode 1
        else if "`ptype'" == "sd"       local pcode 2
        else if "`ptype'" == "residuals" local pcode 3
        else if "`ptype'" == "stdresid" local pcode 4
        else                            local pcode 5
        quietly gen double `pv' = .
        sort `gi' `gt'
        mata: xv_predict("`predb'", "`predbi'", "`pv'", `pcode', "`touse'")
        exit
    }
    if `fcsteps' > 0 {
        local xv_idsmat `fcids'
        mata: xv_forecast("`predb'", "`predbi'", `fcsteps', `fcreps', "`fcmat'")
        exit
    }
    if "`margb'" != "" {
        mata: xv_margins("`margb'", "`margv'", "`margrb'", "`margrv'")
        exit
    }
    if "`nicb'" != "" {
        mata: xv_nic("`nicb'", "`nicv'", `nicgrid', `nicrange', "`nicr'")
        c_local xvc_hbar `xv_hbar'
        exit
    }
    if "`decayb'" != "" {
        mata: xv_decay("`decayb'", `decayk', "`decayr'")
        exit
    }
    if "`nybb'" != "" {
        mata: xv_nyblom("`nybb'", `nybsims', "`nybr'")
        exit
    }
    if `prrsteps' > 0 {
        local xv_idsmat `prrids'
        mata: xv_prr("`prrb'", "`prrd'", `prrsteps', `prrpaths', `prrlev', `prralpha', `prrscheme', `prrblen', `prrwins', "`prrmats'")
        c_local xvc_prrn `xv_prrn'
        c_local xvc_prrd `xv_prrd'
        exit
    }
    if "`persb'" != "" {
        mata: xv_persrun("`persb'", "`persv'")
        c_local xvc_pers  `xv_pers'
        c_local xvc_perse `xv_perse'
        exit
    }

    /* ------------------------------------------------------- estimate */
    tempname b V ids Bi bci bcb bbias bdraws
    local xv_idsmat `ids'
    local xv_bimat  `Bi'
    local xv_bcimat `bci'
    local xv_bcbcmat `bcb'
    local xv_bbiasmat `bbias'
    local xv_bdrawmat `bdraws'
    if `vtype' >= 5 {
        if `"`bseed'"' != "" set seed `bseed'
        di as txt "(bootstrapping: `breps' replications ...)"
    }
    mata: xv_run("`b'", "`V'", `vtype', `dkl')

    if matmissing(`V') {
        di as txt "(note: the variance matrix could not be computed for all parameters;"
        di as txt " missing entries were set to zero; check identification and convergence)"
        mata: st_replacematrix("`V'", editmissing(st_matrix("`V'"), 0))
    }
    ereturn post `b' `V', esample(`touse') obs(`xv_nobs')
    ereturn scalar N_g       = `xv_N'
    ereturn scalar T         = `xv_T'
    ereturn scalar ll        = `xv_ll'
    ereturn scalar converged = `xv_conv'
    ereturn scalar k         = `xv_k'
    ereturn scalar pers      = `xv_pers'
    ereturn scalar pers_se   = `xv_perse'
    if `xv_pers' > 0 & `xv_pers' < 1 ereturn scalar halflife = ln(.5)/ln(`xv_pers')
    if `mcode' == 5 & `stcode' == 3 {
        ereturn scalar cthreshold = `xv_cfixed'
    }
    if `vtype' == 4 ereturn scalar dklag = `dkl'
    local kic = `xv_k'
    if `mgcode' local kic = `xv_k'*`xv_Nmg'
    ereturn scalar rank = `kic'
    ereturn scalar aic  = -2*`xv_ll' + 2*`kic'
    ereturn scalar bic  = -2*`xv_ll' + `kic'*ln(`xv_nobs')
    ereturn scalar hqic = -2*`xv_ll' + 2*`kic'*ln(ln(`xv_nobs'))
    if `vtype' >= 5 {
        local cn : colfullnames e(b)
        matrix colnames `bci' = `cn'
        matrix rownames `bci' = lower upper
        ereturn matrix ci_percentile = `bci'
        ereturn scalar N_reps = `xv_nreps'
        ereturn scalar N_fail = `xv_nfail'
        ereturn scalar N_nonstat = `xv_nnonstat'
        ereturn scalar bs_blocklen = `blen'
        ereturn scalar bs_winsorize = `bwins'
        matrix colnames `bcb' = `cn'
        matrix rownames `bcb' = lower upper
        ereturn matrix ci_bc = `bcb'
        matrix colnames `bbias' = `cn'
        ereturn matrix bs_bias = `bbias'
        matrix colnames `bdraws' = `cn'
        ereturn matrix b_boot = `bdraws'
        local bst = cond(`vtype' == 5, "residual", "units")
        ereturn local bstype "`bst'"
        ereturn local bs_scheme "`bsname'"
    }
    ereturn matrix ids = `ids'
    if `mgcode' {
        ereturn matrix B_i = `Bi'
        ereturn scalar N_mg     = `xv_Nmg'
        ereturn scalar swamy    = `xv_swamy'
        ereturn scalar swamy_df = `xv_swdf'
        ereturn local mg "1"
    }

    /* titles */
    if `mcode' == 1      local mlab "GARCH(`arch',`garch')"
    else if `mcode' == 2 local mlab "GJR-GARCH(`arch',`garch')"
    else if `mcode' == 3 local mlab "EGARCH(1,1)"
    else if `mcode' == 4 {
        local mlab "APARCH(1,1)"
        if `delta' == 1 local mlab "TGARCH(1,1) [APARCH, delta=1]"
        else if `delta' == 2 local mlab "GJR-type APARCH(1,1) [delta=2]"
    }
    else if `mcode' == 5 {
        if `stcode' == 1      local mlab "Logistic smooth-transition GARCH(1,1)"
        else if `stcode' == 2 local mlab "Exponential smooth-transition GARCH(1,1)"
        else                  local mlab "Threshold GARCH(1,1)"
    }
    else if `mcode' == 6 local mlab "FIGARCH(1,d,1)"
    else if `mcode' == 7 local mlab "GARCH-MIDAS"
    else if `mcode' == 8 local mlab "Realized GARCH(1,1), log-linear"
    if `imcode' > 0 local mlab "`mlab'-in-mean"
    if `spA' | `spG' local mlab "Spatiotemporal `mlab'"
    if `mgcode' local title "Mean-group panel `mlab'"
    else        local title "Panel `mlab'"
    local meanspec = cond(`mgcode', "unit-specific", cond(`fecode', "fixed effects (within)", "pooled with constant"))
    local varspec  = cond("`vfe'" != "", "unit-specific intercepts", cond(`mgcode', "unit-specific", "common intercept"))

    ereturn local meanspec  "`meanspec'"
    ereturn local varspec   "`varspec'"
    ereturn local title     "`title'"
    ereturn local model     "`model'"
    ereturn local dist      "`distlab'"
    ereturn local inmean    "`inmean'"
    ereturn local vce       "`vcelab'"
    if "`vcetype'" != "" ereturn local vcetype "`vcetype'"
    ereturn local technique "`technique'"
    ereturn local hetvars   "`het'"
    ereturn local xvars     "`xnames'"
    ereturn local depvar    "`depname'"
    ereturn local ivar      "`ivar'"
    ereturn local tvar      "`tvar'"
    ereturn local xvvars    "`varlist'"
    ereturn local xvopts    `"`rawopts'"'
    ereturn local cmdline   `"`cmdline'"'
    ereturn local predict   "xtvol_p"
    if "`cmdname'" == "" local cmdname xtvol
    ereturn local cmd2      "`cmdname'"
    ereturn local cmd       "xtvol"

    _xtvol_display, level(`level')
    if `vtype' >= 5 {
        di as txt "Bootstrap: " as res e(N_reps) as txt " usable replications; " ///
            as res e(N_fail) as txt " failed refits and " as res e(N_nonstat) ///
            as txt " non-stationary draws (persistence >= 1) discarded."
        di as txt "Intervals: percentile in e(ci_percentile), bias-corrected in e(ci_bc);" ///
            " bootstrap bias in e(bs_bias); draws in e(b_boot)."
    }
end
