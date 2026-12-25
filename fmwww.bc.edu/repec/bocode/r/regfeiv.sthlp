{smcl}
{* *! version 2.2.0 24dec2026}{...}
{vieweralsosee "[R] ivregress" "help ivregress"}{...}
{vieweralsosee "ivreghdfe" "help ivreghdfe"}{...}
{vieweralsosee "ivreg2" "help ivreg2"}{...}
{vieweralsosee "ranktest" "help ranktest"}{...}
{vieweralsosee "xhdfe" "help xhdfe"}{...}
{vieweralsosee "regfe" "help regfe"}{...}
{viewerjumpto "Title" "regfeiv##title"}{...}
{viewerjumpto "Syntax" "regfeiv##syntax"}{...}
{viewerjumpto "Description" "regfeiv##description"}{...}
{viewerjumpto "Options" "regfeiv##options"}{...}
{viewerjumpto "Method" "regfeiv##method"}{...}
{viewerjumpto "Examples" "regfeiv##examples"}{...}
{viewerjumpto "Stored results" "regfeiv##results"}{...}
{viewerjumpto "References" "regfeiv##references"}{...}
{viewerjumpto "Author" "regfeiv##author"}{...}
{viewerjumpto "Also see" "regfeiv##seealso"}{...}
{marker title}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col :{helpb regfeiv} {hline 2}}Instrumental-variables estimation with
                  high-dimensional fixed effects and an independent
                  Rust-native numerical engine{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}{helpb regfeiv} {it:depvar} [{it:exogvars}]
({it:endogvars} = {it:instrvars}) {ifin}
[{cmd:,} {it:options}]{p_end}

{synoptset 29 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Estimator}
{synopt:{opt tsls}}two-stage least squares; this is the default estimator
.{p_end}
{synopt:{cmd:liml}}limited-information maximum likelihood (k-class)
                             instead of 2SLS{p_end}
{synopt:{cmd:gmm}}two-step efficient GMM{p_end}
{synopt:{cmd:gmm2s}}alias of {cmd:gmm}{p_end}
{synopt:{cmd:cf}}control-function estimation (adds the
                             first-stage residuals to the second
                             stage; 2SLS only){p_end}
{synopt:{cmd:ivregress}}use official-{helpb ivregress}-compatible
                             singleton and VCE scaling conventions
                             (2SLS only){p_end}

{syntab:Model}
{synopt:{opt a:bsorb(absvars)}}fixed effects to absorb, e.g.
                             {cmd:absorb(idcode year)}{p_end}
{synopt:{opt r:esiduals(name)}}store the structural residuals in
                             {it:name}{p_end}
{synopt:{cmd:noconstant}}suppress the constant when no fixed
                             effects are absorbed{p_end}
{synopt:{opt keep:singletons}}retain singleton observations{p_end}
{synopt:{cmd:noomitted}}accepted for compatibility{p_end}

{syntab:Inference and convergence}
{synopt:{cmd:vce(vcetype)}}{cmd:unadjusted} (default), {cmd:robust}, or
                             {cmd:cluster clustervars}{p_end}
{synopt:{cmd:robust}}shorthand for {cmd:vce(robust)}{p_end}
{synopt:{cmd:cluster(clustervars)}}cluster-robust inference{p_end}
{synopt:{opt l:evel(#)}}confidence level (default 95){p_end}
{synopt:{opt t:olerance(#)}}absorption convergence tolerance
                             (default 1e-8){p_end}
{synopt:{opt it:erate(#)}}maximum absorption iterations{p_end}

{syntab:Reporting}
{synopt:{cmd:first}}print the complete first-stage regressions before
                             the second-stage results{p_end}
{synopt:{cmd:ffirst}}alias of {cmd:first}{p_end}
{synopt:{cmd:table}}print the compact table-style combined table of
                             first and second stage at the end (implies
                             {cmd:first}){p_end}
{synopt:{opt *}}ignored{p_end}
{synoptline}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{pstd}
{helpb regfeiv} estimates a linear instrumental-variables model with
arbitrarily many high-dimensional fixed effects by two-stage least squares
(2SLS), absorbing the fixed effects with the same independent Rust-native
engine used by {helpb regfe}. The command integrates the IV diagnostics and
reporting conventions needed for applied HDFE-IV work within one
self-contained estimator, rather than delegating them to external
post-estimation packages. The header
reports the Number of obs, the cluster count, the Wald F and its p-value,
the overall R-squared and adjusted R-squared, the within/partialled-out
R-squared, the centered and uncentered R-squared, the Root MSE, the Wald
chi-square, the centered and uncentered total sums of squares and the
residual sum of squares. The footer reports the
{help regfeiv##ref_orig12:Kleibergen-Paap} or
{help regfeiv##ref_orig6:Anderson} underidentification test, the
{help regfeiv##ref_orig9:Cragg-Donald} and Kleibergen-Paap weak
identification statistics
critical values, the {help regfeiv##ref_orig8:Hansen J} (robust/cluster)
or {help regfeiv##ref_orig7:Sargan} (i.i.d.) overidentification test, the
{cmd:Absorbed degrees of freedom} table and the endogenous, exogenous,
absorbed and partialled-out variable lists.{p_end}

{pstd}The syntax follows {helpb ivregress} and {helpb ivreghdfe}:
{it:exogvars} are the exogenous regressors included in the structural
equation, {it:endogvars} are the endogenous regressors instrumented by the
excluded {it:instrvars}. As in {helpb ivregress} and {helpb ivreghdfe}, the
coefficient table reports the instrumented (endogenous) variables first,
followed by the included exogenous regressors. The command prints the
instrumented, included and excluded instruments and, with {cmd:first}, a
first-stage regression table for each endogenous regressor together with the
excluded-instruments F statistic and the partial R-squared. The first-stage
output follows the same layout as the second-stage coefficient table (solid
rules, right-aligned t and p columns and confidence intervals) and reports the
first-stage Number of obs, F and p-value, overall and within R-squared,
adjusted R-squared, Root MSE, the VCE/cluster lines, the excluded-instruments
F test (with the {help regfeiv##ref_orig17:Sanderson-Windmeijer} F test for
a single endogenous regressor) and a summary table of the first-stage tests of excluded
instruments. The first-stage header statistics are right-aligned in the same
columns as the second-stage header. When a constant is requested, each
first-stage regression also reports its implied intercept (_cons) with the
same zero-mean fixed-effect normalisation as the second-stage intercept, so
the first-stage tables look like those of {helpb ivregress} 2sls and
{helpb xhdfe}. With {cmd:first} the complete first-stage output is printed
first and the second-stage header, coefficient table and diagnostics follow.
With the additional {cmd:table} option a compact table-style side-by-side
table of all first-stage regressions and the second-stage regression
(coefficients with significance stars, standard errors in parentheses, N,
R-squared, and available IV diagnostics reported once in the first statistic
cell) is printed at the end; {cmd:first} alone does not print it.{p_end}

{pstd}After the coefficient table {helpb regfeiv} reports a complete set of
identification diagnostics computed internally from the residuals produced
by the Rust engine: the underidentification test (Kleibergen-Paap rk LM
statistic with robust or cluster inference, Anderson canonical correlation
LM statistic with {cmd:vce(unadjusted)}), the weak identification test
(Cragg-Donald Wald F statistic and, with robust or cluster inference, the
Kleibergen-Paap rk Wald F statistic) with weak-identification thresholds.
By default {helpb regfeiv} reports Skeels-Windmeijer thresholds for the maximal
relative bias of the 2SLS estimator (5/10/20/30 percent for one endogenous
regressor and up to two excluded instruments). These thresholds are computed
from the closed-form bias expectation in {help regfeiv##ref_skeels:Skeels and Windmeijer (2016/2018)}
and numerical noncentral chi-squared quantiles. They are deterministic and
reproducible. They use the 2SLS relative-bias criterion, which differs from
the maximal-size criterion used by the {help regfeiv##ref_orig11:Stock-Yogo} IV size thresholds.
When the equation is overidentified, the Hansen J statistic (Sargan
statistic with {cmd:vce(unadjusted)}) is also reported. {helpb regfeiv} therefore requires no
third-party Stata command for these diagnostics.{p_end}

{pstd}With {cmd:first}, the command also reports self-contained
weak-instrument-robust inference: the
{help regfeiv##ref_orig5:Anderson-Rubin} Wald F and chi-squared
tests of the endogenous regressors, the
{help regfeiv##ref_orig10:Stock-Wright} LM S statistic, and the
N, K, K1, L, and L1 instrument-count block. These statistics are computed
directly in the command from the within-transformed moments with the
absorbed-degrees-of-freedom adjustment.{p_end}

{pstd}Three estimators are available: {cmd:two-stage least squares} (default),
{cmd:liml} (the k-class LIML estimator; see
{help regfeiv##ref_orig5:Anderson and Rubin (1949)}, with kappa the smallest
generalized eigenvalue of (Y' M_X1 Y, Y' M_W Y) for Y = [endog, depvar]) and
two-step efficient {cmd:gmm} (alias {cmd:gmm2s};
{help regfeiv##ref_orig8:Hansen (1982)}). For LIML the kappa value is reported as
{cmd:e(kclass)}; when the equation is overidentified the Hansen J statistic is
reported as {cmd:e(j)} with {cmd:e(jdf)} degrees of freedom and, as in
{helpb ivreg2}, is the minimized GMM criterion using the robust or cluster
moment covariance (evaluated with the estimator's own residuals, or the
first-step 2SLS residuals for {cmd:gmm}).{p_end}

{pstd}When fixed effects are absorbed the constant is not separately
identified from them; following {helpb xhdfe} and {helpb ivregress} with
{cmd:absorb()}, {helpb regfeiv} reports the overall intercept that corresponds
to fixed effects normalised to zero sample mean,
b0 = mean(depvar) - sum_j mean(X_j) b_j, with the delta-method variance
mean(X)' V mean(X) from the reported slope covariance matrix. The same
convention is applied to each first-stage regression: when a constant is
requested its implied intercept is reported as {cmd:_cons} together with its
delta-method standard error (and is labelled so in {cmd:e(fs_names)} and the
table-style table). With no absorbed fixed effects the intercepts are
estimated directly and reported as {cmd:_cons}.{p_end}

{pstd}Variance conventions follow {helpb reghdfe}/{helpb ivreghdfe}:
{cmd:df_a} counts absorbed fixed effects that are not nested within the
cluster variable, {cmd:df_m} is the number of reported slope coefficients,
{cmd:df_r = N - df_a - df_m}. {cmd:vce(unadjusted)} uses
sigma^2 = RSS/df_r; {cmd:vce(robust)} scales the sandwich by
N/(N - df_a - df_m); {cmd:vce(cluster)} scales by
G/(G-1) x (N-1)/(N - df_a - df_m). {helpb ivregress} uses RSS/N and no
cluster scaling, so small-sample numbers differ from {helpb ivregress} by
these factors while estimates coincide.{p_end}

{pstd}{cmd:cf} estimates the same model by the control-function approach
({help regfeiv##ref_orig18:Heckman (1978)};
{help regfeiv##ref_orig19:Rivers and Vuong (1988)};
{help regfeiv##ref_orig20:Wooldridge (2015)}): the first-stage residuals
{it:vhat} are added to the second-stage regression.
With a linear first stage the coefficients on the exogenous and endogenous
regressors coincide with 2SLS while the coefficients on the residuals
(reported as {cmd:_cf_} plus the name of each endogenous regressor) are the
control-function estimates; their t-statistics test the endogeneity of the
corresponding regressor. The covariance is the stacked (delta-method)
sandwich that accounts for the estimated first-stage coefficients.{p_end}

{pstd}Version 2.2.0 implements 2SLS, LIML, two-step GMM and the control
function approach. Analytic weights and absorbed slopes are not supported
yet; {cmd:cf} supports one cluster variable at a time.{p_end}

{pstd}{bf:Related software and references.} The syntax and diagnostic layout
are modeled on Stata's {helpb ivregress} and the community commands
{helpb ivreghdfe}, {helpb xhdfe}, and {helpb ivreg2}. The {cmd:ivreg2}
implementation is documented by
{help regfeiv##ref_orig14:Baum, Schaffer, and Stillman (2003, 2007, 2010)};
the rank statistics follow
{help regfeiv##ref_orig12:Kleibergen and Paap (2006)}, with the {helpb ranktest}
implementation described by
{help regfeiv##ref_orig13:Kleibergen and Schaffer (2007)}. Full citations and
links are in {help regfeiv##references:References}.{p_end}

{marker options}{...}
{title:Options}

{pstd}{opt absorb(absvars)} lists the fixed effects to absorb, e.g.
{cmd:absorb(idcode year)} or {cmd:absorb(idcode#year)}. Absorbed slopes
({cmd:idcode#c.year}) are not supported in this release.{p_end}

{pstd}{cmd:liml} replaces the 2SLS estimator by LIML; {cmd:gmm} (or
{cmd:gmm2s}) replaces it by two-step efficient GMM using the 2SLS residuals
for the first-step weighting matrix. Give at most one of them. {cmd:cf}
requests the control-function approach; it cannot be combined with {cmd:liml}
or {cmd:gmm} and supports at most one cluster variable.{p_end}

{pstd}{cmd:vce(unadjusted)} is the default; {cmd:vce(robust)} (or the
shorthand {cmd:robust}) and {cmd:vce(cluster clustervars)} are available.{p_end}

{pstd}{cmd:first} (equivalently {cmd:ffirst}) prints the complete
first-stage output before the second-stage results; {cmd:table} implies
{cmd:first} and additionally prints the compact combined table at the end
({cmd:first} alone does not print that combined table).{p_end}

{marker method}{...}
{title:Method}

{pstd}Let y, X1, X2 and Z2 be the dependent variable, the exogenous
regressors, the endogenous regressors and the excluded instruments after
absorbing the fixed effects by the {cmd:direct} / {cmd:map,irons-tuck} /
Krylov engine of {helpb regfe}. With W = [X1 Z2] and
Xhat = W (W'W)^-1 W'X the 2SLS estimate is
b = (Xhat'Xhat)^-1 Xhat'y, and the residual e = y - X b gives the
Huber-White, cluster or homoskedastic covariance bread x meat x bread with
the degrees-of-freedom factors described above. Each first-stage
regression of X2 on W is solved with the same factors.{p_end}

{pstd}For {cmd:liml} let kappa be the smallest root of
det(Y'M_X1 Y - kappa Y'M_W Y) = 0 with Y = [X2 y] and M the residual-maker
matrices of X1 and W. With Xa = X - kappa(X - Xhat) the estimate is
b = (Xa'X)^-1 Xa'y and the sandwich replaces the bread by (Xa'X)^-1 and the
design by Xa. This reproduces the k-class LIML estimator of {helpb ivreghdfe}
(including the classical covariance).{p_end}

{pstd}For {cmd:gmm} the first-step weighting matrix is
S1^-1 with S1 = Z' Omega Z built from the 2SLS residuals e1
(Omega = diag(e1^2) or cluster sums). With B = S1^-1 Z'X the estimate is
b = (B'Z'Z... )^{-1} ... i.e. b = (X'Z S1^-1 Z'X)^-1 X'Z S1^-1 Z'y, and the
covariance uses the sandwich with bread = (X'Z S1^-1 Z'X)^-1 and design rows
X'Z S1^-1 z_i. The Hansen J statistic is
J = (Z'e)' S^-1 (Z'e) with S built from the final residuals, distributed
chi2(kz - k2).{p_end}

{pstd}For {cmd:cf} let pi = (W'W)^-1 W'X2 and vhat = X2 - W pi be the
first-stage residuals. The second stage regresses y on
Q = [X1, X2, vhat] (within the absorbed data); the coefficients on X2 equal
the 2SLS ones and the coefficients delta on vhat are the control-function
terms. Stacking the first-stage moments W'vhat = 0 with the second-stage
moments Q'e = 0 gives the delta-method covariance
A^-1 B A^-T for theta = (pi, gamma, beta, delta), with
A = -d m/dtheta' and B = sum_i m_i m_i' (or cluster sums); the reported
covariance is the (gamma, beta, delta) block, scaled by N/(N - k) for
{cmd:vce(robust)} or G/(G-1) x (N-1)/(N - k) for {cmd:vce(cluster)}.{p_end}

{marker examples}{...}
{title:Examples}

{pstd}{bf:Setup}{p_end}
{phang2}{stata "webuse nlswork, clear":webuse nlswork, clear}{p_end}

{pstd}{bf:Two-way fixed effects, robust}{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) vce(robust)":regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) vce(robust)}{p_end}

{pstd}{bf:Two-way fixed effects, clustered by individual}{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode)":regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode)}{p_end}
{phang2}Equivalent to: {stata "ivreghdfe ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode)":ivreghdfe ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode)}{p_end}
{phang2}Equivalent to: {stata "xhdfe ln_wage age tenure, absorb(idcode year) endogenous(tenure) instruments(ttl_exp) cluster(idcode)":xhdfe ln_wage age tenure, absorb(idcode year) endogenous(tenure) instruments(ttl_exp) cluster(idcode)}{p_end}
{phang2}{bf:Note}: The commands above follow the HDFE convention: singleton
observations are dropped and absorbed fixed effects enter the finite-sample
degrees-of-freedom and VCE scaling. Official {helpb ivregress} keeps
singletons and applies its own absorbed-FE small-sample convention, so its
point estimates and standard errors can differ slightly from
{helpb regfeiv}, {helpb ivreghdfe}, and {helpb xhdfe}. The remaining difference is
therefore a sample and finite-sample convention issue, not a difference in
the 2SLS estimator.{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode) ivregress":regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode) ivregress}{p_end}
{phang2}Equivalent to: {stata "ivregress 2sls ln_wage age (tenure = ttl_exp), absorb(idcode year) vce(cluster idcode)":ivregress 2sls ln_wage age (tenure = ttl_exp), absorb(idcode year) vce(cluster idcode)}{p_end}

{pstd}{bf:Print the first stage and the combined table-style table}{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode) first":regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode) first}{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode) table":regfeiv ln_wage age (tenure = ttl_exp), absorb(idcode year) cluster(idcode) table}{p_end}

{pstd}{bf:Overidentified case and LIML}{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) liml":regfeiv ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) liml}{p_end}
{phang2}Equivalent to: {stata "ivreghdfe ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) liml":ivreghdfe ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) liml}{p_end}

{pstd}{bf:Two-step GMM}{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) gmm":regfeiv ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) gmm}{p_end}
{phang2}Equivalent to: {stata "ivreghdfe ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) gmm2s":ivreghdfe ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) gmm2s}{p_end}

{pstd}{bf:Control function}{p_end}
{phang2}{stata "regfeiv ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) cf":regfeiv ln_wage age (tenure = ttl_exp msp), absorb(idcode year) cluster(idcode) cf}{p_end}
{phang2}{stata "test _b[_cf_tenure] = 0":test _b[_cf_tenure] = 0}{p_end}

{marker results}{...}
{title:Stored results}

{p2colset 5 21 23 2}{...}
{synoptset 21 tabbed}{...}
{synopt:{cmd:e(b)}}coefficient vector{p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(df_m)}}number of slope coefficients{p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom{p_end}
{synopt:{cmd:e(df_a)}}absorbed fixed-effect degrees of freedom{p_end}
{synopt:{cmd:e(rss)}}residual sum of squares{p_end}
{synopt:{cmd:e(rmse)}}root mean squared error{p_end}
{synopt:{cmd:e(r2)}}within (partialled-out) R-squared{p_end}
{synopt:{cmd:e(r2_a)}}adjusted within R-squared{p_end}
{synopt:{cmd:e(r2_within)}}alias of {cmd:e(r2)}{p_end}
{synopt:{cmd:e(r2_centered)}}centered R-squared ({helpb ivreghdfe} definition){p_end}
{synopt:{cmd:e(r2_uncentered)}}uncentered R-squared{p_end}
{synopt:{cmd:e(r2_o)}}overall R-squared including absorbed FE{p_end}
{synopt:{cmd:e(r2_a_o)}}adjusted overall R-squared{p_end}
{synopt:{cmd:e(tss)}}centered (partialled-out) total sum of squares{p_end}
{synopt:{cmd:e(tss_centered)}}centered total sum of squares{p_end}
{synopt:{cmd:e(tss_uncentered)}}uncentered total sum of squares{p_end}
{synopt:{cmd:e(tss_raw)}}raw centered total sum of squares of {it:depvar}{p_end}
{synopt:{cmd:e(F)}}Wald F statistic ({cmd:chi2/df_m}){p_end}
{synopt:{cmd:e(p_F)}}p-value of the F statistic{p_end}
{synopt:{cmd:e(df_a_initial)}}absorbed categories before redundancy{p_end}
{synopt:{cmd:e(df_a_redundant)}}redundant absorbed coefficients{p_end}
{synopt:{cmd:e(has_constant)}}1 if a constant was requested{p_end}
{synopt:{cmd:e(level)}}confidence level{p_end}
{synopt:{cmd:e(regfe_iters)}}absorption iterations{p_end}
{synopt:{cmd:e(regfe_converged)}}1 if absorption converged{p_end}
{synopt:{cmd:e(dof_table)}}absorbed degrees-of-freedom table (rows: categories, redundant, num coefs, exact, nested){p_end}
{synopt:{cmd:e(chi2)}}Wald chi-square statistic for the slopes{p_end}
{synopt:{cmd:e(p)}}p-value of the Wald statistic{p_end}
{synopt:{cmd:e(k_endog)}}number of endogenous regressors{p_end}
{synopt:{cmd:e(k_exclinst)}}number of excluded instruments{p_end}
{synopt:{cmd:e(N_hdfe)}}number of absorbed fixed-effect dimensions{p_end}
{synopt:{cmd:e(N_clust)}}number of clusters (with {cmd:cluster()}){p_end}
{synopt:{cmd:e(kclass)}}LIML kappa (with {cmd:liml}){p_end}
{synopt:{cmd:e(lambda)}}alias of {cmd:e(kclass)}{p_end}
{synopt:{cmd:e(j)}}Hansen J overidentification statistic{p_end}
{synopt:{cmd:e(jdf)}}Hansen J degrees of freedom{p_end}
{synopt:{cmd:e(idstat)}}underidentification statistic (KP rk LM or Anderson LM){p_end}
{synopt:{cmd:e(iddf)}}underidentification degrees of freedom{p_end}
{synopt:{cmd:e(idp)}}underidentification p-value{p_end}
{synopt:{cmd:e(cdf)}}Cragg-Donald Wald F statistic{p_end}
{synopt:{cmd:e(widstat)}}Cragg-Donald F under i.i.d. errors or Kleibergen-Paap rk Wald F with robust or one-way clustered inference{p_end}
{synopt:{cmd:e(first_b)}, {cmd:e(first_se)}}first-stage coefficients and standard errors by equation with {cmd:first} or {cmd:table}{p_end}
{synopt:{cmd:e(first_F)}, {cmd:e(df_first)}}excluded-instrument F statistics and denominator degrees of freedom{p_end}
{synopt:{cmd:e(sargan)}}Sargan overidentification statistic (i.i.d.){p_end}
{synopt:{cmd:e(sarganp)}}Sargan p-value{p_end}
{synopt:{cmd:e(endog_ct)}}number of endogenous regressors{p_end}
{synopt:{cmd:e(exexog_ct)}}number of excluded instruments{p_end}
{synopt:{cmd:e(jp)}}Hansen J p-value{p_end}
{synopt:{cmd:e(arf)}}Anderson-Rubin Wald F statistic (with {cmd:first}){p_end}
{synopt:{cmd:e(arfp)}}Anderson-Rubin F p-value{p_end}
{synopt:{cmd:e(archi2)}}Anderson-Rubin Wald chi-squared statistic{p_end}
{synopt:{cmd:e(archi2p)}}Anderson-Rubin chi-squared p-value{p_end}
{synopt:{cmd:e(ardf)}}Anderson-Rubin numerator degrees of freedom{p_end}
{synopt:{cmd:e(ardf_r)}}Anderson-Rubin denominator degrees of freedom{p_end}
{synopt:{cmd:e(sstat)}}Stock-Wright LM S statistic{p_end}
{synopt:{cmd:e(sstatp)}}Stock-Wright LM S p-value{p_end}
{synopt:{cmd:e(sstatdf)}}Stock-Wright LM S degrees of freedom{p_end}
{synopt:{cmd:e(k_cf)}}number of control-function terms (with {cmd:cf}){p_end}
{synopt:{cmd:e(regfe_n_singletons)}}singletons dropped{p_end}
{synopt:{cmd:e(depvar)}}dependent variable{p_end}
{synopt:{cmd:e(endog)}}endogenous regressors{p_end}
{synopt:{cmd:e(exogr)}}included exogenous regressors{p_end}
{synopt:{cmd:e(instr)}}excluded instruments{p_end}
{synopt:{cmd:e(absvars)}}absorbed fixed effects{p_end}
{synopt:{cmd:e(vce)}}{cmd:unadjusted}, {cmd:robust}, or {cmd:cluster}{p_end}
{synopt:{cmd:e(estimator)}}{cmd:2sls}{p_end}
{synopt:{cmd:e(cmd)}}{helpb regfeiv}{p_end}
{synopt:{cmd:e(predict)}}{helpb regfe_p}{p_end}
{synopt:{cmd:e(regfe_version)}}version of {helpb regfeiv}{p_end}
{p2colreset}{...}

{pstd}For weak identification see {help regfeiv##ref_sw:Staiger and Stock (1997)} and {help regfeiv##ref_asy:Andrews, Stock, and Sun (2019)}. The effective F of {help regfeiv##ref_op:Montiel Olea and Pflueger (2013)} and the conditional likelihood ratio test of {help regfeiv##ref_moreira:Moreira (2003)} are distinct procedures from the reported rank tests.{p_end}

{pstd}Default Skeels-Windmeijer relative-bias thresholds apply to i.i.d. Cragg-Donald statistics with one endogenous regressor and up to two excluded instruments, and follow the analytical result in {help regfeiv##ref_skeels:Skeels and Windmeijer (2016/2018)}. With more than one cluster dimension the single-cluster rank and weak-identification diagnostics are suppressed.{p_end}

{pstd}{cmd:e(sample)} marks retained observations. {cmd:residuals()} requires a new variable name.{p_end}

{marker references}{...}
{title:References}

{marker ref_akm}{...}
{phang}
Abowd, J. M., F. Kramarz and D. N. Margolis. 1999. "High wage workers and high wage firms." {it:Econometrica} 67: 251-333. {browse "https://doi.org/10.1111/1468-0262.00020":doi:10.1111/1468-0262.00020}{p_end}

{marker ref_base23}{...}
{phang}
Abowd, John M., Robert H. Creecy, and Francis Kramarz. 2002. "Computing Person
and Firm Effects Using Linked Longitudinal Employer-Employee Data." LEHD
Technical Paper TP-2002-06, U.S. Census Bureau.{p_end}

{marker ref_iv45}{...}
{phang}
Ahn, Seung C. 1997. Orthogonality tests in linear models. Oxford Bulletin of Economics and Statistics, Vol. 59, pp. 183-186.{p_end}

{marker ref_orig6}{...}
{phang}
Anderson, T. W. 1951. "Estimating Linear Restrictions on Regression
Coefficients for Multivariate Normal Distributions." {it:Annals of Mathematical
Statistics} 22(3): 327-351.
{browse "https://doi.org/10.1214/aoms/1177729580":doi:10.1214/aoms/1177729580}.{p_end}

{marker ref_iv46}{...}
{phang}
Anderson, T. W. and H. Rubin. 1950. The asymptotic properties of estimates of the parameters of a single equation in a complete system of stochastic equations. Annals of Mathematical Statistics, Vol. 21, pp. 570-82.{p_end}

{marker ref_orig5}{...}
{phang}
Anderson, T. W., and Herman Rubin. 1949. "Estimation of the Parameters of a
Single Equation in a Complete System of Stochastic Equations." {it:Annals of
Mathematical Statistics} 20(1): 46-63.
{browse "https://doi.org/10.1214/aoms/1177730090":doi:10.1214/aoms/1177730090}.{p_end}

{marker ref_asy}{...}
{phang}
Andrews, I., J. H. Stock and L. Sun. 2019. "Weak instruments in instrumental variables regression: Theory and practice." {it:Annual Review of Economics} 11: 727-753. {browse "https://doi.org/10.1146/annurev-economics-080218-025643":doi:10.1146/annurev-economics-080218-025643}{p_end}

{marker ref_iv47}{...}
{phang}
Angrist, J.D. and Pischke, J.-S. 2009. Mostly Harmless Econometrics: An Empiricist's Companion.  Princeton: Princeton University Press.{p_end}

{marker ref_arellano}{...}
{phang}
Arellano, M. 1987. "Computing robust standard errors for within-groups estimators." {it:Oxford Bulletin of Economics and Statistics} 49: 431-434. {browse "https://doi.org/10.1111/j.1468-0084.1987.mp49004006.x":doi:10.1111/j.1468-0084.1987.mp49004006.x}{p_end}

{marker ref_orig14}{...}
{phang}
Baum, Christopher F., Mark E. Schaffer, and Steven Stillman. 2003.
"Instrumental Variables and GMM: Estimation and Testing." {it:Stata Journal}
3(1): 1-31.
{browse "https://ideas.repec.org/a/tsj/stataj/v3y2003i1p1-31.html":https://ideas.repec.org/a/tsj/stataj/v3y2003i1p1-31.html}.{p_end}

{marker ref_orig15}{...}
{phang}
Baum, Christopher F., Mark E. Schaffer, and Steven Stillman. 2007. "Enhanced
Routines for Instrumental Variables/Generalized Method of Moments Estimation and Testing." {it:Stata
Journal} 7(4): 465-506.
{browse "https://ideas.repec.org/a/tsj/stataj/v7y2007i4p465-506.html":https://ideas.repec.org/a/tsj/stataj/v7y2007i4p465-506.html}.{p_end}

{marker ref_orig16}{...}
{phang}
Baum, Christopher F., Mark E. Schaffer, and Steven Stillman. 2010.
"{helpb ivreg2}: Stata Module for Extended Instrumental Variables/2SLS, GMM and
AC/HAC, LIML and k-Class Regression." Statistical Software Components S425401,
Boston College Department of Economics.
{browse "https://ideas.repec.org/c/boc/bocode/s425401.html":https://ideas.repec.org/c/boc/bocode/s425401.html}.{p_end}

{marker ref_bh}{...}
{phang}
Bound, J., D. A. Jaeger and R. M. Baker. 1995. "Problems with instrumental variables estimation when the correlation between the instruments and the endogenous explanatory variable is weak." {it:Journal of the American Statistical Association} 90: 443-450. {browse "https://doi.org/10.1080/01621459.1995.10476536":doi:10.1080/01621459.1995.10476536}{p_end}

{marker ref_iv48}{...}
{phang}
Breusch, T., Qian, H., Schmidt, P. and Wyhowski, D. 1999.  Redundancy of moment conditions.  Journal of Econometrics, Vol. 91, pp. 89-111.{p_end}

{marker ref_cm}{...}
{phang}
Cameron, A. C. and D. L. Miller. 2015. "A practitioner's guide to cluster-robust inference." {it:Journal of Human Resources} 50: 317-372. {browse "https://doi.org/10.3368/jhr.50.2.317":doi:10.3368/jhr.50.2.317}{p_end}

{marker ref_base27}{...}
{phang}
Cameron, A. Colin, Jonah B. Gelbach, and Douglas L. Miller. 2011. "Robust
Inference with Multiway Clustering." {it:Journal of Business & Economic
Statistics} 29(2): 238-249.
{browse "https://doi.org/10.1198/jbes.2010.07136":doi:10.1198/jbes.2010.07136}.{p_end}

{marker ref_iv49}{...}
{phang}
Chernozhukov, V. and Hansen, C. 2005. The Reduced Form:  A Simple Approach to Inference with Weak Instruments.  Working paper, University of Chicago, Graduate School of Business.{p_end}

{marker ref_orig2}{...}
{phang}
Correia, Sergio. 2016. "A Feasible Estimator for Linear Models with Multi-Way
Fixed Effects." 2016 Stata Conference, Stata Users Group.
{browse "https://EconPapers.repec.org/RePEc:boc:scon16:24":https://EconPapers.repec.org/RePEc:boc:scon16:24}.{p_end}

{marker ref_orig3}{...}
{phang}
Correia, Sergio. 2017. "Linear Models with High-Dimensional Fixed Effects: An
Efficient and Feasible Estimator." Working paper.
{browse "https://www.scorreia.com/research/hdfe.pdf":https://www.scorreia.com/research/hdfe.pdf}.{p_end}

{marker ref_ivre}{...}
{phang}
Correia, Sergio. 2018. {helpb ivreghdfe}. Statistical Software Components S458530, Boston College. {browse "https://ideas.repec.org/c/boc/bocode/s458530.html":RePEc}.{p_end}

{marker ref_orig9}{...}
{phang}
Cragg, John G., and Stephen G. Donald. 1993. "Testing Identifiability and
Specification in Instrumental Variable Models." {it:Econometric Theory} 9(2):
222-240.
{browse "https://doi.org/10.1017/S0266466600007519":doi:10.1017/S0266466600007519}.{p_end}

{marker ref_iv50}{...}
{phang}
Cushing, M.J. and McGarvey, M.G. 1999. Covariance Matrix Estimation.  In L. Matyas (ed.), Generalized Methods of Moments Estimation.  Cambridge: Cambridge University Press.{p_end}

{marker ref_iv51}{...}
{phang}
Davidson, R. and MacKinnon, J. 1993. Estimation and Inference in Econometrics. New York: Oxford University Press.{p_end}

{marker ref_base30}{...}
{phang}
Driscoll, John C., and Aart C. Kraay. 1998. "Consistent Covariance Matrix
Estimation with Spatially Dependent Panel Data." {it:Review of Economics and
Statistics} 80(4): 549-560.
{browse "https://doi.org/10.1162/003465398557825":doi:10.1162/003465398557825}.{p_end}

{marker ref_iv52}{...}
{phang}
Dufour, J.M.  2003.  Identification, Weak Instruments and Statistical Inference in Econometrics. Canadian Journal of Economics, Vol. 36, No. 4, pp. 767-808.{p_end}

{marker ref_iv53}{...}
{phang}
Finlay, K., and Magnusson, L.M.  2009.  Implementing Weak-Instrument Robust Tests for a General Class of Instrumental-Variables Models.  The Stata Journal, Vol. 9, No. 3, pp. 398-421.{p_end}

{marker ref_base21}{...}
{phang}
Frisch, Ragnar, and Frederick V. Waugh. 1933. "Partial Time Regressions as
Compared with Individual Trends." {it:Econometrica} 1(4): 387-401.
{browse "https://doi.org/10.2307/1907330":doi:10.2307/1907330}.{p_end}

{marker ref_orig1}{...}
{phang}
Gaure, Simen. 2013. "OLS with Multiple High Dimensional Category Variables."
{it:Computational Statistics & Data Analysis} 66: 8-18.
{browse "https://doi.org/10.1016/j.csda.2013.03.024":doi:10.1016/j.csda.2013.03.024}.{p_end}

{marker ref_orig0}{...}
{phang}
Guimaraes, Paulo, and Pedro Portugal. 2010. "A Simple Feasible Procedure to Fit
Models with High-Dimensional Fixed Effects." {it:Stata Journal} 10(4): 628-649.
{browse "https://doi.org/10.1177/1536867X1101000406":doi:10.1177/1536867X1101000406}.{p_end}

{marker ref_iv54}{...}
{phang}
Hall, A.R. 2005. Generalized Method of Moments.  Oxford: Oxford University Press.{p_end}

{marker ref_iv55}{...}
{phang}
Hall, A.R., Rudebusch, G.D. and Wilcox, D.W.  1996.  Judging Instrument Relevance in Instrumental Variables Estimation.  International Economic Review, Vol. 37, No. 2, pp. 283-298.{p_end}

{marker ref_hal}{...}
{phang}
Halperin, I. 1962. "The product of projection operators." {it:Acta Scientiarum Mathematicarum} 23: 96-99.{p_end}

{marker ref_iv57}{...}
{phang}
Hansen, L.P., Heaton, J., and Yaron, A.  1996.  Finite Sample Properties of Some Alternative GMM Estimators.  Journal of Business and Economic Statistics, Vol. 14, No. 3, pp. 262-280.{p_end}

{marker ref_orig8}{...}
{phang}
Hansen, Lars Peter. 1982. "Large Sample Properties of Generalized Method of
Moments Estimators." {it:Econometrica} 50(4): 1029-1054.
{browse "https://doi.org/10.2307/1912775":doi:10.2307/1912775}.{p_end}

{marker ref_dwh}{...}
{phang}
Hausman, J. A. 1978. "Specification tests in econometrics." {it:Econometrica} 46: 1251-1271. {browse "https://doi.org/10.2307/1913827":doi:10.2307/1913827}{p_end}

{marker ref_iv56}{...}
{phang}
Hayashi, F. 2000. Econometrics. Princeton: Princeton University Press.{p_end}

{marker ref_orig18}{...}
{phang}
Heckman, James J. 1978. "Dummy Endogenous Variables in a Simultaneous Equation
System." {it:Econometrica} 46(4): 931-959.
{browse "https://doi.org/10.2307/1909757":doi:10.2307/1909757}.{p_end}

{marker ref_base26}{...}
{phang}
Hestenes, Magnus R., and Eduard Stiefel. 1952. "Methods of Conjugate Gradients
for Solving Linear Systems." {it:Journal of Research of the National Bureau of
Standards} 49(6): 409-436.
{browse "https://doi.org/10.6028/jres.049.044":doi:10.6028/jres.049.044}.{p_end}

{marker ref_iv58}{...}
{phang}
Hoechle, D.  2007.  Robust Standard Errors for Panel Regressions with Cross-sectional Dependence.  Stata Journal, Vol. 7, No. 3, pp. 281-312.{p_end}

{marker ref_base25}{...}
{phang}
Irons, Bruce M., and Robert C. Tuck. 1969. "A Version of the Aitken Accelerator
for Computer Iteration." {it:International Journal for Numerical Methods in
Engineering} 1(3): 275-277.
{browse "https://doi.org/10.1002/nme.1620010306":doi:10.1002/nme.1620010306}.{p_end}

{marker ref_jw}{...}
{phang}
Jochmans, K. and M. Weidner. 2019. "Fixed-effect regressions on network data." {it:Econometrica} 87: 1543-1560. {browse "https://doi.org/10.3982/ECTA14605":doi:10.3982/ECTA14605}{p_end}

{marker ref_iv59}{...}
{phang}
Kiefer, N.M.  1980.  Estimation of Fixed Effect Models for Time Series of Cross-Sections with Arbitrary Intertemporal Covariance.  Journal of Econometrics, Vol. 14, No. 2, pp. 195-202.{p_end}

{marker ref_iv60}{...}
{phang}
Kleibergen, F.  2007.  Generalizing Weak Instrument Robust IV Statistics Towards Multiple Parameters, Unrestricted Covariance Matrices and Identification Statistics. Journal of Econometrics 139: 181-216.{p_end}

{marker ref_orig13}{...}
{phang}
Kleibergen, Frank, and Mark E. Schaffer. 2007. "{helpb ranktest}: Stata Module
for Testing the Rank of a Matrix Using the Kleibergen-Paap rk Statistic."
Boston College Department of Economics Statistical Software Components
S456865.
{browse "https://ideas.repec.org/c/boc/bocode/s456865.html":https://ideas.repec.org/c/boc/bocode/s456865.html}.{p_end}

{marker ref_orig12}{...}
{phang}
Kleibergen, Frank, and Richard Paap. 2006. "Generalized Reduced Rank Tests Using
the Singular Value Decomposition." {it:Journal of Econometrics} 133(1): 97-126.
{browse "https://doi.org/10.1016/j.jeconom.2005.02.011":doi:10.1016/j.jeconom.2005.02.011}.{p_end}

{marker ref_base22}{...}
{phang}
Lovell, Michael C. 1963. "Seasonal Adjustment of Economic Time Series and
Multiple Regression Analysis." {it:Journal of the American Statistical
Association} 58(304): 993-1010.
{browse "https://doi.org/10.1080/01621459.1963.10480682":doi:10.1080/01621459.1963.10480682}.{p_end}

{marker ref_mnw}{...}
{phang}
MacKinnon, J. G., M. Ø. Nielsen and M. D. Webb. 2023. "Cluster-robust inference: A guide to empirical practice." {it:Journal of Econometrics} 232: 272-299. {browse "https://doi.org/10.1016/j.jeconom.2022.04.001":doi:10.1016/j.jeconom.2022.04.001}{p_end}

{marker ref_iv61}{...}
{phang}
Mikusheva, A. and Poi, B.P.  2006.  Tests and Confidence Sets with Correct Size When Instruments are Potentially Weak. The Stata Journal, Vol. 6, No. 3, pp. 335-347.{p_end}

{marker ref_op}{...}
{phang}
Montiel Olea, J. L. and C. Pflueger. 2013. "A robust test for weak instruments." {it:Journal of Business & Economic Statistics} 31: 358-369. {browse "https://doi.org/10.1080/00401706.2013.806694":doi:10.1080/00401706.2013.806694}{p_end}

{marker ref_iv62}{...}
{phang}
Moreira, M.J. and Poi, B.P.  2003.  Implementing Tests with the Correct Size in the Simultaneous Equations Model.  The Stata Journal, Vol. 3, No. 1, pp. 57-70.{p_end}

{marker ref_moreira}{...}
{phang}
Moreira, M. J. 2003. "A conditional likelihood ratio test for structural models." {it:Econometrica} 71: 1027-1048. {browse "https://doi.org/10.1111/1468-0262.00438":doi:10.1111/1468-0262.00438}{p_end}

{marker ref_base28}{...}
{phang}
Newey, Whitney K., and Kenneth D. West. 1987. "A Simple, Positive
Semi-Definite, Heteroskedasticity and Autocorrelation Consistent Covariance
Matrix." {it:Econometrica} 55(3): 703-708.
{browse "https://doi.org/10.2307/1913610":doi:10.2307/1913610}.{p_end}

{marker ref_base29}{...}
{phang}
Newey, Whitney K., and Kenneth D. West. 1994. "Automatic Lag Selection in
Covariance Matrix Estimation." {it:Review of Economic Studies} 61(4): 631-653.
{browse "https://doi.org/10.2307/2297912":doi:10.2307/2297912}.{p_end}

{marker ref_orig4}{...}
{phang}
Portela, Miguel, and Tiago Tavares. 2026. "{helpb xhdfe}: High-Dimensional Fixed
Effects Regression via a C++ Backend." Version 2.35.0.
{browse "https://github.com/reisportela/xhdfe-xfe":https://github.com/reisportela/xhdfe-xfe}.{p_end}

{marker ref_orig19}{...}
{phang}
Rivers, Douglas, and Quang H. Vuong. 1988. "Limited Information Estimators and
Exogeneity Tests for Simultaneous Probit Models." {it:Journal of Econometrics}
39(3): 347-366.
{browse "https://www.sciencedirect.com/science/article/pii/0304407688900632":https://www.sciencedirect.com/science/article/pii/0304407688900632}.{p_end}

{marker ref_orig17}{...}
{phang}
Sanderson, Eleanor, and Frank Windmeijer. 2016. "A Weak Instrument F-Test in
Linear IV Models with Multiple Endogenous Variables." {it:Journal of
Econometrics} 190(2): 212-221.
{browse "https://www.sciencedirect.com/science/article/pii/S0304407615001736":https://www.sciencedirect.com/science/article/pii/S0304407615001736}.{p_end}

{marker ref_orig7}{...}
{phang}
Sargan, J. D. 1958. "The Estimation of Economic Relationships Using Instrumental
Variables." {it:Econometrica} 26(3): 393-415.
{browse "https://doi.org/10.2307/1907619":doi:10.2307/1907619}.{p_end}

{marker ref_iv63}{...}
{phang}
Shea, J. 1997.  Instrument Relevance in Multivariate Linear Models: A Simple Measure.  Review of Economics and Statistics, Vol. 79, No. 2, pp. 348-352.{p_end}

{marker ref_base24}{...}
{phang}
Somaini, Paulo, and Frank A. Wolak. 2016. "An Algorithm to Estimate the Two-Way
Fixed Effects Model." {it:Journal of Econometric Methods} 5(1): 143-152.
{browse "https://doi.org/10.1515/jem-2014-0008":doi:10.1515/jem-2014-0008}.{p_end}

{marker ref_sw}{...}
{phang}
Staiger, D. and J. H. Stock. 1997. "Instrumental variables regression with weak instruments." {it:Econometrica} 65: 557-586. {browse "https://doi.org/10.2307/2171753":doi:10.2307/2171753}{p_end}

{marker ref_orig10}{...}
{phang}
Stock, James H., and Jonathan H. Wright. 2000. "GMM with Weak Identification."
{it:Econometrica} 68(5): 1055-1096.
{browse "https://doi.org/10.1111/1468-0262.00151":doi:10.1111/1468-0262.00151}.{p_end}

{marker ref_orig11}{...}
{phang}
Stock, James H., and Motohiro Yogo. 2005. "Testing for Weak Instruments in
Linear IV Regression." In {it:Identification and Inference for Econometric
Models: Essays in Honor of Thomas Rothenberg}, edited by Donald W. K. Andrews
and James H. Stock, 80-108. Cambridge: Cambridge University Press.
Working paper:
{browse "https://www.nber.org/papers/T0284":https://www.nber.org/papers/T0284}.{p_end}

{marker ref_skeels}{...}
{phang}
Skeels, C. L. and F. Windmeijer. 2016. "On the Stock-Yogo Tables." University
of Bristol Department of Economics Discussion Paper 16/679. Revised 25
November 2016. Published version: Skeels, C. L. and F. Windmeijer. 2018.
"On the Stock-Yogo Tables." {it:Econometrics} 6(4): 44.
{browse "https://www.bristol.ac.uk/efm/media/workingpapers/working_papers/pdffiles/dp16679.pdf":working paper}.{p_end}

{marker ref_iv64}{...}
{phang}
Thompson, S.B.  2011.  Simple Formulas for Standard Errors that Cluster by Both Firm and Time. Journal of Financial Economics 99: 1-10.{p_end}

{marker ref_white}{...}
{phang}
White, H. 1980. "A heteroskedasticity-consistent covariance matrix estimator and a direct test for heteroskedasticity." {it:Econometrica} 48: 817-838. {browse "https://doi.org/10.2307/1912934":doi:10.2307/1912934}{p_end}

{marker ref_iv65}{...}
{phang}
Wooldridge, J.M. 2002. Econometric Analysis of Cross Section and Panel Data. Cambridge, MA: MIT Press.{p_end}

{marker ref_orig20}{...}
{phang}
Wooldridge, Jeffrey M. 2015. "Control Function Methods in Applied
Econometrics." {it:Journal of Human Resources} 50(2): 420-445.
{browse "https://doi.org/10.3368/jhr.50.2.420":doi:10.3368/jhr.50.2.420}.{p_end}

{marker author}{...}
{title:Author}

{phang2}{it:{opt Weiwei ZHENG}}{p_end}
{phang2}{it:Email: vivid_zheng@126.com}{p_end}
{phang2}Homepage: {browse "https://weiweizheng.eu.org":https://weiweizheng.eu.org}{p_end}

{marker seealso}{...}
{title:Also see}

{pstd}
{helpb regfe}, {helpb regfelogit}, {helpb regfeppml}, {helpb regfenbreg}, {helpb ivregress}, {helpb ivreghdfe}, {helpb ivreg2}, {helpb ranktest}, {helpb xhdfe}, {helpb regflow}{p_end}

