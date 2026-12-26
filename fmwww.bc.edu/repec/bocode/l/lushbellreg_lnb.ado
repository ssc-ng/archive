*! version 1.0.0  24dec2026
*! Log Bell numbers by Dobinski's formula: B_n = exp(-1) * sum_k k^n/k!
*  usage: lushbellreg_lnb resultvar yvar touse     (fills an existing double)
*         lushbellreg_lnb , n(#)                   (returns r(lnbell))
program lushbellreg_lnb, rclass
    version 17
    syntax [varlist(default=none numeric)] [, N(integer -1)]
    if `n' >= 0 {
        tempname s
        mata: st_numscalar("`s'", lushbellreg_lnB(`n'))
        return scalar lnbell = `s'
        exit
    }
    tokenize `varlist'
    quietly summarize `2' if `3', meanonly
    if r(max) > 1000000 {
        display as error "`2' has counts above 1,000,000; lushbellreg cannot handle them"
        exit 459
    }
    mata: lushbellreg_fill("`1'", "`2'", "`3'")
end

version 17
mata:
real scalar lushbellreg_lnB(real scalar n)
{
    real colvector k, t
    real scalar    m

    if (n == 0) return(0)
    k = (1::(n + 60))
    t = n:*ln(k) - lnfactorial(k)
    m = max(t)
    return(m + ln(quadsum(exp(t :- m))) - 1)
}

void lushbellreg_fill(string scalar out, string scalar yname, string scalar touse)
{
    real colvector y, u, L
    real scalar    i

    y = st_data(., yname, touse)
    u = uniqrows(y)
    L = J(max(y) + 1, 1, .)
    for (i = 1; i <= rows(u); i++) L[u[i] + 1] = lushbellreg_lnB(u[i])
    st_store(., out, touse, L[y :+ 1])
}
end
