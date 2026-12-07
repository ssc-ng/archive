*! xtptcoint 1.0.0  03dec2026
*! Nonlinear and threshold panel unit-root and cointegration tests
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane
*
* Subcommands
*   urt   panel unit-root tests against nonlinear (ESTAR / asymmetric ESTAR)
*         alternatives: Ucar & Omay (2009), Emirmahmutoglu & Omay (2014) and
*         the other methods of xtptcoint_urt
*   test  residual-based panel cointegration tests (Omay and Iren 2021,
*         Appendix B: heterogeneous Fourier frequencies; Omay, Hasanov and
*         Ucar 2014: ESTAR adjustment)
*   ecm   panel smooth transition error-correction model (Bereau,
*         Lopez-Villavicencio and Mignon 2010)
*   causality  panel smooth transition vector error-correction model and
*         regime-wise Granger causality (Omay, Hasanov and Ucar 2014;
*         Tipoy, Breitenbach and Zerihun 2018)

program define xtptcoint, rclass
    version 14.0
    gettoken sub 0 : 0, parse(" ,")
    if ("`sub'" == "") {
        di as err "subcommand required: xtptcoint urt, test, ecm, causality or csardl"
        exit 198
    }
    local l = length("`sub'")
    if ("`sub'" == "urt" | "`sub'" == "unitroot") {
        xtptcoint_urt `0'
    }
    else if ("`sub'" == "test" | "`sub'" == "coint") {
        xtptcoint_test `0'
    }
    else if ("`sub'" == "ecm") {
        xtptcoint_ecm `0'
        exit
    }
    else if ("`sub'" == "csardl" | "`sub'" == "csdl" | "`sub'" == "debt") {
        xtptcoint_csardl `0'
        exit
    }
    else if ("`sub'" == "causality" | "`sub'" == "pstrvec" | "`sub'" == "pvecm") {
        xtptcoint_causality `0'
        exit
    }
    else {
        di as err "unknown subcommand {bf:`sub'}; see {help xtptcoint}"
        exit 198
    }
    return add
end
