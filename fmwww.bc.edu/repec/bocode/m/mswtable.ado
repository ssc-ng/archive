*! version 16.52   23Nov2026   
*! John Casterline
capture program drop mswtable
program define mswtable, rclass
version 16

set adosize 60


*  NUMBER OF LINES
*     n = 3296  (max allowed = 3500)

*  NUMBER OF OPTIONS
*     n = 256 options  (max allowed = 256)
*     4 + 5 + 1 + 4 + 2 + (7*9) + 4 + 9 + 6 + 5 + 3 + 15 + 15 + 4 + (4*9) + (2*8) + 3 + 7 + 9 + (7*6) + 3 



local OPTIONS "COLWidth(string) mat(string) est(string) est_stat(string)"
local OPTIONS "`OPTIONS' est_star est_star(string) est_se est_se(string) est_no(string)" 
local OPTIONS "`OPTIONS' est_vars(string)"
local OPTIONS "`OPTIONS' add_cols(string) add_means(string) add_mat(string) add_excel(string)"
local OPTIONS "`OPTIONS' DECimals(string)"
local xXzZ "mat est est_stat est_vars est_no dec ct rt"
foreach x of local xXzZ  {
   forvalues j = 1/7     {
      local OPTIONS "`OPTIONS' `x'`j'(string)"
   }
}
local OPTIONS "`OPTIONS' title(string asis) SUBTitle(string asis) title1(string asis) title2(string asis)"
forvalues j = 1/9        {
   local OPTIONS "`OPTIONS' note`j'(string asis)"
}
local OPTIONS "`OPTIONS' font(passthru) tline(string) bline(string) firstX lastX extra_place"
local OPTIONS "`OPTIONS' ct_set(string) ct(string) cst_set(string) cst_set1(string) cst_set11(string)"
local OPTIONS "`OPTIONS' rt_set(string) rt(string) rst_set(string)"
forvalues j = 1/15       {
   local OPTIONS "`OPTIONS' cst`j'(string asis)"
}
forvalues j = 1/15       {
   local OPTIONS "`OPTIONS' rst`j'(string asis)"
}
forvalues j = 6/9     {
   local OPTIONS "`OPTIONS' rst1`j'(string asis)"
}
forvalues k = 2/5        {
   forvalues j = 1/9     {
      local OPTIONS "`OPTIONS' rst`k'`j'(string asis)"
   }
}
forvalues k = 6/7        {
   forvalues j = 1/8     {
      local OPTIONS "`OPTIONS' rst`k'`j'(string asis)"
   }
}
local OPTIONS "`OPTIONS' pt_set(string) pline pspace(string)"
forvalues k = 1/7        {
   local OPTIONS "`OPTIONS' pt`k'(string)"
}
forvalues k = 1/9        {
   local OPTIONS "`OPTIONS' extra`k'(string)"
}
forvalues k = 1/7        {
   forvalues j = 1/6     {
      local OPTIONS "`OPTIONS' extra`k'`j'(string)"
   }
}
local OPTIONS "`OPTIONS' cell_enhance(string asis)"
forvalues k = 1/7        {
   local OPTIONS "`OPTIONS' cell_enhance`k'(string asis)"
}
local OPTIONS "`OPTIONS' slim tabname(string) OUTFile(string)"




syntax , [ `OPTIONS' ]




******************************************************************************************
******************************************************************************************


**#  reconciling single-panel and multi-panel
*  ***********************************************************
*
*  ****  RECONCILING SINGLE-PANEL AND MULTI-PANEL SYNTAX  ****
*
*  ***********************************************************


if "`mat'"~="" & "`mat1'"~=""      {
   noi di _n(2) _col(3) in y  `"ERROR:  mat or mat1 can be specified but not both"'  _n(1) " "
   exit
}

if "`est'"~="" & "`est1'"~=""      {
   noi di _n(2) _col(3) in y  `"ERROR:  est or est1 can be specified but not both"'  _n(1) " "
   exit
}


local n_p   = 0

forvalues p = 1/7            {
   local n_p = cond("`mat`p''"~="",`n_p' + 1,`n_p')
}

local mat1 = cond("`mat'"~="","`mat'","`mat1'")
local n_p  = cond("`mat'"~="",1,`n_p')
capture macro drop _mat

forvalues p = 1/7            {
   local n_p  = cond("`est`p''"~="",`n_p' + 1,`n_p')
   local EST  = cond("`est`p''"~="","`EST' `est`p''","`EST'")
}

local est1 = cond("`est'"~="","`est'","`est1'")
local n_p  = cond("`est'"~="",1,`n_p')
local EST  = cond("`est'"~="","`est1'","`EST'")
capture macro drop _est

if "`est_stat'" ~= ""        {
   local est_stat1 "`est_stat'"
   local STAT "`est_stat1'"
   macro drop _est_stat
   forvalues p = 2/`n_p'     {
      local est_stat`p' = cond("`est`p''"~="" & "`est_stat`p''"=="","`est_stat1'","`est_stat`p''")
      local STAT        = cond("`est`p''"~="" & "`est_stat`p''"=="","`STAT' `est_stat`p''","`STAT'")
   }
}

local est_vars1 = cond("`est_vars1'"=="" & "`est_vars'"~="","`est_vars'","`est_vars1'")
capture macro drop _est_vars
forvalues p = 2/`n_p'        {
   local est_vars`p' = cond("`est_vars`p''"~="","`est_vars`p''","`est_vars1'")
}

local est_no1 = cond("`est_no1'"=="" & "`est_no'"~="","`est_no'","`est_no1'")
capture macro drop _est_no

forvalues p = 1/`n_p'     {
   local dec`p' = cond("`dec`p''"=="" & "`decimals'"~="","`decimals'","`dec`p''")
}

local ct1 = cond("`ct'"~="","`ct'","`ct1'")

if "`rt'" ~= ""              {
   forvalues p = 1/`n_p'     {
      local rt`p' = cond("`rt`p''"=="","`rt'","`rt`p''")
   }
   macro drop _rt
}

if `"`rst1'"' ~= ""                  {
   if `n_p'==1                       {
      forvalues r = 15(-1)1          {
         local rst1`r' = cond(`"`rst`r''"'~="",`"`rst`r''"',`"`rst1`r''"')
         capture macro drop _rst`r'
      }
   }
   if `n_p' > 1                      {
      forvalues p = 1/`n_p'          {
         forvalues r = 9(-1)1        {
            local rst`p'`r' = cond(`"`rst`r''"'~="",`"`rst`r''"',`"`rst`p'`r''"')  
         }
      }
      forvalues r = 1/9              {
         capture macro drop _rst`r'
      }
   }
}



******************************************************************************************
******************************************************************************************


*  ****************************
*
*  ****  INITIAL SETTINGS  ****
*
*  ****************************


**#  fonts
*  fonts

local FONT "Cambria"
local t_fsize  "12.5"    //  title
local s_fsize  "12"      //  sub-title
local l_fsize  "12"      //  column labels, row labels
local b_fsize  "11.5"    //  body of table
local se_fsize "10.5"    //  se, z, p
local n_fsize  "10.5"    //  notes
if `"`font'"' ~= ""                {       //  font is reset
   local FONT1 = regexr(`"`font'"',"font","")
   tokenize `"`FONT1'"', parse(" ,)")
   local FONT2 "`1'"                       //  new name of font
   mac shift
   local k = 1
   while "`1'" ~= ""   {
      if "`1'"~="," & "`1'"~=")"   {
         local font`k' "`1'"
         local ++k
      }
      mac shift
   }
   if "`font1'" ~= ""  {         //  resetting sizes of fonts
      local t_fsize  "`font1'"        //  title
      local s_fsize  "`font2'"        //  sub-title
      local l_fsize  "`font3'"        //  column labels, row labels
      local b_fsize  "`font4'"        //  body of table
      local se_fsize "`font5'"        //  se, z, p
      local n_fsize  "`font6'"        //  notes
      local b_fsize = real("`b_fsize'")
   }
   tokenize `"`FONT2'"', parse("(")
   local FONT "`2'"
}
local font "`FONT'"
local st_fsize = `b_fsize' - 0.5      //  statistics
local ex_fsize = `b_fsize' - 0.5      //  extra information
local ci_fsize = `b_fsize' - 1.5      //  confidence intervals
local a_fsize  = `b_fsize' - 1.5      //  asterisks


**#  line heights

local inflate = 1.00
local inflate = cond("`font'"=="Arial",1.12,`inflate')
local inflate = cond("`font'"=="Lucida Sans Unicode",1.12,`inflate')
local inflate = cond("`font'"=="LM Roman 12",1.08,`inflate')

#d ;
local BF
"008 1
 012 1.5
 016 2
 025 3
 033 4
 042 5
 050 6
 058 7
 067 8
 075 9
 083 10
 092 11
 100 12
 108 13
 117 14
 125 15
 133 16
 142 17
 150 18
 159 19
 167 20
 183 22
 200 24
 250 30
 262 31.5
 275 33
 300 36
 375 45
 380 45.5
 400 48
 425 51
 450 54
 500 60
 525 63
 550 66";
tokenize "`BF'";
while "`1'" ~= ""  {;
   local bf`1' = round(`b_fsize'*(`2'/12)*`inflate',0.1);
   mac shift 2;
};
#d cr


local lineT "single"
if "`tline'" ~= ""         {
   tokenize "`tline'", parse(" ,")
   while "`1'"~=""         {
      local DOUBLET = cond("`1'"=="double","yes","`DOUBLET'")
      local BOLDT   = cond("`1'"=="bold","yes","`BOLDT'")
      mac shift
   }
   local lineT = cond("`DOUBLET'"=="yes","double,,0.25pt","`lineT'")
   local lineT = cond("`BOLDT'"=="yes","single,,1.5pt","`lineT'")
   local lineT = cond("`DOUBLET'"=="yes" & "`BOLDT'"=="yes","double,,1.5pt","`lineT'")
}

local lineB "single"
if "`bline'" ~= ""         {
   tokenize "`bline'", parse(" ,")
   while "`1'"~=""         {
      local DOUBLEB = cond("`1'"=="double","yes","`DOUBLEB'")
      local BOLDB   = cond("`1'"=="bold","yes","`BOLDB'")
      mac shift
   }
   local lineB = cond("`DOUBLEB'"=="yes","double,,0.25pt","`lineB'")
   local lineB = cond("`BOLDB'"=="yes","single,,1.5pt","`lineB'")
   local lineB = cond("`DOUBLEB'"=="yes" & "`BOLDB'"=="yes","double,,1.5pt","`lineB'")
}



**#  statistic names
*  statistic names

#delimit ;
local sttitles
`"N        "N observations"
  N_g      "N groups"
  N_clust  "N clusters"
  bic      BIC
  aic      AIC
  r2       R-squared
  r2_a     "Adjusted R-squared"
  r2_w     "R-squared within"
  rho      Rho
  F        "F statistic"
  chi2     Chi-squared
  ll       "Log likelihood" "';
#delimit cr



**#  rt_set, ct_set, cst_set, pt_set, rst_set


*  rt_set

tokenize "`rt_set'", parse("!")
forvalues p = 1/`n_p'              {
   local rt_set`p' = "`1'"
}
mac shift
local p = 2
while "`1'" ~= ""                  {
   if "`1'" ~= "!"                 {
      local rt_set`p' "`1'"
      local ++p
   }
   mac shift
}
forvalues p = 1/`n_p'              {
   local rt_set`p' = subinstr(`"`rt_set`p''"',"italics","italic",.)
   local rt_set`p' = subinstr(`"`rt_set`p''"',"underlined","underline",.)
   local rt_format`p' ""
   local rt_just`p' "left"
   if "`rt_set`p''" ~= ""          {
      tokenize "`rt_set`p''", parse(" ,")
      while "`1'" ~= ""            {
         local rt_format`p' = cond("`1'"=="bold","`rt_format`p'' bold","`rt_format`p''")
         local rt_format`p' = cond("`1'"=="italic","`rt_format`p'' italic","`rt_format`p''")
         local rt_format`p' = cond("`1'"=="underline","`rt_format`p'' underline","`rt_format`p''")
         local rt_just`p'   = cond("`1'"=="center" | "`1'"=="right","`1'","`rt_just`p''")
         local INT_RIGHT`p' = cond("`1'"=="intercept_right","yes","`INT_RIGHT`p''")
         local TOT_RIGHT`p' = cond("`1'"=="total_right","yes","`TOT_RIGHT`p''")
         mac shift
      }
   }
}



*  ct_set

tokenize "`ct_set'", parse("!")
forvalues p = 1/`n_p'              {
   local ct_set`p' = "`1'"
}
mac shift
local p = 2
while "`1'" ~= ""                  {
   if "`1'" ~= "!"                 {
      local ct_set`p' "`1'"
      local ++p
   }
   mac shift
}
forvalues p = 1/`n_p'              {
   local ct_set`p' = subinstr(`"`ct_set`p''"',"italics","italic",.)
   local ct_set`p' = subinstr(`"`ct_set`p''"',"underlined","underline",.)
   local ct_format`p' ""
   local ct_underline`p' ""
   local ct_just`p' "right"
   if "`ct_set`p''" ~= ""          {
      tokenize "`ct_set`p''", parse(" ,")
      while "`1'" ~= ""            {
         local ct_format`p' = cond("`1'"=="bold","`ct_format`p'' bold","`ct_format`p''")
         local ct_format`p' = cond("`1'" == "italic","`ct_format`p'' italic","`ct_format`p''")
         local ct_underline`p' = cond("`1'"=="underline","underline","`ct_underline`p''")
         local ct_just`p'  = cond("`1'"=="left" | "`1'"=="center","`1'","`ct_just`p''")
         local NO_CT       = cond(`p'==1 & "`1'"=="no_ct","yes","`NO_CT'")
         mac shift
      }
   }
}



*  cst_set

local cst_set1 = cond("`cst_set1'"=="","`cst_set'","`cst_set1'")
local cst_set1 = subinstr(`"`cst_set1'"',"italics","italic",.)
local cst_set1 = subinstr(`"`cst_set1'"',"underlined","underline",.)

local cst_format1 ""
local cst_underline1 "underline"
local cst_underline_yes "no"
local cst_just1 "center"
if "`cst_set1'" ~= ""                  {
   tokenize "`cst_set1'", parse(" ,")
   while "`1'" ~= ""                   {
      local cst_format1    = cond("`1'"=="bold","`cst_format1' bold","`cst_format1'")
      local cst_underline1 = cond("`1'"=="bold" & "`cst_underline_yes'"~="yes","","`cst_underline1'")
      local cst_format1    = cond("`1'"=="italic","`cst_format1' italic","`cst_format1'")
      local cst_underline1 = cond("`1'"=="italic" & "`cst_underline_yes'"~="yes","","`cst_underline1'")
      local cst_underline1 = cond("`1'"=="underline","underline","`cst_underline1'")
      local cst_underline_yes = cond("`1'"=="underline","yes","`cst_underline_yes'")
      local cst_format1    = cond("`1'"=="none","","`cst_format1'")
      local cst_underline1 = cond("`1'"=="none","","`cst_underline1'")
      local cst_just1      = cond("`1'"=="left" | "`1'"=="right","`1'","`cst_just1'") 
      mac shift
   }
}

local cst_set11 = cond("`cst_set11'"=="","`cst_set'","`cst_set11'")  
local cst_set11 = subinstr(`"`cst_set11'"',"italics","italic",.)
local cst_set11 = subinstr(`"`cst_set11'"',"underlined","underline",.)

local cst_format11 ""
local cst_underline11 "underline"
local cst_underline_yes "no"
local cst_just11 "center"
if "`cst_set11'" ~= ""                 {
   tokenize "`cst_set11'", parse(" ,")
   while "`1'" ~= ""                   {
      local cst_format11    = cond("`1'"=="bold","`cst_format11' bold","`cst_format1'")
      local cst_underline11 = cond("`1'"=="bold" & "`cst_underline_yes'"~="yes","","`cst_underline1'")
      local cst_format11    = cond("`1'"=="italic","`cst_format11' italic","`cst_format1'")
      local cst_underline11 = cond("`1'"=="italic" & "`cst_underline_yes'"~="yes","","`cst_underline1'")
      local cst_underline11 = cond("`1'"=="underline","underline","`cst_underline11'")
      local cst_underline_yes = cond("`1'"=="underline","yes","`cst_underline_yes'")
      local cst_format11    = cond("`1'"=="none","","`cst_format11'")
      local cst_underline11 = cond("`1'"=="none","","`cst_underline11'")
      local cst_just11 = cond("`1'"=="left" | "`1'"=="right","`1'","`cst_just11'")
      mac shift
   }
}



*  pt_set

tokenize "`pt_set'", parse("!")
forvalues p = 1/`n_p'                {
   local pt_set`p' = "`1'"
}
mac shift
local p = 2
while "`1'" ~= ""                    {
   if "`1'" ~= "!"                   {
      local pt_set`p' "`1'"
      local ++p
   }
   mac shift
}
forvalues p = 1/`n_p'                {
   local pt_set`p' = subinstr(`"`pt_set`p''"',"italics","italic",.)
   local pt_set`p' = subinstr(`"`pt_set`p''"',"underlined","underline",.)
   local pt_format`p' ""
   local pt_underline`p' "underline"
   local pt_underline_yes "no"
   local pt_just`p' "left"
   local SPACES_PT`p' ""
   if "`pt_set`p''" ~= ""            {
      tokenize "`pt_set`p''", parse(" ,()")
      while "`1'" ~= ""              {
         local pt_format`p'     = cond("`1'"=="bold","`pt_format`p'' bold","`pt_format`p''")
         local pt_underline`p'  = cond("`1'"=="bold" & "`pt_underline_yes'"~="yes","","`pt_underline`p''")
         local pt_format`p'     = cond("`1'"=="italic","`pt_format`p'' italic","`pt_format`p''")
         local pt_underline`p'  = cond("`1'"=="italic" & "`pt_underline_yes'"~="yes","","`pt_underline`p''")
         local pt_underline`p'  = cond("`1'"=="underline","underline","`pt_underline`p''")
         local pt_underline_yes = cond("`1'"=="underline","yes","`pt_underline_yes'") 
         local pt_format`p'     = cond("`1'"=="none","","`pt_format`p''")
         local pt_just`p'       = cond("`1'"=="center" | "`1'"=="right","`1'","`pt_just`p''")
         if "`1'" == "indent"        {
            local SPACES_PT`p' "   "
         }
         if real("`1'")>0 & real("`1'")<=8   {
            local SPACES_PT`p' ""
            forvalues n = 1/8                {
               local SPACES_PT`p' = cond(`n'<=real("`1'")," `SPACES_PT`p''","`SPACES_PT`p''")
            }
         }
         mac shift
      }
   }
}



*  rst_set

tokenize "`rst_set'", parse("!")
forvalues p = 1/`n_p'                    {
   local rst_set`p' = "`1'"
}
mac shift
local p = 2
while "`1'" ~= ""                        {
   if "`1'" ~= "!"                       {
      local rst_set`p' "`1'"
      local ++p
   }
   mac shift
}
forvalues p = 1/`n_p'                    {
   local rst_set`p' = subinstr(`"`rst_set`p''"',"italics","italic",.)
   local rst_set`p' = subinstr(`"`rst_set`p''"',"underlined","underline",.)
   local rst_format`p' ""
   local rst_indent`p' ""
   local SPACES_RST`p' ""
   if "`rst_set`p''" ~= ""               {
      tokenize "`rst_set`p''", parse(" ,()")
      while "`1'" ~= ""                      {
         local rst_format`p' = cond("`1'"=="bold","`rst_format`p'' bold","`rst_format`p''")
         local rst_format`p' = cond("`1'" == "italic","`rst_format`p'' italic","`rst_format`p''")
         local rst_format`p' = cond("`1'" == "underline","`rst_format`p'' underline","`rst_format`p''")
         if "`1'" == "indent"                {
            local rst_indent`p' "indent"
            local SPACES_RST`p' "   "
         }
         if real("`1'")>0 & real("`1'")<=8   {
            local SPACES_RST`p' ""
            forvalues n = 1/8                {
               local SPACES_RST`p' = cond(`n'<=real("`1'")," `SPACES_RST`p''","`SPACES_RST`p''")
            }
         }
         mac shift
      }
   }
}



**#  default:  add_cols, est_type, est_se, est_star, title

*  add_cols

local extra_width = 0
if "`add_cols'"~=""              {
   tokenize "`add_cols'", parse("!")
   local N_ADDCOLS = 0
   while "`1'" ~= ""             {
      local N_ADDCOLS          = cond("`1'"~="!",`N_ADDCOLS' + 1,`N_ADDCOLS')
      local ADDCOLS`N_ADDCOLS' = cond("`1'"~="!","`1'","`ADDCOLS`N_ADDCOLS''")
      mac shift
   }
   local extra_width = 0
   forvalues s = 1/`N_ADDCOLS'   {
      tokenize "`ADDCOLS`s''", parse(" ,")
      local ac_start`s' = `1'
      local ac_width`s' = cond("`3'"~="","`3'","`2'")
      local extra_width = `extra_width' + `ac_width`s''
   }
}



* est_type

local est_type = cond("`est1'"~="","EST","")
if "`mat1'" ~= ""                  {
   forvalues p = 1/`n_p'           {
      if "`mat`p''" ~= ""          {
         if `p' == 1               {
            local est_type = cond(strpos("`mat1'","est")>0,"MAT","`est_type'")
         }
         local mat`p' = subinstr("`mat`p''",","," ",.)
         local mat`p' = strtrim(subinstr("`mat`p''","est"," ",.))     //  strip out "est" (to be safe, all panels)
      }
   }
}



*  est_se  and  est_star - settings for default (i.e. no "string")

tokenize `"`0'"', parse(" ,")
while `"`1'"' ~= ""              {
   local est_se   = cond(`"`1'"'=="est_se","XX",`"`est_se'"')
   local est_star = cond(`"`1'"'=="est_star","XX",`"`est_star'"')
   mac shift
}



*  title & subtitle

if `"`title'"' ~= ""                       {
   if `"`title1'"'~="" | `"`title2'"'~=""  {
      noi di _n(2) _col(3) in y  `"ERROR:  "title" and "title1/title2" cannot both be specified"'   _n(1) " "
      exit  
   }
   local title = subinstr(`"`title'"',"italics","italic",.)
   local title = subinstr(`"`title'"',"underlined","underline",.)
   local title_just   "center"
   local title_format ""
   tokenize `"`title'"', parse(" ,")
   while `"`1'"' ~= ""                     {
      local title_just = cond("`1'"=="left" | "`1'"=="right","`1'","`title_just'")
      local title_format = cond("`1'"=="bold","`title_format' bold","`title_format'")
      local title_format = cond("`1'" == "italic","`title_format' italic","`title_format'")
      local title_format = cond("`1'" == "underline","`title_format' underline","`title_format'")
      if "`1'"~="," & "`1'"~="right" & "`1'"~="left" &                       ///
         "`1'"~="bold" & "`1'"~="italic" & "`1'"~="underline"    {
         local TITLE `"`1'"'
      }
      mac shift
   }
}
if `"`title1'"'~="" | `"`title2'"'~=""     {
   local title1_width "0.8"
   forvalues t = 1/2                       {
      if `"`title`t''"' ~= ""              { 
         local title`t' = subinstr(`"`title`t''"',"italics","italic",.)
         local title`t' = subinstr(`"`title`t''"',"underlined","underline",.)     
         local title`t'_just   "left"
         local title`t'_format ""
         tokenize `"`title`t''"', parse(" ,")
         while `"`1'"' ~= ""               {
            local title`t'_just   = cond("`1'"=="center" | "`1'"=="right","`1'","`title`t'_just'")
            local title`t'_format = cond("`1'"=="bold","`title`t'_format' bold","`title`t'_format'")
            local title`t'_format = cond("`1'" == "italic","`title`t'_format' italic","`title`t'_format'")
            local title`t'_format = cond("`1'" == "underline","`title`t'_format' underline","`title`t'_format'")
            local title1_width    = cond(`t'==1 & real("`1'")>0 & real("`1'")<=8,"`1'","`title1_width'")
            local hit_width       = cond(`t'==1 & real("`1'")>0 & real("`1'")<=8,1,0)
            if "`1'"~="," & "`1'"~="right" & "`1'"~="left" &                 ///
               "`1'"~="bold" & "`1'"~="italic" & "`1'"~="underline" & `hit_width'==0     {
               local TITLE`t' `"`1'"'
            }
            mac shift
         }
      }
   }
}

if `"`subtitle'"' ~= ""                    {
   local subtitle = subinstr(`"`subtitle'"',"italics","italic",.)
   local subtitle = subinstr(`"`subtitle'"',"underlined","underline",.)
   local sub_just   "center"
   local sub_format ""
   tokenize `"`subtitle'"', parse(" ,")
   while "`1'" ~= ""                       {
      local sub_just   = cond("`1'"=="left" | "`1'"=="right","`1'","`sub_just'")
      local sub_format = cond("`1'"=="bold","`sub_format' bold","`sub_format'")
      local sub_format = cond("`1'" == "italic","`sub_format' italic","`sub_format'")
      local sub_format = cond("`1'" == "underline","`sub_format' underline","`sub_format'")
      if "`1'"~="," & "`1'"~="right" & "`1'"~="left" &                       ///
         "`1'"~="bold" & "`1'"~="italic" & "`1'"~="underline"    {
         local SUB `"`1'"'
      }
      mac shift
   }
}




******************************************************************************************
******************************************************************************************

**#  some syntax errors
*  ******************************
*
*  ****  SOME SYNTAX ERRORS  ****
*
*  ******************************


if "`mat1'"=="" & "`est1'"==""                                 {
   noi di _n(2) _col(3) in y  `"ERROR:  either mat or est input is required"'  _n(1) " "
   exit
}

if "`est1'"~=""  &  "`mat1'"~=""                               {
   noi di _n(2) _col(3) in y  `"ERROR:  either mat or est but not both"'  _n(1) " "
   exit
}

if ("`est1'"=="" & "`est_type'"~="MAT") & ("`est_stat1'"~="" | "`est_star'"~="" |      ///
    "`est_se'"~="" | "`add_means'"~="" | "`add_mat'"~="")      {
   noi di _n(2) _col(3) in y  `"ERROR:  est option requested but not est"'   _n(1) " "
   exit
}

if ("`mat1'"~="" & "`est_type'"~="MAT") & "`add_mat'"~=""      {
   noi di _n(2) _col(3) in y  `"ERROR:  cannot specify add_mat with mat input"'  _n(1) " "
   exit
}

if "`mat1'"~="" & "`add_means'"~=""                            {
   noi di _n(2) _col(3) in y  `"ERROR:  cannot specify add_means with mat input"'  _n(1) " "
   exit
}

if "`add_means'"~=""  &  "`add_mat'"~=""                       {
   noi di _n(2) _col(3) in y  `"ERROR:  cannot specify BOTH add_means and add_mat"'  _n(1) " "
   exit
}




quietly     {


******************************************************************************************
******************************************************************************************


**#  add_excel:  initial processing
*  ********************************
*
*  ****  PROCESSING ADD_EXCEL  ****
*
*  ********************************


local EXC_SIDE "left"
local n_colE = 0

if `"`add_excel'"' ~= ""         {

   local k = 0
   tokenize `"`add_excel'"', parse(" ,")
   local EXC_SIDE = cond("`1'"=="left" | "`1'"=="right","`1'","left")
   while "`1'" ~= ""             {
      local EXC_FILE = cond("`1'"~="left" & "`1'"~="right" & "`1'"~=",","`1'","`EXC_FILE'")
      mac shift
   }

   preserve

   import excel using "`EXC_FILE'", clear
   desc, varlist
   local EXC_VARS "`r(varlist)'"
   count
   local NUM = `r(N)'
   foreach a of local EXC_VARS   {
      local ++n_colE
      destring `a', replace
      forvalues n = 1/`NUM'      {
         local exc`a'`n' = `a'[`n']
      }
   }

   restore

}




*  **********************************
*
*  ****  PROCESSING MAT and EST  ****
*
*  **********************************


local n_pstat = 0
local n_rt = 0
forvalues p = 1/7           {
   local n_pstat = cond("`est_stat`p''"~="",`n_pstat' + 1,`n_pstat')
   local n_rt    = cond("`rt`p''"~="",`n_rt' + 1,`n_rt')
}


if "`mat1'" ~= ""  {
   if "`rt1'"~="" & (`n_rt'<`n_p' & `n_rt'>0)        {
      noi di _n(2) _col(3) in y  `"ERROR:  must have rt for each mat"'   _n(1) " "
      exit  
   }
}
if "`est1'" ~= ""       {
   if "`rt1'"~="" & (`n_rt'<`n_p' & `n_rt'>0)        {
      noi di _n(2) _col(3) in y  `"ERROR:  must have rt for each est"'   _n(1) " "
      exit  
   }
   if (`n_p'~=`n_pstat') & "`est_stat1'"~=""         {
      noi di _n(2) _col(3) in y  `"ERROR:  must have equal numbers of est# and est_stat#"'   _n(1) " "
      exit  
   }
}



**#  mat processing
*  **************************
*
*  ****  PROCESSING MAT  ****
*
*  **************************

if "`mat1'"~="" & "`est_type'"~="MAT"  {

   local n_colD : colsof `mat1'
   local n_colM = 0                  //  means/matrix - always zero with matrix input
   local n_rowD = 0
   matrix XxyYZz = `mat1'
   forvalues p = 1/`n_p'               {
      if "`mat`p''" ~= ""              {
         local n_rowD`p' : rowsof `mat`p''
         local n_rowS`p' = 0        //  statistics - always zero with matrix input
         if `p' > 1                    {
            matrix XxyYZz = XxyYZz \ `mat`p''
         }
      }
   }
   forvalues p = 1/`n_p'               {          //  if ct or rt are NOT specified
      if `p'==1 & "`ct'" == ""         {
         local ct " "
         local COLNAME : colnames `mat`p'', quoted
         tokenize `"`COLNAME'"'
         while "`1'" ~= ""             {
            local ct "`ct' `1' !"
            mac shift
         }
      } 
      if "`rt`p''" == ""               {
         local rt`p' " "
         local ROWNAME : rownames `mat`p'', quoted
         tokenize `"`ROWNAME'"'
         while "`1'" ~= ""             {
            local rt`p' "`rt`p'' `1' !"
            mac shift
         }
      } 
   }
   local mat "XxyYZz"

}



**#  mat, est processing:  xX matrices
*  *******************************
*
*  ****  PROCESSING MAT, EST  ****
*
*  *******************************

if "`est_type'" == "MAT"   {   

#d ;
   mswtable_est1, est_type(MAT) n_p(`n_p')  
                  mat1("`mat1'") mat2("`mat2'") mat3("`mat3'") mat4("`mat4'")
                  mat5("`mat5'") mat6("`mat6'") mat7("`mat7'");
#d cr

   if "$EXIT" ~= ""        {
      noi di _n(2) _col(3) in y  `"$EXIT"'  _n(1) " "
      capture macro drop EXIT 
      capture macro drop allvars num_MAT_eqs
      exit
   }

   local allvars "$allvars"
   local num_MAT_eqs "$num_MAT_eqs"
   capture macro drop allvars num_MAT_eqs

}



*  **************************
*
*  ****  PROCESSING EST  ****
*
*  **************************


**#  est equations
if "`est1'" ~= ""                {
   forvalues p = 1/`n_p'         {
      local eqs`p' " "
      local est`p' = subinstr("`est`p''",","," ",.)
      tokenize "`est`p''", parse(" ")
      local k = 1
      while "`1'" ~= ""          {
         local eq`p'`k' "`1'"
         local eqs`p' "`eqs`p'' `eq`p'`k''"
         local ++k
         mac shift
      }
   } 
}



if "`est1'"~="" | "`est_type'"=="MAT"  {


**#  est_stat processing
   forvalues p = 1/`n_p'               {
      local stats`p' ""
      if "`est_stat`p''" ~= ""         {
         tokenize "`est_stat`p''", parse("!")
         local N_STAT = 0
         while "`1'" ~= ""             {
            local N_STAT       = cond("`1'"~="!",`N_STAT' + 1,`N_STAT')
            local STAT`N_STAT' = cond("`1'"~="!","`1'","`STAT`N_STAT''")
            mac shift
         }
         local k = 1
         forvalues s = 1/`N_STAT'      {
            local q = 1
            local stats_format`p'`k' ""
            local STAT`s' = subinstr("`STAT`s''",","," ",.)
            tokenize "`STAT`s''", parse(" ")
            while "`1'" ~= ""          {
               local stats`p'           = cond(`q'==1,"`stats`p'' `1'","`stats`p''")
               local decS`p'`k'         = cond(`q'==2,"`1'","`decS`p'`k''")
               local stats_format`p'`k' = cond(`q'>=3,"`stats_format`p'`k'' `1'","`stats_format`p'`k''")
               local ++q
               mac shift
            }
            local ++k
         }
      }            
   }

   local num_es = 3
   local pv1 = 0.05
   local pv2 = 0.01
   local pv3 = 0.001
   if "`est_star'" ~= ""               {
      tokenize "`est_star'", parse(" ,()")
      if real("`1'")>=.00001 & real("`1'")<=.99      {
         local num_es = 0
         local pv1 ""
         local pv2 ""
         local pv3 ""
         local k = 0
      }
      while "`1'" ~= ""                {
         if real("`1'")>=.00001 & real("`1'")<=.99   {
            local ++num_es
            local ++k
            local pv`k' "`1'"
         }
         mac shift
      }    
   }


**#  est_se processing
   local ci_p = .025
   if `"`est_se'"' ~= ""               {
      tokenize `"`est_se'"', parse("!")
      local k = 1
      while `"`1'"' ~= ""              {
         if `"`1'"' ~= "!"             {
            local est_seX`k' = subinstr(`"`1'"',","," ",.)
            local est_seX`k' = subinstr(`"`est_seX`k''"',"italics","italic",.)
            local est_seX`k' = subinstr(`"`est_seX`k''"',"underlined","underline",.)   
            local ++k
         }
         mac shift
      }
      local hit1 = 0
      tokenize `"`est_seX1'"', parse(" ()")
      while `"`1'"' ~= ""              {
         if "`1'"=="beside"  {
            local est_se2 `"`est_seX1'"'
            local hit1 = 1
            local beside_font ""
            if "`2'"=="("              {
               forvalues b = 2/8       {
                  if "``b''"=="bold" | "``b''"=="italic" | "``b''"=="underline"   {
                     local beside_font "`beside_font' ``b''"
                  }
                  if "``b''"==")"      {
                     continue, break
                  }
               }
            }
         }
         mac shift
      }
      tokenize `"`est_seX1'"'
      local j = 1
      while `"`1'"' ~= ""              {
         local X`j' "`1'"
         local ++j
         mac shift
      }
      forvalues i = 1/`j'              {
         tokenize `X`i'', parse("(")
         if "`1'"=="beside"            {
            local beside_lab = strtrim("`3'")
         }
      } 
      local hit2 = 9
      if `"`est_seX2'"' ~= ""          {
         local hit2 = 0
         tokenize `"`est_seX2'"', parse(" ()")
         while `"`1'"' ~= ""           {
            if "`1'"=="beside"         {
               if `hit1'==1            {
                  noi di _n(2) _col(3) in y  `"ERROR:  est_se "beside" specified twice"'   _n(1) " "
                  exit
               }
               local est_se2 "`est_seX2'"
               local hit2 = 1
               local beside_font ""
               if "`2'"=="("    {
                  forvalues b = 2/8    {
                     if "``b''"=="bold" | "``b''"=="italic" | "``b''"=="underline"   {
                        local beside_font "`beside_font' ``b''"
                     }
                     if "``b''"==")"   {
                        continue, break
                     }
                  }
               }
            }
            mac shift
         }
         tokenize `"`est_seX2'"'
         local j = 1
         while `"`1'"' ~= ""           {
            local X`j' "`1'"
            local ++j
            mac shift
         }
         forvalues i = 1/`j'           {
            tokenize `X`i'', parse("(")
            if "`1'"=="beside"         {
               if `hit1'==1            {
                  noi di _n(2) _col(3) in y  `"ERROR:  est_se "beside" specified twice"'   _n(1) " "
                  exit
               }
               local beside_lab = strtrim("`3'")
            }
         } 
      }
      if `hit1'==0 & `hit2'==0         {
         noi di _n(2) _col(3) in y  `"ERROR:  est_se "below" specified twice"'   _n(1) " "
         exit
      }
      local est_se1 = cond(`hit1'==0,"`est_seX1'","`est_se1'")
      local est_se1 = cond(`hit2'==0,"`est_seX2'","`est_se1'")
      forvalues k = 1/2                {
         if `"`est_se`k''"' ~= ""      {
            if `k'==2 & "`est_star'"~=""                 {
               noi di _n(2) _col(3) in y  `"ERROR:  est_star and se/z/p/ci "beside" are incompatible"'   _n(1) " "
               exit
            }  
            local PAREN`k'    "no"
            local FORMAT`k'   ""
            local STPC`k'     "se"
            local CI_SEP "comma"
            tokenize `"`est_se`k''"', parse(" ()")
            while "`1'" ~= ""  {
               local PAREN`k'  = cond("`1'"=="paren","paren","`PAREN`k''")
               local PAREN`k'  = cond("`1'"=="bracket" | "`1'"=="brackets","bracket","`PAREN`k''")
               local FORMAT`k' = cond("`1'"=="bold","`FORMAT`k'' bold","`FORMAT`k''")
               local FORMAT`k' = cond("`1'"=="italic" | "`1'"=="italics","`FORMAT`k'' italic","`FORMAT`k''")
               local FORMAT`k' = cond("`1'"=="underline" | "`1'"=="underlined","`FORMAT`k'' underline","`FORMAT`k''")
               local STPC`k'   = cond("`1'"=="z" | "`1'"=="p" | "`1'"=="ci","`1'","`STPC`k''")
               local CI_SEP    = cond("`1'"=="dash","dash","`CI_SEP'")   //  next five assume "ci" specified just once
               local real_1    = real("`1'")
               local ci_p      = cond(`real_1'>=.0001 & `real_1'<.40,`real_1'/2,`ci_p')
               local ci_fsize  = cond(`real_1'>5 & `real_1'<30,"`1'","`ci_fsize'")
               local beside_width  = cond(`real_1'>=.40 & `real_1'<2,"`1'","`beside_width'")
               local beside_spaces = cond(`real_1'>=2 & `real_1'<=5,"`1'","`beside_spaces'")
               mac shift
            }
         }
         if `k'==2                                       {
            if "`beside_lab'" ~= ""                      {
               foreach f of local beside_font            {
                  local F = strtrim("`f'")
                  local FORMAT2 = subinstr("`FORMAT2'","`F'"," ",1)
               }
            }
         }
      }
   }

}     //  end initial est_ processing - applies to est() and mat(,est)



*  ************************
*
*  ****  EST MATRICES  ****
*
*  ************************

**#  est processing:  xX matrices
*  matrix xX_`p'_*:  matrices:  coefficients, standard errors, z-statistics, p-values
*     obtained from r(table) 

if "`est1'"~=""    {

#d ;
   mswtable_est1, est_type(EST) n_p(`n_p')  
                  eqs1("`eqs1'") eqs2("`eqs2'") eqs3("`eqs3'") eqs4("`eqs4'")
                  eqs5("`eqs5'") eqs6("`eqs6'") eqs7("`eqs7'");
#d cr

   if "$EXIT" ~= ""        {
      noi di _n(2) _col(3) in y  `"$EXIT"'  _n(1) " "
      capture macro drop EXIT 
      capture macro drop allvars 
      exit
   }

   local allvars "$allvars"
   capture macro drop allvars

   local num_MAT_eqs = 0

}



**#  est_vars
 
if "`est1'"~="" | "`est_type'"=="MAT"      {

   forvalues p = 1/`n_p'                   {

      if "`est_vars`p''" ~= ""             {
         local est_vars`p' = subinstr("`est_vars`p''","i."," ",.)      //  strip factor notation
         local est_vars`p' = subinstr("`est_vars`p''",","," ",.)
         local allvars : colnames xX_`p'_b
         local allvarsX " "
         foreach v of local allvars        {      //  strip factor notation
            tokenize "`v'", parse(".")
            local allvarsX = cond("`3'"=="","`allvarsX' `1'","`allvarsX'")
            local allvarsX = cond("`3'"~="","`allvarsX' `3'","`allvarsX'")
         }
         tokenize "`allvarsX'", parse(" ")
         local j = 0
         while "`1'" ~= ""                 {      //  locals for all vars
            local ++j
            local av`j' "`1'"
            local C`j' = 0
            mac shift
         }
         local AJ = `j'
         tokenize "`est_vars`p''", parse(" ")
         local j = 0
         while "`1'" ~= ""                 {       //  locals for keep vars
            local ++j
            local kv`j' "`1'"
            mac shift
         }
         local KJ = `j'
         forvalues v = 1/`KJ'              {
            local hit = 0
            forvalues j = 1/`AJ'           {
               if "`kv`v''"=="`av`j''"     {
                  local hit = 1
                  local C`j' = 1                  //  columns to keep
               }
            }
            if `hit'==0                    {
               local HIT "`kv`v''"
            }
         }
         if "`HIT'"~=""                    {
            noi di _n(2) _col(3) in y  `"ERROR:  est_var "`HIT'" not in regression equation"'   _n(1) " "
            exit
         }
         local item "b se z p"
         foreach i of local item           {       //  single-column matrices - keep vars
            local kc = 0
            forvalues j = 1/`AJ'           {
               if `C`j''== 1               {
                  local ++kc
                  matrix cCcC_`i'_`kc' = xX_`p'_`i'[1...,`j']
               }
            }
         }
         local KC = `kc'
         foreach i of local item           {       //  join columns for keep vars
            matrix gGgGgG = cCcC_`i'_1
            matrix drop cCcC_`i'_1
            forvalues kc = 2/`KC'          {
               matrix gGgGgG = gGgGgG,cCcC_`i'_`kc'
               matrix drop cCcC_`i'_`kc'
            }
            matrix xX_`p'_`i' = gGgGgG             //  matrices fixed, reduced
            matrix drop gGgGgG
         }
      }

   }



**#  est matrices final:  coeff, se, z, p, ci
**#  est matrices final:  add_means, add_mat
*  matrix xX_C#:    coefficients
*  matrix xX_SE#:   standard errors
*  matrix xX_ZV#:   z-statistics
*  matrix xX_PV#:   p-values
*
*  add_means option
*  add_matrix option
*
*  matrix for input to putdocx table:
*      xX_C    if no statistics have been requested
*      xX_CM   if no statistics, but means or matrix have been requested
*      xX_CZ   if statistics have been requested [ xX_CZ = xX_C + STAT ]
*      xX_CZM  if statistics and means/matrix have been requested  [ xX_CZM = xX_CM + STAT ] 

#d ;
   mswtable_est2, est_type(`est_type')
                  n_p(`n_p')  n_eqs(`num_MAT_eqs')  num_es(`num_es')
                  pv1(`pv1') pv2(`pv2') pv3(`pv3')  ci_p(`ci_p')
                  eqs1("`eqs1'") eqs2("`eqs2'") eqs3("`eqs3'") eqs4("`eqs4'")
                  eqs5("`eqs5'") eqs6("`eqs6'") eqs7("`eqs7'")
                  stats1("`stats1'") stats2("`stats2'") stats3("`stats3'")
                  stats4("`stats4'") stats5("`stats5'") stats6("`stats6'")
                  stats7("`stats7'")
                  sttitles(`"`sttitles'"')
                  est_se1("`est_se1'")  est_se2("`est_se2'")
                  stpc1("`STPC1'")  stpc2("`STPC2'")
                  add_means("`add_means'")
                  add_mat("`add_mat'");
#d cr
   if "$EXIT" ~= ""                {
      noi di _n(2) _col(3) in y  `"$EXIT"'  _n(1) " "
      capture macro drop EXIT 
      exit
   }

   local LOCALS "n_colD n_colM ADD_SIDE"
   foreach j of local LOCALS       {
      local `j' "${`j'}"
      capture macro drop `j'
   }
  
   local LOCALS "n_rowD n_rowS n_colM"
   foreach j of local LOCALS       {
      forvalues p = 1/`n_p'        {
         local `j'`p' "${`j'`p'}"
         capture macro drop `j'`p'
      }
   }

   local mat "$mat"
   capture macro drop mat

   forvalues p = 1/`n_p'           {
      if `p'==1 & "`ct'" == ""     {       //  if ct NOT specified
         local ct " "
         local COLNAMES : colnames xX_C`p', quoted
         tokenize `"`COLNAMES'"'
         while "`1'" ~= ""         {
            local ct "`ct' `1' !"
            mac shift
         }
      } 
      if "`rt`p''" == ""           {       //  if rt NOT specified
         local rt`p' " "
         local ROWNAMES : rownames xX_C`p', quoted
         local ROWNAMESX = subinstr("`ROWNAMES'","_cons","intercept",1)
         tokenize `"`ROWNAMESX'"'
         while "`1'" ~= ""         {
            local rt`p' "`rt`p'' `1' !"
            mac shift
         }
      }
   }
  
}     //  end processing est - applies to est() and mat(,est)



**#  add_excel:  add (empty) columns
*  ***************************
*
*  ****  ADD_EXCEL - FINISHING
*
*  ***************************

if `"`add_excel'"' ~= ""         {
   local n_rows : rowsof `mat'
   matrix xX_EXC = J(`n_rows',`n_colE',.)
   if "`EXC_SIDE'" == "left"     {
      matrix `mat' = xX_EXC,`mat'
   }
   if "`EXC_SIDE'" == "right"    {
      matrix `mat' = `mat',xX_EXC
   }
}



**#  est_no
*  *************************
*
*  ****  EST_NO OPTION  ****
*
*  *************************

*  identify "no" columns (accounting for extra means/matrix/excel columns)

if "`est1'"~="" | "`est_type'"=="MAT"              {

   local EST_NO ""
   forvalues p = 1/`n_p'                           {
      local EST_NO = cond("`est_no`p''"~="","yes","`EST_NO'")
   }
   if "`EST_NO'" == "yes"                          {
      forvalues p = 1/`n_p'                        {
         if `p'==1  | (`p'>1 & "`est_no`p''"~="")  {
            local est_no`p' = subinstr("`est_no`p''",","," ",.)
            local EST_NO`p' " "
            local k = 1
            foreach e of local eqs`p'              {
               foreach n of local est_no`p'        {
                  if "`n'"=="`e'"                  {
                     local EST_NO`p' "`EST_NO`p'' `k'"
                     continue
                  }
               }
               local ++k
            }
         }
         tokenize "`EST_NO`p''", parse(" ,")
         while "`1'" ~= ""                         {
            forvalues c = 1/`n_colD'               {
               if "`1'" == "`c'"                             {
                  local EST_NO`c' = cond(`p'==1,"no","`EST_NO`c''")
                  if ("`EXC_SIDE'"=="left" & `n_colE'>0) &     ///
                     ("`ADD_SIDE'"=="right" | `n_colM'==0)   { 
                     local d = `c' + `n_colE'
                     local est_no`p'`d' "no"
                  }
                  if ("`ADD_SIDE'"=="left" & `n_colM'>0) &     ///
                     ("`EXC_SIDE'"=="right" | `n_colE'==0)   { 
                     local d = `c' + `n_colM'
                     local est_no`p'`d' "no"
                  }
                  if ("`EXC_SIDE'"=="left" & `n_colE'>0) &     ///
                     ("`ADD_SIDE'"=="left" & `n_colM'>0)     { 
                     local d = `c' + `n_colE' + `n_colM'
                     local est_no`p'`d' "no"
                  }
                  if "`ADD_SIDE'"=="right" &                   ///
                     ("`EXC_SIDE'"=="right" | `n_colE'==0)   { 
                     local d = `c' 
                     local est_no`p'`d' "no"
                  }
                  if "`EXC_SIDE'"=="right" &                   ///
                     ("`ADD_SIDE'"=="right" | `n_colM'==0)   { 
                     local d = `c' 
                     local est_no`p'`d' "no"
                  }
                  if `n_colE'==0 & `n_colM'==0               {
                     local d = `c'
                     local est_no`p'`d' "no"
                  }
               }
            }
            mac shift
         }
      }
   } 

}



*  **************************
*
*  ****  INPUT CLEAN UP  ****
*
*  **************************

if "`est1'"~="" | "`est_type'"=="MAT"      {
   forvalues p = 1/`n_p'                   {
      capture matrix drop xX_eQ`p'
      capture matrix drop STAT`p'
      capture matrix drop V`p'
   }
   forvalues c = 1/`n_colD'                {
      capture matrix drop coef`c'
      capture matrix drop var`c'
      forvalues p = 1/`n_p'                {
         capture matrix drop se`p'`c'
         capture matrix drop tv`p'`c'
         capture matrix drop pvx`p'`c'
         capture matrix drop ci_l`p'`c' ci_u`p'`c'
      }
   }
}



******************************************************************************************
******************************************************************************************


**#  rows & columns:  initial values
*  ********************************
*
*  **** INITIALIZE DIMENSIONS  ****
*
*  ********************************


*  Guide to rows and columns
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel



*  ****************
*
*  ****  ROWS  ****
*
*  ****************


*  Guide to rows
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel


local row_C  = 1                             //  column title row
local row_F  = 2                             //  first data/coeff row 

forvalues p = 1/`n_p'      {                 //  panel-specific first and last data row
   if `p' == 1   {
      local n_rowD   = `n_rowD1'             //  # data/coeff rows all panels
      local n_rowS   = `n_rowS1'             //  # stat rows all panels
      local row_F1   = `row_F'
      local row_L1   = `row_F'  + (`n_rowD1' - 1)
      local row_LS1  = `row_L1' + `n_rowS1'  //  last data/coeff/stat row, panel 1 (stat rows added in)
      local row_L    = `row_L1'              //  last data/coeff row (after all panels)
      local row_LS   = `row_LS1'             //  last data/coeff/stat row (after all panels)
      local row_LSE  = `row_LS1'             //  last data/coeff/stat/extra row (after all panels)
   }
   if `p' > 1    {
      local n_rowD     = `n_rowD' + `n_rowD`p''       //  # data/coeff rows all panels
      local n_rowS     = `n_rowS' + `n_rowS`p''       //  # stat rows all panels
      local q = `p' - 1
      local row_F`p'   = `row_F`q''  + `n_rowD`q'' + `n_rowS`q''    
      local row_L`p'   = `row_LS`q'' + `n_rowD`p''    //  last data/coeff row, panel_specific
      local row_LS`p'  = `row_L`p''  + `n_rowS`p''    //  last data/coeff/stat row, panel-specific (stat rows added ub)
      local row_L      = `row_L`p''                   //  last data/coeff row (after all panels)
      local row_LS     = `row_LS`p''                  //  last data/coeff/stat row (after all panels)
      local row_LSE    = `row_LS`p''                  //  last data/coeff/stat/extra row (after all panels)
   }
}



*  *******************
*
*  ****  COLUMNS  ****
*
*  *******************


local n_colT  = `n_colD' + `n_colM' + `n_colE'
local n_colTX = `n_colT' + 1


*  taking account of means/matrix columns  AND  excel columns

foreach col in col_MF col_ML col_EF col_EL col_EFX   {
   local `col' = 0
}

if `n_colM'==0 | "`ADD_SIDE'"=="right"               {    //  add NOT on left (right or missing)
   if `n_colE'==0                                    {    //  excel missing
      local col_DF = 1 + 1 
      local col_DL = `col_DF' + (`n_colD' - 1)
      if "`est_star'"~="" | `"`est_se2'"'~=""        {
         local col_DL = `col_DF' + ((2*`n_colD') - 1)
      }
      if "`add_means'"~="" | "`add_mat'"~=""         {
         local col_MF = `col_DL' + 1
         local col_ML = `col_MF' + (`n_colM' - 1)
      }
   }
   if `n_colE'>0 & "`EXC_SIDE'" == "right"           {    //  excel on right
      local col_DF  = 1 + 1 
      local col_DL  = `col_DF'  + (`n_colD' - 1)
      local col_DLX = `col_DF'  + (`n_colD' - 1)      //  for use when inputting excel cell values
      local col_EFX = `col_DL'  + 1                
      if "`est_star'"~="" | `"`est_se2'"'~=""        {
         local col_DL = `col_DF' + ((2*`n_colD') - 1)
      }
      local col_EF = `col_DL' + 1
      local col_EL = `col_EF' + (`n_colE' - 1)
      if "`add_means'"~="" | "`add_mat'"~=""         {
         local col_MF  = `col_DL'  + 1
         local col_ML  = `col_MF'  + (`n_colM' - 1)
         local col_EF  = `col_ML'  + 1
         local col_EL  = `col_EF'  + (`n_colE' - 1)
         local col_EFX = `col_DLX' + `n_colM' + 1
      }
   }
   if `n_colE'>0 & "`EXC_SIDE'" == "left"            {    //  excel on left
      local col_DF = 1 + `n_colE' + 1 
      local col_DL = `col_DF' + (`n_colD' - 1)
      if "`est_star'"~="" | `"`est_se2'"'~=""        {
         local col_DL = `col_DF' + ((2*`n_colD') - 1)
      }
      local col_EF = 1 + 1
      local col_EL = `col_EF' + (`n_colE' - 1)
      if "`add_means'"~="" | "`add_mat'"~=""         {
         local col_MF = `col_DL' + 1
         local col_ML = `col_MF' + (`n_colM' - 1)
      }
   }
}

if `n_colM'>0 & "`ADD_SIDE'"=="left"                 {    //  add on left
   if `n_colE'==0                                    {    //  excel missing
      local col_DF = 1 + `n_colM' + 1
      local col_DL = `col_DF' + (`n_colD' - 1)
      if "`est_star'"~="" | `"`est_se2'"'~=""        {
         local col_DL = `col_DF' + ((2*`n_colD') - 1)
      }
      local col_MF = 1 + 1
      local col_ML = `col_MF' + (`n_colM' - 1)
   }
   if "`EXC_SIDE'" == "right"                        {    //  excel on right
      local col_DF  = 1 + `n_colM' + 1
      local col_DL  = `col_DF'  + (`n_colD' - 1)
      local col_EFX = `col_DL'  + 1                   //  for use when inputting excel cell values
      if "`est_star'"~="" | `"`est_se2'"'~=""        {
         local col_DL = `col_DF' + ((2*`n_colD') - 1)
      }
      local col_MF = 1 + 1
      local col_ML = `col_MF' + (`n_colM' - 1)
      local col_EF = `col_DL' + 1
      local col_EL = `col_EF' + (`n_colE' - 1)
   }
   if `n_colE'>0 & "`EXC_SIDE'" == "left"            {    //  excel on left
      local col_DF = 1 + `n_colE' + `n_colM' + 1 
      local col_DL = `col_DF' + (`n_colD' - 1)
      if "`est_star'"~="" | `"`est_se2'"'~=""        {
         local col_DL = `col_DF' + ((2*`n_colD') - 1)
      }
      local col_EF = 1 + 1
      local col_EL = `col_EF' + (`n_colE' - 1)
      local col_MF = `col_EL' + 1
      local col_ML = `col_MF' + (`n_colM' - 1)
   }
}

local col_EFX = cond(`col_EFX'==0,`col_EF',`col_EFX')

local col_F = 2
local col_L = cond(`col_DL'>`col_ML',`col_DL',`col_ML')
local col_L = cond(`col_EL'>`col_L',`col_EL',`col_L')


******************************************************************************************
******************************************************************************************


**#  column widths:  settings
*  *************************
*
*  ****  COLUMN WIDTHS  ****
*
*  *************************


*  Guide to columns  (reprise)
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*


*  width of columns  ( allowing extra columns for est_star and est_se "beside" )
*                    ( takes into account columns of means/matrices )
*                    ( accommodate replicating values )

if "`colwidth'" ~= ""          {

   local colwidth = subinstr("`colwidth'",","," ",.)
   tokenize "`colwidth'", parse(" ")
   local C = 0
   while "`1'"~=""             {
      local ++C
      local CWX`C' "`1'"
      mac shift
   }

*  replicating values
   forvalues c = 1/`C'         {
      tokenize "`CWX`c''", parse("*")
      local hit`c' = 0
      while "`1'"~=""          {
         local hit`c' = cond("`1'"=="*",1,`hit`c'') 
         mac shift
      }
      if `hit`c''==0           {
         local CWZ "`CWZ' `CWX`c''"
      }     
      if `hit`c''==1           {
         tokenize "`CWX`c''", parse("*")
         forvalues r = 1/`1'   {
            local CWZ "`CWZ' `3'"
         }
      }  
   }
   local colwidth "`CWZ'"

   tokenize "`colwidth'", parse(" ")
   local c = 1
   while "`1'"~=""              {
      local CW`c' "`1'" 
      local ++c
      mac shift
   }

}        //  end processing of colwidth


*  setting column-by-column widths
*     row title column:  1.7" default
*     other columns:     0.8" default
*     extend last value (including default 0.8")

forvalues c = 1/`n_colTX'      {
   local b = `c' - 1
   local cw`c' = cond("`CW`c''"~="","`CW`c''","`cw`c''")
   local cw1   = cond("`CW1'"=="","1.7","`cw1'")
   local cw2   = cond("`CW2'"=="","0.8","`cw2'")
   local cw`c' = cond(`c'>2 & "`CW`c''"=="","`cw`b''","`cw`c''")
}
                      
if "`est_star'"=="" & `"`est_se2'"'==""        {
   forvalues c = 1/`n_colTX'                   {
      local colwidth`c' = cond("`cw`c''"~="","`cw`c''in","`colwidth`c''")
   }
}

 
*  colwidth for inserted columns

local no_loss = 0

if "`est_star'" ~= ""                            {
   local colwidth1 "`cw1'in"
   local k = `col_DF'
   local m = 1
   forvalues c = `col_DF'(2)`col_DL'             {
      local colwidth`c' "0.8in"
      local colwidth`c' = cond("`cw`k''"~="","`cw`k''in","`colwidth`c''")
      local d = `c' + 1
      local colwidth`d' "0.28in"
      local no_loss     = cond("`EST_NO`m''"=="no",`no_loss' + 0.28,`no_loss')
      local ++k
      local ++m
   }
   if `n_colM' > 0                                                     {
      local k = 2
      if "`ADD_SIDE'"=="right"                                         {
         local k = `n_colD' + 2
      }
      if "`ADD_SIDE'"=="right" & ("`EXC_SIDE'"=="left" & `n_colE'>0)   {
         local k = `n_colD' + `n_colE' + 2
      }
      if "`ADD_SIDE'"=="left" & ("`EXC_SIDE'"=="left" & `n_colE'>0)    {
         local k = `n_colE' + 2
      }
      forvalues c = `col_MF'/`col_ML'                                  {
         local colwidth`c' "0.8in"
         if "`cw`k''" ~= ""                                            {
            local colwidth`c' "`cw`k''in"
         }
         local ++k
      }
   } 
   if `n_colE' > 0                               {
      local k = 2
      if "`EXC_SIDE'"=="right" & `n_colM'>0      {
         local k = `n_colD' + `n_colM' + 2
      }
      forvalues c = `col_EF'/`col_EL'            {
         local colwidth`c' "0.8in"
         if "`cw`k''" ~= ""                      {
            local colwidth`c' "`cw`k''in"
         }
         local ++k
      }
   } 
}

if `"`est_se2'"' ~= ""                           {
   local colwidth1 "`cw1'in"
   local k = `col_DF'
   forvalues c = `col_DF'(2)`col_DL'             {
      local colwidth`c' "0.8in"
      local colwidth`c' = cond("`cw`k''"~="","`cw`k''in","`colwidth`c''")
      local ++k
   }
   local col_DFX = `col_DF' + 1
   local k = `col_DF'
   local m = 1
   forvalues c = `col_DFX'(2)`col_DL'            {
      local colwidth`c' "0.8in"
      local no_lossX = 0
      if "`STPC2'" ~= "ci"                       {
         if "`cw`k''"=="" & "`beside_width'"=="" {
            local no_lossX = 0.8
         }
         if "`cw`k''" ~= ""                      {
            local cwX = 0.8*`cw`k''
            local colwidth`c' "`cwX'in"
            local no_lossX = `cwX'
         }
         if "`beside_width'" ~= ""               {
            local colwidth`c' "`beside_width'in"
            local no_lossX = `beside_width'
         }
      }
      if "`STPC2'" == "ci"                       {
         if "`cw`k''" ~= ""                      {
            local cwX = 1.4*`cw`k''
            local colwidth`c' "`cwX'in"
            local no_lossX = `cwX'
         }
      }
      if "`EST_NO`m''" == "no"                   {
         local no_loss = `no_loss' + `no_lossX'
      }
      local ++k
      local ++m
   }
   if `n_colM' > 0                                                     {
      local k = 2
      if "`ADD_SIDE'"=="right"                                         {
         local k = `n_colD' + 2
      }
      if "`ADD_SIDE'"=="right" & ("`EXC_SIDE'"=="left" & `n_colE'>0)   {
         local k = `n_colD' + `n_colE' + 2
      }
      if "`ADD_SIDE'"=="left" & ("`EXC_SIDE'"=="left" & `n_colE'>0)    {
         local k = `n_colE' + 2
      }
      forvalues c = `col_MF'/`col_ML'                                  {
         local colwidth`c' "0.8in"
         if "`cw`k''" ~= ""                                            {
            local colwidth`c' "`cw`k''in"
         }
         local colwidth`c' = cond("`cw`k''"~="","`cw`k''in","`colwidth`c''")
         local ++k
      }
   }
   if `n_colE' > 0                               {
      local k = 2
      if "`EXC_SIDE'"=="right" & `n_colM'>0      {
         local k = `n_colD' + `n_colM' + 2
      }
      forvalues c = `col_EF'/`col_EL'            {
         local colwidth`c' "0.8in"
         local colwidth`c' = cond("`cw`k''"~="","`cw`k''in","`colwidth`c''")
         local ++k
      }
   } 

}


*  total width of table

local WIDTH = 0
forvalues c = 1/`col_L'                              {
   if "`colwidth`c''"~="" & "`colwidth`c''"~="."     {
      local W  = subinstr("`colwidth`c''","in","",1)
      local WIDTH = `WIDTH' + real("`W'")
   }
}
local WIDTH = `WIDTH' - `no_loss'
local WIDTH = cond("`add_cols'"~="",`WIDTH' + `extra_width',`WIDTH')



*  Guide to rows and columns  (reprise)
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel



**#  decimals
*  ******************************
*
*  ****  NUMBER OF DECIMALS  ****
*
*  ******************************

*  format of data columns: number of decimals
*     ( allowing extra columns for est_star and est_se "beside" )
*     ( attending to column-wise vs. row-wise )
*     ( accommodate replicating values )
*  default = %9.1fc


local RR "rows row Rows Row"
local CC "cols col Cols Col Columns Column"

forvalues p = 1/`n_p'                  {
   local WISE`p' "col"
   local dec`p' = subinstr("`dec`p''",","," ",.)
   foreach r of local RR               {
      tokenize "`dec`p''", parse(" ")
      local WISE`p' = cond("`1'"=="`r'","row","`WISE`p''")
      local dec`p'  = subinstr("`dec`p''","`r'"," ",.)
   }
   foreach c of local CC               {
      local dec`p' = subinstr("`dec`p''","`c'"," ",.)
   }
}


forvalues p = 1/`n_p'                  {
   tokenize "`dec`p''", parse(" ")
   local C = 0
   while "`1'"~=""                     {
      local ++C
      local SDX`C' "`1'"
      mac shift
   }

*  replicating values
   local SDZ " "
   forvalues c = 1/`C'                 {
      tokenize "`SDX`c''", parse("*")
      local hit`c' = 0
      while "`1'"~=""                  {
         if "`1'"=="*"                 {
            local hit`c' = 1    
         }
         mac shift
      }
      if `hit`c''==0                   {
         local SDZ "`SDZ' `SDX`c''"
      }     
      if `hit`c''==1                   {
         tokenize "`SDX`c''", parse("*")
         forvalues r = 1/`1'           {
            local SDZ "`SDZ' `3'"
         }
      }  
   }
   local dec`p' "`SDZ'"
}

forvalues p = 1/`n_p'                  {
   if "`dec`p''" ~= ""                 {
      tokenize "`dec`p''", parse(" ")
      local k = 1
      while "`1'"~=""                  {
         local nf`p'`k' "`1'"
         local NF "`nf`p'`k''"
         local D = `1' + 1             //  set additional decimals (if any) for standard error
         local sef`p'`k' "`D'"
         local ++k
         mac shift
      }
   }      
}

forvalues p = 1/`n_p'                           {
   if "`WISE`p''" == "col"                      {
      local k = 1
      forvalues c = 1/`n_colT'                  {
         forvalues r = 1/`n_rowD`p''            {
            local nform`p'`r'`c' "nformat(%10.1fc)"
            local ciform`p'`r'`c' "%10.1fc"
            local seform`p'`r'`c' "%8.2f"
            local zform`p'`r'`c'  "%3.2f"
            local pform`p'`r'`c'  "%4.3f"
            local NFORM "%10.1fc"
            if "`dec`p''" ~= ""                 {
               local NFORM = cond("`nf`p'`k''"~="","%10.`nf`p'`k''fc","`NFORM'")
               local nform`p'`r'`c' "nformat(`NFORM')"
               local ciform`p'`r'`c' "`NFORM'"
               local seform`p'`r'`c' = cond("`sef`p'`k''"~="","%10.`sef`p'`k''fc","`seform`p'`r'`c''")
            }
         }
         local ++k
      }
   } 
   if "`WISE`p''" == "row"                      {
      forvalues c = 1/`n_colT'                  {
         local k = 1
         forvalues r = 1/`n_rowD`p''            {
            local nform`p'`r'`c' "nformat(%10.1fc)"
            local ciform`p'`r'`c' "%8.1fc"
            local seform`p'`r'`c' "%8.2f"
            local zform`p'`r'`c'  "%3.2f"
            local pform`p'`r'`c'  "%4.3f"
            local NFORM "%10.1fc"
            if "`dec`p''" ~= ""                 {
               local NFORM = cond("`nf`p'`k''"~="","%10.`nf`p'`k''fc","`NFORM'")
               local nform`p'`r'`c' "nformat(`NFORM')"
               local ciform`p'`r'`c' "`NFORM'"
               local seform`p'`r'`c' = cond("`sef`p'`k''"~="","%10.`sef`p'`k''fc","`seform`p'`r'`c''")
            }
            local ++k
         }
      }
   }
} 



******************************************************************************************
******************************************************************************************


**#  START TABLE
*  ************************
*
*  **** PUTDOCX TABLE  ****
*
*  ************************


* PUTDOCX table:  a few preliminaries

if "`outfile'" ~= ""  {
   local OPT "replace"
   tokenize "`outfile'", parse(" ,")
   local OUTF "`1'"
   mac shift
   while "`1'" ~= ""  {
      local OPT = cond("`1'"=="append","append(pagebreak stylesrc(file))","`OPT'")
      local landscape = cond("`1'"=="landscape","landscape","`landscape'")  
      mac shift
   }
}



*  start document

capture putdocx clear

putdocx begin, font(`font', `b_fsize') `landscape'



*  main command

local LAYOUT "autofitwindow"
if "`TITLE1'"~="" | "`TITLE2'"~="" {
   local MEMTABLE "memtable"
   local LAYOUT "autofitcontents"
}
local cellmargL = cond("`est_star'"~="","cellmargin(left, 0.02in)","cellmargin(left, 0.04in)")
local cellmargR "cellmargin(right, 0.04in)"
local cellmargT = cond("`est_se1'"~="","cellmargin(top, 0.01in)","cellmargin(top, 0.00in)")
local cellmargB "cellmargin(bottom, 0.01in)"
local cellmargB = cond("`font'"=="Arial" & "`est_se1'"=="","cellmargin(bottom, 0.00in)","`cellmargB'")
local cellmargB = cond("`font'"=="Lucida Sans Unicode" & "`est_se1'"=="","cellmargin(bottom, 0.00in)","`cellmargB'")
local cellmargB = cond("`font'"=="LM Roman 12" & "`est_se1'"~="","cellmargin(bottom, 0.025in)","`cellmargB'")


local tabname = cond("`tabname'"=="","DdMmTtZz","`tabname'")


#d ;
putdocx table `tabname' = mat(`mat'),
   `MEMTABLE'
   layout(`LAYOUT') 
   rownames colnames 
   width(`WIDTH'in)
   `cellmargL' `cellmargR' `cellmargT' `cellmargB'
   border(all, nil);
#d cr



*  Guide to rows and columns  (reprise)
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel



*  **********************************
*
*  ****  MODIFYING CELL CONTENT  ****
*
*        missing - replace
*        cell enhancement settings
*        numeric format  and  enhance
*        excel columns - fill in (including enhance)
*
*  **********************************


**#  data cells:  replace missing values
*  replacing missing values with " "

local ROWS = `n_rowD' + `n_rowS'
tempvar VVV
qui gen `VVV' = .
local r = `row_F'
forvalues RR = 1/`ROWS'         {
   local c = 2
   forvalues CC = 1/`n_colT'    {
      qui replace `VVV' = `mat'[`RR',`CC']
      sum `VVV', meanonly
      if "`r(mean)'" == ""      {
         putdocx table `tabname'(`r',`c') = (" "), font(`font',`b_fsize')
      }
      if "`r(mean)'" == "-99"   {
         putdocx table `tabname'(`r',`c') = (" "), font(`font',`b_fsize')
      }
      local ++c
   }
   local ++r
}
capture drop `VVV'



**#  data cells:  settings for enhance
*  cell enhancements:  %, paren, bracket

if `"`cell_enhance'"'~=""                    {
   forvalues p = 1/`n_p'                     {
      local cell_enhance`p' `"`cell_enhance'"'
   }
}
forvalues p = 1/`n_p'                        {
   if `"`cell_enhance`p''"' ~= ""            {
      local cell_enhance`p' = subinstr(`"`cell_enhance`p''"',","," ",.)
      local CEtype`p' "col"
      tokenize `"`cell_enhance`p''"', parse("!")
      if "`1'" ~= "!"                        {
         local XX = strtrim("`1'")
         if "`XX'"=="row" | "`XX'"=="rows"   {
            local CEtype`p' "row"
            mac shift
         }
         if "`XX'"=="cell" | "`XX'"=="cells" {
            local CEtype`p' "cell"
            local CEformula`p' `"`3'"'
            mac shift 3
         }
      }
      local N_CE = 0
      while "`1'" ~= ""                      {
         if "`1'" ~= "!"                     {
            local ++N_CE
            local CE`N_CE' `"`1'"'
         }
         mac shift
      }
      if "`CEtype`p''" ~= "cell"             {
         local k = 1
         forvalues ce = 1/`N_CE'             {
            local j = 1
            tokenize `"`CE`ce''"', parse(" ")
            while "`1'" ~= ""                {
               if `j'==1     {
                   local X = cond("`CEtype`p''"=="row",(`1' + `row_F`p'') - 2,`1')
                   local CEindex`p'`k' "`X'"
                   mac shift
               }
               if `j'>1                      {
#d ;
                  local CE`p'`k'       = cond("`1'"=="paren","paren","`CE`p'`k''");
                  local CE`p'`k'       = cond("`1'"=="bracket" | "`1'"=="brackets",
                                              "bracket","`CE`p'`k''");
                  local CEper`p'`k'    = cond("`1'"=="percent","percent","`CEper`p'`k''");
                  local CEformat`p'`k' = cond("`1'"=="bold",
                                              "`CEformat`p'`k'' bold","`CEformat`p'`k''");
                  local CEformat`p'`k' = cond("`1'"=="italic" | "`1'"=="italics",
                                              "`CEformat`p'`k'' italic","`CEformat`p'`k''");
                  local CEformat`p'`k' = cond("`1'"=="underline" | "`1'"=="underlined",
                                             "`CEformat`p'`k'' underline","`CEformat`p'`k''");
#d cr
                  mac shift
               }
               local ++j
            }
            local ++k
         }
         local K`p' = `k' - 1
      }

      if "`CEtype`p''" == "cell"             {     //  indexing of rows [`r'] - entire data matrix
         forvalues ce = 1/`N_CE'             {
            tokenize `"`CE`ce''"', parse(" ")
            while "`1'" ~= ""                   {
#d ;
               local CE`p'       = cond("`1'"=="paren","paren","`CE`p''");
               local CE`p'       = cond("`1'"=="bracket" | "`1'"=="brackets",
                                        "bracket","`CE`p''");
               local CEper`p'    = cond("`1'"=="percent","percent","`CEper`p''");
               local CEformat`p' = cond("`1'"=="bold",
                                        "`CEformat`p'' bold","`CEformat`p''");
               local CEformat`p' = cond("`1'"=="italic" | "`1'"=="italics",
                                        "`CEformat`p'' italic","`CEformat`p''");
               local CEformat`p' = cond("`1'"=="underline" | "`1'"=="underlined",
                                        "`CEformat`p'' underline","`CEformat`p''");
#d cr
               mac shift
            }
         }
         local TYPE "C Z P"
         foreach t of local TYPE             {
            local hit         = strpos(`"`CEformula`p''"',"`t'")
            local celltype`p' = cond("`hit'"~="0","`t'","`celltype`p''")
         }
         local START = `row_F`p'' - 1                  //  data matrix lacks top column-title row
         local END   = `row_L`p'' - 1
         if "`celltype`p''" == "C"           {
            local CEformula`p' = subinstr(`"`CEformula`p''"',"C","VALUE",.)
            local k = 1
            forvalues r = `START'/`END'      { 
               forvalues c = 1/`n_colT'      {
                  scalar VALUE = `mat'[`r',`c'] 
                  if `CEformula`p''          {
                     local CEindex`p'`k' "`r',`c'"
                     local ++k
                  }
               }
            }
         }
         if "`celltype`p''" ~= "C"           {
            local CEformula`p' = subinstr(`"`CEformula`p''"',"Z","VALUE",.)
            local CEformula`p' = subinstr(`"`CEformula`p''"',"P","VALUE",.)
            local CELLmat`p' = cond("`celltype`p''"=="Z","xX_ZV`p'","xX_PV`p'")
            local k = 1
            forvalues r = 1/`n_rowD`p''      { 
               forvalues c = 1/`n_colD'      {
                  scalar VALUE = `CELLmat`p''[`r',`c']
                  if `CEformula`p''          {
                     local CEindex`p'`k' "`r',`c'"
                     local ++k
                  }
               }
            }
         capture scalar drop VALUE
         }
         local K`p' = `k' - 1
      }
   }         
}



**#  data cells:  numeric format
**#  data cells:  apply enhance
*  format data cells:  numeric format 
*  "cell enhancements"
*  (note:  statistics formatting corrected later)

forvalues p = 1/`n_p'                          {
   local RF = 1                      //  indexing of formats (decimals) is panel-specific
   forvalues r = `row_F`p''/`row_L`p''         {
      local R = `r' - 1              //  taking account of column-title row
      local C = 1
      forvalues c = `col_F'/`col_L'            {
         local NF "`nform`p'`RF'`C''"
         scalar X = `mat'[`R',`C']
         if X < 10000                          {
            local NF = subinstr("`nform`p'`RF'`C''","fc","f",1)
         }
         putdocx table `tabname'(`r',`c'), `NF' font(`font',`b_fsize')
         if "`CEtype`p''" ~= ""                        {
            local hit = 0
            local NFX = subinstr("`NF'","nformat(","",1)
            local NFX = subinstr("`NFX'",")","",1)
            local x_data : display `NFX' X
            local x_data = strtrim("`x_data'")
            if "`x_data'"~="."                         {
               if "`CEtype`p''"~="cell"                {
                  forvalues k = 1/`K`p''               {
                     local hit = cond("`CEtype`p''"=="row" & "`CEindex`p'`k''"=="`R'",1,`hit')
                     local hit = cond("`CEtype`p''"=="col" & "`CEindex`p'`k''"=="`C'",1,`hit')
                     if `hit'==1                       {
                        if "`CEper`p'`k''"=="percent"  {
                           local x_data "`x_data'%"
                        }
                        putdocx table `tabname'(`r',`c') = ("`x_data'"),           ///
                                `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        if "`CE`p'`k''"=="paren"       {
                           putdocx table `tabname'(`r',`c') = ("(`x_data')"),      ///
                                `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        }
                        if "`CE`p'`k''"=="bracket"     {
                           putdocx table `tabname'(`r',`c') = ("[`x_data']"),      ///
                                `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        }
                        continue, break
                     }
                  }
               }
               if "`CEtype`p''" == "cell"              {
                  forvalues k = 1/`K`p''               {
                     tokenize "`CEindex`p'`k''", parse(",")
                     if "`celltype`p''"=="C"           {
                        local CX = `C'
                     }
                     if "`celltype`p''"~="C"           { 
                        local CX = `C' - (`col_DF' - `col_F') 
                     }
                     if `1'==`R' & `3'==`CX'           {
                        if "`CEper`p''"=="percent"     {
                           local x_data "`x_data'%"
                        }
                        putdocx table `tabname'(`r',`c') = ("`x_data'"),        ///
                                `CEformat`p'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        if "`CE`p''"=="paren"          {
                           putdocx table `tabname'(`r',`c') = ("(`x_data')"),   ///
                                `CEformat`p'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        }
                        if "`CE`p''"=="bracket"        {
                           putdocx table `tabname'(`r',`c') = ("[`x_data']"),   ///
                                `CEformat`p'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        }
                     }
                  }
               }
            }
         }
         local ++C
         capture scalar drop X
      }
      local ++RF
   }
}


**#  add_excel:  fill in columns (+ enhance)
*  filling in excel columns

local c = `col_EFX'
tempvar XX
gen `XX' = .
foreach a of local EXC_VARS                                            {
   local n = 1
   forvalues p = 1/`n_p'                                               {
      forvalues r = `row_F`p''/`row_L`p''                              {
         local R = `r' - 1                          //  taking account of column-title row
         local C = `c' - 1
         if "`exc`a'`n''"=="" | "`exc`a'`n''"=="."                     {
            putdocx table `tabname'(`r',`c') = (" "), font(`font',`b_fsize')
         }
         if "`exc`a'`n''"~="" & "`exc`a'`n''"~="."                     {
            replace `XX' = real("`exc`a'`n''") 
            sum `XX', meanonly
            if "`r(mean)'"=="." | "`r(mean)'"=="" | "`r(mean)'"==" "   {      //  non-numeric cell
               putdocx table `tabname'(`r',`c') = ("`exc`a'`n''"), font(`font',`b_fsize')
               if "`CEtype`p''" ~= ""                                  {
                  local hit = 0
                  forvalues k = 1/`K`p''                                  {
                     local hit = cond("`CEtype`p''"=="col" & "`CEindex`p'`k''"=="`C'",1,`hit')
                     if `hit'==1                                          {
                        putdocx table `tabname'(`r',`c') = ("`exc`a'`n''"),        ///
                                `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        if "`CE`p'`k''"=="paren"                          {
                           putdocx table `tabname'(`r',`c') = ("(`exc`a'`n'')"),   ///
                                `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        }
                        if "`CE`p'`k''"=="bracket"                        {
                           putdocx table `tabname'(`r',`c') = ("[`exc`a'`n'']"),   ///
                                `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                        }
                        continue, break
                     }
                  }
               }
            }
            if "`r(mean)'"~="." & "`r(mean)'"~="" & "`r(mean)'"~=" "   {      //  numeric cell
               local NF "`nform`p'`R'`C''"
               if `r(mean)' < 10000                                    {
                  local NF = subinstr("`nform`p'`R'`C''","fc","f",1)
               }
               putdocx table `tabname'(`r',`c') = ("`r(mean)'"), `NF' font(`font',`b_fsize')
               if "`CEtype`p''" ~= ""                {
                  local hit = 0
                  local NFX = subinstr("`NF'","nformat(","",1)
                  local NFX = subinstr("`NFX'",")","",1)
                  local x_data : display `NFX' `r(mean)'
                  local x_data = strtrim("`x_data'")
                  if "`x_data'"~="."                                   {
                     if "`CEtype`p''"~="cell"                          {
                        forvalues k = 1/`K`p''                         {
                           local hit = cond("`CEtype`p''"=="col" & "`CEindex`p'`k''"=="`C'",1,`hit')
                           if `hit'==1                                 {
                              if "`CEper`p'`k''"=="percent"            {
                                 local x_data "`x_data'%"
                              }
                              putdocx table `tabname'(`r',`c') = ("`x_data'"),         ///
                                      `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                              if "`CE`p'`k''"=="paren"                 {
                                 putdocx table `tabname'(`r',`c') = ("(`x_data')"),    ///
                                      `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                              }
                              if "`CE`p'`k''"=="bracket"              {
                                 putdocx table `tabname'(`r',`c') = ("[`x_data']"),    ///
                                      `CEformat`p'`k'' font(`font',`b_fsize')  halign(right) valign(bottom)
                              }
                              continue, break
                           }
                        }
                     }
                     if "`CEtype`p''"=="cell"              {
                        scalar VALUE = `r(mean)'
                        if `CEformula`p''                  {
                           if "`CEper`p''"=="percent"      {
                              local x_data "`x_data'%"
                           }
                           putdocx table `tabname'(`r',`c') = ("`x_data'"),        ///
                                   `CEformat`p'' font(`font',`b_fsize')  halign(right) valign(bottom)
                           if "`CE`p''"=="paren"           {
                              putdocx table `tabname'(`r',`c') = ("(`x_data')"),   ///
                                   `CEformat`p'' font(`font',`b_fsize')  halign(right) valign(bottom)
                           }
                           if "`CE`p''"=="bracket"         {
                              putdocx table `tabname'(`r',`c') = ("[`x_data']"),   ///
                                   `CEformat`p'' font(`font',`b_fsize')  halign(right) valign(bottom)
                           }
                        }
                        capture scalar drop VALUE
                     } 
                  }
               }
            } 
         }
         local ++n
      }
   }
   local ++c
} 



**#  default format:  height, alignment
*  **************************************
*
*  ****  CELL FORMATS  ****
*  
*     alignment - horizontal, vertical
*     row height
*
*  **************************************

*  column titles and data cells: horizontal right align, vertical bottom align

putdocx table `tabname'(`row_C'/`row_LS',2/`n_colTX'), halign(right) valign(bottom)


*  row titles: horizontal left align, vertical bottom align

putdocx table `tabname'(`row_C'/`row_LS',1), halign(left) valign(bottom)


*  data cells:  height

forvalues r = `row_F'/`row_LS'              {
   putdocx table `tabname'(`r',.), height(`bf125'pt, exact)
}



**#  column titles
*  *********************************************
*
*  ****  COLUMN TITLES  ****
*  
*     syntax assumes four lines maximum    
*     panel-specific titles - adds lots of code!
*
*  *********************************************

forvalues p = 1/`n_p'            {

   local CT_YES ""
   if `p' == 1                   {
      if "`ct1'"~=""             {
         tokenize "`ct1'", parse("!")
         local CT_YES "yes"
      }
      local ROW_C "`row_C'"
   }
   if `p' > 1                    {
      if "`ct`p''"~=""           {
         tokenize "`ct`p''", parse("!")
         local CT_YES "yes"
         local n = `p' - 1
         putdocx table `tabname'(`row_L`n'',.), addrows(3,after) 
         local ROW_C  = `row_L`n'' + 1
         local ROW_C2 = `row_L`n'' + 2
         local ROW_C3 = `row_L`n'' + 3
         putdocx table `tabname'(`ROW_C2',.), height(`bf016'pt, exact) border(bottom)
         putdocx table `tabname'(`ROW_C3',.), height(`bf058'pt, exact)
         local row_L      = `row_L'     + 3          //  last data/coeff row
         local row_LS     = `row_LS'    + 3          //  last data/coeff/stat row
         local row_LSE    = `row_LSE'   + 3          //  last data/coeff/stat/extra row
         local row_F`p'   = `row_F`p''  + 3          //  first data/coeff row, panel-specific
         local row_L`p'   = `row_L`p''  + 3          //  last data/coeff row, panel-specific
         local row_LS`p'  = `row_LS`p'' + 3          //  last data/coeff/stat row, subsequent panels
         local Q = `p' + 1
         forvalues q = `Q'/`n_p' {
            local row_F`q'   = `row_F`q''  + 3       //  first data/coeff row, subsequent panels
            local row_L`q'   = `row_L`q''  + 3       //  last data/coeff row, subsequent panels 
            local row_LS`q'  = `row_LS`q'' + 3       //  last data/coeff/stat row, subsequent panels
         }
      }
   }

   if "`CT_YES'" == "yes"    { 

      local k = 0
      local CT = 0
      while "`1'" ~= ""      {
         if "`1'" == "!"     {
            if `k' == 0      { 
               local ++k
               local ctitle`k' " "
            }
            local ++CT 
            if `CT' >= 2     {
               local ++k
               local ctitle`k' " "
            }
         }
         if "`1'" ~= "!"    {
            local CT = 0
            local ++k
            local ctitle`k' "`1'"
         }
         mac shift
      }

      local ctitleht "single"
      forvalues c = 1/`n_colTX'                {
         if "`ctitle`c''" ~= ""                {
            tokenize "`ctitle`c''", parse("\")
            if "`3'"==""                       {
               putdocx table `tabname'(`ROW_C',`c') = ("`1'"), font(`font', `l_fsize') `ct_format`p'' `ct_underline`p''
            }
            if "`3'"~="" & "`5'"==""           {
               local ctitleht = cond("`ctitleht'"~="triple" & "`ctitleht'"~="quad","double","`ctitleht'")
               putdocx table `tabname'(`ROW_C',`c') = ("`1'"),               ///
                       font(`font',`l_fsize') `ct_format`p'' linebreak(1)
               putdocx table `tabname'(`ROW_C',`c') = ("`3'"),               ///
                       font(`font', `l_fsize') `ct_format`p'' `ct_underline`p'' append
            }
            if "`5'"~="" & "`7'"==""           {
               local ctitleht = cond("`ctitleht'"~="quad","triple","`ctitleht'")
               putdocx table `tabname'(`ROW_C',`c') = ("`1'"),               ///
                       font(`font', `l_fsize') `ct_format`p'' linebreak(1)
               putdocx table `tabname'(`ROW_C',`c') = ("`3'"),               ///
                       font(`font', `l_fsize') `ct_format`p'' append linebreak(1)
               putdocx table `tabname'(`ROW_C',`c') = ("`5'"),              ///
                       font(`font', `l_fsize') `ct_format`p'' `ct_underline`p'' append
            }
            if "`7'"~=""                       {
               local ctitleht "quad"         
               putdocx table `tabname'(`ROW_C',`c') = ("`1'"),               ///
                       font(`font', `l_fsize') `ct_format`p'' linebreak(1)
               putdocx table `tabname'(`ROW_C',`c') = ("`3'"),               ///
                       font(`font', `l_fsize') `ct_format`p'' append linebreak(1)
               putdocx table `tabname'(`ROW_C',`c') = ("`5'"),               ///
                       font(`font', `l_fsize') `ct_format`p'' append linebreak(1)
               putdocx table `tabname'(`ROW_C',`c') = ("`7'"),               ///
                       font(`font', `l_fsize') `ct_format`p'' `ct_underline`p'' append
            }
            if `c'==1  {
               putdocx table `tabname'(`ROW_C',`c'), halign(left)
            }
            if `c'>1   {
               putdocx table `tabname'(`ROW_C',`c'), halign(`ct_just`p'')
            }
         }
      }


*  height of column titles row (depends on number of lines)

#d ;
      local HTS
      "single bf167 bf150 bf142
       double bf300 bf275 bf262
       triple bf425 bf400 bf380
       quad   bf550 bf525 bf500";
#d cr
 
      tokenize `HTS', parse(" ")
      while "`1'" ~= ""                    {  
         if "`ctitleht'" == "`1'"          {
            local htR = round(``2'')
            local htR = cond(`p'==1 & `"`cst1'"'~="" & "`DOUBLET'"=="",round(``3''),`htR')
            local htR = cond(`p'>1,round(``4''),`htR')
         }
         mac shift 4
      }  

      putdocx table `tabname'(`ROW_C',.), height(`htR'pt, exact) valign(bottom)

   }

}



**#  row titles
*  **********************
*
*  ****  ROW TITLES  ****
*
*  **********************


*  row titles
*    (syntax assumes two lines maximum, separated by slashes)

forvalues p = 1/`n_p'      {
   if "`rt`p''" ~= ""  {
      local k = 0
      local RT = 0
      tokenize "`rt`p''", parse("!")
      while "`1'" ~= ""   {
         if "`1'" == "!"  {
            if `k' == 0   { 
               local ++k
               local rtitle`p'`k' " "
            }
            local ++RT 
            if `RT' >= 2  {
               local ++k
               local rtitle`p'`k' " "
            }
         }
         if "`1'" ~= "!"  {
            local RT = 0
            local ++k
            local rtitle`p'`k' "`1'"
         }
         mac shift
      }
      if "`rst_indent`p''"=="indent"             {
         local K = `k'
         forvalues k = 1/`K'                     {
            forvalues j = 1/15                   {
               if `"`rst`p'`j''"' ~= ""          {
                  local RST ""
                  tokenize `"`rst`p'`j''"', parse(" ,")
                  while "`1'" ~= ""              {
                     if "`1'"~=","               {
                        local RST "`RST'`1'!"
                     }
                     mac shift
                  }
                  tokenize `"`RST'"', parse("!")
                  local indent`p'`k' = cond(`k'>=`3' & `k'<(`3'+`5'),"yes","`indent`p'`k''")
               }
               if `"`rst`p'`j''"' == ""          {
                  continue, break
               }
            }
         }
      }
   }

   local row_RA = `row_L`p'' + 1
   local r = 1
   forvalues R = `row_F`p''/`row_LS`p''          {
      local rt_format`p' = cond(`R'>`row_L`p''," ","`rt_format`p''")
      if "`rtitle`p'`r''" ~= ""  {
         tokenize "`rtitle`p'`r''", parse("\")
         if "`3'" == ""                          {
            putdocx table `tabname'(`R',1) = ("`SPACES_PT`p''`1'"),          ///
                    `rt_format`p'' font(`font', `l_fsize')  halign(`rt_just`p'')  valign(bottom)
            if "`indent`p'`r''" == "yes"         { 
               putdocx table `tabname'(`R',1) = ("`SPACES_PT`p''`SPACES_RST`p''"),    ///
                     font(`font', `l_fsize')  halign(`rt_just`p'')  valign(bottom)
               putdocx table `tabname'(`R',1) = ("`1'"), append                       ///
                     `rt_format`p'' font(`font', `l_fsize')  halign(`rt_just`p'')  valign(bottom)
            }
            local X = strtrim("`1'")
            if "`INT_RIGHT`p''" == "yes" & `R'==`row_L`p''  {
               if "`X'"=="_cons" | "`X'"=="constant" | "`X'"=="Constant" |   ///
                  "`X'"=="intercept" | "`X'"=="Intercept"   {
                  putdocx table `tabname'(`R',.), height(`bf133'pt, exact) valign(center)
                  local row_RA = `row_L`p''
               }
            }
            if "`TOT_RIGHT`p''"=="yes" & `R'==`row_L`p''    {
               if "`X'"=="Total" | "`X'"=="total"           {
                  putdocx table `tabname'(`R',.), height(`bf133'pt, exact) valign(center)
                  local row_RA = `row_L`p''
               }
            }
         }
         if "`3'" ~= ""                          {
            putdocx table `tabname'(`R',1) = ("`SPACES_PT`p''`1'"),          ///
                    `rt_format`p'' font(`font', `l_fsize') linebreak(1) 
            putdocx table `tabname'(`R',1) = ("`SPACES_PT`p''`3'"),          ///
                    `rt_format`p'' font(`font', `l_fsize') append 
            if "`indent`p'`r''" == "yes"         {
               putdocx table `tabname'(`R',1) = ("`SPACES_PT`p''`SPACES_RST`p''"),    ///
                     font(`font', `l_fsize')  halign(`rt_just`p'')  valign(bottom)
               putdocx table `tabname'(`R',1) = ("`1'"), append  linebreak(1)                      ///
                     `rt_format`p'' font(`font', `l_fsize')  halign(`rt_just`p'')  valign(bottom)
               putdocx table `tabname'(`R',1) = ("`SPACES_PT`p''`SPACES_RST`p''"),    ///
                      append font(`font', `l_fsize')  halign(`rt_just`p'')  valign(bottom)
               putdocx table `tabname'(`R',1) = ("`3'"), append                       ///
                     `rt_format`p'' font(`font', `l_fsize')  halign(`rt_just`p'')  valign(bottom)
            }
            putdocx table `tabname'(`R',.), height(`bf250'pt, exact)
            putdocx table `tabname'(`R',1), halign(`rt_just`p'') valign(bottom)
         }
      }
      local ++r
   }

   forvalues R = `row_F`p''/`row_LS`p''   {        //  right-align "Intercept" / "Total" and beyond
      if `R' >= `row_RA'  {
         putdocx table `tabname'(`R',1), halign(right)
      }
   }  
}


*  note:  row-spanning titles are below, after: insertion of columns and filling of columns
*                                        OR     insertion of rows and filling of rows
*                                       AND     deletion of columns



*  Guide to rows and columns  (reprise)
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel



**#  column widths:  apply
*  width of columns

if "`est_star'"=="" & `"`est_se2'"'==""  {
   forvalues c = 1/`col_L'   {
      putdocx table `tabname'(.,`c'), width(`colwidth`c'')
   }
}



*  ***************************
*
*  ****  EST_ INSERTIONS  ****
*
*  ***************************

**#  est_star/est_se "beside":  add columns
*  est_star or est_se "beside":  insert columns, set width

if "`est_star'"~="" | `"`est_se2'"'~=""     {
   local c = `col_DF'
   forvalues CC = 1/`n_colD'                {
      putdocx table `tabname'(.,`c'), addcols(1, after)          
      local c = `c' + 2
   }
   forvalues c = 1/`col_L'                  {
      putdocx table `tabname'(.,`c'), width(`colwidth`c'') border(all,nil) 
   }
}



**#  est_star
*  setting the asterisks in column to right of coefficients 

if "`est_star'" ~= ""                  {
   tempvar AST
   qui gen `AST' = .
   forvalues p = 1/`n_p'               {
      local r = `row_F`p''
      forvalues RR = 1/`n_rowD`p''     {
         local c = `col_DF' + 1
         local k = cond("`ADD_SIDE'"=="left",1 + `n_colM',1)
         forvalues CC = 1/`n_colD'     {
            qui replace `AST' = xX_PVX`p'[`RR',`CC']
            sum `AST', meanonly
            if "`r(mean)'" == "-99"    {
               putdocx table `tabname'(`r',`c') = (" "),       ///
                       font(`font', `a_fsize')  halign(left)  valign(center)
            }
            if "`r(mean)'" == "1"      {
               putdocx table `tabname'(`r',`c') = ("*"),       ///
                       font(`font', `a_fsize')  halign(left)  valign(center)
            }
            if "`r(mean)'" == "2"      {
               putdocx table `tabname'(`r',`c') = ("**"),     ///
                       font(`font', `a_fsize')  halign(left)  valign(center)
            }
            if "`r(mean)'" == "3"      {
               putdocx table `tabname'(`r',`c') = ("***"),    ///
                       font(`font', `a_fsize')  halign(left)  valign(center)
            }
            if "`est_no`p'`k''"=="no"  {
               putdocx table `tabname'(`r',`c') = (" "),  halign(left)  valign(center)
            }
            if "`est_se1'" ~= ""       {
               putdocx table `tabname'(`r',`c'), halign(left) valign(bottom)
            }
            local c = `c' + 2
            local ++k
         }
         local ++r
      }
   }
   capture drop `AST'
}



**#  se, z, p:  beside
*  standard errors or z_statistics or p-values in column to right of coefficients:  add values, format 
*  adjust vertical alignment to center (to achieve visual alignment despite different font sizes)

local SPACES_BE ""
local SPACES_BE = cond("`PAREN2'"=="no" & "`beside_spaces'"==""," ","`SPACES_BE'")
if "`beside_spaces'" ~= ""                  {
   forvalues j = 1/`beside_spaces'          {
      local SPACES_BE " `SPACES_BE'"
   }
}

if `"`est_se2'"'~="" & "`STPC2'"~="ci"      {
   tempvar xX_STPC
   qui gen `xX_STPC' = .
   forvalues p = 1/`n_p'                    {
      local r = `row_F`p''
      forvalues R = 1/`n_rowD`p''           {
         local c = `col_DF' + 1
         local CX = 1
         local k = cond("`ADD_SIDE'"=="left",1 + `n_colM',1)
         local fs = `col_DF' - 1
         local fe = `fs' + (`n_colD' - 1)
         forvalues C = `fs'/`fe'            {
            local b = `c' - 1
            qui replace `xX_STPC' = xX_STPC2`p'[`R',`CX']
            sum `xX_STPC', meanonly
            if "`r(mean)'" ~= ""            {
               local stpc : display ``STPC2'form`p'`R'`C'' `r(mean)'
               local stpc = strtrim("`stpc'")
               if "`PAREN2'" == "no"        {
                  putdocx table `tabname'(`r',`c') = ("`SPACES_BE'`stpc'"),     ///
                          `FORMAT2'  font(`font', `se_fsize')  halign(left)  valign(center)
               }
               if "`PAREN2'" == "paren"     {
                  putdocx table `tabname'(`r',`c') = ("`SPACES_BE'(`stpc')"),   ///
                          `FORMAT2'  font(`font', `se_fsize')  halign(left)  valign(center)
               }
               if "`PAREN2'" == "bracket"   {
                  putdocx table `tabname'(`r',`c') = ("`SPACES_BE'[`stpc']"),   ///
                          `FORMAT2'  font(`font', `se_fsize')  halign(left)  valign(center)
               }
               if "`est_no`p'`k''"=="no"      {
                  putdocx table `tabname'(`r',`c') = (" "),  halign(left)  valign(center)
               }
               putdocx table `tabname'(`r',`b'), valign(center)
            }
            local c = `c' + 2
            local ++CX
            local ++k
         }
         putdocx table `tabname'(`r',1), valign(center)
         local ++r
      }
   }
   if "`beside_lab'" ~= ""                  {
      local CF = `col_DF' + 1
      forvalues c = `CF'(2)`col_DL'         {
         putdocx table `tabname'(`row_C',`c') = ("`SPACES_BE'"),     ///
                 font(`font', `se_fsize')
         putdocx table `tabname'(`row_C',`c') = ("`beside_lab'"),     ///
                 `beside_font'  font(`font', `se_fsize')  append
         putdocx table `tabname'(`row_C',`c'), halign(left) valign(bottom)
      }
   }
   capture drop `xX_STPC'
}



**#  ci:  beside
*  confidence intervals in column to right of coefficients:  add values, format 
*  three indexings:  location in ci matrix [R,CX,CZ]; decimals local macro [R,C]; 
*                    location in table [r,c] 
*  adjust vertical alignment to center (for visual alignment despite different font sizes)

if `"`est_se2'"'~="" & "`STPC2'"=="ci"      {
   local n_colCI = 2*`n_colD'
   tempvar xX_STPC_L xX_STPC_U
   qui gen `xX_STPC_L' = .
   qui gen `xX_STPC_U' = .
   forvalues p = 1/`n_p'                    {
      local r = `row_F`p''
      forvalues R = 1/`n_rowD`p''           {
         local c = `col_DF' + 1
         local CX = 1
         local k = cond("`ADD_SIDE'"=="left",1 + `n_colM',1)
         local fs = `col_DF' - 1
         local fe = `fs' + (`n_colD' - 1)
         forvalues C = `fs'/`fe'            {
            local b = `c' - 1
            local CZ = `CX' + 1
            qui replace `xX_STPC_L' = xX_STPC2`p'[`R',`CX']
            qui replace `xX_STPC_U' = xX_STPC2`p'[`R',`CZ']
            sum `xX_STPC_L', meanonly
            if "`r(mean)'" ~= ""            {
               local stpc_l : display ``STPC2'form`p'`R'`C'' `r(mean)'
               local stpc_l = strtrim("`stpc_l'")
               sum `xX_STPC_U', meanonly
               local stpc_u : display ``STPC2'form`p'`R'`C'' `r(mean)'
               local stpc_u = strtrim("`stpc_u'")
               if "`PAREN2'" == "no"        {
                  if "`CI_SEP'" == "comma"  {
                     putdocx table `tabname'(`r',`c') = ("`SPACES_BE'`stpc_l', `stpc_u'"),      ///
                             `FORMAT2'  font(`font', `ci_fsize')  halign(left)  valign(center)
                  }
                  if "`CI_SEP'" == "dash"   {
                     putdocx table `tabname'(`r',`c') = ("`SPACES_BE'`stpc_l' - `stpc_u'"),     ///
                             `FORMAT2'  font(`font', `ci_fsize')  halign(left)  valign(center)
                  }
               }
               if "`PAREN2'" == "paren"     {
                  if "`CI_SEP'" == "comma"  {
                     putdocx table `tabname'(`r',`c') = ("`SPACES_BE'(`stpc_l', `stpc_u')"),     ///
                             `FORMAT2'  font(`font', `ci_fsize')  halign(left)  valign(center)
                  }
                  if "`CI_SEP'" == "dash"   {
                     putdocx table `tabname'(`r',`c') = ("`SPACES_BE'(`stpc_l' - `stpc_u')"),    ///
                             `FORMAT2'  font(`font', `ci_fsize')  halign(left)  valign(center)
                  }
               }
               if "`PAREN2'" == "bracket"   {
                  if "`CI_SEP'" == "comma"  {
                     putdocx table `tabname'(`r',`c') = ("`SPACES_BE'[`stpc_l', `stpc_u']"),     ///
                             `FORMAT2'  font(`font', `ci_fsize')  halign(left)  valign(center)
                  }
                  if "`CI_SEP'" == "dash"   {
                     putdocx table `tabname'(`r',`c') = ("`SPACES_BE'[`stpc_l' - `stpc_u']"),    ///
                             `FORMAT2'  font(`font', `ci_fsize')  halign(left)  valign(center)
                  }
               }
               if "`est_no`p'`k''"=="no"      {
                  putdocx table `tabname'(`r',`c') = (" "),  halign(left)  valign(center)
               }
               putdocx table `tabname'(`r',`b'), valign(center)
            }
            local c = `c' + 2
            local CX = `CX' + 2
            local ++k
         }
         putdocx table `tabname'(`r',1), valign(center)
         local ++r
      }
   }
   if "`beside_lab'" ~= ""                  {
      local CF = `col_DF' + 1
      forvalues c = `CF'(2)`col_DL'         {
         putdocx table `tabname'(`row_C',`c') = ("`SPACES_BE'`beside_lab'"),    ///
                 `beside_font' font(`font', `se_fsize')
         putdocx table `tabname'(`row_C',`c'), halign(left) valign(bottom)
      }
   }
   capture drop `xX_STPC_L' `xX_STPC_U'
}



**#  se, z, p, ci:  below
*  standard errors or z_statistics or p-values in row below coefficients:  add rows, add values, format
*  OR
*  confidence interval in row below coefficients:  add rows, add values, format
*     with three indexings:  location in ci matrix [R,C,CX]; decimals local macro [R,C]; 
*                            location in table [r,c] 
*  est_no cells are set to " "

if "`est_se1'" ~= ""        {

   forvalues p = 1/`n_p'    {
      local r = `row_F`p''
      local n_extra = 0
      forvalues R = `row_F`p''/`row_L`p''  {
         putdocx table `tabname'(`r',.), addrows(1, after) 
         local rx = `r' + 1
         putdocx table `tabname'(`rx',.), height(`bf142'pt, exact)
         local r = `r' + 2
         local ++n_extra
      }
      local row_L`p'     = `row_L`p''   + `n_extra'
      local row_LS`p'    = `row_LS`p''  + `n_extra'
      local row_LSE`p'   = `row_LSE`p'' + `n_extra'
      local q = `p' + 1
      if `p' < `n_p'    {
         local row_F`q'   = `row_F`q''   + `n_extra'
         local row_L`q'   = `row_L`q''   + `n_extra'
         local row_LS`q'  = `row_LS`q''  + `n_extra'
      }
      local row_L   = `row_L'   + `n_extra'
      local row_LS  = `row_LS'  + `n_extra' 
      local row_LSE = `row_LSE' + `n_extra'

      if "`STPC1'" ~= "ci"                       {
         tempvar xX_STPC
         qui gen `xX_STPC' = .
         local r = `row_F`p'' + 1
         forvalues R = 1/`n_rowD`p''             {
            local c = `col_DF'
            local CX = 1
            local k = cond("`ADD_SIDE'"=="left",1 + `n_colM',1)
            local fs = `col_DF' - 1
            local fe = `fs' + (`n_colD' - 1)
            local empty "yes"
            forvalues C = `fs'/`fe'              {
               qui replace `xX_STPC' = xX_STPC1`p'[`R',`CX']
               sum `xX_STPC', meanonly
               if "`r(mean)'" ~= ""              {
                  local empty "no"
                  local stpc : display ``STPC1'form`p'`R'`C'' `r(mean)'
                  local stpc = strtrim("`stpc'")
                  if "`PAREN1'" == "no"          {
                     putdocx table `tabname'(`r',`c') = ("`stpc'"),          ///
                             `FORMAT1'  font(`font', `se_fsize')  halign(right)  valign(top)
                  }
                  if "`PAREN1'" == "paren"       {
                     putdocx table `tabname'(`r',`c') = ("(`stpc')"),        ///
                             `FORMAT1'  font(`font', `se_fsize')  halign(right)  valign(top)
                  }
                  if "`PAREN1'" == "bracket"     {
                     putdocx table `tabname'(`r',`c') = ("[`stpc']"),        ///
                             `FORMAT1'  font(`font', `se_fsize')  halign(right)  valign(top)
                  }
                  if "`est_no`p'`k''"=="no"      {
                     putdocx table `tabname'(`r',`c') = (" "),  halign(right)  valign(top)
                  }
               }
               if "`est_star'"=="" & `"`est_se2'"'==""  {
                  local ++c 
               }
               if "`est_star'"~="" | `"`est_se2'"'~=""  {
                  local c = `c' + 2
               }
               local ++CX
               local ++k
            }
            if "`empty'" == "yes"                {
               putdocx table `tabname'(`r',.), height(`bf067'pt, exact)
            }          
            local r = `r' + 2
         }
         capture drop `xX_STPC'
      } 

      if "`STPC1'" == "ci"                       {
         tempvar xX_STPC_L xX_STPC_U
         qui gen `xX_STPC_L' = .
         qui gen `xX_STPC_U' = .
         local r = `row_F`p'' + 1
         forvalues R = 1/`n_rowD`p''             {
            local c = `col_DF'
            local CX = 1
            local k = cond("`ADD_SIDE'"=="left",1 + `n_colM',1)
            local fs = `col_DF' - 1
            local fe = `fs' + (`n_colD' - 1)
            local empty "yes"
            forvalues C = `fs'/`fe'              {
               local CZ = `CX' + 1
               qui replace `xX_STPC_L' = xX_STPC1`p'[`R',`CX']
               qui replace `xX_STPC_U' = xX_STPC1`p'[`R',`CZ']
               sum `xX_STPC_L', meanonly
               if "`r(mean)'" ~= ""              {
                  local empty "no"
                  local stpc_l : display ``STPC1'form`p'`R'`C'' `r(mean)'
                  local stpc_l = strtrim("`stpc_l'")
                  sum `xX_STPC_U', meanonly
                  local stpc_u : display ``STPC1'form`p'`R'`C'' `r(mean)'
                  local stpc_u = strtrim("`stpc_u'")
                  if "`PAREN1'" == "no"          {
                     if "`CI_SEP'" == "comma"    {
                        putdocx table `tabname'(`r',`c') = ("`stpc_l', `stpc_u'"),     ///
                                `FORMAT1'  font(`font', `ci_fsize')  halign(right)  valign(top)
                     }
                     if "`CI_SEP'" == "dash"     {
                        putdocx table `tabname'(`r',`c') = ("`stpc_l' - `stpc_u'"),      ///
                                `FORMAT1'  font(`font', `ci_fsize')  halign(right)  valign(top)
                     }
                  }
                  if "`PAREN1'" == "paren"       {
                     if "`CI_SEP'" == "comma"    {
                        putdocx table `tabname'(`r',`c') = ("(`stpc_l', `stpc_u')"),     ///
                                `FORMAT1'  font(`font', `ci_fsize')  halign(right)  valign(top)
                     }
                     if "`CI_SEP'" == "dash"     {
                        putdocx table `tabname'(`r',`c') = ("(`stpc_l' - `stpc_u')"),    ///
                                `FORMAT1'  font(`font', `ci_fsize')  halign(right)  valign(top)
                     }
                  }
                  if "`PAREN1'" == "bracket"     {
                     if "`CI_SEP'" == "comma"    {
                        putdocx table `tabname'(`r',`c') = ("[`stpc_l', `stpc_u']"),     ///
                                `FORMAT1'  font(`font', `ci_fsize')  halign(right)  valign(top)
                     }
                     if "`CI_SEP'" == "dash"     {
                        putdocx table `tabname'(`r',`c') = ("[`stpc_l' - `stpc_u']"),    ///
                                `FORMAT1'  font(`font', `ci_fsize')  halign(right)  valign(top)
                     }
                  }
                  if "`est_no`p'`k''"=="no"     {
                     putdocx table `tabname'(`r',`c') = (" "),  halign(right)  valign(top)
                  }
               }
               local CX = `CX' + 2
               if "`est_star'"=="" & `"`est_se2'"'==""  {
                  local ++c
               }
               if "`est_star'"~="" | `"`est_se2'"'~=""  {
                  local c = `c' + 2
               }
               local ++k
            }
            if "`empty'" == "yes"                {
               putdocx table `tabname'(`r',.), height(`bf067'pt, exact)
            }  
            local r = `r' + 2
         }
         capture drop `xX_STPC_L' `xX_STPC_U'
      } 
   }
}



**#  firstX/lastX additional lines
*  *************************
*
*  ****  FIRSTX, LASTX  ****
*
*  *************************

*  linespaces:  add line between  (i)  first and next row ("firstX")
*                                 (ii) last and previous row ("lastX")

if "`firstX'" ~= ""        {
   forvalues p = 1/`n_p'   {
      local row_FX = cond("`est_se1'"~="",`row_F`p'' + 1,`row_F`p'')     
      putdocx table `tabname'(`row_FX',.), addrows(1, after)
      local row_F_1 = `row_FX' + 1      //  after first row:  additional row
      local FX = cond("`est_se'"~="","bf025","bf033")
      putdocx table `tabname'(`row_F_1',.), height(``FX''pt, exact)
      local ++row_L                     //  last data/coeff row
      local ++row_LS                    //  last data/coeff/stat row
      local ++row_LSE                   //  last data/coeff/stat/extra row
      local ++row_L`p'                  //  last data/coeff row:        panel-specific
      local ++row_LS`p'                 //  last data/coeff/stat row:   panel-specific 
      local Q = `p' + 1
      forvalues q = `Q'/`n_p'   {
         local ++row_F`q'               //  first data/coeff row, subsequent panels
         local ++row_L`q'               //  last data/coeff row, subsequent panels
         local ++row_LS`q'              //  last data/coeff/stat row, subsequent panels 
      }
   }
}
if "`lastX'" ~= ""         {
   forvalues p = 1/`n_p'   {
      local row_LX = cond("`est_se1'"~="",`row_L`p''-1,`row_L`p'')
      putdocx table `tabname'(`row_LX',.), addrows(1, before)
      local LX = cond("`est_se'"~="","bf025","bf033")
      putdocx table `tabname'(`row_LX',.), height(``LX''pt, exact)
      local ++row_L           //  last data/coeff row
      local ++row_LS          //  last data/coeff/stat row
      local ++row_LSE         //  last data/coeff/stat/extra row
      local ++row_L`p'        //  last data/coeff row:        panel-specific
      local ++row_LS`p'       //  last data/coeff/stat row:   panel-specific 
      local Q = `p' + 1
      forvalues q = `Q'/`n_p'   {
         local ++row_F`q'     //  first data/coeff row, subsequent panels
         local ++row_L`q'     //  last data/coeff row, subsequent panels
         local ++row_LS`q'    //  last data/coeff/stat row, subsequent panels 
      }
   }
}
 


*  Guide to rows and columns  (reprise)
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel


**#  est_stat rows
*  ***************************
*
*  ****  STATISTICS ROWS  ****
*
*  ***************************

*  if there are statistics:  format data cells (include right align row titles, vertical center align)
*  linespace:  add one before first stat row in each panel (unless slim requested)

if "`est_stat1'"~=""       {
   forvalues p = 1/`n_p'   {
      local row_FS`p' = `row_L`p'' + 1
      local k = `row_FS`p''
      forvalues c = 1/`n_rowS`p''  {
         putdocx table `tabname'(`k',.), nformat(%8.`decS`p'`c''fc) halign(right) valign(center)
         putdocx table `tabname'(`k',.),     ///
                 `stats_format`p'`c'' font(`font', `st_fsize') height(`bf108'pt, exact)
         putdocx table `tabname'(`k',1), halign(right) valign(center)
         local ++k
      }
      if "`slim'" == ""           {
         putdocx table `tabname'(`row_FS`p'',.), addrows(1, before)           //  before first stat row:  add row
         local HTS = cond(`n_rowD`p''>=6 | "`lastX'"~="","bf075","bf067")       //  height = bf075 or bf067
         local HTS = cond("`extra1'"~="" | "`extra`p'1'"~="","bf075","`HTS'")
         local HTS = cond("`est_se1'"~="" & "`extra_place'"=="","bf058","`HTS'")
         local HTS = cond("`est_se1'"~="" & `n_rowD`p''<6 & "`extra_place'"=="","bf050","`HTS'")
         putdocx table `tabname'(`row_FS`p'',.), height(``HTS''pt, exact)
         local ++row_L             //  last data/coeff row
         local ++row_LS            //  last data/coeff/stat row
         local ++row_LSE           //  last data/coeff/stat/extra row
         local ++row_LS`p'         //  last data/coeff/stat row: panel `p'
         local q = `p' + 1
         forvalues PP = `q'/`n_p'   {
            local ++row_F`PP'      //  first data/coeff row, subsequent panels
            local ++row_L`PP'      //  last data/coeff row, subsequent panels
            local ++row_LS`PP'     //  last data/coeff/stat row, subsequent panels
         }
      }
   }
}  



**#  extra information rows
*  **********************************
*
*  ****  EXTRA INFORMATION ROWS  ****
*
*  **********************************

*  multiple panels, one set extra information rows beneath all panels
*  linespace:  add one after last data/stat row (unless slim requested) 

if "`extra1'"~="" & `n_p'>1      {
   local n_extra = 0
   forvalues x = 1/9   {
      local ext_format`x' ""
      if "`extra`x''" ~= ""      {
         local ++n_extra
         tokenize "`extra`x''", parse("!")
         local k  = 0
         local EX = 0
         while "`1'" ~= ""       {
            local ex = strtrim("`1'")
            if `k'==0            {
               local ex = subinstr(`"`ex'"',"italics","italic",.)
               local ex = subinstr(`"`ex'"',"underlined","underline",.)
               local font_type "bold italic underline"
               foreach f of local font_type                {
                  local `f'_pos = strpos(`"`ex'"',"`f'")
                  if "``f'_pos'"~="" & "``f'_pos'"~="0"    {
                     local ext_format`x' "`ext_format`x'' `f'"
                  }
               }
               if "`ext_format`x''" ~= ""                  {
                  mac shift 2
               }
            }
            if "`1'" == "!"      {
               if `k' == 0       { 
                  local ++k
                  local ex`x'_`k' " "
               }
               local ++EX 
               if `EX' >= 2      {
                  local ++k
                  local ex`x'_`k' " "
               }
            }
            if "`1'"~="!"        {
               local EX = 0
               local ++k
               local ex`x'_`k' "`1'"
            }
            mac shift
         }
      } 
   }
   if `k' > `n_colTX'            {
      noi di _n(2) _col(3) in y  `"ERROR:  too many elements (columns) in one or more extra rows"'
      noi di _n(1) " "
      exit
   }
   if "`slim'" == ""             {
      putdocx table `tabname'(`row_LS',.), addrows(1, after)                        //  before first extra row:  add row
      local row_LS_1  = `row_LS' + 1
      local HTEX = cond("`est_stat`n_p''"~="" | `n_rowD`n_p''>=6,"bf083","bf075")   //  height = bf083 or bf075
      local HTEX = cond("`est_stat`n_p''"=="" & (`n_rowD`n_p''<6 | "`est_se1'"~=""),"bf067","`HTEX'")
      putdocx table `tabname'(`row_LS_1',.), height(``HTEX''pt, exact)  
      local row_LSE = `row_LSE' + 1
   }
   local row_LS_1 = cond("`slim'"~="",`row_LS',`row_LS_1')
   putdocx table `tabname'(`row_LS_1',.), addrows(`n_extra', after)
   forvalues r = 1/`n_extra'                         {
      local extra_empty "yes"
      local R = `row_LS_1' + `r'
      if "`est_star'"=="" & `"`est_se2'"'==""        {
         forvalues c = 1/`n_colTX'                   {
            local C = `c'
            if "`ex`r'_`c''"~=""                     {
               putdocx table `tabname'(`R',`C') = ("`ex`r'_`c''"),           ///
                       `ext_format`r''  font(`font', `ex_fsize')  halign(right)
               if "`ex`p'`r'_`c''" ~= " "            {
                  local extra_empty "no" 
               }
            }
            if "`ex`r'_`c''" == " "                  {
               putdocx table `tabname'(`R',`C') = (" "),                     ///
                       font(`font', `ex_fsize')  halign(right)
            }
            putdocx table `tabname'(`R',`C'), halign(right) 
         }
      }
      if "`est_star'"~="" | `"`est_se2'"'~=""        {
         local k = 1
         local m = 1
         forvalues c = 1/`n_colTX'                   {
            if `c' <= `col_DF'                       {
               local C = `c'
               if "`ex`r'_`c''"~=""                  {
                  putdocx table `tabname'(`R',`C') = ("`ex`r'_`c''"),        ///
                          `ext_format`r''  font(`font', `ex_fsize')  halign(right)
                  if "`ex`p'`r'_`c''"~=" "           {
                     local extra_empty "no" 
                  }
               }
               if "`ex`r'_`c''" == " "               {
                  putdocx table `tabname'(`R',`C') = (" "),                  ///
                          font(`font', `ex_fsize')   halign(right)
               } 
            }
            if `c'>`col_DF' & `c'<=(`col_DF' + (`n_colD' - 1))    {
               local C = `col_DF' + (2*`k')
               if "`ex`r'_`c''"~=""                  {
                  putdocx table `tabname'(`R',`C') = ("`ex`r'_`c''"),        ///
                          `ext_format`r''  font(`font', `ex_fsize')  halign(right)
                  if "`ex`p'`r'_`c''"~=" "           {
                     local extra_empty "no" 
                  }
               }
               if "`ex`r'_`c''" == " "               {
                  putdocx table `tabname'(`R',`C') = (" "),                  ///
                          font(`font', `ex_fsize')   halign(right)
               }
               local ++k
            }
            if `c' > (`col_DF' + (`n_colD' - 1))     {
               local C = `col_DL' + `m'
               if "`ex`r'_`c''"~=""                  {
                  putdocx table `tabname'(`R',`C') = ("`ex`r'_`c''"),        ///
                          `ext_format`r''  font(`font', `ex_fsize')  halign(right)
                  if "`ex`p'`r'_`c''"~=" "           {
                     local extra_empty "no" 
                  }
               }
               if "`ex`r'_`c''" == " "               {
                  putdocx table `tabname'(`R',`C') = (" "),                  ///
                          font(`font', `ex_fsize')   halign(right)
               }
               local ++m
            }
         }
      }
      putdocx table `tabname'(`R',.), height(`bf108'pt, exact)
      if "`extra_empty'"=="yes"                      {
         local HTEX = cond(`n_rowD`n_p''<=10,"bf033","bf042")
         putdocx table `tabname'(`R',.), height(``HTEX''pt, exact)
      }
   }
   local row_LSE  = `row_LSE'  + `n_extra'     //  last data/coeff/stat/extra row 
}  



*  per panel, one set extra information rows
*  linespace:  add one after last data/stat row (unless slim requested) 

if ("`extra1'"~="" & `n_p'==1) |                                             ///
   ("`extra11'"~="" | "`extra21'"~="" | "`extra31'"~="" | "`extra41'"~="" |  ///
    "`extra51'"~="" | "`extra61'"~="" | "`extra71'"~="")      {
   if "`extra1'"~="" & `n_p'==1        {
      forvalues x = 1/9                {
         local extra1`x' = "`extra`x''"
      }
   }
   forvalues p = 1/`n_p'               {
      if "`extra`p'1'" ~= ""           {
         local n_extra = 0
         forvalues x = 1/9  {
            if "`extra`p'`x''" ~= ""   {
               local ++n_extra
               tokenize "`extra`p'`x''", parse("!")
               local k  = 0
               local EX = 0
               while "`1'" ~= ""       {
                  local ex = strtrim("`1'")
                  if `k'==0            {
                     local ex = subinstr(`"`ex'"',"italics","italic",.)
                     local ex = subinstr(`"`ex'"',"underlined","underline",.)
                     local font_type "bold italic underline"
                     foreach f of local font_type                {
                        local `f'_pos = strpos(`"`ex'"',"`f'")
                        if "``f'_pos'"~="" & "``f'_pos'"~="0"    {
                           local ext_format`p'`x' "`ext_format`p'`x'' `f'"
                        }
                     }
                     if "`ext_format`p'`x''" ~= ""               {
                        mac shift 2
                     }
                  }
                  if "`1'" == "!"      {
                     if `k'==0         {
                        local ++k
                        local ex`p'`x'_`k' " "
                     }
                     local ++EX 
                     if `EX' >= 2      {
                        local ++k
                        local ex`p'`x'_`k' " "
                     }
                  }
                  if "`1'" ~= "!"      { 
                     local EX = 0
                     local ++k
                     local ex`p'`x'_`k' "`1'"
                  }
                  mac shift
               }
            }
         }
         if `k' > `n_colTX'            {
            noi di _n(2) _col(3) in y  `"ERROR:  too many elements in one or more extra rows"'
            noi di _n(1) " "
            exit
         }
         local EXX = cond("`extra_place'"=="","LS","L")
         local row_EXTRA_1 = cond("`slim'"=="",`row_`EXX'`p'' + 1,`row_`EXX'`p'')
         if "`slim'" == ""                              {
            putdocx table `tabname'(`row_`EXX'`p'',.), addrows(1, after)           //  before first extra row:  add row
            local HTEX = cond(("`est_stat`p''"=="" | "`extra_place'"~="") &  ///
                              `n_rowD`p''>=6 ,"bf075","bf067")                     //  height = bf075 or bf067
            local HTEX = cond(("`est_stat`p''"=="" | "`extra_place'"~="") &  ///
                              `n_rowD`p''<6 ,"bf067","`HTEX'")    
            local HTEX = cond("`est_se1'"~="" &                              ///
                              ("`est_stat`p''"=="" | "`extra_place'"~=""),"bf058","`HTEX'")
            local HTEX = cond("`est_se1'"~="" &  `n_rowD`p''<6 &             ///
                              ("`est_stat`p''"=="" | "`extra_place'"~=""),"bf050","`HTEX'")
            putdocx table `tabname'(`row_EXTRA_1',.), height(``HTEX''pt, exact)
         }
         putdocx table `tabname'(`row_EXTRA_1',.), addrows(`n_extra', after)
         forvalues r = 1/`n_extra'                      {
            local extra_empty "yes"
            local R = `row_EXTRA_1' + `r'
            if "`est_star'"=="" & `"`est_se2'"'==""     {
               forvalues c = 1/`n_colTX'                {
                  local C = `c'
                  if "`ex`p'`r'_`c''"~=""               {
                     putdocx table `tabname'(`R',`C') = ("`ex`p'`r'_`c''"),     ///
                             `ext_format`p'`r''  font(`font', `ex_fsize')  halign(right)
                     local extra_empty = cond("`ex`p'`r'_`c''"~=" ","no","`extra_empty'")
                  }
                  if "`ex`p'`r'_`c''" == " "            {
                     putdocx table `tabname'(`R',`C') = (" "),                  ///
                             font(`font', `ex_fsize')  halign(right)
                  }
               }
            }
            if "`est_star'"~="" | `"`est_se2'"'~=""     {
               local k = 1
               local m = 1
               forvalues c = 1/`n_colTX'                {
                  if `c' <= `col_DF'                    {
                     local C = `c'
                     if "`ex`p'`r'_`c''"~=""            {
                        putdocx table `tabname'(`R',`C') = ("`ex`p'`r'_`c''"),  ///
                                `ext_format`p'`r''  font(`font', `ex_fsize')  halign(right)
                        local extra_empty = cond("`ex`p'`r'_`c''"~=" ","no","`extra_empty'")
                     }
                     if "`ex`p'`r'_`c''" == " "         {
                        putdocx table `tabname'(`R',`C') = (" "),               ///
                                font(`font', `ex_fsize')  halign(right)
                     } 
                  }
                  if `c'>`col_DF' & `c'<=(`col_DF' + (`n_colD' - 1))    {
                     local C = `col_DF' + (2*`k')
                     if "`ex`p'`r'_`c''"~=""            {
                        putdocx table `tabname'(`R',`C') = ("`ex`p'`r'_`c''"),  ///
                                `ext_format`p'`r''  font(`font', `ex_fsize')  halign(right)
                        local extra_empty = cond("`ex`p'`r'_`c''"~=" ","no","`extra_empty'")
                     }
                     if "`ex`p'`r'_`c''" == " "         {
                        putdocx table `tabname'(`R',`C') = (" "),               ///
                                font(`font', `ex_fsize')  halign(right)
                     }
                     local ++k
                  }
                  if `c' > (`col_DF' + (`n_colD' - 1))  {
                     local C = `col_DL' + `m'
                     if "`ex`p'`r'_`c''"~=""            {
                        putdocx table `tabname'(`R',`C') = ("`ex`p'`r'_`c''"),  ///
                                `ext_format`p'`r''  font(`font', `ex_fsize')  halign(right)
                        local extra_empty = cond("`ex`p'`r'_`c''"~=" ","no","`extra_empty'")
                     }
                     if "`ex`p'`r'_`c''" == " "         {
                        putdocx table `tabname'(`R',`C') = (" "),               ///
                                font(`font', `ex_fsize')  halign(right)
                     }
                     local ++m
                  }
               }
            }
            putdocx table `tabname'(`R',.), font(`font', `ex_fsize') height(`bf108'pt, exact)
            if "`extra_empty'"=="yes"   {
               local HTEX = cond(`n_rowD`p''<=10,"bf033","bf042")
               putdocx table `tabname'(`R',.), font(`font', `ex_fsize') height(``HTEX''pt, exact)
            }
         }
         local n_ext   = cond("`slim'"~="",`n_extra',`n_extra' + 1)
         local row_LS  = `row_LS'   + `n_ext'           //  last data/coeff/stat row
         local row_LSE = `row_LSE'  + `n_ext'           //  last data/coeff/stat/extra row
         local q = `p' + 1
         forvalues PP = `q'/`n_p'   {
            local row_F`PP'  = `row_F`PP''  + `n_ext'   //  first data/coeff row, subsequent panels
            local row_L`PP'  = `row_L`PP''  + `n_ext'   //  last data/coeff row, subsequent panels
            local row_LS`PP' = `row_LS`PP'' + `n_ext'   //  last data/coeff/stat row, subsequent panels
         }
      }
   }
} 



**#  column deletion (est_no)
*  ***************************
*
*  ****  COLUMN DELETION  ****
*
*  ***************************

*  Guide to rows and columns  (reprise)
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel


*  deleting est_star and est_se columns    (must precede panel titles, notes, column-spanning titles)
*
*  1.  define starting and ending columns, prior to column deletion
*      (this is defined for all columns, whether or not est_star / beside apply)
*      (defined in terms of data columns, i.e. excluding row-title column)

local DB   "/"
local PLUS ""
if "`est_star'"~="" | `"`est_se2'"'~=""     {
   local DB   "(2)"
   local PLUS "+ 1"
}

local k = 1
if `n_colE'==0 & `n_colM'==0                {   //  neither excel or add
   forvalues c = `col_DF'`DB'`col_DL'       {
      local start`k' = `c'
      local end`k' = `c' `PLUS'
      local ++k
   }
   local lastD = `k' - 1
}

if `n_colE'>0  &  `n_colM'==0               {   //  excel but no add
   if "`EXC_SIDE'"=="left"                  {
      forvalues c = `col_EF'/`col_EL'       {
         local start`k' = `c' 
         local end`k' = `c'
         local ++k
      }
      forvalues c = `col_DF'`DB'`col_DL'    {
         local start`k' = `c'
         local end`k' = `c' `PLUS'
         local ++k
      }
      local lastD = `k' - 1
   }
   if "`EXC_SIDE'"=="right"                 {
      forvalues c = `col_DF'`DB'`col_DL'    {
         local start`k' = `c'
         local end`k' = `c' `PLUS'
         local ++k
      }
      local lastD = `k' - 1
      forvalues c = `col_EF'/`col_EL'       {
         local start`k' = `c'
         local end`k' = `c'
         local ++k
      }
   }
}

if `n_colE'==0  &  `n_colM'>0               {   //  add but no excel
   if "`ADD_SIDE'"=="left"                  {
      forvalues c = `col_MF'/`col_ML'       {
         local start`k' = `c'
         local end`k' = `c'
         local ++k
      }
      forvalues c = `col_DF'`DB'`col_DL'    {
         local start`k' = `c'
         local end`k' = `c' `PLUS'
         local ++k
      }
      local lastD = `k' - 1
   }
   if "`ADD_SIDE'"=="right"                 {
      forvalues c = `col_DF'`DB'`col_DL'    {
         local start`k' = `c'
         local end`k' = `c' `PLUS'
         local ++k
      }
      local lastD = `k' - 1
      forvalues c = `col_MF'/`col_ML'       {
         local start`k' = `c'
         local end`k' = `c'
         local ++k
      }
   }
}

if `n_colE'>0  &  `n_colM'>0                {   //  both excel and add
   if "`EXC_SIDE'"=="left"                  {
      forvalues c = `col_EF'/`col_EL'       {
         local start`k' = `c'
         local end`k' = `c'
         local ++k
      }
      if "`ADD_SIDE'"=="left"               {
         forvalues c = `col_MF'/`col_ML'    {
            local start`k' = `c'
            local end`k' = `c'
            local ++k
         }
         forvalues c = `col_DF'`DB'`col_DL' {
            local start`k' = `c'
            local end`k' = `c' `PLUS'
            local ++k
         }
         local lastD = `k' - 1
      }
      if "`ADD_SIDE'"=="right"              {
         forvalues c = `col_DF'`DB'`col_DL' {
            local start`k' = `c'
            local end`k' = `c' `PLUS'
            local ++k
         }
         local lastD = `k' - 1
         forvalues c = `col_MF'/`col_ML'    {
            local start`k' = `c'
            local end`k' = `c'
            local ++k
         }
      }
   }
   if "`EXC_SIDE'"=="right"                 {
      if "`ADD_SIDE'"=="left"               {
         forvalues c = `col_MF'/`col_ML'    {
            local start`k' = `c'
            local end`k' = `c'
            local ++k
         }
         forvalues c = `col_DF'`DB'`col_DL' {
            local start`k' = `c'
            local end`k' = `c' `PLUS'
            local ++k
         }
         local lastD = `k' - 1
      }
      if "`ADD_SIDE'"=="right"              {
         forvalues c = `col_DF'`DB'`col_DL' {
            local start`k' = `c'
            local end`k' = `c' `PLUS'
            local ++k
         }
         local lastD = `k' - 1
         forvalues c = `col_MF'/`col_ML'    {
            local start`k' = `c'
            local end`k' = `c'
            local ++k
         }
      }
      forvalues c = `col_EF'/`col_EL'       {
         local start`k' = `c'
         local end`k' = `c'
         local ++k
      }
   }
}



*  2.  column deletion
*      

if "`est_star'"~="" | `"`est_se2'"'~=""    {

   local highK = `k' - 1
   if "`EST_NO'" == "yes"                  {
      forvalues k = `lastD'(-1)1           {
         local all_no`k' = "yes"
         forvalues p = 1/`n_p'             {
            local all_no`k' = cond("`est_no`p'`k''"~="no","no","`all_no`k''")
         }
      }
      local k = `lastD'
      forvalues c = `col_DL'(-2)`col_DF'   {      
         if "`all_no`k''" == "yes"         {
            putdocx table `tabname'(.,`c'), drop
            local end`k' = `end`k'' - 1
            local K = `k' + 1        
            forvalues m = `K'/`highK'      { 
               local start`m' = `start`m'' - 1
               local end`m'   = `end`m'' - 1
            }
         }
         local k = `k' - 1
      }
   }

}




**#  insert blank columns
*  ****************************************
*
*  ****  INSERTION OF BLANK COLUMN(S)  ****
*
*  ****************************************

if "`add_cols'" ~= ""  {
   forvalues a = `N_ADDCOLS'(-1)1    {
      putdocx table `tabname'(.,`start`ac_start`a'''), addcols(1, before)
      putdocx table `tabname'(.,`start`ac_start`a'''), width(`ac_width`a'') border(all,nil)
      local ++col_L 
      local ++n_colTX 
      local COL = `ac_start`a''
      forvalues p = `COL'/`n_colT'   {
         local ++start`p' 
         local ++end`p'   
      }
   }
}

**#  bottom of table:  add rows
*  linespace:  add one between last data/coeff/stat/extra row and bottom line
*  horizontal line:  below last data/coeff/stat/extra
*  linespace:  add one between bottom line and notes, if there are notes

if "`slim'" ~= ""                      {
   putdocx table `tabname'(`row_LSE',.), border(bottom, `lineB')
}
if "`slim'" == ""                      {
   putdocx table `tabname'(`row_LSE',.), addrows(1, after)           //  after last data/coeff/stat/extra row:  add row
   local ++row_LSE  
   local HT1 = cond(`n_rowD'>=10,"bf042","bf033")                    //  default sizes = bf042,bf033
   local HT1 = cond("`lastX'"~="" & "`n_extra'"=="" & `n_rowS`n_p''==0,"bf042","`HT1'")
   local HT1 = cond("`est_stat`n_p''"~="" | "`extra`n_p'1'"~="","bf050","`HT1'")
   local HT1 = cond("`HT1'"=="bf050" & "`est_se1'"~="","bf058","`HT1'")
   putdocx table `tabname'(`row_LSE',.), height(``HT1''pt, exact) border(bottom, `lineB')
   if `"`note1'"' ~= ""                {
      putdocx table `tabname'(`row_LSE',.), addrows(1, after)          //  after bottom line:  add row if there are notes
      local ++row_LSE  
      local HT2 = cond(`n_rowD1'>6 | `n_p'>1,"bf083","bf075")          //  default sizes = bf083,bf075
      local HT2 = cond("`est_se1'"~="","bf092","`HT2'")
      local HT2 = cond("`n_extra'"~="" & "`extra_place'"=="","bf092","`HT2'")
      local HT2 = cond(`n_rowS`n_p''>0 & ("`extra_place'"~="" | "`n_extra'"==""),"bf092","`HT2'")  
      local HT2 = cond("`DOUBLEB'"=="yes","bf100","`HT2'")    
      putdocx table `tabname'(`row_LSE',.), height(``HT2''pt, exact)   //  row before notes
   }
}



******************************************************************************************
******************************************************************************************


*  Guide to rows and columns  (reprise)
*
*     n_rowD   number data rows (coefficients or matrix elements):        all panels - summed across
*     n_rowS   number statistics rows (N, r-squared, BIC, etc):           all panels - summed across
*
*     n_colD   number of data columns (equations or matrix elements), excluding means/matrices
*     n_colM   number of means/matrix columns
*     n_colE   number of excel columns
*     n_colT   number of data/means/matrix/excel columns
*     n_colTX  number of columns:  row title + data/means/matrix/excel columns
*
*     col_DF   first data column (accounting for row title column = 1)
*     col_DL   last data column (accounting for extra columns: row title, stars, se)
*     col_MF   first means/matrix column (accounting for row title column = 1)
*     col_ML   last means/matrix column (accounting for row title column = 1) 
*     col_EF   first excel column (accounting for row title column = 1)
*     col_EL   last excel column (accounting for row title column = 1) 
*     col_F    first data/means/matrix/excel column (accounting for row title column = 1)
*     col_L    last data/means/matrix/excel column (accounting for row title column = 1)
*
*     row_SP   column spanning title row
*     row_C    column title row
*
*     row_F    first data row                                       first row, first panel
*     row_L    last data/coeff row:                                 last row, last panel
*     row_LS   last data/coeff/stat row:                            after all panels
*     row_LSE  last data/coeff/stat/extra row:                      after all panels
*     row_N    first row of notes                                   after all panels
*
*     n_rowD#  number data rows (coefficients or matrix elements):  panel-specific
*     n_rowS#  number statistics rows (N, r-squared, BIC, etc):     panel-specific
*
*     row_F#   first data row:                                      panel-specific
*     row_L#   last data/coeff row:                                 panel-specific
*     row_LS#  last data/coeff/stat row:                            panel-specific
*
*     note:  panel-specific are absolute -- based on row_F, not renumbered panel-by-panel




**#  row-spanning titles
*  ********************************
*
*  ****  FINISHING TOUCHES, I  ****
*
*        row spanning titles
*
*  ********************************


*  row spanning titles (maximum fifteen if one panel, nine per panel if multiple panels)
*    (syntax assumes three values in each rst#, separated by comma or space and "asis" syntax)
*    (assumes within-panel numbering of rows)
*    (must occur after:  insertion of columns and filling of columns
*                    OR  insertion of rows and filling of rows)
*                   AND  deletion of columns (because rst span all columns ("colspan"))
*  

if `"`rst11'"' ~= "" |  `"`rst21'"' ~= "" |  `"`rst31'"' ~= "" |  `"`rst41'"' ~= "" |   ///
   `"`rst51'"' ~= "" |  `"`rst61'"' ~= "" |  `"`rst71'"' ~= ""     {

   forvalues p = 1/`n_p'                 {
      local max = cond(`p'==1,15,9)
      local RST_MAX = 0
      forvalues r = 1/`max'              {
         if `"`rst`p'`r''"' ~= ""        {
            local ++RST_MAX
            tokenize `"`rst`p'`r''"', parse(" ,")
            local k = 1
            while "`1'" ~= ""            {
               if "`1'"~=","             {
                  local RST`k' `"`1'"'
                  local ++k
               }
               mac shift
            }
            local lab_rst`r' "`RST1'"
            if "`est_se1'"==""           {
               local row_rst_first`p'`r' = `RST2' + (`row_F`p'' - 1) 
               local row_rst_last`p'`r'  = `row_rst_first`p'`r'' + (`RST3' - 1)
               local alignV "bottom"
            }
            if "`est_se1'"~=""           {
               local row_rst_first`p'`r' = `RST2' + (`RST2'-1) + (`row_F`p'' - 1) 
               local row_rst_last`p'`r'  = `row_rst_first`p'`r'' + ((`RST3'*2) - 1)
               local alignV "top"
            }
            local q = `r' - 1
            if `r'>1                     {
               if `row_rst_first`p'`r'' == (`row_rst_last`p'`q'') + 1    {
                  local row_rst_next`p'`q' "yes"
               }
            }
            if "`firstX'"~=""            {
               local ++row_rst_first`p'`r'
               local ++row_rst_last`p'`r'
            }
         }
      }
      local HT  = cond("`est_se1'"~="","bf133","bf117")    //  row-title row
      local HTX = cond("`est_se1'"~="","bf008","bf016")    //  empty rows before row-title block
      local HTZ = cond("`est_se1'"~="","bf008","bf012")    //  empty rows after row-title block of rows
      local ADD = 0
      forvalues r = 1/`RST_MAX'                                  {
         local extra = 0
         if "`row_rst_first`p'`r''" ~= ""                        {     //  insert row title 
            putdocx table `tabname'(`row_rst_first`p'`r'',.), addrows(1, before)
            putdocx table `tabname'(`row_rst_first`p'`r'',1), colspan(`col_L')
            putdocx table `tabname'(`row_rst_first`p'`r'',.), height(``HT''pt, exact) valign(`alignV')
            putdocx table `tabname'(`row_rst_first`p'`r'',1) = ("`SPACES_PT`p''"),     ///
               font(`font', `l_fsize') halign(left)
            putdocx table `tabname'(`row_rst_first`p'`r'',1) = ("`lab_rst`r''"),       ///
               font(`font', `l_fsize') `rst_format`p'' halign(left)  append
            local ++row_rst_last`p'`r'
            local ++ADD
            local ++extra
            if "`slim'"=="" & `row_rst_first`p'`r''~=`row_F`p''  {     //  insert empty row before row title
               putdocx table `tabname'(`row_rst_first`p'`r'',.), addrows(1, before)
               putdocx table `tabname'(`row_rst_first`p'`r'',.), height(``HTX''pt, exact) valign(`alignV')
               local ++row_rst_first`p'`r'
               local ++row_rst_last`p'`r'
               local ++ADD
               local ++extra
            }
            if "`slim'"=="" & "`row_rst_next`p'`r''"~="yes"      {     //  insert empty row after block of row-title rows
                if "`lastX'"=="" |   ///
                  ("`lastX'"~="" & (`row_rst_last`p'`r'' + 2)~=(`row_L`p'' + `extra'))   { 
                   putdocx table `tabname'(`row_rst_last`p'`r'',.), addrows(1, after)
                   local row_rst_LAST`p'`r' = `row_rst_last`p'`r'' + 1
                   putdocx table `tabname'(`row_rst_LAST`p'`r'',1), colspan(`col_L')
                   putdocx table `tabname'(`row_rst_LAST`p'`r'',.), height(``HTZ''pt, exact) valign(center)
                   local ++ADD
                   local ++extra
               }
            }
            if `r' < `RST_MAX'                                   {
               local s = `r' + 1
               local row_rst_first`p'`s' = `row_rst_first`p'`s'' + `ADD'
               local row_rst_last`p'`s'  = `row_rst_last`p'`s''  + `ADD'
            }
         }
         local row_L      = `row_L'   + `extra'      //  last data/coeff row
         local row_LS     = `row_LS'  + `extra'      //  last data/coeff/stat row
         local row_LSE    = `row_LSE' + `extra'      //  last data/coeff/stat/extra row
         local row_L`p'   = `row_L`p''  + `extra'    //  last data/coeff row, panel-specific
         local row_LS`p'  = `row_LS`p'' + `extra'    //  last data/coeff/stat row, panel-specific
      }
      local Q = `p' + 1
      forvalues q = `Q'/`n_p'      {
         local row_F`q'   = `row_F`q''  + `ADD'      //  first data/coeff row, subsequent panels
         local row_L`q'   = `row_L`q''  + `ADD'      //  last data/coeff row, subsequent panels 
         local row_LS`q'  = `row_LS`q'' + `ADD'      //  last data/coeff/stat row, subsequent panels
      }
   }

}



**#  panel separations:  rows, title
*  *********************************
*
*  ****  FINISHING TOUCHES, II  ****
*
*        panel separations:  space
*                            title
*
*  *********************************


forvalues p = 1/`n_p'        { 


*  1st panel:  if title:  insert row
*                         add title

   if `p' == 1               {
      if "`pt1'" ~= ""       {
         tokenize "`pt1'", parse("\")
         local X = 1
         if "`slim'"=="" & "`row_rst_first11'"~="1"    {
            putdocx table `tabname'(`row_F1',.), addrows(1,before) border(top, nil)
            if "`3'" == ""                             {
               putdocx table `tabname'(`row_F1',.), height(`bf033'pt, exact)
            }
            if "`3'" ~= ""                             {
               putdocx table `tabname'(`row_F1',.), height(`bf025'pt, exact)
            }
            local ++X
         }
         putdocx table `tabname'(`row_F1',.), addrows(1,before)
         putdocx table `tabname'(`row_F1',1), colspan(`col_L')
         if "`3'" == ""      {
            putdocx table `tabname'(`row_F1',.), height(`bf150'pt, exact)
            putdocx table `tabname'(`row_F1',1) = ("`1'"),                   ///
                    font(`font', `l_fsize') `pt_format`p'' `pt_underline`p'' ///
                    halign(`pt_just`p'') valign(center)   
         }
         if "`3'" ~= ""      {
            putdocx table `tabname'(`row_F1',.), height(`bf275'pt, exact)
            putdocx table `tabname'(`row_F1',1) = ("`1'"), append linebreak(1)  ///
                    font(`font', `l_fsize')  `pt_format`p''                     ///
                    halign(`pt_just`p'') valign(center)   
            putdocx table `tabname'(`row_F1',1) = ("`3'"),                      ///
                    font(`font', `l_fsize')  `pt_format`p'' `pt_underline`p''   ///
                    halign(`pt_just`p'') valign(center) append
         }
         local row_F   = `row_F'  + `X'                //  first data/coeff row
         local row_L   = `row_L'  + `X'                //  last data/coeff row
         local row_LS  = `row_LS' + `X'                //  last data/coeff/stat row
         local row_LSE = `row_LSE' + `X'               //  last data/coeff/stat/extra row
         forvalues PP = `p'/`n_p'    {
            local row_F`PP'   = `row_F`PP''   + `X'    //  first data/coeff row:     panel-specific
            local row_L`PP'   = `row_L`PP''   + `X'    //  last data/coeff row:      panel-specific
            local row_LS`PP'  = `row_LS`PP''  + `X'    //  last data/coeff/stat row: panel-specific
         }
      }
   }


   if `p' > 1                {

      if "`pspace'" ~= ""    {
         local pspace = subinstr("`pspace'","larger","large",.)
         local pspace = subinstr("`pspace'","smaller","small",.)
      }
      local pspace = cond("`pspace'"~="large" & "`pspace'"~="small","usual","`pspace'")

*  2+ panels:  set row heights

*  guide:   HTPT   row: panel title  (default=bf150, large=bf167)
*           HTB    row: preceding panel - break between panels
*           HTP    row: pline
  
      local HTPT = cond("`pspace'"=="large","bf167","bf150")       //  height of panel title row

      local q = `p' - 1

      if "`pline'" == ""                       {     //   PLINE = NO

*  guide:   HTB    row: preceding panel - break between panels
*           `2'    default
*           `4'    pt`p'=no
*           `4'    ct`p'==yes
*           `4'    lastX=yes, pt`p'=no AND ct`p'=no
*           `6'    lastX=yes, pt`p'=yes AND ct`p'=no
*           `6'    lastX=no, est_se "below" AND pt`p'=no AND ct`p'=no
*           `7'    lastX=no, est_se "below" AND pt`p'=yes AND ct`p'=no
*           `3'    est_stat=yes OR extra=yes, pt`p'=no AND ct`p'=no (lastX irrelevant)
*           `5'    est_stat=yes OR extra=yes, pt`p'=yes AND ct`p'=no (lastX irrelevant)

#d ;
         local HT "usual  bf092 bf159 bf125 bf108 bf100 bf083
                   large  bf117 bf167 bf150 bf133 bf125 bf117
                   small  bf067 bf083 bf083 bf058 bf058 bf050";
#d cr
         tokenize `HT', parse(" ")
         while "`1'" ~= ""                                               {
            local HTB = cond("`pspace'"=="`1'","`2'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`pt`p''"=="","`3'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"~="" & "`pt`p''"=="","`4'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"~="" & "`pt`p''"~="","`6'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"=="" & ("`est_se1'"~="" & "`pt`p''"==""),"`6'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"=="" & ("`est_se1'"~="" & "`pt`p''"~=""),"`7'","`HTB'")
            if "`est_stat`q''"~="" | "`extra`q'1'"~="" & "`ct`p''"==""   {
               local HTB = cond("`pspace'"=="`1'" & "`pt`p''"=="","`3'","`HTB'")
               local HTB = cond("`pspace'"=="`1'" & "`pt`p''"~="","`5'","`HTB'")
            }
            local HTB = cond("`pspace'"=="`1'" & "`ct`p''"~="","`4'","`HTB'")
            mac shift 7
         }
      }

      if "`pline'" ~= ""                       {     //   PLINE = YES

*  guide:   HTP    row: pline 
*           `2'    default
*           `4'    pt`p'=no
*           '3'    est_stat=yes OR extra=yes
*           `5'    pt`p'=yes, ct`p'=no: est_stat=no AND extra=no
*           `2'    pt`p'=yes, ct`p'=no: est_stat=yes OR extra=yes 
*           HTB    row: preceding panel - break between panels
*           `2'    default
*           `4'    pt`p'=no
*           `3'    ct`p'==yes
*           `3'    lastX=yes, pt`p'=no AND ct`p'=no
*           `2'    lastX=yes, pt`p'=yes AND ct`p'=no
*           `2'    lastX=no, est_se "below" AND pt`p'=no AND ct`p'=no
*           `2'    lastX=no, est_se "below" AND pt`p'=yes AND ct`p'=no
*           `2'    est_stat=yes OR extra=yes, pt`p'=no AND ct`p'=no (lastX irrelevant)
*           `2'    est_stat=yes OR extra=yes, pt`p'=yes AND ct`p'=no (lastX irrelevant)

#d ;
         local HT "usual  bf083 bf117 bf100 bf083
                   large  bf117 bf150 bf133 bf108
                   small  bf058 bf092 bf067 bf058";
#d cr
         tokenize `HT', parse(" ")
         while "`1'" ~= ""                       {
            local HTP  = cond("`pspace'"=="`1'","`2'","`HTP'")
            local HTP  = cond("`pspace'"=="`1'" & "`pt`p''"=="","`4'","`HTP'")
            local HTP  = cond("`pspace'"=="`1'"& ("`est_stat`q''"~="" | "`extra`q'1'"~=""),"`3'","`HTP'")
            if "`pt`p''"~="" & "`ct`p''"==""     {
               local HTP = cond("`pspace'"=="`1'" & "`est_stat`q''"=="" & "`extra`q'1'"=="","`5'","`HTP'")
               local HTP = cond("`pspace'"=="`1'" & ("`est_stat`q''"~="" | "`extra`q'1'"~=""),"`2'","`HTP'")
            }
            local HTB = cond("`pspace'"=="`1'","`2'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`pt`p''"=="","`4'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"~="" & "`pt`p''"=="","`3'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"~="" & "`pt`p''"~="","`2'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"=="" & ("`est_se1'"~="" & "`pt`p''"==""),"`2'","`HTB'")
            local HTB = cond("`pspace'"=="`1'" & "`lastX'"=="" & ("`est_se1'"~="" & "`pt`p''"~=""),"`2'","`HTB'")
            if "`est_stat`q''"~="" | "`extra`q'1'"~="" & "`ct`p''"==""   {
               local HTB = cond("`pspace'"=="`1'" & "`pt`p''"=="","`2'","`HTB'")
               local HTB = cond("`pspace'"=="`1'" & "`pt`p''"~="","`2'","`HTB'")
            }
            local HTB = cond("`pspace'"=="`1'" & "`ct`p''"~="","`3'","`HTB'")
            mac shift 5
         }
      }

*  2+ panels:  insert row separating panels
*              pline:  if requested, insert row and draw line

      local ROW_P = `row_F`p''
      if "`ct`p''" ~= ""     {
         local ROW_P = `row_F`p'' - 3
         local HTP "bf016"
      }
      local X = 1
      if "`slim'" == ""      {
         if "`pline'" ~= ""  {
            putdocx table `tabname'(`ROW_P',.), addrows(1,before) height(``HTP''pt, exact)
            putdocx table `tabname'(`ROW_P',.), border(top,,,0.25pt)
            local X = 2
         }
         putdocx table `tabname'(`ROW_P',.), addrows(1,before) border(top, nil)
         putdocx table `tabname'(`ROW_P',.), height(``HTB''pt, exact)
      }
      if "`slim'" ~= ""      {
         local X = 0
         if "`pline'" ~= ""  {
            putdocx table `tabname'(`ROW_P',.), border(top,,,0.25pt) 
         }
      }      
      local row_L   = `row_L'   + `X'               //  last data/coeff row
      local row_LS  = `row_LS'  + `X'               //  last data/coeff/stat row
      local row_LSE = `row_LSE' + `X'               //  last data/coeff/stat/extra row
      forvalues PP  = `p'/`n_p'   {
         local row_F`PP'   = `row_F`PP''  + `X'     //  first data/coeff row:     panel-specific
         local row_L`PP'   = `row_L`PP''  + `X'     //  last data/coeff row:      panel-specific
         local row_LS`PP'  = `row_LS`PP'' + `X'     //  last data/coeff/stat row: panel-specific
      }

*  2+ panels:  if title:  insert row
*                         add title

      if "`pt`p''" ~= ""  {
         tokenize "`pt`p''", parse("\")
         local X = 1
         if "`slim'"=="" & "`row_rst_first`p'1'"~="1"  {
            putdocx table `tabname'(`row_F`p'',.), addrows(1,before) border(top, nil)
            if "`3'" == ""                             {
               putdocx table `tabname'(`row_F`p'',.), height(`bf033'pt, exact)
            }
            if "`3'" ~= ""                             {
               putdocx table `tabname'(`row_F`p'',.), height(`bf025'pt, exact)
            }
            local ++X
         }
         putdocx table `tabname'(`row_F`p'',.), addrows(1,before)  border(bottom, nil)
         putdocx table `tabname'(`row_F`p'',1), colspan(`col_L')
         if "`3'" == ""        {
            putdocx table `tabname'(`row_F`p'',.), height(``HTPT''pt, exact)
            putdocx table `tabname'(`row_F`p'',1) = ("`1'"),                 ///
                    font(`font', `l_fsize') `pt_format`p'' `pt_underline`p'' ///
                    halign(`pt_just`p'') valign(center)   
         }
         if "`3'" ~= ""        {
            putdocx table `tabname'(`row_F`p'',.), height(`bf275'pt, exact)
            putdocx table `tabname'(`row_F`p'',1) = ("`1'"), append linebreak(1)  ///
                    font(`font', `l_fsize')  `pt_format`p''                       ///  
                    halign(`pt_just`p'') valign(center)   
            putdocx table `tabname'(`row_F`p'',1) = ("`3'"),                      ///
                    font(`font', `l_fsize')  `pt_format`p'' `pt_underline`p''     ///
                    halign(`pt_just`p'') valign(center) append
         }
         local row_L    = `row_L'   + `X'           //  last data/coeff row
         local row_LS   = `row_LS'  + `X'           //  last data/coeff/stat row
         local row_LSE  = `row_LSE' + `X'           //  last data/coeff/stat/extra row            
         forvalues PP = `p'/`n_p'   {
            local row_F`PP'  = `row_F`PP''  + `X'   //  first data/coeff row:     panel-specific
            local row_L`PP'  = `row_L`PP''  + `X'   //  last data/coeff row:      panel-specific
            local row_LS`PP' = `row_LS`PP'' + `X'   //  last data/coeff/stat row: panel-specific
         }
      }
   }
}

local row_N = `row_LSE'     //  first row of notes section



*  **********************************
*
*  ****  FINISHING TOUCHES, III  ****
*
*        notes
*        column-spanning titles
*
*  **********************************


**#  notes
*  notes

forvalues n = 1/9              {
   if `"`note`n''"' ~= ""      {
      local display "bold italic underline"
      local n_format ""
      tokenize `"`note`n''"', parse(" ,")
      while "`1'" ~= ""        {
         local XX = strtrim("`1'")
         foreach d of local display  {
            local n_format = cond("`XX'"=="`d'","`n_format' `d'","`n_format'")
            local NOTE`n'  = cond("`XX'"~="," & "`XX'"~="`d'",`"`1'"',`"`NOTE`n''"')
         }
         mac shift
      }
      putdocx table `tabname'(`row_N',.), addrows(1, after)
      local ++row_N 
      putdocx table `tabname'(`row_N',1), colspan(`col_L')
      local n_char = strlen(`"`XX'"')
      if `n_char' > 0                                                 {
         putdocx table `tabname'(`row_N',1) = ("`NOTE`n''"),   ///
                 font(`font', `n_fsize')  `n_format'  
         putdocx table `tabname'(`row_N',1), halign(left) valign(center) 
         putdocx table `tabname'(`row_N',.), height(`bf125'pt, atleast)
      }
      local k = `n' + 1
      if `n_char'==0  &  (`"`note`k''"'~="" | `"`note`k''"'~=" ")     {
         putdocx table `tabname'(`row_N',.), height(`bf033'pt, exact)
      }
   }
}



**#  column-spanning titles
*  column spanning titles:  add row for spanning titles
*

if `"`cst11'"' ~= ""    {

   if `"`cst1'"' == ""  {
      noi di _n(2) _col(3) in y  `"ERROR:  cannot have cst1# without cst# - higher-level presumes lower-level"'
      noi di _n(1) " "
      exit
   }

   putdocx table `tabname'(`row_C',.), addrows(1, before)
   local row_SP = `row_C'
   local row_C  = `row_C'  + 1      //  column title row
         


*  second-level column spanning titles (maximum five)
*
*  relies on starting and ending columns, calculated above
*  (syntax assumes three values in each cst#, separated by comma or space and "asis" syntax)
*  (syntax allows for two lines maximum per piece of text, separated by slashes)
  
   forvalues s = 5(-1)1        {
      if `"`cst1`s''"'~=""     {
         local cst1`s' = subinstr(`"`cst1`s''"',","," ",.)
         tokenize `"`cst1`s''"', parse(" ")
         local k = 1
         while "`1'" ~= ""     {
            local CST`k' "`1'"
            local ++k
            mac shift
         }
         local cststart = `CST2'
         local cstend   = `CST2' + (`CST3' - 1)
         local cstwidth = (`end`cstend'' - `start`cststart'') + 1
         tokenize "`CST1'",  parse("\")
         if "`3'"==""                         { 
            putdocx table `tabname'(`row_SP',`start`cststart''), colspan(`cstwidth') 
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`1'"),      ///
                    font(`font', `l_fsize') `cst_format11' `cst_underline11'    ///
                    halign(`cst_just11')  valign(bottom)  
         }
         if "`3'"~=""                         {
            local cstitleht "double" 
            putdocx table `tabname'(`row_SP',`start`cststart''), colspan(`cstwidth') 
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`1'"),      ///
                    font(`font', `l_fsize') `cst_format11'                      ///
                    halign(`cst_just11') valign(bottom) append linebreak(1)  
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`3'"),      ///
                    font(`font', `l_fsize') `cst_format11' `cst_underline11'    ///
                    halign(`cst_just11') valign(bottom) append 
         }
      }
   }
   local htR = cond("`cstitleht'"=="double",`bf275',`bf167')
   local htR = cond("`cstitleht'"~="double" & "`DOUBLET'"=="yes",`bf183',`htR')
   local htR = cond("`cstitleht'"=="double" & "`DOUBLET'"=="yes",`bf300',`htR')
   putdocx table `tabname'(`row_SP',.), height(`htR'pt, exact) border(top, `lineT') 

}


*  first-level column spanning titles

if `"`cst1'"' ~= ""  {

   putdocx table `tabname'(`row_C',.), addrows(1, before)
   local row_SP = `row_C'
   local row_C  = `row_C'  + 1      //  column title row

   local cstitleht "single"    


*  first-level column spanning titles (maximum ten)
*
*  relies on starting and ending columns, calculated above
*  (syntax assumes three values in each cst#, separated by comma or space and "asis" syntax)
*  (syntax allows for three lines maximum per piece of text, separated by slashes)
  
   forvalues s = 10(-1)1  {
      if `"`cst`s''"' ~= ""   {
         local cst`s' = subinstr(`"`cst`s''"',","," ",.)
         tokenize `"`cst`s''"', parse(" ")
         local k = 1
         while "`1'" ~= ""    {
            local CST`k' "`1'"
            local ++k
            mac shift
         }
         local cststart = `CST2'
         local cstend   = `CST2' + (`CST3' - 1)
         local cstwidth = (`end`cstend'' - `start`cststart'') + 1
         tokenize "`CST1'",  parse("\")
         if "`3'"==""                    { 
            putdocx table `tabname'(`row_SP',`start`cststart''), colspan(`cstwidth') 
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`1'"),      ///
                    font(`font', `l_fsize') `cst_format1' `cst_underline1'      ///
                    halign(`cst_just1') valign(bottom)  
         }
         if "`3'"~="" & "`5'"==""             {
            local cstitleht = cond("`cstitleht'"~="triple","double","`cstitleht'")
            putdocx table `tabname'(`row_SP',`start`cststart''), colspan(`cstwidth') 
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`1'"),      ///
                    font(`font', `l_fsize') `cst_format1'                       ///
                    halign(`cst_just1') valign(bottom) append linebreak(1)
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`3'"),      ///
                    font(`font', `l_fsize') `cst_format1' `cst_underline1'      ///
                    halign(`cst_just1') valign(bottom) append 
         }
         if "`5'"~=""                    {
            local cstitleht "triple" 
            putdocx table `tabname'(`row_SP',`start`cststart''), colspan(`cstwidth') 
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`1'"),      ///
                    font(`font', `l_fsize') `cst_format1'                       ///
                    halign(`cst_just1') valign(bottom) append linebreak(1)  
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`3'"),      ///
                    font(`font', `l_fsize')  `cst_format1'                      ///
                    halign(`cst_just1') valign(bottom) append linebreak(1)
            putdocx table `tabname'(`row_SP',`start`cststart'') = ("`5'"),      ///
                    font(`font', `l_fsize') `cst_format1' `cst_underline1'      ///  
                    halign(`cst_just1') valign(bottom) append 
         }
      }
   }
   local htR = cond("`DOUBLET'"=="yes",`bf167',`bf159')
   local htR = cond("`cstitleht'"=="double",`bf275',`htR')
   local htR = cond("`cstitleht'"=="double" & "`DOUBLET'"=="yes",`bf300',`htR')
   local htR = cond("`cstitleht'"=="triple",`bf425',`htR')
   local htR = cond("`cstitleht'"=="triple" & "`DOUBLET'"=="yes",`bf450',`htR')
   if `"`cst11'"' == ""          {
      putdocx table `tabname'(`row_SP',.), height(`htR'pt, exact) border(top, `lineT') 
   }
   if "`NO_CT'" == "yes"         {
      putdocx table `tabname'(`row_SP',.), addrows(1, after)
      local row_SP_1 = `row_SP' + 1
      putdocx table `tabname'(`row_SP_1',.), height(`bf016'pt, exact) border(bottom)
      local row_C = `row_C' + 1
   }

}



*  no column-spanning titles:  horizontal line on top of column titles row

if `"`cst1'"' == ""      {
   putdocx table `tabname'(`row_C',.), border(top, `lineT')
}



**#  column-title row: delete row (+ draw line)
if "`NO_CT'" == "yes"    {
   if "`slim'"==""       {
      putdocx table `tabname'(`row_C',.), addrows(1, after)
      local row_C_1 = `row_C' + 1
      putdocx table `tabname'(`row_C_1',.), height(`bf075'pt, exact)
      if "`cst1'"==""    {
         putdocx table `tabname'(`row_C_1',.), height(`bf075'pt, exact) border(top)
      }
   }
   putdocx table `tabname'(`row_C',.), drop
}



**#  top of table:  add rows, draw line
*  blank rows:  add two between column titles and first data row
*  horizontal line:  between column titles and first data row

if "`slim'"=="" & "`NO_CT'"==""            {
   putdocx table `tabname'(`row_C',.), addrows(2, after)
   local row_C_1 = `row_C' + 1           //  after column title row:  1st add row
   local row_C_2 = `row_C' + 2           //  after column title row:  2nd add row
   putdocx table `tabname'(`row_C_1',.), height(`bf033'pt, exact) border(bottom)
   local HTC2 = cond("`firstX'"~="" | `n_rowD'>=6,"bf058","bf050")    //  default = bf050
   local HTC2 = cond("`row_rst_first11'"=="`row_F1'","bf067","`HTC2'")
   local HTC2 = cond("`est_se1'"~="" & `n_rowD'>=6,"bf067","`HTC2'")
   local HTC2 = cond("`pt1'"~="" & "`pspace'"~="small","bf067","`HTC2'")
   local HTC2 = cond("`pt1'"~="" & "`pspace'"=="small","bf058","`HTC2'")
   putdocx table `tabname'(`row_C_2',.), height(``HTC2''pt, exact)
}
if "`slim'"~="" & "`NO_CT'"==""            {
   putdocx table `tabname'(`row_C',.), border(bottom)
}



*  *********************************
*
*  ****  FINISHING TOUCHES, IV  ****
*
*        title and subtitle
*
*  *********************************


**#  title and subtitle
*  title and subtitle (insert linespaces for separation - between and after)

if "`TITLE'"~="" | "`TITLE1'"~="" | "`TITLE2'"~=""   {

   if "`TITLE'" ~= ""  {
      local TABNAME "tabname"
      local subcol "1"
      putdocx table `tabname'(1,.), addrows(1,before)
      putdocx table `tabname'(1,1), colspan(`col_L')
      tokenize "`TITLE'", parse("\")
      if "`5'"~=""              {
         putdocx table `tabname'(1,1) = ("`1'"), font(`font', `t_fsize')  ///
                 `title_format' halign(`title_just') valign(center) append linebreak(1)
         putdocx table `tabname'(1,1) = ("`3'"), font(`font', `t_fsize')  ///
                 `title_format' halign(`title_just') valign(center) append linebreak(1)
         putdocx table `tabname'(1,1) = ("`5'"), font(`font', `t_fsize')  ///
                 `title_format' halign(`title_just') valign(center) append
      }
      if "`5'"=="" & "`3'"~=""  {
         putdocx table `tabname'(1,1) = ("`1'"), font(`font', `t_fsize')  ///
                 `title_format' halign(`title_just') valign(center) append linebreak(1)
         putdocx table `tabname'(1,1) = ("`3'"), font(`font', `t_fsize')  ///
                 `title_format' halign(`title_just') valign(center) append
      }
      if "`3'"==""              {
         putdocx table `tabname'(1,1) = ("`1'"), font(`font', `t_fsize') `title_format'  
         putdocx table `tabname'(1,1), halign(`title_just') valign(center) 
      }
   }

   if "`TITLE1'"~="" | "`TITLE2'"~=""  {
      local TABNAME "tabnameX"
      local subcol "2"
      tempname tabnameX
      putdocx table `tabnameX' = (1,2),            ///
              layout(autofitwindow)                ///
              width(`WIDTH'in)                     ///
              `cellmargL' `cellmargR' `cellmargB'  ///
              border(all,nil) 
      local title2_width = `WIDTH' - `title1_width'
      putdocx table `tabnameX'(.,1), width(`title1_width')
      putdocx table `tabnameX'(.,2), width(`title2_width')

      forvalues t = 1/2                {
         if "`TITLE`t''" ~= ""         {
            tokenize "`TITLE`t''", parse("\")
            if "`5'"~=""               {
               putdocx table `tabnameX'(1,`t') = ("`1'"), font(`font', `t_fsize')  ///
                       `title`t'_format' halign(`title`t'_just') valign(top) append linebreak(1)
               putdocx table `tabnameX'(1,`t') = ("`3'"), font(`font', `t_fsize')  ///
                       `title`t'_format' halign(`title`t'_just') valign(top) append linebreak(1)
               putdocx table `tabnameX'(1,`t') = ("`5'"), font(`font', `t_fsize')  ///
                       `title`t'_format' halign(`title`t'_just') valign(top) append
            }
            if "`5'"=="" & "`3'"~=""   {
               putdocx table `tabnameX'(1,`t') = ("`1'"), font(`font', `t_fsize')  ///
                       `title`t'_format' halign(`title`t'_just') valign(top) append linebreak(1)
               putdocx table `tabnameX'(1,`t') = ("`3'"), font(`font', `t_fsize')  ///
                       `title`t'_format' halign(`title`t'_just') valign(top) append
            }
            if "`3'"==""               {
               putdocx table `tabnameX'(1,`t') = ("`1'"), font(`font', `t_fsize') `title`t'_format'  
               putdocx table `tabnameX'(1,`t'), halign(`title`t'_just') valign(top) 
            }
         }
      }
   }

   if "`slim'" == ""         {
      if "`SUB'" ~= ""       {
         putdocx table ``TABNAME''(1,.), addrows(1,after)
         putdocx table ``TABNAME''(2,.), height(`bf016'pt, exact) 
         putdocx table ``TABNAME''(2,.), addrows(1, after)
         putdocx table ``TABNAME''(3,.), height(`bf125'pt)
         putdocx table ``TABNAME''(2,1), colspan(`col_L')
         if "`TITLE'"~=""  {
            putdocx table ``TABNAME''(3,1), colspan(`col_L')
         }
         local subrow "3"
      }
      if "`SUB'" == ""       {
         putdocx table ``TABNAME''(1,.), addrows(1, after)
         putdocx table ``TABNAME''(2,.), height(`bf083'pt, exact) 
         putdocx table ``TABNAME''(2,1), colspan(`col_L')
      }
   }
   if "`slim'" ~= ""         {
      if "`SUB'" ~= ""       {
         putdocx table ``TABNAME''(1,.), addrows(1,after)
         putdocx table ``TABNAME''(2,.), height(`bf125'pt)
         local subrow "2"
      }
   }

   if "`SUB'" ~= ""              {
      tokenize "`SUB'", parse("\")
      if "`5'"~=""               {
         putdocx table ``TABNAME''(`subrow',`subcol') = ("`1'"), font(`font', `s_fsize')     ///
                 `sub_format' halign(`sub_just') valign(center) append linebreak(1)
         putdocx table ``TABNAME''(`subrow',`subcol') = ("`3'"), font(`font', `s_fsize')     ///
                 `sub_format' halign(`sub_just') valign(center) append linebreak(1)
         putdocx table ``TABNAME''(`subrow',`subcol') = ("`5'"), font(`font', `s_fsize')     ///
                 `sub_format' halign(`sub_just') valign(center) append
      }
      if "`5'"=="" & "`3'"~=""  {
         putdocx table ``TABNAME''(`subrow',`subcol') = ("`1'"), font(`font', `s_fsize')     ///
                 `sub_format' halign(`sub_just') valign(center) append linebreak(1)
         putdocx table ``TABNAME''(`subrow',`subcol') = ("`3'"), font(`font', `s_fsize')     ///
                 `sub_format' halign(`sub_just') valign(center) append
      }
      if "`3'"==""              {
         putdocx table ``TABNAME''(`subrow',`subcol') = ("`1'"), font(`font', `s_fsize') `sub_format'  
         putdocx table ``TABNAME''(`subrow',`subcol'), halign(`sub_just') valign(center) 
      }
      if "`slim'" == ""         {
         putdocx table ``TABNAME''(3,.), addrows(1, after)
         putdocx table ``TABNAME''(4,.), height(`bf067'pt, exact) 
         putdocx table ``TABNAME''(4,1), colspan(`col_L')
      }
   }

   if "`TITLE1'"~="" | "`TITLE2'"~=""  {
      if "`SUB'" == ""      {
         if "`slim'" ~= ""  {
            putdocx table `tabnameX'(1,.), addrows(1, after)
            local ROW_TAB "2"
         }
         if "`slim'" == ""  {
            putdocx table `tabnameX'(2,.), addrows(1, after)
            local ROW_TAB "3"
         }
      }
      if "`SUB'" ~= ""      {
         if "`slim'" ~= ""  {
            putdocx table `tabnameX'(2,.), addrows(1, after)
            local ROW_TAB "3"
         }
         if "`slim'" == ""  {
            putdocx table `tabnameX'(4,.), addrows(1, after)
            local ROW_TAB "5"
         }
      }
      putdocx table `tabnameX'(`ROW_TAB',1), colspan(`col_L') 
      putdocx table `tabnameX'(`ROW_TAB',1) = table(`tabname')
   }

}



******************************************************************************************
******************************************************************************************


**#  saving and clean-up
*  *******************************
*
*  ****  SAVING AND CLEAN-UP  ****
*
*  *******************************



*  saving

if "`outfile'" ~= ""  {
   noi di _n(1) " "
   noi putdocx save "`OUTF'", `OPT' 
   noi di " "
}



*  clean-up

#d ;

local matrices
"XxyYZz
 xX_C
 xX_CZ
 xX_CM
 xX_CZM
 xX_SE
 xX_ZV
 xX_PV
 xX_PVX
 xX_CI
 xX_STPC
 xX_EXC";
foreach m of local matrices  {;
   capture matrix drop `m';
};

local matrices
"xX_MEANS
 xX_MAT
 xX_M
 xX_C
 xX_CZ
 xX_CM
 xX_CZM
 xX_SE
 xX_ZV
 xX_PV
 xX_PVX
 xX_CI
 xX_STPC1
 xX_STPC2";
foreach m of local matrices  {;
   forvalues p = 1/`n_p'     {;
      capture matrix drop `m'`p';
   };
};

#d cr



}       //  end quietly


end






*! version 16.1   15Nov2026   
*! John Casterline
capture program drop mswtable_est1
program define mswtable_est1, rclass
version 16

#d ;
syntax , [ est_type(string)  n_p(string) 
           eqs1(string) eqs2(string) eqs3(string) eqs4(string) 
           eqs5(string) eqs6(string) eqs7(string)
           mat1(string) mat2(string) mat3(string) mat4(string)
           mat5(string) mat6(string) mat7(string) ];
#d cr


**#  est_type EST

if "`est_type'" == "EST"        {

forvalues p = 1/`n_p'           {

   tokenize `eqs`p'', parse(" ")
   local k = 1
   while "`1'" ~= ""            {
      capture qui estimates restore `1'
      if _rc ~= 0               {
         global EXIT `"ERROR:  `1' not among stored equations"'
         exit
      }
      qui estimates replay
      matrix xXqQ`k' = r(table)
      capture local DF`p'`k' = r(table)["df",1]
      if _rc~=0  | (`DF`p'`k''==.) {
         local DF`p'`k' = e(N) - (e(df_m) + 1)     //  df
      }
      local ++k
      mac shift
   }
   local K = `k' - 1
     
   forvalues k = 1/`K'           {
      matrix xX_`p'`k'_b  = xXqQ`k'["b",1...]               //  coefficients
      matrix xX_`p'`k'_se = xXqQ`k'["se",1...]              //  standard errors
      capture matrix xX_`p'`k'_z  = xXqQ`k'["z",1...]       //  z statistics
      if _rc~=0    {
         capture matrix xX_`p'`k'_z  = xXqQ`k'["t",1...]    //  t statistics
      }
      matrix xX_`p'`k'_p      = xXqQ`k'["pvalue",1...]      //  p values
      matrix drop xXqQ`k'
      local ++k
   }
   local item "b se z p"
   foreach i of local item       {
      forvalues k = 1/`K'        {
         matrix colnames xX_`p'`k'_`i' = _:
         global allvars : colnames xX_`p'`k'_`i'
         global allvars = subinstr("`allvars'","b.",".",.)
         global allvars = subinstr("`allvars'","bn.",".",.)
         global allvars = subinstr("`allvars'","bo.",".",.)
         matrix colnames xX_`p'`k'_`i' = `allvars'
      }           
      matrix xX_`p'_`i' = xX_`p'1_`i'                       //  matrices fixed 
      forvalues k = 2/`K'        {
         matrix rowjoinbyname xX_`p'_`i' = xX_`p'_`i' xX_`p'`k'_`i'
      }
      forvalues k = 1/`K'        {
         matrix drop xX_`p'`k'_`i'
      }
   }

}

}    //  end type = EST



**#  est_type MAT

if "`est_type'" == "MAT"           {

forvalues p = 1/`n_p'              {

   local ROWNAMES : rownames `mat`p''

   tokenize `ROWNAMES', parse(" ")
   local j = 0
   local k = 0
   while "`1'" ~= ""               {
      local ++j
      local ++k
      if "`1'" == "b"              {
         matrix xX_`p'`k'_b = `mat`p''[`j',1...]
      }
      if "`1'" ~= "b"              {
         global EXIT `"ERROR:  1st row of matrix `mat_p'' is not "b" "'
         exit
      }
      local ++j 
      if "`2'" == "se"             {
         matrix xX_`p'`k'_se = `mat`p''[`j',1...]
      }
      if "`2'" ~= "se"             {
         global EXIT `"ERROR:  2nd row of matrix `mat_p'' is not "se" "'
         exit
      }
      local ++j   
      if "`3'"=="z" | "`3'"=="t"   {
         matrix xX_`p'`k'_z = `mat`p''[`j',1...]
      }
      if "`3'"~="z" & "`3'"~="t"   {
         global EXIT `"ERROR:  3rd row of matrix `mat_p'' is not "z" or "t" "'
         exit
      }
      local ++j   
      if "`4'" == "pvalue"         {
         matrix xX_`p'`k'_p = `mat`p''[`j',1...]
      }
      if "`4'" ~= "pvalue"         {
         global EXIT `"ERROR:  4th row of matrix `mat_p'' is not "pvalue" "'
         exit
      }
      mac shift 4
   }

   local K = `k'

   local item "b se z p"
   foreach i of local item       {
      forvalues k = 1/`K'        {
         matrix colnames xX_`p'`k'_`i' = _:
         global allvars : colnames xX_`p'`k'_`i'
         global allvars = subinstr("`allvars'","b.",".",.)
         global allvars = subinstr("`allvars'","bn.",".",.)
         global allvars = subinstr("`allvars'","bo.",".",.)
         matrix colnames xX_`p'`k'_`i' = `allvars'
      }           
      matrix xX_`p'_`i' = xX_`p'1_`i'                       //  matrices fixed 
      forvalues k = 2/`K'        {
         matrix rowjoinbyname xX_`p'_`i' = xX_`p'_`i' xX_`p'`k'_`i'
      }
      forvalues k = 1/`K'        {
         matrix drop xX_`p'`k'_`i'
      }
   }

   if `p' == 1  {
      global num_MAT_eqs = `K'
   }

}   

}    //  end type = MAT


end






*! version 16.2   25Aug2026   
*! John Casterline
capture program drop mswtable_est2
program define mswtable_est2, rclass
version 16


* cf. line 1322


#d ;
syntax , [ est_type(string)
           n_p(string)  
           n_eqs(string)
           num_es(string)
           pv1(string) pv2(string) pv3(string)  ci_p(string)
           eqs1(string) eqs2(string) eqs3(string) eqs4(string) eqs5(string) eqs6(string) eqs7(string)
           stats1(string) stats2(string) stats3(string) stats4(string)
           stats5(string) stats6(string) stats7(string)
           sttitles(string)
           est_se1(string) est_se2(string)
           STPC1(string) STPC2(string)
           add_means(string) add_mat(string) ];
#d cr


local STPC1 "`stpc1'"
local STPC2 "`stpc2'"

local ADD_SIDE ""
if "`add_means'" ~= ""     {
   tokenize "`add_means'", parse(" ,")
   local ADD_SIDE = cond("`1'"=="left" | "`1'"=="right","`1'","left")
}
if "`add_mat'" ~= ""       {
   tokenize "`add_mat'", parse(" ,")
   local ADD_SIDE = cond("`1'"=="left" | "`1'"=="right","`1'","left")
}


forvalues p = 1/`n_p'                  {

   if "`est_type'" == "EST"            {
      tokenize `eqs`p'', parse(" ")
      local k = 1
      while "`1'" ~= ""                {
         qui estimates restore `1'
         qui estimates replay
         capture local DF`p'`k' = r(table)["df",1]
         if _rc~=0  | (`DF`p'`k''==.)  {
            local DF`p'`k' = e(N) - (e(df_m) + 1)     //  df
         }
         local ++k
         mac shift
      }
   }

   if "`est_type'" == "MAT"            {
      forvalues k = 1/`n_eqs'          {
         if "${DF_`p'_`k'}" == ""      {
            global EXIT `"ERROR:  DF_`p'_`k' missing "'
            exit
         }
         if "${DF_`p'_`k'}" ~= ""      {
            local DF`p'`k' = ${DF_`p'_`k'}
         }
      }
   }

}



**#  matrices:  C, SE, ZV, PV
*  matrix xX_C#:    coefficients
*  matrix xX_SE#:   standard errors
*  matrix xX_ZV#:   z-statistics
*  matrix xX_PV#:   p-values


forvalues p = 1/`n_p'     {
   matrix xX_C`p'  = xX_`p'_b'
   matrix xX_SE`p' = xX_`p'_se'
   matrix xX_ZV`p' = xX_`p'_z'
   matrix xX_PV`p' = xX_`p'_p'
   if `p' == 1            {
      local n_colD : colsof xX_C`p'
   }
   local n_rowD`p' : rowsof xX_C`p'
   matrix drop xX_`p'_b  xX_`p'_se  xX_`p'_z  xX_`p'_p
}


*  matrices pvx#:  vector of p-values ( "1" "2" "3" according to p-value thresholds; miss = -99 )
*  matrices ci_l#: vector of confidence interval lower value  [computed: se,DF,p] 
*  matrices ci_u#: vector of confidence interval upper value  [computed: se,DF,p] 

forvalues p = 1/`n_p'                  {
   forvalues c = 1/`n_colD'            {
      matrix pvx`p'`c'  = J(`n_rowD`p'',1,0)
      matrix ci_l`p'`c' = J(`n_rowD`p'',1,0)
      matrix ci_u`p'`c' = J(`n_rowD`p'',1,0)
      forvalues r = 1/`n_rowD`p''      {
         scalar coef_`r'_`c' = xX_C`p'[`r',`c']
         scalar se_`r'_`c'   = xX_SE`p'[`r',`c']
         scalar pv_`r'_`c'   = xX_PV`p'[`r',`c']
         tempvar pvx_`r'_`c'
         gen `pvx_`r'_`c'' = -99
         forvalues PVX = 1/`num_es'    {
            replace `pvx_`r'_`c'' = `PVX'  if (pv_`r'_`c'<=`pv`PVX'')
         }
         scalar ci_l_`r'_`c' = coef_`r'_`c' - (invttail(`DF`p'`c'',`ci_p')*se_`r'_`c')
         scalar ci_u_`r'_`c' = coef_`r'_`c' + (invttail(`DF`p'`c'',`ci_p')*se_`r'_`c')
         matrix ci_l`p'`c'[`r',1] = ci_l_`r'_`c'
         matrix ci_u`p'`c'[`r',1] = ci_u_`r'_`c'
         sum `pvx_`r'_`c'', meanonly
         matrix pvx`p'`c'[`r',1]  = `r(mean)'
         scalar drop coef_`r'_`c'  se_`r'_`c'  pv_`r'_`c'
         scalar drop ci_l_`r'_`c' ci_u_`r'_`c'
         capture macro drop _pvx_`r'_`c'
      }
   }
}


*  matrix xX_PVX#:  p-values  ( "1" "2" "3" according to p-value thresholds; miss = -99 )
*  matrix xX_CI#:   confidence interval bounds - lower and upper

forvalues p = 1/`n_p'        {

   local PVX "pvx`p'1"
   forvalues c = 2/`n_colD'  {
      local PVX "`PVX',pvx`p'`c'"
   }
   matrix xX_PVX`p' = `PVX'

   local CI "ci_l`p'1,ci_u`p'1"
   forvalues c = 2/`n_colD'  {
      local CI "`CI',ci_l`p'`c',ci_u`p'`c'"
   }
   matrix xX_CI`p' = `CI'

}


*  define matrices for standard errors (or t-statistic or p-value or confidence-interval):

forvalues k = 1/2                {
   if `"`est_se`k''"' ~= ""      {
      forvalues p = 1/`n_p'      {
         if "`STPC`k''" == "se"  {
            matrix xX_STPC`k'`p' = xX_SE`p'
         }
         if "`STPC`k''" == "z"   {
            matrix xX_STPC`k'`p' = xX_ZV`p' 
         }
         if "`STPC`k''" == "p"   {
            matrix xX_STPC`k'`p' = xX_PV`p'
         }
         if "`STPC`k''" == "ci"  {
            matrix xX_STPC`k'`p' = xX_CI`p'
         }
      }
   }
}



**#  matrices:  STAT
*  matrices STAT#:  statistics (N, r-squared, BIC, etc.) 

forvalues p = 1/`n_p'                        {
   local n_rowS`p' = 0
}

if "`stats1'" ~= ""                          {  

   if "`est_type'"=="EST"                    { 
      forvalues p = 1/`n_p'                  {
         qui estimates table `eqs`p'', stat(`stats`p'')
         matrix STAT`p' = r(stats)
         local n_rowS`p'  : rowsof STAT`p'         //  # stat rows in each panel
         local STnameX`p' : rownames STAT`p'       //  stat names in each panel
         local STnameZ `" "'
         foreach s of local STnameX`p'       {
            local STITLE "`s'"
            tokenize `"`sttitles'"'
            while `"`1'"'~=""                {
               if "`s'"==`"`1'"'             {
                  local STITLE `"`2'"'
                  continue, break
               }
               mac shift 2
            }
            local STnameZ `" `STnameZ' `"`STITLE'"' "'
         }
         matrix rownames STAT`p' = `STnameZ'
         if "`add_means'"~=""                {
            matrix STAT_MEANS = J(`n_rowS`p'',1,.)
            if "`ADD_SIDE'"=="left"          {
               matrix STAT`p' = STAT_MEANS,STAT`p'
            }
            if "`ADD_SIDE'"=="right"         {
               matrix STAT`p' = STAT`p',STAT_MEANS
            } 
            matrix drop STAT_MEANS
         } 
      }
   }

   if "`est_type'"=="MAT"                    { 
      forvalues p = 1/`n_p'                  {
         local n_rowS`p' = 0                       //  # stat rows in each panel
         foreach s of local stats`p'         {
            local ++n_rowS`p'
         }
         matrix STAT`p' = J(`n_rowS`p'',`n_eqs',.)
         forvalues e = 1/`n_eqs'             {
            local r = 0
            foreach s of local stats`p'      {
               if "${STAT_`p'_`e'_`s'}"==""  {
                  global EXIT `"ERROR:  global "STAT_`p'_`e'_`s'" missing "'
                  exit
               }
               if "${STAT_`p'_`e'_`s'}"~=""  {
                  local ++r
                  matrix STAT`p'[`r',`e'] = ${STAT_`p'_`e'_`s'}
               }
            }
         }
         local STnameX`p' " "                      //  stat names in each panel
         foreach s of local stats`p'         {
            local STnameX`p' "`STnameX`p'' `s'"
         }
         local STnameZ `" "'
         foreach s of local STnameX`p'       {
            local STITLE "`s'"
            tokenize `"`sttitles'"'
            while `"`1'"'~=""                {
               if "`s'"==`"`1'"'             {
                  local STITLE `"`2'"'
                  continue, break
               }
               mac shift 2
            }
            local STnameZ `" `STnameZ' `"`STITLE'"' "'
         }
         matrix rownames STAT`p' = `STnameZ'
         if "`add_means'"~=""                {
            matrix STAT_MEANS = J(`n_rowS`p'',1,.)
            if "`ADD_SIDE'"=="left"          {
               matrix STAT`p' = STAT_MEANS,STAT`p'
            }
            if "`ADD_SIDE'"=="right"         {
               matrix STAT`p' = STAT`p',STAT_MEANS
            } 
            matrix drop STAT_MEANS
         }     
      }
   }
   
}



**# est:  add_means 
*  add_means option

   local n_colM = 0

   if "`add_means'" ~= ""      {
      if "`est_type'"=="MAT"   {
         global EXIT `"add_means not available with "mat(,est)" "'
         exit
      }
      local k = 0
      tokenize "`add_means'", parse(" ,")
      while "`1'" ~= ""            {
         if "`1'"~="left" & "`1'"~="right" & "`1'" ~= ","   {
            local ++k
            estimates restore `1'
            qui margins, atmeans          //  or, could employ estat summarize
            matrix xX_MEANS`k' = r(at)'
            local n_colM = 1
         }
         mac shift
      }
      if `k' ~= `n_p'          {
         global EXIT `"ERROR:  add_means - number of equation names unequal to number of panels"'
         exit  
      }
   }  



**# est:  add_mat
*  add_mat option

   if "`add_mat'" ~= ""          {
      local k = 0
      tokenize "`add_mat'", parse(" ,")
      while "`1'" ~= ""          {
         if "`1'"~="left" & "`1'"~="right" & "`1'" ~= ","   {
            local ++k
            matrix xX_MAT`k' = `1'
            local n_rowM`k' : rowsof xX_MAT`k'
            local n_colM`k' : colsof xX_MAT`k'
         }
         mac shift
      }
      if `k' ~= `n_p'            {
         global EXIT `"ERROR:  add_mat - number of matrix names not equal to number of panels"'
         exit  
      }
      forvalues p = 1/`n_p'      { 
         forvalues P = 1/`n_p'   {
            if `n_colM`p'' ~= `n_colM`P''  {
               global EXIT `"ERROR:  add_mat - number of matrix columns must be the same in all panels"'
               noi di _n(1) " "
               exit
            }
         }
      }
      local n_colM = `n_colM1'
   }  



**# matrix for putdocx table
*  **********************************************
*
*  ****  CONSTRUCT MATRIX FOR PUTDOCX TABLE  ****
*
*  **********************************************

*  matrix for input to putdocx table:
*      xX_C    if no statistics have been requested
*      xX_CM   if no statistics, but means or matrix have been requested
*      xX_CZ   if statistics have been requested [ xX_CZ = xX_C + STAT ]
*      xX_CZM  if statistics and means/matrix have been requested  [ xX_CZM = xX_CM + STAT ] 


*  most basic:  only coefficients

matrix xX_C = xX_C1
forvalues p = 2/`n_p'        {
   matrix xX_C = xX_C \ xX_C`p'
}
local mat "xX_C"


*  basic + stats

if "`add_means'"=="" & "`stats1'" ~= ""    {
   matrix xX_CZ1 = xX_C1 \ STAT1
   matrix xX_CZ = xX_CZ1
   forvalues p = 2/`n_p'                   { 
      matrix xX_CZ`p' = xX_C`p' \ STAT`p'
      matrix xX_CZ = xX_CZ \ xX_CZ`p'
   }
   local mat "xX_CZ"
} 



if "`add_means'" == ""                     {

*  add_mat matrix

   if "`add_mat'"~=""                          {     //  truncate rows if exceeds rows in xX_C matrix 
      forvalues p = 1/`n_p'                    {
         matrix xX_M`p' = xX_MAT`p'
         if `n_rowM`p'' > `n_rowD`p''          {
            matrix xX_M`p' = xX_MAT`p'[1..`n_rowD`p'', 1..`n_colM`p'']
         }
      }      
   }


*  basic + add_mat

   if "`add_mat'"~="" & "`stats1'"==""         {
      local n_colCM = `n_colD' + `n_colM1'
      local leftX  = `n_colM1' + 1
      local rightX = `n_colD'  + 1
      forvalues p = 1/`n_p'                    {                     
         local ROWNAMES : rownames xX_C`p', quoted   
         matrix xX_CM`p' = J(`n_rowD`p'',`n_colCM',.)   //  create empty matrix
         if "`ADD_SIDE'" == "left"             {
            matrix xX_CM`p'[1,1] = xX_M`p'
            matrix xX_CM`p'[1,`leftX'] = xX_C`p'
         }
         if "`ADD_SIDE'" == "right"            {
            matrix xX_CM`p'[1,1] = xX_C`p'
            matrix xX_CM`p'[1,`rightX'] = xX_M`p'
         }
         matrix rownames xX_CM`p' = `ROWNAMES'
      }
      matrix xX_CM = xX_CM1
      forvalues p = 2/`n_p'                    {
         matrix xX_CM = xX_CM \ xX_CM`p'
      }
      local mat "xX_CM"
   }


*  basic + add_mat + stats

   if "`add_mat'"~="" & "`stats1'"~=""         {
      local n_colCM = `n_colD' + `n_colM1'
      local leftX  = `n_colM1' + 1
      local rightX = `n_colD'  + 1
      forvalues p = 1/`n_p'                    { 
         local ROWNAMES : rownames xX_CZ`p', quoted    
         local n_rowDS`p' = `n_rowD`p'' + `n_rowS`p''
         matrix xX_CZM`p' = J(`n_rowDS`p'',`n_colCM',.)   //  create empty matrix
         if "`ADD_SIDE'" == "left"             {
            matrix xX_CZM`p'[1,1] = xX_M`p'
            matrix xX_CZM`p'[1,`leftX'] = xX_CZ`p'
         }
         if "`ADD_SIDE'" == "right"            {
            matrix xX_CZM`p'[1,1] = xX_CZ`p'
            matrix xX_CZM`p'[1,`rightX'] = xX_M`p'
         }
         matrix rownames xX_CZM`p' = `ROWNAMES'
      }
      matrix xX_CZM = xX_CZM1
      forvalues p = 2/`n_p'                    {
         matrix xX_CZM = xX_CZM \ xX_CZM`p'
      }
      local mat "xX_CZM"
   }

}  //  end add_means==""



if "`add_means'" ~= ""                         {

*  basic + add_means

   if "`stats1'"==""                           {
      forvalues p = 1/`n_p'                    {
         local ROWNAMES : rownames xX_C`p'
         foreach row of local ROWNAMES         {
            if "`row'"=="_cons"                {
               matrix cons = J(1,1,.)
               matrix rownames cons = _cons
               matrix xX_MEANS`p' = xX_MEANS`p' \ cons
               matrix drop cons
            }
         }
      }
      if "`ADD_SIDE'" == "left"                {
         matrix coljoinbyname xX_CM1 = xX_MEANS1 xX_C1
         matrix xX_CM = xX_CM1
         forvalues p = 2/`n_p'                 {
            matrix coljoinbyname xX_CM`p' = xX_MEANS`p' xX_C`p'
            matrix xX_CM = xX_CM \ xX_CM`p'
         }
      }
      if "`ADD_SIDE'" == "right"               {
         matrix coljoinbyname xX_CM1 = xX_C1 xX_MEANS1
         matrix xX_CM = xX_CM1
         forvalues p = 2/`n_p'                 {
            matrix coljoinbyname xX_CM`p' = xX_C`p' xX_MEANS`p'
            matrix xX_CM = xX_CM \ xX_CM`p'
         }
      }
      local mat "xX_CM"
   }


*  basic + add_means + stats

   if "`stats1'"~=""                           {
      forvalues p = 1/`n_p'                    {
         local ROWNAMES : rownames xX_C`p'
         foreach row of local ROWNAMES         {
            if "`row'"=="_cons"                {
               local N_ROW = 1 + `n_rowS`p''
               matrix cons = J(1,1,.)
               matrix rownames cons = _cons 
               matrix xX_MEANS`p' = xX_MEANS`p' \ cons
               matrix drop cons
            }
         }
      }
      if "`ADD_SIDE'" == "left"                {
         matrix coljoinbyname xX_CM1 = xX_MEANS1 xX_C1
         matrix xX_CZM1 = xX_CM1 \ STAT1
         matrix xX_CZM = xX_CZM1
         forvalues p = 2/`n_p'                 {
            matrix coljoinbyname xX_CM`p' = xX_MEANS`p' xX_C`p'
            matrix xX_CZM`p' = xX_CM`p' \ STAT`p'
            matrix xX_CZM = xX_CZM \ xX_CZM`p'
         }
      }
      if "`ADD_SIDE'" == "right"               {
         matrix coljoinbyname xX_CM1 = xX_C1 xX_MEANS1
         matrix xX_CZM1 = xX_CM1 \ STAT1
         matrix xX_CZM = xX_CZM1
         forvalues p = 2/`n_p'                 {
            matrix coljoinbyname xX_CM`p' = xX_C`p' xX_MEANS`p'
            matrix xX_CZM`p' = xX_CM`p' \ STAT`p'
            matrix xX_CZM = xX_CZM \ xX_CZM`p'
         }
      }
      local mat "xX_CZM"
   }

}  //  end add_means~=""



local LOCALS "n_colD n_colM ADD_SIDE"
foreach j of local LOCALS   {
   global `j' "``j''"
}

local LOCALS "n_rowD n_rowS n_colM"
foreach j of local LOCALS   {
   forvalues p = 1/`n_p'    {
      global `j'`p' "``j'`p''"
   }
}  

global mat "`mat'"


end
