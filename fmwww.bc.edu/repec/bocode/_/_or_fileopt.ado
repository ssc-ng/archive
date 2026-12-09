*! version 2.0.4  06dec2026
*! Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
*! Internal: parses "filename [, replace]" options for the orstata commands
program define _or_fileopt, sclass
    version 14.0
    syntax anything(name=fname id="filename") [, REPLACE DTA]
    local fname `fname'
    if "`dta'" != "" {
        * like -save-: add .dta only when the file name has no extension (e.g. tempfiles end in .tmp)
        if !regexm(`"`fname'"', "[.][^./\\:]*$") local fname `"`fname'.dta"'
    }
    sreturn clear
    sreturn local file `"`fname'"'
    sreturn local replace "`replace'"
end
