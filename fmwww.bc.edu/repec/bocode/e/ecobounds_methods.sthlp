{smcl}
{* *! version 0.7.2 26dec2026}{...}
{vieweralsosee "ecobounds" "help ecobounds"}{...}
{vieweralsosee "ecobounds_infer" "help ecobounds_infer"}{...}
{vieweralsosee "ecobounds_popinfer" "help ecobounds_popinfer"}{...}
{vieweralsosee "ecobounds_bandinfer" "help ecobounds_bandinfer"}{...}
{vieweralsosee "ecobounds_references" "help ecobounds_references"}{...}
{viewerjumpto "Identification model" "ecobounds_methods##identification_model"}{...}
{viewerjumpto "Weights and policy comparison" "ecobounds_methods##weights_and_policy_comparison"}{...}
{viewerjumpto "Optimization" "ecobounds_methods##optimization"}{...}
{viewerjumpto "Uncertainty projection" "ecobounds_methods##uncertainty_projection"}{...}
{viewerjumpto "Population and vulnerability" "ecobounds_methods##population_and_vulnerability"}{...}
{viewerjumpto "Welfare cost" "ecobounds_methods##welfare_cost"}{...}
{viewerjumpto "References" "ecobounds_methods##references"}{...}
{viewerjumpto "Also see" "ecobounds_methods##also_see"}{...}
{viewerjumpto "Author" "ecobounds_methods##author"}{...}

{title:ECOBOUNDS -- Mathematical foundations and assumptions}

{pstd}
Software build 0.7.2 | Stata 17 or later.{p_end}
{marker identification_model}{...}
{title:Identification model}

{pstd}
For fixed finite roster and costs, define a polytope: nonnegative unit-state probabilities, rows summing to one, zero forbidden entries, and interval restrictions on weighted column sums within each group. Its feasible set is compact and convex if nonempty. The continuous linear objective attains both extrema; by convexity every intermediate scalar outcome is attained. Sharpness is relative to that probability model.{p_end}

{marker weights_and_policy_comparison}{...}
{title:Weights and policy comparison}

{pstd}
Group objectives normalize each unit mass once. Overall endpoints average group optima by group mass shares if constraints are separable. For policies A and B sharing the same latent allocation, optimize cost A minus cost B, not the difference of two independently chosen assignments.{p_end}

{marker optimization}{...}
{title:Optimization}

{pstd}
Binary groups reduce to allocating a feasible amount of state-1 probability among flexible units. Sorting incremental costs gives extrema at greedy allocations, with fractional boundary mass if necessary. Forced rows restrict feasible total mass. Multistate LPs use original or equivalent reformulations. Residual checking certifies feasibility within tolerance; a saved witness alone cannot establish optimality.{p_end}

{marker uncertainty_projection}{...}
{title:Uncertainty projection}

{pstd}
Simultaneous confidence bands for input probabilities or costs define an outer admissible model. If all true inputs lie in the bands and the maintained model is correct, the projected outer set contains the true identification set. Clopper-Pearson marginal intervals with Bonferroni allocation apply to the stated IID categorical laws. Weighted Hoeffding bands require independent bounded contributions with fixed weights; neither construction is a generic complex-survey correction. The union bound does not require independence between events.{p_end}

{marker population_and_vulnerability}{...}
{title:Population and vulnerability}

{pstd}
Population projection uses unconditional joint type-state masses and bands on type and group-state margins. Vulnerability bounds use the two-group algebra documented in {help ecobounds_gap}; external or estimated bands are projected by {help ecobounds_gapproj}. See individual entries for their denominators and sampling assumptions.{p_end}

{marker welfare_cost}{...}
{title:Welfare cost}

{pstd}
The CV generator assumes Cobb-Douglas utility with composite good and perfectly substitutable energy services, known prices and a clean-service cap. It computes a monetary loss relative to baseline utility, not estimated preferences. See {help ecobounds_cv}.{p_end}

{marker references}{...}
{title:References}

{pstd}
Manski, C. F. 2003. Partial Identification of Probability Distributions. Springer. {browse "https://doi.org/10.1007/b97478":DOI}.{p_end}
{pstd}
Tamer, E. 2010. Partial identification in econometrics. Annual Review of Economics 2:167-195. {browse "https://doi.org/10.1146/annurev.economics.050708.143401":DOI}.{p_end}
{pstd}
Fan, Y., E. Guerre, and D. Zhu. 2017. Partial identification of functionals of the joint distribution of potential outcomes. Journal of Econometrics 197:42-59. {browse "https://doi.org/10.1016/j.jeconom.2016.10.005":DOI}.{p_end}
{pstd}
Hitchcock, F. L. 1941. The distribution of a product from several sources to numerous localities. Journal of Mathematics and Physics 20:224-230. {browse "https://doi.org/10.1002/sapm1941201224":DOI}.{p_end}
{pstd}
Clopper, C. J., and E. S. Pearson. 1934. The use of confidence or fiducial limits illustrated in the case of the binomial. Biometrika 26:404-413. {browse "https://doi.org/10.1093/biomet/26.4.404":DOI}.{p_end}
{pstd}
Hoeffding, W. 1963. Probability inequalities for sums of bounded random variables. Journal of the American Statistical Association 58:13-30. {browse "https://doi.org/10.1080/01621459.1963.10500830":DOI}.{p_end}
{pstd}
Imbens, G. W., and C. F. Manski. 2004. Confidence intervals for partially identified parameters. Econometrica 72:1845-1857. {browse "https://doi.org/10.1111/j.1468-0262.2004.00555.x":DOI}.{p_end}
{pstd}
StataCorp. Mata Reference Manual, LinearProgram(): linear programming. {browse "https://www.stata.com/manuals/m.pdf":Manual}.{p_end}

{marker also_see}{...}
{title:Also see}

{pstd}
{help ecobounds}; {help ecobounds_infer}; {help ecobounds_popinfer}; {help ecobounds_bandinfer}; {help ecobounds_references}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
Badreddine (Badr) Aboufarasse, PhD. Bordeaux School of Economics (affiliated researcher), France. {browse "https://orcid.org/0009-0001-1209-8872":ORCID}.{p_end}
{pstd}
{browse "https://aboufarasse.github.io/ecobounds/":Official website and manual}; {browse "https://github.com/ABOUFARASSE/ecobounds":repository}; {browse "https://doi.org/10.5281/zenodo.25671857":software DOI (version 0.7.2)}; {browse "https://doi.org/10.5281/zenodo.25656569":historical software DOI (version 0.7.1)}.{p_end}
{pstd}
MIT license. For release validation, scope and limitations, see {browse "https://aboufarasse.github.io/ecobounds/":the project website}.{p_end}
