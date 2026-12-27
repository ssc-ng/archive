{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds gapbands -- simultaneous fixed-weight cluster bands}
{p 4 4 2}{cmd:ecobounds gapbands, parameter(varname) cluster(varname) share(varname) weight(varname) delta(#) [level(#)]}
{p 4 4 2}One row per parameter and independent cluster. Parameter codes 1=p, 2=dP, 3=dN, 4=t (see {help ecobounds_gapproj}). All four required. Shares in [0,1], positive fixed weights. Weights normalized separately per parameter. Cluster IDs must be unique within parameter; dependence across parameters is permitted. Level defaults to 95.
{p 4 4 2}Targets are fixed-weight expectations of bounded independent cluster contributions. Random domain denominators, estimated weights, arbitrary complex designs and transported model predictions do not automatically satisfy these assumptions. Do not treat this as a generic svy estimator. Returns r(bands) (center radius lower upper), r(lower), r(upper), r(level). Projection is conservative for uncertain p. Input data preserved.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
