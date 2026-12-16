*! quadmatch version 0.2.2  Muili Hamid Adebayo
*! Quadratic-match (sum / average) temporal disaggregation
*! Stata version of the Python package quadmatch
program define quadmatch
    version 17.0
    syntax varlist(numeric) [if] [in] , DATEvar(varname numeric) TO(string) ///
        [ FROM(string) METHod(string) WEEKday(string) NEWdate(name) CLEAR ]

    * ---------- read the options ----------
    local from   = lower(trim("`from'"))
    local to     = lower(trim("`to'"))
    local method = lower(trim("`method'"))

    if "`from'" == "" local from "annual"
    if "`method'" == "" local method "sum"
    if "`newdate'" == "" local newdate "date"

    foreach opt in from to {
        if inlist("``opt''", "annual", "yearly", "year", "a", "y") local `opt' "annual"
        else if inlist("``opt''", "quarterly", "quarter", "q") local `opt' "quarterly"
        else if inlist("``opt''", "monthly", "month", "m") local `opt' "monthly"
        else if inlist("``opt''", "weekly", "week", "w") local `opt' "weekly"
        else {
            display as error "`opt'(``opt'') is not known. Use annual, quarterly, monthly or weekly."
            exit 198
        }
    }

    if inlist("`method'", "avg", "mean") local method "average"
    if !inlist("`method'", "sum", "average") {
        display as error "method(`method') is not known. Use sum or average."
        exit 198
    }

    local rf = cond("`from'"=="annual",1,cond("`from'"=="quarterly",2,cond("`from'"=="monthly",3,4)))
    local rt = cond("`to'"=="annual",1,cond("`to'"=="quarterly",2,cond("`to'"=="monthly",3,4)))
    if `rf' >= `rt' {
        display as error "Cannot go from `from' to `to'. Possible: annual to quarterly, monthly or weekly;"
        display as error "quarterly to monthly or weekly; monthly to weekly."
        exit 198
    }

    local wd = -1
    if "`weekday'" != "" {
        if "`to'" != "weekly" {
            display as error "weekday() can only be used with to(weekly)"
            exit 198
        }
        local w3 = lower(substr(trim("`weekday'"),1,3))
        local wd = -1
        local i = 0
        foreach d in sun mon tue wed thu fri sat {
            if "`w3'" == "`d'" local wd = `i'
            local ++i
        }
        if `wd' < 0 {
            display as error "weekday(`weekday') is not known. Use for example SUN, MON or WED."
            exit 198
        }
    }

    if `: list posof "`newdate'" in varlist' {
        display as error "newdate(`newdate') has the same name as one of your series"
        exit 110
    }

    if c(changed) & "`clear'" == "" {
        error 4
    }

    * ---------- check the data ----------
    marksample touse, novarlist
    markout `touse' `datevar'

    quietly count if `touse'
    if r(N) < 3 {
        display as error "at least 3 observations are needed"
        exit 2001
    }
    local nlow = r(N)

    foreach v of local varlist {
        quietly count if `touse' & missing(`v')
        if r(N) > 0 {
            display as error "`v' has missing values. quadmatch needs a complete series with no gaps."
            exit 416
        }
    }

    * ---------- make the date variable a plain number ----------
    * annual: the year (2000)   quarterly: %tq value   monthly: %tm value
    tempvar tv
    quietly generate double `tv' = `datevar'
    local fmt : format `datevar'
    local f3 = lower(substr("`fmt'",1,3))
    local f2 = lower(substr("`fmt'",1,2))
    local isdaily = ("`f3'" == "%td" | "`f2'" == "%d")
    if `isdaily' {
        if "`from'" == "annual"    quietly replace `tv' = yofd(`datevar')
        if "`from'" == "quarterly" quietly replace `tv' = qofd(`datevar')
        if "`from'" == "monthly"   quietly replace `tv' = mofd(`datevar')
    }
    if "`from'" == "annual" {
        quietly count if `touse' & `tv' != floor(`tv')
        if r(N) > 0 {
            display as error "for annual data, datevar() must hold whole years such as 2000"
            exit 198
        }
    }

    * keep the labels of the series
    foreach v of local varlist {
        local lab_`v' : variable label `v'
    }

    * ---------- do the work in Mata ----------
    local qm_gap 0
    local qm_nout 0
    mata: qm_run("`varlist'", "`tv'", "`touse'", "`from'", "`to'", "`method'", `wd')

    if `qm_gap' == 1 {
        display as error "The dates must be in order, one after the other, with no gaps and no repeats."
        capture mata: mata drop QM_RES
        exit 459
    }

    * ---------- build the new dataset ----------
    quietly clear
    quietly set obs `qm_nout'
    quietly generate double `newdate' = .
    foreach v of local varlist {
        quietly generate double `v' = .
    }
    mata: st_store(., ("`newdate'", tokens("`varlist'")), QM_RES)
    capture mata: mata drop QM_RES

    foreach v of local varlist {
        if `"`lab_`v''"' != "" label variable `v' `"`lab_`v''"'
    }

    if "`to'" == "quarterly" {
        format `newdate' %tq
        capture tsset `newdate', quarterly
    }
    else if "`to'" == "monthly" {
        format `newdate' %tm
        capture tsset `newdate', monthly
    }
    else {
        format `newdate' %td
        capture tsset `newdate', daily delta(7)
    }

    display as text "quadmatch: `nlow' `from' observations  ->  `qm_nout' `to' observations (method: `method')"
end


version 14.0
mata:
mata set matastrict on

// x mod y, always zero or positive
real scalar qm_fl(real scalar x, real scalar y)
{
    return(x - y*floor(x/y))
}

// Stata daily date (days since 01jan1960) for year y, month m, day d
real scalar qm_days(real scalar y, real scalar m, real scalar d)
{
    real scalar era, yoe, mp, doy, doe, yy

    yy = y
    if (m <= 2) yy = yy - 1
    era = floor(yy/400)
    yoe = yy - era*400
    mp  = (m > 2 ? m - 3 : m + 9)
    doy = floor((153*mp + 2)/5) + d - 1
    doe = yoe*365 + floor(yoe/4) - floor(yoe/100) + doy
    return(era*146097 + doe - 719468 + 3653)
}

// first day of Stata month number m (%tm value)
real scalar qm_mstart(real scalar m)
{
    real scalar yr, mo

    yr = 1960 + floor(m/12)
    mo = m - 12*floor(m/12) + 1
    return(qm_days(yr, mo, 1))
}

// first and last day of one low-frequency period
real rowvector qm_bounds(real scalar x, string scalar from)
{
    if (from == "annual") {
        return((qm_days(x,1,1), qm_days(x+1,1,1) - 1))
    }
    if (from == "quarterly") {
        return((qm_mstart(3*x), qm_mstart(3*(x+1)) - 1))
    }
    return((qm_mstart(x), qm_mstart(x+1) - 1))
}

// the quadratic-match calculation for one series
real colvector qm_core(real colvector y, real scalar k, string scalar method,
                       real colvector sizes)
{
    real scalar n, i, j, equal, t0, blk
    real colvector targets, yh, starts, idx, L, coef, t, tb
    real matrix Amat

    n = rows(y)
    equal = all(sizes :== k)
    if (equal & method == "sum") targets = y / k
    else                         targets = y

    starts = 0 \ runningsum(sizes)
    yh = J(starts[n+1], 1, .)

    for (i = 1; i <= n; i++) {
        if (i == 1) {
            idx = (1 \ 2 \ 3)
            blk = 0
        }
        else if (i == n) {
            idx = ((n-2) \ (n-1) \ n)
            blk = 2
        }
        else {
            idx = ((i-1) \ i \ (i+1))
            blk = 1
        }
        L = targets[idx]
        Amat = J(3, 3, 0)

        if (equal) {
            for (j = 1; j <= 3; j++) {
                t = (((j-1)*k) :: (j*k - 1))
                Amat[j,1] = mean(t:^2)
                Amat[j,2] = mean(t)
                Amat[j,3] = 1
            }
            tb = ((blk*k) :: ((blk+1)*k - 1))
        }
        else {
            t0 = starts[idx[1]]
            for (j = 1; j <= 3; j++) {
                t = ((starts[idx[j]] :: (starts[idx[j]+1] - 1)) :- t0)
                if (method == "sum") {
                    Amat[j,1] = sum(t:^2)
                    Amat[j,2] = sum(t)
                    Amat[j,3] = rows(t)
                }
                else {
                    Amat[j,1] = mean(t:^2)
                    Amat[j,2] = mean(t)
                    Amat[j,3] = 1
                }
            }
            tb = ((starts[i] :: (starts[i+1] - 1)) :- t0)
        }

        coef = lusolve(Amat, L)
        yh[|starts[i]+1, 1 \ starts[i+1], 1|] = coef[1]*(tb:^2) :+ coef[2]*tb :+ coef[3]
    }
    return(yh)
}

// main routine: reads the data, builds dates, runs qm_core for each series
void qm_run(string scalar vars, string scalar tvar, string scalar tousevar,
            string scalar from, string scalar to, string scalar method,
            real scalar wd)
{
    external real matrix QM_RES
    real matrix Y, R
    real colvector low, p, sizes, dates, fstart
    real rowvector bd
    real scalar n, nv, i, c, k, first, s, e, f, cnt, pos, wdd

    Y   = st_data(., tokens(vars), tousevar)
    low = st_data(., tvar, tousevar)
    p   = order(low, 1)
    low = low[p]
    Y   = Y[p, .]
    n   = rows(low)
    nv  = cols(Y)

    // dates must follow one after the other
    if (any((low[|2,1 \ n,1|] - low[|1,1 \ n-1,1|]) :!= 1)) {
        st_local("qm_gap", "1")
        return
    }

    if (to == "weekly") {
        wdd    = wd
        sizes  = J(n, 1, .)
        fstart = J(n, 1, .)
        for (i = 1; i <= n; i++) {
            bd = qm_bounds(low[i], from)
            s = bd[1]
            e = bd[2]
            // default weekday = weekday of the first day of the first period
            if (i == 1 & wdd < 0) wdd = qm_fl(s + 5, 7)
            f = s + qm_fl(wdd - qm_fl(s + 5, 7), 7)
            cnt = (f > e ? 0 : floor((e - f)/7) + 1)
            sizes[i]  = cnt
            fstart[i] = f
        }
        dates = J(sum(sizes), 1, .)
        pos = 0
        for (i = 1; i <= n; i++) {
            if (sizes[i] > 0) {
                dates[|pos+1, 1 \ pos+sizes[i], 1|] = fstart[i] :+ 7*(0 :: (sizes[i] - 1))
                pos = pos + sizes[i]
            }
        }
        k = (from == "annual" ? 52 : (from == "quarterly" ? 13 : 4))
    }
    else {
        if (from == "annual" & to == "quarterly") {
            k = 4
            first = (low[1] - 1960)*4
        }
        else if (from == "annual" & to == "monthly") {
            k = 12
            first = (low[1] - 1960)*12
        }
        else {
            k = 3
            first = 3*low[1]
        }
        sizes = J(n, 1, k)
        dates = first :+ (0 :: (n*k - 1))
    }

    R = J(rows(dates), nv + 1, .)
    R[., 1] = dates
    for (c = 1; c <= nv; c++) {
        R[., c+1] = qm_core(Y[., c], k, method, sizes)
    }
    QM_RES = R
    st_local("qm_nout", strofreal(rows(R), "%12.0f"))
}

end
