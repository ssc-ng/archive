{smcl}
{* *! version 1.0.0  23dec2026}{...}
{vieweralsosee "nardlkit" "help nardlkit"}{...}
{vieweralsosee "nardlkit_bounds" "help nardlkit_bounds"}{...}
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
{viewerjumpto "Syntax" "nardlkit_symmetry##syntax"}{...}
{viewerjumpto "Description" "nardlkit_symmetry##description"}{...}
{viewerjumpto "Bootstrap schemes" "nardlkit_symmetry##schemes"}{...}
{viewerjumpto "Examples" "nardlkit_symmetry##examples"}{...}
{viewerjumpto "Stored results" "nardlkit_symmetry##stored"}{...}
{viewerjumpto "References" "nardlkit_symmetry##references"}{...}
{viewerjumpto "Also see" "nardlkit_symmetry##alsosee"}{...}
{title:Title}

{p2colset 5 28 30 2}{...}
{p2col:{bf:nardlkit symmetry} {hline 2}}Tests of long-run and short-run symmetry{p_end}
{p2colreset}{...}

{pstd}{it:Pages:} {help nardlkit:overview} {c |} {help nardlkit_bounds:bounds} {c |} {bf:symmetry} {c |} {help nardlkit_multipliers:multipliers} {c |} {help nardlkit_analysis:analysis} {c |} {help nardlkit_tools:tools} {c |} {help nardlkit_innov:innovations} {c |} {help nardlkit_protocol:protocol} {c |} {help nardlkit_diagnostics:diagnostics} {c |} {help nardlkit_simulate:simulate} {c |} {help nardlkit_postestimation:postestimation} {c |} {help nardlkitplot:graphs} {c |} {help nardlkit_methods:methods}{p_end}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:nardlkit symmetry} [{cmd:,} {it:options}]{p_end}

{synoptset 30}{...}
{synopt:{opt boot:strap(#)}}bootstrap replications; default 0{p_end}
{synopt:{opt met:hod(gs|syg|cho)}}published bootstrap scheme; default {cmd:gs}{p_end}
{synopt:{opt bt:ype(type)}}{cmd:wild}, {cmd:iid} or {cmd:block}; overrides the scheme{p_end}
{synopt:{opt res:iduals(type)}}{cmd:restricted} or {cmd:unrestricted}; overrides the scheme{p_end}
{synopt:{opt n:ull(own|ardl)}}{cmd:own}: impose each hypothesis in turn; {cmd:ardl}: impose the linear ARDL{p_end}
{synopt:{opt bl:ock(#)}}block length{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}

{marker description}{...}
{title:Description}

{pstd}
Wald tests of: equal long-run coefficients; equal sums of the short-run coefficients; equal short-run coefficients at each lag; equal impact effects; and long-run and lag-by-lag symmetry together.{p_end}

{pstd}
With several variables in {opt asymmetric()} the first table tests all of them jointly, and a second table repeats every test for {bf:one variable at a time}. With q = 1 the three short-run tests coincide, and the second table shows them once.{p_end}

{pstd}
With a trend in the model (cases 4 and 5) two more statistics appear, based on the {it:primitive} long-run estimator of Cho (2026). They have no chi-squared limit, so they need {opt bootstrap()}; {cmd:method(cho)} is the residual bootstrap of that article.{p_end}

{pstd}
Without a trend the long-run test can reject only because {it:depvar} drifts. See {helpb nardlkit_protocol:nardlkit drift}.{p_end}

{marker schemes}{...}
{title:Bootstrap schemes}

{pstd}
Shin, Yu, and Greenwood-Nimmo (2014, sec. 9.3, p. 297) find that the long-run Wald test rejects too often when the error correction is slow and T is at most 100, and they suggest empirical p-values from a bootstrap. They do not spell out a scheme for the Wald tests; they do so for the bounds test, in sec. 9.2.{p_end}

{synoptset 30}{...}
{synopt:{cmd:method(gs)}}Golitsis and Szamosi (2026): recursive wild bootstrap, residuals of the restricted model, each null imposed{p_end}
{synopt:{cmd:method(syg)}}the 2014 scheme carried over to the Wald tests: coefficients of the restricted model, i.i.d. draws from the residuals of the {it:unrestricted} model, draws with rho > -0.0001 replaced (footnote 17){p_end}
{synopt:{cmd:method(cho)}}Cho (2026): i.i.d. draws, linear ARDL imposed{p_end}

{pstd}
In simulations with T = 100 and rho = -0.05 the long-run test at 5% rejected a true null in 17.7% of the samples with chi-squared p-values, 5.2% with {cmd:syg} and 5.6% with {cmd:gs}. The authors' own choice in 2014 was another route: the bootstrap interval of the difference between the two multipliers, which {helpb nardlkit_multipliers:nardlkit multipliers} gives.{p_end}

{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nardlkit simulate, design(syg) obs(200) seed(3) clear}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x)}{p_end}
{phang2}{cmd:. nardlkit symmetry, bootstrap(999) seed(1)}{p_end}
{phang2}{cmd:. nardlkit symmetry, bootstrap(999) method(syg) seed(1)}{p_end}
{phang2}{cmd:. nardlkit y, asymmetric(x) case(5)}{p_end}
{phang2}{cmd:. nardlkit symmetry, bootstrap(999) method(cho) seed(1)}{p_end}

{marker stored}{...}
{title:Stored results}

{pstd}{ul:Scalars}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(W_lr), r(p_lr), r(pb_lr)}}long run: statistic, p, bootstrap p{p_end}
{synopt:{cmd:r(W_sr), r(p_sr), r(pb_sr)}}short run, sums{p_end}

{pstd}{ul:Macros}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(boot)}}scheme, draws, null and residuals{p_end}

{pstd}{ul:Matrices}{p_end}
{synoptset 24}{...}
{synopt:{cmd:r(tests)}}joint tests{p_end}
{synopt:{cmd:r(byvar)}}tests for each variable{p_end}
{synopt:{cmd:r(draws)}}bootstrap statistics{p_end}

{marker references}{...}
{title:References}

{phang}Cho, J. S. 2026. Estimation and inference of nonlinear autoregressive distributed lag models with time trend by ordinary least squares. {it:Econometric Theory}. doi 10.1017/S0266466626100590{p_end}

{phang}Golitsis, P., and L. T. Szamosi. 2026. Distorted asymmetry inference in NARDL models with a stationary forcing variable: Evidence from global supply chain pressures and U.S. freight prices. {it:Econometrics} 14, 52. doi 10.3390/econometrics14040052{p_end}

{phang}Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt}, ed. R. C. Sickles and W. C. Horrace, 281-314. Springer. doi 10.1007/978-1-4899-8008-3_9{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}Pages: {helpb nardlkit}, {helpb nardlkit_bounds}, {helpb nardlkit_multipliers}, {helpb nardlkit_analysis}, {helpb nardlkit_tools}, {helpb nardlkit_innov}, {helpb nardlkit_protocol}, {helpb nardlkit_diagnostics}, {helpb nardlkit_simulate}, {helpb nardlkit_postestimation}, {helpb nardlkitplot}, {helpb nardlkit_methods}{p_end}

{title:Author}

{pstd}Dr Merwan Roudane, merwanroudane920@gmail.com,
{browse "https://github.com/merwanroudane":github.com/merwanroudane}{p_end}
