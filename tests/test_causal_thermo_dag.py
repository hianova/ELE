#!/usr/bin/env python3
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "prototypes"))
import causal_thermo_dag_probe as probe


class TestCausalThermoDAG(unittest.TestCase):
    def test_liv_anisotropy_strict_off_axis(self):
        rows = probe.run_liv_benchmark()
        self.assertEqual(len(rows), 4)
        for r in rows:
            self.assertGreater(r["c_body_diag"], r["c_face_diag"])
            self.assertGreater(r["c_face_diag"], r["c_axis"])
            self.assertGreater(r["anisotropy_split"], 0.0)

    def test_unique_3_plus_1_dimension(self):
        rows = probe.run_dimension_benchmark()
        winners = [r["d_space"] for r in rows if r["admissible_3_1"]]
        self.assertEqual(winners, [3])
        d4_row = [r for r in rows if r["d_space"] == 4][0]
        self.assertEqual(d4_row["ehrenfest_curv_coeff"], 0)
        d3_row = [r for r in rows if r["d_space"] == 3][0]
        self.assertEqual(d3_row["weyl_components"], 10)
        self.assertEqual(d3_row["graviton_pol"], 2)

    def test_pointer_commutator_and_factorization_sieve(self):
        res = probe.run_pointer_factorization_benchmark()
        self.assertEqual(res["comm_norm_sq_Z"], 0)
        self.assertEqual(res["comm_norm_sq_X"], 8)
        self.assertAlmostEqual(res["purity_local_product"], 1.0)
        self.assertAlmostEqual(res["purity_bell_scrambled"], 0.5)

    def test_brickwall_lightcone_no_signaling(self):
        res = probe.run_brickwall_lightcone_check()
        self.assertEqual(res["superluminal_leaks"], 0)

    def test_landauer_combinatorial_bound(self):
        res = probe.run_landauer_embedding_check()
        self.assertEqual(res[0]["min_env_E"], 2)
        self.assertEqual(res[1]["min_env_E"], 4)


if __name__ == "__main__":
    unittest.main()
