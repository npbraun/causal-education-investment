/*******************************************************************************

Compulsory Schooling Laws and Human Capital
Regression Analysis
Nathan Braun
2026-12-02

*******************************************************************************/

cap log close
clear all
set more off

global path "~/Downloads/00 - ECN/ECN 372 - Causal Inference/Project"
log using "${path}/Logs/Analysis.txt", replace text

use "${path}/1 - Data/ACS_clean_20261025.dta"

****** Label Variables ************
label variable csl_16 "Dropout Age of 16"
label variable csl_g17 "Dropout Age Greater than or Equal to 17"
label variable age "Age"
label variable sex "Sex"
label variable race_black "Race Black"
label variable race_other "Race Other"
label variable invstpos "Positive Investment Income Indicator"

********************** OLS with Clustered Standard Errors **********************
global controls "age sex race_black race_other"
// areg invstpos educ_years ${controls} i.year, absorb(state) vce(cluster state)

eststo clear
eststo ols: areg invstpos educ_years ${controls} i.year, absorb(state) vce(cluster state)

esttab ols using "${path}/TeX/ols_results.tex", replace ///
	booktabs label se(3) b(3) ///
	keep(invstpos educ_years) ///
	order(invstpos educ_years) ///
	stats(N, fmt(0) labels("Observations")) ///
	nonotes ///
	addnotes( ///
	"Sample: All individuals above age 16." ///
	"Outcome: Indicator equal to one if the individual has positive investment income." ///
	"Unit of observation: Individual." ///
	"Standard errors clustered at the state level, reported in parentheses." ///
	"State and year fixed effects included." ///
	"Age, sex, and race demographic controls." ///
	"* \$p<0.05\$, ** \$p<0.01\$, *** \$p<0.001\$." ///
	)
	


**************************** First Stage Regression ****************************


areg educ_years csl_16 csl_g17 ${controls}, absorb(state year) vce(cluster state)

*************************** Reduced Form Regression ****************************

regress invstpos csl_16 ${controls}, robust

************************************* 2SLS *************************************

// ivregress 2sls invstpos ${controls} ///
//     (educ_years = csl_16 csl_g17), ///
//     absorb(state year) vce(cluster state) first
//	
// estat firststage
* F-statistic of 11.52 suggests a strong first stage

* Result: Each additional year of education causes a 0.57 percentage-point decrease in the probability of earning positive investment income,
* after controlling for age, sex, race, and state and year fixed effects. The estimate is statistically insignificant.

************************************ Table *************************************
eststo clear

eststo first: areg educ_years csl_16 csl_g17 ${controls}, absorb(state year) vce(cluster state)
test csl_16 csl_g17
estadd scalar F_stat = r(F)

eststo second: ivregress 2sls invstpos ${controls} ///
    (educ_years = csl_16 csl_g17), ///
    absorb(state year) vce(cluster state)
estat firststage


esttab first second using "${path}/TeX/2sls_results.tex", replace ///
	booktabs label se(3) b(3) ///
	mtitles("First Stage (Years of Education)" "2SLS (Positive Investment)") ///
	keep(educ_years csl_16 csl_g17) ///
	order(educ_years csl_16 csl_g17) ///
	stats(F_stat N, fmt(2 0) labels("First-Stage F-stat" "Observations")) ///
	addnotes( ///
        "Sample: All individuals above age 16." ///
        "Outcome: Indicator equal to one if the individual has positive investment income." ///
        "Unit of observation: Individual." ///
        "Standard errors clustered at the state level, reported in parentheses." ///
        "State and year fixed effects included." ///
		"Age, sex, and race demographic controls." ///
		"* p<0.05, ** p<0.01, *** p<0.001." ///
    )

*********************** ROBUSTNESS CHECK: USE 16+ AS IV ***********************
* Plot education by minimum dropout age: check relationship
preserve

collapse (mean) educ_years, by(drop)

twoway ///
    (scatter educ_years drop) ///
    (lfit educ_years drop), ///
    xlabel(12(1)20) ///
    xtitle("Minimum Legal Dropout Age") ///
    ytitle("Average Years of Completed Education") ///
    title("Education and Minimum Dropout Age") ///
    legend(order(1 "Mean education" 2 "Linear fit"))

restore
* Use >=16 as the only IV now

preserve 

gen csl_g16 = (drop >=16) if drop !=.
label variable csl_g16 "Dropout Age Greater than or Equal to 16"

// ivregress 2sls invstpos ${controls} ///
//     (educ_years = csl_g16), ///
//     absorb(state year) vce(cluster state) first
//	
// estat firststage
* F-statistic of 8.17 implies strong first stage

* Result: Each additional year of education causes a 2.1 percentage-point increase in the probability of earning positive investment income,
* after controlling for age, sex, race, and state and year fixed effects. The estimate is statistically insignificant.

************************************ Table *************************************
eststo clear

eststo first: areg educ_years csl_g16 ${controls}, absorb(state year) vce(cluster state)
test csl_g16
estadd scalar F_stat = r(F)

eststo second: ivregress 2sls invstpos ${controls} ///
    (educ_years = csl_g16), ///
    absorb(state year) vce(cluster state)
estat firststage


esttab first second using "${path}/TeX/2sls_results_alt_iv.tex", replace ///
	booktabs label se(3) b(3) ///
	mtitles("First Stage (Years of Education)" "2SLS (Positive Investment)") ///
	keep(educ_years csl_g16) ///
	order(educ_years csl_g16) ///
	stats(F_stat N, fmt(2 0) labels("First-Stage F-stat" "Observations")) ///
	nonotes /// 
	addnotes( ///
        "Sample: All individuals above age 16." ///
        "Outcome: Indicator equal to one if the individual has positive investment income." ///
        "Unit of observation: Individual." ///
        "Standard errors clustered at the state level, reported in parentheses." ///
        "State and year fixed effects included." ///
		"Age, sex, and race demographic controls." ///
		"* p<0.05, ** p<0.01, *** p<0.001." ///
    )
restore

******* Pre-existing cohort trends ********

preserve

collapse (mean) educ_years, by(birthyr drop)

twoway ///
	(connected educ_years birthyr if drop < 16, ///
		lcolor(navy) msymbol(square)) ///
    (connected educ_years birthyr if drop == 16, ///
        lcolor(red) msymbol(circle)) ///
    (connected educ_years birthyr if drop >= 17, ///
        lcolor(green) msymbol(triangle)), ///
    xtitle("Birth Year") ///
    ytitle("Average Years of Completed Education") ///
    legend(order(1 "Dropout age < 16" 2 "Dropout age = 16" 3 "Dropout age >= 17")) ///
    title("Education by Birth Cohort and Dropout-Age Exposure")

graph export "${path}/TeX/education_dropout_age.pdf", ///
    as(pdf) replace

restore

tab birthyr drop

* There are very very few observations where the minimum age is less than 16, and none for people between 1931 and 1962

**************** ROBUSTNESS CHECK: DROP <16, USE 16 AS BASE ********************
* Plot education by minimum dropout age: check relationship
preserve 

drop if (drop < 16)

// ivregress 2sls invstpos ${controls} ///
//     (educ_years = csl_g17), ///
//     absorb(state year) vce(cluster state) first
//	
// estat firststage
* F-statistic of 8.17 implies strong first stage

* Result: Each additional year of education causes a 2.1 percentage-point increase in the probability of earning positive investment income,
* after controlling for age, sex, race, and state and year fixed effects. The estimate is statistically insignificant.

************************************ Table *************************************
eststo clear

eststo first: areg educ_years csl_g17 ${controls}, absorb(state year) vce(cluster state)
test csl_g17
estadd scalar F_stat = r(F)

eststo second: ivregress 2sls invstpos ${controls} ///
    (educ_years = csl_g17), ///
    absorb(state year) vce(cluster state)
estat firststage


esttab first second using "${path}/TeX/2sls_results_base_16.tex", replace ///
	booktabs label se(3) b(3) ///
	mtitles("First Stage (Years of Education)" "2SLS (Positive Investment)") ///
	keep(educ_years csl_g17) ///
	order(educ_years csl_g17) ///
	stats(F_stat N, fmt(2 0) labels("First-Stage F-stat" "Observations")) ///	
		addnotes( ///
        "Sample: Individuals for whom the dropout age was at least 16." ///
        "Outcome: Indicator equal to one if the individual has positive investment income." ///
        "Unit of observation: Individual." ///
        "Standard errors clustered at the state level, reported in parentheses." ///
        "State and year fixed effects included." ///
		"Age, sex, and race demographic controls." ///
		"* p<0.05, ** p<0.01, *** p<0.001." ///
    )
restore

**************** ROBUSTNESS CHECK: DROP BIRTHYR < 1932 ********************
* Plot education by minimum dropout age: check relationship
preserve 

drop if (birthyr < 1932)

// ivregress 2sls invstpos ${controls} ///
//     (educ_years = csl_16 csl_g17), ///
//     absorb(state year) vce(cluster state) first
//	
// estat firststage
* F-statistic of 20.81 implies a very strong first stage

* Result: Each additional year of education causes a 1.9 percentage-point decrease in the probability of earning positive investment income,
* after controlling for age, sex, race, and state and year fixed effects. The estimate is statistically significant.

************************************ Table *************************************
eststo clear

eststo first: areg educ_years csl_16 csl_g17 ${controls}, absorb(state year) vce(cluster state)
test csl_16 csl_g17
estadd scalar F_stat = r(F)

eststo second: ivregress 2sls invstpos ${controls} ///
    (educ_years = csl_16 csl_g17), ///
    absorb(state year) vce(cluster state)
estat firststage


esttab first second using "${path}/TeX/2sls_results_pre_1932.tex", replace ///
	booktabs label se(3) b(3) ///
	mtitles("First Stage (Years of Education)" "2SLS (Positive Investment)") ///
	keep(educ_years csl_16 csl_g17) ///
	order(educ_years csl_16 csl_g17) ///
	stats(F_stat N, fmt(2 0) labels("First-Stage F-stat" "Observations")) ///
	addnotes( ///
        "Sample: Individuals born before 1932." ///
        "Outcome: Indicator equal to one if the individual has positive investment income." ///
        "Unit of observation: Individual." ///
        "Standard errors clustered at the state level, reported in parentheses." ///
        "State and year fixed effects included." ///
		"Age, sex, and race demographic controls." ///
		"* p<0.05, ** p<0.01, *** p<0.001." ///
    )

restore

**************** ROBUSTNESS CHECK: BIRTHYR BETWEEN 32-61 ********************
* Plot education by minimum dropout age: check relationship
preserve 

keep if (birthyr >= 1932 & birthyr <= 1961)

// ivregress 2sls invstpos ${controls} ///
//     (educ_years = csl_16 csl_g17), ///
//     absorb(state year) vce(cluster state) first
//	
// estat firststage
* F-statistic of 8.17 implies strong first stage

* Result: Each additional year of education causes a 2.1 percentage-point increase in the probability of earning positive investment income,
* after controlling for age, sex, race, and state and year fixed effects. The estimate is statistically insignificant.

************************************ Table *************************************
eststo clear

eststo first: areg educ_years csl_16 csl_g17 ${controls}, absorb(state year) vce(cluster state)
test csl_16 csl_g17
estadd scalar F_stat = r(F)

eststo second: ivregress 2sls invstpos ${controls} ///
    (educ_years = csl_16 csl_g17), ///
    absorb(state year) vce(cluster state)
estat firststage


esttab first second using "${path}/TeX/2sls_results_between.tex", replace ///
	booktabs label se(3) b(3) ///
	mtitles("First Stage (Years of Education)" "2SLS (Positive Investment)") ///
	keep(educ_years csl_16 csl_g17) ///
	order(educ_years csl_16 csl_g17) ///
	stats(F_stat N, fmt(2 0) labels("First-Stage F-stat" "Observations")) ///	
	addnotes( ///
        "Sample: Individuals born between 1932 and 1961, inclusive." ///
        "Outcome: Indicator equal to one if the individual has positive investment income." ///
        "Unit of observation: Individual." ///
        "Standard errors clustered at the state level, reported in parentheses." ///
        "State and year fixed effects included." ///
		"Age, sex, and race demographic controls." ///
		"* p<0.05, ** p<0.01, *** p<0.001." ///
    )
restore

**************** ROBUSTNESS CHECK: DROP BIRTHYR > 1961 ********************
* Plot education by minimum dropout age: check relationship
preserve 

drop if (birthyr > 1961)

// ivregress 2sls invstpos ${controls} ///
//     (educ_years = csl_16 csl_g17), ///
//     absorb(state year) vce(cluster state) first
//	
// estat firststage
* F-statistic of 8.17 implies strong first stage

* Result: Each additional year of education causes a 2.1 percentage-point increase in the probability of earning positive investment income,
* after controlling for age, sex, race, and state and year fixed effects. The estimate is statistically insignificant.

************************************ Table *************************************
eststo clear

eststo first: areg educ_years csl_16 csl_g17 ${controls}, absorb(state year) vce(cluster state)
test csl_16 csl_g17
estadd scalar F_stat = r(F)

eststo second: ivregress 2sls invstpos ${controls} ///
    (educ_years = csl_16 csl_g17), ///
    absorb(state year) vce(cluster state)
estat firststage


esttab first second using "${path}/TeX/2sls_results_post_1961.tex", replace ///
	booktabs label se(3) b(3) ///
	mtitles("First Stage (Years of Education)" "2SLS (Positive Investment)") ///
	keep(educ_years csl_16 csl_g17) ///
	order(educ_years csl_16 csl_g17) ///
	stats(F_stat N, fmt(2 0) labels("First-Stage F-stat" "Observations")) ///	
	addnotes( ///
        "Sample: Individuals born after 1961." ///
        "Outcome: Indicator equal to one if the individual has positive investment income." ///
        "Unit of observation: Individual." ///
        "Standard errors clustered at the state level, reported in parentheses." ///
        "State and year fixed effects included." ///
		"Age, sex, and race demographic controls." ///
		"* p<0.05, ** p<0.01, *** p<0.001." ///
    )
	
restore

log close
