*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Step-by-step simplex tableaux with sensitivity and duality analysis

program define orsimplex, rclass
    version 14.0
    _or_noopts `0'
    local 0 `"`s(rest)'"'
    local nost_flag = `s(nosteps)'
    local nosens_flag = `s(nosens)'
    local nodual_flag = `s(nodual)'
    syntax [varlist(numeric default=none)] [if] [in] [, C(name) A(name) B(name) ///
        RHS(varname numeric) CTYpe(varname string) CNAMes(varname) CONStraints(string) ///
        MIN MAX METHod(string) ENGine(string) FRACtion STEPs ITERate(integer 0) ///
        VARNames(string) BLAND TOLerance(real 1e-9) ///
        LATex(string) SAVing(string) ]


    local datamode = ("`varlist'" != "")
    if `datamode' {
        if "`rhs'" == "" {
            di as err "option {bf:rhs()} is required when a varlist of coefficients is given"
            exit 198
        }
        if "`a'`b'" != "" {
            di as err "options {bf:a()} and {bf:b()} may not be combined with a varlist"
            exit 198
        }
        if "`constraints'" != "" {
            di as err "use {bf:ctype()} (a string variable) instead of {bf:constraints()} with a varlist"
            exit 198
        }
        marksample touse, novarlist
        markout `touse' `varlist'
        quietly count if `touse'
        if r(N) == 0 error 2000
    }
    else {
        if "`c'" == "" | "`a'" == "" | "`b'" == "" {
            di as err "specify {bf:c()}, {bf:a()} and {bf:b()}, or a varlist of coefficients with {bf:rhs()}"
            exit 198
        }
        if "`rhs'`ctype'`cnames'" != "" {
            di as err "{bf:rhs()}, {bf:ctype()} and {bf:cnames()} require a varlist"
            exit 198
        }
        if `"`if'`in'"' != "" {
            di as err "{bf:if} and {bf:in} require a varlist"
            exit 198
        }
        foreach M in a b {
            confirm matrix ``M''
        }
    }
    if "`c'" != "" confirm matrix `c'
    if "`min'" != "" & "`max'" != "" {
        di as err "options {bf:min} and {bf:max} may not be combined"
        exit 198
    }
    if "`steps'" != "" & `nost_flag' {
        di as err "options {bf:steps} and {bf:nosteps} may not be combined"
        exit 198
    }
    local method = lower(trim("`method'"))
    if !inlist("`method'", "", "bigm", "big-m", "m", "twophase", "two-phase", "2phase", "2") {
        di as err "{bf:method()} must be {bf:bigm} or {bf:twophase}"
        exit 198
    }
    if `iterate' < 0 {
        di as err "{bf:iterate()} must be a non-negative integer"
        exit 198
    }
    if `tolerance' <= 0 | `tolerance' >= 1e-3 {
        di as err "{bf:tolerance()} must be between 0 and 0.001"
        exit 198
    }
    _or_engine `engine'
    local engine `s(engine)'
    local pyfile `"`s(pyfile)'"'
    if "`engine'" == "python" & `"`latex'"' != "" {
        di as txt "(note: {bf:latex()} needs the tableaux of the Mata engine; ignored with {bf:engine(python)})"
        local latex ""
    }

    local latexfile ""
    local latexrepl 0
    if `"`latex'"' != "" {
        _or_fileopt `latex'
        local latexfile `"`s(file)'"'
        local latexrepl = ("`s(replace)'" != "")
        if !`latexrepl' confirm new file `"`latexfile'"'
    }
    local savefile ""
    if `"`saving'"' != "" {
        local sv `"`saving'"'
        if strpos(`"`sv'"', ",") local sv `"`sv' dta"'
        else local sv `"`sv', dta"'
        _or_fileopt `sv'
        local savefile `"`s(file)'"'
        local saverepl `s(replace)'
        if "`saverepl'" == "" confirm new file `"`savefile'"'
    }

    tempname Zs Ws Xm Sm Dm Tm Nm SOm SRm
    local zs_name `Zs'
    local ws_name `Ws'
    local xm_name `Xm'
    local sm_name `Sm'
    local dm_name `Dm'
    local tm_name `Tm'
    local nm_name `Nm'
    local so_name `SOm'
    local sr_name `SRm'
    local status ""
    local iters 0
    local alternative 0
    local hassens 0
    local sensestr ""

    mata: _orsx_main()

    if "`savefile'" != "" & "`status'" == "optimal" {
        if c(stata_version) >= 16 {
            local curfr `c(frame)'
            tempname svfr
            version 16: frame create `svfr'
            version 16: frame change `svfr'
            capture noisily mata: _orsx_writedata()
            if !_rc capture noisily quietly save `"`savefile'"', `saverepl'
            local svrc = _rc
            version 16: frame change `curfr'
            version 16: frame drop `svfr'
            if `svrc' exit `svrc'
        }
        else {
            preserve
            quietly {
                clear
                mata: _orsx_writedata()
                save `"`savefile'"', `saverepl'
            }
            restore
        }
        di as txt `"(results saved to {bf:`savefile'})"'
    }

    return local status "`status'"
    return local engine "`engine'"
    return local sense "`sensestr'"
    return scalar iterations = `iters'
    if "`status'" == "optimal" {
        return scalar alternative = `alternative'
        return scalar Z = scalar(`Zs')
        capture confirm scalar `Ws'
        if !_rc return scalar W = scalar(`Ws')
        foreach M in Xm Sm Dm Nm SOm SRm Tm {
            capture confirm matrix ``M''
            if !_rc {
                if "`M'" == "Xm" return matrix x = ``M''
                if "`M'" == "Sm" return matrix slack = ``M''
                if "`M'" == "Dm" return matrix dual = ``M''
                if "`M'" == "Nm" return matrix reduced = ``M''
                if "`M'" == "SOm" return matrix sens_obj = ``M''
                if "`M'" == "SRm" return matrix sens_rhs = ``M''
                if "`M'" == "Tm" return matrix tableau = ``M''
            }
        }
    }
end

version 14.0
mata:

string scalar _orsx_num(real scalar x)
{
    real scalar y
    string scalar s
    y = x
    if (y >= .) return(".")
    if (abs(y) < 1e-9) return("0")
    if (abs(y - round(y)) < 1e-9 & abs(y) < 1e15) return(strtrim(strofreal(round(y), "%20.0f")))
    if (abs(y) >= 1e15) return(strtrim(strofreal(y, "%12.4e")))
    s = strtrim(strofreal(y, "%20.4f"))
    while (substr(s, strlen(s), 1) == "0") s = substr(s, 1, strlen(s) - 1)
    if (substr(s, strlen(s), 1) == ".") s = substr(s, 1, strlen(s) - 1)
    if (s == "-0") s = "0"
    return(s)
}

string scalar _orsx_frac(real scalar x)
{
    real scalar y, z, a, h0, h1, h2, k0, k1, k2, it, neg
    if (x >= .) return(".")
    if (abs(x) < 1e-9) return("0")
    if (abs(x - round(x)) < 1e-9) return(_orsx_num(x))
    neg = (x < 0)
    y = abs(x)
    z = y
    h0 = 0
    h1 = 1
    k0 = 1
    k1 = 0
    for (it = 1; it <= 30; it++) {
        a = floor(z)
        h2 = a*h1 + h0
        k2 = a*k1 + k0
        if (k2 > 99999) break
        h0 = h1
        h1 = h2
        k0 = k1
        k1 = k2
        if (abs(y - h1/k1) < 1e-9*max((1, y))) {
            return((neg ? "-" : "") + strtrim(strofreal(h1, "%20.0f")) + "/" + strtrim(strofreal(k1, "%20.0f")))
        }
        if (abs(z - a) < 1e-12) break
        z = 1/(z - a)
    }
    return(_orsx_num(x))
}

string scalar _orsx_fmt(real scalar x, real scalar frac)
{
    if (frac) return(_orsx_frac(x))
    return(_orsx_num(x))
}

string scalar _orsx_inf(real scalar x, real scalar frac)
{
    if (x >= .) return("Infinity")
    return(_orsx_fmt(x, frac))
}

string scalar _orsx_mstr(real scalar a, real scalar b, real scalar frac)
{
    string scalar sa, sb, cb
    if (abs(b) < 1e-9) return(_orsx_fmt(a, frac))
    if (abs(abs(b) - 1) < 1e-9) cb = ""
    else {
        cb = _orsx_fmt(abs(b), frac)
        if (strpos(cb, "/")) cb = "(" + cb + ")"
    }
    sb = (b < 0 ? "-" : "") + cb + "M"
    if (abs(a) < 1e-9) return(sb)
    sa = _orsx_fmt(a, frac)
    if (b > 0) return(sa + "+" + sb)
    return(sa + sb)
}

string scalar _orsx_lin(real matrix a, string matrix nm, real scalar frac)
{
    real scalar j, v, first
    string scalar s, cs
    s = ""
    first = 1
    for (j = 1; j <= length(a); j++) {
        if (abs(a[j]) > 1e-12) {
            v = abs(a[j])
            if (abs(v - 1) < 1e-12) cs = ""
            else {
                cs = _orsx_fmt(v, frac)
                if (strpos(cs, "/")) cs = "(" + cs + ")"
            }
            if (first) s = (a[j] < 0 ? "-" : "") + cs + nm[j]
            else s = s + (a[j] < 0 ? " - " : " + ") + cs + nm[j]
            first = 0
        }
    }
    if (first) s = "0"
    return(s)
}

void _orsx_ptab(string matrix S, real matrix hr, real matrix vc)
{
    real scalar r, ncl, i, j, tot, ls, start, stop, add, w1, nlab
    real matrix w, cols_
    string scalar line, cell
    r = rows(S)
    ncl = cols(S)
    w = J(1, ncl, 0)
    for (j = 1; j <= ncl; j++) {
        for (i = 1; i <= r; i++) {
            if (strlen(S[i, j]) > w[j]) w[j] = strlen(S[i, j])
        }
    }
    ls = c("linesize")
    if (ls >= . | ls < 40) ls = 80
    ls = ls - 1
    /* label columns repeated in every block: column 1, or columns 1-2 when the first separator follows column 2 */
    nlab = 1
    if (length(vc) > 0) {
        if (min(vc) == 2 & ncl > 2) nlab = 2
    }
    w1 = 0
    for (j = 1; j <= nlab; j++) w1 = w1 + w[j] + 2 + (anyof(vc, j) ? 2 : 0)
    start = nlab + 1
    if (ncl == 1) start = 1
    while (start <= ncl) {
        /* block of columns that fits in the Results window; column 1 is repeated in every block */
        if (ncl == 1) {
            stop = 1
            cols_ = (1)
        }
        else {
            tot = w1
            stop = start
            for (j = start; j <= ncl; j++) {
                add = w[j] + 2 + (anyof(vc, j) ? 2 : 0)
                if (j > start & tot + add > ls) break
                tot = tot + add
                stop = j
            }
            cols_ = ((1..nlab), (start..stop))
        }
        tot = 0
        for (j = 1; j <= cols(cols_); j++) tot = tot + w[cols_[j]] + 2 + (anyof(vc, cols_[j]) ? 2 : 0)
        if (start > nlab + 1) printf("\n")
        if (anyof(hr, 0)) printf("{txt}%s\n", "-"*tot)
        for (i = 1; i <= r; i++) {
            line = ""
            for (j = 1; j <= cols(cols_); j++) {
                cell = S[i, cols_[j]]
                if (cols_[j] == 1) line = line + " " + cell + " "*(w[1] - strlen(cell)) + " "
                else line = line + " " + " "*(w[cols_[j]] - strlen(cell)) + cell + " "
                if (anyof(vc, cols_[j])) line = line + "| "
            }
            printf("{txt}%s\n", line)
            if (anyof(hr, i)) printf("{txt}%s\n", "-"*tot)
        }
        start = stop + 1
        if (ncl == 1) start = 2
    }
}

string scalar _orsx_texesc(string scalar s)
{
    string scalar t, bs, dl
    bs = char(92)
    dl = char(36)
    t = s
    t = subinstr(t, "_", bs + "_")
    t = subinstr(t, "%", bs + "%")
    t = subinstr(t, "&", bs + "&")
    t = subinstr(t, "#", bs + "#")
    t = subinstr(t, "<-", dl + bs + "leftarrow" + dl)
    return(t)
}

void _orsx_tex(string matrix S, real matrix hr, real matrix vc, string scalar caption)
{
    external real matrix _orsx_fh
    real scalar i, j, c
    string scalar spec, line, bs
    if (_orsx_fh < 0) return
    bs = char(92)
    c = cols(S)
    spec = ""
    for (j = 1; j <= c; j++) {
        spec = spec + (j == 1 ? "l" : "r")
        if (anyof(vc, j)) spec = spec + "|"
    }
    fput(_orsx_fh, bs + "begin{table}[htbp]" + bs + "centering")
    fput(_orsx_fh, bs + "caption{" + _orsx_texesc(caption) + "}")
    fput(_orsx_fh, bs + "begin{tabular}{" + spec + "}")
    if (anyof(hr, 0)) fput(_orsx_fh, bs + "hline")
    for (i = 1; i <= rows(S); i++) {
        line = ""
        for (j = 1; j <= c; j++) line = line + (j > 1 ? " & " : "") + _orsx_texesc(S[i, j])
        fput(_orsx_fh, line + " " + bs + bs)
        if (anyof(hr, i)) fput(_orsx_fh, bs + "hline")
    }
    fput(_orsx_fh, bs + "end{tabular}")
    fput(_orsx_fh, bs + "end{table}")
    fput(_orsx_fh, "")
}

void _orsx_pivot(real matrix T, real matrix rhs, real scalar r, real scalar e)
{
    real scalar p, m
    real matrix col
    m = rows(T)
    p = T[r, e]
    T[r, .] = T[r, .] :/ p
    rhs[r] = rhs[r] / p
    col = T[., e]
    col[r] = 0
    T = T - col*T[r, .]
    rhs = rhs - col*rhs[r]
    T[., e] = J(m, 1, 0)
    T[r, e] = 1
    T = T :* (abs(T) :> 1e-11)
    rhs = rhs :* (abs(rhs) :> 1e-11)
}

void _orsx_show(real matrix T, real matrix rhs, real matrix basis,
    real matrix cc, real matrix cm, string matrix names,
    real scalar frac, real matrix ratios, real scalar e, real scalar r,
    real matrix zc, real matrix zm, real scalar zvc, real scalar zvm,
    real matrix nc, real matrix nm, string scalar title, real scalar doprint)
{
    real scalar m, ncol, i, j, nc2, showr
    string matrix S
    string scalar cell
    real matrix hr, vc
    m = rows(T)
    ncol = cols(T)
    showr = (e > 0)
    nc2 = 2 + ncol + 1 + showr
    S = J(4 + m, nc2, "")
    S[1, 2] = "Cj"
    S[2, 1] = "Cb"
    S[2, 2] = "Basis"
    for (j = 1; j <= ncol; j++) {
        S[1, 2 + j] = _orsx_mstr(cc[j], cm[j], frac)
        S[2, 2 + j] = names[j]
    }
    S[2, 3 + ncol] = "RHS"
    if (showr) S[2, nc2] = "Ratio"
    for (i = 1; i <= m; i++) {
        S[2 + i, 1] = _orsx_mstr(cc[basis[i]], cm[basis[i]], frac)
        S[2 + i, 2] = names[basis[i]]
        for (j = 1; j <= ncol; j++) {
            cell = _orsx_fmt(T[i, j], frac)
            if (i == r & j == e) cell = "[" + cell + "]"
            S[2 + i, 2 + j] = cell
        }
        S[2 + i, 3 + ncol] = _orsx_fmt(rhs[i], frac)
        if (showr) {
            if (ratios[i] < .) {
                cell = _orsx_fmt(ratios[i], frac)
                if (i == r) cell = cell + " <-"
                S[2 + i, nc2] = cell
            }
            else S[2 + i, nc2] = "-"
        }
    }
    S[3 + m, 2] = "Zj"
    S[4 + m, 2] = "Cj-Zj"
    for (j = 1; j <= ncol; j++) {
        S[3 + m, 2 + j] = _orsx_mstr(zc[j], zm[j], frac)
        S[4 + m, 2 + j] = _orsx_mstr(nc[j], nm[j], frac)
    }
    S[3 + m, 3 + ncol] = _orsx_mstr(zvc, zvm, frac)
    hr = (0, 2, 2 + m, 4 + m)
    if (showr) vc = (2, 2 + ncol, 3 + ncol)
    else vc = (2, 2 + ncol)
    if (doprint) {
        printf("\n{res}%s\n", title)
        _orsx_ptab(S, hr, vc)
    }
    _orsx_tex(S, hr, vc, title)
}

void _orsx_infmsg(real matrix basis, real matrix rhs, string matrix names, real matrix isart,
    real scalar frac, string scalar why)
{
    real scalar i
    printf("\n{res}Conclusion: the problem has NO FEASIBLE SOLUTION (it is infeasible).\n")
    printf("{txt}%s\n", why)
    for (i = 1; i <= rows(basis); i++) {
        if (isart[basis[i]] & rhs[i] > 1e-9) {
            printf("{txt}   Artificial variable %s = %s is still in the basis; it belongs to constraint %s.\n",
                names[basis[i]], _orsx_fmt(rhs[i], frac), substr(names[basis[i]], 2, .))
        }
    }
    printf("{txt}An artificial variable can stay positive only when its constraint cannot be met, so no values\n")
    printf("{txt}of the decision variables satisfy all the constraints together. This is a valid result, not an error:\n")
    printf("{txt}check the constraint(s) named above against the others (e.g. x1 <= 1 and x1 >= 2 contradict each other).\n")
}

void _orsx_iter(real matrix T, real matrix rhs, real matrix basis,
    real matrix cc, real matrix cm, real scalar sg,
    string matrix names, real matrix isart, real scalar frac,
    real scalar steps, real scalar showfinal, real scalar maxit, string scalar title,
    real scalar status, real scalar iter, real scalar alt, real scalar tol, real scalar useb)
{
    real scalar m, ncol, k, i, j, e, r, best, minr, zvc, zvm, nties, infz, degen, anym
    real matrix cbc, cbm, zc, zm, nc, nm, ratios, isb, km, kc, cand, col
    m = rows(T)
    ncol = cols(T)
    k = 0
    alt = 0
    degen = 0
    if (steps) printf("\n{res}{hline}\n%s\n{hline}\n", title)
    while (1) {
        cbc = J(1, m, 0)
        cbm = J(1, m, 0)
        isb = J(1, ncol, 0)
        for (i = 1; i <= m; i++) {
            cbc[i] = cc[basis[i]]
            cbm[i] = cm[basis[i]]
            isb[basis[i]] = 1
        }
        zc = cbc*T
        zm = cbm*T
        zvc = cbc*rhs
        zvm = cbm*rhs
        nc = cc - zc
        nm = cm - zm
        nc = nc :* (abs(nc) :> 1e-10)
        nm = nm :* (abs(nm) :> 1e-10)

        /* entering variable: M part first, then constant part */
        km = sg*nm :* (1 :- isb)
        kc = sg*nc :* (1 :- isb)
        e = 0
        best = 0
        anym = any(km :> tol)
        if (anym) cand = (km :> tol)
        else cand = (abs(km) :<= tol) :& (kc :> tol) :& (1 :- isb)
        if (any(cand)) {
            if (useb) {
                for (j = 1; j <= ncol; j++) {
                    if (cand[j]) {
                        e = j
                        break
                    }
                }
            }
            else if (anym) {
                best = max(select(km, cand))
                cand = cand :& (km :>= best - tol)
                best = max(select(kc, cand))
                for (j = 1; j <= ncol; j++) {
                    if (cand[j] & kc[j] >= best - tol) {
                        e = j
                        break
                    }
                }
            }
            else {
                best = max(select(kc, cand))
                for (j = 1; j <= ncol; j++) {
                    if (cand[j] & kc[j] >= best - tol) {
                        e = j
                        break
                    }
                }
            }
        }

        infz = 0
        if (any(cm :!= 0) & !anym) {
            for (i = 1; i <= m; i++) {
                if (isart[basis[i]] & rhs[i] > tol) infz = 1
            }
        }
        if (infz) {
            _orsx_show(T, rhs, basis, cc, cm, names, frac, J(m, 1, .), 0, 0,
                zc, zm, zvc, zvm, nc, nm, title + ": tableau " + strofreal(k + 1) + " (final)", showfinal)
            _orsx_infmsg(basis, rhs, names, isart, frac,
                "Big-M test: no non-basic variable has a Cj-Zj that can reduce the M-terms any further, yet an artificial variable is still positive.")
            status = 3
            break
        }

        r = 0
        nties = 0
        minr = .
        ratios = J(m, 1, .)
        if (e > 0) {
            col = T[., e]
            for (i = 1; i <= m; i++) {
                if (col[i] > tol) ratios[i] = rhs[i] / col[i]
            }
            minr = min(ratios)
            if (minr < .) {
                for (i = 1; i <= m; i++) {
                    if (ratios[i] < .) {
                        if (abs(ratios[i] - minr) <= tol) {
                            nties++
                            if (r == 0) r = i
                            else if (useb) {
                                if (basis[i] < basis[r]) r = i
                            }
                            else if (isart[basis[i]] & !isart[basis[r]]) r = i
                        }
                    }
                }
            }
        }

        if (steps | ((e == 0 | r == 0) & showfinal)) {
            _orsx_show(T, rhs, basis, cc, cm, names, frac, ratios, e, r,
                zc, zm, zvc, zvm, nc, nm,
                (e == 0 | r == 0 ? title + ": tableau " + strofreal(k + 1) + " (final)" : title + ": tableau " + strofreal(k + 1)), 1)
        }
        else if (e == 0 | r == 0) {
            _orsx_show(T, rhs, basis, cc, cm, names, frac, ratios, e, r,
                zc, zm, zvc, zvm, nc, nm, title + ": tableau " + strofreal(k + 1) + " (final)", 0)
        }

        if (e == 0) {
            status = 1
            for (j = 1; j <= ncol; j++) {
                if (!isb[j] & !isart[j]) {
                    if (abs(nc[j]) <= tol & abs(nm[j]) <= tol) alt = 1
                }
            }
            if (showfinal | steps) {
                if (sg == 1) printf("{txt}All Cj-Zj <= 0, so the tableau is optimal (maximization).\n")
                else printf("{txt}All Cj-Zj >= 0, so the tableau is optimal (minimization).\n")
            }
            break
        }
        if (r == 0) {
            status = 2
            printf("\n{res}Conclusion: the problem has an UNBOUNDED solution.\n")
            printf("{txt}%s should enter the basis (Cj-Zj = %s), but no entry in its column is positive, so no ratio\n", names[e], _orsx_mstr(nc[e], nm[e], frac))
            printf("{txt}limits it: %s can increase without limit and Z can be improved indefinitely. This is a valid result,\n", names[e])
            printf("{txt}not an error; it usually means a constraint is missing from the model.\n")
            break
        }
        if (iter >= maxit) {
            status = 4
            printf("\n{res}Stopped after %g iteration(s), as set by iterate(); the tableau above is not yet optimal. Raise or remove iterate() to continue to the optimum.\n", maxit)
            break
        }
        if (steps) {
            printf("{txt}Entering variable : {res}%s{txt} (Cj-Zj = %s, the %s)\n", names[e],
                _orsx_mstr(nc[e], nm[e], frac), (useb ? "first improving column, Bland's rule" :
                (sg == 1 ? "most positive" : "most negative")))
            printf("{txt}Leaving variable  : {res}%s{txt} (minimum ratio = %s)\n", names[basis[r]],
                _orsx_fmt(minr, frac))
            printf("{txt}Pivot element     : {res}%s{txt} (row %s, column %s)\n",
                _orsx_fmt(T[r, e], frac), names[basis[r]], names[e])
            if (nties > 1) printf("{txt}Note: tie in the minimum ratio test; the next solution is degenerate.\n")
            else if (abs(minr) <= tol) printf("{txt}Note: minimum ratio is zero (degenerate pivot).\n")
            printf("{txt}New pivot row = old pivot row / pivot element; other rows: new row = old row - (column entry) x new pivot row.\n")
        }
        if (abs(minr) <= tol) degen++
        else degen = 0
        if (degen > 30 & !useb) {
            useb = 1
            printf("{txt}Note: many consecutive degenerate pivots; switching to Bland's rule to prevent cycling.\n")
        }
        _orsx_pivot(T, rhs, r, e)
        basis[r] = e
        iter++
        k++
    }
}

/* sensitivity analysis from a basis (column indices into Af) */
real scalar _orsx_sens(real matrix Af, real matrix bi, real matrix cf, real matrix bc,
    real scalar n, real matrix isartf, real scalar sg, real matrix flip, real scalar tol,
    real matrix y, real matrix d, real matrix oinc, real matrix odec, real matrix rinc,
    real matrix rdec, real matrix xB)
{
    real scalar m, ncol, i, j, r, v
    real matrix Bm, Binv, cB, yi, dall, isb, Tab, nbm, beta, e, c1, c2, g, pg, ng
    m = rows(Af)
    ncol = cols(Af)
    Bm = J(m, m, 0)
    for (i = 1; i <= m; i++) Bm[., i] = Af[., bc[i]]
    Binv = luinv(Bm)
    if (missing(Binv)) return(0)
    xB = Binv*bi
    cB = J(1, m, 0)
    for (i = 1; i <= m; i++) cB[i] = cf[bc[i]]
    yi = cB*Binv
    dall = cf - yi*Af
    isb = J(1, ncol, 0)
    for (i = 1; i <= m; i++) isb[bc[i]] = 1
    dall = dall :* (1 :- isb)
    dall = dall :* (abs(dall) :> 1e-10)
    Tab = Binv*Af
    d = dall[(1..n)]
    oinc = J(1, n, .)
    odec = J(1, n, .)
    nbm = (1 :- isb) :* (1 :- isartf)
    e = sg*dall
    for (j = 1; j <= n; j++) {
        if (!isb[j]) {
            if (sg == 1) oinc[j] = max((0, -e[j]))
            else odec[j] = max((0, -e[j]))
        }
        else {
            r = 0
            for (i = 1; i <= m; i++) {
                if (bc[i] == j) r = i
            }
            beta = sg*Tab[r, .]
            c1 = nbm :& (beta :> tol)
            c2 = nbm :& (beta :< -tol)
            if (any(c1)) odec[j] = max((0, min(select(-e :/ beta, c1))))
            if (any(c2)) oinc[j] = max((0, min(select(e :/ beta, c2))))
        }
    }
    y = J(1, m, 0)
    rinc = J(1, m, .)
    rdec = J(1, m, .)
    for (i = 1; i <= m; i++) {
        g = Binv[., i]
        pg = (g :> tol)
        ng = (g :< -tol)
        if (any(pg)) rdec[i] = max((0, min(select(xB :/ g, pg))))
        if (any(ng)) rinc[i] = max((0, min(select(xB :/ (-g), ng))))
        if (flip[i]) {
            v = rinc[i]
            rinc[i] = rdec[i]
            rdec[i] = v
            y[i] = -yi[i]
        }
        else y[i] = yi[i]
        if (abs(y[i]) < 1e-10) y[i] = 0
    }
    return(1)
}

void _orsx_python(string scalar pyfile, real matrix A, real matrix b, real matrix c,
    real matrix typ, real scalar ismin, real scalar status, real matrix x, real matrix y,
    real matrix d, real matrix sl)
{
    external real matrix _orpy_A, _orpy_b, _orpy_c, _orpy_t, _orpy_sense
    external real matrix _orpy_x, _orpy_y, _orpy_d, _orpy_s, _orpy_status
    real scalar m, n, rc
    m = rows(A)
    n = cols(A)
    _orpy_A = A
    _orpy_b = b
    _orpy_c = c
    _orpy_t = typ
    _orpy_sense = J(1, 1, ismin)
    _orpy_x = J(1, n, .)
    _orpy_y = J(1, m, .)
    _orpy_d = J(1, n, .)
    _orpy_s = J(1, m, .)
    _orpy_status = J(1, 1, 5)
    rc = _stata("python script " + char(34) + pyfile + char(34) + ", args(lp)")
    if (rc) {
        errprintf("the Python engine failed (return code %g)\n", rc)
        exit(rc)
    }
    status = _orpy_status[1, 1]
    if (status == 5) {
        errprintf("the Python engine could not run; check {cmd:orstata, checkpython}\n")
        exit(198)
    }
    x = _orpy_x
    y = _orpy_y
    d = _orpy_d
    sl = _orpy_s
}

void _orsx_main()
{
    external real matrix _orsx_fh
    external string matrix _orsx_RS
    external real matrix _orsx_RR
    real matrix A, A0, T, Afull, c, b, b0, rhs, basis, flip, typ, redund, keepr
    real matrix cc, cm, cc0, isart, isartf, keepc, newidx, colmap, x, y, sl, rc, X
    real matrix d, oinc, odec, rinc, rdec, xB, bc, slackcol, cs0, lhs0, py_y, py_d, py_s, typ0
    string matrix vn, ttok, names, cn, S, St, ct, cnv, ynames
    string scalar t, sense, rel, tex, pyfile
    real scalar m, n, i, j, k, ns, na, ncol, ismin, sg, frac, steps, showfinal, maxit
    real scalar method, status, iter, alt, tol, w, found, Z, W, anyart, datamode, forced
    real scalar userit, nost, autosz, engine, useb, objrow, nobj, hassens, small, nodual, nosens
    real scalar fh

    tol = strtoreal(st_local("tolerance"))
    datamode = (st_local("varlist") != "")
    ismin = (st_local("min") != "")
    nost = (st_local("nost_flag") == "1")
    forced = (st_local("steps") != "")
    engine = (st_local("engine") == "python")
    pyfile = st_local("pyfile")
    frac = (st_local("fraction") != "")
    useb = (st_local("bland") != "")
    nodual = (st_local("nodual_flag") == "1")
    nosens = (st_local("nosens_flag") == "1")

    /* ---------------- input ---------------- */
    if (datamode) {
        vn = tokens(st_local("varlist"))
        X = st_data(., vn, st_local("touse"))
        b = st_data(., st_local("rhs"), st_local("touse"))
        if (st_local("ctype") != "") ct = st_sdata(., st_local("ctype"), st_local("touse"))
        else ct = J(rows(X), 1, "<=")
        ct = strlower(strtrim(ct))
        if (st_local("cnames") != "") {
            if (st_isstrvar(st_local("cnames"))) cnv = st_sdata(., st_local("cnames"), st_local("touse"))
            else cnv = strofreal(st_data(., st_local("cnames"), st_local("touse")))
        }
        else cnv = J(rows(X), 1, "")
        nobj = 0
        objrow = 0
        k = 0
        keepr = J(rows(X), 1, 1)
        for (i = 1; i <= rows(X); i++) {
            if (ct[i] == "obj" | ct[i] == "objective" | ct[i] == "max" | ct[i] == "min" | ct[i] == "z") {
                nobj++
                objrow = i
                keepr[i] = 0
            }
        }
        if (st_local("c") != "") {
            if (nobj > 0) {
                errprintf("an objective row was found in ctype() and c() was also specified\n")
                exit(198)
            }
            c = st_matrix(st_local("c"))
        }
        else {
            if (nobj != 1) {
                errprintf("specify c() or mark exactly one observation as the objective (ctype = obj, max or min)\n")
                exit(198)
            }
            c = X[objrow, .]
            if (ct[objrow] == "min" & st_local("max") == "") ismin = 1
        }
        A = select(X, keepr)
        b = select(b, keepr)
        ttok = select(ct, keepr)'
        cn = select(cnv, keepr)'
        if (rows(A) == 0) {
            errprintf("no constraints found\n")
            exit(2000)
        }
        if (missing(b)) {
            errprintf("rhs() has missing values for some constraints\n")
            exit(416)
        }
    }
    else {
        c = st_matrix(st_local("c"))
        A = st_matrix(st_local("a"))
        b = st_matrix(st_local("b"))
        ttok = tokens(st_local("constraints"))
        St = st_matrixrowstripe(st_local("a"))
        cn = St[., 2]'
        for (i = 1; i <= cols(cn); i++) {
            if (regexm(cn[i], "^r[0-9]+$")) cn[i] = ""
        }
    }
    if (rows(c) > 1 & cols(c) == 1) c = c'
    if (rows(c) != 1) {
        errprintf("c() must be a row or column vector of objective coefficients\n")
        exit(503)
    }
    if (rows(b) > 1 & cols(b) > 1) {
        errprintf("b() must be a row or column vector of right-hand-side values\n")
        exit(503)
    }
    b = vec(b)
    m = rows(A)
    n = cols(A)
    if (cols(c) != n) {
        errprintf("the objective has %g coefficients but there are %g decision variables\n", cols(c), n)
        exit(503)
    }
    if (rows(b) != m) {
        errprintf("b() has %g elements but a() has %g rows\n", rows(b), m)
        exit(503)
    }
    if (missing(A) | missing(b) | missing(c)) {
        errprintf("coefficients may not contain missing values\n")
        exit(504)
    }
    for (i = 1; i <= cols(cn); i++) {
        if (cn[i] == "") cn[i] = "C" + strofreal(i)
    }
    A0 = A
    b0 = b

    if (cols(ttok) == 0) ttok = J(1, m, "<=")
    if (cols(ttok) == 1 & m > 1) ttok = J(1, m, ttok[1])
    if (cols(ttok) != m) {
        errprintf("constraints() must list one type (<=, >= or =) for each of the %g constraints\n", m)
        exit(198)
    }
    typ = J(m, 1, 0)
    for (i = 1; i <= m; i++) {
        t = strlower(strtrim(subinstr(ttok[i], char(34), "")))
        if (t == "<=" | t == "<" | t == "l" | t == "le") typ[i] = 1
        else if (t == ">=" | t == ">" | t == "g" | t == "ge") typ[i] = 2
        else if (t == "=" | t == "==" | t == "e" | t == "eq") typ[i] = 3
        else {
            errprintf("invalid constraint type '%s'; use <=, >= or =\n", ttok[i])
            exit(198)
        }
    }

    if (!datamode) {
        vn = tokens(st_local("varnames"))
        if (cols(vn) == 0) {
            St = st_matrixcolstripe(st_local("a"))
            vn = St[., 2]'
            for (j = 1; j <= n; j++) {
                if (regexm(vn[j], "^c[0-9]+$")) vn[j] = "x" + strofreal(j)
            }
        }
    }
    else if (st_local("varnames") != "") vn = tokens(st_local("varnames"))
    if (cols(vn) != n) {
        errprintf("varnames() must contain %g names\n", n)
        exit(198)
    }

    sg = (ismin ? -1 : 1)
    sense = (ismin ? "Minimize" : "Maximize")
    st_local("sensestr", (ismin ? "min" : "max"))
    t = st_local("method")
    method = 1
    if (t == "twophase" | t == "two-phase" | t == "2phase" | t == "2") method = 2
    small = (m <= 30 & n <= 30)

    /* problem statement */
    printf("\n{res}Linear programming problem\n")
    if (small) {
        printf("{txt}%s Z = %s\n", sense, _orsx_lin(c, vn, frac))
        printf("{txt}subject to\n")
        for (i = 1; i <= m; i++) {
            rel = (typ[i] == 1 ? "<=" : (typ[i] == 2 ? ">=" : "="))
            printf("{txt}   %s:  %s %s %s\n", cn[i], _orsx_lin(A[i, .], vn, frac), rel, _orsx_fmt(b[i], frac))
        }
        printf("{txt}   and all variables >= 0\n")
    }
    else {
        printf("{txt}%s Z with %g decision variables and %g constraints (%g <=, %g >=, %g =)\n", sense, n, m,
            sum(typ :== 1), sum(typ :== 2), sum(typ :== 3))
    }

    /* non-negative right-hand sides */
    typ0 = typ
    flip = J(m, 1, 0)
    for (i = 1; i <= m; i++) {
        if (b[i] < 0) {
            A[i, .] = -A[i, .]
            b[i] = -b[i]
            flip[i] = 1
            if (typ[i] == 1) typ[i] = 2
            else if (typ[i] == 2) typ[i] = 1
            if (small) printf("{txt}Note: constraint %s multiplied by -1 to make its right-hand side non-negative.\n", cn[i])
        }
    }

    /* standard form */
    ns = 0
    na = 0
    for (i = 1; i <= m; i++) {
        if (typ[i] <= 2) ns++
        if (typ[i] >= 2) na++
    }
    ncol = n + ns + na
    T = J(m, ncol, 0)
    T[., (1..n)] = A
    names = vn, J(1, ns + na, "")
    isart = J(1, ncol, 0)
    basis = J(m, 1, 0)
    slackcol = J(m, 1, 0)
    k = n
    if (small & !engine) printf("\n{res}Standard form\n")
    for (i = 1; i <= m; i++) {
        if (typ[i] <= 2) {
            k++
            T[i, k] = (typ[i] == 1 ? 1 : -1)
            names[k] = "s" + strofreal(i)
            slackcol[i] = k
            if (typ[i] == 1) basis[i] = k
            if (small & !engine) {
                if (typ[i] == 1) printf("{txt}   %s: add slack variable %s\n", cn[i], names[k])
                else printf("{txt}   %s: subtract surplus variable %s\n", cn[i], names[k])
            }
        }
    }
    for (i = 1; i <= m; i++) {
        if (typ[i] >= 2) {
            k++
            T[i, k] = 1
            names[k] = "a" + strofreal(i)
            isart[k] = 1
            basis[i] = k
            if (small & !engine) printf("{txt}   %s: add artificial variable %s\n", cn[i], names[k])
        }
    }
    rhs = b
    Afull = T
    isartf = isart
    colmap = (1..ncol)
    cc0 = J(1, ncol, 0)
    cc0[(1..n)] = c

    autosz = (m <= 20 & ncol <= 30)
    userit = (strtoreal(st_local("iterate")) > 0)
    steps = (nost ? 0 : ((forced | userit) ? 1 : autosz))
    showfinal = (steps ? 1 : autosz)
    maxit = strtoreal(st_local("iterate"))
    if (maxit == 0) maxit = max((100, 50*(m + ncol)))

    _orsx_fh = -1
    tex = st_local("latexfile")
    if (tex != "" & !engine) {
        if (fileexists(tex)) {
            if (strtoreal(st_local("latexrepl"))) unlink(tex)
        }
        _orsx_fh = fopen(tex, "w")
        fput(_orsx_fh, "% Simplex tableaux written by orsimplex")
        fput(_orsx_fh, "")
    }

    status = 0
    iter = 0
    alt = 0
    redund = J(m, 1, 0)
    hassens = 0

    if (engine) {
        printf("{txt}\nSolving with the Python engine (HiGHS) ...\n")
        _orsx_python(pyfile, A0, b0, c, typ0, ismin, status, x, py_y, py_d, py_s)
        if (status == 2) printf("\n{res}Conclusion: the problem has an UNBOUNDED solution: Z can be improved without limit (a constraint is probably missing).\n")
        else if (status == 3) printf("\n{res}Conclusion: the problem has NO FEASIBLE SOLUTION (it is infeasible): no values of the variables satisfy all the constraints.\n")
        else if (status != 1) printf("\n{res}Note: the solver stopped before reaching the optimum.\n")
    }
    else {
        if (!steps & !nost) printf("{txt}(intermediate tableaux are not shown for a problem of this size; add {bf:steps} to show every tableau, or {bf:iterate(#)} to show the first # iterations)\n")
        if (na > 0 & method == 1 & small) printf("{txt}   artificial variables carry an objective coefficient of %s (Big-M method)\n", (sg == 1 ? "-M" : "+M"))
        if (na == 0 | method == 1) {
            cc = cc0
            cm = J(1, ncol, 0)
            for (j = 1; j <= ncol; j++) {
                if (isart[j]) cm[j] = -sg
            }
            _orsx_iter(T, rhs, basis, cc, cm, sg, names, isart, frac, steps, showfinal, maxit,
                (na == 0 ? "Simplex method" : "Big-M method"), status, iter, alt, tol, useb)
            if (status == 1) {
                for (i = 1; i <= m; i++) {
                    if (isart[basis[i]] & rhs[i] > tol) status = 3
                }
                if (status == 3) _orsx_infmsg(basis, rhs, names, isart, frac,
                    "The optimality test is satisfied, but an artificial variable is still positive in the final tableau.")
            }
        }
        else {
            cc = J(1, ncol, 0)
            for (j = 1; j <= ncol; j++) {
                if (isart[j]) cc[j] = 1
            }
            if (steps) printf("{txt}\nPhase I minimizes W = sum of artificial variables.\n")
            _orsx_iter(T, rhs, basis, cc, J(1, ncol, 0), -1, names, isart, frac, steps, showfinal, maxit,
                "Two-phase method: Phase I", status, iter, alt, tol, useb)
            if (status == 1) {
                w = 0
                for (i = 1; i <= m; i++) {
                    if (isart[basis[i]]) w = w + rhs[i]
                }
                if (w > tol) {
                    status = 3
                    _orsx_infmsg(basis, rhs, names, isart, frac,
                        "Phase I ends with W = " + _orsx_fmt(w, frac) + " > 0: the sum of the artificial variables cannot be driven to zero.")
                }
                else {
                    if (steps) printf("{txt}Phase I ends with W = 0: a basic feasible solution has been found.\n")
                    for (i = 1; i <= m; i++) {
                        if (isart[basis[i]]) {
                            found = 0
                            for (j = 1; j <= ncol; j++) {
                                if (!isart[j] & abs(T[i, j]) > tol & !found) {
                                    if (steps) printf("{txt}Artificial %s is basic at zero level; pivoting %s into the basis in its place.\n", names[basis[i]], names[j])
                                    _orsx_pivot(T, rhs, i, j)
                                    basis[i] = j
                                    found = 1
                                }
                            }
                            if (!found) {
                                redund[i] = 1
                                printf("{txt}Constraint row of %s is redundant and is dropped.\n", names[basis[i]])
                            }
                        }
                    }
                    if (any(redund)) {
                        keepr = 1 :- redund
                        T = select(T, keepr)
                        rhs = select(rhs, keepr)
                        basis = select(basis, keepr)
                    }
                    keepc = 1 :- isart
                    newidx = runningsum(keepc)
                    for (i = 1; i <= rows(basis); i++) basis[i] = newidx[basis[i]]
                    T = select(T, keepc)
                    names = select(names, keepc)
                    colmap = select(colmap, keepc)
                    cc = select(cc0, keepc)
                    isart = J(1, cols(T), 0)
                    if (steps) printf("{txt}Artificial columns are removed and the original objective is restored for Phase II.\n")
                    status = 0
                    _orsx_iter(T, rhs, basis, cc, J(1, cols(T), 0), sg, names, isart, frac, steps, showfinal, maxit,
                        "Two-phase method: Phase II", status, iter, alt, tol, useb)
                }
            }
        }
    }
    if (_orsx_fh >= 0) {
        fclose(_orsx_fh)
        _orsx_fh = -1
        printf("{txt}(tableaux written in LaTeX to {bf:%s})\n", tex)
    }

    st_local("iters", strofreal(iter))
    if (status == 1) st_local("status", "optimal")
    else if (status == 2) st_local("status", "unbounded")
    else if (status == 3) st_local("status", "infeasible")
    else st_local("status", "maxiter")
    if (status != 1) return

    /* ---------------- solution ---------------- */
    if (!engine) {
        x = J(1, n, 0)
        for (i = 1; i <= rows(basis); i++) {
            if (colmap[basis[i]] <= n) x[colmap[basis[i]]] = rhs[i]
        }
    }
    Z = c*x'
    lhs0 = (A0*x')'
    sl = abs(b0' - lhs0)
    sl = sl :* (sl :> 1e-9)

    /* basis for sensitivity (columns of Afull) */
    found = 0
    if (!engine) {
        if (!any(redund)) {
            bc = J(m, 1, 0)
            for (i = 1; i <= m; i++) bc[i] = colmap[basis[i]]
            anyart = 0
            for (i = 1; i <= m; i++) {
                if (isartf[bc[i]]) anyart = 1
            }
            if (!anyart) found = 1
        }
    }
    else {
        bc = J(0, 1, .)
        for (j = 1; j <= n; j++) {
            if (x[j] > 1e-7) bc = bc \ j
        }
        for (i = 1; i <= m; i++) {
            if (slackcol[i] > 0 & sl[i] > 1e-7) bc = bc \ slackcol[i]
        }
        if (rows(bc) == m) found = 1
    }
    if (found) {
        hassens = _orsx_sens(Afull, b, cc0, bc, n, isartf, sg, flip, tol, y, d, oinc, odec, rinc, rdec, xB)
    }
    if (!hassens) {
        oinc = J(1, n, .)
        odec = J(1, n, .)
        rinc = J(1, m, .)
        rdec = J(1, m, .)
        if (engine) {
            y = py_y
            d = py_d
        }
        else {
            y = J(1, m, .)
            d = J(1, n, .)
        }
    }

    printf("\n{res}Optimal solution\n")
    if (n <= 200) {
        S = J(n + 1, 3, "")
        S[1, .] = ("Variable", "Value", "Status")
        for (j = 1; j <= n; j++) {
            S[1 + j, .] = (vn[j], _orsx_fmt(x[j], frac), (x[j] > 1e-9 ? "basic" : "non-basic"))
        }
        _orsx_ptab(S, (0, 1, n + 1), (1))
    }
    else printf("{txt}(%g decision variables; %g are positive. Use r(x) or saving() for the full solution.)\n", n, sum(x :> 1e-9))
    printf("{txt}Optimal Z = {res}%s\n", _orsx_fmt(Z, frac))

    /* ---------------- sensitivity report ---------------- */
    if (!nosens) {
        if (hassens) {
            printf("\n{res}Sensitivity report: objective coefficients\n")
            if (n <= 200) {
                S = J(n + 1, 8, "")
                S[1, .] = ("Variable", "Final value", "Reduced cost", "Obj. coef.", "Allow. increase", "Allow. decrease", "Lower limit", "Upper limit")
                for (j = 1; j <= n; j++) {
                    S[1 + j, .] = (vn[j], _orsx_fmt(x[j], frac), _orsx_fmt(d[j], frac), _orsx_fmt(c[j], frac),
                        _orsx_inf(oinc[j], frac), _orsx_inf(odec[j], frac),
                        (odec[j] < . ? _orsx_fmt(c[j] - odec[j], frac) : "-Infinity"),
                        (oinc[j] < . ? _orsx_fmt(c[j] + oinc[j], frac) : "Infinity"))
                }
                _orsx_ptab(S, (0, 1, n + 1), (1))
            }
            else printf("{txt}(stored in r(sens_obj))\n")
            printf("{txt}Reduced cost = Cj-Zj: the change in Z per unit of a non-basic variable forced into the solution.\n")
            printf("{txt}The current basis (and solution values) stays optimal while one coefficient stays within its limits.\n")

            printf("\n{res}Sensitivity report: constraints (right-hand sides)\n")
            if (m <= 200) {
                S = J(m + 1, 9, "")
                S[1, .] = ("Constraint", "Final LHS", "Type", "Shadow price", "RHS", "Allow. increase", "Allow. decrease", "Lower limit", "Upper limit")
                for (i = 1; i <= m; i++) {
                    rel = (typ0[i] == 1 ? "<=" : (typ0[i] == 2 ? ">=" : "="))
                    S[1 + i, .] = (cn[i], _orsx_fmt(lhs0[i], frac), rel, _orsx_fmt(y[i], frac), _orsx_fmt(b0[i], frac),
                        _orsx_inf(rinc[i], frac), _orsx_inf(rdec[i], frac),
                        (rdec[i] < . ? _orsx_fmt(b0[i] - rdec[i], frac) : "-Infinity"),
                        (rinc[i] < . ? _orsx_fmt(b0[i] + rinc[i], frac) : "Infinity"))
                }
                _orsx_ptab(S, (0, 1, m + 1), (1))
            }
            else printf("{txt}(stored in r(sens_rhs))\n")
            printf("{txt}Shadow price = change in optimal Z per unit increase in the RHS; valid between the lower and upper limits.\n")
            for (i = 1; i <= rows(xB); i++) {
                if (abs(xB[i]) <= 1e-9) {
                    printf("{txt}Note: the optimal solution is degenerate; shadow prices may differ for increases and decreases.\n")
                    break
                }
            }
        }
        else {
            printf("\n{txt}Ranging is not available for this solution (degenerate, redundant rows or artificial variable at zero level).\n")
            if (engine & !missing(y)) printf("{txt}Dual values (shadow prices) reported below come from the solver.\n")
        }
    }

    /* ---------------- dual problem ---------------- */
    W = .
    if (!missing(y)) W = b0'*y'
    if (!nodual & !missing(y)) {
        ynames = J(1, m, "")
        for (i = 1; i <= m; i++) ynames[i] = "y" + strofreal(i)
        printf("\n{res}Dual problem\n")
        if (small) {
            printf("{txt}%s W = %s\n", (ismin ? "Maximize" : "Minimize"), _orsx_lin(b0', ynames, frac))
            printf("{txt}subject to\n")
            for (j = 1; j <= n; j++) {
                printf("{txt}   (%s)  %s %s %s\n", vn[j], _orsx_lin(A0[., j]', ynames, frac), (ismin ? "<=" : ">="), _orsx_fmt(c[j], frac))
            }
            for (i = 1; i <= m; i++) {
                if (typ[i] == 3) rel = "unrestricted in sign"
                else {
                    k = typ0[i]
                    if (!ismin) rel = (k == 1 ? ">= 0" : "<= 0")
                    else rel = (k == 2 ? ">= 0" : "<= 0")
                }
                printf("{txt}   %s %s   (dual of constraint %s)\n", ynames[i], rel, cn[i])
            }
        }
        else printf("{txt}(%g dual variables and %g dual constraints)\n", m, n)
        printf("\n{res}Optimal dual solution and complementary slackness\n")
        if (m <= 200) {
            S = J(m + 1, 5, "")
            S[1, .] = ("Dual var.", "Constraint", "Value (shadow price)", "Primal slack", "Slack x dual")
            for (i = 1; i <= m; i++) {
                S[1 + i, .] = (ynames[i], cn[i], _orsx_fmt(y[i], frac), _orsx_fmt(sl[i], frac), _orsx_fmt(sl[i]*y[i], frac))
            }
            _orsx_ptab(S, (0, 1, m + 1), (2))
        }
        if (n <= 200 & !missing(d)) {
            S = J(n + 1, 4, "")
            S[1, .] = ("Primal var.", "Value", "Dual surplus (Zj-Cj)", "Value x surplus")
            for (j = 1; j <= n; j++) {
                S[1 + j, .] = (vn[j], _orsx_fmt(x[j], frac), _orsx_fmt(-d[j], frac), _orsx_fmt(-x[j]*d[j], frac))
            }
            _orsx_ptab(S, (0, 1, n + 1), (1))
        }
        printf("{txt}Optimal dual objective W = {res}%s{txt};  primal Z = {res}%s{txt}", _orsx_fmt(W, frac), _orsx_fmt(Z, frac))
        if (abs(W - Z) <= 1e-6*max((1, abs(Z)))) printf("{txt}  (strong duality holds: W = Z)\n")
        else printf("\n")
    }

    if (alt) printf("{txt}Note: a non-basic variable has Cj-Zj = 0 in the optimal tableau, so ALTERNATIVE optimal solutions exist.\n")
    if (!engine) {
        for (i = 1; i <= rows(basis); i++) {
            if (abs(rhs[i]) <= tol) {
                printf("{txt}Note: basic variable %s equals zero; the optimal solution is DEGENERATE.\n", names[basis[i]])
                break
            }
        }
    }

    /* ---------------- stored results ---------------- */
    st_numscalar(st_local("zs_name"), Z)
    if (W < .) st_numscalar(st_local("ws_name"), W)
    if (n <= 11000) {
        st_matrix(st_local("xm_name"), x)
        st_matrixcolstripe(st_local("xm_name"), (J(n, 1, ""), strtoname(vn')))
        if (!missing(d)) {
            st_matrix(st_local("nm_name"), d)
            st_matrixcolstripe(st_local("nm_name"), (J(n, 1, ""), strtoname(vn')))
        }
        st_matrix(st_local("so_name"), (x', d', c', oinc', odec'))
        st_matrixrowstripe(st_local("so_name"), (J(n, 1, ""), strtoname(vn')))
        st_matrixcolstripe(st_local("so_name"), (J(5, 1, ""), ("value", "reduced", "coef", "allow_inc", "allow_dec")'))
    }
    if (m <= 11000) {
        st_matrix(st_local("sm_name"), sl)
        st_matrixcolstripe(st_local("sm_name"), (J(m, 1, ""), strtoname(cn')))
        if (!missing(y)) {
            st_matrix(st_local("dm_name"), y)
            st_matrixcolstripe(st_local("dm_name"), (J(m, 1, ""), strtoname(cn')))
        }
        st_matrix(st_local("sr_name"), (lhs0', y', b0, rinc', rdec'))
        st_matrixrowstripe(st_local("sr_name"), (J(m, 1, ""), strtoname(cn')))
        st_matrixcolstripe(st_local("sr_name"), (J(5, 1, ""), ("lhs", "shadow", "rhs", "allow_inc", "allow_dec")'))
    }
    if (!engine & rows(T) <= 11000 & cols(T) < 11000) {
        st_matrix(st_local("tm_name"), (T, rhs))
        st_matrixcolstripe(st_local("tm_name"), (J(cols(T) + 1, 1, ""), strtoname((names, "RHS")')))
    }
    st_local("alternative", strofreal(alt))

    /* results for saving() */
    _orsx_RS = J(n + m, 4, "")
    _orsx_RR = J(n + m, 8, .)
    for (j = 1; j <= n; j++) {
        _orsx_RS[j, .] = ("variable", vn[j], (x[j] > 1e-9 ? "basic" : "nonbasic"), "")
        _orsx_RR[j, .] = (x[j], d[j], c[j], oinc[j], odec[j], (odec[j] < . ? c[j] - odec[j] : .), (oinc[j] < . ? c[j] + oinc[j] : .), .)
    }
    for (i = 1; i <= m; i++) {
        rel = (typ0[i] == 1 ? "<=" : (typ0[i] == 2 ? ">=" : "="))
        _orsx_RS[n + i, .] = ("constraint", cn[i], (sl[i] <= 1e-9 ? "binding" : "not binding"), rel)
        _orsx_RR[n + i, .] = (lhs0[i], y[i], b0[i], rinc[i], rdec[i], (rdec[i] < . ? b0[i] - rdec[i] : .), (rinc[i] < . ? b0[i] + rinc[i] : .), sl[i])
    }
}

void _orsx_writedata()
{
    external string matrix _orsx_RS
    external real matrix _orsx_RR
    real scalar N, j, L
    real matrix idx
    string matrix types
    N = rows(_orsx_RS)
    st_addobs(N)
    types = J(1, 4, "")
    for (j = 1; j <= 4; j++) {
        L = max(strlen(_orsx_RS[., j]))
        if (L < 1) L = 1
        if (L > 2045) L = 2045
        types[j] = "str" + strofreal(L)
    }
    idx = st_addvar(types, ("section", "name", "status", "type"))
    st_sstore(., idx, _orsx_RS)
    idx = st_addvar("double", ("value", "dual", "coef", "allow_inc", "allow_dec", "lower", "upper", "slack"))
    st_store(., idx, _orsx_RR)
    st_varlabel("value", "solution value (variables) or LHS (constraints)")
    st_varlabel("dual", "reduced cost (variables) or shadow price (constraints)")
    st_varlabel("coef", "objective coefficient or right-hand side")
    st_varlabel("allow_inc", "allowable increase (missing = unlimited)")
    st_varlabel("allow_dec", "allowable decrease (missing = unlimited)")
    st_varlabel("lower", "lower limit of range")
    st_varlabel("upper", "upper limit of range")
    st_varlabel("slack", "slack or surplus")
}

end
