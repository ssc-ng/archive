*! _xtpsvarcsd_s4 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_s4, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=1) [if] [in] [, Lags(integer 1) TREND noCONStant DI(string) SI(string) CSH(string) ///
        HYPer(numlist min=10 max=10) PREset(string) DRaws(integer 5000) BUrn(integer 2500) THIN(integer 5) ///
        STep(integer 10) SHOCKUnit(string) noSTANDardize SAMPler(string) Level(real 68) SEED(string) ///
        IRFtable noTABle noDOTS IRFSAVing(string asis)]
    _xtpsvarcsd_tools load bayes
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = cond("`constant'" != "", 0, cond("`trend'" != "", 2, 1))
    local mm off search on
    foreach o in di si csh {
        local `o' = lower("``o''")
        if ("``o''" == "") local `o' search
        local m_`o' : list posof "``o''" in mm
        if (`m_`o'' == 0) {
            di as err "`o'() must be search, off (no restriction) or on (restriction imposed)"
            exit 198
        }
        local --m_`o'
    }
    local preset = lower("`preset'")
    if ("`preset'" == "") local preset empirical
    if ("`hyper'" == "") {
        if ("`preset'" == "empirical") local hyper 1e-6 1e-5 1e-5 10 60 10 1 4 .01 .01
        else if ("`preset'" == "montecarlo") local hyper 1e-6 1e-4 1e-5 50 60 25 1 4 .01 .01
        else {
            di as err "preset() must be empirical or montecarlo"
            exit 198
        }
    }
    local sampler = lower("`sampler'")
    if ("`sampler'" == "") local sampler exact
    if (!inlist("`sampler'", "exact", "paper")) {
        di as err "sampler() must be exact or paper"
        exit 198
    }
    if (`draws' < 10 | `burn' < 0 | `thin' < 1 | floor(`draws' / `thin') < 10) {
        di as err "draws()/thin() must leave at least 10 draws"
        exit 198
    }
    _xtpsvarcsd_tools shk "`shockunit'" `iv' `touse'
    local shk = r(shk)
    if ("`seed'" != "") set seed `seed'
    tempname hy
    mata: st_matrix("`hy'", strtoreal(tokens("`hyper'")))
    if ("`dots'" == "") di as txt "Gibbs sampler (" as res `burn' as txt " + " as res `draws' as txt " draws)"
    tsrevar `varlist'
    mata: _xpsv_s4_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `det', `m_di', `m_si', `m_csh', st_matrix("`hy'"), `draws', `burn', `thin', `step', 1, `="`standardize'" == ""', `="`sampler'" == "paper"', `level', `shk', `="`dots'" == ""')
    tempname PD PC PS A AS SG CH DG ids IRF
    matrix `PD' = r(pDI)
    matrix `PC' = r(pCSH)
    matrix `PS' = r(pSI)
    matrix `A' = r(A)
    matrix `AS' = r(Asd)
    matrix `SG' = r(Sigma)
    matrix `CH' = r(chain)
    matrix `DG' = r(diag)
    matrix `ids' = r(ids)
    foreach s in dic pd dbar maxroot N_g T kept irfdraws {
        local `s' = r(`s')
    }
    _xtpsvarcsd_tools unames `varlist', ids(`ids') ivar(`iv')
    local nm `"`r(names)'"'
    local units `"`r(units)'"'
    local G : word count `varlist'
    local d1 : di %12.2f `dic'
    local d2 : di %9.2f `pd'
    local d3 : di %6.3f `maxroot'
    _xtpsvarcsd_tools head, title("Panel VAR with stochastic search specification selection") cite("Koop and Korobilis (2016)") ///
        left("Units=`N_g'" "Periods used=`T'" "Variables per unit=`G'" "Lags=`lags'") ///
        right("DIC=`=strtrim("`d1'")'" "Effective params.=`=strtrim("`d2'")'" "Max root=`=strtrim("`d3'")'" "Draws kept=`kept'")
    if ("`table'" == "") {
        di
        di as txt "{bf:Posterior probability that a restriction holds}"
        if (`m_di' > 0) {
            di
            di as txt "No dynamic interdependency: lags of the {it:column} unit do not enter the {it:row} unit"
            mata: _xpsv_sqtab("`PD'", `"`units'"', `"`units'"', "Unit", "%5.2f")
        }
        if (`m_csh' > 0) {
            di
            di as txt "Cross-section homogeneity: same own-lag coefficients in the two units"
            mata: _xpsv_sqtab("`PC'", `"`units'"', `"`units'"', "Unit", "%5.2f")
        }
        if (`m_si' > 0) {
            di
            di as txt "No static interdependency: no contemporaneous error link between the two units"
            mata: _xpsv_sqtab("`PS'", `"`units'"', `"`units'"', "Unit", "%5.2f")
        }
        di as txt "Values above 0.50 favour the restriction."
        di as txt "Deviance chain: 10th autocorrelation " as res %6.3f `DG'[1, 1] as txt ", Geweke z " as res %6.2f `DG'[1, 2]
    }
    _xtpsvarcsd_tools bigirf `IRF', names(`nm') step(`step') level(`level') `irftable' saving(`irfsaving') ivar(`iv')
    local kept_irf = r(kept)
    local rn
    forvalues h = 1/`lags' {
        local L = cond(`h' == 1, "L", "L`h'")
        foreach e of local nm {
            local rn `rn' `L':`e'
        }
    }
    local rn : subinstr local rn ":" "_", all
    local n2 : subinstr local nm ":" "_", all
    foreach m in A AS {
        capture matrix rownames ``m'' = `n2'
        capture matrix colnames ``m'' = `rn'
    }
    capture matrix rownames `SG' = `n2'
    capture matrix colnames `SG' = `n2'
    foreach m in PD PC PS {
        capture matrix rownames ``m'' = `units'
        capture matrix colnames ``m'' = `units'
    }
    matrix colnames `CH' = deviance n_DI n_CSH n_SI
    ereturn post, esample(`touse')
    if (`kept_irf') ereturn matrix irf = `IRF'
    ereturn matrix p_di = `PD'
    ereturn matrix p_csh = `PC'
    ereturn matrix p_si = `PS'
    ereturn matrix A = `A'
    ereturn matrix A_sd = `AS'
    ereturn matrix Sigma = `SG'
    ereturn matrix chain = `CH'
    ereturn matrix diag = `DG'
    ereturn matrix ids = `ids'
    foreach s in dic pd dbar maxroot N_g T {
        ereturn scalar `s' = ``s''
    }
    ereturn scalar lags = `lags'
    ereturn scalar step = `step'
    ereturn scalar level = `level'
    ereturn scalar draws = `kept'
    ereturn scalar shk = `shk'
    ereturn local search "di(`di') csh(`csh') si(`si')"
    ereturn local sampler "`sampler'"
    ereturn local shocknames `"`nm'"'
    ereturn local respnames `"`nm'"'
    ereturn local units `"`units'"'
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local title "Stochastic search specification selection (Koop and Korobilis 2016)"
    ereturn local subcmd "s4"
    ereturn local cmd "xtpsvarcsd"
end
