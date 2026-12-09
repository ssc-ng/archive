{smcl}
{* *! version 1.0.0  07dec2026}{...}
{vieweralsosee "orgame" "help orgame"}{...}
{vieweralsosee "orip" "help orip"}{...}
{vieweralsosee "orgoal" "help orgoal"}{...}
{viewerjumpto "Syntax" "orgamen##syntax"}{...}
{viewerjumpto "Description" "orgamen##description"}{...}
{viewerjumpto "normal" "orgamen##normal"}{...}
{viewerjumpto "tree" "orgamen##tree"}{...}
{viewerjumpto "coop" "orgamen##coop"}{...}
{viewerjumpto "voting" "orgamen##voting"}{...}
{viewerjumpto "oligopoly" "orgamen##oligopoly"}{...}
{viewerjumpto "bargain" "orgamen##bargain"}{...}
{viewerjumpto "evolve" "orgamen##evolve"}{...}
{viewerjumpto "Robustness" "orgamen##robust"}{...}
{viewerjumpto "Examples" "orgamen##examples"}{...}
{viewerjumpto "Stored results" "orgamen##results"}{...}
{viewerjumpto "References" "orgamen##references"}{...}
{viewerjumpto "Author" "orgamen##author"}{...}
{title:Title}

{phang}
{bf:orgamen} {hline 2} Multi-player game theory: n-player strategic games, sequential games,
cooperative games, weighted voting, oligopoly, bargaining and evolutionary games


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}{cmd:orgamen normal} {it:stratvars} {ifin} {cmd:,} {opt p:ayoffs(payvars)} [{it:options}]{p_end}
{p 8 16 2}{cmd:orgamen tree} {ifin} {cmd:,} {opt node(var)} {opt par:ent(var)} {opt mov:er(var)} {opt p:ayoffs(payvars)} [{it:options}]{p_end}
{p 8 16 2}{cmd:orgamen coop} {it:membervars} {ifin} {cmd:,} {opt v:alue(var)} [{it:options}]{p_end}
{p 8 16 2}{cmd:orgamen voting} {it:weightvar} {ifin} {cmd:,} {opt q:uota(#)} [{it:options}]{p_end}
{p 8 16 2}{cmd:orgamen oligopoly} {it:costvar} {ifin} {cmd:,} {opt a(#|var)} {opt b(#|var)} [{it:options}]{p_end}
{p 8 16 2}{cmd:orgamen bargain} {it:payvars} {ifin} [{cmd:,} {it:options}]{p_end}
{p 8 16 2}{cmd:orgamen evolve} [{it:payvars}] {ifin} [{cmd:,} {opt m:atrix(name)} {it:options}]{p_end}

{pstd}
Every subcommand reads its game from the data (one row per strategy profile, node, coalition,
voter, firm or outcome), so games built from organisational, sectoral or national data can be
analysed directly. All subcommands accept {opt maxd:isplay(#)} (largest table printed, default
30), {opt f:ormat(%fmt)} (default {cmd:%9.4f}) and {opt sav:ing(filename[, replace])}.


{marker description}{...}
{title:Description}

{pstd}
{cmd:orgamen} extends {helpb orgame} (two-player matrix games) to games with any number of players
and to the main families of multi-player games used in economics, management, political science
and the environmental and development fields. Each subcommand prints its work step by step.


{marker normal}{...}
{title:orgamen normal: n-player strategic (normal-form) games}

{pstd}
{it:stratvars} holds one variable per player giving that player's strategy (numeric or string);
{opt payoffs()} holds one payoff variable per player in the same order. The data must contain
exactly one row for every combination of strategies. {cmd:orgamen normal} reports

{phang2}1. every pure-strategy Nash equilibrium (best-response check for every player);{p_end}
{phang2}2. iterated elimination of dominated strategies;{p_end}
{phang2}3. each player's security level (maxmin) and pure minmax, the social optimum, and whether pure equilibria are Pareto-dominated;{p_end}
{phang2}4. whether the game is an exact potential game (Monderer and Shapley 1996), with the potential maximiser;{p_end}
{phang2}5. mixed-strategy equilibria, found by a support search ordered by support size (Porter, Nudelman and Shoham 2008), solving each player's indifference conditions by Newton's method; every equilibrium is verified by its regret;{p_end}
{phang2}6. with {opt repeated}, the smallest discount factor at which a target profile is sustained by grim-trigger strategies, using Nash reversion and minmax punishment;{p_end}
{phang2}7. total payoffs in equilibrium and the prices of anarchy and stability.{p_end}

{synoptset 24}{...}
{synopt:{opt nam:es(list)}}player names; default the strategy variable names{p_end}
{synopt:{opt mix:ed(auto|all|none)}}{cmd:auto} stops after {opt maxne()} equilibria, {cmd:all} searches every support, {cmd:none} skips mixed strategies{p_end}
{synopt:{opt dom:inance(strict|weak|none)}}dominance rule; default {cmd:strict} (keeps every equilibrium){p_end}
{synopt:{opt maxenum(#)}}support profiles examined at most; default 100,000{p_end}
{synopt:{opt maxne(#)}}equilibria stored at most; default 100{p_end}
{synopt:{opt mtime(#)}}seconds allowed for the mixed search; default 60{p_end}
{synopt:{opt maxs:upp(#)}}largest support size per player; default none{p_end}
{synopt:{opt rep:eated}}repeated-game analysis{p_end}
{synopt:{opt tar:get(labels)}}target profile, one strategy label per player; default the social optimum{p_end}
{synopt:{opt tol:erance(#)}}tolerance for payoff comparisons; default 1e-9{p_end}


{marker tree}{...}
{title:orgamen tree: sequential (extensive-form) games}

{pstd}
One row per node. {opt node()} and {opt parent()} identify the node and its parent (missing for the
root); {opt mover()} is the player who moves (0 for a chance move, missing at terminal nodes);
{opt action()} labels the branch leading into each node; {opt prob()} gives the probability of each
branch leaving a chance node; {opt payoffs()} gives the payoffs at terminal nodes; {opt infoset()}
groups decision nodes that the mover cannot tell apart.

{pstd}
With perfect information, the game is solved by backward induction: every decision node shows the
mover's payoff from each action and the action chosen, ties are reported (other subgame-perfect
equilibria then exist), the equilibrium path is listed with the probabilities of chance moves, and
the expected payoffs are given. With imperfect information, the induced normal form (a pure
strategy is an action at each of a player's information sets) is built and analysed as in
{cmd:orgamen normal}. {opt graph} draws the game tree with equilibrium choices highlighted;
{opt maxprof(#)} caps the size of the induced normal form (default 1,000,000). The options of
{cmd:orgamen normal} for mixed strategies are also available.


{marker coop}{...}
{title:orgamen coop: cooperative (transferable-utility) games}

{pstd}
One row per coalition: {it:membervars} are 0/1 indicators of the players in the coalition and
{opt value()} its worth (or, with {opt cost}, its cost). All 2^n - 1 non-empty coalitions are needed
(up to 20 players). The output gives

{phang2}{c 149} whether the game is essential, superadditive and convex;{p_end}
{phang2}{c 149} the Shapley value (in levels and percent) and the Banzhaf value (raw and normalised);{p_end}
{phang2}{c 149} the least core, whether the core is empty, a core allocation, and whether the Shapley value lies in the core;{p_end}
{phang2}{c 149} the nucleolus, by a sequence of linear programmes.{p_end}

{pstd}
{opt cost} treats values as costs to be shared (cost allocation of joint infrastructure, utilities or
public services). {opt maxlp(#)} sets the largest game for the core and nucleolus (default 10
players; each needs 2^n linear-programming rows). {opt nam:es()} labels the players.


{marker voting}{...}
{title:orgamen voting: weighted voting games}

{pstd}
One row per voter with its weight. A coalition wins when its weight reaches {opt quota()} (an
absolute number of votes, or with {opt relative} a share of the total weight). The Shapley-Shubik
and Banzhaf power indices are computed exactly by dynamic programming over coalition sizes and
weights, using a probability-scaled two-way recursion that stays numerically stable for bodies with
hundreds of members. Veto and dummy players and the ratio of power to weight are reported.
{opt id()} labels voters; {opt scale(#)} multiplies non-integer weights before rounding (for
example {cmd:scale(100)} for weights with two decimals, or {cmd:scale(0.01)} to shrink very large
vote counts).


{marker oligopoly}{...}
{title:orgamen oligopoly: n-firm markets}

{pstd}
One row per firm with its constant marginal cost; inverse demand is P = a - bQ. {opt model()}
chooses any of {cmd:cournot}, {cmd:stackelberg}, {cmd:bertrand} and {cmd:cartel} (default all).
Cournot allows different costs and drops firms that would not produce; Stackelberg uses the firm
flagged in {opt leader()} (default the lowest-cost firm) with Cournot followers; Bertrand is the
homogeneous-goods price game; the cartel maximises joint profit. For each model the output gives
quantities, price, market shares, the Herfindahl-Hirschman index, profits, Lerner indices, consumer
surplus and deadweight loss against the competitive benchmark, and, for symmetric firms, the
critical discount factor for a sustainable cartel. {opt by()} analyses many markets at once;
{opt generate(prefix)} writes each firm's output and profit under every model to new variables;
{opt fixed()} subtracts fixed costs; {opt a()} and {opt b()} may be numbers or variables.


{marker bargain}{...}
{title:orgamen bargain: n-player bargaining}

{pstd}
One row per feasible outcome with each player's payoff; agreements may be any lottery over the
outcomes (their convex hull). Reported are the Nash bargaining solution (weighted by
{opt power()} if given), the Kalai-Smorodinsky solution, the egalitarian and utilitarian solutions,
the ideal point, the outcomes used by the Nash solution, and the best single outcome by the Nash
product. {opt dis:agree()} gives the disagreement point (default 0).


{marker evolve}{...}
{title:orgamen evolve: evolutionary (population) games}

{pstd}
The payoff matrix of a symmetric game (row strategy against column strategy) is given in
{opt matrix()} or as a {it:varlist} with one observation per strategy. All symmetric Nash
equilibria are found, each is classified as an evolutionarily stable strategy (ESS) or not, and the
replicator dynamics are simulated by Runge-Kutta from {opt start()} (default near the centre), for
{opt steps()} steps of length {opt dt()}. {opt graph} plots the population shares over time;
{opt lab:els()} names the strategies.


{marker robust}{...}
{title:Version control, big data and robustness}

{pstd}
{cmd:orgamen} runs under {cmd:version 15.0} with documented Stata and Mata features only, so results
are reproduced in Stata 15 and every later release; {cmd:r(version)} and {cmd:r(cmdline)} record the
version and the call. Games are read from the data straight into Mata, so the size of a game is
limited by memory rather than by {cmd:matsize}. Expected payoffs in n-player games are computed by
Kronecker products and reshaping of the payoff array, so every step is vectorised; long
searches are bounded by {opt maxenum()}, {opt maxne()} and {opt mtime()}; large outputs are capped by
{opt maxdisplay()} and saved in full with {opt saving()}; results too large for an {cmd:r()} matrix
are reported with a note. Linear programmes use row scaling, anti-cycling and a feasibility check;
every equilibrium is verified by its regret; and the command never changes the random-number
state or the sort order of the data.


{marker examples}{...}
{title:Examples}

{pstd}Three-player game (Jordan's game, a unique mixed equilibrium){p_end}
{phang2}{cmd:. input s1 s2 s3 u1 u2 u3}{p_end}
{phang2}{cmd:  1 1 1 1 1 0}{p_end}
{phang2}{cmd:  1 1 2 1 0 1}{p_end}
{phang2}{cmd:  1 2 1 0 0 0}{p_end}
{phang2}{cmd:  1 2 2 0 1 1}{p_end}
{phang2}{cmd:  2 1 1 0 1 1}{p_end}
{phang2}{cmd:  2 1 2 0 0 0}{p_end}
{phang2}{cmd:  2 2 1 1 0 1}{p_end}
{phang2}{cmd:  2 2 2 1 1 0}{p_end}
{phang2}{cmd:  end}{p_end}
{phang2}{cmd:. orgamen normal s1 s2 s3, payoffs(u1 u2 u3) mixed(all)}{p_end}

{pstd}Entry deterrence game{p_end}
{phang2}{cmd:. orgamen tree, node(node) parent(parent) mover(mover) action(act) payoffs(u1 u2) graph}{p_end}

{pstd}Cost sharing among municipalities{p_end}
{phang2}{cmd:. orgamen coop A B C, value(cost) cost}{p_end}

{pstd}UN Security Council voting power{p_end}
{phang2}{cmd:. orgamen voting w, quota(39) id(member)}{p_end}

{pstd}Thousands of local markets{p_end}
{phang2}{cmd:. orgamen oligopoly cost, a(a) b(1) by(market) model(cournot cartel) generate(m_)}{p_end}

{pstd}Three-party bargaining{p_end}
{phang2}{cmd:. orgamen bargain union firm govt, id(deal) disagree(10 10 5)}{p_end}

{pstd}Hawk-Dove population game{p_end}
{phang2}{cmd:. matrix HD = (-1, 2 \ 0, 1)}{p_end}
{phang2}{cmd:. orgamen evolve, matrix(HD) labels(Hawk Dove) graph}{p_end}

{pstd}The file {cmd:orgamen_examples.do} contains these and larger examples, and
{cmd:orgamen_cert.do} checks the command against published results.


{marker results}{...}
{title:Stored results}

{pstd}All subcommands: {cmd:r(subcommand)}, {cmd:r(version)}, {cmd:r(cmdline)}.{p_end}

{pstd}{cmd:normal} (and {cmd:tree} with imperfect information):{p_end}
{synoptset 22 tabbed}{...}
{synopt:{cmd:r(players)}, {cmd:r(profiles)}}numbers of players and strategy profiles{p_end}
{synopt:{cmd:r(n_ne)}, {cmd:r(n_pure)}}equilibria found, of which pure{p_end}
{synopt:{cmd:r(maxregret)}}largest regret over the equilibria (0 = exact){p_end}
{synopt:{cmd:r(potential)}}1 if an exact potential game{p_end}
{synopt:{cmd:r(exhaustive)}}1 if every support profile was examined{p_end}
{synopt:{cmd:r(delta_nash)}, {cmd:r(delta_minmax)}}critical discount factors (with {opt repeated}){p_end}
{synopt:{cmd:r(ne)}}one row per equilibrium: probabilities of every strategy, payoffs, regret{p_end}

{pstd}{cmd:tree}: {cmd:r(perfect)}, {cmd:r(value)} (equilibrium payoffs), {cmd:r(tree)} (node, parent, mover, depth, chosen child, values).{p_end}
{pstd}{cmd:coop}: {cmd:r(shapley)}, {cmd:r(banzhaf)}, {cmd:r(nucleolus)}, {cmd:r(leastcore)}, {cmd:r(epsilon)}, {cmd:r(convex)}, {cmd:r(superadditive)}, {cmd:r(vN)}.{p_end}
{pstd}{cmd:voting}: {cmd:r(shapley_shubik)}, {cmd:r(banzhaf)}, {cmd:r(quota)}, {cmd:r(total_weight)}, {cmd:r(veto)}.{p_end}
{pstd}{cmd:oligopoly}: {cmd:r(results)} (one row per market: Q, P, HHI, profit, consumer surplus, welfare and deadweight loss for each model, then the collusion threshold), {cmd:r(markets)}, {cmd:r(models)}.{p_end}
{pstd}{cmd:bargain}: {cmd:r(solutions)} (Nash, Kalai-Smorodinsky, egalitarian, utilitarian), {cmd:r(ideal)}.{p_end}
{pstd}{cmd:evolve}: {cmd:r(ne)}, {cmd:r(n_ne)}, {cmd:r(n_ess)}, {cmd:r(x_end)}.{p_end}


{marker references}{...}
{title:References}

{phang}Banzhaf, J. F. 1965. Weighted voting doesn't work: A mathematical analysis. {it:Rutgers Law Review} 19: 317-343.{p_end}
{phang}Kalai, E., and M. Smorodinsky. 1975. Other solutions to Nash's bargaining problem. {it:Econometrica} 43: 513-518.{p_end}
{phang}Maynard Smith, J., and G. R. Price. 1973. The logic of animal conflict. {it:Nature} 246: 15-18.{p_end}
{phang}Monderer, D., and L. S. Shapley. 1996. Potential games. {it:Games and Economic Behavior} 14: 124-143.{p_end}
{phang}Nash, J. F. 1950. The bargaining problem. {it:Econometrica} 18: 155-162.{p_end}
{phang}Nash, J. F. 1951. Non-cooperative games. {it:Annals of Mathematics} 54: 286-295.{p_end}
{phang}Porter, R., E. Nudelman, and Y. Shoham. 2008. Simple search methods for finding a Nash equilibrium. {it:Games and Economic Behavior} 63: 642-662.{p_end}
{phang}Schmeidler, D. 1969. The nucleolus of a characteristic function game. {it:SIAM Journal on Applied Mathematics} 17: 1163-1170.{p_end}
{phang}Selten, R. 1965. Spieltheoretische Behandlung eines Oligopolmodells mit Nachfragetraegheit. {it:Zeitschrift fuer die gesamte Staatswissenschaft} 121: 301-324.{p_end}
{phang}Shapley, L. S. 1953. A value for n-person games. In {it:Contributions to the Theory of Games II}, ed. H. W. Kuhn and A. W. Tucker, 307-317. Princeton: Princeton University Press.{p_end}
{phang}Shapley, L. S., and M. Shubik. 1954. A method for evaluating the distribution of power in a committee system. {it:American Political Science Review} 48: 787-792.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}


{title:Also see}

{psee}
{helpb orgame}, {helpb orip}, {helpb orgoal}
{p_end}
