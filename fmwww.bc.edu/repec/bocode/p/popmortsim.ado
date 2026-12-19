*! version 1.1 2026-12-17

program define popmortsim, sortpreserve
	version 16.0
	
	// Define the syntax of the program.
	// The program requires exactly two new variables:
	//   1. survival time
	//   2. event indicator (1 = dead, 0 = alive)
	// It also requires a population mortality file and the age/date at diagnosis.
	
	syntax newvarlist(min=2 max=2) /// first variable: survival time, second variable: event indicator, 1=dead 0=alive
	using/ /// need popmort file 
	[if] [in], /// optional
	agediag(varname) /// age at diagnosis
	datediag(varname) /// date of diagnosis
	[pmage(string) /// name of age variable in popmort file, default is _age
	pmyear(string) /// name of year variable in popmort file, default is _year (pmyear(.) if no year variable)
	pmrate(string) /// name of mortality rate variable in popmort file, default is rate
	pmother(varlist) /// optional: name of other variables in the popmort file, must also be variables in the dataset
	pmmaxage(real 200) /// maximum age in popmort file, default is 200
    pmmaxyear(real 10000) /// maximum year in popmort file, default is 10000
	maxtime(real 10)] /// maximum follow-up time in years, default is 10 years.
	
	
	// Check that date of diagnosis is a numeric Stata date.
	qui capture confirm numeric variable `datediag'
	if _rc {
		di as error "datediag() must be a Stata date"
		exit 198
	}
	
	qui capture confirm numeric variable `agediag'
	if _rc {
		di as error "agediag() must be numeric"
		exit 109
	}
	
	// Mark the observations that satisfy the optional if/in conditions. Also leave out observations with missing age, date or pmother() variables
	marksample touse, novarlist
	markout `touse' `agediag' `datediag'
	if "`pmother'" != "" markout `touse' `pmother', strok
		
	marksample all, novarlist
	qui count if `all' & !`touse'
	if r(N) > 0 di as text "Note: `r(N)' observations with missing `agediag', `datediag' or pmother() values were skipped; " ///
		"their simulated values are missing."
	
	// Get variables from population mortality file
	local usingfilename `using'
	qui describe using "`usingfilename'", varlist short
	local popmortvars `r(varlist)'

	// Set default variable names for the population mortality file.
	// Age defaults to _age, mortality rate to rate, and year to _year.
	if "`pmage'" == "" local pmage _age
	if "`pmrate'" == "" local pmrate rate
	if "`pmyear'" == "" local pmyear _year
	else if "`pmyear'" == "." local pmyear
			
	
	// Check that the maximum age is a positive integer.
	// Population mortality tables are expected to use integer ages.
	if missing(`pmmaxage') | `pmmaxage' <= 0 | ///
	   `pmmaxage' != floor(`pmmaxage') {
		di as error "pmmaxage() must be a positive integer"
		exit 198
	}
		
	// If a year variable is being used, check that the maximum year is a positive integer.
	if "`pmyear'" != "" {
		if missing(`pmmaxyear') | `pmmaxyear' <= 0 | ///
		   `pmmaxyear' != floor(`pmmaxyear') {
			di as error "pmmaxyear() must be a positive integer"
			exit 198
		}
	}
	
	// Check that all variables required from the population mortality file actually exist in that file.
	foreach var in `pmage' `pmyear' `pmother' `pmrate' {
		local varinpopmort: list posof "`var'" in popmortvars
		if !`varinpopmort' {
			di as error "`var' is not in population mortality file"
			exit 198
		
		}
	}
	// Check that variables specified in pmother() are not also being used as the age, year, or mortality-rate variables.
	foreach var in pmage pmyear pmrate {
		local conflict: list pmother & `var'
		if "`conflict'" != "" {
			di as error ///
				"pmother() cannot contain the variable `conflict'"
			exit 198
		}
	}	
	
	// If additional matching variables were specified in pmother(),
	// check that those variables also exist in the current dataset.
	if "`pmother'" != "" {
		foreach var of varlist `pmother' {
			capture confirm variable `var'
			if _rc {
				di as error ///
					"Variable `var' specified in pmother() is not in the dataset"
				exit 198
			}
		}
	}
	
	// Check that the combination of age, year, and any additional
	// matching variables uniquely identifies records in the population mortality file.
	qui capture isid `pmage' `pmyear' `pmother' using `"`usingfilename'"'
	if _rc {
		display as error ///
        "The variables `pmyear' `pmage' `pmother' do not uniquely specify the records in the population mortality file"
		exit 198
	}
	
	// Check that the maximum follow-up time is a positive integer.
	if missing(`maxtime') | `maxtime' <= 0 | `maxtime' != floor(`maxtime') {
		di as error "maxtime() must be a positive integer"
		exit 198
	}
	

	// Age at diagnosis must be non-negative
	qui count if `agediag' < 0 & `touse'
	if r(N) > 0 {
		di as error "`agediag' has negative values"
		exit 198
	}
	
		// warn if someone is already older than pmmaxage() at diagnosis, or diagnosed after pmmaxyear(); they are given the rate at pmmaxage()/pmmaxyear() from the start of follow-up
	qui count if floor(`agediag') > `pmmaxage' & `touse'
	if r(N) > 0 {
		local nover = r(N)
		qui summarize `agediag' if `touse', meanonly
		di as text "Warning: `nover' observations have `agediag' above pmmaxage(`pmmaxage') at diagnosis" ///
			" (maximum " %5.1f r(max) ");" ///
			_n "         they are given the mortality rate at age `pmmaxage' from diagnosis."
	}
	if "`pmyear'" != "" {
		qui count if year(`datediag') > `pmmaxyear' & `touse'
		if r(N) > 0 {
			di as text "Warning: `r(N)' observations were diagnosed after pmmaxyear(`pmmaxyear');" ///
				_n "         they are given the mortality rates for `pmmaxyear' from diagnosis."
		}
	}

	
	// Age/Date at diagnosis must not have the same name as the popmort age or year variables, which are created in the temporary frame
	
	foreach v in `agediag' `datediag' {
		if inlist("`v'", "`pmage'", "`pmyear'") {
			di as error "`v' has the same name as a variable in the population mortality file; rename it"
			exit 198
		}
	}
	
	// Create a temporary ID that uniquely identifies each observation in the original dataset.
	tempvar id link
	gen long `id' = _n if `touse'

	
	// Create a temporary frame containing the observations that will be used in the simulation.
	// Keep only the ID, age/date at diagnosis, and any additional population-mortality matching variables.
	tempname longdata
	frame put `id' `agediag' `datediag' `pmother' if `touse', into(`longdata')
quietly {	
	frame `longdata'{
		gen double timetoagechange = ceil(`agediag')-`agediag' // Calculate the time from diagnosis until the patient's next birthday (i.e., the next integer age).
		replace timetoagechange = 1 if timetoagechange == 0 // If the patient is already exactly an integer age, treat the first age change as occurring one year later rather than immediately.
		gen double timetoyearchange = (mdy(1,1,year(`datediag')+1)-`datediag')/365.25 // Calculate the time from diagnosis until the start of the next calendar year.
		gen byte agefirst = timetoagechange < timetoyearchange // Determine whether the age change occurs before the calendar-year change.
		
		// Expand each individual into multiple rows to represent changes in age and calendar year throughout the specified maximum follow-up period.
		// There are two potential changes per year plus the initial interval.
		local nrows = `maxtime'*2+1
		
		expand `nrows'

		sort `id'
		bysort `id': gen rownum = _n

		gen double timeagechange = floor((rownum-1)/2) + timetoagechange // Calculate the time from diagnosis at which each age change occurs.
		drop timetoagechange

		gen double timeyearchange = floor((rownum-1)/2) + timetoyearchange // Calculate the time from diagnosis at which each calendar-year change occurs.
		drop timetoyearchange

		gen double endofinterval = timeagechange // Initially define the end of each mortality interval using the age-change time.
		drop timeagechange
		
		
		
		replace endofinterval = timeyearchange if mod(rownum, 2) == 0 & agefirst == 1 // If age changes first, use the calendar-year change for alternating intervals where appropriate.
		replace endofinterval = timeyearchange if mod(rownum, 2) == 1 & agefirst == 0 // If the calendar year changes first, use the calendar-year change for the corresponding alternating intervals.
		drop agefirst timeyearchange
		
		
		sort `id' (rownum)
		by `id': gen startofinterval = endofinterval[_n-1] // For each individual, the start of an interval is the end of the previous interval.
		
		replace startofinterval = 0 if missing(startofinterval)
			
		gen `pmage' = floor(`agediag' + startofinterval) // Determine the integer age corresponding to the beginning of each interval.
		replace `pmage' = `pmmaxage' if !missing(`pmage') & `pmage' > `pmmaxage' // Cap age at the maximum age available in the mortality table.
		
		if "`pmyear'" != "" { // If calendar year is being used, determine the calendar year at the beginning of each interval.
			gen `pmyear' = year(floor(`datediag' + startofinterval*365.25+1))
			
			replace `pmyear' = `pmmaxyear' if !missing(`pmyear') & `pmyear' > `pmmaxyear' // Cap calendar year at the maximum year available in the mortality table.
		}

		merge m:1 `pmage' `pmyear' `pmother' using `"`using'"', keep(matched master) keepusing(`pmrate') // Match every simulated interval to the corresponding mortality rate in the population mortality file using age, year, and any additional matching variables.
		
		
		qui count if _merge == 1 // Count intervals for which no matching population mortality record was found.
		if r(N) > 0 {
			// if not all match: compare the unmatched ages/years with the range in the popmort file
			tempname pmf
			frame create `pmf'
			frame `pmf': use `pmage' `pmyear' using `"`using'"', clear
			frame `pmf': summarize `pmage', meanonly
			local pm_minage = r(min)
			local pm_maxage = r(max)
			if "`pmyear'" != "" {
				frame `pmf': summarize `pmyear', meanonly
				local pm_minyear = r(min)
				local pm_maxyear = r(max)
			}
			frame drop `pmf'

			local explained 0
			// ages above the oldest age in the file
			count if _merge == 1 & `pmage' > `pm_maxage'
			if r(N) > 0 {
				local explained 1
				noisily di as error _n ///
				"`r(N)' intervals are at ages above `pm_maxage', the highest age in the population mortality file." _n ///
				"  Specify pmmaxage(`pm_maxage') to use the rate at age `pm_maxage' for all older ages."
			}
			// calendar years after the last year in the file
			if "`pmyear'" != "" {
				count if _merge == 1 & `pmyear' > `pm_maxyear'
				if r(N) > 0 {
					local explained 1
					noisily di as error _n ///
					"`r(N)' intervals are in calendar years after `pm_maxyear', the last year in the population mortality file" _n ///
					"  Specify pmmaxyear(`pm_maxyear') to use the rates for `pm_maxyear' for all later years."
				}
			}
			// ages below the youngest age / years before the first year (no option fixes these)
			count if _merge == 1 & `pmage' < `pm_minage'
			if r(N) > 0 {
				local explained 1
				noisily di as error _n ///
				"`r(N)' intervals are at ages below `pm_minage', the lowest age in the population mortality file; check `agediag'."
			}
			if "`pmyear'" != "" {
				count if _merge == 1 & `pmyear' < `pm_minyear'
				if r(N) > 0 {
					local explained 1
					noisily di as error _n ///
					"`r(N)' intervals are in calendar years before `pm_minyear', the first year in the population mortality file; check `datediag'."
				}
			}
			// anything else: age and year within range, so pmother() values or gaps in the file
			local inrange inrange(`pmage', `pm_minage', `pm_maxage')
			if "`pmyear'" != "" local inrange `inrange' & inrange(`pmyear', `pm_minyear', `pm_maxyear')
			count if _merge == 1 & `inrange'
			if r(N) > 0 | !`explained' {
				noisily di as error _n ///
				"`r(N)' intervals have age and year within the range of the population mortality file but no match;"
				if "`pmother'" != "" noisily di as error ///
				"  check that the values of `pmother' in the data also exist in the population mortality file."
				else noisily di as error ///
				"  check for missing ages or years in the population mortality file."
			}
			exit 198
		}

		
		qui count if missing(`pmrate') | `pmrate' < 0
		if r(N) > 0 {
			noisily di as error "`pmrate' must be non-missing and non-negative in the population mortality file"
			exit 198
		}

		// Calculate the cumulative expected hazard at the end of each interval.
		// Hazard contribution = mortality rate × interval length.'
		sort `id' (rownum)
		by `id': gen double cumhazardend = sum(`pmrate'*(endofinterval - startofinterval))
		drop endofinterval
		
		by `id': gen cumhazardstart = cumhazardend[_n-1] // Calculate the cumulative hazard at the start of each interval.
		replace cumhazardstart = 0 if missing(cumhazardstart) // The cumulative hazard at the beginning of follow-up is zero.
	
	
		by `id': gen Hstar = -ln(runiform()) if _n==1 // Generate one random exponential hazard threshold for each individual.
		
			
		// Determine whether the simulated event occurs within each interval.
		// An event occurs when the individual's random hazard threshold falls between the cumulative hazards at the start and end of the interval.
		by `id': gen event = Hstar[1] > cumhazardstart & Hstar[1] <= cumhazardend
		// For intervals containing an event, calculate the exact simulated event time by interpolating within the interval assuming a constant mortality rate.
		by `id': gen double tstar = startofinterval + (Hstar[1]-cumhazardstart)/`pmrate' if event
		drop startofinterval cumhazardstart cumhazardend

		
		// Create an event indicator variable and a variable containing the time at which the event occurs
		// This is the maximum of the event varaible and the tstar variable respectively
		bysort `id': egen d = max(event)
		bysort `id': egen t = max(tstar)

		replace d = 0 if t > `maxtime' // If an individual has an event after the maxtime, this individual is alive at the end of follow-up and therefore their event indicator is set to 0.
		replace t = `maxtime' if d == 0 // If an individual did not have an event, set their event time to the maximum follow-up time (censoring)
		
		bysort `id' (rownum): keep if _n==1
		drop rownum
		
		local time: word 1 of `varlist'
		local death: word 2 of `varlist'
		
		keep `id' t d
		tempvar tt dd
		rename t `tt'
		rename d `dd'
		rename `tt' `time'
		rename `dd' `death'
	}
}	
	// merge temporary frame to original dataset, adding the time and death variables created by this program
	qui frlink m:1 `id', frame(`longdata') generate(`link')
	qui frget `time' `death', from(`link')
	// Variable labels
	label variable `time'  "Simulated survival time (years), popmortsim"
	label variable `death' "Simulated death indicator (1 = dead, 0 = alive), popmortsim"


end
