{smcl}
{* 25dec2026}{...}
{title:Title}

{p 4 8 2}{bf:lushincidence} {hline 2} Lushiku Shock Incidence Model: who pays for an imported cost shock

{title:Syntax}

{p 8 16 2}{cmd:lushincidence} {it:partlist} {ifin}{cmd:,} {opt p:rice(varname)} {opt sh:ock(varname)} [{it:options}]

{synoptset 24}{...}
{synopthdr}
{synoptline}
{synopt:{opt p:rice(varname)}}price paid by the final buyer; required{p_end}
{synopt:{opt sh:ock(varname)}}imported cost per unit, in the same money as the price; required{p_end}
{synopt:{opt lag:s(#)}}periods over which the shock is followed; default 3{p_end}
{synopt:{opt asym:metric}}separate shares for cost rises and cost falls{p_end}
{synopt:{opt instr:ument(varname)}}outside instrument for the cost change (local projection){p_end}
{synopt:{opt cont:rols(varlist)}}further regressors, entered as they are{p_end}
{synopt:{opt hac(#)}}lags allowed for serial correlation; default {it:lags}+2{p_end}
{synopt:{opt tol:erance(#)}}largest gap allowed in the price identity; default 0.0001{p_end}
{synopt:{opt path}}show the cumulated shares period by period{p_end}
{synopt:{opt notab:le}}no output{p_end}
{synopt:{opt l:evel(#)}}confidence level{p_end}
{synoptline}
{p 4 6 2}The data must be {helpb xtset} (panel) or {helpb tsset} (one series). {it:partlist} holds the other parts of the price: taxes less subsidies, margins, freight.{p_end}

{title:Description}

{pstd}The buyer's price is the imported cost plus every other part: P = C + X1 + ... + XJ. When C rises by one unit,
the part that does not reach the buyer must be given up by someone, so

{p 8 8 2}dP/dC + (-dX1/dC) + ... + (-dXJ/dC) = 1.

{pstd}{cmd:lushincidence} estimates each term as a share: {it:buyers} is dP/dC; each part's share is -dXj/dC.
A positive share means the group pays; a negative share means it gains from the shock. The same regressors and sample are
used for every part, so the shares add to one without any constraint.

{pstd}The estimator is a distributed lag in first differences with unit effects. Standard errors are Driscoll-Kraay: they allow
any correlation between units in a period and serial correlation up to {opt hac()} lags. With {opt instrument()}, long
differences over {opt lags()} periods are used and the cost change is instrumented; two lags of the cost change, the price change and
the instrument are included.

{pstd}The command stops if the parts do not add up to the price, because a payer would then be missing.

{title:Limits}

{pstd}The shares are causal only if the cost change is outside the control of the units studied. The command measures who pays at the
till; it does not follow the cost into wages, profits or later prices. It needs data on every part of the price.
In simulations with 264 periods, 95% intervals covered the truth in 90 to 94% of samples: treat borderline results with care.

{title:Examples}

{pstd}Simulated data: buyers pay about 0.85, the State 0.25, and sellers gain 0.10{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set seed 12345}{p_end}
{phang2}{cmd:. set obs 1200}{p_end}
{phang2}{cmd:. gen id = ceil(_n/120)}{p_end}
{phang2}{cmd:. bysort id: gen m = _n}{p_end}
{phang2}{cmd:. xtset id m}{p_end}
{phang2}{cmd:. gen double cost = 50 + 3*sum(rnormal()) if id==1}{p_end}
{phang2}{cmd:. bysort m (id): replace cost = cost[1]}{p_end}
{phang2}{cmd:. bysort id (m): gen double tax = 40 - .25*cost + sum(rnormal(0,.2))}{p_end}
{phang2}{cmd:. bysort id (m): gen double margin = 10 + .10*cost + sum(rnormal(0,.2))}{p_end}
{phang2}{cmd:. gen double price = cost + tax + margin}{p_end}

{pstd}Shares after three periods, period by period{p_end}
{phang2}{cmd:. lushincidence tax margin, price(price) shock(cost) lags(3) path}{p_end}

{pstd}Rises and falls apart{p_end}
{phang2}{cmd:. lushincidence tax margin, price(price) shock(cost) lags(3) asymmetric}{p_end}
{phang2}{cmd:. test [rise]tax = [fall]tax}{p_end}
{phang2}{cmd:. lincom [rise]tax + [rise]margin}{p_end}

{title:Stored results}

{pstd}Scalars: {cmd:e(N)}, {cmd:e(N_g)}, {cmd:e(N_t)}, {cmd:e(lags)}, {cmd:e(hac)}, {cmd:e(maxgap)}, {cmd:e(F_first)} (instrument only).{p_end}
{pstd}Macros: {cmd:e(cmd)}, {cmd:e(cmdline)}, {cmd:e(title)}, {cmd:e(type)}, {cmd:e(price)}, {cmd:e(shock)}, {cmd:e(parts)}, {cmd:e(instrument)}, {cmd:e(controls)}, {cmd:e(vcetype)}.{p_end}
{pstd}Matrices: {cmd:e(b)}, {cmd:e(V)}, {cmd:e(path)}. Function: {cmd:e(sample)}.{p_end}

{title:Author}

{pstd}Eliya C. Lushiku, Department of Economics, Institute of Finance Management, Dar es Salaam. eliya.lushiku@ifm.ac.tz{p_end}

{title:References}

{phang}Driscoll, J. C., and A. C. Kraay. 1998. Consistent covariance matrix estimation with spatially dependent panel data. {it:Review of Economics and Statistics} 80: 549-560.{p_end}
{phang}Jorda, O. 2005. Estimation and inference of impulse responses by local projections. {it:American Economic Review} 95: 161-182.{p_end}
{phang}Weyl, E. G., and M. Fabinger. 2013. Pass-through as an economic tool. {it:Journal of Political Economy} 121: 528-583.{p_end}
