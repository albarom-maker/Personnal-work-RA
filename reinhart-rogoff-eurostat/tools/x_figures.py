"""PNG figures for social media (X), drawn from latex/figures/pgf_figures.tex.
Usage, from reinhart-rogoff-eurostat/:
    python tools/x_figures.py latex/figures/pgf_figures.tex output/
"""
import re, sys, pathlib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
pgf = pathlib.Path(sys.argv[1]).read_text()
OUT = pathlib.Path(sys.argv[2])
BLUE, ORANGE, INK, INK2, GRID = "#257de0", "#f47230", "#191919", "#666666", "#e6e6e6"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 22, "axes.edgecolor": INK2,
    "axes.labelcolor": INK, "xtick.color": INK, "ytick.color": INK, "axes.spines.top": False,
    "axes.spines.right": False, "text.color": INK})
SRC = "Source: Eurostat, 27 EU countries, 1996–2024. Chart: Romain Albert"
BINS = ["Below 30%", "30–60%", "60–90%", "90%+"]

def block(name):
    a = pgf.index("rrpgf@" + name); b = pgf.find("\\expandafter\\def", a + 10)
    return pgf[a: b if b > 0 else len(pgf)]

def coords(s):
    return [dict((int(x), float(y)) for y, x in [p[::-1] for p in re.findall(r"\(([\d.]+),([\d.-]+)\)", c)])
            for c in re.findall(r"coordinates \{([^}]*)\}", s)]

def coords_xy(s):
    return [{int(x): float(y) for x, y in re.findall(r"\((\d),([\d.-]+)\)", c)} for c in re.findall(r"coordinates \{([^}]*)\}", s)]

def head(fig, title, sub):
    fig.text(0.04, 0.95, title, fontsize=34, weight="bold", va="top")
    fig.text(0.04, 0.875, sub, fontsize=22, color=INK2, va="top")

def foot(fig, extra=None):
    if extra: fig.text(0.04, 0.065, extra, fontsize=19, color=INK, va="bottom", style="italic")
    fig.text(0.04, 0.025, SRC, fontsize=17, color=INK2, va="bottom")

def bars(ax, avg, med, ymax, show_n=None):
    import numpy as np
    x = np.arange(4); w = 0.36
    for xs, d, c, lab in [(x - w/2 - 0.01, avg, BLUE, "Average"), (x + w/2 + 0.01, med, ORANGE, "Median")]:
        for i in range(4):
            if i + 1 in d:
                ax.bar(xs[i], d[i + 1], w, color=c, label=lab if i == min(k - 1 for k in d) else None, zorder=3)
                ax.text(xs[i], d[i + 1] + ymax * 0.015, f"{d[i+1]:.1f}", ha="center", va="bottom", fontsize=18, color=INK)
    ax.set_xticks(x); ax.set_xticklabels(BINS if not show_n else [f"{b}\n(n={n})" for b, n in zip(BINS, show_n)])
    ax.set_ylim(0, ymax); ax.yaxis.grid(True, color=GRID, zorder=0); ax.set_axisbelow(True)
    ax.tick_params(length=0)

# ---- 1. EU-27: growth (and inflation) by debt bin
b = block("fig2_2024"); c = coords_xy(b)
avg, med, inf = c[0], c[1], c[2]
fig = plt.figure(figsize=(16, 9), dpi=100)
head(fig, "In the EU, growth is lower when public debt is high",
     "Real GDP growth (%) by general government debt-to-GDP ratio, country-years")
ax = fig.add_axes([0.07, 0.22, 0.58, 0.58])
bars(ax, avg, med, 4.6, show_n=[159, 280, 194, 141])
ax.set_ylabel("Real GDP growth (%)")
ax.legend(frameon=False, loc="upper right", fontsize=20)
ax2 = fig.add_axes([0.73, 0.22, 0.24, 0.58])
ax2.plot(range(4), [inf[i] for i in range(1, 5)], color=INK, lw=3, marker="o", ms=10, zorder=3)
for i in range(4): ax2.text(i + 0.08, inf[i + 1] + 0.15, f"{inf[i+1]:.1f}", ha="left", fontsize=18)
ax2.set_xticks(range(4)); ax2.set_xticklabels(["<30", "30–60", "60–90", "90+"], fontsize=18)
ax2.set_ylim(0, 4.2); ax2.set_xlim(-0.3, 3.5); ax2.set_title("Median inflation (%)", fontsize=22, loc="left")
ax2.set_xlabel("Debt, % of GDP", fontsize=18); ax2.yaxis.grid(True, color=GRID); ax2.tick_params(length=0)
foot(fig, "Correlation, not causation: this simple binning does not show that debt causes lower growth.")
fig.savefig(OUT / "x1_eu27_growth_by_debt.png"); plt.close(fig)

# ---- 2. Four countries, small multiples
b = block("fig3_4countries_2024")
parts = b.split("\\begin{minipage}")[1:]
names = [re.search(r"title=\{\\small ([^,]+),", p).group(1) for p in parts]
fig = plt.figure(figsize=(16, 9), dpi=100)
head(fig, "Belgium, the Netherlands, France and Germany",
     "Real GDP growth (%) by general government debt-to-GDP ratio, 1996–2024")
pos = [[0.07, 0.50, 0.41, 0.28], [0.56, 0.50, 0.41, 0.28], [0.07, 0.13, 0.41, 0.28], [0.56, 0.13, 0.41, 0.28]]
for i, (p, nm) in enumerate(zip(parts, names)):
    c = coords_xy(p); ax = fig.add_axes(pos[i])
    bars(ax, c[0], c[1], 4.6)
    ax.set_title(nm, fontsize=24, loc="left", weight="bold")
    ax.tick_params(labelsize=17)
    for k in range(1, 5):
        if k not in c[0]: ax.text(k - 1, 0.35, "no obs.", ha="center", fontsize=15, color=INK2)
    ax.set_xlim(-0.6, 3.6)
    if i == 0: hl = ax.get_legend_handles_labels()
fig.legend(*hl, frameon=False, loc="lower right", bbox_to_anchor=(0.97, 0.005), fontsize=19, ncol=2)
fig.text(0.04, 0.025, SRC.replace("27 EU countries, ", ""), fontsize=17, color=INK2)
fig.savefig(OUT / "x2_four_countries.png"); plt.close(fig)

# ---- 3. Real debt 2007-2024
b = block("fig1_2024")
labels = re.search(r"yticklabels=\{([^}]*)\}", b).group(1).split(",")
vals = {int(y): float(x) for x, y in re.findall(r"coordinates \{\(([\d.]+),(\d+)\)\}", b)}
ratio = {int(y): v for y, v in re.findall(r"axis cs:\d+,(\d+)\) \{(\d+)\}", b)}
prog = set(range(1, 9))
rows = [(labels[i - 1], vals[i], ratio[i], i in prog) for i in vals if "verage" not in labels[i - 1]]
rows.sort(key=lambda r: r[1])
fig = plt.figure(figsize=(12, 15), dpi=100)
fig.text(0.05, 0.965, "Real public debt is up in every EU country", fontsize=31, weight="bold", va="top")
fig.text(0.05, 0.928, "Real general government debt in 2024, index 2007 = 100 (black line)\nDebt-to-GDP ratio in 2024 in brackets", fontsize=21, color=INK2, va="top")
ax = fig.add_axes([0.27, 0.09, 0.66, 0.76])
y = range(len(rows))
ax.barh(list(y), [r[1] for r in rows], color=[ORANGE if r[3] else BLUE for r in rows], height=0.7, zorder=3)
ax.set_yticks(list(y)); ax.set_yticklabels([f"{r[0]} ({r[2]}%)" for r in rows], fontsize=17)
for i, r in enumerate(rows): ax.text(r[1] + 8, i, f"{r[1]:.0f}", va="center", fontsize=15)
ax.axvline(100, color=INK, lw=1.5, zorder=4); 
ax.set_xlim(0, 800); ax.set_xticks([0,200,400,600,800]); ax.xaxis.grid(True, color=GRID, zorder=0); ax.tick_params(length=0, labelsize=16)
ax.spines["left"].set_visible(False); ax.set_ylim(-0.6, len(rows) - 0.4)
from matplotlib.patches import Patch
ax.legend(handles=[Patch(color=ORANGE, label="EU/IMF programme 2008–2013"), Patch(color=BLUE, label="Other EU countries")],
          frameon=False, loc="lower right", fontsize=17)
fig.text(0.05, 0.03, "Debt deflated by the GDP deflator (debt-to-GDP × real GDP index).\nSource: Eurostat. Chart: Romain Albert", fontsize=15, color=INK2)
fig.savefig(OUT / "x3_real_debt_2007_2024.png"); plt.close(fig)
print("ok")
