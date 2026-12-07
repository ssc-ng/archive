*! xtptcoint_test 1.0.0  03dec2026
*! Residual-based panel cointegration tests against nonlinear alternatives;
*! called by xtptcoint test
*!   method(ffips)  heterogeneous fractional Fourier frequencies, sieve
*!                  bootstrap with the first stage re-estimated (Omay and Iren
*!                  2021, Computational Economics 61: 233-265, Appendix B)
*!   method(estar)  KSS-type ESTAR test on the residuals of a pooled
*!                  fixed-effects first stage, standardized t-bar and sieve
*!                  bootstrap with the first stage re-estimated (Omay, Hasanov
*!                  and Ucar 2014, Applied Econometrics 34(2): 36-55)
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcoint_test, rclass
    version 14.0
    syntax varlist(min=2 numeric) [if] [in] [, Method(string) *]
    local m = lower("`method'")
    if ("`m'" == "") local m "ffips"
    gettoken dep indep : varlist
    if inlist("`m'", "ffips", "fourier", "fips", "oi2021", "omayiren", "iren") {
        xtptcoint_urtff `dep' `if' `in', cointvars(`indep') `options'
    }
    else if inlist("`m'", "estar", "kss", "ohu", "ohu2014", "uo", "omayhasanovucar") {
        xtptcoint_urt `dep' `if' `in', method(uo) cointvars(`indep') `options'
    }
    else {
        di as err "method(`method') not available; xtptcoint test offers {bf:ffips} and {bf:estar}"
        exit 198
    }
    return add
end
