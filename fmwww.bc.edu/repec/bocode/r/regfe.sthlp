{smcl}
{* *! version 2.2.0 24dec2026}{...}
{vieweralsosee "[R] regress" "help regress"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "reghdfe" "help reghdfe"}{...}
{vieweralsosee "xhdfe" "help xhdfe"}{...}
{vieweralsosee "fereg" "help fereg"}{...}
{vieweralsosee "Benchmark examples" "help regfe_examples"}{...}
{vieweralsosee "regfelogit" "help regfelogit"}{...}
{vieweralsosee "regfeppml" "help regfeppml"}{...}
{vieweralsosee "regfenbreg" "help regfenbreg"}{...}
{vieweralsosee "regfeiv" "help regfeiv"}{...}
{vieweralsosee "regflow" "help regflow"}{...}
{viewerjumpto "Title" "regfe##title"}{...}
{viewerjumpto "Syntax" "regfe##syntax"}{...}
{viewerjumpto "Options" "regfe##options"}{...}
{viewerjumpto "Description" "regfe##description"}{...}
{viewerjumpto "Method" "regfe##method"}{...}
{viewerjumpto "Degrees of freedom" "regfe##dof"}{...}
{viewerjumpto "Inference" "regfe##inference"}{...}
{viewerjumpto "Examples" "regfe##examples"}{...}
{viewerjumpto "Stored results" "regfe##results"}{...}
{viewerjumpto "References" "regfe##references"}{...}
{viewerjumpto "Author" "regfe##author"}{...}
{viewerjumpto "Also see" "regfe##seealso"}{...}
{marker title}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col :{helpb regfe} {hline 2}}High-dimensional fixed-effects OLS with an
                  independent Rust-native numerical engine{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 15 2}{helpb regfe} {it:depvar} [{it:indepvars}] {ifin} {it:{weight}}
[{cmd:,} {it:options}]{p_end}

{synoptset 29 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opth a:bsorb(absvars)}}fixed effects to absorb, e.g.
                             {cmd:absorb(firm year)},
                             {cmd:absorb(firm#year)}, or absorbed slopes
                             {cmd:absorb(firm year#c.t)}{p_end}
{synopt:{opt noconstant}}suppress the reported intercept{p_end}
{synopt:{opt keepsingletons}}retain singleton observations{p_end}
{synopt:{opth resid:uals(newvar)}}save estimation residuals{p_end}
{syntab:Inference}
{synopt:{opth clus:ter(clustervars)}}cluster-robust standard errors (one or more
                             dimensions; multiway uses inclusion-exclusion){p_end}
{synopt:{opth vce(vcetype)}}{cmd:unadjusted}, {cmd:robust}, {cmd:hc1},
                             {cmd:cluster} {it:clustervars},
                             {cmd:hac nw} [{it:lag}], {cmd:hac panel}
                             [{it:lag}], {cmd:dk} [{it:lag}], or
                             {cmd:conley} [{it:bandwidth}]{p_end}
{synopt:{opth time(varname)}}numeric time variable; required by
                             {cmd:vce(hac)} and {cmd:vce(dk)}{p_end}
{synopt:{opth latitude(varname)}}latitude coordinate for {cmd:vce(conley)}{p_end}
{synopt:{opth longitude(varname)}}longitude coordinate for {cmd:vce(conley)}{p_end}
{synopt:{opt unit(km|miles)}}distance units for {cmd:vce(conley)}; default
                             {cmd:km}{p_end}
{synopt:{opth panelvar(varname)}}panel identifier for panel-specific HAC
                             ({cmd:vce(hac panel)}){p_end}
{synopt:{opth timeband(#)}}temporal bandwidth for space-time Conley
                             ({cmd:vce(conley)}); requires {opt time()}{p_end}
{synopt:{opth wild(#)}}wild cluster bootstrap p-values (wild cluster
                             restricted bootstrap, Webb six-point weights)
                             with {cmd:#} replications; supports one or more
                             cluster dimensions and, with {cmd:wildtest()},
                             joint Wald tests{p_end}
{synopt:{opth wildtest(varlist)}}coefficients to test jointly in the wild
                             bootstrap Wald test; requires {cmd:wild()} and
                             all variables must be regressors{p_end}
{synopt:{opth wildci([# #])}}null-imposed wild-bootstrap confidence sets by
                             test inversion; optional confidence level and
                             bisection iterations; requires {cmd:wild()}{p_end}
{synopt:{opth s:eed(#)}}seed of the wild bootstrap; default 20260101{p_end}
{synopt:{opth l:evel(#)}}confidence level; default 95{p_end}
{syntab:Solver control}
{synopt:{opth tol:erance(#)}}convergence tolerance; default 1e-8{p_end}
{synopt:{opth iter:ate(#)}}iteration limit; default 16000{p_end}
{synopt:{opt timeit}}print estimation time, absorption method, and
                             iteration count{p_end}
{synoptline}
{p2colreset}{...}

{marker options}{...}
{title:Options}

{phang2}{opt absorb(absvars)}: fixed effects to absorb. Each entry may be a
numeric variable, a string variable (encoded internally), an interaction of
numeric variables written with {cmd:#} (absorbed as a single categorical
effect with one level per combination), or an absorbed slope of the form
{cmd:group#c.var}. An optional {cmd:name=} prefix is accepted and ignored.
An absorbed slope {cmd:g#c.z} removes a group-specific slope on the
continuous variable {cmd:z}, one parameter per level of {cmd:g}; it is the
projection onto the orthogonal complement of the columns {cmd:d_g*z}. When
all absorbed terms are slopes, the overall intercept is absorbed as well and
is not reported; when at least one categorical effect is present, the
intercept remains estimable and is reported. Absorbed slopes and categorical
effects may be combined freely. The fixed effects are partialled out as
described in {help regfe##method:Method}.{p_end}

{phang2}{opt noconstant}: suppress the intercept. The intercept is recovered
after absorption as ybar - xbar'{it:b} and is not itself absorbed (it is
collinear with the fixed effects).{p_end}

{phang2}{opt keepsingletons}: retain observations that form a singleton group
in any absorbed dimension. By default such observations are dropped
iteratively. A singleton is an observation whose group has size one in some
absorbed dimension; it carries no within-group variation and contributes
nothing to the slope estimates, so dropping it is harmless and avoids
numerical degeneracy.{p_end}

{phang2}{opt residuals(newvar)}: save the residuals of the estimation sample.
Residuals outside the sample are missing.{p_end}

{phang2}{opt cluster(clustervars)}: cluster-robust inference. Multiple cluster
variables produce multiway (inclusion-exclusion) standard errors; see
{help regfe##inference:Inference}.{p_end}

{phang2}{opt vce(vcetype)}: {cmd:unadjusted} (default), {cmd:robust} or
{cmd:hc1}, {cmd:cluster} {it:clustervars}, {cmd:hac nw} [{it:lag}] for
pooled Newey-West standard errors, {cmd:hac panel} [{it:lag}] for
panel-specific Newey-West standard errors within each {opt panelvar()},
{cmd:dk} [{it:lag}] for Driscoll-Kraay standard errors, or {cmd:conley}
[{it:bandwidth}] for Conley spatial HAC standard errors. {cmd:hac} and
{cmd:dk} require the {opt time()} option and accept an optional Bartlett lag
length; when omitted the rule floor(4({it:T}/100)^(2/9)) is used.
{cmd:conley} requires {opt latitude()} and {opt longitude()} and accepts an
optional kernel bandwidth in the units given by {opt unit()}. See
{help regfe##inference:Inference}.{p_end}

{phang2}{opt time(varname)}: numeric variable that orders the observations in
time. It is required by {cmd:vce(hac)} and {cmd:vce(dk)}; observations that
are missing in {it:varname} are excluded from the estimation sample.{p_end}

{phang2}{opt latitude(varname)} and {opt longitude(varname)}: numeric
geographic coordinates, in degrees, required by {cmd:vce(conley)}.
Observations with missing coordinates are excluded from the sample.{p_end}

{phang2}{opt unit(km|miles)}: distance units for the {cmd:vce(conley)}
bandwidth; the default is {cmd:km}.{p_end}

{phang2}{opt panelvar(varname)}: panel identifier for {cmd:vce(hac panel)}.
Within each panel, Bartlett-weighted lag products are taken between
consecutive observations in {opt time()} order; cross-panel products are
excluded.{p_end}

{phang2}{opt timeband(#)}: temporal bandwidth for the multiplicative
space-time Conley kernel. When positive and combined with {cmd:vce(conley)},
the pair weight is the spatial Bartlett weight times
max(0, 1 - |t_i - t_j|/{it:#}); {opt time()} is required.{p_end}

{phang2}{opt wild(#)}: request wild cluster bootstrap p-values (wild cluster
restricted bootstrap, Webb six-point weights) with {cmd:#} replications for
each slope coefficient. One or more cluster dimensions are supported; with
several dimensions the Webb weights are drawn for each intersection (cell)
of the clustering dimensions and the bootstrap meat is formed by
inclusion-exclusion, matching the multiway cluster sandwich. The p-values
are printed below the coefficient table next to the conventional cluster
p-values; the table itself keeps the conventional cluster-robust standard
errors, t statistics and p-values (see {help regfe##inference:Inference} for
why).{p_end}

{phang2}{opt wildtest(varlist)}: request a wild bootstrap Wald test of the
joint null that the listed coefficients are all zero. All listed variables
must be regressors in the current model. The test is printed after the
per-coefficient wild p-values; the observed Wald statistic and its bootstrap
p-value are stored in {cmd:e(wb_wald_F)}, {cmd:e(wb_wald_p)} and
{cmd:e(wb_wald_df)}.{p_end}

{phang2}{opt wildci([# #])}: compute null-imposed wild-bootstrap confidence
sets for the slope coefficients by inverting the WCR test over candidate null
values. The optional first argument is the confidence level (for example
{cmd:wildci(90)}; default is {opt level()}), and the optional second argument
is the number of bisection iterations used to locate each endpoint (8 to 80,
default 24). Wild weights are drawn once and reused at every candidate null,
so inversion costs about 2 x iterations wild tests per coefficient. The
confidence sets are printed below the coefficient table and stored in
{cmd:e(wb_ci)}; they require {cmd:wild()}.{p_end}

{phang2}{opt seed(#)}: seed for the wild bootstrap random weights; default
{cmd:20260101}.{p_end}

{phang2}{opt level(#)}: confidence level used by {cmd:ereturn display};
default 95.{p_end}

{phang2}{opt tolerance(#)}: relative convergence tolerance for the absorption
solver; default {cmd:1e-8}.{p_end}

{phang2}{opt iterate(#)}: maximum solver iterations; default 16000.{p_end}

{phang2}{opt timeit}: report the estimation time in seconds, the absorption
method, the iteration count, and whether the Krylov fallback was used. The
method is also stored in {cmd:e(regfe_method)} and the elapsed time in
{cmd:e(regfe_time)}; see {help regfe##results:Stored results}.{p_end}

{marker description}{...}
{title:Description}

{pstd}
{helpb regfe} fits a linear regression with any number of high-dimensional fixed
effects,

{p 8 15 2}{it:y}_it = {it:x}_it'{it:b} + {it:d}_it'{it:g} + {it:e}_it{p_end}

{pstd}
where {it:i} indexes observations, {it:x}_it is the vector of regressors,
{it:d}_it is the vector of dummy variables for the absorbed fixed effects,
and {it:e}_it is the error term. The number of levels of the absorbed effects
can be in the millions, so the dummy matrix is never formed. The estimator is
the within (fixed-effects) estimator obtained by partialling the fixed
effects out of {it:y} and {it:x} by the
{help regfe##ref_orig0:Frisch-Waugh-Lovell} theorem, and
then running OLS on the partialled data. The fixed-effect coefficients
{it:g} are not reported; only the slopes {it:b} and the intercept are. The
partialling step is described in {help regfe##method:Method}; degrees of
freedom and standard errors are described in
{help regfe##dof:Degrees of freedom} and
{help regfe##inference:Inference}.

{pstd}
The numerical engine is a native Rust plugin that
implements the absorption, OLS, and covariance computations from first
principles. It is self-contained and does not call any other estimation 
command. Above the estimation table {helpb regfe} prints the solver that was
actually used for this sample and whether the convergence test was passed,
the number of singleton observations dropped and the number of absorption
iterations, followed by the usual fit statistics (number of observations, F,
R-squared, adjusted R-squared, within R-squared, root MSE and the cluster
counts). Below the coefficient table it reports, for each absorbed fixed
effect, its number of categories, the number of redundant coefficients and
the resulting number of coefficients actually estimated; an effect that is
nested within a cluster variable is marked with an asterisk because its
levels are treated as redundant for degrees-of-freedom purposes.

{marker method}{...}
{title:Method}

{pstd}
The estimator has four stages:

{p2colset 5 22 22 2}{...}
{p2col :{bf:1. encode}}map each fixed-effect dimension to contiguous integer
                     levels, drop singleton observations, and reorder the
                     observations by group.{p_end}
{p2col :{bf:2. partial out}}compute {it:M}_D {it:z} for {it:z} = {it:y} and
                     each regressor. This is the only iterative step.{p_end}
{p2col :{bf:3. OLS}}solve the {it:k} x {it:k} system
                     ({it:X}'{it:X}){it:b} = {it:X}'{it:y} on the partialled
                     data by Cholesky.{p_end}
{p2col :{bf:4. inference}}form the sandwich variance with the requested meat
                     and the absorbed degrees of freedom; see
                     {help regfe##inference:Inference}.{p_end}
{p2colreset}{...}

{pstd}
{bf:Three generations of absorption methods.} The literature on high-dimensional
fixed effects has moved through three generations of algorithms:

{p2colset 5 24 24 2}{...}
{p2col :{bf:first generation}}iterative demeaning: alternating projections
                       (MAP) that sweep group means across dimensions.
                       {help regfe##ref_orig2:Abowd et al. (2002)},
                       {help regfe##ref_orig3:Guimaraes and Portugal (2010)},
                       {help regfe##ref_orig4:Gaure (2013)},
                       {help regfe##ref_orig5:Correia (2016, 2017)}. Convergence is
                       governed by the spectral gap of the bipartite graph; on
                       sparse graphs tens of thousands of sweeps may be
                       needed.{p_end}
{p2col :{bf:second generation}}exact elimination: FWL plus one block
                       elimination that reduces the problem to a small system.
                       {help regfe##ref_orig7:Somaini and Wolak (2016)},
                       {help regfe##ref_orig8:Mittag (2019)}. One matrix
                       factorisation, but the cost is limited by the size of
                       min(N, T).{p_end}
{p2col :{bf:third generation}}Krylov methods with graph preconditioning or
                       multigrid: absorption becomes a sparse linear system
                       solved with a graph-aware preconditioner.
                       {help regfe##ref_orig15:Fischer and Schroeder (2026)},
                       {help regfe##ref_orig16:Schmieder (2026)},
                       {help regfe##ref_orig17:Portela and Tavares (2026)},
                       and, for related crossed random effects,
                       {help regfe##ref_orig14:Kundig and Sigrist (2025)}.
                       Iteration counts depend on conditioning and the preconditioner.{p_end}
{p2colreset}{...}

{pstd}
{helpb regfe} combines the first and the third generation. It starts with
accelerated alternating projections, which have a very low cost per sweep and
converge quickly on well-connected graphs, and switches automatically to a
Schur or full-system solve when the projections stall (see
{bf:Solver selection} below). In this way {helpb regfe} keeps the cheap
per-iteration cost of the first generation on easy graphs while remaining
fast on hard graphs where the spectral gap is small.

{pstd}
{bf:Partialling out.} Write the model in matrix form as
{it:y} = {it:X}{it:b} + {it:D}{it:g} + {it:e}, where {it:D} is the
{it:N} x {it:L} matrix of dummies for the absorbed fixed effects and
{it:W} = diag({it:w}_it) is the weight matrix. By the {bf:Frisch-Waugh-Lovell}
theorem the OLS estimator of {it:b} is

{p 8 15 2}{it:b}hat = ({it:X}'{it:M}_D {it:X})^-1 {it:X}'{it:M}_D {it:y}{p_end}

{pstd}
where

{p 8 15 2}{it:M}_D = {it:I} - {it:D}({it:D}'{it:W}{it:D})^-1{it:D}'{it:W}{p_end}

{pstd}
is the residual-maker for the fixed effects (with {it:W} = {it:I} in the
unweighted case). The entire estimation problem therefore reduces to
computing {it:M}_D {it:z} for {it:z} = {it:y}, {it:x}_1, ..., {it:x}_k: that
is, to removing from each column the part explained by the fixed effects.

{pstd}
{bf:One fixed effect.} When {it:D} has a single dimension, the projection
{it:D}({it:D}'{it:D})^-1{it:D}' is a group average, and the residual-maker
subtracts the group mean:

{p 8 15 2}({it:M}_D {it:z})_i = {it:z}_i - zbar_g(i),
        zbar_g = (1/{it:n}_g) sum_{j in g} {it:z}_j{p_end}

{pstd}
This is exact and is computed in one pass over the data.

{pstd}
{bf:Several fixed effects.} With two or more crossed dimensions the dummy
matrix is {it:D} = [{it:D}_1, {it:D}_2, ...] and the projection is no longer
a single group-mean subtraction. Let
{it:M}_d = {it:I} - {it:D}_d({it:D}_d'{it:D}_d)^-1{it:D}_d' be the
group-mean subtraction for dimension {it:d}. The projection onto the sum of
the dummy spaces is obtained by alternating projections:

{p 8 15 2}{it:M}_D {it:z} = lim_{m -> infinity}
        ({it:M}_1 {it:M}_2 ... {it:M}_L)^m {it:z}{p_end}

{pstd}
Each application of {it:M}_d is one group-mean pass, so one sweep over all
dimensions costs O({it:N}{it:L}) arithmetic operations and requires only the
group sums. The iterates converge to the fixed point of a Gauss-Seidel sweep
on the fixed-effect normal equations.

{pstd}
{bf:Convergence.} Alternating projections converge linearly. The rate is
governed by the angle between the dummy subspaces (equivalently, by the
spectrum of the graph that links levels across dimensions). On well-connected
graphs, such as a worker-firm panel with many workers per firm, the rate is
fast and a handful of sweeps suffices. On hard graphs, such as a design in
which each worker links many firms, the rate approaches one and plain sweeps
can require thousands of iterations.

{pstd}
{bf:Acceleration.} {helpb regfe} applies Aitken's delta-squared acceleration in
its vector form ({help regfe##ref_orig11:Macleod 1986};
{help regfe##ref_orig10:Irons and Tuck 1969}). After every few sweeps
it uses three successive iterates {it:z}_{t-2}, {it:z}_{t-1}, {it:z}_t to
form

{p 8 15 2}{it:d}2 = {it:z}_t - 2{it:z}_{t-1} + {it:z}_{t-2},
        {it:t} = <{it:z}_t - {it:z}_{t-1}, {it:d}2> / <{it:d}2, {it:d}2>{p_end}

{pstd}
and replaces {it:z}_t by {it:z}_t - {it:t}({it:z}_t - {it:z}_{t-1}). This
extrapolates along the dominant error direction; it is a vector Aitken
extrapolation and leaves the fixed point unchanged.

{pstd}
{bf:Krylov escalation.} When the accelerated sweeps stall, the remaining
problem is the fixed-effect normal equations

{p 8 15 2}{it:D}'{it:W}{it:D}{it:g} = {it:D}'{it:W}{it:z}{p_end}

{pstd}
solved by preconditioned conjugate gradients (CG;
{help regfe##ref_orig9:Hestenes and Stiefel 1952}). For the related LSMR algorithm see {help regfe##ref_orig12:Fong and Saunders 2011}. The matrix
{it:A} = {it:D}'{it:W}{it:D} is never formed. Its action on a vector {it:v}
is computed by two group-mean passes: expand {it:v} to the observations,
weight by {it:w}_i, and accumulate the group sums. Once {it:g} is found, the
residualised data are {it:z} - {it:D}{it:g}.

{pstd}
{bf:Preconditioners.} The Krylov step is only as good as its preconditioner.
The table summarises what each preconditioner "sees" and how the condition
number kappa behaves as the problem grows:

{p2colset 5 24 24 2}{...}
{p2col :{bf:Jacobi}}only the diagonal (node degrees); kappa grows like
                     1/spectral gap and deteriorates rapidly as the graph
                     worsens.{p_end}
{p2col :{bf:block-Jacobi}}blocks within one effect; same order, better
                     constant.{p_end}
{p2col :{bf:additive Schwarz}}factor pairs of subdomains (largest effect x
                     another effect); still single-level, kappa ~ 1/H^2,
                     degrades as the subdomain grows.{p_end}
{p2col :{bf:CMG}}hierarchy of the whole graph; bounded, essentially
                     independent of N and connectivity.{p_end}
{p2colreset}{...}

{pstd}
All four are implemented and used by {helpb regfe}. They operate on the fixed
effect graph whose nodes are the levels of the absorbed effects and whose
edges join levels of different dimensions that share an observation (edge
weight = sum of observation weights):

{p2colset 5 22 22 2}{...}
{p2col :{bf:Jacobi}}the diagonal of {it:A} = {it:D}'{it:W}{it:D}, i.e. the
                     per-group weight sums.{p_end}
{p2col :{bf:block-Jacobi}}nodes are partitioned into BFS clusters of the
                     graph (at most 16 nodes); the principal submatrix of
                     {it:A} on each block is factorised by Cholesky and
                     solved exactly within the block.{p_end}
{p2col :{bf:additive Schwarz}}the same clusters enlarged by one hop of
                     neighbours (up to 32 nodes), summed additively.{p_end}
{p2col :{bf:CMG}}aggregation-based (composite) multigrid
                     ({help regfe##ref_orig13:Koutis, Miller, and Tolliver 2011}):
                     levels are built
                     by same-colour aggregation of the graph (nodes of one
                     absorbed effect are aggregated through their common
                     neighbours), the coarse operator is the Galerkin product
                     {it:P}'{it:AP} with piecewise-constant prolongation, the
                     smoother is damped Jacobi with two pre- and two
                     post-sweeps, coarse levels are visited twice (W-cycle),
                     and the coarsest system is solved exactly by Cholesky
                     after removing the checkerboard null space of each
                     connected component.{p_end}
{p2colreset}{...}

{pstd}
Aggregation preserves the colour of the nodes (their fixed-effect
dimension). This matters because {it:A} is singular: its null space is
spanned by the alternating "checkerboard" vector (+1 on one effect, -1 on
the others) of each connected component. Colour-preserving aggregation keeps
that near-null space representable on every coarse level, which is what makes
the V/W-cycle effective on sparse, poorly connected graphs.

{pstd}
{bf:Solver selection.} {helpb regfe} chooses the fastest method for the graph
at hand and escalates only when needed:

{p2colset 5 22 22 2}{...}
{p2col :{bf:one dimension}}exact group-mean subtraction in one pass.{p_end}
{p2col :{bf:two or more}}accelerated alternating projections as a cheap warm
                     start (25 sweeps for two dimensions, 200 otherwise).{p_end}
{p2col :{bf:two dimensions}}Schur-complement PCG on the smaller effect
                     (diagonal preconditioner first); when that stalls and
                     the Schur graph has small bandwidth after reverse
                     Cuthill-McKee ordering, the Schur complement is
                     factorised directly by banded Cholesky (exact, one
                     factorisation for all right-hand sides); otherwise the
                     preconditioner escalates to additive Schwarz blocks of
                     the effect graph and finally to the full-system PCG
                     below.{p_end}
{p2col :{bf:full system}}PCG on the normal equations with escalating
                     preconditioners: Jacobi (40 iterations), block-Jacobi
                     (80), additive Schwarz (120), CMG (full budget). The
                     first preconditioner that converges is kept.{p_end}
{p2colreset}{...}

{pstd}
The chosen method is reported by {opt timeit}, printed below the estimation
table, and stored in {cmd:e(regfe_method)} as {cmd:map,irons-tuck},
{cmd:schur,jacobi}, {cmd:schur,direct}, {cmd:schur,schwarz},
{cmd:schur,amg}, {cmd:cg,jacobi}, {cmd:cg,block-jacobi}, {cmd:cg,schwarz},
or {cmd:cg,cmg}.

{pstd}
{bf:Implementation.} Fixed-effect levels are encoded as contiguous integers
(an array remap when the values are bounded positive integers, a hash map
otherwise). Observations are reordered by group with a counting sort so that
group accumulation writes to disjoint memory and can be run in parallel; the
engine uses the {cmd:rayon} data-parallelism library for group accumulation,
demeaning, cross-products, and the covariance meat. Singleton dropping and
encoding run inside the plugin, and the encoding is reused across the
singleton pass and the absorption pass.

{pstd}
After absorption, OLS is solved by Cholesky on the residualised cross-product
{it:X}'{it:X}; the intercept is recovered on the original scale as
ybar - xbar'{it:b}; and the covariance matrix is formed as a sandwich; see
{help regfe##inference:Inference}.

{pstd}
{bf:Performance.} The table preserves the pre-2.1.25 benchmark and reports local run times (seconds) on a 22-thread
Intel Core Ultra 9 185H laptop running Stata 19.5 MP under Windows, comparing
{helpb areg}, {helpb xtreg}, {helpb reghdfe}, {helpb xhdfe}, {helpb fereg}
and {helpb regfe}. All models include {cmd:cluster(firm)}, an intercept and
four regressors; each command is run twice and the second (warm) run is
reported. The {helpb areg} column uses {cmd:absorb(...) cluster(firm)}; the
{helpb xtreg} column sets {cmd:xtset firm} and uses
{cmd:fe absorb(worker ...) vce(cluster firm)} because {helpb xtreg}
automatically adds the panel variable to the absorbed effects. Times vary
with hardware and load. See {helpb regfe_examples} for the complete data
generation and timing do-file used to produce the table.

{col 10}{bf:Data}{col 29}{bf:areg}{col 39}{bf:xtreg}{col 49}{bf:reghdfe}{col 61}{bf:xhdfe}{col 69}{bf:fereg}{col 76}{bf:regfe}
{col 10}1M, 2-way FE{col 29}2.74{col 39}4.82{col 49}4.94{col 61}0.62{col 69}0.97{col 76}0.89
{col 10}500k, sparse ring{col 29}4.65{col 39}6.17{col 49}232.60{col 61}2.78{col 69}1.59{col 76}1.36
{col 10}1M, 3-way FE{col 29}2.82{col 39}6.50{col 49}9.29{col 61}0.89{col 69}2.00{col 76}1.64
{col 10}1M, 5-way FE{col 29}4.22{col 39}10.01{col 49}22.24{col 61}1.03{col 69}1.80{col 76}1.41

{pstd}
Rows: 1M two-way = 1,000,000 observations with worker (100,000 levels) and
firm (10,000 levels) effects assigned at random; sparse ring = 500,000
observations in a worker-period-firm design where
firm = mod(worker + 7*period, 15000) + 1, one connected sparse ring (7 and 15,000 are coprime); 3-way and 5-way add industry (5,000 levels), occupation
(2,000 levels) and year (10 levels) to the 1M two-way design. {helpb regfe} is
faster than {helpb fereg} in all four designs, about 1.7 to 3.4 times faster
than the updated official {helpb areg} command, about 4.0 to 7.1 times faster
than {helpb xtreg}, about 5.6 to 171 times as fast as {helpb reghdfe}, and slower than {helpb xhdfe} only on
the well-connected 1M designs where alternating projections converge in a
few sweeps. On the sparse ring the Schur complement is solved directly
({cmd:schur,direct}), which is why {helpb regfe} is the fastest there.

{pstd}
{bf:Scope of the regfe family.} {helpb regfe} implements linear models with
absorbed intercepts (including interactions of fixed effects), absorbed
slopes ({cmd:g#c.z}), iid, HC1, (multiway) cluster, pooled and panel-specific
Newey-West HAC, Driscoll-Kraay, {help regfe##ref_orig21:Conley (1999)}
spatial HAC and multiplicative
space-time Conley HAC inference, the wild cluster bootstrap with null-imposed
confidence sets, the four preconditioners described above, and weighted least
squares through {cmd:aw}, {cmd:fw}, {cmd:pw} and {cmd:iw}. {cmd:aw}, {cmd:pw}
and {cmd:iw} are normalized to sum to the number of observations, and
{cmd:pw} defaults to robust (HC1) inference.

{pstd}
Nonlinear and instrumental-variable models are implemented by companion commands that reuse the same independent
Rust-native absorption engine and follow the same conventions as {helpb regfe}
and their reference commands:

{p2colset 5 22 22 2}{...}
{p2col :{bf:{help regfelogit}}}logit with high-dimensional fixed effects,
                     estimated by IRLS and validated against {helpb logit} with
                     explicit dummies.{p_end}
{p2col :{bf:{help regfeppml}}}Poisson (PPML) with high-dimensional fixed
                     effects, estimated by IRLS and validated against
                     {helpb poisson} with explicit dummies.{p_end}
{p2col :{bf:{help regfenbreg}}}negative binomial (NB2) with high-dimensional
                     fixed effects, estimated by Newton-Raphson with the
                     observed-information weights and validated against
                     {helpb nbreg} with explicit dummies; reports alpha.{p_end}
{p2col :{bf:{help regfeiv}}}linear IV with high-dimensional fixed effects:
                     two-stage least squares, LIML and two-step GMM, plus
                     control functions ({cmd:cf}), with robust, cluster and
                     classical VCE, first-stage reporting ({cmd:first}) and
                     the Hansen J test.{p_end}
{p2colreset}{...}

{pstd}
No {it:regfeprobit} command is provided: unlike the logit there is no
sufficient statistic or conditional likelihood for fixed-effect probit, so
the unconditional fixed-effects MLE is inconsistent with fixed T (incidental
parameters; {help regfe##ref_orig26:Neyman and Scott (1948)};
{help regfe##ref_orig27:Fernandez-Val and Weidner (2016)}); use the
bias-corrected {helpb logitfe} or {helpb probitfe} instead.

{pstd}
No command is provided for censored or truncated regression with absorbed
fixed effects (Tobit or {cmd:truncreg} type): there is no sufficient statistic
or conditional likelihood for fixed effects, the unconditional fixed-effects
MLE is inconsistent with fixed T, and Stata offers only random-effects
{cmd:xttobit} or cross-sectional {cmd:truncreg}; see {help regfenbreg}
for the same argument in the count-data context.

{pstd}
{bf:Remaining limitations.} The following are the open items in {helpb regfe}
itself:

{p2colset 5 22 22 2}{...}
{p2col :{bf:preconditioners}}block-Jacobi and additive Schwarz are fixed-size
                     subdomain methods; adaptive coarse spaces (e.g. spectral
                     or smoothed aggregation) could reduce the CMG iteration
                     count further (not attempted: the existing
                     color-preserving aggregation already preserves the FE
                     near-null space, and spectral coarse spaces would require
                     dense local eigensolves that are likely to erase the
                     speed advantage on large graphs).{p_end}
{p2col :{bf:sparse graphs}}when the Schur graph has large bandwidth the
                     direct factorisation is skipped and the iterative
                     Schwarz preconditioner is used; a low-stretch
                     spanning-tree or multigrid preconditioner for the Schur
                     complement would remove the remaining dependence on the
                     graph diameter (not attempted: constructing a robust
                     low-stretch tree for weighted bipartite Schur graphs is
                     a substantial solver project, and current benchmarks
                     already show regfe close to or faster than the available
                     native alternatives on the tested sparse designs).{p_end}
{p2colreset}{...}

{marker dof}{...}
{title:Degrees of freedom}

{pstd}
Absorbing fixed effects consumes degrees of freedom. Let {it:L}_d be the
number of levels of dimension {it:d}. Not all levels are free:

{p2colset 5 36 36 2}{...}
{p2col :{bf:nested in a cluster}}a dimension that is also a cluster variable
                            (or is nested within one) is perfectly collinear
                            with the cluster dummies used for inference; it
                            contributes 0.{p_end}
{p2col :{bf:collinear with the intercept}}among the remaining dimensions, one
                            level per dimension is collinear with the
                            intercept. If any dimension is nested in a
                            cluster, every remaining dimension loses one
                            level; otherwise all but the first lose one.{p_end}
{p2colreset}{...}

{pstd}
The absorbed and residual degrees of freedom are

{p 8 15 2}{it:df}_a = sum_d ({it:L}_d - {it:r}_d),
        {it:df}_m = {it:k},   {it:df}_r = {it:N} - {it:df}_a - {it:df}_m{p_end}

{pstd}
where {it:k} is the number of slope coefficients (the intercept is not
counted separately when fixed effects are absorbed). When clustering,
{it:df}_r is capped at {it:G} - 1, where {it:G} is the number of clusters,
reflecting the effective sample size for cluster-robust inference. The
variance estimators that use these degrees of freedom are described in
{help regfe##inference:Inference}.

{marker inference}{...}
{title:Inference}

{pstd}
The covariance matrix is the sandwich estimator

{p 8 15 2}{it:V} = ({it:X}'{it:X})^-1 {it:M} ({it:X}'{it:X})^-1{p_end}

{pstd}
computed on the design matrix augmented with the intercept, so the intercept
gets a proper variance. The meat {it:M} depends on the requested
{opt vce()}; see {help regfe##options:Options}.

{p2colset 5 22 22 2}{...}
{p2col :{bf:unadjusted}}{it:V} = {it:s}^2 ({it:X}'{it:X})^-1 with
                     {it:s}^2 = {it:e}'{it:e}/{it:df}_r.{p_end}
{p2col :{bf:robust (HC1)}}{it:M} = sum_i {it:w}_i^2 {it:e}_i^2
                     {it:x}_i{it:x}_i', scaled by {it:N}/({it:N} - {it:K}).{p_end}
{p2col :{bf:cluster}}{it:M} = sum_g (sum_{i in g} {it:w}_i{it:e}_i{it:x}_i)
                     (sum_{i in g} {it:w}_i{it:e}_i{it:x}_i)', scaled by
                     ({it:N} - 1)/({it:N} - {it:K}) * {it:G}/({it:G} - 1).{p_end}
{p2col :{bf:hac (Newey-West)}}{it:M} is built from the observation-level
                     scores {it:u}_i = {it:w}_i{it:e}_i{it:x}_i ordered by
                     {opt time()}, with a Bartlett kernel of bandwidth
                     {it:L}: {it:M} = sum_i {it:u}_i{it:u}_i' +
                     sum_l (1 - l/({it:L}+1)) sum_i ({it:u}_i{it:u}_{i-l}' +
                     {it:u}_{i-l}{it:u}_i'), scaled by {it:N}/({it:N} - {it:K}).{p_end}
{p2col :{bf:dk (Driscoll-Kraay)}}{it:M} uses the same Bartlett weighting on
                     period-level sums {it:s}_t = sum_{i in t}
                     {it:w}_i{it:e}_i{it:x}_i, which is robust to serial and
                     cross-sectional dependence.{p_end}
{p2colreset}{...}

{pstd}
Here {it:K} = {it:df}_a + {it:df}_m is the total number of parameters,
absorbed plus slopes; the cluster correction carries a one-unit nested
adjustment when an absorbed effect is nested within a cluster. See
{help regfe##dof:Degrees of freedom} for {it:df}_r and {it:K}.

{pstd}
{bf:HAC and Driscoll-Kraay.} The two estimators differ in how the score is
formed before the Bartlett kernel 1 - l/({it:L}+1) is applied.

{pstd}
{cmd:vce(hac nw)} is {help regfe##ref_orig18:Newey and West (1987)} on the
pooled series: the observations are
sorted by the {opt time()} variable and the lagged products are taken between
consecutive {it:observations}. With one observation per period this
coincides exactly with Stata's {helpb newey}; in a panel with several
observations per period the within-period cross-sectional correlation is not
averaged out, so the standard errors can be much smaller than cluster-robust
ones.

{pstd}
{cmd:vce(dk)} is {help regfe##ref_orig20:Driscoll and Kraay (1998)}: the
scores are first summed within each
period ({it:s}_t = sum_{i in t} {it:w}_i{it:e}_i{it:x}_i) and the lagged
products are taken between these period-level sums. It is robust to both
serial and cross-sectional dependence, and it therefore differs from
{cmd:vce(hac nw)} whenever a period contains more than one observation.

{pstd}
The lag length defaults to floor(4({it:T}/100)^(2/9))
({help regfe##ref_orig19:Newey and West 1994}; {it:T} = number of
observations for {cmd:hac}, number of periods for {cmd:dk}) and can be set as
{cmd:vce(hac nw 4)} or {cmd:vce(dk 4)}.

{pstd}
{bf:Wild cluster bootstrap.} With {opt wild(#)} and cluster-robust inference
{helpb regfe} reports wild cluster restricted bootstrap (WCR) p-values for each
slope ({help regfe##ref_orig22:Cameron, Gelbach, and Miller 2008};
{help regfe##ref_orig25:MacKinnon and Webb 2017}). For coefficient {it:j} the
null {it:beta}_j = 0 is imposed and the
restricted residuals are multiplied by random weights drawn from the
{help regfe##ref_orig24:Webb (2014)} six-point
distribution. One or more cluster dimensions are supported:
with {it:S} dimensions the weights are drawn at the intersection (cell) of
all {it:S} dimensions and the bootstrap meat is assembled by
inclusion-exclusion over the non-empty subsets of dimensions, exactly as the
multiway sandwich in {cmd:e(V)}. The bootstrap t statistic is compared with
the observed t statistic and the p-value is
(1 + #{|{it:t}*| >= |{it:t}|})/({it:B} + 1).

{pstd}
With {opt wildtest(varlist)} the same construction yields a joint Wald test.
The null {it:R beta} = 0 restricts the listed coefficients to zero; the
observed statistic is {it:W} = {it:R b}' ({it:R V R}')^-1 {it:R b} and the
bootstrap replicates {it:W}* use the restricted estimates and the
inclusion-exclusion bootstrap meat. The reported statistic is
{it:F} = {it:W}/{it:q} with {it:q} tested coefficients.

{pstd}
The coefficient table itself is {bf:not} modified by {opt wild()}: it keeps
the conventional cluster-robust standard errors, t statistics and p-values,
and the bootstrap p-values are printed in separate blocks below the table
(side by side with the conventional cluster p-values for individual slopes)
and stored in {cmd:e(wb_p)}, {cmd:e(wb_wald_F)}, {cmd:e(wb_wald_p)} and
{cmd:e(wb_wald_df)}. This is deliberate. The wild cluster bootstrap is a
test-inversion procedure: it imposes the null hypothesis and compares the
observed statistic with the distribution simulated under that null. It
therefore yields p-values, not sampling variances: there is no "wild bootstrap
standard error" to put in the std. err. column, and a symmetric confidence
interval built from a standard error would be inconsistent with the
bootstrap test. A wild bootstrap confidence interval can only be obtained by
inverting the test over a grid of null values, which is a different object
from the table's interval. Reporting the conventional table unchanged and
adding the bootstrap p-values separately also follows the convention of the
standard implementations (for example, Stata's {cmd:boottest} and R's
{cmd:fwildclusterboot}), and keeps the table reproducible without the
bootstrap. To base a decision on the bootstrap p-value, read the "Wild p"
column; the conventional p-value remains in the table above for comparison.

{pstd}
{bf:Multiway clustering.} With {it:S} cluster dimensions the meat is the
inclusion-exclusion sum over non-empty subsets {it:T} of the dimensions,

{p 8 15 2}{it:M} = sum_T (-1)^(|{it:T}|+1) {it:M}_T{p_end}

{pstd}
where {it:M}_T aggregates the scores by the intersection of the dimensions
in {it:T}, and each term uses its own number of clusters {it:G}_T in the
small-sample correction; see
{help regfe##ref_orig23:Cameron, Gelbach, and Miller (2011)}.

{marker examples}{...}
{title:Examples}

{pstd}For the complete synthetic benchmark that generates the data and
reproduces the run-time table on another computer, see {helpb regfe_examples}.{p_end}

{pstd}{bf:Setup}{p_end}
{phang2}{stata "webuse nlswork, clear":webuse nlswork, clear}{p_end}

{pstd}{bf:Two-way fixed effects}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) cluster(idcode)":regfe ln_wage tenure, absorb(idcode year) cluster(idcode)}{p_end}
{phang2}Equivalent to: {stata "reghdfe ln_wage tenure, absorb(idcode year) cluster(idcode)":reghdfe ln_wage tenure, absorb(idcode year) cluster(idcode)}{p_end}
{phang2}Equivalent to: {stata "fereg ln_wage tenure, absorb(idcode year) vce(cluster idcode)":fereg ln_wage tenure, absorb(idcode year) vce(cluster idcode)}{p_end}
{phang2}Equivalent to: {stata "xhdfe ln_wage tenure, absorb(idcode year) cluster(idcode)":xhdfe ln_wage tenure, absorb(idcode year) cluster(idcode)}{p_end}

{pstd}{bf:Three-way fixed effects with residuals}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year occ) residuals(ehat)":regfe ln_wage tenure, absorb(idcode year occ) residuals(ehat)}{p_end}

{pstd}{bf:Interaction of two absorbed effects}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year#occ_code) cluster(idcode)":regfe ln_wage tenure, absorb(idcode year#occ_code) cluster(idcode)}{p_end}

{pstd}{bf:Absorbed slope (group-specific trend)}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year#c.ttl_exp) cluster(idcode)":regfe ln_wage tenure, absorb(idcode year#c.ttl_exp) cluster(idcode)}{p_end}

{pstd}{bf:Multiway clustering}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) cluster(idcode occ)":regfe ln_wage tenure, absorb(idcode year) cluster(idcode occ)}{p_end}

{pstd}{bf:Newey-West standard errors}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) vce(hac nw 3) time(year)":regfe ln_wage tenure, absorb(idcode year) vce(hac nw 3) time(year)}{p_end}

{pstd}{bf:Driscoll-Kraay standard errors}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) vce(dk 3) time(year)":regfe ln_wage tenure, absorb(idcode year) vce(dk 3) time(year)}{p_end}

{pstd}{bf:Panel-specific Newey-West standard errors}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) vce(hac panel 3) time(year) panelvar(idcode)":regfe ln_wage tenure, absorb(idcode year) vce(hac panel 3) time(year) panelvar(idcode)}{p_end}

{pstd}{bf:Conley spatial HAC standard errors}{p_end}
{phang2}{stata "gen lat = 25 + idcode/100":gen lat = 25 + idcode/100}{p_end}
{phang2}{stata "gen lon = -90 + (year-68)*2":gen lon = -90 + (year-68)*2}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) vce(conley 100) latitude(lat) longitude(lon)":regfe ln_wage tenure, absorb(idcode year) vce(conley 100) latitude(lat) longitude(lon)}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) vce(conley 100) latitude(lat) longitude(lon) time(year) timeband(3)":regfe ln_wage tenure, absorb(idcode year) vce(conley 100) latitude(lat) longitude(lon) time(year) timeband(3)}{p_end}

{pstd}{bf:Wild cluster bootstrap}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) cluster(idcode) wild(999)":regfe ln_wage tenure, absorb(idcode year) cluster(idcode) wild(999)}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) cluster(idcode year) wild(999)":regfe ln_wage tenure, absorb(idcode year) cluster(idcode year) wild(999)}{p_end}
{phang2}{stata "regfe ln_wage tenure hours, absorb(idcode year) cluster(idcode) wild(999) wildtest(tenure hours)":regfe ln_wage tenure hours, absorb(idcode year) cluster(idcode) wild(999) wildtest(tenure hours)}{p_end}
{phang2}{stata "regfe ln_wage tenure, absorb(idcode year) cluster(idcode) wild(999) wildci(95)":regfe ln_wage tenure, absorb(idcode year) cluster(idcode) wild(999) wildci(95)}{p_end}

{pstd}{bf:Use inside regflow}{p_end}
{phang2}{stata "regflow, dep(ln_wage) ind(tenure) absorb(idcode year) cluster(idcode) model(regfe)":regflow, dep(ln_wage) ind(tenure) absorb(idcode year) cluster(idcode) model(regfe)}{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
{helpb regfe} stores the following in {cmd:e()}:

{synoptset 32 tabbed}{...}
{synopt:{cmd:e(b)}}coefficient vector{p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(df_m)}}model degrees of freedom{p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom{p_end}
{synopt:{cmd:e(df_a)}}absorbed degrees of freedom{p_end}
{synopt:{cmd:e(r2)}}R-squared{p_end}
{synopt:{cmd:e(r2_a)}}adjusted R-squared{p_end}
{synopt:{cmd:e(r2_within)}}within R-squared{p_end}
{synopt:{cmd:e(r2_a_within)}}adjusted within R-squared{p_end}
{synopt:{cmd:e(F)}}Wald F statistic for the slopes{p_end}
{synopt:{cmd:e(p)}}p-value of {cmd:e(F)}{p_end}
{synopt:{cmd:e(rss)}}residual sum of squares{p_end}
{synopt:{cmd:e(tss)}}total sum of squares{p_end}
{synopt:{cmd:e(rmse)}}root mean squared error{p_end}
{synopt:{cmd:e(absvars)}}absorbed fixed effects{p_end}
{synopt:{cmd:e(dof_table)}}absorbed DoF table: categories, redundant, number of
                             coefficients, exact and nested flags{p_end}
{synopt:{cmd:e(clustvar)}}cluster variables{p_end}
{synopt:{cmd:e(N_clust)}}number of clusters{p_end}
{synopt:{cmd:e(cmd)}}{helpb regfe}{p_end}
{synopt:{cmd:e(model)}}{helpb regfe}{p_end}
{synopt:{cmd:e(regfe_bandwidth)}}Conley kernel bandwidth ({cmd:vce(conley)}){p_end}
{synopt:{cmd:e(regfe_timeband)}}Conley temporal bandwidth with
                             {cmd:timeband()}{p_end}
{synopt:{cmd:e(wb_ci)}}null-imposed wild-bootstrap confidence intervals
                             (lower, upper){p_end}
{synopt:{cmd:e(wb_ci_level)}}confidence level of {cmd:e(wb_ci)}{p_end}
{synopt:{cmd:e(regfe_version)}}{cmd:2.2.0}{p_end}
{synopt:{cmd:e(regfe_method)}}{cmd:direct}, {cmd:map,irons-tuck},
                             {cmd:schur,jacobi}, {cmd:schur,direct},
                             {cmd:schur,schwarz}, {cmd:schur,amg},
                             {cmd:cg,jacobi}, {cmd:cg,block-jacobi},
                             {cmd:cg,schwarz}, or {cmd:cg,cmg}{p_end}
{synopt:{cmd:e(method)}}same as {cmd:e(regfe_method)}: the solver actually used{p_end}
{synopt:{cmd:e(regfe_iters)}}absorption iterations performed{p_end}
{synopt:{cmd:e(regfe_converged)}}1 if the solver converged{p_end}
{synopt:{cmd:e(regfe_escalated)}}1 if the Krylov fallback was used{p_end}
{synopt:{cmd:e(regfe_time)}}estimation time in seconds (only with {opt timeit}){p_end}
{synopt:{cmd:e(regfe_tol)}}convergence tolerance used by the solver{p_end}
{synopt:{cmd:e(regfe_n_singletons)}}singleton observations dropped{p_end}
{synopt:{cmd:e(vce)}}{cmd:unadjusted}, {cmd:robust}, {cmd:cluster},
                             {cmd:hac}, or {cmd:dk}{p_end}
{synopt:{cmd:e(regfe_lag)}}Bartlett lag length used by {cmd:hac} / {cmd:dk}{p_end}
{synopt:{cmd:e(wildboot_reps)}}number of wild bootstrap replications{p_end}
{synopt:{cmd:e(wb_p)}}wild cluster bootstrap p-values (1 x {it:k} matrix){p_end}
{synopt:{cmd:e(wb_wald_F)}}observed Wald statistic of the wild bootstrap joint
                             test{p_end}
{synopt:{cmd:e(wb_wald_p)}}bootstrap p-value of the joint test{p_end}
{synopt:{cmd:e(wb_wald_df)}}number of tested coefficients{p_end}
{synopt:{cmd:e(predict)}}{helpb regfe_p}{p_end}
{p2colreset}{...}

{pstd}For the worker-firm model see {help regfe##ref_akm:Abowd, Kramarz, and Margolis (1999)}. {help regfe##ref_jw:Jochmans and Weidner (2019)} connect precision to the network. Estimating variance components requires additional care, as explained by {help regfe##ref_kss:Kline, Saggio, and Sølvsten (2020)}.{p_end}

{pstd}{cmd:e(sample)} marks retained observations. {cmd:residuals()} requires a new variable name.{p_end}

{marker references}{...}
{title:References}

{marker ref_akm}{...}
{phang}
Abowd, J. M., F. Kramarz and D. N. Margolis. 1999. "High wage workers and high wage firms." {it:Econometrica} 67: 251-333. {browse "https://doi.org/10.1111/1468-0262.00020":doi:10.1111/1468-0262.00020}{p_end}

{marker ref_orig2}{...}
{phang}
Abowd, John M., Robert H. Creecy, and Francis Kramarz. 2002. "Computing Person
and Firm Effects Using Linked Longitudinal Employer-Employee Data." LEHD
Technical Paper TP-2002-06, U.S. Census Bureau.{p_end}

{marker ref_arellano}{...}
{phang}
Arellano, M. 1987. "Computing robust standard errors for within-groups estimators." {it:Oxford Bulletin of Economics and Statistics} 49: 431-434. {browse "https://doi.org/10.1111/j.1468-0084.1987.mp49004006.x":doi:10.1111/j.1468-0084.1987.mp49004006.x}{p_end}

{marker ref_cm}{...}
{phang}
Cameron, A. C. and D. L. Miller. 2015. "A practitioner's guide to cluster-robust inference." {it:Journal of Human Resources} 50: 317-372. {browse "https://doi.org/10.3368/jhr.50.2.317":doi:10.3368/jhr.50.2.317}{p_end}

{marker ref_orig22}{...}
{phang}
Cameron, A. Colin, Jonah B. Gelbach, and Douglas L. Miller. 2008.
"Bootstrap-Based Improvements for Inference with Clustered Errors."
{it:Review of Economics and Statistics} 90(3): 414-427.
{browse "https://doi.org/10.1162/rest.90.3.414":doi:10.1162/rest.90.3.414}.{p_end}

{marker ref_orig23}{...}
{phang}
Cameron, A. Colin, Jonah B. Gelbach, and Douglas L. Miller. 2011. "Robust
Inference with Multiway Clustering." {it:Journal of Business & Economic
Statistics} 29(2): 238-249.
{browse "https://doi.org/10.1198/jbes.2010.07136":doi:10.1198/jbes.2010.07136}.{p_end}

{marker ref_orig21}{...}
{phang}
Conley, Timothy G. 1999. "GMM Estimation with Cross Sectional Dependence."
{it:Journal of Econometrics} 92(1): 1-45.
{browse "https://doi.org/10.1016/S0304-4076(98)00084-0":doi:10.1016/S0304-4076(98)00084-0}.{p_end}

{marker ref_orig5}{...}
{phang}
Correia, Sergio. 2016. "A Feasible Estimator for Linear Models with Multi-Way
Fixed Effects." 2016 Stata Conference, Stata Users Group.
{browse "https://EconPapers.repec.org/RePEc:boc:scon16:24":https://EconPapers.repec.org/RePEc:boc:scon16:24}.{p_end}

{marker ref_orig6}{...}
{phang}
Correia, Sergio. 2017. "Linear Models with High-Dimensional Fixed Effects: An
Efficient and Feasible Estimator." Working paper.
{browse "https://www.scorreia.com/research/hdfe.pdf":https://www.scorreia.com/research/hdfe.pdf}.{p_end}

{marker ref_orig20}{...}
{phang}
Driscoll, John C., and Aart C. Kraay. 1998. "Consistent Covariance Matrix
Estimation with Spatially Dependent Panel Data." {it:Review of Economics and
Statistics} 80(4): 549-560.
{browse "https://doi.org/10.1162/003465398557825":doi:10.1162/003465398557825}.{p_end}

{marker ref_orig27}{...}
{phang}
Fernandez-Val, Ivan, and Martin Weidner. 2016. "Individual and Time Effects in
Nonlinear Panel Models with Large N, T." {it:Journal of Econometrics} 192(1):
291-312.
{browse "https://doi.org/10.1016/j.jeconom.2015.12.014":doi:10.1016/j.jeconom.2015.12.014}.{p_end}

{marker ref_orig15}{...}
{phang}
Fischer, Alexander, and Kristof Schröder. 2026. "Graph Preconditioning for
High-Dimensional Fixed Effects Regression." Working paper.
{browse "https://github.com/py-econometrics/within-paper":https://github.com/py-econometrics/within-paper}.{p_end}

{marker ref_orig12}{...}
{phang}
Fong, David Chin-Lung, and Michael Saunders. 2011. "LSMR: An Iterative Algorithm
for Sparse Least-Squares Problems." {it:SIAM Journal on Scientific Computing}
33(5): 2950-2971.
{browse "https://doi.org/10.1137/10079687X":doi:10.1137/10079687X}.{p_end}

{marker ref_orig0}{...}
{phang}
Frisch, Ragnar, and Frederick V. Waugh. 1933. "Partial Time Regressions as
Compared with Individual Trends." {it:Econometrica} 1(4): 387-401.
{browse "https://doi.org/10.2307/1907330":doi:10.2307/1907330}.{p_end}

{marker ref_orig4}{...}
{phang}
Gaure, Simen. 2013. "OLS with Multiple High Dimensional Category Variables."
{it:Computational Statistics & Data Analysis} 66: 8-18.
{browse "https://doi.org/10.1016/j.csda.2013.03.024":doi:10.1016/j.csda.2013.03.024}.{p_end}

{marker ref_lfe}{...}
{phang}
Gaure, S. 2013. "lfe: Linear group fixed effects." {it:The R Journal} 5(2): 104-116. {browse "https://doi.org/10.32614/RJ-2013-031":doi:10.32614/RJ-2013-031}{p_end}

{marker ref_orig3}{...}
{phang}
Guimaraes, Paulo, and Pedro Portugal. 2010. "A Simple Feasible Procedure to Fit
Models with High-Dimensional Fixed Effects." {it:Stata Journal} 10(4): 628-649.
{browse "https://doi.org/10.1177/1536867X1101000406":doi:10.1177/1536867X1101000406}.{p_end}

{marker ref_hal}{...}
{phang}
Halperin, I. 1962. "The product of projection operators." {it:Acta Scientiarum Mathematicarum} 23: 96-99.{p_end}

{marker ref_orig9}{...}
{phang}
Hestenes, Magnus R., and Eduard Stiefel. 1952. "Methods of Conjugate Gradients
for Solving Linear Systems." {it:Journal of Research of the National Bureau of
Standards} 49(6): 409-436.
{browse "https://doi.org/10.6028/jres.049.044":doi:10.6028/jres.049.044}.{p_end}

{marker ref_orig10}{...}
{phang}
Irons, Bruce M., and Robert C. Tuck. 1969. "A Version of the Aitken Accelerator
for Computer Iteration." {it:International Journal for Numerical Methods in
Engineering} 1(3): 275-277.
{browse "https://doi.org/10.1002/nme.1620010306":doi:10.1002/nme.1620010306}.{p_end}

{marker ref_jw}{...}
{phang}
Jochmans, K. and M. Weidner. 2019. "Fixed-effect regressions on network data." {it:Econometrica} 87: 1543-1560. {browse "https://doi.org/10.3982/ECTA14605":doi:10.3982/ECTA14605}{p_end}

{marker ref_kss}{...}
{phang}
Kline, P., R. Saggio and M. Sølvsten. 2020. "Leave-out estimation of variance components." {it:Econometrica} 88: 1859-1898. {browse "https://doi.org/10.3982/ECTA16410":doi:10.3982/ECTA16410}{p_end}

{marker ref_orig13}{...}
{phang}
Koutis, Ioannis, Gary L. Miller, and David Tolliver. 2011. "Combinatorial
Preconditioners and Multilevel Solvers for Problems in Computer Vision and Image
Processing." {it:Computer Vision and Image Understanding} 115(12): 1638-1646.
{browse "https://doi.org/10.1016/j.cviu.2011.05.013":doi:10.1016/j.cviu.2011.05.013}.{p_end}

{marker ref_orig14}{...}
{phang}
Kündig, Pascal, and Fabio Sigrist. 2025. "Scalable Krylov Subspace Methods for
Generalized Mixed-Effects Models with Crossed Random Effects." arXiv:2505.09552.
{browse "https://arxiv.org/abs/2505.09552":https://arxiv.org/abs/2505.09552}.{p_end}

{marker ref_orig1}{...}
{phang}
Lovell, Michael C. 1963. "Seasonal Adjustment of Economic Time Series and
Multiple Regression Analysis." {it:Journal of the American Statistical
Association} 58(304): 993-1010.
{browse "https://doi.org/10.1080/01621459.1963.10480682":doi:10.1080/01621459.1963.10480682}.{p_end}

{marker ref_orig25}{...}
{phang}
MacKinnon, James G., and Matthew D. Webb. 2017. "Wild Bootstrap Inference for
Wildly Different Cluster Sizes." {it:Journal of Applied Econometrics} 32(2):
233-254.
{browse "https://doi.org/10.1002/jae.2508":doi:10.1002/jae.2508}.{p_end}

{marker ref_mnw}{...}
{phang}
MacKinnon, J. G., M. Ø. Nielsen and M. D. Webb. 2023. "Cluster-robust inference: A guide to empirical practice." {it:Journal of Econometrics} 232: 272-299. {browse "https://doi.org/10.1016/j.jeconom.2022.04.001":doi:10.1016/j.jeconom.2022.04.001}{p_end}

{marker ref_orig11}{...}
{phang}
Macleod, Allan J. 1986. "Acceleration of Vector Sequences by Multi-Dimensional
Delta-2 Methods." {it:Communications in Applied Numerical Methods} 2(4):
385-392.
{browse "https://doi.org/10.1002/cnm.1630020409":doi:10.1002/cnm.1630020409}.{p_end}

{marker ref_orig8}{...}
{phang}
Mittag, Nikolas. 2019. "A Simple Method to Estimate Large Fixed Effects Models
Applied to Wage Determinants." {it:Labour Economics} 61: 101766.
{browse "https://doi.org/10.1016/j.labeco.2019.101766":doi:10.1016/j.labeco.2019.101766}.{p_end}

{marker ref_orig18}{...}
{phang}
Newey, Whitney K., and Kenneth D. West. 1987. "A Simple, Positive
Semi-Definite, Heteroskedasticity and Autocorrelation Consistent Covariance
Matrix." {it:Econometrica} 55(3): 703-708.
{browse "https://doi.org/10.2307/1913610":doi:10.2307/1913610}.{p_end}

{marker ref_orig19}{...}
{phang}
Newey, Whitney K., and Kenneth D. West. 1994. "Automatic Lag Selection in
Covariance Matrix Estimation." {it:Review of Economic Studies} 61(4): 631-653.
{browse "https://doi.org/10.2307/2297912":doi:10.2307/2297912}.{p_end}

{marker ref_orig26}{...}
{phang}
Neyman, Jerzy, and Elizabeth L. Scott. 1948. "Consistent Estimates Based on
Partially Consistent Observations." {it:Econometrica} 16(1): 1-32.
{browse "https://doi.org/10.2307/1914288":doi:10.2307/1914288}.{p_end}

{marker ref_ls}{...}
{phang}
Paige, C. C. and M. A. Saunders. 1982. "LSQR: An algorithm for sparse linear equations and sparse least squares." {it:ACM Transactions on Mathematical Software} 8: 43-71. {browse "https://doi.org/10.1145/355984.355989":doi:10.1145/355984.355989}{p_end}

{marker ref_orig17}{...}
{phang}
Portela, Miguel, and Tiago Tavares. 2026. "{helpb xhdfe}: High-Dimensional Fixed
Effects Regression via a C++ Backend." Version 2.35.0.
{browse "https://github.com/reisportela/xhdfe-xfe":https://github.com/reisportela/xhdfe-xfe}.{p_end}

{marker ref_boot}{...}
{phang}
Roodman, D., J. G. MacKinnon, M. Ø. Nielsen and M. D. Webb. 2019. "Fast and wild: Bootstrap inference in Stata using boottest." {it:Stata Journal} 19: 4-60. {browse "https://doi.org/10.1177/1536867X19830877":doi:10.1177/1536867X19830877}{p_end}

{marker ref_orig16}{...}
{phang}
Schmieder, Johannes F. 2026. "{helpb fereg}: Fast High-Dimensional Fixed-Effects
Regressions in Stata." CEPR Discussion Paper No. 22170.
{browse "https://cepr.org/publications/dp22170":https://cepr.org/publications/dp22170}. Author's copy:
{browse "https://johannes-schmieder.com/papers/fereg.pdf":https://johannes-schmieder.com/papers/fereg.pdf}.{p_end}

{marker ref_orig7}{...}
{phang}
Somaini, Paulo, and Frank A. Wolak. 2016. "An Algorithm to Estimate the Two-Way
Fixed Effects Model." {it:Journal of Econometric Methods} 5(1): 143-152.
{browse "https://doi.org/10.1515/jem-2014-0008":doi:10.1515/jem-2014-0008}.{p_end}

{marker ref_st}{...}
{phang}
Spielman, D. A. and S. Teng. 2014. "Nearly linear time algorithms for preconditioning and solving symmetric, diagonally dominant linear systems." {it:SIAM Journal on Matrix Analysis and Applications} 35: 835-885. {browse "https://doi.org/10.1137/090771430":doi:10.1137/090771430}{p_end}

{marker ref_orig24}{...}
{phang}
Webb, Matthew D. 2014. "Reworking Wild Bootstrap Based Inference for Clustered
Errors." Queen's Economics Department Working Paper No. 1315.
{browse "https://qed.econ.queensu.ca/working_papers/papers/qed_wp_1315.pdf":https://qed.econ.queensu.ca/working_papers/papers/qed_wp_1315.pdf}.{p_end}

{marker ref_white}{...}
{phang}
White, H. 1980. "A heteroskedasticity-consistent covariance matrix estimator and a direct test for heteroskedasticity." {it:Econometrica} 48: 817-838. {browse "https://doi.org/10.2307/1912934":doi:10.2307/1912934}{p_end}

{marker author}{...}
{title:Author}

{phang2}{it:{opt Weiwei ZHENG}}{p_end}
{phang2}{it:Email: vivid_zheng@126.com}{p_end}
{phang2}Homepage: {browse "https://weiweizheng.eu.org":https://weiweizheng.eu.org}{p_end}

{marker seealso}{...}
{title:Also see}

{pstd}
{helpb regress}, {helpb reghdfe}, {helpb xhdfe}, {helpb fereg}, {helpb regfelogit}, {helpb regfeppml}, {helpb regfenbreg}, {helpb regfeiv}, {helpb regflow}, {helpb regfe_examples} {p_end}
