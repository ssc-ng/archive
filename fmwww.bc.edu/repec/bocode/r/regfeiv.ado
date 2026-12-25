*===================================================================================*
* Ado-file:     regfeiv - instrumental-variable estimation with high-dimensional
*               fixed effects, backed by the independent Rust native engine.
* Author:       Weiwei Zheng
* Version:      2.2.0
* Date:         2026-12-24
* E-mail:       vivid_zheng@126.com
* Homepage:     http://weiweizheng.eu.org
* Copyright:    ETASeminar Since 2026
* Description:  Linear instrumental-variables estimation with any number of
*               absorbed fixed effects: two-stage least squares (2SLS, default),
*               LIML (liml option) and two-step GMM (gmm option), with robust,
*               cluster and classical VCE and the Hansen J test; the control
*               function approach is available through the cf option. Syntax
*                   regfeiv depvar [exogvars] (endogvars = instruments), absorb(...)
*               The fixed effects are absorbed with the same Rust-native engine as
*               regfe; the first stage can be printed before the second stage with
*               the first option.
*===================================================================================*

program define regfeiv, eclass
    if c(stata_version) >= 19 version 19
    else version 16

    syntax [anything(name=vlist)] [if] [in] [aw fw pw iw], ///
        [ABSorb(string asis) CLUSter(string) VCE(string) ROBust Level(integer 95) ///
         RESIDuals(name) FIRST FFirst TABle IVRegress TSLS LIML GMM GMM2s CF TOLerance(real 1e-8) ITERate(integer 16000) ///
         KEEPsingletons NOCONstant NOOMitted SY *]

    // ---- replay ---------------------------------------------------------
    if trim("`vlist'") == "" {
        if `"`e(cmd)'"' != "regfeiv" error 301
        _regfeiv_preamble
        _regfeiv_header
        ereturn display, level(`level')
        if "`sy'" != "" _regfeiv_footer, sy
        else _regfeiv_footer
        exit
    }

    if `"`options'"' != "" {
        di as error `"regfeiv: option `options' not supported"'
        exit 198
    }
    if "`weight'" != "" {
        di as error "regfeiv: weights are not supported yet"
        exit 198
    }
    local cf_flag = cond("`cf'" != "", 1, 0)
    local official_mode = cond("`ivregress'" != "", 1, 0)

    // ---- parse depvar [exog] (endog = instruments) ----------------------
    local s = trim("`vlist'")
    gettoken depvar rest : s
    confirm variable `depvar'
    local p1 = strpos(`"`rest'"', "(")
    local p2 = strpos(`"`rest'"', ")")
    if `p1' == 0 | `p2' == 0 | `p2' <= `p1' {
        di as error "regfeiv: syntax is {it:depvar} [exogvars] (endogvars = instruments)"
        exit 198
    }
    local exog_b = trim(substr(`"`rest'"', 1, `p1'-1))
    local inside = trim(substr(`"`rest'"', `p1'+1, `p2'-`p1'-1))
    local exog_a = trim(substr(`"`rest'"', `p2'+1, .))
    local exog = trim("`exog_b' `exog_a'")
    local eqp = strpos(`"`inside'"', "=")
    if `eqp' == 0 {
        di as error "regfeiv: syntax is {it:depvar} [exogvars] (endogvars = instruments)"
        exit 198
    }
    local endog = trim(substr(`"`inside'"', 1, `eqp'-1))
    local instr = trim(substr(`"`inside'"', `eqp'+1, .))
    if "`endog'" == "" | "`instr'" == "" {
        di as error "regfeiv: (endogvars = instruments) requires both lists"
        exit 198
    }

    // ---- cluster / vce --------------------------------------------------
    local clustervars "`cluster'"
    local vce_code 0
    local vce_text = lower(trim("`vce'"))
    if "`clustervars'" == "" & strpos("`vce_text'", "cluster") == 1 {
        local clustervars = trim(substr("`vce_text'", 8, .))
        local vce_text "cluster"
    }
    if "`clustervars'" != "" {
        local vce_code 2
    }
    else if inlist("`vce_text'", "robust", "hc1") | "`robust'" != "" {
        local vce_code 1
        local vce_text "robust"
    }
    else if inlist("`vce_text'", "unadjusted", "ols", "iid", "") {
        local vce_code 0
    }
    else {
        di as error "regfeiv: vce() must be unadjusted, robust, or cluster clustervars"
        exit 198
    }
    local ncl : word count `clustervars'
    if `cf_flag' & `ncl' > 1 {
        di as error "regfeiv: cf with more than one cluster variable is not supported yet"
        exit 198
    }

    // ---- estimator ------------------------------------------------------
    local est_code 0
    local est_name "2sls"
    if "`liml'" != "" {
        local est_code 1
        local est_name "liml"
    }
    if "`gmm'" != "" | "`gmm2s'" != "" {
        if `est_code' == 1 {
            di as error "regfeiv: specify only one of liml or gmm"
            exit 198
        }
        local est_code 2
        local est_name "gmm2s"
    }
    if "`tsls'" != "" & (`est_code' > 0 | `cf_flag') {
        di as error "regfeiv: tsls cannot be combined with cf, liml, or gmm"
        exit 198
    }
    if `cf_flag' & `est_code' > 0 {
        di as error "regfeiv: cf cannot be combined with liml or gmm"
        exit 198
    }
    if `official_mode' & (`cf_flag' | `est_code' > 0) {
        di as error "regfeiv: ivregress requires 2sls and cannot be combined with cf, liml, or gmm"
        exit 198
    }

    // ---- base sample ----------------------------------------------------
    if `iterate' < 1 | `iterate' >= . | `tolerance' <= 0 | `tolerance' >= . {
        di as error "iterate() and tolerance() must be positive and finite"
        exit 198
    }
    tempvar touse
    mark `touse' `if' `in'

    // ---- expand factor variables ---------------------------------------
    local exog_p ""
    if trim("`exog'") != "" {
        quietly fvexpand `exog' if `touse'
        local exog_terms `"`r(varlist)'"'
        local exog ""
        foreach v of local exog_terms {
            tempvar fvtmp
            quietly generate double `fvtmp' = `v' if `touse'
            quietly count if !missing(`fvtmp') & `fvtmp' != 0
            if r(N) > 0 {
                local exog "`exog' `v'"
                local exog_p "`exog_p' `fvtmp'"
            }
        }
    }
    quietly fvexpand `endog' if `touse'
    local endog_terms `"`r(varlist)'"'
    local endog ""
    local endog_p ""
    foreach v of local endog_terms {
        tempvar fvtmp
        quietly generate double `fvtmp' = `v' if `touse'
        quietly count if !missing(`fvtmp') & `fvtmp' != 0
        if r(N) > 0 {
            local endog "`endog' `v'"
            local endog_p "`endog_p' `fvtmp'"
        }
    }
    quietly fvexpand `instr' if `touse'
    local instr_terms `"`r(varlist)'"'
    local instr ""
    local instr_p ""
    foreach v of local instr_terms {
        tempvar fvtmp
        quietly generate double `fvtmp' = `v' if `touse'
        quietly count if !missing(`fvtmp') & `fvtmp' != 0
        if r(N) > 0 {
            local instr "`instr' `v'"
            local instr_p "`instr_p' `fvtmp'"
        }
    }
    local k1 : word count `exog'
    local k2 : word count `endog'
    local kz : word count `instr'
    if `k2' == 0 | `kz' < `k2' {
        di as error "regfeiv: insufficient excluded instruments after expansion"
        exit 481
    }
    local ksum = `k1' + `k2'
    local kzsum = `k1' + `kz'

    // ---- encode fixed effects into numeric columns ----------------------
    local feterms `absorb'
    local fe_names ""
    local d = 0
    foreach term of local feterms {
        local ++d
        local t = trim("`term'")
        local eqpos = strpos("`t'", "=")
        if `eqpos' > 0 local t = substr("`t'", `eqpos' + 1, .)
        local t_clean = subinstr("`t'", "i.", "", .)
        if strpos("`t'", "#c.") {
            di as error "regfeiv: absorbed slopes are not supported"
            exit 198
        }
        local t_clean = subinstr("`t_clean'", "c.", "", .)
        if strpos("`t_clean'", "#") {
            local parts : subinstr local t_clean "#" " ", all
            foreach p of local parts {
                capture confirm variable `p'
                if _rc {
                    di as error "regfeiv: variable `p' in absorbed term `term' not found"
                    exit 111
                }
                capture confirm numeric variable `p'
                if _rc {
                    di as error "regfeiv: absorbed interaction `term' must use numeric variables"
                    exit 198
                }
            }
            tempvar fe_`d'
            quietly egen long `fe_`d'' = group(`parts')
            local fe_names "`fe_names' `fe_`d''"
        }
        else {
            capture confirm variable `t_clean'
            if _rc {
                di as error "regfeiv: variable `t_clean' in absorb() not found"
                exit 111
            }
            capture confirm numeric variable `t_clean'
            if _rc {
                tempvar fe_`d'
                quietly egen long `fe_`d'' = group(`t_clean')
                local fe_names "`fe_names' `fe_`d''"
            }
            else {
                local fe_names "`fe_names' `t_clean'"
            }
        }
    }
    local nfe : word count `fe_names'

    // ---- complete the estimation sample ---------------------------------
    local cl_names ""
    foreach cv of local clustervars {
        capture confirm numeric variable `cv'
        if _rc {
            tempvar encoded
            quietly egen long `encoded' = group(`cv')
            local cl_names "`cl_names' `encoded'"
        }
        else local cl_names "`cl_names' `cv'"
    }
    local mvars "`depvar' `exog_p' `endog_p' `instr_p' `fe_names' `cl_names'"
    quietly markout `touse' `mvars', strok
    quietly count if `touse'
    local n_used = r(N)
    if `n_used' == 0 {
        di as error "regfeiv: no observations"
        exit 2000
    }

    local has_constant = cond("`noconstant'" == "", 1, 0)
    local addconst = cond(`has_constant' == 1 & `nfe' == 0, 1, 0)
    local want_resid = cond("`residuals'" == "", 0, 1)
    local want_first = cond("`first'" != "" | "`ffirst'" != "" | "`table'" != "", 1, 0)
    local want_table = cond("`table'" != "", 1, 0)
    local show_z = 0

    // ---- plugin varlist --------------------------------------------------
    local plugin_varlist "`depvar' `exog_p' `endog_p' `instr_p' `fe_names' `cl_names'"
    if `want_resid' {
        confirm new variable `residuals'
        tempvar residout
        quietly generate double `residout' = .
        local plugin_varlist "`plugin_varlist' `residout'"
    }
    local plugin_varlist "`plugin_varlist' `touse'"
    local touse_pos = 2 + `k1' + `k2' + `kz' + `nfe' + `ncl' + `want_resid'
    local drop_sing = cond("`keepsingletons'" == "" & `official_mode' == 0 & `nfe' > 0, 1, 0)

    // ---- residualised variables for the identification tests -----------
    // The native plugin writes within-transformed y, included regressors,
    // endogenous regressors, and excluded instruments for the Mata-based,
    // dependency-free diagnostics.
    local want_diag 0
    local dx1 ""
    local dx2 ""
    local dz ""
    local rgy ""
    if !`cf_flag' & `ncl' <= 1 {
        local want_diag 1
        tempvar rgy
        quietly gen double `rgy' = .
        local jx 0
        foreach v of local exog {
            local ++jx
            tempvar rgx1_`jx'
            quietly gen double `rgx1_`jx'' = .
            local dx1 "`dx1' `rgx1_`jx''"
        }
        local jx 0
        foreach v of local endog {
            local ++jx
            tempvar rgx2_`jx'
            quietly gen double `rgx2_`jx'' = .
            local dx2 "`dx2' `rgx2_`jx''"
        }
        local jx 0
        foreach v of local instr {
            local ++jx
            tempvar rgz_`jx'
            quietly gen double `rgz_`jx'' = .
            local dz "`dz' `rgz_`jx''"
        }
        local plugin_varlist "`plugin_varlist' `rgy' `dx1' `dx2' `dz'"
    }
    scalar regfeiv_idstat = .
    scalar regfeiv_iddf = .
    scalar regfeiv_idp = .
    scalar regfeiv_cdf = .
    scalar regfeiv_widstat = .
    scalar regfeiv_arf = .
    scalar regfeiv_arfp = .
    scalar regfeiv_archi2 = .
    scalar regfeiv_archi2p = .
    scalar regfeiv_ardf = .
    scalar regfeiv_ardfr = .
    scalar regfeiv_sstat = .
    scalar regfeiv_sstatp = .
    scalar regfeiv_sstatdf = .

    // ---- load and call the plugin --------------------------------------
    capture program list regfe_plugin
    if _rc {
        regfe_load
        local plugin_path `"`r(plugin_path)'"'
        if `"`plugin_path'"' == "" {
            di as error "regfeiv: could not locate the native plugin"
            exit 601
        }
        capture program drop regfe_plugin
        capture program regfe_plugin, plugin using(`"`plugin_path'"')
        if _rc & _rc != 110 {
            di as error "regfeiv: failed to load native plugin"
            exit 601
        }
    }

    scalar regfe_k1 = `k1'
    scalar regfe_k2 = `k2'
    scalar regfe_kz = `kz'
    scalar regfe_nfe = `nfe'
    scalar regfe_ncl = `ncl'
    scalar regfe_tol = `tolerance'
    scalar regfe_maxiter = `iterate'
    scalar regfe_has_constant = `has_constant'
    scalar regfe_vce = `vce_code'
    scalar regfe_has_weight = 0
    scalar regfe_want_resid = `want_resid'
    scalar regfe_drop_singletons = `drop_sing'
    scalar regfe_touse_pos = `touse_pos'
    scalar regfe_want_diag = `want_diag'
    scalar regfe_first = `want_first'
    scalar regfe_est = `est_code'
    scalar regfe_cf = `cf_flag'

    local ktot = `k1' + `k2' + `cf_flag'*`k2' + `addconst'
    matrix regfe_b = J(1, `ktot', 0)
    matrix regfe_V = J(`ktot', `ktot', 0)
    if `want_first' & `k2' > 0 {
        local kw = `kzsum' + `addconst'
        local fecons = cond(`nfe' > 0 & `has_constant' == 1, 1, 0)
        local kwx = `kw' + `fecons'
        matrix regfeiv_fs_b = J(`k2', `kwx', 0)
        matrix regfeiv_fs_se = J(`k2', `kwx', 0)
        matrix regfeiv_fs_F = J(1, `k2', 0)
        matrix regfeiv_fs_pr2 = J(1, `k2', 0)
        matrix regfeiv_fs_r2 = J(1, `k2', 0)
        matrix regfeiv_fs_r2a = J(1, `k2', 0)
        matrix regfeiv_fs_rmse = J(1, `k2', 0)
        matrix regfeiv_fs_rss = J(1, `k2', 0)
    }
    if `nfe' > 0 {
        matrix regfe_dof = J(`nfe', 5, 0)
    }

    global regfe_op "iv"
    global regfe_plugin_rc ""
    plugin call regfe_plugin `plugin_varlist' if `touse', iv
    if "$regfe_plugin_rc" != "0" {
        di as error "regfeiv: native plugin failed (rc=$regfe_plugin_rc)"
        exit 2001
    }

    if scalar(regfe_converged) != 1 {
        di as error "regfeiv: convergence not achieved"
        exit 430
    }
    local n_final = regfe_n_final
    if `n_final' < 1 local n_final = `n_used'

    // ---- dependency-free identification tests --------------------------
    if `want_diag' {
        local dfaval = scalar(regfe_df_a)
        if "`dfaval'" == "" local dfaval = 0
        _regfeiv_diag, touse(`touse') ydep(`rgy') xone(`dx1') xtwo(`dx2') zinst(`dz') ///
            n(`n_final') k1(`k1') k2(`k2') kz(`kz') ///
            vce_code(`vce_code') clustervars(`cl_names') ///
            df_a(`dfaval') addconst(`addconst')
    }

    // ---- post results ---------------------------------------------------
    local fsnames "`exog' `instr'"
    if `addconst' | (`nfe' > 0 & `has_constant' == 1) local fsnames "`fsnames' _cons"
    _regfeiv_post, depvar(`depvar') exogvars(`exog') endogvars(`endog') ///
        instrvars(`instr') n(`n_final') k1(`k1') k2(`k2') kz(`kz') ///
        vce_code(`vce_code') clustervars(`clustervars') feterms(`feterms') ///
        touse(`touse') level(`level') addconst(`addconst') hasconst(`has_constant') ///
        fsnames(`fsnames') first(`want_first') est(`est_name') cf(`cf_flag') official(`official_mode')

    ereturn repost, esample(`touse')
    ereturn scalar converged = 1
    if `want_resid' {
        quietly rename `residout' `residuals'
        quietly label variable `residuals' "residuals"
    }

    // ---- display results ------------------------------------------------
    _regfeiv_preamble
    if `want_first' & `k2' > 0 {
        _regfeiv_firststage
    }
    _regfeiv_header
    ereturn display, level(`level')
    if "`sy'" != "" _regfeiv_footer, sy
    else _regfeiv_footer
    if `want_table' & `k2' > 0 {
        _regfeiv_table
    }
    exit 0
end


*===================================================================================*
* Dependency-free identification diagnostics implemented in Mata.
*===================================================================================*
program define _regfeiv_diag
    if c(stata_version) >= 19 version 19
    else version 16
    syntax , TOUse(name) YDEP(name) XTWO(string) ZINST(string) ///
        N(integer) K1(integer) K2(integer) KZ(integer) VCE_code(integer) ///
        [XONE(string) CLUSTervars(string) DF_a(real 1) ADDconst(integer 0)]

    local cl ""
    if "`clustervars'" != "" local cl: word 1 of `clustervars'
    mata: _regfeiv_diag_mata("`touse'", "`ydep'", "`xone'", "`xtwo'", ///
        "`zinst'", "`cl'", `addconst', `vce_code', `df_a', `k1', `k2', `kz')
end

mata:
real matrix _regfeiv_scorecov(real matrix X, real colvector u,
    real matrix ord, real matrix info)
{
    real matrix scores, grouped
    real scalar j
    scores = X :* u
    if (!rows(ord)) return(cross(scores,scores))
    scores = scores[ord,.]
    grouped = J(rows(info),cols(scores),0)
    for (j=1; j<=rows(info); j++) grouped[j,.] = colsum(panelsubmatrix(scores,j,info))
    return(cross(grouped,grouped))
}

void _regfeiv_diag_mata(
    string scalar touse, string scalar vYdep, string scalar vX1,
    string scalar vX2, string scalar vZ, string scalar vCl,
    real scalar addconst, real scalar vce, real scalar df_a,
    real scalar k1, real scalar k2, real scalar kz)
{
    real scalar N, iv1, sdof, iddf, G, evmin, cd, wald, ardf, ardf_r
    real scalar arf, sstat, rss_y
    real matrix Yraw, Y, Zraw, Z, XB, M, W, R, A, S, V, Vb, Vz
    real matrix U, sv, Vt, L, direction, basis, scores
    real matrix Qyy, Qzz, Qzy, Q, ev, ord, info, cl, gv, Yall
    real matrix B, Rb, Eall, Sy, ew, gsw, Zfull, ones, piv, g

    Yraw = st_data(., tokens(vX2), touse)
    Zraw = st_data(., tokens(vZ), touse)
    N = rows(Yraw)
    if (N == 0 | k2 == 0 | kz == 0) return

    if (strlen(strtrim(vX1)) > 0) XB = st_data(., tokens(vX1), touse)
    else XB = J(N, 0, 0)
    if (addconst) {
        ones = J(N, 1, 1)
        if (cols(XB) == 0) XB = ones
        else XB = XB, ones
    }
    Y = Yraw
    Z = Zraw
    if (cols(XB) > 0) {
        M = invsym(cross(XB, XB))
        Y = Y - XB*M*cross(XB, Yraw)
        Z = Z - XB*M*cross(XB, Zraw)
    }

    ord = info = J(0,1,.)
    G = N
    if (vce == 2) {
        cl = st_data(., tokens(vCl), touse)
        ord = order(cl,1)
        info = panelsetup(cl[ord],1)
        G = rows(info)
        if (G < 2) _error(498)
    }
    iv1 = k1 + kz + addconst
    sdof = addconst ? 0 : df_a
    iddf = kz - k2 + 1
    st_numscalar("regfeiv_iddf", iddf)

    // The instrument-space product has kz-k2 structural zero eigenvalues.
    Qyy = cross(Y,Y)
    Qzz = cross(Z,Z)
    Qzy = cross(Z,Y)
    if (rank(Qyy)<k2 | rank(Qzz)<kz) _error(481)
    Q = invsym(Qyy)*Qzy'*invsym(Qzz)*Qzy
    ev = Re(eigenvalues(Q))
    evmin = max((0,min(ev)))
    if (evmin < 1) {
        cd = evmin/(1-evmin)*(N-sdof-iv1)/kz
        st_numscalar("regfeiv_cdf", cd)
        if (vce == 0) st_numscalar("regfeiv_widstat", cd)
    }
    if (vce == 0) {
        g = N*evmin
        st_numscalar("regfeiv_idstat", g)
        st_numscalar("regfeiv_idp", chi2tail(iddf,g))
    }
    else {
        // Project the reduced-form scores onto the rank-(k2-1) null space.
        R = Y-Z*invsym(Qzz)*Qzy
        if (k2 == 1) {
            basis = Z
            direction = 1
        }
        else {
            L = luinv(cholesky(Qzz))
            A = luinv(cholesky(Qyy))
            fullsvd(L*Qzy*A',U,sv,Vt)
            basis = Z*L'*U[.,k2..kz]
            direction = A'*Vt[k2,.]'
        }
        scores = Y*direction
        gv = cross(basis,scores)
        S = _regfeiv_scorecov(basis,scores,ord,info)
        if (rank(S)==iddf) {
            g = gv'*invsym(S)*gv
            st_numscalar("regfeiv_idstat",g)
            st_numscalar("regfeiv_idp",chi2tail(iddf,g))
        }
        V = _regfeiv_scorecov(basis,R*direction,ord,info)
        if (rank(V)==iddf) {
            wald = gv'*invsym(V)*gv
            if (vce == 1) st_numscalar("regfeiv_widstat", wald/N*(N-iv1-sdof)/kz)
            else st_numscalar("regfeiv_widstat", wald/(N-1)*(N-iv1-sdof)*(G-1)/G/kz)
        }
    }

    // Anderson-Rubin and Stock-Wright weak-instrument-robust tests.
    Y = st_data(., tokens(vYdep), touse)
    Yall = Y, Yraw
    Zfull = Z, XB
    B = invsym(cross(Zfull, Zfull)) * cross(Zfull, Yall)
    Rb = B[(1..kz), 1]
    Eall = Yall - Zfull*B
    rss_y = cross(Eall[.,1], Eall[.,1])
    if (vce == 0) Sy = (rss_y/N) * cross(Zfull, Zfull)
    else Sy = _regfeiv_scorecov(Zfull,Eall[.,1],ord,info)
    Vb = invsym(cross(Zfull, Zfull)) * Sy * invsym(cross(Zfull, Zfull))
    Vz = Vb[(1..kz), (1..kz)]
    if (rank(Vz)<kz) return
    ardf = kz
    if (vce == 2) ardf_r = G - 1
    else ardf_r = N - iv1 - sdof
    if (ardf_r < 1) ardf_r = 1
    g = Rb' * invsym(Vz) * Rb
    st_numscalar("regfeiv_archi2", g)
    st_numscalar("regfeiv_archi2p", chi2tail(ardf, g))
    st_numscalar("regfeiv_ardf", ardf)
    st_numscalar("regfeiv_ardfr", ardf_r)
    if (vce != 2) arf = g/N*(N-iv1-sdof)/ardf
    else arf = g/(N-1)*(N-iv1-sdof)*(G-1)/G/ardf
    st_numscalar("regfeiv_arf", arf)
    st_numscalar("regfeiv_arfp", Ftail(ardf, ardf_r, arf))

    if (cols(XB) > 0) ew = Y - XB*invsym(cross(XB,XB))*cross(XB,Y)
    else ew = Y
    gsw = cross(Zfull, ew)
    if (vce == 0) S = (cross(ew,ew)/N) * cross(Zfull, Zfull)
    else S = _regfeiv_scorecov(Zfull,ew,ord,info)
    if (rank(S)<cols(S)) return
    sstat = gsw' * invsym(S) * gsw
    st_numscalar("regfeiv_sstat", sstat)
    st_numscalar("regfeiv_sstatdf", ardf)
    st_numscalar("regfeiv_sstatp", chi2tail(ardf, sstat))
}
end


program define _regfeiv_post, eclass
    if c(stata_version) >= 19 version 19
    else version 16
    syntax , DEPvar(name) ENDOGvars(string) INSTRvars(string) ///
        N(integer) K1(integer) K2(integer) KZ(integer) VCE_code(integer) ///
        [EXOGvars(string) CLUSTervars(string) FETERMS(string) TOUse(name) Level(integer 95) ///
         ADDconst(integer 0) HASconst(integer 1) FSnames(string) FIRST(integer 0) EST(string) CF(integer 0) OFFicial(integer 0)]

    local nfe = wordcount("`feterms'")
    local ksl = `k1' + `k2'
    local dfm = `ksl' + `cf'*`k2'
    * ivreghdfe / ivregress style: instrumented (endogenous) first, then
    * included exogenous, then the control-function terms and the constant.
    local coefnames "`endogvars' `exogvars'"
    if `cf' {
        foreach ev of local endogvars {
            local coefnames "`coefnames' _cf_`ev'"
        }
    }

    tempname b V
    matrix `b' = regfe_b
    matrix `V' = regfe_V
    if `addconst' {
        local coefnames "`coefnames' _cons"
    }
    else if `nfe' > 0 & `hasconst' {
        * xhdfe / ivregress report the overall intercept that corresponds to
        * FE normalised to zero sample mean:  b0 = ybar - xbar'b.  Its
        * variance follows the delta method on the reported V (xbar treated
        * as fixed), the convention of xhdfe and ivregress with absorb().
        tempname xbar vb vc bnew Vnew nvb
        matrix `xbar' = J(`dfm', 1, 0)
        quietly summarize `depvar' if `touse', meanonly
        local cval = r(mean)
        local jj 0
        foreach ev of local endogvars {
            local ++jj
            quietly summarize `ev' if `touse', meanonly
            local xm = r(mean)
            matrix `xbar'[`jj', 1] = `xm'
            local cval = `cval' - `b'[1, `jj'] * `xm'
        }
        foreach xv of local exogvars {
            local ++jj
            quietly summarize `xv' if `touse', meanonly
            local xm = r(mean)
            matrix `xbar'[`jj', 1] = `xm'
            local cval = `cval' - `b'[1, `jj'] * `xm'
        }
        matrix `vb' = `V' * `xbar'
        matrix `vc' = `xbar'' * `vb'
        matrix `nvb' = -`vb'
        matrix `bnew' = `b'[1, 1..`dfm'], J(1, 1, `cval')
        matrix `Vnew' = (`V', `nvb') \ (`nvb'', `vc')
        matrix `b' = `bnew'
        matrix `V' = `Vnew'
        local coefnames "`coefnames' _cons"
    }
    if `official' {
        local fg 2
        if `vce_code' == 2 {
            local fg .
            foreach cv of local clustervars {
                capture levelsof `cv' if `touse', local(clevels)
                if _rc == 0 {
                    local ng : word count `clevels'
                    if `ng' < `fg' local fg = `ng'
                }
            }
            if `fg' >= . local fg = 2
            if `fg' < 2 local fg = 2
        }
        local dfa_rust = scalar(regfe_df_a)
        local dfm_rust = scalar(regfe_df_m)
        if `vce_code' == 2 {
            local fac = ((`n' - `dfa_rust' - `dfm_rust') / (`n' - 1)) * ((`fg' - 1) / `fg')
        }
        else {
            local fac = (`n' - `dfa_rust' - `dfm_rust') / `n'
        }
        matrix `V' = `fac' * `V'
    }
    matrix colnames `b' = `coefnames'
    matrix colnames `V' = `coefnames'
    matrix rownames `V' = `coefnames'

    local nobs = `n'
    local dfri = scalar(regfe_df_r)
    local dfai = scalar(regfe_df_a)
    if `official' {
        ereturn post `b' `V', depname(`depvar') obs(`nobs') dof(.)
        ereturn local Properties ""
    }
    else {
        ereturn post `b' `V', depname(`depvar') obs(`nobs') dof(`dfri')
    }

    ereturn scalar N = `nobs'
    ereturn scalar df_m = `dfm'
    ereturn scalar df_w = `ksl'
    ereturn scalar level = `level'
    if `official' ereturn scalar df_r = .
    else ereturn scalar df_r = `dfri'
    if `official' {
        local ncat 0
        foreach ft of local feterms {
            capture levelsof `ft' if `touse', local(flv)
            if _rc == 0 {
                local nf : word count `flv'
                local ncat = `ncat' + `nf'
            }
        }
        if `nfe' > 0 ereturn scalar df_a = `ncat' - `nfe'
        else ereturn scalar df_a = .
    }
    else {
        ereturn scalar df_a = `dfai'
    }
    ereturn scalar official = `official'
    capture confirm scalar regfe_rss
    if _rc == 0 ereturn scalar rss = regfe_rss
    else ereturn scalar rss = 0
    local rss = e(rss)
    local rssfe = `rss'
    local rmsedf = `nobs' - `dfai' - `dfm'
    if `official' local rmsedf = `nobs'
    ereturn scalar rmse = sqrt(`rss' / max(`rmsedf', 1))
    ereturn scalar k_endog = `k2'
    ereturn scalar k_exclinst = `kz'
    ereturn scalar N_hdfe = `nfe'
    ereturn scalar regfe_n_singletons = scalar(regfe_n_singletons)
    capture scalar r_it = scalar(regfe_iters)
    if _rc == 0 & r_it < . ereturn scalar regfe_iters = r_it
    capture scalar r_cv = scalar(regfe_converged)
    if _rc == 0 & r_cv < . ereturn scalar regfe_converged = r_cv

    // ---- overall and within sums of squares ---------------------------
    quietly summarize `depvar' if `touse'
    local yn = r(N)
    local tss_raw = cond(`yn' > 1, r(sd)^2 * (`yn' - 1), 0)
    quietly summarize `depvar' if `touse', meanonly
    local sumy2 = `tss_raw' + `yn'*r(mean)^2
    capture scalar tw = scalar(regfe_tssw)
    local tssw = .
    if _rc == 0 local tssw = tw
    if `tssw' >= . local tssw = `tss_raw'
    local tss_c = cond(`nfe' > 0, `tssw', `tss_raw')
    local tss_u = cond(`nfe' > 0, `tssw', `sumy2')
    ereturn scalar tss = `tss_c'
    ereturn scalar tss_centered = `tss_c'
    ereturn scalar tss_uncentered = `tss_u'
    ereturn scalar tss_raw = `tss_raw'
    local r2w = .
    if `tss_c' > 0 & `tss_c' < . local r2w = 1 - `rss' / `tss_c'
    local r2u = .
    if `tss_u' > 0 & `tss_u' < . local r2u = 1 - `rss' / `tss_u'
    local r2o = .
    if `tss_raw' > 0 & `tss_raw' < . local r2o = 1 - `rss' / `tss_raw'
    ereturn scalar r2 = `r2w'
    ereturn scalar r2_within = `r2w'
    ereturn scalar r2_centered = `r2w'
    ereturn scalar r2_uncentered = `r2u'
    local r2a = .
    if `r2w' < . local r2a = 1 - (1 - `r2w') * (`nobs' - 1) / max(`nobs' - `dfai' - `dfm' - 1, 1)
    ereturn scalar r2_a = `r2a'
    capture scalar dinit = scalar(regfe_df_a_initial)
    local dinit = .
    if _rc == 0 local dinit = dinit
    if `dinit' >= . local dinit = `dfai'
    ereturn scalar df_a_initial = `dinit'
    capture scalar dred = scalar(regfe_df_a_redundant)
    if _rc == 0 & dred < . ereturn scalar df_a_redundant = dred
    local r2ao = .
    if `r2o' < . {
        local r2ao = 1 - (`rss' / max(`nobs' - `dinit' - `dfm', 1)) / (`tss_raw' / max(`nobs' - 1, 1))
    }
    ereturn scalar r2_o = `r2o'
    ereturn scalar r2_a_o = `r2ao'

    // Wald chi2 / F for the structural slopes (excl. the constant)
    if `ksl' > 0 {
        tempname bsl Vsl Vinv W
        matrix `bsl' = e(b)
        matrix `Vsl' = e(V)
        matrix `bsl' = `bsl'[1, 1..`ksl']
        matrix `Vsl' = `Vsl'[1..`ksl', 1..`ksl']
        matrix `Vinv' = invsym(`Vsl')
        matrix `W' = `bsl' * `Vinv' * `bsl''
        local chi2 = `W'[1,1]
        if `chi2' < . & `chi2' >= 0 {
            ereturn scalar chi2 = `chi2'
            ereturn scalar p = chi2tail(`ksl', `chi2')
            local F = `chi2' / `ksl'
            ereturn scalar F = `F'
            ereturn scalar p_F = Ftail(`ksl', `dfri', `F')
        }
    }

    ereturn local cmd "regfeiv"
    ereturn local predict "regfe_p"
    ereturn local regfe_version "2.2.0"
    ereturn local depvar "`depvar'"
    ereturn local endog "`endogvars'"
    ereturn local exogr "`exogvars'"
    ereturn local exog "`exogvars' `instrvars'"
    ereturn local vars "`exogvars' `endogvars'"
    ereturn local instr "`instrvars'"
    ereturn local insts "`instrvars'"
    ereturn local instd "`endogvars'"
    ereturn local estimator "`est'"
    if "`est'" == "liml" {
        ereturn local title "LIML estimation"
        ereturn local model "liml"
        ereturn scalar lambda = scalar(regfe_kappa)
        ereturn scalar kclass = scalar(regfe_kappa)
    }
    else if "`est'" == "gmm2s" {
        ereturn local title "2-Step GMM estimation"
        ereturn local model "gmm2s"
    }
    else if `cf' {
        ereturn local estimator "cf"
        ereturn local title "Control-function estimation"
        ereturn local model "regfeiv"
        ereturn scalar k_cf = `k2'
    }
    else {
        ereturn local title "HDFE IV (2SLS) regression"
        ereturn local model "regfeiv"
    }

    local jj = scalar(regfe_J)
    if `jj' < . & `jj' >= 0 {
        local jdf = scalar(regfe_Jdf)
        ereturn scalar j = `jj'
        ereturn scalar jdf = `jdf'
        if `jdf' > 0 ereturn scalar jp = chi2tail(`jdf', `jj')
    }
    local sarg = scalar(regfe_sargan)
    if `sarg' < . & `vce_code' == 0 {
        ereturn scalar sargan = `sarg'
        local jdf = scalar(regfe_Jdf)
        if `jdf' > 0 ereturn scalar sarganp = chi2tail(`jdf', `sarg')
    }

    // identification statistics computed by _regfeiv_diag (if available)
    local ids = scalar(regfeiv_idstat)
    if "`ids'" != "." & `ids' < . {
        ereturn scalar idstat = `ids'
        ereturn scalar iddf = scalar(regfeiv_iddf)
        ereturn scalar idp = scalar(regfeiv_idp)
    }
    local cdfv = scalar(regfeiv_cdf)
    if "`cdfv'" != "." & `cdfv' < . {
        ereturn scalar cdf = `cdfv'
        local widv = scalar(regfeiv_widstat)
        if "`widv'" != "." & `widv' < . ereturn scalar widstat = `widv'
    }
    ereturn scalar endog_ct = `ksl' - `k1'
    ereturn scalar exexog_ct = `kz'
    ereturn scalar has_constant = `hasconst'
    local arfv = scalar(regfeiv_arf)
    if "`arfv'" != "." & `arfv' < . {
        ereturn scalar arf = `arfv'
        ereturn scalar arfp = scalar(regfeiv_arfp)
        ereturn scalar archi2 = scalar(regfeiv_archi2)
        ereturn scalar archi2p = scalar(regfeiv_archi2p)
        ereturn scalar ardf = scalar(regfeiv_ardf)
        ereturn scalar ardf_r = scalar(regfeiv_ardfr)
        ereturn scalar sstat = scalar(regfeiv_sstat)
        ereturn scalar sstatp = scalar(regfeiv_sstatp)
        ereturn scalar sstatdf = scalar(regfeiv_sstatdf)
    }

    if `vce_code' == 2 ereturn local vce "cluster"
    else if `vce_code' == 1 ereturn local vce "robust"
    else ereturn local vce "unadjusted"
    if `vce_code' == 1 | `vce_code' == 2 {
        ereturn local vcetype "Robust"
        ereturn local title3 "Statistics robust to heteroskedasticity"
    }

    local absvars_clean = subinstr("`feterms'", "i.", "", .)
    ereturn local absvars "`absvars_clean'"
    ereturn local fs_names "`fsnames'"
    if `first' {
        local fsdf = `nobs' - `dfai' - `k1' - `kz'
        if `vce_code' == 2 local fsdf = min(`fsdf', `dfri')
        ereturn scalar df_first = `fsdf'
        matrix colnames regfeiv_fs_b = `fsnames'
        matrix colnames regfeiv_fs_se = `fsnames'
        matrix rownames regfeiv_fs_b = `endogvars'
        matrix rownames regfeiv_fs_se = `endogvars'
        ereturn matrix first_b = regfeiv_fs_b, copy
        ereturn matrix first_se = regfeiv_fs_se, copy
        ereturn matrix first_F = regfeiv_fs_F, copy
    }
    capture confirm matrix regfe_dof
    if _rc == 0 & `nfe' > 0 ereturn matrix dof_table = regfe_dof

    if `vce_code' == 2 {
        local counter = 0
        local minc .
        foreach cv of local clustervars {
            local ++counter
            quietly levelsof `cv' if `touse', local(lv)
            local ng : word count `lv'
            ereturn scalar N_clust`counter' = `ng'
            ereturn local clustvar`counter' "`cv'"
            if `ng' < `minc' local minc = `ng'
        }
        ereturn scalar N_clustervars = `counter'
        ereturn local clustvar "`clustervars'"
        ereturn scalar N_clust = `minc'
    }
end


*===================================================================================*
* Preamble: singleton-observation and absorption-convergence notices.
*===================================================================================*
program define _regfeiv_preamble
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit

    local ns 0
    capture local ns = e(regfe_n_singletons)
    if `ns' > 0 {
        di as txt "(dropped " as res "`ns'" as txt " singleton observations)"
    }
    capture local ni = e(regfe_iters)
    if "`ni'" != "." & `ni' > 0 {
        di as txt "(MWFE estimator converged in `ni' iterations)"
    }
end


*===================================================================================*
* Official ivregress-compatible z-statistic coefficient display.
*===================================================================================*
program define _regfeiv_display_z
    if c(stata_version) >= 19 version 19
    else version 16
    syntax [, Level(integer 95)]

    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local cnames : colnames `b'
    local k : word count `cnames'
    local depn "`e(depvar)'"

    local cw = 13
    local pre 13
    foreach nm of local cnames {
        local ll = strlen("`nm'")
        if `ll' > `pre' local pre = `ll'
    }
    if `pre' < 13 local pre 13
    local pre = `pre' + 2

    di as txt "(Std. err. adjusted for " as res %10.0fc e(N_clust) as txt " clusters in " as res "`e(clustvar)'" as txt ")"
    di as txt "{hline 78}"
    local c1 = `pre' + 5
    local c2 = `pre' + 22
    local c3 = `pre' + 31
    local c4 = `pre' + 38
    local c5 = `pre' + 45
    local c6 = `pre' + 54
    di as txt %`pre's "" _col(`c1') as txt "Coefficient" _col(`c2') as txt "std. err." ///
        _col(`c3') as txt "z" _col(`c4') as txt "P>|z|" ///
        _col(`c5') as txt "[95% conf. interval]"
    di as txt "{hline 78}"
    local zcrit = invnormal(1 - (100 - `level')/200)
    forvalues i = 1/`k' {
        local nm : word `i' of `cnames'
        local bb = `b'[1, `i']
        local se = sqrt(`V'[`i', `i'])
        local zz = `bb'/`se'
        local p = 2*(1 - normal(abs(`zz')))
        local lo = `bb' - `zcrit'*`se'
        local hi = `bb' + `zcrit'*`se'
        di as txt %`pre's "`nm'" _col(`c1') as res %9.4f `bb' ///
            _col(`c2') as res %9.4f `se' ///
            _col(`c3') as res %7.4f `zz' ///
            _col(`c4') as res %7.4f `p' ///
            _col(`c5') as res %8.4f `lo' _col(`c6') as res %8.4f `hi'
    }
    di as txt "{hline 78}"
end


*===================================================================================*
* Header (above the coefficient table)
*===================================================================================*
program define _regfeiv_header
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit

    local nh = e(N_hdfe)
    local title "`e(title)'"
    local tl = strlen("`title'")
    di
    di as txt "`title'"
    di as txt "{hline `tl'}"
    di
    di as txt "Estimates efficient for homoskedasticity only"
    if "`e(vce)'" == "cluster" {
        di as txt "Statistics robust to heteroskedasticity and clustering on " as res "`e(clustvar)'"
    }
    else if "`e(vce)'" == "robust" {
        di as txt "Statistics robust to heteroskedasticity"
    }
    di

    if "`e(estimator)'" == "liml" {
        capture local kk = e(kclass)
        if "`kk'" != "." di as txt "k = " as res %12.8f `kk'
    }

    // ---- left block: cluster counts / HDFE absorption -------------------
    local nclv = e(N_clustervars)
    local firstline 1
    if "`nclv'" != "." & `nclv' > 0 {
        forvalues i = 1/`nclv' {
            local cvname "clustvar`i'"
            local cv "`e(`cvname')'"
            local ng = e(N_clust`i')
            if `firstline' {
                di as txt "Number of clusters (" as res "`cv'" as txt ") = " ///
                    as res %10.0fc `ng' _col(52) as txt "Number of obs" ///
                    _col(68) as txt "= " as res %10.0fc e(N)
                local firstline 0
            }
            else {
                di as txt "Number of clusters (" as res "`cv'" as txt ") = " as res %10.0fc `ng'
            }
        }
    }
    else {
        di as txt _col(52) "Number of obs" _col(68) as txt "= " as res %10.0fc e(N)
    }
    if `nh' > 0 {
        local gword "groups"
        if `nh' == 1 local gword "group"
        di as txt "Absorbing `nh' HDFE `gword'"
    }

    // ---- right block: fit statistics (ivreghdfe / xhdfe / ivregress) ----
    local dfm = e(df_m)
    local dfr = e(df_r)
    capture local fv = e(F)
    if "`fv'" != "." & `fv' < . {
        di as txt _col(52) "F(" as res %3.0f `dfm' as txt "," as res %5.0f `dfr' ///
            as txt ")" _col(68) as txt "= " as res %10.2f `fv'
        capture local pf = e(p_F)
        if "`pf'" != "." di as txt _col(52) "Prob > F" _col(68) as txt "= " ///
            as res %10.4f `pf'
    }
    capture local r2o = e(r2_o)
    if "`r2o'" != "." & `r2o' < . {
        di as txt _col(52) "R-squared" _col(68) as txt "= " as res %10.4f `r2o'
        capture local r2ao = e(r2_a_o)
        if "`r2ao'" != "." di as txt _col(52) "Adj R-squared" _col(68) as txt "= " ///
            as res %10.4f `r2ao'
    }
    capture local r2w = e(r2)
    if "`r2w'" != "." & `r2w' < . {
        di as txt _col(52) "Within R-sq." _col(68) as txt "= " as res %10.4f `r2w'
    }
    di as txt _col(52) "Root MSE" _col(68) as txt "= " as res %10.4f e(rmse)

    capture local chiv = e(chi2)
    if "`chiv'" != "." & `chiv' < . {
        di as txt _col(52) "Wald chi2(" as res "`dfm'" as txt ")" _col(68) as txt "= " ///
            as res %10.2f `chiv'
        di as txt _col(52) "Prob > chi2" _col(68) as txt "= " as res %10.4f e(p)
    }

    // ---- sums of squares block (ivreghdfe layout) -----------------------
    di
    capture local tc = e(tss_centered)
    if "`tc'" != "." {
        di as txt "Total (centered) SS     = " as res %14.6f `tc' ///
            _col(52) as txt "Centered R2   " as txt "= " as res %8.4f e(r2_centered)
    }
    capture local tu = e(tss_uncentered)
    if "`tu'" != "." {
        di as txt "Total (uncentered) SS   = " as res %14.6f `tu' ///
            _col(52) as txt "Uncentered R2 " as txt "= " as res %8.4f e(r2_uncentered)
    }
    di as txt "Residual SS             = " as res %14.6f e(rss)
    di
end


*===================================================================================*
* Footer: identification tests (ivreghdfe style), then the instrument lists.
*===================================================================================*
program define _regfeiv_footer
    if c(stata_version) >= 19 version 19
    else version 16
    syntax [, SY]
    if !c(noisily) exit

    local vcetxt "`e(vce)'"
    local is_iid = cond("`vcetxt'" == "unadjusted", 1, 0)

    capture scalar idv = e(idstat)
    local have_id = (_rc == 0 & idv < .)
    if `have_id' {
        di as txt "{hline 78}"
        if `is_iid' di as txt "Underidentification test" ///
            " (Anderson canon. corr. LM statistic):" _cont
        else di as txt "Underidentification test" ///
            " (Kleibergen-Paap rk LM statistic):" _cont
        di as res _col(71) %8.3f e(idstat)
        di as txt _col(52) "Chi-sq(" as res e(iddf) ///
            as txt ") P-val =  " as res _col(73) %6.4f e(idp)
        di as txt "{hline 78}"
    }
    if !missing(e(cdf)) {
        di as txt "Weak identification test (Cragg-Donald Wald F statistic):" _cont
        di as res _col(71) %8.3f e(cdf)
        capture scalar wv = e(widstat)
        if _rc == 0 & wv < . & `is_iid' == 0 {
            di as txt _col(26) "(Kleibergen-Paap rk Wald F statistic):" _cont
            di as res _col(71) %8.3f e(widstat)
        }
        local ckz = e(exexog_ct)
        local ck2 = e(endog_ct)
        local cest = "`e(estimator)'"
        _regfeiv_sydisp, kz(`ckz') kendog(`ck2') liml(`cest') `sy'
        di as txt "{hline 78}"
    }

    capture scalar jv = e(j)
    if _rc == 0 & jv < . {
        local jdf = e(jdf)
        if `jdf' > 0 {
            if `is_iid' {
                di as txt "Sargan statistic (overidentification test of all instruments):" _cont
            }
            else {
                di as txt "Hansen J statistic (overidentification test of all instruments):" _cont
            }
            di as res _col(71) %8.3f e(j)
            di as txt _col(52) "Chi-sq(" as res `jdf' ///
                as txt ") P-val =  " as res _col(73) %6.4f e(jp)
            di as txt "{hline 78}"
        }
        else {
            if `is_iid' {
                di as txt "Sargan statistic (overidentification test of all instruments):" _cont
            }
            else {
                di as txt "Hansen J statistic (overidentification test of all instruments):" _cont
            }
            di as res _col(71) %8.3f e(j)
            di as txt _col(52) "(equation exactly identified)"
            di as txt "{hline 78}"
        }
    }

    di as txt "Instrumented: " as res "`e(endog)'"
    if "`e(exogr)'" != "" {
        di as txt "Included instruments: " as res "`e(exogr)'"
    }
    if "`e(instr)'" != "" {
        di as txt "Excluded instruments: " as res "`e(instr)'"
    }
    if "`e(absvars)'" != "" {
        di as txt "Absorbed: " as res "`e(absvars)'"
    }
    capture local cfn = e(k_cf)
    if "`cfn'" != "." & `cfn' > 0 {
        di as txt "Control-function terms: " as res "_cf_`e(endog)'"
        di as txt "  (first-stage residuals added to the second stage; the" _n ///
            as txt "   coefficients on them are the control-function estimates)"
    }
    // ivregress-style classification lines
    di as txt "Endogenous: " as res "`e(endog)'"
    if "`e(exog)'" != "" di as txt "Exogenous:  " as res "`e(exog)'"
    if e(N_hdfe) > 0 & e(has_constant) > 0 {
        di as txt "Partialled-out: " as res "_cons"
        di as txt "    nb: total SS, model F and R2s are after partialling-out;" _n ///
            as txt "        any small-sample adjustments include partialled-out" _n ///
            as txt "        variables in regressor count K"
    }
    _regfeiv_dof
    exit 0
end


*===================================================================================*
* Print the "Absorbed degrees of freedom" table (reghdfe/ivreghdfe layout).
*===================================================================================*
program define _regfeiv_dof
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit
    capture confirm matrix e(dof_table)
    if _rc exit 0
    tempname T
    matrix `T' = e(dof_table)
    local rows = rowsof(`T')
    if `rows' < 1 exit 0

    local names "`e(absvars)'"
    if wordcount("`names'") != `rows' {
        local names : rownames `T'
    }
    local w = 12
    foreach nm of local names {
        local l = strlen("`nm'")
        if `l' > `w' local w = `l'
    }
    local tot = `w' + 3 + 9 + 12 + 12 + 5 + 1
    local dash "--------------------------------------------------------------------------------------------------------------------"
    local rule1 = substr("`dash'", 1, `tot' - 1) + "+"
    local rule2 = substr("`dash'", 1, `w' + 1) + "+" + substr("`dash'", 1, `tot' - `w' - 3) + "|"

    local explain_nested 0
    di as txt _n "Absorbed degrees of freedom:"
    di as txt "`rule1'"
    di as txt %`w's "Absorbed FE" " | Categories  - Redundant  = Num. Coefs |"
    di as txt "`rule2'"
    forvalues i = 1/`rows' {
        local nm : word `i' of `names'
        local cats = `T'[`i', 1]
        local red  = `T'[`i', 2]
        local num  = `T'[`i', 3]
        local note " "
        if `T'[`i', 5] == 1 {
            local note "*"
            local explain_nested 1
        }
        di as txt %`w's "`nm'" " | " %9.0f `cats' %12.0f `red' ///
            as res %12.0f `num' as txt "    `note'|"
    }
    di as txt "`rule1'"
    if `explain_nested' di as txt "* = FE nested within cluster; treated as redundant for DoF computation"
end


*===================================================================================*
* Stock-Yogo weak-identification critical values (Stock-Yogo 2005).
*===================================================================================*
capture mata mata drop _regfeiv_sytbuild
mata:
void _regfeiv_simcv(real scalar k, real scalar reps, string scalar outname)
{
    real matrix ref
    ref = (9.02, 7.85, 6.61, 5.83, 13.76, 9.18, 6.60, 5.49, 16.72, 10.23, 6.67, 5.32, 18.27, 10.78, 6.71, 5.19, 19.19, 11.08, 6.70, 5.09, 19.79, 11.25, 6.67, 5.01, 20.20, 11.36, 6.64, 4.93, 20.49, 11.42, 6.60, 4.87, 20.70, 11.46, 6.56, 4.81, 20.86, 11.49, 6.53, 4.76, 20.99, 11.50, 6.49, 4.71, 21.08, 11.50, 6.46, 4.67, 21.16, 11.50, 6.42, 4.63, 21.22, 11.49, 6.39, 4.59, 21.26, 11.49, 6.36, 4.56, 21.30, 11.48, 6.34, 4.53, 21.33, 11.46, 6.31, 4.50, 21.35, 11.45, 6.29, 4.47, 21.37, 11.44, 6.26, 4.45, 21.39, 11.43, 6.24, 4.43, 21.40, 11.41, 6.22, 4.40, 21.41, 11.40, 6.20, 4.38, 21.41, 11.39, 6.18, 4.36, 21.42, 11.38, 6.16, 4.35, 21.42, 11.36, 6.15, 4.33, 21.42, 11.35, 6.13, 4.31, 21.42, 11.34, 6.11, 4.30, 21.42, 11.32, 6.10, 4.28, 21.42, 11.31, 6.08, 4.27, 21.42, 11.30, 6.06, 4.25)
    if (k < 1 | k > 30) {
        st_matrix(outname, J(4,1,.))
        return
    }
    ref = colshape(ref, 4)
    st_matrix(outname, ref[k,.]')
}

end

program define _regfeiv_simdisp
    if c(stata_version) >= 19 version 19
    else version 16
    syntax, KZ(integer) KENDog(integer) LIML(string)
    if `kz' < 1 | `kz' > 30 | `kendog' != 1 {
        di as txt "Skeels-Windmeijer weak ID test critical values:" _col(42) as txt "<not available>"
        exit
    }
    tempname simcv
    matrix `simcv' = J(4,1,.)
    mata: _regfeiv_simcv(`kz', 20000, "`simcv'")
    local sizes 5 10 20 30
    local any 0
    forvalues i=1/4 {
        local s : word `i' of `sizes'
        local cv = `simcv'[`i',1]
        if `cv' < . {
            if `i' == 1 {
                di as txt "Skeels-Windmeijer weak ID test critical values:"
            }
            di as txt _col(42) "`s'% maximal relative bias" as res _col(73) %6.2f `cv'
            local any = `any' + 1
        }
    }
    capture matrix drop `simcv'
    if `any' == 0 {
        di as txt "Skeels-Windmeijer weak ID test critical values:" _col(42) as txt "<not available>"
    }
    else {
        di as txt "Source: Skeels and Windmeijer (2016/2018), 2SLS relative-bias criterion;"
        di as txt "        computed from the closed-form bias expectation and noncentral chi-square quantiles."
    }
end

mata:
void _regfeiv_sytbuild() {
    regfeiv_syt_table = J(100,16,.)
    st_matrix("regfeiv_syt", regfeiv_syt_table)
    regfeiv_syt_table[1,1] = 16.3800000000
    regfeiv_syt_table[1,2] = .
    regfeiv_syt_table[1,3] = 8.9600000000
    regfeiv_syt_table[1,4] = .
    regfeiv_syt_table[1,5] = 6.6600000000
    regfeiv_syt_table[1,6] = .
    regfeiv_syt_table[1,7] = 5.5300000000
    regfeiv_syt_table[1,8] = .
    regfeiv_syt_table[1,9] = 16.3800000000
    regfeiv_syt_table[1,10] = .
    regfeiv_syt_table[1,11] = 8.9600000000
    regfeiv_syt_table[1,12] = .
    regfeiv_syt_table[1,13] = 6.6600000000
    regfeiv_syt_table[1,14] = .
    regfeiv_syt_table[1,15] = 5.5300000000
    regfeiv_syt_table[1,16] = .
    regfeiv_syt_table[2,1] = 19.9300000000
    regfeiv_syt_table[2,2] = 7.0300000000
    regfeiv_syt_table[2,3] = 11.5900000000
    regfeiv_syt_table[2,4] = 4.5800000000
    regfeiv_syt_table[2,5] = 8.7500000000
    regfeiv_syt_table[2,6] = 3.9500000000
    regfeiv_syt_table[2,7] = 7.2500000000
    regfeiv_syt_table[2,8] = 3.6300000000
    regfeiv_syt_table[2,9] = 8.6800000000
    regfeiv_syt_table[2,10] = 7.0300000000
    regfeiv_syt_table[2,11] = 5.3300000000
    regfeiv_syt_table[2,12] = 4.5800000000
    regfeiv_syt_table[2,13] = 4.4200000000
    regfeiv_syt_table[2,14] = 3.9500000000
    regfeiv_syt_table[2,15] = 3.9200000000
    regfeiv_syt_table[2,16] = 3.6300000000
    regfeiv_syt_table[3,1] = 22.3000000000
    regfeiv_syt_table[3,2] = 13.4300000000
    regfeiv_syt_table[3,3] = 12.8300000000
    regfeiv_syt_table[3,4] = 8.1800000000
    regfeiv_syt_table[3,5] = 9.5400000000
    regfeiv_syt_table[3,6] = 6.4000000000
    regfeiv_syt_table[3,7] = 7.8000000000
    regfeiv_syt_table[3,8] = 5.4500000000
    regfeiv_syt_table[3,9] = 6.4600000000
    regfeiv_syt_table[3,10] = 5.4400000000
    regfeiv_syt_table[3,11] = 4.3600000000
    regfeiv_syt_table[3,12] = 3.8100000000
    regfeiv_syt_table[3,13] = 3.6900000000
    regfeiv_syt_table[3,14] = 3.3200000000
    regfeiv_syt_table[3,15] = 3.3200000000
    regfeiv_syt_table[3,16] = 3.0900000000
    regfeiv_syt_table[4,1] = 24.5800000000
    regfeiv_syt_table[4,2] = 16.8700000000
    regfeiv_syt_table[4,3] = 13.9600000000
    regfeiv_syt_table[4,4] = 9.9300000000
    regfeiv_syt_table[4,5] = 10.2600000000
    regfeiv_syt_table[4,6] = 7.5400000000
    regfeiv_syt_table[4,7] = 8.3100000000
    regfeiv_syt_table[4,8] = 6.2800000000
    regfeiv_syt_table[4,9] = 5.4400000000
    regfeiv_syt_table[4,10] = 4.7200000000
    regfeiv_syt_table[4,11] = 3.8700000000
    regfeiv_syt_table[4,12] = 3.3900000000
    regfeiv_syt_table[4,13] = 3.3000000000
    regfeiv_syt_table[4,14] = 2.9900000000
    regfeiv_syt_table[4,15] = 2.9800000000
    regfeiv_syt_table[4,16] = 2.7900000000
    regfeiv_syt_table[5,1] = 26.8700000000
    regfeiv_syt_table[5,2] = 19.4500000000
    regfeiv_syt_table[5,3] = 15.0900000000
    regfeiv_syt_table[5,4] = 11.2200000000
    regfeiv_syt_table[5,5] = 10.9800000000
    regfeiv_syt_table[5,6] = 8.3800000000
    regfeiv_syt_table[5,7] = 8.8400000000
    regfeiv_syt_table[5,8] = 6.8900000000
    regfeiv_syt_table[5,9] = 4.8400000000
    regfeiv_syt_table[5,10] = 4.3200000000
    regfeiv_syt_table[5,11] = 3.5600000000
    regfeiv_syt_table[5,12] = 3.1300000000
    regfeiv_syt_table[5,13] = 3.0500000000
    regfeiv_syt_table[5,14] = 2.7800000000
    regfeiv_syt_table[5,15] = 2.7700000000
    regfeiv_syt_table[5,16] = 2.6000000000
    regfeiv_syt_table[6,1] = 29.1800000000
    regfeiv_syt_table[6,2] = 21.6800000000
    regfeiv_syt_table[6,3] = 16.2300000000
    regfeiv_syt_table[6,4] = 12.3300000000
    regfeiv_syt_table[6,5] = 11.7200000000
    regfeiv_syt_table[6,6] = 9.1000000000
    regfeiv_syt_table[6,7] = 9.3800000000
    regfeiv_syt_table[6,8] = 7.4200000000
    regfeiv_syt_table[6,9] = 4.4500000000
    regfeiv_syt_table[6,10] = 4.0600000000
    regfeiv_syt_table[6,11] = 3.3400000000
    regfeiv_syt_table[6,12] = 2.9500000000
    regfeiv_syt_table[6,13] = 2.8700000000
    regfeiv_syt_table[6,14] = 2.6300000000
    regfeiv_syt_table[6,15] = 2.6100000000
    regfeiv_syt_table[6,16] = 2.4600000000
    regfeiv_syt_table[7,1] = 31.5000000000
    regfeiv_syt_table[7,2] = 23.7200000000
    regfeiv_syt_table[7,3] = 17.3800000000
    regfeiv_syt_table[7,4] = 13.3400000000
    regfeiv_syt_table[7,5] = 12.4800000000
    regfeiv_syt_table[7,6] = 9.7700000000
    regfeiv_syt_table[7,7] = 9.9300000000
    regfeiv_syt_table[7,8] = 7.9100000000
    regfeiv_syt_table[7,9] = 4.1800000000
    regfeiv_syt_table[7,10] = 3.9000000000
    regfeiv_syt_table[7,11] = 3.1800000000
    regfeiv_syt_table[7,12] = 2.8300000000
    regfeiv_syt_table[7,13] = 2.7300000000
    regfeiv_syt_table[7,14] = 2.5200000000
    regfeiv_syt_table[7,15] = 2.4900000000
    regfeiv_syt_table[7,16] = 2.3500000000
    regfeiv_syt_table[8,1] = 33.8400000000
    regfeiv_syt_table[8,2] = 25.6400000000
    regfeiv_syt_table[8,3] = 18.5400000000
    regfeiv_syt_table[8,4] = 14.3100000000
    regfeiv_syt_table[8,5] = 13.2400000000
    regfeiv_syt_table[8,6] = 10.4100000000
    regfeiv_syt_table[8,7] = 10.5000000000
    regfeiv_syt_table[8,8] = 8.3900000000
    regfeiv_syt_table[8,9] = 3.9700000000
    regfeiv_syt_table[8,10] = 3.7800000000
    regfeiv_syt_table[8,11] = 3.0400000000
    regfeiv_syt_table[8,12] = 2.7300000000
    regfeiv_syt_table[8,13] = 2.6300000000
    regfeiv_syt_table[8,14] = 2.4300000000
    regfeiv_syt_table[8,15] = 2.3900000000
    regfeiv_syt_table[8,16] = 2.2700000000
    regfeiv_syt_table[9,1] = 36.1900000000
    regfeiv_syt_table[9,2] = 27.5100000000
    regfeiv_syt_table[9,3] = 19.7100000000
    regfeiv_syt_table[9,4] = 15.2400000000
    regfeiv_syt_table[9,5] = 14.0100000000
    regfeiv_syt_table[9,6] = 11.0300000000
    regfeiv_syt_table[9,7] = 11.0700000000
    regfeiv_syt_table[9,8] = 8.8500000000
    regfeiv_syt_table[9,9] = 3.8100000000
    regfeiv_syt_table[9,10] = 3.7000000000
    regfeiv_syt_table[9,11] = 2.9300000000
    regfeiv_syt_table[9,12] = 2.6600000000
    regfeiv_syt_table[9,13] = 2.5400000000
    regfeiv_syt_table[9,14] = 2.3600000000
    regfeiv_syt_table[9,15] = 2.3200000000
    regfeiv_syt_table[9,16] = 2.2000000000
    regfeiv_syt_table[10,1] = 38.5400000000
    regfeiv_syt_table[10,2] = 29.3200000000
    regfeiv_syt_table[10,3] = 20.8800000000
    regfeiv_syt_table[10,4] = 16.1600000000
    regfeiv_syt_table[10,5] = 14.7800000000
    regfeiv_syt_table[10,6] = 11.6500000000
    regfeiv_syt_table[10,7] = 11.6500000000
    regfeiv_syt_table[10,8] = 9.3100000000
    regfeiv_syt_table[10,9] = 3.6800000000
    regfeiv_syt_table[10,10] = 3.6400000000
    regfeiv_syt_table[10,11] = 2.8400000000
    regfeiv_syt_table[10,12] = 2.6000000000
    regfeiv_syt_table[10,13] = 2.4600000000
    regfeiv_syt_table[10,14] = 2.3000000000
    regfeiv_syt_table[10,15] = 2.2500000000
    regfeiv_syt_table[10,16] = 2.1400000000
    regfeiv_syt_table[11,1] = 40.9000000000
    regfeiv_syt_table[11,2] = 31.1100000000
    regfeiv_syt_table[11,3] = 22.0600000000
    regfeiv_syt_table[11,4] = 17.0600000000
    regfeiv_syt_table[11,5] = 15.5600000000
    regfeiv_syt_table[11,6] = 12.2500000000
    regfeiv_syt_table[11,7] = 12.2300000000
    regfeiv_syt_table[11,8] = 9.7700000000
    regfeiv_syt_table[11,9] = 3.5800000000
    regfeiv_syt_table[11,10] = 3.6000000000
    regfeiv_syt_table[11,11] = 2.7600000000
    regfeiv_syt_table[11,12] = 2.5500000000
    regfeiv_syt_table[11,13] = 2.4000000000
    regfeiv_syt_table[11,14] = 2.2500000000
    regfeiv_syt_table[11,15] = 2.1900000000
    regfeiv_syt_table[11,16] = 2.0900000000
    regfeiv_syt_table[12,1] = 43.2700000000
    regfeiv_syt_table[12,2] = 32.8800000000
    regfeiv_syt_table[12,3] = 23.2400000000
    regfeiv_syt_table[12,4] = 17.9500000000
    regfeiv_syt_table[12,5] = 16.3500000000
    regfeiv_syt_table[12,6] = 12.8600000000
    regfeiv_syt_table[12,7] = 12.8200000000
    regfeiv_syt_table[12,8] = 10.2200000000
    regfeiv_syt_table[12,9] = 3.5000000000
    regfeiv_syt_table[12,10] = 3.5800000000
    regfeiv_syt_table[12,11] = 2.6900000000
    regfeiv_syt_table[12,12] = 2.5200000000
    regfeiv_syt_table[12,13] = 2.3400000000
    regfeiv_syt_table[12,14] = 2.2100000000
    regfeiv_syt_table[12,15] = 2.1400000000
    regfeiv_syt_table[12,16] = 2.0500000000
    regfeiv_syt_table[13,1] = 45.6400000000
    regfeiv_syt_table[13,2] = 34.6200000000
    regfeiv_syt_table[13,3] = 24.4200000000
    regfeiv_syt_table[13,4] = 18.8400000000
    regfeiv_syt_table[13,5] = 17.1400000000
    regfeiv_syt_table[13,6] = 13.4500000000
    regfeiv_syt_table[13,7] = 13.4100000000
    regfeiv_syt_table[13,8] = 10.6800000000
    regfeiv_syt_table[13,9] = 3.4200000000
    regfeiv_syt_table[13,10] = 3.5600000000
    regfeiv_syt_table[13,11] = 2.6300000000
    regfeiv_syt_table[13,12] = 2.4800000000
    regfeiv_syt_table[13,13] = 2.2900000000
    regfeiv_syt_table[13,14] = 2.1700000000
    regfeiv_syt_table[13,15] = 2.1000000000
    regfeiv_syt_table[13,16] = 2.0200000000
    regfeiv_syt_table[14,1] = 48.0100000000
    regfeiv_syt_table[14,2] = 36.3600000000
    regfeiv_syt_table[14,3] = 25.6100000000
    regfeiv_syt_table[14,4] = 19.7200000000
    regfeiv_syt_table[14,5] = 17.9300000000
    regfeiv_syt_table[14,6] = 14.0500000000
    regfeiv_syt_table[14,7] = 14.0000000000
    regfeiv_syt_table[14,8] = 11.1300000000
    regfeiv_syt_table[14,9] = 3.3600000000
    regfeiv_syt_table[14,10] = 3.5500000000
    regfeiv_syt_table[14,11] = 2.5700000000
    regfeiv_syt_table[14,12] = 2.4600000000
    regfeiv_syt_table[14,13] = 2.2500000000
    regfeiv_syt_table[14,14] = 2.1400000000
    regfeiv_syt_table[14,15] = 2.0600000000
    regfeiv_syt_table[14,16] = 1.9900000000
    regfeiv_syt_table[15,1] = 50.3900000000
    regfeiv_syt_table[15,2] = 38.0800000000
    regfeiv_syt_table[15,3] = 26.8000000000
    regfeiv_syt_table[15,4] = 20.6000000000
    regfeiv_syt_table[15,5] = 18.7200000000
    regfeiv_syt_table[15,6] = 14.6500000000
    regfeiv_syt_table[15,7] = 14.6000000000
    regfeiv_syt_table[15,8] = 11.5800000000
    regfeiv_syt_table[15,9] = 3.3100000000
    regfeiv_syt_table[15,10] = 3.5400000000
    regfeiv_syt_table[15,11] = 2.5200000000
    regfeiv_syt_table[15,12] = 2.4400000000
    regfeiv_syt_table[15,13] = 2.2100000000
    regfeiv_syt_table[15,14] = 2.1100000000
    regfeiv_syt_table[15,15] = 2.0300000000
    regfeiv_syt_table[15,16] = 1.9600000000
    regfeiv_syt_table[16,1] = 52.7700000000
    regfeiv_syt_table[16,2] = 39.8000000000
    regfeiv_syt_table[16,3] = 27.9900000000
    regfeiv_syt_table[16,4] = 21.4800000000
    regfeiv_syt_table[16,5] = 19.5100000000
    regfeiv_syt_table[16,6] = 15.2400000000
    regfeiv_syt_table[16,7] = 15.1900000000
    regfeiv_syt_table[16,8] = 12.0300000000
    regfeiv_syt_table[16,9] = 3.2700000000
    regfeiv_syt_table[16,10] = 3.5500000000
    regfeiv_syt_table[16,11] = 2.4800000000
    regfeiv_syt_table[16,12] = 2.4200000000
    regfeiv_syt_table[16,13] = 2.1800000000
    regfeiv_syt_table[16,14] = 2.0900000000
    regfeiv_syt_table[16,15] = 2.0000000000
    regfeiv_syt_table[16,16] = 1.9300000000
    regfeiv_syt_table[17,1] = 55.1500000000
    regfeiv_syt_table[17,2] = 41.5100000000
    regfeiv_syt_table[17,3] = 29.1900000000
    regfeiv_syt_table[17,4] = 22.3500000000
    regfeiv_syt_table[17,5] = 20.3100000000
    regfeiv_syt_table[17,6] = 15.8300000000
    regfeiv_syt_table[17,7] = 15.7900000000
    regfeiv_syt_table[17,8] = 12.4900000000
    regfeiv_syt_table[17,9] = 3.2400000000
    regfeiv_syt_table[17,10] = 3.5500000000
    regfeiv_syt_table[17,11] = 2.4400000000
    regfeiv_syt_table[17,12] = 2.4100000000
    regfeiv_syt_table[17,13] = 2.1400000000
    regfeiv_syt_table[17,14] = 2.0700000000
    regfeiv_syt_table[17,15] = 1.9700000000
    regfeiv_syt_table[17,16] = 1.9100000000
    regfeiv_syt_table[18,1] = 57.5300000000
    regfeiv_syt_table[18,2] = 43.2200000000
    regfeiv_syt_table[18,3] = 30.3800000000
    regfeiv_syt_table[18,4] = 23.2200000000
    regfeiv_syt_table[18,5] = 21.1000000000
    regfeiv_syt_table[18,6] = 16.4200000000
    regfeiv_syt_table[18,7] = 16.3900000000
    regfeiv_syt_table[18,8] = 12.9400000000
    regfeiv_syt_table[18,9] = 3.2000000000
    regfeiv_syt_table[18,10] = 3.5600000000
    regfeiv_syt_table[18,11] = 2.4100000000
    regfeiv_syt_table[18,12] = 2.4000000000
    regfeiv_syt_table[18,13] = 2.1100000000
    regfeiv_syt_table[18,14] = 2.0500000000
    regfeiv_syt_table[18,15] = 1.9400000000
    regfeiv_syt_table[18,16] = 1.8900000000
    regfeiv_syt_table[19,1] = 59.9200000000
    regfeiv_syt_table[19,2] = 44.9200000000
    regfeiv_syt_table[19,3] = 31.5800000000
    regfeiv_syt_table[19,4] = 24.0900000000
    regfeiv_syt_table[19,5] = 21.9000000000
    regfeiv_syt_table[19,6] = 17.0200000000
    regfeiv_syt_table[19,7] = 16.9900000000
    regfeiv_syt_table[19,8] = 13.3900000000
    regfeiv_syt_table[19,9] = 3.1800000000
    regfeiv_syt_table[19,10] = 3.5700000000
    regfeiv_syt_table[19,11] = 2.3700000000
    regfeiv_syt_table[19,12] = 2.3900000000
    regfeiv_syt_table[19,13] = 2.0900000000
    regfeiv_syt_table[19,14] = 2.0300000000
    regfeiv_syt_table[19,15] = 1.9200000000
    regfeiv_syt_table[19,16] = 1.8700000000
    regfeiv_syt_table[20,1] = 62.3000000000
    regfeiv_syt_table[20,2] = 46.6200000000
    regfeiv_syt_table[20,3] = 32.7700000000
    regfeiv_syt_table[20,4] = 24.9600000000
    regfeiv_syt_table[20,5] = 22.7000000000
    regfeiv_syt_table[20,6] = 17.6100000000
    regfeiv_syt_table[20,7] = 17.6000000000
    regfeiv_syt_table[20,8] = 13.8400000000
    regfeiv_syt_table[20,9] = 3.2100000000
    regfeiv_syt_table[20,10] = 3.5800000000
    regfeiv_syt_table[20,11] = 2.3400000000
    regfeiv_syt_table[20,12] = 2.3800000000
    regfeiv_syt_table[20,13] = 2.0600000000
    regfeiv_syt_table[20,14] = 2.0200000000
    regfeiv_syt_table[20,15] = 1.9000000000
    regfeiv_syt_table[20,16] = 1.8600000000
    regfeiv_syt_table[21,1] = 64.6900000000
    regfeiv_syt_table[21,2] = 48.3100000000
    regfeiv_syt_table[21,3] = 33.9700000000
    regfeiv_syt_table[21,4] = 25.8200000000
    regfeiv_syt_table[21,5] = 23.5000000000
    regfeiv_syt_table[21,6] = 18.2000000000
    regfeiv_syt_table[21,7] = 18.2000000000
    regfeiv_syt_table[21,8] = 14.2900000000
    regfeiv_syt_table[21,9] = 3.3900000000
    regfeiv_syt_table[21,10] = 3.5900000000
    regfeiv_syt_table[21,11] = 2.3200000000
    regfeiv_syt_table[21,12] = 2.3800000000
    regfeiv_syt_table[21,13] = 2.0400000000
    regfeiv_syt_table[21,14] = 2.0100000000
    regfeiv_syt_table[21,15] = 1.8800000000
    regfeiv_syt_table[21,16] = 1.8400000000
    regfeiv_syt_table[22,1] = 67.0700000000
    regfeiv_syt_table[22,2] = 50.0100000000
    regfeiv_syt_table[22,3] = 35.1700000000
    regfeiv_syt_table[22,4] = 26.6900000000
    regfeiv_syt_table[22,5] = 24.3000000000
    regfeiv_syt_table[22,6] = 18.7900000000
    regfeiv_syt_table[22,7] = 18.8000000000
    regfeiv_syt_table[22,8] = 14.7400000000
    regfeiv_syt_table[22,9] = 3.5700000000
    regfeiv_syt_table[22,10] = 3.6000000000
    regfeiv_syt_table[22,11] = 2.2900000000
    regfeiv_syt_table[22,12] = 2.3700000000
    regfeiv_syt_table[22,13] = 2.0200000000
    regfeiv_syt_table[22,14] = 1.9900000000
    regfeiv_syt_table[22,15] = 1.8600000000
    regfeiv_syt_table[22,16] = 1.8300000000
    regfeiv_syt_table[23,1] = 69.4600000000
    regfeiv_syt_table[23,2] = 51.7000000000
    regfeiv_syt_table[23,3] = 36.3700000000
    regfeiv_syt_table[23,4] = 27.5600000000
    regfeiv_syt_table[23,5] = 25.1000000000
    regfeiv_syt_table[23,6] = 19.3800000000
    regfeiv_syt_table[23,7] = 19.4100000000
    regfeiv_syt_table[23,8] = 15.1900000000
    regfeiv_syt_table[23,9] = 3.6800000000
    regfeiv_syt_table[23,10] = 3.6200000000
    regfeiv_syt_table[23,11] = 2.2700000000
    regfeiv_syt_table[23,12] = 2.3700000000
    regfeiv_syt_table[23,13] = 2.0000000000
    regfeiv_syt_table[23,14] = 1.9800000000
    regfeiv_syt_table[23,15] = 1.8400000000
    regfeiv_syt_table[23,16] = 1.8100000000
    regfeiv_syt_table[24,1] = 71.8500000000
    regfeiv_syt_table[24,2] = 53.3900000000
    regfeiv_syt_table[24,3] = 37.5700000000
    regfeiv_syt_table[24,4] = 28.4200000000
    regfeiv_syt_table[24,5] = 25.9000000000
    regfeiv_syt_table[24,6] = 19.9700000000
    regfeiv_syt_table[24,7] = 20.0100000000
    regfeiv_syt_table[24,8] = 15.6400000000
    regfeiv_syt_table[24,9] = 3.7500000000
    regfeiv_syt_table[24,10] = 3.6400000000
    regfeiv_syt_table[24,11] = 2.2500000000
    regfeiv_syt_table[24,12] = 2.3700000000
    regfeiv_syt_table[24,13] = 1.9800000000
    regfeiv_syt_table[24,14] = 1.9800000000
    regfeiv_syt_table[24,15] = 1.8300000000
    regfeiv_syt_table[24,16] = 1.8000000000
    regfeiv_syt_table[25,1] = 74.2400000000
    regfeiv_syt_table[25,2] = 55.0700000000
    regfeiv_syt_table[25,3] = 38.7700000000
    regfeiv_syt_table[25,4] = 29.2900000000
    regfeiv_syt_table[25,5] = 26.7100000000
    regfeiv_syt_table[25,6] = 20.5600000000
    regfeiv_syt_table[25,7] = 20.6100000000
    regfeiv_syt_table[25,8] = 16.1000000000
    regfeiv_syt_table[25,9] = 3.7900000000
    regfeiv_syt_table[25,10] = 3.6500000000
    regfeiv_syt_table[25,11] = 2.2400000000
    regfeiv_syt_table[25,12] = 2.3700000000
    regfeiv_syt_table[25,13] = 1.9600000000
    regfeiv_syt_table[25,14] = 1.9700000000
    regfeiv_syt_table[25,15] = 1.8100000000
    regfeiv_syt_table[25,16] = 1.7900000000
    regfeiv_syt_table[26,1] = 76.6200000000
    regfeiv_syt_table[26,2] = 56.7600000000
    regfeiv_syt_table[26,3] = 39.9700000000
    regfeiv_syt_table[26,4] = 30.1500000000
    regfeiv_syt_table[26,5] = 27.5100000000
    regfeiv_syt_table[26,6] = 21.1500000000
    regfeiv_syt_table[26,7] = 21.2200000000
    regfeiv_syt_table[26,8] = 16.5500000000
    regfeiv_syt_table[26,9] = 3.8200000000
    regfeiv_syt_table[26,10] = 3.6700000000
    regfeiv_syt_table[26,11] = 2.2200000000
    regfeiv_syt_table[26,12] = 2.3800000000
    regfeiv_syt_table[26,13] = 1.9500000000
    regfeiv_syt_table[26,14] = 1.9600000000
    regfeiv_syt_table[26,15] = 1.8000000000
    regfeiv_syt_table[26,16] = 1.7800000000
    regfeiv_syt_table[27,1] = 79.0100000000
    regfeiv_syt_table[27,2] = 58.4500000000
    regfeiv_syt_table[27,3] = 41.1700000000
    regfeiv_syt_table[27,4] = 31.0200000000
    regfeiv_syt_table[27,5] = 28.3100000000
    regfeiv_syt_table[27,6] = 21.7400000000
    regfeiv_syt_table[27,7] = 21.8300000000
    regfeiv_syt_table[27,8] = 17.0000000000
    regfeiv_syt_table[27,9] = 3.8500000000
    regfeiv_syt_table[27,10] = 3.7400000000
    regfeiv_syt_table[27,11] = 2.2100000000
    regfeiv_syt_table[27,12] = 2.3800000000
    regfeiv_syt_table[27,13] = 1.9300000000
    regfeiv_syt_table[27,14] = 1.9600000000
    regfeiv_syt_table[27,15] = 1.7800000000
    regfeiv_syt_table[27,16] = 1.7700000000
    regfeiv_syt_table[28,1] = 81.4000000000
    regfeiv_syt_table[28,2] = 60.1300000000
    regfeiv_syt_table[28,3] = 42.3700000000
    regfeiv_syt_table[28,4] = 31.8800000000
    regfeiv_syt_table[28,5] = 29.1200000000
    regfeiv_syt_table[28,6] = 22.3300000000
    regfeiv_syt_table[28,7] = 22.4300000000
    regfeiv_syt_table[28,8] = 17.4500000000
    regfeiv_syt_table[28,9] = 3.8600000000
    regfeiv_syt_table[28,10] = 3.8700000000
    regfeiv_syt_table[28,11] = 2.2000000000
    regfeiv_syt_table[28,12] = 2.3800000000
    regfeiv_syt_table[28,13] = 1.9200000000
    regfeiv_syt_table[28,14] = 1.9500000000
    regfeiv_syt_table[28,15] = 1.7700000000
    regfeiv_syt_table[28,16] = 1.7700000000
    regfeiv_syt_table[29,1] = 83.7900000000
    regfeiv_syt_table[29,2] = 61.8200000000
    regfeiv_syt_table[29,3] = 43.5700000000
    regfeiv_syt_table[29,4] = 32.7400000000
    regfeiv_syt_table[29,5] = 29.9200000000
    regfeiv_syt_table[29,6] = 22.9200000000
    regfeiv_syt_table[29,7] = 23.0400000000
    regfeiv_syt_table[29,8] = 17.9000000000
    regfeiv_syt_table[29,9] = 3.8700000000
    regfeiv_syt_table[29,10] = 4.0200000000
    regfeiv_syt_table[29,11] = 2.1900000000
    regfeiv_syt_table[29,12] = 2.3900000000
    regfeiv_syt_table[29,13] = 1.9000000000
    regfeiv_syt_table[29,14] = 1.9500000000
    regfeiv_syt_table[29,15] = 1.7600000000
    regfeiv_syt_table[29,16] = 1.7600000000
    regfeiv_syt_table[30,1] = 86.1700000000
    regfeiv_syt_table[30,2] = 63.5100000000
    regfeiv_syt_table[30,3] = 44.7800000000
    regfeiv_syt_table[30,4] = 33.6100000000
    regfeiv_syt_table[30,5] = 30.7200000000
    regfeiv_syt_table[30,6] = 23.5100000000
    regfeiv_syt_table[30,7] = 23.6500000000
    regfeiv_syt_table[30,8] = 18.3500000000
    regfeiv_syt_table[30,9] = 3.8800000000
    regfeiv_syt_table[30,10] = 4.1200000000
    regfeiv_syt_table[30,11] = 2.1800000000
    regfeiv_syt_table[30,12] = 2.3900000000
    regfeiv_syt_table[30,13] = 1.8900000000
    regfeiv_syt_table[30,14] = 1.9500000000
    regfeiv_syt_table[30,15] = 1.7500000000
    regfeiv_syt_table[30,16] = 1.7500000000
    regfeiv_syt_table[31,1] = 88.5600000000
    regfeiv_syt_table[31,2] = 65.1900000000
    regfeiv_syt_table[31,3] = 45.9800000000
    regfeiv_syt_table[31,4] = 34.4700000000
    regfeiv_syt_table[31,5] = 31.5300000000
    regfeiv_syt_table[31,6] = 24.1000000000
    regfeiv_syt_table[31,7] = 24.2500000000
    regfeiv_syt_table[31,8] = 18.8100000000
    regfeiv_syt_table[31,9] = 3.8900000000
    regfeiv_syt_table[31,10] = 4.1900000000
    regfeiv_syt_table[31,11] = 2.1900000000
    regfeiv_syt_table[31,12] = 2.4000000000
    regfeiv_syt_table[31,13] = 1.8800000000
    regfeiv_syt_table[31,14] = 1.9400000000
    regfeiv_syt_table[31,15] = 1.7400000000
    regfeiv_syt_table[31,16] = 1.7500000000
    regfeiv_syt_table[32,1] = 90.9500000000
    regfeiv_syt_table[32,2] = 66.8800000000
    regfeiv_syt_table[32,3] = 47.1800000000
    regfeiv_syt_table[32,4] = 35.3300000000
    regfeiv_syt_table[32,5] = 32.3300000000
    regfeiv_syt_table[32,6] = 24.6900000000
    regfeiv_syt_table[32,7] = 24.8600000000
    regfeiv_syt_table[32,8] = 19.2600000000
    regfeiv_syt_table[32,9] = 3.8900000000
    regfeiv_syt_table[32,10] = 4.2400000000
    regfeiv_syt_table[32,11] = 2.2200000000
    regfeiv_syt_table[32,12] = 2.4100000000
    regfeiv_syt_table[32,13] = 1.8700000000
    regfeiv_syt_table[32,14] = 1.9400000000
    regfeiv_syt_table[32,15] = 1.7300000000
    regfeiv_syt_table[32,16] = 1.7400000000
    regfeiv_syt_table[33,1] = 93.3300000000
    regfeiv_syt_table[33,2] = 68.5600000000
    regfeiv_syt_table[33,3] = 48.3800000000
    regfeiv_syt_table[33,4] = 36.1900000000
    regfeiv_syt_table[33,5] = 33.1400000000
    regfeiv_syt_table[33,6] = 25.2800000000
    regfeiv_syt_table[33,7] = 25.4700000000
    regfeiv_syt_table[33,8] = 19.7100000000
    regfeiv_syt_table[33,9] = 3.9000000000
    regfeiv_syt_table[33,10] = 4.2700000000
    regfeiv_syt_table[33,11] = 2.3300000000
    regfeiv_syt_table[33,12] = 2.4200000000
    regfeiv_syt_table[33,13] = 1.8600000000
    regfeiv_syt_table[33,14] = 1.9400000000
    regfeiv_syt_table[33,15] = 1.7200000000
    regfeiv_syt_table[33,16] = 1.7300000000
    regfeiv_syt_table[34,1] = 95.7200000000
    regfeiv_syt_table[34,2] = 70.2500000000
    regfeiv_syt_table[34,3] = 49.5900000000
    regfeiv_syt_table[34,4] = 37.0600000000
    regfeiv_syt_table[34,5] = 33.9400000000
    regfeiv_syt_table[34,6] = 25.8700000000
    regfeiv_syt_table[34,7] = 26.0800000000
    regfeiv_syt_table[34,8] = 20.1600000000
    regfeiv_syt_table[34,9] = 3.9000000000
    regfeiv_syt_table[34,10] = 4.3100000000
    regfeiv_syt_table[34,11] = 2.4000000000
    regfeiv_syt_table[34,12] = 2.4200000000
    regfeiv_syt_table[34,13] = 1.8500000000
    regfeiv_syt_table[34,14] = 1.9400000000
    regfeiv_syt_table[34,15] = 1.7100000000
    regfeiv_syt_table[34,16] = 1.7300000000
    regfeiv_syt_table[35,1] = 98.1100000000
    regfeiv_syt_table[35,2] = 71.9400000000
    regfeiv_syt_table[35,3] = 50.7900000000
    regfeiv_syt_table[35,4] = 37.9200000000
    regfeiv_syt_table[35,5] = 34.7500000000
    regfeiv_syt_table[35,6] = 26.4600000000
    regfeiv_syt_table[35,7] = 26.6800000000
    regfeiv_syt_table[35,8] = 20.6100000000
    regfeiv_syt_table[35,9] = 3.9000000000
    regfeiv_syt_table[35,10] = 4.3300000000
    regfeiv_syt_table[35,11] = 2.4500000000
    regfeiv_syt_table[35,12] = 2.4300000000
    regfeiv_syt_table[35,13] = 1.8400000000
    regfeiv_syt_table[35,14] = 1.9400000000
    regfeiv_syt_table[35,15] = 1.7000000000
    regfeiv_syt_table[35,16] = 1.7300000000
    regfeiv_syt_table[36,1] = 100.5000000000
    regfeiv_syt_table[36,2] = 73.6200000000
    regfeiv_syt_table[36,3] = 51.9900000000
    regfeiv_syt_table[36,4] = 38.7800000000
    regfeiv_syt_table[36,5] = 35.5500000000
    regfeiv_syt_table[36,6] = 27.0500000000
    regfeiv_syt_table[36,7] = 27.2900000000
    regfeiv_syt_table[36,8] = 21.0600000000
    regfeiv_syt_table[36,9] = 3.9000000000
    regfeiv_syt_table[36,10] = 4.3600000000
    regfeiv_syt_table[36,11] = 2.4800000000
    regfeiv_syt_table[36,12] = 2.4400000000
    regfeiv_syt_table[36,13] = 1.8300000000
    regfeiv_syt_table[36,14] = 1.9400000000
    regfeiv_syt_table[36,15] = 1.6900000000
    regfeiv_syt_table[36,16] = 1.7200000000
    regfeiv_syt_table[37,1] = 102.8800000000
    regfeiv_syt_table[37,2] = 75.3100000000
    regfeiv_syt_table[37,3] = 53.1900000000
    regfeiv_syt_table[37,4] = 39.6400000000
    regfeiv_syt_table[37,5] = 36.3600000000
    regfeiv_syt_table[37,6] = 27.6400000000
    regfeiv_syt_table[37,7] = 27.9000000000
    regfeiv_syt_table[37,8] = 21.5200000000
    regfeiv_syt_table[37,9] = 3.9000000000
    regfeiv_syt_table[37,10] = 4.3800000000
    regfeiv_syt_table[37,11] = 2.5000000000
    regfeiv_syt_table[37,12] = 2.4500000000
    regfeiv_syt_table[37,13] = 1.8200000000
    regfeiv_syt_table[37,14] = 1.9400000000
    regfeiv_syt_table[37,15] = 1.6800000000
    regfeiv_syt_table[37,16] = 1.7200000000
    regfeiv_syt_table[38,1] = 105.2700000000
    regfeiv_syt_table[38,2] = 76.9900000000
    regfeiv_syt_table[38,3] = 54.4000000000
    regfeiv_syt_table[38,4] = 40.5000000000
    regfeiv_syt_table[38,5] = 37.1700000000
    regfeiv_syt_table[38,6] = 28.2300000000
    regfeiv_syt_table[38,7] = 28.5100000000
    regfeiv_syt_table[38,8] = 21.9700000000
    regfeiv_syt_table[38,9] = 3.9000000000
    regfeiv_syt_table[38,10] = 4.3900000000
    regfeiv_syt_table[38,11] = 2.5200000000
    regfeiv_syt_table[38,12] = 2.5400000000
    regfeiv_syt_table[38,13] = 1.8100000000
    regfeiv_syt_table[38,14] = 1.9500000000
    regfeiv_syt_table[38,15] = 1.6700000000
    regfeiv_syt_table[38,16] = 1.7100000000
    regfeiv_syt_table[39,1] = 107.6600000000
    regfeiv_syt_table[39,2] = 78.6800000000
    regfeiv_syt_table[39,3] = 55.6000000000
    regfeiv_syt_table[39,4] = 41.3700000000
    regfeiv_syt_table[39,5] = 37.9700000000
    regfeiv_syt_table[39,6] = 28.8200000000
    regfeiv_syt_table[39,7] = 29.1200000000
    regfeiv_syt_table[39,8] = 22.4200000000
    regfeiv_syt_table[39,9] = 3.9000000000
    regfeiv_syt_table[39,10] = 4.4100000000
    regfeiv_syt_table[39,11] = 2.5300000000
    regfeiv_syt_table[39,12] = 2.5500000000
    regfeiv_syt_table[39,13] = 1.8100000000
    regfeiv_syt_table[39,14] = 1.9500000000
    regfeiv_syt_table[39,15] = 1.6700000000
    regfeiv_syt_table[39,16] = 1.7100000000
    regfeiv_syt_table[40,1] = 110.0400000000
    regfeiv_syt_table[40,2] = 80.3700000000
    regfeiv_syt_table[40,3] = 56.8000000000
    regfeiv_syt_table[40,4] = 42.2300000000
    regfeiv_syt_table[40,5] = 38.7800000000
    regfeiv_syt_table[40,6] = 29.4100000000
    regfeiv_syt_table[40,7] = 29.7300000000
    regfeiv_syt_table[40,8] = 22.8700000000
    regfeiv_syt_table[40,9] = 3.9000000000
    regfeiv_syt_table[40,10] = 4.4300000000
    regfeiv_syt_table[40,11] = 2.5400000000
    regfeiv_syt_table[40,12] = 2.6600000000
    regfeiv_syt_table[40,13] = 1.8000000000
    regfeiv_syt_table[40,14] = 1.9500000000
    regfeiv_syt_table[40,15] = 1.6600000000
    regfeiv_syt_table[40,16] = 1.7100000000
    regfeiv_syt_table[41,1] = 112.4300000000
    regfeiv_syt_table[41,2] = 82.0500000000
    regfeiv_syt_table[41,3] = 58.0100000000
    regfeiv_syt_table[41,4] = 43.0900000000
    regfeiv_syt_table[41,5] = 39.5800000000
    regfeiv_syt_table[41,6] = 30.0000000000
    regfeiv_syt_table[41,7] = 30.3300000000
    regfeiv_syt_table[41,8] = 23.3200000000
    regfeiv_syt_table[41,9] = 3.9000000000
    regfeiv_syt_table[41,10] = 4.4400000000
    regfeiv_syt_table[41,11] = 2.5500000000
    regfeiv_syt_table[41,12] = 2.7300000000
    regfeiv_syt_table[41,13] = 1.7900000000
    regfeiv_syt_table[41,14] = 1.9500000000
    regfeiv_syt_table[41,15] = 1.6500000000
    regfeiv_syt_table[41,16] = 1.7100000000
    regfeiv_syt_table[42,1] = 114.8200000000
    regfeiv_syt_table[42,2] = 83.7400000000
    regfeiv_syt_table[42,3] = 59.2100000000
    regfeiv_syt_table[42,4] = 43.9500000000
    regfeiv_syt_table[42,5] = 40.3900000000
    regfeiv_syt_table[42,6] = 30.5900000000
    regfeiv_syt_table[42,7] = 30.9400000000
    regfeiv_syt_table[42,8] = 23.7800000000
    regfeiv_syt_table[42,9] = 3.9000000000
    regfeiv_syt_table[42,10] = 4.4500000000
    regfeiv_syt_table[42,11] = 2.5600000000
    regfeiv_syt_table[42,12] = 2.7800000000
    regfeiv_syt_table[42,13] = 1.7900000000
    regfeiv_syt_table[42,14] = 1.9600000000
    regfeiv_syt_table[42,15] = 1.6500000000
    regfeiv_syt_table[42,16] = 1.7100000000
    regfeiv_syt_table[43,1] = 117.2100000000
    regfeiv_syt_table[43,2] = 85.4200000000
    regfeiv_syt_table[43,3] = 60.4100000000
    regfeiv_syt_table[43,4] = 44.8100000000
    regfeiv_syt_table[43,5] = 41.2000000000
    regfeiv_syt_table[43,6] = 31.1800000000
    regfeiv_syt_table[43,7] = 31.5500000000
    regfeiv_syt_table[43,8] = 24.2300000000
    regfeiv_syt_table[43,9] = 3.9000000000
    regfeiv_syt_table[43,10] = 4.4700000000
    regfeiv_syt_table[43,11] = 2.5700000000
    regfeiv_syt_table[43,12] = 2.8200000000
    regfeiv_syt_table[43,13] = 1.7800000000
    regfeiv_syt_table[43,14] = 1.9600000000
    regfeiv_syt_table[43,15] = 1.6400000000
    regfeiv_syt_table[43,16] = 1.7000000000
    regfeiv_syt_table[44,1] = 119.5900000000
    regfeiv_syt_table[44,2] = 87.1100000000
    regfeiv_syt_table[44,3] = 61.6100000000
    regfeiv_syt_table[44,4] = 45.6800000000
    regfeiv_syt_table[44,5] = 42.0000000000
    regfeiv_syt_table[44,6] = 31.7700000000
    regfeiv_syt_table[44,7] = 32.1600000000
    regfeiv_syt_table[44,8] = 24.6800000000
    regfeiv_syt_table[44,9] = 3.9000000000
    regfeiv_syt_table[44,10] = 4.4800000000
    regfeiv_syt_table[44,11] = 2.5700000000
    regfeiv_syt_table[44,12] = 2.8500000000
    regfeiv_syt_table[44,13] = 1.7800000000
    regfeiv_syt_table[44,14] = 1.9700000000
    regfeiv_syt_table[44,15] = 1.6300000000
    regfeiv_syt_table[44,16] = 1.7000000000
    regfeiv_syt_table[45,1] = 121.9800000000
    regfeiv_syt_table[45,2] = 88.8000000000
    regfeiv_syt_table[45,3] = 62.8200000000
    regfeiv_syt_table[45,4] = 46.5400000000
    regfeiv_syt_table[45,5] = 42.8100000000
    regfeiv_syt_table[45,6] = 32.3600000000
    regfeiv_syt_table[45,7] = 32.7700000000
    regfeiv_syt_table[45,8] = 25.1300000000
    regfeiv_syt_table[45,9] = 3.9000000000
    regfeiv_syt_table[45,10] = 4.4900000000
    regfeiv_syt_table[45,11] = 2.5800000000
    regfeiv_syt_table[45,12] = 2.8700000000
    regfeiv_syt_table[45,13] = 1.8000000000
    regfeiv_syt_table[45,14] = 1.9700000000
    regfeiv_syt_table[45,15] = 1.6300000000
    regfeiv_syt_table[45,16] = 1.7000000000
    regfeiv_syt_table[46,1] = 124.3700000000
    regfeiv_syt_table[46,2] = 90.4800000000
    regfeiv_syt_table[46,3] = 64.0200000000
    regfeiv_syt_table[46,4] = 47.4000000000
    regfeiv_syt_table[46,5] = 43.6200000000
    regfeiv_syt_table[46,6] = 32.9500000000
    regfeiv_syt_table[46,7] = 33.3800000000
    regfeiv_syt_table[46,8] = 25.5800000000
    regfeiv_syt_table[46,9] = 3.9000000000
    regfeiv_syt_table[46,10] = 4.5000000000
    regfeiv_syt_table[46,11] = 2.5800000000
    regfeiv_syt_table[46,12] = 2.8900000000
    regfeiv_syt_table[46,13] = 1.8700000000
    regfeiv_syt_table[46,14] = 1.9800000000
    regfeiv_syt_table[46,15] = 1.6200000000
    regfeiv_syt_table[46,16] = 1.7000000000
    regfeiv_syt_table[47,1] = 126.7500000000
    regfeiv_syt_table[47,2] = 92.1700000000
    regfeiv_syt_table[47,3] = 65.2200000000
    regfeiv_syt_table[47,4] = 48.2600000000
    regfeiv_syt_table[47,5] = 44.4200000000
    regfeiv_syt_table[47,6] = 33.5400000000
    regfeiv_syt_table[47,7] = 33.9900000000
    regfeiv_syt_table[47,8] = 26.0400000000
    regfeiv_syt_table[47,9] = 3.9000000000
    regfeiv_syt_table[47,10] = 4.5100000000
    regfeiv_syt_table[47,11] = 2.5800000000
    regfeiv_syt_table[47,12] = 2.9100000000
    regfeiv_syt_table[47,13] = 1.9200000000
    regfeiv_syt_table[47,14] = 1.9800000000
    regfeiv_syt_table[47,15] = 1.6200000000
    regfeiv_syt_table[47,16] = 1.7000000000
    regfeiv_syt_table[48,1] = 129.1400000000
    regfeiv_syt_table[48,2] = 93.8500000000
    regfeiv_syt_table[48,3] = 66.4200000000
    regfeiv_syt_table[48,4] = 49.1200000000
    regfeiv_syt_table[48,5] = 45.2300000000
    regfeiv_syt_table[48,6] = 34.1300000000
    regfeiv_syt_table[48,7] = 34.6000000000
    regfeiv_syt_table[48,8] = 26.4900000000
    regfeiv_syt_table[48,9] = 3.9000000000
    regfeiv_syt_table[48,10] = 4.5200000000
    regfeiv_syt_table[48,11] = 2.5900000000
    regfeiv_syt_table[48,12] = 2.9200000000
    regfeiv_syt_table[48,13] = 1.9500000000
    regfeiv_syt_table[48,14] = 1.9900000000
    regfeiv_syt_table[48,15] = 1.6100000000
    regfeiv_syt_table[48,16] = 1.7000000000
    regfeiv_syt_table[49,1] = 131.5300000000
    regfeiv_syt_table[49,2] = 95.5400000000
    regfeiv_syt_table[49,3] = 67.6300000000
    regfeiv_syt_table[49,4] = 49.9900000000
    regfeiv_syt_table[49,5] = 46.0300000000
    regfeiv_syt_table[49,6] = 34.7200000000
    regfeiv_syt_table[49,7] = 35.2100000000
    regfeiv_syt_table[49,8] = 26.9400000000
    regfeiv_syt_table[49,9] = 3.9000000000
    regfeiv_syt_table[49,10] = 4.5300000000
    regfeiv_syt_table[49,11] = 2.5900000000
    regfeiv_syt_table[49,12] = 2.9300000000
    regfeiv_syt_table[49,13] = 1.9700000000
    regfeiv_syt_table[49,14] = 2.0000000000
    regfeiv_syt_table[49,15] = 1.6100000000
    regfeiv_syt_table[49,16] = 1.7000000000
    regfeiv_syt_table[50,1] = 133.9200000000
    regfeiv_syt_table[50,2] = 97.2300000000
    regfeiv_syt_table[50,3] = 68.8300000000
    regfeiv_syt_table[50,4] = 50.8500000000
    regfeiv_syt_table[50,5] = 46.8400000000
    regfeiv_syt_table[50,6] = 35.3100000000
    regfeiv_syt_table[50,7] = 35.8200000000
    regfeiv_syt_table[50,8] = 27.3900000000
    regfeiv_syt_table[50,9] = 3.9000000000
    regfeiv_syt_table[50,10] = 4.5400000000
    regfeiv_syt_table[50,11] = 2.5900000000
    regfeiv_syt_table[50,12] = 2.9400000000
    regfeiv_syt_table[50,13] = 1.9900000000
    regfeiv_syt_table[50,14] = 2.0000000000
    regfeiv_syt_table[50,15] = 1.6100000000
    regfeiv_syt_table[50,16] = 1.7000000000
    regfeiv_syt_table[51,1] = 136.3000000000
    regfeiv_syt_table[51,2] = 98.9100000000
    regfeiv_syt_table[51,3] = 70.0300000000
    regfeiv_syt_table[51,4] = 51.7100000000
    regfeiv_syt_table[51,5] = 47.6500000000
    regfeiv_syt_table[51,6] = 35.9000000000
    regfeiv_syt_table[51,7] = 36.4300000000
    regfeiv_syt_table[51,8] = 27.8500000000
    regfeiv_syt_table[51,9] = 3.9000000000
    regfeiv_syt_table[51,10] = 4.5500000000
    regfeiv_syt_table[51,11] = 2.5900000000
    regfeiv_syt_table[51,12] = 2.9500000000
    regfeiv_syt_table[51,13] = 2.0000000000
    regfeiv_syt_table[51,14] = 2.0100000000
    regfeiv_syt_table[51,15] = 1.6000000000
    regfeiv_syt_table[51,16] = 1.7000000000
    regfeiv_syt_table[52,1] = 138.6900000000
    regfeiv_syt_table[52,2] = 100.6000000000
    regfeiv_syt_table[52,3] = 71.2400000000
    regfeiv_syt_table[52,4] = 52.5700000000
    regfeiv_syt_table[52,5] = 48.4500000000
    regfeiv_syt_table[52,6] = 36.4900000000
    regfeiv_syt_table[52,7] = 37.0400000000
    regfeiv_syt_table[52,8] = 28.3000000000
    regfeiv_syt_table[52,9] = 3.9000000000
    regfeiv_syt_table[52,10] = 4.5600000000
    regfeiv_syt_table[52,11] = 2.5900000000
    regfeiv_syt_table[52,12] = 2.9600000000
    regfeiv_syt_table[52,13] = 2.0100000000
    regfeiv_syt_table[52,14] = 2.0900000000
    regfeiv_syt_table[52,15] = 1.6000000000
    regfeiv_syt_table[52,16] = 1.7000000000
    regfeiv_syt_table[53,1] = 141.0800000000
    regfeiv_syt_table[53,2] = 102.2900000000
    regfeiv_syt_table[53,3] = 72.4400000000
    regfeiv_syt_table[53,4] = 53.4300000000
    regfeiv_syt_table[53,5] = 49.2600000000
    regfeiv_syt_table[53,6] = 37.0800000000
    regfeiv_syt_table[53,7] = 37.6500000000
    regfeiv_syt_table[53,8] = 28.7500000000
    regfeiv_syt_table[53,9] = 3.9000000000
    regfeiv_syt_table[53,10] = 4.5600000000
    regfeiv_syt_table[53,11] = 2.6000000000
    regfeiv_syt_table[53,12] = 2.9700000000
    regfeiv_syt_table[53,13] = 2.0200000000
    regfeiv_syt_table[53,14] = 2.1100000000
    regfeiv_syt_table[53,15] = 1.5900000000
    regfeiv_syt_table[53,16] = 1.7000000000
    regfeiv_syt_table[54,1] = 143.4700000000
    regfeiv_syt_table[54,2] = 103.9700000000
    regfeiv_syt_table[54,3] = 73.6400000000
    regfeiv_syt_table[54,4] = 54.3000000000
    regfeiv_syt_table[54,5] = 50.0600000000
    regfeiv_syt_table[54,6] = 37.6700000000
    regfeiv_syt_table[54,7] = 38.2500000000
    regfeiv_syt_table[54,8] = 29.2000000000
    regfeiv_syt_table[54,9] = 3.9000000000
    regfeiv_syt_table[54,10] = 4.5700000000
    regfeiv_syt_table[54,11] = 2.6000000000
    regfeiv_syt_table[54,12] = 2.9800000000
    regfeiv_syt_table[54,13] = 2.0300000000
    regfeiv_syt_table[54,14] = 2.1800000000
    regfeiv_syt_table[54,15] = 1.5900000000
    regfeiv_syt_table[54,16] = 1.7000000000
    regfeiv_syt_table[55,1] = 145.8500000000
    regfeiv_syt_table[55,2] = 105.6600000000
    regfeiv_syt_table[55,3] = 74.8400000000
    regfeiv_syt_table[55,4] = 55.1600000000
    regfeiv_syt_table[55,5] = 50.8700000000
    regfeiv_syt_table[55,6] = 38.2600000000
    regfeiv_syt_table[55,7] = 38.8600000000
    regfeiv_syt_table[55,8] = 29.6600000000
    regfeiv_syt_table[55,9] = 3.9000000000
    regfeiv_syt_table[55,10] = 4.5800000000
    regfeiv_syt_table[55,11] = 2.6000000000
    regfeiv_syt_table[55,12] = 2.9800000000
    regfeiv_syt_table[55,13] = 2.0400000000
    regfeiv_syt_table[55,14] = 2.2300000000
    regfeiv_syt_table[55,15] = 1.5900000000
    regfeiv_syt_table[55,16] = 1.7000000000
    regfeiv_syt_table[56,1] = 148.2400000000
    regfeiv_syt_table[56,2] = 107.3400000000
    regfeiv_syt_table[56,3] = 76.0500000000
    regfeiv_syt_table[56,4] = 56.0200000000
    regfeiv_syt_table[56,5] = 51.6800000000
    regfeiv_syt_table[56,6] = 38.8500000000
    regfeiv_syt_table[56,7] = 39.4700000000
    regfeiv_syt_table[56,8] = 30.1100000000
    regfeiv_syt_table[56,9] = 3.9000000000
    regfeiv_syt_table[56,10] = 4.5900000000
    regfeiv_syt_table[56,11] = 2.6000000000
    regfeiv_syt_table[56,12] = 2.9900000000
    regfeiv_syt_table[56,13] = 2.0400000000
    regfeiv_syt_table[56,14] = 2.2700000000
    regfeiv_syt_table[56,15] = 1.5800000000
    regfeiv_syt_table[56,16] = 1.7000000000
    regfeiv_syt_table[57,1] = 150.6300000000
    regfeiv_syt_table[57,2] = 109.0300000000
    regfeiv_syt_table[57,3] = 77.2500000000
    regfeiv_syt_table[57,4] = 56.8800000000
    regfeiv_syt_table[57,5] = 52.4800000000
    regfeiv_syt_table[57,6] = 39.4400000000
    regfeiv_syt_table[57,7] = 40.0800000000
    regfeiv_syt_table[57,8] = 30.5600000000
    regfeiv_syt_table[57,9] = 3.9000000000
    regfeiv_syt_table[57,10] = 4.5900000000
    regfeiv_syt_table[57,11] = 2.6000000000
    regfeiv_syt_table[57,12] = 2.9900000000
    regfeiv_syt_table[57,13] = 2.0500000000
    regfeiv_syt_table[57,14] = 2.2900000000
    regfeiv_syt_table[57,15] = 1.5800000000
    regfeiv_syt_table[57,16] = 1.7100000000
    regfeiv_syt_table[58,1] = 153.0100000000
    regfeiv_syt_table[58,2] = 110.7200000000
    regfeiv_syt_table[58,3] = 78.4500000000
    regfeiv_syt_table[58,4] = 57.7400000000
    regfeiv_syt_table[58,5] = 53.2900000000
    regfeiv_syt_table[58,6] = 40.0200000000
    regfeiv_syt_table[58,7] = 40.6900000000
    regfeiv_syt_table[58,8] = 31.0100000000
    regfeiv_syt_table[58,9] = 3.9000000000
    regfeiv_syt_table[58,10] = 4.6000000000
    regfeiv_syt_table[58,11] = 2.6000000000
    regfeiv_syt_table[58,12] = 3.0000000000
    regfeiv_syt_table[58,13] = 2.0500000000
    regfeiv_syt_table[58,14] = 2.3100000000
    regfeiv_syt_table[58,15] = 1.5800000000
    regfeiv_syt_table[58,16] = 1.7100000000
    regfeiv_syt_table[59,1] = 155.4000000000
    regfeiv_syt_table[59,2] = 112.4000000000
    regfeiv_syt_table[59,3] = 79.6600000000
    regfeiv_syt_table[59,4] = 58.6100000000
    regfeiv_syt_table[59,5] = 54.0900000000
    regfeiv_syt_table[59,6] = 40.6100000000
    regfeiv_syt_table[59,7] = 41.3000000000
    regfeiv_syt_table[59,8] = 31.4700000000
    regfeiv_syt_table[59,9] = 3.9000000000
    regfeiv_syt_table[59,10] = 4.6100000000
    regfeiv_syt_table[59,11] = 2.6000000000
    regfeiv_syt_table[59,12] = 3.0000000000
    regfeiv_syt_table[59,13] = 2.0600000000
    regfeiv_syt_table[59,14] = 2.3300000000
    regfeiv_syt_table[59,15] = 1.5700000000
    regfeiv_syt_table[59,16] = 1.7100000000
    regfeiv_syt_table[60,1] = 157.7900000000
    regfeiv_syt_table[60,2] = 114.0900000000
    regfeiv_syt_table[60,3] = 80.8600000000
    regfeiv_syt_table[60,4] = 59.4700000000
    regfeiv_syt_table[60,5] = 54.9000000000
    regfeiv_syt_table[60,6] = 41.2000000000
    regfeiv_syt_table[60,7] = 41.9100000000
    regfeiv_syt_table[60,8] = 31.9200000000
    regfeiv_syt_table[60,9] = 3.9000000000
    regfeiv_syt_table[60,10] = 4.6100000000
    regfeiv_syt_table[60,11] = 2.6000000000
    regfeiv_syt_table[60,12] = 3.0100000000
    regfeiv_syt_table[60,13] = 2.0600000000
    regfeiv_syt_table[60,14] = 2.3400000000
    regfeiv_syt_table[60,15] = 1.5900000000
    regfeiv_syt_table[60,16] = 1.7100000000
    regfeiv_syt_table[61,1] = 160.1800000000
    regfeiv_syt_table[61,2] = 115.7700000000
    regfeiv_syt_table[61,3] = 82.0600000000
    regfeiv_syt_table[61,4] = 60.3300000000
    regfeiv_syt_table[61,5] = 55.7100000000
    regfeiv_syt_table[61,6] = 41.7900000000
    regfeiv_syt_table[61,7] = 42.5200000000
    regfeiv_syt_table[61,8] = 32.3700000000
    regfeiv_syt_table[61,9] = 3.9000000000
    regfeiv_syt_table[61,10] = 4.6200000000
    regfeiv_syt_table[61,11] = 2.6000000000
    regfeiv_syt_table[61,12] = 3.0100000000
    regfeiv_syt_table[61,13] = 2.0700000000
    regfeiv_syt_table[61,14] = 2.3500000000
    regfeiv_syt_table[61,15] = 1.6000000000
    regfeiv_syt_table[61,16] = 1.7100000000
    regfeiv_syt_table[62,1] = 162.5600000000
    regfeiv_syt_table[62,2] = 117.4600000000
    regfeiv_syt_table[62,3] = 83.2600000000
    regfeiv_syt_table[62,4] = 61.1900000000
    regfeiv_syt_table[62,5] = 56.5100000000
    regfeiv_syt_table[62,6] = 42.3800000000
    regfeiv_syt_table[62,7] = 43.1300000000
    regfeiv_syt_table[62,8] = 32.8200000000
    regfeiv_syt_table[62,9] = 3.9000000000
    regfeiv_syt_table[62,10] = 4.6200000000
    regfeiv_syt_table[62,11] = 2.6000000000
    regfeiv_syt_table[62,12] = 3.0200000000
    regfeiv_syt_table[62,13] = 2.0700000000
    regfeiv_syt_table[62,14] = 2.3600000000
    regfeiv_syt_table[62,15] = 1.6300000000
    regfeiv_syt_table[62,16] = 1.7200000000
    regfeiv_syt_table[63,1] = 164.9500000000
    regfeiv_syt_table[63,2] = 119.1500000000
    regfeiv_syt_table[63,3] = 84.4700000000
    regfeiv_syt_table[63,4] = 62.0500000000
    regfeiv_syt_table[63,5] = 57.3200000000
    regfeiv_syt_table[63,6] = 42.9700000000
    regfeiv_syt_table[63,7] = 43.7400000000
    regfeiv_syt_table[63,8] = 33.2700000000
    regfeiv_syt_table[63,9] = 3.9000000000
    regfeiv_syt_table[63,10] = 4.6300000000
    regfeiv_syt_table[63,11] = 2.6100000000
    regfeiv_syt_table[63,12] = 3.0200000000
    regfeiv_syt_table[63,13] = 2.0700000000
    regfeiv_syt_table[63,14] = 2.3700000000
    regfeiv_syt_table[63,15] = 1.6500000000
    regfeiv_syt_table[63,16] = 1.7200000000
    regfeiv_syt_table[64,1] = 167.3400000000
    regfeiv_syt_table[64,2] = 120.8300000000
    regfeiv_syt_table[64,3] = 85.6700000000
    regfeiv_syt_table[64,4] = 62.9200000000
    regfeiv_syt_table[64,5] = 58.1300000000
    regfeiv_syt_table[64,6] = 43.5600000000
    regfeiv_syt_table[64,7] = 44.3500000000
    regfeiv_syt_table[64,8] = 33.7300000000
    regfeiv_syt_table[64,9] = 3.9000000000
    regfeiv_syt_table[64,10] = 4.6300000000
    regfeiv_syt_table[64,11] = 2.6100000000
    regfeiv_syt_table[64,12] = 3.0200000000
    regfeiv_syt_table[64,13] = 2.0800000000
    regfeiv_syt_table[64,14] = 2.3800000000
    regfeiv_syt_table[64,15] = 1.6700000000
    regfeiv_syt_table[64,16] = 1.7200000000
    regfeiv_syt_table[65,1] = 169.7200000000
    regfeiv_syt_table[65,2] = 122.5200000000
    regfeiv_syt_table[65,3] = 86.8700000000
    regfeiv_syt_table[65,4] = 63.7800000000
    regfeiv_syt_table[65,5] = 58.9300000000
    regfeiv_syt_table[65,6] = 44.1500000000
    regfeiv_syt_table[65,7] = 44.9600000000
    regfeiv_syt_table[65,8] = 34.1800000000
    regfeiv_syt_table[65,9] = 3.8900000000
    regfeiv_syt_table[65,10] = 4.6400000000
    regfeiv_syt_table[65,11] = 2.6100000000
    regfeiv_syt_table[65,12] = 3.0300000000
    regfeiv_syt_table[65,13] = 2.0800000000
    regfeiv_syt_table[65,14] = 2.3900000000
    regfeiv_syt_table[65,15] = 1.6900000000
    regfeiv_syt_table[65,16] = 1.7200000000
    regfeiv_syt_table[66,1] = 172.1100000000
    regfeiv_syt_table[66,2] = 124.2000000000
    regfeiv_syt_table[66,3] = 88.0700000000
    regfeiv_syt_table[66,4] = 64.6400000000
    regfeiv_syt_table[66,5] = 59.7400000000
    regfeiv_syt_table[66,6] = 44.7400000000
    regfeiv_syt_table[66,7] = 45.5700000000
    regfeiv_syt_table[66,8] = 34.6300000000
    regfeiv_syt_table[66,9] = 3.8900000000
    regfeiv_syt_table[66,10] = 4.6400000000
    regfeiv_syt_table[66,11] = 2.6100000000
    regfeiv_syt_table[66,12] = 3.0300000000
    regfeiv_syt_table[66,13] = 2.0800000000
    regfeiv_syt_table[66,14] = 2.3900000000
    regfeiv_syt_table[66,15] = 1.7000000000
    regfeiv_syt_table[66,16] = 1.7600000000
    regfeiv_syt_table[67,1] = 174.5000000000
    regfeiv_syt_table[67,2] = 125.8900000000
    regfeiv_syt_table[67,3] = 89.2800000000
    regfeiv_syt_table[67,4] = 65.5000000000
    regfeiv_syt_table[67,5] = 60.5400000000
    regfeiv_syt_table[67,6] = 45.3300000000
    regfeiv_syt_table[67,7] = 46.1800000000
    regfeiv_syt_table[67,8] = 35.0800000000
    regfeiv_syt_table[67,9] = 3.8900000000
    regfeiv_syt_table[67,10] = 4.6400000000
    regfeiv_syt_table[67,11] = 2.6100000000
    regfeiv_syt_table[67,12] = 3.0300000000
    regfeiv_syt_table[67,13] = 2.0800000000
    regfeiv_syt_table[67,14] = 2.4000000000
    regfeiv_syt_table[67,15] = 1.7100000000
    regfeiv_syt_table[67,16] = 1.8100000000
    regfeiv_syt_table[68,1] = 176.8900000000
    regfeiv_syt_table[68,2] = 127.5800000000
    regfeiv_syt_table[68,3] = 90.4800000000
    regfeiv_syt_table[68,4] = 66.3600000000
    regfeiv_syt_table[68,5] = 61.3500000000
    regfeiv_syt_table[68,6] = 45.9200000000
    regfeiv_syt_table[68,7] = 46.7800000000
    regfeiv_syt_table[68,8] = 35.5400000000
    regfeiv_syt_table[68,9] = 3.8900000000
    regfeiv_syt_table[68,10] = 4.6500000000
    regfeiv_syt_table[68,11] = 2.6100000000
    regfeiv_syt_table[68,12] = 3.0300000000
    regfeiv_syt_table[68,13] = 2.0900000000
    regfeiv_syt_table[68,14] = 2.4000000000
    regfeiv_syt_table[68,15] = 1.7200000000
    regfeiv_syt_table[68,16] = 1.8700000000
    regfeiv_syt_table[69,1] = 179.2700000000
    regfeiv_syt_table[69,2] = 129.2600000000
    regfeiv_syt_table[69,3] = 91.6800000000
    regfeiv_syt_table[69,4] = 67.2200000000
    regfeiv_syt_table[69,5] = 62.1600000000
    regfeiv_syt_table[69,6] = 46.5100000000
    regfeiv_syt_table[69,7] = 47.3900000000
    regfeiv_syt_table[69,8] = 35.9900000000
    regfeiv_syt_table[69,9] = 3.8900000000
    regfeiv_syt_table[69,10] = 4.6500000000
    regfeiv_syt_table[69,11] = 2.6100000000
    regfeiv_syt_table[69,12] = 3.0400000000
    regfeiv_syt_table[69,13] = 2.0900000000
    regfeiv_syt_table[69,14] = 2.4100000000
    regfeiv_syt_table[69,15] = 1.7300000000
    regfeiv_syt_table[69,16] = 1.9100000000
    regfeiv_syt_table[70,1] = 181.6600000000
    regfeiv_syt_table[70,2] = 130.9500000000
    regfeiv_syt_table[70,3] = 92.8900000000
    regfeiv_syt_table[70,4] = 68.0900000000
    regfeiv_syt_table[70,5] = 62.9600000000
    regfeiv_syt_table[70,6] = 47.1000000000
    regfeiv_syt_table[70,7] = 48.0000000000
    regfeiv_syt_table[70,8] = 36.4400000000
    regfeiv_syt_table[70,9] = 3.8900000000
    regfeiv_syt_table[70,10] = 4.6500000000
    regfeiv_syt_table[70,11] = 2.6100000000
    regfeiv_syt_table[70,12] = 3.0400000000
    regfeiv_syt_table[70,13] = 2.0900000000
    regfeiv_syt_table[70,14] = 2.4100000000
    regfeiv_syt_table[70,15] = 1.7400000000
    regfeiv_syt_table[70,16] = 1.9400000000
    regfeiv_syt_table[71,1] = 184.0500000000
    regfeiv_syt_table[71,2] = 132.6300000000
    regfeiv_syt_table[71,3] = 94.0900000000
    regfeiv_syt_table[71,4] = 68.9500000000
    regfeiv_syt_table[71,5] = 63.7700000000
    regfeiv_syt_table[71,6] = 47.6900000000
    regfeiv_syt_table[71,7] = 48.6100000000
    regfeiv_syt_table[71,8] = 36.8900000000
    regfeiv_syt_table[71,9] = 3.8900000000
    regfeiv_syt_table[71,10] = 4.6600000000
    regfeiv_syt_table[71,11] = 2.6100000000
    regfeiv_syt_table[71,12] = 3.0400000000
    regfeiv_syt_table[71,13] = 2.0900000000
    regfeiv_syt_table[71,14] = 2.4100000000
    regfeiv_syt_table[71,15] = 1.7400000000
    regfeiv_syt_table[71,16] = 1.9600000000
    regfeiv_syt_table[72,1] = 186.4400000000
    regfeiv_syt_table[72,2] = 134.3200000000
    regfeiv_syt_table[72,3] = 95.2900000000
    regfeiv_syt_table[72,4] = 69.8100000000
    regfeiv_syt_table[72,5] = 64.5700000000
    regfeiv_syt_table[72,6] = 48.2800000000
    regfeiv_syt_table[72,7] = 49.2200000000
    regfeiv_syt_table[72,8] = 37.3500000000
    regfeiv_syt_table[72,9] = 3.8900000000
    regfeiv_syt_table[72,10] = 4.6600000000
    regfeiv_syt_table[72,11] = 2.6000000000
    regfeiv_syt_table[72,12] = 3.0400000000
    regfeiv_syt_table[72,13] = 2.0900000000
    regfeiv_syt_table[72,14] = 2.4200000000
    regfeiv_syt_table[72,15] = 1.7500000000
    regfeiv_syt_table[72,16] = 1.9800000000
    regfeiv_syt_table[73,1] = 188.8200000000
    regfeiv_syt_table[73,2] = 136.0100000000
    regfeiv_syt_table[73,3] = 96.4900000000
    regfeiv_syt_table[73,4] = 70.6700000000
    regfeiv_syt_table[73,5] = 65.3800000000
    regfeiv_syt_table[73,6] = 48.8700000000
    regfeiv_syt_table[73,7] = 49.8300000000
    regfeiv_syt_table[73,8] = 37.8000000000
    regfeiv_syt_table[73,9] = 3.8900000000
    regfeiv_syt_table[73,10] = 4.6600000000
    regfeiv_syt_table[73,11] = 2.6000000000
    regfeiv_syt_table[73,12] = 3.0400000000
    regfeiv_syt_table[73,13] = 2.0900000000
    regfeiv_syt_table[73,14] = 2.4200000000
    regfeiv_syt_table[73,15] = 1.7500000000
    regfeiv_syt_table[73,16] = 1.9900000000
    regfeiv_syt_table[74,1] = 191.2100000000
    regfeiv_syt_table[74,2] = 137.6900000000
    regfeiv_syt_table[74,3] = 97.7000000000
    regfeiv_syt_table[74,4] = 71.5300000000
    regfeiv_syt_table[74,5] = 66.1900000000
    regfeiv_syt_table[74,6] = 49.4600000000
    regfeiv_syt_table[74,7] = 50.4400000000
    regfeiv_syt_table[74,8] = 38.2500000000
    regfeiv_syt_table[74,9] = 3.8900000000
    regfeiv_syt_table[74,10] = 4.6600000000
    regfeiv_syt_table[74,11] = 2.6000000000
    regfeiv_syt_table[74,12] = 3.0500000000
    regfeiv_syt_table[74,13] = 2.0900000000
    regfeiv_syt_table[74,14] = 2.4200000000
    regfeiv_syt_table[74,15] = 1.7600000000
    regfeiv_syt_table[74,16] = 2.0100000000
    regfeiv_syt_table[75,1] = 193.6000000000
    regfeiv_syt_table[75,2] = 139.3800000000
    regfeiv_syt_table[75,3] = 98.9000000000
    regfeiv_syt_table[75,4] = 72.4000000000
    regfeiv_syt_table[75,5] = 66.9900000000
    regfeiv_syt_table[75,6] = 50.0500000000
    regfeiv_syt_table[75,7] = 51.0500000000
    regfeiv_syt_table[75,8] = 38.7000000000
    regfeiv_syt_table[75,9] = 3.8800000000
    regfeiv_syt_table[75,10] = 4.6600000000
    regfeiv_syt_table[75,11] = 2.6000000000
    regfeiv_syt_table[75,12] = 3.0500000000
    regfeiv_syt_table[75,13] = 2.0900000000
    regfeiv_syt_table[75,14] = 2.4300000000
    regfeiv_syt_table[75,15] = 1.7600000000
    regfeiv_syt_table[75,16] = 2.0200000000
    regfeiv_syt_table[76,1] = 195.9800000000
    regfeiv_syt_table[76,2] = 141.0700000000
    regfeiv_syt_table[76,3] = 100.1000000000
    regfeiv_syt_table[76,4] = 73.2600000000
    regfeiv_syt_table[76,5] = 67.8000000000
    regfeiv_syt_table[76,6] = 50.6400000000
    regfeiv_syt_table[76,7] = 51.6600000000
    regfeiv_syt_table[76,8] = 39.1600000000
    regfeiv_syt_table[76,9] = 3.8800000000
    regfeiv_syt_table[76,10] = 4.6600000000
    regfeiv_syt_table[76,11] = 2.6000000000
    regfeiv_syt_table[76,12] = 3.0500000000
    regfeiv_syt_table[76,13] = 2.1000000000
    regfeiv_syt_table[76,14] = 2.4300000000
    regfeiv_syt_table[76,15] = 1.7700000000
    regfeiv_syt_table[76,16] = 2.0300000000
    regfeiv_syt_table[77,1] = 198.3700000000
    regfeiv_syt_table[77,2] = 142.7500000000
    regfeiv_syt_table[77,3] = 101.3000000000
    regfeiv_syt_table[77,4] = 74.1200000000
    regfeiv_syt_table[77,5] = 68.6000000000
    regfeiv_syt_table[77,6] = 51.2300000000
    regfeiv_syt_table[77,7] = 52.2700000000
    regfeiv_syt_table[77,8] = 39.6100000000
    regfeiv_syt_table[77,9] = 3.8800000000
    regfeiv_syt_table[77,10] = 4.6600000000
    regfeiv_syt_table[77,11] = 2.6000000000
    regfeiv_syt_table[77,12] = 3.0500000000
    regfeiv_syt_table[77,13] = 2.1000000000
    regfeiv_syt_table[77,14] = 2.4300000000
    regfeiv_syt_table[77,15] = 1.7700000000
    regfeiv_syt_table[77,16] = 2.0400000000
    regfeiv_syt_table[78,1] = 200.7600000000
    regfeiv_syt_table[78,2] = 144.4400000000
    regfeiv_syt_table[78,3] = 102.5100000000
    regfeiv_syt_table[78,4] = 74.9800000000
    regfeiv_syt_table[78,5] = 69.4100000000
    regfeiv_syt_table[78,6] = 51.8200000000
    regfeiv_syt_table[78,7] = 52.8800000000
    regfeiv_syt_table[78,8] = 40.0600000000
    regfeiv_syt_table[78,9] = 3.8800000000
    regfeiv_syt_table[78,10] = 4.6600000000
    regfeiv_syt_table[78,11] = 2.6000000000
    regfeiv_syt_table[78,12] = 3.0500000000
    regfeiv_syt_table[78,13] = 2.1000000000
    regfeiv_syt_table[78,14] = 2.4300000000
    regfeiv_syt_table[78,15] = 1.7800000000
    regfeiv_syt_table[78,16] = 2.0400000000
    regfeiv_syt_table[79,1] = 203.1500000000
    regfeiv_syt_table[79,2] = 146.1200000000
    regfeiv_syt_table[79,3] = 103.7100000000
    regfeiv_syt_table[79,4] = 75.8400000000
    regfeiv_syt_table[79,5] = 70.2200000000
    regfeiv_syt_table[79,6] = 52.4100000000
    regfeiv_syt_table[79,7] = 53.4900000000
    regfeiv_syt_table[79,8] = 40.5100000000
    regfeiv_syt_table[79,9] = 3.8800000000
    regfeiv_syt_table[79,10] = 4.6600000000
    regfeiv_syt_table[79,11] = 2.6000000000
    regfeiv_syt_table[79,12] = 3.0500000000
    regfeiv_syt_table[79,13] = 2.1000000000
    regfeiv_syt_table[79,14] = 2.4400000000
    regfeiv_syt_table[79,15] = 1.7800000000
    regfeiv_syt_table[79,16] = 2.0500000000
    regfeiv_syt_table[80,1] = 205.5300000000
    regfeiv_syt_table[80,2] = 147.8100000000
    regfeiv_syt_table[80,3] = 104.9100000000
    regfeiv_syt_table[80,4] = 76.7100000000
    regfeiv_syt_table[80,5] = 71.0200000000
    regfeiv_syt_table[80,6] = 53.0000000000
    regfeiv_syt_table[80,7] = 54.1000000000
    regfeiv_syt_table[80,8] = 40.9600000000
    regfeiv_syt_table[80,9] = 3.8800000000
    regfeiv_syt_table[80,10] = 4.6600000000
    regfeiv_syt_table[80,11] = 2.6000000000
    regfeiv_syt_table[80,12] = 3.0500000000
    regfeiv_syt_table[80,13] = 2.1000000000
    regfeiv_syt_table[80,14] = 2.4400000000
    regfeiv_syt_table[80,15] = 1.7800000000
    regfeiv_syt_table[80,16] = 2.0600000000
    regfeiv_syt_table[81,1] = 207.9200000000
    regfeiv_syt_table[81,2] = 149.5000000000
    regfeiv_syt_table[81,3] = 106.1200000000
    regfeiv_syt_table[81,4] = 77.5700000000
    regfeiv_syt_table[81,5] = 71.8300000000
    regfeiv_syt_table[81,6] = 53.5900000000
    regfeiv_syt_table[81,7] = 54.7100000000
    regfeiv_syt_table[81,8] = 41.4200000000
    regfeiv_syt_table[81,9] = 3.8800000000
    regfeiv_syt_table[81,10] = 4.6600000000
    regfeiv_syt_table[81,11] = 2.6000000000
    regfeiv_syt_table[81,12] = 3.0500000000
    regfeiv_syt_table[81,13] = 2.1000000000
    regfeiv_syt_table[81,14] = 2.4400000000
    regfeiv_syt_table[81,15] = 1.7900000000
    regfeiv_syt_table[81,16] = 2.0600000000
    regfeiv_syt_table[82,1] = 210.3100000000
    regfeiv_syt_table[82,2] = 151.1800000000
    regfeiv_syt_table[82,3] = 107.3200000000
    regfeiv_syt_table[82,4] = 78.4300000000
    regfeiv_syt_table[82,5] = 72.6400000000
    regfeiv_syt_table[82,6] = 54.1800000000
    regfeiv_syt_table[82,7] = 55.3200000000
    regfeiv_syt_table[82,8] = 41.8700000000
    regfeiv_syt_table[82,9] = 3.8700000000
    regfeiv_syt_table[82,10] = 4.6600000000
    regfeiv_syt_table[82,11] = 2.6000000000
    regfeiv_syt_table[82,12] = 3.0500000000
    regfeiv_syt_table[82,13] = 2.1000000000
    regfeiv_syt_table[82,14] = 2.4400000000
    regfeiv_syt_table[82,15] = 1.7900000000
    regfeiv_syt_table[82,16] = 2.0700000000
    regfeiv_syt_table[83,1] = 212.6900000000
    regfeiv_syt_table[83,2] = 152.8700000000
    regfeiv_syt_table[83,3] = 108.5200000000
    regfeiv_syt_table[83,4] = 79.2900000000
    regfeiv_syt_table[83,5] = 73.4400000000
    regfeiv_syt_table[83,6] = 54.7700000000
    regfeiv_syt_table[83,7] = 55.9200000000
    regfeiv_syt_table[83,8] = 42.3200000000
    regfeiv_syt_table[83,9] = 3.8700000000
    regfeiv_syt_table[83,10] = 4.6600000000
    regfeiv_syt_table[83,11] = 2.6000000000
    regfeiv_syt_table[83,12] = 3.0500000000
    regfeiv_syt_table[83,13] = 2.1000000000
    regfeiv_syt_table[83,14] = 2.4400000000
    regfeiv_syt_table[83,15] = 1.7900000000
    regfeiv_syt_table[83,16] = 2.0700000000
    regfeiv_syt_table[84,1] = 215.0800000000
    regfeiv_syt_table[84,2] = 154.5500000000
    regfeiv_syt_table[84,3] = 109.7200000000
    regfeiv_syt_table[84,4] = 80.1500000000
    regfeiv_syt_table[84,5] = 74.2500000000
    regfeiv_syt_table[84,6] = 55.3600000000
    regfeiv_syt_table[84,7] = 56.5300000000
    regfeiv_syt_table[84,8] = 42.7700000000
    regfeiv_syt_table[84,9] = 3.8700000000
    regfeiv_syt_table[84,10] = 4.6600000000
    regfeiv_syt_table[84,11] = 2.5900000000
    regfeiv_syt_table[84,12] = 3.0500000000
    regfeiv_syt_table[84,13] = 2.0900000000
    regfeiv_syt_table[84,14] = 2.4400000000
    regfeiv_syt_table[84,15] = 1.7900000000
    regfeiv_syt_table[84,16] = 2.0800000000
    regfeiv_syt_table[85,1] = 217.4700000000
    regfeiv_syt_table[85,2] = 156.2400000000
    regfeiv_syt_table[85,3] = 110.9300000000
    regfeiv_syt_table[85,4] = 81.0200000000
    regfeiv_syt_table[85,5] = 75.0500000000
    regfeiv_syt_table[85,6] = 55.9500000000
    regfeiv_syt_table[85,7] = 57.1400000000
    regfeiv_syt_table[85,8] = 43.2300000000
    regfeiv_syt_table[85,9] = 3.8700000000
    regfeiv_syt_table[85,10] = 4.6600000000
    regfeiv_syt_table[85,11] = 2.5900000000
    regfeiv_syt_table[85,12] = 3.0500000000
    regfeiv_syt_table[85,13] = 2.0900000000
    regfeiv_syt_table[85,14] = 2.4400000000
    regfeiv_syt_table[85,15] = 1.8000000000
    regfeiv_syt_table[85,16] = 2.0800000000
    regfeiv_syt_table[86,1] = 219.8600000000
    regfeiv_syt_table[86,2] = 157.9300000000
    regfeiv_syt_table[86,3] = 112.1300000000
    regfeiv_syt_table[86,4] = 81.8800000000
    regfeiv_syt_table[86,5] = 75.8600000000
    regfeiv_syt_table[86,6] = 56.5400000000
    regfeiv_syt_table[86,7] = 57.7500000000
    regfeiv_syt_table[86,8] = 43.6800000000
    regfeiv_syt_table[86,9] = 3.8700000000
    regfeiv_syt_table[86,10] = 4.6600000000
    regfeiv_syt_table[86,11] = 2.5900000000
    regfeiv_syt_table[86,12] = 3.0500000000
    regfeiv_syt_table[86,13] = 2.0900000000
    regfeiv_syt_table[86,14] = 2.4500000000
    regfeiv_syt_table[86,15] = 1.8000000000
    regfeiv_syt_table[86,16] = 2.0900000000
    regfeiv_syt_table[87,1] = 222.2400000000
    regfeiv_syt_table[87,2] = 159.6100000000
    regfeiv_syt_table[87,3] = 113.3300000000
    regfeiv_syt_table[87,4] = 82.7400000000
    regfeiv_syt_table[87,5] = 76.6700000000
    regfeiv_syt_table[87,6] = 57.1300000000
    regfeiv_syt_table[87,7] = 58.3600000000
    regfeiv_syt_table[87,8] = 44.1300000000
    regfeiv_syt_table[87,9] = 3.8600000000
    regfeiv_syt_table[87,10] = 4.6500000000
    regfeiv_syt_table[87,11] = 2.5900000000
    regfeiv_syt_table[87,12] = 3.0500000000
    regfeiv_syt_table[87,13] = 2.0900000000
    regfeiv_syt_table[87,14] = 2.4500000000
    regfeiv_syt_table[87,15] = 1.8000000000
    regfeiv_syt_table[87,16] = 2.0900000000
    regfeiv_syt_table[88,1] = 224.6300000000
    regfeiv_syt_table[88,2] = 161.3000000000
    regfeiv_syt_table[88,3] = 114.5300000000
    regfeiv_syt_table[88,4] = 83.6000000000
    regfeiv_syt_table[88,5] = 77.4700000000
    regfeiv_syt_table[88,6] = 57.7200000000
    regfeiv_syt_table[88,7] = 58.9700000000
    regfeiv_syt_table[88,8] = 44.5800000000
    regfeiv_syt_table[88,9] = 3.8600000000
    regfeiv_syt_table[88,10] = 4.6500000000
    regfeiv_syt_table[88,11] = 2.5900000000
    regfeiv_syt_table[88,12] = 3.0500000000
    regfeiv_syt_table[88,13] = 2.0900000000
    regfeiv_syt_table[88,14] = 2.4500000000
    regfeiv_syt_table[88,15] = 1.8000000000
    regfeiv_syt_table[88,16] = 2.0900000000
    regfeiv_syt_table[89,1] = 227.0200000000
    regfeiv_syt_table[89,2] = 162.9800000000
    regfeiv_syt_table[89,3] = 115.7400000000
    regfeiv_syt_table[89,4] = 84.4600000000
    regfeiv_syt_table[89,5] = 78.2800000000
    regfeiv_syt_table[89,6] = 58.3100000000
    regfeiv_syt_table[89,7] = 59.5800000000
    regfeiv_syt_table[89,8] = 45.0400000000
    regfeiv_syt_table[89,9] = 3.8600000000
    regfeiv_syt_table[89,10] = 4.6500000000
    regfeiv_syt_table[89,11] = 2.5900000000
    regfeiv_syt_table[89,12] = 3.0400000000
    regfeiv_syt_table[89,13] = 2.0900000000
    regfeiv_syt_table[89,14] = 2.4500000000
    regfeiv_syt_table[89,15] = 1.8000000000
    regfeiv_syt_table[89,16] = 2.0900000000
    regfeiv_syt_table[90,1] = 229.4100000000
    regfeiv_syt_table[90,2] = 164.6700000000
    regfeiv_syt_table[90,3] = 116.9400000000
    regfeiv_syt_table[90,4] = 85.3300000000
    regfeiv_syt_table[90,5] = 79.0800000000
    regfeiv_syt_table[90,6] = 58.9000000000
    regfeiv_syt_table[90,7] = 60.1900000000
    regfeiv_syt_table[90,8] = 45.4900000000
    regfeiv_syt_table[90,9] = 3.8600000000
    regfeiv_syt_table[90,10] = 4.6400000000
    regfeiv_syt_table[90,11] = 2.5800000000
    regfeiv_syt_table[90,12] = 3.0400000000
    regfeiv_syt_table[90,13] = 2.0900000000
    regfeiv_syt_table[90,14] = 2.4500000000
    regfeiv_syt_table[90,15] = 1.8000000000
    regfeiv_syt_table[90,16] = 2.1000000000
    regfeiv_syt_table[91,1] = 231.7900000000
    regfeiv_syt_table[91,2] = 166.3600000000
    regfeiv_syt_table[91,3] = 118.1400000000
    regfeiv_syt_table[91,4] = 86.1900000000
    regfeiv_syt_table[91,5] = 79.8900000000
    regfeiv_syt_table[91,6] = 59.4900000000
    regfeiv_syt_table[91,7] = 60.8000000000
    regfeiv_syt_table[91,8] = 45.9400000000
    regfeiv_syt_table[91,9] = 3.8500000000
    regfeiv_syt_table[91,10] = 4.6400000000
    regfeiv_syt_table[91,11] = 2.5800000000
    regfeiv_syt_table[91,12] = 3.0400000000
    regfeiv_syt_table[91,13] = 2.0900000000
    regfeiv_syt_table[91,14] = 2.4500000000
    regfeiv_syt_table[91,15] = 1.8000000000
    regfeiv_syt_table[91,16] = 2.1000000000
    regfeiv_syt_table[92,1] = 234.1800000000
    regfeiv_syt_table[92,2] = 168.0400000000
    regfeiv_syt_table[92,3] = 119.3500000000
    regfeiv_syt_table[92,4] = 87.0500000000
    regfeiv_syt_table[92,5] = 80.7000000000
    regfeiv_syt_table[92,6] = 60.0800000000
    regfeiv_syt_table[92,7] = 61.4100000000
    regfeiv_syt_table[92,8] = 46.3900000000
    regfeiv_syt_table[92,9] = 3.8500000000
    regfeiv_syt_table[92,10] = 4.6400000000
    regfeiv_syt_table[92,11] = 2.5800000000
    regfeiv_syt_table[92,12] = 3.0400000000
    regfeiv_syt_table[92,13] = 2.0900000000
    regfeiv_syt_table[92,14] = 2.4500000000
    regfeiv_syt_table[92,15] = 1.8000000000
    regfeiv_syt_table[92,16] = 2.1000000000
    regfeiv_syt_table[93,1] = 236.5700000000
    regfeiv_syt_table[93,2] = 169.7300000000
    regfeiv_syt_table[93,3] = 120.5500000000
    regfeiv_syt_table[93,4] = 87.9100000000
    regfeiv_syt_table[93,5] = 81.5000000000
    regfeiv_syt_table[93,6] = 60.6700000000
    regfeiv_syt_table[93,7] = 62.0200000000
    regfeiv_syt_table[93,8] = 46.8500000000
    regfeiv_syt_table[93,9] = 3.8500000000
    regfeiv_syt_table[93,10] = 4.6300000000
    regfeiv_syt_table[93,11] = 2.5800000000
    regfeiv_syt_table[93,12] = 3.0400000000
    regfeiv_syt_table[93,13] = 2.0800000000
    regfeiv_syt_table[93,14] = 2.4500000000
    regfeiv_syt_table[93,15] = 1.8000000000
    regfeiv_syt_table[93,16] = 2.1000000000
    regfeiv_syt_table[94,1] = 238.9500000000
    regfeiv_syt_table[94,2] = 171.4100000000
    regfeiv_syt_table[94,3] = 121.7500000000
    regfeiv_syt_table[94,4] = 88.7700000000
    regfeiv_syt_table[94,5] = 82.3100000000
    regfeiv_syt_table[94,6] = 61.2600000000
    regfeiv_syt_table[94,7] = 62.6300000000
    regfeiv_syt_table[94,8] = 47.3000000000
    regfeiv_syt_table[94,9] = 3.8500000000
    regfeiv_syt_table[94,10] = 4.6300000000
    regfeiv_syt_table[94,11] = 2.5800000000
    regfeiv_syt_table[94,12] = 3.0300000000
    regfeiv_syt_table[94,13] = 2.0800000000
    regfeiv_syt_table[94,14] = 2.4500000000
    regfeiv_syt_table[94,15] = 1.8000000000
    regfeiv_syt_table[94,16] = 2.1000000000
    regfeiv_syt_table[95,1] = 241.3400000000
    regfeiv_syt_table[95,2] = 173.1000000000
    regfeiv_syt_table[95,3] = 122.9500000000
    regfeiv_syt_table[95,4] = 89.6400000000
    regfeiv_syt_table[95,5] = 83.1200000000
    regfeiv_syt_table[95,6] = 61.8500000000
    regfeiv_syt_table[95,7] = 63.2400000000
    regfeiv_syt_table[95,8] = 47.7500000000
    regfeiv_syt_table[95,9] = 3.8400000000
    regfeiv_syt_table[95,10] = 4.6200000000
    regfeiv_syt_table[95,11] = 2.5700000000
    regfeiv_syt_table[95,12] = 3.0300000000
    regfeiv_syt_table[95,13] = 2.0800000000
    regfeiv_syt_table[95,14] = 2.4500000000
    regfeiv_syt_table[95,15] = 1.8000000000
    regfeiv_syt_table[95,16] = 2.1100000000
    regfeiv_syt_table[96,1] = 243.7300000000
    regfeiv_syt_table[96,2] = 174.7900000000
    regfeiv_syt_table[96,3] = 124.1600000000
    regfeiv_syt_table[96,4] = 90.5000000000
    regfeiv_syt_table[96,5] = 83.9200000000
    regfeiv_syt_table[96,6] = 62.4400000000
    regfeiv_syt_table[96,7] = 63.8500000000
    regfeiv_syt_table[96,8] = 48.2000000000
    regfeiv_syt_table[96,9] = 3.8400000000
    regfeiv_syt_table[96,10] = 4.6200000000
    regfeiv_syt_table[96,11] = 2.5700000000
    regfeiv_syt_table[96,12] = 3.0300000000
    regfeiv_syt_table[96,13] = 2.0800000000
    regfeiv_syt_table[96,14] = 2.4500000000
    regfeiv_syt_table[96,15] = 1.8000000000
    regfeiv_syt_table[96,16] = 2.1100000000
    regfeiv_syt_table[97,1] = 246.1200000000
    regfeiv_syt_table[97,2] = 176.4700000000
    regfeiv_syt_table[97,3] = 125.3600000000
    regfeiv_syt_table[97,4] = 91.3600000000
    regfeiv_syt_table[97,5] = 84.7300000000
    regfeiv_syt_table[97,6] = 63.0300000000
    regfeiv_syt_table[97,7] = 64.4500000000
    regfeiv_syt_table[97,8] = 48.6500000000
    regfeiv_syt_table[97,9] = 3.8400000000
    regfeiv_syt_table[97,10] = 4.6100000000
    regfeiv_syt_table[97,11] = 2.5700000000
    regfeiv_syt_table[97,12] = 3.0300000000
    regfeiv_syt_table[97,13] = 2.0800000000
    regfeiv_syt_table[97,14] = 2.4500000000
    regfeiv_syt_table[97,15] = 1.8000000000
    regfeiv_syt_table[97,16] = 2.1100000000
    regfeiv_syt_table[98,1] = 248.5000000000
    regfeiv_syt_table[98,2] = 178.1600000000
    regfeiv_syt_table[98,3] = 126.5600000000
    regfeiv_syt_table[98,4] = 92.2200000000
    regfeiv_syt_table[98,5] = 85.5300000000
    regfeiv_syt_table[98,6] = 63.6200000000
    regfeiv_syt_table[98,7] = 65.0600000000
    regfeiv_syt_table[98,8] = 49.1100000000
    regfeiv_syt_table[98,9] = 3.8400000000
    regfeiv_syt_table[98,10] = 4.6000000000
    regfeiv_syt_table[98,11] = 2.5700000000
    regfeiv_syt_table[98,12] = 3.0200000000
    regfeiv_syt_table[98,13] = 2.0700000000
    regfeiv_syt_table[98,14] = 2.4400000000
    regfeiv_syt_table[98,15] = 1.8000000000
    regfeiv_syt_table[98,16] = 2.1100000000
    regfeiv_syt_table[99,1] = 250.8900000000
    regfeiv_syt_table[99,2] = 179.8400000000
    regfeiv_syt_table[99,3] = 127.7600000000
    regfeiv_syt_table[99,4] = 93.0800000000
    regfeiv_syt_table[99,5] = 86.3400000000
    regfeiv_syt_table[99,6] = 64.2100000000
    regfeiv_syt_table[99,7] = 65.6700000000
    regfeiv_syt_table[99,8] = 49.5600000000
    regfeiv_syt_table[99,9] = 3.8300000000
    regfeiv_syt_table[99,10] = 4.6000000000
    regfeiv_syt_table[99,11] = 2.5600000000
    regfeiv_syt_table[99,12] = 3.0200000000
    regfeiv_syt_table[99,13] = 2.0700000000
    regfeiv_syt_table[99,14] = 2.4400000000
    regfeiv_syt_table[99,15] = 1.8000000000
    regfeiv_syt_table[99,16] = 2.1100000000
    regfeiv_syt_table[100,1] = 253.2800000000
    regfeiv_syt_table[100,2] = 181.5300000000
    regfeiv_syt_table[100,3] = 128.9700000000
    regfeiv_syt_table[100,4] = 93.9500000000
    regfeiv_syt_table[100,5] = 87.1500000000
    regfeiv_syt_table[100,6] = 64.8000000000
    regfeiv_syt_table[100,7] = 66.2800000000
    regfeiv_syt_table[100,8] = 50.0100000000
    regfeiv_syt_table[100,9] = 3.8300000000
    regfeiv_syt_table[100,10] = 4.5900000000
    regfeiv_syt_table[100,11] = 2.5600000000
    regfeiv_syt_table[100,12] = 3.0200000000
    regfeiv_syt_table[100,13] = 2.0700000000
    regfeiv_syt_table[100,14] = 2.4400000000
    regfeiv_syt_table[100,15] = 1.8000000000
    regfeiv_syt_table[100,16] = 2.1100000000
    st_matrix("regfeiv_syt", regfeiv_syt_table)
}
end




program define _regfeiv_sydisp
    if c(stata_version) >= 19 version 19
    else version 16
    syntax , KZ(integer) KENDog(integer) LIML(string) [SY]
    if "`sy'" != "sy" {
        _regfeiv_simdisp, kz(`kz') kendog(`kendog') liml("`liml'")
        exit
    }

    if `kz' < 1 | `kz' > 100 | `kendog' < 1 | `kendog' > 2 {
        di as txt "Stock-Yogo weak ID test critical values:" _col(42) as txt "<not available>"
        exit
    }
    local kind "IV"
    local cbase 0
    if "`liml'" == "liml" {
        local kind "LIML"
        local cbase 8
    }
    local kendog_col = `kendog'
    local any 0
    mata: _regfeiv_sytbuild()
    local labs "10 15 20 25"
    forvalues i = 0/3 {
        local pct : word `=`i'+1' of `labs'
        // regfeiv_syt layout (Stock-Yogo 2005, Table 1, maximal size):
        //   cols 1-8  : 2SLS,  ordered ivsize10/15/20/25 x nendog=1/2
        //   cols 9-16 : LIML,  ordered limlsize10/15/20/25 x nendog=1/2
        // Thus column = cbase + 2*i + kendog_col.
        local col = `cbase' + 2 * `i' + `kendog_col'
        local cv = regfeiv_syt[`kz', `col']
        if `cv' < . {
            if `i' == 0 {
                di as txt "Stock-Yogo weak ID test critical values: " ///
                    as txt "`pct'% maximal `kind' size" as res _col(73) %6.2f `cv'
            }
            else {
                di as txt _col(42) "`pct'% maximal `kind' size" ///
                    as res _col(73) %6.2f `cv'
            }
            local any = `any' + 1
        }
    }
    capture matrix drop regfeiv_syt
    if `any' > 0 {
        di as txt "Source: Stock-Yogo (2005), maximal IV/LIML size (internal reference)."
        di as txt "NB: Critical values are for Cragg-Donald F statistic and i.i.d. errors."
    }
    else {
        di as txt "Stock-Yogo weak ID test critical values:" _col(42) as txt "<not available>"
    }
end

program define _regfeiv_table
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit
    capture confirm matrix regfeiv_fs_b
    if _rc exit

    tempname FB FS FF FP BB VV
    matrix `FB' = regfeiv_fs_b
    matrix `FS' = regfeiv_fs_se
    matrix `BB' = e(b)
    matrix `VV' = e(V)
    local has_r2 0
    capture confirm matrix regfeiv_fs_r2
    if _rc == 0 {
        local has_r2 1
        tempname FR2
        matrix `FR2' = regfeiv_fs_r2
    }

    local k2 = e(k_endog)
    local ncol = `k2' + 1
    local enl "`e(endog)'"
    local exl "`e(exogr)'"
    local ivl "`e(instr)'"
    local fsn "`e(fs_names)'"
    local nw : word count `fsn'
    local bnames : colnames `BB'
    local nb : word count `bnames'
    local dfri = e(df_r)

    // Control-function terms are stored in e(b) as _cf_<endogvar>. Include
    // them immediately after the endogenous regressors in the compact table,
    // but only in the second-stage column (first-stage matrices do not carry
    // these terms).
    local cfl ""
    foreach ev of local enl {
        foreach nm of local bnames {
            if "`nm'" == "_cf_`ev'" {
                local cfl "`cfl' _cf_`ev'"
                continue, break
            }
        }
    }

    // Table order: endogenous regressors (plus CF fitted terms), excluded
    // instruments, included exogenous controls, then constant.
    local varlist "`enl' `cfl' `ivl' `exl'"
    local has_cons 0
    foreach nm of local fsn {
        if "`nm'" == "_cons" local has_cons 1
    }
    foreach nm of local bnames {
        if "`nm'" == "_cons" local has_cons 1
    }
    if `has_cons' local varlist "`varlist' _cons"

    // Build a regflow-style one-line table note from the current e() results.
    local se_note "Standard errors in parentheses."
    if "`e(vce)'" == "robust" {
        local se_note "Heteroskedasticity-robust standard errors in parentheses."
    }
    else if "`e(vce)'" == "cluster" {
        local se_note "Standard errors in parentheses are clustered"
        if "`e(clustvar)'" != "" local se_note "`se_note' at the `e(clustvar)' level"
        local se_note "`se_note'."
    }
    local fe_note "No fixed effects absorbed"
    local absvars "`e(absvars)'"
    local fe_clean ""
    foreach av of local absvars {
        local av = trim("`av'")
        if "`av'" != "" & strpos(" `fe_clean' ", " `av' ") == 0 {
            local fe_clean "`fe_clean' `av'"
        }
    }
    local fe_clean = strtrim("`fe_clean'")
    if "`fe_clean'" != "" {
        local fe_words : word count `fe_clean'
        if `fe_words' == 1 {
            local fe_note "All regressions include `fe_clean' fixed effects"
        }
        else if `fe_words' == 2 {
            local fe1 : word 1 of `fe_clean'
            local fe2 : word 2 of `fe_clean'
            local fe_note "All regressions include `fe1' and `fe2' fixed effects"
        }
        else {
            local fe_list ""
            local fi = 0
            foreach av of local fe_clean {
                local ++fi
                if `fi' == 1 local fe_list "`av'"
                else if `fi' == `fe_words' local fe_list "`fe_list', and `av'"
                else local fe_list "`fe_list', `av'"
            }
            local fe_note "All regressions include `fe_list' fixed effects"
        }
    }

    local pre 1
    foreach v of local varlist {
        local l = strlen("`v'")
        if `l' > `pre' local pre = `l'
    }
    local l = strlen("R-squared")
    if `l' > `pre' local pre = `l'
    local pre = `pre' + 2
    if `pre' < 34 local pre 34
    local cw 20
    local tot = `pre' + `ncol'*`cw'
    local title "First-stage and second-stage regressions"
    local tl = strlen("`title'")

    di as txt _n "`title'"
    di as txt "{hline `tl'}"
    di as txt %`pre's "" _continue
    forvalues c = 1/`ncol' {
        di as txt %`cw's "(`c')" _continue
    }
    di
    di as txt %`pre's "" _continue
    forvalues j = 1/`k2' {
        local en : word `j' of `enl'
        di as txt %`cw's "`en'" _continue
    }
    di as txt %`cw's "`e(depvar)'" _continue
    di
    di as txt %`pre's "" _continue
    forvalues j = 1/`k2' {
        di as txt %`cw's "first stage" _continue
    }
    di as txt %`cw's "second stage" _continue
    di
    di as txt "{hline `tot'}"

    foreach v of local varlist {
        local cline ""
        local sline ""
        forvalues c = 1/`ncol' {
            local cell ""
            local cellse ""
            local found 0
            local bb .
            local ss .
            local dfc `dfri'
            if `c' <= `k2' {
                local dfc = e(df_first)
                forvalues a = 1/`nw' {
                    local nm : word `a' of `fsn'
                    if "`nm'" == "`v'" {
                        local found 1
                        local apos `a'
                    }
                }
                if `found' {
                    local bb = `FB'[`c', `apos']
                    local ss = `FS'[`c', `apos']
                }
            }
            else {
                forvalues a = 1/`nb' {
                    local nm : word `a' of `bnames'
                    if "`nm'" == "`v'" {
                        local found 1
                        local apos `a'
                    }
                }
                if `found' {
                    local bb = `BB'[1, `apos']
                    local ss = sqrt(`VV'[`apos', `apos'])
                }
            }
            if `found' & `ss' < . & `ss' > 0 {
                local tt = `bb'/`ss'
                local pv = cond(missing(`dfc'), 2*normal(-abs(`tt')), 2*ttail(`dfc', abs(`tt')))
                local st ""
                if `pv' < 0.01 local st "***"
                else if `pv' < 0.05 local st "**"
                else if `pv' < 0.10 local st "*"
                local cell = strtrim(string(`bb', "%9.4f")) + "`st'"
                local cellse = "(" + strtrim(string(`ss', "%9.4f")) + ")"
            }
            local cell`c' "`cell'"
            local sec`c' "`cellse'"
        }
        di as txt %`pre's "`v'" _continue
        forvalues c = 1/`ncol' {
            di as res %`cw's "`cell`c''" _continue
        }
        di
        di as txt %`pre's "" _continue
        forvalues c = 1/`ncol' {
            di as res %`cw's "`sec`c''" _continue
        }
        di
    }

    di as txt "{hline `tot'}"
    local nstr = strtrim(string(e(N), "%12.0f"))
    di as txt %`pre's "N" _continue
    forvalues c = 1/`ncol' {
        di as res %`cw's "`nstr'" _continue
    }
    di
    if `has_r2' {
        di as txt %`pre's "R-squared" _continue
        forvalues c = 1/`ncol' {
            local r2 .
            if `c' <= `k2' local r2 = `FR2'[1, `c']
            else local r2 = e(r2)
            local r2s ""
            if `r2' < . local r2s = strtrim(string(`r2', "%9.4f"))
            di as res %`cw's "`r2s'" _continue
        }
        di
    }

    // IV diagnostics are reported once per row, in the first statistic cell.
    local diag_shown 0
    capture local diag_v = e(idstat)
    if !_rc & "`diag_v'" != "" & "`diag_v'" != "." {
        local diag_p = ""
        capture local diag_p = e(idp)
        if "`diag_p'" == "" | "`diag_p'" == "." local diag_p ""
        else local diag_p " (" + strtrim(string(`diag_p', "%5.4f")) + ")"
        local diag_lab "Kleibergen-Paap rk LM"
        capture local diag_df = e(iddf)
        if !_rc & "`diag_df'" != "" & "`diag_df'" != "." {
            local diag_lab "Kleibergen-Paap rk LM (df=`diag_df')"
        }
        local diag_val = strtrim(string(`diag_v', "%9.3fc")) + "`diag_p'"
        if !`diag_shown' di as txt "{hline `tot'}"
        di as txt %`pre's "`diag_lab'" _continue
        di as res %`cw's "`diag_val'" _continue
        forvalues c = 2/`ncol' {
            di as txt %`cw's "" _continue
        }
        di
        local diag_shown 1
    }
    capture local diag_v = e(cdf)
    if !_rc & "`diag_v'" != "" & "`diag_v'" != "." {
        local diag_val = strtrim(string(`diag_v', "%9.3fc"))
        if !`diag_shown' di as txt "{hline `tot'}"
        di as txt %`pre's "Cragg-Donald Wald F" _continue
        di as res %`cw's "`diag_val'" _continue
        forvalues c = 2/`ncol' {
            di as txt %`cw's "" _continue
        }
        di
        local diag_shown 1
    }
    capture local diag_v = e(widstat)
    if !_rc & "`diag_v'" != "" & "`diag_v'" != "." {
        local diag_val = strtrim(string(`diag_v', "%9.3fc"))
        if !`diag_shown' di as txt "{hline `tot'}"
        di as txt %`pre's "Kleibergen-Paap rk Wald F" _continue
        di as res %`cw's "`diag_val'" _continue
        forvalues c = 2/`ncol' {
            di as txt %`cw's "" _continue
        }
        di
        local diag_shown 1
    }
    capture local jdf = e(jdf)
    capture local diag_v = e(j)
    if !_rc & "`jdf'" != "" & `jdf' > 0 & "`diag_v'" != "" & "`diag_v'" != "." {
        local diag_p = ""
        capture local diag_p = e(jp)
        if "`diag_p'" == "" | "`diag_p'" == "." local diag_p ""
        else local diag_p " (" + strtrim(string(`diag_p', "%5.4f")) + ")"
        local diag_val = strtrim(string(`diag_v', "%9.3fc")) + "`diag_p'"
        if !`diag_shown' di as txt "{hline `tot'}"
        di as txt %`pre's "Hansen J" _continue
        di as res %`cw's "`diag_val'" _continue
        forvalues c = 2/`ncol' {
            di as txt %`cw's "" _continue
        }
        di
        local diag_shown 1
    }
    capture local diag_v = e(sargan)
    if !_rc & "`diag_v'" != "" & "`diag_v'" != "." {
        local diag_p = ""
        capture local diag_p = e(sarganp)
        if "`diag_p'" == "" | "`diag_p'" == "." local diag_p ""
        else local diag_p " (" + strtrim(string(`diag_p', "%5.4f")) + ")"
        local diag_val = strtrim(string(`diag_v', "%9.3fc")) + "`diag_p'"
        if !`diag_shown' di as txt "{hline `tot'}"
        di as txt %`pre's "Sargan" _continue
        di as res %`cw's "`diag_val'" _continue
        forvalues c = 2/`ncol' {
            di as txt %`cw's "" _continue
        }
        di
        local diag_shown 1
    }
    capture local diag_v = e(arf)
    if !_rc & "`diag_v'" != "" & "`diag_v'" != "." {
        local diag_p = ""
        capture local diag_p = e(arfp)
        if "`diag_p'" == "" | "`diag_p'" == "." local diag_p ""
        else local diag_p " (" + strtrim(string(`diag_p', "%5.4f")) + ")"
        local diag_val = strtrim(string(`diag_v', "%9.3fc")) + "`diag_p'"
        if !`diag_shown' di as txt "{hline `tot'}"
        di as txt %`pre's "Anderson-Rubin Wald F" _continue
        di as res %`cw's "`diag_val'" _continue
        forvalues c = 2/`ncol' {
            di as txt %`cw's "" _continue
        }
        di
        local diag_shown 1
    }
    capture local diag_v = e(sstat)
    if !_rc & "`diag_v'" != "" & "`diag_v'" != "." {
        local diag_p = ""
        capture local diag_p = e(sstatp)
        if "`diag_p'" == "" | "`diag_p'" == "." local diag_p ""
        else local diag_p " (" + strtrim(string(`diag_p', "%5.4f")) + ")"
        local diag_val = strtrim(string(`diag_v', "%9.3fc")) + "`diag_p'"
        if !`diag_shown' di as txt "{hline `tot'}"
        di as txt %`pre's "Stock-Wright S" _continue
        di as res %`cw's "`diag_val'" _continue
        forvalues c = 2/`ncol' {
            di as txt %`cw's "" _continue
        }
        di
        local diag_shown 1
    }
    di as txt "{hline `tot'}"
    di as txt "Notes: `fe_note'. `se_note' * p<0.10, ** p<0.05, *** p<0.01."
end


*===================================================================================*
* Print the first-stage regressions (before the second-stage table).
*===================================================================================*
program define _regfeiv_firststage
    if c(stata_version) >= 19 version 19
    else version 16
    if !c(noisily) exit

    capture confirm matrix regfeiv_fs_b
    if _rc exit

    tempname FB FS FF FP
    matrix `FB' = regfeiv_fs_b
    matrix `FS' = regfeiv_fs_se
    matrix `FF' = regfeiv_fs_F
    matrix `FP' = regfeiv_fs_pr2
    local has_extra 0
    capture confirm matrix regfeiv_fs_rss
    if _rc == 0 {
        local has_extra 1
        tempname FRSS FR2 FR2A FRMSE
        matrix `FRSS' = regfeiv_fs_rss
        matrix `FR2' = regfeiv_fs_r2
        matrix `FR2A' = regfeiv_fs_r2a
        matrix `FRMSE' = regfeiv_fs_rmse
    }

    local k2 = e(k_endog)
    local kz = e(k_exclinst)
    local nobs = e(N)
    local dfri = e(df_first)
    local fsn "`e(fs_names)'"
    local nw : word count `fsn'
    local enl "`e(endog)'"
    local excl "`e(instr)'"
    local touse "e(sample)"
    local dinit = e(df_a_initial)
    if "`dinit'" == "." | `dinit' >= . local dinit = e(df_a)
    local k1 = e(df_w) - e(endog_ct)
    local kwfs = `k1' + `kz'
    local lev = e(level)
    if "`lev'" == "." | `lev' >= . local lev 95
    local crit = invttail(max(`dfri', 1), (100 - `lev')/200)

    di as txt _n "First-stage regressions"
    di as txt "{hline 23}"

    forvalues j = 1/`k2' {
        local en : word `j' of `enl'
        local ff = `FF'[1, `j']
        local pp = `FP'[1, `j']

        di as txt _n "First-stage regression of `en':"
        di
        if "`e(vce)'" == "cluster" {
            di as txt "Statistics robust to heteroskedasticity and clustering on " as res "`e(clustvar)'"
        }
        else if "`e(vce)'" == "robust" {
            di as txt "Statistics robust to heteroskedasticity"
        }
        if "`e(vce)'" == "cluster" {
            di as txt "Number of clusters (" as res "`e(clustvar)'" as txt ") = " ///
                as res %10.0fc e(N_clust1) _col(52) as txt "Number of obs" ///
                _col(68) as txt "= " as res %10.0fc `nobs'
        }
        else {
            di as txt _col(52) "Number of obs" _col(68) as txt "= " as res %10.0fc `nobs'
        }
        if `ff' < . {
            di as txt _col(52) "F(" as res %3.0f `kz' as txt "," as res %5.0f `dfri' ///
                as txt ")" _col(68) as txt "= " as res %10.2f `ff'
            di as txt _col(52) "Prob > F" _col(68) as txt "= " as res %10.4f Ftail(`kz', `dfri', `ff')
        }
        if `has_extra' {
            local rssj = `FRSS'[1, `j']
            local r2w = `FR2'[1, `j']
            quietly summarize `en' if `touse'
            local tssx = r(sd)^2 * (r(N) - 1)
            local r2o .
            if `tssx' > 0 & `rssj' < . local r2o = 1 - `rssj'/`tssx'
            local dfo = max(`nobs' - `dinit' - `kwfs', 1)
            local r2ao .
            if `r2o' < . local r2ao = 1 - (1 - `r2o')*(`nobs' - 1)/`dfo'
            if `r2o' < . di as txt _col(52) "R-squared" _col(68) as txt "= " as res %10.4f `r2o'
            if `r2ao' < . di as txt _col(52) "Adj R-squared" _col(68) as txt "= " as res %10.4f `r2ao'
            if `r2w' < . di as txt _col(52) "Within R-sq." _col(68) as txt "= " as res %10.4f `r2w'
            if `rssj' < . di as txt _col(52) "Root MSE" _col(68) as txt "= " as res %10.4f sqrt(`rssj'/`dfo')
        }
        di as txt "{hline 78}"
        if "`e(vce)'" != "unadjusted" di as txt "             |               Robust"
        di as txt %12s "`en'" as txt " | Coefficient  std. err.      t    P>|t|     [`lev'% conf. interval]"
        di as txt "-------------+----------------------------------------------------------------"
        forvalues a = 1/`nw' {
            local nm : word `a' of `fsn'
            local bb = `FB'[`j', `a']
            local ss = `FS'[`j', `a']
            local tt .
            local pv .
            if `ss' > 0 & `ss' < . {
                local tt = `bb'/`ss'
                local pv = 2*ttail(max(`dfri', 1), abs(`tt'))
            }
            local lo = `bb' - `crit'*`ss'
            local hi = `bb' + `crit'*`ss'
            di as txt %12s "`nm'" as txt " |" as res %11.4f `bb' %11.4f `ss' ///
                %9.4f `tt' %9.4f `pv' %12.4f `lo' %12.4f `hi'
        }
        di as txt "{hline 78}"
        if `ff' < . {
            local ftestlabel "F test of excluded instruments:"
            if `k2' == 1 local ftestlabel "Sanderson-Windmeijer multivariate F test of excluded instruments:"
            di as txt "`ftestlabel'"
            di as txt "  F(" as res %3.0f `kz' as txt "," as res %5.0f `dfri' ///
                as txt ")" _col(22) as txt "= " as res %10.2f `ff'
            di as txt "  Prob > F" _col(22) as txt "= " as res %8.4f Ftail(`kz', `dfri', `ff')
        }
    }

    // ---- summary of first-stage tests ----------------------------------
    di as txt _n "First-stage tests of excluded instruments"
    di as txt "{hline 63}"
    di as txt %12s "Variable" %14s "Partial R2" %12s "F" %7s "df1" %8s "df2" %10s "Prob > F"
    di as txt "{hline 63}"
    forvalues j = 1/`k2' {
        local en : word `j' of `enl'
        local ff = `FF'[1, `j']
        local pr = `FP'[1, `j']
        local pv .
        if `ff' < . local pv = Ftail(`kz', `dfri', `ff')
        di as txt %12s "`en'" as res %14.4f `pr' %12.2f `ff' %7.0f `kz' %8.0f `dfri' %10.4f `pv'
    }
    di as txt "{hline 63}"
    di as txt "Excluded instruments: " as res "`excl'"
    if "`e(vce)'" == "cluster" {
        di as txt "VCE: cluster (" as res "`e(clustvar)'" as txt ")"
    }
    else if "`e(vce)'" == "robust" di as txt "VCE: robust"
    else di as txt "VCE: unadjusted"

    // ---- weak-instrument-robust inference and counts (ivreghdfe) --------
    local arfv = scalar(regfeiv_arf)
    if "`arfv'" != "." & `arfv' < . {
        di as txt _n "Weak-instrument-robust inference"
        di as txt "Tests of joint significance of endogenous regressors B1 in main equation"
        di as txt "Ho: B1=0 and orthogonality conditions are valid"
        di as txt "Anderson-Rubin Wald test" _col(36) "F(" ///
            as res %3.0f scalar(regfeiv_ardf) as txt "," ///
            as res %5.0f scalar(regfeiv_ardfr) as txt ")=" ///
            _col(49) as res %7.2f scalar(regfeiv_arf) ///
            _col(61) as txt "P-val=" as res %6.4f scalar(regfeiv_arfp)
        di as txt "Anderson-Rubin Wald test" _col(36) "Chi-sq(" ///
            as res %3.0f scalar(regfeiv_ardf) as txt ")=" ///
            _col(49) as res %7.2f scalar(regfeiv_archi2) ///
            _col(61) as txt "P-val=" as res %6.4f scalar(regfeiv_archi2p)
        di as txt "Stock-Wright LM S statistic" _col(36) "Chi-sq(" ///
            as res %3.0f scalar(regfeiv_sstatdf) as txt ")=" ///
            _col(49) as res %7.2f scalar(regfeiv_sstat) ///
            _col(61) as txt "P-val=" as res %6.4f scalar(regfeiv_sstatp)
        if "`e(vce)'" == "cluster" {
            di as txt "NB: Underidentification, weak identification and weak-identification-robust"
            di as txt "    test statistics cluster-robust"
        }
        else if "`e(vce)'" == "robust" {
            di as txt "NB: Underidentification, weak identification and weak-identification-robust"
            di as txt "    test statistics robust to heteroskedasticity"
        }
    }
    di
    if "`e(vce)'" == "cluster" {
        di as txt "Number of clusters             N_clust  = " as res %10.0f e(N_clust)
    }
    di as txt "Number of observations               N  = " as res %10.0f e(N)
    di as txt "Number of regressors                 K  = " as res %10.0f e(df_w)
    di as txt "Number of endogenous regressors      K1 = " as res %10.0f e(k_endog)
    local L = e(k_exclinst) + `k1'
    di as txt "Number of instruments                L  = " as res %10.0f `L'
    di as txt "Number of excluded instruments       L1 = " as res %10.0f e(k_exclinst)
    di
end
