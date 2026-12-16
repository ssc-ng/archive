*! lpfrontierplot 1.0.0  15dec2026
*! Journal-style graphs after the lpfrontier commands (lpgmm, lpavg, xtlpcd)
*! Author: Dr Merwan Roudane -- merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* lpfrontierplot [types] [, name() title() export() scheme()]
*   after lpgmm : irf (GMM vs LALP bands)  ratio (CI length LALP/GMM)  all
*   after lpavg : irf (averaged IRF, LP, VAR)  weights (w by rule)  all
*   after xtlpcd: irf (first estimator, CI band)  compare (all estimators)  all

program define lpfrontierplot
    version 15.0
    syntax [anything] [, NAME(string) TItle(string) EXPort(string) ]

    local cmd "`e(cmd)'"
    if ("`cmd'" == "") {
        di as err "lpfrontierplot needs results from lpgmm, lpavg, lpdr, xtlpcd or xtmrlp in memory"
        exit 301
    }
    if (!inlist("`cmd'", "lpgmm", "lpavg", "lpdr", "xtlpcd", "xtmrlp")) {
        di as err "lpfrontierplot: last estimates are from `cmd', not an lpfrontier command"
        exit 301
    }
    local types `anything'
    if ("`types'" == "") local types "irf"
    if ("`types'" == "all") {
        if ("`cmd'" == "lpgmm") local types "irf ratio"
        if ("`cmd'" == "lpavg") local types "irf weights"
        if ("`cmd'" == "xtlpcd") local types "irf compare"
        if ("`cmd'" == "xtmrlp") local types "irf"
        if ("`cmd'" == "lpdr") {
            local types "irf"
            if ("`e(state)'" != "") local types "irf irf0"
        }
    }
    local valid "irf ratio"
    if ("`cmd'" == "lpavg") local valid "irf weights"
    if ("`cmd'" == "xtlpcd") local valid "irf compare"
    if ("`cmd'" == "xtmrlp") local valid "irf"
    if ("`cmd'" == "lpdr") {
        local valid "irf"
        if ("`e(state)'" != "") local valid "irf irf0"
    }
    foreach t of local types {
        local ok : list t in valid
        if (!`ok') {
            di as err "plot type `t' not available after `cmd'; choose from: `valid' all"
            exit 198
        }
    }
    if ("`name'" == "") local name "lpf"
    local ntypes : word count `types'

    // everything the graphs need is read before preserve/clear
    tempname M CP M0
    matrix `M' = e(irf)
    local stv "`e(state)'"
    local dlt = e(delta)
    local dolp = e(lp)
    if ("`cmd'" == "lpdr" & "`stv'" != "") matrix `M0' = e(irf0)
    local est ""
    if ("`cmd'" == "xtlpcd") {
        matrix `CP' = e(compare)
        local est "`e(estimators)'"
        local vcel "`e(vce)'"
    }
    local resp "`e(response)'"
    local imp "`e(impulse)'"
    local lev = e(level)
    local z = invnormal(1 - (1 - `lev' / 100) / 2)
    local reps = e(reps)
    local cireps = 0
    if ("`cmd'" == "lpavg") {
        local cireps = e(cireps)
        local cb = e(col_b)
        local cs = e(col_se)
        local rule "`e(rule)'"
    }

    local gopt graphregion(color(white)) plotregion(color(white)) ///
        xtitle("Horizon", size(medsmall)) yline(0, lcolor(gs11) lwidth(thin)) yscale(range(0)) ///
        ylabel(, angle(horizontal) labsize(small) nogrid) xlabel(, labsize(small) nogrid)
    local lgopt region(lcolor(white)) size(small) cols(2) position(6) symxsize(*.7)

    preserve
    quietly {
        clear
        svmat double `M', names(col)
        if ("`cmd'" == "xtlpcd") svmat double `CP', name(cp)
        if ("`cmd'" == "lpdr" & "`stv'" != "") svmat double `M0', name(s0)
    }

    local glist
    foreach t of local types {
        local gn "`name'"
        if (`ntypes' > 1) local gn "`name'_`t'"
        local glist `glist' `gn'

        if ("`cmd'" == "lpgmm" & "`t'" == "irf") {
            quietly {
                gen double glo = lo_gmm
                gen double ghi = hi_gmm
                gen double olo = lo_lalp
                gen double ohi = hi_lalp
                if (`reps' > 0) {
                    replace glo = blo_gmm
                    replace ghi = bhi_gmm
                    replace olo = blo_lalp
                    replace ohi = bhi_lalp
                }
            }
            local cil "`lev'% CI, normal"
            if (`reps' > 0) local cil "`lev'% CI, bootstrap percentile-t"
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "Response of `resp' to `imp'"
            twoway (rarea glo ghi h, color(navy%22) lwidth(none)) ///
                (line olo h, lcolor(cranberry) lpattern(dash) lwidth(medthin)) ///
                (line ohi h, lcolor(cranberry) lpattern(dash) lwidth(medthin)) ///
                (line b_lalp h, lcolor(cranberry) lwidth(medium)) ///
                (line b_gmm h, lcolor(navy) lwidth(medthick)), ///
                `gopt' ytitle("IRF", size(medsmall) margin(r=2)) title("`ttl'", size(medium) color(black)) ///
                legend(order(5 "GMM(p,q)" 1 "GMM CI" 4 "LALP" 2 "LALP CI") `lgopt') ///
                note("Guo, Wang & Xu (2026); d = `=e(d)', p = `=e(p)', q = `=e(q)'; `cil'.", size(vsmall)) ///
                name(`gn', replace) nodraw
        }

        if ("`cmd'" == "lpgmm" & "`t'" == "ratio") {
            quietly {
                gen double rat = (hi_lalp - lo_lalp) / (hi_gmm - lo_gmm)
                if (`reps' > 0) replace rat = (bhi_lalp - blo_lalp) / (bhi_gmm - blo_gmm)
            }
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "CI length: LALP relative to GMM"
            twoway (bar rat h, color(navy%60) lcolor(navy) barwidth(.7) base(1)), ///
                graphregion(color(white)) plotregion(color(white)) ///
                xtitle("Horizon", size(medsmall)) xlabel(, labsize(small) nogrid) ///
                ylabel(, angle(horizontal) labsize(small) nogrid) ///
                yline(1, lcolor(cranberry) lpattern(dash)) ///
                ytitle("Length ratio", size(medsmall) margin(r=2)) title("`ttl'", size(medium) color(black)) ///
                note("Ratio > 1: the GMM interval is shorter than the LALP interval.", size(vsmall)) ///
                legend(off) name(`gn', replace) nodraw
        }

        if ("`cmd'" == "lpavg" & "`t'" == "irf") {
            quietly {
                gen double bsel = .
                gen double lo = .
                gen double hi = .
                mata: st_store(., "bsel", st_matrix("`M'")[., `cb'])
                mata: st_store(., "lo", st_matrix("`M'")[., `cb'] - `z' * st_matrix("`M'")[., `cs'])
                mata: st_store(., "hi", st_matrix("`M'")[., `cb'] + `z' * st_matrix("`M'")[., `cs'])
                if (`cireps' > 0) {
                    replace lo = blo
                    replace hi = bhi
                }
            }
            local rl "MSE-optimal averaging"
            if ("`rule'" == "r2")  local rl "R{superscript:2} model averaging"
            if ("`rule'" == "tlp") local rl "Targeted LP"
            local cil "`lev'% CI, plug-in"
            if (`cireps' > 0) local cil "`lev'% CI, bootstrap"
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "Response of `resp' to `imp'"
            twoway (rarea lo hi h, color(navy%22) lwidth(none)) ///
                (line b_lp h, lcolor(cranberry) lpattern(dash) lwidth(medium)) ///
                (line b_var h, lcolor(dkgreen) lpattern(shortdash_dot) lwidth(medium)) ///
                (line bsel h, lcolor(navy) lwidth(medthick)), ///
                `gopt' ytitle("IRF", size(medsmall) margin(r=2)) title("`ttl'", size(medium) color(black)) ///
                legend(order(4 "`rl'" 2 "LP" 1 "`cil'" 3 "VAR") `lgopt') ///
                note("Chen, Pesavento & Vonnak (2026).", size(vsmall)) ///
                name(`gn', replace) nodraw
        }

        if ("`cmd'" == "xtmrlp") {
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "Response of `resp' to `imp' (MRLP-BC)"
            twoway (rarea lo hi h, color(navy%22) lwidth(none)) ///
                (connected b h, lcolor(navy) mcolor(navy) msize(small) lwidth(medthick)) ///
                (connected b_mrlp h, lcolor(cranberry) mcolor(cranberry) msymbol(Oh) msize(small) lpattern(dash)), ///
                `gopt' ytitle("Coefficient on `imp'", size(medsmall) margin(r=2)) ///
                title("`ttl'", size(medium) color(black)) ///
                legend(order(2 "MRLP-BC" 3 "MRLP (uncorrected)" 1 "`lev'% CI (cluster)") `lgopt') ///
                note("Moment-restored panel local projection with missing data (Tao 2026).", size(vsmall)) ///
                name(`gn', replace) nodraw
        }
        if ("`cmd'" == "lpdr") {
            // irf: unconditional or S(t-1) = 1 ; irf0: S(t-1) = 0. Columns h b se lo hi b_lp ...
            local vb "b"
            local vlo "lo"
            local vhi "hi"
            local vlp "b_lp"
            local sl ""
            local lpn "Linear LP"
            if ("`stv'" != "") {
                local sl " | `stv' = 1"
                local lpn "SD-LP"
            }
            if ("`t'" == "irf0") {
                local vb "s02"
                local vlo "s04"
                local vhi "s05"
                local vlp "s06"
                local sl " | `stv' = 0"
            }
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "Response of `resp' to `imp' (delta = `dlt')`sl'"
            local lpplot
            local ord 2 "DR-NLO" 1 "`lev'% CI (HAC)"
            if (`dolp') {
                local lpplot (line `vlp' h, lcolor(cranberry) lpattern(dash) lwidth(medium))
                local ord 2 "DR-NLO" 3 "`lpn'" 1 "`lev'% CI (HAC)"
            }
            twoway (rarea `vlo' `vhi' h, color(navy%22) lwidth(none)) ///
                (line `vb' h, lcolor(navy) lwidth(medthick)) `lpplot', ///
                `gopt' ytitle("Average response", size(medsmall) margin(r=2)) ///
                title("`ttl'", size(medium) color(black)) legend(order(`ord') `lgopt') ///
                note("Doubly robust local projection, NLO cross-fitting (Goncalves et al. 2026).", size(vsmall)) ///
                name(`gn', replace) nodraw
        }
        if ("`cmd'" == "xtlpcd" & "`t'" == "irf") {
            local e1 : word 1 of `est'
            local l1 = upper("`e1'")
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "Response of `resp' to `imp' (`l1')"
            twoway (rarea lo hi h, color(navy%22) lwidth(none)) ///
                (line b h, lcolor(navy) lwidth(medthick)), ///
                `gopt' ytitle("IRF", size(medsmall) margin(r=2)) title("`ttl'", size(medium) color(black)) ///
                legend(order(2 "`l1'" 1 "`lev'% CI (`vcel')") `lgopt') ///
                note("Ugarte-Ruiz (2026) panel local projection.", size(vsmall)) ///
                name(`gn', replace) nodraw
        }

        if ("`cmd'" == "xtlpcd" & "`t'" == "compare") {
            local cols "navy cranberry dkgreen dkorange purple teal maroon gs7"
            local pats "solid dash shortdash longdash_dot dash_dot shortdash_dot longdash solid"
            local plots
            local ord
            local j = 0
            foreach e of local est {
                local j = `j' + 1
                local cl : word `j' of `cols'
                local pt : word `j' of `pats'
                local lw "medium"
                if (`j' == 1) local lw "medthick"
                local cb = 3 * `j' - 1
                local ue = upper("`e'")
                local plots `plots' (line cp`cb' cp1, lcolor(`cl') lpattern(`pt') lwidth(`lw'))
                local ord `ord' `j' "`ue'"
            }
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "Response of `resp' to `imp': estimators"
            local lgc region(lcolor(white)) size(small) cols(4) position(6) symxsize(*.7)
            twoway `plots', `gopt' xtitle("Horizon", size(medsmall)) ///
                ytitle("IRF", size(medsmall) margin(r=2)) title("`ttl'", size(medium) color(black)) ///
                legend(order(`ord') `lgc') ///
                note("CM* = cumulative differences y(t+h)-y(t-1); RE, FE, SPJ in levels.", size(vsmall)) ///
                name(`gn', replace) nodraw
        }
        if ("`cmd'" == "lpavg" & "`t'" == "weights") {
            local ttl "`title'"
            if ("`ttl'" == "") local ttl "Weight on LP by horizon"
            twoway (connected w_mse h, lcolor(navy) mcolor(navy) msymbol(O) lwidth(medthick)) ///
                (connected w_tlp h, lcolor(cranberry) mcolor(cranberry) msymbol(D) lpattern(dash)) ///
                (connected w_r2 h, lcolor(dkgreen) mcolor(dkgreen) msymbol(T) lpattern(shortdash)), ///
                graphregion(color(white)) plotregion(color(white)) ///
                xtitle("Horizon", size(medsmall)) ytitle("w (weight on LP)", size(medsmall) margin(r=2)) ///
                ylabel(0(.25)1, angle(horizontal) labsize(small) nogrid) xlabel(, labsize(small)) ///
                yscale(range(0 1)) title("`ttl'", size(medium) color(black)) ///
                legend(order(1 "MSE-optimal (CPV)" 2 "Targeted LP" 3 "R{superscript:2} averaging") `lgopt') ///
                note("1 = LP only, 0 = VAR only.", size(vsmall)) ///
                name(`gn', replace) nodraw
        }
    }

    restore

    local final "`name'"
    if (`ntypes' > 1) {
        graph combine `glist', cols(2) graphregion(color(white)) xsize(10) ysize(4.5) iscale(*.95) ///
            name(`name', replace) nodraw
    }
    graph display `final'
    if (`"`export'"' != "") {
        graph export `"`export'"', name(`final') replace
    }
end
