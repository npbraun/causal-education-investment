# causal-education-investment
Steps to reproduce Causal Inference study of Education on Financial Literacy

1. Extract ACS data from 2001 - 2009 surveys from IPUMS. Include education and investment income, birth year, and state of birth, as well as age, sex, and race for control variables.

2. Merge the ACS data with compulsory schooling law data from Oreopoulos (2006), and clean the explanatory and control variables as done in "1.import ACS data". This includes creating the educ_years variable, the legal minimum dropout age in every respondent's birth state when they were 14 years old, simplified race variable, and binary outcome variable creation

3. Perform analysis, as in "2.Analysis". Estimate using OLS and 2SLS IV regressions, including robustness checks for 3 separate birth year cohorts.
