
*-------------------------------------------------------------------------------
* Project: Climate Change Opinion Analysis (Data from Howe et al.)
* Author: Betania Alves
* Date: February 2026
* Purpose: Data cleaning, integrity checks, descriptive statistics,
*          and regression analysis
*-------------------------------------------------------------------------------

* 1. SETUP & ENVIRONMENT
*-------------------------------------------------------------------------------

version 17
clear all
set more off

* Define output directory
local output_dir "."

* Install estout if necessary
capture which esttab
if _rc {
    ssc install estout
}

* 2. IMPORT DATA
*-------------------------------------------------------------------------------

import delimited ///
    "https://course-resources.minerva.edu/uploaded_files/mke/Y6azen/howe-2016-data.csv", ///
    clear case(preserve)

* Keep only state-level observations
keep if GeoType == "State"

* 3. DATA INTEGRITY CHECKS
*-------------------------------------------------------------------------------

* Verify geographic identifiers are unique
isid GEOID

* Check for missing values in key analysis variables
misstable summarize supportRPS discuss mediaweekly

* 4. FEATURE ENGINEERING
*-------------------------------------------------------------------------------

* Initialize region variable
generate str12 region = "Other"

* Assign states to analytical regions
replace region = "Southeast" if ///
    inlist(GeoName, "District of Columbia", "Virginia", "Alabama", ///
    "Arkansas", "Florida", "Georgia", "Kentucky", "Louisiana", ///
    "Mississippi") | ///
    inlist(GeoName, "North Carolina", "South Carolina", ///
    "Tennessee", "West Virginia")

replace region = "West" if ///
    inlist(GeoName, "Alaska", "California", "Colorado", "Hawaii", ///
    "Idaho", "Montana", "Nevada", "Oregon", "Utah") | ///
    inlist(GeoName, "Washington", "Wyoming")

replace region = "Southwest" if ///
    inlist(GeoName, "Arizona", "New Mexico", "Oklahoma", "Texas")

replace region = "Northeast" if ///
    inlist(GeoName, "Connecticut", "Delaware", "Maine", "Maryland", ///
    "Massachusetts", "New Hampshire", "New Jersey", "New York", ///
    "Pennsylvania") | ///
    inlist(GeoName, "Rhode Island", "Vermont")

replace region = "Midwest" if ///
    inlist(GeoName, "Illinois", "Indiana", "Iowa", "Kansas", ///
    "Michigan", "Minnesota", "Missouri", "Nebraska", ///
    "North Dakota") | ///
    inlist(GeoName, "Ohio", "South Dakota", "Wisconsin")

* Verify that all observations were assigned to a region
assert region != "Other"

* Create numeric identifier for categorical analysis
encode region, gen(region_id)

label variable region "Analytical region"
label variable region_id "Numeric region identifier"

* Check regional distribution
tabulate region

* 5. DESCRIPTIVE STATISTICS
*-------------------------------------------------------------------------------

preserve

* Restrict analysis to Northeast
keep if region == "Northeast"

* Display average opposition scores
display "--- Average Opposition Scores (Northeast) ---"

foreach var of varlist CO2limitsOppose regulateOppose ///
    supportRPSOppose fundrenewablesOppose {

    quietly summarize `var'

    display "`var': " %9.2f r(mean) "%"
}

* 6. REGRESSION ANALYSIS
*-------------------------------------------------------------------------------

* Objective: Identify factors associated with support for RPS.

* Model 1: Discussion frequency
quietly regress supportRPS discuss, vce(robust)
estimates store m1

* Model 2: Discussion frequency and media consumption
quietly regress supportRPS discuss mediaweekly, vce(robust)
estimates store m2

* 7. EXPORT RESULTS
*-------------------------------------------------------------------------------

* Display regression results
estimates table m1 m2, ///
    star stats(N r2) ///
    b(%9.3f) se(%9.3f) ///
    title("Regression Results - Northeast")

* Export results to CSV
esttab m1 m2 using "`output_dir'/regression_results.csv", replace csv ///
    b(%9.3f) se(%9.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2, fmt(%9.0fc %9.3f)) ///
    title("Regression Results - Northeast")

* 8. VISUALIZATION
*-------------------------------------------------------------------------------

* Visualize discussion frequency and RPS support
twoway ///
    (scatter supportRPS discuss, mcolor(navy%70)) ///
    (lfit supportRPS discuss, lcolor(red)), ///
    title("Discussion vs. Policy Support (Northeast)") ///
    xtitle("Discussion frequency (%)") ///
    ytitle("Support for RPS (%)") ///
    legend(off) ///
    scheme(s2color)

* Save graph
graph export "`output_dir'/northeast_rps_graph.png", replace width(2000)

* 9. RESTORE DATA
*-------------------------------------------------------------------------------

restore

* End of do-file
