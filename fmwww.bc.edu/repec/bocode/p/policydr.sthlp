{smcl}
{* *! version 0.4.0}{...}
{hline}
{cmd:help policydr}{right: v0.4.0}
{hline}

{marker title}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col:{hi: policydr} {hline 2}}DR policy tree / policy learning (Python econml engine){p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:policydr} {it:depvar} {it:covariates} {cmd:,} {cmdab:treat:}{cmd:(}{it:treatvar}{cmd:)}
[options]{p_end}

{marker options}{...}
{title:Options}

{synoptset 24}{...}
{synopthdr:Options}
{synoptline}
{synopt:{cmdab:treat:}{cmd:(varname)}}Binary treatment indicator; required.{p_end}
{synopt:{cmdab:learner:}{cmd:(drpt|drpf)}}{cmd:drpt}=DRPolicyTree (default, single tree); {cmd:drpf}=DRPolicyForest (forest).{p_end}
{synopt:{cmdab:prefix:}{cmd:(name)}}Prefix for generated variables; default {cmd:_pdr}. {p_end}
{synopt:{cmdab:kwargs:}{cmd:(string)}}Pass native econml constructor arguments through verbatim, using Python keyword syntax, e.g. {cmd:kwargs(max_depth=3, min_samples_leaf=20)}; used to align with the paper author's fine-grained settings.{p_end}
{synopt:{cmdab:dotfile:}{cmd:(string)}}Export the tree structure in Graphviz dot format ({cmd:drpt} only).{p_end}
{synopt:{cmdab:dotmaxdepth:}{cmd:(#)}}Maximum depth of the dot tree; default 4.{p_end}
{synoptline}

{marker description}{...}
{title:Description}

{phang}
{cmd:policydr} calls Python econml's {cmd:DRPolicyTree} / {cmd:DRPolicyForest} classes from Stata and, starting directly from the raw outcome, treatment, and covariate triple, learns a decision tree that maximizes the estimated policy value using doubly robust methods.{p_end}

{phang}
It differs from {help policytree} in its input: {cmd:policytree} takes two pre-computed DR score columns, whereas {cmd:policydr} takes the raw Y/T/X triple.{p_end}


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
The following example uses the official example data {cmd:schoolrct_complete.csv} (raw Y/T/X) and demonstrates the full workflow from reading the data to learning a DR policy tree.{p_end}

{phang}{cmd:. set python_exec "<full path to python.exe on your machine>"}{p_end}

{phang}{cmd:. import delimited schoolrct_complete.csv}{p_end}

{phang}{cmd:. policydr outcome_test_score is_female mother_secondary financial_autonomy, treat(treatment) learner(drpt)}{p_end}

{phang}{cmd:. estat summarize}{p_end}

{phang}{cmd:. estat imp}{p_end}


{marker saved}{...}
{title:Saved results}

{phang}
{cmd:policydr} is an eclass command. After estimation you can use {cmd:estat summarize} for a summary, {cmd:estat imp} for variable importance, and {cmd:estat tree} for the dot file location.{p_end}

{synoptset 26}{...}
{synopthdr:Saved results}
{synoptline}
{synopt:{cmd:e(cmd)}}Name of the estimation command, always {cmd:policydr}.{p_end}
{synopt:{cmd:e(depvar)}}Name of the dependent variable.{p_end}
{synopt:{cmd:e(treat)}}Name of the treatment variable.{p_end}
{synopt:{cmd:e(xlist)}}List of covariates used in the estimation.{p_end}
{synopt:{cmd:e(learner)}}Learner actually used, {cmd:drpt} or {cmd:drpf}.{p_end}
{synopt:{cmd:e(prefix)}}Prefix for generated variables; default {cmd:_pdr}.{p_end}
{synopt:{cmd:e(sample)}}Estimation-sample indicator; 1 means included in the estimation.{p_end}
{synopt:{cmd:e(cmdline)}}Full estimation command.{p_end}
{synopt:{cmd:e(dotfile)}}Path of the dot tree-structure file; present only if {cmd:dotfile()} was specified at estimation.{p_end}
{synopt:{cmd:e(N)}}Number of observations in the estimation.{p_end}
{synopt:{cmd:e(n_treated)}}Number of observations recommended for treatment.{p_end}
{synopt:{cmd:e(n_control)}}Number of observations recommended for control.{p_end}
{synopt:{cmd:e(policy_value)}}Average policy value, i.e. the sample mean of the score for the recommended arm.{p_end}
{synopt:{cmd:e(imp)}}Variable-importance matrix, with row names matching the covariates, in econml's original order.{p_end}
{synopt:{cmd:e(python_ver)}}Python version actually used.{p_end}
{synopt:{cmd:e(econml_ver)}}econml version actually used.{p_end}
{synopt:{cmd:e(policydr_ver)}}Python backend version actually used.{p_end}
{synoptline}


{marker references}{...}
{title:References}

{p 4 8 2}Chernozhukov, V., Chetverikov, D., Demirer, M., Duflo, E., Hansen, C., Newey, W., and Robins, J. 2018. Double/debiased machine learning for treatment and structural parameters. {it:The Econometrics Journal} 21(1): C1-C68. {p_end}

{p 4 8 2}Athey, S., and Wager, S. 2021. Policy learning with observational data. {it:Econometrica} 89(1): 133-161. {p_end}

{p 4 8 2}Robins, J. M., Rotnitzky, A., and Zhao, L. P. 1994. Estimation of regression coefficients when some regressors are not always observed. {it:Journal of the American Statistical Association} 89(427): 846-866. {p_end}

{p 4 8 2}Bang, H., and Robins, J. M. 2005. Doubly robust estimation in missing data and causal inference models. {it:Biometrics} 61(4): 962-973.{p_end}

{p 4 8 2}Kennedy, E. H. 2023. Towards optimal doubly robust estimation of heterogeneous causal effects. {it:Electronic Journal of Statistics} 17(2): 3008-3049. {p_end}

{p 4 8 2}Battocchi, K., Dillon, E., Hei, M., Lewis, G., Oka, P., Oprescu, M., and Syrgkanis, V. 2019. {it:EconML: A Python package for machine learning-based heterogeneous treatment effects estimation}. Version 0.17.1. {p_end}

{p 4 8 2}Bruhn, M., de Souza Leão, L., Legovini, A., Marchetti, R., and Zia, B. 2016. The impact of high school financial education: Evidence from a large-scale evaluation in Brazil. {it:American Economic Journal: Applied Economics} 8(4): 256-295. {p_end}


{title:Author}

{pstd}
Wang Qiang, Xi'an Jiaotong University, CN {break}
{browse "https://www.aistata.cn/":www.aistata.cn}{break}
740130359@qq.com{break}

{marker alsosee}{...}

{title:also see}

{psee}  Help:{help policytree}, {help policytree_estat}{p_end}


