*! sriinei_dic.ado v1.0.0  04dec2026
*! Diccionario de variables de las bases .dta de una carpeta y sus subcarpetas
*! (por ejemplo, las descargadas con sriinei).
*! Autor: Andres Talavera Cuya
*! Licencia: GNU GPL v3 (https://www.gnu.org/licenses/gpl-3.0.txt)
*! No es un producto oficial del INEI. Ayuda: help sriinei_dic
program define sriinei_dic, rclass
    version 14.0
    syntax , CARpeta(string) [ EXcel(string) REPLACE APPEND            ///
        BUScar(string) GRUpo(string) CODIFicacion(string)                 ///
        ESTadisticas SAVing(string) CLEAR ]

    * ------------------------------------------------------------------
    * Validar opciones (antes de tocar nada)
    * ------------------------------------------------------------------
    if "`replace'" != "" & "`append'" != "" {
        di as error "use replace o append, no ambas"
        exit 198
    }
    if "`append'" != "" & `"`excel'`saving'"' == "" {
        di as error "append requiere excel() o saving()"
        exit 198
    }

    _sriinei_dic_ruta `"`carpeta'"'
    local carpeta `"`r(ruta)'"'
    mata: st_local("existe", strofreal(direxists(st_local("carpeta"))))
    if !`existe' {
        di as error `"carpeta `carpeta' no encontrada"'
        exit 601
    }
    if `"`grupo'"' == "" {
        local grupo = substr(`"`carpeta'"', strrpos(`"`carpeta'"', "/") + 1, .)
    }
    local grupo = substr(`"`grupo'"', 1, 80)

    if "`codificacion'" == "" local codificacion "windows-1252"
    capture local prueba = ustrfrom("a", "`codificacion'", 1)
    if _rc | "`prueba'" != "a" {
        di as error "codificacion(`codificacion') no es una codificacion valida"
        di as error "  ejemplos: windows-1252, latin1, ibm850"
        exit 198
    }

    if `"`buscar'"' != "" {
        capture local prueba = ustrregexm("a", `"`buscar'"')
        if _rc {
            di as error `"buscar(`buscar') no es una expresion regular valida"'
            exit 198
        }
        * sin tildes: se compara contra nombres y etiquetas sin tildes
        local patron = ustrregexra(ustrnormalize(`"`buscar'"', "nfd"), "\p{Mn}", "")
    }

    if `"`excel'"' != "" {
        _sriinei_dic_ruta `"`excel'"'
        local excel `"`r(ruta)'"'
        local nom = substr(`"`excel'"', strrpos(`"`excel'"', "/") + 1, .)
        if strpos(`"`nom'"', ".") == 0 local excel `"`excel'.xlsx"'
        local ext = lower(substr(`"`excel'"', strrpos(`"`excel'"', ".") + 1, .))
        if !inlist("`ext'", "xlsx", "xls") {
            di as error "excel() debe terminar en .xlsx o .xls"
            exit 198
        }
        capture confirm file `"`excel'"'
        if !_rc & "`replace'`append'" == "" {
            di as error `"`excel' ya existe; use replace o append"'
            exit 602
        }
    }
    if `"`saving'"' != "" {
        _sriinei_dic_ruta `"`saving'"'
        local saving `"`r(ruta)'"'
        local nom = substr(`"`saving'"', strrpos(`"`saving'"', "/") + 1, .)
        if strpos(`"`nom'"', ".") == 0 local saving `"`saving'.dta"'
        capture confirm file `"`saving'"'
        if !_rc & "`replace'`append'" == "" {
            di as error `"`saving' ya existe; use replace o append"'
            exit 602
        }
    }

    * ------------------------------------------------------------------
    * Recorrer las bases
    * ------------------------------------------------------------------
    _sriinei_dic_dta `"`carpeta'"'
    local archivos `"`r(archivos)'"'

    if "`clear'" == "" preserve

    tempname pb pv pe
    tempfile t_bases t_vars t_val t_err
    quietly postfile `pb' str80 grupo str40 modulo str120 base long n_obs ///
        long n_vars str244 etiqueta_base str244 archivo using `t_bases'
    quietly postfile `pv' str80 grupo str40 modulo str120 base int posicion ///
        str32 variable str10 tipo str16 formato str244 etiqueta           ///
        str32 etiq_valores double n_con_valor str2 encontrada               ///
        str244 archivo using `t_vars'
    quietly postfile `pe' str80 grupo str244 archivo int rc ///
        str244 mensaje using `t_err'

    local vistos "|"
    local hay_val 0
    local nb 0
    local ne 0
    local largo = strlen(`"`carpeta'"')
    di as text _n `"Diccionario de `carpeta'"'
    foreach f of local archivos {
        if `"`f'"' == `"`saving'"' continue
        local rel = substr(`"`f'"', `largo' + 2, .)
        local nombre = substr(`"`f'"', strrpos(`"`f'"', "/") + 1, .)
        local mod ""
        if ustrregexm(`"`rel'"', "([0-9]+-[Mm]odulo[0-9]+)") {
            local mod = ustrregexs(1)
        }
        else if strrpos(`"`rel'"', "/") {
            local mod = substr(`"`rel'"', 1, strrpos(`"`rel'"', "/") - 1)
        }
        else local mod "."
        * la misma base repetida dentro del mismo modulo: una sola vez
        local clave `"|`mod'/`nombre'|"'
        if strpos(`"`vistos'"', `"`clave'"') continue

        capture quietly describe using `"`f'"'
        local rc = _rc
        if !`rc' {
            local nobs = r(N)
            local nvars = r(k)
            if "`estadisticas'" != "" capture quietly use `"`f'"', clear
            else {
                capture quietly use in 1 using `"`f'"', clear
                if _rc capture quietly use if 0 using `"`f'"', clear
            }
            local rc = _rc
        }
        if `rc' {
            post `pe' (`"`grupo'"') (`"`rel'"') (`rc') ///
                ("no se pudo leer como base de Stata")
            local ++ne
            di as error `"   `rel': no se pudo leer (r(`rc'))"'
            continue
        }
        * diccionarios guardados antes con saving(): no son bases
        local esdic : char _dta[sriinei_dic]
        if "`esdic'" != "" continue

        local vistos `"`vistos'`mod'/`nombre'|"'
        local ++nb
        di as text `"   `rel'"' as result "  `nobs' obs, `nvars' vars"

        local etqb : data label
        if ustrinvalidcnt(`"`etqb'"') {
            local etqb = ustrfrom(`"`etqb'"', "`codificacion'", 1)
        }
        post `pb' (`"`grupo'"') (`"`mod'"') (`"`nombre'"') (`nobs') ///
            (`nvars') (`"`etqb'"') (`"`rel'"')

        if c(k) > 0 {
            local pos 0
            foreach v of varlist _all {
                local ++pos
                local tipo : type `v'
                local fmt  : format `v'
                local etq  : variable label `v'
                if ustrinvalidcnt(`"`etq'"') {
                    local etq = ustrfrom(`"`etq'"', "`codificacion'", 1)
                }
                local vlab : value label `v'
                local nval = .
                if "`estadisticas'" != "" {
                    quietly count if !missing(`v')
                    local nval = r(N)
                }
                local marca ""
                if `"`buscar'"' != "" {
                    * sin distinguir mayusculas ni tildes
                    local etq0 = ustrregexra(ustrnormalize(`"`etq'"', "nfd"), "\p{Mn}", "")
                    if ustrregexm("`v'", `"`patron'"', 1) | ///
                       ustrregexm(`"`etq0'"', `"`patron'"', 1) {
                        local marca "si"
                    }
                }
                post `pv' (`"`grupo'"') (`"`mod'"') (`"`nombre'"') (`pos') ///
                    ("`v'") ("`tipo'") ("`fmt'") (`"`etq'"') ("`vlab'")    ///
                    (`nval') ("`marca'") (`"`rel'"')
            }
        }

        * etiquetas de valores de esta base
        capture quietly uselabel, clear
        if !_rc & _N > 0 {
            quietly replace label = ustrfrom(label, "`codificacion'", 1) ///
                if ustrinvalidcnt(label) > 0
            capture drop trunc
            rename lname etiq_valores
            rename value valor
            rename label texto
            quietly gen grupo  = `"`grupo'"'
            quietly gen modulo = `"`mod'"'
            quietly gen base   = `"`nombre'"'
            order grupo modulo base etiq_valores valor texto
            if `hay_val' quietly append using `t_val'
            quietly save `t_val', replace
            local hay_val 1
        }
    }
    postclose `pb'
    postclose `pv'
    postclose `pe'

    if `nb' == 0 & `ne' == 0 {
        di as error `"no se encontraron bases .dta en `carpeta'"'
        exit 2000
    }

    * ------------------------------------------------------------------
    * Resultados
    * ------------------------------------------------------------------
    quietly use `t_vars', clear
    if "`estadisticas'" == "" drop n_con_valor
    _sriinei_dic_etiquetas
    _sriinei_dic_orden posicion
    quietly save `t_vars', replace
    local nv = _N
    quietly count if encontrada == "si"
    local nc = r(N)
    local lista ""
    if `nc' {
        quietly levelsof variable if encontrada == "si", local(lista) clean
    }

    if `"`excel'"' != "" {
        local primera primera
        foreach h in bases variables valores errores {
            if "`h'" == "valores" & !`hay_val' continue
            if "`h'" == "errores" & !`ne' continue
            if "`h'" == "bases"     quietly use `t_bases', clear
            if "`h'" == "variables" quietly use `t_vars', clear
            if "`h'" == "valores"   quietly use `t_val', clear
            if "`h'" == "errores"   quietly use `t_err', clear
            if _N == 0 continue
            if "`h'" == "bases"   _sriinei_dic_orden
            if "`h'" == "valores" _sriinei_dic_orden "etiq_valores valor"
            if "`h'" == "errores" _sriinei_dic_orden
            _sriinei_dic_hoja using `"`excel'"', hoja(`h') `primera' `append'
            local primera ""
        }
        di as text `"Excel: "' as result `"`excel'"'
    }

    if `"`saving'"' != "" {
        quietly use `t_vars', clear
        capture confirm file `"`saving'"'
        if !_rc & "`append'" != "" {
            quietly append using `"`saving'"'
            _sriinei_dic_orden posicion
        }
        char _dta[sriinei_dic] "1"
        label data "Diccionario de variables (sriinei_dic)"
        quietly save `"`saving'"', replace
        di as text `"Base:  "' as result `"`saving'"'
    }

    di as text _n "Bases: " as result `nb' as text "   variables: " ///
        as result `nv' as text "   no legibles: " as result `ne'
    if `"`buscar'"' != "" {
        quietly use `t_vars', clear
        if `nc' {
            di as text `"Variables encontradas con "`buscar'":"'
            list modulo base variable etiqueta if encontrada == "si", ///
                noobs abbreviate(12) separator(0)
        }
        else di as text `"No se encontraron variables con "`buscar'""'
    }

    if "`clear'" != "" {
        quietly use `t_vars', clear
        char _dta[sriinei_dic] "1"
        label data "Diccionario de variables (sriinei_dic)"
    }

    return local variables_encontradas `"`lista'"'
    return local grupo    `"`grupo'"'
    return local carpeta  `"`carpeta'"'
    if `"`excel'"'  != "" return local excel  `"`excel'"'
    if `"`saving'"' != "" return local saving `"`saving'"'
    return scalar N_bases     = `nb'
    return scalar N_variables = `nv'
    return scalar N_errores   = `ne'
    return scalar N_encontradas = `nc'
end

* Barras / y sin "/" final
program define _sriinei_dic_ruta, rclass
    args ruta
    local ruta = subinstr(`"`ruta'"', "\", "/", .)
    while strlen(`"`ruta'"') > 1 & substr(`"`ruta'"', -1, 1) == "/" ///
        & !ustrregexm(`"`ruta'"', "^[A-Za-z]:/$") {
        local ruta = substr(`"`ruta'"', 1, strlen(`"`ruta'"') - 1)
    }
    return local ruta `"`ruta'"'
end

* Busca *.dta en la carpeta y sus subcarpetas (sin bak.stunicode)
program define _sriinei_dic_dta, rclass
    args carpeta
    local encontrados ""
    local fs : dir `"`carpeta'"' files "*.dta", respectcase
    foreach f of local fs {
        local encontrados `"`encontrados' "`carpeta'/`f'""'
    }
    local ds : dir `"`carpeta'"' dirs "*", respectcase
    foreach d of local ds {
        if lower(`"`d'"') == "bak.stunicode" continue
        _sriinei_dic_dta `"`carpeta'/`d'"'
        local encontrados `"`encontrados' `r(archivos)'"'
    }
    return local archivos `"`encontrados'"'
end

* Orden: grupo, numero de encuesta y de modulo (numerico), base, ...
program define _sriinei_dic_orden
    args resto
    capture confirm variable modulo
    if _rc {
        sort grupo archivo
        exit
    }
    tempvar c m
    local re "^([0-9]+)-[Mm]odulo([0-9]+)$"
    quietly gen double `c' = real(ustrregexs(1)) if ustrregexm(modulo, "`re'")
    quietly gen double `m' = real(ustrregexs(2)) if ustrregexm(modulo, "`re'")
    sort grupo `c' `m' modulo base `resto'
end

* Escribe una hoja de Excel con los datos en memoria; con append agrega
* las filas a las que ya tiene la hoja
program define _sriinei_dic_hoja
    syntax using/, hoja(string) [ primera append ]
    local existe 0
    capture confirm file `"`using'"'
    if !_rc local existe 1
    if "`append'" != "" & `existe' {
        tempfile nuevo
        quietly save `nuevo'
        local num ""
        foreach v of varlist _all {
            capture confirm numeric variable `v'
            if !_rc local num `num' `v'
        }
        capture quietly import excel using `"`using'"', sheet("`hoja'") ///
            firstrow allstring clear
        if !_rc {
            foreach v of local num {
                capture confirm string variable `v'
                if !_rc quietly destring `v', replace force
            }
            quietly append using `nuevo'
            if "`hoja'" == "variables" _sriinei_dic_orden posicion
            else if "`hoja'" == "valores" _sriinei_dic_orden "etiq_valores valor"
            else _sriinei_dic_orden
        }
        else quietly use `nuevo', clear
    }
    if ("`primera'" != "" & "`append'" == "") | !`existe' local modo replace
    else local modo sheetreplace
    quietly export excel using `"`using'"', sheet("`hoja'") ///
        firstrow(variables) `modo'
end

program define _sriinei_dic_etiquetas
    label variable grupo        "Grupo (p. ej. anio)"
    label variable modulo       "Modulo (COD-ModuloN) o subcarpeta"
    label variable base         "Archivo .dta"
    label variable posicion     "Posicion de la variable en la base"
    label variable variable     "Nombre de la variable"
    label variable tipo         "Tipo de almacenamiento"
    label variable formato      "Formato"
    label variable etiqueta     "Etiqueta de la variable"
    label variable etiq_valores "Etiqueta de valores asignada"
    label variable encontrada     "si = nombre o etiqueta cumple buscar()"
    label variable archivo      "Ruta relativa a carpeta()"
    capture label variable n_con_valor "Observaciones no vacias"
end
