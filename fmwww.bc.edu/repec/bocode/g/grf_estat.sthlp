{smcl}
{* *! version 0.4.0}{...}
{hline}
{cmd:help grf_estat}{right: v0.4.0}
{hline}

{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{hi: grf_estat} {hline 2}}{cmd:estat} subcommands after {cmd:grf}{p_end}
{p2colreset}{...}

{marker subcommands}{...}
{title:Subcommands}

{synoptset 20}{...}
{synopthdr:Subcommands}
{synoptline}
{synopt:{cmd:estat imp}}Display the variable-importance table: two columns {cmd:imp|accum}, sorted in descending order of {cmd:imp}, with {cmd:accum} as the running cumulative total (1 in the last row).{p_end}
{synopt:{cmd:estat imp, raw}}Display the single-column matrix in econml's original order, for bit-for-bit comparison with Python results.{p_end}
{synopt:{cmd:estat summarize}}Display the sample size, learner, CATE mean and standard deviation, confidence-interval coverage, and the Python, econml, and backend versions.{p_end}
{synoptline}

{marker description}{...}
{title:Description}

{pstd}
{cmd:grf_estat} provides the {cmd:estat} subcommands after {cmd:grf} estimation, used to display the variable-importance table and the model summary.{p_end}

{pstd}
{cmd:estat imp, raw} changes only the display format; it does not change the storage order of {cmd:e(imp)}.

{pstd}
{cmd:estat summarize} provides a quick check of the sample size, learner, CATE distribution, interval coverage, and version information for the current estimation.{p_end}

{title:Also see}

{psee}  {help grf}: main command for generalized random forests.{p_end}
{psee}  {help grf_p}: {cmd:predict} subcommand after {cmd:grf} estimation.{p_end}



