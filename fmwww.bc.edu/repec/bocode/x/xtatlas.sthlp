{smcl}
{* *! version 0.7.4 28dec2026}{...}
{vieweralsosee "[R] logit" "help logit"}{...}
{vieweralsosee "[R] net" "help net"}{...}

{title:Title}

{p2colset 5 16 18 2}{...}
{p2col:{hi:xtatlas} {hline 2}}Structural adaptive choice estimation for repeated two-player games{p_end}
{p2colreset}{...}

{title:Syntax}

{p 8 16 2}
{cmd:xtatlas} {it:choice} {ifin},
{cmd:panel(}{it:player}{cmd:)}
{cmd:episode(}{it:playergame}{cmd:)}
{cmd:time(}{it:round}{cmd:)}
{cmd:pair(}{it:dyadgame}{cmd:)}
{cmd:opponent(}{it:rivalchoice}{cmd:)}
{cmd:regime(}{it:regime}{cmd:)}
{cmd:payoffs(}{it:dcoop dcomp}{cmd:)}
{cmd:opportunity(}{it:dw}{cmd:)}
{cmd:cluster(}{it:clusterid}{cmd:)}
[{cmd:generate(}{it:newvar}{cmd:)}
{cmd:belief(}{it:newvar}{cmd:)}
{cmd:level(}{it:#}{cmd:)}]

{pstd}Requires Stata 16 or later. All inputs are numeric. The dependent
variable, opponent action, and regime must be coded 0 or 1. No external
packages or network connections are required for estimation. Version 0.7.4 is
a release candidate; GitHub installation and BOS real-data estimation have been verified in Stata.

{title:Description}

{pstd}The estimator maximizes the marginal Bernoulli choice criterion
with p=invlogit(kappa_r*[d_D+b*(d_C-d_D)+omega*dw]). The belief is initialized
to 0.5 within each episode and updated after the current decision as
b_next=b+lambda_r*(rival-b).
The model estimates positive kappa and omega and learning rates between 0 and 1
by transforming five unconstrained parameters.

{pstd}The criterion is not a joint likelihood for the two players. Score
contributions are aggregated over independent clusters; the sandwich variance
uses G/(G-1). t and F references use G-1 degrees of freedom and are approximate,
especially with few clusters. Identification and data quality matter;
successful numerical convergence alone is not proof of identification.

{title:Options}

{phang}{cmd:panel()} identifies the persistent player; players must be nested
within one independent cluster.

{phang}{cmd:episode()} is a globally unique player-game identifier; both fixed
and rematched opponents are supported. Each episode starts at round 1.

{phang}{cmd:time()} is the consecutive integer round within an episode.

{phang}{cmd:pair()} uniquely identifies the two-player game. Each pair-round
has two distinct players with reciprocal recorded actions and a common regime
and cluster. Do not reuse pair identifiers across games.

{phang}{cmd:opponent()} specifies the opponent's observed binary action; only
past actions enter the belief used at decision time.

{phang}{cmd:regime()} specifies a predefined binary incentive environment.
Both regimes require both outcomes and post-initial observations.
A binary regime need not represent a macroeconomic regime.

{phang}{cmd:payoffs()} gives two numeric payoff-difference variables in order:
payoff of cooperation minus defection conditional on opponent cooperation
(d_C), and conditional on opponent defection (d_D). Use common, documented
units; sensible scaling is recommended.

{phang}{cmd:opportunity()} supplies a predetermined difference in continuation
utility. This must be externally constructed and justified; the command does
not solve a dynamic game or choose a continuation equilibrium.

{phang}{cmd:cluster()} identifies independent clusters, encompassing the
dependence among both players and repeated histories; at least six are
required and substantially more are recommended.

{phang}{cmd:generate()} saves fitted probabilities in a new variable.

{phang}{cmd:belief()} saves pre-decision beliefs in a new variable.

{phang}{cmd:level()} sets the displayed transformed-parameter confidence level.

{pstd}{it:if} and {it:in} may select complete episodes only, retaining both
players for every selected pair-round. Missing required data, invalid binary
coding, incomplete histories, invalid pair mapping, insufficient clusters,
convergence failure, and singular covariance/information matrices are errors.
The estimation command does not clear data, modify the seed, or save files.

{title:Example}

{pstd}Run the repository's {cmd:examples/xtatlas_synthetic.do} for a generated
two-player dataset or {cmd:examples/xtatlas_bos.do} for the BOS 2011 application.
The latter requires a locally reconstructed panel (see {cmd:data/README.md}).
Both the original Monte Carlo and empirical v0.7.0 do-files are preserved as
replication scripts and are not the same as this new installation wrapper.

{title:Output}

{pstd}The model summary precedes the native coefficient table. Cluster t
inference uses G-1 degrees of freedom. Composite information criteria are
descriptive and require identical samples and criteria for comparison.
All fit measures are in-sample descriptive measures.

{title:Stored results}

{pstd}{cmd:xtatlas} stores the following in {cmd:e()}.

{synoptset 22 tabbed}{...}
{synopt:{cmd:e(N)}}estimation observations{p_end}
{synopt:{cmd:e(N_clust)}}independent cluster count{p_end}
{synopt:{cmd:e(df_r)}}cluster count minus one{p_end}
{synopt:{cmd:e(ll)}}total marginal log criterion{p_end}
{synopt:{cmd:e(ll0)}}constant-only benchmark criterion{p_end}
{synopt:{cmd:e(r2_p)}}McFadden pseudo-R2{p_end}
{synopt:{cmd:e(r2_sse)}}SSE probability R2{p_end}
{synopt:{cmd:e(brier)}}mean squared probability error{p_end}
{synopt:{cmd:e(rmse)}}probability RMSE{p_end}
{synopt:{cmd:e(mae)}}probability MAE{p_end}
{synopt:{cmd:e(accuracy)}}in-sample accuracy at cutoff 0.5{p_end}
{synopt:{cmd:e(majority)}}majority-class benchmark accuracy{p_end}
{synopt:{cmd:e(regime_F)}}approximate joint equality F statistic{p_end}
{synopt:{cmd:e(regime_p)}}joint equality p-value{p_end}
{synopt:{cmd:e(kappa_p)}}transformed sensitivity equality p-value{p_end}
{synopt:{cmd:e(lambda_p)}}transformed learning equality p-value{p_end}
{synopt:{cmd:e(gradient_check)}}finite-difference score check error{p_end}
{synopt:{cmd:e(condition)}}information matrix condition number{p_end}
{synopt:{cmd:e(min_eigenvalue)}}minimum information eigenvalue{p_end}
{synopt:{cmd:e(max_mean_score)}}maximum absolute mean score at solution{p_end}
{synopt:{cmd:e(converged)}}1 on accepted solution{p_end}
{synopt:{cmd:e(b)}}transformed estimates{p_end}
{synopt:{cmd:e(V)}}cluster covariance of transformed estimates{p_end}
{synopt:{cmd:e(b_natural)}}natural parameter estimates{p_end}
{synopt:{cmd:e(V_natural)}}delta-method natural covariance{p_end}
{synopt:{cmd:e(contrasts)}}natural differences, SEs, delta-method t{p_end}
{synopt:{cmd:e(equality)}}transformed differences, SEs and t{p_end}
{synopt:{cmd:e(starts)}}multistart convergence and fit data{p_end}
{synopt:{cmd:e(sample)}}estimation sample indicator{p_end}
{synopt:{cmd:e(cl_p_eff)}}effective parameters trace(H inverse J), uncorrected cluster score meat{p_end}
{synopt:{cmd:e(claic)}}composite likelihood AIC{p_end}
{synopt:{cmd:e(clbic)}}composite likelihood BIC using log(cluster count){p_end}
{synopt:{cmd:e(r2_adjusted)}}descriptive adjusted SSE probability R2, not OLS{p_end}
{synopt:{cmd:e(mse)}}mean squared probability error (Brier score){p_end}
{synopt:{cmd:e(brier_skill)}}Brier skill relative to constant-rate benchmark{p_end}
{synopt:{cmd:e(r2_tjur)}}Tjur probability R2{p_end}
{synopt:{cmd:e(auc)}}in-sample area under ROC curve{p_end}
{synopt:{cmd:e(logloss)}}in-sample mean negative log criterion{p_end}
{synopt:{cmd:e(sensitivity)}}true positive rate at cutoff 0.5{p_end}
{synopt:{cmd:e(specificity)}}true negative rate at cutoff 0.5{p_end}
{synopt:{cmd:e(ndi)}}mean distance to augmented one-stage Nash benchmark{p_end}
{synopt:{cmd:e(ndi_games)}}evaluated pair-rounds{p_end}
{synopt:{cmd:e(ndi_excluded)}}excluded tied pair-rounds{p_end}
{synopt:{cmd:e(p_cal)}}calibration moment p-value{p_end}
{synopt:{cmd:e(p_serial)}}serial moment p-value{p_end}
{synopt:{cmd:e(p_spec)}}specification moment p-value{p_end}
{synopt:{cmd:e(p_all)}}joint moment p-value (exploratory){p_end}
{synopt:{cmd:e(diagnostics)}}residual moment test matrix{p_end}
{synopt:{cmd:e(calibration)}}probability calibration matrix{p_end}
{synopt:{cmd:e(nash)}}Nash benchmark matrix{p_end}
{synopt:{cmd:e(pretest)}}design support matrix{p_end}

{p2colreset}{...}

{pstd}Use {cmd:generate()} and {cmd:belief()} for in-sample output;
a general out-of-sample {cmd:predict} method is not implemented.
Do not compare transformed coefficients with zero as a test for no behavioral
sensitivity, no learning or no opportunity effect: these reference values
correspond to kappa=1, lambda=0.5 and omega=1. Equality tests between regimes
use the transformed parameters. Use {cmd:nlcom} for natural contrasts.

{title:References}

{pstd}Blonski, M., Ockenfels, P., and Spagnolo, G. 2011. Equilibrium Selection
in the Repeated Prisoner's Dilemma: Axiomatic Approach and Experimental
Evidence. American Economic Journal: Microeconomics 3(3):164-192.
{browse "https://doi.org/10.1257/mic.3.3.164":Article};
{browse "https://doi.org/10.3886/E114383V1":replication data}.

{title:Authors}

{pstd}Dr. Zehra Yalniz (first author), Prof. Dr. Figen Buyukakin (second author), and Sinan Bedir (third author).

{pstd}Research software, not yet submitted to SSC.
