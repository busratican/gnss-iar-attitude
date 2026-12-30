#!/usr/bin/env python3
"""A compact MC-LAMBDA implementation for the single-epoch comparison of the
revision (Section IV, 'Numerical Comparison With MC-LAMBDA').

Model (one epoch, m satellites, reference satellite = index 0, three
baselines sharing antenna A1):
    DD phase [m]:  y_phi,k = A b_k + lam * a_k + e_phi
    DD code  [m]:  y_c,k   = A b_k           + e_c
with A the (m-1)x3 matrix of LOS differences (s_j - s_0)^T, b_k the baseline
and a_k the (m-1) DD integers. Single differences between antennas cancel the
clocks; double differences between satellites cancel the receiver channel
bias, which is why MC-LAMBDA uses them. The per-baseline DD covariance of
the phase is 2 sigma_m^2 (I + 1 1^T) and of the code 2 sigma_c^2 (I + 1 1^T),
and the three baselines are correlated through A1 (factor Xi = [[2,1,1],
[1,2,1],[1,1,2]] / 2 on the SD level).

Float solution: weighted least squares over all unknowns (9 + 3(m-1)).
Constrained ILS (MC-LAMBDA):
    min_a  ||a_hat - a||^2_{Q_a}  +  min_{R in SO(3)} ||b_hat(a) - L R||^2_{Q_b|a}
solved by search-and-shrink: integers are enumerated with the LAMBDA
Z-transform and a Schnorr-Euchner tree whose bound is the best constrained
objective found so far (the unconstrained term is a lower bound of the
constrained one, so the pruning is exact). The inner rotation problem is a
weighted orthogonal Procrustes problem solved by Newton iterations from the
unweighted (SVD) solution.

This is an independent reimplementation written for this comparison, not
the reference code of its authors; its search is exact up to the node
budget, and the budget is reported.
"""
import numpy as np
from scipy.spatial.transform import Rotation as Rot
from scipy.optimize import minimize

XI = np.array([[2., 1., 1.], [1., 2., 1.], [1., 1., 2.]])


# ------------------------------------------------------------ LAMBDA pieces
def ldl(Q):
    """Q = L^T D L with L unit lower triangular (LAMBDA convention)."""
    n = Q.shape[0]; Q = Q.copy(); L = np.zeros((n, n)); D = np.zeros(n)
    for i in range(n - 1, -1, -1):
        D[i] = Q[i, i]
        L[i, :i + 1] = Q[i, :i + 1] / np.sqrt(Q[i, i])
        for j in range(i):
            Q[j, :j + 1] -= L[i, :j + 1] * L[i, j]
        L[i, :i + 1] /= L[i, i]
    return L, D


def decorrelate(Q):
    """LAMBDA decorrelation (integer Gauss transformations + permutations).
    Returns Z (integer, unimodular) and the decorrelated L, D with Q_z = Z^T Q Z."""
    n = Q.shape[0]; Z = np.eye(n); L, D = ldl(Q)
    i1 = n - 2; sw = True
    while sw:
        i = n - 1; sw = False
        while not sw and i > 0:
            i -= 1
            if i <= i1:
                for j in range(i + 1, n):
                    mu = round(L[j, i])
                    if mu != 0:
                        L[j:, i] -= mu * L[j:, j]
                        Z[:, i] -= mu * Z[:, j]
            delta = D[i] + L[i + 1, i] ** 2 * D[i + 1]
            if delta < D[i + 1]:
                lam = D[i + 1] * L[i + 1, i] / delta
                eta = D[i] / delta
                D[i] = eta * D[i + 1]; D[i + 1] = delta
                L[i:i + 2, :i] = np.array([[-L[i + 1, i], 1], [eta, lam]]) @ L[i:i + 2, :i]
                L[i + 1, i] = lam
                L[i + 2:, [i, i + 1]] = L[i + 2:, [i + 1, i]]
                Z[:, [i, i + 1]] = Z[:, [i + 1, i]]
                i1 = i; sw = True
    return Z, L, D


# ------------------------------------------------------------ the solver
class MCLambda:
    def __init__(self, U, sigma_m, sigma_c, L=1.0, lam=0.19029367279836487, node_budget=200000):
        """U: m x 3 LOS unit vectors (satellite 0 is the DD reference)."""
        self.m = U.shape[0]; self.L = L; self.lam = lam; self.budget = node_budget
        A = U[1:] - U[0]                                   # (m-1) x 3
        n = self.m - 1
        E = np.eye(n) + np.ones((n, n))                     # DD correlation
        Qphi = 2 * sigma_m**2 * np.kron(XI / 2, E)          # 3n x 3n, meters
        Qc = 2 * sigma_c**2 * np.kron(XI / 2, E)
        # unknown vector x = [vec(B) (9) ; a (3n)];  observations [y_phi (3n); y_c (3n)]
        I3 = np.eye(3)
        H_b = np.kron(I3, A)                                # 3n x 9
        H = np.block([[H_b, lam * np.eye(3 * n)], [H_b, np.zeros((3 * n, 3 * n))]])
        W = np.block([[np.linalg.inv(Qphi), np.zeros((3 * n, 3 * n))],
                      [np.zeros((3 * n, 3 * n)), np.linalg.inv(Qc)]])
        N = H.T @ W @ H
        self.Qx = np.linalg.inv(N)
        self.Kx = self.Qx @ H.T @ W                         # x_hat = Kx y
        self.Qa = self.Qx[9:, 9:]; self.Qb = self.Qx[:9, :9]; self.Qba = self.Qx[:9, 9:]
        self.QaI = np.linalg.inv(self.Qa)
        self.Qb_a = self.Qb - self.Qba @ self.QaI @ self.Qba.T      # Q_{b|a}
        self.Wb = np.linalg.inv(self.Qb_a)
        self.wmin = float(np.linalg.eigvalsh(self.Wb)[0])
        self.Z, self.Lz, self.Dz = decorrelate(self.Qa)
        self.ZI = np.round(np.linalg.inv(self.Z)).astype(int)
        self.n = n

    def float_solution(self, y_phi, y_c):
        y = np.concatenate([y_phi.reshape(-1, order="F"), y_c.reshape(-1, order="F")])
        x = self.Kx @ y
        return x[:9], x[9:]

    def constrained_lower_bound(self, b):
        """lambda_min(Wb) * min_R ||b - vec(L R)||^2 (unweighted Procrustes):
        a lower bound of constrained_term, cheap (one SVD)."""
        B = b.reshape(3, 3, order="F")
        s = np.linalg.svd(B, compute_uv=False)
        if np.linalg.det(B) < 0:
            s[-1] = -s[-1]
        # min_R ||B - L R||_F^2 = ||B||^2 + 3 L^2 - 2 L sum(s)
        return self.wmin * (np.sum(B**2) + 3 * self.L**2 - 2 * self.L * np.sum(s))

    def constrained_term(self, b, iters=6):
        """min_R ||b - vec(L R)||^2_{Wb}; b is vec(B) column-stacked.
        Gauss-Newton on a rotation vector from the unweighted Procrustes
        solution (analytic Jacobian: d vec(exp([w]x) R)/dw = -L vec([R_col]x))."""
        B = b.reshape(3, 3, order="F")
        Uu, _, Vt = np.linalg.svd(B); R = Uu @ Vt
        if np.linalg.det(R) < 0:
            Uu[:, -1] *= -1; R = Uu @ Vt
        W = self.Wb; L = self.L
        for _ in range(iters):
            d = b - (L * R).reshape(-1, order="F")
            # Jacobian of vec(L R) w.r.t. small rotation w (left-multiplied): column i = L vec([e_i]x R)
            J = np.empty((9, 3))
            for i in range(3):
                e = np.zeros(3); e[i] = 1.0
                S = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]])
                J[:, i] = (L * (S @ R)).reshape(-1, order="F")
            g = J.T @ W @ d; Hm = J.T @ W @ J
            w = np.linalg.solve(Hm, g)
            R = Rot.from_rotvec(w).as_matrix() @ R
            if np.linalg.norm(w) < 1e-9:
                break
        d = b - (L * R).reshape(-1, order="F")
        return d @ W @ d

    def k_best(self, z_hat, K):
        """The K integer vectors nearest to z_hat in the decorrelated metric
        (Schnorr-Euchner search with a K-th-best bound). Returns (dists, Z)."""
        import heapq
        n = len(z_hat); Lz, Dz = self.Lz, self.Dz
        heap = []                      # max-heap of (-dist, tuple(z))
        bound = np.inf
        z = np.zeros(n); dist = np.zeros(n + 1); zc = np.zeros(n); step = np.zeros(n)
        def cond(k):
            return z_hat[k] + Lz[k + 1:, k] @ (z[k + 1:] - z_hat[k + 1:])
        k = n - 1; zc[k] = cond(k); z[k] = np.round(zc[k]); step[k] = np.sign(zc[k] - z[k]) or 1
        nodes = 0
        while True:
            newdist = dist[k + 1] + (z[k] - zc[k]) ** 2 / Dz[k]; nodes += 1
            if newdist < bound:
                if k > 0:
                    k -= 1; dist[k + 1] = newdist
                    zc[k] = cond(k); z[k] = np.round(zc[k]); step[k] = np.sign(zc[k] - z[k]) or 1
                    continue
                heapq.heappush(heap, (-newdist, tuple(z)))
                if len(heap) > K:
                    heapq.heappop(heap)
                if len(heap) == K:
                    bound = -heap[0][0]
                z[0] += step[0]; step[0] = -step[0] - np.sign(step[0]); continue
            if k == n - 1:
                break
            k += 1; z[k] += step[k]; step[k] = -step[k] - np.sign(step[k])
        items = sorted(((-d, np.array(zz)) for d, zz in heap), key=lambda x: x[0])
        return np.array([d for d, _ in items]), np.array([zz for _, zz in items]), nodes

    def solve_kbest(self, y_phi, y_c, K=2000, ratio_thr=None):
        """MC-LAMBDA objective minimized over the K nearest unconstrained
        candidates (an approximation of the exact search that is exact when
        the minimizer is among them)."""
        b_hat, a_hat = self.float_solution(y_phi, y_c)
        z_hat = self.Z.T @ a_hat
        d_unc, Zs, nodes = self.k_best(z_hat, K)
        best = (np.inf, None); second = np.inf
        for du, zz in zip(d_unc, Zs):
            a = np.round(np.linalg.solve(self.Z.T, zz))
            da = a_hat - a
            b_a = b_hat - self.Qba @ (self.QaI @ da)
            if du + self.constrained_lower_bound(b_a) >= best[0]:
                continue
            C = du + self.constrained_term(b_a)
            if C < best[0]:
                second = best[0]; best = (C, a)
            elif C < second:
                second = C
        out = dict(a_fix=best[1], C_best=best[0], C_second=second, nodes=nodes, K=K,
                   a_hat=a_hat, b_hat=b_hat, unc_rank_max=float(d_unc[-1]))
        if ratio_thr is not None:
            out["accepted"] = (second / best[0]) >= ratio_thr if np.isfinite(second) else True
        return out

    def solve(self, y_phi, y_c, ratio_thr=None, seed_bound=None, seed_a=None):
        """Exact search-and-shrink. seed_bound/seed_a: a bound and candidate
        from solve_kbest to start from. Returns dict: a_fix, C_best, C_second,
        nodes, budget_hit."""
        b_hat, a_hat = self.float_solution(y_phi, y_c)
        n = 3 * self.n
        z_hat = self.Z.T @ a_hat
        Lz, Dz = self.Lz, self.Dz
        # initial bound from the rounded float
        z0 = np.round(z_hat)
        def objective(z, bound=np.inf):
            a = np.round(np.linalg.solve(self.Z.T, z))            # a = Z^{-T} z, exact integers
            da = a_hat - a
            b_a = b_hat - self.Qba @ (self.QaI @ da)
            du = da @ self.QaI @ da
            if du + self.constrained_lower_bound(b_a) >= bound:
                return np.inf, a
            return du + self.constrained_term(b_a), a
        best_C, best_a = objective(z0)
        second_C = np.inf
        if seed_bound is not None and seed_bound < best_C:
            best_C, best_a = seed_bound, seed_a
        # Schnorr-Euchner depth-first search on z with bound best_C (shrinking)
        nodes = 0; budget_hit = False
        z = np.zeros(n); dist = np.zeros(n + 1)
        zc = np.zeros(n); step = np.zeros(n)
        k = n - 1
        # conditional means: z_c[k] = z_hat[k] + sum_{j>k} L[j,k] (z[j]-z_hat[j])  (LAMBDA: Lz lower, Q=L^T D L)
        def cond(k):
            return z_hat[k] + Lz[k + 1:, k] @ (z[k + 1:] - z_hat[k + 1:])
        zc[k] = cond(k); z[k] = np.round(zc[k]); step[k] = np.sign(zc[k] - z[k]) or 1
        while True:
            newdist = dist[k + 1] + (z[k] - zc[k]) ** 2 / Dz[k]
            nodes += 1
            if nodes > self.budget:
                budget_hit = True; break
            if newdist < best_C:
                if k > 0:
                    k -= 1; dist[k + 1] = newdist
                    zc[k] = cond(k); z[k] = np.round(zc[k]); step[k] = np.sign(zc[k] - z[k]) or 1
                    continue
                else:
                    C, a = objective(z, best_C)
                    if C < best_C:
                        second_C = best_C; best_C = C; best_a = a
                    elif C < second_C:
                        second_C = C
                    # next sibling at level 0
                    z[0] += step[0]; step[0] = -step[0] - np.sign(step[0])
                    continue
            # move up
            if k == n - 1:
                break
            k += 1
            z[k] += step[k]; step[k] = -step[k] - np.sign(step[k])
        out = dict(a_fix=best_a, C_best=best_C, C_second=second_C, nodes=nodes, budget_hit=budget_hit,
                   a_hat=a_hat, b_hat=b_hat)
        if ratio_thr is not None:
            out["accepted"] = (second_C / best_C) >= ratio_thr if np.isfinite(second_C) else True
        return out


def dd_observations(scn, sigma_m, sigma_c, rng, lam=0.19029367279836487):
    """Noisy DD phase [m], DD code [m] and the true DD integers for all m
    satellites of an iar_core.Scenario. Integer offsets are injected into
    the simulated phases, as a receiver's arbitrary cycle count would be."""
    m = scn.phi.shape[0]
    Nint = rng.integers(-50, 50, size=scn.phi.shape).astype(float)   # arbitrary cycle counts
    ph = scn.phi + Nint + (sigma_m / lam) * rng.normal(size=scn.phi.shape)   # cycles
    rho = scn.phi * lam                                                     # exact ranges [m]
    code = rho + sigma_c * rng.normal(size=rho.shape)
    sd_phi = -(ph[:, 1:4] - ph[:, 0:1])                 # SD phase [cycles], sign as in the paper
    sd_code = -(code[:, 1:4] - code[:, 0:1])
    sd_N = -(Nint[:, 1:4] - Nint[:, 0:1])
    dd_phi = (sd_phi[1:] - sd_phi[0:1]) * lam           # [m]
    dd_code = sd_code[1:] - sd_code[0:1]
    a_true = (sd_N[1:] - sd_N[0:1])                     # (m-1) x 3
    return dd_phi, dd_code, a_true.reshape(-1, order="F")
