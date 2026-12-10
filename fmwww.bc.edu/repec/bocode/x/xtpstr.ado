*! xtpstr 1.1.0  02dec2026
*! Panel Smooth Transition Regression (PSTR) with fixed effects
*! Gonzalez, Terasvirta, van Dijk and Yang (2017 revision of 2005 WP)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Step -> equation map
*   model           y_it = mu_i + b0'x_it + sum_j b_j'z_it g_j(q_jit; gamma_j, c_j) + u_it
*                   eq. (1); r > 1 is the additive PSTR of eq. (3)
*   transition      logistic g = [1 + exp(-gamma prod_l (q - c_l))]^-1, m = 1, 2  eq. (2)
*                   exponential g = 1 - exp(-gamma (q - c)^2)   (Terasvirta 1994)
*   switching intercept   option regintercept (Fouquau, Hurlin and Rabaud 2008)
*   time effects    lambda_t entered as period dummies in x (option timefe)
*   estimation      within transformation, then NLS on Q_c(gamma, c)         eqs. (10)-(11)
*   start values    grid over (gamma, c), gamma = exp(eta) in the NLS          Sec. 3.2
*                   transitions added one at a time, then joint NLS            Sec. 3.3.3
*   locations       restricted to [min q, max q]                               Sec. 3.2
*   covariance      cluster-robust sandwich (by panel), as in R PSTR 2.0.0
*   tests           see xtpstrtest (homogeneity, eqs. 4-8) and estat (eqs. 15, 17, ...)

program define xtpstr, eclass
    version 14.0
    if replay() {
        if ("`e(cmd)'" != "xtpstr") error 301
        syntax [, Level(cilevel) noTABle ALLcoef]
        if ("`e(rselect)'" == "auto") _xtpstr_seqdisplay
        _xtpstr_display, level(`level') `table' `allcoef'
        exit
    }
    local auto = regexm(`"`0'"', "trans[a-z]*\( *auto *\)")
    local mauto = regexm(`"`0'"', "[ ,]s[a-z]*\( *auto *\)")
    if (`mauto' & !`auto') {
        di as err "switches(auto) requires transitions(auto)"
        exit 198
    }
    if (`auto') {
        _xtpstr_auto `0'
        exit
    }
    _xtpstr_fit `0'
end

* ---------------------------------------------------------------------------
* automatic choice of the number of transitions r (and of m):
* Gonzalez et al. (2017), Sec. 3.3.3; Colletaz and Hurlin (2006), Sec. 2.3 and
* Table 3; Fouquau, Hurlin and Rabaud (2008), Sec. 3.
* H0: r transitions is tested against r + 1 at level tau^r alpha (r = 0 is the
* homogeneity test at level alpha); the sequence stops at the first
* non-rejection or at rmax. With switches(auto) the sequence is run for m = 1
* and m = 2 and the pair (m, r(m)) with the smallest AIC or BIC is retained.
* ---------------------------------------------------------------------------
program define _xtpstr_auto, eclass
    version 14.0
    local cmdline `"xtpstr `0'"'
    syntax varlist(min=2 numeric ts) [if] [in], THReshold(varlist numeric ts) ///
        TRANSitions(string) [ Switches(string) RMAX(integer 4) TAU(real 0.5)  ///
        ALPha(real 0.05) SEQtest(string) IC(string) Level(cilevel) noTABle    ///
        ALLcoef GRaph FROM(string) FIXed * ]
    local opts `"`options'"'
    if ("`from'" != "" | "`fixed'" != "") {
        di as err "from() and fixed are not allowed with transitions(auto)"
        exit 198
    }
    local nthr : word count `threshold'
    if (`nthr' != 1) {
        di as err "transitions(auto) needs one transition variable in threshold()"
        exit 198
    }
    if (`rmax' < 1 | `rmax' > 4) {
        di as err "rmax() must be between 1 and 4"
        exit 198
    }
    if (`tau' <= 0 | `tau' > 1 | `alpha' <= 0 | `alpha' >= 1) {
        di as err "tau() must lie in (0, 1] and alpha() in (0, 1)"
        exit 198
    }
    local seqtest = lower("`seqtest'")
    if ("`seqtest'" == "") local seqtest "f"
    local col = 4
    local slab "LM_F"
    if ("`seqtest'" == "chi2") {
        local col = 2
        local slab "LM_chi2"
    }
    else if ("`seqtest'" == "hac") {
        local col = 6
        local slab "HAC LM_chi2"
    }
    else if ("`seqtest'" == "hacf") {
        local col = 8
        local slab "HAC LM_F"
    }
    else if ("`seqtest'" != "f") {
        di as err "seqtest() must be f, chi2, hac or hacf"
        exit 198
    }
    local ic = lower("`ic'")
    if ("`ic'" == "") local ic "bic"
    if !inlist("`ic'", "aic", "bic") {
        di as err "ic() must be aic or bic"
        exit 198
    }
    local switches = lower(trim("`switches'"))
    if ("`switches'" == "") local switches "1"
    if ("`switches'" == "auto") local mlist "1 2"
    else if inlist("`switches'", "1", "2") local mlist "`switches'"
    else {
        di as err "switches() must be 1, 2 or auto"
        exit 198
    }
    * options shared with xtpstrtest (a second syntax call resets varlist, if, in)
    local vlist "`varlist'"
    local ifc `"`if'"'
    local inc `"`in'"'
    local thr "`threshold'"
    local 0 `", `opts'"'
    syntax [, REGime(varlist numeric ts) TIMEfe REGINTercept FORM(string) *]
    local varlist "`vlist'"
    local if `"`ifc'"'
    local in `"`inc'"'
    local threshold "`thr'"
    local ft 1
    local form = lower("`form'")
    if ("`form'" != "" & "`form'" == substr("exponential", 1, max(3, length("`form'")))) local ft 2
    if (`ft' == 2 & "`mlist'" != "1") {
        di as err "form(exponential) has one location parameter; use switches(1)"
        exit 198
    }
    local rgo ""
    if ("`regime'" != "") local rgo "regime(`regime')"

    tempname SEQ MR L R
    local nseq 0
    local best ""
    local bestic = .
    local nm 0
    foreach m of local mlist {
        local ++nm
        local om = `m'
        if (`ft' == 2) local om 2
        * r = 0: homogeneity test of order om at level alpha
        quietly xtpstrtest `varlist' `if' `in', threshold(`threshold') `rgo' `timefe' ///
            `regintercept' maxm(`om') nosequence
        local qt = strtoname("`threshold'")
        matrix `L' = r(lin_`qt')
        local p = `L'[`om', `col']
        local rej = (`p' < `alpha')
        matrix `SEQ' = nullmat(`SEQ') \ (`m', 0, `L'[`om', `col' - 1], `L'[`om', 9], ///
            `L'[`om', 10], `p', `alpha', `rej')
        local rsel 0
        if (`rej') {
            forvalues r = 1/`rmax' {
                di as txt "  m = `m': estimating the PSTR with r = `r' transition(s) ..."
                quietly _xtpstr_fit `varlist' `if' `in', threshold(`threshold') ///
                    transitions(`r') switches(`m') `opts' notable
                estimates store __xtpstr_m`m'r`r'
                quietly xtpstr_estat remaining, order(`om')
                matrix `R' = r(results)
                local p = `R'[`om', `col']
                local lev = `alpha' * `tau'^`r'
                local rej = (`p' < `lev')
                matrix `SEQ' = `SEQ' \ (`m', `r', `R'[`om', `col' - 1], `R'[`om', 9], ///
                    `R'[`om', 10], `p', `lev', `rej')
                local rsel = `r'
                if (!`rej') continue, break
            }
            quietly estimates restore __xtpstr_m`m'r`rsel'
            local icv = e(`ic')
            matrix `MR' = nullmat(`MR') \ (`m', `rsel', e(k), e(rss), e(aic), e(bic), `rej')
            if (`icv' < `bestic') {
                local bestic = `icv'
                local best "__xtpstr_m`m'r`rsel'"
                local bestm = `m'
                local bestr = `rsel'
            }
        }
        else {
            matrix `MR' = nullmat(`MR') \ (`m', 0, ., ., ., ., 0)
        }
    }
    matrix colnames `SEQ' = m r_null stat df1 df2 p level reject
    matrix colnames `MR' = m r k rss aic bic rmax_reached
    if ("`best'" == "") {
        _xtpstr_seqdisplay, seq(`SEQ') mr(`MR') slab("`slab'") tau(`tau') alpha(`alpha') ic(`ic')
        di as txt "Homogeneity is not rejected at the `=100 * `alpha''% level: the linear fixed-effects"
        di as txt "model is retained and no PSTR is estimated (e() left unchanged)."
        exit
    }
    quietly estimates restore `best'
    foreach m of local mlist {
        forvalues r = 1/`rmax' {
            capture estimates drop __xtpstr_m`m'r`r'
        }
    }
    ereturn matrix rseq = `SEQ', copy
    ereturn matrix mrtable = `MR', copy
    ereturn scalar alpha = `alpha'
    ereturn scalar tau = `tau'
    ereturn scalar rmax = `rmax'
    ereturn local seqtest "`slab'"
    ereturn local ic "`ic'"
    local msel ""
    if ("`switches'" == "auto") local msel "auto"
    ereturn local mselect "`msel'"
    ereturn local rselect "auto"
    ereturn local cmdline `"`cmdline'"'
    _xtpstr_seqdisplay
    _xtpstr_display, level(`level') `table' `allcoef'
    if ("`graph'" != "") xtpstrplot transition
end

* table of the sequence (from e() or from the matrices passed)
program define _xtpstr_seqdisplay
    syntax [, SEQ(name) MR(name) SLAB(string) TAU(real -1) ALPha(real -1) IC(string)]
    tempname S M
    if ("`seq'" == "") {
        matrix `S' = e(rseq)
        matrix `M' = e(mrtable)
        local slab "`e(seqtest)'"
        local tau = e(tau)
        local alpha = e(alpha)
        local ic "`e(ic)'"
    }
    else {
        matrix `S' = `seq'
        matrix `M' = `mr'
    }
    local ta : di %4.2f `tau'
    local al : di %5.3f `alpha'
    di
    di as txt "Sequential choice of the number of transitions r"
    di as txt "(Gonzalez et al. 2017, Sec. 3.3.3; Colletaz and Hurlin 2006; Fouquau et al. 2008)"
    di as txt "H0: r transitions vs H1: r + 1, level tau{c 94}r alpha (tau = `ta', alpha = `al'); test `slab'"
    di as txt "{hline 5}{c TT}{hline 66}"
    di as txt "  m  {c |}  H0: r    statistic     df1      df2   p-value     level   decision"
    di as txt "{hline 5}{c +}{hline 66}"
    local n = rowsof(`S')
    forvalues i = 1/`n' {
        local dec "do not reject"
        if (`S'[`i', 8] == 1) local dec "reject"
        di as txt %3.0f `S'[`i', 1] "  {c |}" as res %6.0f `S'[`i', 2] %13.3f `S'[`i', 3] ///
            %8.0f `S'[`i', 4] %9.0f `S'[`i', 5] %10.4f `S'[`i', 6] %10.4f `S'[`i', 7] ///
            as txt "   `dec'"
    }
    di as txt "{hline 5}{c BT}{hline 66}"
    local nm = rowsof(`M')
    if (`nm' > 1) {
        di
        di as txt "Choice of (m, r) by information criteria (Colletaz and Hurlin 2006, Table 3)"
        di as txt "{hline 5}{c TT}{hline 50}"
        di as txt "  m  {c |}  r(m)      k          RSS        AIC        BIC"
        di as txt "{hline 5}{c +}{hline 50}"
        forvalues i = 1/`nm' {
            di as txt %3.0f `M'[`i', 1] "  {c |}" as res %5.0f `M'[`i', 2] %7.0f `M'[`i', 3] ///
                %13.3f `M'[`i', 4] %11.4f `M'[`i', 5] %11.4f `M'[`i', 6]
        }
        di as txt "{hline 5}{c BT}{hline 50}"
        if ("`seq'" == "") {
            local icu = upper("`ic'")
            di as txt "Selected by `icu': m = " as res e(m) as txt ", r = " as res e(r)
        }
    }
    forvalues i = 1/`nm' {
        if (`M'[`i', 7] == 1) di as txt "Note: rmax reached for m = " as res `M'[`i', 1] ///
            as txt " with remaining heterogeneity still rejected; consider a larger rmax()."
    }
end

program define _xtpstr_fit, eclass sortpreserve
    version 14.0
    xtpstr_engine

    syntax varlist(min=2 numeric ts) [if] [in], THReshold(varlist numeric ts) ///
        [ REGime(varlist numeric ts) Switches(integer 1) TRANSitions(integer 1) ///
          FORM(string) REGINTercept TIMEfe                                    ///
          GRid(numlist min=2 max=2 integer >=3) FROM(numlist min=2)           ///
          FIXed VCE(string) Level(cilevel) ITERate(integer 200)               ///
          STart(string) JGRid(numlist min=2 max=2 integer >=2)                ///
          TRace noTABle ALLcoef GRaph ]

    local r = `transitions'
    if !inlist(`switches', 1, 2) {
        di as err "switches() must be 1, 2 or auto"
        exit 198
    }
    if (`r' < 1 | `r' > 4) {
        di as err "transitions() must be 1, 2, 3, 4 or auto"
        exit 198
    }
    local start = lower("`start'")
    local smode 1
    if ("`start'" == "" | "`start'" == substr("joint", 1, max(1, length("`start'")))) local smode 1
    else if ("`start'" == substr("sequential", 1, max(3, length("`start'")))) local smode 2
    else {
        di as err "start() must be joint or sequential"
        exit 198
    }
    local form = lower("`form'")
    local ft 1
    if ("`form'" == "" | "`form'" == substr("logistic", 1, max(3, length("`form'")))) {
        local form "logistic"
    }
    else if ("`form'" == substr("exponential", 1, max(3, length("`form'")))) {
        local form "exponential"
        local ft 2
        if (`switches' != 1) {
            di as err "form(exponential) is defined with one location parameter; use switches(1)"
            exit 198
        }
    }
    else {
        di as err "form() must be logistic or exponential"
        exit 198
    }
    local nthr : word count `threshold'
    if (`nthr' != 1 & `nthr' != `r') {
        di as err "threshold() takes one variable (shared by all transitions) or `r' variables (one per transition)"
        exit 198
    }
    if ("`fixed'" != "" & "`from'" == "") {
        di as err "fixed requires from()"
        exit 198
    }
    if ("`from'" != "") {
        local nfrom : word count `from'
        if (`nfrom' != `r' * (1 + `switches')) {
            di as err "from() needs, for each of the `r' transition(s), gamma followed by `switches' location value(s)"
            exit 198
        }
        forvalues j = 1/`r' {
            local o = (`j' - 1) * (1 + `switches')
            local g0 : word `=`o' + 1' of `from'
            if (`g0' <= 0) {
                di as err "the starting value of gamma must be positive"
                exit 198
            }
            if (`switches' == 2) {
                local c1 : word `=`o' + 2' of `from'
                local c2 : word `=`o' + 3' of `from'
                if (`c2' <= `c1') {
                    di as err "from(): c2 must exceed c1"
                    exit 198
                }
            }
        }
    }

    * panel structure ----------------------------------------------------------
    capture qui xtset
    if (_rc) {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    local tdelta = r(tdelta)
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    if ("`tdelta'" == "" | "`tdelta'" == ".") local tdelta 1

    * vce ----------------------------------------------------------------------
    local vcetype 1
    local vcelab "Cluster-robust (by `ivar')"
    if ("`vce'" != "") {
        gettoken vce1 vce2 : vce
        if inlist("`vce1'", "cluster", "cl", "clu", "clus", "clust") {
            local vce2 = trim("`vce2'")
            if ("`vce2'" != "" & "`vce2'" != "`ivar'") {
                di as err "vce(cluster) is only available for the panel variable `ivar'"
                exit 198
            }
        }
        else if inlist("`vce1'", "robust", "r", "rob", "robu", "robus") {
            local vcetype 2
            local vcelab "Heteroskedasticity-robust"
        }
        else {
            di as err "vce() must be cluster `ivar' or robust"
            exit 198
        }
    }

    * sample -------------------------------------------------------------------
    marksample touse
    markout `touse' `threshold' `regime'
    gettoken depvar indep : varlist
    local indep = trim("`indep'")
    if ("`regime'" == "") local regime "`indep'"

    tsrevar `depvar'
    local yv "`r(varlist)'"
    tsrevar `indep'
    local xv "`r(varlist)'"
    tsrevar `regime'
    local zv "`r(varlist)'"
    tsrevar `threshold'
    local qv "`r(varlist)'"
    markout `touse' `yv' `xv' `zv' `qv'
    local znames "`regime'"
    if ("`regintercept'" != "") {
        tempvar one
        qui gen double `one' = 1
        local zv "`zv' `one'"
        local znames "`znames' _cons"
    }
    * one transition variable per transition (repeated when shared)
    local qlist ""
    forvalues j = 1/`r' {
        local qj : word `j' of `threshold'
        if (`nthr' == 1) local qj "`threshold'"
        local qlist "`qlist' `qj'"
    }
    local qlist = trim("`qlist'")

    tempvar Ti
    qui bysort `ivar': egen long `Ti' = total(`touse')
    qui count if `touse' & `Ti' < 2
    local nsingle = r(N)
    qui replace `touse' = 0 if `Ti' < 2
    qui count if `touse'
    if (r(N) == 0) error 2000
    sort `ivar' `tvar'

    local ng 25
    local nc 30
    if ("`grid'" != "") {
        local ng : word 1 of `grid'
        local nc : word 2 of `grid'
    }
    local fromv "J(1,0,.)"
    if ("`from'" != "") {
        local fromc : subinstr local from " " ",", all
        local fromv "(`fromc')"
    }
    local tfe = ("`timefe'" != "")
    local fx = ("`fixed'" != "")
    local tr = ("`trace'" != "")
    * joint grid per transition (gamma points x location points), Colletaz-Hurlin
    local ngj 8
    local ncj 12
    if (`switches' == 1 & `r' == 3) {
        local ngj 5
        local ncj 8
    }
    if (`switches' == 1 & `r' == 4) {
        local ngj 4
        local ncj 6
    }
    if (`switches' == 2) {
        local ngj 5
        local ncj 8
        if (`r' >= 3) {
            local ngj 3
            local ncj 6
        }
    }
    if ("`jgrid'" != "") {
        local ngj : word 1 of `jgrid'
        local ncj : word 2 of `jgrid'
    }
    local startlab ""
    if (`r' > 1 & "`from'" == "") {
        local startlab "joint"
        if (`smode' == 2) local startlab "sequential"
    }

    if (`fx' == 0) {
        if ("`from'" == "") {
            if (`r' > 1 & `smode' == 1) {
                di as txt "Joint grid over the `r' transitions (" `ngj' " x " `ncj' " per transition), NLS and refinement ..."
            }
            else {
                di as txt "Grid search for starting values (" `ng' " x " `nc' ") and NLS" _c
                if (`r' > 1) di as txt ", transitions added one at a time, then refinement" _c
                di as txt " ..."
            }
        }
        else di as txt "NLS from the supplied starting values ..."
    }
    xtpstr_engine _pst_estimate("`yv'", "`xv'", "`zv'", "`qv'", "`ivar'", "`tvar'", ///
        "`touse'", `tfe', `tdelta', `switches', `r', `ft', `ng', `nc', `fromv', `fx', ///
        `vcetype', `iterate', `tr', `smode', `ngj', `ncj')

    * names --------------------------------------------------------------------
    local tdnames "$PSTRtdnames"
    macro drop PSTRtdnames
    local names ""
    foreach v of local indep {
        local names "`names' Linear:`v'"
    }
    foreach v of local tdnames {
        local names "`names' Linear:`v'"
    }
    forvalues j = 1/`r' {
        local sfx ""
        if (`j' > 1) local sfx "`j'"
        foreach v of local znames {
            local names "`names' Nonlinear`sfx':`v'"
        }
    }
    forvalues j = 1/`r' {
        local sfx ""
        if (`j' > 1) local sfx "`j'"
        local names "`names' Transition`sfx':gamma Transition`sfx':c1"
        if (`switches' == 2) local names "`names' Transition`sfx':c2"
    }

    tempname b V Ti_m start grid qst
    matrix `b' = __pst_b
    matrix `V' = __pst_V
    matrix `Ti_m' = __pst_Ti
    matrix `start' = __pst_start
    local hasgrid 0
    capture matrix `grid' = __pst_grid
    if (_rc == 0) local hasgrid = (rowsof(`grid') > 0)
    matrix colnames `b' = `names'
    matrix colnames `V' = `names'
    matrix rownames `V' = `names'
    local nobs = __pst_n
    local ng_ = __pst_N
    local ssr = __pst_ssr
    local ssr0 = __pst_ssr0
    local s2 = __pst_s2
    local conv = __pst_conv
    local iters = __pst_iter
    local kx = __pst_kx
    capture matrix drop __pst_b __pst_V __pst_Ti __pst_start __pst_grid
    capture scalar drop __pst_ssr __pst_ssr0 __pst_s2 __pst_n __pst_N __pst_kx __pst_conv __pst_iter

    * range of each transition variable (min, max, sd, p1, p99)
    matrix `qst' = J(`r', 5, .)
    forvalues j = 1/`r' {
        local qj : word `j' of `qv'
        if (`nthr' == 1) local qj "`qv'"
        qui summarize `qj' if `touse', detail
        matrix `qst'[`j', 1] = r(min)
        matrix `qst'[`j', 2] = r(max)
        matrix `qst'[`j', 3] = r(sd)
        matrix `qst'[`j', 4] = r(p1)
        matrix `qst'[`j', 5] = r(p99)
    }
    matrix colnames `qst' = min max sd p1 p99
    local rn ""
    forvalues j = 1/`r' {
        local rn "`rn' transition`j'"
    }
    matrix rownames `qst' = `rn'
    local kz : word count `znames'
    local npar = `kx' + `r' * `kz' + `r' * (1 + `switches')

    ereturn post `b' `V', esample(`touse') depname(`depvar') obs(`nobs')
    ereturn scalar N_g = `ng_'
    ereturn scalar g_min = `Ti_m'[1, 1]
    ereturn scalar g_avg = `Ti_m'[1, 2]
    ereturn scalar g_max = `Ti_m'[1, 3]
    ereturn scalar N_clust = `ng_'
    ereturn scalar m = `switches'
    ereturn scalar r = `r'
    ereturn scalar ft = `ft'
    ereturn scalar rss = `ssr'
    ereturn scalar rss_start = `ssr0'
    ereturn scalar sigma2 = `s2'
    ereturn scalar sigma = sqrt(`s2')
    ereturn scalar ll = -`nobs' / 2 * (ln(2 * _pi) + ln(`s2') + 1)
    ereturn scalar k = `npar'
    ereturn scalar aic = ln(`s2') + 2 * `npar' / `nobs'
    ereturn scalar bic = ln(`s2') + ln(`nobs') * `npar' / `nobs'
    ereturn scalar converged = `conv'
    ereturn scalar iterations = `iters'
    local pw = `switches' + (`ft' == 2)
    forvalues j = 1/`r' {
        local sfx ""
        local esf ""
        if (`j' > 1) {
            local sfx "`j'"
            local esf "_`j'"
        }
        ereturn scalar gamma`esf' = _b[Transition`sfx':gamma]
        ereturn scalar gamma_std`esf' = _b[Transition`sfx':gamma] * (`qst'[`j', 3]^`pw')
        ereturn scalar c1`esf' = _b[Transition`sfx':c1]
        if (`switches' == 2) ereturn scalar c2`esf' = _b[Transition`sfx':c2]
    }
    ereturn scalar q_min = `qst'[1, 1]
    ereturn scalar q_max = `qst'[1, 2]
    ereturn scalar q_sd = `qst'[1, 3]
    ereturn scalar q_p1 = `qst'[1, 4]
    ereturn scalar q_p99 = `qst'[1, 5]
    ereturn scalar N_dropped_singletons = `nsingle'
    ereturn scalar level = `level'
    ereturn matrix start = `start'
    ereturn matrix qstats = `qst'
    if (`hasgrid') ereturn matrix gridssr = `grid'
    ereturn local timeeffects "`tdnames'"
    ereturn local timefe "`timefe'"
    ereturn local regime "`regime'"
    ereturn local zvars "`znames'"
    ereturn local regintercept "`regintercept'"
    ereturn local indepvars "`indep'"
    ereturn local threshold "`threshold'"
    ereturn local qlist "`qlist'"
    ereturn local form "`form'"
    ereturn local ivar "`ivar'"
    ereturn local tvar "`tvar'"
    ereturn local tdelta "`tdelta'"
    local vcename "robust"
    local clv ""
    if (`vcetype' == 1) {
        local vcename "cluster"
        local clv "`ivar'"
    }
    ereturn local vce "`vcename'"
    ereturn local vcetype "`vcelab'"
    ereturn local clustvar "`clv'"
    ereturn local fixed "`fixed'"
    ereturn local startmode "`startlab'"
    ereturn local title "Panel smooth transition regression"
    ereturn local predict "xtpstr_p"
    ereturn local estat_cmd "xtpstr_estat"
    ereturn local cmdline "xtpstr `0'"
    ereturn local cmd "xtpstr"

    _xtpstr_display, level(`level') `table' `allcoef'
    if ("`graph'" != "") xtpstrplot transition
end

program define _xtpstr_display
    syntax [, Level(cilevel) noTABle ALLcoef]
    local m = e(m)
    local r = e(r)
    if (`r' == .) local r 1
    local ft = e(ft)
    if (`ft' == .) local ft 1
    local zvars "`e(zvars)'"
    if ("`zvars'" == "") local zvars "`e(regime)'"
    di
    di as txt "`e(title)'" _col(49) "Number of obs" _col(67) "=" as res %10.0fc e(N)
    local fe "`e(ivar)'"
    if ("`e(timefe)'" != "") local fe "`e(ivar)' and `e(tvar)'"
    di as txt "Fixed effects: `fe'" ///
        _col(49) "Number of groups" _col(67) "=" as res %10.0fc e(N_g)
    di as txt "Transition variable: " as res "`e(threshold)'" ///
        _col(49) as txt "Obs per group: min" _col(67) "=" as res %10.0f e(g_min)
    local flab "logistic, m = `m'"
    if (`ft' == 2) local flab "exponential"
    if (`r' > 1) local flab "`flab'; r = `r'"
    di as txt "Transition function: " as res "`flab'" ///
        _col(49) as txt _col(62) "avg" _col(67) "=" as res %10.1f e(g_avg)
    local reglab "Regimes: g = 0 (lower) and g = 1 (upper)"
    if (`ft' == 2) local reglab "Regimes: g = 0 (q = c) and g = 1 (q far from c)"
    if (`r' > 1) local reglab "Additive model with `r' transitions"
    di as txt "`reglab'" ///
        _col(49) as txt _col(62) "max" _col(67) "=" as res %10.0f e(g_max)
    di as txt "RSS = " as res %12.6g e(rss) as txt "   sigma = " as res %9.6g e(sigma) ///
        _col(49) as txt "AIC / BIC" _col(67) "=" as res %10.4f e(aic) as txt " /" as res %8.4f e(bic)
    if ("`table'" != "") exit

    local cilab = "[`level'% conf. interval]"
    di as txt "{hline 13}{c TT}{hline 64}"
    di as txt %12s "`e(depvar)'" " {c |}" _col(19) "Coef." _col(28) "Std. err." _col(42) "z" ///
        _col(47) "P>|z|" _col(58) "`cilab'"
    di as txt "{hline 13}{c +}{hline 64}"
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)

    * beta0 on all regressors (time effects hidden)
    local l0 "Lower regime (g = 0): beta0"
    if (`ft' == 2) local l0 "Inner regime (g = 0): beta0"
    if (`r' > 1) local l0 "All transitions at g = 0: beta0"
    di as txt _col(14) "{c |} " as res "`l0'"
    foreach v in `e(indepvars)' {
        local j = colnumb(`b', "Linear:`v'")
        _xtpstr_row "`v'" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level'
    }
    if ("`allcoef'" != "") {
        foreach v in `e(timeeffects)' {
            local j = colnumb(`b', "Linear:`v'")
            _xtpstr_row "`v'" `=`b'[1, `j']' `=sqrt(`V'[`j', `j'])' `level'
        }
    }
    * beta0 + sum_j beta_j (all transitions at g = 1)
    di as txt "{hline 13}{c +}{hline 64}"
    local l1 "Upper regime (g = 1): beta0 + beta1"
    if (`ft' == 2) local l1 "Outer regime (g = 1): beta0 + beta1"
    if (`r' > 1) local l1 "All transitions at g = 1: beta0 + sum beta_j"
    di as txt _col(14) "{c |} " as res "`l1'"
    local P = colsof(`b')
    foreach v of local zvars {
        tempname a
        matrix `a' = J(1, `P', 0)
        local j0 = colnumb(`b', "Linear:`v'")
        if (`j0' < .) matrix `a'[1, `j0'] = 1
        forvalues j = 1/`r' {
            local sfx ""
            if (`j' > 1) local sfx "`j'"
            local jj = colnumb(`b', "Nonlinear`sfx':`v'")
            matrix `a'[1, `jj'] = 1
        }
        tempname cf vv
        matrix `cf' = `a' * `b''
        matrix `vv' = `a' * `V' * `a''
        _xtpstr_row "`v'" `=`cf'[1, 1]' `=sqrt(`vv'[1, 1])' `level'
    }
    forvalues j = 1/`r' {
        local sfx ""
        if (`j' > 1) local sfx "`j'"
        di as txt "{hline 13}{c +}{hline 64}"
        local lc "Change between regimes: beta1"
        local qn : word `j' of `e(qlist)'
        if (`r' > 1) local lc "Change with transition `j' (q = `qn'): beta`j'"
        di as txt _col(14) "{c |} " as res "`lc'"
        foreach v of local zvars {
            local jj = colnumb(`b', "Nonlinear`sfx':`v'")
            _xtpstr_row "`v'" `=`b'[1, `jj']' `=sqrt(`V'[`jj', `jj'])' `level'
        }
    }
    forvalues j = 1/`r' {
        local sfx ""
        if (`j' > 1) local sfx "`j'"
        di as txt "{hline 13}{c +}{hline 64}"
        local lt "Transition function"
        if (`r' > 1) local lt "Transition function `j'"
        di as txt _col(14) "{c |} " as res "`lt'"
        local jj = colnumb(`b', "Transition`sfx':gamma")
        _xtpstr_row "gamma" `=`b'[1, `jj']' `=sqrt(`V'[`jj', `jj'])' `level' nostar
        forvalues k = 1/`m' {
            local jj = colnumb(`b', "Transition`sfx':c`k'")
            _xtpstr_row "c`k'" `=`b'[1, `jj']' `=sqrt(`V'[`jj', `jj'])' `level' nostar
        }
    }
    di as txt "{hline 13}{c BT}{hline 64}"
    di as txt "Std. errors: `e(vcetype)' sandwich.  *** p<0.01, ** p<0.05, * p<0.10"
    local pw "m"
    if (`ft' == 2) local pw "2"
    di as txt "gamma (normalised by sd(q)^`pw') = " as res %9.4f e(gamma_std) _c
    forvalues j = 2/`r' {
        di as txt ", " as res %9.4f e(gamma_std_`j') _c
    }
    di as txt ";  inference on gamma and c is non-standard (identification at gamma = 0)."
    forvalues j = 1/`r' {
        local esf ""
        if (`j' > 1) local esf "_`j'"
        if (e(gamma_std`esf') >= 999.9 & e(gamma_std`esf') < .) {
            di as txt "Note: gamma of transition `j' is at its upper bound (normalised value 1000): the"
            di as txt "  transition is a sharp threshold; the standard errors of gamma and c are not informative."
        }
    }
    if ("`e(regintercept)'" != "") di as txt "_cons in the nonlinear part: switching intercept (the fixed effects absorb the level)."
    if ("`e(timefe)'" != "") {
        local nt : word count `e(timeeffects)'
        di as txt "Time effects: `nt' period dummies included (option allcoef displays them)."
    }
    tempname qs
    capture matrix `qs' = e(qstats)
    local hasqs = (_rc == 0)
    forvalues j = 1/`r' {
        local esf ""
        if (`j' > 1) local esf "_`j'"
        if (`hasqs') {
            local p1 = `qs'[`j', 4]
            local p99 = `qs'[`j', 5]
        }
        else {
            local p1 = e(q_p1)
            local p99 = e(q_p99)
        }
        local qn : word `j' of `e(qlist)'
        if ("`qn'" == "") local qn "`e(threshold)'"
        forvalues k = 1/`m' {
            if (e(c`k'`esf') < `p1' | e(c`k'`esf') > `p99') {
                di as err "Warning: c`k' of transition `j' lies outside the 1st-99th percentiles of `qn';"
                di as err "  the transition is weakly identified (see the profile graph: xtpstrplot profile)."
            }
        }
    }
    if (e(converged) == 0 & "`e(fixed)'" == "") {
        di as err "Warning: NLS did not converge; results are at the best point found."
    }
    if ("`e(fixed)'" != "") di as txt "Note: gamma and c fixed at the supplied values (no optimisation)."
end

program define _xtpstr_row
    args name coef se level nostar
    local z = `coef' / `se'
    local p = 2 * normal(-abs(`z'))
    local q = invnormal(1 - (1 - `level' / 100) / 2)
    local lo = `coef' - `q' * `se'
    local hi = `coef' + `q' * `se'
    local st ""
    if ("`nostar'" == "") {
        if (`p' < 0.10) local st "*"
        if (`p' < 0.05) local st "**"
        if (`p' < 0.01) local st "***"
    }
    local nm = abbrev("`name'", 12)
    di as txt %12s "`nm'" " {c |}" as res _col(16) %9.0g `coef' _col(27) %9.0g `se' ///
        _col(38) %7.2f `z' _col(46) %6.3f `p' _col(55) %9.0g `lo' _col(66) %9.0g `hi' ///
        as txt " `st'"
end
