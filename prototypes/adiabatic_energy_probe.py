#!/usr/bin/env python3
"""Pure-stdlib numerical verification probe for Ele.AdiabaticEnergyBridge.

Verifies the quantitative crossover curves formalized in lean/AdiabaticEnergyBridge.lean:
  1. 800V HVDC single-stage (97.5%) vs. 3-stage AC-DC-AC-DC (95%^3 = 85.7375%).
  2. 48V VRM phase-shedding crossover (I^2*R < N_max * P_sw) & rack phase interleaving.
  3. Finite-time CMOS ((1/2)*C*V^2) vs. adiabatic ramp ((R*C/T)*C*V^2) crossover at T = 2*R*C,
     plus reversible (Landauer = 0) vs. irreversible (Landauer = k_B*T*ln(2)) asymptotic floor.
  4. Lossless 2D Z[i] quadrature LC tank conservation across 10,000 quarter-cycles.
"""

import math
import sys


def triple_stage_loss_kw(p_kw: float, e1: float = 0.95, e2: float = 0.95, e3: float = 0.95) -> float:
    return p_kw * (1.0 - e1 * e2 * e3)


def hvdc_single_loss_kw(p_kw: float, e_hvdc: float = 0.975) -> float:
    return p_kw * (1.0 - e_hvdc)


def vrm_loss_w(phases: int, i_sq_r: float, p_sw: float) -> float:
    return i_sq_r / phases + phases * p_sw


def cmos_energy(c: float, v: float) -> float:
    return 0.5 * c * v * v


def adiabatic_energy(r: float, c: float, v: float, t_ramp: float) -> float:
    return (r * c / t_ramp) * c * v * v


def rot90(z: tuple[int, int]) -> tuple[int, int]:
    return (-z[1], z[0])


def norm_sq(z: tuple[int, int]) -> int:
    return z[0] * z[0] + z[1] * z[1]


def selftest() -> None:
    # 1. 800V HVDC vs. triple 95% AC-DC conversion
    p_kw = 1000.0
    loss_triple = triple_stage_loss_kw(p_kw)
    loss_hvdc = hvdc_single_loss_kw(p_kw)
    waste_ratio = loss_triple / loss_hvdc
    assert waste_ratio > 5.0, f"Expected >5x waste reduction, got {waste_ratio:.4f}"
    assert math.isclose(waste_ratio, 142.625 / 25.0, rel_tol=1e-12)

    # Check exact permille integer inequality matches lean theorem
    assert (1000 - 975) * 1000000 * 5 < (1000000000 - 950 * 950 * 950)

    # 2. 48V VRM phase-shedding crossover & rack phase interleaving
    n_max = 8
    p_sw = 1.5  # W per active phase
    light_i2r = n_max * p_sw * 0.5  # strictly below crossover
    heavy_i2r = n_max * p_sw * 2.0  # strictly above crossover
    assert vrm_loss_w(1, light_i2r, p_sw) < vrm_loss_w(n_max, light_i2r, p_sw)
    assert vrm_loss_w(n_max, heavy_i2r, p_sw) < vrm_loss_w(1, heavy_i2r, p_sw)

    # Exact crossover boundary: 1-phase loss == nMax-phase loss at i^2*R == nMax * p_sw
    boundary_i2r = n_max * p_sw
    assert math.isclose(vrm_loss_w(1, boundary_i2r, p_sw), vrm_loss_w(n_max, boundary_i2r, p_sw))

    i_high, i_low = 120, 40
    sync_i2 = (2 * i_high) ** 2 + (2 * i_low) ** 2
    interleaved_i2 = (i_high + i_low) ** 2 + (i_low + i_high) ** 2
    assert (i_high + i_low) + (i_low + i_high) == 2 * i_high + 2 * i_low
    assert (i_high + i_low) < 2 * i_high
    assert interleaved_i2 < sync_i2

    # 3. Finite-time adiabatic crossover at exact T = 2*R*C & Landauer separation
    r_ohm = 1000.0
    c_f = 1e-12  # 1 pF
    v_dd = 0.8   # 0.8 V
    rc = r_ohm * c_f
    e_cmos = cmos_energy(c_f, v_dd)
    k_b = 1.380649e-23
    temp_k = 300.0
    e_landauer = k_b * temp_k * math.log(2.0)

    assert adiabatic_energy(r_ohm, c_f, v_dd, 1.0 * rc) > e_cmos
    assert math.isclose(adiabatic_energy(r_ohm, c_f, v_dd, 2.0 * rc), e_cmos, rel_tol=1e-12)
    assert adiabatic_energy(r_ohm, c_f, v_dd, 10.0 * rc) < e_cmos

    prev_rev = float("inf")
    for mult in (1, 2, 10, 100, 1000):
        t_ramp = mult * rc
        e_rev = adiabatic_energy(r_ohm, c_f, v_dd, t_ramp)
        e_irrev = e_rev + e_landauer
        assert e_rev < prev_rev
        assert e_irrev > e_landauer
        prev_rev = e_rev

    # At very slow ramp, reversible adiabatic beats the Landauer floor itself
    # (which no irreversible erasure step can ever do for any finite or infinite T).
    t_slow = (2.0 * r_ohm * c_f * c_f * v_dd * v_dd) / e_landauer
    e_rev_slow = adiabatic_energy(r_ohm, c_f, v_dd, t_slow)
    assert e_rev_slow < e_landauer
    assert e_rev_slow + e_landauer > e_landauer

    # 4. Exact 2D Z[i] quadrature LC tank conservation over 10,000 quarter-cycles
    z0 = (317, -541)
    target_norm = norm_sq(z0)
    z = z0
    for step in range(1, 10001):
        z = rot90(z)
        assert norm_sq(z) == target_norm
        if step % 4 == 0:
            assert z == z0

    print(
        "[adiabatic_energy_probe] PASS: "
        f"hvdc_ratio={waste_ratio:.4f}x, "
        f"i2r_reduction={(1.0 - interleaved_i2 / sync_i2) * 100.0:.1f}%, "
        f"e_cmos={e_cmos:.3e}J, e_landauer={e_landauer:.3e}J, "
        f"e_rev(1000RC)={prev_rev:.3e}J, z_norm_exact={target_norm}"
    )


def main() -> int:
    if len(sys.argv) == 2 and sys.argv[1] == "--selftest":
        selftest()
        return 0
    print("Usage: adiabatic_energy_probe.py --selftest", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
