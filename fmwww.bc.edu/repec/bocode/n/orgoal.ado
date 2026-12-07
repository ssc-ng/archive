*! orgoal version 1.1.2  02dec2026
*! Goal programming: preemptive (lexicographic) and weighted (Archimedean)
*! models with deviational variables, hard (system) constraints, optional
*! normalisation, integer and binary decision variables, stage-by-stage
*! display with simplex tableaux, and a graphical solution for two-variable
*! problems.
*! Author: Dr. Yusuf Toyin Yusuf, Department of Economics and Development
*!         Studies, Kwara State University, Malete, Nigeria
*!         yusuf.yusuf@kwasu.edu.ng

program define orgoal, rclass
    version 15.0
    local cmdline `"orgoal `0'"'
    syntax [varlist(numeric default=none)] [if] [in] [,              ///
        A(name) B(string) TYpe(string) PRIority(string) Weight(string) ///
        RHSvar(varname numeric) TYPEVar(varname string)              ///
        PRIOVar(varname numeric) WEIGHTVar(varname numeric)          ///
        ROWid(varname) GLabels(string) XNames(string)                ///
        METhod(string) NORMalize NOLOG TABleau GRaph                 ///
        INTeger(numlist integer >0) BINary(numlist integer >0)       ///
        MAXNodes(integer 100000) MAXITer(integer 0)                  ///
        MAXDisplay(integer 30) SAVing(string)                        ///
        TOLerance(real 1e-9) Format(string) * ]

    local graphopts `options'
    if "`format'" == "" local format "%9.4f"
    capture confirm format `format'
    if _rc {
        di as err "invalid format(): `format'"
        exit 198
    }
    local method = lower(trim("`method'"))
    if "`method'" == "" local method "preemptive"
    if inlist("`method'", "lexicographic", "lex", "pre") local method "preemptive"
    if inlist("`method'", "archimedean", "wgp", "w") local method "weighted"
    if !inlist("`method'", "preemptive", "weighted") {
        di as err "method() must be {bf:preemptive} or {bf:weighted}"
        exit 198
    }

    tempname AM BM TY PR WT
    if "`varlist'" != "" {
        if "`a'" != "" | `"`b'"' != "" | `"`type'"' != "" | `"`priority'"' != "" | `"`weight'"' != "" {
            di as err "with a {it:varlist} use rhsvar(), typevar(), priovar() and weightvar()"
            exit 198
        }
        if "`rhsvar'" == "" | "`typevar'" == "" {
            di as err "{bf:rhsvar()} and {bf:typevar()} are required with a {it:varlist}"
            exit 198
        }
        marksample touse
        markout `touse' `rhsvar'
        markout `touse' `typevar', strok
        quietly count if `touse'
        if r(N) == 0 error 2000
        tempvar s code pv wv
        quietly gen `s' = lower(subinstr(trim(`typevar'), " ", "", .)) if `touse'
        quietly gen byte `code' = .
        quietly replace `code' = 1 if inlist(`s', "<=", "<", "l", "le") & `touse'
        quietly replace `code' = 2 if inlist(`s', ">=", ">", "g", "ge") & `touse'
        quietly replace `code' = 3 if inlist(`s', "=", "==", "e", "eq") & `touse'
        quietly replace `code' = 4 if inlist(`s', "under", "u", "atleast", "min") & `touse'
        quietly replace `code' = 5 if inlist(`s', "over", "o", "atmost", "max") & `touse'
        quietly replace `code' = 6 if inlist(`s', "both", "b", "exact", "target") & `touse'
        quietly count if `touse' & missing(`code')
        if r(N) > 0 {
            di as err "typevar() must hold <=, >=, = (hard constraints) or under, over, both (goals)"
            exit 198
        }
        if "`priovar'" != "" quietly gen double `pv' = cond(missing(`priovar'), 1, `priovar') if `touse'
        else quietly gen double `pv' = 1 if `touse'
        if "`weightvar'" != "" quietly gen double `wv' = cond(missing(`weightvar'), 1, `weightvar') if `touse'
        else quietly gen double `wv' = 1 if `touse'
        local codevar `code'
        local priovar2 `pv'
        local weightvar2 `wv'
        if "`xnames'" == "" local xnames `varlist'
    }
    else {
        if "`a'" == "" | `"`b'"' == "" | `"`type'"' == "" {
            di as err "specify a(), b() and type(), or use a {it:varlist}"
            exit 198
        }
        capture confirm matrix `a'
        if _rc {
            di as err "matrix `a' not found"
            exit 111
        }
        matrix `AM' = `a'
        local mm = rowsof(`AM')
        _orgl_vec `BM' `"`b'"' "b"
        matrix `BM' = `BM''
        if rowsof(`BM') != `mm' {
            di as err "b() must have `mm' elements"
            exit 503
        }
        if `: word count `type'' != `mm' {
            di as err "type() must contain `mm' entries"
            exit 198
        }
        matrix `TY' = J(`mm', 1, .)
        forvalues i = 1/`mm' {
            local s = lower(`"`: word `i' of `type''"')
            if inlist(`"`s'"', "<=", "<", "l", "le")                    matrix `TY'[`i', 1] = 1
            else if inlist(`"`s'"', ">=", ">", "g", "ge")               matrix `TY'[`i', 1] = 2
            else if inlist(`"`s'"', "=", "==", "e", "eq")               matrix `TY'[`i', 1] = 3
            else if inlist(`"`s'"', "under", "u", "atleast", "min")     matrix `TY'[`i', 1] = 4
            else if inlist(`"`s'"', "over", "o", "atmost", "max")       matrix `TY'[`i', 1] = 5
            else if inlist(`"`s'"', "both", "b", "exact", "target")     matrix `TY'[`i', 1] = 6
            else {
                di as err `"type(): invalid entry `s'"'
                exit 198
            }
        }
        if `"`priority'"' != "" {
            _orgl_vec `PR' `"`priority'"' "priority"
            matrix `PR' = `PR''
            if rowsof(`PR') != `mm' {
                di as err "priority() must have `mm' elements (use . for hard constraints)"
                exit 503
            }
        }
        else matrix `PR' = J(`mm', 1, 1)
        if `"`weight'"' != "" {
            _orgl_vec `WT' `"`weight'"' "weight"
            matrix `WT' = `WT''
            if rowsof(`WT') != `mm' {
                di as err "weight() must have `mm' elements (use . for hard constraints)"
                exit 503
            }
        }
        else matrix `WT' = J(`mm', 1, 1)
        if "`xnames'" == "" {
            local cn : colnames `AM'
            local first : word 1 of `cn'
            if "`first'" == "c1" {
                forvalues j = 1/`=colsof(`AM')' {
                    local xnames `xnames' x`j'
                }
            }
            else local xnames `cn'
        }
        if "`glabels'" == "" {
            local rn : rownames `AM'
            local first : word 1 of `rn'
            if "`first'" != "r1" local glabels `rn'
        }
    }
    if "`varlist'" != "" {
        local source "data"
        local n : word count `varlist'
        quietly count if `touse'
        local mm = r(N)
    }
    else {
        local source "matrix"
        local n  = colsof(`AM')
        local mm = rowsof(`AM')
        if matmissing(`AM') | matmissing(`BM') {
            di as err "missing values in the coefficients or right-hand sides"
            exit 504
        }
    }
    if "`glabels'" != "" & `: word count `glabels'' != `mm' {
        di as err "glabels() must contain `mm' labels"
        exit 198
    }
    if `: word count `xnames'' != `n' {
        di as err "xnames() must contain `n' names"
        exit 198
    }
    if `maxnodes' < 1 | `maxiter' < 0 | `maxdisplay' < 1 {
        di as err "maxnodes(), maxiter() and maxdisplay() must be positive"
        exit 198
    }
    tempname INT UB
    matrix `INT' = J(1, `n', 0)
    matrix `UB'  = J(1, `n', .)
    if "`integer'" != "" {
        foreach j of numlist `integer' {
            if `j' > `n' {
                di as err "integer(): variable index `j' exceeds `n'"
                exit 198
            }
            matrix `INT'[1, `j'] = 1
        }
    }
    if "`binary'" != "" {
        foreach j of numlist `binary' {
            if `j' > `n' {
                di as err "binary(): variable index `j' exceeds `n'"
                exit 198
            }
            matrix `INT'[1, `j'] = 1
            matrix `UB'[1, `j']  = 1
        }
    }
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
    if c(stata_version) < 16 local maxmat = c(matsize)
    else                     local maxmat = 65534

    tempname X DM DP GT ACH STATUS GPTS GSEG VIOL NODES
    local showlog = ("`nolog'" == "")
    local showtab = ("`tableau'" != "")
    local norm    = ("`normalize'" != "")
    local wantg   = ("`graph'" != "")
    if `wantg' & `n' != 2 {
        di as txt "(graph ignored: the graphical solution needs exactly two decision variables)"
        local wantg = 0
    }
    mata: _orgl_main()

    local stat = scalar(`STATUS')
    if `wantg' & `stat' == 0 {
        _orgl_g2 `GPTS' `GSEG' `"`xnames'"' `"`graphopts'"'
    }

    if `"`savefile'"' != "" & `stat' == 0 {
        preserve
        quietly {
            clear
            mata: _orgl_save()
            label data "orgoal goal attainment"
            save `"`savefile'"', `savereplace'
        }
        restore
        di as txt `"(goal table saved to `savefile')"'
    }

    return scalar status = `stat'
    return local  method "`method'"
    return local  xnames "`xnames'"
    return local  glabels "`glabels_used'"
    return local  source "`source'"
    return local version "1.1.2"
    return local  cmdline `"`cmdline'"'
    if `stat' == 0 {
        return scalar maxviol = scalar(`VIOL')
        return scalar nodes   = scalar(`NODES')
        foreach M in X DM DP GT ACH {
            capture confirm matrix ``M''
            if !_rc {
                local rn = cond("`M'" == "X", "x", cond("`M'" == "DM", "dminus", cond("`M'" == "DP", "dplus", cond("`M'" == "GT", "goals", "achieve"))))
                return matrix `rn' = ``M'', copy
            }
        }
    }
end

* ---------------------------------------------------------------------------
program define _orgl_vec
    version 15.0
    args out spec what
    capture confirm matrix `spec'
    if !_rc {
        matrix `out' = `spec'
        if colsof(`out') == 1 & rowsof(`out') > 1 matrix `out' = `out''
        if rowsof(`out') != 1 {
            di as err "`what'() must be a vector"
            exit 503
        }
        exit
    }
    local spec : subinstr local spec "," " ", all
    local list
    foreach t of local spec {
        if "`t'" == "." local list `list' .
        else {
            capture confirm number `t'
            if _rc {
                di as err "`what'(): `t' is not a number (give a numlist or a matrix name)"
                exit 198
            }
            local list `list' `t'
        }
    }
    if "`list'" == "" {
        di as err "`what'() is empty"
        exit 198
    }
    local list : subinstr local list " " ",", all
    matrix `out' = (`list')
end

* ---------------------------------------------------------------------------
program define _orgl_g2
    version 15.0
    args P S xnames gopts
    local x1 : word 1 of `xnames'
    local x2 : word 2 of `xnames'
    preserve
    quietly {
        clear
        set obs `=max(rowsof(`P'), rowsof(`S'))'
        svmat double `P', names(col)
        svmat double `S', names(col)
        gen str20 slbl = cond(role == 1, "H", "G") + string(sid) if role < .
    }
    local plots
    local leg
    local k = 0
    quietly count if role == 1
    if r(N) > 0 {
        local ++k
        local plots `plots' (pcspike sy1 sx1 sy2 sx2 if role == 1, lcolor(black) lwidth(medthick))
        local leg `leg' `k' "Hard constraint"
    }
    quietly count if role == 2
    if r(N) > 0 {
        local ++k
        local plots `plots' (pcspike sy1 sx1 sy2 sx2 if role == 2, lcolor(navy) lpattern(dash))
        local leg `leg' `k' "Goal line"
    }
    quietly count if role < .
    if r(N) > 0 {
        local ++k
        local plots `plots' (scatter sy2 sx2 if role < ., msymbol(none) mlabel(slbl) mlabpos(1) mlabsize(small) mlabcolor(maroon))
    }
    local ++k
    local plots `plots' (scatter p2 p1, msymbol(D) msize(large) mcolor(red))
    local leg `leg' `k' "Goal programming solution"
    twoway `plots', legend(order(`leg') rows(1) size(small)) ///
        xtitle("`x1'") ytitle("`x2'") title("Graphical goal programming") ///
        note("H# = hard constraint row #, G# = goal row #") `gopts'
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
real colvector _orgl_sel(real vector v)
{
    real vector k
    if (length(v) == 0) return(J(0, 1, .))
    k = selectindex(v)
    if (length(k) == 0) return(J(0, 1, .))
    return(colshape(k, 1))
}

// widen a %w.df format so that the largest value in M prints in fixed notation
string scalar _orgl_fmtw(real matrix M, string scalar fmt)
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

string scalar _orgl_f(real scalar x, string scalar fmt)
{
    if (x >= .) return(".")
    if (abs(x) < 1e-12) x = 0
    return(strtrim(sprintf(_orgl_fmtw(x, fmt), x)))
}

// make labels valid, unique and at most 32 characters
string colvector _orgl_labels(string colvector s, string scalar pre)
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
void _orgl_showmat(real matrix M, string colvector rl, string colvector cl,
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
    stata("matlist " + nm + ", format(" + _orgl_fmtw(M, fmt) + ") border(rows) rowtitle(" + rtitle + ")")
    stata("capture matrix drop " + nm)
}

// Gauss-Jordan pivot on (r, e): rank-one update of the rows that change only
void _orgl_pivot(real matrix T, real scalar r, real scalar e)
{
    real rowvector pr
    real colvector cv, nz
    real matrix U
    pr = T[r, .] :/ T[r, e]
    cv = T[., e]
    cv[r] = 0
    nz = _orgl_sel(cv :!= 0)
    if (rows(nz) > 0) {
        U = T[nz, .] - cv[nz] * pr
        T[nz, .] = U :* (abs(U) :>= 1e-13)
    }
    T[r, .] = pr :* (abs(pr) :>= 1e-13)
}

void _orgl_tab(real matrix T, real rowvector basis, string rowvector vn,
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
    stata("matlist " + nm + ", format(" + _orgl_fmtw(T, fmt) + ") border(rows) rowtitle(Basis) lines(rowtotal)")
    stata("capture matrix drop " + nm)
}

// primal simplex on a tableau whose last row is z - c'x = 0 (maximisation)
// Dantzig's rule with smallest-basis-index tie breaking; switches to
// Bland's rule (anti-cycling) after half of the iteration budget.
// returns 0 optimal, 2 unbounded, 3 iteration limit
real scalar _orgl_simplex(real matrix T, real rowvector basis, real rowvector allowed,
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
    if (show) _orgl_tab(T, basis, vn, fmt, "Initial tableau", zname)
    while (1) {
        it++
        if (it > maxit) return(3)
        obj = T[m + 1, 1..N] :* allowed
        if (it > maxit / 2) {
            idx = _orgl_sel(obj :< -tol)
            if (rows(idx) == 0) return(0)
            e = idx[1]
        }
        else {
            best = min(obj)
            if (best >= -tol) return(0)
            idx = _orgl_sel(obj :== best)
            e = idx[1]
        }
        if (m == 0) return(2)
        col = T[1..m, e]
        pos = _orgl_sel(col :> tol)
        if (rows(pos) == 0) return(2)
        q    = T[pos, N + 1] :/ col[pos]
        qmin = min(q)
        cand = pos[_orgl_sel(q :<= qmin + 1e-12 * (1 + abs(qmin)))]
        r = cand[1]
        for (i = 2; i <= rows(cand); i++) if (basis[cand[i]] < basis[r]) r = cand[i]
        if (show) {
            printf("{txt}Iteration %g: entering {res}%s{txt}, leaving {res}%s{txt}, pivot = {res}%s\n",
                   it, vn[e], vn[basis[r]], _orgl_f(T[r, e], fmt))
        }
        _orgl_pivot(T, r, e)
        basis[r] = e
        rhs = T[1..m, N + 1]
        T[1..m, N + 1] = rhs :* (1 :- ((rhs :< 0) :& (rhs :> -1e-9)))
        if (show) _orgl_tab(T, basis, vn, fmt, "Tableau after iteration " + strofreal(it), zname)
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
real scalar _orgl_lp(real rowvector c, real matrix A0, real colvector b0,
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
    oidx = _orgl_sel(keep)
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
        st = _orgl_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "w", maxit)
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
                    _orgl_pivot(T, i, piv)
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
    st = _orgl_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "z", maxit)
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
real scalar _orgl_viol(real matrix A, real colvector b, real colvector sg, real rowvector x)
{
    real colvector lhs, sc, v
    if (rows(A) == 0) return(0)
    lhs = A * x'
    sc  = rowmax((J(rows(b), 1, 1), abs(b)))
    v   = (sg :== 1) :* (lhs - b) + (sg :== 2) :* (b - lhs) + (sg :== 3) :* abs(lhs - b)
    return(max((0, max(v :/ sc))))
}

// clip the line a1*x + a2*y = bb to the box [0,X1] x [0,X2]; returns 1 x 4 or 1 x 0
real rowvector _orgl_clip(real scalar a1, real scalar a2, real scalar bb,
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
real scalar _orgl_now()
{
    return(clock(c("current_date") + " " + c("current_time"), "DMYhms") / 1000)
}

// =================================================================== orgoal

void _orgl_load(real matrix A, real colvector b, real colvector ty,
                real colvector pr, real colvector wt, string colvector gl)
{
    string scalar touse, rid
    if (st_local("source") == "matrix") {
        A  = st_matrix(st_local("AM"))
        b  = st_matrix(st_local("BM"))
        ty = st_matrix(st_local("TY"))
        pr = st_matrix(st_local("PR"))
        wt = st_matrix(st_local("WT"))
        if (st_local("glabels") != "") gl = tokens(st_local("glabels"))'
        else gl = "R" :+ strofreal(1::rows(A))
    }
    else {
        touse = st_local("touse")
        A  = st_data(., tokens(st_local("varlist")), touse)
        b  = st_data(., st_local("rhsvar"), touse)
        ty = st_data(., st_local("codevar"), touse)
        pr = st_data(., st_local("priovar2"), touse)
        wt = st_data(., st_local("weightvar2"), touse)
        rid = st_local("rowid")
        if (st_local("glabels") != "") gl = tokens(st_local("glabels"))'
        else if (rid != "") {
            if (st_isstrvar(rid)) gl = st_sdata(., rid, touse)
            else gl = strofreal(st_data(., rid, touse), "%18.0g")
        }
        else gl = "R" :+ strofreal(1::rows(A))
    }
    if (hasmissing(A) | hasmissing(b)) {
        printf("{err}missing values in the coefficients or targets\n")
        exit(error(504))
    }
    gl = _orgl_labels(gl, "R")
    st_local("glabels_used", invtokens(gl'))
}

// silent depth-first branch and bound used inside each goal-programming stage
// (maximises c'x).  Returns 0 optimal, 1 infeasible, 2 unbounded, 3 limit reached
real scalar _orgl_milp(real rowvector c, real matrix A, real colvector b,
                       real colvector sg, real rowvector ub0, real rowvector intm,
                       real rowvector x, real scalar z, real scalar maxnodes,
                       real scalar tol, real scalar maxit, real scalar nodes)
{
    real matrix LBs, UBs
    real colvector pb, du
    real rowvector lb, ub, xx, fr
    real scalar k, st, zz, inc, has, j, f, top, lim
    string rowvector xn
    xn = "v" :+ strofreal(1..cols(c))
    LBs = J(1, cols(c), 0)
    UBs = ub0
    pb  = .
    top = 1
    inc = .
    has = 0
    lim = 0
    x = J(1, cols(c), .)
    z = .
    xx = J(1, cols(c), .)
    zz = .
    du = J(0, 1, .)
    while (top > 0) {
        lb = LBs[top, .]
        ub = UBs[top, .]
        k  = pb[top]
        if (top > 1) {
            LBs = LBs[1..(top - 1), .]
            UBs = UBs[1..(top - 1), .]
            pb  = pb[1..(top - 1)]
        }
        else {
            LBs = J(0, cols(c), .)
            UBs = J(0, cols(c), .)
            pb  = J(0, 1, .)
        }
        top--
        if (has) {
            if (k <= inc + 1e-9 * max((1, abs(inc)))) continue
        }
        nodes++
        if (nodes > maxnodes) {
            lim = 1
            break
        }
        st = _orgl_lp(c, A, b, sg, lb, ub, xx, zz, du, 0, xn, "%9.4f", tol, maxit)
        if (st == 2) return(2)
        if (st != 0) continue
        if (has) {
            if (zz <= inc + 1e-9 * max((1, abs(inc)))) continue
        }
        fr = intm :* (abs(xx - round(xx)) :> 1e-6)
        if (sum(fr) == 0) {
            has = 1
            inc = zz
            x = xx
            for (j = 1; j <= cols(c); j++) if (intm[j]) x[j] = round(xx[j])
            continue
        }
        j = _orgl_first(_orgl_sel(fr))
        f = floor(xx[j])
        // up child first on the stack, so the down child is explored first
        LBs = LBs \ lb
        UBs = UBs \ ub
        LBs[top + 1, j] = f + 1
        pb  = pb \ zz
        LBs = LBs \ lb
        UBs = UBs \ ub
        UBs[top + 2, j] = f
        pb  = pb \ zz
        top = top + 2
    }
    if (!has) return(lim ? 3 : 1)
    z = inc
    return(lim ? 3 : 0)
}

real scalar _orgl_first(real vector v)
{
    return(v[1])
}

void _orgl_post(string scalar nm, real matrix M, string colvector rl, string colvector cl)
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

void _orgl_main()
{
    real matrix A, Aall, P, S
    real colvector b, ty, pr, wt, gidx, hidx, sall, ball, levels, scale, achv, du
    real rowvector cost, x, dm, dp, xrow, lbv, ubv, seg, intN, ubN, intm, ub0
    real scalar n, m, k, i, j, g, r, N, show, tab, norm, wgt, tol, st, z, ach
    real scalar L, nlev, lv, X1, X2, t, maxd, maxit, maxnodes, nodes, isint, viol
    string rowvector xn, vn
    string colvector gl
    string scalar fmt, method, expr

    A = J(0, 0, .)
    b = J(0, 1, .)
    ty = J(0, 1, .)
    pr = J(0, 1, .)
    wt = J(0, 1, .)
    gl = J(0, 1, "")
    _orgl_load(A, b, ty, pr, wt, gl)
    xn  = tokens(st_local("xnames"))
    fmt = st_local("format")
    method = st_local("method")
    show = strtoreal(st_local("showlog"))
    tab  = strtoreal(st_local("showtab"))
    norm = strtoreal(st_local("norm"))
    tol  = strtoreal(st_local("tolerance"))
    maxd = strtoreal(st_local("maxdisplay"))
    maxit = strtoreal(st_local("maxiter"))
    maxnodes = strtoreal(st_local("maxnodes"))
    intm = st_matrix(st_local("INT"))
    ub0  = st_matrix(st_local("UB"))
    wgt  = (method == "weighted")
    isint = (sum(intm) > 0)
    n = cols(A)
    m = rows(A)
    nodes = 0
    du = J(0, 1, .)

    gidx = _orgl_sel(ty :>= 4)
    hidx = _orgl_sel(ty :<= 3)
    k = rows(gidx)
    if (k == 0) {
        printf("{err}no goal rows: give at least one row of type under, over or both\n")
        exit(error(198))
    }
    for (g = 1; g <= k; g++) {
        r = gidx[g]
        if (pr[r] >= .) pr[r] = 1
        if (wt[r] >= .) wt[r] = 1
        if (wt[r] < 0) {
            printf("{err}weights must be non-negative (goal %s)\n", gl[r])
            exit(error(198))
        }
    }

    // ---- variables: x (n), then (d-, d+) for each goal
    N  = n + 2 * k
    vn = (xn, J(1, 2 * k, ""))
    for (g = 1; g <= k; g++) {
        vn[n + 2 * g - 1] = "dm" + strofreal(g)
        vn[n + 2 * g]     = "dp" + strofreal(g)
    }
    intN = (intm, J(1, 2 * k, 0))
    ubN  = (ub0, J(1, 2 * k, .))

    // ---- constraint system (built in one step)
    Aall = J(k + rows(hidx), N, 0)
    Aall[1..k, 1..n] = A[gidx, .]
    for (g = 1; g <= k; g++) {
        Aall[g, n + 2 * g - 1] = 1
        Aall[g, n + 2 * g]     = -1
    }
    ball = b[gidx]
    sall = J(k, 1, 3)
    if (rows(hidx) > 0) {
        Aall[(k + 1)..(k + rows(hidx)), 1..n] = A[hidx, .]
        ball = ball \ b[hidx]
        sall = sall \ ty[hidx]
    }

    scale = J(k, 1, 1)
    if (norm) {
        for (g = 1; g <= k; g++) {
            if (abs(b[gidx[g]]) > 1e-12) scale[g] = 100 / abs(b[gidx[g]])
        }
    }
    if (tab & N + rows(Aall) > 60) {
        printf("{txt}(tableaux not displayed: the problem is too large for readable tableaux; limit 60 columns)\n")
        tab = 0
    }
    if (tab & isint) {
        printf("{txt}(tableaux are not displayed for integer goal programmes)\n")
        tab = 0
    }

    // ---- header
    printf("\n{txt}{hline 78}\n")
    printf("{res}Goal programming{txt} (%s%s%s)\n", (wgt ? "weighted / Archimedean" : "preemptive / lexicographic"),
           (norm ? ", deviations normalised as percent of target" : ""), (isint ? ", integer variables" : ""))
    printf("{txt}{hline 78}\n")
    if (n <= 12) printf("{txt}Decision variables: %s (all >= 0)\n", invtokens(xn))
    else printf("{txt}Decision variables: %g (all >= 0)\n", n)
    if (isint) printf("{txt}Integer variables: %g of %g (each stage is solved by branch and bound)\n", sum(intm), n)
    printf("{txt}Each goal row i becomes  a_i'x + dm_i - dp_i = target_i  with dm_i, dp_i >= 0\n")
    printf("{txt}(dm = under-achievement, dp = over-achievement).\n\n")
    if (k <= maxd) {
        printf("{txt}%-12s %-6s %10s %8s %8s   %s\n", "Goal", "Type", "Target", "Priority", "Weight", "Penalised deviation")
        for (g = 1; g <= k; g++) {
            r = gidx[g]
            printf("{txt}%-12s %-6s %10s %8s %8s   %s\n", abbrev(gl[r], 12),
                   (ty[r] == 4 ? "under" : (ty[r] == 5 ? "over" : "both")),
                   _orgl_f(b[r], "%10.0g"), (wgt ? "-" : "P" + strofreal(pr[r])), _orgl_f(wt[r], "%8.0g"),
                   (ty[r] == 4 ? "dm" + strofreal(g) : (ty[r] == 5 ? "dp" + strofreal(g) : "dm" + strofreal(g) + " + dp" + strofreal(g))))
        }
    }
    else printf("{txt}%g goals (listing suppressed; see r(goals))\n", k)
    if (rows(hidx) > 0) printf("{txt}Hard (system) constraints: %g row(s) that must be satisfied.\n", rows(hidx))

    // ---- stages
    if (wgt) levels = 1
    else levels = uniqrows(pr[gidx])
    nlev = rows(levels)
    achv = J(nlev, 1, .)
    lbv = J(1, N, 0)
    x = J(1, N, .)
    st = 0
    for (L = 1; L <= nlev; L++) {
        lv = levels[L]
        cost = J(1, N, 0)
        expr = ""
        for (g = 1; g <= k; g++) {
            r = gidx[g]
            if (!wgt & pr[r] != lv) continue
            if (ty[r] == 4 | ty[r] == 6) {
                cost[n + 2 * g - 1] = cost[n + 2 * g - 1] + wt[r] * scale[g]
                if (strlen(expr) < 200) expr = expr + (expr == "" ? "" : " + ") + _orgl_f(wt[r] * scale[g], "%9.4g") + " dm" + strofreal(g)
            }
            if (ty[r] == 5 | ty[r] == 6) {
                cost[n + 2 * g] = cost[n + 2 * g] + wt[r] * scale[g]
                if (strlen(expr) < 200) expr = expr + (expr == "" ? "" : " + ") + _orgl_f(wt[r] * scale[g], "%9.4g") + " dp" + strofreal(g)
            }
        }
        if (strlen(expr) >= 200) expr = expr + " + ..."
        if (show) {
            printf("\n{txt}{hline 78}\n")
            if (wgt) printf("{res}Weighted model{txt}: minimise  %s\n", expr)
            else {
                printf("{res}Stage %g: priority level P%s{txt}\n", L, strofreal(lv))
                printf("{txt}  Minimise  %s\n", expr)
                if (L > 1) printf("{txt}  subject to all constraints plus the achievement levels of P%s ... P%s held fixed\n",
                                  strofreal(levels[1]), strofreal(levels[L - 1]))
            }
        }
        if (expr == "") {
            achv[L] = 0
            continue
        }
        z = .
        if (isint) st = _orgl_milp(-cost, Aall, ball, sall, ubN, intN, x, z, maxnodes, tol, maxit, nodes)
        else       st = _orgl_lp(-cost, Aall, ball, sall, lbv, ubN, x, z, du, tab, vn, fmt, tol, maxit)
        if (st == 1) {
            printf("{err}  The hard constraints%s are infeasible; no solution exists.\n", (isint ? " (with the integer restrictions)" : ""))
            break
        }
        if (st == 3 & isint & z < .) {
            printf("{err}  Node limit maxnodes(%g) reached at this stage; the best solution found is used.\n", maxnodes)
            st = 0
        }
        if (st != 0) {
            printf("{err}  The problem could not be solved at this stage (status %g); raise maxiter() or maxnodes().\n", st)
            break
        }
        ach = -z
        if (abs(ach) < 1e-10) ach = 0
        achv[L] = ach
        if (show) {
            printf("{txt}  Solution:")
            for (j = 1; j <= min((n, maxd)); j++) printf("  %s = {res}%s{txt}", xn[j], _orgl_f(x[j], fmt))
            if (n > maxd) printf("  ...")
            printf("\n{txt}  Achievement (weighted deviation) at this level = {res}%s{txt}", _orgl_f(ach, fmt))
            if (ach == 0) printf("  -> goals at this level fully achieved\n")
            else printf("  -> goals at this level not fully achieved\n")
        }
        if (!wgt & L < nlev) {
            Aall = Aall \ cost
            ball = ball \ (ach + 1e-7 * max((1, abs(ach))))
            sall = sall \ 1
        }
    }

    if (st != 0) {
        st_numscalar(st_local("STATUS"), (st == 1 ? 1 : 2))
        return
    }

    // ---- report
    xrow = x[1..n]
    dm = J(1, k, 0)
    dp = J(1, k, 0)
    for (g = 1; g <= k; g++) {
        dm[g] = x[n + 2 * g - 1]
        dp[g] = x[n + 2 * g]
    }
    P = J(k, 8, .)
    P[., 1] = (wgt ? J(k, 1, .) : pr[gidx])
    P[., 2] = wt[gidx]
    P[., 3] = b[gidx]
    P[., 4] = A[gidx, .] * xrow'
    P[., 5] = dm'
    P[., 6] = dp'
    for (g = 1; g <= k; g++) {
        r = gidx[g]
        if (ty[r] == 4)      P[g, 7] = dm[g]
        else if (ty[r] == 5) P[g, 7] = dp[g]
        else                 P[g, 7] = dm[g] + dp[g]
    }
    P[., 8] = (P[., 7] :<= 1e-7 * rowmax((J(k, 1, 1), abs(P[., 3]))))
    printf("\n{txt}{hline 78}\n{res}Final solution{txt}\n")
    for (j = 1; j <= min((n, maxd)); j++) printf("{txt}  %s = {res}%s\n", xn[j], _orgl_f(xrow[j], fmt))
    if (n > maxd) printf("{txt}  ... (%g variables; see r(x))\n", n)
    printf("\n{res}Goal attainment{txt}\n")
    _orgl_showmat(P, gl[gidx], ("Priority" \ "Weight" \ "Target" \ "Achieved" \
                  "Under_dm" \ "Over_dp" \ "Penalised" \ "Met"), fmt, "Goal", maxd, 10)
    printf("{txt}  Met = 1 when the penalised deviation is zero.  Goals met: {res}%g{txt} of {res}%g\n", sum(P[., 8]), k)
    if (!wgt) {
        printf("\n{txt}Achievement vector (P-levels in order):  ({res}")
        for (L = 1; L <= min((nlev, maxd)); L++) printf("%s%s", (L > 1 ? ", " : ""), _orgl_f(achv[L], fmt))
        if (nlev > maxd) printf(", ...")
        printf("{txt})\n")
    }
    else printf("\n{txt}Minimum weighted deviation = {res}%s\n", _orgl_f(achv[1], fmt))
    if (rows(hidx) > 0 & rows(hidx) <= maxd) {
        printf("\n{res}Hard constraints{txt}\n")
        for (i = 1; i <= rows(hidx); i++) {
            r = hidx[i]
            t = A[r, .] * xrow'
            printf("{txt}  %-12s LHS = {res}%s{txt}  %s  %s   slack = {res}%s\n", abbrev(gl[r], 12),
                   _orgl_f(t, fmt), (ty[r] == 1 ? "<=" : (ty[r] == 2 ? ">=" : "= ")), _orgl_f(b[r], fmt),
                   _orgl_f(abs(b[r] - t), fmt))
        }
    }
    viol = 0
    if (rows(hidx) > 0) viol = _orgl_viol(A[hidx, .], b[hidx], ty[hidx], xrow)
    printf("\n{txt}Feasibility check (max relative violation of hard constraints): {res}%s\n", _orgl_f(viol, "%9.2e"))
    if (isint) printf("{txt}Branch-and-bound nodes solved over all stages: {res}%g\n", nodes)

    // ---- returns
    _orgl_post(st_local("X"), xrow, J(0, 1, ""), xn')
    _orgl_post(st_local("DM"), dm, J(0, 1, ""), gl[gidx])
    _orgl_post(st_local("DP"), dp, J(0, 1, ""), gl[gidx])
    _orgl_post(st_local("GT"), P, gl[gidx], ("priority" \ "weight" \ "target" \ "achieved" \
               "dminus" \ "dplus" \ "penalised" \ "met"))
    _orgl_post(st_local("ACH"), achv', J(0, 1, ""), (wgt ? "weighted" : ("P" :+ strofreal(levels))))
    st_numscalar(st_local("VIOL"), viol)
    st_numscalar(st_local("NODES"), nodes)
    st_numscalar(st_local("STATUS"), 0)
    _orgl_keep(P, gl[gidx], ty[gidx])

    // ---- graph data (two variables)
    if (strtoreal(st_local("wantg")) & n == 2) {
        X1 = max((1.25 * xrow[1], 1))
        X2 = max((1.25 * xrow[2], 1))
        for (i = 1; i <= m; i++) {
            if (A[i, 1] > 1e-12 & b[i] / A[i, 1] > 0) X1 = max((X1, 1.1 * b[i] / A[i, 1]))
            if (A[i, 2] > 1e-12 & b[i] / A[i, 2] > 0) X2 = max((X2, 1.1 * b[i] / A[i, 2]))
        }
        S = J(0, 6, .)
        for (i = 1; i <= m; i++) {
            seg = _orgl_clip(A[i, 1], A[i, 2], b[i], X1, X2)
            if (cols(seg) == 4) S = S \ (seg, (ty[i] <= 3 ? 1 : 2), i)
        }
        if (rows(S) == 0) S = J(1, 6, .)
        st_matrix(st_local("GPTS"), xrow[1..2])
        st_matrixcolstripe(st_local("GPTS"), (J(2, 1, ""), ("p1" \ "p2")))
        st_matrix(st_local("GSEG"), S)
        st_matrixcolstripe(st_local("GSEG"), (J(6, 1, ""), ("sx1" \ "sy1" \ "sx2" \ "sy2" \ "role" \ "sid")))
    }
}

void _orgl_keep(real matrix P, string colvector gl, real colvector ty)
{
    external real matrix _orgl_P
    external string colvector _orgl_G, _orgl_T
    real scalar i
    _orgl_P = P
    _orgl_G = gl
    _orgl_T = J(rows(ty), 1, "both")
    for (i = 1; i <= rows(ty); i++) {
        if (ty[i] == 4) _orgl_T[i] = "under"
        else if (ty[i] == 5) _orgl_T[i] = "over"
    }
}

void _orgl_save()
{
    external real matrix _orgl_P
    external string colvector _orgl_G, _orgl_T
    real rowvector idx
    st_addobs(rows(_orgl_P))
    idx = st_addvar("str" + strofreal(max((1, max(strlen(_orgl_G))))), "goal")
    st_sstore(., idx, _orgl_G)
    idx = st_addvar("str5", "type")
    st_sstore(., idx, _orgl_T)
    idx = st_addvar(J(1, 8, "double"), ("priority", "weight", "target", "achieved", "dminus", "dplus", "penalised", "met"))
    st_store(., idx, _orgl_P)
}

end
