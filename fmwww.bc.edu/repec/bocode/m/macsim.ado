*! macsim 1.5.0  13dec2026
*! Macroeconometric model building, simulation and policy analysis for Stata
*! Prof. A. A. Kilishi, University of Ilorin, Ilorin, Nigeria (meetkilishi@yahoo.com)
*! Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (ytoyinyusuf@gmail.com)
*! Adebiyi Musa Ayodeji, University of Ilorin, Ilorin, Nigeria (musa.adebiyi88@gmail.com)

program define macsim, rclass
    version 15
    gettoken sub 0 : 0, parse(" ,:")
    local sub = strlower(`"`sub'"')
    if `"`sub'"' == "version" {
        di as txt "macsim ado-file version " as res "1.5.0"
        quietly findfile macsim.ado
        di as txt "  ado-file:  " as res `"`r(fn)'"'
        quietly findfile lmacsim.mata
        di as txt "  engine:    " as res `"`r(fn)'"'
        _ms_ensure
        mata: st_local("v", _ms_version())
        di as txt "  engine compiled, version " as res "`v'"
        exit
    }
    _ms_ensure
    mata: _ms_rclean()
    if `"`sub'"' == "" {
        di as err "subcommand required; see {help macsim}"
        exit 198
    }
    if inlist(`"`sub'"', "create", "new")                  macsim_create `0'
    else if inlist(`"`sub'"', "eq", "equation")            macsim_eq 1 `0'
    else if inlist(`"`sub'"', "id", "identity")            macsim_eq 2 `0'
    else if inlist(`"`sub'"', "param", "parameter", "parameters") macsim_param `0'
    else if inlist(`"`sub'"', "exog", "exogenous")         macsim_exog `0'
    else if `"`sub'"' == "drop"                            macsim_drop `0'
    else if inlist(`"`sub'"', "estimates", "est")          macsim_estimates `0'
    else if inlist(`"`sub'"', "describe", "des", "d")      macsim_describe `0'
    else if `"`sub'"' == "blocks"                          macsim_blocks `0'
    else if `"`sub'"' == "save"                            macsim_save `0'
    else if inlist(`"`sub'"', "load", "use")               macsim_load `0'
    else if `"`sub'"' == "import"                          macsim_import `0'
    else if `"`sub'"' == "export"                          macsim_export `0'
    else if inlist(`"`sub'"', "scenario", "scen")          macsim_scenario `0'
    else if `"`sub'"' == "solve"                           macsim_solve `0'
    else if inlist(`"`sub'"', "addfactor", "addfactors", "af") macsim_addfactor `0'
    else if inlist(`"`sub'"', "validate", "fit")           macsim_validate `0'
    else if inlist(`"`sub'"', "stochastic", "stoch")       macsim_stochastic `0'
    else if inlist(`"`sub'"', "multiplier", "mult", "irf") macsim_multiplier `0'
    else if inlist(`"`sub'"', "attribute", "attrib")       macsim_attribute `0'
    else if `"`sub'"' == "explain"                         macsim_explain `0'
    else if `"`sub'"' == "control"                         macsim_control `0'
    else if `"`sub'"' == "stability"                       macsim_stability `0'
    else if inlist(`"`sub'"', "sensitivity", "sens")       macsim_sensitivity `0'
    else if `"`sub'"' == "report"                          macsim_report `0'
    else if `"`sub'"' == "graph"                           macsim_graph `0'
    else if `"`sub'"' == "template"                        macsim_template `0'
    else if `"`sub'"' == "dsge"                            macsim_dsge `0'
    else if `"`sub'"' == "link"                            macsim_link `0'
    else if inlist(`"`sub'"', "backtest", "oos")           macsim_backtest `0'
    else if `"`sub'"' == "panel"                           macsim_panel `0'
    else if `"`sub'"' == "xt"                              macsim_xt `0'
    else if `"`sub'"' == "xtcheck"                         macsim_xtcheck `0'
    else if `"`sub'"' == "xtgraph"                         macsim_xtgraph `0'
    else if `"`sub'"' == "breg"                            macsim_breg `0'
    else if `"`sub'"' == "bvar"                            macsim_bvar `0'
    else if `"`sub'"' == "data"                            macsim_data `0'
    else if `"`sub'"' == "clear"                           mata: _ms_clear()
    else {
        di as err `"unknown subcommand `sub'; see {help macsim}"'
        exit 198
    }
    * post results: those returned by the subcommand, then those staged by the engine
    capture return add
    foreach it of global MS__RLIST {
        local p = strpos(`"`it'"', ":")
        local ty = substr(`"`it'"', 1, `p' - 1)
        local nm = substr(`"`it'"', `p' + 1, .)
        if "`ty'" == "s" {
            capture return scalar `nm' = scalar(MSR_`nm')
        }
        else if "`ty'" == "m" {
            capture return matrix `nm' = MSR_`nm'
        }
        else if "`ty'" == "l" {
            capture return local `nm' `"${MSR_`nm'}"'
        }
    }
    mata: _ms_rclean()
end


* ---------------------------------------------------------------------
*  Panels: run any macsim command (or an estimation command) country by country
* ---------------------------------------------------------------------
program define macsim_panel, rclass
    _on_colon_parse `0'
    local cmd `"`s(after)'"'
    local 0 `"`s(before)'"'
    syntax [, STUB(string) UNITs(string) ESTopts(string) QUIetly]
    if `"`cmd'"' == "" {
        di as err "syntax is  macsim panel [, stub() units()]: command"
        exit 198
    }
    capture quietly xtset
    if _rc | "`r(panelvar)'" == "" {
        di as err "data must be {bf:xtset} with a panel identifier and a time variable"
        di as err "(macsim data creates iso, cid and year and runs {bf:xtset cid year})"
        exit 459
    }
    local pv `r(panelvar)'
    local tv `r(timevar)'
    gettoken w1 : cmd, parse(" ,:")
    local ismac = ("`w1'" == "macsim")
    * DSGE estimation (dsge, dsgenl, bayes: dsge) is imported with macsim dsge
    local isdsge = inlist("`w1'", "dsge", "dsgenl") | ("`w1'" == "bayes" & regexm(`"`cmd'"', ":[ ]*dsge"))
    local isest = !`ismac' | regexm(`"`cmd'"', "^[ ]*macsim +(breg|bvar|xt) ")
    if !`ismac' & "`stub'" == "" {
        di as err "estimation commands need stub(): each country's model is kept in its own file"
        exit 198
    }
    if `ismac' & "`estopts'" != "" {
        di as err "estopts() is used only with estimation commands"
        exit 198
    }
    quietly levelsof `pv', local(all)
    local ulist
    foreach u of local all {
        local un : label (`pv') `u'
        if `"`units'"' == "" | `: list un in units' | `: list u in units' {
            local ulist `ulist' `u'
        }
    }
    if "`ulist'" == "" {
        di as err "no panel unit selected"
        exit 198
    }
    tempvar sel
    tempfile master done one
    quietly gen byte `sel' = 0
    foreach u of local ulist {
        quietly replace `sel' = 1 if `pv' == `u'
    }
    quietly save `"`master'"'
    quietly keep if `sel' == 0
    quietly save `"`done'"', emptyok
    local nok 0
    local nfail 0
    local failed
    local mlist
    foreach u of local ulist {
        local un : label (`pv') `u'
        local key = strtoname("`un'")
        quietly use `"`master'"', clear
        quietly keep if `pv' == `u'
        quietly tsset `tv'
        di as txt _n "{hline 70}" _n "{res}`un'{txt}  (`pv' = `u')" _n "{hline 70}"
        local rc 0
        if "`stub'" != "" {
            local fn `"`stub'_`key'.mdl"'
            capture confirm file `"`fn'"'
            if !_rc quietly macsim load using `"`fn'"'
            else quietly macsim create `key'
        }
        if "`quietly'" != "" capture quietly `cmd'
        else capture noisily `cmd'
        local rc = _rc
        * coefficients of every unit, returned as r(b_unit)
        if `isest' & !`rc' {
            capture matrix MSPb_`key' = e(b)
            if !_rc local mlist `mlist' b_`key'
        }
        if !`ismac' & !`rc' {
            local imp estimates
            if `isdsge' local imp dsge
            if "`quietly'" != "" capture quietly macsim `imp', `estopts'
            else capture noisily macsim `imp', `estopts'
            local rc = _rc
        }
        if !`rc' {
            foreach r in M stats elast backtest path eig explain A1 {
                local ok 0
                mata: st_local("ok", strofreal(rows(st_matrix("r(`r')")) > 0))
                if `ok' {
                    matrix MSP`r'_`key' = r(`r')
                    local mlist `mlist' `r'_`key'
                }
            }
        }
        if !`rc' & "`stub'" != "" {
            capture quietly macsim save using `"`fn'"', replace
            local rc = _rc
        }
        if `rc' {
            di as err "  `un': stopped with error r(`rc')"
            local ++nfail
            local failed `failed' `un'
        }
        else local ++nok
        quietly replace `pv' = `u' if missing(`pv')
        capture drop `sel'
        quietly save `"`one'"', replace
        quietly use `"`done'"', clear
        quietly append using `"`one'"'
        quietly save `"`done'"', replace
    }
    quietly use `"`done'"', clear
    capture drop `sel'
    sort `pv' `tv'
    quietly xtset `pv' `tv'
    di as txt _n "macsim panel: " as res `nok' as txt " units completed, " as res `nfail' as txt " failed"
    if `nfail' di as err "  failed: `failed'"
    foreach r of local mlist {
        return matrix `r' = MSP`r'
    }
    return scalar N_units = `nok'
    return scalar N_failed = `nfail'
    return local units `"`ulist'"'
    return local failed `"`failed'"'
end

* ---------------------------------------------------------------------
*  Panel estimation: pooled, FE, RE, BE, Driscoll-Kraay, difference and system GMM,
*  dynamic FE, mean group, CCE mean group, pooled mean group, quantile (Canay)
* ---------------------------------------------------------------------
program define macsim_xt, eclass
    syntax varlist(min=1 ts) [if] [in], METhod(string) [LR(varlist) SR(varlist ts) ///
        CSLags(integer 0) LAGs(integer 1) Quantile(real 0.5) GMMopts(string) VCE(string) ///
        STUB(string) LABel(name) noIMPort]
    local method = strlower("`method'")
    local ok fe re be pooled dk gmm sysgmm dfe mg cce pmg ebayes qreg
    if !`: list method in ok' {
        di as err "method() must be one of: `ok'"
        exit 198
    }
    capture quietly xtset
    if _rc | "`r(panelvar)'" == "" {
        di as err "data must be {bf:xtset}"
        exit 459
    }
    local pv `r(panelvar)'
    local tv `r(timevar)'
    gettoken y xvars : varlist
    if "`lr'" != "" {
        if !inlist("`method'", "pmg", "mg", "cce", "dfe", "ebayes") {
            di as err "lr() is used with methods pmg, mg, cce, ebayes and dfe"
            exit 198
        }
        if "`xvars'" != "" {
            di as err "with lr(), give the dependent variable only and put short-run terms in sr()"
            exit 198
        }
        foreach v of local lr {
            if strpos("`v'", ".") {
                di as err "lr() variables must be plain variable names (levels)"
                exit 198
            }
        }
        if strpos("`y'", ".") {
            di as err "with lr(), the dependent variable must be a plain variable name (the model is written for D.`y')"
            exit 198
        }
        local dep D.`y'
        local rhs L.`y'
        foreach v of local lr {
            local rhs `rhs' L.`v'
        }
        local klr : word count `lr'
        local rhs `rhs' `sr'
    }
    else {
        if "`method'" == "pmg" {
            di as err "pmg requires the long-run regressors in lr()"
            exit 198
        }
        if "`sr'" != "" {
            di as err "sr() is used together with lr()"
            exit 198
        }
        local dep `y'
        local rhs `xvars'
        local klr 0
    }
    marksample touse, novarlist
    markout `touse' `dep' `rhs'
    local vopt
    if "`vce'" != "" local vopt vce(`vce')
    if "`method'" == "pooled" {
        if "`vce'" == "" local vopt vce(cluster `pv')
        regress `dep' `rhs' if `touse', `vopt'
    }
    else if inlist("`method'", "fe", "re") {
        xtreg `dep' `rhs' if `touse', `method' `vopt'
    }
    else if "`method'" == "be" {
        xtreg `dep' `rhs' if `touse', be
    }
    else if "`method'" == "dk" {
        capture which xtscc
        if _rc {
            di as err "Driscoll-Kraay standard errors use xtscc: {cmd:ssc install xtscc}"
            exit 199
        }
        xtscc `dep' `rhs' if `touse', fe
    }
    else if "`method'" == "gmm" {
        xtabond `dep' `rhs' if `touse', lags(`lags') twostep vce(robust) `gmmopts'
        estat abond
    }
    else if "`method'" == "sysgmm" {
        xtdpdsys `dep' `rhs' if `touse', lags(`lags') twostep vce(robust) `gmmopts'
        estat abond
    }
    else if "`method'" == "dfe" {
        if "`vce'" == "" local vopt vce(cluster `pv')
        xtreg `dep' `rhs' if `touse', fe `vopt'
        if `klr' > 0 {
            di as txt _n "Long-run coefficients (dynamic fixed effects):"
            local nl
            foreach v of local lr {
                local nl `nl' (`v': -_b[L.`v']/_b[L.`y'])
            }
            nlcom `nl'
        }
    }
    else if "`method'" == "qreg" {
        if `quantile' <= 0 | `quantile' >= 1 {
            di as err "quantile() must be between 0 and 1"
            exit 198
        }
        tempvar ai ya
        quietly xtreg `dep' `rhs' if `touse', fe
        quietly predict double `ai' if e(sample), u
        quietly gen double `ya' = `dep' - `ai'
        di as txt _n "Panel quantile regression with fixed effects (Canay 2011 two-step), quantile " as res `quantile'
        qreg `ya' `rhs' if `touse' & !missing(`ya'), quantile(`quantile') `vopt'
        ereturn local depvar "`dep'"
        ereturn local title "Panel quantile regression, Canay two-step, q = `quantile'"
    }
    else {
        * native mean group estimators
        tsrevar `dep'
        local ydv `r(varlist)'
        tsrevar `rhs'
        local xtv `r(varlist)'
        local xnames `rhs'
        local ncsa 0
        if "`method'" == "cce" {
            * cross-section averages of the dependent variable and regressors, and their lags
            local cs
            foreach v in `ydv' `xtv' {
                tempvar m
                quietly bysort `tv': egen double `m' = mean(`v') if `touse'
                local cs `cs' `m'
            }
            sort `pv' `tv'
            quietly xtset `pv' `tv'
            local csl `cs'
            forvalues p = 1/`cslags' {
                foreach m of local cs {
                    tempvar ml
                    quietly gen double `ml' = L`p'.`m'
                    local csl `csl' `ml'
                }
            }
            markout `touse' `csl'
            local ncsa : word count `csl'
            local xtv `xtv' `csl'
            forvalues j = 1/`ncsa' {
                local xnames `xnames' _csa`j'
            }
        }
        local mtitle = cond("`method'" == "mg", "Mean group (Pesaran-Smith)", ///
            cond("`method'" == "cce", "Common correlated effects mean group (Pesaran 2006)", ///
            cond("`method'" == "ebayes", "Empirical Bayes (Swamy mean, shrunk unit coefficients)", "Pooled mean group")))
        di as txt _n "`mtitle' estimation of `dep'"
        capture matrix drop MSX_theta
        capture matrix drop MSX_Vtheta
        local ms_hausman
        mata: _ms_xtmg("`ydv'", "`xtv'", "`xnames'", "`pv'", "`tv'", "`touse'", "`method'", `klr', `ncsa')
        tempname b V
        matrix `b' = MSX_b
        matrix `V' = MSX_V
        quietly count if `touse'
        local nobs = r(N)
        ereturn post `b' `V', depname(`=strtoname("`dep'")') obs(`nobs') esample(`touse')
        ereturn local cmd "macsim_xt"
        ereturn local method "`method'"
        ereturn local depvar "`dep'"
        ereturn local title "`mtitle'"
        ereturn scalar N_g = scalar(MSX_Ng)
        ereturn scalar cd = scalar(MSX_cd)
        ereturn scalar cd_p = scalar(MSX_cdp)
        ereturn matrix b_i = MSX_bi
        ereturn matrix ids = MSX_ids
        capture ereturn matrix theta = MSX_theta
        capture ereturn matrix V_theta = MSX_Vtheta
        if "`ms_hausman'" != "" & "`ms_hausman'" != "." ereturn scalar hausman = `ms_hausman'
        di as txt _n "Mean of the unit coefficients (`mtitle'):"
        ereturn display
        if `ncsa' > 0 di as txt "(cross-section averages estimated unit by unit and not reported)"
    }
    ereturn local macsim_method "`method'"
    if "`import'" != "" exit
    local lopt
    if "`label'" != "" local lopt label(`label')
    * the estimates become model equations: one common model, or one model per unit
    if "`stub'" == "" {
        di as txt _n "Adding the equation to the model in memory:"
        macsim estimates, `lopt'
        exit
    }
    if !inlist("`method'", "mg", "cce", "pmg", "ebayes") {
        di as err "stub() (unit-specific models) is available with methods mg, cce, pmg and ebayes"
        exit 198
    }
    tempname BI IDS bb
    matrix `BI' = e(b_i)
    matrix `IDS' = e(ids)
    local cn : colnames `BI'
    di as txt _n "Adding unit-specific equations to `stub'_{it:unit}.mdl:"
    forvalues r = 1/`=rowsof(`BI')' {
        local u = `IDS'[`r', 1]
        local un : label (`pv') `u'
        local key = strtoname("`un'")
        local fn `"`stub'_`key'.mdl"'
        capture confirm file `"`fn'"'
        if !_rc quietly macsim load using `"`fn'"'
        else quietly macsim create `key'
        matrix `bb' = `BI'[`r', 1...]
        matrix colnames `bb' = `cn'
        di as txt "  `un': " _c
        macsim estimates, bmatrix(`bb') `lopt'
        quietly macsim save using `"`fn'"', replace
    }
end

* ---------------------------------------------------------------------
*  Panel data check: which units have complete data over a period
* ---------------------------------------------------------------------
program define macsim_xtcheck, rclass
    syntax varlist(numeric), FROM(string) TO(string) [DROP]
    capture quietly xtset
    if _rc | "`r(panelvar)'" == "" {
        di as err "data must be {bf:xtset}"
        exit 459
    }
    local pv `r(panelvar)'
    local tv `r(timevar)'
    local f = `from'
    local t = `to'
    local delta = r(tdelta)
    if "`delta'" == "" | "`delta'" == "." local delta 1
    local need = (`t' - `f')/`delta' + 1
    tempvar inr bad nbad nyr
    quietly gen byte `inr' = inrange(`tv', `f', `t')
    quietly gen byte `bad' = 0
    foreach v of local varlist {
        quietly replace `bad' = 1 if `inr' & missing(`v')
    }
    quietly bysort `pv': egen long `nbad' = total(`bad')
    quietly by `pv': egen long `nyr' = total(`inr')
    quietly levelsof `pv', local(all)
    local kept
    local dropped
    di as txt _n "Complete data for {res}`varlist'{txt} from " as res "`from'" as txt " to " as res "`to'" as txt ":"
    foreach u of local all {
        local un : label (`pv') `u'
        quietly summarize `nbad' if `pv' == `u', meanonly
        local nb = r(max)
        quietly summarize `nyr' if `pv' == `u', meanonly
        local ny = r(max)
        if `nb' == 0 & `ny' >= `need' local kept `kept' `un'
        else {
            local dropped `dropped' `un'
            di as txt "  {res}`un'{txt}: " `nb' " missing values, " `ny' " of " `need' " periods present"
        }
    }
    di as txt "  complete: " as res `: word count `kept'' as txt " units; incomplete: " as res `: word count `dropped'' as txt " units"
    if "`drop'" != "" & "`dropped'" != "" {
        quietly drop if `nbad' > 0 | `nyr' < `need'
        sort `pv' `tv'
        quietly xtset `pv' `tv'
        di as txt "  (incomplete units dropped)"
    }
    sort `pv' `tv'
    return scalar N_kept = `: word count `kept''
    return scalar N_dropped = `: word count `dropped''
    return local kept `"`kept'"'
    return local dropped `"`dropped'"'
end

* ---------------------------------------------------------------------
*  Data: World Bank WDI and IMF WEO into a country-year panel
* ---------------------------------------------------------------------
program define macsim_data
    gettoken src 0 : 0, parse(" ,")
    local src = strlower("`src'")
    if "`src'" == "wdi" _ms_data_wdi `0'
    else if "`src'" == "weo" _ms_data_weo `0'
    else if "`src'" == "get" _ms_data_get `0'
    else if "`src'" == "catalog" _ms_data_catalog
    else if inlist("`src'", "import", "use", "load") _ms_data_import `0'
    else if inlist("`src'", "show", "list", "browse") _ms_data_show `0'
    else {
        di as err "macsim data: use import, get, show, catalog, wdi or weo"
        exit 198
    }
end

* ---------------------------------------------------------------------
*  macsim data get: one command for all sources. Concepts (gdp, pie, debt, rl, ...)
*  are looked up in a catalog of sources in order of preference; series are
*  harmonised (country codes, years), spliced across sources, gap-filled and
*  returned as one country-year panel.
* ---------------------------------------------------------------------
program define _ms_catalog, rclass
    args c
    local s
    local k rate
    local d
    if "`c'" == "gdp"    {
        local s weo:NGDP_R wdi:NY.GDP.MKTP.KN
        local k level
        local d "Real GDP, national currency"
    }
    else if "`c'" == "g"      {
        local s weo:NGDP_RPCH wdi:NY.GDP.MKTP.KD.ZG
        local d "Real GDP growth, %"
    }
    else if "`c'" == "pie"    {
        local s weo:PCPIPCH wdi:FP.CPI.TOTL.ZG
        local d "CPI inflation, %"
    }
    else if "`c'" == "rev"    {
        local s weo:GGR_NGDP wdi:GC.REV.XGRT.GD.ZS
        local d "Government revenue, % of GDP"
    }
    else if "`c'" == "expd"   {
        local s weo:GGX_NGDP wdi:GC.XPN.TOTL.GD.ZS
        local d "Government expenditure, % of GDP"
    }
    else if "`c'" == "debt"   {
        local s weo:GGXWDG_NGDP wdi:GC.DOD.TOTL.GD.ZS
        local d "Government gross debt, % of GDP"
    }
    else if "`c'" == "cab"    {
        local s weo:BCA_NGDPD wdi:BN.CAB.XOKA.GD.ZS
        local d "Current account balance, % of GDP"
    }
    else if "`c'" == "poil"   {
        local s weo:POILAPSP
        local k level
        local d "Crude oil price, US$ per barrel"
    }
    else if "`c'" == "cons"   {
        local s wdi:NE.CON.PRVT.KN
        local k level
        local d "Household consumption, constant LCU"
    }
    else if "`c'" == "inv"    {
        local s wdi:NE.GDI.TOTL.KN
        local k level
        local d "Gross capital formation, constant LCU"
    }
    else if "`c'" == "gov"    {
        local s wdi:NE.CON.GOVT.KN
        local k level
        local d "Government consumption, constant LCU"
    }
    else if "`c'" == "xgs"    {
        local s wdi:NE.EXP.GNFS.KN
        local k level
        local d "Exports of goods and services, constant LCU"
    }
    else if "`c'" == "imp"    {
        local s wdi:NE.IMP.GNFS.KN
        local k level
        local d "Imports of goods and services, constant LCU"
    }
    else if "`c'" == "gdppc"  {
        local s wdi:NY.GDP.PCAP.KD
        local k level
        local d "GDP per capita, constant US$"
    }
    else if "`c'" == "pop"    {
        local s wdi:SP.POP.TOTL
        local k level
        local d "Population"
    }
    else if "`c'" == "exr"    {
        local s wdi:PA.NUS.FCRF
        local k level
        local d "Official exchange rate, LCU per US$"
    }
    else if "`c'" == "lrate"  {
        local s wdi:FR.INR.LEND
        local d "Lending interest rate, %"
    }
    else if "`c'" == "unemp"  {
        local s wdi:SL.UEM.TOTL.ZS
        local d "Unemployment, % of labour force"
    }
    else if "`c'" == "trade"  {
        local s wdi:NE.TRD.GNFS.ZS
        local d "Trade, % of GDP"
    }
    else if "`c'" == "fdi"    {
        local s wdi:BX.KLT.DINV.WD.GD.ZS
        local d "FDI net inflows, % of GDP"
    }
    else if "`c'" == "credit" {
        local s wdi:FS.AST.PRVT.GD.ZS
        local d "Domestic credit to private sector, % of GDP"
    }
    else if "`c'" == "m2"     {
        local s wdi:FM.LBL.BMNY.GD.ZS
        local d "Broad money, % of GDP"
    }
    else if "`c'" == "remit"  {
        local s wdi:BX.TRF.PWKR.DT.GD.ZS
        local d "Personal remittances received, % of GDP"
    }
    else if "`c'" == "oilrent" {
        local s wdi:NY.GDP.PETR.RT.ZS
        local d "Oil rents, % of GDP"
    }
    else if "`c'" == "ge"     {
        local s wdi:GOV_WGI_GE_EST wdi:GE.EST
        local d "Government effectiveness (WGI estimate)"
    }
    else if "`c'" == "cc"     {
        local s wdi:GOV_WGI_CC_EST wdi:CC.EST
        local d "Control of corruption (WGI estimate)"
    }
    else if "`c'" == "rl"     {
        local s wdi:GOV_WGI_RL_EST wdi:RL.EST
        local d "Rule of law (WGI estimate)"
    }
    else if "`c'" == "rq"     {
        local s wdi:GOV_WGI_RQ_EST wdi:RQ.EST
        local d "Regulatory quality (WGI estimate)"
    }
    else if "`c'" == "pv"     {
        local s wdi:GOV_WGI_PV_EST wdi:PV.EST
        local d "Political stability (WGI estimate)"
    }
    else if "`c'" == "va"     {
        local s wdi:GOV_WGI_VA_EST wdi:VA.EST
        local d "Voice and accountability (WGI estimate)"
    }
    return local sources `s'
    return local kind `k'
    return local desc `"`d'"'
end

program define _ms_data_catalog
    di as txt _n "Concepts available to {cmd:macsim data get} (sources in order of preference)"
    di as txt "{hline 92}"
    foreach c in gdp g pie rev expd debt cab poil cons inv gov xgs imp gdppc pop exr lrate ///
        unemp trade fdi credit m2 remit oilrent ge cc rl rq pv va {
        _ms_catalog `c'
        di as res %-8s "`c'" as txt %-46s `"`r(desc)'"' as txt "`r(sources)'"
    }
    di as txt "{hline 92}"
    di as txt "weo: IMF World Economic Outlook (weo_panel.dta, installed with macsim, or the WEO file in weofile())"
    di as txt "wdi: World Bank WDI and WGI, downloaded with wbopendata"
    di as txt "Any other series: wdi:CODE=name or weo:CODE=name, e.g. wdi:SL.TLF.CACT.ZS=lfp"
end

* WEO codes held in weo_panel.dta and the variables that hold them
program define _ms_weo_bundled, rclass
    args code
    local v
    if "`code'" == "NGDP_R"      local v gdp
    if "`code'" == "NGDP_RPCH"   local v g
    if "`code'" == "PCPIPCH"     local v pie
    if "`code'" == "GGR_NGDP"    local v rev
    if "`code'" == "GGX_NGDP"    local v expd
    if "`code'" == "GGXWDG_NGDP" local v debt
    if "`code'" == "BCA_NGDPD"   local v cab
    if "`code'" == "POILAPSP"    local v poil
    return local var `v'
end

* fetch one series into a file with iso (unless world), year and _msv
program define _ms_fetch, rclass
    syntax , src(string) code(string) file(string) [COUntries(string) YEARs(string) WEOfile(string) ///
        LFILE(string) CANDs(string)]
    local ok 0
    local world 0
    if "`code'" == "POILAPSP" & "`src'" != "local" local world 1
    preserve
    if "`src'" == "local" {
        * the user's own data (macsim data import, or from() in macsim data get)
        quietly use `"`lfile'"', clear
        foreach c of local cands {
            if !`ok' {
                capture confirm numeric variable `c', exact
                if !_rc {
                    keep iso year `c'
                    rename `c' _msv
                    local ok 1
                }
            }
        }
    }
    else if "`src'" == "weo" {
        if `"`weofile'"' != "" {
            capture confirm file `"`weofile'"'
            if !_rc {
                if `world' capture quietly _ms_data_weo using `"`weofile'"', sheet("Commodity Prices") indicators(`code') names(_msv) world clear
                else capture quietly _ms_data_weo using `"`weofile'"', indicators(`code') names(_msv) countries(`countries') clear
                if !_rc {
                    capture confirm variable _msv
                    if !_rc {
                        if `world' keep year _msv
                        else keep iso year _msv
                        local ok 1
                    }
                }
            }
        }
        if !`ok' {
            _ms_weo_bundled `code'
            local bv `r(var)'
            if "`bv'" != "" {
                capture findfile weo_panel.dta
                if !_rc {
                    quietly use `"`r(fn)'"', clear
                    if `world' {
                        keep year `bv'
                        quietly duplicates drop year, force
                    }
                    else keep iso year `bv'
                    rename `bv' _msv
                    local ok 1
                }
            }
        }
    }
    else if "`src'" == "wdi" {
        capture which wbopendata
        if !_rc {
            local cty `countries'
            local cty : subinstr local cty "UVK" "XKX", word all
            local cty : subinstr local cty "WBG" "PSE", word all
            capture quietly _ms_data_wdi, indicators(`code') names(_msv) countries(`cty') years(`years') clear
            if !_rc {
                capture confirm variable _msv
                if !_rc {
                    quietly replace iso = "UVK" if iso == "XKX"
                    quietly replace iso = "WBG" if iso == "PSE"
                    keep iso year _msv
                    local ok 1
                }
            }
        }
    }
    if `ok' {
        quietly drop if missing(_msv)
        if _N == 0 local ok 0
    }
    if `ok' quietly save `"`file'"', replace
    restore
    return scalar ok = `ok'
    return scalar world = `world'
end

program define _ms_data_get
    syntax anything(name=items id="concepts"), [COUntries(string) YEARs(string) WEOfile(string) ///
        noWDI OFFline FROM(string) FROMONLY SHEET(string) FILL(string) HOLD(string) HOLDALL noFLags MERGE CLEAR]
    if "`fill'" == "" local fill ipolate
    if !inlist("`fill'", "ipolate", "none") {
        di as err "fill() must be ipolate or none"
        exit 198
    }
    if "`offline'" != "" local wdi nowdi
    if "`fromonly'" != "" & `"`from'"' == "" {
        di as err "fromonly requires from()"
        exit 198
    }
    * the user's own file: imported once, harmonised, and searched first for every series
    local lfile
    if `"`from'"' != "" {
        local cc = strupper("`countries'")
        local uopt
        if `: word count `cc'' == 1 local uopt unit(`cc')
        local shopt
        if `"`sheet'"' != "" local shopt sheet(`"`sheet'"')
        tempfile lf
        preserve
        di as txt _n `"Reading `from' (offline)"'
        _ms_data_import using `"`from'"', `uopt' `shopt' fill(none) clear
        capture confirm variable iso
        local r1 = _rc
        capture confirm variable year
        if `r1' | _rc {
            restore
            di as err "from(): the file must identify the countries (or give one country in countries()) and the years"
            exit 459
        }
        capture drop cid
        if "`countries'" == "" quietly levelsof iso, local(countries) clean
        if "`years'" == "" {
            quietly summarize year
            local years `r(min)':`r(max)'
        }
        quietly save `"`lf'"'
        restore
        local lfile `"`lf'"'
    }
    if "`years'" == "" local years 1990:2031
    gettoken y1 y2 : years, parse(":")
    local y2 : subinstr local y2 ":" ""
    capture confirm integer number `y1'
    local r1 = _rc
    capture confirm integer number `y2'
    if `r1' | _rc | `y2' < `y1' {
        di as err "years() must be first:last, e.g. years(1990:2031)"
        exit 198
    }
    local histend = real(substr(c(current_date), -4, 4)) - 1
    tempfile cur skel f
    _ms_data_pre, `merge' `clear' cur(`"`cur'"')
    * the countries: those requested, or every WEO country
    if "`countries'" == "" {
        capture findfile weo_panel.dta
        if _rc {
            di as err "give the countries in countries() (ISO codes)"
            exit 198
        }
        preserve
        quietly use iso using `"`r(fn)'"', clear
        quietly levelsof iso, local(countries) clean
        restore
    }
    local countries = strupper("`countries'")
    local nc : word count `countries'
    local nt = `y2' - `y1' + 1
    * country-year skeleton
    clear
    quietly set obs `=`nc'*`nt''
    quietly gen str3 iso = ""
    quietly gen int year = `y1' + mod(_n - 1, `nt')
    local i 0
    foreach c of local countries {
        local ++i
        quietly replace iso = "`c'" if ceil(_n/`nt') == `i'
    }
    quietly replace iso = strtrim(iso)
    quietly save `"`skel'"'
    local made
    di as txt _n "{hline 78}"
    di as txt %-10s "variable" %-48s "source" "coverage"
    di as txt "{hline 78}"
    foreach it of local items {
        * catalog concept, or src:CODE[=name]
        local kind rate
        local desc
        if strpos("`it'", ":") {
            gettoken s rest : it, parse(":")
            local rest = substr("`rest'", 2, .)
            local s = strlower("`s'")
            local nm
            if strpos("`rest'", "=") {
                gettoken code nm : rest, parse("=")
                local nm = substr("`nm'", 2, .)
            }
            else local code `rest'
            if "`nm'" == "" local nm = strlower(strtoname("`code'"))
            if !inlist("`s'", "wdi", "weo") {
                di as err "`it': source must be wdi or weo"
                exit 198
            }
            local srcs `s':`code'
            local desc "`s' `code'"
            if "`s'" == "weo" & "`code'" == "POILAPSP" local kind level
        }
        else {
            local nm `it'
            _ms_catalog `it'
            local srcs `r(sources)'
            local kind `r(kind)'
            local desc `"`r(desc)'"'
            if "`srcs'" == "" & `"`lfile'"' == "" {
                di as err "`it' is not in the catalog; see {cmd:macsim data catalog}, or give wdi:CODE=name or weo:CODE=name, or read your own file with from()"
                exit 198
            }
            if "`srcs'" == "" local desc "`it'"
        }
        capture confirm name `nm'
        if _rc {
            di as err "`nm' is not a valid variable name"
            exit 198
        }
        * candidates for the series in the user's own file: the name asked for, and its codes
        local cands `nm'
        foreach sc of local srcs {
            gettoken s code : sc, parse(":")
            local code = substr("`code'", 2, .)
            local cands `cands' `=strlower(strtoname("`code'"))'
        }
        if `"`lfile'"' != "" {
            if "`fromonly'" != "" local srcs local:`nm'
            else local srcs local:`nm' `srcs'
        }
        local used
        local have 0
        foreach sc of local srcs {
            gettoken s code : sc, parse(":")
            local code = substr("`code'", 2, .)
            if "`s'" == "wdi" & "`wdi'" != "" continue
            * once a series has full history, further sources are not needed
            if `have' {
                quietly count if missing(`nm') & year <= `histend'
                if r(N) == 0 continue, break
            }
            _ms_fetch, src(`s') code(`code') file(`"`f'"') countries(`countries') years(`y1':`=min(`y2', `histend')') weofile(`"`weofile'"') ///
                lfile(`"`lfile'"') cands(`cands')
            if !r(ok) continue
            local world = r(world)
            if `world' quietly merge m:1 year using `"`f'"', keep(master match) nogenerate
            else quietly merge 1:1 iso year using `"`f'"', keep(master match) nogenerate
            local fv = substr("_f_`nm'", 1, 32)
            if !`have' {
                rename _msv `nm'
                local have 1
                if "`flags'" == "" {
                    capture drop `fv'
                    quietly gen byte `fv' = 0 if !missing(`nm')
                }
            }
            else {
                * splice: fill the gaps of the series with the next source
                if "`kind'" == "level" {
                    tempvar np rt
                    quietly bysort iso: egen long `np' = count(`nm')
                    quietly replace `nm' = _msv if missing(`nm') & `np' == 0
                    quietly by iso: egen double `rt' = mean(`nm'/_msv)
                    quietly replace `nm' = _msv*`rt' if missing(`nm') & `rt' < .
                    drop `np' `rt'
                }
                else quietly replace `nm' = _msv if missing(`nm')
                drop _msv
                if "`flags'" == "" quietly replace `fv' = 3 if missing(`fv') & !missing(`nm')
            }
            local used `used' `s':`code'
        }
        if !`have' {
            quietly gen double `nm' = .
            di as res %-10s "`nm'" as err "not available from: `srcs'"
            continue
        }
        * interior gaps by linear interpolation within each country
        if "`fill'" == "ipolate" {
            tempvar ip
            sort iso year
            quietly by iso: ipolate `nm' year, gen(`ip')
            quietly replace `nm' = `ip' if missing(`nm')
            drop `ip'
            if "`flags'" == "" quietly replace `fv' = 1 if missing(`fv') & !missing(`nm')
        }
        local hv 0
        if "`holdall'" != "" local hv 1
        if `: list nm in hold' local hv 1
        if `hv' {
            sort iso year
            quietly by iso: replace `nm' = `nm'[_n-1] if missing(`nm') & _n > 1
            if "`flags'" == "" quietly replace `fv' = 2 if missing(`fv') & !missing(`nm')
        }
        if "`flags'" == "" {
            label define msflag 0 "data" 1 "interpolated" 2 "held forward" 3 "other source", replace
            label values `fv' msflag
            label variable `fv' "source of `nm': 0 data, 1 interpolated, 2 held, 3 other source"
        }
        label variable `nm' `"`desc' (`used')"'
        quietly count if !missing(`nm')
        local pc = 100*r(N)/_N
        di as res %-10s "`nm'" as txt %-48s "`used'" as res %5.1f `pc' as txt "% of country-years" ///
            cond(`hv', " (held to `y2')", "")
        local made `made' `nm'
        quietly save `"`skel'"', replace
    }
    di as txt "{hline 78}"
    if "`merge'" != "" {
        tempfile new
        quietly save `"`new'"'
        quietly use `"`cur'"', clear
        capture drop cid
        quietly merge 1:1 iso year using `"`new'"', nogenerate update replace
    }
    capture drop cid
    quietly encode iso, gen(cid)
    order iso cid year
    sort cid year
    quietly xtset cid year
    di as txt "panel: " as res `nc' as txt " countries, " as res `y1' as txt "-" as res `y2' ///
        as txt "; check completeness with {cmd:macsim xtcheck}"
end

program define _ms_data_wdi
    syntax , INDicators(string) [COUntries(string) NAMes(string) YEARs(string) MERGE CLEAR]
    capture which wbopendata
    if _rc {
        di as err "macsim data wdi uses the World Bank's wbopendata command; install it with"
        di as err "  {cmd:ssc install wbopendata}"
        exit 199
    }
    tempfile cur
    _ms_data_pre, `merge' `clear' cur(`"`cur'"')
    if "`merge'" == "" local cur
    local ind = subinstr(strtrim(stritrim(`"`indicators'"')), " ", ";", .)
    local cty = subinstr(strtrim(stritrim(`"`countries'"')), " ", ";", .)
    local opts
    if "`cty'" != "" local opts `opts' country(`cty')
    if "`years'" != "" local opts `opts' year(`years')
    wbopendata, indicator(`ind') `opts' long clear nometadata
    capture confirm variable countrycode
    if _rc {
        di as err "wbopendata did not return countrycode; check the indicator codes"
        exit 498
    }
    local keep
    local i 0
    foreach c in `=subinstr("`ind'", ";", " ", .)' {
        local ++i
        local v = strlower(subinstr("`c'", ".", "_", .))
        capture confirm variable `v'
        if _rc {
            di as txt "  (indicator `c' not returned)"
            continue
        }
        local nn : word `i' of `names'
        if "`nn'" != "" {
            rename `v' `nn'
            local v `nn'
        }
        label variable `v' "WDI `c'"
        local keep `keep' `v'
    }
    if "`keep'" == "" {
        di as err "none of the indicators was returned"
        exit 498
    }
    rename countrycode iso
    keep iso year `keep'
    quietly drop if missing(iso) | missing(year)
    _ms_data_post, cur(`"`cur'"') vars(`keep')
end

program define _ms_data_weo
    syntax using/ , INDicators(string) [COUntries(string) NAMes(string) SHEET(string) WORLD MERGE CLEAR]
    if "`sheet'" == "" local sheet Countries
    tempfile cur
    _ms_data_pre, `merge' `clear' cur(`"`cur'"')
    if "`merge'" == "" local cur
    local ext = strlower(substr(`"`using'"', strrpos(`"`using'"', ".") + 1, .))
    if "`ext'" == "xlsx" {
        import excel using `"`using'"', sheet("`sheet'") clear allstring
    }
    else {
        import delimited using `"`using'"', clear varnames(nonames) stringcols(_all) delimiters(tab)
    }
    foreach v of varlist _all {
        local h = strtrim(`v'[1])
        if regexm(`"`h'"', "^[12][0-9][0-9][0-9]$") rename `v' y`h'
        else if inlist(`"`h'"', "COUNTRY.ID", "ISO") rename `v' iso
        else if inlist(`"`h'"', "INDICATOR.ID", "WEO Subject Code") rename `v' code
        else drop `v'
    }
    capture confirm variable iso code
    if _rc {
        di as err "the file does not look like a WEO database file (no COUNTRY.ID/ISO and INDICATOR.ID columns)"
        exit 498
    }
    capture describe y*
    if _rc {
        di as err "no year columns found in the WEO file"
        exit 498
    }
    quietly drop in 1
    tempvar k
    quietly gen byte `k' = 0
    foreach c of local indicators {
        quietly replace `k' = 1 if code == "`c'"
    }
    quietly keep if `k' == 1
    if "`countries'" != "" & "`world'" == "" {
        quietly replace `k' = 0
        foreach c of local countries {
            quietly replace `k' = 1 if iso == "`c'"
        }
        quietly keep if `k' == 1
    }
    drop `k'
    if _N == 0 {
        di as err "no rows match the indicators and countries requested"
        exit 498
    }
    quietly destring y*, replace force ignore(",")
    quietly duplicates drop iso code, force
    quietly reshape long y, i(iso code) j(year)
    quietly reshape wide y, i(iso year) j(code) string
    local keep
    local i 0
    foreach c of local indicators {
        local ++i
        capture confirm variable y`c'
        if _rc {
            di as txt "  (indicator `c' not found)"
            continue
        }
        local nn : word `i' of `names'
        if "`nn'" == "" local nn = strlower(strtoname("`c'"))
        rename y`c' `nn'
        label variable `nn' "IMF WEO `c'"
        local keep `keep' `nn'
    }
    keep iso year `keep'
    if "`world'" != "" {
        quietly keep if iso == "G001" | iso == "001"
        drop iso
        quietly duplicates drop year, force
    }
    _ms_data_post, cur(`"`cur'"') vars(`keep') `world'
end

* checks before loading data; saves the data in memory when merging
program define _ms_data_pre
    syntax , cur(string) [MERGE CLEAR]
    if "`merge'" != "" & "`clear'" != "" {
        di as err "options merge and clear may not be combined"
        exit 198
    }
    if "`merge'" != "" {
        capture confirm variable iso year
        if _rc {
            di as err "merge requires a panel in memory with variables iso and year (as created by macsim data)"
            exit 111
        }
        quietly save `"`cur'"'
    }
    else if "`clear'" == "" & (c(changed) | _N > 0) {
        di as err "data in memory would be lost; specify clear or merge"
        exit 4
    }
end

* merge with the panel in memory (if requested), encode the country and xtset
program define _ms_data_post
    syntax , vars(string) [cur(string) WORLD]
    if `"`cur'"' != "" {
        tempfile new
        quietly save `"`new'"'
        quietly use `"`cur'"', clear
        if "`world'" != "" quietly merge m:1 year using `"`new'"', nogenerate update replace
        else quietly merge 1:1 iso year using `"`new'"', nogenerate update replace
    }
    else if "`world'" != "" {
        di as txt "(world series loaded without countries; use merge to add them to a country panel)"
        sort year
        quietly tsset year
        exit
    }
    capture drop cid
    quietly encode iso, gen(cid)
    order iso cid year
    sort cid year
    quietly xtset cid year
    * same years for every country, so that every country can be solved over the same period
    quietly tsfill, full
    quietly bysort cid (iso): replace iso = iso[_N] if iso == ""
    sort cid year
    quietly xtset cid year
    quietly levelsof iso, local(cl) clean
    di as txt "panel: " as res `: word count `cl'' as txt " countries (" as res "`cl'" as txt "), years " ///
        as res year[1] as txt " to " as res year[_N]
    di as txt "variables: " as res "`vars'"
end

* ---------------------------------------------------------------------
*  Engine loader
* ---------------------------------------------------------------------
program define _ms_ensure
    capture mata: _ms_complete()
    if !_rc exit
    * remove any functions left by an earlier, incomplete compilation
    capture mata drop _ms*()
    capture mata drop msmodel()
    capture mata drop msctx()
    quietly findfile lmacsim.mata
    local fn `"`r(fn)'"'
    capture run `"`fn'"'
    local rc = _rc
    capture mata: _ms_complete()
    if !_rc & !`rc' exit
    if !`rc' local rc 3000
    * compilation failed: compile again with every line echoed so the
    * statement Mata rejects is printed directly above the error message
    capture mata drop _ms*()
    capture mata drop msmodel()
    capture mata drop msctx()
    local lf `"`c(tmpdir)'macsim_compile.log"'
    capture log close _msdiag
    quietly log using `"`lf'"', text replace name(_msdiag)
    capture noisily do `"`fn'"'
    quietly log close _msdiag
    di as err _n "macsim: the Mata engine failed to compile (error r(`rc'))."
    di as err "The statement Mata rejected is printed just above the error message."
    di as err `"A full compile log was saved to `lf'"'
    exit `rc'
end

* ---------------------------------------------------------------------
*  Time handling
* ---------------------------------------------------------------------
program define _ms_tsinfo
    capture quietly tsset
    if _rc {
        di as err "data must be {bf:tsset} before using macsim"
        exit 459
    }
    if "`r(panelvar)'" != "" {
        di as err "macsim works with a single time series; panel data are not supported"
        exit 459
    }
    local tv `r(timevar)'
    local delta = r(tdelta)
    quietly sort `tv'
    capture assert abs(`tv' - `tv'[_n-1] - `delta') < 1e-8 if _n > 1
    if _rc {
        di as err "time variable `tv' has gaps; use {bf:tsfill} or {bf:tsappend}"
        exit 459
    }
    c_local timevar `tv'
end

program define _ms_obsof
    args lname expr tv
    tempname val
    capture scalar `val' = `expr'
    if _rc {
        local f : format `tv'
        local u = substr("`f'", 3, 1)
        if strpos("`f'", "%t") == 1 & "`u'" != "c" {
            capture scalar `val' = t`u'(`expr')
        }
        if _rc {
            di as err `"cannot interpret period `expr'"'
            exit 198
        }
    }
    quietly count if `tv' < `val'
    local o = r(N) + 1
    if `o' > _N {
        di as err `"period `expr' is beyond the end of the data; use {bf:tsappend}"'
        exit 198
    }
    if `tv'[`o'] != `val' {
        di as err `"period `expr' not found in `tv'"'
        exit 198
    }
    c_local `lname' `o'
end

* resolve begin(), end(), periods() into observation numbers b and e
program define _ms_range
    syntax , tv(string) [BEGin(string) END(string) PERiods(string) default(string)]
    mata: _ms_getlists()
    if `"`begin'"' != "" {
        _ms_obsof b `"`begin'"' `tv'
    }
    else {
        tempvar mm
        quietly gen byte `mm' = 0
        foreach v of local endog {
            quietly replace `mm' = 1 if missing(`v')
        }
        quietly replace `mm' = 0 if _n <= `maxlag'
        quietly count if `mm' == 0
        local b .
        forvalues i = 1/`=_N' {
            if `mm'[`i'] == 1 {
                local b `i'
                continue, break
            }
        }
        if "`b'" == "." {
            if "`default'" == "history" local b = `maxlag' + 1
            else {
                di as err "no missing values of endogenous variables; specify begin()"
                exit 198
            }
        }
    }
    if `"`end'"' != "" {
        _ms_obsof e `"`end'"' `tv'
    }
    else if `"`periods'"' != "" {
        local e = `b' + `periods' - 1
        if `e' > _N {
            di as err "periods() extends beyond the data; use {bf:tsappend}"
            exit 198
        }
    }
    else local e = _N
    if `e' < `b' {
        di as err "end of period precedes beginning"
        exit 198
    }
    c_local b `b'
    c_local e `e'
end

* last observation with complete data on all endogenous variables
program define _ms_histend
    args lname
    mata: _ms_getlists()
    tempvar ok
    quietly gen byte `ok' = 1
    foreach v of local endog {
        quietly replace `ok' = 0 if missing(`v')
    }
    local h 0
    forvalues i = 1/`=_N' {
        if `ok'[`i'] == 1 local h `i'
    }
    c_local `lname' `h'
end

* ---------------------------------------------------------------------
*  Model definition
* ---------------------------------------------------------------------
program define macsim_create
    syntax [name(name=mname)]
    if "`mname'" == "" local mname macsim
    mata: _ms_create("`mname'")
    di as txt "(new macsim model {res:`mname'} created)"
end

program define macsim_eq
    gettoken type 0 : 0
    if trim(`"`0'"') == "" {
        di as err "equation text required"
        exit 198
    }
    mata: _ms_addeq(st_local("0"), `type')
end

program define macsim_param
    local s `"`0'"'
    local s : subinstr local s "," " ", all
    while strpos(`"`s'"', " =") {
        local s : subinstr local s " =" "=", all
    }
    while strpos(`"`s'"', "= ") {
        local s : subinstr local s "= " "=", all
    }
    if trim(`"`s'"') == "" {
        di as err "syntax: macsim param name = value [name = value ...]"
        exit 198
    }
    tempname val
    foreach tok of local s {
        local k = strpos(`"`tok'"', "=")
        if `k' == 0 {
            di as err `"`tok': expected name=value"'
            exit 198
        }
        local nm = substr(`"`tok'"', 1, `k'-1)
        local ex = substr(`"`tok'"', `k'+1, .)
        capture scalar `val' = `ex'
        if _rc | missing(`val') {
            di as err `"invalid value for parameter `nm': `ex'"'
            exit 198
        }
        mata: _ms_setparam("`nm'", st_numscalar("`val'"))
    }
end

program define macsim_exog
    if trim(`"`0'"') == "" {
        di as err "variable names required"
        exit 198
    }
    mata: _ms_declexog(st_local("0"))
end

program define macsim_drop
    syntax name(name=lab)
    mata: _ms_dropeq("`lab'")
    di as txt "(equation {res:`lab'} dropped)"
end

program define macsim_estimates
    syntax [namelist(name=enames)] [, LABel(name) PREfix(name) ADDterm(string) ///
        BMATrix(string) VMATrix(string) CHOLesky noSHOCKs]
    if "`cholesky'" != "" & "`shocks'" != "" {
        di as err "options cholesky and noshocks may not be combined"
        exit 198
    }
    local shk = cond("`cholesky'" != "", "cholesky", cond("`shocks'" != "", "none", ""))
    if "`enames'" == "" {
        local ms_newvars
        mata: _ms_fromest("`label'", "`prefix'", st_local("addterm"), st_local("bmatrix"), st_local("vmatrix"), "`shk'")
        _ms_mkzero `ms_newvars'
        exit
    }
    if "`label'" != "" & `: word count `enames'' > 1 {
        di as err "label() allowed with a single set of estimates only"
        exit 198
    }
    tempname hold
    capture _estimates hold `hold', copy restore nullok
    foreach en of local enames {
        quietly estimates restore `en'
        local ms_newvars
        mata: _ms_fromest("`label'", "`prefix'", st_local("addterm"), st_local("bmatrix"), st_local("vmatrix"), "`shk'")
        _ms_mkzero `ms_newvars'
    }
    capture _estimates unhold `hold'
end

* create variables that do not exist yet, set to zero (shock and state variables)
program define _ms_mkzero
    foreach v of local 0 {
        capture confirm variable `v', exact
        if _rc {
            quietly gen double `v' = 0
            label variable `v' "macsim: created at zero"
        }
    }
end

* linear solution of an estimated DSGE model (dsge, dsgenl, bayes: dsge)
program define macsim_dsge
    syntax [, PREfix(string)]
    if "`prefix'" != "" {
        capture confirm name `prefix'x
        if _rc {
            di as err "prefix() must be the start of a valid name"
            exit 198
        }
    }
    tempname G H
    capture quietly estat policy
    if _rc {
        di as err "macsim dsge requires results from dsge or dsgenl (estat policy failed)"
        if "`e(prefix)'" == "bayes" | "`e(cmd)'" == "bayes" {
            di as err "after bayes: dsge, solve the model at the posterior means first:"
            di as err "  matrix BM = e(mean), then dsge (...) with {name=value} at those means, option solve"
        }
        exit 301
    }
    capture matrix `G' = r(policy)
    if _rc {
        di as err "estat policy did not return r(policy)"
        exit 301
    }
    capture quietly estat transition
    if _rc {
        di as err "estat transition failed"
        exit 301
    }
    capture matrix `H' = r(transition)
    if _rc {
        di as err "estat transition did not return r(transition)"
        exit 301
    }
    local ms_newvars
    mata: _ms_fromdsge("`G'", "`H'", "`prefix'")
    _ms_mkzero `ms_newvars'
    di as txt "  (variables are deviations from the steady state; shock a state with"
    di as txt "   {cmd:macsim multiplier, shock(shk_}{it:state}{cmd:) transient})"
end

* add a saved model under a prefix: multi-country and multi-sector linking
program define macsim_link
    syntax using/ , PREfix(string) [SHAREd(string)]
    capture confirm name `prefix'x
    if _rc {
        di as err "prefix() must be the start of a valid name, e.g. ng_"
        exit 198
    }
    mata: _ms_link(st_local("using"), "`prefix'", st_local("shared"))
end

* out-of-sample evaluation: rolling-origin dynamic forecasts against a random walk
program define macsim_backtest, rclass
    syntax varlist(min=1 numeric), FROM(string) TO(string) [HORizon(integer 4) ///
        SCenario(name) METhod(string) TOL(real 1e-9) MAXiter(integer 500) SAVing(string)]
    if `horizon' < 1 {
        di as err "horizon() must be at least 1"
        exit 198
    }
    _ms_tsinfo
    _ms_obsof o1 `"`from'"' `timevar'
    _ms_obsof o2 `"`to'"' `timevar'
    if `o2' < `o1' {
        di as err "to() precedes from()"
        exit 198
    }
    mata: _ms_getlists()
    foreach v of local varlist {
        if !`: list v in endog' {
            di as err "`v' is not an endogenous variable of the model"
            exit 198
        }
    }
    local sopt
    if "`scenario'" != "" local sopt scenario(`scenario')
    local mopt
    if "`method'" != "" local mopt method(`method')
    tempfile res
    tempname pf
    quietly postfile `pf' str32 var int h double(origin actual fcast naive) using `"`res'"'
    local nfc 0
    forvalues o = `o1'/`o2' {
        local b = `o' + 1
        if `b' > _N continue, break
        local e = min(`o' + `horizon', _N)
        local tb = `timevar'[`b']
        local te = `timevar'[`e']
        capture quietly macsim solve, begin(`tb') end(`te') suffix(_mbt) `sopt' `mopt' tol(`tol') maxiter(`maxiter') replace
        if _rc {
            di as txt "  (origin " `timevar'[`o'] ": model could not be solved; skipped)"
            continue
        }
        local ++nfc
        foreach v of local varlist {
            forvalues k = 1/`horizon' {
                local j = `o' + `k'
                if `j' > _N continue, break
                post `pf' ("`v'") (`k') (`timevar'[`o']) (`v'[`j']) (`v'_mbt[`j']) (`v'[`o'])
            }
        }
    }
    postclose `pf'
    foreach v of local endog {
        capture drop `v'_mbt
    }
    if `nfc' == 0 {
        di as err "no forecast could be computed"
        exit 498
    }
    tempname T
    preserve
    quietly use `"`res'"', clear
    quietly drop if missing(actual) | missing(fcast) | missing(naive)
    if _N == 0 {
        di as err "no forecast has a matching outturn in the data"
        exit 498
    }
    quietly gen double em = actual - fcast
    quietly gen double en = actual - naive
    quietly gen double dl = em^2 - en^2
    local rn
    local nr 0
    foreach v of local varlist {
        forvalues k = 1/`horizon' {
            quietly count if var == "`v'" & h == `k'
            local n = r(N)
            if `n' < 2 continue
            tempvar u dd
            quietly gen double `u' = em^2 if var == "`v'" & h == `k'
            quietly summarize `u', meanonly
            local rm = sqrt(r(mean))
            quietly replace `u' = abs(em) if var == "`v'" & h == `k'
            quietly summarize `u', meanonly
            local mae = r(mean)
            quietly replace `u' = en^2 if var == "`v'" & h == `k'
            quietly summarize `u', meanonly
            local rn0 = sqrt(r(mean))
            * Diebold-Mariano test on squared-error loss, Bartlett long-run variance
            * with h-1 lags and the Harvey-Leybourne-Newbold correction
            quietly summarize dl if var == "`v'" & h == `k', meanonly
            local db = r(mean)
            quietly gen double `dd' = dl - `db' if var == "`v'" & h == `k'
            sort var h origin
            quietly replace `u' = `dd'^2
            quietly summarize `u', meanonly
            local lrv = r(sum)/`n'
            forvalues q = 1/`=`k'-1' {
                quietly replace `u' = cond(var == var[_n-`q'] & h == h[_n-`q'], `dd'*`dd'[_n-`q'], .)
                quietly summarize `u', meanonly
                local lrv = `lrv' + 2*(1 - `q'/`k')*r(sum)/`n'
            }
            if `lrv' <= 0 {
                quietly replace `u' = `dd'^2
                quietly summarize `u', meanonly
                local lrv = r(sum)/`n'
            }
            local dm = .
            local pv = .
            if `lrv' > 0 & `lrv' < . {
                local dm = `db'/sqrt(`lrv'/`n')
                local adj = (`n' + 1 - 2*`k' + `k'*(`k'-1)/`n')/`n'
                if `adj' > 0 local dm = `dm'*sqrt(`adj')
                local pv = 2*ttail(`n'-1, abs(`dm'))
            }
            local u1 = cond(`rn0' > 0, `rm'/`rn0', .)
            matrix `T' = nullmat(`T') \ (`n', `rm', `mae', `rn0', `u1', `dm', `pv')
            local rn `rn' `v':h`k'
            local ++nr
            drop `u' `dd'
        }
    }
    if `"`saving'"' != "" {
        quietly save `saving'
    }
    restore
    if `nr' == 0 {
        di as err "too few forecasts to evaluate; widen from()-to()"
        exit 498
    }
    matrix colnames `T' = N RMSE MAE RMSE_rw U_rw DM p_DM
    matrix rownames `T' = `rn'
    di as txt _n "Out-of-sample evaluation: " as res `nfc' as txt " forecast origins, " ///
        as res "`from'" as txt " to " as res "`to'" as txt ", horizons 1 to " as res `horizon'
    di as txt "Dynamic forecasts with exogenous variables at their actual values;"
    di as txt "benchmark: random walk (no change from the forecast origin)."
    matlist `T', format(%10.4g) border(rows) lines(eq)
    di as txt "U_rw < 1: the model beats the random walk. DM < 0 with small p_DM: the gain is significant"
    di as txt "(Diebold-Mariano with the Harvey-Leybourne-Newbold correction, squared-error loss)."
    return matrix backtest = `T'
    return scalar origins = `nfc'
    return scalar horizon = `horizon'
end

program define macsim_describe, rclass
    mata: _ms_describe()
end

program define macsim_blocks, rclass
    syntax [, DOT(string) replace]
    mata: _ms_blocks_ado()
end

program define macsim_save
    syntax using/ [, replace]
    mata: _ms_save(st_local("using"), "`replace'" != "")
end

program define macsim_load
    syntax using/ [, add]
    mata: _ms_load(st_local("using"), "`add'" != "")
end

program define macsim_import
    gettoken fmt 0 : 0
    local fmt = strlower("`fmt'")
    if !inlist("`fmt'", "eviews", "modelflow", "macsim") {
        di as err "import format must be eviews, modelflow or macsim"
        exit 198
    }
    syntax using/ [, PREServe add]
    if "`fmt'" == "macsim" {
        mata: _ms_load(st_local("using"), "`add'" != "")
        exit
    }
    mata: _ms_import("`fmt'", st_local("using"), "`preserve'" == "", "`add'" != "")
end

program define macsim_export
    gettoken fmt 0 : 0
    local fmt = strlower("`fmt'")
    if !inlist("`fmt'", "eviews", "modelflow", "macsim", "dynare") {
        di as err "export format must be eviews, modelflow, dynare or macsim"
        exit 198
    }
    syntax using/ [, replace]
    if "`fmt'" == "macsim" {
        mata: _ms_save(st_local("using"), "`replace'" != "")
        exit
    }
    mata: _ms_export("`fmt'", st_local("using"), "`replace'" != "")
end

* ---------------------------------------------------------------------
*  Scenarios
* ---------------------------------------------------------------------
program define macsim_scenario, rclass
    gettoken nm 0 : 0, parse(" ,")
    if "`nm'" == "list" | "`nm'" == "" {
        mata: _ms_scen_list()
        exit
    }
    if "`nm'" == "drop" {
        syntax name(name=scn)
        mata: _ms_scen_drop("`scn'")
        di as txt "(scenario {res:`scn'} dropped)"
        exit
    }
    syntax [, OVERride(string) FIX(string) TARget(string) ADDfactor(string) PARam(string) replace]
    if "`replace'" != "" mata: _ms_scen_drop("`nm'")
    foreach item of local override {
        _ms_split2 "`item'" a b
        if "`b'" == "" {
            di as err "override(): use exogvar=newvar"
            exit 198
        }
        confirm numeric variable `b'
        mata: _ms_scen_add("`nm'", "over", "`a'", "`b'", "")
    }
    foreach item of local fix {
        _ms_split2 "`item'" a b
        if "`b'" != "" confirm numeric variable `b'
        mata: _ms_scen_add("`nm'", "fix", "`a'", "`b'", "")
    }
    foreach item of local target {
        local item : subinstr local item ":" "=", all
        local item : subinstr local item "=" " ", all
        tokenize `item'
        if "`3'" == "" | "`4'" != "" {
            di as err "target(): use targetvar=pathvar:instrument"
            exit 198
        }
        confirm numeric variable `2'
        mata: _ms_scen_add("`nm'", "target", "`1'", "`2'", "`3'")
    }
    foreach item of local addfactor {
        _ms_split2 "`item'" a b
        if "`b'" == "" {
            di as err "addfactor(): use endogvar=afvar"
            exit 198
        }
        confirm numeric variable `b'
        mata: _ms_scen_add("`nm'", "af", "`a'", "`b'", "")
    }
    tempname val
    foreach item of local param {
        _ms_split2 "`item'" a b
        capture scalar `val' = `b'
        if _rc | missing(`val') {
            di as err "param(): use name=value"
            exit 198
        }
        local b : di %21.0g `val'
        local b = trim("`b'")
        mata: _ms_scen_add("`nm'", "param", "`a'", "`b'", "")
    }
    di as txt "(scenario {res:`nm'} defined)"
end

program define _ms_split2
    args item an bn
    local k = strpos(`"`item'"', "=")
    if `k' {
        c_local `an' = substr(`"`item'"', 1, `k'-1)
        c_local `bn' = substr(`"`item'"', `k'+1, .)
    }
    else {
        c_local `an' `item'
        c_local `bn'
    }
end

* ---------------------------------------------------------------------
*  Solving
* ---------------------------------------------------------------------
program define macsim_solve, rclass
    syntax [, SCenario(name) BEGin(string) END(string) PERiods(string) SUFfix(string) ///
        METhod(string) RE(string) TERMinal(string) TOL(real 1e-9) MAXiter(integer 500)    ///
        DAMP(real 0) STATic ACTual replace]
    _ms_tsinfo
    _ms_range, tv(`timevar') begin(`begin') end(`end') periods(`periods')
    if "`suffix'" == "" {
        if "`scenario'" == "" local suffix _base
        else local suffix _`scenario'
    }
    local maxiter `maxiter'
    mata: _ms_solve_ado()
    local tb = `timevar'[`b']
    local te = `timevar'[`e']
    local f : format `timevar'
    di as txt "Model solved " as res "`=trim(string(`tb', "`f'"))'" as txt " to " ///
        as res "`=trim(string(`te', "`f'"))'" as txt " using " as res "${MSR_method}" ///
        as txt "; results in {res:<var>`suffix'}"
    return scalar b = `tb'
    return scalar e = `te'
    return local suffix "`suffix'"
    return local scenario "`scenario'"
end

program define macsim_addfactor, rclass
    syntax [, HBEGin(string) HEND(string) RULE(string) RHO(real 0.7) FEND(string)]
    _ms_tsinfo
    mata: _ms_getlists()
    if "`hbegin'" != "" _ms_obsof hb `"`hbegin'"' `timevar'
    else local hb = `maxlag' + 1
    if "`hend'" != "" _ms_obsof he `"`hend'"' `timevar'
    else _ms_histend he
    if `he' < `hb' {
        di as err "no complete history to compute add-factors"
        exit 198
    }
    if "`rule'" == "" local rule hold
    if !inlist("`rule'", "zero", "hold", "decay", "none") {
        di as err "rule() must be zero, hold, decay or none"
        exit 198
    }
    local fb .
    local fe .
    if "`rule'" != "none" & `he' < _N {
        local fb = `he' + 1
        if "`fend'" != "" _ms_obsof fe `"`fend'"' `timevar'
        else local fe = _N
    }
    mata: _ms_af_ado()
end

program define macsim_validate, rclass
    syntax [, BEGin(string) END(string) STATic ADDfactors VARs(string) SUFfix(string) replace ///
        METhod(string) RE(string) TERMinal(string) TOL(real 1e-9) MAXiter(integer 500) DAMP(real 0)]
    _ms_tsinfo
    mata: _ms_getlists()
    if "`begin'" != "" _ms_obsof b `"`begin'"' `timevar'
    else local b = `maxlag' + 1
    if "`end'" != "" _ms_obsof e `"`end'"' `timevar'
    else _ms_histend e
    mata: _ms_validate_ado()
end

program define macsim_stochastic, rclass
    syntax [, REPs(integer 200) SCenario(name) BEGin(string) END(string) PERiods(string) ///
        RESiduals(string) COEFficients LEVel(cilevel) HBEGin(string) HEND(string)        ///
        SUFfix(string) replace SEED(string)                                               ///
        METhod(string) RE(string) TERMinal(string) TOL(real 1e-9) MAXiter(integer 500) DAMP(real 0)]
    _ms_tsinfo
    _ms_range, tv(`timevar') begin(`begin') end(`end') periods(`periods')
    mata: _ms_getlists()
    if "`hbegin'" != "" _ms_obsof hb `"`hbegin'"' `timevar'
    else local hb = `maxlag' + 1
    if "`hend'" != "" _ms_obsof he `"`hend'"' `timevar'
    else local he = `b' - 1
    if "`residuals'" == "" local residuals bootstrap
    if !inlist("`residuals'", "bootstrap", "normal") {
        di as err "residuals() must be bootstrap or normal"
        exit 198
    }
    if "`seed'" != "" set seed `seed'
    mata: _ms_stoch_ado()
end

program define macsim_multiplier, rclass
    syntax , SHock(string) [SIZE(real 1) PCTShock PCTResponse TRANSient SCenario(name) ///
        BEGin(string) END(string) PERiods(string) VARs(string) GENerate(name) replace    ///
        METhod(string) RE(string) TERMinal(string) TOL(real 1e-9) MAXiter(integer 500) DAMP(real 0)]
    _ms_tsinfo
    _ms_range, tv(`timevar') begin(`begin') end(`end') periods(`periods')
    local pctresponse `pctresponse'
    mata: _ms_mult_ado()
end

program define macsim_attribute, rclass
    syntax [anything(name=vars)] , ALT(name) [BASE(name) BEGin(string) END(string) PERiods(string) ///
        DECOMPosition(string) METhod(string) RE(string) TERMinal(string) TOL(real 1e-9)            ///
        MAXiter(integer 500) DAMP(real 0)]
    _ms_tsinfo
    _ms_range, tv(`timevar') begin(`begin') end(`end') periods(`periods')
    if "`decomposition'" == "" local decomposition shapley
    if !inlist("`decomposition'", "shapley", "oneatatime") {
        di as err "decomposition() must be shapley or oneatatime"
        exit 198
    }
    mata: _ms_attrib_ado()
end

program define macsim_explain, rclass
    syntax name(name=var) , [FROM(string) TO(string) BEGin(string) END(string) PERiods(string)]
    _ms_tsinfo
    _ms_range, tv(`timevar') begin(`begin') end(`end') periods(`periods') default(history)
    if "`from'" == "" & "`to'" == "" {
        di as err "specify from() and/or to() with solution suffixes (empty means actual data)"
        exit 198
    }
    mata: _ms_explain_ado()
end

program define macsim_control, rclass
    syntax , INSTruments(string) TARgets(string) [SMooth(string) SCenario(name) BEGin(string) ///
        END(string) PERiods(string) SUFfix(string) replace ITERate(integer 100)                  ///
        METhod(string) RE(string) TERMinal(string) TOL(real 1e-9) MAXiter(integer 500) DAMP(real 0)]
    _ms_tsinfo
    _ms_range, tv(`timevar') begin(`begin') end(`end') periods(`periods')
    if "`suffix'" == "" local suffix _opt
    local ctrliter `iterate'
    mata: _ms_control_ado()
end

program define macsim_stability, rclass
    syntax [, AT(string) SUFfix(string) LEVels]
    _ms_tsinfo
    if "`at'" != "" _ms_obsof t `"`at'"' `timevar'
    else _ms_histend t
    if "`t'" == "0" {
        di as err "specify at()"
        exit 198
    }
    mata: _ms_stability_ado()
end

program define macsim_sensitivity, rclass
    syntax [, PARams(string) VARs(string) STEP(real 1) SCenario(name) BEGin(string) END(string) ///
        PERiods(string) METhod(string) RE(string) TERMinal(string) TOL(real 1e-9)                ///
        MAXiter(integer 500) DAMP(real 0)]
    _ms_tsinfo
    _ms_range, tv(`timevar') begin(`begin') end(`end') periods(`periods')
    mata: _ms_sens_ado()
end

* ---------------------------------------------------------------------
*  Reporting and graphs
* ---------------------------------------------------------------------
program define macsim_report
    syntax using/ , VARs(string) [SCenarios(string) BEGin(string) END(string) ///
        PCTdev(string) FORMAT(string) replace]
    _ms_tsinfo
    if "`scenarios'" == "" local scenarios base
    if "`format'" == "" local format %12.3f
    local keep `timevar'
    foreach v of local vars {
        foreach s of local scenarios {
            if "`s'" == "actual" local nm `v'
            else local nm `v'_`s'
            confirm numeric variable `nm'
            local keep `keep' `nm'
        }
    }
    local ext = strlower(substr(`"`using'"', strrpos(`"`using'"', ".") + 1, .))
    preserve
    quietly {
        keep `keep'
        if "`begin'" != "" {
            _ms_obsof b `"`begin'"' `timevar'
            if `b' > 1 drop in 1/`=`b'-1'
        }
        if "`end'" != "" {
            _ms_obsof e `"`end'"' `timevar'
            if `e' < _N drop in `=`e'+1'/l
        }
        if "`pctdev'" != "" {
            foreach v of local vars {
                foreach s of local scenarios {
                    if "`s'" != "`pctdev'" & "`s'" != "actual" {
                        replace `v'_`s' = 100*(`v'_`s'/`v'_`pctdev' - 1)
                        label variable `v'_`s' "`v' `s' (% dev. from `pctdev')"
                    }
                }
            }
        }
        format `keep' `format'
        format `timevar' `: format `timevar''
        if inlist("`ext'", "xlsx", "xls") {
            export excel using `"`using'"', firstrow(variables) `replace'
        }
        else if "`ext'" == "csv" {
            export delimited using `"`using'"', `replace' datafmt
        }
        else if "`ext'" == "docx" {
            tostring `timevar', replace usedisplayformat force
            putdocx begin
            putdocx paragraph
            putdocx text ("Model results")
            putdocx table tbl = data(`keep'), varnames
            putdocx save `"`using'"', `replace'
        }
        else {
            noisily di as err "report file must be .xlsx, .xls, .csv or .docx"
            exit 198
        }
    }
    restore
    di as txt `"(results written to {res:`using'})"'
end

program define macsim_graph
    syntax varname [, SCenarios(string) BAND(string) NOBAND BEGin(string) END(string) ///
        ACTual TItle(string) SAVing(string) NAME(string) UNITs(string) COMmon *]
    * panel data: one panel per country (small multiples)
    capture quietly xtset
    if !_rc & "`r(panelvar)'" != "" {
        _ms_graph_panel `varlist', pv(`r(panelvar)') tv(`r(timevar)') scenarios(`scenarios') band(`band') `noband' ///
            begin(`begin') end(`end') `actual' title(`title') saving(`saving') name(`name') units(`units') `common' `options'
        exit
    }
    if "`units'" != "" {
        di as err "units() is used with panel data"
        exit 198
    }
    _ms_tsinfo
    local v `varlist'
    local plots
    local lab
    local i 0
    local ifc
    if "`begin'" != "" {
        _ms_obsof b `"`begin'"' `timevar'
        local ifc "if _n >= `b'"
    }
    if "`end'" != "" {
        _ms_obsof e `"`end'"' `timevar'
        if "`ifc'" == "" local ifc "if _n <= `e'"
        else local ifc "`ifc' & _n <= `e'"
    }
    if "`noband'" == "" {
        capture confirm numeric variable `v'`band'_lo `v'`band'_hi
        if !_rc {
            * the band starts from the last actual value, so it joins the history
            tempvar blo bhi
            quietly gen double `blo' = `v'`band'_lo
            quietly gen double `bhi' = `v'`band'_hi
            quietly replace `blo' = `v' if missing(`blo') & !missing(F.`v'`band'_lo) & !missing(`v')
            quietly replace `bhi' = `v' if missing(`bhi') & !missing(F.`v'`band'_hi) & !missing(`v')
            local plots `plots' (rarea `blo' `bhi' `timevar' `ifc', color(gs13%70) lwidth(none))
            local ++i
            local lab `lab' `i' "band"
        }
    }
    if "`actual'" != "" | "`scenarios'" == "" {
        local plots `plots' (line `v' `timevar' `ifc', lcolor(black) lwidth(medthick))
        local ++i
        local lab `lab' `i' "actual"
    }
    foreach s of local scenarios {
        confirm numeric variable `v'_`s'
        * each projection starts from the last actual value, so the lines join without a gap
        tempvar sv
        quietly gen double `sv' = `v'_`s'
        quietly replace `sv' = `v' if missing(`sv') & !missing(F.`v'_`s') & !missing(`v')
        local plots `plots' (line `sv' `timevar' `ifc', lwidth(medthick))
        local ++i
        local lab `lab' `i' "`s'"
    }
    if "`title'" == "" local title "`v'"
    local sv
    if `"`saving'"' != "" local sv saving(`saving')
    local nm
    if "`name'" != "" local nm name(`name')
    twoway `plots', title("`title'") legend(order(`lab') rows(1)) xtitle("") `sv' `nm' `options'
end

* ---------------------------------------------------------------------
*  Templates
* ---------------------------------------------------------------------
program define macsim_template
    syntax name(name=tname) [, clear]
    local tname = strlower("`tname'")
    if !inlist("`tname'", "qpm", "nk", "oilsoe", "dsa", "climate") {
        di as err "templates available: qpm, nk, oilsoe, dsa, climate"
        exit 198
    }
    if c(changed) & "`clear'" == "" & _N > 0 {
        di as err "data in memory have changed; specify clear"
        exit 4
    }
    _ms_tpl_`tname'
end

* Canonical quarterly projection model (gap form, forward-looking)
program define _ms_tpl_qpm
    clear
    quietly set obs 120
    quietly gen t = tq(1995q1) + _n - 1
    format t %tq
    quietly tsset t
    foreach v in ygap rmci pie rmc rs rrgap zgap shk_y shk_pie shk_rs shk_z rrstar {
        quietly gen double `v' = 0
    }
    label variable ygap  "Output gap (%)"
    label variable pie   "Inflation, deviation from target (% q/q annualized)"
    label variable rs    "Policy rate, deviation from neutral (%)"
    label variable rrgap "Real interest rate gap (%)"
    label variable zgap  "Real exchange rate gap (%, + = depreciation)"
    label variable rmci  "Real monetary conditions index"
    label variable rmc   "Real marginal cost"
    macsim create qpm
    macsim param a1 = 0.50 a2 = 0.20 a3 = 0.20 a4 = 0.70
    macsim param b1 = 0.30 b2 = 0.15 b3 = 0.75
    macsim param g1 = 0.70 g2 = 0.50 g3 = 0.50
    macsim eq gap:     ygap  = a1*L.ygap + a2*F.ygap - a3*rmci + shk_y
    macsim id mci:     rmci  = a4*rrgap + (1-a4)*(-zgap)
    macsim eq phillips: pie  = b1*F.pie + (1-b1)*L.pie + b2*rmc + shk_pie
    macsim id rmc:     rmc   = b3*ygap + (1-b3)*zgap
    macsim eq taylor:  rs    = g1*L.rs + (1-g1)*((1+g2)*F.pie + g3*ygap) + shk_rs
    macsim id rrgap:   rrgap = rs - F.pie
    macsim eq uip:     zgap  = F.zgap - (rrgap - rrstar)/4 + shk_z
    di as txt _n "Template {res:qpm}: canonical quarterly projection model (gap form) loaded."
    di as txt "Data: 1995q1-2024q4, all gaps at steady state (zero). Try:"
    di as txt "  {cmd:macsim multiplier, shock(shk_rs) transient begin(1996q1) end(2024q4) vars(ygap pie rs zgap)}"
end

* Oil-exporting small open economy (illustrative calibration, Nigeria-type structure)
program define _ms_tpl_oilsoe
    clear
    quietly set obs 60
    quietly gen year = 1980 + _n
    quietly tsset year
    quietly gen double tt = year - 1981
    quietly gen double poil     = 35 + 25*sin(tt/4) + 1.2*tt
    quietly gen double qoil     = 2.0 + 0.3*sin(tt/6)
    quietly gen double xno      = 2*1.03^tt
    quietly gen double pistar   = 2.5 + sin(tt/3)
    quietly gen double rstar    = 3 + 1.5*cos(tt/5)
    quietly gen double pitarget = 9
    foreach v in cons inv xoil oilrev tax gov imp gdp pie rate exr rer def debt {
        quietly gen double `v' = .
    }
    quietly replace cons  = 20   in 1/2
    quietly replace inv   = 5    in 1/2
    quietly replace gov   = 4    in 1/2
    quietly replace imp   = 6    in 1/2
    quietly replace rer   = 1    in 1/2
    quietly replace xoil  = 0.365*qoil*poil*0.3*rer in 1/2
    quietly replace gdp   = cons + inv + gov + xno + xoil - imp in 1/2
    quietly replace tax   = 0.05*gdp in 1/2
    quietly replace oilrev = 0.55*xoil in 1/2
    quietly replace def   = gov - oilrev - tax in 1/2
    quietly replace pie   = 12   in 1/2
    quietly replace rate  = 14   in 1/2
    quietly replace exr   = 1    in 1/2
    quietly replace debt  = 10   in 1/2
    macsim create oilsoe
    macsim eq cons:   dln(cons) = 0.016 + 0.6*(ln(gdp) - ln(L.gdp)) - 0.002*(rate - pie - 4)
    macsim eq inv:    dln(inv)  = 1.2*(ln(gdp) - ln(L.gdp)) - 0.004*(rate - pie - 4) + 0.08*(ln(poil) - ln(L.poil))
    macsim id xoil:   xoil   = 0.365*qoil*poil*0.3*rer
    macsim id oilrev: oilrev = 0.55*xoil
    macsim id tax:    tax    = 0.05*gdp
    macsim eq gov:    gov    = 0.4*L.gov + 0.6*(oilrev + tax) + 0.02*L.gdp
    macsim eq imp:    ln(imp) = -1.0 + 0.9*ln(cons + inv + gov) - 0.5*ln(rer)
    macsim id gdp:    gdp    = cons + inv + gov + xno + xoil - imp
    macsim eq pie:    pie    = 4 + 0.5*L.pie + 0.2*pistar + 10*(ln(exr) - ln(L.exr)) + 20*(ln(gdp) - ln(L.gdp) - 0.035)
    macsim eq rate:   rate   = 0.6*L.rate + 0.4*(2 + pie + 0.5*(pie - pitarget))
    macsim eq exr:    dln(exr) = (pie - pistar)/100 - 0.25*(ln(poil) - ln(L.poil)) - 0.003*(rate - pie - rstar + pistar - 2) - 0.1*ln(L.rer)
    macsim id rer:    rer    = L.rer*(exr/L.exr)*(1 + pistar/100)/(1 + pie/100)
    macsim id def:    def    = gov - oilrev - tax
    macsim id debt:   debt   = L.debt*(1 + (rate - pie)/100)/(1 + ln(gdp) - ln(L.gdp)) + def
    * synthetic history 1983-2024 generated by the model with small deterministic disturbances
    quietly gen double _af_cons = 0.004*sin(1.7*tt) if year <= 2024
    quietly gen double _af_inv  = 0.010*cos(1.3*tt) if year <= 2024
    quietly gen double _af_gov  = 0.050*sin(0.9*tt) if year <= 2024
    quietly gen double _af_imp  = 0.010*cos(2.1*tt) if year <= 2024
    quietly gen double _af_pie  = 1.000*sin(1.1*tt) if year <= 2024
    quietly gen double _af_rate = 0.300*cos(0.7*tt) if year <= 2024
    quietly gen double _af_exr  = 0.020*sin(2.3*tt) if year <= 2024
    quietly macsim solve, begin(1983) end(2024) suffix(_gen) replace
    foreach v in cons inv xoil oilrev tax gov imp gdp pie rate exr rer def debt {
        quietly replace `v' = `v'_gen if year >= 1983 & year <= 2024
        quietly drop `v'_gen
    }
    drop _af_* tt
    label variable cons "Real private consumption (N tn)"
    label variable inv "Real investment (N tn)"
    label variable gov "Real government spending (N tn)"
    label variable imp "Real imports (N tn)"
    label variable xoil "Real oil exports (N tn)"
    label variable xno "Real non-oil exports (N tn)"
    label variable gdp "Real GDP (N tn)"
    label variable pie "Inflation (%)"
    label variable rate "Policy rate (%)"
    label variable exr "Nominal exchange rate index (N per US$, 1981=1)"
    label variable rer "Real exchange rate index (+ = depreciation)"
    label variable oilrev "Oil revenue (N tn)"
    label variable tax "Non-oil tax revenue (N tn)"
    label variable def "Fiscal deficit (N tn)"
    label variable debt "Public debt (N tn)"
    label variable poil "Oil price (US$ per barrel)"
    label variable qoil "Oil production (mbpd)"
    label variable pistar "Foreign inflation (%)"
    label variable rstar "Foreign interest rate (%)"
    label variable pitarget "Inflation target (%)"
    di as txt _n "Template {res:oilsoe}: oil-exporting small open economy loaded (14 equations)."
    di as txt "Data: synthetic history 1981-2024 generated by the model; exogenous assumptions to 2040."
    di as txt "Calibration is illustrative: re-estimate the behavioural equations on your own data"
    di as txt "(e.g. WDI, IMF WEO, CBN) with {bf:regress} and {bf:macsim estimates}. Try:"
    di as txt "  {cmd:macsim addfactor}"
    di as txt "  {cmd:macsim solve, begin(2025) end(2040)}"
end

* Public debt sustainability analysis
program define _ms_tpl_dsa
    clear
    quietly set obs 61
    quietly gen year = 1989 + _n
    quietly tsset year
    quietly gen double tt = year - 1990
    quietly gen double growth = 3.5 + 1.5*sin(tt/2.5)
    quietly gen double infl   = 6 + 3*cos(tt/3)
    quietly gen double rfree  = 4 + 1.5*sin(tt/5)
    quietly gen double sfa    = 0.3*sin(tt)
    quietly gen double fshock = 0
    foreach v in irate pb debt intpay {
        quietly gen double `v' = .
    }
    quietly replace irate = 6  in 1
    quietly replace pb    = 0  in 1
    quietly replace debt  = 40 in 1
    quietly replace intpay = 2.2 in 1
    macsim create dsa
    macsim eq irate:  irate  = 0.8*L.irate + 0.2*(rfree + 1.5 + 0.04*max(L.debt - 60, 0))
    macsim eq pb:     pb     = 0.6*L.pb + 0.05*(L.debt - 50) + fshock
    macsim id debt:   debt   = L.debt*(1 + irate/100)/((1 + growth/100)*(1 + infl/100)) - pb + sfa
    macsim id intpay: intpay = (irate/100)*L.debt/((1 + growth/100)*(1 + infl/100))
    quietly gen double _af_irate = 0.25*sin(1.9*tt) if year <= 2024
    quietly gen double _af_pb    = 0.60*cos(1.4*tt) if year <= 2024
    quietly macsim solve, begin(1991) end(2024) suffix(_gen) replace
    foreach v in irate pb debt intpay {
        quietly replace `v' = `v'_gen if year >= 1991 & year <= 2024
        quietly drop `v'_gen
    }
    drop _af_* tt
    label variable debt "Public debt (% of GDP)"
    label variable pb "Primary balance (% of GDP)"
    label variable irate "Effective nominal interest rate (%)"
    label variable intpay "Interest payments (% of GDP)"
    label variable growth "Real GDP growth (%)"
    label variable infl "GDP deflator inflation (%)"
    label variable rfree "Risk-free rate (%)"
    label variable sfa "Stock-flow adjustment (% of GDP)"
    label variable fshock "Discretionary fiscal shock (% of GDP)"
    di as txt _n "Template {res:dsa}: public debt dynamics with fiscal reaction function loaded."
    di as txt "Data: synthetic history 1990-2024; projections 2025-2050. Try:"
    di as txt "  {cmd:macsim stochastic, reps(500) begin(2025) end(2050) seed(12345)}"
    di as txt "  {cmd:macsim graph debt, band() actual}"
end

* Climate-economy module
program define _ms_tpl_climate
    clear
    quietly set obs 101
    quietly gen year = 1999 + _n
    quietly tsset year
    quietly gen double tt = year - 2000
    quietly gen double gpot   = 3.0 - 0.015*tt
    quietly gen double decarb = 1.5
    quietly gen double decarb_policy = cond(year >= 2026, 4.0, 1.5)
    foreach v in ypot dam gdp intens emis conc temp {
        quietly gen double `v' = .
    }
    quietly replace ypot   = 50   in 1
    quietly replace temp   = 0.8  in 1
    quietly replace dam    = 0.00236*temp^2 in 1
    quietly replace gdp    = ypot*(1 - dam) in 1
    quietly replace intens = 0.5  in 1
    quietly replace emis   = intens*gdp in 1
    quietly replace conc   = 370  in 1
    macsim create climate
    macsim id ypot:   ypot   = L.ypot*(1 + gpot/100)
    macsim id dam:    dam    = 0.00236*temp^2
    macsim id gdp:    gdp    = ypot*(1 - dam)
    macsim id intens: intens = L.intens*(1 - decarb/100)
    macsim id emis:   emis   = intens*gdp
    macsim id conc:   conc   = L.conc + 0.058*emis - 0.005*(L.conc - 280)
    macsim eq temp:   temp   = L.temp + 0.1*(3*ln(conc/280)/ln(2) - L.temp)
    quietly gen double _af_temp = 0.03*sin(2.1*tt) if year <= 2024
    quietly macsim solve, begin(2001) end(2024) suffix(_gen) replace
    foreach v in ypot dam gdp intens emis conc temp {
        quietly replace `v' = `v'_gen if year >= 2001 & year <= 2024
        quietly drop `v'_gen
    }
    drop _af_* tt
    macsim scenario policy, override(decarb=decarb_policy)
    label variable gdp "World GDP (US$ tn, constant prices)"
    label variable ypot "Potential GDP before climate damage"
    label variable dam "Climate damage (share of GDP)"
    label variable intens "Emission intensity (GtCO2 per US$ tn)"
    label variable emis "CO2 emissions (GtCO2)"
    label variable conc "Atmospheric CO2 (ppm)"
    label variable temp "Temperature above pre-industrial (C)"
    label variable decarb "Decarbonization rate, baseline (%)"
    label variable decarb_policy "Decarbonization rate, policy (%)"
    di as txt _n "Template {res:climate}: climate-economy model with a {res:policy} scenario loaded."
    di as txt "Data: synthetic history 2000-2024; projections to 2100. Try:"
    di as txt "  {cmd:macsim solve, begin(2025) end(2100)}"
    di as txt "  {cmd:macsim solve, scenario(policy) begin(2025) end(2100)}"
    di as txt "  {cmd:macsim graph temp, scenarios(base policy) actual}"
end

* ---------------------------------------------------------------------
*  macsim data import: read the user's own file offline (Excel, CSV, Stata),
*  whatever its layout, and return a harmonised country-period panel
* ---------------------------------------------------------------------
program define _ms_data_import
    syntax using/ [, SHEET(string) CELLrange(string) CNAMEvar(string) ISOvar(string) TIMEvar(string) ///
        SERies(string) NAMe(string) UNIT(string) COUntries(string) YEARs(string) ISOmap(string) ///
        noCONcepts FILL(string) HOLD(string) HOLDALL noFLags SAVing(string) MERGE CLEAR]
    if "`fill'" == "" local fill ipolate
    if !inlist("`fill'", "ipolate", "none") {
        di as err "fill() must be ipolate or none"
        exit 198
    }
    capture confirm file `"`using'"'
    if _rc {
        di as err `"file `using' not found"'
        exit 601
    }
    tempfile cur
    _ms_data_pre, `merge' `clear' cur(`"`cur'"')
    if "`merge'" == "" local cur
    local ext = strlower(substr(`"`using'"', strrpos(`"`using'"', ".") + 1, .))
    local isdta 0
    if "`ext'" == "dta" {
        quietly use `"`using'"', clear
        local isdta 1
    }
    else if inlist("`ext'", "xlsx", "xls") {
        local sh
        if `"`sheet'"' != "" local sh sheet(`"`sheet'"')
        local cr
        if "`cellrange'" != "" local cr cellrange(`cellrange')
        quietly import excel using `"`using'"', `sh' `cr' clear allstring
    }
    else if inlist("`ext'", "csv", "txt", "tsv", "tab") {
        quietly import delimited using `"`using'"', clear varnames(nonames) stringcols(_all) ///
            encoding("utf-8") bindquote(strict)
    }
    else {
        di as err "file type .`ext' not supported; use .xlsx, .xls, .csv, .txt or .dta"
        exit 198
    }
    if _N == 0 {
        di as err "the file has no data"
        exit 2000
    }
    local bom = ustrunescape("\ufeff")
    * ------------------------------------------------------------------
    * the header row (spreadsheets and text files) and the header of each column
    * ------------------------------------------------------------------
    local nv = c(k)
    local hr 0
    if !`isdta' {
        local need = max(2, ceil(`nv'/2))
        local last = min(30, _N)
        forvalues r = 1/`last' {
            if `hr' == 0 {
                local ne 0
                foreach v of varlist _all {
                    if strtrim(`v'[`r']) != "" local ++ne
                }
                if `ne' >= `need' local hr `r'
            }
        }
        if `hr' == 0 local hr 1
    }
    local ycols
    local vcols
    local fq
    local ciso
    local cname
    local cser
    local clab
    local ctime
    local i 0
    foreach v of varlist _all {
        local ++i
        if `isdta' local h `v'
        else local h = `v'[`hr']
        local h : subinstr local h "`bom'" "", all
        local h = strtrim(`"`h'"')
        local hl = strlower(`"`h'"')
        local hn = strtrim(stritrim(subinstr(subinstr(subinstr(`"`hl'"', "_", " ", .), ".", " ", .), "/", " ", .)))
        local role
        * columns named by the user
        if `"`isovar'"' != "" & `"`hl'"' == strlower(`"`isovar'"') local role iso
        if `"`cnamevar'"' != "" & `"`hl'"' == strlower(`"`cnamevar'"') local role name
        if `"`timevar'"' != "" & `"`hl'"' == strlower(`"`timevar'"') local role time
        if `"`series'"' != "" & `"`hl'"' == strlower(`"`series'"') local role ser
        * origin flags written by macsim are rebuilt, not imported
        if "`role'" == "" & substr(`"`hl'"', 1, 3) == "_f_" local role skip
        * year columns of a wide file: 1990, y1990, _1990, 1990 [YR1990], 1990Q1
        if "`role'" == "" {
            if regexm(`"`hl'"', "^(y|yr|x|_|v)?([12][0-9][0-9][0-9])( ?\[yr[12][0-9][0-9][0-9]\])?$") {
                local role year
                local pj = regexs(2)
                local f A
            }
            else if regexm(`"`hl'"', "^(y|_)?([12][0-9][0-9][0-9])[ -]?q([1-4])$") {
                local role year
                local pj = 10*real(regexs(2)) + real(regexs(3))
                local f Q
            }
            else if regexm(`"`hl'"', "^(y|_)?([12][0-9][0-9][0-9])[ -]?m([01]?[0-9])$") {
                local role year
                local pj = 100*real(regexs(2)) + real(regexs(3))
                local f M
            }
        }
        * identifier columns, by their usual names in WDI, WEO, IFS, OECD, Penn, AfDB and other files
        if "`role'" == "" {
            if inlist(`"`hn'"', "country code", "iso", "iso3", "iso3c", "iso code", "countrycode", "country iso3 code", "countryiso3code") | ///
               inlist(`"`hn'"', "economy code", "country id", "ref area", "iso alpha3", "iso 3", "economy iso3", "iso3 code", "country iso code") {
                local role iso
            }
            else if inlist(`"`hn'"', "country name", "country", "countryname", "economy", "country area", "area", "nation", "country or area") | ///
                    inlist(`"`hn'"', "economy name", "reference area", "location", "country label", "countries", "state", "entity", "country territory") {
                local role name
            }
            else if inlist(`"`hn'"', "series code", "indicator code", "indicator id", "weo subject code", "subject code", "seriescode", "indicatorcode", "series id") | ///
                    inlist(`"`hn'"', "variable code", "measure code", "subject", "code") {
                local role ser
            }
            else if inlist(`"`hn'"', "series name", "indicator name", "subject descriptor", "series", "variable", "indicator", "measure", "variable name") {
                local role lab
            }
            else if inlist(`"`hn'"', "year", "time", "date", "period", "yr", "time period", "obs", "t", "years") {
                local role time
            }
            else if inlist(`"`hn'"', "time code", "scale", "units", "unit", "country series specific notes", "estimates start after", "weo country code", "subject notes", "notes") | ///
                    inlist(`"`hn'"', "flag", "flags", "obs status", "source", "id", "cid", "unit mult", "unit multiplier", "decimals") | ///
                    inlist(`"`hn'"', "frequency", "freq", "currency unit", "currency", "status", "dataflow", "last updated", "base year") {
                local role skip
            }
        }
        if "`role'" == "iso" & "`ciso'" == "" {
            rename `v' _msiso
            local ciso _msiso
        }
        else if "`role'" == "name" & "`cname'" == "" {
            rename `v' _msname
            local cname _msname
        }
        else if "`role'" == "ser" & "`cser'" == "" {
            rename `v' _msser
            local cser _msser
            local serhdr `"`hn'"'
        }
        else if "`role'" == "lab" & "`clab'" == "" {
            rename `v' _mslab
            local clab _mslab
        }
        else if "`role'" == "time" & "`ctime'" == "" {
            rename `v' _mstime
            local ctime _mstime
        }
        else if "`role'" == "year" {
            if "`fq'" != "" & "`fq'" != "`f'" {
                di as err "the file mixes annual, quarterly and monthly columns; import one frequency at a time with cellrange()"
                exit 198
            }
            local fq `f'
            capture rename `v' _msy`pj'
            if !_rc local ycols `ycols' `pj'
            else drop `v'
        }
        else if inlist("`role'", "skip", "iso", "name", "ser", "lab", "time") {
            drop `v'
        }
        else {
            local nmv = strlower(strtoname(`"`h'"'))
            if `isdta' local nmv `v'
            if "`nmv'" == "" | "`nmv'" == "_" local nmv v`i'
            local vcols `vcols' `i'
            local vv`i' `v'
            local vnm`i' `nmv'
            local vhn`i' `"`hn'"'
            local vlab`i' `"`h'"'
            if `isdta' {
                local vl : variable label `v'
                if `"`vl'"' != "" local vlab`i' `"`vl'"'
            }
        }
    }
    if !`isdta' & `hr' > 0 quietly drop in 1/`hr'
    * a column headed "Code" holds ISO codes when every value is a three-letter code
    if `"`serhdr'"' == "code" & "`ciso'" == "" {
        capture confirm string variable _msser
        if !_rc {
            quietly count if !regexm(strtrim(_msser), "^[A-Z][A-Z][A-Z]$") & strtrim(_msser) != ""
            if r(N) == 0 {
                rename _msser _msiso
                local ciso _msiso
                local cser
            }
        }
    }
    * ------------------------------------------------------------------
    * one long file: country, period, series, value
    * ------------------------------------------------------------------
    local wide = (`: word count `ycols'' >= 2)
    if !`wide' & "`ctime'" == "" {
        di as err "cannot find the periods in the file: no year columns (1990, 1991, ...) and no year/time/date column"
        di as err "name the time column with {opt timevar()}, or the country column with {opt cnamevar()} or {opt isovar()}"
        exit 198
    }
    foreach c in _msiso _msname _msser _mslab {
        capture confirm variable `c'
        if _rc quietly gen str1 `c' = ""
        else {
            capture confirm string variable `c'
            if _rc quietly tostring `c', replace usedisplayformat force
            quietly replace `c' = strtrim(`c')
        }
    }
    if `wide' {
        * note and footer lines of files with a series column have no series
        if "`cser'`clab'" != "" quietly drop if _msser == "" & _mslab == ""
        if "`cser'" == "" & "`clab'" != "" quietly replace _msser = _mslab
        local nn = cond("`name'" != "", "`name'", "value")
        quietly replace _msser = "`nn'" if _msser == ""
        foreach i of local vcols {
            capture drop `vv`i''
        }
        capture drop _mstime
        foreach j of local ycols {
            capture confirm string variable _msy`j'
            if !_rc quietly destring _msy`j', replace force ignore(",")
        }
        tempvar row
        quietly gen long `row' = _n
        quietly reshape long _msy, i(`row') j(_msp)
        drop `row'
    }
    else {
        * period column; values in one column per variable (or one value column with a series column)
        * keep the numeric value columns (text columns such as notes are dropped)
        local numc
        foreach i of local vcols {
            local v `vv`i''
            capture confirm string variable `v'
            if !_rc {
                quietly count if strtrim(`v') != ""
                local nne = r(N)
                quietly destring `v', replace force ignore(",")
                quietly count if !missing(`v')
                if r(N) == 0 & `nne' > 0 {
                    drop `v'
                    continue
                }
            }
            local numc `numc' `i'
        }
        if "`numc'" == "" {
            di as err "no numeric value columns found in the file"
            exit 198
        }
        * with a series column, the values are in one column (OBS_VALUE, Value, ...)
        if "`cser'`clab'" != "" & `: word count `numc'' > 1 {
            local pick
            foreach i of local numc {
                if "`pick'" == "" & inlist(`"`vhn`i''"', "obs value", "value", "values", "data", "amount", "observation value") local pick `i'
            }
            if "`pick'" != "" {
                foreach i of local numc {
                    if `i' != `pick' drop `vv`i''
                }
                local numc `pick'
            }
        }
        if "`cser'`clab'" != "" & `: word count `numc'' == 1 {
            if "`cser'" == "" quietly replace _msser = _mslab
            rename `vv`numc'' _msy
        }
        else {
            local j 0
            local keepv
            foreach i of local numc {
                local ++j
                rename `vv`i'' _msy`j'
                local sname`j' `vnm`i''
                local slab`j' `"`vlab`i''"'
                local keepv `keepv' `j'
            }
            tempvar row
            quietly gen long `row' = _n
            quietly reshape long _msy, i(`row') j(_msj)
            drop `row'
            quietly replace _msser = ""
            quietly replace _mslab = ""
            foreach j of local keepv {
                quietly replace _msser = "`sname`j''" if _msj == `j'
                quietly replace _mslab = `"`slab`j''"' if _msj == `j'
            }
            drop _msj
        }
        * periods from the time column
        local tf : format _mstime
        capture confirm string variable _mstime
        if _rc {
            if strpos("`tf'", "%tq") local fq Q
            else if strpos("`tf'", "%tm") local fq M
            else if strpos("`tf'", "%td") | strpos("`tf'", "%tc") {
                if strpos("`tf'", "%tc") quietly replace _mstime = dofc(_mstime)
                quietly replace _mstime = mofd(_mstime)
                local fq M
            }
            else local fq A
            quietly gen double _msp = _mstime
            if "`fq'" == "Q" quietly replace _msp = 10*year(dofq(_msp)) + quarter(dofq(_msp))
            if "`fq'" == "M" quietly replace _msp = 100*year(dofm(_msp)) + month(dofm(_msp))
        }
        else {
            quietly replace _mstime = strupper(strtrim(_mstime))
            quietly gen double _msp = .
            quietly count if regexm(_mstime, "^(YR)?[12][0-9][0-9][0-9]$")
            local na = r(N)
            quietly count if regexm(_mstime, "^[12][0-9][0-9][0-9][ -]?Q[1-4]$")
            local nq = r(N)
            quietly count if regexm(_mstime, "^[12][0-9][0-9][0-9][ -]?M?[01]?[0-9]$") & !regexm(_mstime, "^(YR)?[12][0-9][0-9][0-9]$")
            local nm = r(N)
            if `na' >= max(`nq', `nm') & `na' > 0 {
                local fq A
                quietly replace _msp = real(regexs(1)) if regexm(_mstime, "([12][0-9][0-9][0-9])$")
            }
            else if `nq' >= `nm' & `nq' > 0 {
                local fq Q
                quietly replace _msp = 10*real(regexs(1)) + real(regexs(2)) if regexm(_mstime, "^([12][0-9][0-9][0-9])[ -]?Q([1-4])$")
            }
            else if `nm' > 0 {
                local fq M
                quietly replace _msp = 100*real(regexs(1)) + real(regexs(2)) if regexm(_mstime, "^([12][0-9][0-9][0-9])[ -]?M?([01]?[0-9])$")
            }
            else {
                * full dates: monthly periods
                tempvar dd
                quietly gen double `dd' = date(_mstime, "YMD")
                quietly replace `dd' = date(_mstime, "DMY") if missing(`dd')
                quietly replace `dd' = date(_mstime, "MDY") if missing(`dd')
                quietly count if !missing(`dd')
                if r(N) == 0 {
                    di as err "cannot read the periods in the time column (examples: 1990, 1990Q1, 1990M01, 1990-01-31)"
                    exit 198
                }
                local fq M
                quietly replace _msp = 100*year(`dd') + month(`dd')
                drop `dd'
            }
        }
        drop _mstime
    }
    quietly drop if missing(_msp) | missing(_msy)
    if _N == 0 {
        di as err "no numeric values found in the file"
        exit 2000
    }
    * ------------------------------------------------------------------
    * countries: ISO codes, or names matched to ISO codes
    * ------------------------------------------------------------------
    local panel 1
    quietly count if _msiso != "" | _msname != ""
    if r(N) == 0 {
        if "`unit'" != "" {
            if regexm(strupper("`unit'"), "^[A-Z][A-Z][A-Z]$") quietly replace _msiso = strupper("`unit'")
            else quietly replace _msname = `"`unit'"'
        }
        else local panel 0
    }
    else {
        * footer and note lines have no country
        quietly drop if _msiso == "" & _msname == ""
    }
    local unmatched
    if `panel' {
        quietly replace _msiso = strupper(_msiso)
        quietly replace _msiso = "" if !regexm(_msiso, "^[A-Z][A-Z0-9][A-Z0-9]$")
        quietly count if _msiso == "" & _msname != ""
        if r(N) > 0 {
            quietly gen str244 _mskey = ""
            mata: _ms_ckey("_msname", "_mskey")
            capture findfile macsim_countries.dta
            if !_rc {
                local cf `"`r(fn)'"'
                quietly merge m:1 _mskey using `"`cf'"', keep(master match) nogenerate keepusing(iso)
                quietly replace _msiso = iso if _msiso == "" & !missing(iso)
                drop iso
            }
            * names given by the user: isomap("Name=ISO, Other name=ISO")
            if `"`isomap'"' != "" {
                local im : subinstr local isomap ";" ",", all
                while `"`im'"' != "" {
                    gettoken pr im : im, parse(",")
                    if `"`pr'"' == "," continue
                    local eq = strpos(`"`pr'"', "=")
                    if `eq' == 0 continue
                    local an = strtrim(substr(`"`pr'"', 1, `eq' - 1))
                    local ac = strupper(strtrim(substr(`"`pr'"', `eq' + 1, .)))
                    mata: st_local("ak", _ms_ckey1(st_local("an")))
                    quietly replace _msiso = "`ac'" if (_mskey == "`ak'" & "`ak'" != "") | strupper(_msname) == strupper(`"`an'"')
                }
            }
            quietly levelsof _msname if _msiso == "", local(unmatched) clean
            quietly replace _msiso = strupper(strtoname(_msname)) if _msiso == ""
            drop _mskey
        }
        * named countries only
        if "`countries'" != "" {
            local cl = strupper("`countries'")
            tempvar kk
            quietly gen byte `kk' = 0
            foreach c of local cl {
                quietly replace `kk' = 1 if _msiso == "`c'"
            }
            quietly keep if `kk'
            drop `kk'
            if _N == 0 {
                di as err "none of the countries in countries() is in the file"
                exit 2000
            }
        }
    }
    * ------------------------------------------------------------------
    * series: variable names (catalog concepts where the code is known) and labels
    * ------------------------------------------------------------------
    quietly replace _mslab = _msser if _mslab == ""
    quietly drop if _msser == ""
    quietly gen long _mso = _n
    quietly bysort _msiso _msp _msser (_mso): gen byte _msdup = _n > 1
    drop _mso
    quietly count if _msdup
    if r(N) > 0 di as txt "(" r(N) " duplicate rows dropped: the first value for each country, period and series is kept)"
    quietly drop if _msdup
    drop _msdup
    quietly egen long _msj = group(_msser)
    quietly summarize _msj
    local ns = r(max)
    local cpts gdp g pie rev expd debt cab poil cons inv gov xgs imp gdppc pop exr lrate ///
        unemp trade fdi credit m2 remit oilrent ge cc rl rq pv va
    local used
    local made
    forvalues j = 1/`ns' {
        quietly levelsof _msser if _msj == `j', local(code) clean
        quietly levelsof _mslab if _msj == `j', local(lab) clean
        local code = strtrim(`"`code'"')
        local nmv
        if "`concepts'" == "" {
            local cu = strupper(subinstr(`"`code'"', "_", ".", .))
            foreach c of local cpts {
                if "`nmv'" == "" {
                    _ms_catalog `c'
                    foreach sc in `r(sources)' {
                        gettoken s cd : sc, parse(":")
                        local cd = strupper(subinstr(substr("`cd'", 2, .), "_", ".", .))
                        if "`cd'" == "`cu'" & !`: list c in used' local nmv `c'
                    }
                }
            }
        }
        if "`nmv'" == "" local nmv = substr(strlower(strtoname(`"`code'"')), 1, 30)
        if `: list nmv in used' | inlist("`nmv'", "iso", "cid", "year", "t") {
            local b `nmv'
            local s 2
            while `: list nmv in used' | inlist("`nmv'", "iso", "cid", "year", "t") {
                local nmv `b'_`s'
                local ++s
            }
        }
        local used `used' `nmv'
        local vn`j' `nmv'
        local vl`j' `"`lab'"'
        local vc`j' `"`code'"'
    }
    drop _msser _mslab _msname
    quietly reshape wide _msy, i(_msiso _msp) j(_msj)
    forvalues j = 1/`ns' {
        rename _msy`j' `vn`j''
        if `"`vl`j''"' != `"`vc`j''"' label variable `vn`j'' `"`vl`j'' (`vc`j'')"'
        else label variable `vn`j'' `"`vl`j''"'
        local made `made' `vn`j''
    }
    * ------------------------------------------------------------------
    * time variable: year (annual), or t with year (quarterly, monthly)
    * ------------------------------------------------------------------
    if "`fq'" == "A" | "`fq'" == "" {
        quietly gen int year = _msp
        local tvar year
    }
    else if "`fq'" == "Q" {
        quietly gen int t = yq(floor(_msp/10), mod(_msp, 10))
        format t %tq
        quietly gen int year = floor(_msp/10)
        local tvar t
    }
    else {
        quietly gen int t = ym(floor(_msp/100), mod(_msp, 100))
        format t %tm
        quietly gen int year = floor(_msp/100)
        local tvar t
    }
    drop _msp
    if "`years'" != "" {
        gettoken y1 y2 : years, parse(":")
        local y2 : subinstr local y2 ":" ""
        capture confirm integer number `y1'
        local r1 = _rc
        capture confirm integer number `y2'
        if `r1' | _rc {
            di as err "years() must be first:last, e.g. years(1990:2031)"
            exit 198
        }
        quietly keep if inrange(year, `y1', `y2')
    }
    quietly drop if missing(`tvar')
    di as txt _n "{hline 78}"
    di as txt %-14s "variable" %-52s "series in the file" "coverage"
    di as txt "{hline 78}"
    forvalues j = 1/`ns' {
        quietly count if !missing(`vn`j'')
        di as res %-14s "`vn`j''" as txt %-52s abbrev(`"`vl`j''"', 50) as res %5.1f 100*r(N)/_N "%"
    }
    di as txt "{hline 78}"
    if "`unmatched'" != "" {
        di as txt "names not recognised as countries (kept under their own names; give ISO codes with {opt isomap()}):"
        di as res `"  `unmatched'"'
    }
    if `panel' {
        rename _msiso iso
        if "`tvar'" == "year" {
            _ms_data_post, cur(`"`cur'"') vars(`made')
        }
        else {
            if `"`cur'"' != "" {
                tempfile new
                quietly save `"`new'"'
                quietly use `"`cur'"', clear
                capture confirm variable t
                if _rc {
                    di as err "merge: the panel in memory has no variable t to match the `=cond("`fq'"=="Q","quarterly","monthly")' periods"
                    exit 459
                }
                quietly merge 1:1 iso t using `"`new'"', nogenerate update replace
            }
            capture drop cid
            quietly encode iso, gen(cid)
            order iso cid t year
            sort cid t
            quietly xtset cid t
            quietly tsfill, full
            quietly bysort cid (iso): replace iso = iso[_N] if iso == ""
            quietly replace year = year(dof`=strlower("`fq'")'(t)) if missing(year)
            sort cid t
            quietly xtset cid t
            quietly levelsof iso, local(cl) clean
            di as txt "panel: " as res `: word count `cl'' as txt " countries (" as res "`cl'" as txt ")"
        }
    }
    else {
        drop _msiso
        if `"`cur'"' != "" {
            tempfile new
            quietly save `"`new'"'
            quietly use `"`cur'"', clear
            quietly merge 1:1 `tvar' using `"`new'"', nogenerate update replace
        }
        order `tvar'
        sort `tvar'
        quietly tsset `tvar'
        quietly tsfill
        di as txt "time series: " as res `tvar'[1] as txt " to " as res `tvar'[_N] as txt " (no country column; use unit() to name the country)"
    }
    * gaps: interior gaps interpolated within each country, last values held forward
    local hv
    if "`holdall'" != "" local hv `made'
    else {
        foreach v of local hold {
            if `: list v in made' local hv `hv' `v'
            else di as txt "(hold(): `v' is not among the imported variables; ignored)"
        }
    }
    * flags: where each value comes from (see macsim data show)
    if "`flags'" == "" {
        label define msflag 0 "data" 1 "interpolated" 2 "held forward" 3 "other source", replace
        foreach v of local made {
            local fv = substr("_f_`v'", 1, 32)
            capture drop `fv'
            quietly gen byte `fv' = 0 if !missing(`v')
            label values `fv' msflag
            label variable `fv' "source of `v': 0 data, 1 interpolated, 2 held, 3 other source"
        }
    }
    if "`fill'" == "ipolate" | "`hv'" != "" {
        if `panel' sort iso `tvar'
        else sort `tvar'
        local nf 0
        foreach v of local made {
            quietly count if missing(`v')
            local m0 = r(N)
            if "`fill'" == "ipolate" {
                tempvar ip
                if `panel' quietly by iso: ipolate `v' `tvar', gen(`ip')
                else quietly ipolate `v' `tvar', gen(`ip')
                quietly replace `v' = `ip' if missing(`v')
                drop `ip'
                if "`flags'" == "" quietly replace `=substr("_f_`v'", 1, 32)' = 1 if missing(`=substr("_f_`v'", 1, 32)') & !missing(`v')
            }
            if `: list v in hv' {
                if `panel' quietly by iso: replace `v' = `v'[_n-1] if missing(`v') & _n > 1
                else quietly replace `v' = `v'[_n-1] if missing(`v') & _n > 1
                if "`flags'" == "" quietly replace `=substr("_f_`v'", 1, 32)' = 2 if missing(`=substr("_f_`v'", 1, 32)') & !missing(`v')
            }
            quietly count if missing(`v')
            local nf = `nf' + `m0' - r(N)
        }
        if `panel' {
            sort cid `tvar'
            quietly xtset cid `tvar'
        }
        else quietly tsset `tvar'
        di as txt "gaps filled: " as res `nf' as txt " values (" ///
            cond("`fill'" == "ipolate", "interior gaps interpolated", "no interpolation") ///
            cond("`hv'" != "", "; last value held forward: `hv'", "") ")"
    }
    if `"`saving'"' != "" {
        quietly save `"`saving'"', replace
        di as txt `"saved as `saving'"'
    }
end

* ---------------------------------------------------------------------
*  Bayesian regression with a Normal prior, imported into the model
* ---------------------------------------------------------------------
program define macsim_breg, eclass
    syntax varlist(min=1 ts) [if] [in] [, PRIor(string) DRAWs(integer 0) BURNin(integer 1000) ///
        RSEED(string) noCONStant LABel(name) noIMPort]
    if `draws' < 0 | `burnin' < 0 {
        di as err "draws() and burnin() must not be negative"
        exit 198
    }
    marksample touse
    gettoken y xvars : varlist
    local xvars = strtrim("`xvars'")
    tsrevar `y'
    local yv `r(varlist)'
    local xv
    if "`xvars'" != "" {
        tsrevar `xvars'
        local xv `r(varlist)'
    }
    local cons = ("`constant'" == "")
    local nm `xvars'
    if `cons' local nm `nm' _cons
    local K : word count `nm'
    if `K' == 0 {
        di as err "no regressors"
        exit 102
    }
    tempname pm ps
    matrix `pm' = J(1, `K', 0)
    matrix `ps' = J(1, `K', .)
    local pr `prior'
    while `"`pr'"' != "" {
        gettoken pn pr : pr
        gettoken mu pr : pr
        gettoken sd pr : pr
        capture confirm number `mu'
        local r1 = _rc
        local sdv = real("`sd'")
        if `r1' | (`sdv' >= . & "`sd'" != ".") | (`sdv' <= 0) {
            di as err "prior() takes triples: coefficient prior-mean prior-sd, e.g. prior(L.y 0.8 0.1 x 0 0.5)"
            exit 198
        }
        if strlower("`pn'") != "_cons" {
            capture tsunab pnu : `pn'
            if !_rc local pn `pnu'
        }
        local pos 0
        local k 0
        foreach w of local nm {
            local ++k
            if strlower("`w'") == strlower("`pn'") local pos `k'
        }
        if `pos' == 0 {
            di as err "prior(): `pn' is not a regressor (regressors: `nm')"
            exit 198
        }
        matrix `pm'[1, `pos'] = `mu'
        matrix `ps'[1, `pos'] = `sdv'
    }
    if "`rseed'" != "" set seed `rseed'
    local ms_ylab `y'
    mata: _ms_breg("`yv'", "`xv'", "`xvars'", "`touse'", `cons', "`pm'", "`ps'", `draws', `burnin')
    tempname b V
    matrix `b' = MSB_b
    matrix `V' = MSB_V
    local nobs = scalar(MSB_N)
    ereturn post `b' `V', depname(`=strtoname("`y'")') obs(`nobs') esample(`touse')
    ereturn local cmd "macsim_breg"
    ereturn local depvar "`y'"
    ereturn local title "Bayesian regression (Normal prior)"
    ereturn scalar sigma2 = scalar(MSB_s2)
    ereturn scalar draws = `draws'
    matrix colnames `pm' = `nm'
    matrix colnames `ps' = `nm'
    ereturn matrix prior_mean = `pm'
    ereturn matrix prior_sd = `ps'
    ereturn matrix b_ols = MSB_ols
    ereturn matrix ci90 = MSB_ci
    capture scalar drop MSB_N MSB_s2
    if "`import'" != "" exit
    local lopt
    if "`label'" != "" local lopt label(`label')
    di as txt _n "Adding the equation (posterior means) to the model in memory:"
    macsim estimates, `lopt'
end

* ---------------------------------------------------------------------
*  Bayesian VAR with the Minnesota prior, imported into the model
* ---------------------------------------------------------------------
program define macsim_bvar, eclass
    syntax varlist(min=2 numeric) [if] [in] [, LAGs(integer 2) TIGHTness(real 0.2) DECay(real 1) ///
        CROSSweight(real 0.5) MEAN(real 1) WHITEnoise EXOg(varlist ts) noCONStant CHOLesky noIMPort]
    if `lags' < 1 {
        di as err "lags() must be at least 1"
        exit 198
    }
    if `tightness' <= 0 | `crossweight' <= 0 | `decay' < 0 {
        di as err "tightness() and crossweight() must be positive, decay() non-negative"
        exit 198
    }
    if "`whitenoise'" != "" local mean 0
    capture quietly tsset
    if _rc {
        di as err "data must be {bf:tsset}"
        exit 111
    }
    marksample touse
    local xl
    local xn
    foreach v of local varlist {
        forvalues l = 1/`lags' {
            tsrevar L`l'.`v'
            local xl `xl' `r(varlist)'
            local xn `xn' `=cond(`l' == 1, "L", "L`l'")'.`v'
        }
    }
    local nexo 0
    if "`exog'" != "" {
        tsrevar `exog'
        local xl `xl' `r(varlist)'
        local xn `xn' `exog'
        local nexo : word count `exog'
    }
    markout `touse' `xl'
    local cons = ("`constant'" == "")
    mata: _ms_bvar("`varlist'", "`xl'", "`xn'", "`touse'", `lags', `tightness', `decay', `crossweight', `mean', `nexo', `cons')
    tempname b V
    matrix `b' = MSB_b
    matrix `V' = MSB_V
    local nobs = scalar(MSB_N)
    ereturn post `b' `V', obs(`nobs') esample(`touse')
    ereturn local cmd "macsim_bvar"
    ereturn local depvar "`varlist'"
    ereturn local title "Bayesian VAR, Minnesota prior"
    ereturn scalar lags = `lags'
    ereturn scalar tightness = `tightness'
    ereturn scalar decay = `decay'
    ereturn scalar crossweight = `crossweight'
    ereturn scalar prior_mean = `mean'
    ereturn matrix Sigma = MSB_Sigma
    capture scalar drop MSB_N
    ereturn display
    if "`import'" != "" exit
    di as txt _n "Adding the equations (posterior means) to the model in memory:"
    macsim estimates, `cholesky'
end

* New Keynesian three-equation model (forward-looking, solved by stacked time)
program define _ms_tpl_nk
    clear
    quietly set obs 120
    quietly gen t = tq(1995q1) + _n - 1
    format t %tq
    quietly tsset t
    foreach v in ygap pie rs rr ud us shk_d shk_s shk_rs {
        quietly gen double `v' = 0
    }
    label variable ygap "Output gap (%)"
    label variable pie  "Inflation, deviation from target (% q/q)"
    label variable rs   "Policy rate, deviation from neutral (% q/q)"
    label variable rr   "Ex-ante real interest rate (%)"
    label variable ud   "Demand (natural rate) disturbance"
    label variable us   "Cost-push disturbance"
    macsim create nk
    macsim param bet = 0.99 kap = 0.10 sig = 1.00 phipi = 1.50 phiy = 0.125 rhor = 0.70 rhod = 0.80 rhos = 0.50
    macsim eq is:       ygap = F.ygap - (1/sig)*(rs - F.pie) + ud
    macsim eq nkpc:     pie  = bet*F.pie + kap*ygap + us
    macsim eq taylor:   rs   = rhor*L.rs + (1-rhor)*(phipi*pie + phiy*ygap) + shk_rs
    macsim id rr:       rr   = rs - F.pie
    macsim eq demand:   ud   = rhod*L.ud + shk_d
    macsim eq costpush: us   = rhos*L.us + shk_s
    di as txt _n "Template {res:nk}: New Keynesian model (IS curve, Phillips curve, Taylor rule, AR(1) shocks) loaded."
    di as txt "Data: 1995q1-2024q4 at the steady state (zero). Leads (F.) are solved by stacked time (perfect foresight). Try:"
    di as txt "  {cmd:macsim multiplier, shock(shk_rs) transient begin(1996q1) end(2024q4) vars(ygap pie rs rr)}"
end

* ---------------------------------------------------------------------
*  macsim data show: values coloured by origin (data, interpolated, held,
*  other source), in the Results window and, with excel(), in an Excel file
* ---------------------------------------------------------------------
program define _ms_data_show
    syntax varlist(numeric) [if] [in] [, EXCel(string) REPLACE noLIst]
    marksample touse, novarlist
    quietly count if `touse'
    if r(N) == 0 {
        di as err "no observations"
        exit 2000
    }
    local tv
    capture quietly tsset
    if !_rc local tv `r(timevar)'
    if "`tv'" == "" {
        capture confirm variable year
        if !_rc local tv year
    }
    local idv
    capture confirm string variable iso
    if !_rc local idv iso
    local tf "%9.0g"
    if "`tv'" != "" local tf : format `tv'
    * the variables shown, and their flags
    local vl
    local j 0
    foreach v of local varlist {
        if substr("`v'", 1, 3) == "_f_" continue
        local ++j
        local vl `vl' `v'
        local v`j' `v'
        local f`j' = substr("_f_`v'", 1, 32)
        capture confirm numeric variable `f`j'', exact
        if _rc local f`j'
    }
    local K `j'
    if `K' == 0 {
        di as err "no variables to show"
        exit 102
    }
    if "`list'" == "" {
        di as txt _n "Colours: " as res "data" as txt "   " as err "interpolated" as txt "   " ///
            as err "{it:held forward}{sf}" as txt "   " "{it:other source}{sf}" as txt "   (. missing)"
        local hd
        if "`idv'" != "" di as txt %-6s "iso" _c
        if "`tv'" != "" di as txt %10s "`tv'" _c
        forvalues j = 1/`K' {
            di as txt %13s abbrev("`v`j''", 12) _c
        }
        di
        forvalues i = 1/`=_N' {
            if !`touse'[`i'] continue
            if "`idv'" != "" di as txt %-6s `idv'[`i'] _c
            if "`tv'" != "" {
                local tl : display `tf' `tv'[`i']
                di as txt %10s strtrim("`tl'") _c
            }
            forvalues j = 1/`K' {
                local x = `v`j''[`i']
                local fl 0
                if "`f`j''" != "" local fl = `f`j''[`i']
                if missing(`x') di as txt %13s "." _c
                else if `fl' == 1 di as err %13.0g `x' _c
                else if `fl' == 2 di as err "{it}" %13.0g `x' "{sf}" _c
                else if `fl' == 3 di as txt "{it}" %13.0g `x' "{sf}" _c
                else di as res %13.0g `x' _c
            }
            di
        }
    }
    * counts by origin
    di as txt _n "{hline 72}"
    di as txt %-16s "variable" %10s "data" %14s "interpolated" %14s "held forward" %14s "other source"
    di as txt "{hline 72}"
    forvalues j = 1/`K' {
        local c0 0
        local c1 0
        local c2 0
        local c3 0
        if "`f`j''" != "" {
            forvalues k = 0/3 {
                quietly count if `touse' & `f`j'' == `k' & !missing(`v`j'')
                local c`k' = r(N)
            }
        }
        else {
            quietly count if `touse' & !missing(`v`j'')
            local c0 = r(N)
        }
        di as res %-16s abbrev("`v`j''", 15) %10.0f `c0' as err %14.0f `c1' %14.0f `c2' as txt %14.0f `c3'
    }
    di as txt "{hline 72}"
    if `"`excel'"' == "" exit
    * Excel copy with coloured cells
    preserve
    quietly keep if `touse'
    local ex
    if "`idv'" != "" local ex `idv'
    if "`tv'" != "" {
        tempvar per
        quietly gen str20 `per' = strtrim(string(`tv', "`tf'"))
        if !`: list posof "period" in vl' capture drop period
        rename `per' period
        local ex `ex' period
    }
    local ex `ex' `vl'
    local rp
    if "`replace'" != "" local rp replace
    quietly export excel `ex' using `"`excel'"', sheet("data") firstrow(variables) `rp'
    local c0 = ("`idv'" != "") + ("`tv'" != "")
    local col1 "255 199 206"
    local col2 "255 235 156"
    local col3 "198 224 255"
    quietly putexcel set `"`excel'"', modify sheet("data")
    local ncol 0
    forvalues j = 1/`K' {
        if "`f`j''" == "" continue
        local c = `c0' + `j'
        if `c' <= 26 local cl = char(64 + `c')
        else local cl = char(64 + floor((`c' - 1)/26)) + char(65 + mod(`c' - 1, 26))
        forvalues i = 1/`=_N' {
            local fl = `f`j''[`i']
            if inlist(`fl', 1, 2, 3) & !missing(`v`j''[`i']) {
                quietly putexcel `cl'`=`i' + 1', fpattern(solid, "`col`fl''")
                local ++ncol
            }
        }
    }
    quietly putexcel set `"`excel'"', modify sheet("legend")
    quietly putexcel A1 = "Colour"
    quietly putexcel B1 = "Origin of the value"
    quietly putexcel A2 = "(none)"
    quietly putexcel B2 = "data, from the file or the first source"
    quietly putexcel A3 = "red", fpattern(solid, "`col1'")
    quietly putexcel B3 = "interpolated between two data points"
    quietly putexcel A4 = "yellow", fpattern(solid, "`col2'")
    quietly putexcel B4 = "last value held forward"
    quietly putexcel A5 = "blue", fpattern(solid, "`col3'")
    quietly putexcel B5 = "from another source (spliced)"
    restore
    di as txt `"Excel file `excel' written: sheet data (`ncol' cells coloured) and sheet legend"'
end

* macsim graph on a panel: history and scenarios for each country, by(country)
program define _ms_graph_panel
    syntax varname, pv(name) tv(name) [SCenarios(string) BAND(string) NOBAND BEGin(string) END(string) ///
        ACTual TItle(string) SAVing(string) NAME(string) UNITs(string) COMmon *]
    local v `varlist'
    * country identifier for the panel titles
    tempvar id sel
    capture confirm string variable iso
    if !_rc quietly gen str `id' = iso
    else {
        local vl : value label `pv'
        if "`vl'" != "" quietly decode `pv', gen(`id')
        else quietly gen str `id' = string(`pv')
    }
    quietly gen byte `sel' = 1
    if `"`units'"' != "" {
        quietly replace `sel' = 0
        foreach u of local units {
            quietly replace `sel' = 1 if `id' == "`u'" | string(`pv') == "`u'"
        }
        quietly count if `sel'
        if r(N) == 0 {
            di as err "units(): none of `units' is in the panel"
            exit 198
        }
    }
    * periods
    local cond `sel'
    foreach w in begin end {
        if `"``w''"' != "" {
            tempname val
            capture scalar `val' = ``w''
            if _rc {
                local f : format `tv'
                local u = substr("`f'", 3, 1)
                capture scalar `val' = t`u'(``w'')
                if _rc {
                    di as err `"cannot interpret period ``w''"'
                    exit 198
                }
            }
            if "`w'" == "begin" local cond `cond' & `tv' >= scalar(`val')
            else local cond `cond' & `tv' <= scalar(`val')
            local `w'v = scalar(`val')
        }
    }
    local ifc if `cond'
    local plots
    local lab
    local i 0
    if "`noband'" == "" {
        capture confirm numeric variable `v'`band'_lo `v'`band'_hi
        if !_rc {
            * the band starts from the last actual value, so it joins the history
            tempvar blo bhi
            quietly gen double `blo' = `v'`band'_lo
            quietly gen double `bhi' = `v'`band'_hi
            quietly replace `blo' = `v' if missing(`blo') & !missing(F.`v'`band'_lo) & !missing(`v')
            quietly replace `bhi' = `v' if missing(`bhi') & !missing(F.`v'`band'_hi) & !missing(`v')
            local plots `plots' (rarea `blo' `bhi' `tv' `ifc', color(gs13%70) lwidth(none))
            local ++i
            local lab `lab' `i' "band"
        }
    }
    if "`actual'" != "" | "`scenarios'" == "" {
        local plots `plots' (line `v' `tv' `ifc', lcolor(black) lwidth(medthick))
        local ++i
        local lab `lab' `i' "actual"
    }
    foreach s of local scenarios {
        confirm numeric variable `v'_`s'
        * each projection starts from the last actual value, so the lines join without a gap
        tempvar sv
        quietly gen double `sv' = `v'_`s'
        quietly replace `sv' = `v' if missing(`sv') & !missing(F.`v'_`s') & !missing(`v')
        local plots `plots' (line `sv' `tv' `ifc', lwidth(medthick))
        local ++i
        local lab `lab' `i' "`s'"
    }
    if "`title'" == "" {
        local title : variable label `v'
        if `"`title'"' == "" local title "`v'"
    }
    local ys yrescale
    if "`common'" != "" local ys
    local sv
    if `"`saving'"' != "" local sv saving(`saving')
    local nm
    if "`name'" != "" local nm name(`name')
    * only the selected countries get a panel
    preserve
    quietly keep if `sel'
    twoway `plots', by(`id', `ys' note("") title(`"`title'"', size(medsmall))) ///
        legend(order(`lab') rows(1)) xtitle("") ytitle("") ylabel(, labsize(vsmall) angle(0)) ///
        xlabel(, labsize(vsmall)) subtitle(, size(small)) `sv' `nm' `options'
    restore
end

* ---------------------------------------------------------------------
*  macsim xtgraph: graphs for panels of countries
*    compare   : one variable across countries in one period (sorted bars)
*    paths     : one or two variables over time, one panel per country
*    fan       : cross-country median, interquartile and 10-90 range over time
*    spaghetti : every country's path with the cross-country mean
*    scatter   : two variables across countries in one period, labelled
* ---------------------------------------------------------------------
program define macsim_xtgraph
    syntax varlist(min=1 max=2 numeric) [if] [in], Type(string) [AT(string) UNITs(string) ///
        NAMe(string) SAVing(string) TItle(string) YTItle(string) noDRAW LEGend(string asis) ///
        LAB1(string) LAB2(string)]
    local type = strlower("`type'")
    if !inlist("`type'", "compare", "paths", "fan", "spaghetti", "scatter") {
        di as err "type() must be compare, paths, fan, spaghetti or scatter"
        exit 198
    }
    capture quietly xtset
    if _rc | "`r(panelvar)'" == "" {
        di as err "data must be {bf:xtset} (macsim data creates iso, cid and year)"
        exit 459
    }
    local pv `r(panelvar)'
    local tv `r(timevar)'
    local tf : format `tv'
    marksample touse, novarlist
    gettoken v1 v2 : varlist
    local v2 = strtrim("`v2'")
    local nv : word count `varlist'
    if inlist("`type'", "compare", "fan", "spaghetti") & `nv' != 1 {
        di as err "type(`type') takes one variable"
        exit 198
    }
    if "`type'" == "scatter" & `nv' != 2 {
        di as err "type(scatter) takes two variables (y x)"
        exit 198
    }
    if inlist("`type'", "compare", "scatter") & "`at'" == "" {
        di as err "type(`type') requires at(period), e.g. at(2028) or at(2026q1)"
        exit 198
    }
    if "`at'" != "" {
        local atv = real("`at'")
        if missing(`atv') & substr("`tf'", 1, 2) == "%t" {
            local fl = substr("`tf'", 3, 1)
            capture local atv = t`fl'(`at')
        }
        if missing(`atv') {
            di as err "at(`at') is not a valid period"
            exit 198
        }
        local atl : display `tf' `atv'
        local atl = strtrim("`atl'")
    }
    * country labels: iso, or the label of the panel variable
    tempvar id
    capture confirm string variable iso
    if !_rc quietly gen str60 `id' = iso
    else {
        capture decode `pv', gen(`id')
        if _rc quietly gen str60 `id' = string(`pv')
    }
    if `"`units'"' != "" {
        tempvar k
        quietly gen byte `k' = 0
        foreach u of local units {
            quietly replace `k' = 1 if `id' == "`u'"
        }
        quietly replace `touse' = 0 if !`k'
    }
    quietly count if `touse'
    if r(N) == 0 {
        di as err "no observations"
        exit 2000
    }
    local nm = cond("`name'" != "", "`name'", "xt_`type'")
    local vl1 : variable label `v1'
    if `"`vl1'"' == "" local vl1 `v1'
    if `"`ytitle'"' == "" local ytitle `"`vl1'"'
    local dr
    if "`draw'" != "" local dr nodraw
    if "`type'" == "compare" {
        if `"`title'"' == "" local title `"`vl1', `atl'"'
        graph hbar (mean) `v1' if `touse' & `tv' == `atv', ///
            over(`id', sort(1) descending label(labsize(vsmall))) ///
            yline(0, lcolor(gs8)) ytitle(`"`ytitle'"') title(`"`title'"', size(medium)) ///
            bar(1, color(navy)) name(`nm', replace) `dr'
    }
    else if "`type'" == "paths" {
        if `"`title'"' == "" local title `"`vl1'"'
        local t1 = cond(`"`lab1'"' != "", `"`lab1'"', "`v1'")
        local t2 = cond(`"`lab2'"' != "", `"`lab2'"', "`v2'")
        local lg legend(order(1 `"`t1'"' 2 `"`t2'"') rows(1) size(small))
        if "`v2'" == "" local lg legend(off)
        if `"`legend'"' != "" local lg legend(`legend')
        local l2
        if "`v2'" != "" local l2 (line `v2' `tv', lcolor(cranberry) lpattern(dash) lwidth(medthin))
        * only the selected countries get a panel
        preserve
        quietly keep if `touse'
        twoway (line `v1' `tv', lcolor(navy) lwidth(medthin)) `l2', ///
            by(`id', yrescale compact note("") title(`"`title'"', size(medium))) ///
            ytitle("") xtitle("") xlabel(, labsize(tiny) angle(45)) ylabel(, labsize(tiny) angle(0)) ///
            subtitle(, size(vsmall) nobox) `lg' name(`nm', replace) `dr'
        restore
    }
    else if "`type'" == "fan" {
        if `"`title'"' == "" local title `"`vl1': distribution across countries"'
        preserve
        quietly keep if `touse' & !missing(`v1')
        quietly levelsof `id', local(ul)
        local nu : word count `ul'
        quietly collapse (p10) p10 = `v1' (p25) p25 = `v1' (p50) p50 = `v1' (p75) p75 = `v1' ///
            (p90) p90 = `v1' (mean) mn = `v1', by(`tv')
        format `tv' `tf'
        twoway (rarea p10 p90 `tv', color(navy%15) lwidth(none)) ///
            (rarea p25 p75 `tv', color(navy%35) lwidth(none)) ///
            (line p50 `tv', lcolor(navy) lwidth(medthick)) ///
            (line mn `tv', lcolor(cranberry) lpattern(dash)), ///
            legend(order(3 "median" 4 "mean" 2 "25th-75th percentile" 1 "10th-90th percentile") rows(1) size(small)) ///
            ytitle(`"`ytitle'"') xtitle("") title(`"`title'"', size(medium)) ///
            note("`nu' countries") name(`nm', replace) `dr'
        restore
    }
    else if "`type'" == "spaghetti" {
        if `"`title'"' == "" local title `"`vl1': every country and the mean"'
        tempvar mn tg
        quietly bysort `tv': egen double `mn' = mean(`v1') if `touse'
        quietly egen byte `tg' = tag(`tv') if `touse' & !missing(`mn')
        sort `id' `tv'
        twoway (line `v1' `tv' if `touse', connect(L) lcolor(gs11) lwidth(vthin)) ///
            (line `mn' `tv' if `tg' == 1, sort lcolor(navy) lwidth(thick)), ///
            legend(order(2 "cross-country mean" 1 "countries") rows(1) size(small)) ///
            ytitle(`"`ytitle'"') xtitle("") title(`"`title'"', size(medium)) ///
            name(`nm', replace) `dr'
        sort `pv' `tv'
    }
    else {
        local vl2 : variable label `v2'
        if `"`vl2'"' == "" local vl2 `v2'
        if `"`title'"' == "" local title `"`atl'"'
        twoway (scatter `v1' `v2' if `touse' & `tv' == `atv', mlabel(`id') mlabsize(vsmall) ///
            mcolor(navy) msize(small)) (lfit `v1' `v2' if `touse' & `tv' == `atv', lcolor(cranberry)), ///
            legend(off) ytitle(`"`ytitle'"') xtitle(`"`vl2'"') title(`"`title'"', size(medium)) ///
            name(`nm', replace) `dr'
    }
    quietly xtset `pv' `tv'
    if `"`saving'"' != "" {
        quietly graph export `"`saving'"', name(`nm') replace
        di as txt `"graph saved as `saving'"'
    }
end
