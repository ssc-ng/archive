*! orgamen version 1.0.0  07dec2026
*! Multi-player game theory: n-player strategic games, sequential games,
*! cooperative games, weighted voting, oligopoly, bargaining and
*! evolutionary games.
*! Author: Dr. Yusuf Toyin Yusuf, Department of Economics and Development
*!         Studies, Kwara State University, Malete, Nigeria
*!         yusuf.yusuf@kwasu.edu.ng

program define orgamen, rclass
    version 15.0
    local cmdline `"orgamen `0'"'
    gettoken sub rest : 0, parse(" ,")
    local sub = lower(`"`sub'"')
    if inlist(`"`sub'"', "normal", "nf", "strategic")            local prog normal
    else if inlist(`"`sub'"', "tree", "extensive", "sequential") local prog tree
    else if inlist(`"`sub'"', "coop", "cooperative", "tu")       local prog coop
    else if inlist(`"`sub'"', "voting", "vote", "power")         local prog voting
    else if inlist(`"`sub'"', "oligopoly", "olig", "market")     local prog olig
    else if inlist(`"`sub'"', "bargain", "bargaining")           local prog bargain
    else if inlist(`"`sub'"', "evolve", "evolutionary", "ess")   local prog evolve
    else {
        di as err `"orgamen: unknown subcommand `sub'"'
        di as err "subcommands: normal, tree, coop, voting, oligopoly, bargain, evolve"
        exit 198
    }
    _ogn_`prog' `rest'
    return add
    return local subcommand "`prog'"
    return local version    "1.0.0"
    return local cmdline    `"`cmdline'"'
end

* ---------------------------------------------------------------------------
* shared helpers
program define _ogn_common
    version 15.0
    args fmt
    if "`fmt'" == "" c_local format "%9.4f"
    else {
        capture confirm format `fmt'
        if _rc {
            di as err "invalid format(): `fmt'"
            exit 198
        }
    }
    if c(stata_version) < 16 c_local maxmat = c(matsize)
    else                     c_local maxmat = 65534
end

program define _ogn_parsesave
    version 15.0
    args saving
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
    c_local savefile `"`savefile'"'
    c_local savereplace `savereplace'
end

program define _ogn_dosave
    version 15.0
    args fn savefile savereplace label
    if `"`savefile'"' == "" exit
    preserve
    quietly {
        clear
        mata: `fn'()
        label data "`label'"
        save `"`savefile'"', `savereplace'
    }
    restore
    di as txt `"(results saved to `savefile')"'
end

program define _ogn_nfopts
    version 15.0
    args mixed dominance
    local mixed = lower(trim("`mixed'"))
    if "`mixed'" == "" local mixed "auto"
    if !inlist("`mixed'", "auto", "all", "none") {
        di as err "mixed() must be {bf:auto}, {bf:all} or {bf:none}"
        exit 198
    }
    local dominance = lower(trim("`dominance'"))
    if "`dominance'" == "" local dominance "strict"
    if !inlist("`dominance'", "strict", "weak", "none") {
        di as err "dominance() must be {bf:strict}, {bf:weak} or {bf:none}"
        exit 198
    }
    c_local mixed "`mixed'"
    c_local dominance "`dominance'"
end

* ---------------------------------------------------------------------------
program define _ogn_normal, rclass
    version 15.0
    syntax varlist(min=2) [if] [in], Payoffs(varlist numeric)          ///
        [ NAMes(string) MIXed(string) DOMinance(string)                ///
          MAXENUM(real 100000) MAXNE(integer 100) MTIME(real 60)       ///
          MAXSupp(integer 0) REPeated TARget(string)                   ///
          MAXDisplay(integer 30) TOLerance(real 1e-9) Format(string)   ///
          SAVing(string) ]
    if `: word count `payoffs'' != `: word count `varlist'' {
        di as err "payoffs() needs one payoff variable per strategy variable (player)"
        exit 198
    }
    if `maxenum' < 1 | `maxne' < 1 | `mtime' < 0 | `maxsupp' < 0 | `maxdisplay' < 1 {
        di as err "maxenum(), maxne(), mtime(), maxsupp() and maxdisplay() must be positive"
        exit 198
    }
    _ogn_common `"`format'"'
    _ogn_nfopts `"`mixed'"' `"`dominance'"'
    _ogn_parsesave `"`saving'"'
    marksample touse, strok
    markout `touse' `payoffs'
    quietly count if `touse'
    if r(N) == 0 error 2000
    tempname NE NNE NPURE REG POT EXH NPROF NPL DCRIT DMIN
    scalar `DCRIT' = .
    scalar `DMIN' = .
    mata: _ogn_normal()
    _ogn_dosave _ogn_save_ne `"`savefile'"' "`savereplace'" "orgamen normal: Nash equilibria"
    return scalar players   = scalar(`NPL')
    return scalar profiles  = scalar(`NPROF')
    return scalar n_ne      = scalar(`NNE')
    return scalar n_pure    = scalar(`NPURE')
    return scalar maxregret = scalar(`REG')
    return scalar potential = scalar(`POT')
    return scalar exhaustive = scalar(`EXH')
    if "`repeated'" != "" {
        return scalar delta_nash   = scalar(`DCRIT')
        return scalar delta_minmax = scalar(`DMIN')
    }
    capture confirm matrix `NE'
    if !_rc return matrix ne = `NE', copy
end

* ---------------------------------------------------------------------------
program define _ogn_tree, rclass
    version 15.0
    syntax [if] [in], NODE(varname numeric) PARent(varname numeric)     ///
        MOVer(varname numeric) Payoffs(varlist numeric)                ///
        [ ACTion(varname) PRob(varname numeric) INFOset(varname numeric) ///
          NAMes(string) MIXed(string) DOMinance(string)                ///
          MAXENUM(real 100000) MAXNE(integer 100) MTIME(real 60)       ///
          MAXSupp(integer 0) MAXPROF(real 1000000)                     ///
          MAXDisplay(integer 30) TOLerance(real 1e-9) Format(string)   ///
          GRaph SAVing(string) * ]
    local graphopts `options'
    _ogn_common `"`format'"'
    _ogn_nfopts `"`mixed'"' `"`dominance'"'
    _ogn_parsesave `"`saving'"'
    local player `mover'
    marksample touse, novarlist
    quietly count if `touse'
    if r(N) == 0 error 2000
    tempname TREE VROOT PERFECT NE NNE NPURE REG POT EXH NPROF NPL DCRIT DMIN
    scalar `NNE' = .
    mata: _ogn_tree()
    if "`graph'" != "" {
        _ogn_treegraph `"`graphopts'"'
    }
    if `"`savefile'"' != "" {
        if scalar(`PERFECT') == 0 {
            _ogn_dosave _ogn_save_ne `"`savefile'"' "`savereplace'" "orgamen tree: equilibria of the induced normal form"
        }
        else {
            preserve
            quietly {
                clear
                svmat double `TREE', names(col)
                label data "orgamen tree: backward induction"
                save `"`savefile'"', `savereplace'
            }
            restore
            di as txt `"(results saved to `savefile')"'
        }
    }
    return scalar perfect = scalar(`PERFECT')
    capture confirm matrix `VROOT'
    if !_rc return matrix value = `VROOT', copy
    capture confirm matrix `TREE'
    if !_rc return matrix tree = `TREE', copy
    if scalar(`PERFECT') == 0 {
        return scalar n_ne   = scalar(`NNE')
        return scalar n_pure = scalar(`NPURE')
        return scalar maxregret = scalar(`REG')
        capture confirm matrix `NE'
        if !_rc return matrix ne = `NE', copy
    }
end

program define _ogn_treegraph
    version 15.0
    args gopts
    preserve
    quietly {
        clear
        mata: _ogn_treedata()
        gen double mx = (x + px)/2
        gen double my = (y + py)/2
    }
    local plots (pcspike py px y x if py < ., lcolor(gs11))
    quietly count if onpath == 1 & py < .
    if r(N) > 0 local plots `plots' (pcspike py px y x if onpath == 1 & py < ., lcolor(cranberry) lwidth(thick))
    local plots `plots' (scatter y x if terminal == 0 & mover > 0, msymbol(O) msize(medlarge) mcolor(navy) mlabel(nodelab) mlabpos(12) mlabsize(small))
    quietly count if terminal == 0 & mover == 0
    if r(N) > 0 local plots `plots' (scatter y x if terminal == 0 & mover == 0, msymbol(D) msize(medlarge) mcolor(orange) mlabel(nodelab) mlabpos(12) mlabsize(small))
    local plots `plots' (scatter y x if terminal == 1, msymbol(S) msize(small) mcolor(black) mlabel(nodelab) mlabpos(6) mlabsize(vsmall))
    local plots `plots' (scatter my mx if py < ., msymbol(none) mlabel(edgelab) mlabpos(0) mlabsize(vsmall) mlabcolor(maroon))
    twoway `plots', legend(off) yscale(off) xscale(off) ylabel(, nogrid) xlabel(, nogrid) ///
        title("Game tree") note("Thick red branches: equilibrium (backward-induction) choices") `gopts'
    restore
end

* ---------------------------------------------------------------------------
program define _ogn_coop, rclass
    version 15.0
    syntax varlist(min=2 numeric) [if] [in], Value(varname numeric)   ///
        [ COST NAMes(string) MAXLP(integer 10) MAXDisplay(integer 30)   ///
          Format(string) SAVing(string) ]
    _ogn_common `"`format'"'
    _ogn_parsesave `"`saving'"'
    marksample touse
    markout `touse' `value'
    quietly count if `touse'
    if r(N) == 0 error 2000
    tempname SH BZ NUC LC EPS CONV SUP VN
    mata: _ogn_coop()
    _ogn_dosave _ogn_save_vec `"`savefile'"' "`savereplace'" "orgamen coop: solution concepts"
    return scalar vN = scalar(`VN')
    return scalar epsilon = scalar(`EPS')
    return scalar convex = scalar(`CONV')
    return scalar superadditive = scalar(`SUP')
    foreach M in SH BZ NUC LC {
        capture confirm matrix ``M''
        if !_rc {
            local rn = cond("`M'" == "SH", "shapley", cond("`M'" == "BZ", "banzhaf", cond("`M'" == "NUC", "nucleolus", "leastcore")))
            return matrix `rn' = ``M'', copy
        }
    }
end

* ---------------------------------------------------------------------------
program define _ogn_voting, rclass
    version 15.0
    syntax varname(numeric) [if] [in], Quota(real)                     ///
        [ RELative ID(varname) SCALE(real 1) MAXDisplay(integer 30)    ///
          Format(string) SAVing(string) ]
    if `scale' <= 0 {
        di as err "scale() must be positive"
        exit 198
    }
    if "`relative'" != "" & (`quota' <= 0 | `quota' > 1) {
        di as err "with {bf:relative}, quota() is a share of the total weight in (0, 1]"
        exit 198
    }
    _ogn_common `"`format'"'
    _ogn_parsesave `"`saving'"'
    marksample touse
    quietly count if `touse'
    if r(N) == 0 error 2000
    tempname SS BZ QUOTA WTOT NVETO
    mata: _ogn_voting()
    _ogn_dosave _ogn_save_vec `"`savefile'"' "`savereplace'" "orgamen voting: power indices"
    return scalar quota = scalar(`QUOTA')
    return scalar total_weight = scalar(`WTOT')
    return scalar veto = scalar(`NVETO')
    capture confirm matrix `SS'
    if !_rc return matrix shapley_shubik = `SS', copy
    capture confirm matrix `BZ'
    if !_rc return matrix banzhaf = `BZ', copy
end

* ---------------------------------------------------------------------------
program define _ogn_olig, rclass
    version 15.0
    syntax varname(numeric) [if] [in], A(string) B(string)             ///
        [ MODel(string) LEADer(varname numeric) FIXed(varname numeric) ///
          BY(varlist) ID(varname) GENerate(name)                       ///
          MAXDisplay(integer 30) Format(string) SAVing(string) ]
    _ogn_common `"`format'"'
    _ogn_parsesave `"`saving'"'
    local models = lower(`"`model'"')
    if "`models'" == "" | "`models'" == "all" local models "cournot stackelberg bertrand cartel"
    foreach m of local models {
        if !inlist("`m'", "cournot", "stackelberg", "bertrand", "cartel") {
            di as err "model(): `m' is not one of cournot, stackelberg, bertrand, cartel"
            exit 198
        }
    }
    marksample touse
    if "`fixed'" != "" markout `touse' `fixed'
    tempvar avar bvar grp ord
    foreach p in a b {
        capture confirm numeric variable ``p''
        if !_rc quietly gen double ``p'var' = ``p''
        else {
            capture confirm number ``p''
            if _rc {
                di as err "`p'() must be a number or a numeric variable"
                exit 198
            }
            quietly gen double ``p'var' = ``p''
        }
    }
    markout `touse' `avar' `bvar'
    quietly count if `touse'
    if r(N) == 0 error 2000
    if "`by'" != "" quietly egen long `grp' = group(`by') if `touse'
    else quietly gen long `grp' = 1 if `touse'
    local genvars
    if "`generate'" != "" {
        foreach m in cournot stackelberg bertrand cartel {
            foreach v in q pi {
                confirm new variable `generate'`v'_`m'
                quietly gen double `generate'`v'_`m' = .
                local genvars `genvars' `generate'`v'_`m'
            }
        }
    }
    quietly gen long `ord' = _n
    sort `touse' `grp' `ord'
    tempname RES NMKT
    capture noisily mata: _ogn_olig()
    local rc = _rc
    sort `ord'
    if `rc' exit `rc'
    _ogn_dosave _ogn_save_vec `"`savefile'"' "`savereplace'" "orgamen oligopoly: firm-level results"
    return scalar markets = scalar(`NMKT')
    capture confirm matrix `RES'
    if !_rc return matrix results = `RES', copy
    return local models "`models'"
end

* ---------------------------------------------------------------------------
program define _ogn_bargain, rclass
    version 15.0
    syntax varlist(min=2 numeric) [if] [in]                             ///
        [, DISagree(numlist) POWer(numlist >0) ID(varname) NAMes(string) ///
           MAXDisplay(integer 30) Format(string) SAVing(string) ]
    _ogn_common `"`format'"'
    _ogn_parsesave `"`saving'"'
    marksample touse
    quietly count if `touse'
    if r(N) == 0 error 2000
    tempname SOL IDEAL
    mata: _ogn_bargain()
    _ogn_dosave _ogn_save_vec `"`savefile'"' "`savereplace'" "orgamen bargain: solutions"
    capture confirm matrix `SOL'
    if !_rc return matrix solutions = `SOL', copy
    capture confirm matrix `IDEAL'
    if !_rc return matrix ideal = `IDEAL', copy
end

* ---------------------------------------------------------------------------
program define _ogn_evolve, rclass
    version 15.0
    syntax [varlist(numeric default=none)] [if] [in]                    ///
        [, Matrix(name) LABels(string) START(numlist >=0)               ///
           STEPS(integer 2000) DT(real 0.01) GRaph                       ///
           MAXDisplay(integer 30) Format(string) SAVing(string) * ]
    local graphopts `options'
    if "`varlist'" == "" & "`matrix'" == "" {
        di as err "give the payoff matrix as a {it:varlist} (one row per strategy) or in matrix()"
        exit 198
    }
    if `steps' < 1 | `dt' <= 0 {
        di as err "steps() and dt() must be positive"
        exit 198
    }
    _ogn_common `"`format'"'
    _ogn_parsesave `"`saving'"'
    if "`matrix'" != "" {
        confirm matrix `matrix'
        tempvar touse
        quietly gen byte `touse' = 1
    }
    else {
        marksample touse
    }
    tempname SNE XEND NNE NESS
    mata: _ogn_evolve()
    if "`graph'" != "" {
        preserve
        quietly {
            clear
            mata: _ogn_trajdata()
        }
        local plots
        local i = 0
        foreach v of varlist share* {
            local ++i
            local lab : word `i' of `labels'
            if "`lab'" == "" local lab "Strategy `i'"
            local plots `plots' (line `v' time, lwidth(medthick))
            local leg `leg' `i' `"`lab'"'
        }
        twoway `plots', legend(order(`leg') rows(1) size(small)) ytitle("Population share") ///
            xtitle("Time") title("Replicator dynamics") `graphopts'
        restore
    }
    _ogn_dosave _ogn_save_vec `"`savefile'"' "`savereplace'" "orgamen evolve: symmetric equilibria"
    return scalar n_ne = scalar(`NNE')
    return scalar n_ess = scalar(`NESS')
    capture confirm matrix `SNE'
    if !_rc return matrix ne = `SNE', copy
    capture confirm matrix `XEND'
    if !_rc return matrix x_end = `XEND', copy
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
real colvector _ogn_sel(real vector v)
{
    real vector k
    if (length(v) == 0) return(J(0, 1, .))
    k = selectindex(v)
    if (length(k) == 0) return(J(0, 1, .))
    return(colshape(k, 1))
}

// widen a %w.df format so that the largest value in M prints in fixed notation
string scalar _ogn_fmtw(real matrix M, string scalar fmt)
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

string scalar _ogn_f(real scalar x, string scalar fmt)
{
    if (x >= .) return(".")
    if (abs(x) < 1e-12) x = 0
    return(strtrim(sprintf(_ogn_fmtw(x, fmt), x)))
}

// make labels valid, unique and at most 32 characters
string colvector _ogn_labels(string colvector s, string scalar pre)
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
void _ogn_showmat(real matrix M, string colvector rl, string colvector cl,
                 string scalar fmt, string scalar rtitle, real scalar maxr,
                 real scalar maxc)
{
    string scalar nm
    if (rows(M) > maxr | cols(M) > maxc) {
        printf("{txt}  (%g x %g table not shown: above the display limit; see stored results)\n",
               rows(M), cols(M))
        return
    }
    nm = st_tempname()
    st_matrix(nm, M)
    st_matrixrowstripe(nm, (J(rows(M), 1, ""), rl))
    st_matrixcolstripe(nm, (J(cols(M), 1, ""), cl))
    stata("matlist " + nm + ", format(" + _ogn_fmtw(M, fmt) + ") border(rows) rowtitle(" + rtitle + ")")
    stata("capture matrix drop " + nm)
}

// Gauss-Jordan pivot on (r, e): rank-one update of the rows that change only
void _ogn_pivot(real matrix T, real scalar r, real scalar e)
{
    real rowvector pr
    real colvector cv, nz
    real matrix U
    pr = T[r, .] :/ T[r, e]
    cv = T[., e]
    cv[r] = 0
    nz = _ogn_sel(cv :!= 0)
    if (rows(nz) > 0) {
        U = T[nz, .] - cv[nz] * pr
        T[nz, .] = U :* (abs(U) :>= 1e-13)
    }
    T[r, .] = pr :* (abs(pr) :>= 1e-13)
}

void _ogn_tab(real matrix T, real rowvector basis, string rowvector vn,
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
    stata("matlist " + nm + ", format(" + _ogn_fmtw(T, fmt) + ") border(rows) rowtitle(Basis) lines(rowtotal)")
    stata("capture matrix drop " + nm)
}

// primal simplex on a tableau whose last row is z - c'x = 0 (maximisation)
// Dantzig's rule with smallest-basis-index tie breaking; switches to
// Bland's rule (anti-cycling) after half of the iteration budget.
// returns 0 optimal, 2 unbounded, 3 iteration limit
real scalar _ogn_simplex(real matrix T, real rowvector basis, real rowvector allowed,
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
    if (show) _ogn_tab(T, basis, vn, fmt, "Initial tableau", zname)
    while (1) {
        it++
        if (it > maxit) return(3)
        obj = T[m + 1, 1..N] :* allowed
        if (it > maxit / 2) {
            idx = _ogn_sel(obj :< -tol)
            if (rows(idx) == 0) return(0)
            e = idx[1]
        }
        else {
            best = min(obj)
            if (best >= -tol) return(0)
            idx = _ogn_sel(obj :== best)
            e = idx[1]
        }
        if (m == 0) return(2)
        col = T[1..m, e]
        pos = _ogn_sel(col :> tol)
        if (rows(pos) == 0) return(2)
        q    = T[pos, N + 1] :/ col[pos]
        qmin = min(q)
        cand = pos[_ogn_sel(q :<= qmin + 1e-12 * (1 + abs(qmin)))]
        r = cand[1]
        for (i = 2; i <= rows(cand); i++) if (basis[cand[i]] < basis[r]) r = cand[i]
        if (show) {
            printf("{txt}Iteration %g: entering {res}%s{txt}, leaving {res}%s{txt}, pivot = {res}%s\n",
                   it, vn[e], vn[basis[r]], _ogn_f(T[r, e], fmt))
        }
        _ogn_pivot(T, r, e)
        basis[r] = e
        rhs = T[1..m, N + 1]
        T[1..m, N + 1] = rhs :* (1 :- ((rhs :< 0) :& (rhs :> -1e-9)))
        if (show) _ogn_tab(T, basis, vn, fmt, "Tableau after iteration " + strofreal(it), zname)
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
real scalar _ogn_lp(real rowvector c, real matrix A0, real colvector b0,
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
    oidx = _ogn_sel(keep)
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
        st = _ogn_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "w", maxit)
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
                    _ogn_pivot(T, i, piv)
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
    st = _ogn_simplex(T, basis, J(1, N, 1), tol, show, vn, fmt, "z", maxit)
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
real scalar _ogn_viol(real matrix A, real colvector b, real colvector sg, real rowvector x)
{
    real colvector lhs, sc, v
    if (rows(A) == 0) return(0)
    lhs = A * x'
    sc  = rowmax((J(rows(b), 1, 1), abs(b)))
    v   = (sg :== 1) :* (lhs - b) + (sg :== 2) :* (b - lhs) + (sg :== 3) :* abs(lhs - b)
    return(max((0, max(v :/ sc))))
}

// clip the line a1*x + a2*y = bb to the box [0,X1] x [0,X2]; returns 1 x 4 or 1 x 0
real rowvector _ogn_clip(real scalar a1, real scalar a2, real scalar bb,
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
real scalar _ogn_now()
{
    return(clock(c("current_date") + " " + c("current_time"), "DMYhms") / 1000)
}

// ============================================================ orgamen: common
real scalar _ogn_first(real vector v)
{
    return(v[1])
}

real scalar _ogn_prodv(real rowvector k, real scalar a, real scalar b)
{
    real scalar p, j
    p = 1
    for (j = a; j <= b; j++) p = p * k[j]
    return(p)
}

void _ogn_post(string scalar nm, real matrix M, string colvector rl, string colvector cl)
{
    real scalar lim
    lim = strtoreal(st_local("maxmat"))
    if (rows(M) > lim | cols(M) > lim | rows(M) == 0 | cols(M) == 0) {
        printf("{txt}(note: a %g x %g result exceeds the matrix limit; not posted in r(); use saving())\n",
               rows(M), cols(M))
        return
    }
    st_matrix(nm, M)
    if (rows(rl) == rows(M)) st_matrixrowstripe(nm, (J(rows(M), 1, ""), rl))
    if (rows(cl) == cols(M)) st_matrixcolstripe(nm, (J(cols(M), 1, ""), cl))
}

real colvector _ogn_rowsof(real scalar A, real scalar ki, real scalar t)
{
    return(t :+ ki :* (0::(A - 1)))
}

// strategy codes (M x N) for all profiles, last player fastest
real matrix _ogn_profS(real rowvector k)
{
    real scalar N, M, j, st
    real matrix S
    real colvector r
    N = cols(k)
    M = _ogn_prodv(k, 1, N)
    S = J(M, N, .)
    r = (0::(M - 1))
    for (j = 1; j <= N; j++) {
        st = _ogn_prodv(k, j + 1, N)
        S[., j] = mod(floor(r :/ st), k[j]) :+ 1
    }
    return(S)
}

// expected payoff of each pure strategy of player i against the mixed
// strategies of the others; sig is the stacked mixed-strategy vector and
// offk[j] the offset of player j in sig
real colvector _ogn_epay(real colvector Ui, real rowvector k, real colvector sig,
                         real rowvector offk, real scalar i)
{
    real colvector w, X
    real matrix Y
    real scalar j, A, B, N
    N = cols(k)
    w = 1
    for (j = 1; j <= N; j++) {
        if (j == i) w = w # J(k[j], 1, 1)
        else        w = w # sig[(offk[j] + 1)..(offk[j] + k[j])]
    }
    A = _ogn_prodv(k, 1, i - 1)
    B = _ogn_prodv(k, i + 1, N)
    X = rowsum(colshape(Ui :* w, B))
    Y = colshape(X, k[i])
    return(colsum(Y)')
}

real scalar _ogn_regret(real matrix U, real rowvector k, real colvector sig, real rowvector offk)
{
    real scalar i, r
    real colvector v, s
    r = 0
    for (i = 1; i <= cols(k); i++) {
        v = _ogn_epay(U[., i], k, sig, offk, i)
        s = sig[(offk[i] + 1)..(offk[i] + k[i])]
        r = max((r, max(v) - s' * v))
    }
    return(r)
}

// best-response information for player i: isbr (profile's own strategy is a
// best response), mxr (best payoff against the same opponents), and the pure
// maxmin and minmax values
void _ogn_brinfo(real colvector Ui, real rowvector k, real scalar i, real scalar tol,
                 real colvector isbr, real colvector mxr, real scalar maxmin, real scalar minmax)
{
    real scalar A, B, ki, t, N
    real matrix X, Mx, Xt, IS, MX
    real colvector r
    N  = cols(k)
    A  = _ogn_prodv(k, 1, i - 1)
    B  = _ogn_prodv(k, i + 1, N)
    ki = k[i]
    X  = colshape(Ui, B)
    maxmin = .
    for (t = 1; t <= ki; t++) {
        Xt = X[_ogn_rowsof(A, ki, t), .]
        if (t == 1) Mx = Xt
        else        Mx = Mx :* (Mx :>= Xt) + Xt :* (Xt :> Mx)
        if (t == 1) maxmin = min(Xt)
        else        maxmin = max((maxmin, min(Xt)))
    }
    minmax = min(Mx)
    IS = J(A * ki, B, 0)
    MX = J(A * ki, B, .)
    for (t = 1; t <= ki; t++) {
        r = _ogn_rowsof(A, ki, t)
        IS[r, .] = (X[r, .] :>= Mx :- tol)
        MX[r, .] = Mx
    }
    isbr = colshape(IS, 1)
    mxr  = colshape(MX, 1)
}

// reduced game for the strategies flagged alive in AL (N x kmax)
void _ogn_reduce(real matrix U, real matrix S, real matrix AL, real matrix Ur, real rowvector kr)
{
    real colvector mask
    real scalar j
    mask = J(rows(U), 1, 1)
    for (j = 1; j <= cols(S); j++) mask = mask :* (AL[j, S[., j]])'
    Ur = select(U, mask)
    kr = rowsum(AL)'
}

// Newton's method on the indifference conditions of one support profile.
// SUP: N x kmax matrix of strategy indices (padded with 0), sz: support sizes.
// Returns 1 and the stacked mixed strategy in sig on success.
real scalar _ogn_newton(real matrix U, real rowvector k, real rowvector offk,
                        real matrix SUP, real rowvector sz, real scalar start,
                        real colvector sig, real scalar tolreg)
{
    real scalar N, K, nv, i, j, a, b, it, lam, fn, fn2, row, ok
    real rowvector offz
    real colvector z, f, f2, dz, v, d, sig2, zz, s
    real matrix Jm
    N = cols(k)
    K = sum(k)
    offz = J(1, N, 0)
    for (i = 2; i <= N; i++) offz[i] = offz[i - 1] + sz[i - 1]
    nv = sum(sz) + N
    z = J(nv, 1, 0)
    for (i = 1; i <= N; i++) {
        for (a = 1; a <= sz[i]; a++) {
            if (start == 1) z[offz[i] + a] = 1
            else z[offz[i] + a] = 1 + 0.5 * sin(1.7 * a * start + i)
        }
        z[(offz[i] + 1)..(offz[i] + sz[i])] = z[(offz[i] + 1)..(offz[i] + sz[i])] :/
                                              sum(z[(offz[i] + 1)..(offz[i] + sz[i])])
    }
    sig = _ogn_zsig(z, k, offk, offz, SUP, sz)
    for (i = 1; i <= N; i++) {
        v = _ogn_epay(U[., i], k, sig, offk, i)
        z[sum(sz) + i] = mean(v[SUP[i, 1..sz[i]]'])
    }
    for (it = 1; it <= 60; it++) {
        f = _ogn_resid(U, k, offk, offz, SUP, sz, z)
        if (hasmissing(f)) return(0)
        fn = max(abs(f))
        if (fn < 1e-12) break
        // Jacobian
        sig = _ogn_zsig(z, k, offk, offz, SUP, sz)
        Jm = J(nv, nv, 0)
        row = 0
        for (i = 1; i <= N; i++) {
            for (j = 1; j <= N; j++) {
                if (j == i) continue
                for (b = 1; b <= sz[j]; b++) {
                    sig2 = sig
                    sig2[(offk[j] + 1)..(offk[j] + k[j])] = J(k[j], 1, 0)
                    sig2[offk[j] + SUP[j, b]] = 1
                    d = _ogn_epay(U[., i], k, sig2, offk, i)
                    Jm[(row + 1)..(row + sz[i]), offz[j] + b] = d[SUP[i, 1..sz[i]]']
                }
            }
            Jm[(row + 1)..(row + sz[i]), sum(sz) + i] = J(sz[i], 1, -1)
            Jm[row + sz[i] + 1, (offz[i] + 1)..(offz[i] + sz[i])] = J(1, sz[i], 1)
            row = row + sz[i] + 1
        }
        dz = lusolve(Jm, -f)
        if (hasmissing(dz)) return(0)
        lam = 1
        while (lam > 1e-6) {
            zz = z + lam * dz
            f2 = _ogn_resid(U, k, offk, offz, SUP, sz, zz)
            if (!hasmissing(f2)) {
                fn2 = max(abs(f2))
                if (fn2 <= (1 - 1e-4 * lam) * fn) break
            }
            lam = lam / 2
        }
        z = z + lam * dz
    }
    f = _ogn_resid(U, k, offk, offz, SUP, sz, z)
    if (hasmissing(f)) return(0)
    if (max(abs(f)) > 1e-9) return(0)
    sig = _ogn_zsig(z, k, offk, offz, SUP, sz)
    if (any(sig :< -1e-9)) return(0)
    sig = sig :* (sig :> 1e-15)
    for (i = 1; i <= N; i++) {
        s = sig[(offk[i] + 1)..(offk[i] + k[i])]
        sig[(offk[i] + 1)..(offk[i] + k[i])] = s :/ sum(s)
    }
    if (_ogn_regret(U, k, sig, offk) > tolreg) return(0)
    return(1)
}

real colvector _ogn_zsig(real colvector z, real rowvector k, real rowvector offk,
                         real rowvector offz, real matrix SUP, real rowvector sz)
{
    real colvector sig
    real scalar i, a
    sig = J(sum(k), 1, 0)
    for (i = 1; i <= cols(k); i++) {
        for (a = 1; a <= sz[i]; a++) sig[offk[i] + SUP[i, a]] = z[offz[i] + a]
    }
    return(sig)
}

real colvector _ogn_resid(real matrix U, real rowvector k, real rowvector offk,
                          real rowvector offz, real matrix SUP, real rowvector sz,
                          real colvector z)
{
    real colvector f, sig, v
    real scalar i, row, N
    N = cols(k)
    sig = _ogn_zsig(z, k, offk, offz, SUP, sz)
    f = J(sum(sz) + N, 1, .)
    row = 0
    for (i = 1; i <= N; i++) {
        v = _ogn_epay(U[., i], k, sig, offk, i)
        f[(row + 1)..(row + sz[i])] = v[SUP[i, 1..sz[i]]'] :- z[sum(sz) + i]
        f[row + sz[i] + 1] = sum(z[(offz[i] + 1)..(offz[i] + sz[i])]) - 1
        row = row + sz[i] + 1
    }
    return(f)
}

real scalar _ogn_nextcomb(real rowvector c, real scalar n)
{
    real scalar kk, i, j
    kk = cols(c)
    i = kk
    while (i >= 1) {
        if (c[i] != n - kk + i) break
        i--
    }
    if (i < 1) return(0)
    c[i] = c[i] + 1
    for (j = i + 1; j <= kk; j++) c[j] = c[j - 1] + 1
    return(1)
}

real scalar _ogn_isnew(real matrix E, real rowvector r, real scalar K)
{
    if (rows(E) == 0) return(1)
    return(min(rowmax(abs(E[., 1..K] :- r[1..K]))) >= 1e-7)
}

// load an n-player game from the data: strategy variables and payoff variables
void _ogn_loadgame(string rowvector sv, string rowvector pv, string scalar touse,
                   real matrix U, real rowvector k, string matrix LAB)
{
    real scalar N, R, j, r, M, t, idx, kmax
    real matrix code
    real colvector num, cnt, ids
    real rowvector stride
    real matrix P
    string colvector sc, lev
    transmorphic AA
    N = cols(sv)
    P = st_data(., pv, touse)
    R = rows(P)
    code = J(R, N, .)
    k = J(1, N, .)
    kmax = 0
    LAB = J(N, 0, "")
    for (j = 1; j <= N; j++) {
        if (st_isstrvar(sv[j])) {
            sc = strtrim(st_sdata(., sv[j], touse))
            lev = uniqrows(sc)
        }
        else {
            num = st_data(., sv[j], touse)
            if (hasmissing(num)) {
                printf("{err}strategy variable %s contains missing values\n", sv[j])
                exit(error(504))
            }
            lev = strofreal(uniqrows(num), "%21.0g")
            sc = strofreal(num, "%21.0g")
        }
        k[j] = rows(lev)
        if (k[j] > kmax) {
            LAB = (LAB, J(N, k[j] - kmax, ""))
            kmax = k[j]
        }
        LAB[j, 1..k[j]] = lev'
        AA = asarray_create()
        for (t = 1; t <= k[j]; t++) asarray(AA, lev[t], t)
        for (r = 1; r <= R; r++) code[r, j] = asarray(AA, sc[r])
    }
    M = _ogn_prodv(k, 1, N)
    stride = J(1, N, 1)
    for (j = N - 1; j >= 1; j--) stride[j] = stride[j + 1] * k[j + 1]
    ids = 1 :+ (code :- 1) * stride'
    cnt = J(M, 1, 0)
    for (r = 1; r <= R; r++) cnt[ids[r]] = cnt[ids[r]] + 1
    if (any(cnt :> 1)) {
        printf("{err}%g strategy profile(s) appear more than once in the data\n", sum(cnt :> 1))
        exit(error(498))
    }
    if (any(cnt :== 0)) {
        printf("{err}the data contain %g of the %g strategy profiles; every combination of strategies needs one row\n",
               sum(cnt :> 0), M)
        exit(error(498))
    }
    if (hasmissing(P)) {
        printf("{err}payoff variables contain missing values\n")
        exit(error(504))
    }
    U = J(M, N, .)
    U[ids, .] = P
}

string scalar _ogn_proflab(real rowvector s, string matrix LAB)
{
    string scalar t
    real scalar j
    t = "("
    for (j = 1; j <= cols(s); j++) t = t + (j > 1 ? ", " : "") + LAB[j, s[j]]
    return(t + ")")
}

// ============================================================ orgamen normal
void _ogn_normal()
{
    real matrix U
    real rowvector k
    string matrix LAB
    string rowvector sv, pv, pn
    sv = tokens(st_local("varlist"))
    pv = tokens(st_local("payoffs"))
    pn = (st_local("names") != "" ? tokens(st_local("names")) : sv)
    if (cols(pn) != cols(sv)) {
        printf("{err}names() must contain one name per player\n")
        exit(error(198))
    }
    U = J(0, 0, .)
    k = J(1, 0, .)
    LAB = J(0, 0, "")
    _ogn_loadgame(sv, pv, st_local("touse"), U, k, LAB)
    printf("\n{txt}{hline 78}\n")
    printf("{res}%g-player game in strategic (normal) form{txt}\n", cols(k))
    printf("{txt}{hline 78}\n")
    _ogn_ncore(U, k, LAB, pn)
}

void _ogn_ncore(real matrix U, real rowvector k, string matrix LAB, string rowvector pn)
{
    real matrix S, AL, Ur, E, SUP, SZ, ISBR, MXR, CM, keys
    real rowvector kr, offk, offkr, sz, ord, sgrow, srow, maxmin, minmax, dev, ustar, pe
    real colvector isbr, mxr, ne, W, phi, D, sig, sigr, ai, ok, mask, pidx, cand
    real rowvector pay
    real scalar N, M, i, j, t, t2, tol, tolreg, maxd, scale, npure, isdom, changed, nrem
    real scalar dom, A, B, nsz, ns, tried, maxenum, maxne, mtime, t0, found, done, K, Kr, why
    real scalar e, rstar, best, dstar, de, p, wopt, nshow, ispot, mode, exhaustive, r, q
    real scalar st, a, kmax, maxsupp, totsize, pmax, ii
    string rowvector tg
    string scalar fmt, how, mixed
    real matrix X, Xt, Xt2
    real rowvector stride
    real colvector idp, idc, welf
    string colvector cn

    fmt = st_local("format")
    tol = strtoreal(st_local("tolerance"))
    maxd = strtoreal(st_local("maxdisplay"))
    maxenum = strtoreal(st_local("maxenum"))
    maxne = strtoreal(st_local("maxne"))
    mtime = strtoreal(st_local("mtime"))
    maxsupp = strtoreal(st_local("maxsupp"))
    mixed = st_local("mixed")
    how = st_local("dominance")
    N = cols(k)
    M = rows(U)
    K = sum(k)
    offk = J(1, N, 0)
    for (i = 2; i <= N; i++) offk[i] = offk[i - 1] + k[i - 1]
    scale = max((1, max(abs(U))))
    tolreg = 1e-7 * scale
    S = _ogn_profS(k)

    for (i = 1; i <= N; i++) {
        printf("{txt}  %s: %g strategies", pn[i], k[i])
        if (k[i] <= 12) {
            printf(" (")
            for (t = 1; t <= k[i]; t++) printf("%s%s", (t > 1 ? ", " : ""), LAB[i, t])
            printf(")")
        }
        printf("\n")
    }
    printf("{txt}  Strategy profiles: %g\n", M)

    // ---------------------------------------------------- pure equilibria
    printf("\n{res}Step 1. Pure-strategy Nash equilibria (best-response check for every player){txt}\n")
    ok = J(M, 1, 1)
    MXR = J(M, N, .)
    maxmin = J(1, N, .)
    minmax = J(1, N, .)
    for (i = 1; i <= N; i++) {
        isbr = J(0, 1, .)
        mxr = J(0, 1, .)
        a = .
        q = .
        _ogn_brinfo(U[., i], k, i, tol * scale, isbr, mxr, a, q)
        ok = ok :* isbr
        MXR[., i] = mxr
        maxmin[i] = a
        minmax[i] = q
    }
    pidx = _ogn_sel(ok)
    npure = rows(pidx)
    E = J(0, K + N + 1, .)
    for (r = 1; r <= npure; r++) {
        sgrow = J(1, K, 0)
        for (i = 1; i <= N; i++) sgrow[offk[i] + S[pidx[r], i]] = 1
        if (rows(E) < maxne) E = E \ (sgrow, U[pidx[r], .], 0)
        if (r <= maxd) {
            printf("{txt}  %s  payoffs (", _ogn_proflab(S[pidx[r], .], LAB))
            for (i = 1; i <= N; i++) printf("%s%s", (i > 1 ? ", " : ""), _ogn_f(U[pidx[r], i], fmt))
            printf(")\n")
        }
    }
    if (npure == 0) printf("{txt}  No pure-strategy Nash equilibrium exists.\n")
    else {
        if (npure > maxd) printf("{txt}  ... %g pure equilibria in total.\n", npure)
        else printf("{txt}  Pure equilibria: %g\n", npure)
    }

    // ---------------------------------------------------- dominance
    printf("\n{res}Step 2. Iterated elimination of dominated strategies (%s){txt}\n", how)
    kmax = max(k)
    AL = J(N, kmax, 0)
    for (i = 1; i <= N; i++) AL[i, 1..k[i]] = J(1, k[i], 1)
    nrem = 0
    if (how != "none") {
        changed = 1
        while (changed) {
            changed = 0
            Ur = J(0, 0, .)
            kr = J(1, 0, .)
            _ogn_reduce(U, S, AL, Ur, kr)
            for (i = 1; i <= N; i++) {
                if (kr[i] < 2) continue
                ai = _ogn_sel(AL[i, .]')
                A = _ogn_prodv(kr, 1, i - 1)
                B = _ogn_prodv(kr, i + 1, N)
                X = colshape(Ur[., i], B)
                for (t = 1; t <= kr[i] & !changed; t++) {
                    Xt = X[_ogn_rowsof(A, kr[i], t), .]
                    for (t2 = 1; t2 <= kr[i]; t2++) {
                        if (t2 == t) continue
                        Xt2 = X[_ogn_rowsof(A, kr[i], t2), .]
                        if (how == "strict") isdom = all(Xt2 :> Xt :+ tol * scale)
                        else isdom = all(Xt2 :>= Xt :- tol * scale) & any(Xt2 :> Xt :+ tol * scale)
                        if (isdom) {
                            nrem++
                            if (nrem <= maxd) printf("{txt}  (%g) %s: %s is %sly dominated by %s -> removed\n",
                                                     nrem, pn[i], LAB[i, ai[t]], how, LAB[i, ai[t2]])
                            AL[i, ai[t]] = 0
                            changed = 1
                            break
                        }
                    }
                }
                if (changed) break
            }
        }
    }
    Ur = J(0, 0, .)
    kr = J(1, 0, .)
    _ogn_reduce(U, S, AL, Ur, kr)
    if (how == "none") printf("{txt}  Not applied.\n")
    else if (nrem == 0) printf("{txt}  No %sly dominated strategies found.\n", how)
    else {
        if (nrem > maxd) printf("{txt}  ... %g removals in total.\n", nrem)
        printf("{txt}  Remaining game: ")
        for (i = 1; i <= N; i++) printf("%s%g", (i > 1 ? " x " : ""), kr[i])
        printf(" strategies\n")
        if (how == "weak") printf("{txt}  Note: weak dominance can remove some equilibria of the original game.\n")
    }

    // ---------------------------------------------------- welfare, security, Pareto
    printf("\n{res}Step 3. Security levels, welfare and efficiency{txt}\n")
    for (i = 1; i <= N; i++) {
        printf("{txt}  %s: maxmin (security level) = {res}%s{txt}; pure minmax (punishment level) = {res}%s\n",
               pn[i], _ogn_f(maxmin[i], fmt), _ogn_f(minmax[i], fmt))
    }
    W = rowsum(U)
    wopt = max(W)
    rstar = _ogn_first(_ogn_sel(W :== wopt))
    printf("{txt}  Social optimum (largest total payoff %s): %s\n", _ogn_f(wopt, fmt), _ogn_proflab(S[rstar, .], LAB))

    // ---------------------------------------------------- potential game
    printf("\n{res}Step 4. Potential-game test{txt}\n")
    phi = J(M, 1, 0)
    stride = _ogn_strides(k)
    idp = J(M, 1, 1)
    for (i = 1; i <= N; i++) {
        idc = idp + (S[., i] :- 1) :* stride[i]
        phi = phi + U[idc, i] - U[idp, i]
        idp = idc
    }
    ispot = 1
    for (i = 1; i <= N & ispot; i++) {
        A = _ogn_prodv(k, 1, i - 1)
        B = _ogn_prodv(k, i + 1, N)
        X = colshape(phi - U[., i], B)
        Xt = X[_ogn_rowsof(A, k[i], 1), .]
        for (t = 2; t <= k[i]; t++) {
            if (max(abs(X[_ogn_rowsof(A, k[i], t), .] - Xt)) > 1e-7 * scale) {
                ispot = 0
                break
            }
        }
    }
    if (ispot) {
        r = _ogn_first(_ogn_sel(phi :== max(phi)))
        printf("{txt}  The game is an exact potential game: every unilateral change of strategy changes the\n")
        printf("{txt}  deviator's payoff by exactly the change in one common potential function.\n")
        printf("{txt}  The potential is maximised at %s, which is a pure Nash equilibrium;\n", _ogn_proflab(S[r, .], LAB))
        printf("{txt}  best-response dynamics always converge to a pure equilibrium.\n")
    }
    else printf("{txt}  The game is not an exact potential game.\n")

    // ---------------------------------------------------- mixed equilibria
    exhaustive = 0
    tried = 0
    why = 0
    if (mixed != "none") {
        printf("\n{res}Step 5. Mixed-strategy Nash equilibria (support search ordered by support size){txt}\n")
        Kr = sum(kr)
        offkr = J(1, N, 0)
        for (i = 2; i <= N; i++) offkr[i] = offkr[i - 1] + kr[i - 1]
        // candidate support sizes
        if (maxsupp > 0) ord = colmin((kr \ J(1, N, maxsupp)))
        else ord = kr
        nsz = _ogn_prodv(ord, 1, N)
        if (nsz > 1e6) {
            printf("{txt}  (support sizes capped so that at most one million size patterns are examined)\n")
            while (nsz > 1e6) {
                pmax = max(ord)
                for (i = 1; i <= N; i++) if (ord[i] == pmax & pmax > 1) ord[i] = ord[i] - 1
                nsz = _ogn_prodv(ord, 1, N)
            }
        }
        SZ = _ogn_profS(ord)
        keys = (rowsum(SZ), rowmax(SZ) - rowmin(SZ), (1::rows(SZ)))
        keys = sort(keys, (1, 2, 3))
        SZ = SZ[keys[., 3], .]
        t0 = _ogn_now()
        done = 1
        for (ns = 1; ns <= rows(SZ); ns++) {
            sz = SZ[ns, .]
            // skip pure supports (already found exactly) except in reduced games
            CM = J(N, max(sz), 0)
            for (i = 1; i <= N; i++) CM[i, 1..sz[i]] = 1..sz[i]
            while (1) {
                tried++
                if (tried > maxenum) {
                    done = 0
                    why = 1
                    break
                }
                if (mod(tried, 100) == 0) {
                    if (mtime > 0 & _ogn_now() - t0 > mtime) {
                        done = 0
                        why = 2
                        break
                    }
                }
                for (st = 1; st <= (sum(sz) == N ? 1 : 2); st++) {
                    sigr = J(0, 1, .)
                    if (_ogn_newton(Ur, kr, offkr, CM, sz, st, sigr, tolreg)) {
                        sig = J(K, 1, 0)
                        for (i = 1; i <= N; i++) {
                            ai = _ogn_sel(AL[i, .]')
                            for (t = 1; t <= kr[i]; t++) sig[offk[i] + ai[t]] = sigr[offkr[i] + t]
                        }
                        sgrow = sig'
                        if (_ogn_isnew(E, sgrow, K)) {
                            pay = J(1, N, .)
                            for (i = 1; i <= N; i++) {
                                pay[i] = sig[(offk[i] + 1)..(offk[i] + k[i])]' *
                                         _ogn_epay(U[., i], k, sig, offk, i)
                            }
                            E = E \ (sgrow, pay, _ogn_regret(U, k, sig, offk))
                        }
                        break
                    }
                }
                if (rows(E) >= maxne & mixed != "all") {
                    done = 0
                    why = 3
                    break
                }
                // next support profile (odometer over players)
                i = N
                while (i >= 1) {
                    srow = CM[i, 1..sz[i]]
                    if (_ogn_nextcomb(srow, kr[i])) {
                        CM[i, 1..sz[i]] = srow
                        break
                    }
                    CM[i, 1..sz[i]] = 1..sz[i]
                    i--
                }
                if (i < 1) break
            }
            if (!done) break
        }
        exhaustive = done
        printf("{txt}  Support profiles examined: %g", tried)
        if (done) printf(" (all of them)\n")
        else {
            printf("\n{txt}  (search stopped by %s; further equilibria may exist)\n",
                   (why == 1 ? "maxenum()" : (why == 2 ? "the time limit mtime()" : "maxne()")))
        }
    }

    // ---------------------------------------------------- report equilibria
    ne = J(rows(E), 1, 0)
    printf("\n{res}Nash equilibria found: %g{txt} (%g pure)\n", rows(E), npure)
    for (e = 1; e <= min((rows(E), maxd)); e++) {
        p = (max(E[e, 1..K]) >= 1 - 1e-9 & sum(E[e, 1..K] :> 1e-9) == N)
        printf("\n{txt}  Equilibrium %g ({res}%s{txt}), regret %s\n", e, (p ? "pure" : "mixed"), _ogn_f(E[e, K + N + 1], "%9.2e"))
        for (i = 1; i <= N; i++) {
            printf("{txt}    %s:", pn[i])
            nshow = 0
            for (t = 1; t <= k[i]; t++) {
                if (E[e, offk[i] + t] > 1e-9) {
                    nshow++
                    if (nshow <= 12) printf("  %s = {res}%s{txt}", LAB[i, t], _ogn_f(E[e, offk[i] + t], fmt))
                }
            }
            if (nshow > 12) printf("  ...")
            printf("   payoff {res}%s{txt}\n", _ogn_f(E[e, K + i], fmt))
        }
    }
    if (rows(E) > maxd) printf("\n{txt}  ... %g equilibria in total (see r(ne) or saving()).\n", rows(E))

    // efficiency of equilibria
    if (rows(E) > 0) {
        welf = rowsum(E[., (K + 1)..(K + N)])
        printf("\n{txt}  Total payoff in equilibrium: best {res}%s{txt}, worst {res}%s{txt}; social optimum {res}%s\n",
               _ogn_f(max(welf), fmt), _ogn_f(min(welf), fmt), _ogn_f(wopt, fmt))
        if (min(welf) > 0 & wopt > 0) {
            printf("{txt}  Price of anarchy (optimum / worst equilibrium)  = {res}%s\n{txt}  Price of stability (optimum / best equilibrium) = {res}%s\n",
                   _ogn_f(wopt / min(welf), fmt), _ogn_f(wopt / max(welf), fmt))
        }
        for (r = 1; r <= npure & r <= maxd; r++) {
            pe = U[pidx[r], .]
            if (any(rowmin(U :>= pe) :& (rowmax(U :> pe :+ tol * scale)))) {
                printf("{txt}  Pure equilibrium %s is Pareto-dominated by another profile.\n", _ogn_proflab(S[pidx[r], .], LAB))
            }
        }
    }

    // ---------------------------------------------------- repeated game
    if (st_local("repeated") != "") {
        printf("\n{res}Step 6. Repeated game: sustaining a target profile with trigger strategies{txt}\n")
        rstar = rstar
        if (st_local("target") != "") {
            tg = tokens(st_local("target"))
            if (cols(tg) != N) {
                printf("{err}target() needs one strategy label per player\n")
                exit(error(198))
            }
            srow = J(1, N, .)
            for (i = 1; i <= N; i++) {
                for (t = 1; t <= k[i]; t++) if (LAB[i, t] == tg[i]) srow[i] = t
                if (srow[i] >= .) {
                    printf("{err}target(): %s is not a strategy of %s\n", tg[i], pn[i])
                    exit(error(198))
                }
            }
            rstar = 1 + (srow :- 1) * _ogn_strides(k)'
        }
        ustar = U[rstar, .]
        dev = MXR[rstar, .] - ustar
        printf("{txt}  Target profile %s with payoffs (", _ogn_proflab(S[rstar, .], LAB))
        for (i = 1; i <= N; i++) printf("%s%s", (i > 1 ? ", " : ""), _ogn_f(ustar[i], fmt))
        printf(")\n")
        for (i = 1; i <= N; i++) printf("{txt}    %s gains %s from the best one-shot deviation\n", pn[i], _ogn_f(dev[i], fmt))
        // punishment by pure minmax
        dstar = _ogn_crit(dev, ustar, minmax)
        printf("{txt}  Minmax punishment (harshest, ignores credibility): critical discount factor {res}%s\n",
               (dstar < . ? _ogn_f(dstar, fmt) : "none (target not above minmax)"))
        best = .
        a = .
        for (e = 1; e <= rows(E); e++) {
            de = _ogn_crit(dev, ustar, E[e, (K + 1)..(K + N)])
            if (de < best) {
                best = de
                a = e
            }
        }
        if (a < .) printf("{txt}  Nash reversion (grim trigger to equilibrium %g):    critical discount factor {res}%s\n",
                          a, _ogn_f(best, fmt))
        else {
            printf("{txt}  No equilibrium found gives every player less than the target,\n")
            printf("{txt}  so Nash reversion cannot sustain it.\n")
        }
        printf("{txt}  The target is sustainable in the infinitely repeated game when the players'\n")
        printf("{txt}  discount factor is at least the critical value.\n")
        st_numscalar(st_local("DCRIT"), best)
        st_numscalar(st_local("DMIN"), dstar)
    }

    // ---------------------------------------------------- returns
    cn = J(0, 1, "")
    for (i = 1; i <= N; i++) {
        for (t = 1; t <= k[i]; t++) cn = cn \ substr(strtoname(pn[i] + "_" + LAB[i, t]), 1, 32)
    }
    for (i = 1; i <= N; i++) cn = cn \ substr(strtoname("u_" + pn[i]), 1, 32)
    cn = cn \ "regret"
    if (rows(E) > 0) _ogn_post(st_local("NE"), E, ("ne" :+ strofreal(1::rows(E))), cn)
    st_numscalar(st_local("NNE"), rows(E))
    st_numscalar(st_local("NPURE"), npure)
    st_numscalar(st_local("REG"), (rows(E) > 0 ? max(E[., K + N + 1]) : .))
    st_numscalar(st_local("POT"), ispot)
    st_numscalar(st_local("EXH"), exhaustive)
    st_numscalar(st_local("NPROF"), M)
    st_numscalar(st_local("NPL"), N)
    _ogn_keepne(E, k, offk, LAB, pn, npure)
}

real rowvector _ogn_strides(real rowvector k)
{
    real rowvector stride
    real scalar j
    stride = J(1, cols(k), 1)
    for (j = cols(k) - 1; j >= 1; j--) stride[j] = stride[j + 1] * k[j + 1]
    return(stride)
}

real scalar _ogn_crit(real rowvector dev, real rowvector ustar, real rowvector pun)
{
    real scalar i, d, dmax
    dmax = 0
    for (i = 1; i <= cols(dev); i++) {
        if (dev[i] <= 1e-12) continue
        if (ustar[i] - pun[i] <= 1e-12) return(.)
        d = dev[i] / (dev[i] + ustar[i] - pun[i])
        if (d > dmax) dmax = d
    }
    return(dmax)
}

void _ogn_keepne(real matrix E, real rowvector k, real rowvector offk, string matrix LAB,
                 string rowvector pn, real scalar npure)
{
    external real matrix _ogn_KN
    external string matrix _ogn_KS
    real scalar e, i, t, K, N, r
    K = sum(k)
    N = cols(k)
    r = 0
    for (e = 1; e <= rows(E); e++) r = r + sum(E[e, 1..K] :> 1e-12)
    _ogn_KN = J(r, 5, .)
    _ogn_KS = J(r, 2, "")
    r = 0
    for (e = 1; e <= rows(E); e++) {
        for (i = 1; i <= N; i++) {
            for (t = 1; t <= k[i]; t++) {
                if (E[e, offk[i] + t] > 1e-12) {
                    r++
                    _ogn_KN[r, .] = (e, i, E[e, offk[i] + t], E[e, K + i], E[e, K + N + 1])
                    _ogn_KS[r, .] = (pn[i], LAB[i, t])
                }
            }
        }
    }
}

void _ogn_save_ne()
{
    external real matrix _ogn_KN
    external string matrix _ogn_KS
    real rowvector idx
    real scalar r
    r = rows(_ogn_KN)
    if (r > 0) st_addobs(r)
    idx = st_addvar(("long", "int"), ("equilibrium", "player_no"))
    if (r > 0) st_store(., idx, _ogn_KN[., 1..2])
    idx = st_addvar("str" + strofreal(max((1, (r > 0 ? max(strlen(_ogn_KS[., 1])) : 1)))), "player")
    if (r > 0) st_sstore(., idx, _ogn_KS[., 1])
    idx = st_addvar("str" + strofreal(max((1, (r > 0 ? max(strlen(_ogn_KS[., 2])) : 1)))), "strategy")
    if (r > 0) st_sstore(., idx, _ogn_KS[., 2])
    idx = st_addvar(("double", "double", "double"), ("prob", "payoff", "regret"))
    if (r > 0) st_store(., idx, _ogn_KN[., 3..5])
}

// ============================================================ orgamen tree
void _ogn_tree()
{
    real colvector id, par, pl, pr, info, prow, depth, firstc, nextsib, nch, bfs, choice, ties
    real colvector xpos, isleaf, onpath, stack, prb, chosen, dec
    real matrix PAY, VAL
    real scalar R, N, i, j, c, root, h, t, nq, perfect, tol, maxd, best, nt, r, cnt, m, top, p
    real scalar ntie, nleaf, z, ok
    string colvector act, nodelab, edgelab
    string rowvector pv, pn
    string scalar fmt, line, s
    transmorphic AA

    pv  = tokens(st_local("payoffs"))
    N   = cols(pv)
    pn  = (st_local("names") != "" ? tokens(st_local("names")) : ("P" :+ strofreal(1..N)))
    if (cols(pn) != N) {
        printf("{err}names() must contain one name per payoff variable\n")
        exit(error(198))
    }
    fmt = st_local("format")
    maxd = strtoreal(st_local("maxdisplay"))
    tol = 1e-9

    id  = st_data(., st_local("node"), st_local("touse"))
    par = st_data(., st_local("parent"), st_local("touse"))
    pl  = st_data(., st_local("player"), st_local("touse"))
    PAY = st_data(., pv, st_local("touse"))
    R = rows(id)
    if (st_local("prob") != "") pr = st_data(., st_local("prob"), st_local("touse"))
    else pr = J(R, 1, .)
    if (st_local("action") != "") {
        if (st_isstrvar(st_local("action"))) act = strtrim(st_sdata(., st_local("action"), st_local("touse")))
        else act = strofreal(st_data(., st_local("action"), st_local("touse")), "%21.0g")
    }
    else act = "n" :+ strofreal(id, "%21.0g")
    if (st_local("infoset") != "") info = st_data(., st_local("infoset"), st_local("touse"))
    else info = J(R, 1, .)

    if (hasmissing(id)) {
        printf("{err}node identifiers may not be missing\n")
        exit(error(504))
    }
    if (rows(uniqrows(id)) < R) {
        printf("{err}node identifiers must be unique\n")
        exit(error(498))
    }
    AA = asarray_create("real")
    for (i = 1; i <= R; i++) asarray(AA, id[i], i)
    prow = J(R, 1, .)
    root = 0
    for (i = 1; i <= R; i++) {
        if (par[i] >= .) {
            if (root > 0) {
                printf("{err}more than one root node (nodes with missing parent)\n")
                exit(error(498))
            }
            root = i
        }
        else {
            if (!asarray_contains(AA, par[i])) {
                printf("{err}node %g has parent %g, which is not in the data\n", id[i], par[i])
                exit(error(498))
            }
            prow[i] = asarray(AA, par[i])
        }
    }
    if (root == 0) {
        printf("{err}no root node: exactly one node must have a missing parent\n")
        exit(error(498))
    }
    // children lists in data order
    firstc = J(R, 1, 0)
    nextsib = J(R, 1, 0)
    nch = J(R, 1, 0)
    for (i = R; i >= 1; i--) {
        if (prow[i] < .) {
            nextsib[i] = firstc[prow[i]]
            firstc[prow[i]] = i
            nch[prow[i]] = nch[prow[i]] + 1
        }
    }
    // breadth-first order and depth
    bfs = J(R, 1, 0)
    depth = J(R, 1, .)
    bfs[1] = root
    depth[root] = 0
    nq = 1
    for (h = 1; h <= nq; h++) {
        c = firstc[bfs[h]]
        while (c > 0) {
            nq++
            if (nq > R) break
            bfs[nq] = c
            depth[c] = depth[bfs[h]] + 1
            c = nextsib[c]
        }
    }
    if (nq != R) {
        printf("{err}the nodes do not form a single tree (%g of %g nodes reachable from the root, or a cycle)\n", min((nq, R)), R)
        exit(error(498))
    }
    // validate nodes
    for (i = 1; i <= R; i++) {
        if (nch[i] == 0) {
            if (hasmissing(PAY[i, .])) {
                printf("{err}terminal node %g has missing payoffs\n", id[i])
                exit(error(504))
            }
        }
        else {
            if (pl[i] >= . | pl[i] < 0 | pl[i] > N | pl[i] != floor(pl[i])) {
                printf("{err}node %g has children, so player() must be 0 (chance) or 1 to %g\n", id[i], N)
                exit(error(498))
            }
            if (pl[i] == 0) {
                z = 0
                c = firstc[i]
                while (c > 0) {
                    if (pr[c] >= . | pr[c] < 0) {
                        printf("{err}branch to node %g leaves a chance node and needs a probability in prob()\n", id[c])
                        exit(error(498))
                    }
                    z = z + pr[c]
                    c = nextsib[c]
                }
                if (abs(z - 1) > 1e-8) {
                    printf("{err}probabilities at chance node %g sum to %g, not 1\n", id[i], z)
                    exit(error(498))
                }
            }
        }
    }
    // perfect information?
    perfect = 1
    if (st_local("infoset") != "") {
        dec = select(info, (nch :> 0) :& (pl :> 0) :& (info :< .))
        if (rows(dec) > 0) perfect = (rows(uniqrows(dec)) == rows(dec))
    }

    printf("\n{txt}{hline 78}\n")
    printf("{res}Sequential (extensive-form) game{txt}: %g players, %g nodes\n{txt}  (%g terminal, %g chance)\n",
           N, R, sum(nch :== 0), sum((nch :> 0) :& (pl :== 0)))
    printf("{txt}{hline 78}\n")
    printf("{txt}  Information: %s\n", (perfect ? "perfect (every decision node is its own information set)" :
                                                  "imperfect (some information sets contain several nodes)"))

    // ---------------------------------------------------- backward induction
    VAL = J(R, N, .)
    choice = J(R, 1, 0)
    ties = J(R, 1, 0)
    for (h = R; h >= 1; h--) {
        i = bfs[h]
        if (nch[i] == 0) {
            VAL[i, .] = PAY[i, .]
            continue
        }
        if (pl[i] == 0) {
            VAL[i, .] = J(1, N, 0)
            c = firstc[i]
            while (c > 0) {
                VAL[i, .] = VAL[i, .] + pr[c] * VAL[c, .]
                c = nextsib[c]
            }
            continue
        }
        p = pl[i]
        best = .
        c = firstc[i]
        while (c > 0) {
            if (best >= . | VAL[c, p] > best + tol * max((1, abs(best)))) {
                best = VAL[c, p]
                choice[i] = c
            }
            c = nextsib[c]
        }
        c = firstc[i]
        while (c > 0) {
            if (c != choice[i] & abs(VAL[c, p] - best) <= tol * max((1, abs(best)))) ties[i] = ties[i] + 1
            c = nextsib[c]
        }
        VAL[i, .] = VAL[choice[i], .]
    }

    if (perfect) {
        printf("\n{res}Backward induction (subgame-perfect equilibrium){txt}\n")
        cnt = 0
        for (h = 1; h <= R; h++) {
            i = bfs[h]
            if (nch[i] == 0 | pl[i] == 0) continue
            cnt++
            if (cnt > maxd) continue
            line = "  Node " + strofreal(id[i], "%21.0g") + " (" + pn[pl[i]] + "):"
            c = firstc[i]
            while (c > 0) {
                line = line + " " + act[c] + " -> " + _ogn_f(VAL[c, pl[i]], fmt) + (c == choice[i] ? "*" : "") + ";"
                c = nextsib[c]
            }
            printf("{txt}%s\n", line)
            if (ties[i] > 0) printf("{txt}    (tie: %g other action(s) give %s the same payoff; the first listed is used)\n", ties[i], pn[pl[i]])
        }
        if (cnt > maxd) printf("{txt}  ... %g decision nodes in total\n", cnt)
        printf("{txt}  (* marks the action chosen; values are the mover's payoff from each action)\n")
        ntie = sum(ties :> 0)
        if (ntie > 0) printf("{txt}  Note: ties at %g node(s) mean that other subgame-perfect equilibria exist.\n", ntie)

        // equilibrium path (all branches of chance nodes)
        printf("\n{res}Equilibrium path{txt}\n")
        stack = J(R, 1, 0)
        prb = J(R, 1, 0)
        top = 1
        stack[1] = root
        prb[1] = 1
        cnt = 0
        onpath = J(R, 1, 0)
        onpath[root] = 1
        while (top > 0) {
            i = stack[top]
            p = prb[top]
            top--
            if (nch[i] == 0) {
                cnt++
                if (cnt <= maxd) {
                    line = ""
                    j = i
                    while (prow[j] < .) {
                        line = act[j] + (line == "" ? "" : " > " + line)
                        j = prow[j]
                    }
                    printf("{txt}  %s  (probability %s): payoffs (", line, _ogn_f(p, fmt))
                    for (t = 1; t <= N; t++) printf("%s%s", (t > 1 ? ", " : ""), _ogn_f(PAY[i, t], fmt))
                    printf(")\n")
                }
                continue
            }
            if (pl[i] == 0) {
                c = firstc[i]
                while (c > 0) {
                    if (pr[c] > 0) {
                        top++
                        stack[top] = c
                        prb[top] = p * pr[c]
                        onpath[c] = 1
                    }
                    c = nextsib[c]
                }
            }
            else {
                top++
                stack[top] = choice[i]
                prb[top] = p
                onpath[choice[i]] = 1
            }
        }
        if (cnt > maxd) printf("{txt}  ... %g terminal nodes reached\n", cnt)
        printf("{txt}  Expected equilibrium payoffs:")
        for (t = 1; t <= N; t++) printf("  %s = {res}%s{txt}", pn[t], _ogn_f(VAL[root, t], fmt))
        printf("\n")
        st_numscalar(st_local("NPURE"), .)
    }
    else {
        onpath = J(R, 1, 0)
        printf("\n{txt}  With imperfect information, backward induction does not apply directly. The game is\n")
        printf("{txt}  converted to its induced normal form (a pure strategy = one action at every information\n")
        printf("{txt}  set of the player) and its Nash equilibria are computed.\n")
        _ogn_tree_nf(R, N, root, pl, info, act, firstc, nextsib, nch, pr, PAY, pn, id)
    }

    // ---------------------------------------------------- returns and graph data
    chosen = J(R, 1, .)
    for (i = 1; i <= R; i++) if (choice[i] > 0) chosen[i] = id[choice[i]]
    _ogn_post(st_local("TREE"), (id, par, pl, depth, chosen, VAL), J(0, 1, ""),
              ("node" \ "parent" \ "player" \ "depth" \ "choice" \ ("v_" :+ pn')))
    _ogn_post(st_local("VROOT"), VAL[root, .], J(0, 1, ""), pn')
    st_numscalar(st_local("PERFECT"), perfect)

    // layout for the graph: leaves in depth-first order
    xpos = J(R, 1, .)
    stack = J(R, 1, 0)
    top = 1
    stack[1] = root
    nleaf = 0
    while (top > 0) {
        i = stack[top]
        top--
        if (nch[i] == 0) {
            nleaf++
            xpos[i] = nleaf
            continue
        }
        // push children in reverse order so that the first child is visited first
        m = 0
        c = firstc[i]
        while (c > 0) {
            m++
            c = nextsib[c]
        }
        r = top + m
        c = firstc[i]
        while (c > 0) {
            stack[r] = c
            r--
            c = nextsib[c]
        }
        top = top + m
    }
    for (h = R; h >= 1; h--) {
        i = bfs[h]
        if (nch[i] > 0) {
            z = 0
            c = firstc[i]
            while (c > 0) {
                z = z + xpos[c]
                c = nextsib[c]
            }
            xpos[i] = z / nch[i]
        }
    }
    nodelab = J(R, 1, "")
    edgelab = J(R, 1, "")
    for (i = 1; i <= R; i++) {
        if (nch[i] == 0) {
            s = "("
            for (t = 1; t <= N; t++) s = s + (t > 1 ? "," : "") + strtrim(sprintf("%9.3g", PAY[i, t]))
            nodelab[i] = s + ")"
        }
        else nodelab[i] = (pl[i] == 0 ? "Chance" : pn[pl[i]])
        if (prow[i] < .) edgelab[i] = act[i] + (pl[prow[i]] == 0 ? " [" + strtrim(sprintf("%9.3g", pr[i])) + "]" : "")
    }
    _ogn_keeptree(xpos, -depth, prow, nch, onpath, nodelab, edgelab, pl)
}

void _ogn_keeptree(real colvector x, real colvector y, real colvector prow, real colvector nch,
                   real colvector onpath, string colvector nl, string colvector el, real colvector pl)
{
    external real matrix _ogn_TN
    external string matrix _ogn_TS
    real colvector px, py
    real scalar i
    px = J(rows(x), 1, .)
    py = J(rows(x), 1, .)
    for (i = 1; i <= rows(x); i++) {
        if (prow[i] < .) {
            px[i] = x[prow[i]]
            py[i] = y[prow[i]]
        }
    }
    _ogn_TN = (x, y, px, py, (nch :== 0), onpath, pl)
    _ogn_TS = (nl, el)
}

void _ogn_treedata()
{
    external real matrix _ogn_TN
    external string matrix _ogn_TS
    real rowvector idx
    st_addobs(rows(_ogn_TN))
    idx = st_addvar(J(1, 7, "double"), ("x", "y", "px", "py", "terminal", "onpath", "mover"))
    st_store(., idx, _ogn_TN)
    idx = st_addvar("str" + strofreal(max((1, max(strlen(_ogn_TS[., 1]))))), "nodelab")
    st_sstore(., idx, _ogn_TS[., 1])
    idx = st_addvar("str" + strofreal(max((1, max(strlen(_ogn_TS[., 2]))))), "edgelab")
    st_sstore(., idx, _ogn_TS[., 2])
}

// induced normal form of a game with imperfect information
void _ogn_tree_nf(real scalar R, real scalar N, real scalar root, real colvector pl,
                  real colvector info, string colvector act, real colvector firstc,
                  real colvector nextsib, real colvector nch, real colvector pr,
                  real matrix PAY, string rowvector pn, real colvector id)
{
    real colvector hs, hcount, hp, nodeh, stack, prb, actidx
    real matrix HL, U, S
    real rowvector k, prof, digits
    real scalar i, j, c, nh, h, a, t, M, r, top, p, maxprof, kmax, base
    string matrix LAB, HA
    string scalar lab
    // information sets: nodes without infoset() form their own set
    nodeh = J(R, 1, 0)
    hp = J(0, 1, .)
    hs = J(0, 1, .)
    nh = 0
    for (i = 1; i <= R; i++) {
        if (nch[i] == 0 | pl[i] == 0) continue
        h = 0
        if (info[i] < .) {
            for (j = 1; j <= nh; j++) if (hs[j] == info[i]) h = j
        }
        if (h == 0) {
            nh++
            hs = hs \ (info[i] < . ? info[i] : -id[i])
            hp = hp \ pl[i]
            h = nh
        }
        else if (hp[h] != pl[i]) {
            printf("{err}information set %g contains nodes of different players\n", hs[h])
            exit(error(498))
        }
        nodeh[i] = h
    }
    // action labels of each information set (from its first node), checked across nodes
    hcount = J(nh, 1, 0)
    HA = J(nh, max(nch), "")
    for (i = 1; i <= R; i++) {
        h = nodeh[i]
        if (h == 0) continue
        if (hcount[h] == 0) {
            c = firstc[i]
            while (c > 0) {
                hcount[h] = hcount[h] + 1
                HA[h, hcount[h]] = act[c]
                c = nextsib[c]
            }
        }
        else {
            if (nch[i] != hcount[h]) {
                printf("{err}nodes in information set %g have different numbers of actions\n", hs[h])
                exit(error(498))
            }
            c = firstc[i]
            while (c > 0) {
                a = 0
                for (t = 1; t <= hcount[h]; t++) if (HA[h, t] == act[c]) a = t
                if (a == 0) {
                    printf("{err}nodes in information set %g have different action labels\n", hs[h])
                    exit(error(498))
                }
                c = nextsib[c]
            }
        }
    }
    // strategies of each player
    k = J(1, N, 1)
    for (h = 1; h <= nh; h++) k[hp[h]] = k[hp[h]] * hcount[h]
    M = _ogn_prodv(k, 1, N)
    maxprof = strtoreal(st_local("maxprof"))
    if (M > maxprof) {
        printf("{err}the induced normal form has %g strategy profiles, more than maxprof(%g)\n", M, maxprof)
        exit(error(498))
    }
    printf("{txt}  Information sets: %g; pure strategies per player:", nh)
    for (i = 1; i <= N; i++) printf(" %s %g", pn[i], k[i])
    printf("; profiles %g\n", M)
    // labels: strategy s of player i -> action at each of i's information sets
    kmax = max(k)
    LAB = J(N, kmax, "")
    for (i = 1; i <= N; i++) {
        for (t = 1; t <= k[i]; t++) {
            lab = ""
            base = t - 1
            for (h = 1; h <= nh; h++) {
                if (hp[h] != i) continue
                a = mod(base, hcount[h]) + 1
                base = floor(base / hcount[h])
                lab = lab + (lab == "" ? "" : ".") + HA[h, a]
            }
            LAB[i, t] = (lab == "" ? "none" : substr(lab, 1, 60))
        }
    }
    // payoffs of every profile by traversing the tree
    S = _ogn_profS(k)
    U = J(M, N, 0)
    stack = J(R, 1, 0)
    prb = J(R, 1, 0)
    actidx = J(nh, 1, 0)
    for (r = 1; r <= M; r++) {
        prof = S[r, .]
        for (i = 1; i <= N; i++) {
            base = prof[i] - 1
            for (h = 1; h <= nh; h++) {
                if (hp[h] != i) continue
                actidx[h] = mod(base, hcount[h]) + 1
                base = floor(base / hcount[h])
            }
        }
        top = 1
        stack[1] = root
        prb[1] = 1
        while (top > 0) {
            i = stack[top]
            p = prb[top]
            top--
            if (nch[i] == 0) {
                U[r, .] = U[r, .] + p * PAY[i, .]
                continue
            }
            c = firstc[i]
            if (pl[i] == 0) {
                while (c > 0) {
                    if (pr[c] > 0) {
                        top++
                        stack[top] = c
                        prb[top] = p * pr[c]
                    }
                    c = nextsib[c]
                }
            }
            else {
                h = nodeh[i]
                while (c > 0) {
                    if (act[c] == HA[h, actidx[h]]) {
                        top++
                        stack[top] = c
                        prb[top] = p
                        break
                    }
                    c = nextsib[c]
                }
            }
        }
    }
    printf("\n{res}Induced normal form{txt}\n")
    _ogn_ncore(U, k, LAB, pn)
}

// ============================================================ orgamen coop
real colvector _ogn_bit(real colvector m, real scalar i)
{
    return(mod(floor(m :/ 2^(i - 1)), 2))
}

// x(S) for every coalition S (mask order 0..2^n-1)
real colvector _ogn_coalsum(real rowvector x)
{
    real colvector xs
    real scalar i
    xs = 0
    for (i = 1; i <= cols(x); i++) xs = xs \ (xs :+ x[i])
    return(xs)
}

// least core on the imputation set with some coalitions fixed;
// returns status, allocation x, epsilon and the duals of the rows
real scalar _ogn_leastcore(real colvector v, real scalar n, real colvector fixval,
                           real rowvector x, real scalar eps, real colvector du,
                           real colvector rowS)
{
    real matrix A, MEM
    real colvector b, sg, m, vi
    real rowvector c, lb, ub, z
    real scalar full, S, st, val, r, i
    string rowvector xn
    full = 2^n - 1
    vi = J(n, 1, .)
    for (i = 1; i <= n; i++) vi[i] = v[2^(i - 1) + 1]
    m = (1::(full - 1))
    MEM = J(full - 1, n, .)
    for (i = 1; i <= n; i++) MEM[., i] = _ogn_bit(m, i)
    A = (MEM, J(full - 1, 1, 1), J(full - 1, 1, -1))
    b = v[m :+ 1] - MEM * vi
    sg = J(full - 1, 1, 2)
    for (r = 1; r <= full - 1; r++) {
        if (fixval[r] < .) {
            A[r, n + 1] = 0
            A[r, n + 2] = 0
            b[r] = fixval[r] - MEM[r, .] * vi
            sg[r] = 3
        }
    }
    A = A \ (J(1, n, 1), 0, 0)
    b = b \ (v[full + 1] - sum(vi))
    sg = sg \ 3
    rowS = m \ full
    c = (J(1, n, 0), -1, 1)
    lb = J(1, n + 2, 0)
    ub = J(1, n + 2, .)
    xn = ("y" :+ strofreal(1..n)), "ep", "em"
    z = J(1, n + 2, .)
    val = .
    du = J(0, 1, .)
    st = _ogn_lp(c, A, b, sg, lb, ub, z, val, du, 0, xn, "%9.4f", 1e-9, 0)
    if (st != 0) return(st)
    x = z[1..n] + vi'
    eps = z[n + 1] - z[n + 2]
    return(0)
}

void _ogn_coop()
{
    real matrix D, MEM
    real colvector val, mask, v, m, sz, wsz, S, Sw, fixval, du, rowS, cnt, xs, sxs
    real rowvector phi, bz, nuc, lc, x
    real scalar n, R, i, j, full, cost, sgn, eps, st, ess, sup, conv, T, Tc, r, it, newfix, rk, maxlp
    real scalar maxd, lcok, nucok, inc, sh_in_core, tol, eps0
    string rowvector pv, pn
    string scalar fmt
    pv = tokens(st_local("varlist"))
    n = cols(pv)
    pn = (st_local("names") != "" ? tokens(st_local("names")) : pv)
    if (cols(pn) != n) {
        printf("{err}names() must contain one name per player\n")
        exit(error(198))
    }
    fmt = st_local("format")
    maxd = strtoreal(st_local("maxdisplay"))
    maxlp = strtoreal(st_local("maxlp"))
    cost = (st_local("cost") != "")
    sgn = (cost ? -1 : 1)
    tol = 1e-9
    if (n > 20) {
        printf("{err}cooperative games are limited to 20 players (2^20 coalitions); use orgamen voting for large weighted voting games\n")
        exit(error(498))
    }
    D = st_data(., pv, st_local("touse"))
    val = st_data(., st_local("value"), st_local("touse"))
    if (any((D :!= 0) :& (D :!= 1))) {
        printf("{err}player indicator variables must be 0 or 1\n")
        exit(error(498))
    }
    R = rows(D)
    mask = D * (2 :^ (0::(n - 1)))
    full = 2^n - 1
    v = J(full + 1, 1, .)
    cnt = J(full + 1, 1, 0)
    for (r = 1; r <= R; r++) {
        cnt[mask[r] + 1] = cnt[mask[r] + 1] + 1
        v[mask[r] + 1] = sgn * val[r]
    }
    if (any(cnt :> 1)) {
        printf("{err}%g coalition(s) appear more than once\n", sum(cnt :> 1))
        exit(error(498))
    }
    if (v[1] >= .) v[1] = 0
    if (v[1] != 0) {
        printf("{err}the empty coalition must have value 0\n")
        exit(error(498))
    }
    if (hasmissing(v)) {
        printf("{err}%g of the %g non-empty coalitions are missing from the data (or have missing values)\n",
               sum(v :>= .), full)
        exit(error(498))
    }
    printf("\n{txt}{hline 78}\n")
    printf("{res}Cooperative game with transferable utility{txt}: %g players, %g coalitions\n", n, full)
    if (cost) printf("{txt}  Cost game: values are costs to be shared\n")
    printf("{txt}{hline 78}\n")

    m = (0::full)
    sz = J(full + 1, 1, 0)
    for (i = 1; i <= n; i++) sz = sz + _ogn_bit(m, i)

    // ---------------------------------------------------- properties
    printf("\n{res}Properties of the game{txt}\n")
    ess = (v[full + 1] > sum(v[(2 :^ (0::(n - 1))) :+ 1]) + tol)
    printf("{txt}  v(N) = {res}%s{txt}; sum of individual values = {res}%s\n",
           _ogn_f(sgn * v[full + 1], fmt), _ogn_f(sgn * sum(v[(2 :^ (0::(n - 1))) :+ 1]), fmt))
    printf("{txt}  The game is %s\n",
           (ess ? (cost ? "essential (cooperation saves costs)." : "essential (cooperation creates a surplus).") : "inessential."))
    conv = 1
    for (i = 1; i <= n & conv; i++) {
        for (j = i + 1; j <= n; j++) {
            S = select(m, (_ogn_bit(m, i) :== 0) :& (_ogn_bit(m, j) :== 0))
            if (any(v[S :+ 2^(i - 1) :+ 2^(j - 1) :+ 1] - v[S :+ 2^(j - 1) :+ 1] :<
                    v[S :+ 2^(i - 1) :+ 1] - v[S :+ 1] :- 1e-9 * max((1, max(abs(v)))))) {
                conv = 0
                break
            }
        }
    }
    sup = .
    if (n <= 12) {
        sup = 1
        for (r = 1; r <= full & sup; r++) {
            Tc = full - r
            T = Tc
            while (T > 0) {
                if (v[r + T + 1] < v[r + 1] + v[T + 1] - 1e-9 * max((1, max(abs(v))))) {
                    sup = 0
                    break
                }
                T = _ogn_band(T - 1, Tc)
            }
        }
    }
    printf("{txt}  Superadditive: {res}%s{txt}   Convex (supermodular): {res}%s\n",
           (sup >= . ? "not checked (n > 12)" : (sup ? "yes" : "no")), (conv ? "yes" : "no"))
    if (conv) printf("{txt}  A convex game has a non-empty core that contains the Shapley value.\n")

    // ---------------------------------------------------- Shapley and Banzhaf
    phi = J(1, n, 0)
    bz = J(1, n, 0)
    wsz = exp(lnfactorial(sz) + lnfactorial(n :- sz :- 1) :- lnfactorial(n))
    for (i = 1; i <= n; i++) {
        S = select(m, _ogn_bit(m, i) :== 0)
        phi[i] = sum(wsz[S :+ 1] :* (v[S :+ 2^(i - 1) :+ 1] - v[S :+ 1]))
        bz[i] = sum(v[S :+ 2^(i - 1) :+ 1] - v[S :+ 1]) / 2^(n - 1)
    }
    bz = sgn :* bz

    // ---------------------------------------------------- least core, core, nucleolus
    lcok = 0
    nucok = 0
    lc = J(1, n, .)
    nuc = J(1, n, .)
    eps0 = .
    inc = (sum(v[(2 :^ (0::(n - 1))) :+ 1]) <= v[full + 1] + tol)
    if (n > maxlp) {
        printf("\n{txt}  (core, least core and nucleolus need 2^n LP rows; they are computed\n")
        printf("{txt}  for up to maxlp(%g) players)\n", maxlp)
    }
    else if (!inc) {
        printf("\n{txt}  The imputation set is empty (the players do better alone),\n")
        printf("{txt}  so the core and nucleolus do not exist.\n")
    }
    else {
        fixval = J(full - 1, 1, .)
        x = J(1, n, .)
        eps = .
        du = J(0, 1, .)
        rowS = J(0, 1, .)
        st = _ogn_leastcore(v, n, fixval, x, eps, du, rowS)
        if (st == 0) {
            lcok = 1
            lc = x
            eps0 = eps
            nuc = x
            // nucleolus by successive least-core problems
            for (it = 1; it <= 2 * n + 2; it++) {
                newfix = 0
                for (r = 1; r <= full - 1; r++) {
                    if (fixval[r] < .) continue
                    if (du[r] < . & abs(du[r]) > 1e-9) {
                        fixval[r] = v[r + 1] - eps
                        newfix++
                    }
                }
                if (newfix == 0) {
                    xs = _ogn_coalsum(x)
                    for (r = 1; r <= full - 1; r++) {
                        if (fixval[r] >= . & abs(xs[r + 1] - (v[r + 1] - eps)) <= 1e-9 * max((1, abs(v[r + 1])))) {
                            fixval[r] = v[r + 1] - eps
                            newfix++
                        }
                    }
                }
                MEM = J(0, n, .)
                for (r = 1; r <= full - 1; r++) {
                    if (fixval[r] < .) MEM = MEM \ (mod(floor(r :/ (2 :^ (0..(n - 1)))), 2))
                }
                MEM = MEM \ J(1, n, 1)
                rk = rank(MEM)
                if (rk >= n) break
                st = _ogn_leastcore(v, n, fixval, x, eps, du, rowS)
                if (st != 0) break
                nuc = x
            }
            nucok = (st == 0)
        }
    }

    // ---------------------------------------------------- report
    printf("\n{res}Solution concepts%s{txt}\n", (cost ? " (cost shares)" : ""))
    _ogn_showmat(((sgn :* phi)' , (100 :* phi' :/ (v[full + 1] != 0 ? v[full + 1] : .)), bz', (bz' :/ sum(bz)),
                  (sgn :* nuc)', (sgn :* lc)'),
                 pn', ("Shapley" \ "Shapley_%" \ "Banzhaf" \ "Banzhaf_norm" \ "Nucleolus" \ "LeastCore"),
                 fmt, "Player", maxd, 10)
    printf("{txt}  Banzhaf is the raw index (average marginal contribution over all coalitions);\n")
    printf("{txt}  Banzhaf_norm rescales it to sum to one.%s\n", (cost ? " Shapley, Banzhaf and nucleolus are cost shares." : ""))
    if (lcok) {
        if (eps0 <= 1e-9) {
            printf("{txt}  The core is {res}non-empty{txt} (least-core value epsilon = %s <= 0); the least-core\n", _ogn_f(eps0, fmt))
            printf("{txt}  allocation above lies in the core and no coalition can do better on its own.\n")
        }
        else {
            printf("{txt}  The core is {res}empty{txt}: some coalition can always improve on any allocation;\n")
            printf("{txt}  the least core relaxes every coalition's claim by epsilon = %s.\n", _ogn_f(eps0, fmt))
        }
        xs = _ogn_coalsum(phi)
        sh_in_core = all(xs[2..full] :>= v[2..full] :- 1e-9 * max((1, max(abs(v)))))
        printf("{txt}  The Shapley value %s in the core.\n", (sh_in_core ? "lies" : "does not lie"))
        if (nucok) printf("{txt}  The nucleolus maximises, lexicographically, the smallest coalition excesses.\n")
    }

    _ogn_post(st_local("SH"), sgn :* phi, J(0, 1, ""), pn')
    _ogn_post(st_local("BZ"), bz, J(0, 1, ""), pn')
    if (nucok) _ogn_post(st_local("NUC"), sgn :* nuc, J(0, 1, ""), pn')
    if (lcok) _ogn_post(st_local("LC"), sgn :* lc, J(0, 1, ""), pn')
    st_numscalar(st_local("EPS"), eps0)
    st_numscalar(st_local("CONV"), conv)
    st_numscalar(st_local("SUP"), sup)
    st_numscalar(st_local("VN"), sgn * v[full + 1])
    _ogn_keepvec(pn', ((sgn :* phi)', bz', (bz' :/ sum(bz)), (sgn :* nuc)', (sgn :* lc)'),
                 ("shapley", "banzhaf", "banzhaf_norm", "nucleolus", "leastcore"))
}

string colvector _ogn_names(string colvector s)
{
    string colvector r
    real scalar i
    r = s
    for (i = 1; i <= rows(s); i++) r[i] = substr(strtoname(s[i]), 1, 32)
    return(r)
}

real scalar _ogn_band(real scalar a, real scalar b)
{
    // bitwise AND of two non-negative integers
    real scalar r, p
    r = 0
    p = 1
    while (a > 0 & b > 0) {
        if (mod(a, 2) == 1 & mod(b, 2) == 1) r = r + p
        a = floor(a / 2)
        b = floor(b / 2)
        p = p * 2
    }
    return(r)
}

void _ogn_keepvec(string colvector lab, real matrix X, string rowvector nm)
{
    external string colvector _ogn_VL
    external real matrix _ogn_VX
    external string rowvector _ogn_VN
    _ogn_VL = lab
    _ogn_VX = X
    _ogn_VN = nm
}

void _ogn_save_vec()
{
    external string colvector _ogn_VL
    external real matrix _ogn_VX
    external string rowvector _ogn_VN
    real rowvector idx
    real scalar r
    r = rows(_ogn_VL)
    if (r > 0) st_addobs(r)
    idx = st_addvar("str" + strofreal(max((1, (r > 0 ? max(strlen(_ogn_VL)) : 1)))), "id")
    if (r > 0) st_sstore(., idx, _ogn_VL)
    idx = st_addvar(J(1, cols(_ogn_VN), "double"), _ogn_VN)
    if (r > 0) st_store(., idx, _ogn_VX)
}

// ============================================================ orgamen voting
// normalised size-by-weight table C~[s+1, w+1] = #{S: |S|=s, w(S)=w} / binom(n, s)
real matrix _ogn_vbuild(real colvector w, real scalar W)
{
    real matrix C, Cs
    real colvector sv
    real scalar n, m, wj
    n = rows(w)
    C = J(n + 1, W + 1, 0)
    C[1, 1] = 1
    sv = (0::n)
    for (m = 1; m <= n; m++) {
        wj = w[m]
        Cs = J(n + 1, W + 1, 0)
        if (wj <= W) Cs[2..(n + 1), (wj + 1)..(W + 1)] = C[1..n, 1..(W + 1 - wj)]
        C = ((m :- sv) :* C + sv :* Cs) :/ m
        C = C :* (sv :<= m)
    }
    return(C)
}

// remove one player of weight wi from the normalised table (stable two-way recursion)
real matrix _ogn_vremove(real matrix C, real scalar n, real scalar wi, real scalar W)
{
    real matrix D
    real rowvector b, rhs
    real scalar s, h
    D = J(n, W + 1, 0)
    h = floor(n / 2)
    for (s = 0; s <= h & s <= n - 1; s++) {
        b = J(1, W + 1, 0)
        if (s >= 1 & wi <= W) b[(wi + 1)..(W + 1)] = s :* D[s, 1..(W + 1 - wi)]
        D[s + 1, .] = (n :* C[s + 1, .] - b) :/ (n - s)
    }
    for (s = n; s >= h + 2; s--) {
        if (s < n) rhs = (n :* C[s + 1, .] - (n - s) :* D[s + 1, .]) :/ s
        else       rhs = n :* C[s + 1, .] :/ s
        D[s, .] = J(1, W + 1, 0)
        if (wi <= W) D[s, 1..(W + 1 - wi)] = rhs[(wi + 1)..(W + 1)]
    }
    return(D)
}

void _ogn_voting()
{
    real colvector w0, w, ss, bz, uw, sw, lb, ordv
    real matrix C, D, VT
    real scalar n, q, W, i, j, sc, lo, hi, maxd, nveto, ndummy, changed, s
    string colvector id
    string scalar fmt
    fmt = st_local("format")
    maxd = strtoreal(st_local("maxdisplay"))
    w0 = st_data(., st_local("varlist"), st_local("touse"))
    n = rows(w0)
    if (n < 2) {
        printf("{err}a voting game needs at least two players\n")
        exit(error(2001))
    }
    if (any(w0 :< 0)) {
        printf("{err}weights must be non-negative\n")
        exit(error(498))
    }
    if (st_local("id") != "") {
        if (st_isstrvar(st_local("id"))) id = st_sdata(., st_local("id"), st_local("touse"))
        else id = strofreal(st_data(., st_local("id"), st_local("touse")), "%21.0g")
    }
    else id = "V" :+ strofreal(1::n)
    sc = strtoreal(st_local("scale"))
    w = round(w0 :* sc)
    changed = any(abs(w - w0 :* sc) :> 1e-9)
    W = sum(w)
    q = strtoreal(st_local("quota"))
    if (st_local("relative") != "") q = q * W
    else q = q * sc
    if (abs(q - ceil(q)) > 1e-9) q = ceil(q - 1e-9)
    q = round(q)
    if (q <= 0 | q > W) {
        printf("{err}the quota must be positive and not exceed the total weight (%g after scaling)\n", W)
        exit(error(498))
    }
    if ((n + 1) * (W + 1) > 5e7) {
        printf("{err}the computation needs a %g x %g table; rescale the weights with scale() (for example scale(0.01))\n", n + 1, W + 1)
        exit(error(498))
    }
    printf("\n{txt}{hline 78}\n")
    printf("{res}Weighted voting game{txt}: %g voters, total weight %g\n{txt}  Quota %g (%s%% of the weight)\n",
           n, W, q, _ogn_f(100 * q / W, "%9.2f"))
    printf("{txt}{hline 78}\n")
    if (changed) printf("{txt}  (weights were multiplied by scale(%g) and rounded to integers)\n", sc)

    C = _ogn_vbuild(w, W)
    ss = J(n, 1, .)
    bz = J(n, 1, .)
    lb = (lnfactorial(n - 1) :- lnfactorial(0::(n - 1)) :- lnfactorial((n - 1) :- (0::(n - 1)))) :- (n - 1) * ln(2)
    uw = uniqrows(w)
    for (j = 1; j <= rows(uw); j++) {
        D = _ogn_vremove(C, n, uw[j], W)
        lo = max((q - uw[j], 0))
        hi = q - 1
        if (hi >= lo) sw = rowsum(D[., (lo + 1)..(hi + 1)])
        else sw = J(n, 1, 0)
        for (i = 1; i <= n; i++) {
            if (w[i] == uw[j]) {
                ss[i] = sum(sw) / n
                bz[i] = sum(exp(lb) :* sw)
            }
        }
    }
    ss = ss :* (abs(ss) :> 1e-15)
    bz = bz :* (abs(bz) :> 1e-15)
    nveto = sum((W :- w) :< q)
    ndummy = sum(bz :<= 1e-12)
    printf("\n{res}Voting power{txt}\n")
    VT = (w0, w0 :/ sum(w0), ss, bz, bz :/ sum(bz), ss :/ (w0 :/ sum(w0)))
    if (n <= maxd) {
        _ogn_showmat(VT, id, ("Weight" \ "Weight_share" \ "Shapley_Shub" \ "Banzhaf" \ "Banzhaf_norm" \ "Power_ratio"),
                     fmt, "Voter", maxd, 10)
    }
    else {
        ordv = order(-ss, 1)
        ordv = ordv[1..maxd]
        printf("{txt}  (%g voters: the %g with most Shapley-Shubik power are shown;\n", n, maxd)
        printf("{txt}  all voters are in r() and saving())\n")
        _ogn_showmat(VT[ordv, .], id[ordv], ("Weight" \ "Weight_share" \ "Shapley_Shub" \ "Banzhaf" \ "Banzhaf_norm" \ "Power_ratio"),
                     fmt, "Voter", maxd, 10)
    }
    printf("{txt}  Shapley_Shub: probability of being pivotal in a random ordering (sums to one).\n")
    printf("{txt}  Banzhaf: probability of being decisive in a random coalition; Banzhaf_norm sums to one.\n")
    printf("{txt}  Power_ratio: Shapley-Shubik power / weight share (above 1 = more power than weight).\n")
    printf("{txt}  Veto players: {res}%g{txt}   Dummy players (no power): {res}%g{txt}   Sum of Shapley-Shubik: %s\n",
           nveto, ndummy, _ogn_f(sum(ss), "%9.6f"))
    _ogn_post(st_local("SS"), ss', J(0, 1, ""), _ogn_names(id))
    _ogn_post(st_local("BZ"), bz', J(0, 1, ""), _ogn_names(id))
    st_numscalar(st_local("QUOTA"), q)
    st_numscalar(st_local("WTOT"), W)
    st_numscalar(st_local("NVETO"), nveto)
    _ogn_keepvec(id, (w0, ss, bz, bz :/ sum(bz)), ("weight", "shapley_shubik", "banzhaf", "banzhaf_norm"))
}

// ============================================================ orgamen oligopoly
// Cournot with heterogeneous constant marginal costs and linear demand P = a - bQ;
// firms that would produce nothing are dropped iteratively
real colvector _ogn_cournot(real scalar a, real scalar b, real colvector c, real colvector act0)
{
    real colvector act, q
    real scalar m, P, it
    act = act0
    for (it = 1; it <= rows(c) + 1; it++) {
        m = sum(act)
        if (m == 0) return(J(rows(c), 1, 0))
        P = (a + sum(select(c, act))) / (m + 1)
        q = act :* (P :- c) :/ b
        if (all(q :> -1e-12)) break
        act = act :* (q :> 1e-12)
    }
    return(q :* (q :> 0))
}

void _ogn_olig()
{
    real colvector c, fc, lead, a0, b0, grp, info_r, q, prf, act, cf, qf
    real matrix INFO, RES, QOUT
    real scalar G, g, lo, hi, n, a, b, i, L, P, Q, m, qL, it, cmin, nmin, Pm, Qc, Pc, maxd, show, sym, dstar
    real scalar qd, pim, pic, pid, CS, W, Wc, hhi, sumc, j
    string colvector id, models
    string scalar fmt, model, lab
    real rowvector mrow
    fmt = st_local("format")
    maxd = strtoreal(st_local("maxdisplay"))
    models = tokens(st_local("models"))'
    c = st_data(., st_local("varlist"), st_local("touse"))
    a0 = st_data(., st_local("avar"), st_local("touse"))
    b0 = st_data(., st_local("bvar"), st_local("touse"))
    grp = st_data(., st_local("grp"), st_local("touse"))
    if (st_local("fixed") != "") fc = st_data(., st_local("fixed"), st_local("touse"))
    else fc = J(rows(c), 1, 0)
    if (st_local("leader") != "") lead = st_data(., st_local("leader"), st_local("touse"))
    else lead = J(rows(c), 1, .)
    if (st_local("id") != "") {
        if (st_isstrvar(st_local("id"))) id = st_sdata(., st_local("id"), st_local("touse"))
        else id = strofreal(st_data(., st_local("id"), st_local("touse")), "%21.0g")
    }
    else id = "F" :+ strofreal(1::rows(c))
    if (hasmissing(c) | hasmissing(a0) | hasmissing(b0)) {
        printf("{err}costs and demand parameters may not be missing\n")
        exit(error(504))
    }
    INFO = panelsetup(grp, 1)
    G = rows(INFO)
    show = (G <= maxd)
    // results: per firm q and profit for each model (cournot stackelberg bertrand cartel)
    QOUT = J(rows(c), 8, .)
    // per market: for each model Q, P, HHI, total profit, CS, welfare, DWL  (+ collusion delta)
    RES = J(G, 4 * 7 + 1, .)
    printf("\n{txt}{hline 78}\n")
    printf("{res}Oligopoly with linear inverse demand P = a - bQ and constant marginal costs{txt}\n")
    printf("{txt}  Markets: %g   Firms: %g   Models:", G, rows(c))
    for (j = 1; j <= rows(models); j++) printf(" %s", models[j])
    printf("\n{txt}{hline 78}\n")
    for (g = 1; g <= G; g++) {
        lo = INFO[g, 1]
        hi = INFO[g, 2]
        n = hi - lo + 1
        a = a0[lo]
        b = b0[lo]
        if (any(a0[lo..hi] :!= a) | any(b0[lo..hi] :!= b)) {
            printf("{err}demand parameters must be constant within a market (market %g)\n", g)
            exit(error(498))
        }
        if (b <= 0) {
            printf("{err}the demand slope b must be positive (market %g)\n", g)
            exit(error(498))
        }
        cf = c[lo..hi]
        cmin = min(cf)
        Qc = max(((a - cmin) / b, 0))
        Pc = a - b * Qc
        Wc = 0.5 * (a - Pc) * Qc
        if (show) {
            printf("\n{res}Market %g{txt}: a = %s, b = %s, %g firms\n", g, _ogn_f(a, fmt), _ogn_f(b, fmt), n)
            printf("{txt}  Competitive benchmark: P = min cost = %s, Q = %s\n", _ogn_f(Pc, fmt), _ogn_f(Qc, fmt))
        }
        for (j = 1; j <= rows(models); j++) {
            model = models[j]
            if (model == "cournot") {
                q = _ogn_cournot(a, b, cf, J(n, 1, 1))
                m = 1
            }
            else if (model == "stackelberg") {
                // leader: flagged firm, else the lowest-cost firm
                L = 0
                for (i = 1; i <= n; i++) if (lead[lo + i - 1] == 1 & L == 0) L = i
                if (L == 0) L = _ogn_first(_ogn_sel(cf :== cmin))
                act = J(n, 1, 1)
                act[L] = 0
                qL = 0
                for (it = 1; it <= n + 2; it++) {
                    m = sum(act)
                    sumc = (m > 0 ? sum(select(cf, act)) : 0)
                    qL = max(((a + sumc - (m + 1) * cf[L]) / (2 * b), 0))
                    qf = _ogn_cournot(a - b * qL, b, cf, act)
                    if (all((qf :> 1e-12) :== act)) break
                    act = (qf :> 1e-12)
                }
                q = qf
                q[L] = qL
                m = 2
            }
            else if (model == "bertrand") {
                q = J(n, 1, 0)
                i = _ogn_first(_ogn_sel(cf :== cmin))
                nmin = sum(cf :== cmin)
                if (nmin > 1) {
                    P = cmin
                    Q = max(((a - P) / b, 0))
                    q = (cf :== cmin) :* (Q / nmin)
                }
                else {
                    P = min((min(select(cf, cf :> cmin)), (a + cmin) / 2))
                    Q = max(((a - P) / b, 0))
                    q[i] = Q
                }
                m = 3
            }
            else {
                // cartel / joint monopoly: output from the lowest-cost firm(s)
                nmin = sum(cf :== cmin)
                Q = max(((a - cmin) / (2 * b), 0))
                q = (cf :== cmin) :* (Q / nmin)
                m = 4
            }
            Q = sum(q)
            P = (model == "bertrand" ? P : a - b * Q)
            if (model == "bertrand" & Q == 0) P = a
            prf = (P :- cf) :* q - fc[lo..hi]
            hhi = (Q > 0 ? sum((100 :* q :/ Q) :^ 2) : .)
            CS = 0.5 * (a - P) * Q
            W = CS + sum(prf)
            RES[g, ((m - 1) * 7 + 1)..((m - 1) * 7 + 7)] = (Q, P, hhi, sum(prf), CS, W, Wc - W)
            QOUT[lo..hi, 2 * m - 1] = q
            QOUT[lo..hi, 2 * m] = prf
            if (show) {
                printf("\n{txt}  {bf:%s}: Q = {res}%s{txt}, P = {res}%s{txt}, HHI = {res}%s\n{txt}    total profit = {res}%s{txt}, CS = {res}%s{txt}, DWL = {res}%s\n",
                       strproper(model), _ogn_f(Q, fmt), _ogn_f(P, fmt), _ogn_f(hhi, "%9.1f"),
                       _ogn_f(sum(prf), fmt), _ogn_f(CS, fmt), _ogn_f(Wc - W, fmt))
                if (n <= maxd) {
                    _ogn_showmat((cf, q, (Q > 0 ? q :/ Q : J(n, 1, .)), prf, (P > 0 ? ((P :- cf) :/ P) :/ (q :> 0) : J(n, 1, .))),
                                 id[lo..hi], ("Cost" \ "Output" \ "Share" \ "Profit" \ "Lerner"),
                                 fmt, "Firm", maxd, 10)
                }
            }
        }
        // collusion stability with symmetric firms (Cournot reversion)
        sym = all(cf :== cf[1])
        if (sym & n >= 2 & a > cf[1]) {
            pim = (a - cf[1])^2 / (4 * b) / n
            pic = (a - cf[1])^2 / (b * (n + 1)^2)
            qd = (a - cf[1] - b * (n - 1) * (a - cf[1]) / (2 * b) / n) / (2 * b)
            pid = (qd > 0 ? (a - b * (qd + (n - 1) * (a - cf[1]) / (2 * b) / n) - cf[1]) * qd : 0)
            dstar = (pid - pim) / (pid - pic)
            RES[g, 29] = dstar
            if (show) {
                printf("\n{txt}  Collusion (symmetric firms, equal cartel quotas, grim trigger with Cournot reversion):\n")
                printf("{txt}  cartel profit per firm %s, deviation profit %s, Cournot profit %s;\n",
                       _ogn_f(pim, fmt), _ogn_f(pid, fmt), _ogn_f(pic, fmt))
                printf("{txt}  the cartel is sustainable if the discount factor is at least {res}%s{txt} = (n+1)^2/(n^2+6n+1)\n",
                       _ogn_f(dstar, fmt))
            }
        }
    }
    if (!show) {
        printf("\n{txt}  (%g markets: per-market tables not displayed; averages across markets below)\n", G)
        for (j = 1; j <= rows(models); j++) {
            model = models[j]
            m = (model == "cournot" ? 1 : (model == "stackelberg" ? 2 : (model == "bertrand" ? 3 : 4)))
            mrow = colsum(RES[., ((m - 1) * 7 + 1)..((m - 1) * 7 + 7)]) :/ G
            printf("{txt}  %-12s mean Q %s  mean P %s  mean HHI %s\n{txt}  %12s mean profit %s  mean DWL %s\n",
                   strproper(model), _ogn_f(mrow[1], fmt), _ogn_f(mrow[2], fmt), _ogn_f(mrow[3], "%9.1f"),
                   "", _ogn_f(mrow[4], fmt), _ogn_f(mrow[7], fmt))
        }
    }
    _ogn_post(st_local("RES"), RES, ("m" :+ strofreal(1::G)),
              ("Q_c" \ "P_c" \ "HHI_c" \ "Pi_c" \ "CS_c" \ "W_c" \ "DWL_c" \
               "Q_s" \ "P_s" \ "HHI_s" \ "Pi_s" \ "CS_s" \ "W_s" \ "DWL_s" \
               "Q_b" \ "P_b" \ "HHI_b" \ "Pi_b" \ "CS_b" \ "W_b" \ "DWL_b" \
               "Q_m" \ "P_m" \ "HHI_m" \ "Pi_m" \ "CS_m" \ "W_m" \ "DWL_m" \ "delta_collusion"))
    st_numscalar(st_local("NMKT"), G)
    // write firm-level results back to the data when generate() was given
    if (st_local("generate") != "") {
        st_store(., tokens(st_local("genvars")), st_local("touse"), QOUT)
    }
    _ogn_keepvec(id, (grp, c, QOUT), ("market", "cost", "q_cournot", "pi_cournot", "q_stackelberg",
                 "pi_stackelberg", "q_bertrand", "pi_bertrand", "q_cartel", "pi_cartel"))
}

// ============================================================ orgamen bargain
void _ogn_bargain()
{
    real matrix U, A, SOL
    real colvector b, sg, du, w, sv, g, w2, u, u2
    real rowvector d, al, ideal, z, c, lb, ub
    real scalar R, n, i, j, st, val, t, eta, it, gap, obj, obj2, maxd, best, r, cnt
    string colvector id, sn
    string rowvector pn, xn
    string scalar fmt
    pn = tokens(st_local("varlist"))
    U = st_data(., pn, st_local("touse"))
    R = rows(U)
    n = cols(U)
    if (st_local("names") != "") pn = tokens(st_local("names"))
    fmt = st_local("format")
    maxd = strtoreal(st_local("maxdisplay"))
    if (hasmissing(U)) {
        printf("{err}payoffs may not be missing\n")
        exit(error(504))
    }
    if (st_local("id") != "") {
        if (st_isstrvar(st_local("id"))) id = st_sdata(., st_local("id"), st_local("touse"))
        else id = strofreal(st_data(., st_local("id"), st_local("touse")), "%21.0g")
    }
    else id = "O" :+ strofreal(1::R)
    d = (st_local("disagree") != "" ? strtoreal(tokens(st_local("disagree"))) : J(1, n, 0))
    al = (st_local("power") != "" ? strtoreal(tokens(st_local("power"))) : J(1, n, 1))
    if (cols(d) != n | cols(al) != n) {
        printf("{err}disagree() and power() need one value per player\n")
        exit(error(198))
    }
    al = al :/ sum(al)
    xn = ("w" :+ strofreal(1..R)), "t"
    printf("\n{txt}{hline 78}\n")
    printf("{res}%g-player bargaining problem{txt}: %g feasible outcomes\n", n, R)
    printf("{txt}  Agreements may be any lottery over the outcomes\n")
    printf("{txt}  Disagreement point:")
    for (i = 1; i <= n; i++) printf(" %s = %s", pn[i], _ogn_f(d[i], fmt))
    printf("\n{txt}{hline 78}\n")

    SOL = J(4, n, .)
    sn = ("Nash" \ "Kalai_Smorod" \ "Egalitarian" \ "Utilitarian")
    // ideal point: best payoff of each player among individually rational agreements
    ideal = J(1, n, .)
    for (i = 1; i <= n; i++) {
        A = (U', J(n, 1, 0)) \ (J(1, R, 1), 0)
        b = d' \ 1
        sg = J(n, 1, 2) \ 3
        c = (U[., i]', 0)
        lb = J(1, R + 1, 0)
        ub = J(1, R + 1, .)
        ub[R + 1] = 0
        z = J(1, R + 1, .)
        val = .
        du = J(0, 1, .)
        st = _ogn_lp(c, A, b, sg, lb, ub, z, val, du, 0, xn, fmt, 1e-9, 0)
        if (st == 1) {
            printf("{err}no feasible agreement gives every player at least the disagreement payoff\n")
            exit(error(498))
        }
        ideal[i] = val
    }
    // egalitarian: max t s.t. u_i - d_i >= t
    A = (U', J(n, 1, -1)) \ (J(1, R, 1), 0)
    b = d' \ 1
    sg = J(n, 1, 2) \ 3
    c = (J(1, R, 0), 1)
    st = _ogn_lp(c, A, b, sg, J(1, R + 1, 0), J(1, R + 1, .), z, val, du, 0, xn, fmt, 1e-9, 0)
    SOL[3, .] = (U' * z[1..R]')'
    w = z[1..R]'
    t = z[R + 1]
    // Kalai-Smorodinsky: max t s.t. u_i - d_i >= t (ideal_i - d_i)
    A = (U', -(ideal - d)') \ (J(1, R, 1), 0)
    st = _ogn_lp(c, A, b, sg, J(1, R + 1, 0), J(1, R + 1, .), z, val, du, 0, xn, fmt, 1e-9, 0)
    SOL[2, .] = (U' * z[1..R]')'
    // utilitarian: max sum u subject to individual rationality
    A = (U', J(n, 1, 0)) \ (J(1, R, 1), 0)
    c = (rowsum(U)', 0)
    ub = J(1, R + 1, .)
    ub[R + 1] = 0
    st = _ogn_lp(c, A, b, sg, J(1, R + 1, 0), ub, z, val, du, 0, xn, fmt, 1e-9, 0)
    SOL[4, .] = (U' * z[1..R]')'
    // (weighted) Nash: maximise sum al_i log(u_i - d_i) by exponentiated gradient from the egalitarian point
    gap = .
    if (t > 1e-12) {
        eta = 1
        u = U' * w
        obj = al * ln(u - d')
        for (it = 1; it <= 50000; it++) {
            g = al' :/ (u - d')
            sv = U * g
            gap = max(sv) - g' * u
            if (gap < 1e-11) break
            w2 = w :* exp(eta :* (sv :- max(sv)))
            w2 = w2 :/ sum(w2)
            u2 = U' * w2
            if (all(u2 :> d')) {
                obj2 = al * ln(u2 - d')
                if (obj2 >= obj) {
                    w = w2
                    u = u2
                    obj = obj2
                    eta = eta * 1.2
                    continue
                }
            }
            eta = eta * 0.5
            if (eta < 1e-300) break
        }
        SOL[1, .] = (U' * w)'
    }
    else {
        printf("{txt}  No agreement makes every player strictly better off than disagreement;\n")
        printf("{txt}  the Nash solution is the disagreement point.\n")
        SOL[1, .] = d
    }
    printf("\n{res}Bargaining solutions (expected payoffs){txt}\n")
    _ogn_showmat(SOL \ ideal \ d, (sn \ "Ideal_point" \ "Disagreement"), pn', fmt, "Solution", maxd, 12)
    printf("{txt}  Nash: maximises the (weighted) product of gains over the disagreement point.\n")
    printf("{txt}  Kalai-Smorodinsky: largest agreement proportional to each player's ideal gain.\n")
    printf("{txt}  Egalitarian: largest equal gain for everyone; Utilitarian: largest total payoff.\n")
    if (gap < .) printf("{txt}  Optimality gap of the Nash solution: %s\n", _ogn_f(gap, "%9.2e"))
    // lottery behind the Nash solution
    if (t > 1e-12) {
        printf("{txt}  Outcomes used by the Nash solution:")
        cnt = 0
        for (r = 1; r <= R; r++) {
            if (w[r] > 1e-6) {
                cnt++
                if (cnt <= maxd) printf(" %s (%s)", id[r], _ogn_f(w[r], "%9.4f"))
            }
        }
        printf("\n")
    }
    // best single outcome by the Nash product
    best = .
    j = 0
    for (r = 1; r <= R; r++) {
        if (all(U[r, .] :> d)) {
            val = al * ln(U[r, .] - d)'
            if (best >= . | val > best) {
                best = val
                j = r
            }
        }
    }
    if (j > 0) printf("{txt}  Best single outcome by the Nash product (no lotteries): {res}%s\n", id[j])
    _ogn_post(st_local("SOL"), SOL, sn, _ogn_names(pn'))
    _ogn_post(st_local("IDEAL"), ideal, J(0, 1, ""), _ogn_names(pn'))
    _ogn_keepvec(sn, SOL, _ogn_names(pn')')
}

// ============================================================ orgamen evolve
void _ogn_evolve()
{
    real matrix A, E, M, TR
    real colvector x, s, sol, Ax, rhs, xk, k1, k2, k3, k4, x0
    real rowvector Sidx
    real scalar k, i, j, m, v, cnt, nsupp, msk, steps, dt, ess, tol, maxd, t, r, kk, jn, dend, dd, dmid
    string colvector lab, cls
    string matrix STR
    string scalar fmt, start
    fmt = st_local("format")
    maxd = strtoreal(st_local("maxdisplay"))
    tol = 1e-9
    if (st_local("matrix") != "") {
        A = st_matrix(st_local("matrix"))
        STR = st_matrixrowstripe(st_local("matrix"))
        lab = STR[., 2]
    }
    else {
        A = st_data(., tokens(st_local("varlist")), st_local("touse"))
        lab = tokens(st_local("varlist"))'
    }
    k = rows(A)
    if (cols(A) != k) {
        printf("{err}the payoff matrix of a symmetric population game must be square (%g x %g given)\n", rows(A), cols(A))
        exit(error(503))
    }
    if (hasmissing(A)) {
        printf("{err}payoffs may not be missing\n")
        exit(error(504))
    }
    if (st_local("labels") != "") lab = tokens(st_local("labels"))'
    if (rows(lab) != k) lab = "S" :+ strofreal(1::k)
    if (k > 20) {
        printf("{err}evolve handles up to 20 strategies\n")
        exit(error(498))
    }
    printf("\n{txt}{hline 78}\n")
    printf("{res}Symmetric population game{txt}: %g strategies\n", k)
    printf("{txt}  Payoff matrix: payoff of the row strategy against the column strategy\n")
    printf("{txt}{hline 78}\n")
    _ogn_showmat(A, lab, lab, fmt, "Strategy", maxd, maxd)

    // symmetric Nash equilibria by support enumeration
    E = J(0, k + 1, .)
    for (msk = 1; msk <= 2^k - 1; msk++) {
        Sidx = _ogn_sel(mod(floor(msk :/ (2 :^ (0..(k - 1)))), 2)')'
        m = cols(Sidx)
        M = (A[Sidx', Sidx'], J(m, 1, -1)) \ (J(1, m, 1), 0)
        rhs = J(m, 1, 0) \ 1
        sol = lusolve(M, rhs)
        if (hasmissing(sol)) continue
        if (norm(M * sol - rhs) > 1e-9) continue
        if (any(sol[1..m] :< -tol)) continue
        x = J(k, 1, 0)
        x[Sidx'] = sol[1..m] :* (sol[1..m] :> 0)
        x = x :/ sum(x)
        v = x' * A * x
        if (any(A * x :> v + 1e-9 * max((1, abs(v))))) continue
        if (rows(E) > 0) {
            if (min(rowmax(abs(E[., 1..k] :- x'))) < 1e-7) continue
        }
        E = E \ (x', v)
    }
    // ESS classification
    cls = J(rows(E), 1, "")
    for (r = 1; r <= rows(E); r++) cls[r] = _ogn_ess(A, E[r, 1..k]')
    printf("\n{res}Symmetric Nash equilibria and evolutionary stability{txt}\n")
    for (r = 1; r <= min((rows(E), maxd)); r++) {
        printf("{txt}  Equilibrium %g:", r)
        for (i = 1; i <= k; i++) if (E[r, i] > 1e-9) printf("  %s = {res}%s{txt}", lab[i], _ogn_f(E[r, i], fmt))
        printf("   payoff %s   ->  {res}%s{txt}\n", _ogn_f(E[r, k + 1], fmt), cls[r])
    }
    printf("{txt}  ESS: evolutionarily stable strategy (a population playing it cannot be\n")
    printf("{txt}  invaded by a small group of mutants).\n")

    // replicator dynamics (Runge-Kutta 4)
    steps = strtoreal(st_local("steps"))
    dt = strtoreal(st_local("dt"))
    if (st_local("start") != "") {
        x0 = strtoreal(tokens(st_local("start")))'
        if (rows(x0) != k | any(x0 :< 0) | sum(x0) <= 0) {
            printf("{err}start() needs %g non-negative shares\n", k)
            exit(error(198))
        }
        x0 = x0 :/ sum(x0)
    }
    else {
        x0 = (1 :+ 0.1 :* sin(1::k))
        x0 = x0 :/ sum(x0)
    }
    TR = J(steps + 1, k + 1, .)
    xk = x0
    TR[1, .] = (0, xk')
    for (t = 1; t <= steps; t++) {
        k1 = _ogn_repl(A, xk)
        k2 = _ogn_repl(A, xk + 0.5 * dt * k1)
        k3 = _ogn_repl(A, xk + 0.5 * dt * k2)
        k4 = _ogn_repl(A, xk + dt * k3)
        xk = xk + dt / 6 * (k1 + 2 * k2 + 2 * k3 + k4)
        xk = xk :* (xk :> 0)
        xk = xk :/ sum(xk)
        TR[t + 1, .] = (t * dt, xk')
    }
    printf("\n{res}Replicator dynamics{txt} (start:")
    for (i = 1; i <= k; i++) printf(" %s", _ogn_f(x0[i], "%6.3f"))
    printf("; %g steps of length %g)\n", steps, dt)
    printf("{txt}  Population shares at time %g:", steps * dt)
    for (i = 1; i <= k; i++) printf("  %s = {res}%s{txt}", lab[i], _ogn_f(xk[i], fmt))
    printf("\n")
    if (rows(E) > 0) {
        j = 0
        for (r = 1; r <= rows(E); r++) if (max(abs(E[r, 1..k]' - xk)) < 1e-3) j = r
        if (j > 0) printf("{txt}  The population has converged to equilibrium %g.\n", j)
        else {
            jn = 0
            dend = .
            for (r = 1; r <= rows(E); r++) {
                dd = max(abs(E[r, 1..k]' - xk))
                if (dd < dend) {
                    dend = dd
                    jn = r
                }
            }
            dmid = max(abs(E[jn, 1..k] - TR[floor(steps / 2) + 1, 2..(k + 1)]))
            if (dend < 0.5 * dmid) {
                printf("{txt}  The population is approaching equilibrium %g\n{txt}  (largest gap %s, down from %s at time %g);\n",
                       jn, _ogn_f(dend, "%9.4f"), _ogn_f(dmid, "%9.4f"), floor(steps / 2) * dt)
                printf("{txt}  increase steps() to follow it further.\n")
            }
            else {
                printf("{txt}  The population has not settled at an equilibrium within this horizon\n")
                printf("{txt}  (it may cycle around an equilibrium or converge very slowly).\n")
            }
        }
    }
    if (rows(E) > 0) _ogn_post(st_local("SNE"), E, ("ne" :+ strofreal(1::rows(E))), (_ogn_names(lab) \ "payoff"))
    _ogn_post(st_local("XEND"), xk', J(0, 1, ""), _ogn_names(lab))
    st_numscalar(st_local("NNE"), rows(E))
    st_numscalar(st_local("NESS"), sum(substr(cls, 1, 3) :== "ESS"))
    if (rows(E) > 0) _ogn_keepvec("ne" :+ strofreal(1::rows(E)), (E, (substr(cls, 1, 3) :== "ESS")), (_ogn_names(lab)', "payoff", "ess"))
    else _ogn_keepvec(J(0, 1, ""), J(0, k + 2, .), (_ogn_names(lab)', "payoff", "ess"))
    _ogn_keeptraj(TR, lab)
}

real colvector _ogn_repl(real matrix A, real colvector x)
{
    real colvector f
    f = A * x
    return(x :* (f :- x' * f))
}

string scalar _ogn_ess(real matrix A, real colvector x)
{
    real colvector Ax, S, T
    real matrix B, Z, H
    real scalar v, m, tol, i, j
    tol = 1e-9
    Ax = A * x
    v = x' * Ax
    S = _ogn_sel(x :> tol)
    T = _ogn_sel(abs(Ax :- v) :<= tol * max((1, abs(v))))
    if (rows(S) == 1 & rows(T) == 1) return("ESS (strict equilibrium)")
    if (rows(T) == rows(S)) {
        m = rows(S)
        B = A[S, S]
        Z = I(m - 1) \ J(1, m - 1, -1)
        H = Z' * ((B + B') :/ 2) * Z
        if (all(symeigenvalues(H) :< -tol)) return("ESS")
        return("not ESS")
    }
    if (rows(S) == 1) {
        i = S[1]
        for (j = 1; j <= rows(T); j++) {
            if (T[j] == i) continue
            if (A[i, T[j]] <= A[T[j], T[j]] + tol) return("not ESS")
        }
        return("ESS")
    }
    return("not determined (non-regular equilibrium)")
}

void _ogn_keeptraj(real matrix TR, string colvector lab)
{
    external real matrix _ogn_TRJ
    external string colvector _ogn_TRL
    _ogn_TRJ = TR
    _ogn_TRL = lab
}

void _ogn_trajdata()
{
    external real matrix _ogn_TRJ
    external string colvector _ogn_TRL
    real rowvector idx
    st_addobs(rows(_ogn_TRJ))
    idx = st_addvar(J(1, cols(_ogn_TRJ), "double"), ("time", ("share" :+ strofreal(1..(cols(_ogn_TRJ) - 1)))))
    st_store(., idx, _ogn_TRJ)
}
end
