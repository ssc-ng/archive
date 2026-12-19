*! _xtpsvarcsd_pool 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_pool, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=1) [if] [in] [, Lags(integer 1) ESTimator(string) ///
        ROBust LEVels CUMulate(varlist ts) STep(integer 10) Level(cilevel) IRFtable noTABle]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local estimator = lower("`estimator'")
    if ("`estimator'" == "") local estimator mg
    if (!inlist("`estimator'", "mg", "fe", "iv")) {
        di as err "estimator() must be mg, fe or iv"
        exit 198
    }
    if (`lags' < 1 | `step' < 1) {
        di as err "lags() and step() must be positive"
        exit 198
    }
    tempname cum
    _xtpsvarcsd_tools cum `varlist', matrix(`cum') `levels' cumulate(`cumulate')
    tsrevar `varlist'
    mata: _xpsv_pool_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `="`robust'" != ""', `step', st_matrix("`cum'"))
    tempname b V B S P R C BU RT IRF
    foreach m in fe mg iv {
        tempname b`m' V`m'
        matrix `b`m'' = r(b`m')
        matrix `V`m'' = r(V`m')
    }
    matrix `R' = r(irf)
    matrix `C' = r(cd)
    matrix `BU' = r(bunits)
    matrix `RT' = r(roots)
    foreach s in hausman hausman_df hausman_p hausman_pd swamy swamy_df delta rootmg rootfe N_g T N {
        tempname s_`s'
        scalar `s_`s'' = r(`s')
    }
    _xtpsvarcsd_tools names `varlist', lags(`lags')
    local eqs "`r(eqs)'"
    local xn "`r(xn)'"
    local K : word count `varlist'
    local nx : word count `xn'
    foreach e of local eqs {
        foreach x of local xn {
            local cn `cn' `x'
            local ceq `ceq' `e'
        }
    }
    foreach m in fe mg iv {
        matrix colnames `b`m'' = `cn'
        matrix coleq `b`m'' = `ceq'
        matrix colnames `V`m'' = `cn'
        matrix coleq `V`m'' = `ceq'
        matrix rownames `V`m'' = `cn'
        matrix roweq `V`m'' = `ceq'
    }
    local n_g = `s_N_g'
    local t_ : di %6.1f `s_T'
    local t_ = strtrim("`t_'")
    local n_ = `s_N'
    local r1 : di %6.3f `s_rootfe'
    local r2 : di %6.3f `s_rootmg'
    local r1 = strtrim("`r1'")
    local r2 = strtrim("`r2'")
    _xtpsvarcsd_tools head, title("Pooled and mean-group panel VAR") cite("Rebucci (2010)") ///
        left("Units=`n_g'" "Average periods=`t_'" "Observations=`n_'") ///
        right("Lags=`lags'" "Max root, FE=`r1'" "Max root, MG=`r2'")
    if ("`table'" == "") {
        foreach m in fe mg iv {
            local w : word `=cond("`m'" == "fe", 1, cond("`m'" == "mg", 2, 3))' of "Fixed effects (within)" "Mean group" "Anderson-Hsiao instrumental variables"
            if (`b`m''[1, 1] < .) {
                mata: _xpsv_split("`b`m''", "`V`m''", "`B'", "`S'", "`P'", `nx')
                di
                di as txt "{bf:`w'}"
                mata: _xpsv_eqtab("`B'", "`S'", "`P'", "`eqs'", "`xn'", "Regressor", 4)
            }
        }
        di as txt "Equations in columns, standard errors in parentheses."
        di as txt "* p<0.10, ** p<0.05, *** p<0.01"
    }
    di
    di as txt "{bf:Are the slopes the same in all units?}"
    di as txt "{hline 78}"
    di as txt "Swamy statistic" _col(38) as res %10.2f `s_swamy' as txt "   df " as res %5.0f `s_swamy_df' as txt "   p " as res %6.4f chi2tail(`s_swamy_df', `s_swamy')
    di as txt "Standardised dispersion (Delta)" _col(38) as res %10.2f `s_delta' _col(62) as txt "   p " as res %6.4f 2 * normal(-abs(`s_delta'))
    di as txt "Hausman, MG against FE" _col(38) as res %10.2f `s_hausman' as txt "   df " as res %5.0f `s_hausman_df' as txt "   p " as res %6.4f `s_hausman_p'
    di as txt "{hline 78}"
    if (`s_hausman_pd' == 0) _xtpsvarcsd_tools note V(MG)-V(FE) is not positive definite; the Hausman statistic uses its positive part.
    _xtpsvarcsd_tools note Use FE when the two sets of estimates agree. When they differ, use MG only with about 40 to 60 periods or more; with fewer periods use {help xtpsvarcsd_hbayes:xtpsvarcsd hbayes} (Rebucci 2010).
    _xtpsvarcsd_tools cdtab `C', eqs(`eqs') title("Pesaran CD test on the unit-by-unit residuals")
    local nrej 0
    forvalues j = 1/`K' {
        if (`C'[`j', 2] < .05) local ++nrej
    }
    if (`nrej' > 0) {
        _xtpsvarcsd_tools note These estimators assume cross-sectional independence, which is rejected in `nrej' of `K' equations. Use {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_hbayes:hbayes} or {help xtpsvarcsd_proxy:proxy} instead.
    }
    local z = invnormal(1 - (100 - `level') / 200)
    mata: st_matrix("`IRF'", (st_matrix("`R'")[., 1..4], st_matrix("`R'")[., 4] - `z' * st_matrix("`R'")[., 5], st_matrix("`R'")[., 4] + `z' * st_matrix("`R'")[., 5], st_matrix("`R'")[., 5..7]))
    matrix colnames `IRF' = shock response step est lo hi se median fe
    if ("`irftable'" != "") {
        _xtpsvarcsd_tools steps `step'
        mata: _xpsv_irftab("`IRF'", "`eqs'", "`eqs'", strtoreal(tokens("`r(steps)'")), 4, 1)
    }
    matrix colnames `BU' = unit `cn'
    matrix coleq `BU' = _ `ceq'
    matrix colnames `RT' = unit maxroot
    matrix colnames `C' = cd p rho absrho
    matrix rownames `C' = `eqs'
    matrix `b' = `b`estimator''
    matrix `V' = `V`estimator''
    ereturn post `b' `V', esample(`touse') obs(`n_')
    foreach m in fe mg iv {
        ereturn matrix b_`m' = `b`m''
        ereturn matrix V_`m' = `V`m''
    }
    ereturn matrix irf = `IRF'
    ereturn matrix cd = `C'
    ereturn matrix b_units = `BU'
    ereturn matrix roots = `RT'
    foreach s in hausman hausman_df hausman_p swamy swamy_df delta rootmg rootfe N_g T {
        ereturn scalar `s' = `s_`s''
    }
    ereturn scalar lags = `lags'
    ereturn scalar step = `step'
    ereturn scalar level = `level'
    ereturn local estimator "`estimator'"
    ereturn local shocknames "`eqs'"
    ereturn local respnames "`eqs'"
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local title "Pooled and mean-group panel VAR (Rebucci 2010)"
    ereturn local subcmd "pool"
    ereturn local cmd "xtpsvarcsd"
end
