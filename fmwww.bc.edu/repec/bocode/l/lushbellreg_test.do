* Test script for lushbellreg. Every line of the final table should say "ok".
* Benchmarks: R package bellreg 0.0.2.2 (published output) and an independent Python fit.
* The log is saved as lushbellreg_test.log in the current folder.
version 17
clear all
set more off
capture log close lushbellreg
log using lushbellreg_test.log, replace text name(lushbellreg)
about

global BT_fail = 0
global BT_list ""
capture program drop report
program report
    args rc label
    if `rc' == 0 {
        display as result "ok      `label'"
    }
    else {
        display as error "FAILED  `label'  (error `rc')"
        global BT_fail = $BT_fail + 1
        global BT_list `"$BT_list | `label' (`rc')"'
    }
end

* --- 1. Bell model: faults in fabric rolls ------------------------------
input nf lroll
6 551
4 651
17 832
9 375
14 715
8 868
5 271
7 630
7 491
7 372
6 645
8 441
28 895
4 458
10 642
4 492
8 543
9 842
23 905
9 542
6 522
1 122
9 657
4 170
9 738
14 371
17 735
10 749
7 495
3 716
9 952
2 417
end
generate double l100 = lroll/100

capture noisily {
    lushbellreg nf l100
    assert reldif(_b[nf:l100],  0.190933322) < 1e-5
    assert reldif(_b[nf:_cons], 0.985251237) < 1e-5
    assert reldif(_se[nf:l100], 0.04900345)  < 1e-4
    assert reldif(e(ll), -88.96139055)       < 1e-7
}
report `=_rc' "Bell model matches benchmark"

capture noisily {
    lushbellreg, irr
    predict double mu
    predict double pall, pr(0,150)
    assert abs(pall - 1) < 1e-6
    predict double a, pr(3)
    predict double b, pr(4,.)
    predict double c, pr(0,2)
    assert abs(a + b + c - 1) < 1e-8
    predict double th, theta
    assert reldif(th*exp(th), mu) < 1e-8
    predict double v, variance
    assert reldif(v, mu*(1 + th)) < 1e-8
}
report `=_rc' "replay with irr, and predict"

capture noisily {
    generate double lnl = ln(lroll)
    lushbellreg nf, exposure(lroll)
    local ll1 = e(ll)
    lushbellreg nf, offset(lnl)
    assert reldif(e(ll), `ll1') < 1e-7
}
report `=_rc' "exposure() equals offset()"

* --- 2. Zero-inflated and hurdle models: infected blood cells ------------
clear
input cells smoker gender freq
0 0 0 14
0 0 1 28
0 1 0 185
0 1 1 87
1 0 0 4
1 0 1 24
1 1 0 33
1 1 1 14
2 0 0 6
2 0 1 17
2 1 0 13
2 1 1 14
3 0 0 4
3 0 1 9
3 1 0 11
3 1 1 8
4 0 0 4
4 0 1 7
4 1 0 3
4 1 1 4
5 0 0 1
5 0 1 8
5 1 0 3
5 1 1 1
6 0 0 2
6 0 1 5
7 0 0 1
7 0 1 1
end

capture noisily {
    lushbellreg cells smoker gender [fw=freq], inflate(smoker gender)
    assert e(N) == 511
    assert reldif(_b[cells:smoker],    -0.611717673) < 1e-4
    assert reldif(_b[inflate:smoker],   2.176366359) < 1e-4
    assert reldif(_b[inflate:_cons],   -1.952202118) < 1e-4
    assert reldif(_se[inflate:smoker],  0.823170277) < 1e-3
    assert reldif(e(ll), -610.32338117) < 1e-7
}
report `=_rc' "zero-inflated Bell matches benchmark"

capture noisily {
    lushbellreg cells smoker gender [fw=freq], hurdle(smoker gender)
    assert reldif(_b[cells:smoker],  -0.613594354) < 1e-4
    assert reldif(_b[hurdle:smoker], -1.624544016) < 1e-4
    assert reldif(e(ll), -610.08208556) < 1e-7
    local h = _b[hurdle:gender]
    generate byte pos = cells > 0
    quietly logit pos smoker gender [fw=freq]
    assert reldif(_b[gender], `h') < 1e-5
}
report `=_rc' "hurdle Bell matches benchmark and logit"

capture noisily {
    foreach o in "" "inflate(smoker gender)" "hurdle(smoker gender)" {
        quietly lushbellreg cells smoker gender [fw=freq], `o'
        assert e(N) == 511
        assert e(N_zero) == 314
    }
    preserve
    expand freq
    foreach o in "" "inflate(smoker gender)" "hurdle(smoker gender)" {
        quietly lushbellreg cells smoker gender, `o'
        assert e(N) == 511
        assert e(N_zero) == 314
    }
    restore
}
report `=_rc' "e(N_zero) uses frequency weights"

expand freq
generate id = _n
generate psu = ceil(_n/10)
set seed 17
generate double pw = 1 + runiform()

foreach m in inflate hurdle {
    capture noisily {
        capture drop q*
        quietly lushbellreg cells smoker gender, `m'(smoker gender)
        predict double qn
        predict double qz, pzero
        predict double qe, pzeq
        predict double qv, variance
        predict double qu, pr(1,.)
        assert abs(qz + qu - 1) < 1e-8
        generate double qm = 0
        generate double qs = 0
        forvalues j = 1/60 {
            quietly predict double qj, pr(`j')
            quietly replace qm = qm + `j'*qj
            quietly replace qs = qs + `j'^2*qj
            drop qj
        }
        assert reldif(qm, qn) < 1e-6
        assert reldif(qs - qm^2, qv) < 1e-6
    }
    report `=_rc' "predict after `m'()"

    capture noisily {
        capture drop s1 s2
        predict double s*, scores
        quietly summarize s1
        assert abs(r(sum)) < 1e-3
        quietly summarize s2
        assert abs(r(sum)) < 1e-3
    }
    report `=_rc' "scores after `m'()"

    capture noisily {
        quietly lushbellreg cells i.smoker i.gender, `m'(i.smoker)
        margins, dydx(*)
        margins smoker, predict(pzero)
    }
    report `=_rc' "factor variables and margins after `m'()"
}

capture noisily lushbellreg cells smoker, inflate(_cons)
report `=_rc' "inflate(_cons)"
capture noisily lushbellreg cells smoker, hurdle(_cons)
report `=_rc' "hurdle(_cons)"
capture noisily lushbellreg cells smoker gender, inflate(smoker) vce(robust)
report `=_rc' "vce(robust)"
capture noisily lushbellreg cells smoker gender, inflate(smoker) vce(cluster psu)
report `=_rc' "vce(cluster)"
capture noisily lushbellreg cells smoker gender [pw=pw], hurdle(smoker)
report `=_rc' "pweights"
capture noisily by gender, sort: lushbellreg cells smoker
report `=_rc' "by prefix"
capture noisily bootstrap, reps(10) nodots: lushbellreg cells smoker
report `=_rc' "bootstrap prefix"
capture noisily {
    svyset psu [pw=pw]
    svy: lushbellreg cells smoker gender, inflate(smoker)
}
report `=_rc' "svy prefix"

capture noisily {
    replace cells = -1 in 1
    capture lushbellreg cells smoker
    assert _rc == 459
    replace cells = 1.5 in 1
    capture lushbellreg cells smoker
    assert _rc == 459
}
report `=_rc' "bad outcomes are refused"

display _newline as text "{hline 60}"
if $BT_fail == 0 {
    display as result "ALL TESTS PASSED"
}
else {
    display as error "$BT_fail TEST(S) FAILED: $BT_list"
}
log close lushbellreg
