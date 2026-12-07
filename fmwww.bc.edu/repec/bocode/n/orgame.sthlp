{smcl}
{* *! version 1.1.2  02dec2026}{...}
{vieweralsosee "orip" "help orip"}{...}
{vieweralsosee "orgoal" "help orgoal"}{...}
{viewerjumpto "Syntax" "orgame##syntax"}{...}
{viewerjumpto "Description" "orgame##description"}{...}
{viewerjumpto "Options" "orgame##options"}{...}
{viewerjumpto "Methods" "orgame##methods"}{...}
{viewerjumpto "Robustness" "orgame##robust"}{...}
{viewerjumpto "Examples" "orgame##examples"}{...}
{viewerjumpto "Stored results" "orgame##results"}{...}
{viewerjumpto "Author" "orgame##author"}{...}
{title:Title}

{phang}
{bf:orgame} {hline 2} Game theory for two-player matrix games: saddle points, dominance,
mixed strategies, graphical solution and Nash equilibria, shown step by step


{marker syntax}{...}
{title:Syntax}

{pstd}Payoffs stored in a Stata matrix (rows = strategies of the row player)

{p 8 16 2}
{cmd:orgame} {cmd:,} {opt m:atrix(matname)} [{opt bm:atrix(matname)} {it:options}]

{pstd}Payoffs stored in the data (each observation = a row strategy, each variable = a column strategy)

{p 8 16 2}
{cmd:orgame} {varlist} {ifin} [{cmd:,} {opt bv:ars(varlist)} {opt row:id(varname)} {it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Game}
{synopt:{opt m:atrix(matname)}}payoffs to the row player; alone, this defines a zero-sum game{p_end}
{synopt:{opt bm:atrix(matname)}}payoffs to the column player; makes the game a bimatrix (non-zero-sum) game{p_end}
{synopt:{opt bv:ars(varlist)}}column player's payoffs held in variables (bimatrix game){p_end}
{synopt:{opt row:id(varname)}}variable that labels the row strategies (with a {it:varlist}){p_end}
{synopt:{opt rl:abels(list)}}labels for the row strategies{p_end}
{synopt:{opt cl:abels(list)}}labels for the column strategies{p_end}
{synopt:{opt rp:layer(text)}}name of the row player; default {it:Row player}{p_end}
{synopt:{opt cp:layer(text)}}name of the column player; default {it:Column player}{p_end}

{syntab:Solution}
{synopt:{opt dom:inance(rule)}}{cmd:auto} (default), {cmd:weak}, {cmd:strict} or {cmd:none}{p_end}
{synopt:{opt met:hod(name)}}bimatrix games: {cmd:auto} (default), {cmd:enum}, {cmd:lh} or {cmd:both}{p_end}
{synopt:{opt steps}}show the indifference conditions behind every mixed equilibrium{p_end}
{synopt:{opt tab:leau}}show every simplex tableau of the linear programme (zero-sum){p_end}
{synopt:{opt gr:aph}}draw the graphical solution of a 2 x n or m x 2 zero-sum game{p_end}
{synopt:{opt maxenum(#)}}maximum number of support pairs to enumerate; default 1,000,000{p_end}
{synopt:{opt lhst:arts(#)}}number of Lemke-Howson starting labels; default m+n if m+n <= 40, else 10{p_end}
{synopt:{opt lhmaxp:iv(#)}}pivot limit for each Lemke-Howson path; default 5000 + 10(m+n){p_end}
{synopt:{opt lhti:me(#)}}time budget in seconds for the Lemke-Howson stage; default 60 (0 = none){p_end}
{synopt:{opt maxne(#)}}maximum number of equilibria stored; default 1,000{p_end}
{synopt:{opt maxit:er(#)}}iteration limit for the simplex method; default 50(m+n)+100{p_end}
{synopt:{opt maxd:isplay(#)}}largest table or list printed in full; default 30{p_end}
{synopt:{opt sav:ing(filename[, replace])}}save strategies and probabilities (or all equilibria) as a dataset{p_end}
{synopt:{opt tol:erance(#)}}numerical tolerance; default 1e-9{p_end}
{synopt:{opt f:ormat(%fmt)}}display format; default {cmd:%9.4f}{p_end}
{synopt:{it:twoway_options}}options passed to {helpb twoway} with {opt graph}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:orgame} solves two-person games in normal (matrix) form and prints each stage of
the solution as it would be worked by hand in an operations research or game theory course.

{pstd}
{bf:Zero-sum games} (only {opt matrix()} or a {it:varlist} given). The entries are gains to the row
player and losses to the column player. {cmd:orgame}

{phang2}1. computes row minima and column maxima, the maximin and minimax values, and reports every saddle point;{p_end}
{phang2}2. if there is no saddle point, removes dominated rows and columns one at a time, printing each removal and the reduced game;{p_end}
{phang2}3. for a 2 x 2 reduced game, applies the algebraic (formula) method;{p_end}
{phang2}4. solves any m x n game exactly by linear programming (simplex method), with the column player's problem as the primal and the row player's optimal mix read from the dual values;{p_end}
{phang2}5. verifies the solution by listing the expected payoff of every pure strategy against the opponent's optimal mix;{p_end}
{phang2}6. with {opt graph}, draws the graphical solution of a 2 x n or m x 2 game (lower or upper envelope).{p_end}

{pstd}
{bf:Bimatrix (non-zero-sum) games} ({opt bmatrix()} or {opt bvars()} given). {cmd:orgame}

{phang2}1. lists the best responses of each player and every pure-strategy Nash equilibrium;{p_end}
{phang2}2. performs iterated elimination of dominated strategies;{p_end}
{phang2}3. finds the mixed-strategy Nash equilibria by support enumeration, solving the indifference conditions for every pair of equal-size supports and keeping those that are best responses to each other.{p_end}

{pstd}
Because all heavy computation is done in Mata, large payoff matrices (for example strategy sets
built from firm-, sector- or country-level data held in the dataset) can be analysed directly.


{marker options}{...}
{title:Options}

{phang}
{opt dominance(rule)} sets how dominated strategies are removed. {cmd:auto} uses {cmd:weak} for zero-sum
and {cmd:strict} for bimatrix games and skips the step for very large games (m n (m + n) > 2e8),
where it would cost more than it saves. {cmd:weak} removes a strategy
when another is at least as good against every opponent strategy; this preserves the value of a
zero-sum game. {cmd:strict} requires strict improvement everywhere and preserves every Nash
equilibrium of a bimatrix game. {cmd:none} skips this step.

{phang}
{opt method(name)} chooses how mixed equilibria of bimatrix games are found. {cmd:enum} (support
enumeration) finds all equilibria of nondegenerate games but its cost grows exponentially;
{cmd:lh} runs the Lemke-Howson complementary pivoting algorithm (with a lexicographic ratio test
against degeneracy) from several dropped labels, which handles large games and always finds at
least one equilibrium; {cmd:both} runs both; {cmd:auto} uses {cmd:enum} when the number of
support pairs is at most {opt maxenum()} and {cmd:lh} otherwise. Every equilibrium reported is
verified, and {cmd:r(maxregret)} gives the largest gain any player could obtain by deviating.
For games with more than 40 strategies in total, one progress line is printed per path. Paths
start from the column player's labels first. In highly degenerate games (for example payoffs
with many ties) some paths can be very long; {opt lhmaxpiv()} stops such a path and moves to the
next starting label, and {opt lhtime()} caps the total time of the stage.

{phang}
{opt maxenum(#)} caps the number of support pairs examined, sum over k of C(m,k)C(n,k) for the
(reduced) bimatrix game.

{phang}
{opt saving(filename[, replace])} writes the results to a Stata dataset: for zero-sum games one
row per strategy with its optimal probability and expected payoff; for bimatrix games one row per
equilibrium and strategy played with positive probability.

{phang}
{opt graph} is available for zero-sum games without a saddle point whose reduced game has two rows
or two columns. The horizontal axis is the probability that the player with two strategies plays
the first of them.


{marker methods}{...}
{title:Methods and formulas}

{pstd}
Zero-sum games. Let A (m x n) be the payoff matrix and k a constant making A + k positive. The
column player solves max sum_j Y_j subject to (A + k)Y <= 1, Y >= 0. If z* is the optimum, the
value is v = 1/z* - k, the column strategy is y = Y/z*, and the row strategy is x_i = u_i/z*,
where u_i is the dual value (shadow price) of row i in the final tableau.

{pstd}
2 x 2 games without a saddle point, with payoffs a b / c d:
p = (d - c)/(a + d - b - c), q = (d - b)/(a + d - b - c), v = (ad - bc)/(a + d - b - c).

{pstd}
Bimatrix games. For supports I (rows) and J (columns) of equal size, the column mix y solves
A[I,J]y = u1, 1'y = 1 and the row mix x solves B[I,J]'x = w1, 1'x = 1. The pair (x, y) is an
equilibrium when x, y >= 0, Ay <= u1 and x'B <= w1'. This finds every equilibrium of a
nondegenerate game; for degenerate games, equilibria that form a continuum are represented by
their extreme points.


{marker robust}{...}
{title:Version control, big data and robustness}

{pstd}
{bf:Version control.} The command and its Mata code run under {cmd:version 15.0} and use only
documented Stata and Mata features, so results are reproduced exactly in Stata 15 and in every
later release. {cmd:r(version)} and {cmd:r(cmdline)} record the version of the command and the
call that produced the results.

{pstd}
{bf:Big data.} When the model is held in the dataset, it is read directly into Mata with
{cmd:st_data()}, so neither {cmd:matsize} nor Stata's matrix-size limit applies. Results too large to
post as {cmd:r()} matrices are reported with a note and can be written to a Stata dataset with
{opt saving()}. Long listings are capped by {opt maxdisplay()} and computations are vectorised.

{pstd}
{bf:Robustness.} The simplex method switches to Bland's anti-cycling rule after half of its iteration
budget ({opt maxiter()}); rows are scaled to unit maximum and empty rows are checked
before solving (unless tableaux are requested, in which case the textbook form is kept); tiny
round-off values are cleaned after every pivot; labels are converted into valid, unique names; and
every reported solution is checked against the original constraints or equilibrium conditions.

{marker examples}{...}
{title:Examples}

{pstd}Zero-sum game without a saddle point (2 x 4), with graphical solution{p_end}
{phang2}{cmd:. matrix G = (2, 2, 3, -2 \ 4, 3, 2, 6)}{p_end}
{phang2}{cmd:. matrix rownames G = A1 A2}{p_end}
{phang2}{cmd:. matrix colnames G = B1 B2 B3 B4}{p_end}
{phang2}{cmd:. orgame, matrix(G) graph}{p_end}

{pstd}Zero-sum game with a saddle point{p_end}
{phang2}{cmd:. matrix S = (1, 3, 1 \ 0, -4, -3 \ 1, 5, -1)}{p_end}
{phang2}{cmd:. orgame, matrix(S)}{p_end}

{pstd}Rock-paper-scissors, showing every simplex tableau{p_end}
{phang2}{cmd:. matrix R = (0, -1, 1 \ 1, 0, -1 \ -1, 1, 0)}{p_end}
{phang2}{cmd:. orgame, matrix(R) rlabels(Rock Paper Scissors) clabels(Rock Paper Scissors) tableau}{p_end}

{pstd}Battle of the sexes (bimatrix){p_end}
{phang2}{cmd:. matrix A = (2, 0 \ 0, 1)}{p_end}
{phang2}{cmd:. matrix B = (1, 0 \ 0, 2)}{p_end}
{phang2}{cmd:. orgame, matrix(A) bmatrix(B) rlabels(Opera Football) clabels(Opera Football) steps}{p_end}

{pstd}A large random game held in the data, solved by Lemke-Howson and saved{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. set obs 300}{p_end}
{phang2}{cmd:. set seed 2026}{p_end}
{phang2}{cmd:. forvalues j = 1/200 {c -(}}{p_end}
{phang2}{cmd:.     generate a`j' = runiformint(0, 99)}{p_end}
{phang2}{cmd:. {c )-}}{p_end}
{phang2}{cmd:. forvalues j = 1/200 {c -(}}{p_end}
{phang2}{cmd:.     generate b`j' = runiformint(0, 99)}{p_end}
{phang2}{cmd:. {c )-}}{p_end}
{phang2}{cmd:. orgame a1-a200, bvars(b1-b200) method(lh) lhstarts(3) saving(ne300x200, replace)}{p_end}
{pstd}(Variable ranges such as {cmd:a1-a200} follow the order of the variables in the dataset, which is why
all a-variables are created before the b-variables.){p_end}

{pstd}Payoffs held in the dataset{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. input str8 firm lowA highA lowB highB}{p_end}
{phang2}{cmd:  "Low"  3 0 3 5}{p_end}
{phang2}{cmd:  "High" 5 1 0 1}{p_end}
{phang2}{cmd:  end}{p_end}
{phang2}{cmd:. orgame lowA highA, bvars(lowB highB) rowid(firm) clabels(Low High)}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}Zero-sum games:{p_end}
{synoptset 20 tabbed}{...}
{synopt:{cmd:r(value)}}value of the game{p_end}
{synopt:{cmd:r(maximin)}}lower value (maximin){p_end}
{synopt:{cmd:r(minimax)}}upper value (minimax){p_end}
{synopt:{cmd:r(saddle)}}1 if a saddle point exists{p_end}
{synopt:{cmd:r(x)}}optimal mixed strategy of the row player{p_end}
{synopt:{cmd:r(y)}}optimal mixed strategy of the column player{p_end}
{synopt:{cmd:r(reduced)}}game after dominance{p_end}

{pstd}Bimatrix games:{p_end}
{synopt:{cmd:r(n_ne)}}number of Nash equilibria found{p_end}
{synopt:{cmd:r(n_pure)}}number of pure-strategy equilibria{p_end}
{synopt:{cmd:r(maxregret)}}largest regret over the equilibria reported (0 = exact){p_end}
{synopt:{cmd:r(method)}}method used ({cmd:enum}, {cmd:lh} or {cmd:both}){p_end}
{synopt:{cmd:r(ne)}}one row per equilibrium: x (m), y (n), payoff to row, payoff to column{p_end}
{synopt:{cmd:r(reduced)}}row player's payoffs after dominance{p_end}

{pstd}Both:{p_end}
{synopt:{cmd:r(rows)}, {cmd:r(cols)}}numbers of strategies{p_end}
{synopt:{cmd:r(type)}}{cmd:zero-sum} or {cmd:bimatrix}{p_end}
{synopt:{cmd:r(dominance)}}dominance rule used{p_end}
{synopt:{cmd:r(source)}}{cmd:matrix} or {cmd:data}{p_end}
{synopt:{cmd:r(version)}, {cmd:r(cmdline)}}version of {cmd:orgame} and the command as typed{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}


{title:Also see}

{psee}
{helpb orip}, {helpb orgoal}
{p_end}
