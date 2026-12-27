{smcl}
{pstd}Version 0.7.1. See VALIDATION.md for final native validation evidence and limitations.
{title:ecobounds_cv -- stylized compensating-variation loss}

{pstd}Stylized welfare model; not an estimated demand model.
{p 8 12 2}{cmd:ecobounds_cv} [{cmd:if}] [{cmd:in}], {cmd:budget(}{it:var}{cmd:)} {cmd:alpha(}{it:var}{cmd:)} {cmd:p0(}{it:var}{cmd:)} {cmd:pclean(}{it:var}{cmd:)} {cmd:pdirty(}{it:var}{cmd:)} {cmd:cap(}{it:var}{cmd:)} {cmd:generate(}{it:newvar}{cmd:)}

{pstd}Utility x^(1-alpha)*(qclean+qdirty)^alpha. The composite good price is one; baseline energy service is available at price p0, with no binding nonprice constraint. Post-policy cleaner fuel has a finite capacity cap; other fuel unbounded. Both have identical service efficiency in these units. All monetary values share a reference period. Budget and prices positive, alpha strictly between zero and one, cap nonnegative and finite. The new variable is the expenditure required at post-policy prices to achieve baseline utility, minus baseline consumption budget. Positive means loss; negative means gain. No state calibration or causal interpretation is implied.

{title:Related documentation}
{pstd}See {help ecobounds} and docs/USER_MANUAL.pdf in the distribution ZIP. Version 0.7.1 passed native Stata 17 IC on Windows; see VALIDATION.md for scope and limitations.

{title:Author}
{pstd}Badr Aboufarasse, PhD. {browse "https://aboufarasse.github.io/ecobounds/":Project website}.
