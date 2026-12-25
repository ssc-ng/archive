*! regfe_load 2.2.0 24dec2026
*! Locate the regfe native plugin and return its path in r(plugin_path).
*! The caller defines `program regfe_plugin, plugin using(...)` itself, because
*! Stata drops programs defined inside a subprogram when it returns.
program define regfe_load, rclass
    if c(stata_version) >= 19 version 19
    else version 16
    local os_tag ""
    local arch_tag ""
    local machine = lower("`c(machine_type)'")

    if "`c(os)'" == "Windows" {
        local os_tag "windows"
        local arch_tag "x86_64"
    }
    else if "`c(os)'" == "MacOSX" {
        local os_tag "macos"
        if strpos("`machine'", "arm") | strpos("`machine'", "aarch") ///
                | strpos("`machine'", "apple silicon") {
            local arch_tag "arm64"
        }
        else {
            local arch_tag "x86_64"
        }
    }
    else {
        local os_tag "linux"
        if strpos("`machine'", "arm") | strpos("`machine'", "aarch") {
            local arch_tag "aarch64"
        }
        else {
            local arch_tag "x86_64"
        }
    }

    local specific "regfe_`os_tag'_`arch_tag'.plugin"
    local generic "regfe_`os_tag'.plugin"
    local candidates `specific' `generic'

    foreach candidate of local candidates {
        capture findfile `candidate'
        if _rc == 0 {
            local resolved `"`r(fn)'"'
            local selected "`candidate'"
            continue, break
        }
    }

    if `"`resolved'"' == "" {
        di as error "regfe: native plugin for `c(os)' (`arch_tag') not found on the adopath."
        di as error "Looked for `specific' and `generic'."
        exit 601
    }
    return local plugin_path `"`resolved'"'
    return local plugin_name "`selected'"
    return local plugin_os "`os_tag'"
    return local plugin_arch "`arch_tag'"
end
