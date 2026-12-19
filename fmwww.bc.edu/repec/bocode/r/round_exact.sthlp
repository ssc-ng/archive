{smcl}
{* *! version 4.0.9  13dec2026}{...}
{vieweralsosee "[R] round()" "help round()"}{...}
{viewerjumpto "Syntax" "round_exact##syntax"}{...}
{viewerjumpto "Description" "round_exact##description"}{...}
{viewerjumpto "Remarks" "round_exact##remarks"}{...}
{viewerjumpto "Notes" "round_exact##notes"}{...}
{viewerjumpto "Examples" "round_exact##examples"}{...}
{viewerjumpto "Stored results" "round_exact##results"}{...}
{viewerjumpto "Limitations" "round_exact##limitations"}{...}
{viewerjumpto "References" "round_exact##references"}{...}
{viewerjumpto "Author" "round_exact##author"}{...}
{viewerjumpto "Acknowledgment" "round_exact##acknowledgment"}{...}
{title:Title}

{pstd}
{bf:round_exact} {hline 2} Stable decimal rounding via integer transformation to mitigate floating-point noise.


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:round_exact} {varname} {if} {in} {cmd:,} {opth d(integer)} [{opt gen:erate(newvar)} {opt replace} {opt froms:tring}]

{p 8 16 2}
{cmd:round_exact} {it:#} | {it:"string_literal"} {cmd:,} {opth d(integer)} [{opt froms:tring}]


{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Main}
{p2coldent:* {opth d(integer)}}number of decimal places for rounding; integer from 0 to 15{p_end}
{synopt:{opt gen:erate(newvar)}}create a new variable containing rounded values{p_end}
{synopt:{opt replace}}overwrite the existing variable with rounded values{p_end}
{synopt:{opt froms:tring}}read a string variable or quoted string literal as decimal text, avoiding initial binary conversion noise; required for string input{p_end}
{synoptline}
{p2colreset}{* }
{p 4 6 2}* {opt d(integer)} is required and must be an integer between 0 and 15.


{marker description}{...}
{title:Description}

{pstd}
{cmd:round_exact} addresses floating-point precision artifacts commonly encountered with Stata's built-in {cmd:round(x, unit)} function.
In some cases, rounded results may retain small binary representation differences that can affect equality tests, {cmd:assert}
statements, merges, and other validation procedures.

{pstd}
The command rounds values to a specified decimal precision while producing results that conform more closely to expected
decimal rounding behavior. It is designed for applications in which rounded values are subsequently used in comparisons,
data validation, reporting, tabulation, or reproducibility checks.

{pstd}
The optional {opt fromstring} mode rounds directly from string representations before conversion to numeric storage, allowing
decimal values to be interpreted from their textual form rather than from an existing floating-point approximation.

{pstd}
{bf:New in version 3.1.0:} The command supports {opt fromstring} mode for precision rounding from literals and reports specific counts
for generated vs. changed observations.

{pstd}
{bf:New in version 4.0.0:} Added full support for direct conversion and exact rounding from string variables using either
{opt generate(newvar)} or {opt replace}.

{pstd}
{bf:New in version 4.0.6:} Introduced raw-macro interception for scalar string literals to prevent pre-execution binary
floating-point evaluation. Replaced string regular expressions with pure string operations to accelerate loop performance on
large datasets. Fixed string missing-value handling ({cmd:"."} or empty strings) and replaced internal {cmd:strL} temporary variable
allocations with {cmd:str2045} temporary variables to reduce dataset metadata overhead.

{pstd}
{bf:New in version 4.0.7:} Corrected {opt fromstring} rounding when the first discarded digit is 5 and later discarded digits are
nonzero (for example, {cmd:"1.2351"} with {cmd:d(2)} now rounds to 1.24).

{pstd}
{bf:New in version 4.0.8:} Input validation only; results for valid input are unchanged. Text in scientific notation (for example,
{cmd:"1.5e3"}) now stops with an error when used with {opt fromstring}. In scalar mode, text that Stata cannot read as a number is
returned as missing, as in variable mode. {opt d()} must be an integer between 0 and 15. The abbreviation {cmd:fromstr} is
recognized for scalar string literals. A string variable or quoted literal given without {opt fromstring} stops with a clear
message. Scalar string mode no longer overwrites the global scalars {cmd:__scaled} and {cmd:__res}.

{pstd}
{bf:New in version 4.0.9:} Corrected two rounding errors affecting {cmd:float} variables in numeric mode in version 4.0.8 and
earlier: (1) rounding to an incorrect adjacent decimal value (for example, 12345.62 with {cmd:d(2)} returned 12345.63 and now
returns 12345.62) and (2) incorrectly rounding integer-valued floats (for example, 20000 returned 20000.01 and now returns 20000).
Both errors resulted from an excessively wide tolerance window, previously 4 * epsfloat * z, where z = |x| * 10^{it:d}. For z above
approximately 10^6, this window could span the entire interval between consecutive integers. Version 4.0.9 replaces it with
epsfloat * z + 1e-12, capped at 0.25. Rounding of float values entered as decimals (for example, 3.05) is unaffected. Results for
{cmd:double} variables and for {opt fromstring} remain unchanged.


{marker remarks}{...}
{title:Remarks: Precision and binary representation}

{pstd}
As frequently noted by Nicholas J. Cox, many decimal fractions (such as 0.1 or 0.01) lack exact binary representations,
leading to apparent numerical "noise" in computations. For a detailed discussion of rounding behavior in Stata, see Cox (2018).
For diagnosing exact binary representation using Stata's hexadecimal display formats, see Cox (2006).

{pstd}
Foundational discussion of the architectural limits of digital arithmetic is provided by William Gould. See Gould (2006).

{pstd}
{cmd:round_exact} is based on the observation that integer values are represented exactly in binary whereas many decimal fractions
are not. For a requested precision {it:d}, the command scales each value by 10^{it:d}, transforming the rounding problem into an
integer-domain operation. The scaled value is then evaluated relative to the nearest half-integer boundary. To mitigate
representation noise, {cmd:round_exact} applies machine-precision (epsilon-based) tolerance bounds around those boundaries. Values
that fall within these bounds are treated as numerically equivalent to the intended decimal threshold and are rounded
according to decimal rather than binary semantics.

{pstd}
After the rounding decision is made, the result is rescaled to the original decimal precision and stored as a
double-precision numeric value. Because the procedure minimizes reliance on fractional binary units at the decision point,
it often produces results that correspond more closely to common decimal expectations than direct floating-point rounding.
This behavior can improve the stability of comparisons, assertions, merges, reproducibility checks, and other workflows in
which agreement at a specified decimal precision is of primary interest.

{pstd}
The command operates on the finite-precision values available in memory and does not alter Stata's underlying floating-point
representation. Consequently, differences that are smaller than machine-representable precision cannot be recovered once
lost during storage.

{pstd}
When {opt fromstring} is specified with a scalar string (e.g., {cmd:"3.635"}), the macro text is parsed directly prior to binary
conversion. This guarantees exact decimal tie-breaking (e.g., rounding {cmd:"3.635"} to {cmd:3.64} rather than failing due to binary
representation down to 3.6349999...).


{marker notes}{...}
{title:Notes}

{pstd}
{cmd:round_exact} modifies stored numeric values rather than display formatting. Unlike display formats (such as {cmd:%9.2f}), which
affect only presentation, the command stores values so that they compare equal to the corresponding decimal literals in
{cmd:==} and {cmd:assert} statements, within the limits described under Limitations.

{pstd}
When {opt replace} is combined with {opt fromstring}, the string variable is dropped and the new double variable is given its name, so
the converted variable is placed last in the dataset and the original variable's label and format are not kept.


{marker examples}{...}
{title:Examples}

{pstd}Rounding a numeric literal:{p_end}
{phang2}{cmd:. round_exact 0.3, d(1)}{p_end}
{phang2}{cmd:. assert r(val) == 0.3}{p_end}

{pstd}Rounding a string literal (exact tie-breaker parsing):{p_end}
{phang2}{cmd:. round_exact "3.635", d(2) fromstring}{p_end}
{phang2}{cmd:. assert r(val) == 3.64}{p_end}
{phang2}{cmd:. round_exact "-1.005", d(2) fromstring}{p_end}
{phang2}{cmd:. assert r(val) == -1.01}{p_end}

{pstd}Rounding a variable in a dataset (in-place replacement):{p_end}
{phang2}{cmd:. sysuse nlsw88, clear}{p_end}
{phang2}{cmd:. round_exact wage, d(2) replace}{p_end}

{pstd}Creating a new rounded variable:{p_end}
{phang2}{cmd:. sysuse auto, clear}{p_end}
{phang2}{cmd:. round_exact gear_ratio, d(1) generate(gr_rounded)}{p_end}
{phang2}{cmd:. list gear_ratio gr_rounded in 1/5}{p_end}

{pstd}Converting and rounding string representations as double-precision numeric variables:{p_end}
{phang2}{cmd:. clear}{p_end}
{phang2}{cmd:. input str12 price}{p_end}
{phang2}"0.3"{p_end}
{phang2}"0.15"{p_end}
{phang2}"3.635"{p_end}
{phang2}"-1.005"{p_end}
{phang2}"0.005"{p_end}
{phang2}"+2.15"{p_end}
{phang2}"."{p_end}
{phang2}{cmd:. end}{p_end}

{pstd}Generating a new rounded double variable from string:{p_end}
{phang2}{cmd:. round_exact price, d(2) generate(price_num) fromstring}{p_end}
{phang2}{cmd:. assert price_num[3] == 3.64}{p_end}

{pstd}In-place conversion from string to double with rounding:{p_end}
{phang2}{cmd:. round_exact price, d(2) replace fromstring}{p_end}
{phang2}{cmd:. confirm numeric variable price}{p_end}
{phang2}{cmd:. list}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:round_exact} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(val)}}rounded value (when rounding a literal {it:#} or string literal){p_end}
{synopt:{cmd:r(N_generated)}}number of non-missing observations created (when using {opt generate()}){p_end}
{synopt:{cmd:r(N_changed)}}number of observations where the value actually changed (when using {opt replace}); with {opt fromstring}, the number of non-missing observations converted from string{p_end}


{marker limitations}{...}
{title:Limitations}

{pstd}
{cmd:round_exact} is a practical tolerance rule within Stata's floating-point arithmetic. It does not overcome the inherent limits of
binary floating-point arithmetic and does not alter Stata's numerical engine. Only {opt fromstring} input is rounded exactly,
because the decimal text is evaluated directly. Applications requiring exact decimal precision beyond these limits should use
fixed-point (scaled-integer) representations or an external decimal tool.

{pstd}
{it:Recommended operating range.} The tolerance window grows with the scaled magnitude |x| * 10^{it:d}. For variables stored as
{cmd:double}, keep |x| * 10^{it:d} below about 10^12; this is a recommendation, not a guarantee of correct rounding below that
value. Beyond about 5.6 * 10^14, every value is treated as a tie and rounded up.

{pstd}
{it:float variables.} For {cmd:float} variables the window is epsfloat * z + 1e-12 (epsfloat = 2^-23), twice the largest conversion
error of a float, and never more than 0.25. It reaches 0.1 at about |x| * 10^{it:d} = 8 * 10^5. Above about 4 * 10^6 a float can
no longer resolve the requested decimal places, so rounding decisions may be incorrect. Float data that carry more digits than
{it:d} can also be affected. I strongly recommend against recasting a float variable to double before calling {cmd:round_exact}: the stored values do not
change, but the command then no longer allows for float precision and the rounded results can differ. Pass float variables as
they are. Variables stored as {cmd:double} from the start need no preparation. To avoid the problem for float data, store such
variables as {cmd:double} when they are created, or use {opt fromstring} on the original text.

{pstd}
{it:Accumulated error.} The tolerance reflects the representation error of a single scaling operation, not arbitrary accumulated
arithmetic error. Rounding intermediate results at each stage that is stored at fixed precision limits the accumulation.

{pstd}
{it:Differences.} Subtracting two rounded values can reintroduce binary noise (for example, 6.7 - 6.6 is slightly above 0.1 and
6.6 - 6.5 is slightly below it). Apply {cmd:round_exact} to the difference before comparing it with a threshold.

{pstd}
{it:Ties.} Exact midpoints are rounded away from zero. For negative values this differs from Stata's {cmd:round()}, which resolves
exact negative midpoints toward positive infinity (in Stata 19.5, {cmd:round(-2.5)} is -2, whereas {cmd:round_exact} returns -3).

{pstd}
{it:String input.} With {opt fromstring}, input must be plain decimal text. {cmd:"."}, empty strings, and any other text that Stata
cannot read as a number are returned as missing. Text in scientific notation stops with an error.


{marker references}{...}
{title:References}

{p 4 8 2}
Cox, N. J. 2006. Stata tip 33: Sweet sixteen: Hexadecimal formats and precision problems. {it:Stata Journal} 6(2): 282–283.{p_end}

{p 4 8 2}
Cox, N. J. 2018. Speaking Stata: From rounding to binning. {it:Stata Journal} 18(3): 741–754.{p_end}

{p 4 8 2}
Gould, W. 2006. Mata Matters: Precision. {it:Stata Journal} 6(4): 550–560.{p_end}

{p 4 8 2}
IEEE. 2019. {it:IEEE Standard for Floating-Point Arithmetic}. IEEE Std 754-2019. New York: Institute of Electrical and Electronics Engineers.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Anne Fengyan Shi{p_end}
{pstd}
Pew Research Center{p_end}
{pstd}
Email: {browse "mailto:AShi@pewresearch.org":AShi@pewresearch.org}{p_end}


{marker acknowledgment}{...}
{title:Acknowledgment}

{pstd}
Version 3 was revised based on feedback from Daniel Klein.{p_end}
