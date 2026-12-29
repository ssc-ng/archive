*! ecobounds_cv 0.7.2 26dec2026
program define ecobounds_cv, rclass
    version 17.0
    syntax [if] [in], BUDGET(varname numeric) ALPHA(varname numeric) P0(varname numeric) PCLEAN(varname numeric) PDIRTY(varname numeric) CAP(varname numeric) GENerate(name)
    confirm new variable `generate'
    marksample touse, novarlist
    quietly count if `touse'
    if r(N)==0 exit 2000
    foreach v in `budget' `alpha' `p0' `pclean' `pdirty' `cap' {
        assert !missing(`v') if `touse'
    }
    assert `budget'>0 & `alpha'>0 & `alpha'<1 & `p0'>0 & `pclean'>0 & `pdirty'>0 & `cap'>=0 if `touse'
    tempvar ec ed qc qd z
    quietly gen double `ec'=`budget'*exp(`alpha'*(ln(`pclean')-ln(`p0'))) if `touse'
    quietly gen double `ed'=`budget'*exp(`alpha'*(ln(`pdirty')-ln(`p0'))) if `touse'
    quietly gen double `qc'=`alpha'*`ec'/`pclean' if `touse'
    quietly gen double `qd'=`alpha'*`ed'/`pdirty' if `touse'
    assert !missing(`ec',`ed',`qc',`qd') & `ec'>0 & `ed'>0 & `qc'>0 & `qd'>0 if `touse'
    quietly gen double `z'=`ed' if `touse'
    quietly replace `z'=`ec' if `touse' & `pclean'<`pdirty' & `cap'>=`qc'
    quietly replace `z'=`ed'-(`pdirty'-`pclean')*`cap' if `touse' & `pclean'<`pdirty' & `cap'<=`qd'
    quietly replace `z'=(1-`alpha')*`budget'*exp((`alpha'/(1-`alpha'))*(ln(`alpha')+ln(`budget')-ln(`p0')-ln(`cap')))+`pclean'*`cap' if `touse' & `pclean'<`pdirty' & `cap'>`qd' & `cap'<`qc'
    assert !missing(`z') & `z'>0 if `touse'
    gen double `generate'=`z'-`budget' if `touse'
    label var `generate' "CV loss: stylized perfect-substitute energy model"
    quietly count if `touse'
    return scalar N=r(N)
end
