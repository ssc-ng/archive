{smcl}
{* *! version 1.1.0  02dec2026}{...}
{vieweralsosee "xtpstr" "help xtpstr"}{...}
{vieweralsosee "xtpstrtest" "help xtpstrtest"}{...}
{vieweralsosee "xtpstr postestimation" "help xtpstr_postestimation"}{...}
{viewerjumpto "Model" "xtpstr_methods##model"}{...}
{viewerjumpto "Estimation" "xtpstr_methods##estimation"}{...}
{viewerjumpto "Homogeneity tests" "xtpstr_methods##lm"}{...}
{viewerjumpto "Evaluation tests" "xtpstr_methods##eval"}{...}
{viewerjumpto "Derivatives" "xtpstr_methods##deriv"}{...}
{viewerjumpto "Bootstrap" "xtpstr_methods##boot"}{...}
{viewerjumpto "Step map" "xtpstr_methods##map"}{...}
{viewerjumpto "Validation" "xtpstr_methods##validation"}{...}
{viewerjumpto "Hansen99 data" "xtpstr_methods##hansen"}{...}
{viewerjumpto "Limitations" "xtpstr_methods##limits"}{...}
{title:Title}

{p 4 4 2}
{bf:xtpstr methods} {hline 2} Methods and formulas, step-to-equation map and validation

{pstd}
Equation numbers refer to Gonz{c a'}lez, Ter{c a:}svirta, van Dijk and Yang, {it:Panel
smooth transition regression models}, CREATES Research Paper 2017-36 (revision of
SSE/EFI Working Paper 604, 2005).


{marker model}{...}
{title:1. Model}

{p 8 8 2}
y{sub:it} = mu{sub:i} + lambda{sub:t} + b0'x{sub:it} + b1'z{sub:it} g(q{sub:it}; gamma, c) + u{sub:it}   (1)

{p 8 8 2}
g(q; gamma, c) = {1 + exp[-gamma prod{sub:j=1..m}(q - c{sub:j})]}{c 94}(-1),   gamma > 0, c{sub:1} < ... < c{sub:m}   (2)

{pstd}
x contains all regressors and z the switching ones (z = x by default). lambda{sub:t} is
entered as period dummies in x ({opt timefe}). The model is linear when gamma = 0 and becomes
Hansen's (1999) threshold model when gamma -> infinity with m = 1.

{pstd}
{bf:Exponential form} ({opt form(exponential)}, Ter{c a:}svirta 1994):
g(q; gamma, c) = 1 - exp[-gamma (q - c){c 94}2], with g = 0 at q = c (inner regime) and
g -> 1 far from c (outer regime). Only m = 1 is defined.

{pstd}
{bf:Additive model} ({opt transitions(r)}, r = 1, ..., 4, or {cmd:auto}), eq. (3):

{p 8 8 2}
y{sub:it} = mu{sub:i} + b0'x{sub:it} + sum{sub:j=1..r} b{sub:j}'z{sub:it} g{sub:j}(q{sub:jit}; gamma{sub:j}, c{sub:j}) + u{sub:it}   (3)

{pstd}
All transitions share one variable q or each has its own (one variable per transition in
{opt threshold()}). The additive model is also the alternative of the test of no remaining
heterogeneity (17).

{pstd}
{bf:Switching intercept} ({opt regintercept}, Fouquau, Hurlin and Rabaud 2008): a constant
is added to z, so the nonlinear part contains b{sub:1,0} g(q). The fixed effects absorb the
level, not this term, because g varies within each unit.


{marker estimation}{...}
{title:2. Estimation (Section 3.2)}

{pstd}
Write x{sub:it}(gamma, c) = (x{sub:it}', z{sub:it}' g{sub:it})'. The within transformation
gives

{p 8 8 2}
y~{sub:it} = b' x~{sub:it}(gamma, c) + u~{sub:it},   x~(gamma, c) = (x - xbar{sub:i}, z g - wbar{sub:i}(gamma, c))   (10)

{pstd}
where wbar{sub:i}(gamma, c) is the unit mean of z g. Because wbar depends on (gamma, c),
{cmd:xtpstr} recomputes the within transformation of z g at every evaluation. Given (gamma, c)
the model is linear in b, so b is concentrated out by OLS and

{p 8 8 2}
Q{sub:c}(gamma, c) = sum{sub:i} sum{sub:t} [y~{sub:it} - b(gamma, c)' x~{sub:it}(gamma, c)]{c 94}2   (11)

{pstd}
is minimised by Newton-Raphson (numerical derivatives; BFGS as fallback) in
eta = ln(gamma), as recommended at the end of Section 3.2. The paper requires the
locations to lie inside the range of q; {cmd:xtpstr} imposes
min q < c{sub:1} < c{sub:2} < max q through the logistic reparametrisation
c{sub:1} = min q + (max q - min q) L(theta{sub:1}),
c{sub:2} = c{sub:1} + (max q - c{sub:1}) L(theta{sub:2}). Starting values come from a grid
(Section 3.2): gamma{sub:k} = exp(a{sub:k})/sd(q){c 94}m with a{sub:k} equally spaced on
[ln 0.1, ln 100], and the locations on the 5th to 95th percentiles of q. The point returned
is never worse than the starting point. For the exponential form the scale is sd(q){c 94}2.

{pstd}
{bf:Several transitions: starting values.} With {cmd:start(joint)}, the default, the
starting values come from a joint grid: every combination of the grids of
(gamma{sub:j}, c{sub:j}), j = 1, ..., r, is evaluated by OLS and NLS starts from the
combination with the smallest RSS (Colletaz and Hurlin 2006, Section 2.2; Gonz{c a'}lez,
Ter{c a:}svirta and van Dijk 2005). Transitions in the same q are exchangeable, so only
ordered combinations c{sub:11} < c{sub:21} < ... are evaluated, and the within-transformed
z g of every grid point is computed once. With {cmd:start(sequential)} the transitions are
added one at a time, as the model is built in Section 3.3.3: the grid for transition j is
run with transitions 1, ..., j-1 held at their estimates, then all are estimated jointly.
The sequential start can fail when one smooth transition absorbs several steps. In the test
design of Section 7 (two steps of 0.8 in the same q, 2 sd apart; truth c = 2.9, 4.1) the
sequential start of version 1.1.0 stopped at c = (3.71, 3.64), RSS 2378.43, and even with the
refinement below it stops at c = (3.62, 3.68), RSS 2372.83. The joint grid reaches
c = (2.865, 4.169), RSS 2369.147, the point NLS also reaches from the true parameters. This is
why the joint grid of the applied papers is the default.

{pstd}
{bf:Refinement.} After either start, each transition k is re-gridded with the others held at
their estimates. NLS is restarted from the best grid point only when that point already
lowers the RSS of the current estimates (otherwise the grid has found no better region for
transition k); the new point is kept only if the RSS falls, and the passes over
k = 1, ..., r are repeated (at most three) until no transition improves. This is a safeguard
added to the papers' procedure, in the spirit of the refinement estimator of Hansen (1999,
Section 3.3) and Bai (1997). Transitions in the same q are reported ordered by c{sub:j1}.

{pstd}
{bf:Computation.} The within transformation uses panel sums ({cmd:panelsum()}), and on the
joint grid and the refinement grid the linear part and the transitions held fixed are
partialled out once (Frisch-Waugh-Lovell), so each grid point costs one small regression.
The SSR at every point is the same as the full regression; on {cmd:xtpstr_hansen99}
(NT = 7840, four switching regressors) r = 2 takes about 15 seconds.

{pstd}
{bf:Upper bound on gamma.} gamma{sub:j} sd(q{sub:j}){c 94}m <= 1000 (sd{c 94}2 for the
exponential form). At the bound g{sub:j} is a step at the resolution of the data (Hansen's
threshold limit). NLS runs at most 20 iterations first; if it has not converged, every
gamma{sub:j} at the bound is fixed there and NLS continues on the other parameters, because
the objective is flat in that direction and Newton-Raphson would otherwise wander until the
iteration limit (in the design above NLS from the joint start took 201 iterations and 164 s
without this step, and gamma{sub:1} ends at the bound in both cases). Models that converge
within 20 iterations are not affected; the R-validation numbers of Section 7 are unchanged.

{pstd}
{bf:Number of transitions: the sequential procedure (Section 3.3.3).} {cmd:transitions(auto)}
implements the procedure of the paper as applied by Colletaz and Hurlin (2006, Section 2.3)
and Fouquau, Hurlin and Rabaud (2008, Section 3):

{phang2}1. Test homogeneity (order m; 2 for the exponential form) at level alpha.{p_end}
{phang2}2. If it is rejected, estimate the PSTR with r = 1.{p_end}
{phang2}3. Test no remaining heterogeneity, H0: r against H1: r + 1 (eq. 17 with r
transitions in the null model), at level tau{c 94}r alpha. If it is rejected, estimate the
additive PSTR with r + 1 transitions and repeat; stop at the first non-rejection or at
r = rmax.{p_end}

{pstd}
The levels are alpha, tau alpha, tau{c 94}2 alpha, ... for r = 0, 1, 2, ... transitions in the
null model; tau = 0.5 (Gonz{c a'}lez et al. 2005; Colletaz and Hurlin 2006). This follows
step 3 of the paper (the model with one transition is tested at tau alpha) and the
statements of Colletaz-Hurlin and Fouquau et al. that the level is reduced by tau at each
step. Step 4 of the 2017 revision writes tau{c 94}(r-1) alpha "when the model under the null
includes r transition functions", which disagrees with its step 3 by one power; the
reading adopted here is the one consistent with step 3 and with the applied papers. The
statistic is LM_F by default, as in the applied papers ({opt seqtest()} selects LM_chi2, HAC
LM_chi2 or HAC LM_F).

{pstd}
{bf:Choice of (m, r).} The paper gives no general test for m beyond the Ter{c a:}svirta
sequence. Colletaz and Hurlin (2006, Table 3) determine r(m) for each m and compare the pairs
(m, r(m)) by AIC and BIC. {cmd:switches(auto)} does this for m = 1, 2 with
AIC = ln(RSS/NT) + 2k/NT and BIC = ln(RSS/NT) + k ln(NT)/NT, k = number of estimated
parameters (slopes, gamma's and c's).

{pstd}
{bf:Covariance.} With theta = (b0, b1, gamma, c) and e{sub:it}(theta) the within residual,

{p 8 8 2}
V = H{c 94}(-1) S H{c 94}(-1),  H = sum{sub:it} [d e{sub:it} d e{sub:it}' + e{sub:it} d{c 94}2 e{sub:it}],
S = sum{sub:i} (sum{sub:t} e{sub:it} d e{sub:it})(sum{sub:t} e{sub:it} d e{sub:it})'

{pstd}
with analytic first and second derivatives of g with respect to gamma and c. This is the
cluster-robust estimator used by the R package PSTR. {opt vce(robust)} replaces S by
sum{sub:it} e{sub:it}{c 94}2 d e{sub:it} d e{sub:it}'. The covariance is reported in gamma
(not in ln gamma).


{marker lm}{...}
{title:3. Homogeneity tests (Section 3.1)}

{pstd}
The first-order Taylor expansion of g around gamma = 0 gives the auxiliary regression (4),
y{sub:it} = mu{sub:i} + b0*'x{sub:it} + b1*'z{sub:it}q + ... + bm*'z{sub:it}q{c 94}m + u*,
and H0*: b1* = ... = bm* = 0. With u{c 94}0 the within residuals of the linear model,
W = (z q, ..., z q{c 94}m), W~ and X~ within-transformed and sigma{c 94}2 = u{c 94}0'u{c 94}0/NT:

{p 8 8 2}
LM{sub:chi} = u{c 94}0'W~ Sigma{c 94}(-1) W~'u{c 94}0   (6)

{p 8 8 2}
Sigma{sub:ST} = sigma{c 94}2 [W~'W~ - W~'X~(X~'X~){c 94}(-1)X~'W~]   (7)

{p 8 8 2}
Sigma{sub:HAC} = [-W~'X~(X~'X~){c 94}(-1) : I] Delta [-W~'X~(X~'X~){c 94}(-1) : I]',
Delta = sum{sub:i} Z~{sub:i}'u{c 94}0{sub:i} u{c 94}0{sub:i}'Z~{sub:i},  Z = (X, W)   (8)

{pstd}
LM{sub:chi} ~ chi2(mk); LM{sub:F} = LM{sub:chi}(TN - N - k{sub:x} - mk)/(TN mk) ~
F(mk, TN - N - k{sub:x} - mk). With an unbalanced panel TN is the number of observations.

{pstd}
{bf:Sequence for m} (Ter{c a:}svirta 1994): in the regression with m = 3, H0_3: b3* = 0 is
tested with (z q, z q{c 94}2) in the null model; H0_2: b2* = 0 with z q in the null model;
H0_1: b1* = 0 against the linear model. m = 2 is selected when H0_2 is rejected most
strongly.

{pstd}
{bf:Pseudo-LRT} (Colletaz and Hurlin 2006, eq. 26). With SSR{sub:0} the RSS of the null
model and SSR{sub:1} that of the auxiliary regression,

{p 8 8 2}
LRT = TN ln(SSR{sub:0}/SSR{sub:1}) = -TN ln(1 - LM{sub:chi}/TN) ~ chi2(mk),

{pstd}
because LM{sub:chi} = TN (SSR{sub:0} - SSR{sub:1})/SSR{sub:0} when sigma{c 94}2 =
SSR{sub:0}/TN. It is reported in columns 13-14 of every results matrix.

{pstd}
Note on eq. (26). Colletaz and Hurlin print LRT = -2[log(SSR{sub:1}) - log(SSR{sub:0})]. With the
Gaussian log likelihood concentrated in sigma{c 94}2, -(TN/2) ln(SSR/TN) + const, minus twice the
difference of the log likelihoods is TN ln(SSR{sub:0}/SSR{sub:1}); the printed formula omits the
factor TN/2 and, read literally, would not have a chi2(mk) distribution. {cmd:xtpstr} reports
the likelihood-ratio form above, which is chi2(mk) under H0 and is asymptotically equivalent
to LM{sub:chi}.

{pstd}
{bf:Logistic or exponential: Escribano and Jord{c a'} (1999)} ({cmd:xtpstrtest, ej}). The
auxiliary regression of order 4, W = (z q, z q{c 94}2, z q{c 94}3, z q{c 94}4), gives three
tests: NL4, all four blocks against the linear model (homogeneity); H0{sub:EL}, the even
blocks (q{c 94}2, q{c 94}4) given the odd ones; H0{sub:LL}, the odd blocks (q, q{c 94}3) given
the even ones. If the even blocks are rejected more strongly (smaller p-value; ties broken
by the larger statistic) the exponential form is chosen, otherwise the logistic one
(Section 4.2 of the paper). The rule is not invariant to a shift of q: the expansion of
the exponential function contains odd powers of q weighted by c, so when c is far from 0
the odd terms are large and the logistic form tends to be chosen. Centre q (for example at
its mean) before applying the rule; the estimation itself is shift-invariant.


{marker eval}{...}
{title:4. Evaluation tests (Section 3.3)}

{pstd}
Both tests use (6)-(8) with u{c 94}0 replaced by the PSTR residuals, sigma{c 94}2 by
RSS/NT, and X~ by V~, where

{p 8 8 2}
v{sub:it} = (x{sub:it}', z{sub:it}'g{sub:it}, (dg/dgamma) z{sub:it}'b1, (dg/dc') z{sub:it}'b1)'.

{pstd}
{bf:Parameter constancy (15).} W = (x', z'g) (x) s{sub:t}, s{sub:t} = (t/T, ..., (t/T){c 94}h)'.
The time dummies are not interacted with t/T (they would be collinear with the time
effects).

{pstd}
{bf:No remaining heterogeneity (17).} W = (z q2, ..., z q2{c 94}m), where q2 is the
candidate variable of the second transition.

{pstd}
F versions use df2 = TN - N - cols(V) - cols(W), which equals the degrees of freedom given
in the paper for (15) and (17). With r transitions V contains the derivative columns of
every transition, and (15) interacts every z g{sub:j} with s{sub:t}.

{pstd}
{bf:Common transition across regressors} ({cmd:estat homtrans}; Demetrescu, Leppin and Reitz
2021, eq. 9, panel version). H0: every regressor in z switches with the same
(gamma{sub:j}, c{sub:j}). Under H1 regressor k has its own (gamma{sub:jk}, c{sub:jk}). The
score of the extra parameters at H0 is spanned by

{p 8 8 2}
W = [ b{sub:jk} z{sub:k,it} dg{sub:j}/dgamma,  b{sub:jk} z{sub:k,it} dg{sub:j}/dc' ],   k = 1, ..., k{sub:z} - 1,

{pstd}
(the last regressor is the reference), and the test is (6)-(8) with the PSTR residuals and
V as above; df = r (k{sub:z} - 1)(1 + m). WB and WCB versions are available.

{pstd}
{bf:Serial correlation} ({cmd:estat serial}). The first differences of the PSTR residuals,
de{sub:it}, are regressed on the first differences of the gradient columns V (which removes
the estimation effect, as in Eitrheim and Ter{c a:}svirta 1996) and on de{sub:i,t-1}. Under
H0 of no serial correlation in u, the coefficient of de{sub:i,t-1} is -0.5 (Wooldridge 2002,
Chapter 10). The statistic is F = [(rho + 0.5)/se(rho)]{c 94}2 ~ F(1, N - 1) with a
cluster-robust se by unit. Only observations with two consecutive predecessors are used,
so unbalanced panels and gaps are allowed.

{pstd}
{bf:Cross-section dependence} ({cmd:estat csd}). Pesaran's (2015) CD statistic on the PSTR
residuals, CD = sqrt(2/[N(N-1)]) sum{sub:i<j} sqrt(T{sub:ij}) rho{sub:ij}, computed over the
common periods T{sub:ij} >= 3 of each pair (unbalanced version), with the average and
the average absolute correlation (Omay and Kan 2010 use it to motivate a CSD-robust PSTR).
CD ~ N(0, 1) under weak dependence. Period dummies ({opt timefe}) remove a common factor
with equal loadings, which the test illustrates in Section 7.

{marker deriv}{...}
{title:4b. Derivatives of the transition functions}

{pstd}
With s = prod{sub:l}(q - c{sub:l}) for the logistic and d = q - c, s = d{c 94}2,
e = 1 - g = exp(-gamma s) for the exponential function:

{p2colset 8 30 32 2}{...}
{p2col:{bf:derivative}}{bf:logistic}  /  {bf:exponential}{p_end}
{p2col:dg/dgamma}g(1 - g) s   /   e s{p_end}
{p2col:dg/dc{sub:j}}-gamma g(1 - g) prod{sub:l!=j}(q - c{sub:l})   /   -2 gamma d e{p_end}
{p2col:d2g/dgamma2}g(1 - g)(1 - 2g) s{c 94}2   /   -e s{c 94}2{p_end}
{p2col:d2g/dgamma dc}(1 - 2g)(dg/dc) s - g(1 - g) prod{sub:l!=j}(q - c{sub:l})   /   2 d e (gamma s - 1){p_end}
{p2col:d2g/dc2}see _pst_gder   /   2 gamma e (1 - 2 gamma s){p_end}
{p2colreset}{...}

{pstd}
They enter the gradient V of the evaluation tests, the Hessian of the sandwich covariance
and the delta-method bands of {cmd:xtpstrplot coef}. The exponential derivatives were
checked against numerical derivatives.

{pstd}
{bf:Option rcompat} reproduces the construction in the R package PSTR 2.0.0, which differs
from the paper: V = (x, z g, D{sub:i} z'b1) with one column per unit instead of the
derivative columns, and W = (x, z g) times t/T or q2 (time dummies included). The
standard LM statistics then agree with R. For parameter constancy the HAC statistic can
differ: the time-dummy interactions make the HAC matrix singular, and R inverts it from its
singular values without a tolerance, whereas {cmd:xtpstr} uses a generalised inverse.


{marker boot}{...}
{title:5. Wild and wild cluster bootstrap (Section 4.2)}

{pstd}
Homogeneity: y* = (fitted linear FE model) + w u{c 94}0; the linear model is re-estimated and
LM{sub:chi} recomputed. Evaluation: y* = (fitted PSTR) + w u; the PSTR is re-estimated
(starting from the estimates), V is rebuilt and LM{sub:chi} recomputed. w is drawn per
observation (WB) or per unit (WCB, Cameron, Gelbach and Miller 2008) from the Rademacher,
Mammen or Webb distribution. p = #{c -(}LM* >= LM{c )-}/B. This follows the R package PSTR.


{marker map}{...}
{title:6. Step-to-equation map}

{p2colset 8 36 38 2}{...}
{p2col:{bf:Mata function}}{bf:paper}{p_end}
{p2col:_pst_gf, _pst_s}transition function, eq. (2); exponential (Ter{c a:}svirta 1994){p_end}
{p2col:_pst_gder}first and second derivatives, Section 4b above{p_end}
{p2col:_pst_within}within transformation M{sub:mu}, Sections 3.1-3.2{p_end}
{p2col:_pst_xx, _pst_ssr}concentrated RSS, eqs. (10)-(11), additive model (3){p_end}
{p2col:_pst_gridone, _pst_gridk}grid of starting values, Section 3.2{p_end}
{p2col:_pst_estimate}NLS in ln(gamma); transitions added one at a time, Section 3.3.3{p_end}
{p2col:_pst_refine}refinement for r >= 2 (Hansen 1999, Sec. 3.3; Bai 1997){p_end}
{p2col:_pst_order}order of exchangeable transitions (same q) by c{p_end}
{p2col:_pst_sandwich}cluster-robust sandwich covariance{p_end}
{p2col:_pst_lm}eqs. (6), (7), (8), the F version and the pseudo-LRT{p_end}
{p2col:_pst_lintest}auxiliary regression (4), the sequence for m, Escribano-Jord{c a'}{p_end}
{p2col:_pst_vmat, _pst_wmat}V and W of eqs. (15) and (17){p_end}
{p2col:_pst_evaltest}evaluation tests, Section 3.3{p_end}
{p2col:_pst_homtrans}common transition, Demetrescu et al. (2021), eq. (9){p_end}
{p2col:_pst_serial}serial correlation (Wooldridge 2002; Eitrheim-Ter{c a:}svirta 1996){p_end}
{p2col:_pst_cd}Pesaran (2015) CD on the residuals{p_end}
{p2col:_pst_bootlin, _pst_booteval}WB and WCB, Section 4.2{p_end}
{p2col:_pst_profile}concentrated RSS profiles of transition j (graphs){p_end}
{p2colreset}{...}


{marker validation}{...}
{title:7. Validation against the R package PSTR 2.0.0}

{pstd}
Data: {cmd:Hansen99} from the R package (560 firms, 14 years), regressors {cmd:vala debta cfa sales}
and the 13 year dummies, transition variable {cmd:vala}. {cmd:xtpstr} was evaluated at the
point returned by R ({cmd:from(0.63002146351639 -1.35594952030849e-06) fixed}).

{p2colset 8 44 60 2}{...}
{p2col:{bf:quantity}}{bf:R PSTR}{bf:   xtpstr}{p_end}
{p2col:RSS}14.50105611   14.50105600{p_end}
{p2col:b0(vala)}0.1149534989   0.1149534995{p_end}
{p2col:se(gamma)}0.1032905724   0.1032905810{p_end}
{p2col:se(c)}0.7258640880   0.7258641576{p_end}
{p2col:LM_chi homogeneity, q = vala, m = 1}125.2509272   125.2509316{p_end}
{p2col:LM_F}28.99223471   28.99223572{p_end}
{p2col:HAC LM_chi}30.03303786   30.03303747{p_end}
{p2col:sequence, q = vala, m = 2}93.68022126   93.68021862{p_end}
{p2col:constancy LM_chi (rcompat)}60.87359329   60.87359651{p_end}
{p2col:remaining LM_chi (rcompat)}189.5290000   189.5290045{p_end}
{p2col:remaining HAC LM_chi (rcompat)}79.96377697   79.96378027{p_end}
{p2colreset}{...}

{pstd}
The agreement is to 7-8 significant digits. All 24
homogeneity statistics (4 candidates x 3 orders) and the 12 sequence statistics agree
likewise. The validation scripts are {cmd:validation/r_reference.R} and
{cmd:validation/test_engine.do} in the source repository. These numbers are unchanged in
version 1.1.0.

{pstd}
{bf:Recovery of known parameters (version 1.1.0, {cmd:validation/test_v11.do}).}
Data are simulated as in Section 4 of Gonzalez et al. (2017) (AR(1) regressors and transition
variable, unit fixed effects with standard deviation 10, N(0, 1) errors, T = 10).

{p2colset 8 46 48 2}{...}
{p2col:{bf:design}}{bf:truth / estimate}{p_end}
{p2col:ESTR, N = 200: x1, x2 switch with 1 - exp(-2(q - 3.5){c 94}2)}c = 3.5 / 3.482; RSS 1768.68 against 1867.08 for the LSTR{p_end}
{p2col:EJ rule, q centred at its mean}selects the exponential function{p_end}
{p2col:r = 2, opposite signs, N = 400: b = (1.5, -1.5), c = (2.8, 4.2)}b = (1.547, -1.471), c = (2.767, 4.221){p_end}
{p2col:  sequence, {cmd:transitions(auto)}}p = 2e-10 (r = 0, level .05), 7e-24 (r = 1, level .025), .996 (r = 2, level .0125): r = 2{p_end}
{p2col:r = 2, same sign, N = 250: b = (0.8, 0.8), c = (2.9, 4.1)}c = (2.865, 4.169), RSS 2369.147 (= NLS started at the truth){p_end}
{p2col:  sequential start of version 1.1.0 beta}c = (3.71, 3.64), RSS 2378.43 (local minimum; fixed by the joint grid){p_end}
{p2col:switching intercept, N = 200: 1.5}1.572{p_end}
{p2col:AR(1) errors, rho = 0.6: {cmd:estat serial}}F = 214.7, p < .0001{p_end}
{p2col:common shock f_t: {cmd:estat csd}}CD = 290.1, p < .0001; with {cmd:timefe} CD = -2.06{p_end}
{p2colreset}{...}

{pstd}
In the same-sign design the two logistic steps lie two standard deviations of q apart and
blur into one smooth step: the remaining-heterogeneity test after r = 1 does not reject
(HAC p = .86), so {cmd:transitions(auto)} correctly stops at r = 1 there, and the
r = 2 fit is shown only to check that the estimator reaches the global minimum. The size and
power of {cmd:estat homtrans}, {cmd:estat serial} and {cmd:estat csd} over Monte Carlo
replications are reported in {cmd:MONTECARLO_RESULTS.md}.


{marker hansen}{...}
{title:8. A note on the Hansen99 example}

{pstd}
In the example of the R package (vignette), {cmd:EstPSTR} returns exactly its starting values
(gamma = exp(-0.462) = 0.630, c = 0): the L-BFGS-B optimiser stops at once because the
objective is scaled by 1/NT. With the package's default starting values it returns
gamma = 11.93, c = 0.67 with a larger RSS (14.740) than at its own vignette point (14.501).

{pstd}
The concentrated RSS on these data decreases monotonically as c moves to the lower end of
Tobin's Q (see {cmd:xtpstrplot profile}). With the locations restricted to the data range,
{cmd:xtpstr} finds gamma = 0.620 and c = 0.021, the minimum of q: the transition is not well
identified. The values in Table 11 of the paper (gamma = 4.95, c = 0.49) give RSS = 14.650 on
these data and are not a minimum of (11); the data set used in the paper differs from the
one distributed with the R package (variable construction and lags). The example therefore
illustrates the tools, not a replication of Table 11.


{marker limits}{...}
{title:9. What is not implemented}

{pstd}
The PSTR of the paper is static with exogenous regressors and transition variable.
Not covered: endogeneity, a lagged dependent variable (dynamic PSTR by GMM, Gorgens,
Skeels and Wurtz 2009), cross-section dependence in the estimator (CCE, Hacioglu Hoke and
Kapetanios 2021; {cmd:estat csd} only tests for it), covariate-dependent locations (Yang,
Xie and Yao 2026), the estimation of regressor-specific transition functions
({cmd:estat homtrans} only tests for them), the exponential form with m = 2, and more than
four transitions. These are planned as later versions.

{pstd}
Additive models with several transitions in the same q are only well identified when
the locations are well separated relative to the spread of q and the steps are large
relative to the noise. Check the profiles of every transition
({cmd:xtpstrplot profile, transition(#)}) and compare the RSS with that of r - 1
transitions; {cmd:from()} allows other starting values.


{marker refs}{...}
{title:References for v1.1}

{phang}Bai, J. 1997. Estimating multiple breaks one at a time. {it:Econometric Theory} 13: 315-352.
{browse "https://doi.org/10.1017/S0266466600005831":doi:10.1017/S0266466600005831}{p_end}
{phang}Colletaz, G. and C. Hurlin. 2006. Threshold effects in the public capital productivity: an
international panel smooth transition approach. Working paper, LEO, Universit{c e'} d'Orl{c e'}ans;
HAL halshs-00008056.{p_end}
{phang}Demetrescu, M., J. S. Leppin and S. Reitz. 2021. Homogeneous vs. heterogeneous transition
functions in panel smooth transition regressions. {it:Econometric Reviews} 40: 177-196.
{browse "https://doi.org/10.1080/07474938.2020.1773666":doi:10.1080/07474938.2020.1773666}{p_end}
{phang}Eitrheim, {c O/}. and T. Ter{c a:}svirta. 1996. Testing the adequacy of smooth transition
autoregressive models. {it:Journal of Econometrics} 74: 59-75.
{browse "https://doi.org/10.1016/0304-4076(95)01751-8":doi:10.1016/0304-4076(95)01751-8}{p_end}
{phang}Escribano, A. and O. Jord{c a'}. 1999. Improved testing and specification of smooth
transition regression models. In {it:Nonlinear Time Series Analysis of Economic and Financial
Data}, ed. P. Rothman, 289-319. Boston: Kluwer.
{browse "https://doi.org/10.1007/978-1-4615-5129-4_14":doi:10.1007/978-1-4615-5129-4_14}{p_end}
{phang}Fouquau, J., C. Hurlin and I. Rabaud. 2008. The Feldstein-Horioka puzzle: a panel smooth
transition regression approach. {it:Economic Modelling} 25: 284-299.
{browse "https://doi.org/10.1016/j.econmod.2007.06.008":doi:10.1016/j.econmod.2007.06.008}{p_end}
{phang}Hansen, B. E. 1999. Threshold effects in non-dynamic panels: estimation, testing, and
inference. {it:Journal of Econometrics} 93: 345-368.
{browse "https://doi.org/10.1016/S0304-4076(99)00025-1":doi:10.1016/S0304-4076(99)00025-1}{p_end}
{phang}Omay, T. and E. {c O:}. Kan. 2010. Re-examining the threshold effects in the
inflation-growth nexus with cross-sectionally dependent non-linear panel: evidence from six
industrialized economies. {it:Economic Modelling} 27: 996-1005.
{browse "https://doi.org/10.1016/j.econmod.2010.04.011":doi:10.1016/j.econmod.2010.04.011}{p_end}
{phang}Pesaran, M. H. 2015. Testing weak cross-sectional dependence in large panels.
{it:Econometric Reviews} 34: 1089-1117.
{browse "https://doi.org/10.1080/07474938.2014.956623":doi:10.1080/07474938.2014.956623}{p_end}
{phang}Wooldridge, J. M. 2002. {it:Econometric Analysis of Cross Section and Panel Data}.
Cambridge, MA: MIT Press.{p_end}


{title:Author}

{pstd}
Dr Merwan Roudane{break}
merwanroudane920@gmail.com{break}
{browse "https://github.com/merwanroudane":github.com/merwanroudane}
{p_end}
