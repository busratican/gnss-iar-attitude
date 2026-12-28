#!/usr/bin/env python3
"""Fig. 3: sky plots of four synthetic satellite geometries.

Usage: python3 make_fig_sky.py [sweep_results.mat] [output.png] [--no-letters]

Input : code/output/sweep_results.mat  (output of gen_sweep.m, Part B)
Output: paper/figures/sky_geometries.png

Four of the 60 synthetic geometries are shown, chosen by DOP_b: the smallest,
the one nearest 4, the one nearest 16, and the largest. Each panel is a polar
sky chart (zenith at the centre, horizon at the rim) with the three LOS
directions and the triangle they span. DOP_b and the correct-fix rate at
sigma_m = 2 mm over 100 epochs are taken from the saved per-geometry rows.
"""
import sys, pathlib
import numpy as np, scipy.io as sio
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = pathlib.Path(__file__).resolve().parent
ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
MAT  = ARGS[0] if len(ARGS) > 0 else HERE/".."/"output"/"sweep_results.mat"
OUT  = ARGS[1] if len(ARGS) > 1 else HERE/".."/".."/"paper"/"figures"/"sky_geometries.png"
LETTERS = "--no-letters" not in sys.argv   # Electrica forbids (a), (b) panel labels

S = sio.loadmat(str(MAT), squeeze_me=True, struct_as_record=False)
G = np.atleast_1d(S["geomRes"])
rows = np.vstack([np.asarray(g.rows, float) for g in G])      # [DOP_b, correct, unique, err_med, ang_med]
U    = np.concatenate([np.asarray(g.U, float) for g in G], axis=2)   # 3 x 3 x 60, rows = LOS unit vectors, z up

order = np.argsort(rows[:, 0]); d = rows[:, 0]
pick = [order[0],
        order[np.argmin(abs(d[order] - 4))],
        order[np.argmin(abs(d[order] - 16))],
        order[-1]]

plt.rcParams.update({"font.size": 9, "savefig.dpi": 400, "savefig.bbox": "tight"})
fig, axs = plt.subplots(2, 2, subplot_kw=dict(projection="polar"), figsize=(3.5, 4.1))
for ax, i, let in zip(axs.ravel(), pick, "abcd"):
    u  = U[:, :, i]
    el = np.degrees(np.arcsin(u[:, 2])); az = np.arctan2(u[:, 0], u[:, 1]); r = 90 - el
    ax.set_theta_zero_location("N"); ax.set_theta_direction(-1)
    ax.set_rlim(0, 90); ax.set_rticks([30, 60])
    ax.set_yticklabels(["60°", "30°"], fontsize=7, color="#6B6B6B"); ax.set_rlabel_position(225)
    ax.set_xticks(np.radians([0, 90, 180, 270])); ax.set_xticklabels(["0°", "90°", "180°", "270°"], fontsize=7)
    ax.grid(True, color="#CCCCCC", lw=0.5)
    ax.plot(np.r_[az, az[0]], np.r_[r, r[0]], "-", color="#6B6B6B", lw=0.7, zorder=2)
    ax.plot(az, r, "o", color="#1f4e9c", ms=5, zorder=3)
    ax.set_title("$\\mathrm{DOP}_b=%.3g$\n%d/100 correct" % (rows[i, 0], round(100 * rows[i, 1])), fontsize=8, pad=6)
    if LETTERS:
        ax.text(-0.18, 1.12, let, transform=ax.transAxes, fontsize=10, fontweight="bold")
    print(f"({let}) geometry {i}: DOP_b={rows[i,0]:.3f} correct={rows[i,1]:.2f} "
          f"elev={np.round(el,1)} az={np.round(np.degrees(az)%360,1)}")
fig.subplots_adjust(hspace=0.7, wspace=0.6, top=0.9, bottom=0.05)
pathlib.Path(OUT).parent.mkdir(parents=True, exist_ok=True)
fig.savefig(OUT)
print(f"written: {OUT}")
