#!/usr/bin/env python3
"""Cross-check: reproduce Table I from the stored noise sequences with the
Python implementation (iar_core.py). The MATLAB script gnss_sd_joint_ia.m
uses the same sequences (code/data/noise_s{1,2,3}.mat), so the two
implementations must agree epoch by epoch.

Run: python3 check_table1.py      (from any folder)
"""
import pathlib, sys, time
import numpy as np, scipy.io as sio
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import iar_core as ic

ROOT = pathlib.Path(__file__).resolve().parents[2]
iss = ic.load_iss(ROOT / "code/data/sat.mat")
sel = iss["sel"]
scn = ic.Scenario(iss["sat_pos"][sel], iss["rec_pos"], iss["R"])   # three search satellites only
cfg = ic.Config()
G, bound = ic.grid(cfg.L)
U3 = scn.U
print(f"PRN {iss['prn'][sel]}  DOP_b = {ic.dop_b(U3):.4f}")
print(f"{'sigma':>5s} {'N':>4s} {'correct':>8s} {'unique':>7s} {'Tbar':>6s} {'RMSE':>7s} {'median':>7s} {'P95':>6s} {'cands':>18s}")
for sig in (1, 2, 3):
    E = sio.loadmat(ROOT / f"code/data/noise_s{sig}.mat")["E"]      # 3 x 4 x N
    N = E.shape[2]; t0 = time.time()
    n_corr = n_uni = 0; Tt = []; errs = []; cands = []
    for mc in range(N):
        y = scn.observe(sig * 1e-3, E=E[:, :, mc])
        r = ic.solve_epoch(y, U3, sig * 1e-3, cfg, G, bound)
        ntrue = ic.true_integers(scn.y_true, y)
        cands.append(r["len_count"])
        # statistic at the true triple
        try:
            idx = [int(np.where(np.all(r["cand"][k][0] == ntrue[:, [k]], axis=0))[0][0]) for k in range(3)]
            Bt = np.column_stack([r["cand"][k][1][:, idx[k]] for k in range(3)])
            g, J = ic.orth_stat(Bt, cfg.L)
            Ui = np.linalg.inv(U3); SigN = np.kron(ic.XI, Ui @ Ui.T)
            Tt.append(g @ np.linalg.solve(J @ SigN @ J.T, g) / (sig * 1e-3)**2)
        except IndexError:
            pass
        if r["best"] is None:
            continue
        i1, i2, i3 = r["best"]
        Nb = np.column_stack([r["cand"][k][0][:, i] for k, i in enumerate((i1, i2, i3))])
        Bb = np.column_stack([r["cand"][k][1][:, i] for k, i in enumerate((i1, i2, i3))])
        ok = np.array_equal(Nb, ntrue)
        n_corr += ok; n_uni += (r["n_pass"] == 1)
        if ok:
            errs.append(np.sqrt(np.mean(np.sum((Bb - scn.bl_nom)**2, axis=0))) * 1e3)
    errs = np.array(errs)
    print(f"{sig:5d} {N:4d} {n_corr/N:8.3f} {n_uni/N:7.3f} {np.mean(Tt):6.2f} "
          f"{np.sqrt(np.mean(errs**2)):7.3f} {np.median(errs):7.2f} {np.percentile(errs,95):6.2f} "
          f"{str(np.round(np.mean(cands,axis=0),1)):>18s}   [{time.time()-t0:.1f} s]")
print("Paper Table I/II: correct 1.000/1.000/0.990, unique 1/1/0.807, Tbar 5.96/5.66/6.04,")
print("RMSE 2.456/4.976/7.434, median 2.28 @1mm, P95 3.50 @1mm, cands 31.4/24.0/24.1 @1mm")
