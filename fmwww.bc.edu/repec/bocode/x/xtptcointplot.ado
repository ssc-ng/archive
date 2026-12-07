*! xtptcointplot 1.0.0  03dec2026
*! Publication-quality graphs after xtptcoint urt, test, ecm and causality
*!   dist        sieve-bootstrap distribution of the panel statistics
*!   units       individual statistics against the 5% critical value
*!   pvalues     individual bootstrap p-values
*!   transition  estimated ESTAR / AESTAR adjustment function by unit
*!   asymmetry   phi1 against phi2 (Emirmahmutoglu-Omay only)
*!   series      demeaned / detrended series coloured by classification
*!   spsm        sequential panel selection path
*!   all         dashboard of the main graphs
*! After method(bc): transition, grid, dist, units, series, all
*! After method(ncips): units, compare, dist, csa, series, all
*! After method(lstt|lsttestar): trends, transition, units, params, dist,
*!   detrended, all
*! After method(ffips): fit, freq, ssr, units, dist, all
*! After method(plstar): series, units, compare, linearity, dist, all
*! After method(rtar): series, units, asym, huber, dist, all
*! After method(nliv): series, igf, ci, units, compare, dist, all
*! After xtptcoint test, method(estar): dist, units, pvalues, transition,
*!   series (stage-1 residuals), all
*! After xtptcoint ecm: misalign, gtime, transition, speed, decay, all
*! After xtptcoint csardl: profile, dist, regime, lr, all.
*! After xtptcoint causality: transition, gtime, coef, causality, linearity,
*!   all
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
*! https://github.com/merwanroudane

program define xtptcointplot
    version 14.0
    if ("$XPCL_method" == "") {
        di as err "results of {bf:xtptcoint urt} not found; run it first"
        exit 301
    }
    syntax [anything] [, NAME(string) EXPort(string) WIDth(integer 3000) noDRAW ///
        BYUNIT LEVel(real -1)]

    // Bereau et al. (2010) PSTR-ECM: graphs from e()
    if ("$XPCL_method" == "ecm") {
        _xtptcointplot_ecm `anything', name(`name') export(`"`export'"') ///
            width(`width') `draw' level(`level')
        exit
    }

    // panel threshold tests in CS-ARDL / CS-DL (CMPR 2017): graphs from e()
    if ("$XPCL_method" == "csardl") {
        _xtptcointplot_cs `anything', name(`name') export(`"`export'"') ///
            width(`width') `draw'
        exit
    }

    // PSTRVEC and regime-wise causality (OHU 2014): graphs from e()
    if ("$XPCL_method" == "causality") {
        _xtptcointplot_cv `anything', name(`name') export(`"`export'"') ///
            width(`width') `draw' level(`level')
        exit
    }

    // Beyaert-Camacho (2008): own graph driver
    if ("$XPCL_method" == "bc") {
        local gb ""
        capture confirm matrix _xpcL_bcBR
        if (!_rc) local gb "bu(_xpcL_bcBU) br(_xpcL_bcBR) bf(_xpcL_bcBF)"
        tempname rh
        _return hold `rh'
        capture noisily _xtptcointplot_bc `anything', stat(_xpcL_bcS) unit(_xpcL_bcU)    ///
            prof(_xpcL_bcP) reg(_xpcL_bcR) `gb' lambda($XPCL_bclam) d($XPCL_bcd)        ///
            mlab($XPCL_bcm) csdm($XPCL_bccsdm) units($XPCL_units) depvar($XPCL_depvar)  ///
            ivar($XPCL_ivar) tvar($XPCL_tvar) name(`name') export(`"`export'"')          ///
            width(`width') `draw'
        local rc = _rc
        _return restore `rh'
        exit `rc'
    }

    // Cerrato et al. (2011): own graph driver
    if ("$XPCL_method" == "ncips") {
        local gs ""
        capture confirm matrix _xpcL_ncS
        if (!_rc) local gs "sim(_xpcL_ncS)"
        local w1 : word 1 of $XPCL_ncstat
        local w2 : word 2 of $XPCL_ncstat
        local w3 : word 3 of $XPCL_ncstat
        tempname rh
        _return hold `rh'
        capture noisily _xtptcointplot_nc `anything', unit(_xpcL_ncU) cv(_xpcL_ncQ)      ///
            csa(_xpcL_ncC) `gs' ncips(`w1') cips(`w2') cs(`w3') units($XPCL_units)        ///
            depvar($XPCL_depvar) ivar($XPCL_ivar) tvar($XPCL_tvar) name(`name')          ///
            export(`"`export'"') width(`width') `draw'
        local rc = _rc
        _return restore `rh'
        exit `rc'
    }

    // Omay-Iren (2021): own graph driver
    if ("$XPCL_method" == "ffips") {
        local fco ""
        if ("$XPCL_ffcoint" == "1") local fco "coint"
        local gs ""
        capture confirm matrix _xpcL_ffB
        if (!_rc) local gs "boot(_xpcL_ffB)"
        local w1 : word 1 of $XPCL_ffinfo
        local w2 : word 2 of $XPCL_ffinfo
        local w3 : word 3 of $XPCL_ffinfo
        local w4 : word 4 of $XPCL_ffinfo
        local w5 : word 5 of $XPCL_ffinfo
        tempname rh
        _return hold `rh'
        capture noisily _xtptcointplot_ff `anything', unit(_xpcL_ffU) y(_xpcL_ffY)        ///
            fit(_xpcL_ffF) fit1(_xpcL_ff1) prof(_xpcL_ffP) kg(_xpcL_ffK) cv(_xpcL_ffQ)    ///
            `gs' tbar(`w1') tbar1(`w2') t0(`w3') delta(`w4') tf(`w5') units($XPCL_units) ///
            depvar($XPCL_depvar) name(`name') export(`"`export'"') width(`width') `draw' ///
            `fco'
        local rc = _rc
        _return restore `rh'
        exit `rc'
    }

    // Chang (2002): own graph driver
    if ("$XPCL_method" == "nliv") {
        local w1 : word 1 of $XPCL_chinfo
        local w2 : word 2 of $XPCL_chinfo
        local w3 : word 3 of $XPCL_chinfo
        local w4 : word 4 of $XPCL_chinfo
        local w5 : word 5 of $XPCL_chinfo
        tempname rh
        _return hold `rh'
        capture noisily _xtptcointplot_ch `anything', unit(_xpcL_chU) stat(_xpcL_chS)    ///
            long(_xpcL_chL) det(`w1') k(`w2') t0(`w3') delta(`w4') tf(`w5')              ///
            units($XPCL_units) depvar($XPCL_depvar) name(`name') export(`"`export'"')   ///
            width(`width') `draw'
        local rc = _rc
        _return restore `rh'
        exit `rc'
    }

    // Shin (2011): own graph driver
    if ("$XPCL_method" == "rtar") {
        local w1 : word 1 of $XPCL_shinfo
        local w2 : word 2 of $XPCL_shinfo
        local w3 : word 3 of $XPCL_shinfo
        local w4 : word 4 of $XPCL_shinfo
        tempname rh
        _return hold `rh'
        capture noisily _xtptcointplot_sh `anything', unit(_xpcL_shU) stat(_xpcL_shS)   ///
            y(_xpcL_shY) zs(_xpcL_shZ) ell(`w1') t0(`w2') delta(`w3') tf(`w4')        ///
            units($XPCL_units) depvar($XPCL_depvar) name(`name') export(`"`export'"') ///
            width(`width') `draw'
        local rc = _rc
        _return restore `rh'
        exit `rc'
    }

    // Sandberg (2016): own graph driver
    if ("$XPCL_method" == "plstar") {
        local gs ""
        capture confirm matrix _xpcL_psB
        if (!_rc) local gs "boot(_xpcL_psB) bq(_xpcL_psQ)"
        local w1 : word 1 of $XPCL_psinfo
        local w2 : word 2 of $XPCL_psinfo
        local w3 : word 3 of $XPCL_psinfo
        local w4 : word 4 of $XPCL_psinfo
        local w5 : word 5 of $XPCL_psinfo
        tempname rh
        _return hold `rh'
        capture noisily _xtptcointplot_ps `anything', unit(_xpcL_psU) y(_xpcL_psY) `gs' ///
            z3(`w1') tr(`w2') t0(`w3') delta(`w4') tf(`w5') units($XPCL_units)          ///
            depvar($XPCL_depvar) name(`name') export(`"`export'"') width(`width') `draw'
        local rc = _rc
        _return restore `rh'
        exit `rc'
    }

    // Omay-Hasanov-Shin (2018) / Omay-Ucar (2023): own graph driver
    if ("$XPCL_method" == "lstt") {
        local gs ""
        capture confirm matrix _xpcL_lsB
        if (!_rc) local gs "boot(_xpcL_lsB)"
        capture confirm matrix _xpcL_lsM
        if (!_rc) local gs "`gs' sim(_xpcL_lsM)"
        local w1 : word 1 of $XPCL_lsinfo
        local w2 : word 2 of $XPCL_lsinfo
        local w3 : word 3 of $XPCL_lsinfo
        local w4 : word 4 of $XPCL_lsinfo
        local w5 : word 5 of $XPCL_lsinfo
        local w6 : word 6 of $XPCL_lsinfo
        tempname rh
        _return hold `rh'
        capture noisily _xtptcointplot_ls `anything', unit(_xpcL_lsU) par(_xpcL_lsP)      ///
            y(_xpcL_lsY) fit(_xpcL_lsF) sfun(_xpcL_lsS) cv(_xpcL_lsQ) `gs' tbar(`w1')     ///
            tcce(`w2') stat(`w3') model(`w4') t0(`w5') delta(`w6') units($XPCL_units)     ///
            depvar($XPCL_depvar) ivar($XPCL_ivar) tvar($XPCL_tvar) name(`name')           ///
            export(`"`export'"') width(`width') `draw'
        local rc = _rc
        _return restore `rh'
        exit `rc'
    }

    // results of the last xtptcoint urt (saved by that command)
    local method "$XPCL_method"
    local det "$XPCL_det"
    local tlen = $XPCL_T
    local units `"$XPCL_units"'
    local depvar "$XPCL_depvar"
    local ivar "$XPCL_ivar"
    local tvar "$XPCL_tvar"
    local o1 = $XPCL_obs1
    local o2 = $XPCL_obs2
    local o3 = $XPCL_obs3
    if (`level' < 0) local level = $XPCL_spsmlevel
    local gb ""
    capture confirm matrix _xpcL_boot
    if (!_rc) local gb "boot(_xpcL_boot)"
    local gba ""
    capture confirm matrix _xpcL_boota
    if (!_rc) local gba "boota(_xpcL_boota)"
    local gs ""
    capture confirm matrix _xpcL_spsm
    if (!_rc) local gs "spsm(_xpcL_spsm)"
    local U _xpcL_units
    local NL _xpcL_nlfit
    local gco ""
    if ("$XPCL_uocoint" == "1") local gco "coint(_xpcL_uoU) ctime(_xpcL_uoT)"

    // keep r() so that several plots can follow one xtptcoint urt
    tempname rh
    _return hold `rh'
    capture noisily _xtptcointplot_run `anything', unit(`U') nlfit(`NL') `gb' `gba' `gs' ///
        method(`method') det(`det') tlen(`tlen') obs1(`o1') obs2(`o2') obs3(`o3')        ///
        units(`units') depvar(`depvar') ivar(`ivar') tvar(`tvar')                   ///
        name(`name') export(`"`export'"') width(`width') `draw' `byunit' level(`level') `gco'
    local rc = _rc
    _return restore `rh'
    if (`rc') exit `rc'
end
