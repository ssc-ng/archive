*! sriinei.ado v1.1.0  04dec2026
*! Descarga modulos de microdatos del portal SRIENAHO del INEI (Peru).
*! Autor: Andres Talavera Cuya
*! Licencia: GNU GPL v3 (https://www.gnu.org/licenses/gpl-3.0.txt)
*! No es un producto oficial del INEI. Ayuda: help sriinei

program define sriinei, rclass
    version 14.0

    syntax , MODulo(numlist integer >0)      ///
             TIPO(string)                    ///
             DEStino(string)                 ///
             [ CODENC(integer -1)            ///
               CODigo(integer -1)            ///
               REPLACE                       ///
               NOUNzip                       ///
               SUBcarpeta                    ///
               CONVertir                     ///
               UNIcode                       ///
               CODIFicacion(string) ]

    * --- codigo de la encuesta: codenc() (codigo() por compatibilidad) ---
    if `codenc' != -1 & `codigo' != -1 {
        di as error "use codenc() o codigo(), no ambas"
        exit 198
    }
    if `codenc' == -1 & `codigo' == -1 {
        di as error "option codenc() required"
        exit 198
    }
    if `codenc' != -1 local codigo `codenc'
    if `codigo' < 1 {
        di as error "codenc() debe ser un numero entero positivo"
        exit 198
    }

    * Stata puede guardar la opcion nounzip como "nounzip" o como "unzip"
    local sinzip = cond("`nounzip'`unzip'" != "", "sinzip", "")

    * --- formatos: uno o varios, en orden de preferencia -------------------
    local tipos ""
    local malo 0
    foreach t of local tipo {
        local t = upper("`t'")
        if !inlist("`t'", "SPSS", "STATA", "CSV", "DBF") local malo 1
        local tipos : list tipos | t
    }
    if `malo' | "`tipos'" == "" {
        di as error "tipo() debe ser uno o varios de: stata spss csv dbf"
        exit 198
    }

    if "`sinzip'" != "" & ("`convertir'" != "" | "`unicode'" != "") {
        di as error "convertir y unicode necesitan descomprimir: no use nounzip"
        exit 198
    }
    if "`codificacion'" == "" local codificacion "windows-1252"
    local propia = cond("`subcarpeta'" != "", "propia", "")

    * --- carpeta destino ----------------------------------------------------
    local destino = subinstr(`"`destino'"', char(92), "/", .)
    while strlen("`destino'") > 1 & substr("`destino'", -1, 1) == "/" {
        local destino = substr("`destino'", 1, strlen("`destino'") - 1)
    }

    local nmod : word count `modulo'
    local descargados ""
    local omitidos ""
    local fallidos ""
    local carpetas ""
    local ultimo_rc 0
    local i 0

    foreach m of local modulo {
        local ++i
        local archivo "`codigo'-Modulo`m'"
        if "`subcarpeta'" != "" local dir "`destino'/`archivo'"
        else                    local dir "`destino'"

        if `nmod' > 1 {
            di _n as text "{hline 60}" _n as result "`archivo'" ///
                as text "  (`i' de `nmod')"
        }

        _sriinei_uno, codigo(`codigo') modulo(`m') tipos(`tipos')     ///
            dir(`"`dir'"') codif(`codificacion')                      ///
            `replace' `sinzip' `convertir' `unicode' `propia'

        local rc = r(rc)
        local estado `r(estado)'
        if `nmod' == 1 {
            local r_url      `"`r(url)'"'
            local r_tipo     `"`r(tipo)'"'
            local r_archivos `"`r(archivos)'"'
            local r_conv     `"`r(convertidos)'"'
        }
        if "`estado'" == "descargado"   local descargados `descargados' `m'
        else if "`estado'" == "omitido" local omitidos `omitidos' `m'
        else {
            local fallidos `fallidos' `m'
            local ultimo_rc = `rc'
        }
        if "`estado'" != "fallido" & "`subcarpeta'" != "" {
            local carpetas `"`carpetas' "`dir'""'
        }
    }

    local n_d : word count `descargados'
    local n_o : word count `omitidos'
    local n_f : word count `fallidos'

    * --- un solo modulo: error si falla (igual que en versiones anteriores)
    if `nmod' == 1 & `n_f' exit `ultimo_rc'

    if `nmod' > 1 {
        di _n as text "{hline 60}" _n "Resumen: "             ///
            as result "`n_d'" as text " descargados, "          ///
            as result "`n_o'" as text " ya estaban, "           ///
            as result "`n_f'" as text " fallaron"
        if `n_f' di as error "Fallaron: `fallidos'"
    }

    return local destino `"`destino'"'
    return local modulos_descargados "`descargados'"
    return local modulos_omitidos    "`omitidos'"
    return local modulos_fallidos    "`fallidos'"
    if "`subcarpeta'" != "" return local carpetas `"`carpetas'"'
    if `nmod' == 1 {
        return local url         `"`r_url'"'
        return local tipo        `"`r_tipo'"'
        return local archivos    `"`r_archivos'"'
        return local convertidos `"`r_conv'"'
    }
    return scalar N_descargados = `n_d'
    return scalar N_omitidos    = `n_o'
    return scalar N_fallidos    = `n_f'

    * --- varios modulos: error solo si fallaron todos ----------------------
    if `n_f' == `nmod' exit `ultimo_rc'
end


* ===========================================================================
* Un modulo: descargar (probando los formatos en orden), descomprimir,
* aplanar, convertir y corregir codificacion.
* Devuelve r(rc), r(estado) (descargado/omitido/fallido), r(tipo), r(url),
* r(archivos), r(convertidos).
* ===========================================================================
program define _sriinei_uno, rclass
    syntax , CODigo(integer) MODulo(integer) TIPOS(string) DIR(string) ///
        [ CODIF(string) REPLACE SINZIP CONVERTIR UNICODE PROPIA ]

    local archivo "`codigo'-Modulo`modulo'"
    local base "https://proyectos.inei.gob.pe/iinei/srienaho/descarga"

    * --- ya descargado? -------------------------------------------------------
    * (se busca dentro del bucle y se sale despues de el: un exit dentro
    *  de foreach no siempre termina el programa)
    if "`replace'" == "" {
        local ya ""
        foreach t of local tipos {
            if "`sinzip'" != "" {
                capture confirm file "`dir'/`archivo'.zip"
            }
            else {
                capture confirm file "`dir'/.sriinei_`archivo'_`t'.txt"
            }
            if _rc == 0 {
                local ya "`t'"
                continue, break
            }
        }
        if "`ya'" != "" {
            di as text "`archivo' (`ya') ya fue descargado en `dir'" ///
                " -- se omite (use replace para volver a descargar)"
            return scalar rc = 0
            return local estado "omitido"
            return local tipo "`ya'"
            return local url "`base'/`ya'/`archivo'.zip"
            exit
        }
    }

    * --- carpeta (con todos los niveles que falten) ---------------------------
    capture _sriinei_mkdir "`dir'"
    if _rc {
        di as error "No se pudo crear la carpeta `dir'"
        return scalar rc = 693
        return local estado "fallido"
        exit
    }

    * --- descargar: probar cada formato hasta que uno funcione -------------
    local zip "`dir'/`archivo'.zip"
    local rc 601
    local tipo ""
    foreach t of local tipos {
        local url "`base'/`t'/`archivo'.zip"
        di as text "Descargando `archivo' (`t')..."
        di as text "URL: `url'"
        capture copy "`url'" "`zip'", replace
        local rc = _rc
        if `rc' {
            capture erase "`zip'"
            di as text "  no disponible en `t' (r(`rc'))"
            continue
        }
        _sriinei_eszip "`zip'"
        if !r(eszip) {
            quietly checksum "`zip'"
            di as text "  el portal no devolvio un .zip en `t' (" r(filelen) ///
                " bytes): probablemente no existe en ese formato"
            capture erase "`zip'"
            local rc 610
            continue
        }
        local tipo "`t'"
        local rc 0
        continue, break
    }
    if `rc' {
        di as error "Error al descargar `archivo': revise codenc(), modulo() y tipo()"
        di as error "en el portal https://proyectos.inei.gob.pe/microdatos/ y la conexion."
        if "`propia'" != "" capture rmdir "`dir'"
        return scalar rc = `rc'
        return local estado "fallido"
        exit
    }
    return local tipo "`tipo'"
    return local url "`url'"

    if "`sinzip'" != "" {
        di as text "Listo (sin descomprimir): " as result "`zip'"
        return scalar rc = 0
        return local estado "descargado"
        exit
    }

    * --- descomprimir ---------------------------------------------------------
    local marca ".sriinei_`archivo'_`tipo'.txt"
    local pwd_actual "`c(pwd)'"
    quietly cd "`dir'"
    local antes_f : dir "." files "*", respectcase
    local antes_d : dir "." dirs "*", respectcase

    * lo extraido en una descarga anterior (para listarlo si se reemplaza)
    local previos ""
    capture confirm file "`marca'"
    if _rc == 0 {
        tempname fr
        file open `fr' using "`marca'", read text
        file read `fr' linea
        file read `fr' linea
        file read `fr' linea
        while r(eof) == 0 {
            local previos `"`previos' "`linea'""'
            file read `fr' linea
        }
        file close `fr'
    }

    capture unzipfile "`archivo'.zip", replace
    local rc = _rc
    if `rc' {
        * unzipfile falla con nombres con tildes/enie o con zip64: usar el
        * descompresor del sistema (tar de Windows 10+, PowerShell, unzip)
        di as text "unzipfile no pudo descomprimir (r(`rc')); " ///
            "se usa el descompresor del sistema..."
        local okf ".sriinei_ok.tmp"
        capture erase "`okf'"
        if "`c(os)'" == "Windows" {
            quietly shell (tar -xf "`archivo'.zip" || powershell -NoProfile -Command "Expand-Archive -Force -LiteralPath '`archivo'.zip' -DestinationPath '.'") && echo ok> "`okf'"
        }
        else {
            quietly shell (unzip -o -q "`archivo'.zip" || ditto -x -k "`archivo'.zip" .) && echo ok > "`okf'"
        }
        capture confirm file "`okf'"
        if _rc {
            quietly cd "`pwd_actual'"
            di as error "Error al descomprimir `archivo'.zip; el .zip quedo en `dir'"
            di as error "Intente abrirlo con el explorador de archivos o 7-Zip."
            return scalar rc = `rc'
            return local estado "fallido"
            exit
        }
        erase "`okf'"
    }
    erase "`archivo'.zip"

    * --- aplanar: con subcarpeta, si el .zip trae su propia carpeta
    *     COD-ModuloN (sin subcarpetas), se suben sus archivos ------------
    if "`propia'" != "" {
        local ds : dir "." dirs "*", respectcase
        foreach x of local ds {
            if lower("`x'") != lower("`archivo'") | `: list x in antes_d' {
                continue
            }
            local sub : dir "`x'" dirs "*"
            if `"`sub'"' != "" continue
            local fs : dir "`x'" files "*", respectcase
            foreach y of local fs {
                capture copy "`x'/`y'" "`y'", replace
                if _rc == 0 erase "`x'/`y'"
            }
            capture rmdir "`x'"
        }
    }

    local despues_f : dir "." files "*", respectcase
    local despues_d : dir "." dirs "*", respectcase
    local nuevos_f : list despues_f - antes_f
    local nuevos_d : list despues_d - antes_d

    * si no hay nada nuevo (se reemplazaron archivos), conservar la lista previa
    local lista ""
    foreach x of local nuevos_f {
        local lista `"`lista' "`x'""'
    }
    foreach x of local nuevos_d {
        local lista `"`lista' "`x'/""'
    }
    local reemplazo = 0
    if `"`lista'"' == "" & `"`previos'"' != "" {
        local lista `"`previos'"'
        local reemplazo = 1
    }

    capture erase "`marca'"
    tempname fh
    file open `fh' using "`marca'", write text
    file write `fh' "sriinei `archivo' `tipo'" _n "`url'" _n
    foreach x of local lista {
        file write `fh' "`x'" _n
    }
    file close `fh'
    quietly cd "`pwd_actual'"

    if `reemplazo' {
        di as text "Listo. Reemplazado en " as result "`dir'" as text ":"
    }
    else {
        di as text "Listo. Extraido en " as result "`dir'" as text ":"
    }
    foreach x of local lista {
        if substr("`x'", -1, 1) == "/" di as result "  `x'" as text "  (carpeta)"
        else di as result "  `x'"
    }
    if `"`lista'"' == "" {
        di as text "  (se reemplazaron archivos que ya existian con el mismo nombre)"
    }
    return local archivos `"`lista'"'

    * --- convertir SPSS / DBF a .dta ---------------------------------------
    if "`convertir'" != "" {
        _sriinei_convertir `"`dir'"' `"`lista'"' "`replace'"
        return local convertidos `"`r(convertidos)'"'
    }

    * --- corregir codificacion de las bases .dta antiguas ------------------
    if "`unicode'" != "" {
        _sriinei_unicode `"`dir'"' `"`lista'"' "`codif'"
    }

    return scalar rc = 0
    return local estado "descargado"
end


* ===========================================================================
* Crea una carpeta con todos los niveles que falten (como mkdir -p).
* Sale con error 693 si al final la carpeta no existe.
* ===========================================================================
program define _sriinei_mkdir
    args ruta
    local acum ""
    local resto "`ruta'"
    if substr("`resto'", 1, 2) == "//" {
        local acum "//"
        local resto = substr("`resto'", 3, .)
    }
    else if substr("`resto'", 1, 1) == "/" {
        local acum "/"
        local resto = substr("`resto'", 2, .)
    }
    while "`resto'" != "" {
        local p = strpos("`resto'", "/")
        if `p' == 0 {
            local parte "`resto'"
            local resto ""
        }
        else {
            local parte = substr("`resto'", 1, `p' - 1)
            local resto = substr("`resto'", `p' + 1, .)
        }
        if "`parte'" == "" continue
        if inlist("`acum'", "", "/", "//") local acum "`acum'`parte'"
        else                                local acum "`acum'/`parte'"
        capture mkdir "`acum'"
    }
    mata: st_local("existe", strofreal(direxists(st_local("ruta"))))
    if !`existe' exit 693
end


* ===========================================================================
* Es un .zip? (los .zip empiezan con "PK"). Devuelve r(eszip) = 0/1
* ===========================================================================
program define _sriinei_eszip, rclass
    args archivo
    tempname fz b1 b2
    file open `fz' using "`archivo'", read binary
    file read `fz' %1bu `b1'
    file read `fz' %1bu `b2'
    local eof = r(eof)
    file close `fz'
    local es = 0
    if !`eof' {
        if scalar(`b1') == 80 & scalar(`b2') == 75 local es = 1
    }
    return scalar eszip = `es'
end


* ===========================================================================
* Lista archivos (mascara) en una carpeta y sus subcarpetas: r(archivos).
* Omite las carpetas de respaldo bak.stunicode.
* ===========================================================================
program define _sriinei_archivos, rclass
    args carpeta mascara
    local encontrados ""
    local fs : dir "`carpeta'" files "`mascara'", respectcase
    foreach f of local fs {
        local encontrados `"`encontrados' "`carpeta'/`f'""'
    }
    local ds : dir "`carpeta'" dirs "*", respectcase
    foreach d of local ds {
        if lower("`d'") == "bak.stunicode" continue
        _sriinei_archivos "`carpeta'/`d'" "`mascara'"
        local encontrados `"`encontrados' `r(archivos)'"'
    }
    return local archivos `"`encontrados'"'
end


* ===========================================================================
* Convierte a .dta los .sav / .dbf de lo extraido (y de sus subcarpetas).
* El .dta queda al lado del original, con el mismo nombre.
* ===========================================================================
program define _sriinei_convertir, rclass
    args dir lista replace

    local origen ""
    foreach x of local lista {
        if substr("`x'", -1, 1) == "/" {
            local sub = substr("`x'", 1, strlen("`x'") - 1)
            foreach m in "*.sav" "*.dbf" {
                _sriinei_archivos "`dir'/`sub'" "`m'"
                local origen `"`origen' `r(archivos)'"'
            }
        }
        else if inlist(lower(substr("`x'", -4, 4)), ".sav", ".dbf") {
            local origen `"`origen' "`dir'/`x'""'
        }
    }
    if `"`origen'"' == "" exit

    di as text "Convirtiendo a .dta:"
    local convertidos ""
    preserve
    foreach f of local origen {
        local ext = lower(substr("`f'", -4, 4))
        local dta = substr("`f'", 1, strlen("`f'") - 4) + ".dta"
        if "`replace'" == "" {
            capture confirm file "`dta'"
            if _rc == 0 continue
        }
        if "`ext'" == ".sav" & c(stata_version) < 16 {
            di as error "  `f': convertir .sav requiere Stata 16 o posterior"
            continue
        }
        if "`ext'" == ".dbf" & c(stata_version) < 15 {
            di as error "  `f': convertir .dbf requiere Stata 15 o posterior"
            continue
        }
        if "`ext'" == ".sav" {
            capture noisily version 16: import spss using "`f'", clear
        }
        else {
            capture noisily version 15: import dbase using "`f'", clear
        }
        if _rc {
            di as error "  no se pudo convertir `f'"
            continue
        }
        quietly save "`dta'", replace
        di as result "  `dta'"
        local convertidos `"`convertidos' "`dta'""'
    }
    restore
    return local convertidos `"`convertidos'"'
end


* ===========================================================================
* Pasa a Unicode las bases .dta antiguas (Windows-1252 u otra codificacion)
* de lo extraido, con unicode translate. Stata deja un respaldo de los
* originales en bak.stunicode; las bases que ya son Unicode no se tocan.
* ===========================================================================
program define _sriinei_unicode
    args dir lista codif

    local carpetas ""
    foreach x of local lista {
        if substr("`x'", -1, 1) == "/" {
            local sub = substr("`x'", 1, strlen("`x'") - 1)
            _sriinei_archivos "`dir'/`sub'" "*.dta"
            local fs `"`r(archivos)'"'
            foreach f of local fs {
                local d = substr("`f'", 1, strrpos("`f'", "/") - 1)
                if !`: list d in carpetas' local carpetas `"`carpetas' "`d'""'
            }
        }
        else if lower(substr("`x'", -4, 4)) == ".dta" {
            if !`: list dir in carpetas' local carpetas `"`carpetas' "`dir'""'
        }
    }
    if `"`carpetas'"' == "" exit

    di as text "Corrigiendo tildes y enies (unicode translate, `codif'):"
    local pwd_actual "`c(pwd)'"
    preserve
    clear
    foreach d of local carpetas {
        quietly cd "`d'"
        quietly unicode encoding set "`codif'"
        capture quietly unicode translate *.dta
        local rc = _rc
        quietly cd "`pwd_actual'"
        if `rc' di as error "  `d': no se pudo corregir (r(`rc'))"
        else    di as result "  `d'"
    }
    restore
end
