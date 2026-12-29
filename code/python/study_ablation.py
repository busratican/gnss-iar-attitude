#!/usr/bin/env python3
"""Ablation of the decision rule (revision): which test does the work?

Four configurations, each on top of the grid bound and the lossless length
filter, for m = 3 ... 14 tracked satellites of the ISS scenario:
  L     length only; every triple of length-admissible candidates is admissible
  L+O   length + orthonormality (det test and chi-square statistic): the
        three-satellite method of the paper
  L+V   length + validation residual test with the remaining m-3 satellites,
        no orthonormality test
  L+O+V everything
Outcome per epoch: s (one admissible triple, correct), f (one, wrong),
u (none or several).  For L and L+V the validation statistic is evaluated for
every triple with a separable (per-baseline) formulation, since nothing else
prunes the n1*n2*n3 triples.

Run: python3 study_ablation.py [N]   default N = 3000 epochs per cell
Output: code/output/study_ablation.csv
"""
import pathlib, sys, time, csv
import numpy as np
from scipy import stats
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic

ROOT = pathlib.Path(__file__).resolve().parents[2]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
iss = ic.load_iss(ROOT / "code/data/sat.mat")
sel = iss["sel"]
scn = ic.Scenario(iss["sat_pos"], iss["rec_pos"], iss["R"])
G, bound = ic.grid(1.0)
XI_INV = np.linalg.inv(ic.XI)


def epoch_no_orth(y_all, sig_m, m, use_val):
    """L or L+V: candidates after the length filter, all triples admissible
    unless the validation statistic rejects them."""
    cfg = ic.Config(use_pair=False, use_det=False, use_orth=False, use_val=False)
    y3 = y_all[sel]; U3 = scn.U[sel]
    r = ic.solve_epoch(y3, U3, sig_m, cfg, G, bound, candidates_only=True)
    cand = r["cand"]
    n = [c[1].shape[1] for c in cand]
    if min(n) == 0:
        return "u", None
    ntrue = ic.true_integers(scn.y_true[sel], y3)
    if not use_val or m == 3:
        if np.prod(n) != 1:
            return "u", None
        Nb = np.column_stack([cand[k][0][:, 0] for k in range(3)])
        return ("s" if np.array_equal(Nb, ntrue) else "f"), None
    others = [i for i in range(scn.U.shape[0]) if i not in sel][:m - 3]
    S_ex = scn.U[others]; dphi_ex = y_all[others] - np.floor(y_all[others])
    Ui = np.linalg.inv(U3); W = S_ex @ Ui
    Minv = np.linalg.inv(W @ W.T + np.eye(m - 3))
    sig_phi = sig_m / ic.LAM
    # per-baseline residual vectors R_k : n_k x (m-3)
    R = []
    for k in range(3):
        d = (S_ex @ cand[k][1]) / ic.LAM - dphi_ex[:, [k]]       # (m-3) x n_k
        R.append((d - np.round(d)).T)
    Qd = [np.einsum("ij,jk,ik->i", R[k], Minv, R[k]) for k in range(3)]     # diagonal terms, n_k
    Q01, Q02, Q12 = R[0] @ Minv @ R[1].T, R[0] @ Minv @ R[2].T, R[1] @ Minv @ R[2].T
    Tv = (XI_INV[0, 0] * Qd[0][:, None, None] + XI_INV[1, 1] * Qd[1][None, :, None]
          + XI_INV[2, 2] * Qd[2][None, None, :]
          + 2 * XI_INV[0, 1] * Q01[:, :, None] + 2 * XI_INV[0, 2] * Q02[:, None, :]
          + 2 * XI_INV[1, 2] * Q12[None, :, :]) / sig_phi**2
    thr = stats.chi2.ppf(0.999, 3 * (m - 3))
    adm = np.argwhere(Tv < thr)
    if len(adm) != 1:
        return "u", None
    i1, i2, i3 = adm[0]
    Nb = np.column_stack([cand[0][0][:, i1], cand[1][0][:, i2], cand[2][0][:, i3]])
    return ("s" if np.array_equal(Nb, ntrue) else "f"), None


rows = []
for sig in (2, 3):
    for m in (3, 4, 5, 6, 8, 10, 14):
        for conf in ("L", "L+O", "L+V", "L+O+V"):
            rng = np.random.default_rng(3000 + sig)
            cnt = {"s": 0, "f": 0, "u": 0}; t0 = time.time()
            for _ in range(N):
                if "O" in conf:
                    cfg = ic.Config(use_val=("V" in conf and m > 3))
                    out, _, _ = ic.run_epoch(scn, sel, cfg, sig * 1e-3, rng=rng, m=m, G=G, bound=bound)
                else:
                    y_all = scn.observe(sig * 1e-3, rng)
                    out, _ = epoch_no_orth(y_all, sig * 1e-3, m, use_val=("V" in conf))
                cnt[out] += 1
            row = dict(config=conf, m=m, sigma_mm=sig, N=N, Ps=cnt["s"]/N, Pf=cnt["f"]/N, Pu=cnt["u"]/N)
            rows.append(row)
            print(f"sig={sig} m={m:2d} {conf:6s} Ps={row['Ps']:.4f} Pf={row['Pf']:.4f} Pu={row['Pu']:.4f} [{time.time()-t0:.0f} s]", flush=True)
out = ROOT / "code/output/study_ablation.csv"
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print("written:", out)
