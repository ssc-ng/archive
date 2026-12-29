*! x13seas 1.0.0  26dec2026
*! Seasonal adjustment with X-13ARIMA-SEATS (modelled on the R package seasonal)
*! Muili Hamid Adebayo <hamidmuili@gmail.com>
program define x13seas, rclass
    version 17.0

    * private working folder; always removed at the end
    tempfile stub
    local wd "`stub'_x13"
    mkdir "`wd'"
    local here "`c(pwd)'"

    capture noisily _x13seas_run `"`wd'"' `0'
    local rc = _rc
    return add
    quietly cd `"`here'"'
    local files : dir `"`wd'"' files "*"
    foreach f of local files {
        capture erase `"`wd'/`f'"'
    }
    capture rmdir `"`wd'"'
    exit `rc'
end

program define _x13seas_run, rclass
    version 17.0
    gettoken wd 0 : 0
    local here "`c(pwd)'"

    syntax varname(numeric) [if] [in] [, X11 TRANsform(string) ARIMA(string)   ///
        REGVARS(string) AICtest(string) NOAICtest NOOUTlier                    ///
        XReg(varlist numeric) XREGType(string) FORecast(integer 0) MISSing     ///
        ADD(string asis) GENerate(name) REPLACE PLOT SAVEDir(string)           ///
        X13path(string) NOSUMmary]

    marksample touse, novarlist
    local y `varlist'

    * ---- time settings ----
    capture quietly tsset
    if _rc {
        display as error "data are not tsset; use -tsset datevar- first"
        exit 459
    }
    local t     `r(timevar)'
    local panel `r(panelvar)'
    local fmt : format `t'
    if substr("`fmt'", 1, 3) == "%tm" local freq 12
    else if substr("`fmt'", 1, 3) == "%tq" local freq 4
    else {
        display as error "`t' must be monthly (%tm) or quarterly (%tq)"
        exit 459
    }

    tempvar pan
    quietly generate byte `pan' = 1
    if "`panel'" != "" {
        quietly summarize `panel' if `touse'
        if r(min) != r(max) {
            display as error "panel data: select one panel with -if `panel'==...-"
            exit 459
        }
        quietly replace `pan' = (`panel' == r(min))
    }

    * drop missing values at the start and end of the series
    quietly summarize `t' if `touse' & !missing(`y')
    if r(N) == 0 error 2000
    local tmin = r(min)
    local tmax = r(max)
    quietly replace `touse' = 0 if !inrange(`t', `tmin', `tmax')

    quietly count if `touse'
    local N = r(N)
    if `N' != `tmax' - `tmin' + 1 {
        display as error "there are gaps in the dates; see -help tsfill-"
        exit 459
    }
    quietly count if `touse' & missing(`y')
    if r(N) > 0 & "`missing'" == "" {
        display as error "missing values inside the series; add the missing option"
        exit 416
    }
    if `N' / `freq' > 85 {
        display as error "X-13 cannot handle more than 85 years of data"
        exit 459
    }

    * ---- names of new variables ----
    local gen `generate'
    if "`gen'" == "" local gen `y'
    local newvars final trend seasonal irregular adjfac outlier
    foreach s of local newvars {
        if "`replace'" == "" confirm new variable `gen'_`s'
        else confirm name `gen'_`s'
    }

    * ---- find the X-13 program ----
    _x13seas_find `"`x13path'"'
    local exe `"`r(exe)'"'

    * ---- collect the X-13 options (spec.argument=value) ----
    local n 0
    local ++n
    local it`n' `"series.title="x13seas""'
    local ++n
    local it`n' `"series.file="iofile.dta""'
    local ++n
    local it`n' `"series.format="datevalue""'
    local ++n
    local it`n' `"series.period=`freq'"'

    if "`transform'" == "" local transform auto
    local ++n
    local it`n' `"transform.function=`transform'"'

    if "`x11'" != "" {
        local ++n
        local it`n' `"x11"'
    }
    else {
        local ++n
        local it`n' `"seats.noadmiss=yes"'
    }

    if "`aictest'" == "" local aictest "td easter"
    if "`noaictest'" == "" {
        local ++n
        local it`n' `"regression.aictest=`aictest'"'
    }
    if "`regvars'" != "" {
        local ++n
        local it`n' `"regression.variables=`regvars'"'
    }
    if "`nooutlier'" == "" {
        local ++n
        local it`n' `"outlier"'
    }
    local ++n
    if "`arima'" != "" local it`n' `"arima.model=`arima'"'
    else local it`n' `"automdl"'

    if `forecast' > 0 {
        local ++n
        local it`n' `"forecast.maxlead=`forecast'"'
        local ++n
        local it`n' `"forecast.save=forecasts"'
    }

    if "`xreg'" != "" {
        local xspec regression
        if strpos(`"`add'"', "x11regression") local xspec x11regression
        local ++n
        local it`n' `"`xspec'.user=`xreg'"'
        local ++n
        local it`n' `"`xspec'.file="iofile_xreg.dta""'
        local ++n
        local it`n' `"`xspec'.format="datevalue""'
        if "`xregtype'" != "" {
            local ++n
            local it`n' `"`xspec'.usertype=`xregtype'"'
        }
    }

    * user options come last, so they override the ones above
    foreach item of local add {
        local ++n
        local it`n' `"`item'"'
    }

    * ---- write the input files and run X-13 ----
    quietly cd `"`wd'"'
    mata: x13s_dat("iofile.dta", "`y'", "`t'", "`touse'", `freq')
    if "`xreg'" != "" {
        tempvar xuse
        quietly generate byte `xuse' = `pan'
        markout `xuse' `xreg'
        mata: x13s_dat("iofile_xreg.dta", "`xreg'", "`t'", "`xuse'", `freq')
    }
    mata: x13s_spc("iofile.spc", `n')

    shell "`exe'" iofile -n -s

    * ---- check the results ----
    mata: st_local("isx11", strofreal(x13s_has("iofile.spc", "x11")))
    if `isx11' {
        local method X11
        local codes d11 d12 d10 d13 d16
    }
    else {
        local method SEATS
        local codes s11 s12 s10 s13 s16
    }
    local ok 1
    foreach f in udg `codes' {
        capture confirm file "iofile.`f'"
        if _rc local ok 0
    }
    if !`ok' {
        display as error "X-13 could not process the model. Messages from X-13:"
        mata: x13s_messages()
        display as text _n "Specification file sent to X-13:"
        type "iofile.spc"
        if "`savedir'" != "" _x13seas_copy `"`wd'"' `"`savedir'"' `"`here'"'
        exit 459
    }

    * ---- bring the series into Stata ----
    * final = saa (when force is used), otherwise the adjusted series
    local first : word 1 of `codes'
    capture confirm file "iofile.saa"
    if !_rc local first saa
    gettoken skip rest : codes
    local codes2 `first' `rest'

    local i 0
    foreach s in final trend seasonal irregular adjfac {
        local ++i
        local code : word `i' of `codes2'
        if "`replace'" != "" capture drop `gen'_`s'
        quietly generate double `gen'_`s' = .
        mata: x13s_fill("iofile.`code'", "`gen'_`s'", "`t'", "`touse'", `freq')
    }
    label variable `gen'_final     "`y': seasonally adjusted (`method')"
    label variable `gen'_trend     "`y': trend"
    label variable `gen'_seasonal  "`y': seasonal component"
    label variable `gen'_irregular "`y': irregular component"
    label variable `gen'_adjfac    "`y': adjustment factor"

    if "`replace'" != "" capture drop `gen'_outlier
    quietly generate str4 `gen'_outlier = ""
    label variable `gen'_outlier "`y': outlier type"
    mata: x13s_outliers("iofile.est", "`gen'_outlier", "`t'", "`touse'", `freq')

    * ---- diagnostics ----
    mata: x13s_diag("iofile.udg")
    if "`transform'" == "auto" {
        if strpos("`aictrans'", "Log") local transform log
        else local transform none
    }

    tempname coef fc
    mata: x13s_coef("iofile.est", "`coef'")

    if `forecast' > 0 {
        capture confirm file "iofile.fct"
        if !_rc mata: x13s_matrix("iofile.fct", "`fc'", `freq')
    }

    if "`nosummary'" == "" {
        display _n as text "`method' seasonal adjustment of " as result "`y'"
        display as text "ARIMA model: " as result "`arimamdl'" ///
            as text "   Obs: " as result `N' as text "   Transform: " as result "`transform'"
        display as text "AICc: " as result %10.3f `aicc' as text "   BIC: " as result %10.3f `bic'
        display as text "QS test for seasonality in adjusted series: " ///
            as result %8.3f `qs' as text "  (p = " as result %5.3f `qs_p' as text ")"
        capture confirm matrix `coef'
        if !_rc {
            matlist `coef', format(%11.5f) title("Coefficients") rowtitle("Term")
        }
        mata: x13s_warnings()
    }

    if "`savedir'" != "" {
        _x13seas_copy `"`wd'"' `"`savedir'"' `"`here'"'
    }

    if "`plot'" != "" {
        twoway (tsline `y' `gen'_final if `touse'), ///
            title("Original and adjusted series") ytitle("")
    }

    * ---- returned results ----
    return scalar N    = `N'
    return scalar aicc = `aicc'
    return scalar bic  = `bic'
    return scalar qs   = `qs'
    return scalar qs_p = `qs_p'
    return local arima     "`arimamdl'"
    return local transform "`transform'"
    return local method    "`method'"
    capture confirm matrix `coef'
    if !_rc return matrix coef = `coef'
    capture confirm matrix `fc'
    if !_rc return matrix forecast = `fc'
end

* copy all X-13 files to a folder chosen by the user
program define _x13seas_copy
    args wd dest base
    mata: st_local("dest", x13s_abs(st_local("dest"), st_local("base")))
    capture mkdir `"`dest'"'
    local files : dir `"`wd'"' files "*"
    foreach f of local files {
        copy `"`wd'/`f'"' `"`dest'/`f'"', replace
    }
    display as text `"X-13 files copied to `dest'"'
end

* locate x13ashtml: x13path() option, then global X13PATH, then PERSONAL/x13
program define _x13seas_find, rclass
    args path
    local here "`c(pwd)'"
    if `"`path'"' == "" local path `"$X13PATH"'
    if `"`path'"' == "" local path `"`c(sysdir_personal)'x13"'
    mata: st_local("path", x13s_abs(st_local("path"), st_local("here")))
    foreach c in "/x13ashtml.exe" "/x13ashtml/x13ashtml.exe" "/x13ashtml/bin/x13ashtml" "/x13ashtml" "" {
        capture confirm file `"`path'`c'"'
        if !_rc {
            return local exe `"`path'`c'"'
            exit
        }
    }
    display as error "X-13 program not found. Run -x13seas_setup- once, or use x13path()."
    exit 601
end

version 17.0
mata:

string scalar x13s_home()
{
    stata("local x13s_h : environment HOME")
    return(st_local("x13s_h"))
}

// make a path absolute and expand "~"
string scalar x13s_abs(string scalar p, string scalar base)
{
    string scalar q
    q = p
    if (substr(q, 1, 1) == "~") q = x13s_home() + substr(q, 2, .)
    if (substr(q, 1, 1) != "/" & substr(q, 1, 1) != "\" & substr(q, 2, 1) != ":") q = base + "/" + q
    return(q)
}

// data file in X-13 "datevalue" format: year period values
void x13s_dat(string scalar file, string scalar vars, string scalar tvar,
              string scalar touse, real scalar freq)
{
    real matrix X
    real colvector t, o
    real scalar fh, i, j
    string scalar line

    t = st_data(., tvar, touse)
    X = st_data(., tokens(vars), touse)
    o = order(t, 1)
    fh = fopen(file, "w")
    for (i = 1; i <= rows(o); i++) {
        line = strofreal(1960 + floor(t[o[i]] / freq)) + " " +
               strofreal(mod(t[o[i]], freq) + 1)
        for (j = 1; j <= cols(X); j++) {
            line = line + " " + (X[o[i], j] >= . ? "-99999" :
                   strtrim(strofreal(X[o[i], j], "%21.0g")))
        }
        fput(fh, line)
    }
    fclose(fh)
}

// add or replace one spec.argument in the list S (spec, argument, value)
void x13s_set(string matrix S, string scalar spec, string scalar arg,
              string scalar val, real scalar merge)
{
    real scalar i, k
    string rowvector a

    k = 0
    for (i = 1; i <= rows(S); i++) {
        if (S[i, 1] == spec & S[i, 2] == arg) k = i
    }
    if (k == 0) {
        S = S \ (spec, arg, val)
        return
    }
    if (arg == "") return
    if (merge) {
        a = tokens(subinstr(subinstr(S[k, 3], "(", " "), ")", " ") + " " +
                   subinstr(subinstr(val, "(", " "), ")", " "))
        S[k, 3] = ""
        for (i = 1; i <= cols(a); i++) {
            if (!anyof(tokens(S[k, 3]), a[i])) S[k, 3] = strtrim(S[k, 3] + " " + a[i])
        }
    }
    else S[k, 3] = val
}

real scalar x13s_hasspec(string matrix S, string scalar spec)
{
    return(rows(S) ? anyof(S[., 1], spec) : 0)
}

void x13s_drop(string matrix S, string scalar spec)
{
    if (x13s_hasspec(S, spec)) S = select(S, S[., 1] :!= spec)
}

// build and write the specification (.spc) file
void x13s_spc(string scalar file, real scalar n)
{
    string matrix S
    string scalar item, key, val, spec, arg, v, line
    string colvector specs
    real scalar i, j, p, fh

    S = J(0, 3, "")
    for (i = 1; i <= n; i++) {
        item = st_local("it" + strofreal(i))
        p = strpos(item, "=")
        key = strtrim(p ? substr(item, 1, p - 1) : item)
        val = strtrim(p ? substr(item, p + 1, .) : "")
        p = strpos(key, ".")
        spec = strlower(p ? substr(key, 1, p - 1) : key)
        arg  = strlower(p ? substr(key, p + 1, .) : "")
        x13s_set(S, spec, "", "", 0)
        if (arg != "") x13s_set(S, spec, arg, val, 0)
    }

    if (x13s_hasspec(S, "arima")) {
        x13s_drop(S, "automdl")
        x13s_drop(S, "pickmdl")
    }
    if (x13s_hasspec(S, "pickmdl")) x13s_drop(S, "automdl")
    if (x13s_hasspec(S, "x11")) x13s_drop(S, "seats")

    x13s_set(S, "estimate", "", "", 0)
    x13s_set(S, "estimate", "save", "model estimates residuals", 1)
    x13s_set(S, "spectrum", "", "", 0)
    x13s_set(S, "spectrum", "print", "qs", 1)
    x13s_set(S, "transform", "print", "aictransform", 1)
    if (x13s_hasspec(S, "seats"))   x13s_set(S, "seats", "save", "s10 s11 s12 s13 s16 s18", 1)
    if (x13s_hasspec(S, "x11"))     x13s_set(S, "x11", "save", "d10 d11 d12 d13 d16 e18", 1)
    if (x13s_hasspec(S, "automdl")) x13s_set(S, "automdl", "print", "bestfivemdl", 1)
    if (x13s_hasspec(S, "force"))   x13s_set(S, "force", "save", "saa", 1)

    specs = ("series" \ "transform")
    for (i = 1; i <= rows(S); i++) {
        if (!anyof(specs, S[i, 1])) specs = specs \ S[i, 1]
    }

    fh = fopen(file, "w")
    for (j = 1; j <= rows(specs); j++) {
        fput(fh, specs[j] + "{")
        for (i = 1; i <= rows(S); i++) {
            if (S[i, 1] != specs[j] | S[i, 2] == "" | S[i, 3] == "") continue
            v = S[i, 3]
            if ((strpos(v, " ") | strpos(v, ",")) & !anyof(("(", "[", char(34)), substr(v, 1, 1))) {
                v = "(" + v + ")"
            }
            line = "  " + S[i, 2] + " = " + v
            // X-13 limits the length of a line
            while (strlen(line) > 120) {
                p = 120
                while (p > 20 & substr(line, p, 1) != " ") p--
                if (p <= 20) break
                fput(fh, substr(line, 1, p - 1))
                line = "    " + substr(line, p + 1, .)
            }
            fput(fh, line)
        }
        fput(fh, "}")
        fput(fh, "")
    }
    fclose(fh)
}

real scalar x13s_has(string scalar file, string scalar text)
{
    return(any(strpos(cat(file), text + char(123)) :== 1))
}

string rowvector x13s_split(string scalar line)
{
    transmorphic t
    t = tokeninit(char(9), "", "")
    tokenset(t, line)
    return(tokengetall(t))
}

real scalar x13s_num(string scalar s)
{
    string scalar q
    q = strtrim(s)
    if (substr(q, 1, 1) == "+") q = substr(q, 2, .)
    return(strtoreal(q))
}

// read an X-13 series table as (Stata date, values)
real matrix x13s_read(string scalar file, real scalar freq)
{
    string colvector L
    string rowvector c
    real matrix M
    real rowvector r
    real scalar i, j

    L = cat(file)
    M = J(0, 0, .)
    for (i = 3; i <= rows(L); i++) {
        c = x13s_split(L[i])
        if (cols(c) < 2) continue
        if (strlen(strtrim(c[1])) != 6) continue
        r = J(1, cols(c), .)
        r[1] = (strtoreal(substr(strtrim(c[1]), 1, 4)) - 1960) * freq +
               strtoreal(substr(strtrim(c[1]), 5, 2)) - 1
        for (j = 2; j <= cols(c); j++) {
            r[j] = x13s_num(c[j])
            if (r[j] == -999) r[j] = .
        }
        M = rows(M) ? (M \ r) : r
    }
    return(M)
}

void x13s_fill(string scalar file, string scalar var, string scalar tvar,
               string scalar touse, real scalar freq)
{
    real matrix M
    real colvector t, u, y
    real scalar i, j

    M = x13s_read(file, freq)
    st_view(t, ., tvar)
    st_view(u, ., touse)
    st_view(y, ., var)
    for (i = 1; i <= rows(t); i++) {
        if (!u[i]) continue
        for (j = 1; j <= rows(M); j++) {
            if (M[j, 1] == t[i]) y[i] = M[j, 2]
        }
    }
}

void x13s_matrix(string scalar file, string scalar name, real scalar freq)
{
    real matrix M

    M = x13s_read(file, freq)
    if (!rows(M)) return
    st_matrix(name, M)
    if (cols(M) == 4) {
        st_matrixcolstripe(name, (J(4, 1, ""), ("date" \ "forecast" \ "lowerci" \ "upperci")))
    }
}

// read the estimated coefficients: names and (estimate, std. error)
void x13s_est(string scalar file, string colvector names, real matrix B)
{
    string colvector L
    string rowvector c
    string scalar section, name
    real scalar i, header, a

    names = J(0, 1, "")
    B = J(0, 2, .)
    if (!fileexists(file)) return
    L = cat(file)
    section = ""
    header = 0
    for (i = 1; i <= rows(L); i++) {
        if (substr(L[i], 1, 1) == char(36)) {
            section = strtrim(L[i])
            header = 0
            continue
        }
        a = strpos(section, char(36) + "arima" + char(36) + "estimates") == 1
        if (!a & strpos(section, char(36) + "regression" + char(36) + "estimates") != 1) continue
        if (!header) {
            header = 1
            continue
        }
        if (substr(L[i], 1, 1) == "-") continue
        c = x13s_split(L[i])
        if (cols(c) < (a ? 6 : 4)) continue
        name = a ? c[1] + "_" + c[2] + "_" + c[4] : c[2]
        names = names \ name
        B = B \ (x13s_num(c[a ? 5 : 3]), x13s_num(c[a ? 6 : 4]))
    }
}

void x13s_coef(string scalar file, string scalar mname)
{
    string colvector names
    real matrix B, R
    real colvector z, p
    real scalar i

    x13s_est(file, names, B)
    if (!rows(B)) return
    z = B[., 1] :/ editvalue(B[., 2], 0, .)
    p = 2 * normal(-abs(z))
    for (i = 1; i <= rows(z); i++) {
        if (z[i] >= .) p[i] = .
    }
    R = (B, z, p)
    // Stata matrix names cannot hold dots or brackets
    for (i = 1; i <= rows(names); i++) {
        names[i] = substr(ustrregexra(names[i], "[^A-Za-z0-9_]", "_"), 1, 32)
    }
    st_matrix(mname, R)
    st_matrixrowstripe(mname, (J(rows(names), 1, ""), names))
    st_matrixcolstripe(mname, (J(4, 1, ""), ("coef" \ "se" \ "z" \ "p")))
}

void x13s_outliers(string scalar file, string scalar var, string scalar tvar,
                   string scalar touse, real scalar freq)
{
    string colvector names
    real matrix B
    real colvector t, u
    real scalar i, k, per, date
    string scalar s, type

    x13s_est(file, names, B)
    t = st_data(., tvar)
    u = st_data(., touse)
    for (i = 1; i <= rows(names); i++) {
        if (!regexm(names[i], "^(AO|LS|TC|SO)[0-9][0-9][0-9][0-9]\.[A-Za-z0-9]+" + char(36))) continue
        type = substr(names[i], 1, 2)
        s = strlower(substr(names[i], 8, .))
        per = strtoreal(s)
        if (per >= .) per = (strpos("janfebmaraprmayjunjulaugsepoctnovdec", s) + 2) / 3
        date = (strtoreal(substr(names[i], 3, 4)) - 1960) * freq + per - 1
        for (k = 1; k <= rows(t); k++) {
            if (u[k] & t[k] == date) st_sstore(k, var, type)
        }
    }
}

// selected diagnostics from the .udg file into local macros
void x13s_diag(string scalar file)
{
    string colvector L
    string rowvector w
    string scalar key, val
    real scalar i, p

    st_local("aicc", ".")
    st_local("bic", ".")
    st_local("qs", ".")
    st_local("qs_p", ".")
    L = cat(file)
    for (i = 1; i <= rows(L); i++) {
        p = strpos(L[i], ":")
        if (!p) continue
        key = strtrim(substr(L[i], 1, p - 1))
        val = strtrim(substr(L[i], p + 1, .))
        if (key == "aicc" | key == "bic") st_local(key, strofreal(x13s_num(val), "%21.0g"))
        if (key == "aictrans" | key == "arimamdl") st_local(key, val)
        if (key == "qssadj") {
            w = tokens(val)
            if (cols(w) == 2) {
                st_local("qs", w[1])
                st_local("qs_p", w[2])
            }
        }
    }
}

// print the paragraphs of the X-13 error file that contain a given word
void x13s_print(string scalar kind)
{
    string colvector L
    string scalar file, s, block
    real scalar i

    file = fileexists("iofile_err.html") ? "iofile_err.html" : "iofile.err"
    if (!fileexists(file)) return
    L = cat(file) \ ""
    block = ""
    for (i = 1; i <= rows(L); i++) {
        s = ustrregexra(L[i], "<[^>]*>", "")
        s = subinstr(subinstr(subinstr(s, "&lt;", "<"), "&gt;", ">"), "&amp;", "&")
        s = subinstr(s, "&nbsp;", " ")
        s = strtrim(s)
        if (s != "") block = block + " " + s
        else {
            if (strpos(block, kind + ":")) printf("{txt}%s\n", strtrim(block))
            block = ""
        }
    }
}

void x13s_messages()
{
    x13s_print("ERROR")
}

void x13s_warnings()
{
    x13s_print("WARNING")
}

end
