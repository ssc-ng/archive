*! _xtvol_display 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
program define _xtvol_display
    version 15
    syntax [, Level(cilevel)]
    di _n as txt "`e(title)'"
    di as txt "Panel variable: " as res abbrev("`e(ivar)'", 14) ///
        _col(49) as txt "Number of obs" _col(67) "=" as res %10.0fc e(N)
    di as txt "Time variable:  " as res abbrev("`e(tvar)'", 14) ///
        _col(49) as txt "Number of panels" _col(67) "=" as res %10.0fc e(N_g)
    di as txt "Distribution:   " as res "`e(dist)'" ///
        _col(49) as txt "Time periods" _col(67) "=" as res %10.0fc e(T)
    di as txt "Mean equation:  " as res "`e(meanspec)'" ///
        _col(49) as txt "Log likelihood" _col(67) "=" as res %10.3f e(ll)
    di as txt "Variance level: " as res "`e(varspec)'"
    if "`e(mg)'" == "1" {
        di as txt _col(49) "Units in MG" _col(67) "=" as res %10.0fc e(N_mg)
    }
    if "`e(vce)'" != "" di as txt "Std. errors:    " as res "`e(vce)'"
    if e(aic) < . di as txt "Information criteria:  AIC = " as res %11.3f e(aic) ///
        as txt "   BIC = " as res %11.3f e(bic) as txt "   HQIC = " as res %11.3f e(hqic)
    di
    ereturn display, level(`level')

    di as txt "Volatility dynamics"
    di as txt "{hline 13}{c TT}{hline 50}"
    if e(pers) < . {
        local z = .
        if e(pers_se) < . & e(pers_se) > 0 local z = (1 - e(pers))/e(pers_se)
        di as txt %12s "Persistence" " {c |} " as res %9.4f e(pers) ///
            as txt "  (s.e. " as res %7.4f e(pers_se) as txt ")"
        if `z' < . {
            di as txt %12s "H0: pers=1" " {c |} " as txt "z = " as res %7.3f `z' ///
                as txt "   one-sided p = " as res %6.4f normal(-`z')
        }
        if e(halflife) < . {
            di as txt %12s "Half-life" " {c |} " as res %9.2f e(halflife) as txt " periods"
        }
    }
    else if "`e(model)'" == "figarch" {
        di as txt %12s "Memory" " {c |} " as txt "long memory: shocks decay hyperbolically at rate d"
    }
    if "`e(mg)'" == "1" & e(swamy) < . {
        di as txt %12s "Homogeneity" " {c |} " as txt "Swamy-type chi2(" as res e(swamy_df) ///
            as txt ") = " as res %10.2f e(swamy) as txt "  p = " as res %6.4f chi2tail(e(swamy_df), e(swamy))
    }
    if e(cthreshold) < . {
        di as txt %12s "Threshold" " {c |} " as txt "c = " as res %9.4f e(cthreshold) ///
            as txt "  (grid/fixed; inference conditional on c)"
    }
    di as txt "{hline 13}{c BT}{hline 50}"
    if e(converged) == 0 di as err "Warning: convergence not achieved"
    if e(N_reps) < . {
        di as txt "Bootstrap: " as res e(N_reps) as txt " converged replications; normal-based intervals shown,"
        di as txt "  percentile intervals in e(ci_percentile)."
        if "`e(bstype)'" == "units" & "`e(varspec)'" == "unit-specific intercepts" {
            di as txt "  Unit variance intercepts keep OIM standard errors (unit identities change across draws)."
        }
    }
    if "`e(mg)'" == "1" {
        di as txt "Note: MG standard errors use the cross-unit dispersion of unit estimates (Pesaran and Smith 1995)."
    }
end
