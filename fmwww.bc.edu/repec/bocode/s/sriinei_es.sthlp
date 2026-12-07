{smcl}
{* *! version 1.1.0  04dec2026}{...}
{vieweralsosee "sriinei (English)" "help sriinei"}{...}
{viewerjumpto "Sintaxis" "sriinei_es##syntax"}{...}
{viewerjumpto "Descripcion" "sriinei_es##description"}{...}
{viewerjumpto "Opciones" "sriinei_es##options"}{...}
{viewerjumpto "Comentarios" "sriinei_es##remarks"}{...}
{viewerjumpto "Ejemplos" "sriinei_es##examples"}{...}
{viewerjumpto "Resultados guardados" "sriinei_es##results"}{...}
{viewerjumpto "Autor" "sriinei_es##author"}{...}
{hline}
{title:Titulo}

{phang}
{bf:sriinei} {hline 2} Descarga modulos de microdatos del portal
SRIENAHO del INEI (Peru)

{phang}
{it:Version {bf:1.1.0} (04dec2026)}{p_end}


{marker syntax}{...}
{title:Sintaxis}

{p 8 17 2}
{cmd:sriinei}{cmd:,}
{opt codenc(#)}
{opt mod:ulo(numlist)}
{opt tipo(formatos)}
{opt des:tino(carpeta)}
[{it:opciones}]

{synoptset 24 tabbed}{...}
{synopthdr:opciones}
{synoptline}
{syntab:Obligatorias}
{synopt:{opt codenc(#)}}"Codigo Encuesta" en el portal{p_end}
{synopt:{opt modulo(numlist)}}uno o varios "Codigo Modulo", p.ej. {cmd:772/787 947}{p_end}
{synopt:{opt tipo(formatos)}}{cmd:stata}, {cmd:spss}, {cmd:csv} o {cmd:dbf}; varios = en orden de preferencia{p_end}
{synopt:{opt destino(carpeta)}}carpeta donde se guarda; se crea con todos sus niveles{p_end}

{syntab:Carpetas y descarga}
{synopt:{opt sub:carpeta}}guarda cada modulo en {it:destino}{cmd:/}{it:COD}{cmd:-Modulo}{it:N}{p_end}
{synopt:{opt replace}}vuelve a descargar aunque el modulo ya se haya descargado{p_end}
{synopt:{opt nounz:ip}}deja el .zip sin descomprimir{p_end}

{syntab:Preparar las bases}
{synopt:{opt conv:ertir}}convierte los .sav (SPSS) y .dbf extraidos a .dta{p_end}
{synopt:{opt uni:code}}corrige tildes y enies de las bases .dta antiguas{p_end}
{synopt:{opt codif:icacion(nombre)}}codificacion de esas bases; por defecto {cmd:windows-1252}{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Descripcion}

{pstd}
{cmd:sriinei} descarga modulos de microdatos del portal SRIENAHO del
INEI (Peru), armando la direccion de descarga con el patron del portal:

{p 8 8 2}
{it:https://proyectos.inei.gob.pe/iinei/srienaho/descarga/FORMATO/COD-ModuloN.zip}

{pstd}
Funciona con cualquier encuesta publicada en el portal (ENAHO, ENA,
ENAPRES y otras): no trae un catalogo propio de encuestas, anios o
modulos, asi que no se desactualiza cuando se publican encuestas nuevas.

{pstd}
{bf:Como encontrar codenc() y modulo():} entre al portal de microdatos
({browse "https://proyectos.inei.gob.pe/microdatos/"}), menu
{it:Consulta por Encuesta}, elija la encuesta, el anio y el periodo. La
tabla muestra el {it:Codigo Encuesta} (va en {opt codenc()}) y el
{it:Codigo Modulo} de cada modulo (va en {opt modulo()}).


{marker options}{...}
{title:Opciones}

{phang}
{opt codenc(#)} es el codigo de la encuesta/ronda: la columna
{it:Codigo Encuesta} del portal. Por compatibilidad con versiones
anteriores tambien se acepta {cmd:codigo()}.

{phang}
{opt modulo(numlist)} es uno o varios numeros de modulo, escritos como
{help numlist}: {cmd:772/787 947} significa del 772 al 787, y el 947.
Copie la lista de la tabla del portal: algunos modulos (por ejemplo la
base de datos espacial de la ENA) no siguen la numeracion de los demas.

{phang}
{opt tipo(formatos)} es el formato del archivo: {cmd:stata}, {cmd:spss},
{cmd:csv} o {cmd:dbf}. No todos los formatos existen para todas las
encuestas y anios. Si da varios, por ejemplo {cmd:tipo(stata spss)}, se
prueban en ese orden y se usa el primero que exista.

{phang}
{opt destino(carpeta)} es la carpeta donde se guardan los modulos. Se
crea si no existe, con todos los niveles que falten.

{phang}
{opt subcarpeta} guarda cada modulo en su propia carpeta,
{it:destino}{cmd:/}{it:COD}{cmd:-Modulo}{it:N}. Si el .zip del INEI trae
a su vez una carpeta con ese mismo nombre, se suben sus archivos para no
repetir la carpeta.

{phang}
{opt replace} vuelve a descargar el modulo aunque ya se haya descargado.
Con {opt convertir}, tambien vuelve a convertir.

{phang}
{opt nounzip} deja el archivo {cmd:.zip} descargado sin descomprimir. No
se puede usar con {opt convertir} ni con {opt unicode}.

{phang}
{opt convertir} convierte a .dta los archivos .sav (con
{helpb import spss}, Stata 16 o posterior) y .dbf (con
{helpb import dbase}, Stata 15 o posterior) que se extrajeron. El .dta
queda al lado del original, con el mismo nombre. Util para los anios en
que el portal no ofrece formato Stata.

{phang}
{opt unicode} corrige las tildes y enies de las bases .dta guardadas con
Stata 13 o anterior, que Stata 14 o posterior muestra como
{it:C?digo} o {it:A?O}. Usa {helpb unicode translate}: Stata deja un
respaldo de los originales en la carpeta {cmd:bak.stunicode} y no toca
las bases que ya estan en Unicode.

{phang}
{opt codificacion(nombre)} es la codificacion de esas bases antiguas. Por
defecto {cmd:windows-1252}, la habitual en las bases del INEI; si las
letras siguen saliendo mal, pruebe {cmd:latin1}.


{marker remarks}{...}
{title:Comentarios}

{pstd}
Al descomprimir, {cmd:sriinei} lista los archivos y carpetas que el
modulo creo en la carpeta. Los nombres vienen del .zip del INEI y suelen
ser distintos de {it:COD}{cmd:-Modulo}{it:N}.

{pstd}
Para saber si un modulo ya se descargo, {cmd:sriinei} guarda en la
carpeta del modulo un pequeno archivo de registro,
{cmd:.sriinei_}{it:COD}{cmd:-Modulo}{it:N}{cmd:_}{it:FORMATO}{cmd:.txt},
con la direccion usada y los archivos extraidos. Si ese archivo existe,
el modulo se omite, salvo que use {opt replace}. Con {opt nounzip}, se
revisa el propio {cmd:.zip}. Borrar el archivo de registro obliga a una
nueva descarga. Asi puede volver a ejecutar el mismo comando sin repetir
las descargas que ya termino.

{pstd}
Si {cmd:unzipfile} no puede descomprimir el archivo (pasa con nombres
con tildes o enie, o con .zip grandes en formato zip64), {cmd:sriinei}
usa la herramienta del sistema: {cmd:tar} o PowerShell en Windows 10/11,
{cmd:unzip} en Mac/Linux.

{pstd}
Con un solo modulo, {cmd:sriinei} termina con error si la descarga
falla. Con varios, continua con los demas, muestra al final cuales
fallaron y solo termina con error si fallaron todos. Si falla un modulo
con {opt subcarpeta}, se borra su carpeta si quedo vacia.

{pstd}
{cmd:sriinei} no modifica la base que tenga abierta en memoria.


{marker examples}{...}
{title:Ejemplos}

{pstd}Un modulo en formato Stata{p_end}
{phang2}{cmd:. sriinei, codenc(701) modulo(1529) tipo(stata) destino("D:/ENA/2019")}{p_end}

{pstd}Todos los modulos de la ENA 2014, cada uno en su carpeta, convertidos a .dta{p_end}
{phang2}{cmd:. sriinei, codenc(505) modulo(772/787 947) tipo(spss) destino("D:/ENA/2014") subcarpeta convertir}{p_end}

{pstd}Formato Stata si existe; si no, SPSS convertido a .dta; con las tildes corregidas{p_end}
{phang2}{cmd:. sriinei, codenc(701) modulo(1529/1551) tipo(stata spss) destino("D:/ENA/2019") subcarpeta convertir unicode}{p_end}

{pstd}Dejar el .zip sin descomprimir{p_end}
{phang2}{cmd:. sriinei, codenc(1036) modulo(1895) tipo(csv) destino("D:/ENA/2025") nounzip}{p_end}

{pstd}Usar los resultados guardados{p_end}
{phang2}{cmd:. sriinei, codenc(868) modulo(1793/1813) tipo(stata) destino("D:/ENA/2021") subcarpeta}{p_end}
{phang2}{cmd:. display "`r(modulos_fallidos)'"}{p_end}
{phang2}{cmd:. foreach c in `r(carpetas)' {c 123}}{p_end}
{phang2}{cmd:.     display "`c'"}{p_end}
{phang2}{cmd:. {c 125}}{p_end}


{marker results}{...}
{title:Resultados guardados}

{pstd}
{cmd:sriinei} guarda en {cmd:r()}:

{synoptset 24 tabbed}{...}
{p2col 5 24 28 2: Escalares}{p_end}
{synopt:{cmd:r(N_descargados)}}modulos descargados{p_end}
{synopt:{cmd:r(N_omitidos)}}modulos omitidos porque ya estaban{p_end}
{synopt:{cmd:r(N_fallidos)}}modulos que fallaron{p_end}

{p2col 5 24 28 2: Macros}{p_end}
{synopt:{cmd:r(destino)}}carpeta destino{p_end}
{synopt:{cmd:r(modulos_descargados)}}numeros de los modulos descargados{p_end}
{synopt:{cmd:r(modulos_omitidos)}}numeros de los modulos omitidos{p_end}
{synopt:{cmd:r(modulos_fallidos)}}numeros de los modulos que fallaron{p_end}
{synopt:{cmd:r(carpetas)}}carpeta de cada modulo (con {opt subcarpeta}){p_end}

{pstd}
Con un solo modulo, ademas:

{synopt:{cmd:r(url)}}direccion de descarga{p_end}
{synopt:{cmd:r(tipo)}}formato usado{p_end}
{synopt:{cmd:r(archivos)}}archivos y carpetas extraidos{p_end}
{synopt:{cmd:r(convertidos)}}archivos .dta creados con {opt convertir}{p_end}
{p2colreset}{...}


{marker author}{...}
{title:Autor}

{pstd}
Andres Talavera Cuya. La afiliacion se indica solo para identificacion
-- este software no es un producto oficial del INEI y el INEI no es
responsable por el. Distribuido bajo la Licencia Publica General GNU v3
(https://www.gnu.org/licenses/gpl-3.0.txt).

{pstd}
Codigo y reporte de problemas:
{browse "https://github.com/atalaveracuya/sriinei"}

{pstd}
Portal de microdatos: {browse "https://proyectos.inei.gob.pe/microdatos/"}

{psee}
In English: {helpb sriinei}
{p_end}
