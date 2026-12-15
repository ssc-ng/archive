{smcl}
{* *! version 0.4.0}{...}
{hline}
{cmd:help grf_p }{right: v0.4.0}
{hline}

{title:Title}

{p2colset 5 20 22 2}{...}
{p2col:{hi: grf_p} {hline 2}}{cmd:predict} subcommand after {cmd:grf}{p_end}
{p2colreset}{...}

{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:predict} [{it:type}] {it:newvar} [options]{p_end}

{marker options}{...}
{title:Options}

{synoptset 20}{...}
{synopthdr:Options}
{synoptline}
{synopt:{cmd:cate}}Default option; copy the CATE point estimates.{p_end}
{synopt:{cmd:lb}}Copy the lower confidence bound for CATE (only {cmd:learner(cf)}).{p_end}
{synopt:{cmd:ub}}Copy the upper confidence bound for CATE (only {cmd:learner(cf)}).{p_end}
{synopt:{cmdab:model:}{cmd:(}{it:path}{cmd:)}}Re-predict on the current data from a joblib model saved by {cmd:modelsave()}; useful for new samples.{p_end}
{synoptline}

{marker description}{...}
{title:Description}

{pstd}
{cmd:grf_p} provides the {cmd:predict} subcommand after {cmd:grf} estimation, copying the CATE point estimates and the lower and upper confidence bounds into Stata variables. It can also re-predict on the current sample from a joblib model saved by {cmd:modelsave()}.{p_end}

{marker notes}{...}
{title:Notes}

{phang}
Without {cmd:model()}, {cmd:predict} writes only the CATE results for the estimation sample {cmd:e(sample)}.{p_end}

{phang}
With {cmd:model()}, {cmd:predict} re-predicts using the covariates of the current sample, subject to {cmd:if}/{cmd:in} and missing-value restrictions; if the new variable already exists, Stata reports an error and does not overwrite it.{p_end}

{phang}
Important: with {cmd:model()}, always specify one of {cmd:cate}, {cmd:lb}, or {cmd:ub} explicitly. If all three are omitted, {cmd:predict} returns the upper confidence bound , not the CATE point estimate. Without {cmd:model()}, the default is CATE.{p_end}


{title:Also see}

{psee}  {help grf}: main command for generalized random forests.{p_end}
{psee}  {help grf_estat}: {cmd:estat} subcommand after {cmd:grf} estimation.{p_end}



