*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Transportation problem: NWC, LCM and VAM starting solutions, MODI optimization, duals and cost ranging

program define ortransport, rclass
    version 14.0
    _or_noopts `0'
    local 0 `"`s(rest)'"'
    local nost_flag = `s(nosteps)'
    local nosens_flag = `s(nosens)'
    local nodual_flag = `s(nodual)'
    syntax [varlist(numeric max=1 default=none)] [if] [in] [, COST(name) SUPply(string) DEMand(string) ///
        FROM(varname) TO(varname) METHod(string) MAX STEPs ITERate(integer 0) ENGine(string) ///
        TOLerance(real 1e-9) SAVing(string) ]


    local datamode = ("`varlist'" != "")
    if `datamode' {
        if "`from'" == "" | "`to'" == "" | "`supply'" == "" | "`demand'" == "" {
            di as err "with a cost variable, {bf:from()}, {bf:to()}, {bf:supply()} and {bf:demand()} are required"
            exit 198
        }
        if "`cost'" != "" {
            di as err "{bf:cost()} may not be combined with a cost variable"
            exit 198
        }
        confirm numeric variable `supply' `demand'
        marksample touse, novarlist
        markout `touse' `from' `to', strok
        quietly count if `touse'
        if r(N) == 0 error 2000
    }
    else {
        if "`cost'" == "" | "`supply'" == "" | "`demand'" == "" {
            di as err "specify {bf:cost()}, {bf:supply()} and {bf:demand()} matrices, or a cost variable with {bf:from()} and {bf:to()}"
            exit 198
        }
        if "`from'`to'" != "" | `"`if'`in'"' != "" {
            di as err "{bf:from()}, {bf:to()}, {bf:if} and {bf:in} require a cost variable"
            exit 198
        }
        confirm matrix `cost'
        confirm matrix `supply'
        confirm matrix `demand'
    }
    if "`steps'" != "" & `nost_flag' {
        di as err "options {bf:steps} and {bf:nosteps} may not be combined"
        exit 198
    }
    local method = lower(trim("`method'"))
    if "`method'" == "" local method "auto"
    if inlist("`method'", "nwc", "northwest", "nwcr", "north-west") local method "nwc"
    else if inlist("`method'", "lcm", "leastcost", "least-cost", "mmm", "matrixminimum") local method "lcm"
    else if inlist("`method'", "vam", "vogel") local method "vam"
    else if "`method'" != "auto" {
        di as err "{bf:method()} must be {bf:auto}, {bf:nwc}, {bf:lcm} or {bf:vam}"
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

    tempname Xm Um Vm Tc Ic
    local xm_name `Xm'
    local um_name `Um'
    local vm_name `Vm'
    local tc_name `Tc'
    local ic_name `Ic'
    local status ""
    local iters 0
    local alternative 0
    local nroutes 0

    mata: _ortr_main()

    if "`savefile'" != "" & inlist("`status'", "optimal", "infeasible") {
        if c(stata_version) >= 16 {
            local curfr `c(frame)'
            tempname svfr
            version 16: frame create `svfr'
            version 16: frame change `svfr'
            capture noisily mata: _ortr_writedata()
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
                mata: _ortr_writedata()
                save `"`savefile'"', `saverepl'
            }
            restore
        }
        di as txt `"(route results saved to {bf:`savefile'})"'
    }

    return local status "`status'"
    return local method "`method'"
    return local engine "`engine'"
    return scalar iterations = `iters'
    return scalar alternative = `alternative'
    return scalar routes_used = `nroutes'
    capture confirm scalar `Ic'
    if !_rc return scalar initial = scalar(`Ic')
    capture confirm scalar `Tc'
    if !_rc return scalar total = scalar(`Tc')
    foreach M in Xm Um Vm {
        capture confirm matrix ``M''
        if !_rc {
            if "`M'" == "Xm" return matrix X = ``M''
            if "`M'" == "Um" return matrix u = ``M''
            if "`M'" == "Vm" return matrix v = ``M''
        }
    }
end

version 14.0
mata:

string scalar _ortr_num(real scalar x)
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

string scalar _ortr_fm(real scalar v, real scalar bigM)
{
    real scalar a, b
    string scalar sb
    if (v >= .) return("Infinity")
    if (abs(v) < bigM/2) return(_ortr_num(v))
    b = round(v/bigM)
    a = v - b*bigM
    if (abs(b) == 1) sb = (b < 0 ? "-M" : "M")
    else sb = _ortr_num(b) + "M"
    if (abs(a) < 1e-9) return(sb)
    if (b > 0) return(sb + (a > 0 ? "+" : "-") + _ortr_num(abs(a)))
    return(_ortr_num(a) + sb)
}

void _ortr_ptab(string matrix S, real matrix hr, real matrix vc)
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

real scalar _ortr_find(real matrix par, real scalar x)
{
    real scalar y
    y = x
    while (par[y] != y) y = par[y]
    return(y)
}

string scalar _ortr_cstr(real matrix C0, real matrix P, real scalar i, real scalar j)
{
    if (P[i, j]) return("M")
    return(_ortr_num(C0[i, j]))
}

void _ortr_showalloc(real matrix X, real matrix B, real matrix C0, real matrix P,
    string matrix rl, string matrix cl, real matrix s, real matrix d,
    real matrix u, real matrix v, real scalar showuv, real scalar f,
    real scalar bigM, string scalar title)
{
    real scalar m, n, i, j, nr, ncl
    string matrix S
    string scalar cell
    m = rows(X)
    n = cols(X)
    nr = 2 + m + showuv
    ncl = 2 + n + showuv
    S = J(nr, ncl, "")
    S[1, 1] = "From/To"
    for (j = 1; j <= n; j++) S[1, 1 + j] = cl[j]
    S[1, 2 + n] = "Supply"
    if (showuv) S[1, ncl] = "u(i)"
    for (i = 1; i <= m; i++) {
        S[1 + i, 1] = rl[i]
        for (j = 1; j <= n; j++) {
            cell = _ortr_cstr(C0, P, i, j)
            if (B[i, j]) cell = cell + " [" + _ortr_num(X[i, j]) + "]"
            S[1 + i, 1 + j] = cell
        }
        S[1 + i, 2 + n] = _ortr_num(s[i])
        if (showuv) S[1 + i, ncl] = _ortr_fm(f*u[i], bigM)
    }
    S[2 + m, 1] = "Demand"
    for (j = 1; j <= n; j++) S[2 + m, 1 + j] = _ortr_num(d[j])
    S[2 + m, 2 + n] = _ortr_num(sum(s))
    if (showuv) {
        S[nr, 1] = "v(j)"
        for (j = 1; j <= n; j++) S[nr, 1 + j] = _ortr_fm(f*v[j], bigM)
    }
    printf("\n{res}%s\n", title)
    if (showuv) _ortr_ptab(S, (0, 1, 1 + m, 2 + m, nr), (1, 1 + n, 2 + n))
    else _ortr_ptab(S, (0, 1, 1 + m, 2 + m), (1, 1 + n))
    printf("{txt}Cells show unit %s; allocations of basic cells are in [ ].\n", (f == -1 ? "profit" : "cost"))
}

/* spanning tree of basic cells: BFS from row 1, potentials u and v */
real scalar _ortr_tree(real matrix BI, real matrix BJ, real matrix Cw, real scalar m, real scalar n,
    real matrix u, real matrix v, real matrix par, real matrix pedge, real matrix depth, real matrix bfs)
{
    real scalar E, N, k, node, nb, head, tail, e, cost
    real matrix src, dst, eid, ord, cnt, ptr
    E = rows(BI)
    N = m + n
    src = BI \ (BJ :+ m)
    dst = (BJ :+ m) \ BI
    eid = (1::E) \ (1::E)
    ord = order(src, 1)
    src = src[ord, 1]
    dst = dst[ord, 1]
    eid = eid[ord, 1]
    cnt = J(N, 1, 0)
    for (k = 1; k <= 2*E; k++) cnt[src[k]] = cnt[src[k]] + 1
    ptr = J(N + 1, 1, 1)
    for (node = 1; node <= N; node++) ptr[node + 1] = ptr[node] + cnt[node]
    par = J(N, 1, 0)
    pedge = J(N, 1, 0)
    depth = J(N, 1, -1)
    u = J(m, 1, 0)
    v = J(n, 1, 0)
    bfs = J(N, 1, 0)
    bfs[1] = 1
    depth[1] = 0
    head = 1
    tail = 1
    while (head <= tail) {
        node = bfs[head]
        head++
        for (k = ptr[node]; k < ptr[node + 1]; k++) {
            nb = dst[k]
            if (depth[nb] < 0) {
                depth[nb] = depth[node] + 1
                par[nb] = node
                e = eid[k]
                pedge[nb] = e
                tail++
                bfs[tail] = nb
                cost = Cw[BI[e], BJ[e]]
                if (nb > m) v[nb - m] = cost - u[node]
                else u[nb] = cost - v[node - m]
            }
        }
    }
    return(tail)
}

/* closed loop for entering cell (i0, j0): rows (i, j, sign, edge id) */
real matrix _ortr_cycle(real scalar i0, real scalar j0, real scalar m, real matrix par,
    real matrix pedge, real matrix depth, real matrix BI, real matrix BJ)
{
    real scalar a, b, k, sgn, e
    real matrix pa, pb, seq, L
    a = i0
    b = m + j0
    pa = J(0, 1, .)
    pb = J(0, 1, .)
    while (depth[a] > depth[b]) {
        pa = pa \ pedge[a]
        a = par[a]
    }
    while (depth[b] > depth[a]) {
        pb = pb \ pedge[b]
        b = par[b]
    }
    while (a != b) {
        pa = pa \ pedge[a]
        a = par[a]
        pb = pb \ pedge[b]
        b = par[b]
    }
    seq = pb
    if (rows(pa) > 0) seq = seq \ pa[(rows(pa)::1), 1]
    L = (i0, j0, 1, 0)
    sgn = -1
    for (k = 1; k <= rows(seq); k++) {
        e = seq[k]
        L = L \ (BI[e], BJ[e], sgn, e)
        sgn = -sgn
    }
    return(L)
}

string matrix _ortr_labels(string scalar vname, string scalar touse, real matrix idx)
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

void _ortr_main()
{
    external string matrix _ortr_RS
    external real matrix _ortr_RR
    external real matrix _orpy_ei, _orpy_ej, _orpy_ec, _orpy_sup, _orpy_dem
    external real matrix _orpy_flow, _orpy_u, _orpy_v, _orpy_status
    real matrix C0, Cw, P, X, B, D, L, s, d, ss, dd, rdone, cdone, u, v, par, rp, cpen
    real matrix BI, BJ, pedge, depth, bfs, ei, ej, ec, sv, dv, cv, Wopen, m1, m2, W2, mask
    real matrix comp, compR, compC, vals, sz, tin, nextp, inS, inR, inC, Mm, Mp, aInc, aDec
    real matrix ord, flows, srt, lst, isdum
    string matrix rl, cl, S, St
    real scalar m, n, i, j, k, e, tol, ismax, method, steps, maxit, f, bigM, mx, ts, td
    real scalar q, bi, bj, bc, bq, step, nor, noc, best, bmin, btype, bidx
    real scalar nb, ri, rj, iter, status, emin, ei0, ej0, theta, li, lj, le, alt
    real scalar total, initial, infeas, dummy, datamode, engine, nost, forced, autosz, small
    real scalar BIG, N, ok, ch, nused, mn, node, p, nosens, dorange, rc, kk
    string scalar line, pyfile, mname

    tol = strtoreal(st_local("tolerance"))
    BIG = 1e300
    datamode = (st_local("varlist") != "")
    ismax = (st_local("max") != "")
    f = (ismax ? -1 : 1)
    nost = (st_local("nost_flag") == "1")
    forced = (st_local("steps") != "")
    engine = (st_local("engine") == "python")
    pyfile = st_local("pyfile")
    nosens = (st_local("nosens_flag") == "1")
    maxit = strtoreal(st_local("iterate"))

    /* ---------------- input ---------------- */
    if (datamode) {
        rl = _ortr_labels(st_local("from"), st_local("touse"), ei)
        cl = _ortr_labels(st_local("to"), st_local("touse"), ej)'
        m = rows(rl)
        n = cols(cl)
        cv = st_data(., st_local("varlist"), st_local("touse"))
        sv = st_data(., st_local("supply"), st_local("touse"))
        dv = st_data(., st_local("demand"), st_local("touse"))
        s = J(m, 1, .)
        d = J(n, 1, .)
        for (k = 1; k <= rows(cv); k++) {
            if (sv[k] < .) {
                if (s[ei[k]] >= .) s[ei[k]] = sv[k]
                else if (abs(s[ei[k]] - sv[k]) > 1e-9*max((1, abs(sv[k])))) {
                    errprintf("supply() is not constant within origin %s\n", rl[ei[k]])
                    exit(459)
                }
            }
            if (dv[k] < .) {
                if (d[ej[k]] >= .) d[ej[k]] = dv[k]
                else if (abs(d[ej[k]] - dv[k]) > 1e-9*max((1, abs(dv[k])))) {
                    errprintf("demand() is not constant within destination %s\n", cl[ej[k]])
                    exit(459)
                }
            }
        }
        if (missing(s) | missing(d)) {
            errprintf("every origin needs a supply and every destination a demand\n")
            exit(416)
        }
        ord = order((ei, ej), (1, 2))
        for (k = 2; k <= rows(ord); k++) {
            if (ei[ord[k]] == ei[ord[k - 1]] & ej[ord[k]] == ej[ord[k - 1]]) {
                errprintf("route %s -> %s appears more than once\n", rl[ei[ord[k]]], cl[ej[ord[k]]])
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
        s = st_matrix(st_local("supply"))
        d = st_matrix(st_local("demand"))
        if ((rows(s) > 1 & cols(s) > 1) | (rows(d) > 1 & cols(d) > 1)) {
            errprintf("supply() and demand() must be vectors\n")
            exit(503)
        }
        s = vec(s)
        d = vec(d)
        m = rows(C0)
        n = cols(C0)
        if (rows(s) != m) {
            errprintf("supply() has %g elements but cost() has %g rows\n", rows(s), m)
            exit(503)
        }
        if (rows(d) != n) {
            errprintf("demand() has %g elements but cost() has %g columns\n", rows(d), n)
            exit(503)
        }
        if (missing(s) | missing(d)) {
            errprintf("supply() and demand() may not contain missing values\n")
            exit(504)
        }
        St = st_matrixrowstripe(st_local("cost"))
        rl = St[., 2]
        for (i = 1; i <= m; i++) {
            if (regexm(rl[i], "^r[0-9]+$")) rl[i] = "S" + strofreal(i)
        }
        St = st_matrixcolstripe(st_local("cost"))
        cl = St[., 2]'
        for (j = 1; j <= n; j++) {
            if (regexm(cl[j], "^c[0-9]+$")) cl[j] = "D" + strofreal(j)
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
    if (any(s :< 0) | any(d :< 0)) {
        errprintf("supplies and demands must be non-negative\n")
        exit(411)
    }
    if (rows(cv) == 0) {
        errprintf("all routes are prohibited\n")
        exit(498)
    }

    mx = max(abs(cv))
    bigM = 1000*(mx + 1)
    small = (m <= 15 & n <= 15)
    autosz = (m <= 10 & n <= 10)
    steps = (nost ? 0 : ((forced | strtoreal(st_local("iterate")) > 0) ? 1 : autosz))
    line = st_local("method")
    if (line == "auto") {
        if (m*n <= 250000) line = "vam"
        else line = "lcm"
        st_local("method", line)
    }
    method = (line == "nwc" ? 1 : (line == "lcm" ? 2 : 3))
    mname = strupper(line)

    printf("\n{res}Transportation problem (%s total %s)\n", (ismax ? "maximize" : "minimize"), (ismax ? "profit" : "cost"))
    printf("{txt}%g sources, %g destinations, %g permitted routes; total supply %s, total demand %s\n",
        m, n, rows(cv), _ortr_num(sum(s)), _ortr_num(sum(d)))

    /* balance */
    ts = sum(s)
    td = sum(d)
    dummy = 0
    if (ts > td + tol) {
        d = d \ (ts - td)
        cl = cl, "Dummy"
        n++
        dummy = 2
        ei = ei \ (1::m)
        ej = ej \ J(m, 1, n)
        cv = cv \ J(m, 1, 0)
        printf("{txt}Total supply exceeds total demand by %s: a dummy destination with zero cost is added.\n", _ortr_num(ts - td))
    }
    else if (td > ts + tol) {
        s = s \ (td - ts)
        rl = rl \ "Dummy"
        m++
        dummy = 1
        ei = ei \ J(n, 1, m)
        ej = ej \ (1::n)
        cv = cv \ J(n, 1, 0)
        printf("{txt}Total demand exceeds total supply by %s: a dummy source with zero cost is added.\n", _ortr_num(td - ts))
    }
    else printf("{txt}The problem is balanced.\n")
    isdum = (dummy == 2 ? (ej :== n) : (dummy == 1 ? (ei :== m) : J(rows(ei), 1, 0)))

    iter = 0
    status = 0
    alt = 0
    dorange = 0
    X = J(0, 0, .)
    initial = .
    infeas = 0
    total = 0
    nused = 0
    if (maxit == 0) maxit = max((1000, 50*(m + n)))

    /* ================= Python engine ================= */
    if (engine) {
        printf("{txt}Solving with the Python engine (HiGHS) ...\n")
        _orpy_ei = ei
        _orpy_ej = ej
        _orpy_ec = f*cv
        _orpy_sup = s
        _orpy_dem = d
        _orpy_flow = J(rows(ei), 1, .)
        _orpy_u = J(m, 1, .)
        _orpy_v = J(n, 1, .)
        _orpy_status = J(1, 1, 5)
        rc = _stata("python script " + char(34) + pyfile + char(34) + ", args(transport)")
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
            printf("\n{res}Conclusion: no feasible schedule exists with the permitted routes (the problem is infeasible).\n")
            st_local("status", "infeasible")
            return
        }
        if (status != 1) {
            printf("\n{res}Note: the solver stopped before reaching the optimum (status %g).\n", status)
            st_local("status", "maxiter")
            return
        }
        flows = _orpy_flow
        u = _orpy_u
        v = _orpy_v
        D = f*cv - u[ei, 1] - v[ej, 1]
        total = sum(flows :* cv :* (1 :- isdum))
        nused = sum((flows :> tol) :* (1 :- isdum))
        _ortr_RS = rl[ei, 1], cl[1, ej']'
        _ortr_RR = cv, flows, f*D, J(rows(ei), 2, .), (flows :> tol), isdum
        if (m*n <= 1e6) {
            X = J(m, n, 0)
            for (k = 1; k <= rows(ei); k++) X[ei[k], ej[k]] = flows[k]
        }
    }
    /* ================= Mata engine ================= */
    else {
        P = J(m, n, 1)
        C0 = J(m, n, 0)
        Cw = J(m, n, bigM)
        for (k = 1; k <= rows(ei); k++) {
            if (!P[ei[k], ej[k]]) {
                errprintf("route %s -> %s appears more than once\n", rl[ei[k]], cl[ej[k]])
                exit(459)
            }
            P[ei[k], ej[k]] = 0
            C0[ei[k], ej[k]] = cv[k]
            Cw[ei[k], ej[k]] = f*cv[k]
        }
        if (small | steps) {
            S = J(m + 2, n + 2, "")
            S[1, 1] = "From/To"
            for (j = 1; j <= n; j++) S[1, 1 + j] = cl[j]
            S[1, n + 2] = "Supply"
            for (i = 1; i <= m; i++) {
                S[1 + i, 1] = rl[i]
                for (j = 1; j <= n; j++) S[1 + i, 1 + j] = _ortr_cstr(C0, P, i, j)
                S[1 + i, n + 2] = _ortr_num(s[i])
            }
            S[m + 2, 1] = "Demand"
            for (j = 1; j <= n; j++) S[m + 2, 1 + j] = _ortr_num(d[j])
            S[m + 2, n + 2] = _ortr_num(sum(s))
            _ortr_ptab(S, (0, 1, 1 + m, 2 + m), (1, 1 + n))
            if (sum(P) > 0) printf("{txt}M marks a prohibited route (penalized with a very large cost M).\n")
        }

        if (!steps & !nost) printf("{txt}(step-by-step tables are not shown for a problem of this size; add {bf:steps} to show every iteration, or {bf:iterate(#)} to show the first # MODI iterations)\n")

        /* -------- initial basic feasible solution -------- */
        X = J(m, n, 0)
        B = J(m, n, 0)
        ss = s
        dd = d
        rdone = J(m, 1, 0)
        cdone = J(n, 1, 0)
        step = 0
        printf("\n{res}{hline}\nInitial basic feasible solution: %s\n{hline}\n",
            (method == 1 ? "North-West Corner method" : (method == 2 ? "Least Cost method" : "Vogel's Approximation method")))

        if (method == 1) {
            i = 1
            j = 1
            while (i <= m & j <= n) {
                q = min((ss[i], dd[j]))
                X[i, j] = q
                B[i, j] = 1
                ss[i] = ss[i] - q
                dd[j] = dd[j] - q
                step++
                if (steps) printf("{txt}Step %g: north-west cell (%s, %s): allocate min(%s, %s) = {res}%s\n", step, rl[i], cl[j],
                    _ortr_num(ss[i] + q), _ortr_num(dd[j] + q), _ortr_num(q))
                if (ss[i] <= tol & dd[j] <= tol) {
                    i++
                    j++
                }
                else if (ss[i] <= tol) i++
                else j++
            }
        }
        else if (method == 2 & !steps & m*n > 250000) {
            /* fast least-cost: one sort of all cells */
            ord = order((vec(Cw'), (1::(m*n))), (1, 2))
            for (kk = 1; kk <= rows(ord); kk++) {
                k = ord[kk]
                i = floor((k - 1)/n) + 1
                j = k - (i - 1)*n
                if (rdone[i] | cdone[j]) continue
                q = min((ss[i], dd[j]))
                X[i, j] = q
                B[i, j] = 1
                ss[i] = ss[i] - q
                dd[j] = dd[j] - q
                if (ss[i] <= tol) rdone[i] = 1
                if (dd[j] <= tol) cdone[j] = 1
                if (sum(rdone) == m | sum(cdone) == n) break
            }
        }
        else {
            Wopen = Cw
            while (sum(rdone) < m & sum(cdone) < n) {
                nor = m - sum(rdone)
                noc = n - sum(cdone)
                step++
                bi = 0
                bj = 0
                bc = .
                bq = .
                if (method == 2 | nor == 1 | noc == 1) {
                    mn = min(Wopen)
                    m1 = rowmin(Wopen)
                    for (i = 1; i <= m; i++) {
                        if (rdone[i]) continue
                        if (m1[i] > mn + tol) continue
                        for (j = 1; j <= n; j++) {
                            if (cdone[j]) continue
                            if (Wopen[i, j] <= mn + tol) {
                                q = min((ss[i], dd[j]))
                                if (bi == 0 | q > bq + tol) {
                                    bi = i
                                    bj = j
                                    bc = Wopen[i, j]
                                    bq = q
                                }
                            }
                        }
                    }
                    if (steps) {
                        if (method == 2) printf("{txt}Step %g: least-cost open cell is (%s, %s) with unit %s %s\n", step, rl[bi], cl[bj],
                            (ismax ? "profit" : "cost"), _ortr_fm(f*bc, bigM))
                        else printf("{txt}Step %g: only one row or column remains open; allocate to its best open cell (%s, %s)\n",
                            step, rl[bi], cl[bj])
                    }
                }
                else {
                    /* Vogel penalties, vectorized */
                    m1 = rowmin(Wopen)
                    mask = (Wopen :<= m1)
                    W2 = Wopen + mask*BIG
                    m2 = rowmin(W2)
                    rp = m2 - m1
                    for (i = 1; i <= m; i++) {
                        if (rdone[i]) rp[i] = -1
                        else if (rowsum(mask[i, .]) >= 2) rp[i] = 0
                    }
                    m1 = colmin(Wopen)
                    mask = (Wopen :<= m1)
                    W2 = Wopen + mask*BIG
                    m2 = colmin(W2)
                    cpen = (m2 - m1)'
                    for (j = 1; j <= n; j++) {
                        if (cdone[j]) cpen[j] = -1
                        else if (colsum(mask[., j]) >= 2) cpen[j] = 0
                    }
                    best = max((max(rp), max(cpen)))
                    bmin = .
                    btype = 0
                    bidx = 0
                    m1 = rowmin(Wopen)
                    for (i = 1; i <= m; i++) {
                        if (!rdone[i] & rp[i] >= best - tol) {
                            if (btype == 0 | m1[i] < bmin - tol) {
                                bmin = m1[i]
                                btype = 1
                                bidx = i
                            }
                        }
                    }
                    m2 = colmin(Wopen)
                    for (j = 1; j <= n; j++) {
                        if (!cdone[j] & cpen[j] >= best - tol) {
                            if (btype == 0 | m2[j] < bmin - tol) {
                                bmin = m2[j]
                                btype = 2
                                bidx = j
                            }
                        }
                    }
                    if (btype == 1) {
                        bi = bidx
                        for (j = 1; j <= n; j++) {
                            if (cdone[j]) continue
                            q = min((ss[bi], dd[j]))
                            if (bj == 0 | Wopen[bi, j] < bc - tol | (abs(Wopen[bi, j] - bc) <= tol & q > bq + tol)) {
                                bj = j
                                bc = Wopen[bi, j]
                                bq = q
                            }
                        }
                    }
                    else {
                        bj = bidx
                        for (i = 1; i <= m; i++) {
                            if (rdone[i]) continue
                            q = min((ss[i], dd[bj]))
                            if (bi == 0 | Wopen[i, bj] < bc - tol | (abs(Wopen[i, bj] - bc) <= tol & q > bq + tol)) {
                                bi = i
                                bc = Wopen[i, bj]
                                bq = q
                            }
                        }
                    }
                    if (steps) {
                        line = ""
                        for (i = 1; i <= m; i++) {
                            if (!rdone[i]) line = line + "  " + rl[i] + "=" + _ortr_fm(rp[i], bigM)
                        }
                        printf("{txt}Step %g: row penalties   :%s\n", step, line)
                        line = ""
                        for (j = 1; j <= n; j++) {
                            if (!cdone[j]) line = line + "  " + cl[j] + "=" + _ortr_fm(cpen[j], bigM)
                        }
                        printf("{txt}        column penalties:%s\n", line)
                        printf("{txt}        largest penalty = %s in %s %s; its best cell is (%s, %s)\n", _ortr_fm(best, bigM),
                            (btype == 1 ? "row" : "column"), (btype == 1 ? rl[bidx] : cl[bidx]), rl[bi], cl[bj])
                    }
                }
                q = min((ss[bi], dd[bj]))
                X[bi, bj] = q
                B[bi, bj] = 1
                ss[bi] = ss[bi] - q
                dd[bj] = dd[bj] - q
                if (steps) {
                    printf("{txt}        allocate min(%s, %s) = {res}%s{txt} to (%s, %s)", _ortr_num(ss[bi] + q), _ortr_num(dd[bj] + q),
                        _ortr_num(q), rl[bi], cl[bj])
                    if (ss[bi] <= tol & dd[bj] <= tol) printf("{txt}; row %s and column %s are both satisfied\n", rl[bi], cl[bj])
                    else if (ss[bi] <= tol) printf("{txt}; row %s is exhausted\n", rl[bi])
                    else printf("{txt}; column %s is satisfied\n", cl[bj])
                }
                if (ss[bi] <= tol) {
                    rdone[bi] = 1
                    Wopen[bi, .] = J(1, n, .)
                }
                if (dd[bj] <= tol) {
                    cdone[bj] = 1
                    Wopen[., bj] = J(m, 1, .)
                }
            }
        }

        /* -------- degeneracy: complete a spanning tree of m+n-1 cells -------- */
        N = m + n
        par = (1::N)
        nb = 0
        for (i = 1; i <= m; i++) {
            lst = selectindex(B[i, .])
            for (k = 1; k <= cols(lst); k++) {
                ri = _ortr_find(par, i)
                rj = _ortr_find(par, m + lst[k])
                if (ri != rj) par[ri] = rj
                nb++
            }
        }
        while (nb < N - 1) {
            comp = J(N, 1, 0)
            for (k = 1; k <= N; k++) comp[k] = _ortr_find(par, k)
            compR = comp[(1::m), 1]
            compC = comp[((m + 1)::N), 1]'
            mask = ((compR*J(1, n, 1)) :!= (J(m, 1, 1)*compC)) :& (1 :- B)
            vals = Cw + (1 :- mask)*BIG
            mn = min(vals)
            if (mn >= BIG/2) break
            bi = 0
            m1 = rowmin(vals)
            for (i = 1; i <= m; i++) {
                if (m1[i] == mn) {
                    bi = i
                    break
                }
            }
            for (j = 1; j <= n; j++) {
                if (vals[bi, j] == mn) {
                    bj = j
                    break
                }
            }
            B[bi, bj] = 1
            X[bi, bj] = 0
            par[_ortr_find(par, bi)] = _ortr_find(par, m + bj)
            nb++
            if (small) printf("{txt}Degenerate solution: fewer than m+n-1 = %g occupied cells. A zero (epsilon) allocation is placed in cell (%s, %s).\n",
                N - 1, rl[bi], cl[bj])
            else printf("{txt}Degenerate solution: a zero (epsilon) allocation is placed in cell (%s, %s).\n", rl[bi], cl[bj])
        }
        BI = J(N - 1, 1, 0)
        BJ = J(N - 1, 1, 0)
        k = 0
        for (i = 1; i <= m; i++) {
            lst = selectindex(B[i, .])
            for (kk = 1; kk <= cols(lst); kk++) {
                k++
                BI[k] = i
                BJ[k] = lst[kk]
            }
        }

        initial = f*sum(X :* Cw)
        if (small | steps) _ortr_showalloc(X, B, C0, P, rl, cl, s, d, J(m, 1, 0), J(n, 1, 0), 0, f, bigM, "Initial allocation")
        printf("{txt}Initial total %s = {res}%s\n", (ismax ? "profit" : "cost"), _ortr_fm(initial, bigM))

        /* -------- MODI -------- */
        printf("\n{res}{hline}\nOptimality test: MODI (u-v) method\n{hline}\n")
        if (steps | small) {
            printf("{txt}For occupied cells: u(i) + v(j) = c(ij), with u(1) = 0.  For empty cells: d(ij) = c(ij) - u(i) - v(j).\n")
            if (ismax) printf("{txt}(Maximization: the solution is optimal when every d(ij) <= 0; the most positive d(ij) enters.)\n")
            else printf("{txt}(Minimization: the solution is optimal when every d(ij) >= 0; the most negative d(ij) enters.)\n")
        }
        while (1) {
            ok = _ortr_tree(BI, BJ, Cw, m, n, u, v, par, pedge, depth, bfs)
            if (ok < N) {
                errprintf("internal error: basic cells do not form a spanning tree\n")
                exit(498)
            }
            D = (Cw :- u) :- v'
            D = D :* (1 :- B)
            D = D :* (abs(D) :> 1e-9)
            mn = min(D)
            ei0 = 0
            ej0 = 0
            if (mn < -tol) {
                m1 = rowmin(D)
                for (i = 1; i <= m; i++) {
                    if (m1[i] == mn) {
                        ei0 = i
                        break
                    }
                }
                for (j = 1; j <= n; j++) {
                    if (D[ei0, j] == mn) {
                        ej0 = j
                        break
                    }
                }
            }

            if (steps | (ei0 == 0 & small)) {
                _ortr_showalloc(X, B, C0, P, rl, cl, s, d, u, v, 1, f, bigM,
                    (ei0 == 0 ? "Iteration " + strofreal(iter + 1) + ": final table (optimal)" : "Iteration " + strofreal(iter + 1)))
                S = J(m + 1, n + 1, "")
                S[1, 1] = "d(ij)"
                for (j = 1; j <= n; j++) S[1, 1 + j] = cl[j]
                for (i = 1; i <= m; i++) {
                    S[1 + i, 1] = rl[i]
                    for (j = 1; j <= n; j++) {
                        if (B[i, j]) S[1 + i, 1 + j] = "-"
                        else S[1 + i, 1 + j] = _ortr_fm(f*D[i, j], bigM)
                    }
                }
                printf("{txt}\nOpportunity costs of empty cells (- = occupied cell):\n")
                _ortr_ptab(S, (0, 1, 1 + m), (1))
                printf("{txt}Current total %s = {res}%s\n", (ismax ? "profit" : "cost"), _ortr_fm(f*sum(X :* Cw), bigM))
            }

            if (ei0 == 0) {
                status = 1
                if (any(((abs(D) :<= tol) :& (1 :- B) :& (1 :- P)))) alt = 1
                printf("{txt}No empty cell can improve the objective: the solution is OPTIMAL (%g iteration(s)).\n", iter)
                break
            }
            if (iter >= maxit) {
                status = 4
                printf("\n{res}Stopped after %g MODI iteration(s), as set by iterate(); the table above is not yet optimal. Raise or remove iterate() to continue.\n", maxit)
                break
            }
            L = _ortr_cycle(ei0, ej0, m, par, pedge, depth, BI, BJ)
            theta = .
            li = 0
            lj = 0
            le = 0
            for (k = 2; k <= rows(L); k++) {
                if (L[k, 3] < 0) {
                    if (X[L[k, 1], L[k, 2]] < theta - tol) {
                        theta = X[L[k, 1], L[k, 2]]
                        li = L[k, 1]
                        lj = L[k, 2]
                        le = L[k, 4]
                    }
                }
            }
            if (steps) {
                printf("{txt}Entering cell: (%s, %s) with d(ij) = %s\n", rl[ei0], cl[ej0], _ortr_fm(f*D[ei0, ej0], bigM))
                line = ""
                for (k = 1; k <= rows(L); k++) {
                    line = line + "(" + rl[L[k, 1]] + "," + cl[L[k, 2]] + ")" + (L[k, 3] > 0 ? "+" : "-") + (k < rows(L) ? "  " : "")
                }
                printf("{txt}Closed loop  : %s\n", line)
                printf("{txt}Theta = smallest allocation in a (-) cell = {res}%s{txt}; cell (%s, %s) leaves the basis.\n",
                    _ortr_num(theta), rl[li], cl[lj])
            }
            for (k = 1; k <= rows(L); k++) X[L[k, 1], L[k, 2]] = X[L[k, 1], L[k, 2]] + L[k, 3]*theta
            X = X :* (abs(X) :> 1e-10)
            B[li, lj] = 0
            B[ei0, ej0] = 1
            BI[le] = ei0
            BJ[le] = ej0
            iter++
        }

        /* -------- totals and cost ranging -------- */
        for (i = 1; i <= m; i++) {
            for (j = 1; j <= n; j++) {
                if (X[i, j] > tol) {
                    if (P[i, j]) infeas = 1
                    else total = total + X[i, j]*C0[i, j]
                }
            }
        }
        nused = 0
        for (k = 1; k <= rows(ei); k++) {
            if (!isdum[k] & X[ei[k], ej[k]] > tol) nused++
        }
        aInc = J(m, n, .)
        aDec = J(m, n, .)
        dorange = (status == 1 & !nosens & (m*n*(m + n) <= 5e8))
        if (dorange) {
            /* subtree sizes and pre-order positions of the final tree */
            sz = J(N, 1, 1)
            for (k = N; k >= 2; k--) {
                node = bfs[k]
                sz[par[node]] = sz[par[node]] + sz[node]
            }
            tin = J(N, 1, 0)
            nextp = J(N, 1, 0)
            tin[1] = 1
            nextp[1] = 2
            for (k = 2; k <= N; k++) {
                node = bfs[k]
                p = par[node]
                tin[node] = nextp[p]
                nextp[p] = nextp[p] + sz[node]
                nextp[node] = tin[node] + 1
            }
            /* non-basic cells: the cost may fall by d(ij) before the route enters */
            for (i = 1; i <= m; i++) {
                for (j = 1; j <= n; j++) {
                    if (!B[i, j] & !P[i, j]) aDec[i, j] = D[i, j]
                }
            }
            /* basic cells: split the tree at the cell's edge */
            for (e = 1; e <= N - 1; e++) {
                i = BI[e]
                j = BJ[e]
                if (P[i, j]) continue
                ch = (pedge[m + j] == e ? m + j : i)
                inS = (tin :>= tin[ch]) :& (tin :<= tin[ch] + sz[ch] - 1)
                inR = inS[(1::m), 1]
                inC = inS[((m + 1)::N), 1]
                if (ch > m) {
                    Mm = ((1 :- inR)*inC') :* (1 :- B)
                    Mp = (inR*(1 :- inC)') :* (1 :- B)
                }
                else {
                    Mm = (inR*(1 :- inC)') :* (1 :- B)
                    Mp = ((1 :- inR)*inC') :* (1 :- B)
                }
                mn = min(D + (1 :- Mm)*BIG)
                aInc[i, j] = (mn >= BIG/2 ? . : max((0, mn)))
                mn = min(D + (1 :- Mp)*BIG)
                aDec[i, j] = (mn >= BIG/2 ? . : max((0, mn)))
            }
            if (ismax) {
                Mm = aInc
                aInc = aDec
                aDec = Mm
            }
        }

        _ortr_RS = rl[ei, 1], cl[1, ej']'
        flows = J(rows(ei), 1, 0)
        _ortr_RR = J(rows(ei), 7, .)
        for (k = 1; k <= rows(ei); k++) {
            i = ei[k]
            j = ej[k]
            flows[k] = X[i, j]
            _ortr_RR[k, .] = (C0[i, j], X[i, j], f*D[i, j], aInc[i, j], aDec[i, j], B[i, j], isdum[k])
        }
    }

    /* ================= report ================= */
    if (status == 1) {
        printf("\n{res}Optimal shipping schedule\n")
        k = sum((_ortr_RR[., 2] :> tol))
        if (k <= 200) {
            S = J(k + 1, 5, "")
            S[1, .] = ("From", "To", "Units", (ismax ? "Unit profit" : "Unit cost"), (ismax ? "Profit" : "Cost"))
            kk = 1
            for (e = 1; e <= rows(_ortr_RR); e++) {
                if (_ortr_RR[e, 2] > tol) {
                    kk++
                    S[kk, .] = (_ortr_RS[e, 1], _ortr_RS[e, 2], _ortr_num(_ortr_RR[e, 2]), _ortr_num(_ortr_RR[e, 1]),
                        _ortr_num(_ortr_RR[e, 2]*_ortr_RR[e, 1]))
                }
            }
            _ortr_ptab(S, (0, 1, k + 1), (2))
        }
        else printf("{txt}(%g routes carry shipments; use saving() or r(X) for the full schedule)\n", k)
        printf("{txt}Optimal total %s = {res}%s{txt}   (routes used: %g)\n", (ismax ? "profit" : "cost"), _ortr_num(total), nused)
        if (initial < .) printf("{txt}Initial %s solution = %s; improvement = %s;  MODI iterations = %g\n", mname,
            _ortr_fm(initial, bigM), _ortr_fm(abs(initial - total), bigM), iter)
        if (dummy == 2) printf("{txt}Allocations to the Dummy destination are supplies left unshipped at each source.\n")
        if (dummy == 1) printf("{txt}Allocations from the Dummy source are demands left unmet at each destination.\n")
        if (alt) printf("{txt}Note: an empty cell has d(ij) = 0, so ALTERNATIVE optimal schedules exist.\n")
        if (infeas) {
            printf("\n{res}Conclusion: a prohibited route had to carry goods, so no feasible schedule avoids the prohibited routes (infeasible).\n")
            status = 3
        }

        /* dual values */
        if (!nosens) {
            printf("\n{res}Dual values (shadow prices of supply and demand)\n")
            if (m + n <= 100) {
                S = J(m + n + 1, 4, "")
                S[1, .] = ("Node", "Type", "Amount", "Dual value")
                for (i = 1; i <= m; i++) S[1 + i, .] = (rl[i], "source u(i)", _ortr_num(s[i]), _ortr_num(f*u[i]))
                for (j = 1; j <= n; j++) S[1 + m + j, .] = (cl[j], "destination v(j)", _ortr_num(d[j]), _ortr_num(f*v[j]))
                _ortr_ptab(S, (0, 1, 1 + m, m + n + 1), (1))
            }
            else printf("{txt}(stored in r(u) and r(v))\n")
            printf("{txt}u(i) + v(j) = change in total %s if one more unit is supplied at source i and demanded at destination j.\n", (ismax ? "profit" : "cost"))
            printf("{txt}Duals are normalized with u(1) = 0. Dual objective = sum s(i)u(i) + sum d(j)v(j) = {res}%s\n", _ortr_num(f*(s'*u + d'*v)))
            if (!engine & dorange & k <= 60) {
                printf("\n{res}Cost ranging for routes in the optimal basis\n")
                S = J(N, 6, "")
                S[1, .] = ("From", "To", "Units", (ismax ? "Unit profit" : "Unit cost"), "Allow. increase", "Allow. decrease")
                kk = 1
                for (e = 1; e <= N - 1; e++) {
                    i = BI[e]
                    j = BJ[e]
                    if (P[i, j]) continue
                    kk++
                    S[kk, .] = (rl[i], cl[j], _ortr_num(X[i, j]), _ortr_num(C0[i, j]), _ortr_fm(aInc[i, j], bigM), _ortr_fm(aDec[i, j], bigM))
                }
                S = S[(1::kk), .]
                _ortr_ptab(S, (0, 1, kk), (2))
                printf("{txt}The optimal schedule stays optimal while a route's unit %s stays within these limits (one change at a time).\n",
                    (ismax ? "profit" : "cost"))
                printf("{txt}For an unused route, its reduced cost d(ij) is how far its unit %s must %s before it is worth using.\n",
                    (ismax ? "profit" : "cost"), (ismax ? "rise" : "fall"))
            }
            else if (!engine & !dorange & !nosens) printf("{txt}(cost ranging skipped for a problem of this size; reduced costs are in saving())\n")
        }
    }

    st_local("iters", strofreal(iter))
    st_local("alternative", strofreal(alt))
    st_local("nroutes", strofreal(nused))
    st_local("status", (status == 1 ? "optimal" : (status == 3 ? "infeasible" : "maxiter")))
    if (status == 1 | status == 3) {
        st_numscalar(st_local("tc_name"), total)
        if (initial < .) st_numscalar(st_local("ic_name"), initial)
        if (m <= 11000 & n <= 11000 & m*n <= 1e6 & rows(X) > 0) {
            st_matrix(st_local("xm_name"), X)
            st_matrixrowstripe(st_local("xm_name"), (J(m, 1, ""), strtoname(rl)))
            st_matrixcolstripe(st_local("xm_name"), (J(n, 1, ""), strtoname(cl')))
        }
        if (m <= 11000) {
            st_matrix(st_local("um_name"), f*u)
            st_matrixrowstripe(st_local("um_name"), (J(m, 1, ""), strtoname(rl)))
        }
        if (n <= 11000) {
            st_matrix(st_local("vm_name"), f*v')
            st_matrixcolstripe(st_local("vm_name"), (J(n, 1, ""), strtoname(cl')))
        }
    }
}

void _ortr_writedata()
{
    external string matrix _ortr_RS
    external real matrix _ortr_RR
    real scalar N, j, L
    real matrix idx
    string matrix types
    N = rows(_ortr_RS)
    st_addobs(N)
    types = J(1, 2, "")
    for (j = 1; j <= 2; j++) {
        L = max(strlen(_ortr_RS[., j]))
        if (L < 1) L = 1
        if (L > 2045) L = 2045
        types[j] = "str" + strofreal(L)
    }
    idx = st_addvar(types, ("from", "to"))
    st_sstore(., idx, _ortr_RS)
    idx = st_addvar("double", ("unit_cost", "flow", "reduced", "allow_inc", "allow_dec"))
    st_store(., idx, _ortr_RR[., (1..5)])
    idx = st_addvar("byte", ("basic", "dummy"))
    st_store(., idx, _ortr_RR[., (6, 7)])
    st_varlabel("unit_cost", "unit cost (or profit) of the route")
    st_varlabel("flow", "units shipped in the optimal schedule")
    st_varlabel("reduced", "reduced cost d(ij) (0 for basic routes)")
    st_varlabel("allow_inc", "allowable increase of unit cost (missing = unlimited)")
    st_varlabel("allow_dec", "allowable decrease of unit cost (missing = unlimited)")
    st_varlabel("basic", "route is in the optimal basis")
    st_varlabel("dummy", "route to/from the dummy node")
}

end
