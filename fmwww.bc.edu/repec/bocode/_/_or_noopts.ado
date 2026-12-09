*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Internal: removes nosteps, nosensitivity and nodual from an option list before -syntax-
program define _or_noopts, sclass
    version 14.0
    local s `" `0' "'
    local fst 0
    local fse 0
    local fdu 0
    local t = ustrregexra(`"`s'"', "(?<=[\s,])nost(e|ep|eps)?(?=[\s,])", " ")
    if `"`t'"' != `"`s'"' local fst 1
    local s `"`t'"'
    local t = ustrregexra(`"`s'"', "(?<=[\s,])nosens[a-z]*(?=[\s,])", " ")
    if `"`t'"' != `"`s'"' local fse 1
    local s `"`t'"'
    local t = ustrregexra(`"`s'"', "(?<=[\s,])nodual(?=[\s,])", " ")
    if `"`t'"' != `"`s'"' local fdu 1
    local s `"`t'"'
    sreturn clear
    sreturn local rest `"`s'"'
    sreturn local nosteps "`fst'"
    sreturn local nosens "`fse'"
    sreturn local nodual "`fdu'"
end
