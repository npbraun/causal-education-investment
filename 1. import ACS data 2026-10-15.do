/*******************************************************************************

Compulsory Schooling Laws and Human Capital
Import ACS Data and merge on CSLs
Nathan Braun
2026-10-15

*******************************************************************************/

clear all
set more off

global path "/Users/nathanbraun/Downloads/00 - ECN/ECN 372 - Causal Inference/Project"

* 1. Import and Clean ACS Data

use "${path}/0 - Raw Data/usa_00008.dta"

drop sample serial cbserial cluster strata
* Filter to working age population. Do not filter based on employment status
drop if age < 16

* 2. Merge in Postal Codes
rename bpl stfips

merge m:1 stfips using "${path}/0 - Raw Data/stlookup.dta"

* tab _merge
* tab stfips if _merge == 1

keep if _merge==3

drop _merge

* 3. Merge in CSLs (Oreopoulos 2006)

gen yearat14 = birthyr + 14 if birthyr !=.

rename state state_orig
rename postal state

merge m:1 state yearat14 using "${path}/0 - Raw Data/comp schooling laws.dta"

// tab _merge
// tab stfips if _merge == 1

keep if _merge == 3
drop _merge


// 4. Clean values

* Generate Years of completed education from IPUMS ACS EDUCD
gen educ_years = .

* No schooling, preschool, and kindergarten
replace educ_years = 0   if inlist(educd, 2, 11, 12)
replace educ_years = 2 if educd == 10

* Elementary school
replace educ_years = 2.5 if educd == 13
replace educ_years = 1   if educd == 14
replace educ_years = 2   if educd == 15
replace educ_years = 3   if educd == 16
replace educ_years = 4   if educd == 17

replace educ_years = 6.5 if educd == 20
replace educ_years = 5.5 if educd == 21
replace educ_years = 5   if educd == 22
replace educ_years = 6   if educd == 23
replace educ_years = 7.5 if educd == 24
replace educ_years = 7   if educd == 25
replace educ_years = 8   if educd == 26

* High school
replace educ_years = 9   if educd == 30
replace educ_years = 10  if educd == 40
replace educ_years = 11  if educd == 50
replace educ_years = 12  if inrange(educd, 60, 64)

* College, no degree
replace educ_years = 12.5 if educd == 65
replace educ_years = 13   if educd == 70
replace educ_years = 14.5 if educd == 71
replace educ_years = 14   if educd == 80
replace educ_years = 15   if educd == 90

* College degrees
replace educ_years = 14 if inrange(educd, 81, 83)
replace educ_years = 16 if inlist(educd, 100, 101)

* Graduate education
replace educ_years = 17 if educd == 110
replace educ_years = 18 if inlist(educd, 111, 114)
replace educ_years = 19 if educd == 112
replace educ_years = 20 if inlist(educd, 113, 115, 116)

label variable educ_years "Years of completed education"

* Create indicator variable for female

gen female = sex - 1

*Race

// Rather than using fixed effects, because there is a small number of people
// in many groups, we may choose 1 of 2 options:

* 1. Only use data from caucasians

* 2. White/Black/Other

// Choose option 2:
gen race_black = (race == 2) if race!=.
gen race_other = (!inlist(race, 1, 2)) if race!=.

* Generate indicator for Hispanic Ethnicity
gen ethn = (hispan != 0) if hispan !=.

*CSLs

gen csl_16 = (drop==16) if drop !=.
gen csl_g17 = (drop >=17) if drop !=.


* Investment Income (Response variable)
// Value of 999,999 is N/A
// tab incinvst if incinvst == 999999 *(265,016 missing values)
drop if incinvst == 999999

// Bottom coded at -9995 (represents -9,999) for ACS 2000-present
replace incinvst = -9999 if incinvst == -9995

// Helpful to know, but not used to change the data:
// For data from 2000-2002, values are topcoded at 60,000
// For data from 2003 and later, values are topcoded at the 99.5th %ile in state
// When values exceed the topcode, values are recorded as the median of all
// observations above the topcode.


// Observe the distribution:
// sum incinvst
// hist incinvst

// Too many values <= 0 to use log. Should measure only extensive margin

// Use investment as a categorical variable. Does education 
// increase the likelihood of positive investment income?

gen invstpos = (incinvst > 0) if incinvst !=.


// Compare LPM to Logit (Logit with IV is difficult)
// LPM preferred if reasonably close
//
// * Run LPM
// regress invstpos educ_years incwage female age race_black race_other, robust
//
// * Run Logit
// logit invstpos educ_years incwage female age race_black race_other
//
// * Compare Average Marginal Effects (AMEs) directly
// // Mostly very similar, good enough to use LPM moving forward
// quietly regress invstpos educ_years incwage female age race_black race_other, robust
// margins, dydx(*)post
// estimates store lpm
//
// quietly logit invstpos educ_years incwage female age race_black race_other
// margins, dydx(*)post
// estimates store logit_ame
//
// estimates table lpm logit_ame, b(%9.4f) se

save "${path}/1 - Data/ACS_clean_20261025", replace 
