#!/usr/bin/env python3
"""Silent-failure rate without bias at 20 000 epochs per noise level (revision).

ISS geometry, m = 3 (no validation) and m = 6 (validation). Two attitude
settings: the paper's fixed attitude and a random attitude per epoch.
Outcome s/f/u as in study_bias.py. The 20 000-epoch count resolves rates of
the order of 1e-4, which 300 epochs cannot.

Run: python3 study_silent.py [N]     default N = 20000
Output: code/output/study_silent.csv
"""
import pathlib, sys, time, csv
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic

ROOT = pathlib.Path(__file__).resolve().parents[2]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 20000
iss = ic.load_iss(ROOT / "code/data/sat.mat")
sel = iss["sel"]
G, bound = ic.grid(1.0)

def random_rotation(rng):
    A = rng.normal(size=(3, 3)); Q, R = np.linalg.qr(A)
    Q = Q @ np.diag(np.sign(np.diag(R)))
    if np.linalg.det(Q) < 0:
        Q[:, 2] *= -1
    return Q

rows = []
for att in ("paper", "random"):
    for sig in (1, 2, 3):
        for m in (3, 6):
            cfg = ic.Config(use_val=(m > 3))
            rng = np.random.default_rng(2000 + sig)
            scn = ic.Scenario(iss["sat_pos"], iss["rec_pos"], iss["R"])
            cnt = {"s": 0, "f": 0, "u": 0}; errs = []; angs_f = []; t0 = time.time()
            for _ in range(N):
                if att == "random":
                    scn = ic.Scenario(iss["sat_pos"], iss["rec_pos"], random_rotation(rng))
                out, r, met = ic.run_epoch(scn, sel, cfg, sig * 1e-3, rng=rng, m=m, G=G, bound=bound)
                cnt[out] += 1
                if out == "s":
                    errs.append(met[0])
                elif out == "f":
                    angs_f.append(met[1])
            row = dict(attitude=att, m=m, sigma_mm=sig, N=N, Ps=cnt["s"]/N, Pf=cnt["f"]/N, Pu=cnt["u"]/N,
                       n_silent=cnt["f"], rmse_correct_mm=float(np.sqrt(np.mean(np.square(errs)))) if errs else np.nan,
                       median_ang_wrong_deg=float(np.median(angs_f)) if angs_f else np.nan)
            rows.append(row)
            print(f"{att:6s} m={m} sig={sig}  Ps={row['Ps']:.5f} Pf={row['Pf']:.5f} ({cnt['f']}) Pu={row['Pu']:.5f}"
                  f"  rmse={row['rmse_correct_mm']:.3f}  [{time.time()-t0:.0f} s]", flush=True)
out = ROOT / "code/output/study_silent.csv"
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print("written:", out)
