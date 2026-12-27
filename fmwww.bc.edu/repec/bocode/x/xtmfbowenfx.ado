*! xtmfbowenfx.ado version R1.7.26  25Dec2026
*! Total / Structural / Secondary interaction effects (Bowen(2012) decomposition) 
*! and marginal effects for a nonlinear random-effects (re) panel data model with 
*! focus variable F and up to three moderators M1 M2 M3 and their F#M_j interactions, 
*! with each being a continuous, a 0/1 dummy, or a multi-level factor variable. 
*! Companion program to mfbowenfx. Supports xtlogit, xtprobit, xtcloglog, xtpoisson,
*! xtnbreg, xttobit, xtologit and xtoprobit. 
* ----------------------------------------------------------------------
program define xtmfbowenfx, rclass
    version 18
    local mforig `"`0'"'

    syntax varlist(min=2 max=4) [, LEVEL(cilevel) OUTcome(integer -999)  ///
        CONDitional UNCONDitional NOGRaph GENerate(name) VERBOSE         ///
        FBase(real -999999) MBase(real -999999)                          ///
        MBASE2(real -999999) MBASE3(real -999999)                        ///
        MVals(numlist sort) MVALS2(numlist sort) MVALS3(numlist sort)    ///
        FContrast(string) MContrast(string) STRuctural(string)           ///
        CTRLMeans ATMeans NOMEtable SAVEGraph(string asis)               ///
        LOGF LOGM LNMods(varlist) GRAPHSCALE(string)                     ///
        NETGRID NETSD(numlist >0 sort) NETShow(string)                   ///
        SAVEData(string asis) IDvar(varname) PREDGraph PREDShow(string) YCOMmon COLFirst FVals(numlist sort) YTItle(string) GRAPHKeep GTAG(name) POST(string) POSTPred(string) SPREad(real -99)  ///
        QPoints(integer 12) SIGUname(string) SIGEname(string) RName(string) SName(string) ///
        MECONtrast(numlist integer >=0 min=2 max=2) LEGRows(integer 0) OVER(varname) OVERContrast(numlist min=2 max=2) OVTouse(varname) OVLabel(string) OVIDX(integer 0) OVN(integer 0) OVLABS(string) OVCI NOSTars GRIDContrast(string) ]
    scalar __mf_nostars = ("`nostars'" != "")

    *---------------------------------------------------------------
    * 0. Basic checks
    *---------------------------------------------------------------
    if `legrows' < 0 {
        display as error "legrows() must be a positive integer."
        exit 198
    }
    if "`e(cmd)'" == "" {
        display as error "No estimation results found in memory."
        display as error "Run xtlogit/xtprobit/xtcloglog/xtpoisson/xtnbreg/xttobit/xtologit/xtoprobit (re) first."
        exit 301
    }
    *---------------------------------------------------------------
    * 0b. over(varname): one run of this program per level of varname
    *---------------------------------------------------------------
    if "`overcontrast'" != "" & "`over'" == "" & "`ovtouse'" == "" {
        display as error "overcontrast() requires over()."
        exit 198
    }
    if "`over'" != "" & "`ovtouse'" == "" {
        local Fv1 : word 1 of `varlist'
        if "`Fv1'" == "`over'" {
            display as error "over(): `over' is F; it cannot be the over() variable."
            exit 198
        }
        capture confirm numeric variable `over'
        if _rc {
            display as error "over(): `over' must be a numeric variable (use encode for a string variable)."
            exit 198
        }
        tempvar esw
        quietly gen byte `esw' = e(sample)
        quietly levelsof `over' if `esw', local(ovlev)
        local nov : word count `ovlev'
        if `nov' == 0 {
            display as error "over(): no estimation sample found; the active estimation results are not the original model (restore it, or re-run the model, first)."
            exit 301
        }
        if `nov' > 40 {
            display as error "over(): `over' has `nov' levels; the limit is 40."
            exit 198
        }
        if "`overcontrast'" != "" {
            local oca : word 1 of `overcontrast'
            local ocb : word 2 of `overcontrast'
            local oca_ok 0
            local ocb_ok 0
            foreach lv of local ovlev {
                if `lv' == `oca' local oca_ok 1
                if `lv' == `ocb' local ocb_ok 1
            }
            if !`oca_ok' | !`ocb_ok' {
                display as error "overcontrast(`oca' `ocb'): both values must be levels of `over' (`ovlev')."
                exit 198
            }
        }
        local pname ""
        local pstore "both"
        if `"`post'"' != "" {
            gettoken pname prest : post, parse(",")
            local pname = strtrim("`pname'")
            capture confirm name `pname'
            if _rc | "`pname'" == "" {
                display as error "post(): `pname' is not a valid name."
                exit 198
            }
            local prest = strtrim(subinstr("`prest'", ",", "", 1))
            if "`prest'" != "" {
                if !inlist("`prest'", "me", "inter", "both") {
                    display as error "post(): the option must be me, inter or both."
                    exit 198
                }
                local pstore "`prest'"
            }
        }
        * savedata(): one file with all levels (variable mf_over holds the level); each level writes a temporary file
        local sdfile ""
        local sdreplace ""
        if `"`savedata'"' != "" {
            _xmf_parsesd `savedata'
            local sdfile `"`r(file)'"'
            local sdreplace "`r(replace)'"
            if "`sdreplace'" == "" {
                capture confirm new file `"`sdfile'"'
                if _rc {
                    display as error `"file `sdfile' already exists; use savedata(, replace)."'
                    exit 602
                }
            }
        }
        * postpred(name [, pred|contrasts|both]): all levels as one set of estimation results
        local ppname ""
        local ppkind "both"
        if `"`postpred'"' != "" {
            gettoken ppname pprest : postpred, parse(",")
            local ppname = strtrim("`ppname'")
            local pprest = lower(strtrim(subinstr(`"`pprest'"', ",", "", 1)))
            capture confirm name `ppname'
            if _rc | "`ppname'" == "" {
                display as error "postpred() needs a valid name (letters, digits, underscore; up to 32 characters)."
                exit 198
            }
            if "`pprest'" != "" {
                if !inlist("`pprest'", "pred", "contrasts", "both") {
                    display as error "postpred(name, ...) takes pred, contrasts or both."
                    exit 198
                }
                local ppkind "`pprest'"
            }
        }
        local origx = regexr(`"`mforig'"', "[Oo][Vv][Ee][Rr]\([^)]*\)", "")
        if `"`sdfile'"' != "" local origx = regexr(`"`origx'"', "[Ss][Aa][Vv][Ee][Dd][Aa]?[Tt]?[Aa]?\([^)]*\)", "")
        local sep = cond(strpos(`"`origx'"', ",") > 0, " ", ",")
        foreach mm in __ov_me __ov_int __ov_intr __ov_mec __ov_N __ov_Gme __ov_Gint __ov_Gintr __ov_V __ov_Vme __ov_Vint __ov_Vall __ov_Vintr __ov_ocme __ov_ocint __ov_row __ov_pb __ov_pv __ov_Gp __ov_gk __xmf_Gme __xmf_Gint __xmf_Gintr __xmf_Vexp __xmf_pbx {
            capture matrix drop `mm'
        }
        local i 0
        local havegr 1
        local nsc 0
        local scglob ""
        local sdcall ""
        if `"`sdfile'"' != "" {
            forvalues k = 1/`nov' {
                tempfile sdt`k'
            }
        }
        local ovlabs ""
        foreach lv of local ovlev {
            local lab : label (`over') `lv'
            local lab = subinstr(`"`lab'"', "|", "/", .)
            local lab = subinstr(`"`lab'"', `"""', "", .)
            if `"`ovlabs'"' == "" local ovlabs `"`lab'"'
            else local ovlabs `"`ovlabs'|`lab'"'
        }
        local ovgm : all matrices "__ovg_*"
        foreach mm of local ovgm {
            capture matrix drop `mm'
        }
        foreach lv of local ovlev {
            local ++i
            tempvar ovt
            quietly gen byte `ovt' = `esw' & `over' == `lv'
            quietly count if `ovt'
            local nn = r(N)
            if `nn' == 0 {
                display as error "over(): could not select level `lv' of `over' (use integer-coded levels)."
                exit 198
            }
            local lab : label (`over') `lv'
            display as result _n "{hline 82}" _n "over: `over' = `lab'   (level `i' of `nov', N = `nn')"
            if `"`sdfile'"' != "" local sdcall `"savedata("`sdt`i''.dta", replace)"'
            xtmfbowenfx `origx'`sep' ovtouse(`ovt') ovlabel(`"`over' = `lab'"') ovidx(`i') ovn(`nov') ovlabs(`"`ovlabs'"') `sdcall'
            * collect this level's returned scalars (ape_*, se_*, z_*, p_*): returned later with the suffix _L<i>
            local rsc : r(scalars)
            foreach nm of local rsc {
                if inlist("`nm'", "N", "q", "level") continue
                if inlist("`nm'", "ncell", "nFcon", "nMcon") | regexm("`nm'", "^(ncell|nMcon)[0-9]+$") {
                    if `i' == 1 {
                        local scglob "`scglob' `nm'"
                        local scgv_`nm' = r(`nm')
                    }
                    continue
                }
                local ++nsc
                local scn`nsc' "`nm'_L`i'"
                local scv`nsc' = r(`nm')
            }
            tempname tm
            if `"`sdfile'"' != "" {
                preserve
                quietly use `"`sdt`i''.dta"', clear
                quietly generate double mf_over = `lv'
                quietly order mf_over
                quietly save `"`sdt`i''.dta"', replace
                restore
            }
            if "`ppname'" != "" {
                capture confirm matrix __xmf_qbx
                if _rc == 0 {
                    matrix __ovqb`i' = __xmf_qbx
                    matrix __ovqv`i' = __xmf_qvx
                    capture matrix drop __xmf_qbx
                    capture matrix drop __xmf_qvx
                }
            }
            local rmats : r(matrices)
            foreach nm in me inter inter_raw mec {
                local has : list nm in rmats
                if !`has' continue
                matrix `tm' = r(`nm')
                local nr = rowsof(`tm')
                local cn : colnames `tm'
                matrix `tm' = `tm', J(`nr', 1, `lv')
                local ky = cond("`nm'"=="inter", "int", cond("`nm'"=="inter_raw", "intr", "`nm'"))
                matrix colnames `tm' = `cn' over
                capture confirm matrix __ov_`ky'
                if _rc matrix __ov_`ky' = `tm'
                else   matrix __ov_`ky' = __ov_`ky' \ `tm'
            }
            if "`pname'" != "" {
                capture confirm matrix __xmf_pbx
                if _rc == 0 {
                    matrix __ovpb`i' = __xmf_pbx
                    capture matrix drop __xmf_pbx
                }
            }
            foreach k in me int intr {
                capture matrix `tm' = __xmf_G`k'
                if _rc continue
                capture confirm matrix __ov_G`k'
                if _rc matrix __ov_G`k' = `tm'
                else   matrix __ov_G`k' = __ov_G`k' \ `tm'
            }
            capture matrix __ov_V = __xmf_Vexp
            foreach mm in __xmf_Gme __xmf_Gint __xmf_Gintr __xmf_Vexp {
                capture matrix drop `mm'
            }
            matrix __ovrow = (`lv', `nn')
            capture confirm matrix __ov_N
            if _rc matrix __ov_N = __ovrow
            else   matrix __ov_N = __ov_N \ __ovrow
            if `i' == 1 {
                foreach nm in family Fvar Ftype Fcontrast Mcontrast structural mode Fbase Flevels {
                    local r_`nm' `"`r(`nm')'"'
                }
                forvalues j = 1/3 {
                    local rs = cond(`j'==1, "", "`j'")
                    foreach nm in Mvar Mtype Mlevels Mbase {
                        local r_`nm'`rs' `"`r(`nm'`rs')'"'
                    }
                }
                local r_q = r(q)
                local r_level = r(level)
            }
        }
        local ovgm : all matrices "__ovg_*"
        foreach mm of local ovgm {
            capture matrix drop `mm'
        }
        matrix colnames __ov_N = level N
        * covariance across levels: G_all * V * G_all'
        capture {
            matrix __ov_Vme = __ov_Gme * __ov_V * __ov_Gme'
            matrix __ov_Vint = __ov_Gint * __ov_V * __ov_Gint'
            matrix __ov_Vall = (__ov_Gme \ __ov_Gint) * __ov_V * (__ov_Gme \ __ov_Gint)'
        }
        if _rc display as text "(covariance matrices across levels not stored: matrix too large for Stata's matsize)"
        capture confirm matrix __ov_intr
        if _rc == 0 {
            capture matrix __ov_Vintr = __ov_Gintr * __ov_V * __ov_Gintr'
        }
        foreach vv in __ov_Vme __ov_Vint __ov_Vall __ov_Vintr {
            capture confirm matrix `vv'
            if _rc == 0 matrix `vv' = (`vv' + `vv'') / 2
        }
        local ntot 0
        forvalues k = 1/`nov' {
            local ntot = `ntot' + el(__ov_N, `k', 2)
        }
        local zc = invnormal(1 - (1 - `r_level'/100)/2)
        local cilab = strtrim(string(`r_level', "%5.1f"))
        local nme = rowsof(__ov_me) / `nov'
        local nint = rowsof(__ov_int) / `nov'
        *-----------------------------------------------------------
        * overcontrast(a b): difference between two levels of the over variable
        *-----------------------------------------------------------
        if "`overcontrast'" != "" {
            local ia 0
            local ib 0
            local i 0
            foreach lv of local ovlev {
                local ++i
                if `lv' == `oca' local ia `i'
                if `lv' == `ocb' local ib `i'
            }
            capture confirm matrix __ov_Vme
            local okv = (_rc == 0)
            if `ia' == 0 | `ib' == 0 {
                display as error "overcontrast(`oca' `ocb'): both values must be levels of `over' (`ovlev')."
            }
            else if !`okv' {
                display as error "overcontrast(): the covariance matrix across levels is not available (matsize too small); no contrast computed."
            }
            else {
                capture matrix drop __ov_ocme
                capture matrix drop __ov_ocint
                forvalues r = 1/`nme' {
                    local ra = (`ia' - 1)*`nme' + `r'
                    local rb = (`ib' - 1)*`nme' + `r'
                    local ea = el(__ov_me, `ra', 5)
                    local eb = el(__ov_me, `rb', 5)
                    local dd = `eb' - `ea'
                    local vv = el(__ov_Vme,`ra',`ra') + el(__ov_Vme,`rb',`rb') - 2*el(__ov_Vme,`ra',`rb')
                    local sd = .
                    local zd = .
                    local pd = .
                    if `vv' > 1e-24 {
                        local sd = sqrt(`vv')
                        local zd = `dd'/`sd'
                        local pd = 2*normal(-abs(`zd'))
                    }
                    matrix __ov_row = (el(__ov_me,`ra',1), el(__ov_me,`ra',2), el(__ov_me,`ra',3), el(__ov_me,`ra',4), `ea', `eb', `dd', `sd', `zd', `pd', `dd' - `zc'*`sd', `dd' + `zc'*`sd', el(__ov_me,`ra',11))
                    if `r' == 1 matrix __ov_ocme = __ov_row
                    else        matrix __ov_ocme = __ov_ocme \ __ov_row
                }
                matrix colnames __ov_ocme = fcontrast mvalno mvalue type est_a est_b diff se z p lb ub moderator
                forvalues r = 1/`nint' {
                    local ra = (`ia' - 1)*`nint' + `r'
                    local rb = (`ib' - 1)*`nint' + `r'
                    local ea = el(__ov_int, `ra', 4)
                    local eb = el(__ov_int, `rb', 4)
                    local dd = `eb' - `ea'
                    local vv = el(__ov_Vint,`ra',`ra') + el(__ov_Vint,`rb',`rb') - 2*el(__ov_Vint,`ra',`rb')
                    local sd = .
                    local zd = .
                    local pd = .
                    if `vv' > 1e-24 {
                        local sd = sqrt(`vv')
                        local zd = `dd'/`sd'
                        local pd = 2*normal(-abs(`zd'))
                    }
                    matrix __ov_row = (el(__ov_int,`ra',1), el(__ov_int,`ra',2), el(__ov_int,`ra',3), `ea', `eb', `dd', `sd', `zd', `pd', `dd' - `zc'*`sd', `dd' + `zc'*`sd', el(__ov_int,`ra',10))
                    if `r' == 1 matrix __ov_ocint = __ov_row
                    else        matrix __ov_ocint = __ov_ocint \ __ov_row
                }
                matrix colnames __ov_ocint = fcontrast mcontrast type est_a est_b diff se z p lb ub moderator
                local la : label (`over') `oca'
                local lb : label (`over') `ocb'
                display as text _n "{hline 22}{c TT}{hline 59}"
                display as text "Difference between levels of `over': `lb' (`ocb') minus `la' (`oca')   --  marginal effects of F"
                display as text "{hline 22}{c TT}{hline 59}"
                display as text _column(28) "Diff." _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
                local lastj 0
                local lastc 0
                local lastm -1
                forvalues r = 1/`nme' {
                    local jj = el(__ov_ocme,`r',13)
                    local cc = el(__ov_ocme,`r',1)
                    local ms = el(__ov_ocme,`r',2)
                    local mv = el(__ov_ocme,`r',3)
                    local tt = el(__ov_ocme,`r',4)
                    if `jj' != `lastj' | `cc' != `lastc' | `ms' != `lastm' {
                        local rs = cond(`jj'==1, "", "`jj'")
                        local mvn "`r_Mvar`rs''"
                        if `ms' == 0 local sl "Average (observed M)"
                        else if "`r_Mtype`rs''" == "fac" {
                            quietly _xmf_lab `mvn' `mv'
                            local sl "`r(lab)'"
                        }
                        else {
                            local mvs = string(`mv', "%9.4g")
                            local sl "`mvn' = `mvs'"
                        }
                        display as text "{hline 22}{c +}{hline 59}"
                        display as text abbrev("`sl'", 21) _column(23) "{c |}"
                        local lastj `jj'
                        local lastc `cc'
                        local lastm `ms'
                    }
                    local tl = cond(`tt'==1, "  Full", cond(`tt'==2, "  Structural", "  Net"))
                    _xmf_prow "`tl'" `=el(__ov_ocme,`r',7)' `=el(__ov_ocme,`r',8)' `zc'
                }
                display as text "{hline 22}{c BT}{hline 59}"
                display as text _n "{hline 22}{c TT}{hline 59}"
                display as text "Difference between levels of `over': `lb' (`ocb') minus `la' (`oca')   --  interaction effects"
                display as text "{hline 22}{c TT}{hline 59}"
                display as text _column(28) "Diff." _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
                local lastj 0
                local lastc 0
                local lastm -1
                forvalues r = 1/`nint' {
                    local jj = el(__ov_ocint,`r',12)
                    local cc = el(__ov_ocint,`r',1)
                    local mc = el(__ov_ocint,`r',2)
                    local tt = el(__ov_ocint,`r',3)
                    if `jj' != `lastj' | `cc' != `lastc' | `mc' != `lastm' {
                        display as text "{hline 22}{c +}{hline 59}"
                        display as text abbrev("Mod `jj', Fc `cc', Mc `mc'", 21) _column(23) "{c |}"
                        local lastj `jj'
                        local lastc `cc'
                        local lastm `mc'
                    }
                    local tl = cond(`tt'==1, "  Total", cond(`tt'==2, "  Structural", "  Secondary"))
                    _xmf_prow "`tl'" `=el(__ov_ocint,`r',6)' `=el(__ov_ocint,`r',7)' `zc'
                }
                display as text "{hline 22}{c BT}{hline 59}"
                display as text "Difference = level `ocb' minus level `oca'; SE from the covariance matrices across levels: var = Va + Vb - 2*Cab."
            }
        }
        *-----------------------------------------------------------
        * post(name [, me|inter|both]): effects of all levels as one set of estimation results
        *-----------------------------------------------------------
        local posted 0
        if "`pname'" != "" {
            capture confirm matrix __ov_Vall
            local okv = (_rc == 0)
            local nb1 = colsof(__ovpb1)
            local goodpost = `okv'
            if `goodpost' {
                local expect = cond("`pstore'"=="me", `nme', cond("`pstore'"=="inter", `nint', `nme' + `nint'))
                if `expect' != `nb1' local goodpost 0
            }
            if !`goodpost' {
                display as error "post(): could not assemble the covariance matrix across levels (matsize too small, or unexpected dimensions); nothing posted."
            }
            else {
                capture matrix drop __ov_pb
                capture matrix drop __ov_Gp
                local pcn ""
                local pce ""
                local i 0
                foreach lv of local ovlev {
                    local ++i
                    local tag = "_L" + subinstr(subinstr(string(`lv', "%12.0g"), "-", "n", .), ".", "p", .)
                    local cn : colnames __ovpb`i'
                    local ce : coleq __ovpb`i'
                    foreach w of local ce {
                        local w2 = substr("`w'", 1, 32 - length("`tag'"))
                        local pce "`pce' `w2'`tag'"
                    }
                    local pcn "`pcn' `cn'"
                    if `i' == 1 matrix __ov_pb = __ovpb`i'
                    else        matrix __ov_pb = (__ov_pb, __ovpb`i')
                    local ncg = colsof(__ov_Gme)
                    local a1 = (`i' - 1)*`nme' + 1
                    local a2 = `i'*`nme'
                    local b1 = (`i' - 1)*`nint' + 1
                    local b2 = `i'*`nint'
                    if "`pstore'" == "me"         matrix __ov_gk = __ov_Gme[`a1'..`a2', 1..`ncg']
                    else if "`pstore'" == "inter" matrix __ov_gk = __ov_Gint[`b1'..`b2', 1..`ncg']
                    else                          matrix __ov_gk = __ov_Gme[`a1'..`a2', 1..`ncg'] \ __ov_Gint[`b1'..`b2', 1..`ncg']
                    if `i' == 1 matrix __ov_Gp = __ov_gk
                    else        matrix __ov_Gp = __ov_Gp \ __ov_gk
                }
                matrix __ov_pv = __ov_Gp * __ov_V * __ov_Gp'
                matrix __ov_pv = (__ov_pv + __ov_pv') / 2
                matrix colnames __ov_pb = `pcn'
                matrix coleq __ov_pb = `pce'
                matrix colnames __ov_pv = `pcn'
                matrix coleq __ov_pv = `pce'
                matrix rownames __ov_pv = `pcn'
                matrix roweq __ov_pv = `pce'
                local posted = colsof(__ov_pb)
                local depv "`e(depvar)'"
                local ocmd "`e(cmd)'"
                capture estimates drop mforig_tmp
                quietly estimates store mforig_tmp
                _xmf_post, b(__ov_pb) v(__ov_pv) obs(`ntot') depname(`depv') origcmd(`ocmd') kind(`pstore') level(`r_level')
                capture estimates drop `pname'
                quietly estimates store `pname'
                quietly estimates restore mforig_tmp
                quietly estimates drop mforig_tmp
                display as result _n "post(): `posted' effects (all `nov' levels of `over') stored as estimates `pname' (`pstore'); your model is active again."
                display as text "  Equation names end in _L<level> (level value; - is n, . is p). The full covariance matrix across levels is posted,"
                display as text "  so test and lincom can be used across levels, for example (F variable f) lincom [ME_f_1_vs_0_L2]Full_avg - [ME_f_1_vs_0_L1]Full_avg; see matrix list e(b) for the names."
                display as text "  To print a results table, use: esttab `pname', b se varwidth(24)"
            }
            forvalues k = 1/`nov' {
                capture matrix drop __ovpb`k'
            }
            foreach mm in __ov_pb __ov_pv __ov_Gp __ov_gk {
                capture matrix drop `mm'
            }
        }
        *-----------------------------------------------------------
        * savedata(): stack the level files
        *-----------------------------------------------------------
        if `"`sdfile'"' != "" {
            preserve
            quietly use `"`sdt1'.dta"', clear
            forvalues k = 2/`nov' {
                local sdapp "`sdt`k''.dta"
                quietly append using "`sdapp'"
            }
            if "`sdreplace'" != "" quietly save `"`sdfile'"', replace
            else                   quietly save `"`sdfile'"'
            restore
            forvalues k = 1/`nov' {
                capture erase `"`sdt`k''.dta"'
            }
            local sdshow "`sdfile'"
            local sdpwd "`c(pwd)'"
            if strpos("`sdfile'", ":") == 0 & strpos("`sdfile'", "/") == 0 & strpos("`sdfile'", "\\") == 0 {
                local sdshow "`sdpwd'/`sdfile'"
            }
            display as text "Saved effects dataset (all levels of `over'; variable mf_over holds the level): `sdshow'"
        }
        if "`generate'" != "" {
            display as text "generate(): `generate'* variables hold the observation-level effects; each observation takes its value from its own level run."
        }
        *-----------------------------------------------------------
        * postpred(name [, pred|contrasts|both]): predictions / contrasts of all levels as one set of estimation results
        *-----------------------------------------------------------
        if "`ppname'" != "" {
            capture confirm matrix __ovqb1
            if _rc {
                display as error "postpred(): no predictions were returned; nothing posted."
            }
            else {
                capture matrix drop __ov_qb
                capture matrix drop __ov_qv
                local qcn ""
                local qce ""
                local i 0
                foreach lv of local ovlev {
                    local ++i
                    local tag = "_L" + subinstr(subinstr(string(`lv', "%12.0g"), "-", "n", .), ".", "p", .)
                    local cn : colnames __ovqb`i'
                    local ce : coleq __ovqb`i'
                    foreach w of local ce {
                        local w2 = substr("`w'", 1, 32 - length("`tag'"))
                        local qce "`qce' `w2'`tag'"
                    }
                    local qcn "`qcn' `cn'"
                    if `i' == 1 {
                        matrix __ov_qb = __ovqb`i'
                        matrix __ov_qv = __ovqv`i'
                    }
                    else {
                        local na = colsof(__ov_qv)
                        local nb = colsof(__ovqv`i')
                        matrix __ov_qb = (__ov_qb, __ovqb`i')
                        matrix __ov_qv = (__ov_qv, J(`na', `nb', 0) \ J(`nb', `na', 0), __ovqv`i')
                    }
                }
                matrix colnames __ov_qb = `qcn'
                matrix coleq __ov_qb = `qce'
                matrix colnames __ov_qv = `qcn'
                matrix coleq __ov_qv = `qce'
                matrix rownames __ov_qv = `qcn'
                matrix roweq __ov_qv = `qce'
                local nqq = colsof(__ov_qb)
                local depv "`e(depvar)'"
                local ocmd "`e(cmd)'"
                capture estimates drop mforig_tmp
                quietly estimates store mforig_tmp
                _xmf_post, b(__ov_qb) v(__ov_qv) obs(`ntot') depname(`depv') origcmd(`ocmd') kind(`ppkind') level(`r_level')
                capture estimates drop `ppname'
                quietly estimates store `ppname'
                quietly estimates restore mforig_tmp
                quietly estimates drop mforig_tmp
                display as result _n "postpred(): `nqq' predicted values / contrasts (all `nov' levels of `over') stored as estimates `ppname' (`ppkind'); your model is active again."
                display as text "  Equation names end in _L<level> (level value; - is n, . is p). As for postpred() without over(), the covariance matrix is diagonal (SEs only);"
                display as text "  there is no covariance between predictions, so tests across them use only the SEs."
                display as text "  To print a results table, use: esttab `ppname', b se varwidth(24)"
            }
            forvalues k = 1/`nov' {
                capture matrix drop __ovqb`k'
                capture matrix drop __ovqv`k'
            }
            foreach mm in __ov_qb __ov_qv {
                capture matrix drop `mm'
            }
        }
        display as result _n "{hline 82}"
        display as text "over(`over'): `nov' levels. Model estimated once (not re-estimated within levels); each level's effects averaged over that level's observations; r(V_me), r(V_inter), r(V_all) span all levels."
        display as text "Effects differ across levels only through the covariate distribution and the curvature unless `over' is also a moderator of F (F#`over'). Terms that interact F or a moderator with another variable (M#`over', F#M#`over') are not supported;"
        display as text "to compare the F#M moderation between groups, estimate the model separately within each group and run this program on each group."
        display as text "Note: moderator values (percentiles, etc.) are those of the whole estimation sample, so levels are compared at the same M values."
        return matrix me = __ov_me
        return matrix inter = __ov_int
        capture confirm matrix __ov_intr
        if _rc == 0 return matrix inter_raw = __ov_intr
        capture confirm matrix __ov_mec
        if _rc == 0 return matrix mec = __ov_mec
        foreach nm in Vme Vint Vall Vintr {
            capture confirm matrix __ov_`nm'
            if _rc continue
            local rn = cond("`nm'"=="Vme","V_me",cond("`nm'"=="Vint","V_inter",cond("`nm'"=="Vall","V_all","V_inter_raw")))
            return matrix `rn' = __ov_`nm'
        }
        return matrix overN = __ov_N
        return scalar N = `ntot'
        capture confirm matrix __ov_ocme
        if _rc == 0 {
            return matrix overc_me = __ov_ocme
            return matrix overc_inter = __ov_ocint
            return local overcontrast "`overcontrast'"
        }
        return local over "`over'"
        return local overlevels "`ovlev'"
        return scalar nover = `nov'
        return scalar q = `r_q'
        return scalar level = `r_level'
        foreach nm in family Fvar Ftype Fcontrast Mcontrast structural mode Fbase Flevels {
            return local `nm' `"`r_`nm''"'
        }
        forvalues j = 1/3 {
            local rs = cond(`j'==1, "", "`j'")
            foreach nm in Mvar Mtype Mlevels Mbase {
                if `"`r_`nm'`rs''"' != "" return local `nm'`rs' `"`r_`nm'`rs''"'
            }
        }
        forvalues k = 1/`nsc' {
            return scalar `scn`k'' = `scv`k''
        }
        foreach nm of local scglob {
            return scalar `nm' = `scgv_`nm''
        }
        foreach mm in __ov_V __ov_Gme __ov_Gint __ov_Gintr __ovrow {
            capture matrix drop `mm'
        }
        exit
    }
    if "`ovci'" != "" & "`over'" == "" & "`ovtouse'" == "" {
        display as error "ovci requires over()."
        exit 198
    }

    if "`conditional'" != "" & "`unconditional'" != "" {
        display as error "Specify at most one of conditional / unconditional."
        exit 198
    }
    capture mata: st_numscalar("__xmf_ok", xmf_ok())
    if _rc {
        display as error "xtmfbowenfx: the Mata routines are not loaded. Type  discard  and run the command again."
        exit 198
    }
    local nv : word count `varlist'
    local q = `nv' - 1
    forvalues s = 1/`nv' {
        local var`s' : word `s' of `varlist'
        confirm numeric variable `var`s''
        forvalues t = 1/`=`s'-1' {
            if "`var`s''" == "`var`t''" {
                display as error "xtmfbowenfx: the variables must all be different."
                exit 198
            }
        }
    }
    local Fvar "`var1'"
    local Mvar "`var2'"
    local depvar "`e(depvar)'"
    local cmd    "`e(cmd)'"
    local ciwidth = round(`level')
    local cilab = strtrim(string(`level', "%5.1f"))
    local zc = invnormal(1 - (1 - `level'/100)/2)
    local stub "`generate'"

    local strmode 1
    if "`structural'" != "" {
        local structural = lower("`structural'")
        if "`structural'" == "all" local strmode 2
        else if "`structural'" != "own" {
            display as error "xtmfbowenfx: structural() takes own or all."
            exit 198
        }
    }
    local ctrlm = ("`ctrlmeans'" != "")
    * hold: 0 observed values, 1 ctrlmeans, 2 atmeans
    local hold = `ctrlm'
    if "`atmeans'" != "" {
        if `ctrlm' {
            display as error "xtmfbowenfx: atmeans and ctrlmeans cannot be combined."
            exit 198
        }
        local hold 2
    }

    * savedata(): parse and check the file now so that a problem is reported
    * before any computation
    local sdfile ""
    if `"`savedata'"' != "" {
        _xmf_parsesd `savedata'
        local sdfile `"`r(file)'"'
        local sdreplace "`r(replace)'"
        if "`sdreplace'" == "" {
            capture confirm new file `"`sdfile'"'
            if _rc {
                display as error `"xtmfbowenfx: file `sdfile' already exists; use savedata(, replace)."'
                exit 602
            }
        }
    }
    else if "`idvar'" != "" {
        display as error "xtmfbowenfx: idvar() requires savedata()."
        exit 198
    }

    *---------------------------------------------------------------
    * 1. Model family
    *---------------------------------------------------------------
    local family ""
    * modern Stata implements xtologit / xtoprobit on the multilevel (me)
    * engine: e(cmd) is meglm and the user's command is in e(cmd2)/e(cmdline)
    if inlist("`cmd'","meglm","meologit","meoprobit") {
        local cmd2 "`e(cmd2)'"
        if "`cmd2'"=="" {
            local cl_first = lower(`"`e(cmdline)'"')
            if regexm(`"`cl_first'"', "^[ ]*(xtologit|xtoprobit|xtcloglog)") local cmd2 = regexs(1)
        }
        if inlist("`cmd2'","xtologit","xtoprobit","xtcloglog") local cmd "`cmd2'"
    }
    if "`cmd'"=="xtlogit"        local family "logit"
    else if "`cmd'"=="xtprobit"  local family "probit"
    else if "`cmd'"=="xtcloglog" local family "cloglog"
    else if "`cmd'"=="xtpoisson" local family "poisson"
    else if "`cmd'"=="xtnbreg"   local family "nbreg"
    else if "`cmd'"=="xttobit"   local family "tobit"
    else if "`cmd'"=="xtologit"  local family "ologit"
    else if "`cmd'"=="xtoprobit" local family "oprobit"
    else {
        display as error "xtmfbowenfx supports xtlogit, xtprobit, xtcloglog, xtpoisson, xtnbreg, xttobit, xtologit, xtoprobit (random effects) only."
        display as error "Model currently in memory: `cmd'."
        exit 198
    }
    local famlabel "`cmd'"
    local cl_re = lower(`"`e(cmdline)'"')
    if regexm(`"`cl_re'"', ",.*[ ](fe|pa)([ ]|$|,)") {
        display as error "xtmfbowenfx requires the random-effects (re) specification;"
        display as error "a fe or pa option was detected on the estimation command line."
        exit 198
    }
    if `qpoints' < 2 | `qpoints' > 100 {
        display as error "xtmfbowenfx: qpoints() must be between 2 and 100."
        exit 198
    }
    if !inlist("`family'","ologit","oprobit") & `outcome' != -999 {
        display as error "xtmfbowenfx: outcome() only applies to xtologit and xtoprobit."
        exit 198
    }
    if "`family'"!="tobit" & ("`conditional'"!="" | "`unconditional'"!="") {
        display as error "xtmfbowenfx: conditional/unconditional only apply to xttobit."
        exit 198
    }
    if "`famlabel'"=="" local famlabel "`family'"
    if "`cmd'"=="logistic" local famlabel "logistic"

    local inflfn 1
    if inlist("`family'","zinb","zip") {
        if "`e(inflate)'"=="probit" local inflfn 2
        else {
            local cl_infl = lower(`"`e(cmdline)'"')
            if regexm(`"`cl_infl'"', ",.*[ ]probit([ ]|$|,)") local inflfn 2
        }
    }
    if inlist("`family'","ologit","oprobit") & `outcome'==-999 {
        display as error "For `family' you must specify outcome(#): the outcome category whose"
        display as error "probability P(Y=outcome|x) is used as G()."
        exit 198
    }
    local unc = 1
    if "`family'"=="tobit" & "`conditional'"!="" local unc = 0

    local famcode = 0
    if "`family'"=="logit"   local famcode 1
    if "`family'"=="probit"  local famcode 2
    if "`family'"=="cloglog" local famcode 3
    if inlist("`family'","poisson","nbreg") local famcode 4
    if inlist("`family'","zip","zinb")      local famcode 5
    if "`family'"=="ologit"  local famcode 6
    if "`family'"=="oprobit" local famcode 7
    if "`family'"=="tobit"   local famcode 8

    *---------------------------------------------------------------
    * 2. Types of F and of each moderator: continuous, or factor (a 0/1
    *    dummy counts as a 2-level factor, however it was entered).
    *    Variable index s: 1 = F, 2..nv = moderators 1..q.
    *---------------------------------------------------------------
    tempvar esamp
    quietly gen byte `esamp' = e(sample)
    tempvar mfsub
    quietly gen byte `mfsub' = `esamp'
    if "`ovtouse'" != "" quietly replace `mfsub' = `esamp' & `ovtouse'
    quietly count if `esamp'
    local Nobs = r(N)
    if "`ovtouse'" != "" {
        quietly count if `mfsub'
        local Nobs = r(N)
    }

    local cnm : colnames e(b)
    local ceq : coleq e(b)
    local K = colsof(e(b))

    forvalues s = 1/`nv' {
        local vv "`var`s''"
        capture assert inlist(`vv',0,1) if `esamp'
        local dum`s' = (_rc==0)
        if `dum`s'' {
            quietly summarize `vv' if `esamp', meanonly
            if r(min) == r(max) {
                display as error "xtmfbowenfx: `vv' has fewer than 2 levels in the estimation sample."
                exit 198
            }
        }
        local infac`s' 0
        local present`s' 0
        foreach nm of local cnm {
            local pcs = subinstr("`nm'", "#", " ", .)
            foreach p of local pcs {
                if regexm("`p'", "^((c|[0-9]+[bno]*|o)\.)?(.+)$") {
                    local pv = regexs(3)
                    local pp = regexs(2)
                    if "`pv'" == "`vv'" {
                        local present`s' 1
                        if regexm("`pp'", "^[0-9]+[bno]*$") local infac`s' 1
                    }
                }
            }
        }
        if !`present`s'' {
            display as error "xtmfbowenfx: variable `vv' does not appear in the fitted model's e(b)."
            exit 198
        }
        if `dum`s'' | `infac`s'' local type`s' "fac"
        else                      local type`s' "cont"
        local levs`s' ""
        local nl`s' 0
        if `dum`s'' {
            local levs`s' "0 1"
            local nl`s' 2
        }
        else if `infac`s'' {
            quietly levelsof `vv' if `esamp', local(lv)
            local levs`s' "`lv'"
            local nl`s' : word count `lv'
            if `nl`s'' < 2 {
                display as error "xtmfbowenfx: `vv' has fewer than 2 levels in the estimation sample."
                exit 198
            }
        }
    }
    local Fc = ("`type1'"=="cont")
    forvalues j = 1/3 {
        local Mc`j' 0
    }
    forvalues j = 1/`q' {
        local s = `j' + 1
        local Mc`j' = ("`type`s''"=="cont")
    }

    * postpred(name [, pred|contrasts|both]): store predicted values / contrasts (needs predgraph)
    local ppname ""
    local ppkind "both"
    local ppgonly ""
    if `"`postpred'"' != "" {
        gettoken ppname pprest : postpred, parse(",")
        local ppname = strtrim("`ppname'")
        local pprest = lower(strtrim(subinstr(`"`pprest'"', ",", "", 1)))
        capture confirm name `ppname'
        if _rc | "`ppname'" == "" {
            display as error "xtmfbowenfx: postpred() needs a valid name (letters, digits, underscore; up to 32 characters)."
            exit 198
        }
        if "`pprest'" != "" {
            if !inlist("`pprest'", "pred", "contrasts", "both") {
                display as error "xtmfbowenfx: postpred(name, ...) takes pred, contrasts or both."
                exit 198
            }
            local ppkind "`pprest'"
        }
        * postpred() alone computes the predictions without drawing the prediction graphs
        if "`predgraph'" == "" {
            local predgraph "predgraph"
            local ppgonly 1
        }
    }

    * post(name [, me|inter|both]): store the effects as estimation results for esttab/estout
    local pname ""
    local pstore "both"
    if `"`post'"' != "" {
        gettoken pname prest : post, parse(",")
        local pname = strtrim("`pname'")
        local prest = lower(strtrim(subinstr(`"`prest'"', ",", "", 1)))
        capture confirm name `pname'
        if _rc | "`pname'" == "" {
            display as error "xtmfbowenfx: post() needs a valid name (letters, digits, underscore; up to 32 characters)."
            exit 198
        }
        if "`prest'" != "" {
            if !inlist("`prest'", "me", "inter", "both") {
                display as error "xtmfbowenfx: post(name, ...) takes me, inter or both."
                exit 198
            }
            local pstore "`prest'"
        }
    }
    * savegraph(path[, replace]): the extension of path selects the format.
    * .gph (the default when there is no extension) uses graph save; png, pdf, eps, tif, jpg, svg ...
    * use graph export.  replace (inside savegraph()) allows overwriting existing files.
    local sgbase ""
    local sgext "gph"
    local sgrep ""
    if `"`savegraph'"' != "" {
        local sgraw = subinstr(`"`savegraph'"', `"""', "", .)
        local sgraw = strtrim(`"`sgraw'"')
        if regexm(`"`sgraw'"', "^(.*),[ ]*[Rr][Ee][Pp][Ll][Aa][Cc][Ee][ ]*$") {
            local sgraw = strtrim(regexs(1))
            local sgrep "replace"
        }
        if regexm(`"`sgraw'"', "^(.*)\.(png|pdf|eps|tif|tiff|jpg|jpeg|svg|emf|ps|gph)$") {
            local sgbase = regexs(1)
            * extension only, e.g. savegraph(.jpg): files are named after the graphs themselves
            if `"`sgbase'"' == "" local sgbase "@@"
            local sgext = lower(regexs(2))
            if "`sgext'" == "jpeg" local sgext "jpg"
            if "`sgext'" == "tiff" local sgext "tif"
        }
        else local sgbase `"`sgraw'"'
    }
    * graphkeep / gtag(): suffix on every graph name (and saved .gph name) so that
    * graphs from an earlier call (e.g. another dependent variable) are not replaced
    local gtagx ""
    if "`gtag'" != "" local gtagx = "_" + substr("`gtag'", 1, 8)
    else if "`graphkeep'" != "" local gtagx = "_" + substr("`e(depvar)'", 1, 8)
    local ovsfx ""
    local ovv ""
    local ovcio ""
    if "`ovci'" != "" local ovcio "ci"
    if "`ovtouse'" != "" local ovv = substr(`"`ovlabel'"', 1, strpos(`"`ovlabel'"', " = ") - 1)
    * legend title: the variable label of the over variable if it has one, else its name
    if "`ovv'" != "" {
        local ovvl : variable label `ovv'
        local ovvl = subinstr(`"`ovvl'"', `"""', "", .)
        local ovvl = subinstr(`"`ovvl'"', "(", "[", .)
        local ovvl = subinstr(`"`ovvl'"', ")", "]", .)
        if `"`ovvl'"' != "" local ovv `"`ovvl'"'
    }
    if "`ovtouse'" != "" local ovsfx "_L`ovidx'"
    * with over() and graphkeep/gtag(): the tag also carries the first 3 characters of the over
    * variable's name (and the other part is cut to 5), so that runs over different variables do not
    * replace each other's graphs
    local gtago "`gtagx'"
    local gtagd "`gtagx'"
    local ovtagx ""
    if "`gtagx'" != "" & "`ovtouse'" != "" {
        local gtagd = substr("`gtagx'", 1, 6)
        local ovtagx = "_" + substr(substr(`"`ovlabel'"', 1, strpos(`"`ovlabel'"', " = ") - 1), 1, 3)
        local gtagx "`gtagd'`ovtagx'"
    }
    local gnlen = cond("`gtagx'" == "", 16, 10) - cond("`ovsfx'" == "", 0, 3)
    if "`ovtagx'" != "" local gnlen 6
    * if the savegraph() path already contains the tag (e.g. the dependent variable's name),
    * do not add the tag to the file names a second time
    local sgtagdup 0
    if "`gtagx'" != "" & `"`sgbase'"' != "" {
        if strpos(lower(`"`sgbase'"'), lower(substr("`gtago'", 2, .))) > 0 local sgtagdup 1
    }
    if `"`ytitle'"' != "" & "`predgraph'" == "" {
        display as error "xtmfbowenfx: ytitle() requires predgraph."
        exit 198
    }
    * fvals(): F values for predgraph (continuous F only)
    if "`fvals'" != "" {
        if "`predgraph'" == "" {
            display as error "xtmfbowenfx: fvals() requires predgraph."
            exit 198
        }
        if "`type1'" != "cont" {
            display as error "xtmfbowenfx: fvals() applies only to a continuous F (`Fvar' is a dummy/factor variable)."
            exit 198
        }
        if `: word count `fvals'' < 2 {
            display as error "xtmfbowenfx: fvals() needs at least two values."
            exit 198
        }
    }

    * logf / logm / lnmods(): which variables were entered as ln()
    local lfon = ("`logf'" != "")
    if `lfon' & "`type1'" != "cont" {
        display as error "xtmfbowenfx: logf specified, but F (`Fvar') is a dummy/factor variable -- logf applies only to a continuous F."
        exit 198
    }
    forvalues j = 1/3 {
        local lm`j' 0
    }
    if "`logm'" != "" {
        local nlm 0
        forvalues j = 1/`q' {
            local s = `j' + 1
            if "`type`s''" == "cont" {
                local lm`j' 1
                local ++nlm
            }
        }
        if `nlm' == 0 {
            display as error "xtmfbowenfx: logm specified, but no moderator is continuous."
            exit 198
        }
    }
    foreach v of local lnmods {
        local pos 0
        forvalues j = 1/`q' {
            local s = `j' + 1
            if "`var`s''" == "`v'" local pos `j'
        }
        if !`pos' {
            display as error "xtmfbowenfx: lnmods(): `v' is not one of the moderators."
            exit 198
        }
        local s = `pos' + 1
        if "`type`s''" != "cont" {
            display as error "xtmfbowenfx: lnmods(): `v' is a dummy/factor variable; only a continuous moderator can be logged."
            exit 198
        }
        local lm`pos' 1
    }
    local anylog = `lfon'
    forvalues j = 1/`q' {
        if `lm`j'' local anylog 1
    }
    if "`graphscale'" != "" & !`anylog' {
        display as error "xtmfbowenfx: graphscale() requires logf, logm and/or lnmods()."
        exit 198
    }
    local gscale = lower(cond("`graphscale'"=="", cond(`anylog',"raw","log"), "`graphscale'"))
    if !inlist("`gscale'","log","raw") {
        display as error "xtmfbowenfx: graphscale() takes log or raw."
        exit 198
    }
    * netgrid / netsd() / netshow()
    local dogrid = ("`netgrid'" != "")
    local dopred = ("`predgraph'" != "")
    if `spread' != -99 {
        if !`dopred' {
            display as error "xtmfbowenfx: spread() requires predgraph."
            exit 198
        }
        if `spread' <= 0 | `spread' >= 1 {
            display as error "xtmfbowenfx: spread() takes a number between 0 and 1 (units of the distance between F values)."
            exit 198
        }
    }
    if !`dopred' & ("`ycommon'" != "" | "`colfirst'" != "") {
        display as error "xtmfbowenfx: ycommon and colfirst apply to the combined predgraph figure and require predgraph."
        exit 198
    }
    local pq 1
    local pqname "all"
    local pqlist "1 2 3"
    if "`predshow'" != "" {
        if !`dopred' {
            display as error "xtmfbowenfx: predshow() requires predgraph."
            exit 198
        }
        local predshow = lower("`predshow'")
        if "`predshow'" == "full" {
            local pqlist "1"
            local pqname "full"
        }
        else if inlist("`predshow'", "struct", "structural") {
            local pqlist "2"
            local pqname "structural"
        }
        else if "`predshow'" == "net" {
            local pqlist "3"
            local pqname "net"
        }
        else if inlist("`predshow'", "full_net", "fullnet", "full net", "full_net ") {
            local pqlist "1 3"
            local pqname "full_net"
        }
        else if "`predshow'" != "all" {
            display as error "xtmfbowenfx: predshow() takes full, struct, net, full_net or all."
            exit 198
        }
    }
    if "`gridcontrast'" != "" & !`dogrid' {
        display as error "xtmfbowenfx: gridcontrast() requires netgrid."
        exit 198
    }
    if "`gridcontrast'" != "" & ("`over'" != "" | "`ovtouse'" != "") {
        display as error "xtmfbowenfx: gridcontrast() cannot be combined with over()."
        exit 198
    }
    if "`gridcontrast'" != "" {
        * any number of contrasts, four numbers each (r1 c1 r2 c2); commas between contrasts are optional
        local gcflat = subinstr(`"`gridcontrast'"', ",", " ", .)
        local ngcn : word count `gcflat'
        if `ngcn' == 0 | mod(`ngcn', 4) != 0 {
            display as error "xtmfbowenfx: gridcontrast() takes four numbers per contrast (row1 col1 row2 col2); you gave `ngcn'."
            exit 198
        }
        forvalues w = 1/`ngcn' {
            local gx : word `w' of `gcflat'
            capture confirm integer number `gx'
            if _rc | real("`gx'") < 1 {
                display as error "xtmfbowenfx: gridcontrast(): `gx' is not a positive integer."
                exit 198
            }
        }
        if strpos(`"`gridcontrast'"', ",") > 0 {
            local gcrest `"`gridcontrast'"'
            while `"`gcrest'"' != "" {
                gettoken gcpiece gcrest : gcrest, parse(",")
                if `"`gcpiece'"' == "," continue
                local gcnw : word count `gcpiece'
                if `gcnw' != 4 {
                    display as error "xtmfbowenfx: gridcontrast(): each group between commas needs four numbers (row1 col1 row2 col2)."
                    exit 198
                }
            }
        }
        local ngc = `ngcn'/4
        forvalues kc = 1/`ngc' {
            local gcr1_`kc' : word `=4*`kc'-3' of `gcflat'
            local gcc1_`kc' : word `=4*`kc'-2' of `gcflat'
            local gcr2_`kc' : word `=4*`kc'-1' of `gcflat'
            local gcc2_`kc' : word `=4*`kc'' of `gcflat'
            if `gcr1_`kc'' == `gcr2_`kc'' & `gcc1_`kc'' == `gcc2_`kc'' {
                display as error "xtmfbowenfx: gridcontrast(): in contrast `kc' the two cells are the same."
                exit 198
            }
        }
    }
    if !`dogrid' & "`netsd'" != "" {
        display as error "xtmfbowenfx: netsd() requires netgrid."
        exit 198
    }
    if !`dogrid' & "`mecontrast'" == "" & "`netshow'" != "" {
        display as error "xtmfbowenfx: netshow() requires netgrid or mecontrast()."
        exit 198
    }
    if "`netsd'" == "" local netsd "0.5 1 1.5"
    local shfull 1
    local shstr  1
    local shnet  1
    if "`netshow'" != "" {
        local shfull 0
        local shstr  0
        local shnet  0
        foreach w of local netshow {
            local w = lower("`w'")
            if "`w'" == "all" {
                local shfull 1
                local shstr  1
                local shnet  1
            }
            else if "`w'" == "full" local shfull 1
            else if inlist("`w'", "struct", "structural") local shstr 1
            else if "`w'" == "net" local shnet 1
            else {
                display as error "xtmfbowenfx: netshow() takes full, struct, net or all."
                exit 198
            }
        }
    }

    * option lists indexed by variable s
    local bopt1 `fbase'
    local bopt2 `mbase'
    local bopt3 `mbase2'
    local bopt4 `mbase3'
    local oname1 "fbase"
    local oname2 "mbase"
    local oname3 "mbase2"
    local oname4 "mbase3"
    local mvl2 "`mvals'"
    local mvl3 "`mvals2'"
    local mvl4 "`mvals3'"
    if `q' < 2 & ("`mvals2'" != "" | `mbase2' != -999999) {
        display as error "xtmfbowenfx: mbase2()/mvals2() need a second moderator."
        exit 198
    }
    if `q' < 3 & ("`mvals3'" != "" | `mbase3' != -999999) {
        display as error "xtmfbowenfx: mbase3()/mvals3() need a third moderator."
        exit 198
    }

    forvalues s = 1/`nv' {
        local base`s' ""
        if "`type`s''"=="fac" {
            local base`s' : word 1 of `levs`s''
            * the base level of the fitted model: its coefficient name carries a "b", e.g. 3b.Modality
            local mbfound`s' ""
            local cnall : colfullnames e(b)
            foreach lv of local levs`s' {
                if regexm(" `cnall' ", "[ :#]`lv'b\.`var`s''([ #])") local mbfound`s' "`lv'"
            }
            if "`mbfound`s''" != "" local base`s' "`mbfound`s''"
            if `bopt`s'' != -999999 {
                local okb : list posof "`bopt`s''" in levs`s'
                if !`okb' {
                    display as error "xtmfbowenfx: `oname`s''(`bopt`s'') is not a level of `var`s'' in the estimation sample (levels: `levs`s'')."
                    exit 198
                }
                local base`s' "`bopt`s''"
                if "`mbfound`s''" != "" & "`mbfound`s''" != "`bopt`s''" {
                    display as text "note: `oname`s''(`bopt`s'') is not the base level of `var`s'' in the fitted model (`mbfound`s''); contrasts are against `bopt`s'', and Net is 0 at the model's base level."
                }
            }
        }
        else if `bopt`s'' != -999999 {
            display as error "xtmfbowenfx: `oname`s''() applies only when `var`s'' is a factor/dummy variable."
            exit 198
        }
        if `s' >= 2 {
            if "`type`s''"=="fac" & "`mvl`s''" != "" {
                display as error "xtmfbowenfx: mvals() applies only to a continuous moderator (`var`s'' is a factor)."
                exit 198
            }
        }
    }

    * fcontrast()/mcontrast(): base (default; each level vs the base level)
    * or pairwise (every pair of levels, the later level vs the earlier one)
    local fcontrast = lower(cond("`fcontrast'"=="","base","`fcontrast'"))
    local mcontrast = lower(cond("`mcontrast'"=="","base","`mcontrast'"))
    foreach side in f m {
        if !inlist("``side'contrast'","base","pairwise") {
            display as error "xtmfbowenfx: `side'contrast() takes base or pairwise."
            exit 198
        }
    }
    if "`fcontrast'"=="pairwise" {
        if "`type1'" != "fac" {
            display as error "xtmfbowenfx: fcontrast(pairwise) applies only when F is a factor/dummy variable."
            exit 198
        }
        if `fbase' != -999999 {
            display as error "xtmfbowenfx: fbase() and fcontrast(pairwise) cannot be combined."
            exit 198
        }
    }
    if "`mcontrast'"=="pairwise" {
        local anyfac 0
        forvalues s = 2/`nv' {
            if "`type`s''"=="fac" {
                local anyfac 1
                if `bopt`s'' != -999999 {
                    display as error "xtmfbowenfx: `oname`s''() and mcontrast(pairwise) cannot be combined."
                    exit 198
                }
            }
        }
        if !`anyfac' {
            display as error "xtmfbowenfx: mcontrast(pairwise) applies only when a moderator is a factor/dummy variable."
            exit 198
        }
    }

    *---------------------------------------------------------------
    * 3. Parse every e(b) column into a role
    *    role 0 control (main eq), 1 inflation-eq control (zip/zinb),
    *         2 cutpoint, 3 F/M term, 4 ignored (ancillary / omitted)
    *    spec columns: role fk fl mod mk ml cutno
    *---------------------------------------------------------------
    matrix __xmf_b = e(b)
    matrix __xmf_V = e(V)
    matrix __xmf_spec = J(`K', 7, 0)
    local xvars ""
    local xcols ""
    local nFcols 0
    forvalues j = 1/3 {
        local nFM`j' 0
    }
    local tsigcol 0
    local tsigtype ""
    forvalues j = 1/20 {
        local cutcol`j' 0
    }

    local eqmain : word 1 of `ceq'
    forvalues k = 1/`K' {
        local nm : word `k' of `cnm'
        local eq : word `k' of `ceq'

        local isanc 0
        local cutno 0
        if "`family'"=="tobit" {
            if inlist("`nm'","sigma","var(e.`depvar')") | inlist("`eq'","sigma","var(e.`depvar')") {
                local isanc 1
                local tsigcol `k'
                local tsigtype = cond(strpos("`nm'`eq'","var(e.")>0, "var", "sd")
            }
        }
        if inlist("`family'","nbreg","zinb") {
            if inlist("`nm'","lnalpha","alpha") | inlist("`eq'","lnalpha","alpha") local isanc 1
        }
        if inlist("`family'","ologit","oprobit") {
            if regexm("`nm'", "^cut([0-9]+)$") {
                local cutno = regexs(1)
                local isanc 1
            }
            else if regexm("`eq'", "^cut([0-9]+)$") {
                local cutno = regexs(1)
                local isanc 1
            }
        }
        if "`eq'" == "/" local isanc 1
        * panel models: everything outside the main (first) equation, and
        * every random-effect / dispersion parameter, is ancillary
        if "`eq'" != "`eqmain'" local isanc 1
        if inlist("`nm'","lnsig2u","lnsig2e","ln_r","ln_s","lnalpha","sigma_u","sigma_e","lns1_1_1") local isanc 1
        if inlist("`eq'","lnsig2u","lnsig2e","ln_r","ln_s","lnalpha","sigma_u","sigma_e","lns1_1_1") local isanc 1
        foreach un in `siguname' `sigename' `rname' `sname' {
            if "`nm'"=="`un'" | "`eq'"=="`un'" local isanc 1
        }
        if `isanc' & `cutno'==0 & inlist("`family'","ologit","oprobit") {
            if regexm("`eq':`nm'", "(^|[:/])cut([0-9]+)(:|$)") local cutno = regexs(2)
        }
        if `isanc' {
            matrix __xmf_spec[`k',1] = cond(`cutno'>0, 2, 4)
            matrix __xmf_spec[`k',7] = `cutno'
            if `cutno' > 0 local cutcol`cutno' `k'
            continue
        }

        local isinfl = (inlist("`family'","zip","zinb") & "`eq'"=="inflate")

        local nF 0
        local nM 0
        local nO 0
        local fk 0
        local fl 0
        local mk 0
        local ml 0
        local mod 0
        local omit 0
        local expr ""
        if "`nm'" == "_cons" {
            local expr "1"
        }
        else {
            local pcs = subinstr("`nm'", "#", " ", .)
            foreach p of local pcs {
                local pv ""
                local pkind ""
                local plev 0
                if regexm("`p'", "^c\.(.+)$") {
                    local pv = regexs(1)
                    local pkind "c"
                }
                else if regexm("`p'", "^([0-9]+)([bno]*)\.(.+)$") {
                    local plev  = regexs(1)
                    local pflag = regexs(2)
                    local pv    = regexs(3)
                    local pkind "l"
                    if "`pflag'" != "" local omit 1
                }
                else if regexm("`p'", "^o\.(.+)$") {
                    local pv = regexs(1)
                    local pkind "c"
                    local omit 1
                }
                else {
                    local pv "`p'"
                    local pkind "c"
                }

                * which of the model's variables is this piece?  (0 = none)
                local pidx 0
                forvalues s = 1/`nv' {
                    if "`pv'" == "`var`s''" local pidx `s'
                }
                if `pidx' > 0 & `isinfl' {
                    display as error "F or a moderator appears to be included in the `family' inflate() equation."
                    display as error "xtmfbowenfx only supports F/M entering the main equation. Aborting."
                    exit 198
                }
                if `pidx' == 1 {
                    local ++nF
                    if "`type1'" == "cont" {
                        if "`pkind'" != "c" {
                            display as error "xtmfbowenfx: `Fvar' is continuous but appears with a level (`p') in e(b)."
                            exit 198
                        }
                        local fk 1
                    }
                    else {
                        if "`pkind'" == "l" {
                            local fk 2
                            local fl `plev'
                        }
                        else if `dum1' {
                            local fk 2
                            local fl 1
                        }
                        else {
                            display as error "xtmfbowenfx: `Fvar' is a multi-level factor but term `p' enters it as continuous."
                            display as error "Enter it with factor-variable notation, i.`Fvar'."
                            exit 198
                        }
                    }
                }
                else if `pidx' >= 2 {
                    local ++nM
                    local mod = `pidx' - 1
                    if "`type`pidx''" == "cont" {
                        if "`pkind'" != "c" {
                            display as error "xtmfbowenfx: `pv' is continuous but appears with a level (`p') in e(b)."
                            exit 198
                        }
                        local mk 1
                    }
                    else {
                        if "`pkind'" == "l" {
                            local mk 2
                            local ml `plev'
                        }
                        else if `dum`pidx'' {
                            local mk 2
                            local ml 1
                        }
                        else {
                            display as error "xtmfbowenfx: `pv' is a multi-level factor but term `p' enters it as continuous."
                            display as error "Enter it with factor-variable notation, i.`pv'."
                            exit 198
                        }
                    }
                }
                else {
                    local ++nO
                    if "`pkind'" == "l" local pexp "(`pv'==`plev')"
                    else                local pexp "`pv'"
                    if "`expr'" == "" local expr "(`pexp')"
                    else              local expr "`expr'*(`pexp')"
                }
            }
        }

        if `omit' {
            matrix __xmf_spec[`k',1] = 4
            continue
        }
        if `nF' > 1 | `nM' > 1 {
            display as error "xtmfbowenfx: term `nm' contains F or a moderator more than once, or two moderators together"
            display as error "(squares, higher-order terms and moderator-by-moderator interactions are not supported)."
            exit 198
        }
        if (`nF' + `nM') > 0 & `nO' > 0 {
            display as error "xtmfbowenfx: term `nm' interacts F or a moderator with another variable."
            display as error "Only F, the moderators, and the F#M terms (plus terms without F or M) are supported."
            exit 198
        }
        if (`nF' + `nM') > 0 {
            matrix __xmf_spec[`k',1] = 3
            matrix __xmf_spec[`k',2] = `fk'
            matrix __xmf_spec[`k',3] = `fl'
            matrix __xmf_spec[`k',4] = `mod'
            matrix __xmf_spec[`k',5] = `mk'
            matrix __xmf_spec[`k',6] = `ml'
            if `nF' > 0 local ++nFcols
            if `nF' > 0 & `nM' > 0 local ++nFM`mod'
            continue
        }

        * control column: build its data variable
        tempvar xv
        quietly generate double `xv' = `expr' if `esamp'
        local xvars "`xvars' `xv'"
        local xcols "`xcols' `k'"
        matrix __xmf_spec[`k',1] = cond(`isinfl', 1, 0)
    }

    if `nFcols' == 0 {
        display as error "xtmfbowenfx: no coefficient for `Fvar' was found in e(b)."
        exit 198
    }
    forvalues j = 1/`q' {
        if `nFM`j'' == 0 {
            local s = `j' + 1
            display as error "xtmfbowenfx: no `Fvar'#`var`s'' interaction coefficient was found in e(b)."
            display as error "Fit the model with factor-variable notation, e.g.  ... i.`Fvar'##i.`var`s''  or  c.`Fvar'##c.`var`s''."
            exit 198
        }
    }

    *---------------------------------------------------------------
    * 4. Family parameters
    *---------------------------------------------------------------
    * random-effect integration (see header): sigma_u etc. are read from
    * e(); they are held fixed in the delta method, as in xtbowenfx.
    local nq 0
    local delta 1
    local scl 1
    local sigu .
    local sige .
    local sigcomb .
    if inlist("`cmd'","xtlogit","xtprobit","xtcloglog","xtologit","xtoprobit") {
        quietly _xmf_sigu, siguname(`siguname')
        local sigu = r(sigu)
        if `sigu' >= . {
            display as error "xtmfbowenfx: could not find sigma_u for `cmd' (no e(sigma_u), no lnsig2u / lns1_1_1 column)."
            display as error "Run 'matrix list e(b)' and supply siguname() with the log-variance column."
            exit 198
        }
        if inlist("`cmd'","xtprobit","xtoprobit") local delta = sqrt(1 + `sigu'^2)
        else local nq = `qpoints'
        if "`verbose'" != "" display as text "  panel-level sigma_u = `sigu'"
    }
    else if "`cmd'"=="xtpoisson" {
        local cl_p = lower(`"`e(cmdline)'"')
        if regexm(`"`cl_p'"', ",.*[ ]normal([ ]|$|,)") {
            quietly _xmf_sigu, siguname(`siguname')
            local sigu = r(sigu)
            if `sigu' >= . {
                display as error "xtmfbowenfx: xtpoisson, re normal: could not find sigma_u (supply siguname())."
                exit 198
            }
            local scl = exp(`sigu'^2/2)
            if "`verbose'" != "" display as text "  re normal: sigma_u = `sigu', scale exp(sigma_u^2/2) = `scl'"
        }
        else if "`verbose'" != "" display as text "  re (gamma, default): no correction needed, G(u)=exp(u)"
    }
    else if "`cmd'"=="xtnbreg" {
        local tryr = cond("`rname'"=="","ln_r","`rname'")
        local trys = cond("`sname'"=="","ln_s","`sname'")
        quietly _xmf_getanc `tryr'
        local rok "`r(ok)'"
        local rval = r(val)
        quietly _xmf_getanc `trys'
        local sok "`r(ok)'"
        local sval = r(val)
        if "`rok'"!="1" | "`sok'"!="1" {
            display as error "xtmfbowenfx: could not find the xtnbreg dispersion parameters (`tryr', `trys')."
            display as error "Confirm the model was estimated with re, or supply rname()/sname()."
            exit 198
        }
        local rr = exp(`rval')
        local ss = exp(`sval')
        if `rr' <= 1 {
            display as error "xtmfbowenfx: the estimated r (`rr') does not exceed 1, so E[y|x] is not finite."
            exit 198
        }
        local scl = `ss'/(`rr'-1)
        if "`verbose'" != "" display as text "  r=`rr'  s=`ss'  ->  marginal-mean scale factor s/(r-1) = `scl'"
    }
    else if "`cmd'"=="xttobit" {
        local trysu = cond("`siguname'"=="","lnsig2u","`siguname'")
        local tryse = cond("`sigename'"=="","lnsig2e","`sigename'")
        quietly _xmf_getanc `trysu'
        local ok1 "`r(ok)'"
        local val1 = r(val)
        quietly _xmf_getanc `tryse'
        local ok2 "`r(ok)'"
        local val2 = r(val)
        if "`ok1'"=="1" & "`ok2'"=="1" {
            local sigu = exp(`val1'/2)
            local sige = exp(`val2'/2)
        }
        else if "`siguname'"=="" & "`sigename'"=="" {
            quietly _xmf_getanc sigma_u
            local ok3 "`r(ok)'"
            local val3 = r(val)
            quietly _xmf_getanc sigma_e
            local ok4 "`r(ok)'"
            local val4 = r(val)
            if "`ok3'"=="1" & "`ok4'"=="1" {
                local sigu = `val3'
                local sige = `val4'
            }
        }
        if `sigu' >= . | `sige' >= . {
            display as error "xtmfbowenfx: could not locate xttobit's sigma_u / sigma_e (tried lnsig2u/lnsig2e, then sigma_u/sigma_e)."
            display as error "Run 'matrix list e(b)' and supply siguname()/sigename()."
            exit 198
        }
        local sigcomb = sqrt(`sigu'^2 + `sige'^2)
        if "`verbose'" != "" display as text "  sigma_u=`sigu' sigma_e=`sige' -> combined sigma = `sigcomb'"
    }
    if `nq' > 0 mata: xmf_gh(`nq', `sigu')

    local ta = .
    local tb = .
    local tsig = .
    local ttype = 0
    local khi = 0
    local klo = 0
    if "`family'"=="tobit" {
        local cmdline = "`e(cmdline)'"
        if regexm("`cmdline'", "ll\( *([0-9.eE+-]+) *\)") local ta = real(regexs(1))
        if regexm("`cmdline'", "ul\( *([0-9.eE+-]+) *\)") local tb = real(regexs(1))
        * A limit given as anything other than a plain number (e.g. a variable
        * name, ll(lowvar)) cannot be read from the command line. Stop with an
        * error rather than silently analyzing a different model.
        if (regexm("`cmdline'", "ll\(") & `ta'==.) | (regexm("`cmdline'", "ul\(") & `tb'==.) {
            display as error "xtmfbowenfx: ll() and ul() must be given as plain numbers (e.g., ll(0) ul(100))."
            display as error "A variable (or expression) as a censoring limit cannot be read from the"
            display as error "estimation command line, so the limits would be wrong."
            exit 198
        }
        if `ta'==. & `tb'==. {
            display as text "Note: no ll()/ul() found on the tobit command line; assuming the"
            display as text "      classical default ll(0). Verify this matches your model."
            local ta = 0
        }
        if `ta'!=. & `tb'!=.      local ttype 3
        else if `ta'!=.           local ttype 1
        else                      local ttype 2
        local tsig = `sigcomb'
    }
    if inlist("`family'","ologit","oprobit") {
        capture local kcat = e(k_cat)
        if "`kcat'"=="" | "`kcat'"=="." {
            local kcat = 1
            forvalues jj = 1/20 {
                if `cutcol`jj'' > 0 local kcat = `kcat' + 1
            }
        }
        if `outcome'<1 | `outcome'>`kcat' {
            display as error "outcome(`outcome') is not valid (model has `kcat' categories, 1..`kcat')."
            exit 198
        }
        if `outcome' < `kcat' {
            local khi = `cutcol`outcome''
            if `khi' == 0 {
                display as error "xtmfbowenfx: could not locate cutpoint cut`outcome' in e(b)."
                exit 198
            }
        }
        if `outcome' > 1 {
            local cl = `outcome' - 1
            local klo = `cutcol`cl''
            if `klo' == 0 {
                display as error "xtmfbowenfx: could not locate cutpoint cut`cl' in e(b)."
                exit 198
            }
        }
    }
    matrix __xmf_par = (`famcode', 0, `ttype', `unc', `ta', `tb', `tsig', `inflfn', `khi', `klo', `Fc', `strmode', `hold', `q', `Mc1', `Mc2', `Mc3', `lfon', `lm1', `lm2', `lm3', `nq', `delta', `scl')

    local mvars ""
    forvalues j = 1/`q' {
        local s = `j' + 1
        local mvars "`mvars' `var`s''"
    }
    mata: xmf_setup("`mfsub'", "`Fvar'", "`mvars'", "`xvars'", "`xcols'")

    *---------------------------------------------------------------
    * 5. Contrasts and moderator values
    *---------------------------------------------------------------
    * contrast lists: Fhi#/Flo# give the two levels of F contrast #;
    * Mhi<j>_#/Mlo<j>_# those of moderator j's contrast #
    local ncon1 1
    local Fhi1 "."
    local Flo1 "."
    if "`type1'"=="fac" {
        local ncon1 0
        if "`fcontrast'"=="pairwise" {
            local nl : word count `levs1'
            forvalues a = 1/`nl' {
                forvalues c = `=`a'+1'/`nl' {
                    local ++ncon1
                    local Fhi`ncon1' : word `c' of `levs1'
                    local Flo`ncon1' : word `a' of `levs1'
                }
            }
        }
        else {
            foreach lv of local levs1 {
                if "`lv'" != "`base1'" {
                    local ++ncon1
                    local Fhi`ncon1' "`lv'"
                    local Flo`ncon1' "`base1'"
                }
            }
        }
    }
    forvalues ic = 1/`ncon1' {
        if "`type1'"=="fac" {
            quietly _xmf_sl `Fvar' `Fhi`ic''
            local _fh "`r(s)'"
            quietly _xmf_sl `Fvar' `Flo`ic''
            local _fl "`r(s)'"
            local Flab`ic' "`Fvar': `_fh' vs `_fl'"
            * table version: no variable name when both levels carry value labels
            if "`_fh'"=="`Fhi`ic''" | "`_fl'"=="`Flo`ic''" local Flabt`ic' "`Flab`ic''"
            else local Flabt`ic' "`_fh' vs `_fl'"
        }
        else                local Flab`ic' "`Fvar' (derivative)"
        if "`type1'"!="fac" local Flabt`ic' "`Flab`ic''"
    }

    * grid multiples: -kmax ... 0 ... +kmax
    local mults "0"
    foreach k of local netsd {
        local mults "-`k' `mults' `k'"
    }
    * F values for netgrid (continuous F: mean + k SD; otherwise one column)
    local gridF "."
    local Fmean = .
    if "`type1'"=="cont" {
        quietly summarize `Fvar' if `esamp'
        local Fmean = r(mean)
        local Fsd   = r(sd)
        local gridF ""
        foreach k of local mults {
            local gv = string(`Fmean' + `k'*`Fsd', "%21.15g")
            local gridF "`gridF' `gv'"
        }
    }

    forvalues j = 1/`q' {
        local s = `j' + 1
        local ncM`j' 1
        local Mhi`j'_1 "."
        local Mlo`j'_1 "."
        local mvlist`j' ""
        local gridM`j' ""
        if "`type`s''"=="fac" {
            local ncM`j' 0
            if "`mcontrast'"=="pairwise" {
                local nl : word count `levs`s''
                forvalues a = 1/`nl' {
                    forvalues c = `=`a'+1'/`nl' {
                        local ++ncM`j'
                        local Mhi`j'_`ncM`j'' : word `c' of `levs`s''
                        local Mlo`j'_`ncM`j'' : word `a' of `levs`s''
                    }
                }
            }
            else {
                foreach lv of local levs`s' {
                    if "`lv'" != "`base`s''" {
                        local ++ncM`j'
                        local Mhi`j'_`ncM`j'' "`lv'"
                        local Mlo`j'_`ncM`j'' "`base`s''"
                    }
                }
            }
            local mvlist`j' "`levs`s''"
            local gridM`j' "`levs`s''"
        }
        else {
            if "`mvl`s''" != "" {
                local mvlist`j' "`mvl`s''"
            }
            else {
                quietly summarize `var`s'' if `esamp', detail
                foreach pp in 10 25 50 75 90 {
                    local pv = string(r(p`pp'), "%21.15g")
                    local mvlist`j' "`mvlist`j'' `pv'"
                }
            }
            quietly summarize `var`s'' if `esamp'
            local mmean = r(mean)
            local msd   = r(sd)
            local gMmean`j' = `mmean'
            local gMsd`j' = `msd'
            foreach k of local mults {
                local gv = string(`mmean' + `k'*`msd', "%21.15g")
                local gridM`j' "`gridM`j'' `gv'"
            }
        }
        local ncell`j' = `ncon1' * `ncM`j''
        forvalues im = 1/`ncM`j'' {
            if "`type`s''"=="fac" {
                quietly _xmf_sl `var`s'' `Mhi`j'_`im''
                local _mh "`r(s)'"
                quietly _xmf_sl `var`s'' `Mlo`j'_`im''
                local _ml "`r(s)'"
                local Mlab`j'_`im' "`var`s'': `_mh' vs `_ml'"
                if "`_mh'"=="`Mhi`j'_`im''" | "`_ml'"=="`Mlo`j'_`im''" local Mlabt`j'_`im' "`Mlab`j'_`im''"
                else local Mlabt`j'_`im' "`_mh' vs `_ml'"
            }
            else                  local Mlab`j'_`im' "`var`s'' (derivative)"
            if "`type`s''"!="fac" local Mlabt`j'_`im' "`Mlab`j'_`im''"
        }
        * is a raw-scale version of the interaction effects defined?
        local rawj`j' = (`lfon' | `lm`j'')
        * naming of generated variables / graphs
        local gsfx`j' = cond(`q'==1, "", "_m`j'")
        * graph names / saved graph files use the moderator's variable name (<= 16
        * characters, to respect Stata's 32-character graph-name limit); _m# if that
        * would duplicate an earlier moderator's name
        local gn`j' = cond(`q'==1, "", "_" + substr("`var`s''", 1, `gnlen'))
        forvalues kk = 1/`=`j'-1' {
            if "`gn`j''`gtagx'`ovsfx'" == "`gn`kk''" local gn`j' "_m`j'"
        }
        local gnb`j' "`gn`j''`gtagx'"
        local gfb`j' "`gnb`j''"
        if `sgtagdup' local gfb`j' "`gn`j''`ovtagx'"
        local gn`j' "`gnb`j''`ovsfx'"
        local gf`j' "`gfb`j''`ovsfx'"
        local pn`j' = substr("`var`s''", 1, 10)
        forvalues kk = 1/`=`j'-1' {
            if "`pn`j''" == "`pn`kk''" local pn`j' "m`j'"
        }
        * generate(): variables are stub_<moderator>_total ... ; the moderator part is cut
        * so the longest name (..._structural_raw_<ic>_<im>) stays within 32 characters
        local gvlim = 32 - length("`stub'") - 22
        local gv`j' = cond(`q'==1, "", cond(`gvlim' < 3, "_m`j'", "_" + substr("`var`s''", 1, `gvlim')))
        forvalues kk = 1/`=`j'-1' {
            if "`gv`j''" == "`gv`kk''" local gv`j' "_m`j'"
        }
        * returned scalars r(ape_total_<moderator>) etc.: moderator part up to 13 characters
        * (longest name ape_structural_raw_<moderator> = 32); no suffix with one moderator
        local rv`j' = cond(`q'==1, "", "_" + substr("`var`s''", 1, cond("`ovtouse'" != "", 9, 13)))
        forvalues kk = 1/`=`j'-1' {
            if "`rv`j''" == "`rv`kk''" local rv`j' "_m`j'"
        }
        * savedata(): mf_<effect>_<est|se|lb|ub>_<moderator>_<i>_<k>[_raw]; the moderator
        * part is cut so the longest name stays within 32 characters
        local nda = length("`ncon1'")
        local ndb = length("`ncM`j''")
        local svlim = 32 - 17 - (6 + `nda' + `ndb')
        local sv`j' = cond(`svlim' < 3, "m`j'", substr("`var`s''", 1, `svlim'))
        forvalues kk = 1/`=`j'-1' {
            if "`sv`j''" == "`sv`kk''" local sv`j' "m`j'"
        }
    }

    if "`stub'" != "" & `ovidx' <= 1 {
        forvalues j = 1/`q' {
            forvalues ic = 1/`ncon1' {
                forvalues im = 1/`ncM`j'' {
                    local sfx = cond(`ncell`j''==1, "", "_`ic'_`im'")
                    foreach nn in total structural secondary {
                        capture confirm variable `stub'`gv`j''_`nn'`sfx'
                        if _rc == 0 {
                            display as error "Variable `stub'`gv`j''_`nn'`sfx' already exists. Choose a different generate() stub."
                            exit 110
                        }
                        if `rawj`j'' {
                            capture confirm variable `stub'`gv`j''_`nn'_raw`sfx'
                            if _rc == 0 {
                                display as error "Variable `stub'`gv`j''_`nn'_raw`sfx' already exists. Choose a different generate() stub."
                                exit 110
                            }
                        }
                    }
                }
            }
        }
    }

    *---------------------------------------------------------------
    * 6. Header
    *---------------------------------------------------------------
    display as result _n "{hline 82}"
    display as result "xtmfbowenfx: `famlabel' -- F=`Fvar' (`type1'), N=`Nobs'"
    if "`ovtouse'" != "" display as result "                       within " `"`ovlabel'"'
    forvalues j = 1/`q' {
        local s = `j' + 1
        display as result "                       M`j'=`var`s'' (`type`s'')"
    }
    display as result "{hline 82}"
    if "`type1'"=="fac" & "`fcontrast'"=="pairwise" display as text "  F levels: `levs1'   (all pairwise contrasts, later level vs earlier)"
    else if "`type1'"=="fac" {
        quietly _xmf_levs `Fvar' `levs1'
        display as text "  F levels: `r(s)'   (base = `base1')"
    }
    else                display as text "  F continuous: marginal effect = dG/d`Fvar'"
    forvalues j = 1/`q' {
        local s = `j' + 1
        if "`type`s''"=="fac" & "`mcontrast'"=="pairwise" display as text "  `var`s'' levels: `levs`s''   (all pairwise contrasts, later level vs earlier)"
        else if "`type`s''"=="fac" {
            quietly _xmf_levs `var`s'' `levs`s''
            display as text "  `var`s'' levels: `r(s)'   (base = `base`s'')"
        }
        else {
            local mvshow ""
            foreach mm of local mvlist`j' {
                quietly _xmf_fmt `mm'
                local mvshow "`mvshow' `r(s)'"
            }
            display as text "  `var`s'' continuous: interaction = cross-derivative; ME tables at `var`s'' =`mvshow'"
        }
    }
    if `hold' == 2 {
        display as text "  atmeans: F (if continuous), the moderators and all controls are held at their sample means;"
        display as text "           each effect is evaluated once at that point (a factor at its sample share)."
    }
    else if `q' > 1 {
        display as text "  Each moderator is treated in turn; the other moderators " cond(`hold'==1, "and all controls are held at their sample means.", "stay at their observed values.")
    }
    else if `hold' == 1 display as text "  ctrlmeans: all controls are held at their sample means."
    if `q' > 1 {
        display as text "  Structural: " cond(`strmode'==1, "only the F#(own moderator) coefficient set to 0 (structural(own)).", "all F#M coefficients set to 0 (structural(all)).")
    }
    if `lfon' display as text " logf: F was entered as ln(F); marginal effects are per unit of the RAW F."
    forvalues j = 1/`q' {
        local s = `j' + 1
        if `lm`j'' display as text " logm: `var`s'' was entered as ln(); its values below are on the ln scale (raw value = exp)."
    }
    display as text "  Random effects integrated out (population-averaged G()); sigma_u, sigma_e, r, s held fixed in the delta method."
    if `nq' > 0 display as text "  `qpoints'-point Gauss-Hermite quadrature, sigma_u = " %7.4f `sigu'
    if inlist("`family'","ologit","oprobit") display as text " G() = Pr(`depvar' = category `outcome')"
    if "`family'"=="tobit" display as text " G() = " cond(`unc',"unconditional","conditional") " expectation of `depvar'"

    matrix __xmf_me  = J(1,11,.)
    matrix __xmf_int = J(1,10,.)
    matrix __xmf_intr = J(1,10,.)
    local nmerows 0
    local nint 0
    local nintr 0
    local avglab = cond(`hold'==2, "At sample means", "Average (observed M)")

    *---------------------------------------------------------------
    * 7. Marginal effects of F at each value of each moderator
    *    (value 0 = average over the observed moderator, or at means)
    *---------------------------------------------------------------
    forvalues j = 1/`q' {
      local s = `j' + 1
      local mj : word `j' of `mvars'
      forvalues ic = 1/`ncon1' {
        if "`type1'"=="fac" {
            local f1 "`Fhi`ic''"
            local f0 "`Flo`ic''"
        }
        else {
            local f1 "."
            local f0 "."
        }
        if "`nometable'" == "" {
            display as result _n "Marginal effect of F: `Flab`ic'' on `depvar'" cond(`q'>1, "  -- by `mj'", "") cond(`lfon', "  [per unit of raw F]", "")
            display as text _column(28) "Coef." _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
        }
        local ims 0
        local nt 0
        foreach mm in . `mvlist`j'' {
            quietly mata: xmf_run(1, `j', `f1', `f0', `mm', ., ., `lfon', "__xmf_out")
            quietly mata: xmf_gpush("me")
            if "`nometable'" == "" {
                display as text "{hline 22}{c +}{hline 59}"
                if `ims' == 0 {
                    if `q' == 1 | `hold' == 2 local mlbl20 = abbrev("`avglab'", 20)
                    else        local mlbl20 = abbrev("Average (obs. `mj')", 20)
                }
                else if "`type`s''"=="fac" {
                    quietly _xmf_lab `mj' `mm'
                    local mlbl20 = abbrev("`r(lab)'", 20)
                    if "`mm'" == "`base`s''" local mlbl20 = abbrev("`r(lab)'", 16) + " (b)"
                }
                else {
                    local mvx = cond(`lm`j'' & "`gscale'" == "raw", exp(`mm'), `mm')
                    quietly _xmf_fmt `mvx'
                    local mlbl20 = abbrev("`mj' = `r(s)'", 20)
                }
                display as text "`mlbl20'" _column(23) "{c |}"
                _xmf_block `zc'
            }
            forvalues t = 1/3 {
                local est = el(__xmf_out,`t',1)
                local se  = el(__xmf_out,`t',2)
                local z = .
                local p = .
                if `se' > 1e-12 {
                    local z = `est'/`se'
                    local p = 2*normal(-abs(`z'))
                }
                matrix __xmf_mrow = (`ic', `ims', `mm', `t', `est', `se', `z', `p', `est'-`zc'*`se', `est'+`zc'*`se', `j')
                local ++nmerows
                if `nmerows' == 1 matrix __xmf_me = __xmf_mrow
                else              matrix __xmf_me = (__xmf_me \ __xmf_mrow)
            }
            if `ims' > 0 {
                local ++nt
                local xg = cond("`type`s''"=="fac", `ims', `mm')
                matrix __xmf_trow = (`xg', ///
                    el(__xmf_out,1,1), el(__xmf_out,1,1)-`zc'*el(__xmf_out,1,2), el(__xmf_out,1,1)+`zc'*el(__xmf_out,1,2), ///
                    el(__xmf_out,2,1), el(__xmf_out,2,1)-`zc'*el(__xmf_out,2,2), el(__xmf_out,2,1)+`zc'*el(__xmf_out,2,2), ///
                    el(__xmf_out,3,1), el(__xmf_out,3,1)-`zc'*el(__xmf_out,3,2), el(__xmf_out,3,1)+`zc'*el(__xmf_out,3,2))
                if `nt' == 1 matrix __xmf_t`j'_`ic' = __xmf_trow
                else         matrix __xmf_t`j'_`ic' = (__xmf_t`j'_`ic' \ __xmf_trow)
            }
            local ++ims
        }
        if "`nometable'" == "" display as text "{hline 22}{c BT}{hline 59}"
      }
      if "`nometable'" == "" {
        if `strmode' == 1 & `q' > 1 display as text "Net = Full - Structural (F#`mj' coefficients set to 0; other moderators' interactions kept)."
        else display as text "Net = Full - Structural (all F#M coefficients set to 0)."
        if "`type`s''"=="fac" {
            display as text "Net is 0 at the base level of a factor moderator."
            display as text "(b) = base (reference) level."
        }
        if `lm`j'' display as text "`mj' is on the ln scale: Net is 0 at ln(`mj') = 0 (raw `mj' = 1)."
        if scalar(__mf_nostars) != 1 display as text "* p<0.05  ** p<0.01  *** p<0.001 (two-sided z test)."
      }
    }
    matrix colnames __xmf_me = fcontrast mvalno mvalue type est se z p lb ub moderator

    *---------------------------------------------------------------
    * 7b. netgrid: ME of F on a grid, F and the moderator FIXED at the
    *     grid values (rows: moderator, columns: F)
    *---------------------------------------------------------------
    local ngm 0
    local ngpush 0
    capture matrix drop __xmf_gcon
    local ngcon 0
    if `dogrid' {
      if "`gridcontrast'" != "" {
        forvalues j = 1/`q' {
            local nrr : word count `gridM`j''
            local ncc : word count `gridF'
            forvalues kc = 1/`ngc' {
                if `gcr1_`kc'' > `nrr' | `gcr2_`kc'' > `nrr' | `gcc1_`kc'' > `ncc' | `gcc2_`kc'' > `ncc' {
                    display as error "xtmfbowenfx: gridcontrast(): contrast `kc' lies outside the grid for moderator `j' (`nrr' rows, `ncc' columns)."
                    exit 198
                }
            }
        }
      }
      forvalues j = 1/`q' {
        local s = `j' + 1
        local mj : word `j' of `mvars'
        local nr : word count `gridM`j''
        local nc : word count `gridF'
        forvalues ic = 1/`ncon1' {
            if "`type1'"=="fac" {
                local f1 "`Fhi`ic''"
                local f0 "`Flo`ic''"
            }
            else {
                local f1 "."
                local f0 "."
            }
            foreach nn in me mese me0 me0se net netse {
                matrix __xmf_g`nn'_`j'_`ic' = J(`nr', `nc', .)
            }
            local gbase`j'_`ic' = `ngpush'
            local ir 0
            foreach mm of local gridM`j' {
                local ++ir
                local icl 0
                foreach ff of local gridF {
                    local ++icl
                    quietly mata: xmf_run(1, `j', `f1', `f0', `mm', ., `ff', `lfon', "__xmf_out")
                    matrix __xmf_gme_`j'_`ic'[`ir',`icl']    = el(__xmf_out,1,1)
                    matrix __xmf_gmese_`j'_`ic'[`ir',`icl']  = el(__xmf_out,1,2)
                    matrix __xmf_gme0_`j'_`ic'[`ir',`icl']   = el(__xmf_out,2,1)
                    matrix __xmf_gme0se_`j'_`ic'[`ir',`icl'] = el(__xmf_out,2,2)
                    matrix __xmf_gnet_`j'_`ic'[`ir',`icl']   = el(__xmf_out,3,1)
                    matrix __xmf_gnetse_`j'_`ic'[`ir',`icl'] = el(__xmf_out,3,2)
                    quietly mata: xmf_gpush("grid")
                    local ++ngpush
                }
            }
            local ++ngm
            if "`nometable'" == "" {
                display as result _n "Marginal effect grid: `Flab`ic'' on `depvar' -- rows `mj', columns `Fvar'" cond(`lfon', "  [per unit of raw F]", "")
                * what the grid values are: F and the moderator at mean + k*SD (k = the multiples below), or levels of a factor
                local gml ""
                foreach k of local mults {
                    local gml "`gml' `k'"
                }
                local gml = strtrim("`gml'")
                if "`type1'" == "cont" {
                    quietly _xmf_fmt `Fmean'
                    local gfm "`r(s)'"
                    quietly _xmf_fmt `Fsd'
                    display as text "  Columns: `Fvar' = mean + k*SD, k = `gml'  (mean `gfm', SD `r(s)')" cond(`lfon', "  [ln scale; raw F in the 'raw F' row]", "")
                }
                else display as text "  Columns: `Fvar' = the contrast of the title (one column per contrast of F)"
                if "`type`s''" == "fac" display as text "  Rows: `mj' = each level of the factor (levels `gridM`j'')"
                else {
                    quietly _xmf_fmt `gMmean`j''
                    local gmm "`r(s)'"
                    quietly _xmf_fmt `gMsd`j''
                    display as text "  Rows: `mj' = mean + k*SD, k = `gml'  (mean `gmm', SD `r(s)')" cond(`lm`j'', "  [ln scale; raw values in the labels]", "")
                }
                if `shfull' _xmf_gprint __xmf_gme_`j'_`ic'  __xmf_gmese_`j'_`ic'  "Full"                  "`mj'" "`type`s''" "`gridM`j''" "`gridF'" `lm`j'' `lfon'
                if `shstr'  _xmf_gprint __xmf_gme0_`j'_`ic' __xmf_gme0se_`j'_`ic' "Structural"            "`mj'" "`type`s''" "`gridM`j''" "`gridF'" `lm`j'' `lfon'
                if `shnet'  _xmf_gprint __xmf_gnet_`j'_`ic' __xmf_gnetse_`j'_`ic' "Net"  "`mj'" "`type`s''" "`gridM`j''" "`gridF'" `lm`j'' `lfon'
                if scalar(__mf_nostars) != 1 display as text "  * p<0.05  ** p<0.01  *** p<0.001 (two-sided z test)."
            }
            if "`gridcontrast'" != "" {
                local ncc : word count `gridF'
                forvalues kc = 1/`ngc' {
                    local gca`kc' = (`gcr1_`kc'' - 1)*`ncc' + `gcc1_`kc''
                    local gcb`kc' = (`gcr2_`kc'' - 1)*`ncc' + `gcc2_`kc''
                    forvalues w = 1/2 {
                        local gmv : word `gcr`w'_`kc'' of `gridM`j''
                        if "`type`s''" == "fac" {
                            quietly _xmf_lab `mj' `gmv'
                            local gl`w'_`kc' "`mj'=`r(lab)'"
                        }
                        else {
                            quietly _xmf_fmt `gmv'
                            local gl`w'_`kc' "`mj'=`r(s)'"
                            if `lm`j'' {
                                quietly _xmf_fmt `=exp(`gmv')'
                                local gl`w'_`kc' "`gl`w'_`kc'' (raw `r(s)')"
                            }
                        }
                        if "`gridF'" != "." {
                            local gfv : word `gcc`w'_`kc'' of `gridF'
                            quietly _xmf_fmt `gfv'
                            local gl`w'_`kc' "`gl`w'_`kc'', `Fvar'=`r(s)'"
                            if `lfon' {
                                quietly _xmf_fmt `=exp(`gfv')'
                                local gl`w'_`kc' "`gl`w'_`kc'' (raw `r(s)')"
                            }
                        }
                    }
                }
                display as text _n "{hline 22}{c TT}{hline 59}"
                display as text "Contrast of netgrid cells: first minus second" cond(`ncon1' > 1, "  (contrast of F `ic')", "")
                if `ngc' == 1 {
                    display as text "  first : `gl1_1'"
                    display as text "  second: `gl2_1'"
                }
                else {
                    forvalues kc = 1/`ngc' {
                        display as text "  `kc': `gl1_`kc''  minus  `gl2_`kc''"
                    }
                }
                display as text "{hline 22}{c TT}{hline 59}"
                display as text _column(28) "Diff." _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
                display as text "{hline 22}{c +}{hline 59}"
                forvalues kc = 1/`ngc' {
                    if `ngc' > 1 {
                        if `kc' > 1 display as text "{hline 22}{c +}{hline 59}"
                        display as text "Contrast `kc'" _column(23) "{c |}"
                    }
                    forvalues t = 1/3 {
                        local gmn = word("me me0 net", `t')
                        local gea = el(__xmf_g`gmn'_`j'_`ic',`gcr1_`kc'',`gcc1_`kc'')
                        local geb = el(__xmf_g`gmn'_`j'_`ic',`gcr2_`kc'',`gcc2_`kc'')
                        local gdd = `gea' - `geb'
                        local gra = 3*(`gbase`j'_`ic'' + `gca`kc'' - 1) + `t'
                        local grb = 3*(`gbase`j'_`ic'' + `gcb`kc'' - 1) + `t'
                        capture quietly mata: xmf_gdiff(`gra', `grb', "__xmf_gv")
                        local gsd = .
                        local gzd = .
                        local gpd = .
                        if _rc == 0 {
                            local gvv = el(__xmf_gv,1,1)
                            if `gvv' > 0 & `gvv' < . local gsd = sqrt(`gvv')
                        }
                        if `gsd' < . & `gsd' > 1e-12 {
                            local gzd = `gdd'/`gsd'
                            local gpd = 2*normal(-abs(`gzd'))
                        }
                        local glb = `gdd' - `zc'*`gsd'
                        local gub = `gdd' + `zc'*`gsd'
                        matrix __xmf_grw = (`j', `ic', `t', `gcr1_`kc'', `gcc1_`kc'', `gcr2_`kc'', `gcc2_`kc'', `gdd', `gsd', `gzd', `gpd', `glb', `gub', `kc')
                        local ++ngcon
                        if `ngcon' == 1 matrix __xmf_gcon = __xmf_grw
                        else             matrix __xmf_gcon = (__xmf_gcon \ __xmf_grw)
                        local gtl = cond(`t'==1, "  Full", cond(`t'==2, "  Structural", "  Net"))
                        local gshow = cond(`t'==1, `shfull', cond(`t'==2, `shstr', `shnet'))
                        if `gshow' _xmf_prow "`gtl'" `gdd' `gsd' `zc'
                    }
                }
                display as text "{hline 22}{c BT}{hline 59}"
                display as text "Difference = first cell minus second cell of each contrast; SE from the cells' covariance (delta method)."
            }
        }
      }
    }

    *---------------------------------------------------------------
    * 7c. predgraph: predicted outcome (sample average of G) at each value
    *     of F and each value of the moderator
    *---------------------------------------------------------------
    if `dopred' {
        local pc1 "21 96 130"
        local pc2 "237 125 49"
        local pc3 "112 173 71"
        local pc4 "165 165 165"
        local pc5 "255 192 0"
        local pc6 "91 155 213"
        local pFv ""
        if "`type1'"=="fac" {
            local pFv "`levs1'"
        }
        else if "`fvals'" != "" {
            local pFv "`fvals'"
        }
        else {
            quietly summarize `Fvar' if `esamp'
            local pmean = r(mean)
            local psd   = r(sd)
            foreach k in -1 0 1 {
                local gv = string(`pmean' + `k'*`psd', "%21.15g")
                local pFv "`pFv' `gv'"
            }
        }
        local nF : word count `pFv'
        local xlb ""
        local fpre = cond("`type1'"=="fac" | "`fvals'" != "", "", "`Fvar': ")
        local ii 0
        foreach fv of local pFv {
            local ++ii
            if "`type1'"=="fac" {
                quietly _xmf_sl `Fvar' `fv'
                local pFl`ii' "`r(g)'"
            }
            else {
                local fvs = cond(`lfon' & "`gscale'" == "raw", exp(`fv'), `fv')
                local fvs = strtrim(string(`fvs', "%9.2f"))
                if "`fvals'" != ""  local pFl`ii' "`Fvar'=`fvs'"
                else if `ii' == 1   local pFl`ii' "-1 SD (`fvs')"
                else if `ii' == 2   local pFl`ii' "mean (`fvs')"
                else                local pFl`ii' "+1 SD (`fvs')"
            }
            local xlb `"`xlb' `ii' "`pFl`ii''""'
        }
        forvalues j = 1/`q' {
            local s = `j' + 1
            local mj : word `j' of `mvars'
            local rawx = (`lm`j'' & "`gscale'" == "raw")
            local nM : word count `mvlist`j''
            local nrp = `nM' * `nF'
            local ngr ""
            foreach pqn of local pqlist {
            local pq = `pqn'
            local pqm = cond(`pq'==1, "pred", cond(`pq'==2, "predstruct", "prednet"))
            local pqg = cond(`pq'==1, "", cond(`pq'==2, "_struct", "_net"))
        local pqt "Total (Full) prediction of"
        local pqtl "total (full) prediction of"
        local pqh "Predicted"
        if `pq' == 2 {
            local pqt "Structural prediction of"
            local pqtl "structural prediction of"
            local pqh "Struct."
        }
        if `pq' == 3 {
            local pqt "Net prediction of"
            local pqtl "net prediction of"
            local pqh "Net"
        }
            matrix __xmf_pr = J(`nrp', 8, .)
            if "`nometable'" == "" {
                display as result _n "Sample average of `pqt' `depvar' by `Fvar' and `mj'"
                display as text _column(24) %9s "`pqh'" _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
            }
            local im 0
            foreach mm of local mvlist`j' {
                local ++im
                if "`type`s''"=="fac" {
                    quietly _xmf_sl `mj' `mm'
                    local mlab`im' "`r(g)'"
                }
                else {
                    local mv = cond(`rawx', exp(`mm'), `mm')
                    quietly _xmf_fmt `mv'
                    local mlab`im' "`mj' = `r(s)'"
                }
                if "`nometable'" == "" {
                    display as text "{hline 22}{c +}{hline 59}"
                    local ml20 = abbrev("`mlab`im''", 20)
                    if "`type`s''" == "fac" & "`mm'" == "`base`s''" local ml20 = abbrev("`mlab`im''", 16) + " (b)"
                    display as text "`ml20'" _column(23) "{c |}"
                }
                local ifx 0
                foreach fv of local pFv {
                    local ++ifx
                    quietly mata: xmf_run(3, `j', `fv', ., `mm', ., ., 0, "__xmf_out")
                    local est = el(__xmf_out,`pq',1)
                    local se  = el(__xmf_out,`pq',2)
                    local rr = (`im' - 1)*`nF' + `ifx'
                    matrix __xmf_pr[`rr',1] = (`im', `mm', `ifx', `fv', `est', `se', `est'-`zc'*`se', `est'+`zc'*`se')
                    if "`nometable'" == "" {
                        local fl20 = abbrev("  `fpre'`pFl`ifx''", 21)
                        if "`type1'" == "fac" & "`fv'" == "`base1'" local fl20 = abbrev("  `fpre'`pFl`ifx''", 17) + " (b)"
                        _xmf_prow "`fl20'" `est' `se' `zc'
                    }
                }
            }
            if "`nometable'" == "" {
                display as text "{hline 22}{c BT}{hline 59}"
                if "`type1'" == "fac" | "`type`s''" == "fac" display as text "(b) = base (reference) level of a factor."
            }
            matrix colnames __xmf_pr = mvalno mvalue fvalno fvalue est se lb ub
            * contrasts of predicted outcomes: F within each moderator value (type 1),
            * moderator within each F value (type 2); the same contrasts as the
            * marginal-effect and moderator contrast lists (continuous: last value vs first)
            local nFc = `ncon1'
            forvalues ic = 1/`nFc' {
                if "`type1'"=="fac" {
                    local pFh`ic' "`Fhi`ic''"
                    local pFo`ic' "`Flo`ic''"
                    quietly _xmf_sl `Fvar' `Fhi`ic''
                    local _fh "`r(s)'"
                    quietly _xmf_sl `Fvar' `Flo`ic''
                    local _fl "`r(s)'"
                    * variable name only when a level has no value label
                    if "`_fh'"=="`Fhi`ic''" | "`_fl'"=="`Flo`ic''" local pFcl`ic' "`Fvar' `_fh' vs `_fl'"
                    else local pFcl`ic' "`_fh' vs `_fl'"
                }
                else {
                    local pFh`ic' : word `nF' of `pFv'
                    local pFo`ic' : word 1 of `pFv'
                    if "`fvals'" == "" local pFcl`ic' "`Fvar': +1 SD vs -1 SD"
                    else {
                        local fhv = cond(`lfon' & "`gscale'" == "raw", exp(`pFh`ic''), `pFh`ic'')
                        local flv = cond(`lfon' & "`gscale'" == "raw", exp(`pFo`ic''), `pFo`ic'')
                        quietly _xmf_fmt `fhv'
                        local fhs "`r(s)'"
                        quietly _xmf_fmt `flv'
                        local pFcl`ic' "`Fvar': `fhs' vs `r(s)'"
                    }
                }
            }
            local nMc = `ncM`j''
            forvalues ic = 1/`nMc' {
                if "`type`s''"=="fac" {
                    local pMh`ic' "`Mhi`j'_`ic''"
                    local pMo`ic' "`Mlo`j'_`ic''"
                    quietly _xmf_sl `mj' `Mhi`j'_`ic''
                    local _mh "`r(s)'"
                    quietly _xmf_sl `mj' `Mlo`j'_`ic''
                    local _ml "`r(s)'"
                    if "`_mh'"=="`Mhi`j'_`ic''" | "`_ml'"=="`Mlo`j'_`ic''" local pMcl`ic' "`mj' `_mh' vs `_ml'"
                    else local pMcl`ic' "`_mh' vs `_ml'"
                }
                else {
                    local pMh`ic' : word `nM' of `mvlist`j''
                    local pMo`ic' : word 1 of `mvlist`j''
                    local mhv = real("`pMh`ic''")
                    local mlv = real("`pMo`ic''")
                    if `lm`j'' {
                        local mhv = exp(`mhv')
                        local mlv = exp(`mlv')
                    }
                    quietly _xmf_fmt `mhv'
                    local mhs "`r(s)'"
                    quietly _xmf_fmt `mlv'
                    local pMcl`ic' "`mj': `mhs' vs `r(s)'"
                }
            }
            local nrc = `nM'*`nFc' + `nF'*`nMc'
            matrix __xmf_prc = J(`nrc', 11, .)
            local rc 0
            if "`nometable'" == "" {
                display as result _n "Contrasts of the `pqtl' `depvar'" " (difference of two values; delta-method SE)"
                display as text _column(25) "Contrast" _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
            }
            * type 1: F within each moderator value
            local im 0
            foreach mm of local mvlist`j' {
                local ++im
                if "`nometable'" == "" {
                    display as text "{hline 22}{c +}{hline 59}"
                    local ml20 = abbrev("`mlab`im''", 20)
                    if "`type`s''" == "fac" & "`mm'" == "`base`s''" local ml20 = abbrev("`mlab`im''", 16) + " (b)"
                    display as text "`ml20'" _column(23) "{c |}"
                }
                forvalues ic = 1/`nFc' {
                    quietly mata: xmf_run(4, `j', `pFh`ic'', `pFo`ic'', `mm', `mm', ., 0, "__xmf_out")
                    local est = el(__xmf_out,`pq',1)
                    local se  = el(__xmf_out,`pq',2)
                    local z = .
                    local pp = .
                    if `se' > 1e-12 {
                        local z = `est'/`se'
                        local pp = 2*normal(-abs(`z'))
                    }
                    local ++rc
                    matrix __xmf_prc[`rc',1] = (1, `pFh`ic'', `pFo`ic'', `mm', `mm', `est', `se', `z', `pp', `est'-`zc'*`se', `est'+`zc'*`se')
                    if "`nometable'" == "" {
                        _xmf_wrow "  `pFcl`ic''" `est' `se' `zc'
                    }
                }
            }
            * type 2: moderator within each F value
            local ifx 0
            foreach fv of local pFv {
                local ++ifx
                if "`nometable'" == "" {
                    display as text "{hline 22}{c +}{hline 59}"
                    local fl20 = abbrev("`fpre'`pFl`ifx''", 20)
                    if "`type1'" == "fac" & "`fv'" == "`base1'" local fl20 = abbrev("`fpre'`pFl`ifx''", 16) + " (b)"
                    display as text "`fl20'" _column(23) "{c |}"
                }
                forvalues ic = 1/`nMc' {
                    quietly mata: xmf_run(4, `j', `fv', `fv', `pMh`ic'', `pMo`ic'', ., 0, "__xmf_out")
                    local est = el(__xmf_out,`pq',1)
                    local se  = el(__xmf_out,`pq',2)
                    local z = .
                    local pp = .
                    if `se' > 1e-12 {
                        local z = `est'/`se'
                        local pp = 2*normal(-abs(`z'))
                    }
                    local ++rc
                    matrix __xmf_prc[`rc',1] = (2, `fv', `fv', `pMh`ic'', `pMo`ic'', `est', `se', `z', `pp', `est'-`zc'*`se', `est'+`zc'*`se')
                    if "`nometable'" == "" {
                        _xmf_wrow "  `pMcl`ic''" `est' `se' `zc'
                    }
                }
            }
            if "`nometable'" == "" {
                display as text "{hline 22}{c BT}{hline 59}"
                display as text "Differences of two values: z tests the difference; overlap of CIs in graph is not a test."
                if "`type1'" == "fac" | "`type`s''" == "fac" display as text "(b) = base (reference) level of a factor."
                if `pq' == 3 display as text "Net prediction = Full - Structural: the part of the predicted value due to the F#M coefficients (0 when F or `mj' is at its base level)."
                if `pq' == 2 display as text "Structural = prediction with F#M coefficients set to 0 (other coefficients unchanged)."
            }
            matrix colnames __xmf_prc = ctype fhi flo mhi mlo est se z p lb ub
            matrix __xmf_`pqm'`j' = __xmf_pr
            matrix __xmf_`pqm'c`j' = __xmf_prc
            * nograph suppresses only the standard graphs; predgraph is an explicit request,
            * so its graphs are drawn whether or not nograph is given.
            if "`ppgonly'" == "" {
                local sgb `"`sgbase'"'
                local ytp "Predicted `depvar'"
                if inlist(`famcode', 1, 2, 3, 6, 7) local ytp "Predicted probability"
                if `pq' == 2 local ytp "Structural prediction"
                if `pq' == 3 local ytp "Net prediction"
                if `"`ytitle'"' != "" local ytp `"`ytitle'"'
                local plots ""
                local lgo ""
                local lgw 0
                forvalues k = 1/`nM' {
                    local cc "`pc`=mod(`k'-1,6)+1''"
                    local plots `"`plots' (rcap p7 p8 xg if p1==`k', lcolor("`cc'%50")) (connected p5 xg if p1==`k', lcolor("`cc'") mcolor("`cc'") msymbol(O) lwidth(medthick))"'
                    local lgo `"`lgo' `=2*`k'' "`mlab`k'' (`cilab'% CI)""'
                    * approximate legend width: label text plus about 8 characters for the key symbol and gap
                    local lgw = `lgw' + strlen(`"`mlab`k'' (`cilab'% CI)"') + 8
                }
                * wrap the legend onto 2-4 rows when the entries would not fit on one line
                * (about 65 characters per row keeps it readable in the combined figure too)
                local lgrows = max(1, min(4, `nM', ceil(`lgw'/65)))
                if `legrows' > 0 local lgrows = min(`legrows', `nM')
                preserve
                quietly clear
                quietly svmat double __xmf_pr, names(p)
                * horizontal spread of the moderator values around each F value: default 0.12/nF
                * (= 0.04 with three F values), so it shrinks as F gets more values; spread(#) overrides
                local sprstep = cond(`spread' > 0, `spread', 0.12/`nF')
                quietly generate double xg = p3 + (p1 - (`nM' + 1)/2)*`sprstep'
                local ovst ""
                if "`ovtouse'" != "" local ovst `"subtitle("`ovlabel'", size(small))"'
                capture noisily twoway `plots',                                        ///
                    legend(tstyle(smbody) size(vsmall) order(`lgo') rows(`lgrows') position(6) ///
                        title("`mj'", size(vsmall)))                                  ///
                    xlabel(`xlb', labsize(small) labcolor(black%60))                  ///
                    xscale(range(0.5 `=`nF'+0.5')) xtitle("")                        ///
                    ylabel(, labsize(small) labcolor(black%60))                       ///
                    ytitle("`ytp'", size(small))                                      ///
                    title("`pqt' `depvar' by `Fvar' and `mj'", size(medsmall)) `ovst'    ///
                    name(mfpred`pqg'`gn`j'', replace)
                local grc = _rc
                restore
                if `grc' == 0 {
                    local ngr "`ngr' mfpred`pqg'`gn`j''"
                    if `"`sgb'"' != "" _xmf_savegraph mfpred`pqg'`gn`j'' "`sgb'`gf`j''_pred`pqg'" "`sgext'" "`sgrep'"
                }
            }
            }
            if `: word count `pqlist'' > 1 & `: word count `ngr'' > 1 & "`ppgonly'" == "" {
                local cbopt "cols(2) iscale(.6) imargin(small) xcommon"
                if "`ycommon'" != "" local cbopt "`cbopt' ycommon"
                if "`colfirst'" != "" local cbopt "`cbopt' colfirst"
                capture noisily graph combine `ngr', `cbopt' name(mfpred_comb`gn`j'', replace)
                if _rc == 0 & `"`sgb'"' != "" _xmf_savegraph mfpred_comb`gn`j'' "`sgb'`gf`j''_predcomb" "`sgext'" "`sgrep'"
            }
        }
        capture matrix drop __xmf_pr
        capture matrix drop __xmf_prc
    }

    *---------------------------------------------------------------
    * 8. Interaction effects: Total / Structural / Secondary per cell
    *---------------------------------------------------------------
    display as result _n "{hline 82}"
    display as result "Interaction effects (" cond(`hold'==2, "evaluated at the sample means", "average over the estimation sample") ")"
    display as result "{hline 82}"
    display as text _column(28) "Coef." _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
    forvalues j = 1/`q' {
      local s = `j' + 1
      local mj : word `j' of `mvars'
      if `q' > 1 {
        display as text "{hline 22}{c +}{hline 59}"
        display as result "Moderator M`j' = `mj'" _column(23) as text "{c |}"
      }
      local icell 0
      local xlab`j' ""
      forvalues ic = 1/`ncon1' {
        if "`type1'"=="fac" {
            local f1 "`Fhi`ic''"
            local f0 "`Flo`ic''"
        }
        else {
            local f1 "."
            local f0 "."
        }
        forvalues im = 1/`ncM`j'' {
            if "`type`s''"=="fac" {
                local m1 "`Mhi`j'_`im''"
                local m0 "`Mlo`j'_`im''"
            }
            else {
                local m1 "."
                local m0 "."
            }
            local ++icell
            quietly mata: xmf_run(2, `j', `f1', `f0', `m1', `m0', ., 0, "__xmf_out")
            quietly mata: xmf_gpush("int")
            display as text "{hline 22}{c +}{hline 59}"
            local ft "`Flabt`ic''"
            local flab20 = abbrev("`ft'", 20)
            display as text "`flab20'" _column(23) "{c |}"
            local mt "`Mlabt`j'_`im''"
            local mt20 = abbrev("`mt'", 18)
            display as text "  x `mt20'" _column(23) "{c |}"
            local ie 0
            foreach eff in Total Structural Secondary {
                local ++ie
                local est = el(__xmf_out,`ie',1)
                local se  = el(__xmf_out,`ie',2)
                _xmf_prow "  `eff'" `est' `se' `zc'
                local zz = r(z)
                local pp = r(p)
                local ll = r(lb)
                local uu = r(ub)
                local e`ie'  = `est'
                local s`ie'  = `se'
                local l`ie'  = `ll'
                local u`ie'  = `uu'
                local z`ie'  = `zz'
                local p`ie'  = `pp'
                matrix __xmf_irow = (`ic', `im', `ie', `est', `se', `zz', `pp', `ll', `uu', `j')
                local ++nint
                if `nint' == 1 matrix __xmf_int = __xmf_irow
                else           matrix __xmf_int = (__xmf_int \ __xmf_irow)
            }
            matrix __xmf_igrow = (`icell', `e1', `l1', `u1', `e2', `l2', `u2', `e3', `l3', `u3')
            if `icell' == 1 matrix __xmf_ig`j' = __xmf_igrow
            else            matrix __xmf_ig`j' = (__xmf_ig`j' \ __xmf_igrow)
            local cl1 = cond("`type1'"=="fac", "`f1'v`f0'", "d")
            local cl2 = cond("`type`s''"=="fac", "`m1'v`m0'", "d")
            local xlab`j' `"`xlab`j'' `icell' `""`Flabt`ic''" "`Mlabt`j'_`im''""'"'

            if `icell' == 1 {
                local rs "`rv`j''"
                foreach eff in total structural secondary {
                    local ie = cond("`eff'"=="total",1,cond("`eff'"=="structural",2,3))
                    return scalar ape_`eff'`rs'    = `e`ie''
                    return scalar se_`eff'`rs'     = `s`ie''
                    return scalar z_`eff'`rs'      = `z`ie''
                    return scalar p_`eff'`rs'      = `p`ie''
                    return scalar ape_lb_`eff'`rs' = `l`ie''
                    return scalar ape_ub_`eff'`rs' = `u`ie''
                }
            }

            * raw-scale (chain rule) version of the interaction effects
            if `rawj`j'' {
                quietly mata: xmf_run(2, `j', `f1', `f0', `m1', `m0', ., 1, "__xmf_outr")
                quietly mata: xmf_gpush("intr")
                local ie 0
                foreach eff in Total Structural Secondary {
                    local ++ie
                    local est = el(__xmf_outr,`ie',1)
                    local se  = el(__xmf_outr,`ie',2)
                    _xmf_prow "  `eff' (raw)" `est' `se' `zc'
                    matrix __xmf_irow = (`ic', `im', `ie', `est', `se', r(z), r(p), r(lb), r(ub), `j')
                    local ++nintr
                    if `nintr' == 1 matrix __xmf_intr = __xmf_irow
                    else            matrix __xmf_intr = (__xmf_intr \ __xmf_irow)
                    if `icell' == 1 {
                        local rs "`rv`j''"
                        local en = lower("`eff'")
                        return scalar ape_`en'_raw`rs' = `est'
                        return scalar se_`en'_raw`rs'  = `se'
                    }
                }
            }

            if "`stub'" != "" {
                local sfx = cond(`ncell`j''==1, "", "_`ic'_`im'")
                local vn "`stub'`gv`j''"
                if `ovidx' <= 1 quietly generate double `vn'_total`sfx'      = .
                if `ovidx' <= 1 quietly generate double `vn'_structural`sfx' = .
                if `ovidx' <= 1 quietly generate double `vn'_secondary`sfx'  = .
                quietly mata: xmf_gen(2, `j', `f1', `f0', `m1', `m0', ., 0, "`vn'_total`sfx'", "`vn'_structural`sfx'", "`vn'_secondary`sfx'")
                display as text "  (generate: `vn'_total`sfx' etc. = observation-level effects, estimates only)"
                if `rawj`j'' {
                    if `ovidx' <= 1 quietly generate double `vn'_total_raw`sfx'      = .
                    if `ovidx' <= 1 quietly generate double `vn'_structural_raw`sfx' = .
                    if `ovidx' <= 1 quietly generate double `vn'_secondary_raw`sfx'  = .
                    quietly mata: xmf_gen(2, `j', `f1', `f0', `m1', `m0', ., 1, "`vn'_total_raw`sfx'", "`vn'_structural_raw`sfx'", "`vn'_secondary_raw`sfx'")
                }
            }
        }
      }
    }
    display as text "{hline 22}{c BT}{hline 59}"
    display as text "Total: cross difference/derivative of G in (F,M) from the full model.  Structural: the same with"
    if `strmode' == 1 & `q' > 1 display as text " only F#(own moderator) coefficient set to 0 (structural(own)). Secondary = Total - Structural."
    else if `q' > 1 display as text " all F#M coefficients set to 0 (structural(all)). Secondary = Total - Structural."
    else display as text " the F#M coefficient set to 0.  Secondary = Total - Structural."
    if scalar(__mf_nostars) != 1 display as text "* p<0.05  ** p<0.01  *** p<0.001 (two-sided z test)."
    if `anylog' display as text "(raw) rows: effects for the raw variable(s) -- divided observation by observation by F and/or M (= exp of the logged variable)."
    matrix colnames __xmf_int = fcontrast mcontrast type est se z p lb ub moderator
    matrix colnames __xmf_intr = fcontrast mcontrast type est se z p lb ub moderator

    *---------------------------------------------------------------
    * 8b. savedata(): observation-level effects with SEs
    *---------------------------------------------------------------
    if `"`sdfile'"' != "" {
        preserve
        quietly generate double xmf_yhat = .
        quietly mata: xmf_yhat("xmf_yhat")
        local keeplist "`idvar' `Fvar' `mvars' `depvar' xmf_yhat"
        forvalues j = 1/`q' {
            local s = `j' + 1
            forvalues ic = 1/`ncon1' {
                if "`type1'"=="fac" {
                    local f1 "`Fhi`ic''"
                    local f0 "`Flo`ic''"
                }
                else {
                    local f1 "."
                    local f0 "."
                }
                * marginal effect of F (at the observed / mean moderator values)
                local tag "`sv`j''_c`ic'"
                local vl ""
                foreach nn in mefull mestruct menet {
                    foreach st in est se lb ub {
                        quietly generate double mf_`nn'_`st'_`tag' = .
                        local vl "`vl' mf_`nn'_`st'_`tag'"
                    }
                }
                quietly mata: xmf_save(1, `j', `f1', `f0', ., ., ., `lfon', `zc', "`vl'")
                local keeplist "`keeplist' mf_mefull_est_`tag' mf_mefull_se_`tag' mf_mefull_lb_`tag' mf_mefull_ub_`tag' mf_mestruct_est_`tag' mf_mestruct_se_`tag' mf_mestruct_lb_`tag' mf_mestruct_ub_`tag' mf_menet_est_`tag' mf_menet_se_`tag' mf_menet_lb_`tag' mf_menet_ub_`tag'"
                forvalues im = 1/`ncM`j'' {
                    if "`type`s''"=="fac" {
                        local m1 "`Mhi`j'_`im''"
                        local m0 "`Mlo`j'_`im''"
                    }
                    else {
                        local m1 "."
                        local m0 "."
                    }
                    foreach rw in 0 1 {
                        if `rw' == 1 & !`rawj`j'' continue
                        local sfx = cond(`rw'==1, "_raw", "")
                        local tag "`sv`j''_`ic'_`im'`sfx'"
                        local vl ""
                        foreach nn in total structural secondary {
                            foreach st in est se lb ub {
                                quietly generate double mf_`nn'_`st'_`tag' = .
                                local vl "`vl' mf_`nn'_`st'_`tag'"
                                local keeplist "`keeplist' mf_`nn'_`st'_`tag'"
                            }
                        }
                        quietly mata: xmf_save(2, `j', `f1', `f0', `m1', `m0', ., `rw', `zc', "`vl'")
                    }
                }
            }
        }
        quietly keep if `mfsub'
        keep `keeplist'
        if "`sdreplace'" != "" quietly save `"`sdfile'"', replace
        else                   quietly save `"`sdfile'"'
        restore
        local sdshow `"`sdfile'"'
        if !regexm(`"`sdshow'"', "[/\\:]") local sdshow `"`c(pwd)'/`sdfile'"'
        if "`ovtouse'" == "" {
            display as text `"Saved effects dataset: `sdshow'"'
        }
    }

    *---------------------------------------------------------------
    * 9. Graphs
    *---------------------------------------------------------------
    if "`nograph'" == "" {
      forvalues j = 1/`q' {
        local s = `j' + 1
        local mj : word `j' of `mvars'
        local gnm "`gn`j''"
        local gfm "`gf`j''"
        local rawx = (`lm`j'' & "`gscale'" == "raw")
        forvalues ic = 1/`ncon1' {
            if "`type1'"=="fac" {
                local f1 "`Fhi`ic''"
                local f0 "`Flo`ic''"
            }
            else {
                local f1 "."
                local f0 "."
            }
            * continuous moderator: smooth 21-point grid; factor: the level rows
            if "`type`s''"=="cont" {
                if "`mvl`s''" == "" {
                    quietly summarize `mj' if `esamp', detail
                    local g5  = r(p5)
                    local g95 = r(p95)
                }
                else {
                    local g5  : word 1 of `mvl`s''
                    local g95 : word `: word count `mvl`s''' of `mvl`s''
                }
                if `g95' > `g5' {
                    matrix __xmf_gr = J(1,10,.)
                    forvalues ii = 0/20 {
                        local gv = string(`g5' + `ii'*(`g95'-`g5')/20, "%21.15g")
                        quietly mata: xmf_run(1, `j', `f1', `f0', `gv', ., ., `lfon', "__xmf_out")
                        local xv = cond(`rawx', exp(`gv'), `gv')
                        matrix __xmf_trow = (`xv', ///
                            el(__xmf_out,1,1), el(__xmf_out,1,1)-`zc'*el(__xmf_out,1,2), el(__xmf_out,1,1)+`zc'*el(__xmf_out,1,2), ///
                            el(__xmf_out,2,1), el(__xmf_out,2,1)-`zc'*el(__xmf_out,2,2), el(__xmf_out,2,1)+`zc'*el(__xmf_out,2,2), ///
                            el(__xmf_out,3,1), el(__xmf_out,3,1)-`zc'*el(__xmf_out,3,2), el(__xmf_out,3,1)+`zc'*el(__xmf_out,3,2))
                        if `ii' == 0 matrix __xmf_gr = __xmf_trow
                        else         matrix __xmf_gr = (__xmf_gr \ __xmf_trow)
                    }
                    local gt "Marginal effect of `Flabt`ic'' on `depvar', by `mj'"
                    local xt "`mj'"
                    if `rawx' local xt "`mj' (raw = exp)"
                    local yt "Marginal effect"
                    if `lfon' local yt "Marginal effect (per unit of raw F)"
                    if "`ovtouse'" != "" {
                        matrix __ovg_me`j'_`ic'_`ovidx' = __xmf_gr
                        if `ovidx' == `ovn' {
                            local sgopt ""
                            if `"`sgbase'"' != "" local sgo2 `"`sgbase'`gfb`j''_me`ic'_over"'
                            if `"`sgo2'"' != "" local sgopt `"sgstem(`sgo2') sgext(`sgext') `=cond("`sgrep'"=="","","sgrep(`sgrep')")'"'
                            _xmf_ovdraw, stem(__ovg_me`j'_`ic') n(`ovn') labs(`"`ovlabs'"') kind(cont) gt(`"`gt'"') xt(`"`xt'"') yt(`"`yt'"') ///
                                ttl("Total (Full) ME|Structural ME|Net ME") name(mfmeov`ic'`gnb`j'') cilab(`cilab') ltitle(`"`ovv'"') `ovcio' `sgopt'
                        }
                    }
                    else {
                    preserve
                    quietly clear
                    quietly svmat double __xmf_gr, names(g)
                    local gt "Marginal effect of `Flabt`ic'' on `depvar', by `mj'"
                    local xt "`mj'"
                    if `rawx' local xt "`mj' (raw = exp)"
                    local yt "Marginal effect"
                    if `lfon' local yt "Marginal effect (per unit of raw F)"
                    capture noisily twoway                                              ///
                        (rarea g3 g4 g1, color(blue%15) lwidth(none))                   ///
                        (rarea g9 g10 g1, color(green%15) lwidth(none))                 ///
                        (line g2 g1, lcolor(blue))                                      ///
                        (line g5 g1, lcolor(red) lpattern(dash))                        ///
                        (line g8 g1, lcolor(green)),                                    ///
                        legend(tstyle(smbody) size(vsmall) order(3 "Total (Full) ME (`cilab'% CI)" 4 "Structural ME" 5 "Net ME (`cilab'% CI)") rows(1) position(6)) ///
                        yline(0, lpattern(dash) lcolor(gs12))                           ///
                        xtitle("`xt'", size(small)) ytitle("`yt'", size(small))         ///
                        xlabel(, labsize(small) labcolor(black%60))                     ///
                        ylabel(, labsize(small) labcolor(black%60))                     ///
                        title("`gt'", size(medsmall)) name(mfme`ic'`gnm', replace)
                    local grc = _rc
                    restore
                    if `grc' == 0 & `"`sgbase'"' != "" _xmf_savegraph mfme`ic'`gnm' "`sgbase'`gfm'_me`ic'" "`sgext'" "`sgrep'"
                    }
                }
            }
            else {
                matrix __xmf_gr = __xmf_t`j'_`ic'
                * level labels must be read BEFORE the dataset is cleared
                local xl ""
                local ii 0
                foreach mm of local mvlist`j' {
                    local ++ii
                    quietly _xmf_sl `mj' `mm'
                    local xl `"`xl' `ii' "`r(g)'""'
                }
                local gt "Marginal effect of `Flabt`ic'' on `depvar', by `mj'"
                local yt "Marginal effect"
                if `lfon' local yt "Marginal effect (per unit of raw F)"
                if "`ovtouse'" != "" {
                    matrix __ovg_me`j'_`ic'_`ovidx' = __xmf_gr
                    if `ovidx' == `ovn' {
                        local sgopt ""
                        if `"`sgbase'"' != "" local sgo2 `"`sgbase'`gfb`j''_me`ic'_over"'
                        if `"`sgo2'"' != "" local sgopt `"sgstem(`sgo2') sgext(`sgext') `=cond("`sgrep'"=="","","sgrep(`sgrep')")'"'
                        _xmf_ovdraw, stem(__ovg_me`j'_`ic') n(`ovn') labs(`"`ovlabs'"') kind(fac) gt(`"`gt'"') xt(`"`mj'"') yt(`"`yt'"') xlab(`xl') xang(30) ///
                            ttl("Total (Full) ME|Structural ME|Net ME") name(mfmeov`ic'`gnb`j'') cilab(`cilab') ltitle(`"`ovv'"') `ovcio' `sgopt'
                    }
                }
                else {
                preserve
                quietly clear
                quietly svmat double __xmf_gr, names(g)
                quietly generate double xa = g1 - 0.15
                quietly generate double xb = g1
                quietly generate double xc = g1 + 0.15
                local gt "Marginal effect of `Flabt`ic'' on `depvar', by `mj'"
                local yt "Marginal effect"
                if `lfon' local yt "Marginal effect (per unit of raw F)"
                capture noisily twoway                                                  ///
                    (rcap g3 g4 xa, lcolor(blue%50)) (scatter g2 xa, mcolor(blue))     ///
                    (rcap g6 g7 xb, lcolor(red%50)) (scatter g5 xb, mcolor(red) msymbol(Dh)) ///
                    (rcap g9 g10 xc, lcolor(green%50)) (scatter g8 xc, mcolor(green) msymbol(T)), ///
                    legend(tstyle(smbody) size(vsmall) order(2 "Total (Full) ME (`cilab'% CI)" 4 "Structural ME" 6 "Net ME (`cilab'% CI)") rows(1) position(6)) ///
                    xlabel(`xl', angle(30) labsize(small) labcolor(black%60))            ///
                    ylabel(, labsize(small) labcolor(black%60))                          ///
                    yline(0, lpattern(dash) lcolor(gs12))                                ///
                    title("`gt'", size(medsmall)) xtitle("`mj'", size(small)) ytitle("`yt'", size(small)) ///
                    name(mfme`ic'`gnm', replace)
                local grc = _rc
                restore
                if `grc' == 0 & `"`sgbase'"' != "" _xmf_savegraph mfme`ic'`gnm' "`sgbase'`gfm'_me`ic'" "`sgext'" "`sgrep'"
                }
            }
        }
        * netgrid graph: moderator values on x. Continuous F: one line per F
        * grid value (Net ME by default). Factor F: Total / Structural / Net.
        if `dogrid' {
          forvalues ic = 1/`ncon1' {
            local ncg : word count `gridF'
            local nrg : word count `gridM`j''
            local qk "net"
            local qt "Net ME"
            if !`shnet' & `shfull' {
                local qk "me"
                local qt "Total (Full) ME"
            }
            else if !`shnet' & !`shfull' {
                local qk "me0"
                local qt "Structural ME"
            }
            local gyt "Marginal effect"
            if `lfon' local gyt "Marginal effect (per unit of raw F)"
            local gxt "`mj'"
            if `rawx' local gxt "`mj' (raw = exp)"
            local gxl ""
            if "`type`s''"=="fac" {
                local ii 0
                foreach mm of local gridM`j' {
                    local ++ii
                    quietly _xmf_sl `mj' `mm'
                    local gxl `"`gxl' `ii' "`r(g)'""'
                }
                local xlopt `"xlabel(`gxl', angle(30) labsize(small) labcolor(black%60))"'
            }
            else local xlopt "xlabel(, labsize(small) labcolor(black%60))"
            if `ncg' > 1 {
                local lgo ""
                local plots ""
                local mid = (`ncg' + 1) / 2
                forvalues c = 1/`ncg' {
                    local t = (`c' - 1) / (`ncg' - 1)
                    if `t' <= 0.5 {
                        local u = `t' / 0.5
                        local rr = round(31 + (190-31)*`u')
                        local gg = round(78 + (190-78)*`u')
                        local bb = round(163 + (190-163)*`u')
                    }
                    else {
                        local u = (`t' - 0.5) / 0.5
                        local rr = round(190 + (200-190)*`u')
                        local gg = round(190 + (40-190)*`u')
                        local bb = round(190 + (40-190)*`u')
                    }
                    local mk : word `c' of `mults'
                    if `mk' == 0 local lb "mean"
                    else if `mk' > 0 local lb "+`mk' SD"
                    else local lb "`mk' SD"
                    local lw = cond(`c' == `mid', "medthick", "medium")
                    local plots `"`plots' (connected ge`c' xg, lcolor("`rr' `gg' `bb'") mcolor("`rr' `gg' `bb'") msymbol(O) msize(small) lwidth(`lw'))"'
                    local lgo `"`lgo' `=`c'+1' "`lb'""'
                }
                matrix __xmf_ge = __xmf_g`qk'_`j'_`ic'
                matrix __xmf_gs = __xmf_g`qk'se_`j'_`ic'
                preserve
                quietly clear
                quietly svmat double __xmf_ge, names(ge)
                quietly svmat double __xmf_gs, names(gs)
                quietly generate double xg = .
                local ii 0
                foreach mm of local gridM`j' {
                    local ++ii
                    if "`type`s''"=="fac" quietly replace xg = `ii' in `ii'
                    else quietly replace xg = cond(`rawx', exp(`mm'), `mm') in `ii'
                }
                quietly generate double cilo = ge`mid' - `zc'*gs`mid'
                quietly generate double cihi = ge`mid' + `zc'*gs`mid'
                capture noisily twoway (rcap cilo cihi xg, lcolor(gs8%50)) `plots',   ///
                    legend(tstyle(smbody) size(vsmall) order(`lgo') rows(1) position(6) ///
                        title("`Fvar' (SD from its mean)", size(vsmall)))             ///
                    yline(0, lpattern(dash) lcolor(gs12))                             ///
                    xtitle("`gxt'", size(small)) ytitle("`gyt'", size(small))         ///
                    `xlopt' ylabel(, labsize(small) labcolor(black%60))               ///
                    title("`qt' of `Fvar' on `depvar'", size(medsmall))               ///
                    subtitle("by `mj', `Fvar' fixed at its mean +/- k SD; `cilab'% CI shown for the mean", size(medsmall)) ///
                    name(mfgrid`ic'`gnm', replace)
                local grc = _rc
                restore
            }
            else {
                matrix __xmf_ge  = __xmf_gme_`j'_`ic'
                matrix __xmf_gs  = __xmf_gmese_`j'_`ic'
                matrix __xmf_ge0 = __xmf_gme0_`j'_`ic'
                matrix __xmf_gn  = __xmf_gnet_`j'_`ic'
                matrix __xmf_gns = __xmf_gnetse_`j'_`ic'
                preserve
                quietly clear
                quietly svmat double __xmf_ge,  names(ef)
                quietly svmat double __xmf_gs,  names(sf)
                quietly svmat double __xmf_ge0, names(es)
                quietly svmat double __xmf_gn,  names(en)
                quietly svmat double __xmf_gns, names(sn)
                quietly generate double xg = .
                local ii 0
                foreach mm of local gridM`j' {
                    local ++ii
                    if "`type`s''"=="fac" quietly replace xg = `ii' in `ii'
                    else quietly replace xg = cond(`rawx', exp(`mm'), `mm') in `ii'
                }
                quietly generate double lbf = ef1 - `zc'*sf1
                quietly generate double ubf = ef1 + `zc'*sf1
                quietly generate double lbn = en1 - `zc'*sn1
                quietly generate double ubn = en1 + `zc'*sn1
                capture noisily twoway (rcap lbf ubf xg, lcolor(blue%50)) (rcap lbn ubn xg, lcolor(green%50)) ///
                    (connected ef1 xg, mcolor(blue) lcolor(blue))                    ///
                    (connected es1 xg, mcolor(red) lcolor(red) lpattern(dash))       ///
                    (connected en1 xg, mcolor(green) lcolor(green)),                 ///
                    legend(tstyle(smbody) size(vsmall) order(3 "Total (Full) ME (`cilab'% CI)" 4 "Structural ME" 5 "Net ME (`cilab'% CI)") rows(1) position(6)) ///
                    yline(0, lpattern(dash) lcolor(gs12))                            ///
                    xtitle("`gxt'", size(small)) ytitle("`gyt'", size(small))        ///
                    `xlopt' ylabel(, labsize(small) labcolor(black%60))              ///
                    title("Marginal effect of `Flabt`ic'' on `depvar', by `mj'", size(medsmall)) ///
                    subtitle("`mj' fixed at the grid values", size(medsmall))        ///
                    name(mfgrid`ic'`gnm', replace)
                local grc = _rc
                restore
            }
            foreach nn in ge gs ge0 gn gns {
                capture matrix drop __xmf_`nn'
            }
            if `grc' == 0 & `"`sgbase'"' != "" _xmf_savegraph mfgrid`ic'`gnm' "`sgbase'`gfm'_grid`ic'" "`sgext'" "`sgrep'"
          }
        }
        if `ncell`j'' > 1 {
            matrix __xmf_gr = __xmf_ig`j'
            local xang = cond(`ncell`j'' <= 4, 0, 30)
            if "`ovtouse'" != "" {
                matrix __ovg_in`j'_`ovidx' = __xmf_gr
                if `ovidx' == `ovn' {
                    local sgopt ""
                    if `"`sgbase'"' != "" local sgo2 `"`sgbase'`gfb`j''_int_over"'
                    if `"`sgo2'"' != "" local sgopt `"sgstem(`sgo2') sgext(`sgext') `=cond("`sgrep'"=="","","sgrep(`sgrep')")'"'
                    _xmf_ovdraw, stem(__ovg_in`j') n(`ovn') labs(`"`ovlabs'"') kind(fac) gt(`"Interaction effects of `Fvar' and `mj' on `depvar'"') xt("") yt("Interaction effect") xlab(`xlab`j'') xang(`xang') ///
                        ttl("Total|Structural|Secondary") name(mfintov`gnb`j'') cilab(`cilab') ltitle(`"`ovv'"') `ovcio' `sgopt'
                }
            }
            else {
            preserve
            quietly clear
            quietly svmat double __xmf_gr, names(g)
            quietly generate double xa = g1 - 0.2
            quietly generate double xb = g1
            quietly generate double xc = g1 + 0.2
            capture noisily twoway                                                      ///
                (rcap g3 g4 xa, lcolor(blue%50)) (scatter g2 xa, mcolor(blue))         ///
                (rcap g6 g7 xb, lcolor(red%50)) (scatter g5 xb, mcolor(red) msymbol(Dh)) ///
                (rcap g9 g10 xc, lcolor(green%50)) (scatter g8 xc, mcolor(green) msymbol(T)), ///
                legend(tstyle(smbody) size(vsmall) order(2 "Total (`cilab'% CI)" 4 "Structural" 6 "Secondary (`cilab'% CI)") rows(1) position(6)) ///
                xlabel(`xlab`j'', angle(`xang') labsize(small) labcolor(black%60))             ///
                ylabel(, labsize(small) labcolor(black%60))                                ///
                yline(0, lpattern(dash) lcolor(gs12))                                      ///
                title("Interaction effects of `Fvar' and `mj' on `depvar'", size(medsmall)) ///
                xtitle("") ytitle("Interaction effect", size(small)) name(mfint`gnm', replace)
            local grc = _rc
            restore
            if `grc' == 0 & `"`sgbase'"' != "" _xmf_savegraph mfint`gnm' "`sgbase'`gfm'_int" "`sgext'" "`sgrep'"
            }
        }
      }
    }

    *---------------------------------------------------------------
    * 9a. covariance matrices of the effects: G*V*G' from the gradients that
    *     xmf_run() already computes for each reported effect (rows follow
    *     r(me), r(inter), r(inter_raw); "all" = r(me) rows then r(inter) rows).
    *     capture: if a matrix is larger than Stata's matsize it is skipped.
    *---------------------------------------------------------------
    local havecov 0
    capture matrix drop __xmf_Vme
    capture matrix drop __xmf_Vint
    capture matrix drop __xmf_Vall
    capture matrix drop __xmf_Vintr
    capture mata: (void) xmf_gcov("me", "__xmf_Vme")
    capture mata: (void) xmf_gcov("int", "__xmf_Vint")
    capture mata: (void) xmf_gcov("me int", "__xmf_Vall")
    if `nintr' > 0 capture mata: (void) xmf_gcov("intr", "__xmf_Vintr")
    capture confirm matrix __xmf_Vall
    if _rc == 0 local havecov 1
    else display as text "(covariance matrices of the effects not stored: matrix too large for Stata's matsize)"

    *---------------------------------------------------------------
    * 9a2. mecontrast(s1 s2): difference between the marginal effects at two values of
    *      each moderator, with SE from the covariance matrix (var = Va + Vb - 2 Cab)
    *---------------------------------------------------------------
    if "`mecontrast'" != "" {
        local mc1 : word 1 of `mecontrast'
        local mc2 : word 2 of `mecontrast'
        capture confirm matrix __xmf_Vme
        if _rc {
            display as error "mecontrast(): the covariance matrix of the marginal effects is not available (matsize too small); no contrast computed."
        }
        else {
            capture matrix drop __xmf_mec
            local nmec 0
            local nrme = rowsof(__xmf_me)
            forvalues ra = 1/`nrme' {
                if el(__xmf_me,`ra',2) == `mc1' {
                    forvalues rb = 1/`nrme' {
                        if el(__xmf_me,`rb',2) == `mc2' & el(__xmf_me,`rb',1) == el(__xmf_me,`ra',1) & el(__xmf_me,`rb',4) == el(__xmf_me,`ra',4) & el(__xmf_me,`rb',11) == el(__xmf_me,`ra',11) {
                            local dd = el(__xmf_me,`rb',5) - el(__xmf_me,`ra',5)
                            local vv = el(__xmf_Vme,`ra',`ra') + el(__xmf_Vme,`rb',`rb') - 2*el(__xmf_Vme,`ra',`rb')
                            local sd = .
                            local zd = .
                            local pd = .
                            if `vv' > 0 local sd = sqrt(`vv')
                            if `sd' < . & `sd' > 1e-12 {
                                local zd = `dd'/`sd'
                                local pd = 2*normal(-abs(`zd'))
                            }
                            local lbd = `dd' - `zc'*`sd'
                            local ubd = `dd' + `zc'*`sd'
                            matrix __xmf_mrw = (el(__xmf_me,`ra',11), el(__xmf_me,`ra',1), el(__xmf_me,`ra',4), `mc1', `mc2', `dd', `sd', `zd', `pd', `lbd', `ubd')
                            local ++nmec
                            local mcpos 0
                            foreach rr in `ra' `rb' {
                                local ++mcpos
                                local ims = el(__xmf_me,`rr',2)
                                local mmv = el(__xmf_me,`rr',3)
                                local jq  = el(__xmf_me,`rr',11)
                                local ssq = `jq' + 1
                                if `ims' == 0 local one "avg"
                                else if "`type`ssq''" == "fac" {
                                    local one : label (`var`ssq'') `mmv'
                                }
                                else {
                                    local mvx = cond(`lm`jq'' & "`gscale'" == "raw", exp(`mmv'), `mmv')
                                    quietly _xmf_fmt `mvx'
                                    local one "`r(s)'"
                                }
                                local mcl`nmec'_`mcpos' "`one'"
                            }
                            if `nmec' == 1 matrix __xmf_mec = __xmf_mrw
                            else           matrix __xmf_mec = (__xmf_mec \ __xmf_mrw)
                        }
                    }
                }
            }
            if `nmec' == 0 {
                display as error "mecontrast(`mc1' `mc2'): no pair of value numbers found (value 0 = average over observed M; value numbers 1, 2, ... are the moderator values/levels in the order of the marginal-effect tables)."
            }
            else {
                matrix colnames __xmf_mec = moderator fcontrast type valno1 valno2 diff se z p lb ub
                display as text _n "{hline 22}{c TT}{hline 59}"
                display as text "Contrast of marginal effects of F: ME at the first value in each label minus ME at the second  (avg = average)"
                display as text "{hline 22}{c TT}{hline 59}"
                display as text _column(28) "Diff." _column(36) "Std. Err." _column(52) "z" _column(56) "P>|z|" _column(69) "[`cilab'% CI]"
                local lastj 0
                local lastc 0
                local mcmaxc 1
                forvalues r = 1/`nmec' {
                    if el(__xmf_mec,`r',2) > `mcmaxc' local mcmaxc = el(__xmf_mec,`r',2)
                }
                forvalues r = 1/`nmec' {
                    local jj = el(__xmf_mec,`r',1)
                    local cc = el(__xmf_mec,`r',2)
                    local tt = el(__xmf_mec,`r',3)
                    if `jj' != `lastj' | `cc' != `lastc' {
                        local mclab "`mcl`r'_2' vs `mcl`r'_1'"
                        local mjn : word `jj' of `mvars'
                        display as text "{hline 22}{c +}{hline 59}"
                        display as text abbrev("`mjn'" + cond(`mcmaxc' > 1, " F`cc'", "") + ": `mclab'", 21) _column(23) "{c |}"
                        local lastj `jj'
                        local lastc `cc'
                    }
                    local tl = cond(`tt'==1, "  Full", cond(`tt'==2, "  Structural", "  Net"))
                    local mshow = cond(`tt'==1, `shfull', cond(`tt'==2, `shstr', `shnet'))
                    if `mshow' _xmf_prow "`tl'" `=el(__xmf_mec,`r',6)' `=el(__xmf_mec,`r',7)' `zc'
                }
                display as text "{hline 22}{c BT}{hline 59}"
                display as text "Difference = ME at the first value in each label - ME at the second; SE from the covariance matrix of the effects (r(V_me)): var = Va + Vb - 2*Cab."
            }
        }
    }

    *---------------------------------------------------------------
    * 9b. post(): store the effects as estimation results (estimates store)
    *     for esttab / estout.  b = estimates, V = covariance matrix of the
    *     effects (diagonal of squared SEs only if it could not be computed).
    *---------------------------------------------------------------
    if "`pname'" != "" {
        local npost 0
        local pvlist ""
        capture matrix drop __xmf_pb
        capture matrix drop __xmf_pv
        local pcn ""
        local pce ""
        local pcl ""
        local pkeys ""
        if inlist("`pstore'", "me", "both") {
            forvalues r = 1/`=rowsof(__xmf_me)' {
                local ic  = el(__xmf_me, `r', 1)
                local ims = el(__xmf_me, `r', 2)
                local mmv = el(__xmf_me, `r', 3)
                local t   = el(__xmf_me, `r', 4)
                local est = el(__xmf_me, `r', 5)
                local se  = el(__xmf_me, `r', 6)
                local jj  = el(__xmf_me, `r', 11)
                local ss = `jj' + 1
                local en : word `t' of full struct net
                local en : word `t' of Full Struct Net
                if `ims' == 0 local stn "avg"
                else if "`type`ss''" == "fac" {
                    local stn : label (`var`ss'') `mmv'
                }
                else {
                    quietly _xmf_fmt `mmv'
                    local stn = subinstr(subinstr(subinstr("`r(s)'", "-", "n", .), ".", "p", .), "+", "", .)
                }
                quietly _xmf_nm, s(`"`stn'"')
                local stn "`r(nm)'"
                if `ims' > 0 & "`stn'" == "" local stn "`mmv'"
                local cn "`en'_`stn'"
                if `q' > 1 local cn "`en'_`pn`jj''_`stn'"
                quietly _xmf_nm, s(`"`Flabt`ic''"')
                local eqn = substr("ME_`r(nm)'", 1, 32)
                local cn = substr("`cn'", 1, 32)
                if strpos(" `pkeys' ", " `eqn':`cn' ") > 0 local cn = substr("`cn'", 1, 28) + "_`r'"
                local pkeys "`pkeys' `eqn':`cn'"
                if `ims' == 0 local sl "average"
                else if "`type`ss''" == "fac" {
                    quietly _xmf_lab `var`ss'' `mmv'
                    local sl "`r(lab)'"
                }
                else local sl "`var`ss'' = `mmv'"
                local ++npost
                if missing(`est') local est 0
                if missing(`se')  local se 0
                if `npost' == 1 matrix __xmf_pb = (`est')
                else            matrix __xmf_pb = (__xmf_pb, `est')
                local pvlist "`pvlist' `=`se'^2'"
                local pcn "`pcn' `cn'"
                local pce "`pce' `eqn'"
                local enp : word `t' of Full Structural Net
                local pdesc`npost' "`cn'  `enp' ME of F contrast `ic' at `sl'"
                local plab = subinstr(`"`enp' ME: `Flabt`ic'' @ `sl'"', `"""', "", .)
                local pcl `"`pcl' `eqn':`cn' "`plab'""'
            }
        }
        if inlist("`pstore'", "inter", "both") {
            forvalues r = 1/`=rowsof(__xmf_int)' {
                local ic  = el(__xmf_int, `r', 1)
                local im  = el(__xmf_int, `r', 2)
                local t   = el(__xmf_int, `r', 3)
                local est = el(__xmf_int, `r', 4)
                local se  = el(__xmf_int, `r', 5)
                local jj  = el(__xmf_int, `r', 10)
                local en : word `t' of tot str sec
                local enl : word `t' of Total Structural Secondary
                local enn : word `t' of Total Struct Secondary
                quietly _xmf_nm, s(`"`Mlabt`jj'_`im''"')
                local cn "`enn'_`r(nm)'"
                if `q' > 1 local cn "`enn'_`pn`jj''_`r(nm)'"
                quietly _xmf_nm, s(`"`Flabt`ic''"')
                local eqn = substr("Int_`r(nm)'", 1, 32)
                local cn = substr("`cn'", 1, 32)
                if strpos(" `pkeys' ", " `eqn':`cn' ") > 0 local cn = substr("`cn'", 1, 28) + "_`r'"
                local pkeys "`pkeys' `eqn':`cn'"
                local ++npost
                if missing(`est') local est 0
                if missing(`se')  local se 0
                if `npost' == 1 matrix __xmf_pb = (`est')
                else            matrix __xmf_pb = (__xmf_pb, `est')
                local pvlist "`pvlist' `=`se'^2'"
                local pcn "`pcn' `cn'"
                local pce "`pce' `eqn'"
                local pdesc`npost' "`cn'  `enl' interaction: `Flabt`ic'' x `Mlabt`jj'_`im''"
                local plab = subinstr(`"`enl' int: `Flabt`ic'' x `Mlabt`jj'_`im''"', `"""', "", .)
                local pcl `"`pcl' `eqn':`cn' "`plab'""'
            }
        }
        matrix colnames __xmf_pb = `pcn'
        matrix coleq __xmf_pb = `pce'
        matrix __xmf_pv = J(`npost', `npost', 0)
        forvalues k = 1/`npost' {
            local vk : word `k' of `pvlist'
            matrix __xmf_pv[`k', `k'] = `vk'
        }
        * replace the diagonal matrix by the full covariance matrix of the posted effects
        local pvfull 0
        if `havecov' {
            local vsel "__xmf_Vall"
            if "`pstore'" == "me"    local vsel "__xmf_Vme"
            if "`pstore'" == "inter" local vsel "__xmf_Vint"
            capture confirm matrix `vsel'
            if _rc == 0 {
                if rowsof(`vsel') == `npost' {
                    matrix __xmf_pv = `vsel'
                    local pvfull 1
                }
            }
        }
        matrix colnames __xmf_pv = `pcn'
        matrix coleq __xmf_pv = `pce'
        matrix rownames __xmf_pv = `pcn'
        matrix roweq __xmf_pv = `pce'
        if "`ovtouse'" != "" {
            matrix __xmf_pbx = __xmf_pb
            capture matrix drop __xmf_pb
            capture matrix drop __xmf_pv
        }
        else {
        capture estimates drop mforig_tmp
        quietly estimates store mforig_tmp
        _xmf_post, b(__xmf_pb) v(__xmf_pv) obs(`Nobs') depname(`depvar') origcmd(`cmd') kind(`pstore') level(`level')
        capture estimates drop `pname'
        quietly estimates store `pname'
        quietly estimates restore mforig_tmp
        quietly estimates drop mforig_tmp
        capture matrix drop __xmf_pb
        capture matrix drop __xmf_pv
        display as result _n "post(): `npost' effects stored as estimates `pname' (`pstore'); your model is active again."
        if `pvfull' display as text "  The full covariance matrix of the effects is posted, so test and lincom may be used across them."
        else display as text "  Only the standard errors were posted (covariances unavailable): do not use test or lincom across these effects."
        display as text "  To print a results table, use: esttab `pname', b se varwidth(24)"
        forvalues k = 1/`npost' {
            display as text "  `pdesc`k''"
        }
        }
    }

    *---------------------------------------------------------------
    * 9c. postpred(): store predicted values and/or their contrasts (needs predgraph)
    *---------------------------------------------------------------
    if "`ppname'" != "" {
        capture matrix drop __xmf_qb
        capture matrix drop __xmf_qv
        local nq 0
        local qvlist ""
        local qcn ""
        local qce ""
        local qkeys ""
        local ii 0
        foreach fv of local pFv {
            local ++ii
            quietly _xmf_nm, s(`"`pFl`ii''"')
            local pfn`ii' "`r(nm)'"
            if "`pfn`ii''" == "" local pfn`ii' "F`ii'"
        }
        forvalues j = 1/`q' {
            local s = `j' + 1
            local mj : word `j' of `mvars'
            local im 0
            foreach mm of local mvlist`j' {
                local ++im
                if "`type`s''" == "fac" {
                    quietly _xmf_sl `mj' `mm'
                    local ml "`r(g)'"
                }
                else {
                    quietly _xmf_fmt `mm'
                    local sx = subinstr(subinstr(subinstr("`r(s)'", "-", "n", .), ".", "p", .), "+", "", .)
                    local ml "`mj'_`sx'"
                }
                quietly _xmf_nm, s(`"`ml'"')
                local pmn`j'_`im' "`r(nm)'"
                if "`pmn`j'_`im''" == "" local pmn`j'_`im' "S`im'"
            }
        }
        forvalues j = 1/`q' {
            foreach pqn of local pqlist {
                local pqm = cond(`pqn'==1, "pred", cond(`pqn'==2, "predstruct", "prednet"))
                local eff : word `pqn' of Full Struct Net
                local mpart = cond(`q' > 1, "_`pn`j''", "")
                if inlist("`ppkind'", "pred", "both") {
                    matrix __xmf_qm = __xmf_`pqm'`j'
                    forvalues r = 1/`=rowsof(__xmf_qm)' {
                        local im  = el(__xmf_qm, `r', 1)
                        local ifx = el(__xmf_qm, `r', 3)
                        local est = el(__xmf_qm, `r', 5)
                        local se  = el(__xmf_qm, `r', 6)
                        local eqn = substr("Pred_`eff'`mpart'_`pmn`j'_`im''", 1, 32)
                        local cn  = substr("`pfn`ifx''", 1, 32)
                        if strpos(" `qkeys' ", " `eqn':`cn' ") > 0 local cn = substr("`cn'", 1, 28) + "_`r'"
                        local qkeys "`qkeys' `eqn':`cn'"
                        local ++nq
                        if missing(`est') local est 0
                        if missing(`se')  local se 0
                        if `nq' == 1 matrix __xmf_qb = (`est')
                        else         matrix __xmf_qb = (__xmf_qb, `est')
                        local qvlist "`qvlist' `=`se'^2'"
                        local qcn "`qcn' `cn'"
                        local qce "`qce' `eqn'"
                    }
                }
                if inlist("`ppkind'", "contrasts", "both") {
                    matrix __xmf_qm = __xmf_`pqm'c`j'
                    forvalues r = 1/`=rowsof(__xmf_qm)' {
                        local ct  = el(__xmf_qm, `r', 1)
                        local fhi = el(__xmf_qm, `r', 2)
                        local flo = el(__xmf_qm, `r', 3)
                        local mhi = el(__xmf_qm, `r', 4)
                        local mlo = el(__xmf_qm, `r', 5)
                        local est = el(__xmf_qm, `r', 6)
                        local se  = el(__xmf_qm, `r', 7)
                        quietly _xmf_idx, val(`fhi') list(`pFv')
                        local i1 = r(i)
                        quietly _xmf_idx, val(`flo') list(`pFv')
                        local i2 = r(i)
                        quietly _xmf_idx, val(`mhi') list(`mvlist`j'')
                        local i3 = r(i)
                        quietly _xmf_idx, val(`mlo') list(`mvlist`j'')
                        local i4 = r(i)
                        if `ct' == 1 {
                            local eqn = substr("ByM_`eff'`mpart'_`pmn`j'_`i3''", 1, 32)
                            local cn  = substr("`pfn`i1''_vs_`pfn`i2''", 1, 32)
                        }
                        else {
                            local eqn = substr("ByF_`eff'`mpart'_`pfn`i1''", 1, 32)
                            local cn  = substr("`pmn`j'_`i3''_vs_`pmn`j'_`i4''", 1, 32)
                        }
                        if strpos(" `qkeys' ", " `eqn':`cn' ") > 0 local cn = substr("`cn'", 1, 28) + "_`r'"
                        local qkeys "`qkeys' `eqn':`cn'"
                        local ++nq
                        if missing(`est') local est 0
                        if missing(`se')  local se 0
                        if `nq' == 1 matrix __xmf_qb = (`est')
                        else         matrix __xmf_qb = (__xmf_qb, `est')
                        local qvlist "`qvlist' `=`se'^2'"
                        local qcn "`qcn' `cn'"
                        local qce "`qce' `eqn'"
                    }
                }
            }
        }
        capture matrix drop __xmf_qm
        matrix colnames __xmf_qb = `qcn'
        matrix coleq __xmf_qb = `qce'
        matrix __xmf_qv = J(`nq', `nq', 0)
        forvalues k = 1/`nq' {
            local vk : word `k' of `qvlist'
            matrix __xmf_qv[`k', `k'] = `vk'
        }
        matrix colnames __xmf_qv = `qcn'
        matrix coleq __xmf_qv = `qce'
        matrix rownames __xmf_qv = `qcn'
        matrix roweq __xmf_qv = `qce'
        if "`ovtouse'" != "" {
            matrix __xmf_qbx = __xmf_qb
            matrix __xmf_qvx = __xmf_qv
            capture matrix drop __xmf_qb
            capture matrix drop __xmf_qv
        }
        else {
        capture estimates drop mforig_tmp
        quietly estimates store mforig_tmp
        _xmf_post, b(__xmf_qb) v(__xmf_qv) obs(`Nobs') depname(`depvar') origcmd(`cmd') kind(`ppkind') level(`level')
        capture estimates drop `ppname'
        quietly estimates store `ppname'
        quietly estimates restore mforig_tmp
        quietly estimates drop mforig_tmp
        capture matrix drop __xmf_qb
        capture matrix drop __xmf_qv
        display as result _n "postpred(): `nq' predicted values / contrasts stored as estimates `ppname' (`ppkind'); your model is active again."
        display as text "  To print a results table, use: esttab `ppname', b se varwidth(24)"
        }
    }

    *---------------------------------------------------------------
    * 10. Returns and cleanup
    *---------------------------------------------------------------
    if "`pname'" != "" return local coeflabels `"`pcl'"'
    return matrix me    = __xmf_me
    capture confirm matrix __xmf_mec
    if _rc == 0 return matrix mec = __xmf_mec
    capture confirm matrix __xmf_gcon
    if _rc == 0 {
        matrix colnames __xmf_gcon = moderator fcontrast type row1 col1 row2 col2 diff se z p lb ub contrast
        return matrix gridcon = __xmf_gcon
    }
    return matrix inter = __xmf_int
    if `nintr' > 0 return matrix inter_raw = __xmf_intr
    if `havecov' {
        capture confirm matrix __xmf_Vme
        if _rc == 0 return matrix V_me = __xmf_Vme
        capture confirm matrix __xmf_Vint
        if _rc == 0 return matrix V_inter = __xmf_Vint
        capture confirm matrix __xmf_Vintr
        if _rc == 0 return matrix V_inter_raw = __xmf_Vintr
        capture confirm matrix __xmf_Vall
        if _rc == 0 return matrix V_all = __xmf_Vall
    }
    if `dopred' {
        forvalues j = 1/`q' {
            foreach pqn of local pqlist {
                local pqm = cond(`pqn'==1, "pred", cond(`pqn'==2, "predstruct", "prednet"))
                return matrix `pqm'_`j'  = __xmf_`pqm'`j'
                return matrix `pqm'c_`j' = __xmf_`pqm'c`j'
            }
        }
        return local pred_fvals "`pFv'"
        return local predshow "`pqname'"
    }
    if `dogrid' {
        forvalues j = 1/`q' {
            forvalues ic = 1/`ncon1' {
                foreach nn in me mese me0 me0se net netse {
                    return matrix grid_`nn'_`j'_`ic' = __xmf_g`nn'_`j'_`ic'
                }
            }
        }
        local gf ""
        foreach v of local gridF {
            local gf "`gf' `v'"
        }
        return local grid_fvals "`gf'"
        forvalues j = 1/`q' {
            return local grid_mvals`j' "`gridM`j''"
        }
    }
    return scalar N       = `Nobs'
    return scalar q       = `q'
    return scalar ncell   = `ncell1'
    return scalar nFcon   = `ncon1'
    return scalar nMcon   = `ncM1'
    return scalar level   = `level'
    forvalues j = 2/`q' {
        return scalar ncell`j' = `ncell`j''
        return scalar nMcon`j' = `ncM`j''
    }
    return local family  "`family'"
    return local Fvar    "`Fvar'"
    return local Ftype   "`type1'"
    return local Flevels "`levs1'"
    return local Fcontrast "`fcontrast'"
    return local Mcontrast "`mcontrast'"
    return local Fbase   "`base1'"
    local strret = cond(`strmode'==1, "own", "all")
    local ctrret = cond(`hold'==0, "observed", cond(`hold'==1, "ctrlmeans", "atmeans"))
    return local structural "`strret'"
    return local mode       "`ctrret'"
    forvalues j = 1/`q' {
        local s = `j' + 1
        local rs = cond(`j'==1, "", "`j'")
        return local Mvar`rs'    "`var`s''"
        return local Mtype`rs'   "`type`s''"
        return local Mlevels`rs' "`levs`s''"
        return local Mbase`rs'   "`base`s''"
    }
    if "`ovtouse'" != "" capture mata: xmf_gexport()
    capture mata: xmf_clear()
    capture matrix drop __xmf_Vme __xmf_Vint __xmf_Vintr __xmf_Vall __xmf_mec __xmf_mrw __xmf_gcon __xmf_grw __xmf_gv
    capture matrix drop __xmf_b __xmf_V __xmf_spec __xmf_par __xmf_out __xmf_outr __xmf_gr __xmf_trow __xmf_mrow __xmf_irow __xmf_igrow __xmf_intr
    forvalues j = 1/`q' {
        capture matrix drop __xmf_ig`j'
        forvalues ic = 1/`ncon1' {
            capture matrix drop __xmf_t`j'_`ic'
        }
    }
end

*=====================================================================
* Helper subprograms
*=====================================================================
program define _xmf_post, eclass
    syntax , B(name) V(name) OBS(integer) DEPname(string) ORIGcmd(string) KIND(string) LEVEL(real)
    ereturn post `b' `v', obs(`obs') depname(`depname')
    ereturn local cmd "xtmfbowenfx"
    ereturn local origcmd "`origcmd'"
    ereturn local depvar "`depname'"
    ereturn local posted "`kind'"
    ereturn scalar level = `level'
end

program define _xmf_fmt, rclass
    * compact number for labels: 3 significant digits, leading zero, scientific notation when < 0.001 or >= 100000
    args v
    if missing(`v') {
        return local s "."
        exit
    }
    local a = abs(`v')
    if `v' == 0 local s "0"
    else if `a' < 0.001 | `a' >= 100000 local s = strtrim(string(`v', "%9.2e"))
    else if `a' >= 100 local s = strtrim(string(`v', "%9.0f"))
    else {
        local s = strtrim(string(`v', "%9.3g"))
        if substr("`s'", 1, 1) == "." local s "0`s'"
        else if substr("`s'", 1, 2) == "-." local s = "-0" + substr("`s'", 2, .)
    }
    return local s "`s'"
end

program define _xmf_nm, rclass
    * make a legal Stata name fragment from a label
    syntax , S(string asis)
    local t = ustrregexra(`"`s'"', "[^A-Za-z0-9]+", "_")
    local t = ustrregexra("`t'", "^_+|_+$", "")
    return local nm "`t'"
end

program define _xmf_idx, rclass
    * position of numeric value val in the list (0 if absent)
    syntax , Val(real) List(string)
    local k 0
    local f 0
    foreach w of local list {
        local ++k
        if `f' == 0 & abs(`w' - `val') <= 1e-9 * max(1, abs(`w')) local f `k'
    }
    if `f' == 0 local f 1
    return scalar i = `f'
end

program define _xmf_ovdraw
    * over(): overlay of the levels of the over variable. One panel each for Total, Structural and
    * Net (or, for interaction effects, Secondary) effects; one line (continuous moderator) or one dodged marker (factor moderator
    * or interaction cells) per level.  The data of level l are in matrix <stem>_l (10 columns:
    * x, then est/lb/ub for Total, Structural, Secondary).
    version 18
    syntax , STEM(string) N(integer) LABS(string) KIND(string) GT(string asis) XT(string asis) YT(string asis) ///
        TTL(string) NAME(string) CILAB(string) LTITLE(string) [ XLAB(string asis) XANG(integer 0) CI ///
        SGSTEM(string) SGEXT(string) SGREP(string)]
    tempname M S
    forvalues l = 1/`n' {
        capture confirm matrix `stem'_`l'
        if _rc {
            display as error "over(): graph data for level `l' are missing; graph not drawn."
            exit
        }
        matrix `M' = `stem'_`l'
        matrix `M' = `M', J(rowsof(`M'), 1, `l')
        if `l' == 1 matrix `S' = `M'
        else        matrix `S' = `S' \ `M'
    }
    local c1 "21 96 130"
    local c2 "237 125 49"
    local c3 "112 173 71"
    local c4 "192 0 0"
    local c5 "112 48 160"
    local c6 "0 150 150"
    local c7 "127 127 127"
    local c8 "255 192 0"
    local s1 "O"
    local s2 "D"
    local s3 "T"
    local s4 "S"
    local s5 "X"
    local s6 "+"
    local s7 "Oh"
    local s8 "Dh"
    local rest `"`labs'"'
    forvalues l = 1/`n' {
        gettoken lb`l' rest : rest, parse("|")
        gettoken bar rest : rest, parse("|")
    }
    local trest `"`ttl'"'
    forvalues p = 1/3 {
        gettoken tt`p' trest : trest, parse("|")
        gettoken bar trest : trest, parse("|")
    }
    preserve
    quietly clear
    quietly svmat double `S', names(g)
    quietly generate double xo = g1 + (g11 - (`n' + 1)/2)*(0.7/`n')
    local made ""
    forvalues p = 1/3 {
        local ce = 2 + 3*(`p' - 1)
        local cl = `ce' + 1
        local cu = `ce' + 2
        local plots ""
        local lgo ""
        forvalues l = 1/`n' {
            local k = mod(`l' - 1, 8) + 1
            local cc "`c`k''"
            local sy "`s`k''"
            if "`ci'" != "" {
                if "`kind'" == "cont" local plots `"`plots' (rarea g`cl' g`cu' g1 if g11 == `l', color("`cc'%15") lwidth(none))"'
                else                  local plots `"`plots' (rcap g`cl' g`cu' xo if g11 == `l', lcolor("`cc'%60"))"'
            }
            if "`kind'" == "cont" local plots `"`plots' (line g`ce' g1 if g11 == `l', lcolor("`cc'") lwidth(medthick))"'
            else                  local plots `"`plots' (scatter g`ce' xo if g11 == `l', mcolor("`cc'") msymbol(`sy'))"'
            local ix = cond("`ci'" == "", `l', 2*`l')
            local lgo `"`lgo' `ix' "`lb`l''""'
        }
        if `p' == 2 local lgd `"legend(tstyle(smbody) size(vsmall) order(`lgo') rows(1) position(6) title("`ltitle'", size(vsmall)))"'
        else        local lgd "legend(off)"
        if "`kind'" == "cont" local xl "xlabel(, labsize(small) labcolor(black%60))"
        else                  local xl `"xlabel(`xlab', angle(`xang') labsize(small) labcolor(black%60))"'
        quietly summarize g`cl', meanonly
        local ymin = r(min)
        quietly summarize g`cu', meanonly
        local ymax = r(max)
        if "`ci'" == "" {
            quietly summarize g`ce', meanonly
            local ymin = r(min)
            local ymax = r(max)
        }
        local yl0 ""
        if `ymin' < 0 & `ymax' > 0 local yl0 "yline(0, lpattern(dash) lcolor(gs12))"
        capture noisily twoway `plots', `lgd' `xl'                                 ///
            ylabel(, labsize(small) labcolor(black%60)) `yl0' ///
            xtitle(`xt', size(small)) ytitle(`yt', size(vsmall))                   ///
            title("`tt`p''", size(small)) name(`name'_p`p', replace) nodraw
        if _rc {
            restore
            exit
        }
        local made "`made' `name'_p`p'"
    }
    restore
    local cit = cond("`ci'" == "", "", ", `cilab'% CI shaded")
    local nmk = cond("`kind'" == "cont", "line", "marker")
    capture noisily graph combine `made', rows(1) iscale(.7) imargin(small) ///
        title(`gt', size(medsmall)) note("One `nmk' per level of `ltitle'`cit'.", size(vsmall)) name(`name', replace)
    local grc = _rc
    foreach pn of local made {
        capture graph drop `pn'
    }
    if `grc' == 0 & "`sgstem'" != "" _xmf_savegraph `name' "`sgstem'" "`sgext'" "`sgrep'"
end

program define _xmf_savegraph
    * save graph `gname' as stem.ext: graph save for .gph, graph export otherwise
    args gname stem ext rep
    if substr(`"`stem'"', 1, 2) == "@@" local stem "`gname'"
    if "`ext'" == "gph" capture graph save `gname' `"`stem'.gph"', `rep'
    else                capture graph export `"`stem'.`ext'"', name(`gname') `rep'
    if _rc {
        display as error `"Could not save graph `gname' to `stem'.`ext' (rc=`=_rc'). Check that the folder exists"'
        display as error "and, if the file already exists, add replace: savegraph(path, replace)."
    }
end

program define _xmf_lab, rclass
    args vv lev
    local l : label (`vv') `lev'
    if "`l'" == "`lev'" | "`l'" == "" return local lab "`vv'=`lev'"
    else                               return local lab "`vv'=`l'"
end

* short value label (r(s): label or the level; r(g): label or var=level, for graphs)
program define _xmf_sl, rclass
    args vv lev
    local l : label (`vv') `lev'
    if "`l'" == "" | "`l'" == "`lev'" {
        return local s "`lev'"
        return local g "`vv'=`lev'"
    }
    else {
        return local s "`l'"
        return local g "`l'"
    }
end

* "1=biologic 2=combo 3=drug" (levels without a value label stay bare)
program define _xmf_levs, rclass
    gettoken vv levs : 0
    local out ""
    foreach lv of local levs {
        local l : label (`vv') `lv'
        if "`l'" == "" | "`l'" == "`lv'" local out "`out' `lv'"
        else local out "`out' `lv'=`l'"
    }
    return local s = strtrim("`out'")
end

* contrast row: a label wider than the first column wraps at " vs " onto a second line
program define _xmf_wrow
    args lbl est se zc
    if length("`lbl'") <= 21 {
        _xmf_prow "`lbl'" `est' `se' `zc'
        exit
    }
    local p = strpos("`lbl'", " vs ")
    if `p' == 0 {
        local l1 = abbrev("`lbl'", 21)
        _xmf_prow "`l1'" `est' `se' `zc'
        exit
    }
    local a = substr("`lbl'", 1, `p' - 1)
    local b = substr("`lbl'", `p' + 1, .)
    display as text abbrev("`a'", 21) _column(23) "{c |}"
    local l2 = abbrev("    `b'", 21)
    _xmf_prow "`l2'" `est' `se' `zc'
end

program define _xmf_prow, rclass
    args lbl est se zc
    local z = .
    local p = .
    if `se' > 1e-12 {
        local z = `est'/`se'
        local p = 2*normal(-abs(`z'))
    }
    local lb = `est' - `zc'*`se'
    local ub = `est' + `zc'*`se'
    local stars ""
    if `p' < 0.001      local stars "***"
    else if `p' < 0.01  local stars "**"
    else if `p' < 0.05  local stars "*"
    if scalar(__mf_nostars) == 1 local stars ""
    * estimate, SE and interval are shown in scientific notation when both the estimate and
    * the SE are below 0.001 in absolute value (they would print as 0.0000); exact zeros stay 0.0000
    local mx = max(abs(`est'), abs(`se'))
    local fe "%8.4f"
    local fs "%9.4f"
    if `mx' > 0 & `mx' < 0.001 {
        local fe "%8.1e"
        local fs "%9.2e"
    }
    else {
        * large values: fewer decimals so that no number is wider than its column
        local mm = max(abs(`est'), abs(`se'), abs(`lb'), abs(`ub'))
        if `mm' < . {
            if      `mm' >= 1e7 {
                local fe "%8.1e"
                local fs "%9.2e"
            }
            else if `mm' >= 1e5 {
                local fe "%8.0f"
                local fs "%9.0f"
            }
            else if `mm' >= 1e4 {
                local fe "%8.1f"
                local fs "%9.1f"
            }
            else if `mm' >= 1e3 {
                local fe "%8.2f"
                local fs "%9.2f"
            }
            else if `mm' >= 100 {
                local fe "%8.3f"
                local fs "%9.3f"
            }
        }
    }
    * a nonzero estimate or SE below 0.001 (bound below 0.0001) would lose its digits in fixed format: show it in scientific notation
    local fest "`fe'"
    local fsee "`fs'"
    local flb "`fs'"
    local fub "`fs'"
    if `est' < . & `est' != 0 & abs(`est') < 0.001 local fest "%8.1e"
    if `se' < . & `se' != 0 & abs(`se') < 0.001 local fsee "%9.2e"
    if `lb' < . & `lb' != 0 & abs(`lb') < 0.0001 local flb "%9.2e"
    if `ub' < . & `ub' != 0 & abs(`ub') < 0.0001 local fub "%9.2e"
    display as text "`lbl'" _column(23) "{c |}" as result _column(25) `fest' `est' _column(33) "`stars'" _column(36) `fsee' `se' _column(46) %7.2f `z' _column(54) %7.3f `p' _column(64) `flb' `lb' _column(75) `fub' `ub'
    return scalar z  = `z'
    return scalar p  = `p'
    return scalar lb = `lb'
    return scalar ub = `ub'
end

program define _xmf_block
    * prints Full / Structural / Net rows from matrix __xmf_out
    args zc
    _xmf_prow "  Full"                  `=el(__xmf_out,1,1)' `=el(__xmf_out,1,2)' `zc'
    _xmf_prow "  Structural"            `=el(__xmf_out,2,1)' `=el(__xmf_out,2,2)' `zc'
    _xmf_prow "  Net"  `=el(__xmf_out,3,1)' `=el(__xmf_out,3,2)' `zc'
end

program define _xmf_parsesd, rclass
    syntax anything(name=sdf id="filename") [, REPLACE ]
    local sdf = subinstr(`"`sdf'"', `"""', "", .)
    if !regexm(`"`sdf'"', "\.[A-Za-z0-9]+$") local sdf `"`sdf'.dta"'
    return local file `"`sdf'"'
    return local replace "`replace'"
end

* one netgrid panel: rows = moderator values, columns = F values;
* estimate with (SE) beneath
program define _xmf_gprint
    args em sm ttl mvar mtype rvals cvals lmflag lfflag
    local nc : word count `cvals'
    * as many F columns per row as fit the current linesize (12 characters each, after a 23-character label column)
    local per = floor((c(linesize) - 23)/12)
    if `per' < 1 local per 1
    if `per' > `nc' local per `nc'
    local hw = 12*`per' + 1
    display as text _n "  `ttl'"
    local c0 1
    while `c0' <= `nc' {
        local c1 = min(`c0' + `per' - 1, `nc')
        display as text "{hline 22}{c TT}{hline `hw'}"
        display as text "`mvar' \ F" _column(23) "{c |}" _continue
        forvalues c = `c0'/`c1' {
            local pos = 24 + (`c' - `c0')*12
            local cv : word `c' of `cvals'
            if "`cv'" == "." local hs "contrast"
            else {
                quietly _xmf_fmt `cv'
                local hs "`r(s)'"
            }
            display as result _column(`pos') %12s "`hs'   " _continue
        }
        display
        if `lfflag' & "`cvals'" != "." {
            display as text "  raw F" _column(23) "{c |}" _continue
            forvalues c = `c0'/`c1' {
                local pos = 24 + (`c' - `c0')*12
                local cv : word `c' of `cvals'
                local hs = strtrim(string(exp(`cv'), "%9.3f"))
                display as result _column(`pos') %12s "`hs'   " _continue
            }
            display
        }
        display as text "{hline 22}{c +}{hline `hw'}"
        local ir 0
        foreach rv of local rvals {
            local ++ir
            if "`mtype'" == "fac" {
                quietly _xmf_lab `mvar' `rv'
                local rl = abbrev("`r(lab)'", 21)
            }
            else if `lmflag' {
                quietly _xmf_fmt `rv'
                local rl1 "`r(s)'"
                quietly _xmf_fmt `=exp(`rv')'
                local rl = abbrev("`mvar'=`rl1' (raw `r(s)')", 21)
            }
            else {
                quietly _xmf_fmt `rv'
                local rl = abbrev("`mvar'=`r(s)'", 21)
            }
            display as text "`rl'" _column(23) "{c |}" _continue
            forvalues c = `c0'/`c1' {
                local pos = 24 + (`c' - `c0')*12
                local ev = el(`em',`ir',`c')
                local sv = el(`sm',`ir',`c')
                local stars ""
                if scalar(__mf_nostars) != 1 & `ev' < . & `sv' < . & `sv' > 1e-12 {
                    local pz = 2*normal(-abs(`ev'/`sv'))
                    if      `pz' < 0.001 local stars "***"
                    else if `pz' < 0.01  local stars "**"
                    else if `pz' < 0.05  local stars "*"
                }
                * scientific notation when the estimate and SE are both below 0.001 (would print as 0.0000)
                local fe "%9.4f"
                local fs "%7.4f"
                if `ev' < . & `sv' < . {
                    local mx = max(abs(`ev'), abs(`sv'))
                    if `mx' > 0 & `mx' < 0.001 {
                        local fe "%9.1e"
                        local fs "%8.1e"
                    }
                    else if `mx' >= 100000 {
                        local fe "%9.2e"
                        local fs "%8.1e"
                    }
                    else if `mx' >= 100 {
                        local fe "%9.1f"
                        local fs "%7.1f"
                    }
                    else if `mx' >= 10 {
                        local fe "%9.3f"
                        local fs "%7.3f"
                    }
                }
                if `ev' < . & `ev' != 0 & abs(`ev') < 0.001 local fe "%9.1e"
                local et = strtrim(string(`ev', "`fe'")) + substr("`stars'   ", 1, 3)
                display as result _column(`pos') %12s "`et'" _continue
            }
            display
            display as text _column(23) "{c |}" _continue
            forvalues c = `c0'/`c1' {
                local pos = 24 + (`c' - `c0')*12
                local ev = el(`em',`ir',`c')
                local sv = el(`sm',`ir',`c')
                local fs "%7.4f"
                if `ev' < . & `sv' < . {
                    if max(abs(`ev'), abs(`sv')) > 0 & max(abs(`ev'), abs(`sv')) < 0.001 local fs "%8.1e"
                    else if max(abs(`ev'), abs(`sv')) >= 100000 local fs "%8.1e"
                    else if max(abs(`ev'), abs(`sv')) >= 100 local fs "%7.1f"
                    else if max(abs(`ev'), abs(`sv')) >= 10 local fs "%7.3f"
                }
                if `sv' < . & `sv' != 0 & abs(`sv') < 0.001 local fs "%8.1e"
                local ss : display `fs' `sv'
                local ss = "(" + strtrim("`ss'") + ")   "
                display as result _column(`pos') %12s "`ss'" _continue
            }
            display
        }
        display as text "{hline 22}{c BT}{hline `hw'}"
        local c0 = `c1' + 1
    }
end

*=====================================================================
* Mata engine
*=====================================================================
program define _xmf_getanc, rclass
    * value of an ancillary parameter, trying every plausible _b[] form
    syntax anything(name=pname)
    local v = .
    local ok = 0
    capture local v = _b[`pname']
    if _rc==0 & "`v'"!="." local ok = 1
    if !`ok' {
        capture local v = _b[/`pname']
        if _rc==0 & "`v'"!="." local ok = 1
    }
    if !`ok' {
        capture local v = _b[`pname':_cons]
        if _rc==0 & "`v'"!="." local ok = 1
    }
    if !`ok' {
        capture local v = _b[_cons:`pname']
        if _rc==0 & "`v'"!="." local ok = 1
    }
    return scalar val = `v'
    return local ok "`ok'"
end

program define _xmf_sigu, rclass
    syntax [, SIGUname(string)]
    local sigu = .
    if "`siguname'"=="" {
        capture local sigu = e(sigma_u)
        if _rc local sigu = .
        if "`sigu'"=="" local sigu = .
    }
    if `sigu' >= . {
        local try = cond("`siguname'"=="","lnsig2u","`siguname'")
        quietly _xmf_getanc `try'
        if "`r(ok)'"=="1" local sigu = exp(r(val)/2)
    }
    if `sigu' >= . & "`siguname'"=="" {
        capture local sigu = exp(_b[lns1_1_1:_cons])
        if _rc local sigu = .
    }
    return scalar sigu = `sigu'
end

mata:
mata set matastrict off

real scalar xmf_ok()
{
    return(1)
}

void xmf_clear()
{
    external real colvector xmf_gz, xmf_gw
    xmf_gz = J(0,1,.)
    xmf_gw = J(0,1,.)
    external real matrix xmf_X, xmf_X0, xmf_Mm, xmf_Mm0, xmf_Glast, xmf_Gme, xmf_Gint, xmf_Gintr, xmf_Ggrid
    external real colvector xmf_Fo, xmf_Fo0
    xmf_Glast = J(0,0,.)
    xmf_Gme = J(0,0,.)
    xmf_Gint = J(0,0,.)
    xmf_Gintr = J(0,0,.)
    xmf_Ggrid = J(0,0,.)
    xmf_X = J(0,0,.)
    xmf_X0 = J(0,0,.)
    xmf_Mm = J(0,0,.)
    xmf_Mm0 = J(0,0,.)
    xmf_Fo = J(0,1,.)
    xmf_Fo0 = J(0,1,.)
}

void xmf_setup(string scalar touse, string scalar fv, string scalar mv,
              string scalar xvars, string scalar xcols)
{
    external real matrix    xmf_X, xmf_X0, xmf_V, xmf_Mm, xmf_Mm0, xmf_Glast, xmf_Gme, xmf_Gint, xmf_Gintr, xmf_Ggrid
    external real colvector xmf_Fo, xmf_Fo0, xmf_rows
    external real rowvector xmf_b, xmf_role, xmf_fk, xmf_fl, xmf_mod, xmf_mk, xmf_ml, xmf_cutno, xmf_par, xmf_cm
    external real scalar    xmf_nohold
    real matrix spec
    // gradients of the reported effects (for their covariance matrix) start empty
    xmf_Glast = J(0,0,.)
    xmf_Gme = J(0,0,.)
    xmf_Gint = J(0,0,.)
    xmf_Gintr = J(0,0,.)
    xmf_Ggrid = J(0,0,.)
    real rowvector cc
    real colvector v
    real scalar N, K, k, j, q

    xmf_rows = selectindex(st_data(., touse))
    N = rows(xmf_rows)
    xmf_Fo = st_data(xmf_rows, fv)
    xmf_Mm = st_data(xmf_rows, tokens(mv))
    xmf_b  = st_matrix("__xmf_b")
    xmf_V  = st_matrix("__xmf_V")
    K = cols(xmf_b)
    xmf_X = J(N, K, 0)
    if (strtrim(xvars) != "") {
        cc = strtoreal(tokens(xcols))
        xmf_X[., cc] = st_data(xmf_rows, tokens(xvars))
    }
    spec = st_matrix("__xmf_spec")
    xmf_role  = spec[., 1]'
    xmf_fk    = spec[., 2]'
    xmf_fl    = spec[., 3]'
    xmf_mod   = spec[., 4]'
    xmf_mk    = spec[., 5]'
    xmf_ml    = spec[., 6]'
    xmf_cutno = spec[., 7]'
    xmf_par   = st_matrix("__xmf_par")
    xmf_nohold = 0
    // keep the observed data; the working copies below may be replaced by means
    xmf_X0 = xmf_X
    xmf_Mm0 = xmf_Mm
    xmf_Fo0 = xmf_Fo
    // constant piece of each F/M column when its moderator is held
    // (continuous: sample mean; factor level indicator: sample share)
    xmf_cm = J(1, K, .)
    for (k = 1; k <= K; k++) {
        if (xmf_role[k] == 3 & xmf_mk[k] > 0) {
            v = xmf_Mm0[., xmf_mod[k]]
            if (xmf_mk[k] == 1) xmf_cm[k] = mean(v)
            else               xmf_cm[k] = mean(v :== xmf_ml[k])
        }
    }
    // ctrlmeans (par13=1) and atmeans (par13=2): controls at their means
    if (xmf_par[13] >= 1) xmf_X = J(N, 1, 1) * mean(xmf_X0)
    // atmeans: continuous F and continuous moderators at their means as well
    if (xmf_par[13] == 2) {
        q = xmf_par[14]
        if (xmf_par[11]) xmf_Fo = J(N, 1, mean(xmf_Fo0))
        for (j = 1; j <= q; j++) {
            if (xmf_par[14 + j]) xmf_Mm[., j] = J(N, 1, mean(xmf_Mm0[., j]))
        }
    }
}

// observed F / focal moderator (the held versions unless xmf_nohold)
real colvector xmf_Fobs()
{
    external real colvector xmf_Fo, xmf_Fo0
    external real scalar xmf_nohold
    if (xmf_nohold) return(xmf_Fo0)
    return(xmf_Fo)
}

real colvector xmf_mo(real scalar focal)
{
    external real matrix xmf_Mm, xmf_Mm0
    external real scalar xmf_nohold
    if (xmf_nohold) return(xmf_Mm0[., focal])
    return(xmf_Mm[., focal])
}

// piece value of column k contributed by F
real colvector xmf_fp(real scalar k, real colvector f)
{
    external real rowvector xmf_fk, xmf_fl
    if (xmf_fk[k] == 0) return(J(rows(f), 1, 1))
    if (xmf_fk[k] == 1) return(f)
    return(f :== xmf_fl[k])
}

// piece value of column k contributed by its moderator.  The focal
// moderator takes the vector m (mflag=1: m is the OBSERVED focal moderator);
// any other moderator is observed, or held at its sample mean / share
// (ctrlmeans, atmeans).  Under atmeans an observed focal moderator is held too.
real colvector xmf_mp(real scalar k, real scalar focal, real colvector m, real scalar mflag)
{
    external real matrix xmf_Mm0
    external real rowvector xmf_mk, xmf_ml, xmf_mod, xmf_par, xmf_cm
    external real scalar xmf_nohold
    real colvector v
    real scalar j, N, hold

    j = xmf_mod[k]
    N = rows(xmf_Mm0)
    if (j == 0 | xmf_mk[k] == 0) return(J(N, 1, 1))
    hold = xmf_par[13]
    if (xmf_nohold) hold = 0
    if (j != focal) {
        if (hold >= 1) return(J(N, 1, xmf_cm[k]))
        v = xmf_Mm0[., j]
    }
    else {
        if (mflag & hold == 2) return(J(N, 1, xmf_cm[k]))
        v = m
    }
    if (xmf_mk[k] == 1) return(v)
    return(v :== xmf_ml[k])
}

// is F#M column k removed in the structural index?
real scalar xmf_skip(real scalar k, real scalar st, real scalar focal)
{
    external real rowvector xmf_fk, xmf_mk, xmf_mod, xmf_par
    if (!st) return(0)
    if (xmf_fk[k] == 0 | xmf_mk[k] == 0) return(0)
    if (xmf_par[12] == 2) return(1)
    return(xmf_mod[k] == focal)
}

// linear index at a value
real colvector xmf_u(real rowvector b, real colvector f, real scalar focal, real colvector m,
                    real scalar mflag, real scalar st)
{
    external real matrix xmf_X, xmf_X0
    external real rowvector xmf_role
    external real scalar xmf_nohold
    real matrix X
    real colvector u
    real rowvector idx
    real scalar k, K

    if (xmf_nohold) X = xmf_X0; else X = xmf_X
    idx = selectindex(xmf_role :== 0)
    if (length(idx) > 0) u = X[., idx] * b[idx]'
    else                 u = J(rows(X), 1, 0)
    K = cols(b)
    for (k = 1; k <= K; k++) {
        if (xmf_role[k] != 3) continue
        if (xmf_skip(k, st, focal)) continue
        u = u :+ b[k] * (xmf_fp(k, f) :* xmf_mp(k, focal, m, mflag))
    }
    return(u)
}

// derivative of the index with respect to continuous F (v=1) or the
// continuous focal moderator (v=2)
real colvector xmf_dv(real rowvector b, real colvector f, real scalar focal, real colvector m,
                     real scalar mflag, real scalar st, real scalar v)
{
    external real matrix xmf_Mm0
    external real rowvector xmf_role, xmf_fk, xmf_mk, xmf_mod
    real colvector d
    real scalar k, K

    d = J(rows(xmf_Mm0), 1, 0)
    K = cols(b)
    for (k = 1; k <= K; k++) {
        if (xmf_role[k] != 3) continue
        if (xmf_skip(k, st, focal)) continue
        if (v == 1 & xmf_fk[k] == 1) d = d :+ b[k] * xmf_mp(k, focal, m, mflag)
        if (v == 2 & xmf_mk[k] == 1 & xmf_mod[k] == focal) d = d :+ b[k] * xmf_fp(k, f)
    }
    return(d)
}

// coefficient on the c.F#c.M_focal term(s)
real scalar xmf_dfm(real rowvector b, real scalar st, real scalar focal)
{
    external real rowvector xmf_role, xmf_fk, xmf_mk, xmf_mod
    real scalar k, s
    s = 0
    for (k = 1; k <= cols(b); k++) {
        if (xmf_role[k] == 3 & xmf_fk[k] == 1 & xmf_mk[k] == 1 & xmf_mod[k] == focal) {
            if (!xmf_skip(k, st, focal)) s = s + b[k]
        }
    }
    return(s)
}

// zip/zinb: probability of NOT being a structural zero; 1 otherwise
real colvector xmf_Kc(real rowvector b)
{
    external real matrix xmf_X, xmf_X0
    external real rowvector xmf_role, xmf_par
    external real scalar xmf_nohold
    real matrix X
    real rowvector idx
    real colvector xi
    if (xmf_nohold) X = xmf_X0; else X = xmf_X
    if (xmf_par[1] != 5) return(J(rows(X), 1, 1))
    idx = selectindex(xmf_role :== 1)
    if (length(idx) > 0) xi = X[., idx] * b[idx]'
    else                 xi = J(rows(X), 1, 0)
    if (xmf_par[8] == 1) return(1 :- invlogit(xi))
    return(1 :- normal(xi))
}

// ordered-outcome building block: F(c-u) and its u-derivatives
real colvector xmf_T(real scalar d, real scalar c, real colvector u, real scalar fam)
{
    real colvector x, a, f
    x = c :- u
    if (fam == 6) {
        a = invlogit(x)
        if (d == 0) return(a)
        f = a :* (1 :- a)
        if (d == 1) return(-f)
        return(f :* (1 :- 2*a))
    }
    if (d == 0) return(normal(x))
    if (d == 1) return(-normalden(x))
    return(-x :* normalden(x))
}

// Gauss-Hermite nodes/weights (Golub-Welsch) for E_u[G(u+e)], e~N(0,sigu^2):
// shifts = sqrt(2)*sigu*z_i, weights sum to 1
void xmf_gh(real scalar n, real scalar sigu)
{
    external real colvector xmf_gz, xmf_gw
    real matrix Jm, X
    real rowvector L
    real scalar i
    Jm = J(n, n, 0)
    for (i = 1; i < n; i++) {
        Jm[i, i+1] = sqrt(i/2)
        Jm[i+1, i] = sqrt(i/2)
    }
    symeigensystem(Jm, X, L)
    xmf_gz = sqrt(2) * sigu * L'
    xmf_gw = (X[1, .]:^2)'
}

// G^(d)(u) with the random effect integrated out
real colvector xmf_H(real scalar d, real colvector u, real colvector Kc, real rowvector b)
{
    external real rowvector xmf_par
    external real colvector xmf_gz, xmf_gw
    real scalar i, nq
    real colvector acc
    nq = xmf_par[22]
    if (nq <= 0) return(xmf_H0(d, u, Kc, b))
    acc = J(rows(u), 1, 0)
    for (i = 1; i <= nq; i++) acc = acc + xmf_gw[i] * xmf_H0(d, u :+ xmf_gz[i], Kc, b)
    return(acc)
}

// G^(d)(u): d=0 G, d=1 G', d=2 G''  (random effect scale applied here)
real colvector xmf_H0(real scalar d, real colvector u, real colvector Kc, real rowvector b)
{
    external real rowvector xmf_par
    real scalar fam, chi, clo, ta, tb, s, unc, tt, s7
    real colvector p, e, th, tl, z, za, zb, lam, mu, N, D, E, Ep

    fam = xmf_par[1]
    if (fam == 1) {
        p = invlogit(u)
        if (d == 0) return(p)
        if (d == 1) return(p :* (1 :- p))
        return(p :* (1 :- p) :* (1 :- 2*p))
    }
    if (fam == 2) {
        s = xmf_par[23]
        z = u :/ s
        if (d == 0) return(normal(z))
        if (d == 1) return(normalden(z) :/ s)
        return(-z :* normalden(z) :/ (s^2))
    }
    if (fam == 3) {
        e = exp(u)
        if (d == 0) return(1 :- exp(-e))
        if (d == 1) return(exp(u :- e))
        return(exp(u :- e) :* (1 :- e))
    }
    if (fam == 4) return(xmf_par[24] * exp(u))
    if (fam == 5) return(Kc :* exp(u))
    if (fam == 6 | fam == 7) {
        s7 = 1; if (fam == 7) s7 = xmf_par[23]
        if (xmf_par[9] > 0) chi = b[xmf_par[9]]; else chi = .
        if (xmf_par[10] > 0) clo = b[xmf_par[10]]; else clo = .
        if (chi >= .) {
            if (d == 0) th = J(rows(u), 1, 1)
            else        th = J(rows(u), 1, 0)
        }
        else th = xmf_T(d, chi/s7, u:/s7, fam) / (s7^d)
        if (clo >= .) tl = J(rows(u), 1, 0)
        else          tl = xmf_T(d, clo/s7, u:/s7, fam) / (s7^d)
        return(th - tl)
    }
    // tobit
    tt = xmf_par[3]; unc = xmf_par[4]; ta = xmf_par[5]; tb = xmf_par[6]; s = xmf_par[7]
    if (tt == 1) {
        z = (u :- ta) :/ s
        if (unc) {
            if (d == 0) return(ta*(1 :- normal(z)) + u :* normal(z) + s*normalden(z))
            if (d == 1) return(normal(z))
            return(normalden(z) / s)
        }
        lam = normalden(z) :/ normal(z)
        if (d == 0) return(u + s*lam)
        if (d == 1) return(1 :- lam :* (z + lam))
        return((1/s) * lam :* ((z + lam) :* (z + 2*lam) :- 1))
    }
    if (tt == 2) {
        zb = (u :- tb) :/ s
        if (unc) {
            if (d == 0) return(tb*normal(zb) + u :* (1 :- normal(zb)) - s*normalden(zb))
            if (d == 1) return(1 :- normal(zb))
            return(-normalden(zb) / s)
        }
        mu = normalden(zb) :/ (1 :- normal(zb))
        if (d == 0) return(u - s*mu)
        if (d == 1) return(1 :- mu :* (mu - zb))
        return((1/s) * mu :* (3*zb :* mu - 2*mu:^2 - zb:^2 :+ 1))
    }
    za = (u :- ta) :/ s
    zb = (u :- tb) :/ s
    if (unc) {
        if (d == 0) return(ta*(1 :- normal(za)) + (normal(za) - normal(zb)) :* u + s*(normalden(za) - normalden(zb)) + tb*normal(zb))
        if (d == 1) return(normal(za) - normal(zb))
        return((normalden(za) - normalden(zb)) / s)
    }
    N = normal(za) - normal(zb)
    D = normalden(za) - normalden(zb)
    E = zb :* normalden(zb) - za :* normalden(za)
    if (d == 0) return(u + s*D :/ N)
    if (d == 1) return(1 :+ E :/ N - (D :/ N):^2)
    Ep = (1/s) * (normalden(zb) :* (1 :- zb:^2) - normalden(za) :* (1 :- za:^2))
    return(Ep :/ N - 3*D :* E :/ (s*N:^2) + 2*D:^3 :/ (s*N:^3))
}

// observation-level effect.  kind 1: ME of F at a value of moderator `focal';
// kind 2: interaction of F with moderator `focal'.
// A missing f1/f0/m1/m0 means "use the observed variable".  fx (kind 1,
// continuous F): F fixed at this value instead of its observed values.
// wf=1: chain-rule weights for logged variables (1/F with logf, 1/M with
// a logged focal moderator in kind 2), observation by observation.
real colvector xmf_vec(real rowvector b, real scalar kind, real scalar focal, real scalar f1, real scalar f0,
                      real scalar m1, real scalar m0, real scalar fx, real scalar wf, real scalar st)
{
    external real rowvector xmf_par
    real scalar Fc, Mc, N, flag1, flag0
    real colvector Kc, Fobs, fvec, fv1, fv0, mv1, mv0, u, u1, u0, mo, w, res

    Fc = xmf_par[11]
    Mc = xmf_par[14 + focal]
    Fobs = xmf_Fobs()
    mo   = xmf_mo(focal)
    N  = rows(mo)
    Kc = xmf_Kc(b)
    if (f1 >= .) fv1 = Fobs; else fv1 = J(N, 1, f1)
    if (f0 >= .) fv0 = Fobs; else fv0 = J(N, 1, f0)
    flag1 = (m1 >= .)
    flag0 = (m0 >= .)
    if (flag1) mv1 = mo; else mv1 = J(N, 1, m1)
    if (flag0) mv0 = mo; else mv0 = J(N, 1, m0)
    w = J(N, 1, 1)

    if (kind == 3) return(xmf_H(0, xmf_u(b, fv1, focal, mv1, flag1, st), Kc, b))
    if (kind == 4) return(xmf_H(0, xmf_u(b, fv1, focal, mv1, flag1, st), Kc, b) - xmf_H(0, xmf_u(b, fv0, focal, mv0, flag0, st), Kc, b))
    if (kind == 1) {
        if (Fc) {
            if (fx < .) fvec = J(N, 1, fx); else fvec = Fobs
            u = xmf_u(b, fvec, focal, mv1, flag1, st)
            res = xmf_H(1, u, Kc, b) :* xmf_dv(b, fvec, focal, mv1, flag1, st, 1)
            if (wf & xmf_par[18]) w = w :/ exp(fvec)
            return(res :* w)
        }
        return(xmf_H(0, xmf_u(b, fv1, focal, mv1, flag1, st), Kc, b) - xmf_H(0, xmf_u(b, fv0, focal, mv1, flag1, st), Kc, b))
    }
    if (wf) {
        if (Fc & xmf_par[18]) w = w :/ exp(Fobs)
        if (Mc & xmf_par[18 + focal]) w = w :/ exp(mo)
    }
    if (Fc & Mc) {
        u = xmf_u(b, Fobs, focal, mo, 1, st)
        res = (xmf_H(2, u, Kc, b) :* xmf_dv(b, Fobs, focal, mo, 1, st, 1) :* xmf_dv(b, Fobs, focal, mo, 1, st, 2)
               :+ xmf_H(1, u, Kc, b) * xmf_dfm(b, st, focal))
        return(res :* w)
    }
    if (Fc & !Mc) {
        u1 = xmf_u(b, Fobs, focal, mv1, flag1, st)
        u0 = xmf_u(b, Fobs, focal, mv0, flag0, st)
        res = xmf_H(1, u1, Kc, b) :* xmf_dv(b, Fobs, focal, mv1, flag1, st, 1) - xmf_H(1, u0, Kc, b) :* xmf_dv(b, Fobs, focal, mv0, flag0, st, 1)
        return(res :* w)
    }
    if (!Fc & Mc) {
        u1 = xmf_u(b, fv1, focal, mo, 1, st)
        u0 = xmf_u(b, fv0, focal, mo, 1, st)
        res = xmf_H(1, u1, Kc, b) :* xmf_dv(b, fv1, focal, mo, 1, st, 2) - xmf_H(1, u0, Kc, b) :* xmf_dv(b, fv0, focal, mo, 1, st, 2)
        return(res :* w)
    }
    return(  xmf_H(0, xmf_u(b, fv1, focal, mv1, flag1, st), Kc, b) - xmf_H(0, xmf_u(b, fv1, focal, mv0, flag0, st), Kc, b)
           - xmf_H(0, xmf_u(b, fv0, focal, mv1, flag1, st), Kc, b) + xmf_H(0, xmf_u(b, fv0, focal, mv0, flag0, st), Kc, b))
}

// sample average and delta-method SE of full, structural and net (=full-structural)
void xmf_run(real scalar kind, real scalar focal, real scalar f1, real scalar f0, real scalar m1, real scalar m0,
            real scalar fx, real scalar wf, string scalar outname)
{
    external real rowvector xmf_b, xmf_role
    external real matrix xmf_V, xmf_Glast
    real rowvector b, bp, bm, gf, gs, gn
    real scalar K, k, h, ef, es
    real matrix R

    b = xmf_b
    K = cols(b)
    ef = mean(xmf_vec(b, kind, focal, f1, f0, m1, m0, fx, wf, 0))
    es = mean(xmf_vec(b, kind, focal, f1, f0, m1, m0, fx, wf, 1))
    gf = J(1, K, 0)
    gs = J(1, K, 0)
    for (k = 1; k <= K; k++) {
        if (xmf_role[k] == 4) continue
        if (xmf_V[k,k] <= 0) continue
        h = 6.0555e-06 * sqrt(xmf_V[k,k])
        bp = b; bm = b
        bp[k] = b[k] + h
        bm[k] = b[k] - h
        gf[k] = (mean(xmf_vec(bp, kind, focal, f1, f0, m1, m0, fx, wf, 0)) - mean(xmf_vec(bm, kind, focal, f1, f0, m1, m0, fx, wf, 0))) / (2*h)
        if (xmf_role[k] == 3 & xmf_skip(k, 1, focal)) continue
        gs[k] = (mean(xmf_vec(bp, kind, focal, f1, f0, m1, m0, fx, wf, 1)) - mean(xmf_vec(bm, kind, focal, f1, f0, m1, m0, fx, wf, 1))) / (2*h)
    }
    gn = gf - gs
    R = (ef, sqrt(max((0, gf*xmf_V*gf')))) \ (es, sqrt(max((0, gs*xmf_V*gs')))) \ (ef - es, sqrt(max((0, gn*xmf_V*gn'))))
    st_matrix(outname, R)
    // keep the three gradients (Full, Structural, Net) of this call; xmf_gpush() files them
    xmf_Glast = gf \ gs \ gn
}

// copy the filed gradients and V to Stata matrices (used by over())
void xmf_gexport()
{
    external real matrix xmf_V, xmf_Gme, xmf_Gint, xmf_Gintr, xmf_Ggrid
    if (rows(xmf_Gme)   > 0) st_matrix("__xmf_Gme", xmf_Gme)
    if (rows(xmf_Gint)  > 0) st_matrix("__xmf_Gint", xmf_Gint)
    if (rows(xmf_Gintr) > 0) st_matrix("__xmf_Gintr", xmf_Gintr)
    st_matrix("__xmf_Vexp", xmf_V)
}

// file the gradients of the last xmf_run() call (3 rows: Full, Structural, Net)
// under "me" (marginal effects), "int" (interaction effects) or "intr" (raw scale)
void xmf_gpush(string scalar key)
{
    external real matrix xmf_Glast, xmf_Gme, xmf_Gint, xmf_Gintr, xmf_Ggrid
    if (key == "me") {
        if (rows(xmf_Gme) == 0) xmf_Gme = xmf_Glast
        else                   xmf_Gme = xmf_Gme \ xmf_Glast
    }
    else if (key == "int") {
        if (rows(xmf_Gint) == 0) xmf_Gint = xmf_Glast
        else                    xmf_Gint = xmf_Gint \ xmf_Glast
    }
    else if (key == "intr") {
        if (rows(xmf_Gintr) == 0) xmf_Gintr = xmf_Glast
        else                     xmf_Gintr = xmf_Gintr \ xmf_Glast
    }
    else if (key == "grid") {
        if (rows(xmf_Ggrid) == 0) xmf_Ggrid = xmf_Glast
        else                     xmf_Ggrid = xmf_Ggrid \ xmf_Glast
    }
}

// variance of the difference between two filed grid-cell effects (rows ra and rb of the stacked gradients)
void xmf_gdiff(real scalar ra, real scalar rb, string scalar nm)
{
    external real matrix xmf_V, xmf_Ggrid
    real rowvector d
    d = xmf_Ggrid[ra,] - xmf_Ggrid[rb,]
    st_matrix(nm, d * xmf_V * d')
}

// covariance matrix G*V*G' of the effects filed under keys (a list such as "me int",
// stacked in that order); stored in the Stata matrix nm; returns the number of rows
real scalar xmf_gcov(string scalar keys, string scalar nm)
{
    external real matrix xmf_V, xmf_Gme, xmf_Gint, xmf_Gintr, xmf_Ggrid
    real matrix G, C
    string rowvector kk
    real scalar i
    G = J(0,0,.)
    kk = tokens(keys)
    for (i = 1; i <= cols(kk); i++) {
        if (kk[i] == "me" & rows(xmf_Gme) > 0) {
            if (rows(G) == 0) G = xmf_Gme
            else              G = G \ xmf_Gme
        }
        if (kk[i] == "int" & rows(xmf_Gint) > 0) {
            if (rows(G) == 0) G = xmf_Gint
            else              G = G \ xmf_Gint
        }
        if (kk[i] == "intr" & rows(xmf_Gintr) > 0) {
            if (rows(G) == 0) G = xmf_Gintr
            else              G = G \ xmf_Gintr
        }
    }
    if (rows(G) == 0) return(0)
    C = G * xmf_V * G'
    C = (C + C') / 2
    st_matrix(nm, C)
    return(rows(G))
}

// observation-level total / structural / secondary into existing Stata variables
void xmf_gen(real scalar kind, real scalar focal, real scalar f1, real scalar f0, real scalar m1, real scalar m0,
            real scalar fx, real scalar wf, string scalar vtot, string scalar vstr, string scalar vsec)
{
    external real rowvector xmf_b
    external real colvector xmf_rows
    real colvector vt, vs
    vt = xmf_vec(xmf_b, kind, focal, f1, f0, m1, m0, fx, wf, 0)
    vs = xmf_vec(xmf_b, kind, focal, f1, f0, m1, m0, fx, wf, 1)
    st_store(xmf_rows, vtot, vt)
    st_store(xmf_rows, vstr, vs)
    st_store(xmf_rows, vsec, vt - vs)
}

// observation-level estimate, SE and CI bounds of (full, structural, net) into
// 12 existing variables (est se lb ub for each of the three effects)
void xmf_save(real scalar kind, real scalar focal, real scalar f1, real scalar f0, real scalar m1, real scalar m0,
             real scalar fx, real scalar wf, real scalar zc, string scalar vnames)
{
    external real rowvector xmf_b, xmf_role
    external real matrix xmf_V
    external real colvector xmf_rows
    string rowvector vn
    real rowvector b, bp, bm
    real matrix Gf, Gs, Gn
    real colvector vf, vs
    real scalar K, N, k, h

    vn = tokens(vnames)
    b = xmf_b
    K = cols(b)
    vf = xmf_vec(b, kind, focal, f1, f0, m1, m0, fx, wf, 0)
    vs = xmf_vec(b, kind, focal, f1, f0, m1, m0, fx, wf, 1)
    N = rows(vf)
    Gf = J(N, K, 0)
    Gs = J(N, K, 0)
    for (k = 1; k <= K; k++) {
        if (xmf_role[k] == 4) continue
        if (xmf_V[k,k] <= 0) continue
        h = 6.0555e-06 * sqrt(xmf_V[k,k])
        bp = b; bm = b
        bp[k] = b[k] + h
        bm[k] = b[k] - h
        Gf[., k] = (xmf_vec(bp, kind, focal, f1, f0, m1, m0, fx, wf, 0) - xmf_vec(bm, kind, focal, f1, f0, m1, m0, fx, wf, 0)) / (2*h)
        if (xmf_role[k] == 3 & xmf_skip(k, 1, focal)) continue
        Gs[., k] = (xmf_vec(bp, kind, focal, f1, f0, m1, m0, fx, wf, 1) - xmf_vec(bm, kind, focal, f1, f0, m1, m0, fx, wf, 1)) / (2*h)
    }
    Gn = Gf - Gs
    xmf_sv(vn, 1, vf, Gf, zc)
    xmf_sv(vn, 2, vs, Gs, zc)
    xmf_sv(vn, 3, vf - vs, Gn, zc)
}

// store est se lb ub for effect number e (1..3) from its observation-level
// estimate and gradient matrix
void xmf_sv(string rowvector vn, real scalar e, real colvector est, real matrix G, real scalar zc)
{
    external real matrix xmf_V
    external real colvector xmf_rows
    real colvector se
    se = sqrt(rowsum((G * xmf_V) :* G))
    st_store(xmf_rows, vn[4*(e-1)+1], est)
    st_store(xmf_rows, vn[4*(e-1)+2], se)
    st_store(xmf_rows, vn[4*(e-1)+3], est - zc*se)
    st_store(xmf_rows, vn[4*(e-1)+4], est + zc*se)
}

// fitted G at the observed values (never the held ones)
void xmf_yhat(string scalar vname)
{
    external real rowvector xmf_b
    external real colvector xmf_rows
    external real scalar xmf_nohold
    real colvector Fo, u, y, m0
    real scalar N
    xmf_nohold = 1
    Fo = xmf_Fobs()
    N = rows(Fo)
    m0 = J(N, 1, 0)
    u = xmf_u(xmf_b, Fo, 0, m0, 0, 0)
    y = xmf_H(0, u, xmf_Kc(xmf_b), xmf_b)
    xmf_nohold = 0
    st_store(xmf_rows, vname, y)
}
end
