*! orip version 1.1.2  02dec2026
*! Integer and mixed-integer linear programming by branch and bound,
*! with every node, LP relaxation, branching decision and fathoming
*! rule shown step by step; optional simplex tableaux, shadow prices,
*! tree graph and graphical solution for two-variable problems.
*! Author: Dr. Yusuf Toyin Yusuf, Department of Economics and Development
*!         Studies, Kwara State University, Malete, Nigeria
*!         yusuf.yusuf@kwasu.edu.ng

program define orip, rclass
    version 15.0
    local cmdline `"orip `0'"'
    syntax [varlist(numeric default=none)] [if] [in] , C(string)     ///
        [ A(name) B(string) SENse(string)                            ///
          RHSvar(varname numeric) SENSEVar(varname string)           ///
          MAXimize MINimize                                          ///
          INTeger(numlist integer >0) BINary(numlist integer >0)     ///
          UPper(string) XNames(string)                               ///
          STRATegy(string) BRanch(string) DIRection(string)          ///
          MAXNodes(integer 100000) TIMElimit(real 0)                 ///
          MAXITer(integer 0) TOLerance(real 1e-9) INTTol(real 1e-6)  ///
          NOHEURistic LOGmax(integer 100) MAXDisplay(integer 30)     ///
          NOLOG TABleau TREE GRaph SAVing(string)                    ///
          Format(string) TREEOPts(string asis) * ]

    local graphopts `options'
    if "`maximize'" != "" & "`minimize'" != "" {
        di as err "specify only one of {bf:maximize} and {bf:minimize}"
        exit 198
    }
    local ismax = ("`minimize'" == "")
    if "`format'" == "" local format "%9.4f"
    capture confirm format `format'
    if _rc {
        di as err "invalid format(): `format'"
        exit 198
    }
    local strategy = lower(trim("`strategy'"))
    if "`strategy'" == "" local strategy "depth"
    if !inlist("`strategy'", "depth", "breadth", "best") {
        di as err "strategy() must be {bf:depth}, {bf:breadth} or {bf:best}"
        exit 198
    }
    local branch = lower(trim("`branch'"))
    if "`branch'" == "" local branch "first"
    if !inlist("`branch'", "first", "mostfrac", "leastfrac", "last") {
        di as err "branch() must be {bf:first}, {bf:last}, {bf:mostfrac} or {bf:leastfrac}"
        exit 198
    }
    local direction = lower(trim("`direction'"))
    if "`direction'" == "" local direction "down"
    if !inlist("`direction'", "down", "up") {
        di as err "direction() must be {bf:down} or {bf:up}"
        exit 198
    }
    if `maxnodes' < 1 | `logmax' < 0 | `maxdisplay' < 1 | `maxiter' < 0 | `timelimit' < 0 {
        di as err "maxnodes(), logmax(), maxdisplay(), maxiter() and timelimit() must be non-negative"
        exit 198
    }
    if `tolerance' <= 0 | `tolerance' >= 1e-3 | `inttol' <= 0 | `inttol' >= 0.5 {
        di as err "tolerance() must lie in (0, 0.001) and inttol() in (0, 0.5)"
        exit 198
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

    tempname C
    _orip_vec `C' `"`c'"' "c"
    local n = colsof(`C')
    if matmissing(`C') {
        di as err "c() contains missing values"
        exit 504
    }

    * ------------------------------------------------------ constraints
    local source "matrix"
    tempname AM BM SG
    if "`varlist'" != "" {
        local source "data"
        if "`a'" != "" | `"`b'"' != "" | `"`sense'"' != "" {
            di as err "with a {it:varlist} use {bf:rhsvar()} and {bf:sensevar()}, not a(), b() or sense()"
            exit 198
        }
        if "`rhsvar'" == "" {
            di as err "{bf:rhsvar()} is required with a {it:varlist}"
            exit 198
        }
        if `: word count `varlist'' != `n' {
            di as err "c() has `n' coefficients but the {it:varlist} has `: word count `varlist'' variables"
            exit 503
        }
        marksample touse
        markout `touse' `rhsvar'
        if "`sensevar'" != "" markout `touse' `sensevar', strok
        quietly count if `touse'
        if r(N) == 0 error 2000
        if "`xnames'" == "" local xnames `varlist'
    }
    else {
        if "`a'" == "" | `"`b'"' == "" {
            di as err "specify the constraint matrix in {bf:a()} and right-hand sides in {bf:b()}, or use a {it:varlist}"
            exit 198
        }
        if "`rhsvar'" != "" | "`sensevar'" != "" {
            di as err "rhsvar() and sensevar() require a {it:varlist}"
            exit 198
        }
        capture confirm matrix `a'
        if _rc {
            di as err "matrix `a' not found"
            exit 111
        }
        matrix `AM' = `a'
        if colsof(`AM') != `n' {
            di as err "a() has `=colsof(`AM')' columns but c() has `n' coefficients"
            exit 503
        }
        _orip_vec `BM' `"`b'"' "b"
        matrix `BM' = `BM''
        if rowsof(`BM') != rowsof(`AM') {
            di as err "b() must have `=rowsof(`AM')' elements"
            exit 503
        }
        if matmissing(`AM') | matmissing(`BM') {
            di as err "missing values in a() or b()"
            exit 504
        }
        local mm = rowsof(`AM')
        if `"`sense'"' != "" & `: word count `sense'' != `mm' {
            di as err "sense() must contain `mm' entries (<=, >= or =)"
            exit 198
        }
        if "`xnames'" == "" {
            local cn : colnames `AM'
            local first : word 1 of `cn'
            if "`first'" == "c1" {
                forvalues j = 1/`n' {
                    local xnames `xnames' x`j'
                }
            }
            else local xnames `cn'
        }
    }
    if `: word count `xnames'' != `n' {
        di as err "xnames() must contain `n' names"
        exit 198
    }

    * ------------------------------------------------- variable types
    tempname INT UB
    matrix `INT' = J(1, `n', 0)
    matrix `UB'  = J(1, `n', .)
    if "`integer'" == "" & "`binary'" == "" {
        matrix `INT' = J(1, `n', 1)
    }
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
    if `"`upper'"' != "" {
        tempname U0
        _orip_vec `U0' `"`upper'"' "upper"
        if colsof(`U0') != `n' {
            di as err "upper() must have `n' elements (use . for no bound)"
            exit 503
        }
        forvalues j = 1/`n' {
            if `U0'[1, `j'] < 0 {
                di as err "upper(): bounds must be non-negative"
                exit 198
            }
            if `U0'[1, `j'] < . {
                if `UB'[1, `j'] < . matrix `UB'[1, `j'] = min(`UB'[1, `j'], `U0'[1, `j'])
                else                matrix `UB'[1, `j'] = `U0'[1, `j']
            }
        }
    }

    if c(stata_version) < 16 local maxmat = c(matsize)
    else                     local maxmat = 65534

    * ---------------------------------------------------------- solve
    tempname X Z ZLP TREE NNODE NLP STATUS BEST XLP DUAL GPTS GSEG VIOL GAP SECS
    local showlog = ("`nolog'" == "")
    local showtab = ("`tableau'" != "")
    local heur    = ("`noheuristic'" == "")
    local wantg   = ("`graph'" != "")
    if `wantg' & `n' != 2 {
        di as txt "(graph ignored: the graphical solution needs exactly two decision variables)"
        local wantg = 0
    }
    mata: _orip_main()

    local stat = scalar(`STATUS')
    local stext : word `=`stat'+1' of optimal infeasible unbounded stopped
    * ---------------------------------------------------------- graphs
    if "`tree'" != "" {
        capture confirm matrix `TREE'
        if _rc di as txt "(tree not drawn: the node log is too large to post; use saving())"
        else if scalar(`NNODE') > 500 di as txt "(tree not drawn: more than 500 nodes)"
        else _orip_tree `TREE' `"`xnames'"' `=scalar(`BEST')' `"`treeopts'"'
    }
    if `wantg' & `stat' == 0 {
        _orip_g2 `GPTS' `GSEG' `"`xnames'"' `"`graphopts'"'
    }
    * ---------------------------------------------------------- saving
    if `"`savefile'"' != "" {
        preserve
        quietly {
            clear
            mata: _orip_save()
            label data "orip branch-and-bound node log"
            save `"`savefile'"', `savereplace'
        }
        restore
        di as txt `"(node log saved to `savefile')"'
    }

    * --------------------------------------------------------- returns
    return scalar nodes  = scalar(`NNODE')
    return scalar lps    = scalar(`NLP')
    return scalar status = `stat'
    return scalar time   = scalar(`SECS')
    return local  status_text "`stext'"
    if scalar(`Z') < . {
        return scalar z       = scalar(`Z')
        return scalar maxviol = scalar(`VIOL')
        return scalar gap     = scalar(`GAP')
        capture confirm matrix `X'
        if !_rc return matrix x = `X', copy
    }
    if scalar(`ZLP') < . return scalar z_lp = scalar(`ZLP')
    capture confirm matrix `XLP'
    if !_rc return matrix x_lp = `XLP', copy
    capture confirm matrix `DUAL'
    if !_rc return matrix dual_lp = `DUAL', copy
    capture confirm matrix `TREE'
    if !_rc return matrix tree = `TREE', copy
    return local strategy  "`strategy'"
    return local branch    "`branch'"
    return local direction "`direction'"
    return local sense     = cond(`ismax', "max", "min")
    return local xnames    "`xnames'"
    return local source    "`source'"
    return local version "1.1.2"
    return local cmdline   `"`cmdline'"'
end

* ---------------------------------------------------------------------------
program define _orip_vec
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
* branch-and-bound tree
program define _orip_tree
    version 15.0
    args T xnames best topts
    preserve
    quietly {
        clear
        svmat double `T', names(col)
        gen str60 lbl = "N" + string(node) + cond(missing(z), "", ": z=" + strtrim(string(z, "%10.4g")))
        gen str40 elbl = ""
        replace elbl = word("`xnames'", bvar) + cond(bdir == 1, " <= ", " >= ") + string(bval) if parent > 0
        gen double mx = (xpos + pxpos)/2
        gen double my = (ypos + pypos)/2
    }
    local plots (pcspike pypos pxpos ypos xpos if parent > 0, lcolor(gs10))
    local leg
    local k = 1
    local cats "4 1 2 3 5"
    local names `""Branched" "Integer solution" "Infeasible" "Fathomed by bound" "Pruned before solving""'
    local cols "navy forest_green cranberry gs8 gs12"
    local i = 0
    foreach s of local cats {
        local ++i
        quietly count if status == `s'
        if r(N) > 0 {
            local ++k
            local col : word `i' of `cols'
            local nm  : word `i' of `names'
            local plots `plots' (scatter ypos xpos if status == `s', msymbol(O) msize(large) mcolor(`col') mlabel(lbl) mlabpos(12) mlabsize(vsmall) mlabcolor(black))
            local leg `leg' `k' `"`nm'"'
        }
    }
    if `best' < . {
        local ++k
        local plots `plots' (scatter ypos xpos if node == `best', msymbol(Oh) msize(vlarge) mcolor(green) mlwidth(thick))
        local leg `leg' `k' "Optimal node"
    }
    quietly count if parent > 0
    if r(N) > 0 {
        local plots `plots' (scatter my mx if parent > 0, msymbol(none) mlabel(elbl) mlabpos(0) mlabsize(vsmall) mlabcolor(maroon))
    }
    twoway `plots', legend(order(`leg') rows(2) size(small)) ///
        yscale(off) xscale(off) ylabel(, nogrid) xlabel(, nogrid) ///
        title("Branch-and-bound tree") ///
        note("Nodes are numbered in the order created; edge labels show the branching constraint") ///
        `topts'
    restore
end

* ---------------------------------------------------------------------------
* graphical solution for two-variable problems
program define _orip_g2
    version 15.0
    args P S xnames gopts
    local x1 : word 1 of `xnames'
    local x2 : word 2 of `xnames'
    preserve
    quietly {
        clear
        local np = rowsof(`P')
        local ns = rowsof(`S')
        set obs `=max(`np', `ns')'
        svmat double `P', names(col)
        svmat double `S', names(col)
    }
    local plots
    local leg
    local k = 0
    quietly count if kind == 0
    if r(N) > 0 {
        local ++k
        local plots `plots' (scatter p2 p1 if kind == 0, msymbol(Oh) msize(small) mcolor(gs11))
        local leg `leg' `k' "Infeasible lattice point"
    }
    quietly count if kind == 1
    if r(N) > 0 {
        local ++k
        local plots `plots' (scatter p2 p1 if kind == 1, msymbol(O) msize(small) mcolor(navy))
        local leg `leg' `k' "Feasible integer point"
    }
    quietly count if role == 1
    if r(N) > 0 {
        local ++k
        local plots `plots' (pcspike sy1 sx1 sy2 sx2 if role == 1, lcolor(black) lwidth(medthick))
        local leg `leg' `k' "Constraint"
    }
    quietly count if role == 2
    if r(N) > 0 {
        local ++k
        local plots `plots' (pcspike sy1 sx1 sy2 sx2 if role == 2, lcolor(red) lpattern(dash))
        local leg `leg' `k' "Objective through optimum"
    }
    quietly count if kind == 2
    if r(N) > 0 {
        local ++k
        local plots `plots' (scatter p2 p1 if kind == 2, msymbol(X) msize(vlarge) mcolor(orange))
        local leg `leg' `k' "LP relaxation optimum"
    }
    quietly count if kind == 3
    if r(N) > 0 {
        local ++k
        local plots `plots' (scatter p2 p1 if kind == 3, msymbol(D) msize(large) mcolor(red))
        local leg `leg' `k' "Integer optimum"
    }
    twoway `plots', legend(order(`leg') rows(2) size(small)) ///
        xtitle("`x1'") ytitle("`x2'") title("Graphical solution of the integer programme") ///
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
real colvector _orip_sel(real vector v)
{
    real vector k
    if (length(v) == 0) return(J(0, 1, .))
    k = selectindex(v)
    if (length(k) == 0) return(J(0, 1, .))
    return(colshape(k, 1))
}

// widen a %w.df format so that the largest value in M prints in fixed notation
string scalar _orip_fmtw(real matrix M, string scalar fmt)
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

string scalar _orip_f(real scalar x, string scalar fmt)
{
    if (x >= .) return(".")
    if (abs(x) < 1e-12) x = 0
    return(strtrim(sprintf(_orip_fmtw(x, fmt), x)))
}

// make labels valid, unique and at most 32 characters
string colvector _orip_labels(string colvector s, string scalar pre)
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
void _orip_showmat(real matrix M, string colvector rl, string colvector cl,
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
    stata("matlist " + nm + ", format(" + _orip_fmtw(M, fmt) + ") border(rows) rowtitle(" + rtitle + ")")
    stata("capture matrix drop " + nm)
}

// Gauss-Jordan pivot on (r, e): rank-one update of the rows that change only
void _orip_pivot(real matrix T, real scalar r, real scalar e)
{
    real rowvector pr
    real colvector cv, nz
    real matrix U
    pr = T[r, .] :/ T[r, e]
    cv = T[., e]
    cv[r] = 0
    nz = _orip_sel(cv :!= 0)
    if (rows(nz) > 0) {
        U = T[nz, .] - cv[nz] * pr
        T[nz, .] = U :* (abs(U) :>= 1e-13)
    }
    T[r, .] = pr :* (abs(pr) :>= 1e-13)
}

void _orip_tab(real matrix T, real rowvector basis, string rowvector vn,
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
    stata("matlist " + nm + ", format(" + _orip_fmtw(T, fmt) + ") border(rows) rowtitle(Basis) lines(rowtotal)")
    stata("capture matrix drop " + nm)
}

// primal simplex on a tableau whose last row is z - c'x = 0 (maximisation)
// Dantzig's rule with smallest-basis-index tie breaking; switches to
// Bland's rule (anti-cycling) after half of the iteration budget.
// returns 0 optimal, 2 unbounded, 3 iteration limit
real scalar _orip_simplex(real matrix T, real rowvector basis, real rowvector allowed,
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
    if (show) _orip_tab(T, basis, vn, fmt, "Initial tableau", zname)
    while (1) {
        it++
        if (it > maxit) return(3)
        obj = T[m + 1, 1..N] :* allowed
        if (it > maxit / 2) {
            idx = _orip_sel(obj :< -tol)
            if (rows(idx) == 0) return(0)
            e = idx[1]
        }
        else {
            best = min(obj)
            if (best >= -tol) return(0)
            idx = _orip_sel(obj :== best)
            e = idx[1]
        }
        if (m == 0) return(2)
        col = T[1..m, e]
        pos = _orip_sel(col :> tol)
        if (rows(pos) == 0) return(2)
        q    = T[pos, N + 1] :/ col[pos]
        qmin = min(q)
        cand = pos[_orip_sel(q :<= qmin + 1e-12 * (1 + abs(qmin)))]
        r = cand[1]
        for (i = 2; i <= rows(cand); i++) if (basis[cand[i]] < basis[r]) r = cand[i]
        if (show) {
            printf("{txt}Iteration %g: entering {res}%s{txt}, leaving {res}%s{txt}, pivot = {res}%s\n",
                   it, vn[e], vn[basis[r]], _orip_f(T[r, e], fmt))
        }
        _orip_pivot(T, r, e)
        basis[r] = e
        rhs = T[1..m, N + 1]
        T[1..m, N + 1] = rhs :* (1 :- ((rhs :< 0) :& (rhs :> -1e-9)))
        if (show) _orip_tab(T, basis, vn, fmt, "Tableau after iteration " + strofreal(it), zname)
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
real scalar _orip_lp(real rowvector c, real matrix A0, real colvector b0,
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
    oidx = _orip_sel(keep)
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
        st = _orip_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "w", maxit)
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
                    _orip_pivot(T, i, piv)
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
    st = _orip_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "z", maxit)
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
real scalar _orip_viol(real matrix A, real colvector b, real colvector sg, real rowvector x)
{
    real colvector lhs, sc, v
    if (rows(A) == 0) return(0)
    lhs = A * x'
    sc  = rowmax((J(rows(b), 1, 1), abs(b)))
    v   = (sg :== 1) :* (lhs - b) + (sg :== 2) :* (b - lhs) + (sg :== 3) :* abs(lhs - b)
    return(max((0, max(v :/ sc))))
}

// clip the line a1*x + a2*y = bb to the box [0,X1] x [0,X2]; returns 1 x 4 or 1 x 0
real rowvector _orip_clip(real scalar a1, real scalar a2, real scalar bb,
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
real scalar _orip_now()
{
    return(clock(c("current_date") + " " + c("current_time"), "DMYhms") / 1000)
}

// =================================================================== orip

real scalar _orip_sensecode(string scalar s0)
{
    string scalar s
    s = strlower(subinstr(strtrim(s0), " ", ""))
    if (s == "<=" | s == "<" | s == "l" | s == "le" | s == "=<") return(1)
    if (s == ">=" | s == ">" | s == "g" | s == "ge" | s == "=>") return(2)
    if (s == "="  | s == "==" | s == "e" | s == "eq") return(3)
    return(.)
}

// read constraints from matrices or from the data
void _orip_load(real matrix A, real colvector b, real colvector sg)
{
    string scalar touse, sv
    string colvector ss
    string rowvector tk
    real scalar i, m
    if (st_local("source") == "matrix") {
        A = st_matrix(st_local("AM"))
        b = st_matrix(st_local("BM"))
        m = rows(A)
        sg = J(m, 1, 1)
        tk = tokens(st_local("sense"))
        if (cols(tk) > 0) for (i = 1; i <= m; i++) sg[i] = _orip_sensecode(tk[i])
    }
    else {
        touse = st_local("touse")
        A = st_data(., tokens(st_local("varlist")), touse)
        b = st_data(., st_local("rhsvar"), touse)
        m = rows(A)
        sv = st_local("sensevar")
        sg = J(m, 1, 1)
        if (sv != "") {
            ss = st_sdata(., sv, touse)
            for (i = 1; i <= m; i++) sg[i] = _orip_sensecode(ss[i])
        }
    }
    if (hasmissing(sg)) {
        printf("{err}constraint senses must be <=, >= or = (also le, ge, eq)\n")
        exit(error(198))
    }
    if (hasmissing(A) | hasmissing(b)) {
        printf("{err}missing values in the constraint coefficients or right-hand sides\n")
        exit(error(504))
    }
}

string scalar _orip_xline(real rowvector x, string rowvector xn, string scalar fmt, real scalar maxd)
{
    real scalar j, k
    string scalar s
    s = ""
    k = 0
    for (j = 1; j <= cols(x); j++) {
        if (cols(x) > maxd & abs(x[j]) < 1e-12) continue
        k++
        if (k > maxd) {
            s = s + "  ..."
            break
        }
        s = s + "  " + xn[j] + " = {res}" + _orip_f(x[j], fmt) + "{txt}"
    }
    if (cols(x) > maxd) s = s + "  (zero values omitted)"
    return(s)
}

// bounds of node k obtained by walking up the tree
void _orip_nodebounds(real scalar k, real colvector par, real colvector bvar,
                      real colvector bdir, real colvector bval, real rowvector ub0,
                      real rowvector lb, real rowvector ub)
{
    real scalar t, j
    lb = J(1, cols(ub0), 0)
    ub = ub0
    t = k
    while (t > 1) {
        j = bvar[t]
        if (bdir[t] == 1) {
            if (bval[t] < ub[j]) ub[j] = bval[t]
        }
        else {
            if (bval[t] > lb[j]) lb[j] = bval[t]
        }
        t = par[t]
    }
}

string scalar _orip_bounds(real rowvector lb, real rowvector ub, real rowvector ub0,
                           string rowvector xn, real scalar maxd)
{
    real scalar j, k
    string scalar s
    s = ""
    k = 0
    for (j = 1; j <= cols(lb); j++) {
        if (lb[j] > 0) {
            k++
            if (k <= maxd) s = s + (s == "" ? "" : ", ") + xn[j] + " >= " + strofreal(lb[j])
        }
        if (ub[j] < . & ub[j] != ub0[j]) {
            k++
            if (k <= maxd) s = s + (s == "" ? "" : ", ") + xn[j] + " <= " + strofreal(ub[j])
        }
    }
    if (k > maxd) s = s + ", ..."
    if (s == "") s = "none (LP relaxation of the original problem)"
    return(s)
}

// x positions for the tree drawing (iterative post-order, no recursion limit)
real colvector _orip_layout(real colvector par, real scalar nn)
{
    real colvector xpos, nch, stack, done
    real scalar k, ctr, top, i
    real matrix ch
    xpos = J(nn, 1, .)
    ch   = J(nn, 2, 0)
    nch  = J(nn, 1, 0)
    for (i = 2; i <= nn; i++) {
        nch[par[i]] = nch[par[i]] + 1
        ch[par[i], nch[par[i]]] = i
    }
    done  = J(nn, 1, 0)
    stack = J(nn + 1, 1, 0)
    top = 1
    stack[1] = 1
    ctr = 0
    while (top > 0) {
        k = stack[top]
        if (nch[k] == 0) {
            ctr++
            xpos[k] = ctr
            done[k] = 1
            top--
        }
        else if (done[ch[k, 1]] & done[ch[k, 2]]) {
            xpos[k] = (xpos[ch[k, 1]] + xpos[ch[k, 2]]) / 2
            done[k] = 1
            top--
        }
        else {
            if (!done[ch[k, 2]]) {
                top++
                stack[top] = ch[k, 2]
            }
            if (!done[ch[k, 1]]) {
                top++
                stack[top] = ch[k, 1]
            }
        }
    }
    return(xpos)
}

void _orip_main()
{
    real matrix A, Xn, TR, P, S
    real colvector b, sg, par, depth, bvar, bdir, bval, pbound, status, zval, du, du0
    real rowvector c, cc, intm, ub0, active, x, xinc, xlp, fr, sc, seg, lat, lb, ub, cand
    real scalar n, ismax, strat, brule, dirup, maxnodes, tol, itol, show, tab, maxd
    real scalar k, pos, st, z, inc, hasinc, nlp, j, jb, f, kd, ku, nn, cap, storex
    real scalar zlp, sgn, stopped, bestnode, i, X1, X2, i1, i2, feas, maxit, logmax
    real scalar objint, zb, nshown, t0, tlim, heur, viol, gap, h, v, secs
    string rowvector xn
    string scalar fmt, strs, how, line

    A = J(0, 0, .)
    b = J(0, 1, .)
    sg = J(0, 1, .)
    _orip_load(A, b, sg)
    c     = st_matrix(st_local("C"))
    intm  = st_matrix(st_local("INT"))
    ub0   = st_matrix(st_local("UB"))
    xn    = tokens(st_local("xnames"))
    fmt   = st_local("format")
    ismax = strtoreal(st_local("ismax"))
    strs  = st_local("strategy")
    strat = (strs == "depth" ? 1 : (strs == "breadth" ? 2 : 3))
    how   = st_local("branch")
    brule = (how == "first" ? 1 : (how == "last" ? 2 : (how == "mostfrac" ? 3 : 4)))
    dirup = (st_local("direction") == "up")
    maxnodes = strtoreal(st_local("maxnodes"))
    tol   = strtoreal(st_local("tolerance"))
    itol  = strtoreal(st_local("inttol"))
    show  = strtoreal(st_local("showlog"))
    tab   = strtoreal(st_local("showtab"))
    maxd  = strtoreal(st_local("maxdisplay"))
    maxit = strtoreal(st_local("maxiter"))
    logmax = strtoreal(st_local("logmax"))
    tlim  = strtoreal(st_local("timelimit"))
    heur  = strtoreal(st_local("heur"))
    n     = cols(c)
    sgn   = (ismax ? 1 : -1)
    cc    = sgn :* c
    t0    = _orip_now()
    if (tab & (n + 2 * rows(A) + 2 * n > 60)) {
        printf("{txt}(tableaux not displayed: the problem is too large for readable tableaux; limit 60 columns)\n")
        tab = 0
    }

    // integer-valued objective: all integer variables have integer
    // coefficients and continuous variables have zero coefficients
    objint = 1
    for (j = 1; j <= n; j++) {
        if (intm[j]) {
            if (cc[j] != round(cc[j])) objint = 0
        }
        else if (cc[j] != 0) objint = 0
    }

    // ---------------------------------------------------- header
    printf("\n{txt}{hline 78}\n")
    printf("{res}Integer programming by branch and bound{txt}\n")
    printf("{txt}{hline 78}\n")
    if (n <= 12) {
        printf("{txt}%s  z =", (ismax ? "Maximise" : "Minimise"))
        for (j = 1; j <= n; j++) printf(" %s%s %s", (c[j] < 0 ? "-" : (j > 1 ? "+" : "")), _orip_f(abs(c[j]), "%12.0g"), xn[j])
        printf("\n")
    }
    else printf("{txt}%s  z = c'x  (%g variables)\n", (ismax ? "Maximise" : "Minimise"), n)
    printf("{txt}subject to %g constraint%s", rows(A), (rows(A) == 1 ? "" : "s"))
    if (rows(A) <= 15 & n <= 10) {
        printf(":\n")
        for (i = 1; i <= rows(A); i++) {
            line = "   "
            for (j = 1; j <= n; j++) {
                if (A[i, j] != 0) line = line + " " + (A[i, j] < 0 ? "- " : "+ ") + _orip_f(abs(A[i, j]), "%12.0g") + " " + xn[j]
            }
            line = line + "  " + (sg[i] == 1 ? "<=" : (sg[i] == 2 ? ">=" : "=")) + " " + _orip_f(b[i], "%12.0g")
            printf("{txt}%s\n", line)
        }
    }
    else printf(" (not listed)\n")
    printf("{txt}Integer variables: ")
    if (sum(intm) == n) printf("all")
    else printf("%g of %g", sum(intm), n)
    printf("; all variables >= 0")
    if (sum(ub0 :< .) > 0 & sum(ub0 :< .) <= 10) {
        for (j = 1; j <= n; j++) if (ub0[j] < .) printf("; %s <= %s", xn[j], strofreal(ub0[j]))
    }
    else if (sum(ub0 :< .) > 10) printf("; %g upper bounds", sum(ub0 :< .))
    printf("\n{txt}Search: %s-first; branching variable: %s fractional; %s branch explored first\n",
           strs, how, (dirup ? "up (>=)" : "down (<=)"))
    if (objint) printf("{txt}The objective takes only integer values at integer points, so LP bounds are rounded (z <= floor(z_LP)).\n")

    // ---------------------------------------------------- storage
    cap = 1024
    storex = (n <= 200)
    par    = J(cap, 1, .)
    depth  = J(cap, 1, .)
    bvar   = J(cap, 1, .)
    bdir   = J(cap, 1, .)
    bval   = J(cap, 1, .)
    pbound = J(cap, 1, .)
    status = J(cap, 1, .)
    zval   = J(cap, 1, .)
    Xn     = (storex ? J(cap, n, .) : J(0, n, .))
    par[1] = 0
    depth[1] = 0
    nn = 1
    active = (1)
    inc    = .
    hasinc = 0
    xinc   = J(1, n, .)
    nlp    = 0
    zlp    = .
    xlp    = J(1, n, .)
    du0    = J(rows(A), 1, .)
    du     = J(0, 1, .)
    lb     = J(1, n, 0)
    ub     = ub0
    stopped  = 0
    bestnode = .
    nshown   = 0

    while (cols(active) > 0) {
        if (strat == 1) pos = cols(active)
        else if (strat == 2) pos = 1
        else {
            pos = 1
            for (i = 2; i <= cols(active); i++) if (pbound[active[i]] > pbound[active[pos]]) pos = i
        }
        k = active[pos]
        if (cols(active) == 1) active = J(1, 0, .)
        else active = select(active, (1..cols(active)) :!= pos)
        show = (strtoreal(st_local("showlog")) & nshown < logmax)
        if (show) nshown++

        _orip_nodebounds(k, par, bvar, bdir, bval, ub0, lb, ub)
        if (show) {
            printf("\n{txt}{hline 78}\n")
            if (k == 1) printf("{res}Node 1{txt} (root)\n")
            else printf("{res}Node %g{txt}  (parent %g, depth %g; branch {res}%s %s %s{txt})\n",
                        k, par[k], depth[k], xn[bvar[k]], (bdir[k] == 1 ? "<=" : ">="), strofreal(bval[k]))
            printf("{txt}  Extra bounds in force: %s\n", _orip_bounds(lb, ub, ub0, xn, maxd))
        }

        if (hasinc) {
            if (pbound[k] <= inc + 1e-9 * max((1, abs(inc)))) {
                status[k] = 5
                if (show) printf("{txt}  -> Pruned without solving: parent LP bound %s cannot beat incumbent %s\n",
                                 _orip_f(sgn * pbound[k], fmt), _orip_f(sgn * inc, fmt))
                continue
            }
        }
        if (nlp >= maxnodes) {
            stopped = 1
            printf("{err}  Limit maxnodes(%g) reached; search stopped.\n", maxnodes)
            break
        }
        if (tlim > 0) {
            if (_orip_now() - t0 > tlim) {
                stopped = 4
                printf("{err}  Time limit timelimit(%g) reached; search stopped.\n", tlim)
                break
            }
        }

        x = J(1, n, .)
        z = .
        st = _orip_lp(cc, A, b, sg, lb, ub, x, z, du, (show & tab), xn, fmt, tol, maxit)
        nlp++
        if (st == 1) {
            status[k] = 2
            if (show) printf("{txt}  LP relaxation is {res}infeasible{txt} -> node fathomed (infeasibility)\n")
            continue
        }
        if (st == 2) {
            status[k] = 6
            printf("{err}  LP relaxation is unbounded; the problem has no finite optimum.\n")
            stopped = 2
            break
        }
        if (st == 3) {
            status[k] = 6
            printf("{err}  Simplex iteration limit reached at node %g; raise maxiter().\n", k)
            stopped = 3
            break
        }
        zval[k] = z
        if (storex) Xn[k, .] = x
        if (k == 1) {
            zlp = z
            xlp = x
            du0 = du
        }
        zb = (objint ? floor(z + 1e-9) : z)
        if (show) {
            printf("{txt}  LP solution:%s\n", _orip_xline(x, xn, fmt, maxd))
            printf("{txt}  z = {res}%s{txt}", _orip_f(sgn * z, fmt))
            if (objint & abs(zb - z) > 1e-9) printf("{txt}   (bound for integer points: %s)", _orip_f(sgn * zb, fmt))
            printf("\n")
        }
        if (hasinc) {
            if (zb <= inc + 1e-9 * max((1, abs(inc)))) {
                status[k] = 3
                if (show) printf("{txt}  -> bound %s is no better than incumbent %s: node fathomed (bound)\n",
                                 _orip_f(sgn * zb, fmt), _orip_f(sgn * inc, fmt))
                continue
            }
        }
        fr = intm :* (abs(x - round(x)) :> itol)
        if (sum(fr) == 0) {
            status[k] = 1
            inc = z
            hasinc = 1
            xinc = x
            for (j = 1; j <= n; j++) if (intm[j]) xinc[j] = round(x[j])
            bestnode = k
            if (show) printf("{txt}  -> All integer variables are integral: {res}new incumbent{txt}, z* = {res}%s{txt}; node fathomed (integrality)\n",
                             _orip_f(sgn * z, fmt))
            continue
        }
        // rounding heuristic at the root: try nearest, floor and ceiling points
        if (heur & k == 1 & !hasinc) {
            for (h = 1; h <= 3; h++) {
                if (h == 1)      cand = intm :* round(x) + (1 :- intm) :* x
                else if (h == 2) cand = intm :* floor(x :+ itol) + (1 :- intm) :* x
                else             cand = intm :* ceil(x :- itol) + (1 :- intm) :* x
                if (any(cand :< -1e-9) | any(cand :> ub0 :+ 1e-9)) continue
                if (_orip_viol(A, b, sg, cand) > 1e-9) continue
                v = cc * cand'
                if (!hasinc | v > inc) {
                    inc = v
                    hasinc = 1
                    xinc = cand
                    bestnode = .
                }
            }
            if (hasinc & show) printf("{txt}  Rounding heuristic found a feasible integer point with z = {res}%s{txt} (initial incumbent)\n",
                                      _orip_f(sgn * inc, fmt))
        }
        // choose branching variable
        jb = 0
        if (brule == 1) jb = _orip_first(_orip_sel(fr))
        else if (brule == 2) {
            cand = _orip_sel(fr)'
            jb = cand[cols(cand)]
        }
        else {
            sc = abs(x - floor(x) :- 0.5)
            cand = _orip_sel(fr)'
            jb = cand[1]
            for (i = 2; i <= cols(cand); i++) {
                if (brule == 3 & sc[cand[i]] < sc[jb] - 1e-12) jb = cand[i]
                if (brule == 4 & sc[cand[i]] > sc[jb] + 1e-12) jb = cand[i]
            }
        }
        f = floor(x[jb])
        if (nn + 2 > cap) {
            par    = par    \ J(cap, 1, .)
            depth  = depth  \ J(cap, 1, .)
            bvar   = bvar   \ J(cap, 1, .)
            bdir   = bdir   \ J(cap, 1, .)
            bval   = bval   \ J(cap, 1, .)
            pbound = pbound \ J(cap, 1, .)
            status = status \ J(cap, 1, .)
            zval   = zval   \ J(cap, 1, .)
            if (storex) Xn = Xn \ J(cap, n, .)
            cap = 2 * cap
        }
        kd = nn + 1
        ku = nn + 2
        nn = nn + 2
        par[kd] = k
        par[ku] = k
        depth[kd] = depth[k] + 1
        depth[ku] = depth[k] + 1
        bvar[kd] = jb
        bvar[ku] = jb
        bdir[kd] = 1
        bdir[ku] = 2
        bval[kd] = f
        bval[ku] = f + 1
        pbound[kd] = zb
        pbound[ku] = zb
        status[k] = 4
        if (strat == 1) {
            if (dirup) active = (active, kd, ku)
            else       active = (active, ku, kd)
        }
        else {
            if (dirup) active = (active, ku, kd)
            else       active = (active, kd, ku)
        }
        if (show) printf("{txt}  -> %s = %s is fractional: branch into node %g ({res}%s <= %g{txt}) and node %g ({res}%s >= %g{txt})\n",
                         xn[jb], _orip_f(x[jb], fmt), kd, xn[jb], f, ku, xn[jb], f + 1)
        if (show & nshown == logmax) printf("\n{txt}(node log limit logmax(%g) reached; the search continues silently)\n", logmax)
    }
    secs = _orip_now() - t0

    // ---------------------------------------------------- trim storage
    par    = par[1..nn]
    depth  = depth[1..nn]
    bvar   = bvar[1..nn]
    bdir   = bdir[1..nn]
    bval   = bval[1..nn]
    status = status[1..nn]
    zval   = zval[1..nn]
    if (storex) Xn = Xn[1..nn, .]

    // ---------------------------------------------------- summary
    printf("\n{txt}{hline 78}\n{res}Branch-and-bound summary{txt}\n")
    if (nn <= maxd * 4 & n <= 10 & storex) {
        TR = ((1::nn), par, depth, status, sgn :* zval, Xn)
        _orip_showmat(TR, ("N" :+ strofreal(1::nn)), ("Node" \ "Parent" \ "Depth" \ "Status" \ "z" \ xn'), fmt, "#", nn, 30)
        printf("{txt}Status: 1 integer solution, 2 infeasible, 3 fathomed by bound, 4 branched,\n")
        printf("{txt}        5 pruned before solving, 6 unbounded/stopped, . not explored\n")
    }
    else {
        printf("{txt}  Nodes branched: {res}%g{txt}; integer solutions: {res}%g{txt}; infeasible: {res}%g{txt};\n",
               sum(status :== 4), sum(status :== 1), sum(status :== 2))
        printf("{txt}  fathomed by bound: {res}%g{txt}; pruned before solving: {res}%g{txt}; not explored: {res}%g\n",
               sum(status :== 3), sum(status :== 5), sum(status :>= .))
        printf("{txt}  (full node log in r(tree) or with saving())\n")
    }

    printf("\n{txt}LP relaxation (root) bound:    z = {res}%s\n", _orip_f(sgn * zlp, fmt))
    viol = .
    gap = .
    if (hasinc) {
        viol = _orip_viol(A, b, sg, xinc)
        gap  = abs(zlp - inc)
        printf("{txt}Optimal integer solution:%s\n", _orip_xline(xinc, xn, fmt, maxd))
        printf("{txt}Optimal objective value:       z* = {res}%s\n", _orip_f(sgn * inc, fmt))
        printf("{txt}Integrality gap |z_LP - z*|:      {res}%s{txt}", _orip_f(gap, fmt))
        if (abs(zlp) > 1e-12) printf("  (%s%% of z_LP)", _orip_f(100 * gap / abs(zlp), "%9.2f"))
        printf("\n{txt}Feasibility check (max relative violation): {res}%s\n", _orip_f(viol, "%9.2e"))
        if (stopped == 1 | stopped == 4) {
            printf("{err}Search stopped early: this is the best solution found, not a proven optimum.\n")
            printf("{txt}Best remaining bound: {res}%s\n", _orip_f(sgn * max((inc, max(pbound[active]))), fmt))
        }
    }
    else if (stopped == 0) printf("{res}The integer programme is infeasible.\n")
    printf("{txt}Nodes created: %g   LP relaxations solved: %g   Time: %g s\n", nn, nlp, secs)

    // root shadow prices
    if (zlp < . & rows(A) > 0) {
        printf("\n{res}LP relaxation at the root: shadow prices of the constraints{txt}\n")
        _orip_showmat(sgn :* du0, ("Row" :+ strofreal(1::rows(A))), "Shadow_price", fmt, "Constraint", maxd, maxd)
        printf("{txt}  (change in the LP optimum per unit increase in the right-hand side; . for = rows)\n")
        _orip_post(st_local("DUAL"), (sgn :* du0)', J(0, 1, ""), ("Row" :+ strofreal(1::rows(A))))
    }

    // ---------------------------------------------------- tree data
    TR = ((1::nn), par, depth, bvar, bdir, bval, status, sgn :* zval)
    if (nn <= 5000) {
        TR = (TR, _orip_layout(par, nn), -depth, J(nn, 2, .))
        for (i = 2; i <= nn; i++) {
            TR[i, 11] = TR[par[i], 9]
            TR[i, 12] = -depth[par[i]]
        }
    }
    else TR = (TR, J(nn, 4, .))
    if (storex) TR = (TR, Xn)
    _orip_post(st_local("TREE"), TR, J(0, 1, ""),
        ("node" \ "parent" \ "depth" \ "bvar" \ "bdir" \ "bval" \ "status" \ "z" \
         "xpos" \ "ypos" \ "pxpos" \ "pypos" \ (storex ? ("xv" :+ strofreal(1::n)) : J(0, 1, ""))))
    _orip_keep(TR, xn, storex)

    // ---------------------------------------------------- 2-variable graph data
    if (strtoreal(st_local("wantg")) & n == 2 & hasinc) {
        X1 = max((ceil(1.5 * max((xlp[1], xinc[1]))) + 1, 3))
        X2 = max((ceil(1.5 * max((xlp[2], xinc[2]))) + 1, 3))
        P = J(0, 3, .)
        if ((X1 + 1) * (X2 + 1) <= 20000) {
            for (i1 = 0; i1 <= X1; i1++) {
                for (i2 = 0; i2 <= X2; i2++) {
                    lat = (i1, i2)
                    feas = (_orip_viol(A, b, sg, lat) <= 1e-9)
                    for (j = 1; j <= 2; j++) if (lat[j] > ub0[j]) feas = 0
                    P = P \ (i1, i2, feas)
                }
            }
        }
        P = P \ (xlp, 2) \ (xinc, 3)
        S = J(0, 5, .)
        for (i = 1; i <= rows(A); i++) {
            seg = _orip_clip(A[i, 1], A[i, 2], b[i], X1, X2)
            if (cols(seg) == 4) S = S \ (seg, 1)
        }
        seg = _orip_clip(c[1], c[2], c * xinc', X1, X2)
        if (cols(seg) == 4) S = S \ (seg, 2)
        if (rows(S) == 0) S = J(1, 5, .)
        st_matrix(st_local("GPTS"), P)
        st_matrixcolstripe(st_local("GPTS"), (J(3, 1, ""), ("p1" \ "p2" \ "kind")))
        st_matrix(st_local("GSEG"), S)
        st_matrixcolstripe(st_local("GSEG"), (J(5, 1, ""), ("sx1" \ "sy1" \ "sx2" \ "sy2" \ "role")))
    }
    else if (strtoreal(st_local("wantg"))) st_local("wantg", "0")

    // ---------------------------------------------------- returns
    if (hasinc) _orip_post(st_local("X"), xinc, J(0, 1, ""), xn')
    if (zlp < .) _orip_post(st_local("XLP"), xlp, J(0, 1, ""), xn')
    st_numscalar(st_local("Z"), (hasinc ? sgn * inc : .))
    st_numscalar(st_local("ZLP"), (zlp < . ? sgn * zlp : .))
    st_numscalar(st_local("NNODE"), nn)
    st_numscalar(st_local("NLP"), nlp)
    st_numscalar(st_local("BEST"), bestnode)
    st_numscalar(st_local("VIOL"), viol)
    st_numscalar(st_local("GAP"), gap)
    st_numscalar(st_local("SECS"), secs)
    if (stopped == 2) st_numscalar(st_local("STATUS"), 2)
    else if (stopped == 1 | stopped == 3 | stopped == 4) st_numscalar(st_local("STATUS"), 3)
    else if (hasinc) st_numscalar(st_local("STATUS"), 0)
    else st_numscalar(st_local("STATUS"), 1)
}

real scalar _orip_first(real vector v)
{
    return(v[1])
}

void _orip_post(string scalar nm, real matrix M, string colvector rl, string colvector cl)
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

void _orip_keep(real matrix TR, string rowvector xn, real scalar storex)
{
    external real matrix _orip_TR
    external string rowvector _orip_XN
    external real scalar _orip_SX
    _orip_TR = TR
    _orip_XN = xn
    _orip_SX = storex
}

void _orip_save()
{
    external real matrix _orip_TR
    external string rowvector _orip_XN
    external real scalar _orip_SX
    real rowvector idx
    string rowvector nm, ty
    real scalar n
    n = cols(_orip_XN)
    nm = ("node", "parent", "depth", "branch_var", "branch_dir", "branch_value", "status", "z")
    ty = ("long", "long", "long", "long", "byte", "double", "byte", "double")
    st_addobs(rows(_orip_TR))
    idx = st_addvar(ty, nm)
    st_store(., idx, _orip_TR[., 1..8])
    if (_orip_SX) {
        idx = st_addvar(J(1, n, "double"), ("x_" :+ _orip_labels(_orip_XN', "v"))')
        st_store(., idx, _orip_TR[., 13..(12 + n)])
    }
    stata("label define _orip_st 1 integer 2 infeasible 3 bound 4 branched 5 pruned 6 stopped, replace")
    stata("label values status _orip_st")
    stata("label define _orip_dir 1 down 2 up, replace")
    stata("label values branch_dir _orip_dir")
}

end
