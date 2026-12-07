*! xtptcoint_estat 1.0.0  03dec2026
*! Postestimation statistics after xtptcoint causality and xtptcoint csardl
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
*   estat regimes     occupancy of the regimes by unit (both commands)
*   estat asymmetry   Wald tests that the two regimes are equal, equation by
*                     equation and jointly (causality; Li 2006, OHU Sec. 2.3)
*   estat halflife    half-life of a deviation from the long-run relation in
*                     each regime, ln(0.5)/ln(1 + ECT coefficient) (causality)

program define xtptcoint_estat, rclass
    version 14.0
    if (!inlist("`e(cmd)'", "xtptcoint_causality", "xtptcoint_csardl")) {
        di as err "estat after xtptcoint causality or xtptcoint csardl only"
        exit 301
    }
    gettoken sub rest : 0, parse(" ,")
    local sub = lower("`sub'")
    if ("`sub'" == "regimes" | "`sub'" == "regime") _xpe_regimes `rest'
    else if ("`sub'" == "asymmetry" | "`sub'" == "asym") _xpe_asym `rest'
    else if ("`sub'" == "halflife" | "`sub'" == "hl") _xpe_hl `rest'
    else {
        di as err "unknown estat subcommand {bf:`sub'}: regimes, asymmetry or halflife"
        exit 198
    }
    return add
end

// regime occupancy by unit
program define _xpe_regimes, rclass
    tempname M R
    if ("`e(cmd)'" == "xtptcoint_causality") {
        if ("`e(model)'" != "pstrvec") {
            di as txt "(linear PVECM: a single regime)"
            exit
        }
        matrix `M' = e(gs)
        local lab "G > 0.5"
    }
    else {
        matrix `M' = e(qdata)
        tempname S G
        matrix `S' = e(stats)
        matrix `G' = e(grid)
        local tl "`e(tests)'"
        local j = 1
        local ok : list posof "joint" in tl
        if (!`ok') {
            local ok : list posof "g1" in tl
            local j = cond(`ok', 2, 3)
        }
        local th = `G'[`S'[`j', 5], 1]
        local thq = `th'
        if ("`e(log)'" != "") local thq = ln(`th')
        local lab : di "q > " %6.3f `th'
        local lab = strtrim("`lab'")
    }
    preserve
    quietly {
        clear
        svmat double `M', name(c)
        if ("`e(cmd)'" == "xtptcoint_causality") gen double up = c4 > 0.5
        else gen double up = c3 > `thq'
        gen byte one = 1
        collapse (mean) share = up (sum) n = one, by(c1)
        replace share = 100 * share
        mkmat c1 share n, matrix(`R')
    }
    restore
    matrix colnames `R' = unit pct_upper obs
    di
    di as txt "{bf:Regime occupancy by unit} (upper regime: `lab')"
    di as txt "{hline 40}"
    di as txt %10s "Unit" %15s "% in upper" %15s "Obs."
    di as txt "{hline 40}"
    forvalues r = 1/`=rowsof(`R')' {
        di as res %10.0f `R'[`r', 1] %15.1f `R'[`r', 2] %15.0f `R'[`r', 3]
    }
    di as txt "{hline 40}"
    quietly {
        preserve
        clear
        svmat double `R', name(c)
        summarize c2
        local mn = r(mean)
        count if c2 == 0 | c2 == 100
        local nfix = r(N)
        restore
    }
    di as txt "Mean share in the upper regime: " as res %5.1f `mn' as txt "%. Units that never switch: " as res `nfix'
    return matrix regimes = `R'
    return scalar mean_upper = `mn'
    return scalar n_noswitch = `nfix'
end

// Wald tests of equal regimes (G-parts zero)
program define _xpe_asym, rclass
    if ("`e(cmd)'" != "xtptcoint_causality" | "`e(model)'" != "pstrvec") {
        di as err "estat asymmetry needs a PSTRVEC from xtptcoint causality"
        exit 301
    }
    local eqs "`e(eqnames)'"
    tempname T
    local ne : word count `eqs'
    matrix `T' = J(`ne' + 1, 6, .)
    di
    di as txt "{bf:Tests of equal adjustment in the two regimes} (H0: G-part = 0)"
    di as txt "{hline 72}"
    di as txt %-14s "Equation" %20s "ECT only" %8s "" %26s "All coefficients"
    di as txt %-14s "" %12s "chi2 (df)" %8s "p" %8s "" %12s "chi2 (df)" %8s "p"
    di as txt "{hline 72}"
    local r 0
    local all ""
    foreach q of local eqs {
        local ++r
        quietly test [`q']G_ect
        local c1 = r(chi2)
        local d1 = r(df)
        local p1 = r(p)
        local gl ""
        local cn : colfullnames e(b)
        foreach c of local cn {
            if (strpos("`c'", "`q':G_") == 1) local gl "`gl' [`q']`=substr("`c'", strlen("`q'") + 2, .)'"
        }
        quietly test `gl'
        local c2 = r(chi2)
        local d2 = r(df)
        local p2 = r(p)
        local all "`all' `gl'"
        matrix `T'[`r', 1] = (`c1', `d1', `p1', `c2', `d2', `p2')
        local s1 : di %7.2f `c1'
        local s2 : di %7.2f `c2'
        di as txt %-14s abbrev("`q'", 13) as res %12s "`s1' (`d1')" %8.4f `p1' %8s "" ///
            %12s "`s2' (`d2')" %8.4f `p2'
    }
    quietly test `all'
    matrix `T'[`ne' + 1, 4] = (r(chi2), r(df), r(p))
    local s2 : di %7.2f r(chi2)
    di as txt %-14s "All equations" %20s "" %8s "" %12s "`s2' (`r(df)')" as res %8.4f r(p)
    di as txt "{hline 72}"
    di as txt "Rejection: the adjustment (ECT) or the dynamics differ between the regimes."
    matrix rownames `T' = `eqs' all
    matrix colnames `T' = chi2_ect df_ect p_ect chi2_all df_all p_all
    return matrix asymmetry = `T'
end

// half-lives of the ECT in each regime
program define _xpe_hl, rclass
    if ("`e(cmd)'" != "xtptcoint_causality") {
        di as err "estat halflife needs xtptcoint causality"
        exit 301
    }
    local eqs "`e(eqnames)'"
    local nl = ("`e(model)'" == "pstrvec")
    tempname H
    local ne : word count `eqs'
    matrix `H' = J(`ne', 4, .)
    di
    di as txt "{bf:Speed of adjustment and half-life of a deviation} (periods)"
    di as txt "{hline 66}"
    if (`nl') di as txt %-14s "Equation" %13s "ECT reg. 1" %13s "half-life" %13s "ECT reg. 2" %13s "half-life"
    else di as txt %-14s "Equation" %13s "ECT" %13s "half-life"
    di as txt "{hline 66}"
    local r 0
    foreach q of local eqs {
        local ++r
        local b1 = _b[`q':ect]
        local h1 = .
        if (`b1' < 0 & `b1' > -1) local h1 = ln(0.5) / ln(1 + `b1')
        matrix `H'[`r', 1] = `b1'
        matrix `H'[`r', 2] = `h1'
        if (`nl') {
            local b2 = _b[`q':ect] + _b[`q':G_ect]
            local h2 = .
            if (`b2' < 0 & `b2' > -1) local h2 = ln(0.5) / ln(1 + `b2')
            matrix `H'[`r', 3] = `b2'
            matrix `H'[`r', 4] = `h2'
            di as txt %-14s abbrev("`q'", 13) as res %13.4f `b1' %13.2f `h1' %13.4f `b2' %13.2f `h2'
        }
        else di as txt %-14s abbrev("`q'", 13) as res %13.4f `b1' %13.2f `h1'
    }
    di as txt "{hline 66}"
    di as txt "Half-life = ln(0.5)/ln(1 + ECT coefficient); missing if the coefficient is"
    di as txt "not in (-1, 0), i.e. no error correction in that regime."
    matrix rownames `H' = `eqs'
    matrix colnames `H' = ect1 hl1 ect2 hl2
    return matrix halflife = `H'
end
