{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds gapinfer -- outer confidence region for two-group gap}
{pstd}{cmd:ecobounds gapinfer, cp(#) cn(#) dp(#) dn(#) k(#) n(#) delta(#) [level(95)]}
{pstd}Positive fixed clean masses cp, cn; nonnegative fixed dirty masses dp, dn. Fixed delta in [0,1]. k successes in n independent identically distributed Bernoulli observations of the pooled clean-group event rate. Counts must be integers. The population rate must refer to the same target as the masses. No survey weights, clustering, estimated masses, transport or model uncertainty are accounted for.
{pstd}Projects an equal-tailed Clopper-Pearson interval for the pooled rate through the two-group feasible set. Coverage of the entire identified interval is at least level under the stated assumptions. Bounds are conditional on delta; no causal interpretation.
{pstd}Returns r(lower), r(upper), r(plugin_lower), r(plugin_upper), r(rate_lower), r(rate_upper), r(level), r(method).
{pstd}Example: {cmd:ecobounds gapinfer, cp(800) cn(1200) dp(200) dn(100) k(30) n(100) delta(.1)}
{pstd}Reference: Clopper and Pearson (1934), Biometrika 26:404-413, doi:10.1093/biomet/26.4.404.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
