*! version 1.1.1  06dec2026
*! pertcpm: CPM, PERT, Monte Carlo risk analysis, crashing, resource levelling
*! Dr. Yusuf Toyin Yusuf, Department of Economics and Development Studies,
*! Kwara State University, Malete, Nigeria -- yusuf.yusuf@kwasu.edu.ng

program define pertcpm, rclass
    version 16

    syntax varname [if] [in] , PREDecessors(varname)                      ///
        [ Duration(varname numeric)                                         ///
          Optimistic(varname numeric) MOSTlikely(varname numeric)           ///
          Pessimistic(varname numeric)                                      ///
          BY(varname) FRAME(name) SAVing(string asis)                       ///
          TARGet(string) PROBability(numlist max=1 >0 <1)                   ///
          SIMulate(integer 0) SIMDist(string) SEED(string)                  ///
          CRASHTime(varname numeric) NORMALCost(varname numeric)            ///
          CRASHCost(varname numeric) DEADline(string) TRADEoff              ///
          TRADEStep(numlist max=1 >0)                                       ///
          RESource(varname numeric) COST(varname numeric)                   ///
          PERiod(real 1) LEVELling                                          ///
          STARTdate(string) WORKdays                                        ///
          GANTT NETwork SIMGraph RESGraph SCURVE                            ///
          GENerate(name) REPLACE NOTABle MAXPaths(integer 20)               ///
          FORmat(string)                                                    ///
          ganttopts(string asis) netopts(string asis)                       ///
          tradeopts(string asis) simopts(string asis)                       ///
          resopts(string asis) scurveopts(string asis) ]

    /* ---------------- basic option checks ----------------------------- */
    if "`format'" == "" local format "%9.2f"
    capture noisily confirm numeric format `format'
    if _rc exit 198
    if `maxpaths' < 1 {
        di as err "maxpaths() must be a positive integer"
        exit 198
    }
    if `period' <= 0 {
        di as err "period() must be positive"
        exit 198
    }

    local pert 0
    if "`optimistic'`mostlikely'`pessimistic'" != "" {
        if "`optimistic'" == "" | "`mostlikely'" == "" | "`pessimistic'" == "" {
            di as err "PERT requires all of optimistic(), mostlikely() and pessimistic()"
            exit 198
        }
        if "`duration'" != "" {
            di as err "specify either duration() (CPM) or the three PERT estimates, not both"
            exit 198
        }
        local pert 1
    }
    else if "`duration'" == "" {
        di as err "specify duration() for CPM, or optimistic(), mostlikely() and pessimistic() for PERT"
        exit 198
    }

    local crash 0
    if "`crashtime'`normalcost'`crashcost'`deadline'`tradeoff'" != "" {
        if "`crashtime'" == "" | "`normalcost'" == "" | "`crashcost'" == "" {
            di as err "crashing requires crashtime(), normalcost() and crashcost()"
            exit 198
        }
        if `pert' {
            di as err "crashing is available in CPM mode; supply the normal time in duration()"
            exit 198
        }
        if `"`deadline'"' == "" & "`tradeoff'" == "" {
            di as err "with crashing variables specify deadline(), tradeoff, or both"
            exit 198
        }
        local crash 1
    }
    if (`"`target'"' != "" | "`probability'" != "" | `simulate' != 0) & !`pert' {
        di as err "target(), probability() and simulate() require PERT estimates"
        exit 198
    }
    if `simulate' < 0 {
        di as err "simulate() must be a positive number of replications"
        exit 198
    }
    if "`simdist'" == "" local simdist beta
    local simdist = lower("`simdist'")
    if !inlist("`simdist'", "beta", "triangular", "uniform") {
        di as err "simdist() must be beta, triangular or uniform"
        exit 198
    }
    if "`simgraph'" != "" & `simulate' == 0 {
        di as err "simgraph requires simulate(#)"
        exit 198
    }
    if "`levelling'`resgraph'" != "" & "`resource'" == "" {
        di as err "level and resgraph require resource()"
        exit 198
    }
    if "`scurve'" != "" & "`cost'" == "" {
        di as err "scurve requires cost()"
        exit 198
    }
    if "`tradestep'" != "" & "`tradeoff'" == "" {
        di as err "tradestep() requires tradeoff"
        exit 198
    }
    if "`workdays'" != "" & `"`startdate'"' == "" {
        di as err "workdays requires startdate()"
        exit 198
    }
    if "`by'" != "" {
        if "`gantt'`network'`simgraph'`resgraph'`scurve'`tradeoff'" != "" {
            di as err "graphs and tradeoff are produced for a single project; omit by() or select one project with if"
            exit 198
        }
    }
    else if "`frame'" != "" | `"`saving'"' != "" {
        di as err "frame() and saving() require by()"
        exit 198
    }
    if "`frame'" == "" local frame pertcpm_results
    if `"`saving'"' != "" {
        gettoken savefile saveopt : saving, parse(",")
        gettoken comma saveopt : saveopt, parse(",")
        local saveopt = strtrim(`"`saveopt'"')
        if !inlist(`"`saveopt'"', "", "replace") {
            di as err "saving() allows only the replace suboption"
            exit 198
        }
    }

    /* target() and deadline(): a number or a numeric variable ---------- */
    foreach o in target deadline {
        local `o'var
        local `o'num
        if `"``o''"' != "" {
            capture confirm number ``o''
            if !_rc local `o'num ``o''
            else {
                capture confirm numeric variable ``o''
                if _rc {
                    di as err "`o'() must be a number or a numeric variable"
                    exit 198
                }
                unab `o'var : ``o''
            }
        }
    }
    if "`deadlinenum'" != "" {
        if `deadlinenum' < 0 {
            di as err "deadline() must be non-negative"
            exit 198
        }
    }

    local sdate .
    if `"`startdate'"' != "" {
        local sdate = date(`"`startdate'"', "YMD")
        if missing(`sdate') local sdate = date(`"`startdate'"', "DMY")
        if missing(`sdate') local sdate = date(`"`startdate'"', "MDY")
        if missing(`sdate') {
            di as err `"startdate(): cannot read "`startdate'" as a date; use, for example, 2027-01-04"'
            exit 198
        }
    }
    if "`seed'" != "" set seed `seed'

    /* ---------------- sample -------------------------------------------- */
    marksample touse, strok
    markout `touse' `duration' `optimistic' `mostlikely' `pessimistic'      ///
        `crashtime' `normalcost' `crashcost'
    if "`by'" != "" markout `touse' `by', strok
    quietly count if `touse'
    if r(N) == 0 error 2000
    local nact = r(N)

    tempvar sid spred
    capture confirm string variable `varlist'
    if _rc quietly gen str244 `sid' = strtrim(string(`varlist', "%18.0g")) if `touse'
    else   quietly gen str244 `sid' = strtrim(`varlist') if `touse'
    capture confirm string variable `predecessors'
    if _rc {
        quietly gen str244 `spred' = cond(missing(`predecessors'), "",      ///
            strtrim(string(`predecessors', "%18.0g"))) if `touse'
    }
    else quietly gen str244 `spred' = strtrim(`predecessors') if `touse'

    /* ---------------- input checks ------------------------------------- */
    if `pert' {
        quietly count if `touse' & (`optimistic' < 0 |                     ///
            `optimistic' > `mostlikely' | `mostlikely' > `pessimistic')
        if r(N) {
            di as err "PERT estimates must satisfy 0 <= optimistic <= most likely <= pessimistic (`r(N)' violation(s))"
            exit 498
        }
    }
    else {
        quietly count if `touse' & `duration' < 0
        if r(N) {
            di as err "durations must be non-negative (`r(N)' violation(s))"
            exit 498
        }
    }
    if `crash' {
        quietly count if `touse' & (`crashtime' < 0 | `crashtime' > `duration')
        if r(N) {
            di as err "crash times must satisfy 0 <= crashtime <= duration (`r(N)' violation(s))"
            exit 498
        }
        quietly count if `touse' & `crashcost' < `normalcost'
        if r(N) {
            di as err "crash cost cannot be lower than normal cost (`r(N)' violation(s))"
            exit 498
        }
    }
    foreach v in resource cost {
        if "``v''" != "" {
            quietly count if `touse' & ``v'' < 0
            if r(N) {
                di as err "`v'() must be non-negative (`r(N)' violation(s))"
                exit 498
            }
        }
    }

    /* ---------------- output variables --------------------------------- */
    local alln es ef ls lf tf ff crit te var level crash newdur ci lstart esdate efdate lfdate
    local outn es ef ls lf tf ff crit te var level
    if `crash' & `"`deadline'"' != "" local outn `outn' crash newdur
    if `simulate'                      local outn `outn' ci
    if "`levelling'" != ""             local outn `outn' lstart
    if `"`startdate'"' != ""           local outn `outn' esdate efdate lfdate
    if "`generate'" != "" {
        if strlen("`generate'") > 24 {
            di as err "generate() stub must be 24 characters or fewer"
            exit 198
        }
        foreach s of local outn {
            if "`replace'" == "" confirm new variable `generate'_`s'
        }
    }
    local outv
    foreach s of local alln {
        tempvar v_`s'
        quietly gen double `v_`s'' = .
        local outv `outv' `v_`s''
    }

    tempname RS NODES ARCS TRD SIMQ PROF SCUR SUM
    local maxmat 800
    capture local maxmat = c(max_matdim)
    if "`maxmat'" == "" | "`maxmat'" == "." local maxmat 800
    mata: _pcpm_main()

    /* ---------------- generate ----------------------------------------- */
    if "`generate'" != "" {
        foreach s of local outn {
            capture drop `generate'_`s'
            quietly gen double `generate'_`s' = `v_`s''
        }
        label var `generate'_es    "Earliest start"
        label var `generate'_ef    "Earliest finish"
        label var `generate'_ls    "Latest start"
        label var `generate'_lf    "Latest finish"
        label var `generate'_tf    "Total float (slack)"
        label var `generate'_ff    "Free float"
        label var `generate'_crit  "Critical activity (1 = yes)"
        label var `generate'_te    "Duration used (PERT expected time)"
        label var `generate'_var   "PERT activity variance"
        label var `generate'_level "Network level (for drawing)"
        if `crash' & `"`deadline'"' != "" {
            label var `generate'_crash  "Time units crashed"
            label var `generate'_newdur "Duration after crashing"
        }
        if `simulate' label var `generate'_ci "Criticality index (share of simulations critical)"
        if "`levelling'" != "" label var `generate'_lstart "Start time in resource-levelled schedule"
        if `"`startdate'"' != "" {
            format `generate'_esdate `generate'_efdate `generate'_lfdate %td
            label var `generate'_esdate "Earliest start date"
            label var `generate'_efdate "Earliest finish date (last working day)"
            label var `generate'_lfdate "Latest finish date (last working day)"
        }
    }

    /* ---------------- batch mode --------------------------------------- */
    if "`by'" != "" {
        capture mata: rmexternal("_pcpm_simT")
        if `"`saving'"' != "" {
            if "`saveopt'" != "" frame `frame': save `"`savefile'"', `saveopt'
            else                 frame `frame': save `"`savefile'"'
        }
        return scalar N        = `nact'
        return scalar projects = `pcpm_groups'
        return local  frame    "`frame'"
        return local  method   = cond(`pert', "PERT", "CPM")
        exit
    }

    /* ---------------- graphs ------------------------------------------- */
    if "`gantt'" != "" {
        _pcpm_gantt `touse' `sid' `v_es' `v_ef' `v_lf' `v_tf' `v_crit',    ///
            n(`nact') opts(`ganttopts')
    }
    if "`network'" != "" {
        if `nact' > 300 di as txt "(network diagram skipped: more than 300 activities would be unreadable)"
        else _pcpm_network, nodes(`NODES') arcs(`ARCS') ids(`pcpm_ids') opts(`netopts')
    }
    if `crash' & "`tradeoff'" != "" _pcpm_tradeoff, m(`TRD') opts(`tradeopts')
    if "`simgraph'" != "" _pcpm_simgraph, target(`targetnum') opts(`simopts')
    if "`resgraph'" != "" _pcpm_resgraph, m(`PROF') lev(`levelling') per(`period') opts(`resopts')
    if "`scurve'" != ""   _pcpm_scurve, m(`SCUR') opts(`scurveopts')
    capture mata: rmexternal("_pcpm_simT")

    /* ---------------- returns ------------------------------------------ */
    return scalar N           = `nact'
    return scalar duration    = `pcpm_T'
    return scalar n_critical  = `pcpm_ncrit'
    return scalar n_paths     = `pcpm_npaths'
    return local  critical      "`pcpm_critical'"
    forvalues k = 1/`pcpm_npaths' {
        return local path`k' "`pcpm_path`k''"
    }
    if `pert' {
        return scalar variance = `pcpm_var'
        return scalar sd       = `pcpm_sd'
        if "`pcpm_prob'" != "" {
            return scalar target = `pcpm_target'
            return scalar prob   = `pcpm_prob'
        }
        if "`probability'" != "" {
            return scalar probability = `probability'
            return scalar time_p      = `pcpm_timep'
        }
        if `simulate' {
            return scalar sim_reps = `simulate'
            return scalar sim_mean = `pcpm_smean'
            return scalar sim_sd   = `pcpm_ssd'
            return scalar sim_p95  = `pcpm_sp95'
            if "`pcpm_sprob'" != ""  return scalar sim_prob  = `pcpm_sprob'
            if "`pcpm_stimep'" != "" return scalar sim_time_p = `pcpm_stimep'
            return local  simdist "`simdist'"
            if "`pcpm_hasmat'" == "1" return matrix sim_quantiles = `SIMQ'
        }
    }
    if `crash' {
        return scalar duration_min = `pcpm_Tmin'
        return scalar normal_cost  = `pcpm_ncost'
        if `"`deadline'"' != "" {
            return scalar deadline         = `pcpm_dead'
            return scalar crash_cost       = `pcpm_ccost'
            return scalar total_cost       = `pcpm_tcost'
            return scalar duration_crashed = `pcpm_Tnew'
        }
        if "`tradeoff'" != "" return matrix tradeoff = `TRD'
    }
    if "`resource'" != "" {
        return scalar peak_es = `pcpm_peakes'
        return scalar peak_ls = `pcpm_peakls'
        if "`levelling'" != "" return scalar peak_levelled = `pcpm_peaklv'
        if "`pcpm_hasmat'" == "1" return matrix resource_profile = `PROF'
    }
    if "`cost'" != "" {
        return scalar budget = `pcpm_budget'
        if "`pcpm_hasmat'" == "1" return matrix scurve = `SCUR'
    }
    if "`pcpm_hasmat'" == "1" {
        return matrix network_arcs  = `ARCS'
        return matrix network_nodes = `NODES'
        return matrix schedule      = `RS'
    }
    return local method = cond(`pert', "PERT", "CPM")
end

/* ===================================================================== */
program define _pcpm_gantt
    syntax varlist(min=7 max=7) , n(integer) [ opts(string asis) ]
    tokenize `varlist'
    local touse `1'
    local sid   `2'
    local es    `3'
    local ef    `4'
    local lf    `5'
    local tf    `6'
    local crit  `7'
    preserve
    quietly keep if `touse'
    quietly keep `sid' `es' `ef' `lf' `tf' `crit'
    tempvar ord pos
    quietly gen long `ord' = _n
    sort `es' `ef' `ord'
    quietly gen long `pos' = _n
    if `n' <= 60 {
        capture label drop _pcpm_lbl
        forvalues i = 1/`n' {
            label define _pcpm_lbl `i' `"`=`sid'[`i']'"', add
        }
        label values `pos' _pcpm_lbl
        local ylab ylabel(1(1)`n', valuelabel angle(0) labsize(small) nogrid)
    }
    else local ylab ylabel(none)
    quietly count if `crit' == 0
    local nnc = r(N)
    quietly count if `crit' == 0 & `tf' > 0
    local nfl = r(N)
    local plots (rbar `es' `ef' `pos' if `crit' == 1, horizontal              ///
        barwidth(.6) fcolor(cranberry) lcolor(cranberry))
    local leg order(1 "Critical"
    local k 1
    if `nnc' {
        local plots `plots' (rbar `es' `ef' `pos' if `crit' == 0, horizontal  ///
            barwidth(.6) fcolor(navy) lcolor(navy))
        local ++k
        local leg `leg' `k' "Non-critical"
    }
    if `nfl' {
        local plots `plots' (rbar `ef' `lf' `pos' if `crit' == 0 & `tf' > 0, ///
            horizontal barwidth(.2) fcolor(gs11) lcolor(gs11))
        local ++k
        local leg `leg' `k' "Total float"
    }
    local leg `leg')
    twoway `plots', `ylab' yscale(reverse) ytitle("Activity")             ///
        xtitle("Time") legend(`leg' rows(1) position(6))                  ///
        title("Gantt chart (earliest-start schedule)") `opts'
    restore
end

/* ===================================================================== */
program define _pcpm_network
    syntax , nodes(name) arcs(name) ids(string) [ opts(string asis) ]
    preserve
    quietly drop _all
    local nn = rowsof(`nodes')
    local na = rowsof(`arcs')
    if `na' == 1 & missing(`arcs'[1,1]) local na 0
    quietly set obs `= max(`nn', `na', 1)'
    quietly svmat double `nodes', names(col)
    if `na' quietly svmat double `arcs', names(col)
    else {
        foreach v in ax1 ay1 ax2 ay2 acrit {
            quietly gen double `v' = .
        }
    }
    quietly gen str244 nlab = ""
    quietly gen str244 nlab2 = ""
    forvalues i = 1/`nn' {
        gettoken w ids : ids
        quietly replace nlab = `"`w'"' in `i'
    }
    quietly replace nlab2 = string(nes, "%9.4g") + "-" + string(nef, "%9.4g") in 1/`nn'
    quietly count if acrit == 0
    local na0 = r(N)
    quietly count if acrit == 1
    local na1 = r(N)
    quietly count if ncrit == 0
    local nn0 = r(N)
    local plots
    if `na0' local plots `plots' (pcarrow ay1 ax1 ay2 ax2 if acrit == 0,      ///
        lcolor(gs8) mcolor(gs8) barbsize(1.5))
    if `na1' local plots `plots' (pcarrow ay1 ax1 ay2 ax2 if acrit == 1,      ///
        lcolor(cranberry) mcolor(cranberry) lwidth(medthick) barbsize(1.5))
    if `nn0' local plots `plots' (scatter ny nx if ncrit == 0, msymbol(O)     ///
        msize(vlarge) mcolor(navy) mlabel(nlab) mlabposition(0)               ///
        mlabcolor(white) mlabsize(vsmall))
    local plots `plots' (scatter ny nx if ncrit == 1, msymbol(O)              ///
        msize(vlarge) mcolor(cranberry) mlabel(nlab) mlabposition(0)          ///
        mlabcolor(white) mlabsize(vsmall))
    local plots `plots' (scatter ny nx, msymbol(none) mlabel(nlab2)           ///
        mlabposition(6) mlabgap(3) mlabsize(vsmall) mlabcolor(black))
    quietly summarize nx
    local x0 = r(min) - .5
    local x1 = r(max) + .5
    quietly summarize ny
    local y0 = r(min) - .8
    local y1 = r(max) + .6
    twoway `plots', xscale(off range(`x0' `x1')) yscale(off range(`y0' `y1')) ///
        xlabel(none) ylabel(none, nogrid) legend(off)                         ///
        title("Activity-on-node network")                                     ///
        note("Red = critical. Label below node: earliest start-earliest finish") `opts'
    restore
end

/* ===================================================================== */
program define _pcpm_tradeoff
    syntax , m(name) [ opts(string asis) ]
    preserve
    quietly drop _all
    quietly svmat double `m', names(col)
    twoway (connected crashcost duration, sort mcolor(navy) lcolor(navy)),  ///
        xtitle("Project duration") ytitle("Minimum crashing cost")          ///
        title("Time-cost trade-off curve") `opts'
    restore
end

program define _pcpm_simgraph
    syntax , [ target(string) opts(string asis) ]
    preserve
    quietly drop _all
    mata: _pcpm_simdata()
    local xl
    if "`target'" != "" local xl xline(`target', lcolor(cranberry) lpattern(dash))
    histogram simT, fcolor(navy%60) lcolor(white) `xl'                       ///
        xtitle("Simulated project duration") ytitle("Density")                ///
        title("Monte Carlo distribution of project duration") `opts'
    restore
end

program define _pcpm_resgraph
    syntax , m(name) per(real) [ lev(string) opts(string asis) ]
    preserve
    quietly drop _all
    quietly svmat double `m', names(col)
    if "`lev'" != "" {
        twoway (bar load_es tmid, barwidth(`per') fcolor(navy%50) lcolor(navy%50)) ///
               (line load_lv tmid, connect(stairstep) lcolor(cranberry) lwidth(medthick)), ///
            legend(order(1 "Earliest-start schedule" 2 "Levelled schedule") rows(1) position(6)) ///
            xtitle("Time") ytitle("Resource required per period")                     ///
            title("Resource loading profile") `opts'
    }
    else {
        twoway (bar load_es tmid, barwidth(`per') fcolor(navy%60) lcolor(navy%60)) ///
               (line load_ls tmid, connect(stairstep) lcolor(dkorange) lwidth(medthick)), ///
            legend(order(1 "Earliest-start schedule" 2 "Latest-start schedule") rows(1) position(6)) ///
            xtitle("Time") ytitle("Resource required per period")                     ///
            title("Resource loading profile") `opts'
    }
    restore
end

program define _pcpm_scurve
    syntax , m(name) [ opts(string asis) ]
    preserve
    quietly drop _all
    quietly svmat double `m', names(col)
    twoway (line cum_es t, lcolor(navy) lwidth(medthick))                     ///
           (line cum_ls t, lcolor(cranberry) lwidth(medthick)),               ///
        legend(order(1 "Earliest-start schedule" 2 "Latest-start schedule") rows(1) position(6)) ///
        xtitle("Time") ytitle("Cumulative planned cost")                      ///
        title("Budget S-curves (planned value envelope)") `opts'
    restore
end

/* ===================================================================== */
version 16
mata:

struct _pcpm_net {
    real scalar      n
    string colvector ids
    real matrix      arcsF, arcsP
    real colvector   fs, fe, ps, pe, order
}

struct _pcpm_opt {
    real scalar   pert, crash, tradeoff, step, maxp, prob, sims, level, hasres
    real scalar   hascost, per, sdate, work, show, single, deadflag, maxmat
    string scalar simdist, fmt
}

/* ------------------------------------------------------------------ */
/* network construction: predecessors "A, B(2), C(-1)"                */
/* ------------------------------------------------------------------ */
struct _pcpm_net scalar _pcpm_build(string colvector ids, string colvector preds,
                                    string scalar glab)
{
    struct _pcpm_net scalar N
    transmorphic A
    real scalar n, i, k, j, p, na, lag, cnt
    string scalar s, t, idp
    string rowvector tk
    real matrix arcs, keep

    n = rows(ids)
    A = asarray_create()
    asarray_notfound(A, 0)
    for (i = 1; i <= n; i++) {
        if (ids[i] == "") {
            errprintf("%sactivity identifier is empty in observation %g of the sample\n", glab, i)
            exit(198)
        }
        if (strpos(ids[i], " ") | strpos(ids[i], ",") | strpos(ids[i], ";") | strpos(ids[i], "(")) {
            errprintf("%sactivity identifier '%s' contains a space, comma, semicolon or parenthesis\n", glab, ids[i])
            exit(198)
        }
        if (asarray(A, ids[i])) {
            errprintf("%sduplicate activity identifier '%s'\n", glab, ids[i])
            exit(198)
        }
        asarray(A, ids[i], i)
    }
    /* count tokens first so the arc matrix is allocated once */
    na = 0
    for (i = 1; i <= n; i++) {
        if (preds[i] != "") na = na + cols(tokens(subinstr(subinstr(preds[i], ",", " "), ";", " ")))
    }
    arcs = J(na, 3, .)
    cnt = 0
    for (i = 1; i <= n; i++) {
        if (preds[i] == "") continue
        s  = subinstr(subinstr(preds[i], ",", " "), ";", " ")
        tk = tokens(s)
        for (k = 1; k <= cols(tk); k++) {
            t = tk[k]
            if (t == "-" | t == ".") continue
            lag = 0
            p = strpos(t, "(")
            idp = t
            if (p) {
                if (substr(t, strlen(t), 1) != ")") {
                    errprintf("%spredecessor '%s' of activity '%s': write a lag as ID(lag), e.g. A(2)\n", glab, t, ids[i])
                    exit(198)
                }
                idp = substr(t, 1, p - 1)
                lag = strtoreal(substr(t, p + 1, strlen(t) - p - 1))
                if (lag >= .) {
                    errprintf("%spredecessor '%s' of activity '%s': the lag is not a number\n", glab, t, ids[i])
                    exit(198)
                }
            }
            j = asarray(A, idp)
            if (j == 0) {
                errprintf("%spredecessor '%s' of activity '%s' is not an activity in the sample\n", glab, idp, ids[i])
                exit(111)
            }
            if (j == i) {
                errprintf("%sactivity '%s' lists itself as a predecessor\n", glab, ids[i])
                exit(198)
            }
            cnt++
            arcs[cnt, .] = (j, i, lag)
        }
    }
    if (cnt < na) {
        if (cnt) arcs = arcs[|1, 1 \ cnt, 3|]
        else     arcs = J(0, 3, .)
    }
    /* duplicate links: keep the largest lag */
    if (rows(arcs) > 1) {
        arcs = sort(arcs, (1, 2, -3))
        keep = J(rows(arcs), 1, 1)
        for (k = 2; k <= rows(arcs); k++) {
            if (arcs[k, 1] == arcs[k - 1, 1] & arcs[k, 2] == arcs[k - 1, 2]) keep[k] = 0
        }
        arcs = select(arcs, keep)
    }
    N.n   = n
    N.ids = ids
    N.arcsF = arcs
    N.arcsP = arcs
    if (rows(arcs)) {
        N.arcsF = sort(arcs, (1, 2))
        N.arcsP = sort(arcs, (2, 1))
    }
    N.fs = J(n, 1, 1); N.fe = J(n, 1, 0)
    N.ps = J(n, 1, 1); N.pe = J(n, 1, 0)
    for (k = rows(arcs); k >= 1; k--) {
        i = N.arcsF[k, 1]
        N.fs[i] = k
        if (N.fe[i] == 0) N.fe[i] = k
        i = N.arcsP[k, 2]
        N.ps[i] = k
        if (N.pe[i] == 0) N.pe[i] = k
    }
    N.order = _pcpm_topo(N, glab)
    return(N)
}

real colvector _pcpm_topo(struct _pcpm_net scalar N, string scalar glab)
{
    real colvector indeg, queue, order
    real scalar i, j, k, head, qn, cnt
    string scalar lst

    indeg = J(N.n, 1, 0)
    for (k = 1; k <= rows(N.arcsF); k++) indeg[N.arcsF[k, 2]] = indeg[N.arcsF[k, 2]] + 1
    queue = J(N.n, 1, .)
    order = J(N.n, 1, .)
    qn = 0
    for (i = 1; i <= N.n; i++) {
        if (indeg[i] == 0) {
            qn++
            queue[qn] = i
        }
    }
    head = 1
    cnt  = 0
    while (head <= qn) {
        i = queue[head]
        head++
        cnt++
        order[cnt] = i
        for (k = N.fs[i]; k <= N.fe[i]; k++) {
            j = N.arcsF[k, 2]
            indeg[j] = indeg[j] - 1
            if (indeg[j] == 0) {
                qn++
                queue[qn] = j
            }
        }
    }
    if (cnt < N.n) {
        lst = ""
        k = 0
        for (i = 1; i <= N.n & k < 20; i++) {
            if (indeg[i] > 0) {
                lst = lst + " " + N.ids[i]
                k++
            }
        }
        errprintf("%sthe precedence relations contain a cycle; a project network must be acyclic\n", glab)
        errprintf("activities on or after the cycle include:%s\n", lst)
        exit(498)
    }
    return(order)
}

void _pcpm_cpm(struct _pcpm_net scalar N, real colvector d,
               real colvector ES, real colvector EF, real colvector LS,
               real colvector LF, real colvector TF, real colvector FF,
               real scalar T)
{
    real scalar o, i, j, k, p, m, v

    ES = J(N.n, 1, 0)
    EF = J(N.n, 1, .)
    for (o = 1; o <= N.n; o++) {
        i = N.order[o]
        EF[i] = ES[i] + d[i]
        for (k = N.fs[i]; k <= N.fe[i]; k++) {
            j = N.arcsF[k, 2]
            v = EF[i] + N.arcsF[k, 3]
            if (v > ES[j]) ES[j] = v
        }
    }
    T  = max(EF)
    LF = J(N.n, 1, T)
    LS = J(N.n, 1, .)
    for (o = N.n; o >= 1; o--) {
        i = N.order[o]
        LS[i] = LF[i] - d[i]
        for (k = N.ps[i]; k <= N.pe[i]; k++) {
            p = N.arcsP[k, 1]
            v = LS[i] - N.arcsP[k, 3]
            if (v < LF[p]) LF[p] = v
        }
    }
    TF = LS - ES
    FF = J(N.n, 1, .)
    for (i = 1; i <= N.n; i++) {
        m = T
        for (k = N.fs[i]; k <= N.fe[i]; k++) {
            v = ES[N.arcsF[k, 2]] - N.arcsF[k, 3]
            if (v < m) m = v
        }
        FF[i] = m - EF[i]
    }
}

real colvector _pcpm_lev(struct _pcpm_net scalar N)
{
    real colvector lev
    real scalar o, i, k, j

    lev = J(N.n, 1, 0)
    for (o = 1; o <= N.n; o++) {
        i = N.order[o]
        for (k = N.fs[i]; k <= N.fe[i]; k++) {
            j = N.arcsF[k, 2]
            if (lev[i] + 1 > lev[j]) lev[j] = lev[i] + 1
        }
    }
    return(lev)
}

void _pcpm_dfs(struct _pcpm_net scalar N, real scalar i, string scalar path,
               real colvector crit, real colvector ES, real colvector EF,
               real scalar T, real scalar tol, string colvector paths,
               real scalar maxp)
{
    string scalar p
    real scalar k, j, found

    if (rows(paths) >= maxp) return
    p = (path == "" ? strofreal(i) : path + " " + strofreal(i))
    found = 0
    for (k = N.fs[i]; k <= N.fe[i]; k++) {
        j = N.arcsF[k, 2]
        if (crit[j] & abs(ES[j] - EF[i] - N.arcsF[k, 3]) <= tol) {
            found = 1
            _pcpm_dfs(N, j, p, crit, ES, EF, T, tol, paths, maxp)
        }
    }
    if (!found & abs(EF[i] - T) <= tol & rows(paths) < maxp) paths = paths \ p
}

string colvector _pcpm_paths(struct _pcpm_net scalar N, real colvector crit,
                             real colvector ES, real colvector EF,
                             real scalar T, real scalar tol, real scalar maxp)
{
    string colvector paths
    real scalar i, k, p, start

    paths = J(0, 1, "")
    for (i = 1; i <= N.n; i++) {
        if (!crit[i]) continue
        start = 1
        for (k = N.ps[i]; k <= N.pe[i]; k++) {
            p = N.arcsP[k, 1]
            if (crit[p] & abs(EF[p] + N.arcsP[k, 3] - ES[i]) <= tol) start = 0
        }
        if (start) _pcpm_dfs(N, i, "", crit, ES, EF, T, tol, paths, maxp)
    }
    return(paths)
}

/* ------------------------------------------------------------------ */
/* crashing: exact minimum-cost LP                                     */
/* ------------------------------------------------------------------ */
real scalar _pcpm_crashlp(struct _pcpm_net scalar N, real colvector dn,
                          real colvector dc, real colvector slope,
                          real scalar Tt, real colvector y)
{
    class LinearProgram scalar q
    real scalar n, na, k, i, j, v
    real matrix L
    real colvector r
    real rowvector x

    n  = N.n
    na = rows(N.arcsF)
    L  = J(na + n, 2 * n, 0)
    r  = J(na + n, 1, .)
    for (k = 1; k <= na; k++) {
        i = N.arcsF[k, 1]
        j = N.arcsF[k, 2]
        L[k, n + i] = 1
        L[k, n + j] = -1
        L[k, i]     = -1
        r[k]        = -dn[i] - N.arcsF[k, 3]
    }
    for (i = 1; i <= n; i++) {
        L[na + i, n + i] = 1
        L[na + i, i]     = -1
        r[na + i]        = Tt - dn[i]
    }
    q = LinearProgram()
    q.setCoefficients((slope', J(1, n, 0)))
    q.setMaxOrMin("min")
    q.setInequality(L, r)
    q.setBounds(J(1, 2 * n, 0), ((dn - dc)', J(1, n, .)))
    v = q.optimize()
    if (q.errorcode() | v >= .) {
        y = J(n, 1, .)
        return(.)
    }
    x = q.parameters()
    y = x[|1 \ n|]'
    y = y :* (abs(y) :> 1e-7)
    y = rowmin((y, dn - dc))
    y = rowmax((y, J(n, 1, 0)))
    return(slope' * y)
}

/* ------------------------------------------------------------------ */
/* Monte Carlo simulation of PERT networks                             */
/* ------------------------------------------------------------------ */
void _pcpm_sim(struct _pcpm_net scalar N, real colvector a, real colvector m,
               real colvector b, real scalar reps, string scalar dist,
               real colvector Tm, real rowvector ci)
{
    real matrix Dm, ES, EF, LF, LS
    real colvector T, u, ls
    real scalar n, chunk, done, r, i, o, k, j, p, al, be, c, tol

    n = N.n
    ci = J(1, n, 0)
    Tm = J(reps, 1, .)
    chunk = max((1, floor(2e6 / n)))
    done = 0
    while (done < reps) {
        r  = min((chunk, reps - done))
        Dm = J(r, n, .)
        for (i = 1; i <= n; i++) {
            if (b[i] > a[i]) {
                if (dist == "beta") {
                    al = 1 + 4 * (m[i] - a[i]) / (b[i] - a[i])
                    be = 1 + 4 * (b[i] - m[i]) / (b[i] - a[i])
                    Dm[., i] = a[i] :+ (b[i] - a[i]) * rbeta(r, 1, al, be)
                }
                else if (dist == "triangular") {
                    c = (m[i] - a[i]) / (b[i] - a[i])
                    u = runiform(r, 1)
                    Dm[., i] = (u :< c) :* (a[i] :+ sqrt(u * (b[i] - a[i]) * (m[i] - a[i]))) +
                               (u :>= c) :* (b[i] :- sqrt((1 :- u) * (b[i] - a[i]) * (b[i] - m[i])))
                }
                else Dm[., i] = a[i] :+ (b[i] - a[i]) * runiform(r, 1)
            }
            else Dm[., i] = J(r, 1, a[i])
        }
        ES = J(r, n, 0)
        EF = J(r, n, 0)
        for (o = 1; o <= n; o++) {
            i = N.order[o]
            EF[., i] = ES[., i] + Dm[., i]
            for (k = N.fs[i]; k <= N.fe[i]; k++) {
                j = N.arcsF[k, 2]
                ES[., j] = rowmax((ES[., j], EF[., i] :+ N.arcsF[k, 3]))
            }
        }
        T  = rowmax(EF)
        LF = T * J(1, n, 1)
        for (o = n; o >= 1; o--) {
            i  = N.order[o]
            ls = LF[., i] - Dm[., i]
            for (k = N.ps[i]; k <= N.pe[i]; k++) {
                p = N.arcsP[k, 1]
                LF[., p] = rowmin((LF[., p], ls :- N.arcsP[k, 3]))
            }
        }
        LS  = LF - Dm
        tol = 1e-9 * max((1, max(T)))
        ci  = ci + colsum(abs(LS - ES) :<= tol)
        Tm[|done + 1 \ done + r|] = T
        done = done + r
    }
    ci = ci / reps
}

void _pcpm_simdata()
{
    external real colvector _pcpm_simT
    st_addobs(rows(_pcpm_simT))
    (void) st_addvar("double", "simT")
    st_store(., "simT", _pcpm_simT)
}

/* ------------------------------------------------------------------ */
/* resources, levelling, cost S-curves, calendar dates                 */
/* ------------------------------------------------------------------ */
real colvector _pcpm_contrib(real scalar s, real scalar d, real scalar r,
                             real scalar G, real scalar per)
{
    real colvector c
    real scalar f, t0, t1, t, ov
    c = J(G, 1, 0)
    if (r <= 0 | d <= 0) return(c)
    f  = s + d
    t0 = floor(s / per + 1e-9) + 1
    t1 = min((ceil(f / per - 1e-9), G))
    for (t = t0; t <= t1; t++) {
        ov = min((f, t * per)) - max((s, (t - 1) * per))
        if (ov > 0) c[t] = c[t] + r * ov / per
    }
    return(c)
}

real colvector _pcpm_load(real colvector st, real colvector d, real colvector r,
                          real scalar T, real scalar per)
{
    real colvector L
    real scalar G, i
    G = max((1, ceil(T / per - 1e-9)))
    L = J(G, 1, 0)
    for (i = 1; i <= rows(st); i++) {
        if (r[i] > 0 & d[i] > 0) L = L + _pcpm_contrib(st[i], d[i], r[i], G, per)
    }
    return(L)
}

real colvector _pcpm_levelres(struct _pcpm_net scalar N, real colvector d,
                              real colvector r, real colvector ES, real scalar T,
                              real scalar per)
{
    real colvector st, L, Lm, c, ordv
    real scalar G, pass, improved, q, i, k, lo, hi, s, best, bestss, ss, cur

    st = ES
    G  = max((1, ceil(T / per - 1e-9)))
    L  = _pcpm_load(st, d, r, T, per)
    for (pass = 1; pass <= 50; pass++) {
        improved = 0
        ordv = order(-st, 1)
        for (q = 1; q <= N.n; q++) {
            i = ordv[q]
            if (r[i] <= 0 | d[i] <= 0) continue
            lo = 0
            for (k = N.ps[i]; k <= N.pe[i]; k++) {
                lo = max((lo, st[N.arcsP[k, 1]] + d[N.arcsP[k, 1]] + N.arcsP[k, 3]))
            }
            hi = T - d[i]
            for (k = N.fs[i]; k <= N.fe[i]; k++) {
                hi = min((hi, st[N.arcsF[k, 2]] - N.arcsF[k, 3] - d[i]))
            }
            if (hi < lo + per - 1e-9) continue
            Lm  = L - _pcpm_contrib(st[i], d[i], r[i], G, per)
            cur = sum(L:^2)
            best = st[i]
            bestss = cur
            for (s = lo; s <= hi + 1e-9; s = s + per) {
                c  = _pcpm_contrib(s, d[i], r[i], G, per)
                ss = sum((Lm + c):^2)
                if (ss < bestss - 1e-9) {
                    best = s
                    bestss = ss
                }
            }
            if (best != st[i]) {
                st[i] = best
                L = Lm + _pcpm_contrib(best, d[i], r[i], G, per)
                improved = 1
            }
        }
        if (!improved) break
    }
    return(st)
}

real colvector _pcpm_cum(real colvector st, real colvector d, real colvector cs,
                         real colvector tg)
{
    real colvector out, dd, fr
    real scalar k
    out = J(rows(tg), 1, .)
    dd  = d + (d :== 0)
    for (k = 1; k <= rows(tg); k++) {
        fr = (tg[k] :- st) :/ dd
        fr = fr :* (fr :> 0)
        fr = fr - (fr :- 1) :* (fr :> 1)
        fr = (d :> 0) :* fr + (d :== 0) :* (tg[k] :>= st)
        out[k] = cs' * fr
    }
    return(out)
}

real scalar _pcpm_wdate(real scalar s, real scalar k, real scalar work)
{
    real scalar d, w, r
    if (k < 0) k = 0
    if (!work) return(s + k)
    d = s
    while (dow(d) == 0 | dow(d) == 6) d++
    w = floor(k / 5)
    r = k - 5 * w
    d = d + 7 * w
    while (r > 0) {
        d++
        if (dow(d) != 0 & dow(d) != 6) r--
    }
    return(d)
}

/* ------------------------------------------------------------------ */
/* one project                                                         */
/* ------------------------------------------------------------------ */
real rowvector _pcpm_project(struct _pcpm_opt scalar O, string colvector ids,
       string colvector preds, real matrix X, real scalar target,
       real scalar deadline, real matrix OUT, string scalar glab)
{
    struct _pcpm_net scalar N
    string colvector paths, plab
    string rowvector tk
    string scalar fmt, crl, lbl
    real scalar n, T, tol, i, k, o, bestv, best, nc, prob, Tmin, cc, ncost, Tnew
    real scalar step, nt, t, lv, cnt, x1, y1, x2, y2, dx, dy, len, G, ng, stp, show
    real scalar smean, ssd, sprob, stimep, sp95
    real colvector d, a, m, b, v, ES, EF, LS, LF, TF, FF, crit, lev, dc, NC, CC, slope
    real colvector y, dnew, ES2, EF2, LS2, LF2, TF2, FF2, pvar, ypos, idx, rs, cs
    real colvector Tm, Ts, lst, Les, Lls, Llv, tg, qv, cumes, cumls
    real rowvector ci, summ
    real matrix sched, nodes, arcs, trd, prof
    real colvector yt
    external real colvector _pcpm_simT

    show = O.show
    fmt  = O.fmt
    N = _pcpm_build(ids, preds, glab)
    n = N.n
    if (O.pert) {
        a = X[., 1]; m = X[., 2]; b = X[., 3]
        d = (a + 4 * m + b) / 6
        v = ((b - a) / 6):^2
    }
    else {
        d = X[., 4]
        v = J(n, 1, 0)
    }
    summ = J(1, 22, .)
    OUT  = J(n, 17, .)

    _pcpm_cpm(N, d, ES, EF, LS, LF, TF, FF, T)
    tol  = 1e-9 * max((1, abs(T)))
    crit = (abs(TF) :<= tol)
    TF   = TF :* (!crit)
    FF   = FF :* (abs(FF) :> tol)
    lev  = _pcpm_lev(N)
    paths = _pcpm_paths(N, crit, ES, EF, T, tol, O.maxp)
    plab  = J(rows(paths), 1, "")
    pvar  = J(rows(paths), 1, 0)
    for (k = 1; k <= rows(paths); k++) {
        tk = tokens(paths[k])
        for (o = 1; o <= cols(tk); o++) {
            i = strtoreal(tk[o])
            plab[k] = plab[k] + (o > 1 ? "-" : "") + ids[i]
            pvar[k] = pvar[k] + v[i]
        }
    }
    best  = 1
    bestv = 0
    for (k = 1; k <= rows(paths); k++) {
        if (pvar[k] > bestv) {
            bestv = pvar[k]
            best  = k
        }
    }
    nc = sum(crit)
    summ[(1..4)] = (n, T, nc, rows(paths))

    /* ----- schedule table ----- */
    if (show) {
        printf("\n{txt}%s project schedule\n", (O.pert ? "PERT" : "CPM"))
        if (O.pert) {
            printf("{hline 86}\n")
            printf("{txt}%-10s %-14s %7s %7s %7s %8s %8s %8s %8s %4s\n",
                "Activity", "Predecessors", "a", "m", "b", "Expected", "Variance", "ES", "LS", "Crit")
            printf("{hline 86}\n")
            for (o = 1; o <= n; o++) {
                i = N.order[o]
                printf("{txt}%-10s %-14s {res}%7s %7s %7s %8s %8s %8s %8s %4s\n",
                    abbrev(ids[i], 10), abbrev(preds[i] == "" ? "-" : preds[i], 14),
                    strofreal(a[i], "%7.2f"), strofreal(m[i], "%7.2f"), strofreal(b[i], "%7.2f"),
                    strofreal(d[i], "%8.3f"), strofreal(v[i], "%8.3f"),
                    strofreal(ES[i], "%8.2f"), strofreal(LS[i], "%8.2f"), (crit[i] ? "*" : ""))
            }
            printf("{hline 86}\n")
        }
        printf("{hline 92}\n")
        printf("{txt}%-10s %-14s %8s %8s %8s %8s %8s %8s %8s %8s\n",
            "Activity", "Predecessors", "Duration", "ES", "EF", "LS", "LF", "TotFloat", "FreeFlt", "Critical")
        printf("{hline 92}\n")
        for (o = 1; o <= n; o++) {
            i = N.order[o]
            printf("{txt}%-10s %-14s {res}%8s %8s %8s %8s %8s %8s %8s %8s\n",
                abbrev(ids[i], 10), abbrev(preds[i] == "" ? "-" : preds[i], 14),
                strofreal(d[i], fmt), strofreal(ES[i], fmt), strofreal(EF[i], fmt),
                strofreal(LS[i], fmt), strofreal(LF[i], fmt), strofreal(TF[i], fmt),
                strofreal(FF[i], fmt), (crit[i] ? "Yes" : "No"))
        }
        printf("{hline 92}\n")
        printf("{txt}Activities listed in precedence (topological) order.%s\n",
            (any(N.arcsF[., 3] :!= 0) ? " Finish-to-start lags included." : ""))
        printf("{txt}Project duration: {res}%s\n", strofreal(T, fmt))
        if (rows(paths) == 1) printf("{txt}Critical path: {res}%s\n", plab[1])
        else {
            printf("{txt}Critical paths ({res}%g{txt}%s):\n", rows(paths),
                (rows(paths) >= O.maxp ? ", limit reached; see maxpaths()" : ""))
            for (k = 1; k <= rows(paths); k++) printf("{txt}  %g. {res}%s\n", k, plab[k])
        }
    }

    /* ----- PERT ----- */
    if (O.pert) {
        summ[(5..6)] = (bestv, sqrt(bestv))
        if (show) {
            printf("\n{txt}PERT: expected project duration = {res}%s{txt}, variance = {res}%s{txt}, std. dev. = {res}%s\n",
                strofreal(T, "%9.3f"), strofreal(bestv, "%9.3f"), strofreal(sqrt(bestv), "%9.3f"))
            if (rows(paths) > 1)
                printf("{txt}(variance taken from the critical path with the largest variance: %s)\n", plab[best])
        }
        if (target < .) {
            prob = (bestv > 0 ? normal((target - T) / sqrt(bestv)) : (target >= T))
            summ[7]  = prob
            summ[21] = target
            if (show) printf("{txt}P(project completed by %s) = {res}%6.4f\n", strofreal(target, "%9.4g"), prob)
        }
        if (O.prob < .) {
            summ[8] = T + invnormal(O.prob) * sqrt(bestv)
            if (show) printf("{txt}Duration with %4.1f%% probability of completion = {res}%s\n",
                100 * O.prob, strofreal(summ[8], "%9.3f"))
        }
        if (O.sims > 0) {
            _pcpm_sim(N, a, m, b, O.sims, O.simdist, Tm, ci)
            Ts = sort(Tm, 1)
            smean = mean(Tm)
            ssd   = sqrt(variance(Tm))
            sp95  = Ts[max((1, ceil(0.95 * O.sims)))]
            sprob = (target < . ? mean(Tm :<= target) : .)
            stimep = (O.prob < . ? Ts[max((1, ceil(O.prob * O.sims)))] : .)
            summ[(9..13)] = (smean, ssd, sprob, stimep, sp95)
            OUT[., 13] = ci'
            if (show) {
                printf("\n{txt}Monte Carlo simulation: {res}%g{txt} replications, %s activity times\n",
                    O.sims, (O.simdist == "beta" ? "PERT-beta" : O.simdist))
                printf("{txt}  Mean duration = {res}%s{txt}   std. dev. = {res}%s{txt}   (analytical PERT mean = %s)\n",
                    strofreal(smean, "%9.3f"), strofreal(ssd, "%9.3f"), strofreal(T, "%9.3f"))
                qv = (0.05 \ 0.25 \ 0.50 \ 0.75 \ 0.90 \ 0.95)
                printf("{txt}  Percentiles:")
                for (k = 1; k <= rows(qv); k++) printf("{txt}  P%g = {res}%s", 100 * qv[k],
                    strofreal(Ts[max((1, ceil(qv[k] * O.sims)))], "%9.3f"))
                printf("\n")
                if (target < .) printf("{txt}  Simulated P(completed by %s) = {res}%6.4f{txt}  (PERT normal approximation: %6.4f)\n",
                    strofreal(target, "%9.4g"), sprob, summ[7])
                if (O.prob < .) printf("{txt}  Simulated duration with %4.1f%% probability = {res}%s\n",
                    100 * O.prob, strofreal(stimep, "%9.3f"))
                printf("{txt}  Criticality index (share of replications in which each activity is critical):\n")
                for (o = 1; o <= n; o++) {
                    i = N.order[o]
                    if (ci[i] > 0) printf("{txt}    %-12s {res}%6.3f\n", abbrev(ids[i], 12), ci[i])
                }
                printf("{txt}  Activities not listed were never critical.\n")
            }
            if (O.single) {
                _pcpm_simT = Tm
                st_local("pcpm_smean", strofreal(smean, "%21.0g"))
                st_local("pcpm_ssd",   strofreal(ssd,   "%21.0g"))
                st_local("pcpm_sp95",  strofreal(sp95,  "%21.0g"))
                if (sprob < .)  st_local("pcpm_sprob",  strofreal(sprob,  "%21.0g"))
                if (stimep < .) st_local("pcpm_stimep", strofreal(stimep, "%21.0g"))
                qv = (0.01 \ 0.05 \ 0.10 \ 0.25 \ 0.50 \ 0.75 \ 0.90 \ 0.95 \ 0.99)
                Tnew = rows(qv)
                prof = J(Tnew, 2, .)
                for (k = 1; k <= Tnew; k++) prof[k, .] = (qv[k], Ts[max((1, ceil(qv[k] * O.sims)))])
                st_matrix(st_local("SIMQ"), prof)
                st_matrixcolstripe(st_local("SIMQ"), (J(2, 1, ""), ("prob" \ "duration")))
            }
        }
    }

    /* ----- crashing ----- */
    y    = J(n, 1, .)
    dnew = J(n, 1, .)
    if (O.crash) {
        dc = X[., 5]; NC = X[., 6]; CC = X[., 7]
        slope = editmissing((CC - NC) :/ (d - dc), 0)
        ncost = sum(NC)
        _pcpm_cpm(N, dc, ES2, EF2, LS2, LF2, TF2, FF2, Tmin)
        summ[(14..15)] = (Tmin, ncost)
        if (show) printf("\n{txt}Time-cost trade-off: normal duration = {res}%s{txt}, all-crash duration = {res}%s{txt}, normal cost = {res}%s\n",
            strofreal(T, fmt), strofreal(Tmin, fmt), strofreal(ncost, "%15.2fc"))
        if ((deadline < . | O.tradeoff) & n > 2500) {
            errprintf("%scrashing a network of %g activities is too large for the dense LP solver (limit 2500)\n", glab, n)
            exit(498)
        }
        if (deadline < .) {
            summ[22] = deadline
            if (deadline < Tmin - tol) {
                if (O.single) {
                    errprintf("deadline %s is infeasible: the shortest possible duration with all activities crashed is %s\n",
                        strofreal(deadline, "%9.4g"), strofreal(Tmin, "%9.4g"))
                    exit(498)
                }
                cc = .
            }
            else if (deadline >= T) {
                y  = J(n, 1, 0)
                cc = 0
            }
            else {
                cc = _pcpm_crashlp(N, d, dc, slope, deadline, y)
                if (cc >= . & O.single) {
                    errprintf("the crashing linear program failed to converge\n")
                    exit(430)
                }
            }
            if (cc < .) {
                dnew = d - y
                _pcpm_cpm(N, dnew, ES2, EF2, LS2, LF2, TF2, FF2, Tnew)
                summ[(16..18)] = (cc, cc + ncost, Tnew)
                OUT[., 11] = y
                OUT[., 12] = dnew
                if (show) {
                    printf("\n{txt}Minimum-cost crashing plan for deadline {res}%s\n", strofreal(deadline, fmt))
                    printf("{hline 72}\n")
                    printf("{txt}%-10s %10s %10s %12s %10s %14s\n",
                        "Activity", "Normal", "Crash", "Cost/unit", "Crashed", "Crash cost")
                    printf("{hline 72}\n")
                    for (o = 1; o <= n; o++) {
                        i = N.order[o]
                        printf("{txt}%-10s {res}%10s %10s %12s %10s %14s\n", abbrev(ids[i], 10),
                            strofreal(d[i], fmt), strofreal(dc[i], fmt),
                            strofreal(slope[i], "%12.2fc"), strofreal(y[i], fmt),
                            strofreal(slope[i] * y[i], "%14.2fc"))
                    }
                    printf("{hline 72}\n")
                    printf("{txt}Crashing cost = {res}%s{txt};  total project cost = {res}%s{txt};  new duration = {res}%s\n",
                        strofreal(cc, "%15.2fc"), strofreal(cc + ncost, "%15.2fc"), strofreal(Tnew, fmt))
                }
            }
            else if (show) printf("{txt}deadline infeasible for this project\n")
        }
        if (O.tradeoff & O.single) {
            if (O.step < .) step = O.step
            else {
                step = 1
                if (T - Tmin > 100) step = (T - Tmin) / 50
            }
            nt  = floor((T - Tmin) / step + 1e-9) + 1
            trd = J(0, 3, .)
            for (k = 0; k < nt; k++) {
                t  = T - k * step
                cc = (k == 0 ? 0 : _pcpm_crashlp(N, d, dc, slope, t, yt))
                trd = trd \ (t, cc, cc + ncost)
            }
            if (abs(trd[rows(trd), 1] - Tmin) > tol) {
                cc  = _pcpm_crashlp(N, d, dc, slope, Tmin, yt)
                trd = trd \ (Tmin, cc, cc + ncost)
            }
            st_matrix(st_local("TRD"), trd)
            st_matrixcolstripe(st_local("TRD"), (J(3, 1, ""), ("duration" \ "crashcost" \ "totalcost")))
            if (show) {
                printf("\n{txt}Time-cost trade-off curve\n{hline 46}\n")
                printf("{txt}%12s %16s %16s\n", "Duration", "Crash cost", "Total cost")
                printf("{hline 46}\n")
                for (k = 1; k <= rows(trd); k++)
                    printf("{res}%12s %16s %16s\n", strofreal(trd[k, 1], fmt),
                        strofreal(trd[k, 2], "%16.2fc"), strofreal(trd[k, 3], "%16.2fc"))
                printf("{hline 46}\n")
            }
        }
    }

    /* ----- resources and levelling ----- */
    if (O.hasres) {
        rs  = editmissing(X[., 8], 0)
        Les = _pcpm_load(ES, d, rs, T, O.per)
        Lls = _pcpm_load(LS, d, rs, T, O.per)
        summ[19] = max(Les)
        Llv = J(rows(Les), 1, .)
        if (O.level) {
            lst = _pcpm_levelres(N, d, rs, ES, T, O.per)
            Llv = _pcpm_load(lst, d, rs, T, O.per)
            summ[20] = max(Llv)
            OUT[., 14] = lst
        }
        if (show) {
            printf("\n{txt}Resource loading (period length %s)\n", strofreal(O.per, "%9.4g"))
            printf("{txt}  Earliest-start schedule: peak = {res}%s{txt}, sum of squares = {res}%s\n",
                strofreal(max(Les), "%12.4g"), strofreal(sum(Les:^2), "%14.6g"))
            printf("{txt}  Latest-start schedule:   peak = {res}%s{txt}, sum of squares = {res}%s\n",
                strofreal(max(Lls), "%12.4g"), strofreal(sum(Lls:^2), "%14.6g"))
            if (O.level) {
                printf("{txt}  Levelled schedule:       peak = {res}%s{txt}, sum of squares = {res}%s{txt} (duration unchanged)\n",
                    strofreal(max(Llv), "%12.4g"), strofreal(sum(Llv:^2), "%14.6g"))
                cnt = 0
                for (o = 1; o <= n; o++) {
                    i = N.order[o]
                    if (abs(lst[i] - ES[i]) > 1e-9) {
                        if (!cnt) printf("{txt}  Activities delayed within their float:\n")
                        printf("{txt}    %-12s start %s -> {res}%s\n", abbrev(ids[i], 12),
                            strofreal(ES[i], fmt), strofreal(lst[i], fmt))
                        cnt++
                    }
                }
                if (!cnt) printf("{txt}  No move within float reduces resource fluctuation.\n")
            }
        }
        if (O.single) {
            st_local("pcpm_peakes", strofreal(max(Les), "%21.0g"))
            st_local("pcpm_peakls", strofreal(max(Lls), "%21.0g"))
            if (O.level) st_local("pcpm_peaklv", strofreal(max(Llv), "%21.0g"))
            G = rows(Les)
            prof = (((1::G) :- 1) * O.per, ((1::G) :- 0.5) * O.per, Les, Lls, Llv)
            if (G <= O.maxmat) {
                st_matrix(st_local("PROF"), prof)
                st_matrixcolstripe(st_local("PROF"), (J(5, 1, ""), ("tstart" \ "tmid" \ "load_es" \ "load_ls" \ "load_lv")))
            }
        }
    }

    /* ----- cost S-curves ----- */
    if (O.hascost) {
        cs = editmissing(X[., 9], 0)
        if (show) printf("\n{txt}Total budgeted cost = {res}%s\n", strofreal(sum(cs), "%15.2fc"))
        if (O.single) {
            st_local("pcpm_budget", strofreal(sum(cs), "%21.0g"))
            stp = O.per
            if (T / stp > 500) stp = T / 500
            ng = floor(T / stp + 1e-9)
            tg = (0::ng) * stp
            if (tg[rows(tg)] < T - 1e-9) tg = tg \ T
            cumes = _pcpm_cum(ES, d, cs, tg)
            cumls = _pcpm_cum(LS, d, cs, tg)
            st_matrix(st_local("SCUR"), (tg, cumes, cumls))
            st_matrixcolstripe(st_local("SCUR"), (J(3, 1, ""), ("t" \ "cum_es" \ "cum_ls")))
            if (show) {
                printf("{txt}Planned cumulative cost (earliest start / latest start):\n")
                for (k = 1; k <= 5; k++) {
                    t = T * k / 5
                    printf("{txt}  t = %9s:  {res}%15s %15s\n", strofreal(t, "%9.4g"),
                        strofreal(_pcpm_cum(ES, d, cs, t), "%15.2fc"),
                        strofreal(_pcpm_cum(LS, d, cs, t), "%15.2fc"))
                }
            }
        }
    }

    /* ----- calendar dates ----- */
    if (O.sdate < .) {
        for (i = 1; i <= n; i++) {
            OUT[i, 15] = _pcpm_wdate(O.sdate, floor(ES[i] + 1e-9), O.work)
            OUT[i, 16] = (d[i] > 0 ? _pcpm_wdate(O.sdate, ceil(EF[i] - 1e-9) - 1, O.work) : OUT[i, 15])
            OUT[i, 17] = (d[i] > 0 ? _pcpm_wdate(O.sdate, ceil(LF[i] - 1e-9) - 1, O.work) :
                                     _pcpm_wdate(O.sdate, floor(LF[i] + 1e-9), O.work))
        }
        if (show) {
            printf("\n{txt}Calendar (%s days): start {res}%s{txt}, finish {res}%s\n", (O.work ? "working" : "calendar"),
                strofreal(O.sdate, "%td"), strofreal(max(OUT[., 16]), "%td"))
        }
    }

    OUT[., (1..10)] = (ES, EF, LS, LF, TF, FF, crit, d, v, lev)

    /* ----- single-project returns ----- */
    if (O.single) {
        st_local("pcpm_hasmat", (n <= O.maxmat ? "1" : "0"))
        if (n > O.maxmat & show) printf("{txt}(note: %g activities exceed the matrix limit; use generate() to keep results)\n", n)
        if (O.pert) {
            st_local("pcpm_var", strofreal(bestv, "%21.0g"))
            st_local("pcpm_sd",  strofreal(sqrt(bestv), "%21.0g"))
            if (target < .) {
                st_local("pcpm_prob",   strofreal(summ[7], "%21.0g"))
                st_local("pcpm_target", strofreal(target, "%21.0g"))
            }
            if (O.prob < .) st_local("pcpm_timep", strofreal(summ[8], "%21.0g"))
        }
        if (O.crash) {
            st_local("pcpm_Tmin",  strofreal(summ[14], "%21.0g"))
            st_local("pcpm_ncost", strofreal(summ[15], "%21.0g"))
            if (deadline < .) {
                st_local("pcpm_dead",  strofreal(deadline, "%21.0g"))
                st_local("pcpm_ccost", strofreal(summ[16], "%21.0g"))
                st_local("pcpm_tcost", strofreal(summ[17], "%21.0g"))
                st_local("pcpm_Tnew",  strofreal(summ[18], "%21.0g"))
            }
        }
        if (n <= O.maxmat) {
            sched = (d, ES, EF, LS, LF, TF, FF, crit, v)
            st_matrix(st_local("RS"), sched)
            st_matrixcolstripe(st_local("RS"), (J(9, 1, ""),
                ("duration" \ "ES" \ "EF" \ "LS" \ "LF" \ "TF" \ "FF" \ "critical" \ "variance")))
            st_matrixrowstripe(st_local("RS"), (J(n, 1, ""), strtoname(ids)))
            ypos = J(n, 1, .)
            for (lv = 0; lv <= max(lev); lv++) {
                idx = selectindex(lev :== lv)
                if (rows(idx) == 0) continue
                idx = idx[order((ES[idx], idx), (1, 2))]
                cnt = rows(idx)
                for (k = 1; k <= cnt; k++) ypos[idx[k]] = (cnt + 1) / 2 - k
            }
            nodes = (lev, ypos, crit, ES, EF, TF)
            st_matrix(st_local("NODES"), nodes)
            st_matrixcolstripe(st_local("NODES"), (J(6, 1, ""), ("nx" \ "ny" \ "ncrit" \ "nes" \ "nef" \ "ntf")))
            arcs = J(rows(N.arcsF), 5, .)
            for (k = 1; k <= rows(N.arcsF); k++) {
                i  = N.arcsF[k, 1]
                o  = N.arcsF[k, 2]
                x1 = lev[i]; y1 = ypos[i]; x2 = lev[o]; y2 = ypos[o]
                dx = x2 - x1; dy = y2 - y1
                len = sqrt(dx^2 + dy^2)
                if (len > 0) {
                    x1 = x1 + .16 * dx / len; y1 = y1 + .16 * dy / len
                    x2 = x2 - .20 * dx / len; y2 = y2 - .20 * dy / len
                }
                arcs[k, .] = (x1, y1, x2, y2,
                    (crit[i] & crit[o] & abs(EF[i] + N.arcsF[k, 3] - ES[o]) <= tol))
            }
            if (rows(arcs) == 0) arcs = J(1, 5, .)
            st_matrix(st_local("ARCS"), arcs)
            st_matrixcolstripe(st_local("ARCS"), (J(5, 1, ""), ("ax1" \ "ay1" \ "ax2" \ "ay2" \ "acrit")))
            lbl = invtokens(ids')
            st_local("pcpm_ids", lbl)
        }
        crl = ""
        for (o = 1; o <= n; o++) {
            i = N.order[o]
            if (crit[i]) crl = crl + (crl == "" ? "" : " ") + ids[i]
        }
        st_local("pcpm_T",        strofreal(T, "%21.0g"))
        st_local("pcpm_ncrit",    strofreal(nc))
        st_local("pcpm_critical", crl)
        st_local("pcpm_npaths",   strofreal(rows(paths)))
        for (k = 1; k <= rows(paths); k++) st_local("pcpm_path" + strofreal(k), plab[k])
    }
    return(summ)
}

/* ------------------------------------------------------------------ */
/* entry point: one project or many projects (by())                    */
/* ------------------------------------------------------------------ */
real scalar _pcpm_groupval(real colvector col, real colvector idx, string scalar what,
                           string scalar glab)
{
    real colvector v
    v = col[idx]
    v = select(v, v :< .)
    if (rows(v) == 0) return(.)
    if (max(v) != min(v)) {
        errprintf("%s%s() variable must be constant within each project\n", glab, what)
        exit(498)
    }
    return(v[1])
}

void _pcpm_main()
{
    struct _pcpm_opt scalar O
    string scalar touse, byv, glab, fr, cur, gval
    string colvector ids, preds, gs, gl
    real colvector perm, idx, gv, tv, dv
    real matrix X, OUT, OUTg, SUM
    real scalar NT, G, g, s, e, isstr, target, deadline, tnum, dnum, k
    string rowvector sn

    touse = st_local("touse")
    byv   = st_local("by")
    O.pert     = strtoreal(st_local("pert"))
    O.crash    = strtoreal(st_local("crash"))
    O.tradeoff = (st_local("tradeoff") != "")
    O.step     = strtoreal(st_local("tradestep"))
    O.maxp     = strtoreal(st_local("maxpaths"))
    O.prob     = strtoreal(st_local("probability"))
    O.sims     = strtoreal(st_local("simulate"))
    O.simdist  = st_local("simdist")
    O.level    = (st_local("levelling") != "")
    O.hasres   = (st_local("resource") != "")
    O.hascost  = (st_local("cost") != "")
    O.per      = strtoreal(st_local("period"))
    O.sdate    = strtoreal(st_local("sdate"))
    O.work     = (st_local("workdays") != "")
    O.fmt      = st_local("format")
    O.single   = (byv == "")
    O.show     = (st_local("notable") == "" & O.single)
    O.maxmat   = strtoreal(st_local("maxmat"))
    if (O.maxmat >= . | O.maxmat < 800) O.maxmat = 800

    ids   = st_sdata(., st_local("sid"), touse)
    preds = st_sdata(., st_local("spred"), touse)
    NT    = rows(ids)
    X = J(NT, 9, .)
    if (O.pert) X[., (1..3)] = st_data(., (st_local("optimistic"), st_local("mostlikely"), st_local("pessimistic")), touse)
    else        X[., 4]    = st_data(., st_local("duration"), touse)
    if (O.crash)   X[., (5..7)] = st_data(., (st_local("crashtime"), st_local("normalcost"), st_local("crashcost")), touse)
    if (O.hasres)  X[., 8] = st_data(., st_local("resource"), touse)
    if (O.hascost) X[., 9] = st_data(., st_local("cost"), touse)
    tnum = strtoreal(st_local("targetnum"))
    dnum = strtoreal(st_local("deadlinenum"))
    tv = J(NT, 1, .)
    dv = J(NT, 1, .)
    if (st_local("targetvar")   != "") tv = st_data(., st_local("targetvar"),   touse)
    if (st_local("deadlinevar") != "") dv = st_data(., st_local("deadlinevar"), touse)

    OUT = J(NT, 17, .)
    if (O.single) {
        idx = (1::NT)
        target   = (tnum < . ? tnum : _pcpm_groupval(tv, idx, "target", ""))
        deadline = (dnum < . ? dnum : _pcpm_groupval(dv, idx, "deadline", ""))
        (void) _pcpm_project(O, ids, preds, X, target, deadline, OUTg, "")
        OUT = OUTg
        if (st_local("targetvar") != "" & target < .) st_local("targetnum", strofreal(target, "%21.0g"))
    }
    else {
        isstr = st_isstrvar(byv)
        if (isstr) {
            gs   = st_sdata(., byv, touse)
            perm = order(gs, 1)
        }
        else {
            gv   = st_data(., byv, touse)
            perm = order(gv, 1)
        }
        /* group boundaries */
        SUM = J(0, 22, .)
        gl  = J(0, 1, "")
        s = 1
        G = 0
        if (st_local("notable") == "") {
            printf("\n{txt}%s for each value of %s\n", (O.pert ? "PERT" : "CPM"), byv)
            printf("{txt}{hline 21}{c TT}{hline 60}\n")
            printf("{txt}%20s {c |} %6s %10s %8s %10s %10s %10s\n", abbrev(byv, 20), "Acts", "Duration",
                "Critical", (O.pert ? "Std. dev." : ""), (O.pert ? "P(target)" : ""),
                (O.crash ? "Crash cost" : (O.sims ? "Sim. mean" : "")))
            printf("{txt}{hline 21}{c +}{hline 60}\n")
        }
        while (s <= NT) {
            e = s
            while (e < NT) {
                if (isstr) {
                    if (gs[perm[e + 1]] != gs[perm[s]]) break
                }
                else {
                    if (gv[perm[e + 1]] != gv[perm[s]]) break
                }
                e++
            }
            idx = perm[|s \ e|]
            G++
            if (isstr) gval = gs[perm[s]]
            else       gval = strofreal(gv[perm[s]], "%21.0g")
            glab = byv + " = " + gval + ": "
            target   = (tnum < . ? tnum : _pcpm_groupval(tv, idx, "target", glab))
            deadline = (dnum < . ? dnum : _pcpm_groupval(dv, idx, "deadline", glab))
            SUM = SUM \ _pcpm_project(O, ids[idx], preds[idx], X[idx, .], target, deadline, OUTg, glab)
            OUT[idx, .] = OUTg
            gl = gl \ gval
            if (st_local("notable") == "") {
                printf("{txt}%20s {c |} {res}%6g %10s %8g %10s %10s %10s\n", abbrev(gl[G], 20),
                    SUM[G, 1], strofreal(SUM[G, 2], "%10.4g"), SUM[G, 3],
                    (O.pert ? strofreal(SUM[G, 6], "%10.4g") : ""),
                    (O.pert & SUM[G, 7] < . ? strofreal(SUM[G, 7], "%10.4f") : ""),
                    (O.crash ? strofreal(SUM[G, 16], "%10.4g") : (O.sims ? strofreal(SUM[G, 9], "%10.4g") : "")))
            }
            s = e + 1
        }
        if (st_local("notable") == "") printf("{txt}{hline 21}{c BT}{hline 60}\n")
        /* summary frame */
        fr  = st_local("frame")
        cur = st_framecurrent()
        if (fr == cur) {
            errprintf("frame() may not name the current frame\n")
            exit(198)
        }
        if (st_frameexists(fr)) st_framedrop(fr)
        st_framecreate(fr)
        st_framecurrent(fr)
        st_addobs(G)
        if (isstr) {
            (void) st_addvar("str" + strofreal(min((2045, max((1, max(strlen(gl))))))), byv)
            st_sstore(., byv, gl)
        }
        else {
            (void) st_addvar("double", byv)
            st_store(., byv, strtoreal(gl))
        }
        sn = ("n_activities", "duration", "n_critical", "n_paths", "variance", "sd",
              "prob_target", "time_p", "sim_mean", "sim_sd", "sim_prob", "sim_time_p",
              "sim_p95", "duration_min", "normal_cost", "crash_cost", "total_cost",
              "duration_crashed", "peak_es", "peak_levelled", "target", "deadline")
        for (k = 1; k <= 22; k++) {
            if (!any(SUM[., k] :< .)) continue
            (void) st_addvar("double", sn[k])
            st_store(., sn[k], SUM[., k])
        }
        st_framecurrent(cur)
        if (st_local("notable") == "")
            printf("{txt}Project-level results for %g projects are in frame {res}%s{txt}; activity-level results via generate().\n", G, fr)
        st_local("pcpm_groups", strofreal(G))
    }
    st_store(., tokens(st_local("outv")), touse, OUT)
}

end
