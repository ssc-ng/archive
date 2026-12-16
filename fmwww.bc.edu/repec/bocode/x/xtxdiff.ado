*! xtxdiff 1.0.0  15dec2026
*! Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*! X-differencing and the panel fully aggregated estimator (PFAE) of a panel AR(p) with fixed
*! effects (Han, Phillips & Sul 2014, Econometric Theory 30:201-251), and the two-step estimator
*! of a regression with AR(p) errors (Greenaway-McGrevy, Han & Sul 2014, Advances in Econometrics 33).
*
*  Step -> equation map (Han, Phillips & Sul 2014, published version)
*   (13)  y_it - y_is = sum_k rho_k (y_i,t-k - y_i,s+k) + (e_it - e*_is)      X-differenced system
*   (14)  Z_it,s = (y_t-1..y_t-p)' - (y_s+1..y_s+p)',  ytil_it,s = y_it - y_is
*   (15)  PFAE = (sum_i sum_t=p+2..T sum_s=1..t-p-1 Z Z')^-1 sum Z ytil        (default stacking)
*         2010 working paper: t = 2p+2..T, s = 1..t-2p-1                     (option wp)
*   (19)  eta_i = sum_t sum_s Z (ytil - Z'rho);  V = A^-1 (sum_i eta_i eta_i') A^-1   robust
*         Section 5.III: tests with t(n-1) critical values (Hansen 2007)     (option normal: z)
*   (24)  PFAE+ = rho - (1-g)(rho - rho_lsdv - 3/T), g = 5/8 (AR(1), designed for rho = 1)  plus
*   Remark 3: alpha_i = mean of e_it = y_it - sum rho_j y_i,t-j; sigma2_e, sigma2_alpha
*   GHS (2014): step 1 LS residuals v; step 2 PFAE on v; step 3 Cochrane-Orcutt LSDV of
*         y_t - sum rho_j y_t-j on x_t - sum rho_j x_t-j, t > p (eq. 4), or FD-FGLS with the
*         Toeplitz covariance from the Yule-Walker equations (Appendix)         method(co|fgls)

program define xtxdiff, eclass sortpreserve
    version 15.0
    if replay() {
        if ("`e(cmd)'" != "xtxdiff") error 301
        syntax [, Level(cilevel)]
        _xtxd_display, level(`level')
        exit
    }
    syntax varlist(min=1 numeric) [if] [in] [, Lags(integer 1) WP PLUS TDEMean NORMal ///
        METhod(string) ITERate(integer 1) TOLerance(real 1e-8) VCE(string) Level(cilevel) NOTABle ]

    gettoken dep xvars : varlist
    local K : word count `xvars'
    local p = `lags'
    if (`p' < 1) {
        di as err "lags() must be at least 1"
        exit 198
    }
    qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    local delta = r(tdelta)
    if ("`ivar'" == "" | "`ivar'" == "." | "`tvar'" == "" | "`tvar'" == ".") {
        di as err "xtxdiff needs panel data declared with: xtset panelvar timevar"
        exit 459
    }
    if ("`plus'" != "" & (`p' != 1 | `K' > 0)) {
        di as err "plus is available for the pure panel AR(1) only (Han, Phillips & Sul 2014, eq. 24)"
        exit 198
    }
    local method = lower(strtrim("`method'"))
    if ("`method'" == "") local method "co"
    if (!inlist("`method'", "co", "fgls")) {
        di as err "method() must be co or fgls"
        exit 198
    }
    local vce = lower(strtrim("`vce'"))
    if ("`vce'" == "") local vce "conventional"
    if (substr("`vce'", 1, 3) == "rob" | substr("`vce'", 1, 2) == "cl") local vce "robust"
    if (substr("`vce'", 1, 3) == "con" | "`vce'" == "ols") local vce "conventional"
    if (!inlist("`vce'", "conventional", "robust")) {
        di as err "vce() must be conventional or robust"
        exit 198
    }
    if (`iterate' < 1) local iterate = 1

    // stacking: published (t >= p+2, s <= t-p-1) or 2010 working paper (t >= 2p+2, s <= t-2p-1)
    local q = `p' + 1
    local stack "published"
    if ("`wp'" != "") {
        local q = 2 * `p' + 1
        local stack "wp2010"
    }
    local t0 = `q' + 1

    marksample touse
    sort `ivar' `tvar'

    // ---- working copies (optionally demeaned over units at each period)
    local wl ""
    foreach v in `dep' `xvars' {
        tempvar c
        if ("`tdemean'" != "") {
            tempvar mu
            qui bysort `tvar': egen double `mu' = mean(cond(`touse', `v', .))
            qui gen double `c' = `v' - `mu' if `touse'
            drop `mu'
        }
        else qui gen double `c' = `v' if `touse'
        local wl "`wl' `c'"
    }
    sort `ivar' `tvar'
    gettoken yc xc : wl

    tempvar gid tpos
    qui egen long `gid' = group(`ivar') if `touse'
    qui su `tvar' if `touse', meanonly
    qui gen long `tpos' = round((`tvar' - r(min)) / `delta') + 1 if `touse'
    qui su `tpos', meanonly
    local Tmax = r(max)
    if (`Tmax' < `p' + 3) {
        di as err "the PFAE needs T >= p + 3 = " `p' + 3 " periods (Han, Phillips & Sul 2014, Section 3)"
        exit 2001
    }
    local dist = ("`normal'" == "")

    // ---- pure panel AR(p)
    if (`K' == 0) {
        mata: _xtxd_ar("`yc'", "`gid'", "`tpos'", "`touse'", `p', `t0', `q')
        tempname b V LG
        matrix `b' = r(b)
        matrix `V' = r(V)
        matrix `LG' = r(lagest)
        foreach s in N N_g N_it ssr {
            local s_`s' = r(`s')
        }
        local names ""
        forvalues k = 1/`p' {
            if (`k' == 1) local names "`names' L.`dep'"
            else local names "`names' L`k'.`dep'"
        }
        matrix colnames `b' = `names'
        matrix rownames `V' = `names'
        matrix colnames `V' = `names'
        // Remark 3: fixed effects and error variance
        tempvar eh ah eps
        local expr "`yc'"
        forvalues k = 1/`p' {
            local expr "`expr' - `b'[1, `k'] * L`k'.`yc'"
        }
        qui gen double `eh' = `expr' if `touse'
        qui bysort `gid': egen double `ah' = mean(`eh')
        qui gen double `eps' = `eh' - `ah'
        sort `ivar' `tvar'
        qui count if `eps' < .
        local Ne = r(N)
        tempname s2e
        tempvar e2
        qui gen double `e2' = `eps'^2
        qui su `e2', meanonly
        scalar `s2e' = r(sum) / (`Ne' - `s_N_g' - `p')
        tempvar firstu
        qui bysort `gid': gen byte `firstu' = (_n == 1) & `ah' < .
        qui su `ah' if `firstu'
        local s2a = r(Var)
        sort `ivar' `tvar'
        // PFAE+ (AR(1))
        local rplus = .
        local seplus = .
        local rlsdv = .
        if ("`plus'" != "") {
            qui xtreg `yc' L.`yc' if `touse' & `tpos' >= 3, fe
            local rlsdv = _b[L.`yc']
            qui su `tpos' if `touse', meanonly
            tempvar Ti
            qui bysort `gid': gen long `Ti' = _N if `touse'
            qui su `Ti' if `touse', meanonly
            local Tb = r(mean)
            sort `ivar' `tvar'
            local r1 = `b'[1, 1]
            local rplus = `r1' - (1 - 5/8) * (`r1' - `rlsdv' - 3 / `Tb')
            local seplus = sqrt(8.325 / (`s_N_g' * `Tb'^2))
        }
        local N = `s_N'
    }
    else {
        // ---- regression with AR(p) errors: Greenaway-McGrevy, Han & Sul (2014)
        tempname beta bold rho Vr Vb b V
        qui xtreg `yc' `xc' if `touse', fe
        matrix `beta' = e(b)
        matrix `beta' = `beta'[1, 1..`K']
        local conv = 0
        local it = 0
        while (`it' < `iterate') {
            local it = `it' + 1
            matrix `bold' = `beta'
            tempvar vres
            matrix score double `vres' = `beta' if `touse'
            qui replace `vres' = `yc' - `vres' if `touse'
            mata: _xtxd_ar("`vres'", "`gid'", "`tpos'", "`touse'", `p', `t0', `q')
            matrix `rho' = r(b)
            matrix `Vr' = r(V)
            local s_N_g = r(N_g)
            local s_Nr = r(N)
            drop `vres'
            if ("`method'" == "co") {
                local qy "`yc'"
                forvalues k = 1/`p' {
                    local qy "`qy' - `rho'[1, `k'] * L`k'.`yc'"
                }
                tempvar qyv
                qui gen double `qyv' = `qy' if `touse'
                local qxl ""
                local j = 0
                foreach c of local xc {
                    local j = `j' + 1
                    local qx "`c'"
                    forvalues k = 1/`p' {
                        local qx "`qx' - `rho'[1, `k'] * L`k'.`c'"
                    }
                    tempvar qx`j'
                    qui gen double `qx`j'' = `qx' if `touse'
                    local qxl "`qxl' `qx`j''"
                }
                local vopt ""
                if ("`vce'" == "robust") local vopt "vce(cluster `ivar')"
                qui xtreg `qyv' `qxl' if `touse', fe `vopt'
                local N = e(N)
                local df_co = e(df_r)
                matrix `beta' = e(b)
                matrix `beta' = `beta'[1, 1..`K']
                matrix colnames `beta' = `xc'
                matrix `Vb' = e(V)
                matrix `Vb' = `Vb'[1..`K', 1..`K']
                drop `qyv' `qxl'
            }
            else {
                mata: _xtxd_fgls("`yc' `xc'", "`gid'", "`tpos'", "`touse'", st_matrix("`rho'"), `K', ("`vce'" == "robust"))
                matrix `beta' = r(b)
                matrix colnames `beta' = `xc'
                matrix `Vb' = r(V)
                local N = r(N)
            }
            tempname dd
            mata: st_numscalar("`dd'", max(abs(st_matrix("`beta'") - st_matrix("`bold'"))))
            if (`it' > 1 & scalar(`dd') < `tolerance') {
                local conv = 1
                continue, break
            }
        }
        // converged is only defined when iterations were asked for
        if (`iterate' == 1) local conv = .
        // post beta and rho together
        local nb ""
        foreach v of local xvars {
            local nb "`nb' `dep':`v'"
        }
        forvalues k = 1/`p' {
            local nb "`nb' AR:L`k'.e"
        }
        matrix `b' = `beta', `rho'
        local KP = `K' + `p'
        matrix `V' = J(`KP', `KP', 0)
        matrix `V'[1, 1] = `Vb'
        matrix `V'[`K' + 1, `K' + 1] = `Vr'
        matrix colnames `b' = `nb'
        matrix rownames `V' = `nb'
        matrix colnames `V' = `nb'
        local s_N = `N'
    }

    // ---- post
    tempname bb VV
    matrix `bb' = `b'
    matrix `VV' = `V'
    local Ng = `s_N_g'
    qui replace `touse' = 0 if `tpos' >= .
    ereturn post `bb' `VV', esample(`touse') depname(`dep') obs(`s_N')
    ereturn scalar N_g = `Ng'
    ereturn scalar p = `p'
    ereturn scalar K = `K'
    ereturn scalar Tmax = `Tmax'
    ereturn scalar level = `level'
    ereturn scalar df_r = cond(`dist', `Ng' - 1, .)
    if (`K' == 0) {
        ereturn scalar N_pairs = `s_N'
        ereturn scalar N_it = `s_N_it'
        ereturn scalar ssr = `s_ssr'
        ereturn scalar sigma2_e = `s2e'
        ereturn scalar sigma2_alpha = `s2a'
        ereturn matrix lagest = `LG'
        if ("`plus'" != "") {
            ereturn scalar rho_plus = `rplus'
            ereturn scalar se_plus = `seplus'
            ereturn scalar rho_lsdv = `rlsdv'
        }
    }
    else {
        ereturn scalar N_pairs = `s_Nr'
        ereturn scalar iterations = `it'
        ereturn scalar converged = `conv'
        ereturn local method "`method'"
        ereturn local vce "`vce'"
        ereturn local xvars "`xvars'"
        if ("`method'" == "co") ereturn scalar df_co = `df_co'
    }
    ereturn local stacking "`stack'"
    ereturn local dist = cond(`dist', "t", "normal")
    ereturn local tdemean "`tdemean'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local title "X-differencing: panel fully aggregated estimator"
    ereturn local cmdline "xtxdiff `0'"
    ereturn local cmd "xtxdiff"
    if ("`notable'" == "") _xtxd_display, level(`level')
end

program define _xtxd_display
    syntax [, Level(cilevel)]
    local K = e(K)
    local p = e(p)
    local dist "`e(dist)'"
    local df = e(df_r)
    di
    if (`K' == 0) {
        di as txt "{bf:Panel fully aggregated estimator (PFAE), AR(`p')}" _col(52) "Stacked rows    = " as res %10.0fc e(N_pairs)
        di as txt "Han, Phillips & Sul (2014), eq. (15)" _col(52) "Number of units = " as res %10.0fc e(N_g)
        di as txt "Panel: " as res "`e(ivar)'" as txt "   time: " as res "`e(tvar)'" _col(52) as txt "Periods (max)   = " as res %10.0f e(Tmax)
    }
    else {
        di as txt "{bf:Regression with AR(`p') errors, two-step}" _col(53) "Obs (step 3) = " as res %9.0fc e(N)
        local ml "Cochrane-Orcutt LSDV, eq. (4)"
        if ("`e(method)'" == "fgls") local ml "first-difference FGLS (Appendix)"
        di as txt "Greenaway-McGrevy, Han & Sul (2014)" _col(53) "Units        = " as res %9.0fc e(N_g)
        di as txt "Step 3: `ml'" _col(53) "Iterations   = " as res %9.0f e(iterations)
        di as txt "Panel: " as res "`e(ivar)'" as txt "   time: " as res "`e(tvar)'"
    }
    if ("`e(stacking)'" == "wp2010") di as txt "Stacking: 2010 working paper (t >= 2p+2, s <= t-2p-1)"
    if ("`e(tdemean)'" != "") di as txt "Time effects removed by cross-sectional demeaning"
    local crit = invnormal(1 - (1 - `level' / 100) / 2)
    local sl "z"
    if ("`dist'" == "t") {
        local crit = invttail(`df', (1 - `level' / 100) / 2)
        local sl "t"
    }
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local names : colnames `b'
    local eqs : coleq `b'
    di as txt "{hline 14}{c TT}{hline 63}"
    di as txt %13s abbrev("`e(depvar)'", 13) " {c |}" %10s "Coef." %10s "Std. err." %7s "`sl'" %7s "P>|`sl'|" "  [`level'% conf. interval]"
    local j = 0
    local laste ""
    foreach nm of local names {
        local j = `j' + 1
        local eq : word `j' of `eqs'
        if (`K' > 0 & "`eq'" != "`laste'") {
            di as txt "{hline 14}{c +}{hline 63}"
            if ("`eq'" == "AR") di as res %-13s "AR errors" as txt " {c |}  PFAE on the step-1 residuals"
            else di as res %-13s abbrev("`eq'", 13) as txt " {c |}"
            local laste "`eq'"
        }
        else if (`j' == 1) di as txt "{hline 14}{c +}{hline 63}"
        local bb = `b'[1, `j']
        local se = sqrt(`V'[`j', `j'])
        local z = `bb' / `se'
        // beta rows: t(df) of the Cochrane-Orcutt LSDV step, normal after FGLS; AR rows: t(n-1)
        local rdf = `df'
        local rcrit = `crit'
        local rdist "`dist'"
        if (`K' > 0 & "`eq'" != "AR") {
            local rdist "normal"
            local rcrit = invnormal(1 - (1 - `level' / 100) / 2)
            if ("`e(method)'" == "co") {
                local rdist "t"
                local rdf = e(df_co)
                local rcrit = invttail(`rdf', (1 - `level' / 100) / 2)
            }
        }
        if ("`rdist'" == "t") local pv = 2 * ttail(`rdf', abs(`z'))
        else local pv = 2 * normal(-abs(`z'))
        local st ""
        if (`pv' < 0.10) local st "*"
        if (`pv' < 0.05) local st "**"
        if (`pv' < 0.01) local st "***"
        di as txt %13s abbrev("`nm'", 13) " {c |}" as res %10.6f `bb' %10.6f `se' %7.2f `z' %7.3f `pv' %11.6f `bb' - `rcrit' * `se' %11.6f `bb' + `rcrit' * `se' as txt " `st'"
    }
    // long-run AR coefficient and the test of a unit root
    local i0 = `K' + 1
    local i1 = `K' + `p'
    tempname a sv
    matrix `a' = J(1, `K' + `p', 0)
    forvalues j = `i0'/`i1' {
        matrix `a'[1, `j'] = 1
    }
    matrix `sv' = `a' * `V' * `a''
    local slr = 0
    forvalues j = `i0'/`i1' {
        local slr = `slr' + `b'[1, `j']
    }
    local sse = sqrt(`sv'[1, 1])
    local zz = (`slr' - 1) / `sse'
    if ("`dist'" == "t") local pl = ttail(`df', -`zz')
    else local pl = normal(`zz')
    di as txt "{hline 14}{c +}{hline 63}"
    di as txt %13s "sum rho" " {c |}" as res %10.6f `slr' %10.6f `sse' as txt "   unit root `sl' = " as res %7.3f `zz' as txt "  p = " as res %6.4f `pl'
    if (`K' == 0 & e(rho_plus) < .) {
        di as txt %13s "PFAE+ (24)" " {c |}" as res %10.6f e(rho_plus) %10.6f e(se_plus) as txt "   gamma = 5/8; s.e. valid at rho = 1 only"
    }
    di as txt "{hline 14}{c BT}{hline 63}"
    di as txt "unit root: one-sided test of H0: sum rho = 1 against sum rho < 1."
    if (`K' == 0) {
        di as txt "Std. errors: robust, eq. (19), clustered by unit." _c
        if ("`dist'" == "t") di as txt " Inference: t(" as res `df' as txt ")."
        else di as txt " Inference: normal."
        di as txt "Remark 3: sigma2(e) = " as res %9.4f e(sigma2_e) as txt "   var(alpha_i) = " as res %9.4f e(sigma2_alpha)
    }
    else {
        local vn "conventional, as in GHS (2014)"
        if ("`e(vce)'" == "robust") local vn "clustered by unit"
        di as txt "Std. errors: beta `vn';"
        di as txt "AR: robust eq. (19), treating beta as known."
        local arinf "normal"
        if ("`dist'" == "t") local arinf "t(`df')"
        if ("`e(method)'" == "co") di as txt "Inference: beta t(" as res e(df_co) as txt ") from the LSDV step; AR `arinf'."
        else di as txt "Inference: beta normal (FGLS); AR `arinf'."
    }
    di as txt "*** p<0.01, ** p<0.05, * p<0.10."
end

mata:

real matrix _xtxd_ymat(string scalar yv, string scalar gidv, string scalar tposv, string scalar sel)
{
    real matrix D, Y
    real scalar r
    D = st_data(., (gidv, tposv, yv), sel)
    Y = J(max(D[., 1]), max(D[., 2]), .)
    for (r = 1; r <= rows(D); r = r + 1) {
        Y[D[r, 1], D[r, 2]] = D[r, 3]
    }
    return(Y)
}

// accumulate the X-differenced moments over the pairs (t, s), t >= t0, s <= t - q
void _xtxd_acc(real matrix Y, real scalar p, real scalar t0, real scalar q,
               real matrix A, real colvector c, real matrix Ai, real matrix ci,
               real colvector yy, real scalar np, real scalar nit, real matrix GA, real matrix Gc)
{
    real scalar n, T, t, s, j, k, g
    real colvector yt, ok, ytz
    real matrix Z, Zz, F
    real rowvector i1, i2

    n = rows(Y)
    T = cols(Y)
    A = J(p, p, 0)
    c = J(p, 1, 0)
    Ai = J(n, p * p, 0)
    ci = J(n, p, 0)
    yy = J(n, 1, 0)
    np = 0
    F = J(n, T, 0)
    GA = J(T, p * p, 0)
    Gc = J(T, p, 0)
    for (t = t0; t <= T; t = t + 1) {
        for (s = 1; s <= t - q; s = s + 1) {
            yt = Y[., t] - Y[., s]
            if (p > 0) {
                i1 = t :- (1..p)
                i2 = s :+ (1..p)
                Z = Y[., i1] - Y[., i2]
                ok = (rowmissing(Z) :== 0) :& (yt :< .)
            }
            else {
                ok = (yt :< .)
            }
            if (sum(ok) == 0) continue
            ytz = editmissing(yt, 0) :* ok
            yy = yy + ytz :* ytz
            F[., t] = F[., t] :| ok
            np = np + sum(ok)
            if (p > 0) {
                Zz = editmissing(Z, 0) :* ok
                A = A + quadcross(Zz, Zz)
                c = c + quadcross(Zz, ytz)
                ci = ci + Zz :* ytz
                for (j = 1; j <= p; j = j + 1) {
                    for (k = 1; k <= p; k = k + 1) {
                        Ai[., (j - 1) * p + k] = Ai[., (j - 1) * p + k] + Zz[., j] :* Zz[., k]
                    }
                }
                g = t - s
                GA[g, .] = GA[g, .] + rowshape(quadcross(Zz, Zz), 1)
                Gc[g, .] = Gc[g, .] + quadcross(Zz, ytz)'
            }
        }
    }
    nit = sum(F)
}

// PFAE (eq. 15) with the robust variance (eq. 19); results in r()
void _xtxd_ar(string scalar yv, string scalar gidv, string scalar tposv, string scalar sel,
              real scalar p, real scalar t0, real scalar q)
{
    real matrix Y, A, Ai, ci, GA, Gc, eta, Ainv, V, LG, Ag
    real colvector c, yy, rho, act, sol
    real scalar np, nit, n, k, ssr, g, ng, tr, cg

    Y = _xtxd_ymat(yv, gidv, tposv, sel)
    _xtxd_acc(Y, p, t0, q, A, c, Ai, ci, yy, np, nit, GA, Gc)
    if (rank(A) < p) {
        errprintf("the stacked X-differenced regressors are collinear: too few periods for p = %g\n", p)
        exit(2001)
    }
    Ainv = invsym(A)
    rho = Ainv * c
    n = rows(Y)
    eta = J(n, p, 0)
    for (k = 1; k <= p; k = k + 1) {
        eta[., k] = ci[., k] - Ai[|1, (k - 1) * p + 1 \ n, k * p|] * rho
    }
    act = (yy :> 0)
    V = Ainv * quadcross(eta, eta) * Ainv
    V = (V + V') / 2
    ssr = sum(yy) - 2 * rho' * c + rho' * A * rho

    // lag-gap decomposition (eq. 16): estimate of rho_1 from each gap g = t - s, and its weight
    ng = rows(GA)
    LG = J(0, 3, .)
    tr = 0
    for (k = 1; k <= p; k = k + 1) {
        tr = tr + A[k, k]
    }
    for (g = 1; g <= ng; g = g + 1) {
        Ag = rowshape(GA[g, .], p)
        if (trace(Ag) > 0) {
            cg = .
            if (rank(Ag) == p) {
                sol = lusolve(Ag, Gc[g, .]')
                cg = sol[1]
            }
            LG = LG \ (g, cg, trace(Ag) / tr)
        }
    }
    st_matrix("r(b)", rho')
    st_matrix("r(V)", V)
    st_matrix("r(lagest)", LG)
    st_numscalar("r(N)", np)
    st_numscalar("r(N_g)", sum(act))
    st_numscalar("r(N_it)", nit)
    st_numscalar("r(ssr)", ssr)
}

// autocovariances (sigma^2 = 1) of a stationary AR(p) from the Yule-Walker equations
real colvector _xtxd_acov(real rowvector rho, real scalar H)
{
    real scalar p, k, m, j
    real matrix M
    real colvector e, g, gm

    p = cols(rho)
    M = I(p + 1)
    for (k = 0; k <= p; k = k + 1) {
        for (j = 1; j <= p; j = j + 1) {
            m = abs(k - j)
            M[k + 1, m + 1] = M[k + 1, m + 1] - rho[j]
        }
    }
    e = J(p + 1, 1, 0)
    e[1] = 1
    g = lusolve(M, e)
    gm = J(max((H, p + 1)), 1, .)
    gm[|1 \ p + 1|] = g
    for (k = p + 1; k <= H - 1; k = k + 1) {
        gm[k + 1] = 0
        for (j = 1; j <= p; j = j + 1) {
            gm[k + 1] = gm[k + 1] + rho[j] * gm[k + 1 - j]
        }
    }
    return(gm)
}

// first-difference FGLS with AR(p) errors (Greenaway-McGrevy, Han & Sul 2014, Appendix)
void _xtxd_fgls(string scalar vars, string scalar gidv, string scalar tposv, string scalar sel,
                real rowvector rho, real scalar K, real scalar rob)
{
    real matrix D, info, Xi, dX, W, H, G, S, Sg, V, Dm
    real colvector yi, dy, gam, hx, e, ti
    real scalar i, Ti, Tm, N, s2, df

    D = st_data(., (gidv, tposv, tokens(vars)), sel)
    if (sum(rho) >= 1) {
        errprintf("method(fgls) needs stationary AR errors (sum of rho < 1); use method(co)\n")
        exit(498)
    }
    info = panelsetup(D[., 1], 1)
    Tm = max(info[., 2] - info[., 1] :+ 1)
    gam = _xtxd_acov(rho, Tm)
    if (gam[1] <= 0 | hasmissing(gam)) {
        errprintf("the AR(p) error process implied by rho is not stationary; use method(co)\n")
        exit(498)
    }
    H = J(K, K, 0)
    hx = J(K, 1, 0)
    for (i = 1; i <= rows(info); i = i + 1) {
        ti = D[|info[i, 1], 2 \ info[i, 2], 2|]
        Ti = rows(ti)
        if (Ti < 2) continue
        if (ti[Ti] - ti[1] + 1 != Ti) {
            errprintf("method(fgls) needs consecutive periods within each unit (gaps found)\n")
            exit(459)
        }
        yi = D[|info[i, 1], 3 \ info[i, 2], 3|]
        Xi = D[|info[i, 1], 4 \ info[i, 2], 3 + K|]
        Dm = J(Ti - 1, Ti, 0)
        Dm[|1, 2 \ Ti - 1, Ti|] = I(Ti - 1)
        Dm[|1, 1 \ Ti - 1, Ti - 1|] = Dm[|1, 1 \ Ti - 1, Ti - 1|] - I(Ti - 1)
        W = invsym(Dm * Toeplitz(gam[|1 \ Ti|], gam[|1 \ Ti|]') * Dm')
        dy = Dm * yi
        dX = Dm * Xi
        H = H + dX' * W * dX
        hx = hx + dX' * W * dy
    }
    G = invsym(H)
    S = G * hx
    s2 = 0
    N = 0
    Sg = J(K, K, 0)
    for (i = 1; i <= rows(info); i = i + 1) {
        Ti = info[i, 2] - info[i, 1] + 1
        if (Ti < 2) continue
        yi = D[|info[i, 1], 3 \ info[i, 2], 3|]
        Xi = D[|info[i, 1], 4 \ info[i, 2], 3 + K|]
        Dm = J(Ti - 1, Ti, 0)
        Dm[|1, 2 \ Ti - 1, Ti|] = I(Ti - 1)
        Dm[|1, 1 \ Ti - 1, Ti - 1|] = Dm[|1, 1 \ Ti - 1, Ti - 1|] - I(Ti - 1)
        W = invsym(Dm * Toeplitz(gam[|1 \ Ti|], gam[|1 \ Ti|]') * Dm')
        e = Dm * yi - Dm * Xi * S
        s2 = s2 + e' * W * e
        N = N + Ti - 1
        Sg = Sg + (Xi' * Dm' * W * e) * (Xi' * Dm' * W * e)'
    }
    df = N - K
    s2 = s2 / df
    V = s2 * G
    if (rob) V = G * Sg * G
    st_matrix("r(b)", S')
    st_matrix("r(V)", (V + V') / 2)
    st_numscalar("r(N)", N)
    st_numscalar("r(s2)", s2)
}

end
