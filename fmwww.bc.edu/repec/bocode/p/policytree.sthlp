{smcl}
{* *! version 0.4.0}{...}
{hline}
{cmd:help policytree }{right: v0.4.0}
{hline}

{marker title}{...}
{title:Title}

{p2colset 5 24 26 2}{...}
{p2col:{hi: policytree} {hline 2}}Policy tree / policy learning{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:policytree} {it:varlist} {cmd:,} {cmdab:rew:ards}{cmd:(}{it:score1 score2}{cmd:)}
[options]{p_end}

{synoptset 24}{...}
{synopthdr:Options}
{synoptline}
{synopt:{cmdab:rew:ards}{cmd:(varlist)}}Required; exactly two variables, entered in the order {cmd:control}, {cmd:treated}, containing the DR scores.{p_end}
{synopt:{cmdab:depth:}{cmd:(#)}}Maximum tree depth; default 1. Corresponds to R's {cmd:depth}.{p_end}
{synopt:{cmdab:minleaf:}{cmd:(#)}}Minimum observations per leaf; default 5.{p_end}
{synopt:{cmdab:hon:est}{cmd:(0/1)}}Whether to use an honest tree; default 0. econml's default is 1, but matching R's non-honest tree requires 0.{p_end}
{synopt:{cmdab:seed:}{cmd:(#)}}Random seed; default 123.{p_end}
{synopt:{cmdab:prefix:}{cmd:(name)}}Prefix for generated variables; default {cmd:_pt}. Creates {it:prefix} (treatment assignment), {it:prefix}_value (recommended-arm reward), {it:prefix}_v0/{it:prefix}_v1 (rewards for both arms), and {it:prefix}_p0/{it:prefix}_p1 (probabilities for both arms).{p_end}
{synopt:{cmdab:dotfile:}{cmd:(string)}}Export the tree structure in Graphviz dot format.{p_end}
{synopt:{cmdab:dotmaxdepth:}{cmd:(#)}}Maximum depth of the dot tree; default 3.{p_end}
{synoptline}

{marker description}{...}
{title:Description}

{phang}
{cmd:policytree} calls the {cmd:PolicyTree} class of Python EconML from Stata. Taking two doubly robust scores per observation as input, it learns a decision tree conditional on the covariates that maximizes the estimated policy value.{p_end}

{phang}
The Stata implementation of {cmd:policytree} and the comparison of results are provided here; the underlying algorithm is supplied entirely by Python EconML, while Stata handles syntax parsing, data bridging, and output of results.{p_end}


{marker requirement}{...}
{title:Requirements}

{phang}
- Environment: Stata 16 or later and Python 3.x, with econml, numpy, scikit-learn, joblib, and sfi installed.{p_end}

{phang}
- Interpreter: before first use, specify the Python interpreter with {cmd:set python_exec "<full path to python.exe on your machine>"}.{p_end}

{phang}
- Process isolation: the interpreter cannot be switched once the Python session has been initialized in the same Stata process, so it is recommended to start a separate Stata process for each do-file.{p_end}


{marker example}{...}
{title:Example}

{phang}
The following example uses the official example data {cmd:schoolrct_drscores.csv} and demonstrates the full workflow from reading the scores to estimating the policy tree. Each step is explained below.{p_end}

{phang}
- Specify the Python interpreter on your machine; it cannot be changed once the session is initialized:{p_end}
{phang2}{stata `"set python_exec "<full path to python.exe on your machine>""': set python_exec "<full path to python.exe on your machine>"}{p_end}

{phang}
- Read the two pre-computed DR score columns, control and treated:{p_end}
{phang2}{stata `"import delimited "schoolrct_drscores.csv", clear"': import delimited "schoolrct_drscores.csv", clear}{p_end}

{phang}
You can also load the .dta datasets directly using the external command {help cnuse}, as shown below:{p_end}
{phang2}{stata "cnuse schoolrct_drscores.dta, clear":cnuse schoolrct_drscores.dta, clear}{p_end}


{phang}
- Estimate the policy tree with three covariates and the two score columns, generating the _pt series of variables:{p_end}
{phang2}{stata "policytree is_female mother_secondary financial_autonomy, rewards(control treated)":policytree is_female mother_secondary financial_autonomy, rewards(control treated)}{p_end}

{phang}
- Display the sample size, number recommended for treatment, number recommended for control, and average policy value:{p_end}
{phang2}{stata "estat summarize":estat summarize}{p_end}


{marker saved}{...}
{title:Saved results}

{pstd}
{cmd:policytree} is an eclass command; after estimation you can inspect the saved results described below.{p_end}

{synoptset 26}{...}
{synopthdr:Saved results}
{synoptline}
{synopt:{cmd:e(cmd)}}Name of the estimation command, always {cmd:policytree}.{p_end}
{synopt:{cmd:e(rewards)}}Names of the two DR score variables passed in {cmd:rewards()}.{p_end}
{synopt:{cmd:e(xlist)}}List of covariates used in the estimation.{p_end}
{synopt:{cmd:e(sample)}}Estimation-sample indicator; 1 means included in the estimation.{p_end}
{synopt:{cmd:e(prefix)}}Prefix for generated variables; default {cmd:_pt}.{p_end}
{synopt:{cmd:e(cmdline)}}Full estimation command.{p_end}
{synopt:{cmd:e(dotfile)}}Path of the dot tree-structure file; present only if {cmd:dotfile()} was specified at estimation.{p_end}
{synopt:{cmd:e(N)}}Number of observations in the estimation.{p_end}
{synopt:{cmd:e(n_treated)}}Number of observations recommended for treatment.{p_end}
{synopt:{cmd:e(n_control)}}Number of observations recommended for control.{p_end}
{synopt:{cmd:e(policy_value)}}Average policy value, i.e. the sample mean of the score for the recommended arm.{p_end}
{synopt:{cmd:e(seed)}}Random seed.{p_end}
{synopt:{cmd:e(depth)}}Maximum tree depth.{p_end}
{synopt:{cmd:e(minleaf)}}Minimum observations per leaf.{p_end}
{synopt:{cmd:e(imp)}}Variable-importance matrix, with row names matching the covariates, in econml's original order.{p_end}
{synopt:{cmd:e(python_ver)}}Python version actually used.{p_end}
{synopt:{cmd:e(econml_ver)}}econml version actually used.{p_end}
{synopt:{cmd:e(policytree_ver)}}Python backend version actually used.{p_end}
{synoptline}


{marker references}{...}
{title:References}

{p 4 8 2}Athey, S., and Wager, S. 2021. Policy learning with observational data. {it:Econometrica} 89(1): 133-161. {p_end}

{p 4 8 2}Kitagawa, T., and Tetenov, A. 2018. Who should be treated? Empirical welfare maximization methods for treatment choice. {it:Econometrica} 86(2): 591-616. {p_end}

{p 4 8 2}Sverdrup, E., Kanodia, A., Zhou, Z., Athey, S., and Wager, S. 2020. policytree: Policy learning via doubly robust empirical welfare maximization over trees. {it:Journal of Open Source Software} 5(50): 2232. {p_end}

{p 4 8 2}Sverdrup, E., Kanodia, A., Zhou, Z., Athey, S., and Wager, S. {it:policytree: Policy learning via doubly robust empirical welfare maximization over trees}. R package version 1.2.5.{p_end}

{p 4 8 2}Battocchi, K., Dillon, E., Hei, M., Lewis, G., Oka, P., Oprescu, M., and Syrgkanis, V. 2019. {it:EconML: A Python package for machine learning-based heterogeneous treatment effects estimation}. Version 0.17.1. {p_end}

{p 4 8 2}Bruhn, M., de Souza Leão, L., Legovini, A., Marchetti, R., and Zia, B. 2016. The impact of high school financial education: Evidence from a large-scale evaluation in Brazil. {it:American Economic Journal: Applied Economics} 8(4): 256-295. {p_end}


{title:Author}

{pstd}
Wang Qiang, Xi'an Jiaotong University, CN{break}
{browse "https://www.aistata.cn/":www.aistata.cn}{break}
740130359@qq.com{break}
	
{marker alsosee}{...}

{title:also see}

{psee}  Help:{help policytree_estat}, {help policydr}{p_end}


