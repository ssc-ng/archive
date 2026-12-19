*! _xtpsvarcsd_tools 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
* shared tools: load (Mata engine), init (panel settings), names, head, cdtab, crit
program define _xtpsvarcsd_tools, rclass
    version 14.0
    gettoken what 0 : 0, parse(" ,")
    _xpt_`what' `0'
    return add
end

program define _xpt_load
    args part
    _xpt_one _xpsv_ok _xtpsvarcsd_core.mata
    if ("`part'" == "bayes" | "`part'" == "tvp") _xpt_one _xpsb_ok _xtpsvarcsd_bayes.mata
    if ("`part'" == "tvp") _xpt_one _xpst_ok _xtpsvarcsd_tvp.mata
end

program define _xpt_one
    args fn file
    capture mata: (void) `fn'()
    if (_rc == 0) exit
    qui findfile `file'
    local f `"`r(fn)'"'
    local strict = c(matastrict)
    qui mata: mata set matastrict off
    capture noisily quietly run `"`f'"'
    local rc = _rc
    qui mata: mata set matastrict `strict'
    if (`rc') {
        di as err "could not load `file'"
        exit `rc'
    }
end

program define _xpt_init, rclass
    capture _xt, trequired
    if (_rc) {
        di as err "panel and time variables are required; use {cmd:xtset panelvar timevar} first"
        exit 459
    }
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    qui xtset
    local d = r(tdelta)
    if (`d' >= .) local d 1
    return local ivar "`iv'"
    return local tvar "`tv'"
    return local tsfmt "`r(tsfmt)'"
    return scalar delta = `d'
end

* equation names, and column names L#.x from a list of variables
program define _xpt_names, rclass
    syntax anything(name=vars) [, Lags(integer 1) DIFF DET(integer 0)]
    local eqs
    foreach v of local vars {
        local e : subinstr local v "." "_", all
        local eqs `eqs' `e'
    }
    local xn
    if (`det' >= 1) local xn _cons
    if (`det' >= 2) local xn `xn' _trend
    local op = cond("`diff'" != "", "D", "")
    forvalues h = 1/`lags' {
        foreach v of local vars {
            local v = subinstr("`v'", "c.", "", .)
            local a ""
            local b "`v'"
            if (strpos("`v'", ".")) {
                local a = substr("`v'", 1, strpos("`v'", ".") - 1)
                local b = substr("`v'", strpos("`v'", ".") + 1, .)
            }
            local L = cond(`h' == 1, "L", "L`h'")
            local xn `xn' `L'`op'`a'.`b'
        }
    }
    return local eqs "`eqs'"
    return local xn "`xn'"
end

program define _xpt_head
    syntax , Title(string) [CITE(string) Sub(string) Left(string asis) Right(string asis)]
    di
    di as txt "{bf:`title'}"
    if (`"`cite'"' != "") di as txt `"`cite'"'
    if (`"`sub'"' != "") di as txt `"`sub'"'
    di as txt "{hline 78}"
    local n1 : word count `left'
    local n2 : word count `right'
    local n = max(`n1', `n2')
    forvalues i = 1/`n' {
        local a : word `i' of `left'
        local b : word `i' of `right'
        gettoken l1 l2 : a, parse("=")
        gettoken r1 r2 : b, parse("=")
        local l2 = substr(`"`l2'"', 2, .)
        local r2 = substr(`"`r2'"', 2, .)
        local l1 = strtrim(`"`l1'"')
        local r1 = strtrim(`"`r1'"')
        if (`"`l1'"' != "") di as txt `"`l1'"' _col(20) "= " as res `"`l2'"' _continue
        if (`"`r1'"' != "") di as txt _col(42) `"`r1'"' _col(62) "= " as res `"`r2'"' _continue
        di
    }
    di as txt "{hline 78}"
end

* a note under a table, wrapped at 78 columns
program define _xpt_note
    di as txt `"{p 0 0 2 78}`0'{p_end}"'
end

* CD table. M: K x 4 (or 8) with CD p mean mean-abs
program define _xpt_cdtab
    syntax anything(name=M), EQs(string) [Title(string) HEAD1(string) HEAD2(string)]
    local two = colsof(`M') >= 8
    if ("`title'" == "") local title "Pesaran CD test of cross-sectional independence"
    di
    di as txt "{bf:`title'}"
    di as txt "{hline 78}"
    if (`two') di as txt _col(19) %28s "`head1'" _col(50) %28s "`head2'"
    di as txt "Equation" _col(19) "      CD   p-value  |corr|" _continue
    if (`two') di as txt _col(50) "      CD   p-value  |corr|" _continue
    di
    di as txt "{hline 78}"
    local i 0
    foreach e of local eqs {
        local ++i
        di as txt abbrev("`e'", 17) _col(19) as res %8.3f `M'[`i', 1] "  " %8.4f `M'[`i', 2] "  " %6.3f `M'[`i', 4] _continue
        if (`two') di as res _col(50) %8.3f `M'[`i', 5] "  " %8.4f `M'[`i', 6] "  " %6.3f `M'[`i', 8] _continue
        di
    }
    di as txt "{hline 78}"
end

* information criteria for the number of factors
program define _xpt_ictab
    args I K
    di
    di as txt "{bf:Number of common factors, information criteria of Bai and Ng (2002)}"
    di as txt "{hline 78}"
    di as txt "Factors" _col(14) "    PCp1       PCp2       PCp3       ICp1       ICp2       ICp3"
    di as txt "{hline 78}"
    local n = rowsof(`I')
    forvalues r = 1/`n' {
        di as txt %4.0f `I'[`r', 1] _col(14) _continue
        forvalues c = 1/6 {
            local s = cond(`I'[`r', 1] == `K'[1, `c'], "*", " ")
            di as res %8.4f `I'[`r', `c' + 1] as txt "`s'  " _continue
        }
        di
    }
    di as txt "{hline 78}"
    di as txt "* minimum of the criterion"
end

* factors() option: number or criterion -> code
program define _xpt_kf, rclass
    args f
    local f = lower("`f'")
    local all pcp1 pcp2 pcp3 ic1 ic2 ic3
    local i : list posof "`f'" in all
    if (`i' > 0) return scalar kf = -`i'
    else {
        capture confirm integer number `f'
        local rc = _rc
        if (`rc' == 0) local rc = (`f' < 0)
        if (`rc') {
            di as err "factors() must be a nonnegative integer or one of `all'"
            exit 198
        }
        return scalar kf = `f'
    }
end

* lag criterion -> code
program define _xpt_lc, rclass
    args f
    local f = lower("`f'")
    local all aic bic hq gtos
    local i : list posof "`f'" in all
    if (`i' == 0) {
        di as err "lagcrit() must be one of `all'"
        exit 198
    }
    return scalar lc = `i'
end

* indicator (1 x K matrix name) of variables to be accumulated
program define _xpt_cum, rclass
    syntax anything(name=vars) , MATrix(name) [LEVels CUMulate(string)]
    local K : word count `vars'
    matrix `matrix' = J(1, `K', "`levels'" != "")
    foreach c of local cumulate {
        local j : list posof "`c'" in vars
        if (`j' == 0) {
            di as err "cumulate(): `c' is not among the variables of the model"
            exit 198
        }
        matrix `matrix'[1, `j'] = 1
    }
end

* unit-variable names for models with all units in one system
program define _xpt_unames, rclass
    syntax anything(name=vars), IDS(name) IVar(string)
    local N = rowsof(`ids')
    local lab : value label `ivar'
    forvalues i = 1/`N' {
        local id = `ids'[`i', 1]
        local u "`id'"
        if ("`lab'" != "") {
            local u : label `lab' `id'
            local u = subinstr(strtrim("`u'"), " ", "", .)
        }
        local units `units' `u'
        foreach v of local vars {
            local e : subinstr local v "." "_", all
            local nm `nm' `e':`u'
        }
    }
    return local names `"`nm'"'
    return local units `"`units'"'
end

* step list for printed responses
program define _xpt_steps, rclass
    args H
    if (`H' <= 6) numlist "0/`H'"
    else if (`H' <= 12) numlist "0 1 2 4 6 8 `H'", sort
    else numlist "0 1 2 4 8 12 `H'", sort
    local s `r(numlist)'
    local s : list uniq s
    return local steps "`s'"
end

* position of the unit whose shocks are traced
program define _xpt_shk, rclass
    args u iv touse
    if ("`u'" == "") {
        return scalar shk = 0
        exit
    }
    local lab : value label `iv'
    qui levelsof `iv' if `touse', local(ii)
    local j 0
    local hit 0
    foreach i of local ii {
        local ++j
        local nm "`i'"
        if ("`lab'" != "") local nm : label `lab' `i'
        if ("`u'" == "`i'" | "`u'" == "`nm'") local hit `j'
    }
    if (`hit' == 0) {
        di as err `"shockunit(): `u' is not a unit of the estimation sample"'
        exit 198
    }
    return scalar shk = `hit'
end

* responses of the models with all units in one system
program define _xpt_bigirf, rclass
    syntax name(name=M), NAMEs(string) STep(integer) LEVEL(real) IVar(string) [IRFtable SAVing(string asis)]
    mata: st_local("r", strofreal(_xpsb_nrow()))
    local keep = `r' <= 10000
    if (`keep') {
        mata: _xpsb_tomat("`M'")
        mata: st_matrix("`M'", st_matrix("`M'")[., (1, 2, 3, 6, 7, 8, 4, 5)])
        matrix colnames `M' = shock response step est lo hi mean sd
        if ("`irftable'" != "") {
            _xpt_steps `step'
            di
            di as txt "{bf:Impulse responses: posterior median and `level'% credible band}"
            mata: _xpsv_irftab("`M'", "`names'", "`names'", strtoreal(tokens("`r(steps)'")), 4, 1)
        }
    }
    else if (`"`saving'"' == "") {
        _xpt_note The responses (`r' rows) are too many to keep in e(); use shockunit(), a smaller step() or irfsaving().
    }
    if (`"`saving'"' != "") {
        preserve
        clear
        mata: _xpsb_todata("__h")
        local j 0
        foreach v in shock response step mean sd median lo hi {
            local ++j
            rename __h`j' `v'
        }
        qui gen str40 shockname = ""
        qui gen str40 responsename = ""
        local j 0
        foreach n of local names {
            local ++j
            qui replace shockname = "`n'" if shock == `j'
            qui replace responsename = "`n'" if response == `j'
        }
        save `saving'
        restore
    }
    return scalar kept = `keep'
end

* forecasts and turning-point probabilities
program define _xpt_fctab
    args F P units eqs H
    di
    di as txt "{bf:Forecasts and probabilities of a turning point}"
    di as txt "{hline 78}"
    di as txt "Unit" _col(14) "Variable" _col(26) "Step" _col(32) "  Median" _col(42) "       Credible band" _col(64) "Pr(down)  Pr(up)"
    di as txt "{hline 78}"
    local n = rowsof(`F')
    local G : word count `eqs'
    forvalues i = 1/`n' {
        local u : word `=floor((`i' - 1) / (`G' * `H')) + 1' of `units'
        local e : word `=`F'[`i', 2]' of `eqs'
        if (inlist(`F'[`i', 3], 1, 2, 4, `H')) {
            di as txt abbrev("`u'", 11) _col(14) abbrev("`e'", 11) _col(26) %4.0f `F'[`i', 3] ///
                _col(32) as res %8.3f `F'[`i', 6] _col(42) "[" %8.3f `F'[`i', 7] ", " %8.3f `F'[`i', 8] "]" _continue
            if (`P'[`i', 4] < .) di as res _col(66) %6.2f `P'[`i', 4] "  " %6.2f `P'[`i', 5] _continue
            di
        }
    }
    di as txt "{hline 78}"
    _xpt_note Pr(down), Pr(up): probability that the series turns down or up right after the previous step. A turning point is predicted when it exceeds 0.50.
end

program define _xpt_actab
    args A eqs
    di
    di as txt "{bf:Forecast accuracy over the hold-out periods, average over units}"
    di as txt "{hline 78}"
    di as txt "Variable" _col(16) "Step" _col(32) "    RMSE            MAD        Theil-U"
    di as txt "{hline 78}"
    forvalues i = 1/`=rowsof(`A')' {
        local e : word `=`A'[`i', 1]' of `eqs'
        di as txt abbrev("`e'", 13) _col(16) %4.0f `A'[`i', 2] _col(32) as res %8.4f `A'[`i', 3] "       " %8.4f `A'[`i', 4] "       " %8.4f `A'[`i', 5]
    }
    di as txt "{hline 78}"
    di as txt "Theil-U below 1: better than the no-change forecast."
end
