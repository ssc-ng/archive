{smcl}
{* *! version 2.0  20dec2026}{...}
{cmd:help doiplot}{right: (See also: {browse "https://www.epigear.com/index_files/metaxl.html"})}
{hline}



{title:Title}

{pstd} {cmd:doiplot} {hline 2} A postestimation program after {helpb metan} for the visualization of asymmetry and heterogeneity in meta-analysis



{title:Syntax}

{p 8 14 2} {cmd: doiplot} {it:varlist} {ifin} [, options]

{pstd} {it:varlist} should contain the two variables created by a prior run of  {helpb metan} as part of the {it:result set} in the form of:

{p2col 9 22 23 3:{it:_ES} {it:_seES}}    (effect size and standard error) {it:Ratio-based or proportion effect estimates will automatically be appropriately transformed by} {helpb metan}.



{title:Description}

{pstd} {cmd:doiplot} generates the Doi plot and its variants (combination with the Galbraith plot), as well as the funnel and Galbraith plots.
The plots also include the LFK index (with its interpretation) and Egger's test P-value as a note.
The Doi plot replaces the conventional scatter (funnel) plot of precision versus effect with a folded normal quantile (Z-score) versus effect plot.
Combined with the Galbraith plot, the Doi-Galbraith plot delivers a combined graphical overview of both study symmetry and heterogeneity at a glance.

{pstd} After the graph is drawn, {cmd:doiplot} displays a summary of the two limbs of the Doi plot and an interpretation of the LFK index,
following the recommendations of Furuya-Kanamori et al. (2025) (see {help doiplot##interpretation:Interpretation} below).



{title:Options}

{pstd} {cmd:dp} (the default) plots only the Doi plot with the LFK index as a note.

{pstd} {cmd:dg} plots an overlay of the Doi plot and Galbraith plot with a note reporting the LFK index.

{pstd} {cmd:fp} plots the conventional funnel plot with a note reporting Egger's P-value.

{pstd} {cmd:gp} plots the Galbraith plot.



{marker interpretation}{...}
{title:Interpretation}

{pstd}{ul:Structure of the Doi plot}{p_end}

{pstd} The Doi plot is a modified normal quantile plot: absolute Z-scores are plotted in reverse order on the Y-axis against effect sizes on the X-axis.
The study with the smallest absolute Z-score (the most precise study) forms the {it:tip} of the plot, and a vertical line through it divides the plot
into two regions. The remaining studies form the two {it:limbs} of the plot rather than its body. In the absence of asymmetry the plot looks like a
symmetrical inverted "V" (or mountain) with the tip at the top.

{pstd}{ul:Reading the shape of the plot}{p_end}

{pstd} Visual assessment of the Doi plot rests on three features of the two limbs: their {it:spread} (how far they extend from the centre line),
their {it:descent} (how far down they fall from the tip) and the {it:number of studies} on each. Three typical patterns are:

{p 8 12 2} 1. {bf:Small-study effects:} the two limbs hold similar numbers of studies and descend equally from the tip, but one limb moves further away
from the centre line as study size decreases (unequal spread).{p_end}

{p 8 12 2} 2. {bf:Publication bias:} one limb holds fewer studies and descends less from the tip; its spread matches the other limb as far as it goes,
pointing to studies that are missing (unequal descent).{p_end}

{p 8 12 2} 3. {bf:Combined effects:} both limbs descend equally, but one limb holds fewer studies that are spread more widely, suggesting both small-study
effects and possible missing studies.{p_end}

{pstd} To help with this, {cmd:doiplot} reports for each limb the number of studies, the descent from the tip (largest |Z| on the limb minus |Z| at the tip)
and the spread from the centre line (largest absolute distance of a study's effect size from that of the tip). These are descriptive aids to the
visual assessment, not tests.

{pstd}{ul:Quantifying asymmetry with the LFK index}{p_end}

{pstd} The LFK index quantifies the asymmetry of the Doi plot, taking into account both the number of studies and their distance on either side of the
most precise study. It is an effect size (analogous to a mean difference, with 0 as its null value), not a statistical test, and does not depend on
the number of studies (k). It is classified as:

{p2colset 9 30 32 2}{...}
{p2col:|LFK| < 1}no asymmetry{p_end}
{p2col:1 <= |LFK| <= 2}minor asymmetry{p_end}
{p2col:|LFK| > 2}major asymmetry{p_end}
{p2colreset}{...}

{pstd} As the LFK index moves away from 0, asymmetry may arise from random error (chance), systematic error, or both. Beyond |1| the observed asymmetry is
more likely to be due to systematic error than to chance, although the overlap between the two only becomes small beyond |3|.

{pstd}{ul:Sources of asymmetry}{p_end}

{pstd} Neither the Doi plot nor the LFK index assesses publication bias as such. Asymmetry may arise from:

{p 8 12 2} 1. reporting biases, including publication bias (systematic error);{p_end}
{p 8 12 2} 2. true heterogeneity (systematic error);{p_end}
{p 8 12 2} 3. small-study effects (systematic error);{p_end}
{p 8 12 2} 4. artifacts of the data and chance variation (random error).{p_end}

{pstd}{ul:Recommendations}{p_end}

{p 8 12 2} {bf:Number of studies.} The Doi plot can be meaningfully interpreted with as few as five studies (funnel plots typically need ten or more).
The LFK index remains interpretable when k is small, but chance asymmetry becomes more frequent as k falls, so visual assessment of the Doi plot
remains essential in small meta-analyses.{p_end}

{p 8 12 2} {bf:Context.} Interpret asymmetry in light of the study design and evidence base. In meta-analyses of randomized trials, asymmetry is more
likely to reflect publication and/or reporting bias. In meta-analyses of observational studies, it is more likely to reflect small-study effects,
including differences in confounding and selection bias between smaller and larger studies. Stratifying studies by quality or risk of bias
to examine asymmetry should be avoided, as it can create spurious asymmetry within strata; bias-adjusted meta-analysis using quality or risk-of-bias
assessments may be preferred.{p_end}

{p 8 12 2} {bf:Egger's test.} The P-value from Egger's test (and similar P-value-based tests) depends heavily on k: with few studies, it misses
asymmetry, and with many studies, it may flag a symmetrical set of studies. It should not be relied upon to assess asymmetry. It is reported
by the {cmd:fp} option for comparison only.{p_end}

{p 8 12 2} {bf:Approach.} Use the Doi plot for the initial visual assessment of asymmetry and the LFK index to quantify its degree.{p_end}

{pstd} {cmd:doiplot} displays a caution when fewer than 5 studies are included, and a reminder to rely on visual assessment when fewer than 10 are included.



{title:Examples}

{pstd} The data for the example is taken from Ross Harris (2006), originally prepared for {stata "help metan9":metan9}. {p_end}
{phang2} {stata "use http://fmwww.bc.edu/repec/bocode/m/metan_example_data, clear":. use http://fmwww.bc.edu/repec/bocode/m/metan_example_data, clear} {p_end}

{pstd} Generating _ES _seES with metan. {p_end}
{phang2}{stata "quietly metan tdeath tnodeath cdeath cnodeath, or ivhet nograph":. quietly metan tdeath tnodeath cdeath cnodeath, or ivhet nograph} {p_end}

{pstd} The Doi plot (default). {p_end}
{phang2}{stata "doiplot _ES _seES":. doiplot _ES _seES} {p_end}

{pstd} The Doi-Galbraith plot. {p_end}
{phang2}{stata "doiplot _ES _seES, dg":. doiplot _ES _seES, dg} {p_end}

{pstd} Displaying the saved results, including the LFK index. {p_end}
{phang2}{stata "return list":. return list} {p_end}
{phang2}{stata "display r(lfk)":. display r(lfk)} {p_end}



{title:Stored results}

{pstd} {cmd:doiplot} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(k)}}number of studies{p_end}
{synopt:{cmd:r(lfk)}}LFK index{p_end}
{synopt:{cmd:r(egger_p)}}Egger's test P-value{p_end}
{synopt:{cmd:r(es_tip)}}effect size of the most precise study (tip of the Doi plot){p_end}
{synopt:{cmd:r(n_left)}}number of studies on the left limb{p_end}
{synopt:{cmd:r(n_right)}}number of studies on the right limb{p_end}
{synopt:{cmd:r(descent_left)}}descent of the left limb from the tip (|Z|){p_end}
{synopt:{cmd:r(descent_right)}}descent of the right limb from the tip (|Z|){p_end}
{synopt:{cmd:r(spread_left)}}spread of the left limb from the centre line (effect size scale){p_end}
{synopt:{cmd:r(spread_right)}}spread of the right limb from the centre line (effect size scale){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(lfk_class)}}LFK index classification: no, minor or major asymmetry{p_end}



{title:Authors}

{pstd} Chang Xu, Department of Population Medicine, College of Medicine, Qatar University, Qatar{p_end}
{pstd} {browse "mailto:xuchang2016@runbox.com?subject=XC Stata enquiry":xuchang2016@runbox.com}{p_end}


{pstd} Luis Furuya-Kanamori, UQ Centre for Clinical Research, The University of Queensland, Australia{p_end}


{pstd} Suhail A.R. Doi, Department of Population Medicine, College of Medicine, Qatar University, Qatar{p_end}
{pstd} {browse "mailto:sardoi@gmx.net?subject=Stata enquiry":sardoi@gmx.net}{p_end}



{title:References}

{pstd} Egger M, Davey Smith G, Schneider M, Minder C. Bias in meta-analysis detected by a simple, graphical test. BMJ. 1997;315(7109):629-634.{p_end}

{pstd} Furuya-Kanamori L, Barendregt JJ, Doi SAR. 2018.  A new improved graphical and quantitative method for detecting bias in meta-analysis. Int J Evid Based Healthc 16: 195-203.{p_end}

{pstd} Furuya-Kanamori L, Xu C, Lin L, Doan T, Chu H, Thalib L, Doi SAR. P value-driven methods were underpowered to detect publication bias: analysis of Cochrane review meta-analyses. J Clin Epidemiol. 2020;118:86-92. {p_end}

{pstd} Furuya-Kanamori L, Rousou X, Kostoulas P, Doi SAR. Examining and interpreting Doi plot asymmetry in meta-analyses of randomized controlled trials. J Evid Based Med. 2025;18(3):e70063. {browse "https://doi.org/10.1111/jebm.70063":doi:10.1111/jebm.70063}{p_end}

{pstd} Galbraith R. Graphical display of estimates having differing standard errors. Technometrics, 1988; 30(3): 271–281 {p_end}

{pstd} Sterne JA, Gavaghan D, Egger M. Publication and related bias in meta-analysis: power of statistical tests and prevalence in the literature. J Clin Epidemiol. 2000;53(11):1119-1129.{p_end}


{title:Funding}

{pstd} This work was supported by Program Grant #NPRP10-0129-170274 from the Qatar National Research Fund (a member of Qatar Foundation). The findings herein reflect the work and are solely the responsibility of the authors.{p_end}
{pstd} LFK was supported by an Australian National Health and Medical Research Council Fellowship (APP1158469).
