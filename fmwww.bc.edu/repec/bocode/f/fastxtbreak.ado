*! version 1.2.0  11dec2026
*! Fast O(1) prefix-sum dynamic programming for Bai-Perron (1998, 2003) univariate mean & trend breaks
program define fastxtbreak, rclass
    version 16.0
    syntax varname(numeric ts) [if] [in] [, Maxbreaks(integer 4) ///
        Trimming(real 0.10) Datevar(varname) Lag(integer 10) Trend Detail]

    marksample touse
    quietly count if `touse'
    local N = r(N)
    if `N' < 20 {
        di as error "Insufficient observations (N = `N')."
        exit 2001
    }
    if `trimming' <= 0 | `trimming' >= 0.5 {
        di as error "trimming() must be strictly between 0 and 0.5."
        exit 198
    }
    if floor(`N' * `trimming') * (`maxbreaks' + 1) > `N' {
        di as error "maxbreaks(`maxbreaks') is too large for trimming(`trimming') and N = `N'."
        exit 198
    }

    local has_trend = ("`trend'" != "")
    local model_lbl = cond(`has_trend', "Mean & Trend-Break", "Mean-Break")

    tempvar reg trend_t
    tempname B_mat S_mat
    mata: _fastxtbreak_dp("`varlist'", "`touse'", `maxbreaks', `trimming', `has_trend', "`B_mat'", "`S_mat'")

    di _newline as text "Fast Bai-Perron (1998, 2003) Multiple `model_lbl' Search (fastxtbreak)"
    di as text "Variable: " as result "`varlist'" ///
       as text " | Obs: " as result `N' ///
       as text " | Trimming: " as result %4.2f `trimming' ///
       as text " | Max breaks: " as result `maxbreaks'
    di as text "{hline 78}"

    forvalues m = 1/`maxbreaks' {
        local obs_str ""
        local dt_str  ""
        forvalues k = 1/`m' {
            local b_sub = `B_mat'[`m', `k']
            mata: st_local("orig_row", strofreal(_fastxtbreak_map_idx("`touse'", `b_sub')))
            local obs_str "`obs_str' `orig_row'"
            if "`datevar'" != "" {
                local fmt : format `datevar'
                local dval : display `fmt' `datevar'[`orig_row']
                local dt_str "`dt_str' `dval'"
            }
        }
        if "`datevar'" != "" {
            di as text "m = `m' | SSR = " as result %10.2f `S_mat'[`m', 1] ///
               as text " | Obs:" as result "`obs_str'" ///
               as text " | Dates:" as result "`dt_str'"
        }
        else {
            di as text "m = `m' | SSR = " as result %10.2f `S_mat'[`m', 1] ///
               as text " | Obs:" as result "`obs_str'"
        }
    }
    di as text "{hline 78}"

    quietly gen byte `reg' = 1 if `touse'
    forvalues k = 1/`maxbreaks' {
        local b_sub = `B_mat'[`maxbreaks', `k']
        mata: st_local("orig_row", strofreal(_fastxtbreak_map_idx("`touse'", `b_sub')))
        quietly replace `reg' = `reg' + 1 if _n > `orig_row' & `touse'
    }

    if `has_trend' {
        quietly gen double `trend_t' = sum(`touse') if `touse'
        quietly newey `varlist' ib1.`reg'##c.`trend_t' if `touse', lag(`lag')
        quietly testparm i.`reg' i.`reg'#c.`trend_t'
    }
    else {
        quietly newey `varlist' ib1.`reg' if `touse', lag(`lag')
        quietly testparm i.`reg'
    }
    local hac_F = r(F)
    local hac_p = r(p)

    di as text "HAC Wald Test (m = `maxbreaks' breaks, NW lag = `lag'): " ///
       as text "F = " as result %8.2f `hac_F' ///
       as text "  (p = " as result %6.4f `hac_p' as text ")"

    if "`detail'" != "" {
        if `has_trend' {
            di _newline as text "Break Dates & Regime Slopes (m = `maxbreaks'):"
            di as text "{hline 78}"
            forvalues k = 1/`maxbreaks' {
                local b_sub = `B_mat'[`maxbreaks', `k']
                mata: st_local("orig_row", strofreal(_fastxtbreak_map_idx("`touse'", `b_sub')))
                local kp1 = `k' + 1
                quietly lincom `kp1'.`reg'#c.`trend_t' - `k'.`reg'#c.`trend_t'
                local dslope = r(estimate)
                if "`datevar'" != "" {
                    local fmt : format `datevar'
                    local d_mid : display `fmt' `datevar'[`orig_row']
                    di as text "Break `k': " as result "`d_mid'" ///
                       as text " | Slope change = " as result %9.5f `dslope'
                }
                else {
                    di as text "Break `k': Obs " as result %5.0f `orig_row' ///
                       as text " | Slope change = " as result %9.5f `dslope'
                }
            }
            di as text "{hline 78}"
        }
        else {
            tempvar uhat
            quietly predict double `uhat' if `touse', residuals
            mata: st_local("omega2", strofreal(_fastxtbreak_lrv("`uhat'", "`touse'", `lag')))
            di _newline as text "Break Estimates & 95% Asymptotic Confidence Intervals (m = `maxbreaks'):"
            di as text "{hline 78}"
            forvalues k = 1/`maxbreaks' {
                local b_sub = `B_mat'[`maxbreaks', `k']
                mata: st_local("orig_row", strofreal(_fastxtbreak_map_idx("`touse'", `b_sub')))
                local kp1 = `k' + 1
                quietly lincom `kp1'.`reg' - `k'.`reg'
                local delta = r(estimate)
                if abs(`delta') < 1e-12 {
                    local ci_defined = 0
                }
                else {
                    local ci_defined = 1
                    local half_ci = ceil(11.0 * `omega2' / ((`delta') * (`delta')))
                    local lo_sub = max(1, `b_sub' - `half_ci')
                    local hi_sub = min(`N', `b_sub' + `half_ci')
                    mata: st_local("lo_row", strofreal(_fastxtbreak_map_idx("`touse'", `lo_sub')))
                    mata: st_local("hi_row", strofreal(_fastxtbreak_map_idx("`touse'", `hi_sub')))
                }
                if "`datevar'" != "" {
                    local fmt : format `datevar'
                    local d_mid : display `fmt' `datevar'[`orig_row']
                    if `ci_defined' {
                        local d1 = `datevar'[`lo_row']
                        local d2 = `datevar'[`hi_row']
                        local d_lo  : display `fmt' min(`d1', `d2')
                        local d_hi  : display `fmt' max(`d1', `d2')
                        di as text "Break `k': " as result "`d_mid'" ///
                           as text " | Jump = " as result %8.3f `delta' ///
                           as text " | 95% CI: [" as result "`d_lo'" as text ", " as result "`d_hi'" as text "]"
                    }
                    else {
                        di as text "Break `k': " as result "`d_mid'" ///
                           as text " | Jump = " as result %8.3f `delta' ///
                           as text " | 95% CI: n/a"
                    }
                }
                else {
                    if `ci_defined' {
                        local r_lo = min(`lo_row', `hi_row')
                        local r_hi = max(`lo_row', `hi_row')
                        di as text "Break `k': Obs " as result %5.0f `orig_row' ///
                           as text " | Jump = " as result %8.3f `delta' ///
                           as text " | 95% CI: [" as result `r_lo' as text ", " as result `r_hi' as text "]"
                    }
                    else {
                        di as text "Break `k': Obs " as result %5.0f `orig_row' ///
                           as text " | Jump = " as result %8.3f `delta' ///
                           as text " | 95% CI: n/a"
                    }
                }
            }
            di as text "{hline 78}"
        }
    }

    return scalar F = `hac_F'
    return scalar p = `hac_p'
    return scalar N = `N'
    return matrix breaks = `B_mat'
    return matrix ssr = `S_mat'
end

mata:
void _fastxtbreak_dp(string scalar varname, string scalar touse, real scalar max_m,
                     real scalar trim, real scalar has_trend, string scalar bname, string scalar sname)
{
    real colvector y, t_idx, s1, s2, sty, idx, len, sy, syy, st_y, s_c, s_cc, s_cy, dp_prev, dp_curr, cand, min_idx, min_val, ssr_vec
    real matrix ssr, bp_loc, breaks_mat
    real scalar T, h, min_len, m, j, i, cur_end, k

    y = st_data(., varname, touse)
    T = rows(y)
    h = floor(T * trim)
    min_len = has_trend ? 3 : 2
    if (h < min_len) h = min_len

    s1 = 0 \ runningsum(y)
    s2 = 0 \ runningsum(y :^ 2)

    ssr = J(T, T, .)
    if (has_trend == 0) {
        for (i = 1; i <= T - h + 1; i++) {
            idx = (i + h - 1)::T
            ssr[i, idx] = ((s2[idx :+ 1] :- s2[i]) :- ((s1[idx :+ 1] :- s1[i]) :^ 2) :/ (idx :- i :+ 1))'
        }
    }
    else {
        t_idx = (1::T)
        sty = 0 \ runningsum(t_idx :* y)
        for (i = 1; i <= T - h + 1; i++) {
            idx  = (i + h - 1)::T
            len  = idx :- i :+ 1
            sy   = s1[idx :+ 1] :- s1[i]
            syy  = s2[idx :+ 1] :- s2[i]
            st_y = (sty[idx :+ 1] :- sty[i]) :- (i - 1) :* sy
            s_c  = len :* (len :+ 1) :/ 2
            s_cc = len :* (len :+ 1) :* (2 :* len :+ 1) :/ 6
            s_cy = st_y :- (s_c :* sy :/ len)
            ssr[i, idx] = ((syy :- (sy :^ 2) :/ len) :- ((s_cy :^ 2) :/ (s_cc :- (s_c :^ 2) :/ len)))'
        }
    }

    bp_loc = J(max_m, T, 0)
    dp_prev = ssr[1, .]'
    ssr_vec = J(max_m, 1, .)

    for (m = 1; m <= max_m; m++) {
        dp_curr = J(T, 1, .)
        for (j = (m + 1) * h; j <= T; j++) {
            i = (m * h + 1)::(j - h + 1)
            cand = dp_prev[i :- 1] + ssr[i, j]
            minindex(cand, 1, min_idx, min_val)
            dp_curr[j] = cand[min_idx[1]]
            bp_loc[m, j] = i[min_idx[1]] - 1
        }
        ssr_vec[m] = dp_curr[T]
        dp_prev = dp_curr
    }

    breaks_mat = J(max_m, max_m, .)
    for (m = 1; m <= max_m; m++) {
        cur_end = T
        for (k = m; k >= 1; k--) {
            breaks_mat[m, k] = bp_loc[k, cur_end]
            cur_end = bp_loc[k, cur_end]
        }
    }

    st_matrix(bname, breaks_mat)
    st_matrix(sname, ssr_vec)
}

real scalar _fastxtbreak_map_idx(string scalar touse, real scalar sub_idx)
{
    real colvector idx
    idx = selectindex(st_data(., touse))
    return(idx[sub_idx])
}

real scalar _fastxtbreak_lrv(string scalar uvar, string scalar touse, real scalar L)
{
    real colvector u
    real scalar T, l, lrv
    u = st_data(., uvar, touse)
    T = rows(u)
    lrv = quadcross(u, u) / T
    for (l = 1; l <= L; l++) {
        if (l >= T) break
        lrv = lrv + 2 * (1 - l / (L + 1)) * (quadcross(u[(l + 1)::T], u[1::(T - l)]) / T)
    }
    return(max((lrv, 0)))
}
end