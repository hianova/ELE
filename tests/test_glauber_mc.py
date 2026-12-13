#!/usr/bin/env python3
"""Unit tests for ELE Crack C Glauber thermal-bath MC & empirical Markov TUR."""

from __future__ import annotations

import math
from pathlib import Path
import random
import sys
import time
import unittest

ELE_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ELE_ROOT / "prototypes"))

import glauber_self_correcting_mc as gmc  # noqa: E402


class TestGlauberSelfCorrectingMC(unittest.TestCase):
    def test_glauber_detailed_balance_and_exact_boltzmann_1d(self) -> None:
        beta = 0.8
        for d_e in (0, 4, 8, 12):
            p_up = gmc.glauber_flip_prob(beta, float(d_e))
            p_dn = gmc.glauber_flip_prob(beta, float(-d_e))
            self.assertAlmostEqual(p_up + p_dn, 1.0, places=12)
            self.assertAlmostEqual(p_up / p_dn, math.exp(-beta * d_e), places=11)
        self.assertAlmostEqual(gmc.glauber_flip_prob(beta, 0.0), 0.5, places=12)

        # Exact partition function on L=4 periodic 1D Ising chain at beta=0.8
        length = 4
        neighbors = gmc.build_torus_neighbors(length, dim=1)
        z_sum = 0.0
        e_weighted = 0.0
        for mask in range(1 << length):
            spins = [1 if (mask >> i) & 1 else -1 for i in range(length)]
            energy = -0.5 * sum(spins[i] * spins[nb] for i in range(length) for nb in neighbors[i])
            w = math.exp(-beta * energy)
            z_sum += w
            e_weighted += w * energy
        exact_mean_energy = e_weighted / z_sum

        # Run single long Glauber trajectory on L=4 and compare empirical mean energy
        rng = random.Random(2026)
        p_table = gmc.build_glauber_prob_table(beta, 2)
        spins = [1] * length
        burn_sweeps = 200
        sample_sweeps = 6000
        energy_acc = 0.0
        for sweep in range(burn_sweeps + sample_sweeps):
            for _ in range(length):
                idx = rng.randrange(length)
                nb_sum = spins[neighbors[idx][0]] + spins[neighbors[idx][1]]
                d_e = 2 * spins[idx] * nb_sum
                if rng.random() < p_table[d_e]:
                    spins[idx] = -spins[idx]
            if sweep >= burn_sweeps:
                energy = -0.5 * sum(spins[i] * spins[nb] for i in range(length) for nb in neighbors[i])
                energy_acc += energy
        emp_mean_energy = energy_acc / float(sample_sweeps)
        self.assertLess(abs(emp_mean_energy - exact_mean_energy), 0.15)

    def test_2d_toric_topology_and_decoder_invariants(self) -> None:
        rng = random.Random(77)
        for length in (3, 4, 5):
            half = length * length
            h_spins = [1] * half
            v_spins = [1] * half
            # Contractible vertex star stabilizers A_v must preserve logical state
            for _ in range(15):
                vx = rng.randrange(length)
                vy = rng.randrange(length)
                h_spins[vx * length + vy] *= -1
                h_spins[((vx - 1) % length) * length + vy] *= -1
                v_spins[vx * length + vy] *= -1
                v_spins[vx * length + ((vy - 1) % length)] *= -1
                failed, clean = gmc.decode_2d_toric_plaquette_fail(h_spins, v_spins, length)
                self.assertTrue(clean)
                self.assertFalse(failed)

            # Non-contractible X-co-loop must trigger logical failure with clean syndrome
            for y in range(length):
                h_spins[0 * length + y] *= -1
            failed_x, clean_x = gmc.decode_2d_toric_plaquette_fail(h_spins, v_spins, length)
            self.assertTrue(clean_x)
            self.assertTrue(failed_x)

    def test_suite_scaling_separation_and_tur(self) -> None:
        t0 = time.perf_counter()
        res = gmc.run_glauber_tur_suite(seed=2026)
        gmc.verify_suite_assertions(res)

        # Explicit checks on 1D vs 2D Ising and 2D Toric vs 3D Membrane models
        i1d = res["ising_1d"]
        self.assertLessEqual(i1d[14]["mean_lifetime_sweeps"], 1.25 * i1d[6]["mean_lifetime_sweeps"])

        i2d = res["ising_2d"]
        self.assertGreater(i2d[8]["mean_lifetime_sweeps"], i2d[6]["mean_lifetime_sweeps"])
        self.assertGreater(i2d[6]["mean_lifetime_sweeps"], i2d[4]["mean_lifetime_sweeps"])

        t2d = res["toric_2d_string"]
        c3d = res["cubic_3d_membrane"]
        self.assertLess(c3d[5]["final_fail_rate"], c3d[4]["final_fail_rate"])
        self.assertLess(c3d[4]["final_fail_rate"], c3d[3]["final_fail_rate"])
        for length in (3, 4, 5):
            self.assertLess(c3d[length]["final_fail_rate"], 0.5 * t2d[length]["fail_rate"])

        # Driven 3-state ring TUR (exact algebraic values match Lean concrete witness)
        tur = res["markov_3state_tur"]
        self.assertAlmostEqual(tur["sigma_quad"], 54.0 / 5.0, places=12)
        self.assertAlmostEqual(tur["sigma_kl"], 9.0 * math.log(4.0), places=12)
        self.assertLessEqual(tur["tur_lhs"], tur["sigma_quad"])
        self.assertLessEqual(tur["sigma_quad"], tur["sigma_kl"])

        # Non-uniform weighted current also obeys empirical TUR
        weighted = gmc.simulate_3state_ring_tur(
            f=4.0, b=1.0, dt=0.01, horizon=0.75, n_traj=4000, weights=(2.0, -0.5, 0.0), seed=99
        )
        self.assertTrue(weighted["tur_holds"])
        self.assertLessEqual(weighted["tur_lhs"], weighted["sigma_quad"])

        # Deterministic reproducibility check
        res_repeat = gmc.run_glauber_tur_suite(seed=2026)
        self.assertEqual(res["ising_1d"], res_repeat["ising_1d"])
        self.assertEqual(res["cubic_3d_membrane"], res_repeat["cubic_3d_membrane"])
        self.assertEqual(res["markov_3state_tur"], res_repeat["markov_3state_tur"])

        total_elapsed = time.perf_counter() - t0
        self.assertLess(total_elapsed, 6.0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
