*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Internal: validates engine() for the orstata commands
program define _or_engine, sclass
    version 14.0
    args eng
    local eng = lower(trim("`eng'"))
    if "`eng'" == "" local eng "mata"
    if !inlist("`eng'", "mata", "python") {
        di as err "{bf:engine()} must be {bf:mata} or {bf:python}"
        exit 198
    }
    local pyfile ""
    if "`eng'" == "python" {
        if c(stata_version) < 16 {
            di as err "{bf:engine(python)} requires Stata 16 or later with Python integration"
            exit 198
        }
        capture findfile orstata_engine.py
        if _rc {
            di as err "orstata_engine.py was not found on the ado-path; reinstall the orstata package"
            exit 601
        }
        local pyfile `"`r(fn)'"'
    }
    sreturn clear
    sreturn local engine "`eng'"
    sreturn local pyfile `"`pyfile'"'
end
