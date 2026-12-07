*! orgame version 1.1.2  02dec2026
*! Game theory for two-player matrix games: saddle points, dominance,
*! mixed strategies by linear programming, 2x2 algebraic and graphical
*! solutions, and Nash equilibria of bimatrix games by support enumeration
*! or the Lemke-Howson algorithm.
*! Author: Dr. Yusuf Toyin Yusuf, Department of Economics and Development
*!         Studies, Kwara State University, Malete, Nigeria
*!         yusuf.yusuf@kwasu.edu.ng

program define orgame, rclass
    version 15.0
    local cmdline `"orgame `0'"'
    syntax [varlist(numeric default=none)] [if] [in] [,          ///
        Matrix(name) BMatrix(name) BVars(varlist numeric)        ///
        ROWid(varname)                                           ///
        RLabels(string) CLabels(string)                          ///
        RPlayer(string) CPlayer(string)                          ///
        DOMinance(string) METhod(string) STEPS TABleau GRaph     ///
        MAXENUM(real 1000000) LHSTarts(integer 0)                ///
        LHMAXPiv(integer 0) LHTIme(real 60)                      ///
        MAXNE(integer 1000) MAXITer(integer 0)                   ///
        MAXDisplay(integer 30) TOLerance(real 1e-9)              ///
        SAVing(string) Format(string) * ]

    local graphopts `options'

    * ------------------------------------------------------ checks
    if "`varlist'" == "" & "`matrix'" == "" {
        di as err "specify a payoff matrix with {bf:matrix()} or a {it:varlist}"
        exit 198
    }
    if "`varlist'" != "" & "`matrix'" != "" {
        di as err "specify either a {it:varlist} or {bf:matrix()}, not both"
        exit 198
    }
    if "`bmatrix'" != "" & "`bvars'" != "" {
        di as err "specify either {bf:bmatrix()} or {bf:bvars()}, not both"
        exit 198
    }
    if "`varlist'" == "" & ("`bvars'" != "" | "`rowid'" != "") {
        di as err "{bf:bvars()} and {bf:rowid()} require a {it:varlist}"
        exit 198
    }
    if "`varlist'" != "" & "`bmatrix'" != "" {
        di as err "with a {it:varlist} give the column player's payoffs in {bf:bvars()}"
        exit 198
    }
    if "`format'" == "" local format "%9.4f"
    capture confirm format `format'
    if _rc {
        di as err "invalid format(): `format'"
        exit 198
    }
    if "`rplayer'" == "" local rplayer "Row player"
    if "`cplayer'" == "" local cplayer "Column player"
    if `tolerance' <= 0 | `tolerance' >= 1e-2 {
        di as err "tolerance() must lie in (0, 0.01)"
        exit 198
    }
    if `maxenum' < 1 | `maxne' < 1 | `maxdisplay' < 1 | `lhstarts' < 0 | `maxiter' < 0 | `lhmaxpiv' < 0 | `lhtime' < 0 {
        di as err "maxenum(), maxne(), maxdisplay(), lhstarts(), lhmaxpiv(), lhtime() and maxiter() must be positive"
        exit 198
    }
    local bimatrix = ("`bmatrix'" != "" | "`bvars'" != "")

    local dominance = lower(trim("`dominance'"))
    if "`dominance'" == "" local dominance "auto"
    if !inlist("`dominance'", "auto", "weak", "strict", "none") {
        di as err "dominance() must be {bf:auto}, {bf:weak}, {bf:strict} or {bf:none}"
        exit 198
    }
    local method = lower(trim("`method'"))
    if "`method'" == "" local method "auto"
    if !inlist("`method'", "auto", "enum", "lh", "both") {
        di as err "method() must be {bf:auto}, {bf:enum}, {bf:lh} or {bf:both}"
        exit 198
    }
    if `bimatrix' == 0 & "`method'" != "auto" {
        di as txt "(method() applies to bimatrix games only; ignored)"
    }

    * saving(filename [, replace])
    local savefile
    local savereplace
    if `"`saving'"' != "" {
        gettoken savefile saveopts : saving, parse(",")
        local savefile `savefile'
        gettoken comma saveopts : saveopts, parse(",")
        local saveopts = strtrim(`"`saveopts'"')
        if `"`saveopts'"' == "replace" local savereplace replace
        else if `"`saveopts'"' != "" {
            di as err "saving(): the only option allowed is {bf:replace}"
            exit 198
        }
        if `"`savefile'"' == "" {
            di as err "saving(): a file name is required"
            exit 198
        }
    }

    * ------------------------------------------------------ data
    local source "matrix"
    tempvar touse
    if "`varlist'" != "" {
        local source "data"
        marksample touse
        if "`bvars'" != "" {
            markout `touse' `bvars'
            if `: word count `bvars'' != `: word count `varlist'' {
                di as err "bvars() must contain as many variables as the {it:varlist}"
                exit 198
            }
        }
        quietly count if `touse'
        if r(N) == 0 error 2000
        if r(N) == 1 & `: word count `varlist'' == 1 {
            di as err "a game needs at least two strategies for one of the players"
            exit 2001
        }
    }
    else {
        capture confirm matrix `matrix'
        if _rc {
            di as err "matrix `matrix' not found"
            exit 111
        }
        if "`bmatrix'" != "" {
            capture confirm matrix `bmatrix'
            if _rc {
                di as err "matrix `bmatrix' not found"
                exit 111
            }
        }
    }

    * largest matrix that may be posted in r() in this Stata
    if c(stata_version) < 16 local maxmat = c(matsize)
    else                     local maxmat = 65534

    * ------------------------------------------------------ solve
    tempname X Y V RED NE MAXI MINI SADDLE PSTAR NNE NPURE REG NR NC
    local showsteps = ("`steps'" != "")
    local showtab   = ("`tableau'" != "")
    mata: _orgm_entry()

    * ------------------------------------------------------ graph
    if !`bimatrix' & "`graph'" != "" {
        if scalar(`SADDLE') == 1 {
            di as txt _n "(graph not drawn: the game has a saddle point)"
        }
        else {
            capture confirm matrix `RED'
            if _rc {
                di as txt _n "(graph not drawn: reduced game too large to post)"
            }
            else {
                local nr = rowsof(`RED')
                local nc = colsof(`RED')
                if (`nr' == 2 | `nc' == 2) & `nr' > 1 & `nc' > 1 {
                    _orgm_graph `RED' `=scalar(`V')' `=scalar(`PSTAR')' ///
                        `"`rplayer'"' `"`cplayer'"' `"`graphopts'"'
                }
                else {
                    di as txt _n "(graph not drawn: the graphical method needs a reduced game of size 2 x n or m x 2)"
                }
            }
        }
    }
    else if `bimatrix' & "`graph'" != "" {
        di as txt _n "(graph() is available for zero-sum games only)"
    }

    * ------------------------------------------------------ saving
    if `"`savefile'"' != "" {
        preserve
        quietly {
            clear
            mata: _orgm_save()
            label data "orgame results"
            save `"`savefile'"', `savereplace'
        }
        restore
        di as txt `"(results saved to `savefile')"'
    }

    * ------------------------------------------------------ returns
    if !`bimatrix' {
        return scalar value   = scalar(`V')
        return scalar maximin = scalar(`MAXI')
        return scalar minimax = scalar(`MINI')
        return scalar saddle  = scalar(`SADDLE')
        foreach M in X Y RED {
            capture confirm matrix ``M''
            if !_rc {
                local rn = cond("`M'" == "X", "x", cond("`M'" == "Y", "y", "reduced"))
                return matrix `rn' = ``M'', copy
            }
        }
        return local type "zero-sum"
    }
    else {
        return scalar n_ne      = scalar(`NNE')
        return scalar n_pure    = scalar(`NPURE')
        return scalar maxregret = scalar(`REG')
        capture confirm matrix `NE'
        if !_rc return matrix ne = `NE', copy
        capture confirm matrix `RED'
        if !_rc return matrix reduced = `RED', copy
        return local type   "bimatrix"
        return local method "`method_used'"
    }
    return scalar rows = scalar(`NR')
    return scalar cols = scalar(`NC')
    return local dominance "`dominance_used'"
    return local source    "`source'"
    return local version "1.1.2"
    return local cmdline   `"`cmdline'"'
end

* ---------------------------------------------------------------------------
* graphical method for 2 x n and m x 2 zero-sum games
program define _orgm_graph
    version 15.0
    args R v pstar rplayer cplayer gopts
    local nr = rowsof(`R')
    local nc = colsof(`R')
    local rn : rownames `R'
    local cn : colnames `R'
    preserve
    quietly {
        clear
        set obs 401
        gen double p = (_n - 1)/400
        local plots
        local leg
        if `nr' == 2 {
            forvalues j = 1/`nc' {
                gen double g`j' = p*`R'[1,`j'] + (1-p)*`R'[2,`j']
                local plots `plots' (line g`j' p, lwidth(medthin))
                local lab : word `j' of `cn'
                local leg `leg' `j' `"`lab'"'
            }
            egen double env = rowmin(g1-g`nc')
            local r1 : word 1 of `rn'
            local xt `"Probability that `rplayer' plays `r1'"'
            local et "Lower envelope (maximised)"
            local k = `nc'
        }
        else {
            forvalues i = 1/`nr' {
                gen double g`i' = p*`R'[`i',1] + (1-p)*`R'[`i',2]
                local plots `plots' (line g`i' p, lwidth(medthin))
                local lab : word `i' of `rn'
                local leg `leg' `i' `"`lab'"'
            }
            egen double env = rowmax(g1-g`nr')
            local c1 : word 1 of `cn'
            local xt `"Probability that `cplayer' plays `c1'"'
            local et "Upper envelope (minimised)"
            local k = `nr'
        }
    }
    if `k' > 12 local legopt "legend(off)"
    else {
        local k1 = `k' + 1
        local k2 = `k' + 2
        local legopt `"legend(order(`leg' `k1' "`et'" `k2' "Optimum") rows(2) size(small))"'
    }
    local vt : di %9.4f `v'
    local pt : di %6.4f `pstar'
    twoway `plots'                                                   ///
        (line env p, lwidth(thick) lcolor(black))                    ///
        (scatteri `v' `pstar', msymbol(D) msize(large) mcolor(red)), ///
        `legopt'                                                     ///
        xtitle(`"`xt'"') ytitle("Expected payoff")                    ///
        title("Graphical solution of the game")                      ///
        note("Value of the game = `=trim("`vt'")'; optimal probability = `=trim("`pt'")'") ///
        `gopts'
    restore
end

* ---------------------------------------------------------------------------
version 15.0
mata:

// ===================================================================
// Shared linear-programming core (two-phase primal simplex, dense,
// vectorised). Written for Mata under version 15 control; uses only
// documented Mata functions so that it runs unchanged in later releases.
// ===================================================================

// ---------------------------------------------------------------- utilities
// indices of the nonzero elements of v, always returned as a column vector
// (selectindex() returns a row or column depending on the shape of v, and
// an empty result of the wrong shape breaks conformability)
real colvector _orgm_sel(real vector v)
{
    real vector k
    if (length(v) == 0) return(J(0, 1, .))
    k = selectindex(v)
    if (length(k) == 0) return(J(0, 1, .))
    return(colshape(k, 1))
}

// widen a %w.df format so that the largest value in M prints in fixed notation
string scalar _orgm_fmtw(real matrix M, string scalar fmt)
{
    real scalar w, d, mx, need
    string scalar t
    if (!regexm(fmt, "^%([0-9]+)[.]([0-9]+)f$")) return(fmt)
    w  = strtoreal(regexs(1))
    d  = strtoreal(regexs(2))
    if (length(M) == 0) return(fmt)
    mx = max(abs(M))
    if (mx >= . | mx >= 1e15) return(fmt)
    need = (mx >= 1 ? floor(log10(mx)) + 1 : 1) + d + 2
    if (need <= w) return(fmt)
    t = "%" + strofreal(need) + "." + strofreal(d) + "f"
    return(t)
}

string scalar _orgm_f(real scalar x, string scalar fmt)
{
    if (x >= .) return(".")
    if (abs(x) < 1e-12) x = 0
    return(strtrim(sprintf(_orgm_fmtw(x, fmt), x)))
}

// make labels valid, unique and at most 32 characters
string colvector _orgm_labels(string colvector s, string scalar pre)
{
    string colvector r
    real scalar i, j, k
    r = s
    for (i = 1; i <= rows(r); i++) {
        if (strtrim(r[i]) == "") r[i] = pre + strofreal(i)
        r[i] = strtoname(r[i])
        if (strlen(r[i]) > 28) r[i] = substr(r[i], 1, 28)
    }
    for (i = 2; i <= rows(r); i++) {
        k = 1
        for (j = 1; j < i; j++) {
            if (r[j] == r[i]) {
                k++
                r[i] = substr(r[i], 1, 26) + "_" + strofreal(k)
                j = 0
            }
        }
    }
    return(r)
}

// display a matrix with labels through matlist, using a temporary name
void _orgm_showmat(real matrix M, string colvector rl, string colvector cl,
                 string scalar fmt, string scalar rtitle, real scalar maxr,
                 real scalar maxc)
{
    string scalar nm
    if (rows(M) > maxr | cols(M) > maxc) {
        printf("{txt}  (%g x %g table not displayed; it exceeds the display limit; see stored results)\n",
               rows(M), cols(M))
        return
    }
    nm = st_tempname()
    st_matrix(nm, M)
    st_matrixrowstripe(nm, (J(rows(M), 1, ""), rl))
    st_matrixcolstripe(nm, (J(cols(M), 1, ""), cl))
    stata("matlist " + nm + ", format(" + _orgm_fmtw(M, fmt) + ") border(rows) rowtitle(" + rtitle + ")")
    stata("capture matrix drop " + nm)
}

// Gauss-Jordan pivot on (r, e): rank-one update of the rows that change only
void _orgm_pivot(real matrix T, real scalar r, real scalar e)
{
    real rowvector pr
    real colvector cv, nz
    real matrix U
    pr = T[r, .] :/ T[r, e]
    cv = T[., e]
    cv[r] = 0
    nz = _orgm_sel(cv :!= 0)
    if (rows(nz) > 0) {
        U = T[nz, .] - cv[nz] * pr
        T[nz, .] = U :* (abs(U) :>= 1e-13)
    }
    T[r, .] = pr :* (abs(pr) :>= 1e-13)
}

void _orgm_tab(real matrix T, real rowvector basis, string rowvector vn,
             string scalar fmt, string scalar title, string scalar zname)
{
    real scalar m, N
    string colvector rl, cl
    string scalar nm
    m = rows(T) - 1
    N = cols(T) - 1
    if (m > 0) rl = vn[basis]' \ zname
    else       rl = zname
    cl = vn' \ "RHS"
    printf("\n{txt}%s\n", title)
    nm = st_tempname()
    st_matrix(nm, T)
    st_matrixrowstripe(nm, (J(m + 1, 1, ""), rl))
    st_matrixcolstripe(nm, (J(N + 1, 1, ""), cl))
    stata("matlist " + nm + ", format(" + _orgm_fmtw(T, fmt) + ") border(rows) rowtitle(Basis) lines(rowtotal)")
    stata("capture matrix drop " + nm)
}

// primal simplex on a tableau whose last row is z - c'x = 0 (maximisation)
// Dantzig's rule with smallest-basis-index tie breaking; switches to
// Bland's rule (anti-cycling) after half of the iteration budget.
// returns 0 optimal, 2 unbounded, 3 iteration limit
real scalar _orgm_simplex(real matrix T, real rowvector basis, real rowvector allowed,
                        real scalar tol, real scalar show, string rowvector vn,
                        string scalar fmt, string scalar zname, real scalar maxit0)
{
    real scalar m, N, it, maxit, e, r, i, best, qmin
    real rowvector obj
    real colvector col, pos, q, cand, rhs, idx
    m     = rows(T) - 1
    N     = cols(T) - 1
    maxit = (maxit0 > 0 ? maxit0 : 50 * (m + N) + 100)
    it    = 0
    if (show) _orgm_tab(T, basis, vn, fmt, "Initial tableau", zname)
    while (1) {
        it++
        if (it > maxit) return(3)
        obj = T[m + 1, 1..N] :* allowed
        if (it > maxit / 2) {
            idx = _orgm_sel(obj :< -tol)
            if (rows(idx) == 0) return(0)
            e = idx[1]
        }
        else {
            best = min(obj)
            if (best >= -tol) return(0)
            idx = _orgm_sel(obj :== best)
            e = idx[1]
        }
        if (m == 0) return(2)
        col = T[1..m, e]
        pos = _orgm_sel(col :> tol)
        if (rows(pos) == 0) return(2)
        q    = T[pos, N + 1] :/ col[pos]
        qmin = min(q)
        cand = pos[_orgm_sel(q :<= qmin + 1e-12 * (1 + abs(qmin)))]
        r = cand[1]
        for (i = 2; i <= rows(cand); i++) if (basis[cand[i]] < basis[r]) r = cand[i]
        if (show) {
            printf("{txt}Iteration %g: entering {res}%s{txt}, leaving {res}%s{txt}, pivot = {res}%s\n",
                   it, vn[e], vn[basis[r]], _orgm_f(T[r, e], fmt))
        }
        _orgm_pivot(T, r, e)
        basis[r] = e
        rhs = T[1..m, N + 1]
        T[1..m, N + 1] = rhs :* (1 :- ((rhs :< 0) :& (rhs :> -1e-9)))
        if (show) _orgm_tab(T, basis, vn, fmt, "Tableau after iteration " + strofreal(it), zname)
    }
    return(3)
}

// Two-phase simplex for   max c'x  s.t.  A x (sense) b,  lb <= x <= ub
// sense codes: 1 "<=", 2 ">=", 3 "=".  ub missing = no upper bound.
// When show = 0 the problem is preprocessed for speed and numerical
// stability: empty rows are checked and removed, rows are scaled to unit
// maximum, and lower bounds are removed by the shift x = lb + x'.
// When show = 1 the textbook form is kept so that tableaux match hand work.
// Outputs: x, z, du (shadow prices of the rows of A; missing for "=" rows).
// Returns 0 optimal, 1 infeasible, 2 unbounded, 3 iteration limit.
real scalar _orgm_lp(real rowvector c, real matrix A0, real colvector b0,
                   real colvector sg0, real rowvector lb, real rowvector ub,
                   real rowvector x, real scalar z, real colvector du,
                   real scalar show, string rowvector xn, string scalar fmt,
                   real scalar tol, real scalar maxit)
{
    real matrix A, T
    real colvector b, sg, fac, keep, oidx, slc, sls
    real rowvector basis, art, xx, e, okr, lbv, ubv, kp, lbs
    real scalar n, m, m0, i, j, ns, na, N, ks, ka, st, piv, cb, mx, shift, cst, ok, ii
    string rowvector vn, sn

    n  = cols(c)
    m0 = rows(A0)
    du = J(m0, 1, .)
    x  = J(1, n, .)
    z  = .
    if (m0 == 0) {
        A  = J(0, n, .)
        b  = J(0, 1, .)
        sg = J(0, 1, .)
    }
    else {
        A  = A0
        b  = b0
        sg = sg0
    }
    for (j = 1; j <= n; j++) if (lb[j] > ub[j] + 1e-9) return(1)
    shift = (!show & any(lb :> 0))
    cst = 0
    if (shift) {
        if (m0 > 0) b = b - A * lb'
        cst = c * lb'
        lbv = J(1, n, 0)
        ubv = ub - lb
        lbs = lb
    }
    else {
        lbv = lb
        ubv = ub
        lbs = J(1, n, 0)
    }
    for (j = 1; j <= n; j++) {
        if (lbv[j] > tol) {
            e = J(1, n, 0)
            e[j] = 1
            A  = A \ e
            b  = b \ lbv[j]
            sg = sg \ 2
        }
        if (ubv[j] < .) {
            e = J(1, n, 0)
            e[j] = 1
            A  = A \ e
            b  = b \ ubv[j]
            sg = sg \ 1
        }
    }
    m = rows(A)
    // ---- preprocessing: empty rows, scaling, sign of rhs
    fac  = J(m, 1, 1)
    keep = J(m, 1, 1)
    for (i = 1; i <= m; i++) {
        mx = max(abs(A[i, .]))
        if (mx < 1e-12) {
            ok = 0
            if (sg[i] == 1 & b[i] >= -1e-9) ok = 1
            if (sg[i] == 2 & b[i] <=  1e-9) ok = 1
            if (sg[i] == 3 & abs(b[i]) <= 1e-9) ok = 1
            if (!ok) return(1)
            keep[i] = 0
            continue
        }
        if (!show) {
            A[i, .] = A[i, .] :/ mx
            b[i]    = b[i] / mx
            fac[i]  = 1 / mx
        }
        if (b[i] < 0) {
            A[i, .] = -A[i, .]
            b[i]    = -b[i]
            fac[i]  = -fac[i]
            if (sg[i] == 1)      sg[i] = 2
            else if (sg[i] == 2) sg[i] = 1
        }
    }
    oidx = _orgm_sel(keep)
    if (rows(oidx) == 0) {
        if (any(c :> tol)) return(2)
        x = lbs + lbv
        z = c * x'
        return(0)
    }
    A   = A[oidx, .]
    b   = b[oidx]
    sg  = sg[oidx]
    fac = fac[oidx]
    m   = rows(A)

    ns = sum(sg :!= 3)
    na = sum(sg :!= 1)
    N  = n + ns + na
    T  = J(m + 1, N + 1, 0)
    T[1..m, 1..n]  = A
    T[1..m, N + 1] = b
    basis = J(1, m, 0)
    art   = J(1, N, 0)
    slc   = J(m, 1, 0)
    sls   = J(m, 1, 0)
    sn    = J(1, ns + na, "")
    ks = n
    ka = n + ns
    for (i = 1; i <= m; i++) {
        if (sg[i] == 1) {
            ks++
            T[i, ks] = 1
            basis[i] = ks
            slc[i] = ks
            sls[i] = 1
            sn[ks - n] = "s" + strofreal(oidx[i])
        }
        else if (sg[i] == 2) {
            ks++
            T[i, ks] = -1
            slc[i] = ks
            sls[i] = -1
            sn[ks - n] = "e" + strofreal(oidx[i])
            ka++
            T[i, ka] = 1
            basis[i] = ka
            art[ka] = 1
            sn[ka - n] = "a" + strofreal(oidx[i])
        }
        else {
            ka++
            T[i, ka] = 1
            basis[i] = ka
            art[ka] = 1
            sn[ka - n] = "a" + strofreal(oidx[i])
        }
    }
    vn = (xn[1..n], sn)

    // ---- Phase I
    if (na > 0) {
        T[m + 1, 1..N] = art
        for (i = 1; i <= m; i++) if (art[basis[i]]) T[m + 1, .] = T[m + 1, .] - T[i, .]
        if (show) printf("\n{txt}{bf:Phase I}: maximise w = -(sum of artificial variables)\n")
        st = _orgm_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "w", maxit)
        if (st == 3) return(3)
        if (T[m + 1, N + 1] < -1e-7) return(1)
        kp = J(1, 0, .)
        for (i = 1; i <= m; i++) {
            if (art[basis[i]]) {
                piv = 0
                for (j = 1; j <= N; j++) {
                    if (!art[j]) {
                        if (abs(T[i, j]) > 1e-9) {
                            piv = j
                            break
                        }
                    }
                }
                if (piv > 0) {
                    _orgm_pivot(T, i, piv)
                    basis[i] = piv
                    kp = (kp, i)
                }
            }
            else kp = (kp, i)
        }
        T     = T[(kp, m + 1), .]
        basis = basis[kp]
        slc   = slc[kp']
        sls   = sls[kp']
        oidx  = oidx[kp']
        fac   = fac[kp']
        m     = cols(kp)
        okr    = runningsum(1 :- art)
        T      = select(T, ((1 :- art), 1))
        vn = select(vn, 1 :- art)
        for (i = 1; i <= m; i++) {
            basis[i] = okr[basis[i]]
            if (slc[i] > 0) slc[i] = okr[slc[i]]
        }
        N = cols(T) - 1
        if (show) printf("\n{txt}Phase I complete: a feasible basis has been found; artificial columns are dropped.\n")
    }

    // ---- Phase II
    T[m + 1, .] = J(1, N + 1, 0)
    T[m + 1, 1..n] = -c
    for (i = 1; i <= m; i++) {
        cb = T[m + 1, basis[i]]
        if (cb != 0) T[m + 1, .] = T[m + 1, .] - cb * T[i, .]
    }
    if (show & na > 0) printf("\n{txt}{bf:Phase II}: optimise the original objective\n")
    st = _orgm_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "z", maxit)
    if (st != 0) return(st)
    xx = J(1, N, 0)
    for (i = 1; i <= m; i++) xx[basis[i]] = T[i, N + 1]
    x = xx[1..n]
    x = x :* (abs(x) :> 1e-10)
    x = x + lbs
    z = T[m + 1, N + 1] + cst
    // shadow prices of the original rows
    for (i = 1; i <= m; i++) {
        ii = oidx[i]
        if (ii <= m0 & slc[i] > 0) du[ii] = sls[i] * T[m + 1, slc[i]] * fac[i]
    }
    return(0)
}

// maximum relative violation of A x (sense) b
real scalar _orgm_viol(real matrix A, real colvector b, real colvector sg, real rowvector x)
{
    real colvector lhs, sc, v
    if (rows(A) == 0) return(0)
    lhs = A * x'
    sc  = rowmax((J(rows(b), 1, 1), abs(b)))
    v   = (sg :== 1) :* (lhs - b) + (sg :== 2) :* (b - lhs) + (sg :== 3) :* abs(lhs - b)
    return(max((0, max(v :/ sc))))
}

// clip the line a1*x + a2*y = bb to the box [0,X1] x [0,X2]; returns 1 x 4 or 1 x 0
real rowvector _orgm_clip(real scalar a1, real scalar a2, real scalar bb,
                        real scalar X1, real scalar X2)
{
    real matrix P
    real scalar t, i, best, d, k
    P = J(0, 2, .)
    if (abs(a2) > 1e-12) {
        t = bb / a2
        if (t >= -1e-9 & t <= X2 + 1e-9) P = P \ (0, t)
        t = (bb - a1 * X1) / a2
        if (t >= -1e-9 & t <= X2 + 1e-9) P = P \ (X1, t)
    }
    if (abs(a1) > 1e-12) {
        t = bb / a1
        if (t >= -1e-9 & t <= X1 + 1e-9) P = P \ (t, 0)
        t = (bb - a2 * X2) / a1
        if (t >= -1e-9 & t <= X1 + 1e-9) P = P \ (t, X2)
    }
    if (rows(P) < 2) return(J(1, 0, .))
    best = 0
    k = 0
    for (i = 2; i <= rows(P); i++) {
        d = (P[i, 1] - P[1, 1])^2 + (P[i, 2] - P[1, 2])^2
        if (d > best) {
            best = d
            k = i
        }
    }
    if (k == 0) return(J(1, 0, .))
    return((P[1, .], P[k, .]))
}

// time in seconds since midnight 1 Jan 1960 (for time limits)
real scalar _orgm_now()
{
    return(clock(c("current_date") + " " + c("current_time"), "DMYhms") / 1000)
}

// =================================================================== orgame

// post a matrix to Stata only if it fits the limits of this Stata
void _orgm_post(string scalar nm, real matrix M, string colvector rl, string colvector cl)
{
    real scalar lim
    lim = strtoreal(st_local("maxmat"))
    if (rows(M) > lim | cols(M) > lim | rows(M) == 0 | cols(M) == 0) {
        printf("{txt}(note: a %g x %g result exceeds the matrix limit of this Stata and is not posted in r(); use saving())\n",
               rows(M), cols(M))
        return
    }
    st_matrix(nm, M)
    if (rows(rl) == rows(M)) st_matrixrowstripe(nm, (J(rows(M), 1, ""), rl))
    if (rows(cl) == cols(M)) st_matrixcolstripe(nm, (J(cols(M), 1, ""), cl))
}

// read payoffs and labels from matrices or from the data
void _orgm_load(real matrix A, real matrix B, string colvector rl,
                string colvector cl, real scalar bim)
{
    string scalar src, mA, mB, rid, touse
    string rowvector vA, vB
    string colvector s
    string matrix S2
    real scalar m, n

    src = st_local("source")
    bim = (st_local("bmatrix") != "" | st_local("bvars") != "")
    if (src == "matrix") {
        mA = st_local("matrix")
        A  = st_matrix(mA)
        S2 = st_matrixrowstripe(mA)
        rl = S2[., 2]
        S2 = st_matrixcolstripe(mA)
        cl = S2[., 2]
        if (bim) {
            mB = st_local("bmatrix")
            B  = st_matrix(mB)
        }
        else B = J(0, 0, .)
    }
    else {
        touse = st_local("touse")
        vA = tokens(st_local("varlist"))
        A  = st_data(., vA, touse)
        cl = vA'
        if (bim) {
            vB = tokens(st_local("bvars"))
            B  = st_data(., vB, touse)
        }
        else B = J(0, 0, .)
        rid = st_local("rowid")
        if (rid != "") {
            if (st_isstrvar(rid)) rl = st_sdata(., rid, touse)
            else rl = strofreal(st_data(., rid, touse), "%18.0g")
        }
        else rl = "R" :+ strofreal(1::rows(A))
    }
    m = rows(A)
    n = cols(A)
    if (m == 0 | n == 0) {
        printf("{err}empty payoff matrix\n")
        exit(error(503))
    }
    if (m * n == 1) {
        printf("{err}a game needs at least two strategies for one of the players\n")
        exit(error(503))
    }
    if (hasmissing(A)) {
        printf("{err}payoff matrix contains missing values\n")
        exit(error(504))
    }
    if (bim) {
        if (rows(B) != m | cols(B) != n) {
            printf("{err}the two payoff matrices must have the same dimensions\n")
            exit(error(503))
        }
        if (hasmissing(B)) {
            printf("{err}second payoff matrix contains missing values\n")
            exit(error(504))
        }
    }
    if (st_local("rlabels") != "") {
        s = tokens(st_local("rlabels"))'
        if (rows(s) != m) {
            printf("{err}rlabels() must contain %g labels\n", m)
            exit(error(198))
        }
        rl = s
    }
    if (st_local("clabels") != "") {
        s = tokens(st_local("clabels"))'
        if (rows(s) != n) {
            printf("{err}clabels() must contain %g labels\n", n)
            exit(error(198))
        }
        cl = s
    }
    rl = _orgm_labels(rl, "R")
    cl = _orgm_labels(cl, "C")
}

void _orgm_entry()
{
    real matrix A, B
    string colvector rl, cl
    real scalar bim
    A = J(0, 0, .)
    B = J(0, 0, .)
    rl = J(0, 1, "")
    cl = J(0, 1, "")
    bim = 0
    _orgm_load(A, B, rl, cl, bim)
    st_numscalar(st_local("NR"), rows(A))
    st_numscalar(st_local("NC"), cols(A))
    if (bim) _orgm_bimatrix(A, B, rl, cl)
    else     _orgm_zerosum(A, rl, cl)
}

real scalar _orgm_first(real vector v)
{
    return(v[1])
}

// remove the strategy at position i of an index vector
real colvector _orgm_drop(real colvector v, real scalar i)
{
    return(select(v, (1::rows(v)) :!= i))
}

// iterated elimination of dominated strategies (vectorised sweeps)
// mode: 1 weak, 2 strict; zs = 1 for zero-sum (column player minimises A)
void _orgm_dominance(real matrix A, real matrix B, real colvector rk,
                     real colvector ck, real scalar mode, real scalar zs,
                     real scalar tol, string colvector rl, string colvector cl,
                     string scalar fmt, real scalar maxd)
{
    real scalar changed, i, k, nrem, nshow
    real matrix RA, RB
    real colvector alive, d
    string scalar how
    how = (mode == 2 ? "strictly" : "weakly")
    nrem = 0
    nshow = 0
    changed = 1
    while (changed) {
        changed = 0
        // ---- rows (row player maximises RA)
        RA = A[rk, ck]
        if (rows(rk) > 1) {
            alive = J(rows(rk), 1, 1)
            for (i = 1; i <= rows(rk); i++) {
                if (mode == 2) d = rowmin(RA :> (RA[i, .] :+ tol))
                else           d = rowmin(RA :>= (RA[i, .] :- tol))
                d[i] = 0
                d = d :* alive
                if (any(d) & sum(alive) > 1) {
                    k = _orgm_first(_orgm_sel(d))
                    alive[i] = 0
                    nrem++
                    if (nrem <= maxd) {
                        printf("{txt}  (%g) Row strategy {res}%s{txt} is %s dominated by {res}%s{txt} -> removed\n",
                               nrem, rl[rk[i]], how, rl[rk[k]])
                    }
                }
            }
            if (sum(alive) < rows(rk)) {
                rk = select(rk, alive)
                changed = 1
            }
        }
        // ---- columns
        if (zs) RB = -A[rk, ck]
        else    RB = B[rk, ck]
        if (rows(ck) > 1) {
            alive = J(rows(ck), 1, 1)
            for (i = 1; i <= rows(ck); i++) {
                if (mode == 2) d = colmin(RB :> (RB[., i] :+ tol))'
                else           d = colmin(RB :>= (RB[., i] :- tol))'
                d[i] = 0
                d = d :* alive
                if (any(d) & sum(alive) > 1) {
                    k = _orgm_first(_orgm_sel(d))
                    alive[i] = 0
                    nrem++
                    if (nrem <= maxd) {
                        printf("{txt}  (%g) Column strategy {res}%s{txt} is %s dominated by {res}%s{txt} -> removed\n",
                               nrem, cl[ck[i]], how, cl[ck[k]])
                    }
                }
            }
            if (sum(alive) < rows(ck)) {
                ck = select(ck, alive)
                changed = 1
            }
        }
    }
    if (nrem == 0) printf("{txt}  No %s dominated strategies found.\n", how)
    else {
        if (nrem > maxd) printf("{txt}  ... %g removals in total (first %g listed).\n", nrem, maxd)
        printf("{txt}  Remaining game: %g x %g\n", rows(rk), rows(ck))
    }
}

// decide the dominance rule actually used
string scalar _orgm_domrule(real scalar m, real scalar n, real scalar bim)
{
    string scalar d
    d = st_local("dominance")
    if (d == "auto") {
        if (m * n * (m + n) > 2e8) {
            printf("{txt}  (dominance step skipped automatically for a game this large; use dominance(weak) or dominance(strict) to force it)\n")
            d = "none"
        }
        else d = (bim ? "strict" : "weak")
    }
    st_local("dominance_used", d)
    return(d)
}

// ----------------------------------------------------------- zero-sum games
void _orgm_zerosum(real matrix A, string colvector rl, string colvector cl)
{
    real matrix R, T
    real colvector rk, ck, rmin, cmax, ri, cj
    real rowvector basis, x, y, X, Y, yy
    real scalar m, n, i, j, tol, tab, maximin, minimax, saddle, maxd, maxit
    real scalar kshift, z, vplus, v, st, a, b, c, d, den, pstar, nr, nc, nsad
    string rowvector vn
    string scalar fmt, rp, cp, dom

    fmt  = st_local("format")
    tol  = strtoreal(st_local("tolerance"))
    tab  = strtoreal(st_local("showtab"))
    rp   = st_local("rplayer")
    cp   = st_local("cplayer")
    maxd = strtoreal(st_local("maxdisplay"))
    maxit = strtoreal(st_local("maxiter"))
    m = rows(A)
    n = cols(A)

    printf("\n{txt}{hline 78}\n")
    printf("{res}Two-person zero-sum game{txt}  (%g x %g)\n", m, n)
    printf("{txt}Payoffs are gains to the %s (maximiser); the %s minimises them.\n", rp, cp)
    printf("{txt}{hline 78}\n")

    // Step 1: saddle point
    rmin = rowmin(A)
    cmax = colmax(A)'
    maximin = max(rmin)
    minimax = min(cmax)
    printf("\n{res}Step 1. Maximin-minimax test for a saddle point{txt}\n")
    _orgm_showmat((A, rmin) \ (cmax', .), rl \ "ColMax", cl \ "RowMin", fmt, "Strategy", maxd, maxd)
    printf("{txt}  Maximin (lower value) = {res}%s{txt}   Minimax (upper value) = {res}%s\n",
           _orgm_f(maximin, fmt), _orgm_f(minimax, fmt))
    saddle = (abs(maximin - minimax) <= tol * max((1, abs(maximin))))

    X = J(1, m, 0)
    Y = J(1, n, 0)
    pstar = .
    rk = (1::m)
    ck = (1::n)
    st_local("dominance_used", "none")
    if (saddle) {
        v = maximin
        printf("{txt}  Maximin = Minimax: the game has a saddle point and is solved in pure strategies.\n")
        ri = _orgm_sel(abs(rmin :- maximin) :<= tol * max((1, abs(maximin))))
        nsad = 0
        for (i = 1; i <= rows(ri); i++) {
            cj = _orgm_sel((abs(A[ri[i], .] :- maximin) :<= tol * max((1, abs(maximin))))' :&
                             (abs(cmax :- minimax) :<= tol * max((1, abs(minimax)))))
            for (j = 1; j <= rows(cj); j++) {
                nsad++
                if (nsad <= maxd) printf("{txt}  Saddle point at ({res}%s{txt}, {res}%s{txt}) with payoff {res}%s\n",
                                         rl[ri[i]], cl[cj[j]], _orgm_f(A[ri[i], cj[j]], fmt))
                if (nsad == 1) {
                    X[ri[i]] = 1
                    Y[cj[j]] = 1
                }
            }
        }
        if (nsad > maxd) printf("{txt}  ... %g saddle points in total.\n", nsad)
    }
    else {
        printf("{txt}  Maximin < Minimax: no saddle point; the value lies in [%s, %s] and mixed strategies are needed.\n",
               _orgm_f(maximin, fmt), _orgm_f(minimax, fmt))

        // Step 2: dominance
        printf("\n{res}Step 2. Dominance{txt}\n")
        dom = _orgm_domrule(m, n, 0)
        if (dom == "none") printf("{txt}  Not applied.\n")
        else {
            printf("{txt}  Rule: %s dominance\n", dom)
            _orgm_dominance(A, J(0, 0, .), rk, ck, (dom == "strict" ? 2 : 1), 1, tol, rl, cl, fmt, maxd)
        }
        R  = A[rk, ck]
        nr = rows(R)
        nc = cols(R)
        if (nr < m | nc < n) {
            printf("{txt}  Reduced game (%g x %g):\n", nr, nc)
            _orgm_showmat(R, rl[rk], cl[ck], fmt, "Strategy", maxd, maxd)
        }

        // Step 3: solve the reduced game
        if (nr == 1 | nc == 1) {
            printf("\n{res}Step 3. Solution after dominance{txt}\n")
            if (nr == 1) {
                j = _orgm_first(_orgm_sel(R[1, .] :== min(R[1, .])))
                x = (1)
                y = J(1, nc, 0)
                y[j] = 1
                v = R[1, j]
            }
            else {
                i = _orgm_first(_orgm_sel(R[., 1] :== max(R[., 1])))
                y = (1)
                x = J(1, nr, 0)
                x[i] = 1
                v = R[i, 1]
            }
        }
        else {
            if (nr == 2 & nc == 2) {
                a = R[1, 1]; b = R[1, 2]; c = R[2, 1]; d = R[2, 2]
                den = a + d - b - c
                printf("\n{res}Step 3a. Algebraic (2 x 2) method{txt}\n")
                printf("{txt}  Let a=%s, b=%s, c=%s, d=%s (rows %s, %s; columns %s, %s)\n",
                       _orgm_f(a, fmt), _orgm_f(b, fmt), _orgm_f(c, fmt), _orgm_f(d, fmt),
                       rl[rk[1]], rl[rk[2]], cl[ck[1]], cl[ck[2]])
                printf("{txt}  p = (d - c)/(a + d - b - c) = %s/%s = {res}%s{txt}   (probability of %s)\n",
                       _orgm_f(d - c, fmt), _orgm_f(den, fmt), _orgm_f((d - c) / den, fmt), rl[rk[1]])
                printf("{txt}  q = (d - b)/(a + d - b - c) = %s/%s = {res}%s{txt}   (probability of %s)\n",
                       _orgm_f(d - b, fmt), _orgm_f(den, fmt), _orgm_f((d - b) / den, fmt), cl[ck[1]])
                printf("{txt}  v = (ad - bc)/(a + d - b - c) = %s/%s = {res}%s\n",
                       _orgm_f(a * d - b * c, fmt), _orgm_f(den, fmt), _orgm_f((a * d - b * c) / den, fmt))
            }
            printf("\n{res}Step 3%s. Linear programming solution{txt}\n", (nr == 2 & nc == 2 ? "b" : ""))
            kshift = 0
            if (min(R) <= 0) kshift = -min(R) + 1
            if (kshift != 0) {
                printf("{txt}  A constant k = %s is added to every payoff so that all entries are positive.\n",
                       _orgm_f(kshift, fmt))
            }
            printf("{txt}  %s's problem:  Max  Y1 + ... + Y%g  s.t.  sum_j (a_ij + k) Y_j <= 1,  Y_j >= 0\n", cp, nc)
            printf("{txt}  %s's problem is its dual:  Min  X1 + ... + X%g  s.t.  sum_i (a_ij + k) X_i >= 1\n", rp, nr)
            printf("{txt}  Then v + k = 1/Max, y_j = Y_j (v + k), x_i = (dual value of row i)(v + k).\n")
            if (tab & nr + nc > 60) {
                printf("{txt}  (tableaux not displayed: the tableau has %g columns; the limit is 60)\n", nr + nc + 1)
                tab = 0
            }
            if (tab) {
                printf("{txt}  Variable key:")
                for (j = 1; j <= nc; j++) printf(" Y%g=%s", j, cl[ck[j]])
                printf("\n{txt}  Slack key (duals give the row mix):")
                for (i = 1; i <= nr; i++) printf(" S%g=%s", i, rl[rk[i]])
                printf("\n")
            }
            T = ((R :+ kshift), I(nr), J(nr, 1, 1)) \ (J(1, nc, -1), J(1, nr, 0), 0)
            basis = (nc + 1)..(nc + nr)
            vn = ("Y" :+ strofreal(1..nc)), ("S" :+ strofreal(1..nr))
            st = _orgm_simplex(T, basis, J(1, nc + nr, 1), tol, tab, vn, fmt, "z", maxit)
            if (st != 0) {
                printf("{err}  simplex did not converge (status %g); raise maxiter()\n", st)
                exit(error(430))
            }
            z = T[nr + 1, nc + nr + 1]
            vplus = 1 / z
            yy = J(1, nc + nr, 0)
            for (i = 1; i <= nr; i++) yy[basis[i]] = T[i, nc + nr + 1]
            y = yy[1..nc] :* vplus
            x = T[nr + 1, (nc + 1)..(nc + nr)] :* vplus
            x = x :* (x :> 1e-12)
            y = y :* (y :> 1e-12)
            x = x :/ sum(x)
            y = y :/ sum(y)
            v = vplus - kshift
            printf("{txt}  Optimal LP value = {res}%s{txt}, so v + k = 1/%s = %s and v = {res}%s\n",
                   _orgm_f(z, fmt), _orgm_f(z, fmt), _orgm_f(vplus, fmt), _orgm_f(v, fmt))
            if (nr == 2) pstar = x[1]
            else if (nc == 2) pstar = y[1]
        }
        for (i = 1; i <= rows(rk); i++) X[rk[i]] = x[i]
        for (j = 1; j <= rows(ck); j++) Y[ck[j]] = y[j]
    }

    // Solution
    printf("\n{res}Optimal strategies and value{txt}\n")
    _orgm_showmat(_orgm_nz(X', maxd), _orgm_nzl(X', rl, maxd), "Prob", fmt, "Row_strategy", maxd, maxd)
    _orgm_showmat(_orgm_nz(Y', maxd), _orgm_nzl(Y', cl, maxd), "Prob", fmt, "Col_strategy", maxd, maxd)
    printf("{txt}  (strategies played with zero probability are omitted)\n")
    printf("{txt}  Value of the game v = {res}%s\n", _orgm_f(v, fmt))

    // Verification
    printf("\n{res}Check: optimality conditions{txt}\n")
    printf("{txt}  max_i E[row i | y] = {res}%s{txt}   min_j E[col j | x] = {res}%s{txt}   v = {res}%s\n",
           _orgm_f(max(A * Y'), fmt), _orgm_f(min(X * A), fmt), _orgm_f(v, fmt))
    printf("{txt}  Maximum deviation from optimality: {res}%s\n",
           _orgm_f(max((abs(max(A * Y') - v), abs(min(X * A) - v))), "%9.2e"))
    if (m <= maxd) _orgm_showmat((A * Y'), rl, "Expected", fmt, "Row_strategy", maxd, maxd)
    if (n <= maxd) _orgm_showmat((X * A)', cl, "Expected", fmt, "Col_strategy", maxd, maxd)

    _orgm_post(st_local("X"), X, J(0, 1, ""), rl)
    _orgm_post(st_local("Y"), Y, J(0, 1, ""), cl)
    _orgm_post(st_local("RED"), A[rk, ck], rl[rk], cl[ck])
    st_numscalar(st_local("V"), v)
    st_numscalar(st_local("MAXI"), maximin)
    st_numscalar(st_local("MINI"), minimax)
    st_numscalar(st_local("SADDLE"), saddle)
    st_numscalar(st_local("PSTAR"), pstar)

    // results kept for saving()
    _orgm_keepzs(X, Y, A, rl, cl, v, rp, cp)
}

// helpers to list only strategies with positive probability
real colvector _orgm_nz(real colvector p, real scalar maxd)
{
    real colvector k
    k = _orgm_sel(p :> 1e-12)
    return(p[k])
}
string colvector _orgm_nzl(real colvector p, string colvector l, real scalar maxd)
{
    return(l[_orgm_sel(p :> 1e-12)])
}

void _orgm_keepzs(real rowvector X, real rowvector Y, real matrix A,
                  string colvector rl, string colvector cl, real scalar v,
                  string scalar rp, string scalar cp)
{
    external string colvector _orgm_S1, _orgm_S2
    external real matrix _orgm_N
    _orgm_S1 = J(rows(rl), 1, rp) \ J(rows(cl), 1, cp)
    _orgm_S2 = rl \ cl
    _orgm_N  = (J(rows(rl), 1, 1) \ J(rows(cl), 1, 2)),
               (X' \ Y'), ((A * Y') \ (X * A)'), J(rows(rl) + rows(cl), 1, v)
}

// ------------------------------------------------------------ bimatrix games
void _orgm_showbi(real matrix A, real matrix B, string colvector rl,
                  string colvector cl, string scalar fmt, real scalar maxd)
{
    real scalar i, j, w, rw, m, n
    string matrix S
    string scalar f1, f2
    m = rows(A)
    n = cols(A)
    if (m > maxd | n > 10) {
        printf("{txt}  (%g x %g payoff table not displayed; it exceeds the display limit)\n", m, n)
        return
    }
    S = J(m, n, "")
    for (i = 1; i <= m; i++) {
        for (j = 1; j <= n; j++) {
            S[i, j] = "(" + _orgm_f(A[i, j], fmt) + ", " + _orgm_f(B[i, j], fmt) + ")"
        }
    }
    w  = max((max(strlen(S)), max(strlen(cl)))) + 2
    rw = max((max(strlen(rl)), 8)) + 1
    f1 = "%" + strofreal(rw) + "s"
    f2 = "%" + strofreal(w) + "s"
    printf("{txt}")
    printf(f1 + " {c |}", "")
    for (j = 1; j <= n; j++) printf(f2, cl[j])
    printf("\n{hline " + strofreal(rw + 1) + "}{c +}{hline " + strofreal(w * n) + "}\n")
    for (i = 1; i <= m; i++) {
        printf("{txt}" + f1 + " {c |}{res}", rl[i])
        for (j = 1; j <= n; j++) printf(f2, S[i, j])
        printf("\n")
    }
}

real scalar _orgm_nextcomb(real rowvector c, real scalar n)
{
    real scalar k, i, j
    k = cols(c)
    i = k
    while (i >= 1) {
        if (c[i] != n - k + i) break
        i--
    }
    if (i < 1) return(0)
    c[i] = c[i] + 1
    for (j = i + 1; j <= k; j++) c[j] = c[j - 1] + 1
    return(1)
}

real scalar _orgm_isnew(real matrix E, real rowvector r)
{
    if (rows(E) == 0) return(1)
    return(min(rowmax(abs(E :- r))) >= 1e-7)
}

// regret of a strategy pair (0 at an equilibrium)
real scalar _orgm_regret(real matrix A, real matrix B, real colvector x, real colvector y)
{
    real scalar ua, ub
    ua = x' * A * y
    ub = x' * B * y
    return(max((max(A * y) - ua, max(x' * B) - ub, 0)))
}

// try one support pair; returns (x, y, u_row, u_col) on success, else 1 x 0
real rowvector _orgm_trysupport(real matrix RA, real matrix RB, real rowvector Ii,
                                real rowvector Jj, real colvector rk, real colvector ck,
                                real scalar m, real scalar n, real scalar tol)
{
    real matrix M
    real colvector s, s2, rhs, yfull, xfull
    real rowvector X, Y
    real scalar k, i, j, u, w, nr, nc
    k  = cols(Ii)
    nr = rows(RA)
    nc = cols(RA)
    rhs = J(k, 1, 0) \ 1
    M = (RA[Ii, Jj], J(k, 1, -1)) \ (J(1, k, 1), 0)
    s = lusolve(M, rhs)
    if (hasmissing(s)) return(J(1, 0, .))
    if (norm(M * s - rhs) > 1e-8) return(J(1, 0, .))
    M = (RB[Ii, Jj]', J(k, 1, -1)) \ (J(1, k, 1), 0)
    s2 = lusolve(M, rhs)
    if (hasmissing(s2)) return(J(1, 0, .))
    if (norm(M * s2 - rhs) > 1e-8) return(J(1, 0, .))
    yfull = J(nc, 1, 0)
    xfull = J(nr, 1, 0)
    for (i = 1; i <= k; i++) {
        yfull[Jj[i]] = s[i]
        xfull[Ii[i]] = s2[i]
    }
    u = s[k + 1]
    w = s2[k + 1]
    if (any(yfull :< -tol)) return(J(1, 0, .))
    if (any(xfull :< -tol)) return(J(1, 0, .))
    if (any(RA * yfull :> u + 1e-7 * max((1, abs(u))))) return(J(1, 0, .))
    if (any(xfull' * RB :> w + 1e-7 * max((1, abs(w))))) return(J(1, 0, .))
    yfull = yfull :* (yfull :> 0)
    xfull = xfull :* (xfull :> 0)
    X = J(1, m, 0)
    Y = J(1, n, 0)
    for (i = 1; i <= nr; i++) X[rk[i]] = xfull[i]
    for (j = 1; j <= nc; j++) Y[ck[j]] = yfull[j]
    return((X, Y, u, w))
}

// one complementary pivot of the Lemke-Howson algorithm, in place, with a
// lexicographic minimum-ratio test; returns the leaving label (0 = no pivot)
real scalar _orgm_lhstep(real matrix T, real rowvector basis, real scalar enter,
                         real rowvector keys)
{
    real colvector col, cand, rat, cv, nz
    real rowvector pr
    real scalar kk, mn, r, leave
    col  = T[., enter]
    cand = _orgm_sel(col :> 1e-12)
    if (rows(cand) == 0) return(0)
    for (kk = 1; kk <= cols(keys); kk++) {
        rat  = T[cand, keys[kk]] :/ col[cand]
        mn   = min(rat)
        cand = cand[_orgm_sel(rat :<= mn + 1e-12 * (1 + abs(mn)))]
        if (rows(cand) == 1) break
    }
    r     = cand[1]
    leave = basis[r]
    pr    = T[r, .] :/ T[r, enter]
    cv    = col
    cv[r] = 0
    nz = _orgm_sel(cv :!= 0)
    if (rows(nz) > 0) T[nz, .] = T[nz, .] - cv[nz] * pr
    T[r, .] = pr
    basis[r] = enter
    return(leave)
}

// Lemke-Howson path from dropped label k0 (1..m+n).
// returns (x, y) or 1 x 0 if the path fails or exceeds maxpiv pivots;
// npiv returns the number of pivots used
real rowvector _orgm_lh(real matrix A0, real matrix B0, real scalar k0,
                        real scalar maxpiv, real scalar npiv)
{
    real matrix R, C
    real rowvector bR, bC, kR, kC, x, y
    real scalar m, n, enter, leave, it, which, i
    m = rows(A0)
    n = cols(A0)
    R  = ((B0 :- min(B0) :+ 1)', I(n), J(n, 1, 1))
    C  = (I(m), (A0 :- min(A0) :+ 1), J(m, 1, 1))
    bR = (m + 1)..(m + n)
    bC = 1..m
    kR = (m + n + 1, (m + 1)..(m + n))
    kC = (m + n + 1, 1..m)
    which = (k0 <= m ? 1 : 2)
    enter = k0
    npiv  = 0
    for (it = 1; it <= maxpiv; it++) {
        if (which == 1) leave = _orgm_lhstep(R, bR, enter, kR)
        else            leave = _orgm_lhstep(C, bC, enter, kC)
        npiv = it
        if (leave == 0) return(J(1, 0, .))
        if (leave == k0) break
        enter = leave
        which = 3 - which
    }
    if (it > maxpiv) return(J(1, 0, .))
    x = J(1, m, 0)
    y = J(1, n, 0)
    for (i = 1; i <= n; i++) if (bR[i] <= m) x[bR[i]] = R[i, m + n + 1]
    for (i = 1; i <= m; i++) if (bC[i] > m) y[bC[i] - m] = C[i, m + n + 1]
    if (sum(x) <= 0 | sum(y) <= 0) return(J(1, 0, .))
    return((x :/ sum(x), y :/ sum(y)))
}

void _orgm_bimatrix(real matrix A, real matrix B, string colvector rl, string colvector cl)
{
    real matrix RA, RB, E, PN
    real colvector rk, ck, ri
    real rowvector Ii, Jj, X, Y, row, xy, starts
    real scalar m, n, i, j, k, tol, show, nr, nc, total, kmax, maxd, maxne, maxit
    real scalar npure, ne, maxenum, reg, maxreg, nst, useenum, uselh, kind, nfail
    real scalar maxpiv, tlim, verbose, nlong, t0, npiv, isnew
    string scalar lbl
    string scalar fmt, rp, cp, dom, meth

    fmt  = st_local("format")
    tol  = strtoreal(st_local("tolerance"))
    show = strtoreal(st_local("showsteps"))
    rp   = st_local("rplayer")
    cp   = st_local("cplayer")
    maxenum = strtoreal(st_local("maxenum"))
    maxd  = strtoreal(st_local("maxdisplay"))
    maxne = strtoreal(st_local("maxne"))
    maxit = strtoreal(st_local("maxiter"))
    meth  = st_local("method")
    m = rows(A)
    n = cols(A)

    printf("\n{txt}{hline 78}\n")
    printf("{res}Two-person non-zero-sum (bimatrix) game{txt}  (%g x %g)\n", m, n)
    printf("{txt}Cells show (payoff to %s, payoff to %s).\n", rp, cp)
    printf("{txt}{hline 78}\n")
    _orgm_showbi(A, B, rl, cl, fmt, maxd)

    // Step 1: best responses and pure Nash equilibria
    printf("\n{res}Step 1. Best responses and pure-strategy Nash equilibria{txt}\n")
    if (m <= maxd & n <= maxd) {
        for (j = 1; j <= n; j++) {
            printf("{txt}  If %s plays {res}%s{txt}, %s's best response:", cp, cl[j], rp)
            ri = _orgm_sel(A[., j] :>= max(A[., j]) - tol)
            for (i = 1; i <= rows(ri); i++) printf(" {res}%s{txt}", rl[ri[i]])
            printf("\n")
        }
        for (i = 1; i <= m; i++) {
            printf("{txt}  If %s plays {res}%s{txt}, %s's best response:", rp, rl[i], cp)
            ri = _orgm_sel(B[i, .]' :>= max(B[i, .]) - tol)
            for (j = 1; j <= rows(ri); j++) printf(" {res}%s{txt}", cl[ri[j]])
            printf("\n")
        }
    }
    else printf("{txt}  (best-response lists not displayed for a game this large)\n")
    PN = (A :>= colmax(A) :- tol) :& (B :>= rowmax(B) :- tol)
    E = J(0, m + n + 2, .)
    npure = 0
    for (i = 1; i <= m; i++) {
        if (!any(PN[i, .])) continue
        ri = _orgm_sel(PN[i, .]')
        for (k = 1; k <= rows(ri); k++) {
            j = ri[k]
            npure++
            if (rows(E) < maxne) {
                X = J(1, m, 0)
                Y = J(1, n, 0)
                X[i] = 1
                Y[j] = 1
                E = E \ (X, Y, A[i, j], B[i, j])
            }
            if (npure <= maxd) {
                printf("{txt}  Pure Nash equilibrium: ({res}%s{txt}, {res}%s{txt}) with payoffs ({res}%s{txt}, {res}%s{txt})\n",
                       rl[i], cl[j], _orgm_f(A[i, j], fmt), _orgm_f(B[i, j], fmt))
            }
        }
    }
    if (npure == 0) printf("{txt}  No pure-strategy Nash equilibrium exists.\n")
    else if (npure > maxd) printf("{txt}  ... %g pure equilibria in total.\n", npure)

    // Step 2: dominance
    rk = (1::m)
    ck = (1::n)
    printf("\n{res}Step 2. Iterated elimination of dominated strategies{txt}\n")
    dom = _orgm_domrule(m, n, 1)
    if (dom == "none") printf("{txt}  Not applied.\n")
    else {
        printf("{txt}  Rule: %s dominance\n", dom)
        _orgm_dominance(A, B, rk, ck, (dom == "strict" ? 2 : 1), 0, tol, rl, cl, fmt, maxd)
        if (dom == "weak") printf("{txt}  Note: weak dominance can remove some equilibria of the original game.\n")
        if (rows(rk) < m | rows(ck) < n) _orgm_showbi(A[rk, ck], B[rk, ck], rl[rk], cl[ck], fmt, maxd)
    }
    RA = A[rk, ck]
    RB = B[rk, ck]
    nr = rows(RA)
    nc = cols(RA)

    // Step 3: mixed equilibria
    kmax = min((nr, nc))
    total = 0
    for (k = 1; k <= kmax; k++) {
        total = total + comb(nr, k) * comb(nc, k)
        if (total > 1e15) break
    }
    useenum = (meth == "enum" | meth == "both" | (meth == "auto" & total <= maxenum))
    uselh   = (meth == "lh"   | meth == "both" | (meth == "auto" & total >  maxenum))
    if (meth == "enum" & total > maxenum) {
        printf("{err}  support enumeration needs %g support pairs, more than maxenum(%g)\n", total, maxenum)
        printf("{txt}  Raise maxenum() or use method(lh).\n")
        useenum = 0
    }
    st_local("method_used", (useenum & uselh ? "both" : (useenum ? "enum" : (uselh ? "lh" : "none"))))

    if (useenum) {
        printf("\n{res}Step 3. Mixed-strategy Nash equilibria by support enumeration{txt}\n")
        printf("{txt}  Game searched: %g x %g; equal-size support pairs to check: %g\n", nr, nc, total)
        for (k = 1; k <= kmax; k++) {
            Ii = 1..k
            do {
                Jj = 1..k
                do {
                    row = _orgm_trysupport(RA, RB, Ii, Jj, rk, ck, m, n, tol)
                    if (cols(row) > 0) {
                        if (_orgm_isnew(E, row) & rows(E) < maxne) {
                            E = E \ row
                            if (show & rows(E) <= maxd) _orgm_showsupport(row, Ii, Jj, rk, ck, rl, cl, m, n, rp, cp, fmt)
                        }
                    }
                } while (_orgm_nextcomb(Jj, nc))
            } while (_orgm_nextcomb(Ii, nr))
        }
    }
    if (uselh) {
        printf("\n{res}Step 3%s. Nash equilibria by the Lemke-Howson algorithm{txt}\n", (useenum ? "b" : ""))
        if (!useenum) printf("{txt}  (support enumeration would need %g support pairs > maxenum(%g))\n", total, maxenum)
        nst = strtoreal(st_local("lhstarts"))
        if (nst == 0) nst = (nr + nc <= 40 ? nr + nc : 10)
        nst = min((nst, nr + nc))
        maxpiv = strtoreal(st_local("lhmaxpiv"))
        if (maxpiv == 0) maxpiv = 5000 + 10 * (nr + nc)
        tlim = strtoreal(st_local("lhtime"))
        // column labels first, then row labels
        starts = ((nr + 1)..(nr + nc), 1..nr)
        starts = starts[1..nst]
        verbose = (show | nr + nc > 40)
        printf("{txt}  Complementary pivoting from up to %g dropped label(s); at most %g pivots per path", nst, maxpiv)
        if (tlim > 0) printf("; time budget %g s", tlim)
        printf(".\n")
        nfail = 0
        nlong = 0
        t0 = _orgm_now()
        for (k = 1; k <= nst; k++) {
            if (tlim > 0 & k > 1) {
                if (_orgm_now() - t0 > tlim) {
                    printf("{txt}  Time budget lhtime(%g) reached after %g path(s).\n", tlim, k - 1)
                    break
                }
            }
            xy = _orgm_lh(RA, RB, starts[k], maxpiv, npiv)
            lbl = (starts[k] <= nr ? rl[rk[starts[k]]] : cl[ck[starts[k] - nr]])
            if (cols(xy) == 0) {
                nfail++
                if (npiv >= maxpiv) nlong++
                if (verbose) printf("{txt}  path %g (label %s): stopped after %g pivots without an equilibrium\n", k, lbl, npiv)
                displayflush()
                continue
            }
            if (_orgm_regret(RA, RB, xy[1..nr]', xy[(nr + 1)..(nr + nc)]') > 1e-7 * max((1, max(abs(RA)), max(abs(RB))))) {
                nfail++
                if (verbose) printf("{txt}  path %g (label %s): end point failed the equilibrium check; discarded\n", k, lbl)
                displayflush()
                continue
            }
            X = J(1, m, 0)
            Y = J(1, n, 0)
            for (i = 1; i <= nr; i++) X[rk[i]] = xy[i]
            for (j = 1; j <= nc; j++) Y[ck[j]] = xy[nr + j]
            X = X :* (X :> 1e-12)
            Y = Y :* (Y :> 1e-12)
            row = (X, Y, X * A * Y', X * B * Y')
            isnew = _orgm_isnew(E, row)
            if (isnew & rows(E) < maxne) E = E \ row
            if (verbose) printf("{txt}  path %g (label %s): %g pivots -> equilibrium with supports %g x %g%s\n",
                                k, lbl, npiv, sum(X :> 0), sum(Y :> 0), (isnew ? " (new)" : " (already found)"))
            displayflush()
        }
        if (nlong > 0) printf("{txt}  (%g path(s) exceeded lhmaxpiv(%g); degenerate payoffs, e.g. many ties, make paths long)\n", nlong, maxpiv)
        else if (nfail > 0) printf("{txt}  (%g path(s) did not end at a verified equilibrium and were discarded)\n", nfail)
        printf("{txt}  Note: Lemke-Howson finds at least one equilibrium per completed path but not necessarily all of them.\n")
    }

    // Verify and report
    ne = rows(E)
    maxreg = 0
    for (k = 1; k <= ne; k++) {
        reg = _orgm_regret(A, B, E[k, 1..m]', E[k, (m + 1)..(m + n)]')
        if (reg > maxreg) maxreg = reg
    }
    printf("\n{res}Nash equilibria found: %g{txt}", ne)
    if (ne >= maxne) printf("{txt} (storage limit maxne(%g) reached)", maxne)
    printf("\n{txt}Largest regret over all equilibria (0 = exact equilibrium): {res}%s\n", _orgm_f(maxreg, "%9.2e"))
    for (k = 1; k <= min((ne, maxd)); k++) {
        kind = (max(E[k, 1..m]) > 1 - 1e-9 & max(E[k, (m + 1)..(m + n)]) > 1 - 1e-9)
        printf("\n{txt}  Equilibrium %g ({res}%s{txt})\n", k, (kind ? "pure" : "mixed"))
        printf("{txt}    %s:", rp)
        ri = _orgm_sel(E[k, 1..m]' :> 1e-9)
        for (i = 1; i <= min((rows(ri), maxd)); i++) printf("  %s = {res}%s{txt}", rl[ri[i]], _orgm_f(E[k, ri[i]], fmt))
        if (rows(ri) > maxd) printf("  ...")
        printf("\n{txt}    %s:", cp)
        ri = _orgm_sel(E[k, (m + 1)..(m + n)]' :> 1e-9)
        for (j = 1; j <= min((rows(ri), maxd)); j++) printf("  %s = {res}%s{txt}", cl[ri[j]], _orgm_f(E[k, m + ri[j]], fmt))
        if (rows(ri) > maxd) printf("  ...")
        printf("\n{txt}    Expected payoffs: %s = {res}%s{txt}, %s = {res}%s\n",
               rp, _orgm_f(E[k, m + n + 1], fmt), cp, _orgm_f(E[k, m + n + 2], fmt))
    }
    if (ne > maxd) printf("\n{txt}  ... %g equilibria in total; all are in r(ne) or saving().\n", ne)
    if (ne > 0 & useenum) {
        printf("\n{txt}  Note: support enumeration finds every equilibrium of a nondegenerate game;\n")
        printf("{txt}  in degenerate games equilibria may form continua and only extreme ones are listed.\n")
    }

    if (ne > 0) _orgm_post(st_local("NE"), E, ("ne" :+ strofreal(1::ne)),
                           (("x_" :+ rl) \ ("y_" :+ cl) \ "u_row" \ "u_col"))
    _orgm_post(st_local("RED"), RA, rl[rk], cl[ck])
    st_numscalar(st_local("NNE"), ne)
    st_numscalar(st_local("NPURE"), npure)
    st_numscalar(st_local("REG"), maxreg)

    _orgm_keepbi(E, rl, cl, m, n)
}

void _orgm_keepbi(real matrix E, string colvector rl, string colvector cl,
                  real scalar m, real scalar n)
{
    external string colvector _orgm_S1, _orgm_S2
    external real matrix _orgm_N
    real scalar k, i, j, r
    real colvector ri, cj
    // long format: one row per equilibrium x strategy with positive probability
    r = 0
    for (k = 1; k <= rows(E); k++) r = r + sum(E[k, 1..(m + n)] :> 1e-12)
    _orgm_S1 = J(r, 1, "")
    _orgm_S2 = J(r, 1, "")
    _orgm_N  = J(r, 5, .)
    r = 0
    for (k = 1; k <= rows(E); k++) {
        ri = _orgm_sel(E[k, 1..m]' :> 1e-12)
        for (i = 1; i <= rows(ri); i++) {
            r++
            _orgm_S1[r] = "row"
            _orgm_S2[r] = rl[ri[i]]
            _orgm_N[r, .] = (k, E[k, ri[i]], E[k, m + n + 1], E[k, m + n + 2],
                             (max(E[k, 1..m]) > 1 - 1e-9 & max(E[k, (m + 1)..(m + n)]) > 1 - 1e-9))
        }
        cj = _orgm_sel(E[k, (m + 1)..(m + n)]' :> 1e-12)
        for (j = 1; j <= rows(cj); j++) {
            r++
            _orgm_S1[r] = "column"
            _orgm_S2[r] = cl[cj[j]]
            _orgm_N[r, .] = (k, E[k, m + cj[j]], E[k, m + n + 1], E[k, m + n + 2],
                             (max(E[k, 1..m]) > 1 - 1e-9 & max(E[k, (m + 1)..(m + n)]) > 1 - 1e-9))
        }
    }
}

// write the kept results to the (cleared) dataset in memory
void _orgm_save()
{
    external string colvector _orgm_S1, _orgm_S2
    external real matrix _orgm_N
    real scalar r
    real rowvector idx
    string scalar t1, t2
    r  = rows(_orgm_S1)
    t1 = "str" + strofreal(max((1, (r > 0 ? max(strlen(_orgm_S1)) : 1))))
    t2 = "str" + strofreal(max((1, (r > 0 ? max(strlen(_orgm_S2)) : 1))))
    if (r > 0) st_addobs(r)
    if (cols(_orgm_N) == 4) {
        idx = st_addvar(t1, "player")
        if (r > 0) st_sstore(., idx, _orgm_S1)
        idx = st_addvar(t2, "strategy")
        if (r > 0) st_sstore(., idx, _orgm_S2)
        idx = st_addvar(("byte", "double", "double", "double"), ("player_id", "prob", "expected_payoff", "value"))
        if (r > 0) st_store(., idx, _orgm_N)
    }
    else {
        idx = st_addvar("long", "equilibrium")
        if (r > 0) st_store(., idx, _orgm_N[., 1])
        idx = st_addvar(t1, "player")
        if (r > 0) st_sstore(., idx, _orgm_S1)
        idx = st_addvar(t2, "strategy")
        if (r > 0) st_sstore(., idx, _orgm_S2)
        idx = st_addvar(("double", "double", "double", "byte"), ("prob", "payoff_row", "payoff_col", "pure"))
        if (r > 0) st_store(., idx, _orgm_N[., 2..5])
    }
}

void _orgm_showsupport(real rowvector row, real rowvector Ii, real rowvector Jj,
                       real colvector rk, real colvector ck, string colvector rl,
                       string colvector cl, real scalar m, real scalar n,
                       string scalar rp, string scalar cp, string scalar fmt)
{
    real scalar i, k
    k = cols(Ii)
    printf("{txt}  Support (")
    for (i = 1; i <= k; i++) printf(" %s", rl[rk[Ii[i]]])
    printf(" ) x (")
    for (i = 1; i <= k; i++) printf(" %s", cl[ck[Jj[i]]])
    printf(" )\n")
    printf("{txt}    %s's mix makes %s indifferent:", cp, rp)
    for (i = 1; i <= k; i++) printf(" E[%s] =", rl[rk[Ii[i]]])
    printf(" {res}%s{txt}\n", _orgm_f(row[m + n + 1], fmt))
    printf("{txt}    %s's mix makes %s indifferent:", rp, cp)
    for (i = 1; i <= k; i++) printf(" E[%s] =", cl[ck[Jj[i]]])
    printf(" {res}%s{txt}\n", _orgm_f(row[m + n + 2], fmt))
}

end
