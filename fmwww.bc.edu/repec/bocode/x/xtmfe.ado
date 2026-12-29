*! xtmfe version 0.0.1 - GMM estimators for fixed T dynamic panel data model
*			 with multifactor errors and endogenous regressor
*! Author: Manh Hoang-Ba, hbmanh9492@gmail.com
*! Version history:
*  28-dec-2026 ver 0.0.1 - first-time contribution

* ==============================================================================

program define xtmfe, eclass sortpreserve
    version 12.0
    if replay() {
        if "`e(cmd)'" != "xtmfe" {
            error 301
        }
        syntax [, Level(cilevel)]
        xtmfe_disp, level(`level')
        exit
    }
    syntax varlist(min=2 fv ts) [if] [in] [fweight aweight pweight] [, EST(string) STEP(string) SUBSET(integer 0) ///
        NRAND(integer 2) NNUIS(integer 2) NOALS SEED(integer -1) W1(string) CHECKRANK NFactors(integer 1) LMAX(integer 0) LCRIT(string) RHO(real 0.75) ///
        MAXITER(integer 400) Level(cilevel) Robust CLuster(varname) NOWINDmeijer SMall * ]

    // ---- options
    local elist "`est'"
    if "`elist'" == "" | "`elist'" == "all" {
        local elist "lin qld qd fivu fivr proj"
    }
    foreach e of local elist {
        if !inlist("`e'", "lin", "qld", "qd", "fivu", "fivr", "proj") {
            di as error "est() must contain lin, qld, qd, fivu, fivr, proj or all"
            exit 198
        }
    }
    if `nfactors' < 1 {
        di as error "nfactors() must be a positive integer"
        exit 198
    }
    // ---- automatic selection of the number of factors (lmax)
    local auto = (`lmax' > 0)
    local lc = lower("`lcrit'")
    if `auto' == 0 & "`lc'" != "" {
        di as error "lcrit() requires lmax()"
        exit 198
    }
    if `auto' {
        if `lmax' < 2 {
            di as error "lmax() must be at least 2"
            exit 198
        }
        if "`lc'" == "" {
            local lc "bic"
        }
        if !inlist("`lc'", "bic", "bic2", "er", "gr") {
            di as error "lcrit() must be bic, bic2, er or gr"
            exit 198
        }
        if `rho' <= 0 {
            di as error "rho() must be positive"
            exit 198
        }
        if `nfactors' > 1 {
            di as text "note: nfactors() is ignored when lmax() is specified"
        }
    }
    if `nfactors' > 1 | `lmax' > 1 {
        // multi-factor models: qld only in this version (qd is one-factor by construction)
        local expl = ("`est'" != "" & "`est'" != "all")
        local e2 ""
        foreach e of local elist {
            if "`e'" == "lin" | "`e'" == "qld" | "`e'" == "fivu" | "`e'" == "fivr" | "`e'" == "proj" {
                local e2 "`e2' `e'"
            }
            else if `expl' {
                if "`e'" == "qd" {
                    di as error "qd supports only one factor: use nfactors(1)"
                }
                else {
                    di as error "nfactors() > 1 is not yet available for `e' (all estimators except qd support it)"
                }
                exit 198
            }
        }
        local elist = strtrim("`e2'")
        if `expl' == 0 {
            di as text "note: more than one factor allowed: qd is not estimated (it is one-factor by construction)"
        }
    }
    local step "`step'"
    if "`step'" == "" {
        local step "2"
    }
    if !inlist("`step'", "1", "2", "cue") {
        di as error "step() must be 1, 2 or cue"
        exit 198
    }
    local stepc = 2
    if "`step'" == "1" {
        local stepc = 1
    }
    if "`step'" == "cue" {
        local stepc = 3
    }
    local w1c = 0
    if "`w1'" == "zz" {
        local w1c = 1
    }
    else if "`w1'" == "id" {
        local w1c = 2
    }
    else if "`w1'" != "" {
        di as error "w1() must be zz or id"
        exit 198
    }
    if `subset' < 0 | `nrand' < 0 | `nnuis' < 0 {
        di as error "subset(), nrand() and nnuis() must be non-negative"
        exit 198
    }
    local xtmfe_als = ("`noals'" == "")
    local chk = ("`checkrank'" != "")
    // variance options: robust / cluster() request the Windmeijer (2005) corrected two-step variance
    // pweights imply robust standard errors
    local rob = ("`robust'" != "" | "`cluster'" != "" | "`weight'" == "pweight")
    if "`nowindmeijer'" != "" & `rob' == 0 {
        di as error "nowindmeijer requires robust or cluster()"
        exit 198
    }
    local wc = (`rob' & "`nowindmeijer'" == "")
    // small: finite-sample adjustment of the variance, t / F inference
    local small = ("`small'" != "")
    if `seed' >= 0 {
        cap set rng mt64
        set seed `seed'
    }

    // ---- panel structure and classification of the terms in the varlist
    gettoken dep rest : varlist
    // the dependent variable may carry time-series operators but it cannot be a factor variable
    local depfv = (strpos("`dep'", "#") > 0)
    if regexm("`dep'", "(^|\.)(i|c|ib[0-9]*|ibn)\.") | regexm("`dep'", "^[0-9]+b?n?\.") {
        local depfv = 1
    }
    cap tsrevar `dep'
    local deprc = _rc
    local depv "`r(varlist)'"
    if `depfv' | `deprc' {
        di as error "the dependent variable cannot be a factor variable"
        exit 198
    }
    if `: word count `depv'' != 1 {
        di as error "the dependent variable must be a single variable"
        exit 198
    }
    cap confirm numeric variable `depv'
    if _rc {
        di as error "the dependent variable must be numeric"
        exit 198
    }
    qui _xt, trequired
    local ivar "`r(ivar)'"
    local tvar "`r(tvar)'"
    qui xtset
    local delta = r(tdelta)

    cap fvexpand `rest'
    if _rc == 0 {
        local _exp "`r(varlist)'"
    }
    else {
        local _exp "`rest'"
    }
    local depl = lower("`dep'")
    local lagtm ""
    local lagnm ""
    local covtm ""
    local skipped ""
    foreach t of local _exp {
        local isl = 0
        if regexm(lower("`t'"), "^l([0-9]*)\.(.+)$") {
            local ln = regexs(1)
            local lv = regexs(2)
            if "`lv'" == "`depl'" {
                local isl = 1
                if "`ln'" == "" {
                    local ln = 1
                }
                local lagtm "`lagtm' `t'"
                local lagnm "`lagnm' `ln'"
            }
        }
        // (terms that are not lags of y are classified below, after marksample, using Stata's own rules)
    }
    local lagtm = strtrim("`lagtm'")
    local lagnm = strtrim("`lagnm'")
    local covtm = strtrim("`covtm'")
    local np : word count `lagnm'
    if `np' == 0 {
        di as error "specify at least one lag of the dependent variable in the varlist, e.g. xtmfe `dep' L.`dep' ..."
        exit 198
    }
    local Pm = 0
    foreach n of local lagnm {
        if `n' == 0 {
            di as error "L0.`dep' is not allowed"
            exit 198
        }
        if `n' > `Pm' {
            local Pm = `n'
        }
    }
    local dup : list dups lagnm
    if "`dup'" != "" {
        di as error "a lag of the dependent variable is listed more than once"
        exit 198
    }

    // ---- estimation sample: marksample on the full varlist (rows with all lags/regressors available)
    marksample touse
    qui count if `touse'
    local nobs = r(N)
    if `nobs' == 0 {
        di as error "no observations"
        exit 2000
    }
    // ---- weights: constant within group; fweight = number of copies of the group
    local wtype "`weight'"
    local wvar ""
    if "`weight'" != "" {
        tempvar wv wlo whi
        qui gen double `wv' `exp' if `touse'
        qui bysort `ivar': egen double `wlo' = min(`wv') if `touse'
        qui bysort `ivar': egen double `whi' = max(`wv') if `touse'
        qui count if `touse' & `wlo' != `whi'
        if r(N) > 0 {
            di as error "weights must be constant within `ivar'"
            exit 459
        }
        if "`weight'" == "fweight" {
            qui count if `touse' & `wv' != round(`wv')
            if r(N) > 0 {
                di as error "may not use noninteger frequency weights"
                exit 401
            }
            qui summarize `wv' if `touse', meanonly
            local nobs = r(sum)
        }
        local wvar "`wv'"
    }
    // ---- base/omitted terms of the varlist
    // Goal: (i) expand the factor-variable / time-series terms of the regressors on the estimation
    // sample, (ii) find which expanded columns are base levels or omitted because of collinearity
    // (with the constant), (iii) keep the others as the covariates.  -_rmcoll, expand- is the
    // official routine for this: it applies the same factor-variable and collinearity rules as the
    // estimation commands and marks base levels (b / bn) and omitted columns (o) in the names.
    // -_ms_omit_info- then reads the flags exactly as it does for e(b): terms such as 1bn.grp#c.x
    // (c.x#i.grp, no main effect of x) are NOT omitted and stay; 1b.grp#co.x (c.x##i.grp) and true
    // base levels such as 1b.grp are omitted and dropped.
    local covtm ""
    local skipped ""
    local skcan ""
    local skcoll ""
    local covcan ""
    local skcolo ""
    local skbase ""
    qui cap _rmcoll `rest' if `touse', expand
    local rrc = _rc
    if `rrc' {
        di as error "could not classify the terms of the varlist (_rmcoll failed, rc = `rrc')"
        exit `rrc'
    }
    local cn0 "`r(varlist)'"
    local nc0 : word count `cn0'
    tempname rb om
    matrix `rb' = J(1, `nc0', 1)
    cap matrix colnames `rb' = `cn0'
    if _rc {
        local rc2 = _rc
        di as error "could not label the expanded terms of the varlist (a term name may be too long for a matrix stripe)"
        exit `rc2'
    }
    qui _ms_omit_info `rb'
    matrix `om' = r(omit)
    forvalues j = 1/`nc0' {
        local t : word `j' of `cn0'
        if "`t'" == "_cons" {
            continue
        }
        // lags of the dependent variable are handled separately
        local islag = 0
        if regexm(lower("`t'"), "^o?l([0-9]*)\.(.+)$") {
            if regexs(2) == "`depl'" {
                local islag = 1
            }
        }
        if `islag' {
            if `om'[1, `j'] == 1 {
                di as error "a lag of `dep' (`t') is collinear with the other regressors"
                exit 459
            }
            continue
        }
        if `om'[1, `j'] == 1 {
            local skipped "`skipped' `t'"
            xtmfe_canon "`t'"
            local skcan "`skcan' `r(c)'"
            // omitted because of collinearity (o / on / co. / oL.), as opposed to a plain base level
            if regexm(lower("`t'"), "(^|#)(c?o\.|[0-9]+on?\.|o[lfds][0-9]*\.)") {
                local skcoll "`skcoll' `r(c)'"
                local skcolo "`skcolo' `t'"
            }
            else {
                local skbase "`skbase' `t'"
            }
            continue
        }
        // a retained term may still carry a base-level marker in its name (1b.grp#c.x): it is a real
        // regressor, so write it as an ordinary level (1.grp#c.x) for fvrevar and for the column names
        local tn "`t'"
        while regexm("`tn'", "^(.*#|)([0-9]+)bn?\.(.*)$") {
            local tn = regexs(1) + regexs(2) + "." + regexs(3)
        }
        local covtm "`covtm' `tn'"
        xtmfe_canon "`tn'"
        local covcan "`covcan' `r(c)'"
    }
    local covtm = strtrim("`covtm'")
    if "`skcolo'" != "" {
        di as text "note: regressors dropped because of multicollinearity:`skcolo'"
    }
    if "`skbase'" != "" {
        di as text "note: base levels of factor variables omitted:`skbase'"
    }
    local K = 0
    local covv ""
    if "`covtm'" != "" {
        fvrevar `covtm'
        local covv "`r(varlist)'"
        local K : word count `covv'
    }
    // ---- time-invariant regressors: absorbed by the factor component -> dropped
    // every term gets its own fvrevar call and its own test
    if `K' > 0 {
        local tvt ""
        local tvv ""
        local tvc ""
        local tvd ""
        tempvar mxv mnv
        local tvj = 0
        foreach tvm of local covtm {
            local tvj = `tvj' + 1
            local tvn : word `tvj' of `covcan'
            cap fvrevar `tvm'
            if _rc {
                di as error "cannot build the series of the regressor `tvm'"
                exit 198
            }
            local tvx "`r(varlist)'"
            if `: word count `tvx'' != 1 {
                di as error "the regressor `tvm' does not give a single series"
                exit 198
            }
            qui bysort `ivar' (`tvar'): egen double `mxv' = max(`tvx') if `touse'
            qui bysort `ivar' (`tvar'): egen double `mnv' = min(`tvx') if `touse'
            qui count if `touse' & `mxv' != `mnv'
            local tvk = r(N)
            drop `mxv' `mnv'
            if `tvk' == 0 {
                local tvd "`tvd' `tvm'"
            }
            else {
                local tvt "`tvt' `tvm'"
                local tvv "`tvv' `tvx'"
                local tvc "`tvc' `tvn'"
            }
        }
        if "`tvd'" != "" {
            di as text "note: regressors dropped because they are time-invariant (constant within every group; absorbed by the factor component):`tvd'"
        }
        local covtm = strtrim("`tvt'")
        local covv = strtrim("`tvv'")
        local covcan = strtrim("`tvc'")
        local K : word count `covv'
    }
    // ---- instrument classification: gmmvars(), ivvars() (repeatable)
    local _new = 0
    local lp ""
    local lx ""
    local Kz = 0
    local zt ""
    local zv ""
    tempname cls rinf
    local opts `"`options'"'
    if `"`opts'"' != "" {
        if `K' == 0 {
            di as error "gmmvars() and ivvars() need at least one regressor besides the lags of `dep'"
            exit 198
        }
        local perr ""
        local ng = 0
        mata: xtmfe_parseopts(st_local("opts"))
        if `"`perr'"' != "" {
            di as error `"invalid option: `perr'"'
            exit 198
        }
        local _new = 1
        if `subset' > 0 {
            di as error "subset() cannot be combined with gmmvars()/ivvars(): use lag(a b)"
            exit 198
        }
        xtmfe_bvars "`dep'"
        local ybase "`r(b)'"
        local vlc1 ""
        local vlc3 ""
        // ---- (a) read every instance of the options: class, varlist, lag()
        // lag(a b): the instrument of the equation of period t is the value at t - j, a <= j <= b; j < 0 is a lead
        forvalues g = 1/`ng' {
            local kw "`gk`g''"
            local cc = 0
            if "`kw'" == "gmmvars" {
                local cc = 1
            }
            else if "`kw'" == "ivvars" {
                local cc = 3
            }
            else if inlist("`kw'", "predvars", "endovars", "exogvars") {
                di as error "`kw'() was replaced: use gmmvars(varlist [, lag(a b)]) (endogenous or weakly exogenous, chosen by lag())"
                di as error "         and ivvars(varlist) (traditional IV, formerly exogvars())"
                exit 198
            }
            else {
                di as error "option `kw'() not allowed"
                exit 198
            }
            local content `"`gc`g''"'
            gettoken vl sub : content, parse(",")
            local sub = strtrim(subinstr(`"`sub'"', ",", "", 1))
            local subl = lower(`"`sub'"')
            local la = .
            local lb = .
            if regexm(`"`subl'"', "lag\(([^)]*)\)") {
                local lagarg = regexs(1)
                if `: word count `lagarg'' != 2 {
                    di as error "`kw'(): lag() needs two values, e.g. lag(2 4) or lag(2 .)"
                    exit 198
                }
                local aa : word 1 of `lagarg'
                local bb : word 2 of `lagarg'
                if "`aa'" != "." {
                    cap confirm integer number `aa'
                    if _rc {
                        di as error "`kw'(): lag() bounds must be integers or ."
                        exit 198
                    }
                    local la = real("`aa'")
                }
                if "`bb'" != "." {
                    cap confirm integer number `bb'
                    if _rc {
                        di as error "`kw'(): lag() bounds must be integers or ."
                        exit 198
                    }
                    local lb = real("`bb'")
                }
                if `la' < . & `lb' < . {
                    if `la' > `lb' {
                        di as error "`kw'(): lag(a b) requires a <= b"
                        exit 198
                    }
                }
                local subl = regexr(`"`subl'"', "lag\([^)]*\)", "")
            }
            // presample, gmmvars() only: observations before the estimation periods may be instruments
            local pre = 0
            local clp = 0
            if `cc' != 3 {
                local rest ""
                foreach w of local subl {
                    local wl = length("`w'")
                    if `wl' >= 3 & "`w'" == substr("presample", 1, `wl') {
                        local pre = 1
                    }
                    else if `wl' >= 3 & "`w'" == substr("collapse", 1, `wl') {
                        local clp = 1
                    }
                    else {
                        local rest "`rest' `w'"
                    }
                }
                local subl "`rest'"
            }
            local subl = strtrim(`"`subl'"')
            if `"`subl'"' != "" {
                di as error `"`kw'(): unknown suboption `subl'"'
                exit 198
            }
            if `cc' == 3 & (`la' < . | `lb' < .) {
                di as error "ivvars() takes no suboptions"
                exit 198
            }
            // factor variables and time-series operators are allowed: expand on the estimation sample
            cap fvexpand `vl' if `touse'
            if _rc {
                di as error "`kw'(): invalid varlist `vl'"
                exit 198
            }
            local gexp "`r(varlist)'"
            local gcan`g' ""
            foreach t of local gexp {
                xtmfe_canon "`t'"
                local gcan`g' "`gcan`g'' `r(c)'"
            }
            local gcl`g' = `cc'
            local gla`g' = `la'
            local gpre`g' = `pre'
            local gclp`g' = `clp'
            local glb`g' = `lb'
            local vlc`cc' "`vlc`cc'' `vl'"
        }
        // ---- (b) multicollinearity: ONE check per option on the pooled lists of that option
        local ret1 ""
        local ret3 ""
        foreach cc in 1 3 {
            local kwn : word `cc' of gmmvars ivvars
            local pool = strtrim("`vlc`cc''")
            // the same typed term in several instances (different lag windows) is not a collinearity problem
            local pool : list uniq pool
            if "`pool'" == "" {
                continue
            }
            xtmfe_rmc "`pool'" `touse'
            local rmrc = r(rc)
            if `rmrc' != 0 {
                di as error "`kwn'(): could not check the list for multicollinearity (rc = `rmrc')"
                exit `rmrc'
            }
            local ret`cc' "`r(keep)'"
            local coll "`r(coll)'"
            if "`coll'" != "" {
                di as text "note: `kwn'(): terms dropped because of multicollinearity:`coll'"
            }
        }
        // ---- (c) one instrument source per retained term (term semantics: the listed term IS the instrument series)
        local zl ""
        local zc ""
        local za ""
        local zb ""
        local zk ""
        local zcl ""
        local zh ""
        local zd ""
        local zs ""
        foreach cc in 1 3 {
            local kwn : word `cc' of gmmvars ivvars
            foreach t of local ret`cc' {
                xtmfe_canon "`t'"
                local tn "`r(c)'"
                // every instance of this option that contains the term gives one source (the lag windows are united)
                local gms ""
                local g1st = 0
                forvalues g = 1/`ng' {
                    if `gcl`g'' == `cc' {
                        if `g1st' == 0 {
                            local g1st = `g'
                        }
                        local pp : list posof "`tn'" in gcan`g'
                        if `pp' > 0 {
                            local gms "`gms' `g'"
                        }
                    }
                }
                if "`gms'" == "" {
                    local gms "`g1st'"
                }
                // kind: 1 = the dependent variable (y, L.y, L2.y ...), 0 = any other series
                local kind = 0
                local hh = 0
                if "`tn'" == "`depl'" {
                    local kind = 1
                }
                else if regexm("`tn'", "^l([0-9]*)\.(.+)$") {
                    local h1 = regexs(1)
                    local h2 = regexs(2)
                    if "`h2'" == "`depl'" {
                        local kind = 1
                        if "`h1'" == "" {
                            local hh = 1
                        }
                        else {
                            local hh = real("`h1'")
                        }
                    }
                }
                xtmfe_bvars "`t'"
                local tb1 "`r(b)'"
                local ovl : list tb1 & ybase
                if `kind' == 0 & "`ovl'" != "" {
                    di as error "`kwn'(): `t' - the dependent variable can only be listed as `dep', L.`dep', L2.`dep' ..."
                    exit 198
                }
                if `kind' == 1 & `cc' == 3 {
                    di as error "ivvars(): the dependent variable cannot be an IV (`t'); use gmmvars(`t')"
                    exit 198
                }
                if `kind' == 1 {
                    local sr "`depv'"
                }
                else {
                    xtmfe_strip "`t'"
                    local sr "`r(s)'"
                    local hh = r(h)
                }
                // the same typed term in two classes?
                local pz : list posof "`tn'" in zl
                if `pz' > 0 {
                    local cz : word `pz' of `zc'
                    if `cz' != `cc' {
                        local kwo : word `cz' of gmmvars ivvars
                        di as error "`t' is listed in `kwo'() and in `kwn'(): a variable can be in only one of them"
                        exit 198
                    }
                }
                foreach gm of local gms {
                    local Kz = `Kz' + 1
                    local zt "`zt' `t'"
                    local zs "`zs' `sr'"
                    local zl "`zl' `tn'"
                    local zc "`zc' `cc'"
                    local za "`za' `gla`gm''"
                    local zb "`zb' `glb`gm''"
                    local zk "`zk' `gpre`gm''"
                    local zcl "`zcl' `gclp`gm''"
                    local zh "`zh' `hh'"
                    local zd "`zd' `kind'"
                }
            }
        }
        local zt = strtrim("`zt'")
        // ---- (e) class matrix (one row per instrument source) and instrument series
        // keys of the regressor terms (for fivu/fivr/proj a source that matches one uses that regressor column)
        local covkey ""
        foreach t of local covcan {
            xtmfe_key "`t'"
            local covkey "`covkey' `r(k)'"
        }
        matrix `cls' = J(`Kz', 8, 0)
        forvalues i = 1/`Kz' {
            local x1 : word `i' of `zc'
            local x2 : word `i' of `za'
            local x3 : word `i' of `zb'
            local x4 : word `i' of `zk'
            local x8 : word `i' of `zcl'
            local x5 : word `i' of `zh'
            local x6 : word `i' of `zd'
            matrix `cls'[`i', 1] = `x1'
            matrix `cls'[`i', 2] = `x2'
            matrix `cls'[`i', 3] = `x3'
            matrix `cls'[`i', 4] = `x4'
            matrix `cls'[`i', 8] = `x8'
            matrix `cls'[`i', 5] = `x5'
            matrix `cls'[`i', 6] = `x6'
            local x7 = 0
            if `x6' == 0 {
                local zli : word `i' of `zl'
                xtmfe_key "`zli'"
                local kk "`r(k)'"
                local x7 : list posof "`kk'" in covkey
            }
            matrix `cls'[`i', 7] = `x7'
            local zterm : word `i' of `zs'
            local ztyp : word `i' of `zt'
            if `x6' == 1 {
                local zvar "`zterm'"
            }
            else {
                cap fvrevar `zterm'
                if _rc {
                    di as error "cannot build the instrument series `ztyp'"
                    exit 198
                }
                local zvar "`r(varlist)'"
                qui count if `touse' & missing(`zvar')
                if r(N) > 0 {
                    di as error "instrument `ztyp' has missing values in the estimation sample"
                    exit 416
                }
            }
            local zv "`zv' `zvar'"
            if `x1' == 1 {
                local lp "`lp' `ztyp'"
            }
            else {
                local lx "`lx' `ztyp'"
            }
        }
        local zv = strtrim("`zv'")
        // base series and pure-lag shift of every regressor term (fivu/fivr link the g of L^h b to the g of the root series)
        matrix `rinf' = J(`K', 2, 0)
        local bl ""
        forvalues i = 1/`K' {
            local t : word `i' of `covtm'
            xtmfe_strip "`t'"
            local bs = lower("`r(s)'")
            local bh = r(h)
            local pq : list posof "`bs'" in bl
            if `pq' == 0 {
                local bl "`bl' `bs'"
                local pq : list posof "`bs'" in bl
            }
            matrix `rinf'[`i', 1] = `pq'
            matrix `rinf'[`i', 2] = `bh'
        }
        local lp : list uniq lp
        local lx : list uniq lx
    }
    // data span = estimation rows plus the Pm preceding periods that supply the initial values of y
    tempvar span
    qui gen byte `span' = `touse'
    forvalues p = 1/`Pm' {
        qui replace `span' = 1 if F`p'.`touse' == 1
    }
    // cluster variable (must be constant within each group; checked in Mata)
    local cidv ""
    if "`cluster'" != "" {
        qui count if `span' == 1 & missing(`cluster')
        if r(N) > 0 {
            di as error "cluster variable `cluster' has missing values in the estimation data"
            exit 416
        }
        tempvar cid
        qui egen long `cid' = group(`cluster') if `span' == 1
        local cidv "`cid'"
    }
    sort `ivar' `tvar'

    // ---- temporary names for the scalars / matrices through which the Mata engine returns its results
    // (order = the order used by xtmfe_run(): 21 scalars  ok err N T K q p Pm pid J J2 rank why nc nt ncl Q1 Q2 cS s1 s2
    //  then 7 matrices  b V b1 b2 m1 m2 m3)
    tempname n_ok n_err n_N n_T n_K n_q n_p n_Pm n_pid n_J n_J2 n_rank n_why n_nc n_nt n_ncl n_Q1 n_Q2 n_cS n_s1 n_s2 x_b x_V x_b1 x_b2 x_m1 x_m2 x_m3 n_rkS n_rkA x_ev n_Lh lsel
    local rns "`n_ok' `n_err' `n_N' `n_T' `n_K' `n_q' `n_p' `n_Pm' `n_pid' `n_J' `n_J2' `n_rank' `n_why' `n_nc' `n_nt' `n_ncl' `n_Q1' `n_Q2' `n_cS' `n_s1' `n_s2' `x_b' `x_V' `x_b1' `x_b2' `x_m1' `x_m2' `x_m3' `n_rkS' `n_rkA' `x_ev'"

    // ---- run the requested estimators one at a time
    foreach e of local elist {
        // the random starting values of an estimator must not depend on the estimators that ran before it
        if `seed' >= 0 {
            set seed `seed'
        }
        cap scalar drop `n_ok' `n_err' `n_N' `n_T' `n_K' `n_q' `n_p' `n_Pm'
        cap scalar drop `n_pid' `n_J' `n_J2' `n_rank' `n_why' `n_nc' `n_nt' `n_ncl'
        cap scalar drop `n_Q1' `n_Q2' `n_cS' `n_s1' `n_s2' `n_rkS' `n_rkA'
        foreach mm in b V b1 b2 m1 m2 m3 ev {
            cap matrix drop `x_`mm''
        }
        if "`e'" == "lin" & `K' == 0 {
            if `: word count `elist'' == 1 {
                di as error "lin needs at least one regressor besides the lags of y"
                exit 198
            }
            di as text "note: lin skipped (needs at least one regressor)"
            continue
        }
        if `_new' & "`e'" == "lin" {
            // lin: all regressors weakly exogenous; its instruments are the x-series of gmmvars() (with their lag()
            // windows) and ivvars() (y terms: lin has the automatic y levels).  An explicit lower lag bound >= 1 on an x-series of
            // gmmvars() declares it endogenous, which lin cannot handle.
            local nx = 0
            forvalues i = 1/`Kz' {
                if `cls'[`i', 1] == 1 & `cls'[`i', 6] == 0 {
                    if `cls'[`i', 2] < . {
                        if `cls'[`i', 2] >= 1 {
                            local nx = `nx' + 1
                        }
                    }
                }
            }
            if `nx' > 0 {
                if `: word count `elist'' == 1 {
                    di as error "lin needs weakly exogenous regressors: no x-series of gmmvars() may have a lag() lower bound >= 1"
                    exit 198
                }
                di as text "note: lin skipped (an x-series of gmmvars() has a lag() lower bound >= 1, i.e. is endogenous)"
                continue
            }
        }
        if `_new' & inlist("`e'", "qld", "qd", "fivu", "fivr", "proj") {
            // smallest valid lower bound of the lag window: weakly exogenous x: qd 1, others 0;
            // dependent variable (series y shifted by h): j + h >= 2 for qd, >= 1 for the others
            local jp = cond("`e'" == "qd", 1, 0)
            local je = `jp' + 1
            forvalues i = 1/`Kz' {
                local c1 = `cls'[`i', 1]
                local a1 = `cls'[`i', 2]
                local h1 = `cls'[`i', 5]
                local k1 = `cls'[`i', 6]
                local tm1 : word `i' of `zt'
                local lo = `jp'
                if `k1' == 1 {
                    local lo = max(`je' - `h1', 0)
                }
                if `c1' == 1 & `a1' < `lo' & (`k1' == 1 | `a1' >= 0) {
                    di as error "gmmvars(`tm1'): with `e' the lag range must start at `lo' or later"
                    exit 198
                }
            }
        }
        // ---- number of factors for this estimator (fixed, or selected by lcrit)
        local nfc = `nfactors'
        if `auto' {
            local sLh = .
            local plug = 0
            if inlist("`lc'", "bic", "bic2") {
                // BIC of Ahn, Lee and Schmidt (2013): S = J - f(N,T) * rho * df
                matrix `lsel' = J(`lmax', 7, .)
                matrix colnames `lsel' = L moments params df J pvalue crit
                local rnl ""
                forvalues Lc = 1/`lmax' {
                    local rnl "`rnl' L`Lc'"
                }
                matrix rownames `lsel' = `rnl'
                local sbv = .
                local swS = 0
                forvalues Lc = 1/`lmax' {
                    foreach sn in `n_ok' `n_err' `n_N' `n_T' `n_q' `n_pid' `n_J' `n_rkS' {
                        cap scalar drop `sn'
                    }
                    if `seed' >= 0 {
                        set seed `seed'
                    }
                    mata: xtmfe_run("`dep'", "`covv'", "`touse'", "`span'", "`ivar'", "`tvar'", `delta', "`lagnm'", "`e'", `stepc', `subset', `nrand', `nnuis', `xtmfe_als', `maxiter', `w1c', `chk', "`cidv'", `wc', `_new', "`cls'", "`zv'", "`rinf'", "`rns'", `Lc', 0)
                    local svl = 0
                    cap confirm scalar `n_ok'
                    if _rc == 0 {
                        if scalar(`n_err') == 0 & scalar(`n_ok') == 1 {
                            local svl = 1
                        }
                    }
                    if `svl' {
                        local sJ = scalar(`n_J')
                        local sdf = min(scalar(`n_q'), scalar(`n_rkS')) - scalar(`n_pid')
                        if `sJ' < . & `sdf' >= 0 {
                            local sf = ln(scalar(`n_N')) / scalar(`n_T')^0.3
                            if "`lc'" == "bic2" {
                                local sf = ln(scalar(`n_N')) / ln(5)
                            }
                            local scr = `sJ' - `sf' * `rho' * `sdf'
                            local sp = .
                            if `sdf' > 0 {
                                local sp = chi2tail(`sdf', `sJ')
                            }
                            matrix `lsel'[`Lc', 1] = `Lc'
                            matrix `lsel'[`Lc', 2] = scalar(`n_q')
                            matrix `lsel'[`Lc', 3] = scalar(`n_pid')
                            matrix `lsel'[`Lc', 4] = `sdf'
                            matrix `lsel'[`Lc', 5] = `sJ'
                            matrix `lsel'[`Lc', 6] = `sp'
                            matrix `lsel'[`Lc', 7] = `scr'
                            if scalar(`n_rkS') < scalar(`n_q') {
                                local swS = 1
                            }
                            if `scr' < `sbv' {
                                local sbv = `scr'
                                local sLh = `Lc'
                            }
                        }
                    }
                }
                di
                di as text "Number of factors for " as result upper("`e'") as text ": selection by " as result upper("`lc'") as text " (rho = " as result `rho' as text ")"
                di as text "{hline 66}"
                di as text "   L" _col(10) "moments" _col(20) "params" _col(30) "df" _col(38) "J" _col(48) "p-value" _col(60) "criterion"
                di as text "{hline 66}"
                forvalues Lc = 1/`lmax' {
                    if `lsel'[`Lc', 5] >= . {
                        di as result %4.0f `Lc' as text _col(10) "not admissible (not identified or estimation failed)"
                    }
                    else {
                        di as result %4.0f `Lc' _col(10) %7.0f `lsel'[`Lc', 2] _col(20) %6.0f `lsel'[`Lc', 3] _col(28) %5.0f `lsel'[`Lc', 4] _col(36) %9.3f `lsel'[`Lc', 5] _col(48) %7.4f `lsel'[`Lc', 6] _col(58) %11.3f `lsel'[`Lc', 7]
                    }
                }
                di as text "{hline 66}"
                if `swS' {
                    di as text "note: the moment covariance matrix is rank deficient for some L; BIC is unreliable then (consider lag() or fewer instruments)"
                }
            }
            else {
                // ER / GR of Ahn and Horenstein (2013) on the residual-instrument matrix (Juodis and Sarafidis 2022, supplement S3.2)
                // plug-in estimates: the estimator itself at the largest admissible L <= lmax
                forvalues Lc = `lmax'(-1)1 {
                    if `plug' == 0 {
                        foreach sn in `n_ok' `n_err' `n_N' `n_T' `n_q' `n_pid' `n_J' `n_rkS' {
                            cap scalar drop `sn'
                        }
                        cap matrix drop `x_ev'
                        if `seed' >= 0 {
                            set seed `seed'
                        }
                        mata: xtmfe_run("`dep'", "`covv'", "`touse'", "`span'", "`ivar'", "`tvar'", `delta', "`lagnm'", "`e'", `stepc', `subset', `nrand', `nnuis', `xtmfe_als', `maxiter', `w1c', `chk', "`cidv'", `wc', `_new', "`cls'", "`zv'", "`rinf'", "`rns'", `Lc', 1)
                        cap confirm scalar `n_ok'
                        if _rc == 0 {
                            if scalar(`n_err') == 0 & scalar(`n_ok') == 1 {
                                cap confirm matrix `x_ev'
                                if _rc == 0 {
                                    local plug = `Lc'
                                }
                            }
                        }
                    }
                }
                if `plug' > 0 {
                    local scc = 1
                    if "`lc'" == "gr" {
                        local scc = 2
                    }
                    scalar `n_Lh' = .
                    mata: st_numscalar("`n_Lh'", xtmfe_erlhat(st_matrix("`x_ev'"), `lmax', `scc'))
                    local sLh = scalar(`n_Lh')
                    matrix `lsel' = `x_ev'
                    di
                    di as text "Number of factors for " as result upper("`e'") as text ": selection by " as result upper("`lc'") as text " (plug-in estimates at L = " as result `plug' as text ")"
                    di as text "Squared singular values of the residual-instrument matrix:"
                    matrix list `lsel', noheader format(%10.4f)
                }
            }
            if `sLh' >= . {
                di as error "automatic selection of the number of factors failed for `e'"
                di as error "  no admissible L in 1..`lmax' (try another lmax(), lcrit() or estimator)"
                if `: word count `elist'' == 1 {
                    exit 498
                }
                continue
            }
            local nfc = `sLh'
            di as text "Selected number of factors: " as result `nfc'
            // restart the random numbers so that the final run equals nfactors(`nfc')
            if `seed' >= 0 {
                set seed `seed'
            }
        }
        mata: xtmfe_run("`dep'", "`covv'", "`touse'", "`span'", "`ivar'", "`tvar'", `delta', "`lagnm'", "`e'", `stepc', `subset', `nrand', `nnuis', `xtmfe_als', `maxiter', `w1c', `chk', "`cidv'", `wc', `_new', "`cls'", "`zv'", "`rinf'", "`rns'", `nfc', 0)
        if scalar(`n_err') == 1 {
            di as error "data must be balanced panels"
            exit 459
        }
        if scalar(`n_err') == 2 {
            di as error "time gaps: each group must have consecutive periods"
            exit 459
        }
        if scalar(`n_err') == 3 {
            di as error "at least T=3 estimation periods per group are required"
            exit 2001
        }
        if scalar(`n_err') == 4 {
            di as error "model not identified for `e': fewer moment conditions than parameters"
            di as error "  moments = " scalar(`n_q') "   identified parameters = " scalar(`n_pid')
            exit 498
        }
        if scalar(`n_err') == 5 {
            di as error "estimation rows must be the last T consecutive periods of each group's span (check missing values and if/in)"
            exit 459
        }
        if scalar(`n_err') == 6 {
            di as error "missing values of `dep' in the initial periods needed for the lags"
            exit 416
        }
        if scalar(`n_err') == 7 {
            di as error "the cluster variable must be constant within each group of `ivar'"
            exit 459
        }
        if scalar(`n_err') == 10 {
            di as error "lin: the structural parameters are not identified with the collapsed moments (they are absorbed by the nuisance parameters)"
            exit 481
        }
        if scalar(`n_err') == 9 {
            di as error "the transformed equation of period " scalar(`n_T') " has no valid instrument with these lag windows"
            di as error "  (every series listed with a lower lag bound that leaves nothing for the first periods); use a smaller lower bound, ivvars(), or fewer lagged series"
            exit 498
        }
        if scalar(`n_err') == 8 {
            di as error "nfactors(`nfc') needs at least `=`nfc' + 1' estimation periods (T = " scalar(`n_T') ")"
            exit 498
        }
        if scalar(`n_ok') == 0 {
            local wy = scalar(`n_why')
            local wm "unknown reason"
            if `wy' == 1 {
                local wm "no starting value reached convergence within maxiter(`maxiter') iterations (one-step optimisation)"
            }
            else if `wy' == 2 | `wy' == 3 {
                local wm "the optimiser returned missing parameter values (step `=cond(`wy' == 2, 1, 2)')"
            }
            else if `wy' == 4 | `wy' == 5 {
                local wm "the variance matrix of step `=cond(`wy' == 4, 1, 2)' is missing (J'WJ not invertible)"
            }
            else if `wy' == 6 {
                local wm "the Hansen J statistic is missing"
            }
            else if `wy' == 7 {
                local wm "missing coefficients or variance (linear estimator)"
            }
            di as error "estimator `e' failed (code `wy'): `wm'"
            di as error "  starting values that converged: " scalar(`n_nc') " of " scalar(`n_nt')
            local dq = scalar(`n_q')
            local dp = scalar(`n_p')
            local dpid = scalar(`n_pid')
            local ddf = `dq' - `dpid'
            di as error "  moments = `dq'   parameters = `dp'   identified parameters = `dpid'   J df = `ddf'"
            if `ddf' <= 0 {
                di as error "  the model is at most just identified with this instrument set: the objective has no curvature to pin the nuisance parameters down"
            }
            else if `ddf' < 3 {
                di as error "  very few overidentifying restrictions: the nuisance parameters are only weakly determined"
            }
            local nen = 0
            if `_new' {
                forvalues i = 1/`Kz' {
                    if `cls'[`i', 6] == 0 & `cls'[`i', 1] == 1 {
                        if `cls'[`i', 2] >= 1 & `cls'[`i', 2] < . {
                            local nen = `nen' + 1
                        }
                    }
                }
            }
            if `nen' > 0 & inlist("`e'", "fivu", "fivr", "proj") {
                di as error "  `nen' x series with lag(a .), a >= 1 (endogenous): their last period is never an instrument, so some g enter only f_T (flat directions)."
                di as error "  Compare with step(1), with est(qld) / est(fivu), or give L.x (predetermined when x is endogenous) the default window."
            }
            di as error "  try a larger maxiter(), more starting values (nrand(), nnuis()), w1(zz) / w1(id), or a smaller instrument set"
            if `: word count `elist'' == 1 {
                exit 430
            }
            continue
        }
        if scalar(`n_why') == 8 {
            di as text "warning: the step-2 optimisation of `e' stopped at maxiter(`maxiter') without meeting the convergence criterion;"
            di as text "         the step-2 estimates and the Hansen J are less reliable (try a larger maxiter() or more starting values)"
        }
        if "`cluster'" != "" {
            if scalar(`n_ncl') < scalar(`n_q') {
                di as text "note: number of clusters (" as result scalar(`n_ncl') as text ") is smaller than the number of moment conditions (" as result scalar(`n_q') as text ");"
                di as text "      the moment covariance matrix is singular and a generalized inverse is used"
            }
        }
        tempname b V b1 b2
        matrix `b' = `x_b'
        matrix `V' = `x_V'
        matrix `b1' = `x_b1'
        matrix `b2' = `x_b2'
        local cn "`lagtm' `covtm'"
        matrix colnames `b' = `cn'
        matrix colnames `V' = `cn'
        matrix rownames `V' = `cn'
        matrix colnames `b1' = `cn'
        matrix colnames `b2' = `cn'
        local Ng = scalar(`n_N')
        local Tt = scalar(`n_T')
        local qq = scalar(`n_q')
        local pp = scalar(`n_p')
        local pi = scalar(`n_pid')
        local JJ = scalar(`n_J')
        local Q1 = scalar(`n_Q1')
        local Q2 = scalar(`n_Q2')
        local cS = scalar(`n_cS')
        local nt = scalar(`n_nt')
        local nc = scalar(`n_nc')
        local ncl = scalar(`n_ncl')
        local s1 = scalar(`n_s1')
        local s2 = scalar(`n_s2')
        local rkS = scalar(`n_rkS')
        local rkA = scalar(`n_rkA')
        local rk = .
        if `chk' {
            local rk = scalar(`n_rank')
        }
        // ---- diagnostics: rank of the moment covariance matrix and of J'WJ
        if `rkS' < `qq' {
            di as text "warning: the moment covariance matrix S has rank " as result `rkS' as text " < " as result `qq' as text " moment conditions"
            di as text "         (too few groups for the group-specific instruments?). A generalized inverse is used as weighting matrix;"
            di as text "         the degrees of freedom of the Hansen J test are rank(S) - identified parameters."
        }
        if `rkA' < `pi' {
            di as text "warning: J'WJ has rank " as result `rkA' as text " < " as result `pi' as text " identified parameters: some coefficients are not (or only weakly)"
            di as text "         identified; their standard errors are not reliable."
        }
        // ---- small-sample adjustment (xtabond2 convention): V * N/(N-k+1) * G/(G-1), t(G-1) inference
        local smf = 1
        local kk = `np' + `K'
        local Gc = `Ng'
        if "`cluster'" != "" {
            local Gc = `ncl'
        }
        if `small' {
            if `Gc' <= 1 | (`nobs' - `kk' + 1) <= 0 {
                di as error "small: needs at least 2 groups/clusters and N - k + 1 > 0"
                exit 498
            }
            local smf = (`nobs' / (`nobs' - `kk' + 1)) * (`Gc' / (`Gc' - 1))
            matrix `V' = `V' * `smf'
        }
        // nuisance blocks: copy before ereturn post (post clears the result space)
        tempname c1 c2 c3
        local h1 = 0
        local h2 = 0
        local h3 = 0
        cap confirm matrix `x_m1'
        if _rc == 0 {
            matrix `c1' = `x_m1'
            local h1 = 1
        }
        cap confirm matrix `x_m2'
        if _rc == 0 {
            matrix `c2' = `x_m2'
            local h2 = 1
        }
        cap confirm matrix `x_m3'
        if _rc == 0 {
            matrix `c3' = `x_m3'
            local h3 = 1
        }
        // ereturn post consumes the esample variable: give it a fresh copy on every pass
        tempvar ts
        qui gen byte `ts' = `touse'
        if `small' {
            ereturn post `b' `V', esample(`ts') depname(`dep') obs(`nobs') dof(`=`Gc' - 1')
            // joint F test of all coefficients (e(F) is taken by the factor matrix of some estimators)
            cap qui test `cn'
            if _rc == 0 {
                ereturn scalar F_model = r(F)
                ereturn scalar F_model_p = r(p)
                ereturn scalar df_m = r(df)
            }
            ereturn local small "small"
            ereturn scalar small_factor = `smf'
            ereturn scalar small_k = `kk'
            ereturn scalar small_G = `Gc'
        }
        else {
            ereturn post `b' `V', esample(`ts') depname(`dep') obs(`nobs')
            // joint Wald test of all coefficients
            cap qui test `cn'
            if _rc == 0 {
                ereturn scalar chi2 = r(chi2)
                ereturn scalar chi2_p = r(p)
                ereturn scalar df_m = r(df)
            }
        }
        ereturn matrix b_step1 = `b1'
        ereturn matrix b_step2 = `b2'
        ereturn scalar N_g = `Ng'
        if "`weight'" != "" {
            ereturn local wtype "`weight'"
            ereturn local wexp "`exp'"
        }
        ereturn scalar T = `Tt'
        ereturn scalar nfactors = `nfc'
        if `auto' {
            ereturn local lselect "`lc'"
            ereturn scalar Lmax = `lmax'
            if inlist("`lc'", "bic", "bic2") {
                ereturn matrix Lsel = `lsel'
                ereturn scalar rho = `rho'
            }
            else {
                ereturn scalar L_plug = `plug'
                ereturn matrix Qev = `lsel'
            }
        }
        ereturn scalar K = `K'
        ereturn scalar n_lags = `np'
        ereturn scalar max_lag = `Pm'
        ereturn scalar n_moments = `qq'
        ereturn scalar n_params = `pp'
        ereturn scalar n_params_id = `pi'
        ereturn scalar J = `JJ'
        local qe = min(`qq', `rkS')
        ereturn scalar J_df = `qe' - `pi'
        if `JJ' < . & `qe' - `pi' > 0 {
            ereturn scalar J_p = chi2tail(`qe' - `pi', `JJ')
        }
        else {
            ereturn scalar J_p = .
        }
        // BIC: J - f(N,T) * rho * df
        local bf = ln(`Ng') / `Tt'^0.3
        if "`lc'" == "bic2" {
            local bf = ln(`Ng') / ln(5)
        }
        if e(J) < . & e(J_df) < . {
            ereturn scalar bic = e(J) - `bf' * `rho' * e(J_df)
        }
        else {
            ereturn scalar bic = .
        }
        // time periods per group (balanced panel: all equal)
        ereturn scalar Tmin = `Tt'
        ereturn scalar Tbar = `Tt'
        ereturn scalar Tmax = `Tt'
        if `auto' & inlist("`lc'", "bic", "bic2") {
            ereturn local stat_note "Selected L (`=upper("`lc'")')"
        }
        else if `auto' {
            ereturn local stat_note "Estimated L (`=upper("`lc'")')"
        }
        else {
            ereturn local stat_note "Specified L"
        }
        ereturn scalar Q_step1 = `Q1'
        ereturn scalar Q_step2 = `Q2'
        ereturn scalar cond_S = `cS'
        ereturn scalar rank_S = `rkS'
        ereturn scalar rank_JWJ = `rkA'
        ereturn scalar n_starts = `nt'
        ereturn scalar n_conv = `nc'
        if `chk' {
            ereturn scalar rank = `rk'
        }
        ereturn scalar subset = `subset'
        if `_new' {
            ereturn local gmmvars "`lp'"
            ereturn local ivvars "`lx'"
        }
        if `rob' {
            if "`cluster'" != "" {
                ereturn local clustvar "`cluster'"
                ereturn scalar N_clust = `ncl'
                ereturn local vce "cluster"
            }
            else {
                ereturn local clustvar "`ivar'"
                ereturn scalar N_clust = `Ng'
                ereturn local vce "robust"
            }
            if `stepc' == 2 & `wc' {
                ereturn local vcetype "WC-Robust"
            }
            else if `stepc' != 2 {
                ereturn local vcetype "Robust"
            }
        }
        // step(1) variance is always the robust sandwich, with or without the robust option
        if `stepc' == 1 {
            ereturn local vcetype "Robust"
        }
        // estimator-specific scalars and matrices
        if "`e'" == "qld" {
            ereturn scalar Fstar_maxabs = `s1'
            ereturn matrix Fstar = `c1'
        }
        else if "`e'" == "qd" {
            ereturn scalar r_maxabs = `s1'
            ereturn matrix rr = `c1'
        }
        else if "`e'" == "lin" {
            ereturn scalar Fstar_maxabs = `s1'
            ereturn matrix Fstar = `c1'
            if `h2' {
                ereturn matrix Falpha = `c2'
            }
            if `h3' {
                ereturn matrix Fbeta = `c3'
            }
        }
        else if "`e'" == "fivu" {
            ereturn scalar F_norm = `s1'
            ereturn scalar Gy_norm = `s2'
            ereturn matrix F = `c1'
            ereturn matrix Gy = `c2'
            if `h3' {
                ereturn matrix Gx = `c3'
            }
        }
        else if "`e'" == "fivr" {
            ereturn scalar F_norm = `s1'
            ereturn scalar Gy_out = `s2'
            ereturn matrix F = `c1'
            ereturn matrix Gy = `c2'
            if `h3' {
                ereturn matrix Gx = `c3'
            }
        }
        else if "`e'" == "proj" {
            ereturn scalar F_maxabs = `s1'
            ereturn scalar Phi_norm = `s2'
            ereturn matrix F = `c1'
            ereturn matrix Phi = `c2'
        }
        ereturn local cmd "xtmfe"
        ereturn local estimator "`e'"
        ereturn local step "`step'"
        ereturn local ivar "`ivar'"
        ereturn local tvar "`tvar'"
        ereturn local lags "`lagnm'"
        ereturn local indepvars "`covtm'"
        estimates store xtmfe_`e'
        xtmfe_disp, level(`level')
    }
	
end

program define xtmfe_disp
    version 12.0
    syntax [, Level(cilevel)]
    local est = "`e(estimator)'"
    local en ""
    local ref ""
    if "`est'" == "lin" {
        local en "Linearized quasi-long-differenced"
        local ref "Hayakawa (2012); Juodis & Sarafidis (2018)"
    }
    else if "`est'" == "qld" {
        local en "Quasi-long-differenced"
        local ref "Ahn, Lee & Schmidt (2013)"
    }
    else if "`est'" == "qd" {
        local en "Quasi-differenced"
        local ref "Holtz-Eakin, Newey & Rosen (1988)"
    }
    else if "`est'" == "fivu" {
        local en "Unrestricted factor IV"
        local ref "Robertson & Sarafidis (2015)"
    }
    else if "`est'" == "fivr" {
        local en "Restricted factor IV"
        local ref "Robertson & Sarafidis (2015)"
    }
    else if "`est'" == "proj" {
        local en "Projection"
        local ref "Hayakawa (2012)"
    }
    local sn "two-step"
    if "`e(step)'" == "1" {
        local sn "one-step"
    }
    else if "`e(step)'" == "cue" {
        local sn "continuously updated"
    }
    // Wald / F statistic of all coefficients
    local small = ("`e(small)'" != "")
    if `small' {
        local ws = e(F_model)
        local wp = e(F_model_p)
    }
    else {
        local ws = e(chi2)
        local wp = e(chi2_p)
    }
    local cfmt "%10.3f"
    if `ws' < . {
        if `ws' > 999999 {
            local cfmt "%10.0g"
        }
    }
    di
    di as text "Fixed-T panel data regression with multifactor errors" _n
    di as text "Estimator:" _col(15) as result "`en' `sn' GMM (" upper("`est'") ")"
    di as text "Reference:" _col(15) as result "`ref'" _n
    if "`e(wtype)'" != "" {
        di as text "Weights:" _col(15) as result "`e(wtype)' `e(wexp)'" _n
    }
    di as text "Number of moments" _col(25) "= " as result %10.0g e(n_moments) ///
        _col(49) as text "Number of obs" _col(67) "= " as result %10.0g e(N)
    di as text "Identified parameters" _col(25) "= " as result %10.0g e(n_params_id) ///
        _col(49) as text "Number of groups" _col(67) "= " as result %10.0g e(N_g)
    di
    di as text "`e(stat_note)'" _col(25) "= " as result %10.0g e(nfactors) ///
        _col(49) as text "Time periods:" _col(63) "min" _col(67) "= " as result %10.0g e(Tmin)
    di as text "BIC" _col(25) "= " as result %10.4f e(bic) ///
        _col(63) as text "avg" _col(67) "=  " as result %9.1f e(Tbar)
    di _col(63) as text "max" _col(67) "= " as result %10.0g e(Tmax)
    di
    if e(J) < . {
        di as text "Hansen chi2(" as result e(J_df) as text ")" _col(25) "= " as result %10.4f e(J) _continue
    }
    else {
        di as text "Hansen chi2" _col(25) "= " as result %10s "n/a" _continue
    }
    if `small' {
        di _col(49) as text "F(" as result e(df_m) as text ", " as result e(df_r) as text ")" ///
            _col(67) "= " as result `cfmt' `ws'
        local wl "Prob > F"
    }
    else {
        di _col(49) as text "Wald chi2(" as result e(df_m) as text ")" ///
            _col(67) "= " as result `cfmt' `ws'
        local wl "Prob > chi2"
    }
    di as text "Prob > chi2" _col(25) "= " as result %10.4f e(J_p) ///
        _col(49) as text "`wl'" _col(67) "= " as result %10.4f `wp'
    di
	
    ereturn display, level(`level') noemptycells
/*	
    if "`e(clustvar)'" != "" {
        di as text "Std. err. adjusted for " as result e(N_clust) as text " clusters in " as result "`e(clustvar)'"
    }
    if "`e(vcetype)'" == "WC-Robust" {
        di as text "Windmeijer (2005) finite-sample corrected standard errors (two-step)"
    }
    if "`e(step)'" == "1" & e(J) < . {
        di as text "Hansen J of step 1: robust, computed at the two-step estimate with weighting matrix S(step 1)^-1, as in xtabond2"
    }
*/
    if `"`e(gmmvars)'`e(ivvars)'"' != "" {
        di as text "GMM-style instruments (gmmvars): " as result `"`e(gmmvars)'"'
        di as text "IV-style instruments (ivvars):   " as result `"`e(ivvars)'"'
    }
    else {
        di as text "Regressors are treated as weakly exogenous (as gmmvars() of all of them)."
    }
    // warning for non-positive or missing variances
    tempname dv
    matrix `dv' = e(V)
    local kk = colsof(`dv')
    local bad = 0
    forvalues j = 1/`kk' {
        if missing(`dv'[`j', `j']) | `dv'[`j', `j'] <= 0 {
            local bad = 1
        }
    }
    if `bad' {
        di as error "Warning: non-positive or missing variance for some coefficient (ill-conditioned weighting matrix)."
    }
end

// canonical form of a (factor-variable / time-series) term, to compare names across fvexpand and _rmcoll:
// lower case; per #-component remove the b / bn / o / on flags of factor levels (1b.x 1bn.x 2o.x -> 1.x),
// the omitted marker of continuous terms (o.x co.x -> x, oL.x -> l.x) and a leading c.
program define xtmfe_canon, rclass
    version 12.0
    args trm
    local trm = lower(`"`trm'"')
    local out ""
    local rst "`trm'"
    while "`rst'" != "" {
        gettoken cp rst : rst, parse("#")
        if "`cp'" == "#" {
            continue
        }
        if regexm("`cp'", "^([0-9]+)(bn|on|b|o)\.(.*)$") {
            local cp = regexs(1) + "." + regexs(3)
        }
        else if regexm("`cp'", "^c?o\.(.*)$") {
            local cp = regexs(1)
        }
        else if regexm("`cp'", "^o([lfds][0-9]*\..*)$") {
            local cp = regexs(1)
        }
        else if regexm("`cp'", "^c\.(.*)$") {
            local cp = regexs(1)
        }
        if "`out'" == "" {
            local out "`cp'"
        }
        else {
            local out "`out'#`cp'"
        }
    }
    return local c "`out'"
end

// base variables of a (factor-variable / time-series) term: the text after the last "." of every #-component
// (variable names cannot contain "."):  L2.n -> n ; 2.time -> time ; c.x#i.g -> x g ; oL.x -> x
program define xtmfe_bvars, rclass
    version 12.0
    args trm
    local out ""
    local rst "`trm'"
    while "`rst'" != "" {
        gettoken cp rst : rst, parse("#")
        if "`cp'" == "#" {
            continue
        }
        local v "`cp'"
        while strpos("`v'", ".") > 0 {
            local v = substr("`v'", strpos("`v'", ".") + 1, .)
        }
        if "`v'" != "" & "`v'" != "_cons" {
            local out "`out' `v'"
        }
    }
    local out = strtrim("`out'")
    return local b "`out'"
end

// series of a listed term (term semantics): remove the factor-level flags (b bn o on) and the omitted marker (o. co. oL.);
// a PURE lag operator (L. L2.) at the front of a single-component term is removed and returned as the shift r(h);
// all other operators (D. F. S.) and factor-variable structure (c. levels #) stay in the series
program define xtmfe_strip, rclass
    version 12.0
    args trm
    local out ""
    local hs = 0
    local multi = (strpos("`trm'", "#") > 0)
    local rst "`trm'"
    while "`rst'" != "" {
        gettoken cp rst : rst, parse("#")
        if "`cp'" == "#" {
            continue
        }
        if regexm("`cp'", "^([0-9]+)(bn|on|b|o)\.(.+)$") {
            local cp = regexs(1) + "." + regexs(3)
        }
        else if regexm("`cp'", "^co\.(.+)$") {
            local cp = "c." + regexs(1)
        }
        else if regexm("`cp'", "^o\.(.+)$") {
            local cp = regexs(1)
        }
        else if regexm("`cp'", "^o([LlFfDdSs][0-9]*\..+)$") {
            local cp = regexs(1)
        }
        if `multi' == 0 {
            local go = 1
            while `go' {
                local go = 0
                if regexm("`cp'", "^[Ll]([0-9]*)\.(.+)$") {
                    local h1 = regexs(1)
                    local cp = regexs(2)
                    if "`h1'" == "" {
                        local hs = `hs' + 1
                    }
                    else {
                        local hs = `hs' + real("`h1'")
                    }
                    local go = 1
                }
            }
        }
        if "`out'" == "" {
            local out "`cp'"
        }
        else {
            local out "`out'#`cp'"
        }
    }
    return local s "`out'"
    return scalar h = `hs'
end

// multicollinearity check of ONE pooled list (same rules as for the main varlist): returns
//   r(keep) retained terms (b/bn markers removed), r(coll) terms dropped because of collinearity,
//   r(base) base levels of factor variables, r(rc) = 0 or the error code of _rmcoll / matrix colnames
program define xtmfe_rmc, rclass
    version 12.0
    args vl tu
    qui cap _rmcoll `vl' if `tu', expand
    local rc = _rc
    if `rc' {
        return scalar rc = `rc'
        exit
    }
    local cn0 "`r(varlist)'"
    local nc0 : word count `cn0'
    tempname rb om
    matrix `rb' = J(1, `nc0', 1)
    cap matrix colnames `rb' = `cn0'
    if _rc {
        return scalar rc = _rc
        exit
    }
    qui _ms_omit_info `rb'
    matrix `om' = r(omit)
    local keep ""
    local coll ""
    local base ""
    forvalues j = 1/`nc0' {
        local t : word `j' of `cn0'
        if "`t'" == "_cons" {
            continue
        }
        if `om'[1, `j'] == 1 {
            if regexm(lower("`t'"), "(^|#)(c?o\.|[0-9]+on?\.|o[lfds][0-9]*\.)") {
                local coll "`coll' `t'"
            }
            else {
                local base "`base' `t'"
            }
            continue
        }
        local tn "`t'"
        while regexm("`tn'", "^(.*#|)([0-9]+)bn?\.(.*)$") {
            local tn = regexs(1) + regexs(2) + "." + regexs(3)
        }
        local keep "`keep' `tn'"
    }
    return scalar rc = 0
    return local keep = strtrim("`keep'")
    return local coll = strtrim("`coll'")
    return local base = strtrim("`base'")
end


// key of a (canonical) term for matching: the #-components sorted, so that c.w#i.ind and i.ind#c.w agree
program define xtmfe_key, rclass
    version 12.0
    args trm
    local l ""
    local rst "`trm'"
    while "`rst'" != "" {
        gettoken cp rst : rst, parse("#")
        if "`cp'" == "#" {
            continue
        }
        local l "`l' `cp'"
    }
    local l : list sort l
    local k = subinstr(strtrim("`l'"), " ", "#", .)
    return local k "`k'"
end

