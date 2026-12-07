{smcl}
{* *! version 1.1.3  06dec2026}{...}
{vieweralsosee "pertcpm" "help pertcpm"}{...}
{title:Title}

{phang}
{bf:invmodel} {hline 2} Inventory models for one item or for every item, firm or country in a dataset


{title:Syntax}

{p 8 16 2}{cmd:invmodel} {it:subcommand} {ifin}{cmd:,} {it:options}

{synoptset 14}{...}
{p2col:{it:subcommand}}model{p_end}
{p2line}
{p2col:{cmd:eoq}}economic order quantity, with pack sizes and sensitivity analysis{p_end}
{p2col:{cmd:epq}}economic production quantity{p_end}
{p2col:{cmd:backorder}}EOQ with planned shortages{p_end}
{p2col:{cmd:discount}}all-units or incremental quantity discounts{p_end}
{p2col:{cmd:rop}}reorder point and safety stock (cycle service level or fill rate){p_end}
{p2col:{cmd:qr}}(Q, R) continuous-review policy (shortage cost or fill rate){p_end}
{p2col:{cmd:periodic}}periodic-review order-up-to policy{p_end}
{p2col:{cmd:newsvendor}}single-period model (normal, uniform, Poisson demand){p_end}
{p2col:{cmd:multiitem}}multi-item EOQ under a shared storage or budget constraint{p_end}
{p2col:{cmd:abc}}ABC (Pareto) classification by usage value{p_end}
{p2col:{cmd:xyz}}XYZ classification by demand variability{p_end}
{p2line}

{p 4 4 2}Full syntax of each subcommand:

{p 8 16 2}{cmd:invmodel eoq} {ifin}{cmd:,} {opt d:emand()} {opt order:cost()} {c -(}{opt hold:cost()} | {opt holdr:ate()} {opt pr:ice()}{c )-}
[{opt lead:time()} {opt days(#)} {opt saf:ety()} {opt pack:size()} {opt quan:tity(#)} {opt sens:itivity} {opt gr:aph} {opt saw:tooth} {it:dataset_options}]{p_end}

{p 8 16 2}{cmd:invmodel epq} {ifin}{cmd:,} {opt d:emand()} {opt prod:uction()} {opt setup:cost()} {opt hold:cost()} [{opt days(#)} {opt gr:aph} {it:dataset_options}]{p_end}

{p 8 16 2}{cmd:invmodel backorder} {ifin}{cmd:,} {opt d:emand()} {opt order:cost()} {opt hold:cost()} {opt short:cost()} [{opt days(#)} {opt gr:aph} {it:dataset_options}]{p_end}

{p 8 16 2}{cmd:invmodel discount}{cmd:,} {opt d:emand(#)} {opt order:cost(#)} {opt break:s(numlist)} {opt price:s(numlist)}
{c -(}{opt holdr:ate(#)} | {opt hold:cost(#)}{c )-} [{opt incr:emental} {opt gr:aph}]{p_end}

{p 8 16 2}{cmd:invmodel rop} {ifin}{cmd:,} {opt dm:ean()} {opt dsd()} {opt lead:time()} [{opt ltsd()} {c -(}{opt serv:ice()} | {opt fill:rate()}{c )-} {opt quan:tity()} {it:dataset_options}]{p_end}

{p 8 16 2}{cmd:invmodel qr} {ifin}{cmd:,} {opt d:emand()} {opt order:cost()} {opt hold:cost()} {opt ltdm:ean()} {opt ltdsd()} {c -(}{opt short:cost()} | {opt fill:rate()}{c )-} [{it:dataset_options}]{p_end}

{p 8 16 2}{cmd:invmodel periodic} {ifin}{cmd:,} {opt dm:ean()} {opt dsd()} {opt review()} {opt lead:time()} [{opt ltsd()} {c -(}{opt serv:ice()} | {opt fill:rate()}{c )-} {opt hold:cost()} {it:dataset_options}]{p_end}

{p 8 16 2}{cmd:invmodel newsvendor}{cmd:,} {opt pr:ice()} {opt cost()} [{opt salv:age()} {opt short:age()}] {c -(}{opt norm:al(mean sd)} | {opt unif:orm(low high)} | {opt pois:son(mean)}{c )-}{p_end}
{p 8 16 2}{cmd:invmodel newsvendor} {ifin}{cmd:,} {opt pr:ice()} {opt cost()} {opt mean()} {opt sd()} [{opt salv:age()} {opt short:age()}] {it:dataset_options}{p_end}

{p 8 16 2}{cmd:invmodel multiitem} {ifin}{cmd:,} {opt d:emand(varname)} {opt order:cost()} {opt hold:cost()} {opt unit:use()} {opt cap:acity()} {opt gen:erate(stub)}
[{opt type(max|average)} {opt by(varname)} {opt frame(name)} {opt replace}]{p_end}

{p 8 16 2}{cmd:invmodel abc} {ifin}{cmd:,} {c -(}{opt val:ue(varname)} | {opt usage(varname)} {opt unit:cost(varname)}{c )-}
[{opt cut:offs(# #)} {opt by(varname)} {opt frame(name)} {opt gen:erate(stub)} {opt replace} {opt gr:aph}]{p_end}

{p 8 16 2}{cmd:invmodel xyz} {ifin}{cmd:,} {opt dem:and(varname)} {opt item(varlist)} [{opt cut:offs(# #)} {opt gen:erate(stub)} {opt replace}]{p_end}

{p 4 4 2}
{it:dataset_options} are {opt gen:erate(stub)}, {opt replace}, {opt by(varname)} and {opt frame(name)}. All subcommands
accept {opt f:ormat(%fmt)}, and those with graphs accept {opt graphopts()}. Requires Stata 16 or newer.


{title:Description}

{pstd}
{cmd:invmodel} covers the inventory models of operations research, production and operations management, and
supply-chain courses, from the classical EOQ to stochastic review policies. Every subcommand except
{cmd:discount} works in two modes.

{phang2}
{it:Report mode} (no {cmd:generate()}): parameters are numbers. {cmd:invmodel} prints a full report and, where
relevant, draws cost curves and inventory profiles.

{phang2}
{it:Dataset mode} ({cmd:generate(}{it:stub}{cmd:)}): each parameter may be a number, a numeric variable or a numeric
expression such as {cmd:holdcost(.22*price)}. The model is solved for every observation: each stock-keeping unit of
a firm, each firm in an enterprise survey, or each country in a panel. Results are saved as {it:stub}{cmd:_*}
variables, overall totals are reported, and with {opt by()} the group totals (per firm, sector or country) are
written to a frame (default {cmd:invmodel_results}). All computations are vectorised or written in Mata, so they
scale to hundreds of thousands of items. Observations with invalid inputs get missing results and are counted
in a note, so they never stop the run.

{dlgtab:Models}

{phang}{cmd:eoq}: Q* = sqrt(2DS/H), with orders per year, cycle time ({opt days()} working days per year), costs and the
reorder point. {opt packsize()} rounds the order to the cheaper of the two neighbouring multiples of the pack size.
{opt quantity()} reports the cost penalty of any order size. {opt sensitivity} prints the cost penalty of
ordering k x Q* and of misestimating D, S or H, which shows how flat the EOQ cost curve is. When the lead time
exceeds the order cycle, the reorder point refers to the inventory position.{p_end}

{phang}{cmd:epq}: production order quantity, maximum inventory, run length and costs.{p_end}

{phang}{cmd:backorder}: EOQ with planned shortages; optimal order size, maximum backorder and costs.{p_end}

{phang}{cmd:discount}: all-units discounts (default) or {opt incremental} discounts, where each price applies only to
units within its tier. It shows every tier, flags infeasible tiers and selects the lowest total cost.{p_end}

{phang}{cmd:rop}: safety stock and reorder point when demand ({opt dmean()}, {opt dsd()} per period) and optionally lead
time ({opt ltsd()}) are uncertain. The target is either a cycle service level ({opt service()}, default 0.95) or a
fill rate ({opt fillrate()} with order quantity {opt quantity()}), solved by inverting the standard normal loss
function.{p_end}

{phang}{cmd:qr}: the (Q, R) continuous-review policy for normal lead-time demand ({opt ltdmean()},
{opt ltdsd()}). With {opt shortcost()} (cost per unit short), Q and R are optimised jointly by the Hadley-Whitin
iterative algorithm. With {opt fillrate()}, Q is the EOQ and R meets the fill-rate target. It reports safety
stock, stockout probability, expected shortages, fill rate and all annual costs.{p_end}

{phang}{cmd:periodic}: the order-up-to level S = d(T+L) + z x sigma, where sigma is the standard deviation of demand
over T+L, for a review interval {opt review()} and lead time {opt leadtime()}, by service level or fill rate.{p_end}

{phang}{cmd:newsvendor}: the critical-ratio solution with expected sales, leftovers, lost sales and profit. Normal,
uniform or Poisson demand in report mode; normal demand per observation in dataset mode.{p_end}

{phang}{cmd:multiitem}: several items share a warehouse or an inventory budget. Each unit of an item uses {opt unituse()} of the shared capacity,
such as floor space or unit value, and {opt capacity()} limits the sum of unituse x Q ({cmd:type(max)}, the default) or of
unituse x Q/2 ({cmd:type(average)}). The problem is solved by the Lagrangian method, with one multiplier per
{opt by()} group. The multiplier ({it:stub}{cmd:_lambda}) is the shadow price of one more unit of capacity.{p_end}

{phang}{cmd:abc}: Pareto classification by annual usage value, within each {opt by()} group if requested.
{cmd:xyz}: classification by the coefficient of variation of demand, computed from a demand history (one row per
item and period); X <= 0.5, Y <= 1 and Z above, by default. Crossing the ABC and XYZ classes gives the
nine-cell ABC-XYZ matrix used for differentiated stock policies.{p_end}


{title:Examples}

{pstd}See {cmd:invmodel_examples.do} for worked examples with known answers.{p_end}

{phang2}{cmd:. invmodel eoq, demand(1000) ordercost(10) holdcost(0.5) leadtime(5) days(250) sensitivity graph sawtooth}{p_end}
{phang2}{cmd:. invmodel discount, demand(5000) ordercost(49) holdrate(.2) breaks(0 1000 2000) prices(5 4.8 4.75) incremental}{p_end}
{phang2}{cmd:. invmodel qr, demand(1200) ordercost(50) holdcost(4) shortcost(25) ltdmean(100) ltdsd(25)}{p_end}
{phang2}{cmd:. invmodel periodic, dmean(50) dsd(10) review(7) leadtime(3) fillrate(.99)}{p_end}
{phang2}{cmd:. invmodel eoq, demand(D) ordercost(S) holdrate(.22) price(price) generate(e) by(firm) frame(firm_eoq)}{p_end}
{phang2}{cmd:. invmodel multiitem, demand(D) ordercost(S) holdcost(.22*price) unituse(space) capacity(cap) by(firm) generate(m)}{p_end}


{title:Stored results}

{pstd}
In report mode, the main results are returned in {cmd:r()}. Examples are {cmd:r(Q)}, {cmd:r(Qstar)}, {cmd:r(tc)},
{cmd:r(orders)} and {cmd:r(rop)} (eoq); {cmd:r(R)}, {cmd:r(ss)}, {cmd:r(pstock)} and {cmd:r(fill)} (qr);
{cmd:r(S)} (periodic); {cmd:r(tier)}, {cmd:r(price)} and {cmd:r(table)} (discount); {cmd:r(csl)} and
{cmd:r(eshort)} (rop); and {cmd:r(profit)} (newsvendor). In dataset mode, {cmd:r(totals)} holds the column
totals, and {cmd:r(groups)} and {cmd:r(frame)} describe the group results. {cmd:multiitem} returns
{cmd:r(groups_table)}, and {cmd:abc} and {cmd:xyz} return the class counts. {cmd:r(model)} holds the
subcommand name.


{title:References}

{phang}Hadley, G., and T. M. Whitin. 1963. {it:Analysis of Inventory Systems}. Englewood Cliffs, NJ: Prentice-Hall.{p_end}
{phang}Harris, F. W. 1913. How many parts to make at once. {it:Factory, The Magazine of Management} 10: 135-136.{p_end}
{phang}Heizer, J., B. Render, and C. Munson. 2020. {it:Operations Management}. 13th ed. Harlow: Pearson.{p_end}
{phang}Nahmias, S., and T. L. Olsen. 2015. {it:Production and Operations Analysis}. 7th ed. Long Grove, IL: Waveland Press.{p_end}
{phang}Silver, E. A., D. F. Pyke, and D. J. Thomas. 2017. {it:Inventory and Production Management in Supply Chains}. 4th ed. Boca Raton: CRC Press.{p_end}
{phang}Taha, H. A. 2017. {it:Operations Research: An Introduction}. 10th ed. Harlow: Pearson.{p_end}


{title:Author}

{pstd}Dr. Yusuf Toyin Yusuf{p_end}
{pstd}Department of Economics and Development Studies{p_end}
{pstd}Kwara State University, Malete, Nigeria{p_end}
{pstd}Email: {browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}{p_end}
{pstd}WhatsApp: +234 816 928 4335{p_end}
