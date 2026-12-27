*! bowenfx.ado version R1.47.0  25Dec2026
*! Total / Structural / Secondary interaction effects (Bowen(2012) decomposition)
*! and marginal effects for a nonlinear model with focus variable F, moderator M, 
*! and their F#M interaction, with each being a continuous or 0/1 dummy variable. 
*! Supports cloglog, logit, logistic, probit, fracreg (logit/probit), poisson, zip, 
*! nbreg, zinb, ologit, oprobit and tobit.
* -----------------------------------------------------------------------
program define bowenfx, rclass
    version 18

    * netgraph may be given bare (= netgraph(obs)) or with an argument
    * (obs, means, both). syntax cannot take an option that is both
    * optional-bare and string-valued, so a bare netgraph (or its
    * abbreviations netg ... netgrap) is rewritten here to netgraph(obs).
    local 0 = ustrregexra(`"`0'"', "\b(netg|netgr|netgra|netgrap|netgraph)\b(?!\s*\()", "netgraph(obs)")

    syntax varlist(min=2 max=2) [, GENerate(name) LEVEL(cilevel)     ///
        Fbname(string) Mbname(string) FMbname(string) INTVar(varname) ///
        OUTCome(integer -999) NOGRaph                                ///
        CONDitional UNCONDitional SAVEData(string asis)              ///
        SAVEGraph(string asis) ATMeans CTRLMeans SECXaxis(string)     ///
        YFmt(string) XFmt(string) VERBOSE LOGF LOGM NOMAINM          ///
        GRAPHScale(string) IDVar(varlist) NOYcommon NOXcommon        ///
        NETme NETMVals(numlist sort) NETGraph(string) NETGRID NETSD(numlist >0 sort) ///
        NETSHow(string) NETNUM ]
   
    *---------------------------------------------------------------
    preserve

    *---------------------------------------------------------------
    * 0. Basic checks
    *---------------------------------------------------------------
    if "`e(cmd)'" == "" {
        display as error "No estimation results found in memory."
        display as error "Run logit/probit/logistic/cloglog/fracreg/poisson/zip/ologit/oprobit/nbreg/zinb/tobit first."
        restore
        exit 301
    }
    if "`conditional'" != "" & "`unconditional'" != "" {
        display as error "Specify at most one of conditional / unconditional."
        restore
        exit 198
    }
    *---------------------------------------------------------------
    * nomainM: M has no main effect in the fitted model (Y is a
    * function of F, F#M, and controls only -- M's own coefficient is
    * absent from e(b), not merely zero-valued). mbname() together
    * with nomainM is a direct contradiction: mbname() asks the
    * program to locate and use M's own coefficient; nomainM says
    * there isn't one to locate.
    *---------------------------------------------------------------
    if "`nomainm'" != "" & "`mbname'" != "" {
        display as error "bowenfx: nomainm and mbname() cannot be combined -- mbname() asks"
        display as error "the program to locate and use M's own main-effect coefficient, which"
        display as error "nomainm says does not exist in the model."
        restore
        exit 198
    }
    local secxaxis = lower(cond("`secxaxis'"=="","auto","`secxaxis'"))
    if !inlist("`secxaxis'","auto","full","constrained") {
        display as error "secxaxis() must be auto, full, or constrained."
        restore
        exit 198
    }
   
    local secxaxis_constrained_r = ("`secxaxis'"=="constrained")
    local yfmt = cond("`yfmt'"=="","%5.2f","`yfmt'")
    local xfmt = cond("`xfmt'"=="","%5.1f","`xfmt'")

    tokenize `varlist'
    local Fvar `1'
    local Mvar `2'
    capture noisily confirm variable `Fvar'
    if _rc {
        restore
        exit `=_rc'
    }
    capture noisily confirm variable `Mvar'
    if _rc {
        restore
        exit `=_rc'
    }

    local depvar "`e(depvar)'"
    local cmd    "`e(cmd)'"

    local stub = cond("`generate'"=="","bfx","`generate'")
    foreach suf in total total_se total_lb total_ub               ///
                   structural structural_se structural_lb structural_ub ///
                   secondary secondary_se secondary_lb secondary_ub ///
                   yhat yhat0 {
        capture confirm variable `stub'_`suf'
        if _rc==0 {
            display as error "Variable `stub'_`suf' already exists. Choose a different generate() stub."
            restore
            exit 110
        }
    }

    *---------------------------------------------------------------
    * 1. Identify model family
    *---------------------------------------------------------------
    local family ""
    if "`cmd'"=="logit"                      local family "logit"
    else if "`cmd'"=="probit"                local family "probit"
    else if "`cmd'"=="poisson"                local family "poisson"
    else if "`cmd'"=="ologit"                local family "ologit"
    else if "`cmd'"=="nbreg"                local family "nbreg"
    else if "`cmd'"=="zinb"                local family "zinb"
    else if "`cmd'"=="tobit"                local family "tobit"
    else if "`cmd'"=="logistic"              local family "logit"
    else if "`cmd'"=="cloglog"               local family "cloglog"
    else if "`cmd'"=="oprobit"               local family "oprobit"
    else if "`cmd'"=="zip"                   local family "zip"
    else if "`cmd'"=="fracreg" {
        local fraccl = lower(`"`e(cmdline)'"')
        local fraclink ""
        if regexm(`"`fraccl'"', "fracreg[ ]+(logit|probit)") local fraclink = regexs(1)
        if "`fraclink'"=="logit"        local family "logit"
        else if "`fraclink'"=="probit"  local family "probit"
        else {
            display as error "bowenfx: could not determine the fracreg link (logit or probit) from e(cmdline)."
            display as error `"e(cmdline) is: `e(cmdline)'"'
            restore
            exit 198
        }
        local famlabel "fracreg `fraclink'"
    }
    else {
        display as error "bowenfx supports logit, probit, logistic, cloglog, fracreg (logit/probit), poisson, zip, ologit, oprobit, nbreg, zinb, tobit only."
        display as error "Model currently in memory: `cmd'."
        restore
        exit 198
    }

    if "`famlabel'"=="" local famlabel "`family'"
    if "`cmd'"=="logistic" local famlabel "logistic"

    * zip / zinb: link of the inflation equation (logit unless the
    * model was fitted with the probit option).
    local inflfn "invlogit"
    if inlist("`family'","zinb","zip") {
        if "`e(inflate)'"=="probit" local inflfn "normal"
        else {
            local cl_infl = lower(`"`e(cmdline)'"')
            if regexm(`"`cl_infl'"', ",.*[ ]probit([ ]|$|,)") local inflfn "normal"
        }
    }

    * zip / zinb: refuse right away if F or M appear in the inflate()
    * equation (done this early so the refusal is reached before any
    * step that looks F/M up in e(b) and could trip over the second,
    * inflate-equation coefficient for the same variable).
    if inlist("`family'","zinb","zip") {
        local bnames_chk : colfullnames e(b)
        foreach nm of local bnames_chk {
            if regexm("`nm'","^inflate:(.+)$") {
                local vp = regexs(1)
                if regexm("`vp'","^(c\.|[0-9]+[bno]*\.)?(`Fvar'|`Mvar')$") {
                    display as error "F or M appears to be included in the `family' inflate() equation."
                    display as error "bowenfx only supports F/M entering the count equation. Aborting."
                    restore
                    exit 198
                }
            }
        }
    }

    if inlist("`family'","ologit","oprobit") & `outcome'==-999 {
        display as error "For `family' you must specify outcome(#): the outcome category"
        display as error "(the 'breakpoint') whose probability P(Y=outcome|x) is used as G()."
        restore
        exit 198
    }

    local unc = 1
    if "`family'"=="tobit" & "`conditional'"!="" local unc = 0

    *---------------------------------------------------------------
    * 2. Determine Case (1-4): is F and/or M a 0/1 dummy?
    *---------------------------------------------------------------
    tempvar esamp
    quietly gen byte `esamp' = e(sample)

    capture assert inlist(`Fvar',0,1) if `esamp'
    local Fdummy = (_rc==0)
    capture assert inlist(`Mvar',0,1) if `esamp'
    local Mdummy = (_rc==0)

    if `Fdummy' & `Mdummy'            local usecase 4
    else if `Fdummy' & !`Mdummy'      local usecase 3
    else if !`Fdummy' & `Mdummy'      local usecase 2
    else                               local usecase 1

    local Ftype = cond(`Fdummy',"dummy","continuous")
    local Mtype = cond(`Mdummy',"dummy","continuous")
    if "`verbose'" != "" display as text _n "bowenfx: model = `famlabel', Case `usecase' (F=`Fvar': `Ftype'; M=`Mvar': `Mtype')"

    *---------------------------------------------------------------
    * 2a. logf/logm validation. These indicate F and/or
    *     M were themselves measured as ln(F)/ln(M) in the fitted
    *     model, enabling rescaling back to the F,M scale. 
    *---------------------------------------------------------------
    local logf = ("`logf'" != "")
    local logm = ("`logm'" != "")
    if `logf' & `Fdummy' {
        display as error "bowenfx: logf specified, but F (`Fvar') was detected as a 0/1 dummy -- logf only applies when F is continuous."
        restore
        exit 198
    }
    if `logm' & `Mdummy' {
        display as error "bowenfx: logm specified, but M (`Mvar') was detected as a 0/1 dummy -- logm only applies when M is continuous."
        restore
        exit 198
    }
    local need_rescale = (`logf' | `logm')

    *---------------------------------------------------------------
    * 2a-net. netme / netmvals() / netgraph validation, and the list of
    *     M values at which the net marginal effect of F is evaluated:
    *     0 and 1 for a dummy M; otherwise netmvals(), defaulting to
    *     the 10th/25th/50th/75th/90th percentiles of M.
    *---------------------------------------------------------------
    local do_net = ("`netme'" != "")
    if !`do_net' & ("`netmvals'" != "" | "`netgraph'" != "") {
        display as error "bowenfx: netmvals() and netgraph require netme."
        restore
        exit 198
    }
    local netmvals_user = ("`netmvals'" != "")
    local netgvals ""
    * logf: the model's F variable is ln(F); the marginal effect with
    * respect to the RAW F is the effect with respect to ln(F) divided by
    * F = exp(Fvar), applied observation by observation inside every
    * netme/netgrid expression (a constant per column in netgrid, where
    * Fvar is fixed by at()). logm needs no rescaling here: the marginal
    * effect of F does not depend on M's units, M just enters as ln(M).
    local net_wt ""
    if `logf' local net_wt "/exp(`Fvar')"
    local graph_obs 0
    local graph_cm  0
    if "`netgraph'" != "" {
        if      "`netgraph'" == "obs"   local graph_obs 1
        else if "`netgraph'" == "means" local graph_cm  1
        else if "`netgraph'" == "both" {
            local graph_obs 1
            local graph_cm  1
        }
        else {
            display as error "bowenfx: netgraph() takes obs (default), means or both."
            restore
            exit 198
        }
    }
    if `do_net' {
        if `Mdummy' {
            if "`netmvals'" == "" local netmvals "0 1"
            foreach vv of local netmvals {
                if !inlist(`vv',0,1) {
                    display as error "bowenfx: netmvals() values must be 0 or 1 when M (`Mvar') is a 0/1 dummy."
                    restore
                    exit 198
                }
            }
        }
        else if "`netmvals'" == "" {
            quietly summarize `Mvar' if `esamp', detail
            local netmvals ""
            foreach pp in 10 25 50 75 90 {
                local pv = string(r(p`pp'), "%21.15g")
                local netmvals "`netmvals' `pv'"
            }
        }
        * netgraph with no netmvals() and a continuous M: the TABLE keeps
        * the 5 percentile rows, but the GRAPH uses a smooth grid of 21
        * evenly spaced values from the 5th to the 95th percentile of M
        * With netmvals() given, the graph still uses 21 evenly spaced
        * values, spanning the smallest to the largest netmvals() value.
        if "`netgraph'" != "" & !`Mdummy' {
            if !`netmvals_user' {
                quietly summarize `Mvar' if `esamp', detail
                local g5  = r(p5)
                local g95 = r(p95)
            }
            else {
                local g5  : word 1 of `netmvals'
                local g95 : word `: word count `netmvals'' of `netmvals'
            }
            if `g95' > `g5' {
                forvalues ii = 0/20 {
                    local gv = string(`g5' + `ii'*(`g95'-`g5')/20, "%21.15g")
                    local netgvals "`netgvals' `gv'"
                }
            }
        }
    }

    *---------------------------------------------------------------
    * 2a-grid. netgrid / netsd() validation, and the lists of F and M
    *     values for the grid: mean + k*SD (SD over the estimation
    *     sample) for k = -(netsd values), 0, +(netsd values); default
    *     netsd 0.5 1 1.5, i.e. 7 values. A 0/1 dummy is not scaled:
    *     F dummy -> a single column (the discrete effect does not
    *     depend on a chosen F value); M dummy -> rows 0 and 1.
    *---------------------------------------------------------------
    local do_grid = ("`netgrid'" != "")
    if !`do_grid' & "`netsd'" != "" {
        display as error "bowenfx: netsd() requires netgrid."
        restore
        exit 198
    }
    if `do_grid' {
        if "`netsd'" == "" local netsd "0.5 1 1.5"
        local gk ""
        local nsd : word count `netsd'
        forvalues ii = `nsd'(-1)1 {
            local w : word `ii' of `netsd'
            local gk "`gk' -`w'"
        }
        local gk "`gk' 0"
        foreach w of local netsd {
            local gk "`gk' `w'"
        }
        quietly summarize `Fvar' if `esamp'
        local grid_meF = r(mean)
        local grid_sdF = r(sd)
        quietly summarize `Mvar' if `esamp'
        local grid_meM = r(mean)
        local grid_sdM = r(sd)
        local gFlist ""
        local gMlist ""
        if `Fdummy' local gFlist "."
        else {
            foreach kk of local gk {
                local gv = string(`grid_meF' + `kk'*`grid_sdF', "%21.15g")
                local gFlist "`gFlist' `gv'"
            }
        }
        if `Mdummy' local gMlist "0 1"
        else {
            foreach kk of local gk {
                local gv = string(`grid_meM' + `kk'*`grid_sdM', "%21.15g")
                local gMlist "`gMlist' `gv'"
            }
        }
    }

    *---------------------------------------------------------------
    * 2a-show. netshow() -- which of the three quantities the netme and
    *     netgrid TABLES print: full, struct (or structural), net, or
    *     all. Default all. Affects only what is printed; every
    *     quantity is still computed and returned in r(), and netgraph
    *     still plots all three.
    *---------------------------------------------------------------
    if "`netnum'" != "" & !`do_net' & !`do_grid' {
        display as error "bowenfx: netnum requires netme and/or netgrid."
        restore
        exit 198
    }
    local show_full 1
    local show_str  1
    local show_net  1
    if "`netshow'" != "" {
        if !`do_net' & !`do_grid' {
            display as error "bowenfx: netshow() requires netme and/or netgrid."
            restore
            exit 198
        }
        local show_full 0
        local show_str  0
        local show_net  0
        foreach w of local netshow {
            if      "`w'" == "all"  {
                local show_full 1
                local show_str  1
                local show_net  1
            }
            else if "`w'" == "full" local show_full 1
            else if inlist("`w'","struct","structural") local show_str 1
            else if "`w'" == "net"  local show_net 1
            else {
                display as error "bowenfx: netshow() takes full, struct, net and/or all."
                restore
                exit 198
            }
        }
    }

    if "`graphscale'" != "" {
        if !inlist("`graphscale'","log","raw") {
            display as error "bowenfx: graphscale() must be log or raw."
            restore
            exit 198
        }
        if !`need_rescale' {
            display as error "bowenfx: graphscale() requires logf and/or logm to be specified."
            restore
            exit 198
        }
    }
    * Default graph scale is raw (F,M scale) whenever rescaling is
    * available, since that is presumably the point of requesting it;
    * graphscale(log) overrides back to this program's own (lnF/lnM)
    * scale.
    local usegraphscale = cond("`graphscale'"=="", cond(`need_rescale',"raw","log"), "`graphscale'")

    *---------------------------------------------------------------
    * 2b. idvar() validation. Let user name one or more
    *     of their own key/identifier variables to be carried through 
    *     into savedata()'s output, alongside F/M/Y/the effects 
    *---------------------------------------------------------------
    if "`idvar'" != "" & `"`savedata'"' == "" {
        display as error "bowenfx: idvar() requires savedata() -- an id variable serves no purpose without a saved file to attach it to."
        restore
        exit 198
    }

    *---------------------------------------------------------------
    * 3. Locate b1 (F), b2 (M), b3 (F#M) in e(b)
    *---------------------------------------------------------------
    local bnames : colnames e(b)

    if "`fbname'"=="" {
        quietly _bfx_findvar "`Fvar'" `Fdummy' "`depvar'"
        local fbname "`r(coefname)'"
    }
    * nomainM: M has no main-effect coefficient in e(b) by design --
    * skip the lookup entirely rather than search for something that
    * is not expected to be there.
    if "`nomainm'" == "" {
        if "`mbname'"=="" {
            quietly _bfx_findvar "`Mvar'" `Mdummy' "`depvar'"
            local mbname "`r(coefname)'"
        }
    }
    if "`fbname'"=="" | ("`mbname'"=="" & "`nomainm'"=="") {
        display as error "Could not locate the coefficient for `Fvar' and/or `Mvar' in e(b)."
        display as error "Run 'matrix list e(b)' and supply fbname()/mbname() explicitly."
        display as error "(If M has no main effect in this model by design, specify nomainm.)"
        restore
        exit 198
    }

    if "`fmbname'"=="" {
        local ic3 ""
        if "`intvar'"!="" {
            local ic3 "`intvar' `depvar':`intvar'"
        }
        else {
            * For each of F/M, try every notation a user could plausibly
            * have typed in the interaction term: a continuous variable
            * can only appear as "c.", but a 0/1 dummy can legitimately
            * appear EITHER as "1." (factor-variable form) OR as "c."
            * (explicitly forced continuous -- numerically identical for
            * a 2-level 0/1 variable, but a different e(b) column name).
            local Fprefixes = cond(`Fdummy', "1. c.", "c.")
            local Mprefixes = cond(`Mdummy', "1. c.", "c.")
            foreach fp of local Fprefixes {
                foreach mp of local Mprefixes {
                    local ic3 "`ic3' `fp'`Fvar'#`mp'`Mvar' `mp'`Mvar'#`fp'`Fvar' `depvar':`fp'`Fvar'#`mp'`Mvar' `depvar':`mp'`Mvar'#`fp'`Fvar'"
                }
            }
        }

        local found ""
        foreach cand of local ic3 {
            local pos : list posof "`cand'" in bnames
            if `pos' {
                local found "`cand'"
                continue, break
            }
        }
        local fmbname "`found'"
    }
    if "`fmbname'"=="" {
        display as error "Could not locate the F#M interaction coefficient."
        display as error "If you created an explicit product variable instead of using factor-variable"
        display as error "notation, re-run specifying intvar(yourproductvar). Otherwise supply fmbname()."
        display as error "(Run 'matrix list e(b)' to see the exact column name.)"
        restore
        exit 198
    }
    if "`verbose'" != "" & "`nomainm'" == "" ///
        display as text "  b1 -> _b[`fbname']   b2 -> _b[`mbname']   b3 -> _b[`fmbname']"
    if "`verbose'" != "" & "`nomainm'" != "" ///
        display as text "  b1 -> _b[`fbname']   b2 -> 0 (nomainm)   b3 -> _b[`fmbname']"

    *---------------------------------------------------------------
    * 4. Build the symbolic 'rest of the linear index' (xbr), and, for
    *    zinb, the inflate-equation index (xinfl), from every e(b)
    *    column that is NOT fbname/mbname/fmbname and not an ancillary
    *    parameter. If atmeans was requested, also build xbr_atmeans /
    *    xinfl_atmeans, which are identical in structure except each
    *    term's data expression is replaced by its SAMPLE MEAN 
    *    (computed once over the estimation sample) -- neeeded 
    *    since nlcom (used for atmeans report) can only evaluate
    *    _b[] and constants, never dataset variables.
    *---------------------------------------------------------------
    * zip / zinb: colnames strips equation names, so the inflate()
    * equation's columns (e.g. "V", "_cons") were previously
    * indistinguishable from count-equation columns -- they were being
    * folded into the count index while the inflation factor K was
    * evaluated with an EMPTY inflate index (K = 1-invlogit(0) = 0.5).
    * Re-qualify the inflate columns as "inflate:name" using coleq so the
    * eqname logic below routes them to xinfl and _b[inflate:name] is
    * addressed correctly. (Done after b1/b2/b3 are located, which use
    * the bare names.)
    if inlist("`family'","zinb","zip") {
        local beqs_q : coleq e(b)
        local bnames_q ""
        local ibq = 0
        foreach nm of local bnames {
            local ++ibq
            local eq_q : word `ibq' of `beqs_q'
            if "`eq_q'"=="inflate" local bnames_q "`bnames_q' inflate:`nm'"
            else                   local bnames_q "`bnames_q' `nm'"
        }
        local bnames "`bnames_q'"
    }

    local xbr ""
    local xinfl ""
    local xbr_atmeans ""
    local xinfl_atmeans ""
    foreach nm of local bnames {
        if "`nm'"=="`fbname'" | "`nm'"=="`mbname'" | "`nm'"=="`fmbname'" continue

        local eqname ""
        local varpart "`nm'"
        if regexm("`nm'", "^([^:]+):(.+)$") {
            local eqname = regexs(1)
            local varpart = regexs(2)
        }

        local isanc = 0
        if "`family'"=="tobit"  & inlist("`nm'","sigma","sigma:_cons","_cons:sigma") local isanc = 1
        * Modern Stata's tobit ancillary parameter is named
        * "var(e.<depvar>)", not "sigma" 
        if "`family'"=="tobit"  & inlist("`nm'","var(e.`depvar')","var(e.`depvar'):_cons","_cons:var(e.`depvar')") local isanc = 1
        if inlist("`family'","nbreg","zinb")  & (inlist("`nm'","lnalpha","lnalpha:_cons","_cons:lnalpha") | inlist("`nm'","alpha","alpha:_cons","_cons:alpha")) local isanc = 1
        if inlist("`family'","ologit","oprobit") & (regexm("`nm'","^cut[0-9]+$") | regexm("`nm'","^cut[0-9]+:_cons$") | regexm("`nm'","^_cons:cut[0-9]+$")) local isanc = 1
        if `isanc' continue

        if "`varpart'"=="_cons" local piece "_cons"
        else {
            quietly _bfx_fullterm "`varpart'"
            local piece "`r(expr)'"
        }

        if "`piece'"=="_cons" local piece_mean "_cons"
        else {
            tempvar __pv
            quietly gen double `__pv' = `piece' if `esamp'
            quietly summarize `__pv', meanonly
            local piece_mean = r(mean)
        }

        if inlist("`family'","zinb","zip") & "`eqname'"=="inflate" {
            if "`piece'"=="_cons" local xinfl "`xinfl' + _b[`nm']"
            else                   local xinfl "`xinfl' + _b[`nm']*(`piece')"
            if "`piece_mean'"=="_cons" local xinfl_atmeans "`xinfl_atmeans' + _b[`nm']"
            else                        local xinfl_atmeans "`xinfl_atmeans' + _b[`nm']*(`piece_mean')"
        }
        else {
            if "`piece'"=="_cons" local xbr "`xbr' + _b[`nm']"
            else                   local xbr "`xbr' + _b[`nm']*(`piece')"
            if "`piece_mean'"=="_cons" local xbr_atmeans "`xbr_atmeans' + _b[`nm']"
            else                        local xbr_atmeans "`xbr_atmeans' + _b[`nm']*(`piece_mean')"
        }
    }

    quietly summarize `Fvar' if `esamp', meanonly
    local meanF = r(mean)
    quietly summarize `Mvar' if `esamp', meanonly
    local meanM = r(mean)

    *---------------------------------------------------------------
    * 5. Build G(u), G'(u), G''(u) templates, with placeholder @U@ for
    *    the index.
    *---------------------------------------------------------------
    local Gtmpl ""
    local Gptmpl ""
    local Gpptmpl ""
    if "`family'"=="logit" {
        local Gtmpl "invlogit(@U@)"
        * completing-the-square form: p(1-p) = 0.25-(p-0.5)^2, needing
        * invlogit() written out once per reference instead of twice
        * (and the analogous cubic identity for the second derivative,
        * twice instead of three times) -- verified by direct
        * numerical comparison to floating-point precision, the same
        * identity used for xtlogit in xtbowenfx.
        local q "(invlogit(@U@)-0.5)"
        local Gptmpl "0.25-(`q')^2"
        local Gpptmpl "2*(`q')^3-0.5*(`q')"
    }
    else if "`family'"=="probit" {
        local Gtmpl "normal(@U@)"
        local Gptmpl "normalden(@U@)"
        local Gpptmpl "-(@U@)*normalden(@U@)"
    }
    else if "`family'"=="cloglog" {
        * P(y=1) = 1 - exp(-exp(u)); G' = exp(u - exp(u));
        * G'' = exp(u - exp(u)) * (1 - exp(u)).
        local Gtmpl "1-exp(-exp(@U@))"
        local Gptmpl "exp(@U@-exp(@U@))"
        local Gpptmpl "exp(@U@-exp(@U@))*(1-exp(@U@))"
    }
    else if inlist("`family'","poisson","nbreg") {
        local Gtmpl "exp(@U@)"
        local Gptmpl "`Gtmpl'"
        local Gpptmpl "`Gtmpl'"
    }
    else if inlist("`family'","zinb","zip") {
        local Gtmpl "(1-`inflfn'(0`xinfl'))*exp(@U@)"
        * K=(1-invlogit(xinfl)) does not depend on u (xinfl is built
        * from the INFLATE equation's own, separate index), so G(u) is
        * just K*exp(u), and exp() is its own derivative at every
        * order -- same trivial form as poisson/nbreg, scaled by K.
        local Gptmpl "`Gtmpl'"
        local Gpptmpl "`Gtmpl'"
    }
    else if "`family'"=="ologit" {
        local kcat = e(k_cat)
        if `outcome'<1 | `outcome'>`kcat' {
            display as error "outcome(`outcome') is not valid (model has `kcat' categories, 1..`kcat')."
            restore
            exit 198
        }
        if `outcome'==1 {
            quietly _bfx_findform "cut1"
            local cut1ref "`r(ref)'"
            if "`cut1ref'"=="" {
                display as error "Could not access the cut1 cutpoint parameter (tried several _b[]"
                display as error "addressing forms). Run 'matrix list e(b)' to see the exact name."
                restore
                exit 198
            }
            local p1 "invlogit(`cut1ref' - (@U@))"
            local Gtmpl "`p1'"
            local Gptmpl "-(`p1')*(1-(`p1'))"
            local Gpptmpl "(`p1')*(1-(`p1'))*(1-2*(`p1'))"
        }
        else if `outcome'==`kcat' {
            local cutlow = `outcome' - 1
            quietly _bfx_findform "cut`cutlow'"
            local cutlowref "`r(ref)'"
            if "`cutlowref'"=="" {
                display as error "Could not access the cut`cutlow' cutpoint parameter (tried several"
                display as error "_b[] addressing forms). Run 'matrix list e(b)' to see the exact name."
                restore
                exit 198
            }
            local plo "invlogit(`cutlowref' - (@U@))"
            local Gtmpl "1 - `plo'"
            local Gptmpl "(`plo')*(1-(`plo'))"
            local Gpptmpl "-(`plo')*(1-(`plo'))*(1-2*(`plo'))"
        }
        else {
            local cutlow = `outcome' - 1
            quietly _bfx_findform "cut`outcome'"
            local cuthighref "`r(ref)'"
            quietly _bfx_findform "cut`cutlow'"
            local cutlowref "`r(ref)'"
            if "`cuthighref'"=="" | "`cutlowref'"=="" {
                display as error "Could not access one or both cutpoint parameters (tried several"
                display as error "_b[] addressing forms). Run 'matrix list e(b)' to see the exact names."
                restore
                exit 198
            }
            local phi "invlogit(`cuthighref' - (@U@))"
            local plo "invlogit(`cutlowref' - (@U@))"
            local Gtmpl "(`phi') - (`plo')"
            local Gptmpl "-(`phi')*(1-(`phi')) + (`plo')*(1-(`plo'))"
            local Gpptmpl "(1-2*(`phi'))*(`phi')*(1-(`phi')) - (1-2*(`plo'))*(`plo')*(1-(`plo'))"
        }
    }
    else if "`family'"=="oprobit" {
        * Same structure as ologit, with normal()/normalden() in place
        * of invlogit(): P(Y=1)=Phi(c1-u); interior categories
        * Phi(c_hi-u)-Phi(c_lo-u); last category 1-Phi(c_lo-u).
        * d/du Phi(c-u) = -phi(c-u); d2/du2 Phi(c-u) = -(c-u)*phi(c-u).
        local kcat = e(k_cat)
        if `outcome'<1 | `outcome'>`kcat' {
            display as error "outcome(`outcome') is not valid (model has `kcat' categories, 1..`kcat')."
            restore
            exit 198
        }
        if `outcome'==1 {
            quietly _bfx_findform "cut1"
            local cut1ref "`r(ref)'"
            if "`cut1ref'"=="" {
                display as error "Could not access the cut1 cutpoint parameter (tried several _b[]"
                display as error "addressing forms). Run 'matrix list e(b)' to see the exact name."
                restore
                exit 198
            }
            local Gtmpl "normal(`cut1ref' - (@U@))"
            local Gptmpl "-normalden(`cut1ref' - (@U@))"
            local Gpptmpl "-(`cut1ref' - (@U@))*normalden(`cut1ref' - (@U@))"
        }
        else if `outcome'==`kcat' {
            local cutlow = `outcome' - 1
            quietly _bfx_findform "cut`cutlow'"
            local cutlowref "`r(ref)'"
            if "`cutlowref'"=="" {
                display as error "Could not access the cut`cutlow' cutpoint parameter (tried several"
                display as error "_b[] addressing forms). Run 'matrix list e(b)' to see the exact name."
                restore
                exit 198
            }
            local Gtmpl "1 - normal(`cutlowref' - (@U@))"
            local Gptmpl "normalden(`cutlowref' - (@U@))"
            local Gpptmpl "(`cutlowref' - (@U@))*normalden(`cutlowref' - (@U@))"
        }
        else {
            local cutlow = `outcome' - 1
            quietly _bfx_findform "cut`outcome'"
            local cuthighref "`r(ref)'"
            quietly _bfx_findform "cut`cutlow'"
            local cutlowref "`r(ref)'"
            if "`cuthighref'"=="" | "`cutlowref'"=="" {
                display as error "Could not access one or both cutpoint parameters (tried several"
                display as error "_b[] addressing forms). Run 'matrix list e(b)' to see the exact names."
                restore
                exit 198
            }
            local Gtmpl "normal(`cuthighref' - (@U@)) - normal(`cutlowref' - (@U@))"
            local Gptmpl "-normalden(`cuthighref' - (@U@)) + normalden(`cutlowref' - (@U@))"
            local Gpptmpl "-(`cuthighref' - (@U@))*normalden(`cuthighref' - (@U@)) + (`cutlowref' - (@U@))*normalden(`cutlowref' - (@U@))"
        }
    }
    else if "`family'"=="tobit" {
        local cmdline = "`e(cmdline)'"
        local ta = .
        local tb = .
        if regexm("`cmdline'", "ll\( *([0-9.eE+-]+) *\)") local ta = real(regexs(1))
        if regexm("`cmdline'", "ul\( *([0-9.eE+-]+) *\)") local tb = real(regexs(1))
        * A limit given as anything other than a plain number (e.g. a variable
        * name, ll(lowvar)) cannot be read from the command line. Stop with an
        * error rather than silently analyzing a different model.
        if (regexm("`cmdline'", "ll\(") & `ta'==.) | (regexm("`cmdline'", "ul\(") & `tb'==.) {
            display as error "bowenfx: ll() and ul() must be given as plain numbers (e.g., ll(0) ul(100))."
            display as error "A variable (or expression) as a censoring limit cannot be read from the"
            display as error "estimation command line, so the limits would be wrong."
            restore
            exit 198
        }
        if `ta'==. & `tb'==. {
            display as text "Note: no ll()/ul() found on the tobit command line; assuming the"
            display as text "      classical default ll(0). Verify this matches your model."
            local ta = 0
        }
        if `ta'!=. & `tb'!=.      local ttype "both"
        else if `ta'!=.           local ttype "ll"
        else                       local ttype "ul"

        quietly _bfx_findform "sigma"
        local sigmaref "`r(ref)'"
        if "`sigmaref'" != "" {
            local tsigma = `sigmaref'
        }
        else {
            local vname "var(e.`depvar')"
            capture local vtest = _b[/`vname']
            if _rc==0 & "`vtest'"!="." {
                local tsigma = sqrt(_b[/`vname'])
            }
            else {
                display as error "Could not access the sigma/variance (scale) parameter"
                display as error "(tried several _b[] addressing forms for 'sigma', and the"
                display as error "Stata 15+ var(e.<depvar>) convention). Run 'matrix list e(b)'"
                display as error "to see the exact name."
                restore
                exit 198
            }
        }

        if "`ttype'"=="ll" {
            local z   "((@U@-(`ta'))/`tsigma')"
            if `unc' {
                local Gtmpl "(`ta')*(1-normal(`z')) + (@U@)*normal(`z') + `tsigma'*normalden(`z')"
                local Gptmpl "normal(`z')"
                local Gpptmpl "normalden(`z')/`tsigma'"
            }
            else {
                local Gtmpl "(@U@) + `tsigma'*normalden(`z')/normal(`z')"
                local lam "(normalden(`z')/normal(`z'))"
                local Gptmpl "1-(`lam')*(`z'+(`lam'))"
                local Gpptmpl "(1/`tsigma')*(`lam')*((`z'+(`lam'))*(`z'+2*(`lam'))-1)"
            }
        }
        else if "`ttype'"=="ul" {
            local zb  "((@U@-(`tb'))/`tsigma')"
            if `unc' {
                local Gtmpl "(`tb')*normal(`zb') + (@U@)*(1-normal(`zb')) - `tsigma'*normalden(`zb')"
                local Gptmpl "1-normal(`zb')"
                local Gpptmpl "-normalden(`zb')/`tsigma'"
            }
            else {
                local Gtmpl "(@U@) - `tsigma'*normalden(`zb')/(1-normal(`zb'))"
                local mu "(normalden(`zb')/(1-normal(`zb')))"
                local Gptmpl "1-(`mu')*((`mu')-`zb')"
                local Gpptmpl "(1/`tsigma')*(`mu')*(3*`zb'*(`mu')-2*(`mu')^2-`zb'^2+1)"
            }
        }
        else {
            local za  "((@U@-(`ta'))/`tsigma')"
            local zb  "((@U@-(`tb'))/`tsigma')"
            if `unc' {
                local Gtmpl "(`ta')*(1-normal(`za')) + (normal(`za')-normal(`zb'))*(@U@) + `tsigma'*(normalden(`za')-normalden(`zb')) + (`tb')*normal(`zb')"
                local Gptmpl "normal(`za')-normal(`zb')"
                local Gpptmpl "(normalden(`za')-normalden(`zb'))/`tsigma'"
            }
            else {
                local Gtmpl "(@U@) + `tsigma'*(normalden(`za')-normalden(`zb'))/(normal(`za')-normal(`zb'))"
                local Nexp "(normal(`za')-normal(`zb'))"
                local Dexp "(normalden(`za')-normalden(`zb'))"
                local Eexp "(`zb'*normalden(`zb')-`za'*normalden(`za'))"
                local Gptmpl "1+(`Eexp')/(`Nexp')-((`Dexp')/(`Nexp'))^2"
                local Epexp "(1/`tsigma')*(normalden(`zb')*(1-(`zb')^2)-normalden(`za')*(1-(`za')^2))"
                local Gpptmpl "(`Epexp')/(`Nexp') - 3*(`Dexp')*(`Eexp')/(`tsigma'*(`Nexp')^2) + 2*(`Dexp')^3/(`tsigma'*(`Nexp')^3)"
            }
        }
        if "`verbose'" != "" display as text "  tobit: ttype=`ttype', " cond(`unc',"unconditional","conditional") " expectation, sigma=`tsigma'"
    }

    local Gtmpl_atmeans "`Gtmpl'"
    local Gptmpl_atmeans "`Gptmpl'"
    local Gpptmpl_atmeans "`Gpptmpl'"
    if inlist("`family'","zinb","zip") {
        local Gtmpl_atmeans "(1-`inflfn'(0`xinfl_atmeans'))*exp(@U@)"
        local Gptmpl_atmeans "`Gtmpl_atmeans'"
        local Gpptmpl_atmeans "`Gtmpl_atmeans'"
    }

    *---------------------------------------------------------------
    * 5b. Predicted Y (fitted value), used as graphs' x-axis.
    *     u_act is the model's actual linear index built from the
    *     OBSERVED F, M, and Z for each row; G() is exactly the same
    *     function defined above, so this respects the tobit
    *     conditional/unconditional choice and the ologit outcome()
    *     category chosen for the effects themselves.
    *---------------------------------------------------------------
    local BB1 "_b[`fbname']"
    if "`nomainm'" != "" local BB2 "0"
    else                  local BB2 "_b[`mbname']"
    local BB3 "_b[`fmbname']"

    * Under nomainM, Structural is identically 0 and Secondary is
    * identical to Total -- both are still computed and returned via r()

    local eff_list "total structural secondary"
    if "`nomainm'" != "" local eff_list "total"

    local xbeq "xb()"
    if inlist("`family'","zinb","zip") local xbeq "xb(#1)"
    local xbr_short "`xbeq' - `BB1'*`Fvar' - `BB2'*`Mvar' - `BB3'*`Fvar'*`Mvar'"

    capture quietly predictnl double __bfx_xbhat = `xbeq' if `esamp'
    if _rc {
        display as error "bowenfx: internal error -- xb() alone failed unexpectedly (r(`=_rc')); this should never happen"
        restore
        exit 499
    }

    local Uact_short   "`xbr_short' + `BB1'*`Fvar' + `BB2'*`Mvar' + `BB3'*`Fvar'*`Mvar'"
    local U0act_short  "`xbr_short' + `BB1'*`Fvar' + `BB2'*`Mvar'"

    local Uact  "0`xbr' + `BB1'*`Fvar' + `BB2'*`Mvar' + `BB3'*`Fvar'*`Mvar'"
    local U0act "0`xbr' + `BB1'*`Fvar' + `BB2'*`Mvar'"

    quietly _bfx_instantiate "`Gtmpl'" "(`Uact_short')"
    local expr_yhat "`r(expr)'"
    capture quietly predictnl double `stub'_yhat = `expr_yhat' if `esamp'
    if _rc {
        capture drop `stub'_yhat
        quietly _bfx_instantiate "`Gtmpl'" "(`Uact')"
        local expr_yhat "`r(expr)'"
        quietly gen double `stub'_yhat = `expr_yhat' if `esamp'
    }
    label variable `stub'_yhat "Predicted Y (full model)"

    * yhat0: predicted Y with the interaction coefficient b3 forced to
    * 0 -- i.e., the fitted value from the restricted (no-F*M) model.
    quietly _bfx_instantiate "`Gtmpl'" "(`U0act_short')"
    local expr_yhat0 "`r(expr)'"
    capture quietly predictnl double `stub'_yhat0 = `expr_yhat0' if `esamp'
    if _rc {
        capture drop `stub'_yhat0
        quietly _bfx_instantiate "`Gtmpl'" "(`U0act')"
        local expr_yhat0 "`r(expr)'"
        quietly gen double `stub'_yhat0 = `expr_yhat0' if `esamp'
    }
    label variable `stub'_yhat0 "Predicted Y (interaction excluded)"

    *---------------------------------------------------------------
    * 6. Build Total / Structural expressions for the detected Case,
    *    using the closed-form Gp()/Gpp() templates from section 5 --
    *    each evaluated ONCE per needed index value, not three times
    *    via finite differences.
    *---------------------------------------------------------------
    if `usecase'==1 {
        local Ufull "0`xbr' + `BB1'*`Fvar' + `BB2'*`Mvar' + `BB3'*`Fvar'*`Mvar'"
        local U0    "0`xbr' + `BB1'*`Fvar' + `BB2'*`Mvar'"
        quietly _bfx_instantiate "`Gpptmpl'" "(`Ufull')"
        local Gpp_full "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`Ufull')"
        local Gp_full "`r(expr)'"
        quietly _bfx_instantiate "`Gpptmpl'" "(`U0')"
        local Gpp_0 "`r(expr)'"
        local expr_total "(`Gpp_full')*(`BB1'+`BB3'*`Mvar')*(`BB2'+`BB3'*`Fvar') + (`Gp_full')*`BB3'"
        * b3=0 makes the outer product just b1*b2, and the +Gp*b3 term
        * vanishes entirely (its own coefficient is the zeroed b3)
        local expr_structural "(`Gpp_0')*`BB1'*`BB2'"
    }
    else if `usecase'==2 {
        local U1full "0`xbr' + `BB1'*`Fvar' + `BB2' + `BB3'*`Fvar'"
        local U0full "0`xbr' + `BB1'*`Fvar'"
        local U1_0   "0`xbr' + `BB1'*`Fvar' + `BB2'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1full')"
        local Gp1 "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U0full')"
        local Gp0 "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1_0')"
        local Gp1_0 "`r(expr)'"
        local expr_total "(`BB1'+`BB3')*(`Gp1') - `BB1'*(`Gp0')"
        * b3=0: U0 is unaffected (b3 never entered it), and the
        * (b1+b3) coefficient on the first term becomes just b1
        local expr_structural "`BB1'*(`Gp1_0') - `BB1'*(`Gp0')"
    }
    else if `usecase'==3 {
        local U1full "0`xbr' + `BB1' + `BB2'*`Mvar' + `BB3'*`Mvar'"
        local U0full "0`xbr' + `BB2'*`Mvar'"
        local U1_0   "0`xbr' + `BB1' + `BB2'*`Mvar'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1full')"
        local Gp1 "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U0full')"
        local Gp0 "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1_0')"
        local Gp1_0 "`r(expr)'"
        local expr_total "(`BB2'+`BB3')*(`Gp1') - `BB2'*(`Gp0')"
        local expr_structural "`BB2'*(`Gp1_0') - `BB2'*(`Gp0')"
    }
    else {
        local U11   "0`xbr' + `BB1' + `BB2' + `BB3'"
        local U10   "0`xbr' + `BB1'"
        local U01   "0`xbr' + `BB2'"
        local U00   "0`xbr'"
        local U11_0 "0`xbr' + `BB1' + `BB2'"
        foreach uu in U11 U10 U01 U00 U11_0 {
            quietly _bfx_instantiate "`Gtmpl'" "(``uu'')"
            local G_`uu' "`r(expr)'"
        }
        local expr_total "(`G_U11')-(`G_U10')-(`G_U01')+(`G_U00')"
        local expr_structural "(`G_U11_0')-(`G_U10')-(`G_U01')+(`G_U00')"
    }
    local expr_secondary  = "(`expr_total') - (`expr_structural')"
    *---------------------------------------------------------------   
    if `usecase'==1 {
        local Ufull_short "`xbr_short' + `BB1'*`Fvar' + `BB2'*`Mvar' + `BB3'*`Fvar'*`Mvar'"
        local U0_short    "`xbr_short' + `BB1'*`Fvar' + `BB2'*`Mvar'"
        quietly _bfx_instantiate "`Gpptmpl'" "(`Ufull_short')"
        local Gpp_full_short "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`Ufull_short')"
        local Gp_full_short "`r(expr)'"
        quietly _bfx_instantiate "`Gpptmpl'" "(`U0_short')"
        local Gpp_0_short "`r(expr)'"
        local expr_total_short "(`Gpp_full_short')*(`BB1'+`BB3'*`Mvar')*(`BB2'+`BB3'*`Fvar') + (`Gp_full_short')*`BB3'"
        local expr_structural_short "(`Gpp_0_short')*`BB1'*`BB2'"
    }
    else if `usecase'==2 {
        local U1full_short "`xbr_short' + `BB1'*`Fvar' + `BB2' + `BB3'*`Fvar'"
        local U0full_short "`xbr_short' + `BB1'*`Fvar'"
        local U1_0_short   "`xbr_short' + `BB1'*`Fvar' + `BB2'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1full_short')"
        local Gp1_short "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U0full_short')"
        local Gp0_short "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1_0_short')"
        local Gp1_0_short "`r(expr)'"
        local expr_total_short "(`BB1'+`BB3')*(`Gp1_short') - `BB1'*(`Gp0_short')"
        local expr_structural_short "`BB1'*(`Gp1_0_short') - `BB1'*(`Gp0_short')"
    }
    else if `usecase'==3 {
        local U1full_short "`xbr_short' + `BB1' + `BB2'*`Mvar' + `BB3'*`Mvar'"
        local U0full_short "`xbr_short' + `BB2'*`Mvar'"
        local U1_0_short   "`xbr_short' + `BB1' + `BB2'*`Mvar'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1full_short')"
        local Gp1_short "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U0full_short')"
        local Gp0_short "`r(expr)'"
        quietly _bfx_instantiate "`Gptmpl'" "(`U1_0_short')"
        local Gp1_0_short "`r(expr)'"
        local expr_total_short "(`BB2'+`BB3')*(`Gp1_short') - `BB2'*(`Gp0_short')"
        local expr_structural_short "`BB2'*(`Gp1_0_short') - `BB2'*(`Gp0_short')"
    }
    else {
        local U11_short   "`xbr_short' + `BB1' + `BB2' + `BB3'"
        local U10_short   "`xbr_short' + `BB1'"
        local U01_short   "`xbr_short' + `BB2'"
        local U00_short   "`xbr_short'"
        local U11_0_short "`xbr_short' + `BB1' + `BB2'"
        foreach uu in U11 U10 U01 U00 U11_0 {
            quietly _bfx_instantiate "`Gtmpl'" "(``uu'_short')"
            local G_`uu'_short "`r(expr)'"
        }
        local expr_total_short "(`G_U11_short')-(`G_U10_short')-(`G_U01_short')+(`G_U00_short')"
        local expr_structural_short "(`G_U11_0_short')-(`G_U10_short')-(`G_U01_short')+(`G_U00_short')"
    }
    local expr_secondary_short = "(`expr_total_short') - (`expr_structural_short')"

    *---------------------------------------------------------------
    * 6b. Length check for Secondary's AVERAGE-EFFECT expression only.
    *---------------------------------------------------------------
    * 6c. atmeans mirror: identical mechanism to section 6, using
    *     xbr_atmeans / Gptmpl_atmeans / Gpptmpl_atmeans and meanF/
    *     meanM in place of the live data.
    *
    *     Secondary's average-effect SE, when the standard average
    *     effect's Secondary expression is unsafe, is obtained directly
    *     via a numerical-gradient method (section 7a) rather than by
    *     substituting a different quantity 
    *---------------------------------------------------------------
    local need_atmeans = ("`atmeans'" != "")
    if `need_atmeans' {
        if `usecase'==1 {
            local Ufull "0`xbr_atmeans' + `BB1'*`meanF' + `BB2'*`meanM' + `BB3'*`meanF'*`meanM'"
            local U0    "0`xbr_atmeans' + `BB1'*`meanF' + `BB2'*`meanM'"
            quietly _bfx_instantiate "`Gpptmpl_atmeans'" "(`Ufull')"
            local aGpp_full "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`Ufull')"
            local aGp_full "`r(expr)'"
            quietly _bfx_instantiate "`Gpptmpl_atmeans'" "(`U0')"
            local aGpp_0 "`r(expr)'"
            local atm_expr_total "(`aGpp_full')*(`BB1'+`BB3'*`meanM')*(`BB2'+`BB3'*`meanF') + (`aGp_full')*`BB3'"
            local atm_expr_structural "(`aGpp_0')*`BB1'*`BB2'"
        }
        else if `usecase'==2 {
            local U1full "0`xbr_atmeans' + `BB1'*`meanF' + `BB2' + `BB3'*`meanF'"
            local U0full "0`xbr_atmeans' + `BB1'*`meanF'"
            local U1_0   "0`xbr_atmeans' + `BB1'*`meanF' + `BB2'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1full')"
            local aGp1 "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U0full')"
            local aGp0 "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1_0')"
            local aGp1_0 "`r(expr)'"
            local atm_expr_total "(`BB1'+`BB3')*(`aGp1') - `BB1'*(`aGp0')"
            local atm_expr_structural "`BB1'*(`aGp1_0') - `BB1'*(`aGp0')"
        }
        else if `usecase'==3 {
            local U1full "0`xbr_atmeans' + `BB1' + `BB2'*`meanM' + `BB3'*`meanM'"
            local U0full "0`xbr_atmeans' + `BB2'*`meanM'"
            local U1_0   "0`xbr_atmeans' + `BB1' + `BB2'*`meanM'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1full')"
            local aGp1 "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U0full')"
            local aGp0 "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1_0')"
            local aGp1_0 "`r(expr)'"
            local atm_expr_total "(`BB2'+`BB3')*(`aGp1') - `BB2'*(`aGp0')"
            local atm_expr_structural "`BB2'*(`aGp1_0') - `BB2'*(`aGp0')"
        }
        else {
            local U11   "0`xbr_atmeans' + `BB1' + `BB2' + `BB3'"
            local U10   "0`xbr_atmeans' + `BB1'"
            local U01   "0`xbr_atmeans' + `BB2'"
            local U00   "0`xbr_atmeans'"
            local U11_0 "0`xbr_atmeans' + `BB1' + `BB2'"
            foreach uu in U11 U10 U01 U00 U11_0 {
                quietly _bfx_instantiate "`Gtmpl_atmeans'" "(``uu'')"
                local aG_`uu' "`r(expr)'"
            }
            local atm_expr_total "(`aG_U11')-(`aG_U10')-(`aG_U01')+(`aG_U00')"
            local atm_expr_structural "(`aG_U11_0')-(`aG_U10')-(`aG_U01')+(`aG_U00')"
        }
        * Atm_expr_secondary is no longer built at all -- section 7b
        * now gets Secondary's at-means point estimate and SE from the
        * joint covariance of a single two-equation nlcom call on
        * atm_expr_total/atm_expr_structural, which never requires
        * concatenating their text and so never risks this limit.
    }
    *---------------------------------------------------------------
    * 6d. ctrlmeans mirror: F and M keep their own real,
    *     per-observation values -- exactly as the standard average
    *     effect (section 6) does -- but xbr_atmeans (controls at
    *     their sample means, still written symbolically in terms of
    *     _b[Z1] etc., never dropped -- see section 6's own comments
    *     on why a plugged-in numeric residual would not do) replaces
    *     xbr (each observation's own control values) in the index.
    *     A genuinely different quantity from atmeans (which freezes
    *     F and M too, at one point) and from the standard average
    *     effect (which lets the controls vary by observation): this
    *     isolates F and M's real values and real joint distribution
    *     while neutralizing only the nuisance variation coming from
    *     the controls.
    *---------------------------------------------------------------
    local need_ctrlmeans = ("`ctrlmeans'" != "")
    if `need_ctrlmeans' {
        if `usecase'==1 {
            local Ufull_cm "0`xbr_atmeans' + `BB1'*`Fvar' + `BB2'*`Mvar' + `BB3'*`Fvar'*`Mvar'"
            local U0_cm    "0`xbr_atmeans' + `BB1'*`Fvar' + `BB2'*`Mvar'"
            quietly _bfx_instantiate "`Gpptmpl_atmeans'" "(`Ufull_cm')"
            local Gpp_full_cm "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`Ufull_cm')"
            local Gp_full_cm "`r(expr)'"
            quietly _bfx_instantiate "`Gpptmpl_atmeans'" "(`U0_cm')"
            local Gpp_0_cm "`r(expr)'"
            local cm_expr_total "(`Gpp_full_cm')*(`BB1'+`BB3'*`Mvar')*(`BB2'+`BB3'*`Fvar') + (`Gp_full_cm')*`BB3'"
            local cm_expr_structural "(`Gpp_0_cm')*`BB1'*`BB2'"
        }
        else if `usecase'==2 {
            local U1full_cm "0`xbr_atmeans' + `BB1'*`Fvar' + `BB2' + `BB3'*`Fvar'"
            local U0full_cm "0`xbr_atmeans' + `BB1'*`Fvar'"
            local U1_0_cm   "0`xbr_atmeans' + `BB1'*`Fvar' + `BB2'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1full_cm')"
            local Gp1_cm "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U0full_cm')"
            local Gp0_cm "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1_0_cm')"
            local Gp1_0_cm "`r(expr)'"
            local cm_expr_total "(`BB1'+`BB3')*(`Gp1_cm') - `BB1'*(`Gp0_cm')"
            local cm_expr_structural "`BB1'*(`Gp1_0_cm') - `BB1'*(`Gp0_cm')"
        }
        else if `usecase'==3 {
            local U1full_cm "0`xbr_atmeans' + `BB1' + `BB2'*`Mvar' + `BB3'*`Mvar'"
            local U0full_cm "0`xbr_atmeans' + `BB2'*`Mvar'"
            local U1_0_cm   "0`xbr_atmeans' + `BB1' + `BB2'*`Mvar'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1full_cm')"
            local Gp1_cm "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U0full_cm')"
            local Gp0_cm "`r(expr)'"
            quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1_0_cm')"
            local Gp1_0_cm "`r(expr)'"
            local cm_expr_total "(`BB2'+`BB3')*(`Gp1_cm') - `BB2'*(`Gp0_cm')"
            local cm_expr_structural "`BB2'*(`Gp1_0_cm') - `BB2'*(`Gp0_cm')"
        }
        else {
            local U11_cm   "0`xbr_atmeans' + `BB1' + `BB2' + `BB3'"
            local U10_cm   "0`xbr_atmeans' + `BB1'"
            local U01_cm   "0`xbr_atmeans' + `BB2'"
            local U00_cm   "0`xbr_atmeans'"
            local U11_0_cm "0`xbr_atmeans' + `BB1' + `BB2'"
            foreach uu in U11_cm U10_cm U01_cm U00_cm U11_0_cm {
                quietly _bfx_instantiate "`Gtmpl_atmeans'" "(``uu'')"
                local cG_`uu' "`r(expr)'"
            }
            local cm_expr_total "(`cG_U11_cm')-(`cG_U10_cm')-(`cG_U01_cm')+(`cG_U00_cm')"
            local cm_expr_structural "(`cG_U11_0_cm')-(`cG_U10_cm')-(`cG_U01_cm')+(`cG_U00_cm')"
        }
        local cm_expr_secondary = "(`cm_expr_total') - (`cm_expr_structural')"

        *-------------------------------------------------------
        * 6e. Length check for ctrlmeans's Secondary expression --
        *     identical logic to section 6b, applied to
        *     cm_expr_secondary. ctrlmeans uses predictnl/margins
        *     (F and M vary by observation, same as the standard
        *     average effect), NOT nlcom, so it is NOT immune to
        *     this limit the way atmeans is -- it can hit the
        *     identical wall, for the identical reason, for the
        *     identical one family/Case combination.
        *-------------------------------------------------------
        local nparens_cm = length("`cm_expr_secondary'") - length(subinstr("`cm_expr_secondary'","(","",.))
        local secondary_cm_safe = (`nparens_cm' <= 240)
    }
    else {
        local secondary_cm_safe 1
    }

    *---------------------------------------------------------------
    * 7. predictnl (observation-level effect + SE + CI) and margins
    *    (average partial effect + SE + z + p + CI) for Total and
    *    Structural.
    *---------------------------------------------------------------
    foreach eff in total structural {
        capture quietly predictnl double `stub'_`eff' = `expr_`eff'_short' if `esamp', ///
            se(`stub'_`eff'_se) ci(`stub'_`eff'_lb `stub'_`eff'_ub) level(`level')
        local `eff'_safe = (_rc == 0)
        if ``eff'_safe' {
            capture quietly margins if `esamp', expression(`expr_`eff'_short') level(`level') noesample
            local `eff'_safe = (_rc == 0)
        }
        if !``eff'_safe' {
            * predictnl and/or margins failed (almost certainly r(130),
            * "expression too long", though any failure is treated the
            * same way here) -- discard whatever either call may have
            * partially created before falling back, so the fallback
            * below starts clean.
            capture drop `stub'_`eff' `stub'_`eff'_se `stub'_`eff'_lb `stub'_`eff'_ub
        }

        if ``eff'_safe' {
            tempname tbl_`eff'
            matrix `tbl_`eff'' = r(table)
            local ape_`eff' = `tbl_`eff''[1,1]
            local se_`eff'  = `tbl_`eff''[2,1]
            local z_`eff'   = `tbl_`eff''[3,1]
            local p_`eff'   = `tbl_`eff''[4,1]
            local ll_`eff'  = `tbl_`eff''[5,1]
            local ul_`eff'  = `tbl_`eff''[6,1]
            local eff_numgrad_`eff' = 0
        }
        else {
            * Numerical-gradient fallback for this single effect --
            * see section 7a's fuller
            * comments for the mechanism/step-size rationale; this is
            * the identical technique, applied to ONE effect's own
            * gradient rather than a difference of two.
            quietly gen double `stub'_`eff' = (`expr_`eff'') if `esamp'

            local relevant_coefs_`eff' ""
            foreach nm of local bnames {
                local target "_b[`nm']"
                if strpos(`"`expr_`eff''"', `"`target'"') > 0 {
                    capture local sechk_`eff' = _se[`nm']
                    if _rc == 0 & "`sechk_`eff''" != "." & `sechk_`eff'' != 0 {
                        local relevant_coefs_`eff' "`relevant_coefs_`eff'' `nm'"
                    }
                }
            }
            local nrel_`eff' : word count `relevant_coefs_`eff''
            if `nrel_`eff'' == 0 {
                display as error "bowenfx: internal error -- no coefficients detected in `eff''s expression"
                restore
                exit 499
            }

            local stepconst = 6.055454452393343e-06
            tempname gradvec_`eff' Vsub_`eff' varmat_`eff'
            matrix `gradvec_`eff'' = J(1, `nrel_`eff'', 0)
            matrix `Vsub_`eff'' = J(`nrel_`eff'', `nrel_`eff'', 0)
            tempvar bfxp_`eff' bfxm_`eff'

            local effgradlist_`eff' ""
            local kk = 0
            foreach nm of local relevant_coefs_`eff' {
                local kk = `kk' + 1
                tempvar effgrad_`eff'_`kk'
                local effgradlist_`eff' "`effgradlist_`eff'' `effgrad_`eff'_`kk''"

                local bk  = _b[`nm']
                local sek = _se[`nm']
                local h = `stepconst' * `sek'
                local bp = `bk' + `h'
                local bm = `bk' - `h'

                local eqname_nm ""
                local varpart_nm "`nm'"
                if regexm("`nm'", "^([^:]+):(.+)$") {
                    local eqname_nm = regexs(1)
                    local varpart_nm = regexs(2)
                }
                if "`varpart_nm'"=="_cons" local xnm_expr "1"
                else {
                    quietly _bfx_fullterm "`varpart_nm'"
                    local xnm_expr "`r(expr)'"
                }
                tempvar xbhat_p_`eff' xbhat_m_`eff'
                quietly gen double `xbhat_p_`eff'' = __bfx_xbhat + `h'*(`xnm_expr') if `esamp'
                quietly gen double `xbhat_m_`eff'' = __bfx_xbhat - `h'*(`xnm_expr') if `esamp'

                local et_p = subinstr(subinstr(`"`expr_`eff'_short'"', "`xbeq'", "(`xbhat_p_`eff'')", .), "_b[`nm']", "(`bp')", .)
                local et_m = subinstr(subinstr(`"`expr_`eff'_short'"', "`xbeq'", "(`xbhat_m_`eff'')", .), "_b[`nm']", "(`bm')", .)

                quietly gen double `bfxp_`eff'' = (`et_p') if `esamp'
                quietly gen double `bfxm_`eff'' = (`et_m') if `esamp'

                quietly gen double `effgrad_`eff'_`kk'' = (`bfxp_`eff'' - `bfxm_`eff'') / (2*`h') if `esamp'

                quietly summarize `bfxp_`eff'', meanonly
                local mean_p = r(mean)
                quietly summarize `bfxm_`eff'', meanonly
                local mean_m = r(mean)
                quietly drop `bfxp_`eff'' `bfxm_`eff''

                matrix `gradvec_`eff''[1,`kk'] = (`mean_p' - `mean_m') / (2*`h')
            }

            local ii = 0
            foreach nm_i of local relevant_coefs_`eff' {
                local ii = `ii' + 1
                local jj = 0
                foreach nm_j of local relevant_coefs_`eff' {
                    local jj = `jj' + 1
                    matrix `Vsub_`eff''[`ii',`jj'] = el(e(V), colnumb(e(V),"`nm_i'"), colnumb(e(V),"`nm_j'"))
                }
            }

            matrix `varmat_`eff'' = `gradvec_`eff'' * `Vsub_`eff'' * `gradvec_`eff'''

            quietly summarize `stub'_`eff', meanonly
            local ape_`eff' = r(mean)
            local se_`eff'  = sqrt(`varmat_`eff''[1,1])
            local z_`eff'   = `ape_`eff''/`se_`eff''
            local p_`eff'   = 2*(1-normal(abs(`z_`eff'')))
            local critval = invnormal(1 - (1-`level'/100)/2)
            local ll_`eff'  = `ape_`eff'' - `critval'*`se_`eff''
            local ul_`eff'  = `ape_`eff'' + `critval'*`se_`eff''

            quietly gen double `stub'_`eff'_var = 0 if `esamp'
            forvalues k = 1/`nrel_`eff'' {
                forvalues l = 1/`nrel_`eff'' {
                    local vkl = `Vsub_`eff''[`k',`l']
                    local sgk : word `k' of `effgradlist_`eff''
                    local sgl : word `l' of `effgradlist_`eff''
                    quietly replace `stub'_`eff'_var = `stub'_`eff'_var + (`sgk')*(`sgl')*(`vkl') if `esamp'
                }
            }
            quietly gen double `stub'_`eff'_se = sqrt(`stub'_`eff'_var) if `esamp'
            quietly gen double `stub'_`eff'_lb = `stub'_`eff' - `critval'*`stub'_`eff'_se if `esamp'
            quietly gen double `stub'_`eff'_ub = `stub'_`eff' + `critval'*`stub'_`eff'_se if `esamp'
            drop `stub'_`eff'_var

            * section 8's graph code unconditionally expects a
            * tbl_`eff' matrix to exist 
            tempname tbl_`eff'
            matrix `tbl_`eff'' = J(6,1,.)
            matrix `tbl_`eff''[1,1] = `ape_`eff''
            matrix `tbl_`eff''[2,1] = `se_`eff''
            matrix `tbl_`eff''[3,1] = `z_`eff''
            matrix `tbl_`eff''[4,1] = `p_`eff''
            matrix `tbl_`eff''[5,1] = `ll_`eff''
            matrix `tbl_`eff''[6,1] = `ul_`eff''
            local eff_numgrad_`eff' = 1
        }
        return scalar ape_`eff'    = `ape_`eff''
        return scalar se_`eff'     = `se_`eff''
        return scalar z_`eff'      = `z_`eff''
        return scalar p_`eff'      = `p_`eff''
        return scalar ape_lb_`eff' = `ll_`eff''
        return scalar ape_ub_`eff' = `ul_`eff''
        return scalar `eff'_numgrad = `eff_numgrad_`eff''
    }

    *---------------------------------------------------------------
    * 7a. Secondary -- If expr_secondary's combined text is
    *     safely under Stata's limit (secondary_avg_safe, determined
    *     below via capture), computed exactly as Total/Structural above. 
    *---------------------------------------------------------------
    capture quietly predictnl double `stub'_secondary = `expr_secondary_short' if `esamp', ///
        se(`stub'_secondary_se) ci(`stub'_secondary_lb `stub'_secondary_ub) level(`level')
    local secondary_avg_safe = (_rc == 0)
    if `secondary_avg_safe' {
        capture quietly margins if `esamp', expression(`expr_secondary_short') level(`level') noesample
        local secondary_avg_safe = (_rc == 0)
    }
    if !`secondary_avg_safe' {
        capture drop `stub'_secondary `stub'_secondary_se `stub'_secondary_lb `stub'_secondary_ub
    }
    local secondary_avg_unavailable = !`secondary_avg_safe'
    if `secondary_avg_safe' {
        tempname tbl_secondary
        matrix `tbl_secondary' = r(table)
        local ape_secondary = `tbl_secondary'[1,1]
        local se_secondary  = `tbl_secondary'[2,1]
        local z_secondary   = `tbl_secondary'[3,1]
        local p_secondary   = `tbl_secondary'[4,1]
        local ll_secondary  = `tbl_secondary'[5,1]
        local ul_secondary  = `tbl_secondary'[6,1]
    }
    else {
        local relevant_coefs ""
        foreach nm of local bnames {
            local target "_b[`nm']"
            if strpos(`"`expr_total'"', `"`target'"') > 0 | strpos(`"`expr_structural'"', `"`target'"') > 0 {
                * Skip factor-variable base/omitted levels and any
                * other coefficient with no estimated SE -- see block
                * 1's own comment above for the full rationale.
                * Checked as exactly 0 as well as missing -- see block
                * 1's own updated comment for why.
                capture local sechk = _se[`nm']
                if _rc == 0 & "`sechk'" != "." & `sechk' != 0 {
                    local relevant_coefs "`relevant_coefs' `nm'"
                }
            }
        }
        local nrel : word count `relevant_coefs'
        if `nrel' == 0 {
            display as error "bowenfx: internal error -- no coefficients detected in Secondary's expression"
            restore
            exit 499
        }

        * eps^(1/3) for IEEE double precision -- see comments above.
        local stepconst = 6.055454452393343e-06
        tempname gradvec Vsub varmat
        matrix `gradvec' = J(1, `nrel', 0)
        matrix `Vsub' = J(`nrel', `nrel', 0)
        tempvar bfx_a bfx_b bfx_c bfx_d

        local secgradlist ""
        local kk = 0
        foreach nm of local relevant_coefs {
            local kk = `kk' + 1
            tempvar secgrad`kk'
            local secgradlist "`secgradlist' `secgrad`kk''"

            local bk  = _b[`nm']
            local sek = _se[`nm']
            local h = `stepconst' * `sek'
            local bp = `bk' + `h'
            local bm = `bk' - `h'

            * Build the perturbed expressions from
            * expr_total_short/expr_structural_short (xb()-based),
            * with `xbeq' itself further replaced by a short,
            * already-shifted index variable -- see the note above
            * (where __bfx_xbhat is built) for
            * the full mechanism and why it is exact, not approximate.
            local eqname_nm ""
            local varpart_nm "`nm'"
            if regexm("`nm'", "^([^:]+):(.+)$") {
                local eqname_nm = regexs(1)
                local varpart_nm = regexs(2)
            }
            if "`varpart_nm'"=="_cons" local xnm_expr "1"
            else {
                quietly _bfx_fullterm "`varpart_nm'"
                local xnm_expr "`r(expr)'"
            }
            tempvar xbhat_p xbhat_m
            quietly gen double `xbhat_p' = __bfx_xbhat + `h'*(`xnm_expr') if `esamp'
            quietly gen double `xbhat_m' = __bfx_xbhat - `h'*(`xnm_expr') if `esamp'

            local et_p = subinstr(subinstr(`"`expr_total_short'"', "`xbeq'", "(`xbhat_p')", .), "_b[`nm']", "(`bp')", .)
            local es_p = subinstr(subinstr(`"`expr_structural_short'"', "`xbeq'", "(`xbhat_p')", .), "_b[`nm']", "(`bp')", .)
            local et_m = subinstr(subinstr(`"`expr_total_short'"', "`xbeq'", "(`xbhat_m')", .), "_b[`nm']", "(`bm')", .)
            local es_m = subinstr(subinstr(`"`expr_structural_short'"', "`xbeq'", "(`xbhat_m')", .), "_b[`nm']", "(`bm')", .)

            quietly gen double `bfx_a' = (`et_p') if `esamp'
            quietly gen double `bfx_b' = (`es_p') if `esamp'
            quietly gen double `bfx_c' = (`et_m') if `esamp'
            quietly gen double `bfx_d' = (`es_m') if `esamp'

            quietly gen double `secgrad`kk'' = (`bfx_a' - `bfx_b' - `bfx_c' + `bfx_d') / (2*`h') if `esamp'

            quietly summarize `bfx_a', meanonly
            local mean_et_p = r(mean)
            quietly summarize `bfx_b', meanonly
            local mean_es_p = r(mean)
            local Sbar_p = `mean_et_p' - `mean_es_p'
            quietly summarize `bfx_c', meanonly
            local mean_et_m = r(mean)
            quietly summarize `bfx_d', meanonly
            local mean_es_m = r(mean)
            local Sbar_m = `mean_et_m' - `mean_es_m'
            quietly drop `bfx_a' `bfx_b' `bfx_c' `bfx_d'

            matrix `gradvec'[1,`kk'] = (`Sbar_p' - `Sbar_m') / (2*`h')
        }

        local ii = 0
        foreach nm_i of local relevant_coefs {
            local ii = `ii' + 1
            local jj = 0
            foreach nm_j of local relevant_coefs {
                local jj = `jj' + 1
                matrix `Vsub'[`ii',`jj'] = el(e(V), colnumb(e(V),"`nm_i'"), colnumb(e(V),"`nm_j'"))
            }
        }

        matrix `varmat' = `gradvec' * `Vsub' * `gradvec''

        quietly gen double `stub'_secondary = `stub'_total - `stub'_structural if `esamp'
        local ape_secondary = `ape_total' - `ape_structural'
        local se_secondary  = sqrt(`varmat'[1,1])
        local z_secondary   = `ape_secondary'/`se_secondary'
        local p_secondary   = 2*(1-normal(abs(`z_secondary')))
        local critval = invnormal(1 - (1-`level'/100)/2)
        local ll_secondary  = `ape_secondary' - `critval'*`se_secondary'
        local ul_secondary  = `ape_secondary' + `critval'*`se_secondary'

        quietly gen double `stub'_secondary_var = 0 if `esamp'
        forvalues k = 1/`nrel' {
            forvalues l = 1/`nrel' {
                local vkl = `Vsub'[`k',`l']
                local sgk : word `k' of `secgradlist'
                local sgl : word `l' of `secgradlist'
                quietly replace `stub'_secondary_var = `stub'_secondary_var + (`sgk')*(`sgl')*(`vkl') if `esamp'
            }
        }
        quietly gen double `stub'_secondary_se = sqrt(`stub'_secondary_var) if `esamp'
        quietly gen double `stub'_secondary_lb = `stub'_secondary - `critval'*`stub'_secondary_se if `esamp'
        quietly gen double `stub'_secondary_ub = `stub'_secondary + `critval'*`stub'_secondary_se if `esamp'
        drop `stub'_secondary_var

        * section 8's graph code unconditionally expects a tbl_secondary
        * matrix to exist (same as the safe branch above provides) --
        * build one by hand here, matching r(table)'s row layout.
        tempname tbl_secondary
        matrix `tbl_secondary' = J(6,1,.)
        matrix `tbl_secondary'[1,1] = `ape_secondary'
        matrix `tbl_secondary'[2,1] = `se_secondary'
        matrix `tbl_secondary'[3,1] = `z_secondary'
        matrix `tbl_secondary'[4,1] = `p_secondary'
        matrix `tbl_secondary'[5,1] = `ll_secondary'
        matrix `tbl_secondary'[6,1] = `ul_secondary'
    }
    return scalar ape_secondary    = `ape_secondary'
    return scalar se_secondary     = `se_secondary'
    return scalar z_secondary      = `z_secondary'
    return scalar p_secondary      = `p_secondary'
    return scalar ape_lb_secondary = `ll_secondary'
    return scalar ape_ub_secondary = `ul_secondary'
    return scalar secondary_avg_unavailable = 0
    return scalar secondary_avg_numgrad = `secondary_avg_unavailable'

    quietly gen double __bfx_chk = `stub'_total - (`stub'_structural + `stub'_secondary) if `esamp'
    quietly summarize __bfx_chk, meanonly
    local diagcheck = r(mean)
    quietly drop __bfx_chk

    *---------------------------------------------------------------
    * 7b. Rescaled (raw F,M-scale) average effects, if
    *     logf and/or logm. Only meaningful for Cases 1-3 (Case 4 has
    *     no continuous F/M to rescale) -- Case validity of logf/logm
    *     was already checked in section 2a.
    *---------------------------------------------------------------
    if `need_rescale' {
        if `logf' & `logm'  local wexpr "1/(exp(`Fvar')*exp(`Mvar'))"
        else if `logf'      local wexpr "1/exp(`Fvar')"
        else                 local wexpr "1/exp(`Mvar')"

        local expr_total_raw      "(`expr_total')*(`wexpr')"
        local expr_structural_raw "(`expr_structural')*(`wexpr')"

        quietly gen double `stub'_total_raw      = `stub'_total      * (`wexpr') if `esamp'
        quietly gen double `stub'_structural_raw = `stub'_structural * (`wexpr') if `esamp'
        quietly gen double `stub'_secondary_raw  = `stub'_secondary  * (`wexpr') if `esamp'

        quietly summarize `stub'_total_raw, meanonly
        local ape_total_raw = r(mean)
        quietly summarize `stub'_structural_raw, meanonly
        local ape_structural_raw = r(mean)
        quietly summarize `stub'_secondary_raw, meanonly
        local ape_secondary_raw = r(mean)

        local relevant_coefs_raw ""
        foreach nm of local bnames {
            local target "_b[`nm']"
            if strpos(`"`expr_total'"', `"`target'"') > 0 | strpos(`"`expr_structural'"', `"`target'"') > 0 {
                * Skip factor-variable base/omitted levels and any
                * other coefficient with no estimated SE 
                capture local sechk_raw = _se[`nm']
                if _rc == 0 & "`sechk_raw'" != "." & `sechk_raw' != 0 {
                    local relevant_coefs_raw "`relevant_coefs_raw' `nm'"
                }
            }
        }
        local nrel_raw : word count `relevant_coefs_raw'
        if `nrel_raw' == 0 {
            display as error "bowenfx: internal error -- no coefficients detected in the rescaled expression"
            restore
            exit 499
        }

        local stepconst = 6.055454452393343e-06
        tempname gradvec_traw gradvec_sraw Vsub_raw
        matrix `gradvec_traw' = J(1, `nrel_raw', 0)
        matrix `gradvec_sraw' = J(1, `nrel_raw', 0)
        matrix `Vsub_raw' = J(`nrel_raw', `nrel_raw', 0)
        tempvar bfxraw_a

        local kk = 0
        foreach nm of local relevant_coefs_raw {
            local kk = `kk' + 1
            local bk  = _b[`nm']
            local sek = _se[`nm']
            local h = `stepconst' * `sek'
            local bp = `bk' + `h'
            local bm = `bk' - `h'

            local eqname_nm ""
            local varpart_nm "`nm'"
            if regexm("`nm'", "^([^:]+):(.+)$") {
                local eqname_nm = regexs(1)
                local varpart_nm = regexs(2)
            }
            if "`varpart_nm'"=="_cons" local xnm_expr "1"
            else {
                quietly _bfx_fullterm "`varpart_nm'"
                local xnm_expr "`r(expr)'"
            }
            tempvar xbhat_p_raw xbhat_m_raw
            quietly gen double `xbhat_p_raw' = __bfx_xbhat + `h'*(`xnm_expr') if `esamp'
            quietly gen double `xbhat_m_raw' = __bfx_xbhat - `h'*(`xnm_expr') if `esamp'

            * Total_raw's gradient component at this coefficient.
            local et_p = "(" + subinstr(subinstr(`"`expr_total_short'"', "`xbeq'", "(`xbhat_p_raw')", .), "_b[`nm']", "(`bp')", .) + ")*(`wexpr')"
            local et_m = "(" + subinstr(subinstr(`"`expr_total_short'"', "`xbeq'", "(`xbhat_m_raw')", .), "_b[`nm']", "(`bm')", .) + ")*(`wexpr')"
            quietly gen double `bfxraw_a' = (`et_p') if `esamp'
            quietly summarize `bfxraw_a', meanonly
            local mean_tp = r(mean)
            quietly drop `bfxraw_a'
            quietly gen double `bfxraw_a' = (`et_m') if `esamp'
            quietly summarize `bfxraw_a', meanonly
            local mean_tm = r(mean)
            quietly drop `bfxraw_a'
            matrix `gradvec_traw'[1,`kk'] = (`mean_tp' - `mean_tm') / (2*`h')

            * Structural_raw's gradient component at this coefficient.
            local es_p = "(" + subinstr(subinstr(`"`expr_structural_short'"', "`xbeq'", "(`xbhat_p_raw')", .), "_b[`nm']", "(`bp')", .) + ")*(`wexpr')"
            local es_m = "(" + subinstr(subinstr(`"`expr_structural_short'"', "`xbeq'", "(`xbhat_m_raw')", .), "_b[`nm']", "(`bm')", .) + ")*(`wexpr')"
            quietly gen double `bfxraw_a' = (`es_p') if `esamp'
            quietly summarize `bfxraw_a', meanonly
            local mean_sp = r(mean)
            quietly drop `bfxraw_a'
            quietly gen double `bfxraw_a' = (`es_m') if `esamp'
            quietly summarize `bfxraw_a', meanonly
            local mean_sm = r(mean)
            quietly drop `bfxraw_a'
            matrix `gradvec_sraw'[1,`kk'] = (`mean_sp' - `mean_sm') / (2*`h')
        }

        local ii = 0
        foreach nm_i of local relevant_coefs_raw {
            local ii = `ii' + 1
            local jj = 0
            foreach nm_j of local relevant_coefs_raw {
                local jj = `jj' + 1
                matrix `Vsub_raw'[`ii',`jj'] = el(e(V), colnumb(e(V),"`nm_i'"), colnumb(e(V),"`nm_j'"))
            }
        }

        tempname varmat_traw varmat_sraw varmat_secraw gradvec_secraw
        matrix `varmat_traw' = `gradvec_traw' * `Vsub_raw' * `gradvec_traw''
        local se_total_raw = sqrt(`varmat_traw'[1,1])

        matrix `varmat_sraw' = `gradvec_sraw' * `Vsub_raw' * `gradvec_sraw''
        local se_structural_raw = sqrt(`varmat_sraw'[1,1])

        matrix `gradvec_secraw' = `gradvec_traw' - `gradvec_sraw'
        matrix `varmat_secraw' = `gradvec_secraw' * `Vsub_raw' * `gradvec_secraw''
        local se_secondary_raw = sqrt(`varmat_secraw'[1,1])

        local critval_raw = invnormal(1 - (1-`level'/100)/2)

        local z_total_raw  = `ape_total_raw'/`se_total_raw'
        local p_total_raw  = 2*(1-normal(abs(`z_total_raw')))
        local ll_total_raw = `ape_total_raw' - `critval_raw'*`se_total_raw'
        local ul_total_raw = `ape_total_raw' + `critval_raw'*`se_total_raw'

        local z_structural_raw  = `ape_structural_raw'/`se_structural_raw'
        local p_structural_raw  = 2*(1-normal(abs(`z_structural_raw')))
        local ll_structural_raw = `ape_structural_raw' - `critval_raw'*`se_structural_raw'
        local ul_structural_raw = `ape_structural_raw' + `critval_raw'*`se_structural_raw'

        local z_secondary_raw  = `ape_secondary_raw'/`se_secondary_raw'
        local p_secondary_raw  = 2*(1-normal(abs(`z_secondary_raw')))
        local ll_secondary_raw = `ape_secondary_raw' - `critval_raw'*`se_secondary_raw'
        local ul_secondary_raw = `ape_secondary_raw' + `critval_raw'*`se_secondary_raw'

        quietly gen double `stub'_total_raw_se = `stub'_total_se * abs(`wexpr') if `esamp'
        quietly gen double `stub'_total_raw_lb = `stub'_total_lb * (`wexpr') if `esamp'
        quietly gen double `stub'_total_raw_ub = `stub'_total_ub * (`wexpr') if `esamp'
        quietly gen double `stub'_structural_raw_se = `stub'_structural_se * abs(`wexpr') if `esamp'
        quietly gen double `stub'_structural_raw_lb = `stub'_structural_lb * (`wexpr') if `esamp'
        quietly gen double `stub'_structural_raw_ub = `stub'_structural_ub * (`wexpr') if `esamp'
        quietly gen double `stub'_secondary_raw_se = `stub'_secondary_se * abs(`wexpr') if `esamp'
        quietly gen double `stub'_secondary_raw_lb = `stub'_secondary_lb * (`wexpr') if `esamp'
        quietly gen double `stub'_secondary_raw_ub = `stub'_secondary_ub * (`wexpr') if `esamp'

        return scalar ape_total_raw    = `ape_total_raw'
        return scalar se_total_raw     = `se_total_raw'
        return scalar z_total_raw      = `z_total_raw'
        return scalar p_total_raw      = `p_total_raw'
        return scalar ape_lb_total_raw = `ll_total_raw'
        return scalar ape_ub_total_raw = `ul_total_raw'
        return scalar ape_structural_raw    = `ape_structural_raw'
        return scalar se_structural_raw     = `se_structural_raw'
        return scalar z_structural_raw      = `z_structural_raw'
        return scalar p_structural_raw      = `p_structural_raw'
        return scalar ape_lb_structural_raw = `ll_structural_raw'
        return scalar ape_ub_structural_raw = `ul_structural_raw'
        return scalar ape_secondary_raw    = `ape_secondary_raw'
        return scalar se_secondary_raw     = `se_secondary_raw'
        return scalar z_secondary_raw      = `z_secondary_raw'
        return scalar p_secondary_raw      = `p_secondary_raw'
        return scalar ape_lb_secondary_raw = `ll_secondary_raw'
        return scalar ape_ub_secondary_raw = `ul_secondary_raw'
    }

    *---------------------------------------------------------------
    * 7-cm. ctrlmeans: predictnl+margins for Total/Structural
    *---------------------------------------------------------------
    if `need_ctrlmeans' {
        foreach eff in total structural {
            quietly predictnl double `stub'_cm_`eff' = `cm_expr_`eff'' if `esamp', ///
                se(`stub'_cm_`eff'_se) ci(`stub'_cm_`eff'_lb `stub'_cm_`eff'_ub) level(`level')

            quietly margins if `esamp', expression(`cm_expr_`eff'') level(`level') noesample
            tempname cmtbl_`eff'
            matrix `cmtbl_`eff'' = r(table)
            local ape_cm_`eff' = `cmtbl_`eff''[1,1]
            local se_cm_`eff'  = `cmtbl_`eff''[2,1]
            local z_cm_`eff'   = `cmtbl_`eff''[3,1]
            local p_cm_`eff'   = `cmtbl_`eff''[4,1]
            local ll_cm_`eff'  = `cmtbl_`eff''[5,1]
            local ul_cm_`eff'  = `cmtbl_`eff''[6,1]
            return scalar ape_cm_`eff'    = `ape_cm_`eff''
            return scalar se_cm_`eff'     = `se_cm_`eff''
            return scalar z_cm_`eff'      = `z_cm_`eff''
            return scalar p_cm_`eff'      = `p_cm_`eff''
            return scalar ape_cm_lb_`eff' = `ll_cm_`eff''
            return scalar ape_cm_ub_`eff' = `ul_cm_`eff''
        }

        local secondary_cm_unavailable = !`secondary_cm_safe'
        if `secondary_cm_safe' {
            quietly predictnl double `stub'_cm_secondary = `cm_expr_secondary' if `esamp', ///
                se(`stub'_cm_secondary_se) ci(`stub'_cm_secondary_lb `stub'_cm_secondary_ub) level(`level')

            quietly margins if `esamp', expression(`cm_expr_secondary') level(`level') noesample
            tempname cmtbl_secondary
            matrix `cmtbl_secondary' = r(table)
            local ape_cm_secondary = `cmtbl_secondary'[1,1]
            local se_cm_secondary  = `cmtbl_secondary'[2,1]
            local z_cm_secondary   = `cmtbl_secondary'[3,1]
            local p_cm_secondary   = `cmtbl_secondary'[4,1]
            local ll_cm_secondary  = `cmtbl_secondary'[5,1]
            local ul_cm_secondary  = `cmtbl_secondary'[6,1]
        }
        else {
            local relevant_coefs_cm ""
            foreach nm of local bnames {
                local target "_b[`nm']"
                if strpos(`"`cm_expr_total'"', `"`target'"') > 0 | strpos(`"`cm_expr_structural'"', `"`target'"') > 0 {
                    * Skip factor-variable base/omitted levels and any
                    * other coefficient with no estimated SE -- see
                    * block 1's own comment above for the full
                    * rationale. Checked as exactly 0 as well as
                    * missing -- see block 1's own updated comment for
                    * why.
                    capture local sechk_cm = _se[`nm']
                    if _rc == 0 & "`sechk_cm'" != "." & `sechk_cm' != 0 {
                        local relevant_coefs_cm "`relevant_coefs_cm' `nm'"
                    }
                }
            }
            local nrel_cm : word count `relevant_coefs_cm'
            if `nrel_cm' == 0 {
                display as error "bowenfx: internal error -- no coefficients detected in ctrlmeans's Secondary expression"
                restore
                exit 499
            }

            local stepconst = 6.055454452393343e-06
            tempname gradvec_cm Vsub_cm varmat_cm
            matrix `gradvec_cm' = J(1, `nrel_cm', 0)
            matrix `Vsub_cm' = J(`nrel_cm', `nrel_cm', 0)
            tempvar bfxcm_a bfxcm_b bfxcm_c bfxcm_d

            local secgradcmlist ""
            local kk = 0
            foreach nm of local relevant_coefs_cm {
                local kk = `kk' + 1
                tempvar secgradcm`kk'
                local secgradcmlist "`secgradcmlist' `secgradcm`kk''"

                local bk  = _b[`nm']
                local sek = _se[`nm']
                local h = `stepconst' * `sek'
                local bp = `bk' + `h'
                local bm = `bk' - `h'

                foreach shift in p m {
                    local xbr_atmeans_`shift' = subinstr(`"`xbr_atmeans'"', "_b[`nm']", "(`b`shift'')", .)

                    if `usecase'==1 {
                        local Ufull_cm_`shift' "0`xbr_atmeans_`shift'' + `BB1'*`Fvar' + `BB2'*`Mvar' + `BB3'*`Fvar'*`Mvar'"
                        local U0_cm_`shift'    "0`xbr_atmeans_`shift'' + `BB1'*`Fvar' + `BB2'*`Mvar'"
                        quietly _bfx_instantiate "`Gpptmpl_atmeans'" "(`Ufull_cm_`shift'')"
                        local Gpp_full_cm_`shift' "`r(expr)'"
                        quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`Ufull_cm_`shift'')"
                        local Gp_full_cm_`shift' "`r(expr)'"
                        quietly _bfx_instantiate "`Gpptmpl_atmeans'" "(`U0_cm_`shift'')"
                        local Gpp_0_cm_`shift' "`r(expr)'"
                        local cm_total_`shift' "(`Gpp_full_cm_`shift'')*(`BB1'+`BB3'*`Mvar')*(`BB2'+`BB3'*`Fvar') + (`Gp_full_cm_`shift'')*`BB3'"
                        local cm_struct_`shift' "(`Gpp_0_cm_`shift'')*`BB1'*`BB2'"
                    }
                    else if `usecase'==2 {
                        local U1full_cm_`shift' "0`xbr_atmeans_`shift'' + `BB1'*`Fvar' + `BB2' + `BB3'*`Fvar'"
                        local U0full_cm_`shift' "0`xbr_atmeans_`shift'' + `BB1'*`Fvar'"
                        local U1_0_cm_`shift'   "0`xbr_atmeans_`shift'' + `BB1'*`Fvar' + `BB2'"
                        quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1full_cm_`shift'')"
                        local Gp1_cm_`shift' "`r(expr)'"
                        quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U0full_cm_`shift'')"
                        local Gp0_cm_`shift' "`r(expr)'"
                        quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1_0_cm_`shift'')"
                        local Gp1_0_cm_`shift' "`r(expr)'"
                        local cm_total_`shift' "(`BB1'+`BB3')*(`Gp1_cm_`shift'') - `BB1'*(`Gp0_cm_`shift'')"
                        local cm_struct_`shift' "`BB1'*(`Gp1_0_cm_`shift'') - `BB1'*(`Gp0_cm_`shift'')"
                    }
                    else if `usecase'==3 {
                        local U1full_cm_`shift' "0`xbr_atmeans_`shift'' + `BB1' + `BB2'*`Mvar' + `BB3'*`Mvar'"
                        local U0full_cm_`shift' "0`xbr_atmeans_`shift'' + `BB2'*`Mvar'"
                        local U1_0_cm_`shift'   "0`xbr_atmeans_`shift'' + `BB1' + `BB2'*`Mvar'"
                        quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1full_cm_`shift'')"
                        local Gp1_cm_`shift' "`r(expr)'"
                        quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U0full_cm_`shift'')"
                        local Gp0_cm_`shift' "`r(expr)'"
                        quietly _bfx_instantiate "`Gptmpl_atmeans'" "(`U1_0_cm_`shift'')"
                        local Gp1_0_cm_`shift' "`r(expr)'"
                        local cm_total_`shift' "(`BB2'+`BB3')*(`Gp1_cm_`shift'') - `BB2'*(`Gp0_cm_`shift'')"
                        local cm_struct_`shift' "`BB2'*(`Gp1_0_cm_`shift'') - `BB2'*(`Gp0_cm_`shift'')"
                    }
                    else {
                        local U11_cm_`shift'   "0`xbr_atmeans_`shift'' + `BB1' + `BB2' + `BB3'"
                        local U10_cm_`shift'   "0`xbr_atmeans_`shift'' + `BB1'"
                        local U01_cm_`shift'   "0`xbr_atmeans_`shift'' + `BB2'"
                        local U00_cm_`shift'   "0`xbr_atmeans_`shift''"
                        local U11_0_cm_`shift' "0`xbr_atmeans_`shift'' + `BB1' + `BB2'"
                        foreach uu in U11_cm U10_cm U01_cm U00_cm U11_0_cm {
                            quietly _bfx_instantiate "`Gtmpl_atmeans'" "(``uu'_`shift'')"
                            local cG_`uu'_`shift' "`r(expr)'"
                        }
                        local cm_total_`shift' "(`cG_U11_cm_`shift'')-(`cG_U10_cm_`shift'')-(`cG_U01_cm_`shift'')+(`cG_U00_cm_`shift'')"
                        local cm_struct_`shift' "(`cG_U11_0_cm_`shift'')-(`cG_U10_cm_`shift'')-(`cG_U01_cm_`shift'')+(`cG_U00_cm_`shift'')"
                    }

                    * outer substitution: nm may ALSO be fbname/mbname/
                    * fmbname (BB1/BB2/BB3's own coefficient), which
                    * appears outside xbr_atmeans, directly in the Case
                    * formula above -- replace any remaining occurrence.
                    local cm_total_`shift' = subinstr(`"`cm_total_`shift''"', "_b[`nm']", "(`b`shift'')", .)
                    local cm_struct_`shift' = subinstr(`"`cm_struct_`shift''"', "_b[`nm']", "(`b`shift'')", .)
                }
                local et_p "`cm_total_p'"
                local es_p "`cm_struct_p'"
                local et_m "`cm_total_m'"
                local es_m "`cm_struct_m'"

                * See section 7a above: et_p and es_p (and et_m/es_m) must
                * be evaluated as separate gen calls, never combined
                * into one expression.
                quietly gen double `bfxcm_a' = (`et_p') if `esamp'
                quietly gen double `bfxcm_b' = (`es_p') if `esamp'
                quietly gen double `bfxcm_c' = (`et_m') if `esamp'
                quietly gen double `bfxcm_d' = (`es_m') if `esamp'

                * per-observation gradient -- see 7a.
                quietly gen double `secgradcm`kk'' = (`bfxcm_a' - `bfxcm_b' - `bfxcm_c' + `bfxcm_d') / (2*`h') if `esamp'

                * average gradient, unchanged from before.
                quietly summarize `bfxcm_a', meanonly
                local mean_et_p = r(mean)
                quietly summarize `bfxcm_b', meanonly
                local mean_es_p = r(mean)
                local Sbar_p = `mean_et_p' - `mean_es_p'
                quietly summarize `bfxcm_c', meanonly
                local mean_et_m = r(mean)
                quietly summarize `bfxcm_d', meanonly
                local mean_es_m = r(mean)
                local Sbar_m = `mean_et_m' - `mean_es_m'
                quietly drop `bfxcm_a' `bfxcm_b' `bfxcm_c' `bfxcm_d'

                matrix `gradvec_cm'[1,`kk'] = (`Sbar_p' - `Sbar_m') / (2*`h')
            }

            local ii = 0
            foreach nm_i of local relevant_coefs_cm {
                local ii = `ii' + 1
                local jj = 0
                foreach nm_j of local relevant_coefs_cm {
                    local jj = `jj' + 1
                    matrix `Vsub_cm'[`ii',`jj'] = el(e(V), colnumb(e(V),"`nm_i'"), colnumb(e(V),"`nm_j'"))
                }
            }

            matrix `varmat_cm' = `gradvec_cm' * `Vsub_cm' * `gradvec_cm''

            quietly gen double `stub'_cm_secondary = `stub'_cm_total - `stub'_cm_structural if `esamp'
            local ape_cm_secondary = `ape_cm_total' - `ape_cm_structural'
            local se_cm_secondary  = sqrt(`varmat_cm'[1,1])
            local z_cm_secondary   = `ape_cm_secondary'/`se_cm_secondary'
            local p_cm_secondary   = 2*(1-normal(abs(`z_cm_secondary')))
            local critval_cm = invnormal(1 - (1-`level'/100)/2)
            local ll_cm_secondary  = `ape_cm_secondary' - `critval_cm'*`se_cm_secondary'
            local ul_cm_secondary  = `ape_cm_secondary' + `critval_cm'*`se_cm_secondary'

            * See section 7a above for the per-observation
            * variance construction this mirrors.
            quietly gen double `stub'_cm_secondary_var = 0 if `esamp'
            forvalues k = 1/`nrel_cm' {
                forvalues l = 1/`nrel_cm' {
                    local vkl = `Vsub_cm'[`k',`l']
                    local sgk : word `k' of `secgradcmlist'
                    local sgl : word `l' of `secgradcmlist'
                    quietly replace `stub'_cm_secondary_var = `stub'_cm_secondary_var + (`sgk')*(`sgl')*(`vkl') if `esamp'
                }
            }
            quietly gen double `stub'_cm_secondary_se = sqrt(`stub'_cm_secondary_var) if `esamp'
            quietly gen double `stub'_cm_secondary_lb = `stub'_cm_secondary - `critval_cm'*`stub'_cm_secondary_se if `esamp'
            quietly gen double `stub'_cm_secondary_ub = `stub'_cm_secondary + `critval_cm'*`stub'_cm_secondary_se if `esamp'
            drop `stub'_cm_secondary_var
        }
        return scalar ape_cm_secondary    = `ape_cm_secondary'
        return scalar se_cm_secondary     = `se_cm_secondary'
        return scalar z_cm_secondary      = `z_cm_secondary'
        return scalar p_cm_secondary      = `p_cm_secondary'
        return scalar ape_cm_lb_secondary = `ll_cm_secondary'
        return scalar ape_cm_ub_secondary = `ul_cm_secondary'
        return scalar secondary_cm_unavailable = 0
        return scalar secondary_cm_numgrad = `secondary_cm_unavailable'
    }
    return scalar ctrlmeans_shown = `need_ctrlmeans'
    return scalar atmeans_shown   = `need_atmeans'
    * Nothing is ever forced anymore -- Secondary's average-effect
    * SE is now always available directly (see section 7a's
    * numerical-gradient fallback) -- kept at a constant 0 rather than
    * removed, for backward compatibility with anything checking it.
    return scalar forced_fallback = 0

    *---------------------------------------------------------------
    * 7b. atmeans report: value/SE/z/p/CI for each effect evaluated
    *     once, at the sample means (Bowen 2012 Appendix-A style).
    *---------------------------------------------------------------
    if `need_atmeans' {
        quietly nlcom (atmeans_total: `atm_expr_total') (atmeans_structural: `atm_expr_structural'), level(`level')
        tempname atbl atV
        matrix `atbl' = r(table)
        matrix `atV'  = r(V)
        local atm_ape_total = `atbl'[1,1]
        local atm_se_total  = `atbl'[2,1]
        local atm_z_total   = `atbl'[3,1]
        local atm_p_total   = `atbl'[4,1]
        local atm_ll_total  = `atbl'[5,1]
        local atm_ul_total  = `atbl'[6,1]
        local atm_ape_structural = `atbl'[1,2]
        local atm_se_structural  = `atbl'[2,2]
        local atm_z_structural   = `atbl'[3,2]
        local atm_p_structural   = `atbl'[4,2]
        local atm_ll_structural  = `atbl'[5,2]
        local atm_ul_structural  = `atbl'[6,2]

        local atm_ape_secondary = `atm_ape_total' - `atm_ape_structural'
        local atm_se_secondary  = sqrt(`atV'[1,1] + `atV'[2,2] - 2*`atV'[1,2])
        local atm_z_secondary   = `atm_ape_secondary'/`atm_se_secondary'
        local atm_p_secondary   = 2*(1-normal(abs(`atm_z_secondary')))
        local critval = invnormal(1 - (1-`level'/100)/2)
        local atm_ll_secondary  = `atm_ape_secondary' - `critval'*`atm_se_secondary'
        local atm_ul_secondary  = `atm_ape_secondary' + `critval'*`atm_se_secondary'

        foreach eff in total structural secondary {
            return scalar atmeans_`eff'    = `atm_ape_`eff''
            return scalar atmeans_se_`eff' = `atm_se_`eff''
            return scalar atmeans_z_`eff'  = `atm_z_`eff''
            return scalar atmeans_p_`eff'  = `atm_p_`eff''
            return scalar atmeans_lb_`eff' = `atm_ll_`eff''
            return scalar atmeans_ub_`eff' = `atm_ul_`eff''
        }

        *-------------------------------------------------------
        * atmeans, raw scale: a single fixed point, so
        * rescaling is just multiplication by a KNOWN CONSTANT
        * (1/geometric-mean), not a new averaged quantity --
        * Var(c*X)=c^2*Var(X), so both the point estimate AND the SE
        * rescale by the same constant, with no new margins/nlcom call
        * needed at all. Uses GEOMETRIC mean of F/M (exp of the
        * mean of lnF/lnM), not the arithmetic mean(F)/mean(M) --
        * matters if F or M is skewed.
        *-------------------------------------------------------
        if `need_rescale' {
            local cwt = 1
            if `logf' {
                quietly summarize `Fvar', meanonly
                local cwt = `cwt' / exp(r(mean))
            }
            if `logm' {
                quietly summarize `Mvar', meanonly
                local cwt = `cwt' / exp(r(mean))
            }
            foreach eff in total structural secondary {
                local atm_ape_`eff'_raw = `atm_ape_`eff'' * `cwt'
                local atm_se_`eff'_raw  = `atm_se_`eff''  * abs(`cwt')
                local atm_z_`eff'_raw   = `atm_ape_`eff'_raw'/`atm_se_`eff'_raw'
                local atm_p_`eff'_raw   = 2*(1-normal(abs(`atm_z_`eff'_raw')))
                local atm_ll_`eff'_raw  = `atm_ape_`eff'_raw' - `critval'*`atm_se_`eff'_raw'
                local atm_ul_`eff'_raw  = `atm_ape_`eff'_raw' + `critval'*`atm_se_`eff'_raw'
                return scalar atmeans_`eff'_raw    = `atm_ape_`eff'_raw'
                return scalar atmeans_se_`eff'_raw = `atm_se_`eff'_raw'
                return scalar atmeans_z_`eff'_raw  = `atm_z_`eff'_raw'
                return scalar atmeans_p_`eff'_raw  = `atm_p_`eff'_raw'
                return scalar atmeans_lb_`eff'_raw = `atm_ll_`eff'_raw'
                return scalar atmeans_ub_`eff'_raw = `atm_ul_`eff'_raw'
            }
        }
    }

    *---------------------------------------------------------------
    * 7c. Summary table 
    *---------------------------------------------------------------
    local ciwidth = round(`level')
    local cilab = strtrim(string(`level', "%5.1f"))
    display as result _n "{hline 85}"
    display as result "bowenfx: `famlabel', Case `usecase' -- Total/Structural/Secondary interaction effects"
    display as result "{hline 85}"
*   display as text _column(24) "Coef." _column(35) "Std. Err." _column(46) "z" _column(54) "P>|z|" _column(64) "[`ciwidth'% Conf. Interval]"
    display as text _column(27) "Coef." _column(38) "Std. Err." _column(50) "z" _column(56) "P>|z|" _column(66) "[`cilab'% Conf. Interval]"
    display as text "{hline 22}{c +}{hline 63}"
    display as text "Average effects" _column(23) "{c |}"
    foreach eff of local eff_list {
        local lbl = proper("`eff'")
        display as text "  `lbl'" _column(23) "{c |}" as result _column(24) %9.4f `ape_`eff'' _column(35) %9.4f `se_`eff'' _column(46) %7.2f `z_`eff'' _column(54) %7.3f `p_`eff'' _column(64) %9.4f `ll_`eff'' _column(75) %9.4f `ul_`eff''
    }
    if `need_atmeans' {
        display as text "{hline 22}{c +}{hline 59}"
        display as text "At-means effects" _column(23) "{c |}"
        foreach eff of local eff_list {
            local lbl = proper("`eff'")
            display as text "  `lbl'" _column(23) "{c |}" as result _column(24) %9.4f `atm_ape_`eff'' _column(35) %9.4f `atm_se_`eff'' _column(46) %7.2f `atm_z_`eff'' _column(54) %7.3f `atm_p_`eff'' _column(64) %9.4f `atm_ll_`eff'' _column(75) %9.4f `atm_ul_`eff''
        }
    }
    if `need_ctrlmeans' {
        display as text "{hline 22}{c +}{hline 59}"
        display as text "Ctrlmeans effects" _column(23) "{c |}"
        foreach eff of local eff_list {
            local lbl = proper("`eff'")
            display as text "  `lbl'" _column(23) "{c |}" as result _column(24) %9.4f `ape_cm_`eff'' _column(35) %9.4f `se_cm_`eff'' _column(46) %7.2f `z_cm_`eff'' _column(54) %7.3f `p_cm_`eff'' _column(64) %9.4f `ll_cm_`eff'' _column(75) %9.4f `ul_cm_`eff''
        }
    }
    if `need_rescale' {
        local rlbl = cond(`logf' & `logm', "F,M", cond(`logf', "F", "M"))
        display as text "{hline 22}{c +}{hline 59}"
        display as text "Rescaled (`rlbl') effects" _column(23) "{c |}"
        foreach eff of local eff_list {
            local lbl = proper("`eff'")
            display as text "  `lbl'" _column(23) "{c |}" as result _column(24) %9.4f `ape_`eff'_raw' _column(35) %9.4f `se_`eff'_raw' _column(46) %7.2f `z_`eff'_raw' _column(54) %7.3f `p_`eff'_raw' _column(64) %9.4f `ll_`eff'_raw' _column(75) %9.4f `ul_`eff'_raw'
        }
        if `need_atmeans' {
            display as text "{hline 22}{c +}{hline 59}"
            display as text "Rescaled (`rlbl') at-means effects" _column(23) "{c |}"
            foreach eff of local eff_list {
                local lbl = proper("`eff'")
                display as text "  `lbl'" _column(23) "{c |}" as result _column(24) %9.4f `atm_ape_`eff'_raw' _column(35) %9.4f `atm_se_`eff'_raw' _column(46) %7.2f `atm_z_`eff'_raw' _column(54) %7.3f `atm_p_`eff'_raw' _column(64) %9.4f `atm_ll_`eff'_raw' _column(75) %9.4f `atm_ul_`eff'_raw'
            }
        }
    }
    display as result "{hline 85}"
    if "`verbose'" != "" display as text "Diagnostic (should be ~0 up to floating point): mean(Total-Structural-Secondary) = " %9.2e `diagcheck'
    if `secondary_avg_unavailable' {
        display as text ""
        display as text "In the above table, Secondary's average-effect, SE, z, p-value & CI were"
        display as text "obtained via numerical differentiation and not via Stata's predictnl/"
        display as text "margins commands since, for this Model/Case combination, the symbolic"
        display as text "expression is too complex for Stata's expression parser. The point"
        display as text "estimate is exact regardless; the SE shown above is a numerical-gradient"
        display as text "delta-method approximation, verified to agree with the exact symbolic"
        display as text "result to a relative error on the order of 1e-10."
        display as text ""
        display as text "See the help file's Remarks section for more information."
        display as text "The flag r(secondary_avg_numgrad) is set to 1 whenever this route"
        display as text "was used."
    }
    if "`nomainm'" != "" {
        display as text ""
        display as text "Note: nomainm was specified - `Mvar' has no main-effect coefficient in"
        display as text "the model. The Structural effect is therefore 0, and the Secondary"
        display as text "effect = the Total effect (see Bowen, 2012, p.10-11). Further, only the"
        display as text "graph of the Total (= Secondary) effect will be presented. Both are"
        display as text "still computed and available via r(structural)/r(secondary) and the"
        display as text "generated `stub'_structural/`stub'_secondary variables."
    }

    *---------------------------------------------------------------
    * 7n. netme: marginal effect of F at chosen values m of M, with the
    *     Structural component netted out.
    *
    *       ME_F (m)  = marginal effect of F, full model.
    *                   F continuous:  G'(u)*(b1+b3*m)
    *                   F dummy:       G(u|F=1) - G(u|F=0)
    *       ME_F0(m)  = the same with the interaction coefficient b3 set
    *                   to 0 in the index and in the coefficient on F.
    *       Net(m)    = ME_F(m) - ME_F0(m).
    *
    *     d/dM ME_F = Total and d/dM ME_F0 = Structural, and the two
    *     agree at M=0, so Net(m) is the integral of Secondary from 0 to m.
    *     For a dummy M, Net(1) = Secondary exactly and Net(0) = 0.
    *
    *     M is replaced by the constant m in every expression, F keeps
    *     its observed values, and the controls are either the observed
    *     ones (xbr_short, built from xb()) or, for the ctrlmeans
    *     variant, their sample means (xbr_atmeans). Each quantity is a
    *     sample average computed by margins, expression(), so its SE
    *     is the delta-method SE of the average, using e(V).
    *---------------------------------------------------------------
    *---------------------------------------------------------------
    * Numerical-gradient fallback set-up for netme/netgrid. margins,
    * expression() can fail with r(130) when an expression is too long
    * (families whose G() repeats the index several times, many
    * controls, the contrast rows). In that case (or always, with the
    * hidden option netnum) the same quantity is computed by _bfx_numdm:
    * a central-difference gradient of the sample average with respect
    * to every coefficient that enters the expression, and the
    * delta-method variance g'Vg from e(V) -- the same method used for
    * the main Total/Structural/Secondary effects (section 7a). The
    * perturbed expressions are evaluated one at a time with generate
    * and never concatenated, so the expression-length limit cannot be
    * hit. relevant = coefficients whose _b[] token appears in the index
    * or in the G() templates; idx = those that are part of the linear
    * index (they also shift the index variable); ancillary parameters
    * (cutpoints, sigma, ...) enter only through their own tokens.
    *---------------------------------------------------------------
    if `do_net' | `do_grid' {
        local net_blob_idx "`xbr' `BB1' `BB2' `BB3'"
        local net_blob_all "`net_blob_idx' `Gtmpl' `Gptmpl' `Gtmpl_atmeans' `Gptmpl_atmeans'"
        local net_relcoefs ""
        local net_idxcoefs ""
        local net_relcols ""
        local net_nb : word count `bnames'
        tempname net_eb net_eV
        matrix `net_eb' = e(b)
        matrix `net_eV' = e(V)
        forvalues cc = 1/`net_nb' {
            local nm : word `cc' of `bnames'
            * a coefficient can be addressed as _b[nm], _b[/nm], _b[nm:_cons]
            * or _b[_cons:nm] (cutpoints, ancillary parameters)
            local hit_all 0
            local hit_idx 0
            foreach tf in "_b[`nm']" "_b[/`nm']" "_b[`nm':_cons]" "_b[_cons:`nm']" {
                if strpos(`"`net_blob_all'"', `"`tf'"') > 0 local hit_all 1
                if strpos(`"`net_blob_idx'"', `"`tf'"') > 0 local hit_idx 1
            }
            if `hit_all' {
                local sechk = sqrt(`net_eV'[`cc',`cc'])
                if `sechk' < . & `sechk' > 0 {
                    local net_relcoefs "`net_relcoefs' `nm'"
                    local net_relcols "`net_relcols' `cc'"
                    if `hit_idx' local net_idxcoefs "`net_idxcoefs' `nm'"
                }
            }
        }
        global BFXN_COLS  `"`net_relcols'"'
        global BFXN_COEFS `"`net_relcoefs'"'
        global BFXN_IDX   `"`net_idxcoefs'"'
        global BFXN_ESAMP "`esamp'"
        global BFXN_XBHAT "__bfx_xbhat"
        global BFXN_XBEQ  "`xbeq'"
        global BFXN_LEVEL "`level'"
        global BFXN_EA ""
        global BFXN_EB ""
    }

    if `do_net' {
        local nmv : word count `netmvals'
        local net_numused 0
        * net_variants: what is computed; net_tvariants: what the tables
        * print (controls-at-means only with ctrlmeans); net_gvariants:
        * what netgraph() draws
        local net_variants "obs"
        if `need_ctrlmeans' | `graph_cm' local net_variants "obs cm"
        local net_tvariants "obs"
        if `need_ctrlmeans' local net_tvariants "obs cm"
        local net_gvariants ""
        if `graph_obs' local net_gvariants "obs"
        if `graph_cm'  local net_gvariants "`net_gvariants' cm"
        tempname netm_obs netm_cm nettb
        local net_failed 0

        tempname netg_obs netg_cm
        local net_passes "tab"
        if "`netgvals'" != "" local net_passes "tab gr"
        foreach pass of local net_passes {
            local mn = cond("`pass'"=="tab", "netm", "netg")
            if "`pass'"=="tab" local vlist "`netmvals'"
            else               local vlist "`netgvals'"
            local nmv : word count `vlist'
            foreach vv of local net_variants {
                if "`vv'"=="obs" {
                    local nx   "`xbr_short'"
                    local nGt  "`Gtmpl'"
                    local nGpt "`Gptmpl'"
                }
                else {
                    local nx   "0`xbr_atmeans'"
                    local nGt  "`Gtmpl_atmeans'"
                    local nGpt "`Gptmpl_atmeans'"
                }
                matrix ``mn'_`vv'' = J(`nmv', 15, .)
                local rn ""
                forvalues im = 1/`nmv' {
                    local mm : word `im' of `vlist'
                    local mp "(`mm')"
                    local rn "`rn' m`im'"
                    matrix ``mn'_`vv''[`im',1] = `mm'

                    if `usecase'==1 | `usecase'==2 {
                        local nUf "`nx' + `BB1'*`Fvar' + `BB2'*`mp' + `BB3'*`Fvar'*`mp'"
                        local nU0 "`nx' + `BB1'*`Fvar' + `BB2'*`mp'"
                        quietly _bfx_instantiate "`nGpt'" "(`nUf')"
                        local nGp_f "`r(expr)'"
                        quietly _bfx_instantiate "`nGpt'" "(`nU0')"
                        local nGp_0 "`r(expr)'"
                        local nx_full "((`BB1'+`BB3'*`mp')*(`nGp_f'))`net_wt'"
                        local nx_str  "(`BB1'*(`nGp_0'))`net_wt'"
                    }
                    else {
                        local nU1f "`nx' + `BB1' + `BB2'*`mp' + `BB3'*`mp'"
                        local nU10 "`nx' + `BB1' + `BB2'*`mp'"
                        local nU00 "`nx' + `BB2'*`mp'"
                        quietly _bfx_instantiate "`nGt'" "(`nU1f')"
                        local nG_1f "`r(expr)'"
                        quietly _bfx_instantiate "`nGt'" "(`nU10')"
                        local nG_10 "`r(expr)'"
                        quietly _bfx_instantiate "`nGt'" "(`nU00')"
                        local nG_00 "`r(expr)'"
                        local nx_full "(`nG_1f') - (`nG_00')"
                        local nx_str  "(`nG_10') - (`nG_00')"
                    }
                    local nx_gap "(`nx_full') - (`nx_str')"

                    foreach q in full str gap {
                        * Net(0) is identically 0 (the two index expressions
                        * coincide at m=0) -- set directly, no margins call.
                        if "`q'"=="gap" & `mm'==0 {
                            matrix ``mn'_`vv''[`im',6]  = 0
                            matrix ``mn'_`vv''[`im',7]  = 0
                            matrix ``mn'_`vv''[`im',10] = 0
                            matrix ``mn'_`vv''[`im',11] = 0
                            continue
                        }
                        local usenum = ("`netnum'" != "")
                        if !`usenum' {
                            capture quietly margins if `esamp', expression(`nx_`q'') level(`level') noesample
                            if _rc local usenum 1
                            else matrix `nettb' = r(table)
                        }
                        if `usenum' {
                            if "`q'"=="gap" {
                                global BFXN_EA `"`nx_full'"'
                                global BFXN_EB `"`nx_str'"'
                            }
                            else {
                                global BFXN_EA `"`nx_`q''"'
                                global BFXN_EB ""
                            }
                            capture _bfx_numdm
                            if _rc {
                                local net_failed 1
                                continue
                            }
                            matrix `nettb' = (r(est) \ r(se) \ r(z) \ r(p) \ r(lb) \ r(ub))
                            local net_numused 1
                        }
                        if "`q'"=="full" {
                            matrix ``mn'_`vv''[`im',2]  = `nettb'[1,1]
                            matrix ``mn'_`vv''[`im',3]  = `nettb'[2,1]
                            matrix ``mn'_`vv''[`im',12] = `nettb'[5,1]
                            matrix ``mn'_`vv''[`im',13] = `nettb'[6,1]
                        }
                        else if "`q'"=="str" {
                            matrix ``mn'_`vv''[`im',4]  = `nettb'[1,1]
                            matrix ``mn'_`vv''[`im',5]  = `nettb'[2,1]
                            matrix ``mn'_`vv''[`im',14] = `nettb'[5,1]
                            matrix ``mn'_`vv''[`im',15] = `nettb'[6,1]
                        }
                        else {
                            matrix ``mn'_`vv''[`im',6]  = `nettb'[1,1]
                            matrix ``mn'_`vv''[`im',7]  = `nettb'[2,1]
                            matrix ``mn'_`vv''[`im',8]  = `nettb'[3,1]
                            matrix ``mn'_`vv''[`im',9]  = `nettb'[4,1]
                            matrix ``mn'_`vv''[`im',10] = `nettb'[5,1]
                            matrix ``mn'_`vv''[`im',11] = `nettb'[6,1]
                        }
                    }
                }
                matrix colnames ``mn'_`vv'' = m me se_me me0 se_me0 net se_net z_net p_net lb_net ub_net lb_me ub_me lb_me0 ub_me0
                matrix rownames ``mn'_`vv'' = `rn'
            }
        }
        local nmv : word count `netmvals'

        * ---- table
        local ciwidth = round(`level')
	local cilab = strtrim(string(`level', "%5.1f"))
        foreach vv of local net_tvariants {
            if "`vv'"=="obs" local nttl "controls at their observed values"
            else             local nttl "controls at their sample means (ctrlmeans)"
            display as result _n "{hline 86}"
            display as result "bowenfx: marginal effect of F=`Fvar' at values of M=`Mvar'"
            display as result "         `nttl'"
            display as result "{hline 86}"
            display as text _column(27) "Coef." _column(37) "Std. Err." _column(50) "z" _column(56) "P>|z|" _column(65) "[`cilab'% Conf. Interval]"
            display as text "{hline 22}{c +}{hline 63}"
            forvalues im = 1/`nmv' {
                local mm : word `im' of `netmvals'
                local mshow = strtrim(string(`mm', "%9.4g"))
                if `logm' {
                    local mraw = strtrim(string(exp(`mm'), "%9.4g"))
                    display as text "lnM=`mshow' M=`mraw'" _column(23) "{c |}"
                }
                else display as text "M = `mshow'" _column(23) "{c |}"
                local zf = el(`netm_`vv'',`im',2)/el(`netm_`vv'',`im',3)
                local pf = 2*(1-normal(abs(`zf')))
                local z0 = el(`netm_`vv'',`im',4)/el(`netm_`vv'',`im',5)
                local p0 = 2*(1-normal(abs(`z0')))
                if `show_full' {
                    display as text "  ME of F, Full model" _column(23) "{c |}" as result ///
                        _column(24) %9.4f el(`netm_`vv'',`im',2) _column(35) %9.4f el(`netm_`vv'',`im',3) ///
                        _column(46) %7.2f `zf' _column(54) %7.3f `pf' ///
                        _column(64) %9.4f el(`netm_`vv'',`im',12) _column(75) %9.4f el(`netm_`vv'',`im',13)
                }
                if `show_str' {
                    display as text "  ME of F, Structural" _column(23) "{c |}" as result ///
                        _column(24) %9.4f el(`netm_`vv'',`im',4) _column(35) %9.4f el(`netm_`vv'',`im',5) ///
                        _column(46) %7.2f `z0' _column(54) %7.3f `p0' ///
                        _column(64) %9.4f el(`netm_`vv'',`im',14) _column(75) %9.4f el(`netm_`vv'',`im',15)
                }
                if `show_net' {
                    display as text "  ME of F, Net" _column(23) "{c |}" as result ///
                        _column(24) %9.4f el(`netm_`vv'',`im',6) _column(35) %9.4f el(`netm_`vv'',`im',7) ///
                        _column(46) %7.2f el(`netm_`vv'',`im',8) _column(54) %7.3f el(`netm_`vv'',`im',9) ///
                        _column(64) %9.4f el(`netm_`vv'',`im',10) _column(75) %9.4f el(`netm_`vv'',`im',11)
                }
                }
            display as result "{hline 85}"
        }
        display as text "ME of F, structural: the marginal effect with interaction variable's coefficient"
        display as text "  set to 0; effect varies with M only through the curvature of G."
        display as text "Net = Full - Structural: the part of the effect of F at M=m that is due to the interaction term; is 0 at M=0."
        display as text "  With a 0/1 M, Net equals the Secondary interaction effect at M=1 and Net=0 at M=0."
        if `logf' display as text "F entered as ln(F): effects are per raw units of F (i.e., effect with respect to ln(F) divided by F)."
        if `logm' display as text "M entered as ln(M): M values are on ln(M) scale (raw M = exp(ln(M))); Net is 0 at ln(M)=0 (i.e. M=1) and is measured on the ln(M) scale, not the raw-M scale."
        if `net_numused' {
            display as text "Note: some entries above were computed by a numerical-gradient delta method"
            display as text "  (margins could not evaluate the expression, or netnum was specified)."
        }
        if `net_failed' {
            display as text ""
            display as text "Some entries are missing: margins could not evaluate that expression"
            display as text "(most likely Stata's expression-length limit, r(130))."
        }

        * ---- graph
        if "`netgraph'" != "" & "`nograph'" == "" {
            foreach vv of local net_gvariants {
                local gsfx = cond("`vv'"=="obs", "", "_cm")
                local gtt  = cond("`vv'"=="obs", "(controls as observed)", "(controls at sample means)")
                local gtl  "Marginal effect of `Fvar' on `depvar' over `Mvar'"
                local gmat "netm"
                local gn = `nmv'
                if "`netgvals'" != "" {
                    local gmat "netg"
                    local gn : word count `netgvals'
                }
                capture frame drop __bfx_netfr
                frame create __bfx_netfr
                frame __bfx_netfr {
                    quietly set obs `gn'
                    quietly svmat double ``gmat'_`vv'', names(c)
                    if `logm' & "`usegraphscale'"=="raw" quietly gen double xm = exp(c1)
                    else quietly gen double xm = c1
                }
                local gxt "`Mvar'"
                if `logm' & "`usegraphscale'"=="raw" local gxt "M (natural units, exp(`Mvar'))"
                local gyt "Marginal effect of `Fvar'"
                if `logf' local gyt "Marginal effect of F (per raw units of F)"
                * dummy M: only two points -- dotted/dashed connecting lines, bigger
                * markers and an x-axis labelled 0 and 1 only
                local gln1 ""
                local gxlab "xlabel(, labsize(small) labcolor(black%60))"
                if `Mdummy' {
                    local gln1 "lpattern(dot) msize(medlarge)"
                    local gxlab "xlabel(0 1, labsize(small) labcolor(black%60)) xscale(range(-0.25 1.25))"
                }
                frame __bfx_netfr: twoway (rcap c13 c12 xm, lcolor(blue%50)) (rcap c11 c10 xm, lcolor(green%50)) (connected c2 xm, mcolor(blue) lcolor(blue) `gln1') (connected c4 xm, mcolor(red) lcolor(red) lpattern(dash)) (connected c6 xm, mcolor(green) lcolor(green) `gln1'), legend(tstyle(smbody) size(vsmall) order(3 "Total (Full) ME (`cilab'% CI)" 4 "Structural ME" 5 "Net ME (`cilab'% CI)") rows(1) position(6)) yline(0, lpattern(dash) lcolor(gs12)) xtitle("`gxt'", size(small)) ytitle("`gyt'", size(small)) `gxlab' ylabel(, labsize(small) labcolor(black%60)) title("`gtl'", size(medsmall)) subtitle("`gtt'", size(medsmall)) name(`stub'_netme`gsfx', replace)
                frame drop __bfx_netfr
            }
        }

        return matrix netme = `netm_obs'
        if `need_ctrlmeans' | `graph_cm' return matrix netme_cm = `netm_cm'
        return scalar netme_numgrad = `net_numused'
    }

    *---------------------------------------------------------------
    * 7g. netgrid: the same three quantities (ME_F full, ME_F0
    *     structural, Net = difference) on a grid -- rows are values of
    *     M, columns are values of F, both mean + k*SD. Unlike netme, F
    *     is FIXED at each column's value for every observation (not
    *     averaged over its observed values), so the F-dependence of
    *     G'(u) shows up across columns. Controls: observed values, or
    *     (ctrlmeans) their sample means.
    *
    *     One margins call per (row, quantity): at(F=(all F values)
    *     M=(that row's M)) evaluates every column in one call, so the
    *     columns of r(table) are in the order of the F list. Because F
    *     and M are fixed by at(), xb() inside the expression already
    *     reflects the grid values, and xbr_short (= xb() minus the F,
    *     M and F*M terms) is exactly the controls' contribution.
    *---------------------------------------------------------------
    if `do_grid' {
        local nF : word count `gFlist'
        local nM : word count `gMlist'
        * with a 0/1 M an extra last row holds the contrast M=1 minus M=0
        * (with its own delta-method SE) for each quantity
        local nMr = `nM' + (`Mdummy' == 1)
        local grid_variants "obs"
        if `need_ctrlmeans' local grid_variants "obs cm"
        local grid_failed 0
        local grid_numused 0
        tempname gtb gFvec gMvec
        matrix `gFvec' = J(1, `nF', .)
        matrix `gMvec' = J(1, `nM', .)
        forvalues kk = 1/`nF' {
            local gv : word `kk' of `gFlist'
            if "`gv'" != "." matrix `gFvec'[1,`kk'] = `gv'
        }
        forvalues kk = 1/`nM' {
            local gv : word `kk' of `gMlist'
            matrix `gMvec'[1,`kk'] = `gv'
        }

        foreach vv of local grid_variants {
            foreach nmx in me mese me0 me0se net netse {
                tempname g`nmx'_`vv'
                matrix `g`nmx'_`vv'' = J(`nMr', `nF', .)
            }
            if "`vv'"=="obs" {
                local gx   "`xbr_short'"
                local gGt  "`Gtmpl'"
                local gGpt "`Gptmpl'"
            }
            else {
                local gx   "0`xbr_atmeans'"
                local gGt  "`Gtmpl_atmeans'"
                local gGpt "`Gptmpl_atmeans'"
            }

            if `usecase'==1 | `usecase'==2 {
                local gUf "`gx' + `BB1'*`Fvar' + `BB2'*`Mvar' + `BB3'*`Fvar'*`Mvar'"
                local gU0 "`gx' + `BB1'*`Fvar' + `BB2'*`Mvar'"
                quietly _bfx_instantiate "`gGpt'" "(`gUf')"
                local gGp_f "`r(expr)'"
                quietly _bfx_instantiate "`gGpt'" "(`gU0')"
                local gGp_0 "`r(expr)'"
                local gx_full "((`BB1'+`BB3'*`Mvar')*(`gGp_f'))`net_wt'"
                local gx_str  "(`BB1'*(`gGp_0'))`net_wt'"
            }
            else {
                local gU1f "`gx' + `BB1' + `BB2'*`Mvar' + `BB3'*`Mvar'"
                local gU10 "`gx' + `BB1' + `BB2'*`Mvar'"
                local gU00 "`gx' + `BB2'*`Mvar'"
                quietly _bfx_instantiate "`gGt'" "(`gU1f')"
                local gG_1f "`r(expr)'"
                quietly _bfx_instantiate "`gGt'" "(`gU10')"
                local gG_10 "`r(expr)'"
                quietly _bfx_instantiate "`gGt'" "(`gU00')"
                local gG_00 "`r(expr)'"
                local gx_full "(`gG_1f') - (`gG_00')"
                local gx_str  "(`gG_10') - (`gG_00')"
            }
            local gx_gap "(`gx_full') - (`gx_str')"

            * 0/1 M: the same three expressions with M replaced by the
            * literal 1 and 0, differenced, give the contrast M=1 minus M=0
            if `Mdummy' {
                foreach ml in 1 0 {
                    if `usecase'==2 {
                        local dUf "`gx' + `BB1'*`Fvar' + `BB2'*(`ml') + `BB3'*`Fvar'*(`ml')"
                        local dU0 "`gx' + `BB1'*`Fvar' + `BB2'*(`ml')"
                        quietly _bfx_instantiate "`gGpt'" "(`dUf')"
                        local dGp_f "`r(expr)'"
                        quietly _bfx_instantiate "`gGpt'" "(`dU0')"
                        local dGp_0 "`r(expr)'"
                        local dfull`ml' "((`BB1'+`BB3'*(`ml'))*(`dGp_f'))`net_wt'"
                        local dstr`ml'  "(`BB1'*(`dGp_0'))`net_wt'"
                    }
                    else {
                        local dU1f "`gx' + `BB1' + `BB2'*(`ml') + `BB3'*(`ml')"
                        local dU10 "`gx' + `BB1' + `BB2'*(`ml')"
                        local dU00 "`gx' + `BB2'*(`ml')"
                        quietly _bfx_instantiate "`gGt'" "(`dU1f')"
                        local dG_1f "`r(expr)'"
                        quietly _bfx_instantiate "`gGt'" "(`dU10')"
                        local dG_10 "`r(expr)'"
                        quietly _bfx_instantiate "`gGt'" "(`dU00')"
                        local dG_00 "`r(expr)'"
                        local dfull`ml' "(`dG_1f') - (`dG_00')"
                        local dstr`ml'  "(`dG_10') - (`dG_00')"
                    }
                    local dgap`ml' "(`dfull`ml'') - (`dstr`ml'')"
                }
                local gd_full "(`dfull1') - (`dfull0')"
                local gd_str  "(`dstr1') - (`dstr0')"
                * at M=0 full and structural coincide, so dgap0 is identically 0:
                * dropping it keeps this expression half as long (r(130) risk)
                local gd_gap  "`dgap1'"
            }

            forvalues im = 1/`nM' {
                local mm : word `im' of `gMlist'
                * A 0/1 M is NOT fixed through at(): margins does not carry
                * an at() value of a factor variable into explicit references
                * to that variable inside expression(), which gave wrong
                * rows. With a dummy M the expressions below use the
                * literal M value (the d<q><m> expressions built above), and
                * at() is used for a continuous F only.
                if `Mdummy' {
                    if `Fdummy' local gat ""
                    else        local gat "at(`Fvar'=(`gFlist'))"
                }
                else if `Fdummy' local gat "at(`Mvar'=(`mm'))"
                else             local gat "at(`Fvar'=(`gFlist') `Mvar'=(`mm'))"

                foreach q in full str gap {
                    if "`q'"=="gap" & `mm'==0 {
                        forvalues kk = 1/`nF' {
                            matrix `gnet_`vv''[`im',`kk']   = 0
                            matrix `gnetse_`vv''[`im',`kk'] = 0
                        }
                        continue
                    }
                    if `Mdummy' local gex "`d`q'`mm''"
                    else        local gex "`gx_`q''"
                    local usenum = ("`netnum'" != "")
                    if !`usenum' {
                        capture quietly margins if `esamp', `gat' expression(`gex') level(`level') noesample
                        if _rc local usenum 1
                        else matrix `gtb' = r(table)
                    }
                    if `usenum' {
                        * numerical-gradient fallback, one column at a time
                        * (F as a literal value instead of at())
                        matrix `gtb' = J(6, `nF', .)
                        forvalues kk = 1/`nF' {
                            local fl ""
                            if !`Fdummy' local fl : word `kk' of `gFlist'
                            capture _bfx_numcell `q' 0 `usecase' "`gx'" "`gGt'" "`gGpt'" "`BB1'" "`BB2'" "`BB3'" "`fl'" "`mm'" "`net_wt'" "`Fvar'"
                            if _rc {
                                local grid_failed 1
                                continue
                            }
                            matrix `gtb'[1,`kk'] = (r(est) \ r(se) \ r(z) \ r(p) \ r(lb) \ r(ub))
                            local grid_numused 1
                        }
                    }
                    forvalues kk = 1/`nF' {
                        if "`q'"=="full" {
                            matrix `gme_`vv''[`im',`kk']   = `gtb'[1,`kk']
                            matrix `gmese_`vv''[`im',`kk'] = `gtb'[2,`kk']
                        }
                        else if "`q'"=="str" {
                            matrix `gme0_`vv''[`im',`kk']   = `gtb'[1,`kk']
                            matrix `gme0se_`vv''[`im',`kk'] = `gtb'[2,`kk']
                        }
                        else {
                            matrix `gnet_`vv''[`im',`kk']   = `gtb'[1,`kk']
                            matrix `gnetse_`vv''[`im',`kk'] = `gtb'[2,`kk']
                        }
                    }
                }
            }

            * contrast row (0/1 M): M=1 minus M=0, one margins call per quantity
            if `Mdummy' {
                if `Fdummy' local dat ""
                else        local dat "at(`Fvar'=(`gFlist'))"
                foreach q in full str gap {
                    local usenum = ("`netnum'" != "")
                    if !`usenum' {
                        capture quietly margins if `esamp', `dat' expression(`gd_`q'') level(`level') noesample
                        if _rc local usenum 1
                        else matrix `gtb' = r(table)
                    }
                    if `usenum' {
                        matrix `gtb' = J(6, `nF', .)
                        forvalues kk = 1/`nF' {
                            local fl ""
                            if !`Fdummy' local fl : word `kk' of `gFlist'
                            capture _bfx_numcell `q' 1 `usecase' "`gx'" "`gGt'" "`gGpt'" "`BB1'" "`BB2'" "`BB3'" "`fl'" "1" "`net_wt'" "`Fvar'"
                            if _rc {
                                local grid_failed 1
                                continue
                            }
                            matrix `gtb'[1,`kk'] = (r(est) \ r(se) \ r(z) \ r(p) \ r(lb) \ r(ub))
                            local grid_numused 1
                        }
                    }
                    forvalues kk = 1/`nF' {
                        if "`q'"=="full" {
                            matrix `gme_`vv''[`nMr',`kk']   = `gtb'[1,`kk']
                            matrix `gmese_`vv''[`nMr',`kk'] = `gtb'[2,`kk']
                        }
                        else if "`q'"=="str" {
                            matrix `gme0_`vv''[`nMr',`kk']   = `gtb'[1,`kk']
                            matrix `gme0se_`vv''[`nMr',`kk'] = `gtb'[2,`kk']
                        }
                        else {
                            matrix `gnet_`vv''[`nMr',`kk']   = `gtb'[1,`kk']
                            matrix `gnetse_`vv''[`nMr',`kk'] = `gtb'[2,`kk']
                        }
                    }
                }
            }
        }

        * ---- tables: one panel per quantity; estimate with (SE) below
        foreach vv of local grid_variants {
            if "`vv'"=="obs" local gttl "controls at their observed values"
            else             local gttl "controls at their sample means (ctrlmeans)"
            local pnlist ""
            if `show_full' local pnlist "`pnlist' me"
            if `show_str'  local pnlist "`pnlist' me0"
            if `show_net'  local pnlist "`pnlist' net"
            foreach pn of local pnlist {
                if "`pn'"=="me"  local ptl "Marginal effect of F=`Fvar', full model"
                if "`pn'"=="me0" local ptl "Marginal effect of F=`Fvar', structural (interaction variable's coefficient set to 0)"
                if "`pn'"=="net" local ptl "Net marginal effect of F=`Fvar' (= full - structural; 0 at M=0)"
                * each column is 10 characters wide (estimate, up to 3
                * stars) and columns start 13 apart
                local tw = max(82, 20 + 13*`nF')
                local twr = `tw' - 22
                display as result _n "{hline `tw'}"
                display as result "bowenfx netgrid: `ptl'"
                display as result "                 rows: M=`Mvar'   columns: F=`Fvar'   (`gttl')"
                display as result "{hline `tw'}"
                * column header: multiples of SD, then F values
                if !`Fdummy' {
                    display as text "F: mean + k*SD, k =" _continue
                    forvalues kk = 1/`nF' {
                        local col = 22 + (`kk'-1)*13
                        local kv : word `kk' of `gk'
                        display as text _column(`=`col'+2') %7s "`kv'" _continue
                    }
                    display ""
                    display as text "`Fvar' value" _continue
                    forvalues kk = 1/`nF' {
                        local col = 22 + (`kk'-1)*13
                        display as text _column(`=`col'+2') %7.3f el(`gFvec',1,`kk') _continue
                    }
                    display ""
                    if `logf' {
                        display as text "F raw = exp(`Fvar')" _continue
                        forvalues kk = 1/`nF' {
                            local col = 22 + (`kk'-1)*13
                            display as text _column(`=`col'+2') %7.3f exp(el(`gFvec',1,`kk')) _continue
                        }
                        display ""
                    }
                }
                else display as text "F is a 0/1 dummy: the effect is the 0->1 difference (one column)"
                display as text "{hline 21}{c TT}{hline `twr'}"
                forvalues im = 1/`nMr' {
                    if `im' > `nM' {
                        display as text "{hline `tw'}"
                        local mlab "M=1 minus M=0"
                    }
                    else {
                    local mval = el(`gMvec',1,`im')
                    if `Mdummy' local mlab = "M = " + string(`mval', "%1.0f")
                    else {
                        local kv : word `im' of `gk'
                        local kvp = substr("`kv'" + "     ", 1, 5)
                        if `logm' local mlab = "k=" + "`kvp'" + " M=" + strtrim(string(exp(`mval'), "%9.3f"))
                        else      local mlab = "k=" + "`kvp'" + " M=" + strtrim(string(`mval', "%9.3f"))
                    }
                    }
                    * estimate line: value followed by significance stars,
                    * based on the normal z = estimate/SE (two-sided):
                    * * p<0.05, ** p<0.01, *** p<0.001
                    display as text %-20s "`mlab'" _column(22) "" _continue
                    forvalues kk = 1/`nF' {
                        local col = 22 + (`kk'-1)*13
                        local est = el(`g`pn'_`vv'',`im',`kk')
                        local sev = el(`g`pn'se_`vv'',`im',`kk')
                        local stars ""
                        if `est' < . & `sev' < . {
                            if `sev' > 0 {
                                local pz = 2*normal(-abs(`est'/`sev'))
                                if      `pz' < 0.001 local stars "***"
                                else if `pz' < 0.01  local stars "**"
                                else if `pz' < 0.05  local stars "*"
                            }
                        }
                        * fixed 4 decimals, so the cells keep a constant look;
                        * a nonzero value too small for 4 decimals (or very
                        * large) switches to E notation instead of printing 0.0000
                        if `est' >= . local etx0 "."
                        else if `est' == 0 local etx0 "0.0000"
                        else if abs(`est') < 0.00005 | abs(`est') >= 100000 local etx0 = strtrim(string(`est', "%8.2e"))
                        else local etx0 = strtrim(string(`est', "%9.4f"))
                        local etx = "`etx0'" + substr("`stars'   ", 1, 3)
                        display as result _column(`col') %12s "`etx'" _continue
                    }
                    display ""
                    display as text _column(22) "" _continue
                    forvalues kk = 1/`nF' {
                        local col = 22 + (`kk'-1)*13
                        local sev = el(`g`pn'se_`vv'',`im',`kk')
                        if `sev' >= . local sex0 "."
                        else if `sev' == 0 local sex0 "0.0000"
                        else if abs(`sev') < 0.00005 | abs(`sev') >= 100000 local sex0 = strtrim(string(`sev', "%8.2e"))
                        else local sex0 = strtrim(string(`sev', "%9.4f"))
                        local ses = "(" + "`sex0'" + ")" + "   "
                        display as text _column(`col') %12s "`ses'" _continue
                    }
                    display ""
                }
                display as result "{hline `tw'}"
            }
        }
        display as text "Estimates are sample averages (controls as stated) with F and M fixed at indicated grid values;"
        display as text "Delta-method standard errors of those averages in parentheses."
        display as text "Net = Full - Structural (the part of F's effect at M=m due to the interaction term). Net = 0 where M = 0."
        display as text "* p<0.05, ** p<0.01, *** p<0.001 (two-sided, from normal z-statistic)."
        if `Mdummy' {
            display as text "M is a 0/1 dummy, so Net at M=1 equals Secondary effect at that F."
            display as text "Last row = M=1 minus M=0 (a contrast, with delta-method SE of the difference):"
            display as text "  Full model -> Total interaction, Structural -> Structural interaction, Net -> Secondary interaction."
            if `Fdummy' display as text "  With F also a 0/1 dummy these equal the Total, Structural and Secondary effects bowenfx reports."
        }
        if `logf' display as text "F entered as ln(F): effects are per raw units of F (effect with respect to ln(F) divided by F); columns are mean + k*SD of ln(F)."
        if `logm' display as text "M entered as ln(M): rows are mean + k*SD of ln(M), labelled with raw M units = exp(ln(M)); Net is 0 at ln(M)=0 (M=1)."
        if `grid_numused' {
            display as text "Note: some grid entries computed by a numerical-gradient delta method"
            display as text "  (margins could not evaluate the expression, or netnum was specified)."
        }
        if `grid_failed' {
            display as text ""
            display as text "Some entries are missing: margins could not evaluate that expression"
            display as text "(most likely Stata's expression-length limit, r(130))."
        }

        foreach vv of local grid_variants {
            local sfx = cond("`vv'"=="obs", "", "_cm")
            foreach nmx in me mese me0 me0se net netse {
                local rnm "grid_`nmx'`sfx'"
                return matrix `rnm' = `g`nmx'_`vv''
            }
        }
        return matrix grid_fvals = `gFvec'
        return matrix grid_mvals = `gMvec'
        return scalar grid_numgrad = `grid_numused'
    }

    capture macro drop BFXN_COLS BFXN_COEFS BFXN_IDX BFXN_ESAMP BFXN_XBHAT BFXN_XBEQ BFXN_LEVEL BFXN_EA BFXN_EB

    *---------------------------------------------------------------
    * 8. Graphs: scatter + rcap of each effect against PREDICTED Y.
    *    The graph BUILT differs by Case.
    *
    *    Case 1 (F,M both continuous): one scatter series (mcolor(blue)).
    *
    *    Case 2 (F continuous, M dummy) and Case 3 (F dummy, M
    *    continuous): TWO scatter series overlaid on the same graph,
    *      split by the dummy variable's value (M for Case 2, F for
    *      Case 3): red for ==0, blue for ==1, plus a legend built via
    *      legend(order(2 3 - " ") ...) so the first (rcap) layer isn't
    *      auto-labeled (Rcap is drawn FIRST so the colored
    *      scatter points are never visually buried under a dense CI
    *      cloud). The rcap layer itself
    *      is NOT split -- one pooled CI band across all observations,
    *      as in the user's code.
    *
    *    Case 4 (F,M both dummy): FOUR scatter series, one per
    *    (F,M) combination -- red for F=0,M=0; blue for F=1,M=0;
    *    green for F=0,M=1; orange for F=1,M=1 -- plus a legend built
    *    via legend(order(2 3 4 5 - " ") ...) so the first (rcap)
    *    layer isn't auto-labeled, mirroring Case 2/3's own two-group
    *    version. 
    *
    *    Across all cases: the effect's own CI-bound ylines (not just in
    *    Case 4) are only drawn when actually estimated (not missing)
    *
    *    Title text is built once per graph (from the focus/moderator/
    *    outcome variable names and whether each is continuous "(cont)"
    *    or dummy "(0/1)") rather than set twice as in the user's own
    *    Case 2/3 code (once via a "title2"/"title3" local on the first
    *    scatter, then overridden by a second, plainer title() on the
    *    second scatter). 
    *
    *    X-axis: Total always uses the full model's predicted Y
    *    (`stub'_yhat). Structural always uses the constrained (b3=0)
    *    predicted Y (`stub'_yhat0) -- fixed, not governed by
    *    secxaxis(), since Structural's own formula is built entirely
    *    from the constrained index.
    *    Secondary is the only effect secxaxis() governs: "constrained"
    *    = `stub'_yhat0; "full" and "auto" (the default) both =
    *    `stub'_yhat. Changed from an earlier, Case-dependent default
    *    (constrained for Case 1, full for Cases 2-4, matching the
    *    user's own demonstrated graphing code and Bowen 2012's own
    *    worked example) at the user's own later request: sharing the
    *    same x-axis as Total's own graph, for every Case, makes Total
    *    and Secondary directly comparable point-by-point.
    *---------------------------------------------------------------
    if "`nograph'"=="" {
        local Ftag = cond(`Fdummy', " (0/1)", "")
        local Mtag = cond(`Mdummy', " (0/1)", "")
        local Fdisp = cond(`logf', "ln(`Fvar')", "`Fvar'")
        local Mdisp = cond(`logm', "ln(`Mvar')", "`Mvar'")
        local gtitletext "Interaction Effect of `Fdisp'`Ftag' and `Mdisp'`Mtag' on `depvar'"

    * For ologit, a second title line naming which
    * cutpoint(s) this specific outcome() branch depends on. First
    * category uses cut1 alone; last category uses the highest
    * cutpoint alone; every interior category genuinely depends on
    * BOTH the cutpoint below and above it 
    *---------------------------------------------------------------
        local cutpointtext ""
        if inlist("`family'","ologit","oprobit") {
            if `outcome'==1 {
                local cutpointtext "(at cutpoint 1)"
            }
            else if `outcome'==`kcat' {
                local cutlow = `outcome' - 1
                local cutpointtext "(at cutpoint `cutlow')"
            }
            else {
                local cutlow = `outcome' - 1
                local cutpointtext "(between cutpoints `cutlow' and `outcome')"
            }
        }

        local scaletext ""
        if `need_rescale' {
            if "`usegraphscale'"=="raw" {
                local scaletext "(`rlbl' in natural units, scaled)"
            }
            else {
                local scaletext "(`rlbl' in logs, unscaled)"
            }
        }

        local apedec = 3
        if regexm("`yfmt'", "\.([0-9]+)f") {
            local apedec = real(regexs(1)) + 1
        }
        local apefmt "%9.`apedec'f"

        foreach eff of local eff_list {
            local efflabel = proper("`eff'")
            local ape    = `tbl_`eff''[1,1]
            local ape_lb = `tbl_`eff''[5,1]
            local ape_ub = `tbl_`eff''[6,1]

            * Which per-observation variable actually gets
            * plotted, and which average-effect value marks the
            * y-axis -- log scale (this program's own units) by
            * default, or raw (F,M) scale if usegraphscale=="raw"
            * (the default whenever logf/logm was requested; see
            * section 2a). The _raw variables only exist when
            * need_rescale is true, which is the only time
            * usegraphscale can equal "raw" in the first place.
            local gstub "`stub'_`eff'"
            if "`usegraphscale'"=="raw" {
                local gstub "`stub'_`eff'_raw"
                local ape    = `ape_`eff'_raw'
                local ape_lb = `ll_`eff'_raw'
                local ape_ub = `ul_`eff'_raw'
            }

            if "`eff'"=="total" {
                * Total: always the full model's predicted Y.
                local usecons = 0
            }
            else if "`eff'"=="structural" {
                local usecons = 1
            }
            else {
                if "`secxaxis'"=="constrained" {
                    local usecons = 1
                }
                else {
                    local usecons = 0
                }
            }
            local xv = cond(`usecons', "`stub'_yhat0", "`stub'_yhat")

            * Combines cutpointtext (ologit only) and scaletext
            * (logf/logm only) into as many title lines as apply --
            * both, either, or neither can be non-empty independently
            * (an ologit model with a logged F/M would show all three
            * lines: main title, cutpoint, scale).
            if "`cutpointtext'" != "" & "`scaletext'" != "" {
                local title_opt `"title("`gtitletext'" "`cutpointtext'" "`scaletext'", size(medsmall))"'
            }
            else if "`cutpointtext'" != "" {
                local title_opt `"title("`gtitletext'" "`cutpointtext'", size(medsmall))"'
            }
            else if "`scaletext'" != "" {
                local title_opt `"title("`gtitletext'" "`scaletext'", size(medsmall))"'
            }
            else {
                local title_opt `"title("`gtitletext'", size(medsmall))"'
            }
            * Under nomainM, Total's own graph is the only one produced
            if "`nomainm'" != "" & "`eff'" == "total" {
                local ytitle_opt `"ytitle("Total = Secondary Interaction")"'
            }
            else {
                local ytitle_opt `"ytitle("`efflabel' Interaction")"'
            }
            local ymtick_opt "ymtick(`ape', labsize(small))"
            local ymlabel_opt "ymlabel(`ape', format(`apefmt') labcolor(red) labsize(small))"
            local ylab_opt "ylabel(, labsize(small) labcolor(black%40) format(`yfmt'))"
            local xlab_opt "xlabel(, labsize(small) labcolor(black%40) format(`xfmt'))"
            local xtitle_opt `"xtitle("`: variable label `xv'' (`cilab'% CI)")"'
            local yline0_opt "yline(0, lpattern(solid) lcolor(black%40) axis(style(label(color(black%40)))))"
            local apeline_opt "yline(`ape', lcolor(red) lpattern(solid))"
            local apebound_opt ""
            if `ape_lb'!=. & `ape_ub'!=. {
                local apebound_opt "yline(`ape_lb', lcolor(red)) yline(`ape_ub', lcolor(red))"
            }

            if `usecase'==1 {
                twoway (rcap `gstub'_lb `gstub'_ub `xv' if `esamp', lcolor(gs10) legend(off) lwidth(vthin)) || (scatter `gstub' `xv' if `esamp', `title_opt' yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(blue) `ytitle_opt' `xtitle_opt' `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt' name(`stub'_`eff'_gr, replace))
            }
            else if `usecase'==2 {
                local legend_opt `"legend(tstyle(smbody) order(2 3 - " ") rows(1) label(2 "`Mvar' = 0") label(3 "`Mvar' = 1") position(6))"'
                twoway (rcap `gstub'_lb `gstub'_ub `xv' if `esamp', lcolor(gs10) lwidth(vthin)) || (scatter `gstub' `xv' if `esamp' & `Mvar'==0, `title_opt' yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(red) `ytitle_opt' `xtitle_opt' `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt' name(`stub'_`eff'_gr, replace)) || (scatter `gstub' `xv' if `esamp' & `Mvar'==1, yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(blue) `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt' `legend_opt')
            }
            else if `usecase'==3 {
                local legend_opt `"legend(tstyle(smbody) order(2 3 - " ") rows(1) label(2 "`Fvar' = 0") label(3 "`Fvar' = 1") position(6))"'
                twoway (rcap `gstub'_lb `gstub'_ub `xv' if `esamp', lcolor(gs10) lwidth(vthin)) || (scatter `gstub' `xv' if `esamp' & `Fvar'==0, `title_opt' yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(red) `ytitle_opt' `xtitle_opt' `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt' name(`stub'_`eff'_gr, replace)) || (scatter `gstub' `xv' if `esamp' & `Fvar'==1, yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(blue) `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt' `legend_opt')
            }
            else {
                if `ape_lb'==. | `ape_ub'==. {
                    twoway (rcap `gstub'_lb `gstub'_ub `xv' if `esamp', lcolor(gs10) lwidth(vthin)) || (scatter `gstub' `xv' if `esamp' & `Fvar'==1 & `Mvar'==1, `title_opt' yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(blue) `ytitle_opt' `xtitle_opt' `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' legend(off) name(`stub'_`eff'_gr, replace))
                }
                else {
                    local c4legend `"legend(tstyle(smbody) order(2 3 4 5 - " ") rows(1) label(2 "`Fvar'=0, `Mvar'=0") label(3 "`Fvar'=1, `Mvar'=0") label(4 "`Fvar'=0, `Mvar'=1") label(5 "`Fvar'=1, `Mvar'=1") position(6))"'
                    twoway (rcap `gstub'_lb `gstub'_ub `xv' if `esamp', lcolor(gs10) lwidth(vthin)) || (scatter `gstub' `xv' if `esamp' & `Fvar'==0 & `Mvar'==0, `title_opt' yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(red) `ytitle_opt' `xtitle_opt' `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt' name(`stub'_`eff'_gr, replace)) || (scatter `gstub' `xv' if `esamp' & `Fvar'==1 & `Mvar'==0, yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(blue) `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt') || (scatter `gstub' `xv' if `esamp' & `Fvar'==0 & `Mvar'==1, yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(green) `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt') || (scatter `gstub' `xv' if `esamp' & `Fvar'==1 & `Mvar'==1, yvarformat(`yfmt') xvarformat(`xfmt') `ymtick_opt' `ymlabel_opt' msymbol(o) mcolor(orange) `ylab_opt' `xlab_opt' `yline0_opt' `apeline_opt' `apebound_opt' `c4legend')
                }
            }
        }

        local sgeff_list "`eff_list'"
        if "`nomainm'" == "" {
            local ycommon_opt "ycommon"
            if "`noycommon'" != "" local ycommon_opt ""
            local xcommon_opt "xcommon"
            if "`noxcommon'" != "" local xcommon_opt ""
            graph combine `stub'_total_gr `stub'_secondary_gr `stub'_structural_gr, ///
                name(`stub'_all_gr, replace) iscale(.6) `xcommon_opt' `ycommon_opt' colfirst
            local sgeff_list "`eff_list' all"
        }

        if `"`savegraph'"' != "" {
            local sgraw = trim(`"`savegraph'"')
            local sgreplace ""
            if regexm(`"`sgraw'"', "^(.*),[ \t]*[Rr][Ee][Pp][Ll][Aa][Cc][Ee][ \t]*$") {
                local sgraw = trim(regexs(1))
                local sgreplace "replace"
            }
            local sgdq = char(34)
            local sgrawlen = length(`"`sgraw'"')
            if `sgrawlen' >= 2 & substr(`"`sgraw'"',1,1)==`"`sgdq'"' & substr(`"`sgraw'"',`sgrawlen',1)==`"`sgdq'"' {
                local sgraw = substr(`"`sgraw'"', 2, `sgrawlen'-2)
            }
            local sgpath `"`sgraw'"'

            * Savegraph(default) resolves to a filename
            * stub built from generate()'s own stub, in the current
            * Stata working directory (c(pwd)) 
            if `"`sgpath'"' == "default" {
                local sgpath `"`c(pwd)'/`stub'"'
            }

            * Determines one of two modes.
            *   "export" -- path ends in a recognized graph export()
            *     format (png/pdf/eps/tif/jpg); the only way any of
            *     these formats gets written -- the user must ask for
            *     one by name.
            *   "gph" -- everything else: path ends in .gph; has no
            *     recognized extension and no trailing directory
            *     slash (a bare filename stub); or ends in a trailing
            *     / or \ (an explicit directory, with generate()'s own
            *     stub appended as the filename). graph export never
            *     supports .gph
            local sgmode ""
            local sgext ""
            if regexm(`"`sgpath'"', "\.(png|pdf|eps|tif|jpg)$") {
                local sgmode "export"
                local sgext = regexs(1)
            }
            else if regexm(`"`sgpath'"', "\.gph$") {
                local sgmode "gph"
            }
            else if substr(`"`sgpath'"', -1, 1) == "/" | substr(`"`sgpath'"', -1, 1) == "\" {
                local sgmode "gph"
                local sgpath `"`sgpath'`stub'.gph"'
            }
            else {
                local sgmode "gph"
                local sgpath `"`sgpath'.gph"'
            }

            local sgsaved = 0
            local sgdir ""
            foreach eff of local sgeff_list {
                if "`sgmode'"=="export" {
                    local outfile = subinstr(`"`sgpath'"', ".`sgext'", "_`eff'.`sgext'", .)
                    capture graph export `"`outfile'"', name(`stub'_`eff'_gr) `sgreplace'
                }
                else {
                    local outfile = subinstr(`"`sgpath'"', ".gph", "_`eff'.gph", .)
                    capture graph save `stub'_`eff'_gr `"`outfile'"', `sgreplace'
                }
                if _rc {
                    display as error `"Could not save graph to `outfile' (rc=`=_rc'). Check the path exists"'
                    display as error "and, if the file already exists, add replace: savegraph(path, replace)."
                }
                else {
                    local sgsaved = `sgsaved' + 1
                    if `sgsaved'==1 {
                        * The directory is identical for all four
                        * files by construction; compute it once, from
                        * the first successful save, for the summary
                        * below. strrpos() (not a regex) finds the
                        * last / or \ in the path, whichever is later;
                        * if neither is present at all, the file went
                        * to the current working directory.
                        local slashpos1 = strrpos(`"`outfile'"', "/")
                        local slashpos2 = strrpos(`"`outfile'"', "\")
                        local slashpos = max(`slashpos1', `slashpos2')
                        if `slashpos' > 0 {
                            local sgdir = substr(`"`outfile'"', 1, `slashpos')
                        }
                        else {
                            local sgdir "`c(pwd)'/"
                        }
                    }
                }
            }
            if `sgsaved' > 0 {
		local sgdir_show `"`sgdir'"'
		if inlist(substr(`"`sgdir_show'"', -1, 1), "/", "\") local sgdir_show = substr(`"`sgdir_show'"', 1, length(`"`sgdir_show'"') - 1)
		di as text ""
		display in smcl `"{bf:Graphs saved to: `sgdir_show'}"'
            }
        }
    }

    *---------------------------------------------------------------
    * 9. Optional: save the effect values/SEs/CIs (and predicted Y) to
    *    a dataset. 
    *---------------------------------------------------------------
    if `"`savedata'"' != "" {
        * savedata(filename[, replace]) -- see savegraph() note above
        * for why this is parsed by hand rather than via any of
        * Stata's own syntax-command token types.
        local sdraw = trim(`"`savedata'"')
        local sdreplace ""
        if regexm(`"`sdraw'"', "^(.*),[ \t]*[Rr][Ee][Pp][Ll][Aa][Cc][Ee][ \t]*$") {
            local sdraw = trim(regexs(1))
            local sdreplace "replace"
        }
        local sddq = char(34)
        local sdrawlen = length(`"`sdraw'"')
        if `sdrawlen' >= 2 & substr(`"`sdraw'"',1,1)==`"`sddq'"' & substr(`"`sdraw'"',`sdrawlen',1)==`"`sddq'"' {
            local sdraw = substr(`"`sdraw'"', 2, `sdrawlen'-2)
        }
        local sdpath `"`sdraw'"'

        * Savedata(default) resolves to a filename built
        * from generate()'s own stub, in the current Stata working
        * directory (c(pwd)) -- same reasoning as savegraph(default)
        * above: an explicit, unambiguous sentinel, since a truly empty
        * savedata() (typed bare) is indistinguishable, from within
        * this program, from savedata() never being specified at all.
        if `"`sdpath'"' == "default" {
            local sdpath `"`c(pwd)'/`stub'_effects"'
        }
/*
        local outdta = `"`sdpath'"'
        if !regexm(`"`outdta'"', "\.dta$") local outdta `"`outdta'.dta"'
*/
       local outdta = `"`sdpath'"'
        if !regexm(`"`outdta'"', "\.dta$") local outdta `"`outdta'.dta"'
        * make the displayed path absolute: a name with no directory part
        * (no drive letter, no leading / \ or ~) is saved in the current
        * working directory, so prefix c(pwd)
        if !regexm(`"`outdta'"', "^([A-Za-z]:|/|\\\\|~)") {
            local outdta `"`c(pwd)'/`outdta'"'
        }

        quietly keep if `esamp'
        local keepvars "`Fvar' `Mvar' `depvar' `stub'_yhat `stub'_yhat0 `stub'_total `stub'_total_se `stub'_total_lb `stub'_total_ub `stub'_structural `stub'_structural_se `stub'_structural_lb `stub'_structural_ub `stub'_secondary `stub'_secondary_se `stub'_secondary_lb `stub'_secondary_ub"
        if `need_rescale' {
            local keepvars "`keepvars' `stub'_total_raw `stub'_total_raw_se `stub'_total_raw_lb `stub'_total_raw_ub `stub'_structural_raw `stub'_structural_raw_se `stub'_structural_raw_lb `stub'_structural_raw_ub `stub'_secondary_raw `stub'_secondary_raw_se `stub'_secondary_raw_lb `stub'_secondary_raw_ub"
        }
        * Idvar()'s variables, appended after de-
        * duplicating against what keepvars already has (e.g. if the
        * user happened to name F itself as an idvar) -- list A - B
        * gives A's elements not already in B, so this adds only the
        * genuinely new ones, avoiding a "variable specified twice"
        * failure from keep.
        if "`idvar'" != "" {
            local idvar_new : list idvar - keepvars
            local keepvars "`keepvars' `idvar_new'"
        }
       quietly keep `keepvars'
        capture save `"`outdta'"', `sdreplace'
        local outdta_show `"`outdta'"'
        if "`c(os)'" == "Windows" local outdta_show = subinstr(`"`outdta_show'"', "/", "\", .)
        if _rc {
            display as error "Could not save data to `outdta_show' (rc=`=_rc'). If the file already exists,"
            display as error "add replace: savedata(name, replace)."
        }
        else display in smcl `"{bf:Effects data saved to: `outdta_show'}"'       
    }

    *---------------------------------------------------------------
    * Restore the user's original dataset. 
    *---------------------------------------------------------------
    return scalar secxaxis_constrained = `secxaxis_constrained_r'
    restore

end

*=====================================================================
* Helper subprograms (namespaced with a _bfx_ prefix to avoid
* colliding with same-named helpers in other installed packages)
*=====================================================================

program define _bfx_findform, rclass
    args pname
    local ref ""
    capture local v = _b[`pname']
    if _rc==0 & "`v'"!="." local ref "_b[`pname']"
    if "`ref'"=="" {
        capture local v = _b[/`pname']
        if _rc==0 & "`v'"!="." local ref "_b[/`pname']"
    }
    if "`ref'"=="" {
        capture local v = _b[`pname':_cons]
        if _rc==0 & "`v'"!="." local ref "_b[`pname':_cons]"
    }
    if "`ref'"=="" {
        capture local v = _b[_cons:`pname']
        if _rc==0 & "`v'"!="." local ref "_b[_cons:`pname']"
    }
    return local ref "`ref'"
end

program define _bfx_findvar, rclass
    * Finds the e(b) column name for `vname', given whether it is a
    * 0/1 dummy (isdummy=1) or continuous (isdummy=0), trying both the
    * plain and the depvar-equation-prefixed forms (for multi-equation
    * commands such as zinb, where the main equation may be named after
    * the dependent variable).
    args vname isdummy depvn
    local bnames : colnames e(b)
    if `isdummy' local cands "`vname' 1.`vname' c.`vname'"
    else          local cands "`vname' c.`vname'"

    local found ""
    foreach cand of local cands {
        local pos : list posof "`cand'" in bnames
        if `pos' {
            local found "`cand'"
            continue, break
        }
        local cand2 "`depvn':`cand'"
        local pos2 : list posof "`cand2'" in bnames
        if `pos2' {
            local found "`cand2'"
            continue, break
        }
    }
    return local coefname "`found'"
end

program define _bfx_termexpr, rclass
    * Parses ONE simple factor-variable piece (no # in it) into a data
    * expression, e.g. "F" -> "F"; "c.F" -> "F"; "2.race" -> "(race==2)"
    args piece
    if regexm("`piece'", "^c\.(.+)$") {
        return local expr = regexs(1)
    }
    else if regexm("`piece'", "^([0-9]+)\.(.+)$") {
        local lev = regexs(1)
        local vnm = regexs(2)
        return local expr "(`vnm'==`lev')"
    }
    else {
        return local expr "`piece'"
    }
end

program define _bfx_fullterm, rclass
    * Splits a possibly compound term (containing #) into pieces and
    * multiplies their data expressions together.
    args varpart
    local pieces = subinstr("`varpart'", "#", " ", .)
    local expr ""
    foreach p of local pieces {
        quietly _bfx_termexpr "`p'"
        if "`expr'"=="" local expr "(`r(expr)')"
        else             local expr "`expr'*(`r(expr)')"
    }
    return local expr "`expr'"
end

program define _bfx_numdm, rclass
    * Delta-method estimate and SE of mean_i(A_i) [- mean_i(B_i)] for the
    * expressions in $BFXN_EA (and $BFXN_EB), by a central-difference
    * gradient with respect to the coefficients in $BFXN_COEFS; the
    * ones in $BFXN_IDX also shift the linear index. 
    local ea `"$BFXN_EA"'
    local eb `"$BFXN_EB"'
    local coefs `"$BFXN_COEFS"'
    local idxlist `"$BFXN_IDX"'
    local collist `"$BFXN_COLS"'
    local esamp "$BFXN_ESAMP"
    local xbhat "$BFXN_XBHAT"
    local xbeq  "$BFXN_XBEQ"
    local level = $BFXN_LEVEL
    local hasb = (`"`eb'"' != "")
    local stepconst = 6.055454452393343e-06
    local nrel : word count `coefs'
    if `nrel' == 0 exit 499

    tempvar y xp xm
    quietly gen double `y'  = .
    quietly gen double `xp' = .
    quietly gen double `xm' = .

    * point estimate
    local ea0 = subinstr(`"`ea'"', "`xbeq'", "(`xbhat')", .)
    quietly replace `y' = (`ea0') if `esamp'
    quietly summarize `y' if `esamp', meanonly
    local est = r(mean)
    if `hasb' {
        local eb0 = subinstr(`"`eb'"', "`xbeq'", "(`xbhat')", .)
        quietly replace `y' = (`eb0') if `esamp'
        quietly summarize `y' if `esamp', meanonly
        local est = `est' - r(mean)
    }

    tempname g Vs vv
    matrix `g'  = J(1, `nrel', 0)
    matrix `Vs' = J(`nrel', `nrel', 0)
    local kk = 0
    tempname eb0m eV0m
    matrix `eb0m' = e(b)
    matrix `eV0m' = e(V)
    foreach nm of local coefs {
        local ++kk
        local ck : word `kk' of `collist'
        local bk  = `eb0m'[1,`ck']
        local sek = sqrt(`eV0m'[`ck',`ck'])
        local h   = `stepconst' * `sek'
        local bp  = `bk' + `h'
        local bm  = `bk' - `h'

        local forms `""_b[`nm']" "_b[/`nm']" "_b[`nm':_cons]" "_b[_cons:`nm']""'
        local shift : list posof "`nm'" in idxlist
        if `shift' > 0 {
            local varpart "`nm'"
            if regexm("`nm'", "^([^:]+):(.+)$") local varpart = regexs(2)
            if "`varpart'"=="_cons" local xnm "1"
            else {
                quietly _bfx_fullterm "`varpart'"
                local xnm "`r(expr)'"
            }
            quietly replace `xp' = `xbhat' + `h'*(`xnm') if `esamp'
            quietly replace `xm' = `xbhat' - `h'*(`xnm') if `esamp'
        }
        else {
            quietly replace `xp' = `xbhat' if `esamp'
            quietly replace `xm' = `xbhat' if `esamp'
        }

        foreach dir in p m {
            if "`dir'"=="p" {
                local xv "`xp'"
                local bv "`bp'"
            }
            else {
                local xv "`xm'"
                local bv "`bm'"
            }
            local a1 = subinstr(`"`ea'"', "`xbeq'", "(`xv')", .)
            foreach tf of local forms {
                local a1 = subinstr(`"`a1'"', `"`tf'"', "(`bv')", .)
            }
            quietly replace `y' = (`a1') if `esamp'
            quietly summarize `y' if `esamp', meanonly
            local mean_`dir' = r(mean)
            if `hasb' {
                local b1 = subinstr(`"`eb'"', "`xbeq'", "(`xv')", .)
                foreach tf of local forms {
                    local b1 = subinstr(`"`b1'"', `"`tf'"', "(`bv')", .)
                }
                quietly replace `y' = (`b1') if `esamp'
                quietly summarize `y' if `esamp', meanonly
                local mean_`dir' = `mean_`dir'' - r(mean)
            }
        }
        matrix `g'[1,`kk'] = (`mean_p' - `mean_m') / (2*`h')
    }

    local ii = 0
    foreach ci of local collist {
        local ++ii
        local jj = 0
        foreach cj of local collist {
            local ++jj
            matrix `Vs'[`ii',`jj'] = `eV0m'[`ci',`cj']
        }
    }
    matrix `vv' = `g' * `Vs' * `g''
    local se = sqrt(`vv'[1,1])
    local crit = invnormal(1 - (1-`level'/100)/2)
    return scalar est = `est'
    return scalar se  = `se'
    return scalar z   = `est'/`se'
    return scalar p   = 2*normal(-abs(`est'/`se'))
    return scalar lb  = `est' - `crit'*`se'
    return scalar ub  = `est' + `crit'*`se'
end

program define _bfx_buildnet, rclass
    * Builds the full and structural marginal-effect expressions for the
    * literal values F=fl and M=ml (netgrid fallback).
    args usecase gx Gt Gpt BB1 BB2 BB3 fl ml netwt fvar
    local mp "(`ml')"
    if "`netwt'" != "" local netwt = subinstr("`netwt'", "`fvar'", "(`fl')", .)
    if `usecase'==1 | `usecase'==2 {
        local fp "(`fl')"
        local Uf "`gx' + `BB1'*`fp' + `BB2'*`mp' + `BB3'*`fp'*`mp'"
        local U0 "`gx' + `BB1'*`fp' + `BB2'*`mp'"
        quietly _bfx_instantiate "`Gpt'" "(`Uf')"
        local Gp_f "`r(expr)'"
        quietly _bfx_instantiate "`Gpt'" "(`U0')"
        local Gp_0 "`r(expr)'"
        return local full "((`BB1'+`BB3'*`mp')*(`Gp_f'))`netwt'"
        return local str  "(`BB1'*(`Gp_0'))`netwt'"
    }
    else {
        local U1f "`gx' + `BB1' + `BB2'*`mp' + `BB3'*`mp'"
        local U10 "`gx' + `BB1' + `BB2'*`mp'"
        local U00 "`gx' + `BB2'*`mp'"
        quietly _bfx_instantiate "`Gt'" "(`U1f')"
        local G_1f "`r(expr)'"
        quietly _bfx_instantiate "`Gt'" "(`U10')"
        local G_10 "`r(expr)'"
        quietly _bfx_instantiate "`Gt'" "(`U00')"
        local G_00 "`r(expr)'"
        return local full "(`G_1f') - (`G_00')"
        return local str  "(`G_10') - (`G_00')"
    }
end

program define _bfx_numcell, rclass
    * One netgrid cell by the numerical-gradient fallback. q = full, str
    * or gap; contrast = 1 for the row M=1 minus M=0.
    args q contrast usecase gx Gt Gpt BB1 BB2 BB3 fl ml netwt fvar
    quietly _bfx_buildnet `usecase' "`gx'" "`Gt'" "`Gpt'" "`BB1'" "`BB2'" "`BB3'" "`fl'" "`ml'" "`netwt'" "`fvar'"
    local full1 `"`r(full)'"'
    local str1  `"`r(str)'"'
    if `contrast' {
        quietly _bfx_buildnet `usecase' "`gx'" "`Gt'" "`Gpt'" "`BB1'" "`BB2'" "`BB3'" "`fl'" "0" "`netwt'" "`fvar'"
        local full0 `"`r(full)'"'
        local str0  `"`r(str)'"'
    }
    global BFXN_EB ""
    if `contrast' {
        if "`q'"=="full" {
            global BFXN_EA `"`full1'"'
            global BFXN_EB `"`full0'"'
        }
        else if "`q'"=="str" {
            global BFXN_EA `"`str1'"'
            global BFXN_EB `"`str0'"'
        }
        else {
            global BFXN_EA `"`full1'"'
            global BFXN_EB `"`str1'"'
        }
    }
    else {
        if "`q'"=="full" global BFXN_EA `"`full1'"'
        else if "`q'"=="str" global BFXN_EA `"`str1'"'
        else {
            global BFXN_EA `"`full1'"'
            global BFXN_EB `"`str1'"'
        }
    }
    _bfx_numdm
    return add
end

program define _bfx_instantiate, rclass
    * Substitutes the argument text for every occurrence of the @U@
    * placeholder in a G(u) template string.
    args tmpl argtext
    local out = subinstr("`tmpl'", "@U@", "(`argtext')", .)
    return local expr "`out'"
end
