*! version 1.0.0 29dec2026 Chenzhao Li
program define estsamp, rclass sortpreserve
    version 16.0
    // estimates restore can move the _est_* sample markers to the end.
    if c(k) > 0 unab original : _all
    tempname saved
    _estimates hold `saved', restore nullok
    capture noisily _estsamp_run `0'
    local rc = _rc
    _estimates unhold `saved'
    if "`original'"!="" {
        unab current : _all
        local current : list current & original
        if "`current'"!="`original'" quietly order `original'
    }
    if `rc' exit `rc'
    return add
end

program define _estsamp_run, rclass
    version 16.0
    syntax [namelist] [if] [in], [FLags(varlist numeric) ///
        COMmon(name) GENerate(name) PAirs(string) PANel(varname) ///
        CAUse BALance(varlist numeric) CLuster(varname) Detail]
    if ("`namelist'"=="")==("`flags'"=="") {
        di as err "Specify either stored estimates or flags()."
        exit 198
    }
    // One membership vector per sample, always zero outside the audit scope.
    local mode estimates
    if "`flags'"!="" local mode flags
    if ("`mode'"=="flags" & "`cause'"!="") | ///
        ("`mode'"=="estimates" & "`if'`in'"!="") {
        di as err "cause requires estimates. if/in require flags()."
        exit 198
    }
    local models `namelist'`flags'
    local K : word count `models'
    if `K'<2 {
        di as err "At least two samples required."
        exit 198
    }
    if `K'>2 & "`generate'"!="" {
        di as err "generate() requires two samples. Use common() instead."
        exit 198
    }
    if !inlist("`pairs'","","all") exit 198
    foreach v in `common' `generate' {
        confirm new variable `v'
    }
    if "`common'"!="" & "`common'"=="`generate'" exit 110
    marksample use, novarlist
    quietly count if `use'
    local N = r(N)
    if !`N' error 2000
    if "`cluster'"=="" local cluster `panel'
    foreach v in `panel' `cluster' {
        quietly count if `use' & missing(`v')
        if r(N) {
            di as err "Missing identifier `v' in audit scope."
            exit 459
        }
    }
    tempvar total tag anyid
    tempname S T C U J H B
    matrix `S'=J(`K',1+("`panel'"!=""),.)
    matrix `C'=J(`K',`K',.)
    matrix `U'=`C'
    matrix `J'=`C'
    matrix `T'=J(`K'-1,8+3*("`panel'"!=""),.)
    quietly gen long `total'=0 if `use'
    local i 0
    foreach m of local models {
        local ++i
        tempvar s`i'
        if "`mode'"=="flags" {
            quietly count if `use' & !inlist(`m',0,1)
            if r(N) {
                di as err "`m' must contain only 0 and 1 in scope."
                exit 459
            }
            quietly gen byte `s`i''=`use' & `m'==1
        }
        else {
            capture quietly estimates restore `m'
            if _rc {
                di as err "Stored estimates `m' not found."
                exit 111
            }
            quietly gen byte `s`i''=e(sample)
            quietly count if `s`i''
            local check=r(N)
            if "`e(wtype)'"=="fweight" {
                tempvar fw
                capture quietly gen double `fw' `e(wexp)' if `s`i''
                if _rc {
                    di as err "`m': cannot evaluate stored frequency weights. Check the estimation data."
                    exit 459
                }
                quietly summarize `fw', meanonly
                if r(N)!=`check' | r(min)<0 local check=.
                else local check=r(sum)
            }
            if missing(`check',e(N)) | `check'!=e(N) {
                di as err "`m': e(sample) disagrees with e(N). Data may have changed since estimation."
                exit 459
            }
            if "`cause'"!="" {
                _estsamp_terms
                local terms`i' `r(terms)'
                local fe`i' `r(fe)'
            }
        }
        quietly replace `total'=`total'+`s`i'' if `use'
        quietly count if `s`i''
        matrix `S'[`i',1]=r(N)
    }
    quietly count if `total'==`K'
    local both=r(N)
    quietly count if `use' & `total'>0
    local union=r(N)
    local share=100*`both'/`union'
    local ids .
    local cid .
    local cols N
    local tc N_from N_to Net_diff Exited Entered Turnover Common Jaccard_pct
    if "`panel'"!="" {
        local cols N Entities
        local tc `tc' ID_exit ID_enter ID_common
        quietly egen byte `tag'=tag(`panel') if `use'
        quietly count if `tag'==1
        local ids=r(N)
        quietly gen byte `anyid'=`use'
        forvalues i=1/`K' {
            tempvar g`i'
            quietly egen byte `g`i''=max(`s`i''), by(`panel')
            quietly replace `anyid'=`anyid' & `g`i''
            quietly count if `tag'==1 & `g`i''
            matrix `S'[`i',2]=r(N)
        }
        quietly count if `tag'==1 & `anyid'
        local cid=r(N)
    }
    forvalues i=1/`K' {
        forvalues j=`i'/`K' {
            quietly count if `s`i'' & `s`j''
            local c=r(N)
            local a=`S'[`i',1]
            local b=`S'[`j',1]
            local u=`a'+`b'-2*`c'
            local pct=100*`c'/(`u'+`c')
            foreach h in C U J {
                if "`h'"=="C" local val `c'
                if "`h'"=="U" local val `u'
                if "`h'"=="J" local val `pct'
                matrix ``h''[`i',`j']=`val'
                matrix ``h''[`j',`i']=`val'
            }
            if `j'!=`i'+1 continue
            local rows `rows' m`i'_to_m`j'
            matrix `T'[`i',1]=(`a',`b',`b'-`a',`a'-`c',`b'-`c',`u',`c',`pct')
            if "`panel'"!="" {
                quietly count if `tag'==1 & `g`i'' & `g`j''
                local n=r(N)
                matrix `T'[`i',9]=(`S'[`i',2]-`n',`S'[`j',2]-`n',`n')
            }
        }
    }
    matrix rownames `S'=`models'
    matrix colnames `S'=`cols'
    matrix rownames `T'=`rows'
    matrix colnames `T'=`tc'
    foreach h in C U J {
        matrix rownames ``h''=`models'
        matrix colnames ``h''=`models'
    }
    matlist `S', format(%10.0f) twidth(32) title("Estimation samples (rows)")
    di as txt "All-model common N = " as res `both' as txt "   Share of union (%) = " as res %7.2f `share'
    if "`detail'"!="" di as txt "Audit scope = " as res `N' as txt "   Union = " as res `union'
    if "`panel'"!="" di as txt "Common entities = " as res `cid'
    local last=`K'-1
    forvalues i=1/`last' {
        local j=`i'+1
        local from : word `i' of `models'
        local to : word `j' of `models'
        di as txt "m`i'_to_m`j'   `from' -> `to'"
    }
    tempname view
    matrix `view'=`T'[1...,1..8]
    matlist `view', format(%12.0g) title("Adjacent transitions (net = to - from, turnover = exited + entered)")
    if "`panel'"!="" {
        matrix `view'=`T'[1...,9..11]
        matlist `view', title("Entity transitions")
    }
    if "`pairs'"!="" {
        matlist `C', title("Pairwise common rows")
        matlist `U', title("Turnover")
        matlist `J', title("Jaccard (%)") format(%9.3f)
    }
    if "`balance'"!="" {
        local method Welch
        if "`cluster'"!="" local method Clustered
        di as txt "Balance: `method' p   Diff = group - common"
        if "`cluster'"!="" di as txt "Cluster: `cluster'"
    }
    forvalues i=1/`last' {
        local j=`i'+1
        foreach direction in exit enter {
            local x=cond("`direction'"=="exit",`i',`j')
            local y=`i'+`j'-`x'
            local row m`i'_`direction'
            if "`cause'"!="" {
                di as txt "m`i' -> m`j'   `direction'   target m`y'"
                _estsamp_cause `s`x'' `s`y'', terms("`terms`y''") fe("`fe`y''") `detail'
                matrix `H'=nullmat(`H') \ r(counts)
                local hr `hr' `row'
            }
            if "`balance'"!="" {
                quietly count if `s`x'' & !`s`y''
                if "`direction'"=="enter" & r(N)<2 continue
                foreach v of local balance {
                    _estsamp_balance `v' `s`x'' `s`y'' `cluster'
                    matrix `B'=nullmat(`B') \ r(stats)
                    local br `br' `row':`v'
                }
            }
        }
    }
    if "`cause'"!="" {
        matrix rownames `H'=`hr'
        matrix colnames `H'=Total Missing Sole Multi Nonmissing FE_singleton Other
        matlist `H', title("Attribution by transition and direction") format(%12.0f)
        return matrix causes=`H'
    }
    if "`balance'"!="" {
        matrix rownames `B'=`br'
        matrix colnames `B'=N_common N_group Mean_common Mean_group Diff SMD p
        matlist `B', format(%12.5g) twidth(32) title("`method' p")
        return matrix balance=`B'
    }
    foreach opt in common generate {
        local v ``opt''
        if "`v'"=="" continue
        tempvar out
        local lab `v'
        local k 0
        capture quietly label list `lab'
        while !_rc {
            local ++k
            local lab _estsamp`k'
            capture quietly label list `lab'
        }
        if "`opt'"=="common" {
            quietly gen byte `out'=`total'==`K' if `use'
            label define `lab' 0 "Not common" 1 "Common"
        }
        else {
            quietly gen byte `out'=`s1'+2*`s2' if `use'
            label define `lab' 0 "Neither" 1 "Only 1" 2 "Only 2" 3 "Both"
        }
        label values `out' `lab'
        rename `out' `v'
    }
    return scalar K=`K'
    return scalar N_all=`N'
    return scalar N_common=`both'
    return scalar N_union=`union'
    return scalar share_common=`share'
    return scalar N_id_all=`ids'
    return scalar N_id_common=`cid'
    if `K'==2 {
        local col 0
        foreach key in n_1 n_2 net_diff only_1 only_2 diff_total both jaccard_pct {
            local ++col
            return scalar `key'=`T'[1,`col']
        }
        return scalar neither=`N'-`union'
    }
    return local models "`models'"
    return local mode "`mode'"
    return local common_var "`common'"
    return local panelvar "`panel'"
    return local clustervar "`cluster'"
    return matrix summary=`S'
    return matrix transitions=`T'
    return matrix common=`C'
    return matrix turnover=`U'
    return matrix jaccard=`J'
end

program define _estsamp_terms, rclass
    version 16.0
    // Parse expanded coefficient components with Stata's factor/TS parser.
    local names : colnames e(b)
    local abs `e(absvars)' `e(absvar)'
    if "`abs'"=="" local abs `e(extended_absvars)'
    if "`e(cmd)'"=="xtreg" & "`e(model)'"=="fe" local abs `abs' `e(ivar)'
    foreach dim of local abs {
        local parts : subinstr local dim "#" " ", all
        local key
        foreach part of local parts {
            if substr("`part'",1,2)=="c." continue
            local base=substr("`part'",strrpos("`part'",".")+1,.)
            capture confirm variable `base', exact
            if !_rc local key `key' `base'
        }
        local key : list retokenize key
        if "`key'"!="" {
            local dim : subinstr local key " " "#", all
            local fe `fe' `dim'
        }
    }
    local raw `e(depvar)' `names' `abs' `e(extended_absvars)' `e(clustvar)' `e(instd)' `e(insts)' `e(ivar)' `e(tvar)'
    local raw : subinstr local raw "#" " ", all
    local raw : list uniq raw
    foreach part of local raw {
        if "`part'"=="_cons" continue
        capture _ms_parse_parts `part'
        if _rc continue
        local v `r(name)'
        local op `r(ts_op)'
        if "`v'"=="" continue
        capture confirm variable `v', exact
        if _rc continue
        if "`op'"!="" local v `op'.`v'
        local terms `terms' `v'
    }
    local w `e(wexp)'
    while ustrregexm("`w'","[\p{L}_][\p{L}0-9_]*") {
        local v=ustrregexs(0)
        local w=ustrregexrf("`w'","[\p{L}_][\p{L}0-9_]*"," ")
        capture confirm variable `v', exact
        if !_rc local terms `terms' `v'
    }
    local terms : list uniq terms
    local fe : list uniq fe
    return local terms "`terms'"
    return local fe "`fe'"
end

program define _estsamp_cause, rclass sortpreserve
    version 16.0
    syntax varlist(min=2 max=2), [TERMS(string) FE(string) Detail]
    gettoken a b : varlist
    tempvar lost nm risk single
    quietly gen byte `lost'=`a' & !`b'
    quietly count if `lost'
    local total=r(N)
    quietly gen long `nm'=0
    foreach v of local terms {
        quietly replace `nm'=`nm'+missing(`v') if `lost'
    }
    local sole 0
    di as txt "  Variable" _col(38) "Marginal      Sole"
    foreach v of local terms {
        quietly count if `lost' & missing(`v')
        local mar=r(N)
        quietly count if `nm'==1 & missing(`v')
        local sole=`sole'+r(N)
        if `mar' | "`detail'"!="" di as txt "  `v'" _col(37) as res %9.0f `mar' %10.0f r(N)
    }
    quietly count if `nm'>0
    local miss=r(N)
    quietly count if `nm'>1
    local multi=r(N)
    // Keep target members fixed while peeling complete candidate singletons.
    quietly gen byte `risk'=`b' | (`lost' & !`nm')
    quietly gen byte `single'=0
    if "`fe'"!="" {
        local changed 1
        while `changed' {
            local changed 0
            foreach dim of local fe {
                local key : subinstr local dim "#" " ", all
                tempvar size
                quietly egen long `size'=total(`risk'), by(`key')
                quietly count if `risk' & `lost' & `size'==1
                local changed=`changed'+r(N)
                quietly replace `single'=1 if `risk' & `lost' & `size'==1
                quietly replace `risk'=0 if `single'
                drop `size'
            }
        }
    }
    quietly count if `single'
    local sing=r(N)
    quietly count if `lost' & `risk'
    local other=r(N)
    local non=`total'-`miss'
    if `miss'!=`sole'+`multi' | `non'!=`sing'+`other' error 9
    di as txt "  Verified: total = sole + multi + FE singleton + other" ///
        as res "   `total' = `sole' + `multi' + `sing' + `other'"
    tempname out
    matrix `out'=(`total',`miss',`sole',`multi',`non',`sing',`other')
    return matrix counts=`out'
end

program define _estsamp_balance, rclass
    version 16.0
    args v a b cl
    tempvar ind
    quietly gen byte `ind'=!`b' if `a'
    forvalues i=0/1 {
        quietly summarize `v' if `ind'==`i'
        local n`i'=r(N)
        local m`i'=r(mean)
        local v`i'=r(Var)
    }
    local d=`m1'-`m0'
    local smd .
    local p .
    if min(`n0',`n1')>=2 & min(`v0',`v1')>0 {
        local smd=`d'/sqrt((`v0'+`v1')/2)
        if "`cl'"=="" {
            local u=`v0'/`n0'
            local w=`v1'/`n1'
            local df=(`u'+`w')^2/(`u'^2/(`n0'-1)+`w'^2/(`n1'-1))
            local p=2*ttail(`df',abs(`d')/sqrt(`u'+`w'))
        }
        else {
            capture quietly regress `v' `ind' if `a', vce(cluster `cl')
            if !_rc {
                if e(N_clust)>1 & _se[`ind']>0 local p=2*ttail(e(df_r),abs(_b[`ind']/_se[`ind']))
            }
        }
    }
    tempname out
    matrix `out'=(`n0',`n1',`m0',`m1',`d',`smd',`p')
    return matrix stats=`out'
end
