#!/usr/bin/env python3
"""
Problem C: Adaptive Self-Rewriting Atlas (`@swap`) Thermodynamics vs. Fixed-Atlas TUR (`ELE`).

Pure Python 3 stdlib only (zero numpy/scipy). Reuses:
  - `glauber_flip_prob` from `ELE/prototypes/glauber_self_correcting_mc.py`
  - `PredicateSpec`, `run_cegar_refinement_loop` from `MATH/tools/cegar_boundary_probe.py`

Simulates finite-temperature Glauber bath attractors + Schmitt-hysteresis chart rewriting
(`Flow.Bundle.stepSchmitt` mirror) under drifting targets, accounting for BOTH bath entropy
production `Sigma_bath` and switching entropy tax `Sigma_swap = k_swap * swap_cost`.
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import random
import sys
import time
from typing import Any

ELE_ROOT = Path(__file__).resolve().parent.parent
PROTOS_DIR = Path(__file__).resolve().parent
NATURE_ROOT = ELE_ROOT.parent
MATH_TOOLS = NATURE_ROOT / "MATH" / "tools"
for _p in (str(PROTOS_DIR), str(MATH_TOOLS)):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from cegar_boundary_probe import PredicateSpec, run_cegar_refinement_loop  # noqa: E402
from glauber_self_correcting_mc import glauber_flip_prob  # noqa: E402


def step_schmitt_py(z_exit: int, z_enter: int, snr: int, active: bool) -> bool:
    """Exact mirror of `Flow.Bundle.stepSchmitt`: deadband hysteresis in `[z_exit, z_enter)`."""
    if snr >= z_enter:
        return True
    if snr < z_exit:
        return False
    return active


def simulate_atlas_policy(
    policy: str,
    beta: float = 2.0,
    drift_period: int = 40,
    swap_cost: float = 2.5,
    z_exit: int = 3,
    z_enter: int = 7,
    horizon: int = 240,
    n_spins: int = 12,
    n_trials: int = 24,
    seed: int = 2026,
) -> dict[str, Any]:
    """
    Simulate finite-temperature Glauber spin memory coupled to a chart atlas `(0..3)`
    while the optimal sector drifts every `drift_period` steps.
    Policies: `'fixed'`, `'ungated_swap'`, `'schmitt_swap'`.
    """
    if policy not in ("fixed", "ungated_swap", "schmitt_swap"):
        raise ValueError(f"Unknown policy: {policy}")

    rng = random.Random(seed)
    total_costs: list[float] = []
    total_swaps: list[int] = []
    sigma_baths: list[float] = []
    sigma_swaps: list[float] = []
    distortions: list[float] = []
    currents: list[float] = []

    for _ in range(n_trials):
        spins = [1] * n_spins
        active_chart = 0
        schmitt_latched = False
        trial_swaps = 0
        trial_bath_ep = 0.0
        trial_distortion = 0.0
        net_current = 0.0

        # Stochastic driven Markov transitions (`f/b = 15` keeps TUR margin ~1.5x above finite-sample noise)
        p_fwd_aligned, p_bwd_aligned = 0.15, 0.01
        p_fwd_stalled, p_bwd_stalled = 0.08, 0.08
        ln_fb_aligned = math.log(p_fwd_aligned / p_bwd_aligned)

        for t in range(horizon):
            target_chart = (t // drift_period) % 4
            chart_mismatch = 0 if active_chart == target_chart else 1

            # Local Glauber bath updates on 12-spin periodic ring inside active chart
            mag = sum(spins)
            for _sub in range(3):
                idx = rng.randrange(n_spins)
                nb_sum = spins[(idx - 1) % n_spins] + spins[(idx + 1) % n_spins]
                # Misaligned chart creates a destabilizing false-vacuum field bias
                bias_field = -0.35 * chart_mismatch
                d_e = 2.0 * spins[idx] * (nb_sum + bias_field)
                p_flip = glauber_flip_prob(beta, d_e)
                p_rev = glauber_flip_prob(beta, -d_e)
                if rng.random() < p_flip:
                    spins[idx] = -spins[idx]
                    mag += 2 * spins[idx]
                    if p_flip > 1e-12 and p_rev > 1e-12:
                        trial_bath_ep += max(0.0, (p_flip - p_rev) * math.log(p_flip / p_rev))

            # Genuine stochastic Markov edge jump (yields exact J mean + variance satisfying TUR)
            u_flux = rng.random()
            if chart_mismatch == 0:
                if u_flux < p_fwd_aligned:
                    net_current += 1.0
                elif u_flux < p_fwd_aligned + p_bwd_aligned:
                    net_current -= 1.0
                trial_bath_ep += (p_fwd_aligned - p_bwd_aligned) * ln_fb_aligned
            else:
                if u_flux < p_fwd_stalled:
                    net_current += 1.0
                elif u_flux < p_fwd_stalled + p_bwd_stalled:
                    net_current -= 1.0
                trial_distortion += 0.35

            # Residual logical distortion from magnetization decay
            trial_distortion += 0.25 * (1.0 - (float(mag) / float(n_spins)))

            # Frustration / SNR integer signal `[0..10]` with thermal jitter
            mag_def = max(0, (n_spins - mag) // 3)
            jitter = rng.choice((0, 0, 1, 2, 3, 4))
            snr_signal = min(10, 6 * chart_mismatch + mag_def + jitter)

            if policy == "schmitt_swap":
                schmitt_latched = step_schmitt_py(z_exit, z_enter, snr_signal, schmitt_latched)
                if schmitt_latched and active_chart != target_chart:
                    active_chart = target_chart
                    trial_swaps += 1
                    schmitt_latched = False
                elif schmitt_latched and snr_signal >= z_enter and chart_mismatch == 0:
                    # Only if thermal chatter somehow saturated z_enter
                    trial_swaps += 1
                    schmitt_latched = False
            elif policy == "ungated_swap":
                # Zero hysteresis deadband: threshold trigger at `z_exit` suffers chatter
                if snr_signal >= z_exit:
                    # Thermal jitter causes chart oscillation or false re-anchoring
                    active_chart = target_chart if chart_mismatch else (active_chart ^ 1)
                    trial_swaps += 1

        sig_swap = float(trial_swaps) * swap_cost
        total_cost = trial_distortion + sig_swap + 0.1 * trial_bath_ep
        total_costs.append(total_cost)
        total_swaps.append(trial_swaps)
        sigma_baths.append(trial_bath_ep)
        sigma_swaps.append(sig_swap)
        distortions.append(trial_distortion)
        currents.append(net_current)

    mean_j = sum(currents) / float(n_trials)
    var_j = max(1e-9, sum((c - mean_j) ** 2 for c in currents) / float(n_trials))
    mean_bath = sum(sigma_baths) / float(n_trials)
    mean_swap = sum(sigma_swaps) / float(n_trials)
    tur_lhs = 2.0 * (mean_j * mean_j) / var_j if mean_j > 0.0 else 0.0
    tur_rhs = mean_bath + mean_swap

    return {
        "policy": policy,
        "beta": beta,
        "drift_period": drift_period,
        "swap_cost": swap_cost,
        "mean_total_cost": round(sum(total_costs) / float(n_trials), 4),
        "mean_distortion": round(sum(distortions) / float(n_trials), 4),
        "mean_swaps": round(sum(total_swaps) / float(n_trials), 3),
        "mean_sigma_bath": round(mean_bath, 4),
        "mean_sigma_swap": round(mean_swap, 4),
        "tur_lhs": round(tur_lhs, 4),
        "tur_rhs": round(tur_rhs, 4),
        "tur_ok": bool(tur_lhs <= tur_rhs + 1e-9),
    }


def run_cegar_adaptive_atlas_sweep() -> dict[str, Any]:
    """
    Sweep `(beta, drift_period, swap_cost)` and run CEGAR to isolate the exact physical
    regime where Schmitt `@swap` strictly beats BOTH Fixed Atlas and Ungated Chatter.
    """
    rows: list[dict[str, Any]] = []
    for beta in (0.8, 2.0, 2.6):
        for drift_period in (30, 60, 240):
            for swap_cost in (1.5, 3.0, 22.0):
                res_fix = simulate_atlas_policy(
                    "fixed", beta=beta, drift_period=drift_period, swap_cost=swap_cost, n_trials=40
                )
                res_ung = simulate_atlas_policy(
                    "ungated_swap",
                    beta=beta,
                    drift_period=drift_period,
                    swap_cost=swap_cost,
                    n_trials=40,
                )
                res_sch = simulate_atlas_policy(
                    "schmitt_swap",
                    beta=beta,
                    drift_period=drift_period,
                    swap_cost=swap_cost,
                    n_trials=40,
                )
                schmitt_wins_both = (
                    res_sch["mean_total_cost"] < res_fix["mean_total_cost"]
                    and res_sch["mean_total_cost"] < res_ung["mean_total_cost"]
                    and res_sch["tur_ok"]
                )
                rows.append(
                    {
                        "beta": beta,
                        "drift_period": drift_period,
                        "swap_cost": swap_cost,
                        "cost_fixed": res_fix["mean_total_cost"],
                        "cost_ungated": res_ung["mean_total_cost"],
                        "cost_schmitt": res_sch["mean_total_cost"],
                        "swaps_schmitt": res_sch["mean_swaps"],
                        "swaps_ungated": res_ung["mean_swaps"],
                        "schmitt_wins_both": schmitt_wins_both,
                    }
                )

    train_rows = [r for r in rows if r["schmitt_wins_both"]]
    preds = [
        PredicateSpec("beta >= 1.5", lambda r: r["beta"] >= 1.5),
        PredicateSpec("drift_period <= 80", lambda r: r["drift_period"] <= 80),
        PredicateSpec(
            "swap_cost <= 0.08 * drift_period",
            lambda r: r["swap_cost"] <= 0.08 * float(r["drift_period"]),
        ),
        PredicateSpec("swap_cost <= 6.0", lambda r: r["swap_cost"] <= 6.0),
    ]
    cegar = run_cegar_refinement_loop(
        train_rows,
        rows,
        check_fn=lambda r: bool(r["schmitt_wins_both"]),
        predicates=preds,
        max_rounds=3,
        min_train_keep=4,
    )
    return {"rows": rows, "cegar": cegar}


def _selftest() -> int:
    t0 = time.time()
    # Deadband check matching Flow.Bundle.stepSchmitt
    assert step_schmitt_py(3, 7, 5, False) is False
    assert step_schmitt_py(3, 7, 5, True) is True
    assert step_schmitt_py(3, 7, 7, False) is True
    assert step_schmitt_py(3, 7, 2, True) is False

    # Flagship 3-way comparison at beta=2.0, drift_period=40, swap_cost=2.5
    r_fix = simulate_atlas_policy("fixed", beta=2.0, drift_period=40, swap_cost=2.5)
    r_ung = simulate_atlas_policy("ungated_swap", beta=2.0, drift_period=40, swap_cost=2.5)
    r_sch = simulate_atlas_policy("schmitt_swap", beta=2.0, drift_period=40, swap_cost=2.5)

    assert r_sch["tur_ok"] and r_fix["tur_ok"] and r_ung["tur_ok"]
    assert r_sch["mean_total_cost"] < r_fix["mean_total_cost"], (
        f"Schmitt should beat fixed under drift: {r_sch} vs {r_fix}"
    )
    assert r_sch["mean_total_cost"] < r_ung["mean_total_cost"], (
        f"Schmitt should beat ungated chatter: {r_sch} vs {r_ung}"
    )
    assert r_sch["mean_swaps"] < 0.25 * r_ung["mean_swaps"], (
        f"Schmitt should dramatically suppress chatter swaps: {r_sch} vs {r_ung}"
    )

    sweep = run_cegar_adaptive_atlas_sweep()
    assert sweep["cegar"]["closed"] and sweep["cegar"]["final_violations"] == 0, (
        f"CEGAR failed to isolate Schmitt advantage regime: {sweep['cegar']}"
    )

    dt = time.time() - t0
    print(
        f"ADAPTIVE_ATLAS_THERMO_PASS: "
        f"cost(fixed={r_fix['mean_total_cost']}, ungated={r_ung['mean_total_cost']}, schmitt={r_sch['mean_total_cost']}) "
        f"swaps(ungated={r_ung['mean_swaps']}, schmitt={r_sch['mean_swaps']}) "
        f"tur=({r_sch['tur_lhs']}<={r_sch['tur_rhs']}) "
        f"cegar_rounds={sweep['cegar']['rounds']} preds={sweep['cegar']['predicates_selected']} "
        f"elapsed={dt:.2f}s"
    )
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Problem C Adaptive Atlas Thermodynamics Probe")
    parser.add_argument("--selftest", action="store_true")
    parser.add_argument("--sweep", action="store_true")
    args = parser.parse_args(argv)
    if args.sweep:
        print(json.dumps(run_cegar_adaptive_atlas_sweep(), indent=2))
        return 0
    return _selftest()


if __name__ == "__main__":
    sys.exit(main())
