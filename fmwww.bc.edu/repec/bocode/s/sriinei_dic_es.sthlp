{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "sriinei_dic (in English)" "help sriinei_dic"}{...}
{vieweralsosee "sriinei" "help sriinei_es"}{...}
{viewerjumpto "Sintaxis" "sriinei_dic_es##syntax"}{...}
{viewerjumpto "Descripcion" "sriinei_dic_es##description"}{...}
{viewerjumpto "Opciones" "sriinei_dic_es##options"}{...}
{viewerjumpto "Observaciones" "sriinei_dic_es##remarks"}{...}
{viewerjumpto "Ejemplos" "sriinei_dic_es##examples"}{...}
{viewerjumpto "Resultados guardados" "sriinei_dic_es##results"}{...}
{viewerjumpto "Autor" "sriinei_dic_es##author"}{...}
{hline}
{title:Titulo}

{phang}
{bf:sriinei_dic} {hline 2} Diccionario de variables de todas las bases .dta
de una carpeta y sus subcarpetas

{phang}
{it:Version {bf:1.0.0} (04dec2026)}{p_end}


{marker syntax}{...}
{title:Sintaxis}

{p 8 17 2}
{cmd:sriinei_dic}{cmd:,}
{opt car:peta(carpeta)}
[{it:opciones}]

{synoptset 26 tabbed}{...}
{synopthdr:opciones}
{synoptline}
{syntab:Obligatoria}
{synopt:{opt carpeta(carpeta)}}carpeta a recorrer, con todas sus subcarpetas{p_end}

{syntab:Salida}
{synopt:{opt ex:cel(archivo)}}escribe un libro de Excel (.xlsx o .xls){p_end}
{synopt:{opt sav:ing(archivo)}}guarda el diccionario de variables como base .dta{p_end}
{synopt:{opt replace}}sobrescribe los archivos de {opt excel()} y {opt saving()}{p_end}
{synopt:{opt append}}agrega filas a los archivos de {opt excel()} y {opt saving()}{p_end}
{synopt:{opt clear}}deja el diccionario de variables en memoria{p_end}

{syntab:Contenido}
{synopt:{opt bus:car(regex)}}marca las variables cuyo nombre o etiqueta cumple {it:regex}{p_end}
{synopt:{opt gru:po(texto)}}valor de la columna {cmd:grupo}; por defecto, el nombre de la carpeta{p_end}
{synopt:{opt est:adisticas}}cuenta los valores no vacios de cada variable (mas lento){p_end}
{synopt:{opt codif:icacion(nombre)}}codificacion de las bases antiguas; por defecto {cmd:windows-1252}{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Descripcion}

{pstd}
{cmd:sriinei_dic} abre cada base .dta de {opt carpeta()} y de sus
subcarpetas y arma un diccionario de variables: una fila por base, una
fila por variable (nombre, tipo, formato, etiqueta, etiqueta de valores) y
una fila por etiqueta de valores. Esta pensado para las carpetas
descargadas con {helpb sriinei_es:sriinei} (una carpeta por modulo,
{it:COD}{cmd:-Modulo}{it:N}), pero sirve para cualquier carpeta con bases .dta.

{pstd}
El libro de Excel tiene estas hojas:

{p2colset 9 22 24 2}{...}
{p2col:{cmd:bases}}una fila por base: modulo, archivo, observaciones, variables, etiqueta de la base{p_end}
{p2col:{cmd:variables}}una fila por variable: modulo, archivo, posicion, nombre, tipo, formato, etiqueta, etiqueta de valores, {cmd:encontrada}{p_end}
{p2col:{cmd:valores}}etiquetas de valores: nombre, valor, texto{p_end}
{p2col:{cmd:errores}}archivos que no se pudieron leer (solo si hay){p_end}
{p2colreset}{...}

{pstd}
Por defecto no cambia los datos que tenga en memoria. De cada base carga
solo la primera observacion, asi que es rapido aun con bases grandes.


{marker options}{...}
{title:Opciones}

{phang}
{opt carpeta(carpeta)} es la carpeta a recorrer. Acepta barras invertidas
y una barra al final.

{phang}
{opt excel(archivo)} escribe el diccionario en un libro de Excel. Si
{it:archivo} no tiene extension, se agrega {cmd:.xlsx}.

{phang}
{opt saving(archivo)} guarda el diccionario de variables (hoja
{cmd:variables}) como base de Stata. Las bases guardadas asi se reconocen y
no se leen como datos la proxima vez que se recorra la carpeta.

{phang}
{opt replace} sobrescribe los archivos de {opt excel()} y {opt saving()}.

{phang}
{opt append} agrega las filas nuevas a los archivos de {opt excel()} y
{opt saving()}, si existen. Sirve para armar un solo diccionario de varias
carpetas (por ejemplo, varios anios); use {opt grupo()} para distinguirlas.

{phang}
{opt clear} deja en memoria el diccionario de variables, en lugar de los
datos que hubiera.

{phang}
{opt buscar(regex)} es una expresion regular (Unicode). Las variables cuyo
nombre o etiqueta la cumplen llevan {cmd:encontrada} = "si". No distingue
mayusculas ni tildes: {cmd:buscar("codigo")} encuentra "Código" y
{cmd:buscar("P109")} encuentra {cmd:p109}. Ejemplos:

{p2colset 9 36 38 2}{...}
{p2col:{cmd:"ubigeo|factor"}}contiene "ubigeo" o "factor" ({cmd:|} = o){p_end}
{p2col:{cmd:"ubigeo"}}contiene "ubigeo" (ubicacion geografica){p_end}
{p2col:{cmd:"^p109"}}empieza con p109 ({cmd:^} = empieza con); tambien p1091, p1092...{p_end}
{p2col:{cmd:"^p109(?![0-9])"}}p109, p109_1, p109a, pero no p1091{p_end}
{p2col:{cmd:"^fac"}}empieza con fac; tambien trae palabras como "facilidad"{p_end}
{p2colreset}{...}

{phang}
{opt grupo(texto)} es el valor de la columna {cmd:grupo}; por defecto, la
ultima parte de {opt carpeta()}, p. ej. {cmd:2014} para
{cmd:D:/BD_INEI/MICRODATOS/2014}.

{phang}
{opt estadisticas} carga cada base completa y agrega la columna
{cmd:n_con_valor} con el numero de valores no vacios de cada variable.

{phang}
{opt codificacion(nombre)} es la codificacion con que se corrigen las
etiquetas que no son Unicode valido (bases antiguas del INEI, guardadas con
Stata 13 o antes); por defecto {cmd:windows-1252}. Solo se corrige el texto
del diccionario; las bases no se modifican (para eso, {cmd:sriinei, unicode}).


{marker remarks}{...}
{title:Observaciones}

{pstd}
La columna {cmd:modulo} es la parte {it:COD}{cmd:-Modulo}{it:N} de la ruta;
en otras carpetas es la subcarpeta relativa a {opt carpeta()}. Si un mismo
nombre de archivo aparece dos veces dentro de un modulo (por ejemplo, una
copia en una subcarpeta), se lee una vez. Las carpetas
{cmd:bak.stunicode} (respaldos de {cmd:unicode translate}) se omiten.

{pstd}
Las etiquetas de variable de Stata tienen como maximo 80 caracteres: las
preguntas largas ya vienen recortadas en las bases que publica el INEI.


{marker examples}{...}
{title:Ejemplos}

{pstd}Descargar la ENA 2014 y armar su diccionario{p_end}
{phang2}{cmd:. sriinei, codenc(505) modulo(772/787 947) tipo(spss) destino("D:/BD_INEI/MICRODATOS/2014") subcarpeta convertir unicode}{p_end}
{phang2}{cmd:. sriinei_dic, carpeta("D:/BD_INEI/MICRODATOS/2014") excel("D:/BD_INEI/MICRODATOS/2014/diccionario_2014.xlsx") replace buscar("ubigeo|factor")}{p_end}

{pstd}Un solo diccionario de varios anios{p_end}
{phang2}{cmd:. foreach a in 2014 2015 2019 {c -(}}{p_end}
{phang2}{cmd:.     sriinei_dic, carpeta("D:/BD_INEI/MICRODATOS/`a'") excel("D:/BD_INEI/MICRODATOS/diccionario.xlsx") append}{p_end}
{phang2}{cmd:. {c )-}}{p_end}

{pstd}Revisar el diccionario en Stata{p_end}
{phang2}{cmd:. sriinei_dic, carpeta("D:/BD_INEI/MICRODATOS/2014") buscar("ubigeo|factor") clear}{p_end}
{phang2}{cmd:. list modulo base variable etiqueta if encontrada == "si"}{p_end}


{marker results}{...}
{title:Resultados guardados}

{pstd}
{cmd:sriinei_dic} guarda en {cmd:r()}:

{synoptset 26 tabbed}{...}
{p2col 5 26 30 2: Escalares}{p_end}
{synopt:{cmd:r(N_bases)}}numero de bases leidas{p_end}
{synopt:{cmd:r(N_variables)}}numero de variables{p_end}
{synopt:{cmd:r(N_errores)}}numero de archivos que no se pudieron leer{p_end}
{synopt:{cmd:r(N_encontradas)}}numero de variables que cumplen {opt buscar()}{p_end}

{p2col 5 26 30 2: Macros}{p_end}
{synopt:{cmd:r(carpeta)}}carpeta recorrida{p_end}
{synopt:{cmd:r(grupo)}}valor de la columna {cmd:grupo}{p_end}
{synopt:{cmd:r(variables_encontradas)}}nombres de las variables que cumplen {opt buscar()}{p_end}
{synopt:{cmd:r(excel)}}archivo de Excel escrito{p_end}
{synopt:{cmd:r(saving)}}base guardada{p_end}
{p2colreset}{...}


{marker author}{...}
{title:Autor}

{pstd}
Andres Talavera Cuya{break}
{browse "https://github.com/atalaveracuya/sriinei"}

{pstd}
No es un producto oficial del INEI. Licencia: GNU GPL v3.
