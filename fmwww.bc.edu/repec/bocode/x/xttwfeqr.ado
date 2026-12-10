*! xttwfeqr 1.0.0  01dec2026
*! Two-way fixed-effects panel quantile regression with analytic and
*! randomised split-panel jackknife bias correction
*! Author : Dr Merwan Roudane (merwanroudane920@gmail.com)
*! GitHub : https://github.com/merwanroudane
*
*  Implements
*    Chiang, H.D., Galvao, A.F., Wei, C.-M. and Wu, W.B. (2026)
*      "Two-Way Fixed-Effects Panel Quantile Regression", arXiv:2611.35144
*    and, for effects(individual), the one-way special case of
*    Chiang, H.D. and Wu, W.B. (2026) "Bias Correction and Inference for
*      Panel Quantile Regression", arXiv:2610.36443
*
*  Step -> equation map (full map in: help xttwfeqr methods)
*    S1  check-loss LP with N individual + (T-1) time dummies ......... eq.(3), Sec 4.3
*        Frisch-Newton interior point (Portnoy-Koenker 1997) in Mata,
*        Schur complement on the diagonal individual block
*    S2  normalisation sum_t gamma_t = 0 (shift to alpha_i) ............ eq.(2), Sec 4.3
*    S3  nearest-neighbour bandwidths h_i, g_i (pi_a=T^-1/5,pi_c=T^-1/7) Sec 4.1
*    S4  a_i, mu_i, z_it, c_i, H, V with triweight kernel K0 ........... eqs.(12)-(14)
*    S5  B-hat, D-hat, Omega-hat ......................................... eq.(15)
*    S6  ABC  b - B/T - D/N ............................................. eq.(16), Thm 2
*    S7  SPJ  3b - bbar_T - bbar_N (time halves, random individual split) eq.(19), Thm 3
*    S8  V_J from the dual solutions of the five fits .................... Thm 4
*    one-way: B_n/T only, SPJ = 2b - bbar_T ......................... Chiang-Wu eqs.(5),(11)
*    vce(cluster): clustered-by-individual Omega ....................... Chiang-Wu eq.(18)

program define xttwfeqr, eclass sortpreserve
    version 14.0

    if replay() {
        if ("`e(cmd)'" != "xttwfeqr") error 301
        syntax [, Level(cilevel) GRaph noTABle noHEADer]
        _xttwfeqr_display, level(`level') `table' `header'
        if ("`graph'" != "") xttwfeqrplot all, level(`level')
        exit
    }

    syntax varlist(numeric ts min=2) [if] [in] [,              ///
        Quantile(numlist >0 <100 sort)                          ///
        EFFects(string) ESTimator(string)                       ///
        TSplit(integer 0) SPLITs(integer 1) SEED(string)        ///
        HSCale(real 1) GSCale(real 1) BWidth(string) BW(real 0) ///
        VCE(string) SPJVce(string) Level(cilevel)               ///
        TOLerance(real 1e-8) MAXiter(integer 200)               ///
        GENerate(string) GRaph noTABle noHEADer noLOG ]

    * ---------------- panel structure -------------------------------
    capture qui xtset
    if (_rc) {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "both a panel variable and a time variable must be {bf:xtset}"
        exit 459
    }

    marksample touse
    markout `touse' `ivar' `tvar'

    gettoken depvar xvars : varlist
    local xvars = strtrim("`xvars'")
    tsrevar `depvar'
    local yv "`r(varlist)'"
    tsrevar `xvars'
    local xv "`r(varlist)'"
    local p : word count `xvars'

    * ---------------- options --------------------------------------
    local effects = lower(strtrim("`effects'"))
    if inlist("`effects'", "", "twoway", "two", "tw", "both") {
        local tw 1
        local efflab "two-way (individual + time)"
    }
    else if inlist("`effects'", "individual", "oneway", "one", "id", "i") {
        local tw 0
        local efflab "one-way (individual)"
    }
    else {
        di as err "effects() must be {bf:twoway} or {bf:individual}"
        exit 198
    }

    local estimator = lower(strtrim("`estimator'"))
    if ("`estimator'" == "") local estimator "abc"
    if !inlist("`estimator'", "fe", "abc", "spj") {
        di as err "estimator() must be {bf:fe}, {bf:abc} or {bf:spj}"
        exit 198
    }

    local vce = lower(strtrim("`vce'"))
    if inlist("`vce'", "", "iid", "ols", "conventional") {
        local clus 0
        local vcelab "iid"
    }
    else if inlist("`vce'", "cluster", "cl", "clustered") {
        local clus 1
        local vcelab "cluster"
    }
    else {
        di as err "vce() must be {bf:iid} or {bf:cluster}"
        exit 198
    }

    local spjvce = lower(strtrim("`spjvce'"))
    if ("`spjvce'" == "") {
        if (`tw' == 1) local spjvce "vj"
        else local spjvce "omega"
    }
    if !inlist("`spjvce'", "vj", "omega") {
        di as err "spjvce() must be {bf:vj} or {bf:omega}"
        exit 198
    }

    local bwidth = lower(strtrim("`bwidth'"))
    if inlist("`bwidth'", "", "nn", "nearest") {
        local bwc 0
        local bwlab "nearest-neighbour"
    }
    else if inlist("`bwidth'", "common", "fixed") {
        local bwc 1
        local bwlab "common deterministic"
    }
    else {
        di as err "bwidth() must be {bf:nn} or {bf:common}"
        exit 198
    }
    if (`hscale' <= 0 | `gscale' <= 0) {
        di as err "hscale() and gscale() must be positive"
        exit 198
    }
    if (`splits' < 1) {
        di as err "splits() must be a positive integer"
        exit 198
    }
    if (`tolerance' <= 0 | `tolerance' >= 1e-2) {
        di as err "tolerance() must lie in (0, 0.01)"
        exit 198
    }

    if ("`quantile'" == "") local quantile 50
    local qlist ""
    foreach q of local quantile {
        if (`q' >= 1) local q = `q'/100
        if (`q' <= 0 | `q' >= 1) {
            di as err "quantiles must lie strictly between 0 and 1 (or 0 and 100)"
            exit 198
        }
        local qlist "`qlist' `q'"
    }
    local qlist : list uniq qlist
    local nq : word count `qlist'

    * ---------------- complete (balanced) design --------------------
    tempvar gi gt
    qui egen long `gi' = group(`ivar') if `touse'
    qui egen long `gt' = group(`tvar') if `touse'
    qui count if `touse'
    local NT = r(N)
    if (`NT' == 0) error 2000
    qui summarize `gi' if `touse', meanonly
    local N = r(max)
    qui summarize `gt' if `touse', meanonly
    local T = r(max)
    if (`NT' != `N'*`T') {
        di as err "xttwfeqr requires a complete (balanced) panel: every individual"
        di as err "observed in every period of the estimation sample"
        di as err "(found N = `N', T = `T', but `NT' observations instead of `=`N'*`T'')"
        exit 459
    }
    if (`N' < 4 | `T' < 4) {
        di as err "at least 4 individuals and 4 periods are required"
        exit 2001
    }
    if (`tsplit' == 0) local T1 = floor(`T'/2)
    else local T1 = `tsplit'
    if (`T1' < 2 | `T1' > `T'-2) {
        di as err "tsplit() must lie between 2 and T-2 (T = `T')"
        exit 198
    }
    local N1 = floor(`N'/2)
    if (`bwc' == 1 & `bw' <= 0) local bw = min(`N',`T')^(-1/12)

    if ("`seed'" != "") set seed `seed'

    sort `gi' `gt'
    tempname TV IV
    mata: _xtq_tmp = st_data(., ("`tvar'", "`ivar'"), "`touse'")
    mata: st_matrix("`TV'", _xtq_tmp[|1, 1 \ `T', 1|])
    mata: st_matrix("`IV'", _xtq_tmp[(0::`N'-1) :* `T' :+ 1, 2])
    mata: mata drop _xtq_tmp

    * ---------------- identification: rank modulo the effects --------
    mata: _xtq_rankcheck("`xv'", "`touse'", `N', `T', `tw')
    if ("`rankok'" != "1") {
        di as err "regressors are collinear modulo the fixed effects"
        di as err "(a regressor that is constant over time, or common across"
        di as err " individuals in the two-way model, is absorbed by the effects)"
        exit 459
    }

    * ---------------- generate() ----------------------------------
    local resv ""
    local alv ""
    local gav ""
    if ("`generate'" != "") {
        if (`nq' > 1) {
            di as err "generate() is allowed with a single quantile only"
            exit 198
        }
        confirm new variable `generate'_res `generate'_alpha
        qui gen double `generate'_res = .
        qui gen double `generate'_alpha = .
        local resv "`generate'_res"
        local alv "`generate'_alpha"
        if (`tw' == 1) {
            confirm new variable `generate'_gamma
            qui gen double `generate'_gamma = .
            local gav "`generate'_gamma"
        }
    }

    * ---------------- estimation loop over quantiles ----------------
    local k = `nq'*`p'
    tempname BFE BAB BSP VFE VAB VSP BBm DDm BTm DNm DIAG SER BT1 BT2 BRN
    matrix `BFE' = J(1, `k', 0)
    matrix `BAB' = J(1, `k', 0)
    matrix `BSP' = J(1, `k', 0)
    matrix `VFE' = J(`k', `k', 0)
    matrix `VAB' = J(`k', `k', 0)
    matrix `VSP' = J(`k', `k', 0)
    matrix `BBm' = J(`nq', `p', 0)
    matrix `DDm' = J(`nq', `p', 0)
    matrix `BTm' = J(`nq', `p', 0)
    matrix `DNm' = J(`nq', `p', 0)
    matrix `SER' = J(`nq', `p', 0)
    matrix `BT1' = J(`nq', `p', 0)
    matrix `BT2' = J(`nq', `p', 0)
    matrix `BRN' = J(`nq', `p', 0)
    matrix `DIAG' = J(`nq', 11, 0)
    tempname AIm HIm GIm ALm GAm
    tempname pre
    local pre "`pre'_"

    local j = 0
    foreach tau of local qlist {
        local ++j
        if ("`log'" == "") {
            di as txt "  fitting tau = " as res %5.3f `tau' as txt ///
                ": full panel, `=cond(`tw',4,2)' half panels" _c
            if (`splits' > 1 & `tw' == 1) di as txt " (`splits' random individual splits)" _c
            di as txt " ..."
        }
        mata: _xtq_run("`yv'", "`xv'", "`touse'", `N', `T', `tw', `tau', ///
            `T1', `splits', `hscale', `gscale', `bwc', `bw', `tolerance', ///
            `maxiter', "`pre'", "`resv'", "`alv'", "`gav'")

        local c0 = (`j'-1)*`p' + 1
        matrix `BFE'[1, `c0'] = `pre'bfe
        matrix `BAB'[1, `c0'] = `pre'babc
        matrix `BSP'[1, `c0'] = `pre'bspj
        if (`clus' == 1) {
            matrix `VFE'[`c0', `c0'] = `pre'OmCL / `NT'
            matrix `VAB'[`c0', `c0'] = `pre'OmCL / `NT'
            if ("`spjvce'" == "vj") matrix `VSP'[`c0', `c0'] = `pre'VJCL
            else matrix `VSP'[`c0', `c0'] = `pre'OmCL / `NT'
        }
        else {
            matrix `VFE'[`c0', `c0'] = `pre'Om / `NT'
            matrix `VAB'[`c0', `c0'] = `pre'Om / `NT'
            if ("`spjvce'" == "vj") matrix `VSP'[`c0', `c0'] = `pre'VJ
            else matrix `VSP'[`c0', `c0'] = `pre'Om / `NT'
        }
        matrix `BBm'[`j', 1] = `pre'B
        matrix `DDm'[`j', 1] = `pre'D
        matrix `BTm'[`j', 1] = `pre'B / `T'
        matrix `DNm'[`j', 1] = `pre'D / `N'
        matrix `SER'[`j', 1] = `pre'ser
        matrix `BT1'[`j', 1] = `pre'bT1
        matrix `BT2'[`j', 1] = `pre'bT2
        matrix `BRN'[`j', 1] = `pre'bRN
        matrix `DIAG'[`j', 1] = `pre'diag
        matrix `AIm' = nullmat(`AIm'), `pre'ai
        matrix `HIm' = nullmat(`HIm'), `pre'hi
        matrix `GIm' = nullmat(`GIm'), `pre'gi
        matrix `ALm' = nullmat(`ALm'), `pre'alpha
        matrix `GAm' = nullmat(`GAm'), `pre'gamma
    }

    * ---------------- labels -----------------------------------------
    local cn ""
    local eqlist ""
    foreach tau of local qlist {
        local eq = "q" + subinstr(strofreal(100*`tau', "%9.4g"), ".", "_", .)
        local eqlist "`eqlist' `eq'"
        foreach x of local xvars {
            if (`nq' > 1) local cn "`cn' `eq':`x'"
            else local cn "`cn' `x'"
        }
    }
    foreach M in BFE BAB BSP {
        matrix colnames ``M'' = `cn'
    }
    foreach M in VFE VAB VSP {
        matrix colnames ``M'' = `cn'
        matrix rownames ``M'' = `cn'
    }
    local rq ""
    foreach tau of local qlist {
        local tq = strofreal(`tau', "%9.4g")
        local rq "`rq' `tq'"
    }
    local rqn ""
    foreach e of local eqlist {
        local rqn "`rqn' `e'"
    }
    foreach M in BBm DDm BTm DNm SER BT1 BT2 BRN {
        matrix colnames ``M'' = `xvars'
        matrix rownames ``M'' = `rqn'
    }
    matrix colnames `DIAG' = tau iter conv iterhalf dualshare hbar gbar amin abar N1 nsplit
    matrix rownames `DIAG' = `rqn'

    tempname b V
    if ("`estimator'" == "fe") {
        matrix `b' = `BFE'
        matrix `V' = `VFE'
    }
    else if ("`estimator'" == "abc") {
        matrix `b' = `BAB'
        matrix `V' = `VAB'
    }
    else {
        matrix `b' = `BSP'
        matrix `V' = `VSP'
    }

    * last-quantile objects
    tempname Hm Vh Om ai hi gi al ga
    matrix `Hm' = `pre'H
    matrix `Vh' = `pre'Vh
    if (`clus' == 1) matrix `Om' = `pre'OmCL
    else matrix `Om' = `pre'Om
    matrix colnames `Hm' = `xvars'
    matrix rownames `Hm' = `xvars'
    matrix colnames `Vh' = `xvars'
    matrix rownames `Vh' = `xvars'
    matrix colnames `Om' = `xvars'
    matrix rownames `Om' = `xvars'
    matrix `ai' = `AIm'
    matrix `hi' = `HIm'
    matrix `gi' = `GIm'
    matrix `al' = `ALm'
    matrix `ga' = `GAm'
    foreach M in ai hi gi al ga {
        matrix colnames ``M'' = `rqn'
    }
    matrix colnames `TV' = `tvar'
    matrix colnames `IV' = `ivar'

    foreach s in bfe babc bspj Om OmCL VJ VJCL B D H Vh ser bT1 bT2 bRN diag ai hi gi alpha gamma {
        capture matrix drop `pre'`s'
    }

    * ---------------- post -------------------------------------------
    ereturn post `b' `V', esample(`touse') depname(`depvar') obs(`NT')
    ereturn matrix b_fe   = `BFE'
    ereturn matrix V_fe   = `VFE'
    ereturn matrix b_abc  = `BAB'
    ereturn matrix V_abc  = `VAB'
    ereturn matrix b_spj  = `BSP'
    ereturn matrix V_spj  = `VSP'
    ereturn matrix B      = `BBm'
    ereturn matrix D      = `DDm'
    ereturn matrix biasT  = `BTm'
    ereturn matrix biasN  = `DNm'
    ereturn matrix seratio = `SER'
    ereturn matrix b_T1   = `BT1'
    ereturn matrix b_T2   = `BT2'
    ereturn matrix b_Nbar = `BRN'
    ereturn matrix diag   = `DIAG'
    ereturn matrix H      = `Hm'
    ereturn matrix Vhat   = `Vh'
    ereturn matrix Omega  = `Om'
    ereturn matrix a_i    = `ai'
    ereturn matrix h_i    = `hi'
    ereturn matrix g_i    = `gi'
    ereturn matrix alpha  = `al'
    ereturn matrix gamma  = `ga'
    ereturn matrix tvals  = `TV'
    ereturn matrix ivals  = `IV'

    ereturn scalar N_g    = `N'
    ereturn scalar T      = `T'
    ereturn scalar T1     = `T1'
    ereturn scalar N1     = `N1'
    ereturn scalar splits = `splits'
    ereturn scalar k_q    = `nq'
    ereturn scalar k_x    = `p'
    ereturn scalar twoway = `tw'
    ereturn scalar hscale = `hscale'
    ereturn scalar gscale = `gscale'
    ereturn scalar bw     = `bw'
    ereturn scalar level  = `level'
    ereturn scalar tau    = real(word("`qlist'", 1))

    ereturn local quantiles = strtrim("`rq'")
    ereturn local eqnames   = strtrim("`eqlist'")
    ereturn local estimator "`estimator'"
    ereturn local effects   "`efflab'"
    ereturn local vce       "`vcelab'"
    ereturn local spjvce    "`spjvce'"
    ereturn local bwidth    "`bwlab'"
    ereturn local ivar      "`ivar'"
    ereturn local tvar      "`tvar'"
    ereturn local indepvars "`xvars'"
    ereturn local depvar    "`depvar'"
    ereturn local title     "Two-way fixed-effects quantile regression"
    ereturn local cmdline   "xttwfeqr `0'"
    ereturn local cmd       "xttwfeqr"

    _xttwfeqr_display, level(`level') `table' `header'
    if ("`graph'" != "") xttwfeqrplot all, level(`level')
end


* =====================================================================
*  Display
* =====================================================================
program define _xttwfeqr_display
    syntax [, Level(cilevel) noTABle noHEADer]

    local nq  = e(k_q)
    local p   = e(k_x)
    local N   = e(N_g)
    local T   = e(T)
    local NT  = e(N)
    local tw  = e(twoway)
    local xv  "`e(indepvars)'"
    local qs  "`e(quantiles)'"
    local est "`e(estimator)'"
    local z   = invnormal(1 - (1 - `level'/100)/2)

    tempname BF BA BS VF VA VS BT DN SR DG BB DD
    matrix `BF' = e(b_fe)
    matrix `BA' = e(b_abc)
    matrix `BS' = e(b_spj)
    matrix `VF' = e(V_fe)
    matrix `VA' = e(V_abc)
    matrix `VS' = e(V_spj)
    matrix `BT' = e(biasT)
    matrix `DN' = e(biasN)
    matrix `SR' = e(seratio)
    matrix `DG' = e(diag)
    matrix `BB' = e(B)
    matrix `DD' = e(D)

    tempname T1m T2m RNm
    matrix `T1m' = e(b_T1)
    matrix `T2m' = e(b_T2)
    matrix `RNm' = e(b_Nbar)

    if ("`header'" == "") {
        di
        di as txt "{bf:Two-way fixed-effects panel quantile regression}" ///
            _col(52) "Number of obs" _col(66) "=" as res %11.0fc `NT'
        di as txt "Chiang, Galvao, Wei & Wu (2026), arXiv:2611.35144" ///
            _col(52) "Individuals N" _col(66) "=" as res %11.0fc `N'
        di as txt "Effects   : " as res "`e(effects)'" ///
            as txt _col(52) "Periods T" _col(66) "=" as res %11.0fc `T'
        di as txt "Bandwidth : " as res "`e(bwidth)'" ///
            as txt _col(52) "Time split T1" _col(66) "=" as res %11.0fc e(T1)
        if (`tw' == 1) {
            di as txt "Jackknife : " as res "time halves + random indiv. split" ///
                as txt _col(52) "Split N1" _col(66) "=" as res %11.0fc e(N1)
        }
        else {
            di as txt "Jackknife : " as res "contiguous time halves (Chiang-Wu)"
        }
        di as txt "Variance  : " as res "`e(vce)'" as txt ///
            "  (SPJ: " as res cond("`e(spjvce)'"=="vj", "V_J, Thm 4", "Omega-hat/NT") as txt ")" _c
        if (`tw' == 1) di as txt _col(52) "Random splits" _col(66) "=" as res %11.0fc e(splits)
        else di
        di as txt "e(b)      : " as res upper("`est'") as txt " estimator"
    }
    if ("`table'" != "") exit

    forvalues j = 1/`nq' {
        local tau : word `j' of `qs'
        di
        di as txt "{bf:Quantile tau = " as res %5.3f `tau' as txt "}"
        di as txt "{hline 13}{c TT}{hline 64}"
        di as txt %12s abbrev("`e(depvar)'", 12) " {c |} Estim.     Coef.  Std.Err.      z   P>|z|" ///
            _col(59) "[`level'% Conf. Int.]"
        di as txt "{hline 13}{c +}{hline 64}"
        forvalues m = 1/`p' {
            local c = (`j'-1)*`p' + `m'
            local xn : word `m' of `xv'
            foreach E in FE ABC SPJ {
                if ("`E'" == "FE") {
                    local bb = `BF'[1, `c']
                    local ss = sqrt(`VF'[`c', `c'])
                }
                else if ("`E'" == "ABC") {
                    local bb = `BA'[1, `c']
                    local ss = sqrt(`VA'[`c', `c'])
                }
                else {
                    local bb = `BS'[1, `c']
                    local ss = sqrt(`VS'[`c', `c'])
                }
                local zz = `bb'/`ss'
                local pp = 2*normal(-abs(`zz'))
                local st = cond(`pp' < .01, "***", cond(`pp' < .05, "** ", cond(`pp' < .1, "*  ", "   ")))
                local mk = cond(lower("`E'") == "`est'", ">", " ")
                if ("`E'" == "FE") local lab = abbrev("`xn'", 12)
                else local lab ""
                di as txt %12s "`lab'" " {c |}" as txt "`mk'" %-4s "`E'" ///
                    as res %10.5f `bb' " " %9.5f `ss' " " %7.2f `zz' " " %6.3f `pp' ///
                    as txt "`st'" as res %9.4f `bb' - `z'*`ss' " " %9.4f `bb' + `z'*`ss'
            }
            if (`m' < `p') di as txt "{hline 13}{c +}{hline 64}"
        }
        di as txt "{hline 13}{c BT}{hline 64}"

        * ---- bias decomposition (Theorem 1; estimated by eq. 15) --------
        if (`tw' == 1) {
            di as txt "Incidental-parameter bias (Thm 1, eq. 15):  bias = B/T + D/N"
        }
        else {
            di as txt "Incidental-parameter bias (Chiang-Wu eq. 5):  bias = B/T"
        }
        di as txt "{hline 13}{c TT}{hline 64}"
        if (`tw' == 1) {
            di as txt %12s "" " {c |}     B-hat     D-hat     B-hat/T     D-hat/N  Total bias   Homog."
        }
        else {
            di as txt %12s "" " {c |}     B-hat     B-hat/T  Total bias"
        }
        di as txt "{hline 13}{c +}{hline 64}"
        forvalues m = 1/`p' {
            local xn : word `m' of `xv'
            local b1 = `BB'[`j', `m']
            local d1 = `DD'[`j', `m']
            local bt = `BT'[`j', `m']
            local dn = `DN'[`j', `m']
            if (`tw' == 1) {
                di as txt %12s abbrev("`xn'", 12) " {c |}" as res %10.4f `b1' %10.4f `d1' ///
                    %12.5f `bt' %12.5f `dn' %12.5f `bt' + `dn' %9.5f `d1'*(1/`T' + 1/`N')
            }
            else {
                di as txt %12s abbrev("`xn'", 12) " {c |}" as res %10.4f `b1' %12.5f `bt' %12.5f `bt'
            }
        }
        di as txt "{hline 13}{c +}{hline 64}"
        * ---- split-panel fits ------------------------------------------
        if (`tw' == 1) {
            di as txt %12s "SPJ fits" " {c |}     b(T1)     b(T2)    bbar(N)    se(SPJ)/se(Omega)"
        }
        else {
            di as txt %12s "SPJ fits" " {c |}     b(T1)     b(T2)    se(V_J)/se(Omega)"
        }
        di as txt "{hline 13}{c +}{hline 64}"
        forvalues m = 1/`p' {
            local xn : word `m' of `xv'
            if (`tw' == 1) {
                di as txt %12s abbrev("`xn'", 12) " {c |}" as res %10.4f `T1m'[`j', `m'] ///
                    %10.4f `T2m'[`j', `m'] %11.4f `RNm'[`j', `m'] %14.3f `SR'[`j', `m']
            }
            else {
                di as txt %12s abbrev("`xn'", 12) " {c |}" as res %10.4f `T1m'[`j', `m'] ///
                    %10.4f `T2m'[`j', `m'] %14.3f `SR'[`j', `m']
            }
        }
        di as txt "{hline 13}{c BT}{hline 64}"
        di as txt "IP iterations " as res `DG'[`j', 2] as txt " (halves " as res `DG'[`j', 4] as txt ")" ///
            as txt ", converged: " as res cond(`DG'[`j', 3] == 1, "yes", "NO") ///
            as txt ";  changed duals in halves: " as res %4.1f 100*`DG'[`j', 5] as txt "%"
        di as txt "mean h_i " as res %7.4f `DG'[`j', 6] as txt ", mean g_i " as res %7.4f `DG'[`j', 7] ///
            as txt ";  a-bar " as res %7.4f `DG'[`j', 9] as txt ", min a_i " as res %7.4f `DG'[`j', 8]
    }
    di as txt "{hline 78}"
    di as txt "> estimator posted in e(b).   *** p<0.01, ** p<0.05, * p<0.1"
    di as txt "FE : check-loss fit, eq.(3).   ABC: b - B/T" cond(`tw'==1, " - D/N, eq.(16).", ", Chiang-Wu Rem. 4.5.")
    di as txt "SPJ: " cond(`tw'==1, "3b - bbar_T - bbar_N, eq.(19).", "2b - bbar_T, Chiang-Wu eq.(11).")
    if (`tw' == 1) di as txt "Homog.: D-hat(1/T+1/N), the bias if individuals were identical (Sec. 3)."
    di as txt "S.E.: FE/ABC Omega-hat/NT" cond("`e(vce)'"=="cluster", " (clustered by individual)", ", eq.(15)") ///
        "; SPJ " cond("`e(spjvce)'"=="vj", "V_J, Theorem 4.", "Omega-hat/NT.")
    di as txt "Intervals are pointwise in tau; cross-quantile covariances are not estimated."
end


* =====================================================================
*  Mata engine
* =====================================================================
mata:

// triweight kernel K0(u) = 35/32 (1-u^2)^3 1{|u|<=1}   (Sec 4.1)
real colvector _xtq_K0(real colvector u)
{
    real colvector v
    v = 1 :- u:*u
    return((abs(u) :<= 1) :* (35/32) :* v :* v :* v)
}

// derivative K0'(u) = -105/16 u (1-u^2)^2 1{|u|<=1}
real colvector _xtq_K0d(real colvector u)
{
    real colvector v
    v = 1 :- u:*u
    return((abs(u) :<= 1) :* (-105/16) :* u :* v :* v)
}

// fitted array D*theta: alpha_i + gamma_t + x'beta   (gamma_1 = 0, Sec 4.3)
real colvector _xtq_Dmul(real colvector th, real matrix X, real scalar N,
                         real scalar T, real scalar tw)
{
    real colvector f, ga, be
    real scalar p, k
    p = cols(X)
    k = rows(th)
    f = th[|1 \ N|] # J(T, 1, 1)
    if (tw == 1) {
        ga = 0 \ th[|N+1 \ N+T-1|]
        f = f + J(N, 1, ga)
    }
    be = th[|k-p+1 \ k|]
    f = f + X*be
    return(f)
}

// D'v : individual sums, time sums (t>=2), X'v
real colvector _xtq_Dtmul(real colvector v, real matrix X, real scalar N,
                          real scalar T, real scalar tw)
{
    real matrix M
    real colvector out, cs
    M = colshape(v, T)
    out = rowsum(M)
    if (tw == 1) {
        cs = colsum(M)'
        out = out \ cs[|2 \ T|]
    }
    out = out \ cross(X, v)
    return(out)
}

// solve (D' diag(q) D) d = rhs by a Schur complement on the diagonal
// individual block (the design is N individual + T-1 time dummies + X)
real colvector _xtq_solve(real colvector q, real colvector rhs, real matrix X,
                          real scalar N, real scalar T, real scalar tw)
{
    real matrix Qm, QX, XI, TX, C, E, S
    real colvector Dg, cs, r1, r2, rr, b, a
    real scalar p, j, m
    p = cols(X)
    Qm = colshape(q, T)
    Dg = rowsum(Qm)
    QX = q :* X
    XI = J(N, p, 0)
    for (j = 1; j <= p; j = j + 1) {
        XI[., j] = rowsum(colshape(QX[., j], T))
    }
    if (tw == 1) {
        TX = J(T, p, 0)
        for (j = 1; j <= p; j = j + 1) {
            TX[., j] = colsum(colshape(QX[., j], T))'
        }
        TX = TX[|2, 1 \ T, p|]
        cs = colsum(Qm)'
        cs = cs[|2 \ T|]
        C = (Qm[|1, 2 \ N, T|], XI)
        E = (diag(cs), TX \ TX', cross(X, QX))
    }
    else {
        C = XI
        E = cross(X, QX)
    }
    m = cols(C)
    r1 = rhs[|1 \ N|]
    r2 = rhs[|N+1 \ N+m|]
    S = E - cross(C :/ Dg, C)
    S = (S + S') :/ 2
    rr = r2 - cross(C, r1 :/ Dg)
    b = cholsolve(S, rr)
    if (hasmissing(b)) {
        b = lusolve(S, rr)
    }
    if (hasmissing(b)) {
        b = pinv(S) * rr
    }
    a = (r1 - C*b) :/ Dg
    return(a \ b)
}

real scalar _xtq_bound(real colvector x, real colvector dx)
{
    real colvector sel
    real scalar b
    b = 1e20
    sel = selectindex(dx :< 0)
    if (length(sel) > 0) {
        b = min(-x[sel] :/ dx[sel])
    }
    return(b)
}

// Frisch-Newton primal-dual interior point for the dual LP of the
// quantile regression of y on D = [individual dummies, time dummies, X]:
//   max y'a  s.t.  D'a = (1-tau) D'1,  0 <= a <= 1     (Koenker 2005, Sec 6)
// returns iterations; theta = coefficients, dual = a (dual solution)
real scalar _xtq_fn(real colvector y, real matrix X, real scalar N, real scalar T,
                    real scalar tw, real scalar tau, real scalar tol,
                    real scalar maxit, real colvector theta, real colvector dual,
                    real scalar conv)
{
    real scalar n, it, gap, fp, fd, mu, g, bet, obj, gap0, nstall
    real colvector c, x, s, z, w, yy, r, bv, q, dy, dx, ds, dz, dw
    real colvector x0, s0, z0, w0, yy0
    real colvector dxdz, dsdw, xinv, sinv, xi, rr

    n = rows(y)
    bet = 0.99995
    c = -y
    x = J(n, 1, 1 - tau)
    s = J(n, 1, tau)
    bv = _xtq_Dtmul(x, X, N, T, tw)
    yy = _xtq_solve(J(n, 1, 1), _xtq_Dtmul(c, X, N, T, tw), X, N, T, tw)
    r = c - _xtq_Dmul(yy, X, N, T, tw)
    r = r + 0.001 :* (r :== 0)
    z = r :* (r :> 0)
    w = z - r
    gap = cross(c, x) - cross(bv, yy) + sum(w)
    it = 0
    conv = 0
    nstall = 0
    while (it < maxit) {
        obj = abs(cross(c, x))
        if (gap <= tol*(1 + obj)) {
            conv = 1
            break
        }
        it = it + 1
        x0 = x
        s0 = s
        z0 = z
        w0 = w
        yy0 = yy
        gap0 = gap

        // affine-scaling (predictor) step
        q = 1 :/ (z :/ x + w :/ s)
        r = z - w
        dy = _xtq_solve(q, _xtq_Dtmul(q :* r, X, N, T, tw), X, N, T, tw)
        dx = q :* (_xtq_Dmul(dy, X, N, T, tw) - r)
        ds = -dx
        dz = -z :* (dx :/ x :+ 1)
        dw = -w :* (ds :/ s :+ 1)
        fp = min((_xtq_bound(x, dx), _xtq_bound(s, ds)))
        fd = min((_xtq_bound(w, dw), _xtq_bound(z, dz)))
        fp = min((bet*fp, 1))
        fd = min((bet*fd, 1))

        // Mehrotra corrector when the full step is infeasible
        if (min((fp, fd)) < 1) {
            mu = cross(z, x) + cross(w, s)
            g = cross(z + fd*dz, x + fp*dx) + cross(w + fd*dw, s + fp*ds)
            mu = mu * (g/mu)^3 / (2*n)
            dxdz = dx :* dz
            dsdw = ds :* dw
            xinv = 1 :/ x
            sinv = 1 :/ s
            xi = mu :* (xinv - sinv)
            rr = q :* (r - xi + xinv :* dxdz - sinv :* dsdw)
            dy = _xtq_solve(q, _xtq_Dtmul(rr, X, N, T, tw), X, N, T, tw)
            dx = q :* (_xtq_Dmul(dy, X, N, T, tw) + xi - r - xinv :* dxdz + sinv :* dsdw)
            ds = -dx
            dz = xinv :* (mu :- (x :* z + dxdz + z :* dx))
            dw = sinv :* (mu :- (s :* w + dsdw + w :* ds))
            fp = min((_xtq_bound(x, dx), _xtq_bound(s, ds)))
            fd = min((_xtq_bound(w, dw), _xtq_bound(z, dz)))
            fp = min((bet*fp, 1))
            fd = min((bet*fd, 1))
        }

        x = x + fp*dx
        s = s + fp*ds
        yy = yy + fd*dy
        w = w + fd*dw
        z = z + fd*dz
        gap = cross(c, x) - cross(bv, yy) + sum(w)

        // numerical safeguards: revert on missing values; stop when the
        // duality gap stalls at a point that is already optimal to 1e-6
        if (hasmissing(yy) | hasmissing(x) | gap >= .) {
            x = x0
            s = s0
            z = z0
            w = w0
            yy = yy0
            gap = gap0
            break
        }
        if (gap > 0.5*gap0) nstall = nstall + 1
        else nstall = 0
        if (nstall >= 3 & gap <= 1e-6*(1 + abs(cross(c, x)))) break
    }
    if (conv == 0) {
        obj = abs(cross(c, x))
        if (gap < . & gap <= 1e-6*(1 + obj)) conv = 1
    }
    theta = -yy
    dual = x
    return(it)
}

// slope of a (sub)panel fit
real colvector _xtq_slope(real colvector th, real scalar p)
{
    real scalar k
    k = rows(th)
    return(th[|k-p+1 \ k|])
}

// rank of the regressors modulo the additive effects (Appendix B.4)
void _xtq_rankcheck(string scalar xv, string scalar tousev, real scalar N,
                    real scalar T, real scalar tw)
{
    real matrix X, Xt, M, S
    real colvector ev
    real scalar j, p, ok
    X = st_data(., tokens(xv), tousev)
    p = cols(X)
    Xt = J(rows(X), p, 0)
    for (j = 1; j <= p; j = j + 1) {
        M = colshape(X[., j], T)
        M = M :- rowsum(M) :/ T
        if (tw == 1) {
            M = M :- colsum(M) :/ N
        }
        Xt[., j] = vec(M')
    }
    S = cross(Xt, Xt) :/ rows(X)
    ev = symeigenvalues(S)'
    ok = 1
    if (min(ev) <= 1e-10 * max((max(ev), 1e-300))) ok = 0
    if (max(ev) <= 1e-300) ok = 0
    st_local("rankok", strofreal(ok))
}

// main worker for one quantile level
void _xtq_run(string scalar yv, string scalar xv, string scalar tousev,
              real scalar N, real scalar T, real scalar tw, real scalar tau,
              real scalar T1, real scalar nsplit, real scalar hsc, real scalar gsc,
              real scalar bwc, real scalar bwval, real scalar tol, real scalar maxit,
              string scalar pre, string scalar resv, string scalar alv,
              string scalar gav)
{
    real colvector y, th, du, res, qF, qT, qR, al, ga, ai, hi, gi, ei, aei
    real colvector k0, kd, bfe, babc, bspj, Bv, Dv, cbar, idx1, idx2, idxA, idxB
    real colvector perm, R1, R2, th1, du1, b1, b2, bA, bB, bbarT, bbarN, dvec, qtmp
    real colvector ser, sevj, seom, pos
    real matrix X, E, Xi, Zi, Z, ci, Hs, Vs, H, V, Hinv, Om, OmCL, VJ, VJCL
    real matrix Si, Ph, Lam
    real rowvector mui, dg
    real scalar n, p, it, conv, i, j, r, pia, pic, ka, kc, hii, gii, sk, v
    real scalar abar, T2, N1, N2, gm, ith, convh, cnv, shT, shR, nt

    y = st_data(., yv, tousev)
    X = st_data(., tokens(xv), tousev)
    n = rows(y)
    p = cols(X)
    v = tau*(1 - tau)
    nt = N*T

    // ---------- S1-S2: full-panel fit, eq.(3) --------------------------
    th = .
    du = .
    conv = 0
    it = _xtq_fn(y, X, N, T, tw, tau, tol, maxit, th, du, conv)
    bfe = _xtq_slope(th, p)
    res = y - _xtq_Dmul(th, X, N, T, tw)
    qF = du :- (1 - tau)
    al = th[|1 \ N|]
    ga = J(T, 1, 0)
    if (tw == 1) {
        ga = 0 \ th[|N+1 \ N+T-1|]
        gm = mean(ga)
        ga = ga :- gm
        al = al :+ gm
    }

    // ---------- S3-S4: kernel estimates, eqs.(12)-(14) -----------------
    pia = hsc * T^(-1/5)
    pic = gsc * T^(-1/7)
    if (pia > 1) pia = 1
    if (pic > 1) pic = 1
    ka = ceil(pia*T)
    kc = ceil(pic*T)
    if (ka < 1) ka = 1
    if (kc < 1) kc = 1
    if (ka > T) ka = T
    if (kc > T) kc = T
    E = colshape(res, T)
    ai = J(N, 1, 0)
    hi = J(N, 1, 0)
    gi = J(N, 1, 0)
    ci = J(N, p, 0)
    Hs = J(p, p, 0)
    Vs = J(p, p, 0)
    Z = J(n, p, 0)
    for (i = 1; i <= N; i = i + 1) {
        ei = E[i, .]'
        aei = sort(abs(ei), 1)
        if (bwc == 1) {
            hii = bwval
            gii = bwval
        }
        else {
            hii = aei[ka]
            gii = aei[kc]
        }
        if (hii <= 0) {
            pos = select(aei, aei :> 0)
            hii = 1e-8
            if (rows(pos) > 0) hii = pos[1]
        }
        if (gii <= 0) {
            pos = select(aei, aei :> 0)
            gii = 1e-8
            if (rows(pos) > 0) gii = pos[1]
        }
        Xi = X[|(i-1)*T+1, 1 \ i*T, p|]
        k0 = _xtq_K0(ei :/ hii)
        sk = sum(k0)
        ai[i] = sk / (T*hii)
        mui = mean(Xi)
        if (sk > 0) mui = cross(k0, Xi) :/ sk
        Zi = Xi :- mui
        kd = _xtq_K0d(ei :/ gii)
        ci[i, .] = -cross(kd, Zi) :/ (T*gii*gii)
        Hs = Hs + cross(Zi, k0, Zi) :/ (T*hii)
        Vs = Vs + cross(Zi, Zi)
        Z[|(i-1)*T+1, 1 \ i*T, p|] = Zi
        hi[i] = hii
        gi[i] = gii
    }
    H = Hs :/ N
    V = Vs :/ nt
    H = (H + H') :/ 2
    Hinv = invsym(H)

    // ---------- S5: B-hat, D-hat, Omega-hat, eq.(15) -------------------
    Bv = -(v/2) :* (Hinv * (mean(ci :/ (ai:*ai)))')
    abar = mean(ai)
    cbar = mean(ci)'
    Dv = -(v/2) :* (Hinv * cbar) :/ (abar*abar)
    if (tw == 0) Dv = J(p, 1, 0)
    Om = v :* (Hinv * V * Hinv)

    // clustered-by-individual long-run version (Chiang-Wu eq. 18)
    Si = J(N, p, 0)
    for (j = 1; j <= p; j = j + 1) {
        Si[., j] = rowsum(colshape(Z[., j] :* qF, T))
    }
    Lam = cross(Si, Si) :/ nt
    OmCL = Hinv * Lam * Hinv

    // ---------- S6: analytic bias correction, eq.(16) ------------------
    babc = bfe - Bv :/ T - Dv :/ N

    // ---------- S7: split-panel jackknife, eq.(19) ---------------------
    T2 = T - T1
    idx1 = vec((J(N, 1, (1..T1)) :+ (0::N-1) :* T)')
    idx2 = vec((J(N, 1, (T1+1..T)) :+ (0::N-1) :* T)')
    ith = 0
    convh = 1
    th1 = .
    du1 = .
    cnv = 0
    ith = ith + _xtq_fn(y[idx1], X[idx1, .], N, T1, tw, tau, tol, maxit, th1, du1, cnv)
    convh = convh * cnv
    b1 = _xtq_slope(th1, p)
    qT = J(n, 1, 0)
    qT[idx1] = du1 :- (1 - tau)
    th1 = .
    du1 = .
    ith = ith + _xtq_fn(y[idx2], X[idx2, .], N, T2, tw, tau, tol, maxit, th1, du1, cnv)
    convh = convh * cnv
    b2 = _xtq_slope(th1, p)
    qT[idx2] = du1 :- (1 - tau)
    bbarT = (T1/T) :* b1 + (T2/T) :* b2
    shT = mean(abs(qT - qF) :> 1e-3)

    N1 = floor(N/2)
    N2 = N - N1
    bbarN = J(p, 1, 0)
    qR = J(n, 1, 0)
    shR = 0
    if (tw == 1) {
        for (r = 1; r <= nsplit; r = r + 1) {
            perm = order(runiform(N, 1), 1)
            R1 = sort(perm[|1 \ N1|], 1)
            R2 = sort(perm[|N1+1 \ N|], 1)
            idxA = vec((J(N1, 1, (1..T)) :+ (R1 :- 1) :* T)')
            idxB = vec((J(N2, 1, (1..T)) :+ (R2 :- 1) :* T)')
            th1 = .
            du1 = .
            ith = ith + _xtq_fn(y[idxA], X[idxA, .], N1, T, tw, tau, tol, maxit, th1, du1, cnv)
            convh = convh * cnv
            bA = _xtq_slope(th1, p)
            qtmp = J(n, 1, 0)
            qtmp[idxA] = du1 :- (1 - tau)
            th1 = .
            du1 = .
            ith = ith + _xtq_fn(y[idxB], X[idxB, .], N2, T, tw, tau, tol, maxit, th1, du1, cnv)
            convh = convh * cnv
            bB = _xtq_slope(th1, p)
            qtmp[idxB] = du1 :- (1 - tau)
            bbarN = bbarN + ((N1/N) :* bA + (N2/N) :* bB) :/ nsplit
            qR = qR + qtmp :/ nsplit
            shR = shR + mean(abs(qtmp - qF) :> 1e-3) / nsplit
        }
        bspj = 3 :* bfe - bbarT - bbarN
        dvec = 3 :* qF - qT - qR
    }
    else {
        bspj = 2 :* bfe - bbarT
        dvec = 2 :* qF - qT
    }

    // ---------- S8: V_J from the dual solutions (Theorem 4) -----------
    VJ = Hinv * cross(Z, dvec :* dvec, Z) * Hinv :/ (nt*nt)
    Ph = J(N, p, 0)
    for (j = 1; j <= p; j = j + 1) {
        Ph[., j] = rowsum(colshape(Z[., j] :* dvec, T))
    }
    VJCL = Hinv * cross(Ph, Ph) * Hinv :/ (nt*nt)

    seom = sqrt(diagonal(Om) :/ nt)
    sevj = sqrt(diagonal(VJ))
    ser = sevj :/ seom

    // ---------- write back --------------------------------------------
    st_matrix(pre + "bfe", bfe')
    st_matrix(pre + "babc", babc')
    st_matrix(pre + "bspj", bspj')
    st_matrix(pre + "Om", Om)
    st_matrix(pre + "OmCL", OmCL)
    st_matrix(pre + "VJ", VJ)
    st_matrix(pre + "VJCL", VJCL)
    st_matrix(pre + "B", Bv')
    st_matrix(pre + "D", Dv')
    st_matrix(pre + "H", H)
    st_matrix(pre + "Vh", V)
    st_matrix(pre + "ser", ser')
    st_matrix(pre + "bT1", b1')
    st_matrix(pre + "bT2", b2')
    st_matrix(pre + "bRN", bbarN')
    dg = (tau, it, conv*convh, ith, (shT + shR)/(1 + (tw == 1)), mean(hi), mean(gi), min(ai), abar, N1, nsplit)
    st_matrix(pre + "diag", dg)
    st_matrix(pre + "ai", ai)
    st_matrix(pre + "hi", hi)
    st_matrix(pre + "gi", gi)
    st_matrix(pre + "alpha", al)
    st_matrix(pre + "gamma", ga)

    if (resv != "") st_store(., resv, tousev, res)
    if (alv != "") st_store(., alv, tousev, al # J(T, 1, 1))
    if (gav != "") st_store(., gav, tousev, J(N, 1, ga))
}

end
