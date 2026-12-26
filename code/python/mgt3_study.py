#!/usr/bin/env python3
"""Validation test with m > 3 satellites on synthetic geometries (Table V).

Fix on three satellites, validate with the remaining m-3. The enumeration cost
is unchanged: the extra satellites only score the candidates that the
three-satellite search has already produced.

Statistic:  r_j = u_j^T B_hat / lam - dphi_j - round(...)
            Sigma_r = sigma_phi^2 * Xi (x) (W W^T + I),  rows of W are u_j^T U3^-1
            T_v ~ chi2(3(m-3))   under a correct fix

Run: python3 mgt3_study.py
"""
import numpy as np
from scipy import stats

LAM = 299792458/1575.42e6
L = 1.0
XI = np.array([[2,1,1],[1,2,1],[1,1,2]]); XI_I = np.linalg.inv(XI)
THR6 = stats.chi2.ppf(0.999, 6)
THR1 = stats.chi2.ppf(1-1e-6, 1)
PAIRS = [(0,0),(0,1),(0,2),(1,1),(1,2),(2,2)]


def jac(B):
    J = np.zeros((6, 9))
    for r, (k, l) in enumerate(PAIRS):
        if k == l:
            J[r, 3*k:3*k+3] += 2*B[:, k]
        else:
            J[r, 3*k:3*k+3] += B[:, l]
            J[r, 3*l:3*l+3] += B[:, k]
    return J


def run(m, sig_mm, n_ep, use_val, seed, dop_max=4.0):
    rng = np.random.default_rng(seed)
    sig_m = sig_mm*1e-3
    sig_phi = sig_m/LAM
    thrv = stats.chi2.ppf(0.999, 3*(m-3)) if m > 3 else np.inf
    g = np.arange(-7, 8)
    G = np.array(np.meshgrid(g, g, g, indexing='ij')).reshape(3, -1)
    Ps = Pf = Pu = 0
    for _ in range(n_ep):
        while True:                                   # geometry with bounded DOP_b
            S = rng.normal(size=(max(m, 4), 3))
            S /= np.linalg.norm(S, axis=1, keepdims=True)
            U3 = S[:3]
            if abs(np.linalg.det(U3)) > 0.3:
                U3i = np.linalg.inv(U3)
                P = U3i @ U3i.T
                if np.sqrt(np.trace(P)) < dop_max:
                    break
        A = rng.normal(size=(3, 3)); Q, R = np.linalg.qr(A)
        B = L*(Q @ np.diag(np.sign(np.diag(R))))
        B *= np.sign(np.linalg.det(B))
        e = rng.normal(scale=sig_phi, size=(max(m, 4), 4))
        eps = e[:, 0:1] - e[:, 1:4]
        y = (S @ B)/LAM + eps
        dphi = y - np.floor(y)
        n_true = np.round(y[:3] - dphi[:3])
        Sig = sig_m**2*np.kron(XI, P)

        cn, cb = [], []                               # candidate generation + length pre-filter
        for k in range(3):
            C = G + dphi[:3, k:k+1]
            ok = np.all(np.abs(C) <= L/LAM + 4*np.sqrt(2)*sig_phi, axis=0)
            Bc = LAM*(U3i @ C[:, ok])
            nb = np.linalg.norm(Bc, axis=0)
            sn = np.sqrt(2)*sig_m*np.linalg.norm(U3i.T @ (Bc/nb), axis=0)
            kp = np.abs(nb - L) < np.maximum(np.sqrt(THR6)*sn, 1e-6)
            cn.append(G[:, ok][:, kp]); cb.append(Bc[:, kp])
        if min(c.shape[1] for c in cb) == 0:
            Pu += 1; continue

        masks = {}                                    # pair pruning (Proposition 1)
        for a in range(3):
            for b in range(a+1, 3):
                ix = [3*a, 3*a+1, 3*a+2, 3*b, 3*b+1, 3*b+2]
                S6 = Sig[np.ix_(ix, ix)]
                Ba, Bb = cb[a], cb[b]
                Gm = (Ba.T @ Bb)/L**2
                keep = np.zeros(Gm.shape, bool)
                for i in range(Ba.shape[1]):
                    H = np.vstack([Bb, np.tile(Ba[:, i:i+1], (1, Bb.shape[1]))])/L**2
                    v = np.einsum('ij,ik,kj->j', H, S6, H)
                    keep[i] = (Gm[i]**2/np.maximum(v, 1e-300)) < THR1
                masks[(a, b)] = keep

        n_pass = 0; best = None; best_t = np.inf
        i1s, i2s = np.nonzero(masks[(0, 1)])
        for i1, i2 in zip(i1s, i2s):
            for i3 in np.nonzero(masks[(0, 2)][i1] & masks[(1, 2)][i2])[0]:
                Bc = np.column_stack([cb[0][:, i1], cb[1][:, i2], cb[2][:, i3]])
                if np.linalg.det(Bc) < 0:
                    continue
                gv = np.array([(Bc[:, k] @ Bc[:, l])/L**2 - (1.0 if k == l else 0.0)
                               for k, l in PAIRS])
                J = jac(Bc)/L**2
                Qm = J @ Sig @ J.T
                if np.linalg.cond(Qm) > 1e10:
                    continue
                T = gv @ np.linalg.solve(Qm, gv)
                if T >= THR6:
                    continue
                if use_val and m > 3:                 # --- validation test ---
                    W = S[3:m] @ U3i
                    d = (S[3:m] @ Bc)/LAM - dphi[3:m]
                    r = (d - np.round(d)).reshape(-1, order='F')
                    M = W @ W.T + np.eye(m-3)
                    Tv = r @ np.kron(XI_I, np.linalg.inv(M)) @ r / sig_phi**2
                    if Tv >= thrv:
                        continue
                n_pass += 1
                if T < best_t:
                    best_t = T
                    best = np.column_stack([cn[0][:, i1], cn[1][:, i2], cn[2][:, i3]])
        if n_pass == 1:
            if np.all(best == n_true):
                Ps += 1
            else:
                Pf += 1
        else:
            Pu += 1
    return Ps/n_ep, Pf/n_ep, Pu/n_ep


if __name__ == "__main__":
    print("Synthetic geometries, DOP_b < 4, 300 epochs\n")
    print(f"{'sigma':>7s} {'m':>4s} {'validation':>11s} {'P_s':>7s} {'P_f':>7s} {'P_u':>7s}")
    for sig in (2.0, 3.0):
        for m, uv in ((3, False), (5, True), (6, True), (8, True), (14, True)):
            if sig == 2.0 and m in (5, 14):
                continue
            ps, pf, pu = run(m, sig, 300, uv, 77)
            print(f"{sig:6.0f}mm {m:4d} {'on' if uv else 'off':>11s} "
                  f"{ps:7.3f} {pf:7.3f} {pu:7.3f}")
