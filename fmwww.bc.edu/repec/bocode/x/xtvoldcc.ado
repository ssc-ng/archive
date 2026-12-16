*! xtvoldcc 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel dynamic conditional correlation (DCC) GARCH
program define xtvoldcc, eclass sortpreserve
    version 15
    if replay() {
        if "`e(cmd)'" != "xtvoldcc" error 301
        syntax [, Level(cilevel)]
        _xtvoldcc_display, level(`level')
        exit
    }
    syntax varlist(min=1 numeric ts) [if] [in] [, XVars(varlist numeric ts)   ///
        MODE(string) PAIRs(string) VMODel(string) VFE noFE                   ///
        DISTribution(string) VCE(string) TECHnique(string) ITERate(integer 300) ///
        TRACE GENcorr(name) Level(cilevel) ]
    _xtvol_load
    local k : word count `varlist'
    local mode = lower("`mode'")
    if "`mode'" == "" local mode = cond(`k' > 1, "within", "across")
    if "`mode'" == "within" {
        local mcode 1
        if `k' < 2 {
            di as err "mode(within) needs two or more series per panel"
            exit 198
        }
    }
    else if "`mode'" == "across" {
        local mcode 2
        if `k' != 1 {
            di as err "mode(across) takes one series; the panels are the cross-section"
            exit 198
        }
    }
    else {
        di as err "mode() must be within or across"
        exit 198
    }
    local pairs = lower("`pairs'")
    if "`pairs'" == "" local pairs contiguous
    if !inlist("`pairs'", "contiguous", "all") {
        di as err "pairs() must be contiguous or all"
        exit 198
    }
    if "`gencorr'" != "" & `mcode' != 1 {
        di as err "gencorr() is available with mode(within)"
        exit 198
    }
    if "`gencorr'" != "" confirm new variable `gencorr'
    if "`vmodel'" == "" local vmodel garch
    if inlist("`vmodel'", "midas", "realized", "rgarch", "garchmidas") {
        di as err "vmodel() must be garch, gjr, egarch, aparch, tgarch or figarch"
        exit 198
    }
    if "`technique'" == "" local technique nr

    _xt, trequired
    local ivar `r(ivar)'
    local tvar `r(tvar)'
    marksample touse
    markout `touse' `xvars'

    /* --------------------------- first stage: univariate panel GARCH */
    tempname b V bj Vj bd Vd
    local zlist ""
    local llsum 0
    local j 0
    local first 1
    foreach y of local varlist {
        local ++j
        tempvar z`j'
        di as txt "First stage, series `j' (`y') ..."
        capture quietly xtvol `y' `xvars' if `touse', model(`vmodel') `vfe' `fe' ///
            distribution(`distribution') technique(`technique') iterate(`iterate')
        if _rc {
            di as err "first-stage estimation failed for `y'"
            exit 430
        }
        local llsum = `llsum' + e(ll)
        matrix `bj' = e(b)
        matrix `Vj' = e(V)
        local yl = substr(strtoname("`y'"), 1, 20)
        local eqs : coleq `bj'
        local neweq ""
        foreach e of local eqs {
            local neweq `neweq' `yl'_`e'
        }
        matrix coleq `bj' = `neweq'
        matrix coleq `Vj' = `neweq'
        matrix roweq `Vj' = `neweq'
        quietly predict double `z`j'', stdresid
        local zlist `zlist' `z`j''
        if `first' {
            matrix `b' = `bj'
            matrix `V' = `Vj'
            local first 0
        }
        else {
            matrix `b' = `b', `bj'
            local r1 = rowsof(`V')
            local r2 = rowsof(`Vj')
            matrix `V' = (`V', J(`r1', `r2', 0) \ J(`r2', `r1', 0), `Vj')
        }
        local vt1 "`e(title)'"
    }

    /* ------------------------------------ second stage: pooled DCC */
    tempvar ts gi gt
    quietly gen byte `ts' = `touse'
    markout `ts' `zlist'
    quietly egen long `gi' = group(`ivar') if `ts'
    quietly egen long `gt' = group(`tvar') if `ts'
    quietly summarize `gt', meanonly
    local TT = r(max)
    _xtvol_vceparse `vce'
    local vtype `s(vtype)'
    local dkl `s(dkl)'
    local vcetype `s(vcetype)'
    local vcelab `s(vcelab)'
    if `vtype' >= 5 {
        di as err "vce(bootstrap) is available for the univariate xtvol models only"
        exit 198
    }
    if `dkl' < 0 local dkl = floor(4*(`TT'/100)^(2/9))
    if `mcode' == 2 & `vtype' == 3 {
        di as txt "(note: in mode(across), vce(robust) clusters by pair of panels)"
    }
    local xv_maxiter `iterate'
    local xv_trace = ("`trace'" != "")
    local xv_tech `technique'
    di as txt "Second stage: DCC correlation dynamics ..."
    mata: xv_dcc("`zlist'", "`gi'", "`gt'", "`ts'", `mcode', "`pairs'", "`bd'", "`Vd'", `vtype', `dkl')

    matrix `b' = `b', `bd'
    local r1 = rowsof(`V')
    matrix `V' = (`V', J(`r1', 2, 0) \ J(2, `r1', 0), `Vd')
    if matmissing(`V') {
        di as txt "(note: missing variance entries set to zero)"
        mata: st_replacematrix("`V'", editmissing(st_matrix("`V'"), 0))
    }
    local a = `bd'[1,1]
    local bb = `bd'[1,2]
    tempname g
    matrix `g' = (1, 1)
    matrix `g' = `g'*`Vd'*`g''
    local perse = sqrt(`g'[1,1])

    local cnb : colfullnames `b'
    matrix colnames `V' = `cnb'
    matrix rownames `V' = `cnb'
    tempvar ts2
    quietly gen byte `ts2' = `ts'
    ereturn post `b' `V', esample(`ts') obs(`xv_nobs')
    ereturn scalar N_g     = `xv_N'
    ereturn scalar T       = `xv_T'
    ereturn scalar ll_dcc  = `xv_ll'
    ereturn scalar ll      = `llsum' + `xv_ll'
    ereturn scalar converged = `xv_conv'
    ereturn scalar k_series = `k'
    ereturn scalar pers    = `a' + `bb'
    ereturn scalar pers_se = `perse'
    if `mcode' == 2 ereturn scalar N_pairs = `xv_npair'
    ereturn local mode     "`mode'"
    ereturn local pairs    "`pairs'"
    ereturn local vmodel   "`vmodel'"
    ereturn local depvar   "`varlist'"
    ereturn local xvars    "`xvars'"
    ereturn local ivar     "`ivar'"
    ereturn local tvar     "`tvar'"
    ereturn local vce      "`vcelab'"
    if "`vcetype'" != "" ereturn local vcetype "`vcetype'"
    ereturn local title    "Panel DCC-GARCH (`mode' units)"
    ereturn local stage1   "`vt1'"
    ereturn local cmd      "xtvoldcc"

    if "`gencorr'" != "" {
        quietly gen double `gencorr' = .
        sort `gi' `gt'
        tempname bdd
        matrix `bdd' = e(b)
        matrix `bdd' = `bdd'[1, "DCC:a".."DCC:b"]
        mata: xv_dccrho("`bdd'", "`gencorr'", "`gi'", "`gt'", "`ts2'")
        local y1 : word 1 of `varlist'
        local y2 : word 2 of `varlist'
        label variable `gencorr' "DCC conditional correlation, `y1' and `y2'"
    }
    _xtvoldcc_display, level(`level')
end

program define _xtvoldcc_display
    version 15
    syntax [, Level(cilevel)]
    di _n as txt "`e(title)'"
    di as txt "Panel variable: " as res abbrev("`e(ivar)'", 14) ///
        _col(49) as txt "Number of obs" _col(67) "=" as res %10.0fc e(N)
    di as txt "Time variable:  " as res abbrev("`e(tvar)'", 14) ///
        _col(49) as txt "Number of panels" _col(67) "=" as res %10.0fc e(N_g)
    di as txt "First stage:    " as res "`e(stage1)'" ///
        _col(49) as txt "Log likelihood" _col(67) "=" as res %10.3f e(ll)
    if "`e(mode)'" == "across" {
        di as txt "Composite likelihood over " as res "`e(pairs)'" as txt " pairs of panels" ///
            _col(49) as txt "Pairs" _col(67) "=" as res %10.0fc e(N_pairs)
    }
    di
    ereturn display, level(`level')
    di as txt "Correlation persistence a + b = " as res %7.4f e(pers) ///
        as txt "  (s.e. " as res %6.4f e(pers_se) as txt ")"
    di as txt "Note: two-step estimator (Engle 2002). DCC standard errors are conditional on the"
    di as txt "first-stage estimates; first-stage blocks are reported with their own variances."
    if e(converged) == 0 di as err "Warning: convergence not achieved"
end
