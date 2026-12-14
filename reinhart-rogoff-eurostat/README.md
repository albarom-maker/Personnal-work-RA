# Growth and Debt: Were Reinhart & Rogoff Right?
### A reproduction and update of Reinhart and Rogoff (2010), "Growth in a Time of Debt", with Eurostat data

Romain Albert, Master's student, UCLouvain. Personal work: not an output of, nor endorsed by, UCLouvain or the Economics School of Louvain.

**Question.** Reinhart and Rogoff (2010) report that growth is much lower when public debt exceeds 90% of GDP. What does the same simple method show for the 27 EU countries over 1996-2024, with public Eurostat data?

**What the data show.** Average real GDP growth falls as general government debt rises: 3.8% (debt below 30% of GDP), 2.8% (30-60%), 2.2% (60-90%) and 1.4% (90% and above); medians 3.7, 3.0, 2.3 and 1.7%. This is a correlation across country-years: the method does not allow any causal interpretation.

The report is in [`latex/main.tex`](latex/main.tex) (one self-contained file for Overleaf).

---

## What the code produces

| Report | Output (in `output/`) | Notes |
| --- | --- | --- |
| Table 1. Descriptive statistics | `latex/tables/desc_summary.tex` | Growth, inflation, general and central government debt |
| Figure 1. Real public debt since 2007 | `fig1_eu_2024.png` | Debt deflated by the GDP deflator; dark bars: the 8 EU/IMF programme countries of 2008-2013 |
| Figure 2. Debt, growth and inflation | `fig2_eu_2024.png` | 27 EU countries |
| Figure 3. Single countries | `fig3_eu_4countries_2024.png` | Belgium, Netherlands, France, Germany |
| Table 2. Growth by debt level, by country | `table1_eu_2024.csv` | 27 countries |
| Appendix Tables 1 and 2 | `appendix_table1_eu.csv`, `appendix_table2_eu.csv` | EU27, members before 2004, members since 2004, central government debt |

The US figure and the external-debt figure of the paper are not reproduced: Eurostat does not cover them.

## How to reproduce

1. Download the whole `reinhart-rogoff-eurostat/` folder, including `data/raw/snapshot/` (on GitHub: Code → Download ZIP, then unzip).
2. Open `reproduction.do` in Stata (version 15 or later) and click **Do**.

Nothing to set and no package to install. The code finds its own folder; if it can't, set `global ROOT` in section 0. Results go to `output/`. The first run downloads the Eurostat data and falls back on the snapshot if a download fails; set `global DOWNLOAD 0` to use the snapshot only.

## Folder contents

```
reinhart-rogoff-eurostat/
├── reproduction.do            All the Stata code (sections 0-12)
├── data/raw/snapshot/         Eurostat data extracted on 14/12/2026 (debt, GDP growth, HICP)
├── latex/
│   ├── main.tex               The report, one self-contained file (generated)
│   ├── template.tex           Preamble and layout
│   ├── sections/              Text of each section
│   ├── tables/                Table rows (written by reproduction.do)
│   └── figures/               Figures drawn in LaTeX (pgfplots)
└── tools/
    ├── eurostat_report.py     Python replica of Parts I-II (figures and tables of the report)
    ├── verify_eurostat.py     Python replica of Part III (robustness)
    ├── latex_from_results.py  Writes latex/tables/*.tex and latex/figures/pgf_figures.tex
    ├── build_overleaf.py      Builds latex/main.tex from template.tex and sections/
    └── x_figures.py           PNG charts for social media
```

| Section of `reproduction.do` | What it does |
| --- | --- |
| **Part I. Data** | |
| 0. Settings | Paths, periods, country groups, download or snapshot |
| 1. Download | Eurostat SDMX API |
| 2. Panel | 27 EU countries, 1995-2025 |
| 3. Descriptive statistics | Country names, groups, summary statistics |
| **Part II. Reproduction and update, 1996-2024** | |
| 4. Debt bins | Growth and inflation by debt bin |
| 5. Figure 1 | Real public debt since 2007 |
| 6. Figures 2 and 3 | EU27; Belgium, Netherlands, France, Germany |
| 7. Table 1 of the paper | Growth by debt bin and country |
| 8. Appendix Tables 1 and 2 | Growth and inflation summaries |
| **Part III. Robustness (not in the report)** | |
| 9-11. Tables E1, E2, Figure E1 | Lagged debt, excluding 2020-2021, central government debt, fixed effects |
| **Part IV. Report** | |
| 12. LaTeX tables | Rows of every table of the report |

## The report (LaTeX)

`latex/main.tex` is generated: edit `latex/template.tex` and `latex/sections/`, then run, from this folder:

```
python tools/latex_from_results.py
python tools/build_overleaf.py
```

## Data

| Variable | Definition | Eurostat |
| --- | --- | --- |
| `debt_gg` | General government gross debt, % of GDP (main measure) | `gov_10dd_edpt1`, S13 |
| `debt_cg` | Central government gross debt, % of GDP | `gov_10dd_edpt1`, S1311 |
| `g` | Real GDP growth, % | `nama_10_gdp`, CLV_PCH_PRE |
| `infl` | HICP inflation, annual average, % | `prc_hicp_aind`, RCH_A_AVG |

## Limitations

- Correlation only: no causal interpretation.
- Central government debt (the measure of the paper) is complete over 1996-2024 for 10 countries only, so general government debt is the main measure.
- Eurostat starts in 1995, much later than the long history used by Reinhart and Rogoff.
- `prc_hicp_aind` is no longer updated by Eurostat (replaced by `prc_hicp_ainr`).

## References

- Bohn, H. (1998). "The Behavior of U.S. Public Debt and Deficits". *Quarterly Journal of Economics*, 113(3), 949-963.
- Herndon, T., Ash, M. and Pollin, R. (2014). "Does high public debt consistently stifle economic growth? A critique of Reinhart and Rogoff". *Cambridge Journal of Economics*, 38(2), 257-279.
- Reinhart, C. M. and Rogoff, K. S. (2010). "Growth in a Time of Debt". *American Economic Review*, 100(2), 573-578.

Data: © European Union, Eurostat, reuse authorised with acknowledgement of the source.
