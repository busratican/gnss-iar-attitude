#!/usr/bin/env python3
"""Channel-bias study at all three noise levels (revision, Appendix B).

Cases: no bias; the paper's fixed vector beta*[1,-2,1.5] cycles; a fixed
bias of the same size in a random direction per epoch; uniform [0,1) bias.
Each case at sigma_m = 1, 2, 3 mm, with m = 3 (no validation) and m = 6
(validation by the next three visible satellites of the ISS scenario).
Outcome per epoch: s (unique and correct), f (unique and wrong: silent
failure), u (none or several admissible).

Run: python3 study_bias.py [N]        default N = 20000 epochs per cell
Output: code/output/study_bias.csv
"""
import pathlib, sys, time, csv
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic

ROOT = pathlib.Path(__file__).resolve().parents[2]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 20000
iss = ic.load_iss(ROOT / "code/data/sat.mat")
scn = ic.Scenario(iss["sat_pos"], iss["rec_pos"], iss["R"])
sel = iss["sel"]
G, bound = ic.grid(1.0)
BETA = 0.01
cases = {
    "none": lambda rng: None,
    "fixed_paper": lambda rng: BETA * np.array([1.0, -2.0, 1.5]),
    "fixed_random_dir": lambda rng: (lambda v: BETA * np.sqrt(1**2 + 2**2 + 1.5**2) * v / np.linalg.norm(v))(rng.normal(size=3)),
    "uniform": lambda rng: rng.uniform(0, 1, size=3),
}
rows = []
for name, draw in cases.items():
    for sig in (1, 2, 3):
        for m in (3, 6):
            cfg = ic.Config(use_val=(m > 3))
            rng = np.random.default_rng(1000 + sig)
            cnt = {"s": 0, "f": 0, "u": 0}; ang_wrong = []; t0 = time.time()
            for _ in range(N):
                out, r, met = ic.run_epoch(scn, sel, cfg, sig * 1e-3, rng=rng, bias=draw(rng), m=m, G=G, bound=bound)
                cnt[out] += 1
                if out == "f":
                    ang_wrong.append(met[1])
            row = dict(case=name, m=m, sigma_mm=sig, N=N, Ps=cnt["s"]/N, Pf=cnt["f"]/N, Pu=cnt["u"]/N,
                       median_ang_wrong_deg=(np.median(ang_wrong) if ang_wrong else np.nan))
            rows.append(row)
            print(f"{name:17s} m={m} sig={sig}  Ps={row['Ps']:.4f} Pf={row['Pf']:.4f} Pu={row['Pu']:.4f}"
                  f"  ang_wrong={row['median_ang_wrong_deg']:.1f}  [{time.time()-t0:.0f} s]", flush=True)
out = ROOT / "code/output/study_bias.csv"
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print("written:", out)
