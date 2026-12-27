{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds infer -- exact input-band projection, fixed roster}
{pstd}{cmd:ecobounds infer} {it:outcome [alternative]}, {cmd:id()} {cmd:state()} {cmd:group()} {cmd:weight()} {cmd:counts(filename)} [{cmd:allowed()} {cmd:level(95)} {cmd:method(auto)} {cmd:maxcells(2000000)} {cmd:tol(1e-8)}]
{pstd}Also directly callable as {cmd:ecobounds_infer}. With two outcomes optimize first minus second on shared coupling.
{pstd}counts() contains exactly one numeric group-state row for every explicit cell, with integer k (state count) and n (group sample size), n constant within group and sum(k)=n. Counts must come from IID draws conditional on group from the target state distribution; all categories, including observed zero counts, must be present. Roster weights/costs/support are fixed and known, sample and target definitions aligned. Weights ARE NOT survey sample counts. No svy, estimated costs or general population inference here.
{pstd}Clopper-Pearson equal-tailed intervals with Bonferroni alpha/J across all J group-state cells. Project simultaneous margins through phase 3 engine. Covers the whole conditional identified set at least at nominal level under assumptions, up to numerical solver tolerance. Conservative; not a calibrated pointwise CI. Infeasibility or numerical error returns nonzero. Plug-in exact empirical marginals may fail separately; returns missing plug-in bounds and plugin_rc, while retaining a valid outer projection on success.
{pstd}Returns r(lower), r(upper), r(plugin_lower), r(plugin_upper), r(plugin_rc), r(level), r(cells), r(N_hh), r(residual), r(target), r(method). Data preserved. See docs/PHASE4_METHOD.md in the distribution ZIP.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
