{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds popinfer -- finite-type population confidence projection}
{pstd}{cmd:ecobounds popinfer} {it:outcome [alternative]}, {cmd:type()} {cmd:group()} {cmd:state()} {cmd:typecount()} {cmd:statecount()} {cmd:ntotal(#)} {cmd:stotal(#)} [{cmd:allowed()} {cmd:level(95)} {cmd:maxcells(2000000)} {cmd:tol(1e-8)}]
{pstd}Also directly callable as {cmd:ecobounds_popinfer}. Known finite type support incl. zero observed types, global numeric type ID, disjoint known group by type, explicit rectangular state grid per group. Known costs/support and two IID categorical samples drawn from same target population; state sample records joint group-state, NOT conditional counts. Dependence between samples allowed if each marginal count law is valid.
{pstd}typecount repeated consistently within type; statecount repeated consistently within group-state; nonnegative integers. ntotal and stotal are externally verified sample sizes (sum distinct counts must match). Use zero for unobserved categories, not missing. No survey weights, unknown types, estimated costs or conditional state samples.
{pstd}Construct simultaneous CP bands for type and group-state unconditional probabilities; minimize/maximize over joint probability masses with these marginal constraints and allowed support. Cost contrast on same coupling for two outcomes. Failure returns nonzero and no interval; not proof of structural misspecification unless infeasibility independently established. Dense LP guard. Returns r(lower), r(upper), r(residual), r(level), r(cells), r(N_type_sample), r(N_state_sample), r(target), r(method).
{pstd}Coverage of whole identified set, conditional on known costs/support, not just point. See docs/PHASE4_METHOD.md in the distribution ZIP.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
