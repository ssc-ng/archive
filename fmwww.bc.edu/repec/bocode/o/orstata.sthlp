{smcl}
{* *! version 2.0.4  06dec2026}{...}
{title:Title}

{phang}
{bf:orstata} {hline 2} Operations research suite: overview, self-test and Python engine check


{title:Syntax}

{p 8 17 2}
{cmd:orstata} [{cmd:,} {opt self:test} {opt py:thon} {opt check:python}]


{title:Description}

{pstd}
The suite contains four commands:

{synoptset 14}{...}
{synopt:{help orsimplex}}linear programming: simplex tableaux, Big-M and two-phase, sensitivity report, dual problem{p_end}
{synopt:{help ortransport}}transportation problem: NWC, LCM, VAM, MODI, dual values, cost ranging{p_end}
{synopt:{help orassign}}assignment problem: Hungarian method, fast solver, duals, forcing penalties{p_end}
{synopt:{help orqueue}}queueing models: estimation from data, groups, staffing targets, costs{p_end}

{pstd}
All four accept problems as matrices (for teaching) or as datasets (for organisational and
national data), save their results as Stata datasets, and can hand very large problems to the
HiGHS and SciPy solvers through Stata's Python integration ({cmd:engine(python)}, Stata 16+).


{title:Options}

{phang}
{opt selftest} runs every command on problems with known answers and reports each check as
pass or FAIL. Run it after installing or updating the suite, and after upgrading Stata.

{phang}
{opt python} (with {opt selftest}) also tests {cmd:engine(python)}.

{phang}
{opt checkpython} checks that Python, NumPy and SciPy are available to Stata.


{title:Examples and certification}

{pstd}
The package includes example and certification do-files as ancillary files. Download them
into the working directory and certify the whole suite in one run:

{phang2}{cmd:. net get orstata}{p_end}
{phang2}{cmd:. do orstata_certify_all.do}{p_end}

{pstd}
{cmd:orstata_certify_all.do} runs {cmd:orstata_cert.do}, {cmd:orsimplex_cert.do},
{cmd:ortransport_cert.do}, {cmd:orassign_cert.do} and {cmd:orqueue_cert.do}, prints a summary
and writes {cmd:orstata_certification.log}. Each script checks known textbook answers,
error codes, internal consistency on random problems (duality, flows, permutations, Little's
law), dataset input and {cmd:saving()}; the {cmd:engine(python)} checks run when Python, NumPy
and SciPy are available. Any failed assertion stops that script and is reported in the summary.

{pstd}
Examples: {cmd:do or_examples.do} runs {cmd:orsimplex_examples.do},
{cmd:ortransport_examples.do}, {cmd:orassign_examples.do} and {cmd:orqueue_examples.do}.


{title:Requirements}

{pstd}
Stata 14 or later. {cmd:engine(python)} requires Stata 16 or later, Python 3, NumPy and SciPy
1.6 or later ({cmd:pip install numpy scipy}). No other user-written commands are needed.


{title:Design for long-term use}

{pstd}
The commands are written under version control ({cmd:version 14}), use only official Stata and
Mata functions, store their results in {cmd:r()} with stable names, and keep the large-scale
solver in a separate, replaceable Python file ({cmd:orstata_engine.py}).


{title:Examples}

{phang2}{cmd:. orstata}{p_end}
{phang2}{cmd:. orstata, selftest}{p_end}
{phang2}{cmd:. orstata, checkpython}{p_end}
{phang2}{cmd:. orstata, selftest python}{p_end}


{title:Stored results}

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(passed)}}number of checks passed (with {opt selftest}){p_end}
{synopt:{cmd:r(failed)}}number of checks failed{p_end}
{synopt:{cmd:r(python_ok)}}1 if the Python engine is ready (with {opt checkpython}){p_end}


{title:Suggested citation}

{pstd}
Yusuf, Y. T. 2026. orstata: Stata commands for linear programming, transportation,
assignment and queueing problems. Version 2.0.4. Kwara State University, Malete, Nigeria.


{title:Author}

{pstd}
Dr. Yusuf Toyin Yusuf{break}
Department of Economics and Development Studies{break}
Kwara State University, Malete, Nigeria{break}
{browse "mailto:yusuf.yusuf@kwasu.edu.ng":yusuf.yusuf@kwasu.edu.ng}
