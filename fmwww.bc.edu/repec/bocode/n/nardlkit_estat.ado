*! nardlkit_estat 1.0.0  23dec2026
*! Author: Dr Merwan Roudane, merwanroudane920@gmail.com
program define nardlkit_estat
    version 14.0
    if ("`e(cmd)'" != "nardlkit") error 301
    gettoken sub rest : 0, parse(" ,")
    local own bounds symmetry multipliers innov lp protocol diagnostics compare lags drift partial speed decompose robust rolling threshold adjustment causality unitroot regimes
    local ok : list sub in own
    if (`ok') nardlkit `sub' `rest'
    else estat_default `0'
end
