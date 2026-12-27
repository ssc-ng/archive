{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds gap -- two-group binary sensitivity}
{p 4 4 2}{cmd:ecobounds gap, cp(}{it:#}{cmd:) cn(}{it:#}{cmd:) dp(}{it:#}{cmd:) dn(}{it:#}{cmd:) total(}{it:#}{cmd:) delta(}{it:#}{cmd:)}
{p 4 4 2}cp and cn are positive clean masses; dp and dn are nonnegative dirty masses. total is the fixed fallback mass among clean households. delta in [0,1] bounds the absolute difference in fallback rates. The objective is the difference in total vulnerability rates (P minus N). Masses must use a common unit. This is a specialized two-group solver, not a general coupled LP or confidence interval.
{p 4 4 2}Returns r(lower), r(upper), r(qp_lower), r(qp_upper), r(qn_at_lower), r(qn_at_upper). Endpoint rates are witnesses.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
