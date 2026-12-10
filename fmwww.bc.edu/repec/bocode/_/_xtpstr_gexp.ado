*! _xtpstr_gexp 1.1.0  02dec2026
*! Returns in r(exp) the expression of the j-th transition function of the
*! last xtpstr estimates, and in r(q) its transition variable
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define _xtpstr_gexp, rclass
    version 14.0
    args j
    if ("`j'" == "") local j 1
    local sfx ""
    if (`j' > 1) local sfx "`j'"
    local q : word `j' of `e(qlist)'
    if ("`q'" == "") local q "`e(threshold)'"
    local m = e(m)
    local gam : di %21.15g _b[Transition`sfx':gamma]
    local gam = trim("`gam'")
    local c1 : di %21.15g _b[Transition`sfx':c1]
    local c1 = trim("`c1'")
    if (e(ft) == 2) {
        local ex "1 - exp(-(`gam') * ((`q') - (`c1'))^2)"
    }
    else {
        local s "((`q') - (`c1'))"
        if (`m' == 2) {
            local c2 : di %21.15g _b[Transition`sfx':c2]
            local c2 = trim("`c2'")
            local s "`s' * ((`q') - (`c2'))"
        }
        local ex "invlogit((`gam') * `s')"
    }
    return local exp "`ex'"
    return local q "`q'"
    return local nleq "Nonlinear`sfx'"
    return local treq "Transition`sfx'"
end
