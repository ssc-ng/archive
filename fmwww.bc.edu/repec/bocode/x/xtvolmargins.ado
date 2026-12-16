*! xtvolmargins 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Average marginal effects of variance regressors on the conditional variance
program define xtvolmargins, rclass
    version 15
    syntax [, Level(cilevel)]
    if "`e(cmd)'" != "xtvol" {
        di as err "last estimates not found"
        exit 301
    }
    if "`e(hetvars)'" == "" {
        di as err "the last model has no variance regressors; fit it with het() or xtvolgarchx"
        exit 198
    }
    if "`e(mg)'" == "1" {
        di as err "xtvolmargins is not available after mean-group estimation"
        exit 198
    }
    tempname b V rb rv
    tempvar s
    matrix `b' = e(b)
    matrix `V' = e(V)
    quietly gen byte `s' = e(sample)
    local cth ""
    if e(cthreshold) < . local cth "cthreshold(`=e(cthreshold)')"
    quietly xtvol `e(xvvars)' if `s', `e(xvopts)' `cth' ///
        margb(`b') margv(`V') margrb(`rb') margrv(`rv')

    local zc = invnormal(1 - (100 - `level')/200)
    di _n as txt "Average marginal effects of variance regressors on the conditional variance"
    di as txt "Model: " as res "`e(title)'"
    di as txt "SR = impact effect (one period); LR = effect of a sustained change once dynamics settle;"
    di as txt "level = change in h per unit of the regressor; pct = percent change in h. Delta-method s.e."
    di as txt "{hline 24}{c TT}{hline 64}"
    di as txt %23s "" " {c |}" %11s "Effect" %11s "Std. err." %9s "z" %9s "P>|z|" ///
        %22s "[`level'% conf. interval]"
    di as txt "{hline 24}{c +}{hline 64}"
    local names : colfullnames `rb'
    local i 0
    local last ""
    foreach nm of local names {
        local ++i
        gettoken eq stat : nm, parse(":")
        local stat : subinstr local stat ":" ""
        if "`eq'" != "`last'" {
            di as res %23s abbrev("`eq'", 23) as txt " {c |}"
            local last "`eq'"
        }
        local est = `rb'[1, `i']
        local se  = sqrt(`rv'[`i', `i'])
        if `est' >= . {
            di as txt %23s "`stat'" " {c |}" as txt "  (not defined for this model)"
            continue
        }
        local z = `est'/`se'
        di as txt %23s "`stat'" " {c |}" as res %11.5g `est' %11.5g `se' %9.2f `z' ///
            %9.3f 2*normal(-abs(`z')) %11.5g `est' - `zc'*`se' %11.5g `est' + `zc'*`se'
    }
    di as txt "{hline 24}{c BT}{hline 64}"
    return matrix b = `rb'
    return matrix V = `rv'
end
