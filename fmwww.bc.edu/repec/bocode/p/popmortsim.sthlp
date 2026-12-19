{smcl}
{*      *! version 1.1 2026-12-17}{...}
{viewerjumpto "Syntax" "popmortsim##syntax"}{...}
{viewerjumpto "Description" "popmortsim##description"}{...}
{viewerjumpto "Options" "popmortsim##options"}{...}
{viewerjumpto "Examples" "popmortsim##examples"}{...}
{viewerjumpto "Author" "popmortsim##author"}
{hline}

{title:Title}

{p2colset 5 18 10 2}{...}
{p2col :{hi:popmortsim} {hline 1}} Simulate expected survival using population mortality rates {p_end}	
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}
{p 8 16 2}{cmd:popmortsim} {it:{help newvar:survtime}} {it:{help newvar:event}} {cmd:using} {it:{help filename}} {ifin}{cmd:,}
{opth agediag(varname)} {opth datediag(varname)} [{it:options}]


{synoptset 35 tabbed}{...}
{synopthdr}
{synoptline}

{syntab:Required}
{synopt :{opth agediag(varname)}} age at diagnosis (in years){p_end}
{synopt :{opth datediag(varname)}} date of diagnosis (Stata date){p_end}

{syntab:Options}
{synopt :{opt pmage(name)}} name of age variable in popmort file{p_end}
{synopt :{opt pmyear(name)}} name of calendar year variable in popmort file {p_end}
{synopt :{opt pmother(varlist)}} name of other variables in popmort file{p_end}
{synopt :{opt pmrate(name)}} name of rate variable in popmort file{p_end}
{synopt :{opt pmmaxage(#)}} maximum age in the popmort file {p_end}
{synopt :{opt pmmaxyear(#)}} maximum year in the popmort file {p_end}
{synopt :{opt maxtime(#)}} maximum follow-up time in years {p_end}

{p2colreset}{...}


{marker description}{...}
{title:Description}

{pstd}
{cmd:popmortsim} simulates survival time and death status for individuals using age-, calendar year-, and optionally other characteristic-specific mortality rates from a population mortality file. 

{pstd}
The program generates two new variables. The first contains simulated survival time and the second contains a simulated event indicator, where 1 indicates death and 0 indicates that the individual remains alive until the end of follow-up.

{pstd}
{cmd:using} {it:filename} specifies a file containing general-population mortality rates typically stratified by age, sex, calendar year and potentially other variables. 
In the {cmd:using} file, age must be specified in one-year increments and calendar year in one-year intervals.

{pstd}
For each observation in the dataset, the command uses the individual's age at diagnosis ({cmd:agediag()}) and date of diagnosis ({cmd:datediag()}) to construct intervals during follow-up over which the individual's age and/or calendar year changes. 
The population mortality rate corresponding to each interval is then obtained from the population mortality file.

{pstd}
The simulation is based on the cumulative hazard implied by the supplied population mortality rates. 
Consequently, the population mortality rates should be expressed as hazards or rates on the same time scale as the follow-up intervals, here years.
A random threshold is generated and compared to the cumulative hazard. 
Death is assumed to occur at the time at which the cumulative hazard exceeds the threshold. 
The simulated event indicator is 1 if death occurs within the specified follow-up period and 0 otherwise. 
For individuals who survive beyond the maximum follow-up time, survival time is set to {cmd:maxtime()}.

{pstd}
Observations with missing values of {cmd:agediag()}, {cmd:datediag()} or {cmd:pmother()} variables are excluded, and their simulated values are set to missing.


{marker options}{...}
{title:Options}

{phang}
{opt agediag(varname)} names the variable containing age at diagnosis. This should be in years. It is best to avoid using truncated (integer) age as this assumes that each person was diagnosed on their birthday. This option is required.

{phang}
{opt datediag(varname)} names the variable containing date at diagnosis. This should be a daily date. This option is required.

{phang}
{opt pmage(varname)} gives the name of the age variable in the population mortality file. The default is {cmd:_age}. The age at diagnosis variable in the patient data file cannot have this name.

{phang}
{opt pmyear(varname)} gives the name of the year variable in the population mortality file. The default is {cmd:_year}. The date of diagnosis variable in the patient data file cannot have this name.
If there is no year variable in the population mortality file, use {cmd:pmyear(.)}. 

{phang}
{opt pmother(varlist)} gives all the additional variables in the population mortality file. All variables listed should be in both the data and the population mortality file, with the same names and the same coding. 
Variables specified in {cmd:pmother()} must uniquely identify records in combination with {cmd:pmage()} and {cmd:pmyear()}.

{phang}
{opt pmrate(varname)} name of the rate variable in the population mortality file. The default is {cmd:rate}. The rate should be expressed per person year and must not be missing or negative. 
If you only have one year survival probabilities in the population mortality file, then you can obtain the rate using {cmd:gen rate = -ln(survprob)}, where {cmd:survprob} is the one year survival probability.

{phang}
{opt pmmaxage(#)} specifies the maximum age for which general-population mortality rates are provided in the population mortality file. 
Rates for individuals older than this value are assumed to be the same as for the maximum age {it:#}. The default maximum age is 200.

{phang}
{opt pmmaxyear(#)} specifies the maximum year for which population mortality rates are provided in the population mortality file. 
Rates for individuals still at risk after this year are assumed to be the same as for the maximum year {it:#}. The default maximum year is 10000.

{phang}
{opt maxtime(#)} specifies the maximum follow-up time in years. The default is 10 years. The value must be a positive integer. Individuals for whom the simulated death time exceeds {cmd:maxtime()}
are assigned an event indicator of 0 and a survival time equal to {cmd:maxtime()}.


{marker examples}{...}
{title:Examples}
{pstd}
All examples use the following data setup.

{phang2}
. clear{p_end}
{phang2}
. set seed 27889{p_end}
{phang2}
. set obs 1000{p_end}
{phang2}
. gen agediag = runiform(70,80){p_end}
{phang2}
. gen datediag = runiformint(mdy(1,1,1980), mdy(12,31,1985)){p_end}
{phang2}
. format %d datediag{p_end}
{phang2}
. gen sex = runiformint(1,2){p_end}
{phang2}
. gen dep = runiformint(1,5){p_end}

{pmore}
({stata "popmortsim_example, egnumber(0)":click to run})

{title:Example 1}
{pstd}
Simulate survival time and death indicator using a popmort file with age variable {cmd:_age}, year variable {cmd:_year} and additional stratification by sex.

{phang2}
. popmortsim time dead using https://pclambert.net/data/popmort.dta, ///{p_end}
{p 16 20 2}
agediag(agediag) datediag(datediag) pmother(sex){p_end}

{pmore}
({stata "popmortsim_example, egnumber(1)":click to run})


{title:Example 2}
{pstd}
Set the maximum follow-up time to 20 years. Since the popmort file only includes years up to year 2000, the pmmaxyear option has to be specified to not get an error.

{phang2}
. popmortsim time2 dead2 using https://pclambert.net/data/popmort.dta, ///{p_end}
{p 16 20 2}
agediag(agediag) datediag(datediag) pmother(sex) maxtime(20) pmmaxyear(2000) {p_end}

{pmore}
({stata "popmortsim_example, egnumber(2)":click to run})


{title:Example 3}
{pstd}
Use a popmort file in which deprivation is included. 
Note that the age variable is not {cmd:_age} and the year variable is not {cmd:_year}. Therefore, the variable names need to be specified in the {cmd:pmage()} and {cmd:pmyear()} options, respectively. 

{phang2}
. popmortsim time3 dead3 using https://pclambert.net/data/popmort_NW.dta, ///{p_end}
{p 16 20 2}
agediag(agediag) datediag(datediag) pmage(age) pmyear(year) pmother(sex dep) {p_end}

{pmore}
({stata "popmortsim_example, egnumber(3)":click to run})

{marker author}{...}
{title:Author}

{pstd}
Rebecka Johansson, Department of Medical Epidemiology and Biostatistics, Karolinska Institutet, Sweden.
({browse "mailto:rebecka.johansson.2@ki.se":rebecka.johansson.2@ki.se})




















