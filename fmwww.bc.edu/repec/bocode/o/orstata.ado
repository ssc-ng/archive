*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Operations research suite: overview, self-test and Python engine check

program define orstata, rclass
    version 14.0
    syntax [, SELFtest CHECKpython PYthon]

    if "`selftest'" == "" & "`checkpython'" == "" {
        di
        di as res "Operations research commands (orstata suite, version 2.0.4)"
        di as txt "Developer: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria"
        di as txt "{hline 72}"
        di as txt "  {help orsimplex:orsimplex}    linear programming: simplex tableaux, sensitivity, duality"
        di as txt "  {help ortransport:ortransport}  transportation problem: NWC/LCM/VAM, MODI, duals, cost ranging"
        di as txt "  {help orassign:orassign}     assignment problem: Hungarian method, duals, forcing penalties"
        di as txt "  {help orqueue:orqueue}      queueing models, estimation from data, staffing targets"
        di as txt "{hline 72}"
        di as txt "  {cmd:orstata, selftest}        check every command against known answers"
        di as txt "  {cmd:orstata, selftest python} also test the Python (HiGHS) engine"
        di as txt "  {cmd:orstata, checkpython}     check that Python, NumPy and SciPy are available"
        di as txt "{hline 72}"
        di as txt "  Full certification: {cmd:net get orstata} (downloads the example and"
        di as txt "  certification do-files), then {cmd:do orstata_certify_all.do}"
        di as txt "  Examples: {cmd:do or_examples.do}, or {cmd:do orsimplex_examples.do} etc."
        foreach c in orsimplex ortransport orassign orqueue _or_engine _or_fileopt _or_noopts {
            capture findfile `c'.ado
            if _rc di as err "  warning: `c'.ado not found on the ado-path"
        }
        exit
    }

    if "`checkpython'" != "" {
        _orstata_checkpy
        return scalar python_ok = r(python_ok)
        if "`selftest'" == "" exit
    }

    if "`selftest'" != "" {
        _orstata_selftest, `python'
        return scalar passed = r(passed)
        return scalar failed = r(failed)
    }
end

program define _orstata_checkpy, rclass
    version 14.0
    local ok 0
    if c(stata_version) < 16 {
        di as txt "Python engine: {err}not available{txt} (requires Stata 16 or later; this is Stata " c(stata_version) ")"
        return scalar python_ok = 0
        exit
    }
    capture findfile orstata_engine.py
    if _rc {
        di as err "orstata_engine.py was not found on the ado-path; reinstall the orstata package"
        return scalar python_ok = 0
        exit
    }
    di as txt "Engine file: " as res "`r(fn)'"
    capture python query
    if _rc {
        di as err "Python is not set up in Stata; see {help python} and {cmd:set python_exec}"
        return scalar python_ok = 0
        exit
    }
    local ok 1
    foreach mod in numpy scipy {
        capture python which `mod'
        if _rc {
            di as err "Python module `mod' not found; install it with: pip install `mod'"
            local ok 0
        }
        else di as txt "Python module `mod': " as res "found"
    }
    if `ok' di as txt "The Python engine is ready: use {bf:engine(python)} for large problems."
    return scalar python_ok = `ok'
end

program define _orstata_chk
    version 14.0
    args label expr expected tol
    if "`tol'" == "" local tol 1e-6
    capture scalar __ors_v = `expr'
    if _rc {
        di as txt "  FAIL  `label' (could not evaluate `expr')"
        scalar __ors_fail = __ors_fail + 1
        exit
    }
    if abs(__ors_v - (`expected')) <= `tol'*max(1, abs(`expected')) {
        scalar __ors_pass = __ors_pass + 1
        di as txt "  pass  `label'"
    }
    else {
        di as err "  FAIL  `label': got " %12.0g __ors_v ", expected " %12.0g (`expected')
        scalar __ors_fail = __ors_fail + 1
    }
end

program define _orstata_chks
    version 14.0
    args label got expected
    if `"`got'"' == `"`expected'"' {
        scalar __ors_pass = __ors_pass + 1
        di as txt "  pass  `label'"
    }
    else {
        di as err `"  FAIL  `label': got "`got'", expected "`expected'""'
        scalar __ors_fail = __ors_fail + 1
    }
end

program define _orstata_err
    version 14.0
    args label rc
    di as err "  FAIL  `label' stopped with error r(`rc')"
    scalar __ors_fail = __ors_fail + 1
end

program define _orstata_selftest, rclass
    version 14.0
    syntax [, PYthon]
    scalar __ors_pass = 0
    scalar __ors_fail = 0
    tempname c A b C s d T P S X
    tempfile tf

    preserve

    di as res _n "orsimplex"
    matrix `c' = (5, 4)
    matrix `A' = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
    matrix `b' = (24 \ 6 \ 1 \ 2)
    capture quietly orsimplex, c(`c') a(`A') b(`b') nosteps
    if _rc _orstata_err "simplex: standard maximization" _rc
    else {
        matrix `X' = r(x)
        matrix `S' = r(sens_obj)
        matrix `T' = r(sens_rhs)
        matrix `P' = r(dual)
        _orstata_chk "simplex: Z = 21" "r(Z)" 21
        _orstata_chk "simplex: x1 = 3" "el(`X',1,1)" 3
        _orstata_chk "simplex: x2 = 1.5" "el(`X',1,2)" 1.5
        _orstata_chk "simplex: shadow price 1 = 0.75" "el(`P',1,1)" 0.75
        _orstata_chk "simplex: shadow price 2 = 0.5" "el(`P',1,2)" 0.5
        _orstata_chk "simplex: c1 allowable increase = 1" "el(`S',1,4)" 1
        _orstata_chk "simplex: c1 allowable decrease = 3" "el(`S',1,5)" 3
        _orstata_chk "simplex: c2 allowable decrease = 2/3" "el(`S',2,5)" 2/3
        _orstata_chk "simplex: b1 allowable increase = 12" "el(`T',1,4)" 12
        _orstata_chk "simplex: b1 allowable decrease = 4" "el(`T',1,5)" 4
        _orstata_chk "simplex: dual objective W = 21" "r(W)" 21
    }
    matrix `c' = (4, 1)
    matrix `A' = (3, 1 \ 4, 3 \ 1, 2)
    matrix `b' = (3 \ 6 \ 4)
    foreach m in bigm twophase {
        capture quietly orsimplex, c(`c') a(`A') b(`b') constraints(= >= <=) min method(`m') nosteps
        if _rc _orstata_err "simplex: `m' minimization" _rc
        else {
            matrix `P' = r(dual)
            _orstata_chk "simplex: `m' Z = 17/5" "r(Z)" 3.4
            _orstata_chk "simplex: `m' dual 1 = 1.4" "el(`P',1,1)" 1.4
            _orstata_chk "simplex: `m' dual 3 = -0.2" "el(`P',1,3)" -0.2
        }
    }
    matrix `c' = (1, 1)
    matrix `A' = (1, 0 \ 1, 0)
    matrix `b' = (1 \ 2)
    foreach m in bigm twophase {
        capture quietly orsimplex, c(`c') a(`A') b(`b') constraints(<= >=) method(`m') nosteps
        if _rc _orstata_err "simplex: infeasible (`m')" _rc
        else _orstata_chks "simplex: infeasible detected (`m')" "`r(status)'" "infeasible"
    }
    matrix `A' = (1, -1)
    matrix `b' = (1)
    capture quietly orsimplex, c(`c') a(`A') b(`b') nosteps
    if _rc _orstata_err "simplex: unbounded" _rc
    else _orstata_chks "simplex: unbounded detected" "`r(status)'" "unbounded"
    matrix `c' = (0.75, -150, 0.02, -6)
    matrix `A' = (0.25, -60, -0.04, 9 \ 0.5, -90, -0.02, 3 \ 0, 0, 1, 0)
    matrix `b' = (0 \ 0 \ 1)
    capture quietly orsimplex, c(`c') a(`A') b(`b') nosteps
    if _rc _orstata_err "simplex: Beale cycling example" _rc
    else _orstata_chk "simplex: Beale cycling example Z = 1/20" "r(Z)" 0.05
    quietly {
        clear
        * (no -input- here: a line "end" would close this program)
        set obs 5
        gen str10 row = word("profit paint1 paint2 market demand", _n)
        gen double x1 = real(word("5 6 1 -1 0", _n))
        gen double x2 = real(word("4 4 2 1 1", _n))
        gen double rhs = real(word(". 24 6 1 2", _n))
        gen str4 type = cond(_n == 1, "max", "<=")
    }
    if c(stata_version) >= 16 local svopt `"saving(`"`tf'"', replace)"'
    else local svopt ""
    capture quietly orsimplex x1 x2, rhs(rhs) ctype(type) cnames(row) nosteps `svopt'
    if _rc _orstata_err "simplex: dataset input" _rc
    else {
        _orstata_chk "simplex: dataset input Z = 21" "r(Z)" 21
        if c(stata_version) >= 16 {
            capture use `"`tf'"', clear
            if _rc _orstata_err "simplex: saving()" _rc
            else _orstata_chk "simplex: saving() has 6 rows" "_N" 6
        }
    }
    if "`python'" != "" {
        matrix `c' = (5, 4)
        matrix `A' = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
        matrix `b' = (24 \ 6 \ 1 \ 2)
        capture quietly orsimplex, c(`c') a(`A') b(`b') engine(python)
        if _rc _orstata_err "simplex: engine(python)" _rc
        else {
            matrix `P' = r(dual)
            _orstata_chk "simplex: engine(python) Z = 21" "r(Z)" 21
            _orstata_chk "simplex: engine(python) shadow price 1 = 0.75" "el(`P',1,1)" 0.75
        }
    }

    di as res _n "ortransport"
    matrix `C' = (19, 30, 50, 10 \ 70, 30, 40, 60 \ 40, 8, 70, 20)
    matrix `s' = (7 \ 9 \ 18)
    matrix `d' = (5, 8, 7, 14)
    local init_nwc 1015
    local init_lcm 814
    local init_vam 779
    foreach m in nwc lcm vam {
        capture quietly ortransport, cost(`C') supply(`s') demand(`d') method(`m') nosteps
        if _rc _orstata_err "transport: `m'" _rc
        else {
            _orstata_chk "transport: `m' initial cost = `init_`m''" "r(initial)" `init_`m''
            _orstata_chk "transport: `m' optimal cost = 743" "r(total)" 743
        }
    }
    matrix `C' = (4, 8, 8 \ 16, 24, 16 \ 8, 16, 24)
    matrix `s' = (76 \ 82 \ 77)
    matrix `d' = (72, 102, 41)
    capture quietly ortransport, cost(`C') supply(`s') demand(`d') nosteps
    if _rc _orstata_err "transport: unbalanced" _rc
    else _orstata_chk "transport: unbalanced optimal cost = 2424" "r(total)" 2424
    matrix `P' = (12, ., 10 \ 9, 14, 8 \ 11, 7, 13)
    capture quietly ortransport, cost(`P') supply(`s') demand(`d') max nosteps
    if _rc _orstata_err "transport: maximization with prohibited route" _rc
    else _orstata_chk "transport: maximization with prohibited route = 2685" "r(total)" 2685
    quietly {
        clear
        * (no -input- here: a line "end" would close this program)
        matrix `C' = (19, 30, 50, 10 \ 70, 30, 40, 60 \ 40, 8, 70, 20)
        set obs 12
        gen long i = ceil(_n/4)
        gen long j = mod(_n - 1, 4) + 1
        gen str6 src = "S" + string(i)
        gen str6 dst = "D" + string(j)
        gen double cost = .
        forvalues k = 1/12 {
            replace cost = `C'[`=ceil(`k'/4)', `=mod(`k'-1, 4)+1'] in `k'
        }
        gen double sup = real(word("7 9 18", i))
        gen double dem = real(word("5 8 7 14", j))
        drop i j
    }
    capture quietly ortransport cost, from(src) to(dst) supply(sup) demand(dem) nosteps
    if _rc _orstata_err "transport: dataset input" _rc
    else _orstata_chk "transport: dataset input optimal cost = 743" "r(total)" 743
    if "`python'" != "" {
        capture quietly ortransport cost, from(src) to(dst) supply(sup) demand(dem) engine(python)
        if _rc _orstata_err "transport: engine(python)" _rc
        else _orstata_chk "transport: engine(python) optimal cost = 743" "r(total)" 743
    }

    di as res _n "orassign"
    matrix `T' = (10, 12, 19, 11 \ 5, 10, 7, 8 \ 12, 14, 13, 11 \ 8, 15, 11, 9)
    foreach o in steps nosteps {
        capture quietly orassign, cost(`T') `o'
        if _rc _orstata_err "assign: minimization (`o')" _rc
        else _orstata_chk "assign: minimum total = 38 (`o')" "r(total)" 38
    }
    matrix `S' = (62, 78, 50, 101, 82 \ 71, 84, 61, 73, 59 \ 87, 92, 111, 71, 81 \ 48, 64, 87, 77, .)
    capture quietly orassign, cost(`S') max nosteps
    if _rc _orstata_err "assign: maximization" _rc
    else _orstata_chk "assign: maximum total = 359" "r(total)" 359
    quietly {
        clear
        set obs 16
        gen worker = ceil(_n/4)
        gen job = mod(_n - 1, 4) + 1
        gen time = .
        local vals 10 12 19 11 5 10 7 8 12 14 13 11 8 15 11 9
        forvalues i = 1/16 {
            local v : word `i' of `vals'
            replace time = `v' in `i'
        }
    }
    capture quietly orassign time, from(worker) to(job)
    if _rc _orstata_err "assign: dataset input" _rc
    else _orstata_chk "assign: dataset input total = 38" "r(total)" 38
    if "`python'" != "" {
        capture quietly orassign time, from(worker) to(job) engine(python)
        if _rc _orstata_err "assign: engine(python)" _rc
        else _orstata_chk "assign: engine(python) total = 38" "r(total)" 38
    }

    di as res _n "orqueue"
    capture quietly orqueue, model(mm1) lambda(4) mu(6)
    if _rc _orstata_err "queue: M/M/1" _rc
    else {
        _orstata_chk "queue: M/M/1 L = 2" "r(L)" 2
        _orstata_chk "queue: M/M/1 Wq = 1/3" "r(Wq)" 1/3
    }
    capture quietly orqueue, model(mms) lambda(10) mu(4) servers(3) sltime(0.1)
    if _rc _orstata_err "queue: M/M/3" _rc
    else {
        _orstata_chk "queue: M/M/3 P0 = 0.044944" "r(P0)" 0.0449438202
        _orstata_chk "queue: M/M/3 Lq = 3.511236" "r(Lq)" 3.5112359551
        _orstata_chk "queue: M/M/3 service level = 0.425049" "r(SL)" 0.4250486285
    }
    capture quietly orqueue, model(mmss) lambda(10) mu(4) servers(3)
    if _rc _orstata_err "queue: Erlang B" _rc
    else _orstata_chk "queue: Erlang B blocking = 0.282167" "r(Pblock)" 0.2821670429
    capture quietly orqueue, model(mms) lambda(10) mu(4) maxwq(0.1)
    if _rc _orstata_err "queue: staffing target" _rc
    else _orstata_chk "queue: servers needed for Wq <= 0.1 = 4" "r(s_recommended)" 4
    capture quietly orqueue, model(ggs) lambda(10) mu(4) servers(3) cva(1) cvs(1)
    if _rc _orstata_err "queue: G/G/s" _rc
    else _orstata_chk "queue: G/G/3 with CV = 1 equals M/M/3 Lq" "r(Lq)" 3.5112359551
    capture quietly orqueue, model(mminf) lambda(10) mu(4)
    if _rc _orstata_err "queue: M/M/inf" _rc
    else _orstata_chk "queue: M/M/inf L = 2.5" "r(L)" 2.5
    quietly {
        clear
        set obs 20
        gen branch = cond(_n <= 10, 1, 2)
        gen double ia = mod(_n - 1, 10)/10 + 0.1
        gen double st = 0.2
    }
    capture quietly orqueue, model(mm1) interarrival(ia) mu(4)
    if _rc _orstata_err "queue: estimation from data" _rc
    else _orstata_chk "queue: lambda estimated = 1/0.55" "r(lambda)" 1/0.55
    capture quietly orqueue, model(mms) interarrival(ia) servicetime(st) servers(1) by(branch)
    if _rc _orstata_err "queue: by() groups" _rc
    else _orstata_chk "queue: by() returns 2 groups" "r(groups)" 2

    restore

    di
    di as res "Self-test: " as txt scalar(__ors_pass) " passed, " ///
        as `=cond(scalar(__ors_fail) > 0, "err", "txt")' scalar(__ors_fail) " failed"
    if scalar(__ors_fail) > 0 di as err "Please report the failed checks with your Stata version (" c(stata_version) ")."
    return scalar passed = scalar(__ors_pass)
    return scalar failed = scalar(__ors_fail)
    scalar drop __ors_pass __ors_fail
    capture scalar drop __ors_v
end
