{smcl}
{* *! version 1.1.0  04dec2026}{...}
{vieweralsosee "sriinei (en espanol)" "help sriinei_es"}{...}
{viewerjumpto "Syntax" "sriinei##syntax"}{...}
{viewerjumpto "Description" "sriinei##description"}{...}
{viewerjumpto "Options" "sriinei##options"}{...}
{viewerjumpto "Remarks" "sriinei##remarks"}{...}
{viewerjumpto "Examples" "sriinei##examples"}{...}
{viewerjumpto "Stored results" "sriinei##results"}{...}
{viewerjumpto "Author" "sriinei##author"}{...}
{hline}
{title:Title}

{phang}
{bf:sriinei} {hline 2} Download microdata modules from Peru's INEI
SRIENAHO portal

{phang}
{it:Version {bf:1.1.0} (04dec2026)}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:sriinei}{cmd:,}
{opt codenc(#)}
{opt mod:ulo(numlist)}
{opt tipo(formats)}
{opt des:tino(folder)}
[{it:options}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Required}
{synopt:{opt codenc(#)}}"Codigo Encuesta" (survey code) on the portal{p_end}
{synopt:{opt modulo(numlist)}}one or more "Codigo Modulo" (module codes), e.g. {cmd:772/787 947}{p_end}
{synopt:{opt tipo(formats)}}{cmd:stata}, {cmd:spss}, {cmd:csv} or {cmd:dbf}; several = in order of preference{p_end}
{synopt:{opt destino(folder)}}folder where files are saved; created with all missing levels{p_end}

{syntab:Folders and download}
{synopt:{opt sub:carpeta}}save each module in {it:folder}{cmd:/}{it:COD}{cmd:-Modulo}{it:N}{p_end}
{synopt:{opt replace}}download again even if the module was already downloaded{p_end}
{synopt:{opt nounz:ip}}keep the .zip file without extracting it{p_end}

{syntab:Prepare the datasets}
{synopt:{opt conv:ertir}}convert extracted .sav (SPSS) and .dbf files to .dta{p_end}
{synopt:{opt uni:code}}fix accented letters in old .dta datasets{p_end}
{synopt:{opt codif:icacion(name)}}encoding of those datasets; default {cmd:windows-1252}{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}

{pstd}
{cmd:sriinei} downloads microdata modules from the INEI (Peru) SRIENAHO
portal, building the download address from the portal's pattern:

{p 8 8 2}
{it:https://proyectos.inei.gob.pe/iinei/srienaho/descarga/FORMAT/COD-ModuloN.zip}

{pstd}
It works with any survey published on the portal (ENAHO, ENA, ENAPRES
and others): it has no built-in catalog of surveys, years or modules,
so it does not go out of date when new surveys are published.

{pstd}
{bf:How to find codenc() and modulo():} go to the microdata portal
({browse "https://proyectos.inei.gob.pe/microdatos/"}), menu
{it:Consulta por Encuesta}, and choose the survey, year and period. The
table shows the {it:Codigo Encuesta} (goes in {opt codenc()}) and the
{it:Codigo Modulo} of each module (goes in {opt modulo()}).


{marker options}{...}
{title:Options}

{phang}
{opt codenc(#)} is the survey/round code: the
{it:Codigo Encuesta} column on the portal. For compatibility with
earlier versions, {cmd:codigo()} is also accepted.

{phang}
{opt modulo(numlist)} is one or more module numbers, written as a
{help numlist}: {cmd:772/787 947} means 772 to 787, plus 947. Copy the
list from the portal's table: some modules (for example the ENA spatial
database) do not follow the numbering of the others.

{phang}
{opt tipo(formats)} is the file format: {cmd:stata}, {cmd:spss},
{cmd:csv} or {cmd:dbf}. Not every format is available for every survey
and year. If several are given, for example {cmd:tipo(stata spss)}, they
are tried in that order and the first one available is used.

{phang}
{opt destino(folder)} is the folder where modules are saved. It is
created if it does not exist, with all missing levels.

{phang}
{opt subcarpeta} saves each module in its own folder,
{it:folder}{cmd:/}{it:COD}{cmd:-Modulo}{it:N}. If INEI's .zip file itself
contains a folder with that same name, its files are moved up so the
folder is not repeated.

{phang}
{opt replace} downloads the module again even if it was already
downloaded. With {opt convertir}, it also converts again.

{phang}
{opt nounzip} keeps the downloaded {cmd:.zip} file without extracting
it. It cannot be combined with {opt convertir} or {opt unicode}.

{phang}
{opt convertir} converts the extracted .sav files (with
{helpb import spss}, Stata 16 or later) and .dbf files (with
{helpb import dbase}, Stata 15 or later) to .dta. The .dta file is saved
next to the original, with the same name. Useful for years in which the
portal offers no Stata format.

{phang}
{opt unicode} fixes accented letters in .dta datasets saved with Stata
13 or earlier, which Stata 14 or later shows as {it:C?digo} or
{it:A?O}. It uses {helpb unicode translate}: Stata keeps a backup of the
originals in a {cmd:bak.stunicode} folder and leaves datasets already
in Unicode untouched.

{phang}
{opt codificacion(name)} is the encoding of those old datasets. The
default is {cmd:windows-1252}, the usual one in INEI datasets; if letters
still look wrong, try {cmd:latin1}.


{marker remarks}{...}
{title:Remarks}

{pstd}
After extracting, {cmd:sriinei} lists the files and folders the module
created. The names come from INEI's .zip file and usually differ from
{it:COD}{cmd:-Modulo}{it:N}.

{pstd}
To know whether a module was already downloaded, {cmd:sriinei} keeps a
small record file in the module's folder,
{cmd:.sriinei_}{it:COD}{cmd:-Modulo}{it:N}{cmd:_}{it:FORMAT}{cmd:.txt},
with the address used and the files extracted. If that file exists, the
module is skipped unless {opt replace} is given. With {opt nounzip}, the
check is on the {cmd:.zip} file itself. Deleting the record file forces a
new download. You can therefore rerun the same command without repeating
the downloads already finished.

{pstd}
If {cmd:unzipfile} cannot extract the file (this happens with file names
that have accents, or with large zip64 files), {cmd:sriinei} uses the
system tool instead: {cmd:tar} or PowerShell on Windows 10/11,
{cmd:unzip} on Mac/Linux.

{pstd}
With a single module, {cmd:sriinei} exits with an error if the download
fails. With several, it goes on with the rest, lists the failed ones at
the end, and exits with an error only if all of them failed. If a module
fails with {opt subcarpeta}, its folder is removed if it was left empty.

{pstd}
{cmd:sriinei} does not change the dataset in memory.


{marker examples}{...}
{title:Examples}

{pstd}One module in Stata format{p_end}
{phang2}{cmd:. sriinei, codenc(701) modulo(1529) tipo(stata) destino("D:/ENA/2019")}{p_end}

{pstd}All modules of ENA 2014, each in its own folder, converted to .dta{p_end}
{phang2}{cmd:. sriinei, codenc(505) modulo(772/787 947) tipo(spss) destino("D:/ENA/2014") subcarpeta convertir}{p_end}

{pstd}Stata format if available, otherwise SPSS converted to .dta; accents fixed{p_end}
{phang2}{cmd:. sriinei, codenc(701) modulo(1529/1551) tipo(stata spss) destino("D:/ENA/2019") subcarpeta convertir unicode}{p_end}

{pstd}Keep the .zip file without extracting it{p_end}
{phang2}{cmd:. sriinei, codenc(1036) modulo(1895) tipo(csv) destino("D:/ENA/2025") nounzip}{p_end}

{pstd}Use the stored results{p_end}
{phang2}{cmd:. sriinei, codenc(868) modulo(1793/1813) tipo(stata) destino("D:/ENA/2021") subcarpeta}{p_end}
{phang2}{cmd:. display "`r(modulos_fallidos)'"}{p_end}
{phang2}{cmd:. foreach c in `r(carpetas)' {c 123}}{p_end}
{phang2}{cmd:.     display "`c'"}{p_end}
{phang2}{cmd:. {c 125}}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:sriinei} stores the following in {cmd:r()}:

{synoptset 24 tabbed}{...}
{p2col 5 24 28 2: Scalars}{p_end}
{synopt:{cmd:r(N_descargados)}}modules downloaded{p_end}
{synopt:{cmd:r(N_omitidos)}}modules skipped because they were already there{p_end}
{synopt:{cmd:r(N_fallidos)}}modules that failed{p_end}

{p2col 5 24 28 2: Macros}{p_end}
{synopt:{cmd:r(destino)}}destination folder{p_end}
{synopt:{cmd:r(modulos_descargados)}}numbers of the modules downloaded{p_end}
{synopt:{cmd:r(modulos_omitidos)}}numbers of the modules skipped{p_end}
{synopt:{cmd:r(modulos_fallidos)}}numbers of the modules that failed{p_end}
{synopt:{cmd:r(carpetas)}}folder of each module (with {opt subcarpeta}){p_end}

{pstd}
With a single module, also:

{synopt:{cmd:r(url)}}download address{p_end}
{synopt:{cmd:r(tipo)}}format used{p_end}
{synopt:{cmd:r(archivos)}}files and folders extracted{p_end}
{synopt:{cmd:r(convertidos)}}.dta files created with {opt convertir}{p_end}
{p2colreset}{...}


{marker author}{...}
{title:Author}

{pstd}
Andres Talavera Cuya. Affiliation stated for identification purposes
only -- this software is not an official product of INEI and INEI bears
no responsibility for it. Distributed under the GNU General Public
License v3 (https://www.gnu.org/licenses/gpl-3.0.txt).

{pstd}
Code and issue reports: {browse "https://github.com/atalaveracuya/sriinei"}

{pstd}
Microdata portal: {browse "https://proyectos.inei.gob.pe/microdatos/"}

{psee}
En espanol: {helpb sriinei_es}
{p_end}
