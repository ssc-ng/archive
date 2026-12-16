*! _xtvol_vceparse 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
program define _xtvol_vceparse, sclass
    version 15
    local v = lower(trim(`"`0'"'))
    gettoken v1 v2 : v, parse(" ,")
    local v2 = trim("`v2'")
    local dkl -1
    local breps 0
    if inlist("`v1'", "bootstrap", "boot", "bs") {
        local 0 `"`v2'"'
        syntax [, REPs(integer 999) TYPe(string) SCHeme(string) BLOCKlen(integer 0) ///
            WINSorize(real 0) SEED(string) ]
        if `reps' < 20 {
            di as err "vce(bootstrap): reps() must be at least 20"
            exit 198
        }
        if `reps' < 999 {
            di as txt "(note: " as res `reps' as txt " bootstrap replications; at least 999 are " ///
                "recommended for percentile intervals)"
        }
        if inlist("`type'", "", "residual", "resid", "filtered") {
            local vtype 5
        }
        else if inlist("`type'", "units", "unit", "panel", "cluster") {
            local vtype 6
        }
        else {
            di as err "vce(bootstrap, type()) must be residual or units"
            exit 198
        }
        local scheme = lower("`scheme'")
        if inlist("`scheme'", "", "iid")       local bscheme 1
        else if "`scheme'" == "block"           local bscheme 2
        else if "`scheme'" == "wild"            local bscheme 3
        else {
            di as err "vce(bootstrap, scheme()) must be iid, block or wild"
            exit 198
        }
        if `vtype' == 6 & `bscheme' != 1 {
            di as err "scheme() applies to type(residual); type(units) resamples whole panels"
            exit 198
        }
        if `blocklen' < 0 {
            di as err "vce(bootstrap, blocklen()) must be nonnegative"
            exit 198
        }
        if `winsorize' < 0 | (`winsorize' > 0 & `winsorize' < 1) {
            di as err "vce(bootstrap, winsorize(#)): # is a cut-off in standard deviations, >= 1"
            exit 198
        }
        local sname : word `bscheme' of iid block wild
        if `vtype' == 5 {
            local vcelab "bootstrap (filtered residual, `sname' dates resampled jointly; `reps' reps)"
        }
        else local vcelab "bootstrap (panel units resampled; `reps' reps)"
        sreturn local vtype   `vtype'
        sreturn local dkl     -1
        sreturn local vcetype "Bootstrap"
        sreturn local vcelab  `vcelab'
        sreturn local breps   `reps'
        sreturn local bscheme `bscheme'
        sreturn local bsname  `sname'
        sreturn local blen    `blocklen'
        sreturn local bwins   `winsorize'
        sreturn local bseed   `seed'
        exit
    }
    if inlist("`v1'", "", "oim") {
        local vtype 1
        local vcetype ""
        local vcelab "oim"
    }
    else if "`v1'" == "opg" {
        local vtype 2
        local vcetype "OPG"
        local vcelab "opg"
    }
    else if inlist("`v1'", "robust", "r", "cluster") {
        local vtype 3
        local vcetype "Robust"
        local vcelab "robust (clustered by panel)"
    }
    else if inlist("`v1'", "dk", "driscoll", "driscollkraay", "scc") {
        local vtype 4
        local vcetype "DK"
        local vcelab "Driscoll-Kraay (cross-section dependence robust)"
        if "`v2'" != "" {
            capture confirm integer number `v2'
            if _rc | `v2' < 0 {
                di as err "vce(dk #): # must be a nonnegative integer"
                exit 198
            }
            local dkl `v2'
        }
    }
    else {
        di as err "vce() not allowed; use oim, opg, robust, dk [#] or bootstrap [, reps(#) type()]"
        exit 198
    }
    sreturn local vtype   `vtype'
    sreturn local dkl     `dkl'
    sreturn local vcetype `vcetype'
    sreturn local vcelab  `vcelab'
    sreturn local breps   0
    sreturn local bscheme 1
    sreturn local bsname  iid
    sreturn local blen    0
    sreturn local bwins   0
    sreturn local bseed   ""
end
