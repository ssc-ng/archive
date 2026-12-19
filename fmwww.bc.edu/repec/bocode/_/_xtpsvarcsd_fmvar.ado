*! _xtpsvarcsd_fmvar 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_fmvar, eclass sortpreserve
    version 14.0
    syntax varlist(numeric ts min=1) [if] [in] [, Lags(integer 1) Method(string) ///
        FACtors(string) KMAX(integer 5) KERNel(string) BWidth(real 5) TREND noCONStant ///
        STep(integer 10) Level(cilevel) UNITs IRFtable noTABle]
    _xtpsvarcsd_tools load
    _xtpsvarcsd_tools init
    local iv "`r(ivar)'"
    local tv "`r(tvar)'"
    local dl = r(delta)
    marksample touse
    local det = cond("`constant'" != "", 0, cond("`trend'" != "", 2, 1))
    if ("`method'" == "") local method fm
    local method = lower("`method'")
    local meth 0
    if ("`method'" == "ols") local meth 1
    if ("`method'" == "fm") local meth 2
    if ("`method'" == "ufm") local meth 3
    if ("`method'" == "aug") local meth 4
    if (`meth' == 0) {
        di as err "method() must be fm, ufm, aug or ols"
        exit 198
    }
    if ("`kernel'" == "") local kernel parzen
    local kernel = lower("`kernel'")
    if (!inlist("`kernel'", "parzen", "bartlett", "qs")) {
        di as err "kernel() must be parzen, bartlett or qs"
        exit 198
    }
    if (`lags' < 1 | `bwidth' <= 0 | `step' < 1) {
        di as err "lags(), bwidth() and step() must be positive"
        exit 198
    }
    if ("`factors'" == "") local factors ic2
    _xtpsvarcsd_tools kf `factors'
    local kf = r(kf)
    tsrevar `varlist'
    mata: _xpsv_huang_st("`r(varlist)'", "`iv'", "`tv'", "`touse'", `dl', `lags', `det', "`kernel'", `bwidth', `meth', `kf', `kmax', `step')
    tempname b V C I K R BU SU AU SG LB F L RT EV
    foreach m in b V {
        matrix ``m'' = r(`m')
    }
    matrix `BU' = r(bunits)
    matrix `SU' = r(seunits)
    matrix `AU' = r(Aunits)
    matrix `SG' = r(Sunits)
    matrix `C' = r(cd)
    matrix `I' = r(ic)
    matrix `K' = r(khat)
    matrix `R' = r(irf)
    matrix `RT' = r(roots)
    matrix `EV' = r(evshare)
    local k = r(k)
    if (`k' > 0) {
        matrix `F' = r(factors)
        matrix `L' = r(loadings)
    }
    local N = r(N_g)
    local T = r(T)
    local Te = r(Teff)
    local m : word count `varlist'
    _xtpsvarcsd_tools names `varlist', lags(1)
    local eqs "`r(eqs)'"
    local xl "`r(xn)'"
    local xn
    if (`lags' > 1) {
        _xtpsvarcsd_tools names `varlist', lags(`=`lags' - 1') diff
        local xn "`r(xn)'"
    }
    local xn `xn' `xl'
    local cn
    local ceq
    foreach e of local eqs {
        foreach x of local xn {
            local cn `cn' `x'
            local ceq `ceq' `e'
        }
    }
    matrix colnames `b' = `cn'
    matrix coleq `b' = `ceq'
    matrix colnames `V' = `cn'
    matrix coleq `V' = `ceq'
    matrix rownames `V' = `cn'
    matrix roweq `V' = `ceq'
    * display
    local mt : word `meth' of "OLS" "fully modified (FM)" "updated fully modified (UFM)" "factor-augmented FM (AUG)"
    _xtpsvarcsd_tools head, title("Panel VAR with a factor error structure") cite("Huang (2008)") ///
        sub("Mean-group estimates, method: `mt'") ///
        left("Units=`N'" "Periods=`T'" "Periods used=`Te'" "Lags=`lags'") ///
        right("Common factors=`k'" "Selected by=`factors'" "Kernel=`kernel'" "Bandwidth=`bwidth'")
    tempname B S P
    local nx : word count `xn'
    mata: _xpsv_split("`b'", "`V'", "`B'", "`S'", "`P'", `nx')
    if ("`table'" == "") {
        di
        di as txt "{bf:VAR coefficients, mean over units}"
        mata: _xpsv_eqtab("`B'", "`S'", "`P'", "`eqs'", "`xn'", "Regressor", 4)
        _xtpsvarcsd_tools note Equations in columns, mean-group standard errors in parentheses. LD. and L2D. rows: short-run coefficients J; L. rows: levels coefficients A.
        di as txt "* p<0.10, ** p<0.05, *** p<0.01"
    }
    if ("`units'" != "") {
        di
        di as txt "{bf:Unit estimates, elements of [J, A] equation by equation}"
        matlist `BU', names(columns) format(%8.4f)
    }
    tempname CC
    matrix `CC' = J(`m', 8, .)
    forvalues j = 1/`m' {
        matrix `CC'[`j', 1] = `C'[`j', 1]
        matrix `CC'[`j', 2] = `C'[`j', 2]
        matrix `CC'[`j', 4] = `C'[`j', 3]
        matrix `CC'[`j', 5] = `C'[`j', 4]
        matrix `CC'[`j', 6] = `C'[`j', 5]
        matrix `CC'[`j', 8] = `C'[`j', 6]
    }
    _xtpsvarcsd_tools cdtab `CC', eqs(`eqs') head1("composite error x") head2("after `k' factor(s)")
    * responses: key est lo hi se median q25 q75
    tempname IRF
    local z = invnormal(1 - (100 - `level') / 200)
    mata: st_matrix("`IRF'", (st_matrix("`R'")[., 1..4], st_matrix("`R'")[., 4] - `z' * st_matrix("`R'")[., 5], st_matrix("`R'")[., 4] + `z' * st_matrix("`R'")[., 5], st_matrix("`R'")[., 5..8]))
    matrix colnames `IRF' = shock response step est lo hi se median q25 q75
    if ("`irftable'" != "") {
        _xtpsvarcsd_tools steps `step'
        mata: _xpsv_irftab("`IRF'", "`eqs'", "`eqs'", strtoreal(tokens("`r(steps)'")), 4, 1)
    }
    matrix colnames `BU' = unit `cn'
    matrix coleq `BU' = _ `ceq'
    matrix colnames `SU' = unit `cn'
    matrix coleq `SU' = _ `ceq'
    matrix colnames `CC' = cd p rho absrho cd_e p_e rho_e absrho_e
    matrix rownames `CC' = `eqs'
    matrix colnames `I' = k PCp1 PCp2 PCp3 ICp1 ICp2 ICp3
    matrix colnames `K' = PCp1 PCp2 PCp3 ICp1 ICp2 ICp3
    matrix colnames `RT' = unit maxroot iterations
    qui count if `touse'
    ereturn post `b' `V', esample(`touse') obs(`r(N)')
    ereturn matrix irf = `IRF'
    ereturn matrix cd = `CC'
    ereturn matrix ic = `I'
    ereturn matrix khat = `K'
    ereturn matrix evshare = `EV'
    ereturn matrix b_units = `BU'
    ereturn matrix se_units = `SU'
    ereturn matrix A_units = `AU'
    ereturn matrix Sigma_units = `SG'
    ereturn matrix roots = `RT'
    if (`k' > 0) {
        ereturn matrix factors = `F'
        ereturn matrix loadings = `L'
    }
    ereturn scalar N_g = `N'
    ereturn scalar T = `T'
    ereturn scalar k_factors = `k'
    ereturn scalar lags = `lags'
    ereturn scalar step = `step'
    ereturn scalar level = `level'
    ereturn scalar bwidth = `bwidth'
    ereturn local kernel "`kernel'"
    ereturn local method "`method'"
    ereturn local shocknames "`eqs'"
    ereturn local respnames "`eqs'"
    ereturn local varlist "`varlist'"
    ereturn local ivar "`iv'"
    ereturn local tvar "`tv'"
    ereturn local vcetype "Mean group"
    ereturn local title "Panel VAR with a factor error structure (Huang 2008)"
    ereturn local subcmd "fmvar"
    ereturn local cmd "xtpsvarcsd"
end
