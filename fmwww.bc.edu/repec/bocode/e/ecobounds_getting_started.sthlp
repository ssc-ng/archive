{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_examples" "help ecobounds_examples"}{...}
{vieweralsosee "ecobounds_methods" "help ecobounds_methods"}{...}
{vieweralsosee "ecobounds_postestimation" "help ecobounds_postestimation"}{...}
{vieweralsosee "ecobounds_troubleshooting" "help ecobounds_troubleshooting"}{...}
{viewerjumpto "Overview" "ecobounds_getting_started##overview"}{...}
{viewerjumpto "Installation" "ecobounds_getting_started##installation"}{...}
{viewerjumpto "Prepare your data" "ecobounds_getting_started##prepare_your_data"}{...}
{viewerjumpto "First example" "ecobounds_getting_started##first_example"}{...}
{viewerjumpto "Which command?" "ecobounds_getting_started##which_command"}{...}
{viewerjumpto "Interpretation" "ecobounds_getting_started##interpretation"}{...}
{viewerjumpto "Also see" "ecobounds_getting_started##also_see"}{...}
{viewerjumpto "Author" "ecobounds_getting_started##author"}{...}

{title:Getting started with ECOBOUNDS}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker overview}{...}
{title:Overview}

{pstd}
Use ECOBOUNDS when unit-level outcomes under several states are known or constructed, but their latent assignment is only partially observed. For the core allocation problem, the target is a weighted mean or a contrast evaluated under the same unknown assignment for both policies.{p_end}
{pstd}
A roster is the list of units represented by the data. A state is a possible mutually exclusive condition of a unit, such as a technology or adjustment option. Margins are lower and upper shares for each state within a group, not individual assignments. A saved witness is a compatible allocation attaining a reported endpoint, not an estimate of the true assignment.{p_end}

{marker installation}{...}
{title:Installation}

{p 8 8 2}
{cmd:ssc install ecobounds, replace}{p_end}
{p 8 8 2}
{cmd:ecobounds buildinfo}{p_end}
{p 8 8 2}
{cmd:help ecobounds}{p_end}
{pstd}
Verify that the loaded build is 0.7.2. If SSC still serves an earlier build, install the fixed GitHub release instead. Use one installation source at a time; use {cmd:which ecobounds} to check the loaded file.{p_end}
{p 8 8 2}
{cmd:net install ecobounds, ///}{p_end}
{p 8 8 2}
{cmd:    from("https://raw.githubusercontent.com/ABOUFARASSE/ecobounds/v0.7.2/") replace}{p_end}
{pstd}
The {browse "https://github.com/ABOUFARASSE/ecobounds/releases/tag/v0.7.2":fixed release} includes the installation manifest and supplementary examples. The SSC distribution may not contain the same auxiliary files.{p_end}

{marker prepare_your_data}{...}
{title:Prepare your data}

{pstd}
For solve, compare and check, create one row per unit-state, including forbidden states. Use numeric identifiers, positive unit weights and group membership constant within ID, and finite outcomes on allowed states. Create a separate group-state Stata dataset (.dta) with lower and upper shares, or select unrestricted. Repeat the original unit weight on each state row; do not divide it by the number of states.{p_end}

{marker first_example}{...}
{title:First example}

{pstd}
Run each complete example in a fresh session or after saving your work. The code clears or replaces the data in memory. Temporary files and local macros remain available only within the running do-file. All data and expected results are synthetic.{p_end}
{title:Unrestricted assignment}
{p 8 8 2}
{cmd:version 17.0}{p_end}
{p 8 8 2}
{cmd:set more off}{p_end}
{p 8 8 2}
{cmd:set varabbrev off}{p_end}
{p 8 8 2}
{cmd:clear}{p_end}
{p 8 8 2}
{cmd:set obs 4}{p_end}
{p 8 8 2}
{cmd:gen long hhid=ceil(_n/2)}{p_end}
{p 8 8 2}
{cmd:gen byte state=mod(_n-1,2)}{p_end}
{p 8 8 2}
{cmd:gen byte grp=1}{p_end}
{p 8 8 2}
{cmd:gen double wt=1}{p_end}
{p 8 8 2}
{cmd:gen double loss=10*hhid*(1+2*state)}{p_end}
{p 8 8 2}
{cmd:ecobounds solve loss, id(hhid) group(grp) state(state) ///}{p_end}
{p 8 8 2}
{cmd:    weight(wt) unrestricted}{p_end}
{p 8 8 2}
{cmd:assert abs(r(lower)-15)<1e-8 & abs(r(upper)-45)<1e-8}{p_end}
{pstd}
The example is self-contained: run the entire block in a do-file. A successful assertion checks the stated numerical reference, not the validity of an empirical sampling design.{p_end}

{marker which_command}{...}
{title:Which command?}

{phang}
{bf:Known roster, unknown assignment} {help ecobounds} solve or compare.{p_end}
{phang}
{bf:Observed IID state counts} {help ecobounds_infer}.{p_end}
{phang}
{bf:Known finite types, two samples} {help ecobounds_popinfer}.{p_end}
{phang}
{bf:External jointly valid bands} {help ecobounds_bandinfer}.{p_end}
{phang}
{bf:Independent bounded clusters or draws} {help ecobounds_clusterbands} or {help ecobounds_costbands}.{p_end}
{phang}
{bf:Two-group vulnerability} {help ecobounds_gap} and its inference tools.{p_end}
{phang}
{bf:Stylized energy welfare costs} {help ecobounds_cv}.{p_end}

{marker interpretation}{...}
{title:Interpretation}

{pstd}
An identification interval measures what is compatible with the maintained assumptions, not sampling uncertainty. Report its endpoints, the assumptions and the weighting population. Use inference only when the corresponding sampling assumptions hold.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_examples}; {help ecobounds_methods}; {help ecobounds_postestimation}; {help ecobounds_troubleshooting}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
