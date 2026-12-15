{smcl}
{* *! version 0.4.0}{...}
{hline}
{cmd:help grf} {right: v0.4.0}
{hline}

{marker title}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col:{hi: grf} {hline 2}}Generalized random forests (GRF){p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:grf} {it:depvar} {it:covariates} {cmd:,} {cmdab:treat:}{cmd:(}{it:treatvar}{cmd:)}
[options]{p_end}

{marker options}{...}
{title:Options}

{synoptset 24}{...}
{synopthdr:Options}
{synoptline}
{synopt:{cmdab:treat:}{cmd:(varname)}}Binary treatment indicator; required.{p_end}
{synopt:{cmdab:learner:}{cmd:(cf|rf|ivcf)}}Learner. {cmd:cf}=CausalForest (default); {cmd:rf}=RegressionForest; {cmd:ivcf}=CausalIVForest (requires {cmd:zlist()}).{p_end}
{synopt:{cmdab:nest:imators}{cmd:(#)}}Number of trees; default 500.{p_end}
{synopt:{cmdab:minleaf:}{cmd:(#)}}Minimum observations per leaf; default 5.{p_end}
{synopt:{cmdab:maxdepth:}{cmd:(#)}}Maximum tree depth; default 0 means unlimited.{p_end}
{synopt:{cmdab:maxfeat:ures}{cmd:(string)}}Number of features considered at each split; default {cmd:auto}.{p_end}
{synopt:{cmdab:hon:est}{cmd:(0/1)}}Use honest trees; default 1.{p_end}
{synopt:{cmdab:samprate:}{cmd:(#)}}Subsample fraction per tree; default 0.45.{p_end}
{synopt:{cmdab:subforest:size}{cmd:(#)}}Subforest size; default 4.{p_end}
{synopt:{cmdab:seed:}{cmd:(#)}}Random seed; default 123, corresponding to Python's {cmd:random_state}.{p_end}
{synopt:{cmdab:level:}{cmd:(#)}}Confidence level in percent; default 90.{p_end}
{synopt:{cmdab:njobs:}{cmd:(#)}}Number of parallel jobs; default -1 (all cores).{p_end}
{synopt:{cmdab:prefix:}{cmd:(name)}}Prefix for generated variables; default {cmd:_cate}. Creates {it:prefix}, {it:prefix}_lb, and {it:prefix}_ub.{p_end}
{synopt:{cmdab:zlist:}{cmd:(varlist)}}Instrumental variables for {cmd:learner(ivcf)}.{p_end}
{synopt:{cmdab:modelsave:}{cmd:(string)}}Save the fitted model to a file with joblib for later offline prediction.{p_end}
{synopt:{cmdab:kwargs:}{cmd:(string)}}Pass native econml arguments through to the underlying estimator, e.g. {cmd:kwargs(max_depth=20, random_state=23)}; same-named arguments override the named options above.{p_end}
{synoptline}

{marker description}{...}
{title:Description}

{phang}
Generalized random forests (GRF) estimate treatment-effect heterogeneity and provide consistent estimates with valid confidence intervals.{p_end}

{phang}
{cmd:grf} calls econml's {cmd:CausalForest} class from Stata to estimate conditional average treatment effects (CATE). It is the Stata-side counterpart of the R package {browse "https://github.com/grf-labs/grf":grf} and its {cmd:causal_forest()}. The underlying algorithm runs in Python; Stata handles syntax parsing, data bridging, and output of results.{p_end}

{phang}
{cmd:grf} generates the CATE point estimate and its lower and upper confidence bounds (bounds only for {cmd:learner(cf)}).{p_end}


{marker requirement}{...}
{title:Requirements}

{phang}
{cmd:grf} requires Stata 16+, Python 3.x, and econml, numpy, scikit-learn, joblib, and sfi. Stata 18 is recommended; the commands are currently stability-tested under Stata 18.{p_end}

{phang}
Set the Python interpreter before using {cmd:grf}. See {browse "https://www.aistata.cn/blog/290004.html":DDML: double machine learning (Python setup in Stata)} for instructions; more details are also available in the DDML command's GitHub repository on Python setup in Stata.{p_end}

{phang}
After configuration, use {cmd:python query} to check the environment. The interpreter cannot be switched once the Python session has been initialized, so start a separate Stata process for each do-file.{p_end}


{marker example}{...}
{title:Example}

{phang}
The following example uses the official example data {cmd:schoolrct_complete.csv} and demonstrates the full workflow from setting the interpreter and reading the data to generating CATE. Each step is explained below.{p_end}

{phang}
- Specify the Python interpreter on your machine; it cannot be changed once the session is initialized:{p_end}
{phang2}{stata `"set python_exec "<full path to python.exe on your machine>""':set python_exec "<full path to python.exe on your machine>"}{p_end}

{phang}
- Read the official example raw data, containing the outcome, treatment, and covariates:{p_end}
{phang2}{stata `"import delimited "schoolrct_complete.csv", clear"':import delimited "schoolrct_complete.csv", clear}{p_end}

{phang}
- You can also load the .dta datasets directly using the external command {help cnuse}, as shown below:{p_end}
{phang2}{stata "cnuse schoolrct_complete.dta, clear":cnuse schoolrct_complete.dta, clear}{p_end}

{phang}
- Estimate conditional average treatment effects with grf; treatment is the binary treatment variable:{p_end}
{phang2}{stata "grf outcome_test_score is_female mother_secondary financial_autonomy, treat(treatment)":grf outcome_test_score is_female mother_secondary financial_autonomy, treat(treatment)}{p_end}

{phang}
- Display the variable-importance ranking:{p_end}
{phang2}{stata "estat imp":estat imp}{p_end}

{phang}
- Generate the CATE point-estimate variable cate2:{p_end}
{phang2}{stata "predict double cate2, cate":predict double cate2, cate}{p_end}


{marker saved}{...}
{title:Saved results}

{synoptset 26}{...}
{synopthdr:Saved results}
{synoptline}
{synopt:{cmd:e(cmd)}}Name of the estimation command, always {cmd:grf}.{p_end}
{synopt:{cmd:e(depvar)}}Name of the dependent variable.{p_end}
{synopt:{cmd:e(treat)}}Name of the treatment variable.{p_end}
{synopt:{cmd:e(xlist)}}List of covariates used in the estimation.{p_end}
{synopt:{cmd:e(learner)}}Learner actually used.{p_end}
{synopt:{cmd:e(sample)}}Estimation-sample indicator; 1 means included in the estimation.{p_end}
{synopt:{cmd:e(catevar)}}Name of the generated CATE point-estimate variable.{p_end}
{synopt:{cmd:e(cmdline)}}Full estimation command.{p_end}
{synopt:{cmd:e(N)}}Number of observations in the estimation.{p_end}
{synopt:{cmd:e(seed)}}Random seed.{p_end}
{synopt:{cmd:e(level)}}Confidence level in percent.{p_end}
{synopt:{cmd:e(cate_mean)}}Mean of the CATE point estimates.{p_end}
{synopt:{cmd:e(cate_sd)}}Standard deviation of the CATE point estimates.{p_end}
{synopt:{cmd:e(ci_coverage)}}Confidence-interval coverage; available only for {cmd:learner(cf)}, missing for other learners.{p_end}
{synopt:{cmd:e(cml_n_obs)}}Number of observations passed to the Python backend.{p_end}
{synopt:{cmd:e(cml_n_features)}}Number of covariates passed to the Python backend.{p_end}
{synopt:{cmd:e(imp)}}Variable-importance matrix, in econml's original order.{p_end}
{synopt:{cmd:e(python_ver)}}Python version actually used.{p_end}
{synopt:{cmd:e(econml_ver)}}econml version actually used.{p_end}
{synopt:{cmd:e(grf_ver)}}Python backend version actually used.{p_end}
{synoptline}


{marker references}{...}
{title:References}

{p 4 8 2}Athey, S., Tibshirani, J., and Wager, S. 2019. Generalized random forests. {it:The Annals of Statistics} 47(2): 1148-1178.{p_end} 

{p 4 8 2}Wager, S., and Athey, S. 2018. Estimation and inference of heterogeneous treatment effects using random forests. {it:Journal of the American Statistical Association} 113(523): 1228-1242. {p_end}

{p 4 8 2}Athey, S., and Imbens, G. 2016. Recursive partitioning for heterogeneous causal effects. {it:Proceedings of the National Academy of Sciences} 113(27): 7353-7360. {p_end}

{p 4 8 2}Chernozhukov, V., Chetverikov, D., Demirer, M., Duflo, E., Hansen, C., Newey, W., and Robins, J. 2018. Double/debiased machine learning for treatment and structural parameters. {it:The Econometrics Journal} 21(1): C1-C68. {p_end}

{p 4 8 2}Breiman, L. 2001. Random forests. {it:Machine Learning} 45(1): 5-32. {p_end}

{p 4 8 2}Battocchi, K., Dillon, E., Hei, M., Lewis, G., Oka, P., Oprescu, M., and Syrgkanis, V. 2019. {it:EconML: A Python package for machine learning-based heterogeneous treatment effects estimation}. Version 0.17.1. {p_end}

{p 4 8 2}Tibshirani, J., Athey, S., Friedberg, R., Hadad, V., Hirshberg, D., Miner, L., Sverdrup, E., Wager, S., and Wright, M. {it:grf: Generalized random forests}. R package version 2.6.1. {p_end}

{p 4 8 2}Bruhn, M., de Souza  Leão, L., Legovini, A., Marchetti, R., and Zia, B. 2016. The impact of high school financial education: Evidence from a large-scale evaluation in Brazil. {it:American Economic Journal: Applied Economics} 8(4): 256-295. {p_end}


{title:Author}

{pstd}
Wang Qiang, Xi'an Jiaotong University, CN {break}
{browse "https://www.aistata.cn/":www.aistata.cn}{break}
740130359@qq.com{break}
	

{marker alsosee}{...}
{title:also see}

{psee}  Help:{help grf_p}, {help grf_estat}{p_end}


