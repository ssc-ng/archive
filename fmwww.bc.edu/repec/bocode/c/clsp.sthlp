{smcl}
{* *! version 2.1.0  05dec2026}{...}
{viewerjumpto "Syntax" "clsp##syntax"}{...}
{viewerjumpto "Description" "clsp##description"}{...}
{viewerjumpto "Methods" "clsp##methods"}{...}
{viewerjumpto "Postestimation" "clsp##postestimation"}{...}
{viewerjumpto "Remarks" "clsp##remarks"}{...}
{viewerjumpto "Examples" "clsp##examples"}{...}
{viewerjumpto "Stored results" "clsp##results"}{...}
{viewerjumpto "Warnings and troubleshooting" "clsp##warnings"}{...}
{viewerjumpto "Limitations" "clsp##limitations"}{...}
{viewerjumpto "What's new" "clsp##whatsnew"}{...}

{title:Title}
{phang}
{cmd:clsp} {hline 2} Convex Least Squares Programming (CLSP), a two-step
estimator for underdetermined, ill-posed or structurally constrained
least-squares problems

{title:Requirements}

{phang}
Stata has no native convex optimization tools, so the estimation is performed
by the Python 3 module {bf:pyclsp} (version {bf:5.1.0} or later) through
Stata's Python integration. The module can be installed from the system
shell:

{phang}
{cmd:. shell pip {space 1} install {space 18}pyclsp}{p_end}
{phang}
{cmd:. shell conda install -c ilyabolotov -y pyclsp}{p_end}

{pstd}
Install it into the Python that Stata uses ({cmd:python query}), e.g. with
that Python's {cmd:-m pip install pyclsp}, or in its conda environment.

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmdab:clsp}
{help strings:{it:string}}
{ifin}
[{cmd:,} {it:options}]

{synoptset 35 tabbed}{...}
{synopthdr}
{synoptline}

{syntab:Problem definition}
{synopt :{it:string}}Problem type, a template for the construction of
        {bf:A}, matched case-insensitively as a substring: {bf:ap} or
        {bf:tm} {hline 1} allocation (tabular matrix) problem, AP (TM);
        {bf:cmls} or {bf:rp} {hline 1} constrained-model least squares
        (regression) problem, CMLS (RP), which takes precedence; anything
        else {hline 1} general problem built from
        {bf:constraints()} and/or {bf:model()}
        (see {help clsp##methods:Methods}).{p_end}

{syntab:Right-hand side}
{synopt :{opth b:(strings:string)}}Right-hand side {bf:b} = ({bf:b}_C,
        {bf:b}_M) of {bf:A}{bf:z} = {bf:b}, a {help varname:{it:varname}}
        or the name of an existing matrix, with as many rows as {bf:A}. For
        AP (TM), it starts with the row totals and the column totals; with
        {bf:zerodiagonal}, it holds the rows of {bf:C} and {bf:M} only (the
        zeros of the diagonal rows are appended). Required.{p_end}

{syntab:Left-hand side}
{synopt :{opth c:onstraints(strings:string)}}Block {bf:C} of the
        constraint rows of {bf:A} = [{bf:C}, {bf:S} \ {bf:M}, {bf:Q}], a
        {help varlist:{it:varlist}} or the name of an existing matrix. For
        AP (TM), the rows of the totals are built automatically, a supplied
        {bf:C} is appended below them, and the known values are specified
        in {bf:model()}.{p_end}
{synopt :{opth s:lackvars(strings:string)}}Block {bf:S} of the
        coefficients of the slacks of the constraint rows, a
        {help varlist:{it:varlist}} or the name of an existing
        matrix.{p_end}
{synopt :{opth mod:el(strings:string)}}Block {bf:M} of the model rows,
        e.g. a regression design matrix or the selection of known cells, a
        {help varlist:{it:varlist}} or the name of an existing
        matrix.{p_end}
{synopt :{opth m:(#)}}Number of rows of {bf:X} ∈ ℝᵐˣᵖ in AP (TM). In
        general problems, {bf:m()} and {bf:p()} only shape
        {cmd:e(x)}.{p_end}
{synopt :{opth p:(#)}}Number of columns of {bf:X} ∈ ℝᵐˣᵖ in AP (TM).{p_end}
{synopt :{opth i:(#)}}Number of consecutive rows of {bf:X} summed by one
        row-total row in AP (TM) (default {bf:1}).{p_end}
{synopt :{opth j:(#)}}Number of consecutive columns of {bf:X} summed by
        one column-total row in AP (TM) (default {bf:1}).{p_end}
{synopt :{opt zerod:iagonal}}Add the soft model rows {it:x}ₖₖ = 0 for the
        diagonal of {bf:X} in AP (TM). For exact zeros, use equal bounds,
        e.g. {bf:lowerbound()} and {bf:upperbound()} of {bf:0} on the
        diagonal cells.{p_end}

{syntab:Prior information}
{synopt :{opth lower:bound(numlist)}}Lower bounds on {bf:x}: a single value
        for all variables or one value per element of {bf:x} (a column
        shared by {bf:C} and {bf:M}; in AP (TM), a cell of {bf:X}, row by
        row). A missing value ({bf:.}) denotes an unbounded side. The bounds
        apply to {bf:x} only, not to the totals or the slacks (see
        {bf:slacksign}). They are enforced exactly in both steps and require
        a diagonal (0/1) {bf:Z}.{p_end}
{synopt :{opth upper:bound(numlist)}}Upper bounds on {bf:x}, specified as
        in {bf:lowerbound()}.{p_end}
{synopt :{opt slacks:ign}}Require the slacks of {bf:S} to be non-negative,
        so that {it:S}ᵢᵢ = +1 encodes a "≤" row and {it:S}ᵢᵢ = −1 a "≥"
        row. Such a row is free on its feasible side and a least-squares row
        on its infeasible side. The residual slacks of {bf:Q} are never
        signed.{p_end}
{synopt :{opt scale}}Equilibrate the columns of {bf:A}{bf:Z} to unit L2
        norms and solve both steps in the scaled variables (the minimum norm
        is then taken in these variables). Requires a diagonal (0/1)
        {bf:Z}.{p_end}

{syntab:Estimation (first step)}
{synopt :{opth r:(#)}}Number of iterations of the residual-sign
        refinement of Step 1 (default {bf:1}, no refinement).{p_end}
{synopt :{opth z:(name)}}Symmetric idempotent matrix (projector) {bf:Z}
        on the space of {bf:z} for the Bott-Duffin inverse. By default,
        {bf:Z} = {bf:I}, i.e. the Moore-Penrose inverse.{p_end}
{synopt :{opth rcond:(real)}}Relative cutoff on the singular values of
        {bf:A}{bf:Z}: {bf:0} {hline 1} the default
        √(max(rows, columns)·{it:ε}); {bf:-1} {hline 1} the value of
        {bf:tolerance()}; a number in (0, 1) {hline 1} the cutoff itself
        (default {bf:0}).{p_end}
{synopt :{opth tol:erance(real)}}Tolerance of the refinement (change of
        the NRMSE), of the KKT check of Step 1 and of the verification of
        Step 2, applied in the terms of each row and the size of each
        variable: {bf:-1} {hline 1} the square root of the machine epsilon;
        a number in (0, 1) {hline 1} the tolerance itself (default
        {bf:-1}).{p_end}
{synopt :{opth iter:ationlimit(#)}}Limit of the refinement iterations (the
        refinement stops once they exceed it, i.e. after at most
        {bf:iterationlimit()} + 1) and of the active-set passes in Step 1;
        {bf:0} {hline 1} {bf:50} (default {bf:0}).{p_end}

{syntab:Estimation (second step)}
{synopt :{opt nofinal}}Skip Step 2, the convex correction, and return
        {bf:z} = {bf:ẑ}.{p_end}
{synopt :{opth alpha:(real)}}Weight {it:α} ∈ [0, 1] of the Step 2
        objective: {bf:0} {hline 1} Lasso (L1); {bf:1} {hline 1} Ridge (L2);
        in between {hline 1} Elastic Net, whose effect depends on the units
        of {bf:x} (default {bf:1}). For {it:α} = 1 and {bf:Z} = {bf:I},
        {bf:z} is the minimum-norm (bounded) least-squares solution. To
        choose {it:α} by cross-validation, see {cmd:estat cvalpha}.{p_end}
{synopt :{opth solv:er(string)}}Name of the CVXPY solver of Step 2,
        e.g. {bf:clarabel}, {bf:osqp} or {bf:scs}. By default, OSQP is used
        for {it:α} = 1 and CLARABEL otherwise. A failed OSQP solve is
        retried with CLARABEL, a failed CLARABEL solve (also a named one)
        with a smaller regularization and a failed solve of a named SCS with
        scaled bounds; other named solvers are not retried.{p_end}
{synopt :{opth cvx:opt(string asis)}}Python keyword arguments for the
        CVXPY solver, e.g. {cmd:cvxopt(max_iter=1000)}. Together with
        {bf:solver()}, they are reused by the refits of
        {cmd:estat}.{p_end}

{syntab:Other}
{synopt :{opt miss:ingokay}}Keep the observations with missing values
        ({bf:.} and {bf:.a}{hline 1}{bf:.z}) in the variables of
        {bf:b()}, {bf:constraints()}, {bf:slackvars()} and {bf:model()} and
        pass these values to {bf:pyclsp} as {cmd:numpy.nan}. {bf:pyclsp}
        requires finite {bf:C}, {bf:S}, {bf:M} and {bf:b} and stops with an
        error if a value is missing.{p_end}
{synopt :{opth condtol:erance(real)}}Relative singular-value cutoff of the
        condition numbers {cmd:e(kappaC)}, {cmd:e(kappaB)} and
        {cmd:e(kappaA)} (default {bf:1e-14}; a missing value also gives
        {bf:1e-14}). It is independent of {bf:rcond()} and is reused by the
        refits of {cmd:estat}.{p_end}

{synoptline}
{p2colreset}{...}
{p 4 6 2}
{help varname} and {help varlist} in {bf:b({help strings:{it:string}})},
{bf:constraints({help strings:{it:string}})},
{bf:slackvars({help strings:{it:string}})} and
{bf:model({help strings:{it:string}})} may not contain time-series operators
or factor variables. They are filtered by {ifin}, and observations with
missing values are excluded unless {bf:missingokay} is specified; see
{help tsvarlist} and {help fvvarlist}.{p_end}
{p 4 6 2}
{opt by}, {opt collect}, {opt fp}, {opt rolling}, {opt statsby} and {cmd:xi}
are allowed; see {help prefix}.{p_end}
{marker weight}{...}
{p 4 6 2}
{cmd:weight}s are not allowed; see {help weight}.
{p_end}
{p 4 6 2}
See {ul:{bf:Postestimation}} for features available after estimation.{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:clsp} implements the Convex Least Squares Programming (CLSP) estimator
(Bolotov 2025), a two-step estimator for underdetermined, ill-posed or
structurally constrained least-squares problems. The estimation follows the
CLSP 5.1 methodology and is performed by the Python module {bf:pyclsp};
{helpb clspl2} is a pure Mata implementation of the special case
{it:α} = 1.

{pstd}
{bf:In plain terms.} CLSP writes an estimation problem as one linear system
{bf:A}{bf:z} = {bf:b} and solves it in two steps. The rows of {bf:A} are
constraint rows ({bf:C}, e.g. known totals or linear restrictions on the
unknowns {bf:x}) and model rows ({bf:M}, e.g. the observations of a
regression or the known cells of a table). An inequality is written as an
equality with a slack variable ({bf:S}). The system is usually
underdetermined, inconsistent or both.

{p 8 11 2}
1. {bf:Step 1} finds the best least-squares fit: the minimum-norm
pseudoinverse solution or, with bounds on {bf:x}, a bounded least-squares
solution (bounded-variable least squares, BVLS).{p_end}
{p 8 11 2}
2. {bf:Step 2} (optional) keeps this fit and selects, among all solutions
that attain it, the one closest to the unbounded pseudoinverse estimate
{bf:ẑ}₀ ({cmd:e(zhat0)}) in a Lasso (L1), Ridge (L2) or Elastic Net sense,
subject to the bounds.{p_end}

{pstd}
The command then reports condition numbers and goodness-of-fit statistics;
{cmd:estat} adds a row-deletion correlogram of the constraint rows, t-tests
on the NRMSE and a cross-validation of {it:α} over the model rows.

{pstd}
Three properties matter most in practice:

{phang2}{c -} {bf:All rows are least-squares rows}, the constraint rows
{bf:C} included. In an inconsistent system, the fit of the {bf:C} rows is
traded off against the fit of the {bf:M} rows, although an individual row
may still be met exactly. Only the bounds on {bf:x} and the signs of the
{bf:S} slacks ({cmd:slacksign}) are enforced exactly; a hard-constraint mode
is not implemented.{p_end}
{phang2}{c -} {bf:Both steps work with the numerical range of A}: singular
values below the relative cutoff {cmd:rcond()} are treated as zero.
{it:ρ} ({cmd:e(rho)}) measures the fit of this retained system;
{cmd:e(residual)} measures the fit of the returned estimate on the original
{bf:A}.{p_end}
{phang2}{c -} {bf:Ill-conditioning is made visible, not removed.} The
cutoff, the condition numbers and the verification of Step 2 make it
visible and controllable; the sensitivity of an ill-conditioned problem
itself remains (see {help clsp##limitations:Limitations}).{p_end}

{marker methods}{...}
{title:Methods}

{pstd}
{bf:Canonical form.} A problem is written as

{p 8 8 2}
{bf:A}{bf:z} = {bf:b},{space 4}{bf:A} = [{bf:C}, {bf:S}, {bf:0} \ {bf:M},
{bf:0}, {bf:Q}],{space 4}{bf:z} = ({bf:x}ᵀ, {bf:y}ᵀ, {bf:y}ᵣᵀ)ᵀ,{space 4}{bf:b}
= ({bf:b}_Cᵀ, {bf:b}_Mᵀ)ᵀ,{p_end}

{phang2}{c -} {bf:x} ∈ ℝⁿ are the unknowns of interest, returned in
{cmd:e(x)} (for AP (TM), the {it:m} × {it:p} matrix {bf:X} stored row by
row, {it:n} = {it:mp});{p_end}
{phang2}{c -} {bf:C} ({it:k} × {it:n}) are the constraint rows with the
right-hand side {bf:b}_C, and {bf:S} ({it:k} × {it:s}) holds the
coefficients of their slacks {bf:y} ({it:S}ᵢᵢ = +1 for a "≤" row,
{it:S}ᵢᵢ = −1 for a "≥" row);{p_end}
{phang2}{c -} {bf:M} ({it:l} × {it:n}) are the model rows with the
right-hand side {bf:b}_M, and {bf:Q} ({it:l} × {it:l}) holds the
coefficients of the residual slacks {bf:y}ᵣ (it has no columns unless
{cmd:r()} > 1);{p_end}
{phang2}{c -} {bf:Z} is a projector on the space of {bf:z}: {bf:Z} = {bf:I}
gives the Moore-Penrose inverse, any other {bf:Z} the Bott-Duffin inverse,
which restricts the estimate to the range of {bf:Z};{p_end}
{phang2}{c -} the slacks ({bf:y}, {bf:y}ᵣ) are returned together in
{cmd:e(y)}.{p_end}

{pstd}
{bf:Problem types.} The argument {it:string} selects how {bf:A} and {bf:b}
are built:

{phang2}{c -} {bf:General problem} (any other string): {bf:A} is assembled
from {cmd:constraints()}, {cmd:slackvars()} and {cmd:model()}, at least one
of {bf:C} and {bf:M}; a missing block is a zero block of conformable size.
{bf:b} is {bf:b}_C followed by {bf:b}_M.{p_end}
{phang2}{c -} {bf:AP (TM)} ({bf:ap} or {bf:tm}): the unknowns are the cells
of {bf:X} ∈ ℝᵐˣᵖ. The constraint rows are built from {cmd:m()}, {cmd:p()},
{cmd:i()} and {cmd:j()}: {it:m}/{it:i} row-total rows (each summing {it:i}
consecutive rows of {bf:X}) and {it:p}/{it:j} column-total rows (each
summing {it:j} consecutive columns), so that {it:m} must be divisible by
{it:i} and {it:p} by {it:j}. For {it:i} = {it:j} = 1, {bf:C} = [{bf:I}ₘ ⊗
{bf:1}ₚᵀ \ {bf:1}ₘᵀ ⊗ {bf:I}ₚ]. {bf:b} starts with these totals; a supplied
{bf:C} is appended below them, and {bf:M} holds the model rows, e.g. the
selection of known cells. {cmd:zerodiagonal} appends the model rows
{it:x}ₖₖ = 0 and their zeros.{p_end}
{phang2}{c -} {bf:CMLS (RP)} ({bf:cmls} or {bf:rp}): as a general problem,
but both {bf:C} and {bf:M} are required, e.g. {bf:M} = a regression design
matrix with {bf:b}_M = {bf:y} and {bf:C} = linear restrictions on the
coefficients.{p_end}

{pstd}
{bf:Notation.} {bf:A}ₖ is {bf:A}{bf:Z} with the singular values
{it:σ} ≤ {it:c}·{it:σ}ₘₐₓ set to zero, where {it:c} is the cutoff of
{cmd:rcond()}; its rank is {cmd:e(rank)}. {bf:ẑ}₀ = {bf:A}ₖ⁺{bf:b} is the
unbounded Step 1 estimate ({cmd:e(zhat0)}), {bf:ẑ} the Step 1 estimate
({cmd:e(zhat)}), {bf:w}* = {bf:A}ₖ{bf:ẑ} the fitted vector targeted by
Step 2 (not stored), {it:ρ} = ‖{bf:b} − {bf:w}*‖₂ ({cmd:e(rho)}) and
{it:α} the weight of Step 2 ({cmd:e(alpha)}).

{pstd}
{bf:Step 1: pseudoinverse estimate.} Step 1 computes
{bf:ẑ}₀ = {bf:A}ₖ⁺{bf:b}, the minimum-norm least-squares solution of
{bf:A}ₖ{bf:z} = {bf:b}. It is the Moore-Penrose solution of
{bf:A}{bf:z} = {bf:b} when {bf:Z} = {bf:I} and no singular value is
discarded. The same {bf:A}ₖ is used throughout: in Step 1, in the bounded
problem and its KKT check, in {bf:w}* and {it:ρ} and in the constraint of
Step 2.

{phang2}{c -} {bf:Exact zero rows.} A row of {bf:A}{bf:Z} whose
coefficients are all exactly 0 is left out of {bf:A}ₖ: with {it:b}ᵢ = 0, it
changes nothing, and with {it:b}ᵢ ≠ 0 (an inconsistent zero row), it only
adds {it:b}ᵢ² to {it:ρ}² and to {cmd:e(residual)}². It does not count in
the default cutoff, and {cmd:e(sv_discarded)}, which holds
min({it:m}, {it:n}) − {cmd:e(rank)} values ({it:m} × {it:n} the shape of
{bf:A}{bf:Z}), shows a zero for it only while the rows kept are fewer than
the columns.{p_end}
{phang2}{c -} {bf:Iterative refinement.} {bf:ẑ}₀ and the least-squares
solutions on the free columns of the bounded problem (see below) are
refined once: the residual of every row of {bf:A}ₖ is solved again with the
same pseudoinverse, and the correction is kept if no row's residual grows
by more than its rounding. The singular value decomposition mixes the rows
at the rounding level of the largest ones; the correction solves the
residual of each row in its own scale and lies in the range of the
pseudoinverse, so that {bf:ẑ}₀ stays the minimum-norm solution.{p_end}
{phang2}{c -} {bf:Cutoff.} The default {cmd:rcond(0)} is
√(max({it:m}, {it:n})·{it:ε}) with the machine epsilon {it:ε}, {it:m} the
rows of {bf:A} that are not exactly zero and {it:n} its columns; it grows
with the number of rows of {bf:A}. {cmd:rcond(-1)} uses {cmd:tolerance()},
and a number in (0, 1) is used as given.{p_end}
{phang2}{c -} {bf:A discarded singular value is an exact zero.} With
{bf:A} = diag(1, 10⁻⁹) and {bf:b} = (1, 2)ᵀ, the default cutoff gives
{bf:x} = (1, 0)ᵀ and {it:ρ} = 2, although (1, 2·10⁹)ᵀ fits {bf:b}
exactly.{p_end}
{phang2}{c -} {bf:Bott-Duffin.} For {bf:Z} ≠ {bf:I}, {bf:ẑ}₀ equals
({bf:Z}{bf:A}ᵀ{bf:A}{bf:Z})⁺{bf:Z}{bf:A}ᵀ{bf:b} with the cutoff squared on
its eigenvalues, but is computed without squaring the condition number of
{bf:A}{bf:Z}.{p_end}

{pstd}
{bf:Bounds and signed slacks.} With a finite bound in {cmd:lowerbound()}
or {cmd:upperbound()}, or with {cmd:slacksign} and slack columns in {bf:S},
Step 1 solves

{p 8 8 2}
{bf:ẑ} ∈ argmin ‖{bf:b} − {bf:A}ₖ{bf:z}‖₂{space 3}subject
to{space 3}{bf:l} ≤ {bf:z} ≤ {bf:u}{p_end}

{pstd}
by BVLS, the Lawson-Hanson active-set method in the bounded form of Stark
and Parker. Its iterates are always feasible, so that {bf:ẑ} satisfies the
bounds exactly; without bounds, {bf:ẑ} = {bf:ẑ}₀.

{phang2}{c -} {bf:Outcome.} {cmd:e(step1)} is {it:converged},
{it:bvls fallback} ({cmd:scipy.optimize.lsq_linear} with {cmd:tol=1e-15}
after a failure, with a note) or {it:not converged: <reason>} (the last
feasible point is kept, with a note). On convergence, {bf:ẑ} satisfies the
Karush-Kuhn-Tucker (KKT) conditions of every variable within its own
tolerance; the largest violation is {cmd:e(kkt_error)} (without bounds, the
unweighted largest |{bf:a}ⱼᵀ({bf:A}ₖ{bf:ẑ}₀ − {bf:b})| over the columns
{bf:a}ⱼ of {bf:A}ₖ). A repeated active set (a cycle) whose point passes the
KKT verification ends with {it:converged}.{p_end}
{phang2}{c -} {bf:Uniqueness.} The fitted vector {bf:A}ₖ{bf:ẑ} is unique;
{bf:ẑ} itself is unique only if the free columns have full column
rank.{p_end}
{phang2}{c -} {bf:Working set.} {cmd:e(n_fixed)} counts the variables in
the final working set, i.e. those the method fixed at a bound. It is not
the number of binding bounds: with {bf:C} = {bf:I}₂, {bf:b} = (2, 1)ᵀ and
bounds (0, 2), {bf:x} = (2, 1)ᵀ with no variable fixed. Count binding
bounds from {cmd:e(x)}, {cmd:e(x_lb)} and {cmd:e(x_ub)} with an explicit
tolerance.{p_end}
{phang2}{c -} {bf:Requirements.} Bounds require a diagonal (0/1) {bf:Z},
and the coordinates excluded by {bf:Z} must admit 0.{p_end}
{phang2}{c -} {bf:Tolerances.} The tolerances are componentwise, one per
variable. A variable is released from its bound when its KKT violation
exceeds the rounding level of its gradient, made up of the rounding levels
of its own rows, and a solution is accepted when every violation is at
most {cmd:tolerance()} times the terms of its own gradient (at least that
rounding level); the bound tolerance of a variable is {cmd:tolerance()}
times its size in its smallest row. A single tolerance in the scale of the
largest gradient hid the violation of a small variable next to large ones:
with {bf:C} = {bf:I}₂, {bf:b} = (1, 10¹⁵)ᵀ and 0 ≤ {it:x}₁ ≤ 2,
{bf:pyclsp} 5.0.1 returned {bf:ẑ} = (0, 10¹⁵)ᵀ with {it:ρ} = 1 as
{it:converged}. A free
variable whose clipping to its bound changes a row by more than its
rounding level is fixed at the bound, and the free problem is solved again.
Multiplying {bf:C}, {bf:M} and {bf:b} by a common factor does not change
the bounded first step. {cmd:iterationlimit()} limits the active-set
passes.{p_end}
{pmore}The tolerances are per variable, not per row: if the rows of one
variable differ in scale by more than about 10⁵, the residual of its small
rows can stay below the tolerance of its gradient, and Step 1 can stop
short of the minimizer without a note. Blocks of rows with no variable in
common are solved apart when their scales differ (see
{it:Connected blocks and row scales} below). For a consistent system,
divide the rows of {bf:C}, {bf:S}, {bf:M} and {bf:b} by their
norms.{p_end}

{pstd}
{bf:Residual-sign refinement (r() > 1).} If {cmd:r()} > 1 and the problem
has model rows, Step 1 is repeated with {bf:Q} = diag(−sign({bf:e})), where
{bf:e} = {bf:b}_M − {bf:M}{bf:x}, which moves the misfit of the model rows
into {bf:y}ᵣ.

{phang2}{c -} {bf:Effect.} It acts only if {bf:e} ≠ {bf:0}. For
{bf:Z} = {bf:I}, the constraint rows can then be met exactly, at the cost
of a Ridge-type compromise in {bf:x} instead of the least-squares fit of
{bf:M}.{p_end}
{phang2}{c -} {bf:Statistics.} {cmd:e(nrmse)} and {cmd:e(residual)} refer
to the augmented system and may be close to 0; {cmd:e(nrmse_partial)} and
{cmd:e(r2_partial)} still measure {bf:b}_M − {bf:M}{bf:x}.{p_end}
{phang2}{c -} {bf:Stopping.} Entries of {bf:e} with |{it:e}ᵢ| ≤
{cmd:tolerance()}·(|{bf:b}_M| + |{bf:M}|·|{bf:x}|)ᵢ, in the terms of their
own row, count as exact zeros. The iteration stops when the NRMSE changes
by less than {cmd:tolerance()}, after {cmd:r()} iterations or once the
iterations exceed {cmd:iterationlimit()}; {cmd:e(r)} reports the iterations
performed.{p_end}

{pstd}
{bf:Step 2: convex correction.} Unless {cmd:nofinal} is specified, Step 2
computes

{p 8 8 2}
{bf:z}* = argmin (1 − {it:α})‖{bf:z} − {bf:ẑ}₀‖₁ + {it:α}‖{bf:z} −
{bf:ẑ}₀‖₂²{space 3}subject to{space 3}{bf:A}ₖ{bf:z} = {bf:w}*,
{bf:l} ≤ {bf:z} ≤ {bf:u}.{p_end}

{pstd}
{bf:w}* is unique, and the program is always feasible, since {bf:ẑ}
satisfies its constraints. Step 2 thus keeps the fit of Step 1 and only
selects among the equally well-fitting solutions.

{pstd}
{bf:ρ and residual.} {it:ρ} ({cmd:e(rho)}) is the smallest residual norm
of the retained system {bf:A}ₖ under the bounds. {cmd:e(residual)} =
‖{bf:b} − {bf:A}{bf:z}‖₂ uses the original {bf:A}; it equals {it:ρ} (up
to solver accuracy) unless singular values were discarded. Both norms,
like {cmd:e(eq_error)}, the NRMSE, the partial R² and the sensitivity bands,
are computed without overflow or underflow. Two consequences follow:

{phang2}{c -} a fit can be {it:optimal} with {it:ρ} > 0, in an
inconsistent system or when {cmd:rcond()} discarded a direction needed for
an exact solution;{p_end}
{phang2}{c -} {it:ρ} = 0 means feasibility within the numerical rank, not
that {bf:A}{bf:z} = {bf:b} holds exactly. With {bf:C} = diag(1, 10⁻⁹),
{bf:b} = (1, 0)ᵀ and 1 ≤ {it:x}₂ ≤ 2, the default cutoff discards 10⁻⁹,
and the fit is {it:optimal} with {bf:x} = (1, 1)ᵀ, {it:ρ} = 0 and
{cmd:e(residual)} = 10⁻⁹.{p_end}

{pstd}
Properties of the program:

{phang2}{c -} for {it:α} > 0, {bf:z}* is unique; for {it:α} = 0 (Lasso),
several minimizers with the same L1 distance may exist, and the solver
returns one of them, which can differ between versions, solvers and
platforms ({it:ρ} and the L1 distance do not);{p_end}
{phang2}{c -} the residual ‖{bf:b} − {bf:A}ₖ{bf:z}*‖₂ = {it:ρ} is the same
for every {it:α};{p_end}
{phang2}{c -} for {it:α} = 1 and {bf:Z} = {bf:I}, {bf:z}* is the
minimum-norm (bounded) least-squares solution;{p_end}
{phang2}{c -} for 0 < {it:α} < 1, the L1 term grows linearly with the
magnitude of the values of {bf:z} and the squared L2 term quadratically, so
that the effect of a given {it:α} depends on the units of {bf:x};
{it:α} = 0 and {it:α} = 1 do not;{p_end}
{phang2}{c -} without active bounds or signed slacks and with a diagonal
{bf:Z}, {bf:ẑ} already solves the program, so that {bf:z}* = {bf:ẑ} for
every {it:α}.{p_end}

{pstd}
{bf:Default α.} {cmd:alpha()} defaults to 1 (Ridge): {bf:z}* is then
unique and, for {bf:Z} = {bf:I}, the minimum-norm (bounded) least-squares
solution, which needs no tuning. {it:α} can be chosen by cross-validation
with {cmd:estat cvalpha}.

{pstd}
{bf:Solvers and verification.} Step 2 returns the anchor {bf:ẑ}₀ without a
solver if it is already feasible; otherwise, a CVXPY solver is run, and its
solution is verified, polished and replaced by {bf:ẑ} (with a note) if it
fails. Every tolerance of a row or a variable is componentwise: a row is
held to its own terms (|{bf:A}ₖ|·|{bf:z}| + |{bf:w}*|)ᵢ and a variable to
its own size, each with an absolute floor equal to the rounding error of the
quantity computed (for a row, the rounding of its own unknowns and of a
truncated {bf:A}ₖ), so that a small row or variable is checked in its own
scale next to large ones. Two checks of the whole point use the scale
{it:s}ᵤ = ‖{bf:ẑ}‖∞ of the unknowns: the error in the units of {bf:z},
‖{bf:A}ₖ⁺({bf:A}ₖ{bf:z} − {bf:w}*)‖₂, and the objective.

{phang2}{c -} {bf:Feasible anchor.} If every component of {bf:ẑ}₀ lies
within {cmd:tolerance()} times its own size of its bounds, and the clipped
anchor meets every row of {bf:A}ₖ{bf:z} = {bf:w}* within
({cmd:tolerance()} + 30{it:ε}) times its terms (plus its floor) and has an
error in the units of {bf:z} of at most {cmd:tolerance()}·{it:s}ᵤ, it is
returned; {cmd:e(final_status)} is {it:optimal} and {cmd:e(solver)}
{it:none (anchor feasible)}. The check of each row matters next to large
rows: for {it:x} + {it:y} = 0, {it:y} + {it:z} = 1, {it:t} = 10⁸ and
{it:x} ≥ 0, the clipped anchor (0, 1/3, 2/3, 10⁸)ᵀ misses the first row by
100%, but by only 1/3 normwise, while {bf:ẑ} = (0, 0, 1, 10⁸)ᵀ is exact and
is returned for every {it:α}. If the anchor is not feasible and the system
has no rows or no columns, the clipped anchor is the exact minimizer and is
returned with {it:none (no equality rows)}.{p_end}
{phang2}{c -} {bf:Solver.} By default, OSQP is used for {it:α} = 1 (with
{cmd:eps_abs} = {cmd:eps_rel} = 10⁻¹⁰ and {cmd:max_iter} = 100000 unless
given in {cmd:cvxopt()}) and CLARABEL otherwise. If the default OSQP fails,
returns {it:optimal_inaccurate} or fails the verification, the program is
solved once more by CLARABEL. If CLARABEL (the default, this retry or
{cmd:solver(clarabel)}) fails in the same way, it is run once more with
{cmd:static_regularization_constant} = 10⁻¹² instead of its default 10⁻⁸,
unless this option is given in {cmd:cvxopt()}: the smaller regularization
perturbs the rows less. A named SCS is retried once with its bounds scaled
(see below); other named solvers are not retried. If the retries fail, a
verified {it:optimal_inaccurate} solution of an earlier try is kept.
{cmd:e(solver)} reports the solver actually used and {cmd:e(retry)} the
reasons of the retries, separated by "; ".{p_end}
{phang2}{c -} {bf:Scaling of the program.} The program is solved in the
correction from the bounded Step 1 fit {bf:ẑ}, which meets every row, with
every equality row divided by its own terms at {bf:ẑ} and every bound
scaled to the size of its variable (except for OSQP and the first try of
SCS), so that the absolute tolerances of the solver apply to every row and
bound in its own scale; for 0 < {it:α} < 1, the objective is divided by the
sum of its weights. Bounds that no minimizer can reach are not passed to
the solver; the verification checks all bounds.{p_end}
{phang2}{c -} {bf:Variables held by their rows.} If the target of a row
lies, within the rounding of its terms, at the smallest (or largest) value
that the row can take over the bounds, every variable of the row must lie
at the bound that attains it, e.g. every cell of a zero total with
{bf:x} ≥ 0. The solver leaves such variables at its own resolution, near
the bound but not on it, and the clipped point can miss the row; a value
within √{cmd:tolerance()} times the variable's own size of that bound is
set to it.{p_end}
{phang2}{c -} {bf:Verification.} Each variable may cross its bounds by at
most √{cmd:tolerance()} times its own size (the point is then clipped),
every row must satisfy |{bf:A}ₖ{bf:z} − {bf:w}*|ᵢ ≤
√{cmd:tolerance()}·(|{bf:A}ₖ|·|{bf:z}| + |{bf:w}*|)ᵢ plus its floor, the
error in the units of {bf:z} must not exceed
{cmd:e(tol_v)} = √{cmd:tolerance()}·{it:s}ᵤ (hidden), and the objective must
not exceed that of {bf:ẑ}, which is feasible for the program.
‖{bf:A}ₖ{bf:z} − {bf:w}*‖₂ is not compared with a tolerance in the scale of
the largest rows, which does not see a small row missed by 100%. The checks
of the rows and of the units of {bf:z} are applied once more to the
returned {bf:z} on every path, so that {cmd:e(final_status)} is never
{it:optimal} with a row unmet in these terms. A rejected solution gives
{bf:z} = {bf:ẑ}, which meets every row, and {cmd:e(final_status)} =
{it:fallback: <reason>}. {cmd:e(bound_error)} and {cmd:e(eq_error)} report
the achieved errors.{p_end}
{phang2}{c -} {bf:Polish (α = 1).} A verified solution is polished on its
active set: the variables within √{cmd:tolerance()} times their own size of
a bound are fixed there, and the others are projected exactly. The polished
point is accepted only if every row is met within {cmd:tolerance()} times
its terms (plus its floor), every bound within {cmd:tolerance()} times the
size of its variable, the KKT sign conditions hold and the objective is not
larger than that of the solver solution. A point that misses a row has the
variables that it fixed in its unmet rows released and is projected once
more, until an active set repeats; the active set is then detected with
tighter thresholds. In {bf:pyclsp} 5.0.1, a 2 × 2 table with row totals
(10⁸ + 1, 10⁷), column totals (1, 1.1·10⁸) and {bf:x} ≥ 0 was returned
with the column total 1 fitted as 0.{p_end}
{phang2}{c -} {bf:Exact polish.} With a diagonal {bf:Z}, a verified
solution (for {it:α} = 1, after the polish above) is replaced by the exact
minimizer of the Step 2 program, found by a primal active-set method
started from it, whose tolerances are those of each row, variable and
optimality condition. The polished point is kept only if it meets every row
in its own terms, passes the check in the units of {bf:z} and has an
objective not larger than that of the solver solution; otherwise, the solver
solution is kept without a note. An interior-point solver meets the optimality
conditions only relative to its largest terms: {it:x} + {it:y} = 3 with
0 ≤ {it:x} ≤ 2, {it:y} ≥ 0, next to an independent block with the total
2·10⁸, was returned at {it:α} = 0.35 as ({it:x}, {it:y}) = (0.83, 2.17)
instead of (1.5, 1.5).{p_end}
{phang2}{c -} {bf:Polish status.} {cmd:e(polish)} is {it:True} if a polished
point was accepted, {it:False} otherwise (also for a feasible anchor, which
is already exact) and {it:None} if Step 2 is skipped. {it:True} means that
the point passed the checks of every row in its own terms; it does not
guarantee that every small row is met in a connected block whose rows
differ in scale by more than 10¹² (see below).{p_end}
{phang2}{c -} {bf:Inaccurate solutions.} An {it:optimal_inaccurate}
solution is verified like any other. The verification establishes
approximate feasibility, not optimality of the Step 2 objective; optimality
is established by the polishes.{p_end}

{pstd}
{bf:Connected blocks and row scales.} The rows of {bf:A}{bf:Z} form
connected blocks: two rows belong to one block if a chain of exact nonzero
coefficients joins them (e.g. the totals of one table; two tables with no
cell in common are two blocks). The blocks share no unknown, but a joint
computation mixes them at the rounding level of the largest ones: with
{bf:C} = {bf:I}₂, {bf:b} = (1, 10¹⁵)ᵀ and 0 ≤ {it:x}₁ ≤ 2, Step 1 returned
{it:ẑ}₁ = 0 instead of 1 ({it:ρ} = 1 instead of 0).

{phang2}{c -} {bf:Split.} With {cmd:r()} = 1 (or without model rows) and a
diagonal {bf:Z}, if the scales of the blocks (the largest row term of each)
differ by more than 10⁶, each block is solved as a model of its own: Step 1
and Step 2, with all their tolerances at its own scales, but with the
singular-value cutoff of the whole model, so that the split changes the
computation, not the estimator. Otherwise, the model is solved
whole.{p_end}
{phang2}{c -} {bf:Assembly.} {cmd:e(zhat0)}, {cmd:e(zhat)}, {cmd:e(z)} and
{cmd:e(n_fixed)} are assembled from the blocks, {cmd:e(rank)} adds up,
{it:ρ} = √(∑{it:ρ}ₖ² + ∑{it:b}ᵢ²) ({it:b}ᵢ of the zero rows), and the
statuses are combined: {cmd:e(step1)} is the first one other than
{it:converged}, {cmd:e(final_status)} the first fallback (else
{it:optimal_inaccurate} if a block has it), {cmd:e(solver)} the solvers
that ran, joined by ", ", {cmd:e(retry)} the retries, {cmd:e(polish)}
{it:True} if every block that ran a solver was polished, and
{cmd:e(tol_v)} and {cmd:e(kkt_error)} the largest. An unknown in no row
takes its anchor 0 clipped to its bounds.{p_end}
{phang2}{c -} {bf:Supported range.} Within a connected block, a row is met
to its own terms only while the row scales
(|{bf:A}|·|{bf:ẑ}| + |{bf:b}|)ᵢ of its block differ by at most 10¹² (rows
whose terms are rounding noise do not count). Beyond that, a note says that
the small rows may be inaccurate, also if {cmd:e(final_status)} is
{it:optimal} and {cmd:e(polish)} {it:True}. In external tests, the first
failures appeared at about 5·10¹⁴.{p_end}

{pstd}
{bf:Choosing α by cross-validation.} {cmd:estat cvalpha} splits the model
rows at random into {it:K} folds; the constraint rows are never held out.
For every candidate {it:α}, the model is refitted without each fold, and
the root mean squared prediction error (RMSE) of the held-out {bf:b}_M is
averaged over the folds. The largest valid {it:α} ({it:α} = 1 if it is a
candidate) is selected if its mean RMSE lies within
{cmd:tolerance()}·max({it:m}, rms({bf:b}_M)) of the smallest mean RMSE
{it:m}; otherwise, the {it:α} with the smallest mean RMSE is selected, so
that between other values of {it:α} whose mean RMSEs agree up to rounding
the choice depends on rounding.

{phang2}{c -} {bf:Uninformative comparison.} {it:α} can change the
estimate only with active bounds or signed slacks. Without model rows, with
fewer model rows than folds, with {cmd:nofinal} or without active bounds or
signed slacks under a diagonal {bf:Z}, no refit is made, and
{cmd:r(informative)} is {it:False} with {cmd:r(best)} = 1.{p_end}
{phang2}{c -} {bf:Failed fold fits.} A failed fold fit is retried once
with CLARABEL; an {it:α} with a failed fold is excluded from the selection
(column {bf:valid} of {cmd:r(cv)}).{p_end}
{phang2}{c -} {bf:Meaning of the scores.} They are prediction diagnostics
under random folds, which do not suit time-dependent data, and constraint
rows computed from the observed {bf:b}_M leak the held-out outcomes into
the fit.{p_end}

{pstd}
{bf:Diagnostics.} All diagnostics are heuristic: none of them has a
demonstrated statistical coverage or significance level.

{phang2}{c -} {bf:Condition numbers.} {cmd:e(kappaC)} = {it:κ}([{bf:C},
{bf:S}, {bf:0}]), {cmd:e(kappaB)} = {it:κ}({bf:A}[{bf:C}, {bf:S},
{bf:0}]⁺) and {cmd:e(kappaA)} = {it:κ}({bf:A}), with {it:κ} =
{it:σ}ₘₐₓ/{it:σ}ₘᵢₙ over the singular values
{it:σ} > {cmd:condtolerance()}·{it:σ}ₘₐₓ. They are computed from {bf:A}
itself and do not depend on {cmd:rcond()}.{p_end}
{phang2}{c -} {bf:RMSA.} The root mean square alignment of the {it:k}
constraint rows {bf:c}ᵢ, RMSA = √(2/({it:k}({it:k} − 1))·∑ᵢ<ⱼ
cos²({bf:c}ᵢ, {bf:c}ⱼ)), lies in [0, 1]; values close to 1 indicate
near-collinear rows. {cmd:estat corr} deletes each constraint row in turn,
refits the model and reports RMSAᵢ =
√(1/({it:k} − 1)·∑ⱼ≠ᵢ cos²({bf:c}ᵢ, {bf:c}ⱼ)) with the changes of the
condition numbers, of the NRMSE and of the norms of {bf:ẑ}, {bf:z} and
{bf:x}.{p_end}
{phang2}{c -} {bf:Goodness of fit.} NRMSE = ‖{bf:b} − {bf:A}{bf:z}‖₂ /
(√{it:N}·sd({bf:b})), where {it:N} is the number of rows of {bf:A} and
sd(·) the population standard deviation; the partial NRMSE and the partial
R² use the model rows only.{p_end}
{phang2}{c -} {bf:t-tests.} {cmd:estat ttest} compares the observed NRMSE
with the mean of a sample of NRMSE values, obtained by resampling the
fitted residuals (bootstrap, the default; the null mean is then close to
the observed value by construction) or by refitting with a right-hand side
of pure noise ({cmd:simulate}, Monte Carlo). The denominator of {it:t},
sd/√{it:B} with {it:B} = {cmd:samplesize()}, shrinks as {it:B} grows, so
that any nonzero difference becomes significant with enough draws; the
p-values are descriptive.{p_end}
{phang2}{c -} {bf:Sensitivity bands.} {bf:z} ∓ |{bf:z}|·{it:κ}({bf:A})·
‖{bf:b} − {bf:A}{bf:z}‖₂/‖{bf:b}‖₂ and the corresponding parts for {bf:x}
and {bf:y} ({cmd:e(z_lower)}, ..., {cmd:e(y_upper)}) are
condition-weighted heuristics without statistical coverage.{p_end}

{marker postestimation}{...}
{title:Postestimation}

{pstd}
The refits of {cmd:estat corr}, {cmd:estat ttest, simulate} and
{cmd:estat cvalpha} use the settings of the fit, {cmd:condtolerance()},
{cmd:solver()} and {cmd:cvxopt()} included. Options in {cmd:cvxopt()} that
the solver of a refit rejects (e.g. an unknown name) are dropped there, and
options given without {cmd:solver()} are reused only at an {it:α} with the
same default solver (OSQP for {it:α} = 1, CLARABEL otherwise).

{pstd}
Row-deletion correlogram: the total RMSA of the constraint rows and the
effect of deleting each of them:
{break}
{cmdab:. clsp estat corr}
[{cmd:,} {it:options}]

{synoptset 35 tabbed}{...}
{synopthdr}
{synoptline}

{synopt :{opt reset:}}Recompute the diagnostics instead of replaying the
        stored results.{p_end}
{synopt :{opth thresh:old(real)}}If positive, limit the output to the
        constraint rows with {bf:e(rmsa_i)} ≥
        {bf:threshold({help real:{it:real}})}.{p_end}
{synopt :{opt bar}}Display a vertical bar chart of {bf:e(rmsa_i)} or of the
        stored result named in {bf:matrix({help strings:{it:string}})}. For
        a matrix, a panel of bar charts is produced, with the number of
        columns set by {bf:ncols({help #:{it:#}})}. Mutually exclusive with
        {bf:hbar}.{p_end}
{synopt :{opt hbar}}Display a horizontal bar chart, as {bf:bar}. Mutually
        exclusive with {bf:bar}.{p_end}
{synopt :{opth mat:rix(string)}}Stored result in e() to graph (default
        {bf:rmsa_i}). Requires {bf:bar} or {bf:hbar}.{p_end}
{synopt :{opth ncol:s(#)}}Number of columns of the graph panel for a
        matrix (default {bf:1}). Requires {bf:bar} or {bf:hbar}.{p_end}

{synoptline}
{p2colreset}{...}

{pstd}
Bootstrap or Monte Carlo t-test for the mean of the NRMSE:
{break}
{cmdab:. clsp estat ttest}
[{cmd:,} {it:options}]

{synoptset 35 tabbed}{...}
{synopthdr}
{synoptline}

{synopt :{opt reset:}}Draw a new sample instead of replaying the stored
        results.{p_end}
{synopt :{opth sample:size(#)}}Size of the sample of NRMSE values under
        H₀ (default {bf:50}).{p_end}
{synopt :{opth seed:(#)}}Random seed (default {cmd:e(seed)}, initially
        {bf:123456789}).{p_end}
{synopt :{opth dist:ribution(string)}}Distribution of the simulated
        {bf:b}: {bf:normal} (standard), {bf:uniform} (on [−1, 1)) or
        {bf:laplace} (scale 1) (default {bf:normal}). Used with
        {bf:simulate}.{p_end}
{synopt :{opt part:ial}}Test the partial NRMSE: in the simulation, the
        entries of {bf:b}_C are kept and those of {bf:b}_M are
        simulated.{p_end}
{synopt :{opt sim:ulate}}Monte Carlo test: refit the model with simulated
        right-hand sides {bf:b}. Otherwise, the fitted residuals are
        resampled (bootstrap) without re-estimation.{p_end}
{synopt:{opth l:evel(#)}}Confidence level (default {bf:95}).{p_end}

{synoptline}
{p2colreset}{...}

{pstd}
The results of the test are those of {helpb ttesti} and are stored in
{cmd:r()}.

{pstd}
Choice of {it:α} by {it:K}-fold cross-validation over the model rows:
{break}
{cmdab:. clsp estat cvalpha}
[{cmd:,} {it:options}]

{synoptset 35 tabbed}{...}
{synopthdr}
{synoptline}

{synopt :{opth alphas:(numlist)}}Candidate values of {it:α} in [{bf:0},
        {bf:1}] (default {bf:0 0.25 0.5 0.75 1}).{p_end}
{synopt :{opth folds:(#)}}Number of folds, at least {bf:2} (default
        {bf:5}).{p_end}
{synopt :{opth seed:(#)}}Random seed (default {cmd:e(seed)}).{p_end}
{synopt :{opt refit}}Refit the model with the best {it:α} if the result is
        informative; otherwise, the model is left unchanged.{p_end}

{synoptline}
{p2colreset}{...}

{pstd}
The rows of {bf:M} are split at random into folds; the rows of {bf:C} are
never held out. For each fold and candidate, the model is refitted without
the held-out rows, and the root mean squared prediction error (RMSE) of
their {bf:b} is recorded. The largest valid {it:α} ({it:α} = 1 if it is a
candidate) is selected if its mean RMSE lies within the tie tolerance of
the smallest one; otherwise, the {it:α} with the smallest mean RMSE is
selected (see {help clsp##methods:Methods}).

{pstd}
The result is not informative (best {it:α} = 1) if there are no or too
few rows of {bf:M}, {bf:nofinal} is specified, no bounds or slack signs are
active under a diagonal {bf:Z}, all candidates give the same mean RMSE or
fewer than two candidates are valid. The results are stored in
{cmd:r(cv)} (columns {bf:alpha}, {bf:cv_rmse_mean}, {bf:cv_rmse_sd} and
{bf:valid}), {cmd:r(best)}, {cmd:r(informative)} and {cmd:r(reason)}.

{marker remarks}{...}
{title:Remarks}

{pstd}
{cmd:clsp} requires a Python 3 installation (Python 3.11 or later) set with
{cmd:python set exec}; see {helpb python}. A pure Stata alternative, which
solves Step 2 for {it:α} = 1 without a convex-programming solver, is
{helpb clspl2}.

{pstd}
For reproducibility across platforms, all CLSP implementations compute the
condition numbers from the singular values above the relative cutoff
{cmd:condtolerance()}·{it:σ}ₘₐₓ.

{pstd}
The same estimator is available in Python
({browse "https://pypi.org/project/pyclsp/":pyclsp}), R
({browse "https://cran.r-project.org/package=rclsp":rclsp}), Julia
({browse "https://github.com/econcz/CLSP.jl":CLSP.jl}, a port of rclsp) and
MATLAB ({browse "https://github.com/econcz/mclsp":mclsp}, which needs the
Optimization Toolbox only for {it:α} < 1). The MATLAB package is also on
{browse "https://www.mathworks.com/matlabcentral/fileexchange/185403-mclsp":MATLAB Central File Exchange}
and, as {cmd:matlab-mclsp}, in the conda channel {cmd:ilyabolotov}. Like this
command, the Julia and MATLAB ports follow the CLSP 5.1 methodology; their
READMEs contain similar examples with their output (examples with random data
differ by the random-number generator).

{marker examples}{...}
{title:Examples}

        * AP (TM), based on a symmetric input-output table, with 10% of
        * known values measured with noise
        {cmd:. clear}
        {cmd:. local seed = 123456789}
        {cmd:. set   seed  `seed'}

        * sample (dataset)
        {cmd:. local m      = 20}
        {cmd:. local p      = 20}
        {cmd:. mata: X_true =   rnormal(`m', `p',  0,  1 )}
        {cmd:. mata: X_true =       abs( X_true + X_true') / 2.0}
        {cmd:. mata: st_matrix("X_true", X_true)}
        {cmd:. mata: idx    = runiformint(trunc(0.1 * (`m' * `p')), 1, 1, }{...}
{cmd:`m' * `p')}

        * model
        {cmd:. mata: M      = I(`m' * `p')[idx,.]}
        {cmd:. mata: st_matrix("M",      M)}
        {cmd:. mata: b_row  = quadrowsum(X_true) }
        {cmd:. mata: b_col  = quadcolsum(X_true)'}
        {cmd:. mata: b_val  =        vec(X_true')[idx,.] :* }{...}
{cmd:(1 :+ 0.1 * rnormal(rows(idx), 1, 0, 1))}
        {cmd:. mata: st_matrix("rhs",    b_row\b_col\b_val)}
        {cmd:. quiet clsp ap, b(rhs) model(M) m(`m') p(`p') lowerbound(0)}
        {cmd:. quiet estat corr,  bar}
        {cmd:. estat cvalpha, folds(5) seed(`seed')}

        * results
        {cmd:. display "true X:"}
        {cmd:. matlist X_true, nohalf}
        {cmd:. display "X_hat: "}
        {cmd:. matlist e(x)}
        {cmd:. mata: ss_res = sum((st_matrix("X_true")  - }{...}
{cmd:st_matrix("e(x)"))         :^2)}
        {cmd:. mata: ss_tot = sum((st_matrix("X_true") :- }{...}
{cmd:mean(st_matrix("X_true"))) :^2)}
        {cmd:. mata: st_numscalar("r2_user", 1 - ss_res/ss_tot)}
        {cmd:. di as res %-32s "R2_user_defined:" %5.4f r2_user}
        {cmd:. estat ttest, samplesize(30) seed(`seed')}

        * CMLS (RP), based on known stationary points and curvature signs of
        * y = Dx + e, x to be estimated (x is labeled beta in regression
        * analysis); the curvature rows are inequalities (slacksign)
        {cmd:. clear}
        {cmd:. local seed = 123456789}
        {cmd:. set   seed  `seed'}

        * sample (dataset): a cubic trend f(t) = 2 - 3t + 4t^3 on an ordered
        * grid
        {cmd:. local k      = 100}
        {cmd:. local c      = 3}
        {cmd:. set obs `k'}
        {cmd:. mata: t      = rangen(-1, 1, `k')}
        {cmd:. mata: D      = J(`k', 1, 1), t, t:^2, t:^3}
        {cmd:. mata: b_true = (2 \ -3 \ 0 \ 4)}
        {cmd:. mata: st_matrix("b_true",  b_true)}
        {cmd:. mata: t_s    = (-0.5 \ 0.5)}
        {cmd:. mata: y      = D * b_true + rnormal(`k', 1, 0, 0.5)}
        {cmd:. mata: st_addvar("double", (("D" :+ strofreal(1..4)), "y"))}
        {cmd:. mata:  st_store(1::`k', 1..5, (D, y))}

        * model: f(1) = c (a row of ones), the signs of f''(t_i) (S_ii = +1
        * encodes f''(t_i) <= 0 for t_i < 0, S_ii = -1 encodes f''(t_i) >= 0
        * for t_i > 0) and f'(t_s) = 0 at the known stationary points t_s
        {cmd:. mata: st_matrix("b", `c' \ J(`k', 1, 0) \ J(2, 1, 0) \ y)}
        {cmd:. mata: C_f2   = J(`k', 2, 0), J(`k', 1, 2), 6 :* t}
        {cmd:. mata: C_f1   = J(2, 1, 0), J(2, 1, 1), 2 :* t_s, 3 :* t_s:^2}
        {cmd:. mata: st_matrix("C", J(1, 4, 1) \ C_f2 \ C_f1)}
        {cmd:. mata: st_matrix("S", J(1, `k', 0) \ diag(-sign(t)) \ J(2, }{...}
{cmd:`k', 0))}
        {cmd:. quiet clsp cmls, b(b) c(C) s(S) mod(D*) r(1) alpha(1.0) }{...}
{cmd:slacksign}

        * results
        {cmd:. display "true beta (x_M):"}
        {cmd:. matlist b_true'}
        {cmd:. display "beta hat (x_M hat):"}
        {cmd:. matlist e(x)'}
        {cmd:. display "slacks fixed at 0 (violated curvature rows): " }{...}
{cmd:e(n_fixed)}
        {cmd:. estat ttest, samplesize(30) seed(`seed') partial}

        * CMLS (RP) with an inequality restriction beta_1 + beta_2 <= 1
        * encoded in S (S_11 = +1): without slacksign, the row is absorbed by
        * the free slack e(y) < 0; with slacksign, it is free on its feasible
        * side and a least-squares row on its infeasible side
        {cmd:. clear}
        {cmd:. set seed 1}
        {cmd:. set obs 50}
        {cmd:. generate double D1 = 1}
        {cmd:. generate double D2 = rnormal()}
        {cmd:. generate double y  = 0.8*D1 + 0.6*D2 + 0.1*rnormal()}
        {cmd:. mkmat y, matrix(Y)}
        {cmd:. matrix b = (1 \ Y)}
        {cmd:. matrix C = (1, 1)}
        {cmd:. matrix S = (1)}
        {cmd:. quiet clsp cmls, b(b) c(C) s(S) mod(D1 D2)}
        {cmd:. matlist e(x)'}
        {cmd:. matlist e(y)'}
        {cmd:. quiet clsp cmls, b(b) c(C) s(S) mod(D1 D2) slacksign}
        {cmd:. matlist e(x)'}
        {cmd:. matlist e(y)'}
        {cmd:. estat ttest, samplesize(30) seed(1) simulate }{...}
{cmd:distribution(laplace) partial}

        * AP (TM) with inconsistent totals (row sums: 21, column sums: 22) and
        * x >= 0: alpha selects among equally well-fitting solutions, all of
        * which attain the smallest residual e(rho) = e(residual)
        {cmd:. clear}
        {cmd:. matrix b = (1, 10, 10, 1, 10, 11)'}
        {cmd:. quiet clsp ap, b(b) m(3) p(3) lowerbound(0) alpha(0)}
        {cmd:. display e(rho) "  " e(residual) "  " e(final_status) "  " }{...}
{cmd:e(solver)}
        {cmd:. matlist e(x)}
        {cmd:. quiet clsp ap, b(b) m(3) p(3) lowerbound(0)}
        {cmd:. display e(rho) "  " e(residual) "  " e(final_status) "  " }{...}
{cmd:e(solver)}
        {cmd:. matlist e(x)}

        * AP (TM) 3 x 3 with x >= 0: a zero diagonal as soft model rows
        * (zerodiagonal) vs. exact zeros via equal bounds on the diagonal cells
        * (a single lowerbound() value applies to all cells)
        {cmd:. matrix b = (10, 1, 1, 10, 1, 1)'}
        {cmd:. quiet clsp ap, b(b) m(3) p(3) lowerbound(0) zerodiagonal}
        {cmd:. matlist e(x)}
        {cmd:. quiet clsp ap, b(b) m(3) p(3) lowerbound(0) upperbound(0 . }{...}
{cmd:. . 0 . . . 0)}
        {cmd:. matlist e(x)}

        * AP (TM) 4 x 4 with grouped totals: sums of row pairs (i = 2) and of
        * column pairs (j = 2)
        {cmd:. matrix b = (10, 20, 12, 20)'}
        {cmd:. quiet clsp ap, b(b) m(4) p(4) i(2) j(2)}
        {cmd:. matlist e(x)}

        * Linear regression with the 4th coefficient excluded by a diagonal
        * Z (a general problem without C rows): the other coefficients equal
        * OLS without the 4th regressor
        {cmd:. clear}
        {cmd:. set seed 3}
        {cmd:. set obs 30}
        {cmd:. mata: st_addvar("double", "D" :+ strofreal(1..4))}
        {cmd:. mata: st_store(., ., (J(30, 1, 1), rnormal(30, 3, 0, 1)))}
        {cmd:. generate double y = D1 + 0.5*D2 - 0.5*D3 + 0.2*rnormal()}
        {cmd:. mkmat y, matrix(b)}
        {cmd:. matrix Z = diag((1, 1, 1, 0))}
        {cmd:. quiet clsp general, b(b) mod(D*) z(Z)}
        {cmd:. matlist e(x)'}
        {cmd:. display e(rank)}
        {cmd:. regress y D2 D3}

        * General problem: the constraint row x_1 + x_2 = 1 conflicts with the
        * model rows x_1 = 1 and x_2 = 2; with r() > 1, the residual slacks Q
        * absorb the misfit of the model rows, and the constraint row is met
        {cmd:. clear}
        {cmd:. matrix C = (1, 1)}
        {cmd:. matrix M = I(2)}
        {cmd:. matrix b = (1 \ 1 \ 2)}
        {cmd:. quiet clsp general, b(b) c(C) model(M)}
        {cmd:. matlist e(x)'}
        {cmd:. quiet clsp general, b(b) c(C) model(M) r(10)}
        {cmd:. matlist e(x)'}
        {cmd:. display "iterations: " e(r)}

        * General problem with two nearly collinear constraint rows: rcond()
        * discards the small singular value (e(rank) = 1, e(rho) > 0)
        {cmd:. matrix C = (1, 1 \ 1, 1.000001)}
        {cmd:. matrix b = (2 \ 2.001)}
        {cmd:. quiet clsp general, b(b) c(C)}
        {cmd:. matlist e(x)'}
        {cmd:. quiet clsp general, b(b) c(C) rcond(1e-4)}
        {cmd:. matlist e(x)'}
        {cmd:. display e(rank) "  " e(rho)}

        * General problem: one budget row whose columns differ in magnitude by
        * a factor of 1000; the minimum-norm solution uses almost only the
        * large column, while scale equilibrates the columns (500 each), also
        * with bounds (x_2 <= 300)
        {cmd:. matrix C = (1000, 1)}
        {cmd:. matrix b = (1000)}
        {cmd:. quiet clsp general, b(b) c(C)}
        {cmd:. matlist e(x)'}
        {cmd:. quiet clsp general, b(b) c(C) scale}
        {cmd:. matlist e(x)'}
        {cmd:. quiet clsp general, b(b) c(C) lowerbound(0) upperbound(. }{...}
{cmd:300) scale}
        {cmd:. matlist e(x)'}

        * General problem with rows of very different scales: blocks with no
        * unknown in common are solved apart (x_1 = 1 next to x_2 = 1e15 with
        * 0 <= x_1 <= 2), while a connected block whose rows differ in scale
        * by more than 1e12 gives a note
        {cmd:. matrix C = I(2)}
        {cmd:. matrix b = (1 \ 1e15)}
        {cmd:. quiet clsp general, b(b) c(C) lowerbound(0 .) upperbound(2 .)}
        {cmd:. matlist e(x)', format(%18.0g)}
        {cmd:. matrix C = (1, 1 \ 0, 1)}
        {cmd:. matrix b = (1e15 + 1 \ 1)}
        {cmd:. clsp general, b(b) c(C) lowerbound(0)}
        {cmd:. matlist e(x)', format(%18.0g)}

        * AP (TM), based on known row and column sums of X (3 x 3), X to be
        * estimated, without and with non-negativity bounds
        {cmd:. clear}
        {cmd:. matrix b = (1 \ 10 \ 10 \ 1 \ 10 \ 10)}
        {cmd:. quiet clsp ap, b(b) m(3) p(3)}
        {cmd:. matlist e(x), format(%9.4f)}
        {cmd:. quiet clsp ap, b(b) m(3) p(3) lowerbound(0)}
        {cmd:. matlist e(x), format(%9.4f)}
        {cmd:. display "fixed: " e(n_fixed) ", residual = " %8.1e e(residual)}

        * Reading the results: CMLS (RP) with non-negative coefficients and a
        * (soft) sum of 1
        {cmd:. clear}
        {cmd:. set seed 11}
        {cmd:. quiet set obs 25}
        {cmd:. quiet mata: D = rnormal(25, 3, 0, 1); y = D * (0.7 \ 0.4 \ }{...}
{cmd:-0.1) + 0.1 * rnormal(25, 1, 0, 1)}
        {cmd:. quiet mata: (void) st_addvar("double", ("d1", "d2", "d3", }{...}
{cmd:"y")); st_store(., ("d1", "d2", "d3", "y"), (D, y))}
        {cmd:. matrix C = (1, 1, 1)}
        {cmd:. mata: st_matrix("b", 1 \ st_data(., "y"))}
        {cmd:. quiet clsp cmls, b(b) c(C) mod(d1 d2 d3) lowerbound(0)}
        {cmd:. matlist (e(x)' \ e(zhat)' \ e(zhat0)'), format(%9.4f)}
        {cmd:. display "rho = " %6.4f e(rho) ", residual = " %6.4f }{...}
{cmd:e(residual) ", rank = " e(rank) ", fixed: " e(n_fixed)}
        {cmd:. display "step1: " e(step1) ", rho: " e(rho_source) ", }{...}
{cmd:final: " e(final_status) ", solver: " e(solver) ", polish: " e(polish)}
        {cmd:. display "kkt_error = " %8.1e e(kkt_error) ", bound_error = }{...}
{cmd:" %8.1e e(bound_error) ", eq_error = " %8.1e e(eq_error)}

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:clsp} stores the following in {cmd:e()}:

{synoptset 23 tabbed}{...}
{p2col 5 23 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations in {cmd:e(sample)}{p_end}
{synopt:{cmd:e(r)}}number of refinement iterations performed in Step 1{p_end}
{synopt:{cmd:e(rcond)}}relative cutoff on the singular values ({bf:0}
       {hline 1} the default cutoff, {bf:-1} {hline 1} the
       tolerance){p_end}
{synopt:{cmd:e(tolerance)}}tolerance of the estimator{p_end}
{synopt:{cmd:e(cond_tolerance)}}relative cutoff of the condition numbers
       ({cmd:condtolerance()}){p_end}
{synopt:{cmd:e(alpha)}}weight {it:α} of the Step 2 objective{p_end}
{synopt:{cmd:e(rank)}}effective rank of {bf:A}{bf:Z}, i.e. the rank of
       {bf:A}ₖ (of a model split into blocks, the sum over the
       blocks){p_end}
{synopt:{cmd:e(rho)}}{it:ρ} = ‖{bf:b} − {bf:w}*‖₂, the smallest residual
       norm of the retained system {bf:A}ₖ under the bounds (missing with
       {bf:nofinal}){p_end}
{synopt:{cmd:e(residual)}}residual norm ‖{bf:b} − {bf:A}{bf:z}‖₂ on the
       original {bf:A}{p_end}
{synopt:{cmd:e(kappaC)}}condition number of [{bf:C}, {bf:S}, {bf:0}]{p_end}
{synopt:{cmd:e(kappaB)}}condition number of {bf:A}[{bf:C}, {bf:S},
       {bf:0}]⁺{p_end}
{synopt:{cmd:e(kappaA)}}condition number of {bf:A}{p_end}
{synopt:{cmd:e(rmsa)}}total RMSA of the constraint rows (after
       {cmd:estat corr}){p_end}
{synopt:{cmd:e(r2_partial)}}R² of the model rows {bf:M}{p_end}
{synopt:{cmd:e(nrmse)}}NRMSE of all rows of {bf:A}{p_end}
{synopt:{cmd:e(nrmse_partial)}}NRMSE of the model rows {bf:M}{p_end}
{synopt:{cmd:e(slack_sign)}}{bf:1} if the slacks of {bf:S} are
       non-negative, {bf:0} otherwise{p_end}
{synopt:{cmd:e(scale)}}{bf:1} if the columns of {bf:A}{bf:Z} are
       equilibrated, {bf:0} otherwise{p_end}
{synopt:{cmd:e(n_fixed)}}number of components of {bf:z} in the final
       working set of Step 1, i.e. fixed at a bound; it is not the number
       of binding bounds, since a free component can also end at a
       bound{p_end}
{synopt:{cmd:e(kkt_error)}}largest KKT violation of Step 1; on
       convergence, each violation is at most its own tolerance (without
       bounds, of {bf:ẑ}₀, unweighted){p_end}
{synopt:{cmd:e(bound_error)}}largest bound violation of {bf:z}{p_end}
{synopt:{cmd:e(eq_error)}}equality error ‖{bf:A}ₖ{bf:z} − {bf:w}*‖₂ of
       Step 2, whose rows are verified in their own terms (missing with
       {bf:nofinal}){p_end}

{p2col 5 23 26 2: Macros}{p_end}
{synopt:{cmd:e(cmdline)}}command as typed{p_end}
{synopt:{cmd:e(cmd)}}{cmd:clsp}{p_end}
{synopt:{cmd:e(estat_cmd)}}program used to implement {cmd:estat}{p_end}
{synopt:{cmd:e(title)}}title of the estimation{p_end}
{synopt:{cmd:e(final)}}{bf:True} if Step 2 was requested, {bf:False}
       otherwise{p_end}
{synopt:{cmd:e(step1)}}status of Step 1: {bf:converged},
       {bf:bvls fallback} or {bf:not converged: }{it:reason}{p_end}
{synopt:{cmd:e(rho_source)}}source of {bf:w}*: {bf:pinv}, {bf:bvls} or
       {bf:skipped} (with {bf:nofinal}){p_end}
{synopt:{cmd:e(final_status)}}status of Step 2: {bf:optimal},
       {bf:optimal_inaccurate}, {bf:skipped} or
       {bf:fallback: }{it:reason}{p_end}
{synopt:{cmd:e(solver)}}solver of Step 2, e.g. {bf:OSQP}, {bf:CLARABEL} or
       {bf:none (anchor feasible)} (of a model split into blocks, the
       solvers that ran, separated by ", "){p_end}
{synopt:{cmd:e(retry)}}reasons of the retries of Step 2, separated by
       "; ", or {bf:None}{p_end}
{synopt:{cmd:e(polish)}}whether the Step 2 solution was polished,
       i.e. passed the checks of the exact solution, every row in its own terms
       ({it:α} = 1: on its active set; with a diagonal {bf:Z}, every
       {it:α}: by the exact polish): {bf:True}, {bf:False} or
       {bf:None}{p_end}
{synopt:{cmd:e(seed)}}random seed of {cmd:estat ttest} and
       {cmd:estat cvalpha}{p_end}
{synopt:{cmd:e(distribution)}}distribution of the simulated {bf:b} in
       {cmd:estat ttest, simulate}{p_end}

{p2col 5 23 26 2: Matrices}{p_end}
{synopt:{cmd:e(zhat0)}}unbounded Step 1 estimate {bf:ẑ}₀ =
       {bf:A}ₖ⁺{bf:b}, the anchor of Step 2{p_end}
{synopt:{cmd:e(zhat)}}Step 1 estimate {bf:ẑ}{p_end}
{synopt:{cmd:e(z)}}final solution {bf:z}; equals {bf:ẑ} if Step 2 is
       skipped or falls back{p_end}
{synopt:{cmd:e(x)}}variable component {bf:x} of {bf:z}, an {it:m} ×
       {it:p} matrix or a vector{p_end}
{synopt:{cmd:e(y)}}slack component ({bf:y}, {bf:y}ᵣ) of {bf:z}{p_end}
{synopt:{cmd:e(x_lb)}}lower bounds on {bf:x} (missing if
       unbounded){p_end}
{synopt:{cmd:e(x_ub)}}upper bounds on {bf:x} (missing if
       unbounded){p_end}
{synopt:{cmd:e(z_lower)}}lower sensitivity band of {bf:z}, based on
       {it:κ}({bf:A}){p_end}
{synopt:{cmd:e(z_upper)}}upper sensitivity band of {bf:z}, based on
       {it:κ}({bf:A}){p_end}
{synopt:{cmd:e(x_lower)}}lower sensitivity band of {bf:x}{p_end}
{synopt:{cmd:e(x_upper)}}upper sensitivity band of {bf:x}{p_end}
{synopt:{cmd:e(y_lower)}}lower sensitivity band of {bf:y}{p_end}
{synopt:{cmd:e(y_upper)}}upper sensitivity band of {bf:y}{p_end}

{p2col 5 23 26 2: Functions}{p_end}
{synopt:{cmd:e(sample)}}marks estimation sample{p_end}
{p2colreset}{...}

{pstd}
Hidden results, listed by {cmd:ereturn list, all}, hold the internal state:
{cmd:e(iteration_limit)}, {cmd:e(r_max)}, {cmd:e(tol_v)},
{cmd:e(rmsa_failures)} and {cmd:e(nrmse_ttest_failures)}; the matrices
{cmd:e(A)}, {cmd:e(rhs)}, {cmd:e(Z)}, {cmd:e(C_idx)}, {cmd:e(sv_discarded)},
{cmd:e(rmsa_i)}, {cmd:e(rmsa_d*)} and {cmd:e(nrmse_ttest)}; the fitted
model {cmd:e(clsp)}, from which {cmd:estat} reproduces the fit.

{pstd}
In addition, the following is stored in {cmd:r()}:

{synoptset 23 tabbed}{...}
{p2col 5 23 26 2: Macros}{p_end}
{synopt:{cmd:r(inverse)}}type of the generalized inverse
       ({bf:Moore-Penrose} or {bf:Bott-Duffin}){p_end}
{synopt:{cmd:r(x_bounds)}}bounds on {bf:x} as displayed in the
       summary{p_end}

{p2col 5 23 26 2: Matrices}{p_end}
{synopt:{cmd:r(rmsa_i)}}summary statistics (min, max, mean, sd) of the
       RMSAᵢ after deleting each constraint row{p_end}
{synopt:{cmd:r(rmsa_dkappaC)}}summary statistics of the changes of
       {cmd:e(kappaC)} after deleting each constraint row{p_end}
{synopt:{cmd:r(rmsa_dkappaB)}}summary statistics of the changes of
       {cmd:e(kappaB)} after deleting each constraint row{p_end}
{synopt:{cmd:r(rmsa_dkappaA)}}summary statistics of the changes of
       {cmd:e(kappaA)} after deleting each constraint row{p_end}
{synopt:{cmd:r(rmsa_dnrmse)}}summary statistics of the changes of
       {cmd:e(nrmse)} after deleting each constraint row{p_end}
{synopt:{cmd:r(rmsa_dzhat)}}summary statistics of the changes of
       {cmd:e(zhat)} (L2 norm) after deleting each constraint row{p_end}
{synopt:{cmd:r(rmsa_dz)}}summary statistics of the changes of {cmd:e(z)}
       (L2 norm) after deleting each constraint row{p_end}
{synopt:{cmd:r(rmsa_dx)}}summary statistics of the changes of {cmd:e(x)}
       (L2 or Frobenius norm) after deleting each constraint row{p_end}
{synopt:{cmd:r(z_lower)}}summary statistics of the lower sensitivity band
       of {bf:z}{p_end}
{synopt:{cmd:r(z_upper)}}summary statistics of the upper sensitivity band
       of {bf:z}{p_end}
{synopt:{cmd:r(x_lower)}}summary statistics of the lower sensitivity band
       of {bf:x}{p_end}
{synopt:{cmd:r(x_upper)}}summary statistics of the upper sensitivity band
       of {bf:x}{p_end}
{synopt:{cmd:r(y_lower)}}summary statistics of the lower sensitivity band
       of {bf:y}{p_end}
{synopt:{cmd:r(y_upper)}}summary statistics of the upper sensitivity band
       of {bf:y}{p_end}
{p2colreset}{...}

{pstd}
The results in {cmd:r()} are updated when the command is replayed and are
replaced by any later r-class command, including {cmd:estat corr},
{cmd:estat ttest} and {cmd:estat cvalpha}.

{marker warnings}{...}
{title:Warnings and troubleshooting}

{pstd}
{cmd:clsp} displays the warnings of {bf:pyclsp} (Python
{it:RuntimeWarning}s) as notes ({cmd:note: ...}) and its input errors as
error messages. The estimates are still returned after a note. The outcome
is recorded in {cmd:e(step1)} and {cmd:e(final_status)}, together with the
achieved errors {cmd:e(kkt_error)}, {cmd:e(bound_error)} and
{cmd:e(eq_error)}.

{pstd}
A fit is usable as intended if {cmd:e(step1)} is {it:converged} or
{it:bvls fallback} and {cmd:e(final_status)} does not start with
{it:fallback}.

{pstd}
The notes, their meaning and remedies:

{phang}{bf:note: Bounded least-squares active set did not converge}
{bf:(<reason>); using scipy BVLS}{p_end}
{pmore}The active-set method of the bounded Step 1 cycled at a point that
failed the KKT verification ({it:cycle}), reached {cmd:iterationlimit()}
passes ({it:iteration_limit}) or failed the KKT verification
({it:KKT error …, … times its componentwise tolerance}).
{cmd:scipy.optimize.lsq_linear} solved the same problem, and its solution
passed the same verification; {cmd:e(step1)} is {it:bvls fallback}.
{it:Remedy:} usually none, since the result is a verified bounded
least-squares solution. If the note occurs often, equilibrate the columns
({cmd:scale}) or, for {it:iteration_limit}, increase
{cmd:iterationlimit()}.{p_end}

{phang}{bf:note: Bounded least-squares active set did not converge}
{bf:(<reason>; scipy BVLS: <error>); the last feasible estimate is}
{bf:kept}{p_end}
{pmore}Both methods failed. {cmd:e(zhat)} is the last feasible point of the
active-set method: it satisfies the bounds but is not a verified minimizer.
{cmd:e(step1)} is {it:not converged: <reason>}, and {cmd:e(kkt_error)}
reports its KKT violation. Step 2 is still run, but its target {bf:w}* is
then not the bounded least-squares fit. {it:Remedy:} do not use the
estimate as a least-squares solution; equilibrate the columns with
{cmd:scale} (or rescale the columns and the bounds before the fit) or
discard near-null directions with a larger {cmd:rcond()}.{p_end}

{phang}{bf:note: the rows of a connected block of A differ in scale by a}
{bf:factor of … (> 1e+12): its small rows are met only to the rounding of}
{bf:its large ones, and their fit may be inaccurate}{p_end}
{pmore}In a connected block of {bf:A}ₖ, the row scales
(|{bf:A}|·|{bf:ẑ}| + |{bf:b}|)ᵢ differ by more than the supported range,
10¹² (see {it:Connected blocks and row scales} in
{help clsp##methods:Methods}): the singular value decomposition, the
least-squares solves and the solvers meet the small rows only to about
{it:ε} times the large ones. The result is still returned, also as
{it:optimal} with {cmd:e(polish)} {it:True}. {it:Remedy:} check the small
rows of the block ({bf:b} − {bf:A}{bf:z}); measure the large and the small
quantities in units closer to each other, or model them as separate blocks
(no unknown in common), which are solved apart.{p_end}

{phang}{bf:note: Step 2 failed (<reason>); falling back to zhat}{p_end}
{pmore}The solution of Step 2 was not accepted: the solver raised an error,
returned a status other than {it:optimal} or {it:optimal_inaccurate} or
failed the verification ({it:verification failed: a bound is crossed by …}
{it:times its tolerance}, {it:… ‖A_k⁺·(A_k·z - w*)‖₂ = … > tol_v = …},
{it:… a row of A_k·z = w* is unmet by … times its tolerance} for a row
missed in its own terms, e.g. a small row next to large ones, or
{it:objective … exceeds that of zhat}; {it:final verification failed: …}
for the check of the returned solution). With the default solvers or
{cmd:solver(clarabel)}, this happens only after the retries (with CLARABEL,
and with CLARABEL at {cmd:static_regularization_constant} = 10⁻¹²), with
{cmd:solver(scs)} after its retry on scaled bounds. The Step 1 estimate is
returned ({cmd:e(z)} = {cmd:e(zhat)}), {cmd:e(final_status)} is
{it:fallback: <reason>}, and {cmd:e(residual)} is that of {bf:ẑ}.{p_end}
{pmore}{it:Remedy:} the Step 1 estimate remains a (bounded) least-squares
solution, and only the selection by {it:α} is lost. Try {cmd:scale},
another solver ({cmd:solver(clarabel)}, {cmd:solver(ecos)} or the less
accurate first-order {cmd:solver(scs)}) or solver options in
{cmd:cvxopt()}; for an unmet row, {it:α} = 1 (whose polish usually meets
every row) or tighter solver tolerances. Without active bounds or signed
slacks and with a diagonal {bf:Z}, Step 2 does not change {bf:ẑ}, and
{cmd:nofinal} skips it.{p_end}

{phang}{bf:note: corr(): <N> of <k> refits failed (<reasons>)}{p_end}
{pmore}{it:N} of the {it:k} row-deletion refits of {cmd:estat corr} had a
Step 1 that did not converge ({it:step1: …}) or a Step 2 fallback
({it:final: …}). Their values are still included in the correlogram.
{it:Remedy:} interpret the affected rows with care; the causes are those of
the notes above.{p_end}

{phang}{bf:note: ttest(): <N> of <S> refits failed (<reasons>)}{p_end}
{pmore}The same for the refits of {cmd:estat ttest, simulate}; their NRMSE
values are still included in the null sample. {it:Remedy:} as
above.{p_end}

{phang}{bf:note: No M-block present in A; falling back to full NRMSE}
{bf:t-test.}{p_end}
{pmore}{cmd:estat ttest, partial} was run for a model without model rows;
the test uses the NRMSE of all rows. {it:Remedy:} omit
{cmd:partial}.{p_end}

{phang}{bf:note: The NRMSE is not finite (sd(b) = 0); p-values are}
{bf:undefined (nan).}{p_end}
{pmore}The observed NRMSE or a value of the null sample is infinite,
i.e. sd({bf:b}) = 0 (for {cmd:partial}, the standard deviation of
{bf:b}_M).
The p-values are missing, and so are the mean and the standard deviation of
the null sample if it is not finite. {it:Remedy:} expected for a constant
right-hand side (all entries exactly equal); use {cmd:e(residual)} instead
of the normalized statistics.{p_end}

{phang}{bf:note: The null NRMSE sample has zero variance; p-values are}
{bf:undefined (nan).}{p_end}
{pmore}All values of the (finite) null sample are equal, e.g. for an exact
fit, so that no t statistic exists. {it:Remedy:} none; check the
model.{p_end}

{phang}{bf:note: cv_alpha(): α = [<…>] invalid, <N> failed fold fits}
{bf:(<reasons>)}{p_end}
{pmore}Fold fits of {cmd:estat cvalpha} failed also after a retry with
CLARABEL; these values of {it:α} are excluded from the selection (column
{bf:valid} of {cmd:r(cv)}). {it:Remedy:} the causes are those of the notes
above.{p_end}

{phang}{bf:note: cv_alpha() is not informative (<reason>); best =}
{bf:<…>}{p_end}
{pmore}{it:reason} is one of {it:no M rows},
{it:fewer M rows (l) than folds (K)}, {it:final is False, α is not used},
{it:no bounds or slack signs and a diagonal Z, Step 2 returns zhat for}
{it:every α} (no refits are made in these four cases), {it:no valid α},
{it:one valid α} or {it:all α give the same predictions}. {cmd:r(best)} is
1 (missing if no {it:α} or {it:α} = 1 itself is invalid), and
{cmd:r(informative)} is {it:False}. {it:Remedy:} expected when {it:α} cannot
change the estimate; keep {it:α} = 1. Otherwise, reduce {cmd:folds()}.{p_end}

{marker limitations}{...}
{title:Limitations}

{phang}{c -} {bf:Soft constraint rows.} The rows of {bf:C} are
least-squares rows like those of {bf:M}: in an inconsistent system, they
are traded off against the model rows and are in general not met exactly,
although an individual row may still be met exactly. A hard-constraint mode
is not implemented.{p_end}
{pmore}Exact restrictions are available only as bounds on {bf:x}
({cmd:lowerbound()}, {cmd:upperbound()}): box and sign restrictions and
equal bounds to fix a value. A large row weight approximates a linear
restriction at the cost of a larger {it:κ}({bf:A}), and {cmd:r()} > 1
meets the constraint rows exactly only by changing the estimator (see
{help clsp##methods:Methods}).{p_end}
{phang}{c -} {bf:Signed slacks are not hard inequalities.} {cmd:slacksign}
restricts the sign of the slacks of {bf:S}, so that an inequality row is
free on its feasible side; on its infeasible side, it remains a
least-squares row.{p_end}
{phang}{c -} {bf:Step 2 needs active bounds.} Without active bounds or
{cmd:slacksign} and with a diagonal {bf:Z} (in particular, {bf:Z} =
{bf:I}), Step 2 returns {bf:ẑ} for every {it:α}, for consistent and
inconsistent systems alike; {cmd:alpha()} and {cmd:estat cvalpha} then have
no effect.{p_end}
{phang}{c -} {bf:Numerical range.} All steps use {bf:A}ₖ, so that
{it:ρ}, {cmd:e(rank)} and the estimate depend on the cutoff
{cmd:rcond()}: a discarded singular value is treated as an exact zero, even
if the full system has an exact solution. {cmd:e(kappaA)} and the
sensitivity bands are computed from {bf:A} itself.{p_end}
{pmore}The default cutoff √(max(rows, columns)·{it:ε}) grows with the
number of rows (exact zero rows do not count), so that duplicating rows can
discard a direction near the cutoff: {bf:C} = diag(1, 2.5·10⁻⁸) with
{bf:b} = (1, 1)ᵀ gives {bf:x} = (1, 4·10⁷)ᵀ, but the same rows stacked twice
give (1, 0)ᵀ. Specify a
numeric {cmd:rcond()} to compare fits of different sizes on the same
numerical range.{p_end}
{phang}{c -} {bf:Rows of very different scales.} Blocks of {bf:A} with no
unknown in common are solved apart when their scales differ by more than
10⁶, but within a connected block the rows are met to their own terms only
while their scales (|{bf:A}|·|{bf:ẑ}| + |{bf:b}|)ᵢ differ by at most 10¹².
Beyond that, a note is displayed, and small rows (e.g. totals of 1 in a
table with totals of 10¹⁴) may be inaccurate although
{cmd:e(final_status)} is {it:optimal} and {cmd:e(polish)} is {it:True}.
Within the range, a variable whose own rows differ in scale by more than
about 10⁵ can still stop short of its minimizer in Step 1 (see
{it:Tolerances} in {help clsp##methods:Methods}).{p_end}
{phang}{c -} {bf:Ill-conditioning is reported, not removed.} A singular
value above the cutoff is kept, and the estimate inherits its sensitivity:
for {bf:M} = diag(1, 10⁻⁶), changing {it:b}₂ from 10⁻⁶ to 2·10⁻⁶ changes
{it:x}₂ from 1 to 2. {cmd:rcond(1e-5)} discards that direction ({it:x}₂ =
0 in both cases) at the cost of a larger residual. Step 2 selects among
solutions with the same fit and does not regularize this sensitivity away;
{cmd:e(kappaA)} and the sensitivity bands show it.{p_end}
{phang}{c -} {bf:Which minimizer.} With bounds, Step 1 returns a bounded
least-squares minimizer on {bf:A}ₖ: its fitted vector is unique, but
{bf:ẑ} itself is unique only if the free columns have full column
rank.{p_end}
{pmore}The minimum-norm (bounded) least-squares solution is obtained only
by Step 2 with {it:α} = 1 and {bf:Z} = {bf:I}: exact up to rounding if
{cmd:e(polish)} is {it:True} or the anchor is feasible, within the
supported range of row scales, otherwise within the solver accuracy. Other
values of {it:α} select by the L1/L2 distance to the unbounded estimate
{bf:ẑ}₀, not by the norm of {bf:z}.{p_end}
{phang}{c -} {bf:Residual signs across implementations.} With {cmd:r()} > 1,
the sign of each model-row residual determines its slack in the next fit.
If a residual is near zero, rounding can change its sign or make it count
as zero; a small known cell that shares a row or column with large cells is
fitted only to their rounding, about {it:ε} times the largest values. Even
with identical inputs, {bf:pyclsp} (used by {cmd:clsp}), {bf:rclsp} and
{helpb clspl2} can then return substantially different estimates of
{bf:x}. The default {cmd:r(1)} skips this refinement.{p_end}
{phang}{c -} {bf:Units and r() > 1.} Multiplying {bf:C}, {bf:S}, {bf:M}
and {bf:b} by a common factor leaves the estimate unchanged for {cmd:r()} =
1 (with {cmd:scale} for {it:α} = 0 and {it:α} = 1), since the tolerances
follow the scale of the problem. For {cmd:r()} > 1 without {cmd:scale}, it
does not: {bf:Q} = diag(−sign({bf:e})) has entries ±1 in any units, so
that the trade-off between {bf:x} and the residual slacks depends on the
units of {bf:M} and {bf:b}. With {cmd:scale}, the columns of {bf:Q} are
equilibrated like the others, and the estimate does not depend on a common
factor.{p_end}
{phang}{c -} {bf:Units of x and 0 < α < 1.} The Elastic Net weighs the L1
distance ‖{bf:z} − {bf:ẑ}₀‖₁, which grows linearly with the magnitude of
the values, against the squared L2 distance ‖{bf:z} − {bf:ẑ}₀‖₂², which
grows quadratically. A given {it:α} ∈ (0, 1) therefore acts differently in
different units of {bf:x} (e.g. a table in thousands instead of units of a
currency): in large units, every {it:α} > 0 acts nearly like Ridge, in
small units every {it:α} < 1 nearly like Lasso. {it:α} = 0 and {it:α} = 1
select the same solution in any units.{p_end}
{pmore}For example, with {bf:C} = [3, 2, 2, −2 \ −3, 3, −3, 2], {bf:b} =
(2, −1)ᵀ, 0 ≤ {bf:x} ≤ 2 and {it:α} = 0.5, {it:x}₁ = 0.3956 equals the
Lasso estimate, but with {bf:b} and the bounds multiplied by 100,
{it:x}₁/100 = 0.3502 is close to the Ridge estimate 0.3492. The candidates
between 0 and 1 of {cmd:estat cvalpha} are therefore comparable only within
fixed units. Fix the units of the data before choosing {it:α}, or use
{it:α} = 0 or {it:α} = 1.{p_end}
{phang}{c -} {bf:Scaling.} The tolerances are relative (to the terms of each
row and of each gradient component, the size of each unknown, the scale of
the unknowns and {it:σ}ₘₐₓ), but by default the columns are not scaled, and
columns of very different magnitude are hard for both steps. In 30 random
bounded regression problems ({cmd:lowerbound(0)}) for each of three ranges
of column scales, spanning 10¹², 10¹⁶ and 10²⁰, the bounded Step 1 did not
end with {it:converged} in 0, 8 and 9 problems, and Step 2 fell back to
{bf:ẑ} in 1, 11 and 8 problems; with {cmd:scale} (or with columns rescaled
to unit norm before the fit), there were no such failures.{p_end}
{pmore}If no singular values are discarded, scaling does not change the
(bounded) least-squares fit, but it changes the minimum-norm selection of
underdetermined problems, which is then made in the scaled
variables.{p_end}
{phang}{c -} {bf:Heuristic diagnostics.} The t-tests compare the observed
NRMSE with the mean of a resampled or simulated null sample (for the
bootstrap, close to the observed value by construction); the sensitivity
bands are condition-weighted heuristics without statistical coverage;
the RMSA and the correlogram describe the geometry of the constraint rows
and the effect of deleting them, not statistical significance. Diagnostic
refits that failed are counted but still included.{p_end}
{phang}{c -} {bf:Cross-validation assumptions.} {cmd:estat cvalpha} holds
out random model rows, never constraint rows. This assumes that random row
splits suit the application (blocked or forward folds for time-dependent
data are not provided), and constraint rows computed from the observed
right-hand side of the model rows leak the held-out outcomes into the fit.
Small differences between the candidates need not translate into a better
estimate.{p_end}
{phang}{c -} {bf:Dense linear algebra and problem size.} All matrices are
dense, including the projector {bf:Z} of size ({it:n} + {it:s}) ×
({it:n} + {it:s}), which is stored also when it is the identity. Every
solve computes a singular value decomposition of {bf:A}{bf:Z} (in every
refinement iteration) and passes {bf:A}ₖ to CVXPY, so that time and memory
grow quickly with the number of unknowns.{p_end}
{pmore}{cmd:estat corr} ({it:k} refits), {cmd:estat ttest, simulate}
({cmd:samplesize()} refits) and {cmd:estat cvalpha} (one refit per
candidate and fold) multiply the cost. Indicative timings of {bf:pyclsp}
with {cmd:lowerbound(0)} ({it:α} = 1, OSQP) for AP problems with
inconsistent totals of a random non-negative {bf:X} and {it:m} noisy known
cells, on an Apple-silicon Mac with Python 3.12 (median of 5 runs; the
figures vary between runs by about 10%):{p_end}

{col 9}{bf:X}{col 18}{it:n}{col 26}{bf:A}{col 39}estimation{...}
{col 51}memory of {bf:Z}{col 66}{cmd:estat corr}
{col 9}{hline 74}
{col 9}10 × 10{col 18}100{col 26}30 × 100{col 39}0.006 s{...}
{col 51}0.08 MB{col 66}0.08 s (20 refits)
{col 9}20 × 20{col 18}400{col 26}60 × 400{col 39}0.03 s{...}
{col 51}1.3 MB{col 66}1.7 s (40 refits)
{col 9}40 × 40{col 18}1,600{col 26}120 × 1,600{col 39}0.3 s{...}
{col 51}20 MB{col 66}26 s (80 refits)
{col 9}80 × 80{col 18}6,400{col 26}240 × 6,400{col 39}4 s{...}
{col 51}328 MB{col 66}not measured
{col 9}{hline 74}

{marker whatsnew}{...}
{title:What's new in version 2.1.0}

{pstd}
Version 2.1.0 follows the CLSP 5.1 methodology of {bf:pyclsp} 5.1.0, which it
requires:

{p 8 10 2}
- every tolerance of a row or a variable is componentwise, with an absolute
floor equal to the rounding error of the quantity computed: the bounded first
step judges every variable against the magnitude of its own terms, and Step 2
checks every row of the point it returns in its own terms, so that small cells
next to large ones are no longer set to their bound;{p_end}
{p 8 10 2}
- Step 2 is solved in the correction from the bounded Step 1 fit, with every
row scaled to its own terms and every bound to the size of its variable; the
variables that a row holds at a bound are set to it; a failed CLARABEL solve
is retried with a smaller regularization, and a failed solve of a named SCS
with scaled bounds;{p_end}
{p 8 10 2}
- with a diagonal {bf:Z}, the Step 2 solution is polished to the exact
minimizer for every {it:α} ({cmd:e(polish)} is now also {bf:True} for
{it:α} < 1), and the polish of {it:α} = 1 releases the variables that an
unmet row needs;{p_end}
{p 8 10 2}
- exact zero rows are left out of {bf:A}ₖ, the least-squares solves of Step 1
are refined once in the rows, and blocks of {bf:A} with no unknown in common
are solved apart when their scales differ by more than 10⁶ (with {bf:C} =
{bf:I}₂, {bf:b} = (1, 10¹⁵)ᵀ and 0 ≤ {it:x}₁ ≤ 2, Step 1 returned
{bf:ẑ} = (0, 10¹⁵)ᵀ with {it:ρ} = 1 instead of 0);{p_end}
{p 8 10 2}
- a new note reports a connected block whose rows differ in scale by more than
10¹², the supported range;{p_end}
{p 8 10 2}
- the refits of {cmd:estat corr}, {cmd:estat ttest, simulate} and
{cmd:estat cvalpha} reuse {bf:condtolerance()}, {bf:solver()} and
{bf:cvxopt()} of the fit ({cmd:estat cvalpha, refit} reset
{bf:condtolerance()} to its default, and the refits used the default
solver);{p_end}
{p 8 10 2}
- {it:ρ}, {cmd:e(residual)}, {cmd:e(eq_error)}, the NRMSE, the partial R² and
the sensitivity bands are computed without overflow or underflow;{p_end}
{p 8 10 2}
- new stored result {cmd:e(cond_tolerance)}; {cmd:e(retry)} lists the reasons
of all retries, separated by "; ";{p_end}
{p 8 10 2}
- {cmd:lowerbound()} and {cmd:upperbound()} keep the numbers as typed, at full
double precision; read as a {it:numlist}, they were rounded to 13
significant digits (a fixed bound of 1866501084.0716588 became
1866501084.072, and another unknown of the same fit moved by 10⁻³);
ranges such as {bf:0/5} are expanded as before;{p_end}
{p 8 10 2}
- the tie rule of {cmd:estat cvalpha} is described as implemented: the largest
valid {it:α} is selected if its mean RMSE lies within the tie tolerance of the
smallest one, otherwise the {it:α} with the smallest mean RMSE.{p_end}

{title:What's new in version 2.0.0}

{pstd}
Version 2.0.0 follows the CLSP 5.0 methodology of {bf:pyclsp} 5.0.0, which it
requires:

{p 8 10 2}
- bounds on {bf:x} ({bf:lowerbound()}, {bf:upperbound()}) and non-negative
slacks ({bf:slacksign}) are enforced exactly in both steps (bounded-variable
least squares in Step 1);{p_end}
{p 8 10 2}
- a single value of {bf:lowerbound()} or {bf:upperbound()} applies to all
variables also when the other bound is given per variable (it bounded only the
first variable);{p_end}
{p 8 10 2}
- the singular values of {bf:A}{bf:Z} below a relative cutoff are discarded by
default ({bf:rcond(0)}); Step 2 is centered at {bf:ẑ}₀ and constrained to
{bf:A}ₖ{bf:z} = {bf:w}*, and its solution is verified;{p_end}
{p 8 10 2}
- new options {bf:scale} and {bf:solver()}; {bf:alpha()} takes a single value
(the selection of {it:α} by NRMSE was removed), and {it:α} is chosen by
cross-validation with the new {cmd:estat cvalpha};{p_end}
{p 8 10 2}
- new stored results: {cmd:e(rank)}, {cmd:e(rho)}, {cmd:e(residual)},
{cmd:e(zhat0)}, {cmd:e(x_lb)}, {cmd:e(x_ub)}, the statuses of both steps and
the achieved errors;{p_end}
{p 8 10 2}
- the fitted model is stored in {cmd:e()}, so that {cmd:estat} reproduces it
exactly, also after the results are restored;{p_end}
{p 8 10 2}
- {cmd:estat ttest} compared the mean of the sample with the partial NRMSE
regardless of {bf:partial}; it now uses {cmd:e(nrmse)} unless {bf:partial} is
specified;{p_end}
{p 8 10 2}
- {bf:if}, {bf:in} and {cmd:by} were not applied to the data passed to
{bf:pyclsp} (the whole dataset was used), and a fit with {bf:model()} only (no
rows of {bf:C}) failed while labeling the results; both are fixed;{p_end}
{p 8 10 2}
- an unknown option produces an error instead of being ignored, an invalid
{bf:cvxopt()} a Stata error instead of a Python traceback, and
{cmd:estat ttest} without a finite NRMSE sample (e.g. {bf:sd(b)} = 0) only the
note of {bf:pyclsp} instead of the error "no observations".{p_end}

{title:Author}

{pstd}
{bf:Ilya Bolotov}
{break}Prague University of Economics and Business
{break}Prague, Czech Republic
{break}{browse "mailto:ilya.bolotov@vse.cz":ilya.bolotov@vse.cz}

{pstd}
    Thanks for citing this software and my works on the topic:

{p 8 8 2}
Bolotov, I. (2026). CLSP: Stata module providing Convex Least Squares
    Programming (CLSP) is a modular two-step estimator for solving
    underdetermined, ill-posed, or structurally constrained least-squares
    problems. Available from
    {browse "https://ideas.repec.org/c/boc/bocode/s459568.html"}.

{p 8 8 2}
    Bolotov, I. (2025). CLSP: Linear Algebra Foundations of a Modular Two-Step
    Convex Optimization-Based Estimator for Ill-Posed Problems. Mathematics,
    13(21), 3476. Available from
    {browse "https://doi.org/10.3390/math13213476"}.
