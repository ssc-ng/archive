*! version 1.0.0  24dec2026
*! Hurdle Bell log likelihood and scores, ml method lf1
program lushbellreg_hu_lf
    version 17
    args todo b lnfj g1 g2
    tempvar xb zg u lb p0
    mleval `xb' = `b', eq(1)
    mleval `zg' = `b', eq(2)
    lushbellreg_w `u' `xb'
    if "$LUSHBELLREG_lnb" != "" {
        quietly generate double `lb' = $LUSHBELLREG_lnb
    }
    else {
        quietly generate double `lb' = 0
    }
    quietly generate double `p0' = exp(1 - exp(exp(`u')))
    quietly replace `lnfj' = ln(invlogit(-`zg')) if $ML_y1 == 0
    quietly replace `lnfj' = ln(invlogit(`zg')) + $ML_y1*`u' - exp(exp(`u')) + 1 + `lb' - lngamma($ML_y1 + 1) - ln(1 - `p0') if $ML_y1 > 0
    if `todo' == 0 {
        exit
    }
    quietly replace `g1' = 0 if $ML_y1 == 0
    quietly replace `g1' = ($ML_y1 - exp(`xb')/(1 - `p0'))/(1 + exp(`u')) if $ML_y1 > 0
    quietly replace `g2' = -invlogit(`zg') if $ML_y1 == 0
    quietly replace `g2' = invlogit(-`zg') if $ML_y1 > 0
end
