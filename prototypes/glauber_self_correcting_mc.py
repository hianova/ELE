#!/usr/bin/env python3
"""ELE Crack C Prototype: Finite-Temperature Glauber Thermal-Bath MC & Empirical TUR.

Pure Python 3 stdlib only (zero numpy/scipy). Empirically verifies:
1. Local Glauber spin-flip bath dynamics (`p_flip = 1 / (1 + exp(beta * dE))`) across:
   - 1D periodic Ising chain (`L in {6, 10, 14}`, constant barrier `dE = 4`):
     non-growing / sub-exponential lifetime vs `L`.
   - 2D periodic Ising torus (`L in {4, 6, 8}`, barrier `~ L`, `beta > beta_c`):
     strong lifetime growth with `L`.
   - 2D constant-barrier string-excitation model (2D Toric Code plaquette sector) vs
     3D cubic membrane-barrier spin/bond-stabilizer model (`L in {3, 4, 5}`) at
     identical finite `beta`: sharp 3D vs 2D separation and monotonic suppression in 3D.
2. Driven 3-state ring discrete-time Markov trajectory TUR (`f = 4, b = 1` per edge,
   matching `markov_3state_tur_concrete_witness` in `ELE/lean/ThermodynamicOrder.lean`):
   `2 * <J>^2 / Var(J) <= Sigma_quad <= Sigma`.
"""

from __future__ import annotations

import argparse
import json
import math
import random
import sys
import time

BETA_C_2D_ISING = 0.5 * math.log(1.0 + math.sqrt(2.0))


def glauber_flip_prob(beta: float, delta_e: float) -> float:
    """Exact local Glauber heat-bath flip probability `1 / (1 + exp(beta * delta_e))`."""
    x = max(-700.0, min(700.0, beta * delta_e))
    return 1.0 / (1.0 + math.exp(x))


def build_glauber_prob_table(beta: float, max_coord: int) -> dict[int, float]:
    """Precompute exact Glauber probabilities for integer Ising/stabilizer energy shifts."""
    return {
        d_e: glauber_flip_prob(beta, float(d_e))
        for d_e in range(-2 * max_coord, 2 * max_coord + 1, 2)
    }


def build_torus_neighbors(length: int, dim: int) -> tuple[tuple[int, ...], ...]:
    """Build periodic hypercubic nearest-neighbor index table for `L^dim` spins."""
    if length < 2 or dim < 1:
        raise ValueError("length >= 2 and dim >= 1 required")
    n_spins = length ** dim
    strides = [length ** axis for axis in range(dim)]
    neighbors: list[tuple[int, ...]] = []
    for idx in range(n_spins):
        nbs: list[int] = []
        for stride in strides:
            coord = (idx // stride) % length
            base = idx - coord * stride
            nbs.append(base + ((coord - 1) % length) * stride)
            nbs.append(base + ((coord + 1) % length) * stride)
        neighbors.append(tuple(nbs))
    return tuple(neighbors)


def simulate_ising_glauber(
    length: int,
    dim: int,
    beta: float,
    n_trials: int = 50,
    max_sweeps: int = 200,
    seed: int = 2026,
    stop_on_flip: bool = True,
) -> dict:
    """Simulate local Glauber spin-flip dynamics on an `L^dim` periodic Ising torus.

    All spins initialize to `+1` (ordered logical sector). Each sweep attempts `L^dim`
    uniform single-spin flips with `p_flip = 1 / (1 + exp(beta * dE))`.
    """
    rng = random.Random(seed)
    n_spins = length ** dim
    neighbors = build_torus_neighbors(length, dim)
    p_table = build_glauber_prob_table(beta, 2 * dim)

    lifetimes: list[int] = []
    any_flip_fails = 0
    final_fails = 0

    for _ in range(n_trials):
        spins = [1] * n_spins
        mag = n_spins
        first_fail_sweep = max_sweeps
        flipped_sector = False
        for sweep in range(1, max_sweeps + 1):
            for _step in range(n_spins):
                idx = rng.randrange(n_spins)
                nb_sum = 0
                for nb in neighbors[idx]:
                    nb_sum += spins[nb]
                d_e = 2 * spins[idx] * nb_sum
                if rng.random() < p_table[d_e]:
                    spins[idx] = -spins[idx]
                    mag += 2 * spins[idx]
            if not flipped_sector and mag <= 0:
                first_fail_sweep = sweep
                flipped_sector = True
                if stop_on_flip:
                    break
        lifetimes.append(first_fail_sweep)
        if flipped_sector:
            any_flip_fails += 1
        if mag <= 0:
            final_fails += 1

    mean_life = sum(lifetimes) / float(n_trials)
    return {
        "L": length,
        "dim": dim,
        "beta": beta,
        "n_spins": n_spins,
        "n_trials": n_trials,
        "max_sweeps": max_sweeps,
        "mean_lifetime_sweeps": mean_life,
        "final_fail_rate": final_fails / float(n_trials),
        "first_passage_fail_rate": any_flip_fails / float(n_trials),
    }


def decode_2d_toric_plaquette_fail(
    h_spins: list[int], v_spins: list[int], length: int
) -> tuple[bool, bool]:
    """Clean weight-4 plaquette defects via toroidal Manhattan greedy matching and check logicals.

    Returns `(logical_failed, syndrome_clean)`.
    """
    defects: list[tuple[int, int]] = []
    for x in range(length):
        xp = (x + 1) % length
        for y in range(length):
            yp = (y + 1) % length
            plaq_val = (
                h_spins[x * length + y]
                * h_spins[x * length + yp]
                * v_spins[x * length + y]
                * v_spins[xp * length + y]
            )
            if plaq_val < 0:
                defects.append((x, y))

    hc = h_spins[:]
    vc = v_spins[:]
    rem = defects[:]
    while len(rem) >= 2:
        ax, ay = rem.pop(0)
        best_i = 0
        best_dist = 10 ** 9
        for i, (bx, by) in enumerate(rem):
            dx = abs(bx - ax)
            dx = min(dx, length - dx)
            dy = abs(by - ay)
            dy = min(dy, length - dy)
            dist = dx + dy
            if dist < best_dist:
                best_dist = dist
                best_i = i
        bx, by = rem.pop(best_i)
        cx, cy = ax, ay

        dx_fwd = (bx - ax) % length
        dx_bwd = (ax - bx) % length
        if dx_fwd <= dx_bwd:
            for _ in range(dx_fwd):
                cx = (cx + 1) % length
                vc[cx * length + cy] *= -1
        else:
            for _ in range(dx_bwd):
                vc[cx * length + cy] *= -1
                cx = (cx - 1) % length

        dy_fwd = (by - ay) % length
        dy_bwd = (ay - by) % length
        if dy_fwd <= dy_bwd:
            for _ in range(dy_fwd):
                cy = (cy + 1) % length
                hc[cx * length + cy] *= -1
        else:
            for _ in range(dy_bwd):
                hc[cx * length + cy] *= -1
                cy = (cy - 1) % length

    syndrome_clean = True
    for x in range(length):
        xp = (x + 1) % length
        for y in range(length):
            yp = (y + 1) % length
            if hc[x * length + y] * hc[x * length + yp] * vc[x * length + y] * vc[xp * length + y] != 1:
                syndrome_clean = False
                break
        if not syndrome_clean:
            break

    lz1 = 1
    for x in range(length):
        lz1 *= hc[x * length]
    lz2 = 1
    for y in range(length):
        lz2 *= vc[y]
    return ((lz1 < 0) or (lz2 < 0)), syndrome_clean


def simulate_2d_toric_glauber(
    length: int,
    beta: float,
    n_trials: int = 40,
    sweeps: int = 100,
    check_interval: int = 5,
    seed: int = 2026,
) -> dict:
    """Simulate 2D constant-barrier string-excitation (Toric Code plaquette) Glauber bath.

    Each of `2 * L^2` edge spins couples to 2 weight-4 plaquette stabilizers, giving
    energy shifts `dE in {-4, 0, +4}` and constant string-creation barrier `dE = 4`.
    """
    rng = random.Random(seed)
    half = length * length
    n_edges = 2 * half
    p_table = build_glauber_prob_table(beta, 2)

    survivals: list[int] = []
    final_fails = 0
    all_clean = True

    for _ in range(n_trials):
        h_spins = [1] * half
        v_spins = [1] * half
        plaq = [1] * half
        first_fail = sweeps
        for sweep in range(1, sweeps + 1):
            for _step in range(n_edges):
                idx = rng.randrange(n_edges)
                if idx < half:
                    x, y = divmod(idx, length)
                    p1 = x * length + y
                    p2 = x * length + ((y - 1) % length)
                    d_e = 2 * (plaq[p1] + plaq[p2])
                    if rng.random() < p_table[d_e]:
                        h_spins[idx] = -h_spins[idx]
                        plaq[p1] = -plaq[p1]
                        plaq[p2] = -plaq[p2]
                else:
                    e = idx - half
                    x, y = divmod(e, length)
                    p1 = x * length + y
                    p2 = ((x - 1) % length) * length + y
                    d_e = 2 * (plaq[p1] + plaq[p2])
                    if rng.random() < p_table[d_e]:
                        v_spins[e] = -v_spins[e]
                        plaq[p1] = -plaq[p1]
                        plaq[p2] = -plaq[p2]
            if first_fail == sweeps and (sweep % check_interval == 0 or sweep == sweeps):
                failed, clean = decode_2d_toric_plaquette_fail(h_spins, v_spins, length)
                all_clean = all_clean and clean
                if failed:
                    first_fail = sweep
        final_failed, clean_end = decode_2d_toric_plaquette_fail(h_spins, v_spins, length)
        all_clean = all_clean and clean_end
        if final_failed:
            final_fails += 1
        survivals.append(first_fail)

    return {
        "L": length,
        "beta": beta,
        "n_edges": n_edges,
        "n_trials": n_trials,
        "sweeps": sweeps,
        "barrier_energy": 4,
        "fail_rate": final_fails / float(n_trials),
        "mean_survival_sweeps": sum(survivals) / float(n_trials),
        "syndrome_all_clean": all_clean,
    }


def _weighted_ring_tur_stats(samples: list[float], horizon: float) -> dict:
    """Compute empirical current mean, variance rate, and precision ratio `2 <J>^2 / Var(J)`."""
    n = len(samples)
    mean_j = sum(samples) / float(n)
    var_j = sum((x - mean_j) ** 2 for x in samples) / float(max(1, n - 1))
    mean_rate = mean_j / horizon
    var_rate = var_j / horizon
    tur_lhs = (2.0 * mean_rate * mean_rate / var_rate) if var_rate > 0.0 else 0.0
    return {
        "mean_current": mean_rate,
        "var_current": var_rate,
        "tur_lhs": tur_lhs,
    }


def simulate_3state_ring_tur(
    f: float = 4.0,
    b: float = 1.0,
    dt: float = 0.01,
    horizon: float = 1.0,
    n_traj: int = 6000,
    weights: tuple[float, float, float] = (1.0, 0.0, 0.0),
    seed: int = 2026,
) -> dict:
    """Simulate discrete-time Markov trajectories on the driven 3-state ring.

    Matches `markov_3state_tur_concrete_witness` (`f = 4, b = 1, J = 3, A = 5` per edge).
    Per discrete step `dt`, transition probabilities from each state `s in {0, 1, 2}` are
    `p_fwd = 3 * f * dt`, `p_bwd = 3 * b * dt`, and `p_stay = 1 - p_fwd - p_bwd`, yielding
    stationary distribution `pi = (1/3, 1/3, 1/3)` and stationary edge fluxes `(f, b)`.
    """
    if f <= 0.0 or b <= 0.0 or dt <= 0.0 or horizon <= 0.0:
        raise ValueError("f, b, dt, horizon must be strictly positive")
    p_fwd = 3.0 * f * dt
    p_bwd = 3.0 * b * dt
    if p_fwd + p_bwd > 1.0 + 1e-12:
        raise ValueError(f"dt={dt} too large for rates f={f}, b={b}: p_fwd + p_bwd = {p_fwd + p_bwd}")

    n_steps = max(1, int(round(horizon / dt)))
    eff_horizon = n_steps * dt
    rng = random.Random(seed)
    w0, w1, w2 = weights
    w_tuple = (w0, w1, w2)

    weighted_samples: list[float] = []
    edge0_samples: list[float] = []
    cycle_samples: list[float] = []

    p_cut = p_fwd + p_bwd
    for tr in range(n_traj):
        state = tr % 3
        j_weighted = 0.0
        j_edge0 = 0.0
        j_cycle = 0.0
        for _ in range(n_steps):
            u = rng.random()
            if u < p_fwd:
                edge = state
                state = (state + 1) % 3
                j_weighted += w_tuple[edge]
                if edge == 0:
                    j_edge0 += 1.0
                j_cycle += 1.0
            elif u < p_cut:
                state = (state - 1) % 3
                edge = state
                j_weighted -= w_tuple[edge]
                if edge == 0:
                    j_edge0 -= 1.0
                j_cycle -= 1.0
        weighted_samples.append(j_weighted)
        edge0_samples.append(j_edge0)
        cycle_samples.append(j_cycle)

    primary = _weighted_ring_tur_stats(weighted_samples, eff_horizon)
    edge0_stats = _weighted_ring_tur_stats(edge0_samples, eff_horizon)
    cycle_stats = _weighted_ring_tur_stats(cycle_samples, eff_horizon)

    sigma_quad = 3.0 * (2.0 * (f - b) ** 2 / (f + b))
    sigma_kl = 3.0 * (f - b) * math.log(f / b) if abs(f - b) > 0.0 else 0.0
    tur_holds = (
        primary["tur_lhs"] <= sigma_quad + 1e-12
        and sigma_quad <= sigma_kl + 1e-12
    )

    return {
        "f": f,
        "b": b,
        "dt": dt,
        "n_steps": n_steps,
        "horizon": eff_horizon,
        "n_traj": n_traj,
        "weights": list(weights),
        "mean_current": primary["mean_current"],
        "var_current": primary["var_current"],
        "tur_lhs": primary["tur_lhs"],
        "sigma_quad": sigma_quad,
        "sigma_kl": sigma_kl,
        "tur_holds": tur_holds,
        "edge0_mean_current": edge0_stats["mean_current"],
        "total_cycle_mean_current": cycle_stats["mean_current"],
    }


def run_glauber_tur_suite(seed: int = 2026) -> dict:
    """Run all 4 Crack C finite-T Glauber MC and Markov TUR empirical verifications."""
    t0 = time.perf_counter()

    # 1. 1D periodic Ising chain (constant barrier dE = 4 -> non-growing lifetime vs L)
    beta_1d = 1.35
    ising_1d = {
        L: simulate_ising_glauber(
            L, dim=1, beta=beta_1d, n_trials=60, max_sweeps=400, seed=seed + L, stop_on_flip=True
        )
        for L in (6, 10, 14)
    }

    # 2. 2D periodic Ising torus (barrier ~ L at beta > beta_c -> strong lifetime growth)
    beta_2d = 0.51
    ising_2d = {
        L: simulate_ising_glauber(
            L, dim=2, beta=beta_2d, n_trials=40, max_sweeps=450, seed=seed + 20 + L, stop_on_flip=True
        )
        for L in (4, 6, 8)
    }

    # 3. 2D constant-barrier string model vs 3D membrane-barrier model (L in {3, 4, 5})
    beta_cmp = 0.275
    sweeps_cmp = 100
    toric_2d = {
        L: simulate_2d_toric_glauber(
            L, beta=beta_cmp, n_trials=40, sweeps=sweeps_cmp, check_interval=5, seed=seed + 100 + L
        )
        for L in (3, 4, 5)
    }
    cubic_3d = {
        L: simulate_ising_glauber(
            L,
            dim=3,
            beta=beta_cmp,
            n_trials=50,
            max_sweeps=sweeps_cmp,
            seed=seed + 10 * L,
            stop_on_flip=False,
        )
        for L in (3, 4, 5)
    }

    # 4. Driven 3-state ring discrete-time Markov trajectory TUR (f=4, b=1 per edge)
    tur_driven = simulate_3state_ring_tur(
        f=4.0, b=1.0, dt=0.01, horizon=0.75, n_traj=6000, weights=(1.0, 0.0, 0.0), seed=seed
    )
    tur_eq = simulate_3state_ring_tur(
        f=2.5, b=2.5, dt=0.01, horizon=0.75, n_traj=2000, weights=(1.0, 0.0, 0.0), seed=seed + 1
    )

    elapsed_s = time.perf_counter() - t0
    return {
        "seed": seed,
        "elapsed_s": elapsed_s,
        "beta_c_2d_ising": BETA_C_2D_ISING,
        "ising_1d": ising_1d,
        "ising_2d": ising_2d,
        "toric_2d_string": toric_2d,
        "cubic_3d_membrane": cubic_3d,
        "markov_3state_tur": tur_driven,
        "markov_3state_equilibrium": tur_eq,
    }


def verify_suite_assertions(res: dict) -> None:
    """Assert all physical scaling, thermal separation, and Markov TUR inequalities."""
    i1d = res["ising_1d"]
    assert i1d[14]["mean_lifetime_sweeps"] <= 1.25 * i1d[6]["mean_lifetime_sweeps"], i1d

    i2d = res["ising_2d"]
    assert i2d[4]["beta"] > res["beta_c_2d_ising"]
    assert i2d[8]["mean_lifetime_sweeps"] > i2d[6]["mean_lifetime_sweeps"] > i2d[4]["mean_lifetime_sweeps"], i2d
    assert i2d[8]["final_fail_rate"] < i2d[4]["final_fail_rate"], i2d

    t2d = res["toric_2d_string"]
    c3d = res["cubic_3d_membrane"]
    for L in (3, 4, 5):
        assert t2d[L]["syndrome_all_clean"] is True
        assert c3d[L]["final_fail_rate"] < 0.5 * t2d[L]["fail_rate"], (L, c3d[L], t2d[L])
        assert c3d[L]["mean_lifetime_sweeps"] > t2d[L]["mean_survival_sweeps"], (L, c3d[L], t2d[L])
    assert c3d[5]["final_fail_rate"] < c3d[4]["final_fail_rate"] < c3d[3]["final_fail_rate"], c3d
    assert c3d[5]["first_passage_fail_rate"] < c3d[4]["first_passage_fail_rate"] < c3d[3]["first_passage_fail_rate"], c3d
    assert c3d[5]["final_fail_rate"] < 0.05 and t2d[5]["fail_rate"] > 0.50

    tur = res["markov_3state_tur"]
    assert tur["tur_holds"] is True, tur
    assert tur["tur_lhs"] <= tur["sigma_quad"] <= tur["sigma_kl"], tur
    assert abs(tur["mean_current"] - 3.0) < 0.15, tur
    assert abs(tur["total_cycle_mean_current"] - 9.0) < 0.35, tur

    eq = res["markov_3state_equilibrium"]
    assert abs(eq["mean_current"]) < 0.15, eq
    assert eq["sigma_quad"] == 0.0 and eq["sigma_kl"] == 0.0, eq


def run_selftest(seed: int = 2026) -> int:
    res = run_glauber_tur_suite(seed=seed)
    verify_suite_assertions(res)

    i1d = res["ising_1d"]
    i2d = res["ising_2d"]
    t2d = res["toric_2d_string"]
    c3d = res["cubic_3d_membrane"]
    tur = res["markov_3state_tur"]

    print(
        "GLAUBER_MC_SELFTEST_PASS: "
        f"1D_life=({i1d[6]['mean_lifetime_sweeps']:.1f},{i1d[10]['mean_lifetime_sweeps']:.1f},{i1d[14]['mean_lifetime_sweeps']:.1f}) "
        f"2D_life=({i2d[4]['mean_lifetime_sweeps']:.1f},{i2d[6]['mean_lifetime_sweeps']:.1f},{i2d[8]['mean_lifetime_sweeps']:.1f}) "
        f"2D_fail=({t2d[3]['fail_rate']:.3f},{t2d[4]['fail_rate']:.3f},{t2d[5]['fail_rate']:.3f}) "
        f"3D_fail=({c3d[3]['final_fail_rate']:.3f},{c3d[4]['final_fail_rate']:.3f},{c3d[5]['final_fail_rate']:.3f}) "
        f"TUR=({tur['tur_lhs']:.3f}<={tur['sigma_quad']:.3f}<={tur['sigma_kl']:.3f}) "
        f"<J>={tur['mean_current']:.3f} Var={tur['var_current']:.3f} "
        f"elapsed={res['elapsed_s']:.2f}s"
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(
        description="ELE Crack C Finite-Temperature Glauber MC & Empirical TUR Verifier"
    )
    parser.add_argument("--selftest", action="store_true", help="Run self-test assertions")
    parser.add_argument("--json", action="store_true", help="Print full metrics JSON")
    parser.add_argument("--seed", type=int, default=2026, help="Deterministic PRNG seed")
    args = parser.parse_args()

    if args.selftest:
        return run_selftest(seed=args.seed)

    res = run_glauber_tur_suite(seed=args.seed)
    if args.json:
        print(json.dumps(res, indent=2, sort_keys=True))
    else:
        tur = res["markov_3state_tur"]
        print(
            f"GLAUBER_MC_SUITE: elapsed={res['elapsed_s']:.2f}s "
            f"TUR={tur['tur_lhs']:.3f}<={tur['sigma_quad']:.3f}<={tur['sigma_kl']:.3f}"
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
