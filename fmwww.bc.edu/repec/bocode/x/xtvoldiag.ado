*! xtvoldiag 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Residual diagnostics and parameter-stability tests after panel volatility models
program define xtvoldiag, rclass
    version 15
    syntax [, Lags(integer 10) ARCHlags(integer 5) HETvars(varlist numeric ts) ///
        noNYBlom SIMs(integer 2000) SEED(string) DETail]
    if "`e(cmd)'" != "xtvol" {
        di as err "xtvoldiag requires estimates from xtvol or one of its wrappers"
        exit 301
    }
    if `lags' < 1 | `archlags' < 1 {
        di as err "lags() and archlags() must be positive"
        exit 198
    }
    _xtvol_load
    tempvar z gi gt touse
    tempname U P NY b
    quietly predict double `z', stdresid
    quietly gen byte `touse' = e(sample) & `z' < .
    quietly egen long `gi' = group(`e(ivar)') if `touse'
    quietly egen long `gt' = group(`e(tvar)') if `touse'
    local hv `hetvars'
    if "`hv'" == "" local hv `e(xvars)' `e(hetvars)'
    local hv : list uniq hv
    local hvr ""
    if "`hv'" != "" {
        tsrevar `hv'
        local hvr `r(varlist)'
    }
    if "`seed'" != "" set seed `seed'
    mata: xv_diag("`z'", "`gi'", "`gt'", "`hvr'", "`touse'", `lags', `archlags', "`U'", "`P'")

    di _n as txt "Diagnostics on standardized residuals z(it) = e(it)/sqrt(h(it))"
    di as txt "Model: " as res "`e(title)'" as txt "   panels = " as res `xv_N' ///
        as txt ", obs = " as res `xv_n'
    di as txt "{hline 46}{c TT}{hline 34}"
    di as txt %45s "Test (H0)" " {c |}" %11s "Statistic" %9s "df" %12s "p-value"
    di as txt "{hline 46}{c +}{hline 34}"
    local lab1  "Normality: sum of unit Jarque-Bera"
    local lab2  "Normality: pooled skewness (z)"
    local lab3  "Normality: pooled excess kurtosis (z)"
    local lab4  "Normality: pooled Jarque-Bera"
    local lab5  "No autocorrelation: Ljung-Box Q(`lags') z, Z-bar"
    local lab6  "No ARCH: McLeod-Li Q(`lags') on z^2, Z-bar"
    local lab7  "No ARCH: Engle LM(`archlags'), Z-bar"
    local lab8  "No asymmetry: Engle-Ng joint sign/size bias"
    local lab9  "  sign bias (z)"
    local lab10 "  negative size bias (z)"
    local lab11 "  positive size bias (z)"
    local lab12 "Homoskedasticity of z^2 in regressors"
    local lab13 "Equal variance of z across panels (B-F)"
    forvalues r = 1/13 {
        if `P'[`r', 1] >= . continue
        local df = `P'[`r', 2]
        local dfs = cond(`df' < ., string(`df'), "N(0,1)")
        if `r' == 13 local dfs "`df',`xv_bfdf2'"
        di as txt %45s "`lab`r''" " {c |}" as res %11.3f `P'[`r', 1] %9s "`dfs'" %12.4f `P'[`r', 3]
    }
    di as txt "{hline 46}{c BT}{hline 34}"
    di as txt "Z-bar statistics combine unit tests as sqrt(N)[mean - df]/sqrt(2 df), one-sided."
    di as txt "Sign/size bias and heteroskedasticity tests use panel-clustered Wald statistics."
    if "`e(dist)'" == "Student t" {
        di as txt "Note: the model assumes Student t errors, so rejection of normality is expected;"
        di as txt "      compare the kurtosis of z with 3 + 6/(df-4)."
    }
    if "`hvr'" != "" di as txt "Heteroskedasticity regressors: `hv'"

    if "`detail'" != "" {
        tempname ids
        matrix `ids' = e(ids)
        di _n as txt "Unit-level diagnostics"
        di as txt "{hline 12}{c TT}{hline 74}"
        di as txt %11s "Panel" " {c |}" %6s "n" %8s "Skew" %8s "Kurt" %10s "JB p" ///
            %12s "Q(z) p" %12s "Q(z^2) p" %12s "LM p"
        di as txt "{hline 12}{c +}{hline 74}"
        forvalues r = 1/`=rowsof(`U')' {
            local g = `U'[`r', 1]
            local idv = `ids'[`g', 1]
            di as txt %11s "`idv'" " {c |}" as res %6.0f `U'[`r', 2] %8.3f `U'[`r', 5] %8.3f `U'[`r', 6] ///
                %10.4f `U'[`r', 8] %12.4f `U'[`r', 10] %12.4f `U'[`r', 12] %12.4f `U'[`r', 14]
        }
        di as txt "{hline 12}{c BT}{hline 74}"
    }

    if "`nyblom'" == "" & "`e(mg)'" != "1" {
        tempvar s
        quietly gen byte `s' = e(sample)
        matrix `b' = e(b)
        local cth ""
        if e(cthreshold) < . local cth "cthreshold(`=e(cthreshold)')"
        quietly xtvol `e(xvvars)' if `s', `e(xvopts)' `cth' nybb(`b') nybsims(`sims') nybr(`NY')
        di _n as txt "Panel Nyblom-Hansen test of parameter constancy"
        di as txt "(scores summed over panels at each date; p-values from " as res `sims' ///
            as txt " simulated Brownian bridges)"
        di as txt "{hline 30}{c TT}{hline 24}"
        di as txt %29s "Parameter" " {c |}" %11s "L" %12s "p-value"
        di as txt "{hline 30}{c +}{hline 24}"
        local rn : rowfullnames `NY'
        local i 0
        foreach nm of local rn {
            local ++i
            if `i' == rowsof(`NY') di as txt "{hline 30}{c +}{hline 24}"
            local nm2 = abbrev("`nm'", 29)
            if `i' == rowsof(`NY') local nm2 "Joint (common parameters)"
            di as txt %29s "`nm2'" " {c |}" as res %11.4f `NY'[`i', 1] %12.4f `NY'[`i', 2]
        }
        di as txt "{hline 30}{c BT}{hline 24}"
        if "`e(varspec)'" == "unit-specific intercepts" {
            di as txt "Unit variance intercepts are excluded from the test."
        }
        return scalar nyblom_joint   = `NY'[rowsof(`NY'), 1]
        return scalar p_nyblom_joint = `NY'[rowsof(`NY'), 2]
        return matrix nyblom = `NY'
    }

    matrix colnames `P' = stat df p
    matrix rownames `P' = JB_sum skew kurt JB_pooled LB_z LB_z2 ARCHLM ///
        EN_joint EN_sign EN_neg EN_pos het BF
    matrix colnames `U' = unit n mean sd skew kurt JB p_JB Q_z p_Qz Q_z2 p_Qz2 LM p_LM
    return matrix tests = `P'
    return matrix units = `U'
    return scalar N = `xv_N'
end
