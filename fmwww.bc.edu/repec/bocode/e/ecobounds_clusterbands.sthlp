{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds clusterbands -- bounded independent cluster share bands}
{pstd}{cmd:ecobounds clusterbands}, {cmd:group()} {cmd:state()} {cmd:cluster()} {cmd:share()} {cmd:saving(filename)} [{cmd:weight()} {cmd:level(95)} {cmd:replace}]
{pstd}One row per group-cluster-state; same full state grid within a group, shares in [0,1] summing to one in each cluster. Positive fixed weights constant across states within cluster; equal weights by default. Target is known-weight mixture of expected cluster shares. Independence across clusters within group and fixed weights required; arbitrary dependence within a cluster. No general complex survey or design-based guarantee. Binary complements count as one event and one-state groups have exact margin one. Bonferroni across all other cells. Save lower/upper, center, radius, nclusters and group-state keys. Does not alter data. Use margins output with ecobounds bandinfer (same-group target roster). Set joint error allocation if cost bands are also estimated.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
