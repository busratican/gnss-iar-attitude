#!/usr/bin/env python3
"""Fig. 2: median baseline error against DOP_b for 60 synthetic geometries.

Input : code/output/sweep_results.mat  (output of gen_sweep.m, Part B)
Output: paper/figures/dop_error.png

The line is not a fit but the closed-form prediction sqrt(2)*sigma*DOP_b.
Points lie below the line because the y axis is a MEDIAN and the line an RMS;
the median of the same distribution is smaller than its RMS, and the ratio
drifts from 0.93 to 0.83 with geometry.
"""
import sys, pathlib
import numpy as np, scipy.io as sio
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = pathlib.Path(__file__).resolve().parent
MAT  = sys.argv[1] if len(sys.argv) > 1 else HERE/".."/"output"/"sweep_results.mat"
OUT  = sys.argv[2] if len(sys.argv) > 2 else HERE/".."/".."/"paper"/"figures"/"dop_error.png"
SIG  = 2.0   # mm, gen_sweep.m cfg.sigma_geom_mm

S = sio.loadmat(str(MAT), squeeze_me=True, struct_as_record=False)
G = np.atleast_1d(S["geomRes"])
rows = {int(np.asarray(g.mask_deg).ravel()[0]): np.asarray(g.rows, float) for g in G}
# columns of rows: [DOP_b, correct, unique, err_median_mm, ang_median_deg]

plt.rcParams.update({"font.size": 9, "axes.labelsize": 9, "legend.fontsize": 7,
                     "xtick.labelsize": 7, "ytick.labelsize": 7,
                     "axes.spines.top": False, "axes.spines.right": False,
                     "savefig.dpi": 400, "savefig.bbox": "tight"})
fig, ax = plt.subplots(figsize=(3.5, 2.8))
x = np.logspace(np.log10(1.6), np.log10(260), 50)
ax.plot(x, np.sqrt(2)*SIG*x, "-", color="#444444", lw=1.2, zorder=1)

handles = []
for m, mk, lab in [(0, "o", "0$^\\circ$ mask"), (10, "^", "10$^\\circ$ mask")]:
    R = rows[m]; d, c, e = R[:, 0], R[:, 1], R[:, 3]
    ok = c >= 1.0 - 1e-9                       # filled marker: 100 of 100 epochs correct
    handles.append(ax.plot(d[ok], e[ok], mk, ms=4.5, color="#1F6FB4",
                           mec="#13456F", mew=0.5, ls="none", label=lab, zorder=3)[0])
for m, mk in [(0, "o"), (10, "^")]:
    R = rows[m]; bad = R[:, 1] < 1.0 - 1e-9   # open marker: any wrong fix among the 100 epochs
    hb = ax.plot(R[bad, 0], R[bad, 3], mk, ms=4.5, mfc="none", color="#C8461E",
                 mew=1.0, ls="none", zorder=4, label="not correct in every epoch")[0]
handles.append(hb)

ax.set_xscale("log"); ax.set_yscale("log")
ax.set_xlabel("Baseline dilution of precision, DOP$_b$")
ax.set_ylabel("Median baseline error (mm)")
ax.set_title("Error scales with geometry across 60 cases", loc="left")
ax.margins(0.06)
ax.legend(handles=handles, loc="upper left", handletextpad=0.3,
          borderpad=0.2, labelspacing=0.3, frameon=False)
ax.text(0.98, 0.04, r"line: $\sqrt{2}\,\sigma_m\,\mathrm{DOP}_b$ (predicted RMS)",
        transform=ax.transAxes, ha="right", va="bottom", fontsize=7, color="#444444")
pathlib.Path(OUT).parent.mkdir(parents=True, exist_ok=True)
fig.savefig(str(OUT)); plt.close(fig)
print(f"written: {OUT}")
