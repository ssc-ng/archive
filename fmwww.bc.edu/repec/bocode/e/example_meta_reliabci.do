* example_meta_reliabci.do                                  Dirk Enzmann, 26dec2026
*
* Reliability of a scale in 35 countries: meta-analysis with -reliabci- and -meta-
* Data: self-control items of the ISRD3 study (isrd3_selfcontrol.dta, part of the package)
version 16
preserve                           // data in memory are restored at the end of the do-file

use isrd3_selfcontrol, clear
notes                              // source, contents, and license of the data

* 1. One factor does not fit all nine items (RMSEA = .13), as there are three facets. Thus,
*    only the items of one facet are analyzed: risk seeking
reliabci selfc01-selfc09

* 2. Omega in each country; the results are saved in riskseeking.dta
bysort country: reliabci selfc04-selfc06, meta(riskseeking, replace)

* 3. Random-effects meta-analysis: the mean omega is .81, but the prediction interval shows
*    that values between .68 and .90 can be expected in a comparable country
use riskseeking, clear
meta summarize, transform(Omega: invlogit) predinterval sort(es)
local mean = invlogit(r(theta))
meta forestplot, transform(Omega: invlogit) predinterval(95, lcolor(cranberry)) sort(es) ///
     markeropts(msize(small) mcolor(navy)) ciopts(lcolor(navy)) ///
     omarkeropts(mcolor(cranberry)) name(forest, replace)

* 4. Omega is unusually low in Indonesia: are the results different without this country?
*    (In the output, "f(@): invlogit(@)" means that the results are transformed from the logit
*    scale back to omega by invlogit(); f(theta) is thus the mean omega. Use its confidence
*    interval, not Std. err. and z)
meta summarize if study != "Indonesia", transform(Omega: invlogit) predinterval nostudies

* 5. Graph of all countries, sorted by omega, with the mean of the meta-analysis as reference line
use isrd3_selfcontrol, clear
bysort country: reliabci selfc04-selfc06, bygraph(sort xline(`mean', lpattern(dash)))

* For coefficient alpha, add option -alpha- to -reliabci-, and use transform(Alpha: efficacy)
* and local mean = 1 - exp(r(theta))
