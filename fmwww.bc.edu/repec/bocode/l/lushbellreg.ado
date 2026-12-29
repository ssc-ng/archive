*! version 1.0.1  28dec2026  Eliya Lushiku
*! Bell, zero-inflated Bell, and hurdle Bell regression for overdispersed counts
program lushbellreg, eclass byable(onecall) properties(svyb svyj svyr irr)
    version 17
    if _by() {
        local BY `"by `_byvars'`_byrc0':"'
    }
    if replay() {
        if _by() {
            error 190
        }
        if "`e(cmd)'" != "lushbellreg" {
            error 301
        }
        Display `0'
        exit
    }
    `BY' Estimate `0'
    ereturn local cmdline `"lushbellreg `0'"'
end

program Estimate, eclass byable(recall)
    version 17
    syntax varlist(numeric fv) [if] [in] [fw pw iw] [,  ///
        INFlate(string)                                 ///
        HURdle(string)                                  ///
        noCONstant                                      ///
        OFFset(varname numeric)                         ///
        Exposure(varname numeric)                       ///
        VCE(passthru)                                   ///
        IRr                                             ///
        Level(cilevel)                                  ///
        * ]

    _get_diopts diopts options, `options'
    mlopts mlopts, `options'
    local cns `"`s(constraints)'"'

    if `"`inflate'"' != "" & `"`hurdle'"' != "" {
        display as error "options inflate() and hurdle() may not be combined"
        exit 184
    }
    if "`offset'" != "" & "`exposure'" != "" {
        display as error "options offset() and exposure() may not be combined"
        exit 184
    }

    gettoken y x : varlist
    _fv_check_depvar `y'

    // ---- estimation sample -------------------------------------------
    marksample touse
    if "`offset'`exposure'" != "" {
        markout `touse' `offset' `exposure'
    }
    if regexm(`"`vce'"', "\( *cl[a-z]* +([^)]+)\)") {
        local clvars = regexs(1)
        markout `touse' `clvars', strok
    }

    // ---- which model -------------------------------------------------
    local model "bell"
    local zeq   ""
    if `"`inflate'"' != "" {
        local model "zibell"
        local zeq   "inflate"
        ParseZero `inflate'
    }
    if `"`hurdle'"' != "" {
        local model "hbell"
        local zeq   "hurdle"
        ParseZero `hurdle'
    }
    if "`zeq'" != "" {
        local z     "`s(zvars)'"
        local zcons "`s(zcons)'"
        if "`z'" != "" {
            markout `touse' `z'
        }
    }

    local wgt ""
    if "`weight'" != "" {
        local wgt "[`weight'`exp']"
    }

    // ---- check the outcome -------------------------------------------
    quietly count if `touse'
    if r(N) == 0 {
        error 2000
    }
    capture assert `y' >= 0 & `y' == int(`y') if `touse'
    if _rc {
        display as error "`y' must contain only nonnegative integers"
        exit 459
    }
    if "`exposure'" != "" {
        capture assert `exposure' > 0 if `touse'
        if _rc {
            display as error "exposure() must be greater than zero"
            exit 459
        }
    }
    quietly count if `touse' & `y' == 0
    local nzero = r(N)
    if "`weight'" == "fweight" {
        // count observations, not rows, as e(N) does (Choonjoo Lee)
        quietly summarize `y' `wgt' if `touse' & `y' == 0, meanonly
        local nzero = r(N)
    }
    quietly count if `touse' & `y' > 0
    local npos = r(N)
    if `npos' == 0 {
        display as error "`y' is zero for every observation"
        exit 498
    }
    if "`zeq'" != "" & `nzero' == 0 {
        display as error "`y' is never zero; `zeq'() is not appropriate"
        exit 498
    }

    // ---- collinearity ------------------------------------------------
    if "`x'" != "" {
        _rmcoll `x' `wgt' if `touse', `constant' expand
        local x "`r(varlist)'"
    }
    if "`x'" == "" & "`constant'" != "" {
        display as error "the count equation has no parameters"
        exit 102
    }
    if "`z'" != "" {
        _rmcoll `z' `wgt' if `touse', `zcons' expand
        local z "`r(varlist)'"
    }

    // ---- log Bell numbers, computed once -----------------------------
    tempvar lnb
    quietly generate double `lnb' = .
    lushbellreg_lnb `lnb' `y' `touse'

    // ---- build equations ---------------------------------------------
    local off ""
    if "`offset'" != "" {
        local off "offset(`offset')"
    }
    if "`exposure'" != "" {
        local off "exposure(`exposure')"
    }
    local o1 = strtrim("`constant' `off'")
    if "`o1'" != "" {
        local o1 ", `o1'"
    }
    local eq1 "(`y': `y' = `x'`o1')"
    local eq0 "(`y': `y' = "
    if "`off'" != "" {
        local eq0 "`eq0', `off'"
    }
    local eq0 "`eq0')"
    local eq2 ""
    if "`zeq'" != "" {
        if "`z'" == "" {
            local eq2 "(`zeq':)"
        }
        else if "`zcons'" != "" {
            local eq2 "(`zeq': `z', `zcons')"
        }
        else {
            local eq2 "(`zeq': `z')"
        }
    }

    if "`model'" == "bell" {
        local eval  "lushbellreg_lf"
        local title "Bell regression"
    }
    if "`model'" == "zibell" {
        local eval  "lushbellreg_zi_lf"
        local title "Zero-inflated Bell regression"
    }
    if "`model'" == "hbell" {
        local eval  "lushbellreg_hu_lf"
        local title "Hurdle Bell regression"
    }

    // LR test against constant-only model only when it is valid
    local dolr = ("`x'" != "" & "`constant'" == "" & `"`cns'"' == "")
    if "`weight'" == "pweight" | regexm(`"`vce'"', "\( *(r|cl)") {
        local dolr = 0
    }

    // ---- starting values from Poisson --------------------------------
    tempname b0
    local init ""
    capture quietly poisson `y' `x' `wgt' if `touse', ///
        `constant' `off' iterate(50)
    if _rc == 0 {
        matrix `b0' = e(b)
        if !matmissing(`b0') {
            local init "init(`b0', skip) search(off)"
        }
    }

    // ---- fit ---------------------------------------------------------
    global LUSHBELLREG_lnb "`lnb'"
    capture noisily {
        local lf0 ""
        if `dolr' {
            local cap ""
            if strpos(`"`mlopts'"', "iter") == 0 {
                local cap "iterate(100)"
            }
            capture quietly ml model lf1 `eval' `eq0' `eq2' `wgt' ///
                if `touse', maximize missing nopreserve `cap' `mlopts'
            if _rc == 1 {
                exit 1
            }
            if _rc == 0 {
                if e(converged) == 1 {
                    local k0  = e(rank)
                    local ll0 = e(ll)
                    local lf0 "lf0(`k0' `ll0')"
                }
            }
        }
        ml model lf1 `eval' `eq1' `eq2' `wgt' if `touse',   ///
            maximize missing nopreserve `init' `lf0' `vce'  ///
            title("`title'") `mlopts'
    }
    local rc = _rc
    macro drop LUSHBELLREG_lnb
    if `rc' {
        exit `rc'
    }

    // ---- stored results ----------------------------------------------
    if "`lf0'" != "" {
        ereturn scalar r2_p = 1 - e(ll)/e(ll_0)
    }
    ereturn scalar N_zero  = `nzero'
    ereturn scalar k_eform = 1
    ereturn local model        "`model'"
    ereturn local zeroeq       "`zeq'"
    ereturn local title        "`title'"
    ereturn local marginsnotok "STDP SCores"
    ereturn local predict      "lushbellreg_p"
    ereturn local cmd          "lushbellreg"

    Display, level(`level') `irr' `diopts'
end

program ParseZero, sclass
    version 17
    syntax anything(name=zspec) [, noCONstant]
    sreturn clear
    if "`zspec'" == "_cons" {
        if "`constant'" != "" {
            display as error "_cons and noconstant may not be combined"
            exit 184
        }
        sreturn local zvars ""
        sreturn local zcons ""
        exit
    }
    local 0 `"`zspec'"'
    syntax varlist(numeric fv)
    sreturn local zvars "`varlist'"
    sreturn local zcons "`constant'"
end

program Display
    version 17
    syntax [, IRr Level(cilevel) *]
    _get_diopts diopts, `options'
    ml display, level(`level') `irr' `diopts'
    if "`e(model)'" == "zibell" {
        display as text "Note: equation {bf:inflate} is a logit for a structural zero."
    }
    if "`e(model)'" == "hbell" {
        display as text "Note: equation {bf:hurdle} is a logit for a positive count (`e(depvar)' > 0)."
    }
end
