*! version 0.9.39  03dec2026
*! xtdpthresh -- dynamic panel threshold regression (Seo-Shin 2016; Gong-Seo 2026)
*! Duy Chinh Nguyen (IU VNU-HCM) & Nhat Duy Lai (SGU, corresponding). See -help xtdpthresh-.
*! Supported in part by complimentary research access to Google Antigravity.

program define xtdpthresh, eclass sortpreserve
    version 14.0

    // Standard eclass replay: -xtdpthresh- and -xtdpthresh, level()- after
    // estimation redisplay the active results instead of being reparsed as a
    // new model with a missing varlist/qx().
    if replay() {
        if "`e(cmd)'" != "xtdpthresh" error 301
        // v0.9.29: default to the level of the estimation, not c(level).
        syntax [, Level(string)]
        if `"`level'"' == "" {
            local level = e(level)
            if missing(`level') local level = c(level)
        }
        _xdpt_coeftab, level(`level')
        di as text "γ̂ = " as res %9.0g e(gamma) _c
        if !missing(e(gamma_lo)) & !missing(e(gamma_hi)) {
            di as text "   " as res e(level) as text "% CI = [" ///
               as res %9.0g e(gamma_lo) as text ", " as res %9.0g e(gamma_hi) as text "]"
        }
        else di ""
        exit
    }

    // Ensure compiled Mata library lxtdpthresh.mlib is indexed even after adopath ++
    capture mata: mata which xtdpthresh_run()
    if _rc quietly mata: mata mlib index

    // v0.9.38: mark [if] and [in] in the caller's row order, before the
    // sort below; -in- ranges and conditions on _n refer to that order.
    // A condition that needs sorted data (time-series operators) is
    // evaluated after the sort.
    tempvar ifin_mark caller_row
    local ifin_late ""
    local ifin_ok 0
    local ifin_rc5 0
    capture syntax [anything] [if] [in] [, *]
    if !_rc {
        local ifin_ok 1
        mark `ifin_mark' `in'
        if `"`if'"' != "" {
            gettoken ifin_kw ifin_exp : if
            capture quietly replace `ifin_mark' = 0 if !(`ifin_exp')
            if _rc local ifin_late `"`ifin_exp'"'
        }
    }
    else if _rc == 5 {
        local ifin_rc5 1
        quietly gen long `caller_row' = _n
    }

    // v0.9.38: time-series operators in the varlists need the data in
    // panel-time order; sortpreserve restores the user's order on exit
    local _pre_pvar ""
    local _pre_tvar ""
    capture quietly xtset
    if !_rc & !inlist("`r(panelvar)'", "", ".") & !inlist("`r(timevar)'", "", ".") {
        local _pre_pvar "`r(panelvar)'"
        local _pre_tvar "`r(timevar)'"
        sort `_pre_pvar' `_pre_tvar'
    }

    // Capture the full command line BEFORE any parsing (the iv() sub-parser
    // below reuses local 0) so that e(cmdline) can be stored (v0.7.0).
    local cmdline `"`0'"'

    syntax varlist(min=1 numeric ts) [if] [in] ,   ///
        QX(varname numeric)                         ///
        [                                           ///
        EXOgenous(varlist numeric ts)               ///
        KINK                                        ///
        STATIC                                      ///
        TD                                          ///
        COLLAPSE                                    ///
        LEVMAXLAG(string)                           ///
        METHOD(string)                              ///
        GRID(integer 100)                           ///
        SEARCHMode(string)                          ///
        SEARCHMAX(integer -1)                       ///
        SEARCHTol(real 1e-8)                        ///
        GRIDCI(integer 100)                         ///
        CITest(numlist max=1 min=1)                 ///
        GRIDType(string)                            ///
        MINREGime(integer 0)                        ///
        GRIDSample(string)                          ///
        BOOTType(string)                            ///
        HISTory(string)                             ///
        REFine(integer 0)                           ///
        BWscale(real 1.5)                           ///
        TRIM(real 0.10)                             ///
        BOOT(integer 299)                           ///
        RSEED(string)                               ///
        Level(cilevel)                              ///
        NOBOOT                                      ///
        NOWARN                                      ///
        EXPORTGMM                                   ///
        NOTEST                                      ///
        CONTtest                                    ///
        VCE(string)                                 ///
        COEFCItype(string)                          ///
        COEFBoot(string)                            ///
        NOCENTER                                    ///
        VERBOSE                                     ///
        *                                           ///
        ]

    // v0.9.39: parse top-level maxlag()/collapse defaults first, then peel
    // repeatable instrument/regressor options (endogenous(), predetermined(),
    // iv(), gmmiv()) and ylags() one option token at a time while preserving
    // all outer locals against inner -syntax- clobbering.
    if "`levmaxlag'" != "" {
        di as err "levmaxlag() was retired with method(system); use maxlag() for FD/FOD moments"
        exit 198
    }
    local flag_kink     = cond("`kink'" != "", 1, 0)
    local flag_static   = cond("`static'" != "", 1, 0)
    local flag_collapse = cond("`collapse'" != "", 1, 0)

    // Save outer locals before inner -syntax- calls.
    local _sv_varlist    `"`varlist'"'
    local _sv_if         `"`if'"'
    local _sv_in         `"`in'"'
    local _sv_qx         `"`qx'"'
    local _sv_exogenous  `"`exogenous'"'
    local _sv_kink       `"`kink'"'
    local _sv_static     `"`static'"'
    local _sv_td         `"`td'"'
    local _sv_collapse   `"`collapse'"'
    local _sv_levmaxlag  `"`levmaxlag'"'
    local _sv_method     `"`method'"'
    local _sv_grid       `"`grid'"'
    local _sv_searchmode `"`searchmode'"'
    local _sv_searchmax  `"`searchmax'"'
    local _sv_searchtol  `"`searchtol'"'
    local _sv_gridci     `"`gridci'"'
    local _sv_citest     `"`citest'"'
    local _sv_gridtype   `"`gridtype'"'
    local _sv_minregime  `"`minregime'"'
    local _sv_gridsample `"`gridsample'"'
    local _sv_boottype   `"`boottype'"'
    local _sv_history    `"`history'"'
    local _sv_refine     `"`refine'"'
    local _sv_bwscale    `"`bwscale'"'
    local _sv_trim       `"`trim'"'
    local _sv_boot       `"`boot'"'
    local _sv_rseed      `"`rseed'"'
    local _sv_level      `"`level'"'
    local _sv_noboot     `"`noboot'"'
    local _sv_nowarn     `"`nowarn'"'
    local _sv_exportgmm  `"`exportgmm'"'
    local _sv_notest     `"`notest'"'
    local _sv_conttest   `"`conttest'"'
    local _sv_vce        `"`vce'"'
    local _sv_coefcitype `"`coefcitype'"'
    local _sv_coefboot   `"`coefboot'"'
    local _sv_nocenter   `"`nocenter'"'
    local _sv_verbose    `"`verbose'"'
    local _rem_opts = subinstr(`"`options'"', char(9), " ", .)

    // Pre-pass: peel top-level maxlag() regardless of option order, catching
    // empty maxlag() (which Stata's optional syntax otherwise turns into "").
    local _seen_maxlag = 0
    local _raw_maxlag ""
    local _rem_opts2 ""
    while strtrim(`"`_rem_opts'"') != "" {
        if substr(strtrim(`"`_rem_opts'"'), 1, 1) == "(" {
            gettoken _bad_p _rem_opts : _rem_opts, match(_par_m)
            local _opt_tok `"(`_bad_p')"'
        }
        else {
            gettoken _opt_tok _rem_opts : _rem_opts, parse(" ()")
            if substr(strtrim(`"`_rem_opts'"'), 1, 1) == "(" {
                gettoken _opt_par _rem_opts : _rem_opts, match(_par_m)
                local _opt_tok `"`_opt_tok'(`_opt_par')"'
            }
        }
        local 0 `", `_opt_tok'"'
        capture syntax [, MAXLAG(string)]
        if !_rc {
            if `_seen_maxlag' {
                di as err "option maxlag() may not be specified more than once"
                exit 198
            }
            local _seen_maxlag = 1
            if strtrim(`"`maxlag'"') == "" {
                di as err "option maxlag() requires one or two arguments: maxlag(# [#])"
                exit 198
            }
            local _raw_maxlag `"`maxlag'"'
        }
        else {
            local _rem_opts2 `"`_rem_opts2' `_opt_tok'"'
        }
    }
    local _rem_opts `"`_rem_opts2'"'
    local _sv_maxlag `"`_raw_maxlag'"'
    local maxlag `"`_raw_maxlag'"'
    local n_ml : word count `maxlag'
    if `n_ml' > 2 {
        di as err "option maxlag() allows at most two arguments: maxlag(# [#])"
        exit 198
    }
    if `n_ml' == 0 {
        local maxlag_lo = 1
        local maxlag_hi = 1e300
    }
    else if `n_ml' == 1 {
        local _ml1 : word 1 of `maxlag'
        local maxlag_lo = 1
        if "`_ml1'" == "." {
            local maxlag_hi = 1e300
        }
        else {
            cap confirm integer number `_ml1'
            if _rc | `_ml1' < 1 {
                di as err "option maxlag() requires positive integers (or . for no upper limit)"
                exit 198
            }
            local maxlag_hi = `_ml1'
        }
    }
    else {
        local _ml1 : word 1 of `maxlag'
        local _ml2 : word 2 of `maxlag'
        if "`_ml1'" == "." {
            local maxlag_lo = 1
        }
        else {
            cap confirm integer number `_ml1'
            if _rc | `_ml1' < 1 {
                di as err "option maxlag() requires positive integers (or . for open bounds)"
                exit 198
            }
            local maxlag_lo = `_ml1'
        }
        if "`_ml2'" == "." {
            local maxlag_hi = 1e300
        }
        else {
            cap confirm integer number `_ml2'
            if _rc | `_ml2' < 1 {
                di as err "option maxlag() requires positive integers (or . for open bounds)"
                exit 198
            }
            local maxlag_hi = `_ml2'
        }
    }
    if `maxlag_lo' > `maxlag_hi' {
        di as err "maxlag(# #) requires min <= max"
        exit 198
    }

    // Defaults for auto L.depvar and per-variable accumulators
    local ylag_lo  = cond(`maxlag_lo' > 2, `maxlag_lo', 2)
    local ylag_hi  = `maxlag_hi'
    local ylag_col = `flag_collapse'
    local _seen_ylags = 0
    local _custom_ivspec = 0
    local _ylags_disp ""
    local _endog_disp ""
    local _predet_disp ""
    local _gmmiv_disp ""

    local _acc_endog  ""
    local _acc_predet ""
    local _acc_gmmiv  ""
    local _acc_iv     ""
    local endog_lo_vec   ""
    local endog_hi_vec   ""
    local endog_col_vec  ""
    local predet_lo_vec  ""
    local predet_hi_vec  ""
    local predet_col_vec ""
    local gmmiv_lo_vec   ""
    local gmmiv_hi_vec   ""
    local gmmiv_col_vec  ""
    local iv_col_vec     ""
    local _n_iv_clauses  = 0
    local _iv_any_col    = 0
    local _iv_any_nocol  = 0
    local _iv_sub_nocol  = 0

    while strtrim(`"`_rem_opts'"') != "" {
        if substr(strtrim(`"`_rem_opts'"'), 1, 1) == "(" {
            gettoken _bad_p _rem_opts : _rem_opts, match(_par_m)
            local _opt_tok `"(`_bad_p')"'
        }
        else {
            gettoken _opt_tok _rem_opts : _rem_opts, parse(" ()")
            if substr(strtrim(`"`_rem_opts'"'), 1, 1) == "(" {
                gettoken _opt_par _rem_opts : _rem_opts, match(_par_m)
                local _opt_tok `"`_opt_tok'(`_opt_par')"'
            }
        }
        local 0 `", `_opt_tok'"'
        syntax [, IV(string) ENDOgenous(string) PREDetermined(string) ///
                  YLAGs(string) GMMiv(string)]
        if strtrim(`"`iv'"') == "" & strtrim(`"`endogenous'"') == "" & ///
           strtrim(`"`predetermined'"') == "" & strtrim(`"`ylags'"') == "" & ///
           strtrim(`"`gmmiv'"') == "" {
            local _p_op = strpos(`"`_opt_tok'"', "(")
            local _h_op = cond(`_p_op' > 1, substr(`"`_opt_tok'"', 1, `_p_op' - 1), `"`_opt_tok'"')
            di as err `"option `_h_op'() requires arguments"'
            exit 198
        }

        // --- ylags([a [b]] [, collapse nocollapse noiv]) ---
        if `"`ylags'"' != "" {
            local ylags = subinstr(`"`ylags'"', char(9), " ", .)
            if `_seen_ylags' {
                di as err "option ylags() may not be specified more than once"
                exit 198
            }
            if `flag_static' {
                di as err "option ylags() is not allowed with static (no L.depvar in the model)"
                exit 198
            }
            local _seen_ylags = 1
            local _custom_ivspec = 1
            local _yc = strpos(`"`ylags'"', ",")
            if `_yc' > 0 {
                local _ynums = strtrim(substr(`"`ylags'"', 1, `_yc' - 1))
                local _ysub  = substr(`"`ylags'"', `_yc' + 1, .)
            }
            else {
                local _ynums = strtrim(`"`ylags'"')
                local _ysub  ""
            }
            local _ysub = subinstr(`"`_ysub'"', char(9), " ", .)
            local 0 `", `_ysub'"'
            cap noisily syntax [, COLLAPSE NOCOLLAPSE NOIV]
            if _rc {
                local _yrc = _rc
                di as err "  (in ylags(); use ylags([a [b]] [, collapse nocollapse noiv]))"
                exit `_yrc'
            }
            local _has_ycol = 0
            local _has_ynocol = 0
            local _srem `"`_ysub'"'
            while strtrim(`"`_srem'"') != "" {
                if substr(strtrim(`"`_srem'"'), 1, 1) == "(" {
                    gettoken _pgrp _srem : _srem, match(_pm)
                }
                else {
                    gettoken _st _srem : _srem, parse(" ()")
                    if `"`_st'"' == "collapse"   local _has_ycol = 1
                    if `"`_st'"' == "nocollapse" local _has_ynocol = 1
                }
            }
            if `_has_ycol' & `_has_ynocol' {
                di as err "ylags(): collapse and nocollapse may not be combined"
                exit 198
            }
            local _y_cflag = cond(`_has_ycol', "collapse", cond(`_has_ynocol', "nocollapse", ""))
            if "`noiv'" != "" & `"`_ynums'"' != "" {
                di as err "ylags(): noiv may not be combined with lag limits"
                exit 198
            }
            local _ny : word count `_ynums'
            if `_ny' == 0 & "`_y_cflag'" == "" & "`noiv'" == "" {
                di as err "ylags() requires lag limits and/or collapse, nocollapse, or noiv"
                exit 198
            }
            if `_ny' > 2 {
                di as err "ylags() allows at most two lag limits: ylags([a [b]] [, collapse])"
                exit 198
            }
            if "`noiv'" != "" {
                local ylag_lo = 2
                local ylag_hi = 1
            }
            else if `_ny' == 0 {
                local ylag_lo = cond(`maxlag_lo' > 2, `maxlag_lo', 2)
                local ylag_hi = `maxlag_hi'
            }
            else if `_ny' == 1 {
                local _yt1 : word 1 of `_ynums'
                local ylag_lo = 2
                if "`_yt1'" == "." {
                    local ylag_hi = 1e300
                }
                else {
                    cap confirm integer number `_yt1'
                    if _rc | `_yt1' < 2 {
                        di as err "ylags() requires integer lag >= 2 (or . for no upper limit; use ylags(, noiv) to omit)"
                        exit 198
                    }
                    local ylag_hi = `_yt1'
                }
            }
            else {
                local _yt1 : word 1 of `_ynums'
                local _yt2 : word 2 of `_ynums'
                if "`_yt1'" == "." local ylag_lo = 2
                else {
                    cap confirm integer number `_yt1'
                    if _rc | `_yt1' < 2 {
                        di as err "ylags(a b) requires min lag >= 2 for L.depvar (lag 1 is correlated with the transformed error)"
                        exit 198
                    }
                    local ylag_lo = `_yt1'
                }
                if "`_yt2'" == "." local ylag_hi = 1e300
                else {
                    cap confirm integer number `_yt2'
                    if _rc | `_yt2' < 2 {
                        di as err "ylags(a b) requires integer lag >= 2 (or . for no upper limit)"
                        exit 198
                    }
                    local ylag_hi = `_yt2'
                }
                if `ylag_lo' > `ylag_hi' {
                    di as err "ylags(a b) requires a <= b"
                    exit 198
                }
            }
            if "`_y_cflag'" == "collapse"        local ylag_col = 1
            else if "`_y_cflag'" == "nocollapse" local ylag_col = 0
            else                                 local ylag_col = `flag_collapse'
            local _yhi_s = cond(`ylag_hi' >= 1e299, ".", "`ylag_hi'")
            local _ytag = cond(`ylag_hi' < `ylag_lo', "noiv", "`ylag_lo' `_yhi_s'")
            if `ylag_col' local _ytag "`_ytag', collapse"
            local _ylags_disp "`_ytag'"
        }

        // --- endogenous() / predetermined() / gmmiv() ---
        if `"`endogenous'"' != "" | `"`predetermined'"' != "" | `"`gmmiv'"' != "" {
            if `"`endogenous'"' != "" {
                local _ckind "endogenous"
                local _cbody `"`endogenous'"'
                local _cmin  = 2
            }
            else if `"`predetermined'"' != "" {
                local _ckind "predetermined"
                local _cbody `"`predetermined'"'
                local _cmin  = 1
            }
            else {
                local _ckind "gmmiv"
                local _cbody `"`gmmiv'"'
                local _cmin  = 1
            }
            local _cbody = subinstr(`"`_cbody'"', char(9), " ", .)
            local 0 `"`_cbody'"'
            if "`_ckind'" == "gmmiv" {
                cap noisily syntax varlist(numeric ts) [, LAG(string) LAGS(string) LAGLimits(string) COLLAPSE NOCOLLAPSE]
                local noiv ""
            }
            else {
                cap noisily syntax varlist(numeric ts) [, LAG(string) LAGS(string) LAGLimits(string) COLLAPSE NOCOLLAPSE NOIV]
            }
            if _rc {
                local _crc = _rc
                di as err "  (in `_ckind'(); use `_ckind'(varlist [, lag(a [b]) collapse]))"
                exit `_crc'
            }
            local _cvars `"`varlist'"'
            local _clag_str `"`lag'`lags'`laglimits'"'
            local _has_ccol = 0
            local _has_cnocol = 0
            local _n_ltok = 0
            local _c_comma = strpos(`"`_cbody'"', ",")
            if `_c_comma' > 0 {
                local _srem = substr(`"`_cbody'"', `_c_comma' + 1, .)
                while strtrim(`"`_srem'"') != "" {
                    if substr(strtrim(`"`_srem'"'), 1, 1) == "(" {
                        gettoken _pgrp _srem : _srem, match(_pm)
                    }
                    else {
                        gettoken _st _srem : _srem, parse(" ()")
                        if `"`_st'"' == "collapse"   local _has_ccol = 1
                        if `"`_st'"' == "nocollapse" local _has_cnocol = 1
                        if `"`_st'"' == "lag" | `"`_st'"' == "lags" | substr(`"`_st'"', 1, 4) == "lagl" {
                            local ++_n_ltok
                        }
                    }
                }
            }
            if `_n_ltok' > 1 {
                di as err "`_ckind'(): specify only one of lag() / lags() / laglimits()"
                exit 198
            }
            if `_has_ccol' & `_has_cnocol' {
                di as err "`_ckind'(): collapse and nocollapse may not be combined"
                exit 198
            }
            local _c_cflag = cond(`_has_ccol', "collapse", cond(`_has_cnocol', "nocollapse", ""))
            if "`noiv'" != "" & `_n_ltok' > 0 {
                di as err "`_ckind'(): noiv may not be combined with lag()"
                exit 198
            }
            if `_n_ltok' == 1 & strtrim(`"`_clag_str'"') == "" {
                di as err "`_ckind'(): lag() requires one or two arguments: lag(a [b])"
                exit 198
            }
            if `"`_clag_str'"' != "" | "`_c_cflag'" != "" | ///
               "`noiv'" != "" | "`_ckind'" == "gmmiv" {
                local _custom_ivspec = 1
            }
            local _def_lo = cond("`_ckind'" == "predetermined", ///
                cond(`maxlag_lo' > 1, `maxlag_lo', 1), ///
                cond(`maxlag_lo' > 2, `maxlag_lo', 2))
            if "`noiv'" != "" {
                local _clo = `_cmin'
                local _chi = `_cmin' - 1
            }
            else if strtrim(`"`_clag_str'"') == "" {
                local _clo = `_def_lo'
                local _chi = `maxlag_hi'
            }
            else {
                local _ncl : word count `_clag_str'
                if `_ncl' < 1 | `_ncl' > 2 {
                    di as err "`_ckind'(): lag() requires one or two arguments: lag(a [b])"
                    exit 198
                }
                if `_ncl' == 1 {
                    local _ct1 : word 1 of `_clag_str'
                    local _clo = `_def_lo'
                    if "`_ckind'" == "endogenous" local _clo = 2
                    if "`_ckind'" == "predetermined" local _clo = 1
                    if "`_ckind'" == "gmmiv" local _clo = 2
                    if "`_ct1'" == "." local _chi = 1e300
                    else {
                        cap confirm integer number `_ct1'
                        if _rc | `_ct1' < `_cmin' {
                            di as err "`_ckind'(, lag()) requires integer lag >= `_cmin' (or . for no upper limit)"
                            exit 198
                        }
                        if "`_ckind'" == "gmmiv" & `_ct1' == 1 local _clo = 1
                        local _chi = `_ct1'
                    }
                }
                else {
                    local _ct1 : word 1 of `_clag_str'
                    local _ct2 : word 2 of `_clag_str'
                    if "`_ct1'" == "." {
                        local _clo = cond("`_ckind'" == "predetermined", 1, 2)
                    }
                    else {
                        cap confirm integer number `_ct1'
                        if _rc | `_ct1' < `_cmin' {
                            if "`_ckind'" == "endogenous" {
                                di as err "endogenous(, lag(a b)) requires a >= 2 (lag 1 is correlated with the transformed error; use predetermined() if valid)"
                            }
                            else {
                                di as err "`_ckind'(, lag(a b)) requires integer lag >= `_cmin'"
                            }
                            exit 198
                        }
                        local _clo = `_ct1'
                    }
                    if "`_ct2'" == "." local _chi = 1e300
                    else {
                        cap confirm integer number `_ct2'
                        if _rc | `_ct2' < `_cmin' {
                            di as err "`_ckind'(, lag(a b)) requires integer lag >= `_cmin' (or . for no upper limit)"
                            exit 198
                        }
                        local _chi = `_ct2'
                    }
                    if `_clo' > `_chi' {
                        di as err "`_ckind'(, lag(a b)) requires a <= b"
                        exit 198
                    }
                }
            }
            if "`_c_cflag'" == "collapse"        local _ccol = 1
            else if "`_c_cflag'" == "nocollapse" local _ccol = 0
            else                                 local _ccol = `flag_collapse'

            local _chi_s = cond(`_chi' >= 1e299, ".", "`_chi'")
            local _ctag = cond(`_chi' < `_clo', "noiv", "`_clo' `_chi_s'")
            if `_ccol' local _ctag "`_ctag', collapse"

            if "`_ckind'" == "endogenous" {
                local _acc_endog "`_acc_endog' `_cvars'"
                local _endog_disp = cond(`"`_endog_disp'"' == "", ///
                    "`_cvars'(`_ctag')", `"`_endog_disp'; `_cvars'(`_ctag')"')
                foreach _vv of local _cvars {
                    local endog_lo_vec  "`endog_lo_vec' `_clo'"
                    local endog_hi_vec  "`endog_hi_vec' `_chi'"
                    local endog_col_vec "`endog_col_vec' `_ccol'"
                }
            }
            else if "`_ckind'" == "predetermined" {
                local _acc_predet "`_acc_predet' `_cvars'"
                local _predet_disp = cond(`"`_predet_disp'"' == "", ///
                    "`_cvars'(`_ctag')", `"`_predet_disp'; `_cvars'(`_ctag')"')
                foreach _vv of local _cvars {
                    local predet_lo_vec  "`predet_lo_vec' `_clo'"
                    local predet_hi_vec  "`predet_hi_vec' `_chi'"
                    local predet_col_vec "`predet_col_vec' `_ccol'"
                }
            }
            else {
                local _acc_gmmiv "`_acc_gmmiv' `_cvars'"
                local _gmmiv_disp = cond(`"`_gmmiv_disp'"' == "", ///
                    "`_cvars'(`_ctag')", `"`_gmmiv_disp'; `_cvars'(`_ctag')"')
                foreach _vv of local _cvars {
                    local gmmiv_lo_vec  "`gmmiv_lo_vec' `_clo'"
                    local gmmiv_hi_vec  "`gmmiv_hi_vec' `_chi'"
                    local gmmiv_col_vec "`gmmiv_col_vec' `_ccol'"
                }
            }
        }

        // --- iv(varlist [, collapse nocollapse]) ---
        if `"`iv'"' != "" {
            local ++_n_iv_clauses
            local iv = subinstr(`"`iv'"', char(9), " ", .)
            local 0 `"`iv'"'
            cap noisily syntax varlist(numeric ts) [, MAXLAG(string) LAG(string) LAGS(string) LAGLimits(string) COLLAPSE NOCOLLAPSE]
            if _rc {
                local _iv_rc = _rc
                di as err "  (in iv(); use iv(varlist [, collapse]))"
                exit `_iv_rc'
            }
            local _iv_vars `"`varlist'"'
            local _has_icol = 0
            local _has_inocol = 0
            local _has_ilag = (`"`maxlag'`lag'`lags'`laglimits'"' != "")
            local _i_comma = strpos(`"`iv'"', ",")
            if `_i_comma' > 0 {
                local _srem = substr(`"`iv'"', `_i_comma' + 1, .)
                while strtrim(`"`_srem'"') != "" {
                    if substr(strtrim(`"`_srem'"'), 1, 1) == "(" {
                        gettoken _pgrp _srem : _srem, match(_pm)
                    }
                    else {
                        gettoken _st _srem : _srem, parse(" ()")
                        if `"`_st'"' == "collapse"   local _has_icol = 1
                        if `"`_st'"' == "nocollapse" local _has_inocol = 1
                        if `"`_st'"' == "lag" | `"`_st'"' == "lags" | substr(`"`_st'"', 1, 4) == "lagl" | substr(`"`_st'"', 1, 6) == "maxlag" {
                            local _has_ilag = 1
                        }
                    }
                }
            }
            if `_has_ilag' {
                di as err "iv() sub-option maxlag()/lag() is not supported (v0.7.0):"
                di as err "user-supplied IVs always enter as their period-t value; use"
                di as err "gmmiv(varlist, lag(a b)) for excluded GMM-style lag instruments,"
                di as err "or lag() inside endogenous()/predetermined()."
                exit 198
            }
            if `_has_icol' & `_has_inocol' {
                di as err "iv(): collapse and nocollapse may not be combined"
                exit 198
            }
            local _i_cflag = cond(`_has_icol', "collapse", cond(`_has_inocol', "nocollapse", ""))
            if "`_i_cflag'" == "collapse" local _icol = 1
            else if "`_i_cflag'" == "nocollapse" {
                local _icol = 0
                local _iv_sub_nocol = 1
            }
            else                          local _icol = `flag_collapse'
            if `_icol' local _iv_any_col = 1
            else       local _iv_any_nocol = 1
            local _acc_iv "`_acc_iv' `_iv_vars'"
            foreach _vv of local _iv_vars {
                local iv_col_vec "`iv_col_vec' `_icol'"
            }
        }
    }

    // Restore outer locals
    local varlist    `"`_sv_varlist'"'
    local if         `"`_sv_if'"'
    local in         `"`_sv_in'"'
    local qx         `"`_sv_qx'"'
    local exogenous  `"`_sv_exogenous'"'
    local kink       `"`_sv_kink'"'
    local static     `"`_sv_static'"'
    local td         `"`_sv_td'"'
    local collapse   `"`_sv_collapse'"'
    local maxlag     `"`_sv_maxlag'"'
    local levmaxlag  `"`_sv_levmaxlag'"'
    local method     `"`_sv_method'"'
    local grid       `"`_sv_grid'"'
    local searchmode `"`_sv_searchmode'"'
    local searchmax  `"`_sv_searchmax'"'
    local searchtol  `"`_sv_searchtol'"'
    local gridci     `"`_sv_gridci'"'
    local citest     `"`_sv_citest'"'
    local gridtype   `"`_sv_gridtype'"'
    local minregime  `"`_sv_minregime'"'
    local gridsample `"`_sv_gridsample'"'
    local boottype   `"`_sv_boottype'"'
    local history    `"`_sv_history'"'
    local refine     `"`_sv_refine'"'
    local bwscale    `"`_sv_bwscale'"'
    local trim       `"`_sv_trim'"'
    local boot       `"`_sv_boot'"'
    local rseed      `"`_sv_rseed'"'
    local level      `"`_sv_level'"'
    local noboot     `"`_sv_noboot'"'
    local nowarn     `"`_sv_nowarn'"'
    local exportgmm  `"`_sv_exportgmm'"'
    local notest     `"`_sv_notest'"'
    local conttest   `"`_sv_conttest'"'
    local vce        `"`_sv_vce'"'
    local coefcitype `"`_sv_coefcitype'"'
    local coefboot   `"`_sv_coefboot'"'
    local nocenter   `"`_sv_nocenter'"'
    local verbose    `"`_sv_verbose'"'

    local endogenous    : list clean _acc_endog
    local predetermined : list clean _acc_predet
    local gmmiv         : list clean _acc_gmmiv
    local iv            : list clean _acc_iv
    if (`_iv_any_col' & `_iv_any_nocol') | (`flag_collapse' & `_iv_sub_nocol') {
        local _custom_ivspec = 1
    }
    local flag_ivcol_sub = (`_iv_any_col' & !`_iv_any_nocol')
    local flag_iv_collapse = cond((`_iv_any_col' & !`_iv_any_nocol') | ///
        (`flag_collapse' & !`_iv_sub_nocol' & !`_iv_any_nocol'), 1, 0)
    local flag_verbose = cond("`verbose'" != "", 1, 0)
    local flag_exportgmm = cond("`exportgmm'" != "", 1, 0)
    // v0.7.13 (audit R4, C1) / v0.9.9 R25: vce(robust) is the default two-step
    // cluster-robust sandwich (fixed-weight, no small-sample adjustment);
    // vce(windmeijer) applies the Windmeijer (2005) finite-sample correction
    // to the two-step variance (computed once at the final estimate; no
    // effect on the grid search or the CI/test bootstraps, which run on the
    // fast one-step machinery; the legacy coefficient bootstrap can replay
    // the reported two-step estimator when explicitly requested.
    local vce = lower(trim("`vce'"))
    if "`vce'" == "" local vce "robust"
    // v0.9.9 R25: "uncorrected" read as model-based/nonrobust in the Stata
    // ecosystem, but the default has always been the CLUSTER-ROBUST
    // two-step sandwich -- merely without the Windmeijer small-sample
    // correction. Renamed vce(robust). No alias: vce() only ever existed
    // in unreleased builds (introduced v0.7.13, post the 0.7.12 submission
    // package), so there is no installed base to stay compatible with.
    if !inlist("`vce'", "robust", "windmeijer") {
        di as err "option vce() must be robust or windmeijer"
        exit 198
    }
    local flag_vce_wind = cond("`vce'" == "windmeijer", 1, 0)
    // v0.8.1 (audit R6): the CENTERED clustered moment covariance of
    // Seo-Shin (2016, eq. 11) / xthenreg is now the DEFAULT -- it is the
    // convention of the estimator this command implements. -nocenter-
    // restores the uncentered Arellano-Bond / xtabond2 form for
    // cross-checking Hansen/AR against xtabond2 (difference is O(1/n)).
    local flag_center = cond("`nocenter'" == "", 1, 0)
    // v0.8.1 (audit R6, #5): symmetric coefficient bootstrap CIs when the
    // legacy coefficient-bootstrap replay is explicitly requested.
    local coefcitype = lower(trim("`coefcitype'"))
    if "`coefcitype'" == "" local coefcitype "symmetric"
    if !inlist("`coefcitype'", "symmetric", "percentile") {
        di as err "option coefcitype() must be symmetric or percentile"
        exit 198
    }
    local flag_coefci_sym = cond("`coefcitype'" == "symmetric", 1, 0)
    // v0.9.26: coefficient bootstrap is outside the supported core. Keep the
    // existing implementation as an opt-in legacy compatibility path, but do
    // not run it silently as part of every threshold-CI request.
    local coefboot = lower(trim("`coefboot'"))
    if "`coefboot'" == "" local coefboot "none"
    if "`coefboot'" == "gs" {
        // v0.9.3 R19 (#5): honesty gate. The implemented scheme is a
        // threshold-search-aware cluster wild residual bootstrap -- NOT the
        // Gong-Seo coefficient bootstrap (synchronized unit resampling of
        // regressors/instruments/residuals, moment recentering, rebuilt
        // weights, shrinkage theta0*). gs stays locked until that exists.
        di as err "coefboot(gs) is not implemented: the available scheme is a"
        di as err "threshold-search-aware cluster wild residual bootstrap, not the"
        di as err "Gong-Seo coefficient bootstrap. Use coefboot(twostep|onestep|none)."
        exit 198
    }
    if !inlist("`coefboot'", "twostep", "onestep", "none") {
        di as err "option coefboot() must be twostep, onestep, or none"
        exit 198
    }
    if inlist("`coefboot'", "twostep", "onestep") & "`nowarn'" == "" {
        di as txt "note: coefboot(`coefboot') is a legacy compatibility feature of xtdpthresh;"
        di as txt "      coefficient-bootstrap inference is outside the supported core."
    }
    local flag_coefboot_2s  = cond("`coefboot'" == "twostep", 1, 0)
    local flag_coefboot_off = cond("`coefboot'" == "none", 1, 0)
    // v0.7.13 (audit R4, C3): gridtype(quantile) places the γ grid on
    // empirical quantiles of q over the effective sample (equal observation
    // counts between consecutive points — the Gong-Seo application layout);
    // duplicates from ties are collapsed, so the effective grid may hold
    // fewer points than requested. Default uniform (equally spaced values)
    // preserves the xthenreg-comparable convention.
    local gridtype = lower(trim("`gridtype'"))
    if "`gridtype'" == "" local gridtype "uniform"
    if !inlist("`gridtype'", "uniform", "quantile") {
        di as err "option gridtype() must be uniform or quantile"
        exit 198
    }
    local flag_grid_quant = cond("`gridtype'" == "quantile", 1, 0)
    // v0.8.2 (audit R9, #2): optional user floor for per-regime support
    // counts at each candidate gamma; 0 = default trim-based rule.
    if missing(`minregime') | `minregime' < 0 {
        di as err "minregime() must be >= 0"
        exit 198
    }
    // v0.8.2 R10 (#5): support used for trim bounds and quantile grids.
    //   effective (default): observations entering the effective GMM
    //                        criterion (q_t and q_{t-1} under FD, + future
    //                        equation-row q under FOD; level rows current).
    //   observed:            current-row q of the retained equation rows --
    //                        closer to the xthenreg convention (quantiles
    //                        of the observed threshold variable) for
    //                        replication on balanced FD panels.
    // v0.9.1 R17 (#4): history(panel|sample). L.y and every ts-operator
    // regressor are materialized by tsrevar on the FULL panel before if/in
    // bites, so out-of-scope rows already reach the RHS through lags.
    // history(panel) (default) makes the instrument/lag HISTORY consistent
    // with that: if/in restricts the EQUATION sample only. history(sample)
    // treats if/in as a hard boundary instead and nulls the auto L.y
    // wherever its source row falls outside the history sample.
    // v0.9.25: refine() is a FINAL, jump-only support search under the one
    // fixed W2 constructed after the global stage-1 search.  Unlike the old
    // implementation it never restarts the estimator and never rebuilds W2.
    if `bwscale' <= 0 | missing(`bwscale') {
        di as err "option bwscale() must be positive"
        exit 198
    }
    if `refine' < 0 | `refine' > 20 {
        di as err "option refine() must be an integer between 0 and 20"
        exit 198
    }
    if `refine' > 0 & "`kink'" != "" {
        di as err "refine() is supported for the jump specification only"
        di as err "(the kink regressor (q-gamma)*1(q>gamma) varies continuously in gamma)"
        exit 198
    }
    // v0.9.26: the numerical estimator is the profiled argmin over the
    // finite grid explicitly requested by grid(), followed (for jump models)
    // by the optional final fixed-W2 refine().  Retired adaptive controls are
    // parsed solely to return an informative compatibility error.
    local _legacy_searchopt = ("`searchmode'" != "" | `searchmax' != -1 | ///
        `searchtol' != 1e-8 | strpos(lower(`"`cmdline'"'), "searchtol(") > 0)
    if `_legacy_searchopt' {
        di as err "searchmode(), searchmax(), and searchtol() are no longer supported in xtdpthresh 0.9.26"
        di as err "The threshold search is a fixed finite grid selected by grid(#), with optional refine(#)."
        exit 198
    }
    local searchmode "fixed"
    local searchmax_set 0
    local search_max_level 1
    local searchmax_effective `grid'
    local searchtol .

    local history = lower(trim("`history'"))
    if "`history'" == "" local history "panel"
    if !inlist("`history'", "panel", "sample") {
        di as err "option history() must be panel or sample"
        exit 198
    }
    // v0.9.2 R18 (#4): history(sample) can null the auto L.y, but user
    // ts-operator terms (L.x, D.x, ...) are materialized on the FULL panel
    // by tsrevar and cannot be retro-restricted -- with them, "sample"
    // would be a hard boundary for instruments but not for the RHS.
    // Reject the combination instead of silently half-honoring it.
    if "`history'" == "sample" {
        local _tschk `varlist' `endogenous' `predetermined' `exogenous' `iv' `gmmiv'
        if strpos("`_tschk'", ".") {
            di as err "history(sample) cannot retro-restrict time-series-operator terms"
            di as err "(L.x, D.x, ...): they are materialized on the full panel before"
            di as err "if/in applies. Pre-generate the lagged variables as plain"
            di as err "variables, or use history(panel)."
            exit 198
        }
    }

    // v0.9.26: boottype(wild|unit). wild is the supported fast cluster wild
    // residual bootstrap (default; a computational approximation of
    // Gong-Seo Alg. 1, see Remarks). unit = EXPERIMENTAL unit-multiplicity
    // resampling ORIENTED at Gong-Seo Alg. 1 (unrestricted-residual DGP,
    // recentering at theta-hat, fixed sample W1 and per-draw Omega/W2*) but NOT
    // certified against the paper -- hence not named "exact". In 0.9.26 it
    // is retained strictly as a reproducibility/verification path. Threshold-CI
    // inversion only (linearity/continuity/coefficient bootstraps keep the
    // wild scheme); fd without kink only (the Alg. 1 theory is developed
    // for the first-differenced jump estimator).
    local boottype = lower(trim("`boottype'"))
    if "`boottype'" == "" local boottype "wild"
    if "`boottype'" == "exact" {
        di as err "boottype(exact) has been renamed boottype(unit): the unit-resampling"
        di as err "scheme is Alg. 1-oriented but not certified as the exact algorithm"
        exit 198
    }
    if !inlist("`boottype'", "wild", "unit") {
        di as err "option boottype() must be wild or unit"
        exit 198
    }
    local flag_boot_exact = cond("`boottype'" == "unit", 1, 0)
    if "`noboot'" == "" & `flag_boot_exact' {
        local _bt_m = lower(trim("`method'"))
        if !inlist("`_bt_m'", "", "fd") {
            di as err "boottype(unit) currently supports method(fd) only (Gong-Seo Alg. 1"
            di as err "is developed for the first-differenced estimator)"
            exit 198
        }
        if "`kink'" != "" {
            di as err "boottype(unit) does not support kink (Alg. 1 targets the"
            di as err "unrestricted jump estimator)"
            exit 198
        }
    }

    local gridsample = lower(trim("`gridsample'"))
    if "`gridsample'" == "" local gridsample "effective"
    if !inlist("`gridsample'", "effective", "observed") {
        di as err "option gridsample() must be effective or observed"
        exit 198
    }
    local flag_notest = cond("`notest'" != "", 1, 0)

    // v0.9.38/0.9.39: [if] and [in] were marked in the caller's order above;
    // when unsorted data + a ts operator in [if] caused pre-sort syntax to
    // return r(5), evaluate [in] on caller_row and [if] on panel-time order.
    if `ifin_ok' & `"`if'`in'"' != "" {
        if `"`ifin_late'"' != "" quietly replace `ifin_mark' = 0 if !(`ifin_late')
        local if "if `ifin_mark'"
        local in ""
    }
    else if `ifin_rc5' & "`_pre_pvar'" != "" & `"`in'"' != "" {
        sort `caller_row'
        mark `ifin_mark' `in'
        sort `_pre_pvar' `_pre_tvar'
        if `"`if'"' != "" {
            gettoken ifin_kw ifin_exp : if
            quietly replace `ifin_mark' = 0 if !(`ifin_exp')
        }
        local if "if `ifin_mark'"
        local in ""
    }
    marksample touse, novarlist

    // === Option normalization & validation ===
    // v0.7.12: normalize case so method(FOD)/method(FD) etc. are accepted
    // rather than rejected by the case-sensitive inlist checks below.
    local method = lower(trim("`method'"))
    if "`method'" == "" local method "fd"
    if "`method'" == "system" {
        di as err "method(system) is no longer supported as of xtdpthresh 0.9.25"
        di as err "The supported estimators are method(fd) and method(fod)."
        exit 198
    }
    if !inlist("`method'", "fd", "fod") {
        di as err "option method() must be fd or fod"
        exit 198
    }
    if "`levmaxlag'" != "" {
        di as err "levmaxlag() was retired with method(system); use maxlag() for FD/FOD moments"
        exit 198
    }
    // v0.8.0 (audit R5): citype() removed. It duplicated -noboot- exactly
    // (citype(none) == noboot; grid was the only other value and the default)
    // and its reserved extension citype(asym) will never exist -- asymptotic
    // threshold CIs are invalid under continuity (Gong-Seo 2026).

    // v0.7.13/0.8.0: the grid bootstrap runs unless -noboot-. gridci()/
    // boot()/rseed() are irrelevant on the point-estimate-only path, so they
    // are neither validated nor applied there. grid() always matters (it
    // sets the gamma search grid for the point estimate too).
    local _will_boot = ("`noboot'" == "")
    if missing(`grid') | `grid' < 10 {
        di as err "grid() must be at least 10"
        exit 198
    }
    if `_will_boot' & (missing(`gridci') | `gridci' < 10) {
        di as err "gridci() must be at least 10"
        exit 198
    }
    // v0.9.36: citest(#) runs the grid-bootstrap test of H0: gamma = # alone
    // (a diagnostic: its rejection rate at the true threshold separates the
    // size of the test from the discretization of the confidence set)
    if "`citest'" != "" & !`_will_boot' {
        di as err "citest() requires the grid bootstrap (remove noboot)"
        exit 198
    }
    // v0.9.37: the continuity test is opt-in (conttest). Its statistic is
    // Gong-Seo's (sec. 3.2, efficient weight); the article evaluates the
    // threshold set and the linearity test, not this test.
    if "`conttest'" != "" & (!`_will_boot' | `flag_notest') {
        di as err "conttest requires the bootstrap tests (remove noboot and notest)"
        exit 198
    }
    if missing(`trim') | `trim' < 0.01 | `trim' > 0.45 {
        di as err "trim must be in [0.01, 0.45]"
        exit 198
    }
    if `_will_boot' & (missing(`boot') | `boot' < 10) {
        di as err "boot should be at least 10 (99+ recommended for production)"
        exit 198
    }
    // Validate rseed() without changing the caller's RNG state. The seed is
    // applied inside Mata immediately before the first bootstrap draw, after
    // point estimation and all unit-bootstrap preflight checks have passed.
    if "`rseed'" != "" & `_will_boot' {
        cap confirm integer number `rseed'
        if _rc {
            di as err "rseed() must be an integer in [0, 2147483647]"
            exit 198
        }
        if `rseed' < 0 | `rseed' > 2147483647 {
            di as err "rseed() must be an integer in [0, 2147483647]"
            exit 198
        }
    }

    // === Parse varlist (xthreg2-style self-documenting syntax) ===
    // Syntax: xtdpthresh depvar [indepvars], qx(threshold_var) [options]
    // q_var is ALWAYS via qx() — explicit and required.
    gettoken depvar indepvars : varlist
    local indepvars = trim("`indepvars'")
    local q_var "`qx'"

    // Dependent variable must be a plain variable name. Time-series operators
    // are allowed for regressors/options only and are expanded below via tsrevar.
    if strpos("`depvar'", ".") {
        di as err "dependent variable may not contain time-series operators; create the lag/difference as a separate variable if needed"
        exit 198
    }

    // Save user-facing lists before tsrevar expansion. Expanded temporary
    // variable names are used internally; these labels are used for display,
    // ereturn metadata, and coefficient names.
    local indepvars_lab `"`indepvars'"'

    // Note: Seo-Shin (2016) permits q_var to appear as a regressor (in indepvars
    // or endogenous()). In that case the slope on q changes at γ — a natural
    // specification (e.g. "does the marginal effect of debt on invest shift
    // above some debt threshold?"). No overlap check needed.

    // === Collect all regressors ===
    // Exog regressors (default: all indepvars are exogenous unless endogenous()
    //                  or predetermined() is specified)
    // Endog regressors     (option endogenous())    : instruments from t-2
    // Predet regressors    (option predetermined()) : instruments from t-1
    // None of these three groups may overlap with each other or with indepvars.
    local exog_extra : list clean exogenous
    local endog      : list clean endogenous
    local predet     : list clean predetermined
    local inst_extra : list clean iv
    local gmmiv_vars : list clean gmmiv

    // User-facing copies after option macros are normalized.
    local exog_extra_lab `"`exog_extra'"'
    local endog_lab      `"`endog'"'
    local predet_lab     `"`predet'"'
    local inst_extra_lab `"`inst_extra'"'
    local gmmiv_lab      `"`gmmiv_vars'"'

    // Check no overlap between endogenous and indepvars
    local overlap : list endog & indepvars
    if "`overlap'" != "" {
        di as err "endogenous() vars must not appear in indepvars: `overlap'"
        exit 198
    }
    // Check no overlap between endogenous and exogenous
    local overlap2 : list endog & exog_extra
    if "`overlap2'" != "" {
        di as err "endogenous() and exogenous() vars must not overlap: `overlap2'"
        exit 198
    }
    // Check no overlap between indepvars and exogenous (would duplicate in X)
    local overlap3 : list indepvars & exog_extra
    if "`overlap3'" != "" {
        di as err "indepvars and exogenous() vars must not overlap: `overlap3'"
        exit 198
    }
    // Check no overlap between predetermined and (indepvars / exog / endog)
    local overlap4 : list predet & indepvars
    if "`overlap4'" != "" {
        di as err "predetermined() vars must not appear in indepvars: `overlap4'"
        exit 198
    }
    local overlap5 : list predet & exog_extra
    if "`overlap5'" != "" {
        di as err "predetermined() and exogenous() vars must not overlap: `overlap5'"
        exit 198
    }
    local overlap6 : list predet & endog
    if "`overlap6'" != "" {
        di as err "predetermined() and endogenous() vars must not overlap: `overlap6'"
        exit 198
    }
    // An explicitly endogenous/predetermined regressor cannot simultaneously
    // be inserted as its own contemporaneous external IV. That contradicts
    // the declared timing status and silently creates invalid moments.
    local overlap7 : list inst_extra & endog
    local overlap8 : list inst_extra & predet
    if "`overlap7'`overlap8'" != "" {
        di as err "iv() may not contain variables declared endogenous() or predetermined()"
        di as err "  conflicting variables: `overlap7' `overlap8'"
        exit 198
    }
    local overlap9  : list gmmiv_vars & endog
    local overlap10 : list gmmiv_vars & predet
    local overlap11 : list gmmiv_vars & inst_extra
    if "`overlap9'`overlap10'" != "" {
        di as err "gmmiv() may not contain variables already declared in endogenous() or predetermined()"
        di as err "  specify lag() directly inside endogenous() or predetermined(): `overlap9' `overlap10'"
        exit 198
    }
    if "`overlap11'" != "" {
        di as err "gmmiv() and iv() may not contain the same variable: `overlap11'"
        exit 198
    }

    local k_exog   : word count `indepvars' `exog_extra'
    local k_endog  : word count `endog'
    local k_predet : word count `predet'
    local k_inst   : word count `inst_extra'
    local k_gmmiv  : word count `gmmiv_vars'

    // v0.7.13 (audit): a static model with no regressors leaves only the
    // block-constant moment; the transformed-equation availability filter
    // then drops every row (no data-driven instrument), losing the whole
    // sample. Reject it with a clear message rather than failing opaquely.
    // (The dynamic default always has L.`depvar', so this only bites an
    // explicit -static- with an empty regressor list.)
    if `flag_static' & `k_exog' == 0 & `k_endog' == 0 & `k_predet' == 0 & `k_inst' == 0 & `k_gmmiv' == 0 {
        di as err "a static model requires at least one regressor or external iv()/gmmiv()"
        di as err "  add regressors/an external iv(), or drop -static- to use the dynamic L.`depvar' model"
        exit 198
    }

    // v0.7.12: under kink the level term is [X, (q-gamma)*1(q>gamma)]. For a
    // two-sided kink (a baseline slope on q below gamma plus a slope change
    // above), q must ALSO be a regressor. If qx() is absent from the RHS the
    // model reduces to a one-sided hinge (flat in q below gamma); warn unless
    // nowarn. Checked pre-tsrevar on the user's original names. A base term
    // equal to q -- possibly written with a no-op ts operator like L0.q --
    // supplies the baseline slope; a genuine lag (L.q) does not. Match on the
    // contemporaneous level form: strip a single #0. no-op operator, then
    // compare to q_var, so e.g. L0.q does NOT trigger a false warning.
    if `flag_kink' & "`nowarn'" == "" {
        local _qrhs 0
        foreach _t in `indepvars' `exog_extra' `endog' `predet' {
            local _tc = regexr("`_t'", "^[LFDSlfds]0\.", "")
            if "`_tc'" == "`q_var'" local _qrhs 1
        }
        if !`_qrhs' {
            di as text "{err}Warning:{txt} " as res "`q_var'" as text ///
               " is not a regressor, so kink estimates the one-sided hinge"
            di as text "  (q-γ)·1(q>γ); add " as res "`q_var'" as text ///
               " to the regressors for the standard kink model."
        }
    }

    // A maxlag() interval ending at 1 supplies no internal lagged-level
    // moments for L.y/endogenous regressors. Do not reject it outright:
    // transformed exogenous/predetermined moments or external iv() variables
    // can still identify the model, and the downstream rank/conditioning
    // gates fail closed when they do not.
    local _no_y_en_iv = 0
    if !`flag_static' & `ylag_hi' < `ylag_lo' local _no_y_en_iv = 1
    forvalues _m = 1/`k_endog' {
        local _elo : word `_m' of `endog_lo_vec'
        local _ehi : word `_m' of `endog_hi_vec'
        if `_ehi' < `_elo' local _no_y_en_iv = 1
    }
    if `maxlag_hi' < 2 & `_no_y_en_iv' {
        if "`nowarn'" == "" {
            di as text "Note: maxlag() leaves no lagged-level instruments for L.`depvar'"
            di as text "or the endogenous() regressors."
        }
    }

    // === xtset check ===
    capture xtset
    if _rc {
        di as err "must xtset panelid timevar before using xtdpthresh"
        exit 459
    }
    local panelvar = r(panelvar)
    local timevar  = r(timevar)
    local tdelta = r(tdelta)
    // v0.7.13 (audit): panel-only -xtset id- leaves r(timevar) as "." (a
    // literal dot), not "", and r(tdelta) missing; the old code then fell
    // through to the delta!=1 message, which misdiagnosed the problem. Catch
    // both the empty and dot forms.
    if "`timevar'" == "" | "`timevar'" == "." {
        di as err "must xtset panelid timevar (a time variable is required, e.g. xtset `panelvar' year)"
        exit 459
    }
    // Time delta validation follows.
    if r(tdelta) != 1 {
        di as err "xtdpthresh currently requires an xtset time delta of 1"
        exit 459
    }
    local is_balanced = ("`r(balanced)'" == "strongly balanced")

    // === Expand time-series operators for Mata st_data() =======================
    // Stata's parser can accept numeric ts varlists, but Mata's st_data() cannot
    // reliably read expressions such as L.x, D.x, or L(1/2).x directly. tsrevar
    // materializes them as temporary variables. All downstream data handling uses
    // the expanded names, while *_lab locals preserve the user's original syntax.
    if `"`indepvars'"' != "" {
        local _old_type "`c(type)'"
        quietly set type double
        cap tsrevar `indepvars'
        local _ts_rc = _rc
        if !`_ts_rc' local _expanded `"`r(varlist)'"'
        quietly set type `_old_type'
        if `_ts_rc' {
            di as err "could not expand indepvars with time-series operators"
            exit `_ts_rc'
        }
        local _n_user : word count `indepvars_lab'
        local _n_exp  : word count `_expanded'
        if `_n_user' != `_n_exp' {
            di as err "range time-series operators such as L(1/2).x are not supported here; spell them out as separate terms"
            exit 198
        }
        local indepvars `"`_expanded'"'
        _xdpt_tsdouble, expanded(`indepvars') labels(`indepvars_lab')
    }
    if `"`exog_extra'"' != "" {
        local _old_type "`c(type)'"
        quietly set type double
        cap tsrevar `exog_extra'
        local _ts_rc = _rc
        if !`_ts_rc' local _expanded `"`r(varlist)'"'
        quietly set type `_old_type'
        if `_ts_rc' {
            di as err "could not expand exogenous() with time-series operators"
            exit `_ts_rc'
        }
        local _n_user : word count `exog_extra_lab'
        local _n_exp  : word count `_expanded'
        if `_n_user' != `_n_exp' {
            di as err "range time-series operators such as L(1/2).x are not supported here; spell them out as separate terms"
            exit 198
        }
        local exog_extra `"`_expanded'"'
        _xdpt_tsdouble, expanded(`exog_extra') labels(`exog_extra_lab')
    }
    if `"`endog'"' != "" {
        local _old_type "`c(type)'"
        quietly set type double
        cap tsrevar `endog'
        local _ts_rc = _rc
        if !`_ts_rc' local _expanded `"`r(varlist)'"'
        quietly set type `_old_type'
        if `_ts_rc' {
            di as err "could not expand endogenous() with time-series operators"
            exit `_ts_rc'
        }
        local _n_user : word count `endog_lab'
        local _n_exp  : word count `_expanded'
        if `_n_user' != `_n_exp' {
            di as err "range time-series operators such as L(1/2).x are not supported here; spell them out as separate terms"
            exit 198
        }
        local endog `"`_expanded'"'
        _xdpt_tsdouble, expanded(`endog') labels(`endog_lab')
    }
    if `"`predet'"' != "" {
        local _old_type "`c(type)'"
        quietly set type double
        cap tsrevar `predet'
        local _ts_rc = _rc
        if !`_ts_rc' local _expanded `"`r(varlist)'"'
        quietly set type `_old_type'
        if `_ts_rc' {
            di as err "could not expand predetermined() with time-series operators"
            exit `_ts_rc'
        }
        local _n_user : word count `predet_lab'
        local _n_exp  : word count `_expanded'
        if `_n_user' != `_n_exp' {
            di as err "range time-series operators such as L(1/2).x are not supported here; spell them out as separate terms"
            exit 198
        }
        local predet `"`_expanded'"'
        _xdpt_tsdouble, expanded(`predet') labels(`predet_lab')
    }
    if `"`inst_extra'"' != "" {
        local _old_type "`c(type)'"
        quietly set type double
        cap tsrevar `inst_extra'
        local _ts_rc = _rc
        if !`_ts_rc' local _expanded `"`r(varlist)'"'
        quietly set type `_old_type'
        if `_ts_rc' {
            di as err "could not expand iv() variables with time-series operators"
            exit `_ts_rc'
        }
        local _n_user : word count `inst_extra_lab'
        local _n_exp  : word count `_expanded'
        if `_n_user' != `_n_exp' {
            di as err "range time-series operators such as L(1/2).x are not supported here; spell them out as separate terms"
            exit 198
        }
        local inst_extra `"`_expanded'"'
        _xdpt_tsdouble, expanded(`inst_extra') labels(`inst_extra_lab')
    }
    if `"`gmmiv_vars'"' != "" {
        local _old_type "`c(type)'"
        quietly set type double
        cap tsrevar `gmmiv_vars'
        local _ts_rc = _rc
        if !`_ts_rc' local _expanded `"`r(varlist)'"'
        quietly set type `_old_type'
        if `_ts_rc' {
            di as err "could not expand gmmiv() variables with time-series operators"
            exit `_ts_rc'
        }
        local _n_user : word count `gmmiv_lab'
        local _n_exp  : word count `_expanded'
        if `_n_user' != `_n_exp' {
            di as err "range time-series operators such as L(1/2).x are not supported here; spell them out as separate terms"
            exit 198
        }
        local gmmiv_vars `"`_expanded'"'
        _xdpt_tsdouble, expanded(`gmmiv_vars') labels(`gmmiv_lab')
    }

    // Re-check overlap AFTER tsrevar expansion. Textually different terms can
    // resolve to the same variable (for example x and L0.x); allowing them in
    // different status groups silently duplicates columns and IV status.
    local overlap : list endog & indepvars
    local overlap2 : list endog & exog_extra
    local overlap3 : list indepvars & exog_extra
    local overlap4 : list predet & indepvars
    local overlap5 : list predet & exog_extra
    local overlap6 : list predet & endog
    local overlap7 : list inst_extra & endog
    local overlap8 : list inst_extra & predet
    local overlap9  : list gmmiv_vars & endog
    local overlap10 : list gmmiv_vars & predet
    local overlap11 : list gmmiv_vars & inst_extra
    if "`overlap'`overlap2'`overlap3'`overlap4'`overlap5'`overlap6'" != "" {
        di as err "regressor groups overlap after time-series expansion"
        di as err "  use each expanded variable in exactly one regressor group"
        exit 198
    }
    if "`overlap7'`overlap8'" != "" {
        di as err "iv() conflicts with endogenous()/predetermined() after time-series expansion"
        di as err "  use a variable in iv() only when its contemporaneous value is exogenous"
        exit 198
    }
    if "`overlap9'`overlap10'`overlap11'" != "" {
        di as err "gmmiv() conflicts with endogenous(), predetermined(), or iv() after time-series expansion"
        exit 198
    }

    // The automatic continuity comparison is nested only when q enters the
    // unrestricted jump model contemporaneously: q*r and r can then impose
    // (q-gamma)*r. A lag of q is not a substitute. Expansion canonicalizes
    // no-op operators such as L0.q to q, so this test is exact.
    local _rhs_expanded "`indepvars' `exog_extra' `endog' `predet'"
    local _q_rhs : list q_var in _rhs_expanded
    local flag_cont_test = cond(!`flag_kink' & `_q_rhs' & "`conttest'" != "", 1, 0)
    if "`conttest'" != "" & `flag_kink' {
        di as err "conttest is not allowed with kink: the fitted model is the kink model"
        exit 198
    }
    if "`conttest'" != "" & !`_q_rhs' {
        di as err "conttest requires `q_var' as a contemporaneous regressor;"
        di as err "otherwise the kink model is not nested in the estimated jump model."
        exit 198
    }

    // v0.7.13 (audit): duplicates WITHIN one group also survive -syntax-
    // (e.g. "L.x l1.x" canonicalize to the same term; "iv(z z)") and resolve
    // to the same expanded variable, silently producing collinear columns
    // (a coefficient of 0 with no "omitted" note) and inflating the
    // instrument count behind the Hansen J df. Reject them.
    local _grp_names `""indepvars" "exogenous()" "endogenous()" "predetermined()" "iv()" "gmmiv()""'
    local _gi = 0
    foreach _g in indepvars exog_extra endog predet inst_extra gmmiv_vars {
        local ++_gi
        local _dups : list dups `_g'
        if "`_dups'" != "" {
            local _gn : word `_gi' of `_grp_names'
            di as err "duplicate variables in `_gn' after time-series expansion"
            di as err "  each variable may appear only once within a list"
            exit 198
        }
    }

    // v0.7.13 (audit): the dependent variable may not be its own regressor,
    // instrument, or threshold. In particular endogenous(`depvar') is a
    // plausible misreading ("declare the depvar endogenous") that would put
    // y_t on its own RHS and produce degenerate GMM estimates silently.
    local _all_rhs "`indepvars' `exog_extra' `endog' `predet' `inst_extra'"
    local _dv_hit : list depvar in _all_rhs
    if `_dv_hit' {
        di as err "the dependent variable may not appear in indepvars, exogenous(), endogenous(), predetermined(), or iv()"
        di as err "  (the dynamic model adds L.`depvar' automatically)"
        exit 198
    }
    if "`q_var'" == "`depvar'" {
        di as err "qx() may not be the dependent variable"
        di as err "  for a self-exciting threshold, create the lag first: gen Lq = L.`depvar'"
        exit 198
    }

    // Dynamic models already add L.depvar with lagged-level instruments.
    // Adding it again creates two identical regressor columns.
    if !`flag_static' {
        local _user_terms "`indepvars_lab' `endog_lab' `predet_lab' `exog_extra_lab'"
        foreach _ul of local _user_terms {
            // v0.7.13 (audit): compare the operator case-insensitively but
            // the variable name case-SENSITIVELY. Stata variable names are
            // case-sensitive: in a dataset holding both Y and y, "L.y" is a
            // different variable from the auto-added "L.Y" and must not be
            // rejected. (The old code lowercased both sides.)
            local _dot = strpos("`_ul'", ".")
            if `_dot' {
                local _op  = lower(substr("`_ul'", 1, `_dot'-1))
                local _bas = substr("`_ul'", `_dot'+1, .)
                if "`_bas'" == "`depvar'" {
                    // v0.9.19: reduce every pure L/F operator chain to its
                    // net shift. Stata accepts equivalent spellings such as
                    // FL2.y and L2F.y; both equal L.y and used to evade the
                    // four-literal gate, silently duplicating auto L.y.
                    local _rest "`_op'"
                    local _netlag = 0
                    local _purelf = 1
                    while "`_rest'" != "" & `_purelf' {
                        local _tok ""
                        local _tn = .
                        if regexm("`_rest'", "^([lf])\(([0-9]+)/([0-9]+)\)") {
                            local _tok = regexs(1)
                            local _n1  = real(regexs(2))
                            local _n2  = real(regexs(3))
                            local _hit = regexs(0)
                            if `_n1' != `_n2' local _purelf = 0
                            else local _tn = `_n1'
                        }
                        else if regexm("`_rest'", "^([lf])\(([0-9]+)\)") {
                            local _tok = regexs(1)
                            local _tn  = real(regexs(2))
                            local _hit = regexs(0)
                        }
                        else if regexm("`_rest'", "^([lf])([0-9]+)") {
                            local _tok = regexs(1)
                            local _tn  = real(regexs(2))
                            local _hit = regexs(0)
                        }
                        else if regexm("`_rest'", "^([lf])") {
                            local _tok = regexs(1)
                            local _tn  = 1
                            local _hit = regexs(0)
                        }
                        else local _purelf = 0
                        if `_purelf' {
                            if "`_tok'" == "l" local _netlag = `_netlag' + `_tn'
                            else                    local _netlag = `_netlag' - `_tn'
                            local _rest = substr("`_rest'", strlen("`_hit'") + 1, .)
                        }
                    }
                    if `_purelf' & `_netlag' == 1 {
                        di as err "L.`depvar' is added automatically in the dynamic model"
                        di as err "  `_ul' is algebraically the same lag; remove it"
                        exit 198
                    }
                }
            }
        }
    }

    // v0.9.28/0.9.29: classification guards for time-series-operated terms.
    // (a) The dependent variable. In indepvars/exogenous() every operator on
    //     depvar is rejected: a lag depends on earlier errors, so it is not
    //     strictly exogenous (it belongs in predetermined()); D., S., and F.
    //     terms contain the current or a future value of depvar. Under
    //     strict exogeneity such a term would be instrumented by its own
    //     transformed value, which is invalid, with no warning. In
    //     endogenous(), predetermined(), and iv() only pure lags (net lag of at
    //     least 1, no D., S., or F.) are allowed.
    // (b) A strictly exogenous term may not be a lag (or the same date) of a
    //     variable declared in endogenous()/predetermined(): if x_{t-k} may
    //     respond to past errors, so may x_{t-j} for j >= k, and those lags
    //     are not strictly exogenous. The reverse -- x strictly exogenous and
    //     a further lag such as L.x declared predetermined() -- is only
    //     conservative and is allowed. Terms with D., S., or F. are treated
    //     conservatively as containing the contemporaneous value.
    // Terms are decomposed by _xdpt_tsterm (defined after this program).
    local _ep_bases ""
    local _ep_minlag ""
    local _ep_kind ""
    foreach _ul in `endog_lab' {
        _xdpt_tsterm `_ul'
        local _ep_bases  "`_ep_bases' `r(base)'"
        local _ep_minlag "`_ep_minlag' `=cond(r(hasdsf), min(r(netlag), 0), r(netlag))'"
        local _ep_kind   "`_ep_kind' en"
    }
    foreach _ul in `predet_lab' {
        _xdpt_tsterm `_ul'
        local _ep_bases  "`_ep_bases' `r(base)'"
        local _ep_minlag "`_ep_minlag' `=cond(r(hasdsf), min(r(netlag), 0), r(netlag))'"
        local _ep_kind   "`_ep_kind' pr"
    }
    local _n_ep : word count `_ep_bases'
    foreach _grp in sx ep iv {
        if "`_grp'" == "sx" local _terms "`indepvars_lab' `exog_extra_lab'"
        if "`_grp'" == "ep" local _terms "`endog_lab' `predet_lab'"
        if "`_grp'" == "iv" local _terms "`inst_extra_lab'"
        foreach _ul of local _terms {
            _xdpt_tsterm `_ul'
            local _b   "`r(base)'"
            local _isop = r(isop)
            local _nl   = r(netlag)
            local _dsf  = r(hasdsf)
            if "`_b'" == "`depvar'" & `_isop' {
                if "`_grp'" == "sx" {
                    if !`_dsf' & `_nl' >= 1 {
                        di as err "`_ul' is a lag of the dependent variable and cannot be strictly exogenous"
                        di as err "  declare it in predetermined() instead of indepvars or exogenous()"
                    }
                    else {
                        di as err "`_ul' contains the current or a future value of the dependent variable"
                        di as err "  differences, seasonal differences, and leads of `depvar' cannot be regressors"
                    }
                    exit 198
                }
                if `_dsf' | `_nl' < 1 {
                    di as err "`_ul' contains the current or a future value of the dependent variable"
                    if "`_grp'" == "iv" {
                        di as err "  it cannot be an instrument; only lags of `depvar' may appear in iv()"
                    }
                    else {
                        di as err "  it cannot be a regressor; lags of `depvar' belong in predetermined()"
                    }
                    exit 198
                }
            }
            // v0.9.34: an iv() term must be uncorrelated with the transformed
            // error: under FD with e(t) and e(t-1), under FOD with e(t) and
            // later errors. A lag of order j of depvar or of an endogenous
            // variable contains e(t-j), and a predetermined variable may
            // respond to the previous error. So under FD the net lag must be
            // at least 2 for depvar and endogenous bases and 1 for
            // predetermined bases, counted from the lag at which the base is
            // declared; under FOD, 1 and 0. iv(L.depvar) under FD, accepted
            // before, biased the estimates without a Hansen-test signal.
            if "`_grp'" == "iv" {
                local _need = .
                if "`_b'" == "`depvar'" local _need = cond("`method'" == "fd", 2, 1)
                forvalues _k = 1/`_n_ep' {
                    local _eb : word `_k' of `_ep_bases'
                    if "`_eb'" == "`_b'" {
                        local _em : word `_k' of `_ep_minlag'
                        local _ek : word `_k' of `_ep_kind'
                        local _rq = `_em' + cond("`_ek'" == "en", ///
                            cond("`method'" == "fd", 2, 1), cond("`method'" == "fd", 1, 0))
                        if `_need' >= . | `_rq' > `_need' local _need = `_rq'
                    }
                }
                local _nle = cond(`_dsf', min(`_nl', 0), `_nl')
                if `_need' < . & `_nle' < `_need' {
                    di as err "`_ul' is not a valid instrument under method(`method'): it is"
                    di as err "  correlated with the transformed error; instruments built on"
                    di as err "  `_b' need a lag of at least `_need' here"
                    exit 198
                }
            }
            if "`_grp'" == "sx" & `_n_ep' > 0 {
                local _hit = 0
                forvalues _k = 1/`_n_ep' {
                    local _eb : word `_k' of `_ep_bases'
                    local _em : word `_k' of `_ep_minlag'
                    if "`_eb'" == "`_b'" {
                        if `_dsf' local _hit = 1
                        else if `_em' <= `_nl' local _hit = 1
                    }
                }
                if `_hit' {
                    di as err "`_ul' is declared strictly exogenous, but it is a lag (or the same"
                    di as err "  date) of `_b', which is declared in endogenous() or predetermined();"
                    di as err "  declare `_ul' in predetermined() or endogenous() instead"
                    exit 198
                }
            }
        }
    }
    // v0.9.39: timing checks for excluded GMM-style instruments gmmiv().
    // Under both FD (t - lag) and FOD (t + 1 - lag), GMM lag index L >= 2 is
    // required on depvar and endogenous bases, and L >= 1 on predetermined bases.
    forvalues _gm_i = 1/`k_gmmiv' {
        local _ul   : word `_gm_i' of `gmmiv_lab'
        local _gmlo : word `_gm_i' of `gmmiv_lo_vec'
        _xdpt_tsterm `_ul'
        local _b    "`r(base)'"
        local _nl   = r(netlag)
        local _dsf  = r(hasdsf)
        if "`_b'" == "`depvar'" {
            if !`flag_static' & !`_dsf' & `_nl' == 0 {
                di as err "in the dynamic model L.`depvar' is already instrumented; use ylags() instead of gmmiv(`depvar')"
                exit 198
            }
            if `_dsf' {
                di as err "`_ul' in gmmiv() contains differences or leads of `depvar' and is not a valid instrument"
                exit 198
            }
            if `_nl' + `_gmlo' < 2 {
                di as err "`_ul' in gmmiv() requires total lag >= 2 on `depvar' (got `=`_nl' + `_gmlo'')"
                exit 198
            }
        }
        local _need_gm = .
        forvalues _k = 1/`_n_ep' {
            local _eb : word `_k' of `_ep_bases'
            if "`_eb'" == "`_b'" {
                local _em : word `_k' of `_ep_minlag'
                local _ek : word `_k' of `_ep_kind'
                local _rq = `_em' + cond("`_ek'" == "en", 2, 1)
                if `_need_gm' >= . | `_rq' > `_need_gm' local _need_gm = `_rq'
            }
        }
        local _nle_gm = cond(`_dsf', min(`_nl', 0), `_nl')
        if `_need_gm' < . & `_nle_gm' + `_gmlo' < `_need_gm' {
            di as err "`_ul' in gmmiv() with lag(`_gmlo' ...) is correlated with the transformed error;"
            di as err "  instruments built on `_b' need total GMM lag at least `_need_gm'"
            exit 198
        }
    }

    // === Time-effect treatment (td) ============================================
    // v0.7.13 (audit R4, C2): two treatments.
    //   td      -> FWL-CORRECT: common-across-regime time dummies are
    //              partialled out of the FINAL transformed system. dY, every
    //              column of dW(γ) — including 1(q>γ) and the interactions —
    //              and every column of Z are cross-sectionally demeaned
    //              within each time cell AFTER stacking, per γ for dW (dY/Z
    //              are γ-invariant). Algebraically identical to including
    //              the dummies in both W and Z and applying FWL: M_t[x·1(q>γ)],
    //              not M_t(x)·1(q>γ). Exact under FD (Δλ_t is common at each
    //              t by construction) AND under FOD on any panel: the time
    //              dummies receive each unit's own FOD operator and are
    //              partialled out by projection (v0.8.0 #6 fix).
    // Both leave q untouched so γ retains its interpretation.
    // v0.8.0 (audit R5): tdpurge (the legacy pre-demeaning construction)
    // REMOVED from the public surface. It implemented exactly the
    // M_t(x)*1(q>gamma) construction the review identified as not equivalent
    // to time dummies; the package is pre-release, so no user results depend
    // on it. td (FWL-correct) is the only time-effects treatment.
    local flag_td_fwl   = cond("`td'" != "", 1, 0)
    local flag_td = `flag_td_fwl'
    // v0.9.21 R42: td is FWL-correct on the estimation sample, but the
    // projection itself changes when units are resampled. The experimental
    // unit threshold bootstrap currently reweights the already-projected
    // cache and therefore cannot reproduce that draw-specific projection.
    // Likewise, the wild TWO-step coefficient replay would need to project
    // each draw's residual again before constructing its cluster Omega*.
    // The wild threshold/test bootstraps and coefboot(onestep) use only
    // global moments with the projected Z, so those combinations remain
    // algebraically valid. Fail fast rather than report mislabelled draws;
    // -noboot- remains a point-estimation-only escape hatch.
    if `_will_boot' & `flag_td' & `flag_boot_exact' {
        di as err "boottype(unit) is not available with td: unit resampling changes"
        di as err "the time-effects FWL projection in every draw, which is not replayed."
        di as err "Use boottype(wild), or remove td."
        exit 198
    }
    if `_will_boot' & `flag_td' & "`coefboot'" == "twostep" {
        di as err "coefboot(twostep) is not available with td: the two-step replay"
        di as err "requires recomputing the time-effects FWL projection in every draw."
        di as err "Use coefboot(onestep) or coefboot(none)."
        exit 198
    }
    // v0.8.0 (audit R5 #6): td is now EXACT under method(fod) on unbalanced
    // panels too -- the stacked system is partialled out on the per-unit
    // FOD-transformed time dummies (the exact operator the data received),
    // not on naive within-time means. No approximation note needed.

    // === Auto-add L.y as first regressor if dynamic (non-static) ===
    // This matches xthenreg: dynamic model automatically includes L.y
    tempvar Ly
    if !`flag_static' {
        // v0.9.7: an untyped -generate-
        // creates a FLOAT -- the auto lag then loses precision for large-
        // magnitude depvars (|y| ~ 1e9+: GDP, VND-denominated series) and
        // contaminates every FD/FOD difference built from it. double it.
        qui gen double `Ly' = L.`depvar'
    }

    // === Sample handling: v0.8.1 (audit R6, #1) SPLIT SAMPLES ===
    // EQUATION sample (touse): strict complete-case rows, INCLUDING the
    // auto L.depvar for dynamic models -- only these rows form GMM
    // equations. HISTORY sample (touse_hist): every in-scope row, kept so
    // that lagged LEVELS remain available as instrument sources. This
    // matches xthenreg, whose Mata reshapes the complete in-scope y matrix
    // and constructs L.y internally, so y_i1 IS an instrument (the previous
    // keep-if-touse deleted each unit's first row, losing y_i1 and the
    // earliest first-difference equation). Instrument reads are
    // value-guarded, so partially-missing history rows are safe.
    // if/in defines BOTH the equation sample and the available history:
    // v0.9.1 R17 (#4): under history(sample), observations excluded by
    // if/in cannot serve as lagged instrument sources; under the default
    // history(panel) the full panel is the history (consistent with how
    // the materialized lag regressors are built).
    // v0.8.3 R12 (#7): -marksample ..., novarlist- leaves the panel/time
    // keys unmarked, and they are the join keys for unit construction, lag
    // histories, and predict's residual merge. xtset usually guarantees
    // them nonmissing, but a production command should not rely on that
    // implicitly. Done BEFORE the history copy so both samples inherit it.
    markout `touse' `panelvar' `timevar'
    tempvar touse_hist
    if "`history'" == "panel" {
        // Design A: the equation sample honors if/in; lag histories and
        // instrument sources come from the full panel, matching the
        // pre-restriction materialization of L.y / ts-operator regressors.
        qui gen byte `touse_hist' = 1
        markout `touse_hist' `panelvar' `timevar'
    }
    else {
        // Design B: if/in is a hard sample boundary.
        qui gen byte `touse_hist' = `touse'
        // The auto lag was materialized BEFORE if/in bit, so a lag whose
        // source row lies outside the history sample must be made missing
        // -- otherwise out-of-scope data enters the RHS while being banned
        // from the instrument history (inconsistent semantics). User-typed
        // ts-operator terms are materialized on the full panel and CANNOT
        // be retro-restricted here; the help documents this and recommends
        // history(panel) when if/in is combined with such terms.
        if !`flag_static' {
            qui replace `Ly' = . if L.`touse_hist' != 1
        }
    }
    // v0.9.29: iv() variables are instruments only and no longer define the
    // equation sample. A missing value contributes a zero instrument in that
    // row (the Z builder reads iv() values under a nonmissing guard), exactly
    // as for the internal lag instruments. Before, a missing value removed
    // the equation, and under FD also the next period's equation.
    markout `touse' `depvar' `q_var' `indepvars' `endog' `predet' `exog_extra'
    if !`flag_static' {
        markout `touse' `Ly'
    }
    quietly count if `touse'
    if r(N) == 0 {
        di as err "no usable complete-case observations in the requested sample"
        exit 2000
    }

    // v0.9.29: regressors that the transformation (or td) removes exactly.
    // FD turned such a column into exact zeros and every candidate threshold
    // failed with a generic message; FOD left rounding noise that the
    // estimator then fitted, giving absurd coefficients and silently wrong
    // estimates of the other parameters. Checked on the equation-eligible
    // rows with exact comparisons, so no admissible specification is affected.
    local _cw_vars "`indepvars' `exog_extra' `endog' `predet'"
    local _cw_labs "`indepvars_lab' `exog_extra_lab' `endog_lab' `predet_lab'"
    // v0.9.34: with no regressor besides the automatic L.depvar the lists
    // are empty and the concatenation is blanks; without -list clean- the
    // test below passed and st_data() failed (r(3598)) on every such model.
    local _cw_vars : list clean _cw_vars
    local _cw_labs : list clean _cw_labs
    if `"`_cw_vars'"' != "" {
        local _cw_flags ""
        mata: st_local("_cw_flags", invtokens(strofreal( ///
            xdpt2_const_within("`_cw_vars'", "`panelvar'", "`touse'"))))
        local _j = 0
        foreach _f of local _cw_flags {
            local ++_j
            if `_f' {
                local _lab : word `_j' of `_cw_labs'
                di as err "`_lab' does not vary over time within any unit of the estimation sample;"
                di as err "  the `method' transformation removes it, so its coefficient is not identified"
                di as err "  (remove it, or model it through the unit effects)"
                exit 498
            }
        }
        if `flag_td' {
            mata: st_local("_cw_flags", invtokens(strofreal( ///
                xdpt2_const_within("`_cw_vars'", "`timevar'", "`touse'"))))
            local _j = 0
            foreach _f of local _cw_flags {
                local ++_j
                if `_f' {
                    local _lab : word `_j' of `_cw_labs'
                    di as err "`_lab' takes the same value for all units in every period;"
                    di as err "  td removes it, so its coefficient is not identified"
                    exit 498
                }
            }
        }
    }
    // The threshold variable: if it never changes within a unit, the regime
    // indicator is time-invariant and the regime intercept (and, under kink,
    // the kink regressor) is removed by the transformation; under td, a q
    // common to all units in every period makes the indicator a time effect.
    local _cw_flags ""
    mata: st_local("_cw_flags", strofreal( ///
        xdpt2_const_within("`q_var'", "`panelvar'", "`touse'")))
    if `_cw_flags' {
        di as err "the threshold variable `q_var' does not vary over time within any unit;"
        di as err "  the regime indicator is removed by the `method' transformation, so the"
        di as err "  regime shift is not identified"
        exit 498
    }
    if `flag_td' {
        mata: st_local("_cw_flags", strofreal( ///
            xdpt2_const_within("`q_var'", "`timevar'", "`touse'")))
        if `_cw_flags' {
            di as err "the threshold variable `q_var' takes the same value for all units in"
            di as err "  every period; td removes the regime indicator, so the regime shift is"
            di as err "  not identified"
            exit 498
        }
    }

    // v0.9.30: regressors and iv() variables that take one value for every
    // unit in each period (macro variables, trends). Without td they are
    // identified through the per-period constants in Z; the Z builder drops
    // their own instrument columns, which only repeat those constants, and
    // the output note names them. _cc_vars/_cc_labs are also read by the
    // Mata rank check to name nearly (not exactly) common variables.
    local _cc_vars "`_cw_vars' `inst_extra' `gmmiv_vars'"
    local _cc_vars : list clean _cc_vars
    local _cc_labs "`_cw_labs' `inst_extra_lab' `gmmiv_lab'"
    local _cc_labs : list clean _cc_labs
    local iv_common_vars ""
    if `"`_cc_vars'"' != "" {
        local _cw_flags ""
        mata: st_local("_cw_flags", invtokens(strofreal( ///
            xdpt2_const_within("`_cc_vars'", "`timevar'", "`touse'"))))
        local _j = 0
        foreach _f of local _cw_flags {
            local ++_j
            if `_f' {
                local _lab : word `_j' of `_cc_labs'
                local iv_common_vars "`iv_common_vars' `_lab'"
            }
        }
        local iv_common_vars : list clean iv_common_vars
        local iv_common_vars : list uniq iv_common_vars
    }

    tempvar eqflag
    qui gen byte `eqflag' = `touse'   // equation-eligible marker for Mata

    // Immutable threshold copy. Under td, q may also be a regressor and must
    // be demeaned in that role without changing regime membership/gamma scale.
    tempvar q_threshold
    qui gen double `q_threshold' = `q_var' if `touse_hist'

    // === Display header ===
    local method_lab "`method'"
    if "`method'" == "fod" local method_lab "FOD (Arellano-Bover 1995)"
    if "`method'" == "fd"  local method_lab "FD (Arellano-Bond 1991)"

    di ""
    di as text "{hline 78}"
    di as text "Dynamic Panel Threshold Model (Seo-Shin 2016, Gong-Seo 2026)"
    di as text "{hline 78}"
    di as text "Transformation: " as res "`method_lab'" ///
       as text "   Panel: " as res "`panelvar'" ///
       as text "   Time: " as res "`timevar'"
    local restr_lab = cond(`flag_kink', "   Restriction: kink", "")
    di as text "Dep. var: " as res "`depvar'" ///
       as text "   Threshold (q): " as res "`q_var'" ///
       as text "`restr_lab'"
    local reglist "`indepvars_lab' `exog_extra_lab'"
    local reglist : list clean reglist
    if !`flag_static' local reglist "L.`depvar' `reglist'"
    if `flag_td' local reglist "`reglist' (time-demeaned)"
    di as text "Regressors: " as res "`reglist'"
    if `k_endog'  > 0 di as text "Endogenous:    " as res "`endog_lab'"
    if `k_predet' > 0 di as text "Predetermined: " as res "`predet_lab'"
    if `k_gmmiv'  > 0 di as text "GMM IVs:       " as res "`gmmiv_lab'"
    if `k_inst'   > 0 di as text "Extra IVs:     " as res "`inst_extra_lab'"
    local _lags_disp ""
    if `_custom_ivspec' {
        if !`flag_static' {
            if `"`_ylags_disp'"' == "" {
                local _yhi_s = cond(`ylag_hi' >= 1e299, ".", "`ylag_hi'")
                local _ylags_disp = cond(`ylag_hi' < `ylag_lo', "noiv", "`ylag_lo' `_yhi_s'")
                if `ylag_col' local _ylags_disp "`_ylags_disp', collapse"
            }
            local _lags_disp "L.`depvar'(`_ylags_disp')"
        }
        foreach _seg in _endog_disp _predet_disp _gmmiv_disp {
            if `"``_seg''"' != "" {
                local _lags_disp = cond(`"`_lags_disp'"' == "", `"``_seg''"', `"`_lags_disp'; ``_seg''"')
            }
        }
        if `"`_lags_disp'"' != "" di as text "GMM lags:      " as res `"`_lags_disp'"'
    }
    // v0.9.38: the note on the theory behind FOD is in the help, not the output
    di ""

    // === Build regressor list for Mata: order matters ===
    // Column layout in X_mat:
    //   [L.y (if dynamic), exog_regressors, endog_regressors, predet_regressors]
    // Lagged y is column 1 when dynamic (handled via var_type).
    local all_exog "`indepvars' `exog_extra'"
    local all_exog : list clean all_exog
    local all_exog_lab "`indepvars_lab' `exog_extra_lab'"
    local all_exog_lab : list clean all_exog_lab

    // === Compute trim range for γ grid from q_var distribution ===
    // Match xthenreg convention: trim(0.2) = trim 0.1 each tail → p10 to p90
    tempname q_lo q_hi
    local trim_lo = (`trim' / 2) * 100
    local trim_hi = 100 - `trim_lo'
    capture quietly _pctile `q_var' if `touse_hist', percentiles(`trim_lo' `trim_hi')
    if _rc {
        di as err "qx() has no usable values in the marked history sample"
        exit 498
    }
    scalar `q_lo' = r(r1)
    scalar `q_hi' = r(r2)
    if missing(`q_lo') | missing(`q_hi') {
        di as err "qx() has no usable values in the marked sample"
        exit 498
    }
    // These are initialization bounds only; Mata recomputes percentiles on
    // the effective GMM stack. If raw-sample quantiles tie, use the raw range
    // so the effective-sample check—not an irrelevant boundary row—decides.
    if `q_lo' >= `q_hi' {
        qui summarize `q_var' if `touse', meanonly
        scalar `q_lo' = r(min)
        scalar `q_hi' = r(max)
        if missing(`q_lo') | missing(`q_hi') | `q_lo' >= `q_hi' {
            di as err "qx() has insufficient variation; threshold grid is empty"
            exit 498
        }
    }

    // === Dispatch to Mata ===
    // v0.7.12: -noboot- (renamed from the misleading -nosearch-, which never
    // skipped the gamma grid search) turns off ALL bootstrap inference -- the
    // grid CI and the linearity/continuity tests -- leaving the point estimate.
    local do_grid_ci = cond("`noboot'" == "", 1, 0)
    // v0.9.2: unit resampling is far slower than wild -- say so upfront.
    if `do_grid_ci' & `flag_boot_exact' & "`nowarn'" == "" {
        di as txt "boottype(unit): unit-resampling bootstrap with the structure of Gong-Seo"
        di as txt "Algorithm 1; the first step uses the sample's first-step weight. Expect"
        di as txt "about 70 times the run time of boottype(wild)."
    }

    // Unique per-fit token generated by Stata (independent of Mata state and
    // the statistical RNG). It survives in e() and prevents a restarted Mata
    // serial counter from ever aliasing a different cached fit.
    tempfile _p_cache_token

    preserve
    qui keep if `touse_hist'
    sort `panelvar' `timevar'

    // v0.8.0: legacy tdpurge pre-demeaning block removed (see td parse note).

    tempname b V gam obj nused gam_lo gam_hi pval_lin pval_cont
    tempname n_raw n_trans n_iv n_units
    tempname hansen hansen_df hansen_p ar1 ar1_p ar2 ar2_p
    tempname ci_empty ci_nseg
    local eqvar `eqflag'
    mata: xtdpthresh_run("`depvar'", "`Ly'", "`all_exog'", "`endog'",    ///
                          "`predet'", "`inst_extra'", "`q_threshold'",     ///
                          "`panelvar'", "`timevar'",                       ///
                          "`method'", `flag_static', `flag_kink',           ///
                          `flag_collapse', `maxlag_lo', `maxlag_hi',         ///
                          `grid', `gridci', `trim', `=`q_lo'', `=`q_hi'',   ///
                          `do_grid_ci', `boot', `=(100-`level')/100',       ///
                          `flag_iv_collapse', `flag_exportgmm', `flag_notest', ///
                          `flag_cont_test')

    // === Retrieve results from r() ===
    // v0.7.0 (A2 fix): retrieval moved BEFORE -restore-. Stata does not
    // guarantee that r() survives -restore-, so reading r() afterwards was
    // version-fragile.
    matrix `b'       = r(xdpt2_theta)
    matrix `V'       = r(xdpt2_V)
    // v0.9.32: under kink, e(V) is the slope block of the joint variance of
    // the slopes and gamma-hat (1), or the conditional variance when that
    // could not be computed (0); missing for the jump model.
    local kink_joint = r(xdpt2_kink_joint)
    tempname V_cond
    if "`kink_joint'" == "1" matrix `V_cond' = r(xdpt2_V_cond)
    scalar `gam'     = r(xdpt2_gamma)
    scalar `obj'     = r(xdpt2_obj)
    scalar `nused'   = r(xdpt2_nused)
    scalar `gam_lo'  = r(xdpt2_gam_lo)
    scalar `gam_hi'  = r(xdpt2_gam_hi)
    scalar `pval_lin' = r(xdpt2_pval_lin)
    scalar `pval_cont' = r(xdpt2_pval_cont)
    local lin_valid = r(xdpt2_lin_valid)
    local cont_valid = r(xdpt2_cont_valid)
    local cont_common = r(xdpt2_cont_common)
    scalar `ci_empty' = r(xdpt2_ci_empty)
    scalar `ci_nseg'  = r(xdpt2_ci_nseg)
    scalar `n_raw'    = r(xdpt2_n_raw)
    scalar `n_trans'  = r(xdpt2_n_trans)
    scalar `n_iv'     = r(xdpt2_n_iv)
    scalar `n_units'  = r(xdpt2_n_units)
    local n_switch = r(xdpt2_n_switch)
    // v0.9.35: kernel bandwidth of the jump model's joint variance
    local gamma_bw = r(xdpt2_gamma_bw)
    // v0.9.34 (C3): 1 if the kink refinement moved gamma-hat off the grid
    local kink_refined = r(xdpt2_kink_refined)
    // v0.9.29: 0 = Arellano-Bond MA(1) first-step weight as documented (or
    // FOD's 2SLS weight); 1 = (Z'Z)^-1 substituted; 2 = identity substituted.
    local w1_fallback = r(xdpt2_w1_fallback)
    if missing(`w1_fallback') local w1_fallback = 0
    // v0.9.30: instrument columns dropped as multiples of the per-period
    // constants (see xdpt2_drop_cellconst); 0 on every design without a
    // variable common to all units in a period.
    local iv_common = r(xdpt2_iv_common)
    if missing(`iv_common') local iv_common = 0
    local iv_dep = r(xdpt2_iv_dep)
    if missing(`iv_dep') local iv_dep = 0
    local iv_dep_res = r(xdpt2_iv_dep_res)
    local iv_dep_near = r(xdpt2_iv_dep_near)
    if missing(`iv_dep_near') local iv_dep_near = 0
    local balanced_eff = r(xdpt2_balanced_eff)
    if missing(`balanced_eff') local balanced_eff = 0
    scalar `hansen'    = r(xdpt2_hansen)
    scalar `hansen_df' = r(xdpt2_hansen_df)
    scalar `hansen_p'  = r(xdpt2_hansen_p)
    scalar `ar1'       = r(xdpt2_ar1)
    scalar `ar1_p'     = r(xdpt2_ar1_p)
    scalar `ar2'       = r(xdpt2_ar2)
    scalar `ar2_p'     = r(xdpt2_ar2_p)
    // v0.9.35: AR with gamma-hat treated as known; 1 if the AR statistics
    // include the estimation of gamma-hat
    tempname ar1_cond ar2_cond
    scalar `ar1_cond'    = r(xdpt2_ar1_cond)
    scalar `ar2_cond'    = r(xdpt2_ar2_cond)
    local ar_joint = r(xdpt2_ar_joint)
    if missing(`ar_joint') local ar_joint = 0
    local q_nvals_bw = r(xdpt2_q_nvals_bw)
    tempname ar1_b0 ar1_T1 ar1_TT ar2_b0 ar2_T1 ar2_TT
    scalar `ar1_b0' = r(xdpt2_ar1_b0)
    scalar `ar1_T1' = r(xdpt2_ar1_T1)
    scalar `ar1_TT' = r(xdpt2_ar1_TT)
    scalar `ar2_b0' = r(xdpt2_ar2_b0)
    scalar `ar2_T1' = r(xdpt2_ar2_T1)
    scalar `ar2_TT' = r(xdpt2_ar2_TT)
    tempname p_serial p_sig ar1_np ar2_np
    scalar `p_serial' = r(xdpt2_p_serial)
    scalar `p_sig'    = r(xdpt2_p_sig)
    scalar `ar1_np'   = r(xdpt2_ar1_np)
    scalar `ar2_np'   = r(xdpt2_ar2_np)
    local ar1_nclust = r(xdpt2_ar1_nclust)
    local ar2_nclust = r(xdpt2_ar2_nclust)
    if missing(`ar1_nclust') local ar1_nclust = 0
    if missing(`ar2_nclust') local ar2_nclust = 0
    scalar `q_lo'     = r(xdpt2_q_lo)
    scalar `q_hi'     = r(xdpt2_q_hi)
    local seed_threshold   = r(xdpt2_seed_threshold)
    local seed_linearity   = r(xdpt2_seed_linearity)
    local seed_continuity  = r(xdpt2_seed_continuity)
    local seed_coefficient = r(xdpt2_seed_coefficient)
    local wind_applied = r(xdpt2_wind_applied)
    if missing(`wind_applied') local wind_applied = 0
    local same_threshold = r(xdpt2_same_threshold)
    // v0.8.0 (#2): coefficient percentile bootstrap (threshold-search aware)
    tempname bci_mat
    local bci_B = r(xdpt2_bci_B)
    if missing(`bci_B') local bci_B = 0
    local bci_2s = r(xdpt2_bci_2s)
    if missing(`bci_2s') local bci_2s = 0
    local bci_fb = r(xdpt2_bci_fb)
    if missing(`bci_fb') local bci_fb = 0
    local bci_skip = r(xdpt2_bci_skip)
    if missing(`bci_skip') local bci_skip = 0
    // v0.8.3 R12 (#2): replay search-space sizes (threaded out of
    // coefboot as output args; in-helper r() writes are wiped by the
    // st_rclear() that precedes xdpt2_run's export block)
    local bci_g1 = r(xdpt2_bci_g1)
    if missing(`bci_g1') local bci_g1 = 0
    local bci_g2 = r(xdpt2_bci_g2)
    if missing(`bci_g2') local bci_g2 = 0
    // v0.8.3 R12 (#1/#5): CI validity and attempt accounting. bci_B > 0
    // does NOT imply r(xdpt2_bci) exists (1-9 successful draws return no
    // matrix), so every consumer of the matrix gates on bci_valid.
    local bci_valid = r(xdpt2_bci_valid)
    if missing(`bci_valid') local bci_valid = 0
    local bci_att = r(xdpt2_bci_att)
    if missing(`bci_att') local bci_att = 0
    // No estimator mixture exists: failed fixed-B two-step draws are
    // discarded, not replaced by one-step estimates or replacement draws.
    // The helper requires >=90% and >=10 valid draws; bci_fb/rate expose
    // every failed draw.
    local bci_rate = cond(`bci_att' > 0, `bci_fb'/`bci_att', 0)
    local est_2s = r(xdpt2_twostep)
    if missing(`est_2s') local est_2s = 0
    local grid_req = r(xdpt2_grid_req)
    local grid_eff = r(xdpt2_grid_eff)
    local grid_adm = r(xdpt2_grid_adm)
    tempname grid_lo grid_hi grid2_lo grid2_hi
    scalar `grid_lo' = r(xdpt2_grid_lo)
    scalar `grid_hi' = r(xdpt2_grid_hi)
    scalar `grid2_lo' = r(xdpt2_grid2_lo)
    scalar `grid2_hi' = r(xdpt2_grid2_hi)
    // v0.8.2 R11 (#2/#3): finer admission counts + CI-grid span
    local grid_struct = r(xdpt2_grid_struct)
    local search_l1_n = r(xdpt2_search_l1_n)
    local search_l2_n = r(xdpt2_search_l2_n)
    local search_l3_n = r(xdpt2_search_l3_n)
    local search_s1_level = r(xdpt2_search_s1_level)
    local search_s2_level = r(xdpt2_search_s2_level)
    local search_s1_n = r(xdpt2_search_s1_n)
    local search_s2_n = r(xdpt2_search_s2_n)
    local search_s1_same = r(xdpt2_search_s1_same)
    local search_s2_same = r(xdpt2_search_s2_same)
    // v0.9.31: real-valued diagnostic kept in a scalar (a local rounds it)
    tempname search_s1_gain
    scalar `search_s1_gain' = r(xdpt2_search_s1_gain)
    // v0.9.31: real-valued diagnostic kept in a scalar (a local rounds it)
    tempname search_s2_gain
    scalar `search_s2_gain' = r(xdpt2_search_s2_gain)
    local search_s1_conv = r(xdpt2_search_s1_conv)
    local search_s2_conv = r(xdpt2_search_s2_conv)
    local search_hit_max = r(xdpt2_search_hit_max)
    local search_W2_builds = r(xdpt2_search_W2_builds)
    // v0.9.31: real-valued diagnostic kept in a scalar (a local rounds it)
    tempname search_g1
    scalar `search_g1' = r(xdpt2_search_g1)
    // v0.9.31: real-valued diagnostic kept in a scalar (a local rounds it)
    tempname search_o1
    scalar `search_o1' = r(xdpt2_search_o1)
    // v0.9.31: real-valued diagnostic kept in a scalar (a local rounds it)
    tempname search_g2_global
    scalar `search_g2_global' = r(xdpt2_search_g2_global)
    // v0.9.31: real-valued diagnostic kept in a scalar (a local rounds it)
    tempname search_o2_global
    scalar `search_o2_global' = r(xdpt2_search_o2_global)
    local search_converged = .
    local search_incomplete = .
    if "`searchmode'" == "adaptive" {
        local search_converged = (`search_s1_conv' == 1 & ///
            `search_s2_conv' == 1 & `est_2s' == 1)
        local search_incomplete = (`search_converged' == 0)
        if `search_incomplete' & "`nowarn'" == "" {
            di as text "Note: the adaptive threshold search did not converge within " ///
                as res `searchmax_effective' as text " points."
        }
    }
    local ref_it = r(xdpt2_ref_it)
    if missing(`ref_it') local ref_it = 0
    local ref_add = r(xdpt2_ref_add)
    if missing(`ref_add') local ref_add = 0
    local ref_pool = r(xdpt2_ref_pool)
    local ref_rem = r(xdpt2_ref_rem)
    local ref_exh = r(xdpt2_ref_exh)
    tempname ref_lo ref_hi
    scalar `ref_lo' = r(xdpt2_ref_lo)
    scalar `ref_hi' = r(xdpt2_ref_hi)
    local ref_inb = r(xdpt2_ref_inb)
    local ref_nrem = r(xdpt2_ref_nrem)
    local ref_comp = r(xdpt2_ref_comp)
    // v0.9.31: real-valued diagnostic kept in a scalar (a local rounds it)
    tempname ref_obj_gain
    scalar `ref_obj_gain' = r(xdpt2_ref_obj_gain)
    if missing(`grid_struct') local grid_struct = 0
    local grid_adm2 = r(xdpt2_grid_adm2)
    local gci_eff = r(xdpt2_gci_eff)
    local gci_adm = r(xdpt2_gci_adm)
    local gci_eval = r(xdpt2_gci_eval)
    tempname gci_lo gci_hi
    scalar `gci_lo' = r(xdpt2_gci_lo)
    scalar `gci_hi' = r(xdpt2_gci_hi)
    local ci_minB = r(xdpt2_ci_minB)
    tempname ci_tab_m ci_seg_m
    cap matrix `ci_tab_m' = r(xdpt2_ci_grid)
    cap matrix `ci_seg_m' = r(xdpt2_ci_segments)
    local ci_unres = r(xdpt2_ci_unres)
    tempname citest_m
    local _has_citest 0
    cap matrix `citest_m' = r(xdpt2_citest)
    if !_rc {
        if colsof(`citest_m') == 7 local _has_citest 1
    }
    local seed_citest = r(xdpt2_seed_citest)
    // v0.8.2 R11 (#7): grid/floor reproducibility metadata
    local minreg_def = r(xdpt2_minreg_def)
    local minreg_app = r(xdpt2_minreg_app)
    if `bci_valid' {
        matrix `bci_mat' = r(xdpt2_bci)
    }

    restore

    // v0.9.6 R22 (#5): sign the SOURCE COLUMNS of every cached predict
    // series (keys, depvar, threshold, and the base variables behind all
    // regressors/instruments -- ts-operator terms reduce to their base).
    // predict verifies this signature: cached residuals/fits are
    // estimation-time values and are invalid once the data change or a
    // different dataset with coincident keys is loaded.
    local _dsvars "`panelvar' `timevar' `depvar' `q_var'"
    local _dsterms "`indepvars_lab' `exog_extra_lab' `endog_lab' `predet_lab' `inst_extra_lab' `gmmiv_lab'"
    if `"`_dsterms'"' != "" {
        // Let Stata parse nested operators (for example L.D.x) rather than
        // stripping only the first prefix and accidentally signing D.x.
        capture quietly tsrevar `_dsterms', list
        if _rc {
            di as err "could not resolve source variables for the predict data signature"
            exit 498
        }
        local _dsvars "`_dsvars' `r(varlist)'"
    }
    local _dsvars : list uniq _dsvars
    // v0.9.29: _datasignature checksums each column on its own, so values
    // moved between rows (or relabelled panel ids) left it unchanged and
    // predict served stale residuals. xdpt2_rowsig2 (v0.9.33) ties every value
    // to its (panel, time) key; e(p_dsig_type) tells predict which method to use.
    local _dsig ""
    capture mata: st_local("_dsig", xdpt2_rowsig2("`_dsvars'"))
    if _rc | `"`_dsig'"' == "" {
        di as err "could not construct the predict data-integrity signature"
        di as err "cached fitted values would be unsafe; estimation results were not posted"
        exit 498
    }

    // e(sample) marks the dated row (period t) of each transformed equation,
    // so e(N) = e(N_stack) = the number of equations; rows that enter only
    // as lags or as later FOD rows are not marked.
    tempvar _es_value _esample_actual
    qui gen double `_es_value' = . if `touse'
    mata: xdpt2_p_fill("`panelvar'", "`timevar'", "`_es_value'", ///
                        "`touse'", 2, 1, st_numscalar("`p_serial'"), ///
                        st_numscalar("`p_sig'"), st_local("_p_cache_token"))
    qui gen byte `_esample_actual' = !missing(`_es_value')

    // === Coefficient labels ===
    // v0.9.38: Stata equations. lower: the slopes below the threshold, named
    // by their variables (L.depvar first in the dynamic model); change: the
    // intercept shift (_cons) and the slope shifts above the threshold, or,
    // under kink, the change in the slope of q. Up to 0.9.37 the names
    // followed xthenreg (Lag_y_b, ..._b, cons_d, ..._d, kink_slope).
    // A label that is not a valid (time-series) variable name is sanitized;
    // names are cut to 32 characters and made unique within an equation.
    local _cn_raw ""
    if !`flag_static' local _cn_raw "L.`depvar'"
    foreach v in `all_exog_lab' `endog_lab' `predet_lab' {
        local _cn_raw "`_cn_raw' `v'"
    }
    local _cn_low ""
    foreach _c of local _cn_raw {
        if !regexm("`_c'", "^([A-Za-z][A-Za-z0-9]*\.)?[A-Za-z_][A-Za-z0-9_]*$") {
            local _c = subinstr("`_c'", ".", "_", .)
            local _c = subinstr("`_c'", "/", "_", .)
            local _c = subinstr("`_c'", "(", "", .)
            local _c = subinstr("`_c'", ")", "", .)
            if strlen("`_c'") > 32 local _c = substr("`_c'", 1, 32)
        }
        local _c2 "`_c'"
        local _dupno = 1
        while `: list _c2 in _cn_low' {
            local _suf "_`_dupno'"
            local _c2 = substr(subinstr("`_c'", ".", "_", .), 1, 32 - strlen("`_suf'")) + "`_suf'"
            local ++_dupno
        }
        local _cn_low "`_cn_low' `_c2'"
    }
    local cnames ""
    foreach _c of local _cn_low {
        local cnames "`cnames' lower:`_c'"
    }
    if !`flag_kink' {
        local cnames "`cnames' change:_cons"
        foreach _c of local _cn_low {
            local cnames "`cnames' change:`_c'"
        }
    }
    else local cnames "`cnames' change:`q_var'"
    local cnames : list clean cnames

    matrix colnames `b' = `cnames'
    matrix rownames `b' = y1
    matrix colnames `V' = `cnames'
    matrix rownames `V' = `cnames'
    if "`kink_joint'" == "1" {
        matrix colnames `V_cond' = `cnames'
        matrix rownames `V_cond' = `cnames'
    }

    // === Compact final report (xthreg2-style) ===
    di as text "{hline 78}"
    // Compute boundary-pin flag (used both for display and e(boundary_warn))
    //   0 = neither bound pins  |  1 = lower pins  |  2 = upper pins  |  3 = both pin
    // v0.8.2 R11 (#3): pinning is judged against the CI grid's OWN
    // admitted span (gci_lo/gci_hi), not the estimation grid's -- the two
    // grids can admit different ranges, and the CI is inverted on the
    // former.
    // v0.9.2 R18 (user): surface silent per-point draw loss
    // v0.9.38: invalid draws leave candidate thresholds unresolved; the
    // warning on an incomplete set below covers them
    // v0.9.5 R21: the old "may be understated" warning is superseded --
    // the inversion summary is withdrawn outright when incomplete (the main
    // display branch explains it), and _bwarn stays 0 automatically since
    // gam_lo/gam_hi are missing.
    local _bwarn = 0
    if `do_grid_ci' {
        // v0.8.2 R10 (#2): pinning is judged against the ADMITTED grid
        // span, not the nominal trim bounds -- minregime/ties/rank pruning
        // can make an interior-looking endpoint the true edge of the
        // search space.
        local _range_bnd = (`=`gci_hi'') - (`=`gci_lo'')
        if !missing(`=`gci_lo'') & !missing(`=`gci_hi'') & `_range_bnd' > 0 ///
            & !missing(`=`gam_lo'') & !missing(`=`gam_hi'') {
            local _eps_bnd = 1e-4 * `_range_bnd'
            local _lo_pin = (abs((`=`gam_lo'') - (`=`gci_lo'')) < `_eps_bnd')
            local _hi_pin = (abs((`=`gam_hi'') - (`=`gci_hi'')) < `_eps_bnd')
            if `_lo_pin' & `_hi_pin' local _bwarn = 3
            else if `_lo_pin'        local _bwarn = 1
            else if `_hi_pin'        local _bwarn = 2
        }
    }

    if `do_grid_ci' & !missing(`ci_unres') & `ci_unres' > 0 {
        // v0.9.5 R21 (blocker): incomplete inversion -- no reported set.
        di as text "Threshold estimate:"
        di as text "   γ̂ = " as res %9.0g `gam'
        di ""
        di as text "   {err}Warning:{txt} " as res `ci_unres' as text " candidate threshold(s) could not be evaluated (e(ci_grid)),"
        di as text "   so no confidence set is reported; try another gridci() or trim()."
    }
    else if `do_grid_ci' & `=`ci_empty'' == 1 {
        // v0.7.0 (B3 fix): an empty acceptance set is reported, not hidden
        // behind a degenerate point CI.
        di as text "Threshold estimate:"
        di as text "   γ̂ = " as res %9.0g `gam'
        di ""
        if `gci_adm' == 0 {
            di as text "   {err}Warning:{txt} no candidate threshold in the CI grid is admissible"
        }
        else {
            di as text "   {err}Warning:{txt} every candidate threshold is rejected at the " ///
               as res "`level'%" as text " level"
        }
        di as text "   (e(ci_empty) = 1); check with another trim() or gridci()."
    }
    else if `do_grid_ci' {
        local _ci_kind = cond(`flag_boot_exact', "unit", "wild")
        di as text "Threshold estimate and " as res "`level'%" ///
           as text " confidence set (grid bootstrap, `_ci_kind'):"
        di as text "   γ̂ = " as res %9.0g `gam' ///
           as text "   CI = [" as res %9.0g `gam_lo' ", " %9.0g `gam_hi' "]"

        // v0.9.38: the CI is the convex hull of the accepted set, as in the
        // Gong-Seo application and xthreg; the segments are in e(ci_nseg) and
        // e(ci_segments), not in the output

        // Display warning unless nowarn set. e(boundary_warn) flag is always
        // ereturn'd below regardless of display suppression.
        if `_bwarn' > 0 & "`nowarn'" == "" {
            di ""
            di as text "   {err}Warning:{txt} CI " _c
            // v0.8.2 R11 (#3): report the CI-grid admitted span -- the
            // frame the pin was detected in -- not the nominal trim bounds.
            local _glo = strtrim(string(`=`gci_lo'', "%9.0g"))
            local _ghi = strtrim(string(`=`gci_hi'', "%9.0g"))
            if `_bwarn' == 3 {
                di as text "bounds at both edges of the CI grid [" ///
                   as res "`_glo'" as text ", " as res "`_ghi'" as text "]."
            }
            else if `_bwarn' == 1 {
                di as text "lower bound at the edge of the CI grid (" ///
                   as res "`_glo'" as text ")."
            }
            else {
                di as text "upper bound at the edge of the CI grid (" ///
                   as res "`_ghi'" as text ")."
            }
            di as text "   Check with another trim()."
        }
    }
    else {
        di as text "Threshold estimate:"
        di as text "   γ̂ = " as res %9.0g `gam'
    }
    di ""
    di as text "Specification tests:"
    // v0.7.13 (audit): under -notest- the bootstrap tests are skipped and
    // their p-values are missing; printing "p = ." implied the tests ran and
    // failed. Gate the lines on !notest as well.
    if `do_grid_ci' & !`flag_notest' {
        // v0.9.4 R20 (#6) / v0.9.5 R21: a bare "p = ." hides WHY. Early
        // returns in the test (sample statistic not computable) leave the
        // valid count missing -- that case gets its own explanation.
        if missing(`=`pval_lin'') {
            if missing(`lin_valid') {
                di as text "   Linearity test not reported: the sample statistic could not be computed."
            }
            else {
                di as text "   Linearity test not reported: only " as res `lin_valid' ///
                    as text " of " as res `boot' as text " bootstrap draws were valid."
            }
        }
        else {
            di as text "   Linearity (H0: δ=0)      p = " as res %6.4f `pval_lin'
        }
        if !`flag_kink' & `flag_cont_test' {
            if missing(`=`pval_cont'') {
                if !missing(`cont_common') & `cont_common' < 2 {
                    di as text "   Continuity test not reported: fewer than two gamma points"
                    di as text "   were jointly feasible for the nested kink/jump comparison."
                }
                else if missing(`cont_valid') {
                    di as text "   Continuity test not reported: the sample statistic could not be computed."
                }
                else {
                    di as text "   Continuity test not reported: only " as res `cont_valid' ///
                        as text " of " as res `boot' as text " bootstrap draws were valid."
                }
            }
            else {
                di as text "   Continuity (H0: kink)    p = " as res %6.4f `pval_cont'
            }
        }
    }
    // v0.9.36: pointwise threshold test of citest(#)
    if `_has_citest' {
        local _ct_st = `citest_m'[1, 6]
        local _ct_g = strtrim(string(`citest_m'[1, 1], "%9.0g"))
        if inlist(`_ct_st', 1, 2) {
            di as text "   Threshold test (H0: γ = " as res "`_ct_g'" ///
               as text ")  D = " as res %7.3f `citest_m'[1, 2] ///
               as text "  p = " as res %6.4f `citest_m'[1, 7] ///
               as text "  " cond(`citest_m'[1, 4] == 1, "not rejected", "rejected")
        }
        else {
            di as text "   Threshold test (H0: γ = " as res "`_ct_g'" ///
               as text ") not evaluated (e(citest_status) = " as res `_ct_st' as text ")"
        }
    }
    // v0.9.10 R28: gamma-hat is grid-SELECTED and can be irregular under
    // the null, so the chi-square reference for J is a DIAGNOSTIC, not a
    // fully standard specification test. v0.9.37: df = L - k - 1 counts
    // gamma as an estimated parameter (regular identification), so the line
    // no longer says "conditional on gamma-hat".
    di as text "   Hansen J = " as res %6.3f `hansen' ///
       as text "  (df=" as res %2.0f `hansen_df' ///
       as text ")  p = " as res %6.4f `hansen_p'
    // v0.9.29: say why J is missing instead of printing a bare ".".
    if missing(`=`hansen'') {
        if `est_2s' == 0 {
            di as text "   Hansen J not available: the reported estimate is one-step GMM."
        }
        else {
            di as text "   Hansen J not available: no overidentifying restrictions (df <= 0)."
        }
    }
    di as text "   AR(1): z = " as res %6.3f `ar1' ///
       as text "  p = " as res %6.4f `ar1_p' ///
       as text "    AR(2): z = " as res %6.3f `ar2' ///
       as text "  p = " as res %6.4f `ar2_p'
    if "`nowarn'" == "" {
        if missing(`=`ar1'') | missing(`=`ar2'') {
            di as text "   A missing AR statistic means too few lag pairs or a nonpositive variance."
        }
        // v0.9.38: noted only when the AR statistics do not include gamma-hat
        if "`ar_joint'" != "1" di as text "   AR p-values are conditional on the selected threshold."
    }
    di ""
    // v0.8.0 (audit R5): display counts that match e(): equations = e(N)
    // (= e(N_stack): one row of e(sample) per transformed equation);
    // complete-case rows = e(N_raw).
    // v0.9.29: relabelled -- "obs used" suggested that complete-case rows
    // outside e(sample) were unused, although they enter as t-1 (FD) or
    // forward-mean (FOD) values.
    qui count if `_esample_actual'
    local n_used_raw = r(N)
    // v0.9.34: the admitted count is stage 1 on the initial grid, so show it
    // against the initial grid and list refine() points apart
    local _grid_s1 = cond(missing(`search_s1_n'), `grid_eff', `search_s1_n')
    local _grid_ref = `grid_eff' - `_grid_s1' - ("`kink_refined'" == "1")
    local _grid_txt = cond(`grid_adm' == `_grid_s1', "`grid_adm'", "`grid_adm' of `_grid_s1'")
    di as text "Sample: units = " as res `n_units' ///
       as text "  equations = " as res `n_used_raw' ///
       as text "  instruments = " as res `n_iv' ///
       as text "  grid = " as res "`_grid_txt'" ///
       as text cond(`_grid_ref' > 0, " + `_grid_ref' refine", "")
    di as text "{hline 78}"

    // v0.9.30: shown even under nowarn, because the instrument set differs
    // from the declared one (as xtabond2's "dropped due to collinearity").
    if `iv_common' > 0 {
        di as text "Note: " as res `iv_common' as text " instrument column(s) common to all units in a period were dropped"
        di as text "      (e(N_iv_common))" as res cond(`"`iv_common_vars'"' != "", ": `iv_common_vars'", "")
    }
    // v0.9.34: shown even under nowarn, for the same reason
    // v0.9.35: "linear combinations" only when every dropped column is one up
    // to rounding on Z itself (e(N_iv_dep_near) = 0)
    if `iv_dep' > 0 & `iv_dep_near' == 0 {
        di as text "Note: " as res `iv_dep' as text " instrument column(s) dropped as linear combinations of others"
        di as text "      (e(N_iv_dep))."
    }
    else if `iv_dep' > 0 {
        di as text "{err}Warning:{txt} " as res `iv_dep' as text " instrument column(s) dropped as dependent, " ///
            as res `iv_dep_near' as text " of them only nearly"
        di as text "      (e(N_iv_dep_near)); results depend on how the instruments are written."
    }

    // v0.7.12: post-estimation diagnostic warnings (respect nowarn).
    if "`nowarn'" == "" {
        // v0.9.29: >= rather than >. The centered moment covariance has rank
        // at most #units - 1, so from #instruments = #units the second-step
        // weight is singular and the command falls back to one-step GMM.
        if `=`n_iv'' >= `=`n_units'' {
            di as text "{err}Warning:{txt} " as res `=`n_iv'' as text " instruments for " ///
               as res `=`n_units'' as text " units; the second-step weight is unreliable."
            di as text "Use " as res "collapse" as text " or a tighter " as res "maxlag()" as text "."
        }
        if `est_2s' == 0 {
            di as text "{err}Warning:{txt} the two-step fit failed; the estimates are one-step GMM"
            di as text "(e(estimator_twostep) = 0)."
        }
        if `w1_fallback' > 0 {
            di as text "{err}Warning:{txt} singular first-step weight; " ///
                cond(`w1_fallback' == 1, "(Z'Z)^-1", "the identity") ///
                " used (e(W1_fallback) = " `w1_fallback' ")."
        }
        if `=`n_units'' < 30 {
            di as text "Note: few cross-sectional units (" as res `=`n_units''     ///
               as text "); GMM estimates and diagnostics may be unreliable."
        }
        // v0.9.34: the change in the intercept is identified by the units
        // whose regime changes within their equations (v0.9.35: only it; the
        // slope changes also use units that stay in the upper regime)
        if !missing(`n_switch') & `n_switch' < 10 {
            di as text "Note: only " as res `n_switch' as text " units change regime at γ̂ (e(N_switch))."
        }
        // v0.9.34: with (1 - level)(B + 1) < 1 no draw can reject
        if `do_grid_ci' & (1 - `level'/100)*(`boot' + 1) < 1 {
            di as text "Note: " as res "boot(`boot')" as text " is too small for level(" ///
               as res "`level'" as text "): no candidate threshold can be rejected."
        }
        if `flag_vce_wind' & `wind_applied' == 0 {
            // v0.9.29: distinguish the two causes.
            di as text "Note: the Windmeijer correction could not be applied; the cluster-robust"
            di as text "variance is reported (e(vce_applied) = 0)."
        }
        if `wind_applied' & "`same_threshold'" == "0" {
            di as text "Note: W2 was built at the stage-1 threshold, so the Windmeijer SEs are"
            di as text "approximate (e(wind_same_threshold) = 0)."
        }
        // v0.8.0 (audit R5): make the conditioning of the analytic SEs explicit.
        // v0.9.29: the static-panel convention does not justify them here.
        // v0.9.32: under kink the SEs include the estimation error of gamma-hat.
        // v0.9.35: so do those of the jump model (kernel derivative).
        // v0.9.38: the joint variance is named in the table header ("Joint
        // with estimated threshold"); its bandwidth is in e(gamma_bw)
        if "`kink_joint'" == "1" {
            // v0.9.35: a discrete q has no density for the kernel derivative
            if "`kink'" == "" & !missing(`q_nvals_bw') & `q_nvals_bw' < 10 {
                di as text "{err}Warning:{txt} q takes " as res `q_nvals_bw' as text " distinct values near γ̂ (e(q_nvals_bw)); the joint"
                di as text "variance assumes a continuous q. See e(V_cond), e(ar1_cond), e(ar2_cond)."
            }
        }
        else {
            di as text "Note: the joint variance is not available; the slope SEs treat γ̂ as"
            di as text "known (e(joint_vce) = 0)."
        }
        if `bci_valid' {
            di as text "      Threshold-search-aware bootstrap CIs for the slopes are in"
            di as text "      " as res "e(b_bootci)" as text " (cluster wild residual bootstrap, B=" as res `bci_B' as text " valid draws;"
            di as text "      continuity robustness is not theoretically established)."
            // Failed fixed-B draws are exposed and never replaced by a
            // different estimator or a replacement random draw.
            if `bci_fb' > 0 {
                di as text "Note: " as res `bci_fb' as text " fixed-B draw(s) failed numerically (" ///
                    as res `bci_att' as text " attempted for " as res `bci_B' ///
                    as text " valid); see e(boot_coef_failed)."
            }
            if `bci_B' < 100 {
                di as text "Note: fewer than 100 valid draws -- bootstrap quantiles are noisy;"
                di as text "consider a larger boot()."
            }
            if `bci_skip' > 0 {
                di as text "Note: the gamma* re-search skipped " as res `bci_skip' ///
                    as text " estimation-grid point(s) lacking the fast path."
            }
        }
    }
    // A requested inference object that failed is not a cosmetic warning:
    // report it even under nowarn so a missing e(b_bootci) cannot pass silently.
    if `do_grid_ci' & "`coefboot'" != "none" & !`bci_valid' {
        local _cbmode = cond(`est_2s' == 1 & "`coefboot'" == "twostep", "two-step", "one-step")
        if `bci_B' >= 10 & `bci_B' >= ceil(.9*`boot') {
            di as text "{err}Warning:{txt} successful coefficient-bootstrap replays did not yield"
            di as text "finite interval bounds; e(b_bootci) not stored."
        }
        else if `bci_att' > 0 {
            di as text "{err}Warning:{txt} coefficient bootstrap could not reach 90% valid `_cbmode'"
            di as text "draws (valid " as res `bci_B' as text " of " as res `boot' as text " requested; " ///
                as res `bci_att' as text " attempted); e(b_bootci) not stored."
        }
        else {
            di as text "{err}Warning:{txt} coefficient bootstrap could not start a valid `_cbmode' replay;"
            di as text "no coefficient interval was delivered (e(b_bootci) not stored)."
        }
    }

    // v0.7.0 (A1 fix): esample() marks the estimation sample so that
    // post-estimation commands relying on e(sample) work correctly.
    // e(N) counts raw panel-time observations in the estimation sample;
    // e(N_stack) counts transformed-equation rows used by GMM.
    ereturn post `b' `V', obs(`n_used_raw') esample(`_esample_actual') depname("`depvar'")
    ereturn hidden scalar N_stack   = `=`nused''
    ereturn local predict    "xtdpthresh_p"
    // v0.9.38: predict returns cached statistics of the estimation rows, which
    // do not respond to at() or to e(b); margins is not supported
    ereturn hidden local marginsnotok "Residuals XB REGime ARResiduals"
    ereturn local cmdline    `"xtdpthresh `cmdline'"'
    ereturn local cmdversion "0.9.39"
    ereturn hidden scalar searchmax = `searchmax_effective'
    ereturn hidden scalar searchmax_specified = `searchmax_set'
    ereturn hidden scalar search_max_level = `search_max_level'
    ereturn local boottype "`boottype'"
    ereturn hidden local boottype_status "supported"
    ereturn hidden local history "`history'"
    // v0.8.0 (audit R5): explicit bootstrap metadata so users/scripts can
    // see WHICH bootstrap produced the CI without reading the help.
    // v0.9.2 R18 (#3): metadata SPLIT per inference object -- a single
    // bootstrap_method field misdescribed the threshold CI under
    // boottype(unit) and invited "everything is exact" readings.
    if `do_grid_ci' {
        if `flag_boot_exact' {
            ereturn hidden local threshold_bootstrap   "unit resampling with the structure of Gong-Seo Alg. 1 (unrestricted-residual DGP, recentered moments, per-draw Omega/W2*); first step with the sample W1, where Gong-Seo use the identity"
            ereturn hidden local threshold_resampling  "panel unit (iid with replacement, multiplicity weights)"
        }
        else {
            // v0.9.34 (C1): the criterion of the reported estimator, its
            // weight held at the sample value; one set of Mammen weights
            // serves every candidate (O1)
            local _tbw = cond(`est_2s' == 1, "two-step criterion, second-step weight W2", ///
                                             "one-step criterion, first-step weight W1")
            ereturn hidden local threshold_bootstrap   "cluster wild residual (`_tbw' fixed; the same draws at every candidate; approximation of Gong-Seo Alg. 1)"
            ereturn hidden local threshold_resampling  "panel unit (multiplicative Mammen weights)"
        }
        local _ccrit = cond(`flag_boot_exact' | `est_2s' == 1, "twostep", "onestep")
        ereturn local ci_criterion "`_ccrit'"
    }
    else {
        ereturn hidden local threshold_bootstrap   "none"
        ereturn hidden local threshold_resampling  "none"
    }
    if !`do_grid_ci' | "`coefboot'" == "none" {
        ereturn hidden local coefficient_bootstrap "none"
    }
    else if !`bci_valid' {
        ereturn hidden local coefficient_bootstrap "requested cluster wild residual replay; no coefficient interval delivered"
    }
    else {
        ereturn hidden local coefficient_bootstrap "fixed-B cluster wild residual (threshold-search-aware replay; NOT the Gong-Seo coefficient bootstrap)"
    }

    ereturn local depvar     "`depvar'"
    ereturn local q_var      "`q_var'"
    ereturn local indepvars  "`indepvars_lab'"
    ereturn local endog      "`endog_lab'"
    ereturn local predet     "`predet_lab'"
    ereturn local exog_extra "`exog_extra_lab'"
    ereturn local inst       "`inst_extra_lab'"
    ereturn hidden local gmmiv     "`gmmiv_lab'"
    ereturn hidden local lag_spec  `"`_lags_disp'"'
    ereturn hidden scalar custom_ivspec = `_custom_ivspec'
    ereturn local method     "`method'"
    // v0.7.13 (C1): e(vce) records the request; e(vce_applied)=1 only when
    // the Windmeijer correction actually replaced the reported V (two-step
    // path). On the one-step fallback the correction is undefined and the
    // paired robust sandwich is reported unchanged.
    // v0.8.0 (audit R5): e(vce) reports the VCE actually delivered;
    // e(vce_requested) preserves the request (they differ only on the
    // one-step fallback where the correction is undefined). e(vcetype)
    // says whether the slope SEs include the estimation error of gamma-hat
    // (joint variance; since 0.9.35 in both models) or treat it as fixed
    // (only when the joint variance could not be computed). Neither is
    // continuity-robust; threshold inference runs through the grid CI.
    ereturn hidden local vce_requested "`vce'"
    ereturn local vce        = cond(`wind_applied', "windmeijer", "robust")
    ereturn scalar vce_applied = `wind_applied'
    if "`kink_joint'" == "1" {
        ereturn local vcetype "Joint with estimated threshold"
        ereturn matrix V_cond = `V_cond'
    }
    else ereturn local vcetype "Conditional on estimated threshold"
    // v0.9.35: the AR statistics include gamma-hat when e(ar_joint) = 1
    if "`ar_joint'" == "1" ereturn hidden local ar_vcetype "Joint with estimated threshold"
    else ereturn hidden local ar_vcetype "Conditional on estimated threshold"
    // v0.9.35: e(joint_vce) for both models; e(kink_joint_vce) kept for kink
    if "`kink_joint'" == "1" | "`kink_joint'" == "0" {
        ereturn scalar joint_vce = `kink_joint'
    }
    else ereturn scalar joint_vce = .
    if "`kink'" != "" & ("`kink_joint'" == "1" | "`kink_joint'" == "0") {
        ereturn hidden scalar kink_joint_vce = `kink_joint'
    }
    else ereturn hidden scalar kink_joint_vce = .
    if "`kink'" == "" & "`gamma_bw'" != "" ereturn scalar gamma_bw = `gamma_bw'
    else ereturn scalar gamma_bw = .
    ereturn hidden scalar bwscale = `bwscale'
    // v0.9.35: distinct values of q within two bandwidths of gamma-hat
    ereturn scalar q_nvals_bw = `q_nvals_bw'
    if "`kink'" != "" & "`kink_refined'" != "" ereturn scalar kink_refined = `kink_refined'
    else ereturn scalar kink_refined = .
    // v0.8.0/0.8.1 (#2): threshold-search-aware cluster wild bootstrap CIs
    // for the slopes (rows lo/hi, columns follow e(b)). They complement the
    // conditional analytic SEs by adding gamma-search variability; their
    // continuity robustness is NOT theoretically established (the wild
    // scheme is a computational approximation of the Gong-Seo bootstrap).
    // Fixed-B draws that fail numerically are not replaced. A coefficient
    // interval is posted only when at least 90% (and at least 10) succeed;
    // attempted/success/failed expose the complete accounting.
    if `bci_valid' {
        matrix colnames `bci_mat' = `cnames'
        matrix rownames `bci_mat' = lo hi
        ereturn hidden matrix b_bootci = `bci_mat'
    }
    ereturn hidden scalar boot_coef_B = `bci_B'
    // v0.8.3 R12 (#5): attempted = draws actually attempted (999 attempts
    // with 0 successes is NOT "attempted 0"); success = successful draws
    // (B_eff, informative even when < 10 and no CI is produced); valid =
    // a CI matrix exists. boot_coef_B kept as the legacy success count.
    // v0.8.5 R14: under -noboot- nothing was requested of the coefficient
    // bootstrap (the boot() default would otherwise masquerade as a request)
    ereturn hidden scalar boot_coef_requested = cond(`do_grid_ci' & "`coefboot'" != "none", `boot', 0)
    ereturn hidden scalar boot_coef_attempted = `bci_att'
    // Failed fixed-B draws are discarded, never replaced or mixed in.
    ereturn hidden scalar boot_coef_failed    = `bci_fb'
    // v0.8.1 R7 (#4.2/#4.3): composition of the bootstrap distribution and
    // grid coverage, so users can see when the CI mixes estimators or the
    // gamma* re-search ran on a strict subset of the estimation grid.
    ereturn hidden scalar boot_coef_twostep  = `bci_2s'
    // (boot_coef_fallback removed v0.9.3: no fallback draws exist)
    // v0.8.2 R11 (#4): sizes of the two replay search spaces (stage 2 may
    // exceed stage 1 when points fail under W1 but solve under W2).
    ereturn hidden scalar boot_grid_stage1 = `bci_g1'
    ereturn hidden scalar boot_grid_stage2 = `bci_g2'
    // v0.8.1 R8 (#5): e(coefboot) reports what the bootstrap ACTUALLY
    // replayed -- on the one-step sample fallback a twostep request is
    // downgraded (sample-level, not a draw-level failure). The request is
    // preserved separately, and the sample estimator's own mode is stored.
    ereturn hidden local coefboot_requested "`coefboot'"
    // v0.9.4 R20 (#1): under coefboot(none) nothing replayed anything --
    // reporting "onestep" contradicted e(coefficient_bootstrap)="none".
    if !`do_grid_ci' | "`coefboot'" == "none" | `bci_att' == 0 {
        ereturn hidden local coefboot "none"
    }
    else {
        ereturn hidden local coefboot = cond(`est_2s' == 1 & "`coefboot'" == "twostep", "twostep", "onestep")
    }
    ereturn scalar estimator_twostep = `est_2s'
    // v0.9.29: first-step weight actually used (0 = as documented) and, for
    // vce(windmeijer), whether W2 was built at the reported threshold.
    ereturn scalar W1_fallback = `w1_fallback'
    ereturn scalar wind_same_threshold = cond(`wind_applied', `same_threshold', .)
    // v0.9.30: instrument columns dropped as multiples of the constant
    // instrument columns, and the variables common to all units in each period.
    ereturn scalar N_iv_common = `iv_common'
    ereturn scalar N_iv_dep = `iv_dep'
    // v0.9.35: dropped columns that are not linear combinations of the kept
    // ones (relative residual on Z above 1e-10), and the largest residual
    ereturn scalar N_iv_dep_near = `iv_dep_near'
    ereturn scalar iv_dep_res = `iv_dep_res'
    ereturn local iv_common = cond(`iv_common' > 0, "`iv_common_vars'", "")
    ereturn hidden local td_mode    = cond(`flag_td_fwl', "fwl", "")
    ereturn local panelvar   "`panelvar'"
    ereturn local timevar    "`timevar'"
    ereturn scalar gamma     = `gam'
    ereturn scalar obj       = `obj'
    ereturn scalar gamma_lo  = `gam_lo'
    ereturn scalar gamma_hi  = `gam_hi'
    ereturn scalar pval_lin  = `pval_lin'
    ereturn hidden scalar pval_cont = `pval_cont'
    // v0.9.4 R20 (#6): per-test bootstrap accounting
    ereturn hidden scalar boot_linearity_requested  = cond(`do_grid_ci' & !`flag_notest', `boot', 0)
    ereturn hidden scalar boot_linearity_valid      = `lin_valid'
    ereturn hidden scalar boot_continuity_requested = cond(`do_grid_ci' & !`flag_notest' & `flag_cont_test', `boot', 0)
    ereturn hidden scalar boot_continuity_valid     = `cont_valid'
    if `do_grid_ci' & "`rseed'" != "" {
        ereturn scalar rseed = `rseed'
    }
    else ereturn scalar rseed = .
    ereturn scalar ci_empty  = `ci_empty'
    ereturn scalar ci_nseg   = `ci_nseg'
    // v0.7.11: effective-sample trim bounds (the gamma grid domain), for
    // scripts and tests asserting gamma-hat and the CI lie inside them.
    ereturn scalar q_lo      = `q_lo'
    ereturn scalar q_hi      = `q_hi'
    ereturn hidden scalar N_trans   = `n_trans'
    ereturn scalar N_iv      = `n_iv'
    ereturn scalar N_units   = `n_units'
    // v0.9.37: the VCE, Hansen J and the wild bootstrap cluster on the panel
    // unit; N_clust counts the units with a transformed equation.
    ereturn scalar N_clust   = `n_units'
    ereturn local clustvar "`panelvar'"
    ereturn scalar N_switch  = `n_switch'
    ereturn scalar hansen    = `hansen'
    ereturn scalar hansen_df = `hansen_df'
    ereturn scalar hansen_p  = `hansen_p'
    ereturn scalar ar1       = `ar1'
    ereturn scalar ar1_p     = `ar1_p'
    ereturn scalar ar2       = `ar2'
    ereturn scalar ar2_p     = `ar2_p'
    ereturn scalar ar_joint  = `ar_joint'
    ereturn scalar ar1_cond  = `ar1_cond'
    ereturn scalar ar2_cond  = `ar2_cond'
    ereturn hidden scalar ar1_b0    = `ar1_b0'
    ereturn hidden scalar ar1_T1    = `ar1_T1'
    ereturn hidden scalar ar1_TT    = `ar1_TT'
    ereturn hidden scalar ar2_b0    = `ar2_b0'
    ereturn hidden scalar ar2_T1    = `ar2_T1'
    ereturn hidden scalar ar2_TT    = `ar2_TT'
    ereturn hidden scalar p_serial  = `p_serial'
    ereturn hidden scalar p_cache_sig = `p_sig'
    ereturn hidden local p_cache_token `"`_p_cache_token'"'
    // v0.9.6 R22 (#5): predict-cache data signature
    ereturn hidden local p_dsig `"`_dsig'"'
    ereturn hidden local p_dsig_vars "`_dsvars'"
    ereturn hidden local p_dsig_type "rowsig2"

    ereturn hidden scalar k_predet  = `k_predet'
    ereturn hidden scalar flag_kink = `flag_kink'
    ereturn hidden scalar flag_static = `flag_static'
    ereturn hidden scalar flag_td   = `flag_td'
    ereturn scalar boundary_warn = `_bwarn'
    // v0.7.13 (audit): store the confidence level like standard estimation
    // commands, so a later -ereturn display- (e.g. after estimates restore)
    // reproduces the same CI level instead of reverting to c(level).
    ereturn scalar level     = `level'
    // v0.8.3 R12 (#4): grid1 = the one-step search space (ok & fast_ok).
    // v0.9.38: the other search and grid bookkeeping is hidden (tests only)
    // or no longer posted.
    ereturn hidden scalar gamma_grid1_lo  = `grid_lo'
    ereturn hidden scalar gamma_grid1_hi  = `grid_hi'
    ereturn hidden scalar grid_requested  = `grid_req'
    ereturn hidden scalar grid_effective  = `grid_eff'
    ereturn scalar grid_admitted   = `grid_adm'
    ereturn hidden scalar grid_max_requested = `searchmax_effective'
    ereturn hidden scalar search_level2_points = `search_l2_n'
    ereturn hidden scalar search_level3_points = `search_l3_n'
    ereturn hidden scalar search_stage1_level = `search_s1_level'
    ereturn hidden scalar search_stage2_level = `search_s2_level'
    ereturn hidden scalar search_stage1_points = `search_s1_n'
    ereturn hidden scalar search_stage2_points = `search_s2_n'
    ereturn hidden scalar search_stage1_same_split = `search_s1_same'
    ereturn hidden scalar search_stage2_same_split = `search_s2_same'
    ereturn hidden scalar search_stage1_rel_gain = `search_s1_gain'
    ereturn hidden scalar search_stage2_rel_gain = `search_s2_gain'
    ereturn hidden scalar search_stage1_converged = `search_s1_conv'
    ereturn hidden scalar search_stage2_converged = `search_s2_conv'
    ereturn hidden scalar search_converged = `search_converged'
    // Legacy adaptive-search fields are retained for one compatibility
    // release. They are non-applicable under the v0.9.26 fixed-grid contract.
    ereturn hidden scalar search_cap_exhausted = `search_hit_max'
    ereturn hidden scalar search_hit_max = `search_hit_max'
    ereturn hidden scalar search_incomplete = `search_incomplete'
    ereturn hidden scalar search_W2_builds = `search_W2_builds'
    ereturn hidden scalar gamma_stage1 = `search_g1'
    ereturn hidden scalar gamma_stage2_global = `search_g2_global'
    ereturn hidden scalar obj_stage2_global = `search_o2_global'
    // v0.9.4 R20 (#3): unresolved gamma points (status 4-6) and the
    // incompleteness flag -- unresolved is NOT rejected.
    ereturn hidden scalar ci_unresolved = `ci_unres'
    ereturn scalar ci_incomplete = cond(missing(`ci_unres'), ., cond(`ci_unres' > 0, 1, 0))
    // v0.9.36: citest(#) -- the pointwise grid-bootstrap test at gamma = #
    if `_has_citest' {
        ereturn scalar citest_gamma  = `citest_m'[1, 1]
        ereturn scalar citest_D      = `citest_m'[1, 2]
        ereturn scalar citest_crit   = `citest_m'[1, 3]
        ereturn scalar citest_accept = `citest_m'[1, 4]
        ereturn scalar citest_draws  = `citest_m'[1, 5]
        ereturn scalar citest_status = `citest_m'[1, 6]
        ereturn scalar citest_p      = `citest_m'[1, 7]
        ereturn scalar seed_citest   = `seed_citest'
    }
    // v0.9.3 R19 (#8): the confidence SET, not just its hull
    // v0.9.3 hotfix: -matrix X = r(name)- with a nonexistent r() matrix
    // silently creates a 1x1 missing matrix (the scalar-expression reading;
    // same trap as R12 #1 on the bci matrix) -- gate on the column count,
    // not on mere existence.
    cap confirm matrix `ci_seg_m'
    if !_rc {
        if colsof(`ci_seg_m') == 2 {
            matrix colnames `ci_seg_m' = lower upper
            // v0.9.5 R21 (blocker): only a COMPLETE inversion yields the
            // set; e(ci_grid) holds the evaluated points otherwise (v0.9.38:
            // e(ci_segments_evaluated) is no longer posted)
            if missing(`ci_unres') | `ci_unres' == 0 {
                ereturn matrix ci_segments = `ci_seg_m'
            }
        }
    }
    cap confirm matrix `ci_tab_m'
    if !_rc {
        if colsof(`ci_tab_m') == 6 {
            matrix colnames `ci_tab_m' = gamma D_stat crit accepted B_valid status
            ereturn matrix ci_grid = `ci_tab_m'
        }
    }
    // v0.9.10 R27: refinement bookkeeping
    ereturn hidden scalar refine_requested  = `refine'
    ereturn hidden scalar refine_iterations = `ref_it'
    ereturn hidden scalar refine_added      = `ref_add'
    ereturn hidden local refine_stage = cond(`refine' > 0, "stage2_fixed_W2", "none")

    // Stamp e(cmd) last so an error while posting metadata cannot leave a
    // partial result set that falsely identifies itself as a valid fit.
    // v0.9.38: the upper-regime slopes (lower + change) and their variance
    // (none without slopes: a static jump model with no regressors)
    tempname _bup _Vup
    quietly _xdpt_upper
    if r(n_upper) > 0 {
        matrix `_bup' = r(b_upper)
        matrix `_Vup' = r(V_upper)
        ereturn matrix b_upper = `_bup'
        ereturn matrix V_upper = `_Vup'
    }
    ereturn local cmd "xtdpthresh"
    _xdpt_coeftab, level(`level')
end

// v0.9.38: the upper-regime slopes from e(b) and e(V). Jump model: lower +
// change for every slope (the intercept shift stays in change:_cons, since
// the lower-regime intercept is absorbed by the unit effects). Kink model:
// the slope of q above the threshold, lower:q + change:q (change:q alone when
// q is not a regressor). Returns r(b_upper), r(V_upper), and r(A), with
// r(b_upper) = e(b)*r(A)'.
program define _xdpt_upper, rclass
    tempname b V A bu Vu
    matrix `b' = e(b)
    matrix `V' = e(V)
    local k = colsof(`b')
    local cn : colfullnames `b'
    local nlow 0
    foreach c of local cn {
        if substr("`c'", 1, 6) == "lower:" local ++nlow
    }
    local un ""
    if e(flag_kink) != 1 & `nlow' == 0 {
        return scalar n_upper = 0
        exit
    }
    if e(flag_kink) == 1 {
        // one-sided hinge (q not a regressor): the slope of q is 0 below the
        // threshold, so the upper slope is change:q itself -- no upper block
        local jq 0
        local j 0
        foreach c of local cn {
            local ++j
            if `j' <= `nlow' & "`c'" == "lower:`e(q_var)'" local jq `j'
        }
        if `jq' == 0 {
            return scalar n_upper = 0
            exit
        }
        matrix `A' = J(1, `k', 0)
        matrix `A'[1, `k'] = 1
        matrix `A'[1, `jq'] = 1
        local un "upper:`e(q_var)'"
    }
    else {
        matrix `A' = J(`nlow', `k', 0)
        forvalues j = 1/`nlow' {
            matrix `A'[`j', `j'] = 1
            matrix `A'[`j', `nlow' + 1 + `j'] = 1
            local w : word `j' of `cn'
            local w = subinstr("`w'", "lower:", "upper:", 1)
            local un "`un' `w'"
        }
    }
    matrix `bu' = `b' * `A''
    matrix `Vu' = `A' * `V' * `A''
    matrix `Vu' = (`Vu' + `Vu'') / 2
    matrix colnames `bu' = `un'
    matrix rownames `bu' = y1
    matrix colnames `Vu' = `un'
    matrix rownames `Vu' = `un'
    local nup = rowsof(`A')
    return matrix b_upper = `bu'
    return matrix V_upper = `Vu'
    return matrix A = `A'
    return local upper_names "`un'"
    return scalar n_upper = `nup'
end

// v0.9.38: the coefficient table with three blocks -- lower, upper
// (= lower + change, from _xdpt_upper), and change; e(b) holds lower and
// change only. Falls back to -ereturn display- for results without the upper
// block.
program define _xdpt_coeftab
    syntax [, Level(cilevel)]
    local _mats : e(matrices)
    if !`: list posof "b_upper" in _mats' {
        ereturn display, level(`level')
        exit
    }
    tempname b V A T b3 V3
    matrix `b' = e(b)
    matrix `V' = e(V)
    quietly _xdpt_upper
    matrix `A' = r(A)
    local un "`r(upper_names)'"
    local k = colsof(`b')
    local cn : colfullnames `b'
    local nlow 0
    foreach c of local cn {
        if substr("`c'", 1, 6) == "lower:" local ++nlow
    }
    local nch = `k' - `nlow'
    // no lower block (kink without regressors): upper and change only
    if `nlow' > 0 {
        matrix `T' = (I(`nlow'), J(`nlow', `nch', 0)) \ `A' \ (J(`nch', `nlow', 0), I(`nch'))
    }
    else matrix `T' = `A' \ I(`nch')
    matrix `b3' = `b' * `T''
    matrix `V3' = `T' * `V' * `T''
    local names ""
    forvalues j = 1/`nlow' {
        local w : word `j' of `cn'
        local names "`names' `w'"
    }
    local names "`names' `un'"
    forvalues j = `=`nlow' + 1'/`k' {
        local w : word `j' of `cn'
        local names "`names' `w'"
    }
    matrix colnames `b3' = `names'
    matrix rownames `b3' = y1
    matrix colnames `V3' = `names'
    matrix rownames `V3' = `names'
    _coef_table, bmatrix(`b3') vmatrix(`V3') level(`level')
end


// v0.9.31: -tsrevar- ignores -set type-: a temporary takes the type of its
// source variable, so an operator on a float variable (D.x, LD.x, S.x) was
// evaluated in float precision. Each operator temporary is recomputed here in
// double precision; for double sources the values are unchanged.
program define _xdpt_tsdouble
    version 14.0
    syntax , EXPanded(string) LABels(string)
    local _n : word count `expanded'
    forvalues _i = 1/`_n' {
        local _tv : word `_i' of `expanded'
        local _ut : word `_i' of `labels'
        if strpos(`"`_ut'"', ".") & `"`_tv'"' != `"`_ut'"' {
            capture confirm variable `_tv', exact
            if !_rc {
                quietly recast double `_tv'
                quietly replace `_tv' = `_ut'
            }
        }
    }
end


// v0.9.29: decompose a (possibly) time-series-operated term, in the canonical
// spelling produced by -syntax varlist(ts)- (e.g. L2.x, LD.y, S12.x, F.y),
// into its base variable, its net lag (L minus F), and whether it contains a
// D., S., or F. operator, i.e. the current or a future value of the base.
// Unrecognized operator syntax is treated conservatively (hasdsf = 1).
program define _xdpt_tsterm, rclass
    args term
    local dot = strpos(`"`term'"', ".")
    if !`dot' {
        return local base `"`term'"'
        return scalar isop   = 0
        return scalar netlag = 0
        return scalar hasdsf = 0
        exit
    }
    local op   = lower(substr(`"`term'"', 1, `dot' - 1))
    local base = substr(`"`term'"', `dot' + 1, .)
    local netlag = 0
    local hasdsf = 0
    local rest "`op'"
    while "`rest'" != "" {
        local hit ""
        local tok ""
        local num ""
        if regexm("`rest'", "^([lfds])\(([0-9]+)\)") {
            local tok = regexs(1)
            local num = regexs(2)
            local hit = regexs(0)
        }
        else if regexm("`rest'", "^([lfds])([0-9]*)") {
            local tok = regexs(1)
            local num = regexs(2)
            local hit = regexs(0)
        }
        if "`hit'" == "" {
            local hasdsf = 1
            local rest ""
            continue
        }
        if "`num'" == "" local num 1
        if "`tok'" == "l" local netlag = `netlag' + `num'
        else if "`tok'" == "f" {
            local netlag = `netlag' - `num'
            local hasdsf = 1
        }
        else local hasdsf = 1
        local rest = substr("`rest'", strlen("`hit'") + 1, .)
    }
    return local base `"`base'"'
    return scalar isop   = 1
    return scalar netlag = `netlag'
    return scalar hasdsf = `hasdsf'
end

* Mata backend is precompiled in lxtdpthresh.mlib

* ============================================================================
* RELEASE HISTORY (plain comments; not displayed by -which-)
* ----------------------------------------------------------------------------
* 0.9.39  03dec2026 Variable-specific and group-specific GMM instrument lag
*                   windows and selective collapsing: new option ylags(),
*                   repeatable endogenous() and predetermined() with clause
*                   suboptions lag(a [b]), collapse, nocollapse, and noiv,
*                   repeatable gmmiv() for excluded lagged-level instruments,
*                   repeatable iv() with collapse or nocollapse, and open lag
*                   bounds ("."). Precompiled Mata library lxtdpthresh.mlib
*                   for Stata 14.2 or later. Full syntactic and numerical
*                   backward compatibility with version 0.9.38.
* 0.9.38  02oct2026 Pointwise bootstrap threshold test citest(#), upper-regime
*                   slopes and covariance matrix (e(b_upper), e(V_upper)),
*                   evaluation of [if] and [in] in the caller's row order,
*                   documented unit-resampling bootstrap boottype(unit), and
*                   streamlined output and help file.
* 0.9.35  27sep2026 Joint variance of the slope coefficients and the estimated
*                   threshold in the jump model (bwscale()), Arellano-Bond AR
*                   statistics accounting for threshold estimation, discrete-q
*                   bandwidth diagnostic (e(q_nvals_bw)), equilibrated matrix
*                   inversion, and linearized positive-semidefinite Windmeijer
*                   covariance correction.
* 0.9.0   20sep2026 Session support for -estimates restore- in -predict- (20
*                   most recent fits), confidence-set segment and grid tables
*                   (e(ci_segments), e(ci_grid)) with explicit status codes,
*                   and history(panel|sample) sample-boundary control.
* 0.8.0   10jul2026 Centered two-step moment covariance default with option
*                   nocenter, gridtype(uniform|quantile), gridsample(effective|
*                   observed), minregime(#), vce(windmeijer), and FWL common
*                   time-effects partialling (td).
* 0.7.0   10jun2026 Full Arellano-Bond (1991) AR(1) and AR(2) statistics,
*                   companion postestimation command xtdpthresh_p, batched
*                   grid-bootstrap confidence sets, and reproducible rseed(#).
* 0.6.0   25apr2026 Initial SSC release.
* ============================================================================
