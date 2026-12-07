{smcl}
{* *! version 1.0.0  04dec2026}{...}
{vieweralsosee "xtptr (overview)" "help xtptr"}{...}
{vieweralsosee "xtptr methods" "help xtptr_methods"}{...}
{vieweralsosee "xtptr postestimation" "help xtptr_postestimation"}{...}
{vieweralsosee "xtptrplot (graphs)" "help xtptrplot"}{...}
{viewerjumpto "Description" "xtptr_postestimation##description"}{...}
{viewerjumpto "estat continuity" "xtptr_postestimation##continuity"}{...}
{viewerjumpto "estat ic" "xtptr_postestimation##ic"}{...}
{viewerjumpto "estat regimes" "xtptr_postestimation##regimes"}{...}
{viewerjumpto "predict" "xtptr_postestimation##predict"}{...}
{viewerjumpto "Examples" "xtptr_postestimation##examples"}{...}
{viewerjumpto "Stored results" "xtptr_postestimation##results"}{...}
{viewerjumpto "Author" "xtptr_postestimation##author"}{...}
{viewerjumpto "Also see" "xtptr_postestimation##alsosee"}{...}
{title:Title}

{p2colset 5 29 31 2}{...}
{p2col:{bf:xtptr postestimation} {hline 2}}Postestimation tools for {helpb xtptr}{p_end}
{p2colreset}{...}

{pstd}
{it:Pages:} {help xtptr:overview} {c |} {help xtptr_methods:methods} {c |} {bf:postestimation} {c |} {help xtptrplot:graphs}
{p_end}


{marker description}{...}
{title:Description}

{pstd}
After {cmd:xtptr}, the following commands are available:

{synoptset 20}{...}
{p2coldent:Command}Description{p_end}
{synoptline}
{synopt:{helpb xtptr_postestimation##continuity:estat continuity}}kink against jump: is the regression function continuous at the threshold?{p_end}
{synopt:{helpb xtptr_postestimation##ic:estat ic}}information criteria for the number of thresholds{p_end}
{synopt:{helpb xtptr_postestimation##regimes:estat regimes}}share of units in each regime by period{p_end}
{synopt:{helpb xtptr_postestimation##predict:predict}}linear index, fixed effects, residuals, regime{p_end}
{synopt:{helpb xtptrplot}}graphs{p_end}
{synopt:{helpb test}, {helpb lincom}, {helpb nlcom}}tests on {cmd:e(b)}, for example equality of regime coefficients{p_end}
{synoptline}

{pstd}
None of these commands changes the estimates in memory.


{marker continuity}{...}
{title:estat continuity}

{p 8 15 2}
{cmd:estat} {cmdab:cont:inuity} [{cmd:,} {opt reps(#)} {opt boot:strap(wild|wildcluster)} {opt bw:eight(type)} {opt seed(#)}]

{pstd}
Available after {cmd:xtptr ..., kink()}. The command compares the fitted kink model with the
jump model y = u_i + b x + d_0 1(x>g) + d_1 x 1(x>g) + z'c + e, fitted over
the same grid. It reports sup-LR = N_eff(S_kink - S_jump)/S_jump, with a bootstrap
p-value from data generated under the fitted kink model. A small p-value rejects continuity:
the effect of x has a jump at the threshold, not only a change of slope.

{pstd}
Hansen (2017, Sec. 2) notes that a formal test of continuity is an open problem. This test
extends the robust approach of Hidalgo, Lee and Seo (2019) to the fixed-effects panel. It is
a research extension and is labelled as such; see {help xtptr_methods##continuity:methods}.

{phang}
{opt reps(#)} sets the bootstrap replications; default 499.

{phang}
{opt bootstrap()} and {opt bweight()} default to the settings of the kink fit.

{phang}
{opt seed(#)} sets the random-number seed.


{marker ic}{...}
{title:estat ic}

{p 8 15 2}
{cmd:estat ic}

{pstd}
Shows SSR, log sigma2, and IC(m) = log(SSR_m/N_eff) + lambda kr(m+1)/N_eff for
m = 0, ..., {opt maxth()} (or {opt thnum()}), for BIC, AIC, HQ, BIC2 and BIC3
(Gonzalo and Pitarakis 2002, eqs. 27-29). It marks the minimum of the criterion
given in {opt select()} (BIC otherwise).


{marker regimes}{...}
{title:estat regimes}

{p 8 15 2}
{cmd:estat} {cmdab:reg:imes}

{pstd}
Shows, for each period, the share of units in each regime, as in Table 4 of Hansen (1999).
Movement between regimes over time shows how the threshold variable evolves.


{marker predict}{...}
{title:predict}

{p 8 16 2}
{cmd:predict} {dtype} {newvar} {ifin} [{cmd:,} {it:statistic}]

{synoptset 14}{...}
{p2coldent:{it:statistic}}Description{p_end}
{synoptline}
{synopt:{opt xb}}linear index without the fixed effects; the default{p_end}
{synopt:{opt ue}}u_i + e_it = y - xb{p_end}
{synopt:{opt u}}fixed effect u_i: unit mean of ue over the estimation sample{p_end}
{synopt:{opt e}}idiosyncratic residual e_it = ue - u{p_end}
{synopt:{opt reg:ime}}regime of each observation (1, ..., m+1); kink model: 1 below g, 2 above{p_end}
{synoptline}
{p 4 6 2}With {opt absorb()} only {opt xb}, {opt ue} and {opt regime} are available.{p_end}


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. use xtptr_invest, clear}{p_end}
{phang2}{cmd:. xtset id year}{p_end}
{phang2}{cmd:. gen q1 = L.q}{p_end}
{phang2}{cmd:. gen q2 = q1^2}{p_end}
{phang2}{cmd:. gen q3 = q1^3}{p_end}
{phang2}{cmd:. gen d1 = L.debt}{p_end}
{phang2}{cmd:. gen qd1 = q1*d1}{p_end}
{phang2}{cmd:. gen c1 = L.cf}{p_end}

{phang2}{cmd:. xtptr inv q1 q2 q3 d1 qd1, rx(c1) qx(d1) select(bic) maxth(3) reps(0)}{p_end}
{phang2}{cmd:. estat ic}{p_end}
{phang2}{cmd:. estat regimes}{p_end}
{phang2}{cmd:. test [Regime1]c1 = [Regime2]c1}{p_end}
{phang2}{cmd:. predict reg, regime}{p_end}
{phang2}{cmd:. predict eh, e}{p_end}

{phang2}{cmd:. xtptr inv d1 c1, kink(q1) reps(199) seed(2)}{p_end}
{phang2}{cmd:. estat continuity, reps(199) seed(4)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}{cmd:estat continuity} stores in {cmd:r()}:

{synoptset 18 tabbed}{...}
{synopt:{cmd:r(supLR)}}sup-LR statistic{p_end}
{synopt:{cmd:r(p)}}bootstrap p-value{p_end}
{synopt:{cmd:r(cv90)}, {cmd:r(cv95)}, {cmd:r(cv99)}}bootstrap critical values{p_end}
{synopt:{cmd:r(gamma_kink)}, {cmd:r(gamma_jump)}}threshold of each fit{p_end}
{synopt:{cmd:r(ssr_kink)}, {cmd:r(ssr_jump)}}minimised SSR of each model{p_end}
{synopt:{cmd:r(reps)}}replications{p_end}
{synopt:{cmd:r(bootstrap)}, {cmd:r(bweight)}}bootstrap settings{p_end}
{synopt:{cmd:r(profile)}}grid, SSR of the kink model, SSR of the jump model{p_end}
{synopt:{cmd:r(bootLR)}}bootstrap draws{p_end}

{pstd}{cmd:estat ic} stores {cmd:r(IC)} and {cmd:r(m_}{it:crit}{cmd:)}; {cmd:estat regimes} stores {cmd:r(regshare)}.


{marker author}{...}
{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}


{marker alsosee}{...}
{title:Also see}

{psee}
xtptr pages: {help xtptr:overview}, {help xtptr_methods:methods},
{help xtptr_postestimation:postestimation}, {help xtptrplot:xtptrplot (graphs)}
{p_end}
{psee}
Stata: {help estat}, {help predict}, {help test}
{p_end}
