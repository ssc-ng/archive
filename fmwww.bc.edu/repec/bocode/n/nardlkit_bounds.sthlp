{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_symmetry" "help nardlkit_symmetry"}{...}
{vieweralsosee "nardlkit_multipliers" "help nardlkit_multipliers"}{...}
{vieweralsosee "nardlkit_analysis" "help nardlkit_analysis"}{...}
{vieweralsosee "nardlkit_tools" "help nardlkit_tools"}{...}
{vieweralsosee "nardlkit_innov" "help nardlkit_innov"}{...}
{vieweralsosee "nardlkit_protocol" "help nardlkit_protocol"}{...}
{vieweralsosee "nardlkit_diagnostics" "help nardlkit_diagnostics"}{...}
{vieweralsosee "nardlkit_simulate" "help nardlkit_simulate"}{...}
{vieweralsosee "nardlkit_postestimation" "help nardlkit_postestimation"}{...}
{vieweralsosee "nardlkitplot" "help nardlkitplot"}{...}
{vieweralsosee "nardlkit_methods" "help nardlkit_methods"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "[TS] tsset" "help tsset"}{...}
{viewerjumpto "Syntax" "nardlkit_bounds##syntax"}{...}
{viewerjumpto "Description" "nardlkit_bounds##description"}{...}
{viewerjumpto "Decision table" "nardlkit_bounds##decision"}{...}
{viewerjumpto "Remarks" "nardlkit_bounds##remarks"}{...}
{viewerjumpto "Examples" "nardlkit_bounds##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_bounds##stored"}{...}
{viewerjumpto "References" "nardlkit_bounds##references"}{...}
{viewerjumpto "Also see" "nardlkit_bounds##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit bounds} {hline 2}}Bounds tests for a levels relation{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {bf:bounds} {c |} {help nardlkit_symmetry:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit bounds} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{opt r:eps(#)}}draws for the critical values; default 20000{p_end}
{synopt:{opt boot:strap(#)}}bootstrap replications; default 0{p_end}
{synopt:{opt bt:ype(type)}}{cmd:iid} (default), {cmd:wild} or {cmd:block}{p_end}
{synopt:{opt bl:ock(#)}}block length; default T^(1/3){p_end}
{synopt:{opt res:iduals(type)}}{cmd:unrestricted} (default) or {cmd:restricted}{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}

{marker description}{...}
{title:Description}

{pstd}
The two tests used by Shin, Yu, and Greenwood-Nimmo (2014). {bf:F}: the coefficients of all lagged levels are zero (Pesaran, Shin, and Smith 2001). {bf:t}: the coefficient of the lagged {it:depvar} is zero.{p_end}

{pstd}
Critical values are simulated for your sample size and case, for I(0) and for I(1) regressors. Partial sums depend on each other, so the count k is ambiguous: results are shown with k equal to the number of original variables (conservative, larger critical values) and with k equal to the number of partial sums (liberal), as in Shin, Yu, and Greenwood-Nimmo (2014).{p_end}

{pstd}
The tests always use the one-step equation with classical variance, also after {opt twostep} or {opt vce(hac)}.{p_end}

{marker decision}{...}
{title:Decision table}

{p2colset 5 30 32 2}{...}
{p2col:F and t reject}levels relation{p_end}
{p2col:F rejects, t does not}degenerate: the lagged {it:depvar} plays no role{p_end}
{p2col:F does not reject}no levels relation{p_end}
{p2colreset}{...}

{marker remarks}{...}
{title:Remarks}

{pstd}
Both null hypotheses say that {it:depvar} has a unit root. If it is in fact I(0), F and t reject whether or not {it:x} matters, so check its order first with {helpb nardlkit_tools:nardlkit unitroot}.{p_end}

{pstd}
Partial sums are not ordinary I(1) regressors, and no published table covers them; the bootstrap is the safer guide.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit bounds, seed(1)}{p_end}
{phang2}{cmd:. nardlkit bounds, bootstrap(999) seed(1)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(F), r(t)}}statistics{p_end}
{synopt:{cmd:r(k_cons), r(k_lib)}}the two counts of k{p_end}
{synopt:{cmd:r(dcode_boot)}}decision from the bootstrap: 1 levels relation, 3 degenerate, 4 none{p_end}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(cv_cons), r(cv_lib)}}critical values and p-values{p_end}
{synopt:{cmd:r(p_boot), r(cv_boot)}}bootstrap results{p_end}
{synopt:{cmd:r(draws)}}bootstrap statistics{p_end}

{marker references}{...}
{title:References}

{phang}Pesaran, M. H., Y. Shin, and R. J. Smith. 2001. Bounds testing approaches to the analysis of level relationships. {it:Journal of Applied Econometrics} 16: 289-326.{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_symmetry}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
