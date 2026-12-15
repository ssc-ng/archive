{smcl}
{* *! version 0.4.0}{...}
{hline}
{cmd:help policytree_estat }{right: v0.4.0}
{hline}

{marker title}{...}
{title:Title}

{p2colset 5 26 28 2}{...}
{p2col:{hi: policytree_estat} {hline 2}}{cmd:estat} subcommands after {cmd:policytree}{p_end}
{p2colreset}{...}

{marker subcommands}{...}
{title:Subcommands}

{synoptset 24}{...}
{synopthdr:Subcommands}
{synoptline}
{synopt:{cmd:estat imp}}Display the variable-importance matrix {cmd:e(imp)}; by default a two-column {cmd:imp|accum} table (sorted descending by {cmd:imp}, with {cmd:accum} as the cumulative value and 1 in the last row).{p_end}
{synopt:{cmd:estat imp, raw}}Display the single-column matrix in econml's original order, for bit-for-bit comparison with Python results; {cmd:, raw} changes only the display format, not {cmd:e(imp)}.{p_end}
{synopt:{cmd:estat summarize}}Display the sample size N, the names of the two DR score variables, the covariates, the numbers recommended for treatment and control, the average policy value, the tree depth and number of leaves, the random seed, and the Python/econml versions.{p_end}
{synopt:{cmd:estat tree}}Display the Graphviz dot file path (requires {cmd:dotfile()} to have been specified at estimation).{p_end}
{synoptline}

{marker description}{...}
{title:Description}

{phang}
{cmd:policytree_estat} provides the {cmd:estat} subcommands after {cmd:policytree} estimation, used to display variable importance, the estimation summary, and the location of the tree-structure file. The default subcommand is {cmd:summarize}: simply typing {cmd:estat} after estimation displays the summary.{p_end}

{phang}
The difference between {cmd:estat imp} and {cmd:estat imp, raw} lies only in the display format: the former is the author-style two-column descending table with a cumulative column, and the latter is the single-column matrix in econml's original order; {cmd:e(imp)} always retains the original order.{p_end}


{title:Author}

{pstd}
Wang Qiang, Xi'an Jiaotong University, CN {break}
{browse "https://www.aistata.cn/":www.aistata.cn}{break}
740130359@qq.com{break}

{marker alsosee}{...}

{title:also see}

{psee}  Help:{help policytree}, {help policydr}{p_end}



