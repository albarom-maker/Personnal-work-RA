********************************************************************************
* Growth and Debt: Were Reinhart & Rogoff Right?                               *
* Reproduction and update of Reinhart, C. M. and Rogoff, K. S. (2010),         *
* "Growth in a Time of Debt", American Economic Review, 100(2), 573-578.       *
*                                                                              *
* Author:   Romain Albert, Master's student, UCLouvain (personal work)         *
* Data:     Eurostat: gov_10dd_edpt1, nama_10_gdp, prc_hicp_aind               *
*           (27 EU countries, 1995-2025)                                       *
* Snapshot: 14/12/2026                                                         *
* Software: Stata 15 or later                                                  *
********************************************************************************

*------------------------------------------------------------------------------*
* Contents                                                                     *
*------------------------------------------------------------------------------*

* PART I. DATA
*   0. Settings
*   1. Data download
*   2. Construction of the panel
*   3. Descriptive statistics
* PART II. REPRODUCTION AND UPDATE, 27 EU COUNTRIES, 1996-2024
*   4. Growth and inflation by debt bin
*   5. Figure 1. Real public debt since 2007
*   6. Figures 2 and 3. EU27; Belgium, Netherlands, France, Germany
*   7. Table 1. Growth by debt bin and country
*   8. Appendix Tables 1 and 2
* PART III. ROBUSTNESS (1996-2025)
*   9. Table E1. Growth and inflation by debt bin
*   10. Figure E1. Growth by debt bin
*   11. Table E2. Fixed-effects regressions
* PART IV. OUTPUT FOR THE PAPER
*   12. LaTeX table rows

********************************************************************************
* PART I. DATA                                                                 *
********************************************************************************

*------------------------------------------------------------------------------*
* 0. Settings                                                                  *
*------------------------------------------------------------------------------*

/* NOTE:
 Run the file as is: the project folder is located automatically (set global
 ROOT to skip the search). DOWNLOAD = 1 retrieves the data from the sources
 and falls back on data/raw/snapshot/ if a download fails; DOWNLOAD = 0 uses
 the snapshot only. Stata 15 or later; no user-written package required.
*/

version 15
clear all
set more off
set scheme s2color
* Graphs are exported to output/ without opening windows (restored at the end)
set graphics off

global RR_VERSION "2026-12-14i"
display as result _n "reproduction.do, version $RR_VERSION"

* Optional: folder that contains reproduction.do. Leave empty: the code
* finds the folder by itself (see NOTE 1).
global ROOT ""

* Program: look for the project folder under a base folder, down to a given
* depth. A complete project folder has reproduction.do and the snapshot. A
* folder with reproduction.do alone (the file downloaded on its own) is kept
* in global RR_CAND.
capture program drop rr_search
program define rr_search, rclass
    args base depth
    capture confirm file "`base'/data/raw/snapshot/eurostat_debt.csv"
    if !_rc {
        local ok 0
        capture confirm file "`base'/reproduction.do"
        if !_rc local ok 1
        capture confirm file "`base'/rr_project.txt"
        if !_rc local ok 1
        if `ok' {
            return local root "`base'"
            exit
        }
    }
    if `"$RR_CAND"' == "" {
        capture local dofiles : dir "`base'" files "reproduction*.do"
        if !_rc & `"`dofiles'"' != "" global RR_CAND "`base'"
    }
    if `depth' <= 0 exit
    capture local subs : dir "`base'" dirs "*"
    if _rc exit
    foreach d of local subs {
        if substr("`d'", 1, 1) == "." continue
        if inlist(lower("`d'"), "appdata", "library", "application data", "node_modules", "windows") continue
        if inlist(lower("`d'"), "program files", "program files (x86)", "programdata", "system32") continue
        rr_search "`base'/`d'" `=`depth' - 1'
        if `"`r(root)'"' != "" {
            return local root `"`r(root)'"'
            exit
        }
    }
end

global RR_CAND ""
if `"$ROOT"' == "" {
    local home : env USERPROFILE
    if `"`home'"' == "" local home : env HOME
    local home = subinstr(`"`home'"', char(92), "/", .)
    local pwd  = subinstr(`"`c(pwd)'"', char(92), "/", .)
    * Search order: current folder, then the usual places of the user folder
    local bases `""`pwd'" 0 "`pwd'" 3 "`home'/Downloads" 3 "`home'/Documents" 4 "`home'/Desktop" 3 "`home'/OneDrive" 5 "`home'" 3"'
    while `"`bases'"' != "" & `"$ROOT"' == "" {
        gettoken b bases : bases
        gettoken dpt bases : bases
        if `"`b'"' == "" | `"`b'"' == "/" continue
        quietly rr_search "`b'" `dpt'
        if `"`r(root)'"' != "" global ROOT `"`r(root)'"'
    }
}

* Standalone use: reproduction.do was downloaded on its own. The code then
* creates a project folder "rr-reproduction" next to it (or in the current
* folder), marks it with rr_project.txt, and gets the snapshot from GitHub.
if `"$ROOT"' == "" {
    local base = cond(`"$RR_CAND"' != "", `"$RR_CAND"', subinstr(`"`c(pwd)'"', char(92), "/", .))
    global ROOT "`base'/rr-reproduction"
    capture mkdir "$ROOT"
}
global ROOT = subinstr(`"$ROOT"', char(92), "/", .)
capture mkdir "$ROOT/data"
capture mkdir "$ROOT/data/raw"
capture mkdir "$ROOT/data/raw/snapshot"
capture cd "$ROOT/data/raw/snapshot"
if _rc {
    display as error _n "Cannot create or use the folder $ROOT"
    display as error "Set global ROOT in section 0 to a folder where Stata can write."
    exit 603
}
quietly cd "$ROOT"
capture confirm file "$ROOT/reproduction.do"
if _rc {
    tempname mk
    file open `mk' using "$ROOT/rr_project.txt", write text replace
    file write `mk' "Project folder of reproduction.do (Reinhart-Rogoff reproduction)" _n
    file close `mk'
}

* Snapshot files: if one is missing, download it from the GitHub repository
local ghbase1 "https://raw.githubusercontent.com/albarom-maker/Personnal-work-RA/main/reinhart-rogoff-eurostat/data/raw/snapshot"
local ghbase2 "https://raw.githubusercontent.com/albarom-maker/ROI-return-euro-dollar/main/reinhart-rogoff-eurostat/data/raw/snapshot"
foreach f in eurostat_debt.csv eurostat_gdp.csv eurostat_hicp.csv {
    capture confirm file "$ROOT/data/raw/snapshot/`f'"
    if _rc {
        capture copy "`ghbase1'/`f'" "$ROOT/data/raw/snapshot/`f'", replace
        if _rc capture copy "`ghbase2'/`f'" "$ROOT/data/raw/snapshot/`f'", replace
        if _rc display as text "  Snapshot `f' not available: the live download will be used"
        else   display as text "  Snapshot `f' downloaded from GitHub"
    }
}
global RAW     "$ROOT/data/raw"
global SNAP    "$ROOT/data/raw/snapshot"
global DERIVED "$ROOT/data/derived"
global OUT     "$ROOT/output"

global DOWNLOAD 1

* Period of the report: 1996-2024
global UPDEND   2024

* Eurostat: years, and the 13 EU countries of the R&R advanced sample (robustness)
global EU_START 1995
global EU_END   2025
global RR13 "AT BE DK FI FR DE EL IE IT NL PT ES SE"
* Report: EU members before 2004 (EU-15 without the UK), EU/IMF programme
* countries 2008-2013 (Figure 1), and the four countries of Figure 3
global EU14     "AT BE DK FI FR DE EL IE IT LU NL PT ES SE"
global EUCRISIS "HU LV RO EL IE PT ES CY"
global EUFIG3   "BE NL FR DE"

capture mkdir "$ROOT/data"
capture mkdir "$RAW"
capture mkdir "$DERIVED"
capture mkdir "$OUT"

capture log close
log using "$OUT/reproduction.log", replace text

*------------------------------------------------------------------------------*
* 1. Data download                                                             *
*------------------------------------------------------------------------------*

/* NOTE:
 Eurostat SDMX 2.1 API: general (S13) and central (S1311) government gross
 debt, % GDP (gov_10dd_edpt1); real GDP growth (nama_10_gdp, CLV_PCH_PRE);
 HICP inflation (prc_hicp_aind, RCH_A_AVG). Snapshot of 14/12/2026 if the
 download fails.
*/

** 1.0 Program: stop with a clear message if a snapshot file is needed but missing
capture program drop rr_needsnap
program define rr_needsnap
    args f
    capture confirm file "$SNAP/`f'"
    if _rc {
        display as error _n "The download failed and the snapshot $SNAP/`f' is missing."
        display as error "Check the internet connection, or download the folder"
        display as error "data/raw/snapshot/ from the GitHub repository."
        exit 601
    }
end

** 1.1 Eurostat
local geos "AT+BE+BG+CY+CZ+DE+DK+EE+EL+ES+FI+FR+HR+HU+IE+IT+LT+LU+LV+MT+NL+PL+PT+RO+SE+SI+SK"
local api  "https://ec.europa.eu/eurostat/api/dissemination/sdmx/2.1/data"
local opts "format=SDMX-CSV&startPeriod=$EU_START&endPeriod=$EU_END"

local key_debt "gov_10dd_edpt1/A.PC_GDP.S13+S1311.GD.`geos'"
local key_gdp  "nama_10_gdp/A.CLV_PCH_PRE.B1GQ.`geos'"
local key_hicp "prc_hicp_aind/A.RCH_A_AVG.CP00.`geos'"

foreach ds in debt gdp hicp {
    local ok 0
    if $DOWNLOAD == 1 {
        display as text _n "Downloading Eurostat `ds'"
        capture copy "`api'/`key_`ds''?`opts'" "$RAW/eurostat_`ds'_tmp.csv", replace
        if _rc == 0 {
            * Minimal check: the file does contain observations
            capture {
                import delimited using "$RAW/eurostat_`ds'_tmp.csv", clear varnames(1) ///
                    case(lower) encoding(utf-8) stringcols(_all)
                confirm variable obs_value time_period geo
                assert _N > 0
            }
            if _rc == 0 local ok 1
        }
        if `ok' {
            copy "$RAW/eurostat_`ds'_tmp.csv" "$RAW/eurostat_`ds'.csv", replace
            display as result "  OK: `=_N' observations"
        }
        else display as error "  Download of `ds' failed: using the snapshot"
        capture erase "$RAW/eurostat_`ds'_tmp.csv"
    }
    if !`ok' {
        rr_needsnap "eurostat_`ds'.csv"
        copy "$SNAP/eurostat_`ds'.csv" "$RAW/eurostat_`ds'.csv", replace
        display as text "  eurostat_`ds': snapshot"
    }
}

*------------------------------------------------------------------------------*
* 2. Construction of the panel                                                 *
*------------------------------------------------------------------------------*

/* NOTE:
 g = real GDP growth (%), infl = HICP inflation (%), debt_gg and debt_cg =
 general and central government gross debt (% GDP).
*/

** 2.1 Eurostat panel
* Public debt (% of GDP), two concepts
import delimited using "$RAW/eurostat_debt.csv", clear varnames(1) case(lower) ///
    encoding(utf-8) stringcols(_all)
keep if unit == "PC_GDP" & na_item == "GD" & inlist(sector, "S13", "S1311")
gen year  = real(time_period)
gen debt_ = real(obs_value)
gen str2 s = cond(sector == "S13", "gg", "cg")
keep geo year s debt_
reshape wide debt_, i(geo year) j(s) string
tempfile eudebt
save `eudebt'

* Real GDP growth (%)
import delimited using "$RAW/eurostat_gdp.csv", clear varnames(1) case(lower) ///
    encoding(utf-8) stringcols(_all)
keep if unit == "CLV_PCH_PRE" & na_item == "B1GQ"
gen year = real(time_period)
gen g    = real(obs_value)
keep geo year g
tempfile eugdp
save `eugdp'

* HICP inflation (annual average rate, %)
import delimited using "$RAW/eurostat_hicp.csv", clear varnames(1) case(lower) ///
    encoding(utf-8) stringcols(_all)
keep if unit == "RCH_A_AVG" & coicop == "CP00"
gen year = real(time_period)
gen infl = real(obs_value)
keep geo year infl

merge 1:1 geo year using `eugdp', nogenerate
merge 1:1 geo year using `eudebt', nogenerate
keep if inrange(year, $EU_START, $EU_END)

encode geo, gen(cid)
xtset cid year

label var debt_gg "General government gross debt, Maastricht (% GDP)"
label var debt_cg "Central government gross debt (% GDP)"
label var g       "Real GDP growth (%)"
label var infl    "HICP inflation (%)"

gen byte rr13 = 0
foreach c of global RR13 {
    replace rr13 = 1 if geo == "`c'"
}
label var rr13 "R&R sample country (13 EU countries)"

gen byte covid = inlist(year, 2020, 2021)
label var covid "Years 2020-2021"

* Countries with a complete S1311 series over 1996-EU_END
bysort geo: egen n_cg = count(debt_cg) if inrange(year, 1996, $EU_END)
bysort geo: egen n_cg_max = max(n_cg)
gen byte cg_full = (n_cg_max == $EU_END - 1996 + 1)
drop n_cg n_cg_max
label var cg_full "Complete central government debt series since 1996"
xtset cid year

gen debt_gg_l1 = L.debt_gg
label var debt_gg_l1 "General government debt in t-1 (% GDP)"

* Average growth over the next 5 years (t+1 to t+5)
gen g_f5 = (F1.g + F2.g + F3.g + F4.g + F5.g) / 5
label var g_f5 "Average growth t+1 to t+5 (%)"

* R&R debt bins: <30, 30-60, 60-90, 90 and above
label define bin 1 "<30%" 2 "30-60%" 3 "60-90%" 4 ">=90%"
foreach v in debt_gg debt_cg debt_gg_l1 {
    gen byte cat_`v' = 1 if `v' < 30
    replace  cat_`v' = 2 if `v' >= 30 & `v' < 60
    replace  cat_`v' = 3 if `v' >= 60 & `v' < 90
    replace  cat_`v' = 4 if `v' >= 90 & !missing(`v')
    label values cat_`v' bin
}
rename (cat_debt_gg cat_debt_cg cat_debt_gg_l1) (cat_gg cat_cg cat_gg_l1)

order geo cid year rr13 cg_full covid debt_gg debt_cg debt_gg_l1 cat_* g g_f5 infl
sort geo year
compress
save "$DERIVED/eu_panel.dta", replace

*------------------------------------------------------------------------------*
* 3. Descriptive statistics: country names, groups and summary statistics      *
*------------------------------------------------------------------------------*

/* NOTE:
 Debt = general government gross debt (S13, % GDP): central government debt
 (S1311) is complete over 1996-2024 for 10 countries only. Growth starts in
 1996 (Malta: 2001). Groups: 14 members before 2004 (EU-15 without the United
 Kingdom), 13 members since 2004, and the 8 countries with an EU/IMF financial
 assistance programme in 2008-2013 (Figure 1).
*/

use "$DERIVED/eu_panel.dta", clear
capture drop country
gen str12 country = ""
foreach pair in "AT Austria" "BE Belgium" "BG Bulgaria" "CY Cyprus" "CZ Czechia"    ///
    "DE Germany" "DK Denmark" "EE Estonia" "EL Greece" "ES Spain" "FI Finland"   ///
    "FR France" "HR Croatia" "HU Hungary" "IE Ireland" "IT Italy" "LT Lithuania" ///
    "LU Luxembourg" "LV Latvia" "MT Malta" "NL Netherlands" "PL Poland"          ///
    "PT Portugal" "RO Romania" "SE Sweden" "SI Slovenia" "SK Slovakia" {
    gettoken c nm : pair
    quietly replace country = strtrim("`nm'") if geo == "`c'"
}
capture drop eu14 nms crisis
gen byte eu14 = 0
foreach c of global EU14 {
    quietly replace eu14 = 1 if geo == "`c'"
}
gen byte nms = 1 - eu14
gen byte crisis = 0
foreach c of global EUCRISIS {
    quietly replace crisis = 1 if geo == "`c'"
}
label var country "Country"
label var eu14    "EU member before 2004 (EU-15 without the UK)"
label var nms     "EU member since 2004"
label var crisis  "EU/IMF programme country, 2008-2013"
save "$DERIVED/eu_panel.dta", replace

* Descriptive statistics (Table 1 of the report)
tempfile edesc
postfile epost str12 period str8 var long n double mean sd p50 using `edesc', replace
foreach yend in $UPDEND {
    foreach v in g infl debt_gg {
        quietly summarize `v' if inrange(year, 1996, `yend') & !missing(g, debt_gg), detail
        post epost ("1996--`yend'") ("`v'") (r(N)) (r(mean)) (r(sd)) (r(p50))
    }
    quietly summarize debt_cg if inrange(year, 1996, `yend') & !missing(g, debt_cg), detail
    post epost ("1996--`yend'") ("debt_cg") (r(N)) (r(mean)) (r(sd)) (r(p50))
}
postclose epost
use `edesc', clear
format mean sd p50 %9.2f
list, sepby(period) noobs
save "$OUT/eu_desc.dta", replace

********************************************************************************
* PART II. REPRODUCTION AND UPDATE, 27 EU COUNTRIES, 1996-2024                 *
********************************************************************************

*------------------------------------------------------------------------------*
* 4. Growth and inflation by debt bin                                          *
*------------------------------------------------------------------------------*

/* NOTE:
 Debt bins: <30, 30-60, 60-90, >=90% of GDP. Samples: EU27, EU14, new members
 (NMS), central government debt (CG, available country-years), and Belgium,
 the Netherlands, France and Germany.
*/

capture program drop eubins
program define eubins
    syntax [if], spec(string) yend(integer) debt(varname)
    marksample touse, novarlist
    quietly replace `touse' = 0 if missing(g) | missing(`debt')
    tempvar b
    quietly gen byte `b' = 1 + (`debt' >= 30) + (`debt' >= 60) + (`debt' >= 90) if `touse'
    forvalues k = 1/4 {
        quietly summarize g if `b' == `k', detail
        local n  = r(N)
        local mg = r(mean)
        local dg = r(p50)
        quietly summarize infl if `b' == `k', detail
        local mi = r(mean)
        local di = r(p50)
        local nc = 0
        if `n' > 0 {
            quietly levelsof geo if `b' == `k', local(gl)
            local nc : word count `gl'
        }
        post eubpost ("`spec'") (`yend') (`k') (`n') (`nc') (`mg') (`dg') (`mi') (`di')
    }
end

use "$DERIVED/eu_panel.dta", clear
postfile eubpost str8 spec int yend byte bin int n int n_countries ///
    double mean_g med_g mean_infl med_infl using "$OUT/eu_bins.dta", replace
foreach yend in $UPDEND {
    local yr "inrange(year, 1996, `yend')"
    eubins if `yr',         spec("EU27") yend(`yend') debt(debt_gg)
    eubins if `yr' & eu14,  spec("EU14") yend(`yend') debt(debt_gg)
    eubins if `yr' & nms,   spec("NMS")  yend(`yend') debt(debt_gg)
    eubins if `yr',         spec("CG")   yend(`yend') debt(debt_cg)
    foreach c of global EUFIG3 {
        eubins if `yr' & geo == "`c'", spec("`c'") yend(`yend') debt(debt_gg)
    }
}
postclose eubpost

use "$OUT/eu_bins.dta", clear
capture label define bin 1 "<30%" 2 "30-60%" 3 "60-90%" 4 ">=90%"
label values bin bin
format mean_g med_g mean_infl med_infl %7.2f
list, sepby(spec yend) noobs abbreviate(12)
save "$OUT/eu_bins.dta", replace
export delimited using "$OUT/eu_bins.csv", replace

* Program used by Figures 2 and 3: bars for average and median growth by
* debt bin (left axis), line for median inflation (right axis)
capture program drop rrfig
program define rrfig
    syntax , spec(string) yend(integer) title(string) [note(string) name(string) bins(string) NODRAW]
    if "`name'" == "" local name "g_`spec'_`yend'"
    if `"`bins'"' == "" local bins "$OUT/eu_bins.dta"
    preserve
    use `"`bins'"', clear
    quietly keep if spec == "`spec'" & yend == `yend'
    quietly expand 2
    bysort bin: gen byte stat = _n
    gen double x  = 3 * bin - 3 + stat
    gen double gy = cond(stat == 1, mean_g, med_g)
    gen double iy = med_infl if stat == 1
    gen double xi = 3 * bin - 1.5
    sort x
    twoway (bar gy x if stat == 1, barwidth(0.9) color(gs11))                     ///
           (bar gy x if stat == 2, barwidth(0.9) color(gs5))                      ///
           (connected iy xi if stat == 1, yaxis(2) lcolor(black) mcolor(black) msymbol(O)), ///
        xlabel(1.5 "Below 30%" 4.5 "30 to 60%" 7.5 "60 to 90%" 10.5 "90% and above", noticks) ///
        xtitle("Debt/GDP") ytitle("Real GDP growth (%)")                         ///
        ytitle("Inflation (%)", axis(2)) yline(0, lcolor(gs10))                   ///
        legend(order(1 "Average growth" 2 "Median growth" 3 "Median inflation (right axis)") rows(1) size(small)) ///
        title(`"`title'"', size(medsmall)) note(`"`note'"', size(vsmall))         ///
        graphregion(color(white)) name(`name', replace) `nodraw'
    restore
end

*------------------------------------------------------------------------------*
* 5. Figure 1. Cumulative increase in real public debt since 2007              *
*------------------------------------------------------------------------------*

/* NOTE:
 Real debt = debt/GDP times the real GDP index, i.e. nominal debt deflated
 by the GDP deflator (Eurostat has no debt level in the snapshot), 2007 = 100.
*/

foreach yend in $UPDEND {
    use "$DERIVED/eu_panel.dta", clear
    sort geo year
    gen double lgr = ln(1 + g / 100) if inrange(year, 2008, `yend')
    by geo: gen double cum = sum(lgr)
    keep if inlist(year, 2007, `yend')
    keep geo country crisis year debt_gg cum
    reshape wide debt_gg cum, i(geo country crisis) j(year)
    gen double idx = 100 * debt_gg`yend' / debt_gg2007 * exp(cum`yend')
    rename debt_gg`yend' debt_end
    gen byte grp = cond(crisis, 1, 2)
    sort grp country
    gen int pos = _n + (grp == 2)
    quietly count if grp == 1
    local pos_crisisavg = r(N) + 1
    local pos_otheravg  = _N + 2

    preserve
    collapse (mean) idx debt_end, by(grp)
    gen int pos = cond(grp == 1, `pos_crisisavg', `pos_otheravg')
    gen str30 country = cond(grp == 1, "Programme country average", "Average for others")
    replace grp = 3
    tempfile avg
    save `avg'
    restore
    append using `avg'
    sort pos
    format idx debt_end %6.1f
    list pos country idx debt_end, noobs abbreviate(12)
    export delimited pos country idx debt_end using "$OUT/fig1_eu_`yend'.csv", replace

    capture label drop poslab
    forvalues j = 1/`=_N' {
        label define poslab `=pos[`j']' "`=country[`j']'", add
    }
    label values pos poslab
    quietly summarize pos
    local ymax = r(max)
    quietly summarize idx
    local xmax = ceil(r(max) / 50) * 50 + 60
    gen double xtxt = `xmax' - 20
    gen str6 dlab = string(debt_end, "%4.0f")

    * Share of countries with debt above 100% of GDP in the final year
    quietly count if grp < 3 & debt_end > 100 & !missing(debt_end)
    local n100 = r(N)
    quietly count if grp < 3 & !missing(debt_end)
    local ntot = r(N)
    local s100 : display %3.0f 100 * `n100' / `ntot'
    local s100 = strtrim("`s100'")
    display as result "Debt/GDP above 100% in `yend': `n100' of `ntot' countries (`s100'%)"

    twoway (bar idx pos if grp == 1, horizontal base(0) barwidth(0.7) color(gs4))   ///
           (bar idx pos if grp == 2, horizontal base(0) barwidth(0.7) color(gs11))  ///
           (bar idx pos if grp == 3, horizontal base(0) barwidth(0.7) color(black)) ///
           (scatter pos xtxt, msymbol(none) mlabel(dlab) mlabposition(0) mlabcolor(black) mlabsize(vsmall)), ///
        yscale(reverse range(0 `ymax')) ylabel(1(1)`ymax', valuelabel angle(0) labsize(vsmall) nogrid) ///
        ytitle("") xtitle("Real general government debt, 2007 = 100, in `yend'")       ///
        xline(100, lcolor(gs8)) xlabel(#6) xscale(range(0 `xmax'))                     ///
        text(0 `=`xmax'-20' "Debt/GDP `yend'", size(vsmall))                            ///
        legend(off) graphregion(color(white))                                          ///
        title("Figure 1. Cumulative increase in real public debt since 2007, 27 EU countries, to `yend'", size(medsmall)) ///
        note("Countries with general government debt above 100% of GDP in `yend': `n100' of `ntot' (`s100'%)." ///
             "General government debt deflated by the GDP deflator. Source: Eurostat.", size(vsmall)) ///
        name(fig1eu, replace)
    graph export "$OUT/fig1_eu_`yend'.png", name(fig1eu) replace width(1600)
}

*------------------------------------------------------------------------------*
* 6. Figures 2 and 3. Debt, growth and inflation                               *
*------------------------------------------------------------------------------*

/* NOTE:
 Figure 2: 27 EU countries. Figure 3: Belgium, the Netherlands, France and
 Germany, 1996-2024. Program rrfig of section 4.
*/

foreach yend in $UPDEND {
    rrfig, spec("EU27") yend(`yend') ///
        title("Figure 2. Government debt, growth and inflation: 27 EU countries, 1996-`yend'") ///
        note("General government debt. Source: Eurostat.") name(fig2eu)
    graph export "$OUT/fig2_eu_`yend'.png", name(fig2eu) replace width(1600)

    local panels ""
    foreach c of global EUFIG3 {
        local nm = cond("`c'" == "BE", "Belgium", cond("`c'" == "NL", "Netherlands", ///
                   cond("`c'" == "FR", "France", "Germany")))
        rrfig, spec("`c'") yend(`yend') ///
            title("`nm', 1996-`yend'") name(e_`c') nodraw
        local panels "`panels' e_`c'"
    }
    graph combine `panels', cols(2) graphregion(color(white)) xsize(12) ysize(9) ///
        title("Figure 3. General government debt, growth and inflation, 1996-`yend'", size(medsmall)) ///
        note("Source: Eurostat.", size(vsmall)) name(fig3eu4, replace)
    graph export "$OUT/fig3_eu_4countries_`yend'.png", name(fig3eu4) replace width(2000)
}

*------------------------------------------------------------------------------*
* 7. Table 1. Real GDP growth by debt level, by country                        *
*------------------------------------------------------------------------------*

foreach yend in $UPDEND {
    use "$DERIVED/eu_panel.dta", clear
    keep if inrange(year, 1996, `yend') & !missing(g, debt_gg)
    gen byte bin = 1 + (debt_gg >= 30) + (debt_gg >= 60) + (debt_gg >= 90)

    preserve
    contract bin
    tempfile nobs
    save `nobs'
    restore

    bysort geo: egen start = min(year)
    collapse (mean) g (min) start, by(geo country bin)
    reshape wide g, i(geo country start) j(bin)
    gen str12 period = string(start) + "--`yend'"
    drop start
    foreach k in 1 2 3 4 {
        capture confirm variable g`k'
        if _rc gen double g`k' = .
    }
    sort country
    tempfile tab
    save `tab'

    foreach st in mean median {
        use `tab', clear
        collapse (`st') g1 g2 g3 g4
        gen str24 country = cond("`st'" == "mean", "Average", "Median")
        tempfile s_`st'
        save `s_`st''
    }
    use `nobs', clear
    gen byte one = 1
    reshape wide _freq, i(one) j(bin)
    drop one
    rename _freq* g*
    gen str24 country = "Number of observations"
    tempfile s_n
    save `s_n'

    use `tab', clear
    append using `s_mean' `s_median' `s_n'
    rename (g1 g2 g3 g4) (below30 from30to60 from60to90 above90)
    format below30 from30to60 from60to90 above90 %6.1f
    drop geo
    order country period
    list, noobs abbreviate(14) sep(27)
    export delimited using "$OUT/table1_eu_`yend'.csv", replace
    save "$OUT/table1_eu_`yend'.dta", replace
}

*------------------------------------------------------------------------------*
* 8. Appendix Tables 1 and 2. Growth and inflation by debt level               *
*------------------------------------------------------------------------------*

foreach t in 1 2 {
    use "$OUT/eu_bins.dta", clear
    keep if inlist(spec, "EU27", "EU14", "NMS", "CG")
    if `t' == 1 rename (mean_g med_g) (v_avg v_med)
    else        rename (mean_infl med_infl) (v_avg v_med)
    keep spec yend bin v_avg v_med
    reshape long v_, i(spec yend bin) j(measure) string
    reshape wide v_, i(spec yend measure) j(bin)
    rename (v_1 v_2 v_3 v_4) (below30 from30to60 from60to90 above90)
    gen str12 period = "1996--" + string(yend)
    replace measure = cond(measure == "avg", "Average", "Median")
    gen byte o = cond(spec == "EU27", 1, cond(spec == "EU14", 2, cond(spec == "NMS", 3, 4)))
    sort o yend measure
    drop o
    order spec measure period
    format below30 from30to60 from60to90 above90 %6.1f
    list, sepby(spec) noobs abbreviate(12)
    export delimited using "$OUT/appendix_table`t'_eu.csv", replace
}

********************************************************************************
* PART III. ROBUSTNESS (1996-2025)                                             *
********************************************************************************

*------------------------------------------------------------------------------*
* 9. Table E1. Growth and inflation by debt bin, 13 EU countries               *
*------------------------------------------------------------------------------*

/* NOTE:
 Central government debt (S1311) is complete since 1995 only for BE, EL, ES,
 IT, NL and PT; the baseline uses general government debt (S13).
*/

use "$DERIVED/eu_panel.dta", clear

capture program drop rrtab
program define rrtab
    syntax [if], cat(varname) y(varname) spec(string)
    marksample touse, novarlist
    forvalues k = 1/4 {
        quietly summarize `y' if `touse' & `cat' == `k', detail
        local n  = r(N)
        local mo = r(mean)
        local md = r(p50)
        local mc = .
        local nc = 0
        if `n' > 0 {
            preserve
            quietly keep if `touse' & `cat' == `k' & !missing(`y')
            quietly collapse (mean) `y', by(geo)
            local nc = _N
            quietly summarize `y'
            local mc = r(mean)
            restore
        }
        quietly summarize infl if `touse' & `cat' == `k' & !missing(`y'), detail
        local im = r(p50)
        post eupost ("`spec'") (`k') (`n') (`nc') (`mo') (`mc') (`md') (`im')
    }
end

tempfile res
postfile eupost str60 spec byte bin int n int n_countries ///
    double mean_obs mean_cty median infl_med using `res', replace

* A. Baseline: 13 countries, general government debt in t, 1996-2025
rrtab if rr13 & year >= 1996, cat(cat_gg)    y(g)    spec("A. Baseline (gen. gov., t)")
* B. Previous year's debt
rrtab if rr13 & year >= 1996, cat(cat_gg_l1) y(g)    spec("B. Debt in t-1")
* C. Excluding 2020-2021
rrtab if rr13 & year >= 1996 & !covid, cat(cat_gg) y(g) spec("C. Excl. 2020-2021")
* D. Central government debt (countries with a complete series)
rrtab if rr13 & cg_full & year >= 1996, cat(cat_cg) y(g) spec("D. Central gov., complete countries")
* E. Same sample as D, general government debt
rrtab if rr13 & cg_full & year >= 1996, cat(cat_gg) y(g) spec("E. Gen. gov., sample of D")
* F. Average growth over the next 5 years
rrtab if rr13 & year >= 1996, cat(cat_gg)    y(g_f5) spec("F. Growth t+1 to t+5")
* G. All 27 EU countries
rrtab if year >= 1996, cat(cat_gg) y(g) spec("G. EU27")

postclose eupost

use `res', clear
capture label define bin 1 "<30%" 2 "30-60%" 3 "60-90%" 4 ">=90%"
label values bin bin
format mean_obs mean_cty median infl_med %6.2f
list, sepby(spec) noobs abbreviate(12)
save "$OUT/eu_tables_bins.dta", replace
export delimited using "$OUT/eu_tables_bins.csv", replace

*------------------------------------------------------------------------------*
* 10. Figure E1. Mean and median growth by debt bin                            *
*------------------------------------------------------------------------------*

use "$DERIVED/eu_panel.dta", clear
gen double g_med = g
graph bar (mean) g (median) g_med if rr13 & year >= 1996, over(cat_gg)          ///
    bar(1, color(navy)) bar(2, color(maroon))                               ///
    legend(order(1 "Mean" 2 "Median") rows(1))                              ///
    ytitle("Real GDP growth (%)") graphregion(color(white))                 ///
    title("Growth by public debt level, 13 EU countries, 1996-2025")        ///
    note("General government gross debt (Maastricht), Eurostat.")          ///
    name(eufig, replace)
graph export "$OUT/eu_fig_bins.png", name(eufig) replace width(1600)

*------------------------------------------------------------------------------*
* 11. Table E2. Country and year fixed-effects regressions                     *
*------------------------------------------------------------------------------*

/* NOTE:
 Reference bin: 30-60%. Standard errors clustered by country (13 clusters);
 a wild cluster bootstrap would be preferable for inference.
*/

use "$DERIVED/eu_panel.dta", clear
keep if rr13 & year >= 1996
xtset cid year

* (1) Debt bins in t
regress g ib2.cat_gg i.year i.cid, vce(cluster cid)
estimates store m1

* (2) Continuous debt
regress g debt_gg i.year i.cid, vce(cluster cid)
estimates store m2

* (3) Previous year's debt
regress g debt_gg_l1 i.year i.cid, vce(cluster cid)
estimates store m3

* (4) Previous year's debt, excluding 2020-2021
regress g debt_gg_l1 i.year i.cid if !covid, vce(cluster cid)
estimates store m4

* (5) Average growth over the next 5 years
regress g_f5 debt_gg i.year i.cid, vce(cluster cid)
estimates store m5

capture noisily estimates table m1 m2 m3 m4 m5, ///
    keep(1.cat_gg 3.cat_gg 4.cat_gg debt_gg debt_gg_l1) ///
    b(%7.3f) se(%7.3f) stats(N r2) title("Growth and public debt")

* Export coefficients
tempfile coefs
postfile cpost str4 model str20 var double b se using `coefs', replace
foreach m in m1 m2 m3 m4 m5 {
    estimates restore `m'
    foreach v in 1.cat_gg 3.cat_gg 4.cat_gg debt_gg debt_gg_l1 {
        capture local b = _b[`v']
        if _rc == 0 {
            post cpost ("`m'") ("`v'") (_b[`v']) (_se[`v'])
        }
    }
}
postclose cpost
use `coefs', clear
export delimited using "$OUT/eu_regressions.csv", replace
save "$OUT/eu_regressions.dta", replace

********************************************************************************
* PART IV. OUTPUT FOR THE PAPER                                                *
********************************************************************************

*------------------------------------------------------------------------------*
* 12. LaTeX table rows                                                         *
*------------------------------------------------------------------------------*

/* NOTE:
 Table rows are written to latex/tables/ ("n.a." for empty cells).
*/

global TEX "$ROOT/latex/tables"
capture mkdir "$ROOT/latex"
capture mkdir "$TEX"
local bs = char(92) + char(92)

* Program: write the observations of a dataset as LaTeX table rows
capture program drop rr_texrows
program define rr_texrows
    syntax varlist using/ [, fmt(string) ruleon(varname) rulebefore(string)]
    if "`fmt'" == "" local fmt "%6.1f"
    local bs = char(92) + char(92)
    local rule = char(92) + "midrule"
    gettoken v1 : varlist
    tempname fh
    file open `fh' using `"`using'"', write text replace
    forvalues i = 1/`=_N' {
        * horizontal rule before a new block (ruleon) or before a given row
        if "`ruleon'" != "" & `i' > 1 {
            if `ruleon'[`i'] != "" file write `fh' "`rule'" _n
        }
        if `"`rulebefore'"' != "" {
            if `v1'[`i'] == `"`rulebefore'"' file write `fh' "`rule'" _n
        }
        local row ""
        local first 1
        foreach v of local varlist {
            capture confirm string variable `v'
            if !_rc local cell = `v'[`i']
            else {
                if missing(`v'[`i']) local cell "n.a."
                else local cell = strtrim(string(`v'[`i'], "`fmt'"))
            }
            local cell = subinstr(`"`cell'"', "&", char(92) + "&", .)
            local cell = subinstr(`"`cell'"', "%", char(92) + "%", .)
            if `first' local row `"`cell'"'
            else       local row `"`row' & `cell'"'
            local first 0
        }
        file write `fh' `"`row' `bs'"' _n
    }
    file close `fh'
end

** 12.1 Descriptive statistics (Table 1 of the report)
use "$OUT/eu_desc.dta", clear
gen str40 vlab = ""
replace vlab = "Real GDP growth (%)"              if var == "g"
replace vlab = "HICP inflation (%)"               if var == "infl"
replace vlab = "General government debt (% GDP)"  if var == "debt_gg"
replace vlab = "Central government debt (% GDP)"  if var == "debt_cg"
gen str12 nstr = string(n, "%9.0fc")
gen byte first = period != period[_n-1]
gen str12 plab = cond(first, period, "")
gen str2 rule = cond(first & _n > 1, "x", "")
rr_texrows plab vlab nstr mean sd p50 using "$TEX/desc_summary.tex", fmt(%9.1f) ruleon(rule)

** 12.2 Table 1 by country, 1996-2024
foreach yend in $UPDEND {
    use "$OUT/table1_eu_`yend'.dta", clear
    foreach v in below30 from30to60 from60to90 above90 {
        gen str8 s_`v' = cond(missing(`v'), "n.a.", ///
            strtrim(string(`v', cond(country == "Number of observations", "%9.0fc", "%4.1f"))))
    }
    replace period = "" if missing(period)
    rr_texrows country period s_below30 s_from30to60 s_from60to90 s_above90 ///
        using "$TEX/table1_`yend'.tex" rulebefore("Average")
}

** 12.3 Appendix Tables 1 (growth) and 2 (inflation): one file per sample
foreach yend in $UPDEND {
    foreach s in EU27 EU14 NMS CG {
        use "$OUT/eu_bins.dta", clear
        keep if spec == "`s'" & yend == `yend'
        sort bin
        foreach t in 1 2 {
            local avg = cond(`t' == 1, "mean_g", "mean_infl")
            local med = cond(`t' == 1, "med_g", "med_infl")
            tempname fh
            file open `fh' using "$TEX/app`t'_`s'_`yend'.tex", write text replace
            foreach m in avg med {
                local row = cond("`m'" == "avg", "Average", "Median") + " & 1996--`yend'"
                forvalues k = 1/4 {
                    local x = ``m''[`k']
                    if missing(`x') local row "`row' & n.a."
                    else            local row "`row' & `: display %5.1f `x''"
                }
                file write `fh' `"`row' `bs'"' _n
            }
            file close `fh'
        }
    }
}


set graphics on
log close

********************************************************************************
* End of do file                                                               *
********************************************************************************
