*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Queueing models with estimation from data, by-group analysis, staffing targets and cost analysis

program define orqueue, rclass
    version 14.0
    _or_noopts `0'
    local 0 `"`s(rest)'"'
    local nost_flag = `s(nosteps)'
    local nosens_flag = `s(nosens)'
    local nodual_flag = `s(nodual)'
    syntax [if] [in] , MODel(string) [ LAMbda(real -1) MU(real -1) SERvers(numlist integer >0) ///
        NSERVers(varname numeric) CAPacity(integer -1) POPulation(integer -1) SD(real -1) ///
        CVA(real -1) CVS(real -1) ARRIVALtime(varname numeric) INTERarrival(varname numeric) ///
        SERVICEtime(varname numeric) BY(varlist) NMAX(integer 10) CW(real 0) CS(real 0) WAITQ ///
        TIMEunit(string) MAXWQ(real -1) MAXW(real -1) MAXLQ(real -1) MAXPWait(real -1) ///
        MAXPBlock(real -1) MINSL(real -1) SLTime(real -1) SAVing(string) ]


    * ---------- model ----------
    local mdl = lower(subinstr(subinstr(subinstr("`model'", "/", "", .), " ", "", .), "-", "", .))
    if inlist("`mdl'", "mminf", "mmi", "selfservice") local code 9
    else {
        local mdl = subinstr("`mdl'", "inf", "", .)
        if "`mdl'" == "mm1" local code 1
        else if inlist("`mdl'", "mms", "mmc", "erlangc") local code 2
        else if "`mdl'" == "mm1k" local code 3
        else if inlist("`mdl'", "mmsk", "mmck") local code 4
        else if inlist("`mdl'", "mm1n", "mm1fs") local code 5
        else if inlist("`mdl'", "mmsn", "mmcn", "mmsfs") local code 6
        else if "`mdl'" == "mg1" local code 7
        else if "`mdl'" == "md1" local code 8
        else if inlist("`mdl'", "mmss", "mmcc", "erlangb", "loss") local code 10
        else if inlist("`mdl'", "ggs", "ggc", "gg1") local code 11
        else {
            di as err "{bf:model()} must be one of mm1, mms, mm1k, mmsk, mmss, mm1n, mmsn, mg1, md1, mminf, ggs"
            exit 198
        }
    }

    * ---------- data or parameters ----------
    local datamode = ("`arrivaltime'`interarrival'`servicetime'" != "")
    if "`arrivaltime'" != "" & "`interarrival'" != "" {
        di as err "specify only one of {bf:arrivaltime()} and {bf:interarrival()}"
        exit 198
    }
    if !`datamode' & ("`by'" != "" | "`nservers'" != "" | `"`if'`in'"' != "") {
        di as err "{bf:by()}, {bf:nservers()}, {bf:if} and {bf:in} require data options (arrivaltime(), interarrival() or servicetime())"
        exit 198
    }
    if "`arrivaltime'`interarrival'" == "" & `lambda' <= 0 {
        di as err "{bf:lambda()} must be positive (or estimate it with {bf:arrivaltime()} or {bf:interarrival()})"
        exit 198
    }
    if "`servicetime'" == "" & `mu' <= 0 {
        di as err "{bf:mu()} must be positive (or estimate it with {bf:servicetime()})"
        exit 198
    }
    if "`servers'" == "" local servers 1
    local nserv : word count `servers'
    if "`nservers'" != "" & `nserv' > 1 {
        di as err "{bf:nservers()} may not be combined with a list in {bf:servers()}"
        exit 198
    }
    local single = inlist(`code', 1, 3, 5, 7, 8, 9)
    if `single' & ("`servers'" != "1" | "`nservers'" != "") {
        di as err "this model has a fixed number of servers; use mms, mmsk, mmss, mmsn or ggs for several servers"
        exit 198
    }
    local targets = (`maxwq' >= 0 | `maxw' >= 0 | `maxlq' >= 0 | `maxpwait' >= 0 | `maxpblock' >= 0 | `minsl' >= 0)
    if `targets' {
        if `single' | inlist(`code', 7, 8) {
            di as err "staffing targets need a multi-server model (mms, mmsk, mmss, mmsn or ggs)"
            exit 198
        }
        if `nserv' > 1 | "`nservers'" != "" {
            di as err "staffing targets search for the number of servers; omit {bf:servers()} and {bf:nservers()}"
            exit 198
        }
        if `minsl' >= 0 & `sltime' < 0 {
            di as err "{bf:minsl()} requires {bf:sltime()}, the waiting-time threshold"
            exit 198
        }
        if `minsl' > 1 | `maxpwait' > 1 | `maxpblock' > 1 {
            di as err "probability targets must be between 0 and 1"
            exit 198
        }
    }
    if inlist(`code', 3, 4) & `capacity' < 1 {
        di as err "{bf:capacity()} (maximum number in the system, K) is required for this model"
        exit 198
    }
    if inlist(`code', 3, 4) {
        foreach s of local servers {
            if `s' > `capacity' {
                di as err "number of servers (`s') may not exceed {bf:capacity()} (`capacity')"
                exit 198
            }
        }
    }
    if inlist(`code', 5, 6) & `population' < 1 {
        di as err "{bf:population()} (size of the calling population, N) is required for this model"
        exit 198
    }
    if `code' == 7 & `sd' < 0 & "`servicetime'" == "" {
        di as err "{bf:sd()} (standard deviation of service time) is required for the M/G/1 model"
        exit 198
    }
    if `code' == 11 & "`arrivaltime'`interarrival'" == "" & `cva' < 0 {
        di as err "{bf:cva()} (coefficient of variation of interarrival times) is required for G/G/s"
        exit 198
    }
    if `code' == 11 & "`servicetime'" == "" & `cvs' < 0 {
        di as err "{bf:cvs()} (coefficient of variation of service times) is required for G/G/s"
        exit 198
    }
    if `nmax' < 0 | `cw' < 0 | `cs' < 0 {
        di as err "{bf:nmax()}, {bf:cw()} and {bf:cs()} must be non-negative"
        exit 198
    }

    * ---------- data preparation ----------
    local tcdiv 1
    local grp ""
    if `datamode' {
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        if "`arrivaltime'" != "" {
            local fmt : format `arrivaltime'
            if inlist(substr("`fmt'", 1, 3), "%tc", "%tC") {
                local tu = lower("`timeunit'")
                if inlist("`tu'", "second", "seconds", "sec", "s") local tcdiv 1000
                else if inlist("`tu'", "minute", "minutes", "min") local tcdiv 60000
                else if inlist("`tu'", "hour", "hours", "hr", "h", "") local tcdiv 3600000
                else if inlist("`tu'", "day", "days", "d") local tcdiv 86400000
                else {
                    di as err "with a %tc arrival time, {bf:timeunit()} must be second, minute, hour or day"
                    exit 198
                }
                if "`timeunit'" == "" local timeunit "hour"
                di as txt "(arrival times are clock values; rates are expressed per `timeunit')"
            }
        }
        if "`by'" != "" {
            tempvar grp
            quietly egen long `grp' = group(`by') if `touse', label
        }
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

    tempname Rm Pm Tm Gm
    local rm_name `Rm'
    local pm_name `Pm'
    local tm_name `Tm'
    local gm_name `Gm'
    local stable 1
    local best_s .
    local srec .
    local ngroups 1

    mata: _orq_main()

    if "`savefile'" != "" {
        if c(stata_version) >= 16 {
            local curfr `c(frame)'
            tempname svfr
            version 16: frame create `svfr'
            version 16: frame change `svfr'
            capture noisily mata: _orq_writedata()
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
                mata: _orq_writedata()
                save `"`savefile'"', `saverepl'
            }
            restore
        }
        di as txt `"(results saved to {bf:`savefile'})"'
    }

    return local model "`mdl'"
    return scalar stable = `stable'
    return scalar groups = `ngroups'
    if `ngroups' > 1 {
        return matrix bygroup = `Gm'
    }
    else {
        if `targets' return scalar s_recommended = `srec'
        capture confirm matrix `Tm'
        if !_rc {
            return matrix table = `Tm'
            return scalar best_s = `best_s'
        }
        capture confirm matrix `Rm'
        if !_rc {
            return scalar lambda = el(`Rm', 1, 12)
            return scalar mu = el(`Rm', 1, 13)
            return scalar s = el(`Rm', 1, 14)
            return scalar rho = el(`Rm', 1, 1)
            return scalar util = el(`Rm', 1, 2)
            return scalar P0 = el(`Rm', 1, 3)
            return scalar Lq = el(`Rm', 1, 4)
            return scalar L = el(`Rm', 1, 5)
            return scalar Wq = el(`Rm', 1, 6)
            return scalar W = el(`Rm', 1, 7)
            return scalar Pwait = el(`Rm', 1, 8)
            return scalar lambda_eff = el(`Rm', 1, 9)
            return scalar Pblock = el(`Rm', 1, 10)
            return scalar SL = el(`Rm', 1, 15)
            return scalar cva = el(`Rm', 1, 16)
            return scalar cvs = el(`Rm', 1, 17)
            if `cw' > 0 | `cs' > 0 return scalar TC = el(`Rm', 1, 11)
        }
        capture confirm matrix `Pm'
        if !_rc return matrix Pn = `Pm'
    }
end

version 14.0
mata:

string scalar _orq_num(real scalar x)
{
    real scalar y
    string scalar s
    y = x
    if (y >= .) return("n/a")
    if (abs(y) < 1e-12) return("0")
    if (abs(y - round(y)) < 1e-9 & abs(y) < 1e12) return(strtrim(strofreal(round(y), "%20.0f")))
    if (abs(y) < 1e-4 | abs(y) >= 1e12) return(strtrim(strofreal(y, "%12.4e")))
    s = strtrim(strofreal(y, "%20.6f"))
    while (substr(s, strlen(s), 1) == "0") s = substr(s, 1, strlen(s) - 1)
    if (substr(s, strlen(s), 1) == ".") s = substr(s, 1, strlen(s) - 1)
    return(s)
}

void _orq_ptab(string matrix S, real matrix hr, real matrix vc)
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

/* returns (rho, util, P0, Lq, L, Wq, W, Pwait, lambda_eff, Pblock); P(n) returned in P */
real matrix _orq_calc(real scalar code, real scalar lam, real scalar mu, real scalar s,
    real scalar K, real scalar Npop, real scalar sd, real scalar cva, real scalar cvs,
    real scalar nmax, real matrix P)
{
    real scalar r, rho, P0, Lq, L, Wq, W, Pw, le, Pb, util, n, term, sum0, last, top, sl, KK, f
    real matrix p, lamn, R
    r = lam/mu
    rho = lam/(s*mu)
    P = J(0, 1, .)
    if (code == 9) {
        P = J(nmax + 1, 1, 0)
        term = exp(-r)
        P[1] = term
        for (n = 1; n <= nmax; n++) {
            term = term*r/n
            P[n + 1] = term
        }
        return((., ., exp(-r), 0, r, 0, 1/mu, 0, lam, 0))
    }
    if (code == 1 | code == 2 | code == 11) {
        if (rho >= 1) return(J(1, 10, .))
        sum0 = 0
        term = 1
        for (n = 0; n <= s - 1; n++) {
            if (n > 0) term = term*r/n
            sum0 = sum0 + term
        }
        term = 1
        for (n = 1; n <= s; n++) term = term*r/n
        last = term/(1 - rho)
        P0 = 1/(sum0 + last)
        Lq = P0*term*rho/((1 - rho)^2)
        Wq = Lq/lam
        Pw = last*P0
        if (code == 11) {
            f = (cva^2 + cvs^2)/2
            Wq = Wq*f
            Lq = lam*Wq
            W = Wq + 1/mu
            L = lam*W
            return((rho, rho, ., Lq, L, Wq, W, Pw, lam, 0))
        }
        W = Wq + 1/mu
        L = lam*W
        P = J(nmax + 1, 1, 0)
        term = P0
        P[1] = P0
        for (n = 1; n <= nmax; n++) {
            term = term*r/min((n, s))
            P[n + 1] = term
        }
        return((rho, rho, P0, Lq, L, Wq, W, Pw, lam, 0))
    }
    if (code == 7 | code == 8) {
        if (rho >= 1) return(J(1, 10, .))
        sl = (code == 8 ? 0 : sd)
        Lq = (lam^2*sl^2 + rho^2)/(2*(1 - rho))
        L = Lq + rho
        Wq = Lq/lam
        W = Wq + 1/mu
        return((rho, rho, 1 - rho, Lq, L, Wq, W, rho, lam, 0))
    }
    /* finite birth-death models: 3 M/M/1/K, 4 M/M/s/K, 5 M/M/1//N, 6 M/M/s//N, 10 M/M/s/s */
    KK = (code == 10 ? s : K)
    top = ((code == 3 | code == 4 | code == 10) ? KK : Npop)
    lamn = J(top, 1, 0)
    for (n = 0; n <= top - 1; n++) {
        if (code == 5 | code == 6) lamn[n + 1] = (Npop - n)*lam
        else lamn[n + 1] = lam
    }
    p = J(top + 1, 1, 0)
    p[1] = 1
    for (n = 1; n <= top; n++) p[n + 1] = p[n]*lamn[n]/(min((n, s))*mu)
    p = p/sum(p)
    L = 0
    Lq = 0
    le = 0
    Pw = 0
    for (n = 0; n <= top; n++) {
        L = L + n*p[n + 1]
        if (n > s) Lq = Lq + (n - s)*p[n + 1]
        if (n < top) {
            le = le + lamn[n + 1]*p[n + 1]
            if (n >= s) Pw = Pw + lamn[n + 1]*p[n + 1]
        }
    }
    Pw = Pw/le
    W = L/le
    Wq = Lq/le
    util = le/(s*mu)
    Pb = ((code == 5 | code == 6) ? 0 : p[top + 1])
    P = p
    if (code == 5 | code == 6) rho = .
    return((rho, util, p[1], Lq, L, Wq, W, Pw, le, Pb))
}

/* service level P(Wq <= t) */
real scalar _orq_sl(real scalar code, real scalar lam, real scalar mu, real scalar s,
    real scalar K, real scalar Npop, real scalar t, real matrix R, real matrix P)
{
    real scalar top, n, tail, ln, le
    if (t < 0 | R[3] >= . & code != 11) return(.)
    if (code == 9) return(1)
    if (code == 1 | code == 2) return(1 - R[8]*exp(-(s*mu - lam)*t))
    if (code == 7 | code == 8 | code == 11) return(.)
    top = rows(P) - 1
    le = R[9]
    tail = 0
    for (n = s; n <= top - 1; n++) {
        ln = ((code == 5 | code == 6) ? (Npop - n)*lam : lam)
        tail = tail + ln*P[n + 1]/le*poisson(s*mu*t, n - s)
    }
    return(1 - tail)
}

/* Kolmogorov-Smirnov test of exponentiality with estimated mean (Stephens modification).
   Returns (n, mean, sd, cv, D, Dmod, pclass): pclass 0 p>.15, 1 .10-.15, 2 .05-.10, 3 .025-.05, 4 .01-.025, 5 p<.01 */
real matrix _orq_ks(real matrix x)
{
    real scalar n, mm, sdv, D, Dm, pc
    real matrix xs, F, i
    n = rows(x)
    if (n < 2) return((n, (n == 1 ? x[1] : .), ., ., ., ., .))
    xs = sort(x, 1)
    mm = mean(xs)
    sdv = sqrt(variance(xs))
    if (n < 5 | mm <= 0) return((n, mm, sdv, sdv/mm, ., ., .))
    F = 1 :- exp(-xs/mm)
    i = (1::n)
    D = max((max(i/n - F), max(F - (i :- 1)/n)))
    Dm = (D - 0.2/n)*(sqrt(n) + 0.26 + 0.5/sqrt(n))
    pc = 0
    if (Dm > 0.926) pc = 1
    if (Dm > 0.990) pc = 2
    if (Dm > 1.094) pc = 3
    if (Dm > 1.190) pc = 4
    if (Dm > 1.308) pc = 5
    return((n, mm, sdv, sdv/mm, D, Dm, pc))
}

string scalar _orq_pstr(real scalar pc)
{
    if (pc >= .) return("n/a (fewer than 5 observations)")
    if (pc == 0) return("p > 0.15: exponential not rejected")
    if (pc == 1) return("0.10 < p < 0.15: exponential not rejected")
    if (pc == 2) return("0.05 < p < 0.10: exponential not rejected at 5%")
    if (pc == 3) return("0.025 < p < 0.05: exponential REJECTED at 5%")
    if (pc == 4) return("0.01 < p < 0.025: exponential REJECTED at 5%")
    return("p < 0.01: exponential REJECTED at 1%")
}

real scalar _orq_meets(real matrix R, real scalar SL, real matrix tg)
{
    if (R[6] >= .) return(0)
    if (tg[1] >= 0 & R[6] > tg[1]) return(0)
    if (tg[2] >= 0 & R[7] > tg[2]) return(0)
    if (tg[3] >= 0 & R[4] > tg[3]) return(0)
    if (tg[4] >= 0 & R[8] > tg[4]) return(0)
    if (tg[5] >= 0 & R[10] > tg[5]) return(0)
    if (tg[6] >= 0) {
        if (SL >= .) return(0)
        if (SL < tg[6]) return(0)
    }
    return(1)
}

void _orq_main()
{
    external real matrix _orq_OUT
    external string matrix _orq_OUTS
    real scalar code, lam0, mu0, K, Npop, sd0, cva0, cvs0, nmax, cw, cs, waitq, steps, ns, i, s, n, tc
    real scalar best, bests, r, rho, term, sum0, last, top, cum, datamode, G, g, lam, mu, sd, cva, cvs
    real scalar sltime, targets, srec, smax, SL, tcdiv, hasby, k, nA, nS, smin
    real matrix sv, R, P, Tab, tg, gid, at, ia, svc, nsvv, x, ksA, ksS, OUT, ST, sel, gl
    string matrix S, glab, Sst
    string scalar tu, mname, rate, vl

    code = strtoreal(st_local("code"))
    lam0 = strtoreal(st_local("lambda"))
    mu0 = strtoreal(st_local("mu"))
    K = strtoreal(st_local("capacity"))
    Npop = strtoreal(st_local("population"))
    sd0 = strtoreal(st_local("sd"))
    cva0 = strtoreal(st_local("cva"))
    cvs0 = strtoreal(st_local("cvs"))
    nmax = strtoreal(st_local("nmax"))
    cw = strtoreal(st_local("cw"))
    cs = strtoreal(st_local("cs"))
    waitq = (st_local("waitq") != "")
    steps = (st_local("nost_flag") != "1")
    sv = strtoreal(tokens(st_local("servers")))
    ns = cols(sv)
    tu = st_local("timeunit")
    if (tu == "") tu = "unit of time"
    rate = " per " + tu
    sltime = strtoreal(st_local("sltime"))
    tg = (strtoreal(st_local("maxwq")), strtoreal(st_local("maxw")), strtoreal(st_local("maxlq")),
        strtoreal(st_local("maxpwait")), strtoreal(st_local("maxpblock")), strtoreal(st_local("minsl")))
    targets = any(tg :>= 0)
    datamode = strtoreal(st_local("datamode"))
    tcdiv = strtoreal(st_local("tcdiv"))
    hasby = (st_local("grp") != "")

    if (code == 1) mname = "M/M/1  (single server, infinite queue, infinite population)"
    else if (code == 2) mname = "M/M/s  (multiple servers, infinite queue, infinite population)"
    else if (code == 3) mname = "M/M/1/K  (single server, system capacity K = " + strofreal(K) + ")"
    else if (code == 4) mname = "M/M/s/K  (multiple servers, system capacity K = " + strofreal(K) + ")"
    else if (code == 5) mname = "M/M/1//N  (single server, finite calling population N = " + strofreal(Npop) + ")"
    else if (code == 6) mname = "M/M/s//N  (multiple servers, finite calling population N = " + strofreal(Npop) + ")"
    else if (code == 7) mname = "M/G/1  (Poisson arrivals, general service time, Pollaczek-Khinchine)"
    else if (code == 8) mname = "M/D/1  (Poisson arrivals, constant service time)"
    else if (code == 9) mname = "M/M/inf  (self-service: every arrival is served at once)"
    else if (code == 10) mname = "M/M/s/s  (Erlang loss system: no waiting room, Erlang B)"
    else mname = "G/G/s  (general arrivals and service, Allen-Cunneen approximation)"

    /* ---------- groups and data ---------- */
    G = 1
    glab = "All"
    if (datamode) {
        if (hasby) {
            gid = st_data(., st_local("grp"), st_local("touse"))
            G = max(gid)
            gl = (1::G)
            vl = st_varvaluelabel(st_local("grp"))
            if (vl != "") glab = st_vlmap(vl, gl)
            else glab = strofreal(gl)
        }
        else gid = J(rows(st_data(., st_local("touse"), st_local("touse"))), 1, 1)
        if (st_local("arrivaltime") != "") at = st_data(., st_local("arrivaltime"), st_local("touse"))
        if (st_local("interarrival") != "") ia = st_data(., st_local("interarrival"), st_local("touse"))
        if (st_local("servicetime") != "") svc = st_data(., st_local("servicetime"), st_local("touse"))
        if (st_local("nservers") != "") nsvv = st_data(., st_local("nservers"), st_local("touse"))
    }
    st_local("ngroups", strofreal(G))

    /* OUT columns: s lambda mu rho util P0 Lq L Wq W Pwait lambda_eff Pblock SL TC nA cva KSa nS cvs KSs */
    OUT = J(0, 21, .)
    _orq_OUTS = J(0, 1, "")

    for (g = 1; g <= G; g++) {
        lam = lam0
        mu = mu0
        sd = sd0
        cva = cva0
        cvs = cvs0
        ksA = J(1, 7, .)
        ksS = J(1, 7, .)
        if (datamode) {
            if (st_local("arrivaltime") != "") {
                sel = (gid :== g) :& (at :< .)
                x = sort(select(at, sel), 1)/tcdiv
                if (rows(x) >= 2) {
                    x = x[(2::rows(x)), 1] - x[(1::(rows(x) - 1)), 1]
                    ksA = _orq_ks(x)
                }
                else ksA = (rows(x), ., ., ., ., ., .)
            }
            else if (st_local("interarrival") != "") {
                sel = (gid :== g) :& (ia :< .)
                x = select(ia, sel)
                ksA = _orq_ks(x)
            }
            if (st_local("arrivaltime") != "" | st_local("interarrival") != "") {
                if (ksA[2] >= . | ksA[2] <= 0) {
                    errprintf("group %s: too few arrivals to estimate the arrival rate\n", glab[g])
                    exit(2001)
                }
                lam = 1/ksA[2]
                cva = ksA[4]
            }
            if (st_local("servicetime") != "") {
                sel = (gid :== g) :& (svc :< .)
                x = select(svc, sel)
                ksS = _orq_ks(x)
                if (ksS[2] >= . | ksS[2] <= 0) {
                    errprintf("group %s: too few service times to estimate the service rate\n", glab[g])
                    exit(2001)
                }
                mu = 1/ksS[2]
                sd = ksS[3]
                cvs = ksS[4]
                if (sd >= .) sd = 0
                if (cvs >= .) cvs = 0
            }
            if (code == 11 & cva >= .) cva = 1
            if (code == 11 & cvs >= .) cvs = 1
            if (code == 7 & sd < 0) {
                errprintf("M/G/1 needs sd() or servicetime()\n")
                exit(198)
            }
            if (st_local("nservers") != "") {
                sel = (gid :== g) :& (nsvv :< .)
                x = select(nsvv, sel)
                if (rows(x) == 0) {
                    errprintf("group %s: nservers() is missing\n", glab[g])
                    exit(416)
                }
                sv = round(x[1])
            }
        }

        /* ---------- staffing search ---------- */
        srec = .
        if (targets) {
            smin = 1
            if (code == 2 | code == 11) smin = floor(lam/mu) + 1
            smax = smin + 1000
            if (code == 4) smax = min((smax, K))
            if (code == 6) smax = min((smax, Npop))
            if (G == 1) {
                Sst = J(1, 7, "")
                Sst[1, .] = ("s", "Wq", "W", "Lq", "P(wait)", "P(block)", "Service level")
            }
            for (s = smin; s <= smax; s++) {
                R = _orq_calc(code, lam, mu, s, K, Npop, sd, cva, cvs, nmax, P)
                SL = _orq_sl(code, lam, mu, s, K, Npop, sltime, R, P)
                if (G == 1 & rows(Sst) <= 25) Sst = Sst \ (strofreal(s), _orq_num(R[6]), _orq_num(R[7]), _orq_num(R[4]),
                    _orq_num(R[8]), _orq_num(R[10]), _orq_num(SL))
                if (_orq_meets(R, SL, tg)) {
                    srec = s
                    break
                }
            }
            if (G == 1) st_local("srec", strofreal(srec))
            sv = (srec < . ? srec : smax)
        }

        /* ---------- evaluate ---------- */
        for (i = 1; i <= cols(sv); i++) {
            s = sv[i]
            R = _orq_calc(code, lam, mu, s, K, Npop, sd, cva, cvs, nmax, P)
            SL = _orq_sl(code, lam, mu, s, K, Npop, sltime, R, P)
            tc = .
            if ((cw > 0 | cs > 0) & R[6] < .) tc = s*cs + cw*(waitq ? R[4] : R[5])
            if (code == 9 & (cw > 0 | cs > 0)) tc = cw*(waitq ? R[4] : R[5])
            OUT = OUT \ (s, lam, mu, R[1], R[2], R[3], R[4], R[5], R[6], R[7], R[8], R[9], R[10], SL, tc,
                ksA[1], cva, ksA[6], ksS[1], cvs, ksS[6])
            _orq_OUTS = _orq_OUTS \ glab[g]
        }
    }

    /* ================= many groups: compact table ================= */
    if (G > 1) {
        printf("\n{res}Queueing model: %s\n", mname)
        printf("{txt}Results by group (rates per %s)%s\n", tu, (targets ? "; s = recommended number of servers" : ""))
        S = J(rows(OUT) + 1, 13, "")
        S[1, .] = ("Group", "s", "lambda", "mu", "rho", "Lq", "L", "Wq", "W", "P(wait)", "P(block)", "SL", "Exp. fit (a/s)")
        for (i = 1; i <= rows(OUT); i++) {
            S[i + 1, .] = (_orq_OUTS[i], _orq_num(OUT[i, 1]), _orq_num(OUT[i, 2]), _orq_num(OUT[i, 3]),
                _orq_num(OUT[i, 4]), (OUT[i, 9] >= . ? "unstable" : _orq_num(OUT[i, 7])), _orq_num(OUT[i, 8]),
                _orq_num(OUT[i, 9]), _orq_num(OUT[i, 10]), _orq_num(OUT[i, 11]), _orq_num(OUT[i, 13]), _orq_num(OUT[i, 14]),
                (OUT[i, 18] >= . ? "-" : (OUT[i, 18] > 1.094 ? "no" : "ok")) + "/" + (OUT[i, 21] >= . ? "-" : (OUT[i, 21] > 1.094 ? "no" : "ok")))
        }
        _orq_ptab(S, (0, 1, rows(S)), (1))
        printf("{txt}Exp. fit: Kolmogorov-Smirnov test of exponential interarrival (a) and service (s) times at the 5%% level.\n")
        if (cw > 0 | cs > 0) printf("{txt}Total cost per %s by group is stored in r(bygroup) and saving().\n", tu)
        st_matrix(st_local("gm_name"), OUT)
        st_matrixcolstripe(st_local("gm_name"), (J(21, 1, ""), ("s", "lambda", "mu", "rho", "util", "P0", "Lq", "L", "Wq", "W",
            "Pwait", "lambda_eff", "Pblock", "SL", "TC", "n_arr", "cv_a", "ks_a", "n_svc", "cv_s", "ks_s")'))
        _orq_OUT = OUT
        return
    }

    /* ================= single group: detailed output ================= */
    lam = OUT[1, 2]
    mu = OUT[1, 3]
    cva = OUT[1, 17]
    cvs = OUT[1, 20]
    printf("\n{res}Queueing model: %s\n", mname)
    if (code == 5 | code == 6) printf("{txt}Arrival rate per idle customer (lambda) = %s%s\n", _orq_num(lam), rate)
    else printf("{txt}Arrival rate (lambda) = %s%s\n", _orq_num(lam), rate)
    printf("{txt}Service rate per server (mu) = %s%s;  mean service time = %s %s\n", _orq_num(mu), rate, _orq_num(1/mu), tu)
    if (code == 7) printf("{txt}Standard deviation of service time = %s %s\n", _orq_num(sd), tu)
    if (code == 11) printf("{txt}Coefficients of variation: interarrival times = %s, service times = %s\n", _orq_num(cva), _orq_num(cvs))

    if (datamode) {
        printf("\n{res}Estimates from the data\n")
        if (OUT[1, 16] < .) {
            printf("{txt}Interarrival times: n = %g, mean = %s %s, CV = %s  ->  lambda = 1/mean = %s%s\n", OUT[1, 16],
                _orq_num(1/lam), tu, _orq_num(OUT[1, 17]), _orq_num(lam), rate)
            printf("{txt}   Exponential fit (KS, Stephens): modified D = %s; %s\n", _orq_num(OUT[1, 18]), _orq_pstr(ksA[7]))
        }
        if (OUT[1, 19] < .) {
            printf("{txt}Service times     : n = %g, mean = %s %s, s.d. = %s, CV = %s  ->  mu = 1/mean = %s%s\n", OUT[1, 19],
                _orq_num(1/mu), tu, _orq_num(sd), _orq_num(OUT[1, 20]), _orq_num(mu), rate)
            printf("{txt}   Exponential fit (KS, Stephens): modified D = %s; %s\n", _orq_num(OUT[1, 21]), _orq_pstr(ksS[7]))
        }
        if ((ksA[7] < . & ksA[7] >= 3) | (ksS[7] < . & ksS[7] >= 3)) {
            if (ksA[7] < . & ksA[7] >= 3) printf("{txt}Advice: arrivals do not look Poisson; consider model(ggs), which uses the observed CVs.\n")
            else printf("{txt}Advice: service times do not look exponential; consider model(mg1) (one server) or model(ggs).\n")
        }
    }

    if (targets) {
        printf("\n{res}Staffing search: smallest number of servers meeting the targets\n")
        _orq_ptab(Sst, (0, 1, rows(Sst)), (1))
        if (srec < .) printf("{txt}Recommended number of servers = {res}%g{txt}; detailed results follow for s = %g.\n", srec, srec)
        else printf("{res}Note: no number of servers up to %g meets all targets; results are shown for s = %g.\n", smax, smax)
    }

    if (cols(sv) > 1) {
        Tab = OUT[., (1, 4, 6, 7, 8, 9, 10, 11, 5, 15, 14)]
        S = J(rows(OUT) + 1, 11, "")
        S[1, .] = ("s", "rho", "P0", "Lq", "L", "Wq", "W", "P(wait)", "Util.", "Total cost", "SL")
        best = .
        bests = .
        for (i = 1; i <= rows(OUT); i++) {
            if (OUT[i, 9] >= .) S[i + 1, .] = (strofreal(OUT[i, 1]), _orq_num(OUT[i, 4]), "unstable", "", "", "", "", "", "", "", "")
            else {
                S[i + 1, .] = (strofreal(OUT[i, 1]), _orq_num(OUT[i, 4]), _orq_num(OUT[i, 6]), _orq_num(OUT[i, 7]), _orq_num(OUT[i, 8]),
                    _orq_num(OUT[i, 9]), _orq_num(OUT[i, 10]), _orq_num(OUT[i, 11]), _orq_num(OUT[i, 5]),
                    (OUT[i, 15] < . ? _orq_num(OUT[i, 15]) : "-"), _orq_num(OUT[i, 14]))
                if (OUT[i, 15] < best) {
                    best = OUT[i, 15]
                    bests = OUT[i, 1]
                }
            }
        }
        printf("\n{res}Performance by number of servers\n")
        _orq_ptab(S, (0, 1, rows(S)), (1))
        if (sltime >= 0) printf("{txt}SL = service level, P(wait in queue <= %s %s).\n", _orq_num(sltime), tu)
        if (cw > 0 | cs > 0) {
            printf("{txt}Total cost per %s = s x %s (server cost) + %s x %s (waiting cost per customer)\n", tu,
                _orq_num(cs), _orq_num(cw), (waitq ? "Lq" : "L"))
            if (bests < .) printf("{txt}Minimum total cost = {res}%s{txt} with {res}%g{txt} server(s).\n", _orq_num(best), bests)
        }
        st_matrix(st_local("tm_name"), Tab)
        st_matrixcolstripe(st_local("tm_name"), (J(11, 1, ""), ("s", "rho", "P0", "Lq", "L", "Wq", "W", "Pwait", "util", "TC", "SL")'))
        st_local("best_s", strofreal(bests))
        _orq_OUT = OUT
        return
    }

    s = OUT[1, 1]
    R = _orq_calc(code, lam, mu, s, K, Npop, sd, cva, cvs, nmax, P)
    if (R[6] >= .) {
        printf("\n{res}Conclusion: traffic intensity rho = lambda/(s*mu) = %s >= 1, so the queue grows without limit (no steady state).\n",
            _orq_num(lam/(s*mu)))
        printf("{txt}Increase the service rate or the number of servers.\n")
        st_local("stable", "0")
        _orq_OUT = OUT
        return
    }
    r = lam/mu
    rho = lam/(s*mu)

    if (steps) {
        printf("\n{res}Step-by-step calculation\n")
        if (code == 1) {
            printf("{txt}rho = lambda/mu = %s/%s = %s\n", _orq_num(lam), _orq_num(mu), _orq_num(rho))
            printf("{txt}P0  = 1 - rho = %s\n", _orq_num(R[3]))
            printf("{txt}L   = rho/(1 - rho) = %s/%s = %s\n", _orq_num(rho), _orq_num(1 - rho), _orq_num(R[5]))
            printf("{txt}Lq  = rho^2/(1 - rho) = %s/%s = %s\n", _orq_num(rho^2), _orq_num(1 - rho), _orq_num(R[4]))
            printf("{txt}W   = 1/(mu - lambda) = 1/%s = %s %s\n", _orq_num(mu - lam), _orq_num(R[7]), tu)
            printf("{txt}Wq  = lambda/[mu(mu - lambda)] = %s/%s = %s %s\n", _orq_num(lam), _orq_num(mu*(mu - lam)), _orq_num(R[6]), tu)
            printf("{txt}Pn  = (1 - rho) rho^n;  P(wait) = rho = %s\n", _orq_num(rho))
            if (sltime >= 0) printf("{txt}P(Wq <= t) = 1 - rho exp[-(mu - lambda)t] = %s for t = %s\n", _orq_num(OUT[1, 14]), _orq_num(sltime))
        }
        else if (code == 2 | code == 11) {
            sum0 = 0
            term = 1
            for (n = 0; n <= s - 1; n++) {
                if (n > 0) term = term*r/n
                sum0 = sum0 + term
            }
            term = 1
            for (n = 1; n <= s; n++) term = term*r/n
            last = term/(1 - rho)
            printf("{txt}r = lambda/mu = %s;  rho = r/s = %s/%g = %s\n", _orq_num(r), _orq_num(r), s, _orq_num(rho))
            printf("{txt}P0 = [ sum(n=0..s-1) r^n/n!  +  r^s/(s!(1 - rho)) ]^(-1)\n")
            printf("{txt}   = [ %s + %s ]^(-1) = %s\n", _orq_num(sum0), _orq_num(last), _orq_num(1/(sum0 + last)))
            if (code == 2) {
                printf("{txt}Lq = P0 r^s rho / [s!(1 - rho)^2] = %s\n", _orq_num(R[4]))
                printf("{txt}Wq = Lq/lambda = %s/%s = %s %s\n", _orq_num(R[4]), _orq_num(lam), _orq_num(R[6]), tu)
            }
            else {
                printf("{txt}Wq(M/M/s) = %s %s;  correction (ca^2 + cs^2)/2 = (%s^2 + %s^2)/2 = %s\n", _orq_num(R[6]/((cva^2 + cvs^2)/2)), tu,
                    _orq_num(cva), _orq_num(cvs), _orq_num((cva^2 + cvs^2)/2))
                printf("{txt}Wq(G/G/s) = Wq(M/M/s) x correction = %s %s;  Lq = lambda Wq = %s\n", _orq_num(R[6]), tu, _orq_num(R[4]))
            }
            printf("{txt}W  = Wq + 1/mu = %s + %s = %s %s\n", _orq_num(R[6]), _orq_num(1/mu), _orq_num(R[7]), tu)
            printf("{txt}L  = lambda W = %s x %s = %s\n", _orq_num(lam), _orq_num(R[7]), _orq_num(R[5]))
            printf("{txt}P(wait) = r^s/(s!(1 - rho)) x P0 = %s   (Erlang C%s)\n", _orq_num(R[8]), (code == 11 ? ", approximate" : ""))
            if (code == 2) printf("{txt}Pn = P0 r^n/n! for n < s;  Pn = P0 r^n/(s! s^(n-s)) for n >= s\n")
            if (code == 2 & sltime >= 0) printf("{txt}P(Wq <= t) = 1 - P(wait) exp[-(s mu - lambda)t] = %s for t = %s\n", _orq_num(OUT[1, 14]), _orq_num(sltime))
        }
        else if (code == 7 | code == 8) {
            printf("{txt}rho = lambda/mu = %s\n", _orq_num(rho))
            if (code == 7) printf("{txt}Lq  = (lambda^2 sigma^2 + rho^2) / [2(1 - rho)] = (%s + %s)/%s = %s\n",
                _orq_num(lam^2*sd^2), _orq_num(rho^2), _orq_num(2*(1 - rho)), _orq_num(R[4]))
            else printf("{txt}Lq  = rho^2 / [2(1 - rho)]  (sigma = 0) = %s/%s = %s\n", _orq_num(rho^2), _orq_num(2*(1 - rho)), _orq_num(R[4]))
            printf("{txt}L   = Lq + rho = %s\n", _orq_num(R[5]))
            printf("{txt}Wq  = Lq/lambda = %s %s\n", _orq_num(R[6]), tu)
            printf("{txt}W   = Wq + 1/mu = %s %s\n", _orq_num(R[7]), tu)
            printf("{txt}P0  = 1 - rho = %s;  P(wait) = rho\n", _orq_num(R[3]))
        }
        else if (code == 9) {
            printf("{txt}r = lambda/mu = %s;  the number in the system is Poisson with mean r\n", _orq_num(r))
            printf("{txt}P0 = exp(-r) = %s;  L = r = %s;  W = 1/mu = %s %s;  nobody waits (Lq = Wq = 0)\n",
                _orq_num(R[3]), _orq_num(R[5]), _orq_num(R[7]), tu)
        }
        else {
            top = ((code == 3 | code == 4) ? K : (code == 10 ? s : Npop))
            if (code == 3 | code == 4 | code == 10) {
                printf("{txt}lambda(n) = %s for n < K = %g, and 0 when the system is full\n", _orq_num(lam), top)
                if (code == 3 & abs(rho - 1) > 1e-12) {
                    printf("{txt}rho = lambda/mu = %s;  P0 = (1 - rho)/(1 - rho^(K+1)) = %s\n", _orq_num(rho), _orq_num(R[3]))
                    printf("{txt}Pn = rho^n P0, n = 0..K\n")
                }
                else if (code == 3) printf("{txt}rho = 1, so Pn = 1/(K+1) = %s for every n\n", _orq_num(R[3]))
                if (code == 10) printf("{txt}Erlang B: P(block) = [r^s/s!] / sum(n=0..s) r^n/n! = %s with r = %s\n", _orq_num(R[10]), _orq_num(r))
            }
            else printf("{txt}lambda(n) = (N - n) x lambda = (%g - n) x %s\n", Npop, _orq_num(lam))
            printf("{txt}mu(n) = min(n, s) x mu, with s = %g\n", s)
            if (code != 3) {
                printf("{txt}Pn = P0 x product(k=1..n) lambda(k-1)/mu(k);  P0 = 1 / [1 + sum(n=1..%g) product(...)] = %s\n", top, _orq_num(R[3]))
            }
            printf("{txt}L  = sum n Pn = %s;  Lq = sum (n - s) Pn for n > s = %s\n", _orq_num(R[5]), _orq_num(R[4]))
            if (code == 3 | code == 4 | code == 10) printf("{txt}lambda_eff = lambda (1 - P_K) = %s x (1 - %s) = %s\n", _orq_num(lam), _orq_num(R[10]), _orq_num(R[9]))
            else printf("{txt}lambda_eff = lambda (N - L) = %s x (%g - %s) = %s\n", _orq_num(lam), Npop, _orq_num(R[5]), _orq_num(R[9]))
            printf("{txt}W  = L/lambda_eff = %s %s;  Wq = Lq/lambda_eff = %s %s   (Little's law)\n", _orq_num(R[7]), tu, _orq_num(R[6]), tu)
        }
    }

    S = J(20, 2, "")
    S[1, .] = ("Performance measure", "Value")
    i = 1
    if (R[1] < .) {
        i++
        S[i, .] = ("Traffic intensity rho = lambda/(s mu)", _orq_num(R[1]))
    }
    if (R[2] < .) {
        i++
        S[i, .] = ("Server utilization", _orq_num(R[2]))
    }
    i++
    S[i, .] = ("Number of servers s", (code == 9 ? "unlimited" : strofreal(s)))
    if (code == 3 | code == 4) {
        i++
        S[i, .] = ("System capacity K", strofreal(K))
    }
    if (code == 5 | code == 6) {
        i++
        S[i, .] = ("Calling population N", strofreal(Npop))
    }
    i++
    S[i, .] = ("P0  probability system is empty", _orq_num(R[3]))
    i++
    S[i, .] = ("P(an arrival has to wait)" + (code == 11 ? " (approx.)" : ""), _orq_num(R[8]))
    if (code == 3 | code == 4 | code == 10) {
        i++
        S[i, .] = ("P(system full: arrival turned away)", _orq_num(R[10]))
        i++
        S[i, .] = ("Arrivals lost per " + tu, _orq_num(lam*R[10]))
    }
    i++
    S[i, .] = ("Effective arrival rate", _orq_num(R[9]))
    i++
    S[i, .] = ("Lq  average number waiting in queue", _orq_num(R[4]))
    i++
    S[i, .] = ("L   average number in system", _orq_num(R[5]))
    i++
    S[i, .] = ("Wq  average time in queue (" + tu + ")", _orq_num(R[6]))
    i++
    S[i, .] = ("W   average time in system (" + tu + ")", _orq_num(R[7]))
    if (sltime >= 0) {
        i++
        S[i, .] = ("Service level P(Wq <= " + _orq_num(sltime) + ")", _orq_num(OUT[1, 14]))
    }
    tc = OUT[1, 15]
    if (cw > 0 | cs > 0) {
        i++
        S[i, .] = ("Total cost per " + tu, _orq_num(tc))
    }
    S = S[(1::i), .]
    printf("\n{res}Steady-state results\n")
    _orq_ptab(S, (0, 1, i), (1))
    if (cw > 0 | cs > 0) printf("{txt}Total cost = s x %s + %s x %s\n", _orq_num(cs), _orq_num(cw), (waitq ? "Lq" : "L"))
    if (code == 11) printf("{txt}G/G/s results are approximations (Allen-Cunneen); they are exact for M/M/s when both CVs equal 1.\n")

    if (rows(P) > 0) {
        top = min((rows(P) - 1, nmax))
        S = J(top + 2, 4, "")
        S[1, .] = ("n", "P(n)", "P(N <= n)", "P(N > n)")
        cum = 0
        for (n = 0; n <= top; n++) {
            cum = cum + P[n + 1]
            S[n + 2, .] = (strofreal(n), strtrim(strofreal(P[n + 1], "%10.6f")), strtrim(strofreal(cum, "%10.6f")),
                strtrim(strofreal(max((0, 1 - cum)), "%10.6f")))
        }
        printf("\n{res}Probability distribution of the number in the system\n")
        _orq_ptab(S, (0, 1, top + 2), (1))
        st_matrix(st_local("pm_name"), P[(1::(top + 1)), 1]')
        st_matrixcolstripe(st_local("pm_name"), (J(top + 1, 1, ""), ("P" :+ strofreal((0::top)))))
    }
    else printf("{txt}(The distribution of the number in the system has no simple closed form for this model.)\n")

    st_matrix(st_local("rm_name"), (R, tc, lam, mu, s, OUT[1, 14], cva, cvs))
    st_local("stable", "1")
    _orq_OUT = OUT
}

void _orq_writedata()
{
    external real matrix _orq_OUT
    external string matrix _orq_OUTS
    real scalar N, L
    real matrix idx
    N = rows(_orq_OUT)
    st_addobs(N)
    L = max(strlen(_orq_OUTS))
    if (L < 1) L = 1
    if (L > 2045) L = 2045
    idx = st_addvar("str" + strofreal(L), "group")
    st_sstore(., idx, _orq_OUTS)
    idx = st_addvar("double", ("s", "lambda", "mu", "rho", "util", "P0", "Lq", "L", "Wq", "W", "Pwait",
        "lambda_eff", "Pblock", "SL", "TC", "n_arr", "cv_a", "ks_a", "n_svc", "cv_s", "ks_s"))
    st_store(., idx, _orq_OUT)
    st_varlabel("s", "number of servers")
    st_varlabel("Pwait", "probability an arrival waits")
    st_varlabel("Pblock", "probability an arrival is turned away")
    st_varlabel("SL", "service level P(Wq <= sltime)")
    st_varlabel("TC", "total cost per unit of time")
    st_varlabel("ks_a", "modified KS statistic, exponential interarrivals (5% critical value 1.094)")
    st_varlabel("ks_s", "modified KS statistic, exponential service (5% critical value 1.094)")
}

end
