{smcl}
{* 15Dec26}{...}
{hi:help mswtableX}
{hline}

{p 1}{bf:{ul on}Title{ul off}}{p_end}

{p 6}{hi:mswtable} {hline 2} MSWord tables:  descriptive statistics and regression estimates

{p 1}{bf:{ul on}Syntax{ul off}}{p_end}

{p 6 15 2}
{cmd:mswtable}, [ {help mswtable##comopt:{it:options}} ]


{pstd}Required:  {opth mat(string)}{p_end}
{p 17 17}OR{p_end}
{p 15 15}{opth est(string)}{p_end}

{synoptset 22 tabbed}{...}
{marker comopt}{synopthdr:Core Options}
{synoptline}
{synopt :{opth mat(string)}}matrix input: name of matrix
  {p_end}
{synopt :{opth est(string)}}estimates input: names of stored equations
  {p_end}
{synopt :{opth colw:idth(string)}}width of each column (in inches)
  {p_end}
{synopt :{opth dec:imals(string)}}number of decimal places, column- or row-specific
  {p_end}
{synopt :{opth font(string)}}font: type of font, font sizes
  {p_end}
{synopt :{opth title(string)}}title for table
  {p_end}
{synopt :{opth subt:itle(string)}}subtitle for table
  {p_end}
{synopt :{opth note#(string)}}notes placed at foot of table (maximum nine)
  {p_end}
{synopt :{opth ct_set(string)}}column titles: font(bold,italic,underline) and justification
  {p_end}
{synopt :{opth ct(string)}}column titles
  {p_end}
{synopt :{opth rt_set(string)}}row titles: font(bold,italic,underline) and justification
  {p_end}
{synopt :{opth rt(string)}}row titles
  {p_end}
{synopt :{opth outf:ile(string)}}MSWord table: file name and directory
  {p_end}

{marker comopt}{synopthdr:Estimates Options}
{synoptline}
{synopt :{opth est_stat(string)}}equation statistics (N, AIC, etc.)
  {p_end}
{synopt :{opth est_star(string)}}coefficient tests: asterisks
  {p_end}
{synopt :{opth est_se(string)}}coefficient uncertainty and/or tests (se, ci, z, p)
  {p_end}
{synopt :{opth est_vars(string)}}subset of right-hand-side variables to include in table
  {p_end}
{synopt :{opth est_no(string)}}equations omitted from coeff precision ({cmd:est_star},{cmd:est_se})
  {p_end}

{marker comopt}{synopthdr:Additions}
{synoptline}
{synopt :{opth extra#(string)}}extra information rows, below coeff and statistic rows (maximum nine)
  {p_end}
{synopt :{opth add_means(string)}}insert column of means of right-hand-side variables
  {p_end}
{synopt :{opth add_mat(string)}}insert matrix
  {p_end}
{synopt :{opth add_excel(string)}}insert excel spreadsheet
  {p_end}
{synopt :{opth add_cols(string)}}insert blank column(s)
  {p_end}

{marker comopt}{synopthdr:Spanning Titles}
{synoptline}
{synopt :{opth cst_set(string)}}column-spanning titles: font(bold,italic,underline) and justification
  {p_end}
{synopt :{opth cst#(string)}}column-spanning titles, lower level: text and location (maximum ten)
  {p_end}
{synopt :{opth cst1#(string)}}column-spanning titles, higher level: text and location (maximum five)
  {p_end}
{synopt :{opth rst_set(string)}}row-spanning titles: font(bold,italic,underline) and indentation
  {p_end}
{synopt :{opth rst#(string)}}row-spanning titles: text and location (maximum fifteen)
  {p_end}

{marker comopt}{synopthdr:Further Options}
{synoptline}
{synopt :{opth mat(string)}}with "est": estimates input via {opth mat(string)}
  {p_end}
{synopt :{opth title1(string)}}title for table, alternative syntax (two columns)
  {p_end}
{synopt :{space 3}{opth title2(string)}}
  {p_end}
{synopt :{opt firstX}}top data row: extra space after
  {p_end}
{synopt :{opt lastX}}bottom data row: extra space before
  {p_end}
{synopt :{opt extra_place}}reverse placement of rows for {cmd:est_stat} and {cmd:extra#}
  {p_end}
{synopt :{opth tline(string)}}top line in table: format (bold,double)
  {p_end}
{synopt :{opth bline(string)}}bottom line in table: format (bold,double)
  {p_end}
{synopt :{opth cell_enhance(string)}}modify display: append "%"; parentheses/brackets; bold,italic,underline
  {p_end}
{synopt :{opt slim}}do not insert empty rows (rows for aesthetics only)
  {p_end}
{synopt :{opth tabname(string)}}name for putdocx table 
  {p_end}

{marker comopt}{synopthdr:Multiple Panels (max 7)}
{synoptline}
{synopt :{opth mat#(string)}}identifies matrices, panel-specific
  {p_end}
{synopt :{opth est#(string)}}identifies stored equations, panel-specific
  {p_end}
{synopt :{opth est_stat#(string)}}equation statistics, panel-specific
  {p_end}
{synopt :{opth est_vars#(string)}}variable selection, panel-specific
  {p_end}
{synopt :{opth est_no#(string)}}equations omitted from coeff precision, panel-specific
  {p_end}
{synopt :{opth dec#(string)}}number of decimal places, panel-specific
  {p_end}
{synopt :{opth pt_set(string)}}panel titles: font, justification, row-title indentation
  {p_end}
{synopt :{opth pt#(string)}}panel titles, panel-specific
  {p_end}
{synopt :{opt pline}}draw lines separating panels
  {p_end}
{synopt :{opth pspace(string)}}relative size of vertical gap between panels
  {p_end}
{synopt :{opth ct_set(string)}}column titles: font and justification, panel-specific
  {p_end}
{synopt :{opth ct#(string)}}column titles, panel-specific
  {p_end}
{synopt :{opth rt_set(string)}}row titles: font and justification, panel-specific
  {p_end}
{synopt :{opth rt#(string)}}row titles, panel-specific
  {p_end}
{synopt :{opth rst_set(string)}}row-spanning titles: font and indentation, panel-specific
  {p_end}
{synopt :{opth rst##(string)}}row-spanning titles, panel-specific (maximum nine per panel)
  {p_end}
{synopt :{opth extra##(string)}}extra information rows, panel-specific (maximum six per panel)
  {p_end}
{synopt :{opth add_means(string)}}add means of right-hand-side variables, panel-specific
  {p_end}
{synopt :{opth add_mat(string)}}add matrices, panel-specific
  {p_end}
{synopt :{opth cell_enhance#(string)}}modify cell display, panel-specific
  {p_end}


{p 1}{bf:{ul on}Description{ul off}}{p_end}

{pstd} {cmd:mswtable} produces a table in MSWord format (using {cmd:putdocx table}).{p_end}

{pstd} As input, {cmd:mswtable} requires either:{p_end}
{p 6 9} 1. Stata matrix, identified in {cmd:mat}(){p_end}
{p 6 9} 2. Equations stored via {cmd:estimates store}, identified in {cmd:est}(){p_end}

{pstd} {cmd:est}() input can be augmented with:{p_end}
{p 6 9} 3. Means of right-hand-side variables ({cmd:add_means}){p_end}
{p 6 9} 4. Matrix ({cmd:add_mat}){p_end}

{pstd} And both {cmd:mat}() input and {cmd:est}() input can be augmented with:{p_end}
{p 6 9} 5. Excel spreadsheet ({cmd:add_excel}){p_end}

{pstd} {cmd:mswtable} will construct a table with multiple panels (maximum seven
panels).{p_end}

{pstd} The constructed table can be saved as a MSWord table (option {bf:outfile}).
Alternatively, if {bf:outfile} is {ul:not} specified but {bf:tabname} instead, the
table (as named in {bf:tabname}) is available for further development and polishing via
{cmd:putdocx table}.{p_end}

{pstd} {cmd:mswtable} defaults apply the table aesthetics of the author, but the user is
given considerable power to modify.  In particular, option {cmd:slim} eliminates lines that
{cmd:mswtable} inserts for visual appearance only.{p_end}


{p 1}{bf:{ul on}Options{ul off}}{p_end}

{marker comoptd}{it:{dlgtab:core options}}

{phang} {opth mat(string)} identifies the input matrix.{p_end}
{pmore} Example:  {cmd:mat(MAT1)}{p_end}

{phang} {opth est(string)} identifies equations that have been stored via {cmd:estimates store}.  Separate
the equation names with comma or space.  In the MSWord table, the equations are columns ordered left to
right as listed in "string".{p_end}
{p 8 16}{it:notes}:{space 2}Estimation results {ul:must} be stored in r(table) matrix; most/all estimation
procedures do so{p_end}
{p 16 16}{cmd:estimates store} can be applied after {cmd:margins} if the {cmd:post} option has been
specified{p_end}
{p 16 16}Equations are aligned in the MSWord table by matching on the names of the right-hand-side
variables{p_end}
{p 16 16}{cmd:mat}() with "est" modifier is an alternative for input of regression estimates; see
{it:additional options} below.{p_end}
{pmore} Examples:  {cmd:est(mod1 mod2 mod3 mod4)}{p_end}
{p 19}             {cmd:est(eq3,eq2,eq1)}{p_end}

{phang} {opth colw:idth(string)} specifies column widths in inches, left to right.  This includes the   
column for the row titles (first column on left) and the columns requested by {cmd:add_} options
({cmd:add_means}, {cmd:add_mat}, {cmd:add_excel}).  "string" is an array of numbers (decimals
are permitted), separated by comma or space.  Column widths can be repeated via shorthand
"#*#": "3*0.8" is equivalent to "0.8,0.8,0.8".{p_end}
{p 8 8}If {cmd:colwidth}() is not specified, default is 0.8 inch width for all columns except left-hand
row title column set to 1.7 inches.{p_end}
{pmore} Examples:  {cmd:colw(1.2,0.8,0.8,1)}{p_end}
{p 19}             {cmd:colw(1.5 4*1.1 1.2)}{p_end}

{phang} {opth dec:imals(string)} specifies number of decimal places for each column/row, excluding
far-left column (row titles).  Additional columns due to {cmd:add_} options ({cmd:add_means},
{cmd:add_mat}, {cmd:add_excel}) are included.  "string" contains "col" or "row", indicating
column-wise or row-wise application, followed by a set of integers.  "col" is the default and
may be omitted.  Separate items by comma or space.  Shorthand "#*#" simplifies repeating: "4*2"
is equivalent to "2,2,2,2".  The default is one decimal place.{p_end}
{p 8 15} {it:notes}:{space 1}{cmd:decimals} is not functional for {cmd:add_excel} columns that contain
alphabetic characters; even so, include these columns in {cmd:decimals}().{p_end}
{p 15 15}decimal places for equation statistics (N, AIC) are specified separately (see {cmd:est_stat}
below){p_end}
{pmore} Examples:  {cmd:decimals(2 2 2 1)}{p_end}
{p 19}             {cmd:dec(row,5*1,0)}{p_end}

{phang} {opth font(string)} identifies the name of the font and font sizes.  Current 
default font is Cambria, with font sizes (in points):{p_end}
{p 11} 12.5{space 3}title{p_end}
{p 11} 12{space 5}subtitle{p_end}
{p 11} 12{space 5}column and row titles{p_end}
{p 11} 11.5{space 3}body of table{p_end}
{p 11} 10.5{space 3}standard errors, p-values, z-statistics{p_end}
{p 11} 10.5{space 3}notes{p_end}
{p 8 8}Fonts sizes for other table contents - see
{bf:{ul on}Technical Odds and Ends{ul off}} below.{p_end}
  
{p 8}"string" can take two forms:{p_end}
{p 11} (i){space 2}name of font only{p_end}
{p 11} (ii){space 1}name of font and font sizes (in points){p_end}
{pmore} If (ii), the name of font is specified followed by the six font sizes; {ul:all six} sizes
must be specified and ordered as shown above.  Separate by comma or space.  Some font names are
multiple words; place these names within quotation marks.  (Font name and font sizes can be
permanently re-set at lines 192ff in mswtable.ado.){p_end}

{pmore} Examples:  {cmd:font(Garamond,12.5,12,12,12,11,10.5)}{p_end}
{p 19}             {cmd:font("Lucida Sans")}{p_end}
{p 19}             {cmd:font(Arial 12 12 11 10 10 9)}{p_end}

{phang} {opth title(string)} adds a title above the table, and {opth subt:itle(string)} adds
a subtitle.  Place text within quotation marks.  Multiple lines are indicated by using "\"
as separator; maximum is three lines.  Preceding the text:{p_end}
{p 11 17}(i){space 2}font:  "bold" and/or "italic" and/or "underline"{p_end}
{p 11 17}(ii){space 1}justification:  "left", "center" (default), "right"{p_end}
{pmore}Both font and justification can be requested, in either order; separate from
title/subtitle text with comma or space.  Default is not bold/italic/underline and
center-justified.  (For alternative syntax for table title, see {cmd:title1} and
{cmd:title2} below.){p_end}
{pmore} Example:  {cmd:title(bold,left,"Table 2. Regression Results,\by Major Region")}{p_end}

{phang} {opth note1(string)} . . . {opth note9(string)} adds notes to the foot of the table
(maximum nine).  "string" is text within quotes (embedded quotes not allowed).  If lengthy,
it can be convenient to place text in local macro.  Optionally, the display can be formatted:
"bold" and/or "italic" and/or "underline".  Place this request first, separated from text by
comma or space.  A blank row can be inserted via {cmd:note#(" ")}; blank rows are roughly
one-quarter height.  {p_end}
{pmore} Examples:  {cmd:note1(italic,"Significance:    * p<.05   ** p<.01   *** p<.001")}{p_end}
{p 19}             {cmd:note2(" ")}{p_end}
{p 19}             {cmd:note3("`note3'")}{p_end}

{phang} {opth ct_set(string)} formats the column titles {cmd:ct}().  In any order and separated
by comma or space, "string" contains:{p_end}
{p 11 17}(i){space 3}font:  "bold" and/or "italic" and/or "underline"{p_end}
{p 11 17}(ii){space 2}justification:  "left", "center", "right" (default){p_end}
{p 11 17}(iii){space 1}no column title row:  "no_ct"{p_end}
{pmore}Either/both font and justification can be requested.  If {cmd:ct_set} is omitted, column
titles are not bold/italic/underline and they are right-justified.{p_end}
{pmore}"no_ct" deletes the column title row.  Column-spanning titles {cmd:cst#}() are still
allowed, leaving only multi-column column titles.  If "no_ct" is specified and there are
no {cmd:cst#}, {cmd:mswtable} simply draws a single line across the top of the table
({cmd:title} and {cmd:subtitle} are still allowed).{p_end}
{pmore} Example:  {cmd:ct_set(underline,center)}{p_end}

{phang} {opth ct(string)} are column titles.  Separate the titles for each successive column with
"!".  Do {ul:not} embed quotation marks; spaces between words in the title are allowed.  Titles are applied
left to right, beginning with the far left column (row title column) and including columns added via {cmd: add_}
options ({cmd:add_means}, {cmd:add_mat}, {cmd:add_excel}).  By default column titles are right-justified
(see {cmd:ct_set}).  Column titles can be left blank by specifying successive "!" ("!!" or "! !").  Multiple-line
title: "\" serves as linebreak, maximum four lines.{p_end}
{pmore} If {cmd:ct} is not specified, default is input matrix column names.{p_end}
{pmore} Often it is convenient to construct "string" separately as a local macro.{p_end}
{pmore} Example:  {cmd:ct("`ctitles'")}{p_end}

{phang} {opth rt_set(string)} formats the row titles {cmd:rt}().  In any order and separated
by comma or space, "string" contains:{p_end}
{p 11 17} (i){space 3}font:  "bold" and/or "italic" and/or "underline"{p_end}
{p 11 17} (ii){space 2}justification:  "left" (default), "center", "right"{p_end}
{p 11 17} (iii){space 1}right justify "Intercept", if last data row:  "intercept_right"{p_end}
{p 11 17} (iv){space 2}right justify "Total", if last data row:  "total_right"{p_end}
{pmore}Any or all of these can be requested.  If {cmd:rt_set} is omitted, row titles
are not bold/italic/underline and they are left-justified.{p_end}
{pmore} Example:  {cmd:rt_set(center intercept_right)}{p_end}

{phang} {opth rt(string)} are row titles.  Separate the titles for each successive row with
"!".  Do {ul:not} embed quotation marks; spaces between words in the title are allowed.  Row
titles can be left blank by specifying successive "!" ("!!" or "! !").  Multiple-line
titles: "\" serves as linebreak, maximum two lines.  {cmd:rt}() can encompass the
equation statistics rows, adhering to the order in {cmd:est_stat}.{p_end}
{pmore}If {cmd:rt} is not specified, default is input matrix row names.{p_end}
{pmore}As with {cmd:ct}(), it is convenient to make "string" a local macro containing
the row titles.{p_end}

{phang} {opth outf:ile(string)} specifies name for MSWord file and where it is to be saved.  If not   
specified, putdocx table remains open and the table can be referred to as named in {cmd:tabname}().  
Within quotes, full file specification should be provided: exact directory + file name.  "replace"  
(default) or "append" are options; these follow the file specification, with comma or space  
as separator.  If "append", each table is started on a new page ({cmd:putdocx} option "pagebreak").  
A further option is "landscape"; this requests landscape orientation (default is portrait).{p_end}
{pmore} Example:  {cmd:outf("c:/Users/johnc/project1/analysis/tab1", append landscape)}{p_end}


{marker comoptd}{it:{dlgtab:estimates options}}

{phang} {opth est_stat(string)} requests equation "statistics" (N, AIC, etc).  
These are placed at the bottom of the table, following the coefficients.  "string"
contains sets of 2-3 elements, in this order and separated by comma or space:{p_end}
{p 11 16} (i){space 3}name of the statistic (Stata naming convention){p_end}
{p 11 16} (ii){space 2}number of decimal places to be displayed{p_end}
{p 11 16} {iii){space 1}"bold" and/or "italic" and/or "underline" (default is none){p_end}
{pmore} (i) and (ii) are mandatory, (iii) is optional.  Multiple statistics can be requested
- separate with "!".  Certain statistics are renamed, e.g. "r2_a" becomes "Adjusted R-squared".
(For further renaming, insert at lines 315ff in mswtable.ado.){space 2}Alternatively, statistic
names can be applied via {opth rt(string)}.{p_end}
{pmore} Examples:  {cmd:est_stat(N,0 ! r2_a,2 ! bic,1)}{p_end}
{p 19}             {cmd:est_stat(N 0 ! r2_a 2)}{p_end}
{p 19}             {cmd:est_stat(r2_a 2 italic ! bic 1 italic ! N 0 italic bold)}{p_end}

{phang} {opth est_star(string)} requests that asterisks be placed on the regression coefficients,
immediately to the right.  "string" is a listing of p-value thresholds (maximum three), separated
by comma or space; they {ul:must} be listed in descending order.  In the MSWord table, the first p-value
will be denoted by one asterisk, the second by two, and the third by three.  Default values are 
0.05, 0.01, and 0.001; {cmd:est_star} without arguments requests these three.  {cmd:mswtable} does
not automatically generate a footnote indicating what the asterisks represent, this must be done
manually (e.g. as {cmd:note1}).{p_end}
{pmore} Examples:  {cmd:est_star}{p_end}
{p 19}             {cmd:est_star(0.10 0.05)}{p_end}

{phang} {opth est_se(string)} requests inclusion of regression coefficients' uncertainty or statistical
tests.  The available items for "string" are many; they fall into four categories:{p_end}

{pmore} (i){space 3}One of the following:{p_end}
{p 14 22}        "se"{space 4}standard error{p_end}
{p 14 22}        "ci"{space 4}confidence interval (95%){p_end}
{p 14 22}        "ci()"{space 2}confidence interval, specifying:  p-value, font size, comma vs. dash separator (see below){p_end}
{p 14 22}        "z"{space 5}z-statistic (for some models, t-statistic){p_end}
{p 14 22}        "p"{space 5}p-value for z-statistic (two-sided test){p_end}

{p 8 14} (ii){space 2}"below" or "beside" or "beside()":  this is placement of item (i) either below or immediately
to the right of the coefficient.  "beside" placement is incompatible with {cmd:est_star}.{p_end}

{p 8 14} (iii){space 1}"paren" or "bracket":  enclose in parentheses or brackets{p_end}

{p 8 14} (iv){space 2}"bold" and/or "italic" and/or "underline":  font display{p_end}

{p 8 8} Separate the items with comma or space.  Any or all can be specified, in any order.  The
defaults are: "se", "below", no parentheses/brackets, no bold/italic/underline.  {cmd:est_se} without
arguments requests these.{p_end}

{pmore} Within one {opth est_se(string)}, two items can be requested (i.e. "below" and "beside").  Separate
with "!".{p_end}

{pmore} "beside()" requests "beside" placement, and within the parentheses (separated by comma or space):{p_end}
{p 11 19}- text for column titles, within quotation marks ({ul:must} be first element within parentheses){p_end}
{p 11 19}- "bold" and/or "italic" and/or "underline" - font for column titles text{p_end}
{p 11 19}- width of columns (in inches){p_end}
{p 11 19}- number of spaces to be inserted in front of column titles and contents of each cell{p_end}
{p 10 10}The second, third and fourth items are optional and can occur in any order.  For the third and
fourth, {cmd:mswtable} assumes:{p_end}
{p 11 19}- if numeric >=.40 & <2: column width (inches){p_end}
{p 11 19}- if numeric >=2 & <=5: number of spaces to insert ({ul:must} be integer){p_end}

{pmore} "ci()" is syntax for specifying within the parentheses: p-value, size of font, and comma vs. dash.{p_end}
{p 11 13}- if numeric <.40:  p-value (default is .05){p_end}
{p 11 13}- if numeric >5:  font size (default is 1.5-point less than body-of-table font){p_end}
{p 11 13}- if "dash":  separate lower and upper bounds with dash (default is comma){p_end}
{p 10 10} Any or all of these can be specified, in any order; separate by comma or space.{p_end}

{p 8 52}Examples:   {cmd:est_se}{space 27}standard error, below, no parentheses/brackets{p_end}
{p 19 52}           {cmd:est_se(z beside paren italic)}{space 4}z-statistic, beside, in parentheses, italic{p_end}
{p 19 52}           {cmd:est_se(p beside("p value",1,3))}{space 2}p value, beside, no parentheses/brackets,
"p value" columm title, 1.0 inch column width, 3 extra spaces{p_end}
{p 19 52}           {cmd:est_se(ci(.10))}{space 18}90% confidence interval, below, no parentheses/brackets{p_end}
{p 19 52}           {cmd:est_se(ci(10.5,dash),brackets)}{space 3}95% confidence interval, font size 10.5,
separate by dash, below, in brackets{p_end}
{p 19 52}           {cmd:est_se(italic)}{space 19}standard error, below, no parentheses/brackets, italic{p_end}
{p 19 52}           {cmd:est_se(paren ! p beside italic)}{space 2}standard error, below, in
parentheses;{space 2}pvalue, beside, no parentheses/brackets, italic{p_end}

{phang} {opth est_vars(string)} specifies which right-hand-side variables to include in the table (default
is all variables).  "string" are the names of the variables, separated by comma or space.  These are the
names employed in the regression procedure, not as re-named via {cmd:rt}().  Factor variable notation must
be simplified to "i.<{it:variable}>", e.g. "i.region" not "ib3.region".  Intercept must be explicitly
requested (usually "_cons").{p_end}
{p 8 15}{it:note}:{space 2}{cmd:rt}() and {cmd:rst}() must take into account the omission of rows due to
{cmd:est_vars}().  Also, {cmd:dec}() and {cmd:cell_enhance}() with "row" setting.{p_end}
{pmore}Example:  {cmd:est_vars(schooling,i.region,_cons)}{p_end}

{phang} {opth est_no(string)} singles out equations for which {cmd:est_star} and {cmd:est_se} are
{ul:not} applied (i.e. only coefficients are shown).  "string" identifies equations, as named in
{cmd:est}(), to be excluded from {cmd:est_star} and {cmd:est_se}.  Separate by comma or space.  The
default is to apply {cmd:est_star} and {cmd:est_se} to all equations.{p_end}
{p 8 15}{it:note}:{space 2}{cmd:est_no}() deletes columns in "beside" placement and leaves cells
empty in "below" placement.{p_end}
{pmore}Example:  {cmd:est_no(eq4 eq5)}{p_end}


{p 1}{bf:{ul on}Examples: Core Options Only{ul off}}{p_end}
{asis}

    Matrix input
    ------------

    #d ;

    local ctitles
    "Region !
     Mean\DFS !
     Mean\IFS !
     N\Surveys ! ";

    local regions 
    "East & Southern Africa ! 
     Middle & West Africa !
     Latin America & Caribbean !
     South & Southeast Asia !
     West Asia & North Africa !
     All Regions";

     mswtable, mat(TAB11) 
               colw(2.1,0.8,0.8,1)
               dec(1,1,0)
               title("Table 1.  Mean DFS and Mean IFS")
               ct("`ctitles'") 
               rt("`regions'") 
               note1("Sample:  currently-in-union women ages 15-49")
               outf("$D/analysis/tab1", append);


     Estimates input
     ---------------

     #d ;

     local cols
     "Explanatory Variables !
      1 !
      2 !
      3 !
      4 !";

     local xvars 
     "Total Fertility Rate ! 
      Contraceptive prevalence !
      % births unwanted !
      Mean ideal number !
      Cure fraction !
      East & Southern Africa !
      Middle & West Africa !
      Latin America & Carib !
      South & Southeast Asia !
      West Asia & North Africa !
      Intercept !
      Number of surveys !
      R-squared (adjusted) !
      BIC";

      mswtable, est(eq1 eq2 eq3 eq4)
                colw(2.0,1.0,0.8,0.8,0.8) 
                dec(2 2 1 1)
                est_stat(N,0! r2_a,2! bic,1)
                est_star(.10,.01,.001) 
                est_se
                title("Table 2.  Modeling DFS")
                subt("OLS Estimates")
                note1(italic "Significance:    * p<.05   ** p<.01   *** p<.001")
                note2(" ")
                note3("Standard error in parentheses")
                ct("`cols'")
                rt("`xvars'")
                outf("$D/analysis/tab2");

      mswtable, est(eq1 eq2 eq3 eq4) 
                colw(2.0,1.0,3*0.8) 
                dec(4*1)
                est_stat(N,0! r2_a,2! bic,1)
                est_se(ci,beside,bracket)
                title(bold,"Table 2.  Modeling DFS")
                subt(bold,"OLS Estimates")
                note1("`NOTE1'")
                note2(" ")
                note3("`NOTE3'")
                ct_set(underline)
                ct("`cols'")
                rt_set(right)
                rt("`xvars'")
                outf("$D/analysis/tab2", append landscape);


{smcl}
{marker comoptd}{it:{dlgtab:additions}}

{phang} {opth extra1(string)} . . . {opth extra9(string)} are additional rows of information.  
These are added to the foot of the table, following data specified in {cmd:mat}() or {cmd:est}()
and also following equation statistics ({cmd:est_stat}()) but prior to {cmd:note#}.  Each 
"string" contains column-by-column text, starting with the first column on left (row-title column).
Columns inserted due to {cmd:add_means}, {cmd:add_mat}, or {cmd:add_excel} must be represented.   
Separate the column entries with "!", and do {ul:not} embed quotation marks.  Spaces within
entries are allowed.  To format font, {ul:first} entry in {cmd:extra#} can be "bold" and/or
"italic" and/or "underline".  Cells can be left blank by successive "!" ("!!" or "! !").  Blank
rows (i.e. entirely "!!!!") are roughly 40% height.{p_end}
{pmore} Examples:  {cmd:extra1(State fixed effects !No !No !Yes !Yes)}{p_end}
{p 19}             {cmd:extra1(Ridiculous model ! ! Yes ! Yes)}{p_end}
{p 19}             {cmd:extra1(bold italic ! State Fixed Effects !No !Yes !No !Yes)}{p_end}

{phang} {opth add_means(string)} requests addition of column of mean values of the right-hand-side variables.  
"string" contains two items, in this order and separated by comma or space:{p_end}
{p 11 16} (i){space 2}"left" or "right" - whether the means will be the far-left or far-right column{p_end}
{p 11 16} (ii){space 1}equation name - must be among the equation names in {cmd:est}(){p_end}
{pmore} "left" is the default for item (i) and may be omitted.{p_end}
{pmore}The following options {ul:must} account for the {cmd:add_means} column: 
{cmd:colwidth}, {cmd:dec}, {cmd:ct}, {cmd:cst#}, {cmd:cst1#}, {cmd:extra#}{p_end}
{pmore}Examples:  {cmd:add_means(eq1)}{p_end}
{p 19}            {cmd:add_means(right,eq1)}{p_end}

{phang} {opth add_mat(string)} requests insertion of a matrix.  This enables one to augment a table of 
estimation results with other numerical information.  "string" contains two items, in this order and
separated by comma or space:{p_end}
{p 11 16} (i){space 2}"left" or "right" - whether the matrix will become the far-left or far-right columns{p_end}
{p 11 16} (ii){space 1}matrix name{p_end}
{pmore}"left" is the default for item (i) and may be omitted.
The matrix will be inserted at the top row.  It may have fewer rows than the remainder of the table.
And the matrix may contain missing values (".") - {cmd:mswtable} replaces these with " ".{p_end}
{pmore}The following options {ul:must} account for the {cmd:add_mat} columns: 
{cmd:colwidth}, {cmd:dec}, {cmd:ct}, {cmd:cst#}, {cmd:cst1#}, {cmd:extra#}{p_end}
{pmore}Examples:  {cmd:add_mat(SUM)}{p_end}
{p 19}            {cmd:add_mat(right ZZ)}{p_end}

{phang} {opth add_excel(string)} requests insertion of an excel spreadsheet.  Among other uses, this facilitates
inclusion of alphanumeric columns.  "string" contains two items, in this order and separated by
comma or space:{p_end}
{p 11 16} (i){space 2}"left" or "right" - whether the spreadsheet will become the far-left or far-right columns{p_end}
{p 11 16} (ii){space 1}spreadsheet file (full specification - directory + file name + xlsx){p_end}
{pmore}"left" is the default for item (i) and may be omitted.
The spreadsheet is inserted at the top row.  It may have fewer rows than the remainder
of the table.  And the spreadsheet may contain missing values (".") - {cmd:mswtable} replaces
these with " ".  The spreadsheet must {ul:not} have a first row containing column
titles.{p_end}
{p 8 15}{it:note}:{space 2}{cmd:decimals}() is not applied if an excel column contains alphabetic
or alphanumeric values; even so, include these columns in {cmd:dec}().{p_end}
{pmore}The following options {ul:must} account for the {cmd:add_excel} columns: 
{cmd:colwidth}, {cmd:dec}, {cmd:ct}, {cmd:cst#}, {cmd:cst1#}, {cmd:extra#}{p_end}
{pmore} Example:  {cmd:add_excel(right,"c:/Users/johnc/data/info1.xlsx")}{p_end}

{phang} {cmd:add_} options - compatibilities:{p_end}
{p 8 10} - {cmd:add_means} and {cmd:add_mat} supplement {cmd:est}() input but {ul:not} {cmd:mat}() input{p_end}
{p 8 10} - {cmd:add_means} and {cmd:add_mat} {ul:cannot} be requested together{p_end}
{p 8 10} - {cmd:add_excel} can supplement either {cmd:est}() or {cmd:mat}() input{p_end}
{p 8 10} - {cmd:add_excel} and {cmd:add_mat}: if both are requested, excel is placed on outside
(far left or far right){p_end}

{phang} {opth add_cols(string)} requests insertion of blank columns.  Typically this is
for visual purposes, i.e. clear separation of sets of columns.  "string" consists of
pairs:{p_end}
{p 11 16} (i){space 2}column {ul:before which} blank column will be inserted{p_end}
{p 11 16} (ii){space 1}width of column, in inches (decimals are permitted){p_end}
{pmore} Separate (i) and (ii) with comma or space.  Multiple insertions can be
requested - separate with "!".  Item (i) refers to columns in the data matrix, 
i.e. excluding left-hand column (row title column) but including extra columns due to
{cmd:add_} options ({cmd:add_means}, {cmd:add_mat}, {cmd:add_excel}).{p_end}
{pmore} Example:  {cmd:add_cols(3,0.2 ! 6,0.4)}{p_end}


{marker comoptd}{it:{dlgtab:spanning titles}}

{phang} {opth cst_set(string)} formats the column-spanning titles {cmd:cst#} and {cmd:cst1#}.
Alternatively, {opth cst_set1(string)} and {opth cst_set11(string)} format the first-level
and second-level, respectively.  In either order and separated by comma or space, "string"
contains:{p_end}
{p 11 17} (i){space 2}font:  "bold" and/or "italic" and/or "underline"{space 2}OR{space 2}"none"{p_end}
{p 11 17} (ii){space 1}justification:  "left", "center" (default), "right"{p_end}
{pmore}Both font and justification can be requested.  Default font is underline.{p_end}
{pmore} Examples:  {cmd:cst_set(bold right)}{p_end}
{p 19}             {cmd:cst_set1(underline,center)}{space 2}{cmd:cst_set11(bold,center)}{p_end}

{phang} {opth cst1(string)} . . . {opth cst10(string)} are column titles that span multiple
columns.  They are placed in a row immediately above the main column-by-column titles, and by
default are underlined and centered (see {cmd:cst_set}).  Contents of {cmd:cst#} are as follows,
in this order and separated by comma or space:{p_end}
{p 11 17} (i){space 3}text for title, in quotes{p_end}
{p 11 17} (ii){space 2}starting column for spanning title{p_end}
{p 11 17} (iii){space 1}number of columns to be spanned{p_end}
{pmore}Item (i):{space 2}multiple-line title: "\" serves as linebreak, maximum three lines.{p_end}
{pmore}Item (ii):{space 1}"starting column" refers to the data matrix (i.e. far-left row title column
is excluded).{p_end}
{pmore}Items (ii) and (iii):{space 1}columns due to {cmd:add_means}, {cmd:add_mat} or {cmd:add_excel} are
counted, but {ul:not} columns inserted for {cmd:est_star} or {cmd:est_se} or {cmd:add_cols}.{p_end}
{p 8 15}{it:note}:{space 1}{cmd:cst1}...{cmd:cst#} in terms of columns {ul:must} be ordered left to right.{p_end}
{pmore} Examples:  {cmd:cst1("Means" 1 2)}{p_end}
{p 19}             {cmd:cst2("Demographic\Variables",3,3)}{p_end}

{phang} {opth cst11(string)} . . . {opth cst15(string)} are higher-level column-spanning titles placed  
above {cmd:cst1}-{cmd:cst10}.  The syntax is identical to {cmd:cst1}-{cmd:cst10}, except maximum is two lines.  
{cmd:cst11}-{cmd:cst15} presume {cmd:cst1}-{cmd:cst10} has been specified.{p_end}

{phang} {opth rst_set(string)} specifies two optional features of the row-spanning titles {cmd:rst#},
in either order and separated by comma or space:{p_end}
{p 11 16} (i){space 2}font: "bold" and/or "italic" and/or "underline"{p_end}
{p 11 16} (ii){space 1}indentation: indent row titles encompassed by row-spanning title{p_end}
{pmore} Default is neither (i) nor (ii) and left-justified.{p_end}
{pmore} Syntax for indentation is either: "indent" (3 spaces); "indent()", with number of
spaces (1-8) in parentheses.{p_end}
{pmore} Examples:  {cmd:rst_set(underline)}{p_end}
{p 19}             {cmd:rst_set(bold,indent)}{p_end}

{phang} {opth rst1(string)} . . . {opth rst15(string)} are row-spanning titles, i.e. titles that apply to multiple
rows.  The rows might be, for example, categories of a variable (e.g. for place of residence, "rural" "small city"
"large city").  The row-spanning title is inserted above the rows to which it applies - text as specified, with
the remainder of the row blank.  It is left-justified.  The spanning title may be bold and/or underlined and/or
italic, or none of these (default); see {cmd:rst_set}.  Each {cmd:rst#} consists of the following, in this
order and separated by comma or space:{p_end}
{p 11 17} (i){space 3}text for title, in quotes{p_end}
{p 11 17} (ii){space 2}row {ul:before which} spanning title will be inserted{p_end}
{p 11 17} (iii){space 1}number of rows encompassed by spanning title{p_end}
{pmore}Item (i):{space 2}one line only{p_end}
{pmore}Item (ii):{space 1}"starting row": do {ul:not} count rows inserted for previous row-spanning titles{p_end}
{p 8 15} {it:note}: {cmd:rst#} {ul:must} be ordered top to bottom of the table{p_end}
{pmore} Example:  {cmd:rst1("Place of Residence",4,3)}{p_end}


{marker comoptd}{it:{dlgtab:further options}}

{phang} {opth mat(string)} with "est" preceding the matrix name (separated by comma or space)
identifies matrix that contains estimation results.  This matrix {ul:must} consist of four rows
in this order and labeled: "b", "se", "z" (or "t"), and "pvalue".  (Columns are assumed to be
variables.){space 2}Multiple estimation results can be stacked, each consisting of four rows; 
{cmd:mswtable} processes the sets of four rows successively, each set treated as, effectively,
an equation.  There {ul:must} also be:{p_end}
{p 8 10} - global macro "DF_#_#" containing the residual degrees of freedom, usually
[e(N)-(e(df_m)+1)]; the indexing of "DF_#_#" is, first, panel number and, second,
equation number.{p_end}
{p 8 10} - if {cmd:est_stat}() is requested, global macros containing the values of
the statistics: "STAT_#_#_string", with "#" indexing first the panel and second the
equation and "string" the standard Stata name for the statistic, e.g. "STAT_1_1_N" and
"STAT_1_3_chi2".{p_end}
{pmore} {cmd:est_} options can be requested: {cmd:est_star}(), {cmd:est_stat}(), {cmd:est_se}(),
{cmd:est_vars}(), {cmd:est_no}().  {cmd:add_mat}() and {cmd:add_excel}() are allowed but not
{cmd:add_means}().{p_end}
{pmore} Motivation for {opth mat(string)} with "est": flexibility in constructing tables
that present multi-equation estimations, e.g. {cmd:mlogit}.{p_end}
{pmore} Examples:  {cmd:mat(est,MAT1)}{p_end}

{phang} {opth title1(string)} and {opth title2(string)} is two-column alternative to
{opth title(string)}.  Syntax and options are same as {cmd:title}, except:{p_end}
{p 11 16} (i){space 2}default horizontal justification for both columns is "left"{p_end}
{p 11 16} (ii){space 1}default width of {cmd:title1} is 0.8 inches, which can be modified
by specifying numeric value preceding text{p_end}
{pmore} Subtitle, if requested, is placed in {cmd:title2} column.{p_end}
{pmore} Example:  {cmd:title1(bold,1.2,"Table A.11.")}{space 2}{cmd:title2("Full Regression Results, by Major Region")}{p_end}

{phang} {opt firstX} and {opt lastX} request insertion of low-height row between:{p_end}
{p 11 16} (i){space 2}first data row and next row  [{cmd:firstX}]{p_end}
{p 11 16} (ii){space 1}last data row and previous row  [{cmd:lastX}]{p_end}
{pmore} These are for visual enhancement and might be appropriate if, for example, the first
or last row is "Total", or to provide some separation for the regression intercept.  (Under
{cmd:est_} input, last data row is last coefficient row, excluding rows due to
{cmd:est_stat}.){space 2}In multi-panel tables, this request is carried out panel-by-panel.{p_end}

{phang} {opt extra_place} reverses the placement of the {cmd:est_stat} and {cmd:extra#} rows.
The default order is {cmd:est_stat} followed by {cmd:extra#}.{p_end}

{phang} {opth tline(string)} and {opth bline(string)} control the appearance of the lines:{p_end}
{p 11 18} {cmd:tline}: at the top of table (above column titles but below title and subtitle){p_end}
{p 11 18} {cmd:bline}: at the bottom of table (immediately before any notes){p_end}
{pmore} Options: "bold" and/or "double" (double line).  If both, separate by comma or
space.  The default is non-bold single line.{p_end}

{phang} {opth cell_enhance(string)} modifies the cell display.  There are three variants
of {cmd:cell_enhance}(), modifying columns, rows or cells.  These are modifications of
elements in the data matrix, including {cmd:add_means}(), {cmd:add_mat}(), and
{cmd:add_excel}() additions but excluding {cmd:est_stat} rows and additions due to
{cmd:est_star} and {cmd:est_se}.{p_end}
{p 8 8}{cmd:add_excel} matrices, eligibility for modification:{p_end}
{p 8 11}- "col" option:{space 2}{cmd:add_excel} columns eligible (except appending "%"){p_end}
{p 8 11}- "row" option:{space 2}{cmd:add_excel} cells {ul:not} eligible{p_end}
{p 8 11}- "cell" option:{space 1}{ul:numeric} {cmd:add_excel} cells eligible{p_end}

{phang} {opth cell_enhance(string)}, {bf:column} or {bf:row}:  "string" begins with "col" 
or "row"; "col" is default and can be omitted.  One-by-one requests are then separated
by "!'.  Each request consists of two items:{p_end}
{p 8 10}- Column number or row number in the data matrix; column number excludes left-hand
row-title column but includes columns due to {cmd:add_means}(), {cmd:add_mat}(), and
{cmd:add_excel}().{p_end}
{p 8 10}- Display modification(s), in any order and separated by comma or space:{p_end}
{p 11 13} "percent": append "%"{p_end}
{p 11 13} "paren": enclose in parentheses{p_end}
{p 11 13} "bracket": enclose in brackets{p_end}
{p 11 13} "bold" and/or "italic" and/or "underline"{p_end}
{pmore} Examples:  {cmd:cell_enhance(row ! 2,percent,paren ! 4,percent,paren ! 5,bracket)}{p_end}
{p 19}             {cmd:cell_enhance(4 percent italic ! 6 percent italic ! 7 bracket italic bold)}{p_end}

{phang} {opth cell_enhance(string)}, {bf:cell}:  "string" consists of "cell", then "!", followed
by two items, in this order:{p_end}
{p 8 10} - Within quotation marks, a statement to be used in "if" expression; the statement must
contain "C" or "Z" or "P", denoting coefficient, z-statistic, or p-value; typically the statement
contains "<" or ">", followed by a numeric value.{p_end}
{p 8 10} - Display modification(s), in any order and separated by comma or space:{p_end}
{p 11 13} "percent": append "%"{p_end}
{p 11 13} "paren": enclose in parentheses{p_end}
{p 11 13} "bracket": enclose in brackets{p_end}
{p 11 13} "bold" and/or "italic" and/or "underline"{p_end}
{p 11 18} {it:notes}:{space 1}"C" can be used to denote cell contents in non-estimation
matrices; this includes matrices due to {cmd:mat}(), {cmd:add_means}(), {cmd:add_mat}(), and
{cmd:add_excel}() (in the latter, only numeric cells).{p_end}
{p 18 18}"Z" and "P" apply only to estimation results {cmd:est}().{p_end}
{pmore} Examples:  {cmd:cell_enhance(cell ! "C>=0 & C<5" italic bold)}{p_end}
{p 19}             {cmd:cell_enhance(cell ! "(Z>1.96 & Z<.) | Z<-1.96",bracket,bold)}{p_end}

{phang} {opt slim} eliminates rows that contain no information.  These are rows {cmd:mswtable} inserts
with the aim of improving visual clarity.  {cmd:slim} does {ul:not} prevent: empty {cmd:note#} rows
(user-specified); empty {cmd:extra#} rows (user-specified); {cmd:firstX} and {cmd:lastX}.{p_end}

{phang} {opth tabname(string)} gives a name to the table, for {cmd:putdocx} use.  
The name can be used post-{cmd:mswtable} if the table is not saved (i.e. no {cmd:outfile} option),
allowing for additions or other enhancements to the table via {cmd:putdocx table}.{p_end}


{p 1}{bf:{ul on}More Examples{ul off}}{p_end}
{asis}

    Matrix input
    ------------

    #d ;

     mswtable, mat(TAB11) 
               colw(2.1,0.8,0.8,1)
               dec(1,1,0)
               title("Table 1.  Mean DFS and Mean IFS")
               subt("Estimates by Region")
               ct_set(underline)
               ct("`ctitles'") 
               rt("`regions'") 
               lastX
               note1("Sample:  currently-in-union women ages 15-49")
               note2(" ")
               note3("DFS = Desired Family Size")
               note4("IFS = Ideal Family Size")
               outf("$D/analysis/tab1");

     mswtable, mat(TAB11) 
               colw(2.1,0.8,0.8,1)
               dec(1,1,0)
               title("Table 1.  Mean DFS and Mean IFS")
               subt("Estimates by Region")
               ct_set(no_ct) 
               cst_set(italic)
               cst1("Means",1,2) cst2("Sample",3,1)
               rt_set(total_right)
               rt("`regions'") 
               lastX
               note1("Sample:  currently-in-union women ages 15-49")
               note2(" ")
               note3("DFS = Desired Family Size")
               note4("IFS = Ideal Family Size")
               outf("$D/analysis/tab1");


     Estimates input
     ---------------

     #d ;

      mswtable, est(eq1 eq2 eq3 eq4) 
                colw(2.0,4*0.8,1.0) 
                dec(4*2 1)
                est_stat(N,0! r2_a,2! bic,1)
                est_star 
                est_se(paren)
                add_means(right eq4)
                add_cols(1,0.2 ! 5,0.2)
                title("Table 2.  Modeling DFS")
                subt("OLS Estimates")
                extra1(bold ! State fixed effects !No !No !Yes !Yes)
                extra2(bold ! Ridiculous model !Yes !No !Yes !No)
                note1(italic ! "Significance:    * p<.05   ** p<.01   *** p<.001")
                ct("`cols'")
                rt("`xvars'")
                lastX
                outf("$D/analysis/tab2", append);

      mswtable, est(eq1 eq2 eq3 eq4)   
                colw(2.0,2*0.7,4*0.8) 
                dec(2,1,4*2)
                est_no(eq4)
                est_stat(N,0,italic! r2_a,2,italic! bic,1,italic)
                est_se(ci(.01,10),bracket)
                add_excel("c:/Users/johnc/data/info1.xlsx")
                title1("Table 11.") 
                title2("Modeling Desired Family Size [DFS],\by Major Geopolitical Region")
                subt("Linear Regressions, with Fixed Effects for State")
                extra1(State fixed effects !No !No !Yes !Yes)
                extra2(Ridiculous model !Yes !No !Yes !No)
                note1("0.90 confidence interval in brackets")
                note2(" ")
                note3("Sample:  Women Ages 30+")
                cst_set(right)
                cst("Equations",4,4)
                ct_set(underline)
                ct("`cols'")
                rt("`xvars'")
                rst_set(underline,indent)
                rst1("Demographic",1,5)  rst2("Region",6,5)
                outf("$D/analysis/tab3", landscape);


{smcl}
{marker comoptd}{it:{dlgtab:multiple panels (max 7)}}

{p 4 11} {it:note}:{space 2}All panels must depend on same input mode: {cmd:mat}() OR
{cmd:est}() OR {cmd:mat}(est,).  (I hope to relax this in next version of
{cmd:mswtable}.){space 2}Also fixed across panels are the number of columns and column
widths {cmd:colwidth}().{p_end}

{phang} Further, these options lack panel-specific variants:{p_end}
{pmore} - {opth est_star(string)}, {opth est_se(string)}{p_end}
{pmore} - {opth cst_set(string)}, {opth cst#(string)}{p_end}
{pmore} - {opth add_excel(string)}{p_end}

{phang} {opth mat1(string)} . . . {opth mat7(string)} identifies the input matrices, panel-by-panel.  The  
suffix indexes the panel.  These are stacked in sequential order, hence all matrices must contain the same
number of columns.  Note that {cmd:mswtable} respects empty cells, and replaces "." with " ".{p_end}

{phang} {opth mat#(string)} with "est" preceding the matrix name in {opth mat1(string)} indicates that
all panels will contain estimation results via {cmd:mat}() input.  See above ("further options") for
required structure of matrices.  If "est" precedes matrix name in {cmd:mat1}(), this mode of data input
{ul:must} characterize all panels, and "est" need not be specified again.{p_end}

{phang} {opth est1(string)} . . . {opth est7(string)} identifies the names of equations available
via {cmd:estimates store}, panel-by-panel.  See {cmd:est} above.  
The suffix indexes the panel.  These are stacked in sequential order, hence all panels must contain the
same number of equations.{p_end}
{pmore} Examples:  {cmd:est1(mod11 mod12 mod13 mod14)}{p_end}
{p 19}             {cmd:est2(mod21 mod22 mod23 mod24)}{p_end}

{phang} {opth est_stat1(string)} . . . {opth est_stat7(string)} requests equation "statistics" (N, AIC, etc),
panel-by-panel.  For syntax, see {cmd:est_stat} above.  If only {cmd:est_stat}() is specified, the same equation
statistics are provided for every panel.{p_end}

{phang} {opth est_vars1(string)} . . . {opth est_vars7(string)} specifies right-hand-side variables to
show, panel-by-panel.  For syntax, see {cmd:est_vars} above.  If only {cmd:est_vars}() is specified,
the same set of variables is selected for every panel.{p_end}

{phang} {opth est_no1(string)} . . . {opth est_no7(string)} are panel-specific {cmd:est_no}
requests.  For syntax, see {cmd:est_no} above.  {cmd:est_no}() is treated as {cmd:est_no1}().  For
any specific column, if all panels are {cmd:est_no} in "beside" placement, the "beside" column
is deleted.{p_end}

{phang} {opth dec1(string)} . . . {opth dec7(string)} sets the decimal places panel-by-panel.  For
syntax, see {cmd:decimals} above.  "col" vs "row" can be panel-specific.  If only {cmd:decimals}()
is specified, this is applied to every panel.{p_end}

{phang} {opth pt_set(string)} specifies format of panel titles {cmd:pt#}, and also row title
indentation.  Separate with comma or space:{p_end}
{p 11 17} (i){space 3}title font:  "bold" and/or "italic" and/or "underline" (default) OR "none"{p_end}
{p 11 17} (ii){space 2}title justification:  "left" (default), "center", "right"{p_end}
{p 11 17} (iii){space 1}indentation: indent row titles (+ row-spanning titles) within panels{p_end}
{p 8 8} Any/all three can be requested.  Default is underline, left justified, no indentation.{p_end}
{pmore} Syntax for indentation is either: "indent" (3 spaces); "indent()", with number of spaces
(1-8) in parentheses.{p_end}
{pmore} {cmd:pt_set}() can be panel-specific: within one {cmd:pt_set}(), embed successive
panel-specific specifications using "!" as separator.  If only one is provided, this is applied
to all panels.{p_end}
{pmore} Example:   {cmd:pt_set(bold,indent(5))}{p_end}

{phang} {opth pt1(string)} . . . {opth pt7(string)} are titles for the panels. The suffix indexes
the panel.  Text should be enclosed in quotes.  Multiple-line title: "\" serves as linebreak, maximum
two lines.  In the MSWord table, each panel title is inserted as a separate row.{p_end}
{pmore}Panel titles are optional: titles may be provided for all, some, or none of the panels.{p_end}

{phang} {opt pline} draws single lines separating the panels.  
The lines are drawn immediately above the panel titles (if any).{p_end}

{phang} {opth pspace(string)} specifies size of vertical gap between panels: "large" or "small"
relative to default.{p_end}

{phang} {cmd:ct_set}() can be panel-specific: within one {cmd:ct_set}(), embed successive
panel-specific specifications using "!" as separator.  For syntax, see {cmd:ct_set}
above.  If only one is provided, this is applied to all panels.  "no_ct" option is only
relevant for first panel (top of table).{p_end}

{phang} {opth ct1(string)} . . . {opth ct7(string)} contain panel-specific text labels for the
columns, with the suffix indexing the panel.  See {cmd:ct}() above.  If only {opth ct(string)}
is specified, one set of column titles is placed at the top of the table.{p_end}
{pmore} After the first panel, extra lines are inserted for the {cmd:ct#}() titles.  The extra
line is inserted immediately above the panel titles {cmd:pt}(), if any, and immediately below
the panel lines {cmd:pline}, if requested.  (Placement above panel title conforms to layout
for the first panel at the top of the table.){space 2}A single line is drawn beneath the
{cmd:ct#}().{p_end}

{phang} {cmd:rt_set}() can be panel-specific: within one {cmd:rt_set}(), embed successive
panel-specific specifications using "!" as separator.  For syntax, see {cmd:rt_set}
above.  If only one is provided, this is applied to all panels.{p_end}

{phang} {opth rt1(string)} . . . {opth rt7(string)} identify text labels for the rows, with the suffix
indexing the panel.  See {cmd:rt} above.  If only {cmd:rt}() is specified, the same row titles are
applied to every panel.{p_end}

{phang} {cmd:rst_set}() can be panel-specific: within one {cmd:rst_set}(), embed successive
panel-specific specifications using "!" as separator.  For syntax, see {cmd:rst_set}
above.  If only one is provided, this is applied to all panels.{p_end}

{phang} {opth rst11(string)} - {opth rst19(string)} . . . {opth rst71(string)} - {opth rst79(string)}
are panel-specific row-spanning titles.  Suffixes 11-19 are for the first panel, suffixes 21-29 for
the second panel, etc.  For syntax, see {cmd:rst1} - {cmd:rst15} above.  Numbering of rows is
{ul:within-panel} (i.e. the first row of each each panel is 1).  {opth rst1(string)} - 
{opth rst15(string)} instead can be specified, in which case case the same row-spanning titles
are applied to every panel.  Either {cmd:rst1}-{cmd:rst15}  OR  {cmd:rst11}-{cmd:rst19} etc. must
be chosen, they cannot be mixed.  If the row-spanning  titles are panel-specific, they may be
specified for a subset of panels (as indicated by suffixes 11-19, 21-29, etc.).{p_end}

{phang} {opth extra11(string)} - {opth extra16(string)},{space 1} {opth extra21(string)} - 
{opth extra26(string)} . . .  are additional rows of information, panel-by-panel.  Suffixes
11-16 are for the first panel, suffixes 21-26 for the second panel, etc.  For syntax, see
{cmd:extra1} - {cmd:extra9} above.  {cmd:extra##} can be limited to a subset of panels.
{opth extra1(string)} - {opth extra9(string)} instead can be specified, in which case one set of
extra rows is inserted at the bottom of the table ({ul:not} panel-by-panel), and option
{cmd:extra_place} has no effect.{p_end}

{phang} {opth add_means(string)}.  
An equation name for {ul:every} panel must be specified, in order.
These must be consistent with the names in {cmd:est#}.  Separate with comma or space.
The panel-by-panel equation names follow "left" or "right", unless this is omitted ("left" is default).
Placement of means "left" or "right" is the same in every panel.{p_end}
{pmore} Examples:  {cmd:add_means(mod1 mod2 mod3)}{p_end}
{p 19}             {cmd:add_means(right,eq1_1,eq2_1,eq3_1}}{p_end}

{phang} {opth add_mat(string)}.  
The matrices must be panel-specific, and ordered from first to last panel.  Separate with comma
or space.  The panel-by-panel matrix names follow "left" or "right", unless this is omitted
("left" is default).  The placement "left" or "right" is the same in every panel.  {cmd:add_mat}()
must represent {ul:every} panel, and all matrices must have the {ul:same} number of columns.
(Empty matrices and empty columns can be inserted - {cmd:mswtable} replaces cell content
"." with " ".){p_end}
{pmore} Example:  {cmd:add_mat(right,X1,X2,X3}}{p_end}

{phang} {opth cell_enhance1(string)} . . . {opth cell_enhance7(string)} requests modifications
of cell display, namely: append "%", enclose in parentheses/brackets, font bold/italic/underline. 
The suffix indexes the panel.  For contents of "string", see {cmd:cell_enhance}() above.  Each {cmd:cell_enhance#} can specify "col", "row", or "cell"; default is "col".  {cmd:cell_enhance}()
applies same modifications to every panel.{p_end}
{pmore} Examples:  {cmd:cell_enhance1(row  ! 3,percen,paren ! 5,percen ! 6,bracket)}{p_end}
{p 19}             {cmd:cell_enhance4(cell ! "P<.001" bold underline)}{p_end}


{p 1}{bf:{ul on}Multiple Panels Example{ul off}}{p_end}
{asis}

     mswtable, est1(eq1_1 eq1_2 eq1_3 eq1_4) 
               est2(eq2_1 eq2_2 eq2_3 eq2_4) 
               colw(2.0 4*0.8) 
               add_cols(1 0.2)
               dec(4*2)
               est_stat(N 0 ! r2_a 2 ! bic 1)
               est_star(.01 .001) 
               title("Table 4.  Modeling DFS")
               subt("OLS Estimates")
               extra11(State fixed effects !No !No !Yes !Yes)
               extra12(Ridiculous model !Yes !No !Yes !No)
               extra21(State fixed effects !No !No !Yes !Yes)
               extra22(Ridiculous model !Yes !No !Yes !No)
               note1("Significance:    * p<.01   ** p<.001")
               cst1("Equations" 1 4)
               ct("`eqs'")
               rt1("`xvars'")  rt2("`xvars'")
               pt_set(center,bold)
               pt1("Low fertility (TFR < 4.5)")
               pt2("High fertility (TFR >= 4.5)")
               pline  pspace(large)  
               tline(double) bline(double)
               outf("$D/analysis/tab4");


{smcl}
{p 1}{bf:{ul on}Technical odds and ends{ul off}}{p_end}

{pstd} {it:Constructing input matrix for} {cmd:mat}():{p_end}
{pmore}To generate matrix of descriptive statistics, see author's procedure {cmd:matstat}.{p_end}

{pstd} {cmd:extra#}:{p_end}
{pmore} {cmd:extra} rows can be used for quantitative values not available post-estimation, 
if these values are placed in macros.  These could be, for example, mean values of the
dependent variables.{p_end}

{pstd} {it:Missing values}:{p_end}
{pmore}Empty cells in input matrix {cmd:mat}() and in aligned equations {cmd:est}() are
respected.  Further, {cmd:mswtable} replaces "." with " ".{p_end}

{pstd} {it:Cell justification (horizontal), non-modifiable}:{p_end}
{p 8 10} - left-justified:{space 2}row-spanning titles; notes ({cmd:note#}); {cmd:est_star} asterisks; {cmd:est_se} cells in
"beside" placement{p_end}
{p 8 10} - right-justified: all data cells; row titles for {cmd:est_stat} and {cmd:extra#}{p_end}

{pstd} {it:Table width}:{p_end}
{pmore}{cmd:mswtable} constrains the width of the table to be the sum of the column widths ({cmd:colwidth}){p_end}
{p 8 10} - plus:{space 2}columns inserted for {cmd:est_star}, {cmd:est_se}, and {cmd:add_cols}{p_end}
{p 8 10} - minus: columns deleted due to {cmd:est_no}{p_end}

{pstd} {it:Line spacing within cells}:{p_end}
{pmore}So far as I can tell, line spacing within cells can only be set within MSWord.  This is relevant if
e.g. column titles are multi-row.  {cmd:mswtable} is designed assuming line spacing = "single".{p_end}

{pstd} {cmd:est_se} {it:column widths}:{p_end}
{pmore}In "beside" placement:{p_end}
{p 8 10} - asterisk columns: 0.28 inch{p_end}
{p 8 10} - standard errors, p-values, z-statistics: 0.8*{cmd:colwidth} (unless set in "beside()"){p_end}
{p 8 10} - confidence intervals: 1.4*{cmd:colwidth}{p_end}

{pstd} {cmd:est_se} {it:decimal points}:{p_end}
{p 8 10} - standard errors: one decimal point more than the coefficients (set via {cmd:dec}()){p_end}
{p 8 10} - z-statistics: two decimal points{p_end}
{p 8 10} - p-values: three decimal points{p_end}
{p 8 10} - confidence intervals: same as coefficients (set via {cmd:dec}()){p_end}

{pstd} {it:Default font sizes}:{p_end}
{p 8 10} - statistics (N, aic, etc): 0.5-point less than body-of-table font{p_end}
{p 8 10} - "extra" information: 0.5-point less than body-of-table font{p_end}
{p 8 10} - confidence intervals: 1.5-point less than body-of-table font (but see "ci()" sub-option to {cmd:est_se}){p_end}
{p 8 10} - asterisks: 1.5-point less than body-of-table font{p_end}
{p 8 10}These default sizes can be modified at lines 225ff in mswtable.ado{p_end}

{pstd} {it:Fonts and row heights}:{p_end}
{pmore} Some fonts are by their nature taller (or shorter).  {cmd:mswtable} accounts for this in setting
row heights.  Specifically, row heights are inflated for {it:Arial}, {it:Lucida Sans Unicode}, and
{it:LM Roman 12}.  These can be adjusted, and inflation/deflation applied to other fonts, by
modifying code at lines 233ff in mswtable.ado.{p_end}

{pstd} {cmd:rt} {it:row titles and row heights}:{p_end}
{pmore} {cmd:mswtable} is not smart about row heights.  Rows with multi-line titles are set higher,
but only those rows, resulting in non-uniform row heights if the row titles are not entirely one line or two lines.  
Confining all row titles to one line is recommended.{p_end}


{p 1}{bf:{ul on}Matrix basics{ul off}}{p_end}
{asis}

     List existing matrices:  matrix dir

     Display contents of matrix:  matrix list A

     Create 5x3 matrix with cell contents ".":  matrix A = J(5,3,.)

     Create matrix from results:  matrix A = r(table)

     Combine matrices side-by-side:  matrix C = A,B  ("column join")

     Stack matrices:  matrix D = A\B\C  ("row join")

     Transpose matrix:  matrix B = A'

     Sub-matrix extraction:
        matrix B = A[2,1...]      2nd row, all columns
        matrix B = A[1...,3]      All rows, 3rd column
        matrix B = A[2...,2]      2nd to last row, 2nd column
        matrix B = A[3,3...]      3rd row, 3rd to last column
        matrix B = A[1..3,1...]   1st through 3rd row, all columns
        matrix B = A[2..4,1..3]   2nd through 4th row, 1st through 3rd column

     Sub-matrix substitution:
        matrix B[1,1] = A         Copy in matrix A, upper left corner at row 1 and column 1
        matrix B[2,3] = A         Copy in matrix A, upper left corner at row 2 and column 3


{smcl}
{p 1}{bf:{ul on}Author{ul off}}{p_end}

{pstd} John Casterline, Ohio State University, casterline.10@osu.edu




