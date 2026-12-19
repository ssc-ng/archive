*! _xtpsvarcsd_table 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
program define _xtpsvarcsd_table
    version 14.0
    syntax [anything(name=type)] [using/] [, STEPs(numlist integer >=0 sort) SHocks(string) RESPonses(string) ///
        TItle(string) REPLACE]
    if ("`e(cmd)'" != "xtpsvarcsd") {
        di as err "run an estimation subcommand of {bf:xtpsvarcsd} first"
        exit 301
    }
    _xtpsvarcsd_tools load
    local type = lower("`type'")
    if ("`type'" == "") local type irf
    if (!inlist("`type'", "irf", "coef", "fevd")) {
        di as err "the table types are irf, coef and fevd"
        exit 198
    }
    if (`"`using'"' != "" & "`replace'" == "") confirm new file `"`using'"'
    tempname M S P
    local sn `"`e(shocknames)'"'
    local rn `"`e(respnames)'"'
    if ("`type'" == "coef") {
        capture confirm matrix e(b)
        if (_rc) {
            di as err "{bf:xtpsvarcsd `e(subcmd)'} leaves no e(b)"
            exit 111
        }
        tempname b V
        matrix `b' = e(b)
        matrix `V' = e(V)
        local K : word count `rn'
        local n = colsof(`b') / `K'
        local cn : colnames `b'
        forvalues i = 1/`n' {
            local xn `xn' `: word `i' of `cn''
        }
        mata: _xpsv_split("`b'", "`V'", "`M'", "`S'", "`P'", `n')
        if (inlist("`e(subcmd)'", "hbayes")) mata: st_matrix("`P'", J(`K', `n', .))
        mata: _xpsv_eqtab("`M'", "`S'", "`P'", "`rn'", "`xn'", "Regressor", 4)
        if (`"`using'"' != "") mata: _xpsv_expcoef(`"`using'"', "`M'", "`S'", "`P'", "`rn'", "`xn'", "`title'")
    }
    else {
        capture matrix `M' = e(`type')
        if (_rc) {
            di as err "e(`type') is not available"
            exit 111
        }
        if (`M'[1, 1] >= .) {
            di as err "e(`type') is not available"
            exit 111
        }
        if ("`type'" == "fevd") mata: st_matrix("`M'", (st_matrix("`M'")[., 1..3], 100 * st_matrix("`M'")[., 4], J(rows(st_matrix("`M'")), 2, .)))
        if ("`steps'" == "") {
            _xtpsvarcsd_tools steps `e(step)'
            local steps `r(steps)'
        }
        mata: _xpsv_irfsel("`M'", "`shocks'", "`responses'", "`sn'", "`rn'", "`S'")
        mata: _xpsv_irftab("`S'", "`sn'", "`rn'", strtoreal(tokens("`steps'")), 4, `="`type'" == "irf"')
        if ("`type'" == "fevd") di as txt "Percent of the forecast-error variance."
        if (`"`using'"' != "") {
            local nt "`e(level)'% confidence intervals in brackets."
            if ("`e(subcmd)'" == "svar") local nt "Medians over units, quantiles `e(q_lo)' and `e(q_hi)' over units in brackets."
            if (inlist("`e(subcmd)'", "hbayes", "s4", "index", "tvp")) local nt "Posterior medians, `e(level)'% credible intervals in brackets."
            if ("`type'" == "fevd") local nt "Percent of the forecast-error variance."
            mata: _xpsv_expirf(`"`using'"', "`S'", "`sn'", "`rn'", strtoreal(tokens("`steps'")), "`title'", "`nt'")
        }
    }
    if (`"`using'"' != "") di as txt `"(table written to {browse "`using'"})"'
end
