*! xtpsvarcsd 1.0.0  16dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com, github.com/merwanroudane
*! Panel VAR and structural panel VAR models under cross-sectional dependence
program define xtpsvarcsd, rclass
    version 14.0
    if (strtrim(`"`0'"') == "" | substr(strtrim(`"`0'"'), 1, 1) == ",") {
        if ("`e(cmd)'" != "xtpsvarcsd") {
            di as txt "xtpsvarcsd needs a subcommand; see {help xtpsvarcsd}"
            exit 198
        }
        di as txt "Last results: " as res "xtpsvarcsd `e(subcmd)'" as txt ". Use {cmd:xtpsvarcsd table} or {cmd:xtpsvarcsd plot}."
        exit
    }
    gettoken sub rest : 0, parse(" ,")
    local all csd lagsel factors pool fmvar svar proxy causality hbayes s4 index tvp table plot
    local hit
    foreach s of local all {
        if ("`sub'" == "`s'") local hit `s'
    }
    if ("`hit'" == "") {
        local n = strlen("`sub'")
        foreach s of local all {
            if (substr("`s'", 1, `n') == "`sub'" & `n' >= 3) local hit `hit' `s'
        }
    }
    if (`: word count `hit'' != 1) {
        di as err `"`sub' is not a subcommand of xtpsvarcsd"'
        di as err "use one of: `all'"
        exit 199
    }
    _xtpsvarcsd_`hit' `rest'
    return add
end
