#!/usr/bin/env python3
"""Table IV (revision): effect of the validation test with the remaining
satellites, on the ISS scenario and on synthetic geometries.

ISS rows: the three search satellites of the paper (PRN 5, 6, 13); the
validating satellites are the next m-3 visible ones in the scenario file.
Synthetic rows: per epoch, m random unit LOS vectors on the sphere with
|det U3| > 0.3 and DOP_b(U3) < 4 for the first three, and a random attitude
(as in the original mgt3_study.py; the sampling covers the whole sphere, not
only the upper hemisphere).
Outcome per epoch: s (one admissible triple, correct), f (one, wrong),
u (none or several).  N = 2000 epochs per cell by default.

Run: python3 study_mgt3.py [N]
Output: code/output/study_mgt3.csv
"""
import pathlib, sys, time, csv
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic

ROOT = pathlib.Path(__file__).resolve().parents[2]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
iss = ic.load_iss(ROOT / "code/data/sat.mat")
sel = iss["sel"]
G, bound = ic.grid(1.0)


def synthetic(rng, m):
    while True:
        S = rng.normal(size=(max(m, 4), 3)); S /= np.linalg.norm(S, axis=1, keepdims=True)
        U3 = S[:3]
        if abs(np.linalg.det(U3)) > 0.3 and ic.dop_b(U3) < 4.0:
            break
    A = rng.normal(size=(3, 3)); Q, R = np.linalg.qr(A); Q = Q @ np.diag(np.sign(np.diag(R)))
    if np.linalg.det(Q) < 0:
        Q[:, 2] *= -1
    # a fictitious receiver at the origin and satellites at 2e7 m along the LOS
    return ic.Scenario(S * 2.0e7, np.zeros(3), Q)


rows = []
for geom in ("ISS", "synthetic"):
    for sig in (2, 3):
        for m in (3, 5, 6, 8, 14):
            cfg = ic.Config(use_val=(m > 3))
            rng = np.random.default_rng(5000 + sig)
            cnt = {"s": 0, "f": 0, "u": 0}; t0 = time.time()
            scn = ic.Scenario(iss["sat_pos"], iss["rec_pos"], iss["R"])
            for _ in range(N):
                if geom == "synthetic":
                    scn = synthetic(rng, m); s3 = [0, 1, 2]
                else:
                    s3 = sel
                out, _, _ = ic.run_epoch(scn, s3, cfg, sig * 1e-3, rng=rng, m=m, G=G, bound=bound)
                cnt[out] += 1
            row = dict(geometry=geom, m=m, sigma_mm=sig, N=N, Ps=cnt["s"]/N, Pf=cnt["f"]/N, Pu=cnt["u"]/N)
            rows.append(row)
            print(f"{geom:9s} sig={sig} m={m:2d}  Ps={row['Ps']:.4f} Pf={row['Pf']:.4f} Pu={row['Pu']:.4f} [{time.time()-t0:.0f} s]", flush=True)
out = ROOT / "code/output/study_mgt3.csv"
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print("written:", out)
