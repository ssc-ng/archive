*! xtfeqivplot 1.0.0  02dec2026
*! Journal-style graphs after xtfeqiv (fixed-effects QR / quantile IV with
*! modified-Jackknife bias correction, Arellano-Higgins-Weidner 2026)
*! Author : Dr Merwan Roudane (merwanroudane920@gmail.com)
*! GitHub : https://github.com/merwanroudane
*
*  Plot types (all read e() left by xtfeqiv):
*    coef       quantile process: FE, MJ, JK, SPJ (+ FE-QR ignoring endogeneity)
*    compare    estimators with confidence intervals at one quantile
*    weights    w_FE vs w_MJ vs w_JK, first differences, kernel h_T(tau, w)
*               (Figures 1-2 of the paper)
*    tradeoff   tau(1-tau)+M2(w_JK(S)) and variance inflation b_T against S
*               (Figure 4 and Section 4.3)
*    sprofile   MJ and JK estimates against S with intervals (Figure 5);
*               needs xtfeqiv, sprofile
*    objective  QIV objective gamma'W gamma against theta (one endogenous)
*    density    densities at the quantile f_i and fixed effects alpha_i
*    all        every available plot + dashboard

program define xtfeqivplot
    version 14.0
    if ("`e(cmd)'" != "xtfeqiv") {
        di as err "xtfeqivplot requires {bf:xtfeqiv} estimation results in memory"
        exit 301
    }
    syntax [anything(name=types)] [, Quantile(real -1) VARiables(string) ///
        Level(cilevel) NAME(string) EXPort(string) WIDth(integer 2000) ///
        noDRAW SCHeme(string)]

    if ("`types'" == "") local types "all"
    local types = lower("`types'")
    local valid "coef compare weights tradeoff sprofile objective density all"
    foreach t of local types {
        local ok : list t in valid
        if (`ok' == 0) {
            di as err "unknown plot type {bf:`t'}; choose from: `valid'"
            exit 198
        }
    }
    local isall : list posof "all" in types
    if (`isall' > 0) local types "coef compare weights tradeoff sprofile objective density"
    local subnd "`draw'"
    if (`isall' > 0) local subnd "nodraw"
    if ("`name'" == "") local name "xfq"
    if ("`scheme'" == "") local scheme "s2color"

    local qs "`e(quantiles)'"
    local nq = e(k_q)
    local target = `quantile'
    if (`target' == -1) local target = 0.5
    if (`target' >= 1) local target = `target'/100
    local jq = 1
    local best = 1e10
    forvalues j = 1/`nq' {
        local tj : word `j' of `qs'
        if (abs(`tj' - `target') < `best') {
            local best = abs(`tj' - `target')
            local jq = `j'
        }
    }

    local xv "`e(indepvars)'"
    local p = e(k_x)
    local vidx ""
    if ("`variables'" == "") {
        forvalues m = 1/`p' {
            local vidx "`vidx' `m'"
        }
    }
    else {
        foreach v of local variables {
            local pos : list posof "`v'" in xv
            if (`pos' == 0) {
                di as err "`v' is not a regressor of the model in memory"
                exit 198
            }
            local vidx "`vidx' `pos'"
        }
    }
    local v1 : word 1 of `vidx'

    * availability
    local hassp = (e(has_sprofile) == 1)
    local hasob = (e(iv) == 1 & e(k_endog) == 1)

    local opts "j(`jq') vidx(`vidx') level(`level') name(`name') scheme(`scheme') `subnd'"
    local made ""
    foreach t of local types {
        if ("`t'" == "coef" & `nq' < 2) {
            if (`isall' == 0) di as txt "(coef needs several quantiles; see the compare plot)"
            continue
        }
        if ("`t'" == "sprofile" & `hassp' == 0) {
            if (`isall' == 0) di as txt "(sprofile needs {bf:xtfeqiv ..., sprofile})"
            continue
        }
        if ("`t'" == "objective" & `hasob' == 0) {
            if (`isall' == 0) di as txt "(objective is available for quantile IV with one endogenous regressor)"
            continue
        }
        _xfqp_`t', `opts'
        local made "`made' `name'_`t'"
    }

    if (`isall' > 0) {
        local dopts "j(`jq') level(`level') scheme(`scheme') nodraw"
        local dash ""
        if (`nq' >= 2) {
            _xfqp_coef, `dopts' vidx(`v1') name(`name'_d) single
            local dash "`dash' `name'_d_coef"
        }
        _xfqp_compare, `dopts' vidx(`v1') name(`name'_d) single
        _xfqp_weights, `dopts' vidx(`v1') name(`name'_d) single
        _xfqp_tradeoff, `dopts' vidx(`v1') name(`name'_d) single
        local dash "`dash' `name'_d_compare `name'_d_weights `name'_d_tradeoff"
        if (`hassp') {
            _xfqp_sprofile, `dopts' vidx(`v1') name(`name'_d) single
            local dash "`dash' `name'_d_sprofile"
        }
        if (`hasob') {
            _xfqp_objective, `dopts' vidx(`v1') name(`name'_d) single
            local dash "`dash' `name'_d_objective"
        }
        local nd : word count `dash'
        if (mod(`nd', 2) == 1) {
            _xfqp_density, `dopts' vidx(`v1') name(`name'_d) single
            local dash "`dash' `name'_d_density"
        }
        local xn : word `v1' of `xv'
        local mlab "quantile regression"
        if (e(iv) == 1) local mlab "quantile IV"
        local ttl "Fixed-effects `mlab': `e(depvar)' on `xn'"
        local tbf : di %5.1f e(Tbar)
        local sub "N = `e(N_g)', avg T = `tbf';  Arellano, Higgins & Weidner (2026)"
        graph combine `dash', cols(2) iscale(0.55) xsize(10) ysize(12) ///
            graphregion(color(white)) scheme(`scheme') ///
            title("`ttl'", size(medsmall) color(black)) subtitle("`sub'", size(small)) ///
            name(`name'_dashboard, replace) `draw'
        local made "`made' `name'_dashboard"
    }

    if ("`export'" != "") {
        foreach g of local made {
            local suffix = subinstr("`g'", "`name'_", "", 1)
            quietly graph display `g'
            quietly graph export "`export'_`suffix'.png", name(`g') replace width(`width')
            di as txt "  exported " as res "`export'_`suffix'.png"
        }
    }
    di as txt "graphs in memory: " as res strtrim("`made'")
end


program define _xfqp_style, rclass
    return local g `"graphregion(color(white) margin(small)) plotregion(color(white) lcolor(gs11) lwidth(vthin)) ylabel(, angle(horizontal) labsize(small) grid glcolor(gs15) glwidth(vthin)) xlabel(, labsize(small) grid glcolor(gs15) glwidth(vthin)) legend(region(lcolor(white)) size(vsmall) symxsize(*0.6) position(6))"'
end


* ---------------------------------------------------------------------
*  quantile process
* ---------------------------------------------------------------------
program define _xfqp_coef
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xfqp_style
    local G `"`r(g)'"'
    local nq = e(k_q)
    local p  = e(k_x)
    local xv "`e(indepvars)'"
    local qs "`e(quantiles)'"
    local z  = invnormal(1 - (1 - `level'/100)/2)
    local felab = cond(e(iv) == 1, "FE-QIV", "FE-QR")
    tempname BF BM VM BJ BS BQ M
    matrix `BF' = e(b_fe)
    matrix `BM' = e(b_mj)
    matrix `VM' = e(V_mj)
    local hj = e(jk)
    local hs = e(spj)
    local hq = e(iv)
    if (`hj') matrix `BJ' = e(b_jk)
    if (`hs') matrix `BS' = e(b_spj)
    if (`hq') matrix `BQ' = e(b_qr)
    local xl ""
    if (`nq' <= 9) local xl "xlabel(`qs', labsize(small) format(%4.2f))"
    local panels ""
    preserve
    foreach m of local vidx {
        local xn : word `m' of `xv'
        matrix `M' = J(`nq', 8, .)
        forvalues q = 1/`nq' {
            local c = (`q'-1)*`p' + `m'
            local tq : word `q' of `qs'
            matrix `M'[`q', 1] = `tq'
            matrix `M'[`q', 2] = `BF'[1, `c']
            matrix `M'[`q', 3] = `BM'[1, `c']
            matrix `M'[`q', 4] = `BM'[1, `c'] - `z'*sqrt(`VM'[`c', `c'])
            matrix `M'[`q', 5] = `BM'[1, `c'] + `z'*sqrt(`VM'[`c', `c'])
            if (`hj') matrix `M'[`q', 6] = `BJ'[1, `c']
            if (`hs') matrix `M'[`q', 7] = `BS'[1, `c']
            if (`hq') matrix `M'[`q', 8] = `BQ'[`m', `q']
        }
        quietly {
            clear
            svmat double `M', name(g)
        }
        local plots "(rarea g5 g4 g1, fcolor(ltblue) lcolor(ltblue) lwidth(none))"
        local plots "`plots' (connected g2 g1, lcolor(gs5) lpattern(shortdash) mcolor(gs5) msymbol(Oh) msize(small))"
        local plots "`plots' (connected g3 g1, lcolor(navy) lwidth(medthick) mcolor(navy) msymbol(O) msize(small))"
        local ord `"3 "MJ" 2 "`felab'""'
        local k = 3
        if (`hj') {
            local ++k
            local plots "`plots' (connected g6 g1, lcolor(dkgreen) lpattern(dash) mcolor(dkgreen) msymbol(S) msize(small))"
            local ord `"`ord' `k' "JK""'
        }
        if (`hs') {
            local ++k
            local plots "`plots' (connected g7 g1, lcolor(cranberry) mcolor(cranberry) msymbol(T) msize(small))"
            local ord `"`ord' `k' "SPJ""'
        }
        if (`hq') {
            local ++k
            local plots "`plots' (connected g8 g1, lcolor(dkorange) lpattern(dot) mcolor(dkorange) msymbol(X) msize(small))"
            local ord `"`ord' `k' "FE-QR (exog.)""'
        }
        local ord `"`ord' 1 "`level'% CI (MJ)""'
        twoway `plots', `xl' title("`xn'", size(medium) color(black)) ///
            xtitle("Quantile level {&tau}", size(small)) ytitle("Coefficient", size(small)) ///
            legend(order(`ord') rows(2)) `G' scheme(`scheme') name(`name'_coef_`m', replace) nodraw
        local panels "`panels' `name'_coef_`m'"
    }
    restore
    _xfqp_finish "`panels'" "`name'_coef" "Quantile process" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  estimator comparison at one quantile
* ---------------------------------------------------------------------
program define _xfqp_compare
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xfqp_style
    local G `"`r(g)'"'
    local p  = e(k_x)
    local xv "`e(indepvars)'"
    local tq : word `j' of `e(quantiles)'
    local tq : di %4.2f `tq'
    local z  = invnormal(1 - (1 - `level'/100)/2)
    local felab = cond(e(iv) == 1, "FE-QIV", "FE-QR")
    local hj = e(jk)
    local hs = e(spj)
    tempname BF BM BJ BS VF VM VJ VS M
    matrix `BF' = e(b_fe)
    matrix `VF' = e(V_fe)
    matrix `BM' = e(b_mj)
    matrix `VM' = e(V_mj)
    if (`hj') {
        matrix `BJ' = e(b_jk)
        matrix `VJ' = e(V_jk)
    }
    if (`hs') {
        matrix `BS' = e(b_spj)
        matrix `VS' = e(V_spj)
    }
    local panels ""
    preserve
    foreach m of local vidx {
        local xn : word `m' of `xv'
        local c = (`j'-1)*`p' + `m'
        local elist "F M"
        local xlab `"1 "`felab'" 2 "MJ""'
        if (`hj') local elist "`elist' J"
        if (`hs') local elist "`elist' S"
        local ne : word count `elist'
        matrix `M' = J(`ne', 5, .)
        local r = 0
        foreach E of local elist {
            local ++r
            matrix `M'[`r', 1] = `r'
            matrix `M'[`r', 5] = strpos("FMJS", "`E'")
            matrix `M'[`r', 2] = `B`E''[1, `c']
            matrix `M'[`r', 3] = `B`E''[1, `c'] - `z'*sqrt(`V`E''[`c', `c'])
            matrix `M'[`r', 4] = `B`E''[1, `c'] + `z'*sqrt(`V`E''[`c', `c'])
            if ("`E'" == "J") local xlab `"`xlab' `r' "JK""'
            if ("`E'" == "S") local xlab `"`xlab' `r' "SPJ""'
        }
        local fe = `BF'[1, `c']
        quietly {
            clear
            svmat double `M', name(g)
        }
        twoway (rcap g4 g3 g1 if g5 == 1, lcolor(gs5) lwidth(medthick)) ///
               (rcap g4 g3 g1 if g5 == 2, lcolor(navy) lwidth(medthick)) ///
               (rcap g4 g3 g1 if g5 == 3, lcolor(dkgreen) lwidth(medthick)) ///
               (rcap g4 g3 g1 if g5 == 4, lcolor(cranberry) lwidth(medthick)) ///
               (scatter g2 g1 if g5 == 1, mcolor(gs5) msymbol(O) msize(large)) ///
               (scatter g2 g1 if g5 == 2, mcolor(navy) msymbol(D) msize(large)) ///
               (scatter g2 g1 if g5 == 3, mcolor(dkgreen) msymbol(S) msize(large)) ///
               (scatter g2 g1 if g5 == 4, mcolor(cranberry) msymbol(T) msize(large)), ///
               yline(`fe', lcolor(gs10) lpattern(dot)) ///
               xlabel(`xlab', labsize(small) noticks) xscale(range(0.5 `=`ne'+0.5')) ///
               title("`xn',  {&tau} = `tq'", size(medium) color(black)) xtitle("") ///
               ytitle("Estimate and `level'% CI", size(small)) legend(off) ///
               note("MJ/JK s.e. use V* = V_FE + b_T V_1 (App. A.2).", size(vsmall)) ///
               `G' scheme(`scheme') name(`name'_compare_`m', replace) nodraw
        local panels "`panels' `name'_compare_`m'"
    }
    restore
    _xfqp_finish "`panels'" "`name'_compare" "Uncorrected and bias-corrected estimators, {&tau} = `tq'" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  Jackknife weights and kernel h_T (Figures 1-2)
* ---------------------------------------------------------------------
program define _xfqp_weights
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xfqp_style
    local G `"`r(g)'"'
    local tw : di %4.2f e(tau_w)
    tempname W HK
    matrix `W' = e(weights)
    matrix `HK' = e(hkernel)
    local T = rowsof(`W')
    preserve
    quietly {
        clear
        svmat double `W', name(w)
        gen double dF = w2 - w2[_n+1]
        gen double dM = w3 - w3[_n+1]
        gen double dJ = w4 - w4[_n+1]
    }
    twoway (connected w2 w1, lcolor(navy) mcolor(navy) msymbol(O) msize(small)) ///
           (connected w3 w1, lcolor(cranberry) mcolor(cranberry) msymbol(T) msize(small)) ///
           (connected w4 w1, lcolor(dkgreen) lpattern(dash) mcolor(dkgreen) msymbol(Sh) msize(small)), ///
           yline(0, lcolor(gs8) lwidth(thin)) ///
           title("Weights w{sub:T,q}", size(medium) color(black)) ///
           xtitle("Rank q", size(small)) ytitle("", size(small)) ///
           legend(order(1 "FE" 2 "MJ" 3 "JK") rows(1)) `G' scheme(`scheme') name(`name'_w1, replace) nodraw
    twoway (connected dF w1, lcolor(navy) mcolor(navy) msymbol(O) msize(small)) ///
           (connected dM w1, lcolor(cranberry) mcolor(cranberry) msymbol(T) msize(small)) ///
           (connected dJ w1, lcolor(dkgreen) lpattern(dash) mcolor(dkgreen) msymbol(Sh) msize(small)), ///
           yline(0, lcolor(gs8) lwidth(thin)) ///
           title("First differences w{sub:T,q} - w{sub:T,q+1}", size(medium) color(black)) ///
           xtitle("Rank q", size(small)) ytitle("", size(small)) ///
           legend(order(1 "FE" 2 "MJ" 3 "JK") rows(1)) `G' scheme(`scheme') name(`name'_w2, replace) nodraw
    quietly {
        clear
        svmat double `HK', name(h)
    }
    twoway (line h2 h1, lcolor(navy) lwidth(medthick)) ///
           (line h3 h1, lcolor(cranberry) lwidth(medthick)) ///
           (line h4 h1, lcolor(dkgreen) lpattern(dash)), ///
           xline(`tw', lcolor(gs8) lpattern(dot)) yline(0, lcolor(gs8) lwidth(thin)) ///
           title("Kernel h{sub:T}({&tau}, w)", size(medium) color(black)) ///
           xtitle("{&tau}", size(small)) ytitle("", size(small)) ///
           legend(order(1 "FE" 2 "MJ" 3 "JK") rows(1)) ///
           `G' scheme(`scheme') name(`name'_w3, replace) nodraw
    restore
    local panels "`name'_w1 `name'_w2 `name'_w3"
    if ("`single'" != "") local panels "`name'_w1 `name'_w3"
    _xfqp_finish "`panels'" "`name'_weights" "Jackknife weights, T = `T', {&tau}{sub:0} = `tw' (cf. Figures 1-2)" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  bias-variance tradeoff in S (Figure 4, Section 4.3)
* ---------------------------------------------------------------------
program define _xfqp_tradeoff
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xfqp_style
    local G `"`r(g)'"'
    local tw : di %4.2f e(tau_w)
    tempname C W
    matrix `C' = e(m2curve)
    matrix `W' = e(weights)
    local T = rowsof(`W')
    tempname DG
    matrix `DG' = e(diag)
    local Ssel = `DG'[1, 3]
    if (rowsof(`C') < 1) exit
    preserve
    quietly {
        clear
        svmat double `C', name(c)
    }
    twoway (connected c2 c1, lcolor(navy) mcolor(navy) msymbol(O) msize(small)), ///
           yline(0, lcolor(gs8) lwidth(thin)) xline(`Ssel', lcolor(cranberry) lpattern(dash)) ///
           title("Residual JK bias factor", size(medium) color(black)) ///
           xtitle("Subsample size S", size(small)) ytitle("{&tau}(1-{&tau}) + M{sub:2}(w{sub:JK}(S))", size(small)) ///
           legend(off) note("0 = bias removed; dashed: S used.", size(vsmall)) ///
           `G' scheme(`scheme') name(`name'_t1, replace) nodraw
    twoway (connected c3 c1, lcolor(cranberry) mcolor(cranberry) msymbol(T) msize(small)) ///
           (connected c4 c1, lcolor(dkgreen) lpattern(dash) mcolor(dkgreen) msymbol(Sh) msize(small)), ///
           xline(`Ssel', lcolor(cranberry) lpattern(dash)) ///
           title("Variance inflation b{sub:T}", size(medium) color(black)) ///
           xtitle("Subsample size S", size(small)) ytitle("b{sub:T} = T{sup:-1}{&Sigma}(w - w{sub:FE}){sup:2}", size(small)) ///
           legend(order(1 "MJ" 2 "JK") rows(1)) ///
           note("V* = V{sub:FE} + b{sub:T}V{sub:1} (Thm 5).", size(vsmall)) ///
           `G' scheme(`scheme') name(`name'_t2, replace) nodraw
    restore
    local panels "`name'_t1 `name'_t2"
    _xfqp_finish "`panels'" "`name'_tradeoff" "Bias-variance tradeoff in S, T = `T', {&tau}{sub:0} = `tw'" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  estimates against S (Figure 5)
* ---------------------------------------------------------------------
program define _xfqp_sprofile
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xfqp_style
    local G `"`r(g)'"'
    local p  = e(k_x)
    local xv "`e(indepvars)'"
    local tq : word `j' of `e(quantiles)'
    local z  = invnormal(1 - (1 - `level'/100)/2)
    tempname SP BF
    matrix `SP' = e(sprofile)
    matrix `BF' = e(b_fe)
    tempname DG
    matrix `DG' = e(diag)
    local Ssel = `DG'[`j', 3]
    local panels ""
    preserve
    foreach m of local vidx {
        local xn : word `m' of `xv'
        local fe = `BF'[1, (`j'-1)*`p' + `m']
        local cm = 6 + `m'
        local cs = 6 + `p' + `m'
        local cj = 6 + 2*`p' + `m'
        local cjs = 6 + 3*`p' + `m'
        quietly {
            clear
            svmat double `SP', name(s)
            keep if abs(s1 - `tq') < 1e-9
            gen double mlo = s`cm' - `z'*s`cs'
            gen double mhi = s`cm' + `z'*s`cs'
        }
        local tqf : di %4.2f `tq'
        twoway (rarea mhi mlo s2, fcolor(ltblue) lcolor(ltblue) lwidth(none)) ///
               (connected s`cm' s2, lcolor(cranberry) mcolor(cranberry) msymbol(T) msize(small)) ///
               (connected s`cj' s2, lcolor(navy) lpattern(dash) mcolor(navy) msymbol(O) msize(small)), ///
               yline(`fe', lcolor(gs6) lpattern(dot)) xline(`Ssel', lcolor(gs8) lpattern(dash)) ///
               title("`xn',  {&tau} = `tqf'", size(medium) color(black)) ///
               xtitle("Subsample size S", size(small)) ytitle("Estimate", size(small)) ///
               legend(order(2 "MJ" 3 "JK" 1 "`level'% CI (MJ)") rows(1)) ///
               note("Dotted: uncorrected FE. Dashed: S used.", size(vsmall)) ///
               `G' scheme(`scheme') name(`name'_sp_`m', replace) nodraw
        local panels "`panels' `name'_sp_`m'"
    }
    restore
    _xfqp_finish "`panels'" "`name'_sprofile" "Bias-corrected estimates against S (cf. Figure 5)" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  QIV objective profile
* ---------------------------------------------------------------------
program define _xfqp_objective
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xfqp_style
    local G `"`r(g)'"'
    local tq : word `j' of `e(quantiles)'
    local xn : word 1 of `e(endog)'
    local p = e(k_x)
    tempname O BF
    matrix `O' = e(objective)
    matrix `BF' = e(b_fe)
    local th = `BF'[1, (`j'-1)*`p' + 1]
    preserve
    quietly {
        clear
        svmat double `O', name(o)
        keep if abs(o1 - `tq') < 1e-9
        gen double so = sqrt(o3)
    }
    local tqf : di %4.2f `tq'
    twoway (connected so o2, lcolor(navy) mcolor(navy) msymbol(O) msize(small)), ///
           xline(`th', lcolor(cranberry) lpattern(dash)) ///
           title("QIV objective, {&tau} = `tqf'", size(medium) color(black)) ///
           xtitle("Coefficient on `xn'", size(small)) ytitle("(gamma'W gamma){sup:1/2}", size(small)) ///
           legend(off) note("Dashed: FE-QIV estimate (inverse QR, Sec. 5.2).", size(vsmall)) ///
           `G' scheme(`scheme') name(`name'_obj, replace) nodraw
    restore
    _xfqp_finish "`name'_obj" "`name'_objective" "Inverse quantile regression objective" "`scheme'" "`single'" "`draw'"
end


* ---------------------------------------------------------------------
*  densities f_i and fixed effects alpha_i
* ---------------------------------------------------------------------
program define _xfqp_density
    syntax , j(integer) vidx(string) level(cilevel) name(string) scheme(string) [single noDRAW]
    _xfqp_style
    local G `"`r(g)'"'
    local tq : word `j' of `e(quantiles)'
    local tqf : di %4.2f `tq'
    tempname F A
    matrix `F' = e(f_i)
    matrix `A' = e(alpha)
    matrix `F' = `F'[1..., `j']
    matrix `A' = `A'[1..., `j']
    preserve
    quietly {
        clear
        svmat double `F', name(f)
        summarize f1
        local fm = r(mean)
    }
    local fmf : di %8.5f `fm'
    twoway (histogram f1, fcolor(ltblue) lcolor(navy) lwidth(vthin)) ///
           (kdensity f1, lcolor(navy) lwidth(medthick)), ///
           xline(`fm', lcolor(cranberry) lpattern(dash)) ///
           title("Density at the quantile, f{sub:i}", size(medium) color(black)) ///
           xtitle("f{sub:i} (App. A.2)", size(small)) ytitle("Density", size(small)) ///
           legend(order(1 "Histogram" 2 "Kernel density") rows(1)) ///
           note("Dashed: mean = `fmf'.", size(vsmall)) ///
           `G' scheme(`scheme') name(`name'_d1, replace) nodraw
    quietly {
        clear
        svmat double `A', name(a)
        sort a1
        gen long rank = _n
        summarize a1, meanonly
        local am = r(mean)
    }
    twoway (spike a1 rank, base(`am') lcolor(ltblue) lwidth(thin)) ///
           (scatter a1 rank, mcolor(cranberry) msymbol(O) msize(vsmall)), ///
           yline(`am', lcolor(gs6) lwidth(thin)) ///
           title("Fixed effects {&alpha}{sub:i}({&tau}), sorted", size(medium) color(black)) ///
           xtitle("Rank of group", size(small)) ytitle("Estimate", size(small)) legend(off) ///
           `G' scheme(`scheme') name(`name'_d2, replace) nodraw
    restore
    _xfqp_finish "`name'_d1 `name'_d2" "`name'_density" "Heterogeneity across groups, {&tau} = `tqf'" "`scheme'" "`single'" "`draw'"
end


program define _xfqp_finish
    args panels gname gtitle scheme single draw
    local np : word count `panels'
    if ("`single'" != "") {
        local first : word 1 of `panels'
        if (`np' == 1) {
            graph rename `first' `gname', replace
        }
        else {
            graph combine `panels', cols(`np') graphregion(color(white)) ///
                scheme(`scheme') name(`gname', replace) nodraw
        }
        exit
    }
    local cols = cond(`np' >= 2, 2, 1)
    if (`np' == 3) local cols = 3
    graph combine `panels', cols(`cols') graphregion(color(white)) ///
        title("`gtitle'", size(medsmall) color(black)) scheme(`scheme') ///
        name(`gname', replace) `draw'
end
