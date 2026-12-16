*! xtvoleval 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Panel volatility forecast evaluation: losses, panel Diebold-Mariano, VaR backtests
program define xtvoleval, rclass
    version 15
    syntax [varlist(default=none numeric max=2)] [if] [in] [, PROXY(varname numeric) ///
        VAR(varname numeric) RETurn(varname numeric) ALPha(real 0.05) DKLag(integer -1)]
    _xt, trequired
    local ivar `r(ivar)'
    local tvar `r(tvar)'
    _xtvol_load
    local didsomething 0

    /* --------------------------------------------- loss-based evaluation */
    if "`varlist'" != "" {
        if "`proxy'" == "" {
            di as err "proxy() is required to evaluate variance forecasts"
            exit 198
        }
        marksample touse
        markout `touse' `proxy'
        foreach v of local varlist {
            quietly replace `touse' = 0 if `v' <= 0
        }
        quietly replace `touse' = 0 if `proxy' < 0
        tempvar gi gt
        quietly egen long `gi' = group(`ivar') if `touse'
        quietly egen long `gt' = group(`tvar') if `touse'
        quietly summarize `gt', meanonly
        local TT = r(max)
        local L = `dklag'
        if `L' < 0 local L = floor(4*(`TT'/100)^(2/9))
        gettoken f1 f2 : varlist
        local f2 = trim("`f2'")
        tempname R
        sort `gi' `gt'
        mata: xv_losses("`f1'", "`f2'", "`proxy'", "`gi'", "`gt'", "`touse'", `L', "`R'")
        quietly count if `touse'
        local nobs = r(N)
        di _n as txt "Volatility forecast evaluation against proxy " as res "`proxy'" ///
            as txt "   (obs = " as res `nobs' as txt ")"
        di as txt "{hline 24}{c TT}{hline 30}"
        di as txt %23s "Forecast" " {c |}" %14s "MSE" %16s "QLIKE"
        di as txt "{hline 24}{c +}{hline 30}"
        di as txt %23s abbrev("`f1'", 23) " {c |}" as res %14.6g `R'[1,1] %16.6g `R'[1,2]
        return scalar mse1   = `R'[1,1]
        return scalar qlike1 = `R'[1,2]
        if "`f2'" != "" {
            di as txt %23s abbrev("`f2'", 23) " {c |}" as res %14.6g `R'[2,1] %16.6g `R'[2,2]
            di as txt "{hline 24}{c BT}{hline 30}"
            di _n as txt "Panel Diebold-Mariano test of equal average predictive accuracy"
            di as txt "(loss differential averaged over units, HAC over time with " as res `L' as txt " lags;"
            di as txt " robust to cross-sectional dependence; negative = `f1' more accurate)"
            di as txt "  MSE:   z = " as res %8.3f `R'[3,1] as txt "   p = " as res %6.4f `R'[3,2]
            di as txt "  QLIKE: z = " as res %8.3f `R'[4,1] as txt "   p = " as res %6.4f `R'[4,2]
            di as txt "Unit-by-unit DM tests rejecting at 5%: MSE " as res `R'[5,1] ///
                as txt ", QLIKE " as res `R'[5,2] as txt " of " as res `R'[6,1] as txt " units"
            return scalar mse2     = `R'[2,1]
            return scalar qlike2   = `R'[2,2]
            return scalar dm_mse   = `R'[3,1]
            return scalar p_mse    = `R'[3,2]
            return scalar dm_qlike = `R'[4,1]
            return scalar p_qlike  = `R'[4,2]
        }
        else di as txt "{hline 24}{c BT}{hline 30}"
        di as txt "QLIKE = ln(f) + proxy/f (Patton 2011), robust to noise in the volatility proxy."
        return matrix loss = `R'
        local didsomething 1
    }

    /* ------------------------------------------------- VaR backtesting */
    if "`var'" != "" {
        if "`return'" == "" {
            di as err "return() is required with var()"
            exit 198
        }
        tempvar touse2 gi2 gt2
        mark `touse2' `if' `in'
        markout `touse2' `var' `return'
        quietly egen long `gi2' = group(`ivar') if `touse2'
        quietly egen long `gt2' = group(`tvar') if `touse2'
        quietly summarize `gt2', meanonly
        local TT = r(max)
        local L = `dklag'
        if `L' < 0 local L = floor(4*(`TT'/100)^(2/9))
        tempname B
        sort `gi2' `gt2'
        mata: xv_varbt("`return'", "`var'", "`ivar'", "`gt2'", "`touse2'", `alpha', `L', "`B'")
        local Nu = `xv_Nu'
        di _n as txt "Value-at-Risk backtests, alpha = " as res `alpha' ///
            as txt ";  hit = 1 if `return' < `var'"
        di as txt "{hline 34}{c TT}{hline 32}"
        di as txt %33s "Panel test" " {c |}" %11s "Statistic" %6s "df" %12s "p-value"
        di as txt "{hline 34}{c +}{hline 32}"
        di as txt %33s "Sum of Kupiec LR(uc)" " {c |}" as res %11.3f `xv_suc' %6.0f `Nu' ///
            %12.4f chi2tail(`Nu', `xv_suc')
        di as txt %33s "Sum of Christoffersen LR(ind)" " {c |}" as res %11.3f `xv_sind' %6.0f `Nu' ///
            %12.4f chi2tail(`Nu', `xv_sind')
        di as txt %33s "Sum of LR(cc)" " {c |}" as res %11.3f `xv_suc' + `xv_sind' %6.0f 2*`Nu' ///
            %12.4f chi2tail(2*`Nu', `xv_suc' + `xv_sind')
        di as txt %33s "Pooled hit rate - alpha (DK z)" " {c |}" as res %11.3f `xv_zhit' %6s "" ///
            %12.4f 2*normal(-abs(`xv_zhit'))
        di as txt "{hline 34}{c BT}{hline 32}"
        di as txt "Pooled hit rate = " as res %6.4f `xv_hitrate' as txt " (nominal " as res `alpha' as txt ")"
        di as txt "Summed LR tests assume independence across units; the DK z-test is robust to"
        di as txt "cross-sectional dependence. Unit-level results are in r(units)."
        matrix colnames `B' = id n hits rate LRuc LRind LRcc
        return matrix units  = `B'
        return scalar LRuc   = `xv_suc'
        return scalar LRind  = `xv_sind'
        return scalar LRcc   = `xv_suc' + `xv_sind'
        return scalar N_units = `Nu'
        return scalar hitrate = `xv_hitrate'
        return scalar z_hit  = `xv_zhit'
        local didsomething 1
    }
    if !`didsomething' {
        di as err "specify forecast variables with proxy(), or var() with return()"
        exit 198
    }
end
