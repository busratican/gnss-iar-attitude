#!/usr/bin/env python3
"""Sensitivity to array mounting errors (revision): the solver assumes the
nominal layout B^T B = L^2 I while the true array has a length error on
every baseline and/or a non-orthogonality between baselines 1 and 2
(baseline 2 tilted towards baseline 1 by the stated angle).

Cells: length error 0, 1, 2, 3, 5 mm (same on all three baselines, solver
unaware) and non-orthogonality 0, 0.1, 0.25, 0.5 deg, at sigma_m = 1, 2, 3 mm,
m = 3 and m = 6 (validation). Outcome s/f/u as in study_bias.py.

Run: python3 study_mounting.py [N]   default N = 3000
Output: code/output/study_mounting.csv
"""
import pathlib, sys, time, csv
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic

ROOT = pathlib.Path(__file__).resolve().parents[2]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
iss = ic.load_iss(ROOT / "code/data/sat.mat")
sel = iss["sel"]
G, bound = ic.grid(1.0)
cells = [(e, 0.0) for e in (0.0, 1e-3, 2e-3, 3e-3, 5e-3)] + [(0.0, a) for a in (0.1, 0.25, 0.5)]
rows = []
for dl, ang in cells:
    scn = ic.Scenario(iss["sat_pos"], iss["rec_pos"], iss["R"], length_err=[dl, dl, dl], nonorth_deg=ang)
    for sig in (1, 2, 3):
        for m in (3, 6):
            cfg = ic.Config(use_val=(m > 3))
            rng = np.random.default_rng(4000 + sig)
            cnt = {"s": 0, "f": 0, "u": 0}; t0 = time.time()
            for _ in range(N):
                out, _, _ = ic.run_epoch(scn, sel, cfg, sig * 1e-3, rng=rng, m=m, G=G, bound=bound)
                cnt[out] += 1
            row = dict(length_err_mm=dl * 1e3, nonorth_deg=ang, m=m, sigma_mm=sig, N=N,
                       Ps=cnt["s"]/N, Pf=cnt["f"]/N, Pu=cnt["u"]/N)
            rows.append(row)
            print(f"dL={dl*1e3:.0f}mm ang={ang:.2f} m={m} sig={sig}  Ps={row['Ps']:.4f} Pf={row['Pf']:.4f} Pu={row['Pu']:.4f} [{time.time()-t0:.0f} s]", flush=True)
out = ROOT / "code/output/study_mounting.csv"
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print("written:", out)
