{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_examples" "help ecobounds_examples"}{...}
{vieweralsosee "ecobounds_infer" "help ecobounds_infer"}{...}
{vieweralsosee "ecobounds_bandinfer" "help ecobounds_bandinfer"}{...}
{vieweralsosee "ecobounds_troubleshooting" "help ecobounds_troubleshooting"}{...}
{viewerjumpto "Core results" "ecobounds_postestimation##core_results"}{...}
{viewerjumpto "Inspect results" "ecobounds_postestimation##inspect_results"}{...}
{viewerjumpto "Witness files" "ecobounds_postestimation##witness_files"}{...}
{viewerjumpto "Report" "ecobounds_postestimation##report"}{...}
{viewerjumpto "Inferences" "ecobounds_postestimation##inferences"}{...}
{viewerjumpto "Also see" "ecobounds_postestimation##also_see"}{...}
{viewerjumpto "Author" "ecobounds_postestimation##author"}{...}

{title:ECOBOUNDS -- Stored results and witnesses}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker core_results}{...}
{title:Core results}

{phang}
{bf:r(lower)} Lower endpoint (solve/compare only).{p_end}
{phang}
{bf:r(upper)} Upper endpoint (solve/compare only).{p_end}
{phang}
{bf:r(width)} Upper minus lower (solve/compare only).{p_end}
{phang}
{bf:r(N_hh)} Number of distinct units.{p_end}
{phang}
{bf:r(weight)} Total represented mass across units, not across repeated state rows.{p_end}
{phang}
{bf:r(residual)} Maximum group feasibility residual.{p_end}
{phang}
{bf:r(groups)} Matrix, one row per group: group, N_hh, weight, lower, upper, width, engine, residual. Engine 1=binary, 2=LP. check uses zero objective; its diagnostic matrix is not a welfare result.{p_end}
{phang}
{bf:r(status)} Macro ok on success.{p_end}
{phang}
{bf:r(method)} Macro requested engine selection, not necessarily every group's actual engine.{p_end}
{pstd}
Save matrices or scalars immediately after the command because subsequent r-class commands may overwrite r(). The engine column reports actual binary/LP branch; r(method) reports the requested method.{p_end}

{marker inspect_results}{...}
{title:Inspect results}

{p 8 8 2}
{cmd:return list}{p_end}
{p 8 8 2}
{cmd:matrix G = r(groups)}{p_end}
{p 8 8 2}
{cmd:matrix list G}{p_end}
{pstd}
Inspect returned results immediately after solve, compare, check or report. Only solve and compare return overall r(lower), r(upper) and r(width). check uses a zero objective; it is not an interval estimate. report returns only r(groups), with columns ecb_group, N_hh, weight, lower, upper, width.{p_end}

{marker witness_files}{...}
{title:Witness files}

{pstd}
Use saving(filename) with solve or compare. Witnesses include ecb_group, ecb_id, ecb_state, ecb_weight, ecb_allowed, ecb_cost, ecb_marglo, ecb_marghi, ecb_p_lower, ecb_p_upper, ecb_mass_lower and ecb_mass_upper. Probabilities are conditional on unit; mass is the original unit weight times its conditional state probability. Costs in a comparison are the difference.{p_end}

{marker report}{...}
{title:Report}

{p 8 8 2}
{cmd:ecobounds report using witness.dta}{p_end}
{p 8 8 2}
{cmd:matrix Q = r(groups)}{p_end}
{p 8 8 2}
{cmd:matrix list Q}{p_end}
{pstd}
The report checks structural, probability, mass and margin consistency and computes group endpoint means. It cannot certify optimality, authenticity or the scientific credibility of the model. The filename above is illustrative; create the file first using saving().{p_end}

{marker inferences}{...}
{title:Inferences}

{pstd}
The inference commands have their own r() results and assumptions. Use their help entries rather than assuming every command returns a common matrix. The CV generator creates a variable, not a bound.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_examples}; {help ecobounds_infer}; {help ecobounds_bandinfer}; {help ecobounds_troubleshooting}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
