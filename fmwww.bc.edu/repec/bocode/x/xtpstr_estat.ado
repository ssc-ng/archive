*! xtpstr_estat 1.1.0  02dec2026
*! Postestimation tests and summaries after xtpstr
*!   estat constancy   parameter constancy (TV-PSTR alternative), eq. (15)
*!   estat remaining   no remaining heterogeneity (additive PSTR), eq. (17);
*!                     applied sequentially it selects the number of transitions
*!   estat homtrans    common transition function across the switching regressors
*!                     (Demetrescu, Leppin and Reitz 2021, eq. 9)
*!   estat serial      first-order serial correlation of the errors
*!   estat csd         Pesaran CD test of cross-sectional dependence of the residuals
*!   estat transition  distribution of g(q) by period (Table 10 of the paper)
*!   estat elasticity  effective coefficients beta0 + sum_j beta_j g_j(q)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtpstr_estat, rclass
    version 14.0
    if ("`e(cmd)'" != "xtpstr") {
        di as err "last estimates not found; run {bf:xtpstr} first"
        exit 301
    }
    gettoken sub rest : 0, parse(" ,")
    local sub = lower("`sub'")
    if ("`sub'" == substr("constancy", 1, max(4, length("`sub'")))) {
        _xtpstr_evaltest 1 `rest'
    }
    else if ("`sub'" == substr("remaining", 1, max(3, length("`sub'")))) {
        _xtpstr_evaltest 2 `rest'
    }
    else if ("`sub'" == substr("homtrans", 1, max(4, length("`sub'")))) {
        _xtpstr_evaltest 3 `rest'
    }
    else if ("`sub'" == substr("serial", 1, max(3, length("`sub'")))) {
        _xtpstr_evaltest 4 `rest'
    }
    else if ("`sub'" == "csd" | "`sub'" == "cd") {
        _xtpstr_evaltest 5 `rest'
    }
    else if ("`sub'" == substr("transition", 1, max(5, length("`sub'")))) {
        _xtpstr_transition `rest'
    }
    else if ("`sub'" == substr("elasticity", 1, max(4, length("`sub'")))) {
        _xtpstr_elasticity `rest'
    }
    else {
        di as err "estat `sub' not available after xtpstr;"
        di as err "use constancy, remaining, homtrans, serial, csd, transition or elasticity"
        exit 321
    }
    return add
end

* which: 1 constancy, 2 remaining, 3 homtrans, 4 serial, 5 csd
program define _xtpstr_evaltest, rclass sortpreserve
    gettoken which 0 : 0
    syntax [, Order(integer 1) Q(varname numeric ts) WB(integer 0) WCB(integer 0) ///
        SEED(string) Weights(string) RCOMPat ITERate(integer 50)]
    xtpstr_engine
    if (`order' < 1 | `order' > 3) {
        di as err "order() must be 1, 2 or 3"
        exit 198
    }
    if (`wb' < 0 | `wcb' < 0) {
        di as err "wb() and wcb() must be non-negative"
        exit 198
    }
    local wtype 1
    local wlab "Rademacher"
    if inlist("`weights'", "mammen", "Mammen") {
        local wtype 2
        local wlab "Mammen"
    }
    if inlist("`weights'", "webb", "Webb") {
        local wtype 3
        local wlab "Webb"
    }
    if ("`seed'" != "") set seed `seed'
    local r = e(r)
    if (`r' == .) local r 1
    local ft = e(ft)
    if (`ft' == .) local ft 1
    local m = e(m)
    local rc = ("`rcompat'" != "")
    if (`rc' & (`r' > 1 | `ft' == 2)) {
        di as err "rcompat is available only for one logistic transition (as in R PSTR)"
        exit 198
    }
    if (`which' >= 3 & `rc') {
        di as err "rcompat is only available for estat constancy and estat remaining"
        exit 198
    }
    if (`which' >= 4 & `wb' + `wcb' > 0) {
        di as err "wb() and wcb() are not available for estat serial and estat csd"
        exit 198
    }

    tempvar touse
    qui gen byte `touse' = e(sample)
    local depvar "`e(depvar)'"
    local indep "`e(indepvars)'"
    local regime "`e(regime)'"
    local qlist "`e(qlist)'"
    if ("`qlist'" == "") local qlist "`e(threshold)'"
    local ivar "`e(ivar)'"
    local tvar "`e(tvar)'"
    local tdelta "`e(tdelta)'"
    local tfe = ("`e(timefe)'" != "")
    tsrevar `depvar'
    local yv "`r(varlist)'"
    tsrevar `indep'
    local xv "`r(varlist)'"
    tsrevar `regime'
    local zv "`r(varlist)'"
    if ("`e(regintercept)'" != "") {
        tempvar one
        qui gen double `one' = 1
        local zv "`zv' `one'"
    }
    local kz : word count `zv'
    local qv ""
    foreach qq of local qlist {
        tsrevar `qq'
        local qv "`qv' `r(varlist)'"
    }
    local qv = trim("`qv'")
    local q2v "`qv'"
    if (`which' == 2) {
        if ("`q'" == "") {
            local q : word 1 of `qlist'
        }
        tsrevar `q'
        local q2v "`r(varlist)'"
        qui count if `touse' & missing(`q2v')
        if (r(N) > 0) {
            di as err "`q' has missing values in the estimation sample"
            exit 416
        }
    }
    if (`which' == 3 & `kz' < 2) {
        di as err "estat homtrans needs at least two switching regressors"
        exit 198
    }
    sort `ivar' `tvar'
    local kxreg : word count `indep'
    tempname th
    matrix `th' = e(b)

    * ---------------------------------------------------------------- serial
    if (`which' == 4) {
        xtpstr_engine _pst_serial("`yv'", "`xv'", "`zv'", "`qv'", "`ivar'", "`tvar'", ///
            "`touse'", `tfe', `tdelta', st_matrix("`th'"), `m', `r', `ft')
        tempname S
        matrix `S' = __pst_serial
        capture matrix drop __pst_serial
        matrix colnames `S' = rho se F df1 df2 p
        di
        di as txt "Test of serial correlation in the PSTR errors"
        di as txt "First-differenced residuals regressed on their lag and the differenced gradient"
        di as txt "(Wooldridge 2002, Chapter 10; Eitrheim and Terasvirta 1996)"
        di as txt "H0: no first-order serial correlation in u_it   <=>   coefficient = -0.5"
        di as txt "{hline 60}"
        di as txt "  coefficient on lagged d.residual = " as res %9.4f `S'[1, 1] ///
            as txt "   (s.e. " as res %7.4f `S'[1, 2] as txt ")"
        di as txt "  F(" as res `S'[1, 4] as txt ", " as res `S'[1, 5] as txt ") = " ///
            as res %9.3f `S'[1, 3] as txt "      Prob > F = " as res %6.4f `S'[1, 6]
        di as txt "{hline 60}"
        di as txt "Cluster-robust by `ivar'. A coefficient near 0 points to a random walk in u_it."
        return scalar rho = `S'[1, 1]
        return scalar F = `S'[1, 3]
        return scalar df_r = `S'[1, 5]
        return scalar p = `S'[1, 6]
        return matrix results = `S'
        return local test "serial"
        exit
    }
    * ---------------------------------------------------------------- csd
    if (`which' == 5) {
        xtpstr_engine _pst_cd("`yv'", "`xv'", "`zv'", "`qv'", "`ivar'", "`tvar'", ///
            "`touse'", `tfe', `tdelta', st_matrix("`th'"), `m', `r', `ft')
        tempname S
        matrix `S' = __pst_cd
        capture matrix drop __pst_cd
        matrix colnames `S' = CD p mean_rho mean_abs_rho pairs
        di
        di as txt "Pesaran (2004, 2015) CD test on the PSTR residuals"
        di as txt "H0: residuals are cross-sectionally independent (weakly dependent)"
        di as txt "{hline 60}"
        di as txt "  CD = " as res %9.3f `S'[1, 1] as txt "      p-value = " as res %6.4f `S'[1, 2]
        di as txt "  mean correlation = " as res %7.4f `S'[1, 3] ///
            as txt "   mean |correlation| = " as res %7.4f `S'[1, 4]
        di as txt "  pairs used = " as res %9.0f `S'[1, 5] as txt " (pairwise common periods, at least 3)"
        di as txt "{hline 60}"
        if ("`e(timefe)'" == "") di as txt "Note: refitting with option timefe often removes common shocks."
        return scalar CD = `S'[1, 1]
        return scalar p = `S'[1, 2]
        return matrix results = `S'
        return local test "csd"
        exit
    }

    if (`wb' + `wcb' > 0) di as txt "Bootstrapping with re-estimation of the PSTR (`wlab' weights) ..."
    local cn "LM_chi2 p_chi2 LM_F p_F HAC_chi2 p_HAC_chi2 HAC_F p_HAC_F df1 df2 p_WB p_WCB LRT p_LRT"
    tempname R
    if (`which' == 3) {
        xtpstr_engine _pst_homtrans("`yv'", "`xv'", "`zv'", "`qv'", "`ivar'", "`tvar'", ///
            "`touse'", `tfe', `tdelta', st_matrix("`th'"), `m', `r', `ft', ///
            `wb', `wcb', `wtype', `iterate')
        local order 1
    }
    else {
        xtpstr_engine _pst_evaltest("`yv'", "`xv'", "`zv'", "`qv'", "`q2v'", "`ivar'", "`tvar'", ///
            "`touse'", `tfe', `tdelta', st_matrix("`th'"), `m', `r', `ft', `which', `order', `rc', ///
            `kxreg', `wb', `wcb', `wtype', `iterate')
    }
    matrix `R' = __pst_eval
    capture matrix drop __pst_eval
    capture scalar drop __pst_n __pst_N
    matrix colnames `R' = `cn'
    local rn ""
    forvalues k = 1/`order' {
        local rn "`rn' order`k'"
    }
    if (`which' == 3) local rn "common"
    matrix rownames `R' = `rn'

    di
    if (`which' == 1) {
        di as txt "Test of parameter constancy (Gonzalez et al. 2017, eq. 15)"
        di as txt "H0: constant parameters   H1: parameters change smoothly in t/T (TV-PSTR)"
    }
    else if (`which' == 2) {
        di as txt "Test of no remaining heterogeneity (Gonzalez et al. 2017, eq. 17)"
        di as txt "H0: `r' transition(s)   H1: additive PSTR with transition `=`r' + 1' in " as res "`q'"
    }
    else {
        di as txt "Test of a common transition function across the switching regressors"
        di as txt "(Demetrescu, Leppin and Reitz 2021, eq. 9; panel version)"
        di as txt "H0: all regressors switch with the same (gamma, c)"
        di as txt "H1: regressor-specific (gamma_k, c_k)"
    }
    if (`rc') di as txt "(R PSTR 2.0.0 compatible construction of V and W)"
    di as txt "{hline 6}{c TT}{hline 74}"
    di as txt " order{c |}   LM_chi2   p-value      LM_F   p-value   HAC_chi2   p-value" ///
        "   p-WB  p-WCB"
    di as txt "{hline 6}{c +}{hline 74}"
    forvalues k = 1/`order' {
        di as txt %5.0f `k' " {c |}" as res %10.3f `R'[`k', 1] %10.4f `R'[`k', 2] ///
            %10.3f `R'[`k', 3] %10.4f `R'[`k', 4] %11.3f `R'[`k', 5] %10.4f `R'[`k', 6] ///
            %7.3f `R'[`k', 11] %7.3f `R'[`k', 12]
    }
    di as txt "{hline 6}{c BT}{hline 74}"
    di as txt "F versions: df1 = " as res `R'[`order', 9] as txt ", df2 = " as res `R'[`order', 10] ///
        as txt ".  Pseudo-LRT (order `order') = " as res %8.3f `R'[`order', 13] ///
        as txt " (p = " as res %6.4f `R'[`order', 14] as txt ")."
    di as txt "WB/WCB: wild / wild cluster bootstrap of LM_chi2 (" as res "`wb'" as txt "/" ///
        as res "`wcb'" as txt " replications)."
    if (`which' == 2) {
        di as txt "Sequential choice of r: stop at the first r for which this test does not reject at"
        di as txt "level tau{c 94}r alpha; otherwise refit with transitions(`=`r' + 1'). xtpstr, transitions(auto) automates it."
    }
    return matrix results = `R'
    return scalar wb = `wb'
    return scalar wcb = `wcb'
    local tn "constancy"
    if (`which' == 2) local tn "remaining"
    if (`which' == 3) local tn "homtrans"
    return local test "`tn'"
    return local q "`q'"
end

program define _xtpstr_transition, rclass sortpreserve
    syntax [, GENerate(name) TRANSition(integer 1)]
    local r = e(r)
    if (`r' == .) local r 1
    if (`transition' < 1 | `transition' > `r') {
        di as err "transition() must be between 1 and `r'"
        exit 198
    }
    tempvar g s es
    qui gen byte `es' = e(sample)
    qui predict double `g' if e(sample), g transition(`transition')
    _xtpstr_gexp `transition'
    local qn "`r(q)'"
    local tvar "`e(tvar)'"
    local ivar "`e(ivar)'"
    di
    di as txt "Transition function g`transition'(" as res "`qn'" as txt "; gamma, c) by period"
    di as txt "{hline 10}{c TT}{hline 63}"
    di as txt %9s "`tvar'" " {c |}   share g>0.5       mean     p25   median      p75   N"
    di as txt "{hline 10}{c +}{hline 63}"
    qui levelsof `tvar' if e(sample), local(levs)
    tempname T
    local nl : word count `levs'
    matrix `T' = J(`nl' + 1, 6, .)
    local r = 0
    foreach l of local levs {
        local ++r
        qui summarize `g' if e(sample) & `tvar' == `l', detail
        local mn = r(mean)
        local p25 = r(p25)
        local p50 = r(p50)
        local p75 = r(p75)
        local nn = r(N)
        qui count if e(sample) & `tvar' == `l' & `g' > 0.5
        local sh = r(N) / `nn'
        matrix `T'[`r', 1] = `l'
        matrix `T'[`r', 2] = `sh'
        matrix `T'[`r', 3] = `mn'
        matrix `T'[`r', 4] = `p25'
        matrix `T'[`r', 5] = `p50'
        matrix `T'[`r', 6] = `p75'
        di as txt %9.0g `l' " {c |}" as res %13.3f `sh' %11.3f `mn' %8.3f `p25' %9.3f `p50' %9.3f `p75' %6.0f `nn'
    }
    qui summarize `g' if e(sample), detail
    local mn = r(mean)
    local p25 = r(p25)
    local p50 = r(p50)
    local p75 = r(p75)
    local nn = r(N)
    qui count if e(sample) & `g' > 0.5
    local sh = r(N) / `nn'
    matrix `T'[`nl' + 1, 2] = `sh'
    matrix `T'[`nl' + 1, 3] = `mn'
    matrix `T'[`nl' + 1, 4] = `p25'
    matrix `T'[`nl' + 1, 5] = `p50'
    matrix `T'[`nl' + 1, 6] = `p75'
    di as txt "{hline 10}{c +}{hline 63}"
    di as txt %9s "All" " {c |}" as res %13.3f `sh' %11.3f `mn' %8.3f `p25' %9.3f `p50' %9.3f `p75' %6.0f `nn'
    di as txt "{hline 10}{c BT}{hline 63}"
    * within-unit variation of g
    tempvar dg gmax gmin rng
    qui bysort `ivar' (`tvar'): gen double `dg' = abs(`g' - `g'[_n - 1]) if `es' & `es'[_n - 1] == 1 & _n > 1
    qui bysort `ivar': egen double `gmax' = max(`g') if e(sample)
    qui bysort `ivar': egen double `gmin' = min(`g') if e(sample)
    qui gen double `rng' = `gmax' - `gmin'
    qui summarize `dg'
    local mdg = r(mean)
    qui egen byte `s' = tag(`ivar') if e(sample)
    qui summarize `rng' if `s' == 1
    local mrng = r(mean)
    qui count if `s' == 1 & `rng' > 0.75
    local n75 = r(N)
    qui count if `s' == 1
    local ng = r(N)
    di as txt "Mean |change| of g from one period to the next: " as res %6.3f `mdg'
    di as txt "Mean (max - min) of g within a unit: " as res %6.3f `mrng' ///
        as txt ";  units with max - min > 0.75: " as res `n75' as txt " of " as res `ng'
    matrix colnames `T' = period share_upper mean p25 median p75
    return matrix bytime = `T'
    return scalar mean_abs_change = `mdg'
    return scalar mean_range = `mrng'
    return scalar n_range75 = `n75'
    if ("`generate'" != "") {
        qui gen double `generate' = `g'
        label variable `generate' "PSTR transition function g`transition'(`qn')"
    }
end


program define _xtpstr_elasticity, rclass
    syntax [, GENerate(name)]
    local r = e(r)
    if (`r' == .) local r 1
    di
    if (`r' == 1) di as txt "Effective coefficients beta0 + beta1 g(q_it) over the estimation sample"
    else di as txt "Effective coefficients beta0 + sum_j beta_j g_j(q_jit) over the estimation sample"
    di as txt "{hline 13}{c TT}{hline 66}"
    di as txt %12s "variable" " {c |}  g = 0     g = 1      mean       sd      p10      p50      p90"
    di as txt "{hline 13}{c +}{hline 66}"
    local nz : word count `e(regime)'
    tempname E
    matrix `E' = J(`nz', 7, .)
    local k = 0
    foreach v in `e(regime)' {
        local ++k
        local b0 = 0
        capture local b0 = _b[Linear:`v']
        local b1 = 0
        forvalues j = 1/`r' {
            local sfx ""
            if (`j' > 1) local sfx "`j'"
            local b1 = `b1' + _b[Nonlinear`sfx':`v']
        }
        tempvar ef
        qui predict double `ef' if e(sample), coef(`v')
        qui summarize `ef', detail
        matrix `E'[`k', 1] = `b0'
        matrix `E'[`k', 2] = `b0' + `b1'
        matrix `E'[`k', 3] = r(mean)
        matrix `E'[`k', 4] = r(sd)
        matrix `E'[`k', 5] = r(p10)
        matrix `E'[`k', 6] = r(p50)
        matrix `E'[`k', 7] = r(p90)
        di as txt %12s abbrev("`v'", 12) " {c |}" as res %8.4f `E'[`k', 1] %10.4f `E'[`k', 2] ///
            %10.4f `E'[`k', 3] %9.4f `E'[`k', 4] %9.4f `E'[`k', 5] %9.4f `E'[`k', 6] %9.4f `E'[`k', 7]
        if ("`generate'" != "") {
            local nm = strtoname("`generate'`=strtoname("`v'")'")
            qui gen double `nm' = `ef'
            label variable `nm' "PSTR effective coefficient on `v'"
        }
    }
    di as txt "{hline 13}{c BT}{hline 66}"
    if (`r' > 1) di as txt "g = 0 / g = 1: all `r' transition functions at 0 / at 1."
    local rn ""
    foreach v in `e(regime)' {
        local rn "`rn' `=strtoname("`v'")'"
    }
    matrix rownames `E' = `rn'
    matrix colnames `E' = g0 g1 mean sd p10 p50 p90
    return matrix effective = `E'
end
