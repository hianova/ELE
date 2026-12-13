#!/usr/bin/env python3
"""ELE Crack C Prototype: KYP Dissipative Attractors & Self-Correcting Thermodynamic Order.

Pure Python 3 stdlib only (zero numpy/scipy). Mirrors Lean 4 contracts in
`ELE/lean/ThermodynamicOrder.lean` (`Flow.CholeskySDD` integer SDD contraction,
exponential Lyapunov decay, ISS perturbation basin retention, and finite-temperature
self-correcting threshold separation across distance d, beta, sigma_dot, and depth L).
"""

from __future__ import annotations

import argparse
from fractions import Fraction
import json
import math
import random
import sys

Q16_SHIFT = 16
Q16_ONE = 1 << Q16_SHIFT


def _check_cholesky_sdd_int(
    mat_d: list[list[int]], l_tri: list[list[int]], mu_int: int
) -> tuple[bool, list[int]]:
    """Exact integer mirror of `Flow.CholeskySDD.checkCholeskySDD`.

    Checks `E = D - mu * I - L * L^T` is symmetric and diagonally dominant:
    `sum_{j != i} |E[i][j]| <= E[i][i]` for every row `i`.
    """
    n = len(mat_d)
    if n == 0 or any(len(row) != n for row in mat_d) or len(l_tri) != n:
        return False, []
    for row in l_tri:
        if len(row) != n:
            return False, []

    mat_e = [[0] * n for _ in range(n)]
    for i in range(n):
        for j in range(n):
            if mat_d[i][j] != mat_d[j][i]:
                return False, []
            gram = sum(
                (l_tri[i][k] if k <= i else 0) * (l_tri[j][k] if k <= j else 0)
                for k in range(n)
            )
            mat_e[i][j] = mat_d[i][j] - (mu_int if i == j else 0) - gram

    margins: list[int] = []
    for i in range(n):
        off_sum = sum(abs(mat_e[i][j]) for j in range(n) if j != i)
        margin = mat_e[i][i] - off_sum
        if margin < 0:
            return False, margins
        margins.append(margin)
    return True, margins


def _approx_int_cholesky(mat_m: list[list[int]]) -> list[list[int]]:
    """Conservative integer lower-triangular Cholesky candidate `L` for symmetric `mat_m`."""
    n = len(mat_m)
    l_tri = [[0] * n for _ in range(n)]
    for i in range(n):
        for j in range(i + 1):
            s = sum(l_tri[i][k] * l_tri[j][k] for k in range(j))
            rem = mat_m[i][j] - s
            if i == j:
                if rem <= 0:
                    l_tri[i][j] = 0
                else:
                    # Leave 5% diagonal headroom for off-diagonal rounding errors.
                    l_tri[i][j] = math.isqrt((rem * 19) // 20)
            else:
                diag = l_tri[j][j]
                if diag > 0:
                    l_tri[i][j] = int(rem / diag)
    return l_tri


def kyp_verify_sdd(
    mat_a: list[list[float]], mu: float | None = None, scale: int = 256
) -> dict:
    """Verify discrete-time KYP contraction `A^T A + mu I <= I` via integer Cholesky-SDD.

    Forms `D = scale^2 * I - A_int^T * A_int` and certifies `D - mu_int * I - L * L^T`
    is symmetric diagonally dominant (`Flow.CholeskySDD.checkCholeskySDD`).
    """
    n = len(mat_a)
    if n == 0 or any(len(row) != n for row in mat_a) or scale <= 0:
        raise ValueError("mat_a must be a non-empty square matrix and scale > 0")

    s2 = scale * scale
    scaled = [[mat_a[i][j] * scale for j in range(n)] for i in range(n)]
    a_int = [[int(round(scaled[i][j])) for j in range(n)] for i in range(n)]
    eps_entry = [
        [abs(scaled[i][j] - a_int[i][j]) + 1e-12 * max(1.0, abs(scaled[i][j])) for j in range(n)]
        for i in range(n)
    ]
    ata = [
        [sum(a_int[k][i] * a_int[k][j] for k in range(n)) for j in range(n)]
        for i in range(n)
    ]
    err_mat = [
        [
            sum(
                abs(a_int[k][i]) * eps_entry[k][j]
                + abs(a_int[k][j]) * eps_entry[k][i]
                + eps_entry[k][i] * eps_entry[k][j]
                for k in range(n)
            )
            for j in range(n)
        ]
        for i in range(n)
    ]
    # Gershgorin / Cauchy-Schwarz bound: |v^T (A_s^T A_s - A_int^T A_int) v| <= sum_i slack[i] v_i^2
    diag_slack = [math.ceil(sum(err_mat[i][j] for j in range(n))) for i in range(n)]
    mat_d = [
        [(s2 - diag_slack[i] if i == j else 0) - ata[i][j] for j in range(n)]
        for i in range(n)
    ]

    if mu is None:
        # Gershgorin lower bound on lambda_min(D)
        gersh = min(
            mat_d[i][i] - sum(abs(mat_d[i][j]) for j in range(n) if j != i)
            for i in range(n)
        )
        mu_int = max(0, (gersh * 3) // 4)
    else:
        mu_int = int(round(mu * s2))

    if mu_int <= 0:
        return {
            "ok": False,
            "scale": scale,
            "mu_int": mu_int,
            "mu": mu_int / s2,
            "rho_bound": 1.0,
            "sdd_margins": [],
            "mat_d": mat_d,
            "l_tri": [[0] * n for _ in range(n)],
        }

    target = [
        [mat_d[i][j] - (mu_int if i == j else 0) for j in range(n)]
        for i in range(n)
    ]
    l_tri = _approx_int_cholesky(target)
    ok, margins = _check_cholesky_sdd_int(mat_d, l_tri, mu_int)
    if not ok:
        # Fallback to direct zero-Cholesky SDD check if off-diagonal rounding broke SDD.
        l_zero = [[0] * n for _ in range(n)]
        ok, margins = _check_cholesky_sdd_int(mat_d, l_zero, mu_int)
        if ok:
            l_tri = l_zero

    rho_sq = max(0.0, 1.0 - (mu_int / s2))
    return {
        "ok": ok,
        "scale": scale,
        "mu_int": mu_int,
        "mu": mu_int / s2,
        "rho_bound": math.sqrt(rho_sq) if ok else 1.0,
        "sdd_margins": margins,
        "mat_d": mat_d,
        "l_tri": l_tri,
    }


class KYPDissipativeLatch:
    """Fixed-point Q16.16 bistable KYP contractive latch around wells ±1 (±65536).

    Error around the target well `w in {-1, +1}` obeys `e_{t+1} = (1 - alpha) e_t + xi_t`
    with integer SDD certificate on `A = [[1 - alpha]]` (`|1 - alpha| <= rho < 1`).
    """

    def __init__(
        self,
        alpha: float = 0.5,
        init_bit: int = 1,
        init_offset_q16: int = 0,
        scale: int = 256,
    ) -> None:
        if not (0.0 < alpha < 2.0):
            raise ValueError("alpha must lie in (0, 2) for contraction")
        self.alpha = alpha
        self.alpha_q16 = int(round(alpha * Q16_ONE))
        self.lin_a = 1.0 - alpha
        self.one_minus_alpha_q16 = int(round(abs(self.lin_a) * Q16_ONE))
        mu_target = 0.5 * max(1e-6, 1.0 - self.lin_a * self.lin_a)
        self.sdd_cert = kyp_verify_sdd([[self.lin_a]], mu=mu_target, scale=scale)
        if not self.sdd_cert["ok"]:
            raise ValueError(f"KYP SDD certificate failed for alpha={alpha}")
        self.rho = self.sdd_cert["rho_bound"]
        self.well_radius_q16 = Q16_ONE - 1
        # Exact ISS noise ceiling from certified contraction rho.
        self.eps_crit_q16 = max(
            0, int(math.floor((1.0 - self.rho) * self.well_radius_q16))
        )
        sign = 1 if init_bit > 0 else -1
        self.state_q16 = sign * Q16_ONE + init_offset_q16

    def target_well_q16(self, state_q16: int | None = None) -> int:
        val = self.state_q16 if state_q16 is None else state_q16
        return Q16_ONE if val >= 0 else -Q16_ONE

    def lyapunov_residual_q16(self, expected_bit: int) -> int:
        target = Q16_ONE if expected_bit > 0 else -Q16_ONE
        return abs(self.state_q16 - target)

    def step(self, noise_q16: int = 0, target_override_q16: int | None = None) -> int:
        target = self.target_well_q16() if target_override_q16 is None else target_override_q16
        err = self.state_q16 - target
        mag = (abs(err) * self.one_minus_alpha_q16) >> Q16_SHIFT
        if self.lin_a < 0.0:
            err_next = -mag if err >= 0 else mag
        else:
            err_next = mag if err >= 0 else -mag
        nxt = target + err_next + noise_q16
        limit = 2 * Q16_ONE
        if nxt > limit:
            nxt = limit
        elif nxt < -limit:
            nxt = -limit
        self.state_q16 = nxt
        return self.state_q16

    def run(self, steps: int, noise_seq_q16: list[int] | None = None) -> list[int]:
        traj: list[int] = [self.state_q16]
        for k in range(steps):
            xi = 0 if noise_seq_q16 is None else noise_seq_q16[k]
            traj.append(self.step(xi))
        return traj

    def decode_bit(self) -> int:
        return 1 if self.state_q16 >= 0 else -1

    def decode_b4(self) -> int:
        """Map decoded latch polarity to Belnap B4 truth domain (TRUE=2, FALSE=1)."""
        return 2 if self.state_q16 >= 0 else 1


class KYPMajorityVoter:
    """3-input noise-resilient KYP dissipative majority/parity gate.

    Couples 3 input dissipative latches dynamically into a bistable consensus latch.
    """

    def __init__(self, alpha: float = 0.5, mode: str = "majority") -> None:
        if mode not in ("majority", "parity"):
            raise ValueError("mode must be 'majority' or 'parity'")
        self.mode = mode
        self.input_latches = [KYPDissipativeLatch(alpha=alpha, init_bit=1) for _ in range(3)]
        self.latch = KYPDissipativeLatch(alpha=alpha, init_bit=1)

    def _coupled_drive_q16(self) -> int:
        w0 = self.input_latches[0].target_well_q16()
        w1 = self.input_latches[1].target_well_q16()
        w2 = self.input_latches[2].target_well_q16()
        if self.mode == "majority":
            return Q16_ONE if (w0 + w1 + w2) > 0 else -Q16_ONE
        return Q16_ONE if (w0 * w1 * w2) > 0 else -Q16_ONE

    def evaluate(
        self,
        inputs: tuple[int, int, int],
        steps: int = 16,
        noise_seq_q16: list[int] | None = None,
    ) -> dict:
        u0, u1, u2 = inputs
        n_len = len(noise_seq_q16) if noise_seq_q16 else 0
        for idx, u_val in enumerate((u0, u1, u2)):
            init_xi = 0 if n_len == 0 else noise_seq_q16[idx % n_len] // 2
            self.input_latches[idx].state_q16 = int(round(u_val * Q16_ONE)) + init_xi

        drive0 = self._coupled_drive_q16()
        self.latch.state_q16 = max(-Q16_ONE, min(Q16_ONE, drive0))

        # Reference oracle computed strictly after state setup for reporting only.
        if self.mode == "majority":
            ideal_bit = 1 if (u0 + u1 + u2) > 0 else -1
        else:
            prod = (1 if u0 >= 0 else -1) * (1 if u1 >= 0 else -1) * (1 if u2 >= 0 else -1)
            ideal_bit = 1 if prod >= 0 else -1

        max_v = self.latch.lyapunov_residual_q16(ideal_bit)
        for k in range(steps):
            for idx in range(3):
                xi_in = 0 if n_len == 0 else noise_seq_q16[(k * 3 + idx) % n_len]
                self.input_latches[idx].step(xi_in)
            drive_q16 = self._coupled_drive_q16()
            coupled_well = Q16_ONE if drive_q16 >= 0 else -Q16_ONE
            xi_out = 0 if n_len == 0 else noise_seq_q16[k % n_len]
            self.latch.step(xi_out, target_override_q16=coupled_well)
            max_v = max(max_v, self.latch.lyapunov_residual_q16(ideal_bit))
        return {
            "ideal_bit": ideal_bit,
            "decoded_bit": self.latch.decode_bit(),
            "decoded_b4": self.latch.decode_b4(),
            "correct": self.latch.decode_bit() == ideal_bit,
            "final_residual_q16": self.latch.lyapunov_residual_q16(ideal_bit),
            "max_residual_q16": max_v,
            "eps_crit_q16": self.latch.eps_crit_q16,
        }


def _physical_bit_flip_rate(beta: float, barrier: int, sigma_dot: float) -> float:
    """Boltzmann thermal excitation load suppressed by barrier and active drive sigma_dot."""
    exponent = beta * float(barrier) + 6.0 * sigma_dot
    return 0.5 / (1.0 + math.exp(min(exponent, 60.0)))


def _code_round_logical_error(d: int, p_phys: float) -> float:
    """Exact binomial majority-decoding logical error per QEC round for odd distance d."""
    t = (d - 1) // 2
    err = 0.0
    for w in range(t + 1, d + 1):
        err += math.comb(d, w) * (p_phys ** w) * ((1.0 - p_phys) ** (d - w))
    return min(1.0, max(0.0, err))


def thermo_self_correcting_sweep(seed: int = 2026) -> dict:
    """Sweep (d, beta, sigma_dot, L) verifying contraction, ISS stability, and 2D vs 3D gap."""
    rng = random.Random(seed)
    distances = (3, 5, 7)
    betas = (1.0, 2.0, 4.0)
    sigma_dots = (0.0, 0.05, 0.15, 0.35, 0.60)
    depths = (10, 50, 200)

    # 1. Exact Lean-mirrored algebraic threshold checks (Fraction)
    # Driven steady-state Strange vs Norrell at p=3, d=3, eta=1
    p_frac, eta_frac, d_frac = Fraction(3), Fraction(1), Fraction(3)
    p_eff = ((d_frac - eta_frac) * p_frac) / (eta_frac * d_frac + (d_frac - eta_frac) * p_frac)
    w_strange_00 = Fraction(4 * p_eff - 3, 9)
    w_norrell_00 = Fraction(5 * p_eff - 3, 18)
    # Cascaded passive death cliff at tau=9, d=10: L=6 alive, L=7 collapsed
    w_casc6 = Fraction(2 * (Fraction(9, 10) ** 6) - 1, -3)
    w_casc7 = Fraction(2 * (Fraction(9, 10) ** 7) - 1, -3)

    # 2. KYP SDD certificate + exponential contraction + ISS stability across L in {10, 50, 200}
    mat_a = [[0.45, 0.10], [-0.10, 0.45]]
    kyp_2d_cert = kyp_verify_sdd(mat_a, mu=0.50, scale=256)
    latch = KYPDissipativeLatch(alpha=0.5, init_bit=1, init_offset_q16=-20000)
    v0 = latch.lyapunov_residual_q16(1)
    unperturbed_ratios: dict[int, float] = {}
    for depth in depths:
        l_test = KYPDissipativeLatch(alpha=0.5, init_bit=1, init_offset_q16=-20000)
        l_test.run(depth)
        v_l = l_test.lyapunov_residual_q16(1)
        unperturbed_ratios[depth] = v_l / v0 if v0 > 0 else 0.0

    iss_retained: dict[int, bool] = {}
    for depth in depths:
        l_iss = KYPDissipativeLatch(alpha=0.5, init_bit=1, init_offset_q16=0)
        eps_safe = int(0.85 * l_iss.eps_crit_q16)
        noises = [rng.randint(-eps_safe, eps_safe) for _ in range(depth)]
        l_iss.run(depth, noises)
        iss_retained[depth] = (
            l_iss.decode_bit() == 1
            and l_iss.lyapunov_residual_q16(1) <= l_iss.well_radius_q16
        )

    # 3. 3D (barrier = d) vs 2D (barrier = 1) finite-temperature sweep
    records: list[dict] = []
    for d in distances:
        for beta in betas:
            for sigma_dot in sigma_dots:
                p_2d = _physical_bit_flip_rate(beta, 1, sigma_dot)
                p_3d = _physical_bit_flip_rate(beta, d, sigma_dot)
                round_err_2d = _code_round_logical_error(d, p_2d)
                round_err_3d = _code_round_logical_error(d, p_3d)
                for depth in depths:
                    log_fail_2d = 1.0 - (1.0 - round_err_2d) ** depth
                    log_fail_3d = 1.0 - (1.0 - round_err_3d) ** depth
                    # Couple into KYP latch trajectory noise scaled by physical error load
                    noise_amp_3d = int(p_3d * 1.5 * latch.eps_crit_q16)
                    noise_amp_2d = int(p_2d * 6.0 * latch.eps_crit_q16)
                    l3 = KYPDissipativeLatch(alpha=0.5, init_bit=1)
                    l2 = KYPDissipativeLatch(alpha=0.5, init_bit=1)
                    n3 = [rng.randint(-noise_amp_3d, noise_amp_3d) for _ in range(depth)]
                    n2 = [rng.randint(-noise_amp_2d, noise_amp_2d) for _ in range(depth)]
                    l3.run(depth, n3)
                    l2.run(depth, n2)
                    records.append(
                        {
                            "d": d,
                            "beta": beta,
                            "sigma_dot": sigma_dot,
                            "L": depth,
                            "p_phys_2d": p_2d,
                            "p_phys_3d": p_3d,
                            "logical_fail_2d": log_fail_2d,
                            "logical_fail_3d": log_fail_3d,
                            "kyp_3d_survived": l3.decode_bit() == 1,
                            "kyp_2d_survived": l2.decode_bit() == 1,
                        }
                    )

    return {
        "kyp_2d_cert": {
            "ok": kyp_2d_cert["ok"],
            "mu": kyp_2d_cert["mu"],
            "rho_bound": kyp_2d_cert["rho_bound"],
            "sdd_margins": kyp_2d_cert["sdd_margins"],
        },
        "exact_thresholds": {
            "w_strange_00": str(w_strange_00),
            "w_norrell_00": str(w_norrell_00),
            "w_casc6": str(w_casc6),
            "w_casc7": str(w_casc7),
        },
        "unperturbed_ratios": unperturbed_ratios,
        "iss_retained": iss_retained,
        "sweep_count": len(records),
        "records": records,
    }


def run_selftest() -> int:
    res = thermo_self_correcting_sweep()
    assert res["kyp_2d_cert"]["ok"] is True
    assert 0.0 < res["kyp_2d_cert"]["rho_bound"] < 1.0
    assert all(res["iss_retained"].values()), f"ISS failed: {res['iss_retained']}"
    assert res["unperturbed_ratios"][200] <= (0.5 ** 200) + 1e-12

    voter = KYPMajorityVoter(alpha=0.5, mode="majority")
    safe_eps = int(0.8 * voter.latch.eps_crit_q16)
    rng = random.Random(99)
    for bits in ((1, 1, -1), (-1, -1, 1), (1, 1, 1), (-1, -1, -1)):
        noises = [rng.randint(-safe_eps, safe_eps) for _ in range(32)]
        out = voter.evaluate(bits, steps=32, noise_seq_q16=noises)
        assert out["correct"], f"Majority voter failed on {bits}: {out}"

    # Verify 3D barrier suppresses logical error at beta=1.0, L=200 as d increases 3 -> 7
    r_d3 = [
        r for r in res["records"]
        if r["d"] == 3 and r["beta"] == 1.0 and r["sigma_dot"] == 0.0 and r["L"] == 200
    ][0]
    r_d7 = [
        r for r in res["records"]
        if r["d"] == 7 and r["beta"] == 1.0 and r["sigma_dot"] == 0.0 and r["L"] == 200
    ][0]
    assert r_d7["logical_fail_3d"] < r_d3["logical_fail_3d"]
    assert r_d7["logical_fail_3d"] < r_d7["logical_fail_2d"]

    print(
        f"THERMO_KYP_SELFTEST_PASS: sweep={res['sweep_count']} "
        f"rho2d={res['kyp_2d_cert']['rho_bound']:.4f} "
        f"fail2d(d=7,b=1,L=200)={r_d7['logical_fail_2d']:.3e} "
        f"fail3d(d=7,b=1,L=200)={r_d7['logical_fail_3d']:.3e}"
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="ELE Crack C KYP & Thermo Probe")
    parser.add_argument("--selftest", action="store_true", help="Run self-test assertions")
    parser.add_argument("--json", action="store_true", help="Print sweep summary JSON")
    args = parser.parse_args()

    if args.selftest:
        return run_selftest()
    res = thermo_self_correcting_sweep()
    if args.json:
        summary = {k: v for k, v in res.items() if k != "records"}
        print(json.dumps(summary, indent=2))
    else:
        print(f"THERMO_KYP_SWEEP: {res['sweep_count']} points, ISS={res['iss_retained']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
