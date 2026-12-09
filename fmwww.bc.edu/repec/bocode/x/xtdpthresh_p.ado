*! version 0.9.39  03dec2026  (FD/FOD-only companion predict program)
*!
*! predict program for xtdpthresh: residuals, xb, regime, arresiduals.
*!
*! Architecture: xtdpthresh_run persists two row sets in Mata memory,
*! keyed by run serial plus the exact token/recomputed-checksum guard (asarrays
*! holding the 20 most recent runs, so -estimates store/restore- works within
*! a session) and, within a run,
*! by (panelvar, timevar):
*!   (1) the ESTIMATION-equation series — y and e-hat on the rows the estimator
*!       actually used (FOD rows under method(fod); FD rows under fd);
*!   (2) the FD AR-test series — the exact rows the AR(1)/AR(2) tests consume.
*! This program merges the requested series back by key via xdpt2_p_fill()
*! (in lxtdpthresh.mlib), guarded by e(p_serial), an exact per-fit token,
*! and e(p_cache_sig) against stale or serial-colliding Mata
*! state. Both series are identical BY CONSTRUCTION to their estimation-time
*! values, for every method and any panel pattern — no transformation, trim,
*! t-2 membership, or zero-instrument (B4) filter is re-derived here.
*!
*! Syntax:
*!   predict [type] newvar [if] [in] [, Residuals XB REGime ARResiduals]
*!   (v0.7.13: -r- abbreviates residuals; regime needs -reg-)
*!
*!     residuals    residual of the ESTIMATED equation (must be requested):
*!                    method(fd)     — FD residual dy - dW(g)theta
*!                    method(fod)    — forward-orthogonal-deviation residual
*!     arresiduals  the FD residual series the AR(1)/AR(2) tests consume
*!                  (xtabond2 convention; always FD-form). For method(fd) this
*!                  equals -residuals-; for method(fod) it is the FD restack,
*!                  which differs from the FOD estimation residual (different
*!                  variance and a mechanical first-order autocorrelation —
*!                  use this, not -residuals-, to reproduce the reported AR
*!                  statistics under fod).
*!     xb           fit of whichever equation -residuals- corresponds to
*!                  (residuals + xb = transformed y, row by row)
*!     regime       1{q_it > g} on raw rows (within if/in, q non-missing);
*!                  not restricted to e(sample)
*!
*! Notes:
*!   - Requires xtdpthresh estimation results and intact Mata state.
*!     -estimates store/restore- IS supported for the 20 most recent runs of
*!     the current session (v0.9.18+ guarded runtimes). After -mata: mata clear-,
*!     -discard-, a Stata restart, eviction (>20 newer runs), or any change
*!     to the source data (signature check, rc 459), re-run xtdpthresh
*!     first -- a clear error is issued in every case.
*!   - Rows outside the estimation row set (trimmed rows, rows failing the t-2
*!     instrument-history requirement, zero-instrument rows) are missing.

program xtdpthresh_p
    version 14.0

    if "`e(cmd)'" != "xtdpthresh" {
        di as err "predict must follow xtdpthresh"
        exit 301
    }

    capture mata: mata which xdpt2_p_fill()
    if _rc quietly mata: mata mlib index

    // v0.7.13: -Residuals- abbreviates to "r" (the universal Stata idiom
    // -predict e, r-) and -REGime- requires "reg". Previously -Regime-
    // captured the single letter "r", so -predict e, r- silently returned
    // the 0/1 regime dummy instead of residuals.
    syntax newvarname [if] [in] [, Residuals XB REGime ARResiduals]

    // Resolve the explicitly requested statistic; reject combinations
    local n_opts = ("`residuals'" != "") + ("`xb'" != "") ///
                 + ("`regime'" != "") + ("`arresiduals'" != "")
    if `n_opts' > 1 {
        di as err "only one of residuals, xb, regime, arresiduals may be specified"
        exit 198
    }
    // v0.9.6 R22 (#6): no silent default. Official dynamic-panel commands
    // default to xb; this predictor's statistics are CACHED estimation-row
    // series (not current-data linear predictions), so a silent default in
    // either direction misleads -- require the caller to say what they want.
    if `n_opts' == 0 {
        di as err "specify one of: xb, residuals, arresiduals, regime"
        di as err "(cached estimation-row statistics; see help xtdpthresh)"
        exit 198
    }
    local stat "residuals"
    if "`xb'" != ""          local stat "xb"
    if "`regime'" != ""      local stat "regime"
    if "`arresiduals'" != "" local stat "arresiduals"

    local panelvar "`e(panelvar)'"
    local timevar  "`e(timevar)'"
    local qvar     "`e(q_var)'"
    local method   "`e(method)'"

    marksample touse, novarlist

    // ---------- regime indicator: raw rows, no e(sample) restriction ----------
    if "`stat'" == "regime" {
        tempname gam
        scalar `gam' = e(gamma)
        qui gen `typlist' `varlist' = (`qvar' > `gam') ///
            if `touse' & !missing(`qvar')
        label var `varlist' "1{`qvar' > gamma_hat} (xtdpthresh)"
        exit
    }

    // ---------- residuals / xb / arresiduals: merge from persisted rows ------
    // e(p_serial) exists only for runs that stored the row sets (>= v0.7.3).
    if missing(e(p_serial)) {
        di as err "these e() results were produced by an xtdpthresh version (or run)"
        di as err "that did not store prediction rows; re-run xtdpthresh (>= v0.7.4)"
        exit 301
    }
    if missing(e(p_cache_sig)) {
        di as err "these e() results do not contain the model-specific predict cache guard"
        di as err "required by xtdpthresh 0.9.18 or newer; re-run xtdpthresh, then predict"
        exit 301
    }
    if `"`e(p_cache_token)'"' == "" {
        di as err "these e() results do not contain the exact predict cache token"
        di as err "required by xtdpthresh 0.9.18 or newer; re-run xtdpthresh, then predict"
        exit 301
    }

    // v0.9.6 R22 (#5): cached series are estimation-time values -- refuse
    // when the source columns changed since estimation (or a different
    // dataset with coincident panel-time keys is in memory).
    if `"`e(p_dsig)'"' != "" {
        cap confirm numeric variable `e(p_dsig_vars)'
        if _rc {
            di as err "data have changed since estimation (source variables missing or"
            di as err "renamed); cached residuals/fitted values are no longer valid."
            exit 459
        }
        if "`e(p_dsig_type)'" == "rowsig2" {
            // v0.9.33: key-tied signature (see xdpt2_rowsig2 in xtdpthresh.ado).
            local _now ""
            cap mata: st_local("_now", xdpt2_rowsig2("`e(p_dsig_vars)'"))
            if _rc {
                di as err "predict requires the Mata state of the fit; re-run xtdpthresh"
                exit 498
            }
            local _same = (`"`_now'"' == `"`e(p_dsig)'"')
        }
        else {
            // v0.9.34: results of earlier versions (rowsig1 of 0.9.29-0.9.32,
            // column checksums before) are refused: their data checks miss
            // some changes of the data (rowsig1 weights were linear in the
            // row rank), so cached series could be served for changed data.
            di as err "these results come from an earlier version of xtdpthresh, whose check"
            di as err "for changed data is not reliable; re-run xtdpthresh, then predict"
            exit 498
        }
        if !`_same' {
            di as err "data have changed since estimation; cached residuals and fitted"
            di as err "values are no longer valid. Re-run xtdpthresh on the current data."
            exit 459
        }
    }

    // source: 1 = FD AR-test series, 2 = estimation-equation series.
    //   arresiduals -> always the FD AR-test series (source 1)
    //   residuals/xb -> estimation-equation series (source 2) for FOD;
    //     for FD the two series are identical, so source 1 is used.
    // which: 1 = residual, 2 = xb (fit = dy - e-hat, row by row).
    if "`stat'" == "arresiduals" {
        local source = 1
        local which  = 1
    }
    else {
        local which = cond("`stat'" == "xb", 2, 1)
        local source = cond("`method'" == "fod", 2, 1)
    }

    // Fill a temporary target and rename only after the cache lookup succeeds.
    // A failed lookup must not leave an all-missing user variable behind.
    tempvar _cacheout
    tempname _pserial _psig
    local _ptoken `"`e(p_cache_token)'"'
    scalar `_pserial' = e(p_serial)
    scalar `_psig' = e(p_cache_sig)
    qui gen `typlist' `_cacheout' = . if `touse'
    capture noisily mata: xdpt2_p_fill("`panelvar'", "`timevar'", "`_cacheout'", ///
        "`touse'", `source', `which', st_numscalar("`_pserial'"), ///
        st_numscalar("`_psig'"), st_local("_ptoken"))
    local _rc = _rc
    if `_rc' {
        capture drop `_cacheout'
        exit `_rc'
    }
    rename `_cacheout' `varlist'

    // ---------- labels ----------
    if "`stat'" == "arresiduals" {
        label var `varlist' "FD AR-test residual (xtdpthresh, `method')"
    }
    else if "`stat'" == "xb" {
        if "`method'" == "fod" ///
            label var `varlist' "FOD fit (estimation eq, xtdpthresh)"
        else ///
            label var `varlist' "FD fit dW*theta_hat (xtdpthresh)"
    }
    else {
        if "`method'" == "fod" ///
            label var `varlist' "FOD residual (estimation eq, xtdpthresh)"
        else ///
            label var `varlist' "FD residual (estimation eq, xtdpthresh)"
    }
end


* Mata helpers xdpt2_p_fill() and xdpt2_rowsig2() are loaded from lxtdpthresh.mlib
