# ELE v11.1.0 — Open-System Contractive Channels, Classical Emergence & Passive Dual Bounds

**Track-B Lean-First Formal Theory (`FLOW → QUA → ELE`, `4×` Lean 4 Modules, `0 sorry`, `leanchecker` Verified):**

從早期「古典電路 vs. 量子電路雙生」升級為 **`nature` 的開放系統耗散壓縮與古典世界湧現層**——直接連結 [`PHY`](../PHY/README.md)（可逆對稱律）與 [`QUA`](../QUA/README.md)（封閉／等距疊加態、離散 Wigner 魔術負性與 `AME(4,3)` 全像隱藏），精確刻畫耗散通道（$S^\dagger S \preceq I$ / CPTP Kraus 通道）下量子魔術態塌縮進古典可模擬多胞形 $W \ge 0$ 的嚴格臨界地平線，同時保留被動多埠散射、Bode–Fano 限與交流電網鬆弛對偶證書。

---

## Repository Boundaries (`FLOW → QUA → ELE`)

| Repository | Scope & Responsibility | Explicit Boundary with `ELE` |
| :--- | :--- | :--- |
| **`FLOW`** | Domain-free Lean 4 math (`Flow.Core`, `Flow.Interval`, `Flow.CholeskySDD`, `Flow.Schema`, `Flow.Morphism`) | Supplies interval, Cholesky-SDD & fiber primitives only |
| **`QUA`** | Closed/isometric superposition & discrete Wigner magic (`Qua.WignerMagicTheory`, `Qua.HolographicMagicTheory`) | `ELE` imports `QUA` read-only without duplicating `EInt` / `phasePoint` / `holo3Encode` |
| **`PHY`** | Closed reversible discrete universes, Yang–Baxter, & `AME(4,6)` | Unitary/reversible microscopic laws; no open-system dissipation |
| **`GRID`** | Linear DC-OPF nodal LMP & BESS arbitrage (`GRID/theory/lean/Grid/GridTheory.lean`) | Independent repo with zero code dependency on `ELE` |
| **`ELE`** (**This Repo**) | **Open-system contractive channels (`OpenSystemDecoherence.lean`), classical rail-clamp bridge (`QuantumSiliconBridge.lean`), & KYP / EM / AC-OPF dual certificates (`EleCert.lean`, `Ele.lean`)** | Owns dissipative channels ($S^\dagger S \preceq I$), classical emergence thresholds, & non-convex passive/network relaxations |

---

## Architecture & Formal Modules

- [`lean/OpenSystemDecoherence.lean`](lean/OpenSystemDecoherence.lean) (**Pure-Init Lean 4.36.0, `Theorems D1–D5`**, imports `Qua.WignerMagicTheory` + `Qua.HolographicMagicTheory`):
  - **`Theorem D1`（KYP 壓縮通道與古典吸收盆）**：一般 Kraus 跡保持（`kraus_trace_preserving`）、KYP 有界實壓縮能量守恆 `‖Sψ‖² + ‖Dψ‖² = s‖ψ‖²`（`kyp_contraction_energy_balance`），以及去極化 `depolarize_preserves_wigner_nonneg`、Pauli-$Z$ 三元 Kraus 退相干分解（`dephaseZ_eq_pauliZ_mixture`、`dephaseZ_preserves_wigner_nonneg`）、激發態振幅阻尼 `ampDampExcited_preserves_wigner_nonneg` 對 `WignerNonneg` 的不變性。
  - **`Theorem D2`（等魔術量態之開放通道分離：Strange $|S\rangle$ vs. Norrell $|N\rangle$）**：兩者於封閉系統具完全相等的 Wigner $L_1 = 5/3$（`equal_mana_strange_norrell`），但在開放通道出現精確臨界分離：
    - **去極化 $\mathcal{D}_p$**：$|S\rangle$ 猝死於 $p^* = 3/4$（`strange_depolarize_exact_threshold`），$|N\rangle$ 猝死於 $p^* = 3/5$（`norrell_depolarize_exact_threshold`），區間 $p \in [3/5, 3/4)$ 形成嚴格分離（`depolarize_separates_strange_norrell`）。
    - **純 $Z$-退相干 $\mathcal{Z}_\lambda$**：$|N\rangle$ 在 $\lambda^* = 1/4$（$\gamma^* = 3/4$）猝死（`norrell_dephaseZ_exact_threshold`）；$|S\rangle$ 則對任意非零相干保留 $0 < \lambda \le 1$ 皆保持 $W = -\lambda/3 < 0$（`strange_dephaseZ_immortal`）。
    - **KYP 振幅耗散 $\mathcal{A}_g$**：$|S\rangle$ 在 $g^* = 1/2$ 猝死（`strange_ampDamp_exact_threshold`）。
  - **`Theorem D3`（$L$ 層級聯被動通道地平線 — 統一 `ELE Q5` × `QUA W3`）**：構造性證明對任意嚴格損耗 $\tau < d$ 存在有限深度 $L$ 使魔術不可逆塌縮進 `WignerNonneg`（`cascaded_ampDamp_horizon`、`cascaded_ampDamp_finite_death`），而純 $Z$-退相干在任意深度 $L$ 仍保負性（`cascaded_dephaseZ_arbitrary_depth_survival`）。
  - **`Theorem D4`（全像 `AME(4,3)` 三尺度古典湧現：$p^* = 0 \to 1/2 \to 3/4$）**：
    - 單分片（`holo3_depol_scale1_always_classical`）：全相點恆為 $1/9$（$p^*_1 = 0$）。
    - 雙分片（`holo3_depol_scale2_exact_threshold`）：全 81 相點於 $p^*_2 = 1/2$ 歸於非負。
    - 三分片全域（`holo3_depol_scale3_exact_threshold`）：原點滿足精確三次式 $(4p - 3d)(3d - 2p)^2 / (729 d^3)$，全 729 相點於 $p^*_3 = 3/4$ 徹底湧現為古典態。
    - 揭示**雜訊誘發之雙分片暗魔術視窗** $p/d \in [1/2, 3/4)$（`holo3_noise_induced_2shard_dark_magic_window`）：1 分片與全部 2 分片邊緣態皆已古典化，僅 3 體全域關聯保有一切魔術負性。
  - **`Theorem D5`（`AME(4,3)` 碼保護二次 $Z$-退相干律）**：同調奇偶約束 $a+b+c \equiv 0 \pmod 3$ 鎖定各碼字單一分片於 $|0\rangle$，使 3 分片全域與 2 分片約化 Wigner 值皆受保護為 $-\lambda^2 / (27 d^2)$（`holo3_dephaseZ_quadratic_protection`），免於三次 $\lambda^3$ 衰減。

- [`lean/QuantumSiliconBridge.lean`](lean/QuantumSiliconBridge.lean) (**Pure-Init, `0 Classical.choice`, `Q1–Q7`**): 2-port 無損 KYP 等價幺正演化（`lossless_kyp_iff_unitary_2port`）、被動嚴格耗散（`passive_loss_strict_dissipation`）、矽光子 MZI $\sqrt{X}$ 編譯與 CMOS rail-clamp 相干抹除（`cmos_rail_clamp_annihilates_mzi_coherence`）、$L$ 層 PDK 損耗包絡、LHV CHSH 上界 `|CHSH| ≤ 2`，及 `FLOW/core` 確定性控制時限。
- [`lean/EleCert.lean`](lean/EleCert.lean) (**Imports `Flow.CholeskySDD` + `Flow.Interval`, `E1–E20`**): Cholesky-SDD PSD 認證（`E1–E3`）、多埠散射被動性與互易性（`E4–E6`）、Tellegen/Trapezoidal/SOA/Eye（`E7–E9`）、IPMSM/Shor-1 AC-OPF/PEBS Lyapunov/Chordal 弦圖團分解/Lasserre SOS-2/Poynting/KYP/Bode–Fano（`E10–E20`）。
- [`Ele.lean`](Ele.lean): 純參數投影設定（`PdkSpec`：`sky130`, `euv7`, `sic800v`；`pdkSchema` 與 `flowCoreMorphism`）。
- [`prototypes/ele_proto.py`](prototypes/ele_proto.py): Stdlib 輕量驗證驅動程式，包含 Touchstone `.sNp` 奇異值被動性檢查／veto（`benchmarks/em/nonpassive_ai_surrogate.s2p`）、`quantum-bridge` 複數矩陣與插入損耗驗證，及 `open-decoherence` `fractions.Fraction` 精確有理數臨界驗證。
- [`data/cardputer/`](data/cardputer/hardware_manifest.json): 保留的 ESP32-S3 硬體實測數據檔（`cardputer_thermal_rail.csv`, `cardputer_rf_csi.csv`, `cardputer_power_modes.csv`, `cardputer_gpio_rc_adc.csv`）。

---

## Build & Verify

```sh
make verify       # Compile & leanchecker-verify all 4 Lean modules + axiom audits + proto tests + auditor --strict
make fast-verify  # Incremental Lean + prototype + auditor verification
python3 prototypes/ele_proto.py selftest
python3 prototypes/ele_proto.py open-decoherence
```

## License

Released under the [MIT License](LICENSE).
