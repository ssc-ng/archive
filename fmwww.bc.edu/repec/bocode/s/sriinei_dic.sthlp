{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "sriinei_dic (en espanol)" "help sriinei_dic_es"}{...}
{vieweralsosee "sriinei" "help sriinei"}{...}
{viewerjumpto "Syntax" "sriinei_dic##syntax"}{...}
{viewerjumpto "Description" "sriinei_dic##description"}{...}
{viewerjumpto "Options" "sriinei_dic##options"}{...}
{viewerjumpto "Remarks" "sriinei_dic##remarks"}{...}
{viewerjumpto "Examples" "sriinei_dic##examples"}{...}
{viewerjumpto "Stored results" "sriinei_dic##results"}{...}
{viewerjumpto "Author" "sriinei_dic##author"}{...}
{hline}
{title:Title}

{phang}
{bf:sriinei_dic} {hline 2} Variable dictionary of all .dta datasets in a
folder and its subfolders

{phang}
{it:Version {bf:1.0.0} (04dec2026)}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:sriinei_dic}{cmd:,}
{opt car:peta(folder)}
[{it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Required}
{synopt:{opt carpeta(folder)}}folder to scan, including all subfolders{p_end}

{syntab:Output}
{synopt:{opt ex:cel(file)}}write an Excel workbook (.xlsx or .xls){p_end}
{synopt:{opt sav:ing(file)}}save the variable dictionary as a .dta dataset{p_end}
{synopt:{opt replace}}overwrite {opt excel()} and {opt saving()} files{p_end}
{synopt:{opt append}}add rows to existing {opt excel()} and {opt saving()} files{p_end}
{synopt:{opt clear}}leave the variable dictionary in memory{p_end}

{syntab:Content}
{synopt:{opt bus:car(regex)}}flag variables whose name or label matches {it:regex}{p_end}
{synopt:{opt gru:po(text)}}value of column {cmd:grupo}; default is the folder name{p_end}
{synopt:{opt est:adisticas}}count nonmissing values of each variable (slower){p_end}
{synopt:{opt codif:icacion(name)}}encoding of old datasets; default {cmd:windows-1252}{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}

{pstd}
{cmd:sriinei_dic} opens every .dta dataset in {opt carpeta()} and its
subfolders and builds a variable dictionary: one row per dataset, one row
per variable (name, type, format, label, value label) and one row per
value label. It is meant for folders downloaded with
{helpb sriinei} (one folder per module, {it:COD}{cmd:-Modulo}{it:N}), but
works with any folder of .dta files.

{pstd}
The Excel workbook has these sheets:

{p2colset 9 22 24 2}{...}
{p2col:{cmd:bases}}one row per dataset: module, file, observations, variables, data label{p_end}
{p2col:{cmd:variables}}one row per variable: module, file, position, name, type, format, label, value label, {cmd:encontrada}{p_end}
{p2col:{cmd:valores}}value labels: label name, value, text{p_end}
{p2col:{cmd:errores}}files that could not be read (only if there are any){p_end}
{p2colreset}{...}

{pstd}
By default the data in memory are not changed. Only the first
observation of each dataset is loaded, so it is fast even with large
datasets.


{marker options}{...}
{title:Options}

{phang}
{opt carpeta(folder)} is the folder to scan. Backslashes and a trailing
slash are accepted.

{phang}
{opt excel(file)} writes the dictionary to an Excel workbook. If {it:file}
has no extension, {cmd:.xlsx} is added.

{phang}
{opt saving(file)} saves the variable dictionary (sheet {cmd:variables}) as
a Stata dataset. Datasets saved this way are recognized and are not read
as data the next time the folder is scanned.

{phang}
{opt replace} overwrites the {opt excel()} and {opt saving()} files.

{phang}
{opt append} adds the new rows to the {opt excel()} and {opt saving()}
files, if they exist. Use it to build one dictionary for several folders
(for example, several years); combine it with {opt grupo()} to tell them
apart.

{phang}
{opt clear} leaves the variable dictionary in memory, replacing the data
in memory.

{phang}
{opt buscar(regex)} is a Unicode regular expression. Variables whose name
or label matches it get {cmd:encontrada} = "si". The search ignores case
and accents: {cmd:buscar("codigo")} finds "Código" and {cmd:buscar("P109")}
finds {cmd:p109}. Examples:

{p2colset 9 36 38 2}{...}
{p2col:{cmd:"ubigeo|factor"}}contains "ubigeo" or "factor" ({cmd:|} = or){p_end}
{p2col:{cmd:"ubigeo"}}contains "ubigeo" (geographic code){p_end}
{p2col:{cmd:"^p109"}}starts with p109 ({cmd:^} = starts with); also p1091, p1092...{p_end}
{p2col:{cmd:"^p109(?![0-9])"}}p109, p109_1, p109a, but not p1091{p_end}
{p2col:{cmd:"^fac"}}starts with fac; also catches words like "facilidad"{p_end}
{p2colreset}{...}

{phang}
{opt grupo(text)} is the value stored in column {cmd:grupo}; by default
the last part of {opt carpeta()}, e.g. {cmd:2014} for
{cmd:D:/BD_INEI/MICRODATOS/2014}.

{phang}
{opt estadisticas} loads each dataset completely and adds column
{cmd:n_con_valor} with the number of nonmissing values of each variable.

{phang}
{opt codificacion(name)} is the encoding used to fix labels that are not
valid Unicode (old INEI datasets saved with Stata 13 or earlier); default
{cmd:windows-1252}. Only the dictionary text is fixed; the datasets are not
modified (use {cmd:sriinei, unicode} for that).


{marker remarks}{...}
{title:Remarks}

{pstd}
Column {cmd:modulo} is the {it:COD}{cmd:-Modulo}{it:N} part of the path;
for other folders it is the subfolder relative to {opt carpeta()}. If the
same file name appears twice inside one module (for example, a nested
copy), it is read once. Folders named {cmd:bak.stunicode} (backups made by
{cmd:unicode translate}) are skipped.

{pstd}
Stata variable labels hold at most 80 characters; long questions are
already truncated in the datasets published by INEI.


{marker examples}{...}
{title:Examples}

{pstd}Download the ENA 2014 and build its dictionary{p_end}
{phang2}{cmd:. sriinei, codenc(505) modulo(772/787 947) tipo(spss) destino("D:/BD_INEI/MICRODATOS/2014") subcarpeta convertir unicode}{p_end}
{phang2}{cmd:. sriinei_dic, carpeta("D:/BD_INEI/MICRODATOS/2014") excel("D:/BD_INEI/MICRODATOS/2014/diccionario_2014.xlsx") replace buscar("ubigeo|factor")}{p_end}

{pstd}One dictionary for several years{p_end}
{phang2}{cmd:. foreach a in 2014 2015 2019 {c -(}}{p_end}
{phang2}{cmd:.     sriinei_dic, carpeta("D:/BD_INEI/MICRODATOS/`a'") excel("D:/BD_INEI/MICRODATOS/diccionario.xlsx") append}{p_end}
{phang2}{cmd:. {c )-}}{p_end}

{pstd}Explore the dictionary in Stata{p_end}
{phang2}{cmd:. sriinei_dic, carpeta("D:/BD_INEI/MICRODATOS/2014") buscar("ubigeo|factor") clear}{p_end}
{phang2}{cmd:. list modulo base variable etiqueta if encontrada == "si"}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:sriinei_dic} stores the following in {cmd:r()}:

{synoptset 26 tabbed}{...}
{p2col 5 26 30 2: Scalars}{p_end}
{synopt:{cmd:r(N_bases)}}number of datasets read{p_end}
{synopt:{cmd:r(N_variables)}}number of variables{p_end}
{synopt:{cmd:r(N_errores)}}number of files that could not be read{p_end}
{synopt:{cmd:r(N_encontradas)}}number of variables matching {opt buscar()}{p_end}

{p2col 5 26 30 2: Macros}{p_end}
{synopt:{cmd:r(carpeta)}}folder scanned{p_end}
{synopt:{cmd:r(grupo)}}value of column {cmd:grupo}{p_end}
{synopt:{cmd:r(variables_encontradas)}}names of the variables matching {opt buscar()}{p_end}
{synopt:{cmd:r(excel)}}Excel file written{p_end}
{synopt:{cmd:r(saving)}}dataset saved{p_end}
{p2colreset}{...}


{marker author}{...}
{title:Author}

{pstd}
Andres Talavera Cuya{break}
{browse "https://github.com/atalaveracuya/sriinei"}

{pstd}
Not an official INEI product. License: GNU GPL v3.
