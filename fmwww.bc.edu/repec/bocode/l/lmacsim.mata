*! lmacsim.mata  version 1.5.0  Mata engine for macsim
*! Macroeconometric model building, solution and policy analysis
*! Prof. A. A. Kilishi, University of Ilorin, Ilorin, Nigeria (meetkilishi@yahoo.com)
*! Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (ytoyinyusuf@gmail.com)
*! Adebiyi Musa Ayodeji, University of Ilorin, Ilorin, Nigeria (musa.adebiyi88@gmail.com)

version 15

mata:

// =====================================================================
//  Data structures
// =====================================================================

struct msmodel {
    string scalar    name
    real scalar      neq, compiled
    string colvector eqlabel, eqlhs, eqrhs, eqcoef
    real colvector   eqtype, eqVrow, eqK
    real matrix      Vstore
    string colvector pnames
    real colvector   pvals
    string colvector declexog
    string colvector vars
    real colvector   veq, eqvar, lhskind, rs, re, border
    real matrix      lhspoly, RPN, blocks
    real scalar      maxlag, maxlead, maxleadx, nblocks
    string matrix    scen
}

struct msctx {
    real matrix      Xs, Xf, AF
    real colvector   P, tv
    real scalar      lagsrc, leadsrc
    real scalar      method, tol, maxit, damp
    string scalar    errmsg, tfmt
}

void _ms_loaded()
{
}

string scalar _ms_version()
{
    return("1.5.0")
}

void _ms_init(struct msmodel scalar m)
{
    m.name     = ""
    m.neq      = 0
    m.compiled = 0
    m.eqlabel  = J(0,1,"")
    m.eqlhs    = J(0,1,"")
    m.eqrhs    = J(0,1,"")
    m.eqcoef   = J(0,1,"")
    m.eqtype   = J(0,1,.)
    m.eqVrow   = J(0,1,.)
    m.eqK      = J(0,1,.)
    m.Vstore   = J(0,0,.)
    m.pnames   = J(0,1,"")
    m.pvals    = J(0,1,.)
    m.declexog = J(0,1,"")
    m.vars     = J(0,1,"")
    m.veq      = J(0,1,.)
    m.eqvar    = J(0,1,.)
    m.lhskind  = J(0,1,.)
    m.rs       = J(0,1,.)
    m.re       = J(0,1,.)
    m.border   = J(0,1,.)
    m.lhspoly  = J(0,0,.)
    m.RPN      = J(0,3,.)
    m.blocks   = J(0,3,.)
    m.maxlag   = 0
    m.maxlead  = 0
    m.maxleadx = 0
    m.nblocks  = 0
    m.scen     = J(0,5,"")
}

struct msmodel scalar _ms_fetch()
{
    struct msmodel scalar m
    pointer() scalar p

    p = findexternal("__macsim_M")
    if (p == NULL) {
        _ms_init(m)
        return(m)
    }
    m = *p
    return(m)
}

void _ms_put(struct msmodel scalar m)
{
    pointer() scalar p

    p = findexternal("__macsim_M")
    if (p == NULL) p = crexternal("__macsim_M")
    (*p) = m
}

void _ms_err(string scalar msg)
{
    errprintf("%s\n", msg)
    exit(198)
}

void _ms_need(struct msmodel scalar m)
{
    if (m.neq == 0) _ms_err("no macsim model in memory; use macsim create and macsim eq first")
}

// =====================================================================
//  Small helpers
// =====================================================================

real scalar _ms_isdigit(string scalar ch)
{
    if (ch == "") return(0)
    return(strpos("0123456789", ch) > 0)
}

real scalar _ms_isalpha(string scalar ch)
{
    if (ch == "") return(0)
    return(strpos("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_", ch) > 0)
}

real scalar _ms_isalnum(string scalar ch)
{
    return(_ms_isdigit(ch) | _ms_isalpha(ch))
}

string colvector _ms_popc(string colvector v)
{
    if (rows(v) <= 1) return(J(0,1,""))
    return(v[|1 \ rows(v)-1|])
}

real colvector _ms_popr(real colvector v)
{
    if (rows(v) <= 1) return(J(0,1,.))
    return(v[|1 \ rows(v)-1|])
}

real scalar _ms_vindex(struct msmodel scalar m, string scalar v, real scalar add)
{
    real scalar i
    for (i=1; i<=rows(m.vars); i++) {
        if (m.vars[i] == v) return(i)
    }
    if (!add) return(0)
    m.vars = m.vars \ v
    m.veq  = m.veq \ 0
    return(rows(m.vars))
}

real scalar _ms_pindex(struct msmodel scalar m, string scalar v)
{
    real scalar i
    for (i=1; i<=rows(m.pnames); i++) {
        if (m.pnames[i] == v) return(i)
    }
    return(0)
}

string scalar _ms_afname(string scalar v)
{
    string scalar s
    s = "_af_" + v
    if (strlen(s) > 32) s = substr(s, 1, 32)
    return(s)
}

string scalar _ms_tstr(struct msctx scalar c, real scalar t)
{
    if (t >= 1 & t <= rows(c.tv)) {
        if (c.tfmt != "") return(strtrim(strofreal(c.tv[t], c.tfmt)))
        return(strofreal(c.tv[t]))
    }
    return("obs " + strofreal(t))
}

string scalar _ms_num(real scalar x)
{
    return(strtrim(strofreal(x, "%21.0g")))
}

// =====================================================================
//  Tokenizer and expression compiler (shunting-yard to RPN)
//  RPN rows: (kind, a, b)
//    kind 1 constant      a = value
//    kind 2 variable      a = var index, b = lag (negative = lead)
//    kind 3 parameter     a = parameter index
//    kind 4 binary op     a = code
//    kind 5 unary minus
//    kind 6 function      a = code, b = number of arguments
// =====================================================================

string matrix _ms_tokenize(string scalar s, string scalar where)
{
    string matrix T
    real scalar   i, j, n
    string scalar ch, ch2, w

    T = J(0, 2, "")
    n = strlen(s)
    i = 1
    while (i <= n) {
        ch = substr(s, i, 1)
        if (ch == " " | ch == char(9) | ch == char(13) | ch == char(10)) {
            i = i + 1
            continue
        }
        // numbers
        if (_ms_isdigit(ch) | (ch == "." & _ms_isdigit(substr(s, i+1, 1)))) {
            j = i
            while (j <= n & (_ms_isdigit(substr(s, j, 1)) | substr(s, j, 1) == ".")) j = j + 1
            if (j <= n & (substr(s, j, 1) == "e" | substr(s, j, 1) == "E")) {
                if ((substr(s, j+1, 1) == "+" | substr(s, j+1, 1) == "-") & _ms_isdigit(substr(s, j+2, 1))) j = j + 2
                else if (_ms_isdigit(substr(s, j+1, 1))) j = j + 1
                while (j <= n & _ms_isdigit(substr(s, j, 1))) j = j + 1
            }
            T = T \ ("num", substr(s, i, j-i))
            i = j
            continue
        }
        // names, possibly with time-series operators (L2.x, LD.x, F.x)
        if (_ms_isalpha(ch)) {
            j = i
            while (j <= n & _ms_isalnum(substr(s, j, 1))) j = j + 1
            w = substr(s, i, j-i)
            if (j <= n & substr(s, j, 1) == "." & _ms_isalpha(substr(s, j+1, 1)) & regexm(w, "^([LlFfDdSs][0-9]*)+" + char(36))) {
                j = j + 1
                i = j
                while (j <= n & _ms_isalnum(substr(s, j, 1))) j = j + 1
                w = w + "." + substr(s, i, j-i)
            }
            T = T \ ("name", w)
            i = j
            continue
        }
        ch2 = substr(s, i, 2)
        if (ch2 == "<=" | ch2 == ">=" | ch2 == "==" | ch2 == "!=" | ch2 == "~=" | ch2 == "**") {
            if (ch2 == "~=") ch2 = "!="
            if (ch2 == "**") ch2 = "^"
            T = T \ ("op", ch2)
            i = i + 2
            continue
        }
        if (strpos("+-*" + char(47) + "^<>&|", ch)) {
            T = T \ ("op", ch)
            i = i + 1
            continue
        }
        if (ch == "(") {
            T = T \ ("lp", "(")
            i = i + 1
            continue
        }
        if (ch == ")") {
            T = T \ ("rp", ")")
            i = i + 1
            continue
        }
        if (ch == ",") {
            T = T \ ("comma", ",")
            i = i + 1
            continue
        }
        _ms_err("invalid character '" + ch + "' in " + where)
    }
    return(T)
}

real scalar _ms_fcode(string scalar f)
{
    string scalar g
    g = strlower(f)
    if (g == "ln" | g == "log") return(1)
    if (g == "exp")      return(2)
    if (g == "sqrt")     return(3)
    if (g == "abs")      return(4)
    if (g == "min")      return(5)
    if (g == "max")      return(6)
    if (g == "cond")     return(7)
    if (g == "normal")   return(8)
    if (g == "invlogit" | g == "logistic") return(9)
    if (g == "log10")    return(10)
    return(0)
}

string scalar _ms_fname(real scalar code)
{
    if (code == 1)  return("ln")
    if (code == 2)  return("exp")
    if (code == 3)  return("sqrt")
    if (code == 4)  return("abs")
    if (code == 5)  return("min")
    if (code == 6)  return("max")
    if (code == 7)  return("cond")
    if (code == 8)  return("normal")
    if (code == 9)  return("invlogit")
    if (code == 10) return("log10")
    return("")
}

real scalar _ms_prec(string scalar o)
{
    if (o == "|") return(1)
    if (o == "&") return(2)
    if (o == "<" | o == ">" | o == "<=" | o == ">=" | o == "==" | o == "!=") return(3)
    if (o == "+" | o == "-") return(4)
    if (o == "*" | o == "/") return(5)
    if (o == "u-") return(6)
    if (o == "^") return(7)
    return(0)
}

real rowvector _ms_opcode(string scalar o)
{
    if (o == "u-") return((5, 0, 0))
    if (o == "+")  return((4, 1, 0))
    if (o == "-")  return((4, 2, 0))
    if (o == "*")  return((4, 3, 0))
    if (o == "/")  return((4, 4, 0))
    if (o == "^")  return((4, 5, 0))
    if (o == "<")  return((4, 6, 0))
    if (o == ">")  return((4, 7, 0))
    if (o == "<=") return((4, 8, 0))
    if (o == ">=") return((4, 9, 0))
    if (o == "==") return((4, 10, 0))
    if (o == "!=") return((4, 11, 0))
    if (o == "&")  return((4, 12, 0))
    if (o == "|")  return((4, 13, 0))
    _ms_err("internal error: unknown operator " + o)
}

// polynomial in the lag operator: 2 x K matrix, row 1 = lags, row 2 = coefficients
real matrix _ms_polymul(real matrix A, real matrix B)
{
    real matrix   C, D
    real colvector u
    real scalar   i, j, k

    C = J(2, cols(A)*cols(B), .)
    k = 0
    for (i=1; i<=cols(A); i++) {
        for (j=1; j<=cols(B); j++) {
            k = k + 1
            C[1,k] = A[1,i] + B[1,j]
            C[2,k] = A[2,i] * B[2,j]
        }
    }
    u = uniqrows(C[1,.]')
    D = J(2, rows(u), 0)
    for (i=1; i<=rows(u); i++) {
        D[1,i] = u[i]
        D[2,i] = sum(C[2,.] :* (C[1,.] :== u[i]))
    }
    D = select(D, D[2,.] :!= 0)
    return(D)
}

real matrix _ms_opspoly(string scalar ops)
{
    real matrix   P, Q
    real scalar   i, j, n, k, r
    string scalar ch

    P = (0 \ 1)
    n = strlen(ops)
    i = 1
    while (i <= n) {
        ch = strupper(substr(ops, i, 1))
        i = i + 1
        j = i
        while (j <= n & _ms_isdigit(substr(ops, j, 1))) j = j + 1
        k = 1
        if (j > i) k = strtoreal(substr(ops, i, j-i))
        i = j
        if (ch == "L") Q = (k \ 1)
        else if (ch == "F") Q = (-k \ 1)
        else if (ch == "D") {
            Q = (0 \ 1)
            for (r=1; r<=k; r++) Q = _ms_polymul(Q, (0, 1 \ 1, -1))
        }
        else if (ch == "S") Q = (0, k \ 1, -1)
        else _ms_err("invalid time-series operator " + ops)
        P = _ms_polymul(P, Q)
    }
    return(P)
}

real matrix _ms_polyrpn(real scalar idx, real matrix P)
{
    real matrix out
    real scalar j

    out = J(0, 3, .)
    for (j=1; j<=cols(P); j++) {
        out = out \ (2, idx, P[1,j])
        if (P[2,j] != 1) out = out \ (1, P[2,j], 0) \ (4, 3, 0)
        if (j > 1) out = out \ (4, 1, 0)
    }
    return(out)
}

real matrix _ms_torpn(struct msmodel scalar m, string scalar s, string scalar where)
{
    string matrix    T
    string colvector ops
    real colvector   argc
    real matrix      out, P
    real scalar      i, nt, prevkind, code, idx, k, pi, na, depth, kd
    string scalar    ty, tx, o, top, nxt, vname, opstr

    T = _ms_tokenize(s, where)
    nt = rows(T)
    if (nt == 0) _ms_err("empty expression in " + where)
    ops  = J(0, 1, "")
    argc = J(0, 1, .)
    out  = J(0, 3, .)
    prevkind = 0        // 0 start, 1 operand, 2 operator, 3 left paren, 4 comma

    for (i=1; i<=nt; i++) {
        ty = T[i,1]
        tx = T[i,2]
        if (ty == "num") {
            if (prevkind == 1) _ms_err("syntax error near " + tx + " in " + where)
            out = out \ (1, strtoreal(tx), 0)
            prevkind = 1
        }
        else if (ty == "name") {
            if (prevkind == 1) _ms_err("syntax error near " + tx + " in " + where)
            nxt = ""
            if (i < nt) nxt = T[i+1,1]
            if (nxt == "lp" & !strpos(tx, ".")) {
                code = _ms_fcode(tx)
                if (code == 0) _ms_err("unknown function " + tx + "() in " + where)
                ops = ops \ ("f" + strofreal(code))
                prevkind = 2
            }
            else {
                k = strpos(tx, ".")
                if (k) {
                    opstr = substr(tx, 1, k-1)
                    vname = substr(tx, k+1, .)
                    P = _ms_opspoly(opstr)
                }
                else {
                    opstr = ""
                    vname = tx
                    P = (0 \ 1)
                }
                pi = _ms_pindex(m, vname)
                if (pi > 0) {
                    if (k) _ms_err("time-series operator applied to parameter " + vname + " in " + where)
                    out = out \ (3, pi, 0)
                }
                else {
                    idx = _ms_vindex(m, vname, 1)
                    out = out \ _ms_polyrpn(idx, P)
                    if (max(P[1,.]) > m.maxlag) m.maxlag = max(P[1,.])
                    if (-min(P[1,.]) > m.maxleadx) m.maxleadx = -min(P[1,.])
                    if (m.veq[idx] > 0 & -min(P[1,.]) > m.maxlead) m.maxlead = -min(P[1,.])
                }
                prevkind = 1
            }
        }
        else if (ty == "op") {
            o = tx
            if ((o == "-" | o == "+") & prevkind != 1) {
                if (o == "-") ops = ops \ "u-"
                prevkind = 2
                continue
            }
            if (prevkind != 1) _ms_err("syntax error near " + o + " in " + where)
            while (rows(ops) > 0) {
                top = ops[rows(ops)]
                if (top == "(" | substr(top, 1, 1) == "f") break
                if (_ms_prec(top) > _ms_prec(o) | (_ms_prec(top) == _ms_prec(o) & o != "^")) {
                    out = out \ _ms_opcode(top)
                    ops = _ms_popc(ops)
                }
                else break
            }
            ops = ops \ o
            prevkind = 2
        }
        else if (ty == "lp") {
            if (prevkind == 1) _ms_err("syntax error near ( in " + where)
            if (rows(ops) > 0) {
                if (substr(ops[rows(ops)], 1, 1) == "f" & prevkind == 2) argc = argc \ 1
            }
            ops = ops \ "("
            if (i < nt) {
                if (T[i+1,1] == "rp") _ms_err("empty parentheses in " + where)
            }
            prevkind = 3
        }
        else if (ty == "comma") {
            if (prevkind != 1) _ms_err("syntax error near , in " + where)
            while (rows(ops) > 0) {
                if (ops[rows(ops)] == "(") break
                out = out \ _ms_opcode(ops[rows(ops)])
                ops = _ms_popc(ops)
            }
            if (rows(ops) < 2) _ms_err("misplaced comma in " + where)
            if (substr(ops[rows(ops)-1], 1, 1) != "f") _ms_err("misplaced comma in " + where)
            argc[rows(argc)] = argc[rows(argc)] + 1
            prevkind = 4
        }
        else if (ty == "rp") {
            if (prevkind != 1) _ms_err("syntax error near ) in " + where)
            while (rows(ops) > 0) {
                if (ops[rows(ops)] == "(") break
                out = out \ _ms_opcode(ops[rows(ops)])
                ops = _ms_popc(ops)
            }
            if (rows(ops) == 0) _ms_err("unbalanced parentheses in " + where)
            ops = _ms_popc(ops)
            if (rows(ops) > 0) {
                top = ops[rows(ops)]
                if (substr(top, 1, 1) == "f") {
                    code = strtoreal(substr(top, 2, .))
                    na = argc[rows(argc)]
                    argc = _ms_popr(argc)
                    if ((code <= 4 | code >= 8) & na != 1) _ms_err(_ms_fname(code) + "() takes one argument in " + where)
                    if (code == 7 & na != 3) _ms_err("cond() takes three arguments in " + where)
                    out = out \ (6, code, na)
                    ops = _ms_popc(ops)
                }
            }
            prevkind = 1
        }
    }
    if (prevkind != 1) _ms_err("expression ends unexpectedly in " + where)
    while (rows(ops) > 0) {
        top = ops[rows(ops)]
        if (top == "(") _ms_err("unbalanced parentheses in " + where)
        if (substr(top, 1, 1) == "f") _ms_err("syntax error in " + where)
        out = out \ _ms_opcode(top)
        ops = _ms_popc(ops)
    }
    // check stack depth
    depth = 0
    for (i=1; i<=rows(out); i++) {
        kd = out[i,1]
        if (kd <= 3) depth = depth + 1
        else if (kd == 4) depth = depth - 1
        else if (kd == 6) depth = depth - out[i,3] + 1
        if (depth < 1) _ms_err("syntax error in " + where)
    }
    if (depth != 1) _ms_err("syntax error (missing operator?) in " + where)
    return(out)
}

// =====================================================================
//  Equations
// =====================================================================

void _ms_spliteq(string scalar s, string scalar lhs, string scalar rhs)
{
    real scalar   i, n
    string scalar ch, pv, nx

    lhs = ""
    rhs = ""
    n = strlen(s)
    for (i=1; i<=n; i++) {
        ch = substr(s, i, 1)
        if (ch != "=") continue
        pv = ""
        if (i > 1) pv = substr(s, i-1, 1)
        nx = substr(s, i+1, 1)
        if (strpos("<>!=~", pv) & pv != "") continue
        if (nx == "=") {
            i = i + 1
            continue
        }
        lhs = strtrim(substr(s, 1, i-1))
        rhs = strtrim(substr(s, i+1, .))
        return
    }
}

// kind: 0 level, 1 ln(y), 2 lag polynomial (D.y, S4.y ...), 3 dln(y)
void _ms_parselhs(string scalar lhs, string scalar v, real scalar kind, real rowvector poly)
{
    string scalar l, lw, ops
    real scalar   n, k, j, K
    real matrix   P

    l  = strtrim(lhs)
    lw = strlower(l)
    n  = strlen(l)
    poly = 1
    kind = 0
    if (n > 3 & substr(lw, 1, 3) == "ln(" & substr(l, n, 1) == ")") {
        v = strtrim(substr(l, 4, n-4))
        kind = 1
    }
    else if (n > 4 & substr(lw, 1, 4) == "log(" & substr(l, n, 1) == ")") {
        v = strtrim(substr(l, 5, n-5))
        kind = 1
    }
    else if (n > 4 & substr(lw, 1, 4) == "dln(" & substr(l, n, 1) == ")") {
        v = strtrim(substr(l, 5, n-5))
        kind = 3
    }
    else if (strpos(l, ".")) {
        k = strpos(l, ".")
        ops = strtrim(substr(l, 1, k-1))
        v = strtrim(substr(l, k+1, .))
        if (!regexm(ops, "^([LlFfDdSs][0-9]*)+" + char(36))) _ms_err("invalid left-hand side: " + lhs)
        P = _ms_opspoly(ops)
        if (min(P[1,.]) < 0) _ms_err("leads are not allowed on the left-hand side: " + lhs)
        K = max(P[1,.])
        poly = J(1, K+1, 0)
        for (j=1; j<=cols(P); j++) poly[P[1,j]+1] = P[2,j]
        if (poly[1] == 0) _ms_err("left-hand side must involve the current period: " + lhs)
        kind = 2
        if (K == 0 & poly[1] == 1) kind = 0
    }
    else {
        v = l
        kind = 0
    }
    if (!regexm(v, "^[A-Za-z_][A-Za-z0-9_]*" + char(36))) _ms_err("invalid left-hand side: " + lhs)
    if (strlen(v) > 32) _ms_err("variable name too long: " + v)
}

string scalar _ms_lhsvar(string scalar lhs)
{
    string scalar   v
    real scalar     kind
    real rowvector  poly
    _ms_parselhs(lhs, v, kind, poly)
    return(v)
}

void _ms_addeq_m(struct msmodel scalar m, string scalar s, real scalar type)
{
    string scalar lab, body, lhs, rhs, v
    real scalar   k, i

    if (m.name == "") m.name = "macsim"
    body = strtrim(s)
    lab = ""
    k = strpos(body, ":")
    if (k) {
        lab  = strtrim(substr(body, 1, k-1))
        body = strtrim(substr(body, k+1, .))
        if (!regexm(lab, "^[A-Za-z_][A-Za-z0-9_]*" + char(36))) _ms_err("invalid equation label: " + lab)
    }
    _ms_spliteq(body, lhs, rhs)
    if (lhs == "" | rhs == "") _ms_err("equation must have the form  lhs = rhs")
    v = _ms_lhsvar(lhs)
    if (lab == "") lab = v
    for (i=1; i<=m.neq; i++) {
        if (_ms_lhsvar(m.eqlhs[i]) == v) {
            m.eqlabel[i] = lab
            m.eqlhs[i]   = lhs
            m.eqrhs[i]   = rhs
            m.eqtype[i]  = type
            m.eqcoef[i]  = ""
            m.eqVrow[i]  = 0
            m.eqK[i]     = 0
            m.compiled   = 0
            printf("{txt}(equation for {res}%s{txt} replaced)\n", v)
            return
        }
    }
    for (i=1; i<=m.neq; i++) {
        if (m.eqlabel[i] == lab) _ms_err("equation label " + lab + " already used")
    }
    m.neq     = m.neq + 1
    m.eqlabel = m.eqlabel \ lab
    m.eqlhs   = m.eqlhs \ lhs
    m.eqrhs   = m.eqrhs \ rhs
    m.eqtype  = m.eqtype \ type
    m.eqcoef  = m.eqcoef \ ""
    m.eqVrow  = m.eqVrow \ 0
    m.eqK     = m.eqK \ 0
    m.compiled = 0
}

void _ms_addeq(string scalar s, real scalar type)
{
    struct msmodel scalar m
    m = _ms_fetch()
    _ms_addeq_m(m, s, type)
    _ms_put(m)
}

void _ms_dropeq(string scalar lab)
{
    struct msmodel scalar m
    real scalar   i, k
    real colvector keep

    m = _ms_fetch()
    _ms_need(m)
    k = 0
    for (i=1; i<=m.neq; i++) {
        if (m.eqlabel[i] == lab | _ms_lhsvar(m.eqlhs[i]) == lab) k = i
    }
    if (k == 0) _ms_err("equation " + lab + " not found")
    keep = (1::m.neq) :!= k
    m.eqlabel = select(m.eqlabel, keep)
    m.eqlhs   = select(m.eqlhs, keep)
    m.eqrhs   = select(m.eqrhs, keep)
    m.eqtype  = select(m.eqtype, keep)
    m.eqcoef  = select(m.eqcoef, keep)
    m.eqVrow  = select(m.eqVrow, keep)
    m.eqK     = select(m.eqK, keep)
    m.neq     = m.neq - 1
    m.compiled = 0
    _ms_put(m)
}

void _ms_setparam_m(struct msmodel scalar m, string scalar nm, real scalar val)
{
    real scalar k
    if (m.name == "") m.name = "macsim"
    if (!regexm(nm, "^[A-Za-z_][A-Za-z0-9_]*" + char(36))) _ms_err("invalid parameter name: " + nm)
    k = _ms_pindex(m, nm)
    if (k) m.pvals[k] = val
    else {
        m.pnames = m.pnames \ nm
        m.pvals  = m.pvals \ val
    }
    m.compiled = 0
}

void _ms_setparam(string scalar nm, real scalar val)
{
    struct msmodel scalar m
    m = _ms_fetch()
    _ms_setparam_m(m, nm, val)
    _ms_put(m)
}

void _ms_create(string scalar nm)
{
    struct msmodel scalar m
    _ms_init(m)
    m.name = nm
    _ms_put(m)
}

void _ms_declexog(string scalar vl)
{
    struct msmodel scalar m
    string rowvector v
    real scalar i

    m = _ms_fetch()
    if (m.name == "") m.name = "macsim"
    v = tokens(vl)
    for (i=1; i<=cols(v); i++) {
        if (!anyof(m.declexog, v[i])) m.declexog = m.declexog \ v[i]
    }
    m.compiled = 0
    _ms_put(m)
}

// =====================================================================
//  Compilation and block structure
// =====================================================================

void _ms_compile(struct msmodel scalar m)
{
    real matrix   PL, R
    real scalar   i, idx, kind, kmax
    real rowvector poly
    string scalar v

    if (m.neq == 0) _ms_err("model has no equations")
    m.vars    = J(0, 1, "")
    m.veq     = J(0, 1, .)
    m.eqvar   = J(m.neq, 1, .)
    m.lhskind = J(m.neq, 1, .)
    m.maxlag  = 0
    m.maxlead = 0
    m.maxleadx = 0
    PL = J(m.neq, 26, 0)
    kmax = 1
    for (i=1; i<=m.neq; i++) {
        _ms_parselhs(m.eqlhs[i], v, kind, poly)
        if (cols(poly) > 26) _ms_err("left-hand-side lag polynomial too long in equation " + m.eqlabel[i])
        if (_ms_vindex(m, v, 0) > 0) _ms_err("variable " + v + " is the dependent variable of more than one equation")
        idx = _ms_vindex(m, v, 1)
        m.veq[idx] = i
        m.eqvar[i] = idx
        m.lhskind[i] = kind
        PL[|i,1 \ i,cols(poly)|] = poly
        if (cols(poly) > kmax) kmax = cols(poly)
        if (cols(poly) - 1 > m.maxlag) m.maxlag = cols(poly) - 1
        if (kind == 3 & m.maxlag < 1) m.maxlag = 1
    }
    m.lhspoly = PL[|1,1 \ m.neq,kmax|]
    m.RPN = J(0, 3, .)
    m.rs  = J(m.neq, 1, .)
    m.re  = J(m.neq, 1, .)
    for (i=1; i<=m.neq; i++) {
        R = _ms_torpn(m, m.eqrhs[i], "equation " + m.eqlabel[i])
        m.rs[i] = rows(m.RPN) + 1
        m.RPN = m.RPN \ R
        m.re[i] = rows(m.RPN)
    }
    for (i=1; i<=rows(m.declexog); i++) {
        idx = _ms_vindex(m, m.declexog[i], 1)
        if (m.veq[idx] > 0) _ms_err(m.declexog[i] + " is declared exogenous but is determined by an equation")
    }
    _ms_order(m)
    m.compiled = 1
}

void _ms_order(struct msmodel scalar m)
{
    real matrix    A, Rm, Ro
    real colvector comp, anc, ord, self, idx, sz
    real scalar    n, i, k, j, nc, b0

    n = m.neq
    A = J(n, n, 0)
    self = J(n, 1, 0)
    for (i=1; i<=n; i++) {
        for (k=m.rs[i]; k<=m.re[i]; k++) {
            if (m.RPN[k,1] == 2 & m.RPN[k,3] == 0) {
                j = m.veq[m.RPN[k,2]]
                if (j > 0) {
                    if (j == i) self[i] = 1
                    else A[j,i] = 1
                }
            }
        }
    }
    Rm = (A + I(n)) :> 0
    do {
        Ro = Rm
        Rm = (Rm * Rm) :> 0
    } while (Rm != Ro)
    comp = J(n, 1, 0)
    nc = 0
    for (i=1; i<=n; i++) {
        if (comp[i] == 0) {
            nc = nc + 1
            idx = selectindex(Rm[i,.]' :& Rm[.,i])
            comp[idx] = J(rows(idx), 1, nc)
        }
    }
    anc = colsum(Rm)'
    ord = order((anc, comp, (1::n)), (1, 2, 3))
    m.border = ord
    // blocks
    m.blocks = J(0, 3, .)
    b0 = 1
    for (i=2; i<=n+1; i++) {
        if (i == n+1) {
            m.blocks = m.blocks \ (b0, n, 0)
        }
        else if (comp[ord[i]] != comp[ord[b0]]) {
            m.blocks = m.blocks \ (b0, i-1, 0)
            b0 = i
        }
    }
    m.nblocks = rows(m.blocks)
    for (k=1; k<=m.nblocks; k++) {
        if (m.blocks[k,2] > m.blocks[k,1]) m.blocks[k,3] = 1
        else if (self[ord[m.blocks[k,1]]]) m.blocks[k,3] = 1
    }
}

// =====================================================================
//  Evaluation
// =====================================================================

real scalar _ms_binop(real scalar code, real scalar x, real scalar y)
{
    if (code == 1)  return(x + y)
    if (code == 2)  return(x - y)
    if (code == 3)  return(x * y)
    if (code == 4)  return(x / y)
    if (code == 5)  return(x ^ y)
    if (code == 6)  return(x < y)
    if (code == 7)  return(x > y)
    if (code == 8)  return(x <= y)
    if (code == 9)  return(x >= y)
    if (code == 10) return(x == y)
    if (code == 11) return(x != y)
    if (code == 12) return(x != 0 & y != 0)
    if (code == 13) return(x != 0 | y != 0)
    return(.)
}

real scalar _ms_func(real scalar code, real rowvector a)
{
    if (code == 1)  return(ln(a[1]))
    if (code == 2)  return(exp(a[1]))
    if (code == 3)  return(sqrt(a[1]))
    if (code == 4)  return(abs(a[1]))
    if (code == 5)  return(min(a))
    if (code == 6)  return(max(a))
    if (code == 7) {
        if (a[1] != 0) return(a[2])
        return(a[3])
    }
    if (code == 8)  return(normal(a[1]))
    if (code == 9)  return(invlogit(a[1]))
    if (code == 10) return(log10(a[1]))
    return(.)
}

real scalar _ms_eval(real matrix R, real scalar r0, real scalar r1, real scalar t, real matrix Xc, struct msctx scalar c)
{
    real colvector st
    real rowvector a
    real scalar    sp, k, kd, lg, tt, x, y, na

    st = J(r1-r0+1, 1, .)
    sp = 0
    for (k=r0; k<=r1; k++) {
        kd = R[k,1]
        if (kd == 2) {
            lg = R[k,3]
            tt = t - lg
            if (lg == 0) x = Xc[t, R[k,2]]
            else if (tt < 1 | tt > rows(Xc)) x = .
            else if (lg > 0) {
                if (c.lagsrc) x = c.Xs[tt, R[k,2]]
                else x = Xc[tt, R[k,2]]
            }
            else {
                if (c.leadsrc) x = Xc[tt, R[k,2]]
                else x = c.Xf[tt, R[k,2]]
            }
            sp = sp + 1
            st[sp] = x
        }
        else if (kd == 1) {
            sp = sp + 1
            st[sp] = R[k,2]
        }
        else if (kd == 3) {
            sp = sp + 1
            st[sp] = c.P[R[k,2]]
        }
        else if (kd == 4) {
            y = st[sp]
            sp = sp - 1
            st[sp] = _ms_binop(R[k,2], st[sp], y)
        }
        else if (kd == 5) {
            st[sp] = -st[sp]
        }
        else if (kd == 6) {
            na = R[k,3]
            a = st[|sp-na+1 \ sp|]'
            sp = sp - na + 1
            st[sp] = _ms_func(R[k,2], a)
        }
    }
    return(st[1])
}

real scalar _ms_lagval(real matrix Xc, struct msctx scalar c, real scalar t, real scalar v)
{
    if (t < 1) return(.)
    if (c.lagsrc) return(c.Xs[t, v])
    return(Xc[t, v])
}

// value of the dependent variable implied by equation i at period t
real scalar _ms_g(struct msmodel scalar m, real scalar i, real scalar t, real matrix Xc, struct msctx scalar c)
{
    real scalar rhs, af, k, v, s, j, cj

    rhs = _ms_eval(m.RPN, m.rs[i], m.re[i], t, Xc, c)
    af = c.AF[t, i]
    if (af < .) rhs = rhs + af
    k = m.lhskind[i]
    v = m.eqvar[i]
    if (k == 0) return(rhs)
    if (k == 1) return(exp(rhs))
    if (k == 3) return(_ms_lagval(Xc, c, t-1, v) * exp(rhs))
    s = rhs
    for (j=2; j<=cols(m.lhspoly); j++) {
        cj = m.lhspoly[i,j]
        if (cj != 0) s = s - cj * _ms_lagval(Xc, c, t-j+1, v)
    }
    return(s / m.lhspoly[i,1])
}

// transformed left-hand side evaluated on data matrix X
real scalar _ms_lhsval(struct msmodel scalar m, real scalar i, real scalar t, real matrix X)
{
    real scalar k, v, s, j
    k = m.lhskind[i]
    v = m.eqvar[i]
    if (k == 0) return(X[t, v])
    if (k == 1) return(ln(X[t, v]))
    if (k == 3) {
        if (t < 2) return(.)
        return(ln(X[t, v]) - ln(X[t-1, v]))
    }
    s = 0
    for (j=1; j<=cols(m.lhspoly); j++) {
        if (m.lhspoly[i,j] != 0) {
            if (t-j+1 < 1) return(.)
            s = s + m.lhspoly[i,j] * X[t-j+1, v]
        }
    }
    return(s)
}

// =====================================================================
//  Data loading and scenarios
// =====================================================================

void _ms_loaddata(struct msmodel scalar m, real matrix X, real matrix AF, real colvector P)
{
    real rowvector vi
    real colvector a
    real scalar    j, i, k, T
    string scalar  nm

    vi = J(1, rows(m.vars), .)
    for (j=1; j<=rows(m.vars); j++) {
        vi[j] = _st_varindex(m.vars[j], 0)
        if (vi[j] >= .) _ms_err("variable " + m.vars[j] + " not found in the dataset")
        if (st_isstrvar(vi[j])) _ms_err("variable " + m.vars[j] + " is a string variable")
    }
    T = st_nobs()
    X = st_data(., vi)
    X = X \ J(m.maxleadx + m.maxlag + 1, cols(X), .)
    AF = J(rows(X), m.neq, 0)
    for (i=1; i<=m.neq; i++) {
        if (m.eqtype[i] == 1) {
            nm = _ms_afname(m.vars[m.eqvar[i]])
            k = _st_varindex(nm, 0)
            if (k < .) {
                a = editmissing(st_data(., k), 0)
                AF[|1,i \ T,i|] = a
            }
        }
    }
    P = m.pvals
}

string matrix _ms_scenrows(struct msmodel scalar m, string scalar sc)
{
    if (sc == "" | rows(m.scen) == 0) return(J(0, 5, ""))
    return(select(m.scen, m.scen[.,1] :== sc))
}

real colvector _ms_vardata(string scalar nm, string scalar ctx)
{
    real scalar k
    k = _st_varindex(nm, 0)
    if (k >= .) _ms_err("variable " + nm + " (" + ctx + ") not found")
    return(st_data(., k))
}

void _ms_applyrows(struct msmodel scalar m, string matrix S, real matrix X, real matrix AF, real colvector P, real colvector fixed, real matrix tg)
{
    real scalar    r, j, i, t, k, T, ins
    real colvector d
    string scalar  kd, a, b, cc

    T = st_nobs()
    fixed = J(rows(m.vars), 1, 0)
    tg = J(0, 2, .)
    for (r=1; r<=rows(S); r++) {
        kd = S[r,2]
        a  = S[r,3]
        b  = S[r,4]
        cc = S[r,5]
        if (kd == "over") {
            j = _ms_vindex(m, a, 0)
            if (j == 0) _ms_err("override: " + a + " is not a variable of the model")
            if (m.veq[j] > 0) _ms_err("override: " + a + " is endogenous; use fix() to exogenize it")
            d = _ms_vardata(b, "override of " + a)
            for (t=1; t<=T; t++) {
                if (d[t] < .) X[t, j] = d[t]
            }
        }
        else if (kd == "fix") {
            j = _ms_vindex(m, a, 0)
            if (j == 0) _ms_err("fix: " + a + " is not a variable of the model")
            if (m.veq[j] == 0) _ms_err("fix: " + a + " is already exogenous")
            fixed[j] = 1
            if (b != "") {
                d = _ms_vardata(b, "path for fixed " + a)
                for (t=1; t<=T; t++) {
                    if (d[t] < .) X[t, j] = d[t]
                }
            }
        }
        else if (kd == "target") {
            j = _ms_vindex(m, a, 0)
            if (j == 0) _ms_err("target: " + a + " is not a variable of the model")
            if (m.veq[j] == 0) _ms_err("target: " + a + " must be endogenous")
            ins = _ms_vindex(m, cc, 0)
            if (ins == 0) _ms_err("target: instrument " + cc + " is not a variable of the model")
            if (m.veq[ins] > 0) _ms_err("target: instrument " + cc + " must be exogenous")
            fixed[j] = 1
            d = _ms_vardata(b, "target path for " + a)
            for (t=1; t<=T; t++) {
                if (d[t] < .) X[t, j] = d[t]
            }
            tg = tg \ (j, ins)
        }
        else if (kd == "af") {
            j = _ms_vindex(m, a, 0)
            if (j == 0) _ms_err("addfactor: " + a + " is not a variable of the model")
            i = m.veq[j]
            if (i == 0) _ms_err("addfactor: " + a + " is exogenous")
            d = editmissing(_ms_vardata(b, "add-factor for " + a), 0)
            AF[|1,i \ T,i|] = d
        }
        else if (kd == "param") {
            k = _ms_pindex(m, a)
            if (k == 0) _ms_err("parameter " + a + " not found")
            P[k] = strtoreal(b)
        }
    }
}

void _ms_prep2(struct msmodel scalar m, string matrix S, real matrix Xr, real matrix AFr, real colvector Pr, real matrix Xb, struct msctx scalar c, real colvector E, real colvector U, real colvector skip, real scalar hastg)
{
    real matrix    AF, tg
    real colvector P, fixed, istg, inst
    real scalar    i, v, k

    Xb = Xr
    AF = AFr
    P  = Pr
    _ms_applyrows(m, S, Xb, AF, P, fixed, tg)
    c.AF = AF
    c.P  = P
    c.Xs = Xb
    c.Xf = Xb
    c.lagsrc  = 0
    c.leadsrc = 0
    c.errmsg  = ""
    istg = J(rows(m.vars), 1, 0)
    inst = J(rows(m.vars), 1, 0)
    for (k=1; k<=rows(tg); k++) {
        istg[tg[k,1]] = 1
        inst[tg[k,1]] = tg[k,2]
    }
    E = J(0, 1, .)
    U = J(0, 1, .)
    skip = J(m.neq, 1, 0)
    for (i=1; i<=m.neq; i++) {
        v = m.eqvar[i]
        if (fixed[v] & !istg[v]) {
            skip[i] = 1
            continue
        }
        E = E \ i
        if (istg[v]) U = U \ inst[v]
        else U = U \ v
    }
    hastg = (rows(tg) > 0)
}

void _ms_timeinfo(struct msctx scalar c)
{
    string scalar tvn
    tvn = st_local("timevar")
    c.tv = J(0, 1, .)
    c.tfmt = ""
    if (tvn != "") {
        c.tv = st_data(., tvn)
        c.tfmt = st_varformat(tvn)
    }
}

void _ms_prepare(struct msmodel scalar m, string matrix S, real matrix Xb, struct msctx scalar c, real colvector E, real colvector U, real colvector skip, real scalar hastg)
{
    real matrix    Xr, AFr
    real colvector Pr

    if (!m.compiled) _ms_compile(m)
    _ms_loaddata(m, Xr, AFr, Pr)
    _ms_prep2(m, S, Xr, AFr, Pr, Xb, c, E, U, skip, hastg)
    _ms_timeinfo(c)
}

void _ms_readopts(struct msmodel scalar m, struct msctx scalar c, real scalar re, real scalar term, real scalar stat)
{
    string scalar s

    s = strlower(st_local("method"))
    if (s == "" | s == "auto") c.method = 1
    else if (s == "newton") c.method = 2
    else if (s == "broyden") c.method = 3
    else if (s == "gaussseidel" | s == "gs") c.method = 4
    else _ms_err("method() must be auto, gaussseidel, newton or broyden")
    c.tol = strtoreal(st_local("tol"))
    if (c.tol >= . | c.tol <= 0) c.tol = 1e-9
    c.maxit = strtoreal(st_local("maxiter"))
    if (c.maxit >= . | c.maxit < 1) c.maxit = 500
    c.damp = strtoreal(st_local("damp"))
    if (c.damp >= . | c.damp < 0 | c.damp >= 1) c.damp = 0
    s = strlower(st_local("re"))
    if (s == "") re = (m.maxlead > 0 ? 2 : 0)
    else if (s == "none" | s == "off") re = 0
    else if (s == "fairtaylor" | s == "ft") re = 1
    else if (s == "stacked" | s == "stackedtime") re = 2
    else _ms_err("re() must be none, fairtaylor or stacked")
    s = strlower(st_local("terminal"))
    if (s == "" | s == "auto") term = 1
    else if (s == "constant") term = 2
    else if (s == "growth") term = 3
    else if (s == "linear") term = 4
    else if (s == "data") term = 5
    else _ms_err("terminal() must be auto, constant, growth, linear or data")
    stat = (st_local("static") != "")
}

// =====================================================================
//  Solvers
// =====================================================================

string scalar _ms_missmsg(struct msmodel scalar m, struct msctx scalar c, real scalar i, real scalar t)
{
    real scalar   k, lg, tt, x, isexo
    string scalar who, nm, msg

    // name the variables (with their period) that are missing in this equation
    who = ""
    isexo = 0
    for (k=m.rs[i]; k<=m.re[i]; k++) {
        if (m.RPN[k,1] == 2) {
            lg = m.RPN[k,3]
            tt = t - lg
            if (tt < 1 | tt > rows(c.Xs)) x = .
            else x = c.Xs[tt, m.RPN[k,2]]
            // endogenous values for the current or future periods are being solved for
            if (x >= . & (m.veq[m.RPN[k,2]] == 0 | lg > 0)) {
                nm = m.vars[m.RPN[k,2]] + " in " + (tt >= 1 & tt <= rows(c.tv) ? _ms_tstr(c, tt) : "a period outside the data")
                if (!strpos(who, nm)) who = who + (who == "" ? "" : ", ") + nm
                if (m.veq[m.RPN[k,2]] == 0) isexo = 1
            }
        }
        else if (m.RPN[k,1] == 3) {
            if (c.P[m.RPN[k,2]] >= .) {
                nm = "parameter " + m.pnames[m.RPN[k,2]]
                if (!strpos(who, nm)) who = who + (who == "" ? "" : ", ") + nm
            }
        }
    }
    msg = "equation " + m.eqlabel[i] + " yields a missing value in period " + _ms_tstr(c, t)
    if (who != "") {
        msg = msg + "; missing: " + who
        if (isexo) msg = msg + " (an exogenous variable has no value there: give it values for the whole solution period, e.g. replace v = v[_n-1] if missing(v))"
        else msg = msg + " (start the solution at the first period after the data, or fill the variable)"
    }
    else msg = msg + " (ln/sqrt of a non-positive number or division by zero)"
    return(msg)
}

real scalar _ms_resid(struct msmodel scalar m, real scalar t, real matrix Xc, struct msctx scalar c, real colvector E, real colvector r)
{
    real scalar k
    r = J(rows(E), 1, .)
    for (k=1; k<=rows(E); k++) {
        r[k] = Xc[t, m.eqvar[E[k]]] - _ms_g(m, E[k], t, Xc, c)
    }
    return(hasmissing(r))
}

real scalar _ms_newton(struct msmodel scalar m, real scalar t, real matrix Xc, struct msctx scalar c, real colvector E, real colvector U)
{
    real colvector r, r1, rj, x, dx, dxa
    real matrix    Jm
    real scalar    n, it, j, h, miss, nr0, lam, ls, ok, k

    n = rows(E)
    if (n == 0) return(0)
    Jm = J(n, n, .)
    for (it=1; it<=c.maxit; it++) {
        if (_ms_resid(m, t, Xc, c, E, r)) {
            for (k=1; k<=n; k++) {
                if (r[k] >= .) {
                    c.errmsg = _ms_missmsg(m, c, E[k], t)
                    return(1)
                }
            }
        }
        x = J(n, 1, .)
        for (j=1; j<=n; j++) x[j] = Xc[t, U[j]]
        if (max(abs(r) :/ rowmax((J(n,1,1), abs(x)))) < c.tol) return(0)
        if (it == 1 | c.method != 3) {
            for (j=1; j<=n; j++) {
                h = 1e-7 * max((1, abs(x[j])))
                Xc[t, U[j]] = x[j] + h
                miss = _ms_resid(m, t, Xc, c, E, rj)
                if (miss) {
                    h = -h
                    Xc[t, U[j]] = x[j] + h
                    miss = _ms_resid(m, t, Xc, c, E, rj)
                }
                Xc[t, U[j]] = x[j]
                if (miss) {
                    c.errmsg = "cannot compute Jacobian in period " + _ms_tstr(c, t)
                    return(3)
                }
                Jm[., j] = (rj - r) / h
            }
        }
        dx = lusolve(Jm, -r)
        if (hasmissing(dx)) {
            c.errmsg = "singular Jacobian in period " + _ms_tstr(c, t) + " (check that each instrument affects its target)"
            return(3)
        }
        nr0 = r' * r
        lam = 1
        ok = 0
        for (ls=1; ls<=30; ls++) {
            for (j=1; j<=n; j++) Xc[t, U[j]] = x[j] + lam * dx[j]
            miss = _ms_resid(m, t, Xc, c, E, r1)
            if (!miss) {
                if (r1' * r1 <= nr0 | ls == 30) {
                    ok = 1
                    break
                }
            }
            lam = lam / 2
        }
        if (!ok) {
            c.errmsg = "Newton step failed in period " + _ms_tstr(c, t)
            return(2)
        }
        if (c.method == 3) {
            dxa = lam * dx
            if (dxa' * dxa > 0) Jm = Jm + ((r1 - r) - Jm * dxa) * dxa' / (dxa' * dxa)
        }
    }
    if (_ms_resid(m, t, Xc, c, E, r) == 0) {
        x = J(n, 1, .)
        for (j=1; j<=n; j++) x[j] = Xc[t, U[j]]
        if (max(abs(r) :/ rowmax((J(n,1,1), abs(x)))) < c.tol) return(0)
    }
    c.errmsg = "Newton failed to converge in period " + _ms_tstr(c, t) + "; try maxiter(), damp() or other starting values; with target(), check that the instrument can reach that target value (a target far from the baseline, or one the instrument moves the wrong way, has no solution)"
    return(2)
}

real scalar _ms_period(struct msmodel scalar m, real scalar t, real matrix Xc, struct msctx scalar c, real colvector E, real colvector U, real colvector skip, real scalar hastg)
{
    real colvector eqs
    real scalar    bk, j, i, v, it, conv, dmax, old, nw, d, rc, bad, told, mold
    real rowvector sv, sv0

    for (j=1; j<=rows(U); j++) {
        if (Xc[t, U[j]] >= .) {
            if (t > 1) Xc[t, U[j]] = Xc[t-1, U[j]]
        }
        if (Xc[t, U[j]] >= .) Xc[t, U[j]] = 1
    }
    if (hastg | c.method == 2 | c.method == 3) return(_ms_newton(m, t, Xc, c, E, U))

    for (bk=1; bk<=m.nblocks; bk++) {
        eqs = m.border[|m.blocks[bk,1] \ m.blocks[bk,2]|]
        if (!m.blocks[bk,3]) {
            i = eqs[1]
            if (skip[i]) continue
            nw = _ms_g(m, i, t, Xc, c)
            if (nw >= .) {
                c.errmsg = _ms_missmsg(m, c, i, t)
                return(1)
            }
            Xc[t, m.eqvar[i]] = nw
            continue
        }
        eqs = select(eqs, skip[eqs] :== 0)
        if (rows(eqs) == 0) continue
        sv0 = Xc[t, m.eqvar[eqs]']
        conv = 0
        bad = 0
        for (it=1; it<=c.maxit; it++) {
            dmax = 0
            for (j=1; j<=rows(eqs); j++) {
                i = eqs[j]
                v = m.eqvar[i]
                old = Xc[t, v]
                nw = _ms_g(m, i, t, Xc, c)
                if (nw >= .) {
                    bad = i
                    break
                }
                if (c.damp > 0 & old < .) nw = c.damp * old + (1 - c.damp) * nw
                Xc[t, v] = nw
                if (old >= .) d = 1
                else d = abs(nw - old) / max((1, abs(old)))
                if (d > dmax) dmax = d
            }
            if (bad) break
            if (dmax < c.tol) {
                conv = 1
                break
            }
        }
        if (conv) {
            sv = Xc[t, m.eqvar[eqs]']
            told = c.tol
            mold = c.maxit
            c.tol = told * 1e-4
            c.maxit = 5
            rc = _ms_newton(m, t, Xc, c, eqs, m.eqvar[eqs])
            c.tol = told
            c.maxit = mold
            if (rc) {
                Xc[t, m.eqvar[eqs]'] = sv
                c.errmsg = ""
            }
            continue
        }
        if (!conv) {
            if (c.method == 4) {
                if (bad) c.errmsg = _ms_missmsg(m, c, bad, t)
                else c.errmsg = "Gauss-Seidel failed to converge in period " + _ms_tstr(c, t)
                return(2)
            }
            // Gauss-Seidel may have wandered off: Newton starts again from the starting values
            Xc[t, m.eqvar[eqs]'] = sv0
            rc = _ms_newton(m, t, Xc, c, eqs, m.eqvar[eqs])
            if (rc) return(rc)
        }
    }
    return(0)
}

real scalar _ms_periods(struct msmodel scalar m, real matrix Xc, struct msctx scalar c, real scalar b, real scalar e, real colvector E, real colvector U, real colvector skip, real scalar hastg)
{
    real scalar t, rc
    for (t=b; t<=e; t++) {
        rc = _ms_period(m, t, Xc, c, E, U, skip, hastg)
        if (rc) return(rc)
    }
    return(0)
}

void _ms_terminal(struct msmodel scalar m, real matrix X, real matrix Xb, real scalar e, real scalar rule, real colvector cl)
{
    real scalar r, k, j, x1, x0, rmax

    rmax = min((rows(X), e + m.maxleadx + 1))
    for (r=e+1; r<=rmax; r++) {
        for (k=1; k<=rows(cl); k++) {
            j = cl[k]
            if (rule == 1 | rule == 5) {
                if (Xb[r, j] < . | rule == 5) {
                    X[r, j] = Xb[r, j]
                    continue
                }
            }
            x1 = X[e, j]
            x0 = .
            if (e > 1) x0 = X[e-1, j]
            if (rule == 3 & x0 < . & x0 != 0 & x1 < .) X[r, j] = x1 * (x1 / x0)^(r - e)
            else if (rule == 4 & x0 < .) X[r, j] = x1 + (r - e) * (x1 - x0)
            else X[r, j] = x1
        }
    }
}

real colvector _ms_endcols(struct msmodel scalar m, real colvector U)
{
    real colvector cl
    real scalar j
    cl = selectindex(m.veq :> 0)
    for (j=1; j<=rows(U); j++) {
        if (!anyof(cl, U[j])) cl = cl \ U[j]
    }
    return(cl)
}

real scalar _ms_ftaylor(struct msmodel scalar m, real matrix Xc, real matrix Xb, struct msctx scalar c, real scalar b, real scalar e, real colvector E, real colvector U, real colvector skip, real scalar hastg, real scalar term)
{
    real colvector cl
    real matrix    D
    real scalar    o, rc, d, rmax, maxouter

    cl = _ms_endcols(m, U)
    c.leadsrc = 0
    _ms_terminal(m, Xc, Xb, e, term, cl)
    c.Xf = Xc
    rmax = min((rows(Xc), e + m.maxleadx))
    maxouter = max((c.maxit, 1000))
    for (o=1; o<=maxouter; o++) {
        rc = _ms_periods(m, Xc, c, b, e, E, U, skip, hastg)
        if (rc) return(rc)
        _ms_terminal(m, Xc, Xb, e, term, cl)
        D = abs(Xc[|b,1 \ rmax,cols(Xc)|] - c.Xf[|b,1 \ rmax,cols(Xc)|]) :/ (1 :+ abs(c.Xf[|b,1 \ rmax,cols(Xc)|]))
        d = max(editmissing(D[., cl'], 0))
        c.Xf = Xc
        if (d < c.tol * 10) return(0)
    }
    c.errmsg = "Fair-Taylor iterations did not converge; try re(stacked)"
    return(2)
}

real scalar _ms_sres(struct msmodel scalar m, real matrix Xc, struct msctx scalar c, real colvector E, real scalar s0, real scalar s1, real colvector r)
{
    real scalar s, k, n, p
    n = rows(E)
    r = J(n * (s1 - s0 + 1), 1, .)
    p = 0
    for (s=s0; s<=s1; s++) {
        for (k=1; k<=n; k++) {
            p = p + 1
            r[p] = Xc[s, m.eqvar[E[k]]] - _ms_g(m, E[k], s, Xc, c)
        }
    }
    return(hasmissing(r))
}

real scalar _ms_stacked(struct msmodel scalar m, real matrix Xc, real matrix Xb, struct msctx scalar c, real scalar b, real scalar e, real colvector E, real colvector U, real scalar term)
{
    real colvector cl, r, rs, x, dx, r1
    real matrix    Jm
    real scalar    n, T0, N, t, j, col, x0, h, s0, s1, q0, q1, it, nr0, lam, ls, ok, p, miss, k

    c.leadsrc = 1
    n = rows(E)
    T0 = e - b + 1
    N = n * T0
    if (N > 20000) _ms_err("stacked-time system too large (" + strofreal(N) + " unknowns); shorten the period")
    cl = _ms_endcols(m, U)
    for (t=b; t<=e; t++) {
        for (j=1; j<=n; j++) {
            if (Xc[t, U[j]] >= .) {
                if (t > 1) Xc[t, U[j]] = Xc[t-1, U[j]]
                if (Xc[t, U[j]] >= .) Xc[t, U[j]] = 1
            }
        }
    }
    _ms_terminal(m, Xc, Xb, e, term, cl)
    for (it=1; it<=c.maxit; it++) {
        miss = _ms_sres(m, Xc, c, E, b, e, r)
        if (miss) {
            for (p=1; p<=rows(r); p++) {
                if (r[p] >= .) {
                    k = mod(p-1, n) + 1
                    c.errmsg = _ms_missmsg(m, c, E[k], b + floor((p-1)/n))
                    return(1)
                }
            }
        }
        x = J(N, 1, .)
        for (t=b; t<=e; t++) {
            for (j=1; j<=n; j++) x[(t-b)*n + j] = Xc[t, U[j]]
        }
        if (max(abs(r) :/ (1 :+ abs(x))) < c.tol) return(0)
        Jm = J(N, N, 0)
        for (t=b; t<=e; t++) {
            for (j=1; j<=n; j++) {
                col = (t-b)*n + j
                x0 = Xc[t, U[j]]
                h = 1e-7 * max((1, abs(x0)))
                Xc[t, U[j]] = x0 + h
                if (t >= e-1) _ms_terminal(m, Xc, Xb, e, term, cl)
                s0 = max((b, t - m.maxleadx - 1))
                if (t >= e-1) s0 = max((b, min((s0, e - m.maxleadx - 1))))
                s1 = min((e, t + m.maxlag + 1))
                miss = _ms_sres(m, Xc, c, E, s0, s1, rs)
                Xc[t, U[j]] = x0
                if (t >= e-1) _ms_terminal(m, Xc, Xb, e, term, cl)
                if (miss) {
                    c.errmsg = "cannot compute stacked Jacobian near period " + _ms_tstr(c, t)
                    return(3)
                }
                q0 = (s0-b)*n + 1
                q1 = (s1-b+1)*n
                Jm[|q0,col \ q1,col|] = (rs - r[|q0 \ q1|]) / h
            }
        }
        dx = lusolve(Jm, -r)
        if (hasmissing(dx)) {
            c.errmsg = "singular stacked-time Jacobian (model may be indeterminate; check terminal conditions)"
            return(3)
        }
        nr0 = r' * r
        lam = 1
        ok = 0
        for (ls=1; ls<=30; ls++) {
            for (t=b; t<=e; t++) {
                for (j=1; j<=n; j++) Xc[t, U[j]] = x[(t-b)*n + j] + lam * dx[(t-b)*n + j]
            }
            _ms_terminal(m, Xc, Xb, e, term, cl)
            miss = _ms_sres(m, Xc, c, E, b, e, r1)
            if (!miss) {
                if (r1' * r1 <= nr0 | ls == 30) {
                    ok = 1
                    break
                }
            }
            lam = lam / 2
        }
        if (!ok) {
            c.errmsg = "stacked-time Newton step failed"
            return(2)
        }
    }
    c.errmsg = "stacked-time Newton did not converge; increase maxiter()"
    return(2)
}

real scalar _ms_run(struct msmodel scalar m, real matrix X, real matrix Xb, struct msctx scalar c, real scalar b, real scalar e, real colvector E, real colvector U, real colvector skip, real scalar hastg, real scalar re, real scalar term, real scalar stat)
{
    c.lagsrc = stat
    c.leadsrc = 0
    c.Xs = Xb
    c.Xf = Xb
    if (re == 2) {
        c.lagsrc = 0
        return(_ms_stacked(m, X, Xb, c, b, e, E, U, term))
    }
    if (re == 1) return(_ms_ftaylor(m, X, Xb, c, b, e, E, U, skip, hastg, term))
    return(_ms_periods(m, X, c, b, e, E, U, skip, hastg))
}

void _ms_putvar(string scalar nm, real colvector vals, real scalar replace)
{
    real scalar k
    if (strlen(nm) > 32) _ms_err("variable name " + nm + " too long; use a shorter suffix()")
    if (!regexm(nm, "^[A-Za-z_][A-Za-z0-9_]*" + char(36))) _ms_err(nm + " is not a valid variable name")
    k = _st_varindex(nm, 0)
    if (k < .) {
        // results of an earlier run with the same name are overwritten
    }
    else k = st_addvar("double", nm)
    st_store(., k, vals)
}

void _ms_putsol(struct msmodel scalar m, real matrix X, real matrix Xb, real scalar b, real scalar e, string scalar suffix, real colvector U, real scalar replace, real scalar actual)
{
    real colvector cl, vals
    real scalar    k, j, T

    T = st_nobs()
    cl = _ms_endcols(m, U)
    for (k=1; k<=rows(cl); k++) {
        j = cl[k]
        vals = J(T, 1, .)
        if (actual & b > 1) vals[|1 \ b-1|] = Xb[|1,j \ b-1,j|]
        vals[|b \ e|] = X[|b,j \ e,j|]
        _ms_putvar(m.vars[j] + suffix, vals, replace)
    }
}

// =====================================================================
//  Front-end: solve
// =====================================================================

void _ms_solve_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c
    real matrix    Xb, X
    real colvector E, U, skip
    real scalar    hastg, b, e, re, term, stat, rc
    string scalar  sc
    string matrix  S

    m = _ms_fetch()
    _ms_need(m)
    sc = st_local("scenario")
    if (!m.compiled) _ms_compile(m)
    S = _ms_scenrows(m, sc)
    if (sc != "" & sc != "base" & rows(S) == 0) _ms_err("scenario " + sc + " not defined")
    b = strtoreal(st_local("b"))
    e = strtoreal(st_local("e"))
    _ms_prepare(m, S, Xb, c, E, U, skip, hastg)
    _ms_readopts(m, c, re, term, stat)
    if (b - m.maxlag < 1) {
        if (m.maxlag > 0 & b <= m.maxlag) {
            printf("{txt}note: begin() leaves fewer than %g lag periods; lagged values before the sample are missing\n", m.maxlag)
        }
    }
    X = Xb
    rc = _ms_run(m, X, Xb, c, b, e, E, U, skip, hastg, re, term, stat)
    if (rc) _ms_err(c.errmsg)
    _ms_putsol(m, X, Xb, b, e, st_local("suffix"), U, st_local("replace") != "", st_local("actual") != "")
    _ms_put(m)
    _ms_rset_s("N_endog", sum(m.veq :> 0))
    _ms_rset_s("re", re)
    _ms_rset_l("method", (re == 2 ? "stacked-time Newton" : (re == 1 ? "Fair-Taylor" : (c.method == 1 ? "Gauss-Seidel/Newton" : (c.method == 2 ? "Newton" : (c.method == 3 ? "Broyden" : "Gauss-Seidel"))))))
}

// =====================================================================
//  Display helpers
// =====================================================================

void _ms_ptable(string colvector rl, string rowvector cl, real matrix M, string scalar fmt, string scalar title)
{
    real scalar c0, c1, i, j, w, chunk

    chunk = 6
    w = max((12, max(strlen(rl)) + 1))
    if (w > 24) w = 24
    if (title != "") printf("\n{txt}%s\n", title)
    for (c0=1; c0<=cols(M); c0=c0+chunk) {
        c1 = min((cols(M), c0 + chunk - 1))
        printf("{txt}{hline %g}{c TT}{hline %g}\n", w, 12*(c1-c0+1))
        printf("{txt}%" + strofreal(w) + "s{c |}", "")
        for (j=c0; j<=c1; j++) printf("{txt}%12s", abbrev(cl[j], 11))
        printf("\n{txt}{hline %g}{c +}{hline %g}\n", w, 12*(c1-c0+1))
        for (i=1; i<=rows(M); i++) {
            printf("{txt}%" + strofreal(w) + "s{c |}", abbrev(rl[i], w-1))
            for (j=c0; j<=c1; j++) printf("{res}%12s", strtrim(strofreal(M[i,j], fmt)))
            printf("\n")
        }
        printf("{txt}{hline %g}{c BT}{hline %g}\n", w, 12*(c1-c0+1))
    }
}

// Results are staged in Stata objects named MSR_<name> and listed in the
// global MS__RLIST; the macsim command posts them as r() when it finishes.
void _ms_rreg(string scalar ty, string scalar nm)
{
    st_global("MS__RLIST", st_global("MS__RLIST") + " " + ty + ":" + nm)
}

// drop staged results and empty the list
void _ms_rclean()
{
    string rowvector it
    string scalar ty, nm
    real scalar k, p
    it = tokens(st_global("MS__RLIST"))
    for (k=1; k<=cols(it); k++) {
        p = strpos(it[k], ":")
        if (p < 2) continue
        ty = substr(it[k], 1, p - 1)
        nm = "MSR_" + substr(it[k], p + 1, .)
        if (ty == "s") st_numscalar(nm, J(0, 0, .))
        else if (ty == "m") st_matrix(nm, J(0, 0, .))
        else if (ty == "l") st_global(nm, "")
    }
    st_global("MS__RLIST", "")
}

void _ms_rset_s(string scalar nm, real scalar v)
{
    st_numscalar("MSR_" + nm, v)
    _ms_rreg("s", nm)
}

void _ms_rset_l(string scalar nm, string scalar v)
{
    st_global("MSR_" + nm, v)
    _ms_rreg("l", nm)
}

void _ms_rmat(string scalar nm0, real matrix M, string colvector rl, string rowvector cl)
{
    string colvector r2
    string rowvector c2
    string scalar nm, base
    real scalar i
    base = nm0
    if (substr(base, 1, 2) == "r(") base = substr(base, 3, strlen(base) - 3)
    nm = "MSR_" + base
    r2 = rl
    c2 = cl
    for (i=1; i<=rows(r2); i++) r2[i] = _ms_cleanname(r2[i])
    for (i=1; i<=cols(c2); i++) c2[i] = _ms_cleanname(c2[i])
    st_matrix(nm, M)
    st_matrixrowstripe(nm, (J(rows(r2), 1, ""), r2))
    st_matrixcolstripe(nm, (J(cols(c2), 1, ""), c2'))
    _ms_rreg("m", base)
}

string scalar _ms_cleanname(string scalar s)
{
    string scalar t
    t = subinstr(s, " ", "_", .)
    t = subinstr(t, ".", "_", .)
    t = subinstr(t, ":", "_", .)
    if (t == "") t = "_"
    if (strlen(t) > 32) t = substr(t, 1, 32)
    return(t)
}

string colvector _ms_tlabels(struct msctx scalar c, real scalar b, real scalar e)
{
    string colvector l
    real scalar t
    l = J(e-b+1, 1, "")
    for (t=b; t<=e; t++) l[t-b+1] = _ms_tstr(c, t)
    return(l)
}

real colvector _ms_varlist(struct msmodel scalar m, string scalar vl, real scalar endogonly)
{
    string rowvector v
    real colvector   idx
    real scalar      i, j

    if (strtrim(vl) == "") return(selectindex(m.veq :> 0))
    v = tokens(vl)
    idx = J(0, 1, .)
    for (i=1; i<=cols(v); i++) {
        j = _ms_vindex(m, v[i], 0)
        if (j == 0) _ms_err(v[i] + " is not a variable of the model")
        if (endogonly & m.veq[j] == 0) _ms_err(v[i] + " is not endogenous")
        idx = idx \ j
    }
    return(idx)
}

real scalar _ms_obs(string scalar nm)
{
    real scalar x
    x = strtoreal(st_local(nm))
    return(x)
}

// =====================================================================
//  Describe and block structure
// =====================================================================

void _ms_describe()
{
    struct msmodel scalar m
    real colvector ex, en
    real scalar    i, ns, ni, nsim, k, sz
    string scalar  ty

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    en = selectindex(m.veq :> 0)
    ex = selectindex(m.veq :== 0)
    ns = sum(m.eqtype :== 1)
    ni = sum(m.eqtype :== 2)
    nsim = 0
    sz = 0
    for (k=1; k<=m.nblocks; k++) {
        if (m.blocks[k,3]) {
            nsim = nsim + 1
            sz = sz + m.blocks[k,2] - m.blocks[k,1] + 1
        }
    }
    printf("\n{txt}Model {res}%s\n", m.name)
    printf("{txt}{hline 60}\n")
    printf("{txt}  Equations            {res}%8.0f{txt}   (stochastic {res}%g{txt}, identities {res}%g{txt})\n", m.neq, ns, ni)
    printf("{txt}  Endogenous variables {res}%8.0f\n", rows(en))
    printf("{txt}  Exogenous variables  {res}%8.0f\n", rows(ex))
    printf("{txt}  Parameters           {res}%8.0f\n", rows(m.pnames))
    printf("{txt}  Maximum lag / lead   {res}%8.0f{txt} / {res}%g\n", m.maxlag, m.maxlead)
    printf("{txt}  Simultaneous blocks  {res}%8.0f{txt}   ({res}%g{txt} equations; {res}%g{txt} solved recursively)\n", nsim, sz, m.neq - sz)
    printf("{txt}  Forward-looking      {res}%8s\n", (m.maxlead > 0 ? "yes" : "no"))
    printf("{txt}  Scenarios defined    {res}%8.0f\n", rows(uniqrows(m.scen[.,1])))
    printf("{txt}{hline 60}\n")
    printf("{txt}Equations:\n")
    for (i=1; i<=m.neq; i++) {
        ty = (m.eqtype[i] == 1 ? "eq" : "id")
        printf("{txt}  %3.0f %s {res}%s{txt}: %s = %s\n", i, ty, m.eqlabel[i], m.eqlhs[i], m.eqrhs[i])
    }
    if (rows(ex)) {
        printf("{txt}Exogenous:{res}")
        for (i=1; i<=rows(ex); i++) printf(" %s", m.vars[ex[i]])
        printf("\n")
    }
    if (rows(m.pnames)) {
        printf("{txt}Parameters:\n")
        for (i=1; i<=rows(m.pnames); i++) printf("{txt}  %-24s {res}%12.0g\n", m.pnames[i], m.pvals[i])
    }
    _ms_rset_s("neq", m.neq)
    _ms_rset_s("n_endog", rows(en))
    _ms_rset_s("n_exog", rows(ex))
    _ms_rset_s("maxlag", m.maxlag)
    _ms_rset_s("maxlead", m.maxlead)
    _ms_rset_s("n_simblocks", nsim)
    _ms_rset_l("endog", _ms_inv(m.vars[en]'))
    _ms_rset_l("exog", (rows(ex) ? _ms_inv(m.vars[ex]') : ""))
    _ms_rset_l("name", m.name)
    _ms_put(m)
}

void _ms_blocks_ado()
{
    struct msmodel scalar m
    real scalar    k, i, j, q, fh
    real colvector eqs, kk
    string scalar  fn, typ, col

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    printf("\n{txt}Block structure (solution order)\n{hline 60}\n")
    for (k=1; k<=m.nblocks; k++) {
        eqs = m.border[|m.blocks[k,1] \ m.blocks[k,2]|]
        typ = (m.blocks[k,3] ? "simultaneous" : "recursive")
        printf("{txt}Block %3.0f  %-13s{res}", k, typ)
        for (i=1; i<=rows(eqs); i++) printf(" %s", m.vars[m.eqvar[eqs[i]]])
        printf("\n")
    }
    fn = st_local("dot")
    if (fn != "") {
        if (fileexists(fn)) {
            if (st_local("replace") == "") _ms_err("file " + fn + " already exists; specify replace")
            unlink(fn)
        }
        fh = fopen(fn, "w")
        fput(fh, "digraph macsim {")
        fput(fh, "  rankdir=LR; node [shape=box, fontname=Helvetica];")
        for (k=1; k<=m.nblocks; k++) {
            eqs = m.border[|m.blocks[k,1] \ m.blocks[k,2]|]
            col = (m.blocks[k,3] ? "lightsalmon" : "lightblue")
            for (i=1; i<=rows(eqs); i++) {
                fput(fh, "  " + m.vars[m.eqvar[eqs[i]]] + " [style=filled, fillcolor=" + col + "];")
            }
        }
        for (i=1; i<=m.neq; i++) {
            kk = J(0, 1, .)
            for (q=m.rs[i]; q<=m.re[i]; q++) {
                if (m.RPN[q,1] == 2 & m.RPN[q,3] == 0) {
                    j = m.RPN[q,2]
                    if (!anyof(kk, j) & j != m.eqvar[i]) {
                        kk = kk \ j
                        fput(fh, "  " + m.vars[j] + " -> " + m.vars[m.eqvar[i]] + ";")
                    }
                }
            }
        }
        fput(fh, "}")
        fclose(fh)
        printf("{txt}(dependency graph written to {res}%s{txt}; render with Graphviz)\n", fn)
    }
    _ms_rset_s("nblocks", m.nblocks)
    _ms_put(m)
}

// =====================================================================
//  Scenarios
// =====================================================================

void _ms_scen_add(string scalar nm, string scalar kind, string scalar a, string scalar b, string scalar cc)
{
    struct msmodel scalar m
    real scalar i
    real colvector keep

    m = _ms_fetch()
    _ms_need(m)
    if (!regexm(nm, "^[A-Za-z_][A-Za-z0-9_]*" + char(36))) _ms_err("invalid scenario name " + nm)
    // replace an existing entry of the same kind for the same object
    if (rows(m.scen)) {
        keep = J(rows(m.scen), 1, 1)
        for (i=1; i<=rows(m.scen); i++) {
            if (m.scen[i,1] == nm & m.scen[i,2] == kind & m.scen[i,3] == a) keep[i] = 0
        }
        m.scen = select(m.scen, keep)
    }
    m.scen = m.scen \ (nm, kind, a, b, cc)
    _ms_put(m)
}

void _ms_scen_drop(string scalar nm)
{
    struct msmodel scalar m
    m = _ms_fetch()
    if (rows(m.scen)) m.scen = select(m.scen, m.scen[.,1] :!= nm)
    _ms_put(m)
}

void _ms_scen_list()
{
    struct msmodel scalar m
    string colvector u
    string matrix    S
    real scalar      k, r

    m = _ms_fetch()
    if (rows(m.scen) == 0) {
        printf("{txt}(no scenarios defined; the baseline uses the data as they are)\n")
        return
    }
    u = uniqrows(m.scen[.,1])
    for (k=1; k<=rows(u); k++) {
        printf("{txt}Scenario {res}%s\n", u[k])
        S = select(m.scen, m.scen[.,1] :== u[k])
        for (r=1; r<=rows(S); r++) {
            if (S[r,2] == "over")   printf("{txt}    override  {res}%s{txt} <- %s\n", S[r,3], S[r,4])
            if (S[r,2] == "fix")    printf("{txt}    exogenize {res}%s{txt} %s\n", S[r,3], (S[r,4] != "" ? "<- " + S[r,4] : "(at data values)"))
            if (S[r,2] == "target") printf("{txt}    target    {res}%s{txt} = %s using instrument {res}%s\n", S[r,3], S[r,4], S[r,5])
            if (S[r,2] == "af")     printf("{txt}    addfactor {res}%s{txt} <- %s\n", S[r,3], S[r,4])
            if (S[r,2] == "param")  printf("{txt}    parameter {res}%s{txt} = %s\n", S[r,3], S[r,4])
        }
    }
    _ms_rset_l("scenarios", _ms_inv(u'))
}

// =====================================================================
//  Add-factors and residuals
// =====================================================================

real matrix _ms_reshist(struct msmodel scalar m, real matrix X, real colvector P, real scalar hb, real scalar he, real colvector sidx)
{
    struct msctx scalar cc
    real matrix    H
    real rowvector row
    real scalar    t, q, i

    cc.Xs = X
    cc.Xf = X
    cc.AF = J(rows(X), m.neq, 0)
    cc.P = P
    cc.lagsrc = 0
    cc.leadsrc = 0
    H = J(0, rows(sidx), .)
    for (t=hb; t<=he; t++) {
        row = J(1, rows(sidx), .)
        for (q=1; q<=rows(sidx); q++) {
            i = sidx[q]
            row[q] = _ms_lhsval(m, i, t, X) - _ms_eval(m.RPN, m.rs[i], m.re[i], t, X, cc)
        }
        if (!hasmissing(row)) H = H \ row
    }
    return(H)
}

void _ms_af_ado()
{
    struct msmodel scalar m
    struct msctx scalar   cc
    real matrix    X, AF
    real colvector P, a, sidx
    real scalar    hb, he, fb, fe, rho, q, i, t, T, last
    string scalar  rule

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    _ms_loaddata(m, X, AF, P)
    T = st_nobs()
    hb = _ms_obs("hb")
    he = _ms_obs("he")
    fb = _ms_obs("fb")
    fe = _ms_obs("fe")
    rule = st_local("rule")
    rho = strtoreal(st_local("rho"))
    cc.Xs = X
    cc.Xf = X
    cc.AF = J(rows(X), m.neq, 0)
    cc.P = P
    cc.lagsrc = 0
    cc.leadsrc = 0
    sidx = selectindex(m.eqtype :== 1)
    if (rows(sidx) == 0) _ms_err("model has no stochastic equations")
    for (q=1; q<=rows(sidx); q++) {
        i = sidx[q]
        a = J(T, 1, .)
        for (t=hb; t<=he; t++) {
            a[t] = _ms_lhsval(m, i, t, X) - _ms_eval(m.RPN, m.rs[i], m.re[i], t, X, cc)
        }
        if (fb < .) {
            last = 0
            for (t=he; t>=hb; t=t-1) {
                if (a[t] < .) {
                    last = a[t]
                    break
                }
            }
            for (t=fb; t<=fe; t++) {
                if (rule == "zero") a[t] = 0
                else if (rule == "hold") a[t] = last
                else if (rule == "decay") a[t] = last * rho^(t - fb + 1)
            }
        }
        _ms_putvar(_ms_afname(m.vars[m.eqvar[i]]), a, 1)
    }
    printf("{txt}(add-factors computed for {res}%g{txt} stochastic equations: variables _af_*)\n", rows(sidx))
    _ms_put(m)
}

// =====================================================================
//  Historical validation
// =====================================================================

real rowvector _ms_fitstats(real colvector a0, real colvector f0)
{
    real colvector a, f, e, sel, nz, da, df
    real scalar    n, mse, rmse, mae, mape, u1, sf, sa, rho, um, us, uc, dacc

    sel = (a0 :< .) :& (f0 :< .)
    a = select(a0, sel)
    f = select(f0, sel)
    n = rows(a)
    if (n < 2) return(J(1, 9, .))
    e = f - a
    mse = mean(e:^2)
    rmse = sqrt(mse)
    mae = mean(abs(e))
    nz = (a :!= 0)
    mape = .
    if (sum(nz)) mape = 100 * mean(abs(select(e, nz) :/ select(a, nz)))
    u1 = rmse / (sqrt(mean(f:^2)) + sqrt(mean(a:^2)))
    sf = sqrt(mean((f :- mean(f)):^2))
    sa = sqrt(mean((a :- mean(a)):^2))
    rho = .
    if (sf > 0 & sa > 0) rho = mean((f :- mean(f)) :* (a :- mean(a))) / (sf * sa)
    um = .
    us = .
    uc = .
    if (mse > 0) {
        um = (mean(f) - mean(a))^2 / mse
        us = (sf - sa)^2 / mse
        if (rho < .) uc = 2 * (1 - rho) * sf * sa / mse
    }
    da = a[|2 \ n|] - a[|1 \ n-1|]
    df = f[|2 \ n|] - f[|1 \ n-1|]
    dacc = 100 * mean(sign(da) :== sign(df))
    return((n, rmse, mae, mape, u1, um, us, uc, dacc))
}

void _ms_validate_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c
    real matrix    Xb, X, Sm
    real colvector E, U, skip, vl
    real scalar    hastg, b, e, re, term, stat, rc, k, j
    string colvector rl

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    b = _ms_obs("b")
    e = _ms_obs("e")
    _ms_prepare(m, J(0,5,""), Xb, c, E, U, skip, hastg)
    _ms_readopts(m, c, re, term, stat)
    if (st_local("addfactors") == "") c.AF = J(rows(Xb), m.neq, 0)
    X = Xb
    rc = _ms_run(m, X, Xb, c, b, e, E, U, skip, hastg, re, term, stat)
    if (rc) _ms_err(c.errmsg)
    vl = _ms_varlist(m, st_local("vars"), 1)
    Sm = J(rows(vl), 9, .)
    rl = J(rows(vl), 1, "")
    for (k=1; k<=rows(vl); k++) {
        j = vl[k]
        rl[k] = m.vars[j]
        Sm[k,.] = _ms_fitstats(Xb[|b,j \ e,j|], X[|b,j \ e,j|])
    }
    printf("\n{txt}Historical %s simulation, %s to %s%s\n", (stat ? "static (one-step-ahead)" : "dynamic"), _ms_tstr(c, b), _ms_tstr(c, e), (st_local("addfactors") == "" ? "  (add-factors set to zero)" : ""))
    _ms_ptable(rl, ("N", "RMSE", "MAE", "MAPE(%)", "Theil U1", "Bias UM"), Sm[|1,1 \ rows(Sm),6|], "%10.4g", "")
    _ms_ptable(rl, ("Var US", "Cov UC", "Dir.acc(%)"), Sm[|1,7 \ rows(Sm),9|], "%10.4g", "")
    _ms_rmat("r(stats)", Sm, rl, ("N", "RMSE", "MAE", "MAPE", "U1", "UM", "US", "UC", "diracc"))
    if (st_local("suffix") != "") _ms_putsol(m, X, Xb, b, e, st_local("suffix"), U, st_local("replace") != "", 1)
    _ms_put(m)
}

// =====================================================================
//  Stochastic simulation
// =====================================================================

real matrix _ms_sqrtm(real matrix S)
{
    real matrix    L, V
    real rowvector lam
    L = cholesky(S)
    if (!hasmissing(L)) return(L)
    symeigensystem(S, V, lam)
    lam = lam :* (lam :> 0)
    return(V * diag(sqrt(lam)))
}

real scalar _ms_pctile(real colvector y, real scalar p)
{
    real colvector s
    real scalar    n, h, lo, hi
    s = sort(y, 1)
    n = rows(s)
    if (n == 0) return(.)
    h = (n - 1) * p + 1
    lo = floor(h)
    hi = ceil(h)
    return(s[lo] + (h - lo) * (s[hi] - s[lo]))
}

void _ms_stoch_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c
    real matrix    Xb, X, X0, Xa, AFa, H, L, AF0, Y, Yk, LV
    real colvector E, U, skip, sidx, P0, Pa, cl, ok, pidx, z, vals
    real rowvector row
    real scalar    hastg, b, e, re, term, stat, rc, reps, r, t, q, k, T0, nf, i, kk, j, T, lev, ns, boot, dcoef, r0
    string scalar  sc, suf
    string matrix  S
    string rowvector pn

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    sc = st_local("scenario")
    S = _ms_scenrows(m, sc)
    if (sc != "" & sc != "base" & rows(S) == 0) _ms_err("scenario " + sc + " not defined")
    b = _ms_obs("b")
    e = _ms_obs("e")
    reps = _ms_obs("reps")
    lev = _ms_obs("level") / 100
    boot = (st_local("residuals") != "normal")
    dcoef = (st_local("coefficients") != "")
    suf = st_local("suffix")
    _ms_prepare(m, S, Xb, c, E, U, skip, hastg)
    _ms_readopts(m, c, re, term, stat)
    sidx = selectindex(m.eqtype :== 1)
    ns = rows(sidx)
    if (ns == 0) _ms_err("model has no stochastic equations")
    _ms_loaddata(m, Xa, AFa, Pa)
    H = _ms_reshist(m, Xa, Pa, _ms_obs("hb"), _ms_obs("he"), sidx)
    if (rows(H) < 3) _ms_err("fewer than 3 periods with complete residuals in the history range; check hbegin()/hend()")
    if (!boot) L = _ms_sqrtm(variance(H))
    AF0 = c.AF
    P0 = c.P
    cl = _ms_endcols(m, U)
    T0 = e - b + 1
    Y = J(reps, T0 * rows(cl), .)
    nf = 0
    // the deterministic solution is the starting point of every replication: each
    // replication then converges in a few iterations
    X0 = Xb
    if (_ms_run(m, X0, Xb, c, b, e, E, U, skip, hastg, re, term, stat)) X0 = Xb
    printf("{txt}(%g replications: ", reps)
    displayflush()
    for (r=1; r<=reps; r++) {
        if (mod(r, max((1, floor(reps/10)))) == 0) {
            printf("{txt}.")
            displayflush()
        }
        c.AF = AF0
        for (t=b; t<=e; t++) {
            if (boot) row = H[ceil(runiform(1,1) * rows(H)), .]
            else row = (L * rnormal(ns, 1, 0, 1))'
            for (q=1; q<=ns; q++) c.AF[t, sidx[q]] = AF0[t, sidx[q]] + row[q]
        }
        c.P = P0
        if (dcoef) {
            for (i=1; i<=m.neq; i++) {
                if (m.eqVrow[i] > 0 & m.eqK[i] > 0) {
                    pn = tokens(m.eqcoef[i])
                    kk = m.eqK[i]
                    pidx = J(kk, 1, .)
                    for (k=1; k<=kk; k++) pidx[k] = _ms_pindex(m, pn[k])
                    r0 = m.eqVrow[i]
                    LV = _ms_sqrtm(m.Vstore[|r0,1 \ r0+kk-1,kk|])
                    z = LV * rnormal(kk, 1, 0, 1)
                    for (k=1; k<=kk; k++) {
                        if (pidx[k] > 0) c.P[pidx[k]] = P0[pidx[k]] + z[k]
                    }
                }
            }
        }
        X = X0
        rc = _ms_run(m, X, Xb, c, b, e, E, U, skip, hastg, re, term, stat)
        if (rc) {
            nf = nf + 1
            continue
        }
        for (k=1; k<=rows(cl); k++) Y[|r,(k-1)*T0+1 \ r,k*T0|] = X[|b,cl[k] \ e,cl[k]|]'
    }
    printf("{txt} done)\n")
    ok = (rowmissing(Y) :== 0)
    if (sum(ok) < 2) _ms_err("fewer than 2 successful replications")
    Y = select(Y, ok)
    T = st_nobs()
    for (k=1; k<=rows(cl); k++) {
        j = cl[k]
        Yk = Y[|1,(k-1)*T0+1 \ rows(Y),k*T0|]
        vals = J(T, 1, .)
        vals[|b \ e|] = mean(Yk)'
        _ms_putvar(m.vars[j] + suf + "_mean", vals, st_local("replace") != "")
        vals[|b \ e|] = sqrt(diagonal(variance(Yk)))
        _ms_putvar(m.vars[j] + suf + "_sd", vals, st_local("replace") != "")
        for (t=1; t<=T0; t++) vals[b+t-1] = _ms_pctile(Yk[.,t], (1 - lev) / 2)
        _ms_putvar(m.vars[j] + suf + "_lo", vals, st_local("replace") != "")
        for (t=1; t<=T0; t++) vals[b+t-1] = _ms_pctile(Yk[.,t], 1 - (1 - lev) / 2)
        _ms_putvar(m.vars[j] + suf + "_hi", vals, st_local("replace") != "")
    }
    printf("{txt}Stochastic simulation: {res}%g{txt} replications ({res}%g{txt} failed), residuals by %s%s\n", rows(Y), nf, (boot ? "joint bootstrap of historical residuals" : "multivariate normal draws"), (dcoef ? ", coefficient uncertainty included" : ""))
    printf("{txt}Created <var>%s_mean, _sd, _lo, _hi ({res}%g%%{txt} band) for %g variables\n", suf, 100*lev, rows(cl))
    _ms_rset_s("reps", rows(Y))
    _ms_rset_s("failed", nf)
    _ms_rset_s("n_resid", rows(H))
    _ms_put(m)
}

// =====================================================================
//  Multipliers and impulse responses
// =====================================================================

void _ms_mult_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c, c1
    real matrix    Xb, X0, X1, X1s, Mx
    real colvector E, U, skip, vl, vals
    real scalar    hastg, b, e, re, term, stat, rc, size, pctshock, pctresp, trans, j, i, t, k, t1, T
    string scalar  shock, v, stub
    string matrix  S
    string rowvector cn

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    S = _ms_scenrows(m, st_local("scenario"))
    b = _ms_obs("b")
    e = _ms_obs("e")
    shock = st_local("shock")
    size = strtoreal(st_local("size"))
    pctshock = (st_local("pctshock") != "")
    pctresp = (st_local("pctresponse") != "")
    trans = (st_local("transient") != "")
    _ms_prepare(m, S, Xb, c, E, U, skip, hastg)
    _ms_readopts(m, c, re, term, stat)
    X0 = Xb
    rc = _ms_run(m, X0, Xb, c, b, e, E, U, skip, hastg, re, term, stat)
    if (rc) _ms_err("baseline: " + c.errmsg)
    c1 = c
    c1.AF = c.AF
    X1s = Xb
    t1 = (trans ? b : e)
    if (substr(shock, 1, 3) == "eq:") {
        v = substr(shock, 4, .)
        j = _ms_vindex(m, v, 0)
        if (j == 0) _ms_err(v + " is not a variable of the model")
        i = m.veq[j]
        if (i == 0) _ms_err(v + " is exogenous; shock it directly")
        for (t=b; t<=t1; t++) c1.AF[t, i] = c1.AF[t, i] + size
    }
    else {
        j = _ms_vindex(m, shock, 0)
        if (j == 0) _ms_err(shock + " is not a variable of the model")
        if (m.veq[j] > 0) _ms_err(shock + " is endogenous; use shock(eq:" + shock + ") to shock its equation")
        for (t=b; t<=t1; t++) {
            if (pctshock) X1s[t, j] = X1s[t, j] * (1 + size / 100)
            else X1s[t, j] = X1s[t, j] + size
        }
    }
    X1 = X1s
    rc = _ms_run(m, X1, X1s, c1, b, e, E, U, skip, hastg, re, term, stat)
    if (rc) _ms_err("shocked simulation: " + c1.errmsg)
    vl = _ms_varlist(m, st_local("vars"), 0)
    Mx = J(e - b + 1, rows(vl), .)
    cn = J(1, rows(vl), "")
    for (k=1; k<=rows(vl); k++) {
        j = vl[k]
        cn[k] = m.vars[j]
        for (t=b; t<=e; t++) {
            if (pctresp) Mx[t-b+1, k] = 100 * (X1[t, j] / X0[t, j] - 1)
            else Mx[t-b+1, k] = X1[t, j] - X0[t, j]
        }
    }
    printf("\n{txt}%s shock to {res}%s{txt} of size {res}%g%s{txt}, %s to %s\n", (trans ? "Transient (one-period)" : "Permanent"), shock, size, (pctshock ? "%" : ""), _ms_tstr(c, b), _ms_tstr(c, e))
    printf("{txt}Responses are %s\n", (pctresp ? "percent deviations from baseline" : "deviations from baseline (shocked - baseline)"))
    _ms_ptable(_ms_tlabels(c, b, e) \ "cumulative", cn, Mx \ colsum(Mx), "%10.4g", "")
    _ms_rmat("r(M)", Mx, _ms_tlabels(c, b, e), cn)
    stub = st_local("generate")
    if (stub != "") {
        T = st_nobs()
        for (k=1; k<=rows(vl); k++) {
            vals = J(T, 1, .)
            vals[|b \ e|] = Mx[., k]
            _ms_putvar(stub + m.vars[vl[k]], vals, st_local("replace") != "")
        }
    }
    _ms_put(m)
}

// =====================================================================
//  Attribution of scenario differences (Shapley or one-at-a-time)
// =====================================================================

string matrix _ms_mixrows(string matrix Sb, string matrix G, real colvector use)
{
    string matrix R
    real scalar   r, g, drop
    R = J(0, 5, "")
    for (r=1; r<=rows(Sb); r++) {
        drop = 0
        for (g=1; g<=rows(G); g++) {
            if (use[g] & Sb[r,2] == G[g,2] & Sb[r,3] == G[g,3]) drop = 1
        }
        if (!drop) R = R \ Sb[r,.]
    }
    for (g=1; g<=rows(G); g++) {
        if (use[g]) R = R \ G[g,.]
    }
    return(R)
}

void _ms_attrib_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c
    real matrix    Xr, AFr, Xb, X, F, A
    real colvector Pr, E, U, skip, vl, use, w
    real scalar    hastg, b, e, re, term, stat, rc, K, s, g, ns, T0, k, j, nv, shap, sz, q, i, f1
    string scalar  sb, sa
    string matrix  Sb, Sa, G
    string rowvector cn
    string colvector gl

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    sb = st_local("base")
    sa = st_local("alt")
    Sb = _ms_scenrows(m, sb)
    Sa = _ms_scenrows(m, sa)
    if (rows(Sa) == 0) _ms_err("scenario " + sa + " not defined")
    b = _ms_obs("b")
    e = _ms_obs("e")
    G = J(0, 5, "")
    for (i=1; i<=rows(Sa); i++) {
        f1 = 0
        for (k=1; k<=rows(Sb); k++) {
            if (Sa[i,2] == Sb[k,2] & Sa[i,3] == Sb[k,3] & Sa[i,4] == Sb[k,4] & Sa[i,5] == Sb[k,5]) f1 = 1
        }
        if (f1) continue
        if (Sa[i,2] == "fix" | Sa[i,2] == "target") _ms_err("attribution: scenario " + sa + " exogenizes or targets " + Sa[i,3] + " differently from " + (sb == "" ? "the baseline" : sb))
        G = G \ Sa[i,.]
    }
    K = rows(G)
    if (K == 0) _ms_err("scenarios do not differ")
    shap = (strlower(st_local("decomposition")) != "oneatatime")
    if (shap & K > 12) {
        printf("{txt}note: %g groups; using one-at-a-time attribution instead of Shapley\n", K)
        shap = 0
    }
    _ms_loaddata(m, Xr, AFr, Pr)
    _ms_timeinfo(c)
    vl = _ms_varlist(m, st_local("vars"), 1)
    nv = rows(vl)
    T0 = e - b + 1
    if (shap) ns = 2^K
    else ns = K + 2
    F = J(ns, T0 * nv, .)
    for (s=1; s<=ns; s++) {
        use = J(K, 1, 0)
        if (shap) {
            for (g=1; g<=K; g++) use[g] = mod(floor((s-1) / 2^(g-1)), 2)
        }
        else {
            if (s == 2) use = J(K, 1, 1)
            else if (s > 2) {
                use = J(K, 1, 1)
                use[s-2] = 0
            }
        }
        _ms_prep2(m, _ms_mixrows(Sb, G, use), Xr, AFr, Pr, Xb, c, E, U, skip, hastg)
        _ms_readopts(m, c, re, term, stat)
        X = Xb
        rc = _ms_run(m, X, Xb, c, b, e, E, U, skip, hastg, re, term, stat)
        if (rc) _ms_err(c.errmsg)
        for (k=1; k<=nv; k++) F[|s,(k-1)*T0+1 \ s,k*T0|] = X[|b,vl[k] \ e,vl[k]|]'
    }
    gl = J(K, 1, "")
    for (g=1; g<=K; g++) {
        if (G[g,2] == "af") gl[g] = "af:" + G[g,3]
        else gl[g] = G[g,3]
    }
    cn = gl' , ("total", (shap ? "residual" : "interaction"))
    for (k=1; k<=nv; k++) {
        A = J(T0, K + 2, 0)
        if (shap) {
            for (s=1; s<=ns; s++) {
                sz = 0
                for (g=1; g<=K; g++) sz = sz + mod(floor((s-1) / 2^(g-1)), 2)
                for (g=1; g<=K; g++) {
                    if (mod(floor((s-1) / 2^(g-1)), 2) == 0) {
                        q = s + 2^(g-1)
                        A[., g] = A[., g] + factorial(sz) * factorial(K - sz - 1) / factorial(K) * (F[|q,(k-1)*T0+1 \ q,k*T0|] - F[|s,(k-1)*T0+1 \ s,k*T0|])'
                    }
                }
            }
            A[., K+1] = (F[|ns,(k-1)*T0+1 \ ns,k*T0|] - F[|1,(k-1)*T0+1 \ 1,k*T0|])'
        }
        else {
            for (g=1; g<=K; g++) A[., g] = (F[|2,(k-1)*T0+1 \ 2,k*T0|] - F[|g+2,(k-1)*T0+1 \ g+2,k*T0|])'
            A[., K+1] = (F[|2,(k-1)*T0+1 \ 2,k*T0|] - F[|1,(k-1)*T0+1 \ 1,k*T0|])'
        }
        A[., K+2] = A[., K+1] - rowsum(A[|1,1 \ T0,K|])
        _ms_ptable(_ms_tlabels(c, b, e), cn, A, "%10.4g", "Attribution of " + m.vars[vl[k]] + ": " + sa + " minus " + (sb == "" ? "baseline" : sb) + (shap ? " (Shapley decomposition)" : " (one-at-a-time)"))
        _ms_rmat("r(A" + strofreal(k) + ")", A, _ms_tlabels(c, b, e), cn)
    }
    _ms_rset_l("vars", _ms_inv(m.vars[vl]'))
    _ms_rset_l("groups", _ms_inv(gl'))
    _ms_rset_s("solves", ns)
    _ms_put(m)
}

// =====================================================================
//  Equation-level explanation of a change between two solutions
// =====================================================================

real matrix _ms_solmat(struct msmodel scalar m, real matrix Xr, string scalar suf)
{
    real matrix    X
    real colvector d
    real scalar    j, k, t, T
    X = Xr
    if (suf == "") return(X)
    T = st_nobs()
    for (j=1; j<=rows(m.vars); j++) {
        k = _st_varindex(m.vars[j] + suf, 0)
        if (k < .) {
            d = st_data(., k)
            for (t=1; t<=T; t++) {
                if (d[t] < .) X[t, j] = d[t]
            }
        }
    }
    return(X)
}

void _ms_explain_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c
    real matrix    Xr, AFr, XA, XB, refs, Mx
    real colvector Pr
    real scalar    b, e, i, j, q, t, nr, tt, sv, fA, fB, d1, d2, k, l
    string scalar  v
    string colvector rl

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    v = st_local("var")
    j = _ms_vindex(m, v, 0)
    if (j == 0) _ms_err(v + " is not a variable of the model")
    i = m.veq[j]
    if (i == 0) _ms_err(v + " is exogenous")
    b = _ms_obs("b")
    e = _ms_obs("e")
    _ms_loaddata(m, Xr, AFr, Pr)
    _ms_timeinfo(c)
    XA = _ms_solmat(m, Xr, st_local("from"))
    XB = _ms_solmat(m, Xr, st_local("to"))
    c.AF = AFr
    c.P = Pr
    c.Xs = XA
    c.Xf = XA
    c.lagsrc = 0
    c.leadsrc = 1
    refs = J(0, 2, .)
    for (q=m.rs[i]; q<=m.re[i]; q++) {
        if (m.RPN[q,1] == 2) {
            if (rows(refs) == 0) refs = (m.RPN[q,2], m.RPN[q,3])
            else if (sum((refs[.,1] :== m.RPN[q,2]) :* (refs[.,2] :== m.RPN[q,3])) == 0) refs = refs \ (m.RPN[q,2], m.RPN[q,3])
        }
    }
    if (m.lhskind[i] == 3) refs = refs \ (j, 1)
    if (m.lhskind[i] == 2) {
        for (k=2; k<=cols(m.lhspoly); k++) {
            if (m.lhspoly[i,k] != 0) refs = refs \ (j, k-1)
        }
    }
    nr = rows(refs)
    rl = J(nr, 1, "")
    for (k=1; k<=nr; k++) {
        l = refs[k,2]
        if (l == 0) rl[k] = m.vars[refs[k,1]]
        else if (l > 0) rl[k] = "L" + (l > 1 ? strofreal(l) : "") + "." + m.vars[refs[k,1]]
        else rl[k] = "F" + (l < -1 ? strofreal(-l) : "") + "." + m.vars[refs[k,1]]
    }
    Mx = J(nr + 3, e - b + 1, .)
    for (t=b; t<=e; t++) {
        fA = _ms_g(m, i, t, XA, c)
        fB = _ms_g(m, i, t, XB, c)
        for (k=1; k<=nr; k++) {
            tt = t - refs[k,2]
            if (tt < 1 | tt > rows(XA)) {
                Mx[k, t-b+1] = 0
                continue
            }
            sv = XA[tt, refs[k,1]]
            XA[tt, refs[k,1]] = XB[tt, refs[k,1]]
            d1 = _ms_g(m, i, t, XA, c) - fA
            XA[tt, refs[k,1]] = sv
            sv = XB[tt, refs[k,1]]
            XB[tt, refs[k,1]] = XA[tt, refs[k,1]]
            d2 = fB - _ms_g(m, i, t, XB, c)
            XB[tt, refs[k,1]] = sv
            Mx[k, t-b+1] = (d1 + d2) / 2
        }
        Mx[nr+1, t-b+1] = fB - fA
        Mx[nr+2, t-b+1] = (fB - fA) - sum(Mx[|1,t-b+1 \ nr,t-b+1|])
        Mx[nr+3, t-b+1] = XB[t, j] - XA[t, j]
    }
    rl = rl \ "model change" \ "nonlinearity" \ "actual change"
    _ms_ptable(rl, _ms_tlabels(c, b, e)', Mx, "%10.4g", "Contributions to the change in " + v + " (equation " + m.eqlabel[i] + ")")
    printf("{txt}note: 'actual change' differs from 'model change' when add-factors or residuals differ\n")
    _ms_rmat("r(explain)", Mx, rl, _ms_tlabels(c, b, e)')
    _ms_put(m)
}

// =====================================================================
//  Optimal control (Levenberg-Marquardt on instrument paths)
// =====================================================================

real scalar _ms_ctrlobj(struct msmodel scalar m, struct msctx scalar c, real matrix Xb, real matrix X, real colvector z, real colvector ins, real colvector tvar, real matrix tpath, real colvector tw, real colvector lam, real scalar b, real scalar e, real colvector E, real colvector U, real colvector skip, real scalar hastg, real scalar re, real scalar term, real colvector res)
{
    real matrix    Xs
    real scalar    T0, k, t, p, rc, zp
    T0 = e - b + 1
    Xs = Xb
    for (k=1; k<=rows(ins); k++) {
        for (t=b; t<=e; t++) Xs[t, ins[k]] = z[(k-1)*T0 + t - b + 1]
    }
    X = Xs
    rc = _ms_run(m, X, Xs, c, b, e, E, U, skip, hastg, re, term, 0)
    if (rc) return(rc)
    res = J(rows(tvar)*T0 + rows(ins)*T0, 1, 0)
    p = 0
    for (k=1; k<=rows(tvar); k++) {
        for (t=b; t<=e; t++) {
            p = p + 1
            res[p] = sqrt(tw[k]) * (X[t, tvar[k]] - tpath[t, k])
        }
    }
    for (k=1; k<=rows(ins); k++) {
        for (t=b; t<=e; t++) {
            p = p + 1
            if (t == b) zp = Xb[b-1, ins[k]]
            else zp = z[(k-1)*T0 + t - b]
            if (lam[k] > 0 & zp < .) res[p] = sqrt(lam[k]) * (z[(k-1)*T0 + t - b + 1] - zp)
        }
    }
    if (hasmissing(res)) {
        c.errmsg = "missing target path or model value in the control period"
        return(1)
    }
    return(0)
}

void _ms_control_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c
    real matrix    Xb, X, X1, tpath, Jm, A, Xbest
    real colvector E, U, skip, ins, tvar, tw, lam, z, res, res1, zt, dz, U2, vals
    real scalar    hastg, b, e, re, term, stat, rc, T0, nz, k, t, it, mu, loss, loss0, loss1, h, j, T, maxit, accepted
    string rowvector tk, sk, parts
    string scalar  sc, suf
    string matrix  S

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    sc = st_local("scenario")
    S = _ms_scenrows(m, sc)
    b = _ms_obs("b")
    e = _ms_obs("e")
    if (b < 2) _ms_err("control period must start after the first observation")
    _ms_prepare(m, S, Xb, c, E, U, skip, hastg)
    _ms_readopts(m, c, re, term, stat)
    T = st_nobs()
    T0 = e - b + 1
    tk = tokens(st_local("instruments"))
    ins = J(cols(tk), 1, .)
    for (k=1; k<=cols(tk); k++) {
        ins[k] = _ms_vindex(m, tk[k], 0)
        if (ins[k] == 0) _ms_err("instrument " + tk[k] + " is not a variable of the model")
        if (m.veq[ins[k]] > 0) _ms_err("instrument " + tk[k] + " is endogenous; exogenize it in a scenario first")
    }
    tk = tokens(st_local("targets"))
    tvar = J(cols(tk), 1, .)
    tw = J(cols(tk), 1, 1)
    tpath = J(rows(Xb), cols(tk), .)
    for (k=1; k<=cols(tk); k++) {
        parts = tokens(subinstr(subinstr(tk[k], "=", " ", .), ":", " ", .))
        if (cols(parts) < 2) _ms_err("targets(): use var=value[:weight] or var=pathvar[:weight]")
        tvar[k] = _ms_vindex(m, parts[1], 0)
        if (tvar[k] == 0) _ms_err("target " + parts[1] + " is not a variable of the model")
        if (strtoreal(parts[2]) < .) tpath[., k] = J(rows(Xb), 1, strtoreal(parts[2]))
        else tpath[|1,k \ T,k|] = _ms_vardata(parts[2], "target path")
        if (cols(parts) >= 3) tw[k] = strtoreal(parts[3])
    }
    lam = J(rows(ins), 1, 0)
    sk = tokens(st_local("smooth"))
    for (k=1; k<=cols(sk); k++) {
        parts = tokens(subinstr(sk[k], ":", " ", .))
        if (cols(parts) == 1) lam = J(rows(ins), 1, strtoreal(parts[1]))
        else {
            for (j=1; j<=rows(ins); j++) {
                if (m.vars[ins[j]] == parts[1]) lam[j] = strtoreal(parts[2])
            }
        }
    }
    nz = rows(ins) * T0
    z = J(nz, 1, .)
    for (k=1; k<=rows(ins); k++) {
        for (t=b; t<=e; t++) {
            z[(k-1)*T0 + t - b + 1] = Xb[t, ins[k]]
            if (z[(k-1)*T0 + t - b + 1] >= .) z[(k-1)*T0 + t - b + 1] = Xb[b-1, ins[k]]
        }
    }
    rc = _ms_ctrlobj(m, c, Xb, X, z, ins, tvar, tpath, tw, lam, b, e, E, U, skip, hastg, re, term, res)
    if (rc) _ms_err(c.errmsg)
    loss0 = res' * res
    loss = loss0
    Xbest = X
    mu = 1e-3
    maxit = strtoreal(st_local("ctrliter"))
    if (maxit >= . | maxit < 1) maxit = 100
    for (it=1; it<=maxit; it++) {
        Jm = J(rows(res), nz, .)
        for (j=1; j<=nz; j++) {
            zt = z
            h = 1e-6 * max((1, abs(z[j])))
            zt[j] = z[j] + h
            rc = _ms_ctrlobj(m, c, Xb, X1, zt, ins, tvar, tpath, tw, lam, b, e, E, U, skip, hastg, re, term, res1)
            if (rc) _ms_err(c.errmsg)
            Jm[., j] = (res1 - res) / h
        }
        A = Jm' * Jm
        accepted = 0
        for (k=1; k<=20; k++) {
            dz = lusolve(A + mu * diag(diagonal(A) :+ 1e-12), -Jm' * res)
            if (hasmissing(dz)) {
                mu = mu * 10
                continue
            }
            zt = z + dz
            rc = _ms_ctrlobj(m, c, Xb, X1, zt, ins, tvar, tpath, tw, lam, b, e, E, U, skip, hastg, re, term, res1)
            if (!rc) {
                loss1 = res1' * res1
                if (loss1 < loss) {
                    accepted = 1
                    break
                }
            }
            mu = mu * 10
        }
        if (!accepted) break
        mu = max((mu / 10, 1e-12))
        z = zt
        res = res1
        Xbest = X1
        if ((loss - loss1) <= 1e-12 * (1 + loss)) {
            loss = loss1
            break
        }
        loss = loss1
    }
    suf = st_local("suffix")
    U2 = U
    for (k=1; k<=rows(ins); k++) {
        if (!anyof(U2, ins[k])) U2 = U2 \ ins[k]
        for (t=b; t<=e; t++) Xbest[t, ins[k]] = z[(k-1)*T0 + t - b + 1]
    }
    _ms_putsol(m, Xbest, Xb, b, e, suf, U2, st_local("replace") != "", 1)
    printf("\n{txt}Optimal control, %s to %s\n", _ms_tstr(c, b), _ms_tstr(c, e))
    printf("{txt}  Loss at starting paths {res}%14.6g\n", loss0)
    printf("{txt}  Loss at optimum        {res}%14.6g{txt}   (%g iterations)\n", loss, it)
    A = J(T0, rows(ins) + rows(tvar), .)
    for (k=1; k<=rows(ins); k++) A[., k] = z[|(k-1)*T0+1 \ k*T0|]
    for (k=1; k<=rows(tvar); k++) A[., rows(ins)+k] = Xbest[|b,tvar[k] \ e,tvar[k]|]
    _ms_ptable(_ms_tlabels(c, b, e), (m.vars[ins]', m.vars[tvar]'), A, "%10.4g", "Optimal instrument paths and controlled targets")
    _ms_rmat("r(path)", A, _ms_tlabels(c, b, e), (m.vars[ins]', m.vars[tvar]'))
    _ms_rset_s("loss", loss)
    _ms_rset_s("loss0", loss0)
    _ms_rset_s("iter", it)
    _ms_put(m)
}

// =====================================================================
//  Stability (eigenvalues of the linearized backward-looking system)
// =====================================================================

void _ms_stability_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c
    real matrix    Xr, AFr, X, D, A0i, C, R
    real colvector Pr, en, r0, r1, mods, o
    complex rowvector ev
    real scalar    t, n, p, k, j, q, h, sv, nun, nur, i, pos
    real matrix    sc0
    string colvector rl

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    t = _ms_obs("t")
    _ms_loaddata(m, Xr, AFr, Pr)
    _ms_timeinfo(c)
    X = _ms_solmat(m, Xr, st_local("suffix"))
    c.AF = AFr
    c.P = Pr
    c.Xs = X
    c.Xf = X
    c.lagsrc = 0
    c.leadsrc = 1
    n = m.neq
    p = max((1, m.maxlag))
    if (t - p < 1) _ms_err("period too early: need " + strofreal(p) + " lags")
    en = m.eqvar
    r0 = J(n, 1, .)
    for (i=1; i<=n; i++) r0[i] = X[t, en[i]] - _ms_g(m, i, t, X, c)
    if (hasmissing(r0)) _ms_err("model cannot be evaluated at period " + _ms_tstr(c, t) + "; supply a solution with suffix()")
    D = J(n, n*(p+1), 0)
    for (k=0; k<=p; k++) {
        for (j=1; j<=n; j++) {
            sv = X[t-k, en[j]]
            h = 1e-6 * max((1, abs(sv)))
            X[t-k, en[j]] = sv + h
            r1 = J(n, 1, .)
            for (i=1; i<=n; i++) r1[i] = X[t, en[i]] - _ms_g(m, i, t, X, c)
            X[t-k, en[j]] = sv
            D[., k*n + j] = (r1 - r0) / h
        }
    }
    if (st_local("levels") == "") {
        sc0 = J(n, p+1, 1)
        for (j=1; j<=n; j++) {
            pos = 1
            for (k=0; k<=p; k++) {
                if (!(X[t-k, en[j]] > 0 & X[t-k, en[j]] < .)) pos = 0
            }
            if (pos) {
                for (k=0; k<=p; k++) {
                    sc0[j, k+1] = X[t-k, en[j]]
                }
            }
        }
        for (k=0; k<=p; k++) {
            for (i=1; i<=n; i++) {
                for (j=1; j<=n; j++) {
                    D[i, k*n+j] = D[i, k*n+j] * sc0[j, k+1] / sc0[i, 1]
                }
            }
        }
    }
    A0i = luinv(D[|1,1 \ n,n|])
    if (hasmissing(A0i)) _ms_err("contemporaneous Jacobian is singular")
    C = J(n*p, n*p, 0)
    for (k=1; k<=p; k++) C[|1,(k-1)*n+1 \ n,k*n|] = -A0i * D[|1,k*n+1 \ n,(k+1)*n|]
    if (p > 1) C[|n+1,1 \ n*p,n*(p-1)|] = I(n*(p-1))
    ev = eigenvalues(C)
    mods = abs(ev)'
    o = order(-mods, 1)
    R = (Re(ev)', Im(ev)', mods)
    R = R[o, .]
    nun = sum(mods :> 1.01)
    nur = sum(abs(mods :- 1) :<= 0.01)
    printf("\n{txt}Stability of the linearized model at %s (companion matrix of order %g, %s)\n", _ms_tstr(c, t), n*p, (st_local("levels") == "" ? "proportional deviations" : "levels"))
    printf("{txt}  Largest modulus        {res}%12.6f\n", R[1,3])
    printf("{txt}  Roots outside unit circle {res}%9.0f\n", nun)
    printf("{txt}  Unit roots (|z|=1 +/- 0.01) {res}%6.0f\n", nur)
    if (nun == 0 & nur == 0) printf("{txt}  The model is dynamically stable around this point.\n")
    else if (nun == 0) printf("{txt}  No explosive roots; unit roots reflect accumulation identities or persistent levels.\n")
    else printf("{err}  The model is dynamically unstable around this point.\n")
    if (m.maxlead > 0) printf("{txt}  note: leads are held fixed; for forward-looking models check determinacy by solving with re(stacked)\n")
    k = min((rows(R), 10))
    rl = J(k, 1, "")
    for (i=1; i<=k; i++) rl[i] = strofreal(i)
    _ms_ptable(rl, ("real", "imaginary", "modulus"), R[|1,1 \ k,3|], "%10.5f", "Largest eigenvalues")
    _ms_rmat("r(eig)", R, strofreal(1::rows(R)), ("real", "imag", "modulus"))
    _ms_rset_s("maxmod", R[1,3])
    _ms_rset_s("n_unstable", nun)
    _ms_rset_s("n_unit", nur)
    _ms_put(m)
}

// =====================================================================
//  Parameter sensitivity
// =====================================================================

void _ms_sens_ado()
{
    struct msmodel scalar m
    struct msctx scalar   c, c1
    real matrix    Xb, X0, X1, Se, Sa
    real colvector E, U, skip, vl, pl
    real scalar    hastg, b, e, re, term, stat, rc, step, k, j, p0, dp
    string rowvector pt
    string colvector rl
    string matrix  S

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    if (rows(m.pnames) == 0) _ms_err("model has no parameters")
    S = _ms_scenrows(m, st_local("scenario"))
    b = _ms_obs("b")
    e = _ms_obs("e")
    step = strtoreal(st_local("step"))
    if (step >= . | step <= 0) step = 1
    _ms_prepare(m, S, Xb, c, E, U, skip, hastg)
    _ms_readopts(m, c, re, term, stat)
    X0 = Xb
    rc = _ms_run(m, X0, Xb, c, b, e, E, U, skip, hastg, re, term, stat)
    if (rc) _ms_err(c.errmsg)
    pt = tokens(st_local("params"))
    if (cols(pt) == 0) pl = (1::rows(m.pnames))
    else {
        pl = J(cols(pt), 1, .)
        for (k=1; k<=cols(pt); k++) {
            pl[k] = _ms_pindex(m, pt[k])
            if (pl[k] == 0) _ms_err("parameter " + pt[k] + " not found")
        }
    }
    vl = _ms_varlist(m, st_local("vars"), 1)
    Se = J(rows(pl), rows(vl), .)
    Sa = J(rows(pl), rows(vl), .)
    rl = m.pnames[pl]
    for (k=1; k<=rows(pl); k++) {
        c1 = c
        p0 = c.P[pl[k]]
        if (p0 != 0) {
            c1.P[pl[k]] = p0 * (1 + step / 100)
            dp = step
        }
        else {
            c1.P[pl[k]] = step / 100
            dp = .
        }
        X1 = Xb
        rc = _ms_run(m, X1, Xb, c1, b, e, E, U, skip, hastg, re, term, stat)
        if (rc) {
            printf("{txt}note: model fails to solve when %s is perturbed\n", rl[k])
            continue
        }
        for (j=1; j<=rows(vl); j++) {
            if (dp < .) {
                Se[k,j] = 100 * (X1[e, vl[j]] / X0[e, vl[j]] - 1) / dp
                Sa[k,j] = mean(100 * (X1[|b,vl[j] \ e,vl[j]|] :/ X0[|b,vl[j] \ e,vl[j]|] :- 1) / dp)
            }
            else {
                Se[k,j] = (X1[e, vl[j]] - X0[e, vl[j]]) / (step / 100)
                Sa[k,j] = mean((X1[|b,vl[j] \ e,vl[j]|] - X0[|b,vl[j] \ e,vl[j]|]) / (step / 100))
            }
        }
    }
    _ms_ptable(rl, m.vars[vl]', Se, "%10.4f", "Elasticities at " + _ms_tstr(c, e) + " (% change in variable per 1% change in parameter)")
    _ms_rmat("r(elast)", Se, rl, m.vars[vl]')
    _ms_rmat("r(elast_avg)", Sa, rl, m.vars[vl]')
    printf("{txt}note: parameters equal to zero are perturbed to %g and reported as derivatives\n", step/100)
    _ms_put(m)
}

// =====================================================================
//  Equations from estimation results
// =====================================================================

// cointegrating relation n of a vec model, lagged by the operator op (e.g. "L")
string scalar _ms_ceexpr(struct msmodel scalar m, real scalar n, string scalar op)
{
    real rowvector be
    string matrix  bs
    string scalar  ex, pn, ce
    real scalar    k

    be = st_matrix("e(beta)")
    bs = st_matrixcolstripe("e(beta)")
    if (cols(be) == 0) _ms_err("e(beta) not found; cannot expand the cointegrating equation")
    ce = "_ce" + strofreal(n)
    ex = ""
    for (k=1; k<=cols(be); k++) {
        if (bs[k,1] != ce) continue
        if (be[k] == 0) continue
        if (bs[k,2] == "_trend") _ms_err("vec models with a trend in the cointegrating equation are not supported; use trend(constant), trend(rconstant) or trend(none)")
        pn = "_b" + ce + "_" + strofreal(k)
        _ms_setparam_m(m, pn, be[k])
        if (bs[k,2] == "_cons") ex = ex + (ex == "" ? "" : " + ") + pn
        else ex = ex + (ex == "" ? "" : " + ") + pn + "*" + op + "." + bs[k,2]
    }
    if (ex == "") _ms_err("cointegrating equation " + ce + " has no coefficients")
    return("(" + ex + ")")
}

void _ms_fromest(string scalar lab0, string scalar pre0, string scalar addt, string scalar bmat, string scalar vmat, string scalar shk)
{
    struct msmodel scalar m
    real rowvector bv
    real matrix    V, Vs, Vk, C, A, B, Sg
    string matrix  cs
    string colvector ueq, sn
    string rowvector dv, dvc
    real colvector sel, use
    real scalar    g, q, cnt, multi, i, k, r0, isvec, issvar, gi, j, nsh
    string scalar  depv, lab, nm, t2, term, rhs, pname, plist, pre, cmd, bname, vname, op, newv, shname

    m = _ms_fetch()
    if (m.name == "") m.name = "macsim"
    cmd = st_global("e(cmd)")
    if (cmd == "arima" | cmd == "arch" | cmd == "dsge" | cmd == "dsgenl") {
        _ms_err("e(cmd)=" + cmd + " is not supported here; for dsge and dsgenl use macsim dsge")
    }
    isvec = (cmd == "vec")
    issvar = (cmd == "svar")
    bname = "e(b)"
    vname = "e(V)"
    if (issvar) {
        bname = "e(b_var)"
        vname = "e(V_var)"
    }
    if (bmat != "") bname = bmat
    if (vmat != "") vname = vmat
    bv = st_matrix(bname)
    if (cols(bv) == 0) _ms_err("coefficient vector " + bname + " not found")
    if (rows(bv) != 1) _ms_err(bname + " must be a row vector")
    cs = st_matrixcolstripe(bname)
    V = st_matrix(vname)
    if (rows(V) != cols(bv) | cols(V) != cols(bv)) V = J(cols(bv), cols(bv), 0)
    ueq = J(0, 1, "")
    for (q=1; q<=rows(cs); q++) {
        if (!anyof(ueq, cs[q,1])) ueq = ueq \ cs[q,1]
    }
    if (isvec) dv = tokens(st_global("e(endog)"))
    else dv = tokens(st_global("e(depvar)"))
    // svar (and some multi-equation commands) do not list all dependent variables in e(depvar)
    if ((issvar | (rows(ueq) > 1 & bmat == "")) & cols(dv) != rows(ueq) & !isvec) dv = ueq'
    // a user matrix (bmatrix(), e.g. bayes: e(mean)): equations named after variables in the data
    if (bmat != "" & !isvec) {
        cnt = 0
        for (g=1; g<=rows(ueq); g++) {
            for (j=1; j<=cols(dv); j++) {
                if (dv[j] == ueq[g] | subinstr(dv[j], ".", "_", .) == ueq[g]) cnt = cnt + 1
            }
        }
        if (cnt == 0) {
            dv = J(1, 0, "")
            for (g=1; g<=rows(ueq); g++) {
                if (ueq[g] != "") {
                    if (_st_varindex(ueq[g], 0) < .) dv = (dv, ueq[g])
                }
            }
            if (cols(dv) == 0 & rows(ueq) == 1) dv = tokens(st_global("e(depvar)"))
        }
    }
    dvc = dv
    for (j=1; j<=cols(dv); j++) {
        if (isvec) dvc[j] = "D_" + subinstr(dv[j], ".", "_", .)
        else dvc[j] = subinstr(dv[j], ".", "_", .)
    }
    // structural or orthogonalized shocks
    nsh = 0
    C = J(0, 0, .)
    if (issvar & shk != "none") {
        A = st_matrix("e(A)")
        B = st_matrix("e(B)")
        if (rows(A) == 0 | rows(B) == 0) _ms_err("e(A) and e(B) not found after svar")
        C = luinv(A) * B
        if (hasmissing(C)) _ms_err("cannot compute inv(A)*B from the svar estimates")
        nsh = cols(C)
    }
    else if (shk == "cholesky") {
        Sg = st_matrix("e(Sigma)")
        if (rows(Sg) == 0) _ms_err("e(Sigma) not found; cholesky requires var or vec estimates")
        C = cholesky(Sg)
        if (hasmissing(C)) _ms_err("e(Sigma) is not positive definite")
        nsh = cols(C)
    }
    if (nsh > 0 & nsh != cols(dv)) _ms_err("the number of shocks does not match the number of dependent variables")
    newv = ""
    for (j=1; j<=nsh; j++) newv = newv + " shk_" + _ms_cleanname(dvc[j])
    multi = (rows(ueq) > 1)
    for (g=1; g<=rows(ueq); g++) {
        gi = 0
        for (j=1; j<=cols(dvc); j++) {
            if (dvc[j] == ueq[g] | dv[j] == ueq[g]) gi = j
        }
        if (multi) {
            if (gi == 0 & (bmat != "" | isvec)) {
                // free parameters such as sigma2 after bayes have no equation name
                if (ueq[g] != "") printf("{txt}  (equation %s skipped: not a dependent variable)\n", ueq[g])
                continue
            }
            if (gi == 0) depv = ueq[g]
            else if (isvec) depv = "D." + dv[gi]
            else depv = dv[gi]
        }
        else {
            depv = dv[1]
            gi = 1
        }
        lab = _ms_cleanname(_ms_lhsvar(depv))
        if (lab0 != "" & !multi) lab = lab0
        pre = (pre0 != "" ? pre0 : "_b_" + lab + "_")
        sel = selectindex(cs[.,1] :== ueq[g])
        rhs = ""
        plist = ""
        cnt = 0
        use = J(0, 1, .)
        for (k=1; k<=rows(sel); k++) {
            q = sel[k]
            nm = cs[q,2]
            if (regexm(nm, "(^|[0-9])o\.") | regexm(nm, "^[0-9]+b\.")) continue
            if (bv[q] == 0 & V[q,q] == 0) continue
            if (regexm(nm, "^[0-9]+\.") | regexm(nm, "#[0-9]+\.")) {
                _ms_err("factor variables (" + nm + ") are not supported; create indicator variables first")
            }
            cnt = cnt + 1
            use = use \ q
            pname = pre + strofreal(cnt)
            _ms_setparam_m(m, pname, bv[q])
            if (nm == "_cons") term = pname
            else if (regexm(nm, "^([A-Za-z0-9]*)\._ce([0-9]+)" + char(36))) {
                op = regexs(1)
                term = pname + "*" + _ms_ceexpr(m, strtoreal(regexs(2)), op)
            }
            else if (regexm(nm, "^_ce([0-9]+)" + char(36))) {
                _ms_err("contemporaneous cointegrating term " + nm + " is not supported")
            }
            else {
                t2 = subinstr(nm, "c.", "", .)
                t2 = subinstr(t2, "#", "*", .)
                term = pname + "*" + t2
            }
            rhs = rhs + (rhs == "" ? "" : " + ") + term
            plist = plist + (plist == "" ? "" : " ") + pname
        }
        if (rhs == "") _ms_err("no usable coefficients for " + depv)
        if (nsh > 0 & gi > 0) {
            for (j=1; j<=nsh; j++) {
                if (C[gi, j] == 0) continue
                shname = "_s_" + lab + "_" + strofreal(j)
                _ms_setparam_m(m, shname, C[gi, j])
                rhs = rhs + " + " + shname + "*shk_" + _ms_cleanname(dvc[j])
            }
        }
        if (strtrim(addt) != "") rhs = rhs + " + " + strtrim(addt)
        _ms_addeq_m(m, lab + ": " + depv + " = " + rhs, 1)
        // locate the equation and store coefficient covariance
        for (i=1; i<=m.neq; i++) {
            if (m.eqlabel[i] == lab) break
        }
        Vk = V[use, use]
        if (cols(m.Vstore) < cnt) m.Vstore = (m.Vstore, J(rows(m.Vstore), cnt - cols(m.Vstore), 0))
        r0 = rows(m.Vstore) + 1
        Vs = Vk
        if (cols(m.Vstore) > cnt) Vs = (Vk, J(cnt, cols(m.Vstore) - cnt, 0))
        m.Vstore = m.Vstore \ Vs
        m.eqcoef[i] = plist
        m.eqVrow[i] = r0
        m.eqK[i] = cnt
        printf("{txt}  added equation {res}%s{txt}: %s = %s\n", lab, depv, rhs)
    }
    if (nsh > 0) printf("{txt}  shocks: {res}%s{txt} (shock one of them with {cmd:macsim multiplier, shock()})\n", strtrim(newv))
    st_local("ms_newvars", strtrim(newv))
    m.compiled = 0
    _ms_put(m)
}

// linear solution of a DSGE model: states x(t) = H*x(t-1) + shocks, controls y(t) = G*x(t)
void _ms_fromdsge(string scalar Gn, string scalar Hn, string scalar pre)
{
    struct msmodel scalar m
    real matrix    G, H
    string colvector ctl, st, st2
    string matrix  S1, S2, S3
    string scalar  rhs, pn, newv, v
    real scalar    i, j

    m = _ms_fetch()
    if (m.name == "") m.name = "dsge"
    G = st_matrix(Gn)
    H = st_matrix(Hn)
    if (rows(H) == 0 | cols(H) != rows(H)) _ms_err("transition matrix not found or not square")
    if (rows(G) > 0 & cols(G) != cols(H)) _ms_err("policy and transition matrices do not conform")
    S1 = st_matrixrowstripe(Hn)
    S2 = st_matrixcolstripe(Hn)
    st = S1[., 2]
    st2 = S2[., 2]
    ctl = J(0, 1, "")
    if (rows(G) > 0) {
        S3 = st_matrixrowstripe(Gn)
        ctl = S3[., 2]
    }
    for (i=1; i<=rows(st); i++) {
        st[i] = _ms_cleanname(subinstr(st[i], "F.", "", .))
        st2[i] = _ms_cleanname(st2[i])
        if (st[i] != st2[i]) st[i] = st2[i]
    }
    newv = ""
    for (i=1; i<=rows(st); i++) {
        v = pre + st[i]
        rhs = ""
        for (j=1; j<=cols(H); j++) {
            if (H[i,j] == 0) continue
            pn = "_h_" + v + "_" + strofreal(j)
            _ms_setparam_m(m, pn, H[i,j])
            rhs = rhs + (rhs == "" ? "" : " + ") + pn + "*L." + pre + st[j]
        }
        rhs = rhs + (rhs == "" ? "" : " + ") + "shk_" + v
        _ms_addeq_m(m, v + ": " + v + " = " + rhs, 1)
        newv = newv + " " + v + " shk_" + v
        printf("{txt}  state   {res}%s{txt} = %s\n", v, rhs)
    }
    for (i=1; i<=rows(ctl); i++) {
        v = pre + _ms_cleanname(ctl[i])
        rhs = ""
        for (j=1; j<=cols(G); j++) {
            if (G[i,j] == 0) continue
            pn = "_g_" + v + "_" + strofreal(j)
            _ms_setparam_m(m, pn, G[i,j])
            rhs = rhs + (rhs == "" ? "" : " + ") + pn + "*" + pre + st[j]
        }
        if (rhs == "") rhs = "0"
        _ms_addeq_m(m, v + ": " + v + " = " + rhs, 2)
        newv = newv + " " + v
        printf("{txt}  control {res}%s{txt} = %s\n", v, rhs)
    }
    st_local("ms_newvars", strtrim(newv))
    m.compiled = 0
    _ms_put(m)
}

// rename every variable and parameter of an equation string with a prefix,
// except functions and the variables listed in sh
string scalar _ms_pfx(string scalar s, string scalar pre, string rowvector sh)
{
    string matrix T
    string scalar out, tx, ty, nxt, v, op
    real scalar   i, k

    T = _ms_tokenize(s, "link")
    out = ""
    for (i=1; i<=rows(T); i++) {
        ty = T[i,1]
        tx = T[i,2]
        nxt = ""
        if (i < rows(T)) nxt = T[i+1,1]
        if (ty == "name") {
            if (nxt == "lp" & !strpos(tx, ".")) {
                out = out + tx
                continue
            }
            k = strpos(tx, ".")
            op = ""
            v = tx
            if (k) {
                op = substr(tx, 1, k)
                v = substr(tx, k+1, .)
            }
            if (!anyof(sh, v)) v = pre + v
            out = out + op + v
        }
        else if (ty == "op") out = out + " " + tx + " "
        else if (ty == "comma") out = out + ", "
        else out = out + tx
    }
    return(out)
}

// add a saved model to the current one, prefixing its names (multi-country linking)
void _ms_link(string scalar fn, string scalar pre, string scalar shared)
{
    string colvector L, O
    string rowvector sh, tk
    string scalar   lx, w, rest, lhs, rhs, lab, body, fn2, lo
    real scalar     i, k, j, fh, nsc

    if (!fileexists(fn)) _ms_err("file " + fn + " not found")
    if (!regexm(pre, "^[A-Za-z_][A-Za-z0-9_]*" + char(36))) _ms_err("prefix() must be a valid name start, e.g. ng_")
    sh = tokens(shared)
    L = cat(fn)
    O = J(0, 1, "")
    nsc = 0
    for (i=1; i<=rows(L); i++) {
        lx = strtrim(L[i])
        if (lx == "") continue
        if (substr(lx, 1, 1) == "*" | substr(lx, 1, 2) == char(47) + char(47)) continue
        k = strpos(lx, " ")
        if (k == 0) _ms_err("line " + strofreal(i) + " of " + fn + " not understood: " + lx)
        w = strlower(substr(lx, 1, k-1))
        rest = strtrim(substr(lx, k+1, .))
        if (w == "model") continue
        if (w == "param") {
            _ms_spliteq(rest, lhs, rhs)
            O = O \ ("param " + pre + strtrim(lhs) + " = " + rhs)
        }
        else if (w == "exog") {
            tk = tokens(rest)
            lo = "exog"
            for (j=1; j<=cols(tk); j++) lo = lo + " " + (anyof(sh, tk[j]) ? tk[j] : pre + tk[j])
            O = O \ lo
        }
        else if (w == "eq" | w == "id" | w == "identity") {
            k = strpos(rest, ":")
            lab = ""
            body = rest
            if (k) {
                lab = strtrim(substr(rest, 1, k-1))
                body = strtrim(substr(rest, k+1, .))
            }
            _ms_spliteq(body, lhs, rhs)
            if (lhs == "" | rhs == "") _ms_err("line " + strofreal(i) + " of " + fn + ": equation must have the form lhs = rhs")
            lo = w + " " + (lab != "" ? pre + lab + ": " : "") + _ms_pfx(lhs, pre, sh) + " = " + _ms_pfx(rhs, pre, sh)
            O = O \ lo
        }
        else if (w == "coef") {
            tk = tokens(rest)
            lo = "coef"
            for (j=1; j<=cols(tk); j++) lo = lo + " " + pre + tk[j]
            O = O \ lo
        }
        else if (w == "cov") {
            tk = tokens(rest)
            lo = "cov " + pre + tk[1]
            for (j=2; j<=cols(tk); j++) lo = lo + " " + tk[j]
            O = O \ lo
        }
        else if (w == "scenario") nsc = nsc + 1
        else _ms_err("line " + strofreal(i) + " of " + fn + " not understood: " + lx)
    }
    fn2 = st_tempfilename()
    fh = fopen(fn2, "w")
    for (i=1; i<=rows(O); i++) fput(fh, O[i])
    fclose(fh)
    _ms_load(fn2, 1)
    unlink(fn2)
    if (nsc > 0) printf("{txt}  (%g scenario definitions in %s were not carried over)\n", nsc, fn)
}

// =====================================================================
//  Panel estimators: mean group, common correlated effects, pooled mean group
// =====================================================================

// concentrated log likelihood of the pooled mean group model (Pesaran, Shin and Smith 1999)
void _ms_pmg_ll(real scalar todo, real rowvector th, real colvector dy, real matrix X,
    real colvector id, real colvector ids, real scalar klr, real scalar v, real rowvector g, real matrix H)
{
    real scalar   i, n, s2
    real colvector sel, ec, b, e
    real matrix   W

    v = 0
    for (i=1; i<=rows(ids); i++) {
        sel = selectindex(id :== ids[i])
        n = rows(sel)
        ec = X[sel, 1] - X[sel, (2..(1+klr))] * th'
        if (cols(X) > 1 + klr) W = (ec, X[sel, ((2+klr)..cols(X))], J(n, 1, 1))
        else W = (ec, J(n, 1, 1))
        b = invsym(cross(W, W)) * cross(W, dy[sel])
        e = dy[sel] - W * b
        s2 = cross(e, e) / n
        if (s2 <= 0) {
            v = .
            return
        }
        v = v - n/2*(ln(2*pi()*s2) + 1)
    }
}

// Pesaran CD statistic from residuals e indexed by unit id and time tt
real rowvector _ms_cdtest(real colvector e, real colvector id, real colvector tt, real colvector ids)
{
    real colvector ut, a, b, ok, ra, rb
    real matrix   E
    real scalar   N, i, j, s, np, tij, rho, cd

    ut = uniqrows(tt)
    N = rows(ids)
    E = J(rows(ut), N, .)
    for (i=1; i<=rows(e); i++) {
        a = selectindex(ids :== id[i])
        b = selectindex(ut :== tt[i])
        E[b[1], a[1]] = e[i]
    }
    s = 0
    np = 0
    for (i=1; i<N; i++) {
        for (j=i+1; j<=N; j++) {
            ok = selectindex((E[., i] :< .) :& (E[., j] :< .))
            tij = rows(ok)
            if (tij < 3) continue
            ra = E[ok, i] :- mean(E[ok, i])
            rb = E[ok, j] :- mean(E[ok, j])
            if (cross(ra, ra) == 0 | cross(rb, rb) == 0) continue
            rho = cross(ra, rb) / sqrt(cross(ra, ra) * cross(rb, rb))
            s = s + sqrt(tij) * rho
            np = np + 1
        }
    }
    if (np == 0) return((., .))
    cd = sqrt(1/np) * s
    return((cd, 2*normal(-abs(cd))))
}

// mean group (mg), common correlated effects mean group (cce) and pooled mean group (pmg)
// yv: dependent variable; xv: regressors (for pmg: L.y, then klr lagged long-run regressors,
// then short-run terms); xn: display names of xv; the last ncsa regressors are
// cross-section averages, estimated but not reported
void _ms_xtmg(string scalar yv, string scalar xv, string scalar xn, string scalar idv,
    string scalar tv, string scalar tou, string scalar meth, real scalar klr, real scalar ncsa)
{
    real colvector y, id, tt, ids, sel, bi, rep, idok, eall, iall, tall, ec, b, th0, sth, se
    real matrix   X, Xi, B, V, XX, W, Vth, D, BI, VI, Om, Vm, Wsum, Wi, Oi, Vii
    real colvector ei, wb
    real rowvector bm, th, thmg, phim, cd
    string rowvector xnames, nm, lrn
    real scalar   K, Kx, i, n, k, N, nsk, rc, hs, hp, j, kk
    transmorphic  S

    y = st_data(., yv, tou)
    X = st_data(., tokens(xv), tou)
    id = st_data(., idv, tou)
    tt = st_data(., tv, tou)
    xnames = tokens(xn)
    ids = uniqrows(id)
    Kx = cols(X) - ncsa
    K = cols(X) + 1
    rep = ((1..Kx), K)'
    nm = (xnames[1..Kx], "_cons")
    if ((meth == "pmg" | klr > 0) & cols(X) < 1 + klr) _ms_err("too few regressors for the error-correction form")
    // country-by-country OLS
    B = J(0, rows(rep), .)
    idok = J(0, 1, .)
    eall = J(0, 1, .)
    iall = J(0, 1, .)
    tall = J(0, 1, .)
    nsk = 0
    VI = J(0, rows(rep), .)
    for (i=1; i<=rows(ids); i++) {
        sel = selectindex(id :== ids[i])
        n = rows(sel)
        if (n < K + 2) {
            nsk = nsk + 1
            continue
        }
        Xi = (X[sel, .], J(n, 1, 1))
        XX = invsym(cross(Xi, Xi))
        bi = XX * cross(Xi, y[sel])
        B = B \ bi[rep]'
        idok = idok \ ids[i]
        if (meth == "ebayes") {
            ei = y[sel] - Xi * bi
            VI = VI \ ((cross(ei, ei) / (n - K)) * XX[rep, rep])
        }
        eall = eall \ (y[sel] - Xi * bi)
        iall = iall \ J(n, 1, ids[i])
        tall = tall \ tt[sel]
    }
    N = rows(B)
    if (N < 2) _ms_err("fewer than two panel units have enough observations (need more than " + strofreal(K + 1) + " each)")
    if (nsk) printf("{txt}  (%g units skipped: too few observations)\n", nsk)
    bm = mean(B)
    V = variance(B) / N
    if (meth == "ebayes") {
        // Swamy random coefficients with empirical Bayes unit estimates
        // (Hsiao, Pesaran and Tahmiscioglu 1999): b_i* = (Vi^-1 + Om^-1)^-1 (Vi^-1 b_i + Om^-1 b)
        kk = cols(B)
        Om = variance(B)
        Vm = J(kk, kk, 0)
        for (i=1; i<=N; i++) Vm = Vm + VI[((i-1)*kk+1)..(i*kk), .] / N
        if (min(symeigenvalues(Om - Vm)) > 0) Om = Om - Vm
        else printf("{txt}  (Swamy variance not positive definite; the sample variance of the unit coefficients is used)\n")
        Wsum = J(kk, kk, 0)
        wb = J(kk, 1, 0)
        for (i=1; i<=N; i++) {
            Wi = invsym(Om + VI[((i-1)*kk+1)..(i*kk), .])
            Wsum = Wsum + Wi
            wb = wb + Wi * B[i, .]'
        }
        V = invsym(Wsum)
        bm = (V * wb)'
        Oi = invsym(Om)
        for (i=1; i<=N; i++) {
            Vii = invsym(VI[((i-1)*kk+1)..(i*kk), .])
            B[i, .] = (invsym(Vii + Oi) * (Vii * B[i, .]' + Oi * bm'))'
        }
        printf("{txt}  Swamy GLS mean of the coefficients; unit coefficients shrunk toward it (empirical Bayes)\n")
    }
    thmg = J(1, 0, .)
    if (klr > 0) {
        // mean group long-run coefficients theta_i = -beta_i/phi_i
        D = J(N, klr, .)
        for (i=1; i<=N; i++) D[i, .] = -B[i, (2..(1+klr))] / B[i, 1]
        thmg = mean(D)
    }
    lrn = J(1, 0, "")
    if (klr > 0) {
        lrn = xnames[2..(1+klr)]
        for (k=1; k<=klr; k++) lrn[k] = subinstr(lrn[k], "L.", "", 1)
    }
    if (meth == "pmg") {
        if (klr == 0) _ms_err("pmg requires long-run regressors in lr()")
        hs = .
        // start from the mean group long run (pooled OLS if that fails)
        th0 = thmg'
        if (hasmissing(th0)) {
            W = (X, J(rows(X), 1, 1))
            b = invsym(cross(W, W)) * cross(W, y)
            th0 = -b[(2..(1+klr))] / b[1]
        }
        S = optimize_init()
        optimize_init_evaluator(S, &_ms_pmg_ll())
        optimize_init_evaluatortype(S, "d0")
        optimize_init_params(S, th0')
        optimize_init_argument(S, 1, y)
        optimize_init_argument(S, 2, X)
        optimize_init_argument(S, 3, id)
        optimize_init_argument(S, 4, idok)
        optimize_init_argument(S, 5, klr)
        optimize_init_technique(S, "nr")
        optimize_init_conv_maxiter(S, 300)
        optimize_init_tracelevel(S, "none")
        optimize_init_conv_warning(S, "off")
        rc = _optimize(S)
        if (rc) _ms_err("pmg likelihood maximization failed: " + optimize_result_errortext(S))
        th = optimize_result_params(S)
        Vth = optimize_result_V_oim(S)
        // country short-run coefficients at the common long-run vector
        B = J(0, rows(rep), .)
        eall = J(0, 1, .)
        iall = J(0, 1, .)
        tall = J(0, 1, .)
        for (i=1; i<=rows(idok); i++) {
            sel = selectindex(id :== idok[i])
            n = rows(sel)
            ec = X[sel, 1] - X[sel, (2..(1+klr))] * th'
            if (cols(X) > 1 + klr) W = (ec, X[sel, ((2+klr)..cols(X))], J(n, 1, 1))
            else W = (ec, J(n, 1, 1))
            b = invsym(cross(W, W)) * cross(W, y[sel])
            // reduced form: L.y phi, L.x -phi*theta, short-run terms, constant
            bi = (b[1] \ (-b[1] * th') \ b[(2..rows(b))])
            B = B \ bi'
            eall = eall \ (y[sel] - W * b)
            iall = iall \ J(n, 1, idok[i])
            tall = tall \ tt[sel]
        }
        bm = mean(B)
        V = variance(B) / N
        phim = mean(B[., 1])
        se = sqrt(diagonal(Vth))
        printf("\n{txt}Pooled mean group estimates (maximum likelihood), %g units\n", N)
        printf("{txt}Long-run coefficients (common), error-correction term ec = L.%s", subinstr(xnames[1], "L.", "", 1))
        for (k=1; k<=klr; k++) printf(" - theta%g*L.%s", k, lrn[k])
        printf("\n{hline 60}\n")
        printf("{txt}%14s {c |} %11s %11s %9s %8s\n", "", "theta", "Std. err.", "z", "P>|z|")
        printf("{hline 15}{c +}{hline 44}\n")
        for (k=1; k<=klr; k++) {
            printf("{txt}%14s {c |} {res}%11.0g %11.0g %9.2f %8.3f\n", abbrev(lrn[k], 14), th[k], se[k], th[k]/se[k], 2*normal(-abs(th[k]/se[k])))
        }
        printf("{hline 60}\n")
        printf("{txt}Mean speed of adjustment (phi): {res}%9.0g{txt} (MG std. err. {res}%9.0g{txt})\n", phim, sqrt(V[1,1]))
        if (cols(thmg) == klr) {
            hs = (th - thmg) * invsym(variance(D) / N - Vth) * (th - thmg)'
            if (hs < 0 | hs >= .) printf("{txt}Hausman test MG vs PMG: not computable (variance difference not positive definite)\n")
            else {
                hp = chi2tail(klr, hs)
                printf("{txt}Hausman test MG vs PMG (H0: common long run): chi2(%g) = {res}%8.2f{txt}, p = {res}%6.4f\n", klr, hs, hp)
            }
            printf("{txt}Mean group long run for comparison:")
            for (k=1; k<=klr; k++) printf(" %s {res}%9.0g{txt}", lrn[k], thmg[k])
            printf("\n")
        }
        st_matrix("MSX_theta", th)
        st_matrixcolstripe("MSX_theta", (J(klr, 1, ""), lrn'))
        st_matrix("MSX_Vtheta", Vth)
        st_matrixcolstripe("MSX_Vtheta", (J(klr, 1, ""), lrn'))
        st_matrixrowstripe("MSX_Vtheta", (J(klr, 1, ""), lrn'))
        st_local("ms_hausman", strofreal(hs))
    }
    else if (klr > 0) {
        printf("\n{txt}Mean group long-run coefficients (mean of -beta_i/phi_i over %g units)\n", N)
        D = J(N, klr, .)
        for (i=1; i<=N; i++) D[i, .] = -B[i, (2..(1+klr))] / B[i, 1]
        se = sqrt(diagonal(variance(D) / N))
        for (k=1; k<=klr; k++) {
            printf("{txt}  %-14s {res}%11.0g{txt}  (std. err. {res}%9.0g{txt})\n", abbrev(lrn[k], 14), thmg[k], se[k])
        }
        st_matrix("MSX_theta", thmg)
        st_matrixcolstripe("MSX_theta", (J(klr, 1, ""), lrn'))
    }
    cd = _ms_cdtest(eall, iall, tall, idok)
    if (cd[1] < .) printf("{txt}Pesaran CD test of cross-sectional dependence in residuals: CD = {res}%7.3f{txt}, p = {res}%6.4f{txt}\n", cd[1], cd[2])
    st_numscalar("MSX_cd", cd[1])
    st_numscalar("MSX_cdp", cd[2])
    st_numscalar("MSX_N", rows(y))
    st_numscalar("MSX_Ng", N)
    st_matrix("MSX_b", bm)
    st_matrixcolstripe("MSX_b", (J(cols(nm), 1, ""), nm'))
    st_matrix("MSX_V", V)
    st_matrixcolstripe("MSX_V", (J(cols(nm), 1, ""), nm'))
    st_matrixrowstripe("MSX_V", (J(cols(nm), 1, ""), nm'))
    st_matrix("MSX_bi", B)
    st_matrixcolstripe("MSX_bi", (J(cols(nm), 1, ""), nm'))
    st_matrix("MSX_ids", idok)
}

// =====================================================================
//  Model files: save and load
// =====================================================================

void _ms_save(string scalar fn, real scalar replace)
{
    struct msmodel scalar m
    real scalar   fh, i, r0, k, a, bb
    string scalar s

    m = _ms_fetch()
    _ms_need(m)
    if (fileexists(fn)) {
        if (!replace) _ms_err("file " + fn + " already exists; specify replace")
        unlink(fn)
    }
    fh = fopen(fn, "w")
    fput(fh, "* macsim model file, macsim version " + _ms_version())
    fput(fh, "model " + m.name)
    for (i=1; i<=rows(m.pnames); i++) fput(fh, "param " + m.pnames[i] + " = " + strtrim(strofreal(m.pvals[i], "%21.0g")))
    for (i=1; i<=rows(m.declexog); i++) fput(fh, "exog " + m.declexog[i])
    for (i=1; i<=m.neq; i++) {
        fput(fh, (m.eqtype[i] == 1 ? "eq " : "id ") + m.eqlabel[i] + ": " + m.eqlhs[i] + " = " + m.eqrhs[i])
    }
    for (i=1; i<=m.neq; i++) {
        if (m.eqVrow[i] > 0 & m.eqK[i] > 0) {
            fput(fh, "coef " + m.eqlabel[i] + " " + m.eqcoef[i])
            r0 = m.eqVrow[i]
            k = m.eqK[i]
            s = "cov " + m.eqlabel[i] + " " + strofreal(k)
            for (a=0; a<k; a++) {
                for (bb=1; bb<=k; bb++) s = s + " " + strtrim(strofreal(m.Vstore[r0+a, bb], "%21.0g"))
            }
            fput(fh, s)
        }
    }
    for (i=1; i<=rows(m.scen); i++) {
        fput(fh, "scenario " + m.scen[i,1] + " " + m.scen[i,2] + " " + m.scen[i,3] + " " + (m.scen[i,4] == "" ? "-" : m.scen[i,4]) + " " + (m.scen[i,5] == "" ? "-" : m.scen[i,5]))
    }
    fclose(fh)
    printf("{txt}(model {res}%s{txt} saved to %s)\n", m.name, fn)
}

void _ms_load(string scalar fn, real scalar add)
{
    struct msmodel scalar m
    string colvector L
    string rowvector tk
    string scalar   lx, w, rest, lhs, rhs
    real scalar     i, k, j, r0, kk, a, bb, q
    real matrix     Vk, Vs

    if (!fileexists(fn)) _ms_err("file " + fn + " not found")
    L = cat(fn)
    if (add) m = _ms_fetch()
    else _ms_init(m)
    for (i=1; i<=rows(L); i++) {
        lx = strtrim(L[i])
        if (lx == "") continue
        if (substr(lx, 1, 1) == "*" | substr(lx, 1, 2) == char(47) + char(47)) continue
        k = strpos(lx, " ")
        if (k == 0) _ms_err("line " + strofreal(i) + " of " + fn + " not understood: " + lx)
        w = strlower(substr(lx, 1, k-1))
        rest = strtrim(substr(lx, k+1, .))
        if (w == "model") m.name = rest
        else if (w == "param") {
            _ms_spliteq(rest, lhs, rhs)
            if (strtoreal(rhs) >= .) _ms_err("line " + strofreal(i) + ": parameter value must be numeric")
            _ms_setparam_m(m, lhs, strtoreal(rhs))
        }
        else if (w == "exog") {
            tk = tokens(rest)
            for (j=1; j<=cols(tk); j++) {
                if (!anyof(m.declexog, tk[j])) m.declexog = m.declexog \ tk[j]
            }
        }
        else if (w == "eq") _ms_addeq_m(m, rest, 1)
        else if (w == "id" | w == "identity") _ms_addeq_m(m, rest, 2)
        else if (w == "coef") {
            tk = tokens(rest)
            q = 0
            for (j=1; j<=m.neq; j++) {
                if (m.eqlabel[j] == tk[1]) q = j
            }
            if (q == 0) _ms_err("line " + strofreal(i) + ": equation " + tk[1] + " not found")
            m.eqcoef[q] = _ms_inv(tk[|2 \ cols(tk)|])
        }
        else if (w == "cov") {
            tk = tokens(rest)
            q = 0
            for (j=1; j<=m.neq; j++) {
                if (m.eqlabel[j] == tk[1]) q = j
            }
            if (q == 0) _ms_err("line " + strofreal(i) + ": equation " + tk[1] + " not found")
            kk = strtoreal(tk[2])
            Vk = J(kk, kk, .)
            for (a=1; a<=kk; a++) {
                for (bb=1; bb<=kk; bb++) Vk[a, bb] = strtoreal(tk[2 + (a-1)*kk + bb])
            }
            if (cols(m.Vstore) < kk) m.Vstore = (m.Vstore, J(rows(m.Vstore), kk - cols(m.Vstore), 0))
            Vs = Vk
            if (cols(m.Vstore) > kk) Vs = (Vk, J(kk, cols(m.Vstore) - kk, 0))
            r0 = rows(m.Vstore) + 1
            m.Vstore = m.Vstore \ Vs
            m.eqVrow[q] = r0
            m.eqK[q] = kk
        }
        else if (w == "scenario") {
            tk = tokens(rest)
            if (cols(tk) != 5) _ms_err("line " + strofreal(i) + ": scenario line needs 5 fields")
            for (j=4; j<=5; j++) {
                if (tk[j] == "-") tk[j] = ""
            }
            m.scen = m.scen \ tk
        }
        else _ms_err("line " + strofreal(i) + " of " + fn + " not understood: " + lx)
    }
    m.compiled = 0
    _ms_put(m)
    printf("{txt}(model {res}%s{txt} loaded: %g equations, %g parameters)\n", m.name, m.neq, rows(m.pnames))
}

// =====================================================================
//  Import from EViews / modelflow and export
// =====================================================================

real scalar _ms_matchparen(string scalar s, real scalar j)
{
    real scalar d, i, n
    string scalar ch
    d = 0
    n = strlen(s)
    for (i=j; i<=n; i++) {
        ch = substr(s, i, 1)
        if (ch == "(") d = d + 1
        else if (ch == ")") {
            d = d - 1
            if (d == 0) return(i)
        }
    }
    return(0)
}

real scalar _ms_evfunc(string scalar id)
{
    string scalar u
    u = strupper(id)
    if (substr(u, 1, 1) == "@") u = substr(u, 2, .)
    if (u == "LOG" | u == "LN") return(1)
    if (u == "EXP")  return(2)
    if (u == "ABS")  return(3)
    if (u == "SQR" | u == "SQRT") return(4)
    if (u == "DLOG") return(5)
    if (u == "D" | u == "DIFF") return(6)
    if (u == "PC")   return(7)
    if (u == "PCH")  return(8)
    if (u == "MIN")  return(9)
    if (u == "MAX")  return(10)
    if (u == "RECODE" | u == "IIF") return(11)
    if (u == "CNORM") return(12)
    if (u == "LOGIT") return(13)
    return(0)
}

string scalar _ms_addlag(string scalar a)
{
    string matrix T
    string scalar out, tx
    real scalar   i, k
    T = _ms_tokenize(a, "import")
    out = ""
    for (i=1; i<=rows(T); i++) {
        tx = T[i,2]
        if (T[i,1] == "name") {
            if (i < rows(T)) {
                if (T[i+1,1] == "lp") {
                    out = out + tx
                    continue
                }
            }
            k = strpos(tx, ".")
            if (k) out = out + "L" + substr(tx, 1, k-1) + "." + substr(tx, k+1, .)
            else out = out + "L." + tx
        }
        else out = out + tx
    }
    return(out)
}

string scalar _ms_ev2st(string scalar s, real scalar lower)
{
    string scalar out, ch, id, inner, a, vn, u
    real scalar   i, j, n, q, k, fc

    out = ""
    n = strlen(s)
    i = 1
    while (i <= n) {
        ch = substr(s, i, 1)
        if (_ms_isalpha(ch) | ch == "@") {
            j = i + 1
            while (j <= n & _ms_isalnum(substr(s, j, 1))) j = j + 1
            id = substr(s, i, j-i)
            if (substr(s, j, 1) == "(") {
                q = _ms_matchparen(s, j)
                if (q == 0) _ms_err("unbalanced parentheses in: " + s)
                inner = strtrim(substr(s, j+1, q-j-1))
                fc = _ms_evfunc(id)
                u = strupper(id)
                if (regexm(inner, "^[-+]?[0-9]+" + char(36)) & substr(id, 1, 1) != "@" & !(fc == 1 | fc == 2 | fc == 3 | fc == 4)) {
                    k = strtoreal(inner)
                    vn = (lower ? strlower(id) : id)
                    if (k < 0) out = out + "L" + (k < -1 ? strofreal(-k) : "") + "." + vn
                    else if (k > 0) out = out + "F" + (k > 1 ? strofreal(k) : "") + "." + vn
                    else out = out + vn
                }
                else {
                    a = _ms_ev2st(inner, lower)
                    if (fc == 1) out = out + "ln(" + a + ")"
                    else if (fc == 2) out = out + "exp(" + a + ")"
                    else if (fc == 3) out = out + "abs(" + a + ")"
                    else if (fc == 4) out = out + "sqrt(" + a + ")"
                    else if (fc == 5) out = out + "(ln(" + a + ")-ln(" + _ms_addlag(a) + "))"
                    else if (fc == 6) out = out + "((" + a + ")-(" + _ms_addlag(a) + "))"
                    else if (fc == 7) out = out + "(100*((" + a + ")/(" + _ms_addlag(a) + ")-1))"
                    else if (fc == 8) out = out + "((" + a + ")/(" + _ms_addlag(a) + ")-1)"
                    else if (fc == 9) out = out + "min(" + a + ")"
                    else if (fc == 10) out = out + "max(" + a + ")"
                    else if (fc == 11) out = out + "cond(" + a + ")"
                    else if (fc == 12) out = out + "normal(" + a + ")"
                    else if (fc == 13) out = out + "invlogit(" + a + ")"
                    else _ms_err("function " + id + "() cannot be imported; rewrite it with supported functions")
                }
                i = q + 1
                continue
            }
            out = out + (lower ? strlower(id) : id)
            i = j
            continue
        }
        out = out + ch
        i = i + 1
    }
    return(out)
}

string scalar _ms_evlhs(string scalar l, real scalar lower)
{
    string scalar u, s, v
    real scalar   n
    s = strtrim(l)
    u = strupper(s)
    n = strlen(s)
    if (substr(s, n, 1) == ")") {
        if (substr(u, 1, 5) == "DLOG(") {
            v = strtrim(substr(s, 6, n-6))
            return("dln(" + (lower ? strlower(v) : v) + ")")
        }
        if (substr(u, 1, 4) == "LOG(") {
            v = strtrim(substr(s, 5, n-5))
            return("ln(" + (lower ? strlower(v) : v) + ")")
        }
        if (substr(u, 1, 5) == "DIFF(") {
            v = strtrim(substr(s, 6, n-6))
            return("D." + (lower ? strlower(v) : v))
        }
        if (substr(u, 1, 2) == "D(") {
            v = strtrim(substr(s, 3, n-3))
            return("D." + (lower ? strlower(v) : v))
        }
    }
    return(lower ? strlower(s) : s)
}

void _ms_import(string scalar fmt, string scalar fn, real scalar lower, real scalar add)
{
    struct msmodel scalar m
    string colvector L, st
    string scalar   lx, all, lhs, rhs, opt, body
    real scalar     i, k, ty, nadd, nskip

    if (!fileexists(fn)) _ms_err("file " + fn + " not found")
    L = cat(fn)
    if (add) m = _ms_fetch()
    else _ms_init(m)
    if (m.name == "") m.name = "imported"
    nadd = 0
    nskip = 0
    if (fmt == "modelflow") {
        all = ""
        for (i=1; i<=rows(L); i++) {
            lx = strtrim(L[i])
            if (substr(lx, 1, 1) == "#") continue
            all = all + " " + lx
        }
        st = tokens(all, char(36))'
        for (i=1; i<=rows(st); i++) {
            lx = strtrim(st[i])
            if (lx == char(36) | lx == "") continue
            if (strupper(substr(lx, 1, 4)) != "FRML") {
                nskip = nskip + 1
                continue
            }
            lx = strtrim(substr(lx, 5, .))
            ty = 1
            if (substr(lx, 1, 1) == "<") {
                k = strpos(lx, ">")
                opt = strupper(substr(lx, 2, k-2))
                lx = strtrim(substr(lx, k+1, .))
                if (regexm(opt, "(^|,)(I|IDENT|IDENTITY)(,|" + char(36) + ")")) ty = 2
            }
            _ms_spliteq(lx, lhs, rhs)
            if (lhs == "" | rhs == "") {
                nskip = nskip + 1
                continue
            }
            _ms_addeq_m(m, _ms_evlhs(lhs, lower) + " = " + _ms_ev2st(rhs, lower), ty)
            nadd = nadd + 1
        }
    }
    else {
        for (i=1; i<=rows(L); i++) {
            lx = strtrim(L[i])
            if (lx == "" | substr(lx, 1, 1) == "'") continue
            ty = 1
            if (strupper(substr(lx, 1, 9)) == "@IDENTITY") {
                ty = 2
                lx = strtrim(substr(lx, 10, .))
            }
            else if (substr(lx, 1, 1) == "@" | substr(lx, 1, 1) == ":" | strupper(substr(lx, 1, 6)) == "ASSIGN") {
                printf("{txt}  skipped: %s\n", lx)
                nskip = nskip + 1
                continue
            }
            body = lx
            _ms_spliteq(body, lhs, rhs)
            if (lhs == "" | rhs == "") {
                printf("{txt}  skipped: %s\n", lx)
                nskip = nskip + 1
                continue
            }
            _ms_addeq_m(m, _ms_evlhs(lhs, lower) + " = " + _ms_ev2st(rhs, lower), ty)
            nadd = nadd + 1
        }
    }
    m.compiled = 0
    _ms_put(m)
    printf("{txt}(%g equations imported from %s file %s; %g lines skipped)\n", nadd, fmt, fn, nskip)
}

string scalar _ms_lagref(string scalar v, real scalar l, string scalar fmt)
{
    if (l == 0) return(v)
    if (l > 0) return(v + "(-" + strofreal(l) + ")")
    return(v + "(+" + strofreal(-l) + ")")
}

string scalar _ms_st2ev(struct msmodel scalar m, string scalar s, string scalar fmt)
{
    string matrix T
    string scalar out, tx, ty, nxt, v, cf
    real scalar   i, k, pi, j, code
    real matrix   P

    T = _ms_tokenize(s, "export")
    out = ""
    for (i=1; i<=rows(T); i++) {
        ty = T[i,1]
        tx = T[i,2]
        nxt = ""
        if (i < rows(T)) nxt = T[i+1,1]
        if (ty == "name") {
            if (nxt == "lp" & !strpos(tx, ".")) {
                code = _ms_fcode(tx)
                if (code == 1) out = out + "log"
                else if (code == 2) out = out + "exp"
                else if (code == 3) out = out + (fmt == "eviews" ? "@sqrt" : "sqrt")
                else if (code == 4) out = out + (fmt == "eviews" ? "@abs" : "abs")
                else if (code == 5) out = out + (fmt == "eviews" ? "@min" : "min")
                else if (code == 6) out = out + (fmt == "eviews" ? "@max" : "max")
                else if (code == 7) {
                    if (fmt != "eviews") _ms_err("cond() cannot be exported to " + fmt)
                    out = out + "@recode"
                }
                else if (code == 8) out = out + (fmt == "eviews" ? "@cnorm" : (fmt == "dynare" ? "normcdf" : "norm_cdf"))
                else if (code == 9) {
                    if (fmt == "dynare") _ms_err("invlogit() cannot be exported to dynare; write it as 1/(1+exp(-x))")
                    out = out + (fmt == "eviews" ? "@logit" : "logit")
                }
                else if (code == 10) out = out + (fmt == "eviews" ? "@log10" : "log10")
                continue
            }
            k = strpos(tx, ".")
            if (k) {
                v = substr(tx, k+1, .)
                P = _ms_opspoly(substr(tx, 1, k-1))
            }
            else {
                v = tx
                P = (0 \ 1)
            }
            pi = _ms_pindex(m, v)
            if (pi > 0) {
                if (m.pvals[pi] < 0) out = out + "(" + _ms_num(m.pvals[pi]) + ")"
                else out = out + _ms_num(m.pvals[pi])
                continue
            }
            if (cols(P) == 1 & P[2,1] == 1) out = out + _ms_lagref(v, P[1,1], fmt)
            else {
                out = out + "("
                for (j=1; j<=cols(P); j++) {
                    cf = _ms_num(P[2,j])
                    if (j > 1) out = out + "+"
                    out = out + "(" + cf + ")*" + _ms_lagref(v, P[1,j], fmt)
                }
                out = out + ")"
            }
        }
        else if (ty == "op") {
            if (tx == "^") out = out + (fmt == "modelflow" ? "**" : "^")
            else if (tx == "==") out = out + (fmt == "eviews" ? "=" : "==")
            else if (tx == "!=") out = out + (fmt == "eviews" ? "<>" : "!=")
            else if (tx == "&") out = out + (fmt == "dynare" ? " && " : " and ")
            else if (tx == "|") out = out + (fmt == "dynare" ? " || " : " or ")
            else out = out + " " + tx + " "
        }
        else out = out + tx
    }
    return(out)
}

void _ms_export(string scalar fmt, string scalar fn, real scalar replace)
{
    struct msmodel scalar m
    real scalar   fh, i, j, k, v
    real colvector en, ex
    string scalar lhs, rhs, vn, line

    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    if (fileexists(fn)) {
        if (!replace) _ms_err("file " + fn + " already exists; specify replace")
        unlink(fn)
    }
    fh = fopen(fn, "w")
    if (fmt == "eviews") fput(fh, "' model " + m.name + " exported by macsim " + _ms_version() + " (coefficients substituted)")
    else if (fmt == "dynare") {
        fput(fh, char(47) + char(47) + " model " + m.name + " exported by macsim " + _ms_version() + " (coefficients substituted)")
        en = selectindex(m.veq :> 0)
        ex = selectindex(m.veq :== 0)
        fput(fh, "var " + _ms_inv(m.vars[en]') + ";")
        if (rows(ex)) fput(fh, "varexo " + _ms_inv(m.vars[ex]') + ";")
        fput(fh, "model;")
    }
    else fput(fh, "# model " + m.name + " exported by macsim " + _ms_version())
    for (i=1; i<=m.neq; i++) {
        v = m.eqvar[i]
        vn = m.vars[v]
        k = m.lhskind[i]
        rhs = _ms_st2ev(m, m.eqrhs[i], fmt)
        if (k == 0) lhs = vn
        else if (k == 1) lhs = "log(" + vn + ")"
        else if (k == 3) lhs = (fmt == "dynare" ? "log(" + vn + ") - log(" + vn + "(-1))" : "dlog(" + vn + ")")
        else {
            if (cols(m.lhspoly) >= 2) {
                if (m.lhspoly[i,1] == 1 & m.lhspoly[i,2] == -1 & sum(abs(m.lhspoly[i,.])) == 2) {
                    if (fmt == "eviews") lhs = "d(" + vn + ")"
                    else if (fmt == "dynare") lhs = vn + " - " + vn + "(-1)"
                    else lhs = "diff(" + vn + ")"
                }
                else {
                    lhs = vn
                    rhs = "((" + rhs + ")"
                    for (j=2; j<=cols(m.lhspoly); j++) {
                        if (m.lhspoly[i,j] != 0) rhs = rhs + " - (" + _ms_num(m.lhspoly[i,j]) + ")*" + _ms_lagref(vn, j-1, fmt)
                    }
                    rhs = rhs + ")/(" + _ms_num(m.lhspoly[i,1]) + ")"
                }
            }
        }
        if (fmt == "eviews") line = (m.eqtype[i] == 2 ? "@identity " : "") + lhs + " = " + rhs
        else if (fmt == "dynare") {
            fput(fh, "[name = '" + m.eqlabel[i] + "']")
            line = lhs + " = " + rhs + ";"
        }
        else line = "FRML " + (m.eqtype[i] == 2 ? "<IDENT> " : "<> ") + lhs + " = " + rhs + " " + char(36)
        fput(fh, line)
    }
    if (fmt == "dynare") fput(fh, "end;")
    fclose(fh)
    printf("{txt}(%g equations exported to %s file %s)\n", m.neq, fmt, fn)
}

// =====================================================================
//  Lists for the ado front-end
// =====================================================================

// joins a string vector into one string; empty vectors give ""
string scalar _ms_inv(string matrix v)
{
    if (length(v) == 0) return("")
    if (rows(v) > 1) return(invtokens(v'))
    return(invtokens(v))
}

void _ms_getlists()
{
    struct msmodel scalar m
    real colvector en, ex
    m = _ms_fetch()
    _ms_need(m)
    if (!m.compiled) _ms_compile(m)
    en = selectindex(m.veq :> 0)
    ex = selectindex(m.veq :== 0)
    st_local("endog", _ms_inv(m.vars[en]'))
    st_local("exog", (rows(ex) ? _ms_inv(m.vars[ex]') : ""))
    st_local("maxlag", strofreal(m.maxlag))
    st_local("maxlead", strofreal(m.maxlead))
    st_local("mname", m.name)
    _ms_put(m)
}

void _ms_clear()
{
    pointer() scalar p
    p = findexternal("__macsim_M")
    if (p != NULL) rmexternal("__macsim_M")
}

// =====================================================================
//  Bayesian estimation: Normal-prior regression and Minnesota BVAR
// =====================================================================

// posterior of b under the Normal prior N(b0, diag(s0^2)), error variance s2 known;
// s0 missing (.) = diffuse prior for that coefficient
real matrix _ms_bpost(real matrix X, real colvector y, real scalar s2, real colvector b0, real colvector s0)
{
    real matrix   P0, Vn
    real colvector p0, bn
    real scalar   k

    p0 = J(rows(s0), 1, 0)
    for (k=1; k<=rows(s0); k++) {
        if (s0[k] < . & s0[k] > 0) p0[k] = 1 / (s0[k]^2)
    }
    P0 = diag(p0)
    Vn = invsym(cross(X, X) / s2 + P0)
    bn = Vn * (cross(X, y) / s2 + P0 * b0)
    return((bn, Vn))
}

real scalar _ms_quant(real colvector x, real scalar p)
{
    real colvector s
    real scalar   h, lo

    s = sort(x, 1)
    h = (rows(s) - 1) * p + 1
    lo = floor(h)
    if (lo >= rows(s)) return(s[rows(s)])
    return(s[lo] + (h - lo) * (s[lo + 1] - s[lo]))
}

void _ms_breg(string scalar yv, string scalar xv, string scalar xn, string scalar tou, real scalar cons,
    string scalar pmn, string scalar psn, real scalar draws, real scalar burn)
{
    real colvector y, b0, s0, bols, bn, e, bd, lo, hi, sdn
    real matrix   X, XX, R, Vn, Vols, D, L, Vd
    real scalar   n, K, s2, k, d, sd2, nd
    string rowvector nm

    y = st_data(., yv, tou)
    if (xv != "") X = st_data(., tokens(xv), tou)
    else X = J(rows(y), 0, .)
    nm = (xv == "" ? J(1, 0, "") : tokens(xn))
    if (cons) {
        X = (X, J(rows(y), 1, 1))
        nm = (nm, "_cons")
    }
    n = rows(y)
    K = cols(X)
    if (K == 0) _ms_err("no regressors")
    if (n <= K) _ms_err("too few observations")
    b0 = st_matrix(pmn)'
    s0 = st_matrix(psn)'
    XX = invsym(cross(X, X))
    if (diag0cnt(XX)) _ms_err("regressors are collinear")
    bols = XX * cross(X, y)
    e = y - X * bols
    s2 = cross(e, e) / (n - K)
    Vols = s2 * XX
    R = _ms_bpost(X, y, s2, b0, s0)
    bn = R[., 1]
    Vn = R[., (2..cols(R))]
    lo = J(K, 1, .)
    hi = J(K, 1, .)
    if (draws > 0) {
        // Gibbs sampler: b | s2 ~ Normal, s2 | b ~ inverse gamma (Jeffreys prior on s2)
        D = J(draws, K, .)
        sd2 = s2
        nd = 0
        for (d=1; d<=draws + burn; d++) {
            R = _ms_bpost(X, y, sd2, b0, s0)
            L = cholesky(R[., (2..cols(R))])
            if (hasmissing(L)) _ms_err("posterior covariance not positive definite")
            bd = R[., 1] + L * rnormal(K, 1, 0, 1)
            e = y - X * bd
            sd2 = cross(e, e) / rchi2(1, 1, n)
            if (d > burn) {
                nd = nd + 1
                D[nd, .] = bd'
            }
        }
        bn = mean(D)'
        Vn = variance(D)
        for (k=1; k<=K; k++) {
            lo[k] = _ms_quant(D[., k], 0.05)
            hi[k] = _ms_quant(D[., k], 0.95)
        }
    }
    else {
        sdn = sqrt(diagonal(Vn))
        lo = bn - invnormal(0.95) * sdn
        hi = bn + invnormal(0.95) * sdn
    }
    printf("\n{txt}Bayesian regression of %s, %g observations (%s)\n", (st_local("ms_ylab") != "" ? st_local("ms_ylab") : yv), n,
        (draws > 0 ? "Gibbs sampler, " + strofreal(draws) + " draws after " + strofreal(burn) + " burn-in" : "Normal prior, error variance at its OLS estimate"))
    printf("{hline 92}\n")
    printf("{txt}%14s {c |} %10s %10s {c |} %10s %10s %21s {c |} %10s\n", "", "prior mean", "prior sd", "post. mean", "post. sd", "90% credible interval", "OLS")
    printf("{hline 15}{c +}{hline 22}{c +}{hline 43}{c +}{hline 11}\n")
    for (k=1; k<=K; k++) {
        printf("{txt}%14s {c |} {res}%10.0g %10s {c |} %10.0g %10.0g %10.0g %10.0g {c |} %10.0g\n", abbrev(nm[k], 14),
            b0[k], (s0[k] < . ? strofreal(s0[k], "%10.0g") : "diffuse"), bn[k], sqrt(Vn[k,k]), lo[k], hi[k], bols[k])
    }
    printf("{hline 92}\n")
    st_matrix("MSB_b", bn')
    st_matrixcolstripe("MSB_b", (J(K, 1, ""), nm'))
    st_matrix("MSB_V", Vn)
    st_matrixcolstripe("MSB_V", (J(K, 1, ""), nm'))
    st_matrixrowstripe("MSB_V", (J(K, 1, ""), nm'))
    st_matrix("MSB_ols", bols')
    st_matrixcolstripe("MSB_ols", (J(K, 1, ""), nm'))
    st_matrix("MSB_ci", (lo, hi)')
    st_matrixcolstripe("MSB_ci", (J(K, 1, ""), nm'))
    st_numscalar("MSB_N", n)
    st_numscalar("MSB_s2", s2)
}

// Minnesota-prior BVAR, equation by equation (Litterman 1986; Doan, Litterman and Sims 1984)
// X holds, for each variable j and lag l, the column (j-1)*p + l, then exogenous variables
void _ms_bvar(string scalar yvl, string scalar xv, string scalar xn, string scalar tou, real scalar p,
    real scalar tight, real scalar decay, real scalar crossw, real scalar rw, real scalar nexo, real scalar cons)
{
    real matrix   Y, X, Z, Zi, R, Vn, Vall, E, Sg
    real colvector sg, b0, s0, bn, e, bols, eo
    real rowvector bb
    real scalar   nv, T, K, i, j, l, c, nb, k
    string rowvector yn, nm
    string matrix stripe

    yn = tokens(yvl)
    nv = cols(yn)
    Y = st_data(., yn, tou)
    X = st_data(., tokens(xv), tou)
    nm = tokens(xn)
    T = rows(Y)
    if (cols(X) != nv * p + nexo) _ms_err("internal error: lag matrix does not conform")
    Z = X
    if (cons) {
        Z = (Z, J(T, 1, 1))
        nm = (nm, "_cons")
    }
    K = cols(Z)
    if (T <= K) _ms_err("too few observations for the number of coefficients")
    // scale of each variable: residual sd of a univariate AR(p) with constant
    sg = J(nv, 1, .)
    for (j=1; j<=nv; j++) {
        Zi = (X[., ((j-1)*p+1)..(j*p)], J(T, 1, 1))
        bols = invsym(cross(Zi, Zi)) * cross(Zi, Y[., j])
        eo = Y[., j] - Zi * bols
        sg[j] = sqrt(cross(eo, eo) / (T - p - 1))
        if (sg[j] <= 0 | sg[j] >= .) _ms_err("variable " + yn[j] + " has no variation")
    }
    bb = J(1, 0, .)
    Vall = J(nv * K, nv * K, 0)
    E = J(T, nv, .)
    stripe = J(0, 2, "")
    for (i=1; i<=nv; i++) {
        b0 = J(K, 1, 0)
        s0 = J(K, 1, .)
        for (j=1; j<=nv; j++) {
            for (l=1; l<=p; l++) {
                c = (j-1)*p + l
                if (i == j) s0[c] = tight / (l^decay)
                else s0[c] = tight * crossw / (l^decay) * sg[i] / sg[j]
                if (i == j & l == 1) b0[c] = rw
            }
        }
        R = _ms_bpost(Z, Y[., i], sg[i]^2, b0, s0)
        bn = R[., 1]
        Vn = R[., (2..cols(R))]
        e = Y[., i] - Z * bn
        E[., i] = e
        bb = (bb, bn')
        nb = (i-1) * K
        Vall[(nb+1)..(nb+K), (nb+1)..(nb+K)] = Vn
        for (k=1; k<=K; k++) stripe = stripe \ (yn[i], nm[k])
    }
    Sg = cross(E, E) / T
    printf("\n{txt}Bayesian VAR with Minnesota prior: %g variables, %g lags, %g observations\n", nv, p, T)
    printf("{txt}  overall tightness {res}%g{txt}, lag decay {res}%g{txt}, cross-variable weight {res}%g{txt}, prior mean on own first lag {res}%g\n", tight, decay, crossw, rw)
    printf("{txt}  scale (AR(%g) residual s.d.):", p)
    for (j=1; j<=nv; j++) printf(" %s {res}%9.0g{txt}", yn[j], sg[j])
    printf("\n")
    st_matrix("MSB_b", bb)
    st_matrixcolstripe("MSB_b", stripe)
    st_matrix("MSB_V", Vall)
    st_matrixcolstripe("MSB_V", stripe)
    st_matrixrowstripe("MSB_V", stripe)
    st_matrix("MSB_Sigma", Sg)
    st_matrixcolstripe("MSB_Sigma", (J(nv, 1, ""), yn'))
    st_matrixrowstripe("MSB_Sigma", (J(nv, 1, ""), yn'))
    st_numscalar("MSB_N", T)
}

// =====================================================================
//  Country names to ISO codes (normalised keys, see macsim_countries.dta)
// =====================================================================
string scalar _ms_ckey1(string scalar s0)
{
    string scalar   s, w, r
    string rowvector t
    string colvector keep
    real scalar     i

    s = ustrnormalize(s0, "nfd")
    s = ustrregexra(s, "\p{M}", "")
    s = ustrlower(s)
    s = ustrregexra(s, "[^a-z]", " ")
    t = tokens(s)
    keep = J(0, 1, "")
    for (i=1; i<=cols(t); i++) {
        w = t[i]
        if (w == "democratic") w = "dem"
        else if (w == "republic") w = "rep"
        else if (w == "saint") w = "st"
        else if (w == "federal" | w == "federated") w = "fed"
        else if (w == "states") w = "sts"
        else if (w == "peoples") w = "people"
        if (w == "the" | w == "of" | w == "and" | strlen(w) < 2) continue
        keep = keep \ w
    }
    if (rows(keep) == 0) return("")
    keep = sort(keep, 1)
    r = ""
    for (i=1; i<=rows(keep); i++) r = r + keep[i]
    return(r)
}

void _ms_ckey(string scalar src, string scalar dst)
{
    string colvector s, k
    real scalar     i

    s = st_sdata(., src)
    k = J(rows(s), 1, "")
    for (i=1; i<=rows(s); i++) k[i] = _ms_ckey1(s[i])
    st_sstore(., dst, k)
}

// compiled last: its presence proves the whole engine compiled
void _ms_complete()
{
}

end
