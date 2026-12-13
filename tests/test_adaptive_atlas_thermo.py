#!/usr/bin/env python3
"""
Tests for Problem C (`ELE`): Adaptive Self-Rewriting Atlas (`@swap`) Thermodynamics.

Pure Python 3 stdlib only. Verifies:
  1. Exact parity with `Flow.Bundle.stepSchmitt` hysteresis deadband `[zExit, zEnter)`.
  2. Flagship 3-way thermodynamic separation: Schmitt `@swap` beats both Fixed Atlas
     (drift distortion trap) and Naïve Ungated `@swap` (thermal chatter entropy explosion).
  3. Augmented TUR holds across all simulated trajectories (`tur_lhs <= tur_rhs`).
  4. Shared `MATH/tools/cegar_boundary_probe.py` CEGAR loop closes with `0` violations.
"""

from __future__ import annotations

from pathlib import Path
import sys
import unittest

ELE_ROOT = Path(__file__).resolve().parent.parent
PROTOS_DIR = ELE_ROOT / "prototypes"
if str(PROTOS_DIR) not in sys.path:
    sys.path.insert(0, str(PROTOS_DIR))

import adaptive_atlas_thermo_probe as ap  # noqa: E402


class TestAdaptiveAtlasThermo(unittest.TestCase):
    def test_schmitt_deadband_parity(self) -> None:
        self.assertFalse(ap.step_schmitt_py(3, 7, 3, False))
        self.assertFalse(ap.step_schmitt_py(3, 7, 6, False))
        self.assertTrue(ap.step_schmitt_py(3, 7, 6, True))
        self.assertTrue(ap.step_schmitt_py(3, 7, 7, False))
        self.assertFalse(ap.step_schmitt_py(3, 7, 2, True))

    def test_three_way_separation_and_augmented_tur(self) -> None:
        r_fix = ap.simulate_atlas_policy("fixed", beta=2.0, drift_period=40, swap_cost=2.5)
        r_ung = ap.simulate_atlas_policy("ungated_swap", beta=2.0, drift_period=40, swap_cost=2.5)
        r_sch = ap.simulate_atlas_policy("schmitt_swap", beta=2.0, drift_period=40, swap_cost=2.5)

        self.assertTrue(r_fix["tur_ok"])
        self.assertTrue(r_ung["tur_ok"])
        self.assertTrue(r_sch["tur_ok"])
        self.assertLess(r_sch["mean_total_cost"], r_fix["mean_total_cost"])
        self.assertLess(r_sch["mean_total_cost"], r_ung["mean_total_cost"])
        self.assertLess(r_sch["mean_swaps"], 0.25 * r_ung["mean_swaps"])

    def test_cegar_adaptive_regime_closure(self) -> None:
        sweep = ap.run_cegar_adaptive_atlas_sweep()
        self.assertTrue(sweep["cegar"]["closed"])
        self.assertEqual(sweep["cegar"]["final_violations"], 0)
        self.assertGreaterEqual(sweep["cegar"]["final_train_count"], 4)


if __name__ == "__main__":
    res = unittest.main(verbosity=2, exit=False)
    sys.exit(0 if res.result.wasSuccessful() else 1)
