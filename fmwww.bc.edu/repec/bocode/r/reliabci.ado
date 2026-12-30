*! version 1.15.2, 29dec2026, Dirk Enzmann
* Confidence intervals of coefficient omega (default) or coefficient alpha of a
* scale and of omega or alpha if an item is removed

program define reliabci, rclass byable(onecall) sortpreserve
   version 16

   if "`_byvars'" != "" {
      _reliabci_by `_byvars' : `0'
      return add
      exit
   }

   syntax [varlist(numeric default=none)] [if] [in] [, OMega ALpha ///
           MATrix(name) n(integer 0) Asis REVerse(string) Item Std Graph ///
              Level(real `c(level)') ///
           CItype(name) VCE(string) lb0 SBrown(numlist max=1 >0) ///
           MINValid MINValid2(string) NV NV2(string) META(string asis) ///
              ICOLor(string) SCOLor(string) BCOLor(string) *]

   * --- check options
   if "`omega'" != "" & "`alpha'" != "" {
      di as err "only one of the options {bf:omega} or {bf:alpha} allowed"
      exit 198
   }
   local coef = cond("`alpha'" != "", "alpha", "omega")
   local Coef = strproper("`coef'")

   if "`citype'" == "" local citype = cond("`coef'" == "alpha", "bonett", ///
       "logit")
   if "`citype'" == "bo" local citype "bonett"
   if "`citype'" == "fi" local citype "fisher"
   if "`citype'" == "fe" local citype "feldt"
   if "`citype'" == "je" local citype "jeffreys"
   if "`citype'" == "lo" local citype "logit"
   if "`citype'" == "wa" local citype "wald"
   if "`citype'" == "pe" local citype "percentile"
   local atypes bonett fisher feldt jeffreys
   local otypes logit wald
   if !`: list citype in atypes' & !`: list citype in otypes' & "`citype'" ///
       != "percentile" {
      di as err "invalid {bf:citype()} option;"
      di as err "{bf:`citype'} is not a recognized CI type"
      exit 198
   }
   if "`coef'" == "omega" & `: list citype in atypes' {
      di as err "{bf:citype(`citype')} only allowed with option {bf:alpha};"
      di as err "use {bf:citype(logit)} or {bf:citype(wald)} for " ///
          "coefficient omega"
      exit 198
   }
   if "`coef'" == "alpha" & `: list citype in otypes' {
      di as err "{bf:citype(`citype')} not allowed with option {bf:alpha}; use"
      di as err "{bf:citype(bonett)}, {bf:citype(fisher)}, " ///
          "{bf:citype(feldt)}, or {bf:citype(jeffreys)}"
      exit 198
   }
   * vce: empty = normal theory, robust, or bootstrap; vcename is the name
   *   returned
   local vcename ""
   if `"`vce'"' != "" {
      * separate program: syntax would clear varlist, if, and in
      _reliabci_vce `vce'
      local vce "`r(vce)'"
      local reps = r(reps)
      local seed "`r(seed)'"
      local vcename "`vce'"
      if "`vce'" == "normal" local vce ""
      if "`matrix'" != "" & "`vce'" != "" {
         di as err "{bf:vce(`vce')} requires raw data and is not allowed " ///
             "with option {bf:matrix()}"
         exit 198
      }
      if "`vce'" != "" & "`coef'" == "alpha" & !inlist("`citype'", "bonett", ///
          "percentile") {
         di as err "{bf:citype(`citype')} not allowed with {bf:vce(`vce')}"
         exit 198
      }
   }
   if "`citype'" == "percentile" & "`vce'" != "bootstrap" {
      di as err "{bf:citype(percentile)} only allowed with {bf:vce(bootstrap)}"
      exit 198
   }
   * default: robust, but normal theory if robust is not available
   if "`vcename'" == "" {
      if "`matrix'" != "" | inlist("`citype'", "fisher", "feldt", ///
          "jeffreys") local vcename "normal"
      else {
         local vcename "robust"
         local vce "robust"
      }
   }
   * minvalid(): number of valid items required; minvalid = minvalid(2/3, 3); nv
   *   is a synonym
   if "`nv'" != "" | `"`nv2'"' != "" {
      if "`minvalid'" != "" | `"`minvalid2'"' != "" {
         di as err "only one of the options {bf:minvalid()} or {bf:nv()} " ///
             "allowed"
         exit 198
      }
      local minvalid `nv'
      local minvalid2 `"`nv2'"'
   }
   if "`minvalid'" != "" & `"`minvalid2'"' == "" local minvalid2 "2/3, 3"
   local mvfrac = .
   local mvmin = .
   if `"`minvalid2'"' != "" {
      if "`matrix'" != "" {
         di as err "option {bf:minvalid()} requires raw data and is not " ///
             "allowed with option {bf:matrix()}"
         exit 198
      }
      if "`vcename'" == "normal" {
         di as err "option {bf:minvalid()} not allowed with " ///
             "{bf:vce(normal)}, {bf:citype(fisher)}, {bf:citype(feldt)}, or"
         di as err "{bf:citype(jeffreys)}, because there is no single " ///
             "number of cases if values are missing"
         exit 198
      }
      _reliabci_minvalid `minvalid2'
      local mvfrac = r(frac)
      local mvmin  = r(min)
   }
   local mv = `mvmin' < .
   if `level' <= 0 | `level' >= 100 {
      di as err "invalid confidence level"
      exit 499
   }
   if `"`meta'"' != "" {
      _reliabci_metaopt `meta'
      if !inlist("`citype'", "logit", "bonett") | "`lb0'" != "" {
         di as err "{bf:meta()} requires the default type of confidence " ///
             "interval (logit or bonett), without {bf:lb0}"
         exit 198
      }
   }
   if strpos(`" `options'"', " bygraph") | strpos(`" `options'"', " bygr") {
      di as err "option {bf:bygraph} only allowed with {bf:by}"
      exit 198
   }
   * twoway checks its options itself, but only if a graph is requested
   if `"`options'"' != "" & "`graph'" == "" {
      di ///
          as err `"option(s) {bf:`options'} not allowed without "' ///
          "option {bf:graph}"
      exit 198
   }
   if "`icolor'`scolor'`bcolor'" != "" & "`graph'" == "" {
      di as err "{bf:icolor()}, {bf:scolor()}, and {bf:bcolor()} not " ///
          "allowed without option {bf:graph}"
      exit 198
   }
   if "`graph'" != "" local item "item"
   if "`icolor'" == "" local icolor navy
   if "`scolor'" == "" local scolor cranberry
   if "`bcolor'" == "" local bcolor gs15

   * estimation results in memory are restored when the program ends
   tempname hold
   _estimates hold `hold', restore nullok

   * --- matrix input: create data reproducing the matrix exactly, then call
   *     reliabci with these data in a temporary frame
   if "`matrix'" != "" {
      if `"`varlist'`if'`in'"' != "" {
         di as err "{it:varlist}, {bf:if}, and {bf:in} not allowed with " ///
             "option {bf:matrix()}"
         exit 198
      }
      confirm matrix `matrix'
      local nitems = rowsof(`matrix')
      if `nitems' != colsof(`matrix') {
         di as err "matrix {bf:`matrix'} not square"
         exit 505
      }
      if matmissing(`matrix') {
         di as err "matrix {bf:`matrix'} has missing values"
         exit 504
      }
      if !issymmetric(`matrix') {
         di as err "matrix {bf:`matrix'} not symmetric"
         exit 505
      }
      if `nitems' < 2 {
         di as err "matrix {bf:`matrix'} must contain at least two items"
         exit 198
      }
      if `n' <= `nitems' {
         di as err "option {bf:n(}{it:#}{bf:)} required with {bf:matrix()};"
         di as err "{it:#} must be larger than the number of items"
         exit 198
      }
      local iscorr = 1
      forvalues i = 1/`nitems' {
         if `matrix'[`i',`i'] <= 0 {
            di as err "matrix {bf:`matrix'} has nonpositive variances"
            exit 498
         }
         if abs(`matrix'[`i',`i'] - 1) > 1e-6 local iscorr = 0
      }
      if `iscorr' & "`std'" == "" {   // all variances 1: correlation matrix
         local std "std"
         di as text "(matrix {bf:`matrix'} is a correlation matrix; " ///
             "option {bf:std} assumed)"
      }
      local items : colnames `matrix'
      local dups : list dups items
      if "`dups'" != "" {
         di as err "column names of matrix {bf:`matrix'} not unique"
         exit 198
      }
      foreach v of local items {
         confirm name `v'
      }
      if "`reverse'" != "" local revopt reverse(`reverse')
      if "`sbrown'" != "" local sbopt sbrown(`sbrown')
      if `"`meta'"' != "" local metaopt `"meta(`meta')"'
      if "`graph'" != "" local colopt icolor(`icolor') scolor(`scolor') ///
          bcolor(`bcolor')

      tempname fr
      local rng = c(rngstate)
      frame create `fr'
      capture noisily {
         frame `fr' {
            qui corr2data `items', n(`n') cov(`matrix') double clear
            reliabci `items', `coef' `asis' `revopt' `item' `std' `graph' ///
                level(`level') ///
                     citype(`citype') vce(normal) `lb0' `sbopt' `metaopt' ///
                        `colopt' `options'
            return add
         }
      }
      local rc = _rc
      set rngstate `rng'
      if `rc' exit `rc'
      return local matrix "`matrix'"
      exit
   }

   * --- raw data input
   if `n' != 0 {
      di as err "option {bf:n()} only allowed with option {bf:matrix()}"
      exit 198
   }
   local varlist : list uniq varlist
   local nvars : word count `varlist'
   if `nvars' == 0 {
      di as err "{it:varlist} or option {bf:matrix()} required"
      exit 100
   }
   if `nvars' == 1 error 102
   * reverse(): exactly these items are reversed, i.e., it implies asis
   if "`reverse'" != "" {
      unab reverse : `reverse'
      local notin : list reverse - varlist
      if "`notin'" != "" {
         di as err "{bf:reverse()}: `notin' not in the scale"
         exit 198
      }
      local asis "asis"
   }
   * --- sample: cases without missing values or, with minvalid(), cases with
   *     the number of valid items required; Nany: cases with at least one valid
   *     item
   marksample touse0, novarlist
   tempvar touse nval
   qui egen int `nval' = rownonmiss(`varlist') if `touse0'
   qui replace `touse0' = 0 if `touse0' & `nval' == 0
   qui count if `touse0'
   if r(N) == 0 error 2000
   local Nany = r(N)
   qui gen byte `touse' = 0
   local again = 1
   while `again' {
      local again = 0
      local nitems : word count `varlist'
      local need = `nitems'
      if `mv' {
         if `mvfrac' < . local need = min(`nitems', max(`mvmin', ///
             ceil(`nitems'*`mvfrac' - 1e-9)))
         else local need = `mvmin'
         if "`dropped'" != "" local need = min(`need', `nitems')
         if `need' > `nitems' {
            di as err "{bf:minvalid(`need')}: the scale has only `nitems' items"
            exit 198
         }
      }
      qui replace `touse' = `touse0' & `nval' >= `need'
      qui count if `touse'
      if r(N) == 0 error 2000
      local N = r(N)
      local const
      foreach v of local varlist {
         qui sum `v' if `touse'
         if r(N) == 0 {
            di as err "item `v' has no valid values"
            exit 2000
         }
         if r(sd) >= . | float(r(sd)) == 0 local const `const' `v'
      }
      if "`const'" != "" {
         di as text "(constant items dropped: `const')"
         local dropped `dropped' `const'
         local varlist : list varlist - const
         if "`varlist'" == "" error 102
         * minvalid() refers to the remaining items
         if `mv' {
            drop `nval'
            qui egen int `nval' = rownonmiss(`varlist') if `touse0'
            local again = 1
         }
      }
   }
   local k : word count `varlist'
   * complete cases; miss = 1: cases with missing values are included
   qui count if `touse' & `nval' == `nitems'
   local Ncomp = r(N)
   local miss = `Ncomp' < `N'
   if `k' < 2 error 102
   if "`coef'" == "omega" & `k' < 3 {
      di as err "coefficient omega requires at least three items; use " ///
          "option {bf:alpha} instead"
      exit 102
   }
   if `N' <= `k' {
      di as err "number of cases must be larger than the number of items"
      exit 2001
   }
   * item analysis: scales without one item need two (alpha) or three (omega)
   *   items
   local mink = cond("`coef'" == "omega", 4, 3)
   local doitem = "`item'" != "" & `k' >= `mink'

   tempname sg ITC C R E sd out est se chi2 df p load results
   tempname IT IR MI rho

   * --- cases with missing values: covariances are based on all cases with
   *     valid values of both items; mh: harmonic mean of the number of valid
   *     items
   local casew "casewise"
   if `miss' {
      local casew ""
      tempname PC est_c est_s
      mata: _reliabci_pairs("`varlist'", "`touse'", "`PC'", "npmin")
      if `npmin' <= `k' {
         di as err "too few cases with valid values of both items for at " ///
             "least one pair of items"
         exit 2001
      }
      tempvar inval
      qui gen double `inval' = 1/`nval' if `touse'
      qui sum `inval', meanonly
      local mh = 1/r(mean)
      scalar `est_c' = .
   }

   * --- signs of the items as determined by -alpha-, used for alpha and omega.
   *     alpha does not return the signs: an item is reversed if its raw
   *     correlation with the score and its item-test correlation differ in sign
   matrix `sg' = J(1, `k', 1)
   local aif "if `touse'"      // sample and prefix for -alpha-
   local afr ""
   if "`reverse'" != "" {
      * -alpha- uses a copy of the data in which these items are multiplied by
      *   -1
      local i = 0
      foreach v of local varlist {
         local ++i
         if `: list v in reverse' {
            matrix `sg'[1,`i'] = -1
            local reversed `reversed' `v'
         }
      }
      tempname rf
      qui frame put `varlist' if `touse', into(`rf')
      foreach v of local reversed {
         qui frame `rf': replace `v' = -`v'
      }
      local aif ""
      local afr "frame `rf':"
   }
   if "`asis'" == "" & `k' >= 3 {
      tempvar score
      capture alpha `varlist' if `touse', item std generate(`score')
      if _rc == 1 exit 1
      if _rc {
         di as err "{bf:alpha} could not determine the signs of the items " ///
             "(e.g., because the items are"
         di as err "uncorrelated); use option {bf:asis}"
         exit 498
      }
      matrix `ITC' = r(ItemTestCorr)
      local i = 0
      foreach v of local varlist {
         local ++i
         qui correlate `v' `score' if `touse'
         if r(rho)*`ITC'[1,`i'] < 0 {
            matrix `sg'[1,`i'] = -1
            local reversed `reversed' `v'
         }
      }
   }

   * --- estimates: rows of E are the items (if removed) and the scale, columns
   *     are estimate, standard error, number of items, and limits (bootstrap
   *     only)
   local nhey = 0
   local nfail = 0
   local rows = cond(`doitem', `k' + 1, 1)
   matrix `E' = J(`rows', 5, .)
   if "`coef'" == "alpha" {
      local aitem = cond(`doitem', "item", "")
      `afr' alpha `varlist' `aif', `casew' `asis' `aitem' `std'
      scalar `est' = r(alpha)
      if "`std'" == "" scalar `rho' = r(cov)
      else scalar `rho' = r(rho)
      if `doitem' {
         matrix `load' = r(Alpha)
         matrix `IT' = r(ItemTestCorr)
         matrix `IR' = r(ItemRestCorr)
         if "`std'" == "" matrix `MI' = r(MeanInterItemCov)
         else matrix `MI' = r(MeanInterItemCorr)
         forvalues i = 1/`k' {
            matrix `E'[`i',1] = `load'[1,`i']
            matrix `E'[`i',3] = `k' - 1
            if "`vce'" == "robust" {
               mata: _reliabci_rse("`varlist'", "`touse'", "`sg'", `i', ///
                   "`std'" != "", "", "", "`se'")
               matrix `E'[`i',2] = `se'
            }
         }
      }
      if "`vce'" == "robust" {
         mata: _reliabci_rse("`varlist'", "`touse'", "`sg'", 0, "`std'" ///
             != "", "", "", "`se'")
         if missing(`est') scalar `se' = .
         matrix `E'[`rows',2] = `se'
      }
      matrix `E'[`rows',1] = `est'
      matrix `E'[`rows',3] = `k'
      if `miss' & `Ncomp' > `k' {      // complete cases only
         capture `afr' alpha `varlist' `aif', casewise `asis' `std'
         if _rc == 1 exit 1
         if _rc == 0 scalar `est_c' = r(alpha)
      }
   }
   else {
      * number of cases for the test of the model
      local Nfit = `N'
      if `miss' {
         tempname chi2_c
         scalar `chi2_c' = .
         local Nfit = `Ncomp'
         * complete cases only: omega and test of the model
         if `Ncomp' > `k' {
            capture {
               correlate `varlist' if `touse' & `nval' == `k', covariance
               matrix `C' = r(C)
               mata: _reliabci_prep("`C'", "`sg'", "`R'", "`sd'")
               _reliabci_omega `R' `sd' `Ncomp' 0 "`std'"
               scalar `est_c' = r(omega)
               if !r(heywood) scalar `chi2_c' = r(chi2)
            }
            if _rc == 1 exit 1
         }
         matrix `C' = `PC'
      }
      else {
         qui correlate `varlist' if `touse', covariance
         matrix `C' = r(C)
      }
      mata: _reliabci_prep("`C'", "`sg'", "`R'", "`sd'")
      if "`vce'" == "robust" local rob `""`varlist'" `touse' `sg'"'
      _reliabci_omega `R' `sd' `N' 0 "`std'" `rob'
      if r(fail) {
         di as err "one-factor model could not be estimated or did not converge"
         exit 430
      }
      scalar `est' = r(omega)
      scalar `se' = r(se)
      scalar `chi2' = r(chi2)
      local heywood = r(heywood)
      matrix `load' = r(L)
      matrix `E'[`rows',1] = r(omega)
      matrix `E'[`rows',2] = r(se)
      matrix `E'[`rows',3] = `k'
      local nhey = `heywood'
      if `doitem' {
         forvalues i = 1/`k' {
            _reliabci_omega `R' `sd' `N' `i' "`std'" `rob'
            matrix `E'[`i',1] = r(omega)
            matrix `E'[`i',2] = r(se)
            matrix `E'[`i',3] = `k' - 1
            local nhey = `nhey' + r(heywood)
            local nfail = `nfail' + r(fail)
         }
      }
      * item-test and item-rest correlations are those of -alpha-
      if "`item'" != "" {
         qui `afr' alpha `varlist' `aif', `casew' `asis' item `std'
         matrix `IT' = r(ItemTestCorr)
         matrix `IR' = r(ItemRestCorr)
      }
      scalar `df' = `k'*(`k' - 3)/2
      * the test of the model requires one number of cases: complete cases only
      if `miss' scalar `chi2' = `chi2_c'
      local fit = `df' > 0 & !`heywood' & !missing(`chi2')
      scalar `p' = cond(`fit', chi2tail(`df', `chi2'), .)
      * RMSEA and its 90% confidence interval (noncentral chi-squared
      * distribution), as calculated by -estat gof- after -sem-
      tempname rmsea rlb rub
      scalar `rmsea' = .
      scalar `rlb' = .
      scalar `rub' = .
      if `fit' {
         scalar `rmsea' = sqrt(max(`chi2' - `df', 0)/(`df'*(`Nfit' - 1)))
         scalar `rlb' = 0
         scalar `rub' = 0
         if chi2(`df', `chi2') > .95 scalar `rlb' = sqrt(npnchi2(`df', ///
             `chi2', .95)/(`df'*(`Nfit' - 1)))
         if chi2(`df', `chi2') > .05 scalar `rub' = sqrt(npnchi2(`df', ///
             `chi2', .05)/(`df'*(`Nfit' - 1)))
         * npnchi2() is missing for very large chi2 (about 10,000): normal
         *   approximation
         local rz = invnormal(.95)
         if missing(`rlb') scalar `rlb' = (sqrt(`chi2' - `df' + 1) - ///
             `rz')/sqrt(`df'*(`Nfit' - 1))
         if missing(`rub') scalar `rub' = (sqrt(`chi2' - `df' + 1) + ///
             `rz')/sqrt(`df'*(`Nfit' - 1))
      }
      * items whose loading contradicts the sign used
      local i = 0
      foreach v of local varlist {
         local ++i
         if `load'[`i',1] < 0 local contra `contra' `v'
      }
      matrix rownames `load' = `varlist'
      matrix colnames `load' = loading
   }

   * --- bootstrap standard errors and limits
   if "`vce'" == "bootstrap" {
      if "`seed'" != "" set seed `seed'
      di _n as text "(bootstrap with `reps' replications ...)"
      mata: _reliabci_boot("`varlist'", "`touse'", "`sg'", "`coef'", "`std'" ///
          != "", ///
                           "`citype'", `level', `reps', "`E'", "bfail", "bdev")
      if `bdev' > .001 {
         di as err "bootstrap: one-factor model could not be reproduced; " ///
             "use {bf:vce(robust)}"
         exit 430
      }
      scalar `se' = `E'[`rows',2]
   }

   * --- confidence intervals; nset: number of lower bounds set to 0
   mata: _reliabci_ci("`E'", "`out'", "`citype'`vce'", `level', `N', "`lb0'" ///
       != "", "nset")
   if `doitem' matrix rownames `out' = `varlist' Scale
   else matrix rownames `out' = Scale
   matrix colnames `out' = `coef' lb ub
   tempname lb ub
   scalar `lb' = `out'[`rows',2]
   scalar `ub' = `out'[`rows',3]

   * --- Spearman-Brown: all coefficients and limits projected to the same
   *     number of items m; x becomes c*x/(1 + (c - 1)*x) with c = m/k (k - 1
   *     items if an item is removed)
   if "`sbrown'" != "" {
      tempname sb
      matrix `sb' = `out'
      forvalues i = 1/`rows' {
         forvalues j = 1/3 {
            tempname x c
            scalar `x' = `out'[`i',`j']
            scalar `c' = `sbrown'/`E'[`i',3]
            matrix `sb'[`i',`j'] = cond(1 + (`c' - 1)*`x' > 0, `c'*`x'/(1 + ///
                (`c' - 1)*`x'), .)
         }
      }
      local sbitems = cond(`sbrown' == 1, "1 item", "`sbrown' items")
   }

   * --- output
   local d = trunc(ln(`N')/ln(10) + 1)
   local d = `d' + ceil(`d'/3)
   local type = cond(inlist("`citype'", "logit", "percentile"), "`citype'", ///
       strproper("`citype'"))
   if "`vce'" != "" local type "`type', `vce'"
   if "`coef'" == "omega" {
      di _n as text "Coefficient omega (one factor, uncorrelated errors, " ///
            cond("`std'" != "", "standardized", "unstandardized") " items)"
      di as text "Number of items in the scale: " as res `k'
      if "`reversed'" != "" di as text "Reversed items: " as res "`reversed'"
      if `fit' {
         di as text "Test of one-factor model: chi2(" as res `df' ///
             as text ") = " ///
            as res %6.2f `chi2' as text ", p = " as res %6.4f `p'
         di as text "RMSEA = " as res %6.4f `rmsea' as text ", 90% CI [" ///
             as res %6.4f `rlb' ///
            as text ", " as res %6.4f `rub' as text "]"
         if `miss' di as text "(test and RMSEA are based on complete " ///
             "cases only, N =" as res %`d'.0fc `Ncomp' as text ")"
         if "`vce'" != "" di as text "(test and RMSEA are not robust: " ///
             "they assume normally distributed items)"
      }
      else if `df' == 0 di as text "(Fit of the one-factor model cannot " ///
          "be tested with three items)"
      else if `miss' di as text "(Test of the one-factor model not available)"
      if "`item'" != "" {   // item table similar to that of -alpha-
         di _n as text _col(14) "{c |}" _col(30) "Item-test" _col(44) ///
             "Item-rest" _col(59) "Factor"
         di as text "Item" _col(14) "{c |}" _col(18) "Obs" _col(22) "Sign" ///
             _col(28) "correlation" ///
               _col(42) "correlation" _col(58) "loading" _col(73) "omega"
         di as text "{hline 13}{c +}{hline 65}"
         local i = 0
         foreach v of local varlist {
            local ++i
            local sign = cond(`sg'[1,`i'] < 0, "-", "+")
            local oi = .
            qui count if `touse' & !missing(`v')
            local Ni = r(N)
            if `doitem' local oi = `E'[`i',1]
            di as text abbrev("`v'", 12) _col(14) "{c |}" as res _col(15) ///
                %6.0f `Ni' ///
                  _col(24) "`sign'" _col(28) %11.4f `IT'[1,`i'] _col(42) ///
                     %11.4f `IR'[1,`i'] ///
                  _col(55) %10.4f `load'[`i',1] _col(68) %10.4f `oi'
         }
         di as text "{hline 13}{c +}{hline 65}"
         di as text "Test scale" _col(14) "{c |}" as res _col(68) %10.4f `est'
         di as text "{hline 13}{c BT}{hline 65}"
         di as text "(correlations and standardized loadings after " ///
             "reversal of items with sign -)"
      }
   }
   if `doitem' {
      di _n as text "Coefficient `coef' and `level'% confidence intervals " ///
          "(`type'):"
      matlist `out', row("Item") format(%7.4f) lin(rowt)
   }
   else {
      di _n as text "`coef' = " as res %6.4f `est' as text ", `level'% CI " ///
          "(`type') [" ///
            as res %6.4f `lb' as text ", " as res %6.4f `ub' ///
            as text "], N =" as res %`d'.0fc `N'
      if "`item'" != "" {
         di _n as text "(`Coef' if item removed requires at least " ///
               cond(`mink' == 4, "four", "three") " items)"
      }
   }
   * cases with missing values; the coefficient of the score is projected to the
   * harmonic mean of the number of valid items (Spearman-Brown)
   if `miss' {
      scalar `est_s' = (`mh'/`k')*`est'/(1 + (`mh'/`k' - 1)*`est')
      if 1 + (`mh'/`k' - 1)*`est' <= 0 scalar `est_s' = .
      di _n as text "Cases with at least " as res `need' as text " of " ///
          as res `k' as text " valid items: N =" ///
         as res %`d'.0fc `N' as text ", complete cases: N =" ///
            as res %`d'.0fc `Ncomp'
      di as text "   `Coef', complete cases only" _col(54) "= " ///
          as res %6.4f `est_c'
      di as text "   `Coef' of the score (" as res %4.2f `mh' ///
          as text " valid items on average)" ///
         _col(54) "= " as res %6.4f `est_s' as text " (approx.)"
   }
   else if `mv' {
      di _n as text "(minvalid: there are no incomplete cases with at " ///
          "least `need' of `k' valid items)"
   }
   else if `N' < `Nany' {
      di _n as text "(" as res `Nany' - `N' as text " of " as res `Nany' ///
          as text " cases with at least one valid item (" ///
         as res %3.1f 100*(`Nany' - `N')/`Nany' as text "%) excluded " ///
            "because of missing values;"
      local hint = cond((`Nany' - `N')/`Nany' > .1, ///
          "consider option {bf:minvalid}, ", "")
      di as text " `hint'see {help reliabci##missing:help reliabci##missing})"
      if "`coef'" == "alpha" {
         di as text "(Stata's {bf:alpha} includes these cases unless its " ///
             "option {bf:casewise} is specified)"
      }
   }
   if "`sbrown'" != "" {
      if `doitem' {
         di _n as text "Projected to `sbitems' (Spearman-Brown), scale " ///
             "and if item removed:"
         matlist `sb', row("Item") format(%7.4f) lin(rowt)
         di as text "(higher than Scale: the average quality of the items " ///
             "is higher without this item)"
      }
      else if `sbrown' == `k' {
         di as text "(sbrown(`sbrown'): the scale has `k' items, thus " ///
             "`coef' is unchanged)"
      }
      else {
         di as text "Projected to `sbitems' (Spearman-Brown): `coef' = " ///
             as res %6.4f `sb'[1,1] ///
            as text ", `level'% CI [" as res %6.4f `sb'[1,2] as text ", " ///
               as res %6.4f `sb'[1,3] as text "]"
      }
   }
   if `nset' > 0 di _n as text "(Negative lower bound set to 0)"
   if "`vce'" == "bootstrap" {
      if `bfail' > 0 di _n as text "(Bootstrap: up to `bfail' of `reps' " ///
          "samples per coefficient could not be used)"
   }
   if "`coef'" == "alpha" {
      local nmis = 0
      forvalues i = 1/`rows' {
         if missing(`E'[`i',1]) local ++nmis
      }
      if `nmis' > 0 di _n as text "(Missing alpha: average interitem " ///
          "covariance or correlation is negative)"
   }
   if "`coef'" == "alpha" & "`reverse'" != "" & "`reversed'" != "" {
      di _n as text "(Reversed items: `reversed'; signs in the table of " ///
          "alpha refer to the items after reversal)"
   }
   if "`contra'" != "" & ("`asis'" == "" | "`reverse'" != "") {
      di _n as text "(Note: factor loading contradicts the sign of the " ///
          "item used in the scale: `contra')"
   }
   if `nhey' > 0 {
      di _n as text "(Missing CI: uniqueness of an item is almost 0 " ///
          "(Heywood case), omega is unreliable)"
   }
   if `nfail' > 0 di _n as text "(Missing omega: one-factor model could " ///
       "not be estimated)"

   * --- graph
   if "`graph'" != "" & `doitem' {
      * plotted values: with sbrown() the projected ones
      tempname gm
      if "`sbrown'" != "" matrix `gm' = `sb'
      else matrix `gm' = `out'
      frame create `results' var est lb ub
      local rownames `varlist' Scale
      local KK = `k' + 2
      forvalues i = 1/`rows' {
         local j = `KK' - `i'
         frame post `results' (`i') (`gm'[`j',1]) (`gm'[`j',2]) (`gm'[`j',3])
         local lab : word `j' of `rownames'
         if `i' > 1 & `: list lab in reversed' local lab "`lab'*"
         local ylab `ylab' `i' "`lab'"    // to be used as y-labels in graph
      }
      * legend: keys of plots 7 (items) and 6 (Scale)
      local note1 "`Coef' if item removed"
      if "`reversed'" != "" local note1 "`note1'; *: item reversed"
      if "`std'" != "" local note1 "`note1'; standardized items"
      local estr = strtrim(string(`gm'[`rows',1], "%9.4f"))
      local lstr = strtrim(string(`gm'[`rows',2], "%9.4f"))
      local ustr = strtrim(string(`gm'[`rows',3], "%9.4f"))
      local nstr = strtrim(string(`N', "%`d'.0fc"))
      local note2 "`Coef' (scale) = `estr', `level'% CI (`type')"
      local note2 "`note2' [`lstr', `ustr']; {it:N} = `nstr'"
      if missing(scalar(`est')) ///
          local note2 "`Coef' (scale) missing (negative); {it:N} = `nstr'"
      local leg `"7 "`note1'" 6 "`note2'""'
      if "`sbrown'" != "" ///
         local leg ///
             `"`leg' - "All values projected to `sbitems' (Spearman-Brown)""'
      if `nset' > 0 local leg `"`leg' - "Negative lower bound set to 0""'
      local xtit "Coefficient `coef' with `level'% CI"

      * default title, unless title() is specified; title("") removes it
      local gropts `"`options'"'
      local 0 `", `options'"'
      syntax [, TItle(string asis) *]
      if `"`title'"' == "" {
         local gtitle "Coefficient `coef' and effect of item removal"
         local gropts `"title("`gtitle'", size(medium)) `gropts'"'
      }

      * first observation (var==1) = Scale, all others = estimate if item
      *   removed
      local top = `k' + 1.5
      frame `results' {
         * CI of Scale
         qui gen double bandx  = cond(_n==1, lb[1], ub[1]) in 1/2
         qui gen double bandlo = 0.5 in 1/2
         qui gen double bandhi = `top' in 1/2
         * estimate of Scale
         qui gen double linex  = est[1] in 1/2
         qui gen double liney  = cond(_n==1, 0.5, `top') in 1/2
      }
      * plots 6 and 7 are single points: connected draws no line in the graph
      * but shows line and marker in the legend
      frame `results': twoway ///
            rarea bandlo bandhi bandx in 1/2, color("`bcolor'") ///
               lwidth(none) || ///
            line liney linex in 1/2, lcolor("`scolor'") lpattern(dash) || ///
            scatter var est if var > 1, msymbol(O) mcolor("`icolor'") || ///
            rcap lb ub var if var > 1, hor lcolor("`icolor'") || ///
            rcap lb ub var if var == 1, hor lcolor("`scolor'") ///
               lwidth(medthick) || ///
            connected var est if var == 1, msymbol(D) mcolor("`scolor'") ///
               msize(medium) lcolor("`scolor'") lwidth(medthick) || ///
            connected var est if var == 2, msymbol(O) mcolor("`icolor'") ///
               lcolor("`icolor'") ||, ///
            ylab(`ylab') yscale(range(0.5 `top')) ytitle("") ///
            xtitle("`xtit'") ///
            legend(on order(`leg') cols(1) position(7) size(small) ///
               symxsize(8) region(lstyle(none) fcolor(none))) `gropts'
      frame drop `results'
   }

   * --- option meta(): one row
   if `"`meta'"' != "" {
      _reliabci_metaopt `meta'
      local mfile  `"`r(file)'"'
      local mmode  "`r(mode)'"
      local mlabel `"`r(label)'"'
      if `"`mlabel'"' == "" ///
          local mlabel "`: word 1 of `varlist''-`: word `k' of `varlist''"
      local m_sb = .
      if "`sbrown'" != "" local m_sb = `sbrown'
      tempname mrow mf
      if "`sbrown'" != "" matrix `mrow' = `sb'[`rows',1..3]
      else matrix `mrow' = (scalar(`est'), scalar(`lb'), scalar(`ub'))
      local mrmsea = .
      if "`coef'" == "omega" local mrmsea = `rmsea'
      frame create `mf' str244 study double(est lb ub N k_items rmsea)
      frame post `mf' (`"`mlabel'"') (`mrow'[1,1]) (`mrow'[1,2]) ///
          (`mrow'[1,3]) (`N') (`k') (`mrmsea')
      _reliabci_metasave `mf' `coef' `level' `vcename' `m_sb' `mmode' ///
          `"`mfile'"'
      frame drop `mf'
   }

   * --- returned results
   if "`sbrown'" != "" {
      return scalar ub_sb = `sb'[`rows',3]
      return scalar lb_sb = `sb'[`rows',2]
      return scalar sb    = `sb'[`rows',1]
      return scalar m_sb  = `sbrown'
      if `doitem' {
         matrix `sb' = `sb'[1..`k',1..3]'
         return matrix `Coef'_sb = `sb'
      }
   }
   if `doitem' {
      if "`coef'" == "alpha" {
         if "`std'" == "" return matrix MeanInterItemCov = `MI'
         else return matrix MeanInterItemCorr = `MI'
         return matrix ItemRestCorr = `IR'
         return matrix ItemTestCorr = `IT'
      }
      matrix `out' = `out'[1..`k',1..3]'
      return matrix `Coef' = `out'
   }
   if "`coef'" == "omega" {
      if "`item'" != "" {
         return matrix ItemRestCorr = `IR'
         return matrix ItemTestCorr = `IT'
      }
      return matrix Loadings = `load'
      return scalar heywood = `heywood'
      return scalar ub90_rmsea = `rub'
      return scalar lb90_rmsea = `rlb'
      return scalar rmsea = `rmsea'
      return scalar p = `p'
      return scalar df = `df'
      return scalar chi2 = `chi2'
      return scalar se = `se'
   }
   else {
      if "`vce'" != "" return scalar se = `se'
      if "`std'" == "" return scalar cov = `rho'
      else return scalar rho = `rho'
   }
   return local reversed "`reversed'"
   if "`vce'" == "bootstrap" return scalar reps = `reps'
   return local vce "`vcename'"
   return local citype "`citype'"
   return local coef "`coef'"
   if `mv' return scalar minvalid = `need'
   if `miss' {
      return scalar `coef'_score    = `est_s'
      return scalar `coef'_complete = `est_c'
      return scalar m_valid = `mh'
   }
   return scalar N_any = `Nany'
   return scalar N_complete = `Ncomp'
   return scalar N = `N'
   return scalar k = `k'
   return scalar level = `level'
   return scalar ub = `ub'
   return scalar lb = `lb'
   return scalar `coef' = `est'
end


* parse option minvalid(): # or fraction[, #]
program define _reliabci_minvalid, rclass
   version 16
   gettoken a b : 0, parse(",")
   gettoken comma b : b, parse(",")
   local a = strtrim("`a'")
   local b = strtrim("`b'")
   local ok = regexm("`a'", "^[0-9]*[.]?[0-9]*(/[0-9]+)?$") & "`a'" != ""
   if `ok' {
      capture local x = `a'
      if _rc local ok = 0
      else if missing(`x') local ok = 0
   }
   if `ok' {
      if `x' <= 0 local ok = 0
      else if `x' >= 1 & (`x' != int(`x') | "`b'" != "") local ok = 0
   }
   if `ok' & "`b'" != "" {
      capture confirm integer number `b'
      if _rc local ok = 0
      else if `b' < 1 local ok = 0
   }
   if !`ok' {
      di as err "invalid option {bf:minvalid()}: specify the number of " ///
          "valid items, e.g., {bf:minvalid(6)},"
      di as err "or a fraction (less than 1) and the minimum number, " ///
          "e.g., {bf:minvalid(2/3, 3)}"
      exit 198
   }
   if `x' < 1 {
      return scalar frac = `x'
      return scalar min  = cond("`b'" == "", 3, real("`b'"))
   }
   else {
      return scalar frac = .
      return scalar min  = `x'
   }
end


* results for groups: calls reliabci for each group; the results of all groups
* are displayed in one table (at the end if item or graph is specified) and,
* optionally, in one graph
program define _reliabci_by, rclass
   version 16
   gettoken byvars 0 : 0, parse(":")
   gettoken colon  0 : 0, parse(":")
   local byvars = strtrim("`byvars'")
   syntax [varlist(numeric default=none)] [if] [in] [, MATrix(string) Item ///
           Graph ///
           NAME(string asis) SUBtitle(string asis) ICOLor(string) ///
           BYGraph BYGraph2(string asis) META(string asis) REVerse(string) *]

   if "`reverse'" != "" local options `"`options' reverse(`reverse')"'
   if `"`matrix'"' != "" {
      di as err "{bf:by} not allowed with option {bf:matrix()}"
      exit 190
   }
   if `"`meta'"' != "" {
      _reliabci_metaopt `meta'
      local mfile  `"`r(file)'"'
      local mmode  "`r(mode)'"
      local mlabel `"`r(label)'"'
      if `"`mlabel'"' != "" local mlabel `"`mlabel': "'
      if strpos(`" `options' "', " lb0 ") {
         di as err "option {bf:lb0} not allowed with {bf:meta()}"
         exit 198
      }
   }
   marksample touse, novarlist
   tempvar grp
   tempname T P gf mf
   qui egen `grp' = group(`byvars') if `touse', missing
   qui sum `grp', meanonly
   if r(N) == 0 error 2000
   local G = r(max)
   local verbose = "`item'`graph'" != ""

   * graph of all groups: with bygraph, and in addition to the graphs of each
   *   group
   local dobyg = "`bygraph'`graph'" != "" | `"`bygraph2'"' != ""
   local gcolor "`icolor'"
   if "`icolor'" != "" local options `"`options' icolor(`icolor')"'

   * graphs: numbered names
   if "`graph'" != "" {
      gettoken gname grest : name, parse(",")
      local gname = strtrim("`gname'")
      if "`gname'" == "" {
         local gname "reliabci"
         local grest ", replace"
      }
   }
   else {
      local gname "reliabci"
      local grest ", replace"
      * passed on in order to be rejected by reliabci
      if `"`name'"' != "" local options `"`options' name(`name')"'
      if `"`subtitle'"' != "" local options `"`options' subtitle(`subtitle')"'
   }

   matrix `P' = J(`G', 3, .)      // projected coefficient, lb, ub
   * coefficient, lb, ub, N, p and RMSEA (one factor), projected
   matrix `T' = J(`G', 7, .)
   local nok = 0
   local m_sb = .
   * 1: fit of the one-factor model can be tested in at least one group
   local showfit = 0
   * 1: projected coefficients differ in at least one group
   local showsb = 0
   local nhey = 0
   * 1: test of the model is based on complete cases only
   local fitcomp = 0
   local need = .
   * cases used, complete cases, and cases with at least one valid item
   local Nsum = 0
   local Ncsum = 0
   local Nasum = 0
   local maxex = 0
   local width = 12
   forvalues g = 1/`G' {
      * values of the by-variables, using value labels
      local txt
      local short
      foreach v of local byvars {
         qui levelsof `v' if `grp' == `g', local(value) clean missing
         capture confirm numeric variable `v'
         if !_rc local value : label (`v') `value'
         if `"`txt'"' != "" {
            local txt `"`txt', "'
            local short `"`short', "'
         }
         local txt `"`txt'`v' = `value'"'
         local short `"`short'`value'"'
      }
      * for the table and the graph
      local lab`g' = usubstr(`"`short'"', 1, 32)
      local full`g' `"`short'"'
      local width = max(`width', ustrlen(`"`lab`g''"'))

      local gopt
      if "`graph'" != "" {
         local st `"`subtitle'"'
         if `"`st'"' == "" local st `"`"`txt'"', size(medsmall)"'
         local gopt `"graph subtitle(`st') name(`gname'`g'`grest')"'
      }
      if `verbose' {
         di _n as text "{hline}"
         di as text `"-> `txt'"'
         capture noisily reliabci `varlist' if `grp' == `g', `item' `gopt' ///
             `options'
      }
      else capture reliabci `varlist' if `grp' == `g', `options'
      local rc = _rc
      if `rc' == 0 {
         local ++nok
         local coef "`r(coef)'"
         matrix `T'[`g',1] = r(`coef')
         matrix `T'[`g',2] = r(lb)
         matrix `T'[`g',3] = r(ub)
         matrix `T'[`g',4] = r(N)
         if "`coef'" == "omega" {
            matrix `T'[`g',5] = r(p)
            matrix `T'[`g',6] = r(rmsea)
            if r(df) > 0 local showfit = 1
            if r(df) > 0 & r(N_complete) < r(N) local fitcomp = 1
            local nhey = `nhey' + r(heywood)
         }
         if !missing(r(m_sb)) {
            local m_sb = r(m_sb)
            if r(m_sb) != r(k) local showsb = 1
            matrix `T'[`g',7] = r(sb)
            matrix `P'[`g',1] = r(sb)
            matrix `P'[`g',2] = r(lb_sb)
            matrix `P'[`g',3] = r(ub_sb)
         }
         local k`g' = r(k)
         if !missing(r(minvalid)) local need = r(minvalid)
         local Nsum = `Nsum' + r(N)
         local Ncsum = `Ncsum' + r(N_complete)
         local Nasum = `Nasum' + r(N_any)
         local maxex = max(`maxex', 100*(r(N_any) - r(N))/r(N_any))
         if `"`meta'"' != "" & !inlist("`r(citype)'", "logit", "bonett") {
            di as err "{bf:meta()} requires the default type of " ///
                "confidence interval (logit or bonett)"
            exit 198
         }
         local rev`g' "`r(reversed)'"
         local citype "`r(citype)'"
         local vce "`r(vce)'"
         local level = r(level)
         if `g' == `G' return add            // results of the last group
      }
      else if inlist(`rc', 102, 430, 498, 2000, 2001) {
         local failed `failed' `g'           // group cannot be analyzed
         local rc`g' = `rc'
      }
      else {
         * error message
         if !`verbose' reliabci `varlist' if `grp' == `g', `options'
         exit `rc'
      }
   }
   * show the error message of the first group
   if `nok' == 0 {
      if !`verbose' reliabci `varlist' if `grp' == 1, `options'
      exit `rc1'
   }

   * --- table of all groups
   if `verbose' di _n as text "{hline}"
   local type = cond(inlist("`citype'", "logit", "percentile"), "`citype'", ///
       strproper("`citype'"))
   if "`vce'" != "normal" local type "`type', `vce'"
   local c0 = `width' + 2
   local line = cond(`showfit', 62, 42)
   local csb  = `c0' + cond(`showfit', 64, 44)
   if `showsb' local line = `line' + 10
   di _n as text "Coefficient `coef' and `level'% confidence intervals " ///
       "(`type') by `byvars':" _n
   di as text "Group" _col(`c0') "{c |}" _col(`=`c0'+6') %6s "`coef'" ///
       _col(`=`c0'+16') %6s "lb" _col(`=`c0'+26') %6s "ub" ///
       _col(`=`c0'+34') %8s "N" _continue
   if `showfit' {
      di as text _col(`=`c0'+46') %6s "p" _col(`=`c0'+56') %6s "RMSEA" _continue
   }
   if `showsb' di as text _col(`=`csb'+2') %6s "SB(`m_sb')" _continue
   di
   di as text "{hline `=`c0'-1'}{c +}{hline `line'}"
   forvalues g = 1/`G' {
      di as text `"`lab`g''"' _col(`c0') "{c |}" as res _col(`=`c0'+4') ///
          %8.4f `T'[`g',1] _col(`=`c0'+14') %8.4f `T'[`g',2] ///
          _col(`=`c0'+24') %8.4f `T'[`g',3] ///
          _col(`=`c0'+34') %8.0f `T'[`g',4] _continue
      if `showfit' {
         di as res _col(`=`c0'+44') %8.4f `T'[`g',5] _col(`=`c0'+54') ///
             %8.4f `T'[`g',6] _continue
      }
      if `showsb' di as res _col(`csb') %8.4f `T'[`g',7] _continue
      di
   }
   di as text "{hline `=`c0'-1'}{c BT}{hline `line'}"
   if `showfit' di as text "(p and RMSEA: test and fit of the one-factor " ///
       "model, assuming normally distributed items)"
   else if "`coef'" == "omega" di as text "(Fit of the one-factor model " ///
       "cannot be tested with three items)"
   if `fitcomp' di as text "(p and RMSEA are based on complete cases only)"
   if `need' < . {
      di as text "(minvalid: " as res `Nsum' - `Ncsum' as text " of " ///
          as res `Nsum' ///
         as text " cases used have missing values)"
   }
   else if `Nsum' < `Nasum' {
      local hint = cond(`maxex' > 10, "consider option {bf:minvalid}, ", "")
      di as text "(" as res `Nasum' - `Nsum' as text " of " as res `Nasum' ///
         as text " cases with at least one valid item (" ///
            as res %3.1f 100*(`Nasum' - `Nsum')/`Nasum' ///
         as text "%) excluded because of missing values;"
      di as text " per group up to " as res %3.1f `maxex' ///
          as text "%; `hint'" ///
          "see {help reliabci##missing:help reliabci##missing})"
      if "`coef'" == "alpha" {
         di as text "(Stata's {bf:alpha} includes these cases unless its " ///
             "option {bf:casewise} is specified)"
      }
   }
   if `m_sb' < . & !`showsb' {
      di as text "(sbrown(`m_sb'): the scale has `m_sb' items, thus " ///
          "`coef' is unchanged)"
   }
   if `showsb' di as text "(SB(`m_sb'): `coef' projected to `m_sb' " ///
       "item(s), Spearman-Brown)"
   if `nhey' > 0 {
      di as text "(Missing CI: uniqueness of an item is almost 0 (Heywood " ///
          "case), omega is unreliable)"
   }

   * groups that could not be analyzed, and different signs of the items
   foreach g of local failed {
      local why = cond(`rc`g'' == 2000, "no valid cases", cond(`rc`g'' ///
          == 2001, "too few cases", ///
                  cond(`rc`g'' == 102, "too few items with variance", ///
                     "coefficient could not be determined")))
      di as text `"(`lab`g'': `why')"'
   }
   local differ = 0
   forvalues g = 1/`G' {
      if `: list g in failed' continue
      if "`first'" == "" {
         local first = `g'
         local revfirst "`rev`g''"
      }
      else if !`: list rev`g' === revfirst' local differ = 1
   }
   if `differ' & "`reverse'" == "" {
      di _n as text "(Note: the reversed items differ between the groups, " ///
          "thus their scores are not comparable:"
      forvalues g = 1/`G' {
         if `: list g in failed' continue
         di as text `"   `lab`g'': "' as res cond("`rev`g''" == "", "none", ///
             "`rev`g''")
      }
      di as text " specify the items to be reversed with option " ///
          "{bf:reverse()}, or use {bf:asis})"
   }

   * --- option meta(): one row per group
   if `"`meta'"' != "" {
      frame create `mf' str244 study double(est lb ub N k_items rmsea)
      local gm = cond(`m_sb' < ., "`P'", "`T'")
      forvalues g = 1/`G' {
         if `: list g in failed' continue
         frame post `mf' (`"`mlabel'`full`g''"') (`gm'[`g',1]) (`gm'[`g',2]) ///
             (`gm'[`g',3]) ///
                         (`T'[`g',4]) (`k`g'') (`T'[`g',6])
      }
      _reliabci_metasave `mf' `coef' `level' `vce' `m_sb' `mmode' `"`mfile'"'
      frame drop `mf'
   }

   * --- graph of all groups; labels are passed in a frame, as they may contain
   *   any characters
   if `dobyg' {
      frame create `gf' str244 lab double(est lb ub)
      local gm = cond(`showsb', "`P'", "`T'")
      forvalues g = 1/`G' {
         if missing(`gm'[`g',1]) continue
         frame post `gf' (`"`lab`g''"') (`gm'[`g',1]) (`gm'[`g',2]) ///
             (`gm'[`g',3])
      }
      local pnote = cond(`showsb', ///
          "Projected to `m_sb' item(s) (Spearman-Brown)", "")
      local gtype = cond(inlist("`citype'", "logit", "percentile"), ///
          "`citype'", strproper("`citype'"))
      if "`vce'" != "normal" local gtype "`gtype', `vce'"
      _reliabci_bygraph `gf' "`coef'" "`byvars'" "`level'" "`gtype'" ///
          "`pnote'" "`gcolor'" ///
                        `"`gname'_groups`grest'"' : `bygraph2'
      frame drop `gf'
   }

   forvalues g = 1/`G' {
      local rnames `rnames' group`g'
   }
   matrix rownames `T' = `rnames'
   matrix colnames `T' = `coef' lb ub N p rmsea sb
   local last = cond("`coef'" == "alpha", 4, 6)
   if `m_sb' < . & "`coef'" == "alpha" matrix `T' = (`T'[1..`G', 1..4], ///
       `T'[1..`G', 7..7])
   else if `m_sb' >= . matrix `T' = `T'[1..`G', 1..`last']
   return matrix table = `T'
   return local byvars "`byvars'"
   forvalues g = 1/`G' {
      return local group`g' `"`full`g''"'
   }
end


* parse and check option meta(filename, replace|append [label(text)])
program define _reliabci_metaopt, rclass
   version 16
   gettoken file 0 : 0, parse(",")
   local file = strtrim(`"`file'"')
   if `"`file'"' == "" | `"`file'"' == "," {
      di as err "{bf:meta()}: filename required, e.g., " ///
          "{bf:meta(myfile, replace)}"
      exit 198
   }
   capture syntax [, REPLACE APPEND Label(string)]
   if _rc | ("`replace'" != "") + ("`append'" != "") != 1 {
      di as err "{bf:meta()}: specify either {bf:replace} or {bf:append}, " ///
          "e.g., {bf:meta(myfile, replace)};"
      di as err "{bf:label("}{it:text}{bf:")} is optional"
      exit 198
   }
   if lower(substr(`"`file'"', -4, .)) != ".dta" local file `"`file'.dta"'
   if "`append'" != "" confirm file `"`file'"'
   return local label `"`label'"'
   return local mode  "`replace'`append'"
   return local file  `"`file'"'
end


* save the results in frame fr in a data set that is ready for -meta-:
* omega: es = logit(omega); alpha: es = ln(1 - alpha); se is derived from the
*   confidence interval
program define _reliabci_metasave
   version 16
   args fr coef level vce m_sb mode file
   local z = invnormal(0.5 + `level'/200)
   local Coef = strproper("`coef'")
   if "`coef'" == "omega" {
      local scale "logit(omega)"
      local back  "Omega: invlogit"
   }
   else {
      local scale "ln(1 - alpha)"
      local back  "Alpha: efficacy"
   }
   frame `fr' {
      if "`coef'" == "omega" {
         qui gen double es = logit(est)
         qui gen double se = (logit(ub) - logit(lb))/(2*`z')
      }
      else {
         qui gen double es = ln(1 - est)
         qui gen double se = (ln(1 - lb) - ln(1 - ub))/(2*`z')
      }
      local nall = _N
      qui drop if missing(es, se) | se <= 0
      local nnew = _N
      if `nnew' == 0 {
         di as err "{bf:meta()}: no valid results to save"
         exit 2000
      }
      qui gen int run = .
      qui gen double sb_items = `m_sb'
      qui gen str9 vce = "`vce'"
      if "`mode'" == "append" {
         tempfile new
         qui save "`new'"
         qui use `"`file'"', clear
         local old : char _dta[reliabci_coef]
         if "`old'" == "" {
            di ///
                as err `"{bf:meta()}: `file' has not been created by "' ///
                "{bf:reliabci}"
            exit 198
         }
         if "`old'" != "`coef'" {
            di ///
                as err `"{bf:meta()}: `file' contains results of "' ///
                "coefficient `old', not `coef'"
            exit 198
         }
         qui count if sb_items != `m_sb'
         if r(N) > 0 {
            di ///
                as err `"{bf:meta()}: the results in `file' refer to a "' ///
                "different number of items; " ///
                      "use the same option {bf:sbrown()}"
            exit 198
         }
         capture meta clear
         qui append using "`new'"
      }
      qui sum run, meanonly
      qui replace run = cond(r(N) == 0, 1, r(max) + 1) if missing(run)

      label variable study    "study or group"
      label variable est      "coefficient `coef'"
      label variable lb       "lower bound of the confidence interval"
      label variable ub       "upper bound of the confidence interval"
      label variable N        "number of cases"
      label variable k_items  "number of items in the scale"
      label variable rmsea    "RMSEA of the one-factor model"
      label variable es       "effect size: `scale'"
      label variable se       "standard error of es"
      label variable run      "number of the call of reliabci"
      label variable sb_items ///
          "projected to this number of items (Spearman-Brown)"
      label variable vce      "type of standard error"
      format est lb ub rmsea es se %8.4f
      format N %9.0fc
      label data "reliabci: coefficient `coef', data for meta-analysis"
      char _dta[reliabci_coef] "`coef'"
      qui compress
      capture meta set es se, studylabel(study) studysize(N) random(reml) ///
          eslabel("`scale'")
      if _rc & _N > 1 {
         meta set es se, studylabel(study) studysize(N) random(reml) ///
             eslabel("`scale'")
         exit _rc
      }
      local ntot = _N
      qui tab k_items
      local kdiff = r(r) > 1
      qui save `"`file'"', replace
   }
   di _n as text "(meta: " as res `nnew' as text " result(s) saved in " ///
       as res `"`file'"' ///
      as text ", which now contains " as res `ntot' as text ")"
   if `nnew' < `nall' di as text "(" `nall' - `nnew' " result(s) without " ///
       "confidence interval not saved)"
   if `kdiff' & `m_sb' >= . {
      di as text "(Note: the number of items differs; use option " ///
          "{bf:sbrown()} to obtain comparable coefficients)"
   }
   di as text "The data in memory are unchanged. Meta-analysis:"
   di as text "   . preserve"
   di as text `"   . use "`file'", clear"'
   di as text "   . meta summarize, transform(`back') predinterval"
   di as text "   . meta forestplot, transform(`back') predinterval"
   di as text "   . restore"
end


* graph with the coefficients and confidence intervals of all groups; the first
*   group is on top
program define _reliabci_bygraph
   version 16
   gettoken fr     0 : 0
   gettoken coef   0 : 0
   gettoken byvars 0 : 0
   gettoken level  0 : 0
   gettoken gtype  0 : 0
   gettoken pnote  0 : 0
   gettoken gcolor 0 : 0
   gettoken gname  0 : 0
   gettoken colon  0 : 0
   local 0 `", `0'"'
   syntax [, ICOLor(string) TItle(string asis) NAME(string asis) SORT ///
       SORT2(string) *]
   * sort: smallest coefficient at the top; sort(descending): largest
   *   coefficient at the top
   local sort2 = strtrim("`sort2'")
   if "`sort2'" == "" & "`sort'" != "" local sort2 "ascending"
   if "`sort2'" != "" {
      local l = strlen("`sort2'")
      if "`sort2'" == substr("ascending", 1, max(3, `l')) ///
          local sort2 "ascending"
      else if "`sort2'" == substr("descending", 1, max(4, `l')) ///
          local sort2 "descending"
      else {
         di as err "invalid suboption {bf:sort(`sort2')} of " ///
             "{bf:bygraph()}: specify {bf:sort} or {bf:sort(descending)}"
         exit 198
      }
   }
   if "`icolor'" == "" local icolor "`gcolor'"
   if "`icolor'" == "" local icolor "navy"
   if `"`name'"' == "" local name `"`gname'"'
   local Coef = strproper("`coef'")
   if `"`title'"' == "" ///
       local title `""Coefficient `coef' by `byvars'", size(medium)"'
   if "`pnote'" != "" local pnote note("`pnote'", size(small))

   frame `fr' {
      local G = _N
      if "`sort2'" != "" {
         qui gen double order = cond("`sort2'" == "ascending", est, -est)
         sort order, stable
      }
      qui gen y = `G' + 1 - _n
      forvalues i = 1/`G' {
         local pos = y[`i']
         local lab = lab[`i']
         local ylab `"`ylab' `pos' `"`lab'"'"'
      }
   }
   local size = cond(`G' > 30, "vsmall", cond(`G' > 12, "small", "medsmall"))
   frame `fr': twoway ///
         rcap lb ub y, hor lcolor("`icolor'") || ///
         scatter y est, msymbol(O) mcolor("`icolor'") ||, ///
         ylabel(`ylab', angle(horizontal) labsize(`size')) yscale(range(0.5 ///
            `=`G'+0.5')) ytitle("") ///
         xtitle("Coefficient `coef' with `level'% CI (`gtype')") ///
         legend(off) title(`title') `pnote' name(`name') `options'
end


* parse the contents of option vce()
program define _reliabci_vce, rclass
   version 16
   syntax anything(name=vcetype) [, Reps(integer 2000) SEED(string)]
   local len = strlen("`vcetype'")
   if "`vcetype'" == substr("robust", 1, `len') local vce "robust"
   else if "`vcetype'" == substr("normal", 1, `len') local vce "normal"
   else if `len' >= 4 & "`vcetype'" == substr("bootstrap", 1, `len') ///
       local vce "bootstrap"
   else {
      di as err "invalid {bf:vce()} option; {bf:robust}, {bf:normal}, or " ///
          "{bf:bootstrap} required"
      exit 198
   }
   if "`vce'" != "bootstrap" & (`reps' != 2000 | "`seed'" != "") {
      di as err "{bf:reps()} and {bf:seed()} only allowed with " ///
          "{bf:vce(bootstrap)}"
      exit 198
   }
   if `reps' < 50 {
      di as err "{bf:reps()} must be at least 50"
      exit 198
   }
   return local vce "`vce'"
   return scalar reps = `reps'
   return local seed "`seed'"
end


* omega and its standard error of one scale; R: correlation matrix (items
* already reversed), sd: standard deviations, drop: position of the item removed
* (0 = none); for robust standard errors also vars: all items, touse: sample,
* sg: signs of items
program define _reliabci_omega, rclass
   version 16
   args R sd N drop std vars touse sg

   tempname R1 sd1 L P L1 om se chi2 grad minpsi
   mata: _reliabci_sub("`R'", "`sd'", `drop', "`R1'", "`sd1'")
   mata: _reliabci_fit("`R1'", "`L'", "`P'", "fail")
   if !`fail' {
      mata: _reliabci_omegacalc("`L'", "`P'", "`R1'", "`sd1'", `N', "`std'" ///
          != "", ///
                                "`L1'", "`om'", "`se'", "`chi2'", "`grad'", ///
                                   "`minpsi'")
      if scalar(`grad') >= . | scalar(`grad') > .01 local fail = 1
   }
   if `fail' {
      return scalar omega = .
      return scalar se = .
      return scalar chi2 = .
      return scalar heywood = 0
      return scalar fail = 1
      exit
   }
   * no standard error if a uniqueness is (nearly) 0
   local heywood = scalar(`minpsi') < .005
   if "`vars'" != "" & !`heywood' {
      mata: _reliabci_rse("`vars'", "`touse'", "`sg'", `drop', "`std'" ///
          != "", "`L1'", "`P'", "`se'")
   }
   if `heywood' scalar `se' = .
   return matrix L = `L1'
   return scalar omega = `om'
   return scalar se = `se'
   return scalar chi2 = `chi2'
   return scalar heywood = `heywood'
   return scalar fail = 0
end


version 16
mata:

// correlation matrix with reversed items and standard deviations
void _reliabci_prep(string scalar Cname, string scalar sname,
                    string scalar o_R, string scalar o_sd)
{
   real matrix    C, R
   real colvector sd
   real rowvector s

   C  = st_matrix(Cname)
   s  = st_matrix(sname)
   sd = sqrt(diagonal(C))
   R  = (C :/ (sd*sd')) :* (s'*s)
   R  = (R + R')/2
   _diag(R, 1)
   st_matrix(o_R, R)
   st_matrix(o_sd, sd)
}

// remove item number drop (0 = none)
void _reliabci_sub(string scalar Rname, string scalar sname, real scalar drop,
                   string scalar o_R, string scalar o_sd)
{
   real matrix    R
   real colvector sd, keep

   R    = st_matrix(Rname)
   sd   = st_matrix(sname)
   keep = J(rows(R), 1, 1)
   if (drop > 0) keep[drop] = 0
   R    = select(select(R, keep), keep')
   sd   = select(sd, keep)
   st_matrix(o_R, R)
   st_matrix(o_sd, sd)
}

// omega and its standard error (delta method, expected information matrix)
void _reliabci_omegacalc(string scalar Lname, string scalar Pname,
                         string scalar Rname, string scalar sname,
                         real scalar n, real scalar std,
                         string scalar o_L, string scalar o_om,
                         string scalar o_se, string scalar o_chi2,
                         string scalar o_grad, string scalar o_min)
{
   real matrix    L, P, R, I, G, H, B
   real colvector l, t, sd, v, g, gA, gB
   real scalar    k, c, s, T, d

   L = st_matrix(Lname)
   P = st_matrix(Pname)
   R = st_matrix(Rname)
   l = L[., 1]
   t = (rows(P) == cols(P) ? diagonal(P) : colshape(P, 1))
   k = rows(l)
   if (sum(l) < 0) l = -l
   st_matrix(o_L, l)

   // model fit and first-order conditions, on the correlation metric
   I = invsym(l*l' + diag(t))
   G = I - I*R*I
   st_numscalar(o_grad, max(abs(G*l) \ abs(diagonal(G) :* t)))
   st_numscalar(o_chi2, n*(ln(det(l*l' + diag(t))) + trace(R*I) - ln(det(R)) - k))
   st_numscalar(o_min, min(t))

   // unstandardized items: weights sd; the information matrix stays in the
   // correlation metric, which is numerically stable for items on any scale
   sd = J(k, 1, 1)
   if (!std) sd = st_matrix(sname)
   sd = sd/max(sd)
   s  = sum(l :* sd)
   T  = sum(t :* sd:^2)
   d = (s^2 + T)^2
   st_numscalar(o_om, s^2/(s^2 + T))

   // delta method: gradient g, information matrix H
   v = I*l
   c = (l'*v)
   B = I :* v'
   H = n*((v*v' + c*I, B) \ (B', 0.5*(I :* I)))
   gA = J(k, 1, 2*s*T/d)
   gB = J(k, 1, -s^2/d)
   // standardized items: loadings and uniquenesses depend on estimated variances
   if (std) g = (gA :* t - 2*(gB :* l :* t) \ -0.5*(gA :* l) + gB :* l:^2)
   else     g = (gA :* sd \ gB :* sd:^2)
   st_numscalar(o_se, sqrt(g'*invsym(H)*g))
}

// data with missing values: numbers of cases N, covariances C (all cases with
// valid values of both items), and correlations Rp based on the standard
// deviations of the same cases
void _reliabci_cp(real matrix X, real matrix N, real matrix C, real matrix Rp)
{
   real matrix M, X0, Sx, V

   M  = (X :< .)
   X0 = editmissing(X, 0)
   N  = cross(M, M)
   Sx = cross(X0, M)
   C  = (cross(X0, X0) - Sx :* Sx' :/ N) :/ (N :- 1)
   V  = (cross(X0:^2, M) - Sx:^2 :/ N) :/ (N :- 1)
   Rp = C :/ sqrt(V :* V')
}

// items centered at the means of their valid values
real matrix _reliabci_center(real matrix X)
{
   return(X :- colsum(X) :/ colnonmissing(X))
}

// covariance matrix for data with missing values and smallest number of cases
// of all pairs
void _reliabci_pairs(string scalar vars, string scalar touse, string scalar o_C,
                     string scalar o_nmin)
{
   real matrix X, N, C, Rp

   X = _reliabci_center(st_data(., tokens(vars), touse))
   N = C = Rp = .
   _reliabci_cp(X, N, C, Rp)
   st_matrix(o_C, (C + C')/2)
   st_local(o_nmin, strofreal(min(N), "%18.0g"))
}

// alpha for data with missing values, calculated like -alpha- without option
// casewise: the averages of variances and covariances (correlations) are
// weighted by the numbers of cases
real scalar _reliabci_alphaw(real matrix N, real matrix C, real matrix Rp,
                             real scalar std)
{
   real matrix W
   real scalar k, c, v

   k = rows(N)
   W = N
   _diag(W, 0)
   if (std) {
      c = sum(W :* editmissing(Rp, 0))/sum(W)
      v = 1
   }
   else {
      c = sum(W :* C)/sum(W)
      v = sum(diagonal(N) :* diagonal(C))/trace(N)
   }
   return(k*c/(v + (k - 1)*c))
}

// robust standard errors for data with missing values: as _reliabci_rse(), but
// based on the influence function of the covariance of each pair of items
void _reliabci_rsemis(real matrix X0, real scalar std, string scalar Lname,
                      string scalar Pname, string scalar o_se)
{
   real matrix    X, M, N, C, Rp, P, I, B, H
   real rowvector sd
   real colvector l, t, v, g, gA, gB, u, uv, b, x, y, wt, w, K
   real scalar    n, k, i, j, c, s, T, d, r, sw, mc, mv

   n = rows(X0)
   k = cols(X0)
   X = _reliabci_center(X0)
   N = C = Rp = .
   _reliabci_cp(X, N, C, Rp)
   sd = sqrt(diagonal(C))'
   M  = (X :< .)
   u  = J(n, 1, 0)

   // alpha: averages mc and mv, weighted by the numbers of cases
   if (Lname == "") {
      N  = N/n
      sw = (sum(N) - trace(N))/2
      mc = 0
      for (i=1; i<k; i++) {
         for (j=i+1; j<=k; j++) mc = mc + N[i,j]*(std ? Rp[i,j] : C[i,j])/sw
      }
      mv = (std ? 1 : sum(diagonal(N) :* diagonal(C))/trace(N))
      for (i=1; i<k; i++) {
         for (j=i+1; j<=k; j++) {
            b = M[., i] :* M[., j]
            x = b :* editmissing(X[., i], 0)
            y = b :* editmissing(X[., j], 0)
            x = x - b*(sum(x)/sum(b))
            y = y - b*(sum(y)/sum(b))
            if (std) {
               x = x/sqrt(sum(x:^2)/sum(b))
               y = y/sqrt(sum(y:^2)/sum(b))
               r = Rp[i,j]
               u = u + (x :* y - (r/2)*(x:^2 + y:^2) + b*(r - mc))/sw
            }
            else u = u + (x :* y - b*mc)/sw
         }
      }
      uv = J(n, 1, 0)
      if (!std) uv = (rowsum(editmissing(X, 0):^2) - rowsum(M)*mv)/trace(N)
      u = k*(mv*u - mc*uv)/(mv + (k - 1)*mc)^2
      st_numscalar(o_se, sqrt(sum(u:^2))/n*sqrt(n/(n - 1)))
      return
   }

   l = st_matrix(Lname)
   P = st_matrix(Pname)
   t = (rows(P) == cols(P) ? diagonal(P) : colshape(P, 1))
   wt = J(k, 1, 1)
   if (!std) wt = sd'/max(sd)
   s  = sum(l :* wt)
   T  = sum(t :* wt:^2)
   d  = (s^2 + T)^2
   gA = J(k, 1, 2*s*T/d)
   gB = J(k, 1, -s^2/d)
   if (std) g = (gA :* t - 2*(gB :* l :* t) \ -0.5*(gA :* l) + gB :* l:^2)
   else     g = (gA :* wt \ gB :* wt:^2)

   I = invsym(l*l' + diag(t))
   v = I*l
   c = (l'*v)
   B = I :* v'
   H = ((v*v' + c*I, B) \ (B', 0.5*(I :* I)))
   w = invsym(H)*g
   // contribution of each pair of items to the scores, weighted by w
   X = editmissing(X :/ sd, 0)
   for (i=1; i<=k; i++) {
      for (j=i; j<=k; j++) {
         b = M[., i] :* M[., j]
         x = b :* X[., i]
         y = b :* X[., j]
         x = x - b*(sum(x)/sum(b))
         y = y - b*(sum(y)/sum(b))
         r = sum(x :* y)/sum(b)
         if (i == j) K = (I[., i]*v[i] \ 0.5*(I[., i]:^2))
         else        K = (I[., i]*v[j] + I[., j]*v[i] \ I[., i] :* I[., j])
         u = u + (x :* y - b*r)*((K'*w)*n/sum(b))
      }
   }
   st_numscalar(o_se, sqrt(sum(u:^2))/n*sqrt(n/(n - 1)))
}

// robust (distribution-free) standard errors from raw data, items reversed by
// sname; omega if a matrix of loadings is given: sandwich estimator, otherwise
// alpha: influence function (cf. Maydeu-Olivares, Coffman & Hartmann, 2007)
void _reliabci_rse(string scalar vars, string scalar touse, string scalar sname,
                   real scalar drop, real scalar std, string scalar Lname,
                   string scalar Pname, string scalar o_se)
{
   real matrix    X, S, P, I, B, H, W, U, V
   real rowvector keep, sd
   real colvector l, t, v, g, gA, gB, f, u, q, wt
   real scalar    n, k, c, Q, s, T, d

   X    = st_data(., tokens(vars), touse) :* st_matrix(sname)
   keep = J(1, cols(X), 1)
   if (drop > 0) keep[drop] = 0
   X  = select(X, keep)
   if (hasmissing(X)) {
      _reliabci_rsemis(X, std, Lname, Pname, o_se)
      return
   }
   n  = rows(X)
   k  = cols(X)
   X  = X :- (colsum(X)/n)
   sd = sqrt(colsum(X:^2)/n)
   if (std | Lname != "") X = X :/ sd

   if (Lname == "") {   // alpha
      S = cross(X, X)/n
      Q = sum(S)
      c = k/(k - 1)
      u = rowsum(X):^2
      if (std) f = (c*k/Q^2)*(u - (X:^2)*rowsum(S))
      else     f = c*((trace(S)/Q^2)*u - rowsum(X:^2)/Q)
      st_numscalar(o_se, sqrt(sum(f:^2))/n*sqrt(n/(n - 1)))
      return
   }

   l = st_matrix(Lname)
   P = st_matrix(Pname)
   t = (rows(P) == cols(P) ? diagonal(P) : colshape(P, 1))
   // unstandardized items: weights wt, estimation in the correlation metric
   wt = J(k, 1, 1)
   if (!std) wt = sd'/max(sd)
   s  = sum(l :* wt)
   T  = sum(t :* wt:^2)
   d  = (s^2 + T)^2
   gA = J(k, 1, 2*s*T/d)
   gB = J(k, 1, -s^2/d)
   // standardized items: loadings and uniquenesses depend on estimated variances
   if (std) g = (gA :* t - 2*(gB :* l :* t) \ -0.5*(gA :* l) + gB :* l:^2)
   else     g = (gA :* wt \ gB :* wt:^2)

   I = invsym(l*l' + diag(t))
   v = I*l
   c = (l'*v)
   B = I :* v'
   H = invsym(n*((v*v' + c*I, B) \ (B', 0.5*(I :* I))))
   W = X*I
   q = X*v
   U = ((W :* q) :- v', 0.5*((W:^2) :- diagonal(I)'))
   V = H*cross(U, U)*H*(n/(n - 1))
   st_numscalar(o_se, sqrt(g'*V*g))
}

// discrepancy function of the one-factor model
real scalar _reliabci_F(real matrix R, real colvector l, real colvector t)
{
   real colvector w
   real scalar    c

   w = l :/ t
   c = 1 + (l'*w)
   return(sum(ln(t)) + ln(c) + sum(diagonal(R) :/ t) - (w'*R*w)/c)
}

// maximum-likelihood estimation of the one-factor model by Fisher scoring in
// (l, ln t); l and t contain starting values and are replaced by the estimates;
// returns 0 if converged
real scalar _reliabci_ml(real matrix R, real colvector l, real colvector t)
{
   real matrix    I, G, B, H
   real colvector w, v, g, d, l2, t2, dt
   real scalar    k, c, cc, f, f2, it, h, step, ok

   k = rows(l)
   f = _reliabci_F(R, l, t)
   for (it=1; it<=100; it++) {
      w  = l :/ t
      c  = 1 + (l'*w)
      v  = w/c
      cc = (l'*v)
      I  = diag(1 :/ t) - w*w'/c
      G  = I - I*R*I
      g  = (G*l \ 0.5*(diagonal(G) :* t))
      B  = (I :* v') :* t'
      H  = ((v*v' + cc*I, B) \ (B', 0.5*((I :* I) :* (t*t'))))
      d  = -invsym(H)*g
      if (hasmissing(d)) return(1)
      step = 1
      ok   = 0
      for (h=1; h<=25; h++) {
         l2 = l + step*d[|1 \ k|]
         dt = step*d[|k+1 \ 2*k|]
         dt = rowmin((dt, J(k, 1, 2)))
         dt = rowmax((dt, J(k, 1, -2)))
         t2 = rowmax((t :* exp(dt), J(k, 1, 1e-6)))
         f2 = _reliabci_F(R, l2, t2)
         if (f2 <= f + 1e-13) {
            ok = 1
            break
         }
         step = step/2
      }
      if (!ok) return(0)          // no further improvement possible
      l = l2
      t = t2
      if (f - f2 < 1e-10) return(0)
      f = f2
   }
   return(1)
}

// starting values from the first eigenvector
void _reliabci_start(real matrix R, real colvector l, real colvector t)
{
   real matrix    V
   real rowvector e
   real scalar    k

   k = rows(R)
   symeigensystem(R, V=., e=.)
   l = V[., 1]*sqrt(max((e[1] - 0.5, 0.3)))
   if (sum(l) < 0) l = -l
   t = rowmin((rowmax((1 :- l:^2, J(k, 1, 0.1))), J(k, 1, 0.9)))
}

// one-factor model for a correlation matrix; saves loadings and uniquenesses
void _reliabci_fit(string scalar Rname, string scalar o_L, string scalar o_P,
                   string scalar o_fail)
{
   real matrix    R
   real colvector l, t
   real scalar    fail

   R = st_matrix(Rname)
   l = t = .
   fail = 1
   if (!hasmissing(R)) {
      _reliabci_start(R, l, t)
      fail = _reliabci_ml(R, l, t)
      // uniqueness almost 0: treated as Heywood case, not as failure
      if (fail & !hasmissing(t) & !hasmissing(l)) fail = (min(t) >= .005)
   }
   if (!fail) {
      st_matrix(o_L, l)
      st_matrix(o_P, t')
   }
   st_local(o_fail, strofreal(fail))
}

// alpha or omega from a covariance matrix; l and t: starting values (omega)
real scalar _reliabci_coef(real matrix S, string scalar coef, real scalar std,
                           real colvector l, real colvector t)
{
   real matrix    R
   real colvector sd
   real scalar    k, s, T

   k  = rows(S)
   sd = sqrt(diagonal(S))
   if (hasmissing(sd) | min(sd) <= 0) return(.)
   R  = S :/ (sd*sd')
   if (coef == "alpha") {
      if (std) return(k/(k - 1)*(1 - k/sum(R)))
      return(k/(k - 1)*(1 - trace(S)/sum(S)))
   }
   if (_reliabci_ml(R, l, t)) return(.)
   if (std) {
      s = sum(l)
      T = sum(t)
   }
   else {
      s = sum(l :* sd)
      T = sum(t :* sd:^2)
   }
   return(s^2/(s^2 + T))
}

// quantile p of the sorted column v
real scalar _reliabci_q(real colvector v, real scalar p)
{
   real scalar h, i, m

   m = rows(v)
   h = p*(m + 1)
   i = floor(h)
   if (i < 1)  return(v[1])
   if (i >= m) return(v[m])
   return(v[i] + (h - i)*(v[i+1] - v[i]))
}

// bootstrap; fills standard errors and limits (columns 2, 4, and 5) of E
void _reliabci_boot(string scalar vars, string scalar touse, string scalar sname,
                    string scalar coef, real scalar std, string scalar type,
                    real scalar level, real scalar reps, string scalar Ename,
                    string scalar o_fail, string scalar o_dev)
{
   real matrix    X, E, S, Sj, Res, L0, T0, Nm, Rp
   real rowvector idx, use
   real colvector v, q, l, t, sd, sel
   real scalar    n, K, m, r, j, k, z, p, est, fail, dev, se, mis
   string scalar  state

   X    = st_data(., tokens(vars), touse) :* st_matrix(sname)
   E    = st_matrix(Ename)
   n    = rows(X)
   K    = cols(X)

   // sorted by all items, the bootstrap samples do not depend on the order of the
   // data: cases that are still tied are identical (thus, sortseed is irrelevant)
   state = rngstate()
   X     = sort(X, (1..K))
   rngstate(state)

   mis  = hasmissing(X)
   X    = (mis ? _reliabci_center(X) : X :- (colsum(X)/n))
   Nm   = Rp = .
   m    = rows(E)                 // last row: scale, other rows: item removed
   Res  = J(reps, m, .)
   idx  = (1..K)
   use  = J(1, m, 1)
   L0   = T0 = J(K, m, .)
   dev  = 0
   fail = 0

   // full sample: starting values and check of the estimates
   if (mis) _reliabci_cp(X, Nm, S=., Rp)
   else     S = variance(X)
   for (j=1; j<=m; j++) {
      if (E[j,1] >= . | (coef == "omega" & E[j,2] >= .)) use[j] = 0
      E[j,2] = .
      if (!use[j]) continue
      Sj  = (j == m ? S : S[select(idx, idx :!= j), select(idx, idx :!= j)])
      k   = rows(Sj)
      sd  = sqrt(diagonal(Sj))
      l   = t = J(k, 1, 0.6)
      if (coef == "omega") _reliabci_start(Sj :/ (sd*sd'), l, t)
      if (mis & coef == "alpha") {
         sel = (j == m ? idx' : select(idx, idx :!= j)')
         est = _reliabci_alphaw(Nm[sel, sel], S[sel, sel], Rp[sel, sel], std)
      }
      else est = _reliabci_coef(Sj, coef, std, l, t)
      if (est >= .) dev = 1
      else dev = max((dev, abs(est - E[j,1])))
      L0[|1, j \ k, j|] = l
      T0[|1, j \ k, j|] = t
   }
   st_local(o_dev, strofreal(dev, "%18.0g"))

   if (dev <= .001) {
      for (r=1; r<=reps; r++) {
         if (mis) _reliabci_cp(X[runiformint(n, 1, 1, n), .], Nm, S=., Rp)
         else     S = variance(X[runiformint(n, 1, 1, n), .])
         for (j=1; j<=m; j++) {
            if (!use[j]) continue
            Sj = (j == m ? S : S[select(idx, idx :!= j), select(idx, idx :!= j)])
            k  = rows(Sj)
            l  = L0[|1, j \ k, j|]
            t  = T0[|1, j \ k, j|]
            if (mis & coef == "alpha") {
               sel = (j == m ? idx' : select(idx, idx :!= j)')
               Res[r,j] = _reliabci_alphaw(Nm[sel, sel], S[sel, sel],
                                           Rp[sel, sel], std)
            }
            else Res[r,j] = _reliabci_coef(Sj, coef, std, l, t)
         }
      }
      p = 0.5 + level/200
      z = invnormal(p)
      for (j=1; j<=m; j++) {
         if (!use[j]) continue
         v    = select(Res[., j], Res[., j] :< .)
         fail = max((fail, reps - rows(v)))
         if (rows(v) < reps/2) continue
         est  = E[j,1]
         se   = sqrt(variance(v))
         E[j,2] = se
         if (type == "percentile") {
            v = sort(v, 1)
            E[j,4] = _reliabci_q(v, 1 - p)
            E[j,5] = _reliabci_q(v, p)
         }
         else if (type == "logit") {
            q  = ln(v :/ (1 :- v))
            se = sqrt(variance(q))
            E[j,4] = invlogit(ln(est/(1 - est)) - z*se)
            E[j,5] = invlogit(ln(est/(1 - est)) + z*se)
         }
         else if (type == "bonett") {
            q  = ln(1 :- v)
            se = sqrt(variance(q))
            E[j,4] = 1 - (1 - est)*exp( z*se)
            E[j,5] = 1 - (1 - est)*exp(-z*se)
         }
         else {
            E[j,4] = est - z*se
            E[j,5] = est + z*se
         }
      }
   }
   st_local(o_fail, strofreal(fail))
   st_matrix(Ename, E)
}

// confidence intervals; columns of E: estimate, standard error, number of items
void _reliabci_ci(string scalar Ename, string scalar o_out, string scalar type,
                  real scalar level, real scalar n, real scalar lb0,
                  string scalar o_nset)
{
   real matrix    E
   real colvector a, se, k, lb, ub, t, h, set0
   real scalar    z, p, i

   E  = st_matrix(Ename)
   a  = E[., 1]
   se = E[., 2]
   k  = E[., 3]
   p  = 0.5 + level/200
   z  = invnormal(p)

   if (strpos(type, "bootstrap")) {
      lb = E[., 4]
      ub = E[., 5]
   }
   else if (type == "bonett") {
      h  = sqrt(2*k :/ ((k :- 1)*(n - 2)))
      lb = 1 :- (1 :- a) :* exp( z*h)
      ub = 1 :- (1 :- a) :* exp(-z*h)
   }
   else if (type == "fisher" | type == "jeffreys") {
      t = sign(a) :* atanh(rowmin((abs(a), J(rows(a), 1, 1-5e-12))))
      if (type == "fisher") {
         t = t - a/(2*(n - 1))
         h = J(rows(a), 1, z/sqrt(n - 3))
      }
      else {
         t = t - (5*a)/(2*n)
         h = J(rows(a), 1, z/sqrt(n))
      }
      lb = tanh(t - h)
      ub = tanh(t + h)
   }
   else if (type == "feldt") {
      lb = ub = J(rows(a), 1, .)
      for (i=1; i<=rows(a); i++) {
         lb[i] = 1 - (1 - a[i])*invF(n - 1, (n - 1)*(k[i] - 1), p)
         ub[i] = 1 - (1 - a[i])*invF(n - 1, (n - 1)*(k[i] - 1), 1 - p)
      }
   }
   else if (type == "bonettrobust") {
      h  = z*se :/ (1 :- a)
      lb = 1 :- (1 :- a) :* exp( h)
      ub = 1 :- (1 :- a) :* exp(-h)
      for (i=1; i<=rows(a); i++) {      // alpha = 1: interval [1, 1]
         if (a[i] < . & 1 - a[i] < 1e-12) lb[i] = ub[i] = 1
      }
   }
   else if (type == "logit" | type == "logitrobust") {
      t  = ln(a :/ (1 :- a))
      h  = z*se :/ (a :* (1 :- a))
      lb = invlogit(t - h)
      ub = invlogit(t + h)
   }
   else {
      lb = a - z*se
      ub = a + z*se
   }

   set0 = J(rows(a), 1, 0)
   if (lb0) {
      set0 = (lb :< 0) :& (ub :>= 0)
      lb   = lb :* (1 :- set0)
   }
   st_local(o_nset, strofreal(sum(set0)))
   st_matrix(o_out, (a, lb, ub))
}
end
