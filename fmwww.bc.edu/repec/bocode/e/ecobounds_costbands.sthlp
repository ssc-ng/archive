{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds costbands -- simultaneous bounded mean cost bands}
{pstd}{cmd:ecobounds costbands} {it:cost_draw}, {cmd:id()} {cmd:state()} {cmd:draw()} {cmd:range()} {cmd:saving(filename)} [{cmd:level(95)} {cmd:replace}]
{pstd}Input one observation per ID-state-draw; within each edge independent observations with common expected cost and a known ex ante finite width (range()) for all draws, constant within edge. Arbitrary dependence across edges allowed. Observed range must not exceed the known width but that check does not establish a population bound. Bonferroni-Hoeffding across edges. Save cost_lower, cost_upper, center, radius, ndraws. No fitted-model confidence interval, no bootstrap, no inference for QUAIDS coefficients unless separately justified. For jointly unknown margins and costs use separate confidence levels whose error allocations sum to alpha.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
