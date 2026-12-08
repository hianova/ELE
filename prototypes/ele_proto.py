#!/usr/bin/env python3
"""ELE Track B Lightweight Prototype: Touchstone S-Parameter Passivity Verifier."""

from __future__ import annotations

import argparse
import cmath
import json
import math
import os
import sys


def _pair_to_complex(a: float, b: float, fmt: str) -> complex:
    if fmt == "RI":
        return complex(a, b)
    if fmt == "MA":
        rad = math.radians(b)
        return complex(a * math.cos(rad), a * math.sin(rad))
    if fmt == "DB":
        mag = 10.0 ** (a / 20.0)
        rad = math.radians(b)
        return complex(mag * math.cos(rad), mag * math.sin(rad))
    raise ValueError(f"Unsupported Touchstone format: {fmt}")


def parse_s2p(path: str) -> tuple[int, list[tuple[float, list[list[complex]]]]]:
    """Parse Touchstone .s1p/.s2p/.sNp file into (nports, [(freq_hz, S_matrix), ...])."""
    ext = os.path.splitext(path)[1].lower()
    nports = int(ext[2:-1]) if len(ext) >= 4 and ext.startswith(".s") and ext.endswith("p") and ext[2:-1].isdigit() else 2
    unit_scale = {"HZ": 1.0, "KHZ": 1e3, "MHZ": 1e6, "GHZ": 1e9}
    scale = 1e9
    fmt = "MA"
    tokens: list[float] = []

    with open(path, "r", encoding="utf-8") as fh:
        for raw in fh:
            line = raw.split("!", 1)[0].strip()
            if not line:
                continue
            if line.startswith("#"):
                parts = line[1:].upper().split()
                for tok in parts:
                    if tok in unit_scale:
                        scale = unit_scale[tok]
                    elif tok in ("RI", "MA", "DB"):
                        fmt = tok
                continue
            tokens.extend(float(x) for x in line.split())

    stride = 1 + 2 * nports * nports
    if len(tokens) < stride or len(tokens) % stride != 0:
        raise ValueError(f"Malformed Touchstone data in {path}: {len(tokens)} floats for {nports}-port")

    rows: list[tuple[float, list[list[complex]]]] = []
    for off in range(0, len(tokens), stride):
        freq_hz = tokens[off] * scale
        vals = tokens[off + 1 : off + stride]
        mat = [[0j] * nports for _ in range(nports)]
        for i in range(nports):
            for j in range(nports):
                # Touchstone 2-port order: S11 S21 S12 S22; >=3-port: row-major S11 S12 ...
                idx = (j * nports + i) if nports == 2 else (i * nports + j)
                mat[i][j] = _pair_to_complex(vals[2 * idx], vals[2 * idx + 1], fmt)
        rows.append((freq_hz, mat))
    return nports, rows


def _sigma_max_2x2(mat: list[list[complex]]) -> float:
    """Exact largest singular value of a 2x2 complex matrix via Hermitian H = S^H S."""
    h00 = (mat[0][0].conjugate() * mat[0][0] + mat[1][0].conjugate() * mat[1][0]).real
    h11 = (mat[0][1].conjugate() * mat[0][1] + mat[1][1].conjugate() * mat[1][1]).real
    h01 = mat[0][0].conjugate() * mat[0][1] + mat[1][0].conjugate() * mat[1][1]
    tr = h00 + h11
    disc = math.sqrt(max(0.0, (h00 - h11) ** 2 + 4.0 * (h01.real ** 2 + h01.imag ** 2)))
    return math.sqrt(max(0.0, 0.5 * (tr + disc)))


def _sigma_max(mat: list[list[complex]]) -> float:
    n = len(mat)
    if n == 1:
        return abs(mat[0][0])
    if n == 2:
        return _sigma_max_2x2(mat)
    # Power iteration on Hermitian H = S^H S for n >= 3
    h = [[sum(mat[k][i].conjugate() * mat[k][j] for k in range(n)) for j in range(n)] for i in range(n)]
    v = [complex(1.0 / math.sqrt(n), 0.0)] * n
    lam = 0.0
    for _ in range(64):
        w = [sum(h[i][j] * v[j] for j in range(n)) for i in range(n)]
        norm = math.sqrt(sum((x.real ** 2 + x.imag ** 2) for x in w))
        if norm == 0.0:
            return 0.0
        v = [x / norm for x in w]
        lam = sum((v[i].conjugate() * sum(h[i][j] * v[j] for j in range(n))).real for i in range(n))
    return math.sqrt(max(0.0, lam))


def check_passivity(s2p_path: str) -> dict:
    nports, rows = parse_s2p(s2p_path)
    sigma_max = 0.0
    recip_err = 0.0
    worst_freq_hz = rows[0][0]
    for freq_hz, mat in rows:
        smax = _sigma_max(mat)
        if smax > sigma_max:
            sigma_max = smax
            worst_freq_hz = freq_hz
        for i in range(nports):
            for j in range(nports):
                err = abs(mat[i][j] - mat[j][i])
                if err > recip_err:
                    recip_err = err

    passive = 1 if sigma_max <= 1.0 + 1e-12 else 0
    status = "CERTIFIED" if passive else "VETOED"
    mu_margin_q = int(round((1.0 - sigma_max * sigma_max) * 1e10))
    return {
        "status": status,
        "passive": passive,
        "sigma_max": round(sigma_max, 9),
        "recip_err": recip_err,
        "mu_cert": mu_margin_q,
        "n_ports": nports,
        "n_freqs": len(rows),
        "worst_freq_hz": worst_freq_hz,
    }


def run_selftest() -> dict:
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    bench = os.path.join(repo_root, "benchmarks", "em", "nonpassive_ai_surrogate.s2p")
    res_veto = check_passivity(bench)
    if res_veto["status"] != "VETOED" or res_veto["passive"] != 0 or res_veto["sigma_max"] <= 1.0:
        raise AssertionError(f"Expected VETOED on nonpassive surrogate, got {res_veto}")

    passive_smax = _sigma_max_2x2([[0.1 + 0j, 0.7 + 0j], [0.7 + 0j, 0.1 + 0j]])
    if passive_smax >= 1.0:
        raise AssertionError(f"Passive 2-port check failed: sigma_max={passive_smax}")
    return {
        "passed": True,
        "nonpassive_veto": res_veto,
        "passive_sigma_max": round(passive_smax, 9),
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="ELE Track B lightweight EM passivity prototype")
    sub = parser.add_subparsers(dest="cmd")
    p_pass = sub.add_parser("passivity", help="Verify S-parameter passivity (||S||_2 <= 1)")
    p_pass.add_argument("s2p", help="Path to Touchstone .s2p/.sNp file")
    p_pass.add_argument("--json", dest="out_json", default=None)
    p_self = sub.add_parser("selftest", help="Run Track B EM passivity self-test")
    p_self.add_argument("--json", dest="out_json", default=None)

    args = parser.parse_args(argv)
    if args.cmd == "passivity":
        res = check_passivity(args.s2p)
        if args.out_json:
            with open(args.out_json, "w", encoding="utf-8") as fh:
                json.dump(res, fh, indent=2)
        print(
            f"[ELE-PROTO] {args.s2p} -> {res['status']} "
            f"(sigma_max={res['sigma_max']:.5f}, recip_err={res['recip_err']:.3e})"
        )
        return 0

    res = run_selftest()
    if getattr(args, "out_json", None):
        with open(args.out_json, "w", encoding="utf-8") as fh:
            json.dump(res, fh, indent=2)
    print(
        f"[ELE-PROTO PASS] nonpassive_ai_surrogate -> {res['nonpassive_veto']['status']} "
        f"(sigma_max={res['nonpassive_veto']['sigma_max']:.4f}), "
        f"passive_ref={res['passive_sigma_max']:.4f}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
