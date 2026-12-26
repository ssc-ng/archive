*! ardl3_estat 1.0.0  23dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
program define ardl3_estat
    version 14.0
    if ("`e(cmd)'" != "ardl3") error 301
    gettoken sub rest : 0, parse(" ,")
    local own bounds cases lrtest screen power diagnostics multipliers order
    local ok : list sub in own
    if (`ok') ardl3 `sub' `rest'
    else estat_default `0'
end
