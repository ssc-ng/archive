{smcl}
{* *! version 1.0.0  02dec2026}{...}
{vieweralsosee "xtfeqiv" "help xtfeqiv"}{...}
{vieweralsosee "xtfeqiv methods" "help xtfeqiv_methods"}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col:{bf:xtfeqivplot} {hline 2}}Journal-style graphs after {helpb xtfeqiv}{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 19 2}
{cmd:xtfeqivplot} [{it:types}] [{cmd:,} {opt q:uantile(#)} {opt var:iables(names)}
{opt l:evel(#)} {opt name(stub)} {opt exp:ort(filestub)} {opt wid:th(#)} {opt sch:eme(name)}
{opt nodraw}]

{pstd}
{it:types}: {cmd:coef}, {cmd:compare}, {cmd:weights}, {cmd:tradeoff}, {cmd:sprofile},
{cmd:objective}, {cmd:density}, {cmd:all} (default).


{title:Description}

{pstd}
{cmd:xtfeqivplot} draws the graphs of Arellano, Higgins and Weidner (2026) from the results of
{helpb xtfeqiv}.  Colour code: FE grey, MJ cranberry/navy band, JK green, SPJ red, FE-QR ignoring
endogeneity orange.  Each type is a named graph ({it:stub}{cmd:_coef}, ...); {cmd:all} also builds
{it:stub}{cmd:_dashboard}.  {opt export()} writes PNG files.

{phang}{cmd:coef}: quantile process theta(tau) for FE, MJ (with confidence band), JK, SPJ and, with
IV, the inconsistent FE-QR (cf. Table 4 of the paper).{p_end}
{phang}{cmd:compare}: all estimators with intervals at one quantile.{p_end}
{phang}{cmd:weights}: the weights w^FE, w^MJ, w^JK against the rank q, their first differences, and
the kernel h_T(tau,w) (the paper's Figures 1-2; MJ behaves like a higher-order kernel).{p_end}
{phang}{cmd:tradeoff}: tau(1-tau)+M_2(w^JK(S)) against S (Figure 4; zero means first-order bias
removed) and the variance inflation b_T of MJ and JK against S (Section 4.3).{p_end}
{phang}{cmd:sprofile}: MJ and JK estimates against S with the MJ interval (Figure 5); requires
{cmd:xtfeqiv ..., sprofile}.{p_end}
{phang}{cmd:objective}: inverse-QR objective (gamma'W gamma)^(1/2) against the endogenous coefficient
(one endogenous regressor).{p_end}
{phang}{cmd:density}: densities at the quantile f_i and the sorted fixed effects alpha_i.{p_end}


{title:Examples}

{phang2}{cmd:. xtfeqiv y w (x = z), quantile(10(20)90) jk sprofile}{p_end}
{phang2}{cmd:. xtfeqivplot}{p_end}
{phang2}{cmd:. xtfeqivplot weights tradeoff, quantile(30)}{p_end}
{phang2}{cmd:. xtfeqivplot all, export(results/fig) width(2400)}{p_end}


{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":https://github.com/merwanroudane}
{p_end}
