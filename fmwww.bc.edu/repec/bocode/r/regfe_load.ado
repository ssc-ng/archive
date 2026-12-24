*! regfe_load 2.0.1 17dec2026
*! Locate the regfe native plugin and return its path in r(plugin_path).
*! The caller defines `program regfe_plugin, plugin using(...)` itself, because
*! Stata drops programs defined inside a subprogram when it returns.
program define regfe_load, rclass
    version 16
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
            return local plugin_path `"`r(fn)'"'
            return local plugin_name "`candidate'"
            return local plugin_os "`os_tag'"
            return local plugin_arch "`arch_tag'"
            exit
        }
    }

    di as error "regfe: native plugin for `c(os)' (`arch_tag') not found on the adopath."
    di as error "Looked for `specific' and `generic'."
    di as error "Build it from regfe_rust/ (cargo build --release on the target OS,"
    di as error "or run regfe_rust/build_plugins.ps1 on Windows) and copy the"
    di as error "shared library to one of these names on the ado-path."
    exit 601
end
