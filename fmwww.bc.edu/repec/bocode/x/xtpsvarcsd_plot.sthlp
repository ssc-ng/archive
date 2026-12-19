{smcl}
{* *! version 1.0.0  16dec2026}{...}
{vieweralsosee "xtpsvarcsd" "help xtpsvarcsd"}{...}
{vieweralsosee "xtpsvarcsd csd" "help xtpsvarcsd_csd"}{...}
{vieweralsosee "xtpsvarcsd lagsel" "help xtpsvarcsd_lagsel"}{...}
{vieweralsosee "xtpsvarcsd factors" "help xtpsvarcsd_factors"}{...}
{vieweralsosee "xtpsvarcsd pool" "help xtpsvarcsd_pool"}{...}
{vieweralsosee "xtpsvarcsd fmvar" "help xtpsvarcsd_fmvar"}{...}
{vieweralsosee "xtpsvarcsd svar" "help xtpsvarcsd_svar"}{...}
{vieweralsosee "xtpsvarcsd proxy" "help xtpsvarcsd_proxy"}{...}
{vieweralsosee "xtpsvarcsd causality" "help xtpsvarcsd_causality"}{...}
{vieweralsosee "xtpsvarcsd hbayes" "help xtpsvarcsd_hbayes"}{...}
{vieweralsosee "xtpsvarcsd s4" "help xtpsvarcsd_s4"}{...}
{vieweralsosee "xtpsvarcsd index" "help xtpsvarcsd_index"}{...}
{vieweralsosee "xtpsvarcsd tvp" "help xtpsvarcsd_tvp"}{...}
{vieweralsosee "xtpsvarcsd table" "help xtpsvarcsd_table"}{...}
{vieweralsosee "xtpsvarcsd methods" "help xtpsvarcsd_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf" "help irf"}{...}
{viewerjumpto "Syntax" "xtpsvarcsd_plot##syntax"}{...}
{viewerjumpto "Description" "xtpsvarcsd_plot##description"}{...}
{viewerjumpto "Examples" "xtpsvarcsd_plot##examples"}{...}
{viewerjumpto "References" "xtpsvarcsd_plot##references"}{...}
{viewerjumpto "Author" "xtpsvarcsd_plot##author"}{...}
{viewerjumpto "Also see" "xtpsvarcsd_plot##alsosee"}{...}
{title:Title}

{p2colset 5 27 29 2}{...}
{p2col:{bf:xtpsvarcsd plot} {hline 2}}Graphs after xtpsvarcsd{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help xtpsvarcsd:overview} {c |} {help xtpsvarcsd_csd:csd} {c |} {help xtpsvarcsd_lagsel:lagsel} {c |} {help xtpsvarcsd_factors:factors} {c |} {help xtpsvarcsd_pool:pool} {c |} {help xtpsvarcsd_fmvar:fmvar} {c |} {help xtpsvarcsd_svar:svar} {c |} {help xtpsvarcsd_proxy:proxy} {c |}
  {help xtpsvarcsd_causality:causality} {c |} {help xtpsvarcsd_hbayes:hbayes} {c |} {help xtpsvarcsd_s4:s4} {c |} {help xtpsvarcsd_index:index} {c |} {help xtpsvarcsd_tvp:tvp} {c |} {bf:plot} {c |} {help xtpsvarcsd_table:table} {c |} {help xtpsvarcsd_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}


{p 8 16 2}
{cmd:xtpsvarcsd plot} [{it:type}] [{cmd:,} {it:options}]

{synoptset 14 tabbed}{...}
{synopthdr:type}
{synoptline}
{synopt:{cmd:irf}}impulse responses; after every estimation subcommand (default){p_end}
{synopt:{cmd:fevd}}variance decomposition; {cmd:svar}, {cmd:proxy}{p_end}
{synopt:{cmd:coef}}unit coefficients and their average; {cmd:fmvar}, {cmd:pool}, {cmd:proxy}, {cmd:hbayes}{p_end}
{synopt:{cmd:factors}}estimated factors; {cmd:fmvar}, {cmd:hbayes}{p_end}
{synopt:{cmd:ic}}factor criteria; {cmd:fmvar}{p_end}
{synopt:{cmd:lambda}}loadings on the common shocks; {cmd:svar}{p_end}
{synopt:{cmd:shocks}}common shocks over time; {cmd:svar}{p_end}
{synopt:{cmd:fitted}}responses at two values of a covariate; {cmd:svar}{p_end}
{synopt:{cmd:hd}}historical decomposition; {cmd:hbayes}{p_end}
{synopt:{cmd:prob}}heat maps of the restriction probabilities; {cmd:s4}{p_end}
{synopt:{cmd:theta}}coefficients over time; {cmd:index}, {cmd:tvp}{p_end}
{synopt:{cmd:forecast}}forecasts with recent data; {cmd:index}, {cmd:tvp}{p_end}
{synopt:{cmd:turning}}turning-point probabilities; {cmd:index}, {cmd:tvp}{p_end}
{synopt:{cmd:chain}}trace of the sampler; {cmd:hbayes}, {cmd:s4}, {cmd:index}{p_end}
{synoptline}
{p2colreset}{...}

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt sh:ocks(list)}}shocks to draw, by name or number{p_end}
{synopt:{opt resp:onses(list)}}responses (variables) to draw{p_end}
{synopt:{opt comp:onent(name)}}{cmd:composite}, {cmd:common}, {cmd:idiosyncratic} or {cmd:all} after {cmd:svar}; {cmd:di}, {cmd:csh}, {cmd:si} with {cmd:prob}{p_end}
{synopt:{opt band:s(name)}}{cmd:boot}, {cmd:mgse} or {cmd:mgpc} after {cmd:proxy}{p_end}
{synopt:{opt unitl:ines}}add the response of each unit{p_end}
{synopt:{opt unit(list)}}units for {cmd:hd} and {cmd:forecast}{p_end}
{synopt:{opt ind:exes(list)}}indexes for {cmd:theta}; covariate for {cmd:fitted}{p_end}
{synopt:{opt st:ep(#)}}horizon for {cmd:turning}{p_end}
{synopt:{opt hist:ory(#)}}periods of data before the forecasts; default 24{p_end}
{synopt:{opt pal:ette(name)}}colours of the {cmd:prob} heat maps: {cmd:blues} (default), {cmd:parula} or {cmd:grays}{p_end}
{synopt:{opt ti:tle(text)}}title of the figure{p_end}
{synopt:{opt name(name)}}graph name; default {cmd:xtpsv_}{it:type}{p_end}
{synopt:{opt exp:ort(filename)}}export the graph; the suffix sets the format{p_end}
{synopt:{opt col:s(#)}}number of columns of panels{p_end}
{synopt:{opt maxp:anels(#)}}largest number of panels; default 16{p_end}
{synopt:{opt ycom:mon}}the same vertical axis in all panels{p_end}
{synopt:{it:twoway_options}}passed to each panel{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Description}


{pstd}
{cmd:xtpsvarcsd plot} draws the results of the last {cmd:xtpsvarcsd} estimation. Responses are in rows and shocks in columns. Heat maps use a sequential blue scale by default; see {opt palette()}.



{marker examples}{...}
{title:Examples}


{phang2}{cmd:. xtpsvarcsd svar y1 y2, ident(short)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf, component(all)}{p_end}
{phang2}{cmd:. xtpsvarcsd plot irf, shocks(y1) unitlines export("figure1.png")}{p_end}
{phang2}{cmd:. xtpsvarcsd plot fevd}{p_end}

{marker references}{...}
{title:References}

{phang}
Pedroni, P. 2013. Structural panel VARs. {it:Econometrics} 1(2): 180-206. {browse "https://doi.org/10.3390/econometrics1020180"}

{phang}
Empting, L., S. {c O:}zt{c u:}rk, S. Maxand, and K. Wagner. 2026. Inference in panel SVARs with two-way dependence. arXiv:2610.11898. {browse "https://arxiv.org/abs/2610.11898"}

{marker author}{...}
{title:Author}

{pstd}Dr Merwan Roudane{break}
Email: {browse "mailto:merwanroudane920@gmail.com":merwanroudane920@gmail.com}{break}
GitHub: {browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Overview: {help xtpsvarcsd}{p_end}
{psee}Before estimation: {help xtpsvarcsd_csd:csd}, {help xtpsvarcsd_lagsel:lagsel}, {help xtpsvarcsd_factors:factors}{p_end}
{psee}Estimation and tests: {help xtpsvarcsd_pool:pool}, {help xtpsvarcsd_fmvar:fmvar}, {help xtpsvarcsd_svar:svar}, {help xtpsvarcsd_proxy:proxy}, {help xtpsvarcsd_causality:causality}{p_end}
{psee}Bayesian models: {help xtpsvarcsd_hbayes:hbayes}, {help xtpsvarcsd_s4:s4}, {help xtpsvarcsd_index:index}, {help xtpsvarcsd_tvp:tvp}{p_end}
{psee}After estimation: {bf:plot}, {help xtpsvarcsd_table:table}{p_end}
{psee}Formulas: {help xtpsvarcsd_methods:methods}{p_end}
{psee}Online: {manhelp xtset XT}, {manhelp var TS}, {manhelp irf TS}{p_end}
