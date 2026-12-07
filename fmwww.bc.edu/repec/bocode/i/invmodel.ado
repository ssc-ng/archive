*! version 1.1.3  06dec2026
*! invmodel: deterministic and stochastic inventory models
*! Dr. Yusuf Toyin Yusuf, Department of Economics and Development Studies,
*! Kwara State University, Malete, Nigeria -- yusuf.yusuf@kwasu.edu.ng

program define invmodel, rclass
    version 16
    gettoken sub 0 : 0, parse(" ,")
    local sub = lower(`"`sub'"')
    local subs eoq epq backorder discount rop qr periodic newsvendor multiitem abc xyz
    if !`: list sub in subs' {
        di as err `"unknown subcommand `sub'"'
        di as err "valid subcommands: `subs'"
        exit 198
    }
    _inv_`sub' `0'
    return add
    return local model "`sub'"
end

/* ===================================================================== */
/* helpers                                                                */
/* ===================================================================== */
program define _inv_arg
    // a parameter must be a number, or (dataset mode) a numeric variable
    args val name dataset
    if `"`val'"' == "" exit
    capture confirm number `val'
    if !_rc exit
    if "`dataset'" == "1" {
        capture confirm numeric variable `val'
        if !_rc exit
        tempvar chk
        capture quietly gen double `chk' = (`val') in 1
        if !_rc exit
        di as err "`name'() must be a number, a numeric variable or a numeric expression"
    }
    else di as err "`name'() must be a number (use generate() to work with variables)"
    exit 198
end

program define _inv_pos
    // scalar mode: positive (or non-negative) number
    args val name zero
    if "`zero'" == "zero" {
        if `val' < 0 {
            di as err "`name'() must be non-negative"
            exit 411
        }
    }
    else if `val' <= 0 {
        di as err "`name'() must be positive"
        exit 411
    }
end

program define _inv_newvars
    syntax , stub(name) list(string) [ replace ]
    if strlen("`stub'") > 22 {
        di as err "generate() stub must be 22 characters or fewer"
        exit 198
    }
    foreach s of local list {
        if "`replace'" == "" confirm new variable `stub'_`s'
        else capture drop `stub'_`s'
    }
end

program define _inv_row
    args lab val fmt
    di as txt %-46s "`lab'" as res `fmt' `val'
end

program define _inv_vec
    // create a double variable holding a number or a copy of a variable
    args newv val touse
    quietly gen double `newv' = (`val') if `touse'
end

program define _inv_badcount
    // report observations with missing results (invalid or missing inputs)
    args v touse
    quietly count if `touse' & missing(`v')
    if r(N) di as txt "(note: `r(N)' observation(s) have missing or invalid inputs; results set to missing)"
end

program define _inv_summary, rclass
    // dataset-mode summary: totals overall, and by group in a frame
    syntax varlist , touse(varname) [ by(varname) frame(name) ]
    tabstat `varlist' if `touse', statistics(n sum mean) format(%20.2fc) columns(statistics)
    tempname TOT
    matrix `TOT' = J(1, `: word count `varlist'', .)
    local k 0
    foreach v of local varlist {
        local ++k
        quietly summarize `v' if `touse', meanonly
        matrix `TOT'[1, `k'] = r(sum)
    }
    matrix colnames `TOT' = `varlist'
    return matrix totals = `TOT'
    if "`by'" != "" {
        if "`frame'" == "" local frame invmodel_results
        if "`frame'" == c(frame) {
            di as err "frame() may not name the current frame"
            exit 198
        }
        capture frame drop `frame'
        frame put `by' `varlist' if `touse', into(`frame')
        frame `frame' {
            quietly gen long n_items = 1
            quietly collapse (sum) `varlist' n_items, by(`by')
            quietly count
            local G = r(N)
            if `G' <= 40 list, noobs abbreviate(16) separator(0)
        }
        di as txt "Totals for `G' groups of `by' are in frame " as res "`frame'"
        return scalar groups = `G'
        return local frame "`frame'"
    }
end

/* ===================================================================== */
/* EOQ                                                                    */
/* ===================================================================== */
program define _inv_eoq, rclass
    syntax [if] [in] , Demand(string) ORDERcost(string)                    ///
        [ HOLDcost(string) HOLDRate(string) PRice(string)                    ///
          LEADtime(string) DAYS(real 365) SAFety(string) PACKsize(string)    ///
          QUANtity(numlist max=1 >0) SENSitivity                             ///
          GENerate(name) REPLACE BY(varname) FRAME(name)                     ///
          GRaph SAWtooth GRAPHOPTs(string asis) Format(string) ]
    if "`format'" == "" local format "%14.2f"
    if "`holdcost'" == "" & "`holdrate'" == "" {
        di as err "specify holdcost() or holdrate() with price()"
        exit 198
    }
    if "`holdcost'" != "" & "`holdrate'" != "" {
        di as err "specify only one of holdcost() and holdrate()"
        exit 198
    }
    if "`holdrate'" != "" & "`price'" == "" {
        di as err "holdrate() requires price()"
        exit 198
    }
    if `days' <= 0 {
        di as err "days() must be positive"
        exit 198
    }
    if "`safety'" == "" local safety 0
    local ds = ("`generate'" != "")
    if !`ds' & ("`by'" != "" | "`frame'" != "") {
        di as err "by() and frame() require generate()"
        exit 198
    }
    foreach o in demand ordercost holdcost holdrate price leadtime safety packsize {
        _inv_arg `"``o''"' `o' `ds'
    }
    if "`holdcost'" != "" local H (`holdcost')
    else                  local H ((`holdrate')*(`price'))
    local D (`demand')
    local S (`ordercost')

    /* ---------------- dataset mode ---------------- */
    if `ds' {
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        local list q orders cycle ordcost holdcost tc
        if "`leadtime'" != "" local list `list' rop
        _inv_newvars , stub(`generate') list(`list') `replace'
        local g `generate'
        quietly {
            gen double `g'_q = sqrt(2*`D'*`S'/`H') if `touse' & `D' > 0 & `S' > 0 & `H' > 0
            if "`packsize'" != "" {
                tempvar lo hi clo chi
                gen double `lo'  = max(`packsize', floor(`g'_q/(`packsize'))*(`packsize')) if `touse'
                gen double `hi'  = ceil(`g'_q/(`packsize'))*(`packsize') if `touse'
                gen double `clo' = `D'*`S'/`lo' + `H'*`lo'/2
                gen double `chi' = `D'*`S'/`hi' + `H'*`hi'/2
                replace `g'_q = cond(`clo' <= `chi', `lo', `hi') if `touse' & !missing(`g'_q)
            }
            gen double `g'_orders   = `D'/`g'_q if `touse'
            gen double `g'_cycle    = `days'*`g'_q/`D' if `touse'
            gen double `g'_ordcost  = `D'*`S'/`g'_q if `touse'
            gen double `g'_holdcost = `H'*`g'_q/2 if `touse'
            gen double `g'_tc = `g'_ordcost + `g'_holdcost if `touse'
            if "`price'" != "" replace `g'_tc = `g'_tc + `D'*(`price') if `touse'
            if "`leadtime'" != "" gen double `g'_rop = `D'/`days'*(`leadtime') + (`safety') if `touse' & !missing(`g'_q)
        }
        label var `g'_q        "Economic order quantity"
        label var `g'_orders   "Orders per year"
        label var `g'_cycle    "Cycle time (days)"
        label var `g'_ordcost  "Annual ordering cost"
        label var `g'_holdcost "Annual holding cost"
        if "`price'" != "" label var `g'_tc "Total annual cost incl. purchases"
        else               label var `g'_tc "Annual ordering + holding cost"
        if "`leadtime'" != "" label var `g'_rop "Reorder point"
        _inv_badcount `g'_q `touse'
        di _n as txt "EOQ solved for every observation; results in `g'_*"
        _inv_summary `g'_orders `g'_ordcost `g'_holdcost `g'_tc, touse(`touse') by(`by') frame(`frame')
        return add
        exit
    }

    /* ---------------- report mode ---------------- */
    _inv_pos `demand' demand
    _inv_pos `ordercost' ordercost
    if "`holdcost'" != "" _inv_pos `holdcost' holdcost
    else {
        _inv_pos `holdrate' holdrate
        _inv_pos `price' price
    }
    if "`price'" != "" _inv_pos `price' price
    if "`leadtime'" != "" _inv_pos `leadtime' leadtime zero
    _inv_pos `safety' safety zero
    if "`packsize'" != "" _inv_pos `packsize' packsize

    tempname q qs n t oc hc tc rop
    scalar `qs' = sqrt(2*`D'*`S'/`H')
    scalar `q'  = `qs'
    if "`packsize'" != "" {
        local lo = max(`packsize', floor(`qs'/`packsize')*`packsize')
        local hi = ceil(`qs'/`packsize')*`packsize'
        scalar `q' = cond(`D'*`S'/`lo' + `H'*`lo'/2 <= `D'*`S'/`hi' + `H'*`hi'/2, `lo', `hi')
    }
    scalar `n'  = `D'/`q'
    scalar `t'  = `days'*`q'/`D'
    scalar `oc' = `D'*`S'/`q'
    scalar `hc' = `H'*`q'/2
    scalar `tc' = `oc' + `hc'
    if "`price'" != "" scalar `tc' = `tc' + `D'*(`price')

    di _n as txt "Economic Order Quantity (EOQ) model"
    di as txt "{hline 60}"
    _inv_row "Annual demand (D)" `D' `format'
    _inv_row "Ordering cost per order (S)" `S' `format'
    _inv_row "Holding cost per unit per year (H)" `H' `format'
    di as txt "{hline 60}"
    _inv_row "Q* = sqrt(2DS/H)" `qs' `format'
    if "`packsize'" != "" _inv_row "Order quantity in packs of `packsize'" `q' `format'
    _inv_row "Number of orders per year" `n' `format'
    _inv_row "Time between orders (days)" `t' `format'
    _inv_row "Average cycle inventory" `q'/2 `format'
    _inv_row "Annual ordering cost" `oc' `format'
    _inv_row "Annual holding cost" `hc' `format'
    if "`price'" != "" _inv_row "Annual purchase cost (PD)" `D'*(`price') `format'
    _inv_row "Total annual cost" `tc' `format'
    if "`leadtime'" != "" {
        scalar `rop' = `D'/`days'*(`leadtime') + (`safety')
        _inv_row "Reorder point (dL + safety stock)" `rop' `format'
        if `leadtime' > `t' di as txt "(lead time exceeds the order cycle: the reorder point refers to inventory position, on hand plus on order)"
        return scalar rop = `rop'
    }
    if "`quantity'" != "" {
        tempname tcq
        scalar `tcq' = `D'*`S'/`quantity' + `H'*`quantity'/2
        di as txt "{hline 60}"
        _inv_row "Order quantity evaluated (Q)" `quantity' `format'
        _inv_row "Ordering + holding cost at Q" `tcq' `format'
        _inv_row "Cost penalty relative to Q* (%)" 100*(`tcq'/(sqrt(2*`D'*`S'*`H'))-1) `format'
        return scalar tc_quantity = `tcq'
    }
    di as txt "{hline 60}"
    if "`sensitivity'" != "" {
        di _n as txt "Sensitivity: cost penalty of ordering k x Q* (flatness of the EOQ cost curve)"
        di as txt "{hline 48}"
        di as txt %8s "k" %14s "Q" %14s "Cost" %12s "Penalty %"
        di as txt "{hline 48}"
        foreach k in 0.5 0.75 0.9 1 1.1 1.25 1.5 2 {
            local qq = `k'*`qs'
            di as res %8.2f `k' %14.2f `qq' %14.2f `D'*`S'/`qq' + `H'*`qq'/2 %12.2f 100*(0.5*(`k' + 1/`k') - 1)
        }
        di as txt "{hline 48}"
        di _n as txt "Sensitivity: penalty when D, S or 1/H is r times the value used to compute Q*"
        di as txt "{hline 30}"
        di as txt %8s "r" %20s "Penalty %"
        di as txt "{hline 30}"
        foreach r in 0.5 0.8 0.9 1.1 1.25 1.5 2 {
            di as res %8.2f `r' %20.2f 100*(0.5*(sqrt(`r') + 1/sqrt(`r')) - 1)
        }
        di as txt "{hline 30}"
        di as txt "A 50% error in one input raises cost by only about 2%."
    }

    if "`graph'" != "" {
        local Q  = `q'
        local a  = 0.2*`Q'
        local b  = 2.5*`Q'
        local Hn = `H'
        local Dn = `D'
        local Sn = `S'
        twoway (function y = `Hn'*x/2, range(`a' `b') lcolor(navy))                ///
               (function y = `Dn'*`Sn'/x, range(`a' `b') lcolor(dkgreen))           ///
               (function y = `Hn'*x/2 + `Dn'*`Sn'/x, range(`a' `b') lcolor(cranberry) lwidth(medthick)), ///
               xline(`Q', lpattern(dash) lcolor(gs8))                                 ///
               legend(order(1 "Holding cost" 2 "Ordering cost" 3 "Total cost") rows(1) position(6)) ///
               xtitle("Order quantity (Q)") ytitle("Annual cost")                     ///
               title("EOQ cost curves") note("Q = `: di %9.2f `Q''") `graphopts'
    }
    if "`sawtooth'" != "" {
        local Q  = `q'
        local T  = `t'
        local T3 = 3*`T'
        local yl
        if "`leadtime'" != "" local yl yline(`=`rop'', lpattern(dash) lcolor(cranberry))
        twoway function y = `Q'*(1 - mod(x, `T')/`T'), range(0 `T3') n(1500) lcolor(navy) ///
            `yl' xtitle("Days") ytitle("Inventory level")                             ///
            title("Inventory profile (EOQ)") note("Dashed line: reorder point") `graphopts'
    }
    return scalar Qstar    = `qs'
    return scalar Q        = `q'
    return scalar orders   = `n'
    return scalar cycle    = `t'
    return scalar ordcost  = `oc'
    return scalar holdcost = `hc'
    return scalar tc       = `tc'
end

/* ===================================================================== */
/* EPQ                                                                    */
/* ===================================================================== */
program define _inv_epq, rclass
    syntax [if] [in] , Demand(string) PRODuction(string) SETUPcost(string)  ///
        HOLDcost(string) [ DAYS(real 365) GENerate(name) REPLACE BY(varname)  ///
        FRAME(name) GRaph GRAPHOPTs(string asis) Format(string) ]
    if "`format'" == "" local format "%14.2f"
    local ds = ("`generate'" != "")
    if !`ds' & ("`by'" != "" | "`frame'" != "") {
        di as err "by() and frame() require generate()"
        exit 198
    }
    foreach o in demand production setupcost holdcost {
        _inv_arg `"``o''"' `o' `ds'
    }
    local D (`demand')
    local P (`production')
    local S (`setupcost')
    local H (`holdcost')
    if `ds' {
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        local g `generate'
        _inv_newvars , stub(`g') list(q imax runs setupc holdc tc) `replace'
        quietly {
            gen double `g'_q = sqrt(2*`D'*`S'/(`H'*(1-`D'/`P'))) if `touse' & `P' > `D' & `D' > 0 & `S' > 0 & `H' > 0
            gen double `g'_imax   = `g'_q*(1-`D'/`P') if `touse'
            gen double `g'_runs   = `D'/`g'_q if `touse'
            gen double `g'_setupc = `D'*`S'/`g'_q if `touse'
            gen double `g'_holdc  = `H'*`g'_imax/2 if `touse'
            gen double `g'_tc     = `g'_setupc + `g'_holdc if `touse'
        }
        label var `g'_q      "Economic production quantity"
        label var `g'_imax   "Maximum inventory"
        label var `g'_runs   "Production runs per year"
        label var `g'_setupc "Annual setup cost"
        label var `g'_holdc  "Annual holding cost"
        label var `g'_tc     "Annual setup + holding cost"
        _inv_badcount `g'_q `touse'
        di _n as txt "EPQ solved for every observation; results in `g'_*  (production rate must exceed demand)"
        _inv_summary `g'_runs `g'_setupc `g'_holdc `g'_tc, touse(`touse') by(`by') frame(`frame')
        return add
        exit
    }
    _inv_pos `demand' demand
    _inv_pos `production' production
    _inv_pos `setupcost' setupcost
    _inv_pos `holdcost' holdcost
    if `P' <= `D' {
        di as err "production() rate must exceed demand() rate (same time unit)"
        exit 411
    }
    tempname q im n tc
    scalar `q'  = sqrt(2*`D'*`S'/(`H'*(1-`D'/`P')))
    scalar `im' = `q'*(1-`D'/`P')
    scalar `n'  = `D'/`q'
    scalar `tc' = `D'*`S'/`q' + `H'*`im'/2
    di _n as txt "Economic Production Quantity (EPQ) model"
    di as txt "{hline 60}"
    _inv_row "Demand rate (D)" `D' `format'
    _inv_row "Production rate (p)" `P' `format'
    _inv_row "Setup cost per run (S)" `S' `format'
    _inv_row "Holding cost per unit per year (H)" `H' `format'
    di as txt "{hline 60}"
    _inv_row "Q* = sqrt(2DS/(H(1-D/p)))" `q' `format'
    _inv_row "Maximum inventory Q*(1-D/p)" `im' `format'
    _inv_row "Production runs per year" `n' `format'
    _inv_row "Production run length (days)" `days'*`q'/`P' `format'
    _inv_row "Cycle length (days)" `days'*`q'/`D' `format'
    _inv_row "Annual setup cost" `D'*`S'/`q' `format'
    _inv_row "Annual holding cost" `H'*`im'/2 `format'
    _inv_row "Total annual cost" `tc' `format'
    di as txt "{hline 60}"
    if "`graph'" != "" {
        local T  = `days'*`q'/`D'
        local tp = `days'*`q'/`P'
        local I  = `im'
        local T3 = 3*`T'
        twoway function y = cond(mod(x,`T') <= `tp', `I'*mod(x,`T')/`tp',            ///
            `I'*(`T'-mod(x,`T'))/(`T'-`tp')), range(0 `T3') n(1500) lcolor(navy)       ///
            xtitle("Days") ytitle("Inventory level") title("Inventory profile (EPQ)") `graphopts'
    }
    return scalar Q    = `q'
    return scalar Imax = `im'
    return scalar runs = `n'
    return scalar tc   = `tc'
end

/* ===================================================================== */
/* EOQ with planned backorders                                            */
/* ===================================================================== */
program define _inv_backorder, rclass
    syntax [if] [in] , Demand(string) ORDERcost(string) HOLDcost(string)    ///
        SHORTcost(string) [ DAYS(real 365) GENerate(name) REPLACE BY(varname) ///
        FRAME(name) GRaph GRAPHOPTs(string asis) Format(string) ]
    if "`format'" == "" local format "%14.2f"
    local ds = ("`generate'" != "")
    if !`ds' & ("`by'" != "" | "`frame'" != "") {
        di as err "by() and frame() require generate()"
        exit 198
    }
    foreach o in demand ordercost holdcost shortcost {
        _inv_arg `"``o''"' `o' `ds'
    }
    local D (`demand')
    local S (`ordercost')
    local H (`holdcost')
    local B (`shortcost')
    if `ds' {
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        local g `generate'
        _inv_newvars , stub(`g') list(q smax imax tc) `replace'
        quietly {
            gen double `g'_q = sqrt(2*`D'*`S'/`H'*(`H'+`B')/`B') if `touse' & `D' > 0 & `S' > 0 & `H' > 0 & `B' > 0
            gen double `g'_smax = `g'_q*`H'/(`H'+`B') if `touse'
            gen double `g'_imax = `g'_q - `g'_smax if `touse'
            gen double `g'_tc   = `H'*`g'_imax^2/(2*`g'_q) + `D'*`S'/`g'_q + `B'*`g'_smax^2/(2*`g'_q) if `touse'
        }
        label var `g'_q    "Optimal order quantity (backorders)"
        label var `g'_smax "Maximum backorder"
        label var `g'_imax "Maximum inventory"
        label var `g'_tc   "Total annual cost"
        _inv_badcount `g'_q `touse'
        di _n as txt "Backorder EOQ solved for every observation; results in `g'_*"
        _inv_summary `g'_tc, touse(`touse') by(`by') frame(`frame')
        return add
        exit
    }
    _inv_pos `demand' demand
    _inv_pos `ordercost' ordercost
    _inv_pos `holdcost' holdcost
    _inv_pos `shortcost' shortcost
    tempname q s im tc
    scalar `q'  = sqrt(2*`D'*`S'/`H'*(`H'+`B')/`B')
    scalar `s'  = `q'*`H'/(`H'+`B')
    scalar `im' = `q' - `s'
    scalar `tc' = `H'*`im'^2/(2*`q') + `D'*`S'/`q' + `B'*`s'^2/(2*`q')
    di _n as txt "EOQ with planned shortages (backorder model)"
    di as txt "{hline 60}"
    _inv_row "Annual demand (D)" `D' `format'
    _inv_row "Ordering cost (S)" `S' `format'
    _inv_row "Holding cost per unit per year (H)" `H' `format'
    _inv_row "Backorder cost per unit per year (B)" `B' `format'
    di as txt "{hline 60}"
    _inv_row "Optimal order quantity Q*" `q' `format'
    _inv_row "Maximum backorder S* = Q*H/(H+B)" `s' `format'
    _inv_row "Maximum inventory Q* - S*" `im' `format'
    _inv_row "Cycle length (days)" `days'*`q'/`D' `format'
    _inv_row "Fraction of cycle with stock on hand" `im'/`q' `format'
    _inv_row "Annual holding cost" `H'*`im'^2/(2*`q') `format'
    _inv_row "Annual ordering cost" `D'*`S'/`q' `format'
    _inv_row "Annual backorder cost" `B'*`s'^2/(2*`q') `format'
    _inv_row "Total annual cost" `tc' `format'
    di as txt "{hline 60}"
    if "`graph'" != "" {
        local T  = `days'*`q'/`D'
        local I  = `im'
        local Sm = `s'
        local T3 = 3*`T'
        twoway function y = `I' - (`I'+`Sm')*mod(x,`T')/`T', range(0 `T3') n(1500)  ///
            lcolor(navy) yline(0, lcolor(gs8)) xtitle("Days") ytitle("Inventory level") ///
            title("Inventory profile with planned backorders") `graphopts'
    }
    return scalar Q    = `q'
    return scalar Smax = `s'
    return scalar Imax = `im'
    return scalar tc   = `tc'
end

/* ===================================================================== */
/* Quantity discounts: all-units (default) or incremental                 */
/* ===================================================================== */
program define _inv_discount, rclass
    syntax , Demand(real) ORDERcost(real) BREAKs(numlist ascending >=0)      ///
        PRICEs(numlist >0) [ HOLDRate(real -1) HOLDcost(real -1) INCRemental  ///
        GRaph GRAPHOPTs(string asis) ]
    if (`holdrate' < 0 & `holdcost' < 0) | (`holdrate' >= 0 & `holdcost' >= 0) {
        di as err "specify exactly one of holdrate() (fraction of price) or holdcost()"
        exit 198
    }
    if "`incremental'" != "" & `holdrate' < 0 {
        di as err "incremental discounts require holdrate()"
        exit 198
    }
    if `demand' <= 0 | `ordercost' <= 0 {
        di as err "demand() and ordercost() must be positive"
        exit 411
    }
    local K : word count `breaks'
    if `K' != `: word count `prices'' {
        di as err "breaks() and prices() must have the same number of elements"
        exit 198
    }
    local b1 : word 1 of `breaks'
    if "`incremental'" != "" & `b1' != 0 {
        di as err "with incremental discounts the first break must be 0"
        exit 198
    }
    tempname R
    matrix `R' = J(`K', 7, .)
    matrix colnames `R' = minqty maxqty price eoq q tc feasible
    local best 0
    local bestc .
    if "`incremental'" == "" {
        forvalues k = 1/`K' {
            local lo : word `k' of `breaks'
            local p  : word `k' of `prices'
            if `k' < `K' local hi : word `=`k'+1' of `breaks'
            else local hi .
            if `holdrate' >= 0 local h = `holdrate'*`p'
            else local h = `holdcost'
            local e = sqrt(2*`demand'*`ordercost'/`h')
            local q = max(`e', `lo', 1e-12)
            local feas = (`q' < `hi')
            local tc = `demand'*`p' + `demand'*`ordercost'/`q' + `h'*`q'/2
            matrix `R'[`k', 1] = (`lo', `hi', `p', `e', `q', `tc', `feas')
            if `feas' & `tc' < `bestc' {
                local bestc = `tc'
                local best  = `k'
            }
        }
        local title "All-units quantity discount model"
        local note "Order quantity below a tier minimum is raised to that minimum."
    }
    else {
        local Rk 0
        forvalues k = 1/`K' {
            local lo : word `k' of `breaks'
            local p  : word `k' of `prices'
            if `k' > 1 {
                local plo : word `=`k'-1' of `breaks'
                local pp  : word `=`k'-1' of `prices'
                local Rk = `Rk' + `pp'*(`lo' - `plo')
            }
            local Rk`k' = `Rk'
            if `k' < `K' local hi : word `=`k'+1' of `breaks'
            else local hi .
            local e = sqrt(2*`demand'*(`ordercost' + `Rk' - `p'*`lo')/(`holdrate'*`p'))
            local feas = (`e' >= `lo' & `e' < `hi')
            local c = `Rk' + `p'*(`e' - `lo')
            local tc = `demand'*`c'/`e' + `demand'*`ordercost'/`e' + `holdrate'*`c'/2
            matrix `R'[`k', 1] = (`lo', `hi', `p', `e', `e', `tc', `feas')
            if `feas' & `tc' < `bestc' {
                local bestc = `tc'
                local best  = `k'
            }
        }
        local title "Incremental quantity discount model"
        local note "Each tier price applies only to units within the tier; the optimum is an interior tier EOQ."
    }
    if `best' == 0 {
        di as err "no feasible order quantity found; check breaks() and prices()"
        exit 498
    }
    di _n as txt "`title'"
    di as txt "{hline 86}"
    di as txt %6s "Tier" %12s "Min qty" %12s "Max qty" %10s "Price" %12s "Tier EOQ" %12s "Order qty" %16s "Total cost"
    di as txt "{hline 86}"
    forvalues k = 1/`K' {
        local mark = cond(`k' == `best', " <- optimal", cond(`R'[`k',7], "", " (not feasible)"))
        di as txt %6.0f `k' as res %12.2f `R'[`k',1] %12.2f `R'[`k',2] %10.4f `R'[`k',3] ///
            %12.2f `R'[`k',4] %12.2f `R'[`k',5] %16.2fc `R'[`k',6] as txt "`mark'"
    }
    di as txt "{hline 86}"
    di as txt "`note'"
    di as txt "Optimal order quantity: " as res %12.2f `R'[`best',5] ///
        as txt "   total annual cost: " as res %14.2fc `R'[`best',6]
    if "`graph'" != "" {
        local qmax = 1.5*max(`R'[`best',5], `R'[`K',1], `R'[1,4])
        local plots
        forvalues k = 1/`K' {
            local a = max(`R'[`k',1], 1)
            local b = cond(missing(`R'[`k',2]), `qmax', `R'[`k',2])
            local p = `R'[`k',3]
            if "`incremental'" == "" {
                if `holdrate' >= 0 local h = `holdrate'*`p'
                else local h = `holdcost'
                local plots `plots' (function y = `demand'*`p' + `demand'*`ordercost'/x + `h'*x/2, ///
                    range(`a' `b') lwidth(medthick))
            }
            else {
                local lo = `R'[`k',1]
                local cexp (`Rk`k'' + `p'*(x - `lo'))
                local plots `plots' (function y = `demand'*`cexp'/x + `demand'*`ordercost'/x + `holdrate'*`cexp'/2, ///
                    range(`a' `b') lwidth(medthick))
            }
        }
        twoway `plots', xline(`=`R'[`best',5]', lpattern(dash) lcolor(gs8))  ///
            legend(off) xtitle("Order quantity") ytitle("Total annual cost")   ///
            title("Total cost with quantity discounts") `graphopts'
    }
    return scalar Q     = `R'[`best',5]
    return scalar tc    = `R'[`best',6]
    return scalar tier  = `best'
    return scalar price = `R'[`best',3]
    return matrix table = `R'
end

/* ===================================================================== */
/* Reorder point and safety stock (continuous review)                     */
/* ===================================================================== */
program define _inv_rop, rclass
    syntax [if] [in] , DMean(string) DSD(string) LEADtime(string)          ///
        [ LTSD(string) SERVice(string) FILLrate(string) QUANtity(string)     ///
          GENerate(name) REPLACE BY(varname) FRAME(name) Format(string) ]
    if "`format'" == "" local format "%14.3f"
    if "`ltsd'" == "" local ltsd 0
    if "`service'" != "" & "`fillrate'" != "" {
        di as err "specify service() or fillrate(), not both"
        exit 198
    }
    if "`fillrate'" != "" & "`quantity'" == "" {
        di as err "fillrate() requires quantity() (the order quantity)"
        exit 198
    }
    if "`service'" == "" & "`fillrate'" == "" local service 0.95
    local ds = ("`generate'" != "")
    if !`ds' & ("`by'" != "" | "`frame'" != "") {
        di as err "by() and frame() require generate()"
        exit 198
    }
    foreach o in dmean dsd leadtime ltsd service fillrate quantity {
        _inv_arg `"``o''"' `o' `ds'
    }
    if `ds' {
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        local g `generate'
        _inv_newvars , stub(`g') list(sigma z ss rop eshort) `replace'
        quietly gen double `g'_sigma = sqrt((`leadtime')*(`dsd')^2 + (`dmean')^2*(`ltsd')^2) ///
            if `touse' & (`dmean') >= 0 & (`dsd') >= 0 & (`leadtime') > 0
        if "`fillrate'" == "" {
            quietly gen double `g'_z = invnormal(`service') if `touse' & !missing(`g'_sigma)
        }
        else {
            tempvar tl
            quietly gen double `tl' = (1-(`fillrate'))*(`quantity')/`g'_sigma if `touse' & `g'_sigma > 0
            quietly gen double `g'_z = .
            mata: _inv_zloss_var("`tl'", "`g'_z", "`touse'")
        }
        quietly {
            gen double `g'_ss  = `g'_z*`g'_sigma if `touse'
            gen double `g'_rop = (`dmean')*(`leadtime') + `g'_ss if `touse'
            gen double `g'_eshort = `g'_sigma*(normalden(`g'_z) - `g'_z*(1-normal(`g'_z))) if `touse'
        }
        label var `g'_sigma  "Std. dev. of lead-time demand"
        label var `g'_z      "Safety factor z"
        label var `g'_ss     "Safety stock"
        label var `g'_rop    "Reorder point"
        label var `g'_eshort "Expected units short per cycle"
        _inv_badcount `g'_rop `touse'
        di _n as txt "Reorder points computed for every observation; results in `g'_*"
        _inv_summary `g'_ss `g'_eshort, touse(`touse') by(`by') frame(`frame')
        return add
        exit
    }
    _inv_pos `dmean' dmean zero
    _inv_pos `dsd' dsd zero
    _inv_pos `leadtime' leadtime
    _inv_pos `ltsd' ltsd zero
    tempname sig z ss rop els
    scalar `sig' = sqrt(`leadtime'*`dsd'^2 + `dmean'^2*`ltsd'^2)
    if `sig' <= 0 {
        di as err "lead-time demand has zero variance; no safety stock is needed"
        exit 411
    }
    if "`fillrate'" == "" {
        if `service' <= 0 | `service' >= 1 {
            di as err "service() must be strictly between 0 and 1"
            exit 411
        }
        scalar `z' = invnormal(`service')
    }
    else {
        if `fillrate' <= 0 | `fillrate' >= 1 {
            di as err "fillrate() must be strictly between 0 and 1"
            exit 411
        }
        mata: st_numscalar("`z'", _inv_zloss((1-`fillrate')*`quantity'/st_numscalar("`sig'")))
    }
    scalar `ss'  = `z'*`sig'
    scalar `rop' = `dmean'*`leadtime' + `ss'
    scalar `els' = `sig'*(normalden(`z') - `z'*(1-normal(`z')))
    di _n as txt "Reorder point with safety stock (normal lead-time demand)"
    di as txt "{hline 60}"
    _inv_row "Mean demand per period (d)" `dmean' `format'
    _inv_row "Std. dev. of demand per period" `dsd' `format'
    _inv_row "Lead time in periods (L)" `leadtime' `format'
    _inv_row "Std. dev. of lead time" `ltsd' `format'
    if "`fillrate'" == "" _inv_row "Cycle service level (target)" `service' `format'
    else                  _inv_row "Fill rate (target)" `fillrate' `format'
    di as txt "{hline 60}"
    _inv_row "Mean lead-time demand (dL)" `dmean'*`leadtime' `format'
    _inv_row "Std. dev. of lead-time demand" `sig' `format'
    _inv_row "Safety factor z" `z' `format'
    _inv_row "Safety stock (z x sigma)" `ss' `format'
    _inv_row "Reorder point (dL + safety stock)" `rop' `format'
    _inv_row "Cycle service level achieved" normal(`z') `format'
    _inv_row "Expected units short per cycle" `els' `format'
    if "`quantity'" != "" {
        _inv_row "Fill rate with order quantity Q" 1-`els'/(`quantity') `format'
        return scalar fillrate = 1 - `els'/(`quantity')
    }
    di as txt "{hline 60}"
    return scalar sigma  = `sig'
    return scalar z      = `z'
    return scalar ss     = `ss'
    return scalar rop    = `rop'
    return scalar csl    = normal(`z')
    return scalar eshort = `els'
end

/* ===================================================================== */
/* (Q, R) continuous-review policy                                        */
/* ===================================================================== */
program define _inv_qr, rclass
    syntax [if] [in] , Demand(string) ORDERcost(string) HOLDcost(string)    ///
        LTDMean(string) LTDSD(string) [ SHORTcost(string) FILLrate(string)    ///
        GENerate(name) REPLACE BY(varname) FRAME(name) Format(string) ]
    if "`format'" == "" local format "%14.3f"
    if ("`shortcost'" == "") == ("`fillrate'" == "") {
        di as err "specify exactly one of shortcost() (cost per unit short) or fillrate()"
        exit 198
    }
    local ds = ("`generate'" != "")
    if !`ds' & ("`by'" != "" | "`frame'" != "") {
        di as err "by() and frame() require generate()"
        exit 198
    }
    foreach o in demand ordercost holdcost ltdmean ltdsd shortcost fillrate {
        _inv_arg `"``o''"' `o' `ds'
    }
    local mode = cond("`shortcost'" != "", 1, 2)
    local p = cond(`mode' == 1, "`shortcost'", "`fillrate'")
    if `ds' {
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        local g `generate'
        _inv_newvars , stub(`g') list(q r ss eshort pstock fill ordc holdc shortc tc) `replace'
        tempvar vD vS vH vM vV vP
        _inv_vec `vD' "`demand'"    `touse'
        _inv_vec `vS' "`ordercost'" `touse'
        _inv_vec `vH' "`holdcost'"  `touse'
        _inv_vec `vM' "`ltdmean'"   `touse'
        _inv_vec `vV' "`ltdsd'"     `touse'
        _inv_vec `vP' "`p'"         `touse'
        foreach s in q r ss eshort pstock fill ordc holdc shortc tc {
            quietly gen double `g'_`s' = .
        }
        mata: _inv_qr_var(`mode', "`vD' `vS' `vH' `vM' `vV' `vP'", ///
            "`g'_q `g'_r `g'_ss `g'_eshort `g'_pstock `g'_fill `g'_ordc `g'_holdc `g'_shortc `g'_tc", "`touse'")
        label var `g'_q      "Order quantity Q"
        label var `g'_r      "Reorder point R"
        label var `g'_ss     "Safety stock"
        label var `g'_eshort "Expected units short per cycle"
        label var `g'_pstock "Probability of stockout per cycle"
        label var `g'_fill   "Fill rate"
        label var `g'_ordc   "Annual ordering cost"
        label var `g'_holdc  "Annual holding cost"
        label var `g'_shortc "Annual shortage cost"
        label var `g'_tc     "Total annual cost"
        _inv_badcount `g'_q `touse'
        di _n as txt "(Q, R) policy solved for every observation; results in `g'_*"
        _inv_summary `g'_ordc `g'_holdc `g'_shortc `g'_tc, touse(`touse') by(`by') frame(`frame')
        return add
        exit
    }
    foreach o in demand ordercost holdcost ltdsd {
        _inv_pos ``o'' `o'
    }
    _inv_pos `ltdmean' ltdmean zero
    if `mode' == 1 _inv_pos `shortcost' shortcost
    else if `fillrate' <= 0 | `fillrate' >= 1 {
        di as err "fillrate() must be strictly between 0 and 1"
        exit 411
    }
    tempname M
    mata: st_matrix("`M'", _inv_qr_core(`mode', `demand', `ordercost', `holdcost', `ltdmean', `ltdsd', `p'))
    local Q   = `M'[1,1]
    local R   = `M'[1,2]
    di _n as txt "(Q, R) continuous-review policy, normal lead-time demand"
    di as txt cond(`mode' == 1, "Hadley-Whitin iterative solution with a cost per unit short", ///
        "Order quantity from EOQ; reorder point set for the target fill rate")
    di as txt "{hline 60}"
    _inv_row "Annual demand (D)" `demand' `format'
    _inv_row "Ordering cost (S)" `ordercost' `format'
    _inv_row "Holding cost per unit per year (H)" `holdcost' `format'
    if `mode' == 1 _inv_row "Shortage cost per unit short (p)" `shortcost' `format'
    else           _inv_row "Target fill rate" `fillrate' `format'
    _inv_row "Lead-time demand: mean" `ltdmean' `format'
    _inv_row "Lead-time demand: std. dev." `ltdsd' `format'
    di as txt "{hline 60}"
    _inv_row "Order quantity Q" `Q' `format'
    _inv_row "Reorder point R" `R' `format'
    _inv_row "Safety stock R - mean" `M'[1,3] `format'
    _inv_row "Probability of stockout per cycle" `M'[1,5] `format'
    _inv_row "Expected units short per cycle" `M'[1,4] `format'
    _inv_row "Fill rate" `M'[1,6] `format'
    _inv_row "Annual ordering cost" `M'[1,7] `format'
    _inv_row "Annual holding cost" `M'[1,8] `format'
    if `mode' == 1 _inv_row "Annual shortage cost" `M'[1,9] `format'
    _inv_row "Total annual cost" `M'[1,10] `format'
    _inv_row "Iterations" `M'[1,11] %14.0f
    di as txt "{hline 60}"
    return scalar Q      = `Q'
    return scalar R      = `R'
    return scalar ss     = `M'[1,3]
    return scalar eshort = `M'[1,4]
    return scalar pstock = `M'[1,5]
    return scalar fill   = `M'[1,6]
    return scalar tc     = `M'[1,10]
end

/* ===================================================================== */
/* Periodic review (order-up-to) policy                                   */
/* ===================================================================== */
program define _inv_periodic, rclass
    syntax [if] [in] , DMean(string) DSD(string) REVIEW(string)            ///
        LEADtime(string) [ LTSD(string) SERVice(string) FILLrate(string)      ///
        HOLDcost(string) GENerate(name) REPLACE BY(varname) FRAME(name)       ///
        Format(string) ]
    if "`format'" == "" local format "%14.3f"
    if "`ltsd'" == "" local ltsd 0
    if "`service'" != "" & "`fillrate'" != "" {
        di as err "specify service() or fillrate(), not both"
        exit 198
    }
    if "`service'" == "" & "`fillrate'" == "" local service 0.95
    local ds = ("`generate'" != "")
    if !`ds' & ("`by'" != "" | "`frame'" != "") {
        di as err "by() and frame() require generate()"
        exit 198
    }
    foreach o in dmean dsd review leadtime ltsd service fillrate holdcost {
        _inv_arg `"``o''"' `o' `ds'
    }
    local d (`dmean')
    local P ((`review')+(`leadtime'))
    if `ds' {
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        local g `generate'
        local list sigma z ss S avginv
        if "`holdcost'" != "" local list `list' holdc
        _inv_newvars , stub(`g') list(`list') `replace'
        quietly gen double `g'_sigma = sqrt(`P'*(`dsd')^2 + `d'^2*(`ltsd')^2) ///
            if `touse' & `d' >= 0 & (`review') > 0 & (`leadtime') >= 0
        if "`fillrate'" == "" quietly gen double `g'_z = invnormal(`service') if `touse' & !missing(`g'_sigma)
        else {
            tempvar tl
            quietly gen double `tl' = (1-(`fillrate'))*`d'*(`review')/`g'_sigma if `touse' & `g'_sigma > 0
            quietly gen double `g'_z = .
            mata: _inv_zloss_var("`tl'", "`g'_z", "`touse'")
        }
        quietly {
            gen double `g'_ss = `g'_z*`g'_sigma if `touse'
            gen double `g'_S  = `d'*`P' + `g'_ss if `touse'
            gen double `g'_avginv = `d'*(`review')/2 + `g'_ss if `touse'
            if "`holdcost'" != "" gen double `g'_holdc = (`holdcost')*`g'_avginv if `touse'
        }
        label var `g'_sigma  "Std. dev. of demand over review + lead time"
        label var `g'_z      "Safety factor z"
        label var `g'_ss     "Safety stock"
        label var `g'_S      "Order-up-to level"
        label var `g'_avginv "Average inventory"
        if "`holdcost'" != "" label var `g'_holdc "Holding cost per period"
        _inv_badcount `g'_S `touse'
        di _n as txt "Order-up-to levels computed for every observation; results in `g'_*"
        local sv `g'_ss `g'_avginv
        if "`holdcost'" != "" local sv `sv' `g'_holdc
        _inv_summary `sv', touse(`touse') by(`by') frame(`frame')
        return add
        exit
    }
    _inv_pos `dmean' dmean zero
    _inv_pos `dsd' dsd zero
    _inv_pos `review' review
    _inv_pos `leadtime' leadtime zero
    _inv_pos `ltsd' ltsd zero
    tempname sig z ss S els
    scalar `sig' = sqrt(`P'*`dsd'^2 + `d'^2*`ltsd'^2)
    if `sig' <= 0 {
        di as err "demand has zero variance; no safety stock is needed"
        exit 411
    }
    if "`fillrate'" == "" {
        if `service' <= 0 | `service' >= 1 {
            di as err "service() must be strictly between 0 and 1"
            exit 411
        }
        scalar `z' = invnormal(`service')
    }
    else {
        if `fillrate' <= 0 | `fillrate' >= 1 {
            di as err "fillrate() must be strictly between 0 and 1"
            exit 411
        }
        mata: st_numscalar("`z'", _inv_zloss((1-`fillrate')*`d'*`review'/st_numscalar("`sig'")))
    }
    scalar `ss'  = `z'*`sig'
    scalar `S'   = `d'*`P' + `ss'
    scalar `els' = `sig'*(normalden(`z') - `z'*(1-normal(`z')))
    di _n as txt "Periodic-review (order-up-to) policy"
    di as txt "{hline 60}"
    _inv_row "Mean demand per period (d)" `dmean' `format'
    _inv_row "Std. dev. of demand per period" `dsd' `format'
    _inv_row "Review interval (T periods)" `review' `format'
    _inv_row "Lead time (L periods)" `leadtime' `format'
    di as txt "{hline 60}"
    _inv_row "Protection interval T + L" `P' `format'
    _inv_row "Std. dev. of demand over T + L" `sig' `format'
    _inv_row "Safety factor z" `z' `format'
    _inv_row "Safety stock" `ss' `format'
    _inv_row "Order-up-to level S = d(T+L) + safety stock" `S' `format'
    _inv_row "Average order size (dT)" `d'*`review' `format'
    _inv_row "Average inventory (dT/2 + safety stock)" `d'*`review'/2+`ss' `format'
    _inv_row "Cycle service level achieved" normal(`z') `format'
    _inv_row "Expected units short per review cycle" `els' `format'
    _inv_row "Fill rate" 1-`els'/(`d'*`review') `format'
    if "`holdcost'" != "" _inv_row "Holding cost per period" `holdcost'*(`d'*`review'/2+`ss') `format'
    di as txt "{hline 60}"
    di as txt "Each review: order S minus the inventory position (on hand + on order - backorders)."
    return scalar S      = `S'
    return scalar ss     = `ss'
    return scalar z      = `z'
    return scalar sigma  = `sig'
    return scalar eshort = `els'
end

/* ===================================================================== */
/* Newsvendor                                                             */
/* ===================================================================== */
program define _inv_newsvendor, rclass
    syntax [if] [in] , PRice(string) COST(string) [ SALVage(string)        ///
        SHORTage(string) NORMal(numlist min=2 max=2)                         ///
        UNIForm(numlist min=2 max=2 ascending) POISson(numlist max=1 >0)     ///
        MEAN(string) SD(string) GENerate(name) REPLACE BY(varname)           ///
        FRAME(name) Format(string) ]
    if "`format'" == "" local format "%14.3f"
    if "`salvage'" == ""  local salvage 0
    if "`shortage'" == "" local shortage 0
    local ds = ("`generate'" != "")
    if `ds' {
        if "`mean'" == "" | "`sd'" == "" {
            di as err "dataset mode requires mean() and sd() of normal demand"
            exit 198
        }
        foreach o in price cost salvage shortage mean sd {
            _inv_arg `"``o''"' `o' 1
        }
        marksample touse, novarlist
        if "`by'" != "" markout `touse' `by', strok
        local g `generate'
        _inv_newvars , stub(`g') list(cr q esales eleft elost profit) `replace'
        tempvar z
        quietly {
            gen double `g'_cr = ((`price')-(`cost')+(`shortage'))/((`price')-(`salvage')+(`shortage')) ///
                if `touse' & (`price') > (`cost') & (`cost') >= (`salvage') & (`sd') > 0
            gen double `z' = invnormal(`g'_cr)
            gen double `g'_q = (`mean') + `z'*(`sd') if `touse'
            gen double `g'_elost  = (`sd')*(normalden(`z') - `z'*(1-normal(`z'))) if `touse'
            gen double `g'_esales = (`mean') - `g'_elost if `touse'
            gen double `g'_eleft  = `g'_q - `g'_esales if `touse'
            gen double `g'_profit = (`price')*`g'_esales + (`salvage')*`g'_eleft ///
                - (`cost')*`g'_q - (`shortage')*`g'_elost if `touse'
        }
        label var `g'_cr     "Critical ratio"
        label var `g'_q      "Optimal order quantity"
        label var `g'_esales "Expected sales"
        label var `g'_eleft  "Expected leftover units"
        label var `g'_elost  "Expected lost sales"
        label var `g'_profit "Expected profit"
        _inv_badcount `g'_q `touse'
        di _n as txt "Newsvendor model solved for every observation; results in `g'_*"
        _inv_summary `g'_q `g'_esales `g'_elost `g'_profit, touse(`touse') by(`by') frame(`frame')
        return add
        exit
    }
    foreach o in price cost salvage shortage {
        _inv_arg `"``o''"' `o' 0
    }
    local nd = ("`normal'" != "") + ("`uniform'" != "") + ("`poisson'" != "")
    if `nd' != 1 {
        di as err "specify exactly one demand distribution: normal(mean sd), uniform(low high) or poisson(mean)"
        exit 198
    }
    if `price' <= `cost' | `cost' < `salvage' {
        di as err "require price > cost >= salvage"
        exit 411
    }
    tempname cu co cr q es el ls prof
    scalar `cu' = `price' - `cost' + `shortage'
    scalar `co' = `cost' - `salvage'
    scalar `cr' = `cu'/(`cu' + `co')
    if "`normal'" != "" {
        local mu : word 1 of `normal'
        local sg : word 2 of `normal'
        if `sg' <= 0 {
            di as err "normal() standard deviation must be positive"
            exit 411
        }
        local z = invnormal(`cr')
        scalar `q'  = `mu' + `z'*`sg'
        scalar `ls' = `sg'*(normalden(`z') - `z'*(1-normal(`z')))
        scalar `es' = `mu' - `ls'
        local dist "Normal(mean = `mu', sd = `sg')"
    }
    else if "`uniform'" != "" {
        local a : word 1 of `uniform'
        local b : word 2 of `uniform'
        local mu = (`a'+`b')/2
        scalar `q'  = `a' + `cr'*(`b'-`a')
        scalar `es' = `q' - (`q'-`a')^2/(2*(`b'-`a'))
        scalar `ls' = `mu' - `es'
        local dist "Uniform(`a', `b')"
    }
    else {
        local mu = `poisson'
        mata: st_numscalar("`q'", _inv_poisq(`mu', st_numscalar("`cr'")))
        mata: st_numscalar("`es'", _inv_poises(`mu', st_numscalar("`q'")))
        scalar `ls' = `mu' - `es'
        local dist "Poisson(mean = `mu')"
    }
    scalar `el'   = `q' - `es'
    scalar `prof' = `price'*`es' + `salvage'*`el' - `cost'*`q' - `shortage'*`ls'
    di _n as txt "Newsvendor (single-period) model, demand ~ `dist'"
    di as txt "{hline 60}"
    _inv_row "Underage cost Cu = price - cost + shortage" `cu' `format'
    _inv_row "Overage cost Co = cost - salvage" `co' `format'
    _inv_row "Critical ratio Cu/(Cu+Co)" `cr' `format'
    di as txt "{hline 60}"
    _inv_row "Optimal order quantity Q*" `q' `format'
    _inv_row "Expected sales" `es' `format'
    _inv_row "Expected leftover units" `el' `format'
    _inv_row "Expected lost sales" `ls' `format'
    _inv_row "Expected profit" `prof' `format'
    di as txt "{hline 60}"
    return scalar Q      = `q'
    return scalar cr     = `cr'
    return scalar esales = `es'
    return scalar eleft  = `el'
    return scalar elost  = `ls'
    return scalar profit = `prof'
end

/* ===================================================================== */
/* Multi-item EOQ under a capacity or budget constraint                   */
/* ===================================================================== */
program define _inv_multiitem, rclass
    syntax [if] [in] , Demand(varname numeric) ORDERcost(string)            ///
        HOLDcost(string) UNITuse(string) CAPacity(string) GENerate(name)       ///
        [ TYPE(string) BY(varname) FRAME(name) REPLACE Format(string) ]
    if "`format'" == "" local format "%14.2f"
    if "`type'" == "" local type max
    if !inlist("`type'", "max", "average") {
        di as err "type() must be max (sum of unituse x Q) or average (sum of unituse x Q/2)"
        exit 198
    }
    foreach o in ordercost holdcost unituse capacity {
        _inv_arg `"``o''"' `o' 1
    }
    marksample touse
    markout `touse' `demand'
    if "`by'" != "" markout `touse' `by', strok
    local g `generate'
    _inv_newvars , stub(`g') list(q q0 orders tc lambda) `replace'
    tempvar vS vH vW vC grp
    _inv_vec `vS' "`ordercost'" `touse'
    _inv_vec `vH' "`holdcost'"  `touse'
    _inv_vec `vW' "`unituse'"   `touse'
    _inv_vec `vC' "`capacity'"  `touse'
    quietly count if `touse' & (`demand' <= 0 | `vS' <= 0 | `vH' <= 0 | `vW' < 0 | `vC' <= 0 | ///
        missing(`vS', `vH', `vW', `vC'))
    if r(N) {
        di as err "demand, ordercost, holdcost and capacity must be positive and unituse non-negative (`r(N)' violation(s))"
        exit 411
    }
    if "`by'" != "" quietly egen long `grp' = group(`by') if `touse'
    else quietly gen long `grp' = 1 if `touse'
    foreach s in q q0 orders tc lambda {
        quietly gen double `g'_`s' = .
    }
    tempname RES
    mata: _inv_multi("`demand' `vS' `vH' `vW' `vC' `grp'", ///
        "`g'_q `g'_q0 `g'_orders `g'_tc `g'_lambda", "`touse'", ("`type'" == "average"), "`RES'")
    label var `g'_q      "Order quantity under the constraint"
    label var `g'_q0     "Unconstrained EOQ"
    label var `g'_orders "Orders per year"
    label var `g'_tc     "Annual ordering + holding cost"
    label var `g'_lambda "Shadow price of capacity (Lagrange multiplier)"
    local G = rowsof(`RES')
    di _n as txt "Multi-item EOQ with a shared `type' capacity constraint (Lagrangian method)"
    if `G' <= 40 {
        di as txt "{hline 92}"
        di as txt %8s "Group" %8s "Items" %14s "Capacity" %14s "Used" %12s "Lambda" %16s "Cost (EOQ)" %16s "Cost (constr.)"
        di as txt "{hline 92}"
        forvalues k = 1/`G' {
            di as res %8.0f `k' %8.0f `RES'[`k',1] %14.4g `RES'[`k',2] %14.4g `RES'[`k',3] ///
                %12.4g `RES'[`k',4] %16.2fc `RES'[`k',5] %16.2fc `RES'[`k',6]
        }
        di as txt "{hline 92}"
        if "`by'" != "" di as txt "Groups numbered in sort order of `by'."
    }
    local nfree 0
    forvalues k = 1/`G' {
        if `RES'[`k',4] == 0 local ++nfree
    }
    if `nfree' == `G' di as txt "Lambda = 0: the capacity is not binding, so every item orders its unconstrained EOQ."
    else if `nfree' di as txt "`nfree' of `G' group(s) have lambda = 0 (capacity not binding); the rest are constrained."
    else di as txt "Capacity binds in every group; lambda is the cost saving from one more unit of capacity."
    if "`by'" != "" {
        if "`frame'" == "" local frame invmodel_results
        if "`frame'" == c(frame) {
            di as err "frame() may not name the current frame"
            exit 198
        }
        capture frame drop `frame'
        frame put `by' `g'_tc `g'_lambda if `touse', into(`frame')
        frame `frame' {
            quietly gen long n_items = 1
            quietly collapse (sum) `g'_tc n_items (mean) `g'_lambda, by(`by')
        }
        di as txt "Group results are in frame " as res "`frame'"
        return local frame "`frame'"
    }
    return scalar groups = `G'
    return matrix groups_table = `RES'
end

/* ===================================================================== */
/* ABC classification                                                     */
/* ===================================================================== */
program define _inv_abc, rclass sortpreserve
    syntax [if] [in] [, VALue(varname numeric) USAGE(varname numeric)       ///
        UNITcost(varname numeric) CUToffs(numlist min=2 max=2 ascending >0 <100) ///
        BY(varname) GENerate(name) REPLACE FRAME(name) GRaph GRAPHOPTs(string asis) ]
    if "`value'" == "" & ("`usage'" == "" | "`unitcost'" == "") {
        di as err "specify value(), or both usage() and unitcost()"
        exit 198
    }
    if "`value'" != "" & "`usage'`unitcost'" != "" {
        di as err "specify value() or usage()/unitcost(), not both"
        exit 198
    }
    if "`cutoffs'" == "" local cutoffs 80 95
    local ca : word 1 of `cutoffs'
    local cb : word 2 of `cutoffs'
    if "`generate'" == "" local generate _abc
    _inv_newvars , stub(`generate') list(value cumshare class) `replace'
    marksample touse
    if "`value'" != "" markout `touse' `value'
    else markout `touse' `usage' `unitcost'
    if "`by'" != "" markout `touse' `by', strok
    tempvar val neg tot cum prev
    if "`value'" != "" quietly gen double `val' = `value' if `touse'
    else quietly gen double `val' = `usage'*`unitcost' if `touse'
    quietly count if `touse' & `val' < 0
    if r(N) {
        di as err "values must be non-negative"
        exit 411
    }
    quietly {
        gen double `neg' = -`val'
        bysort `touse' `by' (`neg'): gen double `cum' = sum(`val') if `touse'
        by `touse' `by': egen double `tot' = total(`val') if `touse'
        gen double `prev' = 100*(`cum' - `val')/`tot' if `touse'
        gen double `generate'_value    = `val' if `touse'
        gen double `generate'_cumshare = 100*`cum'/`tot' if `touse'
        gen str1   `generate'_class = cond(`prev' < `ca', "A", cond(`prev' < `cb', "B", "C")) if `touse'
    }
    label var `generate'_value    "Annual usage value"
    label var `generate'_cumshare "Cumulative % of value"
    label var `generate'_class    "ABC class"
    di _n as txt "ABC classification (A: first `ca'% of value, B: up to `cb'%, C: rest)"
    tabstat `generate'_value if `touse', by(`generate'_class) statistics(n sum) format(%16.2fc) nototal
    foreach c in A B C {
        quietly count if `touse' & `generate'_class == "`c'"
        return scalar n_`c' = r(N)
    }
    if "`by'" != "" {
        if "`frame'" == "" local frame invmodel_results
        if "`frame'" == c(frame) {
            di as err "frame() may not name the current frame"
            exit 198
        }
        capture frame drop `frame'
        tempvar a b c
        quietly gen byte `a' = `generate'_class == "A" if `touse'
        quietly gen byte `b' = `generate'_class == "B" if `touse'
        quietly gen byte `c' = `generate'_class == "C" if `touse'
        frame put `by' `a' `b' `c' `generate'_value if `touse', into(`frame')
        frame `frame' {
            rename (`a' `b' `c') (n_A n_B n_C)
            quietly collapse (sum) n_A n_B n_C `generate'_value, by(`by')
            rename `generate'_value total_value
        }
        di as txt "Class counts and total value for each value of `by' are in frame " as res "`frame'"
        return local frame "`frame'"
    }
    if "`graph'" != "" & "`by'" == "" {
        preserve
        quietly keep if `touse'
        gsort -`val'
        quietly gen double _pct_items = 100*_n/_N
        twoway (line `generate'_cumshare _pct_items, lcolor(navy) lwidth(medthick)), ///
            yline(`ca' `cb', lpattern(dash) lcolor(gs8)) ylabel(0(20)100)          ///
            xtitle("Cumulative % of items") ytitle("Cumulative % of usage value")   ///
            title("ABC (Pareto) analysis") `graphopts'
        restore
    }
end

/* ===================================================================== */
/* XYZ classification by demand variability                               */
/* ===================================================================== */
program define _inv_xyz, rclass sortpreserve
    syntax [if] [in] , DEMand(varname numeric) ITEM(varlist)                ///
        [ CUToffs(numlist min=2 max=2 ascending >0) GENerate(name) REPLACE ]
    if "`cutoffs'" == "" local cutoffs 0.5 1
    local cx : word 1 of `cutoffs'
    local cy : word 2 of `cutoffs'
    if "`generate'" == "" local generate _xyz
    _inv_newvars , stub(`generate') list(mean sd cv class) `replace'
    marksample touse
    markout `touse' `item', strok
    tempvar n tag
    quietly {
        bysort `touse' `item': egen double `generate'_mean = mean(`demand') if `touse'
        by `touse' `item': egen double `generate'_sd = sd(`demand') if `touse'
        by `touse' `item': gen long `n' = _N if `touse'
        gen double `generate'_cv = `generate'_sd/`generate'_mean if `touse' & `generate'_mean > 0 & `n' > 1
        gen str1 `generate'_class = cond(`generate'_cv <= `cx', "X", cond(`generate'_cv <= `cy', "Y", "Z")) ///
            if `touse' & !missing(`generate'_cv)
        by `touse' `item': gen byte `tag' = (_n == 1) & `touse'
    }
    label var `generate'_mean  "Mean demand per period (item)"
    label var `generate'_sd    "Std. dev. of demand (item)"
    label var `generate'_cv    "Coefficient of variation of demand"
    label var `generate'_class "XYZ class"
    di _n as txt "XYZ classification by coefficient of variation (X: CV <= `cx', Y: <= `cy', Z: above)"
    di as txt "One row per item:"
    tabulate `generate'_class if `tag'
    quietly count if `tag' & missing(`generate'_cv)
    if r(N) di as txt "(`r(N)' item(s) unclassified: a single period or zero mean demand)"
    foreach c in X Y Z {
        quietly count if `tag' & `generate'_class == "`c'"
        return scalar n_`c' = r(N)
    }
    di as txt "Cross with ABC classes, for example: tabulate _abc_class _xyz_class"
end

/* ===================================================================== */
version 16
mata:

/* standard normal loss function and its inverse */
real colvector _inv_loss(real colvector z)
{
    return(normalden(z) - z :* (1 :- normal(z)))
}

real scalar _inv_zloss(real scalar target)
{
    real scalar lo, hi, mid, k
    if (target >= .) return(.)
    if (target <= 0) return(8)
    lo = -8
    hi = 8
    if (target >= _inv_loss(lo)) return(lo)
    for (k = 1; k <= 200; k++) {
        mid = (lo + hi) / 2
        if (_inv_loss(mid) > target) lo = mid
        else hi = mid
        if (hi - lo < 1e-12) break
    }
    return((lo + hi) / 2)
}

void _inv_zloss_var(string scalar tv, string scalar zv, string scalar touse)
{
    real colvector t, z
    real scalar i
    t = st_data(., tv, touse)
    z = J(rows(t), 1, .)
    for (i = 1; i <= rows(t); i++) z[i] = _inv_zloss(t[i])
    st_store(., zv, touse, z)
}

/* (Q,R): mode 1 = shortage cost (Hadley-Whitin); mode 2 = fill rate */
real rowvector _inv_qr_core(real scalar mode, real scalar D, real scalar S,
        real scalar H, real scalar mu, real scalar sd, real scalar p)
{
    real scalar Q, Qn, z, a, n, it, R
    if (D <= 0 | S <= 0 | H <= 0 | sd <= 0 | mu < 0 | p >= . | p <= 0) return(J(1, 11, .))
    Q = sqrt(2 * D * S / H)
    it = 0
    if (mode == 1) {
        for (it = 1; it <= 500; it++) {
            a = Q * H / (p * D)
            z = (a < 1 ? invnormal(1 - a) : -8)
            n = sd * _inv_loss(z)
            Qn = sqrt(2 * D * (S + p * n) / H)
            if (abs(Qn - Q) <= 1e-10 * Q) {
                Q = Qn
                break
            }
            Q = Qn
        }
        a = Q * H / (p * D)
        z = (a < 1 ? invnormal(1 - a) : -8)
    }
    else {
        if (p >= 1) return(J(1, 11, .))
        z = _inv_zloss((1 - p) * Q / sd)
    }
    n = sd * _inv_loss(z)
    R = mu + z * sd
    return((Q, R, R - mu, n, 1 - normal(z), 1 - n / Q, S * D / Q,
            H * (Q / 2 + R - mu), (mode == 1 ? p * D * n / Q : 0),
            S * D / Q + H * (Q / 2 + R - mu) + (mode == 1 ? p * D * n / Q : 0), it))
}

void _inv_qr_var(real scalar mode, string scalar invars, string scalar outvars,
                 string scalar touse)
{
    real matrix X, Y
    real rowvector r
    real scalar i
    X = st_data(., tokens(invars), touse)
    Y = J(rows(X), 10, .)
    for (i = 1; i <= rows(X); i++) {
        if (hasmissing(X[i, .])) continue
        r = _inv_qr_core(mode, X[i, 1], X[i, 2], X[i, 3], X[i, 4], X[i, 5], X[i, 6])
        Y[i, .] = r[|1 \ 10|]
    }
    st_store(., tokens(outvars), touse, Y)
}

/* Poisson newsvendor */
real scalar _inv_poisq(real scalar mu, real scalar cr)
{
    real scalar k
    k = 0
    while (poisson(mu, k) < cr) k++
    return(k)
}

real scalar _inv_poises(real scalar mu, real scalar q)
{
    real scalar j, s
    s = 0
    for (j = 0; j < q; j++) s = s + 1 - poisson(mu, j)
    return(s)
}

/* multi-item EOQ with a shared constraint, one Lagrange multiplier per group */
void _inv_multi(string scalar invars, string scalar outvars, string scalar touse,
                real scalar avg, string scalar resname)
{
    real matrix X, Y, RES
    real colvector D, S, H, W, C, g, idx, perm, q, q0
    real scalar n, s, e, G, lam, lo, hi, cap, k, f, used, wt

    X = st_data(., tokens(invars), touse)
    n = rows(X)
    Y = J(n, 5, .)
    perm = order(X[., 6], 1)
    RES = J(0, 6, .)
    wt = (avg ? 0.5 : 1)
    s = 1
    while (s <= n) {
        e = s
        while (e < n) {
            if (X[perm[e + 1], 6] != X[perm[s], 6]) break
            e++
        }
        idx = perm[|s \ e|]
        D = X[idx, 1]; S = X[idx, 2]; H = X[idx, 3]; W = X[idx, 4]
        cap = X[idx[1], 5]
        q0 = sqrt(2 * D :* S :/ H)
        used = wt * (W' * q0)
        lam = 0
        q = q0
        if (used > cap) {
            lo = 0
            hi = 1
            for (k = 1; k <= 200; k++) {
                f = wt * (W' * sqrt(2 * D :* S :/ (H + 2 * hi * wt * W)))
                if (f <= cap) break
                hi = hi * 2
            }
            for (k = 1; k <= 200; k++) {
                lam = (lo + hi) / 2
                f = wt * (W' * sqrt(2 * D :* S :/ (H + 2 * lam * wt * W)))
                if (f > cap) lo = lam
                else hi = lam
                if (hi - lo <= 1e-12 * max((1, hi))) break
            }
            lam = hi
            q = sqrt(2 * D :* S :/ (H + 2 * lam * wt * W))
            used = wt * (W' * q)
        }
        Y[idx, .] = (q, q0, D :/ q, D :* S :/ q + H :* q / 2, J(rows(idx), 1, lam))
        RES = RES \ (rows(idx), cap, used, lam, sum(D :* S :/ q0 + H :* q0 / 2), sum(D :* S :/ q + H :* q / 2))
        s = e + 1
    }
    st_store(., tokens(outvars), touse, Y)
    G = rows(RES)
    st_matrix(resname, RES)
    st_matrixcolstripe(resname, (J(6, 1, ""), ("items" \ "capacity" \ "used" \ "lambda" \ "cost_eoq" \ "cost_constrained")))
}

end
