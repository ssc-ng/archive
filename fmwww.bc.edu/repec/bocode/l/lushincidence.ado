*! lushincidence 1.0.1  25dec2026  Eliya C. Lushiku
*! Lushiku Shock Incidence Model: who pays for an imported cost shock
program define lushincidence, eclass sortpreserve
    version 17
    if replay() {
        if "`e(cmd)'" != "lushincidence" error 301
        _lushinc_show `0'
        exit
    }
    syntax varlist(numeric min=1) [if] [in], Price(varname numeric) SHock(varname numeric) ///
        [ LAGs(integer 3) HAC(integer -1) ASYMmetric CONTrols(varlist numeric) ///
          INSTRument(varname numeric) TOLerance(real 0.0001) PATH NOTABle Level(cilevel) ]
    if `lags' < 0 | `lags' > 36 {
        di as err "lags() must lie between 0 and 36"
        exit 198
    }
    if "`asymmetric'" != "" & "`instrument'" != "" {
        di as err "asymmetric and instrument() cannot be combined"
        exit 198
    }
    local parts : list uniq varlist
    foreach v of local parts {
        if "`v'" == "`price'" | "`v'" == "`shock'" {
            di as err "`v' cannot be both a payer part and price() or shock()"
            exit 198
        }
    }
    quietly xtset
    local id "`r(panelvar)'"
    local tm "`r(timevar)'"
    if "`tm'" == "" {
        di as err "xtset or tsset the data with a time variable first"
        exit 459
    }
    tempvar one
    if "`id'" == "" {
        quietly gen byte `one' = 1
        local id `one'
    }
    if `hac' < 0 local hac = `lags' + 2

    * --- identity: price = shock cost + parts -------------------------------
    tempvar gap dgap
    quietly gen double `gap' = `price' - `shock'
    foreach v of local parts {
        quietly replace `gap' = `gap' - `v'
    }
    marksample touse, novarlist
    quietly gen double `dgap' = abs(D.`gap')
    quietly summarize `dgap' if `touse', meanonly
    local maxgap = r(max)
    if `maxgap' > `tolerance' & `maxgap' < . {
        di as err "changes in price() differ from changes in shock() plus the parts by up to " %9.4g `maxgap'
        di as err "every payer must be listed; add the missing part or raise tolerance()"
        exit 459
    }

    * --- regressors and outcomes ---------------------------------------------
    local all `price' `parts'
    local Y
    local X
    local k = 0
    if "`instrument'" == "" {
        foreach v of local all {
            tempvar y`++k'
            quietly gen double `y`k'' = D.`v'
            local Y `Y' `y`k''
        }
        forvalues j = 0/`lags' {
            tempvar x`j'
            quietly gen double `x`j'' = L`j'D.`shock'
            if "`asymmetric'" == "" local X `X' `x`j''
            else {
                tempvar u`j' d`j'
                quietly gen double `u`j'' = max(`x`j'',0) if `x`j'' < .
                quietly gen double `d`j'' = min(`x`j'',0) if `x`j'' < .
            }
        }
        if "`asymmetric'" != "" {
            forvalues j = 0/`lags' {
                local X `X' `u`j''
            }
            forvalues j = 0/`lags' {
                local X `X' `d`j''
            }
        }
        local X `X' `controls'
        local Z
    }
    else {
        * cumulative (long) differences over lags() periods, instrumented
        foreach v of local all {
            tempvar y`++k'
            quietly gen double `y`k'' = F`lags'.`v' - L.`v'
            local Y `Y' `y`k''
        }
        tempvar xx w1 w2 w3 w4 w5 w6
        quietly {
            gen double `xx' = F`lags'.`shock' - L.`shock'
            gen double `w1' = L.D.`shock'
            gen double `w2' = L2.D.`shock'
            gen double `w3' = L.D.`price'
            gen double `w4' = L2.D.`price'
            gen double `w5' = L.`instrument'
            gen double `w6' = L2.`instrument'
        }
        local X `xx' `w1' `w2' `w3' `w4' `w5' `w6' `controls'
        local Z `instrument'
    }
    markout `touse' `Y' `X' `Z'
    quietly count if `touse'
    if r(N) < 20 {
        di as err "too few usable observations"
        exit 2001
    }

    * --- estimation -----------------------------------------------------------
    tempname b V pm F
    local asy = ("`asymmetric'" != "")
    local iv  = ("`instrument'" != "")
    mata: _lushinc("`Y'", "`X'", "`Z'", "`id'", "`tm'", "`touse'", `lags', `hac', `asy', `iv', ///
        "`b'", "`V'", "`pm'", "`F'")
    local N  = r(N)
    local Ng = r(Ng)
    local Nt = r(Nt)
    local names buyers `parts'
    if `asy' {
        local eq
        local nm
        foreach e in rise fall {
            foreach n of local names {
                local eq `eq' `e'
                local nm `nm' `n'
            }
        }
        matrix colnames `b' = `nm'
        matrix coleq    `b' = `eq'
    }
    else matrix colnames `b' = `names'
    local cn : colfullnames `b'
    matrix colnames `V' = `cn'
    matrix rownames `V' = `cn'
    if !`iv' {
        local pc
        foreach n of local names {
            local pc `pc' `n' se_`n'
        }
        if `asy' {
            local pq
            forvalues i = 1/`= 2*(`k')' {
                local pq `pq' rise
            }
            forvalues i = 1/`= 2*(`k')' {
                local pq `pq' fall
            }
            matrix colnames `pm' = `pc' `pc'
            matrix coleq `pm' = `pq'
        }
        else matrix colnames `pm' = `pc'
        local rn
        forvalues j = 0/`lags' {
            local rn `rn' h`j'
        }
        matrix rownames `pm' = `rn'
    }
    ereturn post `b' `V', esample(`touse') obs(`N') depname("`price'")
    ereturn scalar N_g = `Ng'
    ereturn scalar N_t = `Nt'
    ereturn scalar lags = `lags'
    ereturn scalar hac = `hac'
    ereturn scalar maxgap = `maxgap'
    if `iv' ereturn scalar F_first = `F'
    else    ereturn matrix path = `pm'
    ereturn local parts "`parts'"
    ereturn local shock "`shock'"
    ereturn local price "`price'"
    ereturn local instrument "`instrument'"
    ereturn local controls "`controls'"
    ereturn local type = cond(`asy',"asymmetric",cond(`iv',"instrumented","symmetric"))
    ereturn local vcetype "Driscoll-Kraay"
    ereturn local title "Lushiku Shock Incidence Model"
    ereturn local cmdline "lushincidence `0'"
    ereturn local cmd "lushincidence"
    if "`notable'" == "" _lushinc_show , level(`level') `path'
end

program define _lushinc_show
    version 17
    syntax [, Level(cilevel) PATH]
    di
    di as txt "Lushiku Shock Incidence Model" _col(49) "Observations" _col(67) "= " as res %9.0fc e(N)
    di as txt "Shock: " as res abbrev("`e(shock)'",20) as txt "  (`e(type)')" _col(49) "Panel units" _col(67) "= " as res %9.0fc e(N_g)
    di as txt "Periods after the shock: " as res e(lags) _col(49) as txt "Time periods" _col(67) "= " as res %9.0fc e(N_t)
    if "`e(type)'" == "instrumented" {
        di as txt "Instrument: " as res abbrev("`e(instrument)'",20) _col(49) as txt "First-stage F" _col(67) "= " as res %9.1f e(F_first)
    }
    di as txt "Share of each unit of extra cost paid by each group (negative = the group gains)"
    ereturn display, level(`level')
    tempname b
    matrix `b' = e(b)
    local K = colsof(`b')
    local half = cond("`e(type)'"=="asymmetric",`K'/2,`K')
    local s = 0
    forvalues i = 1/`half' {
        local s = `s' + `b'[1,`i']
    }
    if "`e(type)'" == "asymmetric" {
        local s2 = 0
        forvalues i = `=`half'+1'/`K' {
            local s2 = `s2' + `b'[1,`i']
        }
        di as txt "Shares add to " as res %8.6f `s' as txt " (rises) and " as res %8.6f `s2' as txt " (falls)."
    }
    else di as txt "Shares add to " as res %8.6f `s' as txt "."
    di as txt "Standard errors allow for any correlation across units in a period and for serial correlation (`e(hac)' lags)."
    if "`path'" != "" & "`e(type)'" != "instrumented" {
        di
        di as txt "Cumulated shares by period after the shock"
        matrix list e(path), noheader format(%8.3f)
    }
end

version 17
mata:
mata set matastrict on
void _lushinc(string scalar ys, string scalar xs, string scalar zs, string scalar ids, string scalar ts,
              string scalar tu, real scalar L, real scalar q, real scalar asy, real scalar iv,
              string scalar bn, string scalar Vn, string scalar Pn, string scalar Fn)
{
    real matrix    Y, X, Z, W, info, XX, B, E, S, V, R, P, G, T1
    real colvector id, t, o, tv, w, x, z, s, idx
    real rowvector b
    real scalar    i, l, m, K, n, h, den, f, a, z0, ng, nt, fs

    Y  = st_data(., ys, tu)
    X = st_data(., xs, tu)
    id = st_data(., ids, tu)
    t = st_data(., ts, tu)
    n  = rows(Y)
    m = cols(Y)
    o  = order((id,t), (1,2))
    Y = Y[o,.]
    X = X[o,.]
    id = id[o]
    t = t[o]
    if (iv) {
        Z = st_data(., zs, tu)
        Z = Z[o,.]
    }
    info = panelsetup(id, 1)
    ng = rows(info)
    for (i=1; i<=ng; i++) {
        l = info[i,1]
        h = info[i,2]
        Y[|l,1 \ h,m|]       = Y[|l,1 \ h,m|]       :- mean(Y[|l,1 \ h,m|])
        X[|l,1 \ h,cols(X)|] = X[|l,1 \ h,cols(X)|] :- mean(X[|l,1 \ h,cols(X)|])
        if (iv) Z[|l,1 \ h,1|] = Z[|l,1 \ h,1|] :- mean(Z[|l,1 \ h,1|])
    }
    tv = t :- min(t) :+ 1
    nt = rows(uniqrows(t))
    if (!iv) {
        K  = cols(X)
        XX = invsym(cross(X,X))
        B  = XX*cross(X,Y)
        E  = Y - X*B
        S  = J(max(tv), K*m, 0)
        W  = J(n, K*m, 0)
        for (i=1; i<=m; i++) W[|1,(i-1)*K+1 \ n,i*K|] = X :* E[.,i]
        for (i=1; i<=n; i++) S[tv[i],.] = S[tv[i],.] + W[i,.]
        V = cross(S,S)
        for (l=1; l<=q; l++) {
            if (l < rows(S)) {
                G = cross(S[|l+1,1 \ rows(S),K*m|], S[|1,1 \ rows(S)-l,K*m|])
                V = V + (1-l/(q+1))*(G+G')
            }
        }
        W = I(m)#XX
        V = W*V*W
        P = J(L+1, 2*m*(1+asy), .)
        for (h=0; h<=L; h++) {
            R = J(m*(1+asy), K*m, 0)
            for (a=0; a<=asy; a++) {
                w = J(K,1,0)
                w[|a*(L+1)+1 \ a*(L+1)+1+h|] = J(h+1,1,1)
                for (i=1; i<=m; i++) {
                    fs = (i==1 ? 1 : -1)
                    R[|a*m+i,(i-1)*K+1 \ a*m+i,i*K|] = fs*w'
                }
            }
            b  = (R*vec(B))'
            T1 = R*V*R'
            for (i=1; i<=m*(1+asy); i++) {
                P[h+1,2*i-1] = b[i]
                P[h+1,2*i]   = sqrt(T1[i,i])
            }
        }
        st_matrix(Pn, P)
        f = .
    }
    else {
        x  = X[.,1]
        z = Z[.,1]
        W  = X[|1,2 \ n,cols(X)|]
        XX = invsym(cross(W,W))
        Y  = Y - W*(XX*cross(W,Y))
        x  = x - W*(XX*cross(W,x))
        z  = z - W*(XX*cross(W,z))
        den = cross(z,x)
        b  = cross(z,Y)/den
        E  = z :* (Y - x*b)
        s  = z :* (x - z*(den/cross(z,z)))
        S  = J(max(tv), m+1, 0)
        for (i=1; i<=n; i++) S[tv[i],.] = S[tv[i],.] + (E[i,.], s[i])
        V = cross(S,S)
        for (l=1; l<=q; l++) {
            G = cross(S[|l+1,1 \ rows(S),m+1|], S[|1,1 \ rows(S)-l,m+1|])
            V = V + (1-l/(q+1))*(G+G')
        }
        f  = den^2/V[m+1,m+1]
        T1 = V[|1,1 \ m,m|]/den^2
        R  = I(m)
        for (i=2; i<=m; i++) R[i,i] = -1
        b  = b*R
        T1 = R*T1*R
    }
    T1 = (T1+T1')/2
    st_matrix(bn, b)
    st_matrix(Vn, T1)
    st_numscalar(Fn, f)
    st_rclear()
    st_numscalar("r(N)", n)
    st_numscalar("r(Ng)", ng)
    st_numscalar("r(Nt)", nt)
}
end
