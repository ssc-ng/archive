*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Assignment problem: step-by-step Hungarian method, fast O(n^3) solver, duals and forcing penalties

program define orassign, rclass
    version 14.0
    _or_noopts `0'
    local 0 `"`s(rest)'"'
    local nost_flag = `s(nosteps)'
    local nosens_flag = `s(nosens)'
    local nodual_flag = `s(nodual)'
    syntax [varlist(numeric max=1 default=none)] [if] [in] [, COST(name) FROM(varname) TO(varname) ///
        MAX STEPs ITERate(integer 0) ENGine(string) SAVing(string) ]


    local datamode = ("`varlist'" != "")
    if `datamode' {
        if "`from'" == "" | "`to'" == "" {
            di as err "with a cost variable, {bf:from()} and {bf:to()} are required"
            exit 198
        }
        if "`cost'" != "" {
            di as err "{bf:cost()} may not be combined with a cost variable"
            exit 198
        }
        marksample touse, novarlist
        markout `touse' `from' `to', strok
        quietly count if `touse'
        if r(N) == 0 error 2000
    }
    else {
        if "`cost'" == "" {
            di as err "specify {bf:cost()}, or a cost variable with {bf:from()} and {bf:to()}"
            exit 198
        }
        if "`from'`to'" != "" | `"`if'`in'"' != "" {
            di as err "{bf:from()}, {bf:to()}, {bf:if} and {bf:in} require a cost variable"
            exit 198
        }
        confirm matrix `cost'
    }
    if "`steps'" != "" & `nost_flag' {
        di as err "options {bf:steps} and {bf:nosteps} may not be combined"
        exit 198
    }
    if `iterate' < 0 {
        di as err "{bf:iterate()} must be a non-negative integer"
        exit 198
    }
    _or_engine `engine'
    local engine `s(engine)'
    local pyfile `"`s(pyfile)'"'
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

    tempname Am Av Tc Um Vm Fm
    local am_name `Am'
    local av_name `Av'
    local tc_name `Tc'
    local um_name `Um'
    local vm_name `Vm'
    local fm_name `Fm'
    local status ""
    local iters 0
    local alternative 0
    local solver ""

    mata: _oras_main()

    if "`savefile'" != "" & inlist("`status'", "optimal", "infeasible") {
        if c(stata_version) >= 16 {
            local curfr `c(frame)'
            tempname svfr
            version 16: frame create `svfr'
            version 16: frame change `svfr'
            capture noisily mata: _oras_writedata()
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
                mata: _oras_writedata()
                save `"`savefile'"', `saverepl'
            }
            restore
        }
        di as txt `"(pair results saved to {bf:`savefile'})"'
    }

    return local status "`status'"
    return local engine "`engine'"
    return local solver "`solver'"
    return scalar iterations = `iters'
    return scalar alternative = `alternative'
    capture confirm scalar `Tc'
    if !_rc return scalar total = scalar(`Tc')
    foreach M in Am Av Um Vm Fm {
        capture confirm matrix ``M''
        if !_rc {
            if "`M'" == "Am" return matrix assign = ``M''
            if "`M'" == "Av" return matrix assignment = ``M''
            if "`M'" == "Um" return matrix u = ``M''
            if "`M'" == "Vm" return matrix v = ``M''
            if "`M'" == "Fm" return matrix forcing = ``M''
        }
    }
end

version 14.0
mata:

string scalar _oras_num(real scalar x)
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

string scalar _oras_fm(real scalar v, real scalar bigM)
{
    real scalar a, b
    string scalar sb
    if (v >= .) return(".")
    if (abs(v) < bigM/2) return(_oras_num(v))
    b = round(v/bigM)
    a = v - b*bigM
    if (abs(b) == 1) sb = (b < 0 ? "-M" : "M")
    else sb = _oras_num(b) + "M"
    if (abs(a) < 1e-9) return(sb)
    if (b > 0) return(sb + (a > 0 ? "+" : "-") + _oras_num(abs(a)))
    return(_oras_num(a) + sb)
}

void _oras_ptab(string matrix S, real matrix hr, real matrix vc)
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

void _oras_show(real matrix W, string matrix rl, string matrix cl, real scalar bigM,
    real matrix extraR, string scalar extraRname, real matrix extraC, string scalar extraCname,
    real matrix coverR, real matrix coverC, real matrix mr, string scalar title)
{
    real scalar N, i, j, hasR, hasC, hasL, nr, nc
    string matrix S
    string scalar cell
    N = rows(W)
    hasR = (length(extraR) > 0)
    hasC = (length(extraC) > 0)
    hasL = (length(coverR) > 0)
    nr = 1 + N + hasC + hasL
    nc = 1 + N + hasR + hasL
    S = J(nr, nc, "")
    for (j = 1; j <= N; j++) S[1, 1 + j] = cl[j]
    for (i = 1; i <= N; i++) {
        S[1 + i, 1] = rl[i]
        for (j = 1; j <= N; j++) {
            cell = _oras_fm(W[i, j], bigM)
            if (length(mr) > 0) {
                if (mr[i] == j) cell = "[" + cell + "]"
            }
            S[1 + i, 1 + j] = cell
        }
        if (hasR) S[1 + i, 2 + N] = _oras_fm(extraR[i], bigM)
        if (hasL) S[1 + i, nc] = (coverR[i] ? "x" : "")
    }
    if (hasR) S[1, 2 + N] = extraRname
    if (hasL) S[1, nc] = "Line"
    if (hasC) {
        S[2 + N, 1] = extraCname
        for (j = 1; j <= N; j++) S[2 + N, 1 + j] = _oras_fm(extraC[j], bigM)
    }
    if (hasL) {
        S[nr, 1] = "Line"
        for (j = 1; j <= N; j++) S[nr, 1 + j] = (coverC[j] ? "x" : "")
    }
    printf("\n{res}%s\n", title)
    _oras_ptab(S, (0, 1, 1 + N, nr), (1, 1 + N))
}

real scalar _oras_aug(real scalar i, real matrix Z, real matrix mc, real matrix seen)
{
    real scalar j, N
    N = cols(Z)
    for (j = 1; j <= N; j++) {
        if (Z[i, j] & !seen[j]) {
            seen[j] = 1
            if (mc[j] == 0) {
                mc[j] = i
                return(1)
            }
            if (_oras_aug(mc[j], Z, mc, seen)) {
                mc[j] = i
                return(1)
            }
        }
    }
    return(0)
}

real scalar _oras_match(real matrix Z, real matrix mc)
{
    real scalar i, N, sz
    real matrix seen
    N = rows(Z)
    mc = J(N, 1, 0)
    sz = 0
    for (i = 1; i <= N; i++) {
        seen = J(N, 1, 0)
        if (_oras_aug(i, Z, mc, seen)) sz++
    }
    return(sz)
}

/* shortest augmenting path (Kuhn-Munkres with potentials), O(N^3).
   Returns assigned column of each row in mr; potentials u (rows), v (cols). */
void _oras_jv(real matrix A, real matrix mr, real matrix u, real matrix v)
{
    real scalar N, i, j0, i0, delta, j1, k, INF
    real matrix uu, vv, p, way, minv, used, cur, upd, fm, uidx, nidx, free
    N = rows(A)
    INF = 1e300
    uu = J(N + 1, 1, 0)
    vv = J(N + 1, 1, 0)
    p = J(N + 1, 1, 0)
    way = J(N + 1, 1, 0)
    for (i = 1; i <= N; i++) {
        p[1] = i
        j0 = 0
        minv = J(N + 1, 1, INF)
        used = J(N + 1, 1, 0)
        while (1) {
            used[j0 + 1] = 1
            i0 = p[j0 + 1]
            free = 1 :- used[(2::(N + 1)), 1]
            cur = A[i0, .]' :- uu[i0 + 1] :- vv[(2::(N + 1)), 1]
            upd = free :& (cur :< minv[(2::(N + 1)), 1])
            minv[(2::(N + 1)), 1] = upd :* cur + (1 :- upd) :* minv[(2::(N + 1)), 1]
            way[(2::(N + 1)), 1] = upd :* j0 + (1 :- upd) :* way[(2::(N + 1)), 1]
            fm = free :* minv[(2::(N + 1)), 1] + (1 :- free) :* INF
            delta = min(fm)
            uidx = selectindex(fm :== delta)
            j1 = uidx[1]
            uidx = selectindex(used)
            uu[p[uidx, 1] :+ 1, 1] = uu[p[uidx, 1] :+ 1, 1] :+ delta
            vv[uidx, 1] = vv[uidx, 1] :- delta
            nidx = selectindex(1 :- used)
            if (rows(nidx) > 0) minv[nidx, 1] = minv[nidx, 1] :- delta
            j0 = j1
            if (p[j0 + 1] == 0) break
        }
        while (1) {
            j1 = way[j0 + 1]
            p[j0 + 1] = p[j1 + 1]
            j0 = j1
            if (j0 == 0) break
        }
    }
    mr = J(N, 1, 0)
    for (k = 1; k <= N; k++) mr[p[k + 1]] = k
    u = uu[(2::(N + 1)), 1]
    v = vv[(2::(N + 1)), 1]
}

string matrix _oras_labels(string scalar vname, string scalar touse, real matrix idx)
{
    real matrix vals, uv
    string matrix sv, us, lab
    string scalar vl
    real scalar i, k
    transmorphic scalar H
    if (st_isstrvar(vname)) {
        sv = strtrim(st_sdata(., vname, touse))
        us = uniqrows(sv)
        lab = us
    }
    else {
        vals = st_data(., vname, touse)
        uv = uniqrows(vals)
        sv = strtrim(strofreal(vals, "%21.0g"))
        us = strtrim(strofreal(uv, "%21.0g"))
        lab = us
        vl = st_varvaluelabel(vname)
        if (vl != "") {
            if (st_vlexists(vl)) {
                lab = st_vlmap(vl, uv)
                for (i = 1; i <= rows(lab); i++) {
                    if (lab[i] == "") lab[i] = us[i]
                }
            }
        }
    }
    H = asarray_create()
    for (i = 1; i <= rows(us); i++) asarray(H, us[i], i)
    idx = J(rows(sv), 1, 0)
    for (k = 1; k <= rows(sv); k++) idx[k] = asarray(H, sv[k])
    return(lab)
}

void _oras_main()
{
    external string matrix _oras_RS
    external real matrix _oras_RR
    external real matrix _orpy_ei, _orpy_ej, _orpy_ec, _orpy_dim, _orpy_arow, _orpy_status
    real matrix C0, P, W, W0, Z, Z2, A, mc, mc2, mr, markR, markC, coverR, coverC, rmin, cmin
    real matrix emptyc, emptyr, ei, ej, cv, ord, u, v, red, F, Wf, mrf, uf, vf, lst, acost
    string matrix rl, cl, S, St
    real scalar m, n, N, i, j, k, ismax, steps, maxit, mx, bigM, sz, changed, nl, kk
    real scalar iter, status, total, infeas, alt, tol, pmax, datamode, engine, nost, forced
    real scalar autosz, small, rc, nosens, tf, dof
    string scalar pyfile

    tol = 1e-9
    datamode = (st_local("varlist") != "")
    ismax = (st_local("max") != "")
    nost = (st_local("nost_flag") == "1")
    forced = (st_local("steps") != "")
    engine = (st_local("engine") == "python")
    pyfile = st_local("pyfile")
    nosens = (st_local("nosens_flag") == "1")
    maxit = strtoreal(st_local("iterate"))
    emptyc = J(0, 1, .)
    emptyr = J(1, 0, .)

    /* ---------------- input ---------------- */
    if (datamode) {
        rl = _oras_labels(st_local("from"), st_local("touse"), ei)
        cl = _oras_labels(st_local("to"), st_local("touse"), ej)'
        m = rows(rl)
        n = cols(cl)
        cv = st_data(., st_local("varlist"), st_local("touse"))
        ord = order((ei, ej), (1, 2))
        for (k = 2; k <= rows(ord); k++) {
            if (ei[ord[k]] == ei[ord[k - 1]] & ej[ord[k]] == ej[ord[k - 1]]) {
                errprintf("pair %s -> %s appears more than once\n", rl[ei[ord[k]]], cl[ej[ord[k]]])
                exit(459)
            }
        }
        lst = (cv :< .)
        ei = select(ei, lst)
        ej = select(ej, lst)
        cv = select(cv, lst)
    }
    else {
        C0 = st_matrix(st_local("cost"))
        m = rows(C0)
        n = cols(C0)
        St = st_matrixrowstripe(st_local("cost"))
        rl = St[., 2]
        for (i = 1; i <= m; i++) {
            if (regexm(rl[i], "^r[0-9]+$")) rl[i] = "A" + strofreal(i)
        }
        St = st_matrixcolstripe(st_local("cost"))
        cl = St[., 2]'
        for (j = 1; j <= n; j++) {
            if (regexm(cl[j], "^c[0-9]+$")) cl[j] = "J" + strofreal(j)
        }
        ei = J(0, 1, .)
        ej = J(0, 1, .)
        cv = J(0, 1, .)
        for (i = 1; i <= m; i++) {
            lst = selectindex(C0[i, .] :< .)
            if (cols(lst) > 0) {
                ei = ei \ J(cols(lst), 1, i)
                ej = ej \ lst'
                cv = cv \ C0[i, lst]'
            }
        }
    }
    if (rows(cv) == 0) {
        errprintf("all assignments are prohibited\n")
        exit(498)
    }
    mx = max(abs(cv))
    pmax = max(cv)
    bigM = 1000*(mx + 1)
    N = max((m, n))
    small = (N <= 15)
    autosz = (N <= 8)
    steps = (nost ? 0 : ((forced | strtoreal(st_local("iterate")) > 0) ? 1 : autosz))
    if (maxit == 0) maxit = max((100, N*N))
    iter = 0
    status = 0
    alt = 0
    infeas = 0
    total = 0
    u = J(0, 1, .)
    v = J(0, 1, .)
    F = J(0, 0, .)

    printf("\n{res}Assignment problem (%s)\n", (ismax ? "maximization" : "minimization"))
    printf("{txt}%g rows (agents) x %g columns (jobs); %g permitted pairs\n", m, n, rows(cv))

    /* ================= Python engine ================= */
    if (engine) {
        printf("{txt}Solving with the Python engine (SciPy linear_sum_assignment) ...\n")
        _orpy_ei = ei
        _orpy_ej = ej
        _orpy_ec = (ismax ? -cv : cv)
        _orpy_dim = (m, n)
        _orpy_arow = J(m, 1, .)
        _orpy_status = J(1, 1, 5)
        rc = _stata("python script " + char(34) + pyfile + char(34) + ", args(assign)")
        if (rc) {
            errprintf("the Python engine failed (return code %g)\n", rc)
            exit(rc)
        }
        status = _orpy_status[1, 1]
        if (status == 5) {
            errprintf("the Python engine could not run; check {cmd:orstata, checkpython}\n")
            exit(198)
        }
        if (status == 3) {
            printf("\n{res}Conclusion: no complete assignment avoids the prohibited pairs (the problem is infeasible).\n")
            st_local("status", "infeasible")
            return
        }
        mr = _orpy_arow
        st_local("solver", "scipy")
        P = J(0, 0, .)
        /* pair results */
        _oras_RS = rl[ei, 1], cl[1, ej']'
        _oras_RR = J(rows(ei), 4, .)
        for (k = 1; k <= rows(ei); k++) _oras_RR[k, .] = (cv[k], (mr[ei[k]] == ej[k]), ., .)
        acost = J(m, 1, .)
        for (k = 1; k <= rows(ei); k++) {
            if (mr[ei[k]] == ej[k]) {
                total = total + cv[k]
                acost[ei[k]] = cv[k]
            }
        }
        status = 1
    }
    /* ================= Mata engine ================= */
    else {
        P = J(N, N, 0)
        P[(1::m), (1..n)] = J(m, n, 1)
        C0 = J(N, N, 0)
        for (k = 1; k <= rows(ei); k++) {
            if (!P[ei[k], ej[k]]) {
                errprintf("pair %s -> %s appears more than once\n", rl[ei[k]], cl[ej[k]])
                exit(459)
            }
            P[ei[k], ej[k]] = 0
            C0[ei[k], ej[k]] = cv[k]
        }
        W = J(N, N, 0)
        for (i = 1; i <= N; i++) {
            for (j = 1; j <= N; j++) {
                if (P[i, j]) W[i, j] = bigM
                else if (i <= m & j <= n) W[i, j] = (ismax ? pmax - C0[i, j] : C0[i, j])
            }
        }
        if (m < n) {
            for (i = m + 1; i <= n; i++) rl = rl \ ("Dummy" + (n - m > 1 ? strofreal(i - m) : ""))
        }
        else if (n < m) {
            for (j = n + 1; j <= m; j++) cl = cl, ("Dummy" + (m - n > 1 ? strofreal(j - n) : ""))
        }
        if (small | steps) {
            _oras_show(C0 + P*bigM, rl, cl, bigM, emptyc, "", emptyr, "", emptyc, emptyc, emptyc, "Original matrix")
            if (sum(P[(1::m), (1..n)]) > 0) printf("{txt}M marks a prohibited assignment (penalized with a very large value M).\n")
        }
        if (ismax) printf("{txt}Maximization: every element is subtracted from the largest element (%s) to give an opportunity-loss matrix.\n",
            _oras_num(pmax))
        if (m != n) printf("{txt}The matrix is unbalanced (%g rows, %g columns): %g dummy %s of zeros added.\n", m, n, abs(m - n),
            (m < n ? "row(s)" : "column(s)"))
        if ((small | steps) & (ismax | m != n)) _oras_show(W, rl, cl, bigM, emptyc, "", emptyr, "", emptyc, emptyc, emptyc, "Working matrix")
        W0 = W

        if (steps | (small & !nost)) {
            /* ---------- Hungarian method, step by step ---------- */
            st_local("solver", "hungarian")
            if (!steps) printf("{txt}(intermediate matrices are not shown for a problem of this size; add {bf:steps} to show every step, or {bf:iterate(#)} to show the first # adjustments)\n")
            rmin = rowmin(W)
            if (steps) _oras_show(W, rl, cl, bigM, rmin, "Row min", emptyr, "", emptyc, emptyc, emptyc,
                "Step 1: row reduction (subtract each row's minimum)")
            W = W :- rmin
            cmin = colmin(W)
            if (steps) _oras_show(W, rl, cl, bigM, emptyc, "", cmin, "Col min", emptyc, emptyc, emptyc,
                "Step 2: column reduction (subtract each column's minimum)")
            W = W :- cmin
            W = W :* (abs(W) :> 1e-10)
            u = rmin
            v = cmin'
            while (1) {
                Z = (abs(W) :<= tol)
                sz = _oras_match(Z, mc)
                mr = J(N, 1, 0)
                for (j = 1; j <= N; j++) {
                    if (mc[j]) mr[mc[j]] = j
                }
                markR = (mr :== 0)
                markC = J(N, 1, 0)
                changed = 1
                while (changed) {
                    changed = 0
                    for (i = 1; i <= N; i++) {
                        if (markR[i]) {
                            for (j = 1; j <= N; j++) {
                                if (Z[i, j] & !markC[j]) {
                                    markC[j] = 1
                                    changed = 1
                                }
                            }
                        }
                    }
                    for (j = 1; j <= N; j++) {
                        if (markC[j] & mc[j]) {
                            if (!markR[mc[j]]) {
                                markR[mc[j]] = 1
                                changed = 1
                            }
                        }
                    }
                }
                coverR = 1 :- markR
                coverC = markC
                nl = sum(coverR) + sum(coverC)
                if (steps) {
                    _oras_show(W, rl, cl, bigM, emptyc, "", emptyr, "", coverR, coverC, emptyc,
                        "Step 3" + (iter > 0 ? " (repeat " + strofreal(iter) + ")" : "") + ": cover all zeros with the minimum number of lines")
                    printf("{txt}Minimum number of lines = %g; order of matrix = %g.\n", nl, N)
                }
                if (sz == N) {
                    if (steps) printf("{txt}Number of lines equals the order of the matrix: an optimal assignment exists among the zeros.\n")
                    status = 1
                    break
                }
                if (iter >= maxit) {
                    status = 4
                    printf("\n{res}Stopped after %g adjustment(s), as set by iterate(); the matrix above is not yet optimal. Raise or remove iterate() to continue.\n", maxit)
                    break
                }
                kk = .
                for (i = 1; i <= N; i++) {
                    if (coverR[i]) continue
                    for (j = 1; j <= N; j++) {
                        if (!coverC[j] & W[i, j] < kk) kk = W[i, j]
                    }
                }
                if (steps) {
                    printf("{txt}Lines < order of matrix. Step 4: smallest uncovered element = {res}%s{txt}.\n", _oras_fm(kk, bigM))
                    printf("{txt}Subtract it from every uncovered element, add it to elements at line intersections, leave other covered elements unchanged.\n")
                }
                for (i = 1; i <= N; i++) {
                    for (j = 1; j <= N; j++) {
                        if (!coverR[i] & !coverC[j]) W[i, j] = W[i, j] - kk
                        else if (coverR[i] & coverC[j]) W[i, j] = W[i, j] + kk
                    }
                }
                u = u + (1 :- coverR)*kk
                v = v - coverC*kk
                W = W :* (abs(W) :> 1e-10)
                iter++
            }
            if (status == 1) {
                for (i = 1; i <= N; i++) {
                    Z2 = Z
                    Z2[i, mr[i]] = 0
                    if (_oras_match(Z2, mc2) == N) {
                        alt = 1
                        break
                    }
                }
                _oras_show(W, rl, cl, bigM, emptyc, "", emptyr, "", emptyc, emptyc, mr, "Final reduced matrix (assigned zeros in [ ])")
            }
        }
        else {
            /* ---------- fast shortest augmenting path ---------- */
            st_local("solver", "jv")
            printf("{txt}Solving with the shortest-augmenting-path (Kuhn-Munkres) algorithm ...\n")
            if (!nost) printf("{txt}(the Hungarian steps are not shown for a problem of this size; add {bf:steps} or {bf:iterate(#)} to show them)\n")
            _oras_jv(W, mr, u, v)
            status = 1
            red = W - u*J(1, N, 1) - J(N, 1, 1)*v'
            Z = (abs(red) :<= 1e-9)
            if (N <= 50) {
                for (i = 1; i <= N; i++) {
                    Z2 = Z
                    Z2[i, mr[i]] = 0
                    if (_oras_match(Z2, mc2) == N) {
                        alt = 1
                        break
                    }
                }
            }
        }

        if (status == 1) {
            for (i = 1; i <= m; i++) {
                if (mr[i] <= n) {
                    if (P[i, mr[i]]) infeas = 1
                    else total = total + C0[i, mr[i]]
                }
            }
            red = W0 - u*J(1, N, 1) - J(N, 1, 1)*v'
            red = red :* (abs(red) :> 1e-9)
            /* forcing penalties: extra cost if a pair is made compulsory */
            dof = (!nosens & N <= 15)
            if (dof) {
                F = J(N, N, .)
                tf = sum(diagonal(W0[., mr]))
                for (i = 1; i <= N; i++) {
                    for (j = 1; j <= N; j++) {
                        if (P[i, j]) continue
                        if (mr[i] == j) {
                            F[i, j] = 0
                            continue
                        }
                        Wf = W0
                        Wf[i, .] = J(1, N, bigM*N)
                        Wf[., j] = J(N, 1, bigM*N)
                        Wf[i, j] = W0[i, j]
                        _oras_jv(Wf, mrf, uf, vf)
                        F[i, j] = sum(diagonal(Wf[., mrf])) - tf
                        if (F[i, j] >= bigM/2) F[i, j] = .
                    }
                }
                F = F :* (abs(F) :> 1e-9)
            }
            _oras_RS = rl[ei, 1], cl[1, ej']'
            _oras_RR = J(rows(ei), 4, .)
            for (k = 1; k <= rows(ei); k++) {
                _oras_RR[k, .] = (cv[k], (mr[ei[k]] == ej[k]), red[ei[k], ej[k]], (dof ? F[ei[k], ej[k]] : .))
            }
        }
    }

    /* ================= report ================= */
    if (status == 1) {
        printf("\n{res}Optimal assignment\n")
        if (N <= 200) {
            S = J(N + 1, 3, "")
            S[1, .] = ("Row", "Assigned to", (ismax ? "Profit" : "Cost"))
            k = 1
            for (i = 1; i <= rows(mr); i++) {
                if (mr[i] > 0) {
                    k++
                    if (engine) S[k, .] = (rl[i], cl[mr[i]], _oras_num(acost[i]))
                    else if (i <= m & mr[i] <= n) S[k, .] = (rl[i], cl[mr[i]], (P[i, mr[i]] ? "M" : _oras_num(C0[i, mr[i]])))
                    else if (i <= m) S[k, .] = (rl[i], (engine ? "(none)" : cl[mr[i]]), "-")
                    else S[k, .] = ((engine ? "(none)" : rl[i]), cl[mr[i]], "-")
                }
            }
            S = S[(1::k), .]
            _oras_ptab(S, (0, 1, k), (1))
        }
        else printf("{txt}(%g assignments; use r(assignment) or saving() for the full list)\n", min((m, n)))
        printf("{txt}Optimal total %s = {res}%s\n", (ismax ? "profit" : "cost"), _oras_num(total))
        if (m != n) printf("{txt}Rows or columns paired with a Dummy are left unassigned.\n")
        if (alt) printf("{txt}Note: another set of independent zeros exists, so ALTERNATIVE optimal assignments exist.\n")
        if (infeas) {
            printf("\n{res}Conclusion: a prohibited pair had to be used, so no feasible assignment avoids the prohibited cells (infeasible).\n")
            status = 3
        }
        if (!engine & !nosens) {
            printf("\n{res}Dual values (%s terms)\n", (ismax ? "opportunity-loss" : "cost"))
            if (N <= 40) {
                S = J(2*N + 1, 3, "")
                S[1, .] = ("Row/column", "Type", "Dual value")
                for (i = 1; i <= N; i++) S[1 + i, .] = (rl[i], "row u(i)", _oras_num(u[i]))
                for (j = 1; j <= N; j++) S[1 + N + j, .] = (cl[j], "column v(j)", _oras_num(v[j]))
                _oras_ptab(S, (0, 1, 1 + N, 2*N + 1), (1))
            }
            else printf("{txt}(stored in r(u) and r(v))\n")
            printf("{txt}u(i) + v(j) <= working cost of every pair, with equality for assigned pairs; sum of duals = %s.\n",
                _oras_num(sum(u) + sum(v)))
            if (rows(F) > 0) {
                S = J(N + 1, N + 1, "")
                for (j = 1; j <= N; j++) S[1, 1 + j] = cl[j]
                for (i = 1; i <= N; i++) {
                    S[1 + i, 1] = rl[i]
                    for (j = 1; j <= N; j++) S[1 + i, 1 + j] = (F[i, j] >= . ? "M" : _oras_num(F[i, j]))
                }
                printf("\n{res}Forcing penalties: %s if a pair is made compulsory\n", (ismax ? "profit lost" : "extra cost"))
                _oras_ptab(S, (0, 1, N + 1), (1))
                printf("{txt}0 = pair in the optimal assignment (or a tied alternative); M = infeasible or prohibited.\n")
            }
        }
    }

    st_local("iters", strofreal(iter))
    st_local("alternative", strofreal(alt))
    st_local("status", (status == 1 ? "optimal" : (status == 3 ? "infeasible" : "maxiter")))
    if (status == 1 | status == 3) {
        st_numscalar(st_local("tc_name"), total)
        if (rows(mr) <= 11000) {
            st_matrix(st_local("av_name"), mr)
            st_matrixrowstripe(st_local("av_name"), (J(rows(mr), 1, ""), strtoname(rl[(1::rows(mr)), 1])))
        }
        if (!engine & N <= 800) {
            A = J(N, N, 0)
            for (i = 1; i <= N; i++) A[i, mr[i]] = 1
            st_matrix(st_local("am_name"), A)
            st_matrixrowstripe(st_local("am_name"), (J(N, 1, ""), strtoname(rl)))
            st_matrixcolstripe(st_local("am_name"), (J(N, 1, ""), strtoname(cl')))
        }
        if (rows(u) > 0 & N <= 11000) {
            st_matrix(st_local("um_name"), u)
            st_matrixrowstripe(st_local("um_name"), (J(N, 1, ""), strtoname(rl)))
            st_matrix(st_local("vm_name"), v')
            st_matrixcolstripe(st_local("vm_name"), (J(N, 1, ""), strtoname(cl')))
        }
        if (rows(F) > 0) {
            st_matrix(st_local("fm_name"), F)
            st_matrixrowstripe(st_local("fm_name"), (J(N, 1, ""), strtoname(rl)))
            st_matrixcolstripe(st_local("fm_name"), (J(N, 1, ""), strtoname(cl')))
        }
    }
}

void _oras_writedata()
{
    external string matrix _oras_RS
    external real matrix _oras_RR
    real scalar N, j, L
    real matrix idx
    string matrix types
    N = rows(_oras_RS)
    st_addobs(N)
    types = J(1, 2, "")
    for (j = 1; j <= 2; j++) {
        L = max(strlen(_oras_RS[., j]))
        if (L < 1) L = 1
        if (L > 2045) L = 2045
        types[j] = "str" + strofreal(L)
    }
    idx = st_addvar(types, ("row", "column"))
    st_sstore(., idx, _oras_RS)
    idx = st_addvar("double", ("cost", "assigned", "reduced", "forcing"))
    st_store(., idx, _oras_RR)
    st_varlabel("cost", "cost (or profit) of the pair")
    st_varlabel("assigned", "1 if the pair is in the optimal assignment")
    st_varlabel("reduced", "reduced cost in working terms (missing with the Python engine)")
    st_varlabel("forcing", "extra cost (profit lost) if the pair were compulsory")
}

end
