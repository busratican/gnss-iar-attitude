#!/usr/bin/env python3
"""Single-epoch, phase-only integer ambiguity resolution for a 4-antenna array.

Python counterpart of the MATLAB pipeline (gnss_sd_joint_ia.m, make_cands.m,
pair_prune.m, orth_stat.m, validate_extra.m). It follows the same
conventions so that the two implementations can be cross-checked on the
stored noise sequences (see check_table1.py):

  y_k  = -(phi(:,k+1) - phi(:,1)) + bias_k        single differences, cycles
  b_k  = lambda * U^-1 (n_k + dphi_k)              candidate baseline, m
  Sigma_b = sigma_m^2 * kron([2 1 1;1 2 1;1 1 2], U^-1 U^-T)

All studies of the revision (bias sweep, ablation, mounting errors, m > 3
validation, silent-failure rates) are built on `solve_epoch`.
"""
import numpy as np
from scipy import stats

C_LIGHT = 299792458.0
F_L1 = 1575.42e6
LAM = C_LIGHT / F_L1
XI = np.array([[2., 1., 1.], [1., 2., 1.], [1., 1., 2.]])
PAIRS = [(0, 0), (0, 1), (0, 2), (1, 1), (1, 2), (2, 2)]


class Config:
    def __init__(self, L=1.0, alpha=0.001, k_bound=4.0, alpha_pair=1e-6,
                 use_length=True, use_pair=True, use_det=True, use_orth=True,
                 use_val=True, alpha_val=0.001, sigma_assumed_mm=None):
        self.L = L
        self.alpha = alpha
        self.thr = stats.chi2.ppf(1 - alpha, 6)          # 22.46
        self.k_pre = np.sqrt(self.thr)                    # lossless length filter
        self.k_bound = k_bound
        self.thr_pair = stats.chi2.ppf(1 - alpha_pair, 1)  # 23.93
        self.use_length, self.use_pair = use_length, use_pair
        self.use_det, self.use_orth = use_det, use_orth
        self.use_val, self.alpha_val = use_val, alpha_val
        self.sigma_assumed_mm = sigma_assumed_mm         # None: solver knows sigma


def grid(L):
    bound = L / LAM
    g = np.arange(int(np.floor(-bound)) - 1, int(np.ceil(bound)) + 2)
    G = np.array(np.meshgrid(g, g, g, indexing="ij")).reshape(3, -1)
    return G, bound


def orth_stat(B, L):
    """g (6,) and J (6,9) as in orth_stat.m; B columns are the baselines."""
    g = np.zeros(6); J = np.zeros((6, 9))
    for r, (i, j) in enumerate(PAIRS):
        g[r] = B[:, i] @ B[:, j] / L**2 - (1.0 if i == j else 0.0)
        if i == j:
            J[r, 3*i:3*i+3] = 2 * B[:, i] / L**2
        else:
            J[r, 3*i:3*i+3] = B[:, j] / L**2
            J[r, 3*j:3*j+3] = B[:, i] / L**2
    return g, J


def solve_epoch(y, U, sm, cfg, G=None, bound=None, S_ex=None, dphi_ex=None, candidates_only=False):
    """One epoch. y: 3x3 observed SD (rows satellites, cols baselines), cycles.
    U: 3x3 LOS rows of the three search satellites. sm: per-antenna noise [m]
    assumed by the solver. S_ex, dphi_ex: LOS rows and measured fractional SD
    of the remaining satellites (validation test), or None.
    Returns dict: cand (list of (N_k, B_k)), adm (list of (n_idx, T)),
    best (index triple of min T among evaluated), n_pass, counts."""
    L = cfg.L
    if G is None:
        G, bound = grid(L)
    Ui = np.linalg.inv(U)
    P = Ui @ Ui.T
    SigN = np.kron(XI, P)                      # unit scale
    smf = max(sm, 1e-4 * 1e-3)
    out = {"cand": [], "grid_count": [], "len_count": []}
    for k in range(3):
        frac = y[:, k] - np.floor(y[:, k])
        C = G + frac[:, None]
        feas = np.all(np.abs(C) <= bound + cfg.k_bound * np.sqrt(2) * smf / LAM, axis=0)
        C, Nk = C[:, feas], G[:, feas]
        Bc = Ui @ (C * LAM)
        nb = np.linalg.norm(Bc, axis=0)
        if cfg.use_length:
            Bh = Bc / nb
            sn = np.sqrt(2) * smf * np.linalg.norm(Ui.T @ Bh, axis=0)
            keep = np.abs(nb - L) < np.maximum(cfg.k_pre * sn, 1e-6)
        else:
            keep = np.ones(Bc.shape[1], bool)
        out["grid_count"].append(int(feas.sum())); out["len_count"].append(int(keep.sum()))
        out["cand"].append((Nk[:, keep], Bc[:, keep]))
    out["frac"] = y - np.floor(y)
    if candidates_only or any(c[1].shape[1] == 0 for c in out["cand"]):
        out.update(adm=[], best=None, n_pass=0, n_tr=0); return out
    B1, B2, B3 = (c[1] for c in out["cand"])
    n1, n2, n3 = B1.shape[1], B2.shape[1], B3.shape[1]
    # pairwise perpendicularity masks (lossless, Prop. 1)
    def mask(Ba, Bb, a, b):
        if not cfg.use_pair:
            return np.ones((Ba.shape[1], Bb.shape[1]), bool)
        idx = list(range(3*a, 3*a+3)) + list(range(3*b, 3*b+3))
        S6 = smf**2 * SigN[np.ix_(idx, idx)]
        Saa, Sab, Sbb = S6[:3, :3], S6[:3, 3:], S6[3:, 3:]
        dt = Ba.T @ Bb / L**2
        # grad = [Bb; Ba]/L^2 ; v = grad' S6 grad with S6 ordered [a-block, b-block]
        # i.e. v = Bb'Saa Bb + 2 Bb'Sab Ba + Ba'Sbb Ba   (per pair)
        v = (np.einsum("ib,ij,jb->b", Bb, Saa, Bb)[None, :]
             + 2 * (Bb.T @ Sab @ Ba).T
             + np.einsum("ia,ij,ja->a", Ba, Sbb, Ba)[:, None]) / L**4
        return (dt**2 / np.maximum(v, 1e-300)) < cfg.thr_pair
    m12, m13, m23 = mask(B1, B2, 0, 1), mask(B1, B3, 0, 2), mask(B2, B3, 1, 2)
    tri = np.argwhere(m12[:, :, None] & m13[:, None, :] & m23[None, :, :])
    out["n_tr"] = n1 * n2 * n3
    out["n_after_pair"] = len(tri)
    adm = []; best = None; bestT = np.inf; n_det = 0
    chi_val = (stats.chi2.ppf(1 - cfg.alpha_val, 3 * S_ex.shape[0])
               if (S_ex is not None and cfg.use_val and S_ex.shape[0] > 0) else None)
    if chi_val is not None:
        W = S_ex @ Ui
        M = W @ W.T + np.eye(S_ex.shape[0])
        SigR_inv = np.kron(np.linalg.inv(XI), np.linalg.inv(M))
        sig_phi = smf / LAM
    for (i1, i2, i3) in tri:
        B = np.column_stack([B1[:, i1], B2[:, i2], B3[:, i3]])
        if cfg.use_det and np.linalg.det(B) < 0:
            n_det += 1; continue
        if cfg.use_orth:
            g, J = orth_stat(B, L)
            Sn = J @ SigN @ J.T
            if np.linalg.cond(Sn) > 1e10:
                continue
            T = g @ np.linalg.solve(Sn, g) / smf**2
        else:
            T = 0.0
        if T < bestT:
            bestT = T; best = (i1, i2, i3)
        if T < cfg.thr:
            if chi_val is not None:
                d = (S_ex @ B) / LAM - dphi_ex
                r = (d - np.round(d)).reshape(-1, order="F")
                Tv = r @ SigR_inv @ r / sig_phi**2
                if Tv >= chi_val:
                    continue
            adm.append(((i1, i2, i3), T))
    out.update(adm=adm, best=best, n_pass=len(adm), n_det=n_det)
    return out


# ---------------------------------------------------------------- scenarios
class Scenario:
    """Exact geometry for the simulation truth: antenna ECEF positions and
    total phases from satellite positions (no linearization)."""
    def __init__(self, sat_pos, rec_pos, R_body2ecef, L=1.0, length_err=None, nonorth_deg=0.0):
        self.S = np.asarray(sat_pos, float)              # m x 3 ECEF
        self.B0 = np.asarray(rec_pos, float).reshape(3)
        D = self.S - self.B0
        self.U = D / np.linalg.norm(D, axis=1, keepdims=True)   # m x 3 unit LOS
        R = np.asarray(R_body2ecef, float)
        Ab = np.column_stack([np.zeros(3), L * np.eye(3)])      # nominal body layout
        if length_err is not None or nonorth_deg:
            Ab = Ab.copy()
            if length_err is not None:
                for k in range(3):
                    Ab[:, k+1] *= (L + length_err[k]) / L
            if nonorth_deg:
                th = np.radians(nonorth_deg)                     # tilt antenna 3 towards antenna 2
                Ab[:, 2] = L * np.array([np.sin(th), np.cos(th), 0.0]) * np.linalg.norm(Ab[:, 2]) / L
        self.Ae = self.B0[:, None] + R @ Ab                     # 3 x 4
        self.bl_true = R @ Ab[:, 1:]                           # true baselines (may be imperfect)
        self.bl_nom = L * R                                     # nominal baselines
        self.phi = np.linalg.norm(self.S[:, :, None] - self.Ae[None, :, :], axis=1) / LAM  # m x 4
        self.y_true = -(self.phi[:, 1:4] - self.phi[:, 0:1])  # m x 3 cycles
        self.L = L

    def observe(self, sig_m, rng=None, E=None, bias=None):
        """Noisy SD for all m satellites. E: standard-normal (m,4) sample."""
        sig_phi = sig_m / LAM
        if E is None:
            E = rng.normal(size=self.phi.shape)
        ph = self.phi + sig_phi * E
        y = -(ph[:, 1:4] - ph[:, 0:1])
        if bias is not None:
            y = y + np.asarray(bias)[None, :]
        return y


def true_integers(y_true, y_obs):
    """Integer of each SD given the measured fractional part (as in MATLAB)."""
    frac = y_obs - np.floor(y_obs)
    return np.round(y_true - frac)


def run_epoch(scn, sel, cfg, sig_m, rng=None, E=None, bias=None, m=3, G=None, bound=None):
    """Full pipeline for one epoch. sel: indices of the three search satellites
    in scn; the next m-3 satellites (in scn order, excluding sel) validate.
    Returns outcome 's' (unique & correct), 'f' (unique & wrong), 'u' (none or
    several), plus baseline error of the best triple when unique."""
    y_all = scn.observe(sig_m, rng, E, bias)
    y3 = y_all[sel]; U3 = scn.U[sel]
    others = [i for i in range(scn.U.shape[0]) if i not in sel][:max(m - 3, 0)]
    S_ex = scn.U[others] if others else None
    dphi_ex = (y_all[others] - np.floor(y_all[others])) if others else None
    sm = (cfg.sigma_assumed_mm * 1e-3) if cfg.sigma_assumed_mm is not None else sig_m
    r = solve_epoch(y3, U3, sm, cfg, G, bound, S_ex, dphi_ex)
    ntrue = true_integers(scn.y_true[sel], y3)
    if r["n_pass"] != 1:
        return "u", r, None
    (i1, i2, i3), T = r["adm"][0]
    N = np.column_stack([r["cand"][0][0][:, i1], r["cand"][1][0][:, i2], r["cand"][2][0][:, i3]])
    B = np.column_stack([r["cand"][0][1][:, i1], r["cand"][1][1][:, i2], r["cand"][2][1][:, i3]])
    err_mm = np.sqrt(np.mean(np.sum((B - scn.bl_nom)**2, axis=0))) * 1e3
    # attitude error via Procrustes, as in the MATLAB script
    Uu, _, Vt = np.linalg.svd(B / scn.L)
    Rh = Uu @ Vt
    if np.linalg.det(Rh) < 0:
        Uu[:, 2] *= -1; Rh = Uu @ Vt
    ang = 2 * np.degrees(np.arcsin(min(1.0, np.linalg.norm(scn.bl_nom / scn.L - Rh) / (2 * np.sqrt(2)))))
    ok = np.array_equal(N, ntrue)
    return ("s" if ok else "f"), r, (err_mm, ang)


def load_iss(path="code/data/sat.mat"):
    import scipy.io as sio
    S = sio.loadmat(path, squeeze_me=True)
    return dict(sat_pos=S["vis_pos"], rec_pos=S["ecefpos"], R=S["BE"].T,
                prn=S["vis_prn"], sel=[int(i) - 1 for i in np.atleast_1d(S["sel_in_vis"])],
                sens_prn=S["sens_prn"], dop_b=float(S["dop_b"]))


def dop_b(U):
    return float(np.sqrt(np.trace(np.linalg.inv(U.T @ U))))
