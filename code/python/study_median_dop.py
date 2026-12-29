#!/usr/bin/env python3
"""The median-DOP_b satellite triple (revision, Section III/IV): PRN 5, 17, 22,
DOP_b = 3.09, which gen_scenario_ephemeris.m records as the 'sensitivity
case' but the first version of the paper did not report. Same metrics as
Table I, N = 2000 epochs per noise level, m = 3 and m = 6.

Run: python3 study_median_dop.py [N]
Output: code/output/study_median_dop.csv
"""
import pathlib, sys, time, csv
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic

ROOT = pathlib.Path(__file__).resolve().parents[2]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
iss = ic.load_iss(ROOT / "code/data/sat.mat")
prn = list(iss["prn"])
G, bound = ic.grid(1.0)
rows = []
for label, trip in (("min-DOP (paper)", [5, 6, 13]), ("median-DOP", [int(p) for p in iss["sens_prn"]])):
    sel = [prn.index(p) for p in trip]
    scn = ic.Scenario(iss["sat_pos"], iss["rec_pos"], iss["R"])
    dop = ic.dop_b(scn.U[sel])
    for sig in (1, 2, 3):
        for m in (3, 6):
            cfg = ic.Config(use_val=(m > 3)); rng = np.random.default_rng(6000 + sig)
            cnt = {"s": 0, "f": 0, "u": 0}; errs = []; t0 = time.time()
            for _ in range(N):
                out, _, met = ic.run_epoch(scn, sel, cfg, sig * 1e-3, rng=rng, m=m, G=G, bound=bound)
                cnt[out] += 1
                if out == "s":
                    errs.append(met[0])
            row = dict(triple=label, prn=str(trip), dop_b=round(dop, 3), m=m, sigma_mm=sig, N=N,
                       Ps=cnt["s"]/N, Pf=cnt["f"]/N, Pu=cnt["u"]/N,
                       rmse_mm=float(np.sqrt(np.mean(np.square(errs)))) if errs else np.nan,
                       pred_mm=float(np.sqrt(2) * sig * dop))
            rows.append(row)
            print(f"{label:16s} DOP={dop:.3f} sig={sig} m={m}  Ps={row['Ps']:.4f} Pf={row['Pf']:.4f} Pu={row['Pu']:.4f} rmse={row['rmse_mm']:.2f} pred={row['pred_mm']:.2f} [{time.time()-t0:.0f} s]", flush=True)
out = ROOT / "code/output/study_median_dop.csv"
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print("written:", out)
