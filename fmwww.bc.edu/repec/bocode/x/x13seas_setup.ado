*! x13seas_setup 1.0.0  26dec2026
*! Download the free X-13ARIMA-SEATS program (needed only once)
program define x13seas_setup
    version 17.0
    local base "https://raw.githubusercontent.com/x13org/x13prebuilt/master/v1.1.57"
    local root `"`c(sysdir_personal)'"'
    if substr(`"`root'"', 1, 1) == "~" {
        local home : environment HOME
        local root = `"`home'"' + substr(`"`root'"', 2, .)
    }
    * create PERSONAL (and its parent) if they do not exist
    mata: x13s_mkdirs(st_local("root"))
    local dir `"`root'x13"'
    capture mkdir `"`dir'"'
    local here "`c(pwd)'"
    quietly cd `"`dir'"'

    capture noisily {
        if "`c(os)'" == "Windows" {
            copy "`base'/windows/x13ashtml.zip" "x13ashtml.zip", replace
            unzipfile "x13ashtml.zip", replace
        }
        else if "`c(os)'" == "MacOSX" {
            local arch 64
            if strpos("`c(machine_type)'", "Apple") local arch arm64
            copy "`base'/mac/`arch'/x13ashtml.tar.gz" "x13ashtml.tar.gz", replace
            shell tar xzf x13ashtml.tar.gz
            shell chmod +x x13ashtml/bin/x13ashtml
        }
        else {
            copy "`base'/linux/64/x13ashtml" "x13ashtml", replace
            shell chmod +x x13ashtml
        }
    }
    local rc = _rc
    quietly cd `"`here'"'
    if `rc' exit `rc'
    display as result `"X-13 installed in `dir'"'
end

version 17.0
mata:
void x13s_mkdirs(string scalar path)
{
    string scalar p
    real scalar i

    p = subinstr(path, "\", "/")
    for (i = 2; i <= strlen(p); i++) {
        if (substr(p, i, 1) == "/" & substr(p, i - 1, 1) != ":") {
            if (!direxists(substr(p, 1, i - 1))) (void) _mkdir(substr(p, 1, i - 1))
        }
    }
}
end
