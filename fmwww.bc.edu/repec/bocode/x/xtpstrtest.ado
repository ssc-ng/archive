*! xtpstrtest 1.1.0  02dec2026
*! Specification tests for the PSTR model: homogeneity (linearity) tests,
*! transition-variable selection, the Terasvirta sequence for m,
*! pseudo-LRT (Colletaz and Hurlin 2006) and the Escribano and Jorda (1999)
*! choice between logistic and exponential transitions
*! Gonzalez, Terasvirta, van Dijk and Yang (2017), Sec. 3.1, eqs. (4)-(8)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtpstrtest, rclass sortpreserve
    version 14.0
    xtpstr_engine

    syntax varlist(min=2 numeric ts) [if] [in], THReshold(varlist numeric ts) ///
        [ REGime(varlist numeric ts) MAXm(integer 3) TIMEfe WB(integer 0) ///
          WCB(integer 0) SEED(string) Weights(string) SELect(string) noSEQuence ///
          EJ REGINTercept GRaph EXPort(string) WIDth(integer 3000) ]

    if (`maxm' < 1 | `maxm' > 3) {
        di as err "maxm() must be 1, 2 or 3"
        exit 198
    }
    if (`wb' < 0 | `wcb' < 0) {
        di as err "wb() and wcb() must be non-negative"
        exit 198
    }
    local wtype 1
    local wlab "Rademacher"
    if ("`weights'" != "") {
        if inlist("`weights'", "mammen", "Mammen") {
            local wtype 2
            local wlab "Mammen"
        }
        else if inlist("`weights'", "webb", "Webb") {
            local wtype 3
            local wlab "Webb"
        }
        else if !inlist("`weights'", "rademacher", "Rademacher") {
            di as err "weights() must be rademacher, mammen or webb"
            exit 198
        }
    }
    if ("`select'" == "") {
        local select "hac"
        if (`wcb' > 0) local select "wcb"
    }
    if !inlist("`select'", "std", "hac", "wb", "wcb") {
        di as err "select() must be std, hac, wb or wcb"
        exit 198
    }
    if ("`select'" == "wb" & `wb' == 0) {
        di as err "select(wb) requires wb(#)"
        exit 198
    }
    if ("`select'" == "wcb" & `wcb' == 0) {
        di as err "select(wcb) requires wcb(#)"
        exit 198
    }
    if ("`seed'" != "") set seed `seed'

    capture qui xtset
    local ivar "`r(panelvar)'"
    local tvar "`r(timevar)'"
    local tdelta = r(tdelta)
    if ("`ivar'" == "" | "`tvar'" == "") {
        di as err "data must be {bf:xtset} with a panel and a time variable"
        exit 459
    }
    if ("`tdelta'" == "" | "`tdelta'" == ".") local tdelta 1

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
    if ("`regintercept'" != "") {
        tempvar one
        qui gen double `one' = 1
        local zv "`zv' `one'"
    }
    tempvar Ti
    qui bysort `ivar': egen long `Ti' = total(`touse')
    qui replace `touse' = 0 if `Ti' < 2
    qui count if `touse'
    if (r(N) == 0) error 2000
    sort `ivar' `tvar'
    local tfe = ("`timefe'" != "")
    local doej = ("`ej'" != "")

    if (`wb' + `wcb' > 0) di as txt "Bootstrapping (`wlab' weights) ..."
    xtpstr_engine _pst_lintest("`yv'", "`xv'", "`zv'", "`qv'", "`ivar'", "`tvar'", ///
        "`touse'", `tfe', `tdelta', `maxm', `wb', `wcb', `wtype', `doej')
    local nobs = __pst_n
    local ngr = __pst_N
    capture scalar drop __pst_n __pst_N

    local kz : word count `regime'
    if ("`regintercept'" != "") local kz = `kz' + 1
    local nq : word count `threshold'
    di
    di as txt "PSTR specification tests (Gonzalez, Terasvirta, van Dijk and Yang 2017)"
    di as txt "H0: homogeneous (linear) panel model   H1: PSTR in the candidate q"
    di as txt "Observations = " as res `nobs' as txt "   Groups = " as res `ngr' ///
        as txt "   switching regressors k = " as res `kz'
    if ("`regintercept'" != "") di as txt "Switching intercept included in z (Fouquau, Hurlin and Rabaud 2008)."
    if ("`timefe'" != "") di as txt "Time effects included as period dummies."
    di as txt "Order of the Taylor expansion (auxiliary regression (4)): m = 1, ..., `maxm'"

    local cn "LM_chi2 p_chi2 LM_F p_F HAC_chi2 p_HAC_chi2 HAC_F p_HAC_F df1 df2 p_WB p_WCB LRT p_LRT"
    tempname S
    matrix `S' = J(`nq', 5, .)
    local col = 2
    if ("`select'" == "std") local col = 4
    if ("`select'" == "hac") local col = 6
    if ("`select'" == "wb") local col = 11
    if ("`select'" == "wcb") local col = 12

    tempname PG
    matrix `PG' = J(`nq' * `maxm', 5, .)
    local bestq ""
    local bestp = 2
    local beststat = -1
    forvalues j = 1/`nq' {
        local qn : word `j' of `threshold'
        tempname L Q
        matrix `L' = __pst_lin`j'
        matrix `Q' = __pst_seq`j'
        capture matrix drop __pst_lin`j' __pst_seq`j'
        local rn ""
        forvalues mm = 1/`maxm' {
            local rn "`rn' m`mm'"
        }
        matrix colnames `L' = `cn'
        matrix rownames `L' = `rn'
        matrix colnames `Q' = `cn'
        matrix rownames `Q' = `rn'

        di
        di as txt "Candidate transition variable: " as res "`qn'"
        di as txt "{hline 6}{c TT}{hline 72}"
        di as txt "   m  {c |}   LM_chi2   p-value      LM_F   p-value   HAC_chi2   p-value" ///
            "   p-WB   p-WCB"
        di as txt "{hline 6}{c +}{hline 72}"
        forvalues mm = 1/`maxm' {
            di as txt %5.0f `mm' " {c |}" as res %10.3f `L'[`mm', 1] %10.4f `L'[`mm', 2] ///
                %10.3f `L'[`mm', 3] %10.4f `L'[`mm', 4] %11.3f `L'[`mm', 5] %10.4f `L'[`mm', 6] ///
                %7.3f `L'[`mm', 11] %8.3f `L'[`mm', 12]
        }
        di as txt "{hline 6}{c BT}{hline 72}"
        di as txt "HAC F: " _c
        forvalues mm = 1/`maxm' {
            di as txt "m=`mm' F = " as res %7.3f `L'[`mm', 7] as txt " (p = " as res %6.4f `L'[`mm', 8] as txt ")  " _c
        }
        di
        di as txt "Pseudo-LRT (Colletaz-Hurlin): " _c
        forvalues mm = 1/`maxm' {
            di as txt "m=`mm' LRT = " as res %8.3f `L'[`mm', 13] as txt " (p = " as res %6.4f `L'[`mm', 14] as txt ")  " _c
        }
        di

        * Terasvirta (1994) sequence for m
        local msel 1
        if ("`sequence'" == "" & `maxm' == 3) {
            di as txt "Sequence for the order of the transition function (Terasvirta 1994):"
            di as txt "  H0_3: beta3 = 0             " as res %10.3f `Q'[3, 1] as txt "  p = " as res %6.4f `Q'[3, `col']
            di as txt "  H0_2: beta2 = 0 | beta3 = 0 " as res %10.3f `Q'[2, 1] as txt "  p = " as res %6.4f `Q'[2, `col']
            di as txt "  H0_1: beta1 = 0 | beta2 = beta3 = 0" as res %3s "" %10.3f `Q'[1, 1] ///
                as txt "  p = " as res %6.4f `Q'[1, `col']
            local p1 = `Q'[1, `col']
            local p2 = `Q'[2, `col']
            local p3 = `Q'[3, `col']
            if (`p2' < `p1' & `p2' < `p3') local msel 2
            di as txt "  Selected (strongest rejection of H0_2 => m = 2, else m = 1): " as res "m = `msel'"
        }
        local ejsel = .
        if (`doej') {
            tempname EJ
            matrix `EJ' = __pst_ej`j'
            capture matrix drop __pst_ej`j'
            matrix colnames `EJ' = `cn'
            matrix rownames `EJ' = NL4 FL FE
            di as txt "Escribano and Jorda (1999): logistic (LSTR) or exponential (ESTR) transition"
            di as txt "  NL4: all terms q, q^2, q^3, q^4     " as res %10.3f `EJ'[1, 1] as txt "  p = " as res %6.4f `EJ'[1, `col']
            di as txt "  FL : q, q^3 | q^2, q^4 (LSTR)      " as res %10.3f `EJ'[2, 1] as txt "  p = " as res %6.4f `EJ'[2, `col']
            di as txt "  FE : q^2, q^4 | q, q^3 (ESTR)      " as res %10.3f `EJ'[3, 1] as txt "  p = " as res %6.4f `EJ'[3, `col']
            local ejsel 1
            local ejlab "logistic"
            * smaller p-value wins; equal p-values (both 0 in double precision):
            * larger statistic (same degrees of freedom)
            local ejst = 5
            if (`col' == 2 | `col' == 4) local ejst = 1
            local pfe = `EJ'[3, `col']
            local pfl = `EJ'[2, `col']
            local efe = (`pfe' < `pfl')
            if (`pfe' == `pfl') local efe = (`EJ'[3, `ejst'] > `EJ'[2, `ejst'])
            if (`efe') {
                local ejsel 2
                local ejlab "exponential"
            }
            di as txt "  Smallest p-value of FL and FE => " as res "`ejlab'" as txt " transition"
            local qtag0 = strtoname("`qn'")
            return matrix ej_`qtag0' = `EJ'
        }
        forvalues mm = 1/`maxm' {
            local rr = (`j' - 1) * `maxm' + `mm'
            matrix `PG'[`rr', 1] = `j'
            matrix `PG'[`rr', 2] = `mm'
            matrix `PG'[`rr', 3] = `L'[`mm', 4]
            matrix `PG'[`rr', 4] = `L'[`mm', 8]
            matrix `PG'[`rr', 5] = `L'[`mm', `col']
        }
        matrix `S'[`j', 1] = `L'[1, 1]
        matrix `S'[`j', 2] = `L'[1, `col']
        matrix `S'[`j', 3] = `msel'
        matrix `S'[`j', 4] = `L'[`maxm', `col']
        matrix `S'[`j', 5] = `ejsel'
        local pj = `L'[1, `col']
        local sj = `L'[1, 5]
        if (`pj' < `bestp' | (`pj' == `bestp' & `sj' > `beststat')) {
            local bestp = `pj'
            local beststat = `sj'
            local bestq "`qn'"
            local bestm = `msel'
        }
        local qtag = strtoname("`qn'")
        return matrix lin_`qtag' = `L'
        return matrix seq_`qtag' = `Q'
    }

    matrix colnames `S' = LM_chi2_m1 p_select_m1 m_selected p_select_maxm ej_form
    local rn ""
    foreach qn of local threshold {
        local rn "`rn' `=strtoname("`qn'")'"
    }
    matrix rownames `S' = `rn'
    di
    di as txt "Selection criterion: p-values of the " as res "`select'" as txt " version" ///
        " (smallest p-value, ties broken by the HAC statistic)."
    di as txt "Recommended transition variable: " as res "`bestq'" as txt "   order m = " as res "`bestm'"
    if ("`graph'" != "" | "`export'" != "") {
        preserve
        qui drop _all
        qui svmat double `PG', name(pg)
        foreach k in 3 4 5 {
            qui replace pg`k' = max(pg`k', 1e-16) if pg`k' < .
            qui gen double lp`k' = -log10(pg`k')
        }
        local vl ""
        forvalues j = 1/`nq' {
            local qn : word `j' of `threshold'
            local vl `"`vl' `j' "`qn'""'
        }
        local third ""
        local leg3 ""
        if inlist("`select'", "wb", "wcb") {
            local third "(scatter lp5 xpos, msymbol(T) mcolor(dkgreen) msize(medium))"
            local leg3 `"3 "`select' bootstrap""'
        }
        qui gen double xpos = pg1 + (pg2 - (`maxm' + 1) / 2) * 0.22
        local l05 = -log10(0.05)
        local l01 = -log10(0.01)
        twoway (scatter lp3 xpos, msymbol(O) mcolor(navy) msize(medium)) ///
            (scatter lp4 xpos, msymbol(D) mcolor(maroon) msize(medium)) ///
            `third', ///
            yline(`l05', lcolor(gs8) lpattern(dash)) yline(`l01', lcolor(gs8) lpattern(shortdash)) ///
            xlabel(`vl', labsize(small) noticks) xscale(range(0.5 `=`nq' + 0.5')) ylabel(, angle(0) labsize(small) nogrid) ///
            xtitle("candidate transition variable (m = 1, ..., `maxm' from left to right)") ///
            ytitle("-log{sub:10}(p-value)") ///
            legend(order(1 "LM F" 2 "HAC F" `leg3') pos(6) rows(1) size(small) region(lcolor(white))) ///
            graphregion(color(white)) plotregion(lcolor(gs12)) ///
            title("PSTR homogeneity tests", size(medium)) ///
            note("Dashed: 5%; short-dashed: 1%. Higher = stronger rejection of homogeneity; p-values below 1e-16 are drawn at 16.", size(vsmall)) ///
            name(xtpstrtest, replace)
        restore
        if ("`export'" != "") {
            local ext = lower(substr("`export'", strrpos("`export'", ".") + 1, .))
            if inlist("`ext'", "png", "tif") graph export "`export'", replace name(xtpstrtest) width(`width')
            else graph export "`export'", replace name(xtpstrtest)
        }
    }
    return matrix summary = `S'
    return scalar N = `nobs'
    return scalar N_g = `ngr'
    return scalar maxm = `maxm'
    return scalar wb = `wb'
    return scalar wcb = `wcb'
    return local selected_q "`bestq'"
    return scalar selected_m = `bestm'
    return local select "`select'"
    return local weights "`wlab'"
    return local cmd "xtpstrtest"
end
