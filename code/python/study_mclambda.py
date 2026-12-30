#!/usr/bin/env python3
"""Numerical comparison with MC-LAMBDA on the same single-epoch ISS data
(revision, Section IV 'Numerical Comparison With MC-LAMBDA').

Both methods see the same noisy carrier phases of the same m satellites in
the same epoch. MC-LAMBDA (mclambda.py) additionally receives code
observations with noise sigma_c and uses all m satellites in a float
solution followed by the orthonormality-constrained integer search,
approximated by the K nearest unconstrained candidates (K-best); the exact
search-and-shrink seeded with the K-best bound is run on a subset of epochs
to check that the K-best minimizer is the true minimizer. The present
method uses the minimum-DOP_b triple among the m satellites for the search
and the remaining m-3 for validation, phase only.

Outcomes: s (correct), f (wrong), u (unresolved). MC-LAMBDA always returns
an integer set; a fixed ratio test (C_second / C_best >= 2) is also reported,
under which failing epochs are counted as unresolved.

Run: python3 study_mclambda.py [N] [K]      default N = 200, K = 2000
Output: code/output/study_mclambda.csv
"""
import pathlib, sys, time, csv, itertools
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic, mclambda as ml

ROOT = pathlib.Path(__file__).resolve().parents[2]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 200
K = int(sys.argv[2]) if len(sys.argv) > 2 else 2000
LAM = ic.LAM
iss = ic.load_iss(ROOT / "code/data/sat.mat")
G, bound = ic.grid(1.0)


def best_triple(U):
    best = None
    for c in itertools.combinations(range(U.shape[0]), 3):
        d = ic.dop_b(U[list(c)])
        if best is None or d < best[0]:
            best = (d, list(c))
    return best


rows = []
for m in (4, 5, 6, 8, 14):
    scn = ic.Scenario(iss["sat_pos"][:m], iss["rec_pos"], iss["R"])
    dop, sel = best_triple(scn.U)
    for sig in (2, 3):
        for sc in (0.1, 0.3, 1.0):
            sm = sig * 1e-3
            solver = ml.MCLambda(scn.U, sm, sc)
            rng = np.random.default_rng(7000 + m * 10 + sig)
            cnt_mc = {"s": 0, "f": 0}; cnt_mc_ratio = {"s": 0, "f": 0, "u": 0}
            cnt_us = {"s": 0, "f": 0, "u": 0}; nodes = []; exact_checked = exact_agree = 0; t0 = time.time()
            for i in range(N):
                Nint = rng.integers(-50, 50, size=scn.phi.shape).astype(float)
                E = rng.normal(size=scn.phi.shape)
                ph = scn.phi + Nint + (sm / LAM) * E
                code = scn.phi * LAM + sc * rng.normal(size=scn.phi.shape)
                # ---- MC-LAMBDA (DD, code + phase)
                sd_phi = -(ph[:, 1:4] - ph[:, 0:1]); sd_code = -(code[:, 1:4] - code[:, 0:1])
                sd_N = -(Nint[:, 1:4] - Nint[:, 0:1])
                dd_phi = (sd_phi[1:] - sd_phi[0:1]) * LAM; dd_code = sd_code[1:] - sd_code[0:1]
                a_true = (sd_N[1:] - sd_N[0:1]).reshape(-1, order="F")
                r = solver.solve_kbest(dd_phi, dd_code, K=K, ratio_thr=2.0)
                ok = np.array_equal(r["a_fix"], a_true)
                cnt_mc["s" if ok else "f"] += 1; nodes.append(r["nodes"])
                if r["accepted"]:
                    cnt_mc_ratio["s" if ok else "f"] += 1
                else:
                    cnt_mc_ratio["u"] += 1
                if i < 5:    # exact search seeded with the K-best bound, node budget 5e4
                    solver.budget = 50000
                    rx = solver.solve(dd_phi, dd_code, seed_bound=r["C_best"], seed_a=r["a_fix"])
                    if not rx["budget_hit"]:
                        exact_checked += 1; exact_agree += np.array_equal(rx["a_fix"], r["a_fix"])
                # ---- present method (SD, phase only): same phases
                y_all = -(ph[:, 1:4] - ph[:, 0:1])          # cycles, integers included
                cfg = ic.Config(use_val=(m > 3))
                y3 = y_all[sel]; U3 = scn.U[sel]
                others = [j for j in range(m) if j not in sel]
                S_ex = scn.U[others] if others else None
                dphi_ex = (y_all[others] - np.floor(y_all[others])) if others else None
                rr = ic.solve_epoch(y3, U3, sm, cfg, G, bound, S_ex, dphi_ex)
                ntrue = ic.true_integers(scn.y_true[sel], y3)   # the method uses only the fractional phase, so the cycle-count offset is irrelevant
                if rr["n_pass"] != 1:
                    cnt_us["u"] += 1
                else:
                    (i1, i2, i3), _ = rr["adm"][0]
                    Nb = np.column_stack([rr["cand"][k][0][:, idx] for k, idx in enumerate((i1, i2, i3))])
                    cnt_us["s" if np.array_equal(Nb, ntrue) else "f"] += 1
            row = dict(m=m, sigma_mm=sig, sigma_code_m=sc, N=N, K=K, dop_b_triple=round(dop, 3),
                       mc_Ps=cnt_mc["s"]/N, mc_Pf=cnt_mc["f"]/N,
                       mcr_Ps=cnt_mc_ratio["s"]/N, mcr_Pf=cnt_mc_ratio["f"]/N, mcr_Pu=cnt_mc_ratio["u"]/N,
                       mc_nodes_median=float(np.median(nodes)),
                       exact_checked=exact_checked, exact_agree=exact_agree,
                       our_Ps=cnt_us["s"]/N, our_Pf=cnt_us["f"]/N, our_Pu=cnt_us["u"]/N)
            rows.append(row)
            print(f"m={m:2d} sig={sig} sc={sc:.1f}  MC: Ps={row['mc_Ps']:.3f} Pf={row['mc_Pf']:.3f} | ratio: {row['mcr_Ps']:.3f}/{row['mcr_Pf']:.3f}/{row['mcr_Pu']:.3f}"
                  f" | exact agree {exact_agree}/{exact_checked} | ours: {row['our_Ps']:.3f}/{row['our_Pf']:.3f}/{row['our_Pu']:.3f}  [{time.time()-t0:.0f} s]", flush=True)
out = ROOT / "code/output/study_mclambda.csv"
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print("written:", out)
