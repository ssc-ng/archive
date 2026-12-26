*! version 1.0.0  24dec2026
*! Bell log likelihood and score, ml method lf1
program lushbellreg_lf
    version 17
    args todo b lnfj g1
    tempvar xb u lb
    mleval `xb' = `b', eq(1)
    lushbellreg_w `u' `xb'
    // log Bell numbers do not involve parameters; absent only in -ml score-
    if "$LUSHBELLREG_lnb" != "" {
        quietly generate double `lb' = $LUSHBELLREG_lnb
    }
    else {
        quietly generate double `lb' = 0
    }
    quietly replace `lnfj' = $ML_y1*`u' - exp(exp(`u')) + 1 + `lb' - lngamma($ML_y1 + 1)
    if `todo' == 0 {
        exit
    }
    quietly replace `g1' = ($ML_y1 - exp(`xb'))/(1 + exp(`u'))
end
