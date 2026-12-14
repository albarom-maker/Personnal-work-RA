# Python replica of Parts I-II of reproduction.do (report figures and tables, 1996-2024
# built from the Eurostat data), on the snapshot in data/raw/snapshot.
# Usage: python tools/eurostat_report.py   (requires pandas and numpy)
import contextlib
import io
import pathlib
import runpy

import numpy as np
import pandas as pd

HERE = pathlib.Path(__file__).resolve().parent
with contextlib.redirect_stdout(io.StringIO()):
    EU = runpy.run_path(str(HERE / "verify_eurostat.py"))
p = EU["p"].copy()

START, UPDEND = 1996, 2024
# EU members before 2004 (EU-15 without the United Kingdom) and later members
EU14 = "AT BE DK FI FR DE EL IE IT LU NL PT ES SE".split()
NMS = "BG CY CZ EE HR HU LV LT MT PL RO SK SI".split()
# Figure 1: countries with an EU/IMF financial assistance programme, 2008-2013
CRISIS = "HU LV RO EL IE PT ES CY".split()
NAMES = dict(AT="Austria", BE="Belgium", BG="Bulgaria", CY="Cyprus", CZ="Czechia", DE="Germany",
             DK="Denmark", EE="Estonia", EL="Greece", ES="Spain", FI="Finland", FR="France",
             HR="Croatia", HU="Hungary", IE="Ireland", IT="Italy", LT="Lithuania", LU="Luxembourg",
             LV="Latvia", MT="Malta", NL="Netherlands", PL="Poland", PT="Portugal", RO="Romania",
             SE="Sweden", SI="Slovenia", SK="Slovakia")
p["country"] = p.geo.map(NAMES)
OTHER = sorted([c for c in NAMES if c not in CRISIS], key=lambda c: NAMES[c])
CRISIS = sorted(CRISIS, key=lambda c: NAMES[c])
FIG3 = "BE NL FR DE".split()


def binof(x):
    return 1 + (x >= 30).astype(int) + (x >= 60).astype(int) + (x >= 90).astype(int)


def bins(mask, debt="debt_gg"):
    """Growth and inflation by debt bin (section 4 of reproduction.do)."""
    s = p[mask & p.g.notna() & p[debt].notna()].copy()
    s["bin"] = binof(s[debt])
    out = []
    for k in range(1, 5):
        t = s[s.bin == k]
        out.append(dict(bin=k, n=len(t), n_countries=t.geo.nunique(), mean_g=t.g.mean(), med_g=t.g.median(),
                        mean_infl=t.infl.mean(), med_infl=t.infl.median()))
    return pd.DataFrame(out).set_index("bin")


def per(e):
    return p.year.between(START, e)


SPECS = {}
for e in (UPDEND,):
    SPECS[("EU27", e)] = bins(per(e))
    SPECS[("EU14", e)] = bins(per(e) & p.geo.isin(EU14))
    SPECS[("NMS", e)] = bins(per(e) & p.geo.isin(NMS))
    SPECS[("CG", e)] = bins(per(e), debt="debt_cg")
    for c in FIG3:
        SPECS[(c, e)] = bins(per(e) & (p.geo == c))

# Figure 1: real general government debt, 2007 = 100. Debt/GDP times the
# real GDP index = nominal debt deflated by the GDP deflator.
p = p.sort_values(["geo", "year"])
p["rgdp"] = p.groupby("geo").g.transform(lambda s: (1 + s.fillna(0) / 100).cumprod())
p.loc[p.g.isna() & (p.year > 1995), "rgdp"] = np.nan
p["real_debt"] = p.debt_gg * p.rgdp


def fig1(e):
    w = p[p.year.isin([2007, e])].pivot(index="geo", columns="year", values="real_debt")
    idx = 100 * w[e] / w[2007]
    dg = p[p.year == e].set_index("geo").debt_gg
    return idx, dg


# Table 1: average growth by debt bin and country
def table1(e):
    s = p[per(e) & p.g.notna() & p.debt_gg.notna()].copy()
    s["bin"] = binof(s.debt_gg)
    T = s.groupby(["country", "bin"]).g.mean().unstack().reindex(columns=[1, 2, 3, 4])
    first = s.groupby("country").year.min()
    return T, first, s.groupby("bin").size()


# Descriptive statistics
def desc(e):
    s = p[per(e) & p.g.notna() & p.debt_gg.notna()]
    rows = []
    for v in ["g", "infl", "debt_gg"]:
        x = s[v].dropna()
        rows.append((v, len(x), x.mean(), x.std(), x.median()))
    x = p[per(e) & p.g.notna() & p.debt_cg.notna()].debt_cg
    rows.append(("debt_cg", len(x), x.mean(), x.std(), x.median()))
    return rows


if __name__ == "__main__":
    pd.set_option("display.width", 200)
    for e in (UPDEND,):
        print(f"\nDescriptive statistics {START}-{e}")
        for r in desc(e):
            print("  %-8s %5d %7.2f %7.2f %7.2f" % r)
        for k in ("EU27", "EU14", "NMS", "CG") + tuple(FIG3):
            print(f"\n{k}, {START}-{e}")
            print(SPECS[(k, e)].round(2).to_string())
        idx, dg = fig1(e)
        print(f"\nFigure 1, 2007-{e}")
        print(pd.DataFrame(dict(idx=idx, debt=dg)).round(1).to_string())
        T, first, n = table1(e)
        print(f"\nTable 1, to {e}")
        print(T.round(2).to_string())
