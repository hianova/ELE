#!/usr/bin/env python3
"""Unit tests for ELE Crack C KYP dissipative attractors & thermodynamic order."""

from __future__ import annotations

from pathlib import Path
import random
import sys
import unittest

ELE_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ELE_ROOT / "prototypes"))

import thermo_kyp_probe as tkp  # noqa: E402


class TestThermoKYP(unittest.TestCase):
    def test_kyp_verify_sdd_soundness_and_rejection(self) -> None:
        cert = tkp.kyp_verify_sdd([[0.4, 0.1], [-0.1, 0.4]], mu=0.5, scale=256)
        self.assertTrue(cert["ok"])
        self.assertGreater(cert["mu"], 0.0)
        self.assertLess(cert["rho_bound"], 1.0)

        # Explicitly check quadratic form D v >= mu ||v||^2 on integer vectors
        mat_d = cert["mat_d"]
        mu_int = cert["mu_int"]
        for v in ((1, 0), (0, 1), (3, -5), (-7, 11)):
            quad = sum(v[i] * mat_d[i][j] * v[j] for i in range(2) for j in range(2))
            norm_sq = sum(x * x for x in v)
            self.assertGreaterEqual(quad, mu_int * norm_sq)

        # 3x3 coupled contractive system
        cert3 = tkp.kyp_verify_sdd(
            [[0.3, 0.1, -0.05], [-0.1, 0.35, 0.1], [0.05, -0.1, 0.3]],
            scale=256,
        )
        self.assertTrue(cert3["ok"])
        self.assertLess(cert3["rho_bound"], 1.0)

        # Non-contractive and over-margin cases must be rejected
        bad_norm = tkp.kyp_verify_sdd([[1.05, 0.0], [0.0, 0.5]], mu=0.1, scale=256)
        self.assertFalse(bad_norm["ok"])
        bad_mu = tkp.kyp_verify_sdd([[0.5, 0.0], [0.0, 0.5]], mu=0.90, scale=256)
        self.assertFalse(bad_mu["ok"])

        # Challenger quantization boundary regressions: ||A||_2^2 > 1 must never certify ok=True
        for mat_bad in (
            [[0.708367, 0.708367], [0.0, 0.0]],
            [[0.708107, 0.708107], [0.0, 0.0]],
            [[0.44725] * 5] + [[0.0] * 5 for _ in range(4)],
        ):
            self.assertFalse(tkp.kyp_verify_sdd(mat_bad, scale=256)["ok"])
            self.assertFalse(tkp.kyp_verify_sdd(mat_bad, mu=1e-6, scale=256)["ok"])

        # Genuinely contractive non-diagonal matrix must still certify ok=True
        good_cert = tkp.kyp_verify_sdd([[0.6, 0.2], [-0.1, 0.5]], scale=256)
        self.assertTrue(good_cert["ok"])
        self.assertGreater(good_cert["mu"], 0.0)
        self.assertLess(good_cert["rho_bound"], 1.0)

    def test_latch_exponential_contraction(self) -> None:
        for init_bit in (1, -1):
            offset = -25000 if init_bit == 1 else 25000
            latch = tkp.KYPDissipativeLatch(
                alpha=0.5, init_bit=init_bit, init_offset_q16=offset
            )
            v0 = latch.lyapunov_residual_q16(init_bit)
            self.assertEqual(v0, 25000)
            traj = latch.run(200)
            self.assertEqual(len(traj), 201)
            for step in (1, 5, 10, 50, 200):
                res = abs(traj[step] - init_bit * tkp.Q16_ONE)
                self.assertLessEqual(res, int(math_ceil_bound(v0, 0.5, step)) + 1)
            self.assertEqual(latch.lyapunov_residual_q16(init_bit), 0)
            self.assertEqual(latch.decode_bit(), init_bit)

    def test_latch_iss_perturbation_stability(self) -> None:
        rng = random.Random(2026)
        for init_bit in (1, -1):
            latch = tkp.KYPDissipativeLatch(alpha=0.5, init_bit=init_bit)
            # Safe adversarial bound well inside certified ISS radius (1 - 1/sqrt(2)) * Q16_ONE
            eps_safe = int(0.95 * latch.eps_crit_q16)
            noises = [rng.randint(-eps_safe, eps_safe) for _ in range(200)]
            latch.run(200, noises)
            self.assertEqual(latch.decode_bit(), init_bit)
            self.assertLessEqual(latch.lyapunov_residual_q16(init_bit), latch.well_radius_q16)

            # Worst-case constant push against the barrier inside eps_crit
            latch_const = tkp.KYPDissipativeLatch(alpha=0.5, init_bit=init_bit)
            push = -eps_safe if init_bit == 1 else eps_safe
            latch_const.run(200, [push] * 200)
            self.assertEqual(latch_const.decode_bit(), init_bit)

        # Over-threshold attack flips the latch
        latch_over = tkp.KYPDissipativeLatch(alpha=0.5, init_bit=1)
        latch_over.run(10, [-int(1.2 * tkp.Q16_ONE)] * 10)
        self.assertEqual(latch_over.decode_bit(), -1)

    def test_kyp_majority_and_parity_voters(self) -> None:
        rng = random.Random(77)
        for mode in ("majority", "parity"):
            voter = tkp.KYPMajorityVoter(alpha=0.5, mode=mode)
            eps_safe = int(0.85 * voter.latch.eps_crit_q16)
            for b0 in (-1, 1):
                for b1 in (-1, 1):
                    for b2 in (-1, 1):
                        noises = [rng.randint(-eps_safe, eps_safe) for _ in range(32)]
                        res = voter.evaluate((b0, b1, b2), steps=32, noise_seq_q16=noises)
                        self.assertTrue(res["correct"])
                        self.assertIn(res["decoded_b4"], (1, 2))
                        self.assertLessEqual(
                            res["max_residual_q16"], voter.latch.well_radius_q16
                        )

    def test_kyp_majority_adversarial_constant_iss_noise(self) -> None:
        for alpha in (0.5, 0.25):
            voter = tkp.KYPMajorityVoter(alpha=alpha, mode="majority")
            eps = voter.latch.eps_crit_q16
            for inputs in ((1, 1, -1), (1, -1, 1), (-1, 1, 1)):
                res = voter.evaluate(inputs, steps=64, noise_seq_q16=[-eps] * 64)
                self.assertTrue(res["correct"], f"Failed on {inputs} alpha={alpha}: {res}")
                self.assertEqual(res["decoded_b4"], 2)
                self.assertNotEqual(res["decoded_b4"], 3)
            res_neg = voter.evaluate((-1, -1, 1), steps=64, noise_seq_q16=[eps] * 64)
            self.assertTrue(res_neg["correct"], f"Failed on (-1,-1,1) alpha={alpha}: {res_neg}")
            self.assertEqual(res_neg["decoded_b4"], 1)
            self.assertNotEqual(res_neg["decoded_b4"], 3)

    def test_thermo_self_correcting_sweep_separations(self) -> None:
        from fractions import Fraction

        sweep = tkp.thermo_self_correcting_sweep(seed=2026)
        self.assertEqual(sweep["exact_thresholds"]["w_strange_00"], "-1/27")
        self.assertEqual(sweep["exact_thresholds"]["w_norrell_00"], "1/54")
        self.assertLess(Fraction(sweep["exact_thresholds"]["w_casc6"]), 0)
        self.assertGreaterEqual(Fraction(sweep["exact_thresholds"]["w_casc7"]), 0)
        self.assertTrue(all(sweep["iss_retained"].values()))
        self.assertEqual(sweep["unperturbed_ratios"][200], 0.0)

        by_key = {
            (r["d"], r["beta"], r["sigma_dot"], r["L"]): r for r in sweep["records"]
        }

        # Increasing distance d in 3D suppresses logical failure at beta=1.0, L=200
        self.assertLess(
            by_key[(7, 1.0, 0.0, 200)]["logical_fail_3d"],
            by_key[(5, 1.0, 0.0, 200)]["logical_fail_3d"],
        )
        self.assertLess(
            by_key[(5, 1.0, 0.0, 200)]["logical_fail_3d"],
            by_key[(3, 1.0, 0.0, 200)]["logical_fail_3d"],
        )

        # Active drive sigma_dot suppresses logical failure in both 2D and 3D
        self.assertLess(
            by_key[(5, 1.0, 0.60, 200)]["logical_fail_2d"],
            by_key[(5, 1.0, 0.0, 200)]["logical_fail_2d"],
        )
        self.assertLess(
            by_key[(5, 1.0, 0.60, 200)]["logical_fail_3d"],
            by_key[(5, 1.0, 0.0, 200)]["logical_fail_3d"],
        )

        # Depth degradation in uncooled 2D vs 3D protection
        self.assertGreater(
            by_key[(5, 1.0, 0.0, 200)]["logical_fail_2d"],
            by_key[(5, 1.0, 0.0, 10)]["logical_fail_2d"],
        )
        self.assertLess(
            by_key[(7, 2.0, 0.0, 200)]["logical_fail_3d"],
            1e-12,
        )


def math_ceil_bound(v0: int, rho: float, step: int) -> float:
    return v0 * (rho ** step)


if __name__ == "__main__":
    unittest.main(verbosity=2)
