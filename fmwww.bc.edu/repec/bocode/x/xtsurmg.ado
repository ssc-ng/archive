*! version 1.2.0  27dec2026  Hasraddin Guliyev, hasradding@unec.edu.az
*! Mean group estimators for small panels with common shocks and unit-specific breaks
*! SURMG, F-SURMG, SURMG-EB, SURMG-EB2, CCEMG, F-CCEMG, CCEMG-EB, CCEMG-EB2
program define xtsurmg, eclass sortpreserve
    version 16

    if replay() {
        if `"`e(cmd)'"' != "xtsurmg" {
            error 301
        }
        syntax [, Level(cilevel) FULL]
        local isfull = ("`full'" != "")
        mata: xtsurmg_show(`level', `isfull')
        exit
    }

    local cmdline `"xtsurmg `0'"'

    // ------------------------------------------------------- panel and time variable
    // in refers to the order in which the user sees the data; xtset re-sorts them
    syntax anything [if] [in] [, *]
    tempvar inobs
    quietly generate byte `inobs' = 0
    quietly replace `inobs' = 1 `in'

    capture quietly xtset
    if _rc {
        di as error "data must be xtset with a panel and a time variable"
        exit 459
    }
    local id "`r(panelvar)'"
    local tv "`r(timevar)'"
    local delta = r(tdelta)
    if "`id'" == "" | "`tv'" == "" {
        di as error "data must be xtset with a panel and a time variable"
        exit 459
    }
    if missing(`delta') {
        local delta 1
    }

    // time-series operators need sorted data; sortpreserve restores the order
    sort `id' `tv'

    syntax varlist(min=2 numeric ts) [if] [in] [,               ///
        CCE BREAKs(integer 0) FOURier(string)                   ///
        MAXPairs(integer 2) TRim(real .15)                      ///
        VCE(string) NORMal Level(cilevel)                       ///
        FULL                                                    ///
        BOOTstrap(integer 0) SEED(string)                       ///
        CORr noHeader noTable SMall DFK DFK2 ISUre]

    // ----------------------------------------------------------------- options
    if !inlist(`breaks', 0, 1, 2) {
        di as error "breaks() must be 1 or 2"
        exit 198
    }
    if `trim' <= 0 | `trim' >= .5 {
        di as error "trim() must lie between 0 and 0.5"
        exit 198
    }
    if `maxpairs' < 1 {
        di as error "maxpairs() must be a positive integer"
        exit 198
    }
    if `bootstrap' < 0 {
        di as error "bootstrap() must be a positive integer"
        exit 198
    }
    local sur = ("`cce'" == "")

    local fourier = lower(strtrim(`"`fourier'"'))
    local bic = (`"`fourier'"' == "bic")
    local K 0
    if `bic' {
        if `sur' {
            di as error "fourier(bic) selects the number of pairs for cce only"
            exit 198
        }
    }
    else if `"`fourier'"' != "" {
        capture confirm integer number `fourier'
        if _rc {
            di as error "fourier() must contain a nonnegative integer or bic"
            exit 198
        }
        if `fourier' < 0 {
            di as error "fourier() must contain a nonnegative integer or bic"
            exit 198
        }
        local K = `fourier'
    }
    if `breaks' > 0 & (`K' > 0 | `bic') {
        di as error "options breaks() and fourier() may not be combined"
        exit 198
    }

    local vce = lower(strtrim(`"`vce'"'))
    local mgvce ""
    local survce ""
    if inlist(`"`vce'"', "jackknife", "jack", "jk") {
        local mgvce "jackknife"
    }
    else if `"`vce'"' == "np" {
        local mgvce "np"
    }
    else if inlist(`"`vce'"', "unadjusted", "robust", "r") {
        local survce "`vce'"
    }
    else if `"`vce'"' != "" {
        di as error "vce() must be jackknife, np, robust or unadjusted"
        exit 198
    }
    if "`survce'" != "" & !`sur' {
        di as error "vce(`survce') applies to the equations of the SUR family only"
        exit 198
    }
    if "`mgvce'" == "" {
        local mgvce "np"
    }
    local jack = ("`mgvce'" == "jackknife")

    if `bootstrap' > 0 & !`sur' {
        di as text "note: bootstrap() applies to the SUR family only and is ignored"
        local bootstrap 0
    }
    // these options concern the equations of the units, which full displays
    if `bootstrap' > 0 | "`survce'" != "" | "`small'" != "" {
        local full "full"
    }
    local isfull = ("`full'" != "")

    // ------------------------------------------------------------------ sample
    local in ""
    marksample touse
    quietly replace `touse' = 0 if !`inobs'
    markout `touse' `id' `tv'

    gettoken depvar indepvars : varlist
    local indepvars `indepvars'
    local dup : list dups varlist
    if "`dup'" != "" {
        di as error "variable `dup' is listed more than once"
        exit 198
    }
    local k : word count `indepvars'

    quietly count if `touse'
    local nobs = r(N)
    if `nobs' == 0 {
        error 2000
    }
    tempvar g
    quietly egen long `g' = group(`id') if `touse'
    quietly summarize `g', meanonly
    local N = r(max)
    quietly summarize `tv' if `touse', meanonly
    local T = (r(max) - r(min))/`delta' + 1
    if `N' < 2 {
        di as error "at least 2 units are required"
        exit 498
    }
    if `nobs' != `N'*`T' {
        di as error "the estimation sample is not a balanced panel without gaps"
        di as error "`N' units, `T' periods, `nobs' observations; restrict the sample with if or in"
        exit 459
    }
    if `jack' & `N' < 3 {
        di as error "the jackknife needs at least 3 units"
        exit 498
    }

    if `sur' {
        local df = `T' - (`k' + 1 + 2*`K' + `breaks')
        if `N' > `T' - 1 - 2*`K' {
            di as error "too few periods for the SUR family: N must not exceed T - 1 - 2K"
            di as error "N = `N', T = `T', K = `K'; option cce has no such limit"
            exit 2001
        }
    }
    else {
        local kmax = cond(`bic', `maxpairs', `K')
        local df = `T' - (2*`k' + 2 + 2*`kmax' + `breaks')
    }
    if `df' < 1 {
        di as error "too few periods for the number of coefficients in each unit regression"
        exit 2001
    }

    // -------------------------------------------- double copies, names of units
    local W ""
    foreach v of local varlist {
        tempvar w
        quietly generate double `w' = `v' if `touse'
        local W `W' `w'
    }
    local ulab ""
    forvalues i = 1/`N' {
        quietly summarize `id' if `g' == `i', meanonly
        local val = r(min)
        local lab : label (`id') `val'
        local lab = ustrtoname(`"`lab'"')
        local ulab `ulab' `lab'
    }
    local tfmt : format `tv'
    quietly summarize `tv' if `touse', meanonly
    local tmin = r(min)
    local tmax = r(max)

    tempname b V U SE ST SS REP dates df bicv bs Vs bj np
    tempname m1 m2 m3 m4 m5

    preserve
    quietly keep if `touse'
    sort `g' `tv'

    // -------------------------------------------------------------- CCE family
    if !`sur' {
        if `bic' {
            mata: xtsurmg_khat("`W'", `N', `T', `maxpairs', "`bicv'")
            local K = r(K)
        }
        local est = cond(`K' > 0, "F-CCEMG", "CCEMG")
        if `breaks' > 0 {
            local est = cond(`breaks' == 1, "CCEMG-EB", "CCEMG-EB2")
        }
        local names `U' `SE' `ST' `SS' `REP' `dates' `df'
        mata: xtsurmg_cce("`W'", "`varlist'", "`ulab'", `N', `T', `breaks', `K', `trim', `jack', "`names'")
    }

    // -------------------------------------------------------------- SUR family
    if `sur' {
        local est = cond(`K' > 0, "F-SURMG", "SURMG")
        if `breaks' > 0 {
            local est = cond(`breaks' == 1, "SURMG-EB", "SURMG-EB2")
            mata: xtsurmg_surdates("`W'", `N', `T', `breaks', `trim', "`dates'")
        }
        local S ""
        foreach v of local varlist {
            local s = usubstr(ustrtoname("`v'"), 1, 24)
            local S `S' `s'
        }
        local dup : list dups S
        if "`dup'" != "" {
            local S ""
            forvalues j = 0/`k' {
                local S `S' v`j'
            }
        }
        keep `g' `tv' `W'
        local stubs ""
        forvalues j = 1/`=`k'+1' {
            local w : word `j' of `W'
            local s : word `j' of `S'
            rename `w' `s'_
            local stubs `stubs' `s'_
        }
        quietly reshape wide `stubs', i(`tv') j(`g')
        sort `tv'
        local F ""
        forvalues m = 1/`K' {
            quietly generate double k`m'sin = sin(2*_pi*`m'*_n/`T')
            quietly generate double k`m'cos = cos(2*_pi*`m'*_n/`T')
            local F `F' k`m'sin k`m'cos
        }
        gettoken ys xs : S

        // eq holds equation i, np the number of coefficients of every equation
        local eqs ""
        matrix `np' = J(1, `N', `k' + 1 + 2*`K')
        forvalues i = 1/`N' {
            local rhs ""
            foreach s of local xs {
                local rhs `rhs' `s'_`i'
            }
            local step ""
            forvalues m = 1/`breaks' {
                local p = `dates'[`i', `m']
                if `p' < . {
                    // one step variable per date, named after the last period before the break
                    if "`step_`p''" == "" {
                        local d = `tmin' + (`p' - 1)*`delta'
                        local d : display `tfmt' (`d')
                        local s = usubstr(ustrtoname("after" + strtrim("`d'")), 1, 32)
                        capture confirm new variable `s'
                        if _rc {
                            tempvar s
                        }
                        quietly generate byte `s' = (_n > `p')
                        local step_`p' "`s'"
                    }
                    local step `step' `step_`p''
                    matrix `np'[1, `i'] = `np'[1, `i'] + 1
                }
            }
            local eq`i' "(eq`i': `ys'_`i' = `rhs' `F' `step')"
            local eqs `eqs' `eq`i''
        }
        local suropt `isure' `dfk' `dfk2'
        if `bootstrap' > 0 {
            local sd ""
            if `"`seed'"' != "" {
                local sd "seed(`seed')"
            }
            quietly bootstrap, reps(`bootstrap') `sd': sureg `eqs', `suropt' `small'
        }
        else {
            local suropt1 `suropt' `small'
            if "`survce'" != "" {
                local suropt1 `suropt1' vce(`survce')
            }
            if "`corr'" != "" {
                sureg `eqs', `suropt1' corr noheader notable
            }
            else {
                quietly sureg `eqs', `suropt1'
            }
        }
        local sdf .
        if "`small'" != "" & `bootstrap' == 0 {
            local sdf = e(df_r)
        }
        matrix `bs' = e(b)
        matrix `Vs' = e(V)
        matrix `df' = J(`N', 1, `sdf')
        mata: xtsurmg_surunits("`bs' `Vs' `np'", `k', `K', `breaks', "`U' `SE' `ST' `SS'")

        // the system without unit j; a row stays missing if sureg cannot estimate it
        if `jack' {
            matrix `REP' = J(`N', `k' + 1 + 2*`K', .)
            forvalues j = 1/`N' {
                local eqj ""
                forvalues i = 1/`N' {
                    if `i' != `j' {
                        local eqj `eqj' `eq`i''
                    }
                }
                capture sureg `eqj', `suropt'
                if _rc == 1 {
                    exit 1
                }
                if _rc == 0 {
                    matrix `bj' = e(b)
                    mata: xtsurmg_surrep("`bj' `np'", `j', `k', `K', `breaks', "`REP'")
                }
            }
        }
    }
    restore

    // ------------------------------------------------------------- stored results
    // names: regressors, averages, Fourier terms, constant
    local names `indepvars'
    if !`sur' {
        foreach v of local varlist {
            local s = usubstr(ustrtoname("`v'"), 1, 24)
            local names `names' `s'_avg
        }
    }
    forvalues m = 1/`K' {
        local names `names' k`m'sin k`m'cos
    }
    local steps ""
    forvalues m = 1/`breaks' {
        local steps `steps' step`m'
    }
    local unames `names' `steps' _cons
    local names `names' _cons

    mata: xtsurmg_mg("`U'", "`REP'", `jack', "`ulab'", "`b' `V'")
    matrix colnames `b' = `names'
    matrix colnames `V' = `names'
    matrix rownames `V' = `names'
    local dfr = `N' - 1
    if "`normal'" == "" {
        ereturn post `b' `V', esample(`touse') obs(`nobs') dof(`dfr') depname(`depvar')
    }
    else {
        ereturn post `b' `V', esample(`touse') obs(`nobs') depname(`depvar')
    }

    if `breaks' > 0 {
        mata: xtsurmg_addsteps("`U'", "`ST'", `breaks')
        mata: xtsurmg_addsteps("`SE'", "`SS'", `breaks')
    }
    foreach m in U SE {
        matrix rownames ``m'' = `ulab'
        matrix colnames ``m'' = `unames'
    }
    matrix rownames `df' = `ulab'
    matrix colnames `df' = df
    ereturn matrix units = `U'
    ereturn matrix units_se = `SE'
    ereturn matrix units_df = `df'
    if `jack' {
        matrix rownames `REP' = `ulab'
        matrix colnames `REP' = `names'
        ereturn matrix delete1 = `REP'
    }
    if `breaks' > 0 {
        mata: xtsurmg_dates("`dates'", `tmin', `delta')
        matrix rownames `dates' = `ulab'
        if `breaks' == 1 {
            matrix colnames `dates' = break1
        }
        else {
            matrix colnames `dates' = break1 break2
        }
        ereturn matrix breaks = `dates'
    }
    if `bic' {
        local bnames ""
        forvalues m = 0/`maxpairs' {
            local bnames `bnames' K`m'
        }
        matrix colnames `bicv' = `bnames'
        ereturn matrix bic = `bicv'
    }
    if `sur' {
        ereturn matrix b_sur = `bs'
        ereturn matrix V_sur = `Vs'
    }

    ereturn scalar groups = `N'
    ereturn scalar groups_used = `N'
    ereturn scalar time = `T'
    ereturn scalar pairs = `K'
    ereturn scalar level = `level'
    if `sur' {
        ereturn scalar bootstrap_reps = `bootstrap'
    }
    ereturn local timefmt "`tfmt'"
    ereturn local timevar "`tv'"
    ereturn local panelvar "`id'"
    ereturn local bootstrap = cond(`bootstrap' > 0, "yes", "no")
    ereturn local cce = cond(`sur', "no", "yes")
    ereturn local family = cond(`sur', "SUR", "CCE")
    ereturn local selection = cond(`bic', "bic", "")
    ereturn local crit = cond("`normal'" == "", "t", "z")
    local vcetype "NP"
    if `jack' {
        local vcetype "Jackknife"
    }
    local unitvce ""
    if `sur' & `bootstrap' > 0 {
        local unitvce "Bootstrap"
    }
    else if inlist("`survce'", "robust", "r") {
        local unitvce "Robust"
    }
    ereturn local unitvce "`unitvce'"
    ereturn local vcetype "`vcetype'"
    ereturn local vce "`mgvce'"
    ereturn local indepvars "`indepvars'"
    ereturn local depvar "`depvar'"
    ereturn local estimator "`est'"
    ereturn local title "`est' estimation"
    ereturn local properties "b V"
    ereturn local cmdline `"`cmdline'"'
    ereturn local cmd "xtsurmg"

    // matrices with the names used by version 1
    mata: xtsurmg_legacy("`m1' `m2' `m3' `m4' `m5'")
    forvalues j = 1/5 {
        local n : word `j' of mg_means mg_var mg_se mg_z mg_p
        matrix colnames `m`j'' = `names'
        ereturn matrix `n' = `m`j''
    }

    mata: xtsurmg_show(`level', `isfull')
end


version 16
mata:

// orthonormal basis of the columns of H; dependent columns are dropped
real matrix xtsurmg_basis(real matrix H)
{
    real matrix    Q
    real colvector q
    real scalar    c, j, n

    q = H[., 1]
    Q = q / sqrt(cross(q, q))
    for (c = 2; c <= cols(H); c++) {
        q = H[., c]
        n = sqrt(cross(q, q))
        if (n > 0) {
            q = q / n
            for (j = 1; j <= 2; j++) q = q - Q * cross(Q, q)
            n = sqrt(cross(q, q))
            if (n > 1e-9) Q = Q, (q / n)
        }
    }
    return(Q)
}

real matrix xtsurmg_resid(real matrix Q, real matrix A)
{
    return(A - Q * cross(Q, A))
}

// constant and K Fourier pairs
real matrix xtsurmg_fourier(real scalar T, real scalar K)
{
    real matrix    H
    real colvector t
    real scalar    j

    t = (1::T) / T
    H = J(T, 1, 1)
    for (j = 1; j <= K; j++) H = H, sin((2 * pi() * j) * t), cos((2 * pi() * j) * t)
    return(H)
}

// steps at every date between trim*T and (1-trim)*T
real matrix xtsurmg_steps(real scalar T, real scalar trim)
{
    real matrix S
    real scalar a, b, j

    a = floor(trim * T + .5)
    b = floor((1 - trim) * T + .5)
    S = J(T, b - a + 1, 0)
    for (j = a; j <= b; j++) S[., j - a + 1] = J(j, 1, 0) \ J(T - j, 1, 1)
    return(S)
}

// data of unit i, outcome in column 1
real matrix xtsurmg_block(real matrix D, real scalar T, real scalar i)
{
    return(D[|(i - 1) * T + 1, 1 \ i * T, cols(D)|])
}

// cross-section averages over the units in idx
real matrix xtsurmg_csa(real matrix D, real scalar T, real colvector idx)
{
    real matrix Z
    real scalar i

    Z = J(T, cols(D), 0)
    for (i = 1; i <= rows(idx); i++) Z = Z + xtsurmg_block(D, T, idx[i])
    return(Z / rows(idx))
}

// slopes of y on X after projection on Q; A holds (y, X).
// Missing if a regressor keeps no variation of its own or the regressors are collinear
real rowvector xtsurmg_slopes(real matrix Q, real matrix A)
{
    real matrix    R, M
    real colvector x
    real scalar    j, p

    p = cols(A)
    R = xtsurmg_resid(Q, A)
    M = cross(R, R)
    for (j = 2; j <= p; j++) {
        x = A[., j] :- (sum(A[., j]) / rows(A))
        if (M[j, j] <= 1e-12 * cross(x, x)) return(J(1, p - 1, .))
    }
    R = invsym(M[|2, 2 \ p, p|])
    if (diag0cnt(R) > 0) return(J(1, p - 1, .))
    return((R * M[|2, 1 \ p, 1|])')
}

// slopes of every unit in idx with K Fourier pairs and the cross-section averages
real matrix xtsurmg_pairs(real matrix D, real scalar T, real colvector idx, real scalar K)
{
    real matrix Q, b
    real scalar i

    Q = xtsurmg_basis((xtsurmg_fourier(T, K), xtsurmg_csa(D, T, idx)))
    b = J(rows(idx), cols(D) - 1, .)
    for (i = 1; i <= rows(idx); i++) {
        b[i, .] = xtsurmg_slopes(Q, xtsurmg_block(D, T, idx[i]))
    }
    return(b)
}

// break dates of one unit by least squares: one (m = 1) or up to two chosen by BIC (m = 2).
// A holds (y, X), Q spans the constant and the averages, S holds the steps from period a on
real rowvector xtsurmg_date(real matrix Q, real matrix A, real matrix S, real scalar a,
                            real scalar m)
{
    real matrix    Qx, U, C
    real colvector e, h, d
    real rowvector tau
    real scalar    T, s, u, best1, best2, i1, i2, j2, gain, den, rss, c0, c1, c2

    T   = rows(A)
    tau = J(1, m, .)
    Qx  = xtsurmg_basis((Q, A[|1, 2 \ T, cols(A)|]))
    e   = xtsurmg_resid(Qx, A[., 1])
    U   = xtsurmg_resid(Qx, S)
    C   = cross(U, U)
    h   = cross(U, e)
    d   = diagonal(C)
    rss = cross(e, e)
    best1 = best2 = -1
    i1 = i2 = j2 = 1
    for (s = 1; s <= rows(d); s++) {
        if (d[s] > 1e-8) {
            gain = h[s]^2 / d[s]
            if (gain > best1) {
                best1 = gain
                i1    = s
            }
            if (m == 2) {
                for (u = s + a; u <= rows(d); u++) {
                    den = d[s] * d[u] - C[s, u]^2
                    if (den > 1e-8 * d[s] * d[u]) {
                        gain = (h[s]^2 * d[u] - 2 * h[s] * h[u] * C[s, u] + h[u]^2 * d[s]) / den
                        if (gain > best2) {
                            best2 = gain
                            i2    = s
                            j2    = u
                        }
                    }
                }
            }
        }
    }
    if (best1 < 0) return(tau)
    if (m == 1) {
        tau[1] = a + i1 - 1
        return(tau)
    }
    c0 = T * ln(rss / T)
    c1 = T * ln((rss - best1) / T) + 2 * ln(T)
    c2 = .
    if (best2 >= 0) c2 = T * ln((rss - best2) / T) + 4 * ln(T)
    if (c1 < c0) tau[1] = a + i1 - 1
    if (c2 < min((c0, c1))) {
        tau[1] = a + i2 - 1
        tau[2] = a + j2 - 1
    }
    return(tau)
}

// CCE family: slopes of every unit in idx with the averages and its dated breaks
void xtsurmg_dated(real matrix D, real scalar T, real colvector idx, real scalar m,
                   real scalar trim, real matrix b, real matrix tau)
{
    real matrix Q, S, A, Qx
    real scalar i, j, a

    a   = floor(trim * T + .5)
    Q   = xtsurmg_basis((J(T, 1, 1), xtsurmg_csa(D, T, idx)))
    S   = xtsurmg_steps(T, trim)
    b   = J(rows(idx), cols(D) - 1, .)
    tau = J(rows(idx), m, .)
    for (i = 1; i <= rows(idx); i++) {
        A  = xtsurmg_block(D, T, idx[i])
        tau[i, .] = xtsurmg_date(Q, A, S, a, m)
        Qx = Q
        for (j = 1; j <= m; j++) {
            if (tau[i, j] < .) Qx = xtsurmg_basis((Qx, S[., tau[i, j] - a + 1]))
        }
        b[i, .] = xtsurmg_slopes(Qx, A)
    }
}

// SUR family: break dates from the regression of every unit on a constant and its regressors
void xtsurmg_surdates(string scalar W, real scalar N, real scalar T, real scalar m,
                      real scalar trim, string scalar out)
{
    real matrix D, Q, S, tau
    real scalar i, a

    D   = st_data(., tokens(W))
    a   = floor(trim * T + .5)
    Q   = J(T, 1, 1 / sqrt(T))
    S   = xtsurmg_steps(T, trim)
    tau = J(N, m, .)
    for (i = 1; i <= N; i++) tau[i, .] = xtsurmg_date(Q, xtsurmg_block(D, T, i), S, a, m)
    st_matrix(out, tau)
}

// CCE family: coefficients of the units in idx in the order regressors, averages, Fourier
// terms, constant; ST holds the coefficients of the steps, tau the break dates
void xtsurmg_fit(real matrix D, real scalar T, real colvector idx, real scalar K,
                 real scalar m, real scalar trim, real matrix U, real matrix ST,
                 real matrix tau)
{
    real matrix    A, C, G, H, S
    real colvector y, c
    real scalar    a, i, q

    if (m == 0) {
        U   = xtsurmg_pairs(D, T, idx, K)
        tau = J(rows(idx), 1, .)
    }
    else xtsurmg_dated(D, T, idx, m, trim, U, tau)
    a  = floor(trim * T + .5)
    S  = xtsurmg_steps(T, trim)
    G  = xtsurmg_design(D, T, idx, K)
    q  = cols(G)
    C  = J(rows(idx), q, .)
    ST = J(rows(idx), cols(tau), .)
    for (i = 1; i <= rows(idx); i++) {
        A = xtsurmg_block(D, T, idx[i])
        y = A[., 1] - A[|1, 2 \ T, cols(A)|] * U[i, .]'
        H = G, xtsurmg_unitsteps(S, a, tau[i, .])
        c = qrsolve(H, y)
        C[i, .] = c[|1 \ q|]'
        if (cols(H) > q) ST[|i, 1 \ i, cols(H) - q|] = c[|q + 1 \ cols(H)|]'
    }
    U = U, C
}

// averages over the units in idx, K Fourier pairs, constant
real matrix xtsurmg_design(real matrix D, real scalar T, real colvector idx, real scalar K)
{
    real matrix F, G

    F = xtsurmg_fourier(T, K)
    G = xtsurmg_csa(D, T, idx)
    if (K > 0) G = G, F[|1, 2 \ T, 1 + 2 * K|]
    return((G, F[., 1]))
}

// steps of one unit at the dates in tau
real matrix xtsurmg_unitsteps(real matrix S, real scalar a, real rowvector tau)
{
    real matrix R
    real scalar j

    R = J(rows(S), 0, .)
    for (j = 1; j <= cols(tau); j++) {
        if (tau[j] < .) R = R, S[., tau[j] - a + 1]
    }
    return(R)
}

// least squares standard errors of the coefficients b of y on X
real rowvector xtsurmg_ols(real colvector y, real matrix X, real rowvector b)
{
    real matrix    Z
    real colvector e, x
    real rowvector s
    real scalar    j, p, v

    p = cols(X)
    e = y - X * b'
    v = cross(e, e) / (rows(X) - p)
    s = J(1, p, .)
    for (j = 1; j <= p; j++) {
        Z = select(X, (1..p) :!= j)
        x = xtsurmg_resid(xtsurmg_basis(Z), X[., j])
        if (cross(x, x) > 1e-12 * cross(X[., j], X[., j])) s[j] = sqrt(v / cross(x, x))
    }
    return(s)
}

// stops when a regressor keeps no variation of its own in some unit
void xtsurmg_check(real matrix D, real scalar T, real scalar N, real scalar K,
                   string rowvector vars, string rowvector ulab)
{
    real matrix Q, A, R, M
    real scalar i, j, p

    p = cols(D)
    Q = xtsurmg_basis((xtsurmg_fourier(T, K), xtsurmg_csa(D, T, (1::N))))
    for (i = 1; i <= N; i++) {
        A = xtsurmg_block(D, T, i)
        R = xtsurmg_resid(Q, A)
        A = xtsurmg_resid(J(T, 1, 1 / sqrt(T)), A)
        for (j = 2; j <= p; j++) {
            if (cross(R[., j], R[., j]) <= 1e-12 * cross(A[., j], A[., j])) {
                errprintf("%s has no variation left in unit %s after projection on the\n", vars[j], ulab[i])
                errprintf("cross-section averages and the Fourier terms\n")
                exit(498)
            }
        }
        M = cross(R, R)
        if (diag0cnt(invsym(M[|2, 2 \ p, p|])) > 0) {
            errprintf("the regressors are collinear in unit %s after projection on the\n", ulab[i])
            errprintf("cross-section averages and the Fourier terms\n")
            exit(498)
        }
    }
}

// CCE family: unit estimates with standard errors, estimates without one unit, break dates
void xtsurmg_cce(string scalar W, string scalar varlist, string scalar labels,
                 real scalar N, real scalar T, real scalar m, real scalar K,
                 real scalar trim, real scalar jack, string scalar names)
{
    real matrix      D, U, ST, SE, SS, V, REP, A, X, S, tau, tj, vj
    real colvector   all, df
    real rowvector   s, g
    real scalar      a, i, j, q
    string rowvector nm

    D   = st_data(., tokens(W))
    nm  = tokens(names)
    all = (1::N)
    U   = ST = V = tau = tj = vj = J(0, 0, .)
    xtsurmg_check(D, T, N, K, tokens(varlist), tokens(labels))
    xtsurmg_fit(D, T, all, K, m, trim, U, ST, tau)

    // regression of every unit, given its break dates
    q  = cols(U)
    a  = floor(trim * T + .5)
    S  = xtsurmg_steps(T, trim)
    SE = J(N, q, .)
    SS = J(N, cols(ST), .)
    df = J(N, 1, .)
    for (i = 1; i <= N; i++) {
        A = xtsurmg_block(D, T, i)
        X = A[|1, 2 \ T, cols(A)|], xtsurmg_design(D, T, all, K), xtsurmg_unitsteps(S, a, tau[i, .])
        j = cols(X) - q
        g = U[i, .]
        if (j > 0) g = g, ST[|i, 1 \ i, j|]
        s = xtsurmg_ols(A[., 1], X, g)
        SE[i, .] = s[|1, 1 \ 1, q|]
        if (j > 0) SS[|i, 1 \ i, j|] = s[|1, q + 1 \ 1, q + j|]
        df[i] = T - cols(X)
    }
    st_matrix(nm[1], U)
    st_matrix(nm[2], SE)
    st_matrix(nm[3], ST)
    st_matrix(nm[4], SS)
    st_matrix(nm[6], tau)
    st_matrix(nm[7], df)
    if (jack) {
        REP = J(N, q, .)
        for (j = 1; j <= N; j++) {
            xtsurmg_fit(D, T, select(all, all :!= j), K, m, trim, V, vj, tj)
            // colsum() skips missing values: a replicate that is not identified stays missing
            if (!hasmissing(V)) REP[j, .] = colsum(V) / (N - 1)
        }
        st_matrix(nm[5], REP)
    }
}

// SUR family: splits a vector x with one entry per coefficient of the system into U (regressors,
// Fourier terms, constant) and ST (steps). c holds the number of coefficients of every equation,
// unit skip is not in the system
void xtsurmg_surparse(real rowvector x, real rowvector c, real scalar skip, real scalar k,
                      real scalar K, real scalar m, real matrix U, real matrix ST)
{
    real scalar i, n, pos, q, s

    n  = cols(c) - (skip > 0)
    q  = k + 2 * K
    U  = J(n, q + 1, .)
    ST = J(n, max((m, 1)), .)
    n  = pos = 0
    for (i = 1; i <= cols(c); i++) {
        if (i != skip) {
            n = n + 1
            s = c[i] - q - 1
            U[n, .] = x[|1, pos + 1 \ 1, pos + q|], x[pos + c[i]]
            if (s > 0) ST[|n, 1 \ n, s|] = x[|1, pos + q + 1 \ 1, pos + q + s|]
            pos = pos + c[i]
        }
    }
}

// 1 if sureg has estimated all n coefficients
real scalar xtsurmg_surok(real rowvector b, real scalar n)
{
    if (cols(b) != n) return(0)
    return(!hasmissing(b) & sum(b :== 0) == 0)
}

void xtsurmg_surunits(string scalar src, real scalar k, real scalar K, real scalar m,
                      string scalar out)
{
    real matrix      U, ST
    real rowvector   b, c
    string rowvector nm

    nm = tokens(src)
    b  = st_matrix(nm[1])
    c  = st_matrix(nm[3])
    if (!xtsurmg_surok(b, sum(c))) {
        errprintf("sureg omitted a regressor; check the regressors for collinearity\n")
        exit(498)
    }
    U  = ST = J(0, 0, .)
    xtsurmg_surparse(b, c, 0, k, K, m, U, ST)
    b  = sqrt(diagonal(st_matrix(nm[2])))'
    nm = tokens(out)
    st_matrix(nm[1], U)
    st_matrix(nm[3], ST)
    xtsurmg_surparse(b, c, 0, k, K, m, U, ST)
    st_matrix(nm[2], U)
    st_matrix(nm[4], ST)
}

// means over the units of the system without unit j, written to row j
void xtsurmg_surrep(string scalar src, real scalar j, real scalar k, real scalar K,
                    real scalar m, string scalar out)
{
    real matrix      U, ST, R
    real rowvector   b, c
    string rowvector nm

    nm = tokens(src)
    b  = st_matrix(nm[1])
    c  = st_matrix(nm[2])
    if (xtsurmg_surok(b, sum(c) - c[j])) {
        U = ST = J(0, 0, .)
        xtsurmg_surparse(b, c, j, k, K, m, U, ST)
        R = st_matrix(out)
        R[j, .] = colsum(U) / rows(U)
        st_matrix(out, R)
    }
}

// mean group estimate and its variance: NP or jackknife
void xtsurmg_mg(string scalar Un, string scalar Rn, real scalar jack, string scalar labels,
                string scalar names)
{
    real matrix      U, R
    real scalar      N, j
    string rowvector nm, lab

    nm  = tokens(names)
    lab = tokens(labels)
    U   = st_matrix(Un)
    N   = rows(U)
    if (hasmissing(U)) {
        errprintf("the slopes are not identified in every unit\n")
        exit(498)
    }
    st_matrix(nm[1], colsum(U) / N)
    if (!jack) {
        U = U :- (colsum(U) / N)
        st_matrix(nm[2], cross(U, U) / (N * (N - 1)))
    }
    else {
        R = st_matrix(Rn)
        for (j = 1; j <= N; j++) {
            if (hasmissing(R[j, .])) {
                errprintf("the jackknife cannot be computed: the slopes are not identified without unit %s\n", lab[j])
                exit(498)
            }
        }
        R = R :- (colsum(R) / N)
        st_matrix(nm[2], cross(R, R) * ((N - 1) / N))
    }
}

// inserts the steps before the constant
void xtsurmg_addsteps(string scalar Un, string scalar Sn, real scalar m)
{
    real matrix U, S
    real scalar q

    U = st_matrix(Un)
    S = st_matrix(Sn)
    q = cols(U)
    st_matrix(Un, (U[|1, 1 \ rows(U), q - 1|], S[|1, 1 \ rows(U), m|], U[., q]))
}

// periods to dates of the time variable (last period before the break)
void xtsurmg_dates(string scalar name, real scalar tmin, real scalar delta)
{
    st_matrix(name, tmin :+ (st_matrix(name) :- 1) * delta)
}

// pooled information criterion for K = 0, ..., Kmax
real rowvector xtsurmg_bic(real matrix D, real scalar T, real scalar N, real scalar Kmax)
{
    real matrix    Z, F, A, Q
    real colvector e
    real rowvector c
    real scalar    i, K, k

    k = cols(D) - 1
    Z = xtsurmg_csa(D, T, (1::N))
    c = J(1, Kmax + 1, 0)
    for (K = 0; K <= Kmax; K++) {
        F = xtsurmg_fourier(T, K), Z
        for (i = 1; i <= N; i++) {
            A = xtsurmg_block(D, T, i)
            Q = xtsurmg_basis((F, A[|1, 2 \ T, k + 1|]))
            e = xtsurmg_resid(Q, A[., 1])
            c[K + 1] = c[K + 1] + T * ln(cross(e, e) / T) + (2 * k + 2 + 2 * K) * ln(T)
        }
    }
    return(c)
}

void xtsurmg_khat(string scalar W, real scalar N, real scalar T, real scalar Kmax,
                  string scalar out)
{
    real rowvector c
    real scalar    K, j

    c = xtsurmg_bic(st_data(., tokens(W)), T, N, Kmax)
    K = 0
    for (j = 1; j <= Kmax; j++) {
        if (c[j + 1] < c[K + 1]) K = j
    }
    st_matrix(out, c)
    st_rclear()
    st_numscalar("r(K)", K)
}

// mean, variance, standard error, statistic and p-value as in version 1
void xtsurmg_legacy(string scalar names)
{
    real rowvector   b, v, s, z, p
    real scalar      j, N
    string rowvector nm

    nm = tokens(names)
    N  = st_numscalar("e(groups)")
    b  = st_matrix("e(b)")
    v  = diagonal(st_matrix("e(V)"))'
    s  = sqrt(v)
    z  = b :/ s
    p  = J(1, cols(b), .)
    for (j = 1; j <= cols(b); j++) p[j] = xtsurmg_p(z[j], N)
    st_matrix(nm[1], b)
    st_matrix(nm[2], v)
    st_matrix(nm[3], s)
    st_matrix(nm[4], z)
    st_matrix(nm[5], p)
}

real scalar xtsurmg_p(real scalar z, real scalar N)
{
    if (st_global("e(crit)") == "z") return(2 * normal(-abs(z)))
    return(2 * ttail(N - 1, abs(z)))
}

// ---------------------------------------------------------------------- display
// one format per table: four decimals unless the numbers are too large or too small for them
string scalar xtsurmg_format(real matrix A, real rowvector s)
{
    if (max(abs(A)) < 1000 & min(s) >= .0005) return("%9.4f")
    return("%9.0g")
}

// coefficient table in the layout of Stata. df is missing for the normal distribution, type is
// printed above the standard errors, a line is drawn after the first cut rows
void xtsurmg_table(string scalar dep, string rowvector x, real rowvector b, real rowvector s,
                   real scalar df, real scalar level, string scalar type, real scalar cut)
{
    real rowvector lo, hi
    real scalar    j, p, q
    string scalar  f, z, h

    z = "t"
    if (df >= .) z = "z"
    if (df < .) q = invttail(df, (100 - level) / 200)
    else        q = invnormal(1 - (100 - level) / 200)
    lo = b - q * s
    hi = b + q * s
    f  = xtsurmg_format((b, s, lo, hi), s)

    printf("{txt}{hline 13}{c TT}{hline 64}\n")
    if (type != "") {
        h = type
        for (j = 1; j <= floor((9 - strlen(type)) / 2); j++) h = h + " "
        printf("{txt}%12s {c |}%23s\n", "", h)
    }
    h = sprintf("[%g%% conf. interval]", level)
    printf("{txt}%12s {c |} Coefficient  std. err.      %s    P>|%s|%25s\n", abbrev(dep, 12), z, z, h)
    printf("{txt}{hline 13}{c +}{hline 64}\n")
    for (j = 1; j <= cols(b); j++) {
        if (df < .) p = 2 * ttail(df, abs(b[j] / s[j]))
        else        p = 2 * normal(-abs(b[j] / s[j]))
        printf("{txt}%12s {c |}{res}  " + f + "  " + f, abbrev(x[j], 12), b[j], s[j])
        printf(" %8.2f   %5.3f    " + f + "   " + f + "\n", b[j] / s[j], p, lo[j], hi[j])
        if (j == cut & cut < cols(b)) printf("{txt}{hline 13}{c +}{hline 64}\n")
    }
    printf("{txt}{hline 13}{c BT}{hline 64}\n")
}

string scalar xtsurmg_unitname(string scalar s)
{
    return(strtrim(subinstr(s, "_", " ")))
}

void xtsurmg_show(real scalar level, real scalar full)
{
    real rowvector   b, s
    real scalar      N, K, k, df
    string rowvector x
    string scalar    est, tit, how, dep, l

    N   = st_numscalar("e(groups)")
    K   = st_numscalar("e(pairs)")
    est = st_global("e(estimator)")
    dep = st_global("e(depvar)")
    b   = st_matrix("e(b)")
    s   = sqrt(diagonal(st_matrix("e(V)")))'
    x   = st_matrixcolstripe("e(b)")[., 2]'
    k   = cols(tokens(st_global("e(indepvars)")))
    df  = .
    if (st_global("e(crit)") == "t") df = N - 1

    tit = st_global("e(family)") + " mean group estimation"
    if (K > 0) tit = "Fourier " + tit
    if (st_matrix("e(breaks)") != J(0, 0, .)) {
        if (cols(st_matrix("e(breaks)")) == 1) tit = tit + ", one dated break per unit"
        else                                   tit = tit + ", up to two dated breaks per unit"
    }
    how = "nonparametric (NP) standard errors"
    if (st_global("e(vce)") == "jackknife") how = "jackknife standard errors, one unit deleted at a time"
    l = strofreal(K)
    if (st_global("e(selection)") == "bic") l = l + " (chosen by the BIC)"

    printf("\n{txt}%s (%s)\n\n", tit, est)
    printf("{txt}Panel variable: {res}%-32s{txt}Number of obs     = {res}%10.0f\n", st_global("e(panelvar)"), st_numscalar("e(N)"))
    printf("{txt}Time variable:  {res}%-32s{txt}Number of units   = {res}%10.0f\n", st_global("e(timevar)"), N)
    printf("{txt}Fourier pairs:  {res}%-32s{txt}Number of periods = {res}%10.0f\n", l, st_numscalar("e(time)"))
    printf("{txt}Inference:      {res}%s\n", how)

    printf("\n{txt}Mean group estimates\n")
    xtsurmg_table(dep, x, b, s, df, level, st_global("e(vcetype)"), k)
    if (st_global("e(family)") == "CCE") printf("{txt}Names ending in _avg: cross-section averages\n")
    if (K > 0) printf("{txt}k#sin, k#cos: sine and cosine terms of Fourier pair #\n")
    if (st_global("e(family)") == "CCE" & st_global("e(vce)") == "np") printf("{txt}With few units, vce(jackknife) is recommended for the CCE family\n")

    if (st_matrix("e(breaks)") != J(0, 0, .)) xtsurmg_showbreaks()
    if (full) xtsurmg_showunits(level, dep, k)
}

void xtsurmg_showbreaks()
{
    real matrix      tau
    real scalar      i, j
    string colvector u
    string scalar    s, l

    tau = st_matrix("e(breaks)")
    u   = st_matrixrowstripe("e(breaks)")[., 2]
    printf("\n{txt}Break dates (last period before the break)\n")
    printf("{txt}{hline 25}{c TT}{hline 52}\n")
    l = "First break"
    if (cols(tau) == 1) l = "Break"
    printf("{txt}%24s {c |}%14s", "Unit", l)
    if (cols(tau) == 2) printf("%16s", "Second break")
    printf("\n{txt}{hline 25}{c +}{hline 52}\n")
    for (i = 1; i <= rows(tau); i++) {
        printf("{txt}%24s {c |}{res}", abbrev(xtsurmg_unitname(u[i]), 24))
        for (j = 1; j <= cols(tau); j++) {
            s = "none"
            if (tau[i, j] < .) s = strtrim(strofreal(tau[i, j], st_global("e(timefmt)")))
            if (j == 1) printf("%14s", s)
            else        printf("%16s", s)
        }
        printf("\n")
    }
    printf("{txt}{hline 25}{c BT}{hline 52}\n")
}

// regression of every unit
void xtsurmg_showunits(real scalar level, string scalar dep, real scalar k)
{
    real matrix      U, S, tau, df
    real rowvector   keep
    real scalar      i, j, m, q
    string rowvector x, y
    string colvector u

    U   = st_matrix("e(units)")
    S   = st_matrix("e(units_se)")
    df  = st_matrix("e(units_df)")
    tau = st_matrix("e(breaks)")
    u   = st_matrixrowstripe("e(units)")[., 2]
    x   = st_matrixcolstripe("e(units)")[., 2]'
    m   = cols(tau)
    q   = cols(U) - m - 1
    printf("\n{txt}Individual results\n")
    if (st_global("e(family)") == "SUR") printf("{txt}Equations of the SUR system")
    else                                 printf("{txt}Least squares regression of every unit")
    if (m > 0) printf(", given the break dates")
    printf("\n")
    for (i = 1; i <= rows(U); i++) {
        y    = x
        keep = J(1, cols(U), 1)
        for (j = 1; j <= m; j++) {
            keep[q + j] = (tau[i, j] < .)
            y[q + j]    = "after " + strtrim(strofreal(tau[i, j], st_global("e(timefmt)")))
        }
        printf("\n{txt}Unit: {res}%s\n", xtsurmg_unitname(u[i]))
        xtsurmg_table(dep, select(y, keep), select(U[i, .], keep), select(S[i, .], keep), df[i, 1], level, st_global("e(unitvce)"), k)
    }
}
end
